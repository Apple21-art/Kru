#!/usr/bin/env python3
"""Actual native Kru naive failures, plus the R163 missing-module control."""
import json, struct, subprocess, tempfile
from pathlib import Path
R=Path(__file__).resolve().parents[2]
def b(x):return struct.unpack('<Q',struct.pack('<d',x))[0]
controls={
 'norm_overflow': f'let a:={b(1e300)}u64;let s:=f64_add_bits(f64_mul_bits(a,a),f64_mul_bits(a,a));if s==9218868437227405312u64{{ret 17}}ret 0',
 'norm_underflow': f'let a:={b(1e-300)}u64;let s:=f64_add_bits(f64_mul_bits(a,a),f64_mul_bits(a,a));if s==0u64{{ret 19}}ret 0',
 'division_overflow': f'let a:={b(1e300)}u64;let d:=f64_add_bits(f64_mul_bits(a,a),f64_mul_bits(a,a));let q:=f64_div_bits(d,d);if (q & 9221120237041090560u64)==9221120237041090560u64{{ret 23}}ret 0',
}
rows=[]
with tempfile.TemporaryDirectory() as t:
 t=Path(t)
 for name,body in controls.items():
  s=t/'red.kru';e=t/'red.elf';s.write_text('pub fn main()->i32{'+body+'}')
  p=subprocess.run([R/'kru','fast-build',s,e],capture_output=True);assert p.returncode==0,p.stderr
  q=subprocess.run([e],capture_output=True);assert q.returncode in (17,19,23),(name,q.returncode)
  rows.append(dict(control=name,compiled=True,observed_failure_exit=q.returncode))
 s.write_text('use std::math::cx164;\npub fn main()->i32{let z:=math::cx164::new(0u64,0u64);ret 0}')
 baseline=R.parent/'Kru-R163-Baseline'
 assert (baseline/'kru').is_file(),baseline
 p=subprocess.run([baseline/'kru','fast-build',s,e],capture_output=True)
 rows.append(dict(control='missing_source_API',rejected=p.returncode!=0,stderr=p.stderr.decode()))
 assert p.returncode!=0
 p=subprocess.run([R/'kru','fast-build',s,e],capture_output=True)
 assert p.returncode==0,p.stderr
 q=subprocess.run([e],capture_output=True);assert q.returncode==0
 rows.append(dict(control='current_source_API',compiled=True,exit=q.returncode))
out=R/'docs/evidence/r164/complex/red.json';out.write_text(json.dumps(rows,indent=2)+'\n');print(json.dumps(rows))
