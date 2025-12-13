# AWS API Gateway Configuration
# Creates REST API with resources for all microservices

# API Gateway REST API
resource "aws_api_gateway_rest_api" "learning_platform" {
  name        = "${local.project_name}-api"
  description = "REST API for Cloud Learning Platform"

  endpoint_configuration {
    types = ["REGIONAL"]
  }

  tags = merge(
    local.common_tags,
    { Name = "${local.project_name}-api" }
  )
}

# API Gateway Resource - TTS
resource "aws_api_gateway_resource" "tts" {
  rest_api_id = aws_api_gateway_rest_api.learning_platform.id
  parent_id   = aws_api_gateway_rest_api.learning_platform.root_resource_id
  path_part   = "tts"
}

# API Gateway Resource - TTS Synthesize
resource "aws_api_gateway_resource" "tts_synthesize" {
  rest_api_id = aws_api_gateway_rest_api.learning_platform.id
  parent_id   = aws_api_gateway_resource.tts.id
  path_part   = "synthesize"
}

# API Gateway Method - TTS Synthesize POST
resource "aws_api_gateway_method" "tts_synthesize_post" {
  rest_api_id      = aws_api_gateway_rest_api.learning_platform.id
  resource_id      = aws_api_gateway_resource.tts_synthesize.id
  http_method      = "POST"
  authorization    = "NONE"
  request_parameters = {
    "method.request.header.Content-Type" = true
  }
}

# API Gateway Integration - TTS to ALB
resource "aws_api_gateway_integration" "tts_synthesize_integration" {
  rest_api_id             = aws_api_gateway_rest_api.learning_platform.id
  resource_id             = aws_api_gateway_resource.tts_synthesize.id
  http_method             = aws_api_gateway_method.tts_synthesize_post.http_method
  type                    = "HTTP_PROXY"
  integration_http_method = "POST"
  uri                     = "http://${aws_lb.main.dns_name}/tts/synthesize"

  request_parameters = {
    "integration.request.header.Content-Type" = "method.request.header.Content-Type"
  }
}

# API Gateway Method Response - TTS
resource "aws_api_gateway_method_response" "tts_synthesize_response" {
  rest_api_id = aws_api_gateway_rest_api.learning_platform.id
  resource_id = aws_api_gateway_resource.tts_synthesize.id
  http_method = aws_api_gateway_method.tts_synthesize_post.http_method
  status_code = "200"

  response_models = {
    "application/json" = "Empty"
  }
}

# API Gateway Integration Response - TTS
resource "aws_api_gateway_integration_response" "tts_synthesize_integration_response" {
  rest_api_id       = aws_api_gateway_rest_api.learning_platform.id
  resource_id       = aws_api_gateway_resource.tts_synthesize.id
  http_method       = aws_api_gateway_method.tts_synthesize_post.http_method
  status_code       = aws_api_gateway_method_response.tts_synthesize_response.status_code
  response_templates = {
    "application/json" = ""
  }
}

# ==================== STT Service ====================

resource "aws_api_gateway_resource" "stt" {
  rest_api_id = aws_api_gateway_rest_api.learning_platform.id
  parent_id   = aws_api_gateway_rest_api.learning_platform.root_resource_id
  path_part   = "stt"
}

resource "aws_api_gateway_resource" "stt_transcribe" {
  rest_api_id = aws_api_gateway_rest_api.learning_platform.id
  parent_id   = aws_api_gateway_resource.stt.id
  path_part   = "transcribe"
}

resource "aws_api_gateway_method" "stt_transcribe_post" {
  rest_api_id      = aws_api_gateway_rest_api.learning_platform.id
  resource_id      = aws_api_gateway_resource.stt_transcribe.id
  http_method      = "POST"
  authorization    = "NONE"
  request_parameters = {
    "method.request.header.Content-Type" = true
  }
}

resource "aws_api_gateway_integration" "stt_transcribe_integration" {
  rest_api_id             = aws_api_gateway_rest_api.learning_platform.id
  resource_id             = aws_api_gateway_resource.stt_transcribe.id
  http_method             = aws_api_gateway_method.stt_transcribe_post.http_method
  type                    = "HTTP_PROXY"
  integration_http_method = "POST"
  uri                     = "http://${aws_lb.main.dns_name}/stt/transcribe"
}

# ==================== Chat Service ====================

resource "aws_api_gateway_resource" "chat" {
  rest_api_id = aws_api_gateway_rest_api.learning_platform.id
  parent_id   = aws_api_gateway_rest_api.learning_platform.root_resource_id
  path_part   = "chat"
}

resource "aws_api_gateway_resource" "chat_messages" {
  rest_api_id = aws_api_gateway_rest_api.learning_platform.id
  parent_id   = aws_api_gateway_resource.chat.id
  path_part   = "messages"
}

resource "aws_api_gateway_method" "chat_messages_post" {
  rest_api_id      = aws_api_gateway_rest_api.learning_platform.id
  resource_id      = aws_api_gateway_resource.chat_messages.id
  http_method      = "POST"
  authorization    = "NONE"
}

resource "aws_api_gateway_integration" "chat_messages_integration" {
  rest_api_id             = aws_api_gateway_rest_api.learning_platform.id
  resource_id             = aws_api_gateway_resource.chat_messages.id
  http_method             = aws_api_gateway_method.chat_messages_post.http_method
  type                    = "HTTP_PROXY"
  integration_http_method = "POST"
  uri                     = "http://${aws_lb.main.dns_name}/chat/messages"
}

resource "aws_api_gateway_method" "chat_messages_get" {
  rest_api_id   = aws_api_gateway_rest_api.learning_platform.id
  resource_id   = aws_api_gateway_resource.chat_messages.id
  http_method   = "GET"
  authorization = "NONE"
}

resource "aws_api_gateway_integration" "chat_messages_get_integration" {
  rest_api_id             = aws_api_gateway_rest_api.learning_platform.id
  resource_id             = aws_api_gateway_resource.chat_messages.id
  http_method             = aws_api_gateway_method.chat_messages_get.http_method
  type                    = "HTTP_PROXY"
  integration_http_method = "GET"
  uri                     = "http://${aws_lb.main.dns_name}/chat/messages"
}

# ==================== Document Reader Service ====================

resource "aws_api_gateway_resource" "documents" {
  rest_api_id = aws_api_gateway_rest_api.learning_platform.id
  parent_id   = aws_api_gateway_rest_api.learning_platform.root_resource_id
  path_part   = "documents"
}

resource "aws_api_gateway_resource" "documents_upload" {
  rest_api_id = aws_api_gateway_rest_api.learning_platform.id
  parent_id   = aws_api_gateway_resource.documents.id
  path_part   = "upload"
}

resource "aws_api_gateway_method" "documents_upload_post" {
  rest_api_id      = aws_api_gateway_rest_api.learning_platform.id
  resource_id      = aws_api_gateway_resource.documents_upload.id
  http_method      = "POST"
  authorization    = "NONE"
  request_parameters = {
    "method.request.header.Content-Type" = true
  }
}

resource "aws_api_gateway_integration" "documents_upload_integration" {
  rest_api_id             = aws_api_gateway_rest_api.learning_platform.id
  resource_id             = aws_api_gateway_resource.documents_upload.id
  http_method             = aws_api_gateway_method.documents_upload_post.http_method
  type                    = "HTTP_PROXY"
  integration_http_method = "POST"
  uri                     = "http://${aws_lb.main.dns_name}/documents/upload"
}

resource "aws_api_gateway_resource" "documents_read" {
  rest_api_id = aws_api_gateway_rest_api.learning_platform.id
  parent_id   = aws_api_gateway_resource.documents.id
  path_part   = "read"
}

resource "aws_api_gateway_method" "documents_read_get" {
  rest_api_id   = aws_api_gateway_rest_api.learning_platform.id
  resource_id   = aws_api_gateway_resource.documents_read.id
  http_method   = "GET"
  authorization = "NONE"
}

resource "aws_api_gateway_integration" "documents_read_integration" {
  rest_api_id             = aws_api_gateway_rest_api.learning_platform.id
  resource_id             = aws_api_gateway_resource.documents_read.id
  http_method             = aws_api_gateway_method.documents_read_get.http_method
  type                    = "HTTP_PROXY"
  integration_http_method = "GET"
  uri                     = "http://${aws_lb.main.dns_name}/documents/read"
}

# ==================== Quiz Service ====================

resource "aws_api_gateway_resource" "quiz" {
  rest_api_id = aws_api_gateway_rest_api.learning_platform.id
  parent_id   = aws_api_gateway_rest_api.learning_platform.root_resource_id
  path_part   = "quiz"
}

resource "aws_api_gateway_resource" "quiz_create" {
  rest_api_id = aws_api_gateway_rest_api.learning_platform.id
  parent_id   = aws_api_gateway_resource.quiz.id
  path_part   = "create"
}

resource "aws_api_gateway_method" "quiz_create_post" {
  rest_api_id      = aws_api_gateway_rest_api.learning_platform.id
  resource_id      = aws_api_gateway_resource.quiz_create.id
  http_method      = "POST"
  authorization    = "NONE"
}

resource "aws_api_gateway_integration" "quiz_create_integration" {
  rest_api_id             = aws_api_gateway_rest_api.learning_platform.id
  resource_id             = aws_api_gateway_resource.quiz_create.id
  http_method             = aws_api_gateway_method.quiz_create_post.http_method
  type                    = "HTTP_PROXY"
  integration_http_method = "POST"
  uri                     = "http://${aws_lb.main.dns_name}/quiz/create"
}

resource "aws_api_gateway_resource" "quiz_submit" {
  rest_api_id = aws_api_gateway_rest_api.learning_platform.id
  parent_id   = aws_api_gateway_resource.quiz.id
  path_part   = "submit"
}

resource "aws_api_gateway_method" "quiz_submit_post" {
  rest_api_id      = aws_api_gateway_rest_api.learning_platform.id
  resource_id      = aws_api_gateway_resource.quiz_submit.id
  http_method      = "POST"
  authorization    = "NONE"
}

resource "aws_api_gateway_integration" "quiz_submit_integration" {
  rest_api_id             = aws_api_gateway_rest_api.learning_platform.id
  resource_id             = aws_api_gateway_resource.quiz_submit.id
  http_method             = aws_api_gateway_method.quiz_submit_post.http_method
  type                    = "HTTP_PROXY"
  integration_http_method = "POST"
  uri                     = "http://${aws_lb.main.dns_name}/quiz/submit"
}

# API Gateway Deployment
resource "aws_api_gateway_deployment" "learning_platform" {
  rest_api_id = aws_api_gateway_rest_api.learning_platform.id
  stage_name  = "prod"

  depends_on = [
    aws_api_gateway_integration.tts_synthesize_integration,
    aws_api_gateway_integration.stt_transcribe_integration,
    aws_api_gateway_integration.chat_messages_integration,
    aws_api_gateway_integration.chat_messages_get_integration,
    aws_api_gateway_integration.documents_upload_integration,
    aws_api_gateway_integration.documents_read_integration,
    aws_api_gateway_integration.quiz_create_integration,
    aws_api_gateway_integration.quiz_submit_integration,
  ]
}

# API Gateway CloudWatch Logging
resource "aws_api_gateway_account" "learning_platform" {
  cloudwatch_role_arn = aws_iam_role.api_gateway_logging.arn
}

resource "aws_iam_role" "api_gateway_logging" {
  name = "${local.project_name}-api-gateway-logging"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "apigateway.amazonaws.com"
        }
      }
    ]
  })

  tags = local.common_tags
}

resource "aws_iam_role_policy" "api_gateway_logging" {
  name = "${local.project_name}-api-gateway-logging-policy"
  role = aws_iam_role.api_gateway_logging.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = [
          "logs:CreateLogGroup",
          "logs:CreateLogStream",
          "logs:PutLogEvents"
        ]
        Resource = "arn:aws:logs:*:*:*"
        Effect   = "Allow"
      }
    ]
  })
}

# API Gateway Stage Logging
resource "aws_api_gateway_stage" "prod" {
  deployment_id = aws_api_gateway_deployment.learning_platform.id
  rest_api_id   = aws_api_gateway_rest_api.learning_platform.id
  stage_name    = "prod"

  logging_level       = "INFO"
  data_trace_enabled  = true
  metrics_enabled     = true

  depends_on = [aws_api_gateway_account.learning_platform]
}

# API Gateway Throttling
resource "aws_api_gateway_stage" "prod_settings" {
  stage_name    = aws_api_gateway_stage.prod.stage_name
  rest_api_id   = aws_api_gateway_rest_api.learning_platform.id
  deployment_id = aws_api_gateway_deployment.learning_platform.id

  variables = {
    environment = "production"
  }
}

# Output API Gateway Endpoint
output "api_gateway_endpoint" {
  value       = aws_api_gateway_deployment.learning_platform.invoke_url
  description = "API Gateway endpoint URL"
}

# Output API Gateway ID
output "api_gateway_id" {
  value       = aws_api_gateway_rest_api.learning_platform.id
  description = "API Gateway REST API ID"
}

# Output API Gateway Stage
output "api_gateway_stage" {
  value       = aws_api_gateway_stage.prod.stage_name
  description = "API Gateway deployment stage"
}
