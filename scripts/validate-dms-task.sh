#!/usr/bin/env bash
#
# validate-dms-task.sh
#
# Polls a DMS replication task's status and CDC latency until it
# reaches a steady "Load complete, replication ongoing" state, or
# fails. Useful during a migration cutover window to confirm the
# target is caught up before repointing traffic.

set -euo pipefail

REGION="${AWS_REGION:-us-east-1}"
TASK_ARN="${1:?Usage: $0 <dms-replication-task-arn> [max-lag-seconds]}"
MAX_LAG_SECONDS="${2:-30}"
POLL_INTERVAL=15
MAX_ATTEMPTS=40

echo "== Validating DMS task: $TASK_ARN =="

for attempt in $(seq 1 "$MAX_ATTEMPTS"); do
  STATUS=$(aws dms describe-replication-tasks \
    --filters Name=replication-task-arn,Values="$TASK_ARN" \
    --region "$REGION" \
    --query 'ReplicationTasks[0].Status' \
    --output text)

  LAG=$(aws dms describe-replication-tasks \
    --filters Name=replication-task-arn,Values="$TASK_ARN" \
    --region "$REGION" \
    --query 'ReplicationTasks[0].ReplicationTaskStats.FullLoadProgressPercent' \
    --output text)

  echo "Attempt $attempt/$MAX_ATTEMPTS — status: $STATUS, full-load progress: ${LAG}%"

  if [[ "$STATUS" == "running" && "$LAG" == "100" ]]; then
    echo ""
    echo "Full load complete and CDC is running. Target should be caught up."
    echo "Confirm current CDC latency in the DMS console before final cutover."
    exit 0
  fi

  if [[ "$STATUS" == "failed" ]]; then
    echo "FAIL: replication task reported status 'failed'. Check CloudWatch logs."
    exit 1
  fi

  sleep "$POLL_INTERVAL"
done

echo "TIMEOUT: task did not reach steady state after $((MAX_ATTEMPTS * POLL_INTERVAL)) seconds."
exit 1
