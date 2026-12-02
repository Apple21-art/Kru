#!/usr/bin/env python3
"""Native backend-only resident high-water snapshots at publication.
The test-only stop can slightly change image layout. Excludes CLI and is not
simultaneous whole-toolchain memory accounting or a worst-case RAM proof.
"""
from pathlib import Path
import json,os,signal,subprocess,tempfile
from cases import cases as broad_cases
cases=dict(broad_cases)
from feature_cases import cases as feature_cases
cases.update(feature_cases)
R=Path(__file__).resolve().parents[2]
def run(args):return subprocess.run([str(x) for x in args],capture_output=True,cwd=R,timeout=30)
def main():
 result={'release':'R302','scope':'instrumented backend only, no CLI; after complete codegen before atomic publication; eight fixtures including selected/declined multiplication, not worst-case memory','cases':{}}
 with tempfile.TemporaryDirectory(prefix='kru-r302-memory-') as td:
  d=Path(td);obj=d/'profile.o';exe=d/'profile'
  flags=['C294_TEST_STOP_BEFORE_COMMIT=1','KRU_MAX_FUNCTIONS=4096','KRU_MAX_INPUT_MIB=4','KRU_MAX_OUTPUT_MIB=8','KRU_MAX_STRING_BYTES=32778','KRU_MAX_LOCALS=4096','KRU_SSA_BUDGET_KIB=16384','KRU_SSA_NODES=131072','KRU_SSA_EDGES=524288']
  args=['as','--64',*[x for f in flags for x in ('--defsym',f)],'-I',R,'-o',obj,R/'compiler/machine/wide179.S'];p=run(args);assert p.returncode==0,p.stderr
  p=run(['ld','-s','-pie','--no-dynamic-linker','--build-id=none','-z','noexecstack','-o',exe,obj]);assert p.returncode==0,p.stderr
  for name in ('branch','xorshift','xorshift64','pressure','zero32','power_wide64','plus_wide64','declined_wide64'):
   src=d/(name+'.kru');src.write_text(cases[name][0]);out=d/(name+'.elf')
   p=subprocess.Popen([str(exe),str(src),str(out),'--cfg-native'],stdout=subprocess.PIPE,stderr=subprocess.PIPE,cwd=R)
   try:
    _,status=os.waitpid(p.pid,os.WUNTRACED);assert os.WIFSTOPPED(status),(name,status)
    fields={}
    for line in Path(f'/proc/{p.pid}/status').read_text().splitlines():
     k,_,rest=line.partition(':')
     if k in ('VmPeak','VmSize','VmHWM','VmRSS'):fields[k+'_kib']=int(rest.split()[0])
    assert not out.exists(),'output visible before publication';result['cases'][name]=fields
   finally:
    p.kill();p.communicate(timeout=3)
 (R/'R302-Native-Memory.json').write_text(json.dumps(result,indent=2)+'\n');print(json.dumps(result,indent=2))
if __name__=='__main__':main()
