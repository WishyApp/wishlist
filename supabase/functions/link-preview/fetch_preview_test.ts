import { assertEquals, assertRejects } from "https://deno.land/std@0.168.0/testing/asserts.ts";
import { acceptLanguageFor, DEFAULT_ACCEPT_LANGUAGE } from "./accept_language.ts";
import { collectWithin, emptyPreviewResult, fetchPreview } from "./fetch_preview.ts";

type Call = { url: string; acceptLanguage: string | null };

/** Page sans métadonnées : force le passage par Jina direct puis browser. */
async function runWithStubbedFetch(locale: unknown): Promise<Call[]> {
  const calls: Call[] = [];
  const original = globalThis.fetch;
  globalThis.fetch = (input: string | URL | Request, init?: RequestInit) => {
    const headers = new Headers(init?.headers);
    calls.push({ url: String(input), acceptLanguage: headers.get("Accept-Language") });
    if (String(input).startsWith("https://r.jina.ai/")) {
      return Promise.resolve(
        new Response(
          JSON.stringify({ data: { title: "Just a moment...", httpStatus: 200 } }),
          { headers: { "content-type": "application/json" } },
        ),
      );
    }
    return Promise.resolve(
      new Response("<html></html>", { headers: { "content-type": "text/html" } }),
    );
  };
  try {
    await fetchPreview("https://93.184.216.34/p/1", acceptLanguageFor(locale));
  } finally {
    globalThis.fetch = original;
  }
  return calls;
}

Deno.test("locale du corps : même Accept-Language sur la page et sur Jina", async () => {
  const calls = await runWithStubbedFetch("en-US");
  const expected = "en-US,en;q=0.9";
  assertEquals(calls.length >= 2, true);
  assertEquals(calls[0].url.startsWith("https://93.184.216.34"), true);
  assertEquals(calls.filter((c) => c.url.startsWith("https://r.jina.ai/")).length >= 1, true);
  for (const c of calls) assertEquals(c.acceptLanguage, expected);
});

Deno.test("sans locale : en-tête par défaut partout", async () => {
  const calls = await runWithStubbedFetch(undefined);
  assertEquals(calls.length >= 2, true);
  for (const c of calls) assertEquals(c.acceptLanguage, DEFAULT_ACCEPT_LANGUAGE);
});

type Found = { title: string | null; imageUrl: string | null };
const empty = (): Found => ({ title: null, imageUrl: null });

/** Réponse simulée : arrive après `ms` ms, ou jamais si `ms` est null. */
function later(ms: number | null, value: string): Promise<string> {
  return new Promise((resolve) => {
    if (ms !== null) setTimeout(() => resolve(value), ms);
  });
}

const sleep = (ms: number) => new Promise((r) => setTimeout(r, ms));

Deno.test("collectWithin : délai expiré, garde ce qui est déjà trouvé", async () => {
  let collected: Found | undefined;
  const { result, timedOut } = await collectWithin(empty, async (partial) => {
    collected = partial;
    partial.title = await later(0, "Switch 2");
    partial.imageUrl = await later(null, "https://img");
  }, 200);
  assertEquals(timedOut, true);
  assertEquals(result, { title: "Switch 2", imageUrl: null });
  // La copie renvoyée ne suit plus l'objet que la collecte continue d'écrire.
  collected!.imageUrl = "https://late";
  assertEquals(result.imageUrl, null);
});

Deno.test("collectWithin : délai expiré sans rien trouver, résultat vide", async () => {
  const { result, timedOut } = await collectWithin(empty, async (partial) => {
    partial.title = await later(null, "jamais");
  }, 10);
  assertEquals(timedOut, true);
  assertEquals(result, empty());
});

Deno.test("collectWithin : collecte terminée à temps, résultat complet", async () => {
  const { result, timedOut } = await collectWithin(empty, async (partial) => {
    partial.title = await later(0, "Switch 2");
    partial.imageUrl = await later(0, "https://img");
  }, 1000);
  assertEquals(timedOut, false);
  assertEquals(result, { title: "Switch 2", imageUrl: "https://img" });
});

Deno.test("collectWithin : erreur de la collecte propagée", async () => {
  await assertRejects(
    () => collectWithin(empty, () => Promise.reject(new Error("boom")), 1000),
    Error,
    "boom",
  );
});

Deno.test("fetchPreview : délai expiré pendant Jina, le titre de la page est gardé", async () => {
  const page = `<html><head><meta property="og:title" content="Switch 2"></head>
    <body>${"x".repeat(600)}</body></html>`;
  const original = globalThis.fetch;
  globalThis.fetch = async (input: string | URL | Request) => {
    if (String(input).startsWith("https://r.jina.ai/")) {
      await sleep(600); // challenge Cloudflare : Jina répond trop tard
      return new Response(
        JSON.stringify({ data: { title: "Autre", metadata: { "og:image": "https://img" } } }),
        { headers: { "content-type": "application/json" } },
      );
    }
    return new Response(page, { headers: { "content-type": "text/html" } });
  };
  try {
    let background: { imageUrl: string | null } | undefined;
    const { result, timedOut } = await collectWithin(
      emptyPreviewResult,
      (partial) => {
        background = partial;
        return fetchPreview("https://93.184.216.34/p/1", "fr-FR", partial);
      },
      300,
    );
    assertEquals(timedOut, true);
    assertEquals(result.title, "Switch 2");
    assertEquals(result.source.title, "html");
    assertEquals(result.imageUrl, null);
    // Jina finit en arrière-plan et remplit son objet : la copie renvoyée ne change pas.
    await sleep(500);
    assertEquals(background?.imageUrl, "https://img");
    assertEquals(result.imageUrl, null);
  } finally {
    globalThis.fetch = original;
  }
});
