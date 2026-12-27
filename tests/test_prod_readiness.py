"""Offline regression tests. No AWS credentials, real state or network required."""
from pathlib import Path
import sys
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / 'ops'))
import prod_preflight as pf
import release_evidence as ev


def initial(resources):
    return {'resource_changes':[
        dict(address=addr, mode='managed', change=dict(actions=['create'],after=attrs))
        for addr,attrs in resources.items()]}


class PlanTests(unittest.TestCase):
    def setUp(self):
        self.values={'network.database_subnet_ids':['a','b'],
                     'security_groups.database_security_group_id':'db',
                     'security_groups.redis_security_group_id':'cache'}
        self.cache=dict(engine='valkey',node_type='cache.t4g.small',num_cache_clusters=2,
                        multi_az_enabled=True,automatic_failover_enabled=True,
                        transit_encryption_enabled=True,at_rest_encryption_enabled=True,
                        snapshot_retention_limit=7,security_group_ids=['cache'])
        self.plan=initial({'aws_elasticache_replication_group.this':self.cache,
                           'aws_elasticache_subnet_group.this':{'subnet_ids':['b','a']},
                           'aws_secretsmanager_secret.auth':{},'aws_secretsmanager_secret_version.auth':{}})

    def verify(self):
        return pf.check('cache',self.plan,self.values)

    def test_string_and_boolean_true(self):
        for v in ['true',True]:
            self.cache['at_rest_encryption_enabled']=v
            self.assertEqual(self.verify(),4)

    def test_reject_false_missing_and_ambiguous_types(self):
        for v in [None,False,'false','yes','True',1,0,'1','']:
            with self.subTest(value=v):
                self.cache['at_rest_encryption_enabled']=v
                with self.assertRaises(ValueError): self.verify()
        del self.cache['at_rest_encryption_enabled']
        with self.assertRaises(ValueError): self.verify()

    def test_no_general_coercion(self):
        self.cache['transit_encryption_enabled']='true'
        with self.assertRaises(ValueError): self.verify()

    def test_wrong_subnet(self):
        self.values['network.database_subnet_ids']=['a','c']
        with self.assertRaises(ValueError): self.verify()

    def test_wrong_group(self):
        self.cache['security_group_ids']=['db']
        with self.assertRaises(ValueError): self.verify()

    def test_no_partial_plans(self):
        self.plan['complete']=False
        with self.assertRaises(ValueError): self.verify()

    def test_replacement_and_removal_rejected(self):
        for a in [['delete','create'],['delete'],['update'],['no-op']]:
            self.plan['resource_changes'][0]['change']['actions']=a
            with self.assertRaises(ValueError): self.verify()

    def test_duplicate_address(self):
        self.plan['resource_changes'][-1]=self.plan['resource_changes'][0]
        with self.assertRaises(ValueError): self.verify()

    def test_import_rejected(self):
        self.plan['resource_changes'][1]['change']['importing']={'id':'existing'}
        with self.assertRaises(ValueError): self.verify()

    def test_postgres_protections(self):
        db=dict(engine='postgres',instance_class='db.t4g.small',multi_az=True,storage_encrypted=True,
                publicly_accessible=False,deletion_protection=True,skip_final_snapshot=False,
                backup_retention_period=7,manage_master_user_password=True,vpc_security_group_ids=['db'])
        plan=initial({'aws_db_instance.this':db,'aws_db_subnet_group.this':{'subnet_ids':['b','a']},
                      'aws_db_parameter_group.this':{}})
        self.assertEqual(pf.check('database',plan,self.values),3)
        for key in ['multi_az','storage_encrypted','publicly_accessible','deletion_protection',
                    'skip_final_snapshot','manage_master_user_password']:
            with patch.dict(db,{key:not db[key]}):
                with self.assertRaises(ValueError): pf.check('database',plan,self.values)


class FleetTests(unittest.TestCase):
    def setUp(self):
        self.group=dict(HealthCheckType='ELB',DesiredCapacity=1,
                        Instances=[dict(InstanceId='a',LifecycleState='InService',HealthStatus='Healthy')])
        self.node=dict(InstanceId='a',State={'Name':'running'},ImageId='golden',
                       MetadataOptions={'HttpTokens':'required'},IamInstanceProfile={'Id':'profile'})
        self.targets=[[dict(Target={'Id':'a'},TargetHealth={'State':'healthy'})]]

    def verify(self):
        return ev.fleet_check(self.group,[self.node],'golden',self.targets)

    def test_healthy(self):
        self.assertIn('healthy',self.verify())

    def test_wrong_ami_or_exposed_instance(self):
        for patch_fields in [{'ImageId':'other'},{'PublicIpAddress':'192.0.2.1'},
                             {'MetadataOptions':{'HttpTokens':'optional'}},{'IamInstanceProfile':None}]:
            with patch.dict(self.node,patch_fields):
                with self.assertRaises(ValueError): self.verify()

    def test_target_mismatch(self):
        self.targets[0][0]['Target']['Id']='b'
        with self.assertRaises(ValueError): self.verify()

    def test_capacity(self):
        self.group['DesiredCapacity']=2
        with self.assertRaises(ValueError): self.verify()

    def test_empty_alarm_inventory_is_not_green(self):
        with patch.object(ev,'aws',return_value={'MetricAlarms':[]}):
            with self.assertRaises(ValueError): ev.alarms()


if __name__=='__main__':
    unittest.main()
