#!/bin/bash
set -euo pipefail

certbot renew --quiet

if [ $? -eq 0 ]; then
    DOMAIN="${DOMAIN:?DOMAIN env var required}"
    SRC="/etc/letsencrypt/live/$DOMAIN"
    DEST="$(dirname "$0")/certs"
    cp "$SRC/fullchain.pem" "$DEST/fullchain.pem"
    cp "$SRC/privkey.pem" "$DEST/privkey.pem"
    docker compose exec nginx nginx -s reload
    echo "SSL renewed and nginx reloaded."
fi
