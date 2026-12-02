#!/usr/bin/env python3
"""Integer module semantics, full-width observations, graph and rejection checks."""
from collections import Counter
from pathlib import Path
import json
import os
import random
import resource
import shutil
import struct
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[2]
sys.path[:0] = [str(ROOT/'tests/r298'), str(ROOT/'tests/r294')]
from loop_packets import Packet
from test_cfg_ssa import parse_graph

CLI = ROOT/'kru'
MODES = ['cfg-native','emit-cfg-ssa','emit-cfg-alloc','emit-cfg-loops']
COUNTS = Counter()
TAGS = (1, 4, 2, 3)

def run(cmd, data=b'', **kwargs):
    return subprocess.run(cmd, input=data, capture_output=True, timeout=30, **kwargs)

def module(functions):
    records = bytearray()
    directory = bytearray()
    types = bytearray()
    first = 0
    for fn, argc, ret in functions:
        n = len(fn.records)
        directory.extend(struct.pack('<4I',first,n,argc,0))
        for pc,(op,d,a,b,k) in enumerate(fn.records):
            if op in (7,8):
                k = first + next((fn.labels[name] for i,name in fn.fixups if i==pc),k)
            records.extend(struct.pack('<5I',op,d,a,b,k & 0xffffffff))
        types.extend(bytes([ret])+bytes(fn.tags[:argc])+bytes(16-argc))
        types.extend(struct.pack('<I',len(fn.tags))+bytes(fn.tags)+b'\0')
        first += n
    counts = struct.pack('<II',len(functions),first)
    return b'KRMIR242'+counts+directory+records+b'KRMTYP42'+counts+types

def chunks(blob, mode):
    magic,version,kind,n = struct.unpack_from('<8s3I',blob)
    assert (magic,version,kind)==(b'KSMD303!',1,mode)
    cursor = 20+16*n
    result = []
    for i in range(n):
        argc,ret,offset,size = struct.unpack_from('<4I',blob,20+16*i)
        assert offset==cursor and size>0 and offset+size<=len(blob)
        result.append((argc,ret,blob[offset:offset+size]))
        cursor += size
    assert len(blob)==cursor
    return result

def build(d, name, data, flags=(), mode='cfg-native'):
    src = d/(name+('.kru' if isinstance(data,str) else '.ir'))
    if isinstance(data,str):
        src.write_text(data)
    else:
        src.write_bytes(data)
    output = d/(name+mode+('stack' if flags else ''))
    q = run([CLI,mode,src,output,*flags])
    assert q.returncode==0 and not q.stdout and not q.stderr,(name,mode,flags,q)
    return output

def observe(d, name, data, cases, abi=True, small_stack=False):
    COUNTS['valid_programs'] += 1
    audits = chunks(build(d,name,data,mode='emit-cfg-ssa').read_bytes(),2) if abi else []
    graphs = [parse_graph(a[2]) for a in audits]
    for flags in ((),('--stack-only',)):
        exe = build(d,name,data,flags)
        for inp,status,expected in cases:
            def restrict_stack():
                resource.setrlimit(resource.RLIMIT_STACK,(131072,131072))
            q = run([exe],inp,preexec_fn=restrict_stack if small_stack else None)
            assert (q.returncode,q.stdout,q.stderr)==(status,expected,b''),(name,flags,inp,q,expected)
            COUNTS['native_executions'] += 1
            COUNTS['stdout_bytes_compared'] += len(expected)
        if abi:
            audit = build(d,name,data,flags,'emit-cfg-alloc')
            for fi,(argc,ret,packet) in enumerate(chunks(audit.read_bytes(),3)):
                magic,ver,slots,budget,homes,assigned,spilled,frame,B,N=struct.unpack_from('<8s9I',packet)
                assert magic==b'KREG295!' and ver==3 and budget==(0 if flags else 8)
                assert len(packet)==44+20*(slots+1)
                bank={struct.unpack_from('<I',packet,48+i*20)[0] for i in range(slots+1)}
                assert bank<={3,5,8,9,10,13,14,15,253,254,255}
                if frame==0:assert argc<=6 and not homes and B==1 and all(op[0] not in (38,43,242) for op in graphs[fi][1])
                else:assert frame>=16 and ((frame+8*(1+len(bank & {3,5,13,14,15})))%16)==8
                for j in range(slots+1):
                    root,reg,home,begin,end=struct.unpack_from('<5I',packet,44+j*20)
                    if reg not in (8,9,10):continue
                    if reg in (8,9) and argc>=(5 if reg==8 else 6):
                        assert begin>=(12 if reg==8 else 14)
                    for pc,(op,dst,a,b,k) in enumerate(graphs[fi][1]):
                        if op==242:assert not begin<=2*pc+1<=end
                        if op==241 and ((reg==8 and k%256==4) or (reg==9 and k%256==5)):
                            assert not begin<=2*pc+2<=end
                    COUNTS['volatile_intervals_checked']+=1
                if spilled:
                    COUNTS['allocations_with_spills'] += 1
    if abi:
        for (argc,ret,_),graph in zip(audits,graphs):
            blocks,ops,phis,outs,tags,stag = graph
            assert ops[0]==(243,0,0,0,0)
            assert [(op,k) for op,d,a,b,k in ops[1:argc+1]]==[(240,i) for i in range(argc)]
            for block in blocks:
                if not block[4]:
                    continue
                staging=[]
                for pc in range(block[0],block[1]):
                    op,dst,a,b,k=ops[pc]
                    if op==241:
                        staging.append((k>>8,k&255,stag[a]))
                    elif op==242:
                        arity,rt,_=audits[k]
                        assert stag[dst]==rt
                        assert staging==[(arity,i,graphs[k][4][i]) for i in reversed(range(arity))]
                        staging=[]
                    else:
                        assert not staging
                assert not staging
            COUNTS['graphs_checked_for_dominance_and_call_types']+=1

def varied(arity, seed, ret):
    rng=random.Random(seed)
    main,callee=Packet(),Packet()
    types=[TAGS[(i+seed)%4] for i in range(arity)]
    args=[main.var(t) for t in types]
    for t in types:
        callee.var(t)
    pressure=[main.emit(43,main.var()) for _ in range(13)]
    expected=[]
    for a,t in zip(args,types):
        value=rng.getrandbits(64 if t in (2,3) else 32)
        expected.append(value)
        main.const(value,t,a)
    answer=rng.getrandbits(64 if ret in (2,3) else 32)
    for i,(t,x) in enumerate(zip(types,expected)):
        matches=callee.emit(9,callee.var(),i,callee.const(x,t))
        callee.emit(38,callee.var(),matches)
    result=callee.const(answer,ret)
    for i,t in enumerate(types):
        if t==ret:
            callee.emit(20 if t in (1,4) else 27,result,result,i)
            answer ^= expected[i]
    callee.emit(6,result)
    # Destination aliases a staged argument of the same type, when possible.
    dst=next((i for i,t in enumerate(types) if t==ret),None)
    if dst is None:
        dst=main.var(ret)
    main.emit(5,dst,1,0,arity)
    main.bytes(dst)
    mask=main.const(255)
    for r in pressure:
        byte=main.emit(19,main.var(),r,mask)
        main.emit(38,main.var(),byte)
    main.emit(6,main.const(19))
    prefix=b'\1'*arity+answer.to_bytes(8 if ret in (2,3) else 4,'little')
    cases=[(x,19,prefix+(x+b'\xff'*13)[:13]) for x in (b'',bytes(range(13)),b'\xff'*13)]
    return module([(main,0,1),(callee,arity,ret)]),cases

def reject(d,name,data):
    src=d/(name+('.kru' if isinstance(data,str) else '.ir'))
    if isinstance(data,str):
        src.write_text(data)
    else:
        src.write_bytes(data)
    for mode in MODES:
        out=d/(name+'.'+mode)
        q=run([CLI,mode,src,out])
        assert q.returncode>0 and q.stderr and not q.stdout and not os.path.lexists(out),(name,mode,q)
        COUNTS['diagnosed_rejections_without_artifact']+=1

def boundaries(d):
    main=Packet()
    main.emit(1,main.var(),imm=17)
    main.emit(5,0,1,0,1)
    main.emit(6,0)
    child=Packet()
    child.var()
    child.emit(6,0)
    raw=module([(main,0,1),(child,1,1)])
    t=raw.index(b'KRMTYP42')
    changes={'fn-count':(8,0),'noncontiguous':(32,4),'empty-func':(36,0),
             'reserved-dir':(44,1),'main-arg':(24,1),'callee-arity':(40,17),
             'target':(68+8,2),'arg-count':(68+16,0),'arg-end':(68+12,1),
             'arg-overflow':(68+12,0xffffffff),'dest':(68+4,1),'flags':(68,261),
             'private-input':(48,240),'forged-arg':(48,241),'forged-entry':(48,243),
             'tail-not-ret':(108,1),'directory-type-count':(t+8,1)}
    for name,(off,value) in changes.items():
        bad=bytearray(raw)
        struct.pack_into('<I',bad,off,value)
        reject(d,name,bad)
    for name,offset,value in [('ret-tag',t+16+23,3),('param-tag',t+16+24,3),
                              ('missing-tag',t+16+21,0),('tail-tag',t+18,4)]:
        bad=bytearray(raw);bad[offset]=value;reject(d,name,bad)
    for n in range(len(raw)):
        reject(d,'trunc'+str(n),raw[:n])
    reject(d,'trailing',raw+b'\0')
    # Signature and source span reject even when the malformed function is never called.
    main.records[1]=(1,0,0,0,19)
    child.records[0]=(6,1,0,0,0)
    reject(d,'unused-bad-function',module([(main,0,1),(child,1,1)]))
    for delta in (-1,0,1,2):
        f=Packet();v=f.var()
        f.records=[(1,v,0,0,19)]*(1022+delta)+[(6,v,0,0,0)]
        child.records=[(6,0,0,0,0)]
        raw=module([(f,0,1),(child,1,1)])
        if delta>1:reject(d,'raw-body-over',raw)
        else:observe(d,'expanded'+str(delta),raw,[(b'',19,b'')])
    # Valid changed program: swap a constant, then observe changed output.
    child.records=[(6,0,0,0,0)]
    main.records=[(1,0,0,0,211),(5,0,1,0,1),(6,0,0,0,0)]
    observe(d,'valid-mutation',module([(main,0,1),(child,1,1)]),[(b'',211,b'')])
    main.records=[(43,0,0,0,0),(8,0,0,0,3),(1,1,0,0,19),(5,0,1,1,1),(6,0,0,0,0)]
    main.var()
    reject(d,'undefined-argument-edge',module([(main,0,1),(child,1,1)]))
    main.records[1]=(8,0,0,0,len(main.records))
    reject(d,'cross-function-branch',module([(main,0,1),(child,1,1)]))

def module_limits(d):
    leaf=Packet();leaf.emit(6,leaf.const(19))
    # Validate and emit every directory entry, including uncalled definitions.
    for count in (4095,4096):
        raw=module([(leaf,0,1)]*count)
        for mode in MODES:
            out=build(d,'functions'+str(count),raw,mode=mode)
            if mode==MODES[0]:
                assert run([out]).returncode==19
            else:
                assert len(chunks(out.read_bytes(),MODES.index(mode)+1))==count
            COUNTS['module_capacity_controls']+=1
    reject(d,'functions-over',module([(leaf,0,1)]*4097))
    for size in (255,256,257,1024,1025):
        fn=Packet();fn.tags=[1]*size
        fn.emit(1,size-1,imm=19);fn.emit(6,size-1)
        raw=module([(fn,0,1),(leaf,0,1)])
        if size==1025:reject(d,'registers-over',raw)
        else:observe(d,'registers'+str(size),raw,[(b'',19,b'')])
    # Large aggregate SSA output can exceed the publication cap even when
    # every per-function SSA graph and the corresponding ELF both fit.
    fn=Packet();fn.tags=[1]*256
    fn.emit(1,0,imm=19);fn.emit(6,0)
    for _ in range(255):fn.emit(6,0)
    raw=module([(fn,0,1)]*17)
    src=d/'audit-cap.ir';src.write_bytes(raw);out=d/'audit-cap.ssa'
    q=run([CLI,'emit-cfg-ssa',src,out])
    assert q.returncode>0 and q.stderr and not out.exists()
    assert run([build(d,'audit-cap-code',raw)]).returncode==19
    COUNTS['module_capacity_controls']+=2
    fn.emit(6,0)
    reject(d,'blocks-over',module([(fn,0,1),(leaf,0,1)]))

def irreducible(d):
    # Two entries to an SCC. Each side calls a different function. The
    # iteration count, ordered byte effects and returned word expose stale PHIs.
    main=Packet();main.emit(6,main.emit(5,main.var(),1,0,0))
    f=Packet();x=f.const(0);one=f.const(1);bound=f.const(6)
    cond=f.emit(43,f.var());eq=f.var();effect=f.var()
    f.jump('b',cond)
    f.label('a');f.emit(5,effect,2,x,1);f.emit(2,x,x,one)
    f.emit(12,eq,x,bound);f.jump('exit',eq);f.jump('b')
    f.label('b');f.emit(5,effect,3,x,1);f.emit(2,x,x,one)
    f.emit(12,eq,x,bound);f.jump('exit',eq);f.jump('a')
    f.label('exit');f.emit(6,x)
    leaves=[]
    for base in (65,97):
        g=Packet();v=g.var();g.emit(2,v,v,g.const(base));g.emit(38,g.var(),v);g.emit(6,v)
        leaves.append((g,1,1))
    observe(d,'irreducible-calls',module([(main,0,1),(f,0,1),*leaves]),
            [(b'',6,b'AbCdEf'),(b'\0',6,b'aBcDeF'),(b'\1',6,b'AbCdEf')])

def exercise(d):
    for arity in range(17):
        for j,ret in enumerate(TAGS):
            raw,cases=varied(arity,303000+17*j+arity,ret)
            name=f'args{arity}-tag{ret}'
            observe(d,name,raw,cases)
            frozen=next((ROOT/'.kru-releases').glob('r302-*'))/'kru'
            older=d/(name+'.frozen')
            q=run([frozen,'wide-native',d/(name+'.ir'),older])
            assert q.returncode==0,(name,'frozen mature compile',q)
            for data,status,want in cases:
                q=run([older],data)
                assert (q.returncode,q.stdout,q.stderr)==(status,want,b''),(name,'frozen mature execution',q)
                COUNTS['frozen_R302_mature_executions']+=1
    source_cases=[
        ('fib',(ROOT/'tests/r303/recursive.kru').read_text(),[(b'',55,b'')]),
        ('mutual','fn odd(n:i32)->i32{if n==0{ret 0;}ret even(n-1);}fn even(n:i32)->i32{if n==0{ret 1;}ret odd(n-1);}fn main()->i32{ret even(100000+getc());}',[(b'\0',1,b''),(b'\1',0,b'')]),
        ('main-reentry','fn main()->i32{let x:i32=getc();if x<0{ret 7;}putc(x);ret main()+1;}',[(b'',7,b''),(b'Kru',10,b'Kru')]),
        ('trap-order','fn f(n:i32)->i32{putc(65);ret 1<<n;}fn main()->i32{let x:i32=f(getc());putc(66);ret x;}',[(b'\x02',4,b'AB'),(b'\x20',101,b'A'),(b'',101,b'A')]),
        ('loop-calls','fn f(a:i32,b:i32)->i32{putc(b);ret a*3+b;}fn main()->i32{var x:i32=2;for i in 0..7{x=f(x,i);}ret x;}',[(b'',(2*3**7+sum(i*3**(6-i) for i in range(7)))%256,bytes(range(7)))])]
    for name,source,cases in source_cases:
        observe(d,name,source,cases,small_stack=name=='mutual')
        packet=build(d,name,source,mode='emit-ir32')
        src_image=d/(name+'cfg-native')
        same=build(d,name+'-transport',packet.read_bytes())
        assert same.read_bytes()==src_image.read_bytes()
        COUNTS['source_transport_image_parities']+=1
    # The first source block may be a valid loop target without recapturing formals.
    main=Packet(); main.emit(1,main.var(),imm=9);main.emit(5,0,1,0,1);main.emit(6,0)
    f=Packet();f.var();one=f.const(1);f.emit(3,0,0,one);f.jump('out',0);f.jump('start')
    f.labels['start']=0;f.label('out');f.emit(6,0)
    observe(d,'first-source-backedge',module([(main,0,1),(f,1,1)]),[(b'',0,b'')])
    for count in (7,8,15,16):
        names=[f'a{i}' for i in range(count)]
        args=','.join(n+':i32' for n in names)
        call=','.join(['a0-1']+names[2:]+names[1:2])
        initial=[100003]+list(range(1,count))
        code=f'fn spin({args})->i32{{if a0==0{{ret a1;}}ret spin({call});}}fn main()->i32{{ret spin({",".join(map(str,initial))});}}'
        observe(d,'deep-stack-tail'+str(count),code,[(b'',1+initial[0]%(count-1),b'')],small_stack=True)
    boundaries(d)
    module_limits(d)
    irreducible(d)
    for label,src in [('float-call','fn f(x:f64)->f64{ret x;}fn main()->i32{ret f(float64(3))>float64(2);}'),
                      ('ownership','fn main()->i32{own a:buffer=buf(8);ret a[0];}'),
                      ('pair','struct P{x:i32,y:i32}fn f(x:i32)->P{ret P{x:x,y:3};}fn main()->i32{let p:=f(2);ret p.x;}')]:
        reject(d,label,src)

if __name__=='__main__':
    work=Path(tempfile.mkdtemp(prefix='kru303-calls-'))
    try:
        exercise(work)
    except BaseException:
        print('Failure inputs and artifacts retained in',work,file=sys.stderr)
        raise
    else:
        shutil.rmtree(work)
        print(json.dumps(dict(COUNTS),indent=2))
