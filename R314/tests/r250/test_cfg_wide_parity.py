#!/usr/bin/env python3
"""R250: actual source -> verified SSA -> wide ELF CFG parity, plus raw IR rejects.
Uses the R249 ordinary compiler as a behavior oracle. Host Python is test-only.
"""
from pathlib import Path
import random, struct, subprocess, tempfile, time
ROOT=Path(__file__).resolve().parents[2]
KRU=ROOT/'kru'

def cmd(*args,timeout=20):
    return subprocess.run([str(x) for x in args],capture_output=True,timeout=timeout,cwd=ROOT)

def check_source(directory,name,src):
    a=directory/(name+'.kru'); a.write_text(src)
    ordinary=directory/(name+'.legacy.elf');wide=directory/(name+'.wide.elf')
    p=cmd(KRU,'build',a,ordinary)
    assert p.returncode==0,(name,'legacy',p.stderr.decode(errors='replace'))
    p=cmd(KRU,'ssa-wide-native',a,wide)
    assert p.returncode==0,(name,'ssa wide',p.stderr.decode(errors='replace'))
    q=cmd(ordinary);r=cmd(wide)
    assert q.returncode==r.returncode,(name,q.returncode,r.returncode,src)
    assert q.stdout==r.stdout,(name,'stdout mismatch')
    return ordinary.stat().st_size,wide.stat().st_size

# Binary KRMIR242 packet helper.
def rec(op,dst=0,a=0,b=0,imm=0):
    return struct.pack('<BBHIIII',op,0,0,dst,a,b,imm)
def packet(records,tags):
    n=len(records)
    return (b'KRMIR242'+struct.pack('<II',1,n)+struct.pack('<IIII',0,n,0,0)+
            b''.join(records)+b'KRMTYP42'+struct.pack('<II',1,n)+
            bytes([1])+bytes(16)+struct.pack('<I',len(tags))+bytes(tags)+b'\0')

def rejection(d,name,data):
    inp=d/(name+'.krir32');out=d/(name+'.elf');inp.write_bytes(data)
    p=cmd(KRU,'wide-native',inp,out)
    assert p.returncode!=0 and not out.exists(),(name,'unsafe packet accepted',p.stderr)

def main():
    rng=random.Random(250102)
    count=0;size=[]
    with tempfile.TemporaryDirectory(prefix='kru-r250-') as t:
        d=Path(t)
        samples=[]
        for i in range(45):
            a=rng.randrange(0,40);b=rng.randrange(0,40);n=rng.randrange(-20,21)
            samples.append((f'merge-{i}',f'''fn score(n:i32)->i32 {{
 var x:i32={a};
 if n < 0 {{x={b};}} else {{x={a+1};}}
 ret x;
}}
fn main()->i32 {{ret score({n});}}
'''))
        for i in range(35):
            n=rng.randrange(0,50)
            samples.append((f'loop-{i}',f'''fn sum(n:i32)->i32 {{
 var s:i32=0;
 for i in 0..n {{ s=s+i; }}
 ret s;
}}
fn main()->i32 {{ret sum({n});}}
'''))
        for i in range(35):
            x=rng.randrange(-40,40);y=rng.randrange(-40,40)
            samples.append((f'signed-{i}',f'''fn lt(x:i64,y:i64)->i32 {{
 if x<y {{ret 12;}}
 ret 20;
}}
fn main()->i32 {{ret lt({x},{y});}}
'''))
        for i in range(35):
            n=rng.randrange(-40,40)
            samples.append((f'nested-{i}',f'''fn f(n:i32)->i32 {{
 var x:i32=5;
 if n<0 {{if n < -10 {{x=11;}} else {{x=13;}}}}
 else {{if n<15 {{x=17;}} else {{x=19;}}}}
 ret x;
}}
fn main()->i32 {{ret f({n});}}
'''))
        for name,src in samples:
            size.append(check_source(d,name,src));count+=1
        # Many live joins must remain correct across larger CFGs, too.
        # These are intentionally much more than the focused one-join examples.
        for k in (25,100,300):
            source=('fn f(n:i32)->i32 {var x:i32=0;\n'+
                    ''.join(f'if n < {i} {{x=x+1;}} else {{x=x+2;}}\n' for i in range(k))+
                    'ret x;}\nfn main()->i32 {ret f(3); }\n')
            size.append(check_source(d,f'many-joins-{k}',source));count+=1
        # Invalid raw packet: one path reaches the return without defining v1.
        # rec0: const cond v0, rec1: BRZ v0 -> rec3; rec2: const v1;
        # rec3: RET v1 (reachable from branch without a definition).
        rejection(d,'uninitialized-branch',packet([
            rec(1,0,imm=0),rec(8,a=0,imm=3),rec(1,1,imm=12),rec(6,1)], [1,1]))
        count+=1
        # Illegal unconditional jump over initializer before return.
        rejection(d,'uninitialized-jump',packet([
            rec(7,imm=2),rec(1,0,imm=123),rec(6,0)], [1]))
        count+=1
        print(f'R250 CFG/WIDE PARITY PASS: {count} groups ({len(samples)} randomized source programs, 3 CFG stress programs, 2 fail-closed packets)')
        print('Generated ELF sizes sample:',size[:4])

if __name__=='__main__':main()
