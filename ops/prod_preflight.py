#!/usr/bin/env python3
"""Read AWS inventory and plan three greenfield modules in a disposable local workspace."""
from pathlib import Path
import json, os, re, subprocess as sp, tempfile, sys


ROOT = Path.cwd()
REGION = 'us-east-1'
ACCOUNT = '047472448571'
AZ = ['us-east-1a','us-east-1b']
UNITS = ['database','cache','storage']
env = {k:v for k,v in os.environ.items() if not k.startswith(('TG_', 'TF_', 'TERRAGRUNT_', 'GITEA_'))}
env.update(AWS_REGION=REGION, AWS_DEFAULT_REGION=REGION, AWS_PAGER='', TG_NON_INTERACTIVE='true',
           TF_IN_AUTOMATION='1', TF_INPUT='0', GITEA_CI_PREVIEW='true', GITEA_APPROVED_PROD='no')


def require(ok,msg):
    if not ok: raise ValueError(msg)

def run(*cmd,cwd=ROOT):
    p=sp.run(cmd,env=env,cwd=cwd,stdout=sp.PIPE,stderr=sp.PIPE,text=True,timeout=420)
    if p.returncode:
        reasons=re.findall(r'AccessDeniedException|AccessDenied|UnauthorizedOperation|ExpiredToken|InvalidClientTokenId|NoSuchEntity|Required plugins are not installed|does not match any of the checksums|ParameterNotFound',p.stderr)
        reason=', '.join(sorted(set(reasons))) or 'exit '+str(p.returncode)+' (raw output withheld)'
        raise RuntimeError(cmd[0]+' '+cmd[1]+': '+reason)
    return p.stdout

def aws(*args):
    return json.loads(run('aws',*args,'--output','json','--region',REGION))

def tags(obj):
    return {t['Key']:t['Value'] for t in obj.get('Tags',[])}

def prod(obj):
    t=tags(obj)
    return all(t.get(k)==v for k,v in [('Project','gitea'),('Environment','prod'),('ManagedBy','Terraform')])

def inventory():
    vpcs=aws('ec2','describe-vpcs','--filters','Name=tag:Name,Values=gitea-prod-vpc')['Vpcs']
    require(len(vpcs)==1 and prod(vpcs[0]) and vpcs[0]['CidrBlock']=='10.200.0.0/16'
            and vpcs[0]['State']=='available','Unexpected PROD VPC')
    v=vpcs[0]['VpcId']
    require(re.fullmatch('vpc-[0-9a-f]{17}',v),'Invalid VPC')
    filt='Name=vpc-id,Values='+v
    sub=aws('ec2','describe-subnets','--filters',filt)['Subnets']
    sg=aws('ec2','describe-security-groups','--filters',filt)['SecurityGroups']
    groups={tags(x).get('Component'):x for x in sg if prod(x)}
    require(set(groups)=={'alb','app','database','redis','efs'} and len([x for x in sg if prod(x)])==5,'Unexpected security groups')
    ids={k:x['GroupId'] for k,x in groups.items()}
    incoming=set()
    for k,g in groups.items():
        for rule in g['IpPermissions']:
            port=rule.get('FromPort')
            require(rule['IpProtocol']=='tcp' and port==rule.get('ToPort') and not rule.get('Ipv6Ranges')
                    and not rule.get('PrefixListIds'),'Unexpected ingress on '+k)
            for x in rule.get('IpRanges',[]): incoming.add((k,port,x['CidrIp']))
            for x in rule.get('UserIdGroupPairs',[]): incoming.add((k,port,x['GroupId']))
    outgoing=set()
    for k,g in groups.items():
        for rule in g['IpPermissionsEgress']:
            port=rule.get('FromPort')
            require(rule['IpProtocol']=='tcp' and port==rule.get('ToPort') and not rule.get('Ipv6Ranges')
                    and not rule.get('PrefixListIds'),'Unexpected egress on '+k)
            for x in rule.get('IpRanges',[]): outgoing.add((k,port,x['CidrIp']))
            for x in rule.get('UserIdGroupPairs',[]): outgoing.add((k,port,x['GroupId']))
    require(outgoing=={('app',443,'0.0.0.0/0'),('alb',3000,ids['app']),('app',5432,ids['database']),
        ('app',6379,ids['redis']),('app',2049,ids['efs'])},'Unexpected PROD egress')
    require(incoming=={('alb',80,'0.0.0.0/0'),('alb',443,'0.0.0.0/0'),('app',3000,ids['alb']),
        ('database',5432,ids['app']),('redis',6379,ids['app']),('efs',2049,ids['app'])},'Unexpected PROD ingress')
    outputs={'network.availability_zones':AZ}
    for tier,start,key in [('database',20,'database'),('app',10,'application'),('public',0,'public')]:
        found=[]
        for i,z in enumerate(AZ):
            rows=[x for x in sub if prod(x) and x['AvailabilityZone']==z and tags(x).get('Tier')==tier]
            require(len(rows)==1 and rows[0]['CidrBlock']==f'10.200.{start+i}.0/24' and rows[0]['State']=='available'
                    and not rows[0]['MapPublicIpOnLaunch'],'Wrong subnet '+tier+' '+z)
            found.append(rows[0]['SubnetId'])
        outputs['network.'+key+'_subnet_ids']=found
    for k in ('database','redis','efs'): outputs['security_groups.'+k+'_security_group_id']=ids[k]
    nats=aws('ec2','describe-nat-gateways','--filter',filt,'Name=state,Values=available')['NatGateways']
    require(len(nats)==2 and {n['SubnetId'] for n in nats}==set(outputs['network.public_subnet_ids']),'Check NATs')
    return outputs

def workspace(folder,values):
    # Only export tracked text sources; no .env, states or external backend in this copy.
    work=folder/'terragrunt'
    paths=['root.hcl','account.hcl','environments/prod/env.hcl']
    for unit in UNITS:
        paths+=['_catalog/envcommon/'+unit+'.hcl','environments/prod/'+unit+'/terragrunt.hcl',
                'environments/prod/'+unit+'/.terraform.lock.hcl']
        paths+= [str(p.relative_to(ROOT/'terragrunt')) for p in (ROOT/'terragrunt/_catalog/modules'/unit).glob('*.tf')]
    for rel in paths:
        p=work/rel
        p.parent.mkdir(parents=True,exist_ok=True)
        s=run('git','show','HEAD:terragrunt/'+rel)
        if rel=='root.hcl':
            require('generate "backend" {' in s and 'generate "provider" {' in s,'Unexpected root configuration')
            s=s.split('generate "backend" {')[0]
        if rel.startswith('_catalog/envcommon/'):
            require('dependency "network" {' in s and s.count('inputs = {')==1,'Unsupported dependencies')
            s=s.split('dependency "network" {')[0]+'inputs = {'+s.split('inputs = {')[1]
            for k,val in values.items():
                t,f=k.split('.')
                s=s.replace('dependency.'+t+'.outputs.'+f,json.dumps(val))
        require(not re.search(r'backend\s+"|dependency\.|remote_state|config_path|0123456789abcdef|after_hook|local-exec|remote-exec',s), 'Unexpected configuration in '+rel)
        p.write_text(s)
    run('git','init','-q',cwd=folder)
    return work/'environments/prod'

def check(unit,plan,values):
    require(unit in UNITS and not plan.get('errored') and plan.get('complete') is not False
            and not plan.get('deferred_changes'), 'Incomplete plan or unsupported unit')
    changes=[x for x in plan['resource_changes'] if x['mode']=='managed']
    expected={'database':3,'cache':4,'storage':12}[unit]
    require(len(changes)==expected and all(x['change']['actions']==['create'] for x in changes),'Unexpected plan shape')
    obj={x['address']:x['change']['after'] for x in changes}
    require(len(obj)==expected and all(not x['change'].get('importing') for x in changes), 'Import or duplicate address')
    def eq(addr,**attrs):
        for k, v in attrs.items():
            actual = obj[addr].get(k)
            if addr == 'aws_elasticache_replication_group.this' and k == 'at_rest_encryption_enabled' and actual == 'true':
                actual = True
            require(type(actual) is type(v) and actual == v, addr+': check '+k)
    if unit=='database':
        eq('aws_db_instance.this',engine='postgres',instance_class='db.t4g.small',multi_az=True,storage_encrypted=True,
           publicly_accessible=False,deletion_protection=True,skip_final_snapshot=False,backup_retention_period=7,
           manage_master_user_password=True,vpc_security_group_ids=[values['security_groups.database_security_group_id']])
        sub=obj['aws_db_subnet_group.this']['subnet_ids']
    elif unit=='cache':
        eq('aws_elasticache_replication_group.this',engine='valkey',node_type='cache.t4g.small',num_cache_clusters=2,
           multi_az_enabled=True,automatic_failover_enabled=True,transit_encryption_enabled=True,at_rest_encryption_enabled=True,
           snapshot_retention_limit=7,security_group_ids=[values['security_groups.redis_security_group_id']])
        sub=obj['aws_elasticache_subnet_group.this']['subnet_ids']
    else:
        eq('aws_efs_file_system.repositories',encrypted=True)
        eq('aws_s3_bucket.objects',force_destroy=False,bucket='gitea-prod-objects-047472448571-us-east-1')
        eq('aws_s3_bucket_public_access_block.objects',block_public_acls=True,block_public_policy=True,
           ignore_public_acls=True,restrict_public_buckets=True)
        require(obj['aws_s3_bucket_versioning.objects']['versioning_configuration'][0]['status']=='Enabled','Check versioning')
        for z,subnet in zip(AZ,values['network.application_subnet_ids']):
            eq('aws_efs_mount_target.this["'+z+'"]',subnet_id=subnet,security_groups=[values['security_groups.efs_security_group_id']])
        return expected
    require(sorted(sub)==sorted(values['network.database_subnet_ids']),'Wrong database subnets')
    return expected

def preflight():
    os.umask(0o077)
    require(run('git','rev-parse','--show-toplevel').strip()==str(ROOT),'Run from project root')
    who=aws('sts','get-caller-identity')
    require(who['Account']==ACCOUNT and not who['Arn'].endswith(':root'),'Wrong AWS account or root')
    require(not run('git','status','--porcelain','--','terragrunt'), 'Review pending changes in terragrunt; checks use HEAD only')
    print('Commit',run('git','rev-parse','--short','HEAD').strip(), '— temporary local plans only',flush=True)
    failed=[]
    def attempt(label,fn):
        try:
            result=fn()
            msg='PASS '+label+' '+str(result)
        except Exception as exc:
            failed.append(label)
            msg='CHECK '+label+': '+str(exc)
        print(msg,flush=True)

    def dev():
        data=json.loads(run('curl','-fsS','--max-time','12','https://git-dev.ovstack.dev/api/healthz'))
        require(data.get('status')=='pass' and all(data['checks'][k][0]['status']=='pass' for k in ('cache:ping','database:ping')),'Health check failed')
        return 'HTTPS, DB, cache'
    attempt('DEV',dev)
    def image():
        ami=aws('ssm','get-parameter','--name','/gitea/dev/release/ami')['Parameter']['Value']
        require(re.fullmatch('ami-[0-9a-f]{17}',ami),'Invalid AMI')
        i,=aws('ec2','describe-images','--owners','self','--image-ids',ami)['Images']
        t=tags(i)
        require(i['State']=='available' and not i['Public'] and i['Architecture']=='x86_64'
                and all(t.get(k)==v for k,v in [('Project','gitea'),('Purpose','GoldenAMI'),('Bootstrap','ansible-v1'),('ManagedBy','Packer')])
                and re.fullmatch('[a-f0-9]{40}',t.get('GitSHA','')) and t.get('GiteaVersion'),'Check release image metadata')
        return ami+' Gitea '+t['GiteaVersion']+' commit '+t['GitSHA'][:12]
    attempt('Release metadata',image)
    def rds():
        rows=aws('rds','describe-orderable-db-instance-options','--engine','postgres','--engine-version','17.12',
                 '--db-instance-class','db.t4g.small')['OrderableDBInstanceOptions']
        require(any(r['MultiAZCapable'] and r['StorageType']=='gp3' and r['SupportsStorageEncryption'] for r in rows),'Check engine and instance options')
        return 'Postgres 17.12 / db.t4g.small / Multi-AZ option'
    attempt('RDS catalog',rds)
    def cache():
        rows=aws('elasticache','describe-cache-engine-versions','--engine','valkey')['CacheEngineVersions']
        require(any(x['EngineVersion'].split('.')[:2]==['8','2'] for x in rows),'Check Valkey version')
        return 'Valkey 8.2'
    attempt('Cache catalog',cache)
    values=inventory()
    print('PASS PROD: VPC, six subnet mappings, two NATs, five groups, ingress + egress')

    with tempfile.TemporaryDirectory(prefix='gitea-check-') as name:
        base=workspace(Path(name),values)
        for unit in UNITS:
            def plan():
                dest=Path(name)/(unit+'.plan')
                def tg(*args):return run('terragrunt','run','--',*args,cwd=base/unit)
                tg('init','-input=false')
                tg('plan','-input=false','-refresh=false','-out='+str(dest))
                result=json.loads(tg('show','-json',str(dest)))
                return str(check(unit,result,values))+' planned creates; NOT deployed'
            attempt(unit,plan)
    print('Finished:', 'review '+', '.join(failed) if failed else 'all checks passed')
    return int(bool(failed))

if __name__=='__main__':
    try: sys.exit(preflight())
    except Exception as e:sys.exit('STOP: '+str(e))
