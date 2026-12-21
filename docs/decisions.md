# Architecture decisions

## ADR 1 — Disposable nodes and shared state

**Accepted.** An instance can disappear between requests. Git repositories require filesystem semantics, so mount a regional EFS access point on every node with TLS, IAM and POSIX identity 1001. Block startup unless the mount exists and the git account can write. Use the S3 storage driver for attachments, packages, avatars and LFS with an instance role. RDS PostgreSQL holds relational data and the issue index. Keep code indexing disabled. Replacement nodes require no local state recovery. An EFS or RDS interruption affects the whole fleet.

## ADR 2 — Scale on CPU at 60%

**Accepted as an initial threshold.** Git pack generation, compression and repository traversal can cost much more than a page view. Average ASG CPU with detailed monitoring better reflects those workloads than an unweighted request count. A 60% target leaves room for bursts while a replacement mounts EFS and starts Gitea. Use 180 seconds of warmup and a 300-second health grace period. Review p95 and CPU credits together. Increasing replicas cannot fix saturated RDS or EFS. Revisit the threshold after collecting real traffic.

## ADR 3 — Coordinate cron across nodes

**Accepted for Gitea 28.4.0.** [The scheduler](https://github.com/go-gitea/gitea/blob/v28.4.0/services/cron/cron.go) starts in each Gitea process. Each node schedules the same enabled jobs. [Task.RunWithUser](https://github.com/go-gitea/gitea/blob/v28.4.0/services/cron/tasks.go) attempts a lock named `cron_task:<name>`. The [default memory locker](https://github.com/go-gitea/gitea/blob/v28.4.0/modules/globallock/globallock.go) only coordinates a single process. Configure `[global_lock]` with the shared TLS Valkey endpoint on logical database 4. Cache, sessions, queues and websocket events use databases 0 through 3.

| Default schedule or event | Jobs to review | Consequence of overlapping execution |
|---|---|---|
| Every 10 minutes | update_mirrors | Repeated fetches and competing repository writes |
| Midnight | repo_health_check, sync_external_users, cleanup_hook_task_table, cleanup_action_runs | Duplicate scans, identity updates and row contention |
| Startup and midnight | archive_cleanup, check_repo_stats, update_migration_poster_id, cleanup_actions, deleted_branches_cleanup, cleanup_packages | Extra I/O and races when rolling or scaling |
| When Actions is enabled | stop_zombie_tasks, stop_endless_tasks, cancel_abandoned_jobs, start_schedule_tasks | Duplicate job scheduling and state transitions |

A contender skips a running job. Failure to acquire the lock logs an error. Once released, another node can start the same task for the same nominal time slot. Failover, eviction and clock skew can also cause retries. Treat work as repeatable, watch lock errors and Valkey evictions, and inspect the admin cron table during a rollout. Review [the pinned defaults](https://github.com/go-gitea/gitea/blob/v28.4.0/custom/conf/app.example.ini) on every version change. Keep extended maintenance such as repository-wide garbage collection disabled unless separately reviewed.

## ADR 4 — Build once and refresh gradually

**Accepted.** Packer selects the AL2023 base by owner and filter. Ansible installs the checksum-pinned binary, stamped customization, systemd unit, RDS CA and local runtime tasks. Trivy scans before snapshot creation. A shared, private AMI carries no environment domain or secret values. The launch template supplies only references and settings. Resolve credentials at runtime with the instance profile. A separate Lambda uses the RDS-managed master secret for schema setup. Rotate database credentials through a coordinated migration. An existing application role with an unexpected password or privileges causes initialization to fail closed.

The ASG uses concrete launch template versions and rolling refresh with 100% minimum healthy capacity, up to 200% surge and automatic rollback. Allow additional EC2 quota and subnet space during rollout. DNS, certificate renewal and schema compatibility are outside ASG rollback. Version changes affecting data formats require a recovery plan before promotion.
