#!/bin/sh
# Certbot sidecar entrypoint.
#
#   1. On first boot: bootstrap a self-signed pair so nginx can start, then
#      request a real cert via the webroot challenge.
#   2. Loop: try to renew every 12h. Certbot only renews when the cert is
#      <30d from expiry, so this is cheap.
#
# Required env:
#   DOMAIN              - apex domain to issue for (e.g. api.nagaw.com)
#   LETSENCRYPT_EMAIL   - contact email for expiry notices
#   LETSENCRYPT_STAGING - "1" to use the LE staging environment (no rate limits)

set -eu

: "${DOMAIN:?DOMAIN must be set}"
: "${LETSENCRYPT_EMAIL:?LETSENCRYPT_EMAIL must be set}"

LIVE_DIR="/etc/letsencrypt/live/${DOMAIN}"
WEBROOT="/var/www/certbot"
DHPARAM="/etc/letsencrypt/ssl-dhparams.pem"

mkdir -p "$WEBROOT"

# Self-signed bootstrap so nginx can serve :443 before the real cert exists.
if [ ! -f "${LIVE_DIR}/fullchain.pem" ]; then
  echo "[certbot] Bootstrapping self-signed cert for ${DOMAIN}"
  mkdir -p "${LIVE_DIR}"
  apk add --no-cache openssl >/dev/null 2>&1 || true
  openssl req -x509 -nodes -newkey rsa:2048 \
    -days 1 \
    -keyout "${LIVE_DIR}/privkey.pem" \
    -out "${LIVE_DIR}/fullchain.pem" \
    -subj "/CN=${DOMAIN}" >/dev/null 2>&1
  cp "${LIVE_DIR}/fullchain.pem" "${LIVE_DIR}/chain.pem"
fi

# Standard DH params (Mozilla intermediate). Generated once.
if [ ! -f "${DHPARAM}" ]; then
  echo "[certbot] Generating dhparam (this takes a minute)"
  openssl dhparam -out "${DHPARAM}" 2048 >/dev/null 2>&1 || true
fi

STAGING_FLAG=""
if [ "${LETSENCRYPT_STAGING:-0}" = "1" ]; then
  STAGING_FLAG="--staging"
fi

# Initial issuance: only run if we still have the bootstrap (self-signed) cert.
# Detect by serial issuer == subject (self-signed).
if openssl x509 -in "${LIVE_DIR}/fullchain.pem" -noout -issuer -subject 2>/dev/null \
  | awk 'BEGIN{ok=0} /issuer=/{i=$0} /subject=/{s=$0} END{exit (i==gensub("subject","issuer",1,s))?0:1}' \
  >/dev/null 2>&1; then
  echo "[certbot] Requesting initial certificate for ${DOMAIN}"
  certbot certonly \
    --webroot -w "${WEBROOT}" \
    --non-interactive --agree-tos \
    --email "${LETSENCRYPT_EMAIL}" \
    -d "${DOMAIN}" \
    --keep-until-expiring \
    ${STAGING_FLAG} || echo "[certbot] Initial issuance failed; will retry on renewal loop"
fi

echo "[certbot] Entering renewal loop (every 12h)"
trap 'echo "[certbot] Shutting down"; exit 0' TERM INT
while :; do
  certbot renew --webroot -w "${WEBROOT}" --non-interactive --quiet || true
  sleep 12h &
  wait $!
done
