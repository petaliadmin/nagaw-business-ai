#!/bin/bash
set -euo pipefail

DOMAIN="${1:?Usage: $0 <domain> <email>}"
EMAIL="${2:?Usage: $0 <domain> <email>}"
CERTS_DIR="$(dirname "$0")/certs"

mkdir -p "$CERTS_DIR"

# Install certbot if not present
if ! command -v certbot &>/dev/null; then
    apt-get update -qq
    apt-get install -y certbot
fi

# Stop nginx temporarily for standalone challenge
docker compose stop nginx 2>/dev/null || true

certbot certonly \
    --standalone \
    --non-interactive \
    --agree-tos \
    --email "$EMAIL" \
    -d "$DOMAIN" \
    --cert-path "$CERTS_DIR/cert.pem" \
    --key-path "$CERTS_DIR/privkey.pem" \
    --fullchain-path "$CERTS_DIR/fullchain.pem" \
    --chain-path "$CERTS_DIR/chain.pem"

# Restart nginx
docker compose start nginx 2>/dev/null || true

# Setup auto-renewal cron
CRON_CMD="0 3 * * * certbot renew --quiet --post-hook 'docker compose restart nginx'"
(crontab -l 2>/dev/null | grep -v certbot; echo "$CRON_CMD") | crontab -

echo "SSL certificate issued for $DOMAIN"
echo "Auto-renewal configured."
