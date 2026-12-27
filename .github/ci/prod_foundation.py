"""One initial PROD unit per dispatch. No automatic retry or rollback."""
import hashlib
import json
import os
from pathlib import Path
import re
import subprocess as sp
import tempfile

import prod_network_guard as net

ACCOUNT = "047472448571"
REGION = "us-east-1"
ROOT = Path(__file__).resolve().parents[2] / "terragrunt/environments/prod"
GROUPS = ("alb", "app", "database", "redis", "efs")
RULES = {"ingress_rule.alb_public[\"http\"]": 80,
         "ingress_rule.alb_public[\"https\"]": 443, "egress_rule.app_https": 443}
for direction in ("ingress", "egress"):
    for link, port in {"alb_to_app": 3000, "app_to_database": 5432,
                       "app_to_redis": 6379, "app_to_efs": 2049}.items():
        RULES[f'{direction}_rule.internal["{link}"]'] = port
RULES = {"aws_vpc_security_group_" + k: v for k, v in RULES.items()}
SECURITY = set(RULES) | {f'aws_security_group.this["{g}"]' for g in GROUPS}


def require(condition, message):
    if not condition:
        raise SystemExit(message)


def aws(*args):
    return json.loads(sp.check_output(["aws", "--region", REGION, "--output", "json", *args]))


def tg(unit, *args, capture=False, apply=False):
    env = dict(os.environ, GITEA_APPROVED_PROD="yes" if apply else "no")
    return sp.run(["terragrunt", "run", "--", *args], cwd=ROOT / unit,
                  env=env, check=True, stdout=sp.PIPE if capture else None).stdout


def live_vpc():
    vpc = tg("network", "output", "-raw", "vpc_id", capture=True).decode().strip()
    require(re.fullmatch("vpc-[0-9a-f]{17}", vpc) and vpc != "vpc-0123456789abcdef0", "Mock/missing VPC")
    rows = aws("ec2", "describe-vpcs", "--vpc-ids", vpc)["Vpcs"]
    require(len(rows) == 1 and rows[0]["CidrBlock"] == "10.200.0.0/16" and
            rows[0]["OwnerId"] == ACCOUNT and rows[0]["State"] == "available", "Wrong VPC")
    tags = {t["Key"]: t["Value"] for t in rows[0]["Tags"]}
    require(tags.get("Project") == "gitea" and tags.get("Environment") == "prod", "Wrong VPC tags")
    return vpc


def check_dependencies(unit):
    # Never delete state. Allow a confirmed empty security state after removal.
    prefix = "environments/prod/"
    result = aws("s3api", "list-objects-v2", "--bucket", f"gitea-{ACCOUNT}-tfstate-{REGION}",
                 "--prefix", prefix)
    allowed = {prefix + "network/terraform.tfstate"}
    if unit == "security-groups":
        allowed.add(prefix + "security-groups/terraform.tfstate")
    for item in result.get("Contents", []):
        key = item["Key"]
        if unit == "network" and key == prefix + "security-groups/terraform.tfstate":
            with tempfile.TemporaryDirectory() as folder:
                path = Path(folder) / "sgstate.json"
                aws("s3api", "get-object", "--bucket", f"gitea-{ACCOUNT}-tfstate-{REGION}",
                    "--key", key, str(path))
                state = json.loads(path.read_bytes())
                require(state.get("version") == 4 and state.get("resources") == [], "Security state not empty")
            continue
        require(key in allowed or key.endswith("/"), "Dependent state or lock exists: " + key)


def guard(plan, unit, destroy, vpc, sha):
    require(not plan.get("errored") and plan.get("complete") is not False and
            not plan.get("deferred_changes") and not plan.get("resource_drift"), "Drift or incomplete plan")
    rows = [r for r in plan["resource_changes"] if r["mode"] == "managed"]
    addresses = {r["address"] for r in rows}
    expected = set(net.EXPECTED) if unit == "network" else SECURITY
    require(len(rows) == len(addresses) and addresses == expected, "Unexpected or partial inventory; inspect manually")
    action = "delete" if destroy else "create"
    if unit == "network" and not destroy:
        net.check(plan)
    for r in rows:
        key, change = r["address"], r["change"]
        require(change["actions"] == [action] and not change.get("importing"), "Unexpected action: " + key)
        obj = change["before" if destroy else "after"]
        if r["type"] not in ("aws_route", "aws_route_table_association", "aws_iam_role_policy"):
            tags = obj.get("tags_all") or {}
            require(tags.get("Environment") == "prod" and tags.get("Project") == "gitea"
                    and tags.get("ManagedBy") == "Terraform", "Wrong tags: " + key)
        if destroy:
            require(obj.get("id"), "Missing resource ID: " + key)
        if r["type"] == "aws_vpc":
            require(obj["cidr_block"] == "10.200.0.0/16" and (not destroy or obj["id"] == vpc), "VPC mismatch")
        if r["type"] == "aws_security_group":
            require(obj["vpc_id"] == vpc and obj["name_prefix"] == "gitea-prod-" + r["index"] + "-", "Wrong SG")
        if key in RULES:
            require(obj["from_port"] == obj["to_port"] == RULES[key] and obj["ip_protocol"] == "tcp",
                    "Unexpected protocol/port")
            external = ".internal[" not in key
            require(not obj.get("cidr_ipv6") and not obj.get("prefix_list_id") and
                    obj.get("cidr_ipv4") == ("0.0.0.0/0" if external else None), "Unexpected CIDR")
            if not external:
                require(obj.get("referenced_security_group_id") or
                        change.get("after_unknown", {}).get("referenced_security_group_id"), "Missing internal SG")
    # Bind approval to the commit and normalized resource changes, not plan timestamps.
    payload = [sha, unit, action, vpc, sorted(rows, key=lambda x: x["address"])]
    digest = hashlib.sha256(json.dumps(payload, sort_keys=True).encode()).hexdigest()
    return f"{action}-{unit}-{digest}"


def main():
    e = os.environ
    unit, mode, sha = e["UNIT"], e["MODE"], e["GITHUB_SHA"]
    require(e["GITHUB_REPOSITORY"] == "Dmitriy-O/gitea" and e["GITHUB_REF"] == "refs/heads/main"
            and e["GITHUB_EVENT_NAME"] == "workflow_dispatch" and re.fullmatch("[a-f0-9]{40}", sha),
            "Only manual main dispatch")
    require(unit in ("network", "security-groups") and mode in ("plan", "create", "plan-removal", "remove"),
            "Invalid selection")
    require(aws("sts", "get-caller-identity")["Arn"].startswith(
        f"arn:aws:sts::{ACCOUNT}:assumed-role/gitea-apply-prod/"), "Wrong AWS session")
    destroy = mode in ("plan-removal", "remove")
    write = mode in ("create", "remove")
    if write:
        require(e.get("WRITE_GATE") == mode + "-" + unit and e.get("CONFIRMATION"), "Write gate closed")
    if destroy:
        check_dependencies(unit)
    vpc = live_vpc() if destroy or unit == "security-groups" else None
    with tempfile.TemporaryDirectory(dir=e["RUNNER_TEMP"]) as folder:
        path = folder + "/review.tfplan"
        tg(unit, "plan", "-input=false", "-lock-timeout=60s", "-out=" + path,
           *(["-destroy"] if destroy else []))
        plan = json.loads(tg(unit, "show", "-json", path, capture=True))
        token = guard(plan, unit, destroy, vpc, sha)
        if not write:
            print("Preview only. Review every resource. Confirmation:", token)
            return
        require(e["CONFIRMATION"] == token, "Preview differs; review a new plan")
        if destroy:
            check_dependencies(unit)
        tg(unit, "apply", "-input=false", "-lock-timeout=60s", path, apply=True)
        if destroy:
            require(not tg(unit, "state", "list", capture=True).strip(), "Inspect remaining state")
            print("No remaining state entries. Verify inventory and billing independently.")
        else:
            current = live_vpc()
            require(not vpc or vpc == current, "VPC changed")
            if unit == "network":
                nats = aws("ec2", "describe-nat-gateways", "--filter", "Name=vpc-id,Values=" + current,
                           "Name=state,Values=available")["NatGateways"]
                require(len(nats) == 2, "Check NAT gateway inventory")
                print("Verified PROD VPC and two available NATs:", current)
            tg(unit, "plan", "-input=false", "-detailed-exitcode", "-lock-timeout=60s")
            print("Post-apply plan clean:", unit)


if __name__ == "__main__":
    main()
