# Cloud-Based Learning Platform - Complete Project Walkthrough

This guide explains everything about the project implementation step by step, perfect for your discussion.

---

## 👥 Team Member Responsibilities

> **Each member should read their section in `TEAM_MEMBER_GUIDE.md` for full details**

| Member        | Phase 1 (Infrastructure) | Phase 2 (Microservices)  |
| ------------- | ------------------------ | ------------------------ |
| **Stitch**    | VPC & Networking         | Docker & Deployment      |
| **Marc**      | IAM & Security           | Base Service Integration |
| **Noureen**   | Compute & EC2            | TTS & STT Services       |
| **Nadira**    | Storage & Database       | Chat Service             |
| **Ramez**     | Lambda & Serverless      | Document Reader Service  |
| **Basant** 🎯 | Load Balancing & Kafka   | Quiz Service             |

> 🎯 = Highlighted sections below marked with **[BASANT]** tag

---

## 📋 Project Overview

Your project implements **Phase 1: AWS Infrastructure Layer** of a Cloud-Based Learning Platform using **Terraform** (Infrastructure as Code). The platform is designed to host AI-powered educational microservices including:

- **TTS Service** - Text-to-Speech conversion
- **STT Service** - Speech-to-Text transcription
- **Chat Service** - Conversational AI
- **Document Reader** - Document processing and note generation
- **Quiz Service** - Quiz generation from documents

---

## 🎓 AWS Concepts Explained

Before diving into the implementation, let's understand **what each AWS service is** and **why we need it**.

---

### 🔐 IAM (Identity and Access Management)

#### What Is It?

IAM is AWS's **permission system**. Think of it as the security guard of your AWS account. It controls:

- **Who** can access your AWS resources (authentication)
- **What** they can do with those resources (authorization)

#### Key Components

| Component  | Description                                            | Real-World Analogy                             |
| ---------- | ------------------------------------------------------ | ---------------------------------------------- |
| **User**   | A person or application that interacts with AWS        | Employee with an ID badge                      |
| **Group**  | Collection of users with same permissions              | Department (all Marketing gets same access)    |
| **Role**   | Set of permissions that can be "assumed"               | A contractor badge that gives temporary access |
| **Policy** | JSON document defining what actions are allowed/denied | A rule book                                    |

#### Why Do We Need It?

- **Security**: Without IAM, anyone with AWS credentials could delete your entire infrastructure
- **Least Privilege**: Each service gets ONLY the permissions it needs
- **Auditability**: Track who did what and when
- **No Hardcoded Credentials**: EC2 instances use roles instead of passwords

#### In Our Project

```
EC2 Instance → Assumes "ec2_app_role" → Has S3 access policy → Can read/write to S3
Lambda Function → Assumes "lambda_exec_role" → Can write logs to CloudWatch
```

---

### 🌐 VPC (Virtual Private Cloud)

#### What Is It?

A VPC is your **own private network** inside AWS. Imagine renting a floor in a massive data center - you get to decide how to arrange the rooms, who can enter, and how traffic flows.

#### Key Concepts

```mermaid
graph TB
    subgraph "VPC (Your Private Network) - 10.0.0.0/16"
        subgraph "AZ 1"
            PS1[Public Subnet<br/>10.0.1.0/24]
            PRS1[Private Subnet<br/>10.0.10.0/24]
        end
        subgraph "AZ 2"
            PS2[Public Subnet<br/>10.0.2.0/24]
            PRS2[Private Subnet<br/>10.0.11.0/24]
        end
    end
    Internet((Internet)) --> IGW[Internet Gateway]
    IGW --> PS1
    IGW --> PS2
    PS1 --> NAT1[NAT Gateway]
    NAT1 --> PRS1
```

| Concept            | What It Is                           | Analogy                           |
| ------------------ | ------------------------------------ | --------------------------------- |
| **VPC**            | Your private network in AWS          | Your own floor in a building      |
| **Subnet**         | A subdivision of your VPC            | Rooms on your floor               |
| **Public Subnet**  | Has direct internet access           | Reception area (visitors welcome) |
| **Private Subnet** | No direct internet access            | Server room (employees only)      |
| **CIDR Block**     | IP address range (e.g., 10.0.0.0/16) | Your building's address range     |

#### Why Do We Need It?

- **Isolation**: Your resources are completely separate from other AWS customers
- **Security**: Control exactly what can communicate with what
- **Network Design**: Separate public-facing services from internal ones
- **Compliance**: Required for many security standards (PCI-DSS, HIPAA)

#### In Our Project

We have 4 types of subnets:

1. **Public** (10.0.1-2.0/24): Load balancers that face the internet
2. **Private** (10.0.10-11.0/24): Container hosts running our apps
3. **Data** (10.0.20-21.0/24): Databases (completely isolated)
4. **Kafka** (10.0.30-31.0/24): Message brokers (internal only)

---

### 🌍 Internet Gateway

#### What Is It?

A door between your VPC and the public internet. Without it, nothing in your VPC can reach the internet.

#### Why Do We Need It?

- Users need to access your application
- Public subnets need a path to the internet
- It's like the main entrance to your building

---

### 🔀 NAT Gateway

#### What Is It?

**Network Address Translation Gateway** - allows resources in private subnets to access the internet WITHOUT being directly accessible from the internet.

#### How It Works

```
Private EC2 → NAT Gateway → Internet Gateway → Internet → Software Updates
     ↑                                                           |
     └───────────────── Response comes back ─────────────────────┘
```

#### Why Do We Need It?

- Private instances need to download updates, packages, connect to external APIs
- But we DON'T want anyone from the internet to connect TO them
- It's like a one-way door - you can go out, but nobody can come in

#### In Our Project

We have 2 NAT Gateways (one per Availability Zone) for high availability.

---

### 🖥️ EC2 (Elastic Compute Cloud)

#### What Is It?

EC2 is **virtual machines (servers) in the cloud**. Instead of buying physical hardware, you rent computing power by the hour/second.

#### Key Concepts

| Term               | Meaning                                                          |
| ------------------ | ---------------------------------------------------------------- |
| **Instance**       | A single virtual machine                                         |
| **Instance Type**  | Size/power of the VM (e.g., t3.micro = small, m5.xlarge = large) |
| **AMI**            | Amazon Machine Image - the operating system template             |
| **Key Pair**       | SSH keys to log into your instance                               |
| **Security Group** | Firewall rules for the instance                                  |

#### Instance Types Explained

```
t3.micro = 2 vCPU, 1 GB RAM    → Good for testing, free tier
t3.medium = 2 vCPU, 4 GB RAM   → Good for light production
m5.xlarge = 4 vCPU, 16 GB RAM  → Good for heavy workloads
```

#### Why Do We Need It?

- **Scalability**: Spin up 100 servers in minutes, shut them down when done
- **Cost**: Pay only for what you use
- **Flexibility**: Choose exact CPU, RAM, storage you need
- **Global**: Deploy in any region worldwide

#### In Our Project

| Instance          | Purpose                                  | Count |
| ----------------- | ---------------------------------------- | ----- |
| Container Hosts   | Run Docker containers with microservices | 3     |
| Kafka Brokers     | Handle message queuing                   | 3     |
| Zookeeper Nodes   | Coordinate Kafka cluster                 | 3     |
| All-in-One Server | Development/testing                      | 1     |

---

### 💾 EBS (Elastic Block Store)

#### What Is It?

EBS is **persistent storage for EC2** - like a hard drive that you attach to your virtual machine.

#### Key Concepts

| Type        | Speed            | Cost      | Use Case                    |
| ----------- | ---------------- | --------- | --------------------------- |
| **gp3**     | Fast (3000 IOPS) | Moderate  | General purpose, our choice |
| **gp2**     | Fast             | Moderate  | Previous generation         |
| **io1/io2** | Very Fast        | Expensive | Databases needing high I/O  |
| **st1**     | Slow             | Cheap     | Big data, infrequent access |

#### Why Do We Need It?

- **Persistence**: Data survives instance restarts (unlike instance storage)
- **Snapshots**: Backup your data to S3 automatically
- **Encryption**: Data encrypted at rest
- **Flexibility**: Resize volumes without downtime

#### In Our Project

- Container hosts: 20GB GP3 for Docker images
- Kafka brokers: 20GB root + 50GB for message data
- Zookeeper: 10GB for coordination data

---

### 📦 S3 (Simple Storage Service)

#### What Is It?

S3 is **object storage** - think of it as unlimited cloud storage for files (images, videos, documents, backups).

#### Key Concepts

| Term           | Meaning                               |
| -------------- | ------------------------------------- |
| **Bucket**     | A container for files (like a folder) |
| **Object**     | A file stored in S3                   |
| **Key**        | The file path/name within a bucket    |
| **Versioning** | Keep all versions of a file           |

#### S3 vs EBS vs EFS

```
S3 (Object Storage):
- Store files accessed via HTTP
- Unlimited storage
- Great for: Images, videos, backups, static websites

EBS (Block Storage):
- Attached to one EC2 instance
- Like a hard drive
- Great for: Databases, operating systems

EFS (File Storage):
- Shared between multiple EC2s
- Like a network drive
- Great for: Shared application data
```

#### Why Do We Need It?

- **Durability**: 99.999999999% (11 nines) - virtually impossible to lose data
- **Scalability**: Store petabytes without planning
- **Cost**: Very cheap compared to EBS
- **Integration**: Works with almost every AWS service

#### In Our Project

6 Buckets with isolation per service:
| Bucket | Stores |
|--------|--------|
| tts-service-storage | Generated audio files |
| stt-service-storage | Uploaded audio for transcription |
| chat-service-storage | Conversation histories |
| document-reader-storage | PDFs, documents, notes |
| quiz-service-storage | Quiz templates and responses |
| shared-assets | Static files, backups |

---

### 🗃️ RDS (Relational Database Service)

#### What Is It?

RDS is a **managed database service**. AWS handles backups, updates, and maintenance - you just use the database.

#### Supported Databases

- PostgreSQL ← Our choice
- MySQL
- MariaDB
- Oracle
- SQL Server
- Aurora (AWS's cloud-native DB)

#### RDS vs Installing DB on EC2

| Aspect                | RDS               | DB on EC2      |
| --------------------- | ----------------- | -------------- |
| **Backups**           | Automatic         | You manage     |
| **Updates**           | Automatic         | You manage     |
| **Scaling**           | One click         | Manual work    |
| **High Availability** | Built-in Multi-AZ | You configure  |
| **Cost**              | Slightly higher   | Slightly lower |
| **Effort**            | Minimal           | Significant    |

#### Why Do We Need It?

- **Less Ops Work**: No patching, no backup scripts
- **High Availability**: Multi-AZ failover is automatic
- **Security**: Encryption, network isolation built-in
- **Performance**: Read replicas for scaling

#### In Our Project

- Engine: PostgreSQL 15
- Instance: db.t3.micro (Free Tier)
- Storage: 20GB GP2
- Located in: Data subnets (private)
- Access: Only from app servers (via security group)

---

### ⚖️ ELB (Elastic Load Balancer)

#### What Is It?

A load balancer **distributes incoming traffic** across multiple servers. If one server is busy or fails, traffic goes to others.

#### Types of Load Balancers

| Type                  | Use Case                       | Layer   |
| --------------------- | ------------------------------ | ------- |
| **ALB** (Application) | HTTP/HTTPS, path routing       | Layer 7 |
| **NLB** (Network)     | TCP/UDP, ultra-fast            | Layer 4 |
| **CLB** (Classic)     | Legacy, don't use new          | Both    |
| **GWLB** (Gateway)    | Firewalls, security appliances | Layer 3 |

#### How It Works

```
Users → ALB → Health Check: Is Server 1 healthy? Yes → Route to Server 1
              Health Check: Is Server 2 healthy? No  → Skip Server 2
              Health Check: Is Server 3 healthy? Yes → Route to Server 3
```

#### Why Do We Need It?

- **High Availability**: If one server dies, traffic routes to others
- **Scalability**: Add more servers behind the load balancer
- **Health Checks**: Automatically detect and remove unhealthy servers
- **SSL Termination**: Handle HTTPS at the load balancer
- **Path Routing**: `/api/tts/*` → TTS service, `/api/chat/*` → Chat service

#### In Our Project

- Type: Application Load Balancer (ALB)
- Location: Public subnets
- Purpose: Entry point for all API traffic
- Health Check: `/health` endpoint

---

### ⚡ Lambda

#### What Is It?

Lambda is **serverless computing**. You write code, AWS runs it when triggered. No servers to manage.

#### How It Works

```
Trigger (S3 upload, API call, schedule) → Lambda runs your code → Output
                                              ↑
                                        Only pay for execution time
```

#### Why Do We Need It?

- **No Servers**: Zero infrastructure management
- **Auto-Scaling**: Handles 1 or 1,000,000 requests automatically
- **Cost**: Pay only when code runs (per millisecond)
- **Event-Driven**: Perfect for reactions to events

#### Use Cases in Learning Platform

- Process document when uploaded to S3
- Cleanup old files on a schedule
- Monitor Kafka consumers
- Send notifications

---

### 🔒 Security Groups

#### What Is It?

A **virtual firewall** for EC2 instances. Controls what traffic can go in and out.

#### Key Rules

| Direction   | Meaning                             |
| ----------- | ----------------------------------- |
| **Ingress** | Traffic coming IN to the instance   |
| **Egress**  | Traffic going OUT from the instance |

#### How They Work

```
Security Group Rule:
- Type: SSH
- Port: 22
- Source: 0.0.0.0/0  ← Anyone can connect (careful!)
- Source: 10.0.0.0/16 ← Only from within VPC (more secure)
```

#### Security Groups are STATEFUL

If you allow traffic IN, the response automatically goes OUT.

```
Request comes IN on port 80 → Allowed
Response goes OUT on port 80 → Automatically allowed
```

#### Why Do We Need Them?

- **Defense in Depth**: Multiple layers of security
- **Least Privilege**: Each service has minimal access
- **Easy to Audit**: Clear rules about what's allowed
- **Dynamic**: Rules can reference other security groups

#### In Our Project

| Security Group | Allows In             | Purpose             |
| -------------- | --------------------- | ------------------- |
| app_sg         | Port 80, 22           | Web traffic, SSH    |
| alb_sg         | Port 80               | Public HTTP         |
| kafka_sg       | Port 9092 (self)      | Kafka internal only |
| rds_sg         | Port 5432 from app_sg | DB from apps only   |

---

### 🏷️ Tags

#### What Are They?

Key-value pairs attached to AWS resources for organization and cost tracking.

```
Resource: EC2 Instance
Tags:
  - Project: CloudLearningPlatform
  - Environment: dev
  - Service: kafka
  - Name: kafka-broker-1
```

#### Why Do We Need Them?

- **Cost Allocation**: See spending by project/team
- **Organization**: Filter resources in console
- **Automation**: Scripts can find resources by tag
- **Compliance**: Track resource ownership

---

## 🏗️ Architecture Diagram

```mermaid
graph TB
    subgraph "Public Internet"
        Users[Users/Clients]
    end

    subgraph "AWS Cloud - VPC 10.0.0.0/16"
        subgraph "Public Subnets (10.0.1.0/24, 10.0.2.0/24)"
            IGW[Internet Gateway]
            ALB[Application Load Balancer]
            AppServer["All-In-One Server<br/>(t3.micro)"]
        end

        subgraph "Private Subnets (10.0.10.0/24, 10.0.11.0/24)"
            CH1[Container Host 1]
            CH2[Container Host 2]
            CH3[Container Host 3]
        end

        subgraph "Kafka Subnets (10.0.30.0/24, 10.0.31.0/24)"
            K1[Kafka Broker 1]
            K2[Kafka Broker 2]
            K3[Kafka Broker 3]
            Z1[Zookeeper 1]
            Z2[Zookeeper 2]
            Z3[Zookeeper 3]
        end

        subgraph "Data Subnets (10.0.20.0/24, 10.0.21.0/24)"
            RDS[(PostgreSQL RDS)]
        end

        NAT1[NAT Gateway 1]
        NAT2[NAT Gateway 2]
    end

    subgraph "AWS Storage"
        S3[S3 Buckets x6]
    end

    Users --> IGW
    IGW --> ALB
    ALB --> AppServer
    CH1 --> NAT1
    CH2 --> NAT2
    CH3 --> NAT1
    K1 -.-> RDS
    AppServer --> RDS
    AppServer --> S3
```

---

## 📁 Project File Structure

```
Cloud-Computing-Project/
├── terraform/
│   ├── provider.tf          # AWS provider configuration
│   ├── variables.tf          # Input variables
│   ├── vpc.tf                # VPC, Subnets, NAT, Route Tables
│   ├── iam.tf                # IAM Roles and Policies
│   ├── compute.tf            # Main EC2 instance
│   ├── launch_templates.tf   # Templates for Container/Kafka/Zookeeper
│   ├── security_groups.tf    # Security Groups
│   ├── storage.tf            # S3 Buckets
│   ├── rds.tf                # PostgreSQL Database
│   ├── alb.tf                # Application Load Balancer
│   └── lambda.tf             # Lambda Functions (5 serverless functions)
└── .gitignore
```

---

## 🔐 1. Provider Configuration (`provider.tf`)

### What It Does

Configures Terraform to work with AWS and sets default tags for all resources.

### Key Configuration

```hcl
provider "aws" {
  region = var.aws_region  # Uses us-east-1 by default
  default_tags {
    tags = {
      Project     = "CloudLearningPlatform"
      Environment = var.environment
    }
  }
}
```

### Why We Did This

- **Region Selection**: `us-east-1` is chosen for cost-effectiveness and wide service availability
- **Default Tags**: Every resource gets tagged automatically for cost tracking and organization
- **Provider Version**: We lock to AWS provider version 5.x for stability

---

## 📝 2. Variables (`variables.tf`)

### What It Does

Defines configurable parameters for the infrastructure.

| Variable       | Default          | Purpose                     |
| -------------- | ---------------- | --------------------------- |
| `aws_region`   | `us-east-1`      | AWS deployment region       |
| `environment`  | `dev`            | Environment name (dev/prod) |
| `project_name` | `cloud-learning` | Resource naming prefix      |
| `vpc_cidr`     | `10.0.0.0/16`    | VPC network range           |
| `key_name`     | (required)       | SSH key pair for EC2 access |

### Why We Did This

- **Reusability**: Same code works for dev/staging/production by changing variables
- **Flexibility**: Easy to switch regions or naming conventions
- **Security**: SSH key is required (can't skip security)

---

## 🌐 3. VPC & Networking (`vpc.tf`)

### What It Does

Creates the entire network infrastructure with proper isolation.

### Network Design

| Subnet Type | CIDR Blocks                | Purpose                       | AZs |
| ----------- | -------------------------- | ----------------------------- | --- |
| **Public**  | 10.0.1.0/24, 10.0.2.0/24   | Load Balancers, Public Access | 2   |
| **Private** | 10.0.10.0/24, 10.0.11.0/24 | Container Hosts (Apps)        | 2   |
| **Data**    | 10.0.20.0/24, 10.0.21.0/24 | RDS Databases                 | 2   |
| **Kafka**   | 10.0.30.0/24, 10.0.31.0/24 | Kafka & Zookeeper             | 2   |

### Key Components

#### 1. VPC

```hcl
resource "aws_vpc" "main" {
  cidr_block           = "10.0.0.0/16"  # 65,536 IPs available
  enable_dns_hostnames = true            # For service discovery
  enable_dns_support   = true
}
```

#### 2. Internet Gateway

Allows public subnets to communicate with the internet.

#### 3. NAT Gateways (2x)

- Located in public subnets
- Allow private instances to reach internet (for updates, etc.)
- One per Availability Zone for high availability

#### 4. Route Tables

- **Public**: Routes through Internet Gateway
- **Private**: Routes through NAT Gateways

### Why This Design

- **Security**: Databases and Kafka are isolated in private subnets
- **High Availability**: Resources spread across 2 AZs
- **Network Segmentation**: Different subnet tiers prevent lateral movement
- **Compliance**: Follows AWS Well-Architected Framework

---

## 🔑 4. IAM - Identity & Access Management (`iam.tf`)

### What It Does

Implements the **Least Privilege Principle** - each component gets only the permissions it needs.

### IAM Resources Created

#### EC2 Application Role

```hcl
resource "aws_iam_role" "ec2_app_role" {
  name = "ec2_app_role"
  assume_role_policy = {
    # Allows EC2 instances to assume this role
    Principal = { Service = "ec2.amazonaws.com" }
  }
}
```

#### S3 Access Policy

```hcl
resource "aws_iam_policy" "s3_access_policy" {
  policy = {
    # Allows: PutObject, GetObject, ListBucket on S3
  }
}
```

#### Lambda Execution Role

```hcl
resource "aws_iam_role" "lambda_exec_role" {
  # Allows Lambda functions to write logs to CloudWatch
}
```

### Why We Did This

- **Security**: No hardcoded credentials; EC2 uses instance profiles
- **Auditability**: Every action can be traced to a specific role
- **Least Privilege**: Apps can only access S3, not modify infrastructure

---

## 🖥️ 5. EC2 Compute Resources

### 5.1 Main Application Server (`compute.tf`)

#### What It Creates

A single "All-In-One" server for development/testing:

```hcl
resource "aws_instance" "app_server" {
  instance_type = "t3.micro"    # Free tier eligible
  ami           = "ubuntu-22.04"

  root_block_device {
    volume_size = 20            # 20GB storage
    volume_type = "gp3"         # Latest generation SSD
  }
}
```

### 5.2 Launch Templates (`launch_templates.tf`)

For production-scale deployment, we created templates for three types of servers:

#### Container Host Template

- **Purpose**: Run Docker containers for microservices
- **Instance Type**: t3.micro
- **Storage**: 20GB GP3 (encrypted)
- **User Data Script**:

```bash
apt-get install -y docker.io docker-compose
systemctl enable docker
usermod -aG docker ubuntu
```

#### Kafka Broker Template

- **Purpose**: Message queue for event-driven architecture
- **Instance Type**: t3.micro
- **Storage**:
  - 20GB root volume
  - 50GB data volume for message persistence
- **User Data Script**:

```bash
apt-get install -y openjdk-11-jdk
mkdir -p /kafka-logs
# Mounts secondary volume for Kafka data
```

#### Zookeeper Template

- **Purpose**: Coordinate Kafka cluster
- **Instance Type**: t3.micro
- **Storage**: 10GB GP3
- **User Data Script**:

```bash
apt-get install -y openjdk-11-jdk
mkdir -p /var/lib/zookeeper
```

### Actual Instances Deployed

| Instance Type     | Count | Location        |
| ----------------- | ----- | --------------- |
| Container Hosts   | 3     | Private Subnets |
| Kafka Brokers     | 3     | Kafka Subnets   |
| Zookeeper Nodes   | 3     | Kafka Subnets   |
| All-In-One Server | 1     | Public Subnet   |

**Total: 10 EC2 Instances**

### Why This Design

- **High Availability**: 3-node clusters can survive 1 node failure
- **Separation of Concerns**: Each tier has its purpose
- **Scalability**: Launch templates make adding instances easy
- **Cost Optimization**: t3.micro for Free Tier eligibility

---

## 🔒 6. Security Groups (`security_groups.tf`)

### What They Do

Act as virtual firewalls controlling inbound/outbound traffic.

### Security Groups Created

#### 1. Application Security Group (`app_sg`)

```hcl
ingress:
  - Port 80  (HTTP)   - From: 0.0.0.0/0  # Web traffic
  - Port 22  (SSH)    - From: 0.0.0.0/0  # Admin access
egress:
  - All traffic       - To: 0.0.0.0/0    # Internet access
```

#### 2. Kafka Security Group (`kafka_sg`)

```hcl
ingress:
  - Port 9092 (Kafka) - From: self       # Only internal
```

#### 3. ALB Security Group (`alb_sg`)

```hcl
ingress:
  - Port 80 (HTTP)    - From: 0.0.0.0/0  # Public access
```

#### 4. RDS Security Group (`rds_sg`)

```hcl
ingress:
  - Port 5432 (PostgreSQL) - From: app_sg  # Only from apps
```

### Why This Design

- **Defense in Depth**: Multiple layers of security
- **Principle of Least Privilege**: Each group allows minimum needed
- **No Direct Database Access**: RDS only accessible from app servers

---

## 💾 7. S3 Storage (`storage.tf`)

### What It Creates

Six isolated S3 buckets for each microservice:

| Bucket Name Pattern                      | Service | Storage Use                |
| ---------------------------------------- | ------- | -------------------------- |
| `tts-service-storage-{env}-{suffix}`     | TTS     | Generated audio files      |
| `stt-service-storage-{env}-{suffix}`     | STT     | Uploaded audio files       |
| `chat-service-storage-{env}-{suffix}`    | Chat    | Conversation archives      |
| `document-reader-storage-{env}-{suffix}` | Docs    | Uploaded documents & notes |
| `quiz-service-storage-{env}-{suffix}`    | Quiz    | Quiz templates             |
| `shared-assets-{env}-{suffix}`           | All     | Static assets, backups     |

### Features Enabled

#### Versioning

```hcl
resource "aws_s3_bucket_versioning" "versioning" {
  versioning_configuration {
    status = "Enabled"
  }
}
```

**Why**: Recover from accidental deletions, track file changes

#### Server-Side Encryption

```hcl
resource "aws_s3_bucket_server_side_encryption_configuration" "encryption" {
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}
```

**Why**: Data is encrypted at rest for compliance and security

### Why Isolated Buckets

- **Security**: One compromised service can't access others
- **Cost Tracking**: Easy to see which service uses most storage
- **Lifecycle Policies**: Different retention rules per service

---

## 🗃️ 8. RDS Database (`rds.tf`)

### What It Creates

**2 PostgreSQL databases** consolidating the 4 required services for Free Tier optimization:

| Database                  | Services               | Purpose                          |
| ------------------------- | ---------------------- | -------------------------------- |
| **user-and-chat-db**      | User Management + Chat | User auth, conversation metadata |
| **documents-and-quiz-db** | Document Reader + Quiz | Document metadata, quiz data     |

```hcl
# Database 1: User Management & Chat Service
resource "aws_db_instance" "user_and_chat_db" {
  identifier        = "user-and-chat-db"
  engine            = "postgres"
  engine_version    = "15"
  instance_class    = "db.t3.micro"  # Free tier
  allocated_storage = 25
  db_name           = "usermanagement"

  storage_encrypted       = true
  backup_retention_period = 1
  publicly_accessible     = false
}

# Database 2: Document Reader & Quiz Service
resource "aws_db_instance" "documents_and_quiz_db" {
  identifier        = "documents-and-quiz-db"
  engine            = "postgres"
  engine_version    = "15"
  instance_class    = "db.t3.micro"
  allocated_storage = 25
  db_name           = "documentreader"
}
```

### Why 2 Databases Instead of 4?

- **Free Tier Limit**: Only 750 hours/month for RDS (enough for ~1 db.t3.micro running 24/7)
- **Cost Optimization**: 2 databases = 2x db.t3.micro = within budget
- **Logical Grouping**: Related services share databases
- **Secure Passwords**: Generated via `random_password` Terraform resource

### Database Subnet Group

Spans both data subnets (10.0.20.0/24, 10.0.21.0/24) for Multi-AZ capability.

### Why These Choices

- **PostgreSQL 15**: Modern, stable, feature-rich
- **Private Subnet**: No public internet exposure
- **db.t3.micro**: Free Tier eligible
- **Encrypted Storage**: Data at rest protection
- **Automated Backups**: 1-day retention period

---

## ⚖️ 9. Application Load Balancer (`alb.tf`) [BASANT]

> 🎯 **This section is assigned to Basant**

### What It Creates

#### Security Group

Allows HTTP traffic (port 80) from anywhere.

#### Application Load Balancer

```hcl
resource "aws_lb" "api_gw_alb" {
  name               = "api-gateway-alb"
  internal           = false           # Public facing
  load_balancer_type = "application"
  subnets            = [public subnets]
}
```

#### Target Group

```hcl
resource "aws_lb_target_group" "app_tg" {
  port     = 80
  protocol = "HTTP"
  health_check {
    path = "/health"  # Microservices must implement this
  }
}
```

#### Listener

Forwards all traffic on port 80 to the target group.

### Why ALB

- **Single Entry Point**: All API requests go through one URL
- **Health Checks**: Automatic removal of unhealthy instances
- **SSL Termination**: Handle HTTPS at the load balancer (when configured)
- **Path-Based Routing**: Can route `/api/tts/*` to TTS service, etc.

---

## ⚡ 10. Lambda Functions (`lambda.tf`)

### What It Creates

Five serverless Lambda functions for event-driven processing:

| Function               | Purpose                        | Trigger    | Schedule    |
| ---------------------- | ------------------------------ | ---------- | ----------- |
| **document-processor** | Process uploaded documents     | S3 Event   | On upload   |
| **cleanup-task**       | Delete old files, archive data | CloudWatch | Daily 2 AM  |
| **kafka-monitor**      | Monitor Kafka consumer lag     | CloudWatch | Every 5 min |
| **scaling-decision**   | Auto-scaling based on metrics  | CloudWatch | Every 5 min |
| **audio-processor**    | Handle TTS/STT completion      | S3 Event   | On upload   |

### Key Features

#### 1. Document Processor

```hcl
resource "aws_lambda_function" "document_processor" {
  function_name = "${var.project_name}-document-processor"
  runtime       = "python3.11"
  memory_size   = 128    # Free Tier: minimal memory
  timeout       = 30
  # Triggered when document uploaded to S3
}
```

#### 2. Cleanup Task (Scheduled)

```hcl
resource "aws_cloudwatch_event_rule" "cleanup_schedule" {
  schedule_expression = "cron(0 2 * * ? *)"  # Daily at 2 AM UTC
}
```

#### 3. Kafka Monitor (VPC-Enabled)

```hcl
resource "aws_lambda_function" "kafka_monitor" {
  vpc_config {
    subnet_ids         = aws_subnet.kafka[*].id
    security_group_ids = [aws_security_group.lambda_sg.id]
  }
  # Can access Kafka in private subnets
}
```

### IAM Roles (Least Privilege)

| Role                     | Permissions                                   |
| ------------------------ | --------------------------------------------- |
| `lambda_exec_role`       | CloudWatch Logs, VPC access                   |
| `lambda_s3_cleanup_role` | S3 read/delete on service buckets             |
| `lambda_scaling_role`    | CloudWatch metrics, EC2 describe, AutoScaling |

### Free Tier Optimization

- All functions use **128MB** memory (minimum)
- **1 million free requests/month**
- **400,000 GB-seconds compute/month**

---

## 🚀 How to Deploy

### Prerequisites

1. AWS CLI configured with credentials
2. Terraform installed
3. SSH key pair created in AWS

### Deployment Steps

```bash
# 1. Navigate to terraform directory
cd terraform/

# 2. Initialize Terraform
terraform init

# 3. Review the plan
terraform plan -var="key_name=your-key-name"

# 4. Apply the infrastructure
terraform apply -var="key_name=your-key-name"

# 5. Note the outputs
# - server_ip: Public IP of the all-in-one server
# - db_endpoint: RDS database endpoint
```

### Outputs Provided

- `server_ip` - Public IP of main server
- `db_endpoint` - Database connection endpoint
- `container_host_ips` - Private IPs of container hosts
- `kafka_broker_ips` - Private IPs of Kafka brokers
- `zookeeper_ips` - Private IPs of Zookeeper nodes

---

## 📊 Requirements Mapping

| Requirement       | Implementation                                                 | File                                |
| ----------------- | -------------------------------------------------------------- | ----------------------------------- |
| **IAM Roles**     | EC2 role, Lambda roles (3), S3 access policy                   | `iam.tf`, `lambda.tf`               |
| **EC2 Instances** | Container hosts (3), Kafka (3), Zookeeper (3), App server (1)  | `compute.tf`, `launch_templates.tf` |
| **EBS Volumes**   | GP3 encrypted volumes attached via launch templates            | `launch_templates.tf`               |
| **S3 Buckets**    | 6 service-isolated buckets with versioning & encryption        | `storage.tf`                        |
| **VPC**           | 10.0.0.0/16 with 4 subnet tiers across 2 AZs                   | `vpc.tf`                            |
| **Lambda**        | 5 functions: S3 events, cleanup, Kafka monitor, scaling, audio | `lambda.tf`                         |
| **ELB**           | Application Load Balancer with health checks                   | `alb.tf`                            |
| **RDS**           | PostgreSQL 15 in private subnet                                | `rds.tf`                            |

---

## 💡 Key Design Decisions Explained

### 1. Why Terraform Instead of AWS Console?

- **Reproducibility**: Same infrastructure every time
- **Version Control**: Track changes via Git
- **Documentation**: Code IS the documentation
- **Automation**: CI/CD integration possible

### 2. Why t3.micro Everywhere?

- **Cost**: Free Tier eligible (750 hours/month per instance type)
- **Learning Focus**: Scale up later when needed
- **Functionality**: Proves the architecture works

### 3. Why Multiple Subnets?

- **Security Zones**: Public, Private, Data, Kafka layers
- **Blast Radius**: Compromise in one zone doesn't affect others
- **Compliance**: Meets security audit requirements

### 4. Why 3 Nodes for Kafka/Zookeeper?

- **Quorum**: 3 nodes allow 1 failure while maintaining consensus
- **High Availability**: Service continues during maintenance
- **Industry Standard**: Standard Kafka deployment pattern

---

## 🚀 PHASE 2: Microservices Implementation

Phase 2 builds the application layer on top of Phase 1 infrastructure.

---

## 🐳 11. Docker & Container Deployment (`phase 2/docker-compose.yml`) [STITCH]

### Service Architecture

```yaml
services:
  tts-service: Port 8001 # Text-to-Speech
  stt-service: Port 8002 # Speech-to-Text
  chat-service: Port 8003 # Chat/Conversation
  document-reader: Port 8004 # Document Processing
  quiz-service: Port 8005 # Quiz Generation
  kafka: Port 9092 # Message Broker
  zookeeper: Port 2181 # Kafka Coordination
```

### How Services Connect to Phase 1

```
Phase 1 (AWS)              Phase 2 (Docker)
─────────────              ─────────────────
RDS PostgreSQL    ◄─────── Microservices connect via DB endpoints
S3 Buckets        ◄─────── File upload/download via boto3
Kafka Brokers     ◄─────── Event streaming
ALB               ◄─────── Routes traffic to containers
```

---

## 📡 12. Kafka Topics & Event Flow (`kafka.tf`) [BASANT]

> 🎯 **This section is assigned to Basant**

### 10 Kafka Topics

| Topic                           | Publisher       | Consumer        | Purpose                   |
| ------------------------------- | --------------- | --------------- | ------------------------- |
| `document.uploaded`             | Document Reader | Lambda, Quiz    | New document notification |
| `document.processed`            | Lambda          | Document Reader | Processing complete       |
| `notes.generated`               | Document Reader | Quiz Service    | Notes ready for quiz      |
| `quiz.requested`                | User/API        | Quiz Service    | Quiz generation request   |
| `quiz.generated`                | Quiz Service    | User/API        | Quiz ready                |
| `audio.transcription.requested` | User/API        | STT Service     | Transcription request     |
| `audio.transcription.completed` | STT Service     | User/API        | Transcription done        |
| `audio.generation.requested`    | User/API        | TTS Service     | Speech generation         |
| `audio.generation.completed`    | TTS Service     | User/API        | Audio ready               |
| `chat.message`                  | Chat Service    | AI/Response     | Chat messages             |

### Event-Driven Flow Example

```
1. User uploads PDF
        │
        ▼
2. Kafka: document.uploaded ──▶ Lambda processes
        │
        ▼
3. Kafka: document.processed ──▶ Document Reader extracts notes
        │
        ▼
4. Kafka: notes.generated ──▶ Quiz Service auto-generates quiz
        │
        ▼
5. Kafka: quiz.generated ──▶ User notified
```

---

## 🎯 13. Quiz Service (`phase 2/quiz_service.py`) [BASANT]

> 🎯 **This section is assigned to Basant**

### API Endpoints

```python
POST /quizzes/generate      # Generate quiz from document notes
GET  /quizzes/{id}          # Get quiz questions
POST /quizzes/{id}/submit   # Submit answers
GET  /quizzes/{id}/results  # Get score and feedback
GET  /health                # Health check for ALB
```

### Quiz Service Architecture

```python
class QuizService:
    def __init__(self):
        self.db = DatabaseConnection(...)     # From base_service.py
        self.s3 = S3Manager("quiz-service-storage")
        self.kafka = KafkaManager(...)

    def generate_quiz(self, document_id):
        # 1. Get notes from document-reader
        # 2. Use AI to create questions
        # 3. Store quiz in database
        # 4. Publish quiz.generated event

    def submit_answers(self, quiz_id, answers):
        # 1. Score the answers
        # 2. Store results in database
        # 3. Return feedback
```

### Database Schema (documents-and-quiz-db)

```sql
CREATE TABLE quizzes (
    id UUID PRIMARY KEY,
    document_id UUID,
    title TEXT,
    questions JSONB,  -- Array of {question, options, correct_answer}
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

### Kafka Integration

```python
# Consuming notes.generated topic
@kafka_consumer("notes.generated")
def on_notes_generated(event):
    document_id = event["document_id"]
    notes = event["notes"]
    quiz = generate_quiz_from_notes(notes)
    kafka.publish("quiz.generated", {"quiz_id": quiz.id})
```

### How Quiz Service Uses Phase 1

| Phase 1 Resource                | Usage in Quiz Service                              |
| ------------------------------- | -------------------------------------------------- |
| **RDS (documents-and-quiz-db)** | Stores quizzes and attempts                        |
| **S3 (quiz-service-storage)**   | Stores quiz media/attachments                      |
| **Kafka Brokers**               | Receives notes.generated, publishes quiz.generated |
| **ALB**                         | Routes /quizzes/\* requests                        |

---

## 💬 14. Other Microservices (Brief Overview)

### TTS Service (Port 8001) [NOUREEN]

- Converts text to speech
- Stores audio in S3
- Publishes `audio.generation.completed`

### STT Service (Port 8002) [NOUREEN]

- Converts speech to text
- Publishes `audio.transcription.completed`

### Chat Service (Port 8003) [NADIRA]

- Manages conversations
- Uses user-and-chat-db
- Publishes `chat.message`

### Document Reader (Port 8004) [RAMEZ]

- Uploads/processes documents
- Generates notes
- Publishes `document.uploaded`, `notes.generated`

---

## 📌 Quick Discussion Points

> **Q: Why did we use Terraform?**
> A: Infrastructure as Code provides reproducibility, version control, and automation.

> **Q: How does security work?**
> A: Defense in depth - VPC isolation, security groups, IAM roles, encryption at rest.

> **Q: Why so many subnets?**
> A: Network segmentation - public services separated from databases and messaging.

> **Q: Is this production-ready?**
> A: The architecture is production-grade; instance sizes would be scaled up for real workloads.

> **Q: How do the microservices communicate?**
> A: Through Kafka topics for async events and ALB for synchronous API calls.

---

_This walkthrough was generated from the actual Terraform code in your repository._
