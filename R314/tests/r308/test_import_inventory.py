"""Compile and execute a public import for every module in the release inventory."""
from pathlib import Path
import json
import tempfile
from test_library import CLI, ROOT, invoke


def census(wd):
    records=[]
    inventory="stdlib314.sha256" if (ROOT/".kru-current").resolve().name.startswith("r314-") else "stdlib313.sha256" if (ROOT/".kru-current").resolve().name.startswith("r313-") else "stdlib312.sha256" if (ROOT/".kru-current").resolve().name.startswith("r312-") else "stdlib308.sha256"
    for line in (ROOT/"compiler/resolver165"/inventory).read_text().splitlines():
        _,name=line.split()
        qualified="std::"+name.removesuffix(".kru").replace("/","::")
        source=wd/"check.kru"
        source.write_text("use "+qualified+";\npub fn main()->i32{ret 19;}\n")
        image=wd/"check"
        got=invoke([CLI,"build",source,image])
        row={"module":name,"status":got.returncode}
        if got.returncode==0:
            result=invoke([image])
            assert (result.returncode,result.stdout,result.stderr)==(19,b"",b""),(name,result)
            image.unlink()
        else:
            assert not image.exists() and got.returncode>0
            row["diagnostic"]=got.stderr.decode().strip()
        records.append(row)
    return records


if __name__=="__main__":
    with tempfile.TemporaryDirectory(prefix="kru308-all-imports-") as tmp:
        records=census(Path(tmp))
    print(json.dumps({"modules":len(records),"build_and_run_passes":sum(r["status"]==0 for r in records),
                      "failures":[r for r in records if r["status"]]},indent=2))
    if any(r["status"] for r in records):
        raise SystemExit(1)
