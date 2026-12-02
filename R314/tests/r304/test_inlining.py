"""Check cloned scalar words, actual emitted call edges, and retained fallback bodies."""
from collections import Counter
from pathlib import Path
import json
import os
import random
import re
import shutil
import struct
import sys
import tempfile

ROOT=Path(__file__).resolve().parents[2]
sys.path.insert(0,str(ROOT/'tests/r303'))
from test_calls import CLI, MODES, Packet, chunks, module, parse_graph, run
from test_external_abi import probe_compiler

OLD=next((ROOT/'.kru-releases').glob('r303-*'))/'kru'
COUNTS=Counter()
BINARY={1:(2,3,4,9,14,12,19,20,21,22,23,41),4:(2,3,4,9,14,37,19,20,21,22,23,41),
        2:(2,3,4,9,14,24,26,27,28,29,30,34),3:(2,3,4,9,14,33,26,27,28,29,30,34)}
SHIFTS=(22,23,41,29,30,34)
COMPARE=(9,14,12,24,33,37)

def checked(args, data=b''):
    q=run(args,data)
    assert q.returncode==0 and not q.stderr,(args,q.returncode,q.stderr)
    return q.stdout

def calculations(op,x,y,bits):
    mask=(1<<bits)-1
    signed=lambda v: v-(1<<bits) if v>>(bits-1) else v
    if op==2:z=x+y
    elif op==3:z=x-y
    elif op==4:z=x*y
    elif op in (9,14):z=int(x==y)
    elif op in (12,24):z=int(signed(x)<signed(y))
    elif op in (33,37):z=int(x<y)
    elif op in (19,26):z=x&y
    elif op in (20,27):z=x^y
    elif op in (21,28):z=x|y
    elif op in SHIFTS:
        if y>=bits:return None
        if op in (22,29):z=x<<y
        elif op in (23,30):z=signed(x)>>y
        else:z=x>>y
    else:raise ValueError(op)
    return z&mask

def binary_case(tag,op,x,y,pressure=0):
    bits=64 if tag in (2,3) else 32
    rt=1 if op in COMPARE else tag
    output_bits=32 if rt in (1,4) else 64
    main=Packet();f=Packet()
    a=main.var(tag);b=main.var(tag);main.const(x,tag,a);main.const(y,tag,b)
    # Write back into the caller's input whenever the types match.
    dst=a if rt==tag else main.const(0,rt)
    count=main.emit(43,main.var())
    saved=[main.emit(43,main.var()) for _ in range(pressure)]
    i=main.const(0);one=main.const(1);cond=main.var()
    main.label('head');main.emit(12,cond,i,count);main.jump('done',cond)
    main.emit(5,dst,1,a,2);main.emit(2,i,i,one);main.jump('head')
    main.label('done');main.bytes(dst)
    for v in saved:
        byte=main.emit(19,main.var(),v,main.const(255));main.emit(38,main.var(),byte)
    main.emit(6,main.const(19))
    f.var(tag);f.var(tag)
    tmp=f.var(rt);f.emit(op,tmp,0,1)
    # Mutate a formal after its use. This may not mutate the caller's b.
    f.emit(11,1,0);f.emit(6,tmp)
    raw=module([(main,0,1),(f,2,rt)])
    cases=[]
    for n in (0,1,3,9):
        value=x if rt==tag else 0;lhs=x
        for _ in range(n):
            value=calculations(op,lhs,y,bits)
            if value is None:break
            if rt==tag:lhs=value
        inp=bytes([n])+bytes((53*j+129)%256 for j in range(pressure))
        cases.append((inp,101,b'') if value is None else (inp,19,value.to_bytes(output_bits//8,'little')+inp[1:]))
    return raw,cases

def inspect_source(d,source,new_calls,old_calls):
    """Compare reachable SSA call counts against independent fixture expectations."""
    for name,tool,want in [('new',CLI,new_calls),('old',OLD,old_calls)]:
        out=d/(name+'.graph')
        checked([tool,'emit-cfg-ssa',source,out])
        graphs=[parse_graph(packet) for _,_,packet in chunks(out.read_bytes(),2)]
        counts=[sum(op[0]==242 for b in graph[0] if b[4] for op in graph[1][b[0]:b[1]]) for graph in graphs]
        assert counts==want,(source,name,counts,want)
        COUNTS['module_graphs']+=1

def profile(d,src,probe,exe,flags):
    mapped=d/('mapped'+str(len(flags)))
    buf=checked([probe,src,mapped,'--cfg-native',*flags])
    assert mapped.read_bytes()==exe.read_bytes()
    rows=list(struct.iter_unpack('<II',buf))
    assert rows and rows[-1][0]+rows[-1][1]==exe.stat().st_size
    assert all(o+s==rows[i+1][0] for i,(o,s) in enumerate(rows[:-1]))
    COUNTS['byte_identical_profile_images']+=1
    return rows

def check_case(d,name,raw,cases,calls,old_calls,sizes,probe,edge_targets=None):
    folder=d/name;folder.mkdir()
    src=folder/('source.kru' if isinstance(raw,str) else 'source.ir')
    if isinstance(raw,str):src.write_text(raw)
    else:src.write_bytes(raw)
    inspect_source(folder,src,calls,old_calls)
    for version,tool,flags in [('current',CLI,[]),('stack',CLI,['--stack-only']),('frozen',OLD,[])]:
        exe=folder/(version+'.elf');checked([tool,'cfg-native',src,exe,*flags])
        if tool==CLI and sizes is not None:
            rows=profile(folder,src,probe,exe,flags)
            assert [bool(s) for o,s in rows]==sizes,(name,rows,sizes)
            if edge_targets is not None:
                whole=exe.read_bytes()
                for caller,callee,expected in edge_targets:
                    start,size=rows[caller];target,kept=rows[callee];assert kept>0
                    part=folder/'body';part.write_bytes(whole[start:start+size])
                    lines=checked(['objdump','-D','-b','binary','-m','i386:x86-64','--adjust-vma='+str(start),part]).decode().splitlines()
                    edges=sum(bool(re.search(r'\b(call|jmp)\s+0x'+format(target,'x')+r'$',line)) for line in lines)
                    assert edges==expected,(name,caller,callee,expected,edges)
                    COUNTS['disassembled_target_checks']+=1
        for data,status,want in cases:
            q=run([exe],data)
            assert (q.returncode,q.stdout,q.stderr)==(status,want,b''),(name,version,data.hex(),q.returncode,q.stdout.hex(),q.stderr,want.hex())
            COUNTS[version+'_executions']+=1
            COUNTS['expected_stdout_bytes']+=len(want)
    COUNTS['valid_fixtures']+=1
    return folder

def repeated(calls=1,leaf_records=3,vregs=None,baseline_n=None):
    main=Packet();a=main.const(7);one=main.const(1);i=main.const(0);lim=main.const(2);cond=main.var()
    if vregs:
        while len(main.tags)<vregs:main.var()
    main.label('head');main.emit(12,cond,i,lim);main.jump('exit',cond)
    for _ in range(calls):main.emit(5,a,1,a,1)
    main.emit(2,i,i,one);main.jump('head')
    main.label('exit')
    if baseline_n:
        # One ENTRY. Each one-argument call expands from one to two records.
        while 1+len(main.records)+calls+1<baseline_n:main.emit(11,a,a)
    main.emit(6,a)
    f=Packet();f.var()
    # add 1, then copy through a chain sharing two vregs.
    f.const(1);f.emit(2,0,0,1)
    while len(f.records)+1<leaf_records:f.emit(11,0,0)
    f.emit(6,0)
    return module([(main,0,1),(f,1,1)])

def special_cases(d,probe):
    # Different entries into the same SCC; residual calls outside it. The
    # second function precedes its caller, the third follows it. I/O helpers
    # use cross-function rel32 relocations even after removing a middle body.
    main=Packet();n=main.emit(43,main.var());one=main.const(1)
    main.emit(5,n,2,n,1);main.emit(5,n,3,n,1);main.emit(6,n)
    removed=Packet();removed.var()
    for ch in b'ABC':removed.emit(38,removed.var(),removed.const(ch))
    removed.emit(6,0)
    middle=Packet();x=middle.var();i=middle.const(0);lim=middle.const(3);one=middle.const(1);c=middle.var()
    middle.jump('right',x)
    middle.label('left');middle.emit(5,x,1,x,1);middle.emit(5,x,3,x,1);middle.emit(2,i,i,one)
    middle.emit(12,c,i,lim);middle.jump('out',c);middle.jump('right')
    middle.label('right');middle.emit(5,x,1,x,1);middle.emit(5,x,3,x,1);middle.emit(2,i,i,one)
    middle.emit(12,c,i,lim);middle.jump('out',c);middle.jump('left')
    middle.label('out');middle.emit(6,x)
    keep=Packet();keep.var();keep.emit(2,0,0,keep.const(1));keep.emit(6,0)
    check_case(d,'irreducible_and_compaction',module([(main,0,1),(removed,1,1),(middle,1,1),(keep,1,1)]),
               [(bytes([n]),(n+4)%256,b'ABC'*3) for n in (0,1,252)],
               [2,0,0,0],[2,0,4,0],[True,False,True,True],probe,[(0,2,1),(0,3,1),(2,3,0)])
    # Byte reads and writes are repeated at the original dynamic location.
    m=Packet();iterations=m.emit(43,m.var());i=m.const(0);one=m.const(1);cond=m.var();r=m.const(19)
    m.label('h');m.emit(12,cond,i,iterations);m.jump('done',cond);m.emit(5,r,1,0,0);m.emit(2,i,i,one);m.jump('h');m.label('done');m.emit(6,r)
    f=Packet()
    for _ in range(3):
        x=f.emit(43,f.var());f.emit(38,f.var(),x)
    f.emit(6,f.const(19))
    check_case(d,'io',module([(m,0,1),(f,0,1)]),[(b'\0',19,b''),(b'\2abcdef',19,b'abcdef'),(b'\2abcd',101,b'abcd')],[0,0],[1,0],[True,False],probe)
    # Large or multi-block or nested callees retain ordinary calls.
    check_case(d,'leaf_max',repeated(leaf_records=24),[(b'',9,b'')],[0,0],[1,0],[True,False],probe)
    check_case(d,'leaf_over',repeated(leaf_records=25),[(b'',9,b'')],[1,0],[1,0],[True,True],probe,[(0,1,1)])
    for n,remain in [(254,0),(255,1),(256,1)]:
        check_case(d,'vreg'+str(n),repeated(vregs=n),[(b'',9,b'')],[remain,0],[1,0],[True,bool(remain)],probe)
    for n,remain in [(1022,0),(1023,1),(1024,1)]:
        check_case(d,'records'+str(n),repeated(baseline_n=n),[(b'',9,b'')],[remain,0],[1,0],[True,bool(remain)],probe)
    for num,remain in [(3,0),(4,1)]:
        check_case(d,'growth'+str(num),repeated(calls=num,leaf_records=22),[(b'',7+num*2,b'')],[remain,0],[num,0],[True,bool(remain)],probe)
    no_loop='fn f(x:i32)->i32{ret x+1;}fn main()->i32{ret f(8);}'
    check_case(d,'cold',no_loop,[(b'',9,b'')],[1,0],[1,0],[True,True],probe,[(0,1,1)])
    branch='fn f(x:i32)->i32{if x<7{ret x+2;}ret x+1;}fn main()->i32{var x:i32=0;for i in 0..5{x=f(x);}ret x;}'
    check_case(d,'nonleaf_cfg',branch,[(b'',9,b'')],[1,0],[1,0],[True,True],probe)
    nested='fn g(x:i32)->i32{ret x+2;}fn f(x:i32)->i32{ret g(x);}fn main()->i32{var x:i32=0;for i in 0..5{x=f(x);}ret x;}'
    # Function directory is main, then g, then f on the source route.
    check_case(d,'nested',nested,[(b'',10,b'')],[1,0,1],[1,0,1],[True,True,True],probe)

def invalid(d):
    good=repeated()
    # Modify the callee body, including late, uncalled and unused semantics.
    last=struct.unpack_from('<I',good,12)[0]-3
    start=16+32+20*last
    cases={}
    for name,pc,field,v in [('bad-dst',0,4,0xffffffff),('bad-left',1,8,0xffffffff),
                 ('bad-right',1,12,0xffffffff),('forged-entry',1,0,243),('reserved',1,0,258),
                 ('bad-imm',1,16,1),('ret-src',2,4,2),('ret-extra',2,8,1)]:
        raw=bytearray(good);struct.pack_into('<I',raw,start+20*pc+field,v);cases[name]=raw
    # Destination in range but original callee reads an uninitialized local.
    raw=bytearray(good);struct.pack_into('<I',raw,start+4,0);cases['undef-local']=raw
    for name,raw in cases.items():
        src=d/(name+'.ir');src.write_bytes(raw)
        for mode in MODES:
            out=d/(name+mode);q=run([CLI,mode,src,out])
            assert q.returncode>0 and q.stderr and not q.stdout and not os.path.lexists(out),(name,mode,q)
            COUNTS['diagnosed_rejections_without_output']+=1

def main(d):
    probe=probe_compiler(d)
    rng=random.Random(304)
    for tag,ops in BINARY.items():
        bits=64 if tag in (2,3) else 32
        for op in ops:
            ys=(0,1,bits-1,bits,bits+1) if op in SHIFTS else (0,(1<<bits)-1,rng.getrandbits(bits))
            for j,y in enumerate(ys):
                x=[(1<<bits)-1,1<<(bits-1),rng.getrandbits(bits)][j%3]
                raw,cases=binary_case(tag,op,x,y,pressure=(11 if j==1 else 0))
                check_case(d,f't{tag}_op{op}_{j}',raw,cases,[0,0],[1,0],[True,False],probe)
    special_cases(d,probe)
    invalid(d)
    print(json.dumps(dict(COUNTS),indent=2))

if __name__=='__main__':
    directory=Path(tempfile.mkdtemp(prefix='kru304-inline-'))
    try:main(directory)
    except BaseException:
        print('Failure inputs retained in',directory,file=sys.stderr);raise
    else:shutil.rmtree(directory)
