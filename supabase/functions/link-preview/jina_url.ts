/**
 * Adresse transmise à Jina Reader : celle du lien sans ses paramètres de
 * requête ni son fragment. Ils peuvent porter des données personnelles (jeton,
 * email, numéro de commande) et Jina est un tiers ; la lecture directe de la
 * page, elle, garde l'adresse complète.
 *
 * L'adresse a déjà passé assertPublicUrl (http/https, sans identifiants).
 * Lève une TypeError si elle n'est pas une URL valide.
 */
export function jinaTargetUrl(url: string): string {
  const parsed = new URL(url);
  parsed.search = "";
  parsed.hash = "";
  return parsed.toString();
}
