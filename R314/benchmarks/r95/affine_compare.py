#!/usr/bin/env python3
"""Matched affine API comparison, plus original 2M-step LCG (no restricted C optimization)."""
import hashlib,json,os,platform,random,statistics as S,subprocess,tempfile,time
from pathlib import Path
ROOT=Path(__file__).resolve().parents[2]
EXPECTED=(13949057,2834811522,1360706691)
assert sum(EXPECTED)>0
SRC=f'''use std::math::u32::affine_advance as advance;
pub fn main()->i32 {{
 let seed := cast<u32>(argc());
 let result := advance(seed,1664525u32,1013904223u32,2000000u32);
 if seed == 1u32 {{assert_equal(result,{EXPECTED[0]}u32)}}
 if seed == 2u32 {{assert_equal(result,{EXPECTED[1]}u32)}}
 if seed == 3u32 {{assert_equal(result,{EXPECTED[2]}u32)}}
 ret 0
}}
'''
CSRC=f'''#include <stdint.h>
static uint32_t advance(uint32_t x,uint32_t a,uint32_t b,uint32_t n) {{
 uint32_t r=x,mul=a,add=b;
 while(n){{if(n&1)r=r*mul+add;add=add*(mul+1);mul=mul*mul;n>>=1;}}
 return r;
}}
int main(int argc,char**argv){{(void)argv;unsigned s=argc;
 unsigned r=advance(s,1664525u,1013904223u,2000000u);
 if(s==1 && r!={EXPECTED[0]}u)return 100;
 if(s==2 && r!={EXPECTED[1]}u)return 100;
 if(s==3 && r!={EXPECTED[2]}u)return 100;
 return 0;
}}
'''
CLOOP=f'''#include <stdint.h>
int main(int argc,char**argv){{(void)argv;uint32_t x=(uint32_t)argc;
 for(int i=0;i<2000000;i++) x=x*1664525u+1013904223u;
 if(argc==1 && x!={EXPECTED[0]}u)return 100;
 if(argc==2 && x!={EXPECTED[1]}u)return 100;
 if(argc==3 && x!={EXPECTED[2]}u)return 100;
 return 0;
}}
'''
KLOOP=f'''pub fn main()->i32 {{
 let seed := cast<u32>(argc());
 var x := seed;
 var i := 0;
 while i < 2000000 {{x = x*1664525u32+1013904223u32; i=i+1;}}
 if seed == 1u32 {{assert_equal(x,{EXPECTED[0]}u32)}}
 if seed == 2u32 {{assert_equal(x,{EXPECTED[1]}u32)}}
 if seed == 3u32 {{assert_equal(x,{EXPECTED[2]}u32)}}
 ret 0
}}
'''
with tempfile.TemporaryDirectory(prefix='kru-r95-affine-') as temp:
 p=Path(temp)
 src={'kru_affine':(SRC,'kru'),'kru_loop':(KLOOP,'kru'),'gcc_affine':(CSRC,'c'),'gcc_loop':(CLOOP,'c'),'clang_affine':(CSRC,'c'),'clang_loop':(CLOOP,'c')}
 binaries={}
 for name,(txt,kind) in src.items():
  path=p/(name+'.'+kind);path.write_text(txt);exe=p/name
  command=([str(ROOT/'kru'),'build',str(path),str(exe)] if kind=='kru' else [name.split('_')[0],'-O2','-std=c11',str(path),'-o',str(exe)])
  subprocess.run(command,cwd=ROOT,check=True,stdout=subprocess.PIPE,stderr=subprocess.PIPE)
  binaries[name]=exe
 rng=random.Random(0x9555);trials={k:[] for k in binaries}
 for warm in range(3):
  for k,binary in binaries.items():subprocess.run([str(binary)]+(['x']*(warm%3)),check=True,stdout=subprocess.PIPE,stderr=subprocess.PIPE)
 for t in range(15):
  order=list(binaries);rng.shuffle(order)
  for k in order:
   cmd=[str(binaries[k])]+(['x']*(t%3))
   start=time.perf_counter_ns()
   subprocess.run(cmd,check=True,stdout=subprocess.PIPE,stderr=subprocess.PIPE)
   trials[k].append((time.perf_counter_ns()-start)/1e6)
 data={'host':platform.processor(),'machine':platform.machine(),'trials':15,'warmups':3,'workload':'2,000,000 u32 affine LCG updates, seed based on argc; full-width result checked',
       'timing':'fresh-process wall, warm OS cache; shared host, not CPU-cycle benchmark',
       'median_ms':{k:round(S.median(v),5) for k,v in trials.items()},
       'min_ms':{k:round(min(v),5) for k,v in trials.items()},
       'generated_elf_bytes':{k:v.stat().st_size for k,v in binaries.items()},
       'source_sha256':{k:hashlib.sha256(txt.encode()).hexdigest() for k,(txt,_) in src.items()}}
 folder=ROOT/'docs/verification/r95';folder.mkdir(parents=True,exist_ok=True)
 (folder/'affine-benchmark.json').write_text(json.dumps(data,indent=2)+'\n')
 print(json.dumps(data,indent=2))
