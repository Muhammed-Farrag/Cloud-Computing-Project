# Cloud Learning Platform - Microservices Deployment Guide

## Overview

This document describes how to deploy the Cloud Learning Platform microservices on AWS using the pre-configured infrastructure from Phase 1.

### Microservices Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                   Application Load Balancer                  │
│              (api-gateway-alb - 44.198.157.227)              │
└────────┬──────────┬──────────┬──────────┬──────────────────┘
         │          │          │          │
    ┌────▼────┐ ┌───▼────┐ ┌──▼───┐ ┌────▼────┐ ┌─────▼──────┐
    │ TTS :80 │ │ STT:80 │ │Chat  │ │Document │ │ Quiz:80    │
    │ :8001   │ │ :8002  │ │:8003 │ │Reader   │ │ :8005      │
    │         │ │        │ │      │ │:8004    │ │            │
    └─────────┘ └────────┘ └──────┘ └─────────┘ └────────────┘
         │          │          │          │            │
         └──────────┴──────────┴──────────┴────────────┘
                           │
                ┌──────────┴──────────┐
                │                     │
         ┌──────▼──────┐    ┌─────────▼──────┐
         │   Kafka     │    │      RDS       │
         │  Cluster    │    │  PostgreSQL    │
         │  3 Brokers  │    │  2 Instances   │
         │  10 Topics  │    │  4 Schemas     │
         └─────────────┘    └────────────────┘
```

## Architecture Components

### Phase 1 Infrastructure (Ready)

- **VPC**: 10.0.0.0/16 with 4 subnet types (public, private app, data, kafka)
- **EC2 Instances**:
  - 3x Container Hosts (t3.micro): 10.0.10.251, 10.0.11.162, 10.0.10.215
  - 3x Kafka Brokers (t3.micro): 10.0.30.32, 10.0.31.146, 10.0.30.245
  - 3x Zookeeper Nodes (t3.micro): 10.0.30.115, 10.0.31.30, 10.0.30.177
  - 1x App Server (t3.micro): Used for administrative tasks

- **RDS PostgreSQL**:
  - `user-and-chat-db`: usermanagement, chatservice schemas
  - `documents-and-quiz-db`: documentreader, quizservice schemas

- **Load Balancing**:
  - **ALB**: api-gateway-alb (44.198.157.227)
  - **Target Groups**: 5 service-specific groups with health checks
  - **Routing**: Path-based (/api/tts/*, /api/stt/*, /api/chat/*, /api/documents/*, /api/quiz/*)

- **Storage**:
  - 6x S3 Buckets: TTS, STT, Chat, Document Reader, Quiz, Shared Assets

- **Networking**:
  - 4x Network ACLs for subnet-level security
  - Security Groups for fine-grained access control
  - NAT Gateways for private subnet internet access

### Microservices (This Phase)

1. **TTS Service** (Text-to-Speech)
   - Port: 8001
   - Bucket: tts-service-storage-dev
   - Database: user-and-chat-db (usermanagement)
   - Kafka Topics: audio.generation.requested, audio.generation.completed

2. **STT Service** (Speech-to-Text)
   - Port: 8002
   - Bucket: stt-service-storage-dev
   - Database: user-and-chat-db (usermanagement)
   - Kafka Topics: audio.transcription.requested, audio.transcription.completed

3. **Chat Service**
   - Port: 8003
   - Bucket: chat-service-storage-dev
   - Database: user-and-chat-db (chatservice)
   - Kafka Topics: chat.message

4. **Document Reader Service**
   - Port: 8004
   - Bucket: document-reader-storage-dev
   - Database: documents-and-quiz-db (documentreader)
   - Kafka Topics: document.uploaded, document.processed, notes.generated

5. **Quiz Service**
   - Port: 8005
   - Bucket: quiz-service-storage-dev
   - Database: documents-and-quiz-db (quizservice)
   - Kafka Topics: quiz.requested, quiz.generated

## Deployment Steps

### Step 1: Prepare Environment Configuration

```bash
cd phase 2

# Copy and customize environment configuration
cp .env.example .env

# Edit .env with your specific values:
# - AWS credentials
# - Database endpoints and passwords (from RDS outputs)
# - Kafka bootstrap servers (from Kafka Terraform outputs)
# - S3 bucket names (from S3 outputs)
```

### Step 2: Local Development Deployment (Docker Compose)

```bash
# Build Docker images for all services
docker-compose build

# Start all services including Kafka and Zookeeper
docker-compose up -d

# Verify services are healthy
docker-compose ps

# Check logs
docker-compose logs -f tts-service
docker-compose logs -f stt-service
docker-compose logs -f chat-service
docker-compose logs -f document-reader-service
docker-compose logs -f quiz-service

# Test health endpoints
curl http://localhost:8001/health
curl http://localhost:8002/health
curl http://localhost:8003/health
curl http://localhost:8004/health
curl http://localhost:8005/health

# Stop services
docker-compose down
```

### Step 3: AWS EC2 Deployment

```bash
# Connect to container hosts
ssh -i your-key.pem ubuntu@10.0.10.251

# Install Docker and Docker Compose
sudo apt-get update
sudo apt-get install -y docker.io docker-compose
sudo usermod -aG docker ubuntu

# Clone repository and navigate to Phase 2
git clone <repository-url>
cd Cloud-Computing-Project/phase\ 2

# Create .env file with AWS credentials
# (Use credentials with EC2, S3, RDS access)
cp .env.example .env
nano .env  # Edit with your values

# Deploy services
docker-compose up -d

# Monitor deployment
docker-compose logs -f

# Verify ALB routing
curl -X GET http://44.198.157.227/api/tts/voices
curl -X GET http://44.198.157.227/api/stt/supported-languages
curl -X GET http://44.198.157.227/api/chat/conversations?user_id=user-123
```

### Step 4: Database Migration and Setup

```bash
# Connect to EC2 instance and database
ssh -i your-key.pem ubuntu@10.0.10.251

# Run database migrations (created in Phase 1)
bash run_migrations.sh

# Verify database schemas created
psql -h user-and-chat-db.c6xawq044u5y.us-east-1.rds.amazonaws.com \
     -U postgres \
     -d usermanagement \
     -c "\dt"

psql -h documents-and-quiz-db.c6xawq044u5y.us-east-1.rds.amazonaws.com \
     -U postgres \
     -d documentreader \
     -c "\dt"
```

### Step 5: Kafka Topic Verification

```bash
# SSH to Kafka broker
ssh -i your-key.pem ubuntu@10.0.30.32

# Connect to Kafka and list topics
cd /opt/kafka
./bin/kafka-topics.sh --list --bootstrap-server localhost:9092

# Should see:
# - document.uploaded
# - document.processed
# - notes.generated
# - quiz.requested
# - quiz.generated
# - audio.transcription.requested
# - audio.transcription.completed
# - audio.generation.requested
# - audio.generation.completed
# - chat.message
```

## API Endpoints

### TTS Service (Port 8001)

```bash
# Health check
GET /health

# Get available voices
GET /api/tts/voices

# Synthesize text to speech
POST /api/tts/synthesize
Content-Type: application/json
{
  "text": "Hello, world!",
  "voice": "en-US",
  "speed": 1.0
}

# Get quota status
GET /api/tts/quota

# Get synthesis status
GET /api/tts/status/<request_id>
```

### STT Service (Port 8002)

```bash
# Health check
GET /health

# Transcribe audio
POST /api/stt/transcribe
Content-Type: application/json
{
  "audio_url": "s3://bucket/audio.wav",
  "language": "en-US"
}

# Get supported languages
GET /api/stt/supported-languages

# Batch transcription
POST /api/stt/batch
Content-Type: application/json
{
  "audio_urls": ["s3://bucket/audio1.wav", "s3://bucket/audio2.wav"],
  "language": "en-US"
}

# Get batch job status
GET /api/stt/job/<job_id>
```

### Chat Service (Port 8003)

```bash
# Health check
GET /health

# Create conversation
POST /api/chat/conversations
Content-Type: application/json
{
  "participants": ["user1", "user2"],
  "title": "Discussion Topic"
}

# Send message
POST /api/chat/conversations/<conversation_id>/messages
Content-Type: application/json
{
  "sender_id": "user1",
  "content": "Hello!"
}

# Get messages
GET /api/chat/conversations/<conversation_id>/messages?limit=50&offset=0

# List conversations
GET /api/chat/conversations?user_id=user1

# Add reaction
POST /api/chat/conversations/<conversation_id>/messages/<message_id>/react
Content-Type: application/json
{
  "user_id": "user1",
  "emoji": "👍"
}
```

### Document Reader Service (Port 8004)

```bash
# Health check
GET /health

# Upload document
POST /api/documents/upload
Content-Type: multipart/form-data
- file: document.pdf
- owner_id: user-123
- title: "Important Document"

# Get document
GET /api/documents/<document_id>

# Get specific page
GET /api/documents/<document_id>/pages/1

# Search document
GET /api/documents/<document_id>/search?q=keyword

# Create note
POST /api/documents/<document_id>/notes
Content-Type: application/json
{
  "page_number": 1,
  "user_id": "user-123",
  "content": "Note content"
}

# List documents
GET /api/documents?user_id=user-123

# Delete document
DELETE /api/documents/<document_id>
```

### Quiz Service (Port 8005)

```bash
# Health check
GET /health

# Create quiz
POST /api/quiz/quizzes
Content-Type: application/json
{
  "title": "Math Quiz",
  "description": "Basic math concepts",
  "creator_id": "teacher-123"
}

# Get quiz
GET /api/quiz/quizzes/<quiz_id>

# Add question
POST /api/quiz/quizzes/<quiz_id>/questions
Content-Type: application/json
{
  "type": "multiple_choice",
  "text": "What is 2+2?",
  "choices": ["3", "4", "5", "6"],
  "correct_answer": "4"
}

# Start attempt
POST /api/quiz/quizzes/<quiz_id>/attempt
Content-Type: application/json
{
  "student_id": "student-123"
}

# Submit attempt
POST /api/quiz/attempts/<attempt_id>/submit
Content-Type: application/json
{
  "answers": [
    {"question_id": "q1", "selected": "4"},
    {"question_id": "q2", "selected": "true"}
  ]
}

# Get student analytics
GET /api/quiz/student/<student_id>/analytics

# Get leaderboard
GET /api/quiz/leaderboard?quiz_id=<quiz_id>
```

## Monitoring and Logging

### CloudWatch Logs

Each service logs to CloudWatch:
- Log Group: `/aws/ecs/cloud-learning-platform`
- Log Streams: `tts-service`, `stt-service`, `chat-service`, etc.

```bash
# View logs in AWS Console or CLI
aws logs tail /aws/ecs/cloud-learning-platform --follow
```

### Health Monitoring

All services expose `/health` endpoint:

```bash
# Monitor all services
for service in tts stt chat document quiz; do
  echo "=== $service ===" 
  curl -s http://localhost:800$(($service+1))/health | jq .
done
```

### Kafka Topic Monitoring

```bash
# Monitor topic lag (consumer lag)
kafka-consumer-groups.sh --bootstrap-server localhost:9092 \
  --group service-consumers \
  --describe

# Monitor throughput
kafka-console-consumer.sh --bootstrap-server localhost:9092 \
  --topic chat.message \
  --from-beginning
```

## Troubleshooting

### Service Won't Start

```bash
# Check logs
docker-compose logs tts-service

# Common issues:
# 1. Missing environment variables - check .env
# 2. Port already in use - check docker ps
# 3. Database connection - verify RDS endpoint and credentials
# 4. Kafka unavailable - verify Kafka is running and accessible
```

### Database Connection Errors

```bash
# Test RDS connectivity
psql -h user-and-chat-db.c6xawq044u5y.us-east-1.rds.amazonaws.com \
     -U postgres \
     -d usermanagement \
     -c "SELECT 1"

# Check security groups allow access
aws ec2 describe-security-groups --group-ids sg-0b747ae77e5f30351
```

### Kafka Connection Issues

```bash
# Test Kafka connectivity
telnet 10.0.30.32 9092

# Check Kafka broker logs
docker logs kafka

# Verify bootstrap servers in .env
echo $KAFKA_BOOTSTRAP_SERVERS
```

### ALB Routing Issues

```bash
# Check target group health
aws elbv2 describe-target-health \
  --target-group-arn arn:aws:elasticloadbalancing:us-east-1:...:tg/tts-service-tg/...

# Test direct service access
curl http://10.0.10.251:8001/health

# Test through ALB
curl http://44.198.157.227/api/tts/voices
```

## Performance Tuning

### Service Configuration

Edit `docker-compose.yml` to adjust:
- Worker count: `--workers 4` (increase for higher load)
- Thread count: `--threads 2` (balance with CPU)
- Timeout: `--timeout 30` (increase for long operations)

### Database Optimization

```sql
-- Add indexes for common queries
CREATE INDEX idx_conversations_user_id ON conversations(created_by);
CREATE INDEX idx_messages_conversation_id ON messages(conversation_id);
CREATE INDEX idx_documents_owner_id ON documents(owner_id);
CREATE INDEX idx_quiz_attempts_student_id ON quiz_attempts(student_id);
```

### Kafka Tuning

```properties
# In kafka_config.tf, adjust broker settings:
- num.network.threads=8
- num.io.threads=8
- socket.send.buffer.bytes=102400
- socket.receive.buffer.bytes=102400
- socket.request.max.bytes=104857600
```

## Scaling Considerations

### Horizontal Scaling

1. **Services**: Run multiple instances of each service behind ALB
2. **Kafka**: Already 3-broker cluster (add more if needed)
3. **RDS**: Enable Multi-AZ replication and read replicas

### Vertical Scaling

1. Change EC2 instance types (t3.micro → t3.small → t3.medium)
2. Increase RDS instance size
3. Increase Kafka broker resources

## Next Steps

1. **Deploy to AWS EC2**: Follow Step 3 for production deployment
2. **Set up monitoring**: CloudWatch dashboards and alarms
3. **Configure CI/CD**: GitHub Actions for automated deployments
4. **Add API Gateway**: Kong or AWS API Gateway for rate limiting
5. **Implement caching**: Redis for session and data caching
6. **Add authentication**: JWT tokens and OAuth2 integration

## Support and Documentation

- Service API docs: Check `/api/docs` endpoint (when Swagger is added)
- Terraform outputs: Reference Phase 1 infrastructure
- Kafka topics: Defined in `kafka_config.tf`
- Database schemas: See `database_schemas/` directory
