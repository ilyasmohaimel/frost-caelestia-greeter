#!/usr/bin/python3
"""Install the validated theme without stopping or switching the running login manager."""
from pathlib import Path
import shutil,subprocess,datetime,json,os,pwd,grp
assert os.geteuid()==0
os.umask(0o022)
R=Path(__file__).resolve().parent
subprocess.run(['systemctl','is-active','--quiet','plasmalogin.service'],check=True)
B=Path('/var/backups/frost-greeter')/datetime.datetime.now().strftime('%Y%m%d-%H%M%S');B.mkdir(parents=True,mode=0o700)
paths=['/etc/systemd/system/display-manager.service','/etc/sddm.conf','/etc/sddm.conf.d','/etc/systemd/system/sddm.service.d','/etc/frost-greeter-recovery.json','/usr/share/sddm/themes/frost-caelestia','/home/lookfrost/.local/bin/frost-theme-hook','/home/lookfrost/.local/bin/frost-greeter-assets','/home/lookfrost/.config/systemd/user/frost-greeter-assets.service','/home/lookfrost/.config/systemd/user/frost-greeter-assets.path']
manifest={}
for name in paths:
 p=Path(name);manifest[name]={'existed':p.exists() or p.is_symlink()}
 if p.exists() or p.is_symlink():
  q=B/name.lstrip('/');q.parent.mkdir(parents=True,exist_ok=True)
  if p.is_symlink():q.symlink_to(os.readlink(p))
  elif p.is_dir():shutil.copytree(p,q,symlinks=True)
  else:shutil.copy2(p,q)
(B/'manifest.json').write_text(json.dumps(manifest,indent=2)+'\n')
def install(src,dst,mode=0o644):
 p=Path(dst);p.parent.mkdir(parents=True,exist_ok=True);shutil.copyfile(src,p);os.chown(p,0,0);p.chmod(mode)
T=Path('/usr/share/sddm/themes/frost-caelestia')
shutil.copytree(R/'theme',T,dirs_exist_ok=True)
for p in [T,*T.rglob('*')]:
 os.chown(p,0,0);p.chmod(0o755 if p.is_dir() else 0o644)
(T/'theme.conf').write_text('[General]\nAssetRoot=/var/lib/frost-greeter/assets\nDefaultUser=lookfrost\n')
for src,name in [('recover.py','frost-greeter-recover'),('status.py','frost-greeter-status')]:
 install(R/src,'/usr/local/libexec/'+name,0o755)
for name in ['frost-greeter-fallback.service','frost-greeter-guard.timer','frost-greeter-guard.service','frost-greeter-status.service']:
 install(R/'install'/name,'/etc/systemd/system/'+name)
install(R/'install'/'sddm-recovery.conf','/etc/systemd/system/sddm.service.d/90-frost-recovery.conf')
install(R/'install'/'90-frost-caelestia.conf','/etc/sddm.conf.d/90-frost-caelestia.conf')
p=Path('/etc/frost-greeter-recovery.json');p.write_text(json.dumps({'current':'sddm.service','previous':'plasmalogin.service'})+'\n');p.chmod(0o644)
Path('/var/lib/frost-greeter').mkdir(exist_ok=True)
u=pwd.getpwnam('lookfrost');gid=grp.getgrnam('sddm').gr_gid
p=Path('/var/lib/frost-greeter/assets');p.mkdir(exist_ok=True);os.chown(p,u.pw_uid,gid);p.chmod(0o755)
p=Path('/var/lib/frost-greeter');p.mkdir(exist_ok=True);p.chmod(0o755)
(p/'backup-path').write_text(str(B)+'\n')
subprocess.run(['systemctl','daemon-reload'],check=True)
subprocess.run(['systemctl','enable','--now','frost-greeter-status.service'],check=True)
print('Installed without switching the running greeter. Backup:',B)
