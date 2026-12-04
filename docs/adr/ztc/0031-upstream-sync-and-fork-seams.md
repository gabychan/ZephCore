# ADR 0031 — Upstream sync workflow and Thin-Seam fork architecture

Status: accepted (2026-12-04).

## Context

Between `1.18.2-zephcore` and `1.18.3-zephcore`, ZephtaCore accumulated ~300 fork commits touching 348 files (187 modified upstream files), colliding on 92 paths and producing 44 Git conflicts. In addition, a prior alignment commit (`115634e1`) used `git merge -s ours` against an intermediate upstream commit (`de9471be`), hiding 28 files of upstream changes from future three-way merges.

Auditing those 44 conflicts showed that only 15 were genuinely coupled radio/dispatcher/mesh files; the remaining 29 were avoidable structural collisions (ADR numbers `0013`–`0016`, `tests/catalog.json`, `CMakeLists.txt`, `Kconfig`, CI workflows, docs) or large fork blocks embedded directly inside upstream files (`CommonCLI.cpp`, `PrefsJson.cpp`, `RepeaterMesh.cpp`). Rebuilding the fork from scratch on every release does not scale.

## Decision

1. **Git sync model — *Upstream Sync Merge*:**
   - Integrate every official upstream release `X.Y.Z-zephcore` via an isolated `sync/X.Y.Z` branch merged into `fork/dev` with a **real 2-parent merge commit** (so Git computes only the incremental `prev-release..new-release` diff on subsequent updates).
   - Never run `git merge -s ours` against any upstream branch or commit, and never force-rebase shared `fork/dev`.
   - Synchronize on every minor upstream release rather than stacking multiple releases.

2. **Thin-Seam & Sidecar architecture:**
   - Target **≤ 20 modified upstream files**.
   - Every edit inside an upstream-owned file is kept minimal and fenced with `// ZTC:` (C/C++) or `# ZTC:` (CMake/Kconfig/YAML).
   - Fork logic lives in dedicated sidecar files (`*_ztc.*`, `zephcore/helpers/meshtastic/`, `ZtcNodePrefs.h`, `PrefsJson_ztc.cpp`, `CommonCLI_ztc.cpp`) rather than inline inside upstream implementations.

3. **Namespace separation:**
   - **ADRs:** Fork ADRs live under `docs/adr/ztc/` (`docs/adr/0001..` remains exclusively upstream's).
   - **Docs & release notes:** Fork documentation lives under `docs/zephtacore/`. Never delete upstream `releasenotes/RELEASE_NOTES_*-zephcore.md`; add `RELEASE_NOTES_<base>-ztc.<n>.md` per ADR 0020.
   - **Build & Kconfig:** All fork sources and Kconfig symbols live in `zephcore/zephtacore.cmake` and `zephcore/Kconfig.zephtacore`, wired by a single `include` / `rsource` seam line in `zephcore/CMakeLists.txt` and `zephcore/Kconfig`.
   - **Host tests:** Adopt upstream's removal of `tests/catalog.json`. Place fork tests in `tests/unit/ztc_*_tests.cpp` using self-registering `TEST(...)` macros, wired via a single `include(CMakeLists.ztc.cmake)` seam in `tests/CMakeLists.txt`.
   - **CI workflows:** Keep ZephtaCore build, pages, and test workflows in `.github/workflows/ztc-*.yml` and `.github/workflows/pages.yml`.

4. **Radio layer:**
   - Implement ZephtaCore's dual-protocol sync-word, TX preamble, and hybrid RX extensions on top of upstream's shared `lora_radio_zc.c` (upstream ADR 0016) with minimal chip-level register hooks.

5. **MeshCore fidelity & Upstream-First:**
   - Keep MeshCore behavior aligned with upstream ZephCore (e.g., 1.18.3 LBT, `last_snr_x4`, `forwarder` hooks).
   - Generic bugfixes and non-Meshtastic improvements discovered in ZephtaCore are tracked in `docs/zephtacore/UPSTREAM_SYNC.md` and submitted as small, focused PRs to `liquidraver/ZephCore`.

6. **Forwarder role:**
   - Preserve upstream's two-radio `forwarder` core hooks and compile-only CI check; do not publish `forwarder` binaries in `firmware-dist` or the Web Flasher unless explicitly decided later.

## Consequences

- Future upstream releases touch only the incremental upstream diff against ≤ 20 thin `// ZTC:` seams instead of colliding across hundreds of lines of inline fork code.
- Host contract tests (`UNIT-ZTC-*`) remain essential because clean merges can still introduce semantic regressions (e.g. `cad.ceiling` or `twin.guard` interacting with Meshtastic frames).
