#!/bin/sh
# Démarre Radicale, puis crée le calendrier inscriptible s'il n'existe pas.
set -eu

USER_NAME="${RADICALE_USER:-agenda}"
PASSWORD="${RADICALE_PASSWORD:-}"

if [ -z "$PASSWORD" ]; then
  echo "RADICALE_PASSWORD manquant" >&2
  exit 1
fi

mkdir -p /data
printf '%s:%s\n' "$USER_NAME" "$PASSWORD" > /data/users
chmod 640 /data/users

docker-entrypoint.sh /venv/bin/radicale --config /config/config &
child=$!

trap 'kill -TERM "$child" 2>/dev/null || true; wait "$child"' TERM INT

ready=0
i=0
while [ "$i" -lt 30 ]; do
  if kill -0 "$child" 2>/dev/null; then
    code=$(curl -s -o /dev/null -w '%{http_code}' -u "$USER_NAME:$PASSWORD" http://127.0.0.1:5232/ || true)
    if [ "$code" != "000" ] && [ -n "$code" ]; then
      ready=1
      break
    fi
  else
    echo "Radicale s'est arrêté avant d'être prêt" >&2
    wait "$child"
    exit 1
  fi
  i=$((i + 1))
  sleep 1
done

if [ "$ready" -eq 1 ]; then
  body=$(cat <<'EOF'
<?xml version="1.0" encoding="UTF-8" ?>
<D:mkcol xmlns:D="DAV:" xmlns:C="urn:ietf:params:xml:ns:caldav">
  <D:set>
    <D:prop>
      <D:resourcetype>
        <D:collection/>
        <C:calendar/>
      </D:resourcetype>
      <D:displayname>Rendez-vous</D:displayname>
    </D:prop>
  </D:set>
</D:mkcol>
EOF
)
  code=$(curl -s -o /dev/null -w '%{http_code}' -u "$USER_NAME:$PASSWORD" \
    -X MKCOL \
    -H 'Content-Type: application/xml; charset=utf-8' \
    --data "$body" \
    "http://127.0.0.1:5232/${USER_NAME}/rdv/" || true)
  echo "Calendrier ${USER_NAME}/rdv : HTTP ${code}"
else
  echo "Radicale n'a pas répondu, calendrier non créé" >&2
fi

wait "$child"
