#!/usr/bin/env python3
"""Matched exact-u64 number kernels; native C loops exclude Python call cost.

Run serially on an idle host. --check-only verifies all preselected cases and
batch checksums; it is not performance evidence. Full runs retain every case,
paired randomized order, a candidate A/A repeat, raw observations and metadata.
"""
from pathlib import Path
import argparse, ctypes as C, hashlib, json, os, platform, random, statistics, subprocess, sys
from number_support import Native, ROOT, U
MAX=(1<<64)-1
class Input(C.Structure): _fields_=[('a',U),('b',U),('m',U)]
def sha(b):return hashlib.sha256(b).hexdigest()
def meta(f):return {'ELF_bytes':len(f.blob),'ELF_sha256':sha(f.blob),'resolved_sha256':sha(f.flat.encode()),'native_offset':f.offset}
def main():
    ap=argparse.ArgumentParser();ap.add_argument('--baseline-root',type=Path,default=ROOT.parent/'Kru-R163-Baseline')
    ap.add_argument('--check-only',action='store_true');ap.add_argument('--trials',type=int,default=9)
    ap.add_argument('--mul-reps',type=int,default=100);ap.add_argument('--pow-reps',type=int,default=2)
    ap.add_argument('--output',type=Path,default=ROOT/'evidence/r164/number/comparison.json')
    ap.add_argument('--exponent-shapes',action='store_true',help='also time sparse and dense full-width odd powers')
    ap.add_argument('--require-odd-speedup',type=float,default=0,help='minimum odd-power speedup over the selected baseline')
    ap.add_argument('--require-even-speedup',type=float,default=0,help='minimum even-power speedup over the selected baseline')
    a=ap.parse_args();assert a.trials>0 and a.mul_reps>0 and a.pow_reps>0
    d=ROOT/'build/r164-number';d.mkdir(parents=True,exist_ok=True)
    peer=ROOT/'tests/r164/number_peer.c';shared=d/'number_peer.so'
    flags=['gcc','-std=c11','-O3','-fPIC','-shared',str(peer),'-o',str(shared),'-lgmp']
    subprocess.run(flags,check=True,capture_output=True)
    lib=C.CDLL(str(shared));pvoid=C.c_void_p
    lib.native_batch.argtypes=[pvoid,C.POINTER(Input),U,U,C.POINTER(U)];lib.native_batch.restype=U
    for name in ['c_wide_mulmod','gmp_mpn_mulmod']:
        getattr(lib,name).argtypes=[U,U,U];getattr(lib,name).restype=U
    lib.peer_gmp_version.restype=C.c_char_p
    lib.gmp_power_prepare.argtypes=[C.POINTER(Input),U];lib.gmp_power_prepare.restype=pvoid
    lib.gmp_power_at.argtypes=[pvoid,U];lib.gmp_power_at.restype=U
    lib.gmp_power_batch.argtypes=[pvoid,U,C.POINTER(U)];lib.gmp_power_batch.restype=U
    lib.gmp_power_free.argtypes=[pvoid]
    rng=random.Random(164164);cases={}
    cases['mul_small_product']=[(rng.getrandbits(32),rng.getrandbits(32),MAX-58) for _ in range(256)]
    cases['mul_full_u64_odd']=[(rng.getrandbits(64),rng.getrandbits(64),rng.randrange(1<<63,1<<64)|1) for _ in range(256)]
    cases['mul_full_u64_even']=[(rng.getrandbits(64),rng.getrandbits(64),rng.randrange(1<<63,1<<64)&~1) for _ in range(256)]
    cases['mul_power_two_modulus']=[(rng.getrandbits(64),rng.getrandbits(64),1<<rng.randrange(1,64)) for _ in range(256)]
    cases['mul_sentinels_and_edges']=[(x,y,m) for m in [0,1,2,3,17,1<<32,1<<63,MAX-58,MAX]
                                       for x,y in [(0,0),(1,MAX),(MAX,MAX),(m//2,m//2)]]
    cases['pow_small_modulus']=[(rng.getrandbits(64),rng.choice([0,1,2,3,4,17,63,64]),97) for _ in range(96)]
    cases['pow_full_u64_odd']=[(rng.getrandbits(64),rng.getrandbits(64),rng.randrange(1<<63,1<<64)|1) for _ in range(96)]
    cases['pow_full_u64_even']=[(rng.getrandbits(64),rng.getrandbits(64),rng.randrange(1<<63,1<<64)&~1) for _ in range(96)]
    cases['pow_large_modulus_tiny_exponent']=[(rng.getrandbits(64),rng.choice([0,1,2,3]),MAX-58) for _ in range(96)]
    cases['pow_sentinels_and_edges']=[(MAX,e,m) for m in [0,1,2,3,1<<32,1<<63,MAX-58,MAX] for e in [0,1,3,4,MAX]]
    if a.exponent_shapes:
        cases['pow_sparse_full_u64_odd']=[(rng.getrandbits(64),(1<<63)|(1<<rng.randrange(63)),rng.randrange(1<<63,1<<64)|1) for _ in range(96)]
        cases['pow_dense_full_u64_odd']=[(rng.getrandbits(64),MAX^(1<<rng.randrange(63)),rng.randrange(1<<63,1<<64)|1) for _ in range(96)]
    handles={};artifacts={};rows=[];raw=[];oracle_checks=0
    try:
        for op in ['mul','pow']:
            for label,root in [('old',a.baseline_root),('new',ROOT)]:
                # Same compiler makes the baseline/candidate source comparison
                # independent of compiler optimization changes.
                f=Native('math::disc160::mod',op,3,root=root,private=True)
                handles[op,label]=f;artifacts[op+'_'+label]=meta(f)
                (d/(op+'_'+label+'.elf')).write_bytes(f.blob)
                (d/(op+'_'+label+'.resolved.kru')).write_text(f.flat)
        for name,values in cases.items():
            op=name.split('_')[0];old=handles[op,'old'];new=handles[op,'new']
            data=(Input*len(values))(*(Input(*v) for v in values));checksum=U()
            context=lib.gmp_power_prepare(data,len(values)) if op=='pow' else None
            if op=='pow':assert context,'GMP preallocation failed'
            try:
                wants=[(x*y)%m if op=='mul' and m else (pow(x,y,m) if m else 0) for x,y,m in values]
                for i,(args,want) in enumerate(zip(values,wants)):
                    assert old(*args)==new(*args)==want,(name,args,old(*args),new(*args),want)
                    oracle_checks+=2
                    if op=='mul':
                        assert lib.c_wide_mulmod(*args)==lib.gmp_mpn_mulmod(*args)==want,(name,args,want)
                        oracle_checks+=2
                    else:
                        assert lib.gmp_power_at(context,i)==want,(name,args,want);oracle_checks+=1
                pointers={'old':old.fn,'new':new.fn,'aa':new.fn}
                if op=='mul':pointers.update(c_uint128=lib.c_wide_mulmod,gmp_mpn=lib.gmp_mpn_mulmod)
                methods=list(pointers)+(['gmp_mpz_preconverted'] if op=='pow' else [])
                reps=1 if a.check_only else (a.mul_reps if op=='mul' else a.pow_reps)
                samples={key:[] for key in methods}
                # One unrecorded warmup checks every dispatch and checksum.
                for key in methods:
                    elapsed=(lib.gmp_power_batch(context,1,C.byref(checksum)) if key=='gmp_mpz_preconverted' else
                             lib.native_batch(pointers[key],data,len(values),1,C.byref(checksum)))
                    assert checksum.value==sum(wants)&MAX,(name,key,'warmup checksum')
                for trial in range(1 if a.check_only else a.trials):
                    order=methods[:];rng.shuffle(order)
                    for order_index,key in enumerate(order):
                        elapsed=(lib.gmp_power_batch(context,reps,C.byref(checksum)) if key=='gmp_mpz_preconverted' else
                                 lib.native_batch(pointers[key],data,len(values),reps,C.byref(checksum)))
                        assert checksum.value==(sum(wants)*reps)&MAX,(name,key,'timed checksum')
                        ns=elapsed/(len(values)*reps);samples[key].append(ns)
                        raw.append({'case':name,'trial':trial,'order':order_index,'method':key,'elapsed_ns':elapsed,
                                    'count':len(values),'reps':reps,'ns_per_call':ns,'checksum':checksum.value})
                med={key:statistics.median(v) for key,v in samples.items()}
                rows.append({'case':name,'inputs':len(values),'median_ns':med,'old_over_new':med['old']/med['new'],
                             'aa_over_new':med['aa']/med['new']})
                print(name,'checked' if a.check_only else json.dumps(rows[-1]),flush=True)
            finally:
                if context:lib.gmp_power_free(context)
        compiler=Path(os.environ.get('KRU_NUMBER164_COMPILER',ROOT/'build/r164-wide/fused.elf'))
        report={'status':'PASS','mode':'verification_only' if a.check_only else 'performance','oracle_checks':oracle_checks,
                'seed':164164,'rows':rows,'raw':raw,'cases':cases,
                'metadata':{'cpu':next((s.split(':',1)[1].strip() for s in Path('/proc/cpuinfo').read_text().splitlines() if s.startswith('model name')),'unknown'),
                            'affinity':sorted(os.sched_getaffinity(0)),'platform':platform.platform(),
                            'compiler_sha256':sha(compiler.read_bytes()),'same_compiler_both_sources':True,
                            'baseline_root':str(a.baseline_root),'baseline_source':'Selected baseline modular source recompiled with the same compiler',
                            'native_driver_command':flags,'native_driver_sha256':sha(peer.read_bytes()),'native_driver_so_sha256':sha(shared.read_bytes()),
                            'gcc':subprocess.run(['gcc','--version'],capture_output=True,text=True,check=True).stdout.splitlines()[0],
                            'gmp_version':lib.peer_gmp_version().decode(),'artifacts':artifacts,
                            'timer':'CLOCK_MONOTONIC_RAW around native C loops; direct calls to actual Kru code; no Python dispatch, compilation, input generation or validation in timed interval',
                            'setup':'Kru includes modular/Montgomery setup per call; C uint128 returns exact u64; GMP mpn uses preexisting two-limb scratch and times limb stores, multiply and remainder; GMP mpz_powm has preconverted/preallocated input/output objects outside timing, includes internal working allocations and u64 result extraction',
                            'precision':'Exact unsigned u64 inputs/results and arbitrary nonzero u64 moduli; modulus0 wrapper returns0 for all methods; one native thread',
                            'limitations':'Single-host descriptive medians; no confidence interval, energy or hardware-counter claim. GMP mpz preconversion is an API-level advantage disclosed explicitly; low-level mpn powering has no ordinary public analogue here. Retain every preselected workload and A/A. No constant-time or cryptographic equivalence claim.'}}
        a.output.parent.mkdir(parents=True,exist_ok=True);a.output.write_text(json.dumps(report,indent=2)+'\n')
        print(json.dumps({'status':report['status'],'mode':report['mode'],'oracle_checks':oracle_checks,'output':str(a.output)}))
        if a.require_odd_speedup:
            assert not a.check_only
            odd=next(row for row in rows if row['case']=='pow_full_u64_odd')
            assert odd['old_over_new']>=a.require_odd_speedup,('odd exponent latency',odd)
        if a.require_even_speedup:
            assert not a.check_only
            even=next(row for row in rows if row['case']=='pow_full_u64_even')
            assert even['old_over_new']>=a.require_even_speedup,('even exponent latency',even)
    finally:
        for f in handles.values():f.close()
if __name__=='__main__':main()
