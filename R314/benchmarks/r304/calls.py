"""Whole-program call workloads, including an affine helper with a runtime seed."""
from pathlib import Path
import argparse
import importlib.util
import json
import shutil
import sys
import subprocess
import time
import tempfile

ROOT = Path(__file__).resolve().parents[2]
spec = importlib.util.spec_from_file_location('call_bench', ROOT/'benchmarks/r303/calls.py')
base = importlib.util.module_from_spec(spec)
spec.loader.exec_module(base)
KERNELS = dict(base.KERNELS, affine_helper=(
    'fn mix(x:i32)->i32{ret x*33+17;}',
    'var x:i32=getc()&255;for i in 0..1000000{x=mix(x);}ret show(x);',
    'static u32 mix(u32 x){return x*33+17;}',
    'u32 x=getbyte()&255;for(u32 i=0;i<1000000;i++)x=mix(x);return show(x);'))


def oracle(name, byte):
    if name != 'affine_helper':
        return base.oracle(name, byte)
    value = byte & 255
    for _ in range(1000000):
        value = (33 * value + 17) & 0xffffffff
    return value



def memory_at_input(image, expected):
    """Observe each linked ELF after exec and before its first input byte."""
    samples = []
    for _ in range(3):
        with subprocess.Popen([image], stdin=subprocess.PIPE, stdout=subprocess.PIPE,
                              stderr=subprocess.PIPE) as process:
            proc = Path('/proc')/str(process.pid)
            try:
                deadline = time.monotonic() + 5
                while True:
                    current = (proc/'syscall').read_text().split()
                    # x86-64 read(0, ..., 1). The input pipe is empty.
                    if len(current) >= 5 and current[0] == '0' and int(current[1], 0) == 0 and int(current[3], 0) == 1:
                        break
                    if process.poll() is not None or time.monotonic() >= deadline:
                        raise RuntimeError('did not reach blocking single-byte input')
                    time.sleep(0.001)
                sample = {}
                for path, fields in [('status', {'VmSize','VmRSS','VmHWM'}),
                                     ('smaps_rollup', {'Rss','Pss','Private_Clean','Private_Dirty'})]:
                    for line in (proc/path).read_text().splitlines():
                        key, _, value = line.partition(':')
                        if key in fields:
                            number, unit = value.split()
                            assert unit == 'kB'
                            sample[key] = int(number)
                assert len(sample) == 7
                stdout, stderr = process.communicate(b'\1', timeout=45)
                assert (process.returncode, stdout, stderr) == (19, expected, b'')
                samples.append(sample)
            finally:
                if process.poll() is None:
                    process.kill()
                    process.communicate()
    return {'unit':'KiB', 'moment':'blocked at first read before input', 'samples':samples}


if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('--rounds', type=int, default=25)
    parser.add_argument('--output', type=Path, required=True)
    args = parser.parse_args()
    if args.rounds < 1:
        parser.error('positive round count required')
    d = Path(tempfile.mkdtemp(prefix='kru304-bench-'))
    try:
        results = base.compare(d, args.rounds, 'r303', KERNELS, oracle, memory_at_input)
    except BaseException:
        print('Benchmark inputs retained in', d, file=sys.stderr)
        raise
    else:
        shutil.rmtree(d)
        args.output.write_text(json.dumps(results, indent=2)+'\n')
