#!/usr/bin/env python3
"""Native unchanged/namespace-alias tail contract, before Bash integration."""
from pathlib import Path
import argparse,json,subprocess as S,tempfile,os
R=Path(__file__).resolve().parents[2]
ap=argparse.ArgumentParser();ap.add_argument('--helper',type=Path,default=R/'compiler/prebuilt/kru-modules165.elf');a=ap.parse_args()
cases=[
 ('unchanged','use std::math;\nfn f()->i32{ret 0}\n','standard','',1,[],b'fn f()->i32{ret 0}\n'),
 ('namespace','use std::math as r;\nfn f()->u64{ret r::abs(0u64)}// r::comment\n','root','',1,['r','math::real160::bits'],b'fn f()->u64{ret math::real160::bits::abs(0u64)}// r::comment\n'),
 ('boundary','//prefix\nfn f()->u64{let ar:=0u64;ret ar::x()+r::x()+math::r::x()+r::x()}','standard','',1,['r','math::target'],b'fn f()->u64{let ar:=0u64;ret ar::x()+math::target::x()+math::r::x()+math::target::x()}\n'),
 ('no-self-rescan','//prefix\nfn f()->u64{ret r::x()}\n','root','',1,['r','r::inner'],b'fn f()->u64{ret r::inner::x()}\n'),
 ('sequential','//prefix\nfn f()->u64{ret a::x()+b::x()}\n','root','',1,['a','b::inner','b','math::target'],b'fn f()->u64{ret math::target::inner::x()+math::target::x()}\n'),
 ('comment-dot','//prefix\nfn f()->u64{ret r::x()}// r.x()\n','root','',1,['r','math::target'],b'fn f()->u64{ret math::target::x()}// r.x()\n'),
 ('qualified-library','//prefix\nfn foo::x()->u64{ret r::x()}\n','library','foo',1,['r','math::target'],b'fn foo::x()->u64{ret math::target::x()}\n'),
 ('whitespace','//prefix\n \tpub fn main()->i32 {ret 0}\r\n','root','',1,[],b' \tpub fn main()->i32 {ret 0}\r\n'),
 ('fields','//prefix\nfn f()->u64{ret az.x+z::x(0u64)}\n','root','',1,['z','pair'],b'fn f()->u64{ret az.x+pair::x(0u64)}\n'),
 ('empty','','root','',0,[],b''),
]
with tempfile.TemporaryDirectory(prefix='kru-tail165-') as td:
 d=Path(td);f=d/'input';rows=[]
 for name,text,kind,ns,skip,aliases,want in cases:
  f.write_text(text);p=S.run([a.helper,f,kind,ns,str(skip),*[v for i in range(0,len(aliases),2) for v in (*aliases[i:i+2],'')]],capture_output=True,timeout=10)
  assert (p.returncode,p.stdout)==(0,want),(name,p.returncode,p.stdout,p.stderr,want)
  rows.append(name)
 for text,kind,ns,aliases in [('use std::math;\n','root','',[]),('fn f()->u64{ret a.x()}\n','root','',[]),('fn self::x()->u64{ret 0u64}\n','library','self',[]),('fn x()->u64{ret 0u64}\n','library','p',[]),('fn r()->u64{ret 0u64}\n','root','',['r','math::target']),('fn q::x()->u64{ret 0u64}\n','library','p',[]),('fn p::x()->u64{ret 0u64}\n','library','p',['p','other']),('fn p::x()->u64{ret r::x()}\n','library','p',['r','self::other'])]:
  f.write_text(text);p=S.run([a.helper,f,kind,ns,'0',*[v for i in range(0,len(aliases),2) for v in (*aliases[i:i+2],'')]],capture_output=True,timeout=10);assert p.returncode==2 and not p.stdout,(text,p.returncode,p.stdout)
 f.write_text('fn f()->u64{ret r (2u64)+r::other(3u64)} // r (4u64)\n')
 p=S.run([a.helper,f,'root','','0','r','math::target','math::target::only'],capture_output=True,timeout=10)
 assert (p.returncode,p.stdout)==(0,b'fn f()->u64{ret math::target::only(2u64)+math::target::other(3u64)} // r (4u64)\n'),('direct-alias',p.returncode,p.stdout)
 rows.append('direct-alias')
 for name,path in [('missing',d/'missing'),('symlink',d/'link'),('fifo',d/'fifo')]:
  if name=='symlink':path.symlink_to(f)
  if name=='fifo':os.mkfifo(path)
  p=S.run([a.helper,path,'root','','0'],capture_output=True,timeout=10);assert p.returncode==3 and not p.stdout,(name,p.returncode)
 print(json.dumps(dict(status='PASS',positive_cases=rows,fallback_cases=8,io_cases=3)))
