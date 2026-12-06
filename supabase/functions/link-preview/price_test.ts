import { assertEquals } from "https://deno.land/std@0.168.0/testing/asserts.ts";
import { metaContent, tokenizeTags } from "./html_meta.ts";
import { extractPriceFromHtml, extractPriceFromMetadata, parsePriceAmount, pickPrice } from "./price.ts";

const ld = (obj: unknown) =>
  `<html><head><script type="application/ld+json">${JSON.stringify(obj)}</script></head></html>`;

Deno.test("JSON-LD Product + Offer", () => {
  const html = ld({ "@type": "Product", offers: { "@type": "Offer", price: "49.90", priceCurrency: "EUR" } });
  assertEquals(extractPriceFromHtml(html), { price: 49.9, currency: "EUR" });
});

Deno.test("JSON-LD @graph with offers array takes the first offer", () => {
  const html = ld({
    "@graph": [
      { "@type": "WebSite" },
      {
        "@type": ["Thing", "Product"],
        offers: [
          { "@type": "Offer", price: 10, priceCurrency: "EUR" },
          { "@type": "Offer", price: 20, priceCurrency: "EUR" },
        ],
      },
    ],
  });
  assertEquals(extractPriceFromHtml(html), { price: 10, currency: "EUR" });
});

Deno.test("AggregateOffer lowPrice, currency uppercased", () => {
  const html = ld({ "@type": "Product", offers: { "@type": "AggregateOffer", lowPrice: 12, priceCurrency: "usd" } });
  assertEquals(extractPriceFromHtml(html), { price: 12, currency: "USD" });
});

Deno.test("Offer node found directly and priceSpecification", () => {
  assertEquals(
    extractPriceFromHtml(ld({ "@type": "Offer", price: "5", priceCurrency: "EUR" })),
    { price: 5, currency: "EUR" },
  );
  assertEquals(
    extractPriceFromHtml(ld({
      "@type": "Product",
      offers: { priceSpecification: { price: "7,5", priceCurrency: "CHF" } },
    })),
    { price: 7.5, currency: "CHF" },
  );
});

Deno.test("invalid ld+json block ignored, valid one used", () => {
  const html = `<script type="application/ld+json">{not json</script>` +
    `<script type='application/ld+json'>${
      JSON.stringify({ "@type": "Product", offers: { price: 3, priceCurrency: "EUR" } })
    }</script>`;
  assertEquals(extractPriceFromHtml(html), { price: 3, currency: "EUR" });
});

Deno.test("meta product:price with content before property", () => {
  const html = `<meta content="1 234,56" property="product:price:amount"><meta content="EUR" property="product:price:currency">`;
  assertEquals(extractPriceFromHtml(html), { price: 1234.56, currency: "EUR" });
});

Deno.test("og:price and microdata", () => {
  assertEquals(
    extractPriceFromHtml(`<meta property='og:price:amount' content='8.00'><meta property='og:price:currency' content='GBP'>`),
    { price: 8, currency: "GBP" },
  );
  assertEquals(
    extractPriceFromHtml(`<meta itemprop="price" content="19.99"><meta itemprop="priceCurrency" content="EUR">`),
    { price: 19.99, currency: "EUR" },
  );
});

Deno.test("invalid cases give null", () => {
  const meta = (a: string, c: string) =>
    `<meta property="product:price:amount" content="${a}"><meta property="product:price:currency" content="${c}">`;
  assertEquals(extractPriceFromHtml(`<meta property="product:price:amount" content="10">`), null);
  assertEquals(extractPriceFromHtml(meta("10", "EURO")), null);
  assertEquals(extractPriceFromHtml(meta("0", "EUR")), null);
  assertEquals(extractPriceFromHtml(meta("free", "EUR")), null);
});

Deno.test("JSON-LD wins over meta", () => {
  const html = ld({ "@type": "Product", offers: { price: 1, priceCurrency: "EUR" } }) +
    `<meta property="product:price:amount" content="2"><meta property="product:price:currency" content="USD">`;
  assertEquals(extractPriceFromHtml(html), { price: 1, currency: "EUR" });
});

Deno.test("extractPriceFromMetadata", () => {
  assertEquals(
    extractPriceFromMetadata({ "product:price:amount": ["19.99"], "product:price:currency": "GBP" }),
    { price: 19.99, currency: "GBP" },
  );
  assertEquals(
    extractPriceFromMetadata({ "og:price:amount": "4,5", "og:price:currency": "eur" }),
    { price: 4.5, currency: "EUR" },
  );
  assertEquals(extractPriceFromMetadata({}), null);
});

Deno.test("parsePriceAmount table", () => {
  const cases: [unknown, number | null, string?][] = [
    ["29.99", 29.99], ["29,99", 29.99], ["1 234,56", 1234.56], ["1 234,56", 1234.56],
    ["1 234,56", 1234.56], ["1,234.56", 1234.56], ["1.234,56", 1234.56], ["1234", 1234],
    ["€ 12,50", 12.5], [42, 42], ["abc", null], ["free", null], [NaN, null], [0, null],
    ["-5", null], ["29.99.", null], [".5", null], ["1e3", null], ["12 EUR", null], ["1.234", null], ["1.234", 1.234, "KWD"], ["129.000", 129, "TND"], ["1.500", 1.5, "KWD"], ["1,500", null], ["1,500", 1.5, "OMR"], ["25.000", 25000, "IQD"], ["1,500", 1500, "JPY"], ["1.500", 1500, "KRW"], ["25.000", 25000, "VND"], ["1.299", null, "EUR"], ["1.500", null, "CLF"], ["1.500", null, "ZZ"], ["1.23", 1.23], ["1.234.567", 1234567], ["1,234,567", 1234567], ["25000000", 25000000], ["1e13", null], [null, null], ["", null],
  ];
  for (const [raw, want, cur] of cases) assertEquals(parsePriceAmount(raw, cur), want, String(raw));
});

Deno.test("regression: hostile HTML runs in linear time", () => {
  const html = "<a ".repeat(500 * 1024 / 3);
  const start = performance.now();
  assertEquals(extractPriceFromHtml(html), null);
  const elapsed = performance.now() - start;
  assertEquals(elapsed < 1000, true, `took ${elapsed} ms`);
});

Deno.test("price symbol without ISO code gives null", () => {
  assertEquals(extractPriceFromHtml(`<meta property="product:price:amount" content="€ 12">`), null);
});

Deno.test("single quotes + content before property", () => {
  const html = `<meta content='9,99' property='og:price:amount'><meta content='eur' property='og:price:currency'>`;
  assertEquals(extractPriceFromHtml(html), { price: 9.99, currency: "EUR" });
});

Deno.test("microdata: first price tag without content is skipped", () => {
  const html = `<span itemprop="price">12</span><meta itemprop="price" content="15.5">` +
    `<meta itemprop="priceCurrency" content="EUR">`;
  assertEquals(extractPriceFromHtml(html), { price: 15.5, currency: "EUR" });
});

Deno.test("related product offer ignored, ItemList skipped, prefixed types", () => {
  const related = { "@type": "Product", offers: { price: 99, priceCurrency: "EUR" } };
  assertEquals(extractPriceFromHtml(ld({ "@type": "Product", isRelatedTo: related, isSimilarTo: [related] })), null);
  assertEquals(extractPriceFromHtml(ld({ "@type": "ItemList", itemListElement: [related] })), null);
  assertEquals(
    extractPriceFromHtml(ld({ "@type": "https://schema.org/Product", offers: { price: 4, priceCurrency: "EUR" } })),
    { price: 4, currency: "EUR" },
  );
  assertEquals(
    extractPriceFromHtml(ld({ "@type": "schema:Product", offers: { price: 5, priceCurrency: "EUR" } })),
    { price: 5, currency: "EUR" },
  );
});

Deno.test("pickPrice: first complete source wins, incomplete never contributes", () => {
  const html = { price: 10, currency: "EUR" };
  assertEquals(pickPrice(html, { price: 20, currency: "USD" }), html);
  assertEquals(pickPrice(null, { price: 20, currency: "USD" }), { price: 20, currency: "USD" });
  assertEquals(pickPrice(null, { price: 20, currency: null }), null);
  assertEquals(pickPrice(null, { price: null, currency: "USD" }), null);
});

function assertFast(fn: () => unknown, expected: unknown) {
  const start = performance.now();
  assertEquals(fn(), expected);
  const elapsed = performance.now() - start;
  assertEquals(elapsed < 1000, true, `took ${elapsed} ms`);
}
const HOSTILE_BYTES = 500 * 1024;
const hostile = (unit: string) => unit.repeat(Math.ceil(HOSTILE_BYTES / unit.length));

Deno.test("regression: hostile <script repeated", () => {
  assertFast(() => extractPriceFromHtml(hostile("<script ")), null);
});

Deno.test("regression: hostile og:price meta repeated", () => {
  assertFast(() => extractPriceFromHtml(hostile('<meta property="og:price:amount" ')), null);
});

Deno.test("regression: hostile ld+json openers repeated", () => {
  assertFast(() => extractPriceFromHtml(hostile('<script type="application/ld+json">')), null);
});

Deno.test("regression: hostile og:title meta repeated through metaContent", () => {
  assertFast(() => metaContent(hostile('<meta property="og:title" '), "og:title"), null);
  assertFast(() => metaContent(hostile('<meta property="og:title" content="x"'), "og:title"), null);
  assertFast(() => metaContent("<meta " + hostile('property="og:title" '), "og:title"), null);
});

Deno.test("metaContent: attribute order, quotes, entities, case", () => {
  assertEquals(metaContent(`<meta property="og:title" content="A &amp; B">`, "og:title"), "A & B");
  assertEquals(metaContent(`<meta content='X' property='og:title'>`, "og:title"), "X");
  assertEquals(metaContent(`<META PROPERTY="OG:TITLE" CONTENT="Y">`, "og:title"), "Y");
  assertEquals(
    metaContent(`<meta content="late" property="og:title"><meta property="og:title" content="early">`, "og:title"),
    "early",
  );
  assertEquals(metaContent(`<meta property="og:title" content="">`, "og:title"), null);
});

Deno.test("metaContent: '>' inside a quoted value", () => {
  assertEquals(metaContent(`<meta property="og:title" content="Homme > Chaussures">`, "og:title"), "Homme > Chaussures");
  assertFast(() => metaContent(hostile('<a "'), "og:title"), null);
  assertFast(() => extractPriceFromHtml(hostile('<script type="')), null);
});

Deno.test("regression: long attribute names and values, both quote types", () => {
  const N = 500 * 1024;
  const og = `<meta property="og:title" content="Titre">`;
  const pages = [
    "<a " + "a".repeat(N) + ">",
    `<div data-x="` + "x".repeat(N) + `">`,
    `<div data-x="` + "x".repeat(N) + `">` + og,
    `<div data-x='` + "x".repeat(N) + `'>`,
    `<div data-x='` + "x".repeat(N) + `'>` + og,
    `<div data-props="{&quot;a&quot;:&quot;` + "x".repeat(N) + `&quot;}">` + og,
  ];
  for (const page of pages) {
    const hasTitle = page.includes("og:title");
    assertFast(() => metaContent(page, "og:title"), hasTitle ? "Titre" : null);
    assertFast(() => extractPriceFromHtml(page), null);
  }
});

Deno.test("3-decimal currencies: lone dot is decimal in structured data", () => {
  const ld = (price: string, cur: string) =>
    `<script type="application/ld+json">{"@type":"Product","offers":{"price":"${price}","priceCurrency":"${cur}"}}</script>`;
  assertEquals(extractPriceFromHtml(ld("129.000", "TND")), { price: 129, currency: "TND" });
  assertEquals(extractPriceFromHtml(ld("1.500", "KWD")), { price: 1.5, currency: "KWD" });
  assertEquals(extractPriceFromHtml(ld("1,500", "KWD")), { price: 1.5, currency: "KWD" });
  assertEquals(extractPriceFromHtml(ld("1.299", "EUR")), null);
  assertEquals(extractPriceFromHtml(ld("12.000", "EUR")), null);
  assertEquals(extractPriceFromHtml(ld("1,500", "EUR")), null);
  assertEquals(extractPriceFromHtml(ld("0.500", "EUR")), { price: 0.5, currency: "EUR" });
  assertEquals(extractPriceFromHtml(ld("25000000", "VND")), { price: 25000000, currency: "VND" });
});

Deno.test("minified markup: unquoted type and attribute values", () => {
  const offer = `{"@type":"Product","offers":{"price":"19.99","priceCurrency":"EUR"}}`;
  const want = { price: 19.99, currency: "EUR" };
  assertEquals(extractPriceFromHtml(`<script type=application/ld+json>${offer}</script>`), want);
  assertEquals(extractPriceFromHtml(`<script type="application/ld+json; charset=utf-8">${offer}</script>`), want);
  assertEquals(
    extractPriceFromHtml(
      `<meta property=product:price:amount content=19.99><meta property=product:price:currency content=EUR/>`,
    ),
    want,
  );
  assertEquals(
    extractPriceFromHtml(`<span itemprop=price content=19.99></span><meta itemprop=priceCurrency content=EUR>`),
    want,
  );
});

Deno.test("unquoted title/image, data-type is not JSON-LD, space before />", () => {
  const tags = tokenizeTags(`<meta property=og:title content=Chaise><meta property=og:image content=https://x.com/a.png/>`);
  assertEquals(metaContent(tags, "og:title"), "Chaise");
  assertEquals(metaContent(tags, "og:image"), "https://x.com/a.png");
  const offer = `{"@type":"Product","offers":{"price":"19.99","priceCurrency":"EUR"}}`;
  assertEquals(extractPriceFromHtml(`<script data-type="application/ld+json">${offer}</script>`), null);
  assertEquals(
    extractPriceFromHtml(`<meta property=product:price:amount content=19.99 /><meta property=product:price:currency content=EUR />`),
    { price: 19.99, currency: "EUR" },
  );
});

Deno.test("unquoted values may contain '=' (image URL query)", () => {
  const tags = tokenizeTags(`<meta property=og:image content=https://cdn.shop.com/a.jpg?w=800&h=2>`);
  assertEquals(metaContent(tags, "og:image"), "https://cdn.shop.com/a.jpg?w=800&h=2");
  assertEquals(metaContent(tokenizeTags(`<meta property=og:title content= name=x>`), "og:title"), "name=x");
  const ab = tokenizeTags(`<x a=b c=d>`)[0];
  assertEquals(ab.map((x) => [x.name, x.value]), [["a", "b"], ["c", "d"]]);
});

Deno.test("JSON-LD: Product offer wins over a store catalog described first", () => {
  const store = {
    "@type": "Store",
    hasOfferCatalog: {
      "@type": "OfferCatalog",
      itemListElement: [{ "@type": "Offer", price: "9.99", priceCurrency: "EUR" }],
    },
    makesOffer: { "@type": "Offer", price: "4.99", priceCurrency: "EUR" },
  };
  const product = { "@type": "Product", offers: { "@type": "Offer", price: "249", priceCurrency: "EUR" } };
  const want = { price: 249, currency: "EUR" };
  assertEquals(extractPriceFromHtml(ld({ "@graph": [store, product] })), want);
  // Store et produit dans deux blocs : le Product du second bloc gagne quand même.
  assertEquals(extractPriceFromHtml(ld(store) + ld(product)), want);
  // Offer isolée en premier, Product ensuite : le Product gagne.
  assertEquals(
    extractPriceFromHtml(ld([{ "@type": "Offer", price: "1", priceCurrency: "EUR" }, product])),
    want,
  );
  // Catalogue seul : pas de prix plutôt que celui d'un autre article.
  assertEquals(extractPriceFromHtml(ld(store)), null);
  assertEquals(extractPriceFromHtml(ld({ "@type": "OfferCatalog", itemListElement: [store.makesOffer] })), null);
});

Deno.test("JSON-LD: mainEntity product first, isolated Offer only as a fallback", () => {
  const other = { "@type": "Product", offers: { price: "15", priceCurrency: "EUR" } };
  const main = { "@type": "Product", offers: { price: "30", priceCurrency: "EUR" } };
  assertEquals(
    extractPriceFromHtml(ld({ "@graph": [other, { "@type": "ItemPage", mainEntity: main }] })),
    { price: 30, currency: "EUR" },
  );
  // Product sans offre lisible : on retombe sur l'Offer isolée.
  assertEquals(
    extractPriceFromHtml(ld({
      "@graph": [{ "@type": "Product", name: "X" }, { "@type": "Offer", price: "12", priceCurrency: "USD" }],
    })),
    { price: 12, currency: "USD" },
  );
  // ProductGroup : l'offre de la première variante.
  assertEquals(
    extractPriceFromHtml(ld({
      "@type": "ProductGroup",
      hasVariant: [{ "@type": "Product", offers: { price: "20", priceCurrency: "EUR" } }],
    })),
    { price: 20, currency: "EUR" },
  );
});

Deno.test("JSON-LD: empty or zero price falls back to lowPrice", () => {
  const offer = (price: unknown) =>
    ld({ "@type": "Product", offers: { "@type": "AggregateOffer", price, lowPrice: "19.90", priceCurrency: "EUR" } });
  const want = { price: 19.9, currency: "EUR" };
  assertEquals(extractPriceFromHtml(offer("")), want);
  assertEquals(extractPriceFromHtml(offer("0")), want);
  assertEquals(extractPriceFromHtml(offer(0)), want);
  assertEquals(extractPriceFromHtml(offer("39.90")), { price: 39.9, currency: "EUR" });
});

Deno.test("JSON-LD: uppercase </SCRIPT> closing tag", () => {
  const offer = `{"@type":"Product","offers":{"price":"19.99","priceCurrency":"EUR"}}`;
  assertEquals(
    extractPriceFromHtml(`<SCRIPT TYPE="application/ld+json">${offer}</SCRIPT>`),
    { price: 19.99, currency: "EUR" },
  );
});

Deno.test("JSON-LD: CDATA and comment wrappers, raw newlines in strings", () => {
  const offer = `{"@type":"Product","name":"A","offers":{"price":"19.99","priceCurrency":"EUR"}}`;
  const want = { price: 19.99, currency: "EUR" };
  const script = (body: string) => `<script type="application/ld+json">${body}</script>`;
  assertEquals(extractPriceFromHtml(script(`\n//<![CDATA[\n${offer}\n//]]>\n`)), want);
  assertEquals(extractPriceFromHtml(script(`/*<![CDATA[*/${offer}/*]]>*/`)), want);
  assertEquals(extractPriceFromHtml(script(`<![CDATA[${offer}]]>`)), want);
  assertEquals(extractPriceFromHtml(script(`<!--\n${offer}\n-->`)), want);
  assertEquals(extractPriceFromHtml(script(`// <!--\n${offer}\n// -->`)), want);
  const multiline = `{"@type":"Product","description":"ligne 1\nligne 2\r\nligne 3","offers":{"price":"19.99","priceCurrency":"EUR"}}`;
  assertEquals(extractPriceFromHtml(script(multiline)), want);
});

Deno.test("JSON-LD: still invalid after cleanup is logged without page content", () => {
  const warnings: unknown[][] = [];
  const original = console.warn;
  console.warn = (...args: unknown[]) => warnings.push(args);
  try {
    const secret = "contenu-de-page-secret";
    const html = `<script type="application/ld+json">{${secret}</script>` +
      `<script type="application/ld+json">{"@type":"Product","offers":{"price":3,"priceCurrency":"EUR"}}</script>`;
    assertEquals(extractPriceFromHtml(html), { price: 3, currency: "EUR" });
  } finally {
    console.warn = original;
  }
  assertEquals(warnings.length, 1);
  assertEquals(JSON.stringify(warnings).includes("secret"), false);
});

Deno.test("microdata: price and currency paired by itemscope", () => {
  const item = (price: string, currency: string) =>
    `<div itemscope itemtype="https://schema.org/Product"><span itemprop="name">X</span>` +
    `<div itemprop="offers" itemscope itemtype="https://schema.org/Offer">${price}${currency}</div></div>`;
  const price = (v: string) => `<meta itemprop="price" content="${v}">`;
  const cur = (v: string) => `<meta itemprop="priceCurrency" content="${v}">`;
  // Premier article sans devise, second sans prix : pas de mélange.
  assertEquals(extractPriceFromHtml(item(price("9.99"), "") + item("", cur("USD"))), null);
  // Deux articles complets : le premier.
  assertEquals(extractPriceFromHtml(item(price("9.99"), cur("GBP")) + item(price("20"), cur("USD"))), {
    price: 9.99,
    currency: "GBP",
  });
  // Prix illisible ou à 0 : candidat suivant.
  assertEquals(extractPriceFromHtml(item(price("0"), cur("EUR")) + item(price("49"), cur("EUR"))), {
    price: 49,
    currency: "EUR",
  });
  assertEquals(extractPriceFromHtml(item(price("gratuit"), cur("EUR")) + item(price("49"), cur("EUR"))), {
    price: 49,
    currency: "EUR",
  });
  // Devise sur le produit, prix dans l'offre : scope englobant.
  assertEquals(
    extractPriceFromHtml(
      `<div itemscope itemtype="Product">${cur("CHF")}<div itemprop="offers" itemscope>${price("12")}</div></div>`,
    ),
    { price: 12, currency: "CHF" },
  );
  // Un « </div> » dans un script ne ferme pas le scope.
  assertEquals(
    extractPriceFromHtml(
      `<div itemscope>${price("5")}<script>var s = "</div>";</script>${cur("EUR")}</div>`,
    ),
    { price: 5, currency: "EUR" },
  );
});

Deno.test("regression: hostile microdata nesting runs in linear time", () => {
  assertFast(() => extractPriceFromHtml(hostile("<div itemscope>") + '<meta itemprop="price" content="1">'), null);
  assertFast(() => extractPriceFromHtml('<meta itemprop="price" content="1">' + hostile("<div>") + hostile("</span>")), null);
  assertFast(
    () => extractPriceFromHtml(hostile('<div itemscope><meta itemprop="price" content="1">')),
    null,
  );
});

Deno.test("microdata: currency in a sibling scope of the same product", () => {
  const product = (price: string, currency: string) =>
    `<div itemscope itemtype="Product"><div itemprop="offers" itemscope>${price}</div>` +
    `<div itemprop="priceSpecification" itemscope>${currency}</div></div>`;
  const price = (v: string) => `<meta itemprop="price" content="${v}">`;
  const cur = (v: string) => `<meta itemprop="priceCurrency" content="${v}">`;
  assertEquals(extractPriceFromHtml(product(price("19.9"), cur("EUR"))), { price: 19.9, currency: "EUR" });
  // Sans scope produit commun, pas d'emprunt à un autre article.
  assertEquals(
    extractPriceFromHtml(`<div itemscope>${price("9.99")}</div><div itemscope>${cur("USD")}</div>`),
    null,
  );
});

Deno.test("microdata: comments and self-closing tags do not break scopes", () => {
  const price = `<meta itemprop="price" content="12">`;
  const cur = `<meta itemprop="priceCurrency" content="EUR">`;
  const want = { price: 12, currency: "EUR" };
  assertEquals(extractPriceFromHtml(`<!-- <script src=x> --><div itemscope>${price}${cur}</div>`), want);
  assertEquals(extractPriceFromHtml(`<div itemscope><!-- </div> -->${price}${cur}</div>`), want);
  const svg = `<svg>${"<path d='M0'/>".repeat(300)}</svg>`;
  assertEquals(
    extractPriceFromHtml(
      `<div>${svg}<div itemscope>${price}</div><div itemscope>${price}${cur}</div></div>`,
    ),
    want,
  );
});

Deno.test("JSON-LD: empty blocks are not logged, control chars cleaned, deep nesting falls back", () => {
  const warnings: unknown[][] = [];
  const original = console.warn;
  console.warn = (...args: unknown[]) => warnings.push(args);
  try {
    const empty = `<script type="application/ld+json"> \n </script>`;
    assertEquals(extractPriceFromHtml(empty + ld({ "@type": "Product", offers: { price: 3, priceCurrency: "EUR" } })), {
      price: 3,
      currency: "EUR",
    });
    assertEquals(warnings.length, 0);
    const ctrl = `{"@type":"Product","description":"a\fb\u000bc","offers":{"price":"8","priceCurrency":"EUR"}}`;
    assertEquals(extractPriceFromHtml(`<script type="application/ld+json">${ctrl}</script>`), {
      price: 8,
      currency: "EUR",
    });
    const deep = "[".repeat(200_000) + "]".repeat(200_000);
    const meta = `<meta property="product:price:amount" content="5"><meta property="product:price:currency" content="EUR">`;
    assertEquals(extractPriceFromHtml(`<script type="application/ld+json">${deep}</script>${meta}`), {
      price: 5,
      currency: "EUR",
    });
  } finally {
    console.warn = original;
  }
});
