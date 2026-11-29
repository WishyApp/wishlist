const CURRENCY_CODE = /^[A-Z]{3}$/;

/**
 * Extracts the rates (units of currency for 1 USD) from an ExchangeRate-API
 * "latest" response. Null when the response is not a success or has no rate
 * table, or no valid rate at all; entries with an invalid code or a non-positive / non-numeric rate are
 * dropped.
 */
export function parseRates(body: unknown): Record<string, number> | null {
  if (typeof body !== 'object' || body === null) return null;
  const { result, conversion_rates: table } = body as Record<string, unknown>;
  if (result !== 'success') return null;
  if (typeof table !== 'object' || table === null || Array.isArray(table)) return null;
  const rates: Record<string, number> = {};
  for (const [code, rate] of Object.entries(table)) {
    if (CURRENCY_CODE.test(code) && typeof rate === 'number' && Number.isFinite(rate) && rate > 0) {
      rates[code] = rate;
    }
  }
  return Object.keys(rates).length > 0 ? rates : null;
}

/** Constant-time check of the x-cron-secret header. False when no secret is configured. */
export function isAuthorized(header: string | null, secret: string | undefined): boolean {
  if (!secret || header === null) return false;
  const encoder = new TextEncoder();
  const a = encoder.encode(header);
  const b = encoder.encode(secret);
  // Fold the length difference in, and compare over the longer length
  let diff = a.length ^ b.length;
  const length = Math.max(a.length, b.length);
  for (let i = 0; i < length; i++) {
    diff |= (a[i] ?? 0) ^ (b[i] ?? 0);
  }
  return diff === 0;
}
