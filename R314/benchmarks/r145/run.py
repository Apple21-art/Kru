#!/usr/bin/env python3
"""Sequential pinned timing window; no builds, tests or agents concurrently."""
from pathlib import Path
import subprocess,hashlib,json,os,platform
ROOT=Path(__file__).resolve().parents[2];D=ROOT/'build/r145';E=ROOT/'evidence/r145';commands=[]
for process in range(3):
 for family in ('bigint53','math52'):
  prefix=E/f'{family}-p{process}';cmd=['taskset','-c','0',str(D/'paired-final'),str(D/f'{family}-baseline.so'),str(D/f'{family}-candidate.so'),str(prefix)+'-raw.csv']
  if family=='math52':cmd+=['--mul-only']
  commands.append(cmd)
  with open(str(prefix)+'.csv','w') as stdout,open(str(prefix)+'.log','w') as stderr:subprocess.run(cmd,check=True,stdout=stdout,stderr=stderr)
  print(f'{family} process {process} PASS',flush=True)
for family in ('bigint53','math52'):
 prefix=E/f'{family}-held-out';cmd=['taskset','-c','0',str(D/'held-out'),str(D/f'{family}-baseline.so'),str(D/f'{family}-candidate.so'),str(prefix)+'-raw.csv','--mul-only'];commands.append(cmd)
 with open(str(prefix)+'.csv','w') as stdout,open(str(prefix)+'.log','w') as stderr:subprocess.run(cmd,check=True,stdout=stdout,stderr=stderr)
 print(f'{family} held-out PASS',flush=True)
files=list(D.glob('*candidate*'))+list(D.glob('*baseline*'))+[D/'paired-final',D/'held-out',ROOT/'benchmarks/r145/paired.c']
gmp=Path('/usr/lib/x86_64-linux-gnu/libgmp.so.10').resolve()
metadata=dict(scope='paired matched native math APIs, not source compiler comparison',commands=commands,
 gmp_version='6.3.0 (observer checks64-bit limbs)',gmp_path=str(gmp),gmp_sha256=hashlib.sha256(gmp.read_bytes()).hexdigest(),
 platform=platform.platform(),cpu_info=Path('/proc/cpuinfo').read_text().split('\n\n')[0],affinity=[0],
 timer='CLOCK_MONOTONIC_RAW',processes=3,operand_sets=5,trials=5,order='deterministic randomized rotation/direction, srand145',
 cold_class='warm process; resident allocated buffers, no hardware cache flush',
 artifacts=[dict(path=str(f.relative_to(ROOT)),bytes=f.stat().st_size,sha256=hashlib.sha256(f.read_bytes()).hexdigest()) for f in files],
 energy_joules='UNKNOWN',hardware_counters='UNKNOWN',compiler_stage_changed=False)
(E/'benchmark-manifest.json').write_text(json.dumps(metadata,indent=2)+'\n')
