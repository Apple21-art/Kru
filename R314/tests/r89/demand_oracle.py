#!/usr/bin/env python3
"""R89 development oracle: native stage, canonical SSA, full-width differential calls.
Only Python test harness; generated code is first-party native Kru machine output.
"""
from pathlib import Path
import tempfile, subprocess, json, hashlib, random, importlib.util, argparse, struct
ROOT=Path(__file__).resolve().parents[2]
P=argparse.ArgumentParser()
P.add_argument('--stage',default=str(ROOT/'compiler/prebuilt/kru-ssa37.elf'))
P.add_argument('--report',default=str(ROOT/'docs/verification/r89/demand-oracle.json'))
A=P.parse_args()
R84=importlib.util.spec_from_file_location('r84',ROOT/'tests/r84/arena_oracle.py')
r84=importlib.util.module_from_spec(R84);R84.loader.exec_module(r84)
R88=importlib.util.spec_from_file_location('r88',ROOT/'tests/r88/effects_oracle.py')
r88=importlib.util.module_from_spec(R88);R88.loader.exec_module(r88)

def invoke(blob,mode=None):
    p=subprocess.run([str(A.stage)]+([mode] if mode else []),input=blob,capture_output=True,timeout=15)
    assert p.returncode==0, ('stage',mode,p.stderr[:300],p.returncode)
    return p.stdout

def main():
    rep={'source_cases':[],'native_full_width_comparisons':0,'baseline_machine_bytes':0,'demand_machine_bytes':0,'smaller_machine_streams':0,'larger_machine_streams':0,'default_ssa_unchanged':True,'baseline_elf_bytes':0,'demand_elf_bytes':0,'smaller_elfs':0,'larger_elfs':0}
    rng=random.Random(892023)
    with tempfile.TemporaryDirectory(prefix='kru-r89-oracle-') as t:
        work=Path(t)
        for ty in r84.TYPES:
            for shape in ('chain','branch','loop','bitwise','compare','live','overwrite','call'):
                source,expected=r88.source(ty,shape)
                f=work/'source.kru';f.write_text(source)
                r84.cmd(ROOT/'kru','typed-hir',f,work/'input.hir')
                hir=(work/'input.hir').read_bytes()
                ssa=invoke(hir)
                normal=invoke(ssa)
                demand=invoke(ssa,'--experimental-ssa-demand')
                assert normal[:8]==b'KRMACH60' and demand[:8]==b'KRMACH60'
                assert invoke(hir,'--experimental-ssa-demand')==ssa, 'unexpected HIR rewrite'
                elf0=r88.executable(ssa,work,'baseline')
                path=work/'optimized.machine';path.write_bytes(demand)
                r84.cmd(ROOT/'kru','machine-build',path,work/'optimized.elf')
                elf1=(work/'optimized.elf').read_bytes()
                width=int(ty[1:]);mask=(1<<width)-1
                vals=[(c,r84.norm(x,ty)) for c in (-3,-1,0,1,3,9) for x in (0,1,2,3,mask,1<<(width-1),(1<<(width-1))-1)]
                vals.extend((rng.randrange(-3,9),r84.norm(rng.getrandbits(width),ty)) for _ in range(55))
                r84.native_check(elf1,elf0,ty,expected,vals)
                rep['native_full_width_comparisons']+=2*len(vals)
                rep['baseline_elf_bytes']+=len(elf0)
                rep['demand_elf_bytes']+=len(elf1)
                rep['smaller_elfs']+=len(elf1)<len(elf0)
                rep['larger_elfs']+=len(elf1)>len(elf0)
                rep['baseline_machine_bytes']+=len(normal)
                rep['demand_machine_bytes']+=len(demand)
                rep['smaller_machine_streams']+=len(demand)<len(normal)
                rep['larger_machine_streams']+=len(demand)>len(normal)
                rep['source_cases'].append({'type':ty,'shape':shape,'normal_machine':len(normal),'optimized_machine':len(demand),'baseline_elf':len(elf0),'demand_elf':len(elf1)})
                print('PASS',ty,shape,len(normal),'->',len(demand),flush=True)
        # Retain trap side effects on unused SSA values. 
        for op,expr in (('division','x/(x-1u32)'),('shift','x<<32u32')):
            source=f'fn bad(x:u32)->u32 {{let unused:u32:={expr};ret x}}\npub fn main()->i32 {{let y:u32:=bad(1u32);ret 0}}\n'
            s=work/'fault.kru';s.write_text(source)
            r84.cmd(ROOT/'kru','typed-hir',s,work/'input.hir')
            ssa=invoke((work/'input.hir').read_bytes())
            for mode in (None,'--experimental-ssa-demand'):
                mach=invoke(ssa,mode)
                m=work/'fault.machine';m.write_bytes(mach)
                r84.cmd(ROOT/'kru','machine-build',m,work/'fault.elf')
                (work/'fault.elf').chmod(0o755)
                p=subprocess.run([str(work/'fault.elf')],capture_output=True,timeout=5)
                assert p.returncode==101 and b'kru:' in p.stderr,(op,mode,p.returncode,p.stderr)
            print('PASS trapped',op,flush=True)
        # Reject corrupt SSA, no artifacts on stdout.
        data=bytearray(ssa);data[0]=0
        p=subprocess.run([str(A.stage),'--experimental-ssa-demand'],input=data,capture_output=True,timeout=5)
        assert p.returncode!=0 and not p.stdout
    rep['no_machine_stream_growth']=rep['larger_machine_streams']==0
    out=Path(A.report);out.parent.mkdir(parents=True,exist_ok=True)
    out.write_text(json.dumps(rep,indent=2,sort_keys=True)+'\n')
    print('R89 PASS:',len(rep['source_cases']),'cases',rep['native_full_width_comparisons'],'full-width comparisons')

if __name__=='__main__':main()
