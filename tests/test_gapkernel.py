"""Tests of the supervised launcher of the GAP Jupyter kernel (scripts/docker/gapkernel.py).

The launcher is exercised against a stand-in for GAP (a parent and a child process that bind
the five kernel ports, like the real kernel does), so that every failure mode is injected
without GAP. The end-to-end tests use the real kernel and are skipped outside of the Docker
image, where the kernel is registered with the launcher.
"""

import importlib.util
import json
import os
import signal
import socket
import subprocess
import sys
import tempfile
import time
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LAUNCHER = os.path.join(ROOT, "scripts", "docker", "gapkernel.py")

spec = importlib.util.spec_from_file_location("gapkernel", LAUNCHER)
gapkernel = importlib.util.module_from_spec(spec)
spec.loader.exec_module(gapkernel)

LINUX = os.path.isdir("/proc/self")

FAKE_GAP = r'''#!/usr/bin/env python3
"""Stand-in for GAP: a parent and a child process that bind the kernel ports."""
import json
import os
import re
import signal
import socket
import sys
import time

program = sys.stdin.read()
connection_file = re.search(r'JUPYTER_KernelStart_GAP\("(.*)"\)', program).group(1)
info = json.load(open(connection_file))
mode = os.environ.get("FAKE_GAP_MODE", "ok")
fails = int(os.environ.get("FAKE_GAP_FAILS", "0"))
state = os.path.dirname(connection_file)


def listen(*names):
    sockets = []
    for name in names:
        sock = socket.socket()
        sock.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
        sock.bind(("127.0.0.1", info[name]))
        sock.listen(5)
        sockets.append(sock)
    return sockets


def note(name, value=None):
    with open(os.path.join(state, name), "a") as handle:
        handle.write("%d\n" % (os.getpid() if value is None else value))


launches = os.path.join(state, "launches")
count = len(open(launches).read().split()) if os.path.exists(launches) else 0
note("launches")
child_ports = ("iopub_port", "shell_port", "stdin_port")

if mode == "holder":
    held = listen(*child_ports)
    note("holder.pid")
    while True:
        time.sleep(0.1)

pid = os.fork()
if pid == 0:
    if mode == "fail-first" and count < fails:
        os._exit(1)
    if mode == "slow-child":
        time.sleep(5)
    held = listen(*child_ports)
    note("child.pid")
    while True:
        time.sleep(0.1)

held = listen("hb_port", "control_port")
note("parent.pid")
started = time.time()
while True:
    if os.path.exists(os.path.join(state, "shutdown")):
        os.kill(pid, signal.SIGQUIT)
        os.waitpid(pid, 0)
        sys.exit(0)
    if mode == "parent-dies" and time.time() - started > 1.5:
        os._exit(9)
    time.sleep(0.05)
'''


def free_ports(count):
    sockets = [socket.socket() for _ in range(count)]
    try:
        for sock in sockets:
            sock.bind(("127.0.0.1", 0))
        return [sock.getsockname()[1] for sock in sockets]
    finally:
        for sock in sockets:
            sock.close()


def is_listening(port):
    try:
        socket.create_connection(("127.0.0.1", port), timeout=0.5).close()
        return True
    except OSError:
        return False


@unittest.skipUnless(LINUX, "the launcher supervises processes through /proc (Linux)")
class LauncherTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.dir = self.tmp.name
        self.gap = os.path.join(self.dir, "fake_gap")
        with open(self.gap, "w") as handle:
            handle.write(FAKE_GAP)
        os.chmod(self.gap, 0o755)
        self.ports = free_ports(5)
        self.connection = os.path.join(self.dir, "kernel.json")
        names = gapkernel.PORT_NAMES
        info = {"ip": "127.0.0.1", "transport": "tcp"}
        info.update(dict(zip(names, self.ports)))
        with open(self.connection, "w") as handle:
            json.dump(info, handle)
        self.processes = []
        self.addCleanup(self.kill_everything)

    # -- helpers -------------------------------------------------------------------------

    def launch(self, *extra, mode="ok", **env):
        environment = dict(os.environ, FAKE_GAP_MODE=mode, **env)
        self.errors = open(os.path.join(self.dir, "launcher.err"), "w")
        self.addCleanup(self.errors.close)
        proc = subprocess.Popen([sys.executable, LAUNCHER, self.connection, "--gap", self.gap, *extra],
                                env=environment, start_new_session=True,
                                stdout=subprocess.DEVNULL, stderr=self.errors)
        self.processes.append(proc)
        return proc

    def pids(self, name):
        path = os.path.join(self.dir, name)
        if not os.path.exists(path):
            return []
        with open(path) as handle:
            return [int(line) for line in handle.read().split()]

    def alive(self, pid):
        return gapkernel.is_alive(pid, gapkernel.process_table())

    def wait_for(self, condition, timeout=20.0):
        deadline = time.monotonic() + timeout
        while time.monotonic() < deadline:
            if condition():
                return True
            time.sleep(0.1)
        return False

    def wait_ready(self, timeout=20.0):
        return self.wait_for(lambda: all(is_listening(port) for port in self.ports), timeout)

    def log_text(self):
        self.errors.flush()
        with open(os.path.join(self.dir, "launcher.err")) as handle:
            return handle.read()

    def kill_everything(self):
        for proc in self.processes:
            try:
                os.killpg(proc.pid, signal.SIGKILL)
            except OSError:
                pass
            proc.wait()
        for name in ("parent.pid", "child.pid", "holder.pid"):
            for pid in self.pids(name):
                gapkernel.kill_pid(pid)

    # -- tests ---------------------------------------------------------------------------

    def test_start_and_clean_shutdown(self):
        proc = self.launch()
        self.assertTrue(self.wait_ready(), self.log_text())
        self.assertTrue(self.wait_for(lambda: "kernel ready" in self.log_text()), self.log_text())
        parent, child = self.pids("parent.pid")[0], self.pids("child.pid")[0]
        open(os.path.join(self.dir, "shutdown"), "w").close()
        self.assertEqual(proc.wait(timeout=15), 0, self.log_text())
        self.assertTrue(self.wait_for(lambda: not self.alive(parent) and not self.alive(child)))

    def test_sigterm_ends_the_whole_tree(self):
        proc = self.launch()
        self.assertTrue(self.wait_ready(), self.log_text())
        parent, child = self.pids("parent.pid")[0], self.pids("child.pid")[0]
        proc.terminate()
        self.assertEqual(proc.wait(timeout=15), 128 + signal.SIGTERM)
        self.assertTrue(self.wait_for(lambda: not self.alive(parent) and not self.alive(child)),
                        "a GAP process survived the launcher")

    def test_orphaned_child_does_not_outlive_its_parent(self):
        proc = self.launch(mode="parent-dies")
        self.assertEqual(proc.wait(timeout=20), 9, self.log_text())
        child = self.pids("child.pid")[0]
        self.assertTrue(self.wait_for(lambda: not self.alive(child)), "the child was left orphaned")
        self.assertTrue(all(gapkernel.port_is_free("127.0.0.1", port) for port in self.ports))

    def test_start_is_retried_when_the_child_dies(self):
        proc = self.launch("--attempts", "3", mode="fail-first", FAKE_GAP_FAILS="2")
        self.assertTrue(self.wait_ready(30), self.log_text())
        self.assertEqual(len(self.pids("launches")), 3)
        self.assertIsNone(proc.poll())
        self.assertEqual(self.log_text().count("child process died during the start-up"), 2)

    def test_shutdown_before_the_child_is_ready_is_not_retried(self):
        """A parent that stops with status 0 after binding its ports ends the launcher as well."""
        proc = self.launch("--attempts", "3", mode="slow-child")
        self.assertTrue(self.wait_for(lambda: is_listening(self.ports[3]) and is_listening(self.ports[4])))
        time.sleep(0.6)
        open(os.path.join(self.dir, "shutdown"), "w").close()
        self.assertEqual(proc.wait(timeout=20), 0, self.log_text())
        self.assertEqual(len(self.pids("launches")), 1, self.log_text())

    def test_start_gives_up_after_the_attempts(self):
        proc = self.launch("--attempts", "2", mode="fail-first", FAKE_GAP_FAILS="5")
        self.assertEqual(proc.wait(timeout=30), 1, self.log_text())
        self.assertEqual(len(self.pids("launches")), 2)
        for pid in self.pids("parent.pid"):
            self.assertFalse(self.alive(pid), "a half-dead GAP parent was left behind")

    def test_leftover_gap_process_is_reclaimed(self):
        holder = subprocess.Popen([self.gap], stdin=subprocess.PIPE, start_new_session=True,
                                  env=dict(os.environ, FAKE_GAP_MODE="holder"))
        self.processes.append(holder)
        holder.stdin.write(('JUPYTER_KernelStart_GAP("%s");\n' % self.connection).encode())
        holder.stdin.close()
        self.assertTrue(self.wait_for(lambda: is_listening(self.ports[1])), "the holder did not start")
        proc = self.launch("--kill-after", "0.5")
        self.assertTrue(self.wait_ready(30), self.log_text())
        self.assertIsNone(proc.poll())
        self.assertIn("leftover GAP process", self.log_text())
        self.assertTrue(self.wait_for(lambda: not self.alive(self.pids("holder.pid")[0])))

    def test_foreign_holder_is_waited_for_and_never_killed(self):
        foreign = socket.socket()
        foreign.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
        foreign.bind(("127.0.0.1", self.ports[1]))
        foreign.listen(5)
        self.addCleanup(foreign.close)
        proc = self.launch("--kill-after", "0.3")
        time.sleep(1.5)
        self.assertIsNone(proc.poll(), "the launcher gave up while a foreign process held a port")
        self.assertEqual(self.pids("launches"), [], "GAP was started while the port was busy")
        foreign.close()
        self.assertTrue(self.wait_ready(30), self.log_text())
        self.assertIn("it is waited for", self.log_text())

    def test_reclaim_reports_a_port_that_stays_busy(self):
        foreign = socket.socket()
        foreign.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
        foreign.bind(("127.0.0.1", self.ports[0]))
        foreign.listen(5)
        self.addCleanup(foreign.close)
        self.assertFalse(gapkernel.reclaim_ports("127.0.0.1", self.ports, self.gap, 0.6, 0.2))
        foreign.close()
        self.assertTrue(gapkernel.reclaim_ports("127.0.0.1", self.ports, self.gap, 0.6, 0.2))

    def test_connection_file_is_parsed(self):
        ip, ports = gapkernel.read_connection(self.connection)
        self.assertEqual((ip, ports), ("127.0.0.1", self.ports))


# ---------------------------------------------------------------------------------------
# End-to-end tests with the real kernel (Docker image only)
# ---------------------------------------------------------------------------------------


def real_kernel_argv():
    """The argv of the "gapcito" kernel when it is registered with the launcher, else None."""
    try:
        from jupyter_client.kernelspec import KernelSpecManager
        argv = KernelSpecManager().get_kernel_spec("gapcito").argv
    except Exception:
        return None
    return argv if any(arg.endswith("gapkernel.py") for arg in argv) else None


@unittest.skipUnless(LINUX and real_kernel_argv(),
                     "the gapcito kernel is registered with the launcher by the Docker image only")
class RealKernelTest(unittest.TestCase):
    def ready(self, client):
        client.wait_for_ready(timeout=90)
        client.execute("1+1;")
        reply = client.get_shell_msg(timeout=60)
        return reply["content"]["status"] == "ok"

    def test_kernel_survives_repeated_restarts(self):
        from jupyter_client.manager import KernelManager
        manager = KernelManager(kernel_name="gapcito")
        manager.start_kernel()
        self.addCleanup(manager.shutdown_kernel, now=True)
        for _ in range(4):
            client = manager.client()
            client.start_channels()
            try:
                self.assertTrue(self.ready(client))
            finally:
                client.stop_channels()
            manager.restart_kernel(now=False)

    def test_kernel_reclaims_ports_held_by_leftovers_of_a_killed_kernel(self):
        from jupyter_client.blocking import BlockingKernelClient
        from jupyter_client.connect import write_connection_file
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        connection = os.path.join(tmp.name, "kernel.json")
        write_connection_file(connection, ip="127.0.0.1", transport="tcp")
        _, ports = gapkernel.read_connection(connection)
        argv = [arg.replace("{connection_file}", connection) for arg in real_kernel_argv()]

        def start():
            proc = subprocess.Popen(argv, start_new_session=True,
                                    stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            self.addCleanup(self.kill_group, proc)
            return proc

        first = start()
        deadline = time.monotonic() + 90
        while not set(ports) <= gapkernel.listening_ports():
            self.assertLess(time.monotonic(), deadline, "the first kernel did not start")
            time.sleep(0.2)
        first.kill()  # Only the launcher dies: the GAP processes are left behind as orphans.
        first.wait()
        time.sleep(0.5)
        self.assertTrue(set(ports) & gapkernel.listening_ports(), "the fault was not injected")

        start()
        client = BlockingKernelClient(connection_file=connection)
        client.load_connection_file()
        client.start_channels()
        self.addCleanup(client.stop_channels)
        self.assertTrue(self.ready(client))

    @staticmethod
    def kill_group(proc):
        try:
            os.killpg(proc.pid, signal.SIGKILL)
        except OSError:
            pass
        proc.wait()


if __name__ == "__main__":
    unittest.main()
