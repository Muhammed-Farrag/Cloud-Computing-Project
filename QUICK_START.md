# Quick Start Guide - Cloud Learning Platform Deployment

## 🚀 5-Minute Setup (Local Testing)

### Prerequisites
- Docker and Docker Compose installed
- Clone the repository to your machine

### Steps

```bash
# 1. Navigate to Phase 2 directory
cd "Cloud-Computing-Project/phase 2"

# 2. Create environment file
cp .env.example .env

# 3. Customize environment (optional for local testing)
# Edit .env with your AWS/Kafka details
nano .env

# 4. Build and start all services
docker-compose up --build

# 5. Verify services are running
docker-compose ps

# 6. Test health endpoints
curl http://localhost:8001/health  # TTS
curl http://localhost:8002/health  # STT
curl http://localhost:8003/health  # Chat
curl http://localhost:8004/health  # Document Reader
curl http://localhost:8005/health  # Quiz
```

### Quick API Tests

```bash
# TTS Service - Get available voices
curl http://localhost:8001/api/tts/voices | jq

# STT Service - Get supported languages  
curl http://localhost:8002/api/stt/supported-languages | jq

# Chat Service - List conversations
curl "http://localhost:8003/api/chat/conversations?user_id=test-user" | jq

# Quiz Service - Get leaderboard
curl "http://localhost:8005/api/quiz/leaderboard?quiz_id=quiz-1" | jq

# Document Reader - List documents
curl "http://localhost:8004/api/documents?user_id=user-123" | jq
```

---

## 🌐 AWS EC2 Deployment (10-Minute Setup)

### Prerequisites
- AWS account with credentials
- SSH key pair (`cloud-key`)
- Access to RDS endpoints and credentials
- Kafka bootstrap servers from Phase 1

### Steps

```bash
# 1. SSH into container host
ssh -i cloud-key.pem ubuntu@10.0.10.251

# 2. Install Docker
sudo apt-get update
sudo apt-get install -y docker.io docker-compose
sudo usermod -aG docker ubuntu
logout && login

# 3. Clone repository
git clone <your-repo-url>
cd Cloud-Computing-Project/phase\ 2

# 4. Create .env with AWS details
cat > .env << 'EOF'
AWS_REGION=us-east-1
AWS_ACCESS_KEY_ID=your_key_here
AWS_SECRET_ACCESS_KEY=your_secret_here

KAFKA_BOOTSTRAP_SERVERS=10.0.30.32:9092,10.0.31.146:9092,10.0.30.245:9092

USER_CHAT_DB_HOST=user-and-chat-db.c6xawq044u5y.us-east-1.rds.amazonaws.com
USER_CHAT_DB_USER=postgres
USER_CHAT_DB_PASSWORD=your_password_here

DOCS_QUIZ_DB_HOST=documents-and-quiz-db.c6xawq044u5y.us-east-1.rds.amazonaws.com
DOCS_QUIZ_DB_USER=postgres
DOCS_QUIZ_DB_PASSWORD=your_password_here
EOF

# 5. Deploy services
docker-compose up -d

# 6. Monitor deployment
docker-compose logs -f

# 7. Verify through ALB
curl http://44.198.157.227/api/tts/voices
```

---

## 📊 Service Endpoints Reference

### TTS Service (Port 8001)
```
GET  /health                           # Health check
GET  /api/tts/voices                   # Available voices
POST /api/tts/synthesize               # Convert text to speech
GET  /api/tts/quota                    # Usage quota
GET  /api/tts/status/<request_id>      # Synthesis status
```

### STT Service (Port 8002)
```
GET  /health                           # Health check
POST /api/stt/transcribe               # Convert audio to text
GET  /api/stt/supported-languages      # Supported languages
POST /api/stt/batch                    # Batch transcription
GET  /api/stt/job/<job_id>             # Job status
```

### Chat Service (Port 8003)
```
GET  /health                           # Health check
POST /api/chat/conversations           # Create conversation
POST /api/chat/conversations/<id>/messages  # Send message
GET  /api/chat/conversations/<id>/messages  # Get messages
GET  /api/chat/conversations           # List conversations
POST /api/chat/messages/<id>/react     # Add reaction
```

### Document Reader Service (Port 8004)
```
GET  /health                           # Health check
POST /api/documents/upload             # Upload document
GET  /api/documents/<id>               # Get document
GET  /api/documents/<id>/pages/<num>   # Get page
GET  /api/documents/<id>/search        # Search document
POST /api/documents/<id>/notes         # Create note
GET  /api/documents                    # List documents
DELETE /api/documents/<id>             # Delete document
```

### Quiz Service (Port 8005)
```
GET  /health                           # Health check
POST /api/quiz/quizzes                 # Create quiz
GET  /api/quiz/quizzes/<id>            # Get quiz
POST /api/quiz/quizzes/<id>/questions  # Add question
POST /api/quiz/quizzes/<id>/attempt    # Start attempt
POST /api/quiz/attempts/<id>/submit    # Submit attempt
GET  /api/quiz/student/<id>/analytics  # Student analytics
GET  /api/quiz/leaderboard             # Get leaderboard
```

---

## 🔍 Troubleshooting

### Services not starting?
```bash
# Check logs
docker-compose logs tts-service

# Common issues:
# 1. Missing .env file - run: cp .env.example .env
# 2. Port in use - change ports in docker-compose.yml
# 3. Database error - verify RDS endpoint and credentials
# 4. Kafka error - verify bootstrap servers are correct
```

### Can't connect to database?
```bash
# Test connection
psql -h user-and-chat-db.c6xawq044u5y.us-east-1.rds.amazonaws.com \
     -U postgres \
     -d usermanagement \
     -c "SELECT 1"
```

### Kafka not working?
```bash
# Verify Kafka is accessible
telnet 10.0.30.32 9092

# Check topics exist
kafka-topics.sh --list --bootstrap-server 10.0.30.32:9092
```

---

## 📈 Monitoring

### Check service health
```bash
# All services
for i in {1..5}; do
  curl -s http://localhost:800$i/health | jq .
done

# Via ALB
curl http://44.198.157.227/api/tts/voices
```

### View logs
```bash
# Tail all logs
docker-compose logs -f

# Specific service
docker-compose logs -f tts-service

# Last 100 lines
docker-compose logs --tail=100 chat-service
```

### Check resource usage
```bash
# Container status
docker-compose ps

# Resource usage
docker stats

# Disk space
df -h
```

---

## 🔧 Common Operations

### Restart a service
```bash
docker-compose restart tts-service
```

### Stop all services
```bash
docker-compose down
```

### View service logs for debugging
```bash
docker-compose logs -f --tail=200 document-reader-service
```

### Remove volumes and restart fresh
```bash
docker-compose down -v
docker-compose up -d
```

### Scale a service (in docker-compose)
```bash
docker-compose up -d --scale chat-service=2
```

---

## 📚 Documentation

- **Deployment Guide**: See `MICROSERVICES_DEPLOYMENT.md` for comprehensive setup
- **Architecture**: See `PROJECT_COMPLETION_SUMMARY.md` for full overview
- **API Details**: Each service has `/health` and error handling endpoints

---

## 🎯 Success Indicators

✅ All services return `healthy` from `/health` endpoint  
✅ ALB is accessible at http://44.198.157.227  
✅ Path-based routing works (`/api/tts/`, `/api/stt/`, etc.)  
✅ Database connections succeed  
✅ Kafka topics are accessible  
✅ Logs show no errors  

---

## 📞 Support

For detailed information:
1. Check `MICROSERVICES_DEPLOYMENT.md` for complete setup
2. Review service-specific code in `*_service.py` files
3. Check Docker logs: `docker-compose logs -f`
4. Verify AWS infrastructure in AWS Console

---

**Ready to deploy? Start with local testing using docker-compose, then move to AWS EC2!** 🚀
