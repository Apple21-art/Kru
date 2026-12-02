#!/usr/bin/env python3
"""Developer-only independent x86 decoder audit of R86 fast-leaf encodings.
Counts *decoded runtime instructions* in produced byte streams, not HIR
records or source expressions. GNU objdump is never used by Kru builds.
"""
import json,re,struct,subprocess,tempfile
from pathlib import Path
from cost_oracle import ROOT,OLD,NEW,cmd,function

CASES=[('i64',x) for x in (-129,-128,-127,-7,-2,-1,0,1,2,3,4,5,7,8,9,16,63,127,128,256,32767)]
CASES += [('u64',x) for x in (0,1,2,3,4,5,7,8,9,16,63,127,128,256,32767)]

def disassemble(elf,tmp):
    start=0x209+struct.unpack_from('<i',elf,0x205)[0]+8
    # These are nonbranching, one-argument leafs; second function is last.
    tmp.write_bytes(elf[start:])
    out=subprocess.check_output(['objdump','-D','-b','binary','-m','i386:x86-64','-Mintel',str(tmp)],text=True)
    ins=[]
    for line in out.splitlines():
        match=re.match(r'^\s*[0-9a-f]+:\s+((?:[0-9a-f]{2} )+)\s*(\S+)(.*)$',line)
        if match:
            ins.append((match.group(2),match.group(3).strip()))
    assert ins and ins[-1][0].startswith('ret'),ins
    return ins

def main():
    report=[]
    with tempfile.TemporaryDirectory(prefix='kru-r86-disasm-') as d:
        d=Path(d)
        for typ,factor in CASES:
            (d/'a.kru').write_text(function(typ,factor,'fast'))
            cmd(ROOT/'kru','typed-ssa',d/'a.kru',d/'a.ssa')
            cmd(ROOT/'kru','ssa-machine',d/'a.ssa',d/'a.mach')
            data=(d/'a.mach').read_bytes()
            old=cmd(OLD,input=data);new=cmd(NEW,input=data)
            old_ops=disassemble(old,d/'old.bin');new_ops=disassemble(new,d/'new.bin')
            assert len(new_ops)<=len(old_ops),(typ,factor,old_ops,new_ops)
            assert len(new)<=len(old),(typ,factor,'bytes grew')
            report.append({'type':typ,'factor':factor,'old_instruction_count':len(old_ops),
                           'new_instruction_count':len(new_ops),'old_bytes':len(old),
                           'new_bytes':len(new),'old_asm':old_ops,'new_asm':new_ops})
            print(f'PASS {typ} mul {factor}: {len(old_ops)} -> {len(new_ops)} runtime instructions',flush=True)
    (ROOT/'docs/verification/r86/encoding-audit.json').write_text(json.dumps(report,indent=2)+'\n')
    print('PASS',len(report),'decoded instruction streams (no instruction or byte growth)',flush=True)
if __name__=='__main__':main()
