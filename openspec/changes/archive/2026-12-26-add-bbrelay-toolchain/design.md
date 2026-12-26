# Design

## Context

See proposal.md for why. These facts shape the design:

- **bbrelay is an independent project.** Its repository, `bbrelay`, is outside
  the Hull family. Its change `add-bbrelay` defines the CLI, the board, the
  cycle, the role skills and the release (`bbrelay-release`):
  - a release is a tag `v<version>` with a GitHub release holding
    `bbrelay-<version>.tar` and `SHA256SUMS`;
  - the archive is uncompressed and deterministic, so `tools/pack.py` rebuilds
    the same bytes from the tag;
  - every entry is below `bbrelay-<version>/`: `LICENSE`, `bin/bbrelay` and
    the role skills under `share/bbrelay/skills/`;
  - a published asset is never replaced.
- **Sessions.** Each Hull wrapper runs one harness in its own rootless
  container: Claude Code (`hull-amber`), Antigravity CLI (`hull-cobalt`),
  Codex CLI (`hull-jade`), Rovo Dev CLI (`hull-opal`), Pi (`hull-quartz`) and
  OpenCode (`hull-slate`). All seven images ship `python3` (Python 3.11) and
  `git`, which is all bbrelay needs.
- **Toolchain library.** hull-core mounts the operator's toolchain library
  read-only (`nosuid,nodev`) at `/toolchains` in every session. A default
  toolchain's `path` entries are appended to `PATH` after the image's own.
  Toolchains added on the host appear in running sessions without a restart.
- **Recipe sources.** A schema 2 source can be an HTTPS archive pinned by
  SHA-256. `--hull-toolchain add` prints the URL, allows only HTTPS redirects,
  verifies the SHA-256 before extraction, and opens any tar compression.
  `restore` fetches the URL again after the machine is recreated.
- **Kit pattern.** `openspec-toolchain` is the closest kit. It pins its Node.js
  runtime as an HTTPS archive source, and its recipe `version` is the upstream
  version (`2.4.1`), not the kit's (`1.1.0`). It installs the recipe outside the
  kit, prints the `add` command, checks the recipes with hull-core
  `setup/toolchains.py check`, and carries the release files that hull-core's
  `toolchain-releases` capability requires, copied from `kit-ref-8`.
- **Admission policy.** A pinned upstream input changes only to a release that
  hull-core's `upstream-update-admission` policy admits. One of its conditions
  is that a candidate has been public for 36 hours. At each kit release,
  `toolchain-releases` asks for the newest admitted patch of each component.

## Goals / Non-Goals

**Goals:**
- `bbrelay` resolves in every new session of every wrapper, at the pinned
  version, with no setup per session.
- The kit holds no bbrelay sources and no copy of its archive. The pin is the
  only link between the two repositories.
- Anyone can check the pin by rebuilding the archive from the bbrelay tag.

**Non-Goals:**
- Installing bbrelay outside the Hull wrappers: the bbrelay README covers
  that.
- Hosts without access to GitHub.

## Decisions

The operator confirmed every decision below on 2026-12-25: D1 and D5 when
the tool and the kit were split, the others in the review of this design. D7
carries over the tests confirmed for the first draft, when the tool and the
kit were one repository. Each one is marked **Confirmed**.

### D1. The kit pins a bbrelay release, not its sources (Confirmed)

The tool lives in `bbrelay`, the kit in `bbrelay-toolchain`. The kit pins one
published release archive by version and SHA-256, as other kits pin their
upstream components. Moving to another bbrelay release is a pin update.

- **Alternative: the CLI inside the kit repository.** It was the first draft
  of this change. Rejected by the operator: no other kit holds its own
  sources, and bbrelay should be usable and versioned without Hull.

### D2. One recipe with an HTTPS archive source (Confirmed)

`recipes/bbrelay.json` serves both architectures, because the archive holds
only Python and Markdown:

```json
{
  "schema": 2,
  "name": "bbrelay",
  "version": "0.1.0",
  "sources": [
    {
      "url": "https://github.com/yarilc/bbrelay/releases/download/v0.1.0/bbrelay-0.1.0.tar",
      "sha256": "<SHA-256 of the release asset>",
      "strip_components": 1
    }
  ],
  "path": ["bin"],
  "notes": ["..."],
  "check": ["bbrelay", "--version"],
  "default": true
}
```

- It has no `env`, `state`, `registries` or `requires`.
- `strip_components: 1` removes the archive's top directory, so the CLI is
  `/toolchains/bbrelay/bin/bbrelay` and its skills are under
  `/toolchains/bbrelay/share/bbrelay/skills/`, where the CLI looks for them.
- The notes say which bbrelay release the recipe pins and where its README
  is.

- **Alternative: a local archive that the build downloads.** The build would
  need download and CA code, as `openspec-toolchain` has for npm, and the
  operator would have to keep the file for `restore`.
- **Alternative: a local archive packed from a sibling bbrelay checkout.** The
  kit would depend on a checkout at the right tag, and on that checkout's
  packing code.
- **Alternative: a copy of the archive committed in the kit.** Two sources of
  truth for one release, and a binary file in Git.
- **Alternative: GitHub's generated source archive of the tag.** GitHub does
  not promise stable bytes for it, and it carries tests and planning files.

### D3. The build scripts only install the committed recipe (Confirmed)

`build.sh` (Linux, standalone WSL2, macOS) and `build.ps1` (Windows PowerShell
5.1 and 7) keep the family's operator steps: extract the kit release, run the
build, run the printed `add`.

- They check that the committed recipe parses, that its URL matches its
  version, and that its SHA-256 is 64 hexadecimal digits. Then they copy it
  unchanged and atomically to
  `${XDG_CONFIG_HOME:-$HOME/.config}/bbrelay-toolchain/bbrelay.json`, with the
  directory at mode `0700`, or to `%LOCALAPPDATA%\bbrelay-toolchain\bbrelay.json`
  with the read-only attribute.
- They refuse to run as root, a recipe directory inside the kit, and group-
  or world-writable ancestors, as `openspec-toolchain` does.
- They download nothing, pack nothing, never call Podman, and print the
  `--hull-toolchain add` command for each wrapper.

### D4. Versions (Confirmed)

- The recipe `version` is the pinned bbrelay version, as in
  `openspec-toolchain`. `bbrelay --version` must print it, which the recipe
  `check` and the smoke test show.
- The kit's `VERSION` is its own and starts at `0.1.0`. Each change of the
  pin is a kit release with a `CHANGELOG.md` entry naming the bbrelay version.

### D5. Admission of bbrelay releases (Confirmed)

The bbrelay pin is a pinned upstream input: hull-core's
`tools/update-inputs.json` lists it, with `recipes/bbrelay.json` as its owner
and the README examples as copies.

- Until bbrelay `1.0.0`, a bbrelay release can be pinned as soon as it is
  published: the 36-hour condition does not apply. Every other condition of
  the policy still applies: no pre-release, no withdrawn release, the
  changelog review, and the record in `docs/validation.md`.
- From bbrelay `1.0.0` on, every condition applies, the 36-hour wait included.
- The hull-core family change records this rule in `upstream-update-admission`,
  bounded by the version, so it ends at `1.0.0` without a further change.

### D6. Pin verification (Confirmed)

For each pinned release, `docs/validation.md` records:
- the SHA-256 of the asset as downloaded from the release;
- the SHA-256 of the archive rebuilt with `tools/pack.py` from the tag in a
  disposable clone of `bbrelay` under `.scratch/`;
- the admission record of D5, which states the exemption before `1.0.0`.

The three must agree before the recipe changes. Without network access the
check is recorded as unavailable in the session, and the pin waits for it.

### D7. Tests (Confirmed)

- `tests/test_recipes.py` checks every field of the recipe, the URL against
  the version, and the shape of the SHA-256. It runs hull-core's recipe
  check through `HULL_REFERENCE_DIR` or the sibling checkout. It skips when no
  checkout is found, and fails instead when
  `BBRELAY_TOOLCHAIN_REQUIRE_REFERENCE=1` is set.
- `tests/test_build_sh.py` and `tests/build_ps1_tests.ps1` run the build
  scripts against temporary homes.
- `tests/smoke-bbrelay.sh` is the offline session smoke test listed in
  `release.json`. It checks the resolved path and the version, then takes one
  unit through the five roles on a temporary board and Git repository. The
  workspace gets stub OpenSpec skills, because `join` requires them.

## Risks / Trade-offs

- [GitHub is unreachable when `add` or `restore` runs.] Accepted: `add` fails
  before it changes the library, and the operator retries. A recipe for
  offline hosts is out of scope.
- [A bbrelay release before `1.0.0` reaches sessions without the 36-hour
  wait.] Mitigation: every pin move is a kit release with its smoke test, and
  the previous recipe can be registered again. bbrelay and the kit have the
  same maintainer, so a bad release is known before the pin moves.
- [The bbrelay repository is renamed or moves.] Mitigation: the SHA-256 pin
  makes `add` refuse any other content. A new URL is a pin update.
- [A published asset is replaced.] Mitigation: bbrelay forbids it, and `add`
  refuses an archive whose SHA-256 differs from the pin.
- [The CLI looks for its skills in the wrong place after extraction.]
  Mitigation: the smoke test runs `bbrelay init` and checks the installed
  skills.

## Migration Plan

This is a new kit, so nothing needs migrating.

- **Upgrade bbrelay:** release the kit with the new pin, then run its build
  and `add`, between units, with no assignment open. Running sessions get the
  new CLI live, and it refuses the existing board, because bbrelay boards are
  transient and are not upgraded (bbrelay design D15). The operator removes
  `.bbrelay/` and runs `bbrelay init`, and the sessions join again.
- **Roll back:** register the previous recipe again, or remove the
  toolchain. A rollback also starts from a new board.

## Open Questions

None.
