"""Run a fixed Dart entry point in a disposable, offline, mount-limited sandbox."""

import argparse
import ctypes as c
import errno
import os
import subprocess
import tempfile
from pathlib import Path


class Comparison(c.Structure):
    _fields_ = [
        ("arg", c.c_uint),
        ("op", c.c_int),
        ("mask", c.c_uint64),
        ("value", c.c_uint64),
    ]


def sandbox_filter(out):
    lib = c.CDLL("libseccomp.so.2", use_errno=True)
    lib.seccomp_init.argtypes = [c.c_uint32]
    lib.seccomp_init.restype = c.c_void_p
    lib.seccomp_syscall_resolve_name.argtypes = [c.c_char_p]
    lib.seccomp_rule_add_array.argtypes = [
        c.c_void_p, c.c_uint32, c.c_int, c.c_uint, c.POINTER(Comparison)
    ]
    lib.seccomp_export_bpf.argtypes = [c.c_void_p, c.c_int]
    lib.seccomp_release.argtypes = [c.c_void_p]
    ctx = lib.seccomp_init(0x7FFF0000)  # SCMP_ACT_ALLOW
    if not ctx:
        raise RuntimeError("Could not construct seccomp filter")
    try:
        def deny(name, error=errno.EPERM, arg=None):
            number = lib.seccomp_syscall_resolve_name(name.encode())
            if number < 0 or lib.seccomp_rule_add_array(
                ctx, 0x00050000 | error, number,
                int(arg is not None), c.byref(arg) if arg is not None else None,
            ) != 0:
                raise RuntimeError(f"Could not restrict {name}")

        # The Dart VM needs threads. Disallow new processes; allowing glibc's
        # clone fallback preserves threads under an older clone ABI.
        for name in ("fork", "vfork"):
            deny(name)
        deny("clone3", errno.ENOSYS)
        deny("clone", arg=Comparison(0, 7, 0x10000, 0))  # MASKED_EQ, CLONE_THREAD
        # Even localhost and UNIX sockets are unnecessary for this task.
        for name in ("connect", "bind", "listen", "accept", "accept4"):
            deny(name)
        if lib.seccomp_export_bpf(ctx, out.fileno()) != 0:
            raise RuntimeError("Could not export seccomp filter")
        out.seek(0)
    finally:
        lib.seccomp_release(ctx)


CANARY = """
import 'dart:io';

Future<void> main() async {
  if (File('/task/TASK.md').existsSync() == false ||
      File('/task/../holdout.txt').existsSync() ||
      Directory('/home').existsSync() ||
      File('/bin/sh').existsSync()) {
    throw StateError('Unexpected mounts');
  }
  try {
    await Process.run('/sdk/bin/dart', ['--version']);
    throw StateError('Child process was launched');
  } on ProcessException catch (error) {
    stdout.writeln('child process blocked: ${error.errorCode}');
  }
  try {
    await Socket.connect('127.0.0.1', 9,
        timeout: const Duration(seconds: 1));
    throw StateError('Socket connect succeeded');
  } on SocketException catch (error) {
    if (error.osError?.errorCode != 1) rethrow;
    stdout.writeln('socket connect denied by policy');
  }
}
"""


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--store", required=True, type=Path)
    parser.add_argument("--arm", required=True, choices=("A", "B"))
    parser.add_argument("--sdk", required=True, type=Path)
    parser.add_argument("--canary", action="store_true")
    args = parser.parse_args()
    store = args.store.resolve(strict=True)
    source = (store / f"arm-{args.arm}").resolve(strict=True)
    if source.parent != store:
        raise RuntimeError("Arm root must be inside experiment storage")
    sdk = args.sdk.resolve(strict=True)

    with tempfile.TemporaryDirectory(prefix="dart-guard.", dir=store) as work:
        runner = Path(work) / "canary.dart"
        runner.write_text(CANARY, encoding="utf-8")
        with tempfile.TemporaryFile(dir=store) as rules:
            sandbox_filter(rules)
            cmd = [
                "bwrap", "--unshare-all", "--die-with-parent", "--clearenv",
                "--setenv", "HOME", "/tmp", "--dev", "/dev", "--proc", "/proc",
                "--tmpfs", "/tmp",
                "--ro-bind", "/usr/lib64", "/usr/lib64",
                "--symlink", "usr/lib64", "/lib64",
                "--ro-bind", str(sdk), "/sdk",
                "--ro-bind", str(source), "/task",
                "--ro-bind", str(runner), "/control/canary.dart",
                "--chdir", "/task", "--seccomp", str(rules.fileno()),
                "/sdk/bin/dart",
                "/control/canary.dart" if args.canary else "/task/test/public_smoke.dart",
            ]
            subprocess.run(cmd, pass_fds=(rules.fileno(),), check=True, timeout=60)


if __name__ == "__main__":
    main()
