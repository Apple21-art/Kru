#!/usr/bin/env python3
"""Offline packaging-only SHA-256 and symlink inventory for R283.

Not run by Kru at compile time. This is NOT a signature or power-loss durability.
"""
import hashlib
import json
import os
import stat
from pathlib import Path
root=Path(__file__).resolve().parents[2]
skip={'SHA256SUMS','KIT.json','R283_SYMLINKS.json'}

def hash_file(p):
 h=hashlib.sha256()
 with p.open('rb') as stream:
  while True:
   data=stream.read(1024*1024)
   if not data:break
   h.update(data)
 return h.hexdigest()

def inventory():
 entries=[];links={}
 for dirname,dirs,files in os.walk(root,followlinks=False):
  dirs[:]=sorted(x for x in dirs if x!='__pycache__')
  for name in sorted([*dirs,*files]):
   p=Path(dirname)/name;rel=p.relative_to(root).as_posix()
   if p.is_symlink(): links[rel]=os.readlink(p)
   elif p.is_file() and rel not in skip:
    entries.append({'path':rel,'bytes':p.stat().st_size,'mode':stat.S_IMODE(p.stat().st_mode),'sha256':hash_file(p)})
 entries.sort(key=lambda x:x['path'])
 return entries,dict(sorted(links.items()))

def main():
 files,links=inventory()
 symlink_file=root/'R283_SYMLINKS.json'
 symlink_file.write_text(json.dumps(links,indent=2,sort_keys=True)+'\n')
 files.append({'path':symlink_file.name,'bytes':symlink_file.stat().st_size,'mode':stat.S_IMODE(symlink_file.stat().st_mode),'sha256':hash_file(symlink_file)})
 files.sort(key=lambda x:x['path'])
 meta={'version':'R283','release_status':'Native two-way SSA PHI Machine CFG ELF linker, bounded executable oracle; NOT full function codegen or Kru v1','base':'Kru R282 Native Machine PHI Working Kit','file_count':len(files),'symlink_count':len(links),'content_bytes':sum(v['bytes'] for v in files),'files':files}
 (root/'KIT.json').write_text(json.dumps(meta,separators=(',',':'))+'\n')
 records=[(v['path'],v['sha256']) for v in files]+[('KIT.json',hash_file(root/'KIT.json'))]
 (root/'SHA256SUMS').write_text(''.join(f'{digest}  {path}\n' for path,digest in sorted(records)))
 print('Sealed',len(records),'regular-file hashes,',len(links),'links')
if __name__=='__main__':main()
