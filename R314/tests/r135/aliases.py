#!/usr/bin/env python3
"""Rotate aliases, changing counts, both GPR banks, and spill pressure.

All comparisons observe full-width values against an independent integer model.
The branch/loop body prevents a leaf wrapper from hiding the tested code path.
"""
from pathlib import Path
import argparse,json,os,random,re,struct,subprocess,tempfile
from rotates import model
ROOT=Path(__file__).resolve().parents[2]

def expected(x,n,w,left,pressure):
 mask=(1<<w)-1;y=x;c=n
 held=[x^((k+1)*12345) for k in range(12)] if pressure else []
 for _ in range(5):
  old=y
  c=model(y,c,w,left)             # result replaces the count
  y=model(c,c,w,left)^old        # value/count same; old source stays live
  oldc=c
  y=model(y,c,w,left)^oldc       # count stays live after destructive rotate
  c=(c+17)&mask                 # a different count on the next backedge
 result=y^c
 for value in held:result^=value
 if pressure:result^=23         # reachable recursive call selects callee bank
 return result&mask

def main():
 ap=argparse.ArgumentParser();ap.add_argument('--output',type=Path);a=ap.parse_args()
 rng=random.Random(135031);checks=0;programs=0;profiles=[]
 with tempfile.TemporaryDirectory(prefix='kru-r135-alias-') as td:
  d=Path(td);src=d/'alias.kru';out=d/'alias.elf'
  for w in (32,64):
   ty=f'u{w}';mask=(1<<w)-1
   for left in (True,False):
    rotate=('rotl' if left else 'rotr')+str(w)
    for pressure in (False,True):
     held=''.join(f'let a{k}:=x^{(k+1)*12345}{ty};' for k in range(12)) if pressure else ''
     suffix=''.join(f'^a{k}' for k in range(12)) if pressure else ''
     delay=f'fn delay(n:i32)->{ty}{{if n<=0{{ret 17{ty}}}ret delay(n-1)+3{ty}}}' if pressure else ''
     extra=f'let z:=delay(2);' if pressure else ''
     if pressure:suffix+='^z'
     calc=f'fn calc(x:{ty},n:{ty})->{ty}{{{held}var y:=x;var c:=n;var i:=0;while i<5{{let old:=y;c={rotate}(y,c);y={rotate}(c,c)^old;let oldc:=c;y={rotate}(y,c)^oldc;c+=17{ty};i+=1}}{extra}ret y^c{suffix}}}'
     pairs=[(0,0),(1,1),(mask,w),(1<<(w-1),mask),(mask-1,w+1),(0x123456789abcdef&mask,w-1)]+[(rng.getrandbits(w),rng.getrandbits(w)) for _ in range(10)]
     assertions=''.join(f'assert_equal(calc({x}{ty},{n}{ty}),{expected(x,n,w,left,pressure)}{ty});' for x,n in pairs)
     src.write_text(delay+calc+'pub fn main()->i32{'+assertions+'ret 0}')
     programs+=1;first=None
     for mode,extra_env in [('fast-build',{}),('fast-build',{'KRU_FUSED':'0'}),('build',{})]:
      p=subprocess.run([ROOT/'kru',mode,src,out],capture_output=True,env=os.environ|extra_env,timeout=20)
      assert p.returncode==0,(rotate,pressure,mode,p.stderr.decode())
      image=out.read_bytes()
      if mode=='fast-build':
       if first is None:
        first=image
        # Resolve calc through the first call from main, rather than decoding
        # ELF headers or constants as if they were reachable instructions.
        entry=0x209+struct.unpack_from('<i',image,0x205)[0]
        dis=subprocess.check_output(['objdump','-D','-b','binary','-m','i386:x86-64',f'--start-address={entry}',out],text=True)
        target=re.search(r'\s(?:call|jmp)\s+(0x[0-9a-f]+)',dis);assert target,dis
        off=int(target.group(1),16)
        body=subprocess.check_output(['objdump','-D','-b','binary','-m','i386:x86-64',f'--start-address={off}',out],text=True)
        # Calc is emitted before main and has exactly one exit. Include the
        # ret itself; subsequent functions are outside this profile.
        body=body[:re.search(r'\bret\b',body).end()]
        rotations=[line for line in body.splitlines() if re.search(r'\t(?:rol|ror)\s',line)]
        assert rotations,(rotate,pressure,'no reachable rotate',body)
        if pressure:
         assert re.search(r'\bpush\s+%r(?:bx|1[2-5])\b',body),(rotate,'callee bank not selected',body)
         assert re.search(r'-0x[0-9a-f]+\(%rbp\)',body),(rotate,'spill pressure not reached',body)
        else:
         assert any(not re.search(r'%[er]ax\b',line) for line in rotations),(rotate,'allocated GPR path not reached',rotations)
         assert not re.search(r'\bpush\s+%r(?:bx|1[2-5])\b',body),(rotate,'unexpected callee bank',body)
        profiles.append({'rotate':rotate,'bank':'callee' if pressure else 'caller','rotates':len(rotations),'allocated':sum(not bool(re.search(r'%[er]ax\b',line)) for line in rotations),'rax_fallback':sum(bool(re.search(r'%[er]ax\b',line)) for line in rotations)})
       else:assert first==image,(rotate,pressure,'fused/standalone bytes differ')
      p=subprocess.run([out],capture_output=True,timeout=5)
      assert p.returncode==0,(rotate,pressure,mode,p.returncode,p.stderr.decode())
      checks+=len(pairs)
 result={'source_programs':programs,'full_width_checks':checks,'paths':['fused','standalone','linked'],'profiles':profiles,'failures':[],'seed':135031}
 if a.output:a.output.parent.mkdir(parents=True,exist_ok=True);a.output.write_text(json.dumps(result,indent=2)+'\n')
 print(json.dumps(result))
if __name__=='__main__':main()
