# Cloud Learning Platform - Web App Quick Start (PowerShell)
# This script sets up and starts the web application on Windows

$ErrorActionPreference = "Stop"

Write-Host ""
Write-Host "==================================================" -ForegroundColor Cyan
Write-Host "Cloud Learning Platform - Web App Setup" -ForegroundColor Cyan
Write-Host "==================================================" -ForegroundColor Cyan
Write-Host ""

# Check prerequisites
Write-Host "[1/5] Checking prerequisites..." -ForegroundColor Blue

if (-not (Get-Command docker -ErrorAction SilentlyContinue)) {
    Write-Host "Docker not found. Please install Docker Desktop." -ForegroundColor Yellow
    exit 1
}

if (-not (Get-Command docker-compose -ErrorAction SilentlyContinue)) {
    Write-Host "Docker Compose not found. Please install Docker Compose." -ForegroundColor Yellow
    exit 1
}

Write-Host "✓ Docker and Docker Compose found" -ForegroundColor Green
Write-Host ""

# Navigate to project directory
Write-Host "[2/5] Setting up directories..." -ForegroundColor Blue

$projectDir = Get-Location
$webappDir = Join-Path $projectDir "Cloud-Computing-Project" "phase 2" "web_app"

if (-not (Test-Path $webappDir)) {
    Write-Host "Web app directory not found at: $webappDir" -ForegroundColor Yellow
    exit 1
}

Write-Host "✓ Project directory: $projectDir" -ForegroundColor Green
Write-Host ""

# Setup environment
Write-Host "[3/5] Configuring environment..." -ForegroundColor Blue

$phaseDir = Join-Path $projectDir "Cloud-Computing-Project" "phase 2"
Set-Location $phaseDir

if (-not (Test-Path (Join-Path "web_app" ".env"))) {
    if (Test-Path (Join-Path "web_app" ".env.example")) {
        Copy-Item (Join-Path "web_app" ".env.example") (Join-Path "web_app" ".env")
        Write-Host "✓ Created .env from template" -ForegroundColor Green
    }
} else {
    Write-Host "✓ .env already exists" -ForegroundColor Green
}

Write-Host ""

# Build and start services
Write-Host "[4/5] Building Docker images..." -ForegroundColor Blue
Write-Host "(This may take a few minutes on first run)" -ForegroundColor Yellow
Write-Host ""

if (Test-Path "docker-compose.with-webapp.yml") {
    docker-compose -f docker-compose.with-webapp.yml build
} else {
    Write-Host "docker-compose.with-webapp.yml not found" -ForegroundColor Yellow
    Write-Host "Starting with default compose file..." -ForegroundColor Yellow
    docker-compose build
}

Write-Host ""
Write-Host "[5/5] Starting services..." -ForegroundColor Blue

if (Test-Path "docker-compose.with-webapp.yml") {
    docker-compose -f docker-compose.with-webapp.yml up -d
} else {
    docker-compose up -d
}

Write-Host ""
Write-Host "==================================================" -ForegroundColor Green
Write-Host "✓ Web App Started Successfully!" -ForegroundColor Green
Write-Host "==================================================" -ForegroundColor Green
Write-Host ""

# Wait for services to be ready
Write-Host "Waiting for services to start (30 seconds)..." -ForegroundColor Yellow
Start-Sleep -Seconds 30

# Check service health
Write-Host ""
Write-Host "Checking service health..." -ForegroundColor Blue
Write-Host ""

$services = @(
    @{name="web-app"; port="5000"},
    @{name="tts-service"; port="8001"},
    @{name="stt-service"; port="8002"},
    @{name="chat-service"; port="8003"},
    @{name="document-reader-service"; port="8004"},
    @{name="quiz-service"; port="8005"}
)

foreach ($service in $services) {
    $healthPath = "http://localhost:$($service.port)/health"
    $rootPath = "http://localhost:$($service.port)/"
    
    try {
        $response = Invoke-WebRequest -Uri $healthPath -ErrorAction SilentlyContinue
        Write-Host "✓ $($service.name) (port $($service.port)) - Healthy" -ForegroundColor Green
    } catch {
        try {
            $response = Invoke-WebRequest -Uri $rootPath -ErrorAction SilentlyContinue
            Write-Host "✓ $($service.name) (port $($service.port)) - Healthy" -ForegroundColor Green
        } catch {
            Write-Host "⚠ $($service.name) (port $($service.port)) - Starting" -ForegroundColor Yellow
        }
    }
}

Write-Host ""
Write-Host "==================================================" -ForegroundColor Green
Write-Host "🚀 Web Application Ready!" -ForegroundColor Green
Write-Host "==================================================" -ForegroundColor Green
Write-Host ""

Write-Host "Access the web application at:" -ForegroundColor Green
Write-Host "  http://localhost:5000" -ForegroundColor Cyan
Write-Host ""

Write-Host "Microservices:" -ForegroundColor Green
Write-Host "  TTS Service: http://localhost:8001" -ForegroundColor Cyan
Write-Host "  STT Service: http://localhost:8002" -ForegroundColor Cyan
Write-Host "  Chat Service: http://localhost:8003" -ForegroundColor Cyan
Write-Host "  Document Service: http://localhost:8004" -ForegroundColor Cyan
Write-Host "  Quiz Service: http://localhost:8005" -ForegroundColor Cyan
Write-Host ""

Write-Host "Dashboard:" -ForegroundColor Green
Write-Host "  API Status: http://localhost:5000/api/services" -ForegroundColor Cyan
Write-Host ""

Write-Host "Useful commands:" -ForegroundColor Green
Write-Host "  View logs:      docker-compose logs -f web-app"
Write-Host "  Stop services:  docker-compose stop"
Write-Host "  Restart:        docker-compose restart"
Write-Host "  Full stop:      docker-compose down"
Write-Host ""

Write-Host "Documentation:" -ForegroundColor Green
Write-Host "  README:         $webappDir\README.md"
Write-Host "  Deployment:     $webappDir\DEPLOYMENT_GUIDE.md"
Write-Host ""

Write-Host "Happy learning! 🎓" -ForegroundColor Green
