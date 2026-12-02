#!/usr/bin/env python3
"""Offline timing harness (not linked into native compiler)."""
from pathlib import Path
from statistics import median
from time import perf_counter_ns
import json, subprocess, tempfile, platform
ROOT=Path(__file__).resolve().parents[3]
KRU=ROOT/'kru'
B=ROOT/'tools/experimental/r288/kru-ir32-machine-r288'
M=ROOT/'tools/experimental/r287/kru-ssa-machine-r287'
cases=[]
with tempfile.TemporaryDirectory(prefix='kru288bench_') as temp:
    t=Path(temp)
    for name in ('simple64','large64'):
        src=ROOT/'tests/r288/fixtures'/f'{name}.kru'
        ir=t/f'{name}.ir'
        direct=t/f'{name}.direct.elf'
        assert subprocess.run((KRU,'emit-ir32',src,ir),capture_output=True).returncode==0
        assert subprocess.run((KRU,'wide-native',src,direct),capture_output=True).returncode==0
        raw=ir.read_bytes()
        payload=subprocess.run((B,),input=raw,capture_output=True,check=True).stdout
        elf=subprocess.run((M,),input=payload,capture_output=True,check=True).stdout
        rounds=39
        def measure(exe,blob):
            xs=[]
            for i in range(rounds):
                start=perf_counter_ns()
                out=subprocess.run((exe,),input=blob,capture_output=True,check=True)
                xs.append((perf_counter_ns()-start)/1e6)
            return round(median(xs),4)
        cases.append({'name':name,'source_bytes':src.stat().st_size,'ir32_bytes':len(raw),
           'kcfg_bytes':len(payload),'mature_elf_bytes':direct.stat().st_size,
           'r288_elf_bytes':len(elf),'bridge_median_ms':measure(B,raw),
           'machine_emitter_median_ms':measure(M,payload),'samples':rounds})
result={'release':'R288','scope':'single-function straight-line u64/i64; native bridge+R287 emitter',
        'platform':platform.platform(),'units':'ms, bytes','method':'subprocess wall clock incl. startup; medians; no runtime speedup claim',
        'cases':cases}
(ROOT/'Kru-R288-Benchmark-Results.json').write_text(json.dumps(result,indent=2)+'\n')
print(json.dumps(result,indent=2))
