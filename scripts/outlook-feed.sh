#!/bin/sh
# Sert le calendrier des rendez-vous en ICS, pour un abonnement Outlook.
set -eu

if [ -z "${RADICALE_PASSWORD:-}" ] || [ -z "${OUTLOOK_FEED_TOKEN:-}" ]; then
  echo "RADICALE_PASSWORD et OUTLOOK_FEED_TOKEN sont requis" >&2
  exit 1
fi

basic=$(printf '%s' "agenda:${RADICALE_PASSWORD}" | base64 | tr -d '\n')
rm -f /etc/nginx/conf.d/default.conf

cat > /etc/nginx/conf.d/feed.conf <<EOF
server {
    listen 8080;
    server_name _;

    location / {
        # Le chemin public (/calendrier/<jeton>.ics) ne doit pas être
        # recollé après /agenda/rdv/, sinon Radicale répond 403.
        rewrite ^ /agenda/rdv/ break;
        proxy_pass http://radicale:5232;
        proxy_http_version 1.1;
        proxy_set_header Authorization "Basic ${basic}";
        proxy_set_header Accept "text/calendar";
        proxy_hide_header Content-Disposition;
        proxy_hide_header WWW-Authenticate;
        proxy_hide_header Content-Type;
        add_header Content-Type "text/calendar; charset=utf-8" always;
        add_header Cache-Control "no-cache" always;
    }
}
EOF

exec nginx -g 'daemon off;'
