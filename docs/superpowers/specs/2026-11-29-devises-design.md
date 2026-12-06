# Devises multiples : conception

Date : 2026-11-29. Statut : validé dans la discussion, relu (builder check), en attente de validation du document.

## Pourquoi

L'app est sortie dans beaucoup de pays mais n'affiche qu'une devise : l'euro est codé en dur dans `Formatters.currency` (`wishlist/lib/shared/utils/formatters.dart`) et `wishs.price` est un `double precision` sans devise. Un utilisateur américain qui tape 30 voit « 30,00 € ».

Le but : que chacun voie sa monnaie sans rien régler, et puisse en choisir une autre pour un vœu précis (achat sur un site étranger) sans que le formulaire s'alourdisse. L'UX doit rester évidente pour l'usage courant, où une personne n'utilise qu'une devise.

## Objectifs

- Chaque utilisateur a une devise par défaut, déduite de la région du téléphone et modifiable dans les réglages.
- Chaque vœu porte sa propre devise. À la création, c'est la devise par défaut de son auteur.
- Le total des vœux réservés s'affiche dans la devise par défaut de la personne qui regarde, converti si besoin.
- Le tri par prix compare des montants convertis dans la devise de la personne qui regarde.
- Le détail d'un vœu affiche le prix d'origine (c'est le prix de l'objet en boutique), puis « ≈ montant converti » dans la devise de la personne qui regarde quand elle diffère.

## Non-objectifs

- Récupérer le prix depuis un lien (link-preview). Prévu juste après, dans sa propre PR (voir « Suite »). Cette PR prépare seulement le terrain.
- Historiser les taux de change.

## Anti-objectifs

- Un total présenté comme exact alors qu'il est converti. Un total converti porte toujours « ≈ ».
- Un formulaire de vœu plus chargé pour la personne qui n'utilise qu'une devise.
- Une devise proposée qui n'aurait pas de taux : elle casserait le total et le tri.

## Décisions prises

1. **Devise par vœu**, avec la devise du profil par défaut (option retenue face à « une devise par utilisateur », qui aurait réétiqueté tous les vœux le jour où quelqu'un change de devise).
2. **Vœux existants : EUR.** Ils restent en euros, quelle que soit la région de leur auteur.
3. **Modifier un vœu existant garde sa devise.** Seule la création prend la devise par défaut.
4. **Un vœu créé depuis un lien partagé** prend la devise par défaut.
5. **Total des réservés** dans la devise de la personne qui regarde, avec conversion.
6. **Tri par prix** sur les montants convertis, avec les mêmes taux.
7. **Devises proposées** : celles fournies par ExchangeRate-API (≈ 160), figées dans le code de l'app.
8. **Source des taux : ExchangeRate-API, plan gratuit avec clé.** L'accès sans clé (open.er-api.com) impose d'afficher « Rates By Exchange Rate API » partout où les taux servent ; le plan gratuit avec clé n'impose aucun crédit et donne les mêmes devises. Taux BCE (Frankfurter) écartés : une trentaine de devises seulement. Le compte est créé (2026-11-29).
9. **Symboles** : la devise par défaut de la personne qui regarde s'affiche avec son symbole simple (« 30 € », « 30 $ » pour un Canadien qui voit des CAD) ; toute autre devise s'affiche avec son code ISO (« 30 USD », « 4 500 JPY »). Pas d'ambiguïté entre dollars, et pas de table de symboles par langue.

## Approches envisagées pour la devise par défaut

| Approche | Résultat | Verdict |
|---|---|---|
| `CurrencyFormat.fromLocale()` de `currency_formatter` (déjà installé), donc `intl` sur la locale complète | Faux quand la paire langue + pays n'est pas connue d'`intl` : `en_FR` → USD, `en_DE` → USD, `fr_MA` → EUR, `fr_SN` → EUR, `ar_AE` → EGP (testé le 2026-11-29) | Écartée |
| Code pays seul (`PlatformDispatcher.instance.locale.countryCode`) + table pays → devise ISO 4217 dans le code | Indépendant de la langue, couvre tous les pays | **Retenue** |
| Package tiers pays → devise | Une dépendance de plus pour une table de 250 lignes qui ne bouge presque jamais | Écartée |

Repli si le pays est absent ou inconnu de la table : EUR.

## Conception

### Données (Supabase)

- `wishs.currency text NOT NULL DEFAULT 'EUR'`, contrainte `CHECK (currency ~ '^[A-Z]{3}$')`. Le défaut sert deux cas : les vœux existants (décision 2) et les versions de l'app déjà en stores, qui insèrent sans devise et continuent donc à créer des vœux en EUR comme aujourd'hui.
- `profiles.currency text NULL`, même contrainte. `NULL` veut dire « pas encore déterminée ». Les policies de `profiles` restent telles quelles : la devise n'est pas sensible.
- Table `exchange_rates` : `currency text PRIMARY KEY`, `rate numeric NOT NULL` (unités de la devise pour 1 USD), `updated_at timestamptz NOT NULL`. Lecture pour `authenticated`, aucune écriture côté client.
- Migrations idempotentes, selon `docs/supabase-migrations.md`.

### Taux de change

- Nouvelle Edge Function `refresh-exchange-rates` : appelle `https://v6.exchangerate-api.com/v6/<clé>/latest/USD` et fait un upsert de `conversion_rates` dans `exchange_rates`. La clé est lue dans le secret Supabase `EXCHANGE_RATE_API_KEY` (dev et prod), jamais dans le dépôt. Si l'appel échoue ou que la réponse n'a pas `result: "success"`, elle n'écrit rien : on garde les derniers taux connus.
- Usage autorisé par le fournisseur : cache et conversion. Interdit : redistribuer les taux. L'app lit `exchange_rates` pour ses calculs ; on n'expose pas ces taux ailleurs (pas d'écran qui les liste, pas d'API publique).
- Déclenchement quotidien par `pg_cron` (déjà utilisé, cf. `20261030100001_user_card_states.sql`) via `pg_net`. Le moyen d'authentifier l'appel (secret partagé dans Vault, ou fonction déployée en `--no-verify-jwt` avec vérification d'un en-tête) est laissé au développeur, à condition que personne d'autre ne puisse déclencher la fonction.
- Une première exécution à la main après le déploiement, pour que la table ne soit pas vide.
- L'app lit toute la table (≈ 160 lignes) une fois par session et la garde en cache dans un provider. Elle n'appelle jamais le fournisseur directement.

Conversion : `montant × rate[cible] / rate[source]`. Si un taux manque (table vide, devise absente) :
- total : on additionne seulement ce qui est convertible et on affiche le total avec « ≈ » ; si rien n'est convertible, on affiche les totaux par devise (« 120 € · 45 USD ») ;
- tri : un vœu non convertible est traité comme s'il n'avait pas de prix.

Péremption : si le rafraîchissement quotidien échoue longtemps, l'app ignore les taux dont `updated_at` dépasse un seuil (nombre de jours fixé côté app) et les traite comme absents, avec les mêmes comportements. Géré dans la PR #411.

### Devise par défaut

- Au démarrage, une fois connecté : si `profiles.currency` est `NULL`, l'app la calcule (code pays du téléphone → table) et l'enregistre. Les utilisateurs existants passent par ce chemin à la première ouverture de la nouvelle version, de même que les nouveaux inscrits (tous modes de connexion confondus).
- La table pays → devise est un fichier Dart généré une fois depuis les données CLDR (`territoryInfo` / `currencyData`, devise courante sans date de fin). On garde le script de génération dans `scripts/`.
- Réglages : une ligne « Devise » ouvre le même sélecteur que le formulaire. Changer de devise ne modifie aucun vœu existant.

### Sélecteur de devise

- Liste figée dans le code : les codes renvoyés par ExchangeRate-API au moment du développement, avec leur nom en français et en anglais (table générée depuis CLDR, à côté de la table pays → devise).
- Ordre : la devise par défaut, puis les 3 dernières utilisées (gardées localement sur l'appareil), puis toutes les autres par ordre alphabétique du nom traduit.
- Recherche par nom traduit ou par code (« dollar », « cad »), sans tenir compte des accents ni de la casse.
- Présentation : bottom sheet, dans le style des autres bottom sheets de l'app.

### Formulaire de vœu

- La devise du vœu s'affiche en suffixe du champ prix, selon la règle des symboles (décision 9) : « € » pour sa propre devise, « USD » pour une autre. On la touche pour ouvrir le sélecteur.
- Création : devise par défaut de l'utilisateur. Modification : devise du vœu.
- `WishCreateRequest` et la mise à jour envoient `currency`. `Wish` lit `currency`.
- `WishPrefillData` reçoit un champ `currency` optionnel, sérialisé dans l'URL de préremplissage (comme `price`). S'il est absent, on prend la devise par défaut. Pour l'instant personne ne le remplit : c'est la place que prendra la devise renvoyée par link-preview.

### Affichage

- `Formatters.currency` prend le code ISO du montant et celui de la devise par défaut de la personne qui regarde, et formate avec `intl` (`NumberFormat.currency(locale: <locale de l'app>, name: code, symbol: …)`), qui accepte n'importe quel code ISO. Symbole : `NumberFormat.simpleCurrency(locale: <locale>, name: code).currencySymbol` si c'est la devise par défaut, le code ISO sinon (décision 9). On supprime `currency_formatter` du `pubspec.yaml` s'il n'est plus utilisé nulle part.
- Le nombre de décimales suit la devise (`NumberFormat` gère JPY sans décimales, etc.) plutôt que d'être fixé à 2.
- Écrans concernés : carte de vœu (`wish_card.dart`), consultation (`consult_wish_info_container.dart`), formulaire (`wish_form_fields.dart`, `wish_form_screen.dart`), total des réservés (`booked_wishes_stats.dart`).

### Calculs

- Total des réservés (`booked_wishes_stats.dart`) : chaque prix converti dans la devise de la personne qui regarde, puis additionné. Le total porte « ≈ » dès qu'au moins un vœu a été converti. Si tout est déjà dans sa devise, on n'affiche pas de « ≈ ».
- Tri par prix (`wish_sort_utils.dart`) : on compare les montants convertis. Les vœux sans prix gardent leur place actuelle dans le tri.
- Détail d'un vœu (`consult_wish_info_container.dart`) : prix d'origine, puis « ≈ montant converti » en dessous. La ligne n'apparaît que lorsque la devise du profil est connue et que les taux permettent la conversion, pour éviter qu'elle apparaisse puis disparaisse (la devise du téléphone sert de repli pendant le chargement du profil, ou si sa lecture échoue : nouvel essai toutes les 30 s).
- Aucun autre calcul n'utilise les prix aujourd'hui. Le récap de l'année, les vœux terminés et les cartes de l'accueil ne lisent pas `price` (vérifié le 2026-11-29).

### Compatibilité avec les versions en stores

- Une ancienne version continue de créer des vœux en EUR (défaut de la colonne), ce qui reproduit le comportement actuel.
- Une ancienne version affiche avec « € » un vœu créé en USD par une nouvelle version. C'est accepté. Relever `min_version` pour corriger ce cas est une décision à part, prise au moment de la release.
- La migration est purement additive, donc compatible avec les builds en stores. Elle peut partir en prod avant la release.

## Tests

- Unitaires : table pays → devise (FR, US, CA, CH, MA, SN, AE, pays absent), conversion (devise identique, taux manquant), total (une devise, plusieurs, aucune convertible), tri avec devises mélangées, formatage (EUR, USD, JPY, CHF) en français et en anglais, en devise par défaut (symbole) et en devise étrangère (code), recherche du sélecteur (accents, code).
- Widgets : suffixe du champ prix et ouverture du sélecteur, total avec et sans « ≈ ».
- Goldens touchés : rendus par la CI, jamais commités depuis un Mac.
- Edge Function : test Deno du parsing de la réponse et du cas d'échec (aucune écriture).
- SQL : défaut et contrainte de `wishs.currency`, lecture de `exchange_rates` refusée à `anon` et permise à `authenticated`, écriture refusée au client.

## Laissé au développeur

- Découpage en PR (par exemple : base + taux, puis app), dans le respect d'une PR par sujet.
- Nommage des providers et des fichiers.
- Heure du cron.
- Moyen d'authentifier l'appel du cron vers l'Edge Function (voir plus haut).

## Suite : prix depuis link-preview

PR séparée, après celle-ci. `link-preview` lit le prix et sa devise dans le JSON-LD (`Offer.price`, `Offer.priceCurrency`) ou dans les balises `product:price:amount` / `product:price:currency`, et renvoie `price` + `currency`. L'app remplit `WishPrefillData.price` et `.currency` avec, si la devise fait partie de la liste proposée. Sinon, elle laisse le prix vide. Il y aura des trous (Amazon bloque souvent, et certaines pages n'ont pas ces données) : le champ reste alors vide, comme aujourd'hui.
