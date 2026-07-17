variable "name_prefix" {
  description = "Prefix for all resource names"
  type        = string
}

variable "vpc_id" {
  description = "VPC ID to deploy resources into"
  type        = string
}

variable "private_subnet_ids" {
  description = "Private subnet IDs for RDS and DMS"
  type        = list(string)
}

variable "app_tier_cidrs" {
  description = "CIDR blocks allowed to reach the target DB (typically app-tier subnet CIDRs)"
  type        = list(string)
}

# ---- Target DB settings ----
variable "db_engine" {
  description = "Target RDS engine (e.g. postgres, mysql, mariadb)"
  type        = string
  default     = "postgres"
}

variable "db_engine_version" {
  type    = string
  default = "16.3"
}

variable "db_instance_class" {
  type    = string
  default = "db.r6g.large"
}

variable "allocated_storage" {
  type    = number
  default = 100
}

variable "db_port" {
  type    = number
  default = 5432
}

variable "db_username" {
  type      = string
  sensitive = true
}

variable "db_password" {
  type      = string
  sensitive = true
}

variable "target_database_name" {
  type = string
}

variable "multi_az" {
  type    = bool
  default = true
}

variable "backup_retention_period" {
  type    = number
  default = 7
}

variable "skip_final_snapshot" {
  type    = bool
  default = false
}

variable "deletion_protection" {
  type    = bool
  default = true
}

# ---- Source DB settings (on-prem / other cloud) ----
variable "source_engine" {
  description = "Source engine name recognized by DMS (e.g. postgres, mysql, oracle, sqlserver)"
  type        = string
}

variable "source_server_name" {
  description = "Hostname or IP of the source database"
  type        = string
}

variable "source_db_username" {
  type      = string
  sensitive = true
}

variable "source_db_password" {
  type      = string
  sensitive = true
}

variable "source_database_name" {
  type = string
}

# ---- DMS instance settings ----
variable "dms_instance_class" {
  type    = string
  default = "dms.r6g.large"
}

variable "dms_storage_gb" {
  type    = number
  default = 100
}

variable "dms_multi_az" {
  type    = bool
  default = false
}

# ---- Migration task settings ----
variable "migration_type" {
  description = "DMS migration type: 'full-load', 'cdc', or 'full-load-and-cdc' (recommended for minimal downtime cutovers)"
  type        = string
  default     = "full-load-and-cdc"
}

variable "table_mappings_json" {
  description = "JSON string defining DMS table mapping rules (which schemas/tables to migrate)"
  type        = string
}

variable "task_settings_json" {
  description = "JSON string defining DMS task settings (logging, error handling, validation)"
  type        = string
  default     = null
}

variable "tags" {
  type    = map(string)
  default = {}
}
