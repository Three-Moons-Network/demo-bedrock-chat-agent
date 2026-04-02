###############################################################################
# deploy.ps1 — Force new ECS deployment (PowerShell)
#
# Usage (from the repo root in PowerShell):
#   .\scripts\deploy.ps1
#
# Environment variables:
#   AWS_PROFILE   — AWS CLI profile (default: "default")
#   AWS_REGION    — AWS region (default: "us-east-2")
#   ECS_CLUSTER   — ECS cluster name (required)
#   ECS_SERVICE   — ECS service name (required)
###############################################################################

$ErrorActionPreference = "Stop"

$AwsProfile = if ($env:AWS_PROFILE) { $env:AWS_PROFILE } else { "default" }
$AwsRegion  = if ($env:AWS_REGION)  { $env:AWS_REGION }  else { "us-east-2" }
$Cluster    = $env:ECS_CLUSTER
$Service    = $env:ECS_SERVICE

if (-not $Cluster -or -not $Service) {
    Write-Error "ERROR: Set ECS_CLUSTER and ECS_SERVICE environment variables."
    exit 1
}

Write-Host "============================================="
Write-Host " Deploy - Bedrock Chat Agent"
Write-Host " Cluster : $Cluster"
Write-Host " Service : $Service"
Write-Host " Region  : $AwsRegion"
Write-Host "============================================="
Write-Host ""

Write-Host ">>> Setting desired count to 1 and forcing new deployment..."
aws ecs update-service `
    --cluster $Cluster `
    --service $Service `
    --desired-count 1 `
    --force-new-deployment `
    --region $AwsRegion `
    --profile $AwsProfile `
    --no-cli-pager
if ($LASTEXITCODE -ne 0) { throw "ECS update-service failed" }

Write-Host ""
Write-Host ">>> Waiting for service to stabilize..."
aws ecs wait services-stable `
    --cluster $Cluster `
    --services $Service `
    --region $AwsRegion `
    --profile $AwsProfile
if ($LASTEXITCODE -ne 0) { throw "Service did not stabilize" }

Write-Host ""
Write-Host "============================================="
Write-Host " Deployment complete!"
Write-Host "============================================="
