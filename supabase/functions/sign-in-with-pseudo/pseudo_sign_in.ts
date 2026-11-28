// Pure helpers of the sign-in-with-pseudo function, kept free of network and
// Deno APIs so they can be unit-tested.

// profiles.pseudo is capped at 50 characters (profiles_pseudo_max_length),
// counted like Postgres char_length: in code points, not UTF-16 units.
export const MAX_PSEUDO_LENGTH = 50;
// Generous cap on the password, only there to refuse absurd payloads.
export const MAX_PASSWORD_LENGTH = 1024;

export interface SignInBody {
  pseudo: string;
  password: string;
}

export type ValidationResult =
  | { ok: true; value: SignInBody }
  | { ok: false; message: string };

export function parseSignInBody(body: unknown): ValidationResult {
  if (typeof body !== "object" || body === null || Array.isArray(body)) {
    return { ok: false, message: "Body must be a JSON object" };
  }
  const { pseudo, password } = body as Record<string, unknown>;
  if (typeof pseudo !== "string" || typeof password !== "string") {
    return { ok: false, message: "pseudo and password must be strings" };
  }
  const trimmedPseudo = pseudo.trim();
  if (trimmedPseudo.length === 0 || password.length === 0) {
    return { ok: false, message: "pseudo and password must not be empty" };
  }
  if ([...trimmedPseudo].length > MAX_PSEUDO_LENGTH) {
    return { ok: false, message: "pseudo is too long" };
  }
  if (password.length > MAX_PASSWORD_LENGTH) {
    return { ok: false, message: "password is too long" };
  }
  return { ok: true, value: { pseudo: trimmedPseudo, password } };
}

// End-user IP, to forward to Supabase Auth so its rate limits apply per user
// instead of per Edge Function IP.
// Only `cf-connecting-ip` is read: Cloudflare documents that its edge sets it
// to the connecting IP and overwrites any value sent by the client. On
// 2026-11-20, on the dev project, the edge also overwrote `sb-forwarded-for`
// and `x-forwarded-for`, but that is not documented, so a platform change
// could let a client forge them and get a new rate limit on every request.
// Null when the header is missing: the caller then refuses the sign-in, since
// Auth would rate-limit on the function IP, shared by all users.
export function clientIp(headers: Headers): string | null {
  return headers.get("cf-connecting-ip")?.trim() || null;
}

export interface ErrorResponse {
  status: number;
  body: { code: string | null; message: string };
}

// What GoTrue answers for a wrong password. Also used for an unknown pseudo,
// so the response body does not tell whether a pseudo exists (the response
// time still can, but pseudos are public anyway through user search).
export function invalidCredentialsResponse(): ErrorResponse {
  return {
    status: 400,
    body: { code: "invalid_credentials", message: "Invalid login credentials" },
  };
}

export function validationFailedResponse(message: string): ErrorResponse {
  return { status: 400, body: { code: "validation_failed", message } };
}

// Messages sent back for a GoTrue error, by code. Auth's own message is never
// passed on: a hook or a future GoTrue version could put the email in it, and
// this function exists so that a pseudo never gives its email away. The app
// only relies on the status and the code.
const MESSAGES_BY_CODE: Record<string, string> = {
  invalid_credentials: "Invalid login credentials",
  email_not_confirmed: "Email not confirmed",
  over_request_rate_limit: "Too many requests",
};

// GoTrue codes are snake_case identifiers: anything else is dropped, so the
// code cannot carry data either.
const CODE_PATTERN = /^[a-z0-9_]{1,64}$/;

// The error code if it is a GoTrue-like identifier, null otherwise. Used for
// both the response and the logs: an abnormal code (from a hook, say) could
// hold the email.
export function safeErrorCode(code: unknown): string | null {
  return typeof code === "string" && CODE_PATTERN.test(code) ? code : null;
}

// What is logged when an Auth call fails: status, sanitized code and error
// name only. The message could echo the email, and so could a raw code.
export function authErrorLogFields(
  error: unknown,
): [status: number | null, code: string | null, name: string | null] {
  if (typeof error !== "object" || error === null) return [null, null, null];
  const { status, code, name } = error as Record<string, unknown>;
  return [
    typeof status === "number" ? status : null,
    safeErrorCode(code),
    typeof name === "string" ? name : null,
  ];
}

function messageFor(status: number, code: string | null): string {
  // Own properties only: `in` would also match `constructor` or `__proto__`,
  // inherited from Object.prototype, and return a function or an object.
  if (code !== null && Object.hasOwn(MESSAGES_BY_CODE, code)) {
    return MESSAGES_BY_CODE[code];
  }
  if (status === 429) return "Too many requests";
  if (status >= 500) return "Sign-in failed";
  return "Sign-in refused";
}

// Maps an error thrown by a Supabase Auth call: a GoTrue error (numeric
// `status`) keeps its status and code so the app handles it as a direct
// sign-in, with a fixed message; anything else is an opaque 500. A 401 or 403
// means Auth refused the function's own API key (SB_SECRET_KEY revoked or
// wrong), not the user's credentials: also a 500, so it never reads as a
// wrong password.
export function errorToResponse(error: unknown): ErrorResponse {
  if (typeof error === "object" && error !== null) {
    const { status, code } = error as Record<string, unknown>;
    if (
      typeof status === "number" && Number.isInteger(status) &&
      status >= 400 && status <= 599 && status !== 401 && status !== 403
    ) {
      const safeCode = safeErrorCode(code);
      return {
        status,
        body: { code: safeCode, message: messageFor(status, safeCode) },
      };
    }
  }
  return {
    status: 500,
    body: { code: "unexpected_failure", message: "Sign-in failed" },
  };
}
