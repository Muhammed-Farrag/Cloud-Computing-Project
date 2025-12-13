# ============================================================================
# APPLICATION LOAD BALANCER CONFIGURATION
# Purpose: API Gateway with path-based routing for 5 microservices
# Reference: Project Requirements Section 2.4 - "Create ALB with health checks"
# ============================================================================

# Security Group for ALB
resource "aws_security_group" "alb_sg" {
  name        = "alb-sg"
  vpc_id      = aws_vpc.main.id

  # Allow Public HTTP
  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # Allow HTTPS (for future use)
  ingress {
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = { Name = "alb-sg" }
}

# Application Load Balancer
resource "aws_lb" "api_gw_alb" {
  name               = "api-gateway-alb"
  internal           = false
  load_balancer_type = "application"
  security_groups    = [aws_security_group.alb_sg.id]
  subnets            = aws_subnet.public[*].id

  tags = { Name = "api-gateway-alb" }
}

# Default Target Group (general routing)
resource "aws_lb_target_group" "app_tg" {
  name     = "app-target-group"
  port     = 80
  protocol = "HTTP"
  vpc_id   = aws_vpc.main.id
  
  health_check {
    healthy_threshold   = 2
    unhealthy_threshold = 2
    timeout             = 3
    interval            = 30
    path                = "/health"
    matcher             = "200"
  }

  tags = { Name = "app-target-group" }
}

# ============================================================================
# SERVICE-SPECIFIC TARGET GROUPS (5 Microservices)
# Each service gets its own target group for health checks and routing
# ============================================================================

# 1. TTS Service Target Group
resource "aws_lb_target_group" "tts_tg" {
  name     = "tts-service-tg"
  port     = 8001
  protocol = "HTTP"
  vpc_id   = aws_vpc.main.id
  
  health_check {
    healthy_threshold   = 2
    unhealthy_threshold = 2
    timeout             = 3
    interval            = 30
    path                = "/health"
    matcher             = "200-299"
  }

  deregistration_delay = 30

  tags = { Name = "tts-service-target-group" }
}

# 2. STT Service Target Group
resource "aws_lb_target_group" "stt_tg" {
  name     = "stt-service-tg"
  port     = 8002
  protocol = "HTTP"
  vpc_id   = aws_vpc.main.id
  
  health_check {
    healthy_threshold   = 2
    unhealthy_threshold = 2
    timeout             = 3
    interval            = 30
    path                = "/health"
    matcher             = "200-299"
  }

  deregistration_delay = 30

  tags = { Name = "stt-service-target-group" }
}

# 3. Chat Service Target Group
resource "aws_lb_target_group" "chat_tg" {
  name     = "chat-service-tg"
  port     = 8003
  protocol = "HTTP"
  vpc_id   = aws_vpc.main.id
  
  health_check {
    healthy_threshold   = 2
    unhealthy_threshold = 2
    timeout             = 3
    interval            = 30
    path                = "/health"
    matcher             = "200-299"
  }

  deregistration_delay = 30

  tags = { Name = "chat-service-target-group" }
}

# 4. Document Reader Service Target Group
resource "aws_lb_target_group" "document_reader_tg" {
  name     = "document-reader-tg"
  port     = 8004
  protocol = "HTTP"
  vpc_id   = aws_vpc.main.id
  
  health_check {
    healthy_threshold   = 2
    unhealthy_threshold = 2
    timeout             = 3
    interval            = 30
    path                = "/health"
    matcher             = "200-299"
  }

  deregistration_delay = 30

  tags = { Name = "document-reader-target-group" }
}

# 5. Quiz Service Target Group
resource "aws_lb_target_group" "quiz_tg" {
  name     = "quiz-service-tg"
  port     = 8005
  protocol = "HTTP"
  vpc_id   = aws_vpc.main.id
  
  health_check {
    healthy_threshold   = 2
    unhealthy_threshold = 2
    timeout             = 3
    interval            = 30
    path                = "/health"
    matcher             = "200-299"
  }

  deregistration_delay = 30

  tags = { Name = "quiz-service-target-group" }
}

# ============================================================================
# ALB LISTENER - Port 80 with path-based routing rules
# Routes traffic to different services based on URL path
# ============================================================================

resource "aws_lb_listener" "front_end" {
  load_balancer_arn = aws_lb.api_gw_alb.arn
  port              = "80"
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.app_tg.arn
  }
}

# Path-based routing rule for TTS Service
resource "aws_lb_listener_rule" "tts" {
  listener_arn = aws_lb_listener.front_end.arn
  priority     = 1

  action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.tts_tg.arn
  }

  condition {
    path_pattern {
      values = ["/api/tts/*"]
    }
  }
}

# Path-based routing rule for STT Service
resource "aws_lb_listener_rule" "stt" {
  listener_arn = aws_lb_listener.front_end.arn
  priority     = 2

  action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.stt_tg.arn
  }

  condition {
    path_pattern {
      values = ["/api/stt/*"]
    }
  }
}

# Path-based routing rule for Chat Service
resource "aws_lb_listener_rule" "chat" {
  listener_arn = aws_lb_listener.front_end.arn
  priority     = 3

  action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.chat_tg.arn
  }

  condition {
    path_pattern {
      values = ["/api/chat/*"]
    }
  }
}

# Path-based routing rule for Document Reader Service
resource "aws_lb_listener_rule" "document_reader" {
  listener_arn = aws_lb_listener.front_end.arn
  priority     = 4

  action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.document_reader_tg.arn
  }

  condition {
    path_pattern {
      values = ["/api/document/*"]
    }
  }
}

# Path-based routing rule for Quiz Service
resource "aws_lb_listener_rule" "quiz" {
  listener_arn = aws_lb_listener.front_end.arn
  priority     = 5

  action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.quiz_tg.arn
  }

  condition {
    path_pattern {
      values = ["/api/quiz/*"]
    }
  }
}

# ============================================================================
# ALB OUTPUT - Public URL for API Gateway
# ============================================================================

output "alb_dns_name" {
  description = "DNS name of the load balancer for API access"
  value       = aws_lb.api_gw_alb.dns_name
}

output "alb_arn" {
  description = "ARN of the Application Load Balancer"
  value       = aws_lb.api_gw_alb.arn
}

output "alb_zone_id" {
  description = "Zone ID of the load balancer (for Route53)"
  value       = aws_lb.api_gw_alb.zone_id
}
