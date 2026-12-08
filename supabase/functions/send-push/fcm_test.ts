import { assertEquals } from "jsr:@std/assert@1";
import { createAssertion, fcmRequestBody } from "./fcm.ts";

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
