"""Development-only fixture generator; generated .raw packets run without Python."""
import struct
from pathlib import Path
out=Path(__file__).resolve().parent

def r(op,d=0,a=0,b=0,imm=0):
    return struct.pack('<BHHHIB',op,d,a,b,imm,0)

def pkt(records,tags,ret=1):
    n=len(records)
    return (b'KRMAC178'+struct.pack('<II',1,n)+struct.pack('<HHI',0,n,0)+b''.join(records)+
        b'KRMTYP78'+struct.pack('<II',1,n)+bytes([ret])+bytes(16)+struct.pack('<H',len(tags))+bytes(tags)+b'\0')

# Linux getpid is deliberately unused. The optimizer must retain this side effect.
valid=[r(1,0,imm=39),r(11,1,0),r(103,2,1,0),r(1,3,imm=93),r(6,3)]
base=[2,2,2,1]
cases={
    'valid_unused_syscall.raw':(valid,base),
    'invalid_syscall_seven_args.raw':([*valid[:2],r(103,2,1,7),*valid[3:]],base),
    'invalid_syscall_imm.raw':([*valid[:2],r(103,2,1,0,imm=1),*valid[3:]],base),
    'invalid_syscall_unstaged.raw':([valid[0],r(1,1,imm=39),*valid[2:]],base),
    'invalid_syscall_wrong_stage_dst.raw':([valid[0],r(11,0,0),*valid[2:]],base),
    'invalid_syscall_wrong_stage_tag.raw':(valid,[2,1,2,1]),
    'invalid_syscall_wrong_result_tag.raw':(valid,[2,2,1,1]),
    'invalid_syscall_staging_out_of_bounds.raw':([*valid[:2],r(103,2,3,0),*valid[3:]],base),
    'invalid_syscall_undefined_stage.raw':([r(1,0,imm=39),r(11,1,3),*valid[2:]],base),
}
# A nonconstant conditional branch skips a floating-point overwrite. The
# next instruction is a branch target directly after an XMM-producing record.
# Reusing XMM0 at the target would read an operation that never executed.
branch=[
    r(1,0,imm=2),r(56,1,0),r(1,2,imm=3),r(56,3,2),
    r(44,4,1,3),r(1,5,imm=39),r(11,6,5),r(103,7,6,0),
    r(1,8,imm=0),r(24,9,7,8),r(8,0,9,imm=12),
    r(46,4,1,3),r(44,10,4,3),r(1,11,imm=8),r(56,12,11),
    r(57,13,10,12),r(8,0,13,imm=19),
    r(1,14,imm=95),r(6,14),r(1,15,imm=3),r(6,15)
]
branch_tags=[1,10,1,10,10,2,2,2,2,1,10,1,10,1,1,1]
cases['valid_xmm_branch_target.raw']=(branch,branch_tags)
# Same CFG defect with R217-compatible opcodes only (GETC returns -1 at EOF).
# Expected exit 95. R217's stale target table spuriously returns 3.
compat=[
    r(1,0,imm=2),r(56,1,0),r(1,2,imm=3),r(56,3,2),
    r(44,4,1,3),r(43,5),r(1,6,imm=0),r(14,7,5,6),
    r(8,0,7,imm=10),r(46,4,1,3),r(44,8,4,3),
    r(1,9,imm=8),r(56,10,9),r(57,11,8,10),
    r(8,0,11,imm=17),r(1,12,imm=95),r(6,12),
    r(1,13,imm=3),r(6,13)
]
compat_tags=[1,10,1,10,10,1,1,1,10,1,10,1,1,1]
cases['valid_r217_cfg_peephole.raw']=(compat,compat_tags)
for name,(recs,tags) in cases.items():
    (out/name).write_bytes(pkt(recs,tags))
print(f'{len(cases)} fixtures')
