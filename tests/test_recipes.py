"""Tests for the committed schema 2 bbrelay recipe and its hull check."""

import atexit
import copy
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]
RECIPE = ROOT / 'recipes' / 'bbrelay.json'
VALIDATION = ROOT / 'docs' / 'validation.md'
REQUIRE_REFERENCE_ENV = 'BBRELAY_TOOLCHAIN_REQUIRE_REFERENCE'
URL_TEMPLATE = 'https://github.com/yarilc/bbrelay/releases/download/v{version}/bbrelay-{version}.tar'
PIN_SECTION = '## Release v0.4.0 pin verification and admission (2027-01-02)'


def load_recipe(path=RECIPE):
    return json.loads(path.read_text(encoding='utf-8'))


def recipe_url(version):
    return URL_TEMPLATE.format(version=version)


def url_version_problem(recipe):
    """Return why the recipe URL does not match its version, or None when it does."""
    version = recipe.get('version')
    sources = recipe.get('sources')
    if not isinstance(sources, list) or len(sources) != 1 or not isinstance(sources[0], dict):
        return f'recipe version {version} must name exactly one source'
    url = sources[0].get('url')
    expected = recipe_url(version)
    if url == expected:
        return None
    match = re.search(r'/releases/download/v([^/]+)/bbrelay-([^/]+)\.tar$', url or '')
    if match:
        url_version = match.group(1) if match.group(1) != version else match.group(2)
        if url_version != version:
            return f'recipe version {version} does not match URL version {url_version} in {url}'
    return f'recipe URL for version {version} must be {expected}; got {url!r}'


def reference_checkout(env=None, kit=ROOT):
    """(checkout, None) for a hull checkout, else (None, reason)."""
    env = os.environ if env is None else env
    candidates = []
    override = env.get('HULL_REFERENCE_DIR', '').strip()
    if override:
        candidates.append(Path(override))
    candidates.append(kit.parent / 'hull')
    reasons = []
    for candidate in candidates:
        if not (candidate / 'setup' / 'toolchains.py').is_file():
            reasons.append(f'{candidate} is not a hull checkout')
        elif not (candidate / 'setup' / 'family-paths.json').is_file():
            reasons.append(f'{candidate} does not support schema 2 recipes')
        else:
            return candidate, None
    return None, '; '.join(reasons)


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


def require_reference(testcase, env=None, kit=ROOT):
    env = os.environ if env is None else env
    checkout, reason = reference_checkout(env, kit)
    if checkout is not None:
        return _resolve_reference_tree(checkout)
    message = f'no usable hull checkout for the recipe check: {reason}; set HULL_REFERENCE_DIR'
    if env.get(REQUIRE_REFERENCE_ENV) == '1':
        testcase.fail(message)
    testcase.skipTest(message)


class RecipeContentTests(unittest.TestCase):
    def test_recipe_fields_and_session_settings(self):
        recipe = load_recipe()
        self.assertEqual(recipe, {
            'schema': 2,
            'name': 'bbrelay',
            'version': '0.4.0',
            'sources': [{
                'url': recipe_url('0.4.0'),
                'sha256': '8be736e5bc43d6c5cdcccc28473b2c3c689bbb3cb058bced993c28f9fa6ee8d0',
                'strip_components': 1,
            }],
            'path': ['bin'],
            'notes': [
                'Pins the bbrelay v0.4.0 release from '
                'https://github.com/yarilc/bbrelay/releases/tag/v0.4.0.',
                'bbrelay setup and commands: https://github.com/yarilc/bbrelay#readme',
            ],
            'check': ['bbrelay', '--version'],
            'default': True,
        })
        for forbidden in ('env', 'state', 'registries', 'requires'):
            self.assertNotIn(forbidden, recipe)
        for note in recipe['notes']:
            self.assertLessEqual(len(note), 300)
        self.assertTrue(any('bbrelay v0.4.0' in note for note in recipe['notes']))
        self.assertTrue(any('https://github.com/yarilc/bbrelay#readme' in note for note in recipe['notes']))

    def test_url_and_version_agree_and_disagreement_names_both_versions(self):
        recipe = load_recipe()
        self.assertIsNone(url_version_problem(recipe))
        changed = copy.deepcopy(recipe)
        changed['version'] = '9.9.9'
        problem = url_version_problem(changed)
        self.assertIsNotNone(problem)
        self.assertIn('9.9.9', problem)
        self.assertIn(recipe['version'], problem)

    def test_sha256_matches_the_validation_record(self):
        recipe = load_recipe()
        digest = recipe['sources'][0]['sha256']
        self.assertRegex(digest, r'^[0-9a-f]{64}$')
        validation = VALIDATION.read_text(encoding='utf-8')
        self.assertIn(PIN_SECTION, validation)
        section = validation.split(PIN_SECTION, 1)[1].split('\n## ', 1)[0]
        record_digests = set(re.findall(r'(?<![0-9a-f])[0-9a-f]{64}(?![0-9a-f])', section))
        self.assertEqual(record_digests, {digest})
        self.assertIn(f'{digest}  bbrelay-0.4.0.tar', section)
        self.assertIn('rebuilt', section)

    def test_repo_text_files_use_lf_and_no_bom(self):
        patterns = ('.gitignore', '.gitattributes', 'build.sh', 'build.ps1', 'README.md', 'CHANGELOG.md',
                    'recipes/*.json', 'tests/*.py', 'tests/*.sh', 'tests/*.ps1')
        checked = 0
        for pattern in patterns:
            for path in sorted(ROOT.glob(pattern)):
                if not path.is_file():
                    continue
                checked += 1
                raw = path.read_bytes()
                self.assertNotIn(b'\r', raw, f'CRLF in {path.relative_to(ROOT)}')
                self.assertFalse(raw.startswith(b'\xef\xbb\xbf'), f'BOM in {path.relative_to(ROOT)}')
        self.assertGreaterEqual(checked, 8)


class ReferenceCheckTests(unittest.TestCase):
    def run_check(self, checkout):
        work = Path(tempfile.mkdtemp(prefix='bbrelay-tc-check-'))
        self.addCleanup(shutil.rmtree, str(work), ignore_errors=True)
        recipes, cwd, home = work / 'recipes', work / 'cwd', work / 'home'
        for directory in (recipes, cwd, home):
            directory.mkdir(mode=0o700)
        recipe = recipes / 'bbrelay.json'
        recipe.write_bytes(RECIPE.read_bytes())
        recipe.chmod(0o644)
        env = {key: value for key, value in os.environ.items()
               if not key.startswith(('HULL_', 'XDG_', 'BBRELAY_'))}
        env['HOME'] = str(home)
        return subprocess.run(
            [sys.executable, '-I', str(checkout / 'setup' / 'toolchains.py'), 'check', str(recipe)],
            cwd=str(cwd), env=env, capture_output=True, text=True,
        )

    def test_committed_recipe_passes_hull_core_check(self):
        checkout = require_reference(self)
        result = self.run_check(checkout)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn('Toolchain recipe bbrelay 0.4.0 passes the check.', result.stdout)


class ReferenceDiscoveryTests(unittest.TestCase):
    class Recorder:
        def __init__(self):
            self.calls = []

        def skipTest(self, message):  # noqa: N802
            self.calls.append(('skip', message))

        def fail(self, message):
            self.calls.append(('fail', message))

    def setUp(self):
        self.work = Path(tempfile.mkdtemp(prefix='bbrelay-tc-ref-'))
        self.addCleanup(shutil.rmtree, str(self.work), ignore_errors=True)
        self.kit = self.work / 'bbrelay-toolchain'
        self.kit.mkdir()

    def checkout(self, name, schema2=True):
        path = self.work / name
        (path / 'setup').mkdir(parents=True)
        (path / 'setup' / 'toolchains.py').write_text('', encoding='utf-8')
        if schema2:
            (path / 'setup' / 'family-paths.json').write_text('{}', encoding='utf-8')
        return path

    def test_override_comes_before_the_sibling(self):
        sibling = self.checkout('hull')
        override = self.checkout('elsewhere')
        self.assertEqual(reference_checkout({'HULL_REFERENCE_DIR': str(override)}, self.kit),
                         (override, None))
        self.assertEqual(reference_checkout({}, self.kit), (sibling, None))

    def test_missing_checkout_skips_or_fails_under_the_gate(self):
        for env, kind in (({}, 'skip'), ({REQUIRE_REFERENCE_ENV: '1'}, 'fail')):
            with self.subTest(gate=kind):
                recorder = self.Recorder()
                self.assertIsNone(require_reference(recorder, env, self.kit))
                self.assertEqual(recorder.calls[0][0], kind)
                self.assertIn('is not a hull checkout', recorder.calls[0][1])
                self.assertIn('set HULL_REFERENCE_DIR', recorder.calls[0][1])

    def test_checkout_without_schema_support_is_unsupported(self):
        self.checkout('hull', schema2=False)
        recorder = self.Recorder()
        require_reference(recorder, {REQUIRE_REFERENCE_ENV: '1'}, self.kit)
        self.assertEqual(recorder.calls[0][0], 'fail')
        self.assertIn('does not support schema 2', recorder.calls[0][1])


if __name__ == '__main__':
    unittest.main()
