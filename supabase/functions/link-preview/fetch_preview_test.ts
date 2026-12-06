import { assertEquals } from "https://deno.land/std@0.168.0/testing/asserts.ts";
import { acceptLanguageFor, DEFAULT_ACCEPT_LANGUAGE } from "./accept_language.ts";
import { fetchPreview } from "./fetch_preview.ts";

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
