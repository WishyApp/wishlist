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
  /** timeoutMillis: how long the call may take, never past the end of the run. */
  sendPush: (
    account: ServiceAccount,
    accessToken: string,
    message: PushMessage,
    timeoutMillis: number,
  ) => Promise<SendResult>;
  /**
   * Called when FCM refuses the access token: forgets the cached one, so that
   * getAccessToken exchanges a new one.
   */
  invalidateAccessToken?: () => void;
  now?: () => number;
  /**
   * The run ends here: no row is started after it and no FCM call outlasts
   * it (each call gets the time left, 10 s at most). Only a token exchange
   * (10 s at most) and the reports to the database can go past it, so keep it
   * well under the timeout of the pg_net call (60 s, see
   * 20261208120000_send_push_dispatch.sql): the caller must outlive the run.
   */
  maxRunMillis?: number;
  batchSize?: number;
}

export interface DispatchResult {
  status: number;
  body: Record<string, unknown>;
}

type Outcome = 'sent' | 'failed' | 'skipped';

/** The time of the run is up before anything of this row went out. */
class TimeUp extends Error {}

/** A new access token could not be had, before anything of this row went out. */
class TokenFailed extends Error {}

/** FCM answered SENDER_ID_MISMATCH, before anything of this row went out. */
class Misconfigured extends Error {}

const misconfiguredBody = {
  error: 'FCM refused the tokens as belonging to another Firebase project: check FIREBASE_SERVICE_ACCOUNT',
};

/**
 * What the batches of a run share. A SENDER_ID_MISMATCH on a token is the
 * token's own business (anybody can register one from another Firebase
 * project) unless the configuration is wrong for everybody: the tokens that
 * mismatched are only deleted once a send succeeded in the run (the account is
 * then proven good), and the run is stopped when several distinct tokens
 * mismatched and nothing succeeded.
 */
interface Shared {
  refreshed: boolean;
  succeeded: boolean;
  /** Distinct tokens that mismatched before any success: kept for now. */
  mismatched: Set<string>;
}

/** Distinct mismatching tokens, with no success, that stop the run. */
const mismatchStopThreshold = 3;

/** What the rows of a run share. */
interface Run {
  options: DispatchOptions;
  accessToken: string;
  /** Shared by the batches: the token is exchanged once per run after a refusal of FCM. */
  shared: Shared;
  /** Set when a token refresh failed in the middle of a row: stop the batch. */
  tokenFailed: boolean;
  timeLeftMillis: () => number;
}

/**
 * An FCM call is not given less than this, nor more than maxCallMillis. A call
 * cut short can be aborted after FCM accepted the message, and the retry of the
 * row would then send it twice: better not to start one with a few seconds left.
 */
const minCallMillis = 3_000;
const maxCallMillis = 10_000;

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
  const shared: Shared = { refreshed: false, succeeded: false, mismatched: new Set() };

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

    const run: Run = {
      options,
      accessToken: '',
      shared,
      tokenFailed: false,
      timeLeftMillis: () => maxRunMillis - (now() - startedAt),
    };
    try {
      run.accessToken = await options.getAccessToken(account);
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
        counts[await sendRow(run, row)] += 1;
      } catch (error) {
        if (error instanceof TimeUp) {
          counts.released += await release(store, batch.slice(i));
          console.info('Push run out of time:', JSON.stringify(counts));
          return { status: 200, body: counts };
        }
        if (error instanceof Misconfigured) {
          counts.released += await release(store, batch.slice(i));
          console.error('FCM sender id mismatch: run stopped');
          return { status: 502, body: { ...misconfiguredBody, ...counts } };
        }
        if (error instanceof TokenFailed) {
          counts.released += await release(store, batch.slice(i));
          return { status: 502, body: { error: 'Could not get a Google access token', ...counts } };
        }
        // The row stays 'sending': claim_notifications takes it back after 5 minutes.
        console.error('Row failed:', row.type, error instanceof Error ? error.name : 'unknown');
        counts.failed += 1;
      }
      if (run.tokenFailed) {
        // The row in progress was finished (failed, tokens kept): do not send
        // the rest with a dead token.
        counts.released += await release(store, batch.slice(i + 1));
        return { status: 502, body: { error: 'Could not get a Google access token', ...counts } };
      }
    }
  }

  console.info('Push run done:', JSON.stringify(counts));
  return { status: 200, body: counts };
}

async function sendRow(run: Run, row: ClaimedNotification): Promise<Outcome> {
  const { options } = run;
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
    const timeoutMillis = Math.min(maxCallMillis, run.timeLeftMillis());
    if (timeoutMillis < minCallMillis) {
      // Out of time. Nothing went out for this row: give it back. Otherwise
      // keep what was delivered and fail the row, the retry goes to the
      // devices left.
      if (delivered.length === 0 && errors.length === 0 && unregistered === 0) throw new TimeUp();
      errors.push('run out of time');
      break;
    }
    const { title, body } = renderNotification(type, row.data, device.locale);
    const message = { token: device.token, title, body, type, route, channelId };
    const send = (accessToken: string, millis: number) =>
      options.sendPush(account, accessToken, message, millis).catch((error: unknown) => ({
        ok: false as const,
        status: 0,
        unregistered: false,
        unauthenticated: false,
        misconfigured: false,
        // A timeout or a network error: its name only, the message may hold the URL.
        error: error instanceof Error ? error.name : 'network error',
      }));
    let result = await send(run.accessToken, timeoutMillis);
    if (!result.ok && result.unauthenticated && !run.shared.refreshed) {
      // FCM refused the access token itself (key rotated or revoked, the
      // cached token is dead): exchange a new one and retry this call once.
      // Refused again, it is an ordinary failure below, counted as an attempt.
      run.shared.refreshed = true;
      options.invalidateAccessToken?.();
      try {
        run.accessToken = await options.getAccessToken(account);
      } catch (_error) {
        console.error('Google access token request failed');
        // Nothing went out for this row: give it back with the rest. Else it
        // is finished below with what was delivered, and the batch stops.
        if (delivered.length === 0 && errors.length === 0 && unregistered === 0) {
          throw new TokenFailed();
        }
        run.tokenFailed = true;
        errors.push('access token refresh failed');
        break;
      }
      // The exchange took time: the retry gets what is left, and none if too little.
      const retryMillis = Math.min(maxCallMillis, run.timeLeftMillis());
      if (retryMillis >= minCallMillis) result = await send(run.accessToken, retryMillis);
    }
    if (result.ok) {
      delivered.push(device.token);
      if (!run.shared.succeeded) {
        // The account is proven good: the tokens kept for a mismatch were foreign.
        run.shared.succeeded = true;
        for (const token of run.shared.mismatched) await deleteDeadToken(store, token);
        run.shared.mismatched.clear();
      }
    } else if (result.misconfigured) {
      errors.push(`${device.platform} ${result.status}`);
      if (run.shared.succeeded) {
        await deleteDeadToken(store, device.token);
      } else {
        run.shared.mismatched.add(device.token);
        if (run.shared.mismatched.size >= mismatchStopThreshold) {
          // Nothing delivered in this run, so nothing of this row went out:
          // give it back with the rest, no attempt counted, no token deleted.
          throw new Misconfigured();
        }
      }
    } else if (result.unregistered) {
      unregistered += 1;
      await deleteDeadToken(store, device.token);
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

async function deleteDeadToken(store: Store, token: string): Promise<void> {
  try {
    await store.deleteToken(token);
  } catch (error) {
    console.error('Error deleting a dead token:', errorMessage(error));
  }
}

async function finish(
  store: Store,
  row: ClaimedNotification,
  delivered: string[],
  errorText: string | null,
): Promise<Outcome> {
  try {
    const updated = await retryOnce(() => store.finish(row.id, row.claimed_at, delivered, errorText));
    if (!updated) {
      // The row was skipped or taken back meanwhile (a friend removed, the claim
      // expired): what we did is not reported as sent nor failed.
      console.warn('Notification taken back by another run:', row.type);
      return 'skipped';
    }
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
