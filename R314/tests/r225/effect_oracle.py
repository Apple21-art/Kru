#!/usr/bin/env python3
"""Independent R225 effect-SSA proof oracle (DEVELOPMENT TEST ONLY).

Reads canonical typed KRMAC178 Machine IR plus KRSSA225 graph; reconstructs
reachable CFG and independently computes effect-frontier flow through branches,
loops, ownership operations and calls. Neither Python nor this module is used
by Kru when compiling or exporting a program.
"""
import collections
import struct
import sys
from pathlib import Path

sys.dont_write_bytecode = True  # release manifest must stay reproducible
sys.path.insert(0, str(Path(__file__).resolve().parents[1]/'r223'))
from ssa_oracle import sources, successors

PURE = {1,2,3,4,9,11,12,14,15,16,19,20,21,25}

def graph(rawfile, ssafile):
    raw = Path(rawfile).read_bytes(); s = Path(ssafile).read_bytes()
    assert raw[:8] == b'KRMAC178' and s[:8] == b'KRSSA225'
    f,r = struct.unpack_from('<II',raw,8)
    version,sf,n,e,do,no = struct.unpack_from('<IIIIII',s,8)
    assert version==2 and f==sf and do==32 and no==32+16*f
    assert len(s) == no+20*n+8*e
    descriptors=[struct.unpack_from('<HHI',raw,16+8*i) for i in range(f)]
    start=16+8*f
    inst=[struct.unpack_from('<BHHHI',raw,start+12*i) for i in range(r)]
    dirs=[struct.unpack_from('<IIII',s,32+16*i) for i in range(f)]
    nodes=[None]+[struct.unpack_from('<BBBBHHIII',s,no+20*i) for i in range(n)]
    es=no+20*n
    edges=[struct.unpack_from('<II',s,es+8*i) for i in range(e)]
    assert sum(x[8] for x in nodes[1:]) == e
    total_effects=0; total_effect_phis=0
    for fn,(first,count,argc) in enumerate(descriptors):
        dfirst,dcount,dnid,dlen=dirs[fn]
        assert (first,count)==(dfirst,dcount)
        end=first+count
        succ={i:successors(inst[i],i,end) for i in range(first,end)}
        reachable={first}; q=collections.deque([first])
        while q:
            for j in succ[q.popleft()]:
                assert first<=j<end
                if j not in reachable:
                    reachable.add(j);q.append(j)
        preds={i:set() for i in reachable}
        for i in reachable:
            for j in succ[i]: preds[j].add(i)
        nodeids=set(range(dnid,dnid+dlen))
        assert nodeids and max(nodeids)<=n
        ids_by_record={}
        root=[]; ephis=[]
        for nid in sorted(nodeids):
            kind,op,tag,flags,reg,nfn,rec,edge_start,edge_count=nodes[nid]
            assert nfn==fn and flags==0 and edge_start+edge_count<=e
            ee=edges[edge_start:edge_start+edge_count]
            assert all(1<=src<=n and nodes[src][5]==fn for _,src in ee)
            if kind==4:
                assert (op,tag,reg,rec,edge_count)==(0,0,65535,0xffffffff,0)
                root.append(nid)
            elif kind==1:
                assert op==0 and rec==0xffffffff and reg<argc and edge_count==0
            elif kind==2:
                assert rec in reachable and rec not in ids_by_record
                assert op==inst[rec][0]
                ids_by_record[rec]=nid
                ee_effect=[(ordinal,src) for ordinal,src in ee if ordinal==0xfffffffe]
                expected=sources(inst[rec]); normal=[(a,b) for a,b in ee if a!=0xfffffffe]
                assert [k for k,_ in normal]==[k for k,_ in expected], (rec,op,normal,expected)
                assert len(ee_effect)==(op not in PURE), (fn,rec,op,ee_effect)
                if ee_effect: total_effects+=1
            elif kind==3:
                assert op==0 and rec in reachable
                assert len(ee)==len(preds[rec])
                assert {k for k,_ in ee}==preds[rec]
                if reg==65535:
                    assert tag==0
                    ephis.append(nid);total_effect_phis+=1
            else:
                raise AssertionError(('invalid SSA kind',kind,nid))
        assert len(root)==1 and set(ids_by_record)==reachable
        root_id=root[0]
        # Independently walk CFG backwards to find the closest effectful
        # predecessor(s), never trusting the SSA node's predecessor links.
        def want_entry(rec):
            seen=set(); todo=list(preds[rec]); frontier=set()
            if not todo: frontier.add(-1)
            while todo:
                p=todo.pop()
                if p in seen: continue
                seen.add(p)
                if inst[p][0] not in PURE: frontier.add(p)
                elif preds[p]:todo.extend(preds[p])
                else:frontier.add(-1)
            return frontier
        def want_out(rec):
            return {rec} if inst[rec][0] not in PURE else want_entry(rec)
        # SSA phi cycles are legal. A visited-set traversal yields all
        # nearest-effect leaf nodes while avoiding infinite recursion.
        def actual_frontier(nid):
            todo=[nid]; seen=set(); frontier=set()
            while todo:
                v=todo.pop()
                if v in seen:continue
                seen.add(v)
                kind,op,tag,flags,reg,nfn,rec,edge_start,edge_count=nodes[v]
                if kind==4:frontier.add(-1)
                elif kind==2:
                    assert op not in PURE, ('pure instruction used as effect token',v)
                    frontier.add(rec)
                else:
                    assert kind==3 and reg==65535 and tag==0
                    todo.extend(src for _,src in edges[edge_start:edge_start+edge_count])
            return frontier
        for rec,nid in ids_by_record.items():
            op=inst[rec][0]
            if op in PURE:continue
            edge_start,edge_count=nodes[nid][7:9]
            inp=[src for ordinal,src in edges[edge_start:edge_start+edge_count] if ordinal==0xfffffffe][0]
            actual=actual_frontier(inp)
            want=want_entry(rec)
            assert actual==want, ('effect flow mismatch',fn,rec,op,actual,want)
        for nid in ephis:
            rec,edge_start,edge_count=nodes[nid][6:9]
            for pred,src in edges[edge_start:edge_start+edge_count]:
                actual=actual_frontier(src);want=want_out(pred)
                assert actual==want, ('effect PHI predecessor mismatch',fn,rec,pred,actual,want)
    print(f'R225 effect oracle OK: {f} functions, {n} SSA nodes, {e} edges, {total_effects} ordered effects, {total_effect_phis} effect PHIs')

if __name__=='__main__':
    assert len(sys.argv)==3,'usage: effect_oracle.py input.krmach output.krssa'
    graph(sys.argv[1],sys.argv[2])
