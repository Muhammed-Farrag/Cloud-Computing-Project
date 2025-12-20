#!/bin/bash

# Cloud Learning Platform - Web App Quick Start Script
# This script sets up and starts the web application

set -e

echo "=================================================="
echo "Cloud Learning Platform - Web App Setup"
echo "=================================================="
echo ""

# Color codes for output
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Check prerequisites
echo -e "${BLUE}[1/5] Checking prerequisites...${NC}"
if ! command -v docker &> /dev/null; then
    echo -e "${YELLOW}Docker not found. Please install Docker Desktop.${NC}"
    exit 1
fi

if ! command -v docker-compose &> /dev/null; then
    echo -e "${YELLOW}Docker Compose not found. Please install Docker Compose.${NC}"
    exit 1
fi

echo -e "${GREEN}✓ Docker and Docker Compose found${NC}"
echo ""

# Navigate to project directory
echo -e "${BLUE}[2/5] Setting up directories...${NC}"
cd "$(dirname "$0")"
PROJECT_DIR="$(pwd)"
WEBAPP_DIR="$PROJECT_DIR/Cloud-Computing-Project/phase\ 2/web_app"

if [ ! -d "$WEBAPP_DIR" ]; then
    echo -e "${YELLOW}Web app directory not found at: $WEBAPP_DIR${NC}"
    exit 1
fi

echo -e "${GREEN}✓ Project directory: $PROJECT_DIR${NC}"
echo ""

# Setup environment
echo -e "${BLUE}[3/5] Configuring environment...${NC}"
cd "$PROJECT_DIR/Cloud-Computing-Project/phase\ 2"

if [ ! -f "web_app/.env" ]; then
    if [ -f "web_app/.env.example" ]; then
        cp "web_app/.env.example" "web_app/.env"
        echo -e "${GREEN}✓ Created .env from template${NC}"
    fi
else
    echo -e "${GREEN}✓ .env already exists${NC}"
fi

echo ""

# Build and start services
echo -e "${BLUE}[4/5] Building Docker images...${NC}"
echo "(This may take a few minutes on first run)"
echo ""

if [ -f "docker-compose.with-webapp.yml" ]; then
    docker-compose -f docker-compose.with-webapp.yml build
else
    echo -e "${YELLOW}docker-compose.with-webapp.yml not found${NC}"
    echo "Starting with default compose file..."
    docker-compose build
fi

echo ""
echo -e "${BLUE}[5/5] Starting services...${NC}"

if [ -f "docker-compose.with-webapp.yml" ]; then
    docker-compose -f docker-compose.with-webapp.yml up -d
else
    docker-compose up -d
fi

echo ""
echo -e "${GREEN}=================================================="
echo "✓ Web App Started Successfully!"
echo "==================================================${NC}"
echo ""

# Wait for services to be ready
echo "Waiting for services to start (30 seconds)..."
sleep 30

# Check service health
echo ""
echo -e "${BLUE}Checking service health...${NC}"
echo ""

SERVICES=("web-app:5000" "tts-service:8001" "stt-service:8002" "chat-service:8003" "document-reader-service:8004" "quiz-service:8005")

for service in "${SERVICES[@]}"; do
    name="${service%:*}"
    port="${service##*:}"
    
    if curl -s "http://localhost:$port/health" > /dev/null 2>&1 || curl -s "http://localhost:$port/" > /dev/null 2>&1; then
        echo -e "${GREEN}✓ $name (port $port) - Healthy${NC}"
    else
        echo -e "${YELLOW}⚠ $name (port $port) - Starting${NC}"
    fi
done

echo ""
echo -e "${GREEN}=================================================="
echo "🚀 Web Application Ready!"
echo "==================================================${NC}"
echo ""
echo "Access the web application at:"
echo -e "${BLUE}  http://localhost:5000${NC}"
echo ""
echo "Microservices:"
echo -e "${BLUE}  TTS Service: http://localhost:8001${NC}"
echo -e "${BLUE}  STT Service: http://localhost:8002${NC}"
echo -e "${BLUE}  Chat Service: http://localhost:8003${NC}"
echo -e "${BLUE}  Document Service: http://localhost:8004${NC}"
echo -e "${BLUE}  Quiz Service: http://localhost:8005${NC}"
echo ""
echo "Dashboard:"
echo -e "${BLUE}  API Status: http://localhost:5000/api/services${NC}"
echo ""
echo "Useful commands:"
echo "  View logs:      docker-compose logs -f web-app"
echo "  Stop services:  docker-compose stop"
echo "  Restart:        docker-compose restart"
echo "  Full stop:      docker-compose down"
echo ""
echo "Documentation:"
echo "  README:         $WEBAPP_DIR/README.md"
echo "  Deployment:     $WEBAPP_DIR/DEPLOYMENT_GUIDE.md"
echo ""
echo -e "${GREEN}Happy learning! 🎓${NC}"
