"""Public-CLI tests for scalar arrays, native bounds checks and wire validation."""
import argparse
from collections import Counter
import json
import os
from pathlib import Path
import random
import shutil
import struct
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[2]
CLI = ROOT / "kru"
sys.path.insert(0, str(ROOT / "tests/r303"))
from test_calls import Packet, module
sys.path.insert(0, str(ROOT / "tests/r312"))
from test_allocator import MODELS

ROUTES = (("cfg-native", ()), ("cfg-native", ("--stack-only",)), ("wide-native", ()), ("unified-build", ()))
PANIC = b"kru: array index out of bounds\n"


def run(args, data=b""):
    return subprocess.run(args, input=data, capture_output=True, timeout=15)


def check(run_result, status, stdout=b"", stderr=b""):
    actual = run_result.returncode, run_result.stdout, run_result.stderr
    assert actual == (status, stdout, stderr), (actual, status, stdout[:100], stderr)


def builds(w, src, routes=ROUTES):
    for route, flags in routes:
        elf = w / "program"
        result = run([CLI, route, src, elf, *flags])
        assert result.returncode == 0 and elf.is_file(), (src, route, flags, result.stderr, src.read_bytes()[:300])
        yield elf, route, flags
        elf.unlink()


def shapes(w, guest, counts):
    rng = random.Random(314)
    for tag in ("i32", "u32", "i64", "u64"):
        width = int(tag[1:])
        mask = (1 << width) - 1
        for n in range(1, 17):
            vals = [rng.getrandbits(width) for _ in range(n)]
            vals[-1] = [mask, 1 << (width-1), 0, (1 << (width-1))-1][n%4]
            def spelling(v):
                return str(v - (1 << width) if tag[0] == "i" and v >> (width-1) else v)
            src = w / "shape.kru"
            src.write_text(f"""
fn choose(x:[{tag};{n}])->{tag} {{ret x[getc()];}}
fn bits(x:{tag})->i32 {{
    var m:{tag}=1;
    for k in 0..{width} {{if (x & m)==0 {{putc(48);}} else {{putc(49);}} m=m+m;}}
    ret 0;
}}
fn main()->i32 {{
    let a:[{tag};{n}] := [{','.join(map(spelling, vals))}];
    for i in 0..{2*n} {{let x:{tag}=choose(a);let ok:i32=bits(x);}}
    ret 19;
}}
""")
            indices = list(range(n)) + [n-1-i for i in range(n)]
            rng.shuffle(indices)
            data = bytes(indices)
            want = "".join(f"{vals[i]:0{width}b}"[::-1] for i in indices).encode()
            for elf, route, flags in builds(w, src):
                check(run([elf], data), 19, want)
                counts["shape_executions"] += 1
                if guest and n in (1, 16) and route == "cfg-native":
                    for cpu in MODELS:
                        check(run([guest, "-cpu", cpu, elf], data), 19, want)
                        counts["guest_shape_executions"] += 1
            counts["distinct_typed_shapes"] += 1
            counts["full_width_selections_per_route"] += len(indices)


def interactions(w, counts):
    cases = [
        ("copy", (ROOT/"tests/r314/arrays.kru").read_text(), b"", 19, b""),
        ("nested", "fn main()->i32{var a: [i32;4]=[1,3,2,0];let b:=a;a[a[getc()]]=19;ret a[b[0]];}", bytes([0]), 19, b""),
        ("read_own_index", "fn main()->i32{let a:=[2,0,19];ret a[a[getc()]];}", bytes([0]), 19, b""),
        ("compound", "fn main()->i32{var a:[i32;3]=[10,20,30];a[getc()]+=a[getc()];a[getc()]-=a[getc()];ret a[1];}", bytes([1,2,1,0]), 40, b""),
        ("value_order", "fn mark(x:i32)->i32{putc(x);ret getc();}fn main()->i32{var a:=[10,20];a[mark(65)]=mark(66);ret a[0];}", bytes([0,19]), 19, b"AB"),
        ("bad_write", "fn mark(x:i32)->i32{putc(x);ret getc();}fn main()->i32{var a:=[10,20];a[mark(65)]=mark(66);ret 7;}", bytes([2,0]), 101, b"A"),
        ("dead_read", "fn main()->i32{let a:=[0,1];putc(65);let dead:=a[getc()];putc(66);ret 7;}", b"",101,b"A"),
        ("upper", "fn main()->i32{let a:=[0,1];ret a[getc()];}", bytes([255]),101,b""),
        ("negative", "fn main()->i32{let a:=[7];ret a[0-2147483647];}",b"",101,b""),
        ("largest", "fn main()->i32{let a:=[7];ret a[2147483646+1];}",b"",101,b""),
        ("skip_dead", "fn main()->i32{let a:=[19];if getc()==1{ret a[getc()];}ret a[0];}",b"",19,b""),
        ("padding", "fn main()->i32{var a:[i32;16]=[];a[0]=5;a[15]=14;ret a[0]+a[15]+a[14];}",b"",19,b""),
        ("inferred", "fn main()->i32{let wide:u64=18446744073709551615;let a:=[wide,0,];if a[getc()]==18446744073709551615{ret 19;}ret 7;}",b"\0",19,b""),
        ("recursion", "fn sum(a:[i32;4],n:i32)->i32{if n==0{ret 0;}ret a[n-1]+sum(a,n-1);}fn main()->i32{let a:=[1,4,6,8];ret sum(a,a.len);}",b"",19,b""),
        ("const_expr", "fn main()->i32{let a:=[7,19];ret a[17-16];}",b"",19,b""),
        ("comments", "fn main()->i32{let a:[/*t*/bool;2]=[false,true];if a[01 /* last */]{ret 19;}ret 7;}",b"",19,b""),
        ("nominal", "struct P{x:i32,y:i32}fn main()->i32{let p:=P{x:7,y:12};let a:=[p.x,p.y];ret a[0]+a[1];}",b"",19,b""),
        ("shape_identity", "fn f(a:[i32;2],b:[i32;3])->i32{ret a[1]+b[2];}fn main()->i32{let a:=[0,7];let b:=[0,0,12];ret f(a,b);}",b"",19,b""),
        ("len1", "fn main()->i32{var a:=[1];a[getc()]=19;ret a[0];}",b"\0",19,b""),
    ]
    cases += [
        ("historical", (ROOT/"tests/r314/stage4_arrays.kru").read_text(), b"", 19, b""),
        ("line_ends", "fn main()->i32{var a:=[1,2] // line comment\r\na[0]=7 /* one\n two */ a[1]=10\na[0]+=\n2\nret a[0]+a[1]\n}",b"",19,b""),
        ("fresh_copy", "fn main()->i32{var a:=[1,2]\nlet b:=a /*copy*/\na[0]=18\nret b[0]+a[0]\n}",b"",19,b""),
        ("literal_calls", "fn id(a:[i32;2])->i32{ret a[1];}fn pick(a:[i32;3],x:i32)->i32{ret a[0]+a[1]+a[2]+x;}fn main()->i32{ret pick([id([3,7]),id([4,9])],3);}",b"",19,b""),
        ("literal_order", "fn k(n:i32)->i32{putc(n);ret n;}fn f(a:[i32;3])->i32{ret a[0]+a[1]+a[2];}fn main()->i32{ret f([k(65),k(66),k(67)]);}",b"",198,b"ABC"),
        ("compound_trap", "fn main()->i32{var a:=[1];putc(65);a[getc()]+=getc();putc(66);ret 7;}",bytes([1,19]),101,b"A"),
    ]
    for name, source, data, status, output in cases:
        src=w/(name+".kru");src.write_text(source)
        for elf, route, flags in builds(w, src):
            result=run([elf], data)
            assert (result.returncode,result.stdout,result.stderr)==(status,output,PANIC if status==101 else b""),(name,route,flags,result)
            counts["interaction_executions"] += 1
    counts["distinct_interaction_programs"] = len(cases)


def rejects(w, counts):
    bad = [
        "let a:[i32;0]=[];", "let a:[i32;17]=[1];", "let a:[i32;-1]=[1];",
        "let a:[i32;9999999999999999999]=[];", "let a:=[ ];", "let a:[i32;1]=[1,2];",
        "let a:i32=[1];", "let a:[i32;2]=3;", "let a:[i32;2]=missing;",
        "let a:=[1,2];let b:[i32;3]=a;", "let a:=[1,2];let b:[u32;2]=a;",
        "let a:=[1];a[0]=2;", "let a:=[1];a[getc()]=2;", "var a:=[1];a.len=7;",
        "let a:=[1];let x:=a[1];", "let a:=[1];let x:=a[999999999999999999999];",
        "let a:=[1,,2];", "let a:[buffer;2]=[];", "let a:[[i32;2];2]=[];",
        "let a:=[1,[2]];", "let a:=[1];let b:u64=0;let x:=a[b];",
        "let a:=[1,2];let x:=a.length;", "let x:u64=1;let a:=[1,x];",
        "let a:=[1] ret 19;", "let a:=[1] /* no LF */ ret 19;", "let a:[i32\n2]=[];",
        "let a:=[1,2];let x:=a[];", "let a:[i32;2]=[1 2];",
    ]
    programs = ["fn main()->i32{"+s+"ret 19;}" for s in bad] + [
        "fn f(a:[i32;16],b:i32)->i32{ret 0;}fn main()->i32{ret 0;}",
        "fn f(a:[i32;2])->i32{ret a[0];}fn main()->i32{let a:=[1,2,3];ret f(a);}",
        "fn f(a:[i32;2])->i32{a[getc()]=0;ret 7;}fn main()->i32{ret 0;}",
    ]
    programs += ["fn f(a:[u32;2])->i32{ret 0;}fn main()->i32{let x:i32=1;ret f([x]);}",
                 "fn f(a:[i32;2])->i32{ret 0;}fn main()->i32{ret f([1,2,3]);}"]
    for i,source in enumerate(programs):
        src=w/f"reject{i}.kru";src.write_text(source)
        for route, flags in ROUTES:
            out=w/"invalid"
            p=run([CLI,route,src,out,*flags])
            assert p.returncode in (1,2) and p.stderr and not out.exists(), (source,route,p)
            counts["invalid_source_rejections"] += 1
    for tag,dtag,index_defined,extra,limit in [(1,1,True,0,x) for x in (0,17,2**32-1)]+[(2,1,True,0,1),(1,3,True,0,1),(1,1,False,0,1),(1,1,True,1,1)]:
        p=Packet();v=p.var(tag);d=p.var(dtag)
        if index_defined:p.const(0,tag,v)
        p.emit(112,d,v,extra,limit);p.emit(6,p.const(19))
        src=w/"bad.ir";src.write_bytes(module([(p,0,1)]))
        for route,flags in (*ROUTES[:3],("emit-cfg-ssa",())):
            out=w/"packet";r=run([CLI,route,src,out,*flags])
            assert r.returncode==2 and r.stderr and not out.exists(), (tag,dtag,index_defined,extra,limit,route,r)
            counts["invalid_wire_rejections"]+=1


def lowering(w,counts):
    for dynamic in (False,True):
        src=w/"lower.kru";wire=w/"lower.ir"
        index="getc()" if dynamic else "2"
        src.write_text("fn main()->i32{let words:=[7,11,19];let a:=words["+index+
                       "];let b:=words["+index+"];ret a+b;}")
        check(run([CLI,"emit-ir32",src,wire]),0)
        data=wire.read_bytes();functions,number=struct.unpack_from("<II",data,8)
        ops=list(struct.iter_unpack("<5I",data[16+16*functions:16+16*functions+20*number]))
        guards=[op for op in ops if op[0]==112]
        assert len(guards)==(2 if dynamic else 0) and all(op[3:]==(0,3) for op in guards)
        for route,flags in ROUTES[:3]:
            source_elf=w/"from-source";raw_elf=w/"from-ir"
            check(run([CLI,route,src,source_elf,*flags]),0)
            check(run([CLI,route,wire,raw_elf,*flags]),0)
            image=source_elf.read_bytes()
            assert image==raw_elf.read_bytes() and image.count(PANIC)==int(dynamic)
            check(run([raw_elf],bytes([2,2])),38)
            if dynamic:check(run([raw_elf],bytes([2,3])),101,stderr=PANIC)
            counts["source_ir_byte_parity"]+=1
            raw_elf.unlink();source_elf.unlink()
        wire.unlink()

    src=w/"spill.kru";src.write_text(
        "fn f(a:[u64;16])->u64{let x:u64=a[getc()];ret x^a[getc()];}"
        "fn main()->i32{let a:[u64;16]=["+",".join(str((1<<63)+i) for i in range(16))+
        "];if f(a)==15{ret 19;}ret 7;}")
    for route,flags in ROUTES[:2]:
        report=w/"pressure";elf=w/"spill"
        check(run([CLI,"emit-cfg-alloc",src,report,*flags]),0)
        from test_calls import chunks
        allocation=chunks(report.read_bytes(),3)[1][2]
        homes,assigned,spills,frame=struct.unpack_from("<4I",allocation,20)
        assert spills>0 and frame>0 and bool(assigned)==(not flags)
        check(run([CLI,route,src,elf,*flags]),0)
        for i in range(16):check(run([elf],bytes([i,15-i])),19)
        counts["spilled_xor_runs"]+=16
        report.unlink();elf.unlink()


def proof_cases(w,counts):
    cases=[
        ("mask_right","let j:=getc()&3;",4,3,False,14),
        ("mask_left","let j:=3&getc();",4,2,False,13),
        ("non_power_two","let j:=getc()&2;",3,2,False,13),
        ("constant","let j:=1+1;",3,0,False,13),
        ("zero","let j:=getc()&0;",1,255,False,11),
        ("mask_is_limit","let j:=getc()&4;",4,4,True,101),
        ("constant_is_limit","let j:=2+2;",4,0,True,101),
        ("negative_mask","let j:=getc()&(0-1);",4,255,True,101),
        ("lost_after_add","let j:=(getc()&3)+1;",4,3,True,101),
        ("merged_inputs","var j:=getc()&3;if getc()==0{j=8;}",4,3,True,101),
    ]
    for name,binding,length,input_byte,guard,status in cases:
        src=w/(name+".kru")
        src.write_text("fn main()->i32{let a:=["+",".join(str(11+i) for i in range(length))+
                       "];"+binding+"putc(65);let r:=a[j];putc(66);ret r;}")
        for elf,route,flags in builds(w,src,ROUTES[:3]):
            assert (PANIC in elf.read_bytes())==(guard or route=="wide-native"),(name,route,flags)
            check(run([elf],bytes([input_byte,0])),status,b"A" if status==101 else b"AB",
                  PANIC if status==101 else b"")
            counts["bounds_proof_positive_and_negative_runs"]+=1


def publication(w,counts):
    src=ROOT/"tests/r314/stage4_arrays.kru"
    for flags in ((),("--stack-only",)):
        out=w/"contended"
        processes=[subprocess.Popen([CLI,"cfg-native",src,out,*flags],
                                    stdout=subprocess.PIPE,stderr=subprocess.PIPE) for _ in range(12)]
        for process in processes:
            process.communicate(timeout=15)
        codes=[p.returncode for p in processes]
        assert codes.count(0)==1 and all(code>=0 for code in codes),codes
        check(run([out]),19)
        saved=out.read_bytes()
        p=run([CLI,"cfg-native",src,out,*flags])
        assert p.returncode>0 and out.read_bytes()==saved
        out.unlink()
        target=w/"sentinel";target.write_bytes(b"preserve")
        out.symlink_to(target)
        p=run([CLI,"cfg-native",src,out,*flags])
        assert p.returncode>0 and out.is_symlink() and target.read_bytes()==b"preserve"
        out.unlink();target.unlink()
        counts["simultaneous_publishers"]+=len(codes)
        counts["publication_rounds"]+=1


def main():
    ap=argparse.ArgumentParser();ap.add_argument("--qemu",action="store_true");args=ap.parse_args()
    guest=os.environ.get("KRU_QEMU_X86_64") or shutil.which("qemu-x86_64") if args.qemu else None
    if args.qemu and not guest:ap.error("qemu-x86_64 required")
    counts=Counter()
    with tempfile.TemporaryDirectory() as tmp:
        w=Path(tmp);interactions(w,counts);shapes(w,guest,counts);rejects(w,counts);lowering(w,counts);proof_cases(w,counts);publication(w,counts)
    print(json.dumps(counts,indent=2))


if __name__=="__main__":
    main()
