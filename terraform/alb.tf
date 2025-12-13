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

# Service-Specific Target Groups for 5 Microservices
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

# Register Container Hosts with Target Groups
resource "aws_lb_target_group_attachment" "tts_targets" {
  for_each         = toset(aws_instance.container_host[*].id)
  target_group_arn = aws_lb_target_group.tts_tg.arn
  target_id        = each.value
  port             = 8001
}

resource "aws_lb_target_group_attachment" "stt_targets" {
  for_each         = toset(aws_instance.container_host[*].id)
  target_group_arn = aws_lb_target_group.stt_tg.arn
  target_id        = each.value
  port             = 8002
}

resource "aws_lb_target_group_attachment" "chat_targets" {
  for_each         = toset(aws_instance.container_host[*].id)
  target_group_arn = aws_lb_target_group.chat_tg.arn
  target_id        = each.value
  port             = 8003
}

resource "aws_lb_target_group_attachment" "document_reader_targets" {
  for_each         = toset(aws_instance.container_host[*].id)
  target_group_arn = aws_lb_target_group.document_reader_tg.arn
  target_id        = each.value
  port             = 8004
}

resource "aws_lb_target_group_attachment" "quiz_targets" {
  for_each         = toset(aws_instance.container_host[*].id)
  target_group_arn = aws_lb_target_group.quiz_tg.arn
  target_id        = each.value
  port             = 8005
}

# ALB Listener Rules for Path-Based Routing
resource "aws_lb_listener" "front_end" {
  load_balancer_arn = aws_lb.api_gw_alb.arn
  port              = "80"
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.app_tg.arn
  }
}

# Rule 1: Route /api/tts/* to TTS Service
resource "aws_lb_listener_rule" "tts_route" {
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

# Rule 2: Route /api/stt/* to STT Service
resource "aws_lb_listener_rule" "stt_route" {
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

# Rule 3: Route /api/chat/* to Chat Service
resource "aws_lb_listener_rule" "chat_route" {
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

# Rule 4: Route /api/documents/* to Document Reader Service
resource "aws_lb_listener_rule" "document_reader_route" {
  listener_arn = aws_lb_listener.front_end.arn
  priority     = 4

  action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.document_reader_tg.arn
  }

  condition {
    path_pattern {
      values = ["/api/documents/*"]
    }
  }
}

# Rule 5: Route /api/quiz/* to Quiz Service
resource "aws_lb_listener_rule" "quiz_route" {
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