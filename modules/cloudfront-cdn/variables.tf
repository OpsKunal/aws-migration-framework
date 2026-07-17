variable "name_prefix" {
  type = string
}

variable "origin_domain_name" {
  description = "DNS name of the origin (typically the ALB DNS name)"
  type        = string
}

variable "price_class" {
  description = "CloudFront price class — PriceClass_100 (cost-optimized, NA/EU only) recommended unless global edge coverage is required"
  type        = string
  default     = "PriceClass_100"
}

variable "default_ttl" {
  type    = number
  default = 3600
}

variable "max_ttl" {
  type    = number
  default = 86400
}

variable "domain_aliases" {
  description = "Custom domain names (CNAMEs) to associate with the distribution"
  type        = list(string)
  default     = []
}

variable "acm_certificate_arn" {
  description = "ACM certificate ARN for custom domain HTTPS (must be in us-east-1). Leave null to use the default CloudFront certificate."
  type        = string
  default     = null
}

variable "tags" {
  type    = map(string)
  default = {}
}
