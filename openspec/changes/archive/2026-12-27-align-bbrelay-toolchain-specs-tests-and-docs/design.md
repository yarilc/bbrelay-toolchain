# Design

## Context

See proposal.md, "Why". The state at `main` `b05e535`:

- `tests/test_readme.py`:
  - `test_archive_names_and_download_paths_match_version` checks the kit's own archive names and download paths against `VERSION`.
  - `test_pinned_bbrelay_version_and_url_match_recipe` checks the bbrelay release against `recipes/bbrelay.json`, but first asserts `RECIPE['version'] == VERSION` (line 29).
- `tests/test_build_sh.py` builds its fixture recipe with `VERSION` as the bbrelay version. `test_committed_recipe_builds_unchanged_and_passes_the_hull_core_check` runs hull-core's recipe check on the committed recipe and expects `Toolchain recipe bbrelay {VERSION} passes the check.`. Its last test names a kit release directory `bbrelay-toolchain-v{VERSION}`, which is the one correct use of `VERSION` in this file.
- The other tests need no change:
  - `tests/test_smoke.py` and `tests/smoke-bbrelay.sh` read the version from the recipe.
  - `tests/test_release.py` compares `VERSION` with `CHANGELOG.md` and `release-smoke.json`, which are kit files.
  - `tests/test_recipes.py` holds the constants of the current pin: `0.2.0` and the pin record heading. These change with the pin, through the pin procedure.
  - `tests/build_ps1_tests.ps1` uses a fixture recipe with a literal `0.2.0` and never reads `VERSION`.
  - `tests/test_reference_copy.py` reads no version.
- `README.md` names kit `v0.2.0` archives and bbrelay `0.2.0` and never says that the two are different numbers. Its rollback bullet says "build and register the previous kit release, or run `--hull-toolchain add` with its previously generated recipe". `build.sh` and `build.ps1` always write `bbrelay.json` to the same default directory, so after an upgrade the previous recipe is gone from there.
- `build.sh` (lines 177-182) and `build.ps1` (lines 241-249) register from `<kit>/tests` when the kit's parent is the root or holds the recipe directory, and stop when `tests/` is missing. This implements hull-core `toolchain-releases` "A kit outside a subdirectory stops with relocation guidance", and both test suites cover it. The kit spec does not have it.
- The kit spec's "Registration commands" says that both scripts print the `add` command after every success. `--no-register-hint` and `-NoRegisterHint` suppress it, as the README documents and both test suites check.

## Goals / Non-Goals

**Goals:**

- No kit test ties `VERSION` to the bbrelay pin, and a test shows that a kit-only release README passes.
- Every current check of the README, the recipe and the build output keeps running, each against its own source: `VERSION` or the recipe.
- The README and the kit spec describe what the scripts already do.

**Non-Goals:**

- Changing `build.sh`, `build.ps1`, the recipe, `VERSION`, `release.json`, `release-smoke.json`, the `.github/` reference copies, `tests/test_recipes.py`, `tests/test_smoke.py`, `tests/test_release.py` or `tests/build_ps1_tests.ps1`.
- Versioned recipe file names, or a build option that keeps the previous recipe. The README explains the current behavior instead.
- Making `tests/test_build_sh.py` copy files without their extended attributes, so that it can run on `/hull-scratch` (D7).
- A kit release.

## Decisions

### D1. Two README checks, each against its own source

`tests/test_readme.py` gains two module-level helpers:
- `kit_release_problems(readme, version)` returns the problems that today's `test_archive_names_and_download_paths_match_version` asserts. These are a download URL for each `bbrelay-toolchain-v<version>.tar.gz` and `.zip`, and the rule that every `bbrelay-toolchain-vX.Y.Z` archive name and every `/bbrelay-toolchain/releases/download/vX.Y.Z/` path names `<version>`.
- `bbrelay_pin_problems(readme, recipe)` returns the README texts that the recipe requires and that are missing. These are `` `<version>` `` and `` `bbrelay <version>` ``, `bbrelay-<version>.tar`, the release tag URL, the source URL, the SHA-256 and the bbrelay README link. Today's test asserts the bare `<version>`; the code-span forms are stricter, and the README already holds both, at lines 4 and 19.

The two existing tests assert that their helper returns `[]`. The pin test keeps its checks of the recipe name and of the source URL form, and drops the equality with `VERSION`.

The new test `test_kit_release_version_is_independent_of_the_bbrelay_pin`:
1. Rewrites only the kit patterns of the README, `bbrelay-toolchain-v<VERSION>` and `/bbrelay-toolchain/releases/download/v<VERSION>/`, to `9.9.9`.
2. Asserts that `kit_release_problems(rewritten, '9.9.9')` and `bbrelay_pin_problems(rewritten, RECIPE)` are both `[]`.
3. Asserts that the unchanged README fails `kit_release_problems` for `9.9.9`.
4. Asserts the README sentence of D4 that states the independence.

This checks a kit-only release in memory, with no fixture files.

Alternatives considered:
- Delete only line 29. Rejected: nothing would catch the coupling coming back, and the README distinction would stay unchecked.
- A committed copy of a bumped README. Rejected: it goes stale at every release.

### D2. The build tests take the bbrelay version from the recipe

`tests/test_build_sh.py` adds `BBRELAY_VERSION`, read from `recipes/bbrelay.json`. The fixture recipe takes its `version`, URL and note from it. So do the expected `Installed the bbrelay toolchain recipe (bbrelay ...)` and `Toolchain recipe bbrelay ... passes the check.` lines, and the expected versions of the malformed-recipe cases. `VERSION` stays only in the name of the kit release directory `bbrelay-toolchain-v{VERSION}`.

Alternative: a synthetic fixture version such as `9.8.7`. Rejected: `build.sh` never reads `VERSION`, so a synthetic value guards nothing more. The fixture would also stop looking like the real pin.

### D3. Kit-only release simulation as the red-green check

A disposable copy moves the kit files to `0.2.1` and keeps `recipes/bbrelay.json` at bbrelay `0.2.0`:
- `VERSION`;
- the README's kit archive names and download paths;
- a dated `## [0.2.1]` section in `CHANGELOG.md`;
- the `version` of `release-smoke.json`.

The full suite must fail there on `main`'s tests (S2) and pass with D1 and D2 (S3). `package_kit.py --check-version` must accept the copy in both cases. The simulation is a check run in scratch, never a committed fixture. D1's in-memory test is the committed guard.

### D4. README wording

`tests/test_readme.py` checks the rollback section through phrases, all of which stay:
- `**Upgrade:**` and `**Roll back:**`;
- at least two `.bbrelay/` and two `bbrelay init`;
- twice "between units, with no assignment open";
- "receive the new CLI live", "refuses the old board", "receive the previous CLI live" and "refuses the current board";
- twice "the sessions join the new board again" and twice "the coordinator queues the open units again".

D1 and this section add "independent of the bbrelay version that the recipe pins", and, in the rollback section, "from the previous kit release directory", "replaced the previous recipe", `--recipe-dir` and `-RecipeDir`.

After the paragraph in `### Releases` that ends "stay in the repository.", add:

```markdown
The kit has its own release version, independent of the bbrelay version that
the recipe pins: a kit release can change the kit alone and keep the same
bbrelay pin. The archive names and paths below carry the kit version, and
"What a session gets" names the pinned bbrelay release.
```

In `## Upgrading and rolling back`, the upgrade bullet's last sentence and the whole rollback bullet become:

```markdown
  queues the open units again. Keep the previous kit directory until you no
  longer need to roll back: rolling back builds from it.
- **Roll back:** run `./build.sh` or `.\build.ps1` again from the previous
  kit release directory, then run the `--hull-toolchain add` command it
  prints. Every kit release writes `bbrelay.json` to the same default recipe
  directory, so the upgrade's build replaced the previous recipe there.
  Register an earlier recipe directly only if its build wrote it to another
  directory with `--recipe-dir` or `-RecipeDir`, or you kept a copy of it.
  Run `add` **between units, with no assignment open**. Running sessions
  receive the previous CLI live; their next `bbrelay` command refuses the
  current board. Remove `.bbrelay/` and run `bbrelay init`; the sessions join
  the new board again, and the coordinator queues the open units again.
```

This matches hull-core `toolchain-releases`, scenario "Upgrade and rollback": the rollback registers the previous version's recipe again.

### D5. Spec deltas

Added requirements:
- **"Build stops for a kit outside a subdirectory"** states the kit's side of hull-core's relocation requirement, with the register-from-`tests/` condition of both scripts. Its scenarios match `test_kit_directly_under_home_without_tests_is_refused` and `test_kit_below_a_subdirectory_registers_from_the_kit`, and the PowerShell cases "A kit directly under home without tests is refused before writing" and "A kit below a subdirectory registers from the kit".
- **"Build refuses untrusted locations"** covers the root refusal and the ancestor rule that README lines 98-103 document and `test_root_is_refused_before_writing` and `test_group_or_world_writable_ancestor_is_refused` check. It also covers the drive-letter rule of README line 153 and the Windows-only PowerShell case "UNC recipe directory is refused on Windows".
- **"README separates the kit and bbrelay versions"** and **"Rollback builds the previous kit release"** are new requirements, not a MODIFIED "Operator documentation". Adding both texts there takes its description past 500 characters, which `openspec validate --strict` rejects. "Operator documentation" stays as it is.

Modified requirements:
- **"Registration commands"** names the hint options, which the current text contradicts. Its scenario "Printed command" stays, and "Build without the registration hint" is new.
- **"Kit release files"** states that `VERSION` is independent of the pin. Its scenario "Reference copy check" stays, and "Kit-only release" is the D3 simulation.

Reviewed, with no change:
- "Recipe pins a bbrelay release", "Recipe session settings", "Pin verification record", "Build installs the recipe outside the kit", "Recipe passes the hull-core recipe check" and "Session smoke test" match the scripts and tests.
- "Windows recipe is read-only" keeps one scenario. hull-core `toolchain-kit-windows-recipes` holds the rebuild and failed-rebuild cases for every kit. The kit tests cover the rebuild but not a failed replacement, so the kit spec adds no scenario it cannot test.
- `toolchain-kit-storage` concerns recipes that use `/hull-cache` or `/hull-scratch`. The bbrelay recipe declares no `env` or `state`, so its README states no minimum Hull. See the Open Questions for the smoke test requirement.

### D6. Changelog and validation record

Under `## [Unreleased]` in `CHANGELOG.md` (`## [0.2.0]` and `VERSION` stay):

```markdown
### Fixed

- The README and `build.sh` tests no longer require the kit version in
  `VERSION` to equal the pinned bbrelay version, so a kit release can keep
  its bbrelay pin; `README.md` now says that the two versions are
  independent.
- The rollback steps in `README.md` build the previous kit release again,
  because every build replaces `bbrelay.json` in the same default recipe
  directory.
```

`docs/validation.md` gets a `## align-bbrelay-toolchain-specs-tests-and-docs (<date>)` section at the top, since newer records come first. It holds the environment and one row per check that task 4.9 lists, with each unavailable check and its reason. It names no workstation path or AI model, and uses `<private>` for temporary directories, as the earlier records do.

The GFM table check also finds two rows in earlier records whose code spans hold an unescaped `|`, which GitHub splits into an extra cell: the `--report-smoke` rows at lines 34 and 235. Escaping those two pipes as `\|` changes their rendering only.

### D7. Check environment

The temporary directory must allow both executables and the extended attributes that `shutil.copy2` copies, and be private, `0700`:
- `/tmp` is `noexec`, which breaks the stubs of `tests/test_build_sh.py` (`id`, `podman`, `curl`, `wget`) and the fake CLI of `tests/test_smoke.py`.
- `/hull-scratch` allows executables. There, `shutil.copy2` in the `setUp` of `tests/test_build_sh.py` fails with `PermissionError` from `os.setxattr`: the workspace files carry the `nfs_t` SELinux label of the virtiofs mount (S5).
- A new directory under the workspace's `.scratch/<topic>/` meets both conditions, which is also the location that `AGENTS.md` names for test storage.

So `TMPDIR`, `BBRELAY_TOOLCHAIN_TEST_TMPDIR` and `HULL_TEST_TMPDIR` point there, and the runner removes the directory afterwards. The brief suggested a directory outside the workspace; S5 shows that in this session none works.

The suite runs in the live checkout on the change branch. Its sibling `hull-core` satisfies `test_sibling_reference_tag`, and `HULL_REFERENCE_DIR=../hull-core` with `BBRELAY_TOOLCHAIN_REQUIRE_REFERENCE=1` runs the recipe checks.

Some checks are not available locally, and the runner records each as unavailable, with its reason:
- The pinned ShellCheck image `docker.io/koalaman/shellcheck@sha256:f619...6514` is not present in the session's engine (S4), and the change touches no shell script.
- markdownlint is not installed; the Markdown link, anchor and GFM table check replaces it.
- A live Hull session with the toolchain registered is not available here, and the change touches neither the recipe nor the smoke script.

## Spikes

The spikes ran on disposable clones of `main` at `b05e535` in the workspace scratch, on Linux `aarch64` with Python 3.11.2. The hull-core checkout was linked beside the clones. Each suite ran as `python3 -I -B -m unittest discover -s tests -v`, with `HULL_REFERENCE_DIR=<hull-core>` and `BBRELAY_TOOLCHAIN_REQUIRE_REFERENCE=1`, and with `TMPDIR`, `BBRELAY_TOOLCHAIN_TEST_TMPDIR` and `HULL_TEST_TMPDIR` set to a private directory in the scratch. The trees were:
- `base`, the unchanged `main`;
- `spike`, with D1, D2, D4 and the changelog entries;
- `bump-base` and `bump-spike`, with D3's simulation applied to `base` and to `spike`.

- **S1. Does `main` pass with the gate?** `base`: `Ran 42 tests`, `OK`, 0 skips. `package_kit.py --check-version`: `bbrelay-toolchain 0.2.0`.
- **S2. Does a kit-only release fail on `main`'s tests?** `bump-base` (kit `0.2.1`, bbrelay `0.2.0`): `Ran 42 tests`, `FAILED (failures=2)`, and nothing else.
  - `test_readme.ReadmeTests.test_pinned_bbrelay_version_and_url_match_recipe` failed with `AssertionError: '0.2.0' != '0.2.1'`.
  - `test_build_sh.BuildShTests.test_committed_recipe_builds_unchanged_and_passes_the_hull_core_check` failed with `'Toolchain recipe bbrelay 0.2.1 passes the check.' not found in 'Toolchain recipe bbrelay 0.2.0 passes the check.\n'`.
  - `package_kit.py --check-version` still accepted the copy: `bbrelay-toolchain 0.2.1`.
- **S3. Do the planned edits pass with both versions?** `spike`: `Ran 43 tests`, `OK`, 0 skips. `bump-spike`: `Ran 43 tests`, `OK`, 0 skips, and `--check-version` printed `bbrelay-toolchain 0.2.1`.
- **S4. Do the release tools and the PowerShell checks pass on `spike`?**
  - `package_kit.py --check-version` printed `bbrelay-toolchain 0.2.0`, and `--check-tag v0.2.0` printed `bbrelay-toolchain v0.2.0`.
  - `--extract-notes 0.2.0` printed the `0.2.0` body, which starts `### Changed`.
  - `--tag v0.2.0 --output-dir <private>` printed `Packaged bbrelay-toolchain-v0.2.0.tar.gz and bbrelay-toolchain-v0.2.0.zip (7 files)`, and `sha256sum -c SHA256SUMS` reported both `OK`. Its digests differ from the published v0.2.0 assets because `README.md` and `CHANGELOG.md` changed.
  - `update-check.py inventory`, on the live checkouts, printed `bbrelay (kits): version=0.2.0`, with no inventory gaps and no differing copies.
  - `tests/build_ps1_tests.ps1` ran offline in `localhost/powershell:1.1.0` with `--network=none --pull=never --user 1000:1000`, a read-only checkout and a `/work` tmpfs: `Passed: 12, failed: 0, skipped: 1`. The skip is the Windows-only UNC case.
  - `HULL_POWERSHELL_IMAGE=localhost/powershell:1.1.0 bash ../hull-core/tools/powershell.sh <spike>` ran PSScriptAnalyzer 1.25.0 at warning level with no findings, exit 0.
  - `podman image exists` for the pinned ShellCheck image exited 1.
- **S5. Which temporary directory works here?** `shutil.copy2` of `build.sh`, then running the copy:
  - `/tmp`: the copy works; running it fails with `PermissionError` (`noexec`).
  - `/hull-scratch`: `PermissionError` from the copy; running it works.
  - the workspace scratch: both work.

  A first `base` run on `/hull-scratch` gave 16 errors, all in `setUp` of `tests/test_build_sh.py`, from `os.setxattr`.
- **S6. Do the Markdown and whitespace checks pass on `spike`?** `git diff --check` exited 0. The link, anchor and GFM table check of `README.md`, `CHANGELOG.md`, `AGENTS.md` and `docs/validation.md` reported only the two rows of D6.

## Risks / Trade-offs

- [The README's code-span version checks are stricter than the bare version check] → The README holds both forms today, as S3 confirms. The next pin update changes them together with the recipe.
- [`tests/test_recipes.py` keeps literal `0.2.0` values] → They are the pin's own constants, checked against the recipe and the pin record, and they change with the pin. A kit-only release leaves them valid, as S3 confirms.
- [The workspace scratch holds test files during the run] → The directory is private and removed afterwards, under the workspace rule for session scratch.

## Open Questions

- hull-core `toolchain-kit-storage` "Smoke tests refuse an older Hull" reads as written for every kit smoke test. It checks recipe variables that point at `/hull-cache` and `/hull-scratch`, and the bbrelay recipe has none. This change reads it as limited to such kits, like "Kits state the minimum Hull", and `tests/smoke-bbrelay.sh` stays as it is. If hull-core means it for every kit, a hull-core change can say so; the specs and tasks of this change would not differ.
