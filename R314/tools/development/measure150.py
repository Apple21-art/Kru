"""Development-only paired boundary costs; no hardware-cold/cache claims."""
from pathlib import Path
import subprocess as S,time,random,json,statistics,platform,hashlib,tempfile,os
import sys
sys.path.insert(0,str(Path(__file__).resolve().parents[2]))
from tools.development import fnir150
R=Path(__file__).resolve().parents[2];B=R.parent/'Kru-R149.1';E=R/'evidence/r150';rng=random.Random(150)
def run(cmd,data=None):
 t=time.perf_counter_ns();p=S.run(cmd,input=data,stdout=S.PIPE,stderr=S.PIPE);dt=time.perf_counter_ns()-t
 assert p.returncode==0,(cmd,p.returncode,p.stderr);return dt,p.stdout

def stats(pairs):
 ratios=[a/b for a,b in pairs];boot=[];q=random.Random(151)
 for _ in range(5000):boot.append(statistics.median(q.choices(ratios,k=len(ratios))))
 boot.sort();return dict(candidate_median_ns=statistics.median(a for a,b in pairs),baseline_median_ns=statistics.median(b for a,b in pairs),paired_median_ratio=statistics.median(ratios),paired_ratio_percentile_95=[boot[125],boot[4874]],n=len(pairs))
report={'host':{'cpu':next(l.split(':',1)[1].strip() for l in Path('/proc/cpuinfo').read_text().splitlines() if l.startswith('model name')),'kernel':platform.release(),'logical_cpus':os.cpu_count()},'conditions':'New process per invocation; warm software artifacts and OS cache, output absent; Python launch/wait included; shared host; no affinity; not physical cold. Paired randomized order. No energy/perf counters.','rows':[]}
with tempfile.TemporaryDirectory() as td:
 d=Path(td);old=d/'old-ssa';old.write_bytes(bytes.fromhex((R/'tests/r150/ssa149_1.elf.hex').read_text()));old.chmod(0o755);stage=R/'compiler/prebuilt/kru-ssa37.elf'
 for source in ['tests/conformance/fixtures/l0_modular.kru','examples/showcase/04_control_flow.kru','tests/conformance/fixtures/l2_function_capacity_64.kru']:
  src=R/source;ssa=d/'p.ssa';packet=d/'p.fn';hir=d/'p.hir'
  run([R/'kru','typed-ssa',src,ssa]);run([R/'kru','typed-fnir',src,packet]);raw=ssa.read_bytes();local=packet.read_bytes();run([R/'kru','typed-hir',src,hir]);h=hir.read_bytes()
  for name,cand,base,data_c,data_b in [('default-fast-build',[R/'kru','fast-build',src,d/'out'],[B/'kru','fast-build',src,d/'out'],None,None),('local-to-machine',[stage],[old],local,raw),('legacy-to-machine',[stage],[old],raw,raw),('hir-to-local',[stage,'--function-ir'],[old],h,h),('legacy-null-control',[old],[old],raw,raw)]:
   pairs=[]
   for _ in range(3):run(cand,data_c);run(base,data_b)
   for i in range(41):
    times={};outputs={}
    for which in rng.sample([0,1],2):
     (d/'out').unlink(missing_ok=True);times[which],outputs[which]=run(cand if which==0 else base,data_c if which==0 else data_b)
     if name=='default-fast-build':outputs[which]=(d/'out').read_bytes()
    if name=="hir-to-local":outputs[0]=fnir150.unpack_ssa(outputs[0])
    assert outputs[0]==outputs[1];pairs.append([times[0],times[1]])
   report['rows'].append(dict(case=source,path=name,ssa_bytes=len(raw),local_ir_bytes=len(local),raw_ns=pairs,**stats(pairs)))
report['identities']={str(p.relative_to(R)):dict(bytes=p.stat().st_size,sha256=hashlib.sha256(p.read_bytes()).hexdigest()) for p in [R/'kru',R/'compiler/prebuilt/kru-ssa37.elf',R/'compiler/prebuilt/kru-fused74.elf',R/'runtime/math52/math52.elf.hex',R/'runtime/bigint53/bigint53.elf.hex'] if p.exists()}
report['baseline_identities']={name:dict(bytes=(B/name).stat().st_size,sha256=hashlib.sha256((B/name).read_bytes()).hexdigest()) for name in ['kru','compiler/prebuilt/kru-ssa37.elf','compiler/prebuilt/kru-fused74.elf']}
for row in report['rows']:
 row['source_sha256']=hashlib.sha256((R/row['case']).read_bytes()).hexdigest();row['cold_class']='process-new,software-cache-warm,OS-cache-uncontrolled';row['status']='CHECKED';row['target_triple']='x86_64-linux-gnu';row['semantic_contract']='byte-identical executable' if row['path']=='default-fast-build' else 'canonical SSA identity after local decoding' if row['path']=='hir-to-local' else 'byte-identical verified Machine IR'
 for field in ['peak_rss_bytes','stack_bytes','scratch_bytes','energy_joules','cycles','instructions_retired','cache_misses','mem_bytes','B_IO']:row[field]='UNKNOWN'
(E/'boundary-costs.json').write_text(json.dumps(report,indent=2)+'\n')
for row in report['rows']:print(row['path'],row['case'],round(row['candidate_median_ns']/1e6,3),row['paired_median_ratio'],row['paired_ratio_percentile_95'])
