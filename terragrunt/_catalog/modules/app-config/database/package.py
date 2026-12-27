"""Assemble the x86_64 Lambda package on the apply runner, never in a PR plan."""
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import urllib.request

source = Path(__file__).parent
with tempfile.TemporaryDirectory() as directory:
    target = Path(directory)
    subprocess.run([
        sys.executable, "-m", "pip", "install", "--no-compile",
        "--platform", "manylinux2014_x86_64", "--python-version", "3.12",
        "--only-binary=:all:", "--target", directory,
        "psycopg==3.2.13", "psycopg-binary==3.2.13", "typing-extensions==4.15.0",
    ], check=True)
    shutil.copy(source / "initialize.py", target)
    urllib.request.urlretrieve(
        "https://truststore.pki.rds.amazonaws.com/us-east-1/us-east-1-bundle.pem",
        target / "rds.pem",
    )
    shutil.make_archive("database-init", "zip", directory)
