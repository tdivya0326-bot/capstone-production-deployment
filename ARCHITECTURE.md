# Architecture

Two-tier application on AWS, defined entirely in Terraform (`main.tf`).

```mermaid
flowchart TB
    U[Users on the internet] --> ALB[Application Load Balancer<br/>public subnets, 2 AZs]
    subgraph VPC[VPC 10.0.0.0/16]
        subgraph PUB[Public subnets]
            ALB
            NAT[NAT Gateway]
        end
        subgraph PRIV[Private subnets]
            ASG[Auto Scaling Group<br/>2-4 EC2 app servers]
            DB[(RDS PostgreSQL<br/>Multi-AZ, encrypted)]
        end
        ALB -->|port 80| ASG
        ASG -->|port 5432| DB
        ASG -->|outbound updates| NAT
    end
    ASG -.->|reads DB password| SM[Secrets Manager]
    ASG -.->|metrics, logs| CW[CloudWatch]
    DB -.->|metrics| CW
    CW -->|alarms| SNS[SNS email alerts]
    DB -.->|daily backups, 7-day PITR| BK[(Automated backups)]
```

## Design notes

- **Network:** only the load balancer is public. App servers and the database sit in private subnets. Security groups chain ALB > app > database.
- **Access:** servers use an IAM role (no access keys). Shell access is through Session Manager, not SSH.
- **Secrets:** the database password is generated and stored by RDS in Secrets Manager. The app role can read only that one secret.
- **Reliability:** two AZs, auto scaling on CPU, Multi-AZ database, ELB health checks replace bad instances automatically.
- **Backups:** automated daily RDS backups with 7-day point-in-time recovery, deletion protection, and a final snapshot on destroy.
- **Monitoring:** CloudWatch alarms for ALB 5xx, unhealthy hosts, DB CPU, and DB free storage, all sent to an SNS email topic.
