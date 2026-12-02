#!/usr/bin/env python3
"""Native support metadata framing and failed-diagnostic regressions (dev only)."""
from pathlib import Path
import argparse,hashlib,json,os,shutil,subprocess,tempfile
ROOT=Path(__file__).resolve().parents[2]
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def main():
 ap=argparse.ArgumentParser();ap.add_argument('--cli',type=Path,default=ROOT/'kru');ap.add_argument('--observer',type=Path);ap.add_argument('--report',type=Path,default=ROOT/'docs/evidence/r165/native-support/error-regressions.json');a=ap.parse_args()
 td=Path(tempfile.mkdtemp(prefix='native-support-errors165-'));kit=td/'kit';kit.mkdir();rows=[]
 for row in json.loads((ROOT/'compiler/native_driver/support165.json').read_text())['files']:
  p=kit/row['path'];p.parent.mkdir(parents=True,exist_ok=True);shutil.copy2(ROOT/row['path'],p)
 shutil.copy2(a.cli,kit/'kru');(kit/'kru').chmod(0o755);nd=kit/'compiler/native_driver';nd.mkdir(exist_ok=True,parents=True)
 # Private candidate binaries have independent test fixture witnesses. Final
 # release qualification also reruns the independent release metadata probe.
 binary=(kit/'kru').read_bytes();parts=[]
 for i,pos in enumerate(range(0,len(binary),32768)):
  p=nd/f'driver75.part{i}.hex';p.write_text(' '.join(f'{b:02x}' for b in binary[pos:pos+32768])+'\n');parts.append(sha(p))
 metadata=nd/'native165.pins';metadata.write_text('native75_digest='+hashlib.sha256(binary).hexdigest()+'\n'+''.join(f'native75_part{i}_digest={h}\n' for i,h in enumerate(parts)));original=metadata.read_bytes()
 # Development-only ELF wrapper closes descriptors after the observer has
 # opened its report. argv1 mask: bit0/1/2 close stdin/stdout/stderr; bit3
 # maps stdout to /dev/full before exec; bit4 maps stderr to /dev/full. It never belongs to production kits.
 src=td/'io-wrapper.S';src.write_text('''.intel_syntax noprefix
.global _start
.section .text
_start:
 mov rbx,rsp
 mov r12,[rbx+16]
 movzx r12d,byte ptr [r12]
 sub r12d,'0'
 test r12d,8
 jz 1f
 mov eax,257
 mov edi,-100
 lea rsi,[rip+full]
 mov edx,1
 xor r10d,r10d
 syscall
 test eax,eax
 js bad
 mov r15d,eax
 mov edi,eax
 mov esi,1
 mov eax,33
 syscall
 cmp r15d,1
 je 1f
 mov edi,r15d
 mov eax,3
 syscall
1:
 test r12d,16
 jz 4f
 mov eax,257
 mov edi,-100
 lea rsi,[rip+full]
 mov edx,1
 xor r10d,r10d
 syscall
 test eax,eax
 js bad
 mov r15d,eax
 mov edi,eax
 mov esi,2
 mov eax,33
 syscall
 cmp r15d,2
 je 4f
 mov edi,r15d
 mov eax,3
 syscall
4:
 xor r15d,r15d
2:
 bt r12d,r15d
 jnc 3f
 mov edi,r15d
 mov eax,3
 syscall
3:
 inc r15d
 cmp r15d,3
 jb 2b
 mov rdi,[rbx+24]
 lea rsi,[rbx+24]
 mov rax,[rbx]
 lea rdx,[rbx+rax*8+16]
 mov eax,59
 syscall
bad:
 mov edi,127
 mov eax,60
 syscall
.section .rodata
full: .asciz "/dev/full"
''')
 subprocess.run(['as','--64','-o',str(td/'io-wrapper.o'),str(src)],check=True);subprocess.run(['ld','-z','noexecstack','-o',str(td/'io-wrapper'),str(td/'io-wrapper.o')],check=True)
 def run(name,args,expected=78,mask=None):
  command=[str(kit/'kru'),*map(str,args)]
  if mask is not None:command=[str(td/'io-wrapper'),chr(ord('0')+mask),*command]
  log=td/(name+'.exec.json')
  if a.observer:command=[str(a.observer.resolve()),str(log),str(td),'--',*command]
  p=subprocess.run(command,env=dict(os.environ,PATH='/nonexistent'),capture_output=True,timeout=20)
  row={'name':name,'status':p.returncode,'expected':expected,'passed':p.returncode==expected,'stdout':p.stdout.decode(errors='replace'),'stderr':p.stderr.decode(errors='replace')}
  if a.observer:
   j=json.loads(log.read_text());row.update(observer_events=j['events'],observer_denied=j['denied'],all_exec_native=all(x['elf'] and x['allowed'] for x in j['execs']))
  rows.append(row)
 run('baseline-bootstrap',['bootstrap'],expected=0)
 for name,payload in [('metadata-nul-tail',original+b'\0not-data\n'),('metadata-nul-only-tail',original+b'\0'),('metadata-nul-leading',b'\0'+original),('metadata-nul-value',original.replace(b'=',b'=\0',1)),('metadata-garbage-tail',original+b'garbage\n')]:
  metadata.write_bytes(payload);run(name,['bootstrap'])
 metadata.write_bytes(original)
 for mask in (2,6,7):run('bootstrap-closed-fds-'+str(mask),['bootstrap'],mask=mask)
 run('bootstrap-full-stdout',['bootstrap'],mask=8)
 run('bootstrap-full-stdout-closed-stderr',['bootstrap'],mask=12)
 registry=kit/'runtime/objects.tsv';before=registry.read_bytes();registry.write_bytes(before+b'bad\n');run('verification-closed-stderr',['runtime','list'],mask=4);run('verification-full-stderr',['runtime','list'],mask=16);registry.write_bytes(before)
 bad=td/'bad.hex';bad.write_text('xx\n');out=td/'existing-output';out.write_bytes(b'preserved\n');run('active-work-failure-closed-stderr',['seed-build',bad,out],mask=4);rows[-1]['output_preserved']=out.read_bytes()==b'preserved\n';rows[-1]['passed'] &= rows[-1]['output_preserved']
 leftovers=list(td.rglob('.kru-native-*'));rows.append({'name':'cleanup','passed':not leftovers,'leftovers':list(map(str,leftovers))})
 report={'passed':all(r['passed'] and not r.get('observer_denied',0) and r.get('all_exec_native',True) for r in rows),'driver_sha256':sha(a.cli),'support_source_sha256':sha(ROOT/'compiler/native_driver/support165.S'),'rows':rows,'groups':len(rows),'observer_events':sum(r.get('observer_events',0) for r in rows),'observer_denied':sum(r.get('observer_denied',0) for r in rows),'fixture':str(td)}
 a.report.parent.mkdir(parents=True,exist_ok=True);a.report.write_text(json.dumps(report,indent=2)+'\n');print(json.dumps(report,indent=2));raise SystemExit(0 if report['passed'] else 1)
if __name__=='__main__':main()
