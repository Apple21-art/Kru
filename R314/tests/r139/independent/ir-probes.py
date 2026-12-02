from pathlib import Path
import subprocess as S, struct as T,json,os
R=Path(__file__).resolve().parents[3];D=Path(os.environ.get('KRU_REVIEW_WORK',str(R/'build/r139-independent-review')));F=R/'compiler/prebuilt/kru-source37.elf';SSA=R/'compiler/prebuilt/kru-ssa37.elf'
D.mkdir(parents=True,exist_ok=True)
def run(exe,b):return S.run([exe],input=b,capture_output=True,timeout=10)
source=b'fn wrap(x:u64)->u32{ret cast<u32>(clz64(x))}pub fn main(x:u64)->u32{ret wrap(x)}'
h=S.run([F,'--typed'],input=source,capture_output=True,check=True).stdout
nf,n=T.unpack_from('<II',h,8);base=16+8*nf
main=[h[base+8*i:base+8*i+8] for i in range(5)];callee=[h[base+8*i:base+8*i+8] for i in range(5,10)];side=h[base+8*n:]

def construct(m,c,types=None):
 b=bytearray(h[:base]);T.pack_into('<I',b,12,len(m)+len(c));T.pack_into('<HH',b,16,0,len(m));T.pack_into('<HH',b,24,len(m),len(c));b+=b''.join(m+c);s=bytearray(side);T.pack_into('<I',s,12,len(m)+len(c))
 if types is not None:s[18:18+256]=types
 return bytes(b+s)
def embedded(ssa):return ssa[32:32+T.unpack_from('<I',ssa,8)[0]]
def inspect(b):
 nf,n=T.unpack_from('<II',b,8);base=16+8*nf;start,count=T.unpack_from('<HH',b,16);ops=[b[base+8*i] for i in range(start,start+count)];return {'nodes':n,'main_nodes':count,'main_calls':ops.count(5),'main_counts':sum(52<=x<=57 for x in ops)}
rows=[]
def check(label,b,calls,status=0):
 p=run(SSA,b);(D/(label+'.hir')).write_bytes(b)
 assert p.returncode==status,(label,p.returncode,p.stderr)
 if status:
  assert not p.stdout,(label,'partial output');row={'label':label,'rejected':True,'status':p.returncode}
 else:
  e=embedded(p.stdout);row={'label':label,**inspect(e)};assert row['main_calls']==calls,row
  q=run(SSA,p.stdout);assert q.returncode==0,(label,'replay',q.stderr);(D/(label+'.ssa')).write_bytes(p.stdout)
 rows.append(row)
check('leaf-default-tail',h,0)
check('leaf-no-tail',construct(main,callee[:3]),0)
c=list(callee);c[3]=bytes([1,c[3][1],0,0])+T.pack('<I',1);check('leaf-nonzero-tail',construct(main,c),1)
c=list(callee[:2])+[callee[3],callee[2]];check('leaf-extra-const',construct(main,c),1)
# Additional callee vregs require three free registers (count, cast, default).
original=bytearray(side[18:274])
for free in (0,1,2,3):
 types=bytearray(x or 3 for x in original);types[254:256]=b'\0\0'
 for i in range(free):types[253-i]=0
 check('vreg-free-'+str(free),construct(main,callee,types),1 if free<3 else 0)
# 5-node body, two RET records: delta6. Exact combined boundary511.
for total in (504,505,506,510,511):
 m=main[:1]+[main[0]]*(total-10)+main[1:]
 check('hir-total-'+str(total),construct(m,callee),0 if total+6<=511 else 1)
# Call and count are admitted, but a branch skipping the count must still fail
# SSA dominance validation after graph cloning.
s=b'fn wrap(x:u64)->u32{if x==0u64{ret cast<u32>(clz64(x))}ret cast<u32>(ctz64(x))}pub fn main(x:u64)->u32{ret wrap(x)}'
b=bytearray(S.run([F,'--typed'],input=s,capture_output=True,check=True).stdout);nf,n=T.unpack_from('<II',b,8);base=16+8*nf;lo,count=T.unpack_from('<HH',b,24);branch=next(i for i in range(lo,lo+count) if b[base+8*i]==8);countpos=next(i for i in range(lo,lo+count) if b[base+8*i]==55);T.pack_into('<I',b,base+8*branch+4,countpos+1)
p=run(SSA,b);assert p.returncode>0 and not p.stdout,(p.returncode,p.stderr);rows.append({'label':'count-other-edge-undefined','rejected':True,'status':p.returncode});(D/'count-other-edge-undefined.hir').write_bytes(b)
(D/'ir-results.json').write_text(json.dumps({'checks':len(rows),'rows':rows},indent=2));print(json.dumps({'checks':len(rows),'rows':rows}))
