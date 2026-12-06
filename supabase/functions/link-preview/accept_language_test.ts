import { assertEquals } from "https://deno.land/std@0.168.0/testing/asserts.ts";
import { acceptLanguageFor, DEFAULT_ACCEPT_LANGUAGE } from "./accept_language.ts";

Deno.test("Accept-Language : locale valide", () => {
  assertEquals(acceptLanguageFor("en-US"), "en-US,en;q=0.9");
  assertEquals(acceptLanguageFor("en"), "en");
  assertEquals(acceptLanguageFor("en_us"), "en-US,en;q=0.9");
  assertEquals(acceptLanguageFor("pt-BR"), "pt-BR,pt;q=0.9");
  assertEquals(acceptLanguageFor(" EN-us "), "en-US,en;q=0.9");
});

Deno.test("Accept-Language : région numérique UN M.49", () => {
  assertEquals(acceptLanguageFor("es-419"), "es-419,es;q=0.9");
  assertEquals(acceptLanguageFor("en-001"), "en-001,en;q=0.9");
});

Deno.test("Accept-Language : région invalide, repli sur la langue seule", () => {
  assertEquals(acceptLanguageFor("en-USA"), "en");
  assertEquals(acceptLanguageFor("en-1"), "en");
  assertEquals(acceptLanguageFor("zh-Hans-CN"), "zh");
  assertEquals(acceptLanguageFor("en-"), "en");
});

Deno.test("Accept-Language : locale invalide, repli sur le français", () => {
  assertEquals(DEFAULT_ACCEPT_LANGUAGE, "fr-FR,fr;q=0.9,en;q=0.8");
  for (const bad of [undefined, null, 42, "x", "english", "-US", "a".repeat(1000), ""]) {
    assertEquals(acceptLanguageFor(bad), DEFAULT_ACCEPT_LANGUAGE);
  }
});
