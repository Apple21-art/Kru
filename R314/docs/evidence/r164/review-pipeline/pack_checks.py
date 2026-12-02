#!/usr/bin/env python3
"""Independent V3 signed fixtures, boundary probes and native RX observations."""
from pathlib import Path
import hashlib,json,os,signal,struct,subprocess as sp
R=Path(__file__).resolve().parents[4]
D=R/'build/review-pipeline/pack';D.mkdir(parents=True,exist_ok=True)
SOURCE=(R/'compiler/pack164/loader.S').read_text()
H=lambda b:hashlib.sha256(b).digest()
A=lambda n:(n+15)&~15
RESULT=[]
def command(args,data=None):return sp.run([str(v) for v in args],input=data,capture_output=True,timeout=15)
def checked(args):
 p=command(args);assert p.returncode==0,(args,p.stderr);return p

def fixture(label,n,mutate=None,large=None,budget_override=None,source=SOURCE,anchor_shift=0,edges=None):
 d=D/label;d.mkdir(exist_ok=True);depth=(n-1).bit_length();width=1<<depth;bot=min(depth,2);up=depth-bot
 body=[];layout=[];entry=[];pos=64+64*n;budget=0
 anchors=[min(i+anchor_shift,n-1) for i in range(0,n,4)]
 for i in range(n):
  code=(b'\xb8'+struct.pack('<I',i+1)+b'\xc3') if i else bytes.fromhex('b83c000000bf650000000f05')
  if large and i==large[0]:code=b'\x90'*large[1]+code
  rel=[]
  for target in (edges or {}).get(i,[]):
   code+=b'\xe8'+bytes(4);rel.append((len(code)-4,target))
  payload=b'KRBK0164'+struct.pack('<II',i,0)+b''.join(struct.pack('<II',*x) for x in rel)+code
  flag=2 if i in anchors else 0;length=len(payload)+32*bot+(32*up if flag else 0)
  body.append(payload);layout.append((pos,length,len(code),16+8*len(rel),len(rel),flag));pos=A(pos+length);budget+=A(len(payload))
 for i,(off,length,code,co,nr,flag) in enumerate(layout):
  anch=layout[anchors[i//4]];ptr=anch[0]+anch[1]-32*up
  fields=[off,length,code,co,nr,0,0 if i==0 else 3,0,flag,ptr]
  padding=bytes(16)
  if mutate:fields,padding=mutate(i,fields,padding,32*up)
  entry.append(struct.pack('<Q8IQ',*fields)+padding)
 leaves=[H(b'\0'+struct.pack('<I',i)+entry[i]+body[i]) if i<n else H(b'\2'+struct.pack('<I',i)) for i in range(width)]
 levels=[leaves]
 while len(levels[-1])>1:
  x=levels[-1];levels.append([H(b'\1'+x[j]+x[j+1]) for j in range(0,len(x),2)])
 header=struct.pack('<8s4I5Q',b'KRUPK164',3,n,width,1,64,64+64*n,64+64*n,pos,budget if budget_override is None else budget_override)
 raw=bytearray(pos);raw[:64]=header;raw[64:64+64*n]=b''.join(entry)
 for i,(payload,(off,length,*_)) in enumerate(zip(body,layout)):
  proof=b''.join(levels[j][(i>>j)^1] for j in range(bot))
  if i in anchors:proof+=b''.join(levels[j][(i>>j)^1] for j in range(bot,depth))
  raw[off:off+length]=payload+proof
 (d/'pack').write_bytes(raw)
 (d/'catalog.inc').write_text('.section .rodata\n.Lpack_header: .byte '+','.join(map(str,header))+'\n.Lpack_root: .byte '+','.join(map(str,levels[-1][0]))+'\n')
 src=source.replace('compiler/pack164/catalog.inc',str(d/'catalog.inc'));(d/'loader.S').write_text(src)
 checked(['as','--64','-I',R,'-o',d/'loader.o',d/'loader.S']);checked(['ld','-s','-z','noexecstack','-o',d/'loader',d/'loader.o'])
 return d,layout,entry

def invoke(d,i,emit=False):return command([d/'loader',*(['--emit'] if emit else []),d/'pack',i])

def ordinary_and_signed():
 totals=0
 for n in (2,3,5,6,7,15,17,255,256):
  d,_,_=fixture('partial-'+str(n),n,anchor_shift=0 if n%2 else 1)
  for i in range(1,n):
   p=invoke(d,i);assert (p.returncode,p.stdout)==(0,struct.pack('<Q',i+1)),(n,i,p)
   totals+=1
 RESULT.append(dict(case='independent-partial-groups-and-unaligned-proof-paths',counts=[2,3,5,6,7,15,17,255,256],native_runs=totals,status='PASS'))
 probes={
  'anchor-tail-minus1':(1,9,lambda e,u:e[9]-1),
  'anchor-tail-plus1':(1,9,lambda e,u:e[9]+1),
  'ordinary-proof-start-in-payload':(2,9,lambda e,u:e[0]),
  'ordinary-proof-last-byte-in-payload':(2,9,lambda e,u:e[0]-u+1),
  'ordinary-proof-first-byte-in-last-owned-byte':(2,9,lambda e,u:e[0]+e[1]-1),
  'ordinary-proof-below-payload-area':(2,9,lambda e,u:64),
  'ordinary-proof-u64-add-overflow':(2,9,lambda e,u:(1<<64)-u+1),
  'reserved-flags':(2,8,lambda e,u:4),
  'bit0-flags':(2,8,lambda e,u:1),
  'code-offset-truncated-nrel':(2,4,lambda e,u:0x20000000),
  'zero-code':(2,2,lambda e,u:0),
  'unaligned-payload-start':(2,0,lambda e,u:e[0]+1),
  'payload-u64-add-overflow':(2,0,lambda e,u:(1<<64)-16),
 }
 for label,(target,field,value) in probes.items():
  def change(i,e,p,u):
   if i==target:e[field]=value(e,u)
   return e,p
  d,_,_=fixture('signed-'+label,8,change,anchor_shift=1)
  p=invoke(d,target);assert p.returncode==1 and p.stdout==b'',(label,p)
 RESULT.append(dict(case='freshly-signed-structural-hostile-entries',cases=list(probes),rejections=len(probes),status='PASS'))
 # Exact maximum block size is legal; >65536 is rejected before copying.
 d,layout,_=fixture('exact-block65536',8,large=(2,65450),anchor_shift=1)
 assert layout[2][1]==65536,layout[2]
 p=invoke(d,2);assert (p.returncode,p.stdout)==(0,struct.pack('<Q',3)),p
 d,_,_=fixture('over-block65536',8,large=(2,65451),anchor_shift=1)
 p=invoke(d,2);assert p.returncode==1 and not p.stdout,p
 RESULT.append(dict(case='65536-byte-block-boundary',exact_accepted=True,one_byte_over_rejected=True,status='PASS'))

def rx_tail():
 needle='    cmp byte ptr [rip+.Lemit],0\n    jne .Lemit_elf\n'
 assert SOURCE.count(needle)==1
 pause='    mov eax,39\n    syscall\n    mov rdi,rax\n    mov esi,19\n    mov eax,62\n    syscall\n'
 source=SOURCE.replace(needle,pause+needle)
 d,layout,_=fixture('native-rx-tail',256,large=(1,4058),budget_override=4080,source=source)
 assert 16+layout[1][2]==4080
 samples=[]
 for emit in (False,True):
  p=sp.Popen([str(d/'loader'),*(['--emit'] if emit else []),str(d/'pack'),'1'],stdout=sp.PIPE,stderr=sp.PIPE)
  try:
   _,status=os.waitpid(p.pid,os.WUNTRACED);assert os.WIFSTOPPED(status) and os.WSTOPSIG(status)==signal.SIGSTOP,status
   maps=Path(f'/proc/{p.pid}/maps').read_text().splitlines();anon=[]
   for line in maps:
    fields=line.split();assert fields[1]!='rwxp',line
    if fields[1]=='r-xp' and len(fields)==5:
     lo,hi=[int(x,16) for x in fields[0].split('-')];anon.append(hi-lo)
   assert anon==[4096],anon
   os.kill(p.pid,signal.SIGCONT);out,err=p.communicate(timeout=10);assert p.returncode==0 and not err,(p.returncode,err)
   if emit:
    assert len(out)==512+4064,len(out)
    path=d/'emitted';path.write_bytes(out);path.chmod(0o755);assert command([path]).returncode==2
   else:assert out==struct.pack('<Q',2),out
   samples.append(dict(emit=emit,final_RX_mapping=anon[0],output_bytes=len(out)))
  finally:
   if p.poll() is None:p.kill();p.communicate()
 RESULT.append(dict(case='native-run-and-emit-WX-and-256-byte-scratch-tail-unmap',mapping_before_compaction=8192,permanent_payload_bytes=4080,compact_code_bytes=4064,observations=samples,status='PASS'))

def main():
 ordinary_and_signed();rx_tail()
 report=dict(status='PASS',loader_source_sha256=H(SOURCE.encode()).hex(),checks=RESULT)
 Path(__file__).with_name('pack-results.json').write_text(json.dumps(report,indent=2)+'\n');print(json.dumps(report,indent=2))
if __name__=='__main__':main()
