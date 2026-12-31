#!/usr/bin/env bash
# Root: curl -fsSL https://raw.githubusercontent.com/NyxCloudRO/NyxGuardManager/main/update.sh | bash
# Sudo: curl -fsSL https://raw.githubusercontent.com/NyxCloudRO/NyxGuardManager/main/update.sh | sudo bash
set -euo pipefail
[[ $EUID -eq 0 ]] || { echo 'ERROR: Run as root or pipe to sudo bash.' >&2; exit 1; }
command -v python3 >/dev/null || { echo 'ERROR: python3 is required. Install it with apt-get install python3.' >&2; exit 1; }
runner=$(mktemp)
trap 'rm -f "$runner"' EXIT
chmod 700 "$runner"
cat >"$runner" <<'NYXGUARD_HOST_UPGRADE_PY'
#!/usr/bin/env python3
"""A single host process: verified cold backup, Compose app replacement, recovery."""
import collections,contextlib,fcntl,hashlib,json,os,pathlib,re,shlex,shutil,signal,subprocess,sys,tempfile,threading,time,urllib.request,uuid
_saved=pathlib.Path(__file__).resolve().parent
ROOT=pathlib.Path(os.environ.get('INSTALL_DIR',str(_saved.parent) if _saved.name=='.upgrade' else '/opt/nyxguardmanager'))
STATE=ROOT/'.upgrade'
WITHDRAWN_600_IMAGE='sha256:f24ac17510ef07b1f54ff79c5ff904acd7e9700ce69517913f42826c12a8008f'
PREVIOUS_600_IMAGE='sha256:9fab2228953aec83cefdf19f23207b42cc8d1138affabcba33f58419ebaaa6e0'
LAST_OFFICIAL_600_IMAGE='sha256:9e15604b742eb09f8cf1b6164b8f710e6e42da9f805c030664cfb8eccafe3e0e'
CORRECTED_600_IMAGE='sha256:9938a285615659d09b72e0d17f4e02ae92d9d74978d0f701c64a35df8b11ef76'
ACCEPTED_601_IMAGE='sha256:6768e53dcc64216d477ec601c62cafce2d932f9124aa4429cae617090f849a3b'
ACCEPTED_602_IMAGE='sha256:4190f52e117484a43b2c12d17007a1ae0be611a4ebdf12d4f60c7b50bf67b78f'
ACCEPTED_603_IMAGE='sha256:fda668139057fb7eb7b9dc9a572cd406f6c67296016d9dec8eab518c29e340cc'
ACCEPTED_604_IMAGE='sha256:27fa28d0598f956ee69018d51fffda7aa43ae2602db9f6b17ac4e1f03a3c4e12'
ACCEPTED_605_IMAGE='sha256:75270edd5eaf846fbc4614cb4cd352434e1c2607b6bdfba5e25f504a316b7f99'
ACCEPTED_607_IMAGE='sha256:7c05f46b8f82029a052c93beff0e1b20ee307e5cf3321e3c7f7f9fc769f0e393'
ACCEPTED_608_IMAGE='sha256:4f62d91a693e463e282105ab69cf52d73bc462d99d63a92c9fef8b71a10ad8f3'
ACCEPTED_606_IMAGE='sha256:4bb636e1f89451cd8664567fc2d76342e6cc182c504e9e7c48851d3e7b12b92b'

STARTED=time.monotonic()
OPERATION='Preflight'
DIAGNOSTIC=None
HEARTBEAT_SECONDS=15

def diagnostic(event,**fields):
 if DIAGNOSTIC is None:return
 # Callers supply reviewed stage/status fields, never command arguments, SQL,
 # container logs, environment variables or application configuration.
 record={'elapsedSeconds':round(time.monotonic()-STARTED,1),'event':event,'operation':OPERATION,**fields}
 with open(DIAGNOSTIC,'a') as f:f.write(json.dumps(record)+'\n');f.flush();os.fsync(f.fileno())
def failure_reason(error):
 if isinstance(error,RuntimeError):return str(error)[:512]
 if isinstance(error,subprocess.TimeoutExpired):return 'Command exceeded '+str(error.timeout)+' seconds'
 if isinstance(error,OSError):return type(error).__name__+' errno '+str(error.errno)
 return type(error).__name__
# The runner is the sole event producer. A private inherited pipe avoids
# interpreting registry, compose or container stdout as trusted job events.
import concurrent.futures, http.client, socket, urllib.parse
EVENT_FD=int(os.environ.get('NYX_EVENT_FD','-1'))
ACTIVE_STEP=''
STEP_AT=0
WATCH=None
WATCH_NAME=None
WATCH_INPUT=None
ACTIVITY={}
def report(step,**metrics):
 global ACTIVE_STEP,STEP_AT,ACTIVITY,EVENT_FD
 now=int(time.time())
 if step!=ACTIVE_STEP:
  STEP_AT=now
  ACTIVE_STEP=step
  ACTIVITY={}
 ACTIVITY.update(metrics)
 event=dict(step=step,since=STEP_AT,at=now,**ACTIVITY)
 line=json.dumps(event,separators=(',',':'))+'\n'
 if EVENT_FD>=0:
  try:os.write(EVENT_FD,line.encode())
  except OSError:EVENT_FD=-1
 if WATCH and WATCH.poll() is None:
  try:os.write(WATCH.stdin.fileno(),line.encode())
  except OSError:pass
 diagnostic('progress',**event)
 print('[%ds] %s %s'%(time.monotonic()-STARTED,step,' '.join('%s=%s'%x for x in ACTIVITY.items())),flush=True)

def prepare_watch(manager):
 global WATCH_INPUT
 if 'NYX_WATCH' not in os.environ:return
 try:
  client=json.loads(os.environ['NYX_WATCH'])
  bindings=manager['HostConfig']['PortBindings']['8443/tcp']
  if len(bindings)!=1:raise ValueError()
  port=bindings[0]['HostPort']
  addr=bindings[0]['HostIp']
  network=manager['HostConfig']['NetworkMode']
  if not port.isdecimal() or network not in manager['NetworkSettings']['Networks'] or network in ('host','none'):raise ValueError()
  if addr:
   import ipaddress
   ip=ipaddress.ip_address(addr)
   addr=('['+str(ip)+']' if ip.version==6 else str(ip))+':'
  # No persistent volume, Docker socket or installation environment in the reader.
  def pem(ext):
   return docker('exec','-u','0',manager['Id'],'cat','/data/custom_ssl/admin.'+ext,capture=True)
  WATCH_INPUT=(network,addr+port+':8443',manager['Image'],json.dumps(dict(client,cert=pem('crt'),key=pem('key'))))
 except Exception:report('Watch unavailable')

def open_watch():
 global WATCH,WATCH_NAME,WATCH_INPUT
 if not WATCH_INPUT or WATCH:return
 network,binding,image,data=WATCH_INPUT
 WATCH_NAME='nyx-status-'+uuid.uuid4().hex
 try:
  WATCH=subprocess.Popen(['docker','run','--rm','-i','--name',WATCH_NAME,'--network',network,'-p',binding,
   '--user','1000:1000','--cap-drop=ALL','--security-opt=no-new-privileges','--read-only','--no-healthcheck',
   '--memory=128m','--pids-limit=48','--entrypoint','node',image,'/app/internal/maintenance.mjs'],
   stdin=subprocess.PIPE,stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL)
  WATCH.stdin.write((data+'\n').encode());WATCH.stdin.flush()
  os.set_blocking(WATCH.stdin.fileno(),False)
 except OSError:report('Watch unavailable')

def close_watch():
 global WATCH
 if not WATCH:return
 proc,WATCH=WATCH,None
 try:
  proc.stdin.close()
  if proc.wait(timeout=4)!=0:report('Watch unavailable')
 except (OSError,subprocess.TimeoutExpired):
  docker('rm','-f',WATCH_NAME,capture=True,timeout=12)
  proc.wait(timeout=5)

class Engine(http.client.HTTPConnection):
 def connect(self):
  self.sock=socket.socket(socket.AF_UNIX)
  self.sock.settimeout(self.timeout)
  self.sock.connect('/var/run/docker.sock')

def pull_release(ref):
 # Standard local Docker Engine pull stream. Never count image full_size
 # as a network transfer total, or expose registry strings to the browser.
 if not re.fullmatch(r'nyxmael/nyxguardmanager:[0-9.]+(?:@sha256:[0-9a-f]{64})?',ref):raise RuntimeError('Invalid release identity')
 if os.environ.get('DOCKER_HOST') or os.environ.get('DOCKER_CONTEXT'):
  report('Download')
  docker('pull',ref);return
 name,tag=ref.split(':',1)
 if '@' in tag:tag=tag.split('@')[1]
 conn=Engine('localhost',timeout=120)
 report('Download')
 try:
  conn.request('POST','/v1.44/images/create?'+urllib.parse.urlencode(dict(fromImage=name,tag=tag)),body=b'')
  response=conn.getresponse()
  if response.status!=200:raise RuntimeError('Download failed')
  read_layers(response)
 except (OSError,http.client.HTTPException,ValueError) as error:
  raise RuntimeError('Download interrupted') from error
 finally:conn.close()

def read_layers(stream):
 transferred=set();hit=False;layers={};cached=set();complete=set();extracted={};last=time.monotonic();previous=0
 start=last;seen=False
 while True:
  line=stream.readline(65537)
  if not line:break
  if len(line)>65536:raise RuntimeError('Invalid download response')
  item=json.loads(line)
  if 'error' in item or 'errorDetail' in item:raise RuntimeError('Download failed')
  status=item.get('status','');key=item.get('id','')
  if status.startswith('Status:'):seen=True;hit='up to date' in status
  if not re.fullmatch('[a-f0-9]{6,64}',key):continue
  if len(layers)>4096:raise RuntimeError('Unexpected layer count')
  detail=item.get('progressDetail') or {}
  current=int(detail.get('current',0));total=int(detail.get('total',0))
  layers.setdefault(key,0)
  if status=='Already exists':cached.add(key)
  if status=='Download complete':transferred.add(key)
  if detail.get('units') not in (None,'B','bytes'):current=total=0
  if status=='Downloading':layers[key]=current
  if status.startswith('Retrying'):report('Retry download');layers[key]=0
  if status=='Extracting':extracted[key]=current
  if status in ('Pull complete','Already exists'):complete.add(key)
  t=time.monotonic()
  if t-start>3600:raise RuntimeError('Download timeout')
  if t-last>=1:
   count=sum(layers.values())
   report('Download',received=count,transferred=len(transferred),layers=len(layers),cached=len(cached),finished=len(complete),
          rate=max(0,int((count-previous)/(t-last))),extracted=sum(extracted.values()),
          layer=current,layerSize=total,extracting=status=='Extracting')
   previous=count;last=t
 if not seen:raise RuntimeError('Download interrupted')
 report('Downloaded',received=sum(layers.values()),transferred=len(transferred),hit=hit,layers=len(layers),cached=len(cached),finished=len(complete),extracted=sum(extracted.values()))

def tar_position(pid,archive):
 try:
  for fd in pathlib.Path('/proc',str(pid),'fd').iterdir():
   if os.readlink(fd)==str(archive):
    return int((fd.parent.parent/'fdinfo'/fd.name).read_text().split()[1])
 except (OSError,ValueError,IndexError):pass
 return 0

def verified_archive(archive,source,index,count,resource):
 info=dict(volume=index,volumes=count,resource=resource)
 report('Archive',**info)
 run(['tar','--xattrs','--acls','--numeric-owner','-cpf',str(archive),'-C',source,'.'],meter=archive)
 size=archive.stat().st_size
 info.update(size=size)
 # Hash immutable, closed bytes alongside extraction. Both comparisons still
 # run against a quiescent source and a freshly extracted directory.
 with tempfile.TemporaryDirectory(dir=STATE) as dest, concurrent.futures.ThreadPoolExecutor(max_workers=1) as pool:
  report('Extract backup',**info)
  checksum=pool.submit(sha,archive)
  run(['tar','--xattrs','--acls','--numeric-owner','-xpf',str(archive),'-C',dest],meter=archive)
  report('Checksum',**info)
  digest=checksum.result()
  for step,path in [('Compare copy',dest),('Compare source',source)]:
   report(step,**info)
   run(['tar','--compare','--numeric-owner','-f',str(archive),'-C',path],capture=True,meter=archive)
  report('Archive verified',**info)
  return digest


def log(s):
 print('['+str(int(time.monotonic()-STARTED))+'s] '+s,flush=True)
 diagnostic('message',message=s)
def stage(name):
 global OPERATION
 OPERATION=name;log(name)
 for prefix,step in [('Preflight and','Preflight'),('Release identity','Artifact verified'),('Readiness:','Readiness'),('Recovery point','Backup verified'),('Release:','Installing'),('Acceptance:','Validate data'),('Rollback: checking','Check rollback'),('Rollback: verifying','Check recovery'),('Rollback: restoring persistent','Restore data'),('Rollback:','Restoring')]:
  if name.startswith(prefix):report(step);break
def run(args,*,capture=False,input=None,timeout=900,meter=None):
 started=time.monotonic();done=threading.Event();output=[];errors=[]
 last_position=0;last_io=started
 # One communicate call owns the pipes and input throughout heartbeat waits.
 # A separate session lets cancellation also stop descendants holding pipes open.
 process=subprocess.Popen(args,stdin=subprocess.PIPE if input is not None else None,text=True,stdout=subprocess.PIPE if capture else None,stderr=subprocess.PIPE if capture else None,start_new_session=True)
 def communicate():
  try:output.append(process.communicate(input=input))
  except BaseException as error:errors.append(error)
  finally:done.set()
 worker=threading.Thread(target=communicate,daemon=True)
 try:
  worker.start()
  while True:
   remaining=(1800-(time.monotonic()-last_io)) if meter else timeout-(time.monotonic()-started)
   if remaining<=0:raise subprocess.TimeoutExpired(args,1800 if meter else timeout)
   if done.wait(min(2 if meter else HEARTBEAT_SECONDS,remaining)):break
   if meter:
    position=tar_position(process.pid,meter)
    if position>last_position:
     last_position=position;last_io=time.monotonic()
     report(ACTIVE_STEP,position=position)
    continue
   log(OPERATION+' remains active; operation elapsed '+str(int(time.monotonic()-started))+'s.')
  if errors:raise errors[0]
 except BaseException:
  try:os.killpg(process.pid,signal.SIGKILL)
  except ProcessLookupError:pass
  process.wait(timeout=10)
  if worker.ident is not None:worker.join(timeout=10)
  raise
 worker.join()
 if process.returncode:raise RuntimeError('Command failed: '+pathlib.Path(args[0]).name+' (exit '+str(process.returncode)+')')
 return output[0][0] if capture else ''
def docker(*args,**kw): return run(['docker',*args],**kw)
def inspect(cid,timeout=900): return json.loads(docker('inspect',cid,capture=True,timeout=timeout))[0]
def atom(path,value):
 path=pathlib.Path(path);tmp=path.with_name(path.name+'.tmp')
 with open(tmp,'w') as f:
  os.chmod(tmp,0o600);f.write(value);f.flush();os.fsync(f.fileno())
 os.replace(tmp,path)
 fd=os.open(path.parent,os.O_DIRECTORY);os.fsync(fd);os.close(fd)
def save(m):
 atom(STATE/'pending.json',json.dumps(m))
 # The durable backup must retain engine-transition identities for later explicit restoration.
 if m.get('hashes') and m.get('backup') and (pathlib.Path(m['backup'])/'manifest.json').exists():
  atom(pathlib.Path(m['backup'])/'manifest.json',json.dumps(m))
def semver(v):
 if not re.fullmatch(r'[0-9]+\.[0-9]+\.[0-9]+',v): raise RuntimeError('Release version is invalid')
 return tuple(map(int,v.split('.')))
def sha(p):
 h=hashlib.sha256()
 with open(p,'rb') as f:
  for b in iter(lambda:f.read(1024*1024),b''): h.update(b)
 return h.hexdigest()
def compose(*args,capture=False,timeout=900):
 files=['-f',str(ROOT/'docker-compose.yml')]
 if (ROOT/'docker-compose.vpn.yml').exists():files+=['-f',str(ROOT/'docker-compose.vpn.yml')]
 return docker('compose','--project-directory',str(ROOT),'--env-file',str(ROOT/'.env'),*files,*args,capture=capture,timeout=timeout)
def config(): return json.loads(compose('config','--format','json',capture=True))
def cid(service,timeout=900):
 s=compose('ps','-aq',service,capture=True,timeout=timeout).strip().splitlines()
 if len(s)!=1:raise RuntimeError('Exactly one installed '+service+' container is required')
 return s[0]
def configure_traffic_engine(new,policy,baseline,database):
 # Target-declared prerequisite only. Preserve the database image, mounts and credentials.
 if policy.get('database',{}).get('trafficEngine')!='InnoDB':return False
 if baseline.get('innodbAvailable') is True:return False
 service=new['services']['db']
 command=service.get('command') or database.get('Config',{}).get('Cmd') or []
 if isinstance(command,str):command=shlex.split(command)
 if not isinstance(command,list) or not all(isinstance(v,str)for v in command):raise RuntimeError('Unsupported database command')
 service['command']=[*command,'--skip-innodb=0','--innodb=ON','--innodb-flush-log-at-trx-commit=1']
 service['image']=database['Image']
 return True

def verify_database_identity(m,rollback=False):
 current=inspect(cid('db'))
 expected=m.get('rollback_database_id') if rollback else m.get('database_active_id')
 if not m.get('database_reconfigured'):
  if current['Id']!=m['database_id']:raise RuntimeError('Database container identity changed')
 else:
  if expected and current['Id']!=expected:raise RuntimeError('Database container changed after the controlled engine transition')
  image=m['database_image'] if rollback else m.get('database_active_image',m['database_image'])
  if current['Image']!=image:raise RuntimeError('Database image differs from the verified transition')
  mounts=sorted((x['Type'],x['Source'],x['Destination'],x.get('RW',False))for x in current['Mounts'])
  if mounts!=[tuple(x)for x in m['database_mounts']]:raise RuntimeError('Database mounts changed during engine transition')

def version(c):
 v=docker('exec',c,'node','-e','console.log(require("/app/package.json").version)',capture=True).strip();semver(v);return v

STARTUP_STATUS=r'''
try {const s=require('/app/internal/startup-status-reader.cjs')();
const phases=['startup','migration-schema','migration-start','migration-finished','migration-schema-counted','migration-schema-columns','migration-schema-category-index','migration-schema-actor-index','migration-schema-action-index','migration-audit','migration-rules','migration-history','migration-event-center','migration-event-center-columns','migration-event-center-noise-index','migration-event-center-time-index','migration-history-index','migration-complete','setup','configuration','schema','nginx','ip-ranges','ready','failed'];
console.log(JSON.stringify({phase:phases.includes(s.phase)?s.phase:'initialization',units:Number.isSafeInteger(s.units)&&s.units>=0?s.units:0,total:Number.isSafeInteger(s.total)&&s.total>=0?s.total:0,complete:s.complete===true,failed:s.failed===true,attempt:typeof s.attempt==='string'?s.attempt:null,migration:typeof s.migration==='string'&&/^[A-Za-z0-9_.-]+$/.test(s.migration)?s.migration:null,migrationStatus:['running','complete','failed'].includes(s.migrationStatus)?s.migrationStatus:null}));
} catch {console.log('null');}
'''
def readiness_budget(policy,total):
 required=['startupIdleMs','migrationIdleMs','workUnitBudgetMs','fixedBudgetMs','maximumBudgetMs']
 if any(type(policy.get(k)) is not int or policy[k]<=0 for k in required):raise RuntimeError('Target readiness policy is invalid')
 if policy['maximumBudgetMs']>1800000 or policy['fixedBudgetMs']>policy['maximumBudgetMs']:raise RuntimeError('Target readiness policy exceeds the bounded startup limit')
 if type(total) is not int or total<0:raise RuntimeError('Target startup work inventory is invalid')
 # Docker health scheduling gets a fixed grace period. Completed work determines
 # the budget; heartbeats never extend the maximum or idle deadlines.
 return min(policy['maximumBudgetMs']+60000,max(300000,policy['fixedBudgetMs']+total*policy['workUnitBudgetMs']+60000))

def resume_vpn():
 if (STATE/'pending.json').exists():raise RuntimeError('Recover the interrupted upgrade before Agent recovery')
 if 'vpn-client-agent' not in config()['services']:raise RuntimeError('No VPN service configured. No service activated.')
 manager=cid('nyxguard-manager')
 health({'services':['db','nyxguard-manager']})
 c=inspect(cid('vpn-client-agent')); peer=inspect(manager)
 if c['HostConfig']['NetworkMode']!='container:'+peer['Id']:
  raise RuntimeError('vpn-client-agent refers to a different Manager. Review the replacement and use Compose to recreate the provisioned Agent.')
 if not pathlib.Path('/dev/net/tun').exists():raise RuntimeError('vpn-client-agent requires usable TUN')
 state=c['State'];status=state['Status']
 if status in ('exited','created'):
  log('Explicitly starting the existing vpn-client-agent')
  docker('start',c['Id'])
 elif status=='running':
  if vpn_netns(peer)!=vpn_netns(c):
   log('Rejoining the restarted Manager namespace once')
   docker('restart',c['Id'])
  elif state.get('Health',{}).get('Status')=='unhealthy':
   raise RuntimeError('vpn-client-agent unhealthy. Inspect TUN and health logs before a manual restart.')
 else:raise RuntimeError('vpn-client-agent '+status+'. Review lifecycle state before recovery.')
 health({'services':['db','nyxguard-manager','vpn-client-agent']})
 (STATE/'vpn-admin-stop').unlink(missing_ok=True)
 log('VPN Agent verified. No upgrade performed.')

def vpn_netns(c):
 return pathlib.Path('/proc',str(c['State']['Pid']),'ns/net').stat().st_ino

def vpn_preflight(agent,manager):
 ids=agent.split()
 if len(ids)!=1:raise RuntimeError('vpn-client-agent identity ambiguous. Inspect Compose replicas before upgrading.')
 c=inspect(ids[0]);state=c['State'];status=state['Status']
 health_status=state.get('Health',{}).get('Status','unknown')
 diagnostic('vpn-preflight',state=status,health=health_status,exitCode=state.get('ExitCode'))
 if status in ('exited','created','dead','paused','removing'):
  action='Review the container before repair.'
  if status in ('exited','created'):
   action='If intended to run, verify Manager health and TUN, then run the same updater with --resume-vpn-agent only. Verify health and retry. For permanent disablement remove the stopped Agent service container only after disabling its startup.'
  raise RuntimeError('vpn-client-agent '+status+' (exit '+str(state.get('ExitCode','unknown'))+'). Cannot verify a required installed service. Stop intent unknown. '+action)
 if health_status=='unhealthy' or (status=='restarting' and c.get('RestartCount',0)>=3):
  raise RuntimeError('vpn-client-agent '+status+'/'+health_status+'. Upgrade blocked. Inspect Agent health, TUN and Manager namespace, correct the fault and retry.')
 if c['HostConfig']['NetworkMode']!='container:'+inspect(manager)['Id']:
  raise RuntimeError('vpn-client-agent namespace mismatch. Review Manager replacement and recreate the Agent against the current Manager before retrying.')

def vpn_namespace(manager,agent):
 if agent['HostConfig']['NetworkMode']!='container:'+manager['Id'] or vpn_netns(agent)!=vpn_netns(manager):
  raise RuntimeError('vpn-client-agent network namespace is stale. Run the updater with --resume-vpn-agent only to rejoin a restarted Manager. Review replacements separately.')
def health(m,readiness=None):
 configured=os.environ.get('NYXGUARD_READINESS_TIMEOUT_SECONDS')
 if configured is not None and (not configured.isdigit() or not 1<=int(configured)<=1800):
  raise RuntimeError('NYXGUARD_READINESS_TIMEOUT_SECONDS must be an integer from 1 to 1800')
 started=time.monotonic();absolute_deadline=started+(int(configured) if configured is not None else 1800)
 deadline=min(absolute_deadline,started+(int(configured) if configured is not None else 300));last_report=0;last_sample=0
 last_failure=None
 class PollFailure(Exception):
  pass
 def sample(category,call,*args,**kw):
  try:return call(*args,**kw)
  except (RuntimeError,ValueError,subprocess.TimeoutExpired) as error:
   reason=failure_reason(error) if not isinstance(error,ValueError) else 'Invalid command response'
   raise PollFailure(category+': '+reason) from None
 last_work=None;work_at=started;attempts=set();progress=None;manager_ready_at=None;received_progress=False
 def command_budget(limit=10):
  remaining=deadline-time.monotonic()
  if remaining<=0:raise RuntimeError('Service readiness exceeded its bounded startup budget')
  return min(limit,remaining)
 if readiness:readiness_budget(readiness,0)
 stage('Readiness: waiting for application and service health')
 while time.monotonic()<deadline:
  try:
   good=True;statuses={};manager=None
   for svc in m['services']:
    service_id=sample('container lookup '+svc,cid,svc,timeout=command_budget())
    c=sample('container inspect '+svc,inspect,service_id,timeout=command_budget());status=c['State'].get('Health',{}).get('Status')
    statuses[svc]={'state':c['State']['Status'],'health':status or 'not configured'}
    if svc=='nyxguard-manager':manager=c
    if c['State']['Status']=='restarting' and c.get('RestartCount',0)>=3:raise RuntimeError('Service repeatedly exited during readiness: '+svc)
    if c['State']['Status'] in ('exited','dead'):raise RuntimeError('Service exited during readiness: '+svc)
    if not c['State']['Running'] or (svc!='db' and status!='healthy'):good=False
   now=time.monotonic()
   if readiness and manager and manager['State']['Running'] and now-last_sample>=5:
    try:progress=json.loads(docker('exec',manager['Id'],'node','-e',STARTUP_STATUS,capture=True,timeout=command_budget()))
    except (RuntimeError,ValueError,subprocess.TimeoutExpired) as error:
     progress=None
     diagnostic('readiness-command-retry',category='startup progress',reason=failure_reason(error) if not isinstance(error,ValueError) else 'Invalid command response')
    last_sample=now
    if readiness and progress:
     received_progress=True
     if progress['attempt']:attempts.add(progress['attempt'])
     if len(attempts)>=3:raise RuntimeError('Manager startup repeatedly restarted; inspect the preserved readiness diagnostic')
     if progress['failed']:raise RuntimeError('Manager startup reported failure during '+progress['phase'])
     observed=(progress['attempt'],progress['phase'],progress['units'])
     if observed!=last_work:last_work=observed;work_at=now
     deadline=min(absolute_deadline,started+(int(configured) if configured is not None else readiness_budget(readiness,progress['total'])/1000))
     if not progress['complete']:
      idle=readiness['migrationIdleMs'] if progress['phase'].startswith('migration') else readiness['startupIdleMs']
      if (now-work_at)*1000>idle:raise RuntimeError('Manager startup stopped completing work during '+progress['phase'])
   # The backend creates its progress file only after S6 preparation, including
   # reconciliation of persisted Certbot packages. Before the first valid sample,
   # keep the existing bounded readiness deadline; a backend idle watchdog cannot
   # measure work before that backend exists. Once observed, lost progress must
   # not earn another container-preparation window.
   if readiness and not progress and received_progress:
    idle=readiness['migrationIdleMs'] if last_work[1].startswith('migration') else readiness['startupIdleMs']
    if (now-work_at)*1000>idle:
     raise RuntimeError('Manager startup progress became unavailable after application initialization began')
   if readiness and good:
    try:docker('exec',manager['Id'],'node','/app/internal/readiness-probe.mjs',capture=True,timeout=command_budget(6))
    except (RuntimeError,subprocess.TimeoutExpired) as error:
     good=False;statuses['nyxguard-manager']['readiness']='pending'
     diagnostic('readiness-command-retry',category='application readiness',reason=failure_reason(error))
    else:statuses['nyxguard-manager']['readiness']='passed'
   if progress and progress['complete']:
    if manager_ready_at is None:manager_ready_at=now
    if not good and now-manager_ready_at>120:raise RuntimeError('Application initialization completed, but service/readiness acceptance still fails')
   if now-last_report>=15:
    safe_progress={k:v for k,v in progress.items() if k!='attempt'} if progress else None
    startup_stage='application-startup' if received_progress else 'container-preparation'
    diagnostic('readiness',services=statuses,progress=safe_progress,startupStage=startup_stage,budgetSeconds=int(deadline-started))
    report('Migration' if progress and progress['phase'].startswith('migration') else 'Readiness',services={k:v['health'] if v['health']!='not configured' else v['state'] for k,v in statuses.items()})
    log('Service health: '+', '.join(svc+' '+v['state']+'/'+v['health'] for svc,v in statuses.items()))
    if progress:
     message='Startup operation: '+progress['phase']
     if progress.get('migration'):message+='; migration '+progress['migration']+' '+str(progress.get('migrationStatus') or '')
     if progress['total']>0 and progress['units']<=progress['total']:
      message+='; completed work '+str(progress['units'])+'/'+str(progress['total'])+' ('+format(progress['units']*100/progress['total'],'.1f')+'%)'
     log(message)
    elif readiness:
     log('Startup operation: '+('application progress temporarily unavailable' if received_progress else 'container preparation; waiting for backend startup progress')+'; bounded readiness checks remain active')
    last_report=now
   if good:
    if 'vpn-client-agent' in m['services']:
     vpn_namespace(manager,inspect(cid('vpn-client-agent',timeout=command_budget()),timeout=command_budget()))
    database_id=sample('database lookup',cid,'db',timeout=command_budget())
    sample('database acceptance',docker,'exec',database_id,'sh','-c','MYSQL_PWD="$MYSQL_ROOT_PASSWORD" mysqladmin ping -uroot --silent',capture=True,timeout=command_budget())
    manager_id=sample('manager lookup',cid,'nyxguard-manager',timeout=command_budget())
    sample('nginx acceptance',docker,'exec',manager_id,'nginx','-t',capture=True,timeout=command_budget())
    report('Healthy')
    log('Services are healthy; database and Nginx checks passed.')
    return
  except PollFailure as error:
   last_failure=str(error)
   diagnostic('readiness-command-retry',category='service polling',reason=last_failure)
   log('Readiness poll will retry within the startup budget: '+last_failure)
  time.sleep(min(2,max(0,deadline-time.monotonic())))
 if readiness and not received_progress and not last_failure:
  raise RuntimeError('Manager has not provided valid startup progress within the bounded container-initialization budget')
 raise RuntimeError('Service readiness exceeded its bounded startup budget'+('; last failure: '+last_failure if last_failure else ''))

# Restrict comparison to durable user configuration and history. Runtime counters,
# migration bookkeeping, retention and notification dispatch are not corruption.
SNAPSHOT=r'''
const mysql=require('/app/node_modules/mysql2/promise');const crypto=require('crypto');
const enabled=value=>/^(1|true|yes|on)$/i.test((value||'').trim());
const ssl=enabled(process.env.DB_MYSQL_SSL)?{
 rejectUnauthorized:enabled(process.env.DB_MYSQL_SSL_REJECT_UNAUTHORIZED??'true'),
 verifyIdentity:enabled(process.env.DB_MYSQL_SSL_VERIFY_IDENTITY??'true'),
}:false;
(async()=>{let c=await mysql.createConnection({host:process.env.DB_MYSQL_HOST,port:process.env.DB_MYSQL_PORT||3306,user:process.env.DB_MYSQL_USER,password:process.env.DB_MYSQL_PASSWORD,database:process.env.DB_MYSQL_NAME,ssl,timezone:"Z",jsonStrings:true});
await c.query('SET TRANSACTION ISOLATION LEVEL REPEATABLE READ');
await c.query('START TRANSACTION WITH CONSISTENT SNAPSHOT, READ ONLY');
let [tables]=await c.query('SHOW TABLES');let names=tables.map(t=>Object.values(t)[0]);let result={};
const important=['user','auth','user_permission','setting','proxy_host','certificate','access_list',
 'access_list_auth','access_list_client','nyxguard_settings','nyxguard_country_rule','nyxguard_ip_rule',
 'nyxguard_waf_rule','dead_host','redirection_host','stream','nyxcloud_license_state','audit_log',
 'integration','notification_channel','nyxguard_app','web_threat_bindings','web_threat_policy_sets',
 'web_threat_policy_versions','nyx_auth_account','nyx_auth_credential','nyx_auth_installation'];
const history={nyxcloud_license_state:['id','installation_id'],audit_log:['id','created_on','action','object_type','object_id']};
let input=JSON.parse(require('fs').readFileSync(0,'utf8')||'null');
let previous=input?.tables || null;
let accessCredentials,accessCredentialIdentity,legacyAuth,monitorExpiry;
const fingerprint=value=>crypto.createHash('sha256').update(JSON.stringify(value)).digest('hex');
for(let t of input?.metadataOnly ? [] : important.filter(t=>names.includes(t))){
 let [cols]=await c.query('SHOW COLUMNS FROM `'+t+'`');
 const trackedIpRules=t==='nyxguard_ip_rule';
 let keys=previous?.[t]?.columns || history[t] || cols.map(x=>x.Field).filter(x=>
  trackedIpRules || !['modified_on','last_used_at','last_login','last_login_at'].includes(x));
 if(!keys.every(k=>/^[A-Za-z0-9_]+$/.test(k)))throw Error('Invalid column');
 let clause='';
 if(t==='audit_log'){
  const [settings]=await c.query('SELECT value FROM setting WHERE id=?',['audit-log-retention-days']);
  let days=Number(settings[0]?.value??180);if(!Number.isSafeInteger(days)||days<0||days>36500)days=180;
  // Skip records near the legitimate retention boundary; retention is not corruption.
  if(days>0)clause=' WHERE created_on >= DATE_SUB(NOW(), INTERVAL '+Math.max(0,days-1)+' DAY)';
 }
 let [rows]=await c.query('SELECT '+keys.map(k=>'`'+k+'`').join(',')+' FROM `'+t+'`'+clause);
 if(t==='nyx_auth_account'&&rows.length){
  // Encrypted account state is resealed on startup with a new random nonce.
  // Compare its durable contents using the same vault-backed runtime codec.
  const {loadVaultKey,unseal}=await import('/app/internal/nyxcloud-licensing/store.mjs');
  const vault=await loadVaultKey(process.env.NYXCLOUD_LICENSE_VAULT_KEY_PATH||'/run/nyxguard-licensing/vault.key');
  const key=Buffer.from(crypto.hkdfSync('sha256',vault,Buffer.alloc(0),Buffer.from('nyxguard-auth-v1'),32));
  for(const row of rows){
   const state=unseal(row.state,key);
   delete state.pendingTotp;delete state.pendingRecovery;
   row.state=crypto.createHmac('sha256',key).update(JSON.stringify(state)).digest('hex');
  }
 }
 if(t==='auth'&&input?.captureLegacyAuth){
  if(!['id','user_id','type','is_deleted','secret','meta'].every(key=>keys.includes(key)))throw Error('Missing historical authentication columns');
  const imports=[];
  const expected=rows.map(row=>{
   if(row.type!=='password'||Number(row.is_deleted)!==0)return fingerprint(keys.map(key=>row[key]));
   const meta=typeof row.meta==='string'?JSON.parse(row.meta):row.meta;
   const metadata=meta||{};
   const enrolled=Boolean(metadata.totp_enabled&&metadata.totp_secret);
   if(!enrolled&&!metadata.totp_pending_secret)return fingerprint(keys.map(key=>row[key]));
   if(enrolled&&(typeof metadata.totp_secret!=='string'||
      (metadata.backup_codes!=null&&(!Array.isArray(metadata.backup_codes)||
       !metadata.backup_codes.every(code=>typeof code==='string')))))throw Error('Invalid historical authenticator data');
   imports.push({userId:Number(row.user_id),enrolled,
    fingerprint:enrolled?fingerprint([metadata.totp_secret,metadata.totp_enabled_at||null,metadata.backup_codes||[]]):null});
   const retained={...metadata};
   delete retained.totp_pending_secret;
   if(enrolled){delete retained.totp_secret;delete retained.backup_codes;}
   return fingerprint(keys.map(key=>key==='meta'?JSON.stringify(retained):row[key]));
  }).sort();
  if(new Set(imports.map(item=>item.userId)).size!==imports.length)throw Error('Ambiguous historical authentication records');
  legacyAuth={expected:{columns:keys,rows:expected},imports,capturedAt:Date.now()};
 }
 if(t==='access_list_auth'&&input?.captureAccessCredentials){
  if(!['id','password','meta'].every(key=>keys.includes(key)))throw Error('Missing credential transition fields');
  accessCredentials=rows.map(({id,password,meta})=>({id,password,meta}));
  const identity=keys.filter(key=>!['password','meta'].includes(key));
  accessCredentialIdentity={columns:identity,rows:rows.map(r=>crypto.createHash('sha256')
   .update(JSON.stringify(identity.map(k=>r[k]))).digest('hex')).sort()};
 }
 result[t]={columns:keys,rows:rows.map(r=>fingerprint(keys.map(k=>r[k]))).sort()};
 if(trackedIpRules&&keys.includes('id')){
  result[t].fieldDigests=Object.fromEntries(rows.map(row=>[String(row.id),keys.map(key=>fingerprint(row[key]))]));
  if(input?.captureMonitorExpiry&&keys.includes('monitor_owned')){
   const [[{audit_cursor}]]=await c.query('SELECT COALESCE(MAX(id),0) AS audit_cursor FROM audit_log');
   const [[{observed_at}]]=await c.query('SELECT CURRENT_TIMESTAMP(3) AS observed_at');
   const candidates=rows.filter(row=>Number(row.monitor_owned)===1&&row.rule_origin==='automatic_ban'&&
     row.action==='deny'&&row.expires_on instanceof Date&&Number.isFinite(row.expires_on.getTime()));
   monitorExpiry={cursor:Number(audit_cursor),at:observed_at.getTime(),rules:Object.fromEntries(candidates.map(row=>
    [String(row.id),{expires:row.expires_on.getTime(),created:row.created_on.getTime(),digest:fingerprint(keys.map(key=>row[key]))}]))};
  }
 }
}
let monitorExpiryAudit;
if(Number.isSafeInteger(input?.monitorExpiryCursor)&&input.monitorExpiryCursor>=0){
 const [[{observed_at}]]=await c.query('SELECT CURRENT_TIMESTAMP(3) AS observed_at');
 const [events]=await c.query(`SELECT object_id,created_on,CAST(JSON_UNQUOTE(JSON_EXTRACT(meta,'$.ban_created_on')) AS DATETIME) AS banCreated
  FROM audit_log WHERE id>? AND action='automatic_ban_expired' AND object_type='ip-rule' AND actor_kind='system' AND user_id=0`,[input.monitorExpiryCursor]);
 monitorExpiryAudit=events.filter(row=>row.created_on instanceof Date&&row.banCreated instanceof Date&&row.created_on<=observed_at)
  .map(row=>({id:String(row.object_id),at:row.created_on.getTime(),created:row.banCreated.getTime()}));
}
let [migrations]=await c.query('SELECT name FROM migrations ORDER BY id');let [lock]=await c.query('SELECT is_locked FROM migrations_lock');
if(lock.some(x=>x.is_locked))throw Error('Database migration is locked');
const [[{databaseVersion}]]=await c.query('SELECT VERSION() AS databaseVersion');
const [engines]=await c.query('SHOW ENGINES');const innodbAvailable=engines.some(x=>x.Engine==='InnoDB'&&['YES','DEFAULT'].includes(x.Support));
const [catalogue]=await c.query('SELECT TABLE_NAME AS name, ENGINE AS engine, COALESCE(DATA_LENGTH,0)+COALESCE(INDEX_LENGTH,0) AS bytes FROM information_schema.TABLES WHERE TABLE_SCHEMA=DATABASE() AND ENGINE IS NOT NULL');
const tableEngines=Object.fromEntries(catalogue.map(row=>[row.name,row.engine]));
const tableBytes=Object.fromEntries(catalogue.map(row=>[row.name,Number(row.bytes)]));
await c.rollback();
console.log(JSON.stringify({tables:result,migrations:migrations.map(x=>x.name),databaseVersion,innodbAvailable,tableEngines,tableBytes,accessCredentials,accessCredentialIdentity,legacyAuth,monitorExpiry,monitorExpiryAudit}));await c.end();
})().catch(()=>{console.error('Database/configuration acceptance failed');process.exit(1)});
'''
def snapshot(manager,baseline=None,metadata_only=False):
 # Only comparison columns cross into the verifier; large row fingerprints stay
 # in the host recovery record. Stdin avoids execve argument/environment limits.
 metadata={'metadataOnly':metadata_only}
 if baseline:
  metadata['tables']={name:{'columns':table['columns']} for name,table in baseline['tables'].items()}
  if baseline.get('monitorExpiry'):metadata['monitorExpiryCursor']=baseline['monitorExpiry']['cursor']
 return json.loads(docker('exec','-i',manager,'node','-e',SNAPSHOT,input=json.dumps(metadata),capture=True))

def cold_snapshot(manager,database,helper,capture_credentials,capture_legacy_auth):
 # Run the verifier after pausing application writes, using the same SQL TLS policy.
 net=next(iter(database['NetworkSettings']['Networks']))
 args=['run','--rm','--name',helper,'--network',net,'--entrypoint','node','-i']
 installed=inspect(manager)
 env=dict(value.split('=',1) for value in installed['Config']['Env'] if '=' in value)
 required=('DB_MYSQL_HOST','DB_MYSQL_USER','DB_MYSQL_PASSWORD','DB_MYSQL_NAME')
 for key in required:
  if key not in env:raise RuntimeError('Required database connection setting is unavailable: '+key)
 optional=('DB_MYSQL_PORT','DB_MYSQL_SSL','DB_MYSQL_SSL_REJECT_UNAUTHORIZED','DB_MYSQL_SSL_VERIFY_IDENTITY')
 for key in (*required,*optional):
  if key in env:args+=['-e',key+'='+env[key]]
 # Earlier 6.0.0 releases already have encrypted account state. Mount the
 # installation's existing read-only key only into this verifier, not the host.
 if not capture_legacy_auth:
  path=env.get('NYXCLOUD_LICENSE_VAULT_KEY_PATH','/run/nyxguard-licensing/vault.key')
  mounts=[mount for mount in installed['Mounts'] if mount['Destination']==path and
          mount['Type']=='bind' and mount['RW'] is False]
  if len(mounts)==1:
   source=pathlib.Path(mounts[0]['Source'])
   if source.is_file() and not source.is_symlink():
    args+=['-v',str(source)+':/run/nyxguard-licensing/vault.key:ro']
 with tempfile.TemporaryDirectory(prefix='database-trust-',dir=STATE) as directory:
  trust=env.get('NODE_EXTRA_CA_CERTS')
  if trust and env.get('DB_MYSQL_SSL','').strip().lower() in ('1','true','yes','on'):
   if not trust.startswith('/'):raise RuntimeError('Database TLS CA path must be absolute')
   ca=pathlib.Path(directory)/'ca.pem'
   docker('cp','-L',manager+':'+trust,str(ca),capture=True,timeout=15)
   if ca.is_symlink() or not ca.is_file():raise RuntimeError('Database TLS CA file is unavailable')
   ca.chmod(0o400)
   args+=['-v',str(ca)+':/run/nyxguard-database-ca.pem:ro','-e','NODE_EXTRA_CA_CERTS=/run/nyxguard-database-ca.pem']
  return json.loads(docker(*args,installed['Image'],'-e',SNAPSHOT,
   input=json.dumps({'captureAccessCredentials':capture_credentials,'captureLegacyAuth':capture_legacy_auth,
                     'captureMonitorExpiry':not capture_legacy_auth}),capture=True))

def verified_monitor_expirations(before,after,active_rules):
 # An expired monitor-owned denial may be removed by the startup worker. The
 # worker deletes and archives it in one InnoDB transaction; require the new
 # system audit record and its original creation time before accepting a loss.
 previous=before.get('monitorExpiry')
 engines=after.get('tableEngines',{})
 if (not previous or 'fieldDigests' not in active_rules or
     any(engines.get(table)!='InnoDB' for table in ('nyxguard_ip_rule','audit_log'))):return {}
 by_rule=collections.defaultdict(list)
 for event in after.get('monitorExpiryAudit',[]):by_rule[event['id']].append(event)
 verified={}
 for rule,baseline in previous['rules'].items():
  if rule in active_rules['fieldDigests']:continue
  events=by_rule[rule]
  if len(events)==1 and events[0]['created']==baseline['created'] and events[0]['at']>=max(previous['at']-999,baseline['expires']):
   verified[rule]=baseline['digest']
 return verified

def preservation(before,after):
 differences=[]
 for name,b in before['tables'].items():
  if name not in after['tables']:
   differences.append({'table':name,'problem':'table-missing','baselineRows':len(b['rows'])})
   continue
  a=after['tables'][name]
  expected=collections.Counter(b['rows']); actual=collections.Counter(a['rows'])
  expirations=verified_monitor_expirations(before,after,a) if name=='nyxguard_ip_rule' else {}
  actual.update(expirations.values())
  if expirations:diagnostic('verified-monitor-expirations',rows=len(expirations))
  missing=sum((expected-actual).values())
  if b['columns']!=a['columns'] or missing:
   problem={'table':name,'problem':'column-or-row-mismatch','comparedColumnsEqual':b['columns']==a['columns'],
            'oldRowsMissingOrChanged':missing,'newOrChangedRows':sum((actual-expected).values())}
   if problem['comparedColumnsEqual'] and 'fieldDigests' in b and 'fieldDigests' in a:
    old_fields=b['fieldDigests']; new_fields=a['fieldDigests']
    changed=collections.Counter()
    for key in old_fields.keys() & new_fields.keys():
     changed.update(column for column,old,new in zip(b['columns'],old_fields[key],new_fields[key]) if old!=new)
    problem.update(removedRows=len(old_fields.keys()-new_fields.keys()),changedColumns=dict(sorted(changed.items())))
   differences.append(problem)
 migration_missing=len(set(before['migrations'])-set(after['migrations']))
 if differences or migration_missing:
  diagnostic('persistent-data-mismatch',tables=differences,missingMigrationCount=migration_missing)
  if not differences:raise RuntimeError('Migration history regressed')
  first=differences[0]
  if first['problem']=='table-missing':raise RuntimeError('Persistent table missing: '+first['table'])
  raise RuntimeError('Persistent application record changed: '+first['table'])

VERIFY_LEGACY_AUTH=r'''
import {readFileSync} from 'node:fs';
import {createHash} from 'node:crypto';
import {security} from '/app/internal/auth-runtime.mjs';
let verifier;
try {
 const {imports,capturedAt}=JSON.parse(readFileSync(0,'utf8'));
 verifier=await security();
 const now=Date.now();
 for(const item of imports){
  const row=await verifier.db('nyx_auth_account').where({user_id:item.userId}).first();
  const state=row&&verifier.decrypt(row.state);
  if(!state||state.imported!==true||state.epoch!==0||state.policy!=='any'||
     state.pendingTotp||state.pendingRecovery||state.recovery||
     Boolean(state.totp)!==item.enrolled)throw Error('Historical account state differs');
  if(item.enrolled){
   const expiry=state.legacyCodesExpires-90*86400000;
   const imported=createHash('sha256').update(JSON.stringify([state.totp.secret,
    state.totp.created,state.legacyCodes])).digest('hex');
   if(imported!==item.fingerprint||state.totp.lastStep!==-1||
      !Number.isSafeInteger(expiry)||expiry<capturedAt||expiry>now)throw Error('Historical authenticator differs');
  } else if(state.legacyCodes||state.legacyCodesExpires){
   throw Error('Unverified enrollment created authentication material');
  }
 }
} catch {
 process.exitCode=1;
} finally {
 if(verifier)await verifier.db.destroy();
}
'''

def verify_legacy_auth(manager,transition,actual):
 if transition['expected']!=actual:raise RuntimeError('Persistent application record changed: auth')
 if transition['imports']:
  try:
   docker('exec','-i','-u','npm','-w','/app',manager,'node','--input-type=module','-e',
          VERIFY_LEGACY_AUTH,input=json.dumps({key:transition[key] for key in ('imports','capturedAt')}),capture=True)
  except RuntimeError as error:
   raise RuntimeError('Historical authentication verification failed; review the root-only upgrade diagnostic') from error

VERIFY_ACCESS_CREDENTIALS=r'''
import {readFileSync} from 'node:fs';
import {isDeepStrictEqual} from 'node:util';
import db from '/app/db.js';
import {credentialMeta,preservesAccessPassword} from '/app/internal/access-password.mjs';
const knex=db();
try {
 const before=JSON.parse(readFileSync(0,'utf8'));
 const after=await knex('access_list_auth').select('id','password','meta');
 const byId=new Map(after.map(row=>[row.id,row]));
 if(before.length!==after.length)throw Error('Credential count changed');
 for(const item of before){
  const current=byId.get(item.id);
  if(!current)throw Error('Credential identity changed');
  const previousMeta={...credentialMeta(item.meta)};
  const currentMeta={...credentialMeta(current.meta)};
  delete previousMeta.credential_format;
  delete currentMeta.credential_format;
  if(!isDeepStrictEqual(previousMeta,currentMeta) || !await preservesAccessPassword(item,current)){
   throw Error('Credential semantics changed');
  }
 }
} catch {
 process.exitCode=1;
} finally {
 await knex.destroy();
}
'''

def verify_access_transition(manager,credentials):
 docker('exec','-i','-u','npm','-w','/app',manager,'node','--input-type=module','-e',
        VERIFY_ACCESS_CREDENTIALS,input=json.dumps(credentials),capture=True)

def cleanup_baseline(m):
 name=m.get('baseline_helper')
 if not name:return
 if not re.fullmatch(r'nyxguard-baseline-backup-[0-9TZ]+-[0-9]+',name):raise RuntimeError('Baseline verifier recovery identity is invalid')
 def present():return docker('ps','-aq','--filter','name=^/'+name+'$',capture=True,timeout=10).strip()
 if present():docker('rm','-f',name,capture=True,timeout=10)
 if present():raise RuntimeError('Baseline verifier cleanup is incomplete; recovery remains pending')

PUBLIC_EVENT_WRITE=r'''
const fs=require('fs'),path='/data/.nyxguard-operational-updater.json';
const codes=['HOST_UPGRADE_FAILED','HOST_BACKUP_FAILED','HOST_RECOVERY_INCOMPLETE'];
const outcomes=['failed','timed_out','partially_completed','recovered'];
const stages=['backup','migration','rollback','readiness','version_gate','startup'];
const states=['rollback_verified','services_restarted','recovery_incomplete'];
const id=v=>typeof v==='string'&&/^[a-f0-9]{8}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{12}$/.test(v);
function safe(e){
 if(!e||typeof e.timestamp!=='string'||typeof e.version!=='string'||typeof e.target_version!=='string'||!id(e.event_id)||!id(e.correlation_id)||!/^\d{4}-\d\d-\d\dT\d\d:\d\d:\d\d\.000Z$/.test(e.timestamp)||!Number.isFinite(Date.parse(e.timestamp))||!codes.includes(e.code)||!outcomes.includes(e.outcome)||!states.includes(e.application_state)||!stages.includes(e.details?.stage)||e.details.recovery_state!==e.application_state||!/^\d+\.\d+\.\d+$/.test(e.version)||!/^\d+\.\d+\.\d+$/.test(e.target_version))return null;
 return {event_id:e.event_id,timestamp:e.timestamp,code:e.code,outcome:e.outcome,correlation_id:e.correlation_id,version:e.version,target_version:e.target_version,application_state:e.application_state,details:{stage:e.details.stage,recovery_state:e.application_state}};
}
let input='';process.stdin.setEncoding('utf8');process.stdin.on('data',v=>{input+=v;if(input.length>4096)throw Error('Event exceeds safe limit');});
process.stdin.on('end',()=>{
 const event=safe(JSON.parse(input));if(!event)throw Error('Invalid operational event');let events=[];
 try{
  const previous=fs.openSync(path,fs.constants.O_RDONLY|fs.constants.O_NOFOLLOW|fs.constants.O_NONBLOCK);
  let prior;
  try{
   const info=fs.fstatSync(previous);
   if(!info.isFile()||info.uid!==0||info.nlink!==1||(info.mode&0o022)!==0||info.size>131072)throw Error('Unsafe operational artifact');
   prior=JSON.parse(fs.readFileSync(previous,'utf8'));
  }finally{fs.closeSync(previous);}
  if(prior.format==='nyxguard-host-operational-v1'&&Array.isArray(prior.events))events=prior.events.map(safe).filter(Boolean).slice(-63);}
 catch(error){if(error.code!=='ENOENT')throw error;}
 if(!events.some(e=>e.event_id===event.event_id))events.push(event);
 const value=JSON.stringify({format:'nyxguard-host-operational-v1',events});if(Buffer.byteLength(value)>131072)throw Error('Operational artifact exceeds safe limit');
 const temporary=path+'.'+require('node:crypto').randomUUID()+'.tmp';
 const fd=fs.openSync(temporary,'wx',0o600);
 try{
  try{
   fs.writeFileSync(fd,value);
   fs.fchownSync(fd,0,fs.statSync('/data').gid);
   fs.fchmodSync(fd,0o640);
   fs.fsyncSync(fd);
  }finally{fs.closeSync(fd);}
  fs.renameSync(temporary,path);
  const dir=fs.openSync('/data','r');try{fs.fsyncSync(dir);}finally{fs.closeSync(dir);}
 }finally{fs.rmSync(temporary,{force:true});}
});
'''
def public_failure(m,failed_stage,recovery_state):
 # This separately reviewed summary never copies private diagnostic messages,
 # command output/arguments, environment, installation paths or licensing data.
 volume=m.get('diagnostic_volume');image=m.get('diagnostic_image')
 if not volume or not image:return
 event_id=str(uuid.uuid4())
 if recovery_state=='recovery_incomplete':code='HOST_RECOVERY_INCOMPLETE';stage_name='rollback'
 else:
  code='HOST_BACKUP_FAILED' if failed_stage.startswith('Backup:') else 'HOST_UPGRADE_FAILED'
  stage_name='backup' if code=='HOST_BACKUP_FAILED' else 'readiness' if failed_stage.startswith('Readiness:') else 'version_gate' if failed_stage.startswith(('Release:','Acceptance:')) else 'startup'
 event={'event_id':event_id,'timestamp':time.strftime('%Y-%m-%dT%H:%M:%S.000Z',time.gmtime()),'code':code,
  'outcome':'partially_completed' if recovery_state=='recovery_incomplete' else 'recovered',
  'correlation_id':event_id,'version':m['current'],'target_version':m['target'],
  'application_state':recovery_state,'details':{'stage':stage_name,'recovery_state':recovery_state}}
 helper='nyxguard-operational-'+str(os.getpid())+'-'+event_id
 try:
  if not re.fullmatch(r'[A-Za-z0-9][A-Za-z0-9_.-]{0,255}',volume) or not re.fullmatch(r'sha256:[a-f0-9]{64}',image):raise RuntimeError('Operational artifact identity is invalid')
  docker('run','--rm','--name',helper,'--network','none','--user','0:0','--entrypoint','node','-i','--mount','type=volume,source='+volume+',target=/data',image,'-e',PUBLIC_EVENT_WRITE,input=json.dumps(event),capture=True,timeout=10)
  diagnostic('public-failure-summary',eventId=event_id,code=code,recoveryState=recovery_state,delivery='written')
 except BaseException as error:
  diagnostic('public-failure-summary',eventId=event_id,code=code,recoveryState=recovery_state,delivery='failed',errorType=type(error).__name__)
 finally:
  try:
   if docker('ps','-aq','--filter','name=^/'+helper+'$',capture=True,timeout=10).strip():docker('rm','-f',helper,capture=True,timeout=10)
  except BaseException:diagnostic('public-summary-helper-cleanup-failed',eventId=event_id)

def restore(m):
 cleanup_baseline(m)
 stage('Rollback: restoring the verified previous installation.')
 backup=pathlib.Path(m['backup'])
 if m['phase']!='applying':
  compose('start','db');close_watch();compose('start','nyxguard-manager')
  if 'vpn-client-agent' in m['services']:compose('start','vpn-client-agent')
  health(m)
  (STATE/'pending.json').unlink();log('Previous services restarted; no data restoration was needed.');return
 stage('Rollback: checking backup integrity')
 for name,digest in m['hashes'].items():
  if sha(backup/name)!=digest:raise RuntimeError('Recovery backup checksum failed; services remain stopped')
 compose('stop','-t','120',*m['services'])
 open_watch()
 stage('Rollback: restoring persistent storage')
 for i,p in enumerate(m['storage']):
  dest=pathlib.Path(p)
  if not dest.is_dir() or dest.is_symlink():raise RuntimeError('Recovery storage path is invalid')
  for child in dest.iterdir():
   if child.is_dir() and not child.is_symlink():shutil.rmtree(child)
   else:child.unlink()
  run(['tar','--xattrs','--acls','--numeric-owner','-xpf',str(backup/(str(i)+'.tar')),'-C',p])
  run(['tar','--compare','--numeric-owner','-f',str(backup/(str(i)+'.tar')),'-C',p],capture=True)
 for path in m['files']:
  saved=backup/'files'/str(m['files'].index(path))
  shutil.copy2(saved,path)
  if sha(pathlib.Path(path))!=m['hashes']['files/'+str(m['files'].index(path))]:raise RuntimeError('Restored installation file differs from the verified backup')
 # Restore the previous database image and configuration on the verified storage.
 old=json.loads((backup/'rollback-compose.json').read_text())
 atom(ROOT/'docker-compose.yml',json.dumps(old))
 overlay=ROOT/'docker-compose.vpn.yml'
 if overlay.exists():overlay.unlink()
 if m.get('database_reconfigured'):
  compose('up','-d','--no-deps','db');m['rollback_database_id']=cid('db');save(m)
 else:compose('start','db')
 close_watch()
 compose('up','-d','--no-deps','nyxguard-manager')
 if 'vpn-client-agent' in m['services']:compose('up','-d','--no-deps','--force-recreate','vpn-client-agent')
 health(m)
 if version(cid('nyxguard-manager'))!=m['current']:raise RuntimeError('Restored application version mismatch')
 stage('Rollback: verifying restored application and data')
 restored=snapshot(cid('nyxguard-manager'),m['baseline'])
 if restored['migrations']!=m['baseline']['migrations']:raise RuntimeError('Restored migration history differs from the recovery point')
 preservation(m['baseline'],restored)
 verify_database_identity(m,rollback=True)
 restored_containers=[inspect(cid(service)) for service in m['services']]
 startup=m.get('legacy_nginx_startup')
 if startup:
  manager=next(container for container,service in zip(restored_containers,m['services']) if service=='nyxguard-manager')
  mounted=[mount for mount in manager['Mounts'] if mount['Destination']==startup['target']]
  if (len(mounted)!=int(startup['mounted']) or
      (mounted and (mounted[0]['Type']!='bind' or mounted[0]['RW'] or mounted[0]['Source']!=startup['source']))):
   raise RuntimeError('Restored NGINX startup mount differs from the original running configuration')
 attached={mount['Name'] for container in restored_containers for mount in container['Mounts'] if mount['Type']=='volume'}
 if attached!=set(m['volume_names']):raise RuntimeError('Restored persistent Docker volume identities changed')
 vaults={mount['Source'] for container in restored_containers for mount in container['Mounts'] if mount['Destination']=='/run/nyxguard-licensing/vault.key'}
 if len(vaults)!=1:raise RuntimeError('Restored licensing vault identity is invalid')
 vault=next(iter(vaults))
 if vault not in m['files'] or sha(pathlib.Path(vault))!=m['hashes']['files/'+str(m['files'].index(vault))]:raise RuntimeError('Restored licensing vault key differs from the verified backup')
 atom(ROOT/'.version',m['current']+'\n')
 atom(backup/'result.json',json.dumps({'result':'rolled_back','version':m['current']}))
 (STATE/'pending.json').unlink();log('Rollback verified. Previous application and persistent data are healthy.')

def latest():
 req=urllib.request.Request('https://api.github.com/repos/NyxCloudRO/NyxGuardManager/releases/latest',headers={'User-Agent':'NyxGuard-Host-Updater'})
 with urllib.request.urlopen(req,timeout=30) as r:d=json.load(r)
 if d.get('draft') or d.get('prerelease'):raise RuntimeError('No eligible stable release')
 v=d['tag_name'].removeprefix('v');semver(v);return v

def prepare_agent(policy,active):
 repo='nyxmael/nyxguardmanager-vpn-agent'
 version=policy.get('agent')
 semver(version)
 pinned=policy.get('agentImage')
 if pinned is not None and (not isinstance(pinned,str) or not re.fullmatch(re.escape(repo)+r':[a-z0-9._-]+@sha256:[a-f0-9]{64}',pinned)):
  raise RuntimeError('Invalid Agent release digest')
 ref=pinned or repo+':'+version
 if not active:return ref,None
 docker('pull',ref)
 image=json.loads(docker('image','inspect',ref,capture=True))[0]
 digests=image.get('RepoDigests') or []
 if pinned:
  if repo+'@'+pinned.rsplit('@',1)[1] not in digests or image['Config'].get('Labels',{}).get('org.opencontainers.image.version')!=version:
   raise RuntimeError('Agent image identity differs from the release policy')
  return pinned,image['Id']
 # Earlier releases can alias an unchanged build under a compatibility tag.
 digest=next((value for value in digests if value.startswith(repo+'@sha256:')),None)
 if not digest:raise RuntimeError('Agent artifact has no official registry digest')
 return digest,image['Id']

def prepare_release(current,target,manager,refresh=False):
 stage('Preflight: fetching and validating the target image')
 ref='nyxmael/nyxguardmanager:'+target
 if target=='6.0.0':ref+='@'+CORRECTED_600_IMAGE
 if target=='6.0.1':ref+='@'+ACCEPTED_601_IMAGE
 if target=='6.0.2':ref+='@'+ACCEPTED_602_IMAGE
 if target=='6.0.3':ref+='@'+ACCEPTED_603_IMAGE
 if target=='6.0.4':ref+='@'+ACCEPTED_604_IMAGE
 if target=='6.0.5':ref+='@'+ACCEPTED_605_IMAGE
 if target=='6.0.7':ref+='@'+ACCEPTED_607_IMAGE
 if target=='6.0.8':ref+='@'+ACCEPTED_608_IMAGE
 if target=='6.0.6':ref+='@'+ACCEPTED_606_IMAGE
 pin=os.environ.get('NYX_WEB_PIN')
 if pin:
  if not re.fullmatch('sha256:[a-f0-9]{64}',pin) or '@' in ref:raise RuntimeError('Invalid release identity')
  ref+='@'+pin
 pull_release(ref)
 report('Verify image')
 image=json.loads(docker('image','inspect',ref,capture=True))[0]
 if image['Config'].get('Labels',{}).get('org.opencontainers.image.version')!=target:raise RuntimeError('Target image version label differs')
 if pin:
  labels=image['Config']['Labels']
  if ('nyxmael/nyxguardmanager@'+pin not in image['RepoDigests'] or image['Architecture']!='amd64' or image['Os']!='linux'
      or labels.get('org.opencontainers.image.revision')!=os.environ['NYX_WEB_REVISION']
      or labels.get('org.nyxguard.release.status')!='production'
      or labels.get('org.nyxguard.host-observation')!='1'):
   raise RuntimeError('Release integrity check failed')
  stage('Release identity verified')
 if target=='6.0.0' and (image['Id']!=CORRECTED_600_IMAGE or
    'nyxmael/nyxguardmanager@'+CORRECTED_600_IMAGE not in (image.get('RepoDigests') or [])):
  raise RuntimeError('The verified corrected 6.0.0 image is unavailable; fetch the current updater from GitHub main')
 if target=='6.0.1' and 'nyxmael/nyxguardmanager@'+ACCEPTED_601_IMAGE not in (image.get('RepoDigests') or []):
  raise RuntimeError('The verified Manager 6.0.1 image is unavailable')
 if target=='6.0.2' and 'nyxmael/nyxguardmanager@'+ACCEPTED_602_IMAGE not in (image.get('RepoDigests') or []):
  raise RuntimeError('The verified Manager 6.0.2 image is unavailable')
 if target=='6.0.3' and 'nyxmael/nyxguardmanager@'+ACCEPTED_603_IMAGE not in (image.get('RepoDigests') or []):
  raise RuntimeError('The verified Manager 6.0.3 image is unavailable')
 if target=='6.0.4' and 'nyxmael/nyxguardmanager@'+ACCEPTED_604_IMAGE not in (image.get('RepoDigests') or []):
  raise RuntimeError('The verified Manager 6.0.4 image is unavailable')
 if target=='6.0.5' and 'nyxmael/nyxguardmanager@'+ACCEPTED_605_IMAGE not in (image.get('RepoDigests') or []):
  raise RuntimeError('The verified Manager 6.0.5 image is unavailable')
 if target=='6.0.7' and 'nyxmael/nyxguardmanager@'+ACCEPTED_607_IMAGE not in (image.get('RepoDigests') or []):
  raise RuntimeError('The verified Manager 6.0.7 image is unavailable')
 if target=='6.0.8' and 'nyxmael/nyxguardmanager@'+ACCEPTED_608_IMAGE not in (image.get('RepoDigests') or []):
  raise RuntimeError('The verified Manager 6.0.8 image is unavailable')
 if target=='6.0.6' and 'nyxmael/nyxguardmanager@'+ACCEPTED_606_IMAGE not in (image.get('RepoDigests') or []):
  raise RuntimeError('The verified Manager 6.0.6 image is unavailable')
 docker('run','--rm','--network','none','--entrypoint','node',image['Id'],'-e','if(require("/app/package.json").version!=='+json.dumps(target)+'||process.env.NPM_BUILD_VERSION!=='+json.dumps(target)+')process.exit(1)',capture=True)
 policy=json.loads(docker('run','--rm','--network','none','--entrypoint','node',image['Id'],'-e','console.log(JSON.stringify(require("/app/internal/release-policy.json")))',capture=True))
 baseline=snapshot(manager,metadata_only=True)
 require_source(policy,current,target,baseline,refresh)
 if refresh or current=='6.0.0' or semver(current)[0]!=semver(target)[0]:
  ledger=json.loads(docker('run','--rm','--network','none','--entrypoint','node',image['Id'],'-e',
   'console.log(JSON.stringify(require("node:fs").readdirSync("/app/migrations").filter(n=>n.endsWith(".js")).sort()))',capture=True))
  installed=baseline['migrations']
  compatible=sorted(installed)==ledger[:len(installed)] if refresh or current=='6.0.0' else installed==ledger[:len(installed)]
  if len(ledger)!=policy.get('schema') or not compatible:
   raise RuntimeError('Installed migration history differs from the target release ledger')
 return image,policy,baseline

def require_source(policy,current,target,baseline,refresh=False):
 expected_schema=51 if refresh and current==target=='6.0.0' and policy.get('schema')==51 else policy.get('sources',{}).get(current)
 if policy.get('version')!=target or expected_schema!=len(baseline['migrations']):
  raise RuntimeError('Target does not support the installed application version and schema')
 if semver(current)[0]!=semver(target)[0]:
  permitted=policy.get('majorUpgradeSources')
  if not isinstance(permitted,list) or current not in permitted:
   raise RuntimeError('Cross-major upgrade source is absent from the target release policy')
 tables=policy.get('database',{}).get('transactionalTables',[])
 if not isinstance(tables,list) or not all(isinstance(t,str) and re.fullmatch(r'[a-z0-9_]+',t) for t in tables):
  raise RuntimeError('Target transactional table policy is invalid')
 engines=baseline['tableEngines']
 for table in tables:
  if table in engines and engines[table] not in ('Aria','InnoDB'):
   raise RuntimeError('Unsupported storage engine for '+table)
 if tables and not baseline['innodbAvailable'] and policy.get('database',{}).get('trafficEngine')!='InnoDB':
  raise RuntimeError('Target has no configuration for enabling the required InnoDB engine')

def reviewed_nginx_startup_mount(config,image,installed,policy):
 if image['Config'].get('Labels',{}).get('org.nyxguard.nginx-startup')!='1':return None
 target='/etc/s6-overlay/s6-rc.d/nginx/run'
 declared=[mount for mount in config.get('volumes',[]) if mount['target']==target]
 active=[mount for mount in installed['Mounts'] if mount['Destination']==target]
 if not declared and not active:return None
 expected=ROOT/'.maintenance'/'startup'/'nginx-run'
 error='The mounted NGINX startup override requires compatibility review'
 layout_help=' Review the read-only, root-owned installation startup mount in the upgrade guide.'
 if (len(declared)!=1 or declared[0].get('type')!='bind' or not declared[0].get('read_only')
     or pathlib.Path(declared[0].get('source',''))!=expected or expected.resolve()!=expected
     or not expected.is_file() or expected.stat().st_uid!=0 or expected.stat().st_mode & 0o022):
  raise RuntimeError(error+layout_help)
 if active and (len(active)!=1 or active[0]['Type']!='bind' or active[0]['RW']
                or active[0]['Source']!=str(expected)):
  raise RuntimeError(error+layout_help)
 digest=sha(expected)
 # The earlier image knew one reviewed wrapper. Updated release policy includes
 # the byte-exact variant whose only difference is a comment.
 approved=policy.get('legacyNginxStartupSha256',['ac784e66197144d0f9308596c879a4f19e4eefefa94532d12a8055e9dd460527'])
 if not isinstance(approved,list) or digest not in approved:
  raise RuntimeError(error+' The wrapper contents are unrecognized. Keep the file and request compatibility review before retrying.')
 return {'target':target,'source':str(expected),'sha256':digest,'mounted':bool(active)}

def prepare_database_image(policy,baseline,database):
 ref=policy.get('database',{}).get('image')
 if ref is None:return None
 match=re.fullmatch(r'(mariadb|nyxmael/nyxguardmanager-mariadb):(10\.11\.\d+)@(sha256:[a-f0-9]{64})',ref) if isinstance(ref,str) else None
 source=re.match(r'(10\.11\.\d+)-MariaDB',baseline['databaseVersion'])
 if not match or not source or semver(match[2])<semver(source[1]):
  raise RuntimeError('The database release policy must pin a non-downgrading MariaDB 10.11 image')
 if any(m['Destination']=='/etc/my.cnf' or (m['Destination'].startswith('/etc/my.cnf.d') and
        m['Destination']!='/etc/my.cnf.d/99_traffic_innodb.cnf') for m in database['Mounts']):
  raise RuntimeError('MariaDB configuration uses legacy paths requiring compatibility review')
 docker('pull',ref)
 image=json.loads(docker('image','inspect',ref,capture=True))[0]
 if match[1]+'@'+match[3] not in image.get('RepoDigests',[]):
  raise RuntimeError('Database image lacks the release policy registry digest')
 observed=docker('run','--rm','--network','none','--entrypoint','mariadbd',image['Id'],'--version',capture=True)
 if not re.search(r'\b'+re.escape(match[2])+r'-MariaDB\b',observed):
  raise RuntimeError('Database executable differs from the pinned release policy version')
 return ref,image['Id'],match[2]

def configure_database(new,policy,baseline,database,target):
 recreated=configure_traffic_engine(new,policy,baseline,database)
 if target is None or target[1]==database['Image']:return recreated
 service=new['services']['db']
 service['image']=target[0]
 # The official image uses /etc/mysql. Preserve the existing explicitly mounted
 # engine config by loading this supported legacy file before other arguments.
 if any(m['Destination']=='/etc/my.cnf.d/99_traffic_innodb.cnf' for m in database['Mounts']):
  command=service.get('command') or []
  if isinstance(command,str):command=shlex.split(command)
  if command and command[0] in ('mysqld','mariadbd'):command=command[1:]
  if not all(isinstance(value,str) and value.startswith('--') and not value.startswith('--defaults') for value in command):
   raise RuntimeError('Unsupported database arguments for the MariaDB image transition')
  service['command']=['--defaults-extra-file=/etc/my.cnf.d/99_traffic_innodb.cnf',*command]
 return True

def require_capacity(required,available,operation):
 if available<required:
  raise RuntimeError('Insufficient disk space for '+operation+'; no services changed')

def engine_copy_space(policy,baseline,database):
 tables=policy.get('database',{}).get('transactionalTables',[])
 if not tables:return None,0
 data=next((mount['Source'] for mount in database['Mounts'] if mount['Destination']=='/var/lib/mysql'),None)
 if not data:raise RuntimeError('Cannot establish the MariaDB data filesystem for migration')
 aria=[table for table in tables if baseline['tableEngines'].get(table)=='Aria']
 if not aria:return None,0
 bytes_to_copy=sum(baseline['tableBytes'][table] for table in aria)
 return pathlib.Path(data),bytes_to_copy*3+2*1024**3

def main():
 global ROOT, STATE, DIAGNOSTIC
 if os.geteuid()!=0:raise RuntimeError('Run as root, or use: curl -fsSL <update.sh-url> | sudo bash')
 if os.environ.get('NYXGUARD_REPAIR_VPN')=='1':
  raise RuntimeError('VPN-only repair is no longer supported by update.sh. After TUN is usable, follow the separate VPN Agent activation procedure in docs/vpn-client.md; Manager and database were not changed.')
 if not (ROOT/'.env').is_file() or not (ROOT/'docker-compose.yml').is_file():
  # Discover installations from live Compose labels, without guessing paths.
  ids=docker('ps','-q',capture=True).split();found=set()
  for i in ids:
   l=inspect(i)['Config'].get('Labels') or {}
   if l.get('com.docker.compose.service')=='nyxguard-manager':found.add(l.get('com.docker.compose.project.working_dir'))
  if len(found)!=1:raise RuntimeError('Cannot identify one supported installed Manager; use INSTALL_DIR for a custom installation')
  ROOT=pathlib.Path(next(iter(found)));STATE=ROOT/'.upgrade'
 if not re.fullmatch(r'/[A-Za-z0-9_./-]+',str(ROOT)) or '..' in ROOT.parts:raise RuntimeError('Supported installation directory must be an absolute simple host path')
 STATE.mkdir(mode=0o700,exist_ok=True)
 STATE.chmod(0o700)
 DIAGNOSTIC=STATE/('diagnostic-'+time.strftime('%Y%m%dT%H%M%SZ',time.gmtime())+'-'+str(os.getpid())+'.jsonl')
 atom(DIAGNOSTIC,'')
 stage('Preflight and installation checks')
 lock=os.fdopen(int(os.environ['NYX_WEB_LOCK']),'a') if 'NYX_WEB_LOCK' in os.environ else open(STATE/'lock','a')
 try:fcntl.flock(lock,fcntl.LOCK_EX|fcntl.LOCK_NB)
 except BlockingIOError:raise RuntimeError('Another host updater or recovery process is already running')
 pending=STATE/'pending.json'
 if '--resume-vpn-agent' in sys.argv:
  if sys.argv[1:]!=['--resume-vpn-agent']:raise RuntimeError('Agent recovery must run separately')
  resume_vpn();return
 if '--restore-backup' in sys.argv:
  if pending.exists():raise RuntimeError('An interrupted upgrade must be recovered first')
  at=sys.argv.index('--restore-backup');backup=pathlib.Path(sys.argv[at+1]).resolve()
  if backup.parent!=STATE.resolve():raise RuntimeError('Select a backup belonging to this installation')
  m=json.loads((backup/'manifest.json').read_text())
  if pathlib.Path(m['backup']).resolve()!=backup:raise RuntimeError('Backup identity differs')
  if os.environ.get('NYXGUARD_AUTO_YES')!='1':
   with open('/dev/tty','r') as tty_input, open('/dev/tty','w') as tty:
    tty.write('Restore this pre-upgrade backup? Later application writes will be lost. [y/N] ');tty.flush()
    if tty_input.readline().strip().lower() not in ('y','yes'):log('Recovery cancelled.');return
  m['phase']='applying';save(m);restore(m);return
 if pending.exists():
  m=json.loads(pending.read_text())
  failed_stage='Backup: interrupted operation' if m['phase']!='applying' else 'Application: interrupted operation'
  try:restore(m)
  except BaseException:
   public_failure(m,failed_stage,'recovery_incomplete');raise
  public_failure(m,failed_stage,'rollback_verified' if m['phase']=='applying' else 'services_restarted')
  if '--recover-only' in sys.argv:return
 if '--recover-only' in sys.argv:return
 cfg=config();manager=cid('nyxguard-manager');current=version(manager)
 explicit_refresh='--refresh-6.0.0' in sys.argv[1:]
 if explicit_refresh and (sys.argv[1:]!=['--refresh-6.0.0'] or current!='6.0.0'):
  raise RuntimeError('The 6.0.0 refresh requires a published 6.0.0 installation and the official target image')
 target='6.0.0' if explicit_refresh else (os.environ.get('FORCE_TAG') or latest()).removeprefix('v')
 refresh=current==target=='6.0.0'
 if refresh:
  installed_image=inspect(manager)['Image']
  if installed_image==CORRECTED_600_IMAGE:
   log('Already running the corrected Manager 6.0.0 image. No application or storage changes required.');return
  if installed_image not in (WITHDRAWN_600_IMAGE,PREVIOUS_600_IMAGE,LAST_OFFICIAL_600_IMAGE):
   raise RuntimeError('Installed 6.0.0 Manager image is outside the verified refresh scope')
 log('Installed Manager: '+current+'; target release: '+target)
 if os.environ.get('NYX_WEB_PIN') and current!=os.environ['NYX_WEB_FROM']:raise RuntimeError('Installed release changed')
 if not refresh and semver(current)==semver(target):log('Already current. No application or storage changes required.');return
 if semver(target)<semver(current):raise RuntimeError('Only forward upgrades are supported')
 services=['db','nyxguard-manager']
 agent=compose('ps','-aq','vpn-client-agent',capture=True).strip() if 'vpn-client-agent' in cfg['services'] else ''
 if not agent and (STATE/'vpn-expected').exists():
  raise RuntimeError('vpn-client-agent missing. Verify provisioning. If permanently disabled, remove the vpn-expected marker after reviewing startup configuration.')
 if agent:
  vpn_preflight(agent,manager)
  if not pathlib.Path('/dev/net/tun').exists():raise RuntimeError('Installed VPN Agent requires a usable TUN device')
  services.append('vpn-client-agent')
 m={'services':services,'current':current,'target':target,'database_id':cid('db')}
 health(m)
 image,policy,preflight=prepare_release(current,target,manager,refresh)
 report('Dependencies')
 agent_ref,agent_image=prepare_agent(policy,bool(agent)) if 'vpn-client-agent' in cfg['services'] else (None,None)
 access_transition=image['Config'].get('Labels',{}).get('org.nyxguard.access-credential-format')=='1'
 access_credentials=None
 access_identity=None
 legacy_auth=None
 legacy_auth_transition=semver(current)[0]==5 and semver(target)[0]==6
 refs=image.get('RepoDigests') or []
 accepted=next((r for r in refs if r.startswith('nyxmael/nyxguardmanager@sha256:')),None)
 if not accepted:
  raise RuntimeError('Official image has no verified registry digest')
 if target=='6.0.1':accepted='nyxmael/nyxguardmanager@'+ACCEPTED_601_IMAGE
 if target=='6.0.2':accepted='nyxmael/nyxguardmanager@'+ACCEPTED_602_IMAGE
 if target=='6.0.3':accepted='nyxmael/nyxguardmanager@'+ACCEPTED_603_IMAGE
 if target=='6.0.4':accepted='nyxmael/nyxguardmanager@'+ACCEPTED_604_IMAGE
 if os.environ.get('NYX_WEB_PIN'):accepted='nyxmael/nyxguardmanager@'+os.environ['NYX_WEB_PIN']
 if target=='6.0.5':accepted='nyxmael/nyxguardmanager@'+ACCEPTED_605_IMAGE
 if target=='6.0.7':accepted='nyxmael/nyxguardmanager@'+ACCEPTED_607_IMAGE
 if target=='6.0.8':accepted='nyxmael/nyxguardmanager@'+ACCEPTED_608_IMAGE
 if target=='6.0.6':accepted='nyxmael/nyxguardmanager@'+ACCEPTED_606_IMAGE
 cs=[inspect(cid(s)) for s in services]
 installed_manager=next(c for c in cs if c['Id']==manager)
 nginx_startup_mount=reviewed_nginx_startup_mount(cfg['services']['nyxguard-manager'],image,installed_manager,policy)
 if nginx_startup_mount:m['legacy_nginx_startup']=nginx_startup_mount
 m['diagnostic_image']=next(c.get('Image') for c in cs if c['Id']==manager)
 database=next(c for c in cs if c['Id']==m['database_id'])
 database_target=prepare_database_image(policy,preflight,database)
 if database_target:configure_database({'services':{'db':dict(cfg['services']['db'])}},policy,preflight,database,database_target)
 engine_fs,engine_space=engine_copy_space(policy,preflight,database)
 m['database_image']=database['Image']
 m['database_mounts']=sorted((x['Type'],x['Source'],x['Destination'],x.get('RW',False))for x in database['Mounts'])
 m['database_reconfigured']=False
 # Existing image identities and all persistent mount paths are recorded once.
 volume_names=set();storage=[];files=[str(ROOT/'docker-compose.yml'),str(ROOT/'.env')]
 if (ROOT/'.version').exists():files.append(str(ROOT/'.version'))
 if (ROOT/'docker-compose.vpn.yml').exists():files.append(str(ROOT/'docker-compose.vpn.yml'))
 if nginx_startup_mount:files.append(nginx_startup_mount['source'])
 skip={'/run/nyxguard-storage','/var/run/docker.sock','/etc/localtime','/host/proc/net/arp'}
 vault=None
 for c in cs:
  for mt in c['Mounts']:
   if mt['Destination'] in skip:continue
   if mt['Type']=='volume':
    volume_names.add(mt['Name'])
    if c['Id']==manager and mt['Destination']=='/data':m['diagnostic_volume']=mt['Name']
    if mt['Source'] not in storage:storage.append(mt['Source'])
   elif mt['Type']=='bind':
    p=pathlib.Path(mt['Source'])
    if p.is_file():
     if str(p) not in files:files.append(str(p))
     if mt['Destination']=='/run/nyxguard-licensing/vault.key':vault=str(p)
    elif p.is_dir():
     if str(p) not in storage:storage.append(str(p))
    else:raise RuntimeError('Persistent bind mount is unavailable')
 if not vault or not volume_names:raise RuntimeError('Persistent licensing key and named application volumes are required')
 allcs=docker('ps','-aq',capture=True).split()
 owned={c['Id'] for c in cs}
 for c in allcs:
  try:other=inspect(c)
  except RuntimeError:
   # Ephemeral unrelated containers may exit between inventory and inspection.
   # Ignore only an identity independently confirmed absent; other failures fail closed.
   remaining=docker('ps','-aq','--no-trunc',capture=True).split()
   if not any(value.startswith(c) for value in remaining):continue
   raise
  if other['Id'] not in owned and any(x.get('Name') in volume_names or x['Source'] in storage for x in other['Mounts']):raise RuntimeError('Persistent storage is shared by another container; stop and review ownership')
 report('Capacity',volumes=len(storage))
 names={'/data':'Manager','/etc/letsencrypt':'TLS','/var/lib/mysql':'MariaDB','/etc/wireguard':'VPN'}
 resources={x['Source']:names.get(x['Destination'],'Storage') for c in cs for x in c['Mounts']}
 total=0
 for p in storage:total+=int(run(['du','-sb',p],capture=True).split()[0])
 # Backup + verification extraction + recovery headroom + target image download.
 backup_space=total*3+2*1024**3
 if engine_fs and engine_fs.stat().st_dev==STATE.stat().st_dev:
  backup_space+=engine_space
 elif engine_fs:
  require_capacity(engine_space,shutil.disk_usage(engine_fs).free,'transactional table conversion')
 require_capacity(backup_space,shutil.disk_usage(STATE).free,'verified backup and migration workspace')
 if os.environ.get('NYXGUARD_AUTO_YES')!='1':
  try:
   with open('/dev/tty','r') as tty_input, open('/dev/tty','w') as tty:
    tty.write('Upgrade '+current+' to '+target+'? Services will pause for backup and migrations. [y/N] ');tty.flush()
    if tty_input.readline().strip().lower() not in ('y','yes'):log('Upgrade cancelled.');return
  except OSError:raise RuntimeError('Confirmation requires a terminal; use NYXGUARD_AUTO_YES=1 only for unattended operation')
 backup=STATE/('backup-'+time.strftime('%Y%m%dT%H%M%SZ',time.gmtime()))
 backup.mkdir(mode=0o700);(backup/'files').mkdir(mode=0o700)
 m.update(backup=str(backup),storage=storage,files=files,volume_names=sorted(volume_names),phase='stopping',hashes={})
 save(m)
 # Save the single recovery runner and guard systemd startup. A reboot after a
 # hard interruption restores the pre-migration backup before ordinary startup.
 shutil.copy2(__file__,STATE/'runner.py');os.chmod(STATE/'runner.py',0o700)
 unit=next((p for p in pathlib.Path('/etc/systemd/system').glob('*manager.service') if ('WorkingDirectory='+str(ROOT)) in p.read_text()),None)
 if unit:
  override=pathlib.Path(str(unit)+'.d')/'upgrade-recovery.conf';override.parent.mkdir(exist_ok=True)
  base='/usr/bin/docker compose --project-directory '+str(ROOT)+' --env-file '+str(ROOT/'.env')+' -f '+str(ROOT/'docker-compose.yml')
  lifecycle=STATE/'vpn_lifecycle.py'
  start=base+' up -d --no-recreate db nyxguard-manager'
  stop=base+' stop'
  if agent:
   atom(lifecycle,'"""One bounded systemd transaction for a provisioned, namespace-sharing Agent."""\nimport fcntl\nimport json\nfrom pathlib import Path\nimport subprocess\nimport sys\nimport time\n\nROOT = Path(__file__).resolve().parent.parent\nSTATE = ROOT / \'.upgrade\'\nHOLD = STATE / \'vpn-admin-stop\'\nAGENT = \'vpn-client-agent\'\nMANAGER = \'nyxguard-manager\'\n\n\ndef docker(*args):\n    return subprocess.check_output([\'/usr/bin/docker\', *args], text=True, timeout=90).strip()\n\n\ndef compose(*args):\n    files = [\'-f\', str(ROOT/\'docker-compose.yml\')]\n    if (ROOT/\'docker-compose.vpn.yml\').exists():\n        files.extend([\'-f\', str(ROOT/\'docker-compose.vpn.yml\')])\n    return docker(\'compose\', \'--project-directory\', str(ROOT), \'--env-file\', str(ROOT/\'.env\'), *files, *args)\n\n\ndef container(service):\n    ids = compose(\'ps\', \'-aq\', service).split()\n    if len(ids) != 1:\n        raise SystemExit(service + \' missing or ambiguous. Check Compose and provisioning before startup.\')\n    return json.loads(docker(\'inspect\', ids[0]))[0]\n\n\ndef healthy(service, seconds, expected):\n    end = time.monotonic() + seconds\n    previous = None\n    while True:\n        c = container(service)\n        if c[\'Id\'] != expected:\n            raise SystemExit(service + \' changed during startup. Review the replacement.\')\n        state = c[\'State\']\n        status = state.get(\'Health\', {}).get(\'Status\', \'unknown\')\n        sample = state[\'Status\'], status\n        if sample != previous:\n            print(service, *sample, flush=True)\n            previous = sample\n        if sample == (\'running\', \'healthy\'):\n            return c\n        if state[\'Status\'] in (\'exited\', \'dead\', \'paused\') or time.monotonic() >= end:\n            raise SystemExit(service + \' readiness failed. Inspect service health and retry the unit after correction.\')\n        time.sleep(2)\n\n\ndef lifecycle(action):\n    if action == \'stop\':\n        # Capture an operator stop before Compose stops the whole project.\n        if container(AGENT)[\'State\'][\'Running\']:\n            HOLD.unlink(missing_ok=True)\n        else:\n            HOLD.touch(mode=0o600)\n        compose(\'stop\')\n        return\n    if action != \'start\':\n        raise SystemExit(\'Expected start or stop\')\n    compose(\'up\', \'-d\', \'--no-recreate\', \'db\', MANAGER)\n    agent = container(AGENT)\n    if HOLD.exists() and not agent[\'State\'][\'Running\']:\n        print(\'vpn-client-agent held after prior stop. Use an explicit container start to resume.\')\n        return\n    manager = healthy(MANAGER, 300, container(MANAGER)[\'Id\'])\n    current = container(AGENT)\n    if (agent[\'Id\'] != current[\'Id\'] or\n            current[\'HostConfig\'][\'NetworkMode\'] != \'container:\' + manager[\'Id\']):\n        raise SystemExit(\'vpn-client-agent namespace mismatch. Review Manager replacement before recreating the Agent.\')\n    if not current[\'State\'][\'Running\']:\n        if current[\'State\'][\'Status\'] not in (\'created\', \'exited\') or agent[\'State\'][\'FinishedAt\'] != current[\'State\'][\'FinishedAt\']:\n            raise SystemExit(\'vpn-client-agent changed state. Check for an administrative stop.\')\n        docker(\'start\', current[\'Id\'])\n    elif namespace(current) != namespace(manager):\n        # A plain Manager restart can rotate its netns without changing its ID.\n        # Restart only the still-running, pinned peer, once per startup.\n        print(\'vpn-client-agent stale namespace. Rejoining current Manager.\', flush=True)\n        docker(\'restart\', current[\'Id\'])\n    ready = healthy(AGENT, 120, current[\'Id\'])\n    manager = healthy(MANAGER, 0, manager[\'Id\'])\n    if namespace(ready) != namespace(manager):\n        raise SystemExit(\'vpn-client-agent network namespace is stale. Review the Manager lifecycle.\')\n    HOLD.unlink(missing_ok=True)\n\n\ndef namespace(c):\n    return Path(\'/proc\', str(c[\'State\'][\'Pid\']), \'ns/net\').stat().st_ino\n\n\nif __name__ == \'__main__\':\n    with (STATE/\'lock\').open(\'a\') as lock:\n        fcntl.flock(lock, fcntl.LOCK_EX | fcntl.LOCK_NB)\n        if (STATE/\'pending.json\').exists():\n            raise SystemExit(\'Resolve interrupted upgrade before ordinary service startup.\')\n        lifecycle(sys.argv[1])\n')
   atom(STATE/'vpn-expected','enabled')
   start='/usr/bin/python3 '+str(lifecycle)+' start'
   stop='/usr/bin/python3 '+str(lifecycle)+' stop'
  atom(override,'[Service]\nExecStartPre=/usr/bin/python3 '+str(STATE/'runner.py')+' --recover-only\nExecStart=\nExecStart='+start+'\nExecStop=\nExecStop='+stop+'\n')
  run(['systemctl','daemon-reload'])
 prepare_watch(installed_manager)
 # Baseline after stopping write-producing Manager and Agent, before stopping DB.
 stage('Backup: pausing application writes and capturing the database baseline')
 try:
  report('Stop writers',agent=bool(agent))
  compose('stop','-t','60',*[s for s in services if s!='db'])
  open_watch()
  import datetime
  stopped=inspect(manager)['State']['FinishedAt']
  stop_time=int(datetime.datetime.fromisoformat(stopped.replace('Z','+00:00')).timestamp())
  report('Database snapshot',stopped=stop_time,agent=bool(agent))
  db=inspect(m['database_id'])
  # Capture SQL through an ephemeral read-only process in the old image, sharing
  # only the existing DB network; no replacement stack or cloned database.
  helper='nyxguard-baseline-'+backup.name+'-'+str(os.getpid())
  m['baseline_helper']=helper;save(m)
  try:
   baseline=cold_snapshot(manager,db,helper,access_transition,legacy_auth_transition)
   access_credentials=baseline.pop('accessCredentials',None)
   access_identity=baseline.pop('accessCredentialIdentity',None)
   legacy_auth=baseline.pop('legacyAuth',None)
   if legacy_auth_transition and legacy_auth is None:
    raise RuntimeError('Historical authentication baseline unavailable')
   if access_transition and (access_credentials is None or access_identity is None):
    raise RuntimeError('Access Policy credential baseline unavailable')
   m['baseline']=baseline
  except BaseException as primary:
   try:cleanup_baseline(m)
   except BaseException as cleanup:
    diagnostic('baseline-cleanup-failed',errorType=type(cleanup).__name__,reason=failure_reason(cleanup),originalErrorType=type(primary).__name__,originalReason=failure_reason(primary))
   raise
  else:cleanup_baseline(m)
  require_source(policy,current,target,m['baseline'],refresh)
  if any(m['baseline'][key]!=preflight[key] for key in ('migrations','tableEngines','databaseVersion','innodbAvailable')):
   raise RuntimeError('Database prerequisites changed after upgrade preflight')
  report('Stop database')
  compose('stop','-t','120','db')
  if inspect(m['database_id'])['State']['ExitCode']!=0:raise RuntimeError('Database did not shut down cleanly; cold backup refused')
  for c in cs:
   if inspect(c['Id'])['State']['Running']:raise RuntimeError('Services are still writing; backup refused')
  old=json.loads(json.dumps(cfg))
  for svc in services:
   old['services'][svc]['image']=inspect(cid(svc))['Image']
  if nginx_startup_mount and not nginx_startup_mount['mounted']:
   # Match the running source. Its saved Compose file retains the dormant declaration.
   saved_manager=old['services']['nyxguard-manager']
   saved_manager['volumes']=[mount for mount in saved_manager['volumes'] if mount['target']!=nginx_startup_mount['target']]
  atom(backup/'rollback-compose.json',json.dumps(old))
  for i,p in enumerate(files):shutil.copy2(p,backup/'files'/str(i))
  if nginx_startup_mount:
   saved_startup=backup/'files'/str(files.index(nginx_startup_mount['source']))
   if sha(saved_startup)!=nginx_startup_mount['sha256']:raise RuntimeError('Reviewed NGINX startup override changed during backup')
  stage('Backup: archiving and verifying persistent storage')
  for i,p in enumerate(storage):
   log('Persistent storage archive '+str(i+1)+' of '+str(len(storage)))
   archive=backup/(str(i)+'.tar')
   m['hashes'][archive.name]=verified_archive(archive,p,i+1,len(storage),resources.get(p,"Storage"))
  report('Check files')
  for p in backup.rglob('*'):
   if p.is_file() and str(p.relative_to(backup)) not in m['hashes']:m['hashes'][str(p.relative_to(backup))]=sha(p)
  m['phase']='backed_up';atom(backup/'manifest.json',json.dumps(m));save(m)
 except BaseException as primary:
  # Keep recovery pending until restarted services have passed health checks.
  failed_stage=OPERATION
  try:restore(m)
  except BaseException as recovery:
   public_failure(m,failed_stage,'recovery_incomplete')
   diagnostic('backup-recovery-failed',errorType=type(recovery).__name__,reason=failure_reason(recovery),originalErrorType=type(primary).__name__,originalReason=failure_reason(primary))
   raise RuntimeError('Backup failed ('+type(primary).__name__+'); service recovery failed ('+type(recovery).__name__+'). Recovery remains pending; review the root-only diagnostic log.') from recovery
  public_failure(m,failed_stage,'services_restarted')
  raise
 try:
  stage('Recovery point verified')
  stage('Release: configuring the verified target image')
  new=json.loads(json.dumps(cfg));manager_config=new['services']['nyxguard-manager'];manager_config['image']=accepted
  if nginx_startup_mount:
   manager_config['volumes']=[mount for mount in manager_config['volumes'] if mount['target']!=nginx_startup_mount['target']]
  host_observation=image['Config'].get('Labels',{}).get('org.nyxguard.host-observation')=='1'
  if host_observation:
   socket_paths={'/run/docker.sock','/var/run/docker.sock'}
   volumes=manager_config.get('volumes',[])
   manager_config['volumes']=[v for v in volumes if v['target'] not in socket_paths and v.get('source') not in socket_paths]
   socket_group=str(os.stat('/var/run/docker.sock').st_gid)
   if 'group_add' in manager_config:
    manager_config['group_add']=[g for g in manager_config['group_add'] if str(g)!=socket_group]
  if semver(target)>=(5,0,17):
   maintenance=ROOT/'.maintenance'
   if maintenance.is_symlink():raise RuntimeError('Maintenance directory must not be a symlink')
   maintenance.mkdir(mode=0o700,exist_ok=True)
   socket_dir=maintenance/'run'
   if socket_dir.is_symlink():raise RuntimeError('Maintenance socket directory must not be a symlink')
   try:
    socket_dir.mkdir(mode=0o755)
   except FileExistsError:
    if not socket_dir.is_dir():raise RuntimeError('Maintenance socket path is not a directory')
   else:
    # Ensure Manager can traverse this dedicated bind even from a restrictive root umask.
    socket_dir.chmod(0o755)
   volumes=new['services']['nyxguard-manager'].setdefault('volumes',[])
   volumes[:]=[v for v in volumes if not (isinstance(v,dict)and v.get('target')=='/run/nyxguard-storage')]
   volumes.append({'type':'bind','source':str(socket_dir),'target':'/run/nyxguard-storage','read_only':True})
  if agent_ref:new['services']['vpn-client-agent']['image']=agent_ref
  for k in ('NPM_BUILD_VERSION','NPM_BUILD_COMMIT','NPM_BUILD_DATE'):new['services']['nyxguard-manager'].get('environment',{}).pop(k,None)
  database=inspect(m['database_id'])
  m['database_reconfigured']=configure_database(new,policy,m['baseline'],database,database_target)
  m['database_image']=database['Image']
  m['database_active_image']=database_target[1] if database_target else m['database_image']
  m['database_mounts']=sorted((x['Type'],x['Source'],x['Destination'],x.get('RW',False))for x in database['Mounts'])
  m['phase']='applying';save(m)
  atom(ROOT/'docker-compose.yml',json.dumps(new))
  if (ROOT/'docker-compose.vpn.yml').exists():(ROOT/'docker-compose.vpn.yml').unlink()
  report('Start database')
  if m.get('database_reconfigured'):
   compose('up','-d','--no-deps','db');m['database_active_id']=cid('db');save(m)
  else:compose('start','db')
  report('Start Manager')
  close_watch()
  compose('up','-d','--no-deps','nyxguard-manager')
  # Recreate the Agent in the new Manager network namespace with existing storage.
  stage('Starting services')
  if agent:report('Start VPN')
  if agent:compose('up','-d','--no-deps','--force-recreate','vpn-client-agent')
  health(m,policy.get('readiness'))
  verify_database_identity(m)
  if agent_image and inspect(cid('vpn-client-agent'))['Image']!=agent_image:
   raise RuntimeError('Running Agent differs from the accepted official image')
  if policy.get('database',{}).get('trafficEngine')=='InnoDB' and not snapshot(cid('nyxguard-manager'))['innodbAvailable']:raise RuntimeError('Required transactional engine is unavailable')
  if version(cid('nyxguard-manager'))!=target:raise RuntimeError('Running application version differs from target')
  if inspect(cid('nyxguard-manager'))['Image']!=image['Id']:raise RuntimeError('Running Manager differs from accepted image')
  stage('Acceptance: verifying schema and persistent data')
  baseline=m['baseline']
  if access_transition:
   verify_access_transition(cid('nyxguard-manager'),access_credentials)
   access_credentials=None
   baseline={**baseline,'tables':{**baseline['tables'],'access_list_auth':access_identity}}
   log('Access Policy credential transition verified.')
  after=snapshot(cid('nyxguard-manager'),baseline)
  if legacy_auth_transition:
   verify_legacy_auth(cid('nyxguard-manager'),legacy_auth,after['tables'].get('auth'))
   baseline={**baseline,'tables':{**baseline['tables'],'auth':legacy_auth['expected']}}
   legacy_auth=None
   log('Historical authentication transition verified.')
  if database_target and not after['databaseVersion'].startswith(database_target[2]+'-MariaDB'):
   raise RuntimeError('Running MariaDB version differs from the verified release policy')
  if len(after['migrations'])!=policy['schema']:raise RuntimeError('Required database migrations are incomplete')
  if refresh and after['migrations']!=baseline['migrations']:
   raise RuntimeError('Same-version refresh changed the installed migration history')
  if any(after['tableEngines'].get(table)!='InnoDB'
         for table in policy.get('database',{}).get('transactionalTables',[])):
   raise RuntimeError('Required transactional tables were not converted to InnoDB')
  preservation(baseline,after)
  attached={x['Name'] for svc in services for x in inspect(cid(svc))['Mounts'] if x['Type']=='volume'}
  if attached!=volume_names:raise RuntimeError('Persistent Docker volume identities changed')
  if nginx_startup_mount and any(mount['Destination']==nginx_startup_mount['target'] for mount in inspect(cid('nyxguard-manager'))['Mounts']):
   raise RuntimeError('The legacy NGINX startup mount still masks packaged startup')
  if sha(pathlib.Path(vault))!=m['hashes']['files/'+str(files.index(vault))]:raise RuntimeError('Licensing vault key changed')
  report('Data verified')
  atom(ROOT/'.version',target+'\n')
  atom(backup/'result.json',json.dumps({'result':'success','from':current,'to':target,'image':accepted,'database_container_preserved':not m.get('database_reconfigured',False),'volumes_preserved':True,'legacy_nginx_startup_mount_removed':bool(nginx_startup_mount)}))

  if semver(target)>=(5,0,17):
   installer=ROOT/'.maintenance'/'install-storage-host.py'
   if host_observation:
    source=docker('create','--network','none','--no-healthcheck',image['Id'],capture=True).strip()
    try:docker('cp',source+':/app/internal/install-storage-host.py',str(installer))
    finally:docker('rm','-v',source)
    run(['python3',str(installer),str(ROOT),cid('nyxguard-manager'),image['Id']])
   else:
    docker('cp',cid('nyxguard-manager')+':/app/internal/install-storage-host.py',str(installer))
    run(['python3',str(installer),str(ROOT),cid('nyxguard-manager')])
  pending.unlink();report('Completed');log('Upgrade successful: '+current+' -> '+target+'. Persistent storage preserved; database engine prerequisites verified.')
  log('Verified Manager image: '+accepted)
 except BaseException as primary:
  failed_stage=OPERATION
  diagnostic('upgrade-failed',errorType=type(primary).__name__,errno=getattr(primary,'errno',None),reason=failure_reason(primary))
  log('Upgrade failed during '+OPERATION+': '+failure_reason(primary)+'; beginning rollback.')
  try:restore(m)
  except BaseException as recovery:
   public_failure(m,failed_stage,'recovery_incomplete')
   diagnostic('rollback-failed',errorType=type(recovery).__name__,errno=getattr(recovery,'errno',None),originalErrorType=type(primary).__name__,reason=failure_reason(recovery),originalReason=failure_reason(primary))
   raise RuntimeError('Upgrade failed ('+type(primary).__name__+'); rollback verification failed ('+type(recovery).__name__+'). Recovery remains pending; review the root-only diagnostic log.') from recovery
  public_failure(m,failed_stage,'rollback_verified')
  raise

if __name__=='__main__':
 import atexit
 atexit.register(close_watch)
 def interrupted(sig,frame):raise RuntimeError('Upgrade interrupted')
 signal.signal(signal.SIGTERM,interrupted);signal.signal(signal.SIGINT,interrupted);signal.signal(signal.SIGHUP,interrupted)
 try:main()
 except BaseException as e:
  diagnostic('failed',errorType=type(e).__name__,errno=getattr(e,'errno',None),reason=failure_reason(e))
  log('ERROR: '+str(e) if isinstance(e,RuntimeError) else 'ERROR: Upgrade failed ('+type(e).__name__+'). Review the root-only recovery record.');sys.exit(1)
NYXGUARD_HOST_UPGRADE_PY
python3 "$runner" "$@"
