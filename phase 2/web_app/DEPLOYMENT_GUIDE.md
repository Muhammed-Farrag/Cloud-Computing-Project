# Web App Deployment Guide

## Quick Reference

### Starting the Web App

#### Local Development
```bash
cd phase\ 2/web_app
python app.py
# Access: http://localhost:5000
```

#### Docker (Recommended)
```bash
cd phase\ 2
docker-compose -f docker-compose.with-webapp.yml up -d web-app
# Access: http://localhost:5000
```

#### Full Stack (All Services + Web App)
```bash
cd phase\ 2
docker-compose -f docker-compose.with-webapp.yml up -d
# Services available:
# - Web App: http://localhost:5000
# - TTS: http://localhost:8001
# - STT: http://localhost:8002
# - Chat: http://localhost:8003
# - Document Reader: http://localhost:8004
# - Quiz: http://localhost:8005
```

## Initial Setup

### 1. Prerequisite Checks

```bash
# Verify Docker is installed
docker --version
docker-compose --version

# Verify Python (for local development)
python --version  # Should be 3.11+

# Check if ports are available
# For Windows (PowerShell):
netstat -ano | findstr :5000  # If something appears, port is in use
```

### 2. Environment Configuration

```bash
cd phase\ 2/web_app

# Copy template
cp .env.example .env

# Edit .env file with your settings
# - Verify service URLs match your setup
# - Change SECRET_KEY for production
```

### 3. First Run

```bash
# Test that web app connects to services
curl http://localhost:5000/api/services

# Expected output:
# {
#   "success": true,
#   "services": [
#     {"id": "tts", "name": "Text-to-Speech", "healthy": true, ...},
#     ...
#   ],
#   "timestamp": "2025-12-19T..."
# }
```

## Common Operations

### Viewing Logs

```bash
# Docker logs
docker-compose logs -f web-app

# With error filtering
docker-compose logs web-app 2>&1 | grep -i error

# Last 50 lines
docker-compose logs web-app --tail 50
```

### Stopping/Restarting

```bash
# Stop web app only
docker-compose stop web-app

# Stop all services
docker-compose stop

# Restart web app
docker-compose restart web-app

# Full restart
docker-compose down
docker-compose up -d
```

### Rebuilding After Changes

```bash
# Rebuild web app image
docker-compose build web-app

# Rebuild and restart
docker-compose build web-app && docker-compose up -d web-app
```

### Clearing Cache/Uploads

```bash
# Remove uploaded files
rm -rf phase\ 2/web_app/uploads/*

# Remove Docker volumes (WARNING: deletes data)
docker-compose down -v
```

## Troubleshooting

### Issue: "Cannot connect to service"

**Solution:**
```bash
# 1. Verify services are running
docker-compose ps

# 2. Check service health
curl http://localhost:8001/health  # For TTS, etc.

# 3. Check logs
docker-compose logs tts-service

# 4. Verify network
docker network ls
docker network inspect cloud-learning
```

### Issue: "Port 5000 already in use"

**Solution:**
```bash
# Option 1: Use different port in .env
echo "WEB_APP_PORT=5001" >> .env

# Option 2: Kill process using port 5000 (PowerShell)
Get-Process -Id (Get-NetTCPConnection -LocalPort 5000).OwningProcess | Stop-Process -Force

# Option 3: Docker with different port
docker-compose -f docker-compose.with-webapp.yml run -p 5001:5000 web-app
```

### Issue: "Module not found" errors

**Solution:**
```bash
# Update dependencies
pip install --upgrade pip
pip install -r requirements.txt

# In Docker, rebuild
docker-compose build --no-cache web-app
```

### Issue: "CORS errors in browser console"

**Solution:**
This is usually a service URL issue:
```bash
# 1. Check browser console (F12 > Console tab)
# 2. Verify service URLs in .env
# 3. Ensure all services are running
# 4. Check network tab in browser dev tools
```

### Issue: "File upload fails"

**Solution:**
```bash
# 1. Verify uploads directory exists
mkdir -p phase\ 2/web_app/uploads

# 2. Check file size (max 50MB)
# 3. Check allowed extensions in app.py
# 4. Verify permissions
chmod 777 phase\ 2/web_app/uploads
```

## Production Deployment

### AWS ECS Deployment Steps

1. **Build and Push Docker Image:**
```bash
cd phase\ 2/web_app

# Create ECR repository
aws ecr create-repository --repository-name web-app --region us-east-1

# Login to ECR
aws ecr get-login-password --region us-east-1 | \
  docker login --username AWS --password-stdin 123456789.dkr.ecr.us-east-1.amazonaws.com

# Build and push
docker build -t web-app:latest .
docker tag web-app:latest 123456789.dkr.ecr.us-east-1.amazonaws.com/web-app:latest
docker push 123456789.dkr.ecr.us-east-1.amazonaws.com/web-app:latest
```

2. **Update Environment Variables:**
```
TTS_SERVICE_URL=http://api-gateway-alb.us-east-1.elb.amazonaws.com/api/tts
STT_SERVICE_URL=http://api-gateway-alb.us-east-1.elb.amazonaws.com/api/stt
CHAT_SERVICE_URL=http://api-gateway-alb.us-east-1.elb.amazonaws.com/api/chat
DOCUMENT_SERVICE_URL=http://api-gateway-alb.us-east-1.elb.amazonaws.com/api/documents
QUIZ_SERVICE_URL=http://api-gateway-alb.us-east-1.elb.amazonaws.com/api/quiz
SECRET_KEY=your-production-secret-key-here
DEBUG=False
```

3. **Create ECS Task Definition:**
```json
{
  "family": "web-app",
  "networkMode": "awsvpc",
  "requiresCompatibilities": ["FARGATE"],
  "cpu": "256",
  "memory": "512",
  "containerDefinitions": [
    {
      "name": "web-app",
      "image": "123456789.dkr.ecr.us-east-1.amazonaws.com/web-app:latest",
      "portMappings": [
        {
          "containerPort": 5000,
          "hostPort": 5000,
          "protocol": "tcp"
        }
      ],
      "environment": [
        {"name": "WEB_APP_PORT", "value": "5000"},
        {"name": "DEBUG", "value": "False"},
        {"name": "TTS_SERVICE_URL", "value": "http://api-gateway-alb..."},
        {"name": "STT_SERVICE_URL", "value": "http://api-gateway-alb..."},
        {"name": "CHAT_SERVICE_URL", "value": "http://api-gateway-alb..."},
        {"name": "DOCUMENT_SERVICE_URL", "value": "http://api-gateway-alb..."},
        {"name": "QUIZ_SERVICE_URL", "value": "http://api-gateway-alb..."}
      ],
      "logConfiguration": {
        "logDriver": "awslogs",
        "options": {
          "awslogs-group": "/ecs/web-app",
          "awslogs-region": "us-east-1",
          "awslogs-stream-prefix": "ecs"
        }
      }
    }
  ]
}
```

4. **Register Task Definition:**
```bash
aws ecs register-task-definition --cli-input-json file://task-definition.json
```

5. **Update ECS Service:**
```bash
aws ecs update-service \
  --cluster cloud-learning \
  --service web-app \
  --force-new-deployment
```

## Performance Monitoring

### Check Application Health

```bash
# Health endpoint
curl http://localhost:5000/

# Services status
curl http://localhost:5000/api/services

# Monitor logs in real-time
docker-compose logs -f web-app
```

### Resource Usage

```bash
# Docker stats
docker stats web-app

# System resources
docker-compose ps
```

## Backup & Recovery

### Backup Uploads

```bash
# Backup uploaded files
tar -czf web_app_uploads_backup.tar.gz phase\ 2/web_app/uploads/

# Restore from backup
tar -xzf web_app_uploads_backup.tar.gz
```

### Database Backups

Handled by microservices (RDS automated backups)

## Security Checklist

- [ ] Change `SECRET_KEY` in production
- [ ] Set `DEBUG=False` in production
- [ ] Use HTTPS (ALB with SSL certificate)
- [ ] Verify service URLs are using internal endpoints
- [ ] Enable VPC security groups properly
- [ ] Rotate credentials periodically
- [ ] Monitor access logs
- [ ] Keep dependencies updated

## Performance Tuning

```bash
# Increase worker count (for production)
# Update app.py or use gunicorn:

# Install gunicorn
pip install gunicorn

# Run with multiple workers
gunicorn -w 4 -b 0.0.0.0:5000 app:app
```

## Scaling

### Horizontal Scaling (AWS)
- Use Application Load Balancer (ALB)
- Auto Scaling Group for ECS tasks
- Set target tracking policies

### Vertical Scaling
- Increase ECS task memory/CPU
- Update Fargate task definition

## Monitoring & Alerts

### CloudWatch Metrics
- Monitor CPU usage
- Track error rates
- Set up alarms for high latency

### Application Metrics
- Track API response times
- Monitor service health status
- Log failed requests

---

**Need Help?** Check the main README.md or microservice documentation.
