// En-tête Accept-Language envoyé aux pages, d'après la locale de l'appareil.

export const DEFAULT_ACCEPT_LANGUAGE = "fr-FR,fr;q=0.9,en;q=0.8";

const LANGUAGE_PATTERN = /^[a-z]{2,3}$/;
// Région ISO 3166 (US) ou UN M.49 (419, 001).
const REGION_PATTERN = /^([A-Z]{2}|[0-9]{3})$/;

/**
 * Locale BCP 47 normalisée (`en_us` -> `en-US`, `es-419`). Une région invalide
 * est écartée (`en-USA` -> `en`) ; null seulement si la langue est absente ou
 * invalide.
 */
export function normalizeLocale(locale: unknown): string | null {
  if (typeof locale !== "string") return null;
  const trimmed = locale.trim();
  if (trimmed.length > 16) return null;
  const parts = trimmed.replace(/_/g, "-").split("-");
  const lang = parts[0].toLowerCase();
  if (!LANGUAGE_PATTERN.test(lang)) return null;
  const region = parts.length === 2 ? parts[1].toUpperCase() : "";
  return REGION_PATTERN.test(region) ? `${lang}-${region}` : lang;
}

export function acceptLanguageFor(locale: unknown): string {
  const normalized = normalizeLocale(locale);
  if (!normalized) return DEFAULT_ACCEPT_LANGUAGE;
  const [lang, region] = normalized.split("-");
  return region ? `${normalized},${lang};q=0.9` : lang;
}
