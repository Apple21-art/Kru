"""Development loader: execute generated native Kru through its pair-register ABI."""
from pathlib import Path
import ctypes as C, mmap, struct, subprocess, tempfile
ROOT=Path(__file__).resolve().parents[2]
U=C.c_uint64
PAIR_OPS={'new','from_real','neg','conj','add','sub','scale','mul','div','square','reciprocal','nan'}
SCALAR_OPS={'norm','abs','abs2','is_zero','is_finite'}
def bits(x): return struct.unpack('<Q',struct.pack('<d',x))[0]
def value(x): return struct.unpack('<d',struct.pack('<Q',x))[0]
class NativeComplex:
    def __init__(self,op,root=ROOT,pair_scalar=False):
        self.op=op;self.temp=tempfile.TemporaryDirectory(prefix='kru-cx164-')
        d=Path(self.temp.name);src=d/'test.kru';out=d/'test.elf'
        if op in {'new','from_real'}: call=f'm::{op}('+('ar,ai' if op=='new' else 'ar')+')'
        elif op=='nan':call='m::nan()'
        elif op=='unit':call='m::unit(ar,cast<i64>(br)-1074i64)'
        elif op=='scale':call='m::scale(a,br)'
        elif op in {'add','sub','mul','div'}:call=f'm::{op}(a,b)'
        else:call=f'm::{op}(a)'
        self.pair=op in PAIR_OPS or pair_scalar
        if pair_scalar and op not in PAIR_OPS:call=f'm::new({call},0u64)'
        result='Complex164' if self.pair else 'u64'
        use='let z:=bridge(0u64,0u64,0u64,0u64); ret z . re+1u64' if self.pair else 'ret bridge(0u64,0u64,0u64,0u64)+1u64'
        src.write_text(f'''use std::math::cx164 as m;
fn bridge(ar:u64,ai:u64,br:u64,bi:u64)->{result} {{
 let a:=Complex164{{re:ar,im:ai}}
 let b:=Complex164{{re:br,im:bi}}
 ret {call}
}}
pub fn main()->u64 {{ {use} }}
''')
        p=subprocess.run([root/'kru','fast-build',src,out],capture_output=True,timeout=30)
        if p.returncode:raise AssertionError((op,'compile',p.returncode,p.stderr.decode(),src.read_text()))
        blob=out.read_bytes();main=0x209+struct.unpack_from('<i',blob,0x205)[0]
        targets=[]
        for at in range(main,min(main+160,len(blob)-5)):
            if blob[at]!=0xe8:continue
            target=at+5+struct.unpack_from('<i',blob,at+1)[0]
            if 0<=target<len(blob) and blob[target:target+4]==b'\x55\x48\x89\xe5':targets.append(target)
        assert len(targets)==1,(op,targets)
        self.mem=mmap.mmap(-1,len(blob),prot=mmap.PROT_READ|mmap.PROT_WRITE|mmap.PROT_EXEC)
        self.mem.write(blob);base=C.addressof(C.c_char.from_buffer(self.mem));self.address=base+targets[0]
        # Literal source pairs produce no constructor calls; the first call in
        # bridge is the requested module kernel. Timings call that entry itself.
        kernels=[]
        for at in range(targets[0],min(targets[0]+320,len(blob)-5)):
            if blob[at]!=0xe8:continue
            target=at+5+struct.unpack_from('<i',blob,at+1)[0]
            if 0<=target<len(blob) and blob[target:target+4]==b'\x55\x48\x89\xe5':kernels.append(target)
        # The compiler can inline trivial constructors; their bridge is then
        # already the kernel. Nontrivial benchmark kernels keep a direct call.
        self.kernel_address=base+kernels[0] if kernels else self.address
        subprocess.run(['cc','-shared','-fPIC','-o',d/'abi.so',ROOT/'tests/r164/complex_abi.S'],check=True,capture_output=True)
        self.lib=C.CDLL(str(d/'abi.so'));self.call=self.lib.complex164_call
        self.call.argtypes=[C.c_void_p,C.POINTER(U),C.POINTER(U)];self.call.restype=None
        self.bench=self.lib.complex164_bench
        self.bench.argtypes=[C.c_void_p,C.POINTER(U),U,C.POINTER(U)];self.bench.restype=U
    def raw(self,ar,ai=0,br=0,bi=0):
        a=(U*4)(ar,ai,br,bi);o=(U*2)()
        self.call(self.address,a,o)
        return tuple(o) if self.pair else o[0]
    def __call__(self,a=0j,b=0j):
        return self.raw(bits(a.real),bits(a.imag),bits(b.real),bits(b.imag))
    def close(self):self.mem.close();self.temp.cleanup()
    def __enter__(self):return self
    def __exit__(self,*args):self.close()
