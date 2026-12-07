# Runbook: two most likely failures

Alerts go to the SNS topic `capstone-alerts` (email). Dashboards: CloudWatch, alarms prefixed `capstone-`.

---

## Failure 1: Users see errors or the site is down (app tier)

**Alarms:** `capstone-alb-5xx`, `capstone-unhealthy-hosts`

**Likely causes:** bad deploy, app crash, instance failed, database unreachable.

**Diagnose**
1. EC2 console > Target Groups > check which targets are `unhealthy` and the reason shown.
2. Connect to an unhealthy instance with Session Manager (no SSH needed): `aws ssm start-session --target <instance-id>`.
3. Check the service: `systemctl status nginx` and `journalctl -u nginx -n 100`.
4. Check whether the app can reach the DB (see Failure 2).

**Fix**
1. If one instance is bad: terminate it. The Auto Scaling Group launches a replacement automatically.
   `aws autoscaling terminate-instance-in-auto-scaling-group --instance-id <id> --no-should-decrement-desired-capacity`
2. If a recent deploy caused it: roll back by setting the launch template to the previous version, then start an instance refresh:
   `aws autoscaling start-instance-refresh --auto-scaling-group-name <asg-name>`
3. Confirm the 5xx alarm returns to OK and all targets are `healthy`.

**Prevention:** health checks use the ELB, 2+ instances across 2 AZs, deploy changes through Terraform and refresh gradually.

---

## Failure 2: Database unavailable, full, or data lost (data tier)

**Alarms:** `capstone-db-cpu-high`, `capstone-db-storage-low`, app 5xx errors mentioning connection failures

**Likely causes:** storage nearly full, CPU saturated, failover in progress, accidental data deletion.

**Diagnose**
1. RDS console > the instance > Monitoring (CPU, FreeStorageSpace, connections) and Events (look for failover or maintenance).
2. Confirm the DB security group still allows port 5432 from the app security group only.

**Fix**
- **Storage low:** storage autoscaling is enabled up to 100 GB. If the limit is hit, raise `max_allocated_storage` in `main.tf` and run `terraform apply`.
- **CPU high:** find slow queries (Performance Insights or `pg_stat_activity`), then scale up `db_instance_class` and apply.
- **Failover:** Multi-AZ fails over automatically in about 1-2 minutes. The endpoint stays the same; apps reconnect.
- **Data loss or corruption:** restore to a point in time (7 days of backups):
  `aws rds restore-db-instance-to-point-in-time --source-db-instance-identifier <id> --target-db-instance-identifier <id>-restored --restore-time <UTC time>`
  Verify the restored copy, then switch the application to its endpoint.
- **Lost password:** read it from Secrets Manager (`db_secret_arn` output). Never put it in code.

**Backups:** automated daily snapshots, 7-day retention, point-in-time recovery, a final snapshot is taken if the DB is ever destroyed. Test a restore at least once a quarter.
