#!/usr/bin/env python3
"""R248 recursion, wide float, control-flow legality. Host-side oracle only."""
import pathlib,random,struct,subprocess,sys,tempfile
ROOT=pathlib.Path(__file__).resolve().parents[2]
sys.path.insert(0,str(ROOT/'tests/r247'))
from test_wide_calls import packet,rec

def run(d,name,funcs,want=0,bad=False):
 x=d/(name+'.krir32');y=d/(name+'.elf');x.write_bytes(packet(funcs));y.unlink(missing_ok=True)
 p=subprocess.run([ROOT/'kru','wide-native',x,y],capture_output=True,timeout=30)
 if bad:
  assert p.returncode!=0 and not y.exists(),(name,p.returncode,p.stderr)
  return
 assert p.returncode==0,(name,p.returncode,p.stderr)
 got=subprocess.run([y],timeout=30)
 assert got.returncode==(want&255),(name,got.returncode,want)

def main(n):return ([rec(1,0,imm=n),rec(5,1,1,0,1),rec(6,1)],1,[],[1,1])
def fn(start,callee):
 return ([rec(1,1,imm=1),rec(1,2,imm=0),rec(3,3,0,1),rec(1,4,imm=0),
          rec(1,5,imm=0),rec(1,6,imm=1),rec(8,a=0,imm=start+9),
          rec(5,5,callee,3,1),rec(2,4,5,6),rec(6,4)],1,[1],[1]*7)
def high(x):return struct.unpack('<I',struct.pack('<d',x)[4:])[0]
def srcrun(d,name,source,want):
 src=d/(name+'.kru');out=d/(name+'.elf');src.write_text(source);out.unlink(missing_ok=True)
 p=subprocess.run([ROOT/'kru','wide-native',src,out],capture_output=True,timeout=20)
 assert p.returncode==0,(name,p.stderr)
 q=subprocess.run([out],timeout=30)
 assert q.returncode==(want&255),(name,q.returncode,want)

def main_test():
 rng=random.Random(248248);total=0
 with tempfile.TemporaryDirectory(prefix='r248-') as t:
  d=pathlib.Path(t)
  for i in range(70):
   n=rng.randrange(0,1600);run(d,'direct-'+str(i),[main(n),fn(3,1)],n);total+=1
  for i in range(50):
   n=rng.randrange(0,1200);run(d,'mutual-'+str(i),[main(n),fn(3,2),fn(13,1)],n);total+=1
  print('PASS 120 self/mutual recursion runs',flush=True)
  for n in (0,1,12,100,1000,12000):
   srcrun(d,'source-'+str(n),'fn count(n:i32)->i32 {if n == 0 {ret 0;} ret 1+count(n-1);}\n'
           +f'fn main()->i32 {{ret count({n});}}\n',n);total+=1
  srcrun(d,'tail-100k','fn tail(n:i32)->i32 {if n == 0 {ret 42;} ret tail(n-1);}\n'
         'fn main()->i32 {ret tail(100000);}\n',42);total+=1
  srcrun(d,'float-source','fn twice(x:f64)->f64 {ret x * float64(2);}\n'
         'fn main()->i32 {ret twice(float64(4)) == float64(8);}\n',1);total+=1
  print('PASS 8 source-level recursion/float, including stack-to-mmap and 100K tail calls',flush=True)
  for op,a,b,correct in ((44,1.5,2.0,3.5),(45,3.5,2.0,1.5),
                          (46,1.5,2.0,3.0),(47,3.0,2.0,1.5)):
   body=[rec(25,0,imm=high(a)),rec(25,1,imm=high(b)),rec(5,2,1,0,2),
         rec(25,3,imm=high(correct)),rec(57,4,2,3),rec(6,4)]
   helper=[rec(op,2,0,1),rec(6,2)]
   run(d,'float-op-'+str(op),[(body,1,[],[10,10,10,10,1]),(helper,10,[10,10],[10,10,10])],1);total+=1
  for i,(op,a,b,want) in enumerate(((57,1.,1.,1),(57,1.,2.,0),(58,1.,2.,1),(58,2.,1.,0),
            (59,1.,1.,1),(57,float('nan'),float('nan'),0),(58,float('nan'),2.,0),
            (59,float('nan'),2.,0),(57,-0.,0.,1))):
   run(d,'float-compare-'+str(i),[([rec(25,0,imm=high(a)),rec(25,1,imm=high(b)),
      rec(op,2,0,1),rec(6,2)],1,[],[10,10,1])],want);total+=1
  print('PASS 13 float arithmetic/call/ordered comparison edge cases',flush=True)
  # A record skipped by a branch cannot be considered defined at its target.
  bad=[([rec(1,0,imm=0),rec(8,a=0,imm=3),rec(1,1,imm=7),rec(6,1)],1,[],[1,1])]
  run(d,'skipped-definition',bad,bad=True);total+=1
  bad=[([rec(25,0,imm=high(1.)),rec(8,a=0,imm=2),rec(6,0)],10,[],[10])]
  run(d,'branch-on-f64',bad,bad=True);total+=1
  bad=[([rec(25,0,imm=high(1.)),rec(1,1,imm=2),rec(2,2,0,1),rec(6,2)],10,[],[10,1,10])]
  run(d,'integer-op-on-f64',bad,bad=True);total+=1
  print('PASS 3 type/CFG safety rejections',flush=True)
 print('R248 SUITE PASS',total,'groups',flush=True)
if __name__=='__main__':main_test()
