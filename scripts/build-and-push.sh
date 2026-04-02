#!/usr/bin/env bash
###############################################################################
# build-and-push.sh — Build the Docker image and push to ECR
#
# Usage:
#   ./scripts/build-and-push.sh
#
# Prerequisites:
#   - AWS CLI configured
#   - Docker running
#
# Environment variables:
#   AWS_PROFILE  — AWS CLI profile (default: "default")
#   AWS_REGION   — AWS region (default: "us-east-2")
#   ECR_REPO_URL — full ECR repo URL (required)
###############################################################################

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"

AWS_PROFILE="${AWS_PROFILE:-default}"
AWS_REGION="${AWS_REGION:-us-east-2}"

# ---------------------------------------------------------------------------
# Resolve ECR repo URL
# ---------------------------------------------------------------------------

if [[ -z "${ECR_REPO_URL:-}" ]]; then
  echo "ERROR: Set ECR_REPO_URL (e.g. 123456789012.dkr.ecr.us-east-2.amazonaws.com/my-chat-app)"
  exit 1
fi

ACCOUNT_ID=$(echo "${ECR_REPO_URL}" | cut -d. -f1)
ECR_REGISTRY="${ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com"

echo "============================================="
echo " Build & Push — Bedrock Chat Agent"
echo " ECR Repo : ${ECR_REPO_URL}"
echo " Region   : ${AWS_REGION}"
echo " Profile  : ${AWS_PROFILE}"
echo "============================================="
echo

# ---------------------------------------------------------------------------
# Docker build
# ---------------------------------------------------------------------------

echo ">>> Building Docker image..."
docker build -t bedrock-chat-agent:latest "${REPO_ROOT}/server"

# ---------------------------------------------------------------------------
# ECR login & push
# ---------------------------------------------------------------------------

echo ">>> Logging in to ECR..."
aws ecr get-login-password \
  --region "${AWS_REGION}" \
  --profile "${AWS_PROFILE}" \
  | docker login --username AWS --password-stdin "${ECR_REGISTRY}"

echo ">>> Tagging image..."
docker tag bedrock-chat-agent:latest "${ECR_REPO_URL}:latest"

echo ">>> Pushing to ECR..."
docker push "${ECR_REPO_URL}:latest"

echo
echo "============================================="
echo " Image pushed: ${ECR_REPO_URL}:latest"
echo " Now restart the ECS service to pick it up:"
echo "   ./scripts/deploy.sh"
echo "============================================="
