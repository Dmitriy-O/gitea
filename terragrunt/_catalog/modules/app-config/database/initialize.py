"""Initialize the dedicated PostgreSQL schema without exposing admin credentials to EC2."""
import json
import os
import re

import boto3
import psycopg
from psycopg import sql


def connect(credentials):
    return psycopg.connect(
        host=os.environ["DB_HOST"], dbname="gitea", user=credentials["username"],
        password=credentials["password"], sslmode="verify-full",
        sslrootcert="/var/task/rds.pem", connect_timeout=10,
    )


def provision(conn, password):
    with conn.cursor() as cur:
        cur.execute("SET LOCAL lock_timeout='10s'")
        cur.execute("SELECT pg_advisory_xact_lock(319541)")
        cur.execute("""
            SELECT rolcanlogin AND NOT (rolsuper OR rolcreatedb OR rolcreaterole
                   OR rolreplication OR rolbypassrls)
                   AND NOT EXISTS (SELECT FROM pg_auth_members WHERE member=r.oid)
            FROM pg_roles r WHERE rolname='gitea_app'
        """)
        role = cur.fetchone()
        if role is None:
            verifier = conn.pgconn.encrypt_password(
                password.encode(), b"gitea_app", b"scram-sha-256"
            ).decode()
            cur.execute(sql.SQL("CREATE ROLE gitea_app LOGIN PASSWORD {}").format(sql.Literal(verifier)))
            cur.execute("CREATE SCHEMA gitea_app")
        elif not role[0]:
            raise ValueError("Unexpected role privileges")
        cur.execute("""
            SELECT FROM pg_namespace WHERE nspname='gitea_app'
            AND nspowner=(SELECT oid FROM pg_roles WHERE rolname=current_user)
        """)
        if cur.fetchone() is None:
            raise ValueError("Unexpected schema owner")
        cur.execute("GRANT CONNECT ON DATABASE gitea TO gitea_app")
        cur.execute("GRANT USAGE, CREATE ON SCHEMA gitea_app TO gitea_app")


def handler(event, context):
    try:
        client = boto3.client("secretsmanager")

        def read(name):
            response = client.get_secret_value(SecretId=os.environ[name])
            return json.loads(response["SecretString"])

        admin, app = read("MASTER_ARN"), read("APP_ARN")
        if admin["username"] != "gitea_admin" or app["username"] != "gitea_app":
            raise ValueError("Invalid identity")
        if not re.fullmatch("[a-zA-Z0-9]{48}", app["password"]):
            raise ValueError("Invalid password format")
        with connect(admin) as conn:
            provision(conn, app["password"])
        with connect(app) as conn:
            conn.execute("CREATE TABLE gitea_app.bootstrap_probe_rollback (n integer)")
            conn.execute("INSERT INTO gitea_app.bootstrap_probe_rollback VALUES (1)")
            conn.rollback()
        return {"ready": True}
    except Exception as error:
        raise RuntimeError("Database setup failed: " + type(error).__name__) from None
