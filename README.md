# Scalable Web Application with ALB and Auto Scaling (AWS, EC2-Based)

A production-grade, highly available web application architecture on AWS: EC2 instances in a multi-AZ VPC, fronted by an Application Load Balancer and AWS WAF, scaled automatically with an Auto Scaling Group, cached at the edge with CloudFront, and backed by a Multi-AZ RDS database. All compute and data resources sit in private subnets, with Systems Manager Session Manager providing bastion-free access.

📄 **Full step-by-step deployment guide:** [`deployment-guide.pdf`](./deployment-guide.pdf)

---

## Architecture

```mermaid
flowchart TD
    User(["👤 Users"]) --> R53["Route 53<br/>Alias + Health Checks"]
    R53 --> CF["CloudFront<br/>CDN / Static Cache"]
    CF --> WAF["AWS WAF<br/>OWASP Top 10 Rules"]
    WAF --> ALB["Application Load Balancer<br/>(spans 2 AZs)"]

    subgraph VPC["VPC 10.0.0.0/16"]
        direction TB

        subgraph AZA["Availability Zone A"]
            direction TB
            PubA["Public Subnet A<br/>NAT Gateway A"]
            AppA["Private App Subnet A<br/>EC2 (ASG)"]
            DataA["Private Data Subnet A<br/>RDS Primary"]
            PubA --> AppA --> DataA
        end

        subgraph AZB["Availability Zone B"]
            direction TB
            PubB["Public Subnet B<br/>NAT Gateway B"]
            AppB["Private App Subnet B<br/>EC2 (ASG)"]
            DataB["Private Data Subnet B<br/>RDS Standby"]
            PubB --> AppB --> DataB
        end

        DataA <-.->|"sync replication"| DataB
    end

    ALB --> AppA
    ALB --> AppB

    CW["CloudWatch + SNS<br/>Alarms & Notifications"]
    SSM["Systems Manager<br/>Session Manager"]
    AppA -.-> CW
    AppB -.-> CW
    SSM -.->|"bastion-free access"| AppA
    SSM -.->|"bastion-free access"| AppB

    style VPC fill:#f8f9fa,stroke:#232f3e,stroke-width:2px
    style ALB fill:#fff3cd,stroke:#ff9900,stroke-width:2px
    style WAF fill:#fdeaea,stroke:#c0392b,stroke-width:2px
    style CF fill:#e6e0ff,stroke:#8c4fff,stroke-width:2px
    style R53 fill:#e6e0ff,stroke:#8c4fff,stroke-width:2px
```

> A static copy of this diagram is also included as [`architecture.svg`](./architecture.svg).

**Request flow:** Route 53 resolves the domain to CloudFront → CloudFront serves cached static assets and forwards dynamic requests through WAF → WAF filters malicious requests (OWASP Top 10) → ALB load-balances across the Auto Scaling Group → EC2 instances in private app subnets read/write to the Multi-AZ RDS primary, which synchronously replicates to a standby in the second AZ.

---

## Key AWS Services

| Service | Role |
|---|---|
| **VPC** | Public & private subnets across 2 AZs, NAT Gateways, Security Groups, NACLs |
| **EC2 + Auto Scaling Group** | Launch Template, target-tracking and step scaling policies |
| **ALB + WAF** | Layer 7 routing, listener rules, managed rule groups for OWASP Top 10 |
| **CloudFront** | Edge caching for static assets, reduced latency |
| **RDS Multi-AZ** | MySQL/PostgreSQL with automated synchronous failover |
| **Route 53** | Alias record to ALB/CloudFront, health checks |
| **Systems Manager** | Session Manager — bastion-free, SSH-key-free instance access |
| **CloudWatch + SNS** | Dashboards, alarms, and notifications |

---

## Repository Structure

```
.
├── README.md                    # This file
├── deployment-guide.pdf         # Full step-by-step deployment guide (CLI/console walkthrough)
├── architecture.svg             # Standalone architecture diagram
├── infra/                       # Complete Terraform configuration
│   ├── README.md                 # Terraform-specific usage notes
│   ├── provider.tf
│   ├── variables.tf
│   ├── vpc.tf
│   ├── security_groups.tf
│   ├── iam.tf
│   ├── database.tf
│   ├── compute.tf
│   ├── alb.tf
│   ├── waf.tf
│   ├── cloudfront.tf
│   ├── route53.tf
│   ├── cloudwatch.tf
│   ├── outputs.tf
│   └── terraform.tfvars.example
└── scripts/
    └── bootstrap.sh              # EC2 user-data bootstrap script (templated by Terraform)
```

Two equivalent ways to deploy this project are included:
- **Terraform** (`infra/`) — deploy the whole stack with `terraform apply`. See [`infra/README.md`](./infra/README.md).
- **Manual / AWS CLI walkthrough** (`deployment-guide.pdf`) — the same architecture, built step-by-step via CLI or Console, useful for learning what each piece does.

---

## Quick Start (Terraform)

```bash
cd infra
cp terraform.tfvars.example terraform.tfvars
# edit terraform.tfvars with your values
terraform init
terraform plan
terraform apply
```

## Quick Start (Manual)

1. **Prerequisites**: AWS account with sufficient IAM permissions, AWS CLI v2 configured, and (optionally) a Route 53 hosted zone for a custom domain.
2. Follow [`deployment-guide.pdf`](./deployment-guide.pdf) in order:
   1. VPC, subnets, and routing (2 AZs × 3 subnet tiers)
   2. Security Groups & NACLs
   3. Multi-AZ RDS database
   4. IAM role + Systems Manager access
   5. Launch Template + Auto Scaling Group
   6. Application Load Balancer + target groups
   7. AWS WAF (OWASP Top 10 managed rules)
   8. CloudFront distribution
   9. Route 53 DNS + health checks
   10. CloudWatch alarms + SNS notifications
3. Validate the deployment (target health, failover, scaling, WAF blocking) — see **Section 14** of the guide.
4. Tear down with the cleanup steps in **Section 16** of the guide, or `terraform destroy`, to avoid ongoing charges.

---

## Learning Outcomes

- Design VPCs with correct subnet, route table, and NAT Gateway configurations
- Build highly available architectures across multiple Availability Zones
- Configure ALB listener rules and target group health checks
- Implement Auto Scaling with target tracking and step scaling policies
- Secure applications with WAF, Security Groups, and private subnets
- Use Systems Manager Session Manager as a bastion-free access alternative

---

## Estimated Cost

Approximate on-demand cost for the minimum-capacity setup in `us-east-1` is **~$260–280/month**, dominated by RDS Multi-AZ and NAT Gateway data processing charges. See Section 15 of the deployment guide for a full breakdown and cost-optimization tips.

---

## License

Add a license of your choice (e.g. MIT) if this repository will be public.
