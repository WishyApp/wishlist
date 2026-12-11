import type { PushMessage, SendResult, ServiceAccount } from './fcm.ts';
import {
  channelFor,
  notificationTypes,
  type NotificationType,
  renderNotification,
  routeFor,
} from './messages.ts';

export interface ClaimedToken {
  token: string;
  platform: string;
  locale: string;
}

export interface ClaimedNotification {
  id: string;
  type: NotificationType;
  data: Record<string, unknown>;
  tokens: ClaimedToken[] | null;
  /** The ticket of the claim, given back to finish, skip and release. */
  claimed_at: string;
}

/**
 * The database side of a run (see 20261208120000_send_push_dispatch.sql).
 * Every method throws when the call fails.
 */
export interface Store {
  claim(limit: number): Promise<ClaimedNotification[]>;
  /** False when the row was taken back by another run meanwhile. */
  finish(id: string, claimedAt: string, delivered: string[], error: string | null): Promise<boolean>;
  skip(id: string, claimedAt: string): Promise<boolean>;
  release(ids: string[], claimedAt: string): Promise<number>;
  deleteToken(token: string): Promise<void>;
}

export interface DispatchOptions {
  store: Store;
  account: ServiceAccount;
  getAccessToken: (account: ServiceAccount) => Promise<string>;
  sendPush: (account: ServiceAccount, accessToken: string, message: PushMessage) => Promise<SendResult>;
  /**
   * Called when FCM refuses the access token: forgets the cached one, so the
   * next run exchanges a new one.
   */
  onAuthRejected?: () => void;
  now?: () => number;
  /**
   * No row is started after this. Keep it well under the timeout of the
   * pg_net call (60 s, see 20261208120000_send_push_dispatch.sql): the caller
   * must outlive the run, whose row in progress can take 10 s per FCM call.
   */
  maxRunMillis?: number;
  batchSize?: number;
}

export interface DispatchResult {
  status: number;
  body: Record<string, unknown>;
}

type Outcome = 'sent' | 'failed' | 'skipped';

/** FCM refused the access token while sending a row. */
class AuthRejected extends Error {}

const defaultMaxRunMillis = 30_000;
const defaultBatchSize = 25;

/**
 * Claims, sends and reports batches of notifications until nothing is left or
 * the time is up. The rows claimed and not started in time are released for
 * the next run. Neither a whole token nor the text of a notification is ever
 * logged.
 */
export async function dispatch(options: DispatchOptions): Promise<DispatchResult> {
  const { store, account } = options;
  const now = options.now ?? Date.now;
  const maxRunMillis = options.maxRunMillis ?? defaultMaxRunMillis;
  const batchSize = options.batchSize ?? defaultBatchSize;
  const startedAt = now();
  const counts = { claimed: 0, sent: 0, failed: 0, skipped: 0, released: 0 };
  const timeLeft = () => now() - startedAt < maxRunMillis;

  while (timeLeft()) {
    let batch: ClaimedNotification[];
    try {
      batch = await store.claim(batchSize);
    } catch (error) {
      console.error('Error claiming notifications:', errorMessage(error));
      return { status: 500, body: { error: 'Could not claim notifications', ...counts } };
    }
    if (batch.length === 0) break;
    counts.claimed += batch.length;

    let accessToken: string;
    try {
      accessToken = await options.getAccessToken(account);
    } catch (_error) {
      console.error('Google access token request failed');
      counts.released += await release(store, batch);
      return { status: 502, body: { error: 'Could not get a Google access token', ...counts } };
    }

    for (let i = 0; i < batch.length; i++) {
      if (!timeLeft()) {
        counts.released += await release(store, batch.slice(i));
        console.info('Push run out of time:', JSON.stringify(counts));
        return { status: 200, body: counts };
      }
      const row = batch[i];
      try {
        counts[await sendRow(options, accessToken, row)] += 1;
      } catch (error) {
        if (error instanceof AuthRejected) {
          // The cached access token is dead (key rotated or revoked): drop it,
          // give back this row and the rest without counting an attempt. The
          // next run gets a fresh token.
          options.onAuthRejected?.();
          counts.released += await release(store, batch.slice(i));
          console.error('FCM refused the access token, batch released');
          return { status: 502, body: { error: 'FCM refused the access token', ...counts } };
        }
        // The row stays 'sending': claim_notifications takes it back after 5 minutes.
        console.error('Row failed:', row.type, error instanceof Error ? error.name : 'unknown');
        counts.failed += 1;
      }
    }
  }

  console.info('Push run done:', JSON.stringify(counts));
  return { status: 200, body: counts };
}

async function sendRow(
  options: DispatchOptions,
  accessToken: string,
  row: ClaimedNotification,
): Promise<Outcome> {
  const { store, account } = options;
  const type = row.type;
  if (!notificationTypes.includes(type)) {
    // A type this version does not know (deployed after the database): report, retry later.
    return await finish(store, row, [], `unknown type ${String(type)}`);
  }
  const route = routeFor(type, row.data);
  const channelId = channelFor(type);
  const tokens = row.tokens ?? [];
  const delivered: string[] = [];
  const errors: string[] = [];
  let unregistered = 0;

  for (const device of tokens) {
    const { title, body } = renderNotification(type, row.data, device.locale);
    const result = await options.sendPush(account, accessToken, {
      token: device.token,
      title,
      body,
      type,
      route,
      channelId,
    }).catch((error: unknown) => ({
      ok: false as const,
      status: 0,
      unregistered: false,
      unauthenticated: false,
      // A timeout or a network error: its name only, the message may hold the URL.
      error: error instanceof Error ? error.name : 'network error',
    }));
    if (result.ok) {
      delivered.push(device.token);
    } else if (result.unauthenticated && delivered.length === 0 && errors.length === 0) {
      // Before anything went out for this row: safe to give it back. (After a
      // delivery it would be sent twice, so it falls to the generic error.)
      throw new AuthRejected();
    } else if (result.unregistered) {
      unregistered += 1;
      try {
        await store.deleteToken(device.token);
      } catch (error) {
        console.error('Error deleting a dead token:', errorMessage(error));
      }
    } else {
      // Status only: the FCM error body may echo the token.
      errors.push(`${device.platform} ${result.status}`);
    }
  }

  if (delivered.length === 0 && errors.length === 0 && unregistered === tokens.length) {
    try {
      await retryOnce(() => store.skip(row.id, row.claimed_at));
    } catch (error) {
      console.error('Error skipping a notification:', errorMessage(error));
    }
    return 'skipped';
  }
  return await finish(store, row, delivered, errors.length > 0 ? errors.join('; ') : null);
}

async function finish(
  store: Store,
  row: ClaimedNotification,
  delivered: string[],
  errorText: string | null,
): Promise<'sent' | 'failed'> {
  try {
    const updated = await retryOnce(() => store.finish(row.id, row.claimed_at, delivered, errorText));
    if (!updated) console.warn('Notification taken back by another run:', row.type);
  } catch (error) {
    // The row stays 'sending': taken back after 5 minutes, delivered tokens lost.
    console.error('Error finishing a notification:', errorMessage(error));
  }
  return errorText === null ? 'sent' : 'failed';
}

/** Gives back rows not started, grouped by claim ticket. Returns how many went back. */
async function release(store: Store, rows: ClaimedNotification[]): Promise<number> {
  const byClaim = new Map<string, string[]>();
  for (const row of rows) {
    byClaim.set(row.claimed_at, [...(byClaim.get(row.claimed_at) ?? []), row.id]);
  }
  let released = 0;
  for (const [claimedAt, ids] of byClaim) {
    try {
      released += await retryOnce(() => store.release(ids, claimedAt));
    } catch (error) {
      // They stay 'sending': taken back after 5 minutes.
      console.error('Error releasing notifications:', errorMessage(error));
    }
  }
  return released;
}

async function retryOnce<T>(call: () => Promise<T>): Promise<T> {
  try {
    return await call();
  } catch (_error) {
    return await call();
  }
}

function errorMessage(error: unknown): string {
  return error instanceof Error ? error.message : String(error);
}
