from pathlib import Path
import subprocess as S,time,os,json
R=Path(__file__).resolve().parents[2];E=R/'evidence/r156'
# Wait only for the already registered measurement window;never overlap full-suite load.
assert json.loads((E/'study-manifest.json').read_text()).get('finish'),'measurement incomplete'
p=R/'compiler/native_driver/driver75.S';p.write_text(p.read_text().replace('Kru R155 (','Kru R156 ('));(R/'VERSION').write_text('R156\n')
with (E/'driver.log').open('w') as f:S.run(['python3',R/'compiler/native_driver/development_build.py'],cwd=R,stdout=f,stderr=S.STDOUT,check=True)
with (E/'verification.log').open('w') as f:S.run(['python3',R/'tools/development/verify156.py'],cwd=R,stdout=f,stderr=S.STDOUT,check=True)
with (E/'rebuild.log').open('w') as f:S.run(['python3',R/'tools/development/rebuild_stages.py'],cwd=R,stdout=f,stderr=S.STDOUT,check=True)
