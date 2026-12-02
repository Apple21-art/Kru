"""Check exact ELF capacity and deterministic exhaustion of evaluator work."""
from concurrent.futures import ThreadPoolExecutor
import json
from pathlib import Path
import shutil
import struct
import sys
import tempfile
from test_tables import CLI, PREVIOUS, Packet, checked, driver, leaf, module, probe_compiler, run

CAP = 8 * 1024 * 1024
NOTE = b"module output limit reached with loop lookup tables"


def near_cap(candidates, fillers):
    funcs = [(driver(1),0,1)]
    for i in range(candidates):
        f,_ = leaf(1,"weighted",7+i)
        funcs.append((f,1,1))
    filler = Packet()
    for i in range(16):
        filler.const(1000+i)
    tmp = filler.var()
    for _ in range(100):
        filler.emit(5,tmp,1+candidates+fillers,0,16)
    filler.emit(6,tmp)
    target = Packet()
    for _ in range(16):
        target.var()
    target.emit(6,15)
    return module(funcs+[(filler,0,1)]*fillers+[(target,16,1)])


def main(wd):
    def sample(tool,num,fill):
        src = wd/f"{tool.parent.name}-{num}-{fill}.ir"
        src.write_bytes(near_cap(num,fill))
        out = src.with_suffix(".elf")
        checked([tool,"cfg-native",src,out])
        return out.stat().st_size
    base = sample(PREVIOUS,1,0)
    per_leaf = sample(PREVIOUS,2,0)-base
    per_filler = sample(PREVIOUS,1,1)-base
    for n in range(2,300):
        prior = base+(n-1)*per_leaf
        fillers = (CAP-prior)//per_filler
        # Check eligibility and budget on the exact candidate count, before fillers.
        if CAP-(prior+per_filler*fillers) < min(n,16)*100:
            prefix = sample(CLI,n,0)
            if prefix+per_filler*fillers>CAP:
                break
    else:
        raise AssertionError("No boundary fixture found")
    src=wd/"edge.ir"
    src.write_bytes(near_cap(n,fillers))
    old=wd/"r307"
    checked([PREVIOUS,"cfg-native",src,old])
    expected=old.read_bytes()
    assert len(expected)==prior+per_filler*fillers
    shared=wd/"shared"
    with ThreadPoolExecutor(max_workers=3) as pool:
        attempts=list(pool.map(lambda _:run([CLI,"cfg-native",src,shared]),range(3)))
    successes=[r for r in attempts if r.returncode==0]
    assert len(successes)==1 and successes[0].stderr.count(NOTE)==1 and not successes[0].stdout
    assert shared.read_bytes()==expected
    _, oracle=leaf(1,"weighted")
    for n_input in (0,17,31,32,255):
        r=run([shared],bytes([n_input]))
        assert (r.returncode,r.stdout,r.stderr)==(19,oracle(n_input).to_bytes(4,"little"),b"")
    src.write_bytes(near_cap(n,fillers+1))
    for tool in (PREVIOUS,CLI):
        out=wd/(tool.parent.name+"-excess")
        r=run([tool,"cfg-native",src,out])
        assert r.returncode>0 and r.stderr and not out.exists()
    # More qualifying functions than a single module's evaluation budget.
    # Late functions must keep their normal loop and metadata. Probe output
    # is the exact production image; a second independent process must agree.
    s=wd/"large.ir"
    s.write_bytes(near_cap(120,0))
    probe=probe_compiler(wd)
    out=wd/"large"
    rows=list(struct.iter_unpack("<II",checked([probe,s,out,"--cfg-native"])))
    checked([CLI,"cfg-native",s,wd/"large-again"])
    blob=out.read_bytes()
    assert blob==(wd/"large-again").read_bytes()
    decisions=[blob[o:o+5]==bytes.fromhex("83ff1f0f87") for o,length in rows[1:121]]
    assert 1<sum(decisions)<120 and decisions==sorted(decisions,reverse=True),decisions
    print(json.dumps({"elf_cap_bytes":CAP,"lookup_candidates":n,"filler_functions":fillers,
        "bytes_with_lookup":prefix+per_filler*fillers,"bytes_after_retry":len(expected),
        "r307_byte_identical":True,"publishers":3,"complete_winners":1,"over_cap_rejections":2,
        "module_budget_candidates":120,"budget_selected":sum(decisions),"budget_generic":120-sum(decisions)},indent=2))


if __name__=="__main__":
    tmp=Path(tempfile.mkdtemp(prefix="kru308-cap-"))
    try:
        main(tmp)
    except BaseException:
        print("Failure retained at",tmp,file=sys.stderr)
        raise
    else:
        shutil.rmtree(tmp)
