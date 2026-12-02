#!/usr/bin/env python3
"""R132 native binary64 SSE2 arithmetic via typed u64 bit carriers.

Development-only Machine-IR mutation tests; source `.kru` f64 is NOT enabled.
Independent GCC/Clang oracles intentionally build comparison C, not Kru.
"""
import argparse,hashlib,json,math,random,struct,subprocess,tempfile
from pathlib import Path
ROOT=Path(__file__).resolve().parents[2]
MACHINE=ROOT/'compiler/prebuilt/kru-machine37.elf'
KRU=ROOT/'kru'
def bits(x):return struct.unpack('<Q',struct.pack('<d',x))[0]
def flt(x):return struct.unpack('<d',struct.pack('<Q',x))[0]
OPCODES={'+':44,'-':45,'*':46,'/':47}
SPECIAL=[(0.0,0.0),(-0.0,-0.0),(1.0,-0.0),(1e-308,2.0),(1e308,2.0),
         (-1e308,2.0),(1e-320,2.0),(1e-300,1e-320),(1.0,3.0),
         (-345.375,1.0009765625),(float('inf'),2.0),(float('-inf'),3.0),
         (0.0,float('nan')),(float('nan'),2.0),(float('inf'),float('inf')),
         (0.0,-0.0),(-0.0,5.0),(2.2250738585072014e-308,0.5)]

def run(cmd, blob=None):
    try:
        return subprocess.run([str(x) for x in cmd],input=blob,capture_output=True,timeout=12)
    except subprocess.TimeoutExpired:raise AssertionError(('timeout',cmd))

def program(a,b,expected):
    return f'''struct P{{x:u64,y:u64}}
fn calculate(a:u64,b:u64)->P{{let p:=P{{x:a+b,y:0u64}};ret p}}
pub fn main()->i32{{assert_equal(calculate({a}u64,{b}u64).x,{expected}u64);ret 0}}
'''

def build_oracles(tmp,compilers):
    compiled={}
    for op in OPCODES:
        c=tmp/f'oracle_{OPCODES[op]}.c'
        c.write_text(f'''#include <stdint.h>\n#include <stdio.h>\n#include <stdlib.h>\n
int main(int argc,char **argv){{
 if(argc!=3)return 2;
 union{{uint64_t bits;double value;}} a,b,z;
 a.bits=strtoull(argv[1],0,10);b.bits=strtoull(argv[2],0,10);
 volatile double x=a.value,y=b.value;
 z.value=x {op} y;
 printf("%016llx\\n",(unsigned long long)z.bits);
 return 0;}}
''')
        for cc in compilers:
            for opt in ('-O0','-O2','-O3'):
                outfile=tmp/f'c_{OPCODES[op]}_{cc}_{opt[1:]}.elf'
                p=run([cc,'-std=c11',opt,'-fno-fast-math','-ffp-contract=off','-frounding-math',c,'-o',outfile])
                assert p.returncode==0,(cc,opt,p.stderr)
                compiled[(op,cc,opt)]=outfile
    return compiled

def oracle(a,b,op,compiled,compilers):
    results=[]
    for cc in compilers:
        for opt in ('-O0','-O2','-O3'):
            p=run([compiled[(op,cc,opt)],str(a),str(b)]);
            assert p.returncode==0,(cc,opt,p.stderr)
            results.append(p.stdout.strip().decode())
    return results

def main():
    ap=argparse.ArgumentParser();ap.add_argument('--pairs',type=int,default=32)
    ap.add_argument('--output',type=Path,default=ROOT/'evidence/r132/f64_machine.json');ap.add_argument('--compilers',nargs='+',choices=('gcc','clang'),default=['gcc','clang'],help='explicit oracle set; default still requires both compilers')
    args=ap.parse_args()
    import shutil
    for cc in args.compilers:
        if not shutil.which(cc):ap.error(f'oracle compiler {cc} unavailable; install it or explicitly select --compilers (reduced qualification)')
    rng=random.Random(0xF64132)
    pairs=list(SPECIAL)
    for i in range(args.pairs):
        a=rng.uniform(-1e20,1e20);b=rng.uniform(-1e20,1e20)
        if b==0:b=1.0
        pairs.append((a,b))
    passed=0;errors=[];differential=0
    with tempfile.TemporaryDirectory(prefix='kru-r132-f64-') as path:
        d=Path(path)
        compiled=build_oracles(d,args.compilers)
        for i,(x,y) in enumerate(pairs):
            for op,opcode in OPCODES.items():
                a=bits(x);b=bits(y)
                refs=oracle(a,b,op,compiled,args.compilers)
                if len(set(refs))!=1:
                    differential+=1
                    # No single trusted cross-compiler oracle for this case.
                    continue
                expected=int(refs[0],16)
                s=d/'test.kru';s.write_text(program(a,b,expected))
                m=d/'test.machine'
                p=run([KRU,'typed-machine',s,m]);assert p.returncode==0,(i,op,p.stderr)
                wire=bytearray(m.read_bytes())
                assert wire[:8]==b'KRMACH62',(i,wire[:8])
                fn,ni=struct.unpack_from('<II',wire,8);base=16+fn*8
                # Patch exactly the ONE ADD in the callee. Literal materializers
                # also use ADD; tampering those invalidates the test itself.
                desc=struct.unpack_from('<HHB',wire,16+8)
                start,count,_=desc
                targets=[j for j in range(start,start+count) if wire[base+j*8]==2]
                assert len(targets)==1,(i,op,targets)
                wire[base+targets[0]*8]=opcode
                emitted=run([MACHINE],wire)
                if emitted.returncode!=0:
                    errors.append((i,op,'emit',emitted.stderr[:200].decode('utf8','replace')));continue
                elf=d/'test.elf';elf.write_bytes(emitted.stdout);elf.chmod(0o755)
                p=run([elf])
                if p.returncode!=0:
                    errors.append((i,op,'execute',p.returncode,expected,a,b));continue
                # Exact deterministic emission and physical SSE2 instruction.
                p2=run([MACHINE],wire)
                assert p2.stdout==emitted.stdout
                assert bytes([0xf2,0x0f,{44:0x58,45:0x5c,46:0x59,47:0x5e}[opcode],0xc1]) in emitted.stdout
                passed+=1
                if i==0:
                    # Legacy R131 emitter rejects unknown opcodes.
                    # A forged wrong u64 tag must fail without a published ELF.
                    trailer=base+ni*8
                    assert wire[trailer:trailer+8]==b'KRMTYP62'
                    type_start=trailer+16
                    record=bytearray(wire)
                    vreg=record[base+targets[0]*8+1]
                    offset=type_start+273+17+vreg
                    for wrong in (0,1,2,4):
                        t=bytearray(wire);t[offset]=wrong
                        bad=run([MACHINE],t)
                        if bad.returncode==0 or bad.stdout: errors.append((i,op,'wrong type accepted',wrong))
    result={'oracle_compilers':args.compilers,'oracle_configurations_per_op':len(args.compilers)*3,'pair_inputs':len(pairs),'operations':len(OPCODES),'passed':passed,
            'cross_compiler_oracle_disagreements':differential,'failures':errors[:60],
            'note':'SSE2 arithmetic on opaque u64 Machine-IR carriers; source f32/f64 syntax not available'}
    args.output.parent.mkdir(parents=True,exist_ok=True);args.output.write_text(json.dumps(result,indent=2)+'\n')
    print(f'R132 F64: {passed} bit-exact executable results; {differential} reference discrepancies; {len(errors)} errors',flush=True)
    for e in errors[:12]:print('FAIL',e,flush=True)
    if errors:raise SystemExit(1)
if __name__=='__main__':main()
