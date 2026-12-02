#!/usr/bin/env python3
"""Development-only differential tests, external GCC/Clang oracle not Kru runtime."""
import pathlib,subprocess,tempfile,random,csv
root=pathlib.Path(__file__).resolve().parents[2]
rng=random.Random(121)
choices={'i32':[-2147483648,-2147483647,-1,0,1,2147483647],'u32':[0,1,2147483647,2147483648,4000000000,4294967295]}
rows=[]
with tempfile.TemporaryDirectory(prefix='kru-r121-random-') as temp:
 p=pathlib.Path(temp)
 for i in range(100):
  a,b=rng.choice(['i32','u32']),rng.choice(['i32','u32'])
  x,y=rng.choice(choices[a]+[rng.randint(-2147483648,2147483647) if a=='i32' else rng.randrange(2**32)]),rng.choice(choices[b]+[rng.randint(-2147483648,2147483647) if b=='i32' else rng.randrange(2**32)])
  kt=lambda t: 'i32' if t=='i32' else 'u32'
  lit=lambda v,t: str(v)+('u32' if t=='u32' else '')
  src=f'''struct Pair {{ left:{a}, right:{b} }}
fn make(a:{a},b:{b})->Pair {{ let p:=Pair{{left:a,right:b}};ret p }}
fn copy(p:Pair)->Pair {{ ret make(p.left,p.right) }}
fn first(p:Pair)->{a} {{ ret p.left }}
fn second(p:Pair)->{b} {{ ret p.right }}
pub fn main()->i32 {{
  let p:=copy(make({lit(x,a)},{lit(y,b)}))
  assert_equal(p.left,{lit(x,a)})
  assert_equal(p.right,{lit(y,b)})
  assert_equal(first(p),{lit(x,a)})
  assert_equal(second(make({lit(x,a)},{lit(y,b)})),{lit(y,b)})
  assert_equal(make({lit(x,a)},{lit(y,b)}).left,{lit(x,a)})
  ret 0
}}
'''
  cf=lambda t: 'int32_t' if t=='i32' else 'uint32_t'
  csrc=f'''#include <stdint.h>
typedef struct {{ {cf(a)} left; {cf(b)} right; }} Pair;
__attribute__((noinline)) Pair make({cf(a)} a,{cf(b)} b){{Pair p={{a,b}};return p;}}
__attribute__((noinline)) Pair copy(Pair p){{return make(p.left,p.right);}}
__attribute__((noinline)) {cf(a)} first(Pair p){{return p.left;}}
__attribute__((noinline)) {cf(b)} second(Pair p){{return p.right;}}
int main(void){{Pair p=copy(make({x},{y})); return !(p.left=={x} && p.right=={y} && first(p)=={x} && second(make({x},{y}))=={y});}}
'''
  (p/'p.kru').write_text(src);(p/'p.c').write_text(csrc)
  subprocess.run([str(root/'kru'),'fast-build',str(p/'p.kru'),str(p/'p.kru.elf')],check=True,stdout=subprocess.DEVNULL)
  subprocess.run([str(p/'p.kru.elf')],check=True)
  for compiler in ('gcc','clang'):
   subprocess.run([compiler,'-std=c11','-O2','-fno-lto',str(p/'p.c'),'-o',str(p/f'p.{compiler}.elf')],check=True,stdout=subprocess.DEVNULL,stderr=subprocess.PIPE)
   subprocess.run([str(p/f'p.{compiler}.elf')],check=True)
  rows.append([i,a,b,x,y,'PASS','PASS','PASS'])
 with (root/'evidence/r121/randomized_oracle.csv').open('w',newline='') as out:
  writer=csv.writer(out);writer.writerow(['case','first_type','second_type','first_value','second_value','kru','gcc','clang']);writer.writerows(rows)
 print(f'R121 differential: {len(rows)} Kru / GCC -O2 / Clang -O2 paired-return programs PASS')
