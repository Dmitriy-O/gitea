"""Non-mutating observations for a release review. Persist only allowlisted summaries."""
import datetime as dt
import json
import os
from pathlib import Path
import re
import subprocess as sp
import sys
import tempfile

import prod_preflight as pf

ROOT = Path(__file__).resolve().parents[1]
HOST = 'git-dev.ovstack.dev'
REPO = 'https://' + HOST + '/dmytro/infrastructure-test.git'
aws = pf.aws
require = pf.require


def fleet_check(group, instances, ami, targets):
    members = group['Instances']
    ids = {x['InstanceId'] for x in members}
    require(group['HealthCheckType'] == 'ELB' and len(ids) == len(members) == group['DesiredCapacity'] >= 1,
            'ASG health mode or capacity')
    require(all(i['LifecycleState'] == 'InService' and i['HealthStatus'] == 'Healthy' for i in members),
            'ASG member not healthy')
    require(ids == {i['InstanceId'] for i in instances}, 'Missing EC2 instance')
    for i in instances:
        require(i['State']['Name'] == 'running' and i['ImageId'] == ami, 'AMI mismatch')
        require(i['MetadataOptions']['HttpTokens'] == 'required' and not i.get('PublicIpAddress')
                and i.get('IamInstanceProfile'), 'Check IMDSv2, profile and private addressing')
    require(targets and all(ids == {x['Target']['Id'] for x in rows if x['TargetHealth']['State'] == 'healthy'}
                            and len(ids) == len(rows) for rows in targets), 'Target mismatch')
    return f'{len(ids)} healthy; ALB and ASG agree; running AMI matches SSM, IMDSv2 required'


def fleet():
    ami = aws('ssm','get-parameter','--name','/gitea/dev/release/ami')['Parameter']['Value']
    require(re.fullmatch('ami-[a-f0-9]{17}', ami), 'Unexpected release parameter')
    group, = aws('autoscaling','describe-auto-scaling-groups','--auto-scaling-group-names','gitea-dev-asg')['AutoScalingGroups']
    ids = [i['InstanceId'] for i in group['Instances']]
    require(ids, 'No running members')
    reservations = aws('ec2','describe-instances','--instance-ids',*ids)['Reservations']
    targets = [aws('elbv2','describe-target-health','--target-group-arn',arn)['TargetHealthDescriptions']
               for arn in group['TargetGroupARNs']]
    return fleet_check(group,[i for r in reservations for i in r['Instances']],ami,targets)


def data():
    db, = aws('rds','describe-db-instances','--db-instance-identifier','gitea-dev-postgres')['DBInstances']
    require(db['DBInstanceStatus']=='available' and db['StorageEncrypted'] and not db['PubliclyAccessible']
            and db['BackupRetentionPeriod'] >= 1 and db['Engine']=='postgres','RDS protection or availability')
    cache, = aws('elasticache','describe-replication-groups','--replication-group-id','gitea-dev-valkey')['ReplicationGroups']
    require(cache['Status']=='available' and cache['AtRestEncryptionEnabled'] is True
            and cache['TransitEncryptionEnabled'] is True,'Valkey encryption or availability')
    return 'Private encrypted RDS, automatic backups configured; encrypted cache with TLS'


def efs():
    fs, = aws('efs','describe-file-systems','--creation-token','gitea-dev-repositories')['FileSystems']
    require(fs['Encrypted'] and fs['LifeCycleState']=='available','EFS status')
    targets = aws('efs','describe-mount-targets','--file-system-id',fs['FileSystemId'])['MountTargets']
    require({t['AvailabilityZoneName'] for t in targets if t['LifeCycleState']=='available'}==set(pf.AZ),'Missing EFS mount target')
    return 'Encrypted file system, available mount targets in both AZs'


def storage():
    bucket = 'gitea-dev-objects-'+pf.ACCOUNT+'-'+pf.REGION
    def get(cmd):
        return aws('s3api',cmd,'--bucket',bucket,'--expected-bucket-owner',pf.ACCOUNT)
    protection = get('get-public-access-block')['PublicAccessBlockConfiguration']
    require(all(protection.get(k) is True for k in ('BlockPublicAcls','IgnorePublicAcls','BlockPublicPolicy','RestrictPublicBuckets')),'S3 public access')
    require(get('get-bucket-versioning').get('Status')=='Enabled','S3 versioning')
    rules = get('get-bucket-encryption')['ServerSideEncryptionConfiguration']['Rules']
    require(any(x.get('ApplyServerSideEncryptionByDefault',{}).get('SSEAlgorithm')=='AES256' for x in rules),'S3 encryption')
    return 'Public access blocked, SSE-S3 and versioning enabled'


def alarms():
    rows = aws('cloudwatch','describe-alarms','--alarm-name-prefix','gitea-dev-')['MetricAlarms']
    ok = sum(r['StateValue']=='OK' for r in rows)
    require(rows and ok==len(rows),f'{ok}/{len(rows)} prefix alarms OK; inspect other states')
    return f'{ok} prefix alarms OK; missing data settings still apply'


def git_ref():
    env = dict(os.environ,GIT_TERMINAL_PROMPT='0',GIT_ASKPASS='/usr/bin/false',GIT_TRACE='0',GIT_CURL_VERBOSE='0')
    p = sp.run(['git','ls-remote','--exit-code',REPO,'refs/heads/main'],env=env,capture_output=True,text=True,timeout=25)
    require(not p.returncode and re.fullmatch(r'[a-f0-9]{40}\s+refs/heads/main',p.stdout.strip()),
            'No readable main ref; authenticate locally if needed')
    return 'Private main readable: '+p.stdout[:12]


def existing(cmd):
    env = dict(os.environ,STAGE='dev',GITEA_DEV_DOMAIN=HOST,AWS_REGION=pf.REGION,AWS_PAGER='')
    p = sp.run([sys.executable,'ops/control.py',cmd],cwd=ROOT,env=env,capture_output=True,text=True,timeout=240)
    require(p.returncode==0, 'Run STAGE=dev make '+cmd+' locally for details')
    return {'test-public':'Redirect, HTTPS, health, version, blocked metrics, targets',
            'monitoring':'Dashboard, expected alarms, SNS actions and confirmed email subscription; delivery untested'}[cmd]


def inventory():
    rows = aws('ec2','describe-nat-gateways','--filter','Name=state,Values=available,pending,deleting')['NatGateways']
    summary = []
    for stage in ['dev','prod']:
        n = sum(pf.tags(x).get('Environment')==stage and pf.tags(x).get('Project')=='gitea' for x in rows)
        summary.append(f'{stage}={n}')
    return 'Tagged NATs (including pending/deleting): '+', '.join(summary)+'; not a billing report'


def main():
    os.umask(0o077)
    require(Path.cwd()==ROOT,'Run from project root')
    who = aws('sts','get-caller-identity')
    require(who['Account']==pf.ACCOUNT and not who['Arn'].endswith(':root'),'Wrong AWS account or root')
    sha = pf.run('git','rev-parse','HEAD').strip()
    require(re.fullmatch('[a-f0-9]{40}',sha),'Unexpected commit')
    dirty = bool(pf.run('git','status','--porcelain').strip())
    now = dt.datetime.now(dt.timezone.utc)
    rows = ['# Gitea | live verification', '', now.isoformat()+' · us-east-1', '',
            'HEAD: '+sha+(' (working tree has changes)' if dirty else ''),'',
            '| Scope | Result | Observation |','|---|---|---|']
    failures = 0
    checks = [('DEV web',lambda:existing('test-public')),('DEV Git',git_ref),('DEV fleet',fleet),
              ('DEV database / cache',data),('DEV EFS',efs),('DEV S3',storage),
              ('DEV monitoring',lambda:existing('monitoring')),('DEV alarms',alarms),
              ('PROD foundation',lambda: 'Six subnet mappings, two NATs, SG ingress and egress' if pf.inventory() else 'No inventory'),
              ('Inventory',inventory)]
    for title,fn in checks:
        try:
            result = fn()
            status = 'INFO' if title=='Inventory' else 'PASS'
        except Exception as exc:
            status = 'CHECK'
            failures += 1
            result = str(exc) if isinstance(exc,(ValueError,RuntimeError)) and not isinstance(exc,json.JSONDecodeError) else type(exc).__name__
            result = result.splitlines()[0][:145] if result else 'No details'
        print(status,title,result,flush=True)
        rows.append(f'| {title} | {status} | {result} |')
    rows.extend(['','This is a point-in-time check, not a release approval. A CHECK may be a permissions issue.',
                 'Not verified: restore, end-to-end notification delivery, write persistence, load tests, PROD application or promotion.'])
    folder=Path(tempfile.mkdtemp(prefix='gitea-evidence-',dir=Path.home()))
    path=folder/'verification.md'
    path.write_text('\n'.join(rows)+'\n')
    print('Report:',path)
    return int(bool(failures))


if __name__=='__main__':
    sys.exit(main())
