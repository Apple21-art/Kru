#!/usr/bin/env python3
"""External QA only: independent C oracle for packed SysV integer-argument values.
No C, Python, or host linker executes in Kru's normal compilation pipeline.
"""
from pathlib import Path
import argparse, random, subprocess, tempfile, csv
P=argparse.ArgumentParser()
P.add_argument('--cases',type=int,default=160)
P.add_argument('--seed',type=int,default=120)
P.add_argument('--out',type=Path,default=Path('evidence/r120/differential.csv'))
a=P.parse_args();R=Path(__file__).resolve().parents[2];rng=random.Random(a.seed)
choices={
 'i32':[-2147483648,-2147483647,-3,-1,0,1,3,42,2147483647],
 'u32':[0,1,3,42,2147483647,2147483648,4000000000,4294967295],
}
def literal(val,kind):return f'{val}u32' if kind=='u32' else str(val)
rows=[]
with tempfile.TemporaryDirectory(prefix='kru120-diff-') as folder:
    work=Path(folder)
    for k in range(a.cases):
        first=rng.choice(['i32','u32']);second=rng.choice(['i32','u32'])
        va=rng.choice(choices[first]);vb=rng.choice(choices[second])
        before=k%11; extra=(k%7==0 and before<11)
        argnames=[f'x{j}' for j in range(before)]
        source_args=[f'{n}:i32' for n in argnames]+[f'p:Pair']+(['z:i32'] if extra else [])
        call_args=['1' for _ in argnames]+['p']+(['2'] if extra else [])
        selected='a' if k%2 else 'b'; selected_kind=first if selected=='a' else second
        target=va if selected=='a' else vb
        # Do not exceed Kru's maximum 12 source arguments.
        if len(source_args)>12: extra=False;source_args=source_args[:-1];call_args=call_args[:-1]
        s=(f'struct Pair{{a:{first},b:{second}}}\n'
           f'fn take({",".join(source_args)})->{selected_kind}{{ret p.{selected}}}\n'
           f'pub fn main()->i32{{let p:=Pair{{a:{literal(va,first)},b:{literal(vb,second)}}};'
           f'assert_equal(take({",".join(call_args)}),{literal(target,selected_kind)});ret 0}}\n')
        src=work/'t.kru';src.write_text(s)
        kru=work/'t.kru.elf'
        p=subprocess.run([str(R/'kru'),'fast-build',str(src),str(kru)],cwd=R,capture_output=True)
        if p.returncode:raise RuntimeError(f'Kru compile #{k}: {p.stderr.decode()}\n{s}')
        q=subprocess.run([str(kru)],capture_output=True)
        if q.returncode:raise RuntimeError(f'Kru wrong result #{k}: {q.returncode}\n{s}')
        # C oracle uses the equivalent nominal layout and actual C call ABI.
        ctype={'i32':'int32_t','u32':'uint32_t'}
        decls=[f'int32_t {n}' for n in argnames]+['Pair p']+(['int32_t z'] if extra else [])
        c=(f'#include <stdint.h>\ntypedef struct{{{ctype[first]} a;{ctype[second]} b;}}Pair;\n'
          f'__attribute__((noinline)) {ctype[selected_kind]} take({",".join(decls)}){{return p.{selected};}}\n'
          f'int main(void){{Pair p={{{va},{vb}u}};return take({",".join(call_args)})==({ctype[selected_kind]})({target})?0:1;}}\n')
        (work/'t.c').write_text(c)
        for cc in ('gcc','clang'):
            exe=work/(cc+'.elf')
            x=subprocess.run([cc,'-O2','-o',str(exe),str(work/'t.c')],capture_output=True)
            if x.returncode:raise RuntimeError(f'{cc} oracle failed: {x.stderr.decode()}\n{c}')
            y=subprocess.run([str(exe)],capture_output=True)
            if y.returncode:raise RuntimeError(f'{cc} oracle disagrees #{k}\n{c}')
        rows.append((k,a.seed,first,second,va,vb,before,extra,selected,'PASS'))
    a.out.parent.mkdir(parents=True,exist_ok=True)
    with a.out.open('w',newline='') as f:
        w=csv.writer(f);w.writerow(('case','seed','field_a','field_b','value_a','value_b','preceding_args','following_arg','checked_field','result'));w.writerows(rows)
print(f'R120 differential: {len(rows)} programs; Kru, GCC -O2, Clang -O2 all agree; seed={a.seed}')
