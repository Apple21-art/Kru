"""Capability-cache cold only; warm process/page cache, not process startup."""
from pathlib import Path
import subprocess as S,json,hashlib,csv,statistics as T,os
R=Path(__file__).resolve().parents[2];D=R/'build/r157-cold';D.mkdir(parents=True,exist_ok=True)
E=R/os.environ.get('KRU_BENCH157_COLD_EVIDENCE','evidence/r157');E.mkdir(parents=True,exist_ok=True);assert not (E/'first-call.csv').exists(),'choose a fresh cold evidence directory';obj=D/'new.o';S.run([R/'kru','bigint53-object',obj],check=True,capture_output=True);src=D/'observe.S';src.write_text('.text\n.globl observe157cold\nobserve157cold: jmp kru_submul148\n.section .note.GNU-stack,"",@progbits\n')
S.run(['as','--64','-o',D/'observe.o',src],check=True)
for name,obj in [('old',R/'benchmarks/r157/r156-baseline.o'),('new',obj)]:
 S.run(['ld','-shared','-z','noexecstack','-o',D/(name+'.so'),D/'observe.o',obj],check=True)
S.run(['gcc','-O2','-march=x86-64',R/'benchmarks/r157/first_call.c','-ldl','-o',D/'measure'],check=True)
p=S.run(['taskset','-c','0',D/'measure',D/'old.so',D/'new.so'],capture_output=True,check=True)
(E/'first-call.csv').write_bytes(p.stdout);rows=list(csv.DictReader(p.stdout.decode().splitlines()));assert len(rows)==50
stats={j:{'first_median_ns':T.median(int(x['first_ns']) for x in rows if int(x['implementation'])==j),'warm_median_per_call_ns':T.median(int(x['warm_total_ns'])/64 for x in rows if int(x['implementation'])==j)} for j in [0,1]}
(E/'first-call.json').write_text(json.dumps({'scope':'25 rotated fresh dlopen/dlclose mappings each;32limbs;first capability detection versus64warm calls;warm process/OS cache,not process startup or hardware cold;full outputs compared;timer overhead included,no CI','cpu':next(x.split(':',1)[1].strip() for x in Path('/proc/cpuinfo').read_text().splitlines() if x.startswith('model name')),'boot_id':Path('/proc/sys/kernel/random/boot_id').read_text().strip(),'implementations':{'0':'R156','1':'R157'},'stats':stats,'observer_sha256':hashlib.sha256((R/'benchmarks/r157/first_call.c').read_bytes()).hexdigest(),'core_sha256':hashlib.sha256(obj.read_bytes()).hexdigest()},indent=2)+'\n')
print(json.dumps(stats))
