# Migrations Supabase

On développe les features directement sur la base Supabase de dev. Ce document fixe les règles pour que ce qui tourne sur dev et prod reste décrit par les fichiers de `supabase/migrations/`, et que la mise en prod se fasse en rejouant ces fichiers, sans rien refaire à la main.

Un seul dossier `supabase/` sert aux deux projets. En local, on travaille sur le projet dev, lié une fois depuis la racine du repo (`supabase link --project-ref qedynftuclpdisocgzuv`, cf. README). La prod n'est migrée que par la CD.

## Les règles

1. **Toute modif de schéma passe par un fichier de migration**, même en cours de dev. Pas de table, colonne, policy ou fonction créée depuis le dashboard ou collée dans le SQL editor sans fichier correspondant dans le repo.
2. **Chaque migration est idempotente** : elle peut être rejouée sur une base où tout ou partie de ses objets existent déjà, sans erreur et sans effet de bord.
3. **On ne modifie jamais une migration déjà mergée.** Une correction est une nouvelle migration.
4. **Après un déploiement, le diff doit être vide** (voir [Vérifier la dérive](#vérifier-la-dérive)).

La règle 1 est la plus importante. L'idempotence n'est qu'un filet : sans la règle 1, elle masque les objets créés à la main au lieu de les révéler.

## Workflow d'une feature

```bash
supabase migration new add_something      # crée supabase/migrations/<timestamp>_add_something.sql
# écrire la migration (idempotente)
supabase db push                          # applique sur dev (projet lié) les migrations pas encore enregistrées
```

Si on a appliqué la migration autrement (SQL editor pendant qu'on itère dessus), on l'enregistre comme faite pour que `db push` ne la rejoue pas :

```bash
supabase migration repair --status applied <timestamp>
```

Grâce à la règle 2, l'oubli de cette étape n'est pas grave : le `db push` suivant rejouera la migration sans rien casser.

Au merge de la PR, la CI applique la migration sur dev ; la prod la reçoit au tag suivant, avant les builds (cf. README, section CI/CD). Elle peut aussi partir en prod avant, sans release (cf. ci-dessous).

Les déploiements dev passent un par un. Quand plusieurs PR sont mergées à la suite, le run d'un commit plus ancien peut arriver après celui d'un commit plus récent : il n'aurait pas les migrations que l'autre vient d'appliquer (`db push` échouerait) et remettrait d'anciennes Edge Functions. Le job « Deploy to dev » saute donc son déploiement (job vert, notice « Newer commits on main deploy to dev ») quand un commit plus récent de main touche les fichiers Supabase : le run de ce commit déploie tout. Si ce run échoue (`validate`, `replay` ou le déploiement), rien d'autre ne déploie ces changements : le relancer (Re-run failed jobs) une fois la cause réglée.

Le contrôle de dérive télécharge des images Docker depuis `public.ecr.aws`, qui limite les téléchargements anonymes. Quand le registre refuse (`toomanyrequests`), la CI retente jusqu'à trois fois en attendant 30, 60 puis 90 s. Si elle échoue quand même avec le message `The image registry (public.ecr.aws) refused a pull`, le projet n'est pas en cause : relancer le job quelques minutes plus tard.

`db push` refuse une migration dont le timestamp est plus ancien que la dernière déjà appliquée (cas d'une branche longue mergée après une autre). Dans ce cas, `supabase db push --include-all`, après avoir vérifié la liste avec `supabase migration list`. La CI utilise toujours `--include-all`.

## Mettre en prod sans release

Le workflow **Supabase prod** (`supabase-prod.yml`, lancé à la main depuis `main`, onglet Actions) applique sur la prod les migrations mergées, sans build ni publication. Utile pour un correctif de données ou de RLS qui n'attend pas la prochaine version de l'app.

La condition : la version de l'app déjà dans les stores doit continuer à marcher après la migration. Les utilisateurs la gardent jusqu'à la release suivante, et la migration sera de toute façon déjà là quand les nouveaux builds sortiront.

* OK : backfill de données, correction d'une policy, ajout d'une colonne nullable ou d'une fonction, changement du type de retour d'une RPC que l'ancienne app ignore.
* Pas OK : renommer ou supprimer une colonne, une table ou une RPC que l'app publiée utilise, durcir une contrainte que l'app publiée ne respecte pas. Ça attend le tag (et souvent deux releases : l'app arrête d'utiliser l'objet, puis la migration le retire).

Toutes les migrations en attente partent ensemble : relire la liste du dry-run avant, une migration mergée pour la prochaine release peut ne pas respecter la condition.

1. Lancer le workflow avec `dry-run` coché (par défaut) : il liste les migrations en attente et contrôle la dérive, sans rien appliquer.
2. Relancer avec `dry-run` décoché. Cocher `deploy-functions` seulement si les Edge Functions de `main` respectent la même condition. Si une PR a été mergée entre les deux, la liste a pu changer : la relire dans les logs du vrai run (étape « List pending migrations »).

Le workflow échoue si on le lance depuis un autre commit que la pointe de `main`, ou pendant qu'un run de la CD est en cours (la release migre la prod elle-même, et un job en file d'attente sur le groupe `supabase-prod` annulerait le sien). Ce n'est pas une protection contre un usage malveillant : comme `cd.yml`, une branche peut modifier le workflow et le lancer avec les secrets prod, qui sont des secrets de repo. Seule la relecture des PRs protège la prod.

## Écrire une migration idempotente

| Objet | Écriture |
|---|---|
| Table | `CREATE TABLE IF NOT EXISTS` |
| Colonne | `ALTER TABLE ... ADD COLUMN IF NOT EXISTS` |
| Index | `CREATE INDEX IF NOT EXISTS` |
| Fonction, vue | `CREATE OR REPLACE` |
| Trigger | `CREATE OR REPLACE TRIGGER`, ou `DROP TRIGGER IF EXISTS` puis `CREATE TRIGGER` |
| Policy | `DROP POLICY IF EXISTS` puis `CREATE POLICY` (pas de `IF NOT EXISTS` en Postgres) |
| Contrainte, type enum, ajout à une publication | bloc `DO` qui teste le catalogue |
| Suppression | `DROP ... IF EXISTS` |

Contrainte :

```sql
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'wishs_name_max_length'
      AND conrelid = 'public.wishs'::regclass
  ) THEN
    ALTER TABLE public.wishs
      ADD CONSTRAINT wishs_name_max_length CHECK (char_length(name) <= 50);
  END IF;
END $$;
```

Table ajoutée au realtime :

```sql
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_publication_tables
    WHERE pubname = 'supabase_realtime' AND schemaname = 'public' AND tablename = 'ma_table'
  ) THEN
    ALTER PUBLICATION supabase_realtime ADD TABLE ONLY public.ma_table;
  END IF;
END $$;
```

### La limite de `IF NOT EXISTS`

`IF NOT EXISTS` vérifie qu'un objet porte ce nom, pas qu'il a le bon contenu. Si une table existe déjà sur dev avec une colonne de moins, la migration la saute et l'écart reste. Les objets réécrits à chaque passage (`CREATE OR REPLACE`, `DROP` puis `CREATE`) n'ont pas ce problème. Les tables, colonnes et contraintes l'ont : c'est la vérification de dérive qui le rattrape.

### Fonctions `SECURITY DEFINER`

Toujours fixer le `search_path` et qualifier les objets :

```sql
CREATE OR REPLACE FUNCTION public.ma_fonction()
  RETURNS void
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path = ''
AS $$
BEGIN
  DELETE FROM public.ma_table WHERE user_id = auth.uid();
END;
$$;

REVOKE EXECUTE ON FUNCTION public.ma_fonction() FROM PUBLIC, anon;
```

## Versions minimale et recommandée de l'app

La table `app_versions` (une ligne par plateforme, `ios` et `android`) dit à l'app quelle version elle doit au moins avoir (`min_version` : écran bloquant) et laquelle est recommandée (`recommended_version` : popup à l'ouverture, une fois par session). Ses valeurs sont des **données**, pas du schéma : on les change à la main avec un `UPDATE` dans le SQL editor, jamais dans une migration, et `check_drift` (qui ne compare que le schéma) ne les signale pas.

Une migration ne doit pas les relever : `cd.yml` migre la prod avant que les builds soient publiés, donc tous les utilisateurs de la version précédente seraient bloqués sans rien à télécharger.

Procédure, par plateforme, sur dev d'abord puis sur prod, et sur prod **seulement une fois la version téléchargeable dans ce store** :

```sql
UPDATE public.app_versions SET min_version = '0.3.0', updated_at = now() WHERE platform = 'ios';
SELECT * FROM public.get_app_version_policy('ios');
```

Toujours vérifier avec le `SELECT` : une coquille (`3.0.0` pour `0.3.0`) bloque tout le monde. Les formats invalides (`^[0-9]+(\.[0-9]+){0,2}$`) sont refusés par la base. Les builds antérieurs à 0.3.0 n'ont pas ce garde-fou : le premier relèvement utile est vers une version ≥ 0.3.0.

Sur Android, les builds de la CD (`--dart-define=PLAY_IN_APP_UPDATES=true`) passent le bouton « Mettre à jour » par les mises à jour intégrées de Google Play : flux *immediate* sur l'écran bloquant, *flexible* (téléchargement en arrière-plan, puis un message « Mise à jour prête » avec un bouton « Redémarrer » : pas de redémarrage sans l'utilisateur) sur la popup. Si Play ne propose pas encore la mise à jour (elle arrive sur les appareils un moment après la publication) ou si l'app n'a pas été installée depuis Play, le bouton ouvre `update_url` comme avant, et il n'apparaît que si `update_url` est renseignée. Les builds locaux et de dev n'activent pas ces flux.

## Cartes de l'accueil

La table `home_cards` pilote les cartes de l'écran d'accueil. L'écran d'accueil (plan suivant) la lira à l'ouverture et au tirer-pour-rafraîchir (policy : lignes actives seulement, une carte éditoriale seulement dans sa fenêtre `starts_at` / `ends_at`). Comme `app_versions`, elle se modifie à la main dans le SQL editor : aucun privilège d'écriture pour les clients.

Les lignes `computed` règlent des cartes dont la logique reste dans l'app (`enabled`, `priority`, `params`). La ligne `home_stack` (`settings`) règle la pile, ce n'est pas une carte. Les seeds sont posés avec `ON CONFLICT DO NOTHING` : une migration ne réécrit jamais un réglage, une modification se fait à la main.

Une carte éditoriale ponctuelle (occasion, annonce) se crée avec un `INSERT`, sans publier l'app. `event_on` est un jour de calendrier (type `date`, sans fuseau : le 10 décembre reste le 10 décembre partout), `starts_at` et `ends_at` sont des instants. Les contraintes refusent une carte éditoriale sans date, sans titre fr et en, ou dont `ends_at` ne suit pas `starts_at` ; un `cta_label` sans `cta_route` (ou l'inverse) ou sans texte fr et en ; un `title`, `body` ou `cta_label` qui n'est pas un objet JSON dont toutes les valeurs sont des chaînes ; des `params` qui ne sont pas un objet ; et une `key` qui ne respecte pas `^[a-z0-9_]+$` (minuscules, chiffres, `_`).

La fenêtre d'affichage (`starts_at`, `ends_at`) est un instant, alors que `event_on` est un jour de calendrier : dans l'exemple, la carte reste affichée jusqu'au lendemain de l'événement à midi UTC, pour que le 10 décembre soit couvert dans tous les fuseaux.

```sql
INSERT INTO public.home_cards
  (key, kind, priority, event_on, starts_at, ends_at, title, body, cta_label, cta_route)
VALUES (
  'new_feature_2026_12', 'editorial', 45,
  '2026-12-10', '2026-12-03 00:00+00', '2026-12-11 12:00+00',
  '{"fr": "Du nouveau dans Wishy", "en": "What''s new in Wishy"}',
  '{"fr": "Découvre les cartes de l''accueil.", "en": "Discover the home cards."}',
  '{"fr": "Voir", "en": "Take a look"}',
  '/'
);
SELECT key, enabled, starts_at, ends_at FROM public.home_cards WHERE key = 'new_feature_2026_12';
```

Dev d'abord, puis prod, et toujours vérifier avec le `SELECT`. Il tourne en `postgres` et contourne la RLS : il prouve que la ligne est enregistrée avec les bonnes dates, pas que les utilisateurs la voient (il faut `now()` dans la fenêtre et `enabled`). Pour retirer une carte avant la fin ou régler une carte calculée, passer par un `UPDATE`, sans oublier `updated_at` :

```sql
UPDATE public.home_cards SET enabled = false, updated_at = now() WHERE key = 'new_feature_2026_12';
UPDATE public.home_cards SET params = jsonb_set(params, '{highlight_days}', '3'), updated_at = now() WHERE key = 'christmas';
UPDATE public.home_cards SET params = jsonb_set(params, '{last_day}', '"2027-02-28"'), updated_at = now() WHERE key = 'private_name';
```

La carte calculée `private_name` (annonce du nom privé) s'affiche jusqu'au jour `params.last_day` inclus (jour de calendrier `AAAA-MM-JJ`, heure locale de l'appareil) ; sans `last_day`, elle n'a pas de fin. Une valeur présente mais qui n'est pas un jour valide (`"2027-2-28"`, `"28/02/2027"`) la masque pour tout le monde : relire l'`UPDATE`.

## Purge annuelle des états de cartes

La migration `20261030100001_user_card_states` crée le job pg_cron `purge-user-card-states` (le 2 janvier à 03:17 UTC), qui supprime les lignes de `user_card_states` inactives depuis plus d'un an. Exception : un masque définitif (carte masquée sans report) est conservé, sauf si sa clé finit par une année `@AAAA` déjà passée. Désactiver pg_cron depuis le dashboard supprime ce job : il ne reviendrait qu'en rejouant la migration.

## Purge des journaux d'authentification

La migration `20261124110000_purge_auth_audit_log` crée le job pg_cron `purge-auth-audit-log` (chaque nuit à 03:41 UTC), qui supprime les lignes de `auth.audit_log_entries` de plus de 89 jours. Supabase Auth y écrit chaque événement de compte (connexion, rafraîchissement de jeton, réinitialisation...) avec l'adresse IP, sans jamais les effacer, même à la suppression du compte. La politique de confidentialité promet 90 jours au plus : le job ne passant qu'une fois par jour, une ligne peut vivre un jour de plus que la rétention, d'où 89 jours. Changer la durée dans `public.purge_auth_audit_log()` impose de changer `site/confidentialite.html` et `site/privacy.html`. La migration échoue si le rôle qui l'applique n'a pas `DELETE` sur la table, pour qu'un droit manquant ne se découvre pas dans `cron.job_run_details`. Comme pour la purge des cartes, désactiver pg_cron depuis le dashboard supprime ce job.

## Purge des sessions inactives

La migration `20261126110000_purge_inactive_auth_sessions` crée le job pg_cron `purge-inactive-auth-sessions` (chaque nuit à 03:53 UTC), qui supprime les lignes de `auth.sessions` sans activité depuis plus de 13 mois moins un jour (la plus récente de `created_at`, `updated_at` et `refreshed_at`), et avec elles leurs `auth.refresh_tokens` et `auth.mfa_amr_claims` (clés étrangères `ON DELETE CASCADE`). Supabase Auth y garde une ligne par appareil connecté, avec l'adresse IP et l'appareil, jusqu'à la déconnexion ou la suppression du compte ; le délai d'inactivité de Supabase Auth, qui le ferait, n'existe pas sur le plan gratuit. Effet : un appareil qui n'a pas ouvert l'app depuis 13 mois est déconnecté. 13 mois plutôt que 90 jours : l'usage est saisonnier (Noël, puis un anniversaire quelques mois plus tard), et 90 jours déconnecteraient beaucoup d'utilisateurs à leur retour. La politique de confidentialité promet 13 mois d'inactivité au plus : un jour de moins dans le code, pour la même raison que la purge des journaux. Changer la durée dans `public.purge_inactive_auth_sessions()` impose de changer `site/confidentialite.html` et `site/privacy.html`. La migration échoue si le rôle qui l'applique n'a pas `DELETE` sur la table. Celle-ci est créée par le serveur Auth, pas par l'image Postgres : `scripts/check_supabase_migrations.sh` en crée une copie réduite (`supabase-tests/setup/auth_server_tables.sql`) avant les migrations, pour les tests `supabase-tests/auth_sessions_purge.sql` ; sur une base sans serveur Auth (rejeu de la CI), la migration saute la vérification du droit.

## Purge des alertes de souhait réservé supprimé fermées

La migration `20261126120000_purge_dismissed_booked_wish_removals` crée le job pg_cron `purge-dismissed-booked-wish-removals` (chaque nuit à 03:29 UTC), qui supprime les lignes de `booked_wish_removals` fermées (`dismissed_at` renseigné), et celles jamais fermées dont le souhait a été supprimé il y a plus de 364 jours (`removed_at`). Une fois l'alerte fermée par la personne qui avait réservé (carte balayée, `dismiss_booked_wish_removal`), plus rien ne lit la ligne : l'app ne liste que les alertes ouvertes et rien ne permet d'en rouvrir une. Une alerte jamais fermée est gardée un an au plus (364 jours, le job ne passant qu'une fois par jour), ou jusqu'à sa fermeture ou la suppression d'un des deux comptes. Changer ces durées dans `public.purge_dismissed_booked_wish_removals()` impose de changer `site/confidentialite.html` et `site/privacy.html`. Comme pour la purge des cartes, désactiver pg_cron depuis le dashboard supprime ce job.

## Taux de change quotidiens

La migration `20261129100001_exchange_rates` crée la table `exchange_rates` et le job pg_cron `refresh-exchange-rates` (chaque jour à 05:07 UTC), qui appelle l'Edge Function du même nom par l'extension `pg_net` (réinstallée par cette migration : celle du schéma distant l'avait retirée). L'URL du projet et le secret viennent de Vault (`project_url`, `exchange_rates_cron_secret`) : s'il en manque un, le job ne fait rien, ce qui est le cas sur la base CI et sur une base locale neuve. Les secrets de la fonction et de Vault sont posés à la main, cf. la section Edge Functions du README. L'écriture se fait en `service_role` : contourner la RLS ne dispense pas des `GRANT`. La migration `20261202100000_exchange_rates_service_role_grant` rend explicites les droits dont la fonction a besoin (`SELECT, INSERT, UPDATE`) ; `service_role` garde par ailleurs `ALL` sur les tables de `public` par les privilèges par défaut de la migration du schéma distant. `supabase-tests/exchange_rates.sql` vérifie que l'upsert de la fonction passe en `service_role`, ce qui protège d'un `REVOKE` futur. Pour vérifier que le job fonctionne, ne pas se fier à `cron.job_run_details` : `net.http_post` ne fait que mettre l'appel en file, le job y est `succeeded` même si la fonction répond 401 ou 502 (ou 500 si l'écriture échoue) (la réponse n'est que dans `net._http_response`, purgée après 6 h). Regarder plutôt `SELECT count(*), max(updated_at) FROM exchange_rates`, dont la date doit être celle du jour. Comme pour les autres jobs, désactiver pg_cron depuis le dashboard supprime ce job.

## Tester en local

Docker doit tourner.

```bash
supabase db reset     # recrée la base locale et rejoue toutes les migrations
```

Ou, sans démarrer la stack locale : `scripts/check_supabase_migrations.sh origin/main` (base vide, idempotence, tests SQL).

Pour tester l'idempotence, rejouer ensuite la nouvelle migration une deuxième fois sur la base locale :

```bash
psql "postgresql://postgres:postgres@localhost:54322/postgres" -f supabase/migrations/<fichier>.sql
```

## Vérifier la dérive

```bash
supabase db diff --linked --schema public    # sur le projet lié
```

La CI le fait après chaque déploiement, avant aussi tant que `SUPABASE_SKIP_PRE_PUSH_DRIFT_DEV` / `_PROD` n'est pas à `true`, et chaque lundi ou à la demande (workflow Supabase lancé à la main) sur dev et prod. Ce contrôle seul ne passe pas sur un projet dont un déploiement est en cours : il pourrait annuler le déploiement en attente, et le déploiement contrôle déjà la dérive.

La commande rejoue les migrations du repo dans une base temporaire, la compare au projet distant et affiche le SQL qui manque au repo pour décrire le distant. Elle ne modifie rien sur le projet distant.

- Sortie vide : le repo décrit bien le projet.
- Sortie non vide : quelque chose a été fait sans migration. On l'ajoute au repo dans une nouvelle migration idempotente, qu'on applique (ou qu'on marque `applied`) partout.

Le diff ne compare pas les grants. Après une migration qui en change, vérifier à la main dans `information_schema.routine_privileges` ou `information_schema.role_table_grants`.

### Mot de passe de base en CI

Les jobs qui touchent un projet (déploiement dev, `supabase-prod.yml`, `migrate-database` de `cd.yml`, contrôle de dérive du lundi ou lancé à la main) lisent son mot de passe de base dans les secrets du repo `SUPABASE_DB_PASSWORD_DEV` et `SUPABASE_DB_PASSWORD_PROD`. L'action `supabase-deploy` le passe à la CLI dans `SUPABASE_DB_PASSWORD` : elle se connecte alors en `postgres`, sans rôle temporaire.

Le mot de passe se trouve dans le dashboard Supabase du projet, Project Settings > Database > Database password (`https://supabase.com/dashboard/project/<ref>/database/settings`). Le dashboard ne le réaffiche pas : s'il n'a pas été gardé, « Reset database password » en génère un nouveau, et tout ce qui utilise l'ancien (chaîne de connexion locale, outil SQL) doit être mis à jour. Un mauvais mot de passe ferait sans doute échouer l'étape `Link project`, sinon la première commande qui se connecte (message « could not log in … check its database password secret » pour le diff).

Sans secret, la CI marche quand même (avertissement dans le log) avec le rôle temporaire, avec la limite ci-dessous.

### Pas de commande `--linked` pendant un déploiement sans mot de passe

Sans mot de passe de base, chaque commande `supabase ... --linked` (`db query`, `db diff`, `db push`, `migration list`…) réinitialise le mot de passe du rôle de connexion temporaire `cli_login_postgres` du projet. Une commande lancée à la main pendant qu'un job de la CI travaille sur le projet (`db push --dry-run`, diff de dérive d'environ 90 s, `db push`) lui fait perdre sa connexion. Pour le diff, le message est `supabase db diff could not log in to dev: set its database password secret, or run no 'supabase ... --linked' command on this project while a deploy runs`. La CI retente le diff une fois, mais pas `db push --dry-run` ni `db push`. Tant que le secret du projet n'existe pas, ne rien lancer en `--linked` sur un projet pendant qu'un job Supabase tourne (onglet Actions). Avec le secret, la CLI n'utilise plus ce rôle et le problème disparaît.
