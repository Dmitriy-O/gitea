"""Run locally with psycopg 3 on a trusted Mac; never on an app instance."""
from pathlib import Path
import json, re, subprocess, sys, tempfile, urllib.request
import psycopg
from psycopg import sql

def aws(*args):
    return json.loads(subprocess.check_output(
        ['aws','--region','us-east-1','--output','json','--no-cli-pager',*args]))
def check(condition,msg):
    if not condition: raise SystemExit(msg)
def get(arn):
    return json.loads(aws('secretsmanager','get-secret-value','--secret-id',arn)['SecretString'])

def main():
    check(aws('sts','get-caller-identity')['Account']=='047472448571','Wrong AWS account')
    db=aws('rds','describe-db-instances','--db-instance-identifier','gitea-dev-postgres')['DBInstances'][0]
    check(db['DBName']=='gitea' and db['MasterUsername']=='gitea_admin' and not db['PubliclyAccessible'],'Unexpected RDS')
    host=db['Endpoint']['Address']
    check(host.endswith('.us-east-1.rds.amazonaws.com'),'Wrong region')
    app_arn=sys.argv[1]
    check(re.fullmatch(r'arn:aws:secretsmanager:us-east-1:047472448571:secret:gitea/dev/app/database-[a-zA-Z0-9-]+',app_arn),'Unexpected app secret ARN')
    with tempfile.TemporaryDirectory() as d:
        ca=Path(d)/'rds.pem'
        urllib.request.urlretrieve('https://truststore.pki.rds.amazonaws.com/us-east-1/us-east-1-bundle.pem',ca)
        def connect(account):
            return psycopg.connect(host=host,hostaddr='127.0.0.1',port=15432,
                dbname='gitea',user=account['username'],password=account['password'],
                connect_timeout=10,sslmode='verify-full',sslrootcert=str(ca),gssencmode='disable')
        app=get(app_arn)
        check(app['username']=='gitea_app' and re.fullmatch('[a-zA-Z0-9]{48}',app['password']),'Bad app credentials')
        admin=get(db['MasterUserSecret']['SecretArn'])
        check(admin['username']=='gitea_admin','Wrong admin user')
        with connect(admin) as dbconn:
            cur=dbconn.cursor()
            cur.execute("SET LOCAL lock_timeout='10s'")
            cur.execute("SELECT rolsuper,rolcreatedb,rolcreaterole,rolreplication,rolbypassrls,rolcanlogin,oid FROM pg_roles WHERE rolname='gitea_app'")
            role=cur.fetchone()
            if role:
                check(not any(role[:5]) and role[5],'Existing role has unexpected attributes')
                cur.execute("SELECT 1 FROM pg_auth_members WHERE member=%s",(role[6],))
                check(not cur.fetchone(),'Unexpected membership: review manually')
                cur.execute("SELECT 1 FROM pg_namespace WHERE nspname='gitea_app' AND nspowner=(SELECT oid FROM pg_roles WHERE rolname=current_user)")
                check(cur.fetchone(),'Existing schema not recognized. Review manually.')
            else:
                verifier=dbconn.pgconn.encrypt_password(app['password'].encode(), b'gitea_app', b'scram-sha-256').decode()
                cur.execute(sql.SQL("CREATE ROLE gitea_app LOGIN PASSWORD {}").format(sql.Literal(verifier)))
                cur.execute("CREATE SCHEMA gitea_app")
            cur.execute("GRANT CONNECT ON DATABASE gitea TO gitea_app")
            cur.execute("GRANT USAGE, CREATE ON SCHEMA gitea_app TO gitea_app")
        with connect(app) as conn:
            cur=conn.cursor()
            cur.execute("SELECT current_user, ssl FROM pg_stat_ssl WHERE pid=pg_backend_pid()")
            check(cur.fetchone()==('gitea_app',True),'TLS or role check failed')
            cur.execute('CREATE TABLE gitea_app.bootstrap_probe_rollback (n integer)')
            cur.execute('INSERT INTO gitea_app.bootstrap_probe_rollback VALUES (1)')
            conn.rollback()
        print('OK: gitea_app, TLS verify-full, CREATE + INSERT + ROLLBACK')
if __name__=='__main__':
    try: main()
    except Exception as err:
        sys.exit('DB init failed: '+type(err).__name__+' SQLSTATE='+str(getattr(err,'sqlstate',None))+'; verify tunnel, credentials, permissions. No secret output.')
