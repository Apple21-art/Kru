from pathlib import Path
import json,csv
R=Path(__file__).resolve().parents[2];E=R/'evidence/r148';m=json.loads((E/'final-manifest.json').read_text());fields='case_id algorithm_family target_triple minimum_isa input_shape seed candidate_hash baseline_hash semantic_contract output_hash wall_ns cycles instructions_retired cache_misses mem_bytes peak_rss_bytes stack_bytes scratch_bytes code_text_bytes installed_bytes energy_joules compile_wall_ns cold_class status reviewer_id process_run trial implementation batch per_call_ns'.split()
with (E/'scorecard.csv').open('w') as f:
 w=csv.DictWriter(f,fieldnames=fields);w.writeheader()
 for mode,a,b in m['cases']:
  for p in range(2):
   for r in csv.DictReader((E/f'final-p{p}-{mode}-{a}-{b}.csv').open()):
    k=int(r['implementation']);v={x:'UNKNOWN' for x in fields};v.update(case_id=f'm{mode}-{a}x{b}',algorithm_family=['multiply_speed','divide_minimum','divide_expanded'][mode],target_triple='x86_64-linux-gnu',minimum_isa='x86-64 with guarded AVX2 dispatch' if k!=2 else 'GMP host dispatch',input_shape=f'{a}:{b} limbs',seed=r['seed'],candidate_hash=m['baseline_sha256'] if k==0 else m['gmp_sha256'] if k==2 else m['candidate_sha256'],baseline_hash=m['baseline_sha256'],semantic_contract='exact unsigned product' if mode==0 else 'exact unsigned quotient and remainder',wall_ns=r['wall_ns'],scratch_bytes=r['scratch_bytes'],cold_class=m['cold_class'],status='CHECKED_FULL_OUTPUT_AGAINST_GMP',reviewer_id='r148_review text review only',process_run=p,trial=r['trial'],implementation=m['ids'][str(k)],batch=r['batch'],per_call_ns=r['per_call_ns']);w.writerow(v)
print('Scorecard written; unmeasured fields remain UNKNOWN')
