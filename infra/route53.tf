resource "aws_route53_record" "app" {
  count   = var.domain_name != "" && var.hosted_zone_id != "" ? 1 : 0
  zone_id = var.hosted_zone_id
  name    = var.domain_name
  type    = "A"

  alias {
    name                   = aws_cloudfront_distribution.app.domain_name
    zone_id                = aws_cloudfront_distribution.app.hosted_zone_id
    evaluate_target_health = false
  }
}

resource "aws_route53_health_check" "alb" {
  count             = var.domain_name != "" ? 1 : 0
  fqdn              = aws_lb.app.dns_name
  port              = var.acm_certificate_arn != "" ? 443 : 80
  type              = var.acm_certificate_arn != "" ? "HTTPS" : "HTTP"
  resource_path     = "/health"
  request_interval  = 30
  failure_threshold = 3

  tags = { Name = "${var.project_name}-alb-health-check" }
}
