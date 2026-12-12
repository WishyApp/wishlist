import { assert, assertEquals } from "jsr:@std/assert@1";
import {
  clearAccessTokenCache,
  createAssertion,
  fcmRequestBody,
  getAccessToken,
  firebaseProjectId,
  isConfigured,
  isDeadToken,
  sendPush,
  type ServiceAccount,
} from "./fcm.ts";

Deno.test("fcmRequestBody carries channel, icon, route, type", () => {
  assertEquals(
    fcmRequestBody({
      token: "t",
      title: "Hi",
      body: "There",
      type: "friend_request",
      route: "/?tab=1",
      channelId: "friends",
    }),
    {
      message: {
        token: "t",
        notification: { title: "Hi", body: "There" },
        data: { type: "friend_request", route: "/?tab=1" },
        android: { notification: { channel_id: "friends", icon: "ic_notification" } },
        apns: { payload: { aps: { sound: "default" } } },
      },
    },
  );
});

Deno.test("createAssertion signs an RS256 JWT verifiable with the public key", async () => {
  const { privateKey, publicKey } = await crypto.subtle.generateKey(
    {
      name: "RSASSA-PKCS1-v1_5",
      modulusLength: 2048,
      publicExponent: new Uint8Array([1, 0, 1]),
      hash: "SHA-256",
    },
    true,
    ["sign", "verify"],
  );
  const pkcs8 = new Uint8Array(await crypto.subtle.exportKey("pkcs8", privateKey));
  const pem = `-----BEGIN PRIVATE KEY-----\n${btoa(String.fromCharCode(...pkcs8))}\n-----END PRIVATE KEY-----\n`;

  const jwt = await createAssertion(
    { project_id: "p", client_email: "sa@p.iam.gserviceaccount.com", private_key: pem },
    1000,
  );

  const [header, payload, signature] = jwt.split(".");
  const decode = (part: string) =>
    Uint8Array.from(
      atob(part.replaceAll("-", "+").replaceAll("_", "/") + "=".repeat((4 - (part.length % 4)) % 4)),
      (c) => c.charCodeAt(0),
    );
  const valid = await crypto.subtle.verify(
    "RSASSA-PKCS1-v1_5",
    publicKey,
    decode(signature),
    new TextEncoder().encode(`${header}.${payload}`),
  );
  assertEquals(valid, true);
  assertEquals(JSON.parse(new TextDecoder().decode(decode(payload))), {
    iss: "sa@p.iam.gserviceaccount.com",
    scope: "https://www.googleapis.com/auth/firebase.messaging",
    aud: "https://oauth2.googleapis.com/token",
    iat: 1000,
    exp: 4600,
  });
});

async function testAccount(clientEmail = "sa@p.iam.gserviceaccount.com"): Promise<ServiceAccount> {
  const { privateKey } = await crypto.subtle.generateKey(
    {
      name: "RSASSA-PKCS1-v1_5",
      modulusLength: 2048,
      publicExponent: new Uint8Array([1, 0, 1]),
      hash: "SHA-256",
    },
    true,
    ["sign", "verify"],
  );
  const pkcs8 = new Uint8Array(await crypto.subtle.exportKey("pkcs8", privateKey));
  const pem = `-----BEGIN PRIVATE KEY-----\n${btoa(String.fromCharCode(...pkcs8))}\n-----END PRIVATE KEY-----\n`;
  return { project_id: "p", client_email: clientEmail, private_key: pem };
}

const message = {
  token: "tok",
  title: "Hi",
  body: "There",
  type: "friend_request",
  route: "/",
  channelId: "friends",
};

/** A fetch answering status and body, recording the requests it got. */
function fakeFetch(status: number, body: string, requests: RequestInit[] = []): typeof fetch {
  return ((_input: string | URL | Request, init?: RequestInit) => {
    requests.push(init ?? {});
    return Promise.resolve(new Response(body, { status }));
  }) as typeof fetch;
}

const fcmError = (code: number, status: string, message: string, errorCode?: string) =>
  JSON.stringify({
    error: {
      code,
      message,
      status,
      details: errorCode === undefined
        ? []
        : [{ "@type": "type.googleapis.com/google.firebase.fcm.v1.FcmError", errorCode }],
    },
  });

Deno.test("isDeadToken: the dead token answers of FCM", () => {
  assertEquals(isDeadToken(404, fcmError(404, "NOT_FOUND", "Requested entity was not found.", "UNREGISTERED")), true);
  assertEquals(isDeadToken(400, fcmError(400, "INVALID_ARGUMENT", "The registration token is not a valid FCM registration token", "INVALID_ARGUMENT")), true);
  // The project is pinned (isConfigured): a sender mismatch is a foreign token.
  assertEquals(isDeadToken(403, fcmError(403, "PERMISSION_DENIED", "SenderId mismatch", "SENDER_ID_MISMATCH")), true);
});

Deno.test("isDeadToken: other errors keep the token", () => {
  // INVALID_ARGUMENT about another field of the message.
  assertEquals(isDeadToken(400, fcmError(400, "INVALID_ARGUMENT", "Invalid value at 'message.data[0].value'", "INVALID_ARGUMENT")), false);
  assertEquals(isDeadToken(403, fcmError(403, "PERMISSION_DENIED", "Permission denied")), false);
  assertEquals(isDeadToken(401, fcmError(401, "UNAUTHENTICATED", "Request had invalid authentication credentials.")), false);
  // A 404 without the UNREGISTERED errorCode (a wrong project_id): the token stays.
  assertEquals(isDeadToken(404, fcmError(404, "NOT_FOUND", "Requested entity was not found.")), false);
  assertEquals(isDeadToken(404, "Not Found"), false);
  assertEquals(isDeadToken(429, fcmError(429, "RESOURCE_EXHAUSTED", "Quota exceeded", "QUOTA_EXCEEDED")), false);
  assertEquals(isDeadToken(500, "Internal error"), false);
});

Deno.test("sendPush: a 400 about the registration token is a dead token", async () => {
  const result = await sendPush(
    await testAccount(),
    "access",
    message,
    fakeFetch(400, fcmError(400, "INVALID_ARGUMENT", "The registration token is not a valid FCM registration token", "INVALID_ARGUMENT")),
  );
  assertEquals(result.ok, false);
  assert(!result.ok && result.unregistered);
});

Deno.test("sendPush: a 403 SENDER_ID_MISMATCH is a foreign token, deleted like an UNREGISTERED one", async () => {
  const result = await sendPush(
    await testAccount(),
    "access",
    message,
    fakeFetch(403, fcmError(403, "PERMISSION_DENIED", "SenderId mismatch", "SENDER_ID_MISMATCH")),
  );
  assert(!result.ok && result.unregistered);
});

Deno.test("sendPush: a 503 keeps the token, the request has a timeout", async () => {
  const requests: RequestInit[] = [];
  const result = await sendPush(await testAccount(), "access", message, fakeFetch(503, "Unavailable", requests));
  assert(!result.ok && !result.unregistered && result.status === 503);
  assert(requests[0].signal instanceof AbortSignal);
});

Deno.test("sendPush: a 401 UNAUTHENTICATED is flagged, a 503 and a dead token are not", async () => {
  const unauthenticated = await sendPush(
    await testAccount(),
    "access",
    message,
    fakeFetch(401, fcmError(401, "UNAUTHENTICATED", "Request had invalid authentication credentials.")),
  );
  assert(!unauthenticated.ok && unauthenticated.unauthenticated === true && !unauthenticated.unregistered);
  const unavailable = await sendPush(await testAccount(), "access", message, fakeFetch(503, "Unavailable"));
  assert(!unavailable.ok && unavailable.unauthenticated === false);
  const dead = await sendPush(
    await testAccount(),
    "access",
    message,
    fakeFetch(404, fcmError(404, "NOT_FOUND", "Requested entity was not found.", "UNREGISTERED")),
  );
  assert(!dead.ok && dead.unauthenticated === false && dead.unregistered);
});

Deno.test("sendPush: a 401 with an FCM errorCode (THIRD_PARTY_AUTH_ERROR) is about the device, not the access token", async () => {
  const result = await sendPush(
    await testAccount(),
    "access",
    message,
    fakeFetch(401, fcmError(401, "UNAUTHENTICATED", "APNs credentials are invalid", "THIRD_PARTY_AUTH_ERROR")),
  );
  assert(!result.ok && result.unauthenticated === false && !result.unregistered && result.status === 401);
});

Deno.test("sendPush: the call is aborted at the timeout given", async () => {
  // A fetch that never answers, until its signal aborts.
  const hanging = ((_input: string | URL | Request, init?: RequestInit) =>
    new Promise<Response>((_resolve, reject) => {
      init?.signal?.addEventListener("abort", () => reject(init.signal?.reason));
    })) as typeof fetch;
  const startedAt = Date.now();
  let name = "";
  try {
    await sendPush(await testAccount(), "access", message, hanging, 200);
  } catch (error) {
    name = error instanceof Error ? error.name : "";
  }
  const elapsed = Date.now() - startedAt;
  assertEquals(name, "TimeoutError");
  assert(elapsed >= 150 && elapsed < 5_000, `aborted after ${elapsed} ms`);
});

Deno.test("getAccessToken: cached until a minute before it expires", async () => {
  clearAccessTokenCache();
  const account = await testAccount();
  let clock = 1_000_000;
  let exchanges = 0;
  const requests: RequestInit[] = [];
  const tokenFetch = ((_input: string | URL | Request, init?: RequestInit) => {
    exchanges += 1;
    requests.push(init ?? {});
    return Promise.resolve(
      new Response(JSON.stringify({ access_token: `token-${exchanges}`, expires_in: 3600 }), { status: 200 }),
    );
  }) as typeof fetch;
  const now = () => clock;

  assertEquals(await getAccessToken(account, tokenFetch, now), "token-1");
  assert(requests[0].signal instanceof AbortSignal);
  clock += 3600_000 - 61_000;
  assertEquals(await getAccessToken(account, tokenFetch, now), "token-1");
  clock += 2_000;
  assertEquals(await getAccessToken(account, tokenFetch, now), "token-2");
  assertEquals(exchanges, 2);

  // Another service account does not reuse the token.
  assertEquals(await getAccessToken(await testAccount("other@p.iam.gserviceaccount.com"), tokenFetch, now), "token-3");
  clearAccessTokenCache();
});

Deno.test("getAccessToken: a failed exchange is not cached", async () => {
  clearAccessTokenCache();
  const account = await testAccount();
  let calls = 0;
  const failing = ((_input: string | URL | Request, _init?: RequestInit) => {
    calls += 1;
    return Promise.resolve(new Response("nope", { status: 500 }));
  }) as typeof fetch;
  let threw = false;
  try {
    await getAccessToken(account, failing);
  } catch (_error) {
    threw = true;
  }
  assert(threw);
  const ok = fakeFetch(200, JSON.stringify({ access_token: "fresh", expires_in: 3600 }));
  assertEquals(await getAccessToken(account, ok), "fresh");
  assertEquals(calls, 1);
  clearAccessTokenCache();
});

Deno.test("isConfigured: project_id, client_email and private_key must be non-empty strings", () => {
  const ok = { project_id: "p", client_email: "sa@p", private_key: "k" };
  assertEquals(isConfigured(ok, "p"), true);
  assertEquals(isConfigured({ ...ok, project_id: "" }, "p"), false);
  assertEquals(isConfigured({ ...ok, client_email: undefined }, "p"), false);
  assertEquals(isConfigured({ ...ok, private_key: 7 }, "p"), false);
  assertEquals(isConfigured({ ...ok, project_id: "  " }, "p"), false);
  assertEquals(isConfigured(null, "p"), false);
  assertEquals(isConfigured("x", "p"), false);
});

Deno.test("isConfigured: the project_id must be the one of the app (default, or the override)", () => {
  const ok = { project_id: firebaseProjectId, client_email: "sa@p", private_key: "k" };
  assertEquals(isConfigured(ok), true);
  assertEquals(isConfigured({ ...ok, project_id: "another-project" }), false);
  assertEquals(isConfigured({ ...ok, project_id: "another-project" }, "another-project"), true);
  assertEquals(isConfigured(ok, "another-project"), false);
});
