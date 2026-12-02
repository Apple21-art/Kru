#!/usr/bin/env python3
"""Independent SIMD and scalar-unroll opt-out controls, native ELF differential.

Uses Python only for offline tests; compiler and generated artifacts are native.
"""
from pathlib import Path
import subprocess
import tempfile

ROOT=Path(__file__).resolve().parents[1]
BINARY=ROOT/'kru-wide180'
SRC='''fn main()->i32 {
 let a:buffer=buf(161);let b:buffer=buf(161);
 let n:i32=getc();let m:i32=getc();let v:i32=getc();
 for i in 0..n {a[i]=v;}
 var x:i32=7;var j:i32=0;
 while j<m {x=(x*5+13)<<4;x=x^j;j+=1;}
 for k in 0..n {b[k]=a[k];}
 var z:i32=0;for q in 0..n {z+=b[q];}
 ret x+z;
}'''


def comp(src,out,*args):
    p=subprocess.run([str(BINARY),str(src),str(out),'--ssa-cfg','--baseline',*args],
                     capture_output=True,timeout=15)
    assert p.returncode==0,(args,p.stderr.decode(errors='replace'))
    return out


def witnesses(exe):
    code=subprocess.check_output(['objdump','-D','-b','binary','-m','i386:x86-64',
                                  '--start-address=256',str(exe)],text=True)
    return ('punpcklbw' in code, 'psadbw' in code,
            code.count('shl    $0x4,'))


def exe_result(exe,input_bytes):
    p=subprocess.run([str(exe)],input=input_bytes,capture_output=True,timeout=8)
    return p.returncode,p.stdout,p.stderr


def main():
    with tempfile.TemporaryDirectory(prefix='kru-r234-modes-') as td:
        t=Path(td);source=t/'modes.kru';source.write_text(SRC)
        configs={'balanced':(), 'aggressive':('--aggressive-loops',),
                 'simd-only':('--no-unroll',), 'unroll-only':('--no-vector',),
                 'scalar':('--scalar-loops',)}
        outputs={name:comp(source,t/f'{name}.elf',*flags)
                 for name,flags in configs.items()}
        expected={'balanced':(True,True,2), 'aggressive':(True,True,2),
                  'simd-only':(True,True,1), 'unroll-only':(False,False,2),
                  'scalar':(False,False,0)}
        for name,exe in outputs.items():
            assert witnesses(exe)==expected[name],(name,witnesses(exe))
        count=0
        for n in (0,1,31,32,33,63,64,160,161,162,255):
            for m in (0,1,5,31,127,255):
                for v in (0,1,127,255):
                    data=bytes((n,m,v))
                    results={name:exe_result(exe,data) for name,exe in outputs.items()}
                    assert len(set(results.values()))==1,(data,results)
                    count+=1
        for name in ('aggressive','simd-only','unroll-only'):
            out=t/f'{name}-public.elf'
            p=subprocess.run([str(ROOT/'kru'),'wide-build',str(source),str(out),
                              '--baseline',*configs[name]],capture_output=True,timeout=20)
            assert p.returncode==0,(name,p.stderr.decode(errors='replace'))
            assert out.read_bytes()==outputs[name].read_bytes(),(name,'pinned driver')
        packet=t/'modes.krmach'
        subprocess.run([str(ROOT/'kru'),'emit-ssa-machine',str(source),str(packet)],
                       check=True,capture_output=True,timeout=20)
        for name in ('simd-only','unroll-only'):
            out=t/f'{name}-replay.elf'
            comp(packet,out,*configs[name])
            assert out.read_bytes()==outputs[name].read_bytes(),(name,'Machine replay')
        print(f'R234 native mode controls: {count*5} ELF executions across {count} inputs, '
              'SSE2 and scalar toggles independent, bounds/trap parity, '
              'pinned public driver and SSA-Machine replay PASS')

if __name__=='__main__':main()
