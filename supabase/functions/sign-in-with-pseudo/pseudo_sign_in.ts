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
// Verified on 2026-11-20 on the dev project: the Supabase/Cloudflare edge
// overwrites `sb-forwarded-for`, `cf-connecting-ip` and `x-forwarded-for` with
// the real client IP and drops client-supplied values, so these headers cannot
// be spoofed.
export function clientIp(headers: Headers): string | null {
  for (const name of ["sb-forwarded-for", "cf-connecting-ip"]) {
    const first = headers.get(name)?.split(",")[0].trim();
    if (first) return first;
  }
  return null;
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

// Maps an error thrown by a Supabase Auth call: a GoTrue error (numeric
// `status`) keeps its status, code and message so the app handles it as a
// direct sign-in; anything else is an opaque 500. A 401 or 403 means Auth
// refused the function's own API key (SB_SECRET_KEY revoked or wrong), not
// the user's credentials: also a 500, so it never reads as a wrong password.
export function errorToResponse(error: unknown): ErrorResponse {
  if (typeof error === "object" && error !== null) {
    const { status, code, message } = error as Record<string, unknown>;
    if (
      typeof status === "number" && Number.isInteger(status) &&
      status >= 400 && status <= 599 && status !== 401 && status !== 403 &&
      typeof message === "string"
    ) {
      return {
        status,
        body: { code: typeof code === "string" ? code : null, message },
      };
    }
  }
  return {
    status: 500,
    body: { code: "unexpected_failure", message: "Sign-in failed" },
  };
}
