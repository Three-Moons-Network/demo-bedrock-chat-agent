#!/usr/bin/env bash
###############################################################################
# deploy.sh — Force a new deployment of the ECS service
#
# Usage:
#   ./scripts/deploy.sh
#
# Forces ECS to pull the latest image from ECR and roll out new tasks.
#
# Environment variables:
#   AWS_PROFILE  — AWS CLI profile (default: "default")
#   AWS_REGION   — AWS region (default: "us-east-2")
#   ECS_CLUSTER  — ECS cluster name (required)
#   ECS_SERVICE  — ECS service name (required)
###############################################################################

set -euo pipefail

AWS_PROFILE="${AWS_PROFILE:-default}"
AWS_REGION="${AWS_REGION:-us-east-2}"
CLUSTER="${ECS_CLUSTER:?ERROR: Set ECS_CLUSTER environment variable}"
SERVICE="${ECS_SERVICE:?ERROR: Set ECS_SERVICE environment variable}"

echo "============================================="
echo " Deploy — Bedrock Chat Agent"
echo " Cluster : ${CLUSTER}"
echo " Service : ${SERVICE}"
echo " Region  : ${AWS_REGION}"
echo "============================================="
echo

echo ">>> Forcing new deployment..."
aws ecs update-service \
  --cluster "${CLUSTER}" \
  --service "${SERVICE}" \
  --force-new-deployment \
  --region "${AWS_REGION}" \
  --profile "${AWS_PROFILE}" \
  --no-cli-pager

echo
echo ">>> Waiting for service to stabilize..."
aws ecs wait services-stable \
  --cluster "${CLUSTER}" \
  --services "${SERVICE}" \
  --region "${AWS_REGION}" \
  --profile "${AWS_PROFILE}"

echo
echo "============================================="
echo " Deployment complete!"
echo "============================================="
