// Extraction du prix et de la devise d'un produit (JSON-LD, balises meta, microdata).
// Jamais de devise devinée (symbole, domaine) : sans code ISO explicite, pas de prix.
import { decodeHtmlEntities, firstString, metaContent, metaName, tagRe } from "./html_meta.ts";

export type ExtractedPrice = { price: number; currency: string };

const MAX_PRICE = 10_000_000;

/** « 29,99 », « 1 234,56 », « 1,234.56 », « 1.234,56 » : le dernier séparateur est la décimale. */
export function parsePriceAmount(raw: unknown): number | null {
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
      // Plusieurs séparateurs, ou exactement 3 chiffres derrière un seul : milliers.
      if (parts.length > 2 || (parts.length === 2 && /^\d{3}$/.test(parts[1]) && parts[0] !== "0")) {
        s = parts.join("");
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
  const price = parsePriceAmount(amount);
  const cur = normalizeCurrency(currency);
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
    const isLd = /\btype\s*=\s*["']application\/ld\+json["']/i.test(m[0]);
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

function fromMetaTags(html: string): ExtractedPrice | null {
  for (const prefix of ["product:price", "og:price"]) {
    for (const q of ['"', "'"]) {
      const read = (key: string) => metaContent(html, key, q) ?? metaName(html, key, q);
      const r = combine(read(`${prefix}:amount`), read(`${prefix}:currency`));
      if (r) return r;
    }
  }
  return null;
}

// Balises parcourues sans chevauchement (classe sans « < ») : temps linéaire,
// même sur un HTML hostile fait de « <a <a <a ».
function itempropContent(html: string, prop: string): string | null {
  const itemprop = new RegExp(`\\bitemprop\\s*=\\s*(["'])${prop}\\1`, "i");
  for (const tag of html.matchAll(tagRe())) {
    if (!itemprop.test(tag[0])) continue;
    const content = tag[0].match(/\bcontent\s*=\s*(["'])(.*?)\1/i);
    if (content) return decodeHtmlEntities(content[2]).trim();
  }
  return null;
}

function fromMicrodata(html: string): ExtractedPrice | null {
  return combine(itempropContent(html, "price"), itempropContent(html, "priceCurrency"));
}

export function extractPriceFromHtml(html: string): ExtractedPrice | null {
  return fromJsonLd(html) ?? fromMetaTags(html) ?? fromMicrodata(html);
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
