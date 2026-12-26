"""Release metadata checks: VERSION, CHANGELOG, release manifest and smoke record."""

import json
from pathlib import Path
import re
import unittest

KIT = Path(__file__).resolve().parents[1]


class ReleaseMetadataTests(unittest.TestCase):
    def setUp(self):
        raw = (KIT / 'VERSION').read_bytes()
        self.assertRegex(raw.decode('ascii'), r'\A\d+\.\d+\.\d+\n\Z')
        self.version = raw.decode('ascii').strip()

    def test_changelog_has_version_section(self):
        changelog = (KIT / 'CHANGELOG.md').read_text(encoding='utf-8')
        self.assertRegex(changelog, rf'(?m)^## \[{re.escape(self.version)}\] - \d{{4}}-\d{{2}}-\d{{2}}$')

    def test_release_manifest_names_the_smoke_script(self):
        manifest = json.loads((KIT / 'release.json').read_text(encoding='utf-8'))
        self.assertEqual(manifest, {
            'name': 'bbrelay-toolchain',
            'smoke': ['tests/smoke-bbrelay.sh'],
        })
        smoke = KIT / manifest['smoke'][0]
        self.assertTrue(smoke.is_file())
        self.assertTrue(smoke.stat().st_mode & 0o111)

    def test_release_smoke_record_is_ready_for_the_first_release(self):
        record = json.loads((KIT / 'release-smoke.json').read_text(encoding='utf-8'))
        self.assertEqual(record['version'], self.version)
        self.assertIsInstance(record['runs'], list)
        for run in record['runs']:
            self.assertIn(run['arch'], ('x86_64', 'aarch64'))
            self.assertIsInstance(run['commit'], str)
            self.assertRegex(run['commit'], r'\A[0-9a-f]{40}\Z')
            for field in ('date', 'operator'):
                self.assertIsInstance(run[field], str)
                self.assertTrue(run[field].strip())
            self.assertIsInstance(run['tests'], dict)


if __name__ == '__main__':
    unittest.main()
