"""Differential tests for tracked x86-64 accumulator, argument and literal values."""
from pathlib import Path
from collections import Counter
import argparse
import json
import os
import random
import shutil
import struct
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[2]
CURRENT = ROOT/'.kru-current/kru-machine'
REFERENCE = ROOT/'compiler/prebuilt/kru-machine37.elf'
OPS = (2,3,4,15,16,19,20,21,26,27,28)
MASK = (1<<64)-1
RNG = random.Random(310018)
COUNTS = Counter()


def record(op, d=0, a=0, b=0, value=0):
    return struct.pack('<4BI',op,d,a,b,value & 0xffffffff)


def literal64(dst, scratch, value):
    return [record(25,dst,value=(value+(1<<31))>>32),
            record(1,scratch,value=value),record(2,dst,dst,scratch)]


def packet(body, param, expected):
    main = literal64(0,1,param) + [record(5,2,1,0,1)]
    main += literal64(0,1,expected) + [record(9,2,2,0),record(6,2)]
    desc = struct.pack('<HHB3xHHB3x',0,len(main),0,len(main),len(body),1)
    return b'KRMACH31'+struct.pack('<II',2,len(main)+len(body))+desc+b''.join(main+body)


def alu(op, a, b):
    if op in (2,15): v=a+b
    elif op in (3,16): v=a-b
    elif op==4: v=a*b
    elif op in (19,26): v=a&b
    elif op in (20,27): v=a^b
    else: v=a|b
    return v & (0xffffffff if op in (15,16,19,20,21) else MASK)


def evaluate(body, param):
    slots={0:param}
    for raw in body:
        op,d,a,b,v=struct.unpack('<4BI',raw)
        if op==6: return slots[d]
        if op==1: slots[d]=(v if v<1<<31 else v-(1<<32))&MASK
        elif op==11: slots[d]=slots[a]
        else: slots[d]=alu(op,slots[a],slots[b])
    raise AssertionError('missing return')


def invoke(cmd, data=None, env=None):
    return subprocess.run(cmd, input=data,capture_output=True,timeout=25,env=env)


def run_case(w, body, value, group, *, same=False, expected=None, status=1, guest=False):
    if expected is None: expected=evaluate(body,value)
    data=packet(body,value,expected)
    elfs=[]
    for compiler in (REFERENCE,CURRENT):
        r=invoke([compiler],data)
        assert r.returncode==0 and not r.stderr,(group,r.stderr,body)
        elfs.append(r.stdout)
        dest=w/'program';dest.write_bytes(r.stdout);dest.chmod(0o755)
        run=invoke([dest])
        assert (run.returncode,run.stdout,run.stderr)==(status,b'',b''),(group,compiler,hex(value),hex(expected),run,body)
        COUNTS['host_full_word_executions']+=1
    if same: assert elfs[0]==elfs[1],group
    else: assert elfs[0]!=elfs[1],group
    if guest:
        for model in ('qemu64','Conroe','Nehalem','Haswell-noTSX','Opteron_G3,-misalignsse'):
            q=invoke([guest,'-cpu',model,dest])
            assert (q.returncode,q.stdout,q.stderr)==(status,b'',b''),(model,q)
            COUNTS['guest_executions']+=1
    COUNTS[group]+=1


def main(w, qemu):
    boundaries=(0,1,-1,127,128,-128,-129,0x7fffffff,-0x80000000)
    params=(0,1,0xffffffff,0x8000000000000000,0x01234567fedcba98,MASK)
    for op in OPS:
        for index,c in enumerate(boundaries):
            # Reusing literal slot 1 forces the old global-const test to decline.
            body=[record(1,1,value=71),record(27,2,0,1),record(1,1,value=c),
                  record(op,2,2,1),record(2,2,2,0),record(6,2)]
            param=params[index%len(params)] ^ RNG.getrandbits(64)
            run_case(w,body,param,'literal_width_boundary_cases',guest=qemu if index==0 else None)
        for shape,a,b in (('arg-right',2,0),('arg-left',0,2),('both-acc',2,2),('both-arg',0,0)):
            body=[record(1,1,value=991),record(27,2,0,1),record(op,2,a,b),record(6,2)]
            # Reversed subtraction must preserve RAX when the left value is RDI.
            run_case(w,body,RNG.getrandbits(64),'register_alias_cases',same=shape=='arg-left' and op in (3,16))
    for index in range(72):
        body=[record(11,7,0)]
        cur=7
        for step in range(1+index%27):
            lit=8+step%3
            value=RNG.choice(boundaries) if step%3 else RNG.getrandbits(32)
            body.extend((record(1,lit,value=value),record(11,12,lit)))
            op=RNG.choice(OPS)
            dest=1+step%4
            a,b=(cur,12) if step%2 or op in (3,16) else (12,cur)
            body.extend((record(op,dest,a,b),record(RNG.choice((2,4,15,19,20,21,26,27,28)),dest,dest,0)))
            cur=dest
        body.append(record(6,cur))
        run_case(w,body,params[index] if index<len(params) else RNG.getrandbits(64),'seeded_mixed_chains')
    # Slot 0 is mutable Machine state even though the original SysV RDI survives.
    for result in (0,3,4):
        body=[record(11,4,0),record(1,2,value=7),record(27,0,0,2),
              record(11,3,0),record(1,0,value=-991),record(2,0,3,0)]
        if result==3: body.append(record(11,3,0))
        body.append(record(6,result))
        run_case(w,body,RNG.getrandbits(64),'parameter_rebinding')
    for spec in ('old_left','old_right','old_return','old_copy','reverse_sub','second_live','branch','extra_return'):
        body=[record(1,1,value=-129),record(27,2,0,1),record(11,3,2),
              record(1,1,value=22),record(2,4,2,1)]
        if spec=='old_left':body.append(record(3,4,3,4))
        if spec=='old_right':body.append(record(27,4,4,3))
        if spec=='old_return':body.append(record(6,3))
        if spec=='old_copy':body.extend([record(11,9,3),record(2,4,9,0)])
        if spec=='reverse_sub':body.append(record(16,4,0,4))
        if spec=='second_live':body.extend([record(15,7,0,0),record(2,4,7,4)])
        if spec=='branch':body.append(record(7,value=9+len(body)+1))
        if spec=='extra_return':body.append(record(6,4))
        body.append(record(6,4))
        if spec=='branch':
            run_case(w,body,99,spec,same=True,expected=(((99 ^ ((-129)&MASK))+22)&MASK))
        else:run_case(w,body,99,spec,same=True)
    # Correct result and one-high-bit-different negative control have identical low 32 bits.
    body=[record(1,2,value=3),record(27,2,0,2),record(2,2,2,0),record(6,2)]
    v=0xfedcba9887654321
    run_case(w,body,v,'upper_bit_negative_control',expected=evaluate(body,v)^(1<<63),status=0)
    # The highest legal register number and a near-full legacy module.
    body=[record(11,254,0),record(1,253,value=-128),record(27,254,254,253)]
    for i in range(248):
        body.extend((record(1,253,value=i+8193),record(2,254,254,253)))
    body.extend((record(2,254,254,0),record(6,254)))
    assert len(body)==501
    run_case(w,body,0xff00000076543212,'upper_slot_and_record_boundary')
    # Exercise both known-zero and high-bit-set accumulator states.
    for op in (19,20,21,26,27,28):
        for v in (0,127,128,165,255,256,-1,-2,-255,-256,-257):
            for previous in (2,15):
                body=[record(1,1,value=37),record(previous,2,0,0),
                      record(1,1,value=v),record(op,2,2,1),record(2,2,2,0),record(6,2)]
                run_case(w,body,0x93218765fdbac002,'low_byte_upper_half_cases')
    # Prove dead arithmetic disappears when the leaf restarts from RDI.
    body=[record(1,1,value=75),record(27,2,0,1),record(2,2,2,0),
          record(15,3,0,0),record(6,3)]
    run_case(w,body,0xfedcba9876543210,'argument_restart')
    got=invoke([CURRENT],packet(body,65,130))
    assert got.stdout.endswith(bytes.fromhex('89f801f8c3'))
    # A trap or a second live chain can occur late, after speculative emission.
    body=[record(1,1,value=0),record(20,2,0,1),record(15,2,2,0),
          record(17,4,2,1),record(6,4)]
    data=packet(body,99,1);images=[invoke([c],data) for c in (REFERENCE,CURRENT)]
    assert all(x.returncode==0 for x in images) and images[0].stdout==images[1].stdout
    dest=w/'trap';dest.write_bytes(images[1].stdout);dest.chmod(0o755)
    trap=invoke([dest]);assert trap.returncode==101 and trap.stderr and not trap.stdout
    COUNTS['late_checked_division_trap']+=1
    # Force simultaneous live values beyond the five physical register bank.
    body=[record(1,40,value=109),record(27,2,0,40)]
    for n in range(10):body.extend((record(1,40,value=17+n),record(2,10+n,2,40)))
    for n in range(10):body.append(record(27,2,2,10+n))
    body.append(record(6,2))
    run_case(w,body,0x123400001234,'live_pressure_fallback',same=True)
    # Complete original diagnostics and zero published bytes for corrupt machine modules.
    valid=packet(body,v,evaluate(body,v))
    for bad in (valid[:-1],valid+b'x',b'bad'+valid[3:],valid[:16],valid[:32]+b'\xff'+valid[33:],
                packet([record(11,1,253),record(6,1)],1,0),packet([record(7,value=999),record(6)],1,0)):
        ref=invoke([REFERENCE],bad);new=invoke([CURRENT],bad)
        assert (new.returncode,new.stdout,new.stderr)==(ref.returncode,ref.stdout,ref.stderr) and new.returncode>0 and not new.stdout
        COUNTS['invalid_packets_rejected']+=1
    return dict(COUNTS)


if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('--qemu',action='store_true');args=p.parse_args()
    q=(os.getenv('KRU_QEMU_X86_64') or shutil.which('qemu-x86_64')) if args.qemu else None
    if args.qemu and not q:raise SystemExit('qemu-x86_64 required for full test')
    with tempfile.TemporaryDirectory(prefix='kru310-test-') as tmp:
        print(json.dumps(main(Path(tmp),q),indent=2))
