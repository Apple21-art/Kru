#!/usr/bin/env python3
"""Fail-closed R265 backend retirement gate: local aggregate parity is not ABI parity."""
from pathlib import Path
import subprocess,sys,tempfile
ROOT=Path(__file__).resolve().parents[2]
for name in (
    'tests/r265/test_flat_aggregates.py',
    'tests/r264/test_sparse_relocations.py',
    'tests/r263/test_native_encoding.py',
    'tests/r262/test_ir32_import_preflight.py',
    'tests/r261/test_hash_hardening.py',
    'tests/r260/test_symbol_index.py',
    'tests/r260/test_local_index.py',
):
    try:
        result=subprocess.run([sys.executable,str(ROOT/name)],cwd=ROOT,
                              capture_output=True,input=b'',timeout=210)
    except (OSError,subprocess.TimeoutExpired) as e:
        raise SystemExit(f'R265 test infrastructure failure {name}: {e}')
    if result.returncode:
        sys.stderr.buffer.write(result.stderr[-1600:])
        raise SystemExit(f'R265 test failed: {name}')
    print(result.stdout.decode(errors='replace').strip(),flush=True)

with tempfile.TemporaryDirectory(prefix='kru-r265-retirement-') as t:
    d=Path(t)
    source=d/'program.kru'
    mature=d/'mature.elf'
    strict=d/'strict.elf'
    local=('struct Point{x:i32,y:i32}\n'
           'pub fn main()->i32 {let p:=Point{x:3,y:4}; ret p.x+p.y;}\n')
    by_value=('struct Point{x:i32,y:i32}\n'
              'fn sum(p:Point)->i32 {ret p.x+p.y;}\n'
              'pub fn main()->i32 {let p:=Point{x:3,y:4}; ret sum(p);}\n')
    def compile_cmd(args,out):
        out.unlink(missing_ok=True)
        r=subprocess.run(args,cwd=ROOT,capture_output=True,input=b'',timeout=25)
        if (r.returncode==0)!=out.exists():
            raise SystemExit(f'R265 partial or missing ELF: {args}: {r.stderr[-300:]}')
        return r
    for title,code in [('local',local),('by_value',by_value)]:
        source.write_text(code)
        old=compile_cmd([str(ROOT/'kru'),'build',str(source),str(mature)],mature)
        if old.returncode:
            raise SystemExit(f'R265 mature {title} witness unavailable: {old.stderr[-300:]}')
        run=subprocess.run([str(mature)],cwd=ROOT,capture_output=True,input=b'',timeout=10)
        if run.returncode!=7:
            raise SystemExit(f'R265 mature {title} returned {run.returncode}, expected 7')
        new=compile_cmd([str(ROOT/'kru'),'ssa-wide-native',str(source),str(strict)],strict)
        if title=='local':
            if new.returncode:
                raise SystemExit(f'R265 local aggregate parity regression: {new.stderr[-300:]}')
            run=subprocess.run([str(strict)],cwd=ROOT,capture_output=True,input=b'',timeout=10)
            if run.returncode!=7:
                raise SystemExit(f'R265 strict local aggregate returned {run.returncode}')
            print('R265 LOCAL AGGREGATE: mature and strict both return 7',flush=True)
        else:
            if new.returncode==0:
                raise SystemExit('R265 aggregate parameter unexpectedly supported: audit ABI and feature matrix')
            print('R265 AGGREGATE ABI BLOCKER: mature returns 7; strict rejects by-value struct parameter.',flush=True)

print('R265 RETIREMENT BLOCKED: aggregate calls/returns/FFI, wider source/CFG, '
      'general spilling, ownership/unwinding, DWARF parity, general SIMD, '
      'and bootstrap remain unproven.',flush=True)
sys.exit(1)
