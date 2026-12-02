#!/usr/bin/env python3
"""Independent R165 resolver review. Bash is only the frozen R164 oracle.

Creates all fixtures and reconstruction products in a temporary directory. This
does not import or execute the owner's native_resolver test implementations.
"""
from pathlib import Path
import ctypes
import array
import errno
import fcntl
import hashlib
import importlib.util
import json
import os
import select
import socket
import struct
import subprocess as sp
import tempfile

R = Path(__file__).resolve().parents[4]
B = R.parent / 'Kru-R164-Baseline'
H = R / 'compiler/prebuilt/kru-resolver165.elf'
DEST = Path(__file__).resolve().parent
CAP = 16777216
PIN = (R / 'compiler/resolver165/pins.sh').read_text().split('resolver165_digest=')[1].strip()
RESULTS = []


def digest(data):
    return hashlib.sha256(data).hexdigest()


def record(label, ok, **detail):
    RESULTS.append(dict(case=label, passed=bool(ok), **detail))


def summary(pair):
    rc, data = pair
    return dict(status=rc, bytes=len(data), sha256=digest(data))


def native(inp, root):
    p = sp.run([str(H), str(root), str(inp)], capture_output=True,
               env={'PATH': '/nonexistent'}, timeout=30)
    return p.returncode, p.stdout


def oracle(inp, root, out):
    out.unlink(missing_ok=True)
    p = sp.run(['/bin/bash', '-c',
                'root=$1; source "$2"; kru_resolve_source "$3" "$4"',
                '_', str(root), str(B / 'tools/modules/resolve.sh'),
                str(inp), str(out)], capture_output=True, timeout=60)
    return p.returncode, out.read_bytes() if out.exists() else b''


def check(label, inp, root, expected=None, compare=True):
    got = native(inp, root)
    want = oracle(inp, root, inp.parent / 'oracle.out') if compare else expected
    # The Bash wrapper collapses nested path failures to exit 2; native exit 3
    # is the documented classification. Successful source must remain exact.
    ok = got == want or (got[0] == 3 and want == (2, b''))
    if got[0] and got[1]:
        ok = False
    record(label, ok, native=summary(got), expected=summary(want))
    return got


def write(base, name, data):
    p = base / name
    p.parent.mkdir(parents=True, exist_ok=True)
    p.write_bytes(data.encode() if isinstance(data, str) else data)
    return p


def frozen_source_image(t):
    src = R / 'compiler/resolver165/resolve.S'
    obj, elf = t / 'review.o', t / 'review.elf'
    sp.run(['as', '--64', '-o', str(obj), str(src)], check=True,
           capture_output=True)
    sp.run(['ld', '-s', '--build-id=none', '-z', 'noexecstack', '-e',
            '_start', '-o', str(elf), str(obj)], check=True, capture_output=True)
    data = bytearray(elf.read_bytes())
    phoff = int.from_bytes(data[32:40], 'little')
    entsize = int.from_bytes(data[54:56], 'little')
    nent = int.from_bytes(data[56:58], 'little')
    end = max(int.from_bytes(data[p+8:p+16], 'little') +
              int.from_bytes(data[p+32:p+40], 'little')
              for p in range(phoff, phoff + entsize * nent, entsize))
    data = data[:end]
    data[40:48] = bytes(8)
    data[58:64] = bytes(6)
    actual = H.read_bytes()
    record('source-image-reproduction', bytes(data) == actual and
           len(actual) <= 13312 and digest(actual) == PIN,
           image_bytes=len(actual), image_sha256=digest(actual),
           rebuilt_sha256=digest(data), source_sha256=digest(src.read_bytes()))


def mutate_at_source_read(inp, root, target, replacement):
    """Modify a known fd at read entry, after native's first fstat snapshot."""
    libc = ctypes.CDLL(None, use_errno=True)
    libc.syscall.restype = ctypes.c_long
    class Filter(ctypes.Structure):
        _fields_ = [('code', ctypes.c_ushort), ('jt', ctypes.c_ubyte),
                    ('jf', ctypes.c_ubyte), ('k', ctypes.c_uint)]
    class Program(ctypes.Structure):
        _fields_ = [('len', ctypes.c_ushort),
                    ('filter', ctypes.POINTER(Filter))]
    # Only read(2) is notified. The observer then permits that same syscall;
    # no instruction or source bytes of the target executable are changed.
    code = (Filter * 4)(Filter(0x20, 0, 0, 0), Filter(0x15, 0, 1, 0),
                        Filter(0x06, 0, 0, 0x7fc00000),
                        Filter(0x06, 0, 0, 0x7fff0000))
    program = Program(len(code), code)
    parent_socket, child_socket = socket.socketpair(socket.AF_UNIX,
                                                   socket.SOCK_DGRAM)
    rd, wr = os.pipe()
    pid = os.fork()
    if pid == 0:
        parent_socket.close()
        os.close(rd)
        os.dup2(wr, 1)
        os.close(wr)
        if libc.prctl(38, 1, 0, 0, 0):
            os._exit(77)
        listener = libc.syscall(317, 1, 8, ctypes.byref(program))
        if listener < 0:
            os._exit(77)
        child_socket.sendmsg([b'x'], [(socket.SOL_SOCKET, socket.SCM_RIGHTS,
                                      array.array('i', [listener]))])
        os.close(listener)
        child_socket.close()
        os.execve(H, [str(H), str(root), str(inp)], {'PATH': '/nonexistent'})
    child_socket.close()
    os.close(wr)
    changed = False
    try:
        parent_socket.settimeout(5)
        _, ancillary, _, _ = parent_socket.recvmsg(1, socket.CMSG_SPACE(4))
        listener = struct.unpack('i', ancillary[0][2])[0]
        parent_socket.close()
        poller = select.poll()
        poller.register(listener, select.POLLIN)
        while True:
            ended, status = os.waitpid(pid, os.WNOHANG)
            if ended:
                break
            if not poller.poll(20):
                continue
            req = bytearray(80)
            try:
                fcntl.ioctl(listener, 0xc0502100, req, True)
            except OSError as error:
                if error.errno in (errno.ENOENT, errno.EINTR):
                    continue
                raise
            ident, child_pid = struct.unpack_from('QI', req)
            fd = struct.unpack_from('Q', req, 32)[0]
            if not changed:
                try:
                    path = os.readlink(f'/proc/{child_pid}/fd/{fd}')
                except FileNotFoundError:
                    path = ''
                if path == str(target):
                    target.write_bytes(replacement)
                    changed = True
            # SECCOMP_USER_NOTIF_FLAG_CONTINUE resumes the actual read.
            response = struct.pack('QqiI', ident, 0, 0, 1)
            fcntl.ioctl(listener, 0xc0182101, response)
        os.close(listener)
        output = b''
        while True:
            part = os.read(rd, 65536)
            if not part:
                break
            output += part
        code = os.waitstatus_to_exitcode(status)
        return changed, code, output
    finally:
        os.close(rd)


def run():
    with tempfile.TemporaryDirectory(prefix='resolver-independent-review-') as tmp:
        t = Path(tmp)
        frozen_source_image(t)
        root = t / 'install'
        root.mkdir()
        d = t / 'project'
        (d / 'libs').mkdir(parents=True)
        inp = d / 'main.kru'
        write(d, 'libs/p.kru', 'fn f(){}\n')
        # Every C whitespace byte accepted by LC_ALL=C is independently varied
        # at the declaration, alias, import, and call boundaries.
        for ws in [' ', '\t', '\v', '\f', '\r']:
            write(d, 'libs/p.kru', f'{ws}pub{ws}fn{ws}f{ws}(){{}}\n')
            for i, body in enumerate([
                f'call({ws}q{ws}());',
                f'q.f{ws}();q::f();object.q.f();object.q;object.q.f;',
                'xq::f();_q::f();q2::f();foreign::q::f();1q::f();q::f();',
                'q();xq();_q();q2();foreign::q(); q();',
                '// q.f() q::f() q() self::f()',
                'fn q (){}',
                'fn q::f(){}',
                f'pub{ws}fn{ws}q{ws}(){{}}',
            ]):
                write(d, 'main.kru', f'{ws}use{ws}p{ws}as{ws}q;{ws}//ok\n{body}\n')
                check(f'lexical-{ord(ws):02x}-{i}', inp, root)
        write(d, 'libs/p.kru', 'fn f(){}\n')
        # Cross-prefix and local root selection use a synthetic install root,
        # so this cannot succeed through existing standard library contents.
        write(root, 'stdlib/kit.kru', 'fn kit::f(){}\n')
        write(root, 'stdlib/math/leaf.kru', 'fn math::leaf(){}\n')
        write(d, 'modules/kit.kru', 'fn kit::f(){}\n')
        for name in ['std::kit', 'kru::kit', 'community::kit', 'math::leaf']:
            write(d, 'main.kru', f'use {name} as q;\nq();q.f();\n')
            check('prefix-' + name, inp, root)
        # Folder lib/mod/file ordering and hidden/non-Kru entry handling.
        write(d, 'libs/fold/lib.kru', 'fn inlib(){}\n')
        write(d, 'libs/fold/extra.kru', 'fn extra(){}\n')
        write(d, 'main.kru', 'use fold;\n')
        check('folder-lib-priority', inp, root)
        write(d, 'libs/fold/mod.kru', 'fn inmod(){}\n')
        check('folder-mod-priority-over-lib', inp, root)
        (d / 'libs/fold/mod.kru').unlink()
        (d / 'libs/fold/lib.kru').unlink()
        write(d, 'libs/fold/.hidden.kru', 'invalid hidden source\0')
        write(d, 'libs/fold/ignored.txt', 'ignored')
        for stem in ['Z9', 'Z', '_', 'a', 'a0', 'aa', 'a_', 'z']:
            write(d, f'libs/fold/{stem}.kru', 'fn f(){}\n')
        check('folder-bytewise-prefix-order-and-hidden', inp, root)
        write(d, 'libs/fold.kru', 'fn file(){}\n')
        check('file-before-rootless-directory', inp, root)
        write(d, 'libs/fold/mod.kru', 'fn mod(){}\n')
        check('file-versus-mod-ambiguity', inp, root)
        (d / 'libs/fold.kru').unlink()
        # A directory is active while a nested source is resolving, whereas
        # finished common dependencies are deduplicated by canonical path.
        write(d, 'libs/left.kru', 'use p;\nfn left(){}\n')
        write(d, 'libs/right.kru', 'use p;\nfn right(){}\n')
        write(d, 'main.kru', 'use left;\nuse right;\nuse p;\n')
        check('diamond-and-explicit-dedup', inp, root)
        write(d, 'libs/left.kru', 'use right;\nfn left(){}\n')
        write(d, 'libs/right.kru', 'use left;\nfn right(){}\n')
        check('active-cycle-after-emitted-dependency', inp, root)
        # Alias tables must be source-owned, ordered, and not artificially
        # limited to a fixed number of rows when imports deduplicate.
        write(d, 'main.kru', ''.join(f'use p as a{i};\n' for i in range(300)) +
              'a0();a255();a256();a299();\n')
        check('300-aliases-for-one-module', inp, root)
        write(d, 'libs/outer/mod.kru', 'use p as inner;\nfn f(){inner();}\n')
        write(d, 'libs/outer/sub.kru', 'fn g(){}\n')
        write(d, 'libs/outer/sub/deep.kru', 'fn h(){}\n')
        write(d, 'main.kru', 'use outer as p;\nuse p::sub as s;\n'
              'use s::deep as deep;\np.f();s();deep();inner();\n')
        check('three-level-later-nested-alias-and-private-scope', inp, root)
        for declaration in ['fn outer::ok(){}', 'fn outer(){}',
                            'fn outerish::bad(){}', 'fn other::bad(){}',
                            'fn outer:bad(){}', 'fn outer:::bad(){}']:
            write(d, 'libs/outer/mod.kru', declaration + '\n// self::x a.b()\n')
            write(d, 'main.kru', 'use outer;\n')
            check('declaration-' + declaration, inp, root)
        # Root final symlinks remain forbidden; ancestor symlinks are permitted
        # for the user-selected source. Imported path components are protected.
        write(d, 'main.kru', 'use p;\n')
        alias = t / 'project-alias'
        alias.symlink_to(d, target_is_directory=True)
        check('root-symlinked-ancestor', alias / 'main.kru', root)
        final = d / 'linked.kru'
        final.symlink_to(inp)
        check('root-final-symlink', final, root, (3, b''), False)
        (d / 'libs/link').symlink_to('outer', target_is_directory=True)
        write(d, 'main.kru', 'use link::sub;\n')
        check('import-intermediate-symlink', inp, root)
        write(d, 'main.kru', 'use p;\n')
        # Conventional project/src layout must choose the parent libs root.
        src = write(d, 'src/main.kru', 'use p;\n')
        write(d, 'src/libs/p.kru', 'fn wrong(){}\n')
        check('src-layout-parent-libs-precedence', src, root)
        # Invalid trailing bytes and all whitespace variants of a malformed
        # import must fail before stdout publication, even after a valid use.
        for token in ['p:', 'p::', 'p:::f', 'p::::f', 'p as', 'p as q x',
                      'p as q;;', 'p; /comment', 'p; fn x(){}', '1p', 'p::1x']:
            write(d, 'main.kru', 'use p;\nuse ' + token + ';\n')
            check('malformed-' + token, inp, root)
        # Documented tightenings: NUL and unsafe competing candidates fail.
        write(d, 'main.kru', b'fn f(){}\0')
        check('documented-root-nul-rejection', inp, root, (2, b''), False)
        write(d, 'libs/outer/mod.kru', 'fn f(){}\n')
        (d / 'libs/outer/lib.kru').mkdir()
        write(d, 'main.kru', 'use outer;\n')
        check('documented-nonregular-competing-root-rejection', inp, root,
              (3, b''), False)
        # Two deterministic mutation probes stop at the actual source read,
        # after its pre-read fstat, rather than relying on scheduler chance.
        write(d, 'main.kru', 'use p;\n')
        changed, rc, output = mutate_at_source_read(
            inp, root, d / 'libs/p.kru', b'fn g(){}\n')
        record('deterministic-import-inplace-mutation', changed and
               rc == 3 and output == b'', changed_at_read_entry=changed,
               native=summary((rc, output)))
        write(d, 'main.kru', 'fn main(){}\n')
        changed, rc, output = mutate_at_source_read(
            inp, root, inp, b'fn other(){}\n')
        record('deterministic-root-inplace-mutation', changed and
               rc == 3 and output == b'', changed_at_read_entry=changed,
               native=summary((rc, output)))
        # Prove direct syscall-only execution independently of source claims.
        spec = importlib.util.spec_from_file_location(
            'review_exec_watch', R / 'tests/r165/exec_watch.py')
        watch = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(watch)
        write(d, 'main.kru', 'use p as q;\nq();\n')
        p, events = watch.run([H, root, inp], t / 'exec-events.json',
                              roots=(R,), env={'PATH': '/nonexistent'})
        record('actual-exec-import-path', p.returncode == 0 and
               events['denied'] == 0 and len(events['execs']) == 1,
               observer=events, native=summary((p.returncode, p.stdout)))
        # Scratch is a transient representation, not published output. Here
        # three early aliases expand above 16 MiB then a later alias shrinks
        # the line. Both source and final flattened output are below 16 MiB.
        long = 'z' * 240
        write(d, f'libs/{long}.kru', 'fn f(){}\n')
        write(d, 'libs/a.kru', 'fn f(){}\n')
        imports = f'use {long} as x;\nuse a as {long};\n'.encode()
        line = b' ' * (CAP - 600 - 21) + b'x::f();' * 3 + b'\n'
        write(d, 'main.kru', imports + line)
        got = native(inp, root)
        expected = (b'fn ' + long.encode() + b'::f(){}\nfn a::f(){}\n' +
                    line.replace(b'x::f();', b'a::f();'))
        # The exact same cascade is checked against the frozen oracle at a
        # smaller scale; do not spend a minute on Bash's large-line read loop.
        write(d, 'small.kru', imports + b'x::f();' * 3 + b'\n')
        small = oracle(d / 'small.kru', root, d / 'oracle.out')
        small_expected = (b'fn ' + long.encode() + b'::f(){}\nfn a::f(){}\n' +
                          b'a::f();' * 3 + b'\n')
        record('transient-alias-expansion-cap', got == (0, expected) and
               small == (0, small_expected), native=summary(got),
               expected=summary((0, expected)), input_bytes=len(imports+line),
               transient_line_bytes=len(line) + 3 * (len(long)-1),
               small_oracle=summary(small),
               small_oracle_exact=small == (0, small_expected))


if __name__ == '__main__':
    run()
    result = dict(status='PASS' if all(x['passed'] for x in RESULTS) else 'FAIL',
                  checks=len(RESULTS), failures=sum(not x['passed'] for x in RESULTS),
                  results=RESULTS)
    (DEST / 'results.json').write_text(json.dumps(result, indent=2) + '\n')
    print(json.dumps({k: result[k] for k in ['status', 'checks', 'failures']}))
    for row in RESULTS:
        if not row['passed']:
            print(json.dumps(row))
