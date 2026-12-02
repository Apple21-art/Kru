#!/usr/bin/env python3
"""Signed multiplication must reject invalid spans before reading magnitude.
Each native call is isolated, so a SIGSEGV is a failing test, not test-process loss.
"""
from pathlib import Path
import ctypes as C,json,resource,subprocess,sys,tempfile
ROOT=Path(__file__).resolve().parents[2];U=C.c_uint64;P=C.POINTER(U);Z=C.c_size_t

def probe(lib,kind):
 resource.setrlimit(resource.RLIMIT_CORE,(0,0));f=C.CDLL(lib).kru_big53_mul;f.argtypes=[P,Z,C.c_int,P,Z,C.c_int,P,Z,C.POINTER(C.c_int),P,Z];f.restype=C.c_int
 a=(U*1)(1);b=(U*1)(1);out=(U*2)(99,100);sg=C.c_int(7);aa=None if kind=='null-a' else a;bb=None if kind=='null-b' else b;n=(1<<61) if kind=='overflow-span' else 1;oc=2*n
 target=None if kind=='null-output' else out;sc=1 if kind=='null-workspace' else 0
 rc=f(aa,n,1,bb,n,1,target,oc,C.byref(sg),None,sc)
 assert rc==-1 and list(out)==[99,100] and sg.value==7,(kind,rc,list(out),sg.value)
 print(kind,'PASS')

if len(sys.argv)>1 and sys.argv[1]=='--probe':probe(sys.argv[2],sys.argv[3]);raise SystemExit(0)
with tempfile.TemporaryDirectory(prefix='kru-r140-null-') as td:
 d=Path(td);o=d/'native.o';so=d/'native.so';subprocess.run([ROOT/'kru','runtime','object','bigint53',o],check=True,capture_output=True);subprocess.run(['gcc','-shared','-nostdlib',o,'-o',so],check=True,capture_output=True)
 cases=('null-a','null-b','overflow-span','null-output','null-workspace')
 for kind in cases:
  p=subprocess.run([sys.executable,__file__,'--probe',so,kind],capture_output=True,timeout=10);assert p.returncode==0,(kind,p.returncode,p.stderr.decode())
 result=dict(invalid_span_checks=len(cases),output_and_sign_preserved=True,failures=[]);(ROOT/'evidence/r140/null_spans.json').write_text(json.dumps(result,indent=2)+'\n');print(json.dumps(result))
