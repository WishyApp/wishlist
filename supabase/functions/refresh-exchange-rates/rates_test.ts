import { assertEquals } from 'https://deno.land/std@0.168.0/testing/asserts.ts';
import { isAuthorized, parseRates } from './rates.ts';

Deno.test('parseRates keeps every valid rate', () => {
  assertEquals(
    parseRates({ result: 'success', conversion_rates: { USD: 1, EUR: 0.92, XOF: 603.5 } }),
    { USD: 1, EUR: 0.92, XOF: 603.5 },
  );
});

Deno.test('parseRates returns null on a provider error', () => {
  assertEquals(parseRates({ result: 'error', 'error-type': 'invalid-key' }), null);
});

Deno.test('parseRates drops invalid codes and values', () => {
  assertEquals(
    parseRates({ result: 'success', conversion_rates: { EUR: 0, usd: 1, GBP: '0.8', JPY: 150 } }),
    { JPY: 150 },
  );
});

Deno.test('parseRates returns null on a body that is not an object', () => {
  assertEquals(parseRates(null), null);
  assertEquals(parseRates({ result: 'success', conversion_rates: null }), null);
  assertEquals(parseRates({ result: 'success' }), null);
});

Deno.test('parseRates returns null when no rate is valid', () => {
  assertEquals(parseRates({ result: 'success', conversion_rates: {} }), null);
  assertEquals(parseRates({ result: 'success', conversion_rates: { eur: 1, USD: -2 } }), null);
});

Deno.test('isAuthorized accepts only the exact secret', () => {
  assertEquals(isAuthorized('s3cret', 's3cret'), true);
  assertEquals(isAuthorized('x', 's3cret'), false);
  assertEquals(isAuthorized(null, 's3cret'), false);
  assertEquals(isAuthorized('', ''), false);
  assertEquals(isAuthorized('s3cret', undefined), false);
});
