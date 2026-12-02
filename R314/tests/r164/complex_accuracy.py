#!/usr/bin/env python3
"""Compiled Kru complex arithmetic, exact rational + high precision norm oracle.

The Python/assembly helpers only load/call/observe generated source machine code.
No Python complex arithmetic is used as the primary numerical reference.
"""
import argparse, json, math, random, struct, sys
from fractions import Fraction as F
from pathlib import Path
from complex_support import NativeComplex, bits, value, ROOT
sys.path.insert(0,str(ROOT.parents[1]/'dev-python160'))
import mpmath as mp
mp.mp.dps=180
MAX=float.fromhex('0x1.fffffffffffffp1023');MIN=float.fromhex('0x0.0000000000001p-1022')
EPS=F(1,2**52);QNAN=0x7ff8000000000000

def rounded(x):
    try:return float(x)
    except OverflowError:return math.copysign(math.inf,1 if x>0 else -1)
def exact(op,a,b):
    ar,ai,br,bi=map(F,[a.real,a.imag,b.real,b.imag])
    if op=='add':return ar+br,ai+bi
    if op=='sub':return ar-br,ai-bi
    if op=='scale':return ar*br,ai*br
    if op in {'mul','square'}:
        if op=='square':br,bi=ar,ai
        return ar*br-ai*bi,ar*bi+ai*br
    if op=='reciprocal':ar,ai,br,bi=F(1),F(0),ar,ai
    if op in {'div','reciprocal'}:
        n=br*br+bi*bi
        return (ar*br+ai*bi)/n,(ai*br-ar*bi)/n
    if op=='abs2':return (ar*ar+ai*ai,)
    if op in {'norm','abs'}:
        r=mp.sqrt((mp.mpf(ar.numerator)/ar.denominator)**2 + (mp.mpf(ai.numerator)/ai.denominator)**2)
        return (r,)
    raise ValueError(op)
def ratio(num,den):return float(num/den) if num else 0.
def mpfrac(x):return mp.mpf(x.numerator)/x.denominator if isinstance(x,F) else x

def corpus():
    v=[0.,MIN,2*MIN,float.fromhex('0x0.fffffffffffffp-1022'),float.fromhex('0x1p-1022'),1e-300,1e-200,1e-160,1e-100,1e-12,1.,math.nextafter(1.,math.inf),math.pi,1e100,1e160,1e200,1e300,MAX]
    rows=[]
    for x in v:
        for y in v:
            for s in [1.,-1.]:
                a=complex(x,s*y)
                for b in [complex(y,x),complex(-y,x),a,complex(1.,-1.)]:rows.append((a,b,'grid'))
    eps=2.**-52
    for x in [1e-300,1e-100,1.,1e100,1e300,MAX]:
        for y in [MIN,1e-300,1.,1e300,MAX]:
            rows.extend([(complex(x,y),complex(y,x),'mixed'),(complex(x,y),complex(y,-x),'mixed')])
    rows += [(complex(1+eps,1),complex(1-eps,1),'product_cancellation'),(complex(1,1+eps),complex(1,1-eps),'product_cancellation')]
    for n in range(52):
        x=math.ldexp(MIN,n)
        rows.extend([(complex(x,math.nextafter(x,math.inf)),complex(1.,-1.),'subnormal_ladder'),(complex(-x,x),complex(1e300,1e-300),'subnormal_ladder')])
    rng=random.Random(164164)
    def finite():
        x=math.ldexp(rng.uniform(1.,2.),rng.randrange(-1074,1024))
        return math.copysign(min(x,MAX),rng.choice([-1.,1.]))
    for _ in range(1200):rows.append((complex(finite(),finite()),complex(finite(),finite()),'random'))
    for _ in range(400):
        x,y=finite(),finite();a=complex(x,y)
        rows.extend([(a,a,'self'),(a,complex(y,x),'cancellation')])
    return rows

def main():
    parser=argparse.ArgumentParser();parser.add_argument('--output',type=Path,default=ROOT/'docs/evidence/r164/complex/accuracy.json');args=parser.parse_args()
    rows=corpus();summary={'oracle':{'arithmetic':'exact fractions of input binary64 values, correctly rounded by Python Fraction conversion','norm':'mpmath 180 decimal digits','execution':'release CLI fast-build, native generated Kru, assembly pair-register ABI observer','seed':164164},'corpus_pairs':len(rows),'operations':{},'failures':[]}
    for op in ['add','sub','scale','mul','div','square','reciprocal','norm','abs','abs2']:
        stat={'cases':0,'finite_components':0,'overflow_components':0,'underflow_components':0,'max_component_ulp':0.,'max_norm_error_units':0.,'worst_component':None,'worst_norm':None}
        with NativeComplex(op) as fn:
            for a,b,group in rows:
                if op=='div' and b==0j:continue
                if op=='reciprocal' and a==0j:continue
                refs=exact(op,a,b);raw=fn(a,b);raw=raw if isinstance(raw,tuple) else (raw,)
                got=tuple(map(value,raw));rr=tuple(rounded(r) for r in refs)
                stat['cases']+=1
                norm_scale=max((abs(r) for r in refs),default=F(0))
                unit=max(mp.mpf(MIN),mpfrac(norm_scale)*mp.mpf(2)**-52)
                ne=mp.mpf(0)
                for k,(g,r,rf) in enumerate(zip(got,refs,rr)):
                    if math.isinf(rf):
                        stat['overflow_components']+=1
                        if g!=rf:summary['failures'].append({'op':op,'group':group,'reason':'overflow mismatch','input':[a.real.hex(),a.imag.hex(),b.real.hex(),b.imag.hex()],'got':g.hex(),'reference':rf.hex()})
                        continue
                    if not math.isfinite(g):
                        summary['failures'].append({'op':op,'group':group,'reason':'nonfinite for finite rounded reference','input':[a.real.hex(),a.imag.hex(),b.real.hex(),b.imag.hex()],'got':g.hex(),'reference':rf.hex()});continue
                    stat['finite_components']+=1
                    if mpfrac(abs(r))<mp.mpf(float.fromhex('0x1p-1022')) and r:stat['underflow_components']+=1
                    ulp=abs(g-rf)/math.ulp(rf)
                    if ulp>stat['max_component_ulp']:
                        stat['max_component_ulp']=ulp;stat['worst_component']={'input':[a.real.hex(),a.imag.hex(),b.real.hex(),b.imag.hex()],'component':k,'got':g.hex(),'reference':rf.hex(),'group':group}
                    err=abs(mp.mpf(g)-mpfrac(r))/unit
                    ne+=err*err
                ne=float(mp.sqrt(ne))
                if ne>stat['max_norm_error_units']:
                    stat['max_norm_error_units']=ne;stat['worst_norm']={'input':[a.real.hex(),a.imag.hex(),b.real.hex(),b.imag.hex()],'got':[x.hex() for x in got],'reference':[x.hex() for x in rr],'group':group}
        summary['operations'][op]=stat
        print(op,stat['cases'],'component ulp',stat['max_component_ulp'],'norm units',stat['max_norm_error_units'],'failures',len(summary['failures']),flush=True)
    args.output.parent.mkdir(parents=True,exist_ok=True);args.output.write_text(json.dumps(summary,indent=2,allow_nan=False)+'\n')
    assert not summary['failures'],summary['failures'][:3]
    # Empirical regression bounds; these do not assert a universal accuracy theorem.
    assert all(x['max_norm_error_units']<=4 for x in summary['operations'].values()),summary['operations']
if __name__=='__main__':main()
