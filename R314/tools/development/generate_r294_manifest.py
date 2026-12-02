#!/usr/bin/env python3
"""Offline R294 manifest and unchanged R294-generation link inventory.

This is an unsigned integrity consistency audit, not a signature.
"""
import hashlib,json,os,stat
from pathlib import Path
root=Path(__file__).resolve().parents[2]
# The active production generation is still R284, and verify_tree.py
# intentionally reads this symlink inventory.
skip={'SHA256SUMS','KIT.json','R294_SYMLINKS.json'}

def hash_file(p):
 h=hashlib.sha256()
 with p.open('rb') as f:
  for b in iter(lambda:f.read(1024*1024),b''):h.update(b)
 return h.hexdigest()

def main():
 files=[];links={}
 for dirname,dirs,names in os.walk(root,followlinks=False):
  dirs[:]=sorted(x for x in dirs if x!='__pycache__')
  for name in sorted([*dirs,*names]):
   p=Path(dirname)/name;rel=p.relative_to(root).as_posix()
   if p.is_symlink():links[rel]=os.readlink(p)
   elif p.is_file() and rel not in skip:
    if name.endswith(('.pyc','.pyo')) or name.startswith('.candidate.'):
     raise ValueError(f'unclean build artifact found: {rel}')
    files.append({'path':rel,'bytes':p.stat().st_size,'mode':stat.S_IMODE(p.stat().st_mode),'sha256':hash_file(p)})
 files.sort(key=lambda x:x['path'])
 linkfile=root/'R294_SYMLINKS.json'
 linkfile.write_text(json.dumps(dict(sorted(links.items())),indent=2,sort_keys=True)+'\n')
 files.append({'path':linkfile.name,'bytes':linkfile.stat().st_size,'mode':stat.S_IMODE(linkfile.stat().st_mode),'sha256':hash_file(linkfile)})
 files.sort(key=lambda x:x['path'])
 meta={'version':'R294','release_status':'Native scalar CFG SSA construction, direct Machine emission and atomic anonymous output publication; full language parity and Kru v1 incomplete','base':'Kru R293 Native Unified Working Kit','file_count':len(files),'symlink_count':len(links),'content_bytes':sum(f['bytes'] for f in files),'files':files}
 (root/'KIT.json').write_text(json.dumps(meta,separators=(',',':'))+'\n')
 records=[(v['path'],v['sha256']) for v in files]+[('KIT.json',hash_file(root/'KIT.json'))]
 (root/'SHA256SUMS').write_text(''.join(f'{digest}  {path}\n' for path,digest in sorted(records)))
 print('R294 sealed',len(records),'regular file hashes,',len(links),'links')
if __name__=='__main__':main()
