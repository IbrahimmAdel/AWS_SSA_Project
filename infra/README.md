# Terraform — Scalable Web Application Infrastructure

This directory contains a complete Terraform configuration for the architecture described in the [top-level README](../README.md) and [deployment guide](../deployment-guide.pdf): a multi-AZ VPC, ALB + Auto Scaling Group, Multi-AZ RDS, CloudFront, WAF, Route 53, and CloudWatch/SNS alerting.

## Files

| File | Contents |
|---|---|
| `provider.tf` | Terraform/provider version pinning, AWS provider (+ `us-east-1` alias for CloudFront/WAF) |
| `variables.tf` | All configurable inputs, with sensible defaults |
| `vpc.tf` | VPC, 6 subnets (2 AZs × 3 tiers), IGW, NAT Gateways, route tables, NACL |
| `security_groups.tf` | `alb-sg`, `app-sg`, `db-sg` with least-privilege rules |
| `iam.tf` | EC2 instance role/profile for SSM Session Manager + scoped Secrets Manager read |
| `database.tf` | Multi-AZ RDS instance, DB subnet group, Secrets Manager credential |
| `compute.tf` | Launch Template, Auto Scaling Group, target-tracking + step scaling policies |
| `alb.tf` | Application Load Balancer, target group, HTTP/HTTPS listeners |
| `waf.tf` | Regional WAFv2 Web ACL (AWS managed rule groups) attached to the ALB |
| `cloudfront.tf` | CloudFront distribution + edge-scoped WAF Web ACL (`us-east-1`) |
| `route53.tf` | Alias record + health check (only created if `domain_name` is set) |
| `cloudwatch.tf` | SNS topic, CloudWatch alarms, and an operational dashboard |
| `outputs.tf` | ALB DNS name, CloudFront domain, RDS endpoint, application URL, etc. |
| `terraform.tfvars.example` | Copy to `terraform.tfvars` and fill in your values |

## Usage

```bash
cd infra
cp terraform.tfvars.example terraform.tfvars
# edit terraform.tfvars with your values

terraform init
terraform plan
terraform apply
```

On success, Terraform prints the ALB DNS name, CloudFront domain, and application URL. Without `domain_name`/`acm_certificate_arn` set, the stack still deploys fully — CloudFront serves over its default `*.cloudfront.net` HTTPS certificate and the ALB listens on plain HTTP. Set those three variables (`domain_name`, `hosted_zone_id`, `acm_certificate_arn`) once you have a custom domain and an ACM certificate to enable HTTPS end-to-end and the Route 53 alias record.

## Notable design choices

- **One NAT Gateway per AZ** (`single_nat_gateway = false` by default) so a single AZ failure never takes down outbound connectivity for the other AZ. Set to `true` for cheaper non-prod environments.
- **DB credentials** are generated with `random_password` and stored in Secrets Manager, never in plaintext variables or state-visible outputs (the `rds_endpoint` output is marked `sensitive`). The EC2 instance role is scoped to read only that one secret.
- **IMDSv2 is enforced** (`http_tokens = "required"`) on the launch template as a baseline hardening step.
- **Two separate WAF Web ACLs** are created: a `REGIONAL` one attached directly to the ALB, and a `CLOUDFRONT`-scoped one (in `us-east-1`) attached to the distribution — CloudFront requires its own scope and region regardless of where the rest of the stack lives.
- **`deletion_protection = true`** is set on both the RDS instance and the ALB. Disable it (or run `terraform destroy` with the appropriate `-target`/manual console steps) before tearing down — see Section 16 of the deployment guide.
- The bootstrap script (`../scripts/bootstrap.sh`) is a minimal placeholder that installs Apache and exposes `/health`. Replace it with your real deployment mechanism (systemd unit, container runtime, CodeDeploy agent, etc.) — the templated variables (`db_secret_arn`, `db_endpoint`, `app_port`, `aws_region`) are already wired through from Terraform.

## State management

This configuration uses local state by default. For team use, uncomment and configure the `backend "s3"` block in `provider.tf` (S3 bucket + DynamoDB lock table) before running `terraform init`.

## Cleanup

```bash
terraform destroy
```

Note `deletion_protection` on the RDS instance and ALB will block destruction until you either set those fields to `false` and re-apply, or remove protection manually in the console first.
