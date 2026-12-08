#!/usr/bin/env python3
"""Host unittest for scripts/deploy_demo.sh (DEMO-02, D-11). Nothing here reaches a network.

ssh and the final check are replaced through DEPLOY_SSH and DEPLOY_CHECK. The fake ssh is a fake server:
it runs the preflight, unpack and mount-check commands it receives with bash, with /opt and /proc rooted in a
temporary directory and with fake docker, ss and df, and answers demo_up.sh itself. A trap "ssh" and "curl"
on PATH records any call that would bypass the two replacements. Each test works on its own throwaway git
repository that holds a copy of the script.

Usage:
    python3 -I -m unittest discover -s scripts -p 'test_deploy_demo.py' -v
"""
import io
import json
import os
import re
import shutil
import subprocess
import sys
import tarfile
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SCRIPT = ROOT / "scripts" / "deploy_demo.sh"
ROOTS = "deploy/letsencrypt-staging-roots.pem"
HOST = "demo@example.invalid"
ADDRESS = "sco.azizcotrim.tech"
STAGING_CA = "https://acme-staging-v02.api.letsencrypt.org/directory"
PRODUCTION_CA = "https://acme-v02.api.letsencrypt.org/directory"
RELEASES = "/opt/basket-risk-board-releases"
LINK = "/opt/basket-risk-board"
SECRETS = "/opt/basket-risk-board-secrets"
PROJECT = "basket-risk-demo"

FAKE_SSH = r'''
import json, os, re, subprocess, sys

base = os.environ["FAKE_DIR"]


def load(name):
    with open(os.path.join(base, name), encoding="utf-8") as fh:
        return json.load(fh)


command = sys.argv[-1]
options = sys.argv[1:-1]
first = command.split("\n", 1)[0]
if "preflight" in first:
    kind = "preflight"
elif "unpack" in first:
    kind = "upload"
elif "demo_up.sh --server" in command:
    kind = "demo_up"
elif "mounted files" in first:
    kind = "mounts"
else:
    kind = "unknown"
data = b"" if sys.stdin.isatty() else sys.stdin.buffer.read()
with open(os.path.join(base, "calls.jsonl"), "a", encoding="utf-8") as fh:
    fh.write(json.dumps({"tool": "ssh", "kind": kind, "options": options, "command": command,
                         "stdin_bytes": len(data)}) + "\n")
server = load("server.json")
if kind == "unknown":
    sys.exit(99)
if server.get("exit", {}).get(kind):
    print("fake failure of " + kind, file=sys.stderr)
    sys.exit(server["exit"][kind])
if kind == "demo_up":
    release = re.match(r"cd (\S+) && ", command)
    with open(os.path.join(base, "release"), "w", encoding="utf-8") as fh:
        fh.write(release.group(1) if release else "")
    env = dict(re.findall(r"\b([A-Z_]+)=(\S+)", command))
    echo = server.get("demo_up_echo")
    if echo is None:
        echo = "DEMO-UP caddy ca=%s host=%s" % (env.get("DEMO_ACME_CA"), env.get("BASKETRISK_DEMO_ADDRESS"))
    print("DEMO-UP target container=basket-risk-demo-sco-1")
    if echo:
        print(echo)
    print("DEMO-UP-OK address=https://%s user=sam" % env.get("BASKETRISK_DEMO_ADDRESS"))
    # the demo is running from now on
    server["containers"] = server["after_demo_up"]
    with open(os.path.join(base, "server.json"), "w", encoding="utf-8") as fh:
        json.dump(server, fh)
    sys.exit(0)
sandbox = os.path.join(base, "server-root")
if kind == "upload":
    with open(os.path.join(base, "upload.tar"), "wb") as fh:
        fh.write(data)
script = command.replace("/opt", sandbox + "/opt")
script = script.replace("/proc/meminfo", sandbox + "/meminfo").replace("/etc/os-release", sandbox + "/os-release")
env = {"PATH": os.path.join(base, "server-bin"), "FAKE_DIR": base}
done = subprocess.run([BASH, "-c", script], input=data, env=env, capture_output=True, timeout=60)
sys.stdout.buffer.write(done.stdout)
sys.stderr.buffer.write(done.stderr)
sys.exit(done.returncode)
'''

FAKE_DOCKER = r'''
import json, os, sys

base = os.environ["FAKE_DIR"]
with open(os.path.join(base, "server.json"), encoding="utf-8") as fh:
    server = json.load(fh)
try:
    with open(os.path.join(base, "release"), encoding="utf-8") as fh:
        release = fh.read()
except OSError:
    release = ""
args = sys.argv[1:]
containers = server["containers"]


def value(flag):
    return args[args.index(flag) + 1]


def chosen(ids):
    # like docker: "stats" without ids reports every container
    return [c for c in containers if not ids or c["name"] in ids]


if args[:1] == ["version"]:
    if server["docker"] == "unreachable":
        sys.exit(1)
    print(server["docker"])
elif args[:2] == ["compose", "version"]:
    if not server["compose"]:
        sys.exit(1)
    print(server["compose"])
elif args[:1] == ["ps"] and "-q" in args:
    wanted = value("--filter").split("=", 2)
    assert wanted[:2] == ["label", "com.docker.compose.project"], wanted
    for c in containers:
        if c["project"] == wanted[2]:
            print(c["name"])
elif args[:1] == ["ps"]:
    port = int(value("--filter").split("=", 1)[1])
    fmt = value("--format")
    assert "com.docker.compose.project" in fmt and "com.docker.compose.service" in fmt, fmt
    for c in containers:
        if port in c.get("publish", []):
            print("%s|%s|%s" % (c["name"], c["project"], c["service"]))
elif args[:1] == ["stats"]:
    marker = value("--format").split(" ", 1)[0]
    for c in chosen(args[args.index("--format") + 2:]):
        tail = " 1.50%" if marker == "STATS" else " / 7.755GiB"
        print("%s %s %sMiB%s" % (marker, c["name"], c["mem_mib"], tail))
elif args[:1] == ["inspect"]:
    for c in chosen(args[args.index("--format") + 2:]):
        print("CONTAINER /%s" % c["name"])
        for source in c.get("mounts", []):
            print("MOUNT /%s %s" % (c["name"], source.replace("{RELEASE}", release)))
else:
    sys.exit("fake docker: unexpected " + " ".join(args))
'''

FAKE_CHECK = r'''
import json, os, sys

base = os.environ["FAKE_DIR"]
with open(os.path.join(base, "calls.jsonl"), "a", encoding="utf-8") as fh:
    fh.write(json.dumps({"tool": "check", "kind": "check", "args": sys.argv[1:], "cwd": os.getcwd()}) + "\n")
with open(os.path.join(base, "server.json"), encoding="utf-8") as fh:
    server = json.load(fh)
print("CHECK-DEMO page pass 200")
print(server["check_line"])
sys.exit(server["check_exit"])
'''

TRAP = '#!/bin/sh\necho "$0 $*" >>"$FAKE_DIR/trap"\nexit 97\n'


def container(name, project, service, publish=(), mem_mib=10, mounts=()):
    return {"name": name, "project": project, "service": service, "publish": list(publish),
            "mem_mib": mem_mib, "mounts": list(mounts)}


def demo_containers():
    """The four running containers of the demo, with the memory measured in 06-NOTES.md."""
    return [
        container("basket-risk-demo-caddy-1", PROJECT, "caddy", (80, 443), 14,
                  ["{RELEASE}/deploy/Caddyfile"]),
        container("basket-risk-demo-webgateway-1", PROJECT, "webgateway", (), 33,
                  ["{RELEASE}/build/demo/webgateway"]),
        container("basket-risk-demo-sco-1", PROJECT, "sco", (), 1213),
        container("basket-risk-demo-weather-mock-1", PROJECT, "weather-mock", (), 13,
                  ["{RELEASE}/data", "{RELEASE}/scripts/weather_mock.py"]),
    ]


class Deploy(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.tmp = Path(tmp.name)
        self.fake = self.tmp / "fake"
        self.sandbox = self.fake / "server-root"
        self.server_bin = self.fake / "server-bin"
        self.trap_bin = self.tmp / "trap-bin"
        for directory in (self.sandbox / "opt", self.server_bin, self.trap_bin):
            directory.mkdir(parents=True)
        bash = shutil.which("bash")
        self.tool(self.fake / "ssh.py", "BASH = %r\n" % bash + FAKE_SSH)
        self.tool(self.fake / "check.py", FAKE_CHECK)
        python = "#!%s -I\n" % sys.executable
        self.tool(self.server_bin / "docker", python + FAKE_DOCKER)
        for name in ("awk", "cat", "ln", "mkdir", "sed", "tar", "tr", "uname", "wc"):
            os.symlink(shutil.which(name), self.server_bin / name)
        for name in ("bash", "python3", "curl", "flock", "openssl"):
            self.tool(self.server_bin / name, "#!/bin/sh\nexit 0\n")
        for name in ("ssh", "scp", "curl"):
            self.tool(self.trap_bin / name, TRAP)
        (self.sandbox / "os-release").write_text('PRETTY_NAME="Ubuntu 24.04.2 LTS"\n')
        self.server = {
            "docker": "27.5.1", "compose": "2.32.4", "mem_total_mib": 7940, "mem_available_mib": 7200,
            "disk_mib": 90000, "containers": [], "after_demo_up": demo_containers(), "listeners": ["0.0.0.0:22"],
            "ss_exit": 0, "exit": {},
            "demo_up_echo": None, "check_exit": 0,
            "check_line": "CHECK-DEMO-OK base=https://%s checks=46 ca=file" % ADDRESS,
        }
        self.repo = self.tmp / "repo"
        self.make_repo()

    def tool(self, path: Path, text: str):
        path.write_text(text)
        path.chmod(0o755)

    # --- the repository ------------------------------------------------------------------------------

    def git(self, *args):
        env = dict(os.environ, GIT_CONFIG_GLOBAL="/dev/null", GIT_CONFIG_NOSYSTEM="1")
        return subprocess.run(["git", "-C", str(self.repo), "-c", "user.name=test",
                               "-c", "user.email=test@example.invalid", *args],
                              env=env, check=True, capture_output=True, text=True).stdout.strip()

    def make_repo(self):
        for name in ("compose.yaml", "compose.demo.yaml", "compose.demo-server.yaml", "deploy/Caddyfile",
                     "scripts/bootstrap.sh", "scripts/demo_up.sh", ROOTS, "release.txt"):
            path = self.repo / name
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text("first %s\n" % name)
        shutil.copy(SCRIPT, self.repo / "scripts" / "deploy_demo.sh")
        (self.repo / ".gitignore").write_text("build/\n")
        self.git("init", "-q")
        self.git("add", "-A")
        self.git("commit", "-q", "-m", "first")
        self.first = self.git("rev-parse", "HEAD")

    def second_commit(self):
        (self.repo / "release.txt").write_text("second\n")
        self.git("commit", "-q", "-am", "second")
        return self.git("rev-parse", "HEAD")

    # --- the server and the run ----------------------------------------------------------------------

    def running_demo(self, **changes):
        self.server.update(containers=demo_containers(), listeners=["0.0.0.0:22", "0.0.0.0:80", "[::]:80",
                                                                   "0.0.0.0:443", "[::]:443"])
        self.server.update(changes)

    def write_server(self):
        (self.fake / "server.json").write_text(json.dumps(self.server))
        (self.sandbox / "meminfo").write_text(
            "MemTotal:       %d kB\nMemFree:          1000 kB\nMemAvailable:   %d kB\n"
            % (self.server["mem_total_mib"] * 1024, self.server["mem_available_mib"] * 1024))
        self.tool(self.server_bin / "df",
                  "#!/bin/sh\necho 'Filesystem 1024-blocks Used Available Capacity Mounted'\n"
                  "echo '/dev/vda1 102400000 1 %d 1%% /'\n" % (self.server["disk_mib"] * 1024))
        listeners = "".join("echo 'LISTEN 0 4096 %s 0.0.0.0:*'\n" % a for a in self.server["listeners"])
        self.tool(self.server_bin / "ss", "#!/bin/sh\n%sexit %d\n" % (listeners, self.server["ss_exit"]))

    def run_script(self, action="deploy", *extra, ref="HEAD", approved="yes", host=HOST):
        self.write_server()
        for name in ("calls.jsonl", "release", "upload.tar"):
            (self.fake / name).unlink(missing_ok=True)
        env = {k: v for k, v in os.environ.items() if not k.startswith(("DEPLOY_", "GIT_", "BASKETRISK_", "DEMO_"))}
        env.update(PATH="%s:%s" % (self.trap_bin, env["PATH"]), FAKE_DIR=str(self.fake),
                   DEPLOY_SSH="%s -I %s" % (sys.executable, self.fake / "ssh.py"),
                   DEPLOY_CHECK="%s -I %s" % (sys.executable, self.fake / "check.py"),
                   GIT_CONFIG_GLOBAL="/dev/null", GIT_CONFIG_NOSYSTEM="1")
        if approved is not None:
            env["DEPLOY_APPROVED"] = approved
        result = subprocess.run(
            ["bash", str(self.repo / "scripts" / "deploy_demo.sh"), action, "--host", host, "--ref", ref, *extra],
            env=env, capture_output=True, text=True, timeout=120, stdin=subprocess.DEVNULL)
        self.assertFalse((self.fake / "trap").exists(), "a real ssh, scp or curl was called")
        return result

    def calls(self):
        log = self.fake / "calls.jsonl"
        return [json.loads(line) for line in log.read_text().splitlines()] if log.exists() else []

    def kinds(self):
        return [call["kind"] for call in self.calls()]

    def sent(self, kind):
        return next(call for call in self.calls() if call["kind"] == kind)

    def last(self, result):
        lines = result.stdout.strip().splitlines()
        return lines[-1] if lines else ""

    def lines(self, result, prefix):
        return [line for line in result.stdout.splitlines() if line.startswith(prefix)]

    def assert_ok(self, result):
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)

    def demo_up_line(self, sha, ca):
        return ("cd %s/%s && BASKETRISK_DEMO_ADDRESS=%s DEMO_ACME_CA=%s BASKETRISK_DEMO_SECRETS=%s "
                "bash scripts/demo_up.sh --server" % (RELEASES, sha, ADDRESS, ca, SECRETS))

    def assert_preflight_fails(self, result, pattern):
        self.assertEqual(result.returncode, 1, result.stdout + result.stderr)
        self.assertRegex(result.stdout, r"(?m)^PREFLIGHT-FAIL " + pattern)
        self.assertEqual(self.lines(result, "PREFLIGHT-OK"), [])


class Preflight(Deploy):
    def test_preflight_empty_server_passes(self):
        result = self.run_script("preflight")
        self.assert_ok(result)
        self.assertRegex(result.stdout, r"(?m)^PREFLIGHT-OK .*port80=free port443=free$")
        self.assertIn("Ubuntu 24.04.2 LTS", result.stdout)
        self.assertEqual(self.kinds(), ["preflight"])
        options = self.sent("preflight")["options"]
        self.assertIn("BatchMode=yes", options)
        self.assertIn("StrictHostKeyChecking=yes", options)
        self.assertEqual(options[-2:], ["--", HOST])

    def test_preflight_old_compose_fails(self):
        self.server["compose"] = "2.20.3"
        self.assert_preflight_fails(self.run_script("preflight"), r"compose 2\.20\.3 .*2\.24")

    def test_preflight_newer_major_compose_passes(self):
        self.server["compose"] = "v5.0.1"
        self.assert_ok(self.run_script("preflight"))

    def test_preflight_low_ram_fails(self):
        self.server.update(mem_total_mib=1900, mem_available_mib=1500)
        self.assert_preflight_fails(self.run_script("preflight"), r"ram ")

    def test_preflight_low_total_ram_fails(self):
        self.running_demo(mem_total_mib=2000, mem_available_mib=1900)
        self.assert_preflight_fails(self.run_script("preflight"), r"ram total ")

    def test_preflight_low_disk_fails(self):
        self.server["disk_mib"] = 9000
        self.assert_preflight_fails(self.run_script("preflight"), r"disk ")

    def test_preflight_missing_python_fails(self):
        (self.server_bin / "python3").unlink()
        self.assert_preflight_fails(self.run_script("preflight"), r"tool python3 missing")

    def test_preflight_docker_missing_fails(self):
        (self.server_bin / "docker").unlink()
        self.assert_preflight_fails(self.run_script("preflight"),
                                    r"docker missing \(install is a separate approved step\)")

    def test_preflight_unreadable_listeners_fail(self):
        self.server["ss_exit"] = 1
        self.assert_preflight_fails(self.run_script("preflight"), r"listeners ")

    def test_preflight_ssh_failure_fails(self):
        self.server["exit"] = {"preflight": 255}
        result = self.run_script("preflight")
        self.assertEqual(result.returncode, 1)
        self.assertRegex(self.last(result), r"^DEPLOY-FAIL preflight ssh exit 255")

    def test_preflight_demo_running_ok(self):
        self.running_demo()
        result = self.run_script("preflight")
        self.assert_ok(result)
        self.assertRegex(result.stdout, r"(?m)^PREFLIGHT-OK .*port80=demo port443=demo$")

    def test_preflight_demo_other_container_fails(self):
        self.server.update(containers=[container("web-1", "shop", "nginx", (443,))], listeners=["0.0.0.0:443"])
        self.assert_preflight_fails(self.run_script("preflight"), r"port 443 busy web-1 project=shop service=nginx")

    def test_preflight_demo_host_process_fails(self):
        self.server["listeners"] = ["0.0.0.0:22", "[::]:80"]
        self.assert_preflight_fails(self.run_script("preflight"), r"port 80 busy host process")

    def test_preflight_demo_name_without_labels_fails(self):
        self.server.update(containers=[container("basket-risk-demo-caddy-1", "other", "caddy", (80,))],
                           listeners=["0.0.0.0:80"])
        self.assert_preflight_fails(self.run_script("preflight"),
                                    r"port 80 busy basket-risk-demo-caddy-1 project=other service=caddy")

    def test_preflight_demo_other_service_fails(self):
        self.server.update(containers=[container("basket-risk-demo-webgateway-1", PROJECT, "webgateway", (80,))],
                           listeners=["0.0.0.0:80"])
        self.assert_preflight_fails(self.run_script("preflight"), r"port 80 busy basket-risk-demo-webgateway-1 ")

    def test_preflight_demo_ram_counts_demo(self):
        # below the minimum on its own, above it with the 1273 MiB of the demo containers
        self.running_demo(mem_available_mib=1500)
        self.assert_ok(self.run_script("preflight"))
        self.server["containers"] = []
        self.server["listeners"] = []
        self.assert_preflight_fails(self.run_script("preflight"), r"ram ")

    def test_preflight_demo_ram_still_low_fails(self):
        self.running_demo(mem_available_mib=1000)
        self.assert_preflight_fails(self.run_script("preflight"), r"ram ")

    def test_preflight_demo_disk_of_installed_demo_passes(self):
        # an empty server that just passed loses the installed size and must still pass
        self.server["disk_mib"] = 15360
        self.assert_ok(self.run_script("preflight"))
        self.running_demo(disk_mib=15360 - 7600)
        self.assert_ok(self.run_script("preflight"))
        self.running_demo(disk_mib=4000)
        self.assert_preflight_fails(self.run_script("preflight"), r"disk ")


class Run(Deploy):
    def test_deploy_sends_in_order(self):
        result = self.run_script("deploy", "--staging")
        self.assert_ok(result)
        self.assertEqual(self.kinds(), ["preflight", "upload", "demo_up", "mounts", "check"])
        upload = self.sent("upload")
        self.assertGreater(upload["stdin_bytes"], 0)
        self.assertLess(upload["command"].index("tar -xf -"), upload["command"].index("ln -sfn"))
        with tarfile.open(fileobj=io.BytesIO((self.fake / "upload.tar").read_bytes())) as archive:
            self.assertIn("scripts/demo_up.sh", archive.getnames())
        link = self.sandbox / LINK.lstrip("/")
        self.assertEqual(os.readlink(link), "%s%s/%s" % (self.sandbox, RELEASES, self.first))
        self.assertEqual((link / "release.txt").read_text(), "first release.txt\n")
        self.assertIn("docker stats --no-stream", self.sent("mounts")["command"])
        self.assertEqual(len(self.lines(result, "DEPLOY-STATS basket-risk-demo-")), 4)
        self.assertEqual(self.last(result),
                         "DEPLOY-OK ref=%s address=https://%s ca=file" % (self.first, ADDRESS))

    def test_deploy_uncommitted_files_are_not_shipped(self):
        (self.repo / "untracked.txt").write_text("local only\n")
        self.assert_ok(self.run_script())
        with tarfile.open(fileobj=io.BytesIO((self.fake / "upload.tar").read_bytes())) as archive:
            self.assertNotIn("untracked.txt", archive.getnames())

    def test_deploy_changed_tracked_file_refused(self):
        (self.repo / "release.txt").write_text("edited\n")
        result = self.run_script()
        self.assertEqual(result.returncode, 1)
        self.assertRegex(self.last(result), r"^DEPLOY-FAIL ref uncommitted changes")
        self.assertEqual(self.calls(), [])

    def test_deploy_bad_host_refused(self):
        for host in ("example.invalid", "-oProxyCommand@x", "demo@-x", "demo@x;id", "de mo@x"):
            result = self.run_script(host=host)
            self.assertEqual(result.returncode, 2, host)
            self.assertEqual(self.calls(), [], host)

    def test_deploy_unapproved_sends_nothing(self):
        for approved in (None, "", "no", "YES"):
            result = self.run_script(approved=approved)
            self.assertEqual((result.returncode, self.last(result)), (3, "DEPLOY-REFUSED not approved"), approved)
            self.assertEqual(self.calls(), [], approved)
            self.assertRegex(result.stdout, r"(?m)^DEPLOY-PLAN host=%s ref=%s " % (re.escape(HOST), self.first))

    def test_deploy_plan_lists_every_connection(self):
        result = self.run_script()
        self.assert_ok(result)
        plan = self.lines(result, "DEPLOY-PLAN connect ")
        calls = self.calls()
        self.assertEqual([c["tool"] for c in calls], ["ssh"] * 4 + ["check"])
        self.assertEqual(len(plan), len(calls))
        for line, words in zip(plan, ("preflight", "upload", "demo_up.sh --server", "mounted files",
                                      "external check")):
            self.assertIn(words, line)
        self.assertLess(result.stdout.index(plan[-1]), result.stdout.index("PREFLIGHT-OK"))
        result = self.run_script("preflight")
        self.assertEqual(len(self.lines(result, "DEPLOY-PLAN connect ")), len(self.calls()))

    def test_deploy_never_removes_secrets(self):
        secrets = self.sandbox / SECRETS.lstrip("/")
        secrets.mkdir()
        (secrets / "admin-password").write_text("kept\n")
        self.assert_ok(self.run_script())
        for call in self.calls():
            command = call.get("command", "")
            self.assertNotRegex(command, r"\brm\b")
            self.assertEqual(command.count(SECRETS), 1 if call["kind"] == "demo_up" else 0)
        self.assertEqual((secrets / "admin-password").read_text(), "kept\n")

    def test_deploy_preflight_failure_stops(self):
        self.server["compose"] = "2.20.0"
        result = self.run_script()
        self.assertEqual(result.returncode, 1)
        self.assertRegex(self.last(result), r"^DEPLOY-FAIL preflight ")
        self.assertEqual(self.kinds(), ["preflight"])

    def test_deploy_failed_step_stops(self):
        for kind, step, reached in (("upload", "upload", 2), ("demo_up", "demo-up", 3), ("mounts", "mounts", 4)):
            self.server["exit"] = {kind: 1}
            result = self.run_script()
            self.assertEqual(result.returncode, 1, kind)
            self.assertRegex(self.last(result), r"^DEPLOY-FAIL %s " % step)
            self.assertEqual(len(self.calls()), reached, kind)

    def test_deploy_acme_staging_sent(self):
        for extra in (("--staging",), ()):
            self.assert_ok(self.run_script("deploy", *extra))
            self.assertEqual(self.sent("demo_up")["command"], self.demo_up_line(self.first, STAGING_CA))

    def test_deploy_acme_production_sent(self):
        self.server["check_line"] = "CHECK-DEMO-OK base=https://%s checks=46 ca=system" % ADDRESS
        result = self.run_script("deploy", "--production")
        self.assert_ok(result)
        self.assertEqual(self.sent("demo_up")["command"], self.demo_up_line(self.first, PRODUCTION_CA))
        self.assertRegex(result.stdout, r"(?m)^DEPLOY-PLAN .* mode=production acme=%s$" % re.escape(PRODUCTION_CA))

    def assert_caddy_fails(self, echo, reported):
        self.server["demo_up_echo"] = echo
        result = self.run_script()
        self.assertEqual(result.returncode, 1, result.stdout)
        self.assertEqual(self.last(result), "DEPLOY-FAIL caddy " + reported)
        self.assertEqual(self.kinds(), ["preflight", "upload", "demo_up"])

    def test_deploy_acme_echo_mismatch_fails(self):
        echo = "DEMO-UP caddy ca=%s host=%s" % (PRODUCTION_CA, ADDRESS)
        self.assert_caddy_fails(echo, echo)

    def test_deploy_acme_echo_other_host_fails(self):
        echo = "DEMO-UP caddy ca=%s host=other.example.invalid" % STAGING_CA
        self.assert_caddy_fails(echo, echo)

    def test_deploy_acme_echo_missing_fails(self):
        self.assert_caddy_fails("", "missing")

    def test_deploy_mounts_real_release_dir(self):
        self.assert_ok(self.run_script())
        command = self.sent("demo_up")["command"]
        self.assertTrue(command.startswith("cd %s/%s && " % (RELEASES, self.first)), command)
        self.assertNotRegex(command, re.escape(LINK) + r"(/| )")

    def test_deploy_mounts_ok(self):
        self.server["after_demo_up"].append(container("basket-risk-demo-extra-1", PROJECT, "extra", (), 1,
                                                      [SECRETS + "/admin-password"]))
        self.server["after_demo_up"].append(container("other-1", "other", "web", (), 1, ["/srv/other"]))
        result = self.run_script()
        self.assert_ok(result)
        self.assertEqual(self.lines(result, "DEPLOY-MOUNTS "),
                         ["DEPLOY-MOUNTS ok release=%s containers=5" % self.first])

    def assert_stale(self, source):
        self.server["after_demo_up"][0]["mounts"] = [source]
        result = self.run_script()
        self.assertEqual(result.returncode, 1, result.stdout)
        self.assertEqual(self.last(result), "DEPLOY-FAIL stale-mount basket-risk-demo-caddy-1 " + source)
        self.assertEqual(self.lines(result, "DEPLOY-MOUNTS "), [])
        self.assertNotIn("check", self.kinds())

    def test_deploy_mounts_stale_fails(self):
        self.assert_stale("%s/%s/deploy/Caddyfile" % (RELEASES, "0" * 40))

    def test_deploy_mounts_link_path_fails(self):
        self.assert_stale(LINK + "/deploy/Caddyfile")

    def test_deploy_mounts_none_listed_fails(self):
        self.server["after_demo_up"] = []
        result = self.run_script()
        self.assertEqual(result.returncode, 1, result.stdout)
        self.assertEqual(self.last(result), "DEPLOY-FAIL stale-mount none")
        self.assertNotIn("check", self.kinds())

    def test_deploy_mounts_rollback_ok(self):
        secrets = self.sandbox / SECRETS.lstrip("/")
        secrets.mkdir()
        (secrets / "admin-password").write_text("kept\n")
        second = None
        link = self.sandbox / LINK.lstrip("/")
        # staging, then production of the same ref, then a newer ref, then back to the older one
        for step, (mode, ref) in enumerate((("--staging", "first"), ("--production", "first"),
                                            ("--production", "second"), ("--production", "first"))):
            if ref == "second":
                second = self.second_commit()
            sha = self.first if ref == "first" else second
            if step:
                self.running_demo()
            result = self.run_script("deploy", mode, ref=sha)
            self.assert_ok(result)
            if step:
                self.assertRegex(result.stdout, r"(?m)^PREFLIGHT-OK .*port80=demo port443=demo$")
            self.assertIn("DEPLOY-MOUNTS ok release=%s containers=4" % sha, result.stdout.splitlines())
            self.assertEqual(os.readlink(link), "%s%s/%s" % (self.sandbox, RELEASES, sha))
            self.assertEqual((link / "release.txt").read_text(),
                             "first release.txt\n" if ref == "first" else "second\n")
            self.assertEqual((secrets / "admin-password").read_text(), "kept\n")

    def test_deploy_link_that_is_a_directory_fails(self):
        link = self.sandbox / LINK.lstrip("/")
        link.mkdir()
        result = self.run_script()
        self.assertEqual(result.returncode, 1)
        self.assertRegex(self.last(result), r"^DEPLOY-FAIL upload ")
        self.assertEqual(list(link.iterdir()), [])

    def test_deploy_check_staging_trusts_staging_roots(self):
        result = self.run_script("deploy", "--staging")
        self.assert_ok(result)
        check = self.sent("check")
        self.assertEqual(check["args"], ["--base", "https://" + ADDRESS, "--external", "--wait", "900",
                                         "--ca-file", ROOTS])
        self.assertEqual(Path(check["cwd"]).resolve(), self.repo.resolve())

    def test_deploy_check_production_uses_system_trust(self):
        self.server["check_line"] = "CHECK-DEMO-OK base=https://%s checks=46 ca=system" % ADDRESS
        result = self.run_script("deploy", "--production")
        self.assert_ok(result)
        self.assertEqual(self.sent("check")["args"],
                         ["--base", "https://" + ADDRESS, "--external", "--wait", "900"])
        self.assertEqual(self.last(result),
                         "DEPLOY-OK ref=%s address=https://%s ca=system" % (self.first, ADDRESS))

    def test_deploy_check_failure_fails(self):
        for line, code in (("CHECK-DEMO-FAIL external-certificate", 1), ("CHECK-DEMO-FAIL data", 0),
                           ("CHECK-DEMO-OK base=x checks=1 ca=file", 1)):
            self.server.update(check_line=line, check_exit=code)
            result = self.run_script()
            self.assertEqual((result.returncode, self.last(result)), (1, "DEPLOY-FAIL check " + line))
            self.assertEqual(self.lines(result, "DEPLOY-OK"), [])


class Committed(unittest.TestCase):
    def test_no_server_address_committed(self):
        for path in (SCRIPT, ROOT / "docs" / "deploy.md"):
            if not path.exists():
                continue
            text = path.read_text(encoding="utf-8")
            found = set(re.findall(r"\b\d{1,3}(?:\.\d{1,3}){3}\b", text)) - {"127.0.0.1", "0.0.0.0"}
            self.assertEqual(found, set(), path.name)
            self.assertNotRegex(text, r"\broot@[A-Za-z0-9]", path.name)


if __name__ == "__main__":
    unittest.main()
