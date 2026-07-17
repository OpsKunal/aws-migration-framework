############################################
# RDS + DMS Migration Module
# Provisions a target RDS instance and a DMS
# replication setup to migrate from an
# on-prem or other-cloud source database
# with minimal downtime (CDC-enabled).
############################################

# ---- Target RDS Instance ----
resource "aws_db_subnet_group" "target" {
  name       = "${var.name_prefix}-target-subnet-group"
  subnet_ids = var.private_subnet_ids

  tags = var.tags
}

resource "aws_security_group" "rds" {
  name_prefix = "${var.name_prefix}-rds-"
  vpc_id      = var.vpc_id
  description = "Allows DB traffic from DMS and app tier only"

  ingress {
    description     = "DB access from DMS replication instance"
    from_port       = var.db_port
    to_port         = var.db_port
    protocol        = "tcp"
    security_groups = [aws_security_group.dms.id]
  }

  ingress {
    description = "DB access from app tier CIDR"
    from_port   = var.db_port
    to_port     = var.db_port
    protocol    = "tcp"
    cidr_blocks = var.app_tier_cidrs
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(var.tags, { Name = "${var.name_prefix}-rds-sg" })
}

resource "aws_db_instance" "target" {
  identifier             = "${var.name_prefix}-target-db"
  engine                 = var.db_engine
  engine_version         = var.db_engine_version
  instance_class         = var.db_instance_class
  allocated_storage      = var.allocated_storage
  storage_type           = "gp3"
  storage_encrypted      = true
  db_subnet_group_name   = aws_db_subnet_group.target.name
  vpc_security_group_ids = [aws_security_group.rds.id]
  username               = var.db_username
  password               = var.db_password
  multi_az               = var.multi_az
  backup_retention_period = var.backup_retention_period
  skip_final_snapshot    = var.skip_final_snapshot
  deletion_protection    = var.deletion_protection
  apply_immediately      = false

  tags = merge(var.tags, { Name = "${var.name_prefix}-target-db" })
}

# ---- DMS Replication Instance ----
resource "aws_dms_replication_subnet_group" "this" {
  replication_subnet_group_id          = "${var.name_prefix}-dms-subnet-group"
  replication_subnet_group_description = "Subnet group for DMS replication instance"
  subnet_ids                           = var.private_subnet_ids

  tags = var.tags
}

resource "aws_security_group" "dms" {
  name_prefix = "${var.name_prefix}-dms-"
  vpc_id      = var.vpc_id
  description = "Security group for DMS replication instance"

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = merge(var.tags, { Name = "${var.name_prefix}-dms-sg" })
}

resource "aws_dms_replication_instance" "this" {
  replication_instance_id    = "${var.name_prefix}-dms-instance"
  replication_instance_class = var.dms_instance_class
  allocated_storage          = var.dms_storage_gb
  vpc_security_group_ids     = [aws_security_group.dms.id]
  replication_subnet_group_id = aws_dms_replication_subnet_group.this.id
  publicly_accessible        = false
  multi_az                   = var.dms_multi_az

  tags = merge(var.tags, { Name = "${var.name_prefix}-dms-instance" })
}

# ---- Source Endpoint (on-prem / other-cloud DB) ----
resource "aws_dms_endpoint" "source" {
  endpoint_id   = "${var.name_prefix}-source-endpoint"
  endpoint_type = "source"
  engine_name   = var.source_engine
  server_name   = var.source_server_name
  port          = var.db_port
  username      = var.source_db_username
  password      = var.source_db_password
  database_name = var.source_database_name
  ssl_mode      = "require"

  tags = var.tags
}

# ---- Target Endpoint (new RDS instance) ----
resource "aws_dms_endpoint" "target" {
  endpoint_id   = "${var.name_prefix}-target-endpoint"
  endpoint_type = "target"
  engine_name   = var.db_engine
  server_name   = aws_db_instance.target.address
  port          = var.db_port
  username      = var.db_username
  password      = var.db_password
  database_name = var.target_database_name
  ssl_mode      = "require"

  tags = var.tags
}

# ---- Migration Task: full-load + CDC for minimal downtime ----
resource "aws_dms_replication_task" "this" {
  replication_task_id      = "${var.name_prefix}-migration-task"
  replication_instance_arn = aws_dms_replication_instance.this.replication_instance_arn
  source_endpoint_arn      = aws_dms_endpoint.source.endpoint_arn
  target_endpoint_arn      = aws_dms_endpoint.target.endpoint_arn
  migration_type           = var.migration_type # "full-load-and-cdc" recommended for near-zero downtime
  table_mappings           = var.table_mappings_json

  replication_task_settings = var.task_settings_json

  tags = var.tags
}
