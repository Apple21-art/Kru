#!/usr/bin/env python3
"""Negative/release-invariant testing, offline. Uses native tools for compilation."""
from pathlib import Path
import hashlib,os,subprocess,tempfile,fcntl
ROOT=Path(__file__).resolve().parents[1]
DEV=ROOT/'tools/experimental/r289'
BIN=(DEV/'kru-ir32-machine-r289',DEV/'kru-ssa-machine-r289')
BASE=(ROOT/'kru',ROOT/'kru-wide180',ROOT/'tools/experimental/r287/kru-ssa-machine-r287')
checks=0

def ck(ok,note):
 global checks
 checks+=1
 if not ok:raise AssertionError(note)

def hash(p):return hashlib.sha256(p.read_bytes()).hexdigest()

def run(args,**kwargs):return subprocess.run([str(x) for x in args],stdout=subprocess.PIPE,stderr=subprocess.PIPE,timeout=20,**kwargs)

def main():
 before={str(p):hash(p) for p in (*BIN,*BASE)}
 with tempfile.TemporaryDirectory(prefix='r289_safety_') as td:
  d=Path(td)
  p=d/'success.elf'
  q=run(['sh',DEV/'build_source.sh',ROOT/'tests/r289/branch_true.kru',p])
  ck(q.returncode==0 and p.read_bytes()[:4]==b'\x7fELF',('transactional source build',q.returncode,q.stderr))
  ck(len(p.read_bytes())<1000,'compact real CFG source ELF exceeded 1000 bytes')
  frozen=hash(p)
  q=run(['sh',DEV/'build_source.sh',ROOT/'tests/r289/branch_false.kru',p])
  ck(q.returncode==17 and hash(p)==frozen,'existing output overwritten')
  unsupported=d/'unsupported.kru';unsupported.write_text('fn main()->i64{var v:i64=1;while v<3{v=v+1;}ret v;}')
  missing=d/'reject.elf'
  q=run(['sh',DEV/'build_source.sh',unsupported,missing])
  ck(q.returncode!=0 and not missing.exists(),'unsafe source published an ELF')
  ck(not list(d.glob('.kru-r289.*')),'staged compiler garbage remains after failure')
  lock=ROOT/'.kru-build.lock'
  with lock.open('a+b') as fp:
   fcntl.flock(fp,fcntl.LOCK_EX|fcntl.LOCK_NB)
   q=run(['sh',DEV/'rebuild.sh'])
   ck(q.returncode==75,('simultaneous native rebuild admitted',q.returncode,q.stderr))
  ck(all(hash(p)==before[str(p)] for p in BIN),'competing rebuild damaged installed helpers')
  fake=d/'as';fake.write_text('#!/bin/sh\nexit 99\n');fake.chmod(0o755)
  q=run(['sh',DEV/'rebuild.sh'],env={**os.environ,'PATH':f'{d}:{os.environ["PATH"]}'})
  ck(q.returncode!=0 and all(hash(p)==before[str(p)] for p in BIN),'failed assembler published helper')
  ck(not list(DEV.glob('.build.*')),'staged native rebuild directory leaked')
 ck(all(hash(p)==before[str(p)] for p in BASE),'existing compiler/backend was modified')
 print(f'R289 release safety: {checks} checks passed (publication, collisions, lock, rollback, baseline hashes)')

if __name__=='__main__':main()
