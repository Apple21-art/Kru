#!/usr/bin/env python3
"""Optional R58.10 author-side deterministic arithmetic/layout differential oracle.
Not used by Kru's normal compiler or any blocked-host-tool regression.
"""
import pathlib,random,subprocess,sys,tempfile
rng=random.Random(0x5810)
MAX=(1<<64)-1
TYPES={'u8':1,'i16':2,'u32':4,'i64':8,'f16':2,'f32':4,'f64':8,'i128':16,'f128':16,'char':4,'bool':1}
class Invalid(Exception):pass

def expr(depth):
    if depth<=0 or rng.random()<.28:
        k=rng.randrange(4)
        if k==0:
            n=rng.randrange(0,4096)
            return (str(n),n)
        if k==1:
            n=rng.randrange(0,100000)
            return (hex(n),n)
        if k==2:
            ty=rng.choice(list(TYPES));v=TYPES[ty]
            return (f'size_of<{ty}>()',v)
        ty=rng.choice(list(TYPES));v=TYPES[ty]
        n=rng.randrange(0,13)
        return (f'size_of<[{ty};{n}]>()',v*n)
    l,lv=expr(depth-1);r,rv=expr(depth-1)
    op=rng.choice(['+','-','*','/','%','<<','>>','&','|','^'])
    if op=='+': val=lv+rv
    elif op=='-':val=lv-rv
    elif op=='*':val=lv*rv
    elif op=='/':val=lv//rv if rv else -1
    elif op=='%':val=lv%rv if rv else -1
    elif op=='<<':val=lv<<rv if rv<64 else -1
    elif op=='>>':val=lv>>rv if rv<64 else -1
    elif op=='&':val=lv&rv
    elif op=='|':val=lv|rv
    else:val=lv^rv
    if not (0<=val<=MAX):
        raise Invalid
    return (f'({l} {op} {r})',val)

def main(n=100):
    success=0;attempts=0
    with tempfile.TemporaryDirectory(prefix='kru-r5810-diff-') as td:
        d=pathlib.Path(td);src=d/'in.kru';elf=d/'out.elf'
        while success<n:
            attempts+=1
            if attempts>n*200:raise RuntimeError('generator exhausted')
            try:e,v=expr(3)
            except Invalid:continue
            src.write_text(f'pub fn main()->i32 {{let x:=comptime{{{e}}};if x=={v}u64{{ret 42}}ret 1}}\n')
            r=subprocess.run(['./kru','build',str(src),str(elf)],capture_output=True)
            if r.returncode:
                print('Unexpected rejection:',repr(e),v,r.stderr.decode(errors='replace'),file=sys.stderr)
                raise SystemExit(1)
            r=subprocess.run([str(elf)],capture_output=True)
            if r.returncode!=42:
                print('Wrong native execution:',repr(e),'expected',v,'exit',r.returncode,file=sys.stderr)
                raise SystemExit(1)
            success+=1
    print(f'R58.10 differential PASS: {success} randomly generated native compile-time evaluations (seed 0x5810)')
if __name__=='__main__':main(int(sys.argv[1]) if len(sys.argv)>1 else 100)
