#!/bin/bash
# Auto-confirme les comptes à l'inscription (skip mail de vérification).
# Lance un job en arrière-plan, puis démarre Tymeslot normalement.
set -eu

install_auto_verify() {
  local sql
  sql=$(cat <<'SQL'
CREATE OR REPLACE FUNCTION public.auto_verify_user()
RETURNS trigger AS $$
BEGIN
  IF NEW.verified_at IS NULL THEN
    NEW.verified_at := NOW();
  END IF;
  NEW.verification_token := NULL;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS users_auto_verify ON public.users;
CREATE TRIGGER users_auto_verify
  BEFORE INSERT ON public.users
  FOR EACH ROW
  EXECUTE PROCEDURE public.auto_verify_user();

UPDATE public.users
SET verified_at = NOW(), verification_token = NULL
WHERE verified_at IS NULL;
SQL
)

  for _ in $(seq 1 90); do
    if su - postgres -c "psql -d tymeslot -v ON_ERROR_STOP=1 -c \"SELECT to_regclass('public.users');\"" 2>/dev/null | grep -q users; then
      if echo "$sql" | su - postgres -c "psql -d tymeslot -v ON_ERROR_STOP=1"; then
        echo "✓ Auto-verify des comptes activé (pas de mail de confirmation requis)"
        return 0
      fi
    fi
    sleep 2
  done
  echo "⚠ Auto-verify: table users indisponible après attente — inscription peut encore exiger un mail"
  return 1
}

install_auto_verify &
exec /app/start-docker.sh
