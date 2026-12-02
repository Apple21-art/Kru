"""Measure R310, R311 and size-tuned GCC/Clang on matched checksums."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import random
import statistics
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / 'benchmarks/r310'))
from compare import capacity, require


def benchmark(w, rounds):
    cpu = max(os.sched_getaffinity(0))
    os.sched_setaffinity(0, {cpu})
    gcc = os.getenv('KRU_BENCH_GCC', 'gcc')
    clang = os.getenv('KRU_BENCH_CLANG', 'clang')
    old, = (ROOT/'.kru-releases').glob('r310-*/kru')
    seed = json.loads((ROOT/'R309-Benchmarks.json').read_text())
    flags = seed['c_flags']
    crt = w/'crt.S'
    crt.write_text(seed['startup_assembly'])
    stub = w/'crt.o'
    require(['as', '--64', '-o', stub, crt])
    timer = w/'clock'
    meter = w/'memory'
    require([gcc, '-O2', ROOT/'benchmarks/r310/time_child.c', '-o', timer])
    require([gcc, '-O2', ROOT/'benchmarks/r296/measure_child.c', '-o', meter])
    policy = ROOT/'benchmarks/r303/compact.ld'
    size_flags = ['-ffunction-sections', '-fdata-sections', '-Wl,--gc-sections,-z,nosectionheader', f'-Wl,-T,{policy}']
    rng = random.Random(311)
    report = {'logical_cpu': cpu, 'cpu': next(l.split(':',1)[1].strip() for l in Path('/proc/cpuinfo').read_text().splitlines() if l.startswith('model name')),
              'versions': {k:require([tool,'--version'])[0].stdout.decode().splitlines()[0] for k,tool in [('gcc',gcc),('clang',clang),('gnu_ld','ld')]},
              'rounds': rounds,'c_flags': flags, 'c_size_flags': size_flags, 'link_script': policy.read_text(), 'c_start': crt.read_text(), 'cases': {}}
    for size, iterations in [(8,8192),(64,8192),(92,8192),(92,131072)]:
        capacity.ITERATIONS = iterations
        source, c_source, expected = capacity.make(size)
        ks, cs = w/'case.kru', w/'case.c'
        ks.write_text(source)
        cs.write_text(c_source)
        commands = {'r310':[old,'build',ks], 'r311':[ROOT/'kru','build',ks], 'r311-compact':[ROOT/'kru','build','--compact',ks],
                    'gcc-compact':[gcc,*flags,*size_flags,cs,stub,'-o'], 'clang-compact':[clang,*flags,*size_flags,cs,stub,'-o']}
        rows = {}
        for name, argv in commands.items():
            out = w/name
            result,_ = require([*argv,out])
            for args in ([], ['x']):
                r,_ = require([out,*args],status=19)
                assert not r.stdout and not r.stderr
            rows[name] = {'elf_bytes': out.stat().st_size,'sha256': hashlib.sha256(out.read_bytes()).hexdigest(),
                          'diagnostics':result.stderr.decode(), 'compile_ms': [], 'runtime_ms': [], 'compile_peak_kib': []}
        assert (w/'r310').read_bytes() == (w/'r311').read_bytes()
        assert (w/'r311').read_bytes()[512:] == (w/'r311-compact').read_bytes()[176:]
        for name, row in rows.items():
            out = w/name
            out.unlink()
            for _ in range(3):
                r,_ = require([meter,*commands[name],out])
                row['compile_peak_kib'].append(int(r.stdout))
                out.unlink()
        order = list(commands)
        for _ in range(rounds):
            rng.shuffle(order)
            for name in order:
                out = w/name
                row = rows[name]
                r,_ = require([timer,*commands[name],out])
                assert r.stderr.decode() == row['diagnostics']
                row['compile_ms'].append(int(r.stdout)/1e6)
                r,_ = require([timer,out],status=19)
                assert not r.stderr
                row['runtime_ms'].append(int(r.stdout)/1e6)
                assert hashlib.sha256(out.read_bytes()).hexdigest()==row['sha256']
                out.unlink()
        for row in rows.values():
            for key in ('compile_ms', 'runtime_ms', 'compile_peak_kib'):
                row['median_'+key] = statistics.median(row[key])
        report['cases'][f'{size}x{iterations}']={'expected_u32':expected,'kru_source':source,'c_source':c_source,'routes':rows}
    return report


if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('output',type=Path)
    p.add_argument('--rounds',type=int,default=31)
    args=p.parse_args()
    if args.rounds<1:
        p.error('rounds must be positive')
    with tempfile.TemporaryDirectory(prefix='kru311-bench-') as d:
        args.output.write_text(json.dumps(benchmark(Path(d),args.rounds),indent=2)+'\n')
