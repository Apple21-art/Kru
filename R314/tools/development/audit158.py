from pathlib import Path
import json,hashlib,subprocess as S
R=Path(__file__).resolve().parents[2];E=R/'evidence/r158';B=R.parent/'Kru-R157';h=lambda p:hashlib.sha256(p.read_bytes()).hexdigest()
obj=R/'build/r158/pinned.o';base=R/'benchmarks/r158/r157-baseline.o'
def abi(p):
 out=[]
 for line in S.check_output(['readelf','-Ws',p],text=True).splitlines():
  a=line.split()
  if len(a)>=8 and a[4:6]==['GLOBAL','DEFAULT'] and a[6]!='UND':out.append([a[7],a[3]])
 return sorted(out)
assert abi(obj)==abi(base)
(E/'footprint.json').write_text(json.dumps(dict(object_bytes=obj.stat().st_size,baseline_object_bytes=base.stat().st_size,object_delta=obj.stat().st_size-base.stat().st_size,object_budget=49152,core_sha256=h(obj),CLI_bytes=(R/'kru').stat().st_size,public_symbols=abi(obj),no_imports=not bool(S.check_output(['nm','-u',obj])),size=S.check_output(['size',obj],text=True)),indent=2)+'\n')
old=(B/'runtime/objects.tsv').read_text().splitlines();new=(R/'runtime/objects.tsv').read_text().splitlines();changed=[a.split()[0] for a,b in zip(old,new) if a!=b];assert changed==['bigint53']
names=['kru-source37.elf','kru-ssa37.elf','kru-machine37.elf','kru-elf-object34.elf','kru-elf-link37.elf'];assert all(h(R/'compiler/prebuilt'/n)==h(B/'compiler/prebuilt'/n) for n in names)
(E/'unchanged.json').write_text(json.dumps(dict(five_stage_pins=names,unchanged_runtime_rows=len(new)-1,changed_runtime_rows=changed,public_ABI_identical=True),indent=2)+'\n')
print('footprint/ABI/unchanged audit PASS')
