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
// Produits liés : leurs offres ne sont pas celles du produit de la page. Catalogue
// d'un magasin (Store décrit avant le produit) : ses offres non plus.
const SKIPPED_KEYS = new Set(["isRelatedTo", "isSimilarTo", "isAccessoryOrSparePartFor", "hasOfferCatalog", "makesOffer"]);
const SKIPPED_TYPES = ["ItemList", "OfferCatalog"];

function fromOffer(offer: unknown): ExtractedPrice | null {
  if (Array.isArray(offer)) {
    for (const o of offer) {
      const r = fromOffer(o);
      if (r) return r;
    }
    return null;
  }
  if (!isObj(offer)) return null;
  // Un `price` vide ou à 0 ne doit pas masquer `lowPrice`.
  for (const amount of [offer.price, offer.lowPrice]) {
    if (amount === undefined) continue;
    const r = combine(amount, offer.priceCurrency);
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

/** Nœuds JSON-LD candidats, dans l'ordre du document. */
type LdCandidates = { mainProducts: Json[]; products: Json[]; offers: Json[] };

/**
 * Range les Product (ceux du `mainEntity` à part) et les Offer isolées (hors
 * d'un Product). `main` : on est sous un `mainEntity`, sans Product rencontré.
 */
function collectJsonLd(node: unknown, out: LdCandidates, main: boolean, inProduct: boolean): void {
  if (Array.isArray(node)) {
    for (const n of node) collectJsonLd(n, out, main, inProduct);
    return;
  }
  if (!isObj(node) || SKIPPED_TYPES.some((t) => hasType(node, t))) return;
  const isProduct = hasType(node, "Product");
  if (isProduct) (main ? out.mainProducts : out.products).push(node);
  else if (!inProduct && (hasType(node, "Offer") || hasType(node, "AggregateOffer"))) out.offers.push(node);
  for (const [key, value] of Object.entries(node)) {
    if (SKIPPED_KEYS.has(key) || !value || typeof value !== "object") continue;
    collectJsonLd(value, out, key === "mainEntity" || (main && !isProduct), inProduct || isProduct);
  }
}

/** Product du `mainEntity`, puis les autres Product, puis seulement une Offer isolée. */
function priceFromJsonLd(docs: unknown[]): ExtractedPrice | null {
  const found: LdCandidates = { mainProducts: [], products: [], offers: [] };
  for (const doc of docs) collectJsonLd(doc, found, false, false);
  for (const product of [...found.mainProducts, ...found.products]) {
    const r = fromOffer(product.offers);
    if (r) return r;
  }
  for (const offer of found.offers) {
    const r = fromOffer(offer);
    if (r) return r;
  }
  return null;
}

// Enveloppes héritées autour d'un JSON-LD : « //<![CDATA[ ... //]]> »,
// « /*<![CDATA[*/ ... /*]]>*/ », « <!-- ... --> ».
const LD_WRAPPER_START = /^(?:\/\/|\/\*)?[ \t]*(?:<!\[CDATA\[|<!--)(?:[ \t]*\*\/)?/;
const LD_WRAPPER_END = /(?:\/\/|\/\*)?[ \t]*(?:\]\]>|-->)(?:[ \t]*\*\/)?$/;

function unwrapJsonLd(body: string): string {
  let s = body.trim();
  for (let i = 0; i < 2; i++) {
    const before = s;
    s = s.replace(LD_WRAPPER_START, "").trim();
    // Fin cherchée sur les derniers caractères seulement : temps constant.
    const tail = LD_WRAPPER_END.exec(s.slice(-16));
    if (tail) s = s.slice(0, s.length - tail[0].length).trim();
    if (s === before) break;
  }
  return s;
}

/** JSON-LD tel quel, sinon sans enveloppe et sans retour à la ligne brut (caractère de contrôle, interdit dans une chaîne JSON). */
function parseJsonLd(body: string): unknown {
  try {
    return JSON.parse(body.trim());
  } catch {
    // deno-lint-ignore no-control-regex -- on remplace justement ces caractères.
    return JSON.parse(unwrapJsonLd(body).replace(/[\u0000-\u001f]/g, " "));
  }
}

// Balises <script> repérées une à une (classe sans « < »), corps trouvé en
// cherchant la fermeture après l'ouverture : temps linéaire sur un HTML hostile.
function fromJsonLd(html: string): ExtractedPrice | null {
  const open = /<script\b(?:[^<>"']|"[^"<]*"|'[^'<]*')*>/gi;
  const close = /<\/script/gi;
  const docs: unknown[] = [];
  let invalid = 0;
  let m: RegExpExecArray | null;
  while ((m = open.exec(html)) !== null) {
    close.lastIndex = open.lastIndex;
    const end = close.exec(html)?.index ?? -1;
    if (end < 0) break;
    const isLd = tagAttrs(m[0]).some((a) =>
      a.name === "type" && a.value.split(";")[0].trim().toLowerCase() === "application/ld+json"
    );
    const body = html.slice(open.lastIndex, end);
    open.lastIndex = end;
    if (!isLd || !body.trim()) continue;
    try {
      docs.push(parseJsonLd(body));
    } catch {
      invalid++;
    }
  }
  // Jamais le contenu de la page dans les journaux, seulement le nombre de blocs.
  if (invalid > 0) console.warn("[link-preview] invalid JSON-LD blocks skipped", { count: invalid });
  try {
    return priceFromJsonLd(docs);
  } catch {
    // JSON-LD imbriqué à l'extrême (pile dépassée) : on laisse sa chance aux balises meta.
    return null;
  }
}

function fromMetaTags(tags: Tag[]): ExtractedPrice | null {
  for (const prefix of ["product:price", "og:price"]) {
    const read = (key: string) => metaContent(tags, key) ?? metaName(tags, key);
    const r = combine(read(`${prefix}:amount`), read(`${prefix}:currency`));
    if (r) return r;
  }
  return null;
}

// Microdata : il faut l'imbrication des balises pour savoir à quel itemscope appartient
// chaque itemprop, d'où une lecture dédiée (avec le nom des balises et leurs fermetures).
const VOID_ELEMENTS = new Set([
  "area", "base", "br", "col", "embed", "hr", "img", "input", "link", "meta", "param", "source", "track", "wbr",
]);
// Texte brut : leur contenu n'est pas du balisage (« </div> » dans un script).
const RAW_TEXT_ELEMENTS = new Set(["script", "style", "textarea", "title"]);
// Profondeur suivie au plus : borne le dépilement, donc le temps reste linéaire.
const MAX_DEPTH = 256;

// `nested` : première devise d'un scope descendant (« priceSpecification » à côté de « offers »).
type Scope = { parent: Scope | null; currency: string | null; nested: string | null };

function hasItemscope(tag: string): boolean {
  if (!/itemscope/i.test(tag)) return false;
  return /[\s"']itemscope(?![^\s=>/])/i.test(tag.replace(/"[^"]*"|'[^']*'/g, '""'));
}

/**
 * Prix et devise d'un même itemscope (l'offre, sinon le produit ou un scope englobant) :
 * jamais le prix d'un article avec la devise d'un autre. Un prix illisible ou à 0
 * laisse la place au suivant.
 */
function fromMicrodata(html: string): ExtractedPrice | null {
  const root: Scope = { parent: null, currency: null, nested: null };
  const stack: { name: string; scope: Scope }[] = [];
  const prices: { amount: string; scope: Scope }[] = [];
  // Commentaires sautés d'un bloc : une balise commentée ne compte pas.
  const re = /<!--|<(?:[^<>"']|"[^"<]*"|'[^'<]*')*>/g;
  let m: RegExpExecArray | null;
  while ((m = re.exec(html)) !== null) {
    const tag = m[0];
    if (tag === "<!--") {
      const end = html.indexOf("-->", re.lastIndex);
      if (end < 0) break;
      re.lastIndex = end + 3;
      continue;
    }
    const head = /^<(\/?)([a-z][a-z0-9-]*)/i.exec(tag);
    if (!head) continue;
    const name = head[2].toLowerCase();
    if (head[1]) {
      // Fermeture : dépile jusqu'à l'ouverture correspondante (balises non fermées comprises).
      for (let i = stack.length - 1; i >= 0; i--) {
        if (stack[i].name === name) {
          stack.length = i;
          break;
        }
      }
      continue;
    }
    const scope = stack.length > 0 ? stack[stack.length - 1].scope : root;
    const attrs = tagAttrs(tag);
    const props = attrs.find((a) => a.name === "itemprop")?.value.toLowerCase().split(/\s+/) ?? [];
    const content = attrs.find((a) => a.name === "content");
    if (content && props.includes("price")) {
      prices.push({ amount: decodeHtmlEntities(content.value).trim(), scope });
    }
    if (content && props.includes("pricecurrency")) {
      const currency = normalizeCurrency(decodeHtmlEntities(content.value));
      if (currency && scope.currency === null) {
        scope.currency = currency;
        // Les ancêtres d'un scope déjà renseigné le sont aussi : on s'arrête là.
        for (let s = scope.parent; s && s.nested === null; s = s.parent) s.nested = currency;
      }
    }
    if (RAW_TEXT_ELEMENTS.has(name)) {
      const close = new RegExp(`</${name}`, "gi");
      close.lastIndex = re.lastIndex;
      if (!close.exec(html)) break;
      re.lastIndex = close.lastIndex;
      continue;
    }
    // « /> » (SVG, XHTML) : élément sans contenu, comme les éléments vides.
    if (VOID_ELEMENTS.has(name) || tag.endsWith("/>") || stack.length >= MAX_DEPTH) continue;
    stack.push({ name, scope: hasItemscope(tag) ? { parent: scope, currency: null, nested: null } : scope });
  }
  for (const { amount, scope } of prices) {
    // Devise du scope le plus proche qui en a une, sinon d'un scope voisin dans le même
    // produit (jamais la page entière : ce serait la devise d'un autre article).
    let s: Scope | null = scope;
    while (s && s.currency === null) s = s.parent;
    const parent = scope.parent;
    const currency = s?.currency ?? (parent && parent !== root ? parent.nested : null);
    const r = currency ? combine(amount, currency) : null;
    if (r) return r;
  }
  return null;
}

const hasMicrodataPrice = (tags: Tag[]) =>
  tags.some((attrs) => attrs.some((a) => a.name === "itemprop" && /(^|\s)price(\s|$)/i.test(a.value)));

export function extractPriceFromHtml(html: string, tags?: Tag[]): ExtractedPrice | null {
  const fromLd = fromJsonLd(html);
  if (fromLd) return fromLd;
  const all = tags ?? tokenizeTags(html);
  return fromMetaTags(all) ?? (hasMicrodataPrice(all) ? fromMicrodata(html) : null);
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
