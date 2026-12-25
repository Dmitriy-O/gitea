"""Read-only, project-scoped AWS evidence. Never fetch secrets or Terraform state."""
import datetime
import json
import subprocess
import sys
from collections import Counter

REGION = "us-east-1"
ACCOUNT = "047472448571"
errors = []


def aws(service, operation, *args):
    cmd = ["aws", service, operation, *args, "--region", REGION, "--output", "json", "--no-cli-pager"]
    p = subprocess.run(cmd, capture_output=True, text=True, timeout=90)
    if p.returncode:
        reason = next((s for s in ["AccessDenied", "UnauthorizedOperation", "ExpiredToken",
                                   "InvalidClientTokenId", "NotFound", "Unable to locate credentials"]
                       if s in p.stderr), "CLI error")
        errors.append(f"{service} {operation}: {reason}")
        return None
    return json.loads(p.stdout)


def counts(rows, key):
    return ", ".join(f"{k}: {v}" for k, v in sorted(Counter(map(key, rows)).items())) or "none"


def show(name, value):
    print(f"- {name}: {value if value is not None else 'UNKNOWN'}")


def inventory():
    if (aws("sts", "get-caller-identity") or {}).get("Account") != ACCOUNT:
        sys.exit("Cannot confirm expected AWS account. Stopping.")
    print("# AWS inventory — " + datetime.datetime.now(datetime.timezone.utc).isoformat())
    print("\nRegion: us-east-1. Read-only snapshot, not an end-to-end test.")
    lbs = aws("elbv2", "describe-load-balancers")
    certs = aws("acm", "list-certificates", "--includes", "keyTypes=RSA_2048")
    groups = aws("autoscaling", "describe-auto-scaling-groups", "--auto-scaling-group-names",
                 "gitea-dev-asg", "gitea-prod-asg")
    db = aws("rds", "describe-db-instances")
    cache = aws("elasticache", "describe-replication-groups")
    for stage in ("dev", "prod"):
        prefix = "gitea-" + stage
        print("\n## " + stage + "\n")
        if certs is None:
            show("ACM", None)
        else:
            matches = []
            for item in certs["CertificateSummaryList"]:
                tags = aws("acm", "list-tags-for-certificate", "--certificate-arn", item["CertificateArn"])
                if tags is None:
                    matches.append("UNKNOWN tags")
                elif any(t.get("Key") == "Name" and t.get("Value") == prefix + "-certificate"
                         for t in tags["Tags"]):
                    matches.append(item.get("Status", "UNKNOWN"))
            show("ACM (module Name tag, RSA 2048)", ", ".join(matches) or "no match")
        lb = next((v for v in (lbs or {}).get("LoadBalancers", [])
                   if v["LoadBalancerName"] == prefix + "-alb"), None)
        show("ALB", lb["State"]["Code"] if lb else ("not found" if lbs is not None else None))
        if lb:
            arg = ["--load-balancer-arn", lb["LoadBalancerArn"]]
            listeners = aws("elbv2", "describe-listeners", *arg)
            if not listeners or not listeners.get("Listeners"):
                show("Listeners", "none" if listeners else None)
            for x in (listeners or {}).get("Listeners", []):
                actions = [a["Type"] + " " + a.get("RedirectConfig", {}).get("StatusCode", "")
                           for a in x["DefaultActions"]]
                show(f'{x["Protocol"]}:{x["Port"]}', ", ".join(actions).strip())
                for c in x.get("Certificates", []):
                    if ":acm:" in c["CertificateArn"]:
                        details = aws("acm", "describe-certificate", "--certificate-arn", c["CertificateArn"])
                        show("Attached ACM", (details or {}).get("Certificate", {}).get("Status"))
            targets = aws("elbv2", "describe-target-groups", *arg)
            if not targets or not targets.get("TargetGroups"):
                show("Target groups", "none" if targets else None)
            for tg in (targets or {}).get("TargetGroups", []):
                health = aws("elbv2", "describe-target-health", "--target-group-arn", tg["TargetGroupArn"])
                show("Targets", counts(health["TargetHealthDescriptions"],
                                       lambda t: t["TargetHealth"]["State"]) if health else None)
        group = next((g for g in (groups or {}).get("AutoScalingGroups", [])
                      if g["AutoScalingGroupName"] == prefix + "-asg"), None)
        show("ASG", f'desired={group["DesiredCapacity"]}, ' + counts(group["Instances"],
             lambda i: i["LifecycleState"] + "/" + i["HealthStatus"]) if group else
             ("not found" if groups is not None else None))
        for name, response, collection, key, suffix, status in [
            ("RDS", db, "DBInstances", "DBInstanceIdentifier", "-postgres", "DBInstanceStatus"),
            ("Valkey", cache, "ReplicationGroups", "ReplicationGroupId", "-valkey", "Status"),
        ]:
            show(name, next((i[status] for i in response[collection] if i[key] == prefix + suffix),
                            "not found") if response else None)
        alarms = aws("cloudwatch", "describe-alarms", "--alarm-name-prefix", prefix + "-")
        show("Metric alarms by prefix", counts(alarms["MetricAlarms"], lambda a: a["StateValue"])
             if alarms else None)
        logs = aws("logs", "describe-log-groups", "--log-group-name-prefix", f"/gitea/{stage}/")
        show("Log groups by prefix", len(logs["logGroups"]) if logs else None)
    if errors:
        print("\n## Incomplete reads\n")
        for error in sorted(set(errors)):
            print("- " + error)
        return 2
    return 0


if __name__ == "__main__":
    try:
        sys.exit(inventory())
    except (OSError, subprocess.TimeoutExpired, ValueError, KeyError):
        sys.exit("Inventory incomplete: check AWS CLI, connectivity and response format.")
