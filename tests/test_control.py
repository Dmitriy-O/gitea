import os
import unittest
from unittest.mock import patch
from ops import control as c


def plan(address, *actions):
    return {"resource_changes": [{"mode": "managed", "address": address, "change": {"actions": list(actions)}}]}


class Safeguards(unittest.TestCase):
    def setUp(self):
        self.enterContext(patch.dict(os.environ, {}, clear=True))

    def test_denies_destroy_database(self):
        with self.assertRaises(SystemExit):
            c.validate_plan("database", plan("aws_db_instance.this", "delete", "create"))

    def test_replace_probe(self):
        self.assertEqual(c.validate_plan("dev-probe", plan("aws_instance.lab", "delete", "create")),
                         ["aws_instance.lab"])

    def test_refuses_plain_probe_deletion(self):
        with self.assertRaises(SystemExit):
            c.validate_plan("dev-probe", plan("aws_instance.lab", "delete"))

    def test_shutdown_preserves_secrets(self):
        with self.assertRaises(SystemExit):
            c.validate_plan("cache", plan("aws_secretsmanager_secret.auth", "delete"), True)

    def test_shutdown_preserves_vpc(self):
        with self.assertRaises(SystemExit):
            c.validate_plan("network", plan("aws_vpc.this", "delete"), True)

    def test_shutdown_nat(self):
        self.assertTrue(c.validate_plan("network", plan('aws_nat_gateway.this["us-east-1a"]', "delete"), True))

    def test_shutdown_cache(self):
        self.assertTrue(c.validate_plan("cache", plan("aws_elasticache_replication_group.this", "delete"), True))

    @patch.object(c, "aws", return_value={"Account": "wrong"})
    def test_wrong_account(self, mock):
        with self.assertRaises(SystemExit):
            c.main("deploy-dev")
        mock.assert_called_once_with("sts", "get-caller-identity")

    @patch.object(c, "account")
    def test_prod_not_local(self, mock):
        os.environ["STAGE"] = "prod"
        with self.assertRaises(SystemExit):
            c.main("deploy-dev")

    @patch.object(c, "account")
    def test_explicit_rollback(self, mock):
        with self.assertRaises(SystemExit):
            c.main("rollback-dev")

    @patch.object(c, "aws", return_value={"AutoScalingGroups": [{}]})
    def test_asg_blocks_lab(self, mock):
        with self.assertRaises(SystemExit):
            c.isolated()

    @patch.object(c, "run", return_value='{"dev":"arn:aws:acm:us-east-1:047472448571:certificate/example"}')
    @patch.object(c, "aws", return_value={"Certificate": {"Status": "PENDING_VALIDATION"}})
    def test_unissued_acm(self, mock, run):
        os.environ["GITEA_DEV_DOMAIN"] = "dev.example.org"
        with self.assertRaises(SystemExit):
            c.dns("dev")

    @patch.object(c, "get", side_effect=["arn:aws:secretsmanager:us-east-1:047472448571:secret:rds!db-example",
                                       "arn:aws:secretsmanager:us-east-1:047472448571:secret:gitea/dev/app/database-example"])
    def test_exact_secrets(self, get):
        import json
        arns = json.loads(c.boundary())["Statement"][0]["Resource"]
        self.assertEqual(len(arns), 2)
        self.assertNotIn("*", "".join(arns))

    @patch.object(c, "get", return_value="*")
    def test_no_wildcard(self, get):
        with self.assertRaises(SystemExit):
            c.boundary()

    @patch.object(c, "account", return_value="arn:aws:iam::047472448571:user/terraform_lab_user")
    def test_no_self_grant(self, account):
        with self.assertRaises(SystemExit):
            c.admin(True)
