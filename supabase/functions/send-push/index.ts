import { createClient, type SupabaseClient } from 'npm:@supabase/supabase-js@2.119.0';
import { isAuthorized } from '../refresh-exchange-rates/rates.ts';
import { dispatch, type ClaimedNotification, type Store } from './dispatch.ts';
import { clearAccessTokenCache, firebaseProjectId, getAccessToken, isConfigured, sendPush, type ServiceAccount } from './fcm.ts';

console.info('Send push function started');

const json = (body: unknown, status: number) =>
  new Response(JSON.stringify(body), {
    status,
    headers: { 'Content-Type': 'application/json' }
  });

// Called by the insert trigger and by pg_cron (see 20261208120000_send_push_dispatch.sql),
// with the x-cron-secret header. verify_jwt is off: that secret is the only gate.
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
  // Before any row is claimed: a wrong project_id would send every push to
  // another project, and nothing must be claimed, sent or marked then.
  // The project is pinned (FIREBASE_PROJECT_ID overrides the one of the app):
  // with it proven, a SENDER_ID_MISMATCH is a foreign token, deleted like an
  // UNREGISTERED one.
  const expectedProjectId = Deno.env.get('FIREBASE_PROJECT_ID')?.trim() || firebaseProjectId;
  if (!isConfigured(account, expectedProjectId)) {
    console.error('FIREBASE_SERVICE_ACCOUNT lacks project_id, client_email or private_key, or is not the project', expectedProjectId);
    return json({ error: 'Push not configured' }, 500);
  }
  const supabaseAdmin = createClient(Deno.env.get('SUPABASE_URL') ?? '', Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? '', {
    auth: {
      autoRefreshToken: false,
      persistSession: false
    }
  });

  const { status, body } = await dispatch({
    store: supabaseStore(supabaseAdmin),
    account,
    getAccessToken: (serviceAccount) => getAccessToken(serviceAccount),
    invalidateAccessToken: clearAccessTokenCache,
    sendPush: (serviceAccount, accessToken, message, timeoutMillis) =>
      sendPush(serviceAccount, accessToken, message, fetch, timeoutMillis)
  });
  return json(body, status);
});

function supabaseStore(supabaseAdmin: SupabaseClient): Store {
  const rpc = async <T>(fn: string, args: Record<string, unknown>): Promise<T> => {
    const { data, error } = await supabaseAdmin.rpc(fn, args);
    if (error) throw new Error(error.message);
    return data as T;
  };
  return {
    claim: async (limit) => (await rpc<ClaimedNotification[] | null>('claim_notifications', { p_limit: limit })) ?? [],
    finish: (id, claimedAt, delivered, error) =>
      rpc<boolean>('finish_notification', {
        p_id: id,
        p_claimed_at: claimedAt,
        p_delivered: delivered,
        p_error: error
      }),
    skip: (id, claimedAt) => rpc<boolean>('skip_notification', { p_id: id, p_claimed_at: claimedAt }),
    release: (ids, claimedAt) => rpc<number>('release_notifications', { p_ids: ids, p_claimed_at: claimedAt }),
    deleteToken: async (token) => {
      const { error } = await supabaseAdmin.from('device_tokens').delete().eq('token', token);
      if (error) throw new Error(error.message);
    }
  };
}
