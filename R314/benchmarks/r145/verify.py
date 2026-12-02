#!/usr/bin/env python3
"""Evidence consistency; never substitutes for executing numerical oracles."""
from pathlib import Path
from collections import defaultdict
import csv,hashlib,json,math,statistics
ROOT=Path(__file__).resolve().parents[2];E=ROOT/'evidence/r145'
manifest=json.loads((E/'benchmark-manifest.json').read_text())
for f in manifest['artifacts']:
 p=ROOT/f['path'];assert p.stat().st_size==f['bytes'] and hashlib.sha256(p.read_bytes()).hexdigest()==f['sha256'],p
for family,name in [('math52','libkru_mp52'),('bigint53','libkru_bigint53')]:
 raw=bytes.fromhex((ROOT/'runtime'/family/(name+'.o.hex')).read_text())
 assert raw==(ROOT/f'build/r145/{family}-candidate.o').read_bytes()
data=json.loads((E/'analysis.json').read_text());groups=defaultdict(list);count=0
for family in ('bigint53','math52'):
 for p in range(3):
  seen=set();batches=defaultdict(set)
  for r in csv.DictReader((E/f'{family}-p{p}-raw.csv').open()):
   op=r['operation'];n=int(r['dividend_limbs']);m=int(r['divisor_limbs']);s=int(r['seed']);t=int(r['trial']);b=int(r['bank']);batch=int(r['batch'])
   key=op,n,m,s,t,b;assert key not in seen;seen.add(key)
   assert b in range(3) and s in range(5) and t in range(5)
   assert abs(float(r['ns'])-int(r['total_ns'])/batch)<=1e-6
   batches[op,n,m,s,t].add(batch);groups[family,op,n,m,b,p,s].append(float(r['ns']));count+=1
  assert all(len(v)==1 for v in batches.values())
  assert len(seen)==(42 if family=='bigint53' else 33)*75
assert all(len(v)==5 for v in groups.values())
for r in data['cases']:
 ratios=[]
 for p in range(3):
  for s in range(5):
   k=r['family'],r['operation'],r['an'],r['bn']
   ratios.append(statistics.median(groups[*k,1,p,s])/statistics.median(groups[*k,0,p,s]))
 assert math.isclose(math.prod(ratios)**(1/len(ratios)),r['versus_r144']['ratio'],rel_tol=1e-12)
assert count==16875
aa=json.loads((E/'aa-analysis.json').read_text());assert aa['timed_bank_batches']==16875
mem=json.loads((E/'memory.json').read_text());assert len(mem['rows'])==mem['exact_products']==12
hashes=defaultdict(set)
for r in mem['rows']:hashes[r['seed']].add(r['output_sha256'])
assert all(len(v)==1 for v in hashes.values())
print('PASS: final images, observer/source identities, complete matched batches, paired ratios, A/A counts and memory output identities')
