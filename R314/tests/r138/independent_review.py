#!/usr/bin/env python3
"""Independent R138 review probes, separate from the implementation suites."""
from pathlib import Path
import ctypes as C
import json, mmap, random, struct, subprocess, tempfile
from smoke import OPS, ROOT
from values import model
from negative import run, reject, SOURCE, SSA, MACHINE, locate

OUT = ROOT / 'evidence/r138'

def wire(op, alias=False, dead=False):
    tag = 4 - (op & 1)
    dst = 0 if alias else 1
    ret = 0 if dead else dst
    recs = struct.pack('<BBBBI', op, dst, 0, 0, 0) + struct.pack('<BBBBI', 6, ret, 0, 0, 0)
    tags = bytes([tag, tag]) + bytes(254)
    return (b'KRMACH62' + struct.pack('<IIHHI', 1, 2, 0, 2, 1) + recs
            + b'KRMTYP62' + struct.pack('<II', 1, 2) + bytes([tag, tag])
            + bytes(15) + tags + bytes(1))

def native(image, keep):
    mem = mmap.mmap(-1, len(image), prot=mmap.PROT_READ | mmap.PROT_WRITE | mmap.PROT_EXEC)
    mem.write(image)
    keep.append(mem)
    off = 0x209 + struct.unpack_from('<i', image, 0x205)[0]
    addr = C.addressof(C.c_char.from_buffer(mem)) + off
    return C.CFUNCTYPE(C.c_uint64, C.c_uint64)(addr), addr

def main():
    keep = []; rng = random.Random(13820261030)
    counts = dict(direct_machine_full_words=0, callee_saved_sentinel_checks=0,
                  additional_rejections=0, panic_executions=0, stack_argument_programs=0)
    with tempfile.TemporaryDirectory(prefix='kru-independent-r138-') as td:
        d = Path(td)
        # Explicitly check all six SysV callee-saved GPRs around generated code.
        asm = ['.intel_syntax noprefix', '.text', '.global checkabi', 'checkabi:',
               'push rbx', 'push rbp', 'push r12', 'push r13', 'push r14', 'push r15',
               'sub rsp,8', 'mov rax,rdi', 'mov rdi,rsi']
        regs = ['rbx', 'rbp', 'r12', 'r13', 'r14', 'r15']
        sentinels = [0x1122334455667788 + i * 0x0101010101010101 for i in range(6)]
        asm += [f'mov {r},{v}' for r, v in zip(regs, sentinels)]
        asm += ['call rax', 'xor eax,eax']
        for r, v in zip(regs, sentinels):
            asm += [f'mov rdx,{v}', f'cmp {r},rdx', 'setne cl', 'or al,cl']
        asm += ['add rsp,8'] + [f'pop {r}' for r in reversed(regs)] + ['ret', '.section .note.GNU-stack,"",@progbits']
        (d/'abi.S').write_text('\n'.join(asm)+'\n')
        subprocess.run(['gcc', '-shared', '-fPIC', d/'abi.S', '-o', d/'abi.so'], check=True)
        lib = C.CDLL(str(d/'abi.so')); abi = lib.checkabi
        abi.argtypes = [C.c_void_p, C.c_uint64]; abi.restype = C.c_uint64
        for name, op in OPS.items():
            w = int(name[-2:]); ty = f'u{w}'; mask = (1 << w)-1
            xs = [0, 1, mask, 1 << (w-1)] + [rng.getrandbits(64) for _ in range(128)]
            for alias, dead in [(False,False), (True,False), (False,True)]:
                compiled = run(MACHINE, wire(op, alias, dead))
                assert compiled.returncode == 0, (name, alias, dead, compiled.stderr)
                f, addr = native(compiled.stdout, keep)
                for x in xs:
                    # A direct wire's unchanged parameter preserves raw upper bits.
                    expected = x if dead else model(name, x)
                    assert f(x) == expected, (name, alias, dead, x, f(x), expected)
                    assert abi(addr, x) == 0, (name, 'callee-saved register')
                    counts['direct_machine_full_words'] += 1
                    counts['callee_saved_sentinel_checks'] += 6
            text = f'pub fn main(x:{ty})->{ty}{{ret {name}(x)}}'
            h = run(SOURCE, text.encode()); assert h.returncode == 0, h.stderr
            nf,n,base,j,loc,owner = locate(h.stdout,op)
            typeoff=h.stdout.index(b'KRHTYP59')+16+nf+owner*256
            for bad in (5, 127, 254, 255):
                for slot in (1,2):
                    b=bytearray(h.stdout);b[typeoff+b[loc+slot]]=bad
                    reject(SSA,b,('unknown HIR tag',name,slot,bad));counts['additional_rejections']+=1
                    b=bytearray(wire(op));b[56+17+b[24+slot]]=bad
                    reject(MACHINE,b,('unknown Machine tag',name,slot,bad));counts['additional_rejections']+=1
            for src in (f'pub fn main({name}:{ty})->i32{{ret 0}}',
                        f'pub fn main()->i32{{let x:={name}(1{ty},);ret 0}}'):
                reject(SOURCE,src.encode(),src);counts['additional_rejections']+=1
            # A conditional bypass of the only definition cannot feed RET.
            tag=4-(op&1)
            recs=(struct.pack('<BBBBI',8,0,0,0,2)
                  +struct.pack('<BBBBI',op,1,0,0,0)
                  +struct.pack('<BBBBI',6,1,0,0,0))
            b=(b'KRMACH62'+struct.pack('<IIHHI',1,3,0,3,1)+recs
               +b'KRMTYP62'+struct.pack('<II',1,3)+bytes([tag,tag])+bytes(15)
               +bytes([tag,tag])+bytes(254)+bytes(1))
            reject(MACHINE,b,('Machine non-dominating unary definition',name))
            counts['additional_rejections']+=1
            for expr in (f'1{ty} << {w}{ty}', f'cast<{ty}>(-1i64)'):
                src=d/'panic.kru';exe=d/'panic.elf'
                src.write_text(f'pub fn main()->i32{{let unused:={name}({expr});ret 0}}')
                for mode in ('fast-build','build'):
                    p=subprocess.run([ROOT/'kru',mode,src,exe],capture_output=True)
                    assert p.returncode==0,(src.read_text(),p.stderr)
                    p=subprocess.run([exe],capture_output=True)
                    assert p.returncode==101,(src.read_text(),p.returncode,p.stderr)
                    counts['panic_executions']+=1
            # Stack-passed arguments, cross-call live values, and a real recursive call.
            params=','.join(f'a{i}:{ty}' for i in range(12))
            total='^'.join(f'a{i}' for i in range(12))
            args=[rng.getrandbits(w) for _ in range(12)]
            x=0
            for a in args:x ^= a
            src=d/'stack.kru';exe=d/'stack.elf'
            src.write_text(f'fn delay(n:i32)->{ty}{{if n==0{{ret 7{ty}}}ret delay(n-1)+1{ty}}}'
                f'fn calc({params})->{ty}{{let x:={name}({total});let z:=delay(2);ret x^z^a11}}'
                'pub fn main()->i32{assert_equal(calc('+','.join(f'{a}{ty}' for a in args)+'),'
                f'{model(name,x)^9^args[-1]}{ty});ret 0}}')
            for mode in ('fast-build','build'):
                p=subprocess.run([ROOT/'kru',mode,src,exe],capture_output=True)
                assert p.returncode==0,(name,p.stderr)
                p=subprocess.run([exe],capture_output=True)
                assert p.returncode==0,(name,p.returncode,p.stderr)
                f,addr=native(exe.read_bytes(),keep)
                assert f(0)==0 and abi(addr,0)==0,(name,'cross-call ABI')
                counts['callee_saved_sentinel_checks']+=6
                counts['stack_argument_programs']+=1
    result = dict(counts, failures=[], seed=13820261030)
    OUT.mkdir(parents=True,exist_ok=True)
    (OUT/'review-focused.json').write_text(json.dumps(result,indent=2)+'\n')
    print(json.dumps(result))

if __name__=='__main__':main()
