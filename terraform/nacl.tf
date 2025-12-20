# Network Access Control Lists (NACLs)
# Provides subnet-level stateless firewall rules
# Complements Security Groups for defense-in-depth

# ============================================================================
# PUBLIC SUBNETS NACL
# ============================================================================
# Rules for ALB and public-facing resources

resource "aws_network_acl" "public_nacl" {
  vpc_id     = aws_vpc.main.id
  subnet_ids = aws_subnet.public[*].id

  tags = {
    Name = "public-nacl"
  }
}

# Public NACL - Inbound Rules
# Allow HTTP from anywhere
resource "aws_network_acl_rule" "public_inbound_http" {
  network_acl_id = aws_network_acl.public_nacl.id
  rule_number    = 100
  protocol       = "tcp"
  rule_action    = "allow"
  cidr_block     = "0.0.0.0/0"
  from_port      = 80
  to_port        = 80
}

# Allow HTTPS from anywhere
resource "aws_network_acl_rule" "public_inbound_https" {
  network_acl_id = aws_network_acl.public_nacl.id
  rule_number    = 110
  protocol       = "tcp"
  rule_action    = "allow"
  cidr_block     = "0.0.0.0/0"
  from_port      = 443
  to_port        = 443
}

# Allow SSH from specific IPs (restrict in production)
resource "aws_network_acl_rule" "public_inbound_ssh" {
  network_acl_id = aws_network_acl.public_nacl.id
  rule_number    = 120
  protocol       = "tcp"
  rule_action    = "allow"
  cidr_block     = "0.0.0.0/0"  # Restrict to known IPs in production
  from_port      = 22
  to_port        = 22
}

# Allow ephemeral ports for return traffic
resource "aws_network_acl_rule" "public_inbound_ephemeral" {
  network_acl_id = aws_network_acl.public_nacl.id
  rule_number    = 130
  protocol       = "tcp"
  rule_action    = "allow"
  cidr_block     = "0.0.0.0/0"
  from_port      = 1024
  to_port        = 65535
}

# Allow ICMP (ping) for diagnostics
resource "aws_network_acl_rule" "public_inbound_icmp" {
  network_acl_id = aws_network_acl.public_nacl.id
  rule_number    = 140
  protocol       = "icmp"
  rule_action    = "allow"
  cidr_block     = "0.0.0.0/0"
  icmp_type      = -1
  icmp_code      = -1
}

# Public NACL - Outbound Rules
# Allow all outbound traffic
resource "aws_network_acl_rule" "public_outbound_all" {
  network_acl_id = aws_network_acl.public_nacl.id
  rule_number    = 100
  protocol       = "-1"
  rule_action    = "allow"
  cidr_block     = "0.0.0.0/0"
  from_port      = 0
  to_port        = 0
  egress         = true
}

# ============================================================================
# PRIVATE APP SUBNETS NACL
# ============================================================================
# Rules for EC2 application servers

resource "aws_network_acl" "private_app_nacl" {
  vpc_id     = aws_vpc.main.id
  subnet_ids = aws_subnet.private[*].id

  tags = {
    Name = "private-app-nacl"
  }
}

# Private App NACL - Inbound Rules
# Allow traffic from ALB/public subnets
resource "aws_network_acl_rule" "private_app_inbound_from_alb" {
  network_acl_id = aws_network_acl.private_app_nacl.id
  rule_number    = 100
  protocol       = "tcp"
  rule_action    = "allow"
  cidr_block     = "10.0.1.0/24"  # Public subnet 1
  from_port      = 1024
  to_port        = 65535
}

resource "aws_network_acl_rule" "private_app_inbound_from_alb_2" {
  network_acl_id = aws_network_acl.private_app_nacl.id
  rule_number    = 110
  protocol       = "tcp"
  rule_action    = "allow"
  cidr_block     = "10.0.2.0/24"  # Public subnet 2
  from_port      = 1024
  to_port        = 65535
}

# Allow service ports (8001-8005) from ALB
resource "aws_network_acl_rule" "private_app_inbound_service_ports" {
  network_acl_id = aws_network_acl.private_app_nacl.id
  rule_number    = 120
  protocol       = "tcp"
  rule_action    = "allow"
  cidr_block     = "10.0.0.0/16"  # Entire VPC
  from_port      = 8000
  to_port        = 9000
}

# Allow SSH from bastion/VPN
resource "aws_network_acl_rule" "private_app_inbound_ssh" {
  network_acl_id = aws_network_acl.private_app_nacl.id
  rule_number    = 130
  protocol       = "tcp"
  rule_action    = "allow"
  cidr_block     = "10.0.0.0/16"  # Within VPC only
  from_port      = 22
  to_port        = 22
}

# Allow ephemeral ports for return traffic
resource "aws_network_acl_rule" "private_app_inbound_ephemeral" {
  network_acl_id = aws_network_acl.private_app_nacl.id
  rule_number    = 140
  protocol       = "tcp"
  rule_action    = "allow"
  cidr_block     = "0.0.0.0/0"
  from_port      = 1024
  to_port        = 65535
}

# Allow DNS (UDP)
resource "aws_network_acl_rule" "private_app_inbound_dns" {
  network_acl_id = aws_network_acl.private_app_nacl.id
  rule_number    = 150
  protocol       = "udp"
  rule_action    = "allow"
  cidr_block     = "0.0.0.0/0"
  from_port      = 53
  to_port        = 53
}

# Private App NACL - Outbound Rules
# Allow all outbound traffic to internet
resource "aws_network_acl_rule" "private_app_outbound_all" {
  network_acl_id = aws_network_acl.private_app_nacl.id
  rule_number    = 100
  protocol       = "-1"
  rule_action    = "allow"
  cidr_block     = "0.0.0.0/0"
  from_port      = 0
  to_port        = 0
  egress         = true
}

# ============================================================================
# DATA LAYER SUBNETS NACL (RDS)
# ============================================================================
# Rules for database access - most restrictive

resource "aws_network_acl" "data_nacl" {
  vpc_id     = aws_vpc.main.id
  subnet_ids = aws_subnet.data[*].id

  tags = {
    Name = "data-nacl"
  }
}

# Data NACL - Inbound Rules
# Allow PostgreSQL (5432) from private app subnets only
resource "aws_network_acl_rule" "data_inbound_postgres_app1" {
  network_acl_id = aws_network_acl.data_nacl.id
  rule_number    = 100
  protocol       = "tcp"
  rule_action    = "allow"
  cidr_block     = "10.0.10.0/24"  # Private subnet 1
  from_port      = 5432
  to_port        = 5432
}

resource "aws_network_acl_rule" "data_inbound_postgres_app2" {
  network_acl_id = aws_network_acl.data_nacl.id
  rule_number    = 110
  protocol       = "tcp"
  rule_action    = "allow"
  cidr_block     = "10.0.11.0/24"  # Private subnet 2
  from_port      = 5432
  to_port        = 5432
}

# Allow ephemeral ports for return traffic
resource "aws_network_acl_rule" "data_inbound_ephemeral" {
  network_acl_id = aws_network_acl.data_nacl.id
  rule_number    = 120
  protocol       = "tcp"
  rule_action    = "allow"
  cidr_block     = "10.0.0.0/16"
  from_port      = 1024
  to_port        = 65535
}

# Data NACL - Outbound Rules
# Allow return traffic to application subnets
resource "aws_network_acl_rule" "data_outbound_app" {
  network_acl_id = aws_network_acl.data_nacl.id
  rule_number    = 100
  protocol       = "tcp"
  rule_action    = "allow"
  cidr_block     = "10.0.0.0/16"
  from_port      = 1024
  to_port        = 65535
  egress         = true
}

# ============================================================================
# KAFKA CLUSTER SUBNETS NACL
# ============================================================================
# Rules for event streaming infrastructure

resource "aws_network_acl" "kafka_nacl" {
  vpc_id     = aws_vpc.main.id
  subnet_ids = aws_subnet.kafka[*].id

  tags = {
    Name = "kafka-nacl"
  }
}

# Kafka NACL - Inbound Rules
# Allow Kafka broker port (9092) from app subnets
resource "aws_network_acl_rule" "kafka_inbound_broker_app1" {
  network_acl_id = aws_network_acl.kafka_nacl.id
  rule_number    = 100
  protocol       = "tcp"
  rule_action    = "allow"
  cidr_block     = "10.0.10.0/24"  # Private subnet 1
  from_port      = 9092
  to_port        = 9092
}

resource "aws_network_acl_rule" "kafka_inbound_broker_app2" {
  network_acl_id = aws_network_acl.kafka_nacl.id
  rule_number    = 110
  protocol       = "tcp"
  rule_action    = "allow"
  cidr_block     = "10.0.11.0/24"  # Private subnet 2
  from_port      = 9092
  to_port        = 9092
}

# Allow Kafka inter-broker communication (9093)
resource "aws_network_acl_rule" "kafka_inbound_interbroker" {
  network_acl_id = aws_network_acl.kafka_nacl.id
  rule_number    = 120
  protocol       = "tcp"
  rule_action    = "allow"
  cidr_block     = "10.0.30.0/23"  # Kafka subnets
  from_port      = 9093
  to_port        = 9093
}

# Allow Zookeeper client port (2181)
resource "aws_network_acl_rule" "kafka_inbound_zookeeper" {
  network_acl_id = aws_network_acl.kafka_nacl.id
  rule_number    = 130
  protocol       = "tcp"
  rule_action    = "allow"
  cidr_block     = "10.0.30.0/23"  # Kafka subnets
  from_port      = 2181
  to_port        = 2181
}

# Allow Zookeeper peer communication (2888)
resource "aws_network_acl_rule" "kafka_inbound_zookeeper_peer" {
  network_acl_id = aws_network_acl.kafka_nacl.id
  rule_number    = 131
  protocol       = "tcp"
  rule_action    = "allow"
  cidr_block     = "10.0.30.0/23"  # Kafka subnets
  from_port      = 2888
  to_port        = 2888
}

# Allow Zookeeper leader election (3888)
resource "aws_network_acl_rule" "kafka_inbound_zookeeper_election" {
  network_acl_id = aws_network_acl.kafka_nacl.id
  rule_number    = 132
  protocol       = "tcp"
  rule_action    = "allow"
  cidr_block     = "10.0.30.0/23"  # Kafka subnets
  from_port      = 3888
  to_port        = 3888
}

# Allow SSH from VPC (for management)
resource "aws_network_acl_rule" "kafka_inbound_ssh" {
  network_acl_id = aws_network_acl.kafka_nacl.id
  rule_number    = 135
  protocol       = "tcp"
  rule_action    = "allow"
  cidr_block     = "10.0.0.0/16"  # Within VPC only
  from_port      = 22
  to_port        = 22
}

# Allow ephemeral ports
resource "aws_network_acl_rule" "kafka_inbound_ephemeral" {
  network_acl_id = aws_network_acl.kafka_nacl.id
  rule_number    = 140
  protocol       = "tcp"
  rule_action    = "allow"
  cidr_block     = "0.0.0.0/0"
  from_port      = 1024
  to_port        = 65535
}

# Kafka NACL - Outbound Rules
# Allow all outbound traffic
resource "aws_network_acl_rule" "kafka_outbound_all" {
  network_acl_id = aws_network_acl.kafka_nacl.id
  rule_number    = 100
  protocol       = "-1"
  rule_action    = "allow"
  cidr_block     = "0.0.0.0/0"
  from_port      = 0
  to_port        = 0
  egress         = true
}

# ============================================================================
# NACL LOGGING (Optional - CloudWatch monitoring)
# ============================================================================
# Uncomment to enable detailed logging of NACL rule matches

# resource "aws_flow_logs_log_group" "nacl_logs" {
#   name              = "/aws/vpc/nacl-logs"
#   retention_in_days = 7
# 
#   tags = {
#     Name = "nacl-logs"
#   }
# }
# 
# resource "aws_flow_logs_role" "nacl_role" {
#   name               = "vpc-flow-logs-role"
#   assume_role_policy = jsonencode({
#     Version = "2012-10-17"
#     Statement = [{
#       Action = "sts:AssumeRole"
#       Effect = "Allow"
#       Principal = {
#         Service = "vpc-flow-logs.amazonaws.com"
#       }
#     }]
#   })
# }

# ============================================================================
# OUTPUTS
# ============================================================================

output "public_nacl_id" {
  description = "Public subnet NACL ID"
  value       = aws_network_acl.public_nacl.id
}

output "private_app_nacl_id" {
  description = "Private app subnet NACL ID"
  value       = aws_network_acl.private_app_nacl.id
}

output "data_nacl_id" {
  description = "Data subnet NACL ID"
  value       = aws_network_acl.data_nacl.id
}

output "kafka_nacl_id" {
  description = "Kafka subnet NACL ID"
  value       = aws_network_acl.kafka_nacl.id
}
