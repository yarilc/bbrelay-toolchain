# Validation record

## Release v0.4.0 publication (2027-01-02)

| Check | Result |
| --- | --- |
| Hosted CI run `53341285808` on `faa18d6` (`main`) | `completed` / `success`; `verify` succeeded. |
| `package_kit.py --check-smoke v0.4.0` at `faa18d6` | `x86_64` and `aarch64` confirmed at `d5377bfe761797f1d92b6711447cdf6522cdb289`. |
| Annotated tag `v0.4.0` (`4f36e32a` -> `faa18d6`) | GitHub Git API confirms the annotated tag and target commit. |
| Hosted `Release` workflow run `53341470689` | `completed` / `success`; `verify / verify` and `release` succeeded. |
| Published GitHub Release `bbrelay-toolchain v0.4.0` (`2027-01-02T18:46:59Z`) | Non-draft, non-prerelease. |
| `bbrelay-toolchain-v0.4.0.tar.gz` (12830 bytes) | SHA-256 `6578b01c956248288ec620bca6fb4f3cbf39dbfdc6c48eccc81fd5df66139f83` (matches local deterministic dry run at `SOURCE_DATE_EPOCH=1798915373`). |
| `bbrelay-toolchain-v0.4.0.zip` (40708 bytes) | SHA-256 `3bde862bb551c36b25017c92b3ed8622800496e09622b1dce62244801c666da4` (matches local deterministic dry run at `SOURCE_DATE_EPOCH=1798915373`). |
| `SHA256SUMS` (193 bytes) | SHA-256 `c735fb0cb0bb1f618a27d6af87ebab7df565c4f3714a981c20c40df447621316` (exact match; `sha256sum -c SHA256SUMS` reported both archives `OK`). |
| Build provenance attestation (`https://slsa.dev/provenance/v1`) | Verified through the GitHub attestations API across all 3 subjects with matching SHA-256 digests. |
| Release notes body | Exact byte-for-byte match with `package_kit.py --extract-notes 0.4.0` (1628 bytes). |

## Release v0.4.0 preparation (2027-01-02)

Environment: Linux `aarch64`, host Python 3.11.2, OpenSpec 2.4.1; host unit
tests used fresh private `0700` temporary directories (removed afterwards)
with `TMPDIR`, `HOME`, `BBRELAY_TOOLCHAIN_TEST_TMPDIR`, `HULL_TEST_TMPDIR`,
`HULL_REFERENCE_DIR=<workspace>/hull`, `BBRELAY_TOOLCHAIN_REQUIRE_REFERENCE=1`,
and `BBRELAY_RELEASE_ARCHIVE=<downloaded bbrelay-0.4.0.tar>`; PowerShell
checks ran offline in cached `localhost/powershell:1.1.0` with
`--network=none --pull=never --user 1000:1000`, a read-only checkout, and a
private `0700` subdirectory under `/work` tmpfs.

| Check | Result |
| --- | --- |
| Independent pin verification | Pass: downloaded `bbrelay-0.4.0.tar` (143360 bytes) and `SHA256SUMS` (84 bytes); `sha256sum -c SHA256SUMS` reported `bbrelay-0.4.0.tar: OK`; rebuilt the archive from tag `v0.4.0` (commit `10c423e40afb0e129d5ac9ecc6f7622f4f6e329a`) with `python3 -I -B tools/pack.py`; `cmp` exited 0 and both archives had SHA-256 `8be736e5bc43d6c5cdcccc28473b2c3c689bbb3cb058bced993c28f9fa6ee8d0`. |
| Full unit suite with the real archive: `BBRELAY_TOOLCHAIN_REQUIRE_REFERENCE=1 BBRELAY_RELEASE_ARCHIVE=<downloaded bbrelay-0.4.0.tar> python3 -I -B -m unittest discover -s tests -v` | Pass: `Ran 45 tests in 6.661s`, `OK`, 0 skips (exit 0); temporary directories removed and `find . -name __pycache__` empty. |
| Forced fixture smoke suite: `BBRELAY_SMOKE_TEST_FIXTURE=1 python3 -I -B -m unittest discover -s tests -p test_smoke.py -v` | Pass: `Ran 9 tests in 3.372s`, `OK`, 0 skips (including `test_missing_vibe_skill_folder_fails` and `test_missing_leave_skill_fails`). |
| `tests/build_ps1_tests.ps1` and PSScriptAnalyzer 1.25.0 offline in `localhost/powershell:1.1.0` | Pass: `Passed: 12, failed: 0, skipped: 1` (Windows-only UNC case), exit 0; `HULL_POWERSHELL_IMAGE=localhost/powershell:1.1.0 bash ../hull/tools/powershell.sh .` exit 0 with no PSScriptAnalyzer findings. |
| Shell scripts: `bash -n build.sh tests/smoke-bbrelay.sh` and pinned ShellCheck image `docker.io/koalaman/shellcheck@sha256:f619045892a01fc24fca1f0e496db18fc4f8db6f71bd691d3042ad33bfac6514` | `bash -n build.sh tests/smoke-bbrelay.sh` exited 0; pinned ShellCheck image unavailable locally offline (`podman image exists` exited 1). |
| `python3 -I -B .github/scripts/package_kit.py --check-version` | Pass: `bbrelay-toolchain 0.4.0` (exit 0). |
| `python3 -I -B .github/scripts/package_kit.py --check-tag v0.4.0` | Pass: `bbrelay-toolchain v0.4.0` (exit 0). |
| `python3 -I -B .github/scripts/package_kit.py --report-smoke` | Exit 0: `note: release-smoke.json does not confirm v0.4.0: x86_64: no run recorded \| aarch64: no run recorded`. |
| `python3 -I -B .github/scripts/package_kit.py --extract-notes 0.4.0` | Pass: printed the `0.4.0` section body starting `### Changed` with no `## ` heading, 1628 bytes (exit 0). |
| Packaging dry run: `python3 -I -B .github/scripts/package_kit.py --tag v0.4.0 --output-dir <private tmp>` and `sha256sum -c SHA256SUMS` | Pass: `Packaged bbrelay-toolchain-v0.4.0.tar.gz and bbrelay-toolchain-v0.4.0.zip (7 files)`; both `OK`. `SHA256SUMS`: `74bcced8b93dabdff776b606a20d2b79df6ef43b7638aeb78bcf287a11498da6  bbrelay-toolchain-v0.4.0.tar.gz` (12827 bytes) and `292cb041970c1b8f7bf21bc3fa89ece30a782e4d3e4c635465da3aa1317b06f5  bbrelay-toolchain-v0.4.0.zip` (40708 bytes); output directory removed. |
| `python3 -I -B ../hull/tools/update-check.py inventory` | Pass: `bbrelay (kits): version=0.4.0`; `Inventory gaps` and `Copies that differ` empty (exit 0). |
| `python3 -I -B ../hull/tools/update-check.py check --input bbrelay` | Pass: version `0.4.0`, `keep: nothing newer`; `Inventory gaps: None.`; `Copies that differ: None.` (exit 0). |
| `python3 -I -B ../hull/tools/legacy-names.py .` | Pass (exit 0, no output). |
| `openspec validate --all --strict` | Pass: `1 passed, 0 failed (1 items)`, exit 0. |
| `git diff --check main` | Pass (exit 0). |
| Markdown links, anchors and GFM table cells for `README.md`, `CHANGELOG.md`, `AGENTS.md` and `docs/validation.md` | Pass: `checked 4 files; problems 0`, exit 0. |
| `python3 -I -B .github/scripts/privacy.py staged` and `python3 -I -B .github/scripts/privacy.py check --ref HEAD` | Pass (exit 0): `privacy.py staged` passed before each commit; `privacy.py check --ref HEAD` passed after commit 1 (`1773d2f`); the post-record-commit result is in the runner's report. |

Real `x86_64` and `aarch64` operator smoke runs recorded in
`release-smoke.json` remain pending before tagging `v0.4.0`.

## Release v0.4.0 pin verification and admission (2027-01-02)

- **Release:** `bbrelay` `v0.4.0`, published at `2027-01-02T12:55:46Z`;
  final release, not draft or pre-release, not withdrawn, no younger fix.
- **Changelog review:** release notes reviewed (Mistral Vibe `mistral-vibe`
  harness support and `.vibe/skills/`, `bbrelay heartbeat` with status notes
  and coordinator `--stale` / exit code `5`, hardened worker wait loop, and
  CLI/README alignment): no breaking changes (`BOARD_FORMAT = 1` unchanged),
  no new network endpoints, Python 3.9+ unchanged, MIT license unchanged, no
  advisories.
- **Admission (design D5):** admitted under the bounded
  `wait_exempt_below: "1.0.0"` exemption: the 36-hour public-release wait
  does not apply before `1.0.0`, the exemption ends at `1.0.0`, and every
  other condition of the upstream update admission policy holds.
- **Independent verification:** the downloaded GitHub Release
  `bbrelay-0.4.0.tar`, its `SHA256SUMS` line, and the archive rebuilt from
  tag `v0.4.0` (commit `10c423e40afb0e129d5ac9ecc6f7622f4f6e329a`) with
  `python3 -I -B tools/pack.py` are byte-identical with the single SHA-256
  (`sha256sum -c SHA256SUMS` reported `bbrelay-0.4.0.tar: OK`):

```text
8be736e5bc43d6c5cdcccc28473b2c3c689bbb3cb058bced993c28f9fa6ee8d0  bbrelay-0.4.0.tar
```

## align-cli-kits-docs-and-specs (2026-12-31)

Maintenance change on branch `align-cli-kits-docs-and-specs`: it aligns the
spec, the smoke test and its fixture with `bbrelay` `0.3.0` (six bbrelay
skills, including `bbrelay-leave`), aligns `build.sh`, `README.md` and the spec
with the renamed `hull` monorepo and its platform guides, and records the
`kit-ref-9` adoption. The bbrelay pin, the recipe, the build output, `VERSION`
(`0.3.0`) and the release archive file list do not change.

### Environment

- Linux `aarch64`, Python 3.11.2, OpenSpec 2.4.1, rootless Podman without
  network for the test containers.
- Host unit tests ran in a fresh private `0700` directory under the workspace
  `.scratch/<topic>/`, with `TMPDIR`, `HULL_TEST_TMPDIR`,
  `BBRELAY_TOOLCHAIN_TEST_TMPDIR`, `HULL_REFERENCE_DIR=<workspace>/hull` and
  `BBRELAY_TOOLCHAIN_REQUIRE_REFERENCE=1`.
- PowerShell tests ran offline in `localhost/powershell:1.1.0` (PowerShell
  7.6.11, non-root `ubuntu` user, read-only kit, private `0700` tmpfs subdir);
  PSScriptAnalyzer 1.25.0 ran through `hull/tools/powershell.sh` with
  `HULL_POWERSHELL_IMAGE=localhost/powershell:1.1.0`.
- The test suites ran from prepared scripts that each wrote their own log;
  every result below was checked directly against its log.

### Changes

- `openspec/specs/bbrelay-toolchain/spec.md`: updated line 5 (`## Purpose`) to
  name the bbrelay skills (the five role skills and `bbrelay-leave`) and the
  Hull products. Requirement deltas live in
  `openspec/changes/align-cli-kits-docs-and-specs/specs/bbrelay-toolchain/spec.md`.
- `build.sh`: `check_trusted_dir` docstring names `hull/setup/common.py:trusted()`.
- `tests/test_smoke.py`: fixture CLI and toolchain follow `bbrelay` `0.3.0`
  (six skills, `bbrelay skills in ...` output, fixture-only
  `BBRELAY_FIXTURE_OMIT_SKILL`), plus `test_missing_leave_skill_fails`.
- `tests/smoke-bbrelay.sh`: checks all six bbrelay skills (including
  `bbrelay-leave`) in `.agents/skills`, `.claude/skills` and `.rovodev/skills`,
  identical to the toolchain's copies.
- `README.md`: names the seven Hull products, the six bbrelay skills, library
  and recipe snapshot paths, host CA trust in `--hull-setup` / `--hull-install`,
  the `hull` Podman Machine (instead of a running machine), recreation steps on
  macOS and Windows, and `HULL_TEST_TMPDIR`.
- `CHANGELOG.md`: two `### Changed` and three `### Fixed` bullets under
  `## [Unreleased]`.
- `docs/validation.md`: this section and the `kit-ref-9` adoption section below.

### Verification

| Check | Result |
| --- | --- |
| Task 1.1: baseline on `main` | Unit suite: `Ran 43 tests in 4.201s`, `OK`, temp dir empty. PowerShell: `Passed: 12, failed: 0, skipped: 1` (Windows-only UNC case). Inventory: exit 0, `bbrelay (kits): version=0.3.0`, empty "Inventory gaps" and "Copies that differ". |
| Task 2.1: spec Purpose | `git diff main -- openspec/specs/` changed only line 5 (`## Purpose`); `openspec validate --all --strict`: `Totals: 2 passed, 0 failed (2 items)`. |
| Task 2.2: `build.sh` docstring | `bash -n build.sh` exit 0; `grep -n "hull-core/" build.sh` printed nothing; `test_build_sh.py`: `Ran 16 tests in 1.438s`, `OK`. |
| Task 3.1 red: `tests/test_smoke.py` | With `tests/smoke-bbrelay.sh` unchanged: `Ran 8 tests in 4.057s`, `FAILED (failures=1)` — the 7 existing tests passed and `test_missing_leave_skill_fails` failed with `AssertionError: 0 == 0` because the script exited `0`. |
| Task 3.2 green: `tests/smoke-bbrelay.sh` | `bash -n tests/smoke-bbrelay.sh` exit 0; executable bit preserved; all 8 tests in `test_smoke.py` passed inside the full suite below. |
| Task 4.1: `README.md` | `test_readme.py` passed (in full suite below); `tr '\n' ' ' < README.md \| grep -c 'running Podman Machine'` printed `0`; every sentence naming role skills also names `bbrelay-leave`; macOS and Windows sections both name `--hull-toolchain restore`; `- release:` and `- archive:` lines unchanged; Markdown check: `problems 0`. |
| Task 5.1: `CHANGELOG.md` | `package_kit.py --check-version` printed `bbrelay-toolchain 0.3.0`; `--extract-notes 0.3.0` matched `main`; diff touches `## [Unreleased]` only. |
| Task 5.2: `docs/validation.md` | `kit-ref-9 adoption and hull rename (2026-12-30)` added above `Release v0.3.0 publication (2026-12-28)`; `## ` headings run newest first; diff against `main` only adds lines. |
| Task 6.1: full suites | Unit suite: `Ran 44 tests in 5.064s`, `OK` (the 43 baseline tests plus `test_missing_leave_skill_fails`), temp dir empty. PowerShell: `Passed: 12, failed: 0, skipped: 1` (Windows-only UNC case). |
| Task 6.2: ShellCheck and PSScriptAnalyzer | ShellCheck pinned image `docker.io/koalaman/shellcheck@sha256:f619045892a01fc24fca1f0e496db18fc4f8db6f71bd691d3042ad33bfac6514` is absent locally (`podman image exists` exited 1); `bash -n build.sh tests/smoke-bbrelay.sh` exited 0 instead. PSScriptAnalyzer 1.25.0 (`hull/tools/powershell.sh` with `localhost/powershell:1.1.0`): exit 0, no findings. |
| Task 6.3: packaging | `package_kit.py --check-tag v0.3.0` printed `bbrelay-toolchain v0.3.0`; dry run packaged 7 files and `sha256sum -c SHA256SUMS` reported `OK` for both archives. |
| Task 6.3: names, parity and inventory | `legacy-names.py .`: exit 0, no output. `parity.py check block` (from `hull`): exit 0, `block: aligned` and `claude: aligned`. `update-check.py inventory` (from `hull`): exit 0, `bbrelay (kits): version=0.3.0`, empty "Inventory gaps" and "Copies that differ". |
| Task 6.3: text, OpenSpec and scope | `git diff --check main` exit 0; `openspec validate align-cli-kits-docs-and-specs --strict`: valid; `openspec validate --all --strict`: `Totals: 2 passed, 0 failed (2 items)`, 0 errors and 0 warnings; `git diff --exit-code main -- VERSION .github/ tests/test_reference_copy.py AGENTS.md CLAUDE.md release-smoke.json recipes/` exit 0. |
| Task 6.5: privacy checks | `python3 -I -B .github/scripts/privacy.py staged` before committing and `python3 -I .github/scripts/privacy.py check --ref HEAD` after committing: both exit 0. |
| Record privacy check | No workstation path, personal detail or model name; Markdown check passed. |

### Unavailable in this session

- **ShellCheck image:** the pinned ShellCheck 0.12.0 image is not cached locally and tests ran offline; `bash -n build.sh tests/smoke-bbrelay.sh` passed instead.
- **Real `bbrelay` `0.3.0` release archive:** not present in the workspace, so `tests/test_smoke.py` used the updated `0.3.0` fixture CLI.
- **Windows PowerShell 5.1, recreated Podman Machine on macOS or Windows, and hosted CI on `x86_64`:** require a Windows/macOS host or a push.

### Follow-up

- The verifier checks the branch. The archiver syncs the delta into `openspec/specs/` (keeping the updated `## Purpose`), archives the change and merges locally with `--no-ff`. Nothing is pushed until the maintainer asks.

## kit-ref-9 adoption and hull rename (2026-12-30)

Maintenance update on branch `adopt-kit-ref-9-and-sync-hull-rename` (edit
commit `92742ae`, merged into `main` as `809a3de` on 2026-12-30). It follows
the monorepo's rename from `hull-core` to `hull`.

### Changes

- Propagated `kit-ref-9` (`hull` commit `ca79dca2`) to
  `.github/scripts/package_kit.py`, `.github/workflows/ci.yml`,
  `.github/workflows/release.yml` and `tests/test_reference_copy.py`.
- Synced the `AGENTS.md` family workspace block.
- Updated the sibling `hull` lookups and `README.md` links, and made
  `tests/test_build_sh.py` and `tests/test_recipes.py` assemble `hull-core` in
  temporary storage for the monorepo cross-validation tests.

`git show --stat 92742ae` lists 8 files, 105 insertions, 44 deletions:
`.github/scripts/package_kit.py`, `.github/workflows/ci.yml`,
`.github/workflows/release.yml`, `AGENTS.md`, `README.md`,
`tests/test_build_sh.py`, `tests/test_recipes.py`,
`tests/test_reference_copy.py`.

### Verification

This record holds no check results of the adoption. The commit message of
`92742ae` summarizes the checks that ran then:

- `tests/test_reference_copy.py`: `Ran 2 tests`, OK (0 skips).
- Unit suite (`BBRELAY_TOOLCHAIN_REQUIRE_REFERENCE=1`): `Ran 43 tests`, OK
  (0 skips).
- `package_kit.py --check-version` and `git diff --check main`: exit 0.

### Follow-up

- `hull`'s shared memory records the eleven toolchain kits pushed at
  `kit-ref-9`. This record holds no hosted CI result for that push.

## Release v0.3.0 publication (2026-12-28)

| Check | Result |
| --- | --- |
| Hosted CI run `52297193933` on `8d25d3f` (`main`, `Merge record-x86-64-smoke-v030`) | `completed` / `success` (attempt 1). |
| `package_kit.py --check-smoke v0.3.0` at `8d25d3f` | `x86_64` confirmed at `95ca81c46b26ca2d9200c79291aa39e24a84c5b1`; `aarch64` confirmed at `92567b0f17d4e1d02f1b5f51368a1fcb0e7d228d`. |
| Annotated tag `v0.3.0` (`57c459eb` -> `8d25d3f`) | Created and pushed (`git ls-remote` matches). |
| Hosted `Release` workflow run `52297673732` | `completed` / `success`; `verify / verify` and `release` succeeded. |
| Published GitHub Release `bbrelay-toolchain v0.3.0` (`2026-12-28T12:45:41Z`) | Non-draft, non-prerelease. |
| `bbrelay-toolchain-v0.3.0.tar.gz` (12020 bytes) | SHA-256 `d9286fc021246fc83d0d6ed05d65528d6df024ef4f9c54af528d4b16655071f2` (matches local deterministic dry run at `SOURCE_DATE_EPOCH=1798461527`). |
| `bbrelay-toolchain-v0.3.0.zip` (38061 bytes) | SHA-256 `85bef045de69b22e4508ab34ab520286ab79007ded61dcf09a1bf30e0d476e9c` (matches local deterministic dry run at `SOURCE_DATE_EPOCH=1798461527`). |
| `SHA256SUMS` (193 bytes) | SHA-256 `9a0f826420e933c1208b77bd7cb7953231fc59653dd4b6ba61339006f2e0bee9` (exact match; `sha256sum -c SHA256SUMS` reported both archives `OK`). |
| Build provenance attestation (`https://slsa.dev/provenance/v1`) | Verified across all 3 subjects with matching SHA-256 digests. |
| Release notes body | Exact byte-for-byte match with `package_kit.py --extract-notes 0.3.0` (794 bytes). |

## Release v0.3.0 preparation (2026-12-28)

Environment: Linux `aarch64`, host Python 3.11.2; private 0700 temporary
directories; PowerShell offline in cached `localhost/powershell:1.1.0`
(PowerShell 7.6.11, PSScriptAnalyzer 1.25.0) with `--network=none
--pull=never --user 1000:1000`, a read-only checkout and a writable `/work`
tmpfs. Host unit tests used a private 0700 `TMPDIR` under `/tmp` and a
private 0700 `HOME` outside the repository.

| Check | Result |
| --- | --- |
| Independent pin verification | Pass: downloaded `bbrelay-0.3.0.tar` (133120 bytes) and `SHA256SUMS`; `sha256sum -c SHA256SUMS` reported `bbrelay-0.3.0.tar: OK`; rebuilt the archive from tag `v0.3.0` (commit `c44d50e5a5a9d1aecfa3971cc2aaff84e6c05f95`) with `python3 -I -B tools/pack.py`; `cmp` exited 0 and both archives had SHA-256 `4559ff07e5073ee6a893a3d2736d50eccb12c695e1646b85aede8e892d353584`. |
| Full unit suite with the real archive: `TMPDIR=... BBRELAY_TOOLCHAIN_TEST_TMPDIR=... HULL_TEST_TMPDIR=... HULL_REFERENCE_DIR=<hull-core> BBRELAY_TOOLCHAIN_REQUIRE_REFERENCE=1 BBRELAY_RELEASE_ARCHIVE=<downloaded bbrelay-0.3.0.tar> python3 -I -B -m unittest discover -s tests -v` | Pass: `Ran 43 tests in 1.599s`, `OK`, 0 skips (exit 0). |
| `tests/build_ps1_tests.ps1` and PSScriptAnalyzer 1.25.0 offline in `localhost/powershell:1.1.0` | Pass: `Passed: 12, failed: 0, skipped: 1` (Windows-only UNC case), exit 0; `HULL_POWERSHELL_IMAGE=localhost/powershell:1.1.0 bash ../hull-core/tools/powershell.sh .` exit 0 with no PSScriptAnalyzer findings. |
| ShellCheck: pinned image `docker.io/koalaman/shellcheck@sha256:f619045892a01fc24fca1f0e496db18fc4f8db6f71bd691d3042ad33bfac6514` and `git diff --exit-code main -- '*.sh'` | Unavailable: `podman image exists` exited 1 (image absent); `git diff --exit-code main -- '*.sh'` exited 0 and `git diff --name-only main -- '*.sh'` was empty, so no shell script changed. |
| `python3 -I -B .github/scripts/package_kit.py --check-version` | Pass: `bbrelay-toolchain 0.3.0` (exit 0). |
| `python3 -I -B .github/scripts/package_kit.py --check-tag v0.3.0` | Pass: `bbrelay-toolchain v0.3.0` (exit 0). |
| `python3 -I -B .github/scripts/package_kit.py --report-smoke` | Exit 0: `note: release-smoke.json does not confirm v0.3.0: x86_64: no run recorded \| aarch64: no run recorded`. |
| `python3 -I -B .github/scripts/package_kit.py --extract-notes 0.3.0` | Pass: printed the `0.3.0` section body starting `### Changed` with no `## ` heading, 794 bytes (exit 0). |
| Packaging dry run: `python3 -I -B .github/scripts/package_kit.py --tag v0.3.0 --output-dir <private tmp>` and `sha256sum -c SHA256SUMS` | Pass: `Packaged bbrelay-toolchain-v0.3.0.tar.gz and bbrelay-toolchain-v0.3.0.zip (7 files)`; both `OK`. `SHA256SUMS`: `6111333c0c007baffb2e2a06fbd41eaf7979c23fbe92afd953e6bc8b223c45a5  bbrelay-toolchain-v0.3.0.tar.gz` and `3255ec4114c6357d887106e9d2b7a7cda0a85bad45a6cfd9ba4c62aad32d199d  bbrelay-toolchain-v0.3.0.zip` (12016 and 38061 bytes); output directory removed. |
| `python3 -I -B ../hull-core/tools/update-check.py inventory` | Pass: `bbrelay (kits): version=0.3.0`; `Inventory gaps` and `Copies that differ` empty (exit 0). |
| `python3 -I -B ../hull-core/tools/update-check.py check --input bbrelay` | Pass: version `0.3.0`, keep, nothing newer; `Inventory gaps: None.`; `Copies that differ: None.` (exit 0). |
| `openspec validate --all --strict` | Pass: `1 passed, 0 failed (1 items)`, exit 0. |
| `git diff --check main` | Pass (exit 0). |
| Markdown links, anchors and GFM table cells for `README.md`, `CHANGELOG.md`, `AGENTS.md` and `docs/validation.md` | Pass: `checked 4 files; problems 0`, exit 0. |
| `python3 -I -B .github/scripts/privacy.py staged` and `python3 -I -B .github/scripts/privacy.py check --ref HEAD` | Pass (exit 0). |

Real `x86_64` and `aarch64` operator smoke runs recorded in
`release-smoke.json` remain pending before tagging `v0.3.0`.

## Release v0.3.0 pin verification and admission (2026-12-28)

- **Release:** `bbrelay` `v0.3.0`, published at `2026-12-28T10:57:20Z`;
  final release, not draft or pre-release, not withdrawn, no younger fix.
- **Changelog review:** release notes reviewed (`bbrelay-leave`, the
  non-OpenSpec / merge-only unit contracts for the runner, verifier and
  archiver, the `bbrelay log --follow` removal-race fix, and the README
  verification clarification): no breaking changes (`BOARD_FORMAT = 1`
  unchanged), no new network endpoints, Python 3.9+ unchanged, MIT license
  unchanged, no advisories.
- **Admission (design D5):** admitted under the bounded
  `wait_exempt_below: "1.0.0"` exemption: the 36-hour public-release wait
  does not apply before `1.0.0`, the exemption ends at `1.0.0`, and every
  other condition of the upstream update admission policy holds.
- **Independent verification:** the downloaded GitHub Release
  `bbrelay-0.3.0.tar`, its `SHA256SUMS` line, and the archive rebuilt from
  tag `v0.3.0` (commit `c44d50e5a5a9d1aecfa3971cc2aaff84e6c05f95`) with
  `python3 -I -B tools/pack.py` are byte-identical with the single SHA-256
  (`sha256sum -c SHA256SUMS` reported `bbrelay-0.3.0.tar: OK`):

```text
4559ff07e5073ee6a893a3d2736d50eccb12c695e1646b85aede8e892d353584  bbrelay-0.3.0.tar
```

## align-bbrelay-toolchain-specs-tests-and-docs (2026-12-27)

Environment: Linux `aarch64`, host Python 3.11.2; unit tests used a private
`0700` directory under the workspace `.scratch/<topic>/` with `TMPDIR`,
`BBRELAY_TOOLCHAIN_TEST_TMPDIR` and `HULL_TEST_TMPDIR` pointing at it;
`HULL_REFERENCE_DIR=<hull-core>` with `BBRELAY_TOOLCHAIN_REQUIRE_REFERENCE=1`;
PowerShell checks ran offline in `localhost/powershell:1.1.0` with
`--network=none --pull=never --user 1000:1000`, a read-only checkout and a
`/work` tmpfs.

| Check | Result |
| --- | --- |
| Task 1.1 red: kit-only release simulation (kit `0.2.1`, recipe pin `bbrelay` `0.2.0`) on a clone of `main` | Failed as expected: `Ran 42 tests in 3.202s`, `FAILED (failures=2)` — `test_readme.ReadmeTests.test_pinned_bbrelay_version_and_url_match_recipe` (`'0.2.0' != '0.2.1'`) and `test_build_sh.BuildShTests.test_committed_recipe_builds_unchanged_and_passes_the_hull_core_check` (`Toolchain recipe bbrelay 0.2.1` not found in `Toolchain recipe bbrelay 0.2.0`); `package_kit.py --check-version` printed `bbrelay-toolchain 0.2.1` (exit 0). |
| Task 1.2 red: `tests.test_readme` with new helpers and tests on the `main` README | Failed as expected: `Ran 7 tests in 0.002s`, only `test_kit_release_version_is_independent_of_the_bbrelay_pin` failed on the missing sentence `independent of the bbrelay version that the recipe pins`; the other 6 tests passed. |
| Task 1.3: `tests.test_readme` after the `### Releases` paragraph | Passed: `Ran 7 tests in 0.000s`, `OK`, exit 0. |
| Task 1.4: `tests.test_build_sh` with `BBRELAY_VERSION` from `recipes/bbrelay.json` | Passed: `Ran 16 tests in 0.955s`, `OK`, exit 0; `grep -n '\bVERSION\b' tests/test_build_sh.py` showed only its definition and the kit directory name `bbrelay-toolchain-v{VERSION}`. |
| Task 1.5: `tests.test_release` and `CHANGELOG.md` scope | Passed: `Ran 3 tests in 0.006s`, `OK`; `git diff main -- CHANGELOG.md` added lines under `## [Unreleased]` only. |
| Task 1.6 green: kit-only release simulation on a clone of the branch | Passed: `Ran 43 tests in 3.250s`, `OK`, 0 skips; `package_kit.py --check-version` printed `bbrelay-toolchain 0.2.1` (exit 0); both disposable clones removed. |
| Task 2.1 red: rollback wording assertions | Failed as expected: `Ran 7 tests in 0.003s`, only `test_upgrade_and_rollback_start_from_a_new_board` failed on missing `from the previous kit release directory`. |
| Task 2.2: README rollback bullet and `tests.test_readme` | Passed: `Ran 7 tests in 0.001s`, `OK`; the rollback bullet no longer says `previously generated recipe` and holds the four new phrases (`rollback_bullet_updated=yes`). |
| Task 2.3: `CHANGELOG.md` second `### Fixed` entry and `tests.test_release` | Passed: `Ran 3 tests in 0.005s`, `OK`. |
| Task 3.1: requirement-to-test mapping and unchanged scripts | Passed: all named Bash tests exist and `tests.test_build_sh` ran `16 tests in 0.958s`, `OK`; all four named PowerShell cases exist in `tests/build_ps1_tests.ps1`; `git diff --exit-code main -- build.sh build.ps1` exit 0. Mapping below. |
| Task 4.1: `python3 -I -B -m unittest discover -s tests -v` on the host | Passed: `Ran 43 tests in 3.973s`, `OK`, 0 skips, exit 0. |
| Task 4.2: `tests/build_ps1_tests.ps1` and PSScriptAnalyzer 1.25.0 offline in `localhost/powershell:1.1.0` | Passed: `Passed: 12, failed: 0, skipped: 1` (skip is the Windows-only UNC case), exit 0; `HULL_POWERSHELL_IMAGE=localhost/powershell:1.1.0 bash ../hull-core/tools/powershell.sh .` exit 0 with no PSScriptAnalyzer findings; PSScriptAnalyzer version `1.25.0`. |
| Task 4.3: `package_kit.py --check-version`, `--check-tag v0.2.0`, `--extract-notes 0.2.0`, dry run `--tag v0.2.0 --output-dir <private>` | Passed: `bbrelay-toolchain 0.2.0`; `bbrelay-toolchain v0.2.0`; `0.2.0` notes body starts `### Changed` with no `## ` heading; dry run `Packaged bbrelay-toolchain-v0.2.0.tar.gz and bbrelay-toolchain-v0.2.0.zip (7 files)` and `sha256sum -c SHA256SUMS` reported both `OK`. Dry-run digests (not release digests; README and CHANGELOG changed): `812e0a06449947dfd981b829c4c339e462609ff94487fa83610ebe3669d06822  bbrelay-toolchain-v0.2.0.tar.gz` (11855 bytes) and `a107debeb792523dc2b9c9d1803cf1ace76b243b2ebdce19d1b138ca415ef14d  bbrelay-toolchain-v0.2.0.zip` (37640 bytes). |
| Task 4.4: `python3 -I tools/update-check.py inventory` from hull-core | Passed: `bbrelay (kits): version=0.2.0`, exit 0; `Inventory gaps` and `Copies that differ` empty. |
| Task 4.5: ShellCheck on tracked shell scripts | Unavailable: pinned ShellCheck image `docker.io/koalaman/shellcheck@sha256:f619045892a01fc24fca1f0e496db18fc4f8db6f71bd691d3042ad33bfac6514` absent (`podman image exists` exit 1); no shell script changed (`git diff --name-only main -- '*.sh'` empty). |
| Task 4.6: `git diff --check main`, Markdown links/anchors/GFM table cells, pipe escape | Passed: `git diff --check main` exit 0; escaped the two unescaped pipes in the historical `--report-smoke` code spans (`docs/validation.md` lines 34 and 235) with a backslash; Markdown check of `README.md`, `CHANGELOG.md`, `AGENTS.md` and `docs/validation.md`: `checked 4 files; problems 0`. |
| Task 4.7: scope check | Passed: `git diff --exit-code main -- VERSION recipes/ release.json release-smoke.json .github/ build.sh build.ps1 tests/test_recipes.py tests/test_smoke.py tests/test_release.py tests/test_reference_copy.py tests/build_ps1_tests.ps1 tests/smoke-bbrelay.sh` exit 0; `git diff main -- CHANGELOG.md` leaves `## [0.2.0]` unchanged. |
| Task 4.8: `openspec validate align-bbrelay-toolchain-specs-tests-and-docs --strict` and `openspec validate --all --strict` | Passed: change valid; `Totals: 2 passed, 0 failed (2 items)`; 0 errors, 0 warnings. |
| Task 4.10: `python3 -I .github/scripts/privacy.py staged` before each commit and `python3 -I .github/scripts/privacy.py check --ref refs/heads/align-bbrelay-toolchain-specs-tests-and-docs` | Passed: staged checks exit 0 before each commit; the ref check exited 0 on change commit `0828cf17012619874b59bc6a39074e478e0c854e` and on the final record commit. |
| markdownlint | Unavailable: markdownlint is not installed in this session; replaced by the Markdown link, anchor and GFM table-cell check of task 4.6, which reported 0 problems. |
| Live Hull session smoke test (`tests/smoke-bbrelay.sh`) | Unavailable: no live Hull session with the toolchain registered is available in this session; `recipes/bbrelay.json` and `tests/smoke-bbrelay.sh` did not change. |

**Requirement-to-test mapping (task 3.1).**

- **Build stops for a kit outside a subdirectory:** Bash tests
  `test_kit_directly_under_home_without_tests_is_refused` and
  `test_kit_below_a_subdirectory_registers_from_the_kit`; PowerShell cases
  "A kit directly under home without tests is refused before writing" and
  "A kit below a subdirectory registers from the kit".
- **Build refuses untrusted locations:** Bash tests
  `test_root_is_refused_before_writing` and
  `test_group_or_world_writable_ancestor_is_refused`; Windows-only PowerShell
  case "UNC recipe directory is refused on Windows".
- **Registration commands:** Bash test
  `test_no_register_hint_suppresses_paths_and_commands`; PowerShell case
  "python is used without py and -NoRegisterHint suppresses commands".
- **README separates the kit and bbrelay versions**, **Rollback builds the
  previous kit release** and **Kit release files:** the tests of groups 1 and
  2 (`test_kit_release_version_is_independent_of_the_bbrelay_pin`,
  `test_upgrade_and_rollback_start_from_a_new_board`,
  `test_archive_names_and_download_paths_match_version`,
  `test_pinned_bbrelay_version_and_url_match_recipe`) and the kit-only release
  simulation of task 1.6.

## Release v0.2.0 publication (2026-12-27)

| Check | Result |
| --- | --- |
| Hosted CI run `52036427703` on `d5a7b45` (`main`, `Merge record-x86-64-smoke-v020`) | `completed` / `success`. |
| `package_kit.py --check-smoke v0.2.0` at `d5a7b45` | `x86_64` confirmed at `051b56554227af767154008e1681f037d762ac17`; `aarch64` confirmed at `85547d37658466c929554dc6e12287bdbe2a0f31`. |
| Annotated tag `v0.2.0` (`e9e34e27` -> `d5a7b45`) | Created and pushed. |
| Hosted `Release` workflow run `52036843153` | `completed` / `success`; `verify / verify` and `release` succeeded. |
| Published GitHub Release `bbrelay-toolchain v0.2.0` (`2026-12-27T01:17:17Z`) | Non-draft, non-prerelease. |
| `bbrelay-toolchain-v0.2.0.tar.gz` (11544 bytes) | SHA-256 `822c4841422496a34dc58c2771ffa8ccaa2f13a8e6b52add225d53cb44b23654` (matches local deterministic dry run at `SOURCE_DATE_EPOCH=1798332260`). |
| `bbrelay-toolchain-v0.2.0.zip` (36615 bytes) | SHA-256 `afe0ecb1e9360f179c11aabee63b3b2171c1f129cc242e0ffe29a3d221e36ec1` (matches local deterministic dry run at `SOURCE_DATE_EPOCH=1798332260`). |
| `SHA256SUMS` (193 bytes) | SHA-256 `f21fd461e64b583966449063d1ecea55909178ca98ba5c5af45deeb46b177dec` (exact match). |
| Build provenance attestation (`https://slsa.dev/provenance/v1`) | Verified across all 3 subjects with matching SHA-256 digests. |
| Release notes body | Exact byte-for-byte match with `package_kit.py --extract-notes 0.2.0`. |

## Release v0.2.0 preparation (2026-12-27)

Environment: Linux `aarch64`, host Python 3.11.2; private 0700 temporary
directories; PowerShell offline in cached `localhost/powershell:1.1.0`
(PowerShell 7.6.11, PSScriptAnalyzer 1.25.0) with `--network=none
--pull=never --user 1000:1000`, a read-only checkout and a writable `/work`
tmpfs.

| Check | Result |
| --- | --- |
| Independent pin verification | Pass: downloaded `bbrelay-0.2.0.tar` and `SHA256SUMS`; `sha256sum -c SHA256SUMS` reported `bbrelay-0.2.0.tar: OK`; rebuilt the archive from tag `v0.2.0` (commit `31f6a4f8dec2db6aad5c0b661a917a6146e9a49b`) with `python3 -I -B tools/pack.py`; `cmp` exited 0 and the SHA-256 was `e170831e661fe20a7693348f937d79177986030e17174522103a10bede2722f3`. |
| Full unit suite with the real archive: `TMPDIR=... BBRELAY_TOOLCHAIN_TEST_TMPDIR=... HULL_TEST_TMPDIR=... HULL_REFERENCE_DIR=<hull-core> BBRELAY_TOOLCHAIN_REQUIRE_REFERENCE=1 BBRELAY_RELEASE_ARCHIVE=<downloaded bbrelay-0.2.0.tar> python3 -I -B -m unittest discover -s tests -v` | Pass: `Ran 42 tests in 4.228s`, `OK`, 0 skips (exit 0). |
| `tests/build_ps1_tests.ps1` and PSScriptAnalyzer 1.25.0 offline in `localhost/powershell:1.1.0` | Pass: `Passed: 12, failed: 0, skipped: 1` (Windows-only UNC case), exit 0; `PSScriptAnalyzer 1.25.0`, `PSScriptAnalyzer clean`, exit 0. |
| `bash ../hull-core/tools/shellcheck.sh .` | Pass (exit 0; pinned ShellCheck image pulled with the `linux/amd64` platform warning only). |
| `python3 -I -B .github/scripts/package_kit.py --check-version` | Pass: `bbrelay-toolchain 0.2.0` (exit 0). |
| `python3 -I -B .github/scripts/package_kit.py --check-tag v0.2.0` | Pass: `bbrelay-toolchain v0.2.0` (exit 0). |
| `python3 -I -B .github/scripts/package_kit.py --report-smoke` | Exit 0: `note: release-smoke.json does not confirm v0.2.0: x86_64: no run recorded \| aarch64: no run recorded`. |
| `python3 -I -B .github/scripts/package_kit.py --extract-notes 0.2.0` | Pass: printed the `0.2.0` section body with no `## ` heading (exit 0). |
| Packaging dry run: `python3 -I -B .github/scripts/package_kit.py --tag v0.2.0 --output-dir <private tmp>` and `sha256sum -c SHA256SUMS` | Pass: `Packaged bbrelay-toolchain-v0.2.0.tar.gz and bbrelay-toolchain-v0.2.0.zip (7 files)`; both `OK`. `SHA256SUMS`: `e23fd176b8ca7fd36bcded6117a3da82b266e860b325de64b8e5b7fffd0769d9  bbrelay-toolchain-v0.2.0.tar.gz` and `60adcea81b6778caf14b8b8f19f6f3b8cfc8303b10a0434b14ccbe767cffe30c  bbrelay-toolchain-v0.2.0.zip` (11545 and 36615 bytes). |
| `python3 -I -B ../hull-core/tools/update-check.py inventory` | Pass: `bbrelay (kits): version=0.2.0`; `Inventory gaps: None.`; `Copies that differ: None.` (exit 0). |
| `python3 -I -B ../hull-core/tools/update-check.py check --input bbrelay` | Pass: version `0.2.0`, keep, no newer release, no gaps and no differing copies (exit 0). |
| `git diff --check main` | Pass (exit 0). |
| `python3 -I -B .github/scripts/privacy.py staged` and `python3 -I -B .github/scripts/privacy.py check --ref refs/heads/update-bbrelay-to-0-2-0` | Pass (exit 0). |

Real `x86_64` and `aarch64` operator smoke runs recorded in
`release-smoke.json` remain pending before tagging `v0.2.0`.

## Release v0.2.0 pin verification and admission (2026-12-27)

- **Release:** `bbrelay` `v0.2.0`, published at `2026-12-26T23:54:52Z`;
  final release, not draft or pre-release, not withdrawn, no younger fix.
- **Changelog review:** release notes reviewed (board-wide `bbrelay log`,
  `bbrelay log --follow`/`-f`, `.github/scripts/privacy.py`,
  `tools/pack.py --check-tag`/`--extract-notes`, CI and release workflows,
  and `README.md` verification guidance): no breaking changes
  (`BOARD_FORMAT = 1` unchanged), no new network endpoints, Python 3.9+
  unchanged, MIT license unchanged, no advisories.
- **Admission (design D5):** admitted under the bounded
  `wait_exempt_below: "1.0.0"` exemption: the 36-hour public-release wait
  does not apply before `1.0.0`, the exemption ends at `1.0.0`, and every
  other condition of the upstream update admission policy holds.
- **Independent verification:** the downloaded GitHub Release
  `bbrelay-0.2.0.tar`, its `SHA256SUMS` line, and the archive rebuilt from
  tag `v0.2.0` (commit `31f6a4f8dec2db6aad5c0b661a917a6146e9a49b`) with
  `python3 -I -B tools/pack.py` are byte-identical with the single SHA-256
  (`sha256sum -c SHA256SUMS` reported `bbrelay-0.2.0.tar: OK`):

```text
e170831e661fe20a7693348f937d79177986030e17174522103a10bede2722f3  bbrelay-0.2.0.tar
```

## Release v0.1.0 publication (2026-12-27)

| Check | Result |
| --- | --- |
| Hosted CI run `52024728225` on `79632f1` (`main`) | `completed` / `success`. |
| Annotated tag `v0.1.0` (`4bbbd9c4` -> `79632f1`) | Created and pushed. |
| Hosted `Release` workflow run `52028536697` | `completed` / `success`; `verify / verify` and `release` succeeded. |
| Published GitHub Release `bbrelay-toolchain v0.1.0` (`2026-12-27T00:01:44Z`) | Non-draft, non-prerelease. |
| `bbrelay-toolchain-v0.1.0.tar.gz` (11435 bytes) | SHA-256 `c67b2bf4f2b6cae670c5ba23979635788c0622725668f17cbcaf36fd3a446033`. |
| `bbrelay-toolchain-v0.1.0.zip` (36250 bytes) | SHA-256 `096a767aea4ffbef1181d8f24144bfc974e1643e0104cdd705d3187cd9dcb090`. |
| `SHA256SUMS` (193 bytes) | SHA-256 `414b649b492e471f41f52d33b0526174222c522e0e5f52c2a64852be3a3bd95e`. |
| Build provenance attestation (`https://slsa.dev/provenance/v1`) | Verified across all 3 subjects. |

## macOS Apple Silicon operator validation (2026-12-26)

The operator validated published `bbrelay-toolchain` `main` `07c6359`
(hosted CI run `51999406214` passed) on Apple Silicon macOS (`aarch64`,
Podman Machine):

- `./build.sh` installed the recipe (`bbrelay 0.1.0`) under
  `~/.config/bbrelay-toolchain/bbrelay.json` and printed the registration
  hint naming all seven Hull products.
- `hull-core --hull-toolchain add` downloaded
  `https://github.com/yarilc/bbrelay/releases/download/v0.1.0/bbrelay-0.1.0.tar`,
  verified its SHA-256, and installed `bbrelay` into
  `/var/home/core/.local/share/hull-toolchains` inside the Apple Silicon
  Podman Machine.
- Inside a new `hull-core` (`aarch64`) session, `bbrelay init` created
  `.bbrelay/` (format 1) and installed 30 role skill files across
  `.agents/skills/`, `.claude/skills/`, `.rovodev/skills/`.
- A live 5-role multi-harness smoke test (`antigravity-cli` coordinator,
  `claude-code` planner, `opencode` runner, `claude-code` verifier, `pi`
  archiver) completed a disposable scratch OpenSpec unit
  (`bbrelay-comms-smoke`) end-to-end (`planner` -> `runner` -> `verifier` ->
  `archiver` -> `archived`), monitored via `bbrelay status`.
- Offline `bash tests/smoke-bbrelay.sh` ran in the `aarch64` session against
  `/toolchains/bbrelay/bin/bbrelay` (`bbrelay 0.1.0`) and printed
  `bbrelay smoke test passed (bbrelay 0.1.0).` (exit 0).
- Remaining host follow-ups: macOS `--hull-toolchain restore` after recreating
  the Podman Machine; native `x86_64` (Windows/WSL) `tests/smoke-bbrelay.sh`
  and `release-smoke.json` confirmation for both architectures before tagging
  `v0.1.0`; Windows PowerShell 5.1 / 7 `build.ps1`, `--hull-toolchain add`,
  UNC test, and `--hull-toolchain restore`.

## `add-bbrelay-toolchain` archive (2026-12-26)

Verifier's `openspec-verify-change` re-check of `bbrelay-toolchain` at
`8d0c93b` returned a clean `PASS` with 0 findings. The completed
`add-bbrelay-toolchain` change was archived to
`openspec/changes/archive/2026-12-26-add-bbrelay-toolchain/`, syncing the
`bbrelay-toolchain` delta into the main spec
`openspec/specs/bbrelay-toolchain/spec.md` (10 requirements added).
`openspec validate --all --strict` reported `1 passed, 0 failed (1 items)`
(`spec/bbrelay-toolchain`), `git diff --check` exited 0, and
`openspec list --json` reported no active changes.

## `add-bbrelay-toolchain` verification fixes (2026-12-26)

### Environment

- Same Linux `aarch64` session as part 2: host Python 3.11.2, Podman 4.3.1,
  workspace on `virtiofs`, sibling `hull-core` read-only at `main`
  `77df74b`, and network access for the ShellCheck image and release checks.
- Host Python tests used private `0700` temporary directories under
  `.scratch/add-bbrelay-toolchain/`; PowerShell ran offline in cached
  `localhost/powershell:1.1.0` (PowerShell 7.6.11, PSScriptAnalyzer 1.25.0)
  with the checkout read-only and `--network=none --pull=never --user
  1000:1000`.

### Fixes

- `build.sh` and `build.ps1` now name all seven Hull products in the printed
  registration hints (`hull-core`, `hull-amber`, `hull-cobalt`, `hull-jade`,
  `hull-opal`, `hull-quartz`, `hull-slate`); both test suites assert all
  seven and `README.md` names them in the registration section.
- `README.md` now states the upgrade and rollback ordering: `add` runs
  between units with no assignment open; running sessions receive the
  new/previous CLI live and their next command refuses the old/current board;
  after removing `.bbrelay/` and running `bbrelay init`, sessions join the new
  board again and the coordinator queues the open units again.
  `tests/test_readme.py` asserts this guidance.
- The pending post-closure host follow-ups are listed below.

### Re-run results

| Check | Result |
| --- | --- |
| Full unit suite: `TMPDIR=... BBRELAY_TOOLCHAIN_TEST_TMPDIR=... HULL_TEST_TMPDIR=... HULL_REFERENCE_DIR=<hull-core> BBRELAY_TOOLCHAIN_REQUIRE_REFERENCE=1 python3 -I -B -m unittest discover -s tests -v` | Pass: `Ran 42 tests in 5.281s`, `OK`, 0 skips (exit 0). All seven-product hint assertions in `test_build_sh.py` and the README upgrade/rollback assertions passed. |
| `bash ../hull-core/tools/shellcheck.sh .` | Pass: exit 0, no findings (pinned ShellCheck image ran under `linux/amd64` emulation with the platform warning only). |
| `tests/build_ps1_tests.ps1` and PSScriptAnalyzer 1.25.0 in `localhost/powershell:1.1.0` | Pass: `Passed: 12, failed: 0, skipped: 1` (Windows-only UNC case), exit 0; `PSScriptAnalyzer 1.25.0`, `PSScriptAnalyzer clean`, exit 0. |
| `python3 -I .github/scripts/package_kit.py --check-version` | Pass: `bbrelay-toolchain 0.1.0` (exit 0). |
| Packaging dry run: `SOURCE_DATE_EPOCH=1798310175 python3 -I .github/scripts/package_kit.py --output-dir <scratch>/fix-dist` | Pass: `Packaged bbrelay-toolchain-v0.1.0.tar.gz and bbrelay-toolchain-v0.1.0.zip (7 files)`; `sha256sum -c SHA256SUMS` reported both `OK`. Exact `SHA256SUMS`: `ba31c57a9d2ca14feda8279538d7a0ce0d0c6265f109757c322d259fb640e717  bbrelay-toolchain-v0.1.0.tar.gz` and `7f2a2ee7c4ccae47a1257bbcf492155528854adca31dbc80ce1056ce6aee0b84  bbrelay-toolchain-v0.1.0.zip`. |
| `openspec validate --all --strict` | Pass: `1 passed, 0 failed (1 items)` (`change/add-bbrelay-toolchain`), exit 0. |
| `git diff --check` | Pass (exit 0). |
| `python3 -I .github/scripts/privacy.py staged` before the fix commit; `python3 -I .github/scripts/privacy.py check --ref refs/heads/add-bbrelay-toolchain` after it | Pass (exit 0). |

### Pending post-closure host follow-ups

These runs from `tasks.md` "Follow-up after closure" were not available in
this session and remain pending after closure:

- **Native Linux `x86_64` and `aarch64`:** register the installed recipe with
  a Hull wrapper on both native architectures, run the offline
  `bash tests/smoke-bbrelay.sh` in a session, and record both results in
  `release-smoke.json` for `v0.1.0`.
- **macOS Apple Silicon:** run `./build.sh` and the printed
  `--hull-toolchain add`, run the offline `bash tests/smoke-bbrelay.sh` in a
  session, and run `--hull-toolchain restore` after recreating the Podman
  Machine.
- **Windows:** run `build.ps1` and the printed `--hull-toolchain add` on
  Windows PowerShell 5.1 and PowerShell 7, including the Windows read-only
  recipe attribute and default DrvFS check and the skipped UNC recipe-dir test
  case, then run `--hull-toolchain restore` after recreating the Podman
  Machine.

## `add-bbrelay-toolchain` Groups 2, 3.3–3.4 and 4, part 2 (2026-12-26)

### Environment

- Same session environment as part 1: Linux `aarch64`, host Python 3.11.2,
  Podman 4.3.1, workspace on `virtiofs`, with network access for the release
  download, the pinned ShellCheck image pull and the package checks.
- `hull-core` reference for the recipe check: sibling checkout at `main`
  `77df74b` (read-only); `bbrelay` and other kits were read-only and no file
  outside `bbrelay-toolchain` was changed.
- Host Python tests used private `0700` temporary directories under
  `.scratch/add-bbrelay-toolchain/` through `TMPDIR`,
  `BBRELAY_TOOLCHAIN_TEST_TMPDIR` and `HULL_TEST_TMPDIR`;
  `HULL_REFERENCE_DIR` named the sibling `hull-core` and
  `BBRELAY_TOOLCHAIN_REQUIRE_REFERENCE=1`.
- PowerShell checks were re-run offline in cached
  `localhost/powershell:1.1.0` (PowerShell 7.6.11, PSScriptAnalyzer 1.25.0)
  with the checkout read-only and `--network=none --pull=never --user
  1000:1000`.

### Group 2 — recipe and pin (tasks 2.1–2.3)

| Check | Result |
| --- | --- |
| Pin download, `SHA256SUMS` and rebuild (task 2.1) | Pass: `2026-12-26T18:27:30Z`; downloaded `bbrelay-0.1.0.tar` and `SHA256SUMS` from the `v0.1.0` release (published `2026-12-26T18:24:20Z`, GA, not pre-release or withdrawn); changelog reviewed; admitted under D5 with the 36-hour condition not applying before `1.0.0`. Downloaded asset, `SHA256SUMS` line and archive rebuilt from tag `v0.1.0` (commit `734ca4b822979191be5067db2893eff55899334d`) in a disposable clone with `python3 -I tools/pack.py` were all `53ba58e88bd5403e2b8a43812474dec9e0e84272fb858eca97ca94c35b5a7e1a` and byte-identical; `sha256sum -c SHA256SUMS` reported `bbrelay-0.1.0.tar: OK`. Full record in the pin verification section below. |
| `tests/test_recipes.py` with the hull-core reference and gate | Pass: 8 tests, `OK`. Recipe fields and session settings, URL/version disagreement naming `0.2.0` and `0.1.0`, SHA-256 against the validation record, and the committed recipe's hull-core check (`Toolchain recipe bbrelay 0.1.0 passes the check.`). |
| `tests/test_recipes.py` without sibling `hull-core`, no gate | Pass: 8 tests, `OK (skipped=1)`; the committed-recipe check skipped with `no usable hull-core checkout for the recipe check: ... is not a hull-core checkout; set HULL_REFERENCE_DIR`. |
| The same without sibling `hull-core`, `BBRELAY_TOOLCHAIN_REQUIRE_REFERENCE=1` | Expected failure: exit 1, `FAILED (failures=1)` with `no usable hull-core checkout for the recipe check: ... is not a hull-core checkout; set HULL_REFERENCE_DIR`. |
| `tests/test_build_sh.py` | Pass: 16 tests, `OK` (now including `test_committed_recipe_builds_unchanged_and_passes_the_hull_core_check` against the real `recipes/bbrelay.json`; the installed copy was byte-identical and passed the hull-core check). |

### Task 3.3 — pinned ShellCheck

| Check | Result |
| --- | --- |
| `bash ../hull-core/tools/shellcheck.sh .` on `build.sh` and `tests/smoke-bbrelay.sh` | Pass (exit 0) after fixing findings. The pinned image `docker.io/koalaman/shellcheck@sha256:f619045892a01fc24fca1f0e496db18fc4f8db6f71bd691d3042ad33bfac6514` was pulled and ran under `linux/amd64` emulation (platform warning only). The first run reported three SC1010 warnings in `tests/smoke-bbrelay.sh` for unquoted `done` arguments; quoting the report outcomes made the next run clean. The earlier offline attempt is in part 1. |

### Group 3.4 — operator documentation (task 3.4)

| Check | Result |
| --- | --- |
| `python3 -B -m unittest tests.test_readme -v` | Pass: 6 tests, `OK`. Covered all platform sections, release archive names and download paths matching `VERSION`, pinned bbrelay version/URL and SHA-256 matching the recipe, build options and paths, upgrade and rollback starting from a new board, and maintainer checks. |
| `python3 -I .github/scripts/package_kit.py --check-version` | Pass: `bbrelay-toolchain 0.1.0` (exit 0). |

### Group 4 — smoke test, release files and full validation

| Check | Task | Result |
| --- | --- | --- |
| `PATH=<extracted archive>/bin:$PATH BBRELAY_TOOLCHAIN_ROOT=<extracted archive> TMPDIR=<private> bash tests/smoke-bbrelay.sh` | 4.1 | Pass: `bbrelay smoke test passed (bbrelay 0.1.0).` and no temporary files remained. The archive was extracted from the sibling `bbrelay/dist/bbrelay-0.1.0.tar`. |
| `tests/test_smoke.py` with the extracted real archive in a fake toolchain root | 4.1 | Pass: 7 tests, `OK`, 0 skips; passing session, missing toolchain, missing CLI, `bbrelay` from elsewhere, version mismatch, cleanup after a failed workflow and executable smoke script. |
| `tests/test_smoke.py` in a standalone checkout cut off from sibling `bbrelay` (fixture CLI fallback) | 4.1 | Pass: 7 tests, `OK`, 0 skips (`Ran 7 tests in 2.283s`). A forced fixture run also passed 7/7; hosted CI without the sibling/archive exercises the fixture, while a checkout with the sibling archive exercises the real CLI, both skip-free. |
| `tests/test_release.py` | 4.2 | Pass: 3 tests, `OK` (VERSION format, `## [0.1.0]` changelog section, `release.json` smoke script exists and is executable, empty `release-smoke.json` version `0.1.0`). `CHANGELOG.md` records the new recipe, build scripts, smoke test and README under `## [0.1.0] - 2026-12-26` with an empty `## [Unreleased]` above it, as required by `test_release.py` and the packaging check. |
| `python3 -I .github/scripts/package_kit.py --report-smoke` | 4.2 | Exit 0: `note: release-smoke.json does not confirm v0.1.0: x86_64: no run recorded \| aarch64: no run recorded` (expected for the empty first-release record). `--unit-tests` listed `tests/test_build_sh.py`, `tests/test_readme.py`, `tests/test_recipes.py`, `tests/test_reference_copy.py`, `tests/test_release.py`, `tests/test_smoke.py`. |
| Packaging dry run twice with `SOURCE_DATE_EPOCH=1798310029` (`package_kit.py --output-dir ...`) | 4.2 | Pass both runs: `Packaged bbrelay-toolchain-v0.1.0.tar.gz and bbrelay-toolchain-v0.1.0.zip (7 files)`; `sha256sum -c SHA256SUMS` reported both `OK`; the two `SHA256SUMS`, tarballs and ZIPs were byte-identical (`cmp` exit 0). Exact `SHA256SUMS`: `95fb58a3021a510e35bcc81419f47e585ee7e436fbc9d77430b5ea0cae4d6e4e  bbrelay-toolchain-v0.1.0.tar.gz` and `9c7476711fb1b76665b0e5ef3e61a69bed29c86594648c847c70cef8f8dc8eda  bbrelay-toolchain-v0.1.0.zip`. The payload is `CHANGELOG.md`, `LICENSE`, `README.md`, `VERSION`, `build.ps1`, `build.sh` and `recipes/bbrelay.json`. |
| Full unit suite: `TMPDIR=... BBRELAY_TOOLCHAIN_TEST_TMPDIR=... HULL_TEST_TMPDIR=... HULL_REFERENCE_DIR=<hull-core> BBRELAY_TOOLCHAIN_REQUIRE_REFERENCE=1 python3 -m unittest discover -s tests -v` | 4.3 | Pass: `Ran 42 tests in 4.342s`, `OK`, 0 skips (build.sh 16, README 6, recipes 8, reference copy 2, release 3, smoke 7). |
| `tests/build_ps1_tests.ps1` and PSScriptAnalyzer re-run | 4.3 | Pass: `Passed: 12, failed: 0, skipped: 1` (Windows-only UNC case); `PSScriptAnalyzer 1.25.0`, `PSScriptAnalyzer clean`. |
| `openspec validate --all --strict` | 4.3 | Pass: `1 passed, 0 failed (1 items)` (`change/add-bbrelay-toolchain`). |
| `git diff --check` | 4.3 | Pass (exit 0). |
| `python3 -I .github/scripts/privacy.py staged` before the Group 4 commit; `check --ref refs/heads/add-bbrelay-toolchain` after it | 4.3 | Pass (exit 0). |
| Task checklist | 4.3 | 13 of 13 tasks `[x]`. No merge, archive or push was performed. |

## `add-bbrelay-toolchain` pin verification and admission (2026-12-26)

### Pin verification (task 2.1)

- **Check time:** `2026-12-26T18:27:30Z`.
- **Release:** `yarilc/bbrelay` `v0.1.0`, published at
  `2026-12-26T18:24:20Z`; general availability, not a pre-release and not a
  draft, and not withdrawn. The release assets
  `https://github.com/yarilc/bbrelay/releases/download/v0.1.0/bbrelay-0.1.0.tar`
  and
  `https://github.com/yarilc/bbrelay/releases/download/v0.1.0/SHA256SUMS`
  were both downloaded successfully.
- **Changelog review:** the tag's `CHANGELOG.md` has the `## [0.1.0] -
  2026-12-26` section with the initial release entries; reviewed.
- **Admission (design D5):** the release is admitted. `v0.1.0` is before
  `1.0.0`, so the 36-hour public-release condition does not apply; every
  other condition of the upstream update admission policy holds. From
  bbrelay `1.0.0` on, every condition applies, including the 36-hour wait.
- **Matching hashes:** the downloaded archive, the `SHA256SUMS` line and the
  archive rebuilt from tag `v0.1.0` (commit
  `734ca4b822979191be5067db2893eff55899334d`) with `python3 -I tools/pack.py`
  in a disposable clone are all the same SHA-256:

```text
53ba58e88bd5403e2b8a43812474dec9e0e84272fb858eca97ca94c35b5a7e1a  bbrelay-0.1.0.tar
```

The downloaded and rebuilt archives were also byte-identical, and
`sha256sum -c SHA256SUMS` in the download directory reported
`bbrelay-0.1.0.tar: OK`.

## `add-bbrelay-toolchain` Groups 1 and 3, part 1 (2026-12-26)

### Environment

- Session on Linux `aarch64` (kernel `7.2.11-300.fc45.aarch64`), host Python
  3.11.2, Podman 4.3.1; the workspace is on `virtiofs`.
- `hull-core` reference: read-only use of the sibling checkout at `main` with
  annotated tag `kit-ref-8` (`aac83f7e0f0901f27f78ed0c190e8c385660cfae`,
  peeling to `adea130e855e41f600bbe25c4538470ad65245a7`). No file in
  `hull-core`, `bbrelay` or another kit was changed.
- Host Python test storage: `BBRELAY_TOOLCHAIN_TEST_TMPDIR` and
  `HULL_TEST_TMPDIR` pointed to a private `0700` directory under
  `.scratch/add-bbrelay-toolchain/`; `HULL_REFERENCE_DIR` named the sibling
  `hull-core` and `BBRELAY_TOOLCHAIN_REQUIRE_REFERENCE=1`.
- PowerShell checks ran offline in cached `localhost/powershell:1.1.0`
  (PowerShell 7.6.11, PSScriptAnalyzer 1.25.0), with the checkout mounted
  read-only, `--network=none --pull=never --user 1000:1000`, and a temporary
  `/work` tmpfs for test storage. The image has no `python3`, so
  `tests/build_ps1_tests.ps1` supplies the `py`/`python` stub that
  `openspec-toolchain` uses for the same reason; the embedded Python recipe
  validator was also run directly with host Python.

### Group 1 — repository scaffolding (tasks 1.1–1.3)

| Check | Result |
| --- | --- |
| Planner's OpenSpec update (`proposal.md`, `design.md`, `tasks.md`) | Committed alone as `10d9c3c`. `openspec validate --all --strict` reported `1 passed, 0 failed (1 items)` (`change/add-bbrelay-toolchain`); `git diff --check` passed. |
| `git check-attr eol -- build.sh build.ps1` | Pass: both report `lf`. |
| `.gitignore` | Pass: `.agents/` and `.claude/` no longer appear in `git status --short`; `__pycache__/` and `*.pyc` are ignored. |
| `AGENTS.md` and `CLAUDE.md` | Pass: the family workspace block between `<!-- family-workspace:start -->` and `<!-- family-workspace:end -->` matches `hull-core/AGENTS.md` byte for byte; `CLAUDE.md` holds only `@AGENTS.md` with the trailing newline. `VERSION` is `0.1.0`; `CHANGELOG.md` follows Keep a Changelog with `## [Unreleased]`. Committed as `4dd181d`. |
| `python3 -I ../hull-core/tools/propagate_kit.py . kit-ref-8` (dry run) | Pass: offered to write `.github/scripts/package_kit.py`, `.github/scripts/privacy.py`, `.github/workflows/ci.yml`, `.github/workflows/release.yml` and `tests/test_reference_copy.py`; reported `dry run: pass --apply to write`. |
| The same command with `--apply` | Pass: `bbrelay-toolchain: adopted kit-ref-8 (adea130e855e)`. Committed with the checked-off tasks 1.1–1.3 as `495dc10`. |
| `python3 -I .github/scripts/privacy.py hooks install` and `hooks status` | Pass: `Managed Git hooks are installed.` and `Managed Git hooks are current.` |
| `python3 -m unittest tests.test_reference_copy -v` | Pass: 2 tests, `OK` (manifest check and sibling `kit-ref-8` comparison). |
| `python3 -I .github/scripts/privacy.py staged` | Pass before the propagation commit; `git diff --cached --check` passed. |

### Group 3 — build scripts and linters (tasks 3.1–3.3)

| Check | Task | Result |
| --- | --- | --- |
| `BBRELAY_TOOLCHAIN_TEST_TMPDIR=<private 0700> HULL_TEST_TMPDIR=<private 0700> HULL_REFERENCE_DIR=<hull-core> BBRELAY_TOOLCHAIN_REQUIRE_REFERENCE=1 python3 -B -m unittest tests.test_build_sh -v` | 3.1 | Pass: 15 tests, `OK`. Temporary recipe kits exercised the default install, unchanged bytes, `0700` directory, `0644` recipe, atomic replacement, `--recipe-dir`, `--no-register-hint`, `XDG_CONFIG_HOME`, shell quoting of a path with spaces and an apostrophe, malformed recipe JSON, URL/version disagreement naming both versions, malformed SHA-256, missing recipe, recipe directory inside the kit, group- and world-writable ancestors, root refusal, unknown argument, no network or Podman tools, kit placement and the missing-tests refusal. The installed temporary recipe passed hull-core `setup/toolchains.py check` (`Toolchain recipe bbrelay 0.1.0 passes the check.`). |
| `bash -n build.sh` | 3.1 | Pass (exit 0). |
| `tests/build_ps1_tests.ps1` on PowerShell 7.6.11 (Linux, `localhost/powershell:1.1.0`, offline) | 3.2 | Pass: 12 passed, 0 failed, 1 skipped. The skipped case is the Windows-only UNC recipe directory check. The tests covered `py -3` preference, fallback to `python`, missing and too-old Python, unchanged recipe bytes, `%LOCALAPPDATA%` default and `-RecipeDir`, `-NoRegisterHint`, PowerShell-quoted `add` commands, atomic stale replacement, malformed JSON and validation-error propagation, refusal inside the kit, missing `LOCALAPPDATA`, placement and the missing-tests refusal. The image has no Python 3, so the tests stub `py`/`python` as `openspec-toolchain` does. |
| PSScriptAnalyzer 1.25.0 at warning and error severity on `build.ps1` and `tests/build_ps1_tests.ps1` | 3.2 | Pass: no findings (`PSScriptAnalyzer clean`). |
| Embedded Python recipe validator from `build.ps1`, run with host Python 3.11.2 | 3.2 | Pass on a valid recipe (`0.1.0`), a URL/version mismatch naming `0.2.0` and `0.1.0`, and a malformed SHA-256 naming the 64 lowercase hexadecimal digits requirement. |
| Windows PowerShell 5.1 and PowerShell 7 on Windows | 3.2 | **Unavailable in this session:** no Windows host. The Linux PowerShell 7 run checks the script logic with stubs, but whether the read-only attribute is published on Windows and the UNC path refusal remain for a Windows host. |
| `shellcheck` CLI and pinned ShellCheck image (`docker.io/koalaman/shellcheck@sha256:f619045892a01fc24fca1f0e496db18fc4f8db6f71bd691d3042ad33bfac6514`) | 3.3 | Initially unavailable offline (`command -v shellcheck` exit 1, image absent, `podman run --pull=never ...` exit 125 `image not known`); **completed in part 2 above**: image pulled, three SC1010 warnings fixed, final ShellCheck exit 0. |
| `python3 -I .github/scripts/privacy.py staged` before the Group 3 commit; `python3 -I .github/scripts/privacy.py check --ref refs/heads/add-bbrelay-toolchain` after it | 3.1–3.3 | Pass (exit 0). |
| `openspec validate --all --strict` | Group 3 | Pass: `1 passed, 0 failed (1 items)` (`change/add-bbrelay-toolchain`). |
| `git diff --check` | Group 3 | Pass (no whitespace errors). |

### Part 2

Groups 2 (tasks 2.1–2.3), task 3.3, task 3.4 and Group 4 (tasks 4.1–4.3) are
recorded in the part 2 section above. No merge or archive was performed.
