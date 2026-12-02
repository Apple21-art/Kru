#!/usr/bin/env python3
"""R262: imported IR32 must not overrun the output arena before validation.

Tests actual freestanding assembly; Python constructs input and checks behavior.
The compatibility adapter is a separate path from strict `ssa-wide-native`.
"""
from pathlib import Path
import hashlib, random, struct, subprocess, tempfile

ROOT = Path(__file__).resolve().parents[2]
ASSERTIONS = 0
MAX_OUT = 8 * 1048576

def chk(cond, context):
    global ASSERTIONS
    if not cond:
        raise AssertionError(context)
    ASSERTIONS += 1

def run(args, *, input=None, timeout=35):
    return subprocess.run([str(a) for a in args], cwd=ROOT, input=input,
                          capture_output=True, timeout=timeout)

def build(d, name, *, in_mib=16, out_mib=8):
    obj = d / (name+'.o'); elf = d / name
    r=run(['as','--64','-I',ROOT,
        '--defsym',f'KRU_MAX_INPUT_MIB={in_mib}',
        '--defsym',f'KRU_MAX_OUTPUT_MIB={out_mib}',
        '-o',obj,ROOT/'compiler/machine/wide179.S'])
    chk(r.returncode==0,('assemble',r.stderr[-500:]))
    r=run(['ld','-s','-pie','--no-dynamic-linker','--build-id=none','-z','noexecstack','-o',elf,obj])
    chk(r.returncode==0,('link',r.stderr[-500:]))
    return elf

def packet(functions, register_count, *, trailer=b'', truncated=0):
    # Each function returns the integer 0 using a CONST and RET record.
    out=bytearray(b'KRMIR242'+struct.pack('<II',functions,2*functions))
    for f in range(functions):
        out.extend(struct.pack('<IIII',f*2,2,0,0))
    definition = struct.pack('<BBHIIII',1,0,0,0,0,0,0)
    return_op = struct.pack('<BBHIIII',6,0,0,0,0,0,0)
    out.extend((definition+return_op)*functions)
    out.extend(b'KRMTYP42'+struct.pack('<II',functions,2*functions))
    type_entry = (b'\x01'+bytes(16)+struct.pack('<I',register_count)
                  +b'\x01'*register_count+b'\x00')
    out.extend(type_entry*functions)
    if trailer:
        out.extend(b'KRMSTR87'+struct.pack('<I',len(trailer))+trailer)
    if truncated: out=out[:-truncated]
    return bytes(out)

def old_size(f, n, reg, trailer=0):
    return 32 + 8*f + 12*n + f*(20+reg) + (12+trailer if trailer else 0)

def compile_packet(d, compiler, name, payload, should_pass, error=None):
    inp=d/(name+'.krir32'); exe=d/(name+'.elf')
    inp.write_bytes(payload)
    exe.unlink(missing_ok=True)
    result=run([compiler,inp,exe])
    if should_pass:
        chk(result.returncode==0 and exe.is_file(),
            ('valid compat import',name,result.returncode,result.stderr[-400:]))
        ret=run([exe])
        chk(ret.returncode==0,('exe return',name,ret.returncode,ret.stderr[-300:]))
        return hashlib.sha256(exe.read_bytes()).digest()
    chk(result.returncode!=0 and not exe.exists(),
        ('invalid input published ELF',name,result.returncode,result.stderr[-300:]))
    if error:
        chk(error in result.stderr,('wrong error',name,result.stderr[-300:]))
    return None

def main():
    with tempfile.TemporaryDirectory(prefix='kru-r262-preflight-') as temp:
        d=Path(temp)
        asym=build(d,'asym-16in-8out')
        normal=build(d,'normal-4in-8out',in_mib=4)
        roomy=build(d,'roomy-16in-16out',out_mib=16)
        base=packet(1,1)
        small=compile_packet(d,normal,'small-standard',base,True)
        chk(small==compile_packet(d,asym,'small-asym',base,True), 'input budget changed output ELF')
        chk(small==compile_packet(d,roomy,'small-roomy',base,True), 'output budget changed output ELF')
        # A large but valid conversion immediately below the 8 MiB arena.
        valid=packet(127,65535)
        chk(old_size(127,254,65535)<MAX_OUT,'underflow oracle')
        under=compile_packet(d,asym,'under-limit',valid,True)
        chk(under==compile_packet(d,roomy,'under-roomy',valid,True),'under-limit output changed')
        # Exact boundary: F=128, nregs=65483, 84 bytes of string data.
        exact=packet(128,65483,trailer=b'A'*84)
        chk(old_size(128,256,65483,84)==MAX_OUT,'exact converted size calculation')
        exacthash=compile_packet(d,asym,'exact-capacity',exact,True)
        chk(exacthash==compile_packet(d,roomy,'exact-roomy',exact,True),'exact-limit ELF changed')
        # A single byte over the arena boundary MUST be rejected before copy.
        oneover=packet(128,65483,trailer=b'A'*85)
        chk(old_size(128,256,65483,85)==MAX_OUT+1,'one-byte overflow oracle')
        compile_packet(d,asym,'one-byte-over',oneover,False,b'output budget exhausted')
        compile_packet(d,roomy,'one-byte-roomy',oneover,True)
        large=packet(145,65535)
        chk(old_size(145,290,65535)>MAX_OUT,'large overflow oracle')
        compile_packet(d,asym,'large-overflow',large,False,b'output budget exhausted')
        compile_packet(d,normal,'input-budget',large,False,b'input budget exhausted')
        # Verify malformed types and truncated trailers fail without a file.
        for name,payload in [
            ('bad-header',exact.replace(b'KRMTYP42',b'BADTYP42',1)),
            ('short-regs',packet(128,65483,truncated=1)),
            ('bad-trailer-length',exact[:-1]),
            ('bad-trailer-magic',exact.replace(b'KRMSTR87',b'FAILTR87')),
            ('zero-register-count',packet(1,0)),
            ('bad-count',bytes(base[:8]+b'\x00'*4+base[12:])),
        ]:
            compile_packet(d,asym,name,payload,False)
        # Mutated transport packets: no compiler crashes, no executable on
        # rejection, and every accepted packet at least produces a file.
        rng=random.Random(0x262)
        sample=packet(3,8,trailer=b'hello')
        for i in range(320):
            data=bytearray(sample)
            for _ in range(rng.randint(1,4)):
                pos=rng.randrange(len(data))
                data[pos]^=rng.randrange(1,256)
            if i%11==0: data=data[:rng.randrange(len(data))]
            if i%23==0: data.extend(rng.randbytes(rng.randrange(1,16)))
            inp=d/'mutated.krir32'; out=d/'mutated.elf'
            inp.write_bytes(data);out.unlink(missing_ok=True)
            res=run([asym,inp,out],timeout=10)
            chk(res.returncode>=0,('compiler crashed on mutated IR32',i,res.returncode))
            chk((res.returncode==0)==out.exists(),
                ('partial output or missing successful output',i,res.returncode))
        # IR32 strict wide path must continue to work (no legacy importer).
        original=d/'source.kru'; original.write_text('fn main()->i32 {ret 73;}\n')
        for flag in ('--wide-native','--emit-ir32'):
            out=d/('strict.elf' if flag=='--wide-native' else 'strict.ir32')
            p=run([asym,original,out,flag])
            chk(p.returncode==0 and out.exists(),('native source path',flag,p.stderr[-300:]))
            if flag=='--wide-native':
                result=run([out]);chk(result.returncode==73,'strict executable result')
    print(f'R262 IMPORT PREFLIGHT PASS: {ASSERTIONS} assertions; exact 8 MiB boundary, '+
          '1-byte-over fail-closed, 9.5 MiB oversized packet, malformed IR, '
          'asymmetric profiles, direct wide compilation')

if __name__ == '__main__': main()
