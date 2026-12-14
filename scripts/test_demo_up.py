#!/usr/bin/env python3
"""Host unittest for the open public demo: deploy/Caddyfile, deploy/demo.env and scripts/demo_up.sh.

The static tests read the two files of the repository. The behavior tests run a copy of demo_up.sh in a
temporary directory with a fake docker first on PATH and fake bootstrap, IRIS and check scripts, so no
container is started and no request is made. The temporary tree has no compose.yaml, so even a real docker
could not start a project from it.

    python3 -I -m unittest discover -s scripts -p 'test_demo_up.py' -v
"""
import os
import re
import shutil
import subprocess
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
CADDYFILE = ROOT / "deploy" / "Caddyfile"
DEMO_ENV = ROOT / "deploy" / "demo.env"

QUERY_FILTER = 'not expression `{query}.matches("(?i)(^|&|;)(iris|cache|csp|[^=&;]*%)")`'
NOBODY = "basketrisk-no-such-user"
ACCOUNT = "sam"
PROXY_NOTE = "DEMO-UP note the proxy could not be stopped"

COPIED = ("scripts/demo_up.sh", "compose.demo.yaml", "deploy/demo.env", "deploy/webgateway/CSP.ini",
          "deploy/webgateway/CSP.conf")

FAKE_DOCKER = r"""#!/usr/bin/env bash
echo "$*" >>"$FAKE_DIR/docker.log"
case "$1" in
  volume) exit 1 ;;
  cp) exit "${FAKE_CP_RC:-0}" ;;
  run) cat >/dev/null; printf '%s\n' '$2a$14$invented' ;;
  compose)
    case "$2" in
      ps) echo basket-risk-demo-sco-1 ;;
      stop) exit "${FAKE_STOP_RC:-0}" ;;
    esac ;;
esac
exit 0
"""

# one marker per account step of demo_up.sh; FAKE_FAIL names the step that does not succeed
FAKE_IRIS = r"""#!/usr/bin/env bash
case "$1" in
  *'.Ensure('*) step=Ensure; marker=@@DEMO-USER ;;
  *EnsureCacheMapping*) step=EnsureCacheMapping; marker=@@DEMO-CACHE ;;
  *ReplacePassword*) step=ReplacePassword; marker=@@DEMO-PASSWORD ;;
  *'.Verify('*) step=Verify; marker=@@DEMO-VERIFY ;;
  *CheckDefaults*) step=CheckDefaults; marker=@@DEMO-DEFAULTS ;;
  *) echo "unknown call"; exit 1 ;;
esac
if [ "${FAKE_FAIL:-}" = "$step" ]; then echo "$marker-FAIL invented reason"; else echo "$marker-OK fake"; fi
"""

FAKE_CHECK = r"""#!/usr/bin/env bash
echo "@NAME@|$BASKETRISK_API_USER|$*" >>"$FAKE_DIR/checks.log"
echo "@MARKER@-OK fake"
"""

CHECK_SCRIPTS = {"check_lots.sh": "CHECK-LOTS", "check_briefing.sh": "CHECK-BRIEFING",
                 "check_demo.sh": "CHECK-DEMO"}


def block(text, head):
    """The body between the braces that follow the line head, nested blocks included."""
    start = re.search(r"^\t%s \{$" % re.escape(head), text, re.M)
    if not start:
        raise AssertionError("no %r block" % head)
    depth, at = 1, start.end()
    for match in re.finditer(r"[{}]", text[at:]):
        depth += 1 if match.group() == "{" else -1
        if not depth:
            return text[at:at + match.start()]
    raise AssertionError("the %r block is not closed" % head)


def code_lines(text):
    """The lines that are not empty and not a comment, without their indentation."""
    return [line.strip() for line in text.split("\n") if line.strip() and not line.strip().startswith("#")]


class TestProxyFile(unittest.TestCase):
    def setUp(self):
        self.text = CADDYFILE.read_text(encoding="utf-8")
        self.code = "\n".join(code_lines(self.text))

    def test_no_password_check(self):
        self.assertNotRegex(self.code, r"\b(basic_auth|basicauth|forward_auth)\b")

    def test_only_three_values_come_from_the_env_file(self):
        self.assertEqual(set(re.findall(r"\{\$(\w+)\}", self.code)),
                         {"DEMO_ADDRESS", "DEMO_ACME_CA", "DEMO_UPSTREAM_AUTH"})

    def test_only_get_and_head_of_the_two_paths(self):
        matcher = code_lines(block(self.text, "@app"))
        self.assertEqual(matcher, ["method GET HEAD", "path /basketrisk/* /api/SC/basketrisk/v1/*",
                                   QUERY_FILTER])

    def test_forwarded_with_the_proxy_login_and_an_opaque_type(self):
        handled = code_lines(block(self.text, "handle @app"))
        self.assertEqual(handled, ["reverse_proxy webgateway:80 {",
                                   'header_up Authorization "{$DEMO_UPSTREAM_AUTH}"',
                                   "header_up Content-Type application/octet-stream", "}"])

    def test_everything_else_is_not_found(self):
        self.assertEqual(code_lines(block(self.text, "handle")), ["respond 404"])
        self.assertEqual(self.code.count("reverse_proxy"), 1)


class TestDemoEnv(unittest.TestCase):
    def test_holds_the_account_name_and_nothing_else(self):
        self.assertEqual(code_lines(DEMO_ENV.read_text(encoding="utf-8")),
                         ["BASKETRISK_DEMO_USER=" + ACCOUNT])


class TestDemoUp(unittest.TestCase):
    def setUp(self):
        temporary = tempfile.TemporaryDirectory()
        self.addCleanup(temporary.cleanup)
        base = Path(temporary.name)
        self.tree, self.logs, bin_dir = base / "repo", base / "logs", base / "bin"
        for name in COPIED:
            (self.tree / name).parent.mkdir(parents=True, exist_ok=True)
            shutil.copy(ROOT / name, self.tree / name)
        self.logs.mkdir()
        bin_dir.mkdir()
        self.script(bin_dir / "docker", FAKE_DOCKER)
        self.script(self.tree / "scripts" / "bootstrap.sh", "#!/usr/bin/env bash\nexit 0\n")
        self.script(self.tree / "scripts" / "iris.sh", FAKE_IRIS)
        for name, marker in CHECK_SCRIPTS.items():
            self.script(self.tree / "scripts" / name,
                        FAKE_CHECK.replace("@NAME@", name).replace("@MARKER@", marker))
        self.env = {name: value for name, value in os.environ.items()
                    if not name.startswith(("BASKETRISK_", "DEMO_", "COMPOSE_", "FAKE_"))
                    and name != "SCO_CONTAINER"}
        self.env["PATH"] = str(bin_dir) + os.pathsep + self.env["PATH"]
        self.env["FAKE_DIR"] = str(self.logs)
        self.assertEqual(shutil.which("docker", path=self.env["PATH"]), str(bin_dir / "docker"))

    def script(self, path, text):
        path.write_text(text, encoding="utf-8")
        path.chmod(0o755)

    def demo_up(self, **env):
        return subprocess.run(["bash", str(self.tree / "scripts" / "demo_up.sh")], env=dict(self.env, **env),
                              capture_output=True, text=True, timeout=120)

    def log(self, name):
        path = self.logs / name
        return path.read_text(encoding="utf-8").splitlines() if path.exists() else []

    def assert_stopped_and_failed(self, done):
        calls = self.log("docker.log")
        self.assertEqual(done.returncode, 1, done.stdout + done.stderr)
        self.assertRegex(done.stdout.splitlines()[-1], r"^DEMO-UP-FAIL account ")
        self.assertIn("compose stop caddy", calls)
        self.assertLess(calls.index("compose up -d --wait"), calls.index("compose stop caddy"))
        self.assertEqual(self.log("checks.log"), [], "a check ran after a failed account step")

    def test_pass_path(self):
        done = self.demo_up()
        self.assertEqual(done.returncode, 0, done.stdout + done.stderr)
        self.assertEqual(done.stdout.splitlines()[-1],
                         "DEMO-UP-OK address=http://localhost:8080 user=" + ACCOUNT)
        calls = self.log("docker.log")
        self.assertEqual([c for c in calls if c.startswith("run ")], [], "the Caddy image was run")
        self.assertEqual([c for c in calls if c.startswith("compose stop")], [])
        rendered = (self.tree / "build" / "demo" / "caddy.env").read_text(encoding="utf-8")
        self.assertEqual([line.split("=", 1)[0] for line in rendered.splitlines()],
                         ["DEMO_ADDRESS", "DEMO_ACME_CA", "DEMO_UPSTREAM_AUTH"])
        checks = {name: (user, args.split()) for name, user, args in
                  (line.split("|", 2) for line in self.log("checks.log"))}
        self.assertEqual(sorted(checks), sorted(CHECK_SCRIPTS))
        self.assertEqual({user for user, _ in checks.values()}, {NOBODY})
        self.assertIn("--no-auth-check", checks["check_lots.sh"][1])
        briefing = checks["check_briefing.sh"][1]
        only = briefing[briefing.index("--only") + 1].split(",")
        self.assertNotIn("auth", only)
        self.assertIn("page", only)

    def test_a_failed_account_step_stops_the_proxy(self):
        for step in ("Ensure", "EnsureCacheMapping", "ReplacePassword", "Verify", "CheckDefaults"):
            with self.subTest(step=step):
                (self.logs / "docker.log").unlink(missing_ok=True)
                shutil.rmtree(self.tree / "build", ignore_errors=True)
                self.assert_stopped_and_failed(self.demo_up(FAKE_FAIL=step))

    def test_a_failed_staging_of_the_password_file_stops_the_proxy(self):
        self.assert_stopped_and_failed(self.demo_up(FAKE_CP_RC="1"))

    def test_a_failed_stop_is_said_and_the_run_still_fails(self):
        done = self.demo_up(FAKE_FAIL="Verify", FAKE_STOP_RC="1")
        self.assertIn(PROXY_NOTE, done.stderr)
        self.assert_stopped_and_failed(done)


if __name__ == "__main__":
    unittest.main()
