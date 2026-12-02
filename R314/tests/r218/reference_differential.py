#!/usr/bin/env python3
"""Developer-only R217/R218 behavioral and byte-level differential test.

Python is NOT used for Kru production compilation; the script invokes the
assembly-native executables for an optional trusted-reference cross-check.
Usage: python tests/r218/reference_differential.py /path/to/R217/kru-wide180
"""
import argparse
import subprocess
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
CASES = (
    'basic','forward','loop_consume','two_owners_mixed16','early_return',
    'param_shadow','nested_block','deferred_move','borrow_before_move',
    'tail_recurse',
)
MODES = ((),('--debug',),('--baseline',),('--debug','--baseline'))


def main():
    p = argparse.ArgumentParser()
    p.add_argument('reference',type=Path,help='unchanged R217 native compiler executable')
    p.add_argument('--new',type=Path,default=ROOT/'kru-wide180')
    a = p.parse_args()
    ref=a.reference.resolve();new=a.new.resolve()
    if not ref.is_file() or not new.is_file():
        p.error('both reference and new compiler binaries are required')
    tested=0;identical=0
    with tempfile.TemporaryDirectory() as td:
        out=Path(td)
        for name in CASES:
            src=ROOT/'tests'/'r217'/f'{name}.kru'
            for opts in MODES:
                old_elf=out/'r217.elf';new_elf=out/'r218.elf'
                for exe,path in ((ref,old_elf),(new,new_elf)):
                    path.unlink(missing_ok=True)
                    proc=subprocess.run([str(exe),str(src),str(path),*opts],capture_output=True)
                    if proc.returncode:
                        raise SystemExit(f'compile failed {name} {opts}: {proc.stderr.decode(errors="replace")}')
                old=subprocess.run([str(old_elf)],capture_output=True)
                result=subprocess.run([str(new_elf)],capture_output=True)
                assert (old.returncode,old.stdout,old.stderr)==(result.returncode,result.stdout,result.stderr), f'behavior differs: {name} {opts}'
                if old_elf.read_bytes()==new_elf.read_bytes(): identical+=1
                tested+=1
    print(f'R218/R217 reference: {tested}/{tested} behavior matches; {identical}/{tested} byte-identical generated ELFs')

if __name__=='__main__': main()
