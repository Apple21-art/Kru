#!/usr/bin/env python3
"""Independent-review boundary cases: full-word counts and aliased endpoints."""
from pathlib import Path
import argparse, hashlib, json, subprocess, sys, tempfile
import matrix

ROOT = Path(__file__).resolve().parents[2]

def identity():
    return {str(p.relative_to(ROOT)): hashlib.sha256(p.read_bytes()).hexdigest()
            for p in (ROOT/'compiler/machine/machine37.S',
                      ROOT/'compiler/prebuilt/kru-machine37.elf', Path(__file__),
                      ROOT/'tests/r137/matrix.py')}

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--output', type=Path, default=ROOT/'evidence/r137/review_counts.json')
    a = ap.parse_args()
    start = identity()
    programs = checks = panics = 0
    with tempfile.TemporaryDirectory(prefix='r137-review-counts-') as td:
        d = Path(td)
        for kind in list(matrix.KINDS)[:8]:
            w = matrix.KINDS[kind][2]
            for bank in ('caller', 'callee'):
                for lhs in (0, 1):
                    for dst in (0, 1, 20):
                        stream = matrix.wire(kind, lhs, dst, bank, 'dynamic', 0, True)
                        p = subprocess.run([ROOT/'compiler/prebuilt/kru-machine37.elf'],
                                           input=stream, capture_output=True, check=True)
                        elf = d/'case.elf'; elf.write_bytes(p.stdout)
                        counts = [0, 1, w-1]
                        if w == 32:
                            counts += [(upper << 32) | n for upper in (1, 0x80000000, 0xffffffff)
                                       for n in (0, 1, 31)]
                        args = [[x, n, 0, 0, 0, 0] for x in
                                (0xffffffffffffffff, 0xdeadbeef80000000, 0x1234567800000001)
                                for n in counts]
                        job = d/'job.json'
                        job.write_text(json.dumps([dict(elf=str(elf), args=args)]))
                        q = subprocess.run([sys.executable, ROOT/'tests/r137/matrix.py',
                                            '--execute', job], capture_output=True, check=True)
                        got = json.loads(q.stdout)[0]
                        want = [matrix.expected(kind, lhs, dst, 'dynamic', 0, row, True)
                                for row in args]
                        assert got == want, (kind, bank, lhs, dst, got, want)
                        programs += 1; checks += len(args)
                # Full 64-bit comparison must reject counts with valid low bits.
                # A 32-bit comparison intentionally ignores the dirty upper word.
                counts = ([1 << 32, (1 << 32) | 1, 1 << 63, (1 << 63) | 63,
                           (1 << 64)-1, 64] if w == 64 else
                          [32, 33, 0x80000000, 0xffffffff,
                           (1 << 32) | 32, (1 << 63) | 0xffffffff])
                stream = matrix.wire(kind, 0, 1, bank, 'dynamic', 0, True)
                p = subprocess.run([ROOT/'compiler/prebuilt/kru-machine37.elf'],
                                   input=stream, capture_output=True, check=True)
                elf = d/'panic.elf'; elf.write_bytes(p.stdout)
                for n in counts:
                    job = d/'panic.json'
                    job.write_text(json.dumps([dict(elf=str(elf), args=[[7,n,0,0,0,0]])]))
                    q = subprocess.run([sys.executable, ROOT/'tests/r137/matrix.py',
                                        '--execute', job], capture_output=True)
                    assert q.returncode == 101 and q.stderr.startswith(b'kru:') and not q.stdout, (
                        kind, bank, n, q.returncode, q.stdout, q.stderr)
                    panics += 1
    end = identity()
    assert start == end, 'Reviewed source/image changed during execution; rerun required'
    result = dict(programs=programs, full_word_results=checks, panic_checks=panics,
                  failures=[], identity=start,
                  scope='Dynamic counts with dirty high words, low-word-valid/high-word-invalid 64-bit counts, '
                        'value/count/result aliases, zero-count 32-bit canonical results, both banks. '
                        'Callee bank uses unreachable CALL; live shift result only.')
    a.output.write_text(json.dumps(result, indent=2)+'\n')
    print(json.dumps(result))

if __name__ == '__main__': main()
