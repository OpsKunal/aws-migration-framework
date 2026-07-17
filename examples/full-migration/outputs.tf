output "alb_dns_name" {
  value = module.app_tier.alb_dns_name
}

output "cloudfront_domain_name" {
  value = module.cdn.distribution_domain_name
}

output "target_db_endpoint" {
  value = module.migration.target_db_endpoint
}

output "dms_replication_task_arn" {
  description = "Use this ARN to monitor migration progress: aws dms describe-replication-tasks --filters Name=replication-task-arn,Values=<arn>"
  value       = module.migration.dms_replication_task_arn
}
