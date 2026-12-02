"""Development-only loader for actual compiled Kru number-theory functions.

The controlled source main makes one call to the selected function; the call
target is invoked directly with ABI parameters. Its native code is copied into anonymous RW memory and sealed RX before the first call.
This is an oracle/benchmark fixture, not a production Kru loader claim.
"""
from pathlib import Path
import ctypes as C, importlib.util, mmap, os, re, struct, subprocess, tempfile
ROOT = Path(__file__).resolve().parents[2]
U = C.c_uint64

def function_offset(directory, flat, module, function, expected, private, root):
    # The optimizer can inline the observer's call. Use the same development
    # location ledger as the pack builder, with exact ELF identity first.
    spec = importlib.util.spec_from_file_location('pack_origination', ROOT/'tools/development/build_pack164.py')
    pack = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(pack)
    pack.instrument(directory)
    if private:
        stages=Path(os.environ.get('KRU_NUMBER164_STAGE_DIR', ROOT/'build/r164-wide'))
        wire=flat.read_bytes()
        for stage,args in [('source37', ['--typed']),('ssa37', []),('ssa37', [])]:
            wire=pack.run([stages/(stage+'.elf'),*args],wire).stdout
    else:
        path=directory/'observer.machine'
        pack.run([root/'kru','typed-machine',flat,path])
        wire=path.read_bytes()
    compiled=pack.run([directory/'emitter'],wire)
    assert compiled.stdout==expected, 'location ledger must match actual native bytes'
    meta=compiled.stderr
    assert meta[:8]==b'KRUPOS1\0'
    count,patches,_,size=struct.unpack_from('<4I',meta,8)
    assert len(meta)==24+4*count+9*patches and size==len(expected)
    names=re.findall(r'^\s*(?:pub\s+)?fn\s+([A-Za-z_][A-Za-z0-9_:]*)\s*\(',flat.read_text(),re.M)
    main=names.index('main')
    names[0],names[main]=names[main],names[0]
    assert len(names)==count
    index=names.index(module+'::'+function)
    return struct.unpack_from('<I',meta,24+4*index)[0]

class Native:
    def __init__(self, module, function, nargs, root=ROOT, private=True, body=None, replacements=()):
        self.temp = tempfile.TemporaryDirectory(prefix='kru-number164-')
        d = Path(self.temp.name); src = d/'test.kru'; flat = d/'flat.kru'; out = d/'test.elf'
        source = body or f'use std::{module} as m;\npub fn main()->u64 {{ ret m::{function}('+','.join('0u64' for _ in range(nargs))+') + 1u64 }\n'
        src.write_text(source)
        cmd = ['bash','-c','root=$1; source "$2"; kru_resolve_source "$3" "$4"','_',str(root),str(root/'tools/modules/resolve.sh'),str(src),str(flat)]
        p = subprocess.run(cmd,capture_output=True,timeout=30)
        if p.returncode: raise AssertionError(('resolve',p.returncode,p.stderr.decode(),source))
        resolved = flat.read_text()
        for before, after in replacements:
            assert resolved.count(before) == 1, ('mutation count', before, resolved.count(before))
            resolved = resolved.replace(before, after)
        flat.write_text(resolved)
        if private:
            compiler = Path(os.environ.get('KRU_NUMBER164_COMPILER', ROOT/'build/r164-wide/fused.elf'))
            p = subprocess.run([compiler],input=flat.read_bytes(),capture_output=True,timeout=30)
            if p.returncode: raise AssertionError(('compile',p.returncode,p.stderr.decode(),flat.read_text()))
            b = p.stdout
        else:
            compiler = root/'kru'
            p = subprocess.run([compiler,'fast-build',flat,out],capture_output=True,timeout=30)
            if p.returncode: raise AssertionError(('compile',p.returncode,p.stderr.decode(),source))
            b = out.read_bytes()
        self.flat = resolved; self.blob = b; self.compiler = compiler
        # Compiler ELF entry stub calls source main by rel32 at file 0x204.
        assert b[:4] == b'\x7fELF' and b[0x204] == 0xe8
        self.offset = 0x209 + struct.unpack_from('<i',b,0x205)[0]
        assert 0x200 <= self.offset < len(b)
        if body is None:
            # Decode the controlled main's single call. Leaf functions need
            # not have a frame-pointer prologue. objdump is a dev dependency.
            out.write_bytes(b)
            dis = subprocess.run(['objdump','-D','-b','binary','-m','i386:x86-64',
                                  f'--start-address={self.offset}',
                                  f'--stop-address={min(self.offset+256,len(b))}',str(out)],
                                 capture_output=True,check=True,timeout=10).stdout.decode()
            target = re.search(r'\bcall\s+0x([0-9a-f]+)',dis)
            self.offset = int(target.group(1),16) if target else function_offset(
                d,flat,module,function,b,private,root)
            assert 0x200 <= self.offset < len(b)
        self.mem = mmap.mmap(-1,len(b),prot=mmap.PROT_READ|mmap.PROT_WRITE)
        self.mem.write(b)
        self.address = C.addressof(C.c_char.from_buffer(self.mem))
        libc = C.CDLL(None,use_errno=True)
        libc.mprotect.argtypes = [C.c_void_p,C.c_size_t,C.c_int]
        libc.mprotect.restype = C.c_int
        if libc.mprotect(self.address,len(b),mmap.PROT_READ|mmap.PROT_EXEC):
            raise OSError(C.get_errno(), 'oracle fixture mprotect RX')
        self.fn = C.CFUNCTYPE(U,*([U]*nargs))(self.address+self.offset)
    def __call__(self,*args): return self.fn(*args)
    def close(self):
        self.fn = None
        self.mem.close(); self.temp.cleanup()
    def __enter__(self): return self
    def __exit__(self,*args): self.close()
