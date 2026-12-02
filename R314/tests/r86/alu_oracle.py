#!/usr/bin/env python3
"""R86 independent ALU immediate encoding differential oracle.
Uses only host-side test instrumentation; regular Kru has no such dependency.
"""
import json, random, tempfile
from pathlib import Path
from cost_oracle import ROOT,OLD,NEW,TYPES,cmd,norm,load

SEED=860087

def main():
 rnd=random.Random(SEED)
 factors=(0,1,2,3,7,31,63,125,127,128,129,255,256,1024,32767,-1,-2,-7,-127,-128,-129)
 shapes=('fast','branch')
 report={'seed':SEED,'cases':[],'full_width_calls':0,'smaller':0,'equal':0,'larger':0}
 with tempfile.TemporaryDirectory(prefix='kru-r86-alu-') as t:
  d=Path(t)
  for typ in TYPES:
   w=int(typ[1:]);mask=(1<<w)-1
   ops=['+','-']+(['&','^','|'] if w==32 else [])
   xs=[norm(v,typ) for v in (0,1,2,127,128,255,256,mask,mask-1,1<<(w-1),1<<(w-1)-1,0xdeadbeef)]
   xs += [norm(rnd.getrandbits(w),typ) for _ in range(72)]
   for op in ops:
    for factor in factors:
     if factor<0 and typ[0]=='u':continue
     # 32-bit bitwise semantics are exact modulo 2^32.
     for shape in shapes:
      expr=f'x {op} {factor}{typ}'
      body=f'ret {expr}' if shape=='fast' else f'if c>0 {{ret {expr}}} else {{ret {expr}}}'
      params=f'x:{typ}' if shape=='fast' else f'c:i32,x:{typ}'
      src=d/'x.kru';src.write_text(f'pub fn main()->i32 {{ret 0}}\nfn tested({params})->{typ} {{{body}}}\n')
      cmd(ROOT/'kru','typed-ssa',src,d/'x.ssa')
      cmd(ROOT/'kru','ssa-machine',d/'x.ssa',d/'x.machine')
      data=(d/'x.machine').read_bytes()
      old,new=cmd(OLD,input=data),cmd(NEW,input=data)
      om,of,_=load(old,typ,shape);nm,nf,_=load(new,typ,shape)
      count=0
      for x in xs:
       expected=norm({'+':lambda a,b:a+b,'-':lambda a,b:a-b,
                      '&':lambda a,b:a&b,'^':lambda a,b:a^b,'|':lambda a,b:a|b}[op](x,factor),typ)
       for c in ((-1,0,1) if shape=='branch' else (None,)):
        args=(x,) if c is None else (c,x)
        actual=(of(*args),nf(*args))
        assert actual==(expected,expected),(typ,op,shape,factor,args,expected,actual)
        count+=2
      del of,nf;om.close();nm.close()
      delta=len(new)-len(old)
      assert delta<=0,(typ,op,shape,factor,delta)
      report['smaller' if delta<0 else 'equal' if delta==0 else 'larger']+=1
      report['full_width_calls']+=count
      report['cases'].append({'type':typ,'operation':op,'factor':factor,'shape':shape,'old_bytes':len(old),'new_bytes':len(new),'delta':delta,'calls':count})
      print('PASS',typ,op,factor,shape,'delta',delta,'calls',count,flush=True)
 (ROOT/'docs/verification/r86/alu-oracle.json').write_text(json.dumps(report,indent=2)+'\n')
 print('PASS ALU',len(report['cases']),'cases',report['full_width_calls'],'comparisons',report['smaller'],'smaller',report['equal'],'equal',flush=True)

if __name__=='__main__':main()
