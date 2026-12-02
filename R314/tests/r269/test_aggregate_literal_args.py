#!/usr/bin/env python3
"""R269 independent oracles for checked inline nominal arguments.

This is a language extension: R268 mature `kru build` also rejects direct
struct literals in arguments, so those are NOT counted as parity matches.
We use independent expected exits and an equivalent local-binding witness.
"""
from pathlib import Path
import random
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[2]
CLI = ROOT / 'kru'
checks = 0

def check(ok, explanation):
    global checks
    if not ok:
        raise AssertionError(explanation)
    checks += 1

def build(mode, source, output, *flags):
    output.unlink(missing_ok=True)
    p = subprocess.run([str(CLI), mode, str(source), str(output), *flags], cwd=ROOT,
                       input=b'', capture_output=True, timeout=12)
    check(p.returncode >= 0, ('compiler signal', mode, p.returncode, p.stderr[-350:]))
    check((p.returncode == 0) == output.is_file(),
          ('partial output or missing ELF', mode, p.returncode, p.stderr[-350:]))
    return p

def run(output):
    p = subprocess.run([str(output)], input=b'', capture_output=True, timeout=6)
    check(p.returncode >= 0, ('executable signal', p.returncode, p.stderr[-200:]))
    return p.returncode, p.stdout

def valid(d, title, code, want, *, stdout=b'', staged=False, baseline=True):
    source = d / 'case.kru'
    output = d / 'case.elf'
    source.write_text(code + '\n')
    p = build('ssa-wide-native', source, output)
    check(p.returncode == 0, ('rejected', title, p.stderr[-200:]))
    observed = run(output)
    check(observed == (want, stdout), ('oracle mismatch', title, observed, (want, stdout)))
    native = output.read_bytes()
    if baseline:
        p = build('ssa-wide-native', source, output, '--baseline')
        check(p.returncode == 0, ('portable build rejected', title, p.stderr[-200:]))
        check(run(output) == observed, ('portable mismatch', title))
    if staged:
        steps = [('emit-ssa-machine', source, d/'machine.krmach'),
                 ('emit-ir32', d/'machine.krmach', d/'packet.ir32'),
                 ('wide-native', d/'packet.ir32', d/'staged.elf')]
        for mode, inp, dest in steps:
            p = build(mode, inp, dest)
            check(p.returncode == 0, ('stage reject', title, mode, p.stderr[-200:]))
        check((d/'staged.elf').read_bytes() == native, ('staged bytes mismatch', title))
        check(run(d/'staged.elf') == observed, ('staged runtime mismatch', title))

def invalid(d, title, code):
    source = d / 'invalid.kru'
    output = d / 'invalid.elf'
    source.write_text(code + '\n')
    for flags in [(), ('--baseline',)]:
        p = build('ssa-wide-native', source, output, *flags)
        check(p.returncode != 0, ('invalid accepted', title, flags))

P='struct P{x:i32,y:i32}\n'

def main():
    rng = random.Random(269)
    with tempfile.TemporaryDirectory(prefix='kru-r269-') as tmp:
        d = Path(tmp)
        valid(d, 'direct', P+'fn sum(p:P)->i32{ret p.x+p.y;}'
              'fn main()->i32{ret sum(P{x:3,y:4});}', 7, staged=True)
        valid(d, 'reversed', P+'fn sum(p:P)->i32{ret p.x*10+p.y;}'
              'fn main()->i32{ret sum(P{y:4,x:3});}', 34, staged=True)
        valid(d, 'nested_calls', P+'fn pick(p:P)->i32{ret p.x;}'
              'fn id(x:i32)->i32{ret x;}'
              'fn sum(p:P)->i32{ret p.x+p.y;}'
              'fn main()->i32{ret sum(P{y:id(4),x:pick(P{x:3,y:20})});}', 7, staged=True)
        valid(d, 'two_params', P+'fn sum(a:i32,p:P,b:i32,q:P)->i32{ret a+p.x+p.y+b+q.x+q.y;}'
              'fn main()->i32{ret sum(1,P{x:2,y:3},4,P{x:5,y:6});}', 21, staged=True)
        valid(d, 'mixed_types','struct P{x:f64,y:i32}\n'
              'fn id(v:i32)->i32{ret v;}'
              'fn f(p:P)->i32{if(p.x>float64(2)){ret p.y;}ret 0;}'
              'fn main()->i32{ret f(P{y:id(17),x:float64(3)});}',17,staged=True)
        valid(d,'bool','struct B{ok:bool,n:i32}\n'
              'fn f(p:B)->i32{if(p.ok){ret p.n;}ret 0;}'
              'fn main()->i32{ret f(B{n:42,ok:true});}',42)
        valid(d, 'one', 'struct A{z:i32}\nfn f(a:A)->i32{ret a.z;}'
              'fn main()->i32{ret f(A{z:99});}',99,staged=True)
        fields = ','.join('f%d:i32'%i for i in range(16))
        values = ','.join('f%d:%d'%(i,i) for i in reversed(range(16)))
        valid(d,'sixteen',f'struct P{{{fields}}}\n'
              f'fn f(p:P)->i32{{ret p.f0+p.f15;}}'
              f'fn main()->i32{{ret f(P{{{values}}});}}',15,staged=True)
        valid(d,'trailing_comma',P+'fn f(p:P)->i32{ret p.x+p.y;}'
              'fn main()->i32{ret f(P{y:4,x:3,});}',7)
        valid(d,'side_effect',P+'fn side()->i32{putc(65);ret 3;}'
              'fn f(p:P)->i32{ret p.x*10+p.y;}'
              'fn main()->i32{ret f(P{y:side(),x:4});}',43,stdout=b'A',staged=True)
        # Local-binding equivalent is supported by both older compilers.
        src=d/'equivalent.kru'; out=d/'equivalent.elf'
        src.write_text(P+'fn f(p:P)->i32{ret p.x+p.y;}'
                       'fn main()->i32{let p:=P{x:3,y:4};ret f(p);}\n')
        for mode in ['build','ssa-wide-native']:
            p=build(mode,src,out)
            check(p.returncode==0,('equivalent rejected',mode,p.stderr[-200:]))
            check(run(out)==(7,b''),('equivalent wrong',mode))
        # Many independent arithmetic oracles and deliberately reversed fields.
        for i in range(90):
            x,y,z=(rng.randrange(0,45) for _ in range(3))
            fields = f'x:{x},y:{y}' if (i%2==0) else f'y:{y},x:{x}'
            text = (P+'fn f(a:i32,p:P)->i32{ret a+p.x+p.y;}'
                    +f'fn main()->i32{{ret f({z},P{{{fields}}});}}')
            valid(d,f'oracle_{i}',text,x+y+z,baseline=(i%3==0),staged=i%17==0)
        negatives={
          'wrong_name':P+'fn f(p:P)->i32{ret p.x;}fn main()->i32{ret f(P{z:1,y:2});}',
          'duplicate':P+'fn f(p:P)->i32{ret p.x;}fn main()->i32{ret f(P{x:1,x:3});}',
          'missing':P+'fn f(p:P)->i32{ret p.x;}fn main()->i32{ret f(P{x:1});}',
          'empty':P+'fn f(p:P)->i32{ret p.x;}fn main()->i32{ret f(P{});}',
          'type_mismatch':P+'fn f(p:P)->i32{ret p.x;}fn main()->i32{ret f(P{x:float64(3),y:4});}',
          'wrong_nominal':P+'struct Q{x:i32,y:i32}\nfn f(p:P)->i32{ret p.x;}'
                       'fn main()->i32{ret f(Q{x:3,y:4});}',
          'unknown_type':P+'fn f(p:P)->i32{ret p.x;}fn main()->i32{ret f(R{x:3,y:4});}',
          'out_of_order_extra':P+'fn f(p:P)->i32{ret p.x;}'
                       'fn main()->i32{ret f(P{y:4,x:3,z:9});}',
          'bare_type':P+'fn f(p:P)->i32{ret p.x;}fn main()->i32{ret f(P);}',
          'short_call':P+'fn f(p:P)->i32{ret p.x;}fn main()->i32{ret f();}',
          'array_like':P+'fn f(p:P)->i32{ret p.x;}fn main()->i32{ret f(P[3]);}',
          'too_many':'struct A{'+','.join('f%d:i32'%i for i in range(16))+'}\n'
                     'fn f(a:A,n:i32)->i32{ret 4;}fn main()->i32{ret 0;}',
        }
        for name,text in negatives.items():
            invalid(d,name,text)
        # Deterministic malformed source probe checks both crash and partial ELF.
        seed=(P+'fn f(p:P)->i32{ret p.x+p.y;}'
              'fn main()->i32{ret f(P{x:3,y:4});}').encode()
        for i in range(256):
            x=bytearray(seed)
            for _ in range(1+(i%3)):
                at=rng.randrange(len(x))
                x[at]=rng.choice(b'{}:,();+-./\nAaPxfy0123')
            src=d/'mutated.kru'; out=d/'mutated.elf';src.write_bytes(x)
            p=build('ssa-wide-native',src,out)
            if p.returncode==0:
                check(run(out)[0]>=0,('valid mutation runtime crash',i))
    print(f'R269 aggregate-literal arguments: {checks} checks passed')

if __name__ == '__main__':
    main()
