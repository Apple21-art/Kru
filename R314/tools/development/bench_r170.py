#!/usr/bin/env python3
"""Development-only paired microbenchmark: C u128 reference versus native Kru.
No C compiler is involved in production. Run on the machine being reported.
"""
from pathlib import Path
import subprocess,hashlib,platform,json,csv,io,statistics,datetime
ROOT=Path(__file__).resolve().parents[2]
OUT=ROOT/'evidence/r170';OUT.mkdir(parents=True,exist_ok=True)
BIN=ROOT/'build/r170-mulmod-benchmark'
FLAGS=['gcc','-O2','-std=c11','-D_POSIX_C_SOURCE=200809L']
cmd=FLAGS+['-o',str(BIN),str(ROOT/'tests/r170/bench_modword170.c'),str(ROOT/'runtime/modword170/modword170.o')]
subprocess.run(cmd,check=True)
res=subprocess.check_output([str(BIN)],text=True)
(OUT/'mulmod-epyc-paired.csv').write_text(res)
records=list(csv.DictReader(io.StringIO(res)))
profiles={}
for p in ['full_odd','full_even','small_odd','modulus_one']:
    group=[r for r in records if r['profile']==p and r['trial']!='AA']
    kr=[float(r['ns_a'] if r['first']=='kru' else r['ns_b']) for r in group]
    cc=[float(r['ns_a'] if r['first']=='c_u128' else r['ns_b']) for r in group]
    aa=[r for r in records if r['profile']==p and r['trial']=='AA']
    profiles[p]={'kru_median_ns':statistics.median(kr),'c_u128_median_ns':statistics.median(cc),
                 'paired_ratio_geomean':statistics.geometric_mean(k/c for k,c in zip(kr,cc)),
                 'sample_count':len(group),'kru_min_ns':min(kr),'kru_max_ns':max(kr),
                 'same_code_AA_ns':[[float(a['ns_a']),float(a['ns_b'])] for a in aa]}
model='unknown'
try:
    for line in Path('/proc/cpuinfo').read_text().splitlines():
        if line.startswith('model name'):
            model=line.split(':',1)[1].strip();break
except FileNotFoundError:pass
sha=lambda p:hashlib.sha256(Path(p).read_bytes()).hexdigest()
meta={'date':datetime.date.today().isoformat(), 'cpu_model':model,'platform':platform.platform(),
      'compiler_command':cmd,'C_reference':'unsigned __int128 modulo, checked output and modulus, GCC -O2',
      'native_object_sha256':sha(ROOT/'runtime/modword170/modword170.o'),
      'benchmark_binary_sha256':sha(BIN),
      'method':'9 alternating paired trials per profile, 4096 fixed inputs x400 repeats per trial; warmed; CLOCK_MONOTONIC_RAW; no core pinning or frequency control; no subtraction of loop overhead; one AA control per profile',
      'limitations':'microbenchmark only, not matched R167 protocol or independent stable frequency control; no speed ranking claim; C benchmark adapter only',
      'profiles':profiles}
(OUT/'mulmod-epyc-metadata.json').write_text(json.dumps(meta,indent=2)+'\n')
for k,v in profiles.items():print(k,v)
