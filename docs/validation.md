# Validation record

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
| `shellcheck` CLI and pinned ShellCheck image (`docker.io/koalaman/shellcheck@sha256:f619045892a01fc24fca1f0e496db18fc4f8db6f71bd691d3042ad33bfac6514`) | 3.3 | **Pending network/unrestricted session; task 3.3 remains unchecked.** `command -v shellcheck` exited 1, `podman image exists` for the pinned image exited 1, the local image list has no ShellCheck image, and `podman run --pull=never --network=none ... --version` failed with `image not known` (exit 125). It will run with task 2.1 when network access is available. |
| `python3 -I .github/scripts/privacy.py staged` before the Group 3 commit; `python3 -I .github/scripts/privacy.py check --ref refs/heads/add-bbrelay-toolchain` after it | 3.1–3.3 | Pass (exit 0). |
| `openspec validate --all --strict` | Group 3 | Pass: `1 passed, 0 failed (1 items)` (`change/add-bbrelay-toolchain`). |
| `git diff --check` | Group 3 | Pass (no whitespace errors). |

### Deferred to part 2

Groups 2 (tasks 2.1–2.3), task 3.4, and Group 4 (tasks 4.1–4.3) are not
started: they wait for the `bbrelay v0.1.0` release; task 3.3 also waits for a
network-capable session. No merge or archive was performed.
