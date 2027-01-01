#!/usr/bin/python3
"""Read-only public system indicators for the pre-login greeter."""
import json,time,os,shutil
from pathlib import Path
out=Path('/run/frost-greeter-status');out.mkdir(exist_ok=True)
def cpu():
 a=list(map(int,Path('/proc/stat').read_text().splitlines()[0].split()[1:]));return sum(a[:8]),a[3]+a[4]
previous=cpu()
while True:
 time.sleep(3);total,idle=cpu();dt=total-previous[0];pct=100*(1-(idle-previous[1])/dt) if dt else 0;previous=(total,idle)
 mem={l.split(':')[0]:int(l.split()[1]) for l in Path('/proc/meminfo').read_text().splitlines() if len(l.split())>=2}
 disk=shutil.disk_usage('/');uptime=int(float(Path('/proc/uptime').read_text().split()[0]));hours=uptime//3600;mins=uptime%3600//60
 d={'cpu':f'{pct:.1f}%','memory':f'{100*(1-mem["MemAvailable"]/mem["MemTotal"]):.1f}%','disk':f'{100*disk.used/disk.total:.1f}%','uptime':f'{hours}h {mins}m'}
 p=out/'status.json.tmp';p.write_text(json.dumps(d)+'\n');p.chmod(0o644);p.replace(out/'status.json')
