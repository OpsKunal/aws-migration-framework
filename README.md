# AWS Migration Framework

Reusable Terraform modules and scripts for migrating an application and its
database into AWS with minimal downtime, using **AWS DMS** for the data
migration and a standard VPC → RDS → EC2/ASG → ALB → CloudFront reference
architecture for the target environment.

## Why this exists

Most "migrate to AWS" efforts reinvent the same pieces: a VPC, a target
database, a DMS replication task, an app tier, and a CDN in front of it.
This repo packages those as independent, composable Terraform modules so a
migration can be stood up in hours instead of days, and torn down just as
easily for a dry run.

## Architecture

```
                         ┌────────────────────┐
   Source DB  ───CDC───► │   AWS DMS           │
 (on-prem/other cloud)   │ (full-load + CDC)    │
                         └─────────┬───────────┘
                                   │
                                   ▼
 Internet ─► CloudFront ─► ALB ─► ASG (EC2) ─► RDS (target)
                                   │
                              private subnets
                              (VPC module)
```

## Modules

| Module | Purpose |
|---|---|
| [`modules/vpc`](modules/vpc) | Multi-AZ VPC with public/private subnets, IGW, NAT gateway(s) |
| [`modules/rds-dms-migration`](modules/rds-dms-migration) | Target RDS instance + DMS replication instance/task with full-load-and-CDC migration from a source DB |
| [`modules/ec2-app-tier`](modules/ec2-app-tier) | ALB + Auto Scaling Group app tier with target-tracking scaling |
| [`modules/cloudfront-cdn`](modules/cloudfront-cdn) | CloudFront distribution fronting the ALB |

## Usage

See [`examples/full-migration`](examples/full-migration) for a complete
working example that wires all four modules together.

```bash
cd examples/full-migration
cp terraform.tfvars.example terraform.tfvars
# edit terraform.tfvars with real values — never commit this file
terraform init
terraform plan
terraform apply
```

## Migration workflow

1. **Provision** the target infrastructure (`terraform apply`) — this
   creates the RDS target and starts a DMS full-load-and-CDC task.
2. **Validate** the initial full load and ongoing CDC replication with
   [`scripts/validate-dms-task.sh`](scripts/validate-dms-task.sh).
3. **Pre-cutover checks** — run
   [`scripts/pre-migration-checklist.sh`](scripts/pre-migration-checklist.sh)
   to confirm the DMS instance and target RDS are healthy.
4. **Cutover** — during a low-traffic window, stop writes to the source,
   let CDC catch up fully, repoint the application connection string (or
   DNS) to the new RDS endpoint, then repoint DNS to the CloudFront
   distribution.
5. **Decommission** the DMS task once the target has been stable in
   production for the agreed bake-in period.

## Design notes

- **Minimal downtime**: the DMS module defaults to `full-load-and-cdc`
  rather than a one-shot `full-load`, so the target stays in sync with the
  source right up to cutover instead of requiring a long write-freeze.
- **Cost-conscious defaults**: `single_nat_gateway` and reduced ASG sizing
  are used automatically for non-prod environments in the example.
- **Least-privilege networking**: RDS only accepts traffic from the DMS
  security group and the app-tier CIDR — not the whole VPC.
- **State**: this example does not configure a remote backend. Add an S3 +
  DynamoDB (or Terraform Cloud) backend block before using this beyond a
  local test.

## Requirements

- Terraform >= 1.5.0
- AWS provider ~> 5.0
- AWS CLI configured with credentials that can create VPC/RDS/DMS/EC2/CloudFront resources

## Not included (by design)

This is infrastructure scaffolding, not a turnkey migration tool. It does
not handle application-level schema conversion (see **AWS SCT** for that),
secrets management (wire `db_password` variables to Secrets Manager/SSM in
your own root module), or DNS cutover automation.
