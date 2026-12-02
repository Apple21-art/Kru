#!/usr/bin/env python3
"""R260 exact native local-index parity, shadow/tombstone and stress oracles."""
from pathlib import Path
import hashlib
import subprocess
import tempfile

ROOT=Path(__file__).resolve().parents[2]
NATIVE=ROOT/'kru-wide180'
CHECKS=0

def ok(value, description):
    global CHECKS
    if not value: raise AssertionError(description)
    CHECKS+=1

def run(*args, timeout=45):
    return subprocess.run([str(a) for a in args],capture_output=True,
                          input=b'',cwd=ROOT,timeout=timeout)

def program_locals(n):
    return ('fn main()->i32 {\nlet v0:i32=0;\n'
            +''.join(f'let v{i}:i32=v{i-1}+1;\n' for i in range(1,n))
            +f'ret v{n-1};\n}}\n')

def compile_exec(d,compiler,tag,src,expected,*,baseline=False):
    source=d/f'{tag}.kru';source.write_text(src)
    exe=d/f'{tag}.elf';exe.unlink(missing_ok=True)
    args=[compiler,source,exe,'--wide-native']
    if baseline:args.append('--baseline')
    p=run(*args)
    ok(p.returncode==0 and exe.is_file(),('compile',tag,p.returncode,p.stderr[-180:]))
    q=run(exe)
    ok(q.returncode==expected%256 and q.stdout==b'' and q.stderr==b'',
       ('execute',tag,q.returncode,q.stdout[-100:],q.stderr[-100:]))
    return hashlib.sha256(exe.read_bytes()).hexdigest()

def reject(d,compiler,tag,src):
    source=d/f'{tag}.kru';source.write_text(src)
    exe=d/f'{tag}.elf';exe.unlink(missing_ok=True)
    p=run(compiler,source,exe,'--wide-native')
    ok(p.returncode!=0 and not exe.exists(),('fail-open',tag,p.returncode,p.stderr[-150:]))

def fnv(s,mask):
    h=2166136261
    for c in s.encode():h=((h^c)*16777619)&0xffffffff
    return h&mask

def collide(n,mask=8191):
    coll=[];bucket=None
    for i in range(600000):
        x=f'collision_local_{i}'
        a=fnv(x,mask)
        if bucket is None:bucket=a
        if a==bucket:coll.append(x)
        if len(coll)==n:break
    ok(len(coll)==n,('could not construct colliding local names',n))
    return coll

def main():
    with tempfile.TemporaryDirectory(prefix='kru-r260-lexical-') as t:
        d=Path(t)
        for n in (1,32,63,64,65,66,127,128,256,500,512,1000,2000,3500):
            src=program_locals(n)
            a=compile_exec(d,NATIVE,f'chain-{n}',src,(n-1)%256)
            if n in (63,64,65,500,512,1000,3500):
                b=compile_exec(d,NATIVE,f'baseline-chain-{n}',src,(n-1)%256,baseline=True)
                ok(a==b,('baseline changed unrelated scalar code',n))
        # Both hash activation inside an inner block and return to the outer
        # lexical binding must work, including reusing freed local ordinals.
        for outer,inner in ((4,130),(70,130),(120,180)):
            pre=''.join(f'let a{i}:i32={i%100};\n' for i in range(outer))
            nested=''.join(f'let x{i}:i32={i%100};\n' for i in range(inner))
            source=('fn main()->i32 {\nlet anchor:i32=43;\n'+pre
                    +'{let anchor:i32=22;\n'+nested+'}\n'
                    +'let after:i32=anchor+1;\nret after;\n}\n')
            compile_exec(d,NATIVE,f'shadow-{outer}-{inner}',source,44)
        # Multiple scopes can reuse the same binding index and exact name;
        # the older shadowed binding must be restored each time.
        src='fn main()->i32 {let answer:i32=31;\n'
        for i in range(5):
            src+='{let answer:i32='+str(i+60)+';\n'+''.join(
                f'let q{i}_{j}:i32={j%25};\n' for j in range(90))+'}\n'
        src+='ret answer;\n}\n'
        compile_exec(d,NATIVE,'repeated-shadow',src,31)
        # More than 64 bindings across multiple functions must not leak names
        # from a previous function, even when their hash buckets match.
        helper='fn many()->i32 {\n'+''.join(f'let v{i}:i32={i%70};\n' for i in range(120))+'ret v119;\n}\n'
        src=helper+ 'fn main()->i32 {\n'+''.join(f'let v{i}:i32={i%60};\n' for i in range(120))+'ret many()+v119;\n}\n'
        compile_exec(d,NATIVE,'generation-reuse',src,(119%70)+(119%60))
        # The loop index uses a separate manual ws_for binding insertion;
        # losing it at scope exit must not resurrect a later/earlier one.
        for pad in (10,75,125):
            src='fn main()->i32 {let outside:i32=19;\n'+''.join(
                f'let p{i}:i32={i%40};\n' for i in range(pad))
            src+='for i in 0..3 {let inside:i32=i+1;}\nret outside;\n}\n'
            compile_exec(d,NATIVE,f'for-index-{pad}',src,19)
            bad=src.replace('ret outside;', 'ret i;')
            reject(d,NATIVE,f'for-lexical-leak-{pad}',bad)
        # FNV bucket collisions are resolved by full byte equality, not by
        # collapsing adjacent names, and all 24 bindings remain distinct.
        names=collide(24)
        a='fn main()->i32 {\n'+''.join(f'let {nm}:i32={i+50};\n' for i,nm in enumerate(names))
        a+=''.join(f'let pad{i}:i32={i};\n' for i in range(70))
        for i in (0,1,6,11,18,23):
            compile_exec(d,NATIVE,f'collision-{i}',a+f'ret {names[i]};\n}}\n',i+50)
        # Strict valid source failure must not produce a partial executable.
        invalid='fn main()->i32 {\n'+''.join(f'let v{i}:i32=1;\n' for i in range(4097))+'ret 1;\n}\n'
        reject(d,NATIVE,'local-capacity',invalid)
        reject(d,NATIVE,'same-scope-redecl','fn main()->i32 {let a:i32=1;let a:i32=2;ret a;}')
        # Simulated allocation failure uses compiler-only fault injection.
        fault_obj=d/'fault.o';fault_exe=d/'fault-compiler'
        p=run('as','--64','-I',ROOT,'--defsym','KRU_MAX_FUNCTIONS=4096',
              '--defsym','R260_FAIL_INDEX_ALLOC=1','-o',fault_obj,ROOT/'compiler/machine/wide179.S')
        ok(p.returncode==0,('fault-injection assembly',p.stderr[-150:]))
        p=run('ld','-s','-pie','--no-dynamic-linker','--build-id=none','-z','noexecstack',
              '-o',fault_exe,fault_obj)
        ok(p.returncode==0,('fault-injection link',p.stderr[-150:]))
        compile_exec(d,fault_exe,'fault-small',program_locals(12),11)
        reject(d,fault_exe,'fault-demand-local',program_locals(130))
        reject(d,fault_exe,'fault-demand-function',('fn main()->i32 {ret 1;}\n'+''.join(
            f'fn helper{i}()->i32 {{ret {i%80};}}\n' for i in range(90))))
    print(f'R260 LEXICAL INDEX PASS: {CHECKS} assertions, 3 for-loop scoping checks, '
          'shadowing, collisions, epoch reuse, demand-allocation failure')
if __name__=='__main__':main()
