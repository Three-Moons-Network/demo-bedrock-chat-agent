###############################################################################
# build-and-push.ps1 — Build the Docker image and push to ECR (PowerShell)
#
# Usage (from the repo root in PowerShell):
#   .\scripts\build-and-push.ps1
#
# Prerequisites:
#   - AWS CLI installed in PowerShell
#   - Docker Desktop running
#
# Environment variables:
#   AWS_PROFILE  — AWS CLI profile (default: "default")
#   AWS_REGION   — AWS region (default: "us-east-2")
#   ECR_REPO_URL — full ECR repo URL (required)
###############################################################################

$ErrorActionPreference = "Stop"

$ScriptDir = $PSScriptRoot
$RepoRoot  = Split-Path -Parent $ScriptDir

$AwsProfile = if ($env:AWS_PROFILE) { $env:AWS_PROFILE } else { "default" }
$AwsRegion  = if ($env:AWS_REGION)  { $env:AWS_REGION }  else { "us-east-2" }

# ---------------------------------------------------------------------------
# Resolve ECR repo URL
# ---------------------------------------------------------------------------

$EcrRepoUrl = $env:ECR_REPO_URL
if (-not $EcrRepoUrl) {
    Write-Error "ERROR: Set ECR_REPO_URL (e.g. 123456789012.dkr.ecr.us-east-2.amazonaws.com/my-chat-app)"
    exit 1
}

$AccountId   = ($EcrRepoUrl -split '\.')[0]
$EcrRegistry = "$AccountId.dkr.ecr.$AwsRegion.amazonaws.com"

Write-Host "============================================="
Write-Host " Build & Push - Bedrock Chat Agent"
Write-Host " ECR Repo : $EcrRepoUrl"
Write-Host " Region   : $AwsRegion"
Write-Host " Profile  : $AwsProfile"
Write-Host "============================================="
Write-Host ""

# ---------------------------------------------------------------------------
# Docker build
# ---------------------------------------------------------------------------

Write-Host ">>> Building Docker image..."
docker build -t bedrock-chat-agent:latest "$RepoRoot\server"
if ($LASTEXITCODE -ne 0) { throw "Docker build failed" }

# ---------------------------------------------------------------------------
# ECR login & push
# ---------------------------------------------------------------------------

Write-Host ">>> Logging in to ECR..."
$password = aws ecr get-login-password --region $AwsRegion --profile $AwsProfile
if ($LASTEXITCODE -ne 0) { throw "ECR get-login-password failed" }
$password | docker login --username AWS --password-stdin $EcrRegistry
if ($LASTEXITCODE -ne 0) { throw "ECR login failed" }

Write-Host ">>> Tagging image..."
docker tag bedrock-chat-agent:latest "${EcrRepoUrl}:latest"

Write-Host ">>> Pushing to ECR..."
docker push "${EcrRepoUrl}:latest"
if ($LASTEXITCODE -ne 0) { throw "Docker push failed" }

Write-Host ""
Write-Host "============================================="
Write-Host " Image pushed: ${EcrRepoUrl}:latest"
Write-Host " Now restart the ECS service:"
Write-Host "   .\scripts\deploy.ps1"
Write-Host "============================================="
