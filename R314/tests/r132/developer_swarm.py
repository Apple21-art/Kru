#!/usr/bin/env python3
"""R132 adversarial simulated-developer workloads (DEVELOPMENT ONLY).

Runs native Kru compiler without host build dependencies; GCC/Clang are
independent references for deliberately shared integer semantics.
Never calls GCC/Clang to build Kru programs. Bounded deterministic seeds,
timeouts, full-width expectations, and machine-readable failures.
"""
import argparse
from concurrent.futures import ThreadPoolExecutor, as_completed
import hashlib
import json
import os
from pathlib import Path
import random
import shutil
import subprocess
import tempfile
import time

ROOT=Path(__file__).resolve().parents[2]
KRU=ROOT/'kru'
MASK=(1<<64)-1
TYPES=('i32','u32','i64','u64')
VALUE={
 'i32': [(-2147483647,-1,0,2147483647)],
 'u32': [(0,1,2147483648,4294967295)],
 'i64': [(-9223372036854775807,-1,0,9223372036854775807)],
 'u64': [(0,1,9223372036854775808,18446744073709551615)]}

def literal(v,ty,lang):
    if lang=='kru':
        if v<0 and ty=='i32':return str(v)+'i32'
        return str(v)+ty
    if ty=='u64':return str(v)+'ULL'
    if ty=='i64':return str(v)+'LL'
    if ty=='u32':return str(v)+'U'
    return str(v)

def run(cmd, *, timeout=12, env=None):
    try:
        p=subprocess.run([str(x) for x in cmd],capture_output=True,timeout=timeout,env=env)
        return {'code':p.returncode,'stdout':p.stdout[:512].hex(), 'stderr':p.stderr[:512].decode('utf-8','replace'),
                'timeout':False}
    except subprocess.TimeoutExpired:
        return {'code':None,'stdout':'','stderr':'timeout','timeout':True}

def mk_arithmetic(index,r):
    x=r.getrandbits(64)
    ksrc=['fn calculate(x:u64)->u64{var t:=x;']
    csrc=['#include <stdint.h>\nstatic uint64_t calculate(uint64_t x){uint64_t t=x;']
    value=x
    ops=[]
    for j in range(r.randint(3,8)):
        op=r.choice(('+','-','*','^','&','|','<<','>>'))
        n=r.randint(0,31) if op in ('<<','>>') else r.getrandbits(r.choice([1,8,16,32,64]))
        ops.append((op,n))
        if op=='+': value=(value+n)&MASK
        elif op=='-': value=(value-n)&MASK
        elif op=='*': value=value*n&MASK
        elif op=='^':value^=n
        elif op=='&':value&=n
        elif op=='|':value|=n
        elif op=='<<':value=value<<n&MASK
        else:value>>=n
        ksrc.append(f't = t {op} {literal(n,"u64","kru")};')
        csrc.append(f't = t {op} {literal(n,"u64","c")};')
    ksrc.append('ret t}\npub fn main()->i32{')
    ksrc.append(f'assert_equal(calculate({literal(x,"u64","kru")}),{literal(value,"u64","kru")});ret 0}}')
    csrc.append('return t;}\nint main(void){')
    csrc.append(f'return calculate({literal(x,"u64","c")}) == {literal(value,"u64","c")} ? 0 : 1;}}')
    return ('arithmetic', ''.join(ksrc),''.join(csrc),{'x':x,'operations':ops,'expected':value})

def mk_branch(index,r):
    x=r.getrandbits(32); a=r.getrandbits(32); b=r.getrandbits(32)
    # All operations modular u64; both branches have observable output.
    # C and Kru evaluate the same expression and comparison rules.
    if x>a: v=(x+b)&MASK
    elif x==a: v=x^b
    else: v=(x*b)&MASK
    k=f'''fn choose(x:u64,a:u64,b:u64)->u64{{
if x>a {{ret x+b}} else if x==a {{ret x^b}} else {{ret x*b}}
}}
pub fn main()->i32{{assert_equal(choose({x}u64,{a}u64,{b}u64),{v}u64);ret 0}}
'''
    c=f'''#include <stdint.h>
static uint64_t choose(uint64_t x,uint64_t a,uint64_t b){{
if(x>a)return x+b;else if(x==a)return x^b;else return x*b;
}}
int main(void){{return choose({x}ULL,{a}ULL,{b}ULL)=={v}ULL?0:1;}}
'''
    return ('branch',k,c,{'x':x,'a':a,'b':b,'expected':v})

def mk_loop(index,r):
    count=r.randrange(1,18); start=r.getrandbits(32); inc=r.randrange(1,1<<20)
    val=start
    for i in range(count):val=(val*3+inc+i)&MASK
    k=f'''fn compute(start:u64,increment:u64,count:u64)->u64{{
var t:=start;var i:=0u64;
while i<count {{t=t*3u64+increment+i;i+=1u64}}
ret t}}
pub fn main()->i32{{assert_equal(compute({start}u64,{inc}u64,{count}u64),{val}u64);ret 0}}
'''
    c=f'''#include <stdint.h>
static uint64_t compute(uint64_t start,uint64_t increment,uint64_t count){{
uint64_t t=start,i=0;while(i<count){{t=t*3ULL+increment+i;i++;}}return t;}}
int main(void){{return compute({start}ULL,{inc}ULL,{count}ULL)=={val}ULL?0:1;}}
'''
    return ('loop',k,c,{'count':count,'expected':val})

def mk_struct(index,r):
    a,b=r.choice(TYPES),r.choice(TYPES)
    # Preserve normal ABI classification; include packed and two-eightbyte structs.
    x=r.choice(VALUE[a][0]);y=r.choice(VALUE[b][0]);
    # R129-specific call patterns, but more value permutations and distinct names.
    name='Packet'+str(index)
    k=f'''struct {name}{{lo:{a},hi:{b}}}
fn make()->{name}{{let p:={name}{{lo:{literal(x,a,'kru')},hi:{literal(y,b,'kru')}}};ret p}}
fn relay()->{name}{{ret make()}}
fn low(p:{name})->{a}{{ret p.lo}}
fn high(p:{name})->{b}{{ret p.hi}}
pub fn main()->i32{{let p:=relay();assert_equal(low(p),{literal(x,a,'kru')});assert_equal(high(p),{literal(y,b,'kru')});ret 0}}
'''
    tmap={'i32':'int32_t','u32':'uint32_t','i64':'int64_t','u64':'uint64_t'}
    c=f'''#include <stdint.h>
typedef struct{{{tmap[a]} lo;{tmap[b]} hi;}} {name};
static {name} make(void){{{name} p={{{literal(x,a,'c')},{literal(y,b,'c')}}};return p;}}
static {name} relay(void){{return make();}}
static {tmap[a]} low({name} p){{return p.lo;}}
static {tmap[b]} high({name} p){{return p.hi;}}
int main(void){{{name} p=relay();return low(p)=={literal(x,a,'c')} && high(p)=={literal(y,b,'c')}?0:1;}}
'''
    return ('aggregate',k,c,{'a':a,'b':b,'x':x,'y':y})

def mk_register_hole(index,r):
    ta=r.choice(('i32','u32','i64','u64'))
    tb=r.choice(('i64','u64'))
    x=r.choice(VALUE[ta][0]); y=r.choice(VALUE[tb][0]); z=r.getrandbits(32)
    k=f'''struct P{{x:{ta},y:{tb}}}
fn f(a:i64,b:i64,c:i64,d:i64,e:i64,p:P,z:u64)->u64{{ret z}}
fn g(a:i64,b:i64,c:i64,d:i64,e:i64,p:P,z:u64)->{ta}{{ret p.x}}
pub fn main()->i32{{let p:=P{{x:{literal(x,ta,'kru')},y:{literal(y,tb,'kru')}}};
assert_equal(f(1i64,2i64,3i64,4i64,5i64,p,{z}u64),{z}u64);
assert_equal(g(1i64,2i64,3i64,4i64,5i64,p,{z}u64),{literal(x,ta,'kru')});ret 0}}
'''
    tmap={'i32':'int32_t','u32':'uint32_t','i64':'int64_t','u64':'uint64_t'}
    c=f'''#include <stdint.h>
typedef struct{{{tmap[ta]} x;{tmap[tb]} y;}} P;
static uint64_t f(int64_t a,int64_t b,int64_t c,int64_t d,int64_t e,P p,uint64_t z){{return z;}}
static {tmap[ta]} g(int64_t a,int64_t b,int64_t c,int64_t d,int64_t e,P p,uint64_t z){{return p.x;}}
int main(void){{P p={{{literal(x,ta,'c')},{literal(y,tb,'c')}}};
return f(1,2,3,4,5,p,{z}ULL)=={z}ULL && g(1,2,3,4,5,p,{z}ULL)=={literal(x,ta,'c')}?0:1;}}
'''
    return ('register_hole',k,c,{'a':ta,'b':tb,'x':x,'y':y,'z':z})

def mk_chain(index,r):
    x=r.getrandbits(48); a=r.getrandbits(32); b=r.getrandbits(32)
    t=(x+a)&MASK;v=((t^b)+((t>>7)&MASK))&MASK
    k=f'''fn plus(x:u64)->u64{{ret x+{a}u64}}
fn xoradd(y:u64)->u64{{ret (y^{b}u64)+(y>>7u64)}}
fn chain(x:u64)->u64{{ret xoradd(plus(x))}}
pub fn main()->i32{{assert_equal(chain({x}u64),{v}u64);ret 0}}
'''
    c=f'''#include <stdint.h>
static uint64_t plus(uint64_t x){{return x+{a}ULL;}}
static uint64_t xoradd(uint64_t y){{return (y^{b}ULL)+(y>>7);}}
static uint64_t chain(uint64_t x){{return xoradd(plus(x));}}
int main(void){{return chain({x}ULL)=={v}ULL?0:1;}}
'''
    return ('call_chain',k,c,{'x':x,'expected':v})

def mk_recursive(index,r):
    n=r.randint(3,9)
    def f(x):return x if x<2 else f(x-1)+f(x-2)
    v=f(n)
    k=f'''fn fib(n:u64)->u64{{if n<2u64 {{ret n}}else{{ret fib(n-1u64)+fib(n-2u64)}}}}
pub fn main()->i32{{assert_equal(fib({n}u64),{v}u64);ret 0}}
'''
    c=f'''#include <stdint.h>
static uint64_t fib(uint64_t n){{if(n<2)return n;else return fib(n-1)+fib(n-2);}}
int main(void){{return fib({n}ULL)=={v}ULL?0:1;}}
'''
    return ('recursion',k,c,{'n':n,'expected':v})

def mk_division(index,r):
    x=r.getrandbits(64); d=r.randint(1,1<<12); shift=r.randint(0,63)
    v=((x//d)^(x%d)^(x>>shift))&MASK
    k=f'''fn mix(x:u64)->u64{{ret (x/{d}u64)^(x%{d}u64)^(x>>{shift}u64)}}
pub fn main()->i32{{assert_equal(mix({x}u64),{v}u64);ret 0}}
'''
    c=f'''#include <stdint.h>
static uint64_t mix(uint64_t x){{return (x/{d}ULL)^(x%{d}ULL)^(x>>{shift});}}
int main(void){{return mix({x}ULL)=={v}ULL?0:1;}}
'''
    return ('division_shift',k,c,{'x':x,'divisor':d,'shift':shift,'expected':v})

def mk_cast(index,r):
    x=r.randint(-2147483647,2147483647);v=x*3
    k=f'''fn widen(x:i32)->i64{{ret cast<i64>(x)*3i64}}
pub fn main()->i32{{assert_equal(widen({x}i32),{v}i64);ret 0}}
'''
    c=f'''#include <stdint.h>
static int64_t widen(int32_t x){{return ((int64_t)x)*3LL;}}
int main(void){{return widen({x})=={v}LL?0:1;}}
'''
    return ('cast_width',k,c,{'x':x,'expected':v})

def mk_break_continue(index,r):
    limit=r.randint(6,34);cut=r.randint(4,limit)
    total=0
    for i in range(1,limit+1):
        if i==cut:break
        if i%3==0:continue
        total+=i
    k=f'''fn sum(n:u64,cut:u64)->u64{{var i:=0u64;var out:=0u64;
loop{{i+=1u64;if i>n{{break}}if i==cut{{break}}if i%3u64==0u64{{continue}}out+=i}}
ret out}}
pub fn main()->i32{{assert_equal(sum({limit}u64,{cut}u64),{total}u64);ret 0}}
'''
    c=f'''#include <stdint.h>
static uint64_t sum(uint64_t n,uint64_t cut){{uint64_t i=0,out=0;for(;;){{
i++;if(i>n)break;if(i==cut)break;if(i%3==0)continue;out+=i;}}return out;}}
int main(void){{return sum({limit}ULL,{cut}ULL)=={total}ULL?0:1;}}
'''
    return ('break_continue',k,c,{'n':limit,'cut':cut,'expected':total})

def mk_shortcircuit(index,r):
    x=r.choice((0,0,1,2,3,4,5,100,1000))
    v=1 if x!=0 and 100//x<40 else 0
    k=f'''fn guard(x:u64)->i32{{if x!=0u64 && 100u64/x<40u64{{ret 1}}else{{ret 0}}}}
pub fn main()->i32{{assert_equal(guard({x}u64),{v});ret 0}}
'''
    c=f'''#include <stdint.h>
static int32_t guard(uint64_t x){{if(x!=0 && 100ULL/x<40ULL)return 1;else return 0;}}
int main(void){{return guard({x}ULL)=={v}?0:1;}}
'''
    return ('short_circuit',k,c,{'x':x,'expected':v})

def mk_layout(index,r):
    # Verify layout against the independently specified C ABI.
    k='''struct H { a:u8, b:u64, c:u16 }
pub fn main()->i32 {
assert_equal(comptime { size_of<H>() }, 24u64)
assert_equal(comptime { offset_of<H>(b) }, 8u64)
assert_equal(comptime { offset_of<H>(c) }, 16u64)
ret 0}
'''
    c='''#include <stdint.h>
#include <stddef.h>
typedef struct {uint8_t a;uint64_t b;uint16_t c;} H;
int main(void){return sizeof(H)==24 && offsetof(H,b)==8 && offsetof(H,c)==16?0:1;}
'''
    return ('layout',k,c,{'size':24,'b_offset':8,'c_offset':16})

def mk_mutable_struct(index,r):
    x=r.getrandbits(32);y=r.getrandbits(30);delta=r.getrandbits(20); z=(x+delta)&MASK
    k=f'''struct P{{x:u64,y:u32}}
pub fn main()->i32{{var p:=P{{x:{x}u64,y:{y}u32}};p.x+={delta}u64;
assert_equal(p.x,{z}u64);assert_equal(p.y,{y}u32);ret 0}}
'''
    c=f'''#include <stdint.h>
typedef struct{{uint64_t x;uint32_t y;}} P;
int main(void){{P p={{{x}ULL,{y}U}};p.x+={delta}ULL;
return p.x=={z}ULL && p.y=={y}U?0:1;}}
'''
    return ('mutable_struct',k,c,{'x':x,'y':y,'delta':delta,'expected':z})

GENS=(mk_arithmetic,mk_branch,mk_loop,mk_struct,mk_register_hole,
      mk_chain,mk_recursive,mk_division,mk_cast,mk_break_continue,
      mk_shortcircuit,mk_layout,mk_mutable_struct)

def one_valid(index,d,gcc,clang):
    seed=0x132C0DE + index*0x9E3779B1
    r=random.Random(seed)
    kind,kru,c,parameters=GENS[index%len(GENS)](index,r)
    src=d/f'dev{index:04d}.kru'; cs=d/f'dev{index:04d}.c'
    src.write_text(kru);cs.write_text(c)
    record={'id':index,'seed':seed,'kind':kind,'parameters':parameters,'source_sha256':hashlib.sha256(kru.encode()).hexdigest(),
            'status':'pass','failures':[]}
    # Production path contains only first-party tools (deliberately restricted PATH).
    for mode in ('fast-build','build'):
        out=d/f'dev{index:04d}_{mode}.elf'
        p=run([KRU,mode,src,out],env={'PATH':'/nonexistent'})
        if p['code']!=0:record['failures'].append({'stage':'kru_'+mode,'result':p});continue
        e=run([out]);
        if (e['code'],e['stdout'],e['stderr'])!=(0,'',''):record['failures'].append({'stage':'execute_'+mode,'result':e})
        if mode=='fast-build':
            record['kru_output_size']=out.stat().st_size
            record['kru_digest']=hashlib.sha256(out.read_bytes()).hexdigest()
    for cc in (gcc,clang):
        for opt in ('-O0','-O2','-O3'):
            output=d/f'dev{index:04d}_{Path(cc).name}_{opt[1:]}.elf'
            comp=run([cc,'-std=c11',opt,'-fno-strict-aliasing',cs,'-o',output]);
            if comp['code']!=0:record['failures'].append({'stage':f'{cc}{opt}_compile','result':comp});continue
            result=run([output]);
            if (result['code'],result['stdout'],result['stderr'])!=(0,'',''):
                record['failures'].append({'stage':f'{cc}{opt}_execute','result':result})
    if record['failures']:record['status']='fail'
    return record

INVALID_VARIANTS=[
 'pub fn main()->i32 { ret ( 0 }',
 'pub fn main()->i32 { let x := @@@; ret 0 }',
 'pub fn main()->i32 { ret unknown_name }',
 'pub fn main()->i32 { let x:i32 := 1u64; ret x }',
 'struct A{x:i32,x:u64}\npub fn main()->i32{ret 0}',
 'pub fn main()->i32 { ret 9223372036854775808i64 }',
 'pub fn main()->i32 { if 1 { ret 0 }',
 'pub fn main()->i32 { ret 0 } extra tokens ???',
 'pub fn main()->i32 { ret 0xGH }',
 'pub fn main()->i32 { let x:=3u64; ret x.nonexistent }',
]

def one_invalid(index,d):
    sample=INVALID_VARIANTS[index%len(INVALID_VARIANTS)]
    if index%len(INVALID_VARIANTS)==1:sample=sample.replace('@@@','@'*(1+(index%29)))
    # Verify failed builds cannot clobber an existing output.
    src=d/f'invalid{index:04d}.kru';out=d/f'invalid{index:04d}.elf'
    src.write_text(sample);out.write_bytes(b'CANARY_DO_NOT_REPLACE')
    p=run([KRU,'fast-build',src,out],env={'PATH':'/nonexistent'})
    valid=(p['code']!=0 and not p['timeout'] and out.read_bytes()==b'CANARY_DO_NOT_REPLACE')
    return {'id':index,'kind':'negative','status':'pass' if valid else 'fail','returncode':p['code'],
            'diagnostic':p['stderr'][:160], 'canary_intact':out.read_bytes()==b'CANARY_DO_NOT_REPLACE'}

def main():
    ap=argparse.ArgumentParser()
    ap.add_argument('--developers',type=int,default=250)
    ap.add_argument('--invalid',type=int,default=100)
    ap.add_argument('--workers',type=int,default=6)
    ap.add_argument('--start',type=int,default=0)
    ap.add_argument('--output',type=Path,default=ROOT/'evidence/r132/swarm.json')
    args=ap.parse_args()
    gcc=shutil.which('gcc');clang=shutil.which('clang')
    if not gcc or not clang:raise SystemExit('Development comparators GCC and Clang unavailable')
    args.output.parent.mkdir(parents=True,exist_ok=True)
    started=time.monotonic()
    with tempfile.TemporaryDirectory(prefix='kru-r132-swarm-') as tmp:
        d=Path(tmp)
        with ThreadPoolExecutor(max_workers=args.workers) as pool:
            futures={pool.submit(one_valid,i,d,gcc,clang):('positive',i) for i in range(args.start,args.start+args.developers)}
            futures.update({pool.submit(one_invalid,i,d):('negative',i) for i in range(args.start,args.start+args.invalid)})
            results=[]
            for future in as_completed(futures):
                kind,index=futures[future]
                try: results.append(future.result())
                except Exception as ex:results.append({'id':index,'kind':kind,'status':'error','error':repr(ex)})
        results.sort(key=lambda d:(str(d.get('kind')),d['id']))
    errors=[x for x in results if x['status']!='pass']
    summary={'title':'R132 simulated independent developer workloads','baseline':(ROOT/'VERSION').read_text().strip(),
            'gcc':subprocess.check_output([gcc,'--version'],text=True).splitlines()[0],
            'clang':subprocess.check_output([clang,'--version'],text=True).splitlines()[0],
            'workers':args.workers,'start':args.start,'positive':args.developers,'negative':args.invalid,
            'total':len(results),'passed':len(results)-len(errors),'failures':len(errors),
            'elapsed_seconds':round(time.monotonic()-started,3),'records':results}
    args.output.write_text(json.dumps(summary,indent=2)+'\n')
    print(f'R132 SWARM: {summary["passed"]}/{summary["total"]} PASS; {len(errors)} FAIL; {summary["elapsed_seconds"]}s; evidence={args.output}',flush=True)
    for failure in errors[:12]: print('FAIL',json.dumps(failure)[:500],flush=True)
    if errors:raise SystemExit(1)

if __name__=='__main__':main()
