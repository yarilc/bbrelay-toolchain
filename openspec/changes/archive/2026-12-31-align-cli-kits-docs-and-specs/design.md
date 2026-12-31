# Design

## Context

See `proposal.md` for the motivation. This change and the change of the same name in `openspec-toolchain` together carry out one unit. Every finding was checked against `main` at `809a3de`. The line numbers below are those of that commit; the implementer finds each passage by its text.

| Finding | Evidence |
| --- | --- |
| Spec names `hull-core` | `openspec/specs/bbrelay-toolchain/spec.md:110-119` ("Recipe passes the hull-core recipe check": "the sibling `hull-core`", "a hull-core checkout") and `:163` ("that hull-core requires"). The tests look for `HULL_REFERENCE_DIR`, else the sibling `hull`, and assemble `hull-core` from it (`tests/test_recipes.py:53-93`, `tests/test_build_sh.py:84-113`). `hull`'s `openspec/workspace-history/memory/open-items.md` lists these lines as an open item |
| Six bbrelay skills | bbrelay `v0.3.0` ships `share/bbrelay/skills/bbrelay-{coordinator,planner,runner,verifier,archiver,leave}/` with `SKILL.md` and `agents/openai.yaml` each. `bin/bbrelay` defines `SKILL_NAMES = ROLE_SKILLS + (LEAVE_SKILL,)` (line 888) and `SKILL_FOLDERS = (".agents/skills", ".claude/skills", ".rovodev/skills")` (line 884). `init` prints `bbrelay skills in .agents/skills/, .claude/skills/, .rovodev/skills/: N files written, M already current.` (line 1396). The bbrelay README calls them "bbrelay skills, the five role skills and `bbrelay-leave`" |
| Smoke test checks five | `tests/smoke-bbrelay.sh:74-87` loops over the five roles only; its comment (lines 10-12) says "the installed role skills" |
| Fixture follows `0.2.0` | In `tests/test_smoke.py`, `ROLES` (line 29), the fixture `init` (lines 128-140, which prints "Role skills installed.") and `install_fixture` (lines 246-258) know only the five role skills. No real archive is in the workspace (`../bbrelay/dist/` is absent), so the local runs use the fixture |
| "role skills" | Spec Purpose (line 5), "Session smoke test" (lines 122, 126); `README.md:22` and `:219` |
| Docstring | `build.sh:85` names `hull-core/setup/common.py:trusted()`, which is now `hull`'s `setup/common.py:221` |
| README lead | `README.md:4-5`: "the Hull wrappers (`hull-core` and its sibling wrappers)". Line 117 already names "the seven Hull products" |
| Library location | `README.md:29` says that every wrapper shares one host toolchain library. On macOS and Windows the extracted toolchains live inside the `hull` machine, and normalized recipe snapshots stay on the host under `~/.config/hull/shared/toolchains/` and `%USERPROFILE%\.config\hull\shared\toolchains\` (`hull` `docs/templates/toolchains.md.tmpl:6`) |
| Running machine | `README.md:127` ("with a running Podman Machine and a configured macOS wrapper") and `:154` ("a running Podman Machine with the WSL provider"). The wrappers start `hull` for a session and stop it after the last one (`hull` `docs/templates/macos.md.tmpl:92`, `windows.md.tmpl:4`, `18`) |
| Recreation | Windows has the note (`README.md:206-208`), macOS has none. After recreation, setup offers to restore the saved toolchains, or `--hull-toolchain restore` runs any time (`macos.md.tmpl:27`, `windows.md.tmpl:21`) |
| TLS | The prerequisites (`README.md:36-41`) say nothing about networks that re-sign TLS. `add` and `restore` honor host CA trust when it is enabled (`toolchains.md.tmpl:27`, `mirrors.md.tmpl:162-173`), and setup offers it (`--hull-setup`, and `--hull-install` on Windows) |
| Test temporary directory | Every test module and `tests/build_ps1_tests.ps1` read `BBRELAY_TOOLCHAIN_TEST_TMPDIR`, else `HULL_TEST_TMPDIR`. `README.md:265` names only the first |
| Records | `CHANGELOG.md` `## [Unreleased]` is empty. `docs/validation.md` runs newest first from "Release v0.3.0 publication (2026-12-28)". `v0.3.0` was published on `kit-ref-8` (`tests/test_reference_copy.py` at `v0.3.0`). `92742ae`, merged in `809a3de` on 2026-12-30, adopted `kit-ref-9`, synced `AGENTS.md` and moved the tests to the `hull` checkout. No record holds it |
| Inventory | `hull`'s `tools/update-inputs.json` reads `recipes/bbrelay.json` and the README lines `- release:` and `- archive:` |

## Goals / Non-Goals

**Goals:**

- Make the spec, the smoke test and its fixture match bbrelay `0.3.0` and the `hull` checkout the tests use.
- Make the README match `hull`'s macOS and Windows guides.
- Record the `kit-ref-9` adoption and this change.

**Non-Goals:**

- Changing the bbrelay pin, the recipe, `VERSION` or the build output.
- Editing `.github/`, `tests/test_reference_copy.py`, `AGENTS.md`, `CLAUDE.md`, `release-smoke.json` or `recipes/`.
- Renaming `hull-core` where it names the reference product or its command, such as the registration hint `hull-core --hull-toolchain add`.

## Decisions

### D1. Rename the recipe check requirement

The delta renames "Recipe passes the hull-core recipe check" to "Recipe passes the hull recipe check" under `## RENAMED Requirements`. It then gives the whole block under the new name in `## MODIFIED Requirements`, with both scenario headers kept. A trial archive of the delta in a disposable clone placed the renamed block where the old one was. It kept every other requirement, and `openspec validate --all --strict` passed on the result; the clone was removed.

### D2. Purpose edited in the main spec

A delta cannot change a Purpose: OpenSpec ignores `## Purpose` in a delta for an existing capability. The implementer therefore edits line 5 of `openspec/specs/bbrelay-toolchain/spec.md` directly:

"…brings the `bbrelay` CLI and its bbrelay skills, the five role skills and `bbrelay-leave`, into the shared sandbox toolchain library of the Hull products, …"

Archiving applies the requirement deltas and keeps this Purpose.

### D3. The smoke test checks all six skills

In `tests/smoke-bbrelay.sh`, the loop over the skill folders runs over `bbrelay-coordinator`, `bbrelay-planner`, `bbrelay-runner`, `bbrelay-verifier`, `bbrelay-archiver` and `bbrelay-leave`, with the same three checks per file:

- `init` installed the file;
- the toolchain ships it;
- the two are identical.

The failure messages name the skill, for example `bbrelay init did not install .claude/skills/bbrelay-leave/SKILL.md.` The header comment says that the script checks the six bbrelay skills.

### D4. The fixture follows bbrelay 0.3.0

In `tests/test_smoke.py`:

- **`SKILLS`:** a constant holds the six skill names, and the fixture toolchain ships both files of each.
- **Fixture `init`:** it copies each shipped file into the three folders. It refuses, like the real CLI, when a shipped file is missing. It prints `bbrelay skills in .agents/skills/, .claude/skills/, .rovodev/skills/: N files written, 0 already current.`
- **Omitting a skill:** the fixture `init` leaves out the skill named by a fixture-only variable, `BBRELAY_FIXTURE_OMIT_SKILL`. The real CLI has no such variable.
- **New test:** `test_missing_leave_skill_fails` always builds the fixture toolchain in its own directory, even when a real archive is present. It runs the smoke test with `BBRELAY_FIXTURE_OMIT_SKILL=bbrelay-leave`, and expects:
  - a nonzero exit;
  - `bbrelay-leave` in the error;
  - no temporary file left.

  On the current script the test fails, because the script exits `0`. That is the red run.

### D5. README

- **Lead:** "…into the shared sandbox toolchain library of the seven Hull products (see [Linux and WSL2](#linux-and-wsl2) for their names)." The list stays at line 117, which `test_readme.py` checks.
- **Skills (lines 22 and 219):** "the `bbrelay` CLI and its six bbrelay skills, the five role skills and `bbrelay-leave`", and "For setting up a group, the bbrelay skills and the commands".
- **Library (line 29):** "Every Hull product shares one toolchain library." The extracted toolchains live on the host on Linux and standalone WSL2, and inside the `hull` Podman Machine on macOS and Windows. There the wrappers keep each registered recipe on the host under `~/.config/hull/shared/toolchains/` or `%USERPROFILE%\.config\hull\shared\toolchains\`, for `--hull-toolchain restore`.
- **Prerequisites:** a new item. On a network that re-signs TLS, enable host CA trust in the wrapper's `--hull-setup`, or `--hull-install` on Windows, so that `add` and `restore` can verify the download.
- **macOS:**
  - The lead reads "From a native macOS terminal, with the `hull` Podman Machine that a wrapper's `--hull-setup` creates (it may be stopped: the wrappers start and stop it), …".
  - After the paragraph on shared paths, a new paragraph says that after the machine is recreated the operator accepts the restore that `--hull-setup` offers, or runs `hull-core --hull-toolchain restore`. That downloads and verifies the pinned bbrelay archive again from the saved recipe.
- **Windows:**
  - The prerequisites read "`podman.exe` with WSL, and the `hull` Podman Machine that a wrapper's `--hull-install` or `--hull-setup` creates (it may be stopped)".
  - The recreation note at line 206 takes the same wording as macOS.
- **Maintainers:**
  - Line 265 reads "`BBRELAY_TOOLCHAIN_TEST_TMPDIR`, or else `HULL_TEST_TMPDIR`".
  - Lines 268-269 say that the smoke test checks the resolved CLI, its version, `init` and its six bbrelay skills, and a unit through all five roles.

Every string that `tests/test_readme.py` checks stays, including the inventory lines and `--hull-toolchain restore`.

### D6. Docstring

`build.sh:85` becomes "Mirror hull/setup/common.py:trusted() before creating or writing files."

### D7. Records and changelog

`CHANGELOG.md` keeps `## [0.3.0]` and the earlier sections as they are. Under `## [Unreleased]` it gets two kinds of bullets:

- `### Changed`: the shared release files moved from `kit-ref-8` to `kit-ref-9`, and the recipe check tests now assemble `hull-core` from a `hull` checkout (`HULL_REFERENCE_DIR`, else the sibling `hull`).
- `### Fixed`: the smoke test checks `bbrelay-leave`; the README and spec name the six bbrelay skills, the `hull` machine, its recreation and host CA trust; the docstring and spec name `hull`.

`docs/validation.md` gains two sections above "Release v0.3.0 publication (2026-12-28)", newest first:

1. `## align-cli-kits-docs-and-specs (<date>)`: environment, changes, verification, unavailable checks and follow-up.
2. `## kit-ref-9 adoption and hull rename (2026-12-30)`. It names `92742ae` and its merge `809a3de`, and the files of `git show --stat 92742ae`. It notes that `hull`'s shared memory records the kits pushed at `kit-ref-9`, and that this repository holds no check results of that adoption.

The existing sections stay as they are.

### D8. Test environment

Run the checks with these settings:

- set `TMPDIR`, `HULL_TEST_TMPDIR` and `BBRELAY_TOOLCHAIN_TEST_TMPDIR` to a new private `0700` directory under the workspace `.scratch/<topic>/`;
- set `HULL_REFERENCE_DIR` to the absolute path of the sibling `hull` checkout, and `BBRELAY_TOOLCHAIN_REQUIRE_REFERENCE=1`.

Then run `python3 -I -B -m unittest discover -s tests -v`. Run `tests/build_ps1_tests.ps1` and PSScriptAnalyzer through `bash ../hull/tools/powershell.sh .`, or with PowerShell 7 from `localhost/powershell:1.1.0`, as the earlier records did.

## Risks / Trade-offs

- [A fixture-only variable makes the fixture differ from the real CLI] → Only the fixture reads `BBRELAY_FIXTURE_OMIT_SKILL`, and only the new test sets it. `test_passing_session` runs the real archive whenever one is present.
- [The rename loses a scenario at archive time] → The trial archive of D1 kept every scenario. The verifier repeats `openspec validate --all --strict` after the archive.
- [A README edit drops a string that a test or the inventory reads] → Run `tests/test_readme.py` and `hull`'s `tools/update-check.py inventory` after the edits.
