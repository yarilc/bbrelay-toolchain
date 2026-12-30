"""Host unit tests for build.sh (temporary recipe kits, no network)."""

import atexit
import json
import os
from pathlib import Path
import shlex
import shutil
import stat
import subprocess
import sys
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]
REQUIRE_REFERENCE_ENV = 'BBRELAY_TOOLCHAIN_REQUIRE_REFERENCE'
WRAPPERS = ('hull-core', 'hull-amber', 'hull-cobalt', 'hull-jade', 'hull-opal', 'hull-quartz', 'hull-slate')
VERSION = (ROOT / 'VERSION').read_text(encoding='utf-8').strip()
BBRELAY_VERSION = json.loads((ROOT / 'recipes' / 'bbrelay.json').read_text(encoding='utf-8'))['version']
SHA256 = 'a' * 64
URL = f'https://github.com/yarilc/bbrelay/releases/download/v{BBRELAY_VERSION}/bbrelay-{BBRELAY_VERSION}.tar'


def recipe_object(**overrides):
    recipe = {
        'schema': 2,
        'name': 'bbrelay',
        'version': BBRELAY_VERSION,
        'sources': [{
            'url': URL,
            'sha256': SHA256,
            'strip_components': 1,
        }],
        'path': ['bin'],
        'notes': [f'Pins bbrelay {BBRELAY_VERSION}.'],
        'check': ['bbrelay', '--version'],
        'default': True,
    }
    recipe.update(overrides)
    return recipe


def recipe_bytes(recipe=None):
    return (json.dumps(recipe or recipe_object(), indent=2) + '\n').encode('utf-8')


def mode(path):
    return stat.S_IMODE(os.stat(path).st_mode)


def path_is_trusted(path):
    uid = os.getuid()
    resolved = Path(path).resolve(strict=False)
    for candidate in (Path(path), *Path(path).parents, resolved, *resolved.parents):
        if not os.path.lexists(candidate):
            continue
        info = os.stat(candidate)
        if info.st_uid not in (0, uid) or info.st_mode & 0o022:
            return False
    return True


def trusted_temp_root():
    candidates = []
    for name in ('BBRELAY_TOOLCHAIN_TEST_TMPDIR', 'HULL_TEST_TMPDIR'):
        value = os.environ.get(name, '').strip()
        if value:
            candidates.append(Path(value))
    candidates.extend([Path(tempfile.gettempdir()), Path.home() / '.cache'])
    for candidate in candidates:
        try:
            candidate.mkdir(mode=0o700, parents=True, exist_ok=True)
        except OSError:
            continue
        if candidate.is_dir() and os.access(candidate, os.W_OK | os.X_OK) and path_is_trusted(candidate):
            return candidate
    return None


_ASSEMBLED_REFERENCES = {}


def _resolve_reference_tree(checkout):
    """Return an assembled hull-core tree when checkout is the hull monorepo."""
    if (checkout / 'agent' / 'profile.json').is_file():
        return checkout
    if not (
        (checkout / 'tools' / 'assemble.py').is_file()
        and (checkout / 'products' / 'hull-core' / 'agent' / 'profile.json').is_file()
    ):
        return checkout
    key = str(checkout.resolve())
    cached = _ASSEMBLED_REFERENCES.get(key)
    if cached is not None and (cached / 'agent' / 'profile.json').is_file():
        return cached
    dest = Path(tempfile.mkdtemp(prefix='hull-ref-'))
    os.chmod(dest, 0o700)
    atexit.register(shutil.rmtree, dest, True)
    subprocess.run(
        [sys.executable, '-I', str(checkout / 'tools' / 'assemble.py'), 'build', 'hull-core', '--output', str(dest)],
        check=True,
        capture_output=True,
        text=True,
    )
    tree = dest / 'hull-core'
    _ASSEMBLED_REFERENCES[key] = tree
    return tree


def reference_checkout():
    override = os.environ.get('HULL_REFERENCE_DIR', '').strip()
    candidates = [Path(override)] if override else []
    candidates.append(ROOT.parent / 'hull')
    for candidate in candidates:
        if (candidate / 'setup' / 'toolchains.py').is_file() and \
                (candidate / 'setup' / 'family-paths.json').is_file():
            return _resolve_reference_tree(candidate)
    return None


class BuildShTests(unittest.TestCase):
    def setUp(self):
        root = trusted_temp_root()
        if root is None:
            self.skipTest('no private trusted temporary directory; set BBRELAY_TOOLCHAIN_TEST_TMPDIR to a 0700 directory')
        self.tmp = tempfile.TemporaryDirectory(prefix='bbrelay-tc-test-', dir=str(root))
        self.addCleanup(self.tmp.cleanup)
        self.work = Path(self.tmp.name)
        os.chmod(self.work, 0o700)
        self.kit = self.work / 'bbrelay-toolchain'
        (self.kit / 'recipes').mkdir(parents=True)
        (self.kit / 'tests').mkdir()
        shutil.copy2(ROOT / 'build.sh', self.kit / 'build.sh')
        os.chmod(self.kit / 'build.sh', 0o755)
        self.home = self.work / 'home'
        self.home.mkdir(mode=0o700)
        self.write_recipe(recipe_bytes())

    def write_recipe(self, data):
        if isinstance(data, str):
            data = data.encode('utf-8')
        (self.kit / 'recipes' / 'bbrelay.json').write_bytes(data)
        return data

    def build_env(self, home=None, path=None, extra=None):
        env = {
            'PATH': path or os.environ.get('PATH', '/usr/bin:/bin'),
            'HOME': str(home or self.home),
        }
        if extra:
            env.update(extra)
        return env

    def build(self, *args, kit=None, env=None, cwd=None, timeout=30):
        return subprocess.run(
            ['bash', str((kit or self.kit) / 'build.sh'), *args],
            cwd=str(cwd or self.work),
            env=env or self.build_env(),
            capture_output=True,
            text=True,
            timeout=timeout,
        )

    def assert_refused(self, result, message, target):
        self.assertNotEqual(result.returncode, 0)
        self.assertIn(message, result.stderr)
        self.assertNotIn('--hull-toolchain add', result.stdout)
        self.assertFalse(target.exists())

    def require_reference(self):
        checkout = reference_checkout()
        if checkout is not None:
            return checkout
        message = 'no usable hull checkout for the recipe check; set HULL_REFERENCE_DIR'
        if os.environ.get(REQUIRE_REFERENCE_ENV) == '1':
            self.fail(message)
        self.skipTest(message)

    def test_help_lists_the_build_options(self):
        result = self.build('--help')
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn('--recipe-dir', result.stdout)
        self.assertIn('--no-register-hint', result.stdout)
        self.assertFalse((self.home / '.config' / 'bbrelay-toolchain').exists())

    def test_default_build_installs_the_unchanged_recipe(self):
        expected = recipe_bytes()
        result = self.build()
        self.assertEqual(result.returncode, 0, result.stderr)
        out_dir = self.home / '.config' / 'bbrelay-toolchain'
        recipe_path = out_dir / 'bbrelay.json'
        self.assertEqual(mode(out_dir), 0o700)
        self.assertEqual(mode(recipe_path), 0o644)
        self.assertEqual(recipe_path.read_bytes(), expected)
        self.assertEqual(sorted(path.name for path in out_dir.iterdir()), ['bbrelay.json'])
        self.assertIn(f'Installed the bbrelay toolchain recipe (bbrelay {BBRELAY_VERSION}).', result.stdout)
        self.assertIn(f'Recipe: {recipe_path}', result.stdout)
        self.assertIn(
            f'cd {shlex.quote(str(self.kit / "tests"))} && hull-core --hull-toolchain add {shlex.quote(str(recipe_path))}',
            result.stdout,
        )
        for wrapper in WRAPPERS:
            self.assertIn(wrapper, result.stdout)
        self.assertIn('downloads the pinned archive from GitHub', result.stdout)
        self.assertIn('--hull-toolchain add', result.stdout)

    def test_installed_recipe_passes_the_hull_core_check(self):
        checkout = self.require_reference()
        out_dir = self.work / 'installed'
        result = self.build('--recipe-dir', str(out_dir))
        self.assertEqual(result.returncode, 0, result.stderr)
        check_cwd = self.work / 'check-cwd'
        check_home = self.work / 'check-home'
        check_cwd.mkdir(mode=0o700)
        check_home.mkdir(mode=0o700)
        env = {key: value for key, value in os.environ.items()
               if not key.startswith(('HULL_', 'XDG_', 'BBRELAY_'))}
        env['HOME'] = str(check_home)
        checked = subprocess.run(
            [sys.executable, '-I', str(checkout / 'setup' / 'toolchains.py'), 'check', str(out_dir / 'bbrelay.json')],
            cwd=str(check_cwd),
            env=env,
            capture_output=True,
            text=True,
        )
        self.assertEqual(checked.returncode, 0, checked.stderr)
        self.assertIn(f'Toolchain recipe bbrelay {BBRELAY_VERSION} passes the check.', checked.stdout)

    def test_committed_recipe_builds_unchanged_and_passes_the_hull_core_check(self):
        checkout = self.require_reference()
        committed = ROOT / 'recipes' / 'bbrelay.json'
        out_dir = self.work / 'committed-output'
        result = self.build('--recipe-dir', str(out_dir), kit=ROOT, cwd=self.work)
        self.assertEqual(result.returncode, 0, result.stderr)
        recipe_path = out_dir / 'bbrelay.json'
        self.assertEqual(mode(out_dir), 0o700)
        self.assertEqual(recipe_path.read_bytes(), committed.read_bytes())
        check_cwd = self.work / 'committed-check-cwd'
        check_home = self.work / 'committed-check-home'
        check_cwd.mkdir(mode=0o700)
        check_home.mkdir(mode=0o700)
        env = {key: value for key, value in os.environ.items()
               if not key.startswith(('HULL_', 'XDG_', 'BBRELAY_'))}
        env['HOME'] = str(check_home)
        checked = subprocess.run(
            [sys.executable, '-I', str(checkout / 'setup' / 'toolchains.py'), 'check', str(recipe_path)],
            cwd=str(check_cwd), env=env, capture_output=True, text=True,
        )
        self.assertEqual(checked.returncode, 0, checked.stderr)
        self.assertIn(f'Toolchain recipe bbrelay {BBRELAY_VERSION} passes the check.', checked.stdout)

    def test_no_register_hint_suppresses_paths_and_commands(self):
        result = self.build('--no-register-hint')
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual((self.home / '.config' / 'bbrelay-toolchain' / 'bbrelay.json').read_bytes(), recipe_bytes())
        self.assertIn(f'Installed the bbrelay toolchain recipe (bbrelay {BBRELAY_VERSION}).', result.stdout)
        self.assertNotIn('--hull-toolchain add', result.stdout)
        self.assertNotIn('Recipe:', result.stdout)
        self.assertNotIn('downloads the pinned archive', result.stdout)

    def test_xdg_config_home_and_quoted_explicit_recipe_dir(self):
        xdg = self.work / 'xdg'
        xdg.mkdir(mode=0o700)
        result = self.build(env=self.build_env(extra={'XDG_CONFIG_HOME': str(xdg)}))
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual((xdg / 'bbrelay-toolchain' / 'bbrelay.json').read_bytes(), recipe_bytes())

        target = self.work / "operator's recipes"
        result = self.build('--recipe-dir', str(target))
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(mode(target), 0o700)
        self.assertEqual((target / 'bbrelay.json').read_bytes(), recipe_bytes())
        quoted_path = shlex.quote(str(target / 'bbrelay.json'))
        self.assertIn(f'operator\'"\'"\'s recipes/bbrelay.json', result.stdout)
        self.assertIn(f'hull-core --hull-toolchain add {quoted_path}', result.stdout)

    def test_rebuild_replaces_a_stale_recipe_atomically(self):
        target = self.work / 'existing'
        target.mkdir(mode=0o700)
        os.chmod(target, 0o755)
        stale = target / 'bbrelay.json'
        stale.write_bytes(b'{"stale": true}\n')
        stale_inode = stale.stat().st_ino
        result = self.build('--recipe-dir', str(target))
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(mode(target), 0o700)
        self.assertEqual(stale.read_bytes(), recipe_bytes())
        self.assertNotEqual(stale.stat().st_ino, stale_inode)
        self.assertEqual(sorted(path.name for path in target.iterdir()), ['bbrelay.json'])

    def test_recipe_dir_inside_the_kit_is_refused(self):
        for target in (self.kit, self.kit / 'out'):
            with self.subTest(target=target.name):
                result = self.build('--recipe-dir', str(target))
                self.assertNotEqual(result.returncode, 0)
                self.assertIn('inside the kit', result.stderr)
                self.assertNotIn('--hull-toolchain add', result.stdout)
        self.assertFalse((self.kit / 'out').exists())
        self.assertFalse((self.kit / 'bbrelay.json').exists())

    def test_group_or_world_writable_ancestor_is_refused(self):
        for index, bad_mode in enumerate((0o775, 0o757)):
            with self.subTest(mode=oct(bad_mode)):
                shared = self.work / f'shared-{index}'
                shared.mkdir(mode=0o700)
                os.chmod(shared, bad_mode)
                target = shared / 'recipes'
                result = self.build('--recipe-dir', str(target))
                self.assert_refused(result, 'unsafe directory permissions', target)
                self.assertIn('chmod 700', result.stderr)

    def test_malformed_recipe_is_refused_without_writing(self):
        cases = [
            ('not-json', b'{not json', 'cannot read'),
            ('url-version', recipe_bytes(recipe_object(
                version='9.9.9',
                sources=[{
                    'url': f'https://github.com/yarilc/bbrelay/releases/download/v{BBRELAY_VERSION}/bbrelay-{BBRELAY_VERSION}.tar',
                    'sha256': SHA256,
                    'strip_components': 1,
                }],
            )), 'does not match URL version'),
            ('bad-sha', recipe_bytes(recipe_object(sources=[{
                'url': URL,
                'sha256': '1234',
                'strip_components': 1,
            }])), '64 lowercase hexadecimal digits'),
            ('wrong-url', recipe_bytes(recipe_object(sources=[{
                'url': f'https://example.invalid/releases/download/v{BBRELAY_VERSION}/bbrelay-{BBRELAY_VERSION}.tar',
                'sha256': SHA256,
                'strip_components': 1,
            }])), f'URL for version {BBRELAY_VERSION}'),
        ]
        for name, data, message in cases:
            with self.subTest(case=name):
                self.write_recipe(data)
                target = self.work / f'out-{name}'
                result = self.build('--recipe-dir', str(target))
                self.assert_refused(result, message, target)
                if name == 'url-version':
                    self.assertIn('9.9.9', result.stderr)
                    self.assertIn(BBRELAY_VERSION, result.stderr)
                if name == 'bad-sha':
                    self.assertIn('SHA-256', result.stderr)

    def test_missing_recipe_is_refused_without_writing(self):
        (self.kit / 'recipes' / 'bbrelay.json').unlink()
        target = self.work / 'missing-recipe-out'
        result = self.build('--recipe-dir', str(target))
        self.assert_refused(result, 'cannot read', target)

    def test_root_is_refused_before_writing(self):
        fake_bin = self.work / 'fake-bin'
        fake_bin.mkdir(mode=0o700)
        fake_id = fake_bin / 'id'
        fake_id.write_text('#!/bin/sh\necho 0\n', encoding='utf-8')
        os.chmod(fake_id, 0o755)
        env = self.build_env(path=f"{fake_bin}:{os.environ.get('PATH', '/usr/bin:/bin')}")
        target = self.home / '.config' / 'bbrelay-toolchain'
        result = self.build(env=env)
        self.assert_refused(result, 'run build.sh as your own user', target)

    def test_unknown_argument_is_refused(self):
        target = self.home / '.config' / 'bbrelay-toolchain'
        result = self.build('--mirror-default')
        self.assert_refused(result, 'unknown argument', target)

    def test_build_without_network_or_podman_tools(self):
        marker = self.work / 'tool-ran'
        fake_bin = self.work / 'no-tools'
        fake_bin.mkdir(mode=0o700)
        for name in ('podman', 'curl', 'wget'):
            tool = fake_bin / name
            tool.write_text(f'#!/bin/sh\necho {name} >> {shlex.quote(str(marker))}\nexit 99\n', encoding='utf-8')
            os.chmod(tool, 0o755)
        env = self.build_env(path=f"{fake_bin}:{os.environ.get('PATH', '/usr/bin:/bin')}")
        result = self.build(env=env)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertFalse(marker.exists())
        self.assertTrue((self.home / '.config' / 'bbrelay-toolchain' / 'bbrelay.json').is_file())

    def test_kit_below_a_subdirectory_registers_from_the_kit(self):
        kits = self.work / 'kits'
        kits.mkdir(mode=0o700)
        kit = kits / 'bbrelay-toolchain'
        self.kit.rename(kit)
        result = self.build(kit=kit)
        self.assertEqual(result.returncode, 0, result.stderr)
        recipe_path = self.home / '.config' / 'bbrelay-toolchain' / 'bbrelay.json'
        self.assertIn(
            f'cd {shlex.quote(str(kit))} && hull-core --hull-toolchain add {shlex.quote(str(recipe_path))}',
            result.stdout,
        )

    def test_kit_directly_under_home_without_tests_is_refused(self):
        fake_home = self.work / 'fake-home'
        fake_home.mkdir(mode=0o700)
        kit = fake_home / f'bbrelay-toolchain-v{VERSION}'
        (kit / 'recipes').mkdir(parents=True)
        shutil.copy2(ROOT / 'build.sh', kit / 'build.sh')
        (kit / 'recipes' / 'bbrelay.json').write_bytes(recipe_bytes())
        target = fake_home / '.config' / 'bbrelay-toolchain'
        result = self.build(kit=kit, env=self.build_env(home=fake_home))
        self.assert_refused(result, f'the kit has no tests directory ({kit / "tests"})', target)
        self.assertIn('move the kit into a subdirectory', result.stderr)


if __name__ == '__main__':
    unittest.main()
