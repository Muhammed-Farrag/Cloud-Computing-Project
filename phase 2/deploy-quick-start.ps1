# Quick AWS Deployment Script
# Run this from: Cloud-Computing-Project\phase 2\

Write-Host "`n========================================" -ForegroundColor Cyan
Write-Host "Cloud Learning Platform - AWS Deployment" -ForegroundColor Cyan
Write-Host "========================================`n" -ForegroundColor Cyan

# Configuration
$keyPath = "..\..\cloud-key.pem"
$bastionIP = "100.48.215.208"
$awsAccount = "526275945875"
$awsRegion = "us-east-1"

Write-Host "Instance Allocation:" -ForegroundColor Yellow
Write-Host "  Web App: flora-all-in-one (10.0.1.27) - Public: $bastionIP"
Write-Host "  Container 1: 10.0.10.22 (TTS, STT)"
Write-Host "  Container 2: 10.0.11.182 (Chat, Document Reader)"
Write-Host "  Container 3: 10.0.10.26 (Quiz)"
Write-Host "  Kafka Cluster: 10.0.30.214, 10.0.31.147, 10.0.30.38"
Write-Host "  Zookeeper Cluster: 10.0.30.77, 10.0.31.244, 10.0.30.181`n"

Write-Host "Next Steps:" -ForegroundColor Green
Write-Host "============`n"

Write-Host "1. Build and push Docker images to ECR:" -ForegroundColor Cyan
Write-Host "   Run: .\build-and-push-images.ps1`n"

Write-Host "2. Deploy infrastructure (Zookeeper + Kafka):" -ForegroundColor Cyan
Write-Host "   See: AWS_DEPLOYMENT_GUIDE.md (Phase 2 & 3)`n"

Write-Host "3. Deploy microservices:" -ForegroundColor Cyan
Write-Host "   See: AWS_DEPLOYMENT_GUIDE.md (Phase 4)`n"

Write-Host "4. Deploy web application:" -ForegroundColor Cyan
Write-Host "   See: AWS_DEPLOYMENT_GUIDE.md (Phase 5)`n"

Write-Host "5. Access your application:" -ForegroundColor Cyan
Write-Host "   http://$bastionIP:5000`n"

Write-Host "Quick Commands:" -ForegroundColor Yellow
Write-Host "===============`n"
Write-Host "SSH to bastion:"
Write-Host "  ssh -i $keyPath ubuntu@$bastionIP`n"

Write-Host "Full deployment guide:"
Write-Host "  See AWS_DEPLOYMENT_GUIDE.md in project root`n"

Write-Host "========================================`n" -ForegroundColor Cyan
