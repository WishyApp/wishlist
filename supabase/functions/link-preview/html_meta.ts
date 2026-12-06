// Lecture des balises <meta> et métadonnées Jina, partagée par fetch_preview.ts et price.ts.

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

// Balise HTML : les valeurs entre guillemets peuvent contenir « > » (« Homme > Chaussures »),
// mais pas « < », ce qui garde le parcours linéaire sur un HTML mal formé.
const TAG_SRC = `<(?:[^<>"']|"[^"<]*"|'[^'<]*')*>`;
export const tagRe = () => new RegExp(TAG_SRC, "g");

export type Attr = { name: string; value: string; at: number };
export type Tag = Attr[];

/**
 * Attributs à valeur d'une balise (entre guillemets simples ou doubles, ou sans guillemets), avec
 * leur position. Un seul regex consomme toujours un attribut entier (nom, puis
 * valeur éventuelle) : il ne repart jamais à l'intérieur d'un nom ou d'une
 * valeur, donc temps linéaire même sur une valeur de 500 Ko.
 */
export function tagAttrs(tag: string): Tag {
  const attrRe = /([^\s"'<>=/]+)(?:\s*=\s*(?:"([^"]*)"|'([^']*)'|([^\s"'<>`]+)))?/g;
  const out: Tag = [];
  for (const m of tag.matchAll(attrRe)) {
    let value = m[2] ?? m[3];
    if (value === undefined && m[4] !== undefined) {
      // Volontaire, hors spec HTML : sans guillemets, on retire le « / » de « /> » collé à la valeur
      // (« content=EUR/> »). Un navigateur le garde (« content=https://x.com/a/> »), mais pour
      // un prix ou une devise le « / » ferait échouer la lecture.
      value = m[4].endsWith("/") && tag[m.index! + m[0].length] === ">" ? m[4].slice(0, -1) : m[4];
    }
    if (value !== undefined) out.push({ name: m[1].toLowerCase(), value, at: m.index! });
  }
  return out;
}

/** Découpe la page une seule fois en balises avec leurs attributs. */
export function tokenizeTags(html: string): Tag[] {
  return [...html.matchAll(tagRe())].map((t) => tagAttrs(t[0]));
}

const asTags = (src: string | Tag[]): Tag[] => (typeof src === "string" ? tokenizeTags(src) : src);

/**
 * Valeur de `content` non vide de la première balise dont l'attribut `attr` vaut `key`.
 * Les balises sont parcourues une seule fois, sans chevauchement (classe sans
 * « < »). Comme avant, une balise où l'attribut précède `content` l'emporte
 * sur une balise où `content` vient d'abord.
 */
function metaAttr(src: string | Tag[], attr: string, key: string): string | null {
  const wanted = key.toLowerCase();
  let contentFirst: string | null = null;
  for (const attrs of asTags(src)) {
    const k = attrs.find((x) => x.name === attr && x.value.toLowerCase() === wanted);
    const c = attrs.find((x) => x.name === "content" && x.value);
    if (!k || !c) continue;
    const value = decodeHtmlEntities(c.value).trim();
    // Balise vide (" ", "&nbsp;") : absente, pour passer à la suivante ou au
    // repli (og:title vide → twitter:title).
    if (!value) continue;
    if (k.at < c.at) return value;
    contentFirst ??= value;
  }
  return contentFirst;
}

// Accepte la page brute ou ses balises déjà découpées (`tokenizeTags`) pour éviter de les relire.
export function metaContent(src: string | Tag[], property: string): string | null {
  return metaAttr(src, "property", property);
}

export function metaName(src: string | Tag[], name: string): string | null {
  return metaAttr(src, "name", name);
}

/** Les métadonnées Jina peuvent être une chaîne ou une liste (balises en double). */
export function firstString(v: unknown): string | null {
  if (typeof v === "string") return v.trim() || null;
  if (Array.isArray(v)) return v.find((x) => typeof x === "string" && x.trim()) ?? null;
  return null;
}
