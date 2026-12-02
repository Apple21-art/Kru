#!/usr/bin/env python3
"""An unrelated stale temp name must not force native numeric failure."""
from pathlib import Path
from concurrent.futures import ThreadPoolExecutor
import argparse,json,os,struct,subprocess as S,tempfile
R=Path(__file__).resolve().parents[2]
p=argparse.ArgumentParser();p.add_argument('--cli',type=Path,default=R/'kru');a=p.parse_args();cli=a.cli.resolve()
with tempfile.TemporaryDirectory(prefix='kru-num-temp165-') as td:
 d=Path(td);x=d/'a';y=d/'b';out=d/'sum';x.write_bytes(struct.pack('<4d',1,2,3,4));y.write_bytes(struct.pack('<4d',5,6,7,8));wanted=struct.pack('<4d',6,8,10,12)
 n=len(os.fsencode(out))+25;suffix=''.join('0123456789abcdef'[(n>>(4*i))&15] for i in range(16));stale=out.with_name(out.name+'.kru-tmp-'+suffix);stale.write_bytes(b'unrelated-existing-temp')
 env=dict(os.environ,PATH='/nonexistent')
 def invoke(_):
  q=S.run([cli,'numeric','f64-add',x,y,out],capture_output=True,env=env,timeout=30);assert q.returncode==0,(q.returncode,q.stderr);assert out.read_bytes()==wanted;return q.returncode
 invoke(0)
 with ThreadPoolExecutor(max_workers=8) as pool:results=list(pool.map(invoke,range(32)))
 assert stale.read_bytes()==b'unrelated-existing-temp'
 assert {q.name for q in d.glob('sum.kru-tmp-*')}=={stale.name}
 print(json.dumps(dict(status='PASS',successful_calls=1+len(results),workers=8,stale_file_preserved=True)))
