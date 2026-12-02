#!/usr/bin/env python3
"""Source-to-native checked shifts through real calls/spills and three build paths.
Removing an effectful shift or capturing aliased counts too late must fail.
"""
from pathlib import Path
import argparse,json,os,random,re,struct,subprocess,tempfile
ROOT=Path(__file__).resolve().parents[2]
def norm(x,ty):
 w=int(ty[1:]);x&=(1<<w)-1
 return x-(1<<w) if ty[0]=='i' and x>>(w-1) else x
def model(x,n,ty,pressure):
 w=int(ty[1:]);y=x;c=n;held=[norm(x^((k+1)*12345),ty) for k in range(12)] if pressure else []
 for _ in range(5):
  old=y;c=(c+1)&(w-1);y=norm((y<<c)^old,ty);c=y&(w-1);y=norm(y>>c,ty)
 result=y^c
 for v in held:result^=v
 if pressure:result^=23
 return norm(result,ty)
def main():
 ap=argparse.ArgumentParser();ap.add_argument('--output',type=Path,default=ROOT/'evidence/r137/contexts.json');a=ap.parse_args();programs=checks=panics=0;profiles=[];rng=random.Random(137)
 with tempfile.TemporaryDirectory(prefix='kru-r137-context-') as td:
  d=Path(td);src=d/'case.kru';out=d/'case.elf'
  def check(text,status=0,assertions=1):
   nonlocal programs,checks,panics
   src.write_text(text);first=None;programs+=1
   for mode,env in [('fast-build',{}),('fast-build',{'KRU_FUSED':'0'}),('build',{})]:
    p=subprocess.run([ROOT/'kru',mode,src,out],capture_output=True,env=os.environ|env,timeout=15);assert p.returncode==0,(mode,p.stderr,text)
    if mode=='fast-build':
     if first is None:first=out.read_bytes()
     else:assert first==out.read_bytes(),'fused/standalone image mismatch'
    p=subprocess.run([out],capture_output=True,timeout=5);assert p.returncode==status,(mode,status,p.returncode,p.stderr,text)
    if status==101:assert p.stderr.startswith(b'kru:');panics+=1
    else:checks+=assertions
   return first
  for ty in ('i32','u32','i64','u64'):
   w=int(ty[1:]);mask=(1<<w)-1
   for pressure in (False,True):
    held=''.join(f'let a{k}:=x^{(k+1)*12345}{ty};' for k in range(12)) if pressure else ''
    suffix=''.join(f'^a{k}' for k in range(12)) if pressure else ''
    delay=f'fn delay(n:i32)->{ty}{{if n<=0{{ret 17{ty}}}ret delay(n-1)+3{ty}}}' if pressure else ''
    extra=f'let z:=delay(2);' if pressure else ''
    if pressure:suffix+='^z'
    calc=f'fn calc(x:{ty},n:{ty})->{ty}{{{held}var y:=x;var c:=n;var i:=0;while i<5{{let old:=y;c=(c+1{ty})&{w-1}{ty};y=(y<<c)^old;c=y&{w-1}{ty};y=y>>c;i+=1}}{extra}ret y^c{suffix}}}'
    pairs=[(norm(v,ty),n) for v,n in [(0,0),(1,w-1),(mask,1),(1<<(w-1),0)]]+[(norm(rng.getrandbits(w),ty),rng.randrange(w)) for _ in range(12)]
    assertions=''.join(f'assert_equal(calc({x}{ty},{n}{ty}),{model(x,n,ty,pressure)}{ty});' for x,n in pairs)
    image=check(delay+calc+'pub fn main()->i32{'+assertions+'ret 0}',assertions=len(pairs))
    path=d/'inspect.elf';path.write_bytes(image);off=0x209+struct.unpack_from('<i',image,0x205)[0];dis=subprocess.check_output(['objdump','-D','-b','binary','-m','i386:x86-64',f'--start-address={off}',path],text=True)
    target=re.search(r'\s(?:call|jmp)\s+(0x[0-9a-f]+)',dis);assert target,dis;off=int(target[1],16)
    body=subprocess.check_output(['objdump','-D','-b','binary','-m','i386:x86-64',f'--start-address={off}',path],text=True);body=body[:re.search(r'\bret\b',body).end()]
    shifts=[line for line in body.splitlines() if re.search(r'\t(?:shl|sar|shr)\s',line)];assert shifts,body
    allocated=sum(not bool(re.search(r',%[er]ax\b',line)) for line in shifts)
    assert allocated,(ty,pressure,'no reachable allocated shift',body)
    if pressure:
     assert re.search(r'\bpush\s+%r(?:bx|1[2-5])\b',body),(ty,'callee bank not reached',body)
     assert re.search(r'-0x[0-9a-f]+\(%rbp\)',body),(ty,'spill pressure not reached',body)
    profiles.append(dict(type=ty,bank='callee' if pressure else 'caller',allocated_shifts=allocated,rax_fallback_shifts=len(shifts)-allocated))
   # Even a dead output must keep an invalid shift's observable panic.
   for op in ('<<','>>'):
    for form in ('literal','mutable','parameter','dead'):
     bound=-1 if ty[0]=='i' else w
     calc=(f'let c:={bound}{ty};'+(f'c={bound}{ty};' if form=='mutable' else '')) if form in ('literal','mutable') else ''
     if form=='mutable':calc=calc.replace('let c:=','var c:=')
     c='c' if form in ('literal','mutable') else 'n'
     expr=f'let unused:=x{op}{c};ret 0{ty}' if form=='dead' else f'ret x{op}{c}'
     text=f'fn bad(x:{ty},n:{ty})->{ty}{{{calc}{expr}}}pub fn main()->i32{{let z:=bad(7{ty},{bound}{ty});ret cast<i32>(z)}}'
     check(text,101)
 result=dict(source_programs=programs,full_width_assertions=checks,panic_executions=panics,paths=['fused','standalone','linked'],profiles=profiles,seed=137,failures=[])
 a.output.parent.mkdir(parents=True,exist_ok=True);a.output.write_text(json.dumps(result,indent=2)+'\n');print(json.dumps(result))
if __name__=='__main__':main()
