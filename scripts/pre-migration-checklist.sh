#!/usr/bin/env bash
#
# pre-migration-checklist.sh
#
# Runs a set of sanity checks before kicking off a DMS-based migration.
# Exits non-zero on the first failed check so it can be wired into CI.

set -euo pipefail

REGION="${AWS_REGION:-us-east-1}"

echo "== Pre-migration checklist =="

echo "[1/5] Checking AWS CLI credentials..."
aws sts get-caller-identity --region "$REGION" > /dev/null
echo "  OK"

echo "[2/5] Checking DMS replication instance status..."
INSTANCE_ID="${1:?Usage: $0 <dms-replication-instance-id>}"
STATUS=$(aws dms describe-replication-instances \
  --filters Name=replication-instance-id,Values="$INSTANCE_ID" \
  --region "$REGION" \
  --query 'ReplicationInstances[0].ReplicationInstanceStatus' \
  --output text)

if [[ "$STATUS" != "available" ]]; then
  echo "  FAIL: replication instance status is '$STATUS', expected 'available'"
  exit 1
fi
echo "  OK ($STATUS)"

echo "[3/5] Checking target RDS instance is reachable..."
TARGET_DB_ID="${2:?Usage: $0 <dms-replication-instance-id> <target-db-identifier>}"
DB_STATUS=$(aws rds describe-db-instances \
  --db-instance-identifier "$TARGET_DB_ID" \
  --region "$REGION" \
  --query 'DBInstances[0].DBInstanceStatus' \
  --output text)

if [[ "$DB_STATUS" != "available" ]]; then
  echo "  FAIL: target RDS status is '$DB_STATUS', expected 'available'"
  exit 1
fi
echo "  OK ($DB_STATUS)"

echo "[4/5] Reminder: confirm source DB read-replica lag is minimal before cutover."
echo "[5/5] Reminder: confirm rollback plan (DNS TTL, ability to repoint to source) is documented."

echo ""
echo "All automated checks passed. Review the two manual reminders above before starting the DMS task."
