"""Cross the public text, typed packet and native execution paths."""
import json
from pathlib import Path
import random
import shutil
import sys
import tempfile
from test_tables import CLI, PREVIOUS, compile_file, run

TYPES = ("i32","u32","i64","u64")


def main(folder):
    rng = random.Random(308479)
    programs = runs = words = 0
    for index,arg in enumerate(TYPES):
        for out in TYPES:
            for style in ("masked","guarded","branch"):
                bits = int(out[1:])
                seed = rng.randrange(1,100)
                weight = rng.randrange(2,70)
                salt = rng.randrange(1,31)
                count = "n" if style=="guarded" else "(n&31)"
                body = f"let y:{out}=a*{weight}+b;b=a+{salt};a=y;"
                if style=="branch":
                    body = f"if (i&1)==0{{a=a+b;}}else{{a=a*b+{salt};}}b=b+1;"
                upper = 40 if style=="guarded" else (1 << (int(arg[1:])-(1 if arg.startswith("i") else 0)))-1
                text = f"""
fn evolve(n:{arg})->{out}{{var a:{out}={seed};var b:{out}=9;var i:{arg}=0;
while i<{count}{{{body}i=i+1;}}ret a;}}
fn show(x:{out})->i32{{var bit:{out}=1;for j in 0..{bits}{{
if (bit&x)==0{{putc(48);}}else{{putc(49);}}bit=bit+bit;}}ret 19;}}
fn main()->i32{{var n:{arg}=17;let c:i32=getc();if c==1{{n=32;}}if c==2{{n={upper};}}
putc(80);let result:{out}=evolve(n);putc(81);ret show(result);}}"""
                wd=folder/f"{arg}-{out}-{style}"
                wd.mkdir()
                src=wd/"source.kru"
                src.write_text(text)
                ir=wd/"source.ir"
                compile_file(CLI,"emit-ir32",src,ir)
                native=compile_file(CLI,"cfg-native",src,wd/"new")
                assert native==compile_file(CLI,"cfg-native",ir,wd/"transport")
                old=compile_file(PREVIOUS,"cfg-native",src,wd/"old")
                assert old!=native,(arg,out,style)
                compile_file(CLI,"cfg-native",src,wd/"stack",["--stack-only"])
                for data,n in ((b"",17),(b"\1",32),(b"\2",upper)):
                    a,b=seed,9
                    for i in range(n if style=="guarded" else n&31):
                        if style=="branch":
                            a,b=(a+b if i%2==0 else a*b+salt),b+1
                        else:
                            a,b=a*weight+b,a+salt
                        a &= (1<<bits)-1
                        b &= (1<<bits)-1
                    expected=b"PQ"+bytes(48+((a>>j)&1) for j in range(bits))
                    for route in ("new","transport","old","stack"):
                        got=run([wd/route],data)
                        assert (got.returncode,got.stdout,got.stderr)==(19,expected,b""),(wd,n,route,got)
                        runs+=1
                        words+=len(expected)
                programs+=1
    print(json.dumps({"source_programs":programs,"source_vs_ir32_identical_images":programs,
                      "executions":runs,"checked_output_bytes":words},indent=2))


if __name__=="__main__":
    wd=Path(tempfile.mkdtemp(prefix="kru308-source-"))
    try:
        main(wd)
    except BaseException:
        print("Failed source retained at",wd,file=sys.stderr)
        raise
    else:
        shutil.rmtree(wd)
