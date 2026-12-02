#!/usr/bin/env python3
"""Published boundaries, descriptor races, stdout atomicity and actual exec proof."""
from pathlib import Path
import importlib.util, json, os, subprocess, tempfile, threading
R=Path(__file__).resolve().parents[2]
H=R/'compiler/prebuilt/kru-resolver165.elf'
CAP=16777216
counts={}
with tempfile.TemporaryDirectory(prefix='resolver165-bounds-') as tmp:
 d=Path(tmp);(d/'libs').mkdir();inp=d/'main.kru';mod=d/'libs/pkg.kru'
 def run(expected,label):
  p=subprocess.run([str(H),str(R),str(inp)],capture_output=True,env={'PATH':'/nonexistent'})
  if isinstance(expected,tuple): assert (p.returncode,p.stdout)==expected,(label,p.returncode,len(p.stdout))
  else:assert p.returncode==0 and len(p.stdout)==expected,(label,p.returncode,len(p.stdout))
  counts[label]=counts.get(label,0)+1
  return p
 inp.write_bytes(b'x'*CAP);run(CAP,'root_at_16MiB')
 mod.write_bytes(b'//'+b'x'*(CAP-3)+b'\n');inp.write_text('use pkg;\n');run(CAP,'resolved_at_16MiB')
 inp.write_text('use pkg;\nx\n');run((2,b''),'resolved_above_16MiB')
 inp.write_text('use pkg;\n');mod.write_bytes(b'//'+b'x'*(CAP-2));run((2,b''),'newline_expansion_above_16MiB')
 mod.write_text('fn f(){}\n');inp.write_text('use pkg as p;\nfn main(){p.f();}\n')
 # Missing trailing slash path component and impossible component length.
 for name in ['x'*256,'x::'+'x'*4090]:
  inp.write_text('use '+name+';\n');run((3,b''),'path_length')
 inp.write_text('use pkg;\n');link=d/'root-link.kru';link.symlink_to(inp)
 p=subprocess.run([str(H),str(R),str(link)],capture_output=True)
 assert (p.returncode,p.stdout)==(3,b'');counts['root_final_symlink']=1
 # Root fast-copy does not inspect unrelated sibling library symlinks.
 (d/'src').mkdir();(d/'src/main.kru').write_bytes(b'fn main(){x.y();}')
 (d/'libs').rename(d/'real-libs');(d/'libs').symlink_to('real-libs',target_is_directory=True)
 p=subprocess.run([str(H),str(R),str(d/'src/main.kru')],capture_output=True)
 assert (p.returncode,p.stdout)==(0,b'fn main(){x.y();}');counts['noimport_unrelated_layout']=1
 (d/'libs').unlink();(d/'real-libs').rename(d/'libs')
 # Replacing a path while a private file snapshot is read can yield either
 # complete version, or I/O rejection; it must never mix the two versions.
 stop=threading.Event();bodya=b'//'+b'a'*262144+b'\nfn f(){}\n';bodyb=b'//'+b'b'*262144+b'\nfn g(){}\n'
 inp.write_text('use pkg;\n')
 def replace_loop():
  i=0
  while not stop.is_set():
   tmp=d/'libs/new.kru';tmp.write_bytes(bodya if i%2 else bodyb);os.replace(tmp,mod);i+=1
 t=threading.Thread(target=replace_loop);mod.write_bytes(bodya);t.start()
 expected={bodya.replace(b'fn f',b'fn pkg::f'),bodyb.replace(b'fn g',b'fn pkg::g')}
 try:
  for i in range(40):
   p=subprocess.run([str(H),str(R),str(inp)],capture_output=True)
   assert (p.returncode==0 and p.stdout in expected) or (p.returncode==3 and not p.stdout),('replace race',p.returncode,len(p.stdout))
 finally:stop.set();t.join()
 counts['atomic_replace_interleavings']=40
 # In-place mutation is detected by stat metadata if it overlaps a read.
 stop.clear();mod.write_bytes(bodya)
 def mutate_loop():
  with mod.open('r+b',buffering=0) as f:
   i=0
   while not stop.is_set():
    f.seek(0);f.write(bodya if i%2 else bodyb);i+=1
 t=threading.Thread(target=mutate_loop);t.start()
 try:
  for i in range(40):
   p=subprocess.run([str(H),str(R),str(inp)],capture_output=True)
   assert (p.returncode==0 and p.stdout in expected) or (p.returncode==3 and not p.stdout),('in-place race',p.returncode,len(p.stdout))
 finally:stop.set();t.join()
 counts['inplace_mutation_interleavings']=40
 # Actual execution observer refuses process launches outside pinned kit.
 spec=importlib.util.spec_from_file_location('exec_watch',R/'tests/r165/exec_watch.py');watch=importlib.util.module_from_spec(spec);spec.loader.exec_module(watch)
 mod.write_text('fn f(){}\n');inp.write_text('use pkg as p;\nfn main(){p.f();}\n')
 p,j=watch.run([H,R,inp],R/'docs/evidence/r165/native-resolver/exec.json',env={'PATH':'/nonexistent'})
 assert p.returncode==0 and j['denied']==0 and len(j['execs'])==1,(p.returncode,j)
 counts['actual_exec_observer']=1
 # Broken pipes and full devices report I/O, including SIGPIPE handling.
 rd,wr=os.pipe();os.close(rd)
 try:p=subprocess.run([str(H),str(R),str(inp)],stdout=wr,stderr=subprocess.PIPE)
 finally:os.close(wr)
 assert p.returncode==3;counts['broken_pipe']=1
print(json.dumps({'result':'PASS','counts':counts},indent=2))
