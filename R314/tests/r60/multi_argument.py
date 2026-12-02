#!/usr/bin/env python3
"""Independent multi-argument SysV and callee-saved-register preservation tests."""
from pathlib import Path
import tempfile, subprocess, struct, mmap, ctypes, random, sys
root=Path(__file__).resolve().parents[2]
rng=random.Random(8060)
mask=(1<<64)-1
executions=0

def preservation_wrapper(count):
    # A developer-only native SysV harness enters the generated code with
    # sentinel values in every callee-saved GPR. It preserves its own caller.
    code=bytearray.fromhex('55 53 41 54 41 55 41 56 41 57 48 89 f8 49 89 f3')
    sentinel=0x123456789abcdef0
    for op in ['48 bd','48 bb','49 bc','49 bd','49 be','49 bf']:
        code.extend(bytes.fromhex(op));code.extend(struct.pack('<Q',sentinel))
    stacked=max(0,count-6)
    padding=8 if stacked%2==0 else 0
    if padding:code.extend(bytes.fromhex('48 83 ec 08'))
    for index in reversed(range(6,count)):
        code.extend(bytes.fromhex('41 ff 73'));code.append(index*8)
    for index,op in enumerate(['49 8b 7b','49 8b 73','49 8b 53','49 8b 4b','4d 8b 43','4d 8b 4b'][:count]):
        code.extend(bytes.fromhex(op));code.append(index*8)
    code.extend(bytes.fromhex('ff d0'))
    cleanup=padding+8*stacked
    if cleanup:code.extend(bytes.fromhex('48 83 c4'));code.append(cleanup)
    code.extend(bytes.fromhex('31 c0 48 b9'));code.extend(struct.pack('<Q',sentinel))
    for index,compare in enumerate(['48 39 cd','48 39 cb','49 39 cc','49 39 cd','49 39 ce','49 39 cf']):
        code.extend(bytes.fromhex(compare+' 0f 95 c2 0f b6 d2 c1 e2'));code.append(index)
        code.extend(bytes.fromhex('09 d0'))
    code.extend(bytes.fromhex('41 5f 41 5e 41 5d 41 5c 5b 5d c3'))
    return code

with tempfile.TemporaryDirectory(prefix="r60-review-") as t:
    p=Path(t)
    for n in (2,4,6,7,8,12):
        params=",".join(f"a{i}:u64" for i in range(n))
        expr="+".join(f"a{i}*{[3,5,9,11][i%4]}u64" for i in range(n))
        source=f"fn leaf({params})->u64 {{var z:={expr};var i:=0;while i<3{{z=(z^(z>>7u64))*5u64+17u64;i+=1}}ret z}}\npub fn main()->i32 {{ret 0}}"
        (p/"case.kru").write_text(source)
        proc=subprocess.run([str(root/"kru"),"typed-machine",str(p/"case.kru"),str(p/"case.kmach")],capture_output=True,timeout=20)
        assert proc.returncode==0,(source,proc.stderr)
        proc=subprocess.run([str(root/"build/bootstrap/kru-machine37.elf")],input=(p/"case.kmach").read_bytes(),capture_output=True,timeout=10)
        assert proc.returncode==0,proc.stderr
        img=proc.stdout
        mainentry=0x209+struct.unpack_from("<i",img,0x205)[0]
        # Known constant-zero main has no immediates containing RET bytes.
        # It may have a frame or use the newer spill-free leaf path.
        entry=img.index(bytes.fromhex("c3"),mainentry)+1
        buf=mmap.mmap(-1,len(img),prot=7)
        buf.write(img)
        addr=ctypes.addressof(ctypes.c_char.from_buffer(buf))+entry
        f=ctypes.CFUNCTYPE(ctypes.c_uint64,*([ctypes.c_uint64]*n))(addr)
        for _ in range(100):
            args=[rng.getrandbits(64) for _ in range(n)]
            want=sum(a*[3,5,9,11][i%4] for i,a in enumerate(args))&mask
            for _ in range(3):want=((want^(want>>7))*5+17)&mask
            got=f(*args)
            assert got==want,(n,args,got,want)
            executions+=1
        wrapper_bytes=preservation_wrapper(n)
        wrapper_map=mmap.mmap(-1,len(wrapper_bytes),prot=7)
        wrapper_map.write(wrapper_bytes)
        checker=ctypes.CFUNCTYPE(ctypes.c_uint64,ctypes.c_void_p,ctypes.POINTER(ctypes.c_uint64))(
            ctypes.addressof(ctypes.c_char.from_buffer(wrapper_map)))
        values=(ctypes.c_uint64*n)(*[rng.getrandbits(64) for _ in range(n)])
        assert checker(addr,values)==0, f'{n} arguments corrupted a callee-saved register'
        del checker
        wrapper_map.close()
        del f
        buf.close()
        print(f"{n} arguments: 100 full-width independent entries PASS")
    # Every live/dead subset proves direct transfer does not clobber an
    # unread incoming RDI when some lower-numbered parameters are unused.
    for live in range(16):
        terms=[f'a{i}*{2*i+1}u64' for i in range(4) if live & (1<<i)]
        expression='+'.join(terms) if terms else '17u64'
        source='fn leaf(a0:u64,a1:u64,a2:u64,a3:u64)->u64{ret '+expression+'} pub fn main()->i32{ret 0}'
        (p/'case.kru').write_text(source)
        subprocess.run([str(root/'kru'),'typed-machine',str(p/'case.kru'),str(p/'case.kmach')],capture_output=True,check=True)
        proc=subprocess.run([str(root/'build/bootstrap/kru-machine37.elf')],input=(p/'case.kmach').read_bytes(),capture_output=True,check=True)
        img=proc.stdout
        mainentry=0x209+struct.unpack_from('<i',img,0x205)[0]
        entry=img.index(b'\xc3',mainentry)+1
        assert img[entry]!=0x55, 'spill-free four-argument leaf unexpectedly retained RBP frame'
        buf=mmap.mmap(-1,len(img),prot=7);buf.write(img)
        addr=ctypes.addressof(ctypes.c_char.from_buffer(buf))+entry
        f=ctypes.CFUNCTYPE(ctypes.c_uint64,*([ctypes.c_uint64]*4))(addr)
        for _ in range(32):
            values=[rng.getrandbits(64) for _ in range(4)]
            want=sum(values[i]*(2*i+1) for i in range(4) if live & (1<<i)) if live else 17
            assert f(*values)==want&mask, (live,values)
            executions+=1
        del f;buf.close()
print(f'R60 multi-argument PASS: {executions} full-width entries, all sixteen four-argument live/dead subsets, six callee-saved sentinel checks')
