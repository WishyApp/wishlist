import { assertEquals } from "https://deno.land/std@0.168.0/testing/asserts.ts";
import { metaContent, metaName } from "./html_meta.ts";

/** Même repli que fetch_preview.ts : og:<name>, puis twitter:<name>. */
const ogOrTwitter = (html: string, name: string) =>
  metaContent(html, `og:${name}`) ?? metaName(html, `twitter:${name}`);

Deno.test("og:title rempli d'espaces : repli sur twitter:title", () => {
  const html = `<meta property="og:title" content="   ">
    <meta name="twitter:title" content="Switch 2">`;
  assertEquals(ogOrTwitter(html, "title"), "Switch 2");
});

Deno.test("og:image vide (&nbsp;) : repli sur twitter:image", () => {
  const html = `<meta property="og:image" content="&nbsp;">
    <meta name="twitter:image" content="https://cdn.example/p.jpg">`;
  assertEquals(ogOrTwitter(html, "image"), "https://cdn.example/p.jpg");
});

Deno.test("balise vide seule : absente", () => {
  assertEquals(
    metaContent(`<meta property="og:title" content=" ">`, "og:title"),
    null,
  );
  assertEquals(metaName(`<meta name="title" content="\t">`, "title"), null);
  assertEquals(
    ogOrTwitter(`<meta property="og:title" content=" ">`, "title"),
    null,
  );
});

Deno.test("og:title en double, le premier vide : le second l'emporte", () => {
  const html = `<meta property="og:title" content=" ">
    <meta property="og:title" content="Switch 2">
    <meta name="twitter:title" content="Autre">`;
  assertEquals(ogOrTwitter(html, "title"), "Switch 2");
});

Deno.test("og:title en double, attributs inversés et le premier vide", () => {
  const html = `<meta content=" " property="og:title">
    <meta content="AirPods 4" property="og:title">`;
  assertEquals(metaContent(html, "og:title"), "AirPods 4");
});

Deno.test("og:title rempli : prioritaire, décodé et nettoyé", () => {
  const html =
    `<meta property="og:title" content="  L&#039;Or&eacute;al &amp; Co ">
    <meta name="twitter:title" content="Autre">`;
  assertEquals(ogOrTwitter(html, "title"), "L'Oréal & Co");
});
