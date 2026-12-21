"""Forward only fields used by Logs Insights. Never print raw requests or query strings."""
import gzip
import json
from urllib.parse import unquote_plus, urlsplit


def project(line):
    fields = line.split()
    try:
        if len(fields) < 15 or fields[8] == "-":
            return None
        return {
            "time": fields[1],
            "client": fields[3].rsplit(":", 1)[0],
            "target_ms": round(float(fields[6]) * 1000, 2),
            "status": int(fields[8]),
            "path": urlsplit(fields[13]).path[:512],
        }
    except (ValueError, IndexError):
        return None


def handler(event, context):
    import boto3
    client = boto3.client("s3")
    for record in event["Records"]:
        info = record["s3"]
        obj = client.get_object(Bucket=info["bucket"]["name"], Key=unquote_plus(info["object"]["key"]))
        with gzip.GzipFile(fileobj=obj["Body"]) as stream:
            for line in stream:
                item = project(line.decode("utf-8", errors="replace"))
                if item:
                    print(json.dumps(item))
