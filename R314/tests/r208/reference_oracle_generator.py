from pathlib import Path
from random import Random
ROOT=Path(__file__).resolve().parent; mask=(1<<64)-1; sign=1<<63; inf=0x7ff0000000000000
rng=Random(208)
values=[0,sign,1,sign|1,inf,sign|inf,inf-1,sign|inf-1,0x10000000000000,sign|0x10000000000000,0xfffffffffffff,sign|0xfffffffffffff,inf+1,sign|inf+1,0x7ff8000000000000,0xfff8000000000000,0x7ff0000000000001,0xfff0000000000001,0x3ff0000000000000,0xbff0000000000000,0x8000000000000002,0x0000000000000002,0x400921fb54442d18,0xc00921fb54442d18]
values += [rng.getrandbits(64) for _ in range(56)]
def is_nan(x):return (x&inf)==inf and (x&((1<<52)-1))!=0
def up(x):
 if is_nan(x) or x==inf:return x
 if x&~sign==0:return 1
 return (x-1 if x&sign else x+1)&mask
def down(x):
 if is_nan(x) or x==(sign|inf):return x
 if x==0:return sign|1
 return (x+1 if x&sign else x-1)&mask
def normal(x):return 0<(x&inf)<inf
def subnormal(x):return (x&inf)==0 and (x&(inf-1))!=0
def zero(x):return (x&~sign)==0
def key(x):return ((~x)&mask) if x&sign else (x|sign)
def clz(x,width):return width-x.bit_length()
# each file contains runtime argument tests, not merely constants local to a block.
for k in range(8):
 ss=['fn main()->i32 {']
 cases=values[k*10:(k+1)*10]
 for j,x in enumerate(cases):
  idx=k*10+j
  expr=f'f64bits({x})'
  tests=[(f'bits64(rtup({expr}))',up(x)),(f'bits64(rtdown({expr}))',down(x)),(f'rnorm({expr})',int(normal(x))),(f'rsub({expr})',int(subnormal(x))),(f'rzero({expr})',int(zero(x)))]
  y=values[(idx*11+13)%len(values)]
  tests.append((f'rtotal({expr},f64bits({y}))',int(key(x)<=key(y))))
  for z,(exp,value) in enumerate(tests):
   ss.append(f'  if {exp}!={value} {{ret {(idx*6+z)%250+1};}}')
 ss += ['  ret 208;', '}','fn rtup(v:f64)->f64 {ret nextup64(v);}', 'fn rtdown(v:f64)->f64 {ret nextdown64(v);}','fn rnorm(v:f64)->i32 {ret isnormal64(v);}','fn rsub(v:f64)->i32 {ret issubnormal64(v);}','fn rzero(v:f64)->i32 {ret iszero64(v);}', 'fn rtotal(a:f64,b:f64)->i32 {ret totalorder64(a,b);}' ]
 (ROOT/f'ieee_{k}.kru').write_text('\n'.join(ss)+'\n')
clzvals32=[0,1,2,3,0xffffffff,0x80000000,0x7fffffff,0x01000000,0x10000000]+[rng.getrandbits(32) for _ in range(24)]
clzvals64=[0,1,2,3,mask,sign,sign-1,0x0100000000000000,0x1000000000000000]+[rng.getrandbits(64) for _ in range(24)]
ss=['fn main()->i32 {']
for idx,(x,y) in enumerate(zip(clzvals32,clzvals64)):
 ss.append(f'  if c32({x})!={clz(x,32)} {{ret {idx+1};}}')
 ss.append(f'  if c64({y})!={clz(y,64)} {{ret {idx+70};}}')
ss += ['  ret 208;', '}', 'fn c32(v:u32)->i32 {ret clz32(v);}', 'fn c64(v:u64)->i32 {ret clz64(v);}']
(ROOT/'clz.kru').write_text('\n'.join(ss)+'\n')
print('wrote',len(values),'IEEE case vectors and',len(clzvals64)*2,'CLZ case vectors')
