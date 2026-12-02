#!/usr/bin/env python3
"""Development-time differential verification for native R91 SSA CSE.
No host compiler is used to compile Kru programs; Python drives tests only.
"""
import argparse, importlib.util, json, random, struct, subprocess, tempfile
from pathlib import Path
ROOT=Path(__file__).resolve().parents[2]
P=argparse.ArgumentParser()
P.add_argument('--stage',default=str(ROOT/'compiler/prebuilt/kru-ssa37.elf'))
P.add_argument('--report',default=str(ROOT/'docs/verification/r91/cse-oracle.json'))
a=P.parse_args()
spec=importlib.util.spec_from_file_location('r84',ROOT/'tests/r84/arena_oracle.py')
r84=importlib.util.module_from_spec(spec);spec.loader.exec_module(r84)

def invoke(data,*flags,ok=True):
    p=subprocess.run([a.stage,*flags],input=data,capture_output=True,timeout=12)
    assert (p.returncode==0)==ok,(flags,p.returncode,p.stderr[:150])
    if not ok:assert not p.stdout,'failure emitted partial output'
    return p.stdout

def source(ty,shape):
    if shape in ('branch_add','nested_add','cross_function'):
        expr='x+x';fun=lambda x:x*2
    elif shape=='branch_mul':
        expr='x*x';fun=lambda x:x*x
    elif shape=='branch_xor':
        expr='x^x';fun=lambda x:0
    elif shape=='branch_sub':
        expr='x-x';fun=lambda x:0
    elif shape=='nonidentical':
        expr='x+x';fun=lambda x:x*2
    elif shape=='branch_or':
        expr='x|x';fun=lambda x:x
    else:raise ValueError(shape)
    a='let a:'+ty+':='+expr+'\n'
    if shape=='nested_add': body=a+'if c>0 { if c>2 {let b:'+ty+':='+expr+';ret a+b} }\nret a\n';expected=lambda c,x:fun(x)*(2 if c>2 else 1)
    elif shape=='nonidentical':body=a+'if c>0 {let b:'+ty+':=a+x;ret b}\nret a\n';expected=lambda c,x:fun(x)+x if c>0 else fun(x)
    else:body=a+'if c>0 { let b:'+ty+':='+expr+';ret a+b }\nret a\n';expected=lambda c,x:fun(x)*(2 if c>0 else 1)
    if shape=='cross_function':
        helper=f'fn helper(x:{ty})->{ty} {{let a:{ty}:=x+x;ret a}}\n'
    else: helper=''
    return f'pub fn main()->i32 {{ret 0}}\nfn tested(c:i32,x:{ty})->{ty} {{{body}}}\n'+helper,expected

def main():
    rng=random.Random(910091)
    rep={'seed':910091,'cases':[],'full_width_native_calls':0,'smaller_machine_streams':0,'larger_machine_streams':0,'total_bytes_saved':0,'rejections':0,'ssa_unchanged':True,'panic_cases':[],'smaller_executables':0,'larger_executables':0,'baseline_executable_bytes':0,'optimized_executable_bytes':0}
    with tempfile.TemporaryDirectory(prefix='kru-r91-') as d:
        d=Path(d)
        for ty in r84.TYPES:
            for shape in ('branch_add','nested_add','branch_mul','branch_xor','branch_sub','branch_or','nonidentical','cross_function'):
                sourcecode,expected=source(ty,shape)
                (d/'case.kru').write_text(sourcecode)
                r84.cmd(ROOT/'kru','typed-hir',d/'case.kru',d/'input.hir')
                hir=(d/'input.hir').read_bytes()
                ssa=invoke(hir)
                assert invoke(hir,'--experimental-ssa-cse')==ssa,'HIR mode must be unaffected'
                assert invoke(ssa,'--experimental-ssa-graph')[:8]==b'KRUGR090','old snapshot format changed'
                default=invoke(ssa)
                demand=invoke(ssa,'--experimental-ssa-demand')
                optimized=invoke(ssa,'--experimental-ssa-cse')
                assert optimized[:8]==b'KRMACH60'
                assert invoke(ssa,'--experimental-ssa-cse')==optimized,'nondeterminism'
                assert len(optimized)<=len(demand),(ty,shape,'growth')
                # R91 is not permitted to influence ordinary stage output.
                assert invoke(ssa)==default
                for mach,output in ((demand,'old'),(optimized,'new')):
                    (d/'case.machine').write_bytes(mach)
                    r84.cmd(ROOT/'kru','machine-build',d/'case.machine',d/(output+'.elf'))
                base_size=(d/'old.elf').stat().st_size
                new_size=(d/'new.elf').stat().st_size
                rep['smaller_executables']+=new_size<base_size
                rep['larger_executables']+=new_size>base_size
                rep['baseline_executable_bytes']+=base_size
                rep['optimized_executable_bytes']+=new_size
                width=int(ty[1:]);mask=(1<<width)-1
                values=[(c,r84.norm(x,ty)) for c in (-2,0,1,2,3,9) for x in (0,1,2,3,mask,1<<(width-1),(1<<(width-1))-1)]
                values += [(rng.randrange(-3,10),r84.norm(rng.getrandbits(width),ty)) for _ in range(70)]
                r84.native_check((d/'new.elf').read_bytes(),(d/'old.elf').read_bytes(),ty,expected,values)
                rep['full_width_native_calls']+=len(values)*2
                saving=len(demand)-len(optimized)
                rep['smaller_machine_streams']+=saving>0
                rep['larger_machine_streams']+=saving<0
                rep['total_bytes_saved']+=saving
                rep['cases'].append({'type':ty,'shape':shape,'baseline_machine_bytes':len(demand),'new_machine_bytes':len(optimized),'bytes_saved':saving,'baseline_elf_bytes':base_size,'new_elf_bytes':new_size})
                print('PASS',ty,shape,'saved',saving,flush=True)
        # Untyped/effectful operations must never be merged or dropped:
        # both invalid shifts and divide-by-zero must still panic with 101.
        for name,expression,argument in (
            ('division','x/(x-1u32)','1u32'),
            ('shift','x<<32u32','7u32'),
        ):
            (d/'case.kru').write_text(f'fn bad(x:u32)->u32 {{let a:u32:={expression};let b:u32:={expression};ret x}}\npub fn main()->i32 {{let result:u32:=bad({argument});ret 0}}\n')
            r84.cmd(ROOT/'kru','typed-hir',d/'case.kru',d/'input.hir')
            faultssa=invoke((d/'input.hir').read_bytes())
            for nameflag,mode in [('baseline','--experimental-ssa-demand'),('r91','--experimental-ssa-cse')]:
                faultmach=invoke(faultssa,mode)
                (d/'fault.machine').write_bytes(faultmach)
                r84.cmd(ROOT/'kru','machine-build',d/'fault.machine',d/'fault.elf')
                p=subprocess.run([str(d/'fault.elf')],capture_output=True,timeout=5)
                assert p.returncode==101 and b'kru:' in p.stderr,(name,mode,p.returncode,p.stderr)
            rep['panic_cases'].append(name)
        # Intentional malformed canonical SSA must fail closed, no output.
        for data in (b'',b'KRSSA059',b'not-ssa',ssa[:12],bytes([0])+ssa[1:],ssa[:-1]):
            invoke(data,'--experimental-ssa-cse',ok=False);rep['rejections']+=1
        # Previous experimental modes must remain independent.
        assert invoke(ssa,'--experimental-ssa-graph')[:8]==b'KRUGR090'
    Path(a.report).parent.mkdir(parents=True,exist_ok=True)
    Path(a.report).write_text(json.dumps(rep,indent=2,sort_keys=True)+'\n')
    print('R91 PASS:',len(rep['cases']),'cases;',rep['full_width_native_calls'],'full-width native calls;',rep['total_bytes_saved'],'Machine IR bytes saved;',rep['rejections'],'invalid inputs rejected')
if __name__=='__main__':main()
