# ============================================================================
# VPC FLOW LOGS CONFIGURATION - PHASE 3 REQUIREMENT
# Purpose: Monitor and troubleshoot connectivity issues in the VPC
# Captures all network traffic at VPC level for compliance and security
# ============================================================================

# CloudWatch Log Group for VPC Flow Logs
resource "aws_cloudwatch_log_group" "vpc_flow_logs" {
  name              = "/aws/vpc/flow-logs"
  retention_in_days = 30  # Adjust based on compliance requirements

  tags = {
    Name        = "vpc-flow-logs"
    Environment = var.environment
    Phase       = "3"
  }
}

# IAM Role for VPC Flow Logs service
resource "aws_iam_role" "vpc_flow_logs" {
  name = "vpc-flow-logs-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action = "sts:AssumeRole"
      Effect = "Allow"
      Principal = {
        Service = "vpc-flow-logs.amazonaws.com"
      }
    }]
  })

  tags = {
    Name = "vpc-flow-logs-role"
  }
}

# IAM Policy for VPC Flow Logs to write to CloudWatch
resource "aws_iam_role_policy" "vpc_flow_logs" {
  name = "vpc-flow-logs-policy"
  role = aws_iam_role.vpc_flow_logs.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "logs:CreateLogGroup",
          "logs:CreateLogStream",
          "logs:PutLogEvents",
          "logs:DescribeLogGroups",
          "logs:DescribeLogStreams"
        ]
        Resource = "${aws_cloudwatch_log_group.vpc_flow_logs.arn}:*"
      }
    ]
  })
}

# ============================================================================
# VPC FLOW LOGS - ALL TRAFFIC
# ============================================================================

resource "aws_flow_log" "vpc_all_traffic" {
  iam_role_arn    = aws_iam_role.vpc_flow_logs.arn
  log_destination = "${aws_cloudwatch_log_group.vpc_flow_logs.arn}:*"
  traffic_type    = "ALL"  # Capture both ACCEPT and REJECT
  vpc_id          = aws_vpc.main.id

  tags = {
    Name = "vpc-all-traffic-logs"
  }

  depends_on = [aws_iam_role_policy.vpc_flow_logs]
}

# ============================================================================
# VPC FLOW LOGS - REJECTED TRAFFIC (Security monitoring)
# ============================================================================

resource "aws_flow_log" "vpc_rejected_traffic" {
  iam_role_arn    = aws_iam_role.vpc_flow_logs.arn
  log_destination = "${aws_cloudwatch_log_group.vpc_flow_logs.arn}:*"
  traffic_type    = "REJECT"  # Only capture denied connections
  vpc_id          = aws_vpc.main.id

  tags = {
    Name = "vpc-rejected-traffic-logs"
  }

  depends_on = [aws_iam_role_policy.vpc_flow_logs]
}

# ============================================================================
# CLOUDWATCH LOG GROUPS FOR ANALYSIS
# ============================================================================

# Subscription filter for security alerts (rejected traffic)
# Can be used to trigger SNS notifications or Lambda for suspicious activity
resource "aws_cloudwatch_log_group" "vpc_flow_logs_rejected" {
  name              = "/aws/vpc/flow-logs-rejected"
  retention_in_days = 7  # Shorter retention for rejected traffic

  tags = {
    Name = "vpc-flow-logs-rejected"
  }
}

# ============================================================================
# OUTPUTS FOR MONITORING
# ============================================================================

output "vpc_flow_logs_group_name" {
  description = "CloudWatch Log Group name for VPC Flow Logs"
  value       = aws_cloudwatch_log_group.vpc_flow_logs.name
}

output "vpc_flow_logs_group_arn" {
  description = "CloudWatch Log Group ARN for VPC Flow Logs"
  value       = aws_cloudwatch_log_group.vpc_flow_logs.arn
}

# ============================================================================
# MONITORING AND ANALYSIS QUERIES
# ============================================================================

# CloudWatch Insights queries for monitoring:
#
# 1. Top rejected traffic sources:
#    fields srcaddr, dstport, action | filter action = "REJECT" | stats count() as reject_count by srcaddr | sort reject_count desc
#
# 2. Port scan detection (multiple ports from same source):
#    fields srcaddr, dstport, action | filter action = "REJECT" | stats count(dstport) as port_count by srcaddr | filter port_count > 10
#
# 3. Suspicious outbound traffic:
#    fields srcaddr, dstaddr, dstport | filter action = "REJECT" and (dstport in [443, 22, 3389]) | stats count() by srcaddr, dstaddr
#
# 4. Traffic patterns by service:
#    fields srcaddr, dstport, action | stats count() as packets by dstport | sort packets desc
#
# 5. Failed database connections:
#    fields srcaddr, dstport, action | filter action = "REJECT" and dstport = 5432 | stats count() by srcaddr
