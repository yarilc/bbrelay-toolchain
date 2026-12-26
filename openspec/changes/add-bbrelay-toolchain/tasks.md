# Tasks

Group 1 (task 1.3) needs the hull-core tag `kit-ref-8`, whose `.github/` copies hold the public baselines of `bbrelay` and `bbrelay-toolchain` for the privacy check. Group 2 needs the bbrelay release `v0.1.0`, which the `bbrelay` repository publishes at the end of its change `add-bbrelay`. Group 3 needs neither. The tests of groups 1 and 3 use recipes written in temporary directories. Group 4 builds on all three.

## 1. Repository scaffolding

- [x] 1.1 Add `.gitattributes` with `eol=lf` for `*.sh`, `*.py`, `*.ps1`, `*.json` and `*.md`. Add `.gitignore` for `__pycache__/`, `*.pyc`, `.agents` and `.claude`, as in `openspec-toolchain`. Verify that `git check-attr eol -- build.sh build.ps1` reports `lf`, and that `git status` no longer lists `.agents/` or `.claude/`.
- [x] 1.2 Add `AGENTS.md`, with the kit introduction and the family workspace block copied unchanged from hull-core, and `CLAUDE.md` holding only `@AGENTS.md`. Add `VERSION` (`0.1.0`, design D4) and a Keep-a-Changelog `CHANGELOG.md` with an `[Unreleased]` section. Verify that the block matches hull-core's `AGENTS.md` byte for byte between its markers.
- [x] 1.3 Commit the scaffolding. Then, with a clean tree, run hull-core `python3 -I tools/propagate_kit.py <kit> kit-ref-8`, first as a dry run and then with `--apply`. This copies `.github/` and renders `tests/test_reference_copy.py`. Install the privacy hooks with `python3 -I .github/scripts/privacy.py hooks install`. Verify that `python3 -m unittest tests.test_reference_copy -v` passes.

## 2. Recipe and pin (`bbrelay-toolchain`)

- [x] 2.1 Verify the pin of bbrelay `v0.1.0` (design D6): download `bbrelay-0.1.0.tar` and `SHA256SUMS` from the release into `.scratch/bbrelay-pin/`, rebuild the archive with `tools/pack.py` from the tag in a disposable clone of `bbrelay` there, and write the admission record of design D5. Record the three in `docs/validation.md`, then remove the scratch directory. Verify against the scenario "First pin": both SHA-256 values are equal.
- [x] 2.2 Write `recipes/bbrelay.json` (design D2) as in "Recipe pins a bbrelay release" and "Recipe session settings", with the SHA-256 recorded in 2.1. Verify with `tests/test_recipes.py`, which checks every field, the URL against the version (scenario "URL and version disagree"), and that the SHA-256 equals the one in `docs/validation.md`.
- [x] 2.3 Add the hull-core recipe check to `tests/test_recipes.py`: discovery through `HULL_REFERENCE_DIR` or `../hull-core`, a skip without a checkout, and failure under `BBRELAY_TOOLCHAIN_REQUIRE_REFERENCE=1`. Verify that `check` passes with the hull-core `main` checkout, and that the tests skip without a checkout and fail under the variable.

## 3. Build scripts (`bbrelay-toolchain`)

- [x] 3.1 Write `build.sh` (design D3), following the structure of `openspec-toolchain`:
  - `--recipe-dir` and `--no-register-hint`;
  - the checks of the committed recipe;
  - refusal of root, of a recipe directory inside the kit, and of group- or world-writable ancestors;
  - a `0700` directory, an atomic copy, and the printed `add` command with the download note.

  Verify with `tests/test_build_sh.py` against the scenarios of "Build installs the recipe outside the kit" and "Registration commands", including no network access, a malformed recipe and no hint after a failure. Run the hull-core recipe check on the installed recipe.
- [x] 3.2 Write `build.ps1`:
  - `-RecipeDir` and `-NoRegisterHint`;
  - Python found as `py -3` or `python`;
  - the same recipe checks;
  - an unchanged copy with the read-only attribute;
  - PowerShell-quoted `add` commands.

  Verify with `tests/build_ps1_tests.ps1` in the pinned PowerShell 7 image, as hull-core `tools/powershell.sh` runs it, and with PSScriptAnalyzer at warning level. Record Windows PowerShell 5.1 as unavailable in the session.
- [ ] 3.3 Run the pinned ShellCheck at warning level on every tracked shell script, and fix every finding. Verify that the run is clean.
- [x] 3.4 Write `README.md` (requirement "Operator documentation"): installation from a kit release on each platform, registration, the pinned bbrelay version and its release, upgrade and rollback, each starting from a new board, and a pointer to the bbrelay README for group setup and commands. Verify with `tests/test_readme.py`: the archive names match `VERSION`, and the bbrelay version and URL match the recipe.

## 4. Smoke test, release files and validation (`bbrelay-toolchain`)

- [ ] 4.1 Write `tests/smoke-bbrelay.sh` as in "Session smoke test" (design D7): the resolved path and version, `bbrelay init` with the role skills checked, and a unit through the five roles on a temporary board and Git repository with stub OpenSpec skills, offline. Verify with `tests/test_smoke.py` against a fake `/toolchains` root that holds the extracted `v0.1.0` archive, for the passing case and the missing-toolchain case, and check that no temporary files remain.
- [ ] 4.2 Add `release.json`, listing `tests/smoke-bbrelay.sh`, and an empty `release-smoke.json`. Verify with `tests/test_release.py`, if `kit-ref-8` provides it, or else with the packaging dry-run of `.github/scripts/package_kit.py`, including the checksum check.
- [ ] 4.3 Complete `docs/validation.md`, listing every check of this change with its result, or as unavailable in the session with the reason. Run the full unit suite with `BBRELAY_TOOLCHAIN_REQUIRE_REFERENCE=1` and `HULL_REFERENCE_DIR` set to the hull-core `main` checkout. Then run `openspec validate --all --strict`, `git diff --check`, and `python3 -I .github/scripts/privacy.py check --ref refs/heads/<branch>`. The `.github/scripts/privacy.py` that task 1.3 copies from `kit-ref-8` already holds the kit's public baseline (`049c1060ca53208f1d9f1c411d680b6a3ab0be7e`), so the privacy check runs directly, with no later propagation. Verify that everything passes with no skips, and record it in `docs/validation.md`.

## Follow-up after closure

- Register the installed recipe with a Hull wrapper on native Linux `x86_64` and `aarch64`, and run `bash tests/smoke-bbrelay.sh` in a session. Record both results in `release-smoke.json` for the first release.
- macOS Apple Silicon: build, `add`, smoke test, then `--hull-toolchain restore` after recreating the machine.
- Windows: `build.ps1` and the printed `add` on Windows PowerShell 5.1 and PowerShell 7, then `--hull-toolchain restore` after recreating the machine.

## Workflow follow-up

- Archive the change after review, then sync `bbrelay-toolchain` to the main specs.
- Already done before this change's implementation: a hull-core maintenance update added the public baselines of `bbrelay` (`daa8aa4badc7e2c3b81d318cbe818fb7dffa4bc8`) and `bbrelay-toolchain` (`049c1060ca53208f1d9f1c411d680b6a3ab0be7e`) to `.github/scripts/privacy.py` and `toolchain-kit/.github/scripts/privacy.py`, and tagged `kit-ref-8`, which task 1.3 adopts. The family change below does not repeat it.
- A single hull-core family change to admit the eleventh kit:
  - `tools/parity.py`;
  - the kit count in the family workspace block and in `family-alignment`;
  - the repository table in `docs/toolchains.md`;
  - the bbrelay pin in `tools/update-inputs.json`, owned by `recipes/bbrelay.json`;
  - the rule of design D5 in `upstream-update-admission`, with its support in `upstream-update-check` and `tools/update-check.py`: no 36-hour wait for bbrelay releases before `1.0.0`, every condition from `1.0.0` on;
  - `kit-ref-8` adopted by the ten existing kits, in the same pass as the `AGENTS.md` block sync.
- Record in the shared memory that `bbrelay` is an independent sibling checkout outside the family, and add `.bbrelay/` to the items it says never to delete at the workspace root.
- Publish the kit `v0.1.0` following hull-core `toolchain-releases`.
