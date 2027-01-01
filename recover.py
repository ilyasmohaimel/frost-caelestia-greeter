#!/usr/bin/python3
"""Restore the previous login manager if the first SDDM boot never reaches a desktop."""
import json,subprocess,sys
from pathlib import Path

def run(*args):
    return subprocess.run(args,text=True,check=True,capture_output=True).stdout
cfg=json.loads(Path('/etc/frost-greeter-recovery.json').read_text())
marker=Path('/var/lib/frost-greeter/needs-validation')
manual='--restore' in sys.argv
if not manual and not marker.exists():
    raise SystemExit(0)
# Refuse to replace a login manager while any normal graphical user is signed in.
for line in run('loginctl','list-sessions','--no-legend','--no-pager').splitlines():
    session=line.split()[0]
    props={}
    for item in run('loginctl','show-session',session,'-p','User','-p','Type','-p','Class','-p','State').splitlines():
        key,_,value=item.partition('=');props[key]=value
    if int(props.get('User','0'))>=1000 and props.get('Class')=='user' and props.get('Type') in ('wayland','x11') and props.get('State')!='closing':
        if manual:
            print('A graphical session is running. Log out before restoring the login manager.');raise SystemExit(1)
        marker.unlink(missing_ok=True)
        run('systemctl','disable','--now','frost-greeter-guard.timer')
        print('Desktop login verified; first-boot recovery guard retired.');raise SystemExit(0)
# Poll during the first five minutes so even a short successful login retires the guard.
if '--guard' in sys.argv and float(Path('/proc/uptime').read_text().split()[0]) < 300:
    print('Waiting for the first graphical login.');raise SystemExit(0)
current=cfg['current'];previous=cfg['previous']
# Keep the guard armed if any required operation fails.
run('systemctl','disable',current)
run('systemctl','enable','--force',previous)
run('systemctl','stop',current)
run('systemctl','start',previous)
marker.unlink(missing_ok=True)
run('systemctl','disable','--now','frost-greeter-guard.timer')
print('Restored '+previous+'; no authenticated desktop was running.')
