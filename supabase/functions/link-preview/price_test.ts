import { assertEquals } from "https://deno.land/std@0.168.0/testing/asserts.ts";
import { extractPriceFromHtml, extractPriceFromMetadata, parsePriceAmount } from "./price.ts";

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
  const cases: [unknown, number | null][] = [
    ["29.99", 29.99], ["29,99", 29.99], ["1 234,56", 1234.56], ["1 234,56", 1234.56],
    ["1 234,56", 1234.56], ["1,234.56", 1234.56], ["1.234,56", 1234.56], ["1234", 1234],
    ["€ 12,50", 12.5], [42, 42], ["abc", null], ["free", null], [NaN, null], [0, null],
    ["-5", null], ["10000001", null], [null, null], ["", null],
  ];
  for (const [raw, want] of cases) assertEquals(parsePriceAmount(raw), want, String(raw));
});
