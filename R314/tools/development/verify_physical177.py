#!/usr/bin/env python3
"""R177: independent physical-location execution checker for Kru ELF (development only).

Decodes the sectionless, freestanding x86-64 ELF using GNU objdump's *binary*
mode, then symbolically executes the supported scalar register/stack subset.
Checks each stack read has been written, SysV preserved registers and stack
balance across nested calls, pre-call alignment, control-flow targets and the
observable exit code. Unsupported opcodes, address shapes and syscalls fail
closed. Neither the native compiler nor the R176 virtual Machine interpreter
is imported; use them as separate comparison oracles in tests.

This is a bounded interpreter, not a proof of the instruction decoder, all
System V ABI behavior, or all Kru executables. It only models the emitted
scalar integer subset, and is intended to catch actual physical transfer
mistakes which virtual-register tests cannot localize.
"""
from __future__ import annotations

import argparse
from dataclasses import dataclass
import json
import re
import subprocess
from pathlib import Path

MASK64 = (1 << 64) - 1
STACK_TOP = 0x7FFF_0000
CALLEE_SAVED = ('rbx', 'rbp', 'r12', 'r13', 'r14', 'r15')
REGS = ('rax', 'rbx', 'rcx', 'rdx', 'rsi', 'rdi', 'rbp', 'rsp',
        'r8', 'r9', 'r10', 'r11', 'r12', 'r13', 'r14', 'r15')
SIZES = {'BYTE': 8, 'WORD': 16, 'DWORD': 32, 'QWORD': 64}
# Base, width, low bit. Explicit aliases avoid accidentally accepting invalid
# forms or approximating x86's 32-bit zero-extension semantics.
ALIAS: dict[str, tuple[str, int, int]] = {}
for r, r32, r16, r8 in zip(REGS[:8],
                          ('eax','ebx','ecx','edx','esi','edi','ebp','esp'),
                          ('ax','bx','cx','dx','si','di','bp','sp'),
                          ('al','bl','cl','dl','sil','dil','bpl','spl')):
    for alias, width in ((r,64),(r32,32),(r16,16),(r8,8)):
        ALIAS[alias] = (r,width,0)
for r in REGS[8:]:
    for alias,width in ((r,64),(r+'d',32),(r+'w',16),(r+'b',8)):
        ALIAS[alias] = (r,width,0)
for sub,reg in (('ah','rax'),('bh','rbx'),('ch','rcx'),('dh','rdx')):
    ALIAS[sub]=(reg,8,8)

INSTR = re.compile(r'^\s*([0-9a-f]+):\s+((?:[0-9a-f]{2}\s+)+)\s*([a-z][\w.]*)\s*(.*?)\s*$',re.I)
MEM = re.compile(r'^(BYTE|WORD|DWORD|QWORD) PTR \[([^\]]+)\]$', re.I)
REX_SEG = re.compile(r'^(?:ds|ss):',re.I)

class PhysicalError(ValueError):
    pass


def check(cond: bool, desc: str):
    if not cond:
        raise PhysicalError(desc)


def sx(x: int, width: int) -> int:
    x &= (1 << width) - 1
    return x - (1 << width) if x >> (width - 1) else x


@dataclass(frozen=True)
class Instruction:
    pc: int
    size: int
    mnemonic: str
    operands: tuple[str, ...]
    text: str


@dataclass(frozen=True)
class Binary:
    code: bytes
    insns: dict[int, Instruction]
    entry: int
    text_start: int


def decode(binary: Path) -> Binary:
    raw = binary.read_bytes()
    check(512 <= len(raw) <= (16 << 20) and raw[:4] == b'\x7fELF' and raw[4:6] == b'\x02\x01',
          'ELF64 little-endian required')
    check(int.from_bytes(raw[18:20],'little') == 62, 'x86-64 required')
    check(int.from_bytes(raw[16:18],'little') in (2, 3), 'ELF EXEC/DYN required')
    entry = int.from_bytes(raw[24:32],'little')
    ph_off = int.from_bytes(raw[32:40],'little')
    ph_size = int.from_bytes(raw[54:56],'little')
    ph_count = int.from_bytes(raw[56:58],'little')
    check(ph_size >= 56 and ph_count in (1,2,3,4) and ph_off+ph_size*ph_count <= len(raw),
          'invalid ELF program header bounds')
    # Kru generated executables are small and have an executable PT_LOAD in the
    # file itself; no symbols/sections are needed. Reject unfamiliar mappings.
    loads=[]
    for n in range(ph_count):
        p=ph_off+n*ph_size
        kind=int.from_bytes(raw[p:p+4],'little')
        flags=int.from_bytes(raw[p+4:p+8],'little')
        if kind == 1 and flags & 1:
            off=int.from_bytes(raw[p+8:p+16],'little')
            vaddr=int.from_bytes(raw[p+16:p+24],'little')
            length=int.from_bytes(raw[p+32:p+40],'little')
            check(off + length <= len(raw),'executable segment exceeds file')
            loads.append((off,vaddr,length))
    check(len(loads)==1,'expected exactly one executable LOAD mapping')
    offset, vaddr, length=loads[0]
    start=offset+(entry-vaddr)
    check(offset <= start < offset+length,'entry outside executable LOAD')
    # objdump --binary disassembly starts at byte zero; we use a copy of the
    # segment only, and the byte-offset addresses are its virtual positions.
    # It may contain a short embedded trap string; interpretation follows only
    # reached instructions, never arbitrary disassembled data.
    import tempfile
    with tempfile.TemporaryDirectory(prefix='kru-r177-disasm-') as tmp:
        path=Path(tmp)/'code.bin'
        path.write_bytes(raw[start:offset+length])
        p=subprocess.run(['objdump','-D','-b','binary','-m','i386:x86-64',
                          '-M','intel','--insn-width=16',str(path)],
                         capture_output=True,text=True,timeout=10)
    check(p.returncode == 0, 'objdump could not decode executable segment')
    def collect(stdout, out):
        for line in stdout.splitlines():
            m=INSTR.match(line)
            if not m:
                continue
            pc=int(m.group(1),16)
            byte_count=len(m.group(2).split())
            mnemonic=m.group(3).lower()
            operands=m.group(4).split('#')[0].strip()
            ops=tuple(o.strip() for o in operands.split(',') if o.strip())
            out[pc] = Instruction(pc,byte_count,mnemonic,ops,line.strip())
    entries={}
    collect(p.stdout,entries)
    # Kru places its trap text between its syscall prelude and user functions.
    # A straight linear disassembly can cross that non-code region in the
    # middle of an instruction. Restart at _start's direct CALL target.
    prelude_target=next((int(i.operands[0],16) for i in
                         sorted(entries.values(),key=lambda i:i.pc)
                         if i.pc<32 and i.mnemonic=='call' and len(i.operands)==1
                         and i.operands[0].startswith('0x')),None)
    check(prelude_target is not None, 'missing canonical Kru entry CALL')
    with tempfile.TemporaryDirectory(prefix='kru-r177-disasm-') as tmp:
        path=Path(tmp)/'code.bin'
        path.write_bytes(raw[start:offset+length])
        p=subprocess.run(['objdump','-D','-b','binary','-m','i386:x86-64',
                          '-M','intel','--insn-width=16',
                          f'--start-address=0x{prelude_target:x}',str(path)],
                         capture_output=True,text=True,timeout=10)
    check(p.returncode==0,'objdump cannot decode main function')
    collect(p.stdout,entries)
    check(0 in entries and prelude_target in entries, 'missing Kru entry or function')
    return Binary(raw[start:offset+length], entries,0,0)


class State:
    def __init__(self, binary: Binary, fuel: int = 100_000, argc: int = 1,
                 trace=False, trace_max=8192):
        self.trace_enabled=trace
        self.trace_max=trace_max
        self.trace=[]
        self._trace_previous=None
        self._trace_reads=[]
        self._trace_writes=[]
        self.trace_truncated=False
        self.binary=binary
        self.fuel=fuel
        self.r={name:0 for name in REGS}
        self.r['rsp']=STACK_TOP
        self.zf=self.sf=self.of=self.cf=0
        self.mem: dict[int,int]={}
        self.written_stack: set[int]=set()
        # Linux x86-64 initial process stack: argc, argv[0], argv-null, env-null.
        for a,v in ((STACK_TOP,argc),(STACK_TOP+8,0),(STACK_TOP+16,0),(STACK_TOP+24,0)):
            self.mem_write(a,64,v,initial=True)
        self.pc=binary.entry
        self.callstack: list[tuple[int,dict[str,int],int]]=[]
        self.steps=0
        self.spill_reads=0
        self.spill_writes=0
        self.calls=0
        self.edges=0
        self.saved_checks=0
        self.max_depth=0
        self.mnemonics: dict[str,int]={}
        self.exit_code=None
        self.stderr=bytearray()

    def reg_read(self,alias):
        root,width,shift=ALIAS[alias]
        return (self.r[root] >> shift) & ((1 << width)-1)

    def reg_write(self,alias,value):
        root,width,shift=ALIAS[alias]
        val=value & ((1 << width)-1)
        if width == 64:
            self.r[root]=val
        elif width == 32:
            self.r[root]=val  # x86-64 zero extends every r32 write
        else:
            mask=((1 << width)-1)<<shift
            self.r[root]=((self.r[root] & ~mask) | (val << shift)) & MASK64

    def memory_arg(self,token,ins):
        if token.startswith('[') and token.endswith(']'):
            token='QWORD PTR '+token  # LEA has no dereference width
        m=MEM.match(token)
        check(m is not None, f'unsupported memory operand at {ins.pc:x}: {token}')
        width=SIZES[m.group(1).upper()]
        expr=REX_SEG.sub('',m.group(2).lower()).replace(' ','')
        # Explicitly reject scaled indexing, segment overrides and symbolic
        # locations instead of approximating their semantics.
        match=re.fullmatch(r'(rip|[a-z][0-9a-z]*)([+-]0x[0-9a-f]+|[+-]\d+)?',expr)
        check(match is not None and (match.group(1) in ALIAS or match.group(1)=='rip'),
              f'unsupported effective address at {ins.pc:x}: {expr}')
        base=match.group(1)
        delta=int(match.group(2),0) if match.group(2) else 0
        address=(ins.pc+ins.size if base=='rip' else self.reg_read(base))+delta
        return address & MASK64, width

    def _trace_finish(self):
        if not self.trace_enabled or self._trace_previous is None:
            return
        if len(self.trace)>=self.trace_max:
            self.trace_truncated=True
            self._trace_previous=None
            return
        old=self._trace_previous
        self.trace.append({'pc':old['pc'],'op':old['op'],
            'operands':old['operands'],'next_pc':self.pc,
            'call_depth':old['call_depth'],
            'register_writes':{r:f'0x{self.r[r]:016x}' for r in REGS
                              if self.r[r]!=old['registers'][r]},
            'stack_reads':self._trace_reads,
            'stack_writes':self._trace_writes})
        self._trace_previous=None

    def _trace_start(self,ins):
        if not self.trace_enabled:return
        self._trace_previous={'pc':ins.pc,'op':ins.mnemonic,
          'operands':ins.operands,'call_depth':len(self.callstack),
          'registers':self.r.copy()}
        self._trace_reads=[]
        self._trace_writes=[]

    def poison(self,start,end):
        check(0 <= end-start <= 65536,'unreasonable stack frame reservation')
        for address in range(start,end):
            self.mem.pop(address,None)

    def mem_write(self,addr,width,value,initial=False):
        check(8 <= width <= 64 and width%8==0,'unsupported memory write width')
        for i in range(width//8):
            self.mem[addr+i]=(value>>(8*i)) & 255
            if not initial:
                self.written_stack.add(addr+i)
        if not initial:
            self.spill_writes+=int(addr<STACK_TOP)
            if self.trace_enabled and self._trace_previous is not None:
                self._trace_writes.append([f'0x{addr:x}',width])

    def mem_read(self,addr,width):
        check(all(addr+i in self.mem for i in range(width//8)),
              f'uninitialized stack/spill read at 0x{addr:x} (width {width})')
        # A memory cell present in the map may be stale after a frame expired.
        self.spill_reads += int(addr < STACK_TOP)
        if self.trace_enabled and self._trace_previous is not None:
            self._trace_reads.append([f'0x{addr:x}',width])
        return sum(self.mem[addr+i] << (8*i) for i in range(width//8))

    def read(self,token,ins,width=None):
        if token in ALIAS:
            return self.reg_read(token)
        if MEM.match(token):
            addr,bits=self.memory_arg(token,ins)
            check(width is None or width==bits,f'memory width mismatch: {token}')
            return self.mem_read(addr,bits)
        try:return int(token,0) & MASK64
        except ValueError:raise PhysicalError(f'unknown operand {token!r} at {ins.pc:x}')

    def write(self,token,ins,value,width=None):
        if token in ALIAS:
            if width is not None:
                check(ALIAS[token][1]==width, 'destination register width mismatch')
            self.reg_write(token,value)
            return
        if MEM.match(token):
            addr,bits=self.memory_arg(token,ins)
            check(width is None or width==bits, 'memory destination width mismatch')
            self.mem_write(addr,bits,value)
            return
        raise PhysicalError(f'unsupported write operand {token!r} at {ins.pc:x}')

    def width(self,token):
        if token in ALIAS:return ALIAS[token][1]
        m=MEM.match(token)
        if m:return SIZES[m.group(1).upper()]
        raise PhysicalError(f'cannot infer arithmetic width of {token!r}')

    def flags_logic(self,result,width):
        res=result & ((1<<width)-1)
        self.zf=int(res==0)
        self.sf=(res>>(width-1))&1
        self.cf=self.of=0

    def flags_add(self,a,b,width,subtract=False):
        mask=(1<<width)-1
        a&=mask;b&=mask
        out=(a-b if subtract else a+b)&mask
        self.zf=int(out==0)
        self.sf=(out>>(width-1))&1
        if subtract:
            self.cf=int(a<b)
            self.of=int(((a^b)&(a^out)&(1<<(width-1)))!=0)
        else:
            self.cf=int(a+b>mask)
            self.of=int((~(a^b)&(a^out)&(1<<(width-1)))!=0)
        return out

    def take_branch(self,m):
        return {
            'je':self.zf==1,'jz':self.zf==1,'jne':self.zf==0,'jnz':self.zf==0,
            'jl':self.sf!=self.of,'jnge':self.sf!=self.of,
            'jge':self.sf==self.of,'jnl':self.sf==self.of,
            'jg':self.zf==0 and self.sf==self.of,
            'jle':self.zf==1 or self.sf!=self.of,
            'ja':self.cf==0 and self.zf==0,'jae':self.cf==0,
            'jb':self.cf==1,'jbe':self.cf==1 or self.zf==1,
            'js':self.sf==1,'jns':self.sf==0,
            'jo':self.of==1,'jno':self.of==0,
        }[m]

    def jump_target(self,token):
        check(token.startswith('0x'),f'unsupported jump target {token}')
        pc=int(token,16)
        check(pc in self.binary.insns,f'branch/call to undecoded instruction 0x{pc:x}')
        return pc

    def execute(self):
        while self.steps<self.fuel:
            self._trace_finish()
            ins=self.binary.insns.get(self.pc)
            check(ins is not None,f'fell into invalid bytes at 0x{self.pc:x}')
            m=ins.mnemonic
            args=ins.operands
            self._trace_start(ins)
            self.steps+=1
            self.mnemonics[m]=self.mnemonics.get(m,0)+1
            self.pc+=ins.size
            if m=='nop':continue
            if m in ('mov','movabs'):
                check(len(args)==2,f'bad MOV: {ins.text}')
                dst,src=args
                w=self.width(dst)
                val=self.read(src,ins)
                # x86 mov r64,imm32 and mov m64,imm32 sign-extend the immediate
                if w==64 and src not in ALIAS and not MEM.match(src) and ins.size<=7:
                    val=sx(val,32)
                self.write(dst,ins,val)
            elif m in ('movzx','movsx','movsxd'):
                check(len(args)==2,f'bad {m}: {ins.text}')
                v=self.read(args[1],ins)
                bits=self.width(args[1])
                self.write(args[0],ins,sx(v,bits) if m!='movzx' else v)
            elif m=='lea':
                check(len(args)==2,f'bad LEA: {ins.text}')
                addr,_=self.memory_arg(args[1],ins)
                self.write(args[0],ins,addr)
            elif m in ('add','sub','cmp','test','and','or','xor','imul'):
                check(len(args)==2 or (m=='imul' and len(args)==3),
                      f'bad arithmetic: {ins.text}')
                if m=='imul' and len(args)==3:
                    dst,lhs,rhs=args
                    width=self.width(dst)
                    a=self.read(lhs,ins)
                    b=sx(self.read(rhs,ins),32)
                    product=sx(a,width)*b
                    self.cf=self.of=int(product!=sx(product,width))
                    self.write(dst,ins,product)
                    continue
                dst,src=args
                width=self.width(dst)
                a=self.read(dst,ins)
                b=self.read(src,ins)
                if src not in ALIAS and not MEM.match(src) and width==64:
                    b=sx(b,32) & MASK64
                if m in ('add','sub','cmp'):
                    out=self.flags_add(a,b,width,m!='add')
                    if m!='cmp':
                        if dst=='rsp' and b <= 65536:
                            if m=='sub':self.poison(out,a)
                            elif m=='add':self.poison(a,out)
                        self.write(dst,ins,out)
                elif m=='test':
                    self.flags_logic(a&b,width)
                elif m=='imul':
                    out=sx(a,width)*sx(b,width)
                    self.cf=self.of=int(out!=sx(out,width))
                    self.write(dst,ins,out)
                else:
                    out={'and':lambda:a&b,'or':lambda:a|b,'xor':lambda:a^b}[m]()
                    self.flags_logic(out,width)
                    self.write(dst,ins,out)
            elif m in ('inc','dec','neg','not'):
                check(len(args)==1,f'bad unary: {ins.text}')
                width=self.width(args[0]); v=self.read(args[0],ins)
                if m=='inc':
                    previous_cf=self.cf
                    out=self.flags_add(v,1,width)
                    self.cf=previous_cf  # INC must preserve CF
                elif m=='dec':
                    previous_cf=self.cf
                    out=self.flags_add(v,1,width,True)
                    self.cf=previous_cf  # DEC must preserve CF
                elif m=='neg':out=self.flags_add(0,v,width,True)
                else:out=(~v)&((1<<width)-1)
                self.write(args[0],ins,out)
            elif m in ('shl','sal','shr','sar'):
                check(len(args)==2,f'bad shift: {ins.text}')
                width=self.width(args[0]); n=self.read(args[1],ins) & (63 if width==64 else 31)
                v=self.read(args[0],ins)
                if n==0:continue
                if m in ('shl','sal'):out=(v<<n)
                elif m=='shr':out=v>>n
                else:out=sx(v,width)>>n
                self.write(args[0],ins,out)
                self.flags_logic(out,width)
                if m in ('shl','sal'):
                    self.cf=(v>>(width-n)) & 1
                    if n==1:self.of=((out>>(width-1))&1)^self.cf
                elif m=='shr':
                    self.cf=(v>>(n-1)) & 1
                    if n==1:self.of=(v>>(width-1))&1
                else:
                    self.cf=(v>>(n-1)) & 1
                    if n==1:self.of=0
            elif m=='push':
                check(len(args)==1,f'bad PUSH: {ins.text}')
                v=self.read(args[0],ins)
                self.r['rsp']=(self.r['rsp']-8)&MASK64
                self.mem_write(self.r['rsp'],64,v)
            elif m=='pop':
                check(len(args)==1,f'bad POP: {ins.text}')
                addr=self.r['rsp']
                self.write(args[0],ins,self.mem_read(addr,64))
                self.r['rsp']=(self.r['rsp']+8)&MASK64
            elif m=='leave':
                self.r['rsp']=self.r['rbp']
                self.r['rbp']=self.mem_read(self.r['rsp'],64)
                self.r['rsp']+=8
                self.poison(self.r['rsp']-8,self.r['rsp'])
            elif m=='call':
                check(len(args)==1,f'bad CALL: {ins.text}')
                check(self.r['rsp'] % 16 == 0,f'unaligned SysV call at pc {ins.pc:x}')
                target=self.jump_target(args[0])
                save={r:self.r[r] for r in CALLEE_SAVED}
                oldrsp=self.r['rsp']
                self.r['rsp']-=8
                self.mem_write(self.r['rsp'],64,self.pc)
                self.callstack.append((self.pc,save,oldrsp))
                self.max_depth=max(self.max_depth,len(self.callstack))
                self.calls+=1
                self.pc=target
            elif m=='ret':
                check(not args, f'unsupported RET form: {ins.text}')
                check(self.callstack,f'RET without CALL at pc {ins.pc:x}')
                ret=self.mem_read(self.r['rsp'],64)
                self.r['rsp']+=8
                self.poison(self.r['rsp']-8,self.r['rsp'])
                expected,save,rsp=self.callstack.pop()
                check(ret==expected,f'corrupted return address at 0x{ins.pc:x}')
                check(self.r['rsp']==rsp,f'unbalanced stack at RET 0x{ins.pc:x}')
                for r,v in save.items():
                    check(self.r[r]==v,f'callee-saved {r} corrupted at RET 0x{ins.pc:x}')
                    self.saved_checks+=1
                self.pc=ret
            elif m=='jmp' or m.startswith('j') and m in (
                    'je','jz','jne','jnz','jl','jnge','jge','jnl','jg','jle',
                    'ja','jae','jb','jbe','js','jns','jo','jno'):
                check(len(args)==1,f'bad conditional jump: {ins.text}')
                if m=='jmp' or self.take_branch(m):
                    self.pc=self.jump_target(args[0])
                self.edges+=1
            elif m.startswith('set'):
                check(len(args)==1,f'bad SETcc: {ins.text}')
                kind={'sete':'je','setz':'jz','setne':'jne','setnz':'jnz',
                      'setl':'jl','setge':'jge','setg':'jg','setle':'jle',
                      'seta':'ja','setae':'jae','setb':'jb','setbe':'jbe'}.get(m)
                check(kind is not None,f'unsupported SETcc at {ins.pc:x}: {m}')
                self.write(args[0],ins,int(self.take_branch(kind)))
            elif m=='syscall':
                syscall=self.r['rax']
                if syscall==1:
                    fd=self.r['rdi']
                    addr=self.r['rsi']
                    count=self.r['rdx']
                    check(fd==2 and count<=4096, 'unsupported write syscall shape')
                    check(addr+count<=len(self.binary.code), 'write past embedded constant data')
                    self.stderr.extend(self.binary.code[addr:addr+count])
                    self.r['rax']=count
                    continue
                if syscall==60:
                    self.exit_code=self.r['rdi'] & 255
                    if self.callstack:
                        check(self.exit_code==101 and self.stderr==
                              b'kru: invalid integer operation\n',
                              f'exit with unreturned calls at {ins.pc:x}')
                    self._trace_finish()
                    return self.summary()
                raise PhysicalError(f'unsupported syscall {syscall} at 0x{ins.pc:x}')
            else:
                raise PhysicalError(f'unsupported x86 instruction at 0x{ins.pc:x}: {ins.text}')
        raise PhysicalError(f'physical instruction budget {self.fuel} exceeded')

    def summary(self):
        return {'exit_code':self.exit_code,'steps':self.steps,
                'calls':self.calls,'callee_saved_checks':self.saved_checks,
                'stack_reads':self.spill_reads,'stack_writes':self.spill_writes,
                'branches':self.edges,'max_call_depth':self.max_depth,
                'opcode_kinds':len(self.mnemonics),
                'stderr':self.stderr.decode('utf-8',errors='replace'),
                'trace_events':len(self.trace),
                'trace_truncated':self.trace_truncated}


def verify(path:Path,fuel=100_000,argc=1,trace_file=None,trace_max=8192):
    state=State(decode(path),fuel,argc,trace=trace_file is not None,
                trace_max=trace_max)
    result=state.execute()
    if trace_file is not None:
        Path(trace_file).write_text(''.join(json.dumps(row,sort_keys=True)+'\n'
                                for row in state.trace))
    return result


def main():
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument('elf',type=Path)
    ap.add_argument('--fuel',type=int,default=100_000)
    ap.add_argument('--argc',type=int,default=1)
    ap.add_argument('--trace-file',type=Path,help='optional bounded JSONL physical transfer trace')
    ap.add_argument('--trace-max',type=int,default=8192,help='maximum trace events to retain')
    opt=ap.parse_args()
    try:
        check(0 <= opt.trace_max <= 100000,'invalid trace limit')
        print(json.dumps(verify(opt.elf,opt.fuel,opt.argc,
                                opt.trace_file,opt.trace_max),sort_keys=True))
    except (PhysicalError,FileNotFoundError,subprocess.TimeoutExpired) as e:
        ap.error(str(e))

if __name__=='__main__':
    main()
