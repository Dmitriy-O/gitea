"""Private DEV lifecycle. No command deploys production or opens a public listener."""
import datetime as dt
import json
import os
from pathlib import Path
import re
import subprocess as sp
import sys
import tempfile
import time


ROOT = Path(__file__).resolve().parents[1]
DEV = ROOT / "terragrunt/environments/dev"
ACCOUNT = "047472448571"
REGION = "us-east-1"
DB = "gitea-dev-postgres"
CACHE = "gitea-dev-valkey"
AMI = "ami-0e15ae5c924a9ad0d"
SHA = "9f49c403b94854f720761fd23f125bf99f4d2688"
sys.path.insert(0, str(ROOT / ".github/ci"))
from deploy import check_health, verify_image


def require(ok, message):
    if not ok:
        raise SystemExit(message)


def confirm(label):
    require(sys.stdin.isatty() and input(f"Enter {label} to proceed: ") == label, "Cancelled")


def run(*args, cwd=ROOT, capture=False):
    return sp.run(args, cwd=cwd, check=True, text=True, stdout=sp.PIPE if capture else None).stdout


def aws(*args):
    raw = run("aws", *args, "--output", "json", "--region", REGION, capture=True)
    return json.loads(raw or "{}")


def tg(unit, *args, capture=False):
    return run("terragrunt", "run", "--", *args, cwd=DEV / unit, capture=capture)


def get(unit, key):
    return tg(unit, "output", "-raw", key, capture=True).strip()


def account():
    who = aws("sts", "get-caller-identity")
    require(who["Account"] == ACCOUNT, "Unexpected account")
    print("Caller:", who["Arn"], REGION, flush=True)
    return who["Arn"]


def validate_plan(unit, plan, down=False):
    actions = []
    for r in plan.get("resource_changes", []):
        if r["mode"] != "managed":
            continue
        a = r["change"]["actions"]
        if a == ["no-op"]:
            continue
        address = r["address"]
        if unit == "instance-profile" and os.environ.get("GITEA_LOGS_ONLY") == "yes":
            require(address.startswith("aws_cloudwatch_log_group.application[") and a == ["create"],
                    "Unexpected change in log-only mode")
        if down:
            allowed = (unit == "cache" and address == "aws_elasticache_replication_group.this") or (
                unit == "network" and address.split("[")[0] in {
                    "aws_eip.nat", "aws_nat_gateway.this", "aws_route.application_internet"})
            require(allowed and a == ["delete"], "Unexpected shutdown change: " + address)
        elif "delete" in a:
            require(unit == "dev-probe" and address == "aws_instance.lab" and "create" in a,
                    "Refusing deletion: " + address)
        actions.append(address)
    return actions


def apply(unit, *options, down=False):
    with tempfile.TemporaryDirectory() as d:
        path = str(Path(d).resolve() / "review.tfplan")
        tg(unit, "plan", "-input=false", "-lock-timeout=60s", "-out=" + path, *options)
        plan = json.loads(tg(unit, "show", "-json", path, capture=True))
        changes = validate_plan(unit, plan, down)
        if changes or any(x.get("actions") != ["no-op"] for x in plan.get("output_changes", {}).values()):
            print("Review:", unit, changes)
            confirm(("remove-" if down else "apply-") + unit)
            tg(unit, "apply", "-input=false", path)


def verify():
    run("git", "diff", "--check")
    run("git", "diff", "--cached", "--check")
    run("actionlint")
    run("terraform", "fmt", "-check", "-recursive", "terragrunt/_catalog/modules")
    run("terragrunt", "hcl", "fmt", "--check")
    run("packer", "fmt", "-recursive", "-check", "packer")
    for play in ["image", "runtime/site", "smoke"]:
        run("ansible-playbook", "-i", "localhost,", "--syntax-check", f"ansible/{play}.yml")
    run(sys.executable, "-m", "unittest", "discover", "-s", "tests", "-v")
    run("packer", "init", ".", cwd=ROOT/"packer")
    run("packer", "validate", "-var-file=variables/default.pkrvars.hcl",
        "-var=git_sha=" + run("git", "rev-parse", "HEAD", capture=True).strip(),
        "-var=builder_subnet_id=subnet-00000000000000000",
        "-var=builder_security_group_id=sg-00000000000000000",
        "-var=builder_instance_profile=validation-only", ".", cwd=ROOT/"packer")
    run("terraform", "fmt", "-check", "terragrunt/bootstrap/dev-access")
    run("tflint", "--init")
    for m in sorted((ROOT / "terragrunt/_catalog/modules").iterdir()):
        if not (m.is_dir() and list(m.glob("*.tf"))):
            continue
        run("terraform", "init", "-backend=false", "-input=false", cwd=m)
        run("terraform", "validate", cwd=m)
        run("tflint", "--config=" + str(ROOT / ".tflint.hcl"), cwd=m)
        if (m / "tests").is_dir():
            run("terraform", "test", cwd=m)
    run("trivy", "config", "--severity", "HIGH,CRITICAL", "--exit-code", "1",
        "terragrunt/_catalog/modules")


def image(ami):
    version = verify_image(ami)
    if ami == AMI:
        row, = aws("ec2", "describe-images", "--owners", "self", "--image-ids", ami)["Images"]
        require({t["Key"]: t["Value"] for t in row["Tags"]}.get("GitSHA") == SHA and
                version == "28.4.0", "Unexpected build provenance")
    print("Image metadata verified:", ami, version)
    return version


def db_state():
    return aws("rds", "describe-db-instances", "--db-instance-identifier", DB)["DBInstances"][0]["DBInstanceStatus"]


def probes():
    return aws("ec2", "describe-instances", "--filters", "Name=tag:Name,Values=gitea-dev-probe",
               "Name=instance-state-name,Values=running,pending,stopped,stopping",
               "--query", "Reservations[].Instances[]")


def probe():
    rows = probes()
    require(len(rows) == 1, "Expected exactly one DEV probe")
    node = rows[0]
    require(not node.get("PublicIpAddress") and node["MetadataOptions"]["HttpTokens"] == "required"
            and node["IamInstanceProfile"]["Arn"].endswith("/gitea-dev-ec2")
            and node["InstanceId"] == get("dev-probe", "instance_id"), "Unexpected probe, profile or IMDS")
    return node


def isolated():
    require(not aws("autoscaling", "describe-auto-scaling-groups", "--auto-scaling-group-names",
                    "gitea-dev-asg")["AutoScalingGroups"], "DEV ASG present; private lab commands blocked")


def boundary():
    master = get("database", "master_secret_arn")
    app = get("app-config", "database_secret_arn")
    prefix = "arn:aws:secretsmanager:us-east-1:047472448571:secret:"
    require(master.startswith(prefix + "rds!db-") and app.startswith(prefix + "gitea/dev/app/database-")
            and not any(c in app + master for c in "*?"), "Unexpected secret ARN")
    document = {"Version": "2012-10-17", "Statement": [
        {"Effect": "Allow", "Action": "secretsmanager:GetSecretValue", "Resource": [master, app]},
        {"Effect": "Allow", "Action": ["logs:CreateLogStream", "logs:PutLogEvents"],
         "Resource": "arn:aws:logs:us-east-1:047472448571:log-group:/aws/lambda/gitea-dev-database-init:*"},
        {"Effect": "Allow", "Action": ["ec2:CreateNetworkInterface", "ec2:DescribeNetworkInterfaces",
         "ec2:DescribeSubnets", "ec2:DeleteNetworkInterface", "ec2:AssignPrivateIpAddresses",
         "ec2:UnassignPrivateIpAddresses"], "Resource": "*",
         "Condition": {"StringEquals": {"aws:RequestedRegion": REGION}}}
    ]}
    return json.dumps(document)


def admin(commit):
    caller = account()
    require(not caller.endswith("/terraform_lab_user"), "Use a separate authorized administrator")
    os.environ.update(GITEA_REVIEW_DEV_ACCESS="yes", GITEA_DB_BOUNDARY_JSON=boundary())
    unit = ROOT / "terragrunt/bootstrap/dev-access"
    with tempfile.TemporaryDirectory() as d:
        path = str(Path(d).resolve()/"access.tfplan")
        run("terragrunt", "run", "--", "plan", "-input=false", "-out="+path, cwd=unit)
        if commit:
            data = json.loads(run("terragrunt", "run", "--", "show", "-json", path, cwd=unit, capture=True))
            for r in data["resource_changes"]:
                require(r["address"] in {"aws_iam_group_policy.operations", "aws_iam_policy.db_boundary"}
                        and "delete" not in r["change"]["actions"], "Unexpected IAM plan")
            confirm("approve-dev-access")
            run("terragrunt", "run", "--", "apply", path, cwd=unit)


def access():
    principal = aws("sts", "get-caller-identity")["Arn"]
    require(":user/" in principal, "Run simulation with an authorized IAM user")
    checks = [
        ("logs:CreateLogGroup logs:PutRetentionPolicy logs:TagResource",
         "arn:aws:logs:us-east-1:047472448571:log-group:" + n)
        for n in ["/gitea/dev/application", "/gitea/dev/bootstrap", "/gitea/dev/system",
                  "/aws/lambda/gitea-dev-database-init"]]
    checks += [("iam:CreateRole iam:PutRolePolicy iam:PassRole",
                "arn:aws:iam::047472448571:role/gitea-dev-database-init"),
               ("lambda:CreateFunction lambda:InvokeFunction",
                "arn:aws:lambda:us-east-1:047472448571:function:gitea-dev-database-init")]
    denied = []
    for actions, arn in checks:
        out = aws("iam", "simulate-principal-policy", "--policy-source-arn", principal,
                  "--action-names", *actions.split(), "--resource-arns", arn, "--context-entries",
                  "ContextKeyName=iam:PermissionsBoundary,ContextKeyValues=arn:aws:iam::047472448571:policy/gitea-dev-db-init-boundary,ContextKeyType=string",
                  "ContextKeyName=aws:RequestedRegion,ContextKeyValues=us-east-1,ContextKeyType=string",
                  "ContextKeyName=iam:PassedToService,ContextKeyValues=lambda.amazonaws.com,ContextKeyType=string")
        for r in out["EvaluationResults"]:
            if r["EvalDecision"] != "allowed":
                denied.append((r["EvalActionName"], arn, r["EvalDecision"]))
    for d in denied:
        print(*d)
    require(not denied, "Review permissions with an administrator before spending money")
    print("Selected simulated checks passed; not a guarantee of effective access.")


def start(ami):
    isolated()
    image(ami)
    aws("iam", "get-policy", "--policy-arn", "arn:aws:iam::047472448571:policy/gitea-dev-db-init-boundary")
    require(db_state() in ("available", "stopped", "starting"), "Review RDS status")
    names = {r["logGroupName"] for r in aws("logs", "describe-log-groups",
             "--log-group-name-prefix", "/gitea/dev/")["logGroups"] if r.get("retentionInDays") == 7}
    require({"/gitea/dev/"+k for k in ("application", "bootstrap", "system")} <= names,
            "Run make prepare-logs before launching paid components")
    print("Check DB initializer permissions first. Paid resources can remain on failure.")
    if "GITEA_ACCESS_REVIEWED" not in os.environ:
        access()
    else:
        require(os.environ["GITEA_ACCESS_REVIEWED"] == "admin-confirmed", "Ask administrator for IAM review")
    confirm("start-private-dev")
    apply("network")
    require(get("network", "nat_mode") == "single", "Expected one NAT gateway")
    if db_state() == "stopped":
        aws("rds", "start-db-instance", "--db-instance-identifier", DB)
    apply("cache")
    run("aws", "rds", "wait", "db-instance-available", "--db-instance-identifier", DB)
    apply("app-config")
    apply("instance-profile")
    apply("dev-probe")
    node = probe()
    require(node["ImageId"] == ami, "Unexpected image")
    if node["State"]["Name"] == "stopped":
        confirm("start-probe")
        aws("ec2", "start-instances", "--instance-ids", node["InstanceId"])
    run("aws", "ec2", "wait", "instance-status-ok", "--instance-ids", node["InstanceId"])
    print("Next: make configure-dev")


def shutdown():
    isolated()
    require(len(probes()) <= 1, "Ambiguous probe inventory")
    confirm("pause-private-dev")
    if probes():
        n = probe()
        if n["State"]["Name"] == "running":
            aws("ec2", "stop-instances", "--instance-ids", n["InstanceId"])
        run("aws", "ec2", "wait", "instance-stopped", "--instance-ids", n["InstanceId"])
    if db_state() == "available":
        aws("rds", "stop-db-instance", "--db-instance-identifier", DB)
    require(db_state() in ("stopping", "stopped"), "Check DB before continuing")
    groups = aws("elasticache", "describe-replication-groups")["ReplicationGroups"]
    if any(g["ReplicationGroupId"] == CACHE for g in groups):
        print("Valkey data, queues and sessions will be lost. Drain jobs first.")
        apply("cache", "-destroy", "-target=aws_elasticache_replication_group.this", down=True)
    os.environ["GITEA_DEV_NAT_MODE"] = "disabled"
    apply("network", down=True)
    print("Check status again. RDS can auto-restart. Persistent storage and logs remain billable.")


def session(tunnel):
    if tunnel:
        socket_dir = ROOT / ".local"
        socket_dir.mkdir(parents=True, exist_ok=True)
        os.environ["TMPDIR"] = str(socket_dir)

    n = probe()
    require(n["State"]["Name"] == "running", "Probe not running")
    image(n["ImageId"])
    args = ["aws", "ssm", "start-session", "--target", n["InstanceId"]]
    if tunnel:
        args += ["--document-name", "AWS-StartPortForwardingSession", "--parameters",
                 "portNumber=3000,localPortNumber=13000"]
    else:
        confirm("configure-dev")
        args += ["--document-name", "AWS-StartInteractiveCommand", "--parameters", json.dumps({
            "command": ["sudo cloud-init status --wait && sudo /usr/local/sbin/gitea-configure && "
                        "sudo systemctl is-active gitea amazon-cloudwatch-agent && "
                        "sudo mountpoint -q /var/lib/gitea/repositories && "
                        "sudo -u git test -w /var/lib/gitea/repositories && echo PRIVATE_NODE_OK"]})]
    run(*args)


def smoke():
    n = probe()
    version = image(n["ImageId"])
    run("ansible-playbook", "-i", "localhost,", "ansible/smoke.yml", "-e",
        json.dumps(dict(instance_id=n["InstanceId"], expected_version=version)))
    check_health(json.loads(run("curl", "--noproxy", "*", "-fsS", "--max-time", "10",
                                "http://127.0.0.1:13000/api/healthz", capture=True)))
    code = run("curl", "--noproxy", "*", "-sS", "-o", "/dev/null", "-w", "%{http_code}",
               "--max-time", "10", "http://127.0.0.1:13000/metrics", capture=True)
    require(code in ("401", "403"), "Unexpected private metrics status: " + code)
    print("PASS: probe, web, version, database, cache and unauthenticated metrics denial")


def logs():
    node = probe()

    require(
        node["State"]["Name"] == "running",
        "Probe not running"
    )

    instance = node["InstanceId"]
    missing = []

    for suffix in ["application", "bootstrap", "system"]:
        name = "/gitea/dev/" + suffix

        groups = aws(
            "logs",
            "describe-log-groups",
            "--log-group-name-prefix",
            name
        )["logGroups"]

        exists = any(
            group["logGroupName"] == name
            and group.get("retentionInDays") == 7
            for group in groups
        )

        streams = aws(
            "logs",
            "describe-log-streams",
            "--log-group-name",
            name,
            "--log-stream-name-prefix",
            instance
        )["logStreams"] if exists else []

        ok = any(
            (
                stream["logStreamName"] == instance
                or stream["logStreamName"].startswith(instance + "/")
            )
            and stream.get("lastIngestionTime", 0) > 0
            for stream in streams
        )

        print(
            name,
            instance,
            "PASS" if ok else "FAIL"
        )

        if not ok:
            missing.append(name)

    require(
        not missing,
        "Missing ingestion or invalid retention: " + str(missing)
    )

    now = dt.datetime.now(dt.timezone.utc)

    for metric in ["mem_used_percent", "disk_used_percent"]:
        values = aws(
            "cloudwatch",
            "get-metric-statistics",
            "--namespace", "Gitea/dev",
            "--metric-name", metric,
            "--start-time",
            (now - dt.timedelta(minutes=30)).isoformat(),
            "--end-time", now.isoformat(),
            "--period", "300",
            "--statistics", "Average"
        )

        require(
            values["Datapoints"],
            "No recent aggregated " + metric
        )

        print(metric, len(values["Datapoints"]), "datapoints")

    print("PASS: log ingestion, retention and host metrics")


def build():
    require(not run("git", "status", "--porcelain", "--", "ansible", "packer", "gitea/custom",
                    capture=True).strip(), "Commit or inspect image inputs first")
    sha = run("git", "rev-parse", "HEAD", capture=True).strip()
    inputs = json.loads(tg("image-builder", "output", "-json", "packer_inputs", capture=True))
    require(inputs["builder_instance_profile"] == "gitea-dev-packer-builder", "Unexpected builder")
    with tempfile.TemporaryDirectory() as d:
        path = Path(d).resolve()/"builder.pkrvars.json"
        path.write_text(json.dumps(inputs))
        args = ["-var-file=variables/default.pkrvars.hcl", "-var-file="+str(path), "-var=git_sha="+sha, "."]
        p = ROOT/"packer"
        run("packer", "init", ".", cwd=p)
        run("packer", "validate", *args, cwd=p)
        confirm("build-paid-ami")
        run("packer", "build", "-on-error=cleanup", *args, cwd=p)
        last = json.loads((p/"manifest.json").read_text())["builds"][-1]
        require(last["custom_data"]["git_sha"] == sha, "Manifest mismatch")
        ami = last["artifact_id"].split(":")[-1]
        image(ami)
        print("For the next deployment: export GITEA_AMI_ID=" + ami)


def domain(stage):
    require(stage in ("dev", "prod"), "Invalid stage")
    host = os.getenv("GITEA_"+stage.upper()+"_DOMAIN", "")
    require(re.fullmatch(r"[a-z0-9][a-z0-9.-]*\.[a-z]+", host) and ".." not in host, "Missing or invalid domain")
    return host


def dns(stage):
    host = domain(stage)
    mapping = json.loads(run("terragrunt", "run", "--", "output", "-json", "certificate_arns",
                             cwd=ROOT/"terragrunt/bootstrap/acm", capture=True))
    arn = mapping[stage]
    require(arn.startswith(f"arn:aws:acm:{REGION}:{ACCOUNT}:certificate/"), "Certificate outside target")
    cert = aws("acm", "describe-certificate", "--certificate-arn", arn)["Certificate"]
    require(cert["Status"] == "ISSUED" and cert["DomainName"] == host, "ACM not issued for "+host)
    print("ACM issued:", host)


def public(stage):
    host = domain(stage)
    url = "https://" + host
    def req(address, *extra):
        return run("curl", "--max-time", "15", "-sS", *extra, address, capture=True)
    red = req("http://"+host+"/", "-o", "/dev/null", "-w", "%{http_code} %{redirect_url}")
    require(red in ("301 "+url+"/", "301 "+url+":443/"), "Unexpected HTTP redirect")
    check_health(json.loads(req(url+"/api/healthz", "-f")))
    require(req(url+"/metrics", "-o", "/dev/null", "-w", "%{http_code}") == "404", "Metrics not blocked")
    actual = json.loads(req(url+"/api/v1/version", "-f"))["version"]
    ami = aws("ssm", "get-parameter", "--name", f"/gitea/{stage}/release/ami")["Parameter"]["Value"]
    require(actual == image(ami), "Version mismatch")
    group, = aws("autoscaling", "describe-auto-scaling-groups", "--auto-scaling-group-names",
                 f"gitea-{stage}-asg")["AutoScalingGroups"]
    expected = {i["InstanceId"] for i in group["Instances"] if i["LifecycleState"] == "InService"
                and i["HealthStatus"] == "Healthy"}
    require(len(expected) == group["DesiredCapacity"] and len(expected) >= (2 if stage == "prod" else 1),
            "Fleet capacity mismatch")
    require(group["TargetGroupARNs"], "Missing target group")
    for arn in group["TargetGroupARNs"]:
        health = aws("elbv2", "describe-target-health", "--target-group-arn", arn)["TargetHealthDescriptions"]
        require(expected == {i["Target"]["Id"] for i in health if i["TargetHealth"]["State"] == "healthy"},
                "ALB targets differ from healthy fleet")
    print("PASS HTTPS, redirect, health, version, metrics and targets:", stage, actual)


def monitoring(stage):
    require(stage in ("dev", "prod"), "Unexpected stage")
    values = json.loads(run("terragrunt", "run", "--", "output", "-json",
                            cwd=DEV.parent / stage / "monitoring", capture=True))
    topic = values["sns_topic_arn"]["value"]
    dashboard = values["dashboard_name"]["value"]
    aws("cloudwatch", "get-dashboard", "--dashboard-name", dashboard)
    expected = set(values["alarm_names"]["value"].values())
    require(expected, "No alarms in state")
    found = {}
    for start in range(0, len(expected), 75):
        batch = sorted(expected)[start:start+75]
        for row in aws("cloudwatch", "describe-alarms", "--alarm-names", *batch)["MetricAlarms"]:
            found[row["AlarmName"]] = row
    require(set(found) == expected, "Missing alarms")
    for name, row in found.items():
        print(name, row["StateValue"])
        require(row["ActionsEnabled"] and topic in row["AlarmActions"], "Check actions for "+name)
    subscriptions = aws("sns", "list-subscriptions-by-topic", "--topic-arn", topic)["Subscriptions"]
    require(any(x["Protocol"] == "email" and x["SubscriptionArn"].startswith("arn:")
                for x in subscriptions), "Confirm SNS email")
    print("Dashboard and alarm wiring verified. Check actual delivery independently.")


def git_check():
    import tempfile
    name = os.environ.get("TEST_REPO", "dmytro/infrastructure-test")
    require(re.fullmatch(r"[a-zA-Z0-9_-]+/[a-zA-Z0-9_-]+", name), "Expected owner/repo")
    expected = os.environ.get("TEST_COMMIT", "7ae813e")
    require(re.fullmatch(r"[a-f0-9]{7,40}", expected), "Expected commit ID")
    with tempfile.TemporaryDirectory() as d:
        run("git", "-c", "http.followRedirects=false", "-c", "credential.helper=",
            "clone", "--no-checkout", "http://localhost:13000/"+name+".git", d)
        run("git", "merge-base", "--is-ancestor", expected, "origin/main", cwd=d)
        print("Verified commit in remote main:", expected)


def main(cmd):
    os.environ.update(AWS_REGION=REGION, AWS_DEFAULT_REGION=REGION, AWS_PAGER="", GIT_PAGER="cat",
                      GITEA_CI_PREVIEW="false", GITEA_DEV_NAT_MODE="single")
    os.environ.pop("GITEA_DEV_PROBE", None)
    for key in list(os.environ):
        if key.startswith("TF_CLI_ARGS") or key in ("TF_WORKSPACE", "TG_TF_PATH"):
            raise SystemExit("Unset Terraform CLI overrides first: " + key)
    if cmd == "verify":
        return verify()
    account()
    stage = os.getenv("STAGE", "dev")
    if cmd == "status":
        print("Probes:", [(x["InstanceId"], x["State"]["Name"]) for x in probes()])
        vpc = get("network", "vpc_id")
        print("DEV NAT (live):", aws("ec2", "describe-nat-gateways", "--filter",
              "Name=vpc-id,Values="+vpc, "Name=state,Values=pending,available,deleting",
              "--query", "NatGateways[].[NatGatewayId,State]"))
        return run(sys.executable, "scripts/aws-inventory.py")
    if cmd == "monitoring":
        return monitoring(stage)
    if cmd == "git-check":
        return git_check()
    if cmd == "dns-check":
        return dns(stage)
    if cmd == "test-public":
        return public(stage)
    require(stage == "dev", "Only DEV lab operations are allowed")
    if cmd in ("access-plan", "access-apply"):
        return admin(cmd == "access-apply")
    if cmd == "check-access":
        return access()
    if cmd == "retention":
        return run(sys.executable, ".github/ci/retention.py")
    if cmd == "build-ami":
        return build()
    ami = os.environ.get("GITEA_AMI_ID") or AMI
    if cmd == "rollback-dev":
        ami = os.getenv("ROLLBACK_AMI", "")
        require(re.fullmatch(r"ami-[a-f0-9]{17}", ami), "Explicit ROLLBACK_AMI required")
    os.environ.update(GITEA_DEV_PROBE="yes", GITEA_AMI_ID=ami)
    if cmd == "prepare-logs":
        os.environ["GITEA_LOGS_ONLY"] = "yes"
        apply("instance-profile", "-target=aws_cloudwatch_log_group.application")
    elif cmd == "preflight":
        image(ami)
        isolated()
        print("Database:", db_state())
        for unit in ["network", "cache", "instance-profile"]:
            tg(unit, "plan", "-input=false")
    elif cmd in ("deploy-dev", "rollback-dev"):
        start(ami)
    elif cmd == "shutdown-dev":
        shutdown()
    elif cmd in ("configure-dev", "tunnel"):
        session(cmd == "tunnel")
    elif cmd == "test-dev":
        smoke()
    elif cmd == "logs-dev":
        logs()
    else:
        raise SystemExit("Unknown command")


if __name__ == "__main__":
    try:
        main(sys.argv[1])
    except sp.CalledProcessError as e:
        sys.exit(f"{e.cmd[0]} failed (exit {e.returncode}). Review the last step; no automatic cleanup.")
