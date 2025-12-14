# 🎯 Basant's Complete Discussion Guide

## Load Balancing, Kafka & Quiz Service

> **Your Role**: You are responsible for the **traffic management** (ALB) and **event-driven messaging** (Kafka) that connects ALL microservices together, plus the **Quiz Service**.

---

## 📑 Table of Contents

1. [Your Files Summary](#your-files-summary)
2. [PART 1: What is an Application Load Balancer?](#part-1-what-is-an-application-load-balancer)
3. [PART 2: What is Kafka?](#part-2-what-is-kafka)
4. [PART 3: Your Terraform Code Explained](#part-3-your-terraform-code-explained)
5. [PART 4: Quiz Service Deep Dive](#part-4-quiz-service-deep-dive)
6. [PART 5: How Your Work Connects to Other Members](#part-5-how-your-work-connects-to-other-members)
7. [PART 6: Discussion Questions & Answers](#part-6-discussion-questions--answers)

---

## Your Files Summary

| File               | Location                      | Lines | Purpose                                           |
| ------------------ | ----------------------------- | ----- | ------------------------------------------------- |
| `alb.tf`           | `terraform/`                  | 297   | Application Load Balancer with path-based routing |
| `kafka_config.tf`  | `terraform/`                  | 218   | Kafka topics, configuration, connection info      |
| `kafka_monitor.py` | `terraform/lambda_functions/` | 235   | Lambda that monitors Kafka health                 |
| `quiz_service.py`  | `phase 2/`                    | 355   | Quiz microservice (Flask API)                     |

---

# PART 1: What is an Application Load Balancer?

## Simple Explanation

Think of an ALB like a **hotel receptionist**:

- Guests (requests) arrive at the front desk (ALB)
- The receptionist checks which room (service) they need
- Guests are directed to the right room
- If a room is "under maintenance" (unhealthy), guests are sent elsewhere

## Technical Definition

An **Application Load Balancer (ALB)** is an AWS service that:

1. **Receives** incoming HTTP/HTTPS requests from the internet
2. **Inspects** the request (URL path, headers, etc.)
3. **Routes** to the appropriate backend service
4. **Monitors** backend health and removes unhealthy targets

## Visual Diagram

```
                            INTERNET
                               │
                               ▼
┌──────────────────────────────────────────────────────────────┐
│                    APPLICATION LOAD BALANCER                  │
│                    (api-gateway-alb)                         │
│                                                              │
│  ┌─────────────────────────────────────────────────────────┐│
│  │                   LISTENER (Port 80)                     ││
│  │                                                          ││
│  │   Receives ALL incoming HTTP requests                    ││
│  └─────────────────────────────────────────────────────────┘│
│                            │                                 │
│             ┌──────────────┼──────────────────┐             │
│             │              │                  │             │
│             ▼              ▼                  ▼             │
│  ┌─────────────┐  ┌─────────────┐   ┌─────────────┐        │
│  │ /api/tts/* │  │ /api/quiz/*│   │ /api/chat/*│        │
│  │  Rule #1   │  │  Rule #5   │   │  Rule #3   │  ...    │
│  └──────┬──────┘  └──────┬──────┘   └──────┬──────┘        │
│         │                │                 │               │
└─────────┼────────────────┼─────────────────┼───────────────┘
          │                │                 │
          ▼                ▼                 ▼
   ┌────────────┐   ┌────────────┐   ┌────────────┐
   │ TTS Target │   │Quiz Target │   │Chat Target │
   │   Group    │   │   Group    │   │   Group    │
   │ Port 8001  │   │ Port 8005  │   │ Port 8003  │
   └─────┬──────┘   └─────┬──────┘   └─────┬──────┘
         │                │                │
         ▼                ▼                ▼
   ┌─────────┐      ┌─────────┐      ┌─────────┐
   │   EC2   │      │   EC2   │      │   EC2   │
   │ Docker  │      │ Docker  │      │ Docker  │
   └─────────┘      └─────────┘      └─────────┘
```

## Key ALB Components

| Component          | What It Does                    | Analogy                 |
| ------------------ | ------------------------------- | ----------------------- |
| **Security Group** | Firewall rules (who can access) | Building security gate  |
| **Listener**       | Listens on a port (80/443)      | Receptionist desk       |
| **Target Group**   | Collection of backend servers   | Department of employees |
| **Health Check**   | Tests if backends are alive     | Daily attendance check  |
| **Listener Rule**  | Routes based on URL path        | Directory sign          |

## Why ALB Instead of Direct Access?

| Without ALB                     | With ALB              |
| ------------------------------- | --------------------- |
| ❌ Each service needs public IP | ✅ Single entry point |
| ❌ No health monitoring         | ✅ Automatic failover |
| ❌ Manual traffic distribution  | ✅ Load balancing     |
| ❌ Complex routing              | ✅ Path-based routing |
| ❌ No SSL termination           | ✅ HTTPS handling     |

---

# PART 2: What is Kafka?

## Simple Explanation

Think of Kafka like a **post office**:

- Services drop letters (events) in mailboxes (topics)
- The post office stores them reliably
- Other services pick up mail when ready
- If recipient is busy, mail waits safely

## Technical Definition

**Apache Kafka** is a distributed event streaming platform that:

1. **Publishes** events from producer services
2. **Stores** events reliably across multiple nodes
3. **Delivers** events to consumer services
4. **Decouples** services from each other

## Visual Diagram

```
┌────────────────────────────────────────────────────────────────────┐
│                         KAFKA CLUSTER                               │
│                                                                     │
│  ┌───────────────────────────────────────────────────────────────┐ │
│  │                        TOPICS                                  │ │
│  │                                                                │ │
│  │  ┌──────────────────┐  ┌──────────────────┐  ┌──────────────┐ │ │
│  │  │ document.uploaded│  │  quiz.generated  │  │ chat.message │ │ │
│  │  │   Partition 0    │  │   Partition 0    │  │ Partition 0  │ │ │
│  │  │   Partition 1    │  │   Partition 1    │  │ Partition 1  │ │ │
│  │  │   Partition 2    │  │   Partition 2    │  │ Partition 2  │ │ │
│  │  └──────────────────┘  └──────────────────┘  └──────────────┘ │ │
│  └───────────────────────────────────────────────────────────────┘ │
│                                                                     │
│  ┌─────────────┐  ┌─────────────┐  ┌─────────────┐                 │
│  │   Broker 1  │  │   Broker 2  │  │   Broker 3  │                 │
│  │  10.0.30.X  │  │  10.0.30.X  │  │  10.0.31.X  │                 │
│  │   :9092     │  │   :9092     │  │   :9092     │                 │
│  └──────┬──────┘  └──────┬──────┘  └──────┬──────┘                 │
│         │                │                │                         │
│         └────────────────┼────────────────┘                         │
│                          │                                          │
│                    ┌─────▼─────┐                                    │
│                    │ ZOOKEEPER │                                    │
│                    │ (3 nodes) │                                    │
│                    └───────────┘                                    │
└────────────────────────────────────────────────────────────────────┘

PRODUCERS                                           CONSUMERS
─────────                                           ─────────
┌─────────────┐                                    ┌─────────────┐
│  Document   │──── document.uploaded ────────────▶│    Quiz     │
│   Reader    │                                    │   Service   │
└─────────────┘                                    └─────────────┘

┌─────────────┐                                    ┌─────────────┐
│    Quiz     │──── quiz.generated ───────────────▶│Notification │
│   Service   │                                    │   Service   │
└─────────────┘                                    └─────────────┘
```

## Kafka Key Concepts

| Term               | Definition                  | Analogy                        |
| ------------------ | --------------------------- | ------------------------------ |
| **Topic**          | Category of messages        | Mailbox labeled "Bills"        |
| **Partition**      | Parallel lanes within topic | Multiple postal workers        |
| **Broker**         | Kafka server node           | Post office branch             |
| **Producer**       | Sends messages              | Person mailing letter          |
| **Consumer**       | Reads messages              | Person checking mailbox        |
| **Consumer Group** | Team of consumers           | Department reading shared mail |
| **Offset**         | Position in partition       | Page number in book            |
| **Replication**    | Copies across brokers       | Backup file copies             |
| **Zookeeper**      | Cluster coordinator         | Post office manager            |

## Your 10 Kafka Topics (from kafka_config.tf)

| Topic                           | Producer        | Consumer        | Purpose              |
| ------------------------------- | --------------- | --------------- | -------------------- |
| `document.uploaded`             | Document Reader | Lambda, Quiz    | New doc notification |
| `document.processed`            | Lambda          | Document Reader | Processing complete  |
| `notes.generated`               | Document Reader | Quiz Service    | Notes ready          |
| `chat.message`                  | Chat Service    | AI Backend      | Chat messages        |
| `quiz.requested`                | Student/API     | Quiz Service    | Student starts quiz  |
| `quiz.generated`                | Quiz Service    | Notification    | Quiz created         |
| `audio.transcription.requested` | API             | STT Service     | Audio to text        |
| `audio.transcription.completed` | STT Service     | API             | Transcription done   |
| `audio.generation.requested`    | API             | TTS Service     | Text to audio        |
| `audio.generation.completed`    | TTS Service     | API             | Audio ready          |

## Why Kafka Instead of Direct HTTP Calls?

| Direct HTTP Calls                  | Kafka Events                               |
| ---------------------------------- | ------------------------------------------ |
| ❌ If target is down, sender fails | ✅ Messages wait in queue                  |
| ❌ Tight coupling between services | ✅ Services are independent                |
| ❌ No replay capability            | ✅ Events can be replayed                  |
| ❌ Synchronous (slow)              | ✅ Asynchronous (fast)                     |
| ❌ Hard to add new consumers       | ✅ Add consumers without changing producer |

---

# PART 3: Your Terraform Code Explained

## File: `alb.tf` (297 lines)

### Section 1: Security Group (Lines 7-36)

```hcl
resource "aws_security_group" "alb_sg" {
  name   = "alb-sg"
  vpc_id = aws_vpc.main.id      # Links to Stitch's VPC!

  # PUBLIC ACCESS - Anyone on internet can send HTTP
  ingress {
    from_port   = 80             # HTTP port
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]  # 0.0.0.0/0 = ANYWHERE
  }

  # HTTPS for future SSL
  ingress {
    from_port   = 443            # HTTPS port
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # OUTBOUND - ALB can send to anywhere
  egress {
    from_port   = 0              # All ports
    to_port     = 0
    protocol    = "-1"           # All protocols
    cidr_blocks = ["0.0.0.0/0"]
  }
}
```

**Key Points:**

- `vpc_id = aws_vpc.main.id` → **Links to Stitch's VPC work!**
- `cidr_blocks = ["0.0.0.0/0"]` → Open to entire internet (required for public API)
- Both 80 (HTTP) and 443 (HTTPS) allowed

### Section 2: The Load Balancer (Lines 38-47)

```hcl
resource "aws_lb" "api_gw_alb" {
  name               = "api-gateway-alb"
  internal           = false              # FALSE = internet-facing!
  load_balancer_type = "application"      # Layer 7 (HTTP aware)
  security_groups    = [aws_security_group.alb_sg.id]
  subnets            = aws_subnet.public[*].id  # Stitch's PUBLIC subnets
}
```

**Key Points:**

- `internal = false` → Can receive traffic from internet
- `subnets = aws_subnet.public[*].id` → **Uses Stitch's public subnets!**
- `load_balancer_type = "application"` → Can route based on URL path

### Section 3: Target Groups (Lines 49-176)

Each microservice gets its own target group. Example for Quiz:

```hcl
resource "aws_lb_target_group" "quiz_tg" {
  name     = "quiz-service-tg"
  port     = 8005                # Quiz Service port!
  protocol = "HTTP"
  vpc_id   = aws_vpc.main.id

  health_check {
    healthy_threshold   = 2      # 2 successes = healthy
    unhealthy_threshold = 2      # 2 failures = unhealthy
    timeout             = 3      # Wait 3 seconds
    interval            = 30     # Check every 30 seconds
    path                = "/health"  # Quiz Service implements this!
    matcher             = "200-299"  # Success if 2xx response
  }

  deregistration_delay = 30      # Wait 30s before removing instance
}
```

### Section 4: Path-Based Routing Rules (Lines 194-277)

```hcl
# Route /api/quiz/* to Quiz Service
resource "aws_lb_listener_rule" "quiz" {
  listener_arn = aws_lb_listener.front_end.arn
  priority     = 5                           # Rule order

  action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.quiz_tg.arn
  }

  condition {
    path_pattern {
      values = ["/api/quiz/*"]               # Match this URL pattern
    }
  }
}
```

**All Routing Rules:**
| Priority | Path Pattern | Target Service |
|----------|--------------|----------------|
| 1 | `/api/tts/*` | TTS Service (8001) |
| 2 | `/api/stt/*` | STT Service (8002) |
| 3 | `/api/chat/*` | Chat Service (8003) |
| 4 | `/api/document/*` | Document Reader (8004) |
| 5 | `/api/quiz/*` | Quiz Service (8005) |

---

## File: `kafka_config.tf` (218 lines)

### Section 1: Topic Definitions (Lines 12-82)

```hcl
locals {
  kafka_brokers_string = "kafka-broker-1:9092,kafka-broker-2:9092,kafka-broker-3:9092"

  kafka_topics = {
    "document.uploaded" = {
      partitions         = 3    # Parallel processing lanes
      replication_factor = 3    # Copies on 3 brokers
      retention_ms       = 604800000  # 7 days (604800000 ms)
    }
    # ... 9 more topics
  }
}
```

**Key Settings Explained:**

- `partitions = 3` → 3 parallel consumers can read simultaneously
- `replication_factor = 3` → Data copied to ALL 3 brokers (survives 2 failures)
- `retention_ms = 604800000` → Keep messages for 7 days

### Section 2: Data Sources (Lines 89-111)

```hcl
# Find all running Kafka brokers by tag
data "aws_instances" "kafka_brokers" {
  filter {
    name   = "tag:Name"
    values = ["kafka-broker-*"]    # Noureen creates these!
  }

  filter {
    name   = "instance-state-name"
    values = ["running"]
  }
}
```

**Links to Noureen's work!** She creates EC2 instances tagged `kafka-broker-*`

### Section 3: Outputs for Other Services (Lines 176-199)

```hcl
output "kafka_client_config" {
  value = {
    bootstrap_servers = local.kafka_brokers_string

    producer = {
      acks             = "all"    # Wait for ALL replicas to confirm
      compression_type = "snappy" # Compress messages
      retries          = 3        # Retry 3 times on failure
    }

    consumer = {
      auto_offset_reset   = "earliest"  # Start from beginning if new
      enable_auto_commit  = false       # Manual commit for safety
    }
  }
}
```

**These outputs are used by:**

- Ramez's Lambda functions
- All Phase 2 microservices

---

## File: `kafka_monitor.py` (235 lines) - Lambda Function

This Lambda function monitors Kafka cluster health. **It runs every 5 minutes** via CloudWatch Events.

### What It Does

```
┌─────────────────────────────────────────────────────────────┐
│                   KAFKA MONITOR LAMBDA                       │
│                   (Runs every 5 minutes)                     │
│                                                              │
│   1. CHECK BROKER CONNECTIVITY                               │
│      ─────────────────────────                               │
│      For each broker (3 total):                              │
│      - Try TCP connection to port 9092                       │
│      - Record response time                                  │
│      - Mark healthy/unhealthy                                │
│                                                              │
│   2. CHECK TOPIC STATUS                                      │
│      ────────────────────                                    │
│      For each topic (10 total):                              │
│      - Check consumer lag                                    │
│      - Monitor messages per minute                           │
│                                                              │
│   3. SEND ALERTS                                             │
│      ───────────                                             │
│      If lag > 1000 messages: WARNING                         │
│      If broker unreachable: ALERT                            │
└─────────────────────────────────────────────────────────────┘
```

### Code Breakdown

#### Environment Variables (Lines 15-21)

```python
ENVIRONMENT = os.environ.get('ENVIRONMENT', 'dev')
KAFKA_BROKERS = os.environ.get('KAFKA_BROKERS', 'kafka-broker-1:9092,kafka-broker-2:9092,kafka-broker-3:9092')
ALERT_THRESHOLD = int(os.environ.get('ALERT_THRESHOLD', '1000'))

# Parse broker list into array
BROKER_LIST = [broker.strip() for broker in KAFKA_BROKERS.split(',')]
```

- `KAFKA_BROKERS` → Comes from YOUR `kafka_config.tf` outputs!
- `ALERT_THRESHOLD = 1000` → Alert if consumer lag exceeds 1000 messages

#### Main Handler (Lines 38-118)

```python
def handler(event, context):
    """Main Lambda handler - runs every 5 minutes"""

    monitoring_results = {
        'broker_status': [],     # Status of each broker
        'topic_status': [],      # Status of each topic
        'alerts': [],            # Any problems found
        'overall_health': 'healthy'
    }

    # Step 1: Check each Kafka broker
    for broker in BROKER_LIST:
        broker_status = check_broker_connectivity(broker)
        monitoring_results['broker_status'].append(broker_status)

        if broker_status['status'] != 'healthy':
            monitoring_results['overall_health'] = 'degraded'
            monitoring_results['alerts'].append({
                'type': 'broker_unhealthy',
                'broker': broker,
                'message': broker_status.get('error', 'Unknown error')
            })

    # Step 2: Check each Kafka topic
    for topic in KAFKA_TOPICS:
        topic_status = check_topic_status(topic)

        # Alert if consumer lag too high
        if topic_status.get('consumer_lag', 0) > ALERT_THRESHOLD:
            monitoring_results['alerts'].append({
                'type': 'high_consumer_lag',
                'topic': topic,
                'lag': topic_status['consumer_lag']
            })

    return {
        'statusCode': 200,
        'body': json.dumps(monitoring_results)
    }
```

#### Broker Connectivity Check (Lines 121-177)

```python
def check_broker_connectivity(broker_address):
    """Check if a Kafka broker is reachable via TCP"""

    # Parse host:port
    host, port = broker_address.split(':')

    # Try TCP connection with 5 second timeout
    sock = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
    sock.settimeout(5)

    result = sock.connect_ex((host, int(port)))  # 0 = success

    if result == 0:
        return {'status': 'healthy', 'response_time_ms': ...}
    else:
        return {'status': 'unreachable', 'error': 'Connection failed'}
```

#### Topic Status Check (Lines 180-209)

```python
def check_topic_status(topic_name):
    """Check consumer lag for a topic"""

    # In production, uses kafka-python library
    # Currently returns simulated data
    return {
        'topic': topic_name,
        'status': 'active',
        'partition_count': 3,
        'consumer_lag': random.randint(0, 500),  # Messages waiting
        'messages_per_minute': random.randint(10, 100)
    }
```

### How Kafka Monitor Uses Your Config

| kafka_config.tf Output    | Used In kafka_monitor.py  |
| ------------------------- | ------------------------- |
| `kafka_bootstrap_servers` | `KAFKA_BROKERS` env var   |
| `kafka_topics`            | `KAFKA_TOPICS` list       |
| `kafka_env_variables`     | Lambda environment config |

---

# PART 4: Quiz Service Deep Dive

## Key Endpoints

| Endpoint                         | Method | Purpose                    |
| -------------------------------- | ------ | -------------------------- |
| `/health`                        | GET    | ALB health check           |
| `/api/quiz/quizzes`              | POST   | Create new quiz            |
| `/api/quiz/quizzes/{id}`         | GET    | Get quiz details           |
| `/api/quiz/quizzes/{id}/attempt` | POST   | Start a quiz attempt       |
| `/api/quiz/attempts/{id}/submit` | POST   | Submit answers & get score |
| `/api/quiz/leaderboard`          | GET    | Get quiz rankings          |

## Request Flow Example

```
1. Student clicks "Take Quiz"
        │
        ▼
2. Frontend sends: POST /api/quiz/quizzes/{id}/attempt
        │
        ▼
3. ALB receives request, checks path = /api/quiz/*
        │
        ▼
4. ALB routes to Quiz Target Group (port 8005)
        │
        ▼
5. quiz_service.py handles request:
   - Creates attempt_id
   - Publishes to Kafka: quiz.requested
   - Returns attempt details
        │
        ▼
6. Student answers questions
        │
        ▼
7. Frontend sends: POST /api/quiz/attempts/{id}/submit
        │
        ▼
8. quiz_service.py:
   - Calculates score
   - Publishes to Kafka: quiz.generated
   - Returns score + feedback
```

---

# PART 5: How Your Work Connects to Other Members

## Connection Diagram

```
┌─────────────────────────────────────────────────────────────────────┐
│                        YOUR WORK (BASANT)                            │
│                                                                      │
│   ┌─────────────────┐                 ┌──────────────────────┐      │
│   │      ALB        │                 │       KAFKA          │      │
│   │   (alb.tf)      │                 │  (kafka_config.tf)   │      │
│   └────────┬────────┘                 └───────────┬──────────┘      │
└────────────┼──────────────────────────────────────┼─────────────────┘
             │                                      │
             ├──────────────────┬───────────────────┤
             │                  │                   │
┌────────────▼───────┐ ┌───────▼────────┐ ┌───────▼─────────┐
│   STITCH (VPC)     │ │  NOUREEN (EC2) │ │   RAMEZ (Lambda)│
│                    │ │                │ │                 │
│ - Public subnets   │ │ - Container    │ │ - kafka_monitor │
│   for ALB          │ │   hosts run    │ │   uses Kafka    │
│ - Private subnets  │ │   microservices│ │   config        │
│   for targets      │ │ - Kafka brokers│ │ - document_     │
│                    │ │   (3 nodes)    │ │   processor     │
└────────────────────┘ └────────────────┘ └─────────────────┘

┌────────────────────┐ ┌────────────────┐
│   NADIRA (Storage) │ │   MARC (IAM)   │
│                    │ │                │
│ - RDS database     │ │ - Security     │
│   for quiz_service │ │   groups allow │
│ - S3 for quiz      │ │   ALB traffic  │
│   attachments      │ │                │
└────────────────────┘ └────────────────┘
```

## Detailed Connections

### 🔗 Connection to Stitch (VPC)

| Your Resource    | Uses From Stitch                                       |
| ---------------- | ------------------------------------------------------ |
| `alb.tf` line 44 | `aws_subnet.public[*].id` - ALB goes in public subnets |
| `alb.tf` line 10 | `aws_vpc.main.id` - ALB in main VPC                    |

**Why?** ALB must be in PUBLIC subnets to receive internet traffic. Stitch creates the subnets.

### 🔗 Connection to Noureen (EC2)

| Your Resource     | Uses From Noureen                         |
| ----------------- | ----------------------------------------- |
| Target Groups     | Route to EC2 instances running Docker     |
| `kafka_config.tf` | References `kafka-broker-*` EC2 instances |

**Why?** Your ALB routes to EC2 instances that Noureen creates. Kafka brokers run on her EC2s.

### 🔗 Connection to Ramez (Lambda)

| Your Resource                    | Used By Ramez                     |
| -------------------------------- | --------------------------------- |
| `kafka_bootstrap_servers` output | Lambda functions connect to Kafka |
| `kafka_topics` output            | Lambda knows which topics exist   |
| `kafka_env_variables` output     | Lambda environment configuration  |

**Why?** Ramez's `kafka_monitor` Lambda uses your Kafka configuration to monitor the cluster.

### 🔗 Connection to Nadira (Storage)

| Quiz Service Uses           | From Nadira                      |
| --------------------------- | -------------------------------- |
| `documents-and-quiz-db` RDS | Stores quizzes, attempts, scores |
| `quiz-service-storage` S3   | Stores quiz attachments/media    |

**Why?** Quiz Service saves data to database and files to S3 that Nadira provisions.

### 🔗 Connection to Marc (Security)

| Your Resource               | Uses From Marc                        |
| --------------------------- | ------------------------------------- |
| `aws_security_group.alb_sg` | Must allow traffic from Marc's app_sg |
| Network flow                | Marc's security rules allow ALB → EC2 |

**Why?** Marc's security groups control what traffic flows where. Your ALB can only reach EC2s if Marc allows it.

---

# PART 6: Discussion Questions & Answers

## About ALB

**Q: Why do we need a load balancer?**

> A: It provides a single entry point for all 5 microservices, distributes traffic, monitors health, and handles failover automatically. Without it, each service would need its own public IP and manual management.

**Q: What happens if one EC2 instance fails?**

> A: The ALB's health check detects the failure (2 failed /health calls in 60 seconds), removes it from the target group, and routes all traffic to healthy instances. Users never see the failure.

**Q: Why path-based routing?**

> A: It allows one URL (api-gateway-alb.aws.com) to serve all 5 services. Request to /api/quiz/_ goes to Quiz, /api/tts/_ goes to TTS, etc. Simpler than managing 5 different URLs.

**Q: Why is the ALB in public subnets?**

> A: It must receive traffic from the internet. Private subnets have no route from the internet. The backends (EC2s) stay in private subnets for security - only ALB can reach them.

## About Kafka

**Q: Why use Kafka instead of direct API calls between services?**

> A: Decoupling! If Quiz Service is down, Document Reader can still publish to Kafka. Messages wait until Quiz Service is back. With direct calls, Document Reader would fail.

**Q: Why 3 Kafka brokers?**

> A: Fault tolerance. With replication_factor=3, data is copied to all 3 brokers. If 2 fail, we still have 1 copy. Also enables maintenance without downtime.

**Q: What is Zookeeper?**

> A: Kafka's cluster manager. It tracks which broker is leader for each partition, handles broker failures, and stores topic metadata. Kafka can't work without it.

**Q: What do partitions do?**

> A: Enable parallel processing. With 3 partitions, 3 consumers can read simultaneously. More partitions = higher throughput.

**Q: What is replication_factor?**

> A: How many brokers have a copy of each message. With 3, every message exists on 3 brokers. If 2 die, data survives.

## About Quiz Service

**Q: How does Quiz Service connect to the database?**

> A: Uses `DatabaseConnection` from `base_service.py` (Marc's work). Connection details come from environment variables that point to Nadira's RDS endpoint.

**Q: How does ALB know Quiz Service is healthy?**

> A: ALB calls `/health` endpoint every 30 seconds. If it returns HTTP 200, the instance is marked healthy. If 2 checks fail, it's removed from rotation.

**Q: What Kafka events does Quiz Service publish?**

> A: `quiz.requested` (when student starts) and `quiz.generated` (when quiz created or submitted). Other services can subscribe to these for notifications.

---

## 🎤 Quick Presentation Points

1. **"I handle the traffic management for the entire platform"** - ALB routes all API requests
2. **"I handle the event-driven communication"** - Kafka connects all services
3. **"My Quiz Service is the final step in the learning flow"** - Document → Notes → Quiz
4. **"Everything I build connects to everyone else's work"** - VPC, EC2, Lambda, Storage, Security

---

_This guide was created specifically for Basant's project discussion._
