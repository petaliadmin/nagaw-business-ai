#!/bin/bash
set -euo pipefail

APP_DIR="${APP_DIR:-/opt/nagaw}"
COMPOSE_FILE="$APP_DIR/docker-compose.yml"
COMPOSE_PROD="$APP_DIR/docker-compose.prod.yml"
HEALTH_URL="http://localhost:3000/health"
HEALTH_RETRIES=30
HEALTH_INTERVAL=5

log() { echo "[$(date '+%Y-%m-%d %H:%M:%S')] $*"; }
die() { log "ERROR: $*" >&2; exit 1; }

# Load env
[ -f "$APP_DIR/.env" ] || die ".env file not found at $APP_DIR/.env"
set -a && source "$APP_DIR/.env" && set +a

IMAGE_TAG="${IMAGE_TAG:-latest}"
export IMAGE_TAG

log "Starting deployment (tag: $IMAGE_TAG)..."

cd "$APP_DIR"

# Pull latest images
log "Pulling images..."
docker compose -f "$COMPOSE_FILE" -f "$COMPOSE_PROD" pull

# Store current container ID for rollback
CURRENT_ID=$(docker compose -f "$COMPOSE_FILE" -f "$COMPOSE_PROD" ps -q backend 2>/dev/null || true)

# Deploy
log "Deploying..."
docker compose -f "$COMPOSE_FILE" -f "$COMPOSE_PROD" up -d --remove-orphans

# Health check
log "Waiting for health check..."
for i in $(seq 1 $HEALTH_RETRIES); do
    if curl -sf "$HEALTH_URL" > /dev/null 2>&1; then
        log "Health check passed."
        break
    fi
    if [ "$i" -eq "$HEALTH_RETRIES" ]; then
        log "Health check failed after ${HEALTH_RETRIES} attempts. Rolling back..."
        rollback
        die "Deployment failed - rolled back."
    fi
    sleep "$HEALTH_INTERVAL"
done

# Cleanup old images
docker image prune -f

log "Deployment successful (tag: $IMAGE_TAG)"

rollback() {
    log "Rolling back..."
    if [ -n "$CURRENT_ID" ]; then
        docker compose -f "$COMPOSE_FILE" -f "$COMPOSE_PROD" stop backend
        docker start "$CURRENT_ID" || true
    fi
}
