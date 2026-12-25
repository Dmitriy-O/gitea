"""Wait for the actual ASG rollout, including late failures after Terraform returns."""
import json
import os
import re
import subprocess
import sys
import time


def aws(*args):
    raw = subprocess.check_output(["aws", *args, "--output", "json"])
    return json.loads(raw) if raw else {}


def verify_image(ami):
    if not re.fullmatch(r"ami-[0-9a-f]{17}", ami):
        raise SystemExit("Invalid image ID")
    image, = aws("ec2", "describe-images", "--owners", "self", "--image-ids", ami)["Images"]
    tags = {t["Key"]: t["Value"] for t in image["Tags"]}
    expected = {"Project": "gitea", "Purpose": "GoldenAMI", "Bootstrap": "ansible-v1", "ManagedBy": "Packer"}
    if (image["Public"] or image["State"] != "available" or image["Architecture"] != "x86_64"
            or not expected.items() <= tags.items() or not re.fullmatch("[a-f0-9]{40}", tags["GitSHA"])):
        raise SystemExit("Expected a private Gitea release built from a full commit SHA")
    return tags["GiteaVersion"]


def ready(group, ami, refresh):
    instances = group["Instances"]
    if refresh and refresh["Status"] in {"Pending", "InProgress", "Baking", "Cancelling", "RollbackInProgress"}:
        return False
    if not instances or len(instances) != group["DesiredCapacity"]:
        return False
    template = group["LaunchTemplate"]
    if not template.get("LaunchTemplateId") or not template.get("Version"):
        return False
    if not all(i["HealthStatus"] == "Healthy" and i["LifecycleState"] == "InService"
               and (i.get("LaunchTemplate") or {}).get("LaunchTemplateId") == template["LaunchTemplateId"]
               and (i.get("LaunchTemplate") or {}).get("Version") == template["Version"]
               for i in instances):
        return False
    nodes = aws("ec2", "describe-instances", "--instance-ids", *[i["InstanceId"] for i in instances],
                "--query", "Reservations[].Instances[]")
    return len(nodes) == len(instances) and all(row["ImageId"] == ami for row in nodes)


def check_health(body):
    checks = body.get("checks", {})
    if body.get("status") != "pass":
        raise SystemExit("Gitea health failed")
    for key in ("database:ping", "cache:ping"):
        if not checks.get(key) or not all(item.get("status") == "pass" for item in checks[key]):
            raise SystemExit(f"Missing or unhealthy dependency: {key}")


def deploy(stage):
    domain = os.environ[f"GITEA_{stage.upper()}_DOMAIN"]
    if not re.fullmatch(r"[a-z0-9.-]+\.[a-z]+", domain) or not os.environ["GITEA_ALERT_EMAIL"]:
        raise SystemExit("Configure the domain and notification address before deployment")
    ami = os.environ["GITEA_AMI_ID"]
    if stage not in ("dev", "prod") or os.getenv("GITEA_CI_PREVIEW", "false") != "false":
        raise SystemExit("Unexpected stage or preview mode")
    if os.getenv("GITHUB_REF") != "refs/heads/main" or os.getenv("GITHUB_REPOSITORY") != "Dmitriy-O/gitea":
        raise SystemExit("Deployment requires the trusted main branch")
    expected = f"arn:aws:sts::047472448571:assumed-role/gitea-apply-{stage}/"
    if not aws("sts", "get-caller-identity")["Arn"].startswith(expected):
        raise SystemExit("Unexpected deployment role")
    if stage == "prod" and os.getenv("GITEA_APPROVED_PROD") != "yes":
        raise SystemExit("Missing production gate")
    version = verify_image(ami)
    name = f"gitea-{stage}-asg"
    subprocess.run(["terragrunt", "run", "--all", "--", "apply", "-input=false", "-auto-approve"],
                   cwd=f"terragrunt/environments/{stage}", check=True)
    for _ in range(90):
        group, = aws("autoscaling", "describe-auto-scaling-groups", "--auto-scaling-group-names", name)["AutoScalingGroups"]
        history = aws("autoscaling", "describe-instance-refreshes", "--auto-scaling-group-name", name,
                      "--max-records", "1", "--no-paginate")["InstanceRefreshes"]
        refresh = history[0] if history else None
        if refresh and refresh["Status"] in {"Failed", "RollbackFailed", "RollbackSuccessful", "Cancelled"}:
            target = refresh.get("DesiredConfiguration", {}).get("LaunchTemplate", {})
            if target.get("Version") == group["LaunchTemplate"]["Version"]:
                raise SystemExit("Instance refresh failed. Check ASG refresh history.")
        if ready(group, ami, refresh):
            for path in ["healthz", "v1/version"]:
                result = subprocess.check_output(["curl", "-fsS", "--max-time", "10",
                                                  "--retry", "4", f"https://{domain}/api/{path}"])
                if path == "healthz":
                    check_health(json.loads(result))
                if path == "v1/version" and json.loads(result)["version"] != version:
                    raise SystemExit("Unexpected version behind the ALB")
            aws("ssm", "put-parameter", "--name", f"/gitea/{stage}/release/ami",
                "--type", "String", "--value", ami, "--overwrite")
            print(f"{stage} verified: {ami}, Gitea {version}")
            return
        time.sleep(20)
    raise SystemExit("Rollout incomplete or rolled back. Check ASG refresh history.")


if __name__ == "__main__":
    deploy(sys.argv[1])
