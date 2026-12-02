#!/usr/bin/env python3
"""Native x86-64 ISA portability matrix; optional real QEMU user-mode profiles.

If qemu-x86_64 is unavailable, DO NOT label a cross-CPU execution verified.
Native baseline ISA disassembly is checked by the release script separately.
"""
from pathlib import Path
import json, shutil, subprocess, tempfile
ROOT=Path(__file__).resolve().parents[1]
QEMU=shutil.which('qemu-x86_64') or shutil.which('qemu-x86_64-static')
PROFILES=['qemu64','Nehalem','SandyBridge','Haswell','EPYC']
SOURCES={
 'loops':'''fn main()->i32 {let a:buffer=buf(256);let n:i32=getc();
 for i in 0..n {a[i]=113;}var z:i32=0;for j in 0..n {z+=a[j];}
 ret z;}''',
 'integer':'''fn f(n:i32)->i32 {var x:i32=n;var i:i32=0;
 while i<127 {x=(x*5+13)<<4;x=x^i;i+=1;}ret x;}
 fn main()->i32 {ret f(getc());}''',
 'float':'''fn echo(f:f64)->f64 {ret f;}
 fn main()->i32 {let f:f64=f64bits(4607182418800017408);
 if bits64(echo(f))==4607182418800017408 {ret 89;}ret 1;}'''
}

def main():
    result={'qemu_path':QEMU,'profiles':{},'status':'NOT_RUN_QEMU_UNAVAILABLE' if not QEMU else 'COMPLETE'}
    if not QEMU:
        print('R235 cross-generation QEMU runtime matrix: SKIPPED (qemu-x86_64 is not installed).')
        print('Native baseline ISA checks are separate; this is NOT a compatibility pass.')
    else:
        with tempfile.TemporaryDirectory(prefix='kru-r235-qemu-') as td:
            t=Path(td)
            for name,src in SOURCES.items():
                inp=t/(name+'.kru');inp.write_text(src)
                elf=t/(name+'.elf')
                p=subprocess.run([str(ROOT/'kru-wide180'),str(inp),str(elf),'--baseline'],
                                 capture_output=True,timeout=30)
                assert p.returncode==0,(name,'compile',p.stderr)
                cases=[b''] if name=='float' else [bytes((n,)) for n in (0,1,31,32,33,127,255)]
                for data in cases:
                    native=subprocess.run([str(elf)],input=data,capture_output=True,timeout=10)
                    want=(native.returncode,native.stdout,native.stderr)
                    for profile in PROFILES:
                        p=subprocess.run([QEMU,'-cpu',profile,str(elf)],input=data,
                                         capture_output=True,timeout=20)
                        assert (p.returncode,p.stdout,p.stderr)==want,(name,profile,data,p.stderr)
                        result['profiles'][profile]=result['profiles'].get(profile,0)+1
            print('R235 QEMU cross-CPU matrix verified',result['profiles'])
    out=ROOT/'benchmarks/r235/cpu_matrix.json'
    out.parent.mkdir(parents=True,exist_ok=True)
    out.write_text(json.dumps(result,indent=2)+'\n')
if __name__=='__main__':main()
