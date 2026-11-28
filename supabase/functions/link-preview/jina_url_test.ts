import { assertEquals, assertThrows } from "https://deno.land/std@0.168.0/testing/asserts.ts";
import { jinaTargetUrl } from "./jina_url.ts";

Deno.test("Jina : paramètres de requête et fragment retirés", () => {
  assertEquals(
    jinaTargetUrl("https://boutique.example/commande?token=abc&email=moi@x.fr#suivi"),
    "https://boutique.example/commande",
  );
  assertEquals(jinaTargetUrl("https://boutique.example/p/123?"), "https://boutique.example/p/123");
  assertEquals(jinaTargetUrl("https://boutique.example/p/123#avis"), "https://boutique.example/p/123");
});

Deno.test("Jina : chemin, port et hôte gardés", () => {
  assertEquals(
    jinaTargetUrl("https://Boutique.Example:8443/fr/produit/chaise-bleue?utm_source=x"),
    "https://boutique.example:8443/fr/produit/chaise-bleue",
  );
  assertEquals(jinaTargetUrl("http://boutique.example"), "http://boutique.example/");
  assertEquals(
    jinaTargetUrl("https://boutique.example/a%20b/c?d=%3F"),
    "https://boutique.example/a%20b/c",
  );
});

Deno.test("Jina : adresse invalide", () => {
  assertThrows(() => jinaTargetUrl("pas une url"), TypeError);
});
