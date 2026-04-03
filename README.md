# AWS Monitoring Infrastructure

Terraform infrastructure to test a **portable monitoring framework** on AWS. Deploys sample workloads across EC2, ECS Fargate, and RDS with full CloudWatch observability.

## Architecture

```
┌─────────────────────────────────────────────────────────┐
│  VPC (10.0.0.0/16)                                      │
│                                                         │
│  ┌──────────────────┐    ┌──────────────────┐           │
│  │ Public Subnet AZ1│    │ Public Subnet AZ2│           │
│  │  ┌────────────┐  │    │  ┌────────────┐  │           │
│  │  │ EC2 NGINX  │  │    │  │ EC2 NGINX  │  │           │
│  │  │ + CW Agent │  │    │  │ + CW Agent │  │           │
│  │  └────────────┘  │    │  └────────────┘  │           │
│  │  ┌────────────┐  │    │                  │           │
│  │  │ NAT Gateway│  │    │                  │           │
│  │  └────────────┘  │    │                  │           │
│  └──────────────────┘    └──────────────────┘           │
│                                                         │
│  ┌──────────────────┐    ┌──────────────────┐           │
│  │ Private Subnet 1 │    │ Private Subnet 2 │           │
│  │  ┌────────────┐  │    │  ┌────────────┐  │           │
│  │  │ECS Fargate │  │    │  │ECS Fargate │  │           │
│  │  │ (NGINX)    │  │    │  │ (NGINX)    │  │           │
│  │  └────────────┘  │    │  └────────────┘  │           │
│  │  ┌────────────┐  │    │                  │           │
│  │  │    RDS     │  │    │                  │           │
│  │  │ PostgreSQL │  │    │                  │           │
│  │  └────────────┘  │    │                  │           │
│  └──────────────────┘    └──────────────────┘           │
└─────────────────────────────────────────────────────────┘

             ┌─────────────────────────┐
             │     CloudWatch          │
             │  • Dashboard            │
             │  • Log Groups           │
             │  • Metric Filters       │
             │  • Alarms → SNS → Email │
             └─────────────────────────┘
```

## Resources Deployed

| Resource | Details |
|----------|---------|
| **VPC** | 2 public + 2 private subnets, NAT Gateway, IGW |
| **EC2** | 2x t3.micro running NGINX + CloudWatch Agent |
| **ECS Fargate** | Cluster with NGINX service (2 tasks), Container Insights enabled |
| **RDS PostgreSQL** | db.t3.micro with Enhanced Monitoring + Performance Insights |
| **CloudWatch** | Dashboard, 9 alarms, 4 log groups, 2 metric filters |
| **SNS** | Alert topic with optional email subscription |
| **IAM** | Roles for EC2 monitoring, ECS execution/task, RDS monitoring |

## Quick Start

```bash
# 1. Copy and configure variables
cp terraform.tfvars.example terraform.tfvars
# Edit terraform.tfvars with your values

# 2. Initialize and deploy
terraform init
terraform plan
terraform apply

# 3. Check outputs
terraform output
```

## Monitoring Coverage

### Metrics Collected
- **EC2**: CPU, memory, disk, network (via CloudWatch Agent)
- **ECS**: CPU utilization, memory utilization, running task count (Container Insights)
- **RDS**: CPU, storage, connections, Performance Insights

### Alarms Configured
- EC2 high CPU (>80%), status check failures
- ECS high CPU (>80%), high memory (>80%)
- RDS high CPU (>80%), low storage (<5GB), high connections (>50)
- HTTP 5xx error rate (>10 in 10 minutes)

### Log Groups
- `/monitoring-infra/ec2/nginx-access` — NGINX access logs
- `/monitoring-infra/ec2/nginx-error` — NGINX error logs
- `/monitoring-infra/ec2/system` — System logs
- `/ecs/monitoring-infra/sample-app` — ECS container logs

## Cleanup

```bash
terraform destroy
```

## Cost Estimate (us-east-1, dev)

~$50-70/month — mainly from NAT Gateway (~$32), EC2 instances (~$15), and RDS (~$15). ECS Fargate and CloudWatch are minimal at this scale.
