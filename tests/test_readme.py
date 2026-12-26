"""Checks that README.md matches VERSION, the recipe and the build scripts."""

import json
from pathlib import Path
import re
import unittest

ROOT = Path(__file__).resolve().parents[1]
README = (ROOT / 'README.md').read_text(encoding='utf-8')
VERSION = (ROOT / 'VERSION').read_text(encoding='utf-8').strip()
RECIPE = json.loads((ROOT / 'recipes' / 'bbrelay.json').read_text(encoding='utf-8'))
KIT = 'bbrelay-toolchain'


class ReadmeTests(unittest.TestCase):
    def test_archive_names_and_download_paths_match_version(self):
        for suffix in ('tar.gz', 'zip'):
            archive = f'{KIT}-v{VERSION}.{suffix}'
            self.assertIn(archive, README)
            self.assertIn(f'https://github.com/yarilc/{KIT}/releases/download/v{VERSION}/{archive}', README)
        archive_versions = set(re.findall(rf'{KIT}-v(\d+\.\d+\.\d+)\.(?:tar\.gz|zip)', README))
        self.assertEqual(archive_versions, {VERSION})
        download_versions = set(re.findall(rf'/{KIT}/releases/download/v(\d+\.\d+\.\d+)/', README))
        self.assertEqual(download_versions, {VERSION})
        self.assertIn(f'{KIT}-v{VERSION}.tar.gz', (ROOT / 'README.md').read_text(encoding='utf-8'))

    def test_pinned_bbrelay_version_and_url_match_recipe(self):
        self.assertEqual(RECIPE['name'], 'bbrelay')
        self.assertEqual(RECIPE['version'], '0.1.0')
        source_url = RECIPE['sources'][0]['url']
        self.assertEqual(source_url,
                         f'https://github.com/yarilc/bbrelay/releases/download/v{RECIPE["version"]}/'
                         f'bbrelay-{RECIPE["version"]}.tar')
        self.assertIn(RECIPE['version'], README)
        self.assertIn(f'bbrelay-{RECIPE["version"]}.tar', README)
        self.assertIn(f'https://github.com/yarilc/bbrelay/releases/tag/v{RECIPE["version"]}', README)
        self.assertIn(source_url, README)
        self.assertIn(RECIPE['sources'][0]['sha256'], README)
        self.assertIn('https://github.com/yarilc/bbrelay#readme', README)

    def test_build_options_paths_and_commands_are_documented(self):
        for text in (
            '--recipe-dir',
            '--no-register-hint',
            '-RecipeDir',
            '-NoRegisterHint',
            '${XDG_CONFIG_HOME:-$HOME/.config}/bbrelay-toolchain',
            r'%LOCALAPPDATA%\bbrelay-toolchain',
            'hull-core --hull-toolchain add',
            '--hull-toolchain restore',
            './build.sh',
            r'.\build.ps1',
        ):
            with self.subTest(text=text):
                self.assertIn(text, README)
        for wrapper in ('hull-core', 'hull-amber', 'hull-cobalt', 'hull-jade',
                        'hull-opal', 'hull-quartz', 'hull-slate'):
            with self.subTest(wrapper=wrapper):
                self.assertIn(wrapper, README)

    def test_platform_release_install_sections(self):
        headings = (
            '### Linux and WSL2',
            '### macOS (Apple Silicon Podman Machine)',
            '### Windows (Podman Machine)',
        )
        starts = {heading: README.index(heading + '\n') for heading in headings}
        windows_end = README.index('\n### Managing the toolchain\n', starts[headings[2]])
        sections = {}
        for heading in headings:
            start = starts[heading]
            later = [position for position in starts.values() if position > start]
            end = min(later) if later else windows_end
            if heading == headings[2]:
                end = windows_end
            sections[heading] = README[start:end]
        for heading, section in sections.items():
            with self.subTest(heading=heading):
                self.assertIn('#### Install from a release', section)
                self.assertIn(f'https://github.com/yarilc/{KIT}/releases/download/v{VERSION}/SHA256SUMS',
                              section)
                self.assertIn('gh attestation verify', section)
                self.assertIn(f'yarilc/{KIT}/.github/workflows/release.yml', section)
        self.assertIn(f'{KIT}-v{VERSION}.tar.gz', sections[headings[0]])
        self.assertIn('sha256sum -c -', sections[headings[0]])
        self.assertIn('./build.sh', sections[headings[0]])
        self.assertIn(f'{KIT}-v{VERSION}.tar.gz', sections[headings[1]])
        self.assertIn('shasum -a 256 -c -', sections[headings[1]])
        self.assertIn('./build.sh', sections[headings[1]])
        self.assertIn(f'{KIT}-v{VERSION}.zip', sections[headings[2]])
        self.assertIn('Get-FileHash', sections[headings[2]])
        self.assertIn('Expand-Archive', sections[headings[2]])
        self.assertIn(r'.\build.ps1', sections[headings[2]])

    def test_upgrade_and_rollback_start_from_a_new_board(self):
        start = README.index('## Upgrading and rolling back\n')
        end = README.index('\n## ', start + 1)
        section = README[start:end]
        self.assertIn('**Upgrade:**', section)
        self.assertIn('**Roll back:**', section)
        self.assertGreaterEqual(section.count('.bbrelay/'), 2)
        self.assertGreaterEqual(section.count('bbrelay init'), 2)
        flat = ' '.join(section.split())
        self.assertGreaterEqual(flat.count('between units, with no assignment open'), 2)
        self.assertIn('receive the new CLI live', flat)
        self.assertIn('refuses the old board', flat)
        self.assertIn('receive the previous CLI live', flat)
        self.assertIn('refuses the current board', flat)
        self.assertGreaterEqual(flat.count('the sessions join the new board again'), 2)
        self.assertGreaterEqual(flat.count('the coordinator queues the open units again'), 2)

    def test_maintainer_checks_are_documented(self):
        for text in (
            f'git clone https://github.com/yarilc/{KIT}.git',
            'BBRELAY_TOOLCHAIN_REQUIRE_REFERENCE=1',
            'HULL_REFERENCE_DIR',
            'BBRELAY_TOOLCHAIN_TEST_TMPDIR',
            'tests/smoke-bbrelay.sh',
            r'tests\build_ps1_tests.ps1',
            'release-smoke.json',
        ):
            with self.subTest(text=text):
                self.assertIn(text, README)


if __name__ == '__main__':
    unittest.main()
