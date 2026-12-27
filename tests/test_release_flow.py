"""Offline release rehearsal. No subprocess, network or real AWS credentials."""
import json
import os
import sys
import unittest
from unittest.mock import patch

sys.path.insert(0, ".github/ci")
import deploy


class ReleaseFlow(unittest.TestCase):
    def setUp(self):
        self.ami = "ami-0123456789abcdef0"
        self.stage = "dev"
        self.enterContext(patch.dict(os.environ, {
            "GITEA_DEV_DOMAIN": "dev.example.org", "GITEA_PROD_DOMAIN": "git.example.org",
            "GITEA_ALERT_EMAIL": "ops@example.org", "GITEA_AMI_ID": self.ami,
            "GITHUB_REF": "refs/heads/main", "GITHUB_REPOSITORY": "Dmitriy-O/gitea"
        }, clear=True))
        self.enterContext(patch.object(deploy.time, "sleep"))
        self.run = self.enterContext(patch.object(deploy.subprocess, "run"))
        self.curl = self.enterContext(patch.object(deploy.subprocess, "check_output", side_effect=self.http))
        self.enterContext(patch.object(deploy, "aws", side_effect=self.aws))
        self.enterContext(patch("builtins.print"))
        self.events = []
        self.version = "28.4.0"
        self.health = {"status": "pass", "checks": {
            key: [{"status": "pass"}] for key in ("database:ping", "cache:ping")}}
        self.image = dict(Public=False, State="available", Architecture="x86_64", Tags=[
            dict(Key=k, Value=v) for k, v in dict(Project="gitea", Purpose="GoldenAMI",
                Bootstrap="ansible-v1", ManagedBy="Packer", GitSHA="a"*40, GiteaVersion=self.version).items()])
        self.template = dict(LaunchTemplateId="lt-new", Version="3")
        self.instance = dict(InstanceId="i-01", LifecycleState="InService", HealthStatus="Healthy",
                             LaunchTemplate=self.template.copy())
        self.refresh = "Successful"
        self.writes = []

    def aws(self, service, op, *args):
        if (service, op) == ("sts", "get-caller-identity"):
            return {"Arn": f"arn:aws:sts::047472448571:assumed-role/gitea-apply-{self.stage}/test"}
        if (service, op) == ("ec2", "describe-images"):
            return {"Images": [self.image]}
        if (service, op) == ("autoscaling", "describe-auto-scaling-groups"):
            return {"AutoScalingGroups": [dict(DesiredCapacity=1, LaunchTemplate=self.template,
                                              Instances=[self.instance])]}
        if (service, op) == ("autoscaling", "describe-instance-refreshes"):
            return {"InstanceRefreshes": [dict(Status=self.refresh,
                                              DesiredConfiguration=dict(LaunchTemplate=self.template))]}
        if (service, op) == ("ec2", "describe-instances"):
            return [dict(ImageId=self.ami)]
        if (service, op) == ("ssm", "put-parameter"):
            self.events.append("publish")
            self.writes.append(args)
            return {}
        self.fail((service, op))

    def http(self, cmd):
        self.assertEqual(cmd[0], "curl")
        self.assertNotIn("-k", cmd)
        self.events.append(cmd[-1])
        return json.dumps(self.health if cmd[-1].endswith("healthz") else {"version": self.version})

    def blocked(self, before_apply=False):
        with self.assertRaises(SystemExit):
            deploy.deploy(self.stage)
        self.assertFalse(self.writes)
        if before_apply:
            self.run.assert_not_called()
        else:
            self.run.assert_called_once()

    def test_dev_publish_only_after_health_and_version(self):
        deploy.deploy("dev")
        self.assertEqual(self.events, ["https://dev.example.org/api/healthz",
                                       "https://dev.example.org/api/v1/version", "publish"])
        self.assertEqual(self.run.call_args.kwargs["cwd"], "terragrunt/environments/dev")
        self.assertEqual(len(self.writes), 1)
        self.assertIn("/gitea/dev/release/ami", self.writes[0])
        self.assertIn(self.ami, self.writes[0])

    def test_preview_never_applies(self):
        os.environ["GITEA_CI_PREVIEW"] = "true"
        self.blocked(True)

    def test_branch_never_applies(self):
        os.environ["GITHUB_REF"] = "refs/heads/feature"
        self.blocked(True)

    def test_missing_prod_gate(self):
        self.stage = "prod"
        self.blocked(True)

    def test_public_image(self):
        self.image["Public"] = True
        self.blocked(True)

    def test_failed_refresh(self):
        self.refresh = "Failed"
        self.blocked()

    def test_rollback_not_published(self):
        self.refresh = "RollbackSuccessful"
        self.blocked()

    def test_refresh_timeout(self):
        self.refresh = "InProgress"
        self.blocked()
        self.curl.assert_not_called()

    def test_bad_cache(self):
        self.health["checks"]["cache:ping"][0]["status"] = "fail"
        self.blocked()

    def test_missing_database(self):
        del self.health["checks"]["database:ping"]
        self.blocked()

    def test_wrong_version(self):
        self.version = "old"
        self.blocked()

    def test_other_template_same_version(self):
        self.instance["LaunchTemplate"]["LaunchTemplateId"] = "lt-old"
        self.blocked()
        self.curl.assert_not_called()
