###############################################################################
# deploy.ps1 — Force new ECS deployment (PowerShell)
#
# Usage (from the repo root in PowerShell):
#   .\scripts\deploy.ps1
###############################################################################

$ErrorActionPreference = "Stop"

$AwsProfile = if ($env:AWS_PROFILE) { $env:AWS_PROFILE } else { "three-moons" }
$AwsRegion  = if ($env:AWS_REGION)  { $env:AWS_REGION }  else { "us-east-2" }
$Cluster    = "3mn-chat-dev"
$Service    = "3mn-chat-dev"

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
Write-Host " Chat agent URL:"

$AlbDns = aws elbv2 describe-load-balancers `
    --names "3mn-chat-dev" `
    --region $AwsRegion `
    --profile $AwsProfile `
    --query "LoadBalancers[0].DNSName" `
    --output text
Write-Host "   http://$AlbDns"
Write-Host "============================================="
