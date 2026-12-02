"""Exercise real production function bytes, modular results, SysV operands and conservative declines."""
from collections import Counter
from pathlib import Path
import json
import os
import random
import shutil
import struct
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0,str(ROOT/'tests/r305'))
from test_capacity import CLI, MODES, Packet, chunks, compile_file, module, normalized, pressure, run, shape
from test_external_abi import checked, probe_compiler, host_assembly, TYPES

PREVIOUS = next((ROOT/'.kru-releases').glob('r305-*'))/'kru'
COUNTS = Counter()
TAGS = (1,3,4,2)

def fixture(tag, slot, factor, bias, start=0, stop=1, stride=1, kind='normal', seed=None):
    width = 64 if tag in (2,3) else 32
    mask = (1<<width)-1
    n = slot+1
    types = [TAGS[i%4] for i in range(n)]
    types[slot] = tag
    caller, fn = Packet(), Packet()
    for t in types:
        caller.var(t)
        fn.var(t)
    for i,t in enumerate(types):
        caller.const(1037+17*i,t,i)
    # The special operand takes one of two unrelated full-width words at runtime.
    choices = (0xfedcba9876543210 & mask, 0x81234567deadbeef & mask)
    condition = caller.emit(43,caller.var())
    caller.jump('zero',condition)
    caller.const(choices[1],tag,slot)
    caller.jump('joined')
    caller.label('zero')
    caller.const(choices[0],tag,slot)
    caller.label('joined')
    result = caller.emit(5,caller.var(tag),1,0,n)
    caller.bytes(result)
    # Expose exactly how many input bytes the non-entry function consumed.
    if kind.endswith('_read'):
        trailer=caller.emit(43,caller.var())
        caller.emit(38,caller.var(),caller.emit(19,caller.var(),trailer,caller.const(255)))
    caller.emit(6,caller.const(19))

    acc = fn.var(tag)
    if seed is None: fn.emit(11,acc,slot)
    else: fn.const(seed,tag,acc)
    iv = fn.const(start)
    bound,step = fn.const(stop),fn.const(stride)
    m,a = fn.const(factor,tag),fn.const(bias,tag)
    marker,io = fn.const(75),fn.var()
    def guard(region):
        if kind==region+'_write':fn.emit(38,io,marker)
        if kind==region+'_read':fn.emit(43,io)
        if kind==region+'_trap':
            fn.emit(38,io,marker)
            fn.emit(22,io,marker,fn.const(32))
    guard('entry')
    if kind=='computed_seed':fn.emit(2,acc,acc,m)
    if kind=='extra_block':
        fn.jump('extra')
        fn.label('extra')
    fn.jump('head')
    fn.label('head')
    cond=fn.emit(12,fn.var(),iv,bound)
    fn.jump('exit',cond)
    guard('body')
    if kind=='nonlinear':fn.emit(4,acc,acc,acc)
    elif kind=='bits':fn.emit(20 if width==32 else 27,acc,acc,m)
    else:
        temp=fn.emit(4,fn.var(tag),acc,m)
        fn.emit(2,acc,temp,a)
    fn.emit(2,iv,iv,step)
    fn.jump('head')
    fn.label('exit')
    guard('exit')
    if kind=='other_return':answer=slot
    elif kind=='counter_return':answer=iv
    else:answer=fn.emit(11,fn.var(tag),acc)
    fn.emit(6,answer)
    source=module([(caller,0,1),(fn,n,tag)])
    trips=len(range(start,stop,stride))
    def expected(x):
        x=x if seed is None else seed
        if kind=='computed_seed':x+=factor
        if kind=='other_return':return x & mask
        if kind=='counter_return':return (start+trips*stride)&mask
        for _ in range(trips):
            if kind=='nonlinear':x=x*x
            elif kind=='bits':x=x^factor
            else:x=x*factor+bias
            x &= mask
        return x & mask
    vectors=[]
    for data in (b'\0qRSTUVWXYZ',b'\1Zabcdefghi',b''):
        prefix=b'K'*(trips if kind=='body_write' else int(kind in ('entry_write','exit_write')))
        if kind.endswith('_trap') and (kind!='body_trap' or trips):
            vectors.append((data,101,b'K'))
        else:
            v=expected(choices[int(data[:1]!=b'\0')])
            trailer=b''
            if kind.endswith('_read'):
                after=1+(trips if kind=='body_read' else 1)
                trailer=data[after:after+1] or b'\xff'
            vectors.append((data,19,prefix+v.to_bytes(width//8,'little')+trailer))
    return source, vectors, types, expected

def exercise(d,probe,name,case,eligible,ffi=False):
    data,vectors,tags,expected=case
    p=d/name
    p.mkdir()
    source=p/'in.ir'
    source.write_bytes(data)
    for flags in ([],['--stack-only']):
        label='stack' if flags else 'regs'
        for mode in (('cfg-native','emit-cfg-alloc') if flags else MODES):
            old=compile_file(PREVIOUS,mode,source,p/('old-'+mode+label),flags)
            newpath=p/(mode+label)
            new=compile_file(CLI,mode,source,newpath,flags)
            if mode!='cfg-native' or flags or not eligible:
                assert old==new,(name,label,mode,'unexpected code/report change')
                COUNTS['byte_identical_reference_comparisons']+=1
            if mode!='cfg-native':continue
            for stdin,status,out in vectors:
                proc=run([newpath],stdin)
                assert (proc.returncode,proc.stdout,proc.stderr)==(status,out,b''),(name,label,stdin,proc,out)
                COUNTS['whole_output_executions']+=1
            if flags or not eligible:continue
            assert len(new)<len(old),(name,len(new),len(old),'expected specialization')
            mapped=p/'mapped'
            offsets=list(struct.iter_unpack('<II',checked([probe,source,mapped,'--cfg-native'])))
            assert mapped.read_bytes()==new and len(offsets)==2
            off,size=offsets[1]
            assert off+size==len(new) and size<=38
            body=new[off:]
            part=p/'body.bin'
            part.write_bytes(body)
            listing=checked(['objdump','-D','--no-show-raw-insn','-b','binary','-m','i386:x86-64','-M','intel',part]).decode()
            ops=[line.split(':',1)[1].split()[0] for line in listing.splitlines() if line[:1]==' ' and ':' in line]
            assert ops and ops[-1]=='ret' and set(ops[:-1])<={'mov','movabs','add','imul','xor'},(name,listing)
            COUNTS['production_leaf_bodies_decoded']+=1
            if ffi:
                foreign(p,newpath,offsets,tags,expected)
    COUNTS['distinct_modules']+=1

def foreign(p,image,offsets,tags,expected):
    # Use R303's ABI guard to dirty upper i32 argument halves and check RBX,
    # RBP, R12..R15 across the call. The tested body is copied from the actual ELF.
    lo,size=offsets[1]
    assembly=host_assembly(image,[offsets[0],offsets[1],(lo+size,0)],tags)
    begin=assembly.index('jmp check_alignment')
    end=assembly.index('.globl guarded_call')
    assembly=assembly[:begin]+assembly[end:]
    (p/'host.S').write_text(assembly)
    signature=', '.join(TYPES[t] for t in tags)
    width=64 if tags[-1] in (2,3) else 32
    code=['#include <stdint.h>',f'extern {TYPES[tags[-1]]} guarded_call({signature});','int main(void){']
    rng=random.Random(306+len(tags))
    for i in range(8):
        args=[rng.getrandbits(64) for _ in tags]
        if i<4:args[-1]=(0,1,1<<(width-1),(1<<width)-1)[i]
        inputs=', '.join(f'({TYPES[t]})UINT64_C(0x{x:x})' for t,x in zip(tags,args))
        code.append(f'if((uint{width}_t)guarded_call({inputs})!=UINT{width}_C(0x{expected(args[-1]):x}))return {i+1};')
    (p/'host.c').write_text('\n'.join(code+['return 0;}']))
    for cc in (os.getenv('KRU_BENCH_GCC','gcc'),os.getenv('KRU_BENCH_CLANG','clang')):
        checked([cc,'-O2',p/'host.c',p/'host.S','-o',p/'host'])
        checked([p/'host'])
        COUNTS['external_abi_calls']+=8

def main(d):
    probe=probe_compiler(d)
    for slot in range(16):
        for tag in TAGS:
            # Exercise each possible register/stack slot at each width and signedness.
            cases=((3,17,0,25,1),(-127,127,0,1,1),(-128,-128,-4,2,2),(129,-129,0,1,1))
            factor,bias,start,stop,stride=cases[(slot+tag)%len(cases)]
            exercise(d,probe,f'abi-{slot}-{tag}',fixture(tag,slot,factor,bias,start,stop,stride),True,True)
    for tag in TAGS:
        for i,(m,a,n,seed) in enumerate([(1,0,7,None),(0,0,17,None),(0,-1,2,None),(2,0,64,None),
                    (127,-128,1,None),(128,129,1,None),(-129,128,1,None),(3,17,0,None),
                    (3,17,257,77),(3,17,35,-1),(-1,7,8,None),(2147483647,-2147483648,1,None)]):
            # Optimizer may simplify the body algebraically before loop matching.
            exercise(d,probe,f'imm-{tag}-{i}',fixture(tag,0,m,a,0,n,seed=seed),True)
    for kind in ('entry_write','body_write','exit_write','entry_read','body_read','exit_read','entry_trap','body_trap',
                 'exit_trap','other_return','counter_return','nonlinear','bits','extra_block','computed_seed'):
        exercise(d,probe,kind,fixture(1,2,3,17,-2,5,kind=kind),False)
    rng=random.Random(0x306)
    for i in range(32):
        tag=rng.choice(TAGS)
        slot=rng.randrange(16)
        start=rng.randint(-99,19)
        stop=start+rng.randint(0,160)
        case=fixture(tag,slot,rng.randint(-32768,32767),rng.randint(-65536,65535),
                     start,stop,rng.randint(1,7))
        exercise(d,probe,f'random-{i}',case,True)
    # Mutate a previously valid 16-argument affine function at the module,
    # operand and type boundaries. The inherited suite also checks unreachable malformed callees.
    good=fixture(3,15,3,17)[0]
    first,count,argc,_=struct.unpack_from('<4I',good,32)
    total=struct.unpack_from('<I',good,12)[0]
    footer=48+20*total
    caller_tags=struct.unpack_from('<I',good,footer+33)[0]
    child_type=footer+16+22+caller_tags
    jump_pc=next(i for i in range(first,total) if struct.unpack_from('<I',good,48+20*i)[0]==7)
    for label,offset,value in [('arity',40,17),('span',36,count+1),('ret-vreg',48+20*(total-1)+4,0xffffffff),
                               ('cross-function-jump',48+20*jump_pc+16,0),('type',child_type,0)]:
        raw=bytearray(good)
        if label=='type':raw[offset]=value
        else:struct.pack_into('<I',raw,offset,value)
        src=d/(label+'-bad.ir');src.write_bytes(raw)
        for mode in MODES:
            out=d/(label+mode)
            q=run([CLI,mode,src,out])
            assert q.returncode>0 and q.stderr and not q.stdout and not os.path.lexists(out),(label,mode,q)
            COUNTS['malformed_program_rejections']+=1
    for name,raw in [('pressure',pressure()[0]),('packed',shape(1024,64))]+[
            ('len'+str(n),normalized(n)) for n in (35,127,1024,2047,2048)]:
        src=d/(name+'.ir')
        src.write_bytes(raw)
        for flag in ([],['--stack-only']):
            for mode in ('cfg-native','emit-cfg-alloc'):
                files=[d/(name+tool.parent.name+mode+str(len(flag))) for tool in (CLI,PREVIOUS)]
                assert compile_file(CLI,mode,src,files[0],flag)==compile_file(PREVIOUS,mode,src,files[1],flag)
                COUNTS['allocator_boundary_image_or_map_matches']+=1
    print(json.dumps(COUNTS,indent=2))

if __name__=='__main__':
    d=Path(tempfile.mkdtemp(prefix='kru306-return-'))
    try:main(d)
    except BaseException:
        print('Failed inputs retained at',d,file=sys.stderr)
        raise
    else:shutil.rmtree(d)
