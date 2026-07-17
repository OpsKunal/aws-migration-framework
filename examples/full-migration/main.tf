############################################
# Full Migration Example
# Wires together VPC, RDS+DMS migration,
# EC2 app tier, and CloudFront into a
# complete migration reference architecture.
############################################

terraform {
  required_version = ">= 1.5.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = var.aws_region
}

locals {
  common_tags = {
    Project     = var.project_name
    Environment = var.environment
    ManagedBy   = "terraform"
  }
}

module "vpc" {
  source = "../../modules/vpc"

  name_prefix           = "${var.project_name}-${var.environment}"
  vpc_cidr               = var.vpc_cidr
  azs                     = var.azs
  public_subnet_cidrs    = var.public_subnet_cidrs
  private_subnet_cidrs   = var.private_subnet_cidrs
  single_nat_gateway     = var.environment != "prod"
  tags                    = local.common_tags
}

module "migration" {
  source = "../../modules/rds-dms-migration"

  name_prefix           = "${var.project_name}-${var.environment}"
  vpc_id                 = module.vpc.vpc_id
  private_subnet_ids    = module.vpc.private_subnet_ids
  app_tier_cidrs         = var.private_subnet_cidrs

  db_engine              = var.db_engine
  db_engine_version      = var.db_engine_version
  db_instance_class      = var.db_instance_class
  allocated_storage      = var.allocated_storage
  db_username            = var.db_username
  db_password            = var.db_password
  target_database_name   = var.database_name
  multi_az               = var.environment == "prod"

  source_engine          = var.source_engine
  source_server_name     = var.source_server_name
  source_db_username     = var.source_db_username
  source_db_password     = var.source_db_password
  source_database_name   = var.database_name

  migration_type         = "full-load-and-cdc"
  table_mappings_json    = file("${path.module}/dms-table-mappings.json")

  tags = local.common_tags
}

module "app_tier" {
  source = "../../modules/ec2-app-tier"

  name_prefix          = "${var.project_name}-${var.environment}"
  vpc_id                = module.vpc.vpc_id
  public_subnet_ids     = module.vpc.public_subnet_ids
  private_subnet_ids    = module.vpc.private_subnet_ids
  ami_id                 = var.app_ami_id
  instance_type          = var.app_instance_type
  min_size                = var.environment == "prod" ? 2 : 1
  max_size                = var.environment == "prod" ? 6 : 2
  desired_capacity        = var.environment == "prod" ? 2 : 1

  tags = local.common_tags
}

module "cdn" {
  source = "../../modules/cloudfront-cdn"

  name_prefix         = "${var.project_name}-${var.environment}"
  origin_domain_name  = module.app_tier.alb_dns_name
  domain_aliases       = var.domain_aliases
  acm_certificate_arn  = var.acm_certificate_arn

  tags = local.common_tags
}
