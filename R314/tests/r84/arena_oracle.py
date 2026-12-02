#!/usr/bin/env python3
"""Native R84 insertion/relocation and full-width differential test.

Python is a development-only oracle and test harness; production Kru builds
only execute pinned native images. Compares against frozen R83 SSA stage.
"""
import ctypes as C
import hashlib
import json
import mmap
import multiprocessing as mp
from pathlib import Path
import random
import struct
import subprocess
import tempfile

ROOT=Path(__file__).resolve().parents[2]
OLD=ROOT/'tests/r84/r83-ssa37.elf'
NEW=ROOT/'compiler/prebuilt/kru-ssa37.elf'
TYPES={'i32':C.c_int32,'u32':C.c_uint32,'i64':C.c_int64,'u64':C.c_uint64}
SEED=840084


def cmd(*argv, input=None):
    p=subprocess.run(list(map(str,argv)),input=input,stdout=subprocess.PIPE,stderr=subprocess.PIPE,timeout=25)
    if p.returncode:raise AssertionError((argv, p.returncode,p.stderr.decode(errors='replace')[:500]))
    return p.stdout


def hir(ssa):
    assert ssa[:8]==b'KRSSA059'
    n=struct.unpack_from('<I',ssa,8)[0]
    return ssa[32:32+n]


def func_recs(h,fn=1):
    nf,nn=struct.unpack_from('<II',h,8)
    start,count,_=struct.unpack_from('<HHI',h,16+fn*8)
    return [(i,h[16+nf*8+i*8:16+nf*8+i*8+8]) for i in range(start,start+count)]


def function_source(typ,shape):
    z,one,three,five=[f'{x}{typ}' for x in (0,1,3,5)]
    if shape=='literal':
        body=f'ret x*{three}'
        fn=lambda c,x:x*3
        hit=True
    elif shape=='two':
        body=f'let a:=x*{three};ret a*{three}'
        fn=lambda c,x:x*9
        hit=True
    elif shape=='after_branch':
        body=f'var y:=x*{three};if c>0 {{y+= {one}}} else {{y+= {five}}};ret y'
        fn=lambda c,x:x*3+(1 if c>0 else 5)
        hit=True
    elif shape=='branch_both':
        body=f'var y:={z};if c>0 {{y=x*{three}}} else {{y=x*{three}}};ret y'
        fn=lambda c,x:x*3
        hit=True
    elif shape=='loop':
        body=f'var y:={z};var i:i32:=0i32;while i<c {{y+=x*{three};i+=1i32}};ret y'
        fn=lambda c,x:max(c,0)*x*3
        hit=True
    elif shape=='nonthree':
        body=f'let y:=x*{five};ret y'
        fn=lambda c,x:x*5
        hit=False
    elif shape=='post_write':
        body=f'var a:=x*{three};a+=x;ret a'
        fn=lambda c,x:x*4
        hit=True
    elif shape=='call':
        body=f'let y:= helper(x*{three});ret y'
        fn=lambda c,x:x*3+1
        hit=True
    else:raise AssertionError(shape)
    helper=f'fn helper(x:{typ})->{typ} {{ret x+{one}}}\n' if shape=='call' else ''
    src=f'pub fn main()->i32 {{ret 0}}\nfn tested(c:i32,x:{typ})->{typ} {{{body}}}\n'+helper
    return src.replace('};','}\n'),fn,hit


def norm(x,typ):
    b=int(typ[1:]);x&=(1<<b)-1
    if typ[0]=='i' and x >=1<<(b-1):x-=1<<b
    return x


def load(executable,typ):
    assert executable[:4]==b'\x7fELF' and executable[0x204]==0xe8
    start=0x209+struct.unpack_from('<i',executable,0x205)[0]
    memory=mmap.mmap(-1,len(executable),prot=mmap.PROT_READ|mmap.PROT_WRITE|mmap.PROT_EXEC)
    memory.write(executable)
    fn=C.CFUNCTYPE(TYPES[typ],C.c_int32,TYPES[typ])(C.addressof(C.c_char.from_buffer(memory))+start+8)
    return memory,fn


def native_check(new_image,old_image,typ,expected,values):
    def child(out):
        try:
            om,of=load(old_image,typ)
            nm,nf=load(new_image,typ)
            for c,x in values:
                want=norm(expected(c,x),typ)
                got_old,got_new=of(c,x),nf(c,x)
                if (got_old,got_new)!=(want,want):
                    raise AssertionError((typ,c,x,want,got_old,got_new))
            del of,nf
            om.close();nm.close()
            out.send(None)
        except BaseException as exc:out.send(repr(exc))
        finally:out.close()
    ctx=mp.get_context('fork')
    parent,writer=ctx.Pipe(False)
    proc=ctx.Process(target=child,args=(writer,));proc.start();writer.close()
    if parent.poll(12):result=parent.recv()
    else:result='timeout'
    proc.join(1)
    if proc.is_alive():proc.kill();proc.join()
    assert proc.exitcode==0 and result is None,(result,proc.exitcode)


def main():
    randomizer=random.Random(SEED)
    shapes=['literal','two','after_branch','branch_both','loop','nonthree','post_write','call']
    report={'seed':SEED,'cases':[],'native_calls':0,'expanded_records':0,'unchanged_cases':0}
    with tempfile.TemporaryDirectory(prefix='kru-r84-') as d:
        d=Path(d)
        for typ in TYPES:
            for shape in shapes:
                src,expected,hit=function_source(typ,shape)
                p=d/f'{typ}_{shape}.kru';p.write_text(src)
                raw=cmd(ROOT/'kru','typed-hir',p,d/'tmp.hir')
                raw=(d/'tmp.hir').read_bytes()
                os=cmd(OLD,input=raw); ns=cmd(NEW,'--experimental-growth',input=raw)
                assert cmd(NEW,input=raw)==os, 'production default must preserve R83 optimized IR'
                oh,nh=hir(os),hir(ns)
                before,after=func_recs(oh),func_recs(nh)
                opcode=4 if typ.endswith('32') else 25
                original_muls=sum(rec[0]==opcode for _,rec in before)
                remaining_muls=sum(rec[0]==opcode for _,rec in after)
                delta=len(after)-len(before)
                if hit:
                    assert delta>0,(typ,shape,delta)
                    assert remaining_muls<original_muls,(typ,shape,original_muls,remaining_muls)
                    report['expanded_records']+=delta
                else:
                    assert ns==os, (typ,shape,'noncandidate changed')
                    report['unchanged_cases']+=1
                # Stage replay is a real SSA canonicalization check; a broken
                # insertion must not be accepted by the independent second run.
                assert cmd(NEW,input=ns)[:8]==b'KRMACH60'
                old_image=d/'old.elf'
                new_image=d/'new.elf'
                # Build using the original/new SSA through native replay.
                for ssa,output in ((os,old_image),(ns,new_image)):
                    f=d/'temporary.ssa';f.write_bytes(ssa)
                    cmd(ROOT/'kru','ssa-machine',f,d/'temporary.mach')
                    cmd(ROOT/'kru','machine-build',d/'temporary.mach',output)
                w=int(typ[1:]);min_s=-(1<<(w-1)) if typ[0]=='i' else 0;max_s=(1<<(w-1))-1 if typ[0]=='i' else (1<<w)-1
                vals=[(c,x) for c in (-1,0,1,2,3,9) for x in (0,1,2,3,7,255,1<<(w-1),max_s,min_s)]
                vals +=[(randomizer.randrange(-2,10),norm(randomizer.getrandbits(w),typ)) for _ in range(205)]
                native_check(new_image.read_bytes(),old_image.read_bytes(),typ,expected,vals)
                report['native_calls']+=len(vals)*2
                report['cases'].append({'type':typ,'shape':shape,'old_records':len(before), 'new_records':len(after),'inserted':delta,'full_width_calls_per_stage':len(vals)})
                print('PASS',typ,shape,delta,'insertions',len(vals)*2,'calls',flush=True)
        # Reject a malformed input without emitting any bytes (atomic failure).
        src,_,_=function_source('u32','literal')
        p=d/'bad.kru';p.write_text(src);cmd(ROOT/'kru','typed-hir',p,d/'bad.hir')
        malformed=bytearray((d/'bad.hir').read_bytes())
        nf,nn=struct.unpack_from('<II',malformed,8)
        base=16+nf*8
        recs=func_recs(malformed)
        mul=next(i for i,rec in recs if rec[0]==4)
        malformed[base+mul*8+2]=254
        for stage in (OLD,NEW):
            p=subprocess.run([stage],input=malformed,capture_output=True,timeout=10)
            assert p.returncode!=0 and not p.stdout
        print('PASS malformed input fail-atomic',flush=True)
        # All 254 scalar IDs are already typed/reserved: growth must skip
        # rather than clobber an unrelated register or change the type map.
        saturated=bytearray((d/'bad.hir').read_bytes())
        nf,nn=struct.unpack_from('<II',saturated,8)
        mp=16+nf*8+8*nn+16+nf+256
        for index in range(254):
            if saturated[mp+index]==0:saturated[mp+index]=4
        before=cmd(OLD,input=saturated)
        after=cmd(NEW,'--experimental-growth',input=saturated)
        assert after==before, 'register exhaustion should leave IR unchanged'
        print('PASS register exhaustion fallback',flush=True)
        # Capacity boundary: build a valid HIR with unreachable, typed CONST
        # records after its live return. The final record remains RET. At
        # exactly 511 nodes the allocator must skip growth and preserve bytes.
        p=d/'capacity.kru';p.write_text(function_source('u32','literal')[0])
        cmd(ROOT/'kru','typed-hir',p,d/'capacity.hir')
        original=(d/'capacity.hir').read_bytes()
        nf,old_nn=struct.unpack_from('<II',original,8)
        assert nf==2
        records=[original[16+nf*8+8*i:16+nf*8+8*(i+1)] for i in range(old_nn)]
        assert records[-1][0]==6
        for desired in (510,511):
            fill=desired-old_nn
            expanded=records[:-1]+[struct.pack('<BBBBI',1,1,0,0,0)]*fill+records[-1:]
            new=bytearray(original[:16+nf*8]+b''.join(expanded)+original[16+nf*8+old_nn*8:])
            struct.pack_into('<I',new,12,desired)
            start,count,argc=struct.unpack_from('<HHI',new,24)
            struct.pack_into('<HHI',new,24,start,count+fill,argc)
            struct.pack_into('<I',new,16+nf*8+desired*8+12,desired)
            old_out=cmd(OLD,input=new)
            new_out=cmd(NEW,'--experimental-growth',input=new)
            final_count=struct.unpack_from('<I',hir(new_out),12)[0]
            assert final_count==(desired+1 if desired==510 else 511),(desired,final_count)
            if desired==511:assert new_out==old_out, 'capacity fallback changed canonical SSA'
            assert cmd(NEW,input=new_out)[:8]==b'KRMACH60'
            print('PASS capacity',desired,'->',final_count,flush=True)
        # An explicit CFG edge entering MUL from before its literal defeats
        # dominance. Factor register is an initialized ABI parameter, so the
        # input is legal but the result is NOT always x*3; never rewrite it.
        # Reuse 4-record main, then a synthetic 4-record function.
        raw=(d/'capacity.hir').read_bytes()
        ret_main=raw[16+nf*8:16+nf*8+4*8]
        conditional=[struct.pack('<BBBBI',8,0,0,0,6),
                     struct.pack('<BBBBI',1,0,0,0,3),
                     struct.pack('<BBBBI',4,2,1,0,0),
                     struct.pack('<BBBBI',6,2,0,0,0)]
        desc=struct.pack('<HHI',0,4,0)+struct.pack('<HHI',4,4,2)
        typed=b'KRHTYP59'+struct.pack('<II',2,8)+bytes([1,4])+bytes(256)+bytes([4,4,4])+bytes(253)
        edge_hir=b'KRHIR059'+struct.pack('<II',2,8)+desc+ret_main+b''.join(conditional)+typed
        # main's local definitions need their original type witnesses.
        offset=16+nf*8+old_nn*8+16+nf
        old_maps=raw[offset:offset+256]
        pos=16+2*8+8*8+16+2
        edge_hir=edge_hir[:pos]+old_maps+edge_hir[pos+256:]
        edge_hir=bytearray(edge_hir)
        edge_old=cmd(OLD,input=edge_hir);edge_new=cmd(NEW,'--experimental-growth',input=edge_hir)
        assert edge_old==edge_new,'incoming-edge dominance control was rewritten'
        print('PASS explicit edge into MUL blocks insertion',flush=True)

    print('R84 PASS',len(report['cases']),'programs,',report['native_calls'],'native full-width calls,',report['expanded_records'],'inserted records')
    target=ROOT/'docs/verification/r84/oracle.json';target.parent.mkdir(parents=True,exist_ok=True)
    target.write_text(json.dumps(report,indent=2,sort_keys=True)+'\n')

if __name__=='__main__':main()
