#!/usr/bin/env python3
"""R85 checked delete/reclaim oracle. Host Python is verification-only.

Canonical SSA replay uses the first-party native stage, while CTypes calls
native ELF programs and compares every bit to an independent modular oracle.
"""
import argparse
import importlib.util
import json
import random
import struct
from pathlib import Path
import tempfile
import subprocess

ROOT=Path(__file__).resolve().parents[2]
spec=importlib.util.spec_from_file_location('r84',ROOT/'tests/r84/arena_oracle.py')
r84=importlib.util.module_from_spec(spec);spec.loader.exec_module(r84)
OLD=ROOT/'tests/r85/r84-ssa37.elf'
P=argparse.ArgumentParser();P.add_argument('--stage',type=Path,default=ROOT/'compiler/prebuilt/kru-ssa37.elf')
P.add_argument('--report',type=Path,default=ROOT/'docs/verification/r85/oracle.json')
A=P.parse_args()
NEW=A.stage.resolve()

def h_recs(ssa):
    h=r84.hir(ssa);nf,nn=struct.unpack_from('<II',h,8)
    return nf,nn,[(i,h[16+nf*8+i*8:16+nf*8+(i+1)*8]) for i in range(nn)]

def compile_stage(h,mode=None,stage=NEW):
    args=[stage]+([mode] if mode else [])
    return r84.cmd(*args,input=h)

def mk_exec(ssa,dir,out):
    f=dir/'sample.ssa';f.write_bytes(ssa)
    r84.cmd(ROOT/'kru','ssa-machine',f,dir/'sample.mach')
    elf=dir/out
    r84.cmd(ROOT/'kru','machine-build',dir/'sample.mach',elf)
    return elf.read_bytes()


def insert_dead_records(h,position,num,type_tag=4,reg=253):
    """Make a valid typed-HIR with unreachable-to-use CONST fillers.
    The records are EXECUTED (not necessarily unreachable) but have no reads.
    Updates every branch/descriptor, count and typed witnesses."""
    assert h[:8]==b'KRHIR059'
    nf,nn=struct.unpack_from('<II',h,8)
    assert 0<num and nn+num<=511
    desc=[list(struct.unpack_from('<HHI',h,16+8*f)) for f in range(nf)]
    owner=next(f for f,(st,cnt,_) in enumerate(desc) if st<=position<st+cnt)
    header=bytearray(h[:16+8*nf]); body=bytearray(h[16+8*nf:16+8*nf+8*nn]);tail=bytearray(h[16+8*nf+8*nn:])
    rec=struct.pack('<BBBBI',1,reg,0,0,47)
    body[position*8:position*8]=rec*num
    for j in range(nn+num):
        if position<=j<position+num:continue
        offset=j*8
        if body[offset] in (7,8):
            t=struct.unpack_from('<I',body,offset+4)[0]
            if t>=position:struct.pack_into('<I',body,offset+4,t+num)
    for f,d in enumerate(desc):
        if d[0]>position:d[0]+=num
        elif d[0]<=position<d[0]+d[1]:d[1]+=num
        else:continue
        struct.pack_into('<HHI',header,16+8*f,*d)
    struct.pack_into('<I',header,12,nn+num)
    struct.pack_into('<I',tail,12,nn+num)
    tail[16+nf+owner*256+reg]=type_tag
    return bytes(header+body+tail)


def main():
    rng=random.Random(850085)
    report={'seed':850085,'cases':[],'native_calls':0,'pruned_records':0,'mutated_records':0,
            'branch_remap_checked':False,'cap_recycled':False}
    with tempfile.TemporaryDirectory(prefix='kru-r85-') as tmp:
        d=Path(tmp)
        for typ in r84.TYPES:
            for shape in ['literal','two','after_branch','branch_both','loop','nonthree','post_write','call']:
                src,expected,hit=r84.function_source(typ,shape)
                p=d/'sample.kru';p.write_text(src)
                r84.cmd(ROOT/'kru','typed-hir',p,d/'sample.hir');raw=(d/'sample.hir').read_bytes()
                old=compile_stage(raw,stage=OLD)
                default=compile_stage(raw)
                assert default==old,('production changed',typ,shape)
                pruned=compile_stage(raw,'--experimental-prune')
                mutated=compile_stage(raw,'--experimental-mutate')
                # New record deletion can alter unused producer instructions,
                # but no arithmetic semantics or canonical SSA replay.
                assert compile_stage_ssa(pruned)
                assert compile_stage_ssa(mutated)
                _,oldn,_=h_recs(old);_,pn,_=h_recs(pruned);_,mn,mrecs=h_recs(mutated)
                assert pn<=oldn,(typ,shape,'prune grew')
                assert mn<=oldn+4,(typ,shape,'mutate grew too far')
                if hit:assert any(rec[0] in (2,15) for _,rec in mrecs), (typ,shape,'no numeric work')
                old_elf=mk_exec(old,d,'old.elf')
                prune_elf=mk_exec(pruned,d,'prune.elf')
                mut_elf=mk_exec(mutated,d,'mut.elf')
                w=int(typ[1:]);mask=(1<<w)-1
                vals=[(c,r84.norm(x,typ)) for c in (-2,0,1,5) for x in (0,1,3,mask,1<<(w-1), (1<<(w-1))-1)]
                vals += [(rng.randrange(-2,7),r84.norm(rng.getrandbits(w),typ)) for _ in range(130)]
                for img in (prune_elf,mut_elf):
                    r84.native_check(img,old_elf,typ,expected,vals)
                    report['native_calls']+=len(vals)*2
                report['pruned_records']+=oldn-pn
                report['mutated_records']+=oldn-mn
                report['cases'].append({'type':typ,'shape':shape,'old':oldn,'pruned':pn,'mutated':mn})
                print('PASS',typ,shape,'records',oldn,pn,mn,flush=True)
        # An invalid opcode must fail before publishing anything even if the
        # new deletion mode is requested; do not mask validation errors.
        nf=struct.unpack_from('<I',raw,8)[0]
        damaged=bytearray(raw)
        damaged[16+nf*8+8*1]=255
        for mode in ('--experimental-prune','--experimental-mutate'):
            done=subprocess.run([str(NEW),mode],input=damaged,stdout=subprocess.PIPE,stderr=subprocess.PIPE,timeout=10)
            assert done.returncode!=0 and done.stdout==b'', 'malformed stream escaped fail-atomic validator'
        print('PASS malformed record rejects atomically',flush=True)
        # Force an actually dead producer and branch into its record: the
        # branch must enter the successor after removal, never the prior op.
        src='''pub fn main()->i32 {ret 0}
fn f(c:i32,x:u32)->u32 {
 var y:u32 := 0u32
 if c>0 { let unused:u32:=47u32; y=x+11u32 }
 else {let other:u32:=19u32; y=x+7u32}
 ret y
}'''
        p=d/'branch.kru';p.write_text(src);r84.cmd(ROOT/'kru','typed-hir',p,d/'branch.hir')
        h=(d/'branch.hir').read_bytes()
        os=compile_stage(h,stage=OLD)
        ns=compile_stage(h,'--experimental-prune')
        assert compile_stage_ssa(ns)
        _,oc,_=h_recs(os);_,nc,_=h_recs(ns)
        assert nc<oc,('branch dead constants were not deleted',oc,nc)
        for ssa,out in ((os,'edge_old'),(ns,'edge_new')):mk_exec(ssa,d,out)
        oo=(d/'edge_old').read_bytes();ne=(d/'edge_new').read_bytes()
        for c in [-10,-1,0,1,5,100]:
            r84.native_check(ne,oo,'u32',lambda control,x:x+(11 if control>0 else 7),[(c,x) for x in (0,1,0xffffffff,0x80000000)])
            report['native_calls']+=48
        report['branch_remap_checked']=True
        print('PASS branch targets and successor remap',oc,'->',nc,flush=True)
        # Construct 511-record HIR with many valid but unread typed CONSTs.
        # R84 growth alone cannot add a record. R85 reclaim-then-grow can.
        p=d/'capacity.kru';p.write_text(r84.function_source('u32','literal')[0])
        r84.cmd(ROOT/'kru','typed-hir',p,d/'capacity.hir')
        raw=(d/'capacity.hir').read_bytes();nf,nn=struct.unpack_from('<II',raw,8)
        start,count,_=struct.unpack_from('<HHI',raw,24)
        pos=start+count-1 # just before the last function's RET
        full=insert_dead_records(raw,pos,511-nn,type_tag=4)
        original=compile_stage(full,stage=OLD)
        assert h_recs(original)[1]==511
        grown=compile_stage(full,'--experimental-growth')
        assert grown==original, 'frozen capacity behavior changed'
        p1=compile_stage(full,'--experimental-prune')
        p2=compile_stage(full,'--experimental-mutate')
        assert h_recs(p1)[1]<511
        assert h_recs(p2)[1]<511
        assert compile_stage_ssa(p1) and compile_stage_ssa(p2)
        oldelf=mk_exec(original,d,'fullold');newelf=mk_exec(p2,d,'fullnew')
        vals=[(0,r84.norm(rng.getrandbits(32),'u32')) for _ in range(128)]
        r84.native_check(newelf,oldelf,'u32',lambda c,x:x*3,vals)
        report['native_calls']+=len(vals)*2
        report['cap_recycled']=True
        print('PASS full 511-record arena reclaimed and resumed growth',h_recs(p2)[1],flush=True)
    A.report.parent.mkdir(parents=True,exist_ok=True)
    A.report.write_text(json.dumps(report,sort_keys=True,indent=2)+'\n')
    print('R85 PASS',len(report['cases']),'source cases,',report['native_calls'],'native full-width comparisons,',flush=True)


def compile_stage_ssa(ssa):
    return r84.cmd(NEW,input=ssa)[:8]==b'KRMACH60'

if __name__=='__main__':main()
