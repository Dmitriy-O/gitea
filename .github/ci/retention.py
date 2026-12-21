"""Retain the newest five AMIs and all versions in active use."""
from deploy import aws


def candidates(images, protected, keep=5):
    releases = sorted(images, key=lambda row: row["CreationDate"], reverse=True)
    return [row["ImageId"] for row in releases[keep:]
            if not row["Public"] and row["ImageId"] not in protected]


def main():
    import argparse
    parser = argparse.ArgumentParser(description="List candidates by default. Review external references first.")
    parser.add_argument("--confirm", help="Deregister only this exact candidate and its associated snapshots")
    confirmed = parser.parse_args().confirm
    import os
    os.environ["AWS_REGION"] = "us-east-1"
    os.environ["AWS_DEFAULT_REGION"] = "us-east-1"
    if aws("sts", "get-caller-identity")["Account"] != "047472448571":
        raise SystemExit("Unexpected account")
    images = aws("ec2", "describe-images", "--owners", "self", "--filters",
                 "Name=tag:Project,Values=gitea", "Name=tag:Purpose,Values=GoldenAMI",
                 "Name=tag:ManagedBy,Values=Packer", "Name=tag:Bootstrap,Values=ansible-v1",
                 "Name=state,Values=available")["Images"]
    protected = set(aws("ec2", "describe-instances", "--query", "Reservations[].Instances[].ImageId"))
    for stage in ["dev", "prod"]:
        protected.add(aws("ssm", "get-parameter", "--name", f"/gitea/{stage}/release/ami")["Parameter"]["Value"])
        group, = aws("autoscaling", "describe-auto-scaling-groups", "--auto-scaling-group-names",
                     f"gitea-{stage}-asg")["AutoScalingGroups"]
        template = group["LaunchTemplate"]
        versions = aws("ec2", "describe-launch-template-versions", "--launch-template-id",
                       template["LaunchTemplateId"])["LaunchTemplateVersions"]
        for entry in sorted(versions, key=lambda v: v["VersionNumber"], reverse=True):
            if (entry["DefaultVersion"] or int(template["Version"]) == entry["VersionNumber"]
                    or entry["VersionNumber"] >= int(template["Version"]) - 1):
                protected.add(entry["LaunchTemplateData"]["ImageId"])
    for ami in candidates(images, protected):
        permissions = aws("ec2", "describe-image-attribute", "--image-id", ami,
                          "--attribute", "launchPermission")["LaunchPermissions"]
        if not permissions:
            print(f"Candidate: {ami}")
            if confirmed != ami:
                continue
            result = aws("ec2", "deregister-image", "--image-id", ami, "--delete-associated-snapshots")
            if not result["Return"] or any(x["ReturnCode"] not in ("success", "skipped")
                                           for x in result.get("DeleteSnapshotResults", [])):
                raise SystemExit(f"Review snapshot cleanup for {ami}")
            print(f"Retired {ami}")
            return
    if confirmed:
        raise SystemExit("Not an eligible release; no deletion attempted")


if __name__ == "__main__":
    main()
