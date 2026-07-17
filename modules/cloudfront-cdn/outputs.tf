output "distribution_id" {
  value = aws_cloudfront_distribution.this.id
}

output "distribution_domain_name" {
  description = "CloudFront-assigned domain name — point your final DNS CNAME/ALIAS here"
  value       = aws_cloudfront_distribution.this.domain_name
}
