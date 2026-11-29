// En-tête Accept-Language envoyé aux pages, d'après la locale de l'appareil.

export const DEFAULT_ACCEPT_LANGUAGE = "fr-FR,fr;q=0.9,en;q=0.8";

const LOCALE_PATTERN = /^[a-z]{2,3}(-[A-Z]{2})?$/;

/** Locale BCP 47 normalisée (`en_us` -> `en-US`), ou null si absente ou invalide. */
export function normalizeLocale(locale: unknown): string | null {
  if (typeof locale !== "string" || locale.length > 16) return null;
  const [lang, region, ...rest] = locale.trim().replace(/_/g, "-").split("-");
  if (rest.length > 0) return null;
  const normalized = region === undefined
    ? lang.toLowerCase()
    : `${lang.toLowerCase()}-${region.toUpperCase()}`;
  return LOCALE_PATTERN.test(normalized) ? normalized : null;
}

export function acceptLanguageFor(locale: unknown): string {
  const normalized = normalizeLocale(locale);
  if (!normalized) return DEFAULT_ACCEPT_LANGUAGE;
  const [lang, region] = normalized.split("-");
  return region ? `${normalized},${lang};q=0.9` : lang;
}
