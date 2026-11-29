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

/**
 * Valeur de `content` de la première balise dont l'attribut `attr` vaut `key`
 * (guillemets `quote`). Les balises sont parcourues une seule fois, sans
 * chevauchement (classe sans « < »), et leurs attributs lus un à un : temps
 * linéaire même sur un HTML hostile (« <meta property="x" » répété).
 * Comme avant, une balise où l'attribut précède `content` l'emporte sur une
 * balise où `content` vient d'abord.
 */
// Balise HTML : les valeurs entre guillemets peuvent contenir « > » (« Homme > Chaussures »),
// mais pas « < », ce qui garde le parcours linéaire sur un HTML mal formé.
const TAG_SRC = `<(?:[^<>"']|"[^"<]*"|'[^'<]*')*>`;
export const tagRe = () => new RegExp(TAG_SRC, "g");

function metaAttr(html: string, attr: string, key: string, quote: string): string | null {
  const q = quote === "'" ? "'" : '"';
  const attrRe = new RegExp(`([^\\s"'<>=/]+)\\s*=\\s*${q}([^${q}]*)${q}`, "g");
  const wanted = key.toLowerCase();
  let contentFirst: string | null = null;
  for (const tag of html.matchAll(tagRe())) {
    let keyAt = -1;
    let contentAt = -1;
    let content = "";
    for (const m of tag[0].matchAll(attrRe)) {
      const name = m[1].toLowerCase();
      if (name === attr && keyAt < 0 && m[2].toLowerCase() === wanted) keyAt = m.index!;
      else if (name === "content" && contentAt < 0 && m[2]) {
        contentAt = m.index!;
        content = m[2];
      }
    }
    if (keyAt < 0 || contentAt < 0) continue;
    if (keyAt < contentAt) return decodeHtmlEntities(content).trim();
    contentFirst ??= decodeHtmlEntities(content).trim();
  }
  return contentFirst;
}

export function metaContent(html: string, property: string, quote: string = '"'): string | null {
  return metaAttr(html, "property", property, quote);
}

export function metaName(html: string, name: string, quote: string = '"'): string | null {
  return metaAttr(html, "name", name, quote);
}

/** Les métadonnées Jina peuvent être une chaîne ou une liste (balises en double). */
export function firstString(v: unknown): string | null {
  if (typeof v === "string") return v.trim() || null;
  if (Array.isArray(v)) return v.find((x) => typeof x === "string" && x.trim()) ?? null;
  return null;
}
