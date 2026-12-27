"""Reject any PROD plan other than the reviewed first network deployment."""
import json
import sys

EXPECTED = [
    "aws_cloudwatch_log_group.flow[\"prod\"]",
    "aws_eip.nat[\"us-east-1a\"]",
    "aws_eip.nat[\"us-east-1b\"]",
    "aws_flow_log.this[\"prod\"]",
    "aws_iam_role.flow[\"prod\"]",
    "aws_iam_role_policy.flow[\"prod\"]",
    "aws_internet_gateway.this",
    "aws_nat_gateway.this[\"us-east-1a\"]",
    "aws_nat_gateway.this[\"us-east-1b\"]",
    "aws_route.application_internet[\"us-east-1a\"]",
    "aws_route.application_internet[\"us-east-1b\"]",
    "aws_route.public_internet",
    "aws_route_table.application[\"app-us-east-1a\"]",
    "aws_route_table.application[\"app-us-east-1b\"]",
    "aws_route_table.database",
    "aws_route_table.public",
    "aws_route_table_association.application[\"app-us-east-1a\"]",
    "aws_route_table_association.application[\"app-us-east-1b\"]",
    "aws_route_table_association.database[\"database-us-east-1a\"]",
    "aws_route_table_association.database[\"database-us-east-1b\"]",
    "aws_route_table_association.public[\"public-us-east-1a\"]",
    "aws_route_table_association.public[\"public-us-east-1b\"]",
    "aws_subnet.this[\"app-us-east-1a\"]",
    "aws_subnet.this[\"app-us-east-1b\"]",
    "aws_subnet.this[\"database-us-east-1a\"]",
    "aws_subnet.this[\"database-us-east-1b\"]",
    "aws_subnet.this[\"public-us-east-1a\"]",
    "aws_subnet.this[\"public-us-east-1b\"]",
    "aws_vpc.this",
    "aws_vpc_endpoint.s3"
]

def check(plan):
    def require(ok, msg):
        if not ok:
            raise SystemExit(msg)
    require(not plan.get("errored") and plan.get("complete",True) and not plan.get("deferred_changes"), "Incomplete plan")
    resources = [r for r in plan["resource_changes"] if r["mode"]=="managed"]
    require(len(resources)==30 and {r["address"] for r in resources}==set(EXPECTED), "Not the initial 30-address plan; inspect state")
    for r in resources:
        addr = r["address"]
        require(r["change"]["actions"]==["create"], "Not create-only: "+addr)
        obj = r["change"]["after"]
        if "tags_all" in obj:
            tags=obj["tags_all"] or {}
            require(tags.get("Environment")=="prod" and tags.get("Project")=="gitea", "Tag mismatch: "+addr)
        if r["type"]=="aws_vpc":
            require(obj["cidr_block"]=="10.200.0.0/16","Wrong VPC")
        if r["type"]=="aws_subnet":
            tier,zone=r["index"].split("-",1)
            offset={"app":10,"database":20,"public":0}[tier]+["us-east-1a","us-east-1b"].index(zone)
            require(obj["availability_zone"]==zone and obj["cidr_block"]==f"10.200.{offset}.0/24","Unexpected subnet")
        if r["type"]=="aws_iam_role":
            require(obj["name"]=="gitea-prod-flow-logs" and obj["permissions_boundary"]=="arn:aws:iam::047472448571:policy/gitea-prod-flow-boundary","Wrong flow role")
        if r["type"]=="aws_cloudwatch_log_group":
            require(obj["name"]=="/gitea/prod/vpc" and obj["retention_in_days"]==30,"Flow log configuration")
        if r["type"]=="aws_flow_log":
            require(obj["traffic_type"]=="ALL","Incomplete flow logging")
        if r["type"]=="aws_vpc_endpoint":
            require(obj["service_name"]=="com.amazonaws.us-east-1.s3" and obj["vpc_endpoint_type"]=="Gateway","Unexpected endpoint")
    print("PASS: initial PROD network; 30 creates, including two NAT gateways")

if __name__=="__main__":
    check(json.load(sys.stdin))
