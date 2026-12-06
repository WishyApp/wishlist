// Link Preview Edge Function: lecture directe de la page (OG / meta) puis Jina Reader en fallback, renvoie title + imageUrl + prix et devise (quand la page les expose).
import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { createClient } from "npm:@supabase/supabase-js@2.119.0";
import { acceptLanguageFor, normalizeLocale } from "./accept_language.ts";
import {
  collectWithin,
  emptyPreviewResult,
  errorName,
  fetchPreview,
  PREVIEW_TIMEOUT_MS,
} from "./fetch_preview.ts";
import { assertPublicUrl, UrlRejectedError } from "./url_guard.ts";

const CORS_HEADERS = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};

function jsonError(error: string, status: number): Response {
  return new Response(JSON.stringify({ error }), {
    status,
    headers: { ...CORS_HEADERS, "Content-Type": "application/json" },
  });
}

/**
 * Vrai si la requête porte le JWT d'un utilisateur connecté. La clé anon est
 * aussi un JWT valide pour la plateforme (verify_jwt) : seul getUser() la
 * distingue d'une vraie session.
 */
async function isAuthenticatedUser(req: Request): Promise<boolean> {
  const token = req.headers.get("Authorization")?.replace(/^Bearer\s+/i, "");
  if (!token) return false;
  const supabase = createClient(
    Deno.env.get("SUPABASE_URL")!,
    Deno.env.get("SUPABASE_ANON_KEY")!,
    { auth: { persistSession: false, autoRefreshToken: false } },
  );
  const { data, error } = await supabase.auth.getUser(token);
  return !error && !!data.user;
}

serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response(null, { headers: CORS_HEADERS });
  }

  try {
    if (!(await isAuthenticatedUser(req))) return jsonError("Unauthorized", 401);

    const { url, locale } = (await req.json()) as { url?: string; locale?: unknown };
    if (!url || typeof url !== "string") return jsonError("Invalid or missing url", 400);

    const targetUrl = url.trim();
    try {
      await assertPublicUrl(targetUrl);
    } catch (e) {
      if (e instanceof UrlRejectedError) return jsonError(e.message, 400);
      throw e;
    }
    const acceptLanguage = acceptLanguageFor(locale);
    const maxAttempts = 2;
    let result = emptyPreviewResult();

    for (let attempt = 1; attempt <= maxAttempts; attempt++) {
      try {
        const run = await collectWithin(
          emptyPreviewResult,
          (partial) => fetchPreview(targetUrl, acceptLanguage, partial),
          PREVIEW_TIMEOUT_MS,
        );
        result = run.result;
        if (run.timedOut) {
          console.log("[link-preview] attempt", attempt, "timeout", {
            hasTitle: !!result.title,
            hasImageUrl: !!result.imageUrl,
            hasPrice: result.price !== null,
          });
        }
        // Pas de retry quand on a un résultat (même sans image, même partiel
        // après le délai) : refaire les mêmes appels donnerait la même chose.
        // On ne retry que sur erreur ou délai dépassé sans rien trouver.
        const found = result.title || result.imageUrl || result.price !== null;
        if (!run.timedOut || found) break;
      } catch (e) {
        console.log("[link-preview] attempt", attempt, "error", errorName(e));
        result = emptyPreviewResult();
      }
      if (attempt < maxAttempts) {
        console.log("[link-preview] retrying…");
      } else {
        console.error("[link-preview] all attempts failed");
      }
    }

    console.log("[link-preview] response", {
      hasTitle: !!result.title,
      hasImageUrl: !!result.imageUrl,
      hasPrice: result.price !== null,
      locale: normalizeLocale(locale)?.split("-")[0] ?? null,
      source: result.source,
    });

    return new Response(
      JSON.stringify({
        title: result.title,
        imageUrl: result.imageUrl,
        price: result.price,
        currency: result.currency,
        source: result.source,
      }),
      {
        status: 200,
        headers: { ...CORS_HEADERS, "Content-Type": "application/json" },
      }
    );
  } catch (e) {
    return new Response(
      JSON.stringify({ error: e instanceof Error ? e.message : "Unknown error" }),
      { status: 500, headers: { ...CORS_HEADERS, "Content-Type": "application/json" } }
    );
  }
});
