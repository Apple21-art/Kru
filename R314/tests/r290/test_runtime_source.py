#!/usr/bin/env python3
"""Offline independent differential oracle for R290 runtime branch lowering.
No Python is used during Kru program compilation or execution.
"""
import hashlib
import os
from pathlib import Path
import random
import struct
import subprocess
import tempfile
ROOT = Path(__file__).resolve().parents[2]
R290 = ROOT / 'tools/experimental/r290'
GEN = (R290 / 'CURRENT').read_text().strip()
BRIDGE = R290 / 'generations' / GEN / 'bridge'
EMITTER = R290 / 'generations' / GEN / 'emitter'
assert len(GEN) == 24 and all(x in '0123456789abcdef' for x in GEN)
checks = 0

def run(argv, *, data=b'', expected=0):
    global checks
    p = subprocess.run([str(x) for x in argv], input=data, capture_output=True, timeout=4)
    assert p.returncode == expected, (argv, p.returncode, expected, p.stderr[:250])
    checks += 1
    return p.stdout

def actual(elf, data, expected):
    global checks
    result = run([elf], data=data)
    assert len(result)==8 and int.from_bytes(result,'little')==expected, (result, expected)
    checks+=1

with tempfile.TemporaryDirectory(prefix='kru-r290-check-') as td:
    d = Path(td)
    rng = random.Random(2902026)
    # The very same ELF must pick different paths when fed different data.
    for i in range(85):
        kind = ['>', '<', '==', '!=', '>=', '<='][i % 6]
        threshold = rng.randrange(0,256)
        baseline = rng.randrange(0,80)
        true_delta = rng.randrange(1,50)
        false_delta = rng.randrange(50,100)
        with_local = (i % 4 == 0)
        lhs = 'c' if with_local else 'getc()'
        local = 'let c:i32=getc();' if with_local else ''
        body = (f'fn main()->i64{{var v:i64={baseline};{local}'
                f'if {lhs}{kind}{threshold}{{v=v+{true_delta};}}'
                f'else{{v=v+{false_delta};}}ret v;}}')
        source=d/f'src{i}.kru'; source.write_text(body)
        ir=d/f'src{i}.ir32'
        run([ROOT/'kru','emit-ir32',source,ir])
        packet=run([BRIDGE],data=ir.read_bytes())
        assert packet[:8]==b'KCFG284!' and struct.unpack_from('<I',packet,8)[0]==3
        checks+=1
        elfbytes=run([EMITTER],data=packet)
        elf=d/f'exe{i}'; elf.write_bytes(elfbytes); elf.chmod(0o700)
        # Verify actual source and expected runtime semantics against both
        # the native new emitter and the mature wide-native compiler.
        mature=d/f'mature{i}'; run([ROOT/'kru','wide-native',source,mature]);
        data_cases=[None,0,1,255,threshold,max(0,threshold-1),min(255,threshold+1)]
        for value in data_cases:
            cond_value = -1 if value is None else value
            condition={'<':cond_value<threshold,'>':cond_value>threshold,'==':cond_value==threshold,'!=':cond_value!=threshold,'>=':cond_value>=threshold,'<=':cond_value<=threshold}[kind]
            expected=baseline+(true_delta if condition else false_delta)
            stdin=b'' if value is None else bytes([value])
            actual(elf, stdin, expected)
            # Production convention is process exit code, not stdout u64.
            prod=subprocess.run([mature], input=stdin, capture_output=True, timeout=4)
            assert prod.returncode==expected, (body,value,prod.returncode,expected)
            checks+=1
        # Old v2 packets must generate byte-for-byte the same ELF from both
        # R289 and R290 (tested separately below).
    # One-arm joins retain the original entry value on the false edge.
    for i in range(12):
        threshold=rng.randrange(0,256)
        src=d/f'onearm{i}.kru'
        src.write_text(f'fn main()->i64{{var v:i64=4;if getc()>{threshold}{{v=v+7;}}ret v;}}')
        ir=d/f'onearm{i}.ir32'
        run([ROOT/'kru','emit-ir32',src,ir])
        pkt=run([BRIDGE],data=ir.read_bytes())
        ebytes=run([EMITTER],data=pkt)
        elf=d/f'onearm{i}.elf';elf.write_bytes(ebytes);elf.chmod(0o700)
        for value in (None,0,threshold,255):
            expect=11 if (value is not None and value>threshold) else 4
            actual(elf, b'' if value is None else bytes([value]), expect)
    for name in ('branch_true','branch_false'):
        ir=d/f'{name}.ir32'; run([ROOT/'kru','emit-ir32',ROOT/f'tests/r289/{name}.kru',ir]);
        old_packet=run([ROOT/'tools/experimental/r289/kru-ir32-machine-r289'],data=ir.read_bytes())
        new_packet=run([BRIDGE],data=ir.read_bytes())
        assert old_packet==new_packet; checks+=1
        old=run([ROOT/'tools/experimental/r289/kru-ssa-machine-r289'],data=old_packet)
        new=run([EMITTER],data=new_packet)
        assert old==new;checks+=1
    # Mutate each v3 metadata member and prove no bytes are published.
    fixture=d/'src0.ir32'
    original=run([BRIDGE],data=fixture.read_bytes())
    for offset, value in ((8,4),(8,0),(40,0),(40,9999),(44,0),(44,9999),(48,0),(48,14),(52,2)):
        raw=bytearray(original);struct.pack_into('<I',raw,offset,value)
        p=subprocess.run([str(EMITTER)],input=bytes(raw),capture_output=True,timeout=3)
        assert p.returncode==64 and p.stdout==b'',(offset,value,p.returncode,len(p.stdout))
        checks+=1
    # Unsupported effects or two GETC operations fail closed.
    negative=(
        'fn main()->i64{var v:i64=2;let a:i32=getc();let b:i32=getc();if a>0{v=v+5;}else{v=v+8;}ret v;}',
        'fn main()->i64{var v:i64=2;if getc()+1>3{v=v+5;}else{v=v+8;}ret v;}',
        'fn main()->i64{var v:i64=2;let a:i32=getc();if a+1>3{v=v+5;}else{v=v+8;}ret v;}',
    )
    for j,content in enumerate(negative):
        source=d/f'bad{j}.kru'; source.write_text(content)
        ir=d/f'bad{j}.ir32'
        run([ROOT/'kru','emit-ir32',source,ir])
        p=subprocess.run([str(BRIDGE)],input=ir.read_bytes(),capture_output=True,timeout=3)
        assert p.returncode==64 and p.stdout==b''
        checks+=1
print(f'R290 runtime source differential: {checks} assertions passed')
