#!/usr/bin/python3
"""Export data-only greeter assets as the desktop user; never export session data."""
from pathlib import Path
from PIL import Image,ImageOps
import json,os,sys,tempfile,time,subprocess
h=Path.home();out=Path(sys.argv[1]) if len(sys.argv)>1 else Path('/var/lib/frost-greeter/assets');out.mkdir(parents=True,exist_ok=True)
s=json.loads((h/'.local/state/caelestia/scheme.json').read_text())
colours={k:'#'+v for k,v in s['colours'].items() if len(v)==6 and all(c in '0123456789abcdefABCDEF' for c in v)}
# Normalize local raster assets so the greeter never loads user-provided SVG/QML or URLs.
wall=Path((h/'.local/state/caelestia/wallpaper/path.txt').read_text().strip())
for src,name,size in [(wall,'wallpaper.png',(1920,1080)),(h/'.face','avatar.png',(600,600))]:
 if not src.exists():continue
 with Image.open(src) as im:
  im=ImageOps.exif_transpose(im).convert('RGB');im.thumbnail(size,Image.Resampling.LANCZOS)
  temp=out/(name+'.tmp');im.save(temp,'PNG');temp.chmod(0o644);temp.replace(out/name)
weather={}
try:
 result=subprocess.run(['qs','-c','caelestia','ipc','call','weather','status'],capture_output=True,text=True,timeout=2)
 w=json.loads(result.stdout)
 if w.get('loaded'):weather={k:w[k] for k in ['temperature','windSpeed','windUnit']}
except (subprocess.SubprocessError,ValueError,KeyError):pass
p=out/'appearance.json.tmp';p.write_text(json.dumps({'palette':colours,'mode':s['mode'],'weather':weather,'updatedAt':int(time.time()),'version':str(time.time_ns())})+'\n');p.chmod(0o644);p.replace(out/'appearance.json')
print('Exported wallpaper, avatar and palette only:',out)
