#!/usr/bin/env python3
"""Developer-only R130 ABI bridge oracle: opaque high u64 bits via XMM0.

No C/Clang/LLVM participates in Kru compilation. These tests construct the
new, strictly validated Machine IR opcodes from R129's valid native source IR.
They do NOT claim source-level f64 is supported.
"""
from pathlib import Path
import importlib.util
import itertools
import os
import struct
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[2]
SPEC = importlib.util.spec_from_file_location('r129matrix', ROOT/'tests/r129/matrix.py')
mod = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(mod)
MACHINE = ROOT/'compiler/prebuilt/kru-machine37.elf'
OLD_MACHINE = ROOT/'tests/r129/r129-machine37.elf' # Optional comparison if available

def run(args, data=None):
    return subprocess.run([str(a) for a in args], input=data, capture_output=True,
                          timeout=10, env={'PATH':os.environ.get('PATH','/usr/bin:/bin')})

def require(result, msg):
    assert result.returncode == 0, (msg, result.returncode, result.stderr[:500])

def change_pair_class(wire):
    """Only change physical register-class opcodes; typed result tags stay fixed."""
    stream = bytearray(wire)
    assert stream[:8] == b'KRMACH62'
    funcs, count = struct.unpack_from('<II',stream,8)
    start = 16 + 8*funcs
    calls = rets = 0
    for i in range(count):
        p = start + 8*i
        if stream[p] == 38:
            stream[p] = 40
            rets += 1
        elif stream[p] == 39:
            stream[p] = 41
            calls += 1
    assert calls and rets
    assert stream[start + 8*count:start + 8*count+8] == b'KRMTYP62'
    return bytes(stream),calls,rets

def main():
    cases = 0
    calls = 0
    rets = 0
    rejects = 0
    with tempfile.TemporaryDirectory(prefix='kru-r130-') as temp:
        work = Path(temp)
        for typ, shape, values in itertools.product(mod.TYPES,range(6),range(4)):
            program = mod.program(typ,'u64',shape,values)
            source = work/'input.kru'
            source.write_text(program)
            original = work/'original.machine'
            result = run([ROOT/'kru','typed-machine',source,original])
            require(result,(typ,shape,values,'typed machine'))
            original_bytes = original.read_bytes()
            changed,cs,rs = change_pair_class(original_bytes)
            assert cs >= 1 and rs >= 1
            calls += cs
            rets += rs
            built = run([MACHINE],changed)
            require(built,(typ,shape,values,'native SSE bridge'))
            target = work/'sse.elf'
            target.write_bytes(built.stdout)
            target.chmod(0o755)
            result = run([target])
            require(result,(typ,shape,values,'SSE bridge output'))
            assert not result.stdout and not result.stderr
            # The materialized x86-64 payload must actually move across XMM0.
            assert b'\x66\x48\x0f\x6e\xc0' in built.stdout, 'missing movq xmm0,rax'
            assert b'\x66\x48\x0f\x7e\xc0' in built.stdout, 'missing movq rax,xmm0'
            # The older GPR/GPR ABI path must remain valid and operational.
            baseline = run([MACHINE],original_bytes)
            require(baseline,'unaltered R129 backend path')
            original_exe=work/'original.elf'
            original_exe.write_bytes(baseline.stdout)
            original_exe.chmod(0o755)
            require(run([original_exe]),'unaltered output')
            cases += 1
            if typ=='i32' and shape==0 and values==0:
                # Negative checks must produce no code. Forbid a mixed call
                # targeting an INTEGER/INTEGER callee and wrong SSE bits tag.
                funcs,count=struct.unpack_from('<II',changed,8)
                core=16+8*funcs
                trailer=core+8*count
                for mutate in ('wrong_high_type','ret_class_mismatch',
                               'call_class_mismatch','bad_magic','legacy_mode'):
                    forged=bytearray(changed)
                    if mutate=='wrong_high_type':
                        forged[trailer+16+273*funcs+1]=2 # high witness must be u64 bits
                    elif mutate=='ret_class_mismatch':
                        target=next(forged[core+8*i+2] for i in range(count)
                                    if forged[core+8*i]==41)
                        first,length=struct.unpack_from('<HH',forged,16+8*target)
                        last=core+8*(first+length-1)
                        assert forged[last]==40
                        forged[last]=38
                    elif mutate=='call_class_mismatch':
                        for i in range(count):
                            if forged[core+8*i]==41:
                                forged[core+8*i]=39; break
                    elif mutate=='bad_magic':
                        forged[:8]=b'KRMACH60'
                    else:
                        forged[:8]=b'KRMACH31'
                    invalid=run([MACHINE],forged)
                    assert invalid.returncode!=0 and not invalid.stdout, (mutate,invalid.returncode)
                    rejects += 1
    print(f'R130 PASS: {cases}/96 source-to-typed-MIR SSE bridge cases, '
          f'{calls} mixed calls/{rets} mixed returns, {rejects}/5 invalid ABI wires rejected')

if __name__=='__main__':
    main()
