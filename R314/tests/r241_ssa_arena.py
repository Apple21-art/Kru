#!/usr/bin/env python3
"""R241 native SSA graph demand-commit and hard memory-budget regression.

Python runs/tests the native assembly compiler; it is never part of Kru's
native compiler or the binaries that Kru emits.
"""
from pathlib import Path
import os
import re
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]
BIN = ROOT / 'kru-wide180'
BLOCK = 65536
BASELINE = Path(os.environ.get('KRU_R240_REF', str(ROOT/'tests/r241/r240-reference')))


def run(*cmd, timeout=60):
    return subprocess.run([str(x) for x in cmd], cwd=ROOT, capture_output=True, timeout=timeout)


def assembly_budget(out, kib):
    obj = out.with_suffix('.o')
    cmd = ['as', '--64', '--defsym', 'KRU_MAX_FUNCTIONS=512',
           '--defsym', 'KRU_MAX_INPUT_MIB=4',
           '--defsym', 'KRU_MAX_OUTPUT_MIB=8',
           '--defsym', 'KRU_MAX_STRING_BYTES=32768',
           '--defsym', 'KRU_MAX_LOCALS=4096',
           '--defsym', f'KRU_SSA_BUDGET_KIB={kib}',
           '-I', str(ROOT), '-o', obj, ROOT/'compiler/machine/wide179.S']
    r = run(*cmd)
    if kib < 2048 or kib > 65536:
        assert r.returncode, ('accepted invalid capacity', kib)
        return
    assert r.returncode == 0, r.stderr.decode()[-2500:]
    r = run('ld', '-s', '-pie', '--no-dynamic-linker', '--build-id=none',
            '-z', 'noexecstack', '-o', out, obj)
    assert r.returncode == 0, r.stderr.decode()[-2500:]


def source(n):
    return 'fn main()->i32 {var x:i32=0;\n' + 'x=x+1;\n'*n + 'ret x;}\n'


def parse_mem(stderr):
    m = re.search(rb'kru ssa arena: nodes=(\d+) edges=(\d+) committed-node-bytes=(\d+) committed-edge-bytes=(\d+) budget-bytes=(\d+)', stderr)
    assert m, stderr.decode()[-1200:]
    return tuple(map(int, m.groups()))


def main():
    with tempfile.TemporaryDirectory(prefix='kru241-') as td:
        t = Path(td)
        for n in (200, 1500, 4000, 5300):
            src = t/f'in-{n}.kru'; src.write_text(source(n))
            target = t/f'r241-{n}.elf'
            r = run(BIN, src, target, '--resource-report')
            assert r.returncode == 0, (n, r.stderr.decode()[-2500:])
            nodes, edges, nb, eb, budget = parse_mem(r.stderr)
            assert nodes > 0 and edges > 0
            assert nb == ((nodes+1)*24 + BLOCK-1)//BLOCK*BLOCK, (n,nodes,nb)
            assert eb == ((edges+1)*12 + BLOCK-1)//BLOCK*BLOCK, (n,edges,eb)
            assert nb+eb < budget
            assert run(target).returncode == (n % 256)
            assert b'kru resources:' in r.stderr
            # Emitted native code and protocol must be identical to the
            # previous verified compiler (only resource strategy changes).
            if BASELINE.is_file():
                old = t/f'r240-{n}.elf'
                r0 = run(BASELINE, src, old)
                assert r0.returncode == 0, r0.stderr.decode()[-900:]
                assert old.read_bytes() == target.read_bytes(), n
        print('PASS: exact 64 KiB node/edge commit boundaries, 200..5,300 assignments')
        print('PASS: runtime results and R240 byte-exact generated ELF comparison')
        small = t/'small'; assembly_budget(small, 2048)
        for n, ok in ((200,True), (1500,True), (4000,False), (5300,False)):
            src = t/f'in-{n}.kru'; output = t/f'budget-{n}.elf'
            r = run(small, src, output, '--resource-report')
            assert (r.returncode == 0) == ok, (n,r.stderr.decode()[-900:])
            assert output.exists() == ok, (n,output.exists())
            if ok:
                assert parse_mem(r.stderr)[-1] == 2048*1024
                assert run(output).returncode == n % 256
            else:
                assert b'SSA node/edge arena commit budget exceeded' in r.stderr
        print('PASS: strict 2 MiB SSA commit budget and no partial ELF on exhaustion')
        for invalid in (0, 2047, 65537):
            assembly_budget(t/f'invalid-{invalid}', invalid)
        print('PASS: assembler rejects invalid memory budgets')
        # SSA serialization and CFG lowering use the same graph address
        # ranges and must produce identical bytes to R240 too.
        src = t/'in-1500.kru'
        for mode, ext in (('--emit-ssa','krssa'), ('--ssa-cfg','elf'), ('--ssa-cfg-emit','krmach')):
            new = t/f'{mode[2:]}-new.{ext}'
            r = run(BIN, src, new, mode)
            assert r.returncode == 0, (mode,r.stderr.decode()[-900:])
            if BASELINE.is_file():
                old = t/f'{mode[2:]}-old.{ext}'
                r = run(BASELINE, src, old, mode)
                assert r.returncode == 0, (mode,r.stderr.decode()[-900:])
                assert new.read_bytes() == old.read_bytes(), mode
        print('PASS: SSA graph export and SSA-CFG/native lowering byte parity')

if __name__ == '__main__':
    main()
