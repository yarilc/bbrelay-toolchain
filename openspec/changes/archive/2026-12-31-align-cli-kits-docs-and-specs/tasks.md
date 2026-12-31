# Tasks

Work on the branch `align-cli-kits-docs-and-specs`. The same unit changes `openspec-toolchain` through its own change of this name. Leave these alone: `VERSION` (`0.3.0`), `.github/`, `tests/test_reference_copy.py`, `AGENTS.md`, `CLAUDE.md`, `release-smoke.json` and `recipes/`.

Run tests with the environment of design D8. Line numbers name passages on `main` at `809a3de`; find each passage by its text.

## 1. Baseline

- [x] 1.1 On `main`, with the environment of design D8, run the unit suite and the PowerShell tests, and record each result. Verify that `python3 -I ../hull/tools/update-check.py inventory` exits 0 with `bbrelay (kits): version=0.3.0` and empty "Inventory gaps" and "Copies that differ".

## 2. Spec Purpose and docstring

- [x] 2.1 Edit the Purpose (line 5) of `openspec/specs/bbrelay-toolchain/spec.md` directly, as design D2 says, and change nothing else in that file. Verify that `git diff main -- openspec/specs/` changes only that line, and that `openspec validate --all --strict` passes.
- [x] 2.2 Change the docstring at `build.sh:85` as design D6 says. Verify that `bash -n build.sh` exits 0, that `grep -n "hull-core/" build.sh` prints nothing, and that `tests/test_build_sh.py` passes.

## 3. Smoke test and fixture

- [x] 3.1 Red: make the fixture edits of design D4 in `tests/test_smoke.py`, the new test included. Verify that `test_passing_session` and the other existing tests still pass, and that `test_missing_leave_skill_fails` fails because the unchanged script exits `0`.
- [x] 3.2 Green: change `tests/smoke-bbrelay.sh` as design D3 says. Verify:
  - every test in `tests/test_smoke.py` passes, the new one included;
  - `bash -n tests/smoke-bbrelay.sh` exits 0;
  - the script stays executable.

## 4. README

- [x] 4.1 Make the `README.md` edits of design D5. Verify:
  - `python3 -I -B -m unittest discover -s tests -p test_readme.py -v` passes;
  - `tr '\n' ' ' < README.md | grep -c 'running Podman Machine'` prints `0` (the phrase can wrap across lines);
  - every sentence that mentions the role skills also names `bbrelay-leave`;
  - the macOS and Windows sections both name `--hull-toolchain restore`;
  - the lines `- release:` and `- archive:` are unchanged (`git diff main -- README.md`);
  - a Markdown check of `README.md` (relative links, anchors) reports no problem.

## 5. Records

- [x] 5.1 Add the `### Changed` and `### Fixed` bullets of design D7 under `## [Unreleased]` in `CHANGELOG.md`. Verify that `python3 -I -B .github/scripts/package_kit.py --check-version` prints `bbrelay-toolchain 0.3.0`, that `--extract-notes 0.3.0` prints the unchanged `0.3.0` notes, and that `git diff main -- CHANGELOG.md` touches only `## [Unreleased]`.
- [x] 5.2 Add section 2 of design D7 ("kit-ref-9 adoption and hull rename") above "Release v0.3.0 publication (2026-12-28)" in `docs/validation.md`, taking its facts from `git show --stat 92742ae` and the merge `809a3de`. Verify that the `## ` headings still run newest first and that `git diff main -- docs/validation.md` only adds lines.

## 6. Integration

- [x] 6.1 Run the unit suite and the PowerShell tests again with the environment of design D8. Verify the baseline results plus the new test, and that the temporary directory is empty afterwards.
- [x] 6.2 Run `bash ../hull/tools/shellcheck.sh .` and `bash ../hull/tools/powershell.sh .` where their pinned images are present. Verify 0 findings, or record the check as unavailable with the reason and run `bash -n build.sh tests/smoke-bbrelay.sh` instead.
- [x] 6.3 Run these checks, and verify that each exits 0:
  - `python3 -I -B .github/scripts/package_kit.py --check-tag "v$(cat VERSION)"`, then the packaging dry run with `sha256sum -c SHA256SUMS`;
  - `python3 -I ../hull/tools/legacy-names.py .`, which prints nothing;
  - `python3 -I ../hull/tools/parity.py check block` (from `hull`), which reports this kit aligned;
  - `python3 -I ../hull/tools/update-check.py inventory`, with empty "Inventory gaps" and "Copies that differ";
  - `git diff --check main`;
  - `openspec validate align-cli-kits-docs-and-specs --strict` and `openspec validate --all --strict`, with 0 errors and 0 warnings;
  - `git diff --exit-code main -- VERSION .github/ tests/test_reference_copy.py AGENTS.md CLAUDE.md release-smoke.json recipes/`.
- [x] 6.4 Write section 1 of design D7 in `docs/validation.md`: every check of groups 1 to 6 with its result, the red and green runs of tasks 3.1 and 3.2, and each unavailable check with its reason. Write no workstation path, personal detail or model name.
- [x] 6.5 Before each commit, run `python3 -I -B .github/scripts/privacy.py staged`. After the last commit, run `python3 -I .github/scripts/privacy.py check --ref HEAD`. Verify that both exit 0, and record the results.

## Workflow follow-up

- The verifier checks the branch. The archiver syncs the delta into `openspec/specs/`, keeping the Purpose of task 2.1, archives the change and merges with `--no-ff` locally. Nothing is pushed until the user asks; hosted CI then runs the `x86_64` cases.
- Checks that need a Windows host with Windows PowerShell 5.1, a recreated Podman Machine on macOS or Windows, or a registered session with the real bbrelay `0.3.0` archive run after closure. The smoke test of the next kit release covers the last one.
- Once this change is merged, `hull`'s shared memory can close its open item on kit specs naming `hull-core`, through a `hull` commit outside this unit.
