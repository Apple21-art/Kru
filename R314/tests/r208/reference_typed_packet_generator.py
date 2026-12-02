from pathlib import Path
import struct
out=Path(__file__).resolve().parent
def r(op,d=0,a=0,b=0,imm=0):return struct.pack('<BHHHIB',op,d,a,b,imm,0)
def pkt(records,tags,ret=1):
 n=len(records);f=b'KRMAC178'+struct.pack('<II',1,n)+struct.pack('<HHI',0,n,0)
 tail=b'KRMTYP78'+struct.pack('<II',1,n)+bytes([ret])+bytes(16)+struct.pack('<H',len(tags))+bytes(tags)+b"\x00"
 return f+b''.join(records)+tail
specs={
 'valid_clz32.raw':pkt([r(1,0,imm=0),r(96,1,0),r(6,1)],[4,1]),
 'valid_clz64.raw':pkt([r(1,0,imm=0),r(97,1,0),r(6,1)],[3,1]),
 'valid_fpgetround.raw':pkt([r(98,0),r(6,0)],[1]),
 'valid_isnormal.raw':pkt([r(1,0,imm=0),r(25,1,imm=0x7ff00000),r(28,2,0,1),r(55,3,2),r(93,4,3),r(6,4)],[3,3,3,10,1]),
 'valid_totalorder.raw':pkt([r(1,0,imm=0),r(25,1,imm=0x7ff00000),r(28,2,0,1),r(55,3,2),r(92,4,3,3),r(6,4)],[3,3,3,10,1]),
 'invalid_clz_type.raw':pkt([r(1,0,imm=0),r(97,1,0),r(6,1)],[4,1]),
 'invalid_fpgetround_arg.raw':pkt([r(98,0,1),r(6,0)],[1]),
 'invalid_fpgetround_imm.raw':pkt([r(98,0,imm=1),r(6,0)],[1]),
 'invalid_fpsetround_type.raw':pkt([r(1,0,imm=0),r(99,1,0),r(6,1)],[4,1]),
 'invalid_isnormal_type.raw':pkt([r(1,0,imm=0),r(93,1,0),r(6,1)],[3,1]),
 'invalid_totalorder_type.raw':pkt([r(1,0,imm=0),r(92,1,0,0),r(6,1)],[3,1]),
 'invalid_totalorder_undefined.raw':pkt([r(1,0,imm=0),r(25,1,imm=0x7ff00000),r(28,2,0,1),r(55,3,2),r(92,4,3,5),r(6,4)],[3,3,3,10,1,10]),
 'invalid_nextdown_imm.raw':pkt([r(1,0,imm=0),r(55,1,0),r(91,2,1,imm=1),r(55,3,2),r(6,3)],[3,10,10,1]),
}
for name,data in specs.items(): (out/name).write_bytes(data)
print('created',len(specs),'raw typed packets')
