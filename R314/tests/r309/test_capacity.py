"""R309 public capacity tests. Full-word expectations come from Python integers."""
from collections import Counter
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
import argparse
import json
import os
import random
import shutil
import struct
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[2]
KRU = ROOT / "kru"
STAGES = (ROOT / ".kru-current").resolve()
ORIGINAL = (ROOT / "tests/r309/original.kru").read_text()
COUNTS = Counter()


def run(argv, *, data=None, env=None):
    return subprocess.run(argv, input=data, capture_output=True, timeout=30, env=env)


def success(argv, **kwargs):
    r = run(argv, **kwargs)
    assert (r.returncode, r.stderr) == (0, b""), (argv, r.returncode, r.stderr)
    return r.stdout


def compile_to(w, command, src, label, env=None):
    dest = w / label
    success([KRU, command, src, dest], env=env)
    return dest


def execute(image, args, code, emulator=()):
    r = run([*emulator, image, *args])
    expected_error = b"kru: invalid integer operation\n" if code == 101 else b""
    assert (r.returncode, r.stdout, r.stderr) == (code,b"",expected_error), (image,args,r)
    COUNTS["program_executions"] += 1


def source(w, name, code):
    path = w / (name + ".kru")
    path.write_text(code)
    return path


def builds(w, name, code):
    src = source(w, name, code)
    env = dict(os.environ, KRU_FUSED="0")
    images = [compile_to(w, mode, src, name+suffix, e) for mode,suffix,e in
              (("build",".elf",None),("unified-build",".unified",None),("build",".unfused",env))]
    assert len({path.read_bytes() for path in images}) == 1, name
    for mode in ("check","unified-check"):
        success([KRU, mode, src])
    COUNTS["source_fixtures"] += 1
    COUNTS["public_build_check_invocations"] += 5
    return images[0], src


def fail_source(w, label, code, fragment, routes):
    src = source(w,label,code)
    dest = w/(label+".out")
    for mode in routes:
        argv = [KRU,mode,src]
        if mode not in ("check","unified-check"):
            argv.append(dest)
        p = run(argv)
        assert p.returncode > 0 and fragment in p.stderr and not dest.exists(), (label,mode,p)
        COUNTS["expected_rejections"] += 1


def check_hir(w, src, assertions):
    path = compile_to(w,"typed-hir",src,src.stem+".hir")
    data = path.read_bytes()
    functions, total = struct.unpack_from("<II",data,8)
    start, count = struct.unpack_from("<HH",data,16)
    base = 16 + functions*8
    records = [struct.unpack_from("<BBBBI",data,base+i*8) for i in range(start,start+count)]
    branches = [imm for op,d,a,b,imm in records if op==8]
    assert len(branches)==assertions and len(set(branches))==1
    target=branches[0]-start
    assert [x[0] for x in records[target:target+3]]==[1,1,17]
    assert all(start<=n<start+count for n in branches)
    return count


def straight(n):
    return "pub fn main(x:i32)->i32{var y:=x;\n"+"y=(y+1)*3;\n"*n+"ret y;}"


def asserted(n):
    return "pub fn main(x:i32)->i32{\n"+"assert_equal(x,1)\n"*n+"ret 19;}"


def lit(n, ty):
    width = int(ty[1:])
    n %= (1<<width)
    if ty[0]=="i" and n >= 1<<(width-1):
        n -= 1<<width
    return f"{n}{ty}"


def generated(w):
    for ty in ("i32","u32","i64","u64"):
        width=int(ty[1:])
        mask=(1<<width)-1
        for seed in range(4):
            rng=random.Random(309000+seed)
            ops=[(rng.choice(("+","-","^","|","&")),rng.randrange(1,16383)|1)
                 for _ in range(92)]
            # Make a second operand live from the entry all the way to the end.
            code=f"fn work(x:{ty},hold:{ty})->{ty}{{var y:=x;\n"
            for op,c in ops:
                code+=f"y=(y{op}{lit(c,ty)})^x;\n"
            code+="ret y^hold;}\npub fn main(n:i32)->i32{\n"
            inputs=[0,1,mask,1<<(width-1),*(rng.getrandbits(width) for _ in range(4))]
            for i,x in enumerate(inputs,1):
                hold=rng.getrandbits(width)
                y=x
                for op,c in ops:
                    y={"+":y+c,"-":y-c,"^":y^c,"|":y|c,"&":y&c}[op]
                    y=(y^x)&mask
                code+=f"if n=={i}{{assert_equal(work({lit(x,ty)},{lit(hold,ty)}),{lit(y^hold,ty)});ret 19;}}\n"
            code+="ret 79;}"
            image,_=builds(w,f"random_{ty}_{seed}",code)
            for argc in range(1,len(inputs)+1):
                execute(image,["x"]*(argc-1),19)
                COUNTS["generated_full_width_results"]+=1


def live_ranges(w):
    # Distinct survivors span the whole computation, including arguments
    # to a real scalar call. Interleave immutable u32/u64 Machine tags.
    rng=random.Random(3091701)
    ops=[rng.randrange(1,4000) for _ in range(40)]
    body="fn mix(a:u64,b:u32)->u64{ret a^cast<u64>(b);}" + """
fn steps(a:u64,b:u32)->u64{var wide:=a;var narrow:=b;
"""
    for c in ops:
        body+=f"wide=(wide^{c}u64)+a; narrow=(narrow+{c}u32)^b;\n"
    body+="ret mix(wide,narrow)^a;}"
    code=body+"pub fn main(n:i32)->i32{"
    for i in range(8):
        a=rng.getrandbits(64);b=rng.getrandbits(32)
        wide=a;narrow=b
        for c in ops:
            wide=((wide^c)+a)&((1<<64)-1)
            narrow=((narrow+c)^b)&0xffffffff
        code+=f"if n=={i+1}{{assert_equal(steps({a}u64,{b}u32),{wide^narrow^a}u64);ret 19;}}"
    image,_=builds(w,"mixed_lifetimes",code+"ret 3;}")
    for i in range(8):
        execute(image,["x"]*i,19)
        COUNTS["mixed_type_full_width_results"]+=1
    # Keep all 96 distinct words live until the reduction starts.
    for count in (66, 96):
        inputs=(0,1,0x80000000,0xffffffa0)
        model="fn calc(n:u32)->u32{"+"".join(f"let q{i}:=n^{i+1}u32;\n" for i in range(count))
        model+="ret "+"+".join(f"q{i}" for i in range(count))+";}pub fn main(n:i32)->i32{"
        for i,x in enumerate(inputs,1):
            expected=sum(x^(j+1) for j in range(count)) & 0xffffffff
            model+=f"if n=={i}{{assert_equal(calc({x}u32),{expected}u32);ret 19;}}"
        image,src=builds(w,f"pressure_{count}",model+"ret 13;}")
        packet=compile_to(w,"typed-ssa",src,f"pressure_{count}.ssa")
        old=run([ROOT/"compiler/prebuilt/kru-ssa37.elf"],data=packet.read_bytes())
        assert old.returncode!=0 and b"254 Machine" in old.stderr
        for i in range(len(inputs)):
            execute(image,["x"]*i,19)
            COUNTS["pressure_full_width_results"]+=1
    # Retain the historical refusal in R311. R312 extends scalar lowering to these graphs.
    work="fn widebody(n:i32)->i32{var y:=n;"+"y=(y+1)*3;"*64
    for name,tail in (("loop","while n>y{y+=1;}ret y;}"),("join","if n>7{y+=n;}ret y;}")):
        src=source(w,"limit_"+name,work+tail+"pub fn main()->i32{ret widebody(17);}")
        ssa=compile_to(w,"typed-ssa",src,name+".ssa")
        stage=STAGES/"kru-ssa"
        if STAGES.name.startswith(("r312-", "r313-", "r314-")):
            previous,=(ROOT/".kru-releases").glob("r311-*/kru-ssa")
            retained=run([previous],data=ssa.read_bytes())
            assert retained.returncode>0 and b"254 Machine" in retained.stderr and not retained.stdout
            now=run([stage],data=ssa.read_bytes())
            assert now.returncode==0 and now.stdout.startswith(b"KRM") and not now.stderr,(name,now)
            COUNTS["previously_declined_graphs_lowered"]+=1
        else:
            r=run([stage],data=ssa.read_bytes())
            assert r.returncode>0 and b"254 Machine" in r.stderr and not r.stdout,(name,r)
            COUNTS["declined_compact_machine_graphs"]+=1
    # Exercise each side of a large collection of distinct forward edges.
    rng=random.Random(309311)
    bad={i for i in range(1,100) if rng.randrange(4)==0}
    text="pub fn main(n:i32)->i32{\n"+"".join(f"assert(n!={i})\n" if i in bad else "assert(n==n)\n" for i in range(1,100))+"ret 19;}"
    image,_=builds(w,"many_failures",text)
    for i in range(1,102):
        execute(image,["a"]*(i-1),101 if i in bad else 19)
        COUNTS["conditional_assertion_executions"]+=1


def compatibility(w):
    # Every successful frozen typed HIR must still match byte-for-byte.
    folders=("r112","r113","r114","r115","r116","r117","r118","r121","r125","r126","r128")
    old=ROOT/"compiler/prebuilt/kru-source37.elf"
    for folder in folders:
        for f in sorted((ROOT/"tests"/folder/"fixtures").glob("*.kru")):
            code=f.read_bytes()
            a=run([old,"--typed"],data=code); b=run([STAGES/"kru-source","--typed"],data=code)
            assert (a.returncode,a.stdout,a.stderr)==(b.returncode,b.stdout,b.stderr), f
            COUNTS["frozen_frontend_matches"]+=1
    for n in (1,8,24,40):
        code=asserted(n).encode()
        a=success([ROOT/"compiler/prebuilt/kru-fused74.elf"],data=code)
        b=success([STAGES/"kru-fused"],data=code)
        assert a==b
        COUNTS["frozen_fused_elf_matches"]+=1


def main(w, emulate):
    baseline=ROOT/"compiler/prebuilt/kru-source37.elf"
    flat=success([STAGES/"kru-stdlib-resolver",STAGES,ROOT/"tests/r309/original.kru"])
    old=run([baseline,"--typed"],data=flat)
    assert old.returncode==1 and b"254 virtual registers" in old.stderr and not old.stdout
    img,orig=builds(w,"imported",ORIGINAL)
    execute(img,[],19)
    for mode in ("run","fast-run"):
        r=run([KRU,mode,orig,w/(mode+".elf")])
        assert (r.returncode,r.stdout,r.stderr)==(19,b"",b"kru: executed program exited with status 19\n")
    fast=compile_to(w,"fast-build",orig,"fast.elf")
    execute(fast,[],19)
    obj=compile_to(w,"object",orig,"import.o")
    linked=w/"linked.elf"
    success([KRU,"link",linked,obj])
    execute(linked,[],19)
    COUNTS["fast_run_object_link_commands"]=5
    check_hir(w,orig,24)
    mutant=ORIGINAL.replace("1028790u64","4295996086u64",1)
    bad,_=builds(w,"bad_high_bit",mutant)
    execute(bad,[],101)
    image,src=builds(w,"exact_hir_cap",asserted(168))
    assert check_hir(w,src,168)==511
    execute(image,[],19);execute(image,["x"],101)
    fail_source(w,"too_many_records",asserted(169),b"511 IR instructions",("typed-hir","build","unified-build"))
    for n in (64,80):
        image,src=builds(w,f"arithmetic{n}",straight(n))
        compile_to(w,"typed-hir",src,f"a{n}.hir")
        ssa=compile_to(w,"typed-ssa",src,f"a{n}.ssa")
        old=run([ROOT/"compiler/prebuilt/kru-ssa37.elf"],data=ssa.read_bytes())
        assert old.returncode==1 and b"254 Machine" in old.stderr
        for argc in range(1,13):
            y=argc
            for _ in range(n):
                y=((y+1)*3)&0xffffffff
            execute(image,["a"]*(argc-1),y&255)
        m=compile_to(w,"typed-machine",src,f"a{n}.mir")
        assert success([STAGES/"kru-ssa"],data=ssa.read_bytes())==m.read_bytes()
        COUNTS["machine_stage_replays"]+=1
    fail_source(w,"machine_records",straight(100),b"511 lowered Machine records",("typed-machine","build","unified-build"))
    generated(w)
    live_ranges(w)
    # Each module forces a whole-source replay. Exercise additional parsed functions.
    prefix=asserted(61).replace("ret 19;}", "assert_equal(verify1(),19);ret 19;}")
    fixtures={
        "loops":"fn verify1()->i32{var a:=0;for i in 0..8{if i==2{continue;}a+=i;}if a==26{ret 19;}ret 3;}",
        "borrow":"fn verify1()->i32{var x:=41;{let a:=ref x; assert_equal(a@,41);}x+=1;ret x-23;}",
        "recursion":"fn f(n:i32)->i32{if n<2{ret n;}ret f(n-1)+f(n-2);}\nfn verify1()->i32{ret f(8)-2;}",
        "aggregate":(ROOT/"tests/r121/fixtures/nested_packed.kru").read_text().replace("pub fn main()", "fn verify1()").replace("ret 0","ret 19"),
        "arguments":(ROOT/"tests/r116/fixtures/projection_stack.kru").read_text().replace("pub fn main()", "fn verify1()").replace("ret 0","ret 19"),
    }
    for name,body in fixtures.items():
        image,_=builds(w,name,body+"\n"+prefix)
        execute(image,[],19)
    # Check failure happens at the selected assertion or the later checked division.
    seq="pub fn main(n:i32)->i32{\n"+"assert_equal(n,n)\n"*55+"assert(n!=2)\nret 39/(n-3);}"
    image,_=builds(w,"trap_order",seq)
    for a,code in (([],237),(["x"],101),(["x","x"],101),(["x","x","x"],39)):
        execute(image,a,code)
    fail_source(w,"bad_type",asserted(65).replace("ret 19;","ret 19u64;"),b"return",("build","unified-build","typed-hir"))
    fail_source(w,"borrow_mutation",prefix.replace("assert_equal(verify1(),19);","var y:=1;{let a:=ref y;y=3;assert_equal(a@,3);}"),b"source error",("build","typed-hir"))
    fail_source(w,"named_registers","pub fn main()->i32{"+"".join(f"let x{i}:={i};" for i in range(260))+"ret 19;}",b"254 virtual",("typed-hir",))
    wide = compile_to(w,"build",w/"named_registers.kru","wide.elf")
    execute(wide,[],19)
    # Pin failures in private installations must prevent output.
    for stage,mode in (("kru-fused","build"),("kru-source","typed-hir"),("kru-ssa","typed-ssa")):
        sub=w/(stage+"-pins");sub.mkdir()
        for item in STAGES.iterdir():
            if item.name in (stage,"kru"):
                shutil.copy2(item,sub/item.name)
            else:
                (sub/item.name).symlink_to(item.resolve())
        target=sub/stage
        with target.open("ab") as out:out.write(b"changed")
        dest=sub/"output";r=run([sub/"kru",mode,orig,dest])
        assert r.returncode>0 and not dest.exists(),(stage,r)
        COUNTS["pin_damage_rejections"]+=1
    dest=w/"race.elf"
    with ThreadPoolExecutor(max_workers=12) as workers:
        procs=list(workers.map(lambda _:run([KRU,"build",orig,dest]),range(12)))
    assert sum(p.returncode==0 for p in procs)==1 and dest.read_bytes()==img.read_bytes()
    assert run([KRU,"unified-build",orig,dest]).returncode>0
    assert dest.read_bytes()==img.read_bytes()
    COUNTS["simultaneous_publishers"]=12
    compatibility(w)
    if emulate:
        q=os.getenv("KRU_QEMU_X86_64") or shutil.which("qemu-x86_64")
        assert q
        for model in ("qemu64","Conroe","Nehalem","Haswell-noTSX","Opteron_G3,-misalignsse"):
            em=[q,"-cpu",model]
            # Some models print a host feature warning. Compare guest exit and stdout.
            for name,code in (("imported.elf",19),("bad_high_bit.elf",101),("arithmetic80.elf",161)):
                r=run([*em,w/name]);assert r.returncode==code and not r.stdout,(model,name,r)
                COUNTS["guest_executions"]+=1
            r=run([*em,STAGES/"kru-fused"],data=flat)
            assert r.returncode==0 and r.stdout==img.read_bytes(),(model,r.stderr)
            COUNTS["guest_build_byte_matches"]+=1
    return dict(COUNTS)


if __name__=="__main__":
    ap=argparse.ArgumentParser()
    ap.add_argument("--qemu",action="store_true")
    args=ap.parse_args()
    with tempfile.TemporaryDirectory(prefix="kru309-test-") as folder:
        print(json.dumps(main(Path(folder),args.qemu),indent=2))
