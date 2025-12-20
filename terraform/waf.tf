# ============================================================================
# AWS WAF (WEB APPLICATION FIREWALL) - PHASE 3 REQUIREMENT
# Purpose: Protect ALB from common web exploits and DDoS attacks
# Includes rate limiting, SQL injection, XSS, and bot protection
# ============================================================================

# ============================================================================
# WAF WEB ACL
# ============================================================================
# NOTE: WAF already exists in AWS - will import after VPC Flow Logs deploy

/*
resource "aws_wafv2_web_acl" "alb_waf" {
  name  = "cloud-learning-alb-waf"
  scope = "REGIONAL"  # For ALB protection

  default_action {
    allow {}  # Default: allow traffic (rules block bad traffic)
  }

  # ============================================================================
  # RULE 1: RATE LIMITING
  # ============================================================================
  # Protect against DDoS and brute force attacks
  rule {
    name     = "RateLimitRule"
    priority = 1

    action {
      block {
        custom_response {
          response_code = 429
          custom_response_body_key = "rate_limit_response"
        }
      }
    }

    statement {
      rate_based_statement {
        limit              = 2000  # Requests per 5-minute window
        aggregate_key_type = "IP"  # Per IP address
        
        # Scope down: don't rate limit ALB health checks
        scope_down_statement {
          not_statement {
            statement {
              byte_match_statement {
                field_to_match {
                  uri_path {}
                }
                positional_constraint = "EXACTLY"
                search_string          = "/health"
                text_transformation {
                  priority = 0
                  type     = "LOWERCASE"
                }
              }
            }
          }
        }
      }
    }

    visibility_config {
      cloudwatch_metrics_enabled = true
      metric_name                = "RateLimitRule"
      sampled_requests_enabled   = true
    }
  }

  # ============================================================================
  # RULE 2: AWS MANAGED RULE - SQL INJECTION
  # ============================================================================
  rule {
    name     = "AWSManagedRulesSQLiRuleSet"
    priority = 2

    override_action {
      none {}  # Use rule group's action
    }

    statement {
      managed_rule_group_statement {
        name        = "AWSManagedRulesSQLiRuleSet"
        vendor_name = "AWS"

        # Exclude API endpoints that legitimately use SQL queries
        rule_action_override {
          name = "SQLiProtection"
          action_to_use {
            count {}  # Monitor without blocking
          }
        }
      }
    }

    visibility_config {
      cloudwatch_metrics_enabled = true
      metric_name                = "SQLiProtection"
      sampled_requests_enabled   = true
    }
  }

  # ============================================================================
  # RULE 3: AWS MANAGED RULE - KNOWN BAD INPUTS
  # ============================================================================
  rule {
    name     = "AWSManagedRulesKnownBadInputsRuleSet"
    priority = 3

    override_action {
      none {}
    }

    statement {
      managed_rule_group_statement {
        name        = "AWSManagedRulesKnownBadInputsRuleSet"
        vendor_name = "AWS"
      }
    }

    visibility_config {
      cloudwatch_metrics_enabled = true
      metric_name                = "KnownBadInputs"
      sampled_requests_enabled   = true
    }
  }

  # ============================================================================
  # RULE 4: AWS MANAGED RULE - COMMON RULE SET
  # ============================================================================
  rule {
    name     = "AWSManagedRulesCommonRuleSet"
    priority = 4

    override_action {
      none {}
    }

    statement {
      managed_rule_group_statement {
        name        = "AWSManagedRulesCommonRuleSet"
        vendor_name = "AWS"

        # Exclude specific rules to avoid false positives
        rule_action_override {
          name = "SizeRestrictions_BODY"
          action_to_use {
            count {}  # Monitor large request bodies
          }
        }

        rule_action_override {
          name = "GenericRFI_BODY"
          action_to_use {
            count {}  # Monitor RFI attempts
          }
        }
      }
    }

    visibility_config {
      cloudwatch_metrics_enabled = true
      metric_name                = "CommonRuleSet"
      sampled_requests_enabled   = true
    }
  }

  # ============================================================================
  # RULE 5: AWS MANAGED RULE - ANONYMOUS IP LIST
  # ============================================================================
  rule {
    name     = "AWSManagedRulesAmazonIpReputationList"
    priority = 5

    override_action {
      none {}
    }

    statement {
      managed_rule_group_statement {
        name        = "AWSManagedRulesAmazonIpReputationList"
        vendor_name = "AWS"
      }
    }

    visibility_config {
      cloudwatch_metrics_enabled = true
      metric_name                = "AmazonIpReputationList"
      sampled_requests_enabled   = true
    }
  }

  # ============================================================================
  # RULE 6: CUSTOM - GEOGRAPHIC BLOCKING (Optional - disabled by default)
  # ============================================================================
  # Uncomment to enable geographic blocking
  # Requires at least one country code
  # rule {
  #   name     = "GeoBlockingRule"
  #   priority = 6
  #
  #   action {
  #     block {
  #       custom_response {
  #         response_code = 403
  #         custom_response_body_key = "geo_blocked_response"
  #       }
  #     }
  #   }
  #
  #   statement {
  #     geo_match_statement {
  #       country_codes = ["CN", "RU", "KP"]  # Block China, Russia, North Korea
  #     }
  #   }
  #
  #   visibility_config {
  #     cloudwatch_metrics_enabled = true
  #     metric_name                = "GeoBlockingRule"
  #     sampled_requests_enabled   = true
  #   }
  # }

  # ============================================================================
  # RULE 7: CUSTOM - BLOCK COMMON EXPLOIT PATTERNS
  # ============================================================================
  rule {
    name     = "BlockCommonExploits"
    priority = 7

    action {
      block {}
    }

    statement {
      or_statement {
        statement {
          byte_match_statement {
            field_to_match {
              uri_path {}
            }
            positional_constraint = "CONTAINS"
            search_string         = "../"  # Directory traversal
            text_transformation {
              priority = 0
              type     = "URL_DECODE"
            }
          }
        }

        statement {
          byte_match_statement {
            field_to_match {
              body {
                oversize_handling = "CONTINUE"
              }
            }
            positional_constraint = "CONTAINS"
            search_string         = "<script"  # XSS attempt
            text_transformation {
              priority = 0
              type     = "HTML_ENTITY_DECODE"
            }
          }
        }

        statement {
          byte_match_statement {
            field_to_match {
              uri_path {}
            }
            positional_constraint = "CONTAINS"
            search_string         = "union select"  # SQL injection pattern
            text_transformation {
              priority = 0
              type     = "LOWERCASE"
            }
          }
        }
      }
    }

    visibility_config {
      cloudwatch_metrics_enabled = true
      metric_name                = "BlockCommonExploits"
      sampled_requests_enabled   = true
    }
  }

  # ============================================================================
  # RULE 8: ALLOW HEALTH CHECK TRAFFIC
  # ============================================================================
  rule {
    name     = "AllowHealthChecks"
    priority = 0  # Higher priority = evaluated first

    action {
      allow {}
    }

    statement {
      byte_match_statement {
        field_to_match {
          uri_path {}
        }
        positional_constraint = "EXACTLY"
        search_string         = "/health"
        text_transformation {
          priority = 0
          type     = "LOWERCASE"
        }
      }
    }

    visibility_config {
      cloudwatch_metrics_enabled = false  # Don't log health checks
      metric_name                = "AllowHealthChecks"
      sampled_requests_enabled   = false
    }
  }

  # ============================================================================
  # CUSTOM RESPONSE BODIES
  # ============================================================================
  custom_response_body {
    key          = "rate_limit_response"
    content      = "Too many requests. Please try again later."
    content_type = "TEXT_PLAIN"
  }

  # Geo-blocked response (uncomment if geo-blocking rule is enabled)
  # custom_response_body {
  #   key          = "geo_blocked_response"
  #   content      = "Access denied from your region."
  #   content_type = "TEXT_PLAIN"
  # }

  # ============================================================================
  # WAF ACL VISIBILITY CONFIG
  # ============================================================================
  visibility_config {
    cloudwatch_metrics_enabled = true
    metric_name                = "CloudLearningWAF"
    sampled_requests_enabled   = true
  }

  tags = {
    Name        = "cloud-learning-waf"
    Environment = var.environment
    Phase       = "3"
  }
}

# ============================================================================
# ASSOCIATE WAF WITH ALB
# ============================================================================

resource "aws_wafv2_web_acl_association" "alb" {
  resource_arn = aws_lb.api_gw_alb.arn
  web_acl_arn  = aws_wafv2_web_acl.alb_waf.arn
}

# ============================================================================
# CLOUDWATCH ALARMS FOR WAF VIOLATIONS
# ============================================================================

# Alarm: High rate of blocked requests
resource "aws_cloudwatch_metric_alarm" "waf_blocked_requests_high" {
  alarm_name          = "waf-blocked-requests-high"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 2
  metric_name         = "BlockedRequests"
  namespace           = "AWS/WAFV2"
  period              = 300  # 5 minutes
  statistic           = "Sum"
  threshold           = 100  # Alert if > 100 blocked requests in 5 min
  alarm_description   = "Alert when WAF blocks > 100 requests in 5 minutes"
  alarm_actions       = []  # Add SNS topic ARN for notifications

  dimensions = {
    WebACL = aws_wafv2_web_acl.alb_waf.name
    Region = var.aws_region
  }

  tags = {
    Name = "waf-blocked-requests-alarm"
  }
}

# Alarm: SQL injection attempts detected
resource "aws_cloudwatch_metric_alarm" "waf_sqli_attempts" {
  alarm_name          = "waf-sqli-attempts"
  comparison_operator = "GreaterThanOrEqualToThreshold"
  evaluation_periods  = 1
  metric_name         = "BlockedRequests"
  namespace           = "AWS/WAFV2"
  period              = 300
  statistic           = "Sum"
  threshold           = 5  # Alert if any SQL injection attempts
  alarm_description   = "Alert on SQL injection detection"
  alarm_actions       = []  # Add SNS topic ARN

  dimensions = {
    WebACL = aws_wafv2_web_acl.alb_waf.name
    Rule   = "AWSManagedRulesSQLiRuleSet"
    Region = var.aws_region
  }

  tags = {
    Name = "waf-sqli-alarm"
  }
}

# ============================================================================
# OUTPUTS
# ============================================================================

output "waf_web_acl_arn" {
  description = "ARN of the WAF Web ACL"
  value       = aws_wafv2_web_acl.alb_waf.arn
}

output "waf_web_acl_id" {
  description = "ID of the WAF Web ACL"
  value       = aws_wafv2_web_acl.alb_waf.id
}

output "waf_association_arn" {
  description = "ARN of WAF association with ALB"
  value       = aws_wafv2_web_acl_association.alb.resource_arn
}
*/

# After importing WAF, uncomment above resource and outputs
