import os
R=__import__("pathlib").Path(__file__).resolve().parents[3]
from pathlib import Path
import subprocess as S,struct as T,json,hashlib,argparse
D=Path(os.environ.get('KRU_REVIEW_WORK',str(R/'build/r139-independent-review')));P=argparse.ArgumentParser();P.add_argument('--ssa',type=Path,default=R/'compiler/prebuilt/kru-ssa37.elf');P.add_argument('--compare',action='store_true');a=P.parse_args()
D.mkdir(parents=True,exist_ok=True)
def rec(op,d=0,x=0,y=0,imm=0):return T.pack('<BBBBI',op,d,x,y,imm)
def hir(functions):
 n=sum(map(len,functions));nf=len(functions);header=b'KRHIR059'+T.pack('<II',nf,n);start=0
 for f in functions:header+=T.pack('<HHBBBB',start,len(f),1,0,0,0);start+=len(f)
 return header+b''.join(b''.join(f) for f in functions)+b'KRHTYP59'+T.pack('<II',nf,n)+bytes([3])*nf+b''.join(bytes([3,3,3])+bytes(253) for _ in functions)
cases={}
for size in (63,64,65,127,128,129,255,256,257,510,511):
 # All branches feed the same final return, including predecessor word boundaries.
 body=[rec(1,1,imm=7)]+[rec(8,x=0,imm=size-1) for _ in range(size-2)]+[rec(6,1)]
 cases['fan_in_'+str(size)]=hir([body])
for pairs in (31,32,33,63,64,65,127,128,200):
 # Each join input has a separate SSA definition of one mutable variable.
 body=[rec(1,1,imm=7)]
 for i in range(pairs):body += [rec(1,1,imm=i+11),rec(8,x=0,imm=2*pairs+1)]
 body += [rec(6,1)];cases['phi_fan_in_'+str(pairs)]=hir([body])
for nodes in (63,64,65,127,128,255,256,510,511):
 body=[rec(1,1,imm=7)]+[rec(11,1,0) for _ in range(nodes-3)]+[rec(8,x=0,imm=1),rec(6,1)]
 cases['backedge_'+str(nodes)]=hir([body])
# Sixty-four separate function entry nodes exercise synthetic predecessor511.
cases['64_synthetic_entries']=hir([[rec(11,1,0),rec(6,1)] for _ in range(64)])
rows=[]
for label,b in cases.items():
 (D/(label+'.hir')).write_bytes(b);p=S.run([a.ssa],input=b,capture_output=True,timeout=20)
 assert p.returncode==0,(label,p.returncode,p.stderr)
 saved=D/(label+'.before.ssa')
 if a.compare:assert saved.read_bytes()==p.stdout,(label,'SSA byte mismatch')
 else:saved.write_bytes(p.stdout)
 q=S.run([a.ssa],input=p.stdout,capture_output=True,timeout=20)
 # Very large PHI lowering may hit documented Machine capacity. Compare exact
 # status/output on both implementations as well as canonical SSA bytes.
 mach=D/(label+'.before.machine');status=D/(label+'.before.status')
 if a.compare:assert mach.read_bytes()==q.stdout and int(status.read_text())==q.returncode,(label,'machine mismatch')
 else:mach.write_bytes(q.stdout);status.write_text(str(q.returncode))
 assert q.returncode>=0 and (q.returncode==0 or not q.stdout),(label,'crash/partial')
 rows.append({'label':label,'ssa_bytes':len(p.stdout),'ssa_sha256':hashlib.sha256(p.stdout).hexdigest(),'machine_status':q.returncode,'machine_bytes':len(q.stdout)})
(D/('graph-after.json' if a.compare else 'graph-before.json')).write_text(json.dumps({'checks':len(rows),'rows':rows},indent=2));print(json.dumps({'checks':len(rows),'machine_accept':sum(r['machine_status']==0 for r in rows),'machine_capacity_reject':sum(r['machine_status']!=0 for r in rows),'comparison':a.compare}))
