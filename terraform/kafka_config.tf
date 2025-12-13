# ============================================================================
# KAFKA CLUSTER CONFIGURATION
# Purpose: Configure Kafka topics, replication, and producer/consumer settings
# Reference: Project Requirements Section 2.5 - "Configure Kafka cluster"
# ============================================================================

# ============================================================================
# LOCAL VARIABLES - Kafka Configuration
# These define the bootstrap servers and topics for the cluster
# ============================================================================

locals {
  # Kafka Bootstrap Servers (3 brokers)
  kafka_brokers_string = "kafka-broker-1:9092,kafka-broker-2:9092,kafka-broker-3:9092"
  
  # Kafka Topics (Event-driven architecture)
  kafka_topics = {
    # Document Processing Topics
    "document.uploaded" = {
      partitions       = 3
      replication_factor = 3
      retention_ms     = 604800000  # 7 days
    }
    
    "document.processed" = {
      partitions       = 3
      replication_factor = 3
      retention_ms     = 604800000
    }
    
    "notes.generated" = {
      partitions       = 3
      replication_factor = 3
      retention_ms     = 604800000
    }
    
    # Chat Service Topics
    "chat.message" = {
      partitions       = 3
      replication_factor = 3
      retention_ms     = 604800000
    }
    
    # Quiz Service Topics
    "quiz.requested" = {
      partitions       = 3
      replication_factor = 3
      retention_ms     = 604800000
    }
    
    "quiz.generated" = {
      partitions       = 3
      replication_factor = 3
      retention_ms     = 604800000
    }
    
    # Audio Processing Topics (TTS/STT)
    "audio.transcription.requested" = {
      partitions       = 3
      replication_factor = 3
      retention_ms     = 604800000
    }
    
    "audio.transcription.completed" = {
      partitions       = 3
      replication_factor = 3
      retention_ms     = 604800000
    }
    
    "audio.generation.requested" = {
      partitions       = 3
      replication_factor = 3
      retention_ms     = 604800000
    }
    
    "audio.generation.completed" = {
      partitions       = 3
      replication_factor = 3
      retention_ms     = 604800000
    }
  }
}

# ============================================================================
# KAFKA BROKER CONFIGURATION DATA
# Information about deployed Kafka brokers (created in compute.tf)
# ============================================================================

data "aws_instances" "kafka_brokers" {
  filter {
    name   = "tag:Name"
    values = ["kafka-broker-*"]
  }
  
  filter {
    name   = "instance-state-name"
    values = ["running"]
  }
}

data "aws_instances" "zookeeper_nodes" {
  filter {
    name   = "tag:Name"
    values = ["zookeeper-*"]
  }
  
  filter {
    name   = "instance-state-name"
    values = ["running"]
  }
}

# ============================================================================
# KAFKA CONFIGURATION OUTPUTS
# Provides connection information for services to connect to Kafka
# ============================================================================

output "kafka_bootstrap_servers" {
  description = "Kafka bootstrap servers for producer/consumer connections"
  value       = local.kafka_brokers_string
}

output "kafka_broker_ips" {
  description = "Private IPs of Kafka broker instances"
  value       = data.aws_instances.kafka_brokers.private_ips
}

output "kafka_broker_ids" {
  description = "Instance IDs of Kafka brokers"
  value       = data.aws_instances.kafka_brokers.ids
}

output "zookeeper_ips" {
  description = "Private IPs of Zookeeper nodes"
  value       = data.aws_instances.zookeeper_nodes.private_ips
}

output "zookeeper_ids" {
  description = "Instance IDs of Zookeeper nodes"
  value       = data.aws_instances.zookeeper_nodes.ids
}

output "kafka_topics" {
  description = "List of Kafka topics configured for the cluster"
  value       = keys(local.kafka_topics)
}

output "kafka_config_bootstrap_servers" {
  description = "Kafka bootstrap servers for client connections (from kafka_config)"
  value       = local.kafka_brokers_string
}

# ============================================================================
# KAFKA CLUSTER PROPERTIES
# Used by Lambda functions and microservices for configuration
# ============================================================================

output "kafka_cluster_info" {
  description = "Complete Kafka cluster configuration"
  value = {
    bootstrap_servers = local.kafka_brokers_string
    broker_count      = length(data.aws_instances.kafka_brokers.ids)
    zookeeper_count   = length(data.aws_instances.zookeeper_nodes.ids)
    topics            = keys(local.kafka_topics)
    topic_count       = length(local.kafka_topics)
    replication_factor = 3
    min_insync_replicas = 2
  }
}

# ============================================================================
# KAFKA CLIENT CONFIGURATION TEMPLATE
# Used by services and Lambda functions to connect to Kafka
# ============================================================================

output "kafka_client_config" {
  description = "Configuration for Kafka clients (services, Lambda)"
  value = {
    bootstrap_servers = local.kafka_brokers_string
    security_protocol = "PLAINTEXT"  # For production, use SSL/TLS
    
    # Producer settings
    producer = {
      acks              = "all"        # Wait for all replicas
      compression_type  = "snappy"
      retries           = 3
      batch_size        = 16384
    }
    
    # Consumer settings
    consumer = {
      group_id                  = "${var.project_name}-consumer-group"
      auto_offset_reset         = "earliest"
      enable_auto_commit        = false
      max_poll_records          = 100
      session_timeout_ms        = 30000
    }
  }
}

# ============================================================================
# ENVIRONMENT VARIABLES FOR SERVICES
# These are used by Lambda functions and microservice containers
# ============================================================================

output "kafka_env_variables" {
  description = "Environment variables for services to use Kafka"
  value = {
    KAFKA_BROKERS         = local.kafka_brokers_string
    KAFKA_GROUP_ID        = "${var.project_name}-consumer-group"
    KAFKA_AUTO_OFFSET     = "earliest"
    KAFKA_ENABLE_AUTO_COMMIT = "false"
    KAFKA_TOPICS_CSV      = join(",", keys(local.kafka_topics))
    KAFKA_REPLICATION     = "3"
    KAFKA_MIN_ISR         = "2"
  }
}
