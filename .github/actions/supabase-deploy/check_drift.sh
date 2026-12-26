#!/usr/bin/env bash
# Fail if the public schema of the linked project differs from the local
# migrations.
#
# Usage: check_drift.sh ENVIRONMENT [PENDING_LIST]
#   ENVIRONMENT: name of the linked project (dev or prod), used in messages.
#   PENDING_LIST: file holding the names of the migrations not applied on the
#   project yet, one per line. They are moved aside during the comparison, so
#   that the project is compared with the migrations it already has.
#
# The repository is public: never print the diff, only whether there is one.
set -euo pipefail

environment="$1"
pending_list="${2:-}"
migrations_dir="supabase/migrations"

aside="$(mktemp -d)"
drift="$(mktemp)"
log="$(mktemp)"
restore() {
  if compgen -G "$aside/*.sql" >/dev/null; then
    mv "$aside"/*.sql "$migrations_dir"/
  fi
  rm -rf "$aside" "$drift" "$log"
}
trap restore EXIT

if [[ -n "$pending_list" && -s "$pending_list" ]]; then
  while IFS= read -r name; do
    mv "$migrations_dir/$name" "$aside/"
  done <"$pending_list"
fi

# With SUPABASE_DB_PASSWORD (set by action.yml from the SUPABASE_DB_PASSWORD_DEV
# / _PROD secrets), the CLI logs in as postgres. Without it, each --linked command of the CLI resets the
# password of the project's temporary login role (cli_login_postgres). Any
# other --linked command on the same project (a 'supabase db query --linked'
# run by hand, another job) during the ~90s the diff spends building its
# shadow database makes the diff fail to log in. The diff only reads the
# project: retry it once, the new attempt initialises the role again.
#
# The shadow database also needs several images from public.ecr.aws, which
# limits anonymous pulls ("toomanyrequests: Rate exceeded") and makes the diff
# fail. That limit lifts with time and the images already pulled are kept:
# only then, wait longer (30s, 60s, 90s) and retry up to three times.
#
# The CLI error may quote SQL or object names of the remote project: only
# print the exit code, and a fixed hint when the login failed or the registry
# refused a pull.
attempt=1
while true; do
  if supabase db diff --linked --schema public -o "$drift" >/dev/null 2>"$log"; then
    status=0
    break
  else
    status=$?
  fi
  login_failed=false
  if grep -qiE 'password authentication failed|SASL auth' "$log"; then
    login_failed=true
  fi
  rate_limited=false
  attempts=2
  delay=15
  if grep -qiE 'toomanyrequests|rate exceeded' "$log"; then
    rate_limited=true
    attempts=4
    delay=$((attempt * 30))
  fi
  if [[ $attempt -ge $attempts ]]; then
    break
  fi
  echo "::warning::supabase db diff failed on $environment (attempt $attempt/$attempts, exit code $status, login failed: $login_failed, image registry rate limit: $rate_limited), retrying in ${delay}s."
  sleep "$delay"
  attempt=$((attempt + 1))
done
if [[ $status -ne 0 ]]; then
  if [[ $rate_limited == true ]]; then
    echo "::error::The image registry (public.ecr.aws) refused a pull needed by supabase db diff: too many requests. $environment was not compared, this is not a drift. Re-run the job in a few minutes."
    exit 1
  fi
  if [[ $login_failed == true && -n "${SUPABASE_DB_PASSWORD:-}" ]]; then
    echo "::error::supabase db diff could not log in to $environment: check its database password secret (see docs/supabase-migrations.md)."
  elif [[ $login_failed == true ]]; then
    echo "::error::supabase db diff could not log in to $environment: set its database password secret, or run no 'supabase ... --linked' command on this project while a deploy runs (see docs/supabase-migrations.md)."
  fi
  echo "::error::supabase db diff failed on $environment (exit code $status). Run 'supabase db diff --linked --schema public' locally for details."
  exit 1
fi

if [[ -s "$drift" ]]; then
  echo "::error::Schema drift on $environment: the remote schema differs from the migrations. Run 'supabase db diff --linked --schema public' locally (see docs/supabase-migrations.md)."
  exit 1
fi

echo "No drift on $environment"
