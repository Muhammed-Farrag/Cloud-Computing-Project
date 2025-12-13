# Cloud Learning Platform - Team Member Guide

> **Quick Reference**: Each section below is assigned to one team member. Read YOUR section to understand and discuss your part of the project.

---

## Team Division Overview

| Member       | Phase 1 (Infrastructure) | Phase 2 (Microservices)  | Files                                                                   |
| ------------ | ------------------------ | ------------------------ | ----------------------------------------------------------------------- |
| **Member 1** | VPC & Networking         | Docker & Deployment      | `vpc.tf`, `docker-compose.yml`, Dockerfiles                             |
| **Member 2** | IAM & Security           | Base Service Integration | `iam.tf`, `security_groups.tf`, `base_service.py`                       |
| **Member 3** | Compute & EC2            | TTS & STT Services       | `compute.tf`, `launch_templates.tf`, `tts_service.py`, `stt_service.py` |
| **Member 4** | Storage & Database       | Chat Service             | `storage.tf`, `rds.tf`, `chat_service.py`                               |
| **Member 5** | Lambda & Serverless      | Document Reader Service  | `lambda.tf`, `lambda_functions/`, `document_reader_service.py`          |
| **Member 6** | Load Balancing & Kafka   | Quiz Service             | `alb.tf`, `kafka.tf`, `quiz_service.py`                                 |

---

# 👤 MEMBER 1: VPC & Networking + Docker Deployment

## Phase 1: Your Infrastructure Files

- `terraform/vpc.tf`

## Phase 2: Your Microservices Files

- `phase 2/docker-compose.yml`
- `phase 2/Dockerfile.tts`, `Dockerfile.stt`, `Dockerfile.chat`, `Dockerfile.document-reader`, `Dockerfile.quiz`

---

## PHASE 1: VPC & Networking

### Virtual Private Cloud (VPC)

```
CIDR Block: 10.0.0.0/16 (65,536 IP addresses)
```

### Subnet Architecture (4 Tiers × 2 Availability Zones)

| Subnet Type | AZ-1 CIDR    | AZ-2 CIDR    | Purpose                 |
| ----------- | ------------ | ------------ | ----------------------- |
| **Public**  | 10.0.1.0/24  | 10.0.2.0/24  | Load Balancers, Bastion |
| **Private** | 10.0.10.0/24 | 10.0.11.0/24 | Container Hosts         |
| **Data**    | 10.0.20.0/24 | 10.0.21.0/24 | RDS Databases           |
| **Kafka**   | 10.0.30.0/24 | 10.0.31.0/24 | Kafka & Zookeeper       |

### Key Components

1. **Internet Gateway** - Allows public subnets to access internet
2. **NAT Gateways** (2) - Allows private subnets outbound internet access
3. **Route Tables** - Controls traffic flow between subnets

### Network Diagram

```
                    ┌─────────────────────┐
                    │   Internet Gateway   │
                    └──────────┬──────────┘
                               │
   ┌───────────────────────────┼───────────────────────────┐
   │                           │                           │
┌──▼──┐                    ┌───▼───┐                   ┌───▼───┐
│Public│──── ALB ─────────▶│Private│───── EC2 ────────▶│ Data  │
│Subnet│                   │Subnet │                   │Subnet │
└─────┘                    └───────┘                   └───────┘
                               │
                           ┌───▼───┐
                           │ Kafka │
                           │Subnet │
                           └───────┘
```

---

## PHASE 2: Docker & Container Deployment

### Docker Compose Architecture

```yaml
services:
  tts-service: Port 8001
  stt-service: Port 8002
  chat-service: Port 8003
  document-reader: Port 8004
  quiz-service: Port 8005
  kafka: Port 9092
  zookeeper: Port 2181
```

### Dockerfile Structure (All Services Similar)

```dockerfile
FROM python:3.11-slim
WORKDIR /app
COPY requirements.txt .
RUN pip install -r requirements.txt
COPY . .
CMD ["python", "service_name.py"]
```

### Container Networking

```
┌─────────────────────────────────────────────┐
│           Docker Network: cloud-learning     │
│                                              │
│  ┌────────┐  ┌────────┐  ┌────────────────┐ │
│  │  TTS   │  │  STT   │  │  Chat Service  │ │
│  │ :8001  │  │ :8002  │  │     :8003      │ │
│  └───┬────┘  └───┬────┘  └───────┬────────┘ │
│      │           │               │          │
│      └───────────┼───────────────┘          │
│                  │                          │
│              ┌───▼────┐     ┌───────────┐   │
│              │ Kafka  │◄────│ Zookeeper │   │
│              │ :9092  │     │   :2181   │   │
│              └────────┘     └───────────┘   │
└─────────────────────────────────────────────┘
```

### Key Discussion Points

- Why Docker containers (portability, consistency)
- How docker-compose orchestrates multiple services
- How VPC network maps to Docker network in production

---

# 👤 MEMBER 2: IAM & Security + Base Service

## Phase 1: Your Infrastructure Files

- `terraform/iam.tf`
- `terraform/security_groups.tf`

## Phase 2: Your Microservices Files

- `phase 2/base_service.py`
- `phase 2/.env.example`

---

## PHASE 1: IAM & Security

### IAM Roles

| Role                     | Purpose              | Permissions     |
| ------------------------ | -------------------- | --------------- |
| `ec2_app_role`           | For EC2 instances    | S3 access       |
| `lambda_exec_role`       | For Lambda functions | CloudWatch, VPC |
| `lambda_s3_cleanup_role` | Cleanup Lambda       | S3 read/delete  |
| `lambda_scaling_role`    | Scaling Lambda       | CloudWatch, EC2 |

### Security Groups (Firewalls)

| Security Group | Inbound                 | Purpose             |
| -------------- | ----------------------- | ------------------- |
| `app_sg`       | 80 (HTTP), 22 (SSH)     | Application servers |
| `alb_sg`       | 80 (HTTP) from anywhere | Load Balancer       |
| `rds_sg`       | 5432 from app_sg only   | Database isolation  |
| `kafka_sg`     | 9092 from VPC           | Kafka messaging     |
| `lambda_sg`    | Outbound only           | Lambda VPC access   |

### Security Flow

```
Internet ──▶ ALB (alb_sg) ──▶ EC2 (app_sg) ──▶ RDS (rds_sg)
              Port 80           Port 80        Port 5432
```

---

## PHASE 2: Base Service Integration

### `base_service.py` - Shared Utilities for All Microservices

```python
# Three main classes used by ALL services:

class DatabaseConnection:
    """PostgreSQL connection manager"""
    def connect(self)
    def execute_query(self, query, params)
    def execute_update(self, query, params)

class S3Manager:
    """AWS S3 file operations"""
    def upload_file(self, file_path, s3_key)
    def download_file(self, s3_key, file_path)
    def delete_file(self, s3_key)

class KafkaManager:
    """Kafka event streaming"""
    def publish_event(self, topic, event)
    def get_consumer(self, topic, group_id)
```

### Environment Variables (.env.example)

```bash
# Database connections
USER_CHAT_DB_HOST=user-and-chat-db.xxxxx.us-east-1.rds.amazonaws.com
DOCS_QUIZ_DB_HOST=documents-and-quiz-db.xxxxx.us-east-1.rds.amazonaws.com

# Kafka
KAFKA_BOOTSTRAP_SERVERS=10.0.30.32:9092,10.0.31.146:9092

# AWS
AWS_REGION=us-east-1
```

### How Base Service Connects to Phase 1

```
Phase 1 (Terraform)          Phase 2 (Python)
─────────────────           ─────────────────
RDS PostgreSQL    ◄──────── DatabaseConnection
S3 Buckets        ◄──────── S3Manager
Kafka Brokers     ◄──────── KafkaManager
IAM Roles         ◄──────── boto3 credentials
```

---

# 👤 MEMBER 3: Compute & EC2 + TTS/STT Services

## Phase 1: Your Infrastructure Files

- `terraform/compute.tf`
- `terraform/launch_templates.tf`

## Phase 2: Your Microservices Files

- `phase 2/tts_service.py`
- `phase 2/stt_service.py`

---

## PHASE 1: Compute & EC2

### EC2 Instances

| Instance         | Type     | Purpose            | Count |
| ---------------- | -------- | ------------------ | ----- |
| `app_server`     | t3.micro | Development server | 1     |
| `container_host` | t3.micro | Docker containers  | 3     |
| `kafka_broker`   | t3.micro | Kafka messaging    | 3     |
| `zookeeper`      | t3.micro | Kafka coordination | 3     |

### EBS Volumes

| Volume     | Size | Type | Encryption |
| ---------- | ---- | ---- | ---------- |
| Root (all) | 20GB | GP3  | ✅ Yes     |
| Kafka Data | 50GB | GP3  | ✅ Yes     |

### Launch Template Features

- Pre-installed Docker on container hosts
- Java pre-installed on Kafka nodes
- User data scripts for automatic setup

---

## PHASE 2: TTS & STT Services

### TTS Service (Text-to-Speech) - Port 8001

```python
# API Endpoints:
POST /synthesize    # Convert text to speech
GET  /audio/{id}    # Get generated audio
GET  /health        # Health check

# Kafka Events:
Publishes: audio.generation.completed
Consumes:  audio.generation.requested
```

### TTS Flow

```
User Request ──▶ /synthesize ──▶ Generate Audio ──▶ Upload to S3
                                      │
                                      ▼
                              Kafka: audio.generation.completed
```

### STT Service (Speech-to-Text) - Port 8002

```python
# API Endpoints:
POST /transcribe    # Convert audio to text
GET  /result/{id}   # Get transcription result
GET  /health        # Health check

# Kafka Events:
Publishes: audio.transcription.completed
Consumes:  audio.transcription.requested
```

### STT Flow

```
Audio Upload ──▶ /transcribe ──▶ Process Audio ──▶ Return Text
                                      │
                                      ▼
                              Kafka: audio.transcription.completed
```

### How Services Use EC2

```
EC2 Container Host
├── Docker Engine
│   ├── tts-service container (port 8001)
│   └── stt-service container (port 8002)
└── EBS Volume (for temp files)
```

---

# 👤 MEMBER 4: Storage & Database + Chat Service

## Phase 1: Your Infrastructure Files

- `terraform/storage.tf`
- `terraform/rds.tf`

## Phase 2: Your Microservices Files

- `phase 2/chat_service.py`

---

## PHASE 1: Storage & Database

### S3 Buckets (6 Total)

| Bucket                    | Service   | Content           |
| ------------------------- | --------- | ----------------- |
| `tts-service-storage`     | TTS       | Generated audio   |
| `stt-service-storage`     | STT       | Uploaded audio    |
| `chat-service-storage`    | Chat      | Conversation logs |
| `document-reader-storage` | Documents | PDFs, notes       |
| `quiz-service-storage`    | Quiz      | Quiz data         |
| `shared-assets`           | All       | Common resources  |

### S3 Features Enabled

- ✅ Versioning
- ✅ Server-Side Encryption (AES-256)
- ✅ Lifecycle policies (30 days cleanup)

### RDS PostgreSQL (2 Databases)

| Database                | Services    | Tables                            |
| ----------------------- | ----------- | --------------------------------- |
| `user-and-chat-db`      | User + Chat | users, conversations, messages    |
| `documents-and-quiz-db` | Docs + Quiz | documents, notes, quizzes, scores |

---

## PHASE 2: Chat Service - Port 8003

### API Endpoints

```python
POST /conversations           # Create new conversation
GET  /conversations/{id}      # Get conversation history
POST /conversations/{id}/messages  # Send message
GET  /health                  # Health check
```

### Chat Service Architecture

```python
class ChatService:
    def __init__(self):
        self.db = DatabaseConnection(...)  # From base_service.py
        self.s3 = S3Manager("chat-service-storage")
        self.kafka = KafkaManager(...)

    def create_conversation(self, user_id):
        # Insert into database
        # Publish to Kafka

    def send_message(self, conv_id, message):
        # Save to database
        # Store attachments in S3
        # Publish Kafka event
```

### Kafka Events

```
Publishes: chat.message
Consumes:  (listens for AI responses)
```

### Database Schema (user-and-chat-db)

```sql
CREATE TABLE conversations (
    id UUID PRIMARY KEY,
    user_id UUID,
    created_at TIMESTAMP,
    title TEXT
);

CREATE TABLE messages (
    id UUID PRIMARY KEY,
    conversation_id UUID REFERENCES conversations(id),
    role TEXT,  -- 'user' or 'assistant'
    content TEXT,
    created_at TIMESTAMP
);
```

---

# 👤 MEMBER 5: Lambda & Serverless + Document Reader

## Phase 1: Your Infrastructure Files

- `terraform/lambda.tf`
- `terraform/lambda_functions/` (5 Python files)

## Phase 2: Your Microservices Files

- `phase 2/document_reader_service.py`

---

## PHASE 1: Lambda Functions

### 5 Lambda Functions

| Function             | Trigger     | Purpose                         |
| -------------------- | ----------- | ------------------------------- |
| `document-processor` | S3 Event    | Process uploaded documents      |
| `cleanup-task`       | Daily 2 AM  | Delete files older than 30 days |
| `kafka-monitor`      | Every 5 min | Monitor Kafka consumer lag      |
| `scaling-decision`   | Every 5 min | Auto-scale based on CPU         |
| `audio-processor`    | S3 Event    | Handle TTS/STT completion       |

### Lambda Event Flow

```
S3 Upload ──▶ Lambda Trigger ──▶ Process ──▶ Kafka Event
                                    │
CloudWatch Schedule ──▶ Lambda ──▶ Cleanup/Monitor
```

---

## PHASE 2: Document Reader Service - Port 8004

### API Endpoints

```python
POST /documents/upload     # Upload PDF/DOCX
GET  /documents/{id}       # Get document info
GET  /documents/{id}/notes # Get generated notes
POST /documents/{id}/process  # Trigger processing
GET  /health               # Health check
```

### Document Processing Flow

```
Upload PDF ──▶ S3 Storage ──▶ Lambda Trigger ──▶ Extract Text
                                                     │
                                                     ▼
User ◄──── /notes endpoint ◄──── Generate Notes ◄────┘
```

### Integration with Lambda

```
Phase 1 Lambda                    Phase 2 Service
───────────────                   ────────────────
document-processor     ──────▶    Triggered when doc uploaded
                                  Extracts text, saves notes
                       ◄──────    Service reads processed data
```

### Kafka Events

```
Publishes: document.uploaded, document.processed, notes.generated
Consumes:  quiz.requested (to provide content for quizzes)
```

### Database Schema (documents-and-quiz-db)

```sql
CREATE TABLE documents (
    id UUID PRIMARY KEY,
    filename TEXT,
    s3_key TEXT,
    content_type TEXT,
    uploaded_at TIMESTAMP,
    processed BOOLEAN DEFAULT FALSE
);

CREATE TABLE notes (
    id UUID PRIMARY KEY,
    document_id UUID REFERENCES documents(id),
    content TEXT,
    created_at TIMESTAMP
);
```

---

# 👤 MEMBER 6: Load Balancing & Kafka + Quiz Service

## Phase 1: Your Infrastructure Files

- `terraform/alb.tf`
- `terraform/kafka.tf`
- `terraform/kafka_config.tf`

## Phase 2: Your Microservices Files

- `phase 2/quiz_service.py`

---

## PHASE 1: Application Load Balancer

### ALB Configuration

```
Internet ──▶ ALB ──▶ Target Group ──▶ EC2 Instances
               │
               └── Health Check: /health every 30s
```

### ALB Features

- Public-facing (internet accessible)
- HTTP listener on port 80
- Routes to container hosts

### Kafka Cluster (3 Brokers + 3 Zookeeper)

| Component     | Count | Purpose              |
| ------------- | ----- | -------------------- |
| Kafka Brokers | 3     | Message storage      |
| Zookeeper     | 3     | Cluster coordination |

### Kafka Topics (10 Total)

| Topic                           | Publisher       | Consumer        |
| ------------------------------- | --------------- | --------------- |
| `document.uploaded`             | Document Reader | Quiz Service    |
| `document.processed`            | Lambda          | Document Reader |
| `notes.generated`               | Document Reader | Quiz Service    |
| `quiz.requested`                | User/API        | Quiz Service    |
| `quiz.generated`                | Quiz Service    | User/API        |
| `audio.transcription.requested` | User/API        | STT Service     |
| `audio.transcription.completed` | STT Service     | User/API        |
| `audio.generation.requested`    | User/API        | TTS Service     |
| `audio.generation.completed`    | TTS Service     | User/API        |
| `chat.message`                  | Chat Service    | AI/Response     |

---

## PHASE 2: Quiz Service - Port 8005

### API Endpoints

```python
POST /quizzes/generate      # Generate quiz from document
GET  /quizzes/{id}          # Get quiz
POST /quizzes/{id}/submit   # Submit answers
GET  /quizzes/{id}/results  # Get score
GET  /health                # Health check
```

### Quiz Generation Flow

```
Document Notes ──▶ /generate ──▶ AI Creates Quiz ──▶ Store Quiz
                                                           │
User Answers ──▶ /submit ──▶ Score Calculation ──▶ Results
```

### Kafka Events

```
Consumes:  notes.generated (triggers quiz generation)
Publishes: quiz.requested, quiz.generated
```

### Database Schema (documents-and-quiz-db)

```sql
CREATE TABLE quizzes (
    id UUID PRIMARY KEY,
    document_id UUID,
    title TEXT,
    questions JSONB,
    created_at TIMESTAMP
);

CREATE TABLE quiz_attempts (
    id UUID PRIMARY KEY,
    quiz_id UUID REFERENCES quizzes(id),
    user_id UUID,
    answers JSONB,
    score INTEGER,
    submitted_at TIMESTAMP
);
```

### Event-Driven Quiz Flow

```
Document Uploaded
        │
        ▼
Kafka: document.uploaded ──▶ Document Reader processes
        │
        ▼
Kafka: notes.generated ──▶ Quiz Service listens
        │
        ▼
Quiz Service generates quiz automatically
        │
        ▼
Kafka: quiz.generated ──▶ Notify user
```

---

# 📋 Quick File Reference

## Phase 1: Terraform (Infrastructure)

| File                                | Member | Purpose                    |
| ----------------------------------- | ------ | -------------------------- |
| `vpc.tf`                            | 1      | VPC & Networking           |
| `iam.tf`, `security_groups.tf`      | 2      | Security                   |
| `compute.tf`, `launch_templates.tf` | 3      | EC2 Instances              |
| `storage.tf`, `rds.tf`              | 4      | S3 & Database              |
| `lambda.tf`, `lambda_functions/`    | 5      | Serverless                 |
| `alb.tf`, `kafka.tf`                | 6      | Load Balancing & Messaging |

## Phase 2: Python (Microservices)

| File                               | Member | Purpose                 |
| ---------------------------------- | ------ | ----------------------- |
| `docker-compose.yml`, Dockerfiles  | 1      | Container Orchestration |
| `base_service.py`, `.env.example`  | 2      | Shared Utilities        |
| `tts_service.py`, `stt_service.py` | 3      | Audio Services          |
| `chat_service.py`                  | 4      | Chat/Conversation       |
| `document_reader_service.py`       | 5      | Document Processing     |
| `quiz_service.py`                  | 6      | Quiz Generation         |

---

# 🎯 Discussion Guide

When presenting your section:

1. **Phase 1 (Infrastructure)**

   - What AWS service you implemented
   - Why it's needed in the architecture
   - Show the Terraform code
   - How it connects to other components

2. **Phase 2 (Microservices)**

   - What your service does
   - API endpoints it provides
   - How it uses Phase 1 infrastructure (S3, RDS, Kafka)
   - Kafka events it publishes/consumes

3. **Integration Points**
   - How your Phase 1 work enables your Phase 2 service
   - How your service communicates with others
