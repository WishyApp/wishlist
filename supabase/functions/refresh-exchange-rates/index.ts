import { createClient } from 'npm:@supabase/supabase-js@2.119.0';
import { isAuthorized, parseRates } from './rates.ts';

console.info('Refresh exchange rates function started');

const json = (body: unknown, status: number) =>
  new Response(JSON.stringify(body), {
    status,
    headers: { 'Content-Type': 'application/json' }
  });

// Called daily by pg_cron (see 20261129100001_exchange_rates.sql), with the
// x-cron-secret header. verify_jwt is off: that secret is the only gate.
Deno.serve(async (req)=>{
  if (req.method !== 'POST') {
    return json({ error: 'Method not allowed' }, 405);
  }
  if (!isAuthorized(req.headers.get('x-cron-secret'), Deno.env.get('CRON_SECRET'))) {
    return json({ error: 'Unauthorized' }, 401);
  }
  const apiKey = Deno.env.get('EXCHANGE_RATE_API_KEY');
  if (!apiKey) {
    console.error('EXCHANGE_RATE_API_KEY is missing');
    return json({ error: 'Provider not configured' }, 502);
  }
  let body: unknown;
  try {
    // Neither the key nor the URL is ever logged
    const response = await fetch(`https://v6.exchangerate-api.com/v6/${apiKey}/latest/USD`, {
      signal: AbortSignal.timeout(10_000)
    });
    if (!response.ok) {
      console.error('Rates provider answered HTTP', response.status);
      return json({ error: 'Provider error' }, 502);
    }
    body = await response.json();
  } catch (_error) {
    console.error('Rates provider call failed');
    return json({ error: 'Provider error' }, 502);
  }
  const rates = parseRates(body);
  if (!rates) {
    console.error('Rates provider answered without usable rates');
    return json({ error: 'Provider error' }, 502);
  }
  const updatedAt = new Date().toISOString();
  const rows = Object.entries(rates).map(([currency, rate])=>({
      currency,
      rate,
      updated_at: updatedAt
    }));
  const supabaseAdmin = createClient(Deno.env.get('SUPABASE_URL') ?? '', Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? '', {
    auth: {
      autoRefreshToken: false,
      persistSession: false
    }
  });
  const { error } = await supabaseAdmin.from('exchange_rates').upsert(rows, {
    onConflict: 'currency'
  });
  if (error) {
    console.error('Error saving rates:', error.message);
    return json({ error: 'Could not save rates' }, 500);
  }
  console.info('Rates refreshed:', rows.length);
  return json({ count: rows.length }, 200);
});
