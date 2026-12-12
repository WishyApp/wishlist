# Push notifications : conception

Date : 2026-12-06, complété le 2026-12-08 (idées de Raphaël : collab, demande de réception, rappels anniversaire et Noël). Statut : en attente de validation du document.

## Pourquoi

Des utilisateurs ont demandé des notifications, et l'équipe les avait en tête. Aujourd'hui, Wishy ne prévient de rien hors de l'app : une demande d'ami, un anniversaire qui approche ou un souhait réservé qui change ne se découvrent qu'en ouvrant l'app.

Le but : prévenir des événements **rares, qui concernent directement la personne et sur lesquels elle peut agir** (accepter, préparer un cadeau, ne pas acheter la mauvaise chose). Pas de notification d'ambiance.

Un spike a validé la chaîne technique le 2026-12-06 sur simulateur iOS et émulateur Android : autorisation, token FCM, envoi depuis une Edge Function (compte de service, OAuth Google, FCM v1), tap qui ouvre une route de l'app. Code de référence : branche locale `spike/push-notifications` (worktree `../wishlist-push-spike`), à ne pas merger telle quelle.

## Objectifs

Douze notifications en V1 :

| Type | Déclencheur | Destinataire | Le tap ouvre |
|---|---|---|---|
| `friend_request` | demande d'ami créée (`friendships` en `pending`) | la personne demandée | l'onglet Amis |
| `friend_accepted` | demande passée à `accepted` | la personne qui avait demandé | la page de l'ami |
| `friend_birthday` | anniversaire d'un ami dans 7 jours, s'il a une liste active | chacun de ses amis acceptés, à 9 h heure de Paris (rattrapé jusqu'à midi) | la page de l'ami |
| `booked_wish_updated` | modification du contenu d'un souhait réservé | chaque personne qui l'a réservé, sauf l'auteur de la modification | le souhait |
| `booked_wish_removed` | souhait réservé supprimé (ligne insérée dans `booked_wish_removals`) | la personne qui l'avait réservé | l'onglet des souhaits réservés |
| `collab_invited` | invitation à une liste (`wishlist_activities` `collaborator_invited`) | la personne invitée (`target_user_id`) | l'invitation (carte d'accueil ou liste) |
| `collab_invitation_accepted` | invitation acceptée (`invitation_accepted`) | le propriétaire de la liste | la liste |
| `collab_wishes_added` | souhait ajouté à une liste partagée (`wish_created`), **regroupé** | le propriétaire et les membres acceptés, sauf l'auteur | la liste |
| `receipt_requested` | demande de confirmation envoyée ou renvoyée (`receipt_requests`) | le propriétaire du souhait | le souhait |
| `receipt_confirmed` | demande passée à `answer = 'received'` | la personne qui avait demandé | le souhait réservé |
| `own_birthday_reminder` | son propre anniversaire dans 30 jours, à 9 h heure de Paris (rattrapé jusqu'à midi) | la personne elle-même, si sa date est renseignée | l'accueil |
| `christmas_reminder` | le 25 novembre à 9 h heure de Paris (rattrapé jusqu'à midi) | tout le monde | l'accueil |

- L'autorisation est demandée au bon moment, jamais au premier lancement (voir « Autorisation »).
- Les textes sont dans la langue de l'app du destinataire (fr, en, hy).
- Sur Android, un canal par famille, pour que chacun puisse en couper une dans les réglages du téléphone : Amis (`friend_request`, `friend_accepted`), Anniversaires d'amis, Réservations (`booked_wish_updated`, `booked_wish_removed`, `receipt_confirmed`), Listes partagées (les trois `collab_*`), Demandes de réception, Rappels (`own_birthday_reminder`, `christmas_reminder`). Douze canaux seraient illisibles (choix de Claude).

## Non-objectifs

- **Le point orange « du nouveau »** sur l'onglet Amis et la carte d'un ami quand il ajoute un souhait. C'est une feature complémentaire, conçue à part et livrée dans ses propres PR. Elle ne passe pas par FCM.
- « Un ami a ajouté des souhaits » en push : trop fréquent. À reconsidérer plus tard sous forme de résumé.
- Campagnes éditoriales, envoyées à la main. Le rappel de Noël n'en est pas une : il est calculé, comme la carte `christmas`.
- Notifier les modifications ou suppressions de souhaits faites par un membre d'une liste partagée : seul l'ajout est notifié.
- Notifier une réponse « pas encore » à une demande de réception : le réserveur la voit dans l'app.
- Écran de préférences dans l'app, centre de notifications dans l'app. La table `notifications` le permettra plus tard, mais rien n'est construit en V1.
- Styles riches (conversation avec avatar, grande icône, grande image). Le choix du style viendra plus tard, une fois les notifs en place.

## Anti-objectifs

- **Révéler une réservation au propriétaire d'une liste.** Aucune notification ne part vers un propriétaire ou un collaborateur à propos d'une réservation. C'est la même règle que `wishlist_activities` (« Bookings are NEVER logged »). Seule exception : `receipt_requested`, parce que le réserveur choisit de se dévoiler en envoyant la demande, et que l'app l'en avertit déjà (#430).
- Notifier quelqu'un de sa propre action.
- Envoyer deux fois la même notification (deux anniversaires du même ami la même année, une sauvegarde de souhait qui produit deux notifs).
- Demander l'autorisation au lancement, ou la redemander après un refus.

## Contraintes

- **iOS 15 minimum** (exigence du SDK Firebase) : `IPHONEOS_DEPLOYMENT_TARGET` et `Podfile` passent de 13.0 à 15.0. Validé par Tanguy le 2026-12-06.
- **Projet Firebase** : `stellar-vista-431308-t4` (« Wishlist »), le projet Google Cloud qui porte déjà les clients OAuth de Google Sign-In. Le `CLIENT_ID` de `GoogleService-Info.plist` est celui de `GIDClientID`, Google Sign-In n'est pas affecté. La clé APNs (Key ID `QAP2RRQS7P`, team `28G92QB84K`) est importée dans Firebase pour development et production.
- **Un seul bundle id** (`com.raphtang.wishy`) pour dev et prod : un seul projet Firebase sert les deux environnements Supabase. Chaque base ne connaît que les tokens de ses propres utilisateurs.
- Le CLI Firebase de la machine est connecté par défaut avec un compte Theodo : passer `--account raphtang.wishlist@gmail.com`.
- Migrations idempotentes, selon `docs/supabase-migrations.md`. Les Edge Functions sont déployées par la CI, jamais à la main.
- Tests SQL dans `supabase-tests/`, tests Deno à côté de chaque fonction, goldens rendus par la CI uniquement.
- Les déploiements `main` → dev Supabase refonctionnent depuis le 2026-12-06 (run 47683883020). Ne pas lancer de requête `--linked` locale pendant un déploiement CI : elle le casse.

## Approches envisagées

Comment un événement en base devient une notification :

| Approche | Pour | Contre | Verdict |
|---|---|---|---|
| **A. Table `notifications` en boîte d'envoi** : triggers et cron écrivent une ligne par destinataire, `send-push` la traite | rien ne se perd (un échec reste et se renvoie), tout est traçable, testable en SQL, sert de base à un futur centre de notifications. C'est aussi ce que prévoit `wishlist_activities` (« notifications will hang off it later, one row per recipient pointing at an activity ») | une table et un peu de code en plus | **Retenue** |
| B. Les triggers appellent `send-push` directement via `pg_net`, sans rien stocker | moins de pièces | une notif en échec est perdue sans trace, on ne voit pas ce qui est parti | Écartée |
| C. L'app déclenche l'envoi après chaque action | aucune | l'anniversaire n'a pas d'action dans l'app, une app modifiée pourrait notifier n'importe qui, les changements hors app seraient ratés | Écartée |

## Conception

### Données (Supabase)

**`device_tokens`** : un token FCM par appareil.
- Colonnes : `token text PRIMARY KEY`, `user_id uuid NOT NULL REFERENCES profiles (id) ON DELETE CASCADE`, `platform text NOT NULL CHECK (platform IN ('ios', 'android'))`, `locale text NOT NULL CHECK (locale IN ('fr', 'en', 'hy'))`, `created_at`, `updated_at`.
- Aucun accès direct pour les clients. Deux RPC `SECURITY DEFINER` :
  - `register_device_token(p_token, p_platform, p_locale)` : upsert sur `token` pour `auth.uid()`. Un token déjà rattaché à un autre compte (changement de compte sur le même téléphone) passe au compte courant.
  - `unregister_device_token(p_token)` : supprime le token s'il appartient à `auth.uid()`.
- La suppression d'un compte supprime ses tokens par la cascade.

**`notifications`** : la boîte d'envoi, une ligne par destinataire et par événement.
- Colonnes : `id uuid PRIMARY KEY`, `recipient_id uuid NOT NULL REFERENCES profiles (id) ON DELETE CASCADE`, `type` (enum des douze types), `activity_id uuid NULL REFERENCES wishlist_activities (id) ON DELETE SET NULL` (pour `booked_wish_updated`), `data jsonb NOT NULL` (ce que le texte et la route affichent, copié au moment de l'événement : pseudo de l'acteur, nom du souhait, ids pour la route), `dedupe_key text NOT NULL`, `status` (`pending`, `sending`, `sent`, `failed`, `skipped`), `claimed_at timestamptz`, `delivered_tokens text[] NOT NULL DEFAULT '{}'`, `attempts smallint`, `last_error text`, `created_at`, `sent_at`.
- `UNIQUE (recipient_id, type, dedupe_key)`, et les triggers insèrent avec `ON CONFLICT DO NOTHING`. Clés : `<id du demandeur>:<jour de Paris>` pour `friend_request` (annuler puis renvoyer une demande le même jour ne sonne pas deux fois : la ligne annulée, passée en `skipped`, est remise en `pending` avec ses `delivered_tokens`, donc un appareil déjà prévenu ne l'est pas de nouveau ; une demande renvoyée un autre jour sonne ; choix de Claude), l'id de la friendship pour `friend_accepted`, `<id de l'ami>:<date ISO de l'anniversaire>` pour l'anniversaire (un anniversaire corrigé atteint les amis, une date changée puis remise ne renvoie pas), l'id de l'activité pour une modification, l'id de la ligne `booked_wish_removals` pour une suppression.
- Aucun accès client en V1 (RLS activée, pas de policy, pas de grant). Purge de toutes les lignes de plus de 90 jours, quel que soit leur statut (`purge_old_notifications`, job `purge-old-notifications`), comme les autres purges.

### Ce qui écrit dans `notifications`

Triggers `SECURITY DEFINER`, `search_path` épinglé :
- **Ids dans `data`** : chaque ligne porte les ids des personnes que son texte nomme (`actor_id`, `friend_id`, `owner_id`, `booker_id`). La purge à la suppression d'un compte ne cherche que sur ces ids, jamais via une ligne qui les relie (journal, retrait, demande, liste), qui peut avoir disparu alors que la notif reste 90 jours.
- **`friendships`** : `AFTER UPDATE` vers `accepted` passe en `skipped` les `friend_request` encore `pending` ou `failed` du demandeur (une demande acceptée avant son envoi ne sonne pas).
- **`friendships`** : `AFTER DELETE` traite aussi les `friend_birthday` entre les deux anciens amis : celles pas encore parties (`pending`, `failed`, `skipped`) sont supprimées, celles envoyées sont vidées, celles en cours d'envoi sont vidées et passées en `skipped` (le run en cours finit sans effet, rien ne les reprend sans nom) (seul `friend_id` reste, pour la purge d'un compte) mais gardées avec leur clé, sinon réamis le même matin le job de 9h à 11h renverrait le même push. Même règle quand une date d'anniversaire est supprimée ou changée.
- **`friendships`** : `AFTER INSERT` en `pending` → `friend_request` pour `receiver_id`. `AFTER UPDATE` de `pending` à `accepted` → `friend_accepted` pour `requester_id`.
- **`wishlist_activities`** : `AFTER INSERT` d'un `wish_updated` dont `metadata.fields` contient au moins un champ de contenu → `booked_wish_updated` pour chaque `wish_taken_by_user.user_id` du souhait, sauf `actor_id`. Liste blanche des champs de contenu : `name`, `description`, `price`, `currency`, `link_url`, `icon_url`, `quantity`. Une liste blanche plutôt qu'une exclusion, pour qu'une future colonne ne déclenche rien par défaut (`is_favourite`, `wishlist_id` ne déclenchent rien). Une sauvegarde de souhait est une seule mise à jour (la photo est envoyée au stockage avant), donc une seule activité et une seule notif. Une activité dont les champs portent `wishlist_id` (un déplacement, par exemple `restore_completed_wish`) ne notifie pas, même avec un changement de quantité. Pas de notif pour un réserveur dont le souhait a été reçu (quantité reçue ≥ quantité réservée), dont la demande de réception a reçu la réponse « reçu », ni pour le propriétaire qui a réservé son propre souhait ; l'état de la liste (terminée, archivée, après la fête) ne filtre pas (choix de Tanguy, 2026-12-11). **Une notif par sauvegarde, sans regroupement** : d'après Tanguy, les gens modifient toutes les infos d'un souhait en une fois.
- **`booked_wish_removals`** : `AFTER INSERT` → `booked_wish_removed` pour `booker_id`. Toutes les règles d'exclusion existent déjà dans `record_booked_wish_removals` (cadeau reçu, fenêtre après une fête, liste terminée, réservation par le propriétaire) : on les hérite sans les dupliquer.
- **`wishlist_activities`, côté collab** :
  - `collaborator_invited` → `collab_invited` pour `target_user_id`. Clé : `<liste>:<jour de Paris>`, comme `friend_request` : inviter, annuler et réinviter le même jour ne renotifie pas (choix de Claude).
  - `invitation_accepted` → `collab_invitation_accepted` pour le propriétaire de la liste (`wishlists.id_owner`). Seul le propriétaire invite (`invite_collaborators`) et l'auteur de l'acceptation est l'invité, donc pas d'auto-notification possible. Clé : l'id de l'activité.
  - Les activités ne sont écrites que si `auth.uid()` est défini : les jobs et les reprises de données ne notifient rien. Un souhait déplacé vers une autre liste produit un `wish_updated`, pas un `wish_created`, et ne déclenche pas `collab_wishes_added`.
  - `wish_created` sur une liste qui a au moins un membre accepté → `collab_wishes_added` pour le propriétaire et chaque membre accepté, sauf `actor_id`. Regroupé, voir « Regroupement des ajouts ».
- **`receipt_requests`** :
  - `AFTER INSERT`, ou `AFTER UPDATE` qui change `requested_at` avec `answer IS NULL` (une demande renvoyée réutilise la ligne) → `receipt_requested` pour `owner_id`. Clé : `<id de la demande>:<requested_at>`. Pseudo du réserveur pris dans `booker_pseudo`, le propriétaire n'a pas forcément le droit de lire son profil.
  - `AFTER UPDATE` où `answer` passe à `'received'` → `receipt_confirmed` pour `booker_id`. Clé : `<id de la demande>:<answered_at>`. Vaut aussi quand la réponse est posée par trigger (le propriétaire coche le souhait à la main) : le réserveur avait demandé, il apprend que c'est reçu.
- **Anniversaires** : une fonction SQL appelée par `pg_cron`. Pour chaque utilisateur dont l'anniversaire tombe dans 7 jours (jour de Paris), une ligne `friend_birthday` pour chacun de ses amis acceptés, si l'utilisateur a une liste active lisible par cet ami : non archivée (`deleted_at IS NULL`), non fermée, avec au moins un souhait. Le job tourne toutes les heures et n'agit que de 9 h à 11 h 59 à Paris (trois passages par jour), ce qui gère l'heure d'été sans deux jobs et rattrape un passage de 9 h manqué le jour même (le « dans 7 jours » reste vrai). La `dedupe_key` rend les passages suivants sans effet. Aucune ligne n'est créée pour une personne sans appareil enregistré (`device_tokens`, 512 caractères par jeton, 10 jetons par compte, les plus anciens partent ; sans profil l'enregistrement lève `profile_required`), ni ici ni dans les triggers : le journal ne garde rien pour qui n'a pas activé les notifications (retour de relecture sur la politique de confidentialité).
- **Rappels perso** (même job, même fenêtre de 9 h à 11 h 59 de Paris) :
  - `own_birthday_reminder` pour chaque utilisateur dont l'anniversaire tombe dans 30 jours. (clé : la date complète de l'occurrence, donc un anniversaire corrigé a son propre rappel et un rappel déjà envoyé n'est pas renvoyé si la date est remise ; quand la date change ou est supprimée, les rappels `pending` ou `failed` sont supprimés)
  - `christmas_reminder` le 25 novembre, pour chaque profil. Clé : l'année. Envoyé à tout le monde, choix de Tanguy (2026-12-08) : le rappel sert autant à faire revenir les gens qu'à leurs amis, qui trouveront une liste à jour.
  - `data.has_wishlist` choisit le texte : vrai si la personne possède ou est membre acceptée d'au moins une liste non archivée avec au moins un souhait. `end_date` et `is_closed` sont ignorés, l'app ne les renseigne pas encore (choix de Claude). Le texte : « crée ta liste » sans liste, « tes wishlists sont à jour ? » sinon.
  - Une personne née en décembre reçoit les deux à quelques jours d'écart : on les garde séparés, ce sont deux occasions (choix de Claude).

### Regroupement des ajouts en collab

Choix de Tanguy (2026-12-08) : un envoi différé, pour une seule notif « Léa a ajouté 4 wishs à Noël » au lieu d'une par souhait.
- `notifications` gagne `send_after timestamptz NOT NULL DEFAULT now()`. `send-push` ne prend que les lignes dont `send_after <= now()`.
- Le premier ajout d'une personne sur une liste crée, pour chaque destinataire, une ligne `pending` avec `send_after = now() + 10 min` et `data` = `{actor_pseudo, wishlist_id, wishlist_name, count: 1, wish_name}`.
- Un nouvel ajout de la même personne sur la même liste, tant que cette ligne est `pending`, la met à jour : `count + 1`, `wish_name` du dernier, `send_after = least(now() + 10 min, created_at + 30 min)`. Le plafond de 30 minutes évite qu'une longue session repousse la notif sans fin (choix de Claude).
- Clé : `<auteur>:<liste>:<id de la première activité>`. Une fois la ligne partie, l'ajout suivant ouvre un nouveau groupe.
- La recherche de la ligne ouverte et sa mise à jour se font sous verrou (`FOR UPDATE`) pour que deux ajouts simultanés n'ouvrent pas deux groupes.
- Texte : `count = 1` → « Léa a ajouté Lego à Noël », sinon « Léa a ajouté 4 wishs à Noël ». Un souhait supprimé (ou déplacé vers une autre liste) avant l'envoi sort du groupe : `count` baisse, `wish_name` redevient celui du dernier souhait restant, et un groupe vide passe à `skipped` (`data.wishes`, liste `{id, name}`, sert à ce suivi). Un membre qui quitte la liste ou en est retiré perd ses groupes en attente de cette liste, et une invitation annulée ou refusée passe sa notification `collab_invited` en attente à `skipped` ; une nouvelle invitation le même jour ranime la ligne. Ce suivi vaut pour les lignes `pending`, `failed` et `sending` (une ligne reprise est relue) ; un souhait renommé change de nom dans le groupe. Une demande d'ami supprimée (annulée) ou une amitié rompue passe en `skipped` le `friend_request` ou le `friend_accepted` en attente ou en échec ; une demande de réception supprimée fait de même pour le `receipt_requested` du propriétaire et le `receipt_confirmed` du réserveur.

**Minimisation** : à la suppression d'un compte, les lignes des autres qui portent son pseudo, ses ids, les noms de ses souhaits ou de ses listes sont supprimées (`purge_notifications_about`, trigger sur `profiles`) ; quand un anniversaire est retiré ou modifié, les lignes `friend_birthday` qui en gardent la date sont supprimées.
- Le trigger `AFTER INSERT` sur `notifications` n'appelle pas `send-push` pour une ligne dont `send_after` est dans le futur : c'est le cron qui la prendra.
- **Vérification à l'envoi** : au moment de la prendre, `send-push` passe en `skipped` une ligne `receipt_requested` dont la demande n'est plus en attente, une ligne `collab_invited` dont l'invitation n'est plus en attente, et une ligne `collab_wishes_added` dont le destinataire n'est plus propriétaire ni membre accepté de la liste, ou dont la liste est archivée ou supprimée. Sinon un ancien membre recevrait des noms de souhaits d'une liste qu'il ne lit plus, contre la règle du journal (un membre ne lit que sa période de membre). La vérification se fait dans la requête de réservation des lignes, en SQL (choix de Claude).

### Envoi : `send-push`

- Un trigger `AFTER INSERT` sur `notifications` appelle `send-push` par `pg_net`, avec l'URL du projet et un secret lus dans Vault. C'est le même schéma que `refresh-exchange-rates` : en-tête secret, `verify_jwt = false`, le secret est la seule porte.
- **Réservation des lignes** : la fonction prend un lot par une requête courte qui passe les lignes `pending`, `failed` avec `attempts < 3`, ou `sending` dont `claimed_at` a plus de 5 minutes, à `sending` avec `claimed_at = now()` (une ligne `sending` reprise compte une tentative et passe à `failed` dès que `attempts + 1` atteint 3, donc 3 envois au plus ; `UPDATE … WHERE id IN (SELECT … FOR UPDATE SKIP LOCKED) RETURNING`). Les appels FCM se font hors transaction, et l'appel du trigger et celui du cron ne peuvent pas traiter la même ligne.
- **Plusieurs appareils** : chaque token qui réussit est ajouté à `delivered_tokens`. Une relance n'envoie qu'aux tokens absents de cette liste : le téléphone qui a reçu ne reçoit pas une deuxième fois quand la tablette a échoué. La ligne passe à `sent` quand aucun envoi n'a échoué, sinon à `failed` avec `last_error` et `attempts + 1`. Un destinataire sans token passe en `skipped`. (Choix de Claude.)
- Un token refusé par FCM avec l'`errorCode` `UNREGISTERED` est supprimé de `device_tokens`. Un 404 sans cet `errorCode` (un `project_id` faux répond aussi 404) ne supprime rien. `index.ts` vérifie que `FIREBASE_SERVICE_ACCOUNT` porte `project_id`, `client_email` et `private_key` avant de prendre la moindre ligne ; sinon le run échoue proprement (500).
- Le projet Firebase est épinglé : `fcm.ts` porte le `project_id` de l'app (`google-services.json` et `GoogleService-Info.plist`, `stellar-vista-431308-t4`), surchargeable par le secret optionnel `FIREBASE_PROJECT_ID`. `index.ts` refuse (500 « Push not configured », rien de réclamé) un `FIREBASE_SERVICE_ACCOUNT` dont le `project_id` diffère. Le projet étant prouvé, un `403 SENDER_ID_MISMATCH` est un token d'un autre projet (n'importe qui peut en enregistrer un) : supprimé comme un `UNREGISTERED`, la ligne continue avec ses autres tokens.
- Un 401 `UNAUTHENTICATED` de FCM sans `errorCode` FCM dans ses détails vise le jeton d'accès Google : le cache est vidé, un nouveau jeton est échangé et l'appel est retenté une fois (une seule fois par run, tous lots confondus) ; refusé de nouveau, c'est un échec ordinaire (tentative comptée). Avec un `errorCode` (par exemple `THIRD_PARTY_AUTH_ERROR`, clé APNs manquante), c'est une erreur de cet appareil seulement.
- Budget d'un run : 30 s (aucune ligne démarrée après, chaque appel FCM limité au temps restant, 10 s au plus) ; l'appel `pg_net` attend 60 s, pour survivre au run. Les lignes prises et non traitées sont rendues (`release_notifications`), une ligne qui avait déjà des tentatives repasse à `failed`, immédiatement reprenable (le claim avorté ne relance pas son délai d'attente).
- **Arriéré** : quand un lot entier est marqué `skipped` ou `failed` (sans appareil, en retard de plus de 24 h, liste disparue…), le claim enchaîne les lots suivants (40 au plus par appel) jusqu'à trouver des lignes à envoyer, pour qu'un arriéré de lignes périmées ne bloque pas les lignes vivantes.
- **Contrôles du claim** : la demande de réception vérifiée est celle de la notification (l'id en tête de la `dedupe_key`), pas n'importe quelle demande du souhait.
- `delivered_tokens` ne garde que des empreintes SHA-256 des jetons (`token_hash`), jamais un jeton en clair ; le claim compare les empreintes.
- Un job `pg_cron` **toutes les minutes** rappelle `send-push` pour les lignes différées arrivées à échéance, les échecs à retenter, et les lignes dont l'appel `pg_net` s'est perdu. Il n'appelle la fonction que s'il existe au moins une telle ligne.
- Le rappel de Noël crée une ligne par profil d'un coup : `send-push` traite les lignes par lots (taille laissée au builder) et le cron enchaîne les lots suivants.
- Les textes vivent dans la fonction : une table par type et par langue (fr, en, hy), avec l'anglais en repli. Les traductions arméniennes sont à faire comme pour `app_hy.arb`.
- Payload FCM : `notification` (titre, texte), `data` (`type`, `route`), `android.notification.channel_id` = le canal de la famille du type, `android.notification.icon` = `ic_notification`.
- Secrets : `FIREBASE_SERVICE_ACCOUNT` (JSON du compte de service, conservé hors du dépôt dans `~/Devs/Wishy_Important/`) et le secret d'appel, dans les secrets Edge Functions. Le secret d'appel aussi dans Vault. Sur dev et sur prod. Optionnel : `FIREBASE_PROJECT_ID`, le projet attendu si l'app change de projet Firebase (par défaut celui de `google-services.json`).
- Le code FCM du spike (`supabase/functions/send-push/fcm.ts` et son test) est repris tel quel.

### App (Flutter)

- Dépendances : `firebase_core`, `firebase_messaging`, `flutter_local_notifications`. Fichiers Firebase générés par `flutterfire configure` (repris du spike) : `lib/firebase_options.dart`, `android/app/google-services.json`, `ios/Runner/GoogleService-Info.plist`, plugin Gradle `google-services`.
- iOS : entitlement `aps-environment`, background mode `remote-notification`, cible 15.0.
- Android : icône `ic_notification` (silhouette blanche du W, reprise du spike), couleur `#F28C57`, les deux `meta-data` FCM. Les canaux (un par famille, voir « Objectifs », nommés et décrits dans la langue de l'app) sont créés au démarrage avec `flutter_local_notifications`.
- **Token** : quand une session existe et que l'autorisation est accordée, l'app appelle `register_device_token` avec la plateforme et la langue résolue de l'app. Elle le refait à chaque `onTokenRefresh` et quand la langue change. À la déconnexion, elle appelle `unregister_device_token` **avant** `signOut`, puis supprime le token local (`deleteToken`).
- **Premier plan** : sur iOS, options de présentation (bannière, son). Sur Android, la notif reçue au premier plan est affichée avec `flutter_local_notifications`, sur son canal.
- **Tap** : `data.route` est passée au router (`onMessageOpenedApp`, et `getInitialMessage` au lancement à froid). Une route inconnue, ou qui ne commence pas par `/`, est ignorée.

### Autorisation

- **Savoir si la question a été posée** : sur iOS, le système le dit (`notDetermined`). Sur Android, `firebase_messaging` ne renvoie que `authorized` ou `denied`, et Android autorise une deuxième demande après un refus. L'app garde donc un indicateur local « déjà demandé » (`shared_preferences`, par installation), utilisé sur Android seulement. Avant Android 13, l'autorisation est accordée d'office : ni explication ni carte. (Choix de Claude.)
- **Déclencheurs** : envoyer une demande d'ami, en accepter une, réserver un souhait, inviter quelqu'un sur une liste ou accepter une invitation, envoyer une demande de confirmation de réception. Si le statut est « pas encore demandé », l'app affiche d'abord une courte explication dans le style de l'app (« Wishy te préviendra quand Léa répondra »), puis la popup du système.
- **Carte d'accueil** pour les utilisateurs existants, qui ne referont peut-être aucune de ces actions : affichée tant que le statut est « pas encore demandé », personnalisée quand c'est possible (« Active les notifs pour ne pas rater l'anniversaire de Léa »), fermable comme les autres cartes. Le tap affiche la popup.
- Après un refus, on ne redemande pas.

### Hors code

- **CD iOS** : régénérer le provisioning profile du Runner avec la capability Push, et mettre à jour le secret `IOS_PROVISIONING_PROFILE_BASE64`. Celui de la Share Extension ne change pas.
- **Politique de confidentialité** : ajouter Firebase (Google) comme sous-traitant. Vérifier les déclarations App Store (confidentialité) et Play (sécurité des données).
- Secrets Supabase et Vault sur dev et prod (voir « Envoi »).

## Découpage proposé (une PR par tâche)

1. Base : `device_tokens`, `notifications`, les triggers amis et réservations, le job anniversaire, avec les tests SQL.
1 bis. Base : triggers collab (dont le regroupement), demandes de réception, rappels perso, avec les tests SQL.
2. `send-push` : envoi, textes, nettoyage des tokens, appel par `pg_net` et job de relance, avec les tests Deno.
3. App : Firebase, iOS 15, token, canaux, premier plan, tap.
4. App : parcours d'autorisation (explication et carte d'accueil).
5. CD (profile) et politique de confidentialité.

## Laissé au builder

- Les chemins exacts des routes de chaque type (lire `router.dart`).
- La formulation exacte des textes, dans le ton de l'app.
- L'intégration de la carte d'accueil dans le système de cartes existant (`home_cards`, `user_card_states`).
- Le 29 février : choisir comme le reste de l'app (`upcomingIn`).
