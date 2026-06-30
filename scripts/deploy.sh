#!/usr/bin/env bash
###############################################################################
# deploy.sh — Force a new deployment of the ECS service
#
# Usage:
#   ./scripts/deploy.sh
#
# Forces ECS to pull the latest image from ECR and roll out new tasks.
###############################################################################

set -euo pipefail

AWS_PROFILE="${AWS_PROFILE:-three-moons}"
AWS_REGION="${AWS_REGION:-us-east-2}"
CLUSTER="3mn-chat-dev"
SERVICE="3mn-chat-dev"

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
echo " Get the ALB URL with:"
echo "   cd ../../consulting/three-moons-infra/environments/dev"
echo "   terraform output chat_agent_url"
echo "============================================="
