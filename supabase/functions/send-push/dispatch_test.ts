import { assertEquals } from "jsr:@std/assert@1";
import { type ClaimedNotification, dispatch, type Store } from "./dispatch.ts";
import type { PushMessage, SendResult, ServiceAccount } from "./fcm.ts";

const account: ServiceAccount = { project_id: "p", client_email: "sa@p", private_key: "" };
const ticket = "2026-12-08T09:00:00.123456+00:00";

function row(id: string, tokens = ["t-" + id]): ClaimedNotification {
  return {
    id,
    type: "friend_request",
    data: { actor_id: "a", actor_pseudo: "Léa" },
    tokens: tokens.map((token) => ({ token, platform: "android", locale: "fr" })),
    claimed_at: ticket,
  };
}

/** A store over a list of batches, recording every call. */
function fakeStore(batches: ClaimedNotification[][], overrides: Partial<Store> = {}) {
  const calls: string[] = [];
  const store: Store = {
    claim: (limit) => {
      calls.push(`claim ${limit}`);
      return Promise.resolve(batches.shift() ?? []);
    },
    finish: (id, claimedAt, delivered, error) => {
      calls.push(`finish ${id} ${claimedAt === ticket} [${delivered}] ${error}`);
      return Promise.resolve(true);
    },
    skip: (id, claimedAt) => {
      calls.push(`skip ${id} ${claimedAt === ticket}`);
      return Promise.resolve(true);
    },
    release: (ids, claimedAt) => {
      calls.push(`release [${ids}] ${claimedAt === ticket}`);
      return Promise.resolve(ids.length);
    },
    deleteToken: (token) => {
      calls.push(`delete ${token}`);
      return Promise.resolve();
    },
    ...overrides,
  };
  return { store, calls };
}

const delivered = (_a: ServiceAccount, _t: string, m: PushMessage): Promise<SendResult> =>
  Promise.resolve({ ok: true, name: `sent-${m.token}` });

Deno.test("dispatch sends, finishes with the claim ticket, claims 25 at a time", async () => {
  const { store, calls } = fakeStore([[row("1"), row("2")]]);
  const result = await dispatch({
    store,
    account,
    getAccessToken: () => Promise.resolve("access"),
    sendPush: delivered,
  });
  assertEquals(result.status, 200);
  assertEquals(result.body, { claimed: 2, sent: 2, failed: 0, skipped: 0, released: 0 });
  assertEquals(calls, [
    "claim 25",
    "finish 1 true [t-1] null",
    "finish 2 true [t-2] null",
    "claim 25",
  ]);
});

Deno.test("dispatch checks the time before each row and releases the rest", async () => {
  let clock = 0;
  const { store, calls } = fakeStore([[row("1"), row("2"), row("3")]]);
  const result = await dispatch({
    store,
    account,
    getAccessToken: () => Promise.resolve("access"),
    // Each send takes 20 s: the budget of 30 s is gone after two rows.
    sendPush: (a, t, m) => {
      clock += 20_000;
      return delivered(a, t, m);
    },
    now: () => clock,
  });
  assertEquals(result.status, 200);
  assertEquals(result.body, { claimed: 3, sent: 2, failed: 0, skipped: 0, released: 1 });
  assertEquals(calls, [
    "claim 25",
    "finish 1 true [t-1] null",
    "finish 2 true [t-2] null",
    "release [3] true",
  ]);
});

Deno.test("dispatch releases the batch when the Google token cannot be had", async () => {
  const { store, calls } = fakeStore([[row("1"), row("2")]]);
  const result = await dispatch({
    store,
    account,
    getAccessToken: () => Promise.reject(new Error("down")),
    sendPush: delivered,
  });
  assertEquals(result.status, 502);
  assertEquals(calls, ["claim 25", "release [1,2] true"]);
});

Deno.test("dispatch retries a failed finish once", async () => {
  let finishes = 0;
  const { store, calls } = fakeStore([[row("1")]], {
    finish: () => {
      finishes += 1;
      return finishes === 1 ? Promise.reject(new Error("network")) : Promise.resolve(true);
    },
  });
  const result = await dispatch({
    store,
    account,
    getAccessToken: () => Promise.resolve("access"),
    sendPush: delivered,
  });
  assertEquals(result.body, { claimed: 1, sent: 1, failed: 0, skipped: 0, released: 0 });
  assertEquals(finishes, 2);
  assertEquals(calls, ["claim 25", "claim 25"]);
});

Deno.test("dispatch deletes dead tokens and skips a row left without device", async () => {
  const { store, calls } = fakeStore([[row("1", ["dead"]), row("2", ["dead-2", "alive"])]]);
  const result = await dispatch({
    store,
    account,
    getAccessToken: () => Promise.resolve("access"),
    sendPush: (a, t, m) =>
      m.token.startsWith("dead")
        ? Promise.resolve({ ok: false, status: 404, unregistered: true, error: "UNREGISTERED" })
        : delivered(a, t, m),
  });
  assertEquals(result.body, { claimed: 2, sent: 1, failed: 0, skipped: 1, released: 0 });
  assertEquals(calls, [
    "claim 25",
    "delete dead",
    "skip 1 true",
    "delete dead-2",
    "finish 2 true [alive] null",
    "claim 25",
  ]);
});

Deno.test("dispatch reports a failed send with the platform and status only", async () => {
  const { store, calls } = fakeStore([[row("1")]]);
  await dispatch({
    store,
    account,
    getAccessToken: () => Promise.resolve("access"),
    sendPush: () => Promise.reject(new DOMException("timed out", "TimeoutError")),
  });
  assertEquals(calls, ["claim 25", "finish 1 true [] android 0", "claim 25"]);
});

const refused: SendResult = { ok: false, status: 401, unregistered: false, unauthenticated: true, error: "UNAUTHENTICATED" };

Deno.test("dispatch recovers from a dead access token: the cache is dropped, a new token is used, the call is retried once", async () => {
  let invalidated = 0;
  let exchanges = 0;
  const used: string[] = [];
  const { store, calls } = fakeStore([[row("1"), row("2")]]);
  const result = await dispatch({
    store,
    account,
    getAccessToken: () => Promise.resolve(exchanges++ === 0 ? "stale" : "fresh"),
    invalidateAccessToken: () => {
      invalidated += 1;
    },
    sendPush: (a, t, m) => {
      used.push(`${m.token}:${t}`);
      return t === "stale" ? Promise.resolve(refused) : delivered(a, t, m);
    },
  });
  assertEquals(invalidated, 1);
  assertEquals(used, ["t-1:stale", "t-1:fresh", "t-2:fresh"]);
  assertEquals(result.body, { claimed: 2, sent: 2, failed: 0, skipped: 0, released: 0 });
  assertEquals(calls.slice(0, 3), ["claim 25", "finish 1 true [t-1] null", "finish 2 true [t-2] null"]);
});

Deno.test("dispatch: a persistent 401 is an ordinary failure, attempts counted, one new token per run", async () => {
  let invalidated = 0;
  const { store, calls } = fakeStore([[row("1"), row("2")]]);
  const result = await dispatch({
    store,
    account,
    getAccessToken: () => Promise.resolve("access"),
    invalidateAccessToken: () => {
      invalidated += 1;
    },
    sendPush: () => Promise.resolve(refused),
  });
  assertEquals(invalidated, 1);
  assertEquals(result.status, 200);
  assertEquals(result.body, { claimed: 2, sent: 0, failed: 2, skipped: 0, released: 0 });
  assertEquals(calls.slice(0, 3), [
    "claim 25",
    "finish 1 true [] android 401",
    "finish 2 true [] android 401",
  ]);
});

Deno.test("dispatch: a THIRD_PARTY_AUTH_ERROR on one device does not block the others", async () => {
  let invalidated = 0;
  // sendPush reports it as the device's own error (unauthenticated false).
  const apns: SendResult = { ok: false, status: 401, unregistered: false, unauthenticated: false, error: "THIRD_PARTY_AUTH_ERROR" };
  const { store, calls } = fakeStore([[row("1", ["ios-bad"]), row("2"), row("3")]]);
  const result = await dispatch({
    store,
    account,
    getAccessToken: () => Promise.resolve("access"),
    invalidateAccessToken: () => {
      invalidated += 1;
    },
    sendPush: (a, t, m) => (m.token === "ios-bad" ? Promise.resolve(apns) : delivered(a, t, m)),
  });
  assertEquals(invalidated, 0);
  assertEquals(result.body, { claimed: 3, sent: 2, failed: 1, skipped: 0, released: 0 });
  assertEquals(calls.slice(0, 4), [
    "claim 25",
    "finish 1 true [] android 401",
    "finish 2 true [t-2] null",
    "finish 3 true [t-3] null",
  ]);
});

Deno.test("dispatch bounds every FCM call by the time left, and stops a row between devices", async () => {
  let clock = 0;
  const timeouts: number[] = [];
  const { store, calls } = fakeStore([[row("1", ["a", "b", "c", "d"]), row("2")]]);
  const result = await dispatch({
    store,
    account,
    getAccessToken: () => Promise.resolve("access"),
    maxRunMillis: 25_000,
    now: () => clock,
    sendPush: (a, t, m, timeoutMillis) => {
      timeouts.push(timeoutMillis);
      clock += timeoutMillis; // every call hangs until its timeout
      return Promise.resolve({ ok: false, status: 0, unregistered: false, error: "TimeoutError" });
    },
  });
  // 25 s of budget: 10 s, 10 s, then the 5 s left; the 4th device is not tried.
  assertEquals(timeouts, [10_000, 10_000, 5_000]);
  assertEquals(clock, 25_000);
  // Row 1 fails (counted), row 2 was not started: released.
  assertEquals(result.body, { claimed: 2, sent: 0, failed: 1, skipped: 0, released: 1 });
  assertEquals(calls, [
    "claim 25",
    "finish 1 true [] android 0; android 0; android 0; run out of time",
    "release [2] true",
  ]);
});
