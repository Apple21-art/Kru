"""Run fused compiler and generated ELF explicitly under each CPU model.
Wrapping only the CLI would let its execve children escape user-mode emulation.
"""
from pathlib import Path
import subprocess as S,os,hashlib,json,re
R=Path(__file__).resolve().parents[2];q=Path(os.environ.get('KRU_QEMU153',str(R.parent/'dev-qemu153/usr/bin/qemu-x86_64-static')));D=R/'build/r153-compiler-cpus';D.mkdir(parents=True,exist_ok=True)
models=['qemu64','core2duo','Nehalem','SandyBridge','Haswell','Broadwell','Skylake-Client','EPYC','EPYC-v3','Skylake-Server'];cases=['01_mixed_integers','02_recursion','04_control_flow','07_signed_constants','10_constant_division','12_cfg_integer_facts','15_native_rotates'];rows=[];fused=R/'compiler/prebuilt/kru-fused74.elf'
for name in cases:
 source=(R/f'examples/showcase/{name}.kru').read_bytes();ref=S.run([fused],input=source,capture_output=True,timeout=15);assert ref.returncode==0,(name,ref.stderr);assert ref.stdout[:4]==b'\x7fELF'
 for model in models:
  p=S.run([q,'-cpu',model,fused],input=source,capture_output=True,timeout=20);assert p.returncode==0 and p.stdout==ref.stdout,(name,model,p.returncode,p.stderr);out=D/(name+'-'+model);out.write_bytes(p.stdout);out.chmod(0o755)
  r=S.run([q,'-cpu',model,out],capture_output=True,timeout=20);assert r.returncode==0,(name,model,r.returncode,r.stderr);rows.append(dict(source=name,cpu_model=model,compile_exit=p.returncode,run_exit=r.returncode,elf_sha256=hashlib.sha256(p.stdout).hexdigest()))
# Additional import/library showcases are compiled through normal host CLI;
# their produced code is explicitly executed under every emulated model.
extra=[]
show=(R/'examples/showcase/run.sh').read_text()
for rel in re.findall(r'^  ([^\s]+\.kru)$',show,re.M):
 if Path(rel).stem in cases:continue
 src=R/'examples/showcase'/rel;out=D/('extra-'+src.stem);p=S.run([R/'kru','build',src,out],capture_output=True,timeout=30);assert p.returncode==0,(rel,p.stderr)
 for model in models:
  r=S.run([q,'-cpu',model,out],capture_output=True,timeout=20);assert r.returncode==0,(rel,model,r.returncode,r.stderr);extra.append(dict(source=rel,cpu_model=model,run_exit=0,elf_sha256=hashlib.sha256(out.read_bytes()).hexdigest()))
print('Compiler CPU compatibility PASS:',len(rows),'direct fused compile+execute pairs;',len(extra),'additional showcase executions')
(R/'evidence/r153/compiler-cpus.json').write_text(json.dumps(dict(scope='Compatibility/executable-byte identity only.7distinct direct sources,70compilations and70executions;10additional host-resolved showcases,100CPU-model executions.17distinct programs total,not170distinct programs or physical timing. Explicit emulation at both native stages avoids child-exec escape. Full language/i586/ARM support not implied.',fused_sha256=hashlib.sha256(fused.read_bytes()).hexdigest(),rows=rows,extra=extra),indent=2)+'\n')
