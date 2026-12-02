from pathlib import Path
import subprocess as S, mmap, ctypes as C, random, hashlib,json,os
R=Path(__file__).resolve().parents[3]
D=Path(os.environ.get('KRU_REVIEW_WORK',str(R/'build/r139-independent-review')));R=Path(__file__).resolve().parents[3];D.mkdir(parents=True,exist_ok=True)
o=D/'ssa37.o';S.run(['as','--64','-I',R,'-o',o,R/'compiler/ssa/ssa37.S'],check=True);s=S.check_output(['nm',o],text=True);syms={x.split()[2]:int(x.split()[0],16) for x in s.splitlines() if len(x.split())==3};S.run(['objcopy','--only-section=.text','-O','binary',o,D/'ssa-text.bin'],check=True)
code=(D/'ssa-text.bin').read_bytes()[syms['next_pred']:syms['getout']];image=(R/'compiler/prebuilt/kru-ssa37.elf').read_bytes();assert image.count(code)==1
stub=bytes.fromhex('41564989fe89f0e803000000415ec3')+code;mem=mmap.mmap(-1,len(stub),prot=7);mem.write(stub);f=C.CFUNCTYPE(C.c_uint64,C.c_void_p,C.c_uint32)(C.addressof(C.c_char.from_buffer(mem)))
rng=random.Random(139777);rows=[0,(1<<512)-1]+[1<<i for i in range(512)]+[rng.getrandbits(512) for _ in range(128)];count=0
for bits in rows:
 buf=C.create_string_buffer(bits.to_bytes(64,'little'))
 for start in range(514):
  rest=bits>>start;want=start+(rest&-rest).bit_length()-1 if rest else 512;got=f(C.addressof(buf),start);assert got==want,(hex(bits),start,got,want);count+=1
result={'native_helper_tests':count,'bit_rows':len(rows),'starts_per_row':514,'native_helper_sha256':hashlib.sha256(code).hexdigest(),'production_ssa_sha256':hashlib.sha256(image).hexdigest(),'scope':'Actual production helper bytes found uniquely in native SSA image; ABI wrapper sets R14/EAX; all singleton bits,empty/full and128 seeded random rows; every start0..513','failures':[]};(D/'next-pred-results.json').write_text(json.dumps(result,indent=2));print(json.dumps(result))
