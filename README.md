# Capstone: Production-Shaped Deployment (AWS)

Task 04 - Cloud Computing project.

A two-tier application (load-balanced app servers + PostgreSQL) specified as Terraform code, with backups, monitoring/alerts, a runbook and an architecture diagram, written the way it would be handed to an operations team.

## What is in this repo

| File | Purpose |
|------|---------|
| `main.tf` | All infrastructure: VPC, subnets, security groups, IAM role, ALB, Auto Scaling Group, RDS, CloudWatch alarms, SNS |
| `variables.tf` | Inputs (region, sizes, alert email) |
| `outputs.tf` | Load balancer URL, DB endpoint, secret ARN |
| `ARCHITECTURE.md` | Architecture diagram (Mermaid, renders on GitHub) and design notes |
| `RUNBOOK.md` | Step-by-step response for the two most likely failures |

## How to run it

Requirements: Terraform 1.5+ and an AWS account with credentials configured (`aws configure`).

```bash
terraform init
terraform plan  -var="alert_email=you@example.com"
terraform apply -var="alert_email=you@example.com"
```

After apply, open the `alb_dns_name` output in a browser. Confirm the SNS subscription email so alerts reach you. Clean up with `terraform destroy` (the database has deletion protection, so turn it off first).

This is a design deliverable: you can review it without deploying. Note that a NAT Gateway and Multi-AZ RDS cost money if applied.

## Requirement checklist

| Requirement | Where it is covered |
|-------------|---------------------|
| Infrastructure defined as code | `main.tf`, `variables.tf`, `outputs.tf` |
| Backups, monitoring and alerts | `main.tf` (RDS backups, CloudWatch alarms, SNS), `ARCHITECTURE.md` |
| Runbook for the two most likely failures | `RUNBOOK.md` (app outage, database problems) |
| Architecture diagram | `ARCHITECTURE.md` |

## Key decisions

- Only the load balancer is internet-facing; everything else is private.
- No access keys anywhere: IAM role for servers, Secrets Manager for the DB password.
- Kept simple (HTTP, one NAT gateway, placeholder nginx app) so it stays finished and reviewable. Next steps for real production: HTTPS with ACM, one NAT per AZ, WAF, remote Terraform state.
