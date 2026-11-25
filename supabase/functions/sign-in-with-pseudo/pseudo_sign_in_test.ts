import { assertEquals } from "https://deno.land/std@0.168.0/testing/asserts.ts";
import {
  authErrorLogFields,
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

Deno.test("clientIp reads cf-connecting-ip", () => {
  assertEquals(clientIp(new Headers({ "cf-connecting-ip": " 2.2.2.2 " })), "2.2.2.2");
});

Deno.test("clientIp ignores the headers the platform does not document", () => {
  const headers = new Headers({
    "sb-forwarded-for": "1.1.1.1",
    "x-forwarded-for": "3.3.3.3",
    "cf-connecting-ip": "2.2.2.2",
  });
  assertEquals(clientIp(headers), "2.2.2.2");
  headers.delete("cf-connecting-ip");
  assertEquals(clientIp(headers), null);
});

Deno.test("clientIp is null without the header or with a blank one", () => {
  assertEquals(clientIp(new Headers()), null);
  assertEquals(clientIp(new Headers({ "cf-connecting-ip": "  " })), null);
});

Deno.test("errorToResponse keeps the status and code of a GoTrue error", () => {
  assertEquals(
    errorToResponse({ status: 429, code: "over_request_rate_limit", message: "Too many" }),
    { status: 429, body: { code: "over_request_rate_limit", message: "Too many requests" } },
  );
  assertEquals(
    errorToResponse({ status: 400, code: "invalid_credentials", message: "Invalid login credentials" }),
    invalidCredentialsResponse(),
  );
  assertEquals(
    errorToResponse({ status: 400, code: "email_not_confirmed", message: "x" }),
    { status: 400, body: { code: "email_not_confirmed", message: "Email not confirmed" } },
  );
});

Deno.test("errorToResponse never passes Auth's message on", () => {
  const email = "victim@example.com";
  for (const error of [
    { status: 400, code: "some_new_code", message: email },
    { status: 422, code: "hook_failed", message: `No sign-in for ${email}` },
    { status: 429, message: email },
    { status: 500, code: "unexpected_failure", message: email },
    { status: 400, code: email, message: email },
  ]) {
    const response = errorToResponse(error);
    assertEquals(JSON.stringify(response).includes(email), false);
    assertEquals(response.status, error.status);
  }
  assertEquals(errorToResponse({ status: 400, code: "some_new_code", message: email }).body, {
    code: "some_new_code",
    message: "Sign-in refused",
  });
});

Deno.test("errorToResponse uses a null code when GoTrue sends none or an odd one", () => {
  assertEquals(errorToResponse({ status: 500, message: "boom" }), {
    status: 500,
    body: { code: null, message: "Sign-in failed" },
  });
  assertEquals(errorToResponse({ status: 400, code: "Bad Code!" }).body.code, null);
  assertEquals(errorToResponse({ status: 400, code: 42 }).body.code, null);
});

Deno.test("errorToResponse ignores codes inherited from Object.prototype", () => {
  for (const code of ["constructor", "__proto__"]) {
    assertEquals(errorToResponse({ status: 400, code, message: "x" }), {
      status: 400,
      body: { code, message: "Sign-in refused" },
    });
  }
  assertEquals(errorToResponse({ status: 500, code: "constructor" }).body.message, "Sign-in failed");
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
  assertEquals(errorToResponse({ status: 400.5, message: "x" }), expected);
  assertEquals(errorToResponse({ status: 200, message: "x" }), expected);
  // Auth unreachable: supabase-js throws an AuthRetryableFetchError, status 0.
  assertEquals(
    errorToResponse({ name: "AuthRetryableFetchError", status: 0, message: "x" }),
    expected,
  );
  assertEquals(errorToResponse(null), expected);
  assertEquals(errorToResponse("oops"), expected);
});

Deno.test("invalidCredentialsResponse matches GoTrue", () => {
  assertEquals(invalidCredentialsResponse(), {
    status: 400,
    body: { code: "invalid_credentials", message: "Invalid login credentials" },
  });
});

Deno.test("authErrorLogFields never logs an email-looking code or the message", () => {
  const email = "victim@example.com";
  const fields = authErrorLogFields({
    status: 500,
    code: email,
    name: "AuthApiError",
    message: email,
  });
  assertEquals(fields, [500, null, "AuthApiError"]);
  assertEquals(JSON.stringify(fields).includes(email), false);
});

Deno.test("authErrorLogFields keeps a GoTrue code and copes with odd errors", () => {
  assertEquals(
    authErrorLogFields({ status: 503, code: "unexpected_failure", name: "AuthApiError" }),
    [503, "unexpected_failure", "AuthApiError"],
  );
  assertEquals(authErrorLogFields({ status: 0, name: "AuthRetryableFetchError" }), [
    0,
    null,
    "AuthRetryableFetchError",
  ]);
  assertEquals(authErrorLogFields(null), [null, null, null]);
  assertEquals(authErrorLogFields("boom"), [null, null, null]);
});
