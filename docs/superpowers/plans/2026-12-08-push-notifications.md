# Push notifications : plan d'implémentation

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** envoyer douze types de notifications push (amis, réservations, listes partagées, demandes de réception, rappels) depuis Supabase vers l'app Flutter par FCM, avec un parcours d'autorisation qui ne demande jamais au premier lancement.

**Architecture:** des triggers et un job quotidien écrivent une ligne par destinataire dans la boîte d'envoi `notifications`. Un trigger d'instruction et un cron à la minute appellent l'Edge Function `send-push` (pg_net, secret dans Vault), qui réserve les lignes dues, rend les textes dans la langue de chaque appareil et envoie via FCM v1. L'app enregistre son token FCM par RPC, crée ses canaux Android, affiche au premier plan et ouvre `data.route` au tap.

**Tech Stack:** Postgres / Supabase (migrations idempotentes, RLS, `pg_cron`, `pg_net`, Vault), Deno (Edge Function, `deno test`), Flutter (`firebase_core`, `firebase_messaging`, `flutter_local_notifications`, Riverpod, go_router, `shared_preferences`, `mocktail`).

**Spec:** `docs/superpowers/specs/2026-12-06-push-notifications-design.md` (validé le 2026-12-08). Code de référence du spike : worktree `../wishlist-push-spike`, branche `spike/push-notifications` (`supabase/functions/send-push/fcm.ts`, `fcm_test.ts`, fichiers Firebase, icône Android).

## Global Constraints

- iOS 15 minimum : `IPHONEOS_DEPLOYMENT_TARGET = 15.0` (les 6 entrées de `ios/Runner.xcodeproj/project.pbxproj`) et `platform :ios, '15.0'` dans `ios/Podfile`.
- Projet Firebase `stellar-vista-431308-t4` ; CLI Firebase avec `--account raphtang.wishlist@gmail.com`. Bundle id unique `com.raphtang.wishy`.
- Migrations idempotentes selon `docs/supabase-migrations.md`, jamais modifier une migration mergée, horodatage après la dernière migration de `origin/main` (au 2026-12-08 : `20261206173000`). Fonctions : `SECURITY DEFINER` seulement si nécessaire, `SET search_path = ''`, noms qualifiés `public.`, `REVOKE ALL ... FROM PUBLIC, anon, authenticated` puis les seuls `GRANT` listés.
- Tables `device_tokens` et `notifications` : RLS activée, aucune policy, aucun grant client. Le service role y accède.
- Edge Functions déployées par la CI (`supabase.yml`), jamais à la main. `send-push` : `verify_jwt = false`, en-tête `x-cron-secret` comparé au secret `PUSH_SECRET`, comme `refresh-exchange-rates`.
- Secrets (posés à la main par Tanguy, jamais dans git) : Edge Functions `FIREBASE_SERVICE_ACCOUNT` (JSON dans `~/Devs/Wishy_Important/`) (et, optionnel, `FIREBASE_PROJECT_ID`, le projet attendu : par défaut celui de `google-services.json`) et `PUSH_SECRET` ; Vault `push_secret` (même valeur) ; `project_url` existe déjà dans Vault. Sur dev et prod.
- Textes des notifs en fr, en, hy, repli en anglais. Toute chaîne de l'app va dans `app_fr.arb`, `app_en.arb` **et** `app_hy.arb`, puis `flutter gen-l10n`.
- Les six canaux Android, ids figés (partagés entre `send-push` et l'app) : `friends`, `friend_birthdays`, `bookings`, `shared_lists`, `receipt_requests`, `reminders`.
- Commentaires SQL, TS et Dart en anglais, docs en français. Commits conventionnels, terminés par la ligne `Co-Authored-By` de la session.
- Goldens rendus par la CI uniquement, jamais committer ceux du Mac. `build_runner` + `.g.dart` commités avant tout push qui touche Riverpod/freezed.
- Ne pas lancer de requête `supabase db query --linked` pendant un déploiement CI. Merger les PR Supabase une par une.
- Dans le worktree : `git -c transcrypt.crypt-dir=/Users/tanguymossion/Devs/wishlist/.git/crypt ...` si un commit ou un checkout échoue sur transcrypt.
- Une PR par lot ci-dessous, Raphael-Mssn en reviewer, relancé après chaque correction poussée. PR 1 → T1-T3, PR 1 bis → T4-T6, PR 2 → T7-T8, PR 3 → T9-T11, PR 4 → T12-T13, PR 5 → T14. Chaque PR part de `origin/main` une fois la précédente mergée (ou est empilée sur elle).

## Review Focus

1. **Changement de compte sur le même téléphone** : B se connecte après la déconnexion de A ; A ne doit plus rien recevoir sur ce téléphone. Testé en T1 (le token passe à B) et T10 (désinscription avant `signOut`).
2. **Ancien membre d'une liste partagée** : retiré pendant les 10 minutes d'attente d'un `collab_wishes_added`, il ne reçoit pas les noms de wishs. Testé en T7 (ligne passée en `skipped` à la réservation).
3. **Révéler une réservation** : aucune réservation (`wish_taken_by_user`) ne crée de notification pour le propriétaire ou un membre. Testé en T2.
4. **Double envoi** : le trigger et le cron réservent la même ligne ; une relance renvoie au téléphone qui avait déjà reçu. Testés en T7 (`SKIP LOCKED`, `claimed_at`) et T8 (`delivered_tokens`).
5. **Job quotidien lancé deux fois, ou hors 9 h** : aucune notif en double, rien en dehors de 9 h de Paris (heure d'été comprise). Testé en T3 et T6.

---

## PR 1 : base, amis et réservations

### Task 1: `device_tokens` et ses RPC

**Files:**
- Create: `supabase/migrations/20261208100000_device_tokens.sql`
- Test: `supabase-tests/device_tokens.sql`

**Interfaces:**
- Produces: table `public.device_tokens (token text PK, user_id uuid NOT NULL → profiles(id) ON DELETE CASCADE, platform text CHECK IN ('ios','android'), locale text CHECK IN ('fr','en','hy'), created_at, updated_at)` ; RPC `public.register_device_token(p_token text, p_platform text, p_locale text) RETURNS void` et `public.unregister_device_token(p_token text) RETURNS void`, `SECURITY DEFINER`, `GRANT EXECUTE ... TO authenticated`.

- [ ] **Step 1: Écrire les tests SQL** (modèle d'en-tête et helpers `expect_error`, `expect_denied`, `expect_value`, `act_as`, `act_as_anon` : copier ceux de `supabase-tests/receipt_requests.sql`) :
  - `register: inserts the token for auth.uid()` : A enregistre `tok1`, `SELECT user_id, platform, locale` → A, `ios`, `fr`.
  - `register: same token, same user updates locale and updated_at`.
  - `register: token of A moves to B` : B enregistre `tok1` → une seule ligne, `user_id = B`.
  - `unregister: deletes own token` ; `unregister: ignores the token of another user` (B désinscrit `tok2` de A → la ligne reste).
  - `register: rejects an unknown platform / locale` (erreur de contrainte).
  - `anon cannot execute register` (`expect_denied`) ; `authenticated cannot SELECT device_tokens` (`expect_denied`).
  - `account deletion removes the tokens` (suppression du profil → 0 ligne).
- [ ] **Step 2:** `scripts/check_supabase_migrations.sh origin/main` → échec (fonctions absentes).
- [ ] **Step 3: Écrire la migration.** Upsert `ON CONFLICT (token) DO UPDATE SET user_id, platform, locale, updated_at = now()`. `auth.uid()` NULL → erreur `not_authenticated`. Index sur `user_id` (exigé par `supabase-tests/indexes.sql`).
- [ ] **Step 4:** relancer le script → PASS.
- [ ] **Step 5: Commit** `feat(db): device tokens for push notifications`.

### Task 2: boîte d'envoi `notifications`, triggers amis et réservations, purge

**Files:**
- Create: `supabase/migrations/20261208100001_notifications.sql`
- Test: `supabase-tests/notifications_friends_bookings.sql`

**Interfaces:**
- Consumes: `device_tokens` (T1), `public.paris_today()`, `wishlist_activities`, `booked_wish_removals`, `friendships`, `wish_taken_by_user`.
- Produces:
  - `CREATE TYPE public.notification_type AS ENUM ('friend_request','friend_accepted','friend_birthday','booked_wish_updated','booked_wish_removed','collab_invited','collab_invitation_accepted','collab_wishes_added','receipt_requested','receipt_confirmed','own_birthday_reminder','christmas_reminder')` (les douze dès maintenant).
  - `CREATE TYPE public.notification_status AS ENUM ('pending','sending','sent','failed','skipped')`.
  - Table `public.notifications` : `id uuid PK DEFAULT gen_random_uuid()`, `recipient_id uuid NOT NULL → profiles ON DELETE CASCADE`, `type notification_type NOT NULL`, `activity_id uuid NULL → wishlist_activities(id) ON DELETE SET NULL`, `data jsonb NOT NULL`, `dedupe_key text NOT NULL`, `status notification_status NOT NULL DEFAULT 'pending'`, `send_after timestamptz NOT NULL DEFAULT now()`, `claimed_at timestamptz`, `delivered_tokens text[] NOT NULL DEFAULT '{}'`, `attempts smallint NOT NULL DEFAULT 0`, `last_error text`, `created_at timestamptz NOT NULL DEFAULT now()`, `sent_at timestamptz`, `UNIQUE (recipient_id, type, dedupe_key)`. Index sur `(status, send_after)` et sur les FK.
  - Fonction interne `public.enqueue_notification(p_recipient uuid, p_type notification_type, p_dedupe_key text, p_data jsonb, p_activity_id uuid DEFAULT NULL) RETURNS void` : `INSERT ... ON CONFLICT DO NOTHING`, ne fait rien si `p_recipient` est NULL. Aucun `GRANT`.
  - `public.purge_old_notifications() RETURNS integer` : supprime toute ligne de plus de 90 jours, quel que soit son statut ; cron `purge-old-notifications`, `'37 3 * * *'`, même modèle que `purge_dismissed_booked_wish_removals`.
  - Contenu de `data` (contrat avec T7) :
    - `friend_request`, `friend_accepted` : `{actor_id, actor_pseudo}`.
    - `booked_wish_updated` : `{actor_pseudo, wish_id, wishlist_id, wish_name}`.
    - `booked_wish_removed` : `{owner_pseudo, wish_name, wishlist_name}`.

- [ ] **Step 1: Écrire les tests SQL :**
  - `friend_request on pending insert` : A demande B → une ligne pour B, `type = friend_request`, `data->>'actor_pseudo'` = pseudo de A, `dedupe_key = A || ':' || paris_today()`.
  - `friend_request not repeated the same day` : supprimer puis recréer la demande → toujours une ligne.
  - `friend_accepted on pending → accepted` : une ligne pour A, `dedupe_key` = id de la friendship ; `rejected` ne crée rien.
  - `booked_wish_updated for bookers except actor` : C et D réservent le wish de B ; B change `price` → une ligne pour C et pour D, `activity_id` renseigné ; C modifie (cas collab, C membre) → pas de ligne pour C.
  - `booked_wish_updated ignores non-content fields` : B change seulement `is_favourite` → 0 ligne. Liste blanche : `name`, `description`, `price`, `currency`, `link_url`, `icon_url`, `quantity`.
  - `booked_wish_removed from booked_wish_removals insert` : une ligne pour `booker_id`, `dedupe_key` = id de la ligne.
  - `a booking never notifies the owner nor members` : C réserve un wish de B sur une liste partagée avec E → 0 ligne pour B et pour E (Review Focus 3).
  - `no client access` : `authenticated` ne peut ni lire ni écrire `notifications` (`expect_denied`).
  - `purge keeps recent and pending rows` : ligne `sent` de 91 jours supprimée, `sent` de 10 jours et `pending` de 91 jours gardées.
- [ ] **Step 2:** script → FAIL.
- [ ] **Step 3: Écrire la migration.** Triggers `AFTER INSERT` / `AFTER UPDATE OF status` sur `friendships`, `AFTER INSERT` sur `wishlist_activities` (seulement `action = 'wish_updated'` et `metadata->'fields'` qui croise la liste blanche), `AFTER INSERT` sur `booked_wish_removals`. Pseudos lus dans `public.profiles` au moment de l'événement.
- [ ] **Step 4:** script → PASS.
- [ ] **Step 5: Commit** `feat(db): notifications outbox for friends and bookings`.

### Task 3: job quotidien et `friend_birthday`

**Files:**
- Create: `supabase/migrations/20261208100002_daily_notifications.sql`
- Test: `supabase-tests/notifications_daily.sql`

**Interfaces:**
- Consumes: `enqueue_notification` (T2), `profile_birthdays (profile_id, month, day)`, `friendships`, `wishlists (id_owner, visibility, is_closed, deleted_at)`.
- Produces: `public.enqueue_daily_notifications(p_now timestamptz DEFAULT now()) RETURNS integer` (nombre de lignes insérées ; 0 si l'heure de Paris de `p_now` n'est pas 9). Aucun `GRANT`. Cron `daily-notifications`, `'0 * * * *'`, `SELECT public.enqueue_daily_notifications()`. T6 la redéfinit avec `CREATE OR REPLACE`.
  - `friend_birthday` : `data = {friend_id, friend_pseudo, birthday}` (date ISO de l'anniversaire), `dedupe_key = friend_id || ':' || année de l'anniversaire`.

- [ ] **Step 1: Écrire les tests SQL** (dates passées en paramètre, jamais `now()`) :
  - `nothing outside 9 h Paris` : `p_now = '2026-12-01 07:00+00'` (8 h à Paris) → 0.
  - `9 h Paris in winter and in summer` : `'2026-12-01 08:00+00'` et `'2026-07-01 07:00+00'` → le job agit.
  - `friend_birthday 7 days ahead for accepted friends` : B né le 8 décembre, ami accepté de A, ami `pending` de C ; `p_now` = 1er décembre 9 h Paris → une ligne pour A, aucune pour C ni pour B.
  - `requires an active list readable by friends` : B sans liste `public` non archivée, non fermée, avec au moins un wish → 0 ligne.
  - `second run is a no-op` : deux appels → toujours une ligne (Review Focus 5).
- [ ] **Step 2:** script → FAIL.
- [ ] **Step 3: Écrire la migration.** Prochaine occurrence de l'anniversaire calculée depuis la date de Paris de `p_now` ; le 29 février suit la règle de `upcomingIn` de l'app (lire `lib/**/upcoming*` et l'appliquer à l'identique).
- [ ] **Step 4:** script → PASS.
- [ ] **Step 5: Commit** `feat(db): daily job for friend birthday notifications`.

## PR 1 bis : collab, demandes de réception, rappels

### Task 4: notifications collab et regroupement des ajouts

**Files:**
- Create: `supabase/migrations/20261208110000_collab_notifications.sql`
- Test: `supabase-tests/notifications_collab.sql`

**Interfaces:**
- Consumes: `enqueue_notification` (T2), `public.wishlist_member_ids(bigint)`, `wishlist_activities` (`collaborator_invited`, `invitation_accepted`, `wish_created`, avec `actor_id`, `target_user_id`).
- Produces (contrat `data` avec T7) :
  - `collab_invited` : `{actor_pseudo, wishlist_id, wishlist_name}`, clé `wishlist_id || ':' || paris_today()`.
  - `collab_invitation_accepted` : `{actor_id, actor_pseudo, wishlist_id, wishlist_name}`, pour `wishlists.id_owner`, clé = id de l'activité.
  - `collab_wishes_added` : `{actor_id, actor_pseudo, wishlist_id, wishlist_name, count, wish_name}`, clé `actor_id || ':' || wishlist_id || ':' || <id de la première activité>`, `send_after = now() + 10 min` à la création.

- [ ] **Step 1: Écrire les tests SQL :**
  - `collab_invited for the invitee` ; `re-invite the same day does not notify again`.
  - `collab_invitation_accepted for the owner`.
  - `wish_created on a list without accepted member notifies nobody`.
  - `first wish_created opens a group` : B (propriétaire) et C (membre) ; D (membre) ajoute → lignes pour B et C, `count = 1`, `send_after` ≈ now() + 10 min, aucune pour D.
  - `next wish_created by the same actor grows the group` : `count = 2`, `wish_name` = le dernier, `send_after = least(now() + 10 min, created_at + 30 min)`.
  - `group capped at 30 minutes` : forcer `created_at` à now() − 25 min avant l'ajout → `send_after = created_at + 30 min`.
  - `another actor opens another group` ; `a group already claimed is not grown` (status `sending` → nouvel ajout = nouvelle ligne).
- [ ] **Step 2:** script → FAIL.
- [ ] **Step 3: Écrire la migration.** Trigger `AFTER INSERT` sur `wishlist_activities`. Pour le regroupement : `pg_advisory_xact_lock(hashtextextended(actor_id::text || ':' || wishlist_id, 0))`, puis recherche de la ligne `pending` du même destinataire, type, `data->>'actor_id'` et `data->>'wishlist_id'` (`FOR UPDATE`), mise à jour ou création. Le verrou empêche deux ajouts simultanés d'ouvrir deux groupes.
- [ ] **Step 4:** script → PASS.
- [ ] **Step 5: Commit** `feat(db): collaborative list notifications, grouped wish additions`.

### Task 5: notifications des demandes de réception

**Files:**
- Create: `supabase/migrations/20261208110001_receipt_notifications.sql`
- Test: `supabase-tests/notifications_receipts.sql`

**Interfaces:**
- Consumes: `enqueue_notification` (T2), `receipt_requests (id, booker_id, wish_id, owner_id, booker_pseudo, owner_pseudo, requested_at, answer, answered_at)`, RPC `request_receipt_confirmation`, `answer_receipt_request`.
- Produces : `receipt_requested` `{booker_pseudo, wish_id, wishlist_id, wish_name}` pour `owner_id`, clé `id || ':' || requested_at` ; `receipt_confirmed` `{owner_pseudo, wish_id, wishlist_id, wish_name}` pour `booker_id`, clé `id || ':' || answered_at`.

- [ ] **Step 1: Écrire les tests SQL** (passer par les RPC, comme `supabase-tests/receipt_requests.sql`) :
  - `request notifies the owner` ; `asking again while waiting does not notify again` (la RPC renvoie la ligne inchangée).
  - `asking again after not_received and 3 days notifies again` (forcer `answered_at` à −4 jours).
  - `answer received notifies the booker` ; `answer not_received notifies nobody`.
  - `owner ticking the wish by hand answers received and notifies the booker` (liste avec `can_owner_see_taken_wish = true`).
- [ ] **Step 2:** script → FAIL.
- [ ] **Step 3: Écrire la migration.** Triggers `AFTER INSERT` et `AFTER UPDATE OF requested_at, answer` sur `receipt_requests`.
- [ ] **Step 4:** script → PASS.
- [ ] **Step 5: Commit** `feat(db): receipt request notifications`.

### Task 6: rappels anniversaire et Noël

**Files:**
- Create: `supabase/migrations/20261208110002_reminder_notifications.sql`
- Test: `supabase-tests/notifications_daily.sql` (compléter)

**Interfaces:**
- Consumes/redéfinit : `public.enqueue_daily_notifications(p_now timestamptz DEFAULT now())` (T3), à l'identique plus les rappels.
- Produces : `own_birthday_reminder` et `christmas_reminder`, `data = {has_wishlist}`, clé = l'année de l'occasion.

- [ ] **Step 1: Compléter les tests :**
  - `own_birthday_reminder 30 days ahead` : B né le 31 décembre, `p_now` = 1er décembre 9 h Paris → une ligne pour B.
  - `christmas_reminder on November 25 for every profile` ; `nothing on November 24`.
  - `has_wishlist true for an owned or accepted-member list, not archived, with a wish` ; `false otherwise` (liste archivée, liste vide, invitation `pending`). `end_date` et `is_closed` ignorés.
  - `second run on November 25 is a no-op`.
- [ ] **Step 2:** script → FAIL.
- [ ] **Step 3: Écrire la migration** (`CREATE OR REPLACE` de la fonction de T3, le cron ne change pas).
- [ ] **Step 4:** script → PASS.
- [ ] **Step 5: Commit** `feat(db): own birthday and Christmas reminders`.

## PR 2 : envoi

### Task 7: réservation des lignes, appel de `send-push`, cron

**Files:**
- Create: `supabase/migrations/20261208120000_send_push_dispatch.sql`
- Test: `supabase-tests/notifications_dispatch.sql`

**Interfaces:**
- Consumes: `notifications`, `device_tokens`, `wishlist_member_ids`.
- Produces (appelées par `send-push` avec le service role ; `GRANT EXECUTE ... TO service_role` seulement) :
  - `public.claim_notifications(p_limit integer DEFAULT 25) RETURNS TABLE (id uuid, type public.notification_type, data jsonb, tokens jsonb)` : `tokens` = tableau `[{token, platform, locale}]` des appareils du destinataire absents de `delivered_tokens`. Prend les lignes `pending` avec `send_after <= now()`, `failed` avec `attempts < 3`, `sending` avec `claimed_at < now() - interval '5 minutes'`, par `UPDATE ... WHERE id IN (SELECT ... FOR UPDATE SKIP LOCKED LIMIT p_limit) RETURNING`. Avant de les rendre, passe en `skipped` (et ne rend pas) : les lignes sans token, et les `collab_wishes_added` dont le destinataire n'est plus dans `wishlist_member_ids(wishlist_id)` ou dont la liste a `deleted_at` ou n'existe plus.
  - `public.finish_notification(p_id uuid, p_delivered text[], p_error text) RETURNS void` : ajoute `p_delivered` à `delivered_tokens` ; `p_error` NULL → `sent`, `sent_at = now()` ; sinon `failed`, `attempts + 1`, `last_error`.
  - `public.skip_notification(p_id uuid) RETURNS void` : `skipped` (tous les tokens restants refusés comme `UNREGISTERED`).
  - Trigger `AFTER INSERT ON notifications REFERENCING NEW TABLE AS new_rows FOR EACH STATEMENT` : un seul `net.http_post` vers `project_url || '/functions/v1/send-push'`, en-tête `x-cron-secret` = Vault `push_secret`, si au moins une nouvelle ligne a `send_after <= now()`. Rien si un secret manque (comme `refresh-exchange-rates`).
  - Cron `send-push`, `'* * * * *'` : même appel, seulement s'il existe une ligne réservable (même prédicat que `claim_notifications`).

- [ ] **Step 1: Écrire les tests SQL :**
  - `claims due pending rows only` : une ligne due, une avec `send_after` dans 5 min → une seule rendue, passée `sending`, `claimed_at` posé.
  - `does not claim a row already sending` (moins de 5 min) ; `reclaims a sending row after 5 minutes`.
  - `retries failed rows under 3 attempts`, pas à 3.
  - `tokens exclude delivered_tokens`.
  - `row without token is skipped`.
  - `collab_wishes_added skipped when the recipient left the list` et `when the list is archived` (Review Focus 2).
  - `finish sent / failed` : statuts, `attempts`, `delivered_tokens` cumulés.
  - `functions not executable by authenticated` (`expect_denied`).
  - `cron jobs exist` : `cron.job` contient `send-push` (`* * * * *`), `daily-notifications`, `purge-old-notifications`.
- [ ] **Step 2:** script → FAIL.
- [ ] **Step 3: Écrire la migration.**
- [ ] **Step 4:** script → PASS.
- [ ] **Step 5: Commit** `feat(db): claim notifications and call send-push`.

### Task 8: Edge Function `send-push`

**Files:**
- Create: `supabase/functions/send-push/fcm.ts`, `fcm_test.ts` (repris du spike), `messages.ts`, `messages_test.ts`, `index.ts`
- Modify: `supabase/config.toml` (ajouter `[functions.send-push]`, `enabled = true`, `verify_jwt = false`)

**Interfaces:**
- Consumes: `claim_notifications`, `finish_notification`, `skip_notification` (T7) ; `fcm.ts` du spike (`fetchAccessToken`, `sendPush`, `SendResult`).
- Produces, dans `messages.ts` :
  - `type Locale = 'fr' | 'en' | 'hy'`.
  - `renderNotification(type: NotificationType, data: Record<string, unknown>, locale: string): { title: string; body: string }` (repli `en` pour une langue inconnue).
  - `channelFor(type: NotificationType): 'friends' | 'friend_birthdays' | 'bookings' | 'shared_lists' | 'receipt_requests' | 'reminders'` : `friend_request`, `friend_accepted` → `friends` ; `friend_birthday` → `friend_birthdays` ; `booked_wish_updated`, `booked_wish_removed`, `receipt_confirmed` → `bookings` ; `collab_*` → `shared_lists` ; `receipt_requested` → `receipt_requests` ; rappels → `reminders`.
  - `routeFor(type, data): string` : `friend_request` → `/?tab=1` ; `friend_accepted` → `/friend/<actor_id>` ; `friend_birthday` → `/friend/<friend_id>` ; `booked_wish_updated`, `receipt_requested`, `receipt_confirmed` → `/wishlist/<wishlist_id>/wish/<wish_id>` ; `booked_wish_removed` → `/?tab=2` ; `collab_invited`, rappels → `/` ; `collab_invitation_accepted`, `collab_wishes_added` → `/wishlist/<wishlist_id>`.
  - `fcmRequestBody` du spike étendu : `data: {type, route}`, `android.notification.channel_id`, `android.notification.icon = 'ic_notification'`, `apns.payload.aps.sound = 'default'`.

- [ ] **Step 1: Écrire `messages_test.ts`** :
  - `collab_wishes_added count 1` → fr `"Léa a ajouté Lego à Noël"` ; `count 4` → fr `"Léa a ajouté 4 wishs à Noël"`.
  - `own_birthday_reminder` et `christmas_reminder` : texte « crée ta liste » si `has_wishlist = false`, « tes wishlists sont à jour ? » sinon (fr).
  - `unknown locale falls back to en` ; chaque type × `fr`, `en`, `hy` rend un titre et un texte non vides (boucle sur les douze).
  - `channelFor` et `routeFor` : une assertion par type, valeurs ci-dessus.
  - `fcmRequestBody carries channel, icon, route, type` (compléter `fcm_test.ts`).
- [ ] **Step 2:** `deno test --allow-net supabase/functions/send-push/` → FAIL.
- [ ] **Step 3: Implémenter `messages.ts`** (formulation dans le ton de l'app, tutoiement, « wish » ; hy traduit comme `app_hy.arb`), puis `index.ts` : POST seulement, `x-cron-secret` vérifié comme `refresh-exchange-rates/rates.ts` `isAuthorized`, client service role, boucle `claim_notifications(25)` tant qu'elle rend des lignes et pendant au plus 30 s (l'appel pg_net attend 60 s) ; un jeton d'accès Google par appel ; par ligne et par token, `sendPush` avec le texte de la `locale` du token ; token `unregistered` → `DELETE FROM device_tokens` ; puis `finish_notification` (erreurs autres que `unregistered` concaténées) ou `skip_notification` si tous les tokens étaient `unregistered`. Rien n'est jamais journalisé d'un token entier ni d'un texte.
- [ ] **Step 4:** `deno test --allow-net supabase/functions/send-push/` et `deno check supabase/functions/send-push/index.ts` → PASS.
- [ ] **Step 5: Commit** `feat(push): send-push Edge Function`.
- [ ] **Step 6: Secrets (Tanguy, à la main, dev puis prod)** : `FIREBASE_SERVICE_ACCOUNT`, `PUSH_SECRET`, Vault `push_secret`. Vérification sur dev après déploiement : insérer une notif pour soi-même avec le SQL editor, la ligne passe `sent` et la notif arrive.

## PR 3 : app

### Task 9: Firebase, iOS 15, configuration Android

**Files:**
- Modify: `wishlist/pubspec.yaml` (`firebase_core`, `firebase_messaging`, `flutter_local_notifications`), `pubspec.lock`, `ios/Podfile`, `ios/Podfile.lock`, `ios/Runner.xcodeproj/project.pbxproj`, `ios/Runner/Info.plist` (`UIBackgroundModes` `remote-notification`), `ios/Runner/Runner.entitlements` (`aps-environment` = `development` ; le build de distribution le passe à `production` via le profile), `android/app/build.gradle`, `android/settings.gradle`, `android/app/src/main/AndroidManifest.xml`, `android/app/src/main/res/values/colors.xml`, `wishlist/lib/main.dart`
- Create (copiés du spike) : `wishlist/lib/firebase_options.dart`, `wishlist/firebase.json`, `android/app/google-services.json`, `ios/Runner/GoogleService-Info.plist`, `android/app/src/main/res/drawable-*/ic_notification.png`
- Ne pas reprendre : `lib/app/dev/push_spike.dart`.

**Interfaces:**
- Produces: Firebase initialisé dans `startApp()` (`main.dart`) avant `Supabase.initialize`, `Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform)`. Manifest : `meta-data` `com.google.firebase.messaging.default_notification_icon` = `@drawable/ic_notification`, `default_notification_color` = `@color/notification_color` (`#F28C57`).

- [ ] **Step 1:** appliquer les fichiers et diffs du spike (`git -C ../wishlist-push-spike diff origin/main...HEAD -- <fichier>`), passer la cible iOS à 15.0 partout (Runner **et** Share Extension).
- [ ] **Step 2:** `cd wishlist && flutter analyze && flutter test` → PASS ; `flutter build ios --no-codesign --debug` et `flutter build apk --debug` → OK.
- [ ] **Step 3: Commit** `feat(push): Firebase setup and iOS 15`.

### Task 10: enregistrement du token

**Files:**
- Create: `wishlist/lib/shared/push/push_locale.dart`, `wishlist/lib/shared/push/push_token_service.dart`
- Modify: `wishlist/lib/shared/infra/auth_service.dart:43` (`signOut`), `wishlist/lib/main.dart`
- Test: `wishlist/test/shared/push/push_locale_test.dart`, `wishlist/test/shared/push/push_token_service_test.dart`

**Interfaces:**
- Produces:
  - `String resolvePushLocale(List<Locale> systemLocales)` : même règle que `MaterialApp` (`basicLocaleListResolution(systemLocales, AppLocalizations.supportedLocales).languageCode`).
  - `class PushTokenService { PushTokenService(this._messaging, this._client, {required String Function() locale, required String platform}); Future<void> start(); Future<void> registerIfAllowed(); Future<void> unregister(); }` et `pushTokenServiceProvider`. `start()` écoute `onAuthStateChange` (session présente → `registerIfAllowed`), `onTokenRefresh` et `didChangeLocales` (`WidgetsBindingObserver`). `registerIfAllowed` n'appelle `register_device_token` que si `getNotificationSettings().authorizationStatus` vaut `authorized` ou `provisional` et qu'une session existe. `unregister` : RPC `unregister_device_token` puis `deleteToken()`, erreurs avalées (`debugPrint`), délai max 5 s.
  - `AuthService.signOut` appelle `ref.read(pushTokenServiceProvider).unregister()` **avant** `_auth.signOut()`.

- [ ] **Step 1: Tests** (`mocktail` sur `FirebaseMessaging` et `SupabaseClient`, modèle `test/shared/infra/current_user_id_provider_test.dart`) :
  - `resolvePushLocale`: `[fr_FR]` → `fr`, `[hy_AM]` → `hy`, `[de_DE]` → même résultat que `MaterialApp` (premier de `supportedLocales`), `[de_DE, en_US]` → `en`.
  - `registers with platform and locale when authorized and signed in` : RPC appelée avec `p_token`, `p_platform`, `p_locale`.
  - `does not register when not determined or denied` ; `does not register without session`.
  - `re-registers on token refresh`.
  - `unregister calls the RPC before deleteToken` (ordre vérifié) ; `unregister swallows a network error`.
  - `signOut unregisters before signing out` (Review Focus 1).
- [ ] **Step 2:** `flutter test test/shared/push/` → FAIL.
- [ ] **Step 3:** implémenter, démarrer le service dans `startApp()` après `Supabase.initialize`.
- [ ] **Step 4:** `flutter test` → PASS ; `dart run build_runner build -d` si des annotations Riverpod sont utilisées.
- [ ] **Step 5: Commit** `feat(push): register the device token`.

### Task 11: canaux Android, premier plan, tap

**Files:**
- Create: `wishlist/lib/shared/push/push_channels.dart`, `wishlist/lib/shared/push/push_route.dart`, `wishlist/lib/shared/push/push_messaging.dart`
- Modify: `wishlist/lib/main.dart`, `wishlist/lib/l10n/arb/app_{fr,en,hy}.arb`
- Test: `wishlist/test/shared/push/push_channels_test.dart`, `wishlist/test/shared/push/push_route_test.dart`

**Interfaces:**
- Produces:
  - `List<AndroidNotificationChannel> pushChannels(AppLocalizations l10n)` : six canaux, ids des Global Constraints, `Importance.high`, nom et description `pushChannel<Famille>Name` / `pushChannel<Famille>Description`.
  - `String? safePushRoute(Object? raw)` : renvoie la route si c'est une `String` qui commence par `/` et n'est pas `//...`, sinon `null`.
  - `class PushMessaging { static Future<void> start({required void Function(String) navigate}); }` : crée les canaux (langue = `lookupAppLocalizations(Locale(resolvePushLocale(...)))`), iOS `setForegroundNotificationPresentationOptions(alert: true, sound: true)`, Android `onMessage` → `flutter_local_notifications.show` sur `message.notification.android.channelId` avec `payload = data.route`, `onMessageOpenedApp`, `getInitialMessage` et la réponse au tap d'une notif locale → `safePushRoute` puis `navigate`. Appelé dans `startApp()` avec `navigate: router.go`, comme `DeepLinkNavigator`.

- [ ] **Step 1: Tests :**
  - `pushChannels has the six fixed ids` (égalité exacte de l'ensemble) et des noms non vides en fr, en, hy.
  - `safePushRoute`: `/friend/abc` → idem ; `/?tab=2` → idem ; `https://x` → null ; `//evil` → null ; `42` → null ; `null` → null.
- [ ] **Step 2:** FAIL.
- [ ] **Step 3:** implémenter, ajouter les chaînes dans les trois `.arb`, `flutter gen-l10n`.
- [ ] **Step 4:** `flutter test` et `flutter analyze` → PASS.
- [ ] **Step 5: Vérification manuelle** (simulateur iOS et émulateur Android, jamais le téléphone de Tanguy qui a l'app des stores) : notif reçue app fermée, en arrière-plan et au premier plan ; le tap ouvre la bonne page ; sur Android, les six canaux apparaissent dans les réglages.
- [ ] **Step 6: Commit** `feat(push): channels, foreground display and tap routing`.

## PR 4 : autorisation

### Task 12: statut d'autorisation et explication aux déclencheurs

**Files:**
- Create: `wishlist/lib/shared/push/push_permission.dart`, `wishlist/lib/shared/push/view/push_explanation_sheet.dart`
- Modify: les écrans qui appellent `FriendshipMutations.askFriendship` et `acceptFriendship`, `consult_wish_info_container.dart:145` (réservation), `wishlist_members_section.dart:250` et `wishlist_mutations_provider.dart:43` (invitation), `home_card_view.dart:693` (acceptation d'invitation), `receipt_request_actions.dart:12` ; les trois `.arb`.
- Test: `wishlist/test/shared/push/push_permission_test.dart`, `wishlist/test/shared/push/push_explanation_sheet_test.dart`

**Interfaces:**
- Consumes: `PushTokenService.registerIfAllowed` (T10).
- Produces:
  - `enum PushPermissionStatus { notAsked, granted, denied }`.
  - `class PushPermission { PushPermission(this._messaging, this._prefs, {required bool isIOS}); Future<PushPermissionStatus> status(); Future<PushPermissionStatus> request(); }` et `pushPermissionProvider` (`FutureProvider` du statut) + `pushPermissionServiceProvider`. iOS : `notDetermined` → `notAsked`, `authorized`/`provisional` → `granted`, sinon `denied`. Android : `authorized` → `granted` ; `denied` et clé `push_permission_asked` absente → `notAsked` ; sinon `denied`. `request()` écrit `push_permission_asked = true`, appelle `requestPermission()`, puis `registerIfAllowed()` et invalide `pushPermissionProvider`.
  - `enum PushAskReason { friendRequestSent, friendRequestAccepted, wishBooked, collaboratorInvited, invitationAccepted, receiptRequested }`.
  - `Future<void> maybeAskPushPermission(BuildContext context, WidgetRef ref, PushAskReason reason, {String? pseudo})` : ne fait rien si le statut n'est pas `notAsked` ; sinon affiche la feuille d'explication (texte selon la raison, par ex. « Wishy te préviendra quand Léa répondra »), bouton « Activer » → `request()`, bouton « Plus tard » → ferme. Appelée après le succès de chacune des six actions.

- [ ] **Step 1: Tests :**
  - `status` : une assertion par cas iOS et Android ci-dessus.
  - `request marks asked and registers`.
  - `maybeAsk shows nothing when granted or denied` ; `shows the sheet when notAsked, Activate requests` (widget test).
- [ ] **Step 2:** FAIL.
- [ ] **Step 3:** implémenter, brancher les six déclencheurs, chaînes `pushAsk*` dans les trois `.arb`, `flutter gen-l10n`, `build_runner` si besoin.
- [ ] **Step 4:** `flutter test`, `flutter analyze` → PASS.
- [ ] **Step 5: Commit** `feat(push): ask for permission after meaningful actions`.

### Task 13: carte d'accueil « Active les notifs »

**Files:**
- Create: `supabase/migrations/20261208130000_push_permission_home_card.sql`
- Modify: `wishlist/lib/modules/home/cards/home_card_candidate.dart`, `card_builders.dart`, `home_cards_provider.dart`, `wishlist/lib/modules/home/view/widgets/cards/home_card_view.dart`, les trois `.arb`
- Test: `supabase-tests/home_cards.sql` (compléter), `wishlist/test/modules/home/cards/home_cards_provider_test.dart`, `home_card_view_test.dart`

**Interfaces:**
- Consumes: `pushPermissionProvider`, `pushPermissionServiceProvider` (T12), le provider des anniversaires d'amis déjà utilisé par les cartes (`visibleBirthdaysProvider`).
- Produces: ligne `home_cards` `('push_permission', 'computed', <priorité>, '{}')` `ON CONFLICT (key) DO NOTHING`, priorité juste après `wishlist_invitation` (12) et avant les cartes d'occasion (lire les priorités existantes) ; `final class PushPermissionCard extends HomeCardContent { final String? friendPseudo; }` ; builder `pushPermissionCards({required PushPermissionStatus status, String? nextFriendPseudo, required HomeCardDefinition definition})` qui renvoie une carte seulement si `status == notAsked` ; tap → `request()` ; masquage = pour de bon (comportement par défaut).

- [ ] **Step 1: Tests :**
  - SQL : `push_permission card row exists`.
  - `card shown when notAsked, hidden when granted or denied`.
  - `personalized with the next friend birthday` (« Active les notifs pour ne pas rater l'anniversaire de Léa »), générique sans anniversaire.
  - `tap requests permission and the card goes away`.
- [ ] **Step 2:** FAIL.
- [ ] **Step 3:** implémenter, chaînes `homeCardPush*` dans les trois `.arb`.
- [ ] **Step 4:** `flutter test` (sans `--update-goldens` : le bot CI rend les goldens), `scripts/check_supabase_migrations.sh origin/main` → PASS.
- [ ] **Step 5: Commit** `feat(home): card to turn notifications on`.

## PR 5 : hors code

### Task 14: profile CD, politique de confidentialité, déclarations des stores

**Files:**
- Modify: `site/confidentialite.html` et `site/privacy.html`, section « Partage de vos informations » / « Sharing your information », point a (prestataires) : ajouter Firebase Cloud Messaging (Google), pour acheminer les notifications, données : identifiant d'appareil (token) et contenu de la notification.

- [ ] **Step 1:** modifier les deux pages, vérifier le rendu en local (`open site/confidentialite.html`).
- [ ] **Step 2: Commit** `docs(site): list Firebase Cloud Messaging as a sub-processor`.
- [ ] **Step 3 (Tanguy, à la main) :** activer Push Notifications sur l'App ID `com.raphtang.wishy`, régénérer le profile du Runner, mettre à jour le secret `IOS_PROVISIONING_PROFILE_BASE64` (`.github/workflows/cd.yml:318-327`) ; celui de la Share Extension ne change pas. Vérifier les déclarations App Store (confidentialité) et Play (sécurité des données) : identifiants d'appareil.
- [ ] **Step 4:** vérifier un build CD (TestFlight interne) : la notif arrive sur un appareil de test.
