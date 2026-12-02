"""Whole-program source, static-link, memory and runtime scorecard for R307."""
from pathlib import Path
import argparse
import importlib.util
import json
import os
import tempfile

ROOT=Path(__file__).resolve().parents[2]
spec=importlib.util.spec_from_file_location('affine_calls_306',ROOT/'benchmarks/r306/calls.py')
old=importlib.util.module_from_spec(spec)
spec.loader.exec_module(old)
KERNELS=dict(old.KERNELS)
specs={'weighted_recursive':(True,5,3,7,13),
       'weighted_iterative':(False,5,3,7,13),
       'weighted_logarithmic':(None,5,3,7,13)}
for name,(recursive,p,q,b,m) in specs.items():
    if recursive is True:
        kf=f'fn seq(n:i32)->i32{{if n<2{{ret n*{m}+{b};}}ret {p}*seq(n-1)+{q}*seq(n-2);}}'
        cf=f'static u32 seq(u32 n){{if(n<2)return n*{m}u+{b}u;return {p}u*seq(n-1)+{q}u*seq(n-2);}}'
    elif recursive is False:
        kf=f'fn seq(n:i32)->i32{{var a:i32={b};var b:i32={m+b};var i:i32=0;while i<n{{let t:i32={p}*b+{q}*a;a=b;b=t;i=i+1;}}ret a;}}'
        cf=f'static u32 seq(u32 n){{u32 a={b}u,b={m+b}u;for(u32 i=0;i<n;++i){{u32 t={p}u*b+{q}u*a;a=b;b=t;}}return a;}}'
    else:
        # Right-to-left powering of a 2x2 matrix on a vector, independently
        # expressible in both source languages and distinct from R307's emitter.
        kf=f'''fn seq(n:i32)->i32{{
           var a:i32={p};var b:i32={q};var c:i32=1;var d:i32=0;
           var x:i32={m+b};var y:i32={b};var e:i32=n;
           while e>0{{
             if (e&1)==1{{let t:i32=a*x+b*y;y=c*x+d*y;x=t;}}
             let w:i32=a*a+b*c;let h:i32=a*b+b*d;let z:i32=c*a+d*c;
             d=c*b+d*d;a=w;b=h;c=z;e=e>>1;
           }}ret y;}}'''
        cf=f'''static u32 seq(u32 n){{
           u32 a={p},b={q},c=1,d=0,x={m+b},y={b};
           while(n){{if(n&1){{u32 t=a*x+b*y;y=c*x+d*y;x=t;}}
           u32 w=a*a+b*c,h=a*b+b*d,z=c*a+d*c;d=c*b+d*d;a=w;b=h;c=z;n>>=1;}}return y;}}'''
    km='var x:i32=getc()&255;for i in 0..8192{let perm:i32=(x>>19)&7;for j in 0..8{x=(x*33)^seq(9+(perm^j));}}ret show(x);'
    cm='u32 x=getbyte()&255;for(u32 i=0;i<8192;++i){u32 perm=(x>>19)&7;for(u32 j=0;j<8;++j)x=(x*33u)^seq(9+(perm^j));}return show(x);'
    KERNELS[name]=(kf,km,cf,cm)

def oracle(name,byte):
    if name not in specs:return old.oracle(name,byte)
    _,p,q,b,m=specs[name]
    seq=[b,m+b]
    for n in range(2,17):seq.append((p*seq[-1]+q*seq[-2])&0xffffffff)
    x=byte&255
    for _ in range(8192):
        perm=(x>>19)&7
        for j in range(8):x=((x*33)^seq[9+(perm^j)])&0xffffffff
    return x

if __name__=='__main__':
    parser=argparse.ArgumentParser()
    parser.add_argument('--rounds',type=int,default=21)
    parser.add_argument('--output',type=Path,required=True)
    parser.add_argument('--cases',nargs='+',choices=sorted(KERNELS))
    args=parser.parse_args()
    if args.rounds<1:parser.error('positive round count required')
    selected={k:KERNELS[k] for k in args.cases} if args.cases else KERNELS
    with tempfile.TemporaryDirectory(prefix='kru307-score-') as tmp:
        result=old.suite.base.compare(Path(tmp),args.rounds,'r306',selected,oracle,old.suite.memory_at_input)
    if set(selected)&set(specs):
        seq=[7,20]
        for n in range(2,17):seq.append((5*seq[-1]+3*seq[-2])&0xffffffff)
        histograms={}
        for initial in (1,6,255):
            counts=[0]*8
            x=initial
            for _ in range(8192):
                perm=(x>>19)&7
                for j in range(8):
                    slot=perm^j
                    counts[slot]+=1
                    x=((x*33)^seq[9+slot])&0xffffffff
            assert counts==[8192]*8
            histograms[str(initial)]=counts
        result['weighted_argument_counts_for_n_9_through_16']=histograms
    args.output.write_text(json.dumps(result,indent=2)+'\n')
