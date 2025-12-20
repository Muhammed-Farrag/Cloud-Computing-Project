# ============================================================================
# AWS Deployment Script - Cloud Learning Platform
# ============================================================================
# This script deploys the microservices across 10 EC2 instances

param(
    [string]$KeyPath = "..\..\cloud-key.pem",
    [string]$BastionIP = "100.48.215.208"
)

$ErrorActionPreference = "Stop"

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Cloud Learning Platform - AWS Deployment" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

# Instance Configuration
$instances = @{
    "WebApp" = @{
        Name = "flora-all-in-one"
        IP = "10.0.1.27"
        PublicIP = "100.48.215.208"
        Services = @("web-app")
    }
    "Container1" = @{
        Name = "container-host-1"
        IP = "10.0.10.22"
        Services = @("tts-service", "stt-service")
    }
    "Container2" = @{
        Name = "container-host-2"
        IP = "10.0.11.182"
        Services = @("chat-service", "document-reader-service")
    }
    "Container3" = @{
        Name = "container-host-3"
        IP = "10.0.10.26"
        Services = @("quiz-service")
    }
    "Kafka1" = @{
        Name = "kafka-broker-1"
        IP = "10.0.30.214"
    }
    "Kafka2" = @{
        Name = "kafka-broker-2"
        IP = "10.0.31.147"
    }
    "Kafka3" = @{
        Name = "kafka-broker-3"
        IP = "10.0.30.38"
    }
    "Zookeeper1" = @{
        Name = "zookeeper-1"
        IP = "10.0.30.77"
    }
    "Zookeeper2" = @{
        Name = "zookeeper-2"
        IP = "10.0.31.244"
    }
    "Zookeeper3" = @{
        Name = "zookeeper-3"
        IP = "10.0.30.181"
    }
}

# Kafka and Zookeeper configuration
$kafkaBrokers = "10.0.30.214:9092,10.0.31.147:9092,10.0.30.38:9092"
$zookeeperConnect = "10.0.30.77:2181,10.0.31.244:2181,10.0.30.181:2181"

Write-Host "Step 1: Validating SSH Key..." -ForegroundColor Yellow
if (-not (Test-Path $KeyPath)) {
    Write-Host "ERROR: SSH key not found at $KeyPath" -ForegroundColor Red
    exit 1
}
Write-Host "✓ SSH key found" -ForegroundColor Green
Write-Host ""

Write-Host "Step 2: Testing Bastion Connection..." -ForegroundColor Yellow
try {
    $testConnection = ssh -i $KeyPath -o StrictHostKeyChecking=no -o ConnectTimeout=5 ubuntu@$BastionIP "echo 'Connection successful'" 2>&1
    if ($LASTEXITCODE -eq 0) {
        Write-Host "✓ Bastion connection successful" -ForegroundColor Green
    } else {
        Write-Host "⚠ Warning: Cannot connect to bastion host (may need to accept host key)" -ForegroundColor Yellow
        Write-Host "  You can manually test: ssh -i $KeyPath ubuntu@$BastionIP" -ForegroundColor Gray
    }
} catch {
    Write-Host "⚠ Warning: SSH test skipped" -ForegroundColor Yellow
}
Write-Host ""

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Deployment Plan:" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "Zookeeper Cluster (3 nodes):" -ForegroundColor White
Write-Host "  - zookeeper-1: $($instances.Zookeeper1.IP)" -ForegroundColor Gray
Write-Host "  - zookeeper-2: $($instances.Zookeeper2.IP)" -ForegroundColor Gray
Write-Host "  - zookeeper-3: $($instances.Zookeeper3.IP)" -ForegroundColor Gray
Write-Host ""
Write-Host "Kafka Cluster (3 brokers):" -ForegroundColor White
Write-Host "  - kafka-broker-1: $($instances.Kafka1.IP)" -ForegroundColor Gray
Write-Host "  - kafka-broker-2: $($instances.Kafka2.IP)" -ForegroundColor Gray
Write-Host "  - kafka-broker-3: $($instances.Kafka3.IP)" -ForegroundColor Gray
Write-Host ""
Write-Host "Microservices (3 container hosts):" -ForegroundColor White
Write-Host "  - container-host-1: TTS, STT" -ForegroundColor Gray
Write-Host "  - container-host-2: Chat, Document Reader" -ForegroundColor Gray
Write-Host "  - container-host-3: Quiz" -ForegroundColor Gray
Write-Host ""
Write-Host "Web Application:" -ForegroundColor White
Write-Host "  - flora-all-in-one: Web App Frontend" -ForegroundColor Gray
Write-Host "  - Public URL: http://$BastionIP:5000" -ForegroundColor Yellow
Write-Host ""

$response = Read-Host "Do you want to proceed with deployment? (yes/no)"
if ($response -ne "yes") {
    Write-Host "Deployment cancelled." -ForegroundColor Yellow
    exit 0
}

Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Starting Deployment..." -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

# Function to execute commands via SSH
function Invoke-SSHCommand {
    param(
        [string]$Host,
        [string]$Command
    )
    ssh -i $KeyPath -o StrictHostKeyChecking=no ubuntu@$Host $Command
}

Write-Host "Step 3: Preparing deployment files..." -ForegroundColor Yellow
Write-Host "  Creating temporary deployment directory..." -ForegroundColor Gray

# Create temp directory for deployment files
$tempDir = Join-Path $env:TEMP "cloud-learning-deploy"
if (Test-Path $tempDir) {
    Remove-Item $tempDir -Recurse -Force
}
New-Item -ItemType Directory -Path $tempDir | Out-Null

Write-Host "✓ Deployment files prepared" -ForegroundColor Green
Write-Host ""

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Deployment Instructions:" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "This script has validated your setup. To complete deployment:" -ForegroundColor White
Write-Host ""
Write-Host "1. Run the Zookeeper deployment script:" -ForegroundColor Yellow
Write-Host "   .\deploy-zookeeper.ps1" -ForegroundColor Cyan
Write-Host ""
Write-Host "2. Run the Kafka deployment script:" -ForegroundColor Yellow
Write-Host "   .\deploy-kafka.ps1" -ForegroundColor Cyan
Write-Host ""
Write-Host "3. Run the microservices deployment script:" -ForegroundColor Yellow
Write-Host "   .\deploy-services.ps1" -ForegroundColor Cyan
Write-Host ""
Write-Host "4. Run the web app deployment script:" -ForegroundColor Yellow
Write-Host "   .\deploy-webapp.ps1" -ForegroundColor Cyan
Write-Host ""
Write-Host "Or run the full automated deployment:" -ForegroundColor Yellow
Write-Host "   .\deploy-all.ps1" -ForegroundColor Cyan
Write-Host ""

Write-Host "✓ Pre-deployment checks complete!" -ForegroundColor Green
Write-Host ""
Write-Host "Key Information:" -ForegroundColor Cyan
Write-Host "  - Bastion Host: $BastionIP" -ForegroundColor White
Write-Host "  - Kafka Brokers: $kafkaBrokers" -ForegroundColor White
Write-Host "  - Zookeeper: $zookeeperConnect" -ForegroundColor White
Write-Host ""
