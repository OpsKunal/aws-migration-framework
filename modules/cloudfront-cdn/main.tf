############################################
# CloudFront CDN Module
# Fronts the ALB with CloudFront for caching,
# TLS termination, and edge performance —
# typically the last hop before DNS cutover.
############################################

resource "aws_cloudfront_distribution" "this" {
  enabled             = true
  is_ipv6_enabled     = true
  comment             = "${var.name_prefix} distribution"
  price_class         = var.price_class
  default_root_object = ""

  origin {
    domain_name = var.origin_domain_name
    origin_id   = "${var.name_prefix}-origin"

    custom_origin_config {
      http_port              = 80
      https_port              = 443
      origin_protocol_policy  = "https-only"
      origin_ssl_protocols    = ["TLSv1.2"]
    }
  }

  default_cache_behavior {
    allowed_methods        = ["GET", "HEAD", "OPTIONS", "PUT", "POST", "PATCH", "DELETE"]
    cached_methods          = ["GET", "HEAD"]
    target_origin_id        = "${var.name_prefix}-origin"
    viewer_protocol_policy  = "redirect-to-https"
    compress                = true

    forwarded_values {
      query_string = true
      headers      = ["Host", "Authorization"]

      cookies {
        forward = "all"
      }
    }

    min_ttl     = 0
    default_ttl = var.default_ttl
    max_ttl     = var.max_ttl
  }

  restrictions {
    geo_restriction {
      restriction_type = "none"
    }
  }

  viewer_certificate {
    acm_certificate_arn      = var.acm_certificate_arn
    ssl_support_method       = var.acm_certificate_arn != null ? "sni-only" : null
    cloudfront_default_certificate = var.acm_certificate_arn == null
    minimum_protocol_version = "TLSv1.2_2021"
  }

  aliases = var.domain_aliases

  tags = var.tags
}
