"""Host updater no-op and pre-mutation rejection contracts."""
import builtins,contextlib,io,json,os,pathlib,tempfile,types,unittest
from unittest.mock import patch
ROOT=pathlib.Path(__file__).resolve().parents[1]
source=(ROOT/'update.sh').read_text().split("<<'NYXGUARD_HOST_UPGRADE_PY'\n",1)[1].split('\nNYXGUARD_HOST_UPGRADE_PY',1)[0]
runner={'__name__':'fixture','__file__':str(ROOT/'update.sh')}
exec(compile(source,str(ROOT/'update.sh'),'exec'),runner)

class HostFixture(unittest.TestCase):
 def setUp(self):
  self.directory=tempfile.TemporaryDirectory();self.addCleanup(self.directory.cleanup)
  self.files=[];self.addCleanup(lambda:[file.close() for file in self.files])
  self.root=pathlib.Path(self.directory.name)
  for name,body in (('.env','FIXTURE=1\n'),('docker-compose.yml','{"services":{}}'),('vault.key','fixture-key')):
   (self.root/name).write_text(body)
  self.original={name:(self.root/name).read_bytes() for name in ('.env','docker-compose.yml','vault.key')}
  self.current='5.0.0';self.calls=[]
  self.target=None;self.unqualified_image=False
  for name in ('database','data','certificates'):(self.root/name).mkdir()
  self.services={'db':{'Id':'db','Image':'fixture-db-image','Mounts':[{'Destination':'/var/lib/mysql','Type':'volume','Source':str(self.root/'database'),'Name':'fixture_database'}]},
   'nyxguard-manager':{'Id':'nyxguard-manager','Image':runner['CORRECTED_600_IMAGE'],'Mounts':[
    {'Destination':'/data','Type':'volume','Source':str(self.root/'data'),'Name':'fixture_data'},
    {'Destination':'/etc/letsencrypt','Type':'volume','Source':str(self.root/'certificates'),'Name':'fixture_certificates'},
    {'Destination':'/run/nyxguard-licensing/vault.key','Type':'bind','Source':str(self.root/'vault.key')} ]}}
 def docker(self,*args,**kw):
  self.calls.append(args)
  if args==('ps','-aq'):return 'db\nnyxguard-manager\n'
  reference='nyxmael/nyxguardmanager:'+self.target
  if self.target=='6.0.0':reference+='@'+runner['CORRECTED_600_IMAGE']
  if args==('pull',reference):return ''
  accepted=runner['CORRECTED_600_IMAGE'] if self.target=='6.0.0' and not self.unqualified_image else 'sha256:'+'1'*64
  image_id=accepted if self.target=='6.0.0' and not self.unqualified_image else 'fixture-target-image'
  if args==('image','inspect',reference):
   return json.dumps([{'Id':image_id,'RepoDigests':['nyxmael/nyxguardmanager@'+accepted],
    'Config':{'Labels':{'org.opencontainers.image.version':self.target}}}])
  if args[:7]==('run','--rm','--network','none','--entrypoint','node',image_id):
   if 'internal/release-policy.json' in args[-1]:
    return json.dumps({'version':self.target,'sources':{self.current:1},'majorUpgradeSources':[]})
   if args[-1].startswith('if(require("/app/package.json").version'):return ''
  self.fail('Unexpected Docker operation before safe rejection: '+args[0])
 def open_file(self,*args,**kw):
  file=builtins.open(*args,**kw);self.files.append(file);return file
 def run_command(self,target,disk_free=0,repair='0'):
  self.target=target
  fake_disk=types.SimpleNamespace(disk_usage=lambda location:types.SimpleNamespace(free=disk_free))
  def run(args,**kw):
   self.assertEqual(args[:2],['du','-sb']);return '1024 fixture\n'
  with patch.dict(os.environ,{'DOCKER_CONTEXT':'default','FORCE_TAG':target,'NYXGUARD_REPAIR_VPN':repair},clear=True),patch.object(os,'geteuid',return_value=0),patch.dict(runner,
   ROOT=self.root,STATE=self.root/'.upgrade',DIAGNOSTIC=None,
   config=lambda:{'services':self.services},cid=lambda service,**kw:service,
   version=lambda service:self.current,latest=lambda:self.fail('Unexpected network latest lookup'),
   health=lambda *args,**kw:None,inspect=lambda service,**kw:self.services[service],
   snapshot=lambda *args,**kw:{'migrations':['fixture.js'],'tableEngines':{},'innodbAvailable':True},
   docker=self.docker,run=run,shutil=fake_disk,open=self.open_file),contextlib.redirect_stdout(io.StringIO()) as output:
   try:runner['main']()
   finally:
    for file in self.files:file.close()
    self.files.clear()
  return output.getvalue()
 def assert_installation_retained(self):
  for name,body in self.original.items():self.assertEqual((self.root/name).read_bytes(),body)
  self.assertFalse((self.root/'.upgrade/pending.json').exists())
  self.assertFalse(list((self.root/'.upgrade').glob('backup-*')))

class PullStream(unittest.TestCase):
 def test_engine_reports_only_byte_counters(self):
  events=[]
  stream=io.BytesIO(b'{"id":"abcdef","status":"Extracting","progressDetail":{"current":17,"units":"seconds"}}\n{"status":"Status: complete"}\n')
  with patch.dict(runner,report=lambda stage,**data:events.append((stage,data))):
   runner['read_layers'](stream)
   self.assertEqual(events[-1][0],'Downloaded')
   self.assertEqual(events[-1][1]['extracted'],0)
   self.assertEqual(events[-1][1]['received'],0)
   with self.assertRaisesRegex(RuntimeError,'Download interrupted'):
    runner['read_layers'](io.BytesIO(b'{"status":"Pulling"}\n'))
   with self.assertRaisesRegex(RuntimeError,'^Download failed$'):
    runner['read_layers'](io.BytesIO(b'{"error":"private registry details"}\n'))

class Containment(HostFixture):
 def test_supported_current_versions_are_noop(self):
  for version in ('5.0.0','5.0.3','5.0.10','5.0.11'):
   with self.subTest(version=version):
    self.current=version
    self.assertIn('Already current',self.run_command(version));self.assert_installation_retained()
  self.assertEqual(self.calls,[])
 def test_exact_current_image_is_noop(self):
  self.current='6.0.0'
  self.assertIn('Already running the corrected Manager',self.run_command('6.0.0'))
  self.assert_installation_retained();self.assertEqual(self.calls,[])
 def test_unknown_same_version_image_cannot_mutate_application(self):
  self.current='6.0.0'
  self.services['nyxguard-manager']['Image']='sha256:'+'1'*64
  with self.assertRaisesRegex(RuntimeError,'outside the verified refresh scope'):
   self.run_command('6.0.0')
  self.assert_installation_retained();self.assertEqual(self.calls,[])
 def test_monitor_expiration_requires_matching_system_archive(self):
  before={'monitorExpiry':{'at':2000,'rules':{'52':{'expires':3000,'created':1000,'digest':'fixture'}}}}
  after={'tableEngines':{'nyxguard_ip_rule':'InnoDB','audit_log':'InnoDB'},
         'monitorExpiryAudit':[{'id':'52','at':3000,'created':1000}]}
  check=runner['verified_monitor_expirations']
  self.assertEqual(check(before,after,{'fieldDigests':{}}),{'52':'fixture'})
  self.assertEqual(check(before,after,{'fieldDigests':{'52':['different']}}),{})
  for event in ({'id':'52','at':2999,'created':1000},{'id':'52','at':3000,'created':999},
                {'id':'53','at':3000,'created':1000}):
   with self.subTest(event=event):
    self.assertEqual(check(before,dict(after,monitorExpiryAudit=[event]),{'fieldDigests':{}}),{})
 def test_invalid_target_cannot_mutate_application(self):
  with self.assertRaisesRegex(RuntimeError,'version is invalid'):self.run_command('5.0.bad')
  self.assert_installation_retained();self.assertEqual(self.calls,[])
 def test_backward_target_cannot_mutate_application(self):
  self.current='5.0.10'
  with self.assertRaisesRegex(RuntimeError,'Only forward upgrades'):self.run_command('5.0.9')
  self.assert_installation_retained()
  self.assertEqual(self.calls,[])
 def test_unqualified_major_target_cannot_mutate_application(self):
  self.current='5.0.10'
  with self.assertRaisesRegex(RuntimeError,'Cross-major upgrade source is absent'):
   self.run_command('6.0.0')
  self.assert_installation_retained()
  self.assertEqual([call[0] for call in self.calls],['pull','image','run','run'])
 def test_different_image_under_the_same_version_cannot_mutate_application(self):
  self.unqualified_image=True
  with self.assertRaisesRegex(RuntimeError,'The verified corrected 6.0.0 image is unavailable'):
   self.run_command('6.0.0')
  self.assert_installation_retained()
  self.assertEqual([call[0] for call in self.calls],['pull','image'])
 def test_insufficient_disk_rejects_before_stopping_or_backup(self):
  with self.assertRaisesRegex(RuntimeError,'Insufficient disk space'):self.run_command('5.0.11')
  self.assert_installation_retained()
  self.assertEqual([call[0] for call in self.calls],['pull','image','run','run','ps'])

if __name__=='__main__':unittest.main()
