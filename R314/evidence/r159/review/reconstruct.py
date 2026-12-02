from pathlib import Path
import hashlib,subprocess as S,json
r=Path(__file__).resolve().parent.parent/'Kru-R159';b=r.parent/'Kru-R158';d=Path(__file__).resolve().parent
rows=[]
for name,digest,src,out in [('seed','8d5899274197a805e5a8e93337acd3b147ade4559e71a5bd768d14ac5bc7a291','libkru_bigint53.o.hex','r0.o'),('image','c4ac64895f0db05c009131c3eb60b0b2ca8694da07cdeb0592303cbbc701bc5f','libkru_bigint53.bundle.hex','r2.o')]:
 tool=r/'compiler/bootstrap'/name/('kru-'+name+'.elf');assert hashlib.sha256(tool.read_bytes()).hexdigest()==digest
 with (r/'runtime/bigint53'/src).open('rb') as f:S.run(['taskset','-c','1',tool,'--exec',d,out],stdin=f,check=True,capture_output=True)
 assert (d/out).read_bytes()==(d/'origin.o').read_bytes();rows.append(name)
old=d/'baseline.o';old.write_bytes(bytes.fromhex((b/'runtime/bigint53/libkru_bigint53.o.hex').read_text()))
def syms(p):return sorted(tuple(x.split()[1:]) for x in S.check_output(['nm','-g','--defined-only',p],text=True).splitlines())
assert syms(old)==syms(d/'origin.o')
report={'independent_reconstruction_equal':rows,'global_symbol_names_and_types_equal':True,'baseline_bytes':old.stat().st_size,'candidate_bytes':(d/'origin.o').stat().st_size,'unresolved_symbols':S.check_output(['nm','-u',d/'origin.o'],text=True)}
(d/'reconstruction.json').write_text(json.dumps(report,indent=2)+'\n');print(json.dumps(report))
