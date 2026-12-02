#!/usr/bin/env python3
"""Native CLI source/output identity, atomic publication and mode contracts."""
from pathlib import Path
import argparse,concurrent.futures,json,os,subprocess,tempfile
R=Path(__file__).resolve().parents[2]
a=argparse.ArgumentParser();a.add_argument('--cli',type=Path,default=R/'kru');args=a.parse_args();cli=args.cli.resolve();rows=[]
with tempfile.TemporaryDirectory(prefix='kru-native-security165-') as td:
 d=Path(td);env=dict(os.environ,PATH='/nonexistent',TMPDIR=str(d));src=d/'main.kru';src.write_text('fn main()->i32{ret 7}\n');good=src.read_bytes();out=d/'program';sentinel=b'EXISTING OUTPUT\n'
 def invoke(name,cmd,want=0,extra=None):
  e=dict(env);e.update(extra or {});p=subprocess.run([str(cli),*map(str,cmd)],capture_output=True,env=e,timeout=60)
  assert (p.returncode==want if want is not None else p.returncode!=0),(name,p.returncode,p.stderr)
  assert not list(d.glob('*.kru-tmp-*')),(name,list(d.glob('*.kru-tmp-*')))
  rows.append(dict(name=name,status=p.returncode));return p
 invoke('source-identity',['fast-build',src,src],3);assert src.read_bytes()==good
 alias=d/'alias';os.link(src,alias);invoke('source-hardlink',['typed-hir',src,alias],3);assert src.read_bytes()==good;alias.unlink()
 alias.symlink_to(src);invoke('output-symlink',['build',src,alias],3);assert src.read_bytes()==good;alias.unlink()
 alias.symlink_to(src);invoke('input-symlink',['build',alias,out],2);alias.unlink()
 alias=d/'link.kru';alias.symlink_to(src);invoke('source-symlink',['build',alias,out],3);alias.unlink()
 fifo=d/'fifo.kru';os.mkfifo(fifo);invoke('source-fifo',['build',fifo,out],3)
 invoke('absent-parent',['fast-build',src,d/'absent/out'],3)
 out.write_bytes(sentinel);bad=d/'bad.kru';bad.write_text('fn main()->i32 { ret missing() }\n');invoke('syntax-atomic',['build',bad,out],None);assert out.read_bytes()==sentinel
 invoke('run-status',['run',src,'--','x'],7);assert not list(d.glob('kru-run-*'))
 invoke('explicit-run-status',['fast-run',src,out,'--','x','y'],7);assert out.exists()
 for name,extra in [('unfused',{'KRU_FUSED':'0'}),('files',{'KRU_STAGE_FLOW':'files'}),('native-files',{'KRU_NATIVE_FILES':'1'})]:
  invoke(name,['build',src,out],extra=extra);assert subprocess.run([str(out)]).returncode==7
 invoke('object',['object',src,d/'one.o']);assert (d/'one.o').stat().st_mode&0o111==0
 os.link(d/'one.o',d/'objalias');invoke('link-hardlink',['link',d/'objalias',d/'one.o'],3)
 (d/'linkalias').symlink_to(d/'one.o');invoke('link-input-symlink',['link',out,d/'linkalias'],3)
 # Duplicate strong definitions reach the native linker and preserve output.
 for n in [1,2,8]:invoke('link-count-'+str(n),['link',out,*([d/'one.o']*n)],None if n>1 else 0)
 # Eight valid native ELF objects use distinct global names and one entrypoint.
 template=bytes.fromhex((R/'tests/link37/fixtures/strong.o.hex').read_text());assert b'chosen\0' in template
 extras=[]
 for i in range(7):
  item=d/('aux'+str(i)+'.o');item.write_bytes(template.replace(b'chosen\0',('aux%03d'%i).encode()+b'\0'));extras.append(item)
 invoke('link-eight-valid',['link',out,d/'one.o',*extras]);assert subprocess.run([str(out)]).returncode==7
 invoke('link-too-many',['link',out,*([d/'one.o']*9)],2)
 def compile_one(i):
  target=d/('parallel-'+str(i));p=subprocess.run([str(cli),'build',str(src),str(target)],capture_output=True,env=env,timeout=60);assert p.returncode==0,(i,p.returncode,p.stderr);return target.read_bytes()
 with concurrent.futures.ThreadPoolExecutor(max_workers=4) as pool:outputs=list(pool.map(compile_one,range(8)))
 assert len(set(outputs))==1;assert not list(d.glob('*.kru-tmp-*'));rows.append(dict(name='concurrency-eight',status=0))
 print(json.dumps(dict(status='PASS',checks=len(rows),rows=rows),indent=2))
