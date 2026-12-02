#!/usr/bin/env python3
"""Independent integer/SymPy oracles for actual compiled first-party Kru.

No host numerical implementation participates in the tested Kru kernels.
Seeded cases, compile coverage, arithmetic red controls, and source hashes are
retained. Run after tests/r164/intrinsic_build.py, or set KRU_NUMBER164_COMPILER.
"""
from pathlib import Path
import hashlib, importlib.util, json, math, os, random, re, struct, subprocess, sys, tempfile, time
from sympy import isprime, divisor_count, totient, mobius
from number_support import Native, ROOT
MAX = (1 << 64)-1
RADIX = 1 << 64
REPORT = {'status':'RUNNING','seed':1640164,'checks':{},'red_controls':[],'artifacts':{}}

def sha(blob): return hashlib.sha256(blob).hexdigest()
def checked(section, f, args, expected):
    got = f(*args)
    assert got == int(expected), (section, args, got, int(expected))
    REPORT['checks'][section] = REPORT['checks'].get(section,0)+1

def record(name, native):
    REPORT['artifacts'][name] = {'ELF_bytes':len(native.blob), 'ELF_sha256':sha(native.blob),
                               'resolved_sha256':sha(native.flat.encode()), 'native_offset':native.offset}

def reduction(rng):
    with Native('math::nt164::reduce','wide',3) as wide, \
         Native('math::nt164::reduce','normalized',4) as norm, \
         Native('math::nt164::reduce','q32',3) as q32:
        record('reduce_wide',wide)
        for m in [0,1,2,3,MAX,MAX-58,1<<63]:
            for h,l in [(0,0),(0,MAX),(MAX,MAX),(MAX,0),(m//2,MAX)]:
                checked('wide_edges',wide,(h,l,m),((h<<64)|l)%m if m else 0)
        for shift in range(64):
            bit = 63-shift
            mods = {1<<bit, (1<<(bit+1))-1}
            if bit: mods.add((1<<bit)+1)
            for m in sorted(mods):
                for h,l in [(0,0),(0,MAX),(m-1,MAX),(m-1,0),(rng.randrange(m),rng.getrandbits(64))]:
                    want = ((h<<64)|l)%m
                    checked('normalizations_0_through_63',norm,(h,l,m,shift),want)
                    checked('normalization_via_wide',wide,(h,l,m),want)
        for _ in range(12000):
            h,l,m = (rng.getrandbits(64) for _ in range(3))
            checked('wide_random',wide,(h,l,m),((h<<64)|l)%m if m else 0)
        for _ in range(12000):
            v = rng.randrange(1<<63,1<<64); u = rng.randrange(v); digit = rng.getrandbits(32)
            checked('q32_random',q32,(u,digit,v),((u<<32)|digit)//v)

def montgomery(rng):
    with Native('math::nt164::mont','nprime',1) as inverse, \
         Native('math::nt164::mont','mul',4) as mul, \
         Native('math::nt164::mont','pow',3) as power:
        record('mont_mul',mul);record('mont_pow',power)
        for m in [3,5,17,(1<<32)+1,(1<<63)+1,MAX-58,MAX]:
            np = (-pow(m,-1,RADIX))&MAX
            checked('mont_nprime',inverse,(m,),np)
            for a,b in [(0,0),(1,1),(m-1,m-1),(m-1,1),(m//2,m//2)]:
                checked('mont_mul_edges',mul,(a,b,m,np),a*b*pow(RADIX,-1,m)%m)
            for e in [0,1,2,3,4,63,64,1<<63,MAX]:
                checked('mont_pow_edges',power,(MAX,e,m),pow(MAX,e,m))
        carry_cases = [(12965410065450377612,12642456833382844486,17094160523810303071),
                       (MAX-1,MAX-1,MAX)]
        for a,b,m in carry_cases:
            np=(-pow(m,-1,RADIX))&MAX
            checked('mont_129_bit_carry',mul,(a,b,m,np),a*b*pow(RADIX,-1,m)%m)
        for _ in range(12000):
            m=max(3,rng.getrandbits(64)|1); a=rng.randrange(m); b=rng.randrange(m)
            np=(-pow(m,-1,RADIX))&MAX
            checked('mont_nprime_random',inverse,(m,),np)
            checked('mont_mul_random',mul,(a,b,m,np),a*b*pow(RADIX,-1,m)%m)
        for _ in range(2000):
            a,e=rng.getrandbits(64),rng.getrandbits(64);m=max(3,rng.getrandbits(64)|1)
            checked('mont_pow_random',power,(a,e,m),pow(a,e,m))
        for density in (47,48,49,62,63,64):
            for _ in range(100):
                e=sum(1<<k for k in rng.sample(range(64),density))
                a=rng.getrandbits(64);m=max(3,rng.getrandbits(64)|1)
                checked('mont_window_boundary',power,(a,e,m),pow(a,e,m))

def modular(rng):
    handles={name:Native('math::disc160::mod',name,2 if name=='inverse' else 3)
             for name in ['add','sub','mul','pow','inverse']}
    try:
        for name,f in handles.items():record('mod_'+name,f)
        mods=[0,1,2,3,4,17,1<<16,(1<<32)-1,1<<32,(1<<32)+1,(1<<63)-1,1<<63,(1<<63)+1,MAX-58,MAX-1,MAX]
        for k in range(64):mods += [1<<k, min(MAX,(1<<k)+1)]
        for m in mods:
            for a,b in [(0,0),(0,MAX),(1,MAX),(MAX,MAX),(m//2,m//2),
                        (rng.getrandbits(64),rng.getrandbits(64))]:
                for name,want in [('add',(a+b)%m if m else 0),('sub',(a-b)%m if m else 0),
                                  ('mul',(a*b)%m if m else 0),('pow',pow(a,b,m) if m else 0)]:
                    checked('mod_'+name+'_edges',handles[name],(a,b,m),want)
            for a in [0,1,2,3,m//2,MAX,rng.getrandbits(64)]:
                want=pow(a,-1,m) if m>1 and math.gcd(a,m)==1 else 0
                checked('inverse_edges_nonunits',handles['inverse'],(a,m),want)
        for k in range(1,64):
            m=((MAX>>k)|1)<<k
            for a in (0,1,2,3,MAX-1,MAX,rng.getrandbits(64)):
                for e in (4,k-1,k,k+1,63,MAX,rng.getrandbits(64)):
                    checked('mod_pow_crt_boundary',handles['pow'],(a,e,m),pow(a,e,m))
        for _ in range(12000):
            a,b,m=(rng.getrandbits(64) for _ in range(3))
            checked('mul_full_u64_random',handles['mul'],(a,b,m),a*b%m if m else 0)
        for _ in range(2000):
            a,e,m=(rng.getrandbits(64) for _ in range(3))
            checked('pow_full_u64_random',handles['pow'],(a,e,m),pow(a,e,m) if m else 0)
            want=pow(a,-1,m) if m>1 and math.gcd(a,m)==1 else 0
            checked('inverse_random',handles['inverse'],(a,m),want)
    finally:
        for f in handles.values():f.close()

def factors(rng):
    with Native('math::disc160::prime','is_prime',1) as prime:
        record('is_prime',prime)
        values=list(range(512))+[3215031751,341550071728321,3825123056546413051,
                (1<<61)-1,MAX-58,MAX-1,MAX,4294967291*4294967279]
        values += [rng.getrandbits(64) for _ in range(1000)]
        for n in values:checked('primality_sympy',prime,(n,),isprime(n))
    with Native('math::disc160::factor','bounded',3) as bounded:
        record('factor_bounded',bounded)
        for n,want in [(0,1),(1,1),(2,2),(3,3),(4,2),(9,3),(5,5),(97,97),(MAX-58,MAX-58)]:
            checked('bounded_sentinels_prime',bounded,(n,MAX,0),want)
        for n in [25,35,97*101,1000003*1000033,4294967291*4294967279]:
            for budget in [0,1]:checked('bounded_budget_failure',bounded,(n,17,budget),0)
        REPORT['bounded_cases']=[]
        for n in [25,35,49,97*101,65537**2,1000003*1000033,4294967291*4294967279,
                  5**27,1009*1013*1019*1021]:
            successes=[]
            for seed in [1,17,164]:
                d=bounded(n,seed,250000)
                assert d==0 or (2<=d<=n and n%d==0 and isprime(d)),(n,seed,d)
                assert bounded(n,seed,250000)==d,('determinism',n,seed,d)
                REPORT['checks']['bounded_verified_or_explicit_failure']=REPORT['checks'].get('bounded_verified_or_explicit_failure',0)+2
                if d:successes.append(d)
                REPORT['bounded_cases'].append({'n':n,'seed':seed,'budget':250000,'result':d})
            # Cycle/batch failures remain observable even with unused budget.
            if n not in [35,49]: assert successes,('known successful workload lost all trajectories',n)
    with Native('math::nt164::rho','brent',3) as rho:
        record('rho_brent',rho)
        for n in [25,35,49,9797,5**27,1000036000099,MAX]:
            for budget in [0,1,17,4096]:
                for seed in [0,17,MAX]:
                    d=rho(n,seed,budget)
                    assert d==0 or (1<d<n and n%d==0),('rho divisor',n,seed,budget,d)
                    REPORT['checks']['raw_rho_divisor_or_failure']=REPORT['checks'].get('raw_rho_divisor_or_failure',0)+1
                    if budget<2:assert d==0,('rho budget',n,seed,budget,d)
    for name,oracle in [('count',divisor_count),('totient',totient),('mobius',lambda n:mobius(n)+1)]:
        with Native('math::disc160::factor',name,1) as f:
            values=list(range(257))+[360,65536,99991,MAX-58,(1<<61)-1]
            values += [rng.randrange(1,1000000) for _ in range(150)]
            for n in values:checked('old_'+name+'_exact_fallback',f,(n,),oracle(n) if n else 0)

def red_controls():
    # Mutants are compiled separately from in-memory resolved source. Production
    # files stay intact, and controls must compute a demonstrably wrong result.
    controls=[
      ('quotient_digit_correction','math::nt164::reduce','q32',3,
       ('q = q - 1u64','q = q - 0u64'),
       (9654893358278763323,3217657162,14918951053259714700),2779515199),
      ('normalization_cross_word','math::nt164::reduce','wide',3,
       ('(hi << s) | (lo >> (64u64 - s))','(hi << s)'),
       (5,MAX,17),((5<<64)|MAX)%17),
      ('mont_subtractive_quotient','math::nt164::mont','mul',4,
       ('let q := 0u64 - low * np','let q := 1u64 - low * np'),
       (12965410065450377612,12642456833382844486,17094160523810303071,12933519004171407457),None),
      ('factor_prime_certificate','math::disc160::factor','bounded',3,
       ('if math::disc160::prime::is_prime(d) != 0u64 { ret d }',
        'if d > 1u64 { ret d }'),
       (5**27,17,250000),0),
      ('mont_subtractive_borrow','math::nt164::mont','mul',4,
       ('high - qh + (m & (0u64 - borrow))','high - qh + (m & (0u64 + borrow))'),
       (2,2,MAX,1),4),
      ('mont_window_consumption','math::nt164::mont','pow',3,
       ('bit = bit >> 3u64','bit = bit >> 2u64'),
       (12345,MAX,MAX-58),pow(12345,MAX,MAX-58)),
    ]
    for label,module,name,arity,replacement,args,want in controls:
        if want is None:
            a,b,m,np=args;want=a*b*pow(RADIX,-1,m)%m
        with Native(module,name,arity,replacements=[replacement]) as f:
            got=f(*args)
            assert got!=want,('red control survived',label,args,got,want)
            REPORT['red_controls'].append({'name':label,'expected':want,'mutant_result':got,
                                            'mutation':replacement,'inputs':args,'ELF_sha256':sha(f.blob)})

def source_composition():
    spec=importlib.util.spec_from_file_location('capacity164',ROOT/'tests/r161/test_capacity.py')
    mod=importlib.util.module_from_spec(spec);spec.loader.exec_module(mod)
    source=mod.math_source()
    REPORT['source_composition']=[]
    for label,body in [('original_67_API_source_composition',source),
                       ('new_source_API_smoke',(ROOT/'tests/r164/number_smoke.kru').read_text())]:
        with Native(None,None,0,body=body) as f:
            checked(label,f,(),0);record(label,f)
            stage=Path(os.environ.get('KRU_NUMBER164_STAGE_DIR',ROOT/'build/r164-wide'))
            def run(tool,blob,args=()):
                p=subprocess.run([stage/tool,*args],input=blob,capture_output=True,timeout=30)
                assert p.returncode==0,(label,tool,p.returncode,p.stderr.decode())
                return p.stdout
            h=run('source37.elf',f.flat.encode(),('--typed',))
            ss=run('ssa37.elf',h);machine=run('ssa37.elf',ss);elf=run('machine37.elf',machine)
            nf,records=struct.unpack_from('<II',h,8)
            counts=[struct.unpack_from('<HHI',h,16+8*i)[1] for i in range(nf)]
            typestart=16+8*nf+8*records+16+nf
            maxreg=max(max([j for j,t in enumerate(h[typestart+i*256:typestart+(i+1)*256]) if t]+[0])+1 for i in range(nf))
            names=re.findall(r'\bfn\s+([A-Za-z_][A-Za-z0-9_:]*)',f.flat)
            assert nf<=256 and max(counts)<=511 and maxreg<=254 and max(map(len,names))<=32
            with tempfile.TemporaryDirectory(prefix='kru-number164-split-') as td:
                exe=Path(td)/'number.elf';exe.write_bytes(elf);exe.chmod(0o755)
                p=subprocess.run([exe],capture_output=True,timeout=30)
                assert p.returncode==0,(label,'standalone execute',p.returncode,p.stderr.decode())
            REPORT['checks'][label+'_standalone']=1
            REPORT['source_composition'].append({'name':label,'functions':nf,'HIR_records':records,
               'max_function_HIR_records':max(counts),'max_declared_vreg_slots':maxreg,
               'max_function_name_bytes':max(map(len,names)),
               'standalone_fused_ELF_identical':elf==f.blob,
               'HIR_sha256':sha(h),'SSA_sha256':sha(ss),'Machine_sha256':sha(machine),
               'standalone_ELF_sha256':sha(elf),'native_exit':0})

def source_bounds():
    paths=['stdlib/math/nt164/reduce.kru','stdlib/math/nt164/mont.kru','stdlib/math/nt164/rho.kru',
           'stdlib/math/disc160/mod.kru','stdlib/math/disc160/prime.kru','stdlib/math/disc160/factor.kru']
    rows=[]
    for path in paths:
        source=(ROOT/path).read_text()
        for match in re.finditer(r'^fn\s+([A-Za-z_][A-Za-z0-9_:]*)\(([^)]*)\)[^{]*\{',source,re.M):
            name,params=match.group(1,2);begin=match.end();end=begin;depth=1
            while depth:
                depth+=(source[end]=='{')-(source[end]=='}');end+=1
            locals_=len(re.findall(r'\b(?:let|var)\s+[A-Za-z_][A-Za-z0-9_]*',source[begin:end-1]))
            parameters=len(params.split(',')) if params.strip() else 0
            assert locals_+parameters<=16 and len(name)<=32,(name,locals_,parameters)
            rows.append({'name':name,'source_named_slots':locals_+parameters,'parameters':parameters})
    REPORT['number_source_bounds']={'functions':len(rows),'max_named_slots':max(r['source_named_slots'] for r in rows),
                                    'max_name_bytes':max(len(r['name']) for r in rows),'rows':rows}

def main():
    out=ROOT/'evidence/r164/number';out.mkdir(parents=True,exist_ok=True)
    rng=random.Random(REPORT['seed']);started=time.time()
    try:
        source_bounds()
        for section in [reduction,montgomery,modular,factors]:
            section(rng);print(section.__name__,'PASS',flush=True)
        red_controls();print('red_controls PASS',flush=True)
        source_composition();print('source_composition PASS',flush=True)
        REPORT['status']='PASS'
    finally:
        REPORT['elapsed_seconds']=time.time()-started
        REPORT['total_checks']=sum(REPORT['checks'].values())
        sources=['stdlib/math/nt164/reduce.kru','stdlib/math/nt164/mont.kru','stdlib/math/nt164/rho.kru',
                 'stdlib/math/disc160/mod.kru','stdlib/math/disc160/prime.kru','stdlib/math/disc160/factor.kru',
                 'tests/r164/number_contract.py','tests/r164/number_support.py','tests/r164/number_smoke.kru']
        REPORT['sources']={p:sha((ROOT/p).read_bytes()) for p in sources}
        compiler=Path(__import__('os').environ.get('KRU_NUMBER164_COMPILER',ROOT/'build/r164-wide/fused.elf'))
        REPORT['compiler']={'path':str(compiler.relative_to(ROOT)) if compiler.is_relative_to(ROOT) else str(compiler),
                            'sha256':sha(compiler.read_bytes())}
        REPORT['scope']='Actual compiled native Kru calls; Python integer and SymPy development oracles. Variable-time arithmetic; sampled regression evidence, no formal proof.'
        (out/'contract.json').write_text(json.dumps(REPORT,indent=2)+'\n')
    print(json.dumps({'status':REPORT['status'],'checks':REPORT['total_checks'],'red_controls':len(REPORT['red_controls'])}))
if __name__=='__main__':main()
