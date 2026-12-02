"""Check legacy wide selection after compact compilation reaches a different limit."""
from pathlib import Path
import json
import os
import subprocess
import tempfile

ROOT=Path(__file__).resolve().parents[2]
OLD,=sorted((ROOT/".kru-releases").glob("r308-*/kru"))
NEW=ROOT/"kru"


def run(argv, **kw):
    return subprocess.run(argv,capture_output=True,timeout=30,**kw)


def main(w):
    images=0
    checks=0
    for count in (100,300):
        body='fn f(n:i32)->i32{var x:i32=0;\n'+''.join(
            f'if n<{i}{{x=x+1;}}else{{x=x+2;}}\n' for i in range(count))+'ret x;}\n'
        for value in (-1,0,count//2,count+1):
            case=f"joins{count}_{value}"
            expected=sum(1 if value<i else 2 for i in range(count))
            src=w/(case+'.kru')
            src.write_text(body+f'fn main()->i32{{if f({value})=={expected}{{ret 19;}}ret 91;}}')
            ref=w/(case+'.ref')
            old=run([OLD,'build',src,ref])
            assert (old.returncode,old.stderr)==(0,b''),old
            # Both public compilers can use the wide route. Establish the
            # narrow standalone frontend's different actual rejection first.
            a=run([ROOT/'compiler/prebuilt/kru-source37.elf','--typed'],input=src.read_bytes())
            b=run([ROOT/'.kru-current/kru-source','--typed'],input=src.read_bytes())
            assert a.returncode==b.returncode==1 and b'254 virtual' in a.stderr and b'511 IR' in b.stderr
            for mode in ('build','unified-build'):
                for unfused in (False,True):
                    exe=w/(case+mode+str(unfused))
                    env=os.environ.copy()
                    if unfused:env['KRU_FUSED']='0'
                    built=run([NEW,mode,src,exe],env=env)
                    assert (built.returncode,built.stderr)==(0,b''),(case,built)
                    assert exe.read_bytes()==ref.read_bytes(),(case,mode)
                    got=run([exe]);assert (got.returncode,got.stdout,got.stderr)==(19,b'',b''),got
                    images+=1
            for mode in ('check','unified-check'):
                a=run([OLD,mode,src]);b=run([NEW,mode,src])
                assert (a.returncode,a.stdout,a.stderr)==(b.returncode,b.stdout,b.stderr)
                assert a.returncode==0
                checks+=1
    return {'regression_sources':8,'full_word_executions_and_R308_elf_matches':images,
            'public_check_matches':checks,'conditional_regions':[100,300]}


if __name__=='__main__':
    with tempfile.TemporaryDirectory(prefix='kru309-fallback-') as path:
        print(json.dumps(main(Path(path)),indent=2))
