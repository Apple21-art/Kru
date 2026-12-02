#!/usr/bin/env python3
"""Read real native process smaps after successful run and RX transition.
A tiny first-party getpid/kill(SIGSTOP) injection pauses before normal exit.
No host interpreter runs inside measured processes; this is not timing data.
"""
from pathlib import Path
import json,os,re,signal,struct,subprocess as S
R=Path(__file__).resolve().parents[2];D=R/'build/pack163-memory';D.mkdir(parents=True,exist_ok=True)

def compile_pause(name,src):
    d=D/name;d.mkdir(exist_ok=True)
    assert src.count('.Lsuccess:\n')==1
    src=src.replace('.Lsuccess:\n','''.Lsuccess:
    mov eax,39
    syscall
    mov rdi,rax
    mov esi,19
    mov eax,62
    syscall
''')
    (d/'loader.S').write_text(src)
    S.run(['as','--64','-I',R,'-o',d/'loader.o',d/'loader.S'],check=True,capture_output=True)
    S.run(['ld','-s','-z','noexecstack','-o',d/'loader',d/'loader.o'],check=True,capture_output=True)
    return d/'loader'

def observe(loader,pack,ident,args=()):
    p=S.Popen([loader,pack,str(ident),*map(str,args)],stdout=S.PIPE,stderr=S.PIPE)
    try:
        _,status=os.waitpid(p.pid,os.WUNTRACED)
        assert os.WIFSTOPPED(status) and os.WSTOPSIG(status)==signal.SIGSTOP,status
        text=Path(f'/proc/{p.pid}/smaps').read_text();rollup=Path(f'/proc/{p.pid}/smaps_rollup').read_text()
        maps=[]
        for line in text.splitlines():
            m=re.match(r'^([0-9a-f]+)-([0-9a-f]+) (\S+) \S+ \S+ \S+\s*(.*)$',line)
            if m:maps.append(dict(start=int(m[1],16),end=int(m[2],16),permissions=m[3],pathname=m[4],rss_kib=0))
            elif line.startswith('Rss:'):maps[-1]['rss_kib']=int(line.split()[1])
        arena=[x for x in maps if x['permissions']=='r-xp' and not x['pathname']]
        assert len(arena)==1,arena
        arena=arena[0];row=dict(native_RSS_kib=int(re.search(r'^Rss:\s+(\d+)',rollup,re.M)[1]),arena_mapping_bytes=arena['end']-arena['start'],arena_RSS_kib=arena['rss_kib'],arena_permissions=arena['permissions'])
        os.kill(p.pid,signal.SIGCONT);out,err=p.communicate(timeout=5)
        assert p.returncode==0 and len(out)==8 and not err,(p.returncode,out,err)
        return row
    finally:
        if p.poll() is None:p.kill();p.communicate()

cat=json.loads((R/'runtime/pack163/catalog.json').read_text());ids={e['name']:e['id'] for e in cat['entries']};rows=[]
for version in (162,163):
    loader=compile_pause(f'r{version}',(R/f'compiler/pack{version}/loader.S').read_text());pack=R/f'runtime/pack{version}/math{version}.kpack'
    for label,ident,args in [('abs',ids['math::real160::bits::abs'],[13838435755002691584]),('isqrt',ids['math::disc160::int::isqrt'],[(1<<64)-1]),('all67',1,[])]:
        result=observe(loader,pack,ident,args);rows.append(dict(version=version,case=label,**result))
        if version==163:assert result['arena_mapping_bytes']==(49152 if label=='all67' else 4096),result
# Retain a regression for precompact payload<=4096 with proof spilling page2.
fixture=R/'build/pack163-fixtures/page-boundary-proof'
assert (fixture/'loader.S').is_file(),'run fixtures.py first'
loader=compile_pause('page-boundary-proof',(fixture/'loader.S').read_text())
result=observe(loader,fixture/'pack',1);assert result['arena_mapping_bytes']==4096 and result['arena_RSS_kib']==4,result
rows.append(dict(version=163,case='page-boundary-proof',**result))
report=dict(status='PASS',method='Native assembly copies of exact loaders pause with getpid/kill(SIGSTOP) at success, after actual selected execution. Parent reads Linux /proc/PID/smaps and smaps_rollup, then resumes and verifies normal eight-byte result. Instrumentation adds pause instructions; these are native self-mapping observations, not Python process RSS or latency measurements.',rows=rows)
(R/'docs/evidence/r163/pack-memory.json').write_text(json.dumps(report,indent=2)+'\n');print(json.dumps(report))
