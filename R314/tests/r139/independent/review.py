from pathlib import Path
import os, subprocess as S, struct as T, json, mmap, ctypes as C, random, hashlib
R=Path(__file__).resolve().parents[3]; D=Path(os.environ.get('KRU_REVIEW_WORK',str(R/'build/r139-independent-review'))); F=R/'compiler/prebuilt/kru-source37.elf'; SSA=R/'compiler/prebuilt/kru-ssa37.elf'
D.mkdir(parents=True,exist_ok=True)
rows=[]; rng=random.Random(139902);runs=0;words=0

def run(cmd,blob=None,env=None):
 p=S.run(list(map(str,cmd)),input=blob,capture_output=True,timeout=25,env=os.environ|(env or {}));assert p.returncode==0,(cmd,p.returncode,p.stderr);return p.stdout

def recs(b,owner):
 nf,n=T.unpack_from('<II',b,8);base=16+8*nf;start,count=T.unpack_from('<HH',b,16+8*owner);return [b[base+8*i:base+8*i+8] for i in range(start,start+count)]
def check_words(label,source,inputs,oracle):
 global runs,words
 src=D/(label+'.kru');src.write_text(source);prior=None;observed=[]
 for mode,env in [('fast-build',{}),('fast-build',{'KRU_FUSED':'0'}),('build',{})]:
  out=D/(label+('.linked' if mode=='build' else '.standalone' if env else '.fused')+'.elf');run([R/'kru',mode,src,out],env=env);image=out.read_bytes()
  if mode=='fast-build':
   if prior is None:prior=image
   else:assert prior==image,label
  # Standalone fast ELF entry points into main; linked executables are verified
  # via full-width source assertions separately, not guessed ELF offsets.
  if mode=='build':continue
  off=0x209+T.unpack_from('<i',image,0x205)[0];mem=mmap.mmap(-1,len(image),prot=7);mem.write(image);f=C.CFUNCTYPE(C.c_uint64,C.c_uint64)(C.addressof(C.c_char.from_buffer(mem))+off)
  for x in inputs:
   got=f(x);want=oracle(x);assert got==want,(label,hex(x),hex(got),hex(want));words+=1
   if len(observed)<8:observed.append({'input':x,'actual':got,'expected':want})
  runs+=1;del f;mem.close()
 rows.append({'label':label,'kind':'full-word','inputs_per_path':len(inputs),'executed_paths':2,'linked_compile':True,'observations':observed})

def check_exec(label,source,status=0):
 global runs
 src=D/(label+'.kru');src.write_text(source);observed=[]
 for mode,env in [('fast-build',{}),('fast-build',{'KRU_FUSED':'0'}),('build',{})]:
  out=D/(label+'.elf');run([R/'kru',mode,src,out],env=env);p=S.run([out],capture_output=True,timeout=5);assert p.returncode==status,(label,mode,p.returncode,p.stderr)
  if status==101:assert p.stderr.startswith(b'kru:'),(label,p.stderr)
  runs+=1;observed.append({'mode':mode,'fused':not env,'status':p.returncode,'stderr':p.stderr.decode()})
 rows.append({'label':label,'kind':'source-full-width-assertions' if not status else 'observable-panic','observations':observed})
for w in (32,64):
 mask=(1<<w)-1;xs=[0,1,mask,1<<(w-1)]+[rng.getrandbits(w) for _ in range(256)]
 for kind in ('popcount','clz','ctz'):
  def oracle(x,w=w,kind=kind):
   x&=(1<<w)-1
   return x.bit_count() if kind=='popcount' else w-x.bit_length() if kind=='clz' else (x&-x).bit_length()-1 if x else w
  for target in ('i32','u32','i64','u64'):
   check_words(kind+str(w)+'_'+target,f'fn wrap(x:u{w})->{target}{{ret cast<{target}>({kind}{w}(x))}}pub fn main(x:u{w})->{target}{{ret wrap(x)}}',xs,oracle)
# Two return edges, different target widths, and count arithmetic in a branch.
for target in ('i32','u32','i64','u64'):
 check_words('branch_'+target,f'fn wrap(x:u64)->{target}{{if x==0u64{{ret cast<{target}>(clz64(x))}}ret cast<{target}>(ctz64(x)^popcount64(x))}}pub fn main(x:u64)->{target}{{ret wrap(x)}}',[0,1,2,1<<63,(1<<64)-1]+[rng.getrandbits(64) for _ in range(200)],lambda x:64 if x==0 else ((x&-x).bit_length()-1)^x.bit_count())
# Forward control-flow with exact count-cast returns must actually inline.
for target in ('i32','u32','i64','u64'):
 label='inlined_branch_'+target
 source=f'fn wrap(x:u64)->{target}{{if x==0u64{{ret cast<{target}>(clz64(x))}}ret cast<{target}>(popcount64(x))}}pub fn main(x:u64)->{target}{{ret wrap(x)}}'
 check_words(label,source,[0,1,1<<63,(1<<64)-1]+[rng.getrandbits(64) for _ in range(200)],lambda x:64 if x==0 else x.bit_count())
 hir=D/(label+'.optimized.hir');run([R/'kru','typed-hir',D/(label+'.kru'),hir]);b=hir.read_bytes();nf=T.unpack_from('<I',b,8)[0];rr=recs(b,nf-1);assert not any(r[0]==5 for r in rr),(label,'call retained');assert sum(52<=r[0]<=57 for r in rr)==2,(label,'count graph lost')
check_exec('caller_loop_edges','fn wrap(x:u64)->u32{if x==0u64{ret cast<u32>(clz64(x))}ret cast<u32>(popcount64(x))}pub fn main()->i32{var x:=0u64;var y:=0u64;var i:=0;while i<10{y+=cast<u64>(wrap(x));x+=1u64;i+=1}assert_equal(y,79u64);ret 0}')
# Preserve high bits in caller and both input fields for admitted BSWAP opcodes.
check_words('branch_bswap_live','fn wrap(x:u64)->u64{if x==0u64{ret bswap64(x)^clz64(x)}ret bswap64(x)^popcount64(x)}pub fn main(x:u64)->u64{ret wrap(x)^x}',[0,1,1<<63,(1<<64)-1]+[rng.getrandbits(64) for _ in range(300)],lambda x:int.from_bytes(x.to_bytes(8,'little'),'big')^(64 if x==0 else x.bit_count())^x)
# Stale facts and separate CFG edges must preserve dynamic cast failures.
for label,body in [
 ('edge_count_other','var y:=x;if c==0u64{y=popcount64(x)}ret cast<u32>(y)'),
 ('else_overwrite','var y:=clz64(x);if c==0u64{y=ctz64(x)}else{y=x}ret cast<u32>(y)'),
 ('nested_overwrite','var y:=popcount64(x);if c==1u64{if x>0u64{y=x}}ret cast<u32>(y)'),
 ('loop_zero','var y:=x;var i:=0;while i<0{y=ctz64(x);i+=1}ret cast<u32>(y)'),
 ('after_safe_cast','var y:=clz64(x);let z:=cast<u32>(y);y=x;ret cast<u32>(y)'),
 ('nested_arithmetic','ret cast<u32>(cast<u64>(cast<u32>(clz64(x)))+x)')]:
 check_exec(label,f'fn calc(x:u64,c:u64)->u32{{{body}}}pub fn main()->i32{{let y:=calc(4294967296u64,1u64);ret 0}}',101)
for kind in ('popcount64','clz64','ctz64'):
 for label,arg in [('invalid_shift','x<<64u64'),('nested_div','x/(x-x)'),('bad_inner_cast','cast<u64>(cast<u32>(x))')]:
  check_exec(kind+'_'+label,f'fn calc(x:u64)->i32{{let y:=cast<i32>({kind}({arg}));ret 9}}pub fn main()->i32{{let y:=calc(18446744073709551615u64);ret 0}}',101)
# End-to-end linked full-word assertions include high word and branch behavior.
check_exec('linked_fullword','fn wrap(x:u64)->u32{if x==0u64{ret cast<u32>(clz64(x))}ret cast<u32>(popcount64(x))}pub fn main()->i32{assert_equal(cast<u64>(wrap(0u64))^9223372036854775808u64,9223372036854775872u64);assert_equal(cast<u64>(wrap(18446744073709551615u64))^9223372036854775808u64,9223372036854775872u64);ret 0}')
(D/'execution-results.json').write_text(json.dumps({'profiles':len(rows),'native_path_executions':runs,'full_word_comparisons':words,'rows':rows},indent=2))
print(json.dumps({'profiles':len(rows),'native_path_executions':runs,'full_word_comparisons':words}))
