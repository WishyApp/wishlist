# Tests de la base

Tests SQL lancés par `scripts/check_supabase_migrations.sh` (et donc par la CI des migrations), après l'application de toutes les migrations sur une base vide.

Conventions :
- un fichier par sujet (`write_policies.sql`, ...), exécuté en `postgres` avec `ON_ERROR_STOP` ;
- tout se passe dans une transaction annulée à la fin (`BEGIN` ... `ROLLBACK`) : chaque fichier crée ses propres données. Le script compare les schémas `public`, `auth` et `storage` (données comprises) avant et après chaque fichier, et échoue si quelque chose est resté ;
- pour agir en utilisateur connecté : `SET LOCAL ROLE authenticated` puis `request.jwt.claim.sub` et `request.jwt.claims` via `set_config` ;
- les fonctions créées par `postgres` (dont les helpers `pg_temp`) n'ont pas `EXECUTE` pour `PUBLIC` : un helper appelé après un changement de rôle a besoin de `GRANT EXECUTE ... TO PUBLIC` (ou de `ALTER DEFAULT PRIVILEGES FOR ROLE postgres GRANT EXECUTE ON FUNCTIONS TO PUBLIC` en début de transaction, annulé avec le reste). Convention : utiliser l'`ALTER DEFAULT PRIVILEGES`, qui couvre tous les helpers, y compris ceux ajoutés plus tard (`act_as`, `act_as_anon`...) ;
- un résultat inattendu lève une erreur (`RAISE EXCEPTION`), ce qui fait échouer le script ;
- les tables que le serveur Supabase Auth crée sur les projets (et pas l'image Postgres, comme `auth.sessions`) sont créées avant les migrations par `setup/auth_server_tables.sql`, en `supabase_admin` : seulement les colonnes, clés et droits dont le dépôt dépend, copiés du dev.

En local (Docker requis) : `scripts/check_supabase_migrations.sh origin/main`.
