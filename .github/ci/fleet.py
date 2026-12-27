"""Existing fleet only. Never bootstrap infrastructure or publish an unverified AMI."""
import json
import os
from pathlib import Path
import subprocess as sp
import sys
import tempfile
import time
from deploy import aws, check_health, ready, verify_image

def require(test, msg):
    if not test:
        raise SystemExit(msg)

def check_plan(plan, ami, lt, asg):
    found = set()
    changed = set()
    for r in plan["resource_changes"]:
        if r["mode"] != "managed":
            continue
        a, c = r["address"], r["change"]
        before, after = c["before"], c["after"]
        require(c["actions"] in (["no-op"], ["update"]), "No creates, replacements or deletes: "+a)
        if a == "aws_launch_template.this":
            require(before["id"] == lt and after["image_id"] == ami, "Unexpected template/image")
            found.add(a)
        if a == "aws_autoscaling_group.this":
            require(before["name"] == asg and after["launch_template"][0]["id"] == lt, "Unexpected ASG")
            found.add(a)
        if c["actions"] == ["update"]:
            changed.add(a)
            if a == "aws_launch_template.this":
                allowed = {"image_id","latest_version","default_version"}
                require(before["image_id"] != ami, "Not an AMI change")
            elif a == "aws_autoscaling_group.this":
                allowed = {"launch_template"}
            else:
                raise SystemExit("Unexpected change: "+a)
            for k in (before.keys() | after.keys() | c.get("after_unknown",{}).keys()) - allowed:
                require(before.get(k)==after.get(k), "Unexpected drift: "+a+"."+k)
                require(not unknown(c.get("after_unknown",{}).get(k)), "Unknown: "+a+"."+k)
    require(len(found)==2 and (not changed or changed==found), "Missing or partial fleet plan")
    return bool(changed)

def unknown(v):
    if isinstance(v, dict): return any(map(unknown,v.values()))
    if isinstance(v, list): return any(map(unknown,v))
    return v is True

def main(stage, mode):
    e=os.environ
    require(stage in ("dev","prod") and mode in ("plan","release"),"Invalid request")
    require(e["GITHUB_REPOSITORY"]=="Dmitriy-O/gitea" and e["GITHUB_REF"]=="refs/heads/main"
            and e["GITHUB_EVENT_NAME"]=="workflow_dispatch","Manual main only")
    if stage=="prod":
        require(e.get("GITEA_APPROVED_PROD")=="yes","Missing production gate")
    require(aws("sts","get-caller-identity")["Arn"].startswith(
        f"arn:aws:sts::047472448571:assumed-role/gitea-apply-{stage}/"),"Unexpected role")
    ami=e["GITEA_AMI_ID"]
    version=verify_image(ami)
    name=f"gitea-{stage}-asg"
    domain={"dev":"git-dev.ovstack.dev","prod":"git.ovstack.dev"}[stage]
    require(e[f"GITEA_{stage.upper()}_DOMAIN"]==domain and e.get("GITEA_CI_PREVIEW")=="false","Check domain/preview")
    def group():
        groups=aws("autoscaling","describe-auto-scaling-groups","--auto-scaling-group-names",name)["AutoScalingGroups"]
        require(len(groups)==1,"Provision the base environment first")
        return groups[0]
    g=group()
    lt=g["LaunchTemplate"]["LaunchTemplateId"]
    tg,=g["TargetGroupARNs"]
    require(f":targetgroup/gitea-{stage}-app/" in tg,"Unexpected ALB")
    def healthy(g):
        ids={n["InstanceId"] for n in g["Instances"] if n["LifecycleState"]=="InService" and n["HealthStatus"]=="Healthy"}
        nodes=aws("elbv2","describe-target-health","--target-group-arn",tg)["TargetHealthDescriptions"]
        return (len(ids)==g["DesiredCapacity"] and len(ids)>=(2 if stage=="prod" else 1)
                and ids=={n["Target"]["Id"] for n in nodes if n["TargetHealth"]["State"]=="healthy"}
                and g["TargetGroupARNs"]==[tg])
    require(healthy(g),"Baseline not healthy")
    cwd=Path("terragrunt/environments")/stage/"compute"
    def tg_run(*args):
        return sp.check_output(["terragrunt","run","--",*args],cwd=cwd)
    with tempfile.TemporaryDirectory(dir=e["RUNNER_TEMP"]) as d:
        path=str(Path(d).resolve()/"fleet.plan")
        tg_run("plan","-input=false","-out="+path)
        plan=json.loads(tg_run("show","-json",path))
        changed=check_plan(plan,ami,lt,name)
        print(stage,ami,"AMI rollout" if changed else "no changes",flush=True)
        if mode=="plan": return
        if changed: tg_run("apply","-input=false",path)
    for _ in range(90):
        g=group()
        history=aws("autoscaling","describe-instance-refreshes","--auto-scaling-group-name",name,
                    "--max-records","1","--no-paginate")["InstanceRefreshes"]
        refresh=history[0] if history else None
        if refresh and refresh["Status"] in ("Failed","Cancelled","RollbackFailed","RollbackSuccessful"):
            require(refresh.get("DesiredConfiguration",{}).get("LaunchTemplate",{}).get("Version")!=g["LaunchTemplate"]["Version"],"Refresh failed")
        if g["LaunchTemplate"]["LaunchTemplateId"]==lt and ready(g,ami,refresh) and healthy(g):
            def get(path):
                return json.loads(sp.check_output(["curl","--max-time","15","--retry","3","-fsS",f"https://{domain}/api/{path}"]))
            check_health(get("healthz"))
            require(get("v1/version")["version"]==version,"Version mismatch")
            aws("ssm","put-parameter","--name",f"/gitea/{stage}/release/ami","--type","String","--value",ami,"--overwrite")
            print("Verified and published",stage,ami,version)
            return
        time.sleep(20)
    raise SystemExit("Deployment not verified; no publication")

if __name__=="__main__":
    main(*sys.argv[1:])
