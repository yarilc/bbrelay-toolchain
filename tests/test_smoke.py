"""Tests for tests/smoke-bbrelay.sh against a fake toolchain root.

When a prepared bbrelay release archive is available (in the sibling
bbrelay checkout's dist/, through BBRELAY_RELEASE_ARCHIVE, or in the pin
scratch directory), the tests extract it into a private fake toolchain root
and run the smoke test with the real CLI. In a standalone clone without that
archive, a small fixture CLI with the same command protocol keeps the tests
offline and skip-free.
"""

import hashlib
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tarfile
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]
SMOKE = ROOT / 'tests' / 'smoke-bbrelay.sh'
RECIPE = ROOT / 'recipes' / 'bbrelay.json'
VERSION = json.loads(RECIPE.read_text(encoding='utf-8'))['version']
ARCHIVE_NAME = f'bbrelay-{VERSION}.tar'
ARCHIVE_DIR = f'bbrelay-{VERSION}'
SYSTEM_PATH = f'{Path(sys.executable).parent}:/usr/bin:/bin'
ROLES = ('coordinator', 'planner', 'runner', 'verifier', 'archiver')
SKILLS = ('coordinator', 'planner', 'runner', 'verifier', 'archiver', 'leave')


def real_release_archive():
    candidates = []
    override = os.environ.get('BBRELAY_RELEASE_ARCHIVE', '').strip()
    if override:
        candidates.append(Path(override))
    candidates.extend([
        ROOT.parent / 'bbrelay' / 'dist' / ARCHIVE_NAME,
        ROOT.parent / '.scratch' / 'bbrelay-pin' / 'download' / ARCHIVE_NAME,
    ])
    for candidate in candidates:
        if candidate.is_file():
            return candidate
    return None


def private_dir(testcase, prefix):
    candidates = []
    for name in ('BBRELAY_TOOLCHAIN_TEST_TMPDIR', 'HULL_TEST_TMPDIR'):
        value = os.environ.get(name, '').strip()
        if value:
            candidates.append(Path(value))
    candidates.append(Path(tempfile.gettempdir()))
    for candidate in candidates:
        try:
            candidate.mkdir(mode=0o700, parents=True, exist_ok=True)
        except OSError:
            continue
        if candidate.is_dir() and os.access(candidate, os.W_OK | os.X_OK):
            temp = tempfile.TemporaryDirectory(prefix=prefix, dir=str(candidate))
            testcase.addCleanup(temp.cleanup)
            path = Path(temp.name)
            os.chmod(path, 0o700)
            return path
    testcase.skipTest('no writable private temporary directory; set BBRELAY_TOOLCHAIN_TEST_TMPDIR')
    raise AssertionError('unreachable')


FAKE_CLI = r'''#!/usr/bin/env python3
import hashlib
import json
import os
from pathlib import Path
import shutil
import sys

VERSION = __VERSION__
ROLES = ("coordinator", "planner", "runner", "verifier", "archiver")
SKILLS = ("coordinator", "planner", "runner", "verifier", "archiver", "leave")
OPENSPEC = {
    "coordinator": (),
    "planner": ("openspec-propose", "openspec-update-change"),
    "runner": ("openspec-apply-change",),
    "verifier": ("openspec-verify-change",),
    "archiver": ("openspec-sync-specs", "openspec-archive-change"),
}


def refuse(message):
    print("bbrelay: " + message, file=sys.stderr)
    sys.exit(2)


def option(args, name):
    if name not in args:
        refuse("missing " + name)
    index = args.index(name)
    if index + 1 >= len(args):
        refuse("missing value for " + name)
    return args[index + 1]


def state_path():
    return Path.cwd() / ".bbrelay" / "fake-state.json"


def read_state():
    path = state_path()
    if path.is_file():
        return json.loads(path.read_text(encoding="utf-8"))
    return {"unit": "", "status": "queued", "message": 1}


def write_state(state):
    path = state_path()
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(state, sort_keys=True) + "\n", encoding="utf-8")


def next_message(state):
    number = int(state.get("message", 1))
    state["message"] = number + 1
    return "%06d" % number


args = sys.argv[1:]
if args == ["--version"]:
    print("bbrelay " + VERSION)
    sys.exit(0)
if args == ["init"]:
    Path(".bbrelay").mkdir(exist_ok=True)
    shipped = Path(__file__).resolve().parent.parent / "share" / "bbrelay" / "skills"
    omit = os.environ.get("BBRELAY_FIXTURE_OMIT_SKILL", "").strip()
    omit_folder = os.environ.get("BBRELAY_FIXTURE_OMIT_FOLDER", "").strip()
    written = 0
    for folder in (".agents/skills", ".claude/skills", ".rovodev/skills", ".vibe/skills"):
        if folder == omit_folder:
            continue
        for skill in SKILLS:
            if ("bbrelay-" + skill) == omit:
                continue
            for relative in ("SKILL.md", "agents/openai.yaml"):
                source = shipped / ("bbrelay-" + skill) / relative
                if not source.is_file():
                    refuse("missing shipped skill file " + str(source))
                destination = Path(folder) / ("bbrelay-" + skill) / relative
                destination.parent.mkdir(parents=True, exist_ok=True)
                shutil.copyfile(str(source), str(destination))
                written += 1
    print("Created the board at .bbrelay (format 1).")
    print("bbrelay skills in .agents/skills/, .claude/skills/, .rovodev/skills/, .vibe/skills/: %d files written, 0 already current."
          % written)
    sys.exit(0)
if len(args) >= 2 and args[0] == "join":
    role = args[1]
    if role not in ROLES:
        refuse("unknown role")
    harness = option(args, "--harness")
    if harness != "claude-code":
        refuse("unexpected harness")
    if not (Path(".claude/skills") / ("bbrelay-" + role) / "SKILL.md").is_file():
        refuse("missing role skill")
    for name in OPENSPEC[role]:
        if not (Path(".claude/skills") / name / "SKILL.md").is_file():
            refuse("missing " + name)
    token = hashlib.sha256(("bbrelay-smoke-" + role).encode()).hexdigest()[:32]
    print("Registered as %s (harness %s)." % (role, harness))
    print("Session token: " + token)
    print("Pass --as %s:%s to every session command." % (role, token))
    sys.exit(0)
if len(args) >= 3 and args[0] == "unit" and args[1] == "add":
    name = args[2]
    session = option(args, "--as")
    if not session.startswith("coordinator:"):
        refuse("only the coordinator queues units")
    if not Path(option(args, "--file")).is_file():
        refuse("missing brief")
    state = read_state()
    state["unit"] = name
    state["status"] = "queued"
    write_state(state)
    print("Queued unit %s (the current unit): repositories %s, base %s, to be planned."
          % (name, option(args, "--repos"), option(args, "--base")))
    sys.exit(0)
if args and args[0] == "assign":
    role = args[1]
    if role not in OPENSPEC or role == "coordinator":
        refuse("unknown worker")
    session = option(args, "--as")
    if not session.startswith("coordinator:"):
        refuse("only the coordinator assigns")
    if not Path(option(args, "--file")).is_file():
        refuse("missing brief")
    state = read_state()
    if not state.get("unit"):
        refuse("no unit queued")
    label = next_message(state)
    write_state(state)
    print("Assigned the %s on %s as message %s." % (role, state["unit"], label))
    sys.exit(0)
if args and args[0] == "report":
    outcome = args[1]
    session = option(args, "--as")
    role = session.split(":", 1)[0]
    if role not in OPENSPEC or role == "coordinator":
        refuse("unknown worker")
    if not Path(option(args, "--file")).is_file():
        refuse("missing report")
    option(args, "--assignment")
    state = read_state()
    number = next_message(state)
    if role == "archiver" and outcome == "done":
        state["status"] = "archived"
    write_state(state)
    print("Reported %s on %s as message %s. The turn is back with the coordinator."
          % (outcome, state.get("unit", "no unit"), number))
    sys.exit(0)
if args and args[0] == "log":
    unit = option(args, "--unit")
    state = read_state()
    print("Unit %s: %s; queued fake; repositories repo; base main; to be planned."
          % (unit, state.get("status", "queued")))
    sys.exit(0)
print("bbrelay: unsupported fixture command: " + " ".join(args), file=sys.stderr)
sys.exit(2)
'''


class SmokeTests(unittest.TestCase):
    def setUp(self):
        self.work = private_dir(self, 'bbrelay-smoke-test-')
        self.toolchains = self.work / 'toolchains'
        self.toolchain_root = self.toolchains / 'bbrelay'
        self.archive = real_release_archive() if os.environ.get('BBRELAY_SMOKE_TEST_FIXTURE') != '1' else None
        if self.archive is not None:
            self.install_real_archive(self.archive)
        else:
            self.install_fixture()
        self.tmp = self.work / 'tmp'
        self.tmp.mkdir(mode=0o700)
        self.home = self.work / 'home'
        self.home.mkdir(mode=0o700)
        self.cwd = self.work / 'cwd'
        self.cwd.mkdir(mode=0o700)

    def install_real_archive(self, archive):
        extracted = self.work / 'extracted'
        extracted.mkdir()
        with tarfile.open(archive) as tar:
            if hasattr(tarfile, 'data_filter'):
                tar.extractall(str(extracted), filter='data')
            else:
                tar.extractall(str(extracted))
        released = extracted / ARCHIVE_DIR
        self.assertTrue((released / 'bin' / 'bbrelay').is_file(), f'{archive} has no bin/bbrelay')
        self.toolchains.mkdir()
        released.rename(self.toolchain_root)

    def install_fixture(self, root=None):
        toolchain_root = root if root is not None else self.toolchain_root
        binary = toolchain_root / 'bin' / 'bbrelay'
        binary.parent.mkdir(parents=True)
        binary.write_text(FAKE_CLI.replace('__VERSION__', repr(VERSION)), encoding='utf-8')
        binary.chmod(0o755)
        for skill in SKILLS:
            for relative, content in (
                ('SKILL.md', f'# bbrelay-{skill}\n'),
                ('agents/openai.yaml', f'name: bbrelay-{skill}\n'),
            ):
                path = toolchain_root / 'share' / 'bbrelay' / 'skills' / f'bbrelay-{skill}' / relative
                path.parent.mkdir(parents=True, exist_ok=True)
                path.write_text(content, encoding='utf-8')

    def run_smoke(self, **overrides):
        env = {
            'PATH': f"{self.toolchain_root / 'bin'}:{SYSTEM_PATH}",
            'HOME': str(self.home),
            'TMPDIR': str(self.tmp),
            'BBRELAY_TOOLCHAIN_ROOT': str(self.toolchain_root),
            'PYTHONDONTWRITEBYTECODE': '1',
        }
        env.update(overrides)
        env = {key: value for key, value in env.items() if value is not None}
        return subprocess.run(
            ['bash', str(SMOKE)], cwd=str(self.cwd), env=env,
            capture_output=True, text=True, timeout=120,
        )

    def assert_clean(self):
        self.assertEqual(list(self.tmp.iterdir()), [])
        self.assertEqual(list(self.cwd.iterdir()), [])
        self.assertEqual(list(self.home.iterdir()), [])

    def test_passing_session(self):
        result = self.run_smoke()
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn(f'bbrelay smoke test passed (bbrelay {VERSION}).', result.stdout)
        self.assert_clean()

    def test_missing_toolchain(self):
        result = self.run_smoke(BBRELAY_TOOLCHAIN_ROOT=str(self.work / 'empty'))
        self.assertNotEqual(result.returncode, 0)
        self.assertIn('bbrelay toolchain', result.stderr)
        self.assertIn('README.md', result.stderr)
        self.assert_clean()

    def test_missing_cli(self):
        empty_root = self.work / 'empty-root'
        empty_root.mkdir()
        result = self.run_smoke(BBRELAY_TOOLCHAIN_ROOT=str(empty_root), PATH=SYSTEM_PATH)
        self.assertNotEqual(result.returncode, 0)
        self.assertIn('bbrelay CLI', result.stderr)
        self.assertIn('README.md', result.stderr)
        self.assert_clean()

    def test_bbrelay_from_elsewhere_fails(self):
        other = self.work / 'other'
        other.mkdir()
        os.symlink(self.toolchain_root / 'bin' / 'bbrelay', other / 'bbrelay')
        result = self.run_smoke(PATH=f'{other}:{self.toolchain_root / "bin"}:{SYSTEM_PATH}')
        self.assertNotEqual(result.returncode, 0)
        self.assertIn('expected bbrelay at', result.stderr)
        self.assertIn('README.md', result.stderr)
        self.assert_clean()

    def test_version_mismatch_fails(self):
        custom = self.work / 'custom-toolchains' / 'bbrelay'
        binary = custom / 'bin' / 'bbrelay'
        binary.parent.mkdir(parents=True)
        binary.write_text('#!/bin/sh\nif [ "$1" = "--version" ]; then echo "bbrelay 9.9.9"; exit 0; fi\nexit 2\n',
                          encoding='utf-8')
        binary.chmod(0o755)
        result = self.run_smoke(BBRELAY_TOOLCHAIN_ROOT=str(custom), PATH=f'{binary.parent}:{SYSTEM_PATH}')
        self.assertNotEqual(result.returncode, 0)
        self.assertIn(f'expected bbrelay {VERSION}', result.stderr)
        self.assertIn('bbrelay 9.9.9', result.stderr)
        self.assert_clean()

    def test_failed_workflow_cleans_up(self):
        fake_bin = self.work / 'fake-bin'
        fake_bin.mkdir()
        git = fake_bin / 'git'
        git.write_text('#!/bin/sh\nexit 1\n', encoding='utf-8')
        git.chmod(0o755)
        result = self.run_smoke(PATH=f'{fake_bin}:{self.toolchain_root / "bin"}:{SYSTEM_PATH}')
        self.assertNotEqual(result.returncode, 0)
        self.assert_clean()

    def test_smoke_script_is_executable(self):
        mode = SMOKE.stat().st_mode
        self.assertTrue(mode & 0o111, 'tests/smoke-bbrelay.sh is not executable')

    def test_missing_leave_skill_fails(self):
        fixture = self.work / 'fixture-leave' / 'bbrelay'
        self.install_fixture(root=fixture)
        result = self.run_smoke(
            BBRELAY_TOOLCHAIN_ROOT=str(fixture),
            PATH=f"{fixture / 'bin'}:{SYSTEM_PATH}",
            BBRELAY_FIXTURE_OMIT_SKILL='bbrelay-leave',
        )
        self.assertNotEqual(result.returncode, 0)
        self.assertIn('bbrelay-leave', result.stderr)
        self.assert_clean()

    def test_missing_vibe_skill_folder_fails(self):
        fixture = self.work / 'fixture-vibe' / 'bbrelay'
        self.install_fixture(root=fixture)
        result = self.run_smoke(
            BBRELAY_TOOLCHAIN_ROOT=str(fixture),
            PATH=f"{fixture / 'bin'}:{SYSTEM_PATH}",
            BBRELAY_FIXTURE_OMIT_FOLDER='.vibe/skills',
        )
        self.assertNotEqual(result.returncode, 0)
        self.assertIn('.vibe/skills', result.stderr)
        self.assert_clean()


if __name__ == '__main__':
    unittest.main()
