# Cadeau commun : conception

Date : 2026-12-13. Statut : validé le 2026-12-13.

Note de cadrage avec maquettes, partagée à l'équipe : « Wish participatif Wishy » (artefact claude.ai).

## Pourquoi

Un wish coûteux (vélo, console, appareil photo) reste « disponible » jusqu'au bout : personne ne le réserve seul, et la réservation est tout ou rien (`wish_taken_by_user.quantity`, entier ≥ 1). Les amis s'arrangent en dehors de Wishy, qui perd le suivi.

Le but : sur un wish choisi par son propriétaire, chaque ami indique le montant qu'il apporte. Le wish affiche une progression vers son prix. Wishy n'encaisse rien : comme une réservation, une participation est une promesse.

## Objectifs

- Le propriétaire (ou un co-propriétaire) passe un wish en **cadeau commun** depuis le formulaire, à condition qu'il ait un prix. Il peut y joindre un lien de cagnotte externe (Lydia, PayPal, Leetchi…).
- Un ami qui pourrait réserver le wish peut à la place **participer** d'un montant, le modifier ou le retirer.
- La carte du wish et son écran montrent la **progression** (montant réuni, pourcentage, participants), sans que la carte soit plus haute que celle d'un wish classique.
- La surprise est protégée comme pour les réservations : la personne fêtée ne voit la progression que si elle a choisi de voir les réservations.
- Les participations apparaissent dans l'onglet « Mes réservations » de celui qui participe, avec leur montant dans les totaux.
- Une ancienne version de l'app ne peut pas réserver un cadeau commun.

## Non-objectifs (V1)

- Encaisser de l'argent, rembourser, commissionner. Écarté, peut-être pour toujours (décision 1).
- Notifications push liées aux participations (objectif atteint, nouvelle participation, prix changé). V2.
- Porteur du cadeau, petit mot, participation anonyme. V2.
- Suggestion automatique du cadeau commun au-delà d'un seuil de prix. V2 : le seuil doit être pensé par devise.
- Demande de confirmation de réception (`receipt_requests`) pour un cadeau commun : elle est liée à une réservation. Le propriétaire marque le wish reçu lui-même, comme aujourd'hui. V2.
- Bilan de l'année (`year_recap_stats`) : il ignore les participations en V1.
- Copier un cadeau commun dans sa liste (`copy_wish.dart`) : la copie reste un wish classique, sans lien de cagnotte.

## Anti-objectifs

- Une carte de cadeau commun plus haute qu'une carte classique.
- Un montant individuel visible par quelqu'un d'autre que celui qui participe, dans l'app comme par l'API.
- Un dépassement de l'objectif, même quand deux amis valident en même temps.
- Une progression visible par la personne fêtée qui a choisi de ne pas voir les réservations.

## Décisions prises

Validées le 2026-12-13 (options recommandées de la note de cadrage).

1. **Participations déclaratives**, avec un lien de cagnotte externe optionnel, en V1.
2. **La personne fêtée suit le réglage existant** `can_owner_see_taken_wish` : désactivé, elle voit l'icône du cadeau commun et le prix, rien d'autre ; activé, elle voit la progression et les noms des participants.
3. **Entre amis : total et noms, sans montants individuels.** L'option anonyme viendra en V2. Limite acceptée : avec un seul participant, le total est son montant, et un ami qui compare le total avant et après un événement en temps réel peut en déduire une modification. L'app n'affiche ni l'un ni l'autre ; seul l'anonymat (V2) ou un total arrondi l'éviterait.
4. **Plafond à 100 %**, vérifié côté serveur sous verrou. Bouton « Le reste » dans l'app.
5. **Devise du wish** : on participe dans la devise du wish. L'équivalent dans la devise de la personne qui regarde s'affiche à titre indicatif (« ≈ »).
6. **Quantité fixée à 1** pour un cadeau commun : l'objectif est le prix.
7. **Mode bloqué dès la première participation (ou réservation), prix modifiable.** Le pourcentage est recalculé. La devise aussi est bloquée tant qu'il y a des participations (sinon les montants changeraient de sens).
8. **Porteur du cadeau en V2.**
9. **Garde-fou serveur et version minimale relevée** à la release.
10. **Suggestion automatique en V2.**

Affichage, retenu après la note de cadrage :

- **Nom affiché : « Wish commun »** (en : « Shared wish », hy : « Ընդհանուր ցանկություն »), choisi le 2026-12-13 après les premiers écrans. Le code et la base gardent `group_gift`.
- **Formulaire** : l'interrupteur dit « Tes amis se partagent le prix au lieu de le réserver. » Le champ du lien de cagnotte apparaît dans la même carte, sans phrase d'explication (le rappel « Wishy n'encaisse rien » reste dans la fenêtre de participation).
- **Écran du wish** : les participants sont des avatars dont les noms s'affichent dans une infobulle, comme sur la carte ; la cagnotte s'ouvre par la même icône que le lien du wish, à côté, sans libellé. Dans le formulaire, son champ « Cagnotte (optionnel) » a l'icône de lien et les mêmes boutons que le lien du wish : « coller », et « ouvrir » dès que le champ contient un lien (pour les deux champs : vide, il n'y a rien à ouvrir, et le libellé garde la place de s'afficher en entier).

- **Une icône** (une tirelire : les deux silhouettes désignent déjà les amis ailleurs dans l'app) suit le nom du wish, à la place d'une pastille « Cadeau commun ». Sur l'écran du wish, elle est accompagnée du libellé.
- **La carte garde sa hauteur** : le pourcentage prend la ligne du prix (« 68 % de 1 250,00 € »), et un trait fin en bas de la carte montre la progression. Il passe au vert quand l'objectif est atteint.
- **Le lien de cagnotte suit l'interrupteur** dans le formulaire : il apparaît et disparaît avec une animation courte (désactivée si l'utilisateur a réduit les animations), et garde sa valeur tant que le formulaire est ouvert.

## Approches envisagées

### Où stocker une participation

| Approche | Verdict |
|---|---|
| Colonne `amount` sur `wish_taken_by_user` | Écartée. La contrainte `quantity >= 1`, `check_wish_not_overbooked`, `receipt_requests` (clé étrangère vers la réservation), `guard_received_booking`, les statistiques et le bilan supposent tous une quantité. Les détourner multiplie les cas particuliers. |
| **Table `wish_contributions`** | **Retenue.** Elle reprend les règles des réservations (écriture, lecture, archivage) sans les toucher. |

### Comment cacher les montants individuels

La décision 3 interdit qu'un ami lise le montant d'un autre. Les amis d'une liste publique lisent pourtant les lignes des autres (il faut les noms, et le temps réel).

| Approche | Verdict |
|---|---|
| Lignes lisibles, montants cachés dans l'app seulement | Écartée : l'API les donne à n'importe quel ami. |
| Total dénormalisé sur `wishs` (colonnes mises à jour par trigger) | Écartée : la personne fêtée lit `wishs`, elle verrait la progression même avec les réservations cachées, et `log_wishs_activity` enregistrerait chaque participation comme une modification du wish. |
| **Lignes lisibles sans la colonne `amount` (privilèges par colonne), totaux par RPC** | **Retenue.** Les lignes donnent les noms et déclenchent le temps réel. Le Realtime de Supabase n'envoie que les colonnes que le rôle peut lire. Le total, le nombre de participants et le montant de l'appelant viennent d'une fonction `SECURITY DEFINER` qui applique les règles de lecture. |

Vérifié dans le code de Supabase Realtime (`realtime.apply_rls`, dépôt `supabase/realtime`) : les colonnes envoyées sont filtrées par `has_column_privilege` pour le rôle de l'abonné. Un contrôle sur dev reste prévu au premier test de l'app (un événement reçu par un ami ne contient pas `amount`).

C'est le premier usage de privilèges par colonne dans le repo. Conséquence côté client : jamais de `select=*` sur `wish_contributions` (refusé), ni de `return=representation` sur l'insertion ; on liste les colonnes.

## Conception

### Données (Supabase)

**Type et colonnes de `wishs`**

- `CREATE TYPE public.wish_funding_mode AS ENUM ('booking', 'group_gift')`.
- `wishs.funding_mode public.wish_funding_mode NOT NULL DEFAULT 'booking'`. Le défaut couvre les wishs existants et les versions de l'app en stores, qui n'envoient pas la colonne.
- `wishs.pot_url text NULL`.
- Contraintes (noms figés, mappés par l'app) :
  - `wishs_group_gift_needs_price CHECK (funding_mode = 'booking' OR (price IS NOT NULL AND price >= 0.001 AND price < 'Infinity'))` : un prix fini, non nul à l'échelle des montants (`'NaN'` et `'Infinity'` sont des `double precision` valides et lèveraient le plafond).
  - `wishs_group_gift_single_quantity CHECK (funding_mode = 'booking' OR quantity = 1)`
  - `wishs_pot_url_only_group_gift CHECK (funding_mode = 'group_gift' OR pot_url IS NULL)` : un lien caché ne reste pas en base. L'app vide le champ à l'enregistrement si l'interrupteur est coupé.
  - `wishs_pot_url_max_length CHECK (char_length(pot_url) <= 2048)`, comme `link_url` (le suffixe `_max_length` est déjà mappé sur `inputTooLong`).
- Les policies de `wishs` ne changent pas : owner et co-propriétaires acceptés modifient toutes les colonnes. `log_wishs_activity` enregistre un changement de mode ou de lien comme `wish_updated`, sans rien à faire.

**Table `wish_contributions`**

```sql
CREATE TABLE IF NOT EXISTS public.wish_contributions (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  wish_id bigint NOT NULL REFERENCES public.wishs (id) ON UPDATE CASCADE ON DELETE CASCADE,
  user_id uuid NOT NULL REFERENCES public.profiles (id) ON UPDATE CASCADE ON DELETE CASCADE,
  amount numeric(14, 3) NOT NULL CONSTRAINT wish_contributions_amount_positive CHECK (amount > 0),
  currency text NOT NULL CONSTRAINT wish_contributions_currency_format CHECK (currency ~ '^[A-Z]{3}$'),
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT wish_contributions_user_id_wish_id_key UNIQUE (user_id, wish_id)
);
```

- Une participation par personne et par wish ; la modifier, c'est changer son montant.
- Montant dans la devise du wish, en `numeric` (pas de `double precision` pour des sommes). Trois décimales couvrent toutes les devises proposées ; l'app arrondit au nombre de décimales de la devise (`currencyDecimalDigits`).
- La participation porte la devise affichée par l'app (`currency`), comparée à celle du wish sous verrou (`'group_gift_currency_changed'`). Le verrou de devise ne joue qu'à partir de la première participation validée : sans cette colonne, une première participation envoyée pendant que la personne fêtée change la devise (ou depuis un écran pas encore à jour) changerait de sens, 50 € devenant 50 $.
- Clé primaire opaque (`uuid`), comme `wish_taken_by_user` depuis `20261126100000` : un DELETE en temps réel n'est pas filtré par RLS et ne transporte que la clé.
- **Identité de réplication `FULL`**, comme les réservations : le temps réel applique les filtres de l'app (`wish_id`, `user_id`) à un DELETE sur l'ancienne ligne complète. Le montant ne fuit pas : sur une table avec RLS, `realtime.apply_rls` réduit l'ancienne ligne d'un DELETE à la clé primaire, et les lignes d'un UPDATE aux colonnes lisibles par le rôle.
- Index sur `wish_id` (exigé par `supabase-tests/indexes.sql`) ; `user_id` est couvert par la contrainte unique.
- `updated_at` maintenu par un trigger, comme les autres tables.
- Ajoutée à la publication `supabase_realtime` (bloc idempotent de `20261206173000`).

**Privilèges**

- `REVOKE ALL ... FROM PUBLIC, anon, authenticated`, puis pour `authenticated` : `SELECT (id, wish_id, user_id, created_at, updated_at)`, `INSERT (wish_id, user_id, amount, currency)`, `UPDATE (amount)`, `DELETE`.
- Personne ne lit `amount` ni `currency` par la table, pas même celui qui participe : il lit son montant par `get_group_gift_progress`.

**Policies** (une seule permissive par commande, et le garde-fou de `20261011000000` étendu à la table)

- SELECT : `user_id = auth.uid() OR public.can_read_wish_bookings(wish_id)`. Même règle que les réservations : les amis d'une liste publique, la personne fêtée et les co-propriétaires si `can_owner_see_taken_wish`, personne sur une liste privée sauf soi.
- INSERT : `auth.uid() = user_id AND public.can_contribute_to_wish(wish_id)`.
- UPDATE : `USING (auth.uid() = user_id)`, `WITH CHECK (auth.uid() = user_id AND public.can_contribute_to_wish(wish_id))`.
- DELETE : `USING (auth.uid() = user_id)`. Retirer sa participation reste possible dans une liste archivée, comme une réservation, sauf une fois le cadeau reçu (garde ci-dessous). La modifier, même à la baisse, demande `can_contribute_to_wish` : sur une liste fermée, archivée ou devenue privée, il ne reste que le retrait.

**Fonctions et triggers**

- `can_contribute_to_wish(p_wish_id bigint) RETURNS boolean`, `SECURITY INVOKER`, sur le modèle de `can_book_wish` : pas le propriétaire, pas lié à la liste (`is_linked_to_wishlist`), liste publique, ni fermée ni archivée, et `funding_mode = 'group_gift'`.
- `check_wish_not_overbooked` relit le mode sous son verrou et refuse une réservation sur un cadeau commun (`'wish_is_group_gift'`) : la policy lit le mode dans l'instantané de la requête, un passage en cadeau commun simultané laisserait sinon une réservation. `check_group_gift_contribution` fait de même dans l'autre sens (`'group_gift_disabled'`).
- `can_book_wish` redéfinie avec `AND w.funding_mode = 'booking'` en plus. **C'est le garde-fou des anciennes versions** : elles proposent « Je veux l'offrir » sur un cadeau commun, et l'insertion est refusée par RLS (erreur générique dans ces versions).
- `check_group_gift_contribution()`, trigger `AFTER INSERT OR UPDATE OF amount, wish_id`, `SECURITY DEFINER`, sur le modèle de `check_wish_not_overbooked` :
  - retour immédiat si le montant baisse sur le même wish ;
  - verrouille le wish `FOR NO KEY UPDATE` (même raisonnement anti-interblocage que `20261018110000`) ;
  - refuse si le propriétaire a reçu le wish (`user_completed_wishs`) : `'group_gift_received'` ;
  - refuse si la devise de la participation n'est pas celle du wish : `'group_gift_currency_changed'` ;
  - refuse si la somme des participations dépasse `round(price::numeric, 3)` : `'group_gift_over_target'`.
- `lock_wish_on_completion()`, trigger `BEFORE INSERT OR UPDATE OF quantity, wish_id ON user_completed_wishs` : marquer un wish reçu prend le même verrou, y compris par l'écriture directe des versions en stores (listes sans co-propriétaires), que `complete_wish` prenait déjà. Sans lui, une participation simultanée passerait puis resterait figée.
- `guard_received_group_gift()`, trigger `BEFORE UPDATE OR DELETE` : une fois le wish reçu par son propriétaire, les participations sont figées (`'group_gift_received'`), comme `guard_received_booking`. Les suppressions en cascade (wish, liste, compte) passent outre, comme pour les réservations.
- `check_wish_funding_change()`, trigger `AFTER UPDATE OF funding_mode, currency ON wishs`, `SECURITY DEFINER` (le propriétaire ne lit pas forcément les réservations ni les participations) :
  - vers `group_gift` alors que le wish a des réservations : `'wish_has_bookings'` ;
  - vers `booking` alors que le wish a des participations : `'group_gift_has_contributions'` ;
  - changement de devise d'un cadeau commun qui a des participations : `'group_gift_currency_locked'`.
  - Comme `wish_quantity_below_booked`, l'erreur ne donne ni nombre ni nom. Accepté : elle dit à la personne fêtée qu'il existe au moins une participation, pas qui ni combien. L'app peut l'éviter en désactivant l'interrupteur et la devise quand elle voit des participations ; sinon, elle affiche le message d'erreur.
- **Le prix reste libre** (décision 7). S'il descend sous le total déjà promis, la progression s'affiche plafonnée à 100 % (« Objectif atteint ») et les nouvelles participations sont refusées. Rien n'est supprimé.
- `get_group_gift_progress(p_wish_ids bigint[]) RETURNS TABLE (wish_id bigint, contributed numeric, contributors integer, my_amount numeric)`, `SECURITY DEFINER`, `STABLE`, `EXECUTE` pour `authenticated` seulement :
  - une ligne par wish en `group_gift` que l'appelant peut lire (`can_read_wish`) ;
  - `contributed` et `contributors` à `NULL` si `can_read_wish_bookings` est faux pour l'appelant (personne fêtée qui cache les réservations, invité en attente, liste privée) ;
  - `my_amount` : le montant de l'appelant, `NULL` s'il ne participe pas.
- `has_booked_wish_in` redéfinie pour compter aussi une participation. Elle ouvre aujourd'hui la liste à celui qui a réservé (policy de `wishlists`, `can_read_wish`, branches de `can_read_profile`) : celui qui participe doit garder l'accès au wish si la liste devient privée, pour le voir dans son onglet. Le nom reste, son commentaire est mis à jour.
- `can_read_wish` redéfinie avec une branche « participation au wish », jumelle de celle des réservations (elle vérifie wish par wish, pas par liste).
- `can_read_profile` redéfinie avec une branche « participation lisible », jumelle de la branche des réservations : le profil d'un participant est lisible par qui peut lire ses participations (`can_read_wish_bookings`), et seulement ainsi.
- `can_read_completed_wish` : celui qui participe lit la réception du wish, comme celui qui a réservé (pour l'état « reçu » de son onglet).

**Wish supprimé**

- `booked_wish_removals.kind text NOT NULL DEFAULT 'booking'`, contrainte `CHECK (kind IN ('booking', 'contribution'))`.
- `record_booked_wish_removals` redéfinie : elle écrit aussi une ligne par participation, `kind = 'contribution'`, `quantity = 1`, avec les mêmes exclusions (événement passé, fenêtre d'après-fête, wish reçu).
- `record_booked_wish_removal_on_wish_delete` (trigger de `wishs`) redéfinie : son raccourci « personne n'a réservé » tient compte des participations. Celui de `wishlists` n'a pas de raccourci.
- `notify_booked_wish_removed` ignore `kind = 'contribution'` en V1 : le texte de la push parle de réservation. Les participants voient la carte d'accueil, avec un texte adapté dans l'app.
- Une ancienne version de l'app ignore la colonne et affiche le texte de réservation : accepté, la version minimale est relevée à la release.

**Erreurs**

Toutes `RAISE EXCEPTION '<clé>' USING ERRCODE = 'check_violation'`, mappées dans `postgrest_user_message_key.dart` :

| Clé | Quand | Message (fr, à affiner) |
|---|---|---|
| `group_gift_over_target` | la participation dépasse l'objectif | « Ce montant dépasse ce qu'il reste à réunir. » |
| `group_gift_received` | le wish a été reçu | « Ce cadeau a déjà été reçu. » |
| `wish_has_bookings` | passage en cadeau commun d'un wish réservé | « Ce wish est déjà réservé : il ne peut pas devenir un cadeau commun. » |
| `group_gift_has_contributions` | retour au mode réservation | « Des amis participent déjà : ce wish reste un cadeau commun. » |
| `group_gift_currency_locked` | changement de devise | « Des amis participent déjà : la devise ne peut plus changer. » |
| `wish_is_group_gift` | réservation arrivée pendant le passage en cadeau commun (course) | « Ce wish est devenu un cadeau commun. » |
| `group_gift_currency_changed` | participation envoyée dans l'ancienne devise du wish (course, écran pas à jour) | « La devise de ce wish vient de changer. Vérifie le montant et réessaie. » |
| `group_gift_disabled` | participation arrivée pendant le retour au mode réservation (course) | « Ce wish n'est plus un cadeau commun. » |
| `wishs_group_gift_needs_price`, `wishs_group_gift_single_quantity` | contraintes | Normalement impossibles depuis l'app (formulaire) ; message générique. |

### App (Flutter)

**Modèles et données**

- `Wish` : `fundingMode` (enum `WishFundingMode { booking, groupGift }`), `potUrl`, `contributions` (`IList<WishContribution>`, lecture seule, comme `takenByUser`) et `groupGiftProgress` (`GroupGiftProgress?` : `contributed`, `contributors`, `myAmount`, hors JSON). À reporter dans le `copyWith` manuel et `WishCreateRequest`.
- Getters : `isGroupGift`, `groupGiftRatio` (borné à 1), `groupGiftRemaining`, `isGroupGiftComplete`. Les getters de réservation (`availableQuantity`, `isFullyBooked`…) traitent un cadeau commun comme non réservable.
- `supabase_wish_repository` : embarquer `contributions:wish_contributions(id, user_id, created_at, profiles(pseudo, avatar_url))` dans les trois sélections de wish, puis appeler `get_group_gift_progress` pour les wishs en cadeau commun et fusionner. Noms affichés : `friendName ?? pseudo`, comme ailleurs.
- `supabase_wish_stream_repository` : recharger aussi sur `wish_contributions` dans `watchWishsFromWishlist`, `watchWishById` et `watchBookedWishesByUser`. Pour `watchBookedWishesByUser`, sans filtre : les participations de l'utilisateur, et celles des autres amis sur les wishs communs où il participe (la carte montre la progression) ; celles des autres wishs sont ignorées, et un DELETE, qui ne porte que la clé, recharge.
- Écriture : `WishContributionRepository` (`insert` / `update` / `delete`, colonnes listées, sans `return=representation`) et `WishContributionService`, sur le modèle de `wish_taken_by_user`.
- Erreurs : nouvelles valeurs d'`AppUserMessageKey` et branches dans `userMessageKeyForPostgrestException`.

**Formulaire du wish** (`wish_form_fields.dart`, `wish_form_screen.dart`)

- Bloc « Cadeau commun » juste sous la ligne prix / quantité : un `AppSwitch`, actif seulement si le prix est renseigné et positif.
- Activé : la quantité passe à 1 et son champ est désactivé ; le champ « Cagnotte (optionnel) » apparaît (`AnimatedSize` ou équivalent, environ 250 ms, sans animation si `MediaQuery.disableAnimations`). Le contrôleur du lien vit dans l'état du formulaire : masquer puis réafficher garde la saisie.
- À l'enregistrement : interrupteur coupé, `potUrl = null`. Lien validé comme `validateWishLink`.
- Si l'app voit des participations sur le wish (réservations visibles), l'interrupteur et la devise sont désactivés, avec une ligne d'explication. Sinon, les erreurs serveur ci-dessus s'affichent.
- Interrupteur désactivé si le wish a des réservations visibles, même raison.

**Carte du wish** (`wish_card.dart`)

- Même hauteur que la carte classique, vérifiée par un test.
- Icône cadeau commun après le titre.
- Progression visible : la ligne du prix devient « 68 % de 1 250,00 € » ; un trait de 3 à 4 px en bas de la carte, rogné par l'arrondi de la carte, vert à 100 %.
- Progression cachée (`groupGiftProgress.contributed == null`) : icône et prix, comme un wish classique.
- Onglets de la liste (`wishlist_screen_display_provider.dart`) : un cadeau commun complet compte comme « réservé », sinon « en attente ». S'il est caché, il reste « en attente », comme une réservation cachée.

**Écran du wish** (`consult_wish_info_container.dart`)

- Sous le prix : icône et libellé « Cadeau commun », montant réuni, objectif, barre, pourcentage, reste ; avatars et noms des participants (trois noms, puis « et N autres »).
- Bouton « Ouvrir la cagnotte » si `potUrl`, ouvert dans le navigateur comme `linkUrl`.
- Actions pour un ami qui peut participer : « Participer » ; s'il participe déjà, « Modifier ma participation » et « Retirer ma participation » (confirmation). Rien une fois le cadeau reçu ou si l'ami ne peut pas participer (même conditions que `canBook`).
- « Je veux l'offrir » n'apparaît jamais sur un cadeau commun.

**Panneau « Participer »** (nouveau, sur le modèle de `quantity_selection_dialog.dart`)

- Champ montant dans la devise du wish (arrondi à ses décimales), avec « ≈ » dans la devise de la personne si elle diffère.
- Montants rapides : 10 %, 20 % et 50 % de l'objectif, arrondis à un montant rond (1, 2 ou 5 × 10ⁿ), seulement s'ils tiennent dans le reste ; plus « Le reste · N ».
- Rappel : « Wishy n'encaisse rien : tu règles l'organisateur ou la cagnotte toi-même. »
- Confirmation désactivée si le montant est nul ou dépasse le reste connu. Après succès : retour, snackbar, et `maybeAskPushPermissionWith` comme après une réservation.

**Onglet « Mes réservations »** (`booked_wishes`)

- Les participations s'ajoutent aux réservations, groupées par propriétaire comme aujourd'hui. Sous-titre « Ta participation : 40,00 € ». La participation passe avec les cadeaux offerts (`isGiven`) quand le propriétaire a reçu le wish.
- `BookedWishWithDetails` gagne `contributionAmount` (nul pour une réservation). `BookedWishesStats` additionne ce montant (converti) au lieu du prix.
- Cartes d'accueil « wish supprimé » : texte « auquel tu participais » pour `kind = 'contribution'`.

**Textes** : fr, en et hy (`app_fr.arb`, `app_en.arb`, `app_hy.arb`), tutoiement en français.

## Tests

- **SQL** (`supabase-tests/group_gift.sql`, sur le modèle de `receipt_requests.sql`) :
  - qui peut participer : ami d'une liste publique oui ; propriétaire, co-propriétaire, invité, liste privée, fermée, archivée, wish classique non ;
  - plafond : au-delà de l'objectif refusé ; baisse toujours permise. La concurrence repose sur le même verrou que la surréservation : une session `psql` ne peut pas la tester ;
  - wish reçu : participation, modification et retrait refusés ; suppression du wish en cascade acceptée ;
  - réservation d'un cadeau commun refusée ; passage de mode et changement de devise refusés selon les cas ;
  - lecture : `amount` refusé à tous par la table ; `get_group_gift_progress` renvoie le total aux amis, `NULL` à la personne fêtée qui cache les réservations, le total quand elle les voit, `my_amount` au seul participant ;
  - profil d'un participant lisible selon la même règle ; liste devenue privée encore lisible pour le participant ;
  - wish supprimé : ligne `kind = 'contribution'` écrite, aucune notification créée ;
  - contraintes de `wishs` (prix, quantité, lien) ;
  - garde-fou des policies étendu à `wish_contributions`.
- **App** : modèle (`wish_test.dart` : ratio, reste, bornes), dépôt (`MockClient` : colonnes listées, mapping des erreurs), formulaire (interrupteur inactif sans prix, quantité forcée, lien gardé après masquage, `potUrl` vidé), carte (même hauteur qu'une carte classique, cas caché), écran du wish (boutons selon le cas), panneau (montants rapides, « Le reste », reste dépassé), onglet et statistiques. Goldens rendus par la CI.

## Compatibilité avec les versions en stores

- La migration peut partir en prod avant la release (`supabase-prod.yml`) : colonnes avec défaut, nouvelle table, `can_book_wish` inchangée pour les wishs existants.
- Les anciennes versions affichent un cadeau commun comme un wish classique ; la réservation est refusée par le serveur. Relever `min_version` (`app_versions`, à la main) au moment de la release, comme le prévoit la décision 9.

## Découpage proposé

1. **`feat/group-gift-db`** : cette spec, le plan, les migrations et `supabase-tests/group_gift.sql`.
   - `20261213120000_group_gift_mode.sql` : type, colonnes et contraintes de `wishs`, `can_book_wish`, `check_wish_not_overbooked`.
   - `20261213120001_wish_contributions.sql` : table, privilèges, policies, `can_contribute_to_wish`, triggers (dont `check_wish_funding_change`), `get_group_gift_progress`, `has_booked_wish_in`, `can_read_wish`, `can_read_profile`, `can_read_completed_wish`, publication temps réel.
   - `20261213120002_group_gift_removals.sql` : `booked_wish_removals.kind`, `record_booked_wish_removals`, `record_booked_wish_removal_on_wish_delete`, `notify_booked_wish_removed`.
2. **`feat/group-gift-app`**, empilée sur la première : modèles, dépôts, formulaire, carte, écran du wish, panneau, onglet, textes et tests.

## Laissé au builder

- L'icône exacte (Material `groups_rounded` ou dessin maison) et la couleur du trait de progression.
- Le seuil d'arrondi des montants rapides pour les devises sans décimales.
- Le libellé exact des messages, à relire en fr, en et hy.
