"""Check the native stack footprint, stack alignment and spilled binary64 operations."""
import argparse
from collections import Counter
import json
import operator
import os
from pathlib import Path
import random
import re
import shutil
import struct
import tempfile
from test_speed import CLI,MACHINE,abi_case,allocator,ok,pack


def footprint(w):
    result={}
    for name,live in [('last_only',[15]),('six_registers',range(6)),('all_arguments',range(16))]:
        result[name]={}
        for flag in ('--compact','--speed'):
            image=ok([MACHINE,flag],data=abi_case(16,live,705,False))
            out=w/'abi';out.write_bytes(image)
            main=185+struct.unpack_from('<i',image,181)[0]
            args=['objdump','-D','-b','binary','-m','i386:x86-64','-Mintel']
            main_asm=ok([*args,'--start-address='+str(main),out]).decode()
            target=int(re.search(r'\bcall\s+0x([a-f0-9]+)',main_asm)[1],16)
            assert image[target:target+4]==bytes.fromhex('554889e5')
            b=image[target+4:target+11]
            if b.startswith(bytes.fromhex('4881ec')):reserved=struct.unpack_from('<I',b,3)[0]
            elif b.startswith(bytes.fromhex('4883ec')):reserved=b[3]
            else:reserved=0
            result[name][flag]={'callee_local_frame_bytes':reserved,'elf_bytes':len(image)}
        assert result[name]['--compact']['callee_local_frame_bytes']>=128
        assert result[name]['--speed']['callee_local_frame_bytes']<128
    assert result['last_only']['--speed']['callee_local_frame_bytes']==0
    # A nested call observes stack alignment. Force saves of varying numbers
    # of live colors on both sides of the nested call. EAX contains RSP & 15.
    for n in range(17):
        entry=[(1,i,0,0,3) for i in range(n)]+[(5,90,1,0,n),(6,90,0,0,0)]
        inner=[(5,70,2,0,0)]
        for i in range(n):inner.append((2,70,70,i,0))
        packet=pack([(0,entry),(n,inner+[(6,70,0,0,0)]),(0,[(10,0,0,0,0),(6,0,0,0,0)])])
        out.write_bytes(ok([MACHINE,'--speed'],data=packet));out.chmod(0o755)
        ok([out],3*n)
    return result


def floating(w,guest):
    rng=random.Random(31364)
    def bits(v):return struct.unpack('<Q',struct.pack('<d',v))[0]
    def value(v):return struct.unpack('<d',struct.pack('<Q',v))[0]
    pairs=[(-0.,2.),(0.,-1.),(2**-1022,2.),(2**-1074,2.),(1.,3.),(-1.,3.),(float('inf'),-3.)]
    seen=set()
    count=Counter()
    for i in range(56):
        x,y=pairs[i%len(pairs)]
        name,op=list({'add':operator.add,'sub':operator.sub,'mul':operator.mul,'div':operator.truediv}.items())[i%4]
        pos=[(0,1),(5,6),(14,15),(15,0)][(i//4)%4]
        args=[rng.getrandbits(64) for _ in range(16)]
        args[pos[0]],args[pos[1]]=bits(x),bits(y)
        expected=bits(op(value(args[pos[0]]),value(args[pos[1]])))
        # Consume all arguments after the FP operation, keeping more values
        # live at entry than there are physical colors. main checks all bits.
        body=f'var v:=f64_{name}_bits(a{pos[0]},a{pos[1]});'
        for j,k in enumerate(args):
            if j not in pos:
                body+=f'v=v^a{j};'
                expected^=k
        params=','.join('a'+str(i)+':u64' for i in range(16))
        inputs=','.join(str(v)+'u64'+('^cast<u64>(n-1)' if j==0 else '') for j,v in enumerate(args))
        src=w/'fp.kru'
        src.write_text(f'fn f({params})->u64{{{body}ret v;}}\npub fn main(n:i32)->i32{{assert_equal(f({inputs}),{expected}u64);ret 19;}}\n')
        for flag in ('--compact','--speed'):
            out=w/'fp';ok([CLI,'build',flag,src,out]);ok([out],19)
            if flag=='--speed':
                dis=ok(['objdump','-D','-b','binary','-m','i386:x86-64','-Mintel','--start-address=261',out]).decode()
                for line in dis.splitlines():
                    if name+'sd' in line and '[rbp' in line:seen.add(name)
                if guest and i in (0,13,26,39):
                    for cpu in allocator.MODELS:
                        ok([guest,'-cpu',cpu,out],19)
                        count['guest_fp_checks']+=1
            out.unlink()
        count['full_width_pairs_checked']+=1
    assert seen=={'add','sub','mul','div'},seen
    return {**count,'observed_sse_memory_ops':sorted(seen)}


if __name__=='__main__':
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument('--qemu',action='store_true')
    a=ap.parse_args()
    guest=os.getenv('KRU_QEMU_X86_64') or shutil.which('qemu-x86_64') if a.qemu else None
    if a.qemu and not guest:ap.error('qemu-x86_64 required')
    with tempfile.TemporaryDirectory(prefix='kru313-frames-') as temp:
        w=Path(temp)
        print(json.dumps({'frames':footprint(w),'stack_alignment_call_shapes':17,'fp':floating(w,guest)},indent=2))
