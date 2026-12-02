#!/usr/bin/env python3
"""R257 real-native CPU-probe logic tests and checked byte-helper parity.

The mocked CPUID/OS-state runs substitute *only test harness* assembler calls;
production compiler/ELFs remain entirely native GNU assembly.  Binary/source
and malformed-IR checks exercise the actual strict native backend.
"""
from pathlib import Path
from collections import Counter
import subprocess, tempfile, struct, random

ROOT = Path(__file__).resolve().parents[2]
KRU = ROOT/'kru'
SNIPPETS = ROOT/'compiler/machine/wide251_buffer_snippets.S'
COUNTS = Counter()


def cmd(*args, input=b'', timeout=10):
    return subprocess.run([str(a) for a in args], input=input, capture_output=True,
                          cwd=ROOT, timeout=timeout)


def test_cpuid_profiles(dir):
    source = SNIPPETS.read_text()
    frag = source[source.index('r256_cpuid_avx_probe:\n'):
                  source.index('r256_cpuid_avx_probe_end:\n')+len('r256_cpuid_avx_probe_end:\n')]
    assert frag.count('    xgetbv ') == 1 and frag.count('    cpuid\n') == 3
    frag=frag.replace('    cpuid\n','    call mock_cpuid\n').replace('    xgetbv ', '    call mock_xgetbv ')
    assert '    cpuid\n' not in frag and '    xgetbv ' not in frag
    xsavemask=0x1c000000
    # Name, maximum leaf, CPUID7:EBX, CPUID1:ECX, XCR0, expected features, whether XGETBV is permitted.
    profiles=[
        ('no-leaf7',6,0x10220,xsavemask,0xe6,0,False),
        ('erms-alone',7,0x200,0,0xe6,32,False),
        ('no-avx-hardware',7,0x10220,0,0xe6,32,False),
        ('no-osxsave',7,0x10220,0x14000000,0xe6,32,False),
        ('no-xsave',7,0x10220,0x18000000,0xe6,32,False),
        ('os-no-ymm',7,0x10220,xsavemask,0,32,True),
        ('os-ymm-only',7,0x10220,xsavemask,6,40,True),
        ('os-full',7,0x10220,xsavemask,0xe6,56,True),
        ('avx2-only',7,0x20,xsavemask,6,8,True),
        ('avx512-only',7,0x10000,xsavemask,0xe6,16,True),
        ('no-erms-vector',7,0x10020,xsavemask,0xe6,24,True),
        ('erms-no-vector',7,0x200,xsavemask,6,32,False),
        ('partial-zmm-state',7,0x10220,xsavemask,0xa6,40,True),
    ]
    for name,maxleaf,features,leaf1,xcr0,expected,called in profiles:
        # XGETBV raises bit 6 in r8 if invoked, so we test that unsafe paths
        # never execute it at all, not merely that AVX feature flags clear.
        asm=f'''.intel_syntax noprefix
.section .text
.global _start
_start:
    xor r8d,r8d
    jmp r256_cpuid_avx_probe
{frag}
    mov edi,r8d
    mov eax,60
    syscall
mock_cpuid:
    cmp eax,0
    je .Lmock_zero
    cmp eax,1
    je .Lmock_one
    cmp eax,7
    je .Lmock_seven
    mov eax,0
    xor ebx,ebx
    xor ecx,ecx
    xor edx,edx
    ret
.Lmock_zero:
    mov eax,{maxleaf}
    xor ebx,ebx
    xor ecx,ecx
    xor edx,edx
    ret
.Lmock_one:
    mov ecx,{leaf1}
    xor ebx,ebx
    xor edx,edx
    ret
.Lmock_seven:
    mov ebx,{features}
    xor eax,eax
    xor ecx,ecx
    xor edx,edx
    ret
mock_xgetbv:
    or r8d,64
    mov eax,{xcr0}
    xor edx,edx
    ret
'''
        path=dir/(name+'.S');path.write_text(asm)
        obj=dir/(name+'.o');exe=dir/(name+'.elf')
        a=cmd('as','--64', '-o',obj,path)
        assert a.returncode==0,(name,'as',a.stderr.decode())
        l=cmd('ld','-z','noexecstack','-o',exe,obj)
        assert l.returncode==0,(name,'ld',l.stderr.decode())
        x=cmd(exe)
        assert x.returncode==(expected | (64 if called else 0)),(name,x.returncode,expected,called)
        COUNTS['mocked CPUID/OS profiles']+=1


def test_byte_operations(dir):
    rng=random.Random(0x257a)
    for nops in (1,2,3,7,19,31):
        n=64
        values=[rng.randrange(256) for _ in range(nops)]
        # No 'set' expression assignments: syntax uses statement-only set.
        source=f'fn main()->i32 {{own b:buffer=buf({n});'
        for i,value in enumerate(values):
            source+=f'set(b,{i},{value});'
        for i in range(nops):
            source+=f'let v{i}:i32=get(b,{i});putc(v{i});'
        source+=f'ret {nops};}}\n'
        src=dir/(str(nops)+'.kru');src.write_text(source)
        binaries=[]
        for mode,flag in [('adaptive',False),('baseline',True),('mature',None)]:
            out=dir/(f'{nops}.{mode}.elf')
            args=[KRU, 'build' if flag is None else 'ssa-wide-native',src,out]
            if flag is True:args+=['--baseline']
            p=cmd(*args)
            assert p.returncode==0,(mode,nops,p.stderr.decode()[-500:])
            x=cmd(out)
            assert (x.returncode,x.stdout,x.stderr)==(nops,bytes(values),b''),(mode,nops,x)
            binaries.append(out)
        # Recompile a validated staged IR32 packet, to verify both entry paths.
        pkt=dir/f'{nops}.ir32'
        p=cmd(KRU,'emit-ir32',src,pkt);assert p.returncode==0,(nops,p.stderr)
        replay=dir/f'{nops}.replay.elf'
        assert cmd(KRU,'wide-native',pkt,replay).returncode==0
        assert cmd(replay).stdout==bytes(values)
        # --baseline and adaptive must match when no optional ISA is used.
        assert binaries[0].read_bytes()==binaries[1].read_bytes(),nops
        COUNTS['source/IR32 and 3-way execution']+=1
    # Traps with repeated checks and a view rooted in a released owner.
    traps=[
        'own b:buffer=buf(1);set(b,0,4);set(b,1,5);ret 0;',
        'own b:buffer=buf(1);set(b,0,4);let x:i32=get(b,0);let y:i32=get(b,1);ret x+y;',
        'own b:buffer=buf(3);let v:buffer=subbuf(b,1,1);set(v,0,7);set(v,1,3);ret 0;',
        'own b:buffer=buf(3);let v:buffer=subbuf(b,1,1);let k:i32=releasebuf(b);let x:i32=get(v,0);let y:i32=get(v,0);ret x+y;',
    ]
    for i,body in enumerate(traps):
        src=dir/(f'trap{i}.kru');src.write_text('fn main()->i32 {'+body+'}\n')
        for policy in ([],['--baseline']):
            dst=dir/(f'trap{i}.{len(policy)}.elf')
            p=cmd(KRU,'ssa-wide-native',src,dst,*policy)
            assert p.returncode==0,(i,p.stderr)
            x=cmd(dst)
            assert (x.returncode,x.stdout)==(101,b''),(i,policy,x)
            COUNTS['repeated access traps']+=1
    # Hot loop and called-function cases must retain the inline, low-overhead
    # checked paths, instead of paying CALL/RET on every iteration.
    repeated=[
        ("loop", "fn main()->i32 {own b:buffer=buf(2);var i:i32=0;var s:i32=0;while i<500000 {set(b,0,7);set(b,1,9);let a:i32=get(b,0);let c:i32=get(b,1);s=s+a+c;i=i+1;}ret s&255;}\n", 0),
        ("call", "fn inner()->i32 {own b:buffer=buf(2);set(b,0,42);set(b,1,15);let a:i32=get(b,0);let c:i32=get(b,1);ret a+c;} fn main()->i32 {ret inner();}\n", 57),
    ]
    for name,source,expected in repeated:
        f=dir/(name+'.kru');f.write_text(source)
        for mode,extra in [('adaptive',[]),('baseline',['--baseline']),('mature',[])]:
            out=dir/(name+'.'+mode+'.elf')
            args=[KRU,'build' if mode=='mature' else 'ssa-wide-native',f,out,*extra]
            comp=cmd(*args)
            assert comp.returncode==0,(name,mode,comp.stderr)
            x=cmd(out,timeout=6)
            assert (x.returncode,x.stdout,x.stderr)==(expected,b'',b''),(name,mode,x)
            COUNTS['repeated hot/call source parity']+=1
    # Mutate a correctly typed IR32 packet to refer to non-existent registers.
    pkt=dir/'19.ir32';raw=pkt.read_bytes()
    nf,nr=struct.unpack_from('<II',raw,8)
    start=16+nf*16
    ops=[(j,raw[start+j*20]) for j in range(nr)]
    for typ in (53,54):
        idx=next(j for j,op in ops if op==typ)
        for off in (4,8,12):
            broken=bytearray(raw)
            struct.pack_into('<I',broken,start+idx*20+off,0xffffffff)
            f=dir/(f'bad{typ}-{off}.ir32');out=f.with_suffix('.elf');f.write_bytes(broken)
            p=cmd(KRU,'wide-native',f,out)
            assert p.returncode!=0 and not out.exists(),(typ,off,p.returncode)
            COUNTS['malformed get/set IR rejection']+=1


def main():
    with tempfile.TemporaryDirectory(prefix='kru-r257-') as td:
        d=Path(td)
        test_cpuid_profiles(d)
        test_byte_operations(d)
    print('R257 CPU PROBE/OUTLINING PASS',dict(COUNTS),'total',sum(COUNTS.values()))

if __name__=='__main__':main()
