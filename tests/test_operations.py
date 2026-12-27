import sys
import unittest
from unittest.mock import patch

sys.path[:0] = [".github/ci", "terragrunt/_catalog/modules/alb"]
import deploy
import forward
import retention


class Operations(unittest.TestCase):
    def test_log_minimization(self):
        line = ('https 2026-01-01 app/test 203.0.113.1:12 10.1.1.2:3000 0 0.120 0 200 200 1 1 '
                '"GET https://git.example.org/foo?access_token=hidden HTTP/1.1" "agent"')
        self.assertEqual(forward.project(line), dict(time="2026-01-01", client="203.0.113.1",
                                                    path="/foo", target_ms=120, status=200))
        self.assertIsNone(forward.project("bad record"))

    def test_retention(self):
        images = [dict(CreationDate=str(i), ImageId=str(i), Public=i == 2) for i in range(9)]
        self.assertEqual(retention.candidates(images, {"1", "3"}), ["0"])

    @patch.object(deploy, "aws")
    def test_rollout(self, aws):
        template = {"LaunchTemplateId": "lt-new", "Version": "3"}
        group = dict(DesiredCapacity=1, LaunchTemplate=template, Instances=[
            dict(HealthStatus="Healthy", LifecycleState="InService", InstanceId="i-01", LaunchTemplate=template)
        ])
        self.assertFalse(deploy.ready(group, "new", {"Status": "InProgress"}))
        aws.return_value = [{"ImageId": "old"}]
        self.assertFalse(deploy.ready(group, "new", {"Status": "RollbackSuccessful"}))
        aws.return_value = [{"ImageId": "new"}]
        self.assertTrue(deploy.ready(group, "new", {"Status": "Successful"}))

    def test_require_both_dependencies(self):
        good = {"status": "pass"}
        checks = {"database:ping": [good], "cache:ping": [good]}
        deploy.check_health(dict(good, checks=checks))
        for bad in [{}, good, dict(good, checks={"database:ping": [good]}),
                    dict(good, checks={**checks, "cache:ping": [{"status": "fail"}]})]:
            with self.assertRaises(SystemExit):
                deploy.check_health(bad)

    @patch.object(deploy, "aws")
    @patch.object(deploy.subprocess, "run")
    def test_wrong_role_never_applies(self, run, aws):
        import os
        with patch.dict(os.environ, GITEA_DEV_DOMAIN="git.example.org", GITEA_ALERT_EMAIL="ops@example.org",
                        GITEA_AMI_ID="ami-0123456789abcdef0", GITHUB_REF="refs/heads/main",
                        GITHUB_REPOSITORY="Dmitriy-O/gitea", GITEA_CI_PREVIEW="false"):
            aws.return_value = {"Arn": "arn:aws:sts::047472448571:assumed-role/gitea-apply-prod/test"}
            with self.assertRaisesRegex(SystemExit, "Unexpected deployment role"):
                deploy.deploy("dev")
            run.assert_not_called()
