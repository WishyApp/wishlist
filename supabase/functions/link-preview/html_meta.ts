// Lecture des balises <meta> et métadonnées Jina, partagée par index.ts et price.ts.

/**
 * Décode les entités HTML d'un attribut (« L&#039;Or&eacute;al &amp; Co » →
 * « L'Oréal & Co »), y compris dans les URL d'image (`?a=1&amp;b=2`).
 * Une seule passe : « &amp;lt; » donne « &lt; », pas « < ». Les entités
 * nommées inconnues sont laissées telles quelles.
 */
const NAMED_ENTITIES: Record<string, string> = {
  amp: "&", quot: '"', apos: "'", lt: "<", gt: ">", nbsp: "\u00a0",
  eacute: "é", Eacute: "É", egrave: "è", Egrave: "È", ecirc: "ê", Ecirc: "Ê",
  euml: "ë", agrave: "à", Agrave: "À", acirc: "â", ccedil: "ç", Ccedil: "Ç",
  icirc: "î", iuml: "ï", ocirc: "ô", ugrave: "ù", ucirc: "û", uuml: "ü",
  oelig: "œ", rsquo: "\u2019", lsquo: "\u2018", ldquo: "\u201c", rdquo: "\u201d",
  laquo: "«", raquo: "»", hellip: "…", ndash: "–", mdash: "—", euro: "€",
  deg: "°", reg: "®", copy: "©", trade: "™",
};
export function decodeHtmlEntities(s: string): string {
  return s.replace(/&(#x[0-9a-f]+|#\d+|[a-z]+);/gi, (match, code: string) => {
    if (code[0] === "#") {
      const n = code[1] === "x" || code[1] === "X"
        ? parseInt(code.slice(2), 16)
        : Number(code.slice(1));
      return Number.isFinite(n) && n > 0 && n <= 0x10ffff ? String.fromCodePoint(n) : match;
    }
    return NAMED_ENTITIES[code] ?? NAMED_ENTITIES[code.toLowerCase()] ?? match;
  });
}

export function metaContent(html: string, property: string, quote: string = '"'): string | null {
  const escaped = property.replace(/[.*+?^${}()|[\]\\]/g, "\\$&");
  const re = new RegExp(
    `property=${quote}${escaped}${quote}[^>]*content=${quote}([^${quote}]+)${quote}`,
    "i"
  );
  const m = html.match(re);
  if (m) return decodeHtmlEntities(m[1]).trim();
  const re2 = new RegExp(
    `content=${quote}([^${quote}]+)${quote}[^>]*property=${quote}${escaped}${quote}`,
    "i"
  );
  const m2 = html.match(re2);
  return m2 ? decodeHtmlEntities(m2[1]).trim() : null;
}

export function metaName(html: string, name: string, quote: string = '"'): string | null {
  const escaped = name.replace(/[.*+?^${}()|[\]\\]/g, "\\$&");
  const re = new RegExp(
    `name=${quote}${escaped}${quote}[^>]*content=${quote}([^${quote}]+)${quote}`,
    "i"
  );
  const m = html.match(re);
  if (m) return decodeHtmlEntities(m[1]).trim();
  const re2 = new RegExp(
    `content=${quote}([^${quote}]+)${quote}[^>]*name=${quote}${escaped}${quote}`,
    "i"
  );
  const m2 = html.match(re2);
  return m2 ? decodeHtmlEntities(m2[1]).trim() : null;
}

/** Les métadonnées Jina peuvent être une chaîne ou une liste (balises en double). */
export function firstString(v: unknown): string | null {
  if (typeof v === "string") return v.trim() || null;
  if (Array.isArray(v)) return v.find((x) => typeof x === "string" && x.trim()) ?? null;
  return null;
}
