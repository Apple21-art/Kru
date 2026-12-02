"""Independent small-domain validation plus the exact mathematical arguments.
Not Lean certification and not an unbounded machine-code proof.
"""
from pathlib import Path
from math import gcd
import json
checks=0
for m in range(1,9):
 for n in range(1,9):
  for r in range(-12,13):
   for c in range(-12,13):
    actual=len({i*r+j*c for i in range(m) for j in range(n)})==m*n
    if m==1:pred=n==1 or c!=0
    elif n==1:pred=r!=0
    elif r==0 or c==0:pred=False
    else:g=gcd(abs(r),abs(c));pred=abs(c)//g>=m or abs(r)//g>=n
    assert actual==pred,(m,n,r,c);checks+=1
# A collision has r*di=-c*dj; the primitive nonzero solution is
# (|c|/g,|r|/g), up to signs and a nonzero integer multiple. It fits
# the index-difference rectangle iff BOTH coordinates are below shape.
# Linear view extrema occur at corners; each coefficient independently
# contributes its minimum/maximum. Checked signed products/sums and the
# capacity bound then cover every element, not just the four corners.
# The blocked traversal partitions J by32,K by64(or all K),I by8.
# Each tile starts at+0 on its first K panel, thereafter reloads rounded C.
# Therefore each active result sees the exact original ascending K order.
report=dict(status='CHECKED bounded enumeration; mathematical argument above',injectivity_cases=checks,proof_scope='integer lattice injectivity and corner extrema argument; no Lean/ISA proof claim')
root=Path(__file__).resolve().parents[2];(root/'evidence/r152/invariants.json').write_text(json.dumps(report,indent=2)+'\n');print(report)
