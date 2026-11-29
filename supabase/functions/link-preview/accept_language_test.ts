import { assertEquals } from "https://deno.land/std@0.168.0/testing/asserts.ts";
import { acceptLanguageFor, DEFAULT_ACCEPT_LANGUAGE } from "./accept_language.ts";

Deno.test("Accept-Language : locale valide", () => {
  assertEquals(acceptLanguageFor("en-US"), "en-US,en;q=0.9");
  assertEquals(acceptLanguageFor("en"), "en");
  assertEquals(acceptLanguageFor("en_us"), "en-US,en;q=0.9");
  assertEquals(acceptLanguageFor("pt-BR"), "pt-BR,pt;q=0.9");
});

Deno.test("Accept-Language : locale invalide, repli sur le français", () => {
  assertEquals(DEFAULT_ACCEPT_LANGUAGE, "fr-FR,fr;q=0.9,en;q=0.8");
  for (const bad of [undefined, null, 42, "x", "english", "en-USA", "a".repeat(1000), ""]) {
    assertEquals(acceptLanguageFor(bad), DEFAULT_ACCEPT_LANGUAGE);
  }
});
