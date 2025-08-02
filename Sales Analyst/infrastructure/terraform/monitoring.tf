# ============================================================================
# Sales Analytics Platform - VPC Monitoring & Flow Logs
# Task 1.1.2: VPC & Network Configuration - Monitoring and Security
# ============================================================================

# CloudWatch Log Group for VPC Flow Logs
resource "aws_cloudwatch_log_group" "vpc_flow_logs" {
  count = var.enable_flow_logs ? 1 : 0

  name              = "/aws/vpc/flowlogs/${local.vpc_name}"
  retention_in_days = var.flow_logs_retention_days

  tags = merge(local.common_tags, {
    Name    = "${local.vpc_name}-flow-logs"
    Type    = "vpc-flow-logs"
    Purpose = "network-security-monitoring"
  })
}

# IAM role for VPC Flow Logs
resource "aws_iam_role" "vpc_flow_logs" {
  count = var.enable_flow_logs ? 1 : 0

  name = "${local.vpc_name}-flow-logs-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "vpc-flow-logs.amazonaws.com"
        }
      }
    ]
  })

  tags = merge(local.common_tags, {
    Name = "${local.vpc_name}-flow-logs-role"
    Type = "iam-role"
  })
}

# IAM policy for VPC Flow Logs
resource "aws_iam_role_policy" "vpc_flow_logs" {
  count = var.enable_flow_logs ? 1 : 0

  name = "${local.vpc_name}-flow-logs-policy"
  role = aws_iam_role.vpc_flow_logs[0].id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = [
          "logs:CreateLogGroup",
          "logs:CreateLogStream",
          "logs:PutLogEvents",
          "logs:DescribeLogGroups",
          "logs:DescribeLogStreams"
        ]
        Effect   = "Allow"
        Resource = "*"
      }
    ]
  })
}

# VPC Flow Logs
resource "aws_flow_log" "vpc" {
  count = var.enable_flow_logs ? 1 : 0

  iam_role_arn    = aws_iam_role.vpc_flow_logs[0].arn
  log_destination = aws_cloudwatch_log_group.vpc_flow_logs[0].arn
  traffic_type    = "ALL"
  vpc_id          = aws_vpc.main.id

  tags = merge(local.common_tags, {
    Name    = "${local.vpc_name}-flow-logs"
    Type    = "vpc-flow-logs"
    Purpose = "security-and-troubleshooting"
  })
}

# CloudWatch Metric Filters for Security Monitoring
resource "aws_cloudwatch_log_metric_filter" "reject_traffic" {
  count = var.enable_flow_logs ? 1 : 0

  name           = "${local.vpc_name}-rejected-traffic"
  log_group_name = aws_cloudwatch_log_group.vpc_flow_logs[0].name
  pattern        = "[version, account_id, interface_id, srcaddr, dstaddr, srcport, dstport, protocol, packets, bytes, windowstart, windowend, action=\"REJECT\", flowlogstatus]"

  metric_transformation {
    name      = "RejectedTrafficCount"
    namespace = "VPC/FlowLogs"
    value     = "1"
  }
}

# CloudWatch Alarm for Rejected Traffic
resource "aws_cloudwatch_metric_alarm" "high_rejected_traffic" {
  count = var.enable_flow_logs ? 1 : 0

  alarm_name          = "${local.vpc_name}-high-rejected-traffic"
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = "2"
  metric_name         = "RejectedTrafficCount"
  namespace           = "VPC/FlowLogs"
  period              = "300"
  statistic           = "Sum"
  threshold           = "100"
  alarm_description   = "This metric monitors rejected traffic in the VPC"
  alarm_actions       = [] # Add SNS topic ARN for notifications

  tags = merge(local.common_tags, {
    Name    = "${local.vpc_name}-high-rejected-traffic-alarm"
    Type    = "cloudwatch-alarm"
    Purpose = "security-monitoring"
  })
}

# Network ACL for additional security (optional - commented out as security groups are primary)
# resource "aws_network_acl" "main" {
#   vpc_id = aws_vpc.main.id
#   
#   # Allow all inbound traffic (security groups provide primary filtering)
#   ingress {
#     protocol   = "-1"
#     rule_no    = 100
#     action     = "allow"
#     cidr_block = "0.0.0.0/0"
#     from_port  = 0
#     to_port    = 0
#   }
#   
#   # Allow all outbound traffic
#   egress {
#     protocol   = "-1"
#     rule_no    = 100
#     action     = "allow"
#     cidr_block = "0.0.0.0/0"
#     from_port  = 0
#     to_port    = 0
#   }
#   
#   tags = merge(local.common_tags, {
#     Name = "${local.vpc_name}-main-nacl"
#     Type = "network-acl"
#   })
# }

# VPC Peering Connection Placeholder (for multi-region or cross-account)
# This would be used for enterprise customers requiring physical isolation
# resource "aws_vpc_peering_connection" "cross_region" {
#   count = var.tenant_isolation_level == "physical" ? 1 : 0
#   
#   vpc_id      = aws_vpc.main.id
#   peer_vpc_id = var.peer_vpc_id
#   peer_region = var.peer_region
#   auto_accept = false
#   
#   tags = merge(local.common_tags, {
#     Name = "${local.vpc_name}-cross-region-peering"
#     Type = "vpc-peering"
#   })
# }

# CloudTrail for API Logging (if enabled)
resource "aws_cloudtrail" "main" {
  count = var.enable_cloudtrail ? 1 : 0

  name           = "${local.vpc_name}-cloudtrail"
  s3_bucket_name = aws_s3_bucket.cloudtrail[0].bucket

  event_selector {
    read_write_type                  = "All"
    include_management_events        = true
    exclude_management_event_sources = []

    data_resource {
      type   = "AWS::S3::Object"
      values = ["arn:aws:s3:::*/*"]
    }
  }

  tags = merge(local.common_tags, {
    Name    = "${local.vpc_name}-cloudtrail"
    Type    = "cloudtrail"
    Purpose = "api-audit-logging"
  })

  depends_on = [aws_s3_bucket_policy.cloudtrail]
}

# S3 Bucket for CloudTrail
resource "aws_s3_bucket" "cloudtrail" {
  count = var.enable_cloudtrail ? 1 : 0

  bucket        = "${local.vpc_name}-cloudtrail-${random_id.vpc_suffix.hex}"
  force_destroy = var.environment != "prod"

  tags = merge(local.common_tags, {
    Name    = "${local.vpc_name}-cloudtrail-bucket"
    Type    = "s3-bucket"
    Purpose = "cloudtrail-logs"
  })
}

# S3 Bucket Versioning
resource "aws_s3_bucket_versioning" "cloudtrail" {
  count = var.enable_cloudtrail ? 1 : 0

  bucket = aws_s3_bucket.cloudtrail[0].id
  versioning_configuration {
    status = "Enabled"
  }
}

# S3 Bucket Server Side Encryption
resource "aws_s3_bucket_server_side_encryption_configuration" "cloudtrail" {
  count = var.enable_cloudtrail ? 1 : 0

  bucket = aws_s3_bucket.cloudtrail[0].id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

# S3 Bucket Policy for CloudTrail
resource "aws_s3_bucket_policy" "cloudtrail" {
  count = var.enable_cloudtrail ? 1 : 0

  bucket = aws_s3_bucket.cloudtrail[0].id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "AWSCloudTrailAclCheck"
        Effect = "Allow"
        Principal = {
          Service = "cloudtrail.amazonaws.com"
        }
        Action   = "s3:GetBucketAcl"
        Resource = aws_s3_bucket.cloudtrail[0].arn
      },
      {
        Sid    = "AWSCloudTrailWrite"
        Effect = "Allow"
        Principal = {
          Service = "cloudtrail.amazonaws.com"
        }
        Action   = "s3:PutObject"
        Resource = "${aws_s3_bucket.cloudtrail[0].arn}/*"
        Condition = {
          StringEquals = {
            "s3:x-amz-acl" = "bucket-owner-full-control"
          }
        }
      }
    ]
  })
}