import { assertEquals } from "https://deno.land/std@0.168.0/testing/asserts.ts";
import {
  clientIp,
  errorToResponse,
  invalidCredentialsResponse,
  MAX_PASSWORD_LENGTH,
  MAX_PSEUDO_LENGTH,
  parseSignInBody,
} from "./pseudo_sign_in.ts";

Deno.test("parseSignInBody accepts a valid body and trims the pseudo", () => {
  assertEquals(parseSignInBody({ pseudo: "  alice ", password: " pwd " }), {
    ok: true,
    value: { pseudo: "alice", password: " pwd " },
  });
});

Deno.test("parseSignInBody refuses a missing field", () => {
  assertEquals(parseSignInBody({ pseudo: "alice" }).ok, false);
  assertEquals(parseSignInBody({ password: "pwd" }).ok, false);
  assertEquals(parseSignInBody({}).ok, false);
});

Deno.test("parseSignInBody refuses a body that is not an object", () => {
  for (const body of [null, undefined, "x", 3, []]) {
    assertEquals(parseSignInBody(body).ok, false);
  }
});

Deno.test("parseSignInBody refuses empty or blank values", () => {
  assertEquals(parseSignInBody({ pseudo: "", password: "pwd" }).ok, false);
  assertEquals(parseSignInBody({ pseudo: "   ", password: "pwd" }).ok, false);
  assertEquals(parseSignInBody({ pseudo: "alice", password: "" }).ok, false);
});

Deno.test("parseSignInBody refuses non-string values", () => {
  assertEquals(parseSignInBody({ pseudo: 1, password: "pwd" }).ok, false);
  assertEquals(parseSignInBody({ pseudo: "alice", password: null }).ok, false);
  assertEquals(parseSignInBody({ pseudo: ["a"], password: {} }).ok, false);
});

Deno.test("parseSignInBody caps lengths", () => {
  const maxPseudo = "a".repeat(MAX_PSEUDO_LENGTH);
  const maxPassword = "p".repeat(MAX_PASSWORD_LENGTH);
  assertEquals(parseSignInBody({ pseudo: maxPseudo, password: maxPassword }).ok, true);
  assertEquals(parseSignInBody({ pseudo: maxPseudo + "a", password: "pwd" }).ok, false);
  assertEquals(parseSignInBody({ pseudo: "alice", password: maxPassword + "p" }).ok, false);
  // Padding does not count: the pseudo is trimmed first.
  assertEquals(parseSignInBody({ pseudo: ` ${maxPseudo} `, password: "pwd" }).ok, true);
});

Deno.test("parseSignInBody counts the pseudo in characters, like Postgres", () => {
  // Each emoji is one character for char_length but two UTF-16 units.
  const emojis = "🎁".repeat(MAX_PSEUDO_LENGTH);
  assertEquals(parseSignInBody({ pseudo: emojis, password: "pwd" }).ok, true);
  assertEquals(parseSignInBody({ pseudo: emojis + "🎁", password: "pwd" }).ok, false);
});

Deno.test("clientIp prefers sb-forwarded-for", () => {
  const headers = new Headers({
    "sb-forwarded-for": "1.1.1.1",
    "cf-connecting-ip": "2.2.2.2",
  });
  assertEquals(clientIp(headers), "1.1.1.1");
});

Deno.test("clientIp falls back to cf-connecting-ip", () => {
  assertEquals(clientIp(new Headers({ "cf-connecting-ip": " 2.2.2.2 " })), "2.2.2.2");
});

Deno.test("clientIp is null without a header or with a blank one", () => {
  assertEquals(clientIp(new Headers()), null);
  assertEquals(clientIp(new Headers({ "sb-forwarded-for": "  " })), null);
});

Deno.test("clientIp takes the first entry of a list", () => {
  assertEquals(
    clientIp(new Headers({ "sb-forwarded-for": "1.1.1.1, 3.3.3.3" })),
    "1.1.1.1",
  );
});

Deno.test("errorToResponse passes a GoTrue error through", () => {
  assertEquals(
    errorToResponse({ status: 429, code: "over_request_rate_limit", message: "Too many" }),
    { status: 429, body: { code: "over_request_rate_limit", message: "Too many" } },
  );
  assertEquals(
    errorToResponse({ status: 400, code: "invalid_credentials", message: "Invalid login credentials" }),
    invalidCredentialsResponse(),
  );
});

Deno.test("errorToResponse uses a null code when GoTrue sends none", () => {
  assertEquals(errorToResponse({ status: 500, message: "boom" }), {
    status: 500,
    body: { code: null, message: "boom" },
  });
});

Deno.test("errorToResponse turns any other error into a 500", () => {
  const expected = {
    status: 500,
    body: { code: "unexpected_failure", message: "Sign-in failed" },
  };
  assertEquals(errorToResponse(new Error("secret@example.com")), expected);
  // Auth refusing the function's API key is not a credentials problem.
  assertEquals(errorToResponse({ status: 401, code: "no_authorization", message: "x" }), expected);
  assertEquals(errorToResponse({ status: 403, code: "bad_jwt", message: "x" }), expected);
  assertEquals(errorToResponse({ status: "400", message: "x" }), expected);
  assertEquals(errorToResponse({ status: 200, message: "x" }), expected);
  assertEquals(errorToResponse(null), expected);
  assertEquals(errorToResponse("oops"), expected);
});

Deno.test("invalidCredentialsResponse matches GoTrue", () => {
  assertEquals(invalidCredentialsResponse(), {
    status: 400,
    body: { code: "invalid_credentials", message: "Invalid login credentials" },
  });
});
