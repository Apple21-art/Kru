#!/usr/bin/env python3
"""R259 checked SSA remap arena: native GNU-as builds and executable-level oracles.
The R259_LAYOUT_PROBE instrumentation makes an actual per-profile allocation
assertion when the legacy --ssa-lower path requests its arena. It would have
failed under R258's hard-coded 131072-node mapping in expanded profiles.
"""
from pathlib import Path
import hashlib, subprocess, tempfile

ROOT=Path(__file__).resolve().parents[2]
PROFILES=[(131072,524288,16384),(262144,1048576,32768),(524288,2097152,65536)]
FIXTURES=[('pure_mutable',5),('multiple_functions',None),('i64_scalar',44),('f64_scalar',77),
          ('branch_fallback',None),('owner_fallback',None)]

def run(*argv, timeout=90):
    return subprocess.run(list(map(str,argv)), input=b'', stdout=subprocess.PIPE,
                          stderr=subprocess.PIPE,cwd=ROOT,timeout=timeout)

def ensure(ok,context):
    if not ok: raise AssertionError(context)

def main():
    checks=0
    with tempfile.TemporaryDirectory(prefix='kru-r259-remap-') as tmp:
        t=Path(tmp)
        compiled={}
        for nodes,edges,budget in PROFILES:
            compiler=t/f'compiler-{nodes}'
            obj=t/f'compiler-{nodes}.o'
            build=run('as','--64','-I',ROOT,'--defsym','R259_LAYOUT_PROBE=1',
                      '--defsym',f'KRU_SSA_NODES={nodes}',
                      '--defsym',f'KRU_SSA_EDGES={edges}',
                      '--defsym',f'KRU_SSA_BUDGET_KIB={budget}',
                      '-o',obj,ROOT/'compiler/machine/wide179.S')
            ensure(build.returncode==0,('assembly',nodes,build.stderr[-1200:]));checks+=1
            ld=run('ld','-s','-pie','--no-dynamic-linker','--build-id=none',
                   '-z','noexecstack','-o',compiler,obj)
            ensure(ld.returncode==0,('link',nodes,ld.stderr[-1200:]));checks+=1
            for name,expected in FIXTURES:
                src=ROOT/'tests/r259/fixtures'/f'{name}.kru'
                for baseline in (False,True):
                    suffix='baseline' if baseline else 'adaptive'
                    generated=t/f'{nodes}-{name}-{suffix}.elf'
                    args=[compiler,src,generated,'--ssa-lower']
                    if baseline:args.append('--baseline')
                    p=run(*args)
                    ensure(p.returncode==0 and generated.is_file(),('compile',nodes,name,baseline,p.stderr[-1200:]));checks+=1
                    p=run(generated)
                    ensure(p.stdout==b'' and p.stderr==b'',('output',nodes,name,baseline,p));checks+=1
                    if expected is not None:
                        ensure(p.returncode==expected,('exit-code',nodes,name,baseline,p.returncode));checks+=1
                    compiled[(nodes,name,baseline)]=(hashlib.sha256(generated.read_bytes()).hexdigest(),p.returncode)
            # Deliberately forge an out-of-range SSA-node ID *after* the
            # ordinary verifier. The independent lowering audit must reject
            # before opening an executable; crashing is a failure.
            corrupt=t/f'corrupt-{nodes}'
            badobj=t/f'corrupt-{nodes}.o'
            bad_asm=run('as','--64','-I',ROOT,'--defsym','R259_BAD_NODE_TEST=1',
                        '--defsym',f'KRU_SSA_NODES={nodes}',
                        '--defsym',f'KRU_SSA_EDGES={edges}',
                        '--defsym',f'KRU_SSA_BUDGET_KIB={budget}',
                        '-o',badobj,ROOT/'compiler/machine/wide179.S')
            ensure(bad_asm.returncode==0,('bad-node assembly',nodes,bad_asm.stderr[-400:]));checks+=1
            bad_link=run('ld','-s','-pie','--no-dynamic-linker','--build-id=none',
                         '-z','noexecstack','-o',corrupt,badobj)
            ensure(bad_link.returncode==0,('bad-node link',nodes,bad_link.stderr[-400:]));checks+=1
            rejected=t/f'forged-{nodes}.elf'
            result=run(corrupt,ROOT/'tests/r259/fixtures/pure_mutable.kru',rejected,'--ssa-lower')
            ensure(result.returncode==2 and not rejected.exists(),
                   ('forged SSA-node handle not fail-closed',nodes,result.returncode,result.stderr[-400:]));checks+=1
            # Test rejection before executable publication in every profile.
            for bad in ('reject_moved_from.kru',):
                dst=t/f'bad-{nodes}.elf'
                p=run(compiler,ROOT/'tests/r259/fixtures'/bad,dst,'--ssa-lower')
                ensure(p.returncode!=0 and not dst.exists(),('invalid accepted',nodes,p.stderr[-400:]));checks+=1
        for name,_ in FIXTURES:
            for baseline in (False,True):
                vals=[compiled[(nodes,name,baseline)] for nodes,_,_ in PROFILES]
                ensure(vals[0]==vals[1]==vals[2],('profile output changed',name,baseline,vals));checks+=1
        print(f'R259 SSA REMAP PROFILES PASS: {checks} checks, '
              f'{len(PROFILES)} native compilers, {len(FIXTURES)*2} executable cases per profile')
if __name__=='__main__':main()
