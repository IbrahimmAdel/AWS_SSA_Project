# Managed cache policies (AWS-owned IDs, stable across accounts/regions)
locals {
  cachingoptimized_policy_id = "658327ea-f89d-4fab-a63d-7e88639e58f6" # CachingOptimized
  cachingdisabled_policy_id  = "4135ea2d-6df8-44a3-9df3-4b5a84be39ad" # CachingDisabled
}

resource "aws_cloudfront_distribution" "app" {
  enabled     = true
  comment     = "${var.project_name} CDN"
  price_class = "PriceClass_100"
  web_acl_id  = var.acm_certificate_arn != "" ? aws_wafv2_web_acl.cloudfront[0].arn : null

  origin {
    domain_name = aws_lb.app.dns_name
    origin_id   = "alb-origin"

    custom_origin_config {
      http_port              = 80
      https_port              = 443
      origin_protocol_policy  = var.acm_certificate_arn != "" ? "https-only" : "http-only"
      origin_ssl_protocols    = ["TLSv1.2"]
    }
  }

  # Dynamic/default behavior — pass through to the ALB uncached
  default_cache_behavior {
    target_origin_id       = "alb-origin"
    viewer_protocol_policy = "redirect-to-https"
    allowed_methods         = ["GET", "HEAD", "OPTIONS", "PUT", "PATCH", "POST", "DELETE"]
    cached_methods           = ["GET", "HEAD"]
    cache_policy_id          = local.cachingdisabled_policy_id
    compress                 = true
  }

  # Cache static assets aggressively
  ordered_cache_behavior {
    path_pattern            = "/static/*"
    target_origin_id        = "alb-origin"
    viewer_protocol_policy  = "redirect-to-https"
    allowed_methods          = ["GET", "HEAD"]
    cached_methods            = ["GET", "HEAD"]
    cache_policy_id           = local.cachingoptimized_policy_id
    compress                  = true
  }

  restrictions {
    geo_restriction {
      restriction_type = "none"
    }
  }

  viewer_certificate {
    cloudfront_default_certificate = var.acm_certificate_arn == ""
    acm_certificate_arn            = var.acm_certificate_arn != "" ? var.acm_certificate_arn : null
    ssl_support_method              = var.acm_certificate_arn != "" ? "sni-only" : null
    minimum_protocol_version        = "TLSv1.2_2021"
  }

  tags = { Name = "${var.project_name}-cdn" }
}

# CloudFront-scoped WAF Web ACL must live in us-east-1 and is separate from the
# REGIONAL Web ACL attached to the ALB directly.
resource "aws_wafv2_web_acl" "cloudfront" {
  count    = var.acm_certificate_arn != "" ? 1 : 0
  provider = aws.us_east_1

  name        = "${var.project_name}-cf-waf"
  description = "Edge-level OWASP Top 10 protection for CloudFront"
  scope       = "CLOUDFRONT"

  default_action {
    allow {}
  }

  rule {
    name     = "AWS-AWSManagedRulesCommonRuleSet"
    priority = 0

    override_action {
      none {}
    }

    statement {
      managed_rule_group_statement {
        name        = "AWSManagedRulesCommonRuleSet"
        vendor_name = "AWS"
      }
    }

    visibility_config {
      sampled_requests_enabled   = true
      cloudwatch_metrics_enabled = true
      metric_name                = "cfCommonRuleSet"
    }
  }

  visibility_config {
    sampled_requests_enabled   = true
    cloudwatch_metrics_enabled = true
    metric_name                = "${var.project_name}-cf-waf"
  }

  tags = { Name = "${var.project_name}-cf-waf" }
}
