#!/usr/bin/env python3
"""R254 additional wide-feature audit. Fails closed by design.

This is a SELECTED smoke test, NOT proof of full-language parity and NOT
permission to delete the mature compiler. Every audited feature must compare
stdout/stderr/status; a mature-source rejection means an INVALID test sample.
"""
from pathlib import Path
from importlib.machinery import SourceFileLoader
import subprocess, tempfile, sys
ROOT=Path(__file__).resolve().parents[2]
previous=SourceFileLoader('r253_retirement',str(ROOT/'tools/development/r253_retirement_gate.py')).load_module()
CASES={**previous.CASES,
 'fenv restore and state':'fn main()->i32 {let old:i32=fpsetround(2);let cur:i32=fpgetround();let rest:i32=fpsetround(old);ret cur+rest;}\n',
 'fenv sticky bits':'fn main()->i32 {let x:i32=fpclearflags();ret fpflags();}\n',
 'f64 bit reinterpretation':'fn main()->i32 {let a:u64=9223372036854775808;ret bits64(f64bits(a))==a;}\n',
 'f64 next upward':'fn main()->i32 {ret bits64(nextup64(f64bits(0)))==1;}\n',
 'f64 next downward':'fn main()->i32 {ret bits64(nextdown64(f64bits(0)))==9223372036854775809;}\n',
 'f64 IEEE total ordering':'fn main()->i32 {ret totalorder64(f64bits(9223372036854775808),f64bits(0));}\n',
 'f64 normal classification':'fn main()->i32 {ret isnormal64(float64(1));}\n',
 'f64 subnormal classification':'fn main()->i32 {ret issubnormal64(f64bits(1));}\n',
 'f64 signed zero classification':'fn main()->i32 {ret iszero64(f64bits(9223372036854775808));}\n',
 'i64-f64 conversion':'fn main()->i32 {let x:i64=-17;ret trunci64(float64i64(x))==x;}\n',
 'u64-f64 high-bit conversion':'fn main()->i32 {let x:u64=9223372036854775808;ret truncu64(float64u64(x))==x;}\n',
 'u64-f64 rounding to 2^64':'fn main()->i32 {let x:u64=18446744073709551615;ret bits64(float64u64(x))==4895412794951729152;}\n',
}
def call(*args):
    return subprocess.run([str(x) for x in args],cwd=ROOT,input=b'',capture_output=True,timeout=20)
def main():
    passed=[];blocked=[];invalid=[]
    with tempfile.TemporaryDirectory(prefix='kru-r254-audit-') as t:
        d=Path(t)
        for i,(name,source) in enumerate(CASES.items()):
            f=d/f'{i}.kru';f.write_text(source)
            mature=d/f'{i}.old.elf';wide=d/f'{i}.wide.elf'
            a=call(ROOT/'kru','build',f,mature)
            if a.returncode or not mature.exists():
                invalid.append((name,a.stderr[-120:]));continue
            b=call(ROOT/'kru','ssa-wide-native',f,wide)
            if b.returncode or not wide.exists():
                assert not wide.exists(),(name,'partial output published')
                blocked.append(name+' (wide compile)');continue
            m=call(mature);w=call(wide)
            if (m.returncode,m.stdout,m.stderr)==(w.returncode,w.stdout,w.stderr):
                passed.append(name)
            else:
                blocked.append(name+' (observable mismatch)')
    for name in passed:print('PASS   ',name)
    for name in blocked:print('BLOCKED',name)
    for name,error in invalid:print('INVALID AUDIT SAMPLE',name,error)
    print(f'R254 selected feature audit: {len(passed)} pass, {len(blocked)} blocked, {len(invalid)} invalid')
    print('RETIREMENT RED: non-exhaustive cases; wide-only full HIR/SSA, aggregate/FFI ABI, ownership, debugger, CPU and bootstrap gates remain unproven.')
    return 1
if __name__=='__main__':sys.exit(main())
