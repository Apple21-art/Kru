#!/usr/bin/env python3
"""Independent offline HIR/SSA evaluators and CFG/dominance oracle.
This file is never used by bootstrap or by the actual compiler stages.
"""
from pathlib import Path
import os, random, struct, subprocess, tempfile
ROOT=Path(__file__).resolve().parents[2]
SSA=Path(os.environ.get('SSA37_COMPILER',ROOT/'build/bootstrap/kru-ssa37.elf'))
MACH=Path(os.environ.get('MACH37_COMPILER',ROOT/'build/bootstrap/kru-machine37.elf'))
R=random.Random(370037)

def i32(v):
    v &= 0xffffffff
    return v-0x100000000 if v & 0x80000000 else v

def wire(functions):
    n=sum(len(body) for argc,body in functions)
    b=b'KRHIR037'+struct.pack('<II',len(functions),n)
    start=0
    for argc,body in functions:
        b+=struct.pack('<HHI',start,len(body),argc);start+=len(body)
    return b+b''.join(struct.pack('<BBBBi',*rec) for argc,body in functions for rec in body)

def read_hir(blob):
    assert blob[:8]==b'KRHIR037'
    f,n=struct.unpack_from('<II',blob,8)
    fun=[struct.unpack_from('<HHI',blob,16+8*i) for i in range(f)]
    rec=[struct.unpack_from('<BBBBi',blob,16+8*f+8*i) for i in range(n)]
    return fun,rec

def hir_run(blob):
    fun,rec=read_hir(blob)
    steps=[0]
    def run(f,args):
        first,count,argc=fun[f];assert len(args)==argc
        v=dict(enumerate(args));pc=first
        while True:
            steps[0]+=1;assert steps[0]<200000
            op,d,a,b,imm=rec[pc];nxt=pc+1
            if op==1:v[d]=i32(imm)
            elif op==11:v[d]=v[a]
            elif op in (4,12,14,15,16):
                x,y=v[a],v[b]
                v[d]=i32({4:lambda:x*y,12:lambda:int(x<y),14:lambda:int(x==y),15:lambda:x+y,16:lambda:x-y}[op]())
            elif op==5:v[d]=run(a,[v[b+k] for k in range(imm)])
            elif op==6:return v[d]
            elif op==7:nxt=imm
            elif op==8:
                if v[a]==0:nxt=imm
            else:raise AssertionError(op)
            pc=nxt
    return run(0,[1] if fun[0][2] else [])

def read_ssa(blob):
    assert blob[:8]==b'KRSSA037'
    h,n,p,upper,total,reserved=struct.unpack_from('<6I',blob,8)
    assert total==len(blob) and reserved==0
    witness=blob[32:32+h];fun,old=read_hir(witness)
    assert len(old)==n
    nodes=[struct.unpack_from('<24I',blob,32+h+96*i) for i in range(n)]
    pos=32+h+96*n;phis={}
    for _ in range(p):
        ident,node,var,count=struct.unpack_from('<4I',blob,pos);pos+=16
        edges=dict(struct.unpack_from('<2I',blob,pos+8*k) for k in range(count));pos+=8*count
        assert ident not in phis and len(edges)==count
        phis[ident]=(node,var,edges)
    assert pos==len(blob)
    return witness,fun,old,nodes,phis

def check_ssa(blob):
    witness,fun,old,nodes,phis=read_ssa(blob)
    owner={i:f for f,(start,count,_) in enumerate(fun) for i in range(start,start+count)}
    succ={}
    for i,(op,d,a,b,imm) in enumerate(old):
        succ[i]=set() if op==6 else {imm} if op==7 else {i+1,imm} if op==8 else {i+1}
    reach=set()
    for first,count,argc in fun:
        todo=[first]
        while todo:
            i=todo.pop()
            if i in reach:continue
            reach.add(i);todo.extend(succ[i])
    pred={i:set() for i in reach}
    for first,count,argc in fun:pred[first].add(255)
    for i in reach:
        for j in succ[i]:pred[j].add(i)
    dom={i:set(reach) for i in reach}
    while True:
        nxt={i:({i}|set.intersection(*(set() if k==255 else dom[k] for k in pred[i]))) for i in reach}
        if nxt==dom:break
        dom=nxt
    defs={512+16*f+k:('param',f) for f,(_,_,argc) in enumerate(fun) for k in range(argc)}
    for i,node in enumerate(nodes):
        if i not in reach:assert not any(node);continue
        origin,op,dst,a,b,imm,argc,reserved=node[:8]
        assert origin==i and op==old[i][0] and reserved==0
        assert bool(dst)==(op in (1,4,5,11,12,14,15,16))
        if dst:assert dst==i+1 and dst not in defs;defs[dst]=('insn',i)
    for ident,(node,var,edges) in phis.items():
        assert ident>=1024 and ident not in defs and node in reach
        assert set(edges)==pred[node]
        assert len(edges)>1 and len(set(edges.values())-{ident})>1, 'trivial PHI survived'
        defs[ident]=('phi',node)
    def use(ident,node,edge=False):
        assert ident in defs,(ident,node)
        kind,where=defs[ident]
        if kind=='param':assert where==owner[node]
        else:assert where in dom[node] and (kind=='phi' or edge or where!=node),(ident,node,kind,where)
    for i,node in enumerate(nodes):
        if i not in reach:continue
        origin,op,dst,a,b,imm,argc,reserved=node[:8]
        if op==5:
            assert argc==fun[b][2]
            for v in node[8:8+argc]:use(v,i)
            assert not any(node[8+argc:])
        elif op not in (1,7):
            use(a,i)
            if op in (4,12,14,15,16):use(b,i)
    for ident,(node,var,edges) in phis.items():
        for prednode,v in edges.items():
            if prednode==255:assert defs[v]==('param',owner[node])
            else:use(v,prednode,True)
    return witness,fun,old,nodes,phis

def ssa_run(blob):
    witness,fun,old,nodes,phis=check_ssa(blob)
    at={}
    for ident,(node,var,edges) in phis.items():at.setdefault(node,[]).append((ident,edges))
    steps=[0]
    def run(f,args):
        first,count,argc=fun[f];assert len(args)==argc
        v={512+16*f+k:i32(a) for k,a in enumerate(args)};pc=first;pred=255
        while True:
            steps[0]+=1;assert steps[0]<200000
            updates={ident:v[edges[pred]] for ident,edges in at.get(pc,[])}
            v.update(updates)
            _,op,d,a,b,imm,arity,_=nodes[pc][:8];nxt=pc+1
            if op==1:v[d]=i32(imm)
            elif op==11:v[d]=v[a]
            elif op in (4,12,14,15,16):
                x,y=v[a],v[b]
                v[d]=i32({4:lambda:x*y,12:lambda:int(x<y),14:lambda:int(x==y),15:lambda:x+y,16:lambda:x-y}[op]())
            elif op==5:v[d]=run(b,[v[k] for k in nodes[pc][8:8+arity]])
            elif op==6:return v[a]
            elif op==7:nxt=imm
            elif op==8:
                if v[a]==0:nxt=imm
            else:raise AssertionError(op)
            pred,pc=pc,nxt
    return run(0,[1] if fun[0][2] else [])

def mutable_case(t):
    initial=R.randint(-100000,100000);other=R.randint(-100000,100000)
    limit=R.randrange(0,16);split=R.randrange(0,16);factor=R.choice([-65536,-3,-1,0,1,3,65536])
    # Three loop-carried variables, a diamond, overflow, parallel swap, and a
    # multiply whose high 32 bits are deliberately irrelevant to the oracle.
    rec=[(1,1,0,0,initial),(1,2,0,0,other),(1,3,0,0,limit),(1,4,0,0,0),
         (1,5,0,0,1),(1,7,0,0,split),(1,9,0,0,factor),
         (12,6,4,3,0),(8,0,6,0,20),(12,8,4,7,0),(8,0,8,0,14),
         (15,1,1,5,0),(15,2,2,5,0),(7,0,0,0,15),
         (4,1,1,9,0),(11,10,1,0,0),(11,1,2,0,0),(11,2,10,0,0),
         (15,4,4,5,0),(7,0,0,0,7),(15,11,1,2,0),(6,11,0,0,0)]
    return wire([(0,rec)])

def call_case(n):
    args=[R.randint(-9999,9999) for _ in range(n)]
    main=[(1,20+i,0,0,v) for i,v in enumerate(args)]+[(5,40,1,20,n),(6,40,0,0,0)]
    callee=[(1,40,0,0,0)]+[(15,40,40,i,0) for i in range(n)]+[(6,40,0,0,0)]
    return wire([(0,main),(n,callee)])

def entry_case():
    return wire([(1,[(1,1,0,0,8),(1,2,0,0,1),(12,3,0,1,0),(8,0,3,0,6),
                      (15,0,0,2,0),(7,0,0,0,0),(6,0,0,0,0)])])

def invoke(exe,blob):
    return subprocess.run([str(exe)],input=blob,capture_output=True,timeout=5)

def main():
    assert SSA.is_file(),SSA
    assert MACH.is_file(),MACH
    cases=[entry_case()]+[call_case(i) for i in range(17)]+[mutable_case(i) for i in range(300)]
    phis=0;mutations=0
    with tempfile.TemporaryDirectory(dir=ROOT/'build') as tmp:
        exe=Path(tmp)/'result.elf'
        for index,hir in enumerate(cases):
            expected=hir_run(hir)
            s=invoke(SSA,hir);assert s.returncode==0,(index,s.stderr)
            assert ssa_run(s.stdout)==expected,(index,'SSA interpretation')
            phis+=struct.unpack_from('<I',s.stdout,16)[0]
            assert invoke(SSA,hir).stdout==s.stdout,'nondeterminism'
            m=invoke(SSA,s.stdout);assert m.returncode==0,(index,m.stderr)
            out=invoke(MACH,m.stdout);assert out.returncode==0,(index,out.stderr)
            exe.write_bytes(out.stdout);exe.chmod(0o755)
            rc=subprocess.run([str(exe)],timeout=5).returncode
            assert rc==expected%256,(index,expected,rc)
            if True:
                h=struct.unpack_from('<I',s.stdout,8)[0]
                for _ in range(4):
                    b=bytearray(s.stdout);offset=R.randrange(32+h,len(b));b[offset]^=1<<R.randrange(8)
                    bad=invoke(SSA,b);assert bad.returncode==1 and not bad.stdout,(index,offset,'accepted mutation')
                    mutations+=1
        # Every path of a join must define a variable; loops cannot initialize
        # an otherwise undefined entry read retroactively.
        bad_cases=[wire([(1,[(8,0,0,0,3),(1,1,0,0,7),(7,0,0,0,3),(6,1,0,0,0)])]),
                   wire([(0,[(15,1,1,1,0),(7,0,0,0,0),(6,1,0,0,0)])])]
        for blob in bad_cases:
            out=invoke(SSA,blob);assert out.returncode==1 and not out.stdout
        for blob in (b'',b'KRHIR037'+bytes(9000),b'KRSSA037'+bytes(9000),cases[0]+b'X'):
            out=invoke(SSA,blob);assert out.returncode==1 and not out.stdout
    print(f'SSA37 independent oracle: {len(cases)} HIR/SSA/native comparisons, {phis} PHIs checked, {mutations} payload mutations rejected, undefined paths/bounds passed')

if __name__=='__main__':main()
