#!/usr/bin/env python3
"""R261 hash-index hardening: executable oracles, seed/fallback policies,
legacy FNV collision flood, independent local bucket counts, and no-ELF failures.
Production hashing is native assembly; Python only tests the results.
"""
from pathlib import Path
import hashlib, random, subprocess, tempfile, time, statistics, json

ROOT=Path(__file__).resolve().parents[2]
U64=(1<<64)-1
SEED=0x6f397e18b2c04d55
COUNT=0

def check(v,explanation):
    global COUNT
    if not v: raise AssertionError(explanation)
    COUNT+=1

def run(cmd,*,timeout=40):
    return subprocess.run([str(x) for x in cmd],cwd=ROOT,input=b'',capture_output=True,timeout=timeout)

def build(d,name,*,functions=4096,locals=4096,options=()):
    obj=d/(name+'.o');out=d/name
    cmd=['as','--64','-I',ROOT,'--defsym',f'KRU_MAX_FUNCTIONS={functions}',
         '--defsym',f'KRU_MAX_LOCALS={locals}']
    cmd+=sum((['--defsym',v] for v in options),[])
    p=run(cmd+['-o',obj,ROOT/'compiler/machine/wide179.S'])
    check(p.returncode==0,('assembler',name,p.stderr[-500:]))
    p=run(['ld','-s','-pie','--no-dynamic-linker','--build-id=none',
           '-z','noexecstack','-o',out,obj])
    check(p.returncode==0,('linker',name,p.stderr[-500:]))
    return out

def compile_run(d,compiler,name,src,expect,*,baseline=False):
    source=d/(name+'.kru');exe=d/(name+'.elf')
    source.write_text(src)
    exe.unlink(missing_ok=True)
    args=[compiler,source,exe,'--wide-native']
    if baseline: args.append('--baseline')
    p=run(args)
    check(p.returncode==0 and exe.exists(),('compile',name,p.returncode,p.stderr[-300:]))
    r=run([exe]);check(r.returncode==expect%256 and r.stdout==b'' and r.stderr==b'',
        ('execute',name,r.returncode,r.stdout[-100:],r.stderr[-100:]))
    return hashlib.sha256(exe.read_bytes()).hexdigest()

def reject(d,compiler,name,src):
    inp=d/(name+'.kru');out=d/(name+'.elf')
    inp.write_text(src);out.unlink(missing_ok=True)
    p=run([compiler,inp,out,'--wide-native'])
    check(p.returncode!=0 and not out.exists(),('fail-closed',name,p.returncode,p.stderr[-300:]))

def fnv32(s,mask):
    h=2166136261
    for c in s.encode('ascii'):h=((h^c)*16777619)&0xffffffff
    return h&mask

def new_hash(s,seed,mask):
    h=(0xcbf29ce484222325 ^ seed)&U64
    for c in s.encode('ascii'):
        h=((h^c)*0x100000001b3)&U64
    h^=h>>33;h=(h*0xff51afd7ed558ccd)&U64
    h^=h>>33;h=(h*0xc4ceb9fe1a85ec53)&U64
    h^=h>>33
    return h&mask

def collisions(hash_func,n,name_prefix,attempt_limit=8_000_000):
    found=[];key=None
    for i in range(attempt_limit):
        name=f'{name_prefix}{i:07d}'
        value=hash_func(name)
        if key is None: key=value
        if value==key:
            found.append(name)
            if len(found)==n: return found
    raise AssertionError(('failed generate collisions',n))

def chain_fns(names):
    return ''.join('fn '+name+'()->i32 {ret '+(names[i+1]+'();' if i+1<len(names) else '91;')+'}\n'
                   for i,name in enumerate(names))+'fn main()->i32 {ret '+names[0]+'();}\n'

def locals_src(names):
    return ('fn main()->i32 {\n'
            +''.join(f'let {x}:i32={i%127};\n' for i,x in enumerate(names))
            +'ret '+names[-1]+';\n}\n')

def main():
    with tempfile.TemporaryDirectory(prefix='kru-r261-hash-') as td:
        d=Path(td)
        check((ROOT/'kru-wide180').exists(),'native compiler missing')
        normal=ROOT/'kru-wide180'
        forced=build(d,'fallback',options=['R261_FORCE_ENTROPY_FALLBACK=1'])
        fixed=build(d,'fixed',options=[f'R261_TEST_HASH_SEED={SEED}'])
        small=build(d,'small-fn-profile',functions=256,locals=4096)
        # Run through both mmap activation thresholds and verify random hash
        # seeds do not leak into ELF code layout or break reproducibility.
        for n in (1,31,62,63,64,65,127,512):
            src=('fn main()->i32 {ret unit'+str(n-1)+'();}\n'
                 +''.join(f'fn unit{i}()->i32 {{ret {i%101};}}\n' for i in range(n)))
            expected=(n-1)%101
            digests=[]
            for tag,comp in (('normal',normal),('fallback',forced),('fixed',fixed)):
                digests.append(compile_run(d,comp,f'functions-{n}-{tag}',src,expected))
            check(len(set(digests))==1,('random seed changed emitted binary',n))
        # Old FNV32 bucket collisions are deliberately adversarial. They
        # remain distinct on the new full-width, salted hash for this seed.
        names=collisions(lambda x:fnv32(x,8191),160,'legacy_fn_')
        check(len(set(names))==len(names),'legacy collision names unique')
        check(len({new_hash(x,SEED,8191) for x in names})>=150,
              'new hash failed to disperse adversarial 32-bit collisions')
        src=chain_fns(names)
        a=compile_run(d,normal,'legacy-collisions-random',src,91)
        b=compile_run(d,forced,'legacy-collisions-fallback',src,91)
        c=compile_run(d,fixed,'legacy-collisions-known',src,91)
        check(a==b==c,'collision defenses changed output ELF')
        # Prove exact collision handling still works under the new hash.
        newnames=collisions(lambda x:new_hash(x,SEED,8191),12,'newbucket_')
        for idx in (0,1,2,7,11):
            src=''.join(f'fn {x}()->i32 {{ret {i+20};}}\n' for i,x in enumerate(newnames))
            src+=''.join(f'fn filler{i}()->i32 {{ret 0;}}\n' for i in range(65))
            src+=f'fn main()->i32 {{ret {newnames[idx]}();}}\n'
            compile_run(d,fixed,'true-collision-'+str(idx),src,idx+20)
        # Independent local buckets: custom 256-function build must access
        # the entire 8192-bucket local map, not only 512 function slots.
        for n in (62,63,64,65,512,1500):
            locals_=[f'l_{i:04d}' for i in range(n)]
            src=locals_src(locals_)
            normal_digest=compile_run(d,small,'locals-small-fn-'+str(n),src,(n-1)%127)
            fixed_digest=compile_run(d,fixed,'locals-large-fn-'+str(n),src,(n-1)%127)
            check(normal_digest==fixed_digest,('profile affects code generation',n))
        # Direct collision test for the 8192-bucket local table.
        names=collisions(lambda x:new_hash(x,SEED,8191),22,'clocal_')
        for selected in (0,1,8,15,21):
            src=('fn main()->i32 {\n'
                +''.join(f'let {name}:i32={i+60};\n' for i,name in enumerate(names))
                +''.join(f'let padding{i}:i32={i%30};\n' for i in range(64))
                +f'ret {names[selected]};\n}}\n')
            compile_run(d,fixed,'local-exact-'+str(selected),src,selected+60)
        reject(d,normal,'duplicate-name','fn main()->i32 {ret 0;}\n'+
               ''.join(f'fn f{i}()->i32 {{ret {i%100};}}\n' for i in range(64))+
               'fn f12()->i32 {ret 20;}\n')
        reject(d,forced,'undefined-local','fn main()->i32 {\n'+
               ''.join(f'let v{i}:i32={i%20};\n' for i in range(70))+
               'ret this_is_not_defined;\n}\n')
        reject(d,fixed,'unsupported-three-field-return',
               'struct P{x:i32,y:i32,z:i32}\nfn f()->P{let p:=P{x:1,y:2,z:3};ret p;}\n'
               'fn main()->i32{let p:=f();ret p.x;}')
    print(f'R261 HASH HARDENING PASS: {COUNT} assertions, true keyed collisions, '+
          'old FNV flood, 256-function independent local map, random/fallback/test seeds, reproducible ELF')

if __name__=='__main__':main()
