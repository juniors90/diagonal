#!/usr/bin/env python3
"""Supervised launcher of the GAP Jupyter kernel.

Why this launcher exists
------------------------
A GAP kernel is a tree of two processes. The process started by Jupyter serves the heartbeat
and the control channels, and a forked child serves the shell, iopub and stdin channels.
Jupyter tracks only the first process. When the kernel is restarted, the new kernel is bound
to the very same ports as the old one, so any leftover of the old child, or a child that dies
half-way, makes the new kernel fail with "ZmqBind: Address already in use". The kernel is then
left half dead: the heartbeat is answered, but the shell never is, and the notebook shows
endless "Nudge" and "Timeout waiting for kernel_info_reply" messages.

This launcher is the process that is tracked by Jupyter. For that reason

* the kernel ports are freed when they are still held by leftovers of an earlier GAP kernel
  (other holders are waited for),
* GAP is started, and the start is retried when the child dies during the start-up,
* the whole process tree is ended as soon as the kernel stops, is terminated, or is half dead,
  so that no child can outlive its parent.

The launcher relies on /proc (Linux), which is the platform of the Docker image. On other
platforms GAP is simply started and waited for.

Usage: gapkernel.py [options] CONNECTION_FILE
"""

import argparse
import json
import os
import shutil
import signal
import socket
import subprocess
import sys
import time

PORT_NAMES = ("shell_port", "iopub_port", "stdin_port", "control_port", "hb_port")
GAP_PROGRAM = 'LoadPackage("JupyterKernel");\nJUPYTER_KernelStart_GAP("%s");\nQUIT_GAP(0);\n'
LISTEN_STATE = "0A"
RETRY = object()


def log(message):
    """A diagnostic line is written to stderr, which Jupyter shows in the server log."""
    print("gapkernel: " + message, file=sys.stderr, flush=True)


# ---------------------------------------------------------------------------------------
# Connection file, sockets and processes
# ---------------------------------------------------------------------------------------


def read_connection(path):
    """The address and the five ports of the kernel are read from the connection file."""
    with open(path, encoding="utf-8") as handle:
        info = json.load(handle)
    return info.get("ip", "127.0.0.1"), [int(info[name]) for name in PORT_NAMES]


def socket_table():
    """The IPv4 and IPv6 TCP sockets are listed as (local port, state, inode)."""
    rows = []
    for name in ("tcp", "tcp6"):
        try:
            with open("/proc/net/" + name, encoding="ascii") as handle:
                lines = handle.read().splitlines()[1:]
        except OSError:
            continue
        for line in lines:
            fields = line.split()
            rows.append((int(fields[1].rsplit(":", 1)[1], 16), fields[3], int(fields[9])))
    return rows


def listening_ports():
    """The set of the local ports that are in the LISTEN state is returned."""
    return {port for port, state, _ in socket_table() if state == LISTEN_STATE}


def port_is_free(ip, port):
    """A port is free when it can be bound the way ZeroMQ binds it (SO_REUSEADDR)."""
    sock = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
    try:
        sock.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
        sock.bind((ip, port))
        return True
    except OSError:
        return False
    finally:
        sock.close()


def process_table():
    """Every process is listed as {pid: (ppid, pgid, state)}."""
    table = {}
    for entry in os.listdir("/proc"):
        if not entry.isdigit():
            continue
        try:
            with open("/proc/%s/stat" % entry, encoding="ascii", errors="replace") as handle:
                fields = handle.read().rsplit(")", 1)[1].split()
        except (OSError, IndexError):
            continue
        table[int(entry)] = (int(fields[1]), int(fields[2]), fields[0])
    return table


def is_alive(pid, table):
    """A process is alive when it exists and is neither a zombie nor dead."""
    return pid in table and table[pid][2] not in ("Z", "X")


def descendants(root, table):
    """All the descendants of a process are collected from the process table."""
    children = {}
    for pid, (ppid, _, _) in table.items():
        children.setdefault(ppid, []).append(pid)
    found, pending = set(), [root]
    while pending:
        for pid in children.get(pending.pop(), []):
            if pid not in found:
                found.add(pid)
                pending.append(pid)
    return found


def command_line(pid):
    """The command line of a process is returned as a list (empty when unreadable)."""
    try:
        with open("/proc/%d/cmdline" % pid, "rb") as handle:
            return [part.decode(errors="replace") for part in handle.read().split(b"\0") if part]
    except OSError:
        return []


def is_gap_process(pid, gap):
    """A process is a GAP process when the GAP executable is its program or its script."""
    real = os.path.realpath(gap)
    return any(arg == gap or os.path.realpath(arg) == real for arg in command_line(pid)[:2])


def holders(port):
    """The processes that hold a socket bound to the given local port are found."""
    inodes = {"socket:[%d]" % inode for local, _, inode in socket_table() if local == port and inode}
    found = set()
    if not inodes:
        return found
    for entry in os.listdir("/proc"):
        if not entry.isdigit():
            continue
        try:
            for descriptor in os.listdir("/proc/%s/fd" % entry):
                if os.readlink("/proc/%s/fd/%s" % (entry, descriptor)) in inodes:
                    found.add(int(entry))
                    break
        except OSError:
            continue
    return found


def kill_pid(pid):
    """A process is killed; a process that is already gone is not an error."""
    try:
        os.kill(pid, signal.SIGKILL)
    except OSError:
        pass


def kill_family(root, seen, root_alive):
    """The process tree of the kernel is killed, orphans included.

    The pids that were observed while the kernel was running are used, because the children
    of a dead parent are not descendants any more. When the launcher leads its process group
    (as it does under Jupyter, which starts every kernel in a new session), the members of
    that group are killed as well.
    """
    table = process_table()
    targets = set(seen) | descendants(root, table)
    if os.getpgrp() == os.getpid():
        targets |= {pid for pid, (_, pgid, _) in table.items() if pgid == os.getpgrp()}
    targets.discard(os.getpid())
    if root_alive:
        targets.add(root)
    for pid in targets:
        kill_pid(pid)


# ---------------------------------------------------------------------------------------
# Ports
# ---------------------------------------------------------------------------------------


def reclaim_ports(ip, ports, gap, timeout, kill_after):
    """The kernel ports are waited for; leftovers of earlier GAP kernels are killed.

    Grace time is given first (the old kernel may be shutting down by itself). Holders that
    are not GAP processes are never killed, they are only waited for. False is returned
    when some port is still busy after the timeout.
    """
    started = time.monotonic()
    announced = set()
    while True:
        busy = [port for port in ports if not port_is_free(ip, port)]
        if not busy:
            return True
        elapsed = time.monotonic() - started
        for port in busy:
            for pid in sorted(holders(port) - {os.getpid()}):
                if is_gap_process(pid, gap):
                    if elapsed >= kill_after:
                        log("port %d is held by a leftover GAP process (pid %d); it is killed" % (port, pid))
                        kill_pid(pid)
                elif (port, pid) not in announced:
                    announced.add((port, pid))
                    log("port %d is held by pid %d (%s); it is waited for"
                        % (port, pid, " ".join(command_line(pid))[:80] or "unknown"))
        if elapsed >= timeout:
            log("ports still busy after %.0f s: %s" % (timeout, busy))
            return False
        time.sleep(0.2)


# ---------------------------------------------------------------------------------------
# Supervision
# ---------------------------------------------------------------------------------------


def start_gap(gap, connection_file):
    """GAP is started and the kernel start-up program is sent to its standard input."""
    escaped = connection_file.replace("\\", "\\\\").replace('"', '\\"')
    proc = subprocess.Popen([gap, "-q", "-T", "--alwaystrace"], stdin=subprocess.PIPE)
    proc.stdin.write((GAP_PROGRAM % escaped).encode())
    proc.stdin.close()
    return proc


def supervise(gap, connection_file, ports, startup_timeout):
    """GAP is started and watched. The exit code is returned, or RETRY after a failed start-up.

    The kernel is ready when its five ports are listening. An exit with status 0 before that
    is a deliberate stop when the parent had already bound the heartbeat and control ports
    (a shutdown request is processed only after that); otherwise it is a failed start-up.
    """
    proc = start_gap(gap, connection_file)
    started = time.monotonic()
    parent_ports = {ports[PORT_NAMES.index("control_port")], ports[PORT_NAMES.index("hb_port")]}
    seen, child, healthy, parent_ready = set(), None, False, False
    try:
        while True:
            code = proc.poll()
            table = process_table()
            seen |= descendants(proc.pid, table)
            if child is None:
                kids = sorted(pid for pid, (ppid, _, _) in table.items() if ppid == proc.pid)
                child = kids[0] if kids else None
            if code is not None:
                kill_family(proc.pid, seen, root_alive=False)
                if healthy or (code == 0 and parent_ready):
                    return code if code >= 0 else 1
                log("GAP ended (status %s) before the kernel was ready" % code)
                return RETRY
            if child is not None and not is_alive(child, table):
                kill_family(proc.pid, seen, root_alive=True)
                proc.wait()
                if healthy:
                    log("the kernel child process died; the kernel is ended")
                    return 1
                log("the kernel child process died during the start-up")
                return RETRY
            if not healthy:
                listening = listening_ports()
                parent_ready = parent_ready or parent_ports <= listening
                if child is not None and set(ports) <= listening:
                    healthy = True
                    log("kernel ready (child pid %d)" % child)
            if not healthy and time.monotonic() - started > startup_timeout:
                log("the kernel was not ready after %.0f s" % startup_timeout)
                kill_family(proc.pid, seen, root_alive=True)
                proc.wait()
                return RETRY
            time.sleep(1.0 if healthy else 0.1)
    finally:
        if proc.poll() is None:
            kill_family(proc.pid, seen, root_alive=True)
            proc.wait()


def install_signal_handlers():
    """Termination signals end the launcher cleanly; SIGINT is ignored.

    Handlers (unlike SIG_IGN) are reset on exec, so GAP keeps the default dispositions.
    """

    def terminate(signum, _frame):
        raise SystemExit(128 + signum)

    signal.signal(signal.SIGTERM, terminate)
    signal.signal(signal.SIGHUP, terminate)
    signal.signal(signal.SIGINT, lambda *_: None)


def parse_arguments(argv):
    parser = argparse.ArgumentParser(description="Supervised launcher of the GAP Jupyter kernel.")
    parser.add_argument("connection_file", help="the Jupyter connection file of the kernel")
    parser.add_argument("--gap", help="GAP executable (default: $JUPYTER_GAP_EXECUTABLE, $GAP or gap)")
    parser.add_argument("--attempts", type=int, default=3, help="start-up attempts (default: 3)")
    parser.add_argument("--port-timeout", type=float, default=30.0,
                        help="seconds to wait for busy ports (default: 30)")
    parser.add_argument("--kill-after", type=float, default=2.0,
                        help="seconds before leftover GAP processes are killed (default: 2)")
    parser.add_argument("--startup-timeout", type=float, default=120.0,
                        help="seconds until the kernel must be ready (default: 120)")
    return parser.parse_args(argv)


def main(argv=None):
    args = parse_arguments(sys.argv[1:] if argv is None else argv)
    gap = args.gap or os.environ.get("JUPYTER_GAP_EXECUTABLE") or os.environ.get("GAP") \
        or shutil.which("gap") or "gap"
    print("GAP Jupyter Kernel Starting using %s" % gap, flush=True)
    install_signal_handlers()
    if not os.path.isdir("/proc/self"):
        proc = start_gap(gap, args.connection_file)
        return proc.wait()
    ip, ports = read_connection(args.connection_file)
    for attempt in range(1, args.attempts + 1):
        if not reclaim_ports(ip, ports, gap, args.port_timeout, args.kill_after):
            log("the start is attempted anyway")
        outcome = supervise(gap, args.connection_file, ports, args.startup_timeout)
        if outcome is not RETRY:
            return outcome
        log("start-up attempt %d of %d failed" % (attempt, args.attempts))
        if attempt < args.attempts:
            time.sleep(1.0)
    log("the kernel could not be started")
    return 1


if __name__ == "__main__":
    sys.exit(main())
