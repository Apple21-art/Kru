#!/usr/bin/env python3
"""Developer-only full-width comparison against frozen R77. Not in Kru build path.

Commutative affine bricks, signed/unsigned modular overflow, negative / zero
trip counts, index-mutating and conditional fallbacks. Differential runs use
Kru's own native SSA/Machine stages; the independent math oracle is Python.
"""
from pathlib import Path
import subprocess, ctypes as C, mmap, struct, random, json, hashlib

R=Path(__file__).resolve().parents[2]
F=R/'compiler/prebuilt/kru-source37.elf'
OLD=R/'tests/r78/r77-ssa37.elf'
NEW=R/'compiler/prebuilt/kru-ssa37.elf'
M=R/'compiler/prebuilt/kru-machine37.elf'
rng=random.Random(780078)

def stage(exe,data,args=()):
 p=subprocess.run([str(exe),*args],input=data,capture_output=True,timeout=12)
 if p.returncode:raise RuntimeError(f'{exe}: rc={p.returncode} {p.stderr[:300]!r}')
 return p.stdout

def native(elf,t):
 assert elf[0x204]==0xe8
 start=0x209+struct.unpack_from('<i',elf,0x205)[0]
 # The deliberately trivial pub main is an 8-byte constant-return stub.
 assert elf[start:start+8]==bytes.fromhex('48 c7 c0 00 00 00 00 c3')
 memory=mmap.mmap(-1,len(elf),prot=mmap.PROT_READ|mmap.PROT_WRITE|mmap.PROT_EXEC)
 memory.write(elf)
 arg={'i32':C.c_int32,'u32':C.c_uint32,'i64':C.c_int64,'u64':C.c_uint64}[t]
 ptr=C.addressof(C.c_char.from_buffer(memory))+start+8
 return memory,C.CFUNCTYPE(arg,arg,arg,arg)(ptr)

def norm(v,t):
 bits=int(t[1:]);v &= (1<<bits)-1
 if t[0]=='i' and v&(1<<(bits-1)):v-=1<<bits
 return v

def make(t,kind):
 one='1'+t
 exprs={'canonical':'a*i+b','reverse':'b+i*a','parens':'(i*a)+b','summation':'b+(a*i)',
        'not_affine':'a*i*i+b','offset_index':'a*(i+1'+t+')+b','extra_term':'a*i+b+a',
        'scale_only':'a*i','scale_reversed':'i*a','offset_only':'i+b','offset_reversed':'b+i'}
 if kind in exprs:
  body=f'sum+={exprs[kind]};i+={one}'
  if kind in ('canonical','reverse','parens','summation'):calc=lambda n,a,b:a*n*(n-1)//2+b*n
  elif kind=='not_affine':calc=lambda n,a,b:a*n*(n-1)*(2*n-1)//6+b*n
  elif kind=='offset_index':calc=lambda n,a,b:a*n*(n+1)//2+b*n
  elif kind in ('scale_only','scale_reversed'):calc=lambda n,a,b:a*n*(n-1)//2
  elif kind in ('offset_only','offset_reversed'):calc=lambda n,a,b:n*(n-1)//2+b*n
  else:calc=lambda n,a,b:a*n*(n-1)//2+(b+a)*n
 elif kind=='step2':
  body=f'sum+=a*i+b;i+=2{t}'
  calc=lambda n,a,b:a*((n+1)//2)*(((n+1)//2)-1)+b*((n+1)//2)
 elif kind=='branch':
  body=f'if i<3{t} {{sum+=a*i+b}} else {{sum+=b}} i+={one}'
  calc=lambda n,a,b: a*sum(range(min(n,3)))+b*n
 elif kind=='induction':
  body=f'sum+=i;i+={one}'
  calc=lambda n,a,b:n*(n-1)//2
 else:raise ValueError(kind)
 source=f'fn calc(n:{t},a:{t},b:{t})->{t} {{\n var sum:=0{t}\n var i:=0{t}\n while i<n {{ {body} }}\n ret sum\n}}\npub fn main()->i32 {{ ret 0 }}\n'
 return source,calc

tests=0;shapes=0;optimized=0;fallback=0;cases=[]
for t in ('i32','u32','i64','u64'):
 for kind in ('canonical','reverse','parens','summation','not_affine','offset_index','extra_term','step2','branch','induction','scale_only','scale_reversed','offset_only','offset_reversed'):
  source,calc=make(t,kind)
  hir=stage(F,source.encode(),('--typed',))
  old=stage(OLD,hir);new=stage(NEW,hir)
  target=kind in ('canonical','reverse','parens','summation','scale_only','scale_reversed','offset_only','offset_reversed')
  if target:
   assert new!=old,(t,kind,'eligible loop was not rewritten');optimized+=1
  else:
   # R77's recognized sum+=i remains unchanged in the new stage.
   assert new==old,(t,kind,'fallback or preserved R77 pass changed');fallback+=1
  oldelf=stage(M,stage(OLD,old));newelf=stage(M,stage(NEW,new))
  oldmem,oldfn=native(oldelf,t);newmem,newfn=native(newelf,t)
  values=[(0,1,1),(1,2,3),(2,4,5),(10,5,7),(50,7,11),(100,11,13)]
  values += [(rng.randrange(-10 if t[0]=='i' else 0,150),rng.randrange(-10000,10000),rng.randrange(-10000,10000)) for _ in range(75)]
  if target:
   width=int(t[1:]);values += [(2**width-1,7,3),(2**(width-1)-1,5,7),(2**31-1,2**31-1,99),(10**9,17,19)]
   if t[0]=='i':values += [(-2**(width-1),-17,21)]
  for n,a,b in values:
   if n>2**int(t[1:])-1:continue
   n,a,b=norm(n,t),norm(a,t),norm(b,t)
   bound=max(n,0)
   # For enormous bounds use the mathematical oracle, never run old loop.
   expected=norm(calc(bound,a,b),t)
   got=newfn(n,a,b)
   assert got==expected,(t,kind,n,a,b,expected,got)
   tests+=1
   if 0<=n<150:
    got_old=oldfn(n,a,b)
    assert got_old==expected,(t,kind,n,a,b,'old',expected,got_old)
    tests+=1
  print('PASS',t,kind,flush=True)
  shapes+=1;cases.append({'type':t,'kind':kind,'optimized':target,'ssa_changed':new!=old,
                             'old_elf_bytes':len(oldelf),'new_elf_bytes':len(newelf)})
  oldmem.close();newmem.close()
result={'revision':'R78','programs':shapes,'full_width_calls':tests,'newly_optimized':optimized,'safe_fallback_or_preserved':fallback,'seed':780078,
        'old_ssa_sha256':hashlib.sha256(OLD.read_bytes()).hexdigest(),
        'new_ssa_sha256':hashlib.sha256(NEW.read_bytes()).hexdigest(),'cases':cases}
(R/'docs/verification/r78/oracle.json').write_text(json.dumps(result,indent=2)+'\n')
print('R78 full-width differential PASS:',shapes,'programs',tests,'calls')
