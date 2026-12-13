# Cadeau commun : plan d'implémentation

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** permettre au propriétaire de passer un wish en cadeau commun, et à ses amis d'y participer d'un montant, avec une progression visible selon les règles de surprise des réservations.

**Architecture:** une table `wish_contributions` à côté des réservations, lisible sans sa colonne `amount` (privilèges par colonne) ; les totaux passent par la RPC `get_group_gift_progress`. Côté app, le wish embarque ses participants et reçoit sa progression par la RPC ; écriture par un service, comme les réservations ; temps réel sur la nouvelle table.

**Tech Stack:** Postgres / Supabase (migrations idempotentes, RLS, privilèges par colonne, Realtime), Flutter (Riverpod, Freezed, `mocktail`, `adaptive_test`).

**Spec:** `docs/superpowers/specs/2026-12-13-cadeau-commun-design.md` (validée le 2026-12-13).

## Global Constraints

- Migrations idempotentes selon `docs/supabase-migrations.md`, jamais modifier une migration mergée. Fonctions : `SECURITY DEFINER` seulement si nécessaire, `SET search_path = ''`, noms qualifiés `public.`, `REVOKE ALL ... FROM PUBLIC, anon[, authenticated]` puis les seuls `GRANT` utiles. Une fonction redéfinie reprend sa dernière définition à l'identique, plus le changement.
- `scripts/check_supabase_migrations.sh origin/main` vert avant chaque push qui touche `supabase/` ou `supabase-tests/` (Docker ; image `SUPABASE_POSTGRES_IMAGE` surchargeable si le registre AWS n'est pas joignable).
- Jamais `select=*` ni `return=representation` sur `wish_contributions` : la colonne `amount` n'est pas lisible.
- Toute chaîne de l'app dans `app_fr.arb`, `app_en.arb` **et** `app_hy.arb`, tutoiement en français.
- Commentaires SQL et Dart en anglais, docs en français. Commits conventionnels, terminés par la ligne `Co-Authored-By` de la session.
- Goldens rendus par la CI uniquement. `build_runner` + fichiers générés commités avant tout push qui touche Riverpod/Freezed, puis `dart format lib test`.
- Flutter 3.50.2 (`wishlist/pubspec.yaml`).
- Une PR par lot : PR 1 → T1-T3 (`feat/group-gift-db`), PR 2 → T4-T9 (`feat/group-gift-app`, empilée sur PR 1). Tanguy (`tanguymossion`) en reviewer.

## Review Focus

1. **Aucun montant individuel lisible par un autre** que celui qui participe : ni par la table, ni par le temps réel, ni par la RPC. Testé en T2 (`expect_denied` sur `amount`, catalogue) et vérifié sur dev en T5 (événement reçu par un ami).
2. **Surprise** : la personne fêtée qui cache les réservations ne voit ni progression ni participant, sur la carte comme dans l'écran du wish. Testé en T2 (RPC à `NULL`) et T7/T8 (widgets).
3. **Anciennes versions** : une réservation sur un cadeau commun est refusée (RLS, puis trigger sous verrou). Testé en T1.
4. **Plafond** : la somme ne dépasse jamais le prix. Testé en T2 ; l'app borne la saisie au reste connu (T8).
5. **Carte** : même hauteur qu'une carte classique. Testé en T7.

---

## PR 1 : base de données (`feat/group-gift-db`)

### Task 1: mode du wish — fait

**Files:** `supabase/migrations/20261213120000_group_gift_mode.sql`, test dans `supabase-tests/group_gift.sql`.

**Produces:** type `public.wish_funding_mode ('booking','group_gift')` ; `wishs.funding_mode NOT NULL DEFAULT 'booking'`, `wishs.pot_url text NULL` ; contraintes `wishs_group_gift_needs_price`, `wishs_group_gift_single_quantity`, `wishs_pot_url_only_group_gift`, `wishs_pot_url_max_length` ; `can_book_wish` refuse un cadeau commun ; `check_wish_not_overbooked` relit le mode sous verrou (`'wish_is_group_gift'`).

- [x] Tests SQL, migration, script vert.

### Task 2: participations — fait

**Files:** `supabase/migrations/20261213120001_wish_contributions.sql`, `supabase-tests/group_gift.sql`.

**Produces:** table `public.wish_contributions (id uuid, wish_id, user_id, amount numeric(14,3), created_at, updated_at, UNIQUE (user_id, wish_id))`, `REPLICA IDENTITY FULL`, publiée ; privilèges `SELECT (id, wish_id, user_id, created_at, updated_at)`, `INSERT (wish_id, user_id, amount)`, `UPDATE (amount)`, `DELETE` ; quatre policies ; `can_contribute_to_wish(bigint)` ; triggers `check_group_gift_contribution` (`'group_gift_over_target'`, `'group_gift_received'`, `'group_gift_disabled'`), `guard_received_group_gift`, `check_wish_funding_change` (`'wish_has_bookings'`, `'group_gift_has_contributions'`, `'group_gift_currency_locked'`) ; RPC `get_group_gift_progress(bigint[]) → (wish_id, contributed, contributors, my_amount)` ; redéfinitions de `has_booked_wish_in`, `can_read_wish`, `can_read_profile`, `can_read_completed_wish`.

- [x] Tests SQL, migration, script vert.

### Task 3: wish supprimé — fait

**Files:** `supabase/migrations/20261213120002_group_gift_removals.sql`, `supabase-tests/group_gift.sql`.

**Produces:** `booked_wish_removals.kind ('booking'|'contribution')` ; `record_booked_wish_removals` et `record_booked_wish_removal_on_wish_delete` couvrent les participations ; `notify_booked_wish_removed` ignore `kind = 'contribution'`.

- [x] Tests SQL, migration, script vert.

---

## PR 2 : app Flutter (`feat/group-gift-app`)

Tous les chemins sont relatifs à `wishlist/`.

### Task 4: modèles

**Files:**
- Modify: `lib/shared/models/wish/wish.dart`, `lib/shared/models/wish/create_request/wish_create_request.dart`, `lib/shared/models/booked_wish_with_details/booked_wish_with_details.dart`
- Create: `lib/shared/models/wish_contribution/wish_contribution.dart`, `lib/shared/models/group_gift_progress/group_gift_progress.dart`
- Test: `test/shared/models/wish/wish_test.dart`, `test/shared/models/booked_wish_with_details/booked_wish_with_details_test.dart`

**Produces:**
- `enum WishFundingMode { booking, groupGift }`, JSON `booking` / `group_gift`.
- `Wish` : `fundingMode` (défaut `booking`), `potUrl`, `contributions` (`IList<WishContribution>`, `includeToJson: false`), `groupGiftProgress` (`GroupGiftProgress?`, hors JSON), reportés dans le `copyWith` manuel (`Optional` pour `potUrl`) et dans `WishCreateRequest`.
- Getters : `isGroupGift`, `groupGiftRatio` (`contributed / price`, borné à `[0, 1]`, `null` si progression cachée), `groupGiftRemaining` (≥ 0), `isGroupGiftComplete`. `availableQuantity`, `bookableQuantity` et `isFullyBooked` traitent un cadeau commun comme non réservable.
- `WishContribution` : `id`, `userId`, `createdAt`, `userPseudo`, `userAvatarUrl` (aplatis comme pour `WishTakenByUser`).
- `GroupGiftProgress` : `contributed` (`double?`), `contributors` (`int?`), `myAmount` (`double?`) ; `isHidden`.
- `BookedWishWithDetails.contributionAmount` (`double?`, nul pour une réservation).

- [x] **Step 1:** tests du modèle : ratio (0, 68 %, borné à 100 % quand le prix baisse sous le total), reste, progression cachée, un cadeau commun n'est jamais réservable, JSON aller-retour de `funding_mode` et `pot_url`.
- [x] **Step 2:** code, `build_runner`, tests verts.
- [x] **Step 3: Commit** `feat(group-gift): wish models`.

### Task 5: données et erreurs

**Files:**
- Modify: `lib/shared/infra/repositories/wish/supabase_wish_repository.dart`, `lib/shared/infra/repositories/wish/supabase_wish_stream_repository.dart`, `lib/shared/infra/utils/postgrest_user_message_key.dart`, `lib/shared/infra/app_exception.dart`
- Create: `lib/shared/infra/repositories/wish_contribution/` (interface, implémentation Supabase, provider), `lib/shared/infra/wish_contribution_service.dart`
- Test: `test/shared/infra/repositories/wish_contribution/supabase_wish_contribution_repository_test.dart`, `test/shared/infra/repositories/wish/supabase_wish_repository_test.dart`, `test/shared/infra/repositories/wish/supabase_wish_stream_repository_test.dart`, `test/shared/infra/utils/postgrest_user_message_key_test.dart`

**Produces:**
- Sélections de wish (`getWishsFromWishlist`, `getWishById`, `updateWish`, `getBookedWishesByUser`) : `contributions:wish_contributions(id, user_id, created_at, profiles(pseudo, avatar_url))` en plus ; puis un appel `get_group_gift_progress` pour les ids des cadeaux communs, fusionné dans `groupGiftProgress`.
- `getBookedWishesByUser` : les participations de l'utilisateur (`wish_contributions` filtré sur `user_id`, wish embarqué comme pour les réservations, colonnes listées) ; montant tiré de `my_amount`.
- Flux : rechargement sur `wish_contributions` dans les trois `watch*` (filtre `wish_id` ou `user_id` comme pour les réservations).
- `WishContributionRepository` : `contribute(wishId, amount)` (insert, `Prefer: return=minimal`), `updateAmount(wishId, amount)`, `withdraw(wishId)` ; `WishContributionService` + provider.
- `AppUserMessageKey` : `groupGiftOverTarget`, `groupGiftReceived`, `groupGiftDisabled`, `wishIsGroupGift`, `wishHasBookings`, `groupGiftHasContributions`, `groupGiftCurrencyLocked`, mappés depuis les clés `23514` de la spec.

- [x] **Step 1:** tests `MockClient` : URL et corps de l'insert (colonnes listées, pas de `select`), appel RPC, fusion de la progression, mapping des sept clés.
- [x] **Step 2:** code, tests verts.
- [ ] **Step 3: Vérification sur dev** (migration de PR 1 appliquée) : un ami abonné à `wish_contributions` reçoit un INSERT d'un autre ami **sans** `amount` dans `record` ; un DELETE ne porte que `id`. Noter le résultat dans la PR. *Non faite : pas d'accès au projet dev depuis la session ; à faire avant merge.*
- [x] **Step 4: Commit** `feat(group-gift): read and write contributions`.

### Task 6: formulaire du wish

**Files:**
- Modify: `lib/modules/wishs/view/widgets/wish_form_fields.dart`, `lib/modules/wishs/view/wish_form_screen.dart`
- Test: `test/modules/wishs/view/wish_form_screen_test.dart` (ou le test existant du formulaire)

**Produces:** bloc « Cadeau commun » sous la ligne prix / quantité (`AppSwitch`) ; inactif sans prix > 0, ou si le wish a des réservations visibles ; activé : quantité à 1 et désactivée, aide + champ « Lien de la cagnotte (optionnel) » révélés par `AnimatedSize` (~250 ms, durée nulle si `MediaQuery.disableAnimationsOf`), contrôleur gardé dans l'état ; devise et interrupteur désactivés si des participations sont visibles ; à l'enregistrement, `potUrl = null` si coupé, validation comme `validateWishLink`.

- [x] **Step 1:** tests : interrupteur inactif sans prix ; quantité forcée ; lien saisi, interrupteur coupé puis rallumé → valeur intacte ; enregistrement coupé → `potUrl` nul ; animations réduites → pas d'animation.
- [x] **Step 2:** code, textes fr/en/hy, tests verts.
- [x] **Step 3: Commit** `feat(group-gift): switch in the wish form`.

### Task 7: carte et onglets de la liste

**Files:**
- Modify: `lib/modules/wishlists/view/widgets/wish_card.dart`, `lib/modules/wishlists/view/wishlist_screen_display_provider.dart`
- Test: `test/modules/wishlists/view/widgets/wish_card_test.dart`, test du provider d'affichage

**Produces:** icône cadeau commun après le titre ; progression visible : ligne du prix « 68 % de 1 250,00 € » (une ligne, ellipse) et trait de 3 à 4 px en bas de la carte, rogné par l'arrondi, vert à 100 % ; progression cachée : icône + prix. Onglets : complet → « réservés », sinon « en attente » ; caché → « en attente ».

- [x] **Step 1:** tests : hauteur d'une carte cadeau commun = hauteur d'une carte classique (même titre), texte du pourcentage, cas caché, cas complet, onglets.
- [x] **Step 2:** code, tests verts, golden de la liste (CI).
- [x] **Step 3: Commit** `feat(group-gift): progress on the wish card`.

### Task 8: écran du wish et panneau « Participer »

**Files:**
- Modify: `lib/modules/wishs/view/widgets/consult_wish_info_container.dart`, `lib/modules/wishs/view/screens/consult_wish_screen.dart`
- Create: `lib/modules/wishs/view/widgets/group_gift_progress_section.dart`, `lib/shared/widgets/dialogs/contribution_dialog.dart`
- Test: `test/modules/wishs/view/consult_wish_group_gift_test.dart`, `test/shared/widgets/dialogs/contribution_dialog_test.dart`

**Produces:** section progression (icône + libellé, réuni / objectif, barre, %, reste, avatars et noms `friendName ?? pseudo`, trois puis « et N autres ») ; bouton « Ouvrir la cagnotte » ; actions « Participer », « Modifier ma participation », « Retirer ma participation » (confirmation), selon `canBook` et l'état reçu ; jamais « Je veux l'offrir » sur un cadeau commun. Panneau : montant dans la devise du wish (décimales de la devise), « ≈ » dans la devise de la personne, montants rapides 10/20/50 % de l'objectif arrondis à 1, 2 ou 5 × 10ⁿ et ≤ reste, « Le reste », rappel « Wishy n'encaisse rien », confirmation inactive à 0 ou au-delà du reste ; succès : retour, snackbar, `maybeAskPushPermissionWith`.

- [x] **Step 1:** tests : boutons par cas (ami, participant, propriétaire caché/visible, reçu, liste fermée) ; montants rapides et « Le reste » ; reste dépassé ; erreur serveur affichée.
- [x] **Step 2:** code, textes, tests verts.
- [x] **Step 3: Commit** `feat(group-gift): contribute from the wish screen`.

### Task 9: onglet « Mes réservations » et cartes d'accueil

**Files:**
- Modify: `lib/modules/booked_wishes/view/booked_wishes_screen.dart`, `lib/modules/booked_wishes/view/widgets/booked_wishes_stats.dart`, carte d'accueil « wish supprimé » (`lib/modules/home/cards/`)
- Test: `test/modules/booked_wishes/view/booked_wishes_screen_test.dart`, `test/modules/booked_wishes/view/widgets/booked_wishes_stats_test.dart`, test de la carte d'accueil

**Produces:** participations mêlées aux réservations, groupées par propriétaire, sous-titre « Ta participation : 40,00 € », offertes quand le wish est reçu ; total des statistiques = montant de la participation (converti) au lieu du prix ; carte d'accueil « auquel tu participais » pour `kind = 'contribution'`.

- [x] **Step 1:** tests : sous-titre, total mixte réservation + participation, carte d'accueil par `kind`.
- [x] **Step 2:** code, textes, tests verts.
- [x] **Step 3: Commit** `feat(group-gift): contributions in my bookings`.

## À la release

- Relever `min_version` dans `app_versions` (à la main, après publication des builds), comme le veut la décision 9.
