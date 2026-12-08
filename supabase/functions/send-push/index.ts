import { createClient } from 'npm:@supabase/supabase-js@2.119.0';
import { isAuthorized } from '../refresh-exchange-rates/rates.ts';
import { fetchAccessToken, sendPush, type ServiceAccount } from './fcm.ts';
import {
  channelFor,
  notificationTypes,
  type NotificationType,
  renderNotification,
  routeFor,
} from './messages.ts';

console.info('Send push function started');

const json = (body: unknown, status: number) =>
  new Response(JSON.stringify(body), {
    status,
    headers: { 'Content-Type': 'application/json' }
  });

// One run stays far below the Edge Function limit: no new batch after this.
const maxClaimMillis = 50_000;
const batchSize = 100;

interface ClaimedToken {
  token: string;
  platform: string;
  locale: string;
}

interface ClaimedNotification {
  id: string;
  type: NotificationType;
  data: Record<string, unknown>;
  tokens: ClaimedToken[];
}

// Called by the insert trigger and by pg_cron (see 20261208120000_send_push_dispatch.sql),
// with the x-cron-secret header. verify_jwt is off: that secret is the only gate.
// Neither a whole token nor the text of a notification is ever logged.
Deno.serve(async (req)=>{
  if (req.method !== 'POST') {
    return json({ error: 'Method not allowed' }, 405);
  }
  if (!isAuthorized(req.headers.get('x-cron-secret'), Deno.env.get('PUSH_SECRET'))) {
    return json({ error: 'Unauthorized' }, 401);
  }
  let account: ServiceAccount;
  try {
    account = JSON.parse(Deno.env.get('FIREBASE_SERVICE_ACCOUNT') ?? '');
  } catch (_error) {
    console.error('FIREBASE_SERVICE_ACCOUNT is missing or not JSON');
    return json({ error: 'Push not configured' }, 500);
  }
  const supabaseAdmin = createClient(Deno.env.get('SUPABASE_URL') ?? '', Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? '', {
    auth: {
      autoRefreshToken: false,
      persistSession: false
    }
  });

  const startedAt = Date.now();
  const counts = { claimed: 0, sent: 0, failed: 0, skipped: 0 };
  let accessToken: string | undefined;

  while (Date.now() - startedAt < maxClaimMillis) {
    const { data: rows, error: claimError } = await supabaseAdmin.rpc('claim_notifications', {
      p_limit: batchSize
    });
    if (claimError) {
      console.error('Error claiming notifications:', claimError.message);
      return json({ error: 'Could not claim notifications', ...counts }, 500);
    }
    const batch = (rows ?? []) as ClaimedNotification[];
    if (batch.length === 0) break;
    counts.claimed += batch.length;

    if (accessToken === undefined) {
      try {
        accessToken = await fetchAccessToken(account);
      } catch (_error) {
        // The claimed rows stay 'sending': claim_notifications takes them back after 5 minutes.
        console.error('Google access token request failed');
        return json({ error: 'Could not get a Google access token', ...counts }, 502);
      }
    }

    for (const row of batch) {
      try {
        const outcome = await sendRow(supabaseAdmin, account, accessToken, row);
        counts[outcome] += 1;
      } catch (error) {
        // The row stays 'sending': claim_notifications takes it back after 5 minutes.
        console.error('Row failed:', row.type, error instanceof Error ? error.name : 'unknown');
        counts.failed += 1;
      }
    }
  }

  console.info('Push run done:', JSON.stringify(counts));
  return json(counts, 200);
});

async function sendRow(
  // deno-lint-ignore no-explicit-any
  supabaseAdmin: any,
  account: ServiceAccount,
  accessToken: string,
  row: ClaimedNotification
): Promise<'sent' | 'failed' | 'skipped'> {
  const type = row.type;
  if (!notificationTypes.includes(type)) {
    // A type this version does not know (deployed after the database): report, retry later.
    return await finish(supabaseAdmin, row.id, [], `unknown type ${String(type)}`);
  }
  const route = routeFor(type, row.data);
  const channelId = channelFor(type);
  const tokens = row.tokens ?? [];
  const delivered: string[] = [];
  const errors: string[] = [];
  let unregistered = 0;

  for (const device of tokens) {
    const { title, body } = renderNotification(type, row.data, device.locale);
    const result = await sendPush(account, accessToken, {
      token: device.token,
      title,
      body,
      type,
      route,
      channelId
    }).catch((error: unknown) => ({
        ok: false as const,
        status: 0,
        unregistered: false,
        error: error instanceof Error ? error.message : 'network error'
      }));
    if (result.ok) {
      delivered.push(device.token);
    } else if (result.unregistered) {
      unregistered += 1;
      const { error } = await supabaseAdmin.from('device_tokens').delete().eq('token', device.token);
      if (error) console.error('Error deleting a dead token:', error.message);
    } else {
      // Status only: the FCM error body may echo the token.
      errors.push(`${device.platform} ${result.status}`);
    }
  }

  if (delivered.length === 0 && errors.length === 0 && unregistered === tokens.length) {
    const { error } = await supabaseAdmin.rpc('skip_notification', { p_id: row.id });
    if (error) console.error('Error skipping a notification:', error.message);
    return 'skipped';
  }
  return await finish(supabaseAdmin, row.id, delivered, errors.length > 0 ? errors.join('; ') : null);
}

async function finish(
  // deno-lint-ignore no-explicit-any
  supabaseAdmin: any,
  id: string,
  delivered: string[],
  errorText: string | null
): Promise<'sent' | 'failed'> {
  const { error } = await supabaseAdmin.rpc('finish_notification', {
    p_id: id,
    p_delivered: delivered,
    p_error: errorText
  });
  if (error) console.error('Error finishing a notification:', error.message);
  return errorText === null ? 'sent' : 'failed';
}
