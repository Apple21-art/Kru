#!/usr/bin/env python3
"""R61 paired native backend comparison, developer-only.

Usage: python3 benchmarks/strength_reduction.py --baseline-zip /path/to/Kru-R60.1-...zip
    or python3 benchmarks/strength_reduction.py --baseline-elf /path/to/r60-machine37.elf

No host assembler/compiler is used to build tested Kru programs.
"""
import argparse
import ctypes as C
import json
import mmap
from pathlib import Path
import statistics
import struct
import subprocess
import tempfile
import time
import zipfile

ROOT = Path(__file__).resolve().parents[1]
NEW = ROOT / 'build/bootstrap/kru-machine37.elf'
TESTS = {
    'u64_rem_1024': 'pub fn main(x:u64)->u64{var a:=x;var j:=0;while j<2000000{a=((a%1024u64)+(a>>3u64))^cast<u64>(j);j+=1}ret a}',
    'i64_div_8': 'pub fn main(x:i64)->i64{var a:=x;var j:=0;while j<2000000{a=(a/8i64)^cast<i64>(j);a+=19i64;j+=1}ret a}',
    'u32_div_256': 'pub fn main(x:u32)->u32{var a:=x;var j:=0;while j<2000000{a=(a/256u32)^cast<u32>(j);a+=17u32;j+=1}ret a}',
}

def emit(stage, wire):
    return subprocess.run([str(stage)], input=wire, capture_output=True, check=True).stdout

def open_function(image):
    entry = 0x209 + struct.unpack_from('<i', image, 0x205)[0]
    mapping = mmap.mmap(-1, len(image), prot=mmap.PROT_READ | mmap.PROT_WRITE | mmap.PROT_EXEC)
    mapping.write(image)
    fun = C.CFUNCTYPE(C.c_uint64, C.c_uint64)(C.addressof(C.c_char.from_buffer(mapping)) + entry)
    return mapping, fun

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    options = parser.add_mutually_exclusive_group(required=True)
    options.add_argument('--baseline-zip', type=Path, help='Unmodified Kru R60.1 source archive')
    options.add_argument('--baseline-elf', type=Path, help='Unmodified R60.1 machine stage ELF')
    parser.add_argument('--output', type=Path, default=ROOT/'build/strength-reduction.json')
    args = parser.parse_args()
    subprocess.run([str(ROOT/'kru'), 'native-bootstrap'], check=True, capture_output=True)
    with tempfile.TemporaryDirectory(prefix='kru-optimizer-') as directory:
        directory = Path(directory)
        baseline = args.baseline_elf
        if args.baseline_zip:
            with zipfile.ZipFile(args.baseline_zip) as archive:
                literal = archive.read('Kru/compiler/machine/machine37.elf.hex').decode()
            baseline = directory/'baseline.elf'
            baseline.write_bytes(bytes.fromhex(literal))
            baseline.chmod(0o755)
        results = []
        for label, source in TESTS.items():
            (directory/'case.kru').write_text(source)
            subprocess.run([str(ROOT/'kru'), 'typed-machine', str(directory/'case.kru'),
                            str(directory/'case.kmach')], capture_output=True, check=True)
            wire = (directory/'case.kmach').read_bytes()
            old_image, new_image = emit(baseline, wire), emit(NEW, wire)
            old_mem, old_fn = open_function(old_image)
            new_mem, new_fn = open_function(new_image)
            for seed in [1, 3, 7, 51, 0x7fffffff, 0xeffe]:
                assert old_fn(seed) == new_fn(seed), (label, seed)
            for _ in range(2):
                old_fn(51)
                new_fn(51)
            samples = {'old': [], 'new': []}
            for trial in range(9):
                sequence = [('old', old_fn), ('new', new_fn)]
                if trial % 2:
                    sequence.reverse()
                for name, function in sequence:
                    start = time.perf_counter_ns()
                    function(51)
                    samples[name].append((time.perf_counter_ns() - start)/1e6)
            a, b = (statistics.median(samples[key]) for key in ('old','new'))
            result = {'workload': label, 'old_ms': a, 'new_ms': b, 'speedup': a/b,
                      'raw': samples, 'elf_bytes_old': len(old_image), 'elf_bytes_new': len(new_image)}
            results.append(result)
            print(f'{label}: {a:.4f} → {b:.4f} ms ({a/b:.2f}x); ELF {len(old_image)} → {len(new_image)} bytes')
            del old_fn, new_fn
            old_mem.close()
            new_mem.close()
        args.output.parent.mkdir(parents=True, exist_ok=True)
        args.output.write_text(json.dumps(results, indent=2))
        print(f'Raw nine-trial measurements: {args.output}')

if __name__ == '__main__':
    main()
