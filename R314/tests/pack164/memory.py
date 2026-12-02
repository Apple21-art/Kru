#!/usr/bin/env python3
"""Read real native process smaps after successful run and RX transition.
A tiny first-party getpid/kill(SIGSTOP) injection pauses before normal exit.
No host interpreter runs inside measured processes; this is not timing data.
"""
from pathlib import Path
import json,os,re,signal,statistics,struct,subprocess as S
R=Path(__file__).resolve().parents[2];D=R/'build/pack164-memory';D.mkdir(parents=True,exist_ok=True)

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
        arena=arena[0];stack=sum(x['rss_kib'] for x in maps if x['pathname']=='[stack]')
        row=dict(native_RSS_kib=int(re.search(r'^Rss:\s+(\d+)',rollup,re.M)[1]),stack_RSS_kib=stack,nonstack_RSS_kib=sum(x['rss_kib'] for x in maps if x['pathname']!='[stack]'),arena_mapping_bytes=arena['end']-arena['start'],arena_RSS_kib=arena['rss_kib'],arena_permissions=arena['permissions'])
        os.kill(p.pid,signal.SIGCONT);out,err=p.communicate(timeout=5)
        assert p.returncode==0 and len(out)==8 and not err,(p.returncode,out,err)
        return row
    finally:
        if p.poll() is None:p.kill();p.communicate()

CONTROL=R/'tests/pack164/frozen163'
assert (CONTROL/'catalog.inc').is_file(),'Preserve the frozen-format control before refreshing production'
cat=json.loads((CONTROL/'catalog.json').read_text());ids={e['name']:e['id'] for e in cat['entries']};rows=[]
loaders={163:compile_pause('r163',(R/'compiler/pack163/loader.S').read_text()),164:compile_pause('r164',(CONTROL/'loader.S').read_text().replace('compiler/pack164/catalog.inc',str(CONTROL/'catalog.inc')))}
samples={(version,label):[] for version in loaders for label in ('abs','isqrt','all67')}
# Repeated interleaved native launches expose Linux initial-stack ASLR page
# variation instead of treating a single noisy total RSS as a regression.
for trial in range(17):
    for label,ident,args in [('abs',ids['math::real160::bits::abs'],[13838435755002691584]),('isqrt',ids['math::disc160::int::isqrt'],[(1<<64)-1]),('all67',1,[])]:
        for version in ((163,164) if trial%2==0 else (164,163)):
            result=observe(loaders[version],CONTROL/'math164.kpack' if version==164 else R/'runtime/pack163/math163.kpack',ident,args)
            assert result['arena_mapping_bytes']==(49152 if label=='all67' else 4096),result
            samples[version,label].append(result)
for (version,label),observations in samples.items():
    fields=('native_RSS_kib','stack_RSS_kib','nonstack_RSS_kib')
    row=dict(version=version,case=label,sample_count=len(observations),**{field:statistics.median(x[field] for x in observations) for field in fields},
        native_RSS_samples_kib=[x['native_RSS_kib'] for x in observations],
        stack_RSS_samples_kib=[x['stack_RSS_kib'] for x in observations],
        nonstack_RSS_samples_kib=[x['nonstack_RSS_kib'] for x in observations],
        arena_mapping_bytes=observations[0]['arena_mapping_bytes'],arena_RSS_kib=observations[0]['arena_RSS_kib'],arena_permissions='r-xp')
    rows.append(row)
comparisons=[]
for label in ('abs','isqrt','all67'):
    old=next(x for x in rows if x['case']==label and x['version']==163)
    new=next(x for x in rows if x['case']==label and x['version']==164)
    assert max(new['nonstack_RSS_samples_kib'])<=max(old['nonstack_RSS_samples_kib']),(label,old,new)
    assert new['arena_mapping_bytes']==old['arena_mapping_bytes'] and new['arena_RSS_kib']==old['arena_RSS_kib']
    comparisons.append(dict(case=label,equal_or_lower_nonstack_RSS=True,same_RX_arena_bytes=True,total_RSS_median_delta_kib=new['native_RSS_kib']-old['native_RSS_kib']))
# Retain both depth1 and maximum-depth proof page crossing regressions.
for case in ['page-boundary-proof','page-boundary-proof256']:
    fixture=R/'build/pack164-fixtures'/case
    assert (fixture/'loader.S').is_file(),'run fixtures.py first'
    loader=compile_pause(case,(fixture/'loader.S').read_text())
    result=observe(loader,fixture/'pack',1);assert result['arena_mapping_bytes']==4096 and result['arena_RSS_kib']==4,result
    rows.append(dict(version=164,case=case,**result))
report=dict(status='PASS',format_only=True,format_control=str(CONTROL),method='Native assembly copies of exact loaders pause with getpid/kill(SIGSTOP) at success, after actual selected execution. Parent reads Linux /proc/PID/smaps and smaps_rollup, then resumes and verifies normal eight-byte result. Seventeen interleaved fresh launches per production case expose one-page initial-stack ASLR variation; nonstack RSS and RX arenas are compared separately. These are native process observations, not Python RSS or latency measurements.',comparisons=comparisons,rows=rows)
(R/'docs/evidence/r164/pack-memory.json').write_text(json.dumps(report,indent=2)+'\n');print(json.dumps(dict(status='PASS',comparisons=comparisons)))
