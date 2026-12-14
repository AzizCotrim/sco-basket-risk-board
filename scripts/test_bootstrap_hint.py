"""The reset hints of scripts/bootstrap.sh name the Compose project of the instance that failed (06-REVIEW WR-05).

Runs the two hint functions of the script against a fake docker; no container is needed.
"""
import os
import re
import subprocess
import tempfile
import unittest
from pathlib import Path

SCRIPT = (Path(__file__).resolve().parent / "bootstrap.sh").read_text(encoding="utf-8")


def function(name):
    found = re.search(r"^%s\(\) \{\n.*?^\}$" % name, SCRIPT, re.M | re.S)
    assert found, "bootstrap.sh has no function %s" % name
    return found.group(0)


def hint(name, project):
    """What the function prints when docker reports this Compose project label."""
    with tempfile.TemporaryDirectory() as tmp:
        docker = Path(tmp) / "docker"
        docker.write_text("#!/bin/sh\nprintf '%%s\\n' '%s'\n" % project)
        docker.chmod(0o755)
        code = "\n".join([function("instance_project"), function(name), "SCO_CONTAINER=c-sco-1", name])
        env = dict(os.environ, PATH=tmp + os.pathsep + os.environ["PATH"], COMPOSE_PROJECT_NAME="other")
        run = subprocess.run(["bash", "-c", code], env=env, capture_output=True, text=True, check=True)
    return run.stdout.strip()


class ResetHint(unittest.TestCase):
    def test_reset_names_the_project_of_the_container(self):
        self.assertEqual(hint("reset_command", "basket-risk-dev"), "docker compose -p basket-risk-dev down -v")

    def test_demo_reset_includes_the_proxy(self):
        self.assertEqual(hint("reset_command", "basket-risk-demo"),
                         "docker compose -p basket-risk-demo -f compose.yaml -f compose.demo.yaml down -v")

    def test_no_command_without_a_project(self):
        self.assertNotIn("docker compose", hint("reset_command", ""))

    def test_demo_is_rerun_with_its_own_script(self):
        self.assertIn("scripts/demo_up.sh", hint("rerun_command", "basket-risk-demo"))
        self.assertEqual(hint("rerun_command", "basket-risk-board"), "bash scripts/bootstrap.sh")

    def test_no_message_resets_without_a_project(self):
        self.assertNotIn("docker compose down -v", SCRIPT)


if __name__ == "__main__":
    unittest.main()
