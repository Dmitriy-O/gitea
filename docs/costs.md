# Monthly cost model

Approximate USD for us-east-1, 730 hours, on-demand Linux, steady minimum capacity, no credits or taxes. These are engineering estimates based on public AWS rates. No signed-in AWS Pricing Calculator or Infracost export was available.

| Service and assumption | dev | prod |
|---|---:|---:|
| EC2 at $0.0104 / $0.0208 per node-hour | 7.59 | 30.37 |
| EBS gp3 at $0.08 per GiB, 12 GiB per node | 0.96 | 1.92 |
| NAT at $0.045 per hour plus 10 / 50 GB processed | 33.30 | 67.95 |
| Public IPv4 at $0.005 per hour for two ALB addresses and each NAT | 10.95 | 14.60 |
| ALB at $0.0225 per hour plus 0.25 / 1 average LCU at $0.008 | 17.89 | 22.27 |
| RDS PostgreSQL at $0.016 / $0.065 per hour plus 20 / 50 GiB gp3, Multi-AZ in prod | 13.98 | 58.95 |
| Valkey at $0.0128 / $0.0256 per node-hour | 9.34 | 37.38 |
| EFS Standard at $0.30 per GB, 5 / 25 GB | 1.50 | 7.50 |
| S3 Standard at $0.023 per GB, 10 / 50 GB including logs | 0.23 | 1.15 |
| Five Secrets Manager secrets and one KMS key | 3.00 | 3.00 |
| CloudWatch planning allowance for logs, alarms, dashboard and custom metrics | 12.00 | 22.00 |
| **Approximate total** | **110.74** | **267.09** |

Shared Packer builds and retained snapshots are additional. Five full 12 GiB snapshots at $0.05 per GiB-month would cost about $3. Actual incremental usage varies. Add cross-AZ traffic, public egress, storage requests, backup overage, extra CPU credits, Lambda invocations, SNS and query volume for a workload-specific estimate.

Use [AWS Pricing Calculator](https://calculator.aws/) with the table inputs before approval. The [AWS price lists](https://pricing.us-east-1.amazonaws.com/offers/v1.0/aws/index.json) publish regional on-demand records for AmazonEC2, AmazonRDS and AmazonElastiCache. Verify the [NAT and IP](https://aws.amazon.com/vpc/pricing/), [ALB](https://aws.amazon.com/elasticloadbalancing/pricing/) and [CloudWatch](https://aws.amazon.com/cloudwatch/pricing/) rates when changing the topology.

## Lab shutdown

Check the account and export the same inputs used for dev. Inventory data and retain anything valuable before destroying a disposable lab. Destroying dev removes EFS and the database without a final snapshot. A non-empty application bucket blocks deletion by default. For intentionally disposable dev data only, set `GITEA_DISPOSABLE_DEV=yes` and apply the storage unit first after reviewing its plan. Destroy an opted-in probe separately with its opt-in still set.

```bash
cd terragrunt/environments/dev
terragrunt run --all -- plan -destroy
# Only after review and data preservation
terragrunt run --all -- destroy
```

Check remaining NAT gateways, EIPs, RDS snapshots, AMIs, storage and log groups. Leave bootstrap state, certificates, validation CNAMEs and budget intact. Secrets scheduled for deletion and retained images can affect recreation. Production has deletion protection and requires a separately reviewed teardown.
