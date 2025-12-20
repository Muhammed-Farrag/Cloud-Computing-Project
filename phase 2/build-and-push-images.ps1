# Build and Push Docker Images to ECR
# Run this from: Cloud-Computing-Project\phase 2\

param(
    [string]$AwsAccount = "526275945875",
    [string]$AwsRegion = "us-east-1"
)

$ErrorActionPreference = "Stop"
$ecrRegistry = "$AwsAccount.dkr.ecr.$AwsRegion.amazonaws.com"

Write-Host "`n========================================" -ForegroundColor Cyan
Write-Host "Building and Pushing Docker Images to ECR" -ForegroundColor Cyan
Write-Host "========================================`n" -ForegroundColor Cyan

# Step 1: Create ECR Repositories
Write-Host "Step 1: Creating ECR Repositories..." -ForegroundColor Yellow
$services = @("tts-service", "stt-service", "chat-service", "document-reader", "quiz-service", "web-app")

foreach ($service in $services) {
    Write-Host "  Creating cloud-learning-$service..." -ForegroundColor Gray
    aws ecr create-repository --repository-name "cloud-learning-$service" --region $AwsRegion 2>$null
    if ($LASTEXITCODE -eq 0) {
        Write-Host "  ✓ Created/Already exists" -ForegroundColor Green
    }
}
Write-Host ""

# Step 2: Login to ECR
Write-Host "Step 2: Logging into ECR..." -ForegroundColor Yellow
aws ecr get-login-password --region $AwsRegion | docker login --username AWS --password-stdin $ecrRegistry
if ($LASTEXITCODE -ne 0) {
    Write-Host "ERROR: Failed to login to ECR" -ForegroundColor Red
    exit 1
}
Write-Host "✓ Logged in successfully`n" -ForegroundColor Green

# Step 3: Build and Push Images
Write-Host "Step 3: Building and pushing images..." -ForegroundColor Yellow
Write-Host ""

# TTS Service
Write-Host "[1/6] Building TTS Service..." -ForegroundColor Cyan
docker build -t "$ecrRegistry/cloud-learning-tts-service:latest" -f Dockerfile.tts .
if ($LASTEXITCODE -eq 0) {
    Write-Host "  Pushing to ECR..." -ForegroundColor Gray
    docker push "$ecrRegistry/cloud-learning-tts-service:latest"
    Write-Host "  ✓ TTS Service pushed`n" -ForegroundColor Green
}

# STT Service
Write-Host "[2/6] Building STT Service..." -ForegroundColor Cyan
docker build -t "$ecrRegistry/cloud-learning-stt-service:latest" -f Dockerfile.stt .
if ($LASTEXITCODE -eq 0) {
    Write-Host "  Pushing to ECR..." -ForegroundColor Gray
    docker push "$ecrRegistry/cloud-learning-stt-service:latest"
    Write-Host "  ✓ STT Service pushed`n" -ForegroundColor Green
}

# Chat Service
Write-Host "[3/6] Building Chat Service..." -ForegroundColor Cyan
docker build -t "$ecrRegistry/cloud-learning-chat-service:latest" -f Dockerfile.chat .
if ($LASTEXITCODE -eq 0) {
    Write-Host "  Pushing to ECR..." -ForegroundColor Gray
    docker push "$ecrRegistry/cloud-learning-chat-service:latest"
    Write-Host "  ✓ Chat Service pushed`n" -ForegroundColor Green
}

# Document Reader Service
Write-Host "[4/6] Building Document Reader Service..." -ForegroundColor Cyan
docker build -t "$ecrRegistry/cloud-learning-document-reader:latest" -f Dockerfile.document-reader .
if ($LASTEXITCODE -eq 0) {
    Write-Host "  Pushing to ECR..." -ForegroundColor Gray
    docker push "$ecrRegistry/cloud-learning-document-reader:latest"
    Write-Host "  ✓ Document Reader pushed`n" -ForegroundColor Green
}

# Quiz Service
Write-Host "[5/6] Building Quiz Service..." -ForegroundColor Cyan
docker build -t "$ecrRegistry/cloud-learning-quiz-service:latest" -f Dockerfile.quiz .
if ($LASTEXITCODE -eq 0) {
    Write-Host "  Pushing to ECR..." -ForegroundColor Gray
    docker push "$ecrRegistry/cloud-learning-quiz-service:latest"
    Write-Host "  ✓ Quiz Service pushed`n" -ForegroundColor Green
}

# Web App
Write-Host "[6/6] Building Web App..." -ForegroundColor Cyan
docker build -t "$ecrRegistry/cloud-learning-web-app:latest" web_app
if ($LASTEXITCODE -eq 0) {
    Write-Host "  Pushing to ECR..." -ForegroundColor Gray
    docker push "$ecrRegistry/cloud-learning-web-app:latest"
    Write-Host "  ✓ Web App pushed`n" -ForegroundColor Green
}

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "✓ All images built and pushed to ECR!" -ForegroundColor Green
Write-Host "========================================`n" -ForegroundColor Cyan

Write-Host "Image URIs:" -ForegroundColor Yellow
Write-Host "  TTS:       $ecrRegistry/cloud-learning-tts-service:latest"
Write-Host "  STT:       $ecrRegistry/cloud-learning-stt-service:latest"
Write-Host "  Chat:      $ecrRegistry/cloud-learning-chat-service:latest"
Write-Host "  Doc Reader: $ecrRegistry/cloud-learning-document-reader:latest"
Write-Host "  Quiz:      $ecrRegistry/cloud-learning-quiz-service:latest"
Write-Host "  Web App:   $ecrRegistry/cloud-learning-web-app:latest`n"

Write-Host "Next Step:" -ForegroundColor Green
Write-Host "  Follow AWS_DEPLOYMENT_GUIDE.md to deploy to EC2 instances`n"
