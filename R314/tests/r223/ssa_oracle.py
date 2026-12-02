#!/usr/bin/env python3
"""R223 development-only SSA proof oracle.

An independent Python validator for tests; NOT called by Kru's production
compiler, SSA exporter, native driver, ELF emission, or bootstrap.
"""
import collections
import struct
import sys
from pathlib import Path


def u16(b, o): return struct.unpack_from('<H', b, o)[0]
def u32(b, o): return struct.unpack_from('<I', b, o)[0]


def sources(inst):
    op, dst, a, b, imm = inst
    if op in (1, 7, 10, 25, 42, 43, 98, 100, 101):
        return []
    if op == 6:
        return [(0, dst)]
    if op == 8:
        return [(0, a)]
    if op == 5:
        return [(i, b+i) for i in range(imm)]
    if op == 103:
        return [(i, a+i) for i in range(b+1)]
    if op in (54, 64, 65, 66, 70, 71, 72, 73, 104, 105):
        return [(0, a), (1, b), (2, imm & 0xffff)]
    if op in (11, 38, 52, 55, 56, 60, 61, 67, 68, 76, 77, 78, 79,
              80, 81, 82, 83, 84, 85, 86, 87, 88, 90, 91, 93, 94,
              95, 96, 97, 99, 102):
        return [(0, a)]
    return [(0, a), (1, b)]


def successors(inst, i, end):
    op = inst[0]
    if op == 6:
        return []
    if op == 7:
        return [inst[4]]
    if op == 8:
        return list(dict.fromkeys([inst[4], i + 1]))
    return [i+1] if i+1 < end else []


def main(rawfile, ssafile):
    raw = Path(rawfile).read_bytes()
    ssa = Path(ssafile).read_bytes()
    assert raw[:8] == b'KRMAC178' and ssa[:8] == b'KRSSA223'
    f, r = struct.unpack_from('<II', raw, 8)
    version, sf, nodes_n, edges_n, dir_offset, node_offset = struct.unpack_from('<IIIIII', ssa, 8)
    assert version == 1 and f == sf and 1 <= f <= 256
    assert dir_offset == 32 and node_offset == 32 + 16*f
    assert len(ssa) == node_offset+20*nodes_n+8*edges_n
    descriptors = [struct.unpack_from('<HHI', raw, 16+8*i) for i in range(f)]
    ir_offset = 16+8*f
    instructions = [struct.unpack_from('<BHHHI', raw, ir_offset+12*i) for i in range(r)]
    types_offset = ir_offset+12*r
    assert raw[types_offset:types_offset+8] == b'KRMTYP78'
    assert struct.unpack_from('<II',raw,types_offset+8) == (f,r)
    typemap = []
    at = types_offset+16
    for _ in range(f):
        nregs = u16(raw,at+17)
        typemap.append(raw[at+19:at+19+nregs])
        at += 20+nregs
    dirs = [struct.unpack_from('<IIII',ssa,32+16*i) for i in range(f)]
    nodes = [None]
    for i in range(nodes_n):
        o = node_offset+i*20
        kind, opcode, tag, flags, reg, fn, record, es, en = struct.unpack_from('<BBBBHHIII',ssa,o)
        assert flags == 0 and kind in (1,2,3)
        assert es + en <= edges_n
        nodes.append((kind,opcode,tag,reg,fn,record,es,en))
    edges_offset = node_offset+20*nodes_n
    edges = [struct.unpack_from('<II',ssa,edges_offset+8*i) for i in range(edges_n)]
    assert sum(x[7] for x in nodes[1:]) == edges_n
    all_phi = 0
    all_uses = 0
    for fn,(first,count,argc) in enumerate(descriptors):
        dfirst, dcount, dnodefirst, dnodecount = dirs[fn]
        assert (first,count) == (dfirst,dcount)
        assert 0 <= argc <= 16
        end = first+count
        succ = {i:successors(instructions[i],i,end) for i in range(first,end)}
        assert all(first <= j < end for vv in succ.values() for j in vv)
        reachable = {first}
        queue = collections.deque([first])
        while queue:
            for j in succ[queue.popleft()]:
                if j not in reachable:
                    reachable.add(j)
                    queue.append(j)
        preds = {i:set() for i in reachable}
        for i in reachable:
            for j in succ[i]:
                preds[j].add(i)
        fn_node_ids = list(range(dnodefirst,dnodefirst+dnodecount))
        assert fn_node_ids and all(1<=x<=nodes_n for x in fn_node_ids)
        assert all(nodes[x][4] == fn for x in fn_node_ids)
        if fn+1 < f:
            assert dnodefirst+dnodecount == dirs[fn+1][2]
        else:
            assert dnodefirst+dnodecount == nodes_n+1
        defined = {}
        used_ids = {}
        params = {}
        for nid in fn_node_ids:
            kind,op,tag,reg,nfn,record,es,en = nodes[nid]
            assert reg == 65535 or (reg < len(typemap[fn]) and tag == typemap[fn][reg])
            ee = edges[es:es+en]
            assert all(1 <= src <= nodes_n and nodes[src][4] == fn for _,src in ee)
            if kind == 1:
                assert op == 0 and record == 0xffffffff and en == 0
                assert reg < argc and reg not in params
                params[reg] = nid
            elif kind == 2:
                assert record in reachable and record not in defined
                assert op == instructions[record][0]
                if op in (6,7,8):
                    assert reg == 65535
                else:
                    assert reg == instructions[record][1]
                expected = sources(instructions[record])
                assert len(expected) == en, (record,op,len(expected),en)
                assert [k for k,_ in ee] == [k for k,_ in expected], (record,ee,expected)
                for (_,src),(_,vreg) in zip(ee,expected):
                    assert nodes[src][3] == vreg, (record,vreg,src,nodes[src])
                used_ids[record] = ee
                defined[record] = nid
                all_uses += en
            else:
                all_phi += 1
                assert op == 0 and record in reachable
                assert en > 0
                assert set(k for k,_ in ee) == preds[record], (record,preds[record],ee)
                assert len(ee) == len(preds[record])
                assert all(nodes[src][3] == reg for _,src in ee)
        assert set(params) == set(range(argc))
        assert set(defined) == reachable
        # Independent forward reaching-definitions oracle. Values are sets of
        # SSA instruction/parameter leaf IDs; CFG paths merge with set union.
        all_regs = set(params)
        all_regs.update(instructions[i][1] for i in reachable if instructions[i][0] not in (6,7,8))
        all_regs.update(v for i in reachable for _,v in sources(instructions[i]))
        entry = {reg:frozenset((nid,)) for reg,nid in params.items()}
        incoming = {i:{} for i in reachable}
        outgoing = {i:{} for i in reachable}
        # Incremental independent dataflow solver. Enqueue successors only
        # after a predecessor OUT set changes. This preserves the exact
        # least-fixed-point proof without rescanning thousands of unrelated
        # instructions on each loop iteration.
        work = collections.deque(sorted(reachable))
        queued = set(work)
        steps = 0
        while work:
            i = work.popleft()
            queued.remove(i)
            steps += 1
            assert steps < 1000000, 'oracle non-convergence'
            inc = dict(entry) if i == first else {}
            for p in preds[i]:
                for reg, vals in outgoing[p].items():
                    inc[reg] = inc.get(reg, frozenset()) | vals
            out = dict(inc)
            if instructions[i][0] not in (6,7,8):
                out[instructions[i][1]] = frozenset((defined[i],))
            if incoming[i] != inc or outgoing[i] != out:
                incoming[i] = inc
                outgoing[i] = out
                for nxt in succ[i]:
                    if nxt not in queued:
                        queued.add(nxt)
                        work.append(nxt)
        # PHIs are equations of their incoming edges, including self-cycles.
        leaves = {nid:frozenset((nid,)) if nodes[nid][0] != 3 else frozenset() for nid in fn_node_ids}
        for iteration in range(20000):
            changed = False
            for nid in fn_node_ids:
                if nodes[nid][0] != 3: continue
                _,_,_,_,_,_,es,en=nodes[nid]
                new = frozenset().union(*(leaves[src] for _,src in edges[es:es+en]))
                if leaves[nid] != new:
                    leaves[nid] = new; changed = True
            if not changed: break
        else: raise AssertionError('SSA phi non-convergence')
        for i in reachable:
            for (ordinal,source),(_,vreg) in zip(used_ids[i], sources(instructions[i])):
                assert leaves[source] == incoming[i].get(vreg, frozenset()), (
                    'incorrect value flow',fn,i,ordinal,vreg,source,leaves[source],incoming[i].get(vreg))
    print(f'R223 SSA oracle OK: {f} functions, {nodes_n} nodes, {edges_n} edges, {all_phi} phi nodes, {all_uses} uses')


if __name__ == '__main__':
    if len(sys.argv) != 3:
        sys.exit('usage: ssa_oracle.py input.krmach output.krssa')
    main(sys.argv[1],sys.argv[2])
