#!/usr/bin/env python3
"""R177: three-way Machine-IR/physical-x86/native execution differential gate.

Independent expectations come from the R176 virtual Machine interpreter. R177
additionally executes decoded physical x86-64 registers, spill bytes, call
frames and branches *without running native code*. The true ELF is then run in
a separate process for a third observation. Mutations are injected into x86
bytes and must be detected by the physical checker or its independent oracle.
"""
import json
import os
from pathlib import Path
import random
import subprocess
import sys
import tempfile

ROOT=Path(__file__).resolve().parents[2]
sys.path.insert(0,str(ROOT/'tests/r176'))
sys.path.insert(0,str(ROOT/'tools/development'))
from semantic_oracle import (R, pack, const, diamond, high_pressure, loop,
                             live_across_call, wide_arithmetic, wide_comparison)
from verify_machine176 import Program
from verify_physical177 import PhysicalError, decode, verify

KRU=ROOT/'kru'
ENV={**os.environ,'PATH':'/nonexistent'}
RNG=random.Random(0x177CAFE)


def build_cases():
    data=[('literal',[const(42)],42,None,None,None)]
    for n in (4,8,16,32,64,96,128,180,220):
        body, want=high_pressure(n)
        data.append((f'pressure_{n}',[body],want,None,None,None))
    for n in (0,1,2,3,5,9,15,41,73):
        bodies,want=loop(n)
        data.append((f'loop_{n}',bodies,want,None,None,None))
    for x in (0,3,4,5,9):
        for a,b in ((21,42),(13,17)):
            bodies,want=diamond(x,a,b)
            data.append((f'diamond_{x}_{a}_{b}',bodies,want,[0,1],None,None))
    bodies,want,argc=live_across_call(16)
    data.append(('live_across_16_args',bodies,want,argc,None,None))
    for signed in (False,True):
        for i in range(32):
            a=RNG.getrandbits(32);b=RNG.getrandbits(32)
            bodies,want,tags,returns=wide_comparison(a,b,signed)
            data.append((f'wide_compare_{signed}_{i}',bodies,want,None,tags,returns))
    for i in range(48):
        a=RNG.getrandbits(32);b=RNG.getrandbits(32);c=RNG.getrandbits(32)
        bodies,want,tags,returns=wide_arithmetic(a,b,c,(2,3,4)[i%3])
        data.append((f'wide_arithmetic_{i}',bodies,want,None,tags,returns))
    for i in range(95):
        n=RNG.randrange(5,221);start=RNG.randrange(1,65535)
        bodies,want=high_pressure(n,start)
        data.append((f'random_pressure_{i}',[bodies],want,None,None,None))
    for i in range(30):
        x=RNG.randrange(0,11);a=RNG.randrange(0,256);b=RNG.randrange(0,256)
        bodies,want=diamond(x,a,b)
        data.append((f'random_diamond_{i}',bodies,want,[0,1],None,None))
    return data


def check_mutations(original:Path, working:Path):
    """Select byte-level corruptions from decoded *real* emitted x86 bytes."""
    result={}
    b=decode(original)
    header=len(original.read_bytes())-len(b.code)
    raw=original.read_bytes()
    def mutated(name,ins,offset,value,reason,expected=None):
        check=bytearray(raw)
        replacement=bytes([value]) if isinstance(value,int) else bytes(value)
        pos=header+ins.pc+offset
        assert check[pos:pos+len(replacement)]!=replacement,(name,ins)
        check[pos:pos+len(replacement)]=replacement
        working.write_bytes(check)
        try:
            physical=verify(working)
            if expected is not None:
                assert physical['exit_code'] != expected, (name,physical)
                result[name]='result discrepancy detected'
            else:
                raise AssertionError(f'{name}: mutated executable accepted {physical}')
        except PhysicalError as error:
            assert reason in str(error),(name,repr(error),reason)
            result[name]=str(error)
    instr=list(b.insns.values())
    # Spill-read displacement: 48 8b 85 f8 ff ff ff -> [rbp-0x400].
    load=next(i for i in instr if i.mnemonic=='mov' and
              i.operands==('rax','QWORD PTR [rbp-0x8]') and i.size==7)
    assert b.code[load.pc:load.pc+3] == b'\x48\x8b\x85'
    mutated('uninitialized_spill_read',load,3,b'\x00\xfc\xff\xff','uninitialized')
    # Broken callee-save restoration: pop rbx (5b) becomes pop rdi (5f).
    pop=next(i for i in instr if i.mnemonic=='pop' and i.operands==('rbx',))
    assert b.code[pop.pc] == 0x5b
    mutated('callee_saved_register_corruption',pop,0,0x5f,'callee-saved')
    # Remove the 8-byte SysV alignment adjustment in the first call frame.
    sub=next(i for i in instr if i.mnemonic=='sub' and
             i.operands==('rsp','0x8') and i.size==4)
    assert b.code[sub.pc+3] == 8
    mutated('call_alignment',sub,3,0,'unaligned SysV call')
    # Mangle caller outgoing argument cleanup; return path must reject.
    add=next(i for i in instr if i.mnemonic=='add' and
             i.operands==('rsp','0x50') and i.size==7)
    assert b.code[add.pc+3]==0x50
    mutated('stack_balance',add,3,0x48,'',None)
    # Alter a conditional branch without breaking framing: the checker must
    # still execute the modified program, but its answer must disagree with
    # the independently interpreted original Machine IR.
    bodies,want=diamond(5,21,42)
    original_packet=pack(bodies,[0,1])
    source=working.with_suffix('.mach')
    source.write_bytes(original_packet)
    branch_elf=working.with_suffix('.branch-elf')
    p=subprocess.run([str(KRU),'machine-build',str(source),str(branch_elf)],
                     capture_output=True,env=ENV,timeout=20)
    assert p.returncode==0,p.stderr
    before=verify(branch_elf)
    assert before['exit_code']==want
    image=bytearray(branch_elf.read_bytes())
    decoded=decode(branch_elf)
    header=len(image)-len(decoded.code)
    branch=next(ins for ins in decoded.insns.values()
                if ins.mnemonic=='jge' and ins.size==6)
    assert image[header+branch.pc:header+branch.pc+2]==b'\x0f\x8d'
    image[header+branch.pc+1]=0x8c  # JGE -> JL
    working.write_bytes(image)
    after=verify(working)
    assert after['exit_code']!=want,(after,want)
    result['branch_direction_corruption']=f'changed {want} to {after["exit_code"]}; oracle mismatch'
    # Reject a truncated or otherwise corrupted ELF rather than guessing.
    working.write_bytes(image[:512])
    try: verify(working)
    except PhysicalError as error: result['truncated_binary_rejected']=str(error)
    else: raise AssertionError('truncated binary was accepted')
    return result


def run():
    cases=build_cases()
    result={'cases':0,'machine_oracle_matches':0,'native_matches':0,
            'physical_matches':0,'max_live':0,'max_stack_reads':0,
            'max_stack_writes':0,'max_call_depth':0,'mutations':{},
            'case_groups':{},'unsupported':[]}
    with tempfile.TemporaryDirectory(prefix='kru-r177-') as temp:
        temp=Path(temp)
        src=temp/'test.mach';elf=temp/'test.elf'
        for name,bodies,want,argc,tags,returns in cases:
            raw=pack(bodies,argc,tags,returns)
            program=Program(raw)
            expected=program.evaluate()
            assert expected == want, (name,expected,want)
            result['machine_oracle_matches']+=1
            src.write_bytes(raw)
            p=subprocess.run([str(KRU),'machine-build',str(src),str(elf)],
                             capture_output=True,env=ENV,timeout=20)
            assert p.returncode==0, (name,p.stderr.decode(errors='replace'))
            elf.chmod(0o700)
            try:
                physical=verify(elf,fuel=200_000)
            except PhysicalError as error:
                result['unsupported'].append({'case':name,'reason':str(error)})
                raise
            assert physical['exit_code']==expected,(name,'physical',physical,expected)
            result['physical_matches']+=1
            p=subprocess.run([str(elf)],capture_output=True,timeout=5,env=ENV)
            assert p.returncode==expected,(name,'native',p.returncode,expected)
            result['native_matches']+=1
            result['cases']+=1
            result['max_live']=max(result['max_live'],program.describe()['peak_live'])
            result['max_stack_reads']=max(result['max_stack_reads'],physical['stack_reads'])
            result['max_stack_writes']=max(result['max_stack_writes'],physical['stack_writes'])
            result['max_call_depth']=max(result['max_call_depth'],physical['max_call_depth'])
            group=name.split('_')[0]
            result['case_groups'][group]=result['case_groups'].get(group,0)+1
        # Use the known spill-heavy 16-argument case for targeted corruption.
        bodies,want,argc=live_across_call(16)
        src.write_bytes(pack(bodies,argc))
        p=subprocess.run([str(KRU),'machine-build',str(src),str(elf)],
                         capture_output=True,env=ENV,timeout=20)
        assert p.returncode==0,p.stderr
        assert verify(elf)['exit_code']==want
        result['mutations']=check_mutations(elf,temp/'mutated.elf')
    out=ROOT/'docs/evidence/r177/physical-transfers.json'
    out.parent.mkdir(parents=True,exist_ok=True)
    out.write_text(json.dumps(result,sort_keys=True,indent=2)+'\n')
    print(json.dumps(result,sort_keys=True,indent=2))

if __name__=='__main__':
    run()
