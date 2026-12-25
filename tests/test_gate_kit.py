from __future__ import annotations

import hashlib
import importlib.machinery
import importlib.util
import json
import os
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
MERGE_CONFIG = ROOT / ".szejo" / "merge-class.json"
GATES = (["make", "gate"], [".szejo/bin/szejo", "gate"])
MAKEFILE_NAMES = ("GNUmakefile", "makefile", "GNUMakefile", "MakeFile")
PASSING = (
    "import unittest\n\n\nclass Planted(unittest.TestCase):\n"
    "    def test_planted(self):\n        pass\n"
)
FAILING = PASSING.replace("pass\n", "self.fail('planted')\n")
SKIPPING = PASSING.replace("pass\n", "self.skipTest('planted')\n")
SKIPPING_CLASS = PASSING.replace("class", "@unittest.skip('planted')\nclass")
SKIPPING_SUBTEST = PASSING.replace(
    "pass\n", "with self.subTest():\n            self.skipTest('planted')\n"
)
EXPECTED_FAILURE = FAILING.replace("    def", "    @unittest.expectedFailure\n    def")
SKIPPING_MODULE = "import unittest\n\nraise unittest.SkipTest('planted')\n"

HELD = (
    "tests/test_gate_kit.py",
    "tests/unit/deep/test_nested.py",
    "scripts/run-tests",
    "scripts/nested/deep/tool",
    "Makefile",
    "GNUmakefile",
    "makefile",
    "nested/dir/Makefile",
    "nested/rules.mk",
    ".szejo/bin/szejo",
    ".szejo/merge-class.json",
    ".cursor/BUGBOT.md",
    ".claude/skills/verify-szejo-ui/scripts/check.mjs",
    ".github/workflows/publish.yml",
    ".githooks/pre-push",
    "package.json",
    "nested/package.json",
    "package-lock.json",
    "npm-shrinkwrap.json",
    "yarn.lock",
    "pnpm-lock.yaml",
    "bun.lockb",
    ".npmrc",
    ".npmignore",
    "vite.config.mjs",
    "nested/tsconfig.base.json",
    "pytest.ini",
    "a/.pytest.ini",
    "a/b/conftest.py",
    "tox.ini",
    "setup.cfg",
    "ruff.toml",
    ".ruff.toml",
    "pyproject.toml",
    ".gitignore",
    ".gitleaksignore",
    "tokens.css",
    "szejo.css",
    "nested/theme.css",
    "fonts/inter-tight.css",
    "fonts/files/new.woff2",
    "fonts/OFL.txt",
    "tailwind-preset.js",
    "AGENTS.md",
    "nested/CLAUDE.md",
    ".env",
    "nested/.env.local",
    "nested/prod.env",
    "nested/app-secrets.json",
    "release-tags.txt",
)
NOT_HELD = ("README.md", "docs/notes.md")


def load(name: str):
    loader = importlib.machinery.SourceFileLoader(name.replace("-", "_"), str(ROOT / name))
    module = importlib.util.module_from_spec(importlib.util.spec_from_loader(loader.name, loader))
    loader.exec_module(module)
    return module


def commit(repo: Path) -> None:
    git = ["git", "-C", str(repo), "-c", "user.name=t", "-c", "user.email=t@example.com"]
    for args in (["add", "-A"], ["commit", "-qm", "x", "--allow-empty"]):
        subprocess.run([*git, *args], check=True)


def write(repo: Path, name: str, body: str) -> None:
    (repo / name).parent.mkdir(parents=True, exist_ok=True)
    (repo / name).write_text(body)


def run(repo: Path, command: list[str], extra: dict[str, str] | None = None) -> tuple[int, str]:
    inherited = ("MAKE", "MFLAGS", "GNUMAKE", "PYTHON", "GITLEAKS", "GIT_")
    env = {key: value for key, value in os.environ.items() if not key.startswith(inherited)}
    env["PATH"] = f"{repo.parent / 'bin'}:{env['PATH']}"
    result = subprocess.run(
        command, cwd=repo, env={**env, **(extra or {})}, capture_output=True, text=True
    )
    return result.returncode, result.stdout + result.stderr


class Scratch(unittest.TestCase):
    def scratch(self) -> Path:
        work = tempfile.TemporaryDirectory()
        self.addCleanup(work.cleanup)
        return Path(work.name)


class Planted(Scratch):
    def setUp(self) -> None:
        work = self.scratch()
        write(work, "bin/gh", "#!/bin/sh\nexit 1\n")
        (work / "bin" / "gh").chmod(0o755)
        self.repo = work / "repo"
        listed = subprocess.run(
            ["git", "ls-files", "-z", "--cached", "--others", "--exclude-standard"],
            cwd=ROOT,
            capture_output=True,
            text=True,
            check=True,
        ).stdout.split("\0")
        for name in filter(None, listed):
            if name.startswith("tests/") or not (ROOT / name).is_file():
                continue
            (self.repo / name).parent.mkdir(parents=True, exist_ok=True)
            shutil.copy(ROOT / name, self.repo / name)
        write(self.repo, "tests/test_planted.py", PASSING)
        subprocess.run(["git", "init", "-q", str(self.repo)], check=True)
        subprocess.run(["git", "-C", str(self.repo), "remote", "add", "origin", "."], check=True)
        commit(self.repo)

    def stamped(self) -> bool:
        return (self.repo / ".git" / "local-gate-pass").exists()

    def passes(self, command: list[str]) -> str:
        code, output = run(self.repo, command)
        self.assertEqual(code, 0, output)
        self.assertTrue(self.stamped(), output)
        return output

    def refused(self, command: list[str], extra: dict[str, str] | None = None) -> str:
        code, output = run(self.repo, command, extra)
        self.assertNotEqual(code, 0, output)
        self.assertFalse(self.stamped(), output)
        return output


class GateTests(Planted):
    def test_a_clean_planted_repo_passes_both_gates(self) -> None:
        for command in GATES:
            output = self.passes(command)
            self.assertIn("run-tests: 1 passed, 0 skipped, 0 failed, 0 errors", output)
            (self.repo / ".git" / "local-gate-pass").unlink()

    def test_a_planted_comment_fails_both_gates(self) -> None:
        write(self.repo, "planted.js", "const a = 1; // planted\n")
        commit(self.repo)
        for command in GATES:
            self.assertIn("planted.js:1: remove the comment", self.refused(command))

    def test_a_skip_of_any_kind_fails_the_gate(self) -> None:
        bodies = (
            SKIPPING,
            SKIPPING_CLASS,
            SKIPPING_SUBTEST,
            SKIPPING_MODULE,
            EXPECTED_FAILURE,
        )
        for body in bodies:
            with self.subTest(body=body):
                write(self.repo, "tests/test_planted.py", body)
                commit(self.repo)
                self.assertRegex(self.refused(["make", "gate"]), r"[1-9]\d* skipped")

    def test_no_tests_or_an_undiscovered_test_fails(self) -> None:
        write(self.repo, "tests/sub/test_hidden.py", FAILING)
        commit(self.repo)
        self.assertIn("never loaded: tests/sub/test_hidden.py", self.refused(["make", "gate"]))
        shutil.rmtree(self.repo / "tests")
        commit(self.repo)
        self.refused(["make", "gate"])

    def test_a_broken_package_export_fails_the_gate(self) -> None:
        (self.repo / "tokens.css").unlink()
        commit(self.repo)
        self.assertIn("FAIL export ./tokens.css", self.refused(["make", "gate"]))

    def test_no_override_gets_a_failing_test_past_the_gate(self) -> None:
        write(self.repo, "tests/test_planted.py", FAILING)
        commit(self.repo)
        cases = (
            (["make", "gate"], {}),
            (["make", "gate", "PYTHON=/bin/true"], {}),
            (["make", "gate", "SHELL=/bin/true"], {}),
            (["make", "gate", ".SHELLFLAGS=-n -c"], {}),
            (["make", "gate"], {"MAKEFLAGS": "-e", "PYTHON": "/bin/true"}),
            (["make", "gate"], {"MAKEFLAGS": "PYTHON=/bin/true"}),
            ([".szejo/bin/szejo", "gate"], {"MAKEFLAGS": "-i"}),
            ([".szejo/bin/szejo", "gate"], {"MAKEFLAGS": "PYTHON=/bin/true"}),
        )
        for command, extra in cases:
            with self.subTest(command=command, extra=extra):
                self.assertIn("1 failed", self.refused(command, extra))

    def test_make_flags_that_skip_or_ignore_checks_are_refused(self) -> None:
        for flag in ("-i", "-n", "-q", "-t"):
            with self.subTest(flag=flag):
                self.assertIn("refuses them", self.refused(["make", flag, "gate"]))
                self.assertIn("refuses them", self.refused(["make", "gate"], {"MAKEFLAGS": flag}))

    def test_a_stray_makefile_is_refused(self) -> None:
        for name in MAKEFILE_NAMES:
            with self.subTest(name=name):
                write(self.repo, name, "gate gate-checks:\n\t@true\n")
                commit(self.repo)
                for command in ([".szejo/bin/szejo", "gate"], ["scripts/gate", "run"]):
                    self.assertIn(name, self.refused(command))
                output = self.refused(["make", "-f", "Makefile", "gate"])
                self.assertIn("at the repo root", output)
                (self.repo / name).unlink()
                commit(self.repo)

    def test_another_makefile_cannot_be_read_first(self) -> None:
        other = self.repo.parent / "other.mk"
        other.write_text("")
        output = self.refused(["make", "gate"], {"MAKEFILES": str(other)})
        self.assertIn("another makefile was read first", output)

    def test_the_szejo_gate_takes_no_arguments(self) -> None:
        for argument in ("PYTHON=/bin/true", "-i"):
            with self.subTest(argument=argument):
                output = self.refused([".szejo/bin/szejo", "gate", argument])
                self.assertIn("takes no arguments", output)


class MergeClassTests(Scratch):
    def categories(self) -> dict[str, list[str]]:
        return json.loads(MERGE_CONFIG.read_text())["sy_only"]

    def test_sy_only_paths_are_held(self) -> None:
        classify = load("scripts/merge-class").classify
        for path in HELD:
            with self.subTest(path=path):
                self.assertTrue(classify([path], self.categories()))

    def test_plain_docs_are_not_held(self) -> None:
        classify = load("scripts/merge-class").classify
        for path in NOT_HELD:
            with self.subTest(path=path):
                self.assertEqual(classify([path], self.categories()), [])

    def test_merge_class_exit_code(self) -> None:
        paths = (
            "tests/unit/deep/test_nested.py",
            "scripts/nested/tool",
            "Makefile",
            ".szejo/bin/szejo",
            ".cursor/BUGBOT.md",
            "README.md",
        )
        for path in paths:
            with self.subTest(path=path):
                repo = self.scratch()
                subprocess.run(["git", "init", "-q", "-b", "main", str(repo)], check=True)
                write(repo, path, "a\n")
                commit(repo)
                subprocess.run(["git", "-C", str(repo), "checkout", "-qb", "pr"], check=True)
                write(repo, path, "b\n")
                commit(repo)
                script = str(ROOT / "scripts" / "merge-class")
                command = [sys.executable, "-I", "-B", script, "main", "pr", str(MERGE_CONFIG)]
                code, output = run(repo, command)
                self.assertEqual(code, 0 if path == "README.md" else 3, output)

    def test_there_is_no_second_path_list_in_the_szejo_command(self) -> None:
        source = (ROOT / ".szejo" / "bin" / "szejo").read_text()
        for needle in ("protected=", "tokens\\.css", "grep -qE '^("):
            self.assertNotIn(needle, source)


class KitTests(unittest.TestCase):
    def test_kit_pieces_match_the_manifest_and_the_pinned_ref(self) -> None:
        header, *lines = (ROOT / "scripts" / "kit.manifest").read_text().splitlines()
        makefile = (ROOT / "Makefile").read_text()
        ref = header.split()[1]
        self.assertIn(f"override SZEJO_KIT_REF := {ref}\n", makefile)
        self.assertEqual(header, f"szejo-build {ref} {ref}")
        self.assertEqual(len(lines), 9)
        for line in lines:
            digest, path = line.split()
            with self.subTest(path=path):
                actual = hashlib.sha256((ROOT / path).read_bytes()).hexdigest()
                self.assertEqual(actual, digest)

    def test_no_file_names_a_skip_or_bypass_switch(self) -> None:
        words = ("_".join(("SZEJO", "ALLOW")), "_".join(("ALLOW", "SKIPS")))
        words += ("_".join(("ALLOW", "DOCKER")),)
        found = subprocess.run(
            ["git", "grep", "-lE", "|".join(words), "--", ".", ":!.cursor/BUGBOT.md"],
            cwd=ROOT,
            capture_output=True,
            text=True,
        )
        self.assertEqual(found.returncode, 1, found.stdout + found.stderr)
