# Upstream Sync Runbook (`ZephCore` → `ZephtaCore`)

Repeatable procedure for integrating upstream `X.Y.Z-zephcore` releases into ZephtaCore while keeping the fork's delta small, auditable, and conflict-free. See [ADR 0031](../adr/ztc/0031-upstream-sync-and-fork-seams.md).

## 1. Sync Procedure

1. **Freeze baseline references** before creating the sync branch:
   - Record current `fork/dev` SHA and previous upstream tag.
   - Run baseline host tests (`python3 tests/run.py run --sanitize` on Linux/WSL) and web tests (`node --test tests/web/*.test.*`).
2. **Create an isolated worktree & branch** from `fork/dev` (or from `<tag>` during a clean rebuild):
   ```sh
   git worktree add -b sync/X.Y.Z ../ZephCore-sync-X.Y.Z fork/dev
   cd ../ZephCore-sync-X.Y.Z
   git merge X.Y.Z-zephcore   # Real 2-parent merge; NEVER use -s ours
   bash "$HOME/zephyr-seed/setup-worktree.sh"
   ```
3. **Resolve by layer (never blindly accept either side):**
   - **Zephyr pin & radio patches:** Inspect upstream `west.yml`, `0003-lora-sx126x-native.patch`, `0021-lora-radio-hooks.patch`, and `lora_radio_zc.{c,h}`. Verify ESP32 `.config` (`MMU_PAGE_SIZE` / flash size) and SX126x/LR11xx/LR20xx sync-word + ADR 0018 rules.
   - **Mesh & Dispatcher:** Verify new upstream LBT/filter features (such as `cad.ceiling` and `twin.guard`) do not break Meshtastic airtime accounting, foreign tails, or origin contention windows.
   - **Prefs, CLI & Roles:** Verify `PrefsJson_ztc.cpp`, `CommonCLI_ztc.cpp`, 510 contacts, byte-sized offline queue, `#mt-` channels, virtual room, and rescue copy survive alongside new upstream prefs/CLI keys.
   - **Version & release notes:** Bump `ZEPHCORE_FIRMWARE_VERSION` to `X.Y.Z-ztc.1` (ADR 0020) and add `releasenotes/RELEASE_NOTES_X.Y.Z-ztc.1.md`. Keep upstream `RELEASE_NOTES_X.Y.Z-zephcore.md`.
4. **Double diff audit before merging back to `fork/dev`:**
   - `git diff X.Y.Z-zephcore..HEAD --stat` → confirm only intentional ZephtaCore files and `// ZTC:` seams differ from upstream.
   - `git diff <prev-fork-dev>..HEAD --stat` → confirm no fork feature or fix was accidentally dropped.
5. **Verification gate:**
   - Linux/WSL: `python3 tests/run.py run --sanitize` (including all `UNIT-ZTC-*` contract tests).
   - Web: `node --test tests/web/*.test.*` and `python3 zephcore/scripts/board_manifest.py check`.
   - Clean `--pristine` builds (`--sysbuild` for ESP32): SX126x, LR1110, LR2021, ESP32-S3, ESP32-C6, one untouched control board, and compile-only `forwarder`.
   - Bench hardware check: mixed MC/MT traffic + RX duty cycle on all 3 radio families, ESP32-C6/S3 boot + OTA + USB reboot, nRF52 BLE/power, and upgrade/rollback on a disposable state copy.

---

## 2. Live Seam Inventory (`// ZTC:` / `# ZTC:`)

Every upstream-owned file modified by ZephtaCore must be listed here with its justification. Target: ≤ 20 files.

| File | Seam purpose | Sidecar / owner |
|---|---|---|
| `AGENTS.md` | Fork addendum pointing to ADR 0031 & this runbook | `docs/adr/ztc/0031-*`, `docs/zephtacore/UPSTREAM_SYNC.md` |
| `docs/adr/README.md` | 1-line link to `ztc/README.md` | `docs/adr/ztc/README.md` |
| `zephcore/CMakeLists.txt` | `include(zephtacore.cmake)` | `zephcore/zephtacore.cmake` |
| `zephcore/Kconfig` | `rsource "Kconfig.zephtacore"` | `zephcore/Kconfig.zephtacore` |
| `tests/CMakeLists.txt` | `include(CMakeLists.ztc.cmake)` | `tests/CMakeLists.ztc.cmake` |

*(Updated as radio, dispatcher, CLI, prefs, and role seams are wired in `sync/1.18.3`.)*

---

## 3. Upstream PR Backlog (`liquidraver/ZephCore`)

Generic improvements currently carried in ZephtaCore that do not depend on Meshtastic and should be upstreamed as small, independent PRs to shrink the fork's footprint:

1. **`oled_power.c` devicetree identification (`9d433583` / `ce1d9275`):** Use `DT_HAS_COMPAT_STATUS_OKAY` + `I2C_DT_SPEC_GET` instead of hardcoded `0x3D` on `i2c0` (also fixes `DT_HAS_*_ENABLED` bug).
2. **Bounds & pool hygiene fixes (`429894aa`):** Check any remaining gaps in `RegionMap::putRegion` (overflow check regardless of `id == 0`), `Mesh::routeRecvPacket` 6-bit hop cap (`n < 63`), `BaseChatMesh::importContact` pending loopback overwrite guard, and `StaticPoolPacketManager::allocNew` header/transport clearing.
3. **`LoRaRadio` deferral & single-writer metrics (`37c81a2f`):** `bool recalibrate()` returning whether calibration actually ran (so deferred recalibrations do not advance the temperature stamp), `-EBUSY` vs driver-error classification, and single-writer `_last_rssi`/`_last_snr` in `recvRaw()`.
4. **`CommonCLI` `savePrefs()` error propagation (`a40d9d61`):** `bool savePrefs()` + `replyIfUnsaved()` so failed flash writes do not report `OK`.
5. **ESP32 `CONFIG_ESPTOOLPY_FLASHSIZE_*` / `MMU_PAGE_SIZE` verification (`ce1d9275`):** Report finding if Zephyr `add26c03` Kconfig still derives `MMU_PAGE_SIZE` from `ESPTOOLPY_FLASHSIZE_*` on C6/C2/H2.
6. **Future generic feature candidates:** Byte-sized companion offline queue (ADR 0030), 510 contacts + PSRAM secret cache, pinned RX duty-cycle window unit tests (`1093b50e`), low-battery LPCOMP auto-shutdown/wake (ADR 0017).
