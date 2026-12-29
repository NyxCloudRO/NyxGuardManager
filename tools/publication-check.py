#!/usr/bin/env python3
"""Verify current publication contracts and source dependencies without deployment."""
import hashlib,json,pathlib,re,shlex,subprocess,sys
ROOT=pathlib.Path(__file__).resolve().parents[1]
def git(*args):return subprocess.check_output(['git','-C',str(ROOT),*args]).decode()
errors=[];warnings=[]
def require(condition,message):
 if not condition:errors.append(message)
version=(ROOT/'.version').read_text().strip();policy_file=ROOT/f'release-source/{version}/internal/release-policy.json';policy=json.loads(policy_file.read_text());agent=policy['agent']
# Allow the official ISO-dated 6.0.6 changelog heading. Keep operational timestamps intact.
publication_date=re.compile(r'\b(?:20\d\d[-./]\d\d?[-./]\d\d?|\d\d?[./-]\d\d?[./-]20\d\d|(?:\d{1,2} )?(?:Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Oct|Nov|Dec)[a-z]* (?:\d{1,2},? )?20\d\d)\b',re.I)
for document in (ROOT/'CHANGELOG.md', ROOT/'README.md', ROOT/f'release-source/{version}/RELEASE-NOTES.md'):
 for line in document.read_text().splitlines():
  if re.match(r'^#{1,6}\s|^\s*(?:release date|published|released on)\b',line,re.I):
   if document.name=="CHANGELOG.md" and line=="## 6.0.6 — 2026-12-29":continue
   require(not publication_date.search(line),f'{document.name}: use version and title without publication date')

require(policy['version']==version,'Current release policy differs from .version')
compose=(ROOT/'docker-compose.yml').read_text();readme=(ROOT/'README.md').read_text()
images=set(re.findall(r'^\s*image:\s*([^\s]+)',compose,re.MULTILINE))
manager=f'nyxmael/nyxguardmanager:{version}'
agent_image=policy.get('agentImage') or f'nyxmael/nyxguardmanager-vpn-agent:{agent}'
database=policy.get('database',{}).get('image')
require(any(re.fullmatch(re.escape(manager)+r'@sha256:[a-f0-9]{64}',ref) for ref in images),
        'Compose Manager version and registry digest are required')
require(agent_image in images,'Compose Agent image differs from release policy')
require(database in images,'Compose database image differs from release policy')
require('(docker-compose.yml)' in readme,'README must link to the current Compose references')
for name in ['upgrade/README.md','release-source/README.md']:
 require(f'Current Manager release: **{version}**' in (ROOT/name).read_text(),f'{name}: current release overview is stale')
for name in ['install.sh','update.sh']:
 require(subprocess.run(['bash','-n',str(ROOT/name)]).returncode==0,f'{name} syntax failed')
updater=(ROOT/'update.sh').read_text()
manifest=json.loads((ROOT/'release-manifest.json').read_text())
digest=manifest['manager']['image'].partition('@')[2]
require(manifest['format']=='nyxguard-current-distribution-v1'
        and manifest['manager']['version']==version and manifest['github']['officialTag']==version
        and manifest['github']['distributionBranch']=='main','Current distribution metadata differs from .version')
require(re.fullmatch(r'sha256:[a-f0-9]{64}',digest) and f'{manager}@{digest}' in images
        and f"ACCEPTED_606_IMAGE='{digest}'" in updater
        and f'image_ref+="@{digest}"' in (ROOT/'install.sh').read_text(),
        'Installer, updater, Compose and distribution metadata must pin the same Manager digest')
require(manifest['agent']['image']==agent_image and manifest['database']['image']==database
        and manifest['database']['schema']==policy['schema'],'Distribution dependencies differ from release policy')
checksums=dict((name,value) for value,name in (line.split() for line in (ROOT/'SHA256SUMS').read_text().splitlines()))
dashboard='monitoring/grafana/'+manifest['grafana']['asset']
dashboard_alias='monitoring/grafana/nyxguard-main.json'
distribution_files={'install.sh','update.sh','docker-compose.yml','release-manifest.json',dashboard,dashboard_alias}
portable=json.loads((ROOT/dashboard).read_text())
require(portable['description'].startswith(f"Dashboard {manifest['grafana']['version']}.") and
        (ROOT/dashboard).read_bytes()==(ROOT/dashboard_alias).read_bytes(),
        'Grafana download, manifest version and dashboard alias differ')
require(set(checksums)==distribution_files and set(manifest['sha256'])==distribution_files-{'release-manifest.json'},
        'Current distribution checksum inventory differs')
for name in distribution_files:
 actual=hashlib.sha256((ROOT/name).read_bytes()).hexdigest()
 require(checksums.get(name)==actual and (name=='release-manifest.json' or manifest['sha256'].get(name)==actual),
         f'{name}: current distribution checksum differs')
for name in ('README.md','docs/installation.md','docs/vpn-client.md','docs/proxmox-lxc-vpn.md'):
 doc=(ROOT/name).read_text()
 require(not re.search(r'nyxmael/nyxguardmanager:(?:v?[45]\.\d+\.\d+)|\bAPP_TAG=v?[45]\.\d+\.\d+',doc),
         f'{name}: historical Manager pin in current instructions')
require(readme.count('<p align="center">')>=3 and readme.count('<table>')==3,
        'README requires the centered banner, badges and links and the three presentation tables')
# The current updater is self-contained. Historical bootstrap files remain only
# for historical runbooks; their checksums are not current updater dependencies.
start=updater.index('#!/usr/bin/env python3',updater.index('NYXGUARD_HOST_UPGRADE_PY'))
end=updater.index('\nNYXGUARD_HOST_UPGRADE_PY\n',start)
try:compile(updater[start:end],'host-upgrade','exec')
except SyntaxError:require(False,'Embedded host updater Python syntax failed')
for command in ['install.sh','update.sh']:
 require('https://raw.githubusercontent.com/NyxCloudRO/NyxGuardManager/main/'+command+' | bash' in readme,f'Canonical root {command} instruction missing')
 require('https://raw.githubusercontent.com/NyxCloudRO/NyxGuardManager/main/'+command+' | sudo bash' in readme,f'Canonical sudo {command} instruction missing')
files=git('ls-files').splitlines()
for name in files:
 if pathlib.PurePosixPath(name).name=='Dockerfile' or pathlib.PurePosixPath(name).name.startswith('Dockerfile.'):
  p=ROOT/name
  for line in p.read_text().splitlines():
   if line.startswith('FROM ') and 'nyxguardmanager:' in line and not 'nyxmael/' in line:warnings.append(f'{name}: historical build requires a documented local base image; retain pending reproducibility review')
   if not line.startswith(('COPY ','ADD ')) or '--from=' in line:continue
   args=shlex.split(line)[1:];args=[x for x in args if not x.startswith('--')]
   for source in args[:-1]:
    if '$' in source or source.startswith(('http:','https:')):continue
    if source=='sanitized-rootfs.tar' and (p.parent/'build-release.py').exists():continue
    candidates=[ROOT/source,p.parent/source]
    # Versioned overlay builds use their version directory as the context,
    # including Dockerfiles nested under task/final/security directories.
    parts=pathlib.PurePosixPath(name).parts
    if len(parts)>2 and parts[0]=='release-source':
     candidates.append(ROOT/parts[0]/parts[1]/source)
    require(any(x.exists() or list(x.parent.glob(x.name)) for x in candidates),f'{name}: missing build input {source}')
 if name.endswith('.md') and (ROOT/name).exists():
  text=(ROOT/name).read_text()
  for target in re.findall(r'!?\[[^\]]*\]\(([^)]+)\)',text):
   target=target.split(' "',1)[0].strip('<>');path=target.split('#',1)[0]
   if not path or re.match(r'(?:https?:|mailto:|app:)',path):continue
   require(((ROOT/name).parent/path).exists(),f'{name}: missing relative link target {path}')
print('\n'.join('REVIEW: '+x for x in warnings))
for error in errors:print('FAIL: '+error)
if errors:sys.exit(1)
result=subprocess.run([sys.executable,str(ROOT/'tools/publication-hygiene.py'),*sys.argv[1:]])
print(f'Publication dependency/version checks: {"PASS" if result.returncode==0 else "FAIL"}; current Manager {version}, Agent {agent}')
sys.exit(result.returncode)
