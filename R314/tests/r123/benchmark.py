#!/usr/bin/env python3
"""Matched, paired warm-cache source compilation: original R122 vs R123.
Development-only independent benchmark, not a production toolchain component.
"""
from pathlib import Path
from statistics import median,geometric_mean
from time import perf_counter_ns
import argparse,csv,hashlib,json,platform,random,subprocess,tempfile

ROOT=Path(__file__).resolve().parents[2]
p=argparse.ArgumentParser()
p.add_argument('--baseline',type=Path,required=True)
p.add_argument('--runs',type=int,default=21)
p.add_argument('--output',type=Path,default=ROOT/'evidence/r123')
a=p.parse_args()
base=a.baseline.resolve()
assert a.runs>=5
sources=sorted((ROOT/'benchmarks/r119/sources').glob('*.kru'))
assert len(sources)==6
rng=random.Random(123)
rows=[];parity=[]
with tempfile.TemporaryDirectory(prefix='kru-bench-r123-') as td:
    temp=Path(td)
    for src in sources:
        hs={}
        for label,root in [('R122',base),('R123',ROOT)]:
            output=temp/f'{label}-{src.stem}.elf'
            cmd=[str(root/'kru'),'fast-build',str(src),str(output)]
            # Primer intentionally outside the timed region.
            run=subprocess.run(cmd,cwd=root,capture_output=True)
            if run.returncode:raise AssertionError(run.stderr)
            hs[label]=hashlib.sha256(output.read_bytes()).hexdigest()
        parity.append((src.name,hs['R122'],hs['R123'],hs['R122']==hs['R123']))
        for i in range(a.runs):
            order=[('R122',base),('R123',ROOT)]; rng.shuffle(order)
            for label,root in order:
                output=temp/f'{label}-{src.stem}.elf'
                start=perf_counter_ns()
                run=subprocess.run([str(root/'kru'),'fast-build',str(src),str(output)],cwd=root,capture_output=True)
                delta=(perf_counter_ns()-start)/1e6
                if run.returncode:raise AssertionError((label,src,run.stderr))
                rows.append((src.name,i,label,round(delta,6)))
assert all(v[-1] for v in parity),'R123 changed scalar generated ELF images'
ratios=[]
for src in sources:
    med={label:median(v[3] for v in rows if v[0]==src.name and v[2]==label) for label in ['R122','R123']}
    ratios.append(med['R123']/med['R122'])
    print(f'{src.name}: R122 {med["R122"]:.3f} ms; R123 {med["R123"]:.3f} ms, ratio {med["R123"]/med["R122"]:.3f}')
print('Median-ratio geometric mean: %.4f; byte-for-byte parity: %s' %(geometric_mean(ratios),all(v[-1] for v in parity)))
a.output.mkdir(parents=True,exist_ok=True)
for filename,headers,data in [('raw.csv',['fixture','trial','compiler','milliseconds'],rows),('parity.csv',['fixture','r122_sha256','r123_sha256','identical'],parity)]:
    with (a.output/filename).open('w',newline='') as f:
        w=csv.writer(f);w.writerow(headers);w.writerows(data)
(a.output/'summary.json').write_text(json.dumps({'host':platform.platform(),'cpu_model':next((line.split(':',1)[1].strip() for line in Path('/proc/cpuinfo').read_text().splitlines() if line.startswith('model name')), 'unknown'), 'method':'paired interleaved warm-cache end-to-end fast-build, host launch and file I/O included','runs_per_fixture_per_compiler':a.runs,'compiler_time_ratio_geomean':geometric_mean(ratios),'all_scalar_elf_identical':all(v[-1] for v in parity),'caveat':'no physically cold-cache control or CPU isolation; no demonstrated global speed superiority'},indent=2)+'\n')
