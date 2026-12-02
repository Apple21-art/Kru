#!/usr/bin/env python3
"""Coverage bookkeeping schema, not a replacement for executing regressions."""
from pathlib import Path
import json
ROOT=Path(__file__).resolve().parents[2]
r=json.loads((ROOT/'R299-Coverage-Matrix.json').read_text());dims=set(r['required_dimensions']);seen=set()
for feature in r['features']:
 assert feature['id'] not in seen;seen.add(feature['id'])
 assert feature['status'] in ('implemented_bounded','blocked') and feature['scope']
 covered=feature['dimensions'];na=feature.get('not_applicable',{})
 assert not set(covered)&set(na) and set(covered)|set(na)==dims
 assert all(isinstance(s,str) and s.strip() for s in [*covered.values(),*na.values()])
 assert feature['tests'] and feature['uncovered']
 for path in feature['tests']:assert (ROOT/path).is_file(),path
assert r['v1_retirement_gate']==r['all_competitor_gate']=='BLOCKED'
assert r['schema_check_is_not_semantic_proof'] is True
for name in ('AGENTS.md','TESTING_REQUIREMENTS.md'):assert (ROOT/name).is_file()
print(json.dumps({'coverage_contracts':len(seen),'required_dimensions':len(dims),'bookkeeping':'passed; semantic tests run separately','full_v1':'BLOCKED'}))
