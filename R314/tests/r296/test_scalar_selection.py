#!/usr/bin/env python3
"""Independent full-width arithmetic/compare/trap oracles for R296 selection.
Every case also checks canonical SSA and physical-location proofs, stack-only
execution, retained R294, and (separately) the actual retained R295 binary.
"""
from pathlib import Path
import importlib.util,json,tempfile,time
ROOT=Path(__file__).resolve().parents[2]
spec=importlib.util.spec_from_file_location('alloc295',ROOT/'tests/r295/test_register_allocation.py');m=importlib.util.module_from_spec(spec);spec.loader.exec_module(m)
OLD=list((ROOT/'.kru-releases').glob('r295-*'));assert len(OLD)==1
COUNT={'cases':0,'r295_executions':0,'assertions':0}

def check(c,why):
 COUNT['assertions']+=1
 if not c:raise AssertionError(why)

def case(d,name,code,want,inputs=(b'',),raw=False):
 src,exe,graph,g=m.audited_case(d,name,code,want,inputs,raw,legacy=not raw)
 old=d/(name+'.r295.elf');p=m.base.run([OLD[0]/'kru','cfg-native',src,old]);check(p.returncode==0,(name,p.stderr))
 wants=want if isinstance(want,list) else [want]*len(inputs)
 for data,w in zip(inputs,wants):
  w=(w,b'') if isinstance(w,int) else w
  p=m.base.run([old],data);check((p.returncode,p.stdout)==w,(name,'R295',p.returncode,p.stdout,w));COUNT['r295_executions']+=1
 COUNT['cases']+=1

def fmt(v,w,signed):
 v&=(1<<w)-1
 return str(v-(1<<w) if signed and v>=1<<(w-1) else v)

def main():
 t=time.perf_counter()
 with tempfile.TemporaryDirectory(prefix='kru-r296-select-') as td:
  d=Path(td)
  for ty,w,sgn,seeds in [('i32',32,True,[0x12345678,-2000000011]),('u32',32,False,[0x89abcdef,0xe1234567]),('i64',64,True,[0x123456789abcdef,-0x23456789abcdef]),('u64',64,False,[0x8123456789abcdef,0xfedcba9876543210])]:
   mask=(1<<w)-1
   constants=[0,1,-1,127,128,-128,2147483647,2147483648,4294967295]
   if w==64:constants += [4294967296,-2147483648]
   for op in ['+','-','*','&','^','|']:
    for ci,c in enumerate(constants):
     for left in [False,True]:
      expr=(fmt(c,w,sgn)+op+'x') if left else ('x'+op+fmt(c,w,sgn))
      expected=[]
      for seed in seeds:
       a,b=((c&mask,seed&mask) if left else (seed&mask,c&mask))
       z={'+':lambda:a+b,'-':lambda:a-b,'*':lambda:a*b,'&':lambda:a&b,'^':lambda:a^b,'|':lambda:a|b}[op]()&mask
       expected.append(fmt(z,w,sgn))
      code=f'fn main()->i32{{let a:i32=getc();var x:{ty}={fmt(seeds[0],w,sgn)};if a>0{{x={fmt(seeds[1],w,sgn)};}}let y:{ty}=({expr});if a>0{{if y=={expected[1]}{{putc(65);ret 19;}}}}else{{if y=={expected[0]}{{putc(65);ret 19;}}}}putc(66);ret 7;}}'
      case(d,f'a{ty}{ord(op)}_{ci}_{int(left)}',code,(19,b'A'),inputs=[b'\0',b'\1'])
   for op in ['<<','>>']:
    for k in [0,1,7,w-1,w,w+1]:
     want=[]
     for seed in seeds:
      if k>=w:want.append((101,b'P'));continue
      x=seed&mask
      z=(x<<k)&mask if op=='<<' else ((x-(1<<w) if sgn and x>=1<<(w-1) else x)>>k)&mask
      want.append(fmt(z,w,sgn))
     if k>=w:
      code=f'fn main()->i32{{let a:i32=getc();var x:{ty}={fmt(seeds[0],w,sgn)};if a>0{{x={fmt(seeds[1],w,sgn)};}}putc(80);let y:{ty}=x{op}{k};ret 7;}}'
      expected=(101,b'P')
     else:
      code=f'fn main()->i32{{let a:i32=getc();var x:{ty}={fmt(seeds[0],w,sgn)};if a>0{{x={fmt(seeds[1],w,sgn)};}}let y:{ty}=x{op}{k};if a>0{{if y=={want[1]}{{ret 19;}}}}else{{if y=={want[0]}{{ret 19;}}}}ret 7;}}'
      expected=19
     case(d,f's{ty}{op[0]}{k}',code,expected,inputs=[b'\0',b'\1'])
   for op in ['<','>','<=','>=','==','!=']:
    for ci,c in enumerate([0,-1,128,2147483648,4294967295]):
     for left in [False,True]:
      cvalue=int(fmt(c,w,sgn));wants=[]
      for seed in seeds:
       x=int(fmt(seed,w,sgn));a,b=(cvalue,x) if left else (x,cvalue)
       z={'<':a<b,'>':a>b,'<=':a<=b,'>=':a>=b,'==':a==b,'!=':a!=b}[op]
       wants.append((19,b'A') if z else (7,b'B'))
      expr=('c'+op+'x') if left else ('x'+op+'c')
      code=f'fn main()->i32{{let a:i32=getc();var x:{ty}={fmt(seeds[0],w,sgn)};if a>0{{x={fmt(seeds[1],w,sgn)};}}let c:{ty}={fmt(c,w,sgn)};if ({expr}){{putc(65);ret 19;}}putc(66);ret 7;}}'
      case(d,f'c{ty}{ci}_{op.replace("=","e").replace("<","l").replace(">","g").replace("!","n")}_{int(left)}',code,wants,inputs=[b'\0',b'\1'])
  case(d,'boolean_reused','fn main()->i32{let a:i32=getc();let b:bool=a<4;var x:i32=0;if b{x=x+1;}if b{x=x+2;}ret x;}',[3,0],inputs=[b'\1',b'\5'])
  case(d,'invalid_constant_dead_result','fn main()->i32{let a:i32=getc();if a>0{putc(65);let dead:u32=1<<32;}ret 7;}',[(7,b''),(101,b'A')],inputs=[b'\0',b'\1'])
  case(d,'variable_wide_shift','fn main()->i32{let a:i32=getc();var n:u64=3;if a>0{n=64;}let y:u64=1<<n;if y>0{ret 7;}ret 9;}',[7,101],inputs=[b'\0',b'\1'])
  # A BRZ with a backedge predecessor cannot reuse the flags of a preceding
  # comparison in another block, even when it is that value's sole use.
  rs=[(43,0,0,0,0),(1,1,0,0,10),(1,3,0,0,0),(1,4,0,0,3),(1,5,0,0,1),
      (12,2,0,1,0),(8,0,2,0,13),(38,6,1,0,0),(2,3,3,5,0),(12,7,3,4,0),
      (8,0,7,0,13),(7,0,0,0,6),(7,0,0,0,13),(6,3,0,0,0)]
  case(d,'branch_leader_flags',m.base.ir_packet(rs,[1]*8),[(3,b'\n\n\n'),(0,b'')],inputs=[b'\1',b'\20'],raw=True)
 print(json.dumps({'release':'R296','selection':COUNT,'allocation_checks':m.COUNTS,'elapsed_seconds':round(time.perf_counter()-t,3)},indent=2))
if __name__=='__main__':main()
