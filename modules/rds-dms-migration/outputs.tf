output "target_db_endpoint" {
  description = "Connection endpoint of the new target RDS instance"
  value       = aws_db_instance.target.address
}

output "target_db_arn" {
  value = aws_db_instance.target.arn
}

output "dms_replication_task_arn" {
  description = "ARN of the DMS task — use this with the AWS CLI to start/monitor/stop the migration"
  value       = aws_dms_replication_task.this.replication_task_arn
}

output "dms_replication_instance_arn" {
  value = aws_dms_replication_instance.this.replication_instance_arn
}
