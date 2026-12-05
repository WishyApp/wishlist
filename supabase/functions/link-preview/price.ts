// Extraction du prix et de la devise d'un produit (JSON-LD, balises meta, microdata).
// Jamais de devise devinée (symbole, domaine) : sans code ISO explicite, pas de prix.
import { decodeHtmlEntities, firstString, metaContent, metaName, type Tag, tagAttrs, tokenizeTags } from "./html_meta.ts";

export type ExtractedPrice = { price: number; currency: string };

// Simple garde-fou contre les valeurs absurdes (VND, IDR... dépassent vite 10 M).
const MAX_PRICE = 1e12;

// Décimales de la devise selon ICU/CLDR (comme `currencyDecimalDigits` côté app) : 3 pour
// KWD/TND..., 0 pour JPY/IQD..., 2 sinon. Code inconnu ou invalide : 2 (le plus prudent).
// ECMA-402 renvoie les décimales d'ISO 4217 (IQD = 3), alors que V8/ICU suivent CLDR (IQD = 0,
// l'usage réel) : on fixe IQD pour qu'un moteur aligné sur la spec ne ramène pas le ÷1000.
const DIGITS_OVERRIDE: Record<string, number> = { IQD: 0 };
const digitsCache = new Map<string, number>();

function currencyDigits(currency: string | undefined): number {
  if (!currency) return 2;
  const cached = digitsCache.get(currency);
  if (cached !== undefined) return cached;
  let digits = 2;
  if (currency in DIGITS_OVERRIDE) {
    digits = DIGITS_OVERRIDE[currency];
  } else {
    try {
      digits = new Intl.NumberFormat("en", { style: "currency", currency }).resolvedOptions().maximumFractionDigits ?? 2;
    } catch {
      // Code invalide : on reste sur 2.
    }
  }
  digitsCache.set(currency, digits);
  return digits;
}

/**
 * « 29,99 », « 1 234,56 », « 1,234.56 », « 1.234,56 » : le dernier séparateur est la décimale.
 * Un séparateur seul suivi d'exactement 3 chiffres (« 129.000 », « 1,500 », « 1.299 ») dépend
 * de la devise : 3 décimales (TND, KWD...) = décimal ; 0 décimale (JPY, KRW, IQD...) = milliers ;
 * sinon (EUR, USD, sans devise...) c'est ambigu, null plutôt qu'un montant faux.
 */
export function parsePriceAmount(raw: unknown, currency?: string): number | null {
  let n: number;
  if (typeof raw === "number") {
    n = raw;
  } else if (typeof raw === "string") {
    let s = raw.replace(/[\s\u00a0\u202f]/g, "").replace(/\p{Sc}/gu, "");
    // Uniquement des chiffres et des séparateurs, sans séparateur en tête ou en queue.
    if (!/^\d(?:[\d.,]*\d)?$/.test(s)) return null;
    const lastDot = s.lastIndexOf(".");
    const lastComma = s.lastIndexOf(",");
    if (lastDot >= 0 && lastComma >= 0) {
      const dec = lastDot > lastComma ? "." : ",";
      const thousands = dec === "." ? "," : ".";
      s = s.split(thousands).join("");
      if (dec === ",") s = s.replace(",", ".");
    } else if (lastDot >= 0 || lastComma >= 0) {
      const sep = lastDot >= 0 ? "." : ",";
      const parts = s.split(sep);
      if (parts.length > 2) {
        // Séparateur répété : milliers (« 1.234.567 »).
        s = parts.join("");
      } else if (/^\d{3}$/.test(parts[1]) && parts[0] !== "0") {
        const digits = currencyDigits(currency);
        if (digits === 0) s = parts.join("");
        else if (digits === 3) s = parts.join(".");
        else return null;
      } else {
        s = parts.join(".");
      }
    }
    if (!/^\d+(\.\d+)?$/.test(s)) return null;
    n = Number(s);
  } else {
    return null;
  }
  return Number.isFinite(n) && n > 0 && n <= MAX_PRICE ? n : null;
}

function normalizeCurrency(raw: unknown): string | null {
  if (typeof raw !== "string") return null;
  const c = raw.trim().toUpperCase();
  return /^[A-Z]{3}$/.test(c) ? c : null;
}

function combine(amount: unknown, currency: unknown): ExtractedPrice | null {
  const cur = normalizeCurrency(currency);
  const price = cur === null ? null : parsePriceAmount(amount, cur);
  return price !== null && cur !== null ? { price, currency: cur } : null;
}

type Json = Record<string, unknown>;
const isObj = (v: unknown): v is Json => !!v && typeof v === "object" && !Array.isArray(v);
const asList = (v: unknown): unknown[] => (Array.isArray(v) ? v : v === undefined || v === null ? [] : [v]);
// « schema:Product » et « https://schema.org/Product » valent « Product ».
const typeNames = (node: Json): string[] =>
  asList(node["@type"]).filter((t): t is string => typeof t === "string").map((t) => t.split(/[/:#]/).pop()!);
const hasType = (node: Json, type: string) => typeNames(node).includes(type);
// Produits liés : leurs offres ne sont pas celles du produit de la page.
const SKIPPED_KEYS = new Set(["isRelatedTo", "isSimilarTo", "isAccessoryOrSparePartFor"]);

function fromOffer(offer: unknown): ExtractedPrice | null {
  if (Array.isArray(offer)) {
    for (const o of offer) {
      const r = fromOffer(o);
      if (r) return r;
    }
    return null;
  }
  if (!isObj(offer)) return null;
  const direct = offer.price ?? offer.lowPrice;
  if (direct !== undefined) {
    const r = combine(direct, offer.priceCurrency);
    if (r) return r;
  }
  for (const spec of asList(offer.priceSpecification)) {
    if (isObj(spec)) {
      const r = combine(spec.price, spec.priceCurrency ?? offer.priceCurrency);
      if (r) return r;
    }
  }
  // AggregateOffer avec une liste d'offres imbriquée.
  return offer.offers !== undefined ? fromOffer(offer.offers) : null;
}

function walkJsonLd(node: unknown): ExtractedPrice | null {
  if (Array.isArray(node)) {
    for (const n of node) {
      const r = walkJsonLd(n);
      if (r) return r;
    }
    return null;
  }
  if (!isObj(node) || hasType(node, "ItemList")) return null;
  if (hasType(node, "Product")) {
    const r = fromOffer(node.offers);
    if (r) return r;
  } else if (hasType(node, "Offer") || hasType(node, "AggregateOffer")) {
    const r = fromOffer(node);
    if (r) return r;
  }
  for (const [key, value] of Object.entries(node)) {
    if (SKIPPED_KEYS.has(key)) continue;
    if (value && typeof value === "object") {
      const r = walkJsonLd(value);
      if (r) return r;
    }
  }
  return null;
}

// Balises <script> repérées une à une (classe sans « < »), corps trouvé par
// indexOf après l'ouverture : temps linéaire sur un HTML hostile.
function fromJsonLd(html: string): ExtractedPrice | null {
  const open = /<script\b(?:[^<>"']|"[^"<]*"|'[^'<]*')*>/gi;
  let m: RegExpExecArray | null;
  while ((m = open.exec(html)) !== null) {
    const end = html.indexOf("</script", open.lastIndex);
    if (end < 0) break;
    const isLd = tagAttrs(m[0]).some((a) =>
      a.name === "type" && a.value.split(";")[0].trim().toLowerCase() === "application/ld+json"
    );
    const body = html.slice(open.lastIndex, end);
    open.lastIndex = end;
    if (!isLd) continue;
    try {
      const r = walkJsonLd(JSON.parse(body.trim()));
      if (r) return r;
    } catch {
      // Bloc JSON-LD invalide : on passe au suivant.
    }
  }
  return null;
}

function fromMetaTags(tags: Tag[]): ExtractedPrice | null {
  for (const prefix of ["product:price", "og:price"]) {
    const read = (key: string) => metaContent(tags, key) ?? metaName(tags, key);
    const r = combine(read(`${prefix}:amount`), read(`${prefix}:currency`));
    if (r) return r;
  }
  return null;
}

function itempropContent(tags: Tag[], prop: string): string | null {
  const wanted = prop.toLowerCase();
  for (const attrs of tags) {
    if (!attrs.some((a) => a.name === "itemprop" && a.value.toLowerCase() === wanted)) continue;
    const content = attrs.find((a) => a.name === "content");
    if (content) return decodeHtmlEntities(content.value).trim();
  }
  return null;
}

function fromMicrodata(tags: Tag[]): ExtractedPrice | null {
  return combine(itempropContent(tags, "price"), itempropContent(tags, "priceCurrency"));
}

export function extractPriceFromHtml(html: string, tags?: Tag[]): ExtractedPrice | null {
  const fromLd = fromJsonLd(html);
  if (fromLd) return fromLd;
  const all = tags ?? tokenizeTags(html);
  return fromMetaTags(all) ?? fromMicrodata(all);
}

export function extractPriceFromMetadata(meta: Record<string, unknown>): ExtractedPrice | null {
  for (const prefix of ["product:price", "og:price"]) {
    const r = combine(firstString(meta[`${prefix}:amount`]), firstString(meta[`${prefix}:currency`]));
    if (r) return r;
  }
  return null;
}

/** Prix et devise vont ensemble : la première source qui a les deux gagne, jamais un mélange. */
export function pickPrice(
  current: ExtractedPrice | null,
  candidate: { price: number | null; currency: string | null },
): ExtractedPrice | null {
  if (current) return current;
  return candidate.price !== null && candidate.currency !== null
    ? { price: candidate.price, currency: candidate.currency }
    : null;
}
