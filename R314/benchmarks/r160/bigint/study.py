"""Prespecified inherited 266-shape, same-address native ABI comparison."""
from pathlib import Path
import subprocess as S
import csv
import json
import hashlib
import time
import os
import platform
import ctypes as C

R = Path(__file__).resolve().parents[3]
D = R / 'build/r160/bigint'
E = R / os.environ.get('KRU_BIG160_EVIDENCE', 'evidence/r160/bigint/study')
E.mkdir(parents=True, exist_ok=True)
sha = lambda p: hashlib.sha256(p.read_bytes()).hexdigest()
S.run(['gcc', '-O2', R / 'benchmarks/r160/bigint/paired.c', '-ldl',
       '/usr/lib/x86_64-linux-gnu/libgmp.so.10', '-o', D / 'paired-study'], check=True)
cases = json.loads((R / 'benchmarks/r160/bigint/cases.json').read_text())
manifest = dict(
    address_policy='Same input/output/remainder/work addresses for old,new,A/A,GMP within each seed; five cacheline offsets',
    batch_policy='old,new,A/A share maximum calibrated batch; GMP calibrates separately',
    observer_binary_sha256=sha(D / 'paired-study'),
    observer_compiler=S.check_output(['gcc', '--version'], text=True).splitlines()[0],
    observer_flags=['-O2', '-ldl'], candidate='R160 reciprocal reuse candidate', baseline='immutable R159',
    cpu=next(x.split(':', 1)[1].strip() for x in Path('/proc/cpuinfo').read_text().splitlines() if x.startswith('model name')),
    platform=platform.platform(), boot_id=Path('/proc/sys/kernel/random/boot_id').read_text().strip(),
    candidate_sha256=sha(D / 'candidate.o'), baseline_sha256=sha(D / 'r159.o'),
    observer_sha256=sha(R / 'benchmarks/r160/bigint/paired.c'),
    gmp_sha256=sha(Path('/usr/lib/x86_64-linux-gnu/libgmp.so.10')),
    gmp_version=C.c_char_p.in_dll(C.CDLL('/usr/lib/x86_64-linux-gnu/libgmp.so.10'), '__gmp_version').value.decode(),
    cases=cases, seeds=5, trials=3, calibration_rounds=2, target_batch_ns=5000000, affinity=0,
    threads=1, clock='CLOCK_MONOTONIC_RAW', additional_clock='CLOCK_THREAD_CPUTIME_ID',
    order='random rotation and forward/reverse per trial',
    cold_class='warm process, two calibration rounds, preallocated buffers, no cache flush',
    scope='checked Kru native ABI versus GMP mpn legal-input API; all full outputs compared after every batch',
    unknown=['cycles', 'instructions_retired', 'cache_misses', 'energy', 'peak_rss', 'GMP_private_scratch'],
    start=time.strftime('%Y-%m-%dT%H:%M:%SZ', time.gmtime()))
p = E / 'study-manifest.json'
if p.exists():
    old = json.loads(p.read_text())
    assert all(old[k] == manifest[k] for k in manifest if k != 'start'), 'different study cannot resume'
    manifest['start'] = old['start']
else:
    p.write_text(json.dumps(manifest, indent=2) + '\n')
for index, (mode, an, bn, shift) in enumerate(cases):
    assert sha(D / 'candidate.o') == manifest['candidate_sha256']
    assert sha(D / 'r159.o') == manifest['baseline_sha256']
    out = E / f'study-{mode}-{an}-{bn}-s{shift}.csv'
    if out.exists() and len(list(csv.DictReader(out.open()))) == 60:
        continue
    env = os.environ.copy()
    env['KRU_BENCH155_SHIFT'] = str(shift)
    result = S.run(['taskset', '-c', '0', D / 'paired-study', D / 'candidate.so', D / 'r159.so',
                    str(mode), str(an), str(bn), '5', '3', '5000000'], check=True, capture_output=True, env=env)
    assert len(list(csv.DictReader(result.stdout.decode().splitlines()))) == 60
    tmp = out.with_suffix('.pending')
    tmp.write_bytes(result.stdout)
    tmp.replace(out)
    out.with_suffix('.log').write_bytes(result.stderr)
    print(f'PASS {index + 1}/{len(cases)} {mode} {an} {bn} {shift}', flush=True)
manifest['finish'] = time.strftime('%Y-%m-%dT%H:%M:%SZ', time.gmtime())
p.write_text(json.dumps(manifest, indent=2) + '\n')
