import json
import os
import subprocess
from pathlib import Path

root = Path("terragrunt/environments")

environments = ("dev", "prod")

excluded = {
    "dev-probe",
}

downstream = {
    "compute": {"monitoring"},
    "network": {
        "security-groups",
        "database",
        "cache",
        "storage",
        "alb",
        "compute",
        "image-builder",
    },
    "security-groups": {
        "database",
        "cache",
        "storage",
        "alb",
        "compute",
    },
    "database": {
        "app-config",
    },
    "cache": {
        "app-config",
        "instance-profile",
        "compute",
    },
    "storage": {
        "app-config",
        "instance-profile",
    },
    "app-config": {
        "instance-profile",
        "compute",
    },
    "instance-profile": {
        "compute",
    },
    "alb": {
        "compute",
    },
}

available = {
    env: {
        path.parent.name
        for path in (root / env).glob("*/terragrunt.hcl")
        if path.parent.name not in excluded
    }
    for env in environments
}

selected = {
    env: set()
    for env in environments
}

base = os.environ.get("BASE_SHA")
head = os.environ.get("HEAD_SHA")

if base and head:
    raw = subprocess.check_output([
        "git",
        "diff",
        "--no-renames",
        "--name-only",
        "-z",
        f"{base}...{head}",
    ])

    changed = [
        os.fsdecode(item)
        for item in raw.split(b"\0")
        if item
    ]
else:
    changed = []

    for env in environments:
        selected[env].update(available[env])

for filename in changed:
    path = Path(filename)
    parts = path.parts

    if path.suffix == ".md":
        continue

    if filename in {
        "terragrunt/root.hcl",
        "terragrunt/account.hcl",
        ".tool-versions",
    }:
        for env in environments:
            selected[env].update(available[env])

    elif parts[:3] == (
        "terragrunt", "_catalog", "modules"
    ) and len(parts) >= 4:
        module = parts[3]

        for env in environments:
            if module in available[env]:
                selected[env].add(module)

    elif parts[:3] == (
        "terragrunt", "_catalog", "envcommon"
    ):
        module = path.stem

        for env in environments:
            if module in available[env]:
                selected[env].add(module)

    elif parts[:2] == (
        "terragrunt", "environments"
    ) and len(parts) >= 4:
        env = parts[2]

        if env not in environments:
            continue

        if parts[3] == "env.hcl":
            selected[env].update(available[env])

        elif parts[3] in available[env]:
            selected[env].add(parts[3])

        elif (
            path.name == "terragrunt.hcl"
            and parts[3] not in excluded
        ):
            raise SystemExit(
                "Removed Terragrunt unit requires manual review"
            )

for env in environments:
    pending = list(selected[env])

    while pending:
        component = pending.pop()

        for dependency in downstream.get(component, set()):
            if (
                dependency in available[env]
                and dependency not in selected[env]
            ):
                selected[env].add(dependency)
                pending.append(dependency)

matrix = [
    {
        "environment": env,
        "component": component,
    }
    for env in environments
    for component in sorted(selected[env])
]

with open(os.environ["GITHUB_OUTPUT"], "a") as output:
    print(
        "matrix=" + json.dumps({"include": matrix}),
        file=output,
    )

    print(
        "has_changes=" + str(bool(matrix)).lower(),
        file=output,
    )

with open(os.environ["GITHUB_STEP_SUMMARY"], "a") as summary:
    print("## Affected infrastructure", file=summary)
    print("", file=summary)
    print("| Environment | Component |", file=summary)
    print("|---|---|", file=summary)

    for item in matrix:
        print(
            f"| {item['environment']} | {item['component']} |",
            file=summary,
        )

    if not matrix:
        print("| — | No environment changes |", file=summary)

print(json.dumps(matrix, indent=2))
