"""Offline strip preserves alloc sections/loads except ELF section-table offset."""
from pathlib import Path
import json,subprocess as S,tempfile,struct,hashlib
R=Path(__file__).resolve().parents[2]
def sections(p):
 b=p.read_bytes();off=struct.unpack_from('<Q',b,40)[0];ent,num,idx=struct.unpack_from('<HHH',b,58)
 sh=[struct.unpack_from('<IIQQQQIIQQ',b,off+i*ent) for i in range(num)]
 names=b[sh[idx][4]:sh[idx][4]+sh[idx][5]]
 return {names[x[0]:].split(b'\0',1)[0].decode():(x,b[x[4]:x[4]+x[5]]) for x in sh}
def loads(p):
 b=p.read_bytes();off=struct.unpack_from('<Q',b,32)[0];ent,num=struct.unpack_from('<HH',b,54)
 h=[struct.unpack_from('<IIQQQQQQ',b,off+i*ent) for i in range(num)]
 out=[]
 for x in h:
  if x[0]!=1:continue
  payload=bytearray(b[x[2]:x[2]+x[5]])
  # ld retains fewer non-allocated symbols, moving the section table.
  # Linux's loader ignores e_shoff; every other load byte must be exact.
  if x[2]==0:payload[40:48]=bytes(8)
  out.append((x,bytes(payload)))
 return out
with tempfile.TemporaryDirectory() as td:
 d=Path(td);raw=d/'raw.o';cut=d/'cut.o'
 S.run(['as','--64','-I',R,'-o',raw,R/'runtime/bigint53/kru_bigint53.S'],check=True)
 cut.write_bytes(raw.read_bytes());S.run(['strip','--strip-unneeded',cut],check=True)
 alloc=lambda p:{n:(x[0][1:4]+x[0][5:6]+x[0][8:],x[1]) for n,x in sections(p).items() if x[0][2]&2}
 assert alloc(raw)==alloc(cut)
 for n in ['raw','cut']:S.run(['ld','-shared','-z','noexecstack','-o',d/(n+'.so'),d/(n+'.o')],check=True)
 assert loads(d/'raw.so')==loads(d/'cut.so')
 assert cut.read_bytes()==bytes.fromhex((R/'runtime/bigint53/libkru_bigint53.o.hex').read_text())
 assert not S.check_output(['nm','-u',cut])
 print(json.dumps({'raw_object_bytes':raw.stat().st_size,'pinned_object_bytes':cut.stat().st_size,'metadata_bytes_removed':raw.stat().st_size-cut.stat().st_size,'alloc_sections_exact':True,'linked_PT_LOAD_exact_except_ELF_e_shoff':True,'sha256':hashlib.sha256(cut.read_bytes()).hexdigest(),'scope':'only section-table offset differs inside linked loads; offline developer strip only, no runtime/RSS reduction established'}))
