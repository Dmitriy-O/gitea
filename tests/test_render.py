import base64
import configparser
import grp
import json
import os
from pathlib import Path
import pwd
import secrets
import subprocess
import tempfile
import unittest


class Runtime(unittest.TestCase):
    def run_play(self, stage, domain, bad=False):
        with tempfile.TemporaryDirectory() as temp:
            path = Path(temp)
            settings = dict(
                environment=stage, application_port="3000", database_name="gitea",
                database_username="gitea_app", database_port="5432", cache_port="6379",
                database_host="invalid" if bad else "db.us-east-1.rds.amazonaws.com",
                cache_host="valkey.cache.amazonaws.com",
                efs_file_system_id="fs-123", efs_access_point_id="fsap-abc",
                s3_bucket=f"gitea-{stage}-objects-047472448571-us-east-1",
            )
            (path / "ssm").write_text(json.dumps({"Parameters": [
                {"Name": f"/gitea/{stage}/app/{k}", "Value": v} for k, v in settings.items()
            ]}))
            password = secrets.token_hex(24)
            (path / "database").write_text(json.dumps({"username": "gitea_app", "password": password}))
            (path / "application").write_text(json.dumps(dict(
                internal_token=secrets.token_hex(32), secret_key=secrets.token_hex(32),
                lfs_jwt_secret=base64.b64encode(secrets.token_bytes(32)).decode(),
                oauth2_jwt_secret=base64.b64encode(secrets.token_bytes(32)).decode(),
            )))
            for key in ["valkey", "metrics"]:
                (path / key).write_text(secrets.token_hex(24))
            stub = path / "aws"
            stub.write_text('#!/bin/sh\ncd "$(dirname "$0")"\nif [ "$1" = ssm ]; then cat ssm; else cat "$4"; fi\n')
            stub.chmod(0o700)
            dest = path / "app.ini"
            args = dict(stage=stage, domain=domain, config_dest=str(dest),
                        config_owner=pwd.getpwuid(os.getuid()).pw_name,
                        config_group=grp.getgrgid(os.getgid()).gr_name)
            result = subprocess.run(
                ["ansible-playbook", "-i", "localhost,", "ansible/runtime/test-render.yml",
                 "-e", json.dumps(args), "--diff"], text=True, capture_output=True,
                env={**os.environ, "ANSIBLE_REMOTE_TEMP": temp + "/remote", "PATH": temp + ":" + os.environ["PATH"]},
            )
            self.assertNotIn(password, result.stdout + result.stderr)
            if bad:
                self.assertNotEqual(result.returncode, 0)
                self.assertIn("Check endpoints before fetching credentials", result.stdout)
                self.assertFalse(dest.exists())
                return
            self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
            self.assertEqual(dest.stat().st_mode & 0o777, 0o640)
            cfg = configparser.ConfigParser(interpolation=None)
            cfg.read_string("[main]\n" + dest.read_text())
            self.assertEqual(cfg["database"]["SSL_MODE"], "verify-full")
            self.assertEqual(cfg["database"]["PASSWD"], password)
            self.assertEqual(cfg["indexer"]["ISSUE_INDEXER_TYPE"], "db")
            self.assertEqual(cfg["global_lock"]["SERVICE_TYPE"], "redis")
            self.assertEqual(cfg["metrics"]["TOKEN"], (path / "metrics").read_text())
            self.assertEqual(len(cfg["server"]["LFS_JWT_SECRET"]), 43)
            self.assertEqual(cfg["session"].getboolean("COOKIE_SECURE"), domain != "localhost")

    def test_prod(self):
        self.run_play("prod", "git.example.org")

    def test_probe(self):
        self.run_play("dev", "localhost")

    def test_reject_foreign_database(self):
        self.run_play("dev", "git.example.org", bad=True)
