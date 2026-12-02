#!/usr/bin/env python3
"""Cross-feature, independent semantic and ABI gate for Kru R292.

This is a host-side test program, not part of the native compiler runtime.
A working legacy backend is not proof of replacement-backend parity.
"""
import hashlib
import json
import os
from pathlib import Path
import random
import shutil
import subprocess
import sys
import tempfile
import time

ROOT = Path(__file__).resolve().parents[2]
CLI = ROOT / 'kru'
NEW = ROOT / 'tools/experimental/r292/build_source.sh'
RESULTS = []
COUNTS = {'assertions':0, 'compiles':0, 'executions':0, 'rejections':0}


def assert_(condition, context):
    COUNTS['assertions'] += 1
    if not condition:
        raise AssertionError(context)


def run(args, *, inp=b'', timeout=20):
    return subprocess.run([str(x) for x in args], input=inp, cwd=ROOT,
                          stdout=subprocess.PIPE, stderr=subprocess.PIPE,
                          timeout=timeout)


def checked_executable(src, name, code, output, *, inp=b'', pair=False, baseline=False, build=False, legacy_modes=('wide-native',)):
    src.write_text(code)
    data = {'name': name, 'expected_exit': output[0], 'expected_stdout_hex':output[1].hex(), 'backends':{}}
    variants = list(legacy_modes)
    if baseline:
        variants.append('wide-native-baseline')
    if build and 'build' not in variants:
        variants.append('build')
    if pair:
        variants.extend(['ssa-pair-native','ssa-dce-native','ssa-edge-native'])
    first_elf = None
    for mode in variants:
        out = src.parent / (name + '-' + mode + '.elf')
        out.unlink(missing_ok=True)
        args = [CLI, mode.replace('-baseline',''), src, out]
        if mode.endswith('-baseline'):
            args.append('--baseline')
        t0 = time.perf_counter_ns()
        c = run(args)
        compile_ms = round((time.perf_counter_ns() - t0) / 1e6,3)
        assert_(c.returncode == 0, (name, mode, 'compile', c.returncode, c.stderr[-500:]))
        assert_(out.is_file(), (name, mode, 'missing file'))
        COUNTS['compiles'] += 1
        x = run([out], inp=inp, timeout=7)
        COUNTS['executions'] += 1
        assert_((x.returncode,x.stdout)==output,(name,mode,'wrong behavior',x.returncode,x.stdout,output))
        if mode == 'ssa-edge-native':
            assert_(c.stdout.startswith(b'KSED280!'),(name,'edge protocol'))
        else:
            assert_(not c.stdout,(name,mode,'unexpected compiler stdout'))
        if mode=='wide-native': first_elf=out.read_bytes()
        if mode in ('ssa-pair-native','ssa-edge-native'):
            assert_(out.read_bytes() == first_elf,(name,mode,'ELF unexpectedly diverged'))
        data['backends'][mode]={'result':'passed', 'elf_bytes':out.stat().st_size, 'compile_ms':compile_ms}
    RESULTS.append(data)


def source_case(d,name,code,want,stdout=b'',*,input_data=b'',pair=False,baseline=False,build=False,legacy_modes=('wide-native',)):
    checked_executable(d/(name+'.kru'),name,code,(want%256,stdout),inp=input_data,
                       pair=pair,baseline=baseline,build=build,legacy_modes=legacy_modes)


def reject_case(d,name,code,mode='wide-native'):
    src=d/(name+'.kru'); src.write_text(code)
    out=d/(name+'.elf')
    c=run([CLI,mode,src,out])
    assert_(c.returncode != 0,(name,'invalid source accepted'))
    assert_(not out.exists(),(name,'invalid ELF published'))
    COUNTS['rejections']+=1
    RESULTS.append({'name':name,'category':'invalid-source','result':'rejected','mode':mode})


def experimental_case(d,name,code,want,*,input_data=b'',stdout=b''):
    src=d/(name+'.kru');src.write_text(code)
    old=d/(name+'.legacy.elf');new=d/(name+'.new.elf')
    c=run([CLI,'wide-native',src,old]); assert_(c.returncode==0,(name,'mature compile',c.stderr[-350:]))
    c=run(['sh',NEW,src,new]); assert_(c.returncode==0,(name,'new compile',c.stderr[-350:]))
    assert_(new.exists(),(name,'new ELF missing'))
    COUNTS['compiles']+=2
    a=run([old],inp=input_data);b=run([new],inp=input_data)
    COUNTS['executions']+=2
    want=(want%256,stdout)
    assert_((a.returncode,a.stdout)==want,(name,'legacy semantic',a.returncode,a.stdout,want))
    assert_((b.returncode,b.stdout)==want,(name,'new ABI semantic',b.returncode,b.stdout,want))
    RESULTS.append({'name':name,'category':'new-native-ABI', 'expected_exit':want[0],
                    'backends':{'wide-native':{'result':'passed','elf_bytes':old.stat().st_size},
                                'experimental-r292':{'result':'passed','elf_bytes':new.stat().st_size}}})


def known_backend_gap(d,name,code,mode):
    src=d/(name+'.kru');src.write_text(code)
    out=d/(name+'.elf')
    c=run([CLI,mode,src,out])
    assert_(c.returncode!=0,(name,mode,'unexpected accepted: revisit coverage gate'))
    assert_(not out.exists(),(name,mode,'partially published ELF'))
    COUNTS['rejections']+=1
    RESULTS.append({'name':name,'category':'known-v1-compatibility-gap','backend':mode,
                    'result':'rejected','compiler_status':c.returncode,
                    'error':c.stderr.decode('utf-8','replace')[:200]})


def check_rejection_no_fallback(d):
    src=d/'unsupported_new_backend.kru'
    src.write_text('fn f(n:i32)->i32{if n==0{ret 1;}ret n*f(n-1);}\nfn main()->i32{ret f(4);}\n')
    out=d/'unsupported_new_backend.elf'
    c=run(['sh',NEW,src,out])
    assert_(c.returncode!=0,('unsupported recursion was silently accepted',c.returncode,c.stderr[-300:]))
    assert_(not out.exists(),'partial experimental ELF on rejected recursion')
    COUNTS['rejections']+=1
    RESULTS.append({'name':'experimental-recursion','category':'replacement-gap','result':'rejected-fail-closed'})


def main():
    t0=time.perf_counter()
    with tempfile.TemporaryDirectory(prefix='kru-r292-full-gate-') as tmp:
        d=Path(tmp)
        source_case(d,'straight_i64', 'fn main()->i64{let a:i64=9;let b:i64=4;ret a*8+b-2;}\n',74, baseline=True,build=True)
        source_case(d,'runtime_two_inputs','fn main()->i64{var v:i64=2;let a:i32=getc();let b:i32=getc();if a>b{v=v+5;}else{v=v+8;}ret v;}\n',7,input_data=b'\x03\x02')
        source_case(d,'runtime_two_inputs_inverse','fn main()->i64{var v:i64=2;let a:i32=getc();let b:i32=getc();if a>b{v=v+5;}else{v=v+8;}ret v;}\n',10,input_data=b'\x02\x03')
        p='struct P{x:i32,y:i32}\n'
        source_case(d,'nested_loops_and_pair_calls',p+'fn g(a:i32)->P{ret P{x:a+1,y:a+2};}\n'
                    'fn f(n:i32)->P{var a:i32=1;for i in 0..n{let q:=g(i);a=a+q.x+q.y;}ret P{x:a,y:4};}\n'
                    'fn main()->i32{let p:=f(5);ret p.x+p.y;}\n',40,pair=True)
        source_case(d,'recursive_pair_return',p+'fn f(n:i32)->P{if n==0{ret P{x:11,y:13};}ret f(n-1);}\n'
                    'fn main()->i32{let p:=f(4);ret p.x+p.y;}\n',24,pair=True)
        source_case(d,'while_loop_pair',p+'fn f(n:i32)->P{var x:i32=1;var i:i32=0;while i<n{x=x+i;i=i+1;}ret P{x:x,y:4};}\n'
                    'fn main()->i32{let p:=f(3);ret p.x+p.y;}\n',8,pair=True)
        source_case(d,'pair_f64_primary','struct P{x:f64,y:i32}\nfn f()->P{ret P{x:float64(12),y:9};}\n'
                    'fn main()->i32{let p:=f();if(p.x>float64(11)){ret p.y;}ret 0;}\n',9,pair=True)
        source_case(d,'pair_u64_high_bit','struct P{x:u64,y:i32}\nfn f()->P{ret P{x:18446744073709551615,y:33};}\n'
                    'fn main()->i32{let p:=f();if(p.x>0){ret p.y;}ret 0;}\n',33,pair=True)
        source_case(d,'buffer_owner_return','fn make(n:i32)->own buffer{own b:buffer=buf(n);b[0]=73;ret moveown(b);}\n'
                    'fn main()->i32{own v:buffer=make(1024);ret v[0];}\n',73,legacy_modes=('build','wide-build'))
        source_case(d,'nested_owned_cfg',(ROOT/'tests/r216/nested_branches.kru').read_text(),54,legacy_modes=('build','wide-build'))
        source_case(d,'typed_float_sqrt',(ROOT/'tests/r218/sqrt_exact.kru').read_text(),87,legacy_modes=('build','wide-build'))
        source_case(d,'linux_getpid','fn main()->i32{let n:i64=linux_syscall(39);if n>0{ret 9;}ret 0;}\n',9,legacy_modes=('build','wide-build'))
        source_case(d,'popcnt_cpu_adaptive','fn main()->i32{ret popcnt64(18374966859414961920);}\n',32,legacy_modes=('build','wide-build'))
        source_case(d,'stdio_side_effect_order',p+'fn a()->i32{putc(65);ret 5;}\nfn b()->i32{putc(66);ret 7;}\n'
                    'fn f()->P{ret P{y:a(),x:b()};}\nfn main()->i32{let q:=f();ret q.x+q.y;}\n',12,b'AB',pair=True)
        source_case(d,'branch_join','fn main()->i32{var v:i32=1;for i in 0..12{if i<5{v=v+2;}else{v=v+3;}}ret v;}\n',32)
        # Independent ABI oracle: same binary receives multiple byte streams.
        dual='fn main()->i64{var v:i64=2;let a:i32=getc();let b:i32=getc();if a>b{v=v+5;}else{v=v+8;}ret v;}\n'
        for name,inp,want in (('dual_true',b'\x03\x02',7),('dual_false',b'\x02\x03',10),
                              ('dual_equal',b'\x04\x04',10),('dual_eof',b'',10),('dual_ff',b'\xff\x00',7)):
            experimental_case(d,name,dual,want,input_data=inp)
        single='fn main()->i64{var v:i64=2;if getc()>0{v=v+5;}else{v=v+8;}ret v;}\n'
        experimental_case(d,'one_runtime_input',single,7,input_data=b'\x01')
        # Ensure unsafe programs do not acquire an executable on compiler failure.
        reject_case(d,'bad_unknown_field','struct P{x:i32,y:i32}\nfn main()->i32{let p:=P{x:1,y:2};ret p.z;}\n')
        reject_case(d,'bad_wrong_aggregate_type','struct P{x:i32,y:i32}\nstruct Q{x:i32,y:i32}\nfn f()->P{let q:=Q{x:3,y:4};ret q;}\nfn main()->i32{ret 0;}\n')
        reject_case(d,'bad_owner_move_twice','fn main()->i32{own b:buffer=buf(4);own c:buffer=moveown(b);own d:buffer=moveown(b);ret 0;}\n')
        check_rejection_no_fallback(d)
        known_backend_gap(d,'default_missing_pair_in_loop',p+'fn g(a:i32)->P{ret P{x:a+1,y:a+2};}\n'
                          'fn f(n:i32)->P{var a:i32=1;for i in 0..n{let q:=g(i);a=a+q.x+q.y;}ret P{x:a,y:4};}\n'
                          'fn main()->i32{let q:=f(5);ret q.x+q.y;}\n','build')
        known_backend_gap(d,'ir32_missing_owner','fn make(n:i32)->own buffer{own b:buffer=buf(n);b[0]=73;ret moveown(b);}\n'
                          'fn main()->i32{own v:buffer=make(1024);ret v[0];}\n','wide-native')
        known_backend_gap(d,'ir32_missing_math',(ROOT/'tests/r218/sqrt_exact.kru').read_text(),'wide-native')
        # Linux process status exposes only low eight bits. This verifies that
        # R292 no longer prints an incompatible 8-byte status payload.
        experimental_case(d,'abi_status_truncates','fn main()->i64{let v:i64=300;ret v;}\n',44)
        experimental_case(d,'abi_negative_status','fn main()->i64{let v:i64=-1;ret v;}\n',255)

        # Critical v1 retirement conditions are not met. Never silently mark green.
        blocked=['general_source_to_ssa_machine','arbitrary_machine_cfg','call_aware_regalloc',
                 'full_ownership_parity','complete_aggregate_ffi_abi','full_fp_semantics',
                 'dwarf_parity','auto_vectorization','cpu_multiversioning','native_self_hosting',
                 'cross_generation_qemu','production_replacement_parity']
        report={'release':'R292','status':'experimental-integration-gate','counts':COUNTS,
                'duration_s':round(time.perf_counter()-t0,3),'cases':RESULTS,
                'retirement_gate':'BLOCKED','unmet_gates':blocked,
                'scope_note':'Native ABI bridge verified for bounded R291 packet subset; mature backend handles other language features.'}
        out=Path(os.environ.get('KRU_R292_REPORT',str(ROOT/'R292-Full-Feature-Gate.json')))
        out.write_text(json.dumps(report,indent=2,sort_keys=True)+'\n')
        print('R292 cross-feature gate:',COUNTS['assertions'],'assertions;',COUNTS['compiles'],'compiles;',COUNTS['executions'],'executions;',COUNTS['rejections'],'expected rejections')
        print('v1 legacy retirement gate: BLOCKED (unmet:',len(blocked),')')
        print('Report:',out)

if __name__=='__main__':
    try: main()
    except Exception as e:
        print('R292 full-feature gate FAILED:',str(e),file=sys.stderr)
        raise
