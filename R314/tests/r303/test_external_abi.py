#!/usr/bin/env python3
"""Call actual Kru function bodies from C and back, through an alignment probe."""
import json
import os
from pathlib import Path
import random
import shutil
import struct
import sys
import tempfile
from test_calls import CLI, ROOT, Packet, module, run

TYPES = {1:'int32_t',2:'int64_t',3:'uint64_t',4:'uint32_t'}
REGS = ['rdi','rsi','rdx','rcx','r8','r9']
SAVED = ['rbx','rbp','r12','r13','r14','r15']
MASK = (1<<64)-1

def checked(args, **kwargs):
    q=run(args,**kwargs)
    assert q.returncode==0,(args,q.returncode,q.stderr)
    return q.stdout

def probe_compiler(d):
    obj=d/'probe.o';exe=d/'probe'
    checked(['as','--64','--defsym','C303_TEST_FUNCTION_MAP=1','-I',ROOT,'-o',obj,ROOT/'compiler/machine/wide179.S'])
    checked(['ld','-s','-pie','--no-dynamic-linker','--build-id=none','-z','noexecstack','-o',exe,obj])
    return exe

def make_module(tags, tail):
    main=Packet();main.emit(6,main.const(0))
    caller,callee=Packet(),Packet()
    for t in tags:
        caller.var(t);callee.var(t)
    result=caller.var(3)
    caller.emit(5,result,2,0,len(tags))
    if not tail:
        caller.emit(2,result,result,caller.const(97,3))
        for i,t in enumerate(tags):
            if t==3:caller.emit(2,result,result,i)
    caller.emit(6,result)
    callee.emit(6,callee.const(0,3))
    return module([(main,0,1),(caller,len(tags),3),(callee,len(tags),3)])

def host_assembly(binary, offsets, tags):
    first,caller,foreign=[row[0] for row in offsets]
    lines=['.intel_syntax noprefix','.text',f'.incbin "{binary}", {first}, {caller-first}',
           '.globl kru_function','kru_function:',f'.incbin "{binary}", {caller}, {foreign-caller}',
           'jmp check_alignment','check_alignment:','mov rax,rsp','and eax,15','cmp eax,8',
           'jne abi_corrupt','jmp foreign_c','.globl guarded_call','guarded_call:']
    lines += ['push '+r for r in SAVED]
    lines += ['mov r11,rsp']
    nstack=max(0,len(tags)-6)
    pad=(nstack%2==0)
    if pad:lines+=['sub rsp,8']
    for i in reversed(range(6,len(tags))):
        lines+= [f'mov rax,[r11+{56+(i-6)*8}]']
        if tags[i] in (1,4):
            lines+=['mov r10,0xa55a5aa500000000','or rax,r10']
        lines+=['push rax']
    for i,t in enumerate(tags[:6]):
        if t in (1,4):
            lines+=['mov rax,0xa55a5aa500000000','or '+REGS[i]+',rax']
    for i,r in enumerate(SAVED):
        lines+=[f'mov {r},{0x13570100+i}']
    lines+=['call kru_function']
    for i,r in enumerate(SAVED):
        lines += [f'cmp {r},{0x13570100+i}','jne abi_corrupt']
    lines += [f'add rsp,{(nstack+pad)*8}']+['pop '+r for r in reversed(SAVED)]
    lines += ['ret','abi_corrupt:','ud2','.section .note.GNU-stack,"",@progbits']
    return '\n'.join(lines)+'\n'

def host_c(tags,tail):
    args=', '.join(f'{TYPES[t]} x{i}' for i,t in enumerate(tags)) or 'void'
    lines=['#include <stdint.h>','#include <stdio.h>',f'extern uint64_t guarded_call({args});',
           f'uint64_t foreign_c({args}) {{',' uint64_t h = UINT64_C(0x97abc01212345678);']
    for i in range(len(tags)):
        lines += [f' h = (h ^ (uint64_t)x{i}) * UINT64_C(0x100000001b3);']
    lines += [' __asm__ volatile("xor %%r8d,%%r8d; xor %%r9d,%%r9d; xor %%r10d,%%r10d" ::: "r8","r9","r10","cc");',' return h;','}','int main(void) {',' uint64_t h;']
    expected=bytearray()
    rng=random.Random(303+len(tags))
    for it in range(6):
        h=0x97abc01212345678;xs=[];across=0
        for t in tags:
            bits=32 if t in (1,4) else 64
            v=([0,(1<<bits)-1,1<<(bits-1)][it] if it<3 else rng.getrandbits(bits))
            xs.append(f'({TYPES[t]})UINT64_C(0x{v:x})')
            if t in (1,2) and v>=(1<<(bits-1)):
                v-=1<<bits
            if t==3:across+=v
            h=((h^v)*0x100000001b3)&MASK
        lines += [f' h = guarded_call({", ".join(xs)});',' if (fwrite(&h,8,1,stdout)!=1) return 2;']
        expected.extend(struct.pack('<Q',(h+(0 if tail else 97+across))&MASK))
    return '\n'.join(lines+[' return 0;','}']),bytes(expected)

def main(d):
    extra=os.environ.get('KRU_BENCH_CLANG_LD')
    if extra:
        os.environ['LD_LIBRARY_PATH']=extra+(':'+os.environ['LD_LIBRARY_PATH'] if os.environ.get('LD_LIBRARY_PATH') else '')
    probe=probe_compiler(d)
    compilers=[os.environ.get('KRU_BENCH_GCC','gcc'),os.environ.get('KRU_BENCH_CLANG','clang')]
    results={'distinct_module_profiles':0,'production_image_matches':0,'foreign_roundtrips':0,
             'tail_jumps':0,'ordinary_calls':0,'external_compilers':[]}
    for cc in compilers:
        results['external_compilers'].append(checked([cc,'--version']).decode().splitlines()[0])
    for n in (0,1,5,6,7,8,9,15,16):
        tags=[(1,3,4,2)[i%4] for i in range(n)]
        for tail in (False,True):
            raw=d/'in.ir';raw.write_bytes(make_module(tags,tail))
            for stack in (False,True):
                flags=['--stack-only'] if stack else []
                candidate=d/'mapped.elf';production=d/'production.elf'
                candidate.unlink(missing_ok=True);production.unlink(missing_ok=True)
                mapping=checked([probe,raw,candidate,'--cfg-native',*flags])
                checked([CLI,'cfg-native',raw,production,*flags])
                image=candidate.read_bytes()
                assert image==production.read_bytes()
                offsets=list(struct.iter_unpack('<II',mapping))
                assert len(offsets)==3 and all(o+s==(offsets[i+1][0] if i+1<3 else len(image)) for i,(o,s) in enumerate(offsets))
                results['production_image_matches']+=1
                lo,length=offsets[1];target=offsets[2][0];part=d/'caller.bin';part.write_bytes(image[lo:lo+length])
                asm=checked(['objdump','-D','-b','binary','-m','i386:x86-64','--adjust-vma='+str(lo),part]).decode()
                kind='jmp' if tail else 'call'
                assert any(line.split()[-2:]==[kind,'0x'+format(target,'x')] for line in asm.splitlines()),asm
                results['tail_jumps' if kind=='jmp' else 'ordinary_calls']+=1
                (d/'callee.S').write_text(host_assembly(production,offsets,tags))
                c,want=host_c(tags,tail);(d/'caller.c').write_text(c)
                for cc in compilers:
                    exe=d/'host'
                    checked([cc,'-O2',d/'caller.c',d/'callee.S','-o',exe])
                    out=checked([exe])
                    assert out==want,(cc,n,tail,stack,out.hex(),want.hex())
                    results['foreign_roundtrips']+=len(want)//8
                results['distinct_module_profiles']+=1
    return results

if __name__=='__main__':
    work=Path(tempfile.mkdtemp(prefix='kru303-abi-'))
    try:result=main(work)
    except BaseException:
        print('Retained ABI evidence in',work,file=sys.stderr);raise
    else:
        shutil.rmtree(work)
        print(json.dumps(result,indent=2))
