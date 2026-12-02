"""Warm static-link comparison. Every compiled program must pass eight full-word vectors."""
from pathlib import Path
import argparse
import json
import os
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT/'benchmarks/r305'))
from scaling import invoke, measure
from calls import suite

if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('--output', required=True, type=Path)
    parser.add_argument('--rounds', type=int, default=9)
    args = parser.parse_args()
    if args.rounds < 1:
        parser.error('at least one measured round required')
    core = min(os.sched_getaffinity(0))
    os.sched_setaffinity(0, {core})
    versions = {}
    for name, driver in [('gcc',os.getenv('KRU_BENCH_GCC','gcc')), ('clang',os.getenv('KRU_BENCH_CLANG','clang')),
                         ('r306',ROOT/'kru'), ('r305',next((ROOT/'.kru-releases').glob('r305-*'))/'kru')]:
        result, _ = invoke([driver, '--version'])
        assert result.returncode == 0, result.stderr
        versions[name] = result.stdout.decode().splitlines()[0]
    baseline = json.loads((ROOT/'R304-Inline-Benchmarks.json').read_text())
    report = {'scope':'Warm source to static ELF, single pinned CPU, randomized compiler order. Process runtime includes spawn, one byte read, four byte writes, and exit. Measured once per build for seed 37. Peak compile RSS via wait4 and snapshots at first read use KiB.', 'rounds':args.rounds, 'cpu':core, 'versions':versions,'results':[]}
    with tempfile.TemporaryDirectory(prefix='kru306-scale-') as tmp:
        base = Path(tmp)
        q,_ = invoke([os.getenv('KRU_BENCH_GCC','gcc'),'-O2',ROOT/'benchmarks/r296/measure_child.c','-o',base/'rss'])
        assert q.returncode == 0, q.stderr
        for size in (1,8,32,125,256):
            item = measure(ROOT, baseline, size, args.rounds, base/str(size), suite, ('r306','r305'), True)
            assert all(row['status']=='passed' for row in item['routes'].values())
            assert item['r306_verified_loop_summaries']==size
            report['results'].append(item)
            args.output.write_text(json.dumps(report,indent=2)+'\n')
            print(size, {key:row['elf_bytes'] for key,row in item['routes'].items()},flush=True)
