#!/usr/bin/env python3
"""R178: wide-register ABI, checked coloring, native backend, and mutations."""
import json
import os
from pathlib import Path
import random
import struct
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / 'tools' / 'development'))
from wide_machine178 import H, D, W, WITNESS, MAGIC, TMAGIC, WideProgram, WideError
from verify_machine176 import Program

ENV = dict(os.environ, PATH='/nonexistent')
RNG = random.Random(178)
KRU = ROOT / 'kru'
R = lambda op, dst=0, a=0, b=0, imm=0: (op, dst, a, b, imm & 0xffffffff)


def make(bodies, arities=None, types=None, results=None, lengths=None):
    arities = arities if arities is not None else [0] * len(bodies)
    types = types if types is not None else [{} for _ in bodies]
    results = results if results is not None else [1] * len(bodies)
    directory = bytearray()
    records = bytearray()
    witness = bytearray()
    pos = 0
    for i, (body, argc, tags, result) in enumerate(zip(bodies, arities, types, results)):
        directory += D.pack(pos, len(body), argc)
        records += b''.join(W.pack(*n) for n in body)
        pos += len(body)
        high = max((max(n[1:4]) for n in body), default=0)
        nregs = lengths[i] if lengths is not None else max(16, high + 1, *(x+1 for x in tags))
        type_map = bytearray([1])*nregs
        for v,t in tags.items():
            type_map[v] = t
        witness += WITNESS.pack(result, bytes(type_map[:argc]) + bytes(16-argc), nregs)
        witness += type_map + b'\0'
    return H.pack(MAGIC, len(bodies), pos) + directory + records + H.pack(TMAGIC, len(bodies), pos) + witness


def lots_of_dead_values(n):
    # Over 254 unique register identifiers, with bounded actual liveness.
    body = [R(1, 301+i, imm=(i*11+17)&255) for i in range(n)]
    body.append(R(6,301+n-1))
    return make([body]), (11*(n-1)+17)&255


def pressure(n):
    # All n constants remain live until the reduction; a true pressure test.
    values = [400+2*i for i in range(n)]
    acc = 1900
    body = [R(1,v,imm=(i+1)) for i,v in enumerate(values)]
    body.append(R(15,acc,values[0],values[1]))
    body.extend(R(15,acc,acc,v) for v in values[2:])
    body.append(R(6,acc))
    return make([body]),(n*(n+1)//2)&255


def call16():
    inputs = [1200+i for i in range(16)]
    staged = 1800
    main = [R(1,v,imm=i+1) for i,v in enumerate(inputs)]
    main += [R(11,staged+i,v) for i,v in enumerate(inputs)]
    main += [R(5,2200,1,staged,16),R(6,2200)]
    f = [R(15,3010,0,1)]
    f += [R(15,3010,3010,i) for i in range(2,16)]
    f += [R(6,3010)]
    return make([main,f],[0,16],[{staged+i:0 for i in range(16)},{}]),136


def diamond(x, left, right):
    main = [R(1,1500,imm=x),R(11,1600,1500),R(5,1700,1,1600,1),R(6,1700)]
    # Two branches, one mutable wide destination; join must preserve types/values.
    f = [R(1,3020,imm=4),R(12,3050,0,3020),R(8,a=3050,imm=len(main)+6),
         R(1,3090,imm=left),R(11,3900,3090),R(7,imm=len(main)+8),
         R(1,3091,imm=right),R(11,3900,3091),R(6,3900)]
    return make([main,f],[0,1],[{1600:0},{}]), left if x < 4 else right


def double_call():
    # Same argument staging location reused across separate calls. The source
    # values and return values overlap in lifetime, so their colors must not.
    main = [R(1,1200,imm=14), R(1,1201,imm=25),
            R(11,2200,1200), R(5,2500,1,2200,1),
            R(11,2200,1201), R(5,2501,1,2200,1),
            R(15,2502,2500,2501), R(6,2502)]
    callee = [R(1,3300,imm=3), R(15,3500,0,3300), R(6,3500)]
    return make([main,callee],[0,1],[{2200:0},{}]),45


def dynamic_loop(n):
    body=[R(1,1500,imm=0),R(1,1300,imm=0),R(1,1200,imm=1),R(1,1100,imm=n),
          R(12,2900,1500,1100),R(8,a=2900,imm=9),R(15,1300,1300,1500),
          R(15,1500,1500,1200),R(7,imm=4),R(6,1300)]
    return make([body]),sum(range(n))&255


def mixed64():
    body=[R(1,1500,imm=0x7fffffff),R(1,2100,imm=0x7fffffff),
          R(2,3200,1500,2100),R(1,3900,imm=0),R(24,4000,3200,3900),R(6,4000)]
    return make([body], types=[{1500:2,2100:2,3200:2,3900:2,4000:2}], results=[2],
                lengths=[4001]),0


def native_check(data, answer, folder, name, use_independent_physical=False):
    compact, stats=WideProgram(data).convert()
    assert stats['narrow_verifier']['reachable_records'] == stats['records']
    program=Program(compact)
    predicted=program.evaluate()
    assert predicted==answer,(name,'oracle',predicted,answer)
    machine=folder/'narrow.machine'
    elf=folder/'native.elf'
    machine.write_bytes(compact)
    result=subprocess.run([str(KRU),'machine-build',str(machine),str(elf)],
                          capture_output=True,env=ENV,timeout=30)
    assert result.returncode==0,(name,'native emission',result.stderr.decode(errors='replace'))
    result=subprocess.run([str(elf)],capture_output=True,env=ENV,timeout=10)
    assert result.returncode==answer,(name,'native execution',result.returncode,answer)
    if use_independent_physical:
        physical=subprocess.run([sys.executable,str(ROOT/'tools/development/verify_physical177.py'),str(elf)],
                                capture_output=True,env={**ENV,'PATH':'/usr/bin:/bin'},timeout=15)
        assert physical.returncode==0,(name,'physical check',physical.stderr.decode(errors='replace'))
    return stats


def main():
    cases=[]
    for n in (255,300,350,400,480):
        cases.append((f'nonoverlap_{n}',*lots_of_dead_values(n)))
    for n in (16,64,128,180,220,235,250,253):
        cases.append((f'pressure_{n}',*pressure(n)))
    cases.append(('call16',*call16()))
    cases.append(('double_call',*double_call()))
    for x in (0,3,4,8):
        cases.append((f'branch_{x}',*diamond(x,21,42)))
    for n in (0,1,4,20,47):
        cases.append((f'loop_{n}',*dynamic_loop(n)))
    cases.append(('typed64',*mixed64()))
    for i in range(80):
        n=RNG.randrange(30,235)
        cases.append((f'random_pressure_{i}',*pressure(n)))
    results = {'wide_cases':0,'oracle_native_comparisons':0,'mutations_rejected':0,
               'max_wide_id':0,'max_distinct_registers':0,'max_live':0,
               'examples':{}}
    with tempfile.TemporaryDirectory(prefix='r178-wide-') as td:
        folder=Path(td)
        for name,data,want in cases:
            stats=native_check(data,want,folder,name,name in ('pressure_220','call16','branch_3'))
            f=stats['functions'][0]
            results['wide_cases']+=1
            results['oracle_native_comparisons']+=2
            results['max_wide_id']=max(results['max_wide_id'],f['wide_register_slots']-1)
            results['max_distinct_registers']=max(results['max_distinct_registers'],f['distinct_used_registers'])
            results['max_live']=max(results['max_live'],stats['peak_live'])
            if name in ('nonoverlap_480','pressure_253','call16'):
                results['examples'][name]=stats
        # Tight >254 active ranges cannot fit any 8-bit Machine format.
        bad,_=pressure(255)
        errors=[('pressure255',bad)]
        bad,_=lots_of_dead_values(300)
        errors += [('trailer',bad[:-1]+b'\xff')]
        errors += [('truncated',bad[:-7])]
        errors += [('badmagic',b'BROKEN!!'+bad[8:])]
        errors += [('trailing',bad+b'\0')]
        # Definedness: change return register to an unwritten value.
        mutate=bytearray(bad)
        # Last record of single function at header(16)+directory(8)+299*12.
        struct.pack_into('<H',mutate,16+8+299*12+1,3999)
        errors += [('undefined',bytes(mutate))]
        # Corrupt the first width to make an invalid opcode.
        mutate=bytearray(bad)
        mutate[24]=0xff
        errors += [('badopcode',bytes(mutate))]
        # Mixed scalar types in one live set deliberately require different colors.
        for label,data in errors:
            try:
                WideProgram(data).convert()
            except WideError:
                results['mutations_rejected']+=1
            else:
                raise AssertionError(('failure was accepted',label))
    assert results['wide_cases']==len(cases)
    assert results['mutations_rejected']==7
    print(json.dumps(results,indent=2,sort_keys=True))
    return results

if __name__=='__main__':main()
