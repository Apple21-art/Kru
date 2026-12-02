#!/usr/bin/env python3
"""Independent offline SSA-PHI export -> native parallel-copy lowering oracle.
Production implementations in GNU x86-64 assembly, Python used only here.
"""
from __future__ import annotations
import random
import struct
import subprocess
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
BIN = ROOT / '.kru-current'
CLI = BIN / 'kru'
LOWER = BIN / 'kru-phi-edge-lower'
SCHED = BIN / 'kru-phi-copies'
PAIR = 'struct P{x:i32,y:i32}\n'
COUNT = 0

def chk(val, msg):
    global COUNT
    COUNT += 1
    if not val:
        raise AssertionError(msg)

def run(args, data=None, timeout=15):
    return subprocess.run([str(s) for s in args], input=data, capture_output=True,
                          cwd=ROOT, timeout=timeout)

def read_edges(b):
    chk(len(b)>=16 and b[:8] == b'KSED280!', 'bad SSA manifest header')
    version,n = struct.unpack_from('<II',b,8)
    chk(version==1 and n<=4096 and len(b)==16+28*n,'manifest length/count/version')
    return [struct.unpack_from('<7I', b, 16+i*28) for i in range(n)]

def simulate(moves, ordered, label):
    ids={x for dst,src,bank in moves for x in (dst,src)}
    init={x:((x*0x9e3779b1)^0x11224499)&0xffffffff for x in ids}
    init.update({0xfffffffe:0x87654321, 0xfffffffd:0xabcd1234})
    state=dict(init)
    for dst,src,bank in ordered:
        chk(bank in (1,2) and src in state, (label,'malformed scheduled source'))
        state[dst]=state[src]
    for dst,src,bank in moves:
        chk(state[dst] == init[src],(label,'wrong parallel move',moves,ordered))

def check_pipeline(edges_b, label, require_critical=False):
    rows=read_edges(edges_b)
    chk(bool(rows),(label,'no phi records'))
    critical=set()
    groups={}
    for fn,pred,succ,split,dst,src,bank in rows:
        chk(dst>0 and src>0 and bank in (1,2),(label,'bad SSA IDs/bank'))
        chk(dst!=src,(label,'self copy not filtered'))
        key=(fn,pred,succ,split)
        groups.setdefault(key,[]).append((dst,src,bank))
        if split:
            critical.add((fn,split))
    chk(not require_critical or critical, (label,'missing critical-edge label'))
    chk(len(critical)==len({(fn,split) for fn,split in critical}),(label,'duplicate critical id'))
    for key,moves in groups.items():
        chk(len({d for d,_,_ in moves})==len(moves),(label,'duplicate SSA dest'))
    for i,r in enumerate(rows):
        key=r[:4]
        moves=groups[key]
        p=run([LOWER,str(i)],edges_b)
        chk(p.returncode==0,(label,'native lower failure',p.returncode,p.stderr))
        q=p.stdout
        chk(len(q)>=16 and q[:8] == b'KPMV279!',(label,'bad scheduled packet'))
        n=struct.unpack_from('<I',q,12)[0]
        chk(len(q)==16+12*n,(label,'bad scheduled packet count'))
        ordered=[struct.unpack_from('<III',q,16+12*j) for j in range(n)]
        canonical=b'KPHI279!'+struct.pack('<II',1,len(moves))+b''.join(struct.pack('<III',*m) for m in moves)
        direct=run([SCHED],canonical)
        chk(direct.returncode==0 and direct.stdout==q,(label,'differs from native direct scheduler'))
        simulate(moves,ordered,label)
    return len(rows),len(groups),len(critical)

def main():
    rng=random.Random(280)
    with tempfile.TemporaryDirectory(prefix='kru-r280-') as td:
        d=Path(td)
        programs=[('one-arm',PAIR+'''fn f(n:i32)->P{var a:i32=2;if n>0{a=9;}ret P{x:a,y:a+1};}
fn main()->i32{let p:=f(1);ret p.x+p.y;}''',19,True),
          ('two-arm',PAIR+'''fn f(n:i32)->P{var x:i32=5;if n<0{x=7;}else{x=17;}ret P{x:x,y:x+2};}
fn main()->i32{let p:=f(-1);ret p.x+p.y;}''',16,False),
          ('loop',PAIR+'''fn f(n:i32)->P{var a:i32=0;for i in 0..n{a=a+i;}ret P{x:a,y:3};}
fn main()->i32{let p:=f(4);ret p.x+p.y;}''',9,False),
          ('loop-call',PAIR+'''fn g(a:i32)->P{ret P{x:a+1,y:a+2};}
fn f(n:i32)->P{var a:i32=1;for i in 0..n{let p:=g(i);a=a+p.x+p.y;}ret P{x:a,y:4};}
fn main()->i32{let p:=f(5);ret p.x+p.y;}''',40,False),
          ('nested',PAIR+'''fn f(n:i32)->P{var a:i32=1;for i in 0..n{for j in 0..3{a=a+1;}}ret P{x:a,y:4};}
fn main()->i32{let p:=f(3);ret p.x+p.y;}''',14,False)]
        for i in range(55):
            n=rng.randrange(0,10)
            seed=rng.randrange(0,8)
            limit=rng.randrange(0,10)
            a=rng.randrange(1,5);b=rng.randrange(1,5)
            x=seed
            for j in range(n):x+=a if j<limit else b
            s=PAIR+f'''fn f(n:i32)->P{{var x:i32={seed};for i in 0..n{{if i<{limit}{{x=x+{a};}}else{{x=x+{b};}}}}ret P{{x:x,y:4}};}}
fn main()->i32{{let p:=f({n});ret p.x+p.y;}}'''
            programs.append((f'generated-{i}',s,x+4,False))
        stats=[]
        for label,source,expected,critical in programs:
            path=d/f'{label}.kru';path.write_text(source)
            out=d/f'{label}.elf';reference=d/f'{label}.ref.elf'
            x=run([CLI,'ssa-edge-native',path,out])
            chk(x.returncode==0,(label,'compile failed',x.stderr[-300:]))
            chk(out.is_file(),(label,'no ELF'))
            y=run([CLI,'wide-native',path,reference])
            chk(y.returncode==0 and out.read_bytes()==reference.read_bytes(),(label,'ELF changed'))
            z=run([out]);chk(z.returncode==expected%256,(label,'wrong program result',z.returncode,expected))
            stats.append(check_pipeline(x.stdout,label,require_critical=critical))
            if label in ('one-arm','loop'):
                out2=d/f'{label}.second.elf'
                p=run([CLI,'ssa-edge-native',path,out2])
                chk(p.returncode==0 and p.stdout==x.stdout,(label,'nondeterministic manifest'))
                chk(out2.read_bytes()==out.read_bytes(),(label,'nondeterministic ELF'))
        # No output is written on failed compiles, or on output-file collisions.
        invalid=d/'invalid.kru';invalid.write_text(PAIR+'fn main()->i32{let x:invalid=0;ret 1;}')
        bad=d/'bad.elf'
        p=run([CLI,'ssa-edge-native',invalid,bad])
        chk(p.returncode!=0 and not p.stdout and not bad.exists(),'invalid source produced partial output')
        p=run([CLI,'ssa-edge-native',path,out])
        chk(p.returncode!=0 and not p.stdout,'existing output produced stdout')
        # Native malformed edge manifests must fail without partial output.
        good=run([CLI,'ssa-edge-native',d/'one-arm.kru',d/'one-arm.third.elf']).stdout
        def reject(data,arg='0'):
            q=run([LOWER,arg],data)
            chk(q.returncode==64 and not q.stdout,('malformed edge manifest accepted',q.returncode,q.stdout[:32]))
        reject(b'');reject(good[:15]);reject(good[:-1]);reject(good+b'x');reject(b'KSED279!'+good[8:])
        reject(good[:8]+struct.pack('<II',2,struct.unpack_from('<I',good,12)[0])+good[16:])
        reject(good,'-1');reject(good,'4.0');reject(good,'4096');reject(good,'')
        forged=bytearray(good);struct.pack_into('<I',forged,16+24,3);reject(bytes(forged))
        forged=bytearray(good);struct.pack_into('<I',forged,16+16,0);reject(bytes(forged))
        forged=bytearray(good);struct.pack_into('<I',forged,12,4097);reject(bytes(forged))
        # Protocol stress independent of source-frontend's narrower vreg cap:
        # 4,096-copy PHI cycle with u32 storage IDs must remain lossless.
        large=[(1,100,101,9,100000+i,100000+(i+1)%4096,1) for i in range(4096)]
        stress=b'KSED280!'+struct.pack('<II',1,len(large))+b''.join(struct.pack('<7I',*r) for r in large)
        p=run([LOWER,'4095'],stress,timeout=12)
        chk(p.returncode==0,('max-bound native edge schedule failed',p.stderr[-200:]))
        direct=run([SCHED],b'KPHI279!'+struct.pack('<II',1,len(large))+
                   b''.join(struct.pack('<III',*r[4:]) for r in large),timeout=12)
        chk(direct.returncode==0 and p.stdout==direct.stdout,'max-bound scheduler mismatch')
        out_count=struct.unpack_from('<I',p.stdout,12)[0]
        chk(4096<out_count<=8192,'cycle scratch insertion missing')
        scheduled=[struct.unpack_from('<III',p.stdout,16+12*j) for j in range(out_count)]
        simulate([r[4:] for r in large],scheduled,'4,096-copy-u32-cycle')
        # A malformed nonselected edge must not bypass whole-manifest validation.
        broken=bytearray(stress)
        struct.pack_into('<I',broken,16+28*3999+24,3)
        reject(bytes(broken))
        # R281: require the correct f64 primary-return result as well as
        # verifying the native XMM SSA bank; old R280 expected an observed
        # miscompile (exit 7) and that expectation is now superseded.
        source="""struct P{x:f64,y:i32}
fn f(n:i32)->P{var d:f64=float64(4);if n>0{d=float64(8);}ret P{x:d,y:7};}
fn main()->i32{let p:=f(2);ret p.y+(p.x==float64(8));}"""
        badsrc=d/'f64_known_bug.kru';badsrc.write_text(source)
        f64exe=d/'f64_known_bug.elf';f64ref=d/'f64_known_bug.ref.elf'
        out=run([CLI,'ssa-edge-native',badsrc,f64exe]);chk(out.returncode==0,'f64 edge compile')
        ref=run([CLI,'wide-native',badsrc,f64ref]);chk(ref.returncode==0 and f64exe.read_bytes()==f64ref.read_bytes(),'f64 diff')
        f64rows=read_edges(out.stdout)
        chk(any(r[6]==2 for r in f64rows),'f64 PHI not assigned XMM bank')
        actual=run([f64exe]).returncode
        chk(actual==8,'f64 primary call return was truncated or join miscompiled')
        print('R281 semantic oracle: primary f64 pair return across branch correctly computes 8')
        print(f'R280 SSA-native PHI export -> native edge scheduler: {COUNT} checks passed; '
              f'{sum(x[0] for x in stats)} edge copies in {sum(x[1] for x in stats)} groups; '
              f'{sum(x[2] for x in stats)} critical-edge groups')

if __name__=='__main__':main()
