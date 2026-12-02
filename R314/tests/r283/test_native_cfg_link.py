#!/usr/bin/env python3
"""Offline execution oracle for R283's NATIVE two-edge Machine-CFG linker.

No Python code is used in the production compiler/linker; this suite creates
independent oracle states, executes native-produced ELF binaries, and confirms
branch redirects, PHI edge semantics, full 64-bit slot transport, malformed
input rejection, and real SSA provenance from Kru compilation.
"""
from __future__ import annotations
import os, random, struct, subprocess, sys, tempfile
from pathlib import Path

ROOT=Path(__file__).resolve().parents[2]
LINK=Path(sys.argv[1]).resolve() if len(sys.argv)>1 else ROOT/'.kru-current/kru-phi-cfg-link'
MACHINE=ROOT/'.kru-current/kru-phi-machine'
CLI=ROOT/'.kru-current/kru'
checks=0

def check(ok,why):
    global checks
    checks+=1
    if not ok: raise AssertionError(why)

def run(args,blob=None,timeout=15):
    return subprocess.run([str(a) for a in args],input=blob,capture_output=True,timeout=timeout)

def edgepacket(rows,ix):
    raw=b'KSED280!'+struct.pack('<II',1,len(rows))+b''.join(struct.pack('<7I',*r) for r in rows)
    p=run((MACHINE,ix),raw)
    check(p.returncode==0,('machine rejected valid PHIs',ix,p.returncode))
    return p.stdout

def parse(p):
    check(p[:8]==b'KMCF282!','wrong R282 packet')
    version,fn,pred,succ,split,kind,n,m,frame,c=struct.unpack_from('<10I',p,8)
    layout=[struct.unpack_from('<II',p,48+i*8) for i in range(n)]
    return dict(fn=fn,pred=pred,succ=succ,split=split,layout=layout,n=n,m=m,frame=frame,c=c)

def bundle(a,b,values,cond,observe):
    return (b'KCFG283!'+struct.pack('<6I',1,cond,observe,len(values),len(a),len(b))+
            struct.pack('<%dQ'%len(values),*values)+a+b)

def elf_execute(elf,td):
    dst=Path(td)/'result.elf'
    dst.write_bytes(elf)
    dst.chmod(0o700)
    p=run([dst],timeout=10)
    check(p.returncode==0,('linked ELF failed',p.returncode,p.stderr[:80]))
    check(len(p.stdout)==8,('bad stdout size',len(p.stdout)))
    return struct.unpack('<Q',p.stdout)[0]

def oracle(rows,true_index,false_index,tag,td,full=False):
    a=edgepacket(rows,true_index); b=edgepacket(rows,false_index)
    la=parse(a); lb=parse(b)
    check(la['layout']==lb['layout'],('layout changed across edges',tag))
    ids={v:i+1 for i,(v,bank) in enumerate(la['layout'])}
    choices=[]
    for index in (true_index,false_index):
        target=rows[index]
        group=[r for r in rows if r[:4]==target[:4]]
        choices.append(group)
    check(choices[0] and choices[1],('empty branch',tag))
    observed_dest=choices[0][0][4]
    check(any(r[4]==observed_dest for r in choices[1]),('not a common PHI',tag))
    slot=ids[observed_dest]
    rng=random.Random(0xB283+len(rows))
    for selected in (0,1):
        initial=[rng.getrandbits(64) for _ in la['layout']]
        # Choose a condition cell not used as the destination under observation;
        # its original value must be read before the PHI transfer.
        cond=ids[choices[0][0][5]]
        initial[cond-1]=selected
        group=choices[0] if selected else choices[1]
        src=next(r[5] for r in group if r[4]==observed_dest)
        expected=initial[ids[src]-1]
        packet=bundle(a,b,initial,cond,slot)
        linked=run((LINK,),packet)
        check(linked.returncode==0,('valid cfg rejected',tag,linked.returncode,linked.stderr))
        check(linked.stdout[:4]==b'\x7fELF',('not an ELF',tag))
        check(struct.unpack_from('<Q',linked.stdout,24)[0]==0x401000,'bad entrypoint')
        check(struct.unpack_from('<I',linked.stdout,68)[0]==5,'non-RX code segment')
        check(struct.unpack_from('<I',linked.stdout,120)[0]==0x6474e551 and struct.unpack_from('<I',linked.stdout,124)[0]==6,'stack must be NX')
        result=elf_execute(linked.stdout,td)
        check(result==expected,('wrong SSA predecessor',tag,selected,hex(result),hex(expected)))
        if full:
            # Deterministic repeated linking, without including timestamps or
            # dynamic relocation metadata in the actual ELF.
            again=run((LINK,),packet)
            check(again.returncode==0 and linked.stdout==again.stdout,'nondeterministic ELF')
    return a,b

def reject(data,why,argv=()):
    p=run((LINK,*argv),data)
    check(p.returncode==64 and not p.stdout,(why,p.returncode,len(p.stdout)))

def main():
    r=random.Random(283)
    with tempfile.TemporaryDirectory(prefix='kru_r283_') as td:
        basic=[(5,10,30,113,100,200,1),(5,11,30,0,100,201,1)]
        a,b=oracle(basic,0,1,'basic-critical',td,True)
        n=parse(a)['n']; values=[r.getrandbits(64) for _ in range(n)]
        raw=bundle(a,b,values,1,1)
        reject(b'','empty')
        reject(raw[:31],'truncated header')
        reject(raw[:-1],'truncated packet')
        reject(raw+b'x','extra byte')
        reject(b'KCFG284!'+raw[8:],'wrong input magic')
        reject(raw[:8]+struct.pack('<I',2)+raw[12:],'bad version')
        reject(raw[:12]+struct.pack('<I',0)+raw[16:],'zero condition slot')
        reject(raw[:16]+struct.pack('<I',n+1)+raw[20:],'bad observed slot')
        reject(raw[:20]+struct.pack('<I',n+1)+raw[24:],'wrong slot count')
        reject(raw[:24]+struct.pack('<I',len(a)+1)+raw[28:],'wrong true length')
        reject(raw,'unexpected CLI argument',('--unexpected',))
        # Bytewise malformed machine code cannot enter an executable. Check
        # both the body and trailer, not only protocol header metadata.
        payload_start=32+8*n
        for which,p in (('true',a),('false',b)):
            start=payload_start+(len(a) if which=='false' else 0)
            body_start=start+48+8*n+12*parse(p)['m']
            for idx in (0,1,2,3,parse(p)['c']-6,parse(p)['c']-1):
                if idx>=parse(p)['c']:continue
                corrupted=bytearray(raw)
                corrupted[body_start+idx]^=0x80
                reject(bytes(corrupted),f'{which} opcode corruption at {idx}')
        # Layout/type/function/successor/copy-plan mismatches must fail before
        # the first stdout byte, even when either individual R282 packet looks
        # otherwise well formed.
        offset_b=payload_start+len(a)
        for delta,val in ((12,6),(16,10),(20,33),(40,128)):
            bad=bytearray(raw);struct.pack_into('<I',bad,offset_b+delta,val)
            reject(bytes(bad),f'CFG mismatch at header {delta}')
        for i in range(100):
            bad=bytearray(raw)
            pos=r.randrange(len(raw))
            bad[pos]^=(1<<r.randrange(8))
            # Some mutations only change initial values and remain valid;
            # only corruption of structural/code regions is guaranteed invalid.
            if pos>=payload_start:
                p=run((LINK,),bytes(bad))
                check(p.returncode in (0,64) and (p.returncode==0 or not p.stdout),
                      ('corruption produced crash/partial output',i,pos,p.returncode))
        # Independent randomized true/false predecessor, GPR and XMM banks,
        # cycles, shared sources, and full 32-bit SSA value identities.
        for t in range(120):
            c=r.randrange(1,32)
            dst=r.sample(range(1000,0xfffffffc),c)
            banks=[r.choice((1,2)) for _ in dst]
            rows=[]
            for edge,pred,split in ((0,23,113),(1,25,0)):
                for j,d in enumerate(dst):
                    choices=[dst[k] for k in range(c) if banks[k]==banks[j] and k!=j]
                    src=r.choice(choices) if choices and r.randrange(4)!=0 else r.randrange(1,999)
                    rows.append((7,pred,45,split,d,src,banks[j]))
            # external source IDs may coincide across the two edges, but
            # never overlap with destinations; assign consistent bank globally.
            existing={}
            valid=[]
            for row in rows:
                fn,pred,succ,split,d,src,bank=row
                if src in existing and existing[src]!=bank:
                    src=90000000+len(existing)*4+bank
                existing[src]=bank
                valid.append((fn,pred,succ,split,d,src,bank))
            rows=valid
            oracle(rows,0,c,f'random-{t}',td,full=(t%40==0))
        # Actual Kru sources, including a critical edge, loop-backedge and
        # an f64 result in an XMM-class PHI.
        examples=[
          ('critical','''struct P{x:i32,y:i32}\nfn f(n:i32)->P{var a:i32=2;if(n>0){a=9;}ret P{x:a,y:a+1};}\nfn main()->i32{let p:=f(1);ret p.x+p.y;}'''),
          ('loop','''struct P{x:i32,y:i32}\nfn f(n:i32)->P{var a:i32=0;for i in 0..n{a=a+i;}ret P{x:a,y:3};}\nfn main()->i32{let p:=f(4);ret p.x+p.y;}'''),
          ('float','''struct P{x:f64,y:i32}\nfn f(n:i32)->P{var d:f64=float64(4);if n>0{d=float64(8);}ret P{x:d,y:7};}\nfn main()->i32{let p:=f(2);ret p.y+(p.x==float64(8));}''')
        ]
        for name,src in examples:
            srcfile=Path(td)/(name+'.kru');srcfile.write_text(src)
            o=run((CLI,'ssa-edge-native',srcfile,Path(td)/(name+'.elf')))
            check(o.returncode==0,('source compilation failed',name))
            k=o.stdout;n=struct.unpack_from('<I',k,12)[0]
            rows=[struct.unpack_from('<7I',k,16+28*i) for i in range(n)]
            found=None
            for i,row in enumerate(rows):
                for j,other in enumerate(rows):
                    if row[0]==other[0] and row[2]==other[2] and row[1]!=other[1] and row[4]==other[4]:
                        found=(i,j);break
                if found:break
            check(found is not None,('no valid PHI sibling edges',name))
            oracle(rows,*found,f'actual-Kru-{name}',td,True)
        # 4,096-record stress: each edge has 2,048 parallel copies; true is a
        # identity of the same original IDs and final successor.
        dst=[500000+i for i in range(2048)]
        rows=[(9,100,103,113,d,dst[(i+1)%len(dst)],1) for i,d in enumerate(dst)]
        rows += [(9,102,103,0,d,800000+i,1) for i,d in enumerate(dst)]
        oracle(rows,0,2048,'full-size-cycle',td)
    print(f'R283 native CFG-link + executed ELF oracle: {checks:,} assertions passed')

if __name__=='__main__': main()
