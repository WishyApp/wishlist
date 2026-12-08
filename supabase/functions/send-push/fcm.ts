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

export async function fetchAccessToken(account: ServiceAccount): Promise<string> {
  const response = await fetch(tokenUrl, {
    method: "POST",
    headers: { "Content-Type": "application/x-www-form-urlencoded" },
    body: new URLSearchParams({
      grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
      assertion: await createAssertion(account),
    }),
  });
  if (!response.ok) {
    throw new Error(`Google token exchange failed: ${response.status} ${await response.text()}`);
  }
  const { access_token: accessToken } = await response.json();
  return accessToken;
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
  | { ok: false; status: number; unregistered: boolean; error: string };

export async function sendPush(
  account: ServiceAccount,
  accessToken: string,
  message: PushMessage,
): Promise<SendResult> {
  const response = await fetch(
    `https://fcm.googleapis.com/v1/projects/${account.project_id}/messages:send`,
    {
      method: "POST",
      headers: {
        Authorization: `Bearer ${accessToken}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify(fcmRequestBody(message)),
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
    unregistered: response.status === 404 || error.includes("UNREGISTERED"),
    error,
  };
}
