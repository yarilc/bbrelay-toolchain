# Tasks

Work on the branch `align-bbrelay-toolchain-specs-tests-and-docs` from `main` `b05e535`, in the live checkout, which has the sibling `hull-core`. Every suite run uses the environment of design D7:
- a new private `0700` directory under the workspace's `.scratch/<topic>/`;
- `TMPDIR`, `BBRELAY_TOOLCHAIN_TEST_TMPDIR` and `HULL_TEST_TMPDIR` pointing at it;
- `HULL_REFERENCE_DIR=../hull-core` and `BBRELAY_TOOLCHAIN_REQUIRE_REFERENCE=1`;
- `python3 -I -B -m unittest discover -s tests -v`.

Remove the directory, and every disposable clone, once the results are recorded. Do not change `VERSION`, `recipes/`, `release.json`, `release-smoke.json`, `.github/`, `build.sh` or `build.ps1`.

## 1. Kit version independent of the bbrelay pin

- [ ] 1.1 Red. Make a disposable clone of `main` under `.scratch/<topic>/`, link `hull-core` beside it, and apply the kit-only release simulation of design D3:
  - `VERSION`, the README's kit archive names and download paths, and the `version` of `release-smoke.json` at `0.2.1`;
  - a dated `## [0.2.1]` section in `CHANGELOG.md`;
  - `recipes/bbrelay.json` unchanged.

  Verify that the suite reports `FAILED (failures=2)` and nothing else. The two failures must be `test_pinned_bbrelay_version_and_url_match_recipe` and `test_committed_recipe_builds_unchanged_and_passes_the_hull_core_check`, as in spike S2. `package_kit.py --check-version` must print `bbrelay-toolchain 0.2.1`. Keep the simulation steps as a script in the scratch for task 1.6.
- [ ] 1.2 In `tests/test_readme.py`, add the helpers `kit_release_problems` and `bbrelay_pin_problems` of design D1. Rewrite `test_archive_names_and_download_paths_match_version` and `test_pinned_bbrelay_version_and_url_match_recipe` to assert that they return `[]`, and drop the `RECIPE['version'] == VERSION` assertion. Add `test_kit_release_version_is_independent_of_the_bbrelay_pin`. Verify that `python3 -I -B -m unittest tests.test_readme -v` fails only the new test, and only on the missing sentence "independent of the bbrelay version that the recipe pins".
- [ ] 1.3 Add the `### Releases` paragraph of design D4 to `README.md`. Verify that `tests.test_readme` passes.
- [ ] 1.4 In `tests/test_build_sh.py`, add `BBRELAY_VERSION`, read from `recipes/bbrelay.json`, and use it as design D2 lists:
  - the fixture recipe's version, URL and note;
  - the expected `Installed the bbrelay toolchain recipe (bbrelay ...)` and `Toolchain recipe bbrelay ... passes the check.` lines;
  - the malformed-recipe cases.

  Verify that `tests.test_build_sh` passes. `grep -n '\bVERSION\b' tests/test_build_sh.py` must show `VERSION` only in its definition and in the kit directory name `bbrelay-toolchain-v{VERSION}`.
- [ ] 1.5 Add the `### Fixed` heading and its first entry of design D6 under `## [Unreleased]` in `CHANGELOG.md`. Verify that `tests.test_release` passes, and that `git diff main -- CHANGELOG.md` adds lines under `## [Unreleased]` only.
- [ ] 1.6 Green. Apply the simulation of task 1.1 to a new disposable clone of the branch. Verify that the suite reports `OK` with 0 skips, and that `package_kit.py --check-version` prints `bbrelay-toolchain 0.2.1`, as in spike S3. Then remove both clones.

## 2. Rollback from the previous kit release

- [ ] 2.1 Red. In `test_upgrade_and_rollback_start_from_a_new_board`, keep every current assertion (design D4). Add the phrases "from the previous kit release directory" and "replaced the previous recipe", and `--recipe-dir` and `-RecipeDir`, all inside the rollback section. Verify that the test fails on the current README.
- [ ] 2.2 Replace the end of the upgrade bullet and the whole rollback bullet in `README.md` with the text of design D4. Verify that `tests.test_readme` passes, and that the rollback bullet no longer says "previously generated recipe".
- [ ] 2.3 Add the second `### Fixed` entry of design D6 to `CHANGELOG.md`. Verify that `tests.test_release` passes.

## 3. Behavior that the spec now states

- [ ] 3.1 Check that the existing tests cover each new or modified requirement, and record the mapping in the validation record of task 4.9:
  - "Build stops for a kit outside a subdirectory": `test_kit_directly_under_home_without_tests_is_refused` and `test_kit_below_a_subdirectory_registers_from_the_kit`, and the PowerShell cases "A kit directly under home without tests is refused before writing" and "A kit below a subdirectory registers from the kit".
  - "Build refuses untrusted locations": `test_root_is_refused_before_writing` and `test_group_or_world_writable_ancestor_is_refused`, and the Windows-only PowerShell case "UNC recipe directory is refused on Windows".
  - "Registration commands": `test_no_register_hint_suppresses_paths_and_commands` and the PowerShell case "python is used without py and -NoRegisterHint suppresses commands".
  - The README requirements and "Kit release files": the tests of groups 1 and 2, and the simulation of task 1.6.

  Verify that every named test exists and passes, and that `git diff --exit-code main -- build.sh build.ps1` exits 0.

## 4. Integration checks and validation record

- [ ] 4.1 Run the full suite. Verify `OK`, 0 skips and `Ran 43 tests`: the 42 of `main` plus the test of task 1.2.
- [ ] 4.2 Run `tests/build_ps1_tests.ps1` offline in `localhost/powershell:1.1.0`, as hull-core `tools/powershell.sh` runs it, and PSScriptAnalyzer 1.25.0 at warning level. Verify `Passed: 12, failed: 0, skipped: 1`, where the skip is the Windows-only UNC case, and no PSScriptAnalyzer findings.
- [ ] 4.3 Run `.github/scripts/package_kit.py`:
  - `--check-version`, which must print `bbrelay-toolchain 0.2.0`;
  - `--check-tag v0.2.0`, which must print `bbrelay-toolchain v0.2.0`;
  - `--extract-notes 0.2.0`, which must print the unchanged `0.2.0` body;
  - the dry run `--tag v0.2.0 --output-dir <private>`, followed by `sha256sum -c SHA256SUMS`.

  Verify both archives `OK`. Their digests differ from the published assets because `README.md` and `CHANGELOG.md` changed: record them as dry-run digests, not as release digests.
- [ ] 4.4 Run `python3 -I tools/update-check.py inventory` from hull-core. Verify that it reports `bbrelay (kits): version=0.2.0`, with no inventory gaps and no differing copies.
- [ ] 4.5 Run the pinned ShellCheck image on the tracked shell scripts if `podman image exists` finds it. Otherwise, record it as unavailable, with that reason, and note that no shell script changed.
- [ ] 4.6 Check the Markdown:
  - Run `git diff --check main`.
  - Check the relative links, anchors and GFM table cell counts of `README.md`, `CHANGELOG.md`, `AGENTS.md` and `docs/validation.md`.
  - Escape the unescaped `|` in the code spans of the two `--report-smoke` rows of design D6 as `\|`.

  Verify that the table check then reports no row with the wrong number of cells.
- [ ] 4.7 Verify the scope: `git diff --exit-code main -- VERSION recipes/ release.json release-smoke.json .github/ build.sh build.ps1 tests/test_recipes.py tests/test_smoke.py tests/test_release.py tests/test_reference_copy.py tests/build_ps1_tests.ps1 tests/smoke-bbrelay.sh` must exit 0. `git diff main -- CHANGELOG.md` must leave `## [0.2.0]` unchanged.
- [ ] 4.8 Run `openspec validate align-bbrelay-toolchain-specs-tests-and-docs --strict` and `openspec validate --all --strict`. Verify 0 errors and 0 warnings.
- [ ] 4.9 Add the section `## align-bbrelay-toolchain-specs-tests-and-docs (<date>)` at the top of `docs/validation.md`. List the environment first:
  - Linux `aarch64` with Python 3.11.2;
  - the private temporary directory of design D7;
  - `localhost/powershell:1.1.0` offline;
  - `HULL_REFERENCE_DIR=<hull-core>` with `BBRELAY_TOOLCHAIN_REQUIRE_REFERENCE=1`.

  Then add one row per check:
  - tasks 1.1, 1.6, 3.1 and 4.1-4.8;
  - `privacy.py check`;
  - unavailable: ShellCheck, unless task 4.5 ran it; markdownlint, which is not installed and is replaced by the check of task 4.6; and the live Hull session smoke test, because no session is available and neither the recipe nor the smoke script changed.

  Name no workstation path or AI model. Verify with `git diff --check main` and the table check of task 4.6.
- [ ] 4.10 Commit the change, then run `python3 -I .github/scripts/privacy.py check --ref refs/heads/align-bbrelay-toolchain-specs-tests-and-docs`. Verify that it passes, record the result in the row of task 4.9, and commit the record. Run the check again on the final commit and verify that it still passes. Remove the scratch directory of this change.

## Workflow follow-up

- The verifier checks the branch against these artifacts. The archiver then syncs `bbrelay-toolchain` to the main spec, archives the change, and merges it into `main` with `--no-ff`. Nobody pushes until the maintainer asks.
- Hosted CI and the live Hull session smoke test run at the next kit release, which this change does not make.
- The open question of the design, on "Smoke tests refuse an older Hull", is for hull-core.
