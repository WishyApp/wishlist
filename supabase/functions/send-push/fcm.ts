/** The fields of a Firebase service account JSON key this function needs. */
export interface ServiceAccount {
  project_id: string;
  client_email: string;
  private_key: string;
}

export interface PushMessage {
  token: string;
  title: string;
  body: string;
  /** The notification type, for the app. */
  type: string;
  /** Opened by the app on tap, a go_router location. */
  route: string;
  /** Android notification channel id, fixed and shared with the app. */
  channelId: string;
}

const scope = "https://www.googleapis.com/auth/firebase.messaging";
const tokenUrl = "https://oauth2.googleapis.com/token";

/** A Google or FCM call that hangs must not eat the whole run. */
const requestTimeoutMillis = 10_000;

/** A cached access token is renewed this long before it expires. */
const tokenRefreshMarginMillis = 60_000;

type Fetch = typeof fetch;

function base64UrlEncode(bytes: Uint8Array): string {
  let binary = "";
  for (const byte of bytes) binary += String.fromCharCode(byte);
  return btoa(binary).replaceAll("+", "-").replaceAll("/", "_").replace(/=+$/, "");
}

function importPrivateKey(pem: string): Promise<CryptoKey> {
  const body = pem
    .replace(/-----BEGIN PRIVATE KEY-----/, "")
    .replace(/-----END PRIVATE KEY-----/, "")
    .replace(/\s/g, "");
  const der = Uint8Array.from(atob(body), (c) => c.charCodeAt(0));
  return crypto.subtle.importKey(
    "pkcs8",
    der,
    { name: "RSASSA-PKCS1-v1_5", hash: "SHA-256" },
    false,
    ["sign"],
  );
}

/** The signed assertion Google exchanges for an access token (RS256). */
export async function createAssertion(
  account: ServiceAccount,
  nowSeconds = Math.floor(Date.now() / 1000),
): Promise<string> {
  const encoder = new TextEncoder();
  const header = { alg: "RS256", typ: "JWT" };
  const payload = {
    iss: account.client_email,
    scope,
    aud: tokenUrl,
    iat: nowSeconds,
    exp: nowSeconds + 60 * 60,
  };
  const signingInput = `${base64UrlEncode(encoder.encode(JSON.stringify(header)))}.${
    base64UrlEncode(encoder.encode(JSON.stringify(payload)))
  }`;
  const key = await importPrivateKey(account.private_key);
  const signature = await crypto.subtle.sign(
    "RSASSA-PKCS1-v1_5",
    key,
    encoder.encode(signingInput),
  );
  return `${signingInput}.${base64UrlEncode(new Uint8Array(signature))}`;
}

export interface AccessToken {
  token: string;
  /** Epoch milliseconds. */
  expiresAt: number;
}

export async function fetchAccessToken(
  account: ServiceAccount,
  fetchFn: Fetch = fetch,
  now: () => number = Date.now,
): Promise<AccessToken> {
  const response = await fetchFn(tokenUrl, {
    method: "POST",
    headers: { "Content-Type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({
      grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
      assertion: await createAssertion(account, Math.floor(now() / 1000)),
    }),
    signal: AbortSignal.timeout(requestTimeoutMillis),
  });
  if (!response.ok) {
    throw new Error(`Google token exchange failed: ${response.status} ${await response.text()}`);
  }
  const { access_token: token, expires_in: expiresIn } = await response.json();
  const lifetimeSeconds = typeof expiresIn === "number" && expiresIn > 0 ? expiresIn : 3600;
  return { token, expiresAt: now() + lifetimeSeconds * 1000 };
}

// Kept by a warm isolate between requests: one token exchange per hour, not
// one per run.
let cachedToken: { clientEmail: string; token: AccessToken } | undefined;

/** An access token for account, from the cache while it has more than a minute left. */
export async function getAccessToken(
  account: ServiceAccount,
  fetchFn: Fetch = fetch,
  now: () => number = Date.now,
): Promise<string> {
  if (
    cachedToken !== undefined &&
    cachedToken.clientEmail === account.client_email &&
    now() < cachedToken.token.expiresAt - tokenRefreshMarginMillis
  ) {
    return cachedToken.token.token;
  }
  const token = await fetchAccessToken(account, fetchFn, now);
  cachedToken = { clientEmail: account.client_email, token };
  return token.token;
}

/** For the tests. */
export function clearAccessTokenCache(): void {
  cachedToken = undefined;
}

/**
 * The Firebase project of the app (project_id of google-services.json and
 * GoogleService-Info.plist). Overridden by the optional FIREBASE_PROJECT_ID.
 */
export const firebaseProjectId = "stellar-vista-431308-t4";

/**
 * The three fields of the service account the function needs, all non-empty
 * strings, and a project_id that is the one of the app. Pinning the project is
 * what makes a 403 SENDER_ID_MISMATCH mean a foreign token (any user can
 * register one) and never a wrong configuration.
 */
export function isConfigured(account: unknown, expectedProjectId: string = firebaseProjectId): account is ServiceAccount {
  if (typeof account !== "object" || account === null) return false;
  const a = account as Record<string, unknown>;
  return ["project_id", "client_email", "private_key"].every(
    (key) => typeof a[key] === "string" && (a[key] as string).trim() !== "",
  ) && (a.project_id as string).trim() === expectedProjectId;
}

/** The FCM v1 request body: a visible notification plus type and route as data. */
export function fcmRequestBody(message: PushMessage) {
  return {
    message: {
      token: message.token,
      notification: { title: message.title, body: message.body },
      data: { type: message.type, route: message.route },
      android: { notification: { channel_id: message.channelId, icon: "ic_notification" } },
      apns: { payload: { aps: { sound: "default" } } },
    },
  };
}

export type SendResult =
  | { ok: true; name: string }
  // unregistered: the token is dead (app uninstalled, token rotated) and must be deleted.
  | {
    ok: false;
    status: number;
    unregistered: boolean;
    /**
     * FCM refused the access token itself (401 / UNAUTHENTICATED: a key
     * rotated or revoked, the cached token is dead): nothing to do with the
     * message or the device.
     */
    unauthenticated?: boolean;
    error: string;
  };

/**
 * Whether an FCM error means the token will never work again: delete it.
 * UNREGISTERED, 404 with that errorCode (app uninstalled, token rotated), 400 INVALID_ARGUMENT
 * about the registration token itself (not about another field of the
 * message), 403 SENDER_ID_MISMATCH (a token of another Firebase project: the
 * service account is pinned to ours, see isConfigured, so it is foreign).
 */
export function isDeadToken(status: number, body: string): boolean {
  // A 404 alone is not enough: a wrong or missing project_id answers 404 too,
  // and every token would be deleted. Only the FCM errorCode says the token is dead.
  if (body.includes("UNREGISTERED")) return true;
  if (status === 403) return body.includes("SENDER_ID_MISMATCH");
  if (status === 400 && body.includes("INVALID_ARGUMENT")) {
    let message = body;
    try {
      message = String(JSON.parse(body)?.error?.message ?? "");
    } catch (_error) {
      // Not JSON: look at the raw body.
    }
    return /registration token/i.test(message) || body.includes('"message.token"');
  }
  return false;
}

/**
 * Whether FCM refused the access token (see SendResult.unauthenticated).
 * A 401 / UNAUTHENTICATED that carries an FCM errorCode in its details is about
 * the message, not the token: THIRD_PARTY_AUTH_ERROR is a missing or invalid
 * APNs key or certificate, for one iOS device. Only a 401 without an FCM
 * errorCode (Google's own ACCESS_TOKEN_EXPIRED and the like) is the token.
 */
export function isAuthRejected(status: number, body: string): boolean {
  if (status !== 401 && !body.includes("UNAUTHENTICATED")) return false;
  try {
    const details = JSON.parse(body)?.error?.details;
    if (Array.isArray(details) && details.some((d) => typeof d?.errorCode === "string")) {
      return false;
    }
  } catch (_error) {
    // Not JSON: it is the token.
  }
  return true;
}

export async function sendPush(
  account: ServiceAccount,
  accessToken: string,
  message: PushMessage,
  fetchFn: Fetch = fetch,
  timeoutMillis: number = requestTimeoutMillis,
): Promise<SendResult> {
  const response = await fetchFn(
    `https://fcm.googleapis.com/v1/projects/${account.project_id}/messages:send`,
    {
      method: "POST",
      headers: {
        Authorization: `Bearer ${accessToken}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify(fcmRequestBody(message)),
      signal: AbortSignal.timeout(Math.min(timeoutMillis, requestTimeoutMillis)),
    },
  );
  if (response.ok) {
    const { name } = await response.json();
    return { ok: true, name };
  }
  const error = await response.text();
  return {
    ok: false,
    status: response.status,
    unregistered: isDeadToken(response.status, error),
    unauthenticated: isAuthRejected(response.status, error),
    error,
  };
}
