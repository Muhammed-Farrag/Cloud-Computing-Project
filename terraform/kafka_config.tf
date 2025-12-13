# Kafka Configuration and Topic Setup
# This file defines the Kafka cluster configuration and topic creation

# Local configuration for Kafka
locals {
  kafka_topics = [
    "document.uploaded",
    "document.processed",
    "notes.generated",
    "quiz.requested",
    "quiz.generated",
    "audio.transcription.requested",
    "audio.transcription.completed",
    "audio.generation.requested",
    "audio.generation.completed",
    "chat.message"
  ]

  kafka_brokers = [
    "10.0.30.32:9092",
    "10.0.31.146:9092",
    "10.0.30.245:9092"
  ]

  kafka_brokers_string = join(",", local.kafka_brokers)
}

# Security group rule to allow Kafka broker port 9092
resource "aws_security_group_rule" "kafka_broker_port" {
  type              = "ingress"
  from_port         = 9092
  to_port           = 9092
  protocol          = "tcp"
  cidr_blocks       = ["10.0.0.0/16"]  # Allow within VPC
  security_group_id = aws_security_group.kafka_sg.id

  description = "Kafka broker client communication"
}

# Security group rule for Kafka inter-broker communication (9093)
resource "aws_security_group_rule" "kafka_inter_broker" {
  type              = "ingress"
  from_port         = 9093
  to_port           = 9093
  protocol          = "tcp"
  cidr_blocks       = ["10.0.0.0/16"]  # Allow within VPC
  security_group_id = aws_security_group.kafka_sg.id

  description = "Kafka inter-broker replication"
}

# Security group rule for Zookeeper communication (2181)
resource "aws_security_group_rule" "zookeeper_port" {
  type              = "ingress"
  from_port         = 2181
  to_port           = 2181
  protocol          = "tcp"
  cidr_blocks       = ["10.0.0.0/16"]  # Allow within VPC
  security_group_id = aws_security_group.kafka_sg.id

  description = "Zookeeper client communication"
}

# Kafka Configuration Script for Brokers
# This script is used in the user_data of kafka_broker instances
locals {
  kafka_broker_config = base64encode(<<-EOT
#!/bin/bash
set -e

# Wait for system to be ready
sleep 30

# Create Kafka configuration directory
mkdir -p /opt/kafka/config

# Create broker configuration file
cat > /opt/kafka/config/server.properties <<'EOF'
# Broker ID - will be set by instance index
broker.id=1

# Listener configuration
listeners=PLAINTEXT://0.0.0.0:9092,REPLICATION://0.0.0.0:9093
advertised.listeners=PLAINTEXT://10.0.30.32:9092,REPLICATION://10.0.30.32:9093
inter.broker.listener.name=REPLICATION
listener.security.protocol.map=PLAINTEXT:PLAINTEXT,REPLICATION:PLAINTEXT

# Zookeeper configuration
zookeeper.connect=10.0.30.115:2181,10.0.31.30:2181,10.0.30.177:2181
zookeeper.connection.timeout.ms=18000

# Log configuration
log.dirs=/data/kafka-logs
log.retention.hours=24
log.retention.bytes=1073741824
log.segment.bytes=1073741824

# Replication configuration (minimum 2 for fault tolerance)
min.insync.replicas=2
default.replication.factor=3
num.replica.fetchers=2
num.network.threads=8
num.io.threads=8

# Performance tuning
compression.type=snappy
batch.size=16384
linger.ms=10

# Group coordinator settings
offsets.retention.minutes=10080

# Auto leader balancing
auto.leader.rebalance.enable=true
leader.imbalance.per.broker.percentage=10
leader.imbalance.check.interval.seconds=300
EOF

# Set proper permissions
chmod 644 /opt/kafka/config/server.properties

echo "Kafka broker configuration complete"
EOT
  )
}

# Zookeeper Configuration Script
locals {
  zookeeper_config = base64encode(<<-EOT
#!/bin/bash
set -e

# Wait for system to be ready
sleep 30

# Create Zookeeper configuration directory
mkdir -p /opt/zookeeper/config
mkdir -p /var/lib/zookeeper

# Create Zookeeper configuration file
cat > /opt/zookeeper/config/zoo.cfg <<'EOF'
# Zookeeper configuration
tickTime=2000
dataDir=/var/lib/zookeeper
clientPort=2181

# Server configuration for ensemble
initLimit=5
syncLimit=2

# Server list
server.1=10.0.30.115:2888:3888
server.2=10.0.31.30:2888:3888
server.3=10.0.30.177:2888:3888
EOF

# Create myid file based on instance IP
INSTANCE_IP=$(hostname -I | awk '{print $1}')
if [ "$INSTANCE_IP" = "10.0.30.115" ]; then
  echo "1" > /var/lib/zookeeper/myid
elif [ "$INSTANCE_IP" = "10.0.31.30" ]; then
  echo "2" > /var/lib/zookeeper/myid
elif [ "$INSTANCE_IP" = "10.0.30.177" ]; then
  echo "3" > /var/lib/zookeeper/myid
fi

chmod 600 /var/lib/zookeeper/myid
chown zookeeper:zookeeper /var/lib/zookeeper /var/lib/zookeeper/myid

echo "Zookeeper configuration complete"
EOT
  )
}

# Kafka Topic Creation Script
# This should be run after Kafka cluster is operational
locals {
  kafka_topic_creation_script = base64encode(<<-EOT
#!/bin/bash
set -e

# Wait for Kafka to be ready
echo "Waiting for Kafka brokers to be ready..."
sleep 120

KAFKA_HOME="/opt/kafka"
BROKERS="10.0.30.32:9092,10.0.31.146:9092,10.0.30.245:9092"

# Function to create topic
create_topic() {
  local topic=$1
  echo "Creating topic: $topic"
  $KAFKA_HOME/bin/kafka-topics.sh --create \
    --bootstrap-server $BROKERS \
    --topic $topic \
    --partitions 3 \
    --replication-factor 3 \
    --config retention.ms=604800000 \
    --config compression.type=snappy \
    --if-not-exists 2>/dev/null || true
}

# Create all topics
create_topic "document.uploaded"
create_topic "document.processed"
create_topic "notes.generated"
create_topic "quiz.requested"
create_topic "quiz.generated"
create_topic "audio.transcription.requested"
create_topic "audio.transcription.completed"
create_topic "audio.generation.requested"
create_topic "audio.generation.completed"
create_topic "chat.message"

# Verify topics
echo "Verifying topics..."
$KAFKA_HOME/bin/kafka-topics.sh --list --bootstrap-server $BROKERS

echo "Kafka topic creation complete"
EOT
  )
}

# Kafka Monitoring Script
# This can be used to monitor broker health and consumer lag
locals {
  kafka_monitor_script = base64encode(<<-EOT
#!/bin/bash

KAFKA_HOME="/opt/kafka"
BROKERS="10.0.30.32:9092,10.0.31.146:9092,10.0.30.245:9092"

echo "=== Kafka Broker Status ==="
$KAFKA_HOME/bin/kafka-broker-api-versions.sh --bootstrap-server $BROKERS

echo ""
echo "=== Topic List ==="
$KAFKA_HOME/bin/kafka-topics.sh --list --bootstrap-server $BROKERS

echo ""
echo "=== Consumer Groups ==="
$KAFKA_HOME/bin/kafka-consumer-groups.sh --bootstrap-server $BROKERS --list

echo ""
echo "=== Cluster Metadata ==="
$KAFKA_HOME/bin/kafka-metadata.sh --snapshot /data/kafka-logs/__cluster_metadata-0/00000000000000000000.log 2>/dev/null || echo "Cluster metadata file not yet available"

EOT
  )
}

# Output configuration strings for reference
# Renamed to avoid conflict with kafka.tf
output "kafka_config_bootstrap_servers" {
  description = "Kafka bootstrap servers for client connections (from kafka_config)"
  value       = local.kafka_brokers_string
}

output "kafka_topics" {
  description = "List of Kafka topics to be created"
  value       = local.kafka_topics
}

output "zookeeper_servers" {
  description = "Zookeeper ensemble connection string"
  value       = "10.0.30.115:2181,10.0.31.30:2181,10.0.30.177:2181"
}

# Outputs for deployment script
output "kafka_broker_config_script" {
  description = "Base64 encoded Kafka broker configuration script"
  value       = local.kafka_broker_config
  sensitive   = true
}

output "kafka_topic_creation_script" {
  description = "Base64 encoded Kafka topic creation script"
  value       = local.kafka_topic_creation_script
  sensitive   = true
}
