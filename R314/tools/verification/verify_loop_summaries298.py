#!/usr/bin/env python3
"""Host-side proof of exported loop transformations against canonical SSA.
This checks proposed summaries and allocation invariants, not arbitrary ELF
bytes, frontend semantics, completeness of the optimization inventory or a
formal proof of the entire compiler. No third-party packages are required.
"""
from pathlib import Path
import importlib.util,json,struct,sys
ROOT=Path(__file__).resolve().parents[2]
spec=importlib.util.spec_from_file_location('allocation295',ROOT/'tests/r295/test_register_allocation.py');allocation=importlib.util.module_from_spec(spec);spec.loader.exec_module(allocation)
NONE=0xffffffff

def need(c,message):
 if not c:raise ValueError(message)

def graph(data):
 need(len(data)>=40,'truncated SSA header')
 magic,ver,n,v,b,S,ret,ph,edges=struct.unpack_from('<8s8I',data)
 need((magic,ver)==(b'KSSA294!',1),'SSA magic/version')
 need(1<=n<=2048 and 1<=v<=1024 and 1<=b<=256 and b*v<=65536 and n<=S<=n+b*v,'SSA dimensions')
 need(1<=ret<=4 and S==n+ph and edges<=2*b,'SSA counts')
 need(len(data)==40+b*20+n*20+2*b*v*4+v+S+1,'SSA exact length')
 off=40;blocks=[struct.unpack_from('<5I',data,off+20*i) for i in range(b)];off+=20*b
 inst=[struct.unpack_from('<5I',data,off+20*i) for i in range(n)];off+=20*n
 phi=[struct.unpack_from('<'+str(v)+'I',data,off+4*v*i) for i in range(b)];off+=4*b*v
 outs=[struct.unpack_from('<'+str(v)+'I',data,off+4*v*i) for i in range(b)];off+=4*b*v
 tags=data[off:off+v];stag=data[off+v:]
 need(all(t in (1,2,3,4) for t in tags) and stag[0]==0 and all(t<=4 for t in stag),'SSA types')
 seen=set();last=0
 for i,(first,end,t,f,reachable) in enumerate(blocks):
  need(first==last and first<end<=n and reachable in (0,1),'SSA block partition');last=end
  need(all(s==NONE or s<b for s in (t,f)),'SSA successor bounds')
  op=inst[end-1][0]
  need((op!=6 or (t,f)==(NONE,NONE)) and (op!=7 or (t!=NONE and f==NONE)) and (op!=8 or t!=NONE and f!=NONE),'SSA terminator shape')
  for s in phi[i]:
   if s:need(n<s<=S and s not in seen,'SSA PHI identity');seen.add(s)
  need(all(s<=S for s in outs[i]),'SSA outgoing ID bounds')
 need(last==n and len(seen)==ph,'SSA PHI count')
 for pc,(op,d,a,c,imm) in enumerate(inst):
  need(op in (1,2,3,4,6,7,8,9,11,12,14,19,20,21,22,23,24,25,26,27,28,29,30,33,34,37,38,41,43),'SSA opcode')
  need(d in (0,pc+1) and a<=S and c<=S,'SSA record ID bounds')
 # Directory edges must describe the actual record terminators.
 for i,(first,end,t,f,_) in enumerate(blocks):
  op,d,a,c,imm=inst[end-1]
  need(all(inst[j][0] not in (6,7,8) for j in range(first,end-1)),'control inside a block')
  if op==7:need(blocks[t][0]==imm,'JMP directory mismatch')
  elif op==8:need(t==i+1 and blocks[f][0]==imm,'BRZ directory mismatch')
  elif op!=6:need(t==i+1 and f==NONE,'fallthrough directory mismatch')
 # Independently derive reachability rather than trusting directory flags.
 reach={0};todo=[0]
 while todo:
  q=todo.pop()
  for s in blocks[q][2:4]:
   if s!=NONE and s not in reach:reach.add(s);todo.append(s)
 need(reach=={i for i,row in enumerate(blocks) if row[4]},'SSA reachability')
 need(all(0 not in blocks[i][2:4] for i in reach),'SSA entry predecessor')
 # Validate typed opcode domains and all operand roles independently.
 # Dead records have unresolved zero uses in this export; reachable records
 # must provide the complete typed SSA operands.
 for i in reach:
  for var,q in enumerate(phi[i]):
   if q:need(stag[q]==tags[var],'PHI declared type')
  for var,q in enumerate(outs[i]):
   if q:need(stag[q]==tags[var],'outgoing declared type')
  for pc in range(blocks[i][0],blocks[i][1]):
   op,d,a,c,imm=inst[pc];td,ta,tb=stag[d],stag[a],stag[c]
   if op in (6,7,8):need(d==0,'control has definition')
   else:need(d==pc+1 and td in (1,2,3,4),'ordinary SSA definition/type')
   if op in (1,25,43):
    need(a==c==0,'literal/input operands')
    if op==25:need(td in (2,3),'wide high-word type')
    if op==43:need(td==1 and imm==0,'GETC type/immediate')
   elif op in (6,7,8):
    need(c==0,'control extra operand')
    if op==6:need(a and ta==ret and imm==0,'RET operand/type')
    elif op==7:need(a==0,'JMP operand')
    else:need(a and ta==1,'BRZ predicate type')
   elif op in (11,38):
    need(a and c==imm==0,'unary operand layout')
    need(td==ta if op==11 else td==ta==1,'copy/PUTC type')
   else:
    need(a and c and imm==0 and ta==tb,'binary operand layout/types')
    if op in (9,14,12,24,33,37):
     need(td==1,'comparison result type')
     expected={12:1,24:2,37:4,33:3}.get(op)
     if expected:need(ta==expected,'comparison signedness/width')
    else:
     need(td==ta,'arithmetic result type')
     if op in (19,20,21,22,23,41):need(td in (1,4),'32-bit operation type')
     elif op in (26,27,28,29,30,34):need(td in (2,3),'64-bit operation type')
 try:return allocation.base.parse_graph(data)
 except (AssertionError,KeyError,TypeError,IndexError,struct.error) as e:raise ValueError('SSA dominance/definition validation: '+str(e)) from e

def context(g,regdata):
 blocks,inst,phi,outs,tags,stag=g;S=len(stag)-1
 need(len(regdata)==44+20*(S+1),'allocation exact length')
 need(regdata[:8]==b'KREG295!','allocation magic')
 rows=[struct.unpack_from('<5I',regdata,44+20*i) for i in range(S+1)]
 need(all(r[0]<=S for r in rows),'allocation root bounds')
 roots=[r[0] for r in rows];need(roots[0]==0,'allocation zero root')
 root=lambda s:roots[s]
 try:allocation.verify(g,regdata,stack=struct.unpack_from('<I',regdata,16)[0]==0)
 except (AssertionError,KeyError,TypeError,IndexError,struct.error) as e:raise ValueError('allocation invariant: '+str(e)) from e
 # Independent fixed-point abstract evaluation of typed SSA, not native
 # rematerialization flags or native arithmetic result tables.
 constants={};changed=True
 while changed:
  changed=False
  for op,d,a,b,imm in inst:
   if not d or root(d)!=d or d in constants:continue
   w=64 if stag[d] in (2,3) else 32;mask=(1<<w)-1
   if op==1:z=imm if w==32 or imm<2**31 else imm-2**32
   elif op==25:z=imm<<32
   elif a and b and root(a) in constants and root(b) in constants:
    x,y=constants[root(a)],constants[root(b)]
    if op==2:z=x+y
    elif op==3:z=x-y
    elif op==4:z=x*y
    elif op in (19,26):z=x&y
    elif op in (20,27):z=x^y
    elif op in (21,28):z=x|y
    elif op in (9,14):z=int(x==y)
    elif op in (12,24):
     sw=32 if op==12 else 64;signed=lambda q:q-(1<<sw) if q>=1<<(sw-1) else q
     z=int(signed(x)<signed(y))
    elif op in (33,37):z=int(x<y)
    elif op in (22,23,41,29,30,34):
     if y>=w:continue
     z=x<<y if op in (22,29) else (x-(1<<w) if x>=1<<(w-1) else x)>>y if op in (23,30) else x>>y
    else:continue
   else:continue
   constants[d]=z&mask;changed=True
 owner={pc+1:i for i,bb in enumerate(blocks) for pc in range(bb[0],bb[1])}
 preds={i:set() for i,b in enumerate(blocks) if b[4]}
 for i in preds:
  for s in blocks[i][2:4]:
   if s!=NONE:preds[s].add(i)
 return root,constants,owner,preds

def signed32(n):return n-(1<<32) if n>=1<<31 else n

def bitform(expr,w):
 if expr[0]=='bits':return expr[1]
 _,m,a=expr
 if m==0:return tuple((-1,(a>>i)&1) for i in range(w))
 need((m,a)==(1,0),'non-bitwise-affine operand')
 return tuple((i,0) for i in range(w))

def bitop(a,b,op):
 def apply(x,y):return x&y if op in (19,26) else x^y if op in (20,27) else x|y
 result=[]
 for (s,f),(t,g) in zip(a,b):
  need(s==t or s==-1 or t==-1,'bitwise dependence mixes input bits')
  q=max(s,t);z0=apply(f,g);z1=apply(f^(s!=-1),g^(t!=-1))
  result.append((-1,z0) if z0==z1 else (q,z0))
 return tuple(result)

def compose_bits(a,b):
 # Apply b first, then a. Bit functions are an index plus a Boolean flip.
 result=[]
 for src,flip in a:
  if src<0:result.append((src,flip))
  else:
   q,f=b[src];result.append((q,f^flip))
 return tuple(result)

def power(expr,n,w):
 if expr[0]=='poly':
  _,m,a=expr;mod=1<<w
  def mm(x,y):return tuple(sum(x[i*2+k]*y[k*2+j] for k in range(2))%mod for i in range(2) for j in range(2))
  z=(1,0,0,1);base=(m,a,0,1)
  while n:
   if n&1:z=mm(z,base)
   base=mm(base,base);n>>=1
  return ('poly',z[0],z[1])
 z=tuple((i,0) for i in range(w));base=expr[1]
 while n:
  if n&1:z=compose_bits(z,base)
  base=compose_bits(base,base);n>>=1
 return ('bits',z)

def gf_form(expr,w):
 if expr[0]=='gf':return expr[1],expr[2]
 bits=bitform(expr,w)
 return tuple(0 if q<0 else 1<<q for q,f in bits),sum(f<<i for i,(q,f) in enumerate(bits))

def gf_bitop(lhs,rhs,op,w):
 A,c=gf_form(lhs,w);B,d=gf_form(rhs,w);rows=[];bias=0
 for i,(a,b) in enumerate(zip(A,B)):
  ca,cb=(c>>i)&1,(d>>i)&1
  if op in (20,27):r,f=a^b,ca^cb
  elif op in (19,26):
   if not a:r,f=(b,cb) if ca else (0,0)
   elif not b:r,f=(a,ca) if cb else (0,0)
   elif a==b:r,f=(a,ca) if ca==cb else (0,0)
   else:raise ValueError('nonlinear bitwise AND')
  else:
   if not a:r,f=(0,1) if ca else (b,cb)
   elif not b:r,f=(0,1) if cb else (a,ca)
   elif a==b:r,f=(a,ca) if ca==cb else (0,1)
   else:raise ValueError('nonlinear bitwise OR')
  rows.append(r);bias|=f<<i
 return ('gf',tuple(rows),bias)

def gf_compose(A,c,B,d,w):
 # Rows of A compose with rows of B; parity determines the affine bit.
 rows=[];constant=0
 for i,row in enumerate(A):
  r=0;bits=row
  while bits:
   j=(bits&-bits).bit_length()-1;r^=B[j];bits&=bits-1
  rows.append(r);constant|=(((row&d).bit_count()&1)^((c>>i)&1))<<i
 return tuple(rows),constant

def gf_power(expr,n,w):
 A,c=gf_form(expr,w);R=tuple(1<<i for i in range(w));d=0
 while n:
  if n&1:R,d=gf_compose(A,c,R,d,w)
  A,c=gf_compose(A,c,A,c,w);n>>=1
 return ('gf',R,d)

def verify_plan(g,ctx,p,matrix=None):
 blocks,inst,phi,outs,tags,stag=g;root,C,owner,preds=ctx
 h,b,e,iv,acc,cmp,kind,w,N,final,X,Y,res=p;n=len(inst);B=len(blocks)
 need(h<B and b<B and e<B and len({h,b,e})==3,'plan block bounds/distinctness')
 need(h in preds and b in preds and e in preds,'plan reachability')
 need(blocks[h][2:4]==(b,e) and blocks[b][2:4]==(h,NONE),'plan two-block shape')
 need(preds[b]=={h} and len(preds[h]-{b})==1 and b in preds[h],'plan entry/backedge proof')
 pre=next(iter(preds[h]-{b}));need(kind in (1,2,3,5) and w in (32,64) and res==0,'plan kind/width/reserved')
 need(all(0<q<len(stag) and root(q)==q for q in (iv,acc,cmp)),'plan root IDs')
 need(stag[iv]==1 and stag[cmp]==1 and stag[acc] in ((1,4) if w==32 else (2,3)),'plan operand types')
 retained={root(q) for q in phi[h] if q and root(q)==q};need(retained=={iv,acc},'plan retained PHIs')
 ivars=[i for i,q in enumerate(phi[h]) if q==iv];avars=[i for i,q in enumerate(phi[h]) if q==acc]
 need(len(ivars)==len(avars)==1,'plan PHI provenance');vi,va=ivars[0],avars[0]
 term=inst[blocks[h][1]-1];need(term[0]==8 and root(term[2])==cmp,'plan branch predicate')
 need(cmp<=n and owner[cmp]==h,'plan comparison definition')
 op,d,a,z,_=inst[cmp-1];need(op==12 and root(a)==iv and root(z) in C,'plan signed induction condition')
 start=root(outs[pre][vi]);need(start in C,'plan induction entry is not constant')
 lo,hi=signed32(C[start]),signed32(C[root(z)])
 back=root(outs[b][vi]);need(0<back<=n and owner[back]==b,'plan induction backedge')
 op,d,a,z,_=inst[back-1]
 need(op==2,'plan induction addition')
 step=C.get(root(z)) if root(a)==iv else C.get(root(a)) if root(z)==iv else None
 need(step is not None and 1<=step<=2147483647,'plan positive signed-i32 stride')
 trip=max((hi-lo+step-1)//step,0);last=lo+trip*step
 need(last<=2147483647 and (N,final)==(trip,last&0xffffffff),'plan trip/final counter/overflow')
 for pc in range(blocks[h][0],blocks[h][1]):
  op,d,a,z,_=inst[pc];need(op in (8,11) or d==cmp or d in C,'effect/computation in header')
 safe={1,2,3,4,7,11,19,20,21,22,23,25,26,27,28,29,30,34,41}
 for pc in range(blocks[b][0],blocks[b][1]):
  op,d,a,z,_=inst[pc]
  need(op in safe or d in C,'effect or unsupported operation in body')
  if op in (22,23,29,30,34,41):need(root(z) in C and C[root(z)]<w,'unproved shift safety')
  if d and d not in C and op!=11 and d!=back:need(stag[d]==stag[acc],'body arithmetic type')
 def escaping(q):
  q=root(q);return q and q not in C and q<=n and owner[q]==b
 for pc,(op,d,a,z,_) in enumerate(inst):
  if owner[pc+1]!=b and op!=11:need(not any(escaping(q) for q in (a,z) if q),'escaping body definition')
 for i,bb in enumerate(blocks):
  if i!=b and bb[4]:need(not any(escaping(q) for q in outs[i] if q),'escaping body outgoing map')
 mask=(1<<w)-1;memo={acc:('poly',1,0)}
 target=root(outs[b][va]);needed=set();todo=[target]
 while todo:
  q=root(todo.pop())
  if q in memo or q in C or q in needed:continue
  need(0<q<=n and owner[q]==b,'recurrence depends on external state')
  needed.add(q);_,_,a,z,_=inst[q-1];todo.extend((a,z))
 def value(q):
  q=root(q)
  if q in C:return ('poly',0,C[q]&mask)
  need(q in memo,'non-topological recurrence dependency')
  return memo[q]
 # Ordinary SSA definitions are ordered within the one body block; an
 # explicit worklist avoids Python recursion limits at the 1024-record cap.
 for q in sorted(needed):
  op,_,a,z,_=inst[q-1];lhs=value(a);rhs=value(z)
  if op in (2,3,4):
   need(lhs[0]==rhs[0]=='poly','non-polynomial arithmetic');_,m,A=lhs;_,k,D=rhs
   if op==2:ans=('poly',(m+k)&mask,(A+D)&mask)
   elif op==3:ans=('poly',(m-k)&mask,(A-D)&mask)
   else:need(m*k==0,'nonlinear recurrence');ans=('poly',(m*D+k*A)&mask,(A*D)&mask)
  elif op in (19,20,21,26,27,28):ans=gf_bitop(lhs,rhs,op,w)
  elif op in (22,23,29,30,34,41):
   need(rhs[0]=='poly' and rhs[1]==0 and rhs[2]<w,'shift count');k=rhs[2];rows,c=gf_form(lhs,w);mask=(1<<w)-1
   if op in (22,29):ans=('gf',(0,)*k+rows[:w-k],(c<<k)&mask)
   elif op in (23,30):
    sc=c-(1<<w) if c>=1<<(w-1) else c
    ans=('gf',rows[k:]+(rows[-1],)*k,(sc>>k)&mask)
   else:ans=('gf',rows[k:]+(0,)*k,c>>k)
  else:raise ValueError('unsupported recurrence definition')
  memo[q]=ans
 source=value(target)
 derived=power(source,N,w) if source[0]=='poly' else gf_power(source,N,w)
 need(Y<=mask and (kind==3 or X<=mask),'plan coefficient width')
 if kind==3:
  need(matrix is not None and len(matrix)==w and N>=128,'matrix proposal/domain')
  work=sum(inst[pc][0] not in (7,11) and inst[pc][1] not in C and inst[pc][1]!=back for pc in range(blocks[b][0],blocks[b][1]))
  need(N*(work+3)>=16*w+64,'matrix profitability budget')
  need(all(q<=mask for q in matrix),'matrix column width')
  rows=tuple(sum(((matrix[j]>>i)&1)<<j for j in range(w)) for i in range(w))
  claimed=('gf',rows,Y)
 elif kind==1:claimed=('poly',X,Y)
 elif kind==2:claimed=('bits',tuple((i,((Y>>i)&1)) if (X>>i)&1 else (-1,(Y>>i)&1) for i in range(w)))
 else:need(X<w and Y==0,'plan rotate count');claimed=('bits',tuple(((i-X)%w,0) for i in range(w)))
 if derived[0]==claimed[0]=='poly':need(derived==claimed,'affine result formula')
 else:need(gf_form(derived,w)==gf_form(claimed,w),'bit-linear result formula')
 return {'header':h,'body':b,'kind':kind,'width':w,'stride':step,'trip_count':N,'final_counter':final}

def verify(ssa,regs,loops):
 g=graph(ssa);ctx=context(g,regs)
 need(len(loops)>=24,'truncated loop header');magic,ver,n,b,num=struct.unpack_from('<8s4I',loops)
 need(magic==b'KLOP297!' and ver in (1,2) and (n,b)==(len(g[1]),len(g[0])),'loop header identity')
 need(num<=b and len(loops)>=24+72*num,'loop packet length/count')
 ps=[struct.unpack_from('<8I5Q',loops,24+72*i) for i in range(num)]
 need([p[0] for p in ps]==sorted({p[0] for p in ps}),'duplicate/unsorted plans')
 need(len({p[1] for p in ps})==num,'shared skipped body')
 matrices=[];offset=24+72*num
 for p in ps:
  if p[6]==3:
   need(ver==2 and p[7] in (32,64) and p[10]==offset,'matrix appendix version/offset/order')
   size=p[7]*8;need(offset+size<=len(loops),'truncated matrix appendix')
   matrices.append(struct.unpack_from('<'+str(p[7])+'Q',loops,offset));offset+=size
  else:matrices.append(None)
 need(offset==len(loops),'trailing/overlapping loop data')
 return [verify_plan(g,ctx,p,matrix) for p,matrix in zip(ps,matrices)]

def main():
 if len(sys.argv)!=4:raise ValueError('usage: verify_loop_summaries298.py GRAPH.kssa ALLOC.kreg LOOPS.klop')
 result=verify(*(Path(p).read_bytes() for p in sys.argv[1:]));print(json.dumps({'verified_loop_summaries':result},indent=2))
if __name__=='__main__':
 try:main()
 except (ValueError,OSError,struct.error) as e:print('verification failed: '+str(e),file=sys.stderr);sys.exit(2)
