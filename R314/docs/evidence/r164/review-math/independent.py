#!/usr/bin/env python3
"""Independent targeted review packets; execute the generated Kru machine code.

Read-only production review. Shared native loader is reused; case generation and
Python-integer/Fraction/SymPy oracles here are independent of author corpora.
"""
import hashlib, json, math, random, struct, sys, time
from pathlib import Path
from fractions import Fraction as F
ROOT=Path(__file__).resolve().parents[4]
sys.path.insert(0,str(ROOT/'tests/r164'))
from number_support import Native
from complex_support import NativeComplex, bits, value
from sympy import isprime, prevprime
OUT=Path(__file__).resolve().parent
R=1<<64; MAX=R-1; B=1<<32
rng=random.Random(0xC0FFEE164B)
report={'seed':0xC0FFEE164B,'checks':{},'failures':[],'complex':{},'artifacts':{},'scope':'Independent targeted actual-native review; no formal all-domain or performance claim.'}
def check(section,got,want,args):
    report['checks'][section]=report['checks'].get(section,0)+1
    if got!=want: report['failures'].append({'section':section,'args':args,'got':got,'expected':want})
def record(name,n):
    if hasattr(n,'blob'):
        report['artifacts'][name]={'elf_sha256':hashlib.sha256(n.blob).hexdigest(),'resolved_sha256':hashlib.sha256(n.flat.encode()).hexdigest()}
def number():
    # Force q estimates on either side of radix, one/two correction, and
    # remainder estimates crossing the radix. Construct true quotient/remainder
    # first rather than uniformly sampling divlu inputs.
    with Native('math::nt164::reduce','q32',3) as q32,Native('math::nt164::reduce','normalized',4) as norm,Native('math::nt164::reduce','wide',3) as wide:
        for name,n in [('q32',q32),('normalized',norm),('wide',wide)]:record(name,n)
        for vh in [1<<31,(1<<31)+1,(1<<31)+7,B-2,B-1]:
            for vl in [0,1,(1<<31)-1,1<<31,B-2,B-1]:
                v=(vh<<32)|vl
                for q in [0,1,2,(1<<31)-1,1<<31,B-3,B-2,B-1]:
                    for rem in [0,1,v//2,v-2,v-1]:
                        full=q*v+rem;u,d=divmod(full,B)
                        if u<v:check('q32_constructed_boundary',q32(u,d,v),q,[u,d,v])
        for _ in range(50000):
            vh=rng.choice([1<<31,B-1,rng.randrange(1<<31,B)])
            vl=rng.choice([0,1,B-1,rng.getrandbits(32)])
            v=vh*B+vl;u=rng.choice([v-1,v-2,v//2,rng.randrange(v)]);d=rng.getrandbits(32)
            check('q32_near_radix',q32(u,d,v),((u<<32)|d)//v,[u,d,v])
        for s in range(64):
            lo_bit=1<<(63-s)
            mods={lo_bit,2*lo_bit-1,min(MAX,lo_bit+1),min(MAX,lo_bit+lo_bit//2)}
            for m in mods:
                if 63-(m.bit_length()-1)!=s:continue
                for h in {0,max(0,m-1),m//2}:
                    for l in [0,1,MAX,1<<63,(1<<32)-1,1<<32]:
                        want=((h<<64)|l)%m
                        check('normalized_boundary_all_shifts',norm(h,l,m,s),want,[h,l,m,s])
                        check('wide_boundary_all_shifts',wide(h,l,m),want,[h,l,m])
        for _ in range(30000):
            s=rng.randrange(64);m=(rng.getrandbits(64)>>s)|(1<<(63-s));h=rng.randrange(m);l=rng.getrandbits(64)
            check('normalization_random_new_seed',norm(h,l,m,s),((h<<64)|l)%m,[h,l,m,s])
    with Native('math::nt164::mont','mul',4) as mul,Native('math::disc160::mod','pow',3) as power:
        record('mont_mul',mul);record('public_pow',power)
        report['mont_carry_classes']={}
        mods=[MAX-2*j for j in range(257)]+[(1<<63)+2*j+1 for j in range(20)]+[(1<<32)-1,(1<<32)+1,3]
        for m in mods:
            np=(-pow(m,-1,R))&MAX;ri=pow(R,-1,m)
            vals={0,1,2,m//2,max(0,m//2-1),m-1,m-2}
            for a in vals:
                for b in vals:
                    if a>=m or b>=m:continue
                    low=(a*b)&MAX;high=(a*b)>>64;q=(low*np)&MAX;qh=(q*m)>>64
                    highcarry=int(high+qh>=R);lowcarry=int(((high+qh)&MAX)==MAX and low!=0)
                    key=f'high={highcarry},low={lowcarry}'
                    report['mont_carry_classes'][key]=report['mont_carry_classes'].get(key,0)+1
                    check('mont_upper_boundary',mul(a,b,m,np),a*b*ri%m,[a,b,m,np])
            for e in [0,1,2,3,4,1<<32,(1<<63)-1,MAX]:
                a=rng.getrandbits(64);check('pow_threshold_max_exponent',power(a,e,m),pow(a,e,m),[a,e,m])
        for _ in range(20000):
            m=(rng.getrandbits(64)|1)|1<<63;np=(-pow(m,-1,R))&MAX
            a=rng.choice([m-1,m-2,rng.randrange(m)]);b=rng.choice([m-1,m-2,rng.randrange(m)])
            check('mont_fullwidth_new_seed',mul(a,b,m,np),a*b*pow(R,-1,m)%m,[a,b,m,np])
    with Native('math::disc160::prime','is_prime',1) as prime,Native('math::disc160::factor','bounded',3) as bounded:
        record('prime',prime);record('bounded',bounded)
        ps=[int(prevprime((1<<32)-j)) for j in [0,17,100,1000,10000]]
        candidates={MAX-j for j in range(512)}|{p*q for p in ps for q in ps}|{p*p for p in ps}|{341550071728321,3825123056546413051}
        for n in sorted(candidates):check('prime_near_u64_adversarial',prime(n),int(isprime(n)),[n])
        report['bounded_packets']=[]
        packets=[0,1,2,3,5,25,35,49,5**27,7**22,ps[0]*ps[1],ps[2]*ps[3],ps[0]**2,MAX,MAX-58]
        for n in packets:
            for seed in [0,2,31,MAX]:
                for budget in [0,1,2,31,32,33,127,1024,120000]:
                    d=bounded(n,seed,budget)
                    valid=(d==1 if n<2 else d==0 or (d>=2 and n%d==0 and isprime(d)))
                    check('bounded_certificate_new_packets',bool(valid),True,[n,seed,budget,d])
                    if budget in [0,120000]:report['bounded_packets'].append([n,seed,budget,d])
        # Cheap shortcuts must not depend on the seed or available rho budget.
        for n in [0,1,2,3,4,6,9,97,MAX-58]:
            want=1 if n<2 else 2 if n%2==0 else 3 if n%3==0 else n
            check('bounded_zero_budget_shortcuts',bounded(n,MAX,0),want,[n,MAX,0])
    print('number done',sum(report['checks'].values()),len(report['failures']),flush=True)

def rounded(x):
    try:return float(x)
    except OverflowError:return math.copysign(math.inf,1 if x>0 else -1)
def ordered(x):return (~x&MAX) if x>>63 else x|(1<<63)
def complex_review():
    # Concentrate on cancellation, exact-half tails, mixed dynamic range, and
    # subnormal rescaling instead of the author's ordinary grid/random corpus.
    packets=[]
    def add(a,b,tag):
        if all(math.isfinite(x) for x in a+b):packets.append((a,b,tag))
    exps=[-1074,-1073,-1023,-1022,-1021,-600,-540,-539,-538,-537,-536,-512,-511,-1,0,1,510,511,512,537,538,539,600,1022,1023]
    def frome(m,e):
        try:return math.ldexp(m,e)
        except OverflowError:return math.inf
    for e in exps:
        for f in exps:
            for mant in [1.,math.nextafter(1.,2.),1.5,math.nextafter(2.,1.)]:
                x=frome(mant,e);y=frome(mant,f)
                add((x,y),(y,x),'exact_cross_cancel')
                add((x,y),(math.nextafter(y,math.inf),x),'onebit_cross_cancel')
                add((-x,y),(y,-x),'negative_exact_cross_cancel')
                add((x,y),(x,-y),'conjugate')
    for _ in range(6000):
        # All four significands correlated, product-exponent sums identical.
        e=rng.randrange(-1074,1024);f=rng.randrange(-1074,1024)
        m=1+rng.getrandbits(52)/2**52;n=1+rng.getrandbits(52)/2**52
        x=frome(m,e);y=frome(n,f)
        add((x,y),(math.nextafter(y,math.inf),x),'correlated_cross_cancel')
    # Produce halfway subnormal products +/- residual that may round before
    # final scalbn: exact Fraction is essential for this double-rounding packet.
    for shift in [-4,-3,-2,-1,0,1,2,3,4,52,53,54]:
        for offset in range(-8,9):
            a=frome(1+offset*2**-52,-537+shift)
            b=frome(1+2**-52,-538-shift)
            for sign in [-1.,1.]:
                add((sign*a,frome(1.,-540+shift)),(b,frome(1.,-540-shift)),'half_minsubnormal_tail')
    # Every double in a small near-unit window with adjacent cancellation.
    for i in range(-96,97):
        for j in range(-8,9):
            x=value(bits(1.)+i);y=value(bits(1.)+j)
            add((x,1.),(y,1.),'unit_cancellation_window')
    report['complex']['packets']=len(packets)
    for op in ['mul','div','abs2','norm']:
        stat={'calls':0,'components':0,'max_component_ulp':0,'classification_mismatches':0,'worst':None,'exact_zero_sign_mismatches':0,'by_group':{}}
        with NativeComplex(op) as fn:
            for a,b,tag in packets:
                ar,ai,br,bi=map(F,a+b)
                if op=='mul':refs=(ar*br-ai*bi,ar*bi+ai*br)
                elif op=='div':
                    den=br*br+bi*bi
                    if not den:continue
                    refs=((ar*br+ai*bi)/den,(ai*br-ar*bi)/den)
                elif op=='abs2':refs=(ar*ar+ai*ai,)
                else:
                    # Python math.hypot supplies independently implemented
                    # correctly-rounded-near reference (no broad proof claim).
                    refs=(math.hypot(*a),)
                got=fn.raw(*map(bits,a+b));got=got if isinstance(got,tuple) else (got,)
                stat['calls']+=1;stat['by_group'][tag]=stat['by_group'].get(tag,0)+1
                for k,(g,r) in enumerate(zip(got,refs)):
                    rf=rounded(r);gf=value(g);stat['components']+=1
                    if math.isfinite(gf)!=math.isfinite(rf) or math.isinf(rf) and gf!=rf:
                        stat['classification_mismatches']+=1
                        if stat['classification_mismatches']<=5:report['failures'].append({'section':op+'_range','group':tag,'args':[x.hex() for x in a+b],'component':k,'got':gf.hex(),'expected':rf.hex()})
                        continue
                    if math.isfinite(gf) and math.isfinite(rf):
                        ulp=abs(ordered(g)-ordered(bits(rf))) if gf or rf else 0
                        if ulp>stat['max_component_ulp']:
                            stat['max_component_ulp']=ulp;stat['worst']={'group':tag,'args':[x.hex() for x in a+b],'component':k,'got':gf.hex(),'expected':rf.hex()}
                    if r==0 and g!=0:stat['exact_zero_sign_mismatches']+=1
        report['complex'][op]=stat
        print(op,stat,flush=True)
    report['checks']['complex_native_calls']=sum(v['calls'] for v in report['complex'].values() if isinstance(v,dict))

if __name__=='__main__':
    started=time.time()
    try:number();complex_review()
    finally:
        paths=['stdlib/math/nt164/reduce.kru','stdlib/math/nt164/mont.kru','stdlib/math/nt164/rho.kru','stdlib/math/disc160/mod.kru','stdlib/math/disc160/prime.kru','stdlib/math/disc160/factor.kru','stdlib/math/cx164.kru','stdlib/math/real160/scaling.kru','stdlib/math/real160/roots.kru']
        report['source_sha256']={p:hashlib.sha256((ROOT/p).read_bytes()).hexdigest() for p in paths}
        report['elapsed_seconds']=time.time()-started
        report['total_checks']=sum(report['checks'].values())
        report['status']='PASS' if not report['failures'] else 'REVIEW'
        (OUT/'independent.json').write_text(json.dumps(report,indent=2)+'\n')
    print(report['status'],report['total_checks'],len(report['failures']))
