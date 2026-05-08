#!/bin/sh
# Nightly MongoDB backup -> S3 (server-side encrypted with KMS).
#
# Required env (validated at boot):
#   MONGO_HOST              - mongo service hostname (default: mongo)
#   MONGO_PORT              - mongo port (default: 27017)
#   MONGO_USER              - admin user
#   MONGO_PASSWORD          - admin password
#   AWS_S3_BUCKET           - destination bucket (e.g. nagaw-backups-prod)
#   AWS_S3_PREFIX           - key prefix (default: mongo)
#   AWS_KMS_KEY_ID          - KMS key id/arn for SSE-KMS
#   AWS_DEFAULT_REGION      - region of the bucket
#   AWS_ACCESS_KEY_ID       - IAM creds (or use IAM role on the host)
#   AWS_SECRET_ACCESS_KEY
#
# Optional:
#   BACKUP_RETENTION_DAYS   - daily retention (default: 30)
#   BACKUP_MONTHLY_KEEP     - monthly snapshots to keep (default: 12)
#   BACKUP_HOUR             - UTC hour to run (default: 02)
#
# Strategy:
#   - Daily mongodump compressed archive -> daily/YYYY-MM-DD.archive.gz
#   - On the 1st of each month, also write monthly/YYYY-MM.archive.gz
#   - All objects written with --sse aws:kms --sse-kms-key-id <id>
#   - Daily prefix pruned beyond BACKUP_RETENTION_DAYS
#   - Monthly prefix pruned beyond BACKUP_MONTHLY_KEEP

set -eu

: "${MONGO_USER:?MONGO_USER must be set}"
: "${MONGO_PASSWORD:?MONGO_PASSWORD must be set}"
: "${AWS_S3_BUCKET:?AWS_S3_BUCKET must be set}"
: "${AWS_KMS_KEY_ID:?AWS_KMS_KEY_ID must be set}"
: "${AWS_DEFAULT_REGION:?AWS_DEFAULT_REGION must be set}"

MONGO_HOST="${MONGO_HOST:-mongo}"
MONGO_PORT="${MONGO_PORT:-27017}"
S3_PREFIX="${AWS_S3_PREFIX:-mongo}"
RETENTION_DAYS="${BACKUP_RETENTION_DAYS:-30}"
MONTHLY_KEEP="${BACKUP_MONTHLY_KEEP:-12}"
BACKUP_HOUR="${BACKUP_HOUR:-02}"

WORK_DIR="/tmp/backup"
mkdir -p "$WORK_DIR"

run_backup() {
  STAMP="$(date -u +%Y-%m-%d)"
  MONTH="$(date -u +%Y-%m)"
  DAY="$(date -u +%d)"
  ARCHIVE="${WORK_DIR}/${STAMP}.archive.gz"

  echo "[backup] $(date -u +%FT%TZ) Starting mongodump for ${STAMP}"
  mongodump \
    --host "${MONGO_HOST}" --port "${MONGO_PORT}" \
    --username "${MONGO_USER}" --password "${MONGO_PASSWORD}" \
    --authenticationDatabase admin \
    --gzip --archive="${ARCHIVE}" \
    >/dev/null

  SIZE=$(stat -c '%s' "${ARCHIVE}" 2>/dev/null || wc -c <"${ARCHIVE}")
  echo "[backup] dump complete: ${SIZE} bytes -> ${ARCHIVE}"

  DAILY_KEY="s3://${AWS_S3_BUCKET}/${S3_PREFIX}/daily/${STAMP}.archive.gz"
  aws s3 cp "${ARCHIVE}" "${DAILY_KEY}" \
    --sse aws:kms --sse-kms-key-id "${AWS_KMS_KEY_ID}" \
    --only-show-errors
  echo "[backup] uploaded ${DAILY_KEY}"

  if [ "${DAY}" = "01" ]; then
    MONTHLY_KEY="s3://${AWS_S3_BUCKET}/${S3_PREFIX}/monthly/${MONTH}.archive.gz"
    aws s3 cp "${ARCHIVE}" "${MONTHLY_KEY}" \
      --sse aws:kms --sse-kms-key-id "${AWS_KMS_KEY_ID}" \
      --only-show-errors
    echo "[backup] uploaded monthly snapshot ${MONTHLY_KEY}"
  fi

  rm -f "${ARCHIVE}"

  prune_daily
  prune_monthly
}

# Delete daily backups older than RETENTION_DAYS.
prune_daily() {
  CUTOFF=$(date -u -d "${RETENTION_DAYS} days ago" +%Y-%m-%d 2>/dev/null \
    || python3 -c "import datetime,os; print((datetime.datetime.utcnow()-datetime.timedelta(days=int(os.environ['RETENTION_DAYS']))).date())")
  aws s3 ls "s3://${AWS_S3_BUCKET}/${S3_PREFIX}/daily/" \
    | awk '{print $4}' \
    | while read -r KEY; do
        [ -z "${KEY}" ] && continue
        DATE_PART=$(echo "${KEY}" | cut -d'.' -f1)
        if [ "${DATE_PART}" \< "${CUTOFF}" ]; then
          echo "[backup] pruning daily ${KEY}"
          aws s3 rm "s3://${AWS_S3_BUCKET}/${S3_PREFIX}/daily/${KEY}" --only-show-errors
        fi
      done
}

# Keep only the most recent BACKUP_MONTHLY_KEEP monthly snapshots.
prune_monthly() {
  aws s3 ls "s3://${AWS_S3_BUCKET}/${S3_PREFIX}/monthly/" \
    | awk '{print $4}' \
    | sort -r \
    | awk -v keep="${MONTHLY_KEEP}" 'NR>keep' \
    | while read -r KEY; do
        [ -z "${KEY}" ] && continue
        echo "[backup] pruning monthly ${KEY}"
        aws s3 rm "s3://${AWS_S3_BUCKET}/${S3_PREFIX}/monthly/${KEY}" --only-show-errors
      done
}

# If invoked with `now`, run once and exit (manual / cron host trigger).
if [ "${1:-}" = "now" ]; then
  run_backup
  exit 0
fi

# Otherwise: long-running sidecar mode. Sleep until next BACKUP_HOUR UTC.
echo "[backup] sidecar started; daily backup hour=${BACKUP_HOUR}Z, retention=${RETENTION_DAYS}d, monthly keep=${MONTHLY_KEEP}"
trap 'echo "[backup] shutting down"; exit 0' TERM INT
while :; do
  NOW_HOUR=$(date -u +%H)
  if [ "${NOW_HOUR}" = "${BACKUP_HOUR}" ]; then
    if run_backup; then
      :
    else
      echo "[backup] run failed; will retry tomorrow" >&2
    fi
    # Sleep through the rest of the hour so we don't double-run.
    sleep 3600 &
    wait $!
  else
    # Re-check hourly.
    sleep 600 &
    wait $!
  fi
done
