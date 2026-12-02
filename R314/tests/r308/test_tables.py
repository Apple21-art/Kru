"""Check guarded lookup tables against exact-word oracles and frozen native code."""
from collections import Counter
from pathlib import Path
import json
import os
import random
import shutil
import struct
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tests/r307"))
from test_recurrence import CLI, MODES, Packet, checked, compile_file, external, module, probe_compiler, run

PREVIOUS = next((ROOT / ".kru-releases").glob("r307-*")) / "kru"
WIDTH = {1:32, 2:64, 3:64, 4:32}
COUNT = Counter()


def leaf(tag, kind, seed=7, extra=0):
    """Two state words, a bounded or full loop count, and optional early effects."""
    width = WIDTH[tag]
    mask = (1 << width) - 1
    wide = width == 64
    less = {1:12, 2:24, 3:33, 4:37}[tag]
    bitand, bitxor, bitor = (26,27,28) if wide else (19,20,21)
    left, right, arithmetic = (29,34,30) if wide else (22,41,23)
    f = Packet()
    arg = f.var(tag)
    limit = int(kind[4:]) if kind.startswith("mask") and kind[4:].isdigit() else 31 if kind in ("second_read","redefine","alias","mask_right") else 127
    gate = f.const(limit,tag)
    bound = f.emit(bitand, f.var(tag), gate if kind=="mask_right" else arg, arg if kind=="mask_right" else gate)
    if kind=="redefine":
        f.emit(11,arg,bound)
    if kind=="alias":
        f.emit(11,f.var(tag),arg)
    i, one = f.const(0,tag), f.const(1,tag)
    a, b = f.const(seed,tag), f.const(20,tag)
    if kind=="second_read":
        f.emit(2,a,a,arg)
    flags, tmp, temp = f.var(), f.var(tag), f.var(tag)
    shift, salt = f.const(5,tag), f.const(3,tag)
    if kind == "high":
        f.emit(25, a, imm=0x89abcdef)
    if kind == "slow":
        bound = f.const(3000,tag)
    if kind in ("trap_hit","trap_miss","effect"):
        pivot = f.const(17 if kind=="trap_hit" else 32,tag)
        f.emit(9,flags,arg,pivot)
        f.jump("safe",flags)
        if kind=="effect":
            f.emit(38,f.var(),f.const(75))
        else:
            f.emit(left,f.var(tag),one,f.const(width,tag))
        f.label("safe")
    for _ in range(extra):
        f.emit(11, b, b)
    f.label("head")
    f.emit(less,flags,i,bound)
    f.jump("end",flags)
    if kind == "nonlinear":
        f.emit(4,tmp,a,a)
        f.emit(bitxor,a,tmp,b)
        f.emit(2,b,b,one)
    elif kind == "shifts":
        f.emit(arithmetic,tmp,a,salt)
        f.emit(left,temp,a,shift)
        f.emit(bitxor,a,temp,tmp)
        f.emit(right,tmp,b,one)
        f.emit(bitor,b,tmp,a)
    elif kind == "split":
        f.emit(bitand,tmp,i,one)
        f.emit(9,flags,tmp,one)
        f.jump("even",flags)
        f.emit(2,a,a,b)
        f.jump("merge")
        f.label("even")
        f.emit(3,a,a,b)
        f.label("merge")
    else:
        f.emit(4,tmp,b,shift)
        f.emit(4,temp,a,salt)
        f.emit(2,tmp,tmp,temp)
        f.emit(11,a,b)
        f.emit(11,b,tmp)
    f.emit(2,i,i,one)
    f.jump("head")
    f.label("end")
    if kind in ("byte","half"):
        f.emit(bitand,a,a,f.const(255 if kind=="byte" else 65535,tag))
    f.emit(6,a)

    def oracle(n):
        x = (0x89abcdef << 32) if kind == "high" else seed & mask
        if kind=="second_read":
            x = (x+n)&mask
        y = 20
        for j in range(3000 if kind=="slow" else n & limit):
            if kind == "nonlinear":
                x, y = (x*x ^ y) & mask, (y+1) & mask
            elif kind == "shifts":
                signed = x if x < (1 << (width-1)) else x - mask - 1
                x = ((signed >> 3) ^ (x << 5)) & mask
                y = (y >> 1) | x
            elif kind == "split":
                x = (x+y if j&1 else x-y) & mask
            else:
                x, y = y, (5*y+3*x) & mask
        return x & (255 if kind=="byte" else 65535 if kind=="half" else mask)
    return f, oracle


def driver(tag):
    main = Packet()
    inp = main.emit(43,main.var())
    value = main.const(0,tag)
    # Read a full little-endian word bit by bit from the input byte. A selectable
    # negative input is exercised independently by the foreign ABI checks.
    for bit in range(8):
        on = main.emit(19,main.var(),inp,main.const(1 << bit))
        label = "skip" + str(bit)
        main.jump(label,on)
        main.emit(2,value,value,main.const(1 << bit,tag))
        main.label(label)
    out = main.emit(5,main.var(tag),1,value,1)
    main.bytes(out)
    main.emit(6,main.const(19))
    return main


def decode(image, width, expected, full_mask=None):
    if full_mask is not None:
        assert image[:3] == bytes([0x83,0xe7,full_mask])
        assert image[3:8] == bytes.fromhex("89f8488d0d")
        start = 12+struct.unpack_from("<i",image,8)[0]
        op = image[12:start].hex()
        size = {"0fb60401c3":1,"0fb70441c3":2,"8b0481c3":4,"488b04c1c3":8}[op]
        assert len(image)==start+(full_mask+1)*size
        assert [int.from_bytes(image[start+i*size:start+(i+1)*size],"little") for i in range(full_mask+1)]==expected[:full_mask+1]
        return size
    pos = int(width == 64)
    assert image[:pos] == b"\x48"[:pos]
    assert image[pos:pos+5] == bytes.fromhex("83ff1f0f87")
    fallback = pos+9+struct.unpack_from("<i",image,pos+5)[0]
    assert image[pos+9:pos+14] == bytes.fromhex("89f8488d0d")
    start = pos+18+struct.unpack_from("<i",image,pos+14)[0]
    ops = image[pos+18:start]
    sizes = {"0fb60401c3":1, "0fb70441c3":2, "8b0481c3":4, "488b04c1c3":8}
    size = sizes[ops.hex()]
    assert fallback == start+32*size and fallback < len(image)
    assert [int.from_bytes(image[start+i*size:start+(i+1)*size],"little") for i in range(32)] == expected
    return size


def case(directory, probe, tag, kind, seed, extra=0, slots=None, expected_selection=True, ffi=False, guest=False, full_mask=None):
    folder = directory / f"{tag}-{kind}-{seed}-{extra}-{slots}"
    folder.mkdir()
    f, oracle = leaf(tag,kind,seed,extra)
    if slots:
        while len(f.tags) < slots:
            f.var(tag)
    src = folder / "in.ir"
    src.write_bytes(module([(driver(tag),0,1),(f,1,tag)]))
    images = {}
    for route, cc, flags in (("new",CLI,[]),("old",PREVIOUS,[]),("stack",CLI,["--stack-only"])):
        exe = folder/route
        images[route] = compile_file(cc,"cfg-native",src,exe,flags)
    assert images["stack"] == compile_file(PREVIOUS,"cfg-native",src,folder/"old-stack",["--stack-only"])
    assert (images["new"] != images["old"]) == expected_selection, (folder, len(f.records),len(f.tags))
    for mode in MODES[1:]:
        assert compile_file(CLI,mode,src,folder/mode) == compile_file(PREVIOUS,mode,src,folder/(mode+"-old"))
    COUNT["exact_frozen_stack_or_report_matches"] += len(MODES)
    rows = list(struct.iter_unpack("<II",checked([probe,src,folder/"mapped","--cfg-native"])))
    assert (folder/"mapped").read_bytes() == images["new"]
    if expected_selection:
        offset, length = rows[1]
        body = images["new"][offset:offset+length]
        size = decode(body,WIDTH[tag],[oracle(i) for i in range(32)],full_mask)
        COUNT[f"decoded_{size}_byte_element_tables"] += 1
        COUNT["table_entries_checked"] += 32 if full_mask is None else full_mask+1
        if full_mask is not None:
            COUNT["complete_domain_functions"] += 1
        if ffi:
            external(folder,folder/"new",rows,tag,oracle)
    for n in (0,1,2,15,16,17,30,31,32,33,63,64,93,127,128,255):
        trap = (kind=="trap_hit" and n==17) or (kind=="trap_miss" and n==32)
        wanted = (101,b"",b"") if trap else (19,(b"K" if kind=="effect" and n==32 else b"")+oracle(n).to_bytes(WIDTH[tag]//8,"little"),b"")
        for route in images:
            got = run([folder/route],bytes([n]))
            assert (got.returncode,got.stdout,got.stderr) == wanted,(tag,kind,n,route,wanted,got)
            COUNT["whole_program_runs"] += 1
    COUNT["valid_modules"] += 1
    if guest:
        from test_qemu import MODELS
        q = os.getenv("KRU_QEMU_X86_64") or shutil.which("qemu-x86_64")
        if not q:
            raise RuntimeError("full test requires qemu-x86_64")
        for model in MODELS:
            exe = folder/"guest"
            exe.unlink(missing_ok=True)
            checked([q,"-cpu",model,ROOT/"kru-wide180",src,exe,"--cfg-native"])
            assert exe.read_bytes() == images["new"]
            COUNT["emulated_compiler_byte_matches"] += 1
            for n in (0,31,32,93):
                r = run([q,"-cpu",model,exe],bytes([n]))
                assert (r.returncode,r.stdout,r.stderr)==(19,oracle(n).to_bytes(WIDTH[tag]//8,"little"),b"")
                COUNT["emulated_program_runs"] += 1


def main(directory):
    probe = probe_compiler(directory)
    import test_recurrence
    for tag in WIDTH:
        for kind in ("weighted","nonlinear","shifts","split","byte","half","effect","trap_hit","trap_miss","slow"):
            seed = (0xf000000f if tag in (1,4) else -17) if kind=="shifts" else 7
            case(directory,probe,tag,kind,seed,expected_selection=kind not in ("effect","trap_hit","slow"),
                 ffi=kind in ("weighted","shifts","nonlinear","split"),guest="--qemu" in sys.argv and kind=="weighted")
        for k in (5,15,19,30,31,32,63):
            case(directory,probe,tag,"mask"+str(k),11,ffi=k in (5,31,63),expected_selection=k!=32,full_mask=k if k<32 else None)
        for k in ("second_read","redefine","alias","mask_right"):
            case(directory,probe,tag,k,11,ffi=True,full_mask=31 if k=="mask_right" else None)
        case(directory,probe,tag,"mask0",11,expected_selection=False)
        if WIDTH[tag]==64:
            case(directory,probe,tag,"high",7,ffi=True)
    case(directory,probe,1,"weighted",19,slots=64)
    case(directory,probe,1,"weighted",19,slots=65,expected_selection=False)
    length=len(leaf(1,"weighted")[0].records)+2
    for limit in (64,65):
        case(directory,probe,1,"weighted",31,extra=limit-length,expected_selection=limit==64)
    valid = module([(driver(1),0,1),(leaf(1,"weighted")[0],1,1)])
    for index, raw in enumerate((valid[:-1], valid[:64], valid+b"x", b"X"+valid[1:])):
        p=directory/f"damaged-{index}.ir"
        p.write_bytes(raw)
        for mode in MODES:
            dest=directory/"bad-out"
            r=run([CLI,mode,p,dest])
            assert r.returncode>0 and r.stderr and not r.stdout and not os.path.lexists(dest)
            COUNT["invalid_input_rejections"]+=1
    COUNT["foreign_abi_calls"] = test_recurrence.COUNT["foreign_abi_calls"]
    print(json.dumps(COUNT,indent=2))


if __name__=="__main__":
    tmp=Path(tempfile.mkdtemp(prefix="kru308-correctness-"))
    try:
        main(tmp)
    except BaseException:
        print("Failed fixture retained at",tmp,file=sys.stderr)
        raise
    else:
        shutil.rmtree(tmp)
