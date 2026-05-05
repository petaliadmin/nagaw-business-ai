#!/bin/bash
set -euo pipefail

APP_DIR="${APP_DIR:-/opt/nagaw}"
ROLLBACK_TAG="${1:?Usage: $0 <image-tag>}"

log() { echo "[$(date '+%Y-%m-%d %H:%M:%S')] $*"; }

set -a && source "$APP_DIR/.env" && set +a

cd "$APP_DIR"

log "Rolling back to tag: $ROLLBACK_TAG"
IMAGE_TAG="$ROLLBACK_TAG" docker compose \
    -f docker-compose.yml \
    -f docker-compose.prod.yml \
    up -d backend

sleep 5

if curl -sf "http://localhost:3000/health" > /dev/null 2>&1; then
    log "Rollback successful."
else
    log "Rollback health check failed!"
    exit 1
fi
