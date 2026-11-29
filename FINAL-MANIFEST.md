# FINAL MANIFEST for 0.2.181 (laptop, apply-all of final)

Gate result (laptop, Nov 29): PASS with one expected reject.
- Apply: every patch below applies in sequence on a clean 0.2.180. The only reject is oversize-reserve-min-mb's ConfigCatalog.generated.swift hunk (regenerating the catalog replaces it). Steps marked "ok-after-earlier" need the step before them (by design). "CANNOT-PLACE" rows are DXVK / vkd3d-proton patches (source not in this tree) or already in 0.2.180.
- Swift: whole-app typecheck (xtool iOS SDK): only the known baseline error (ContentView Squeeze, iOS 17.5).
- Host tests: 393 checks, each run on clean 0.2.180 and on the patched tree with ASLR off (setarch -R, for the TSan ones): after two last test-only follow-ups (fix/steam-big-picture tests-check-game-recommendations, fix/get-help-screens-tidy tests-check-dock-start-screen, pushed after this run and verified on its tree) the patched tree fails exactly the clean baseline set (82, Linux environment). New tests check-d3d9-texmem and check-storage-files-link pass.
- Mesa: all 24 KK patches build into libvulkan_kosmickrisp.dylib (0 warnings).
- Not done here: device tests, the IPA build (PC), ubisoft-farcry, DXVK / vkd3d-proton builds.

## Ship order (main tree: Swift app, Wine, FEX, DXMT, Dock, madeira-d3d12, iOS unix)
Applied in this order on a clean 0.2.180 (PC copy). `n` = patch files in the step; status per file.
| # | fix | n | status | off switch |
|---|---|---|---|---|
| 1 | bo3-stp-sd-emul | 1 | ok 1 | env.MADEIRA_STP_SD_EMUL = 0 (default on). Log line once: `[stp-sd] rev=stp-sd-1 on ...`. |
| 2 | l1-null-guard | 1 | ok 1 | env.MADEIRA_FEX_L1_NULL_GUARD = 0` (read once when code is emitted). |
| 3 | tf-syscall-l1 | 1 | ok-after-earlier 1 | env.MADEIRA_FEX_TF_SYSCALL_L1 = 0`. Log: `[tf-syscall-l1] rev=tf-syscall-l1-1 on`. |
| 4 | halo-mcc-exit-ring | 2 | already-in 2 | env.MADEIRA_HALO_EXIT_RING = 0 |
| 5 | sigbus-diag | 2 | already-in 1, ok 1 | (no rebuild):** `env.MADEIRA_SIGBUS_DIAG = 0` in the game's config (both logs off; FEX init line says "off"). |
| 6 | outputdebugstring-wide-order | 1 | already-in 1 | already in 0.2.180 |
| 7 | msvcr-mixed-builtin | 1 | ok 1 | env.MADEIRA_NATIVE_MSVCR = 1` (read once with RtlQueryEnvironmentVariable_U) gives the old behaviour (the crash for Outlast). |
| 8 | metal-gate-skip-system | 1 | ok 1 | env.MADEIRA_METAL_GATE_SKIP_SYSTEM = 0` restores 0.2.180 behaviour (default 1). `background-gpu-gate = 0` still leaves the whole gate out. |
| 9 | d3d12-residency-noop | 1 | ok 1 | game config `residency-noop = 0` puts the E_NOTIMPL stubs back (and the "[madeira-d3d12] unimplemented" log line). |
| 10 | cyberpunk-newbuffer-probe | 1 | ok 1 | None needed: log line on an error path only. To remove, revert the one line. |
| 11 | dxmt-d3d11-tex-trace | 1 | ok 1 | diagnostic: unset or 0 = off (default) |
| 12 | dock-eac-entry | 1 | ok 1 | env.MADEIRA_DOCK_EAC_ENTRY = 0 |
| 13 | dock-install-dir-wait | 2 | already-in 1, ok 1 | switch(es) read by the patch: MADEIRA_DOCK_INSTALL_DIR_WAIT (values: see README) |
| 14 | remote-run-status | 1 | ok 1 | none found in README (see it) |
| 15 | wcp-import | 2 | ok 2 | env.MADEIRA_WCP_IMPORT = 0` (default ON as a button only; nothing changes unless a person picks a .wcp). Per rule 8 it only writes into ONE game's own |
| 16 | steam-layout-import | 1 | ok 1 | env.MADEIRA_STEAM_LAYOUT_IMPORT = 0 hides the button (read once per launch). |
| 17 | steam-big-picture | 1 | ok 1 | Settings > Appearance > Steam Big Picture (UserDefaults, off by default) |
| 18 | library-scroll-shadow | 1 | ok 1 | switch(es) read by the patch: MADEIRA_LIBRARY_SCROLL_SHADOW (values: see README) |
| 19 | storage-files-link | 1 | ok 1 | switch(es) read by the patch: MADEIRA_STORAGE_FILES_LINK, MADEIRA_STORAGE_TRASH_ROWS (values: see README) |
| 20 | editor-plain-labels | 1 | ok 1 | none (UI labels only) |
| 21 | grounded-direct-start | 1 | CANNOT-PLACE 1 | already in 0.2.180 |
| 22 | subnautica2-engine-ini | 2 | ok 2 | env.MADEIRA_UE_INI_SEED = 0` (or remove the line) in the game's own config: nothing is written, exactly as before. No global effect: the line exists o |
| 23 | dual-network-download | 1 | ok 1 | env.MADEIRA_DUAL_NETWORK_DOWNLOAD = 0 |
| 24 | vcrt-x64-key | 1 | already-in 1 | already in 0.2.180 (env.MADEIRA_VCRT_X64_KEY = 0) |
| 25 | pool-reserve | 1 | ok 1 | switch(es) read by the patch: MADEIRA_POOL_RESERVE (values: see README) |
| 26 | test-hooks | 1 | ok 1 | unchanged. Runs only when bundle id = app.andromeda203.garnet9008 AND `env.MADEIRA_IPAD_TEST_HOOKS = 1` in madeira.cfg (default off). Every other buil |
| 27 | gmod-sandbox-reparse | 1 | already-in 1 | leave the line out (default) or `env.MADEIRA_PLAIN_DIR_LINKS = 0`. |
| 28 | fo4-alias-table-1024 | 1 | already-in 1 | env.MADEIRA_ALIAS_TABLE_MAX = 256` in the game's own config restores the old cap exactly (values 1..1024 accepted; anything else ignored). With it set |
| 29 | pp-unix-fixes | 4 | ok 4 | env.MADEIRA_PP_OFF = all or a comma list of fix names |
| 30 | pp-valve-wine-picks | 6 | ok 6 | none (stock Valve Wine code; drop the patch to remove) |
| 31 | pp-fork-wine-picks | 11 | ok 9, ok-after-earlier 2 | env.MADEIRA_PP_OFF = all or a comma list (0011 mmdevapi also its own switch) |
| 32 | pp-gfx-fixes | 9 | ok 1, CANNOT-PLACE 8 | dxmt 0001 none; vkd3d 0006 env.MADEIRA_VKD3D_KK_BDA_ALIGN = 0 |
| 33 | pp-audio-nan | 2 | ok 2 | env.MADEIRA_PP_OFF = audio-nan (or all) |
| 34 | batch1/build-fail-stop | 1 | ok 1 | None (build scripts only; FIX-BRIEF rule 3). To get the old behaviour, revert the patch. |
| 35 | batch1/fex-apply-check | 1 | ok 1 | None (build script only; FIX-BRIEF rule 3). Revert the patch to go back. |
| 36 | batch1b/rwx-fail-honest | 1 | ok 1 | env.MADEIRA_RWX_FAIL_HONEST = 0 |
| 37 | batch1b/switch-parse-fixes | 1 | ok 1 | None. This is a parse-only fix, and the documented values keep their meaning: |
| 38 | batch1b/diag-quiet-defaults | 1 | ok 1 | To restore the full warmer diagnostics at any footprint: |
| 39 | batch1/pool-grace-no-sleep-locked | 1 | ok 1 | env.MADEIRA_POOL_GRACE_SKIP_LOCKED = 0 |
| 40 | batch1b/slot-reuse | 1 | ok 1 | env.MADEIRA_SLOT_REUSE = 0 |
| 41 | batch1/exe-window-blocker-log | 1 | ok 1 | None: log only (per FIX-BRIEF rule 3, only behaviour changes need one). |
| 42 | batch1/ec-thread-term-keep | 1 | ok 1 | env.MADEIRA_EC_TERM_KEEP = 0 |
| 43 | batch1/wow64-hot-smc-check | 1 | ok 1 | env.MADEIRA_WOW_HOT_SMC_CHECK = 0 |
| 44 | batch1b/d3d9-texmem-full | 1 | ok 1 | env.MADEIRA_D9_TEXMEM_FULL = 0 |
| 45 | batch1b/dxmt-keep-unabsorbed-clear | 1 | ok 1 | env.MADEIRA_DXMT_KEEP_CLEAR = 0 |
| 46 | batch2/batch1-host-test-fixes | 1 | ok 1 | none (test fixtures only) |
| 47 | batch2/fex-ios-apply | 2 | ok 2 | None (build scripts only; brief rule 3). Revert the patch to go back. |
| 48 | batch2/respawn-busybox | 1 | ok 1 | The new behaviour is on by default. It is read once and cached. Only "0" turns it off; any other value keeps it on. |
| 49 | batch2/segv-loop-addr | 2 | ok 2 | env.MADEIRA_SEGV_LOOP_ADDR = 0 |
| 50 | batch2/pool-full-keep | 1 | ok 1 | env.MADEIRA_POOL_FULL_KEEP = 0 |
| 51 | batch2/iat-sync-snapshot | 1 | ok 1 | env.MADEIRA_IAT_SYNC_SLOT_CHECK = 0 |
| 52 | batch2/diag-log-limits | 1 | ok 1 | 1. **E008, `wine_log_write` (ntdll-unix/server_ios.c).** A line passed as `"%s"` is written whole: to stderr, to the UI log callback and to the log fi |
| 53 | batch2/xprobe-pe-block-checked | 1 | ok 1 | env.MADEIRA_XP_PE_SAFE = 0 |
| 54 | batch2/vdcfg-path-default | 2 | ok 2 | env.MADEIRA_VDCFG_PATH = 0 |
| 55 | batch2/mono-teb-tsd | 1 | ok 1 | that is read once in ProcessInit. |
| 56 | batch2/d3d9-cube-volume-last-row | 1 | ok 1 | env.MADEIRA_D9_SUBRECT_LAST_ROW = 0 |
| 57 | batch2/dxmt-present-pso-check | 1 | ok 1 | env.MADEIRA_DXMT_PRESENT_PSO_CHECK = 0 |
| 58 | batch2/lazy-fail-log | 1 | ok 1 | env.MADEIRA_D3D12_LAZY_FAIL_LOG = 0 |
| 59 | batch2/rs-heap-flags | 1 | ok 1 | env.MADEIRA_D3D12_RS_HEAP_FLAGS = 0 |
| 60 | batch2/dev-worker-leak | 1 | ok 1 | env.MADEIRA_D3D12_DEV_LEAK_ON_HANG = 0 |
| 61 | batch2/child-devref | 2 | ok-after-earlier 1, ok 1 | env.MADEIRA_D3D12_CHILD_DEVREF = 0 |
| 62 | batch3/arg-ring-grow-check | 2 | ok 2 | None. The old behaviour on the failure path is a write through NULL, which nothing should switch back to. On success the three arrays hold the same en |
| 63 | batch3/barrier-in-pass-log | 1 | ok 1 | env.MADEIRA_D3D12_BARRIER_IN_PASS_LOG = 0 |
| 64 | batch3/boot-thread-end | 1 | ok 1 | env.MADEIRA_BOOT_THREAD_END = 0 |
| 65 | batch3/child-boot-fail-exit | 1 | ok 1 | env.MADEIRA_CHILD_FAIL_EXIT = 0 |
| 66 | batch3/d3d12-no-drawable-log | 1 | ok 1 | None. This is a log-only change, and the game behaves exactly as before. (The line is d3d12_log, so it follows the existing log settings.) |
| 67 | batch3/d3d12-resize-buffers | 2 | ok 2 | restores the old one. |
| 68 | batch3/donor-unzeroed-drop | 1 | ok 1 | env.MADEIRA_DONOR_UNZEROED_DROP = 0 |
| 69 | batch3/drop-log | 2 | ok 2 | env.MADEIRA_D3D12_DROP_LOG = 0 |
| 70 | batch3/evt-hist-fastsync | 1 | ok 1 | None: log text only, no engine behaviour change. The extra record on the WAKE request writes only to the existing history rings (ios_evt_record, event |
| 71 | batch3/heal-escalate-lock | 1 | ok 1 | env.MADEIRA_HEAL_ESCALATE_LOCK = 0 |
| 72 | batch3/mip0-view-null | 1 | ok 1 | env.MADEIRA_D3D12_MIP0_VIEW_NULL = 0 |
| 73 | batch3/mono-seqlock-fence | 1 | ok 1 | None, on purpose. The change is three memory fences and nothing else. In any run without the race the results are the same. The reader runs in FEXCore |
| 74 | batch3/pipe-census-fixes | 1 | ok 1 | No new switch. Both changes are log-only (no engine behaviour changes), and the E049 change only removes a dangling pointer. The existing switch still |
| 75 | batch3/reloc-bounds | 1 | ok 1 | env.MADEIRA_RELOC_BOUNDS = 0 |
| 76 | batch3/render-pass-emul | 1 | ok 1 | env.MADEIRA_D3D12_RENDER_PASS = 0 |
| 77 | batch3/rs10-volatile | 1 | ok 1 | env.MADEIRA_D3D12_RS10_VOLATILE = 0 |
| 78 | batch3/rtv-format-view | 1 | ok 1 | env.MADEIRA_D3D12_RTV_FORMAT = 0 |
| 79 | batch3/sampler-cache-grow | 1 | ok 1 | env.MADEIRA_D3D12_SAMPLER_CACHE_GROW = 0 |
| 80 | batch3/scissor-mip-clamp | 2 | ok 2 | env.MADEIRA_D3D12_SCISSOR_PASS_CLAMP = 0 |
| 81 | batch3/stuck-store-own-loop | 1 | ok 1 | To tie the check to the thread sampler again (the old behaviour): |
| 82 | batch3/thread-count-per-process | 2 | ok 2 | env.MADEIRA_THREAD_COUNT_PER_PROC = 0 |
| 83 | batch3/unmap-trim-braces | 1 | ok 1 | None. The only behaviour removed is a `munmap(…, 0)` that does nothing, so there is no old behaviour worth restoring. The patch changes no env key. |
| 84 | batch3/va-census-fixes | 1 | ok 1 | - **E019**: the `[va-own]` occupancy probe printed resident MB as `pages_resident * 4096`. iOS pages are 16 KB, so the figure was 4x too small. It now |
| 85 | batch3/wow64-dr-host-addr | 1 | ok 1 | env.MADEIRA_WOW_DR_HOST_ADDR = 0 |
| 86 | batch3/wow64-jit-inval | 1 | ok 1 | Default OFF. To turn it on for a test: |
| 87 | batch4/ags-offset-wrap | 1 | ok 1 | None. Valid containers take the same path as before (the result differs only when the 32-bit sum wrapped). Precedent: arg-ring-grow-check (crash path, |
| 88 | batch4/callret-log-once | 1 | ok 1 | env.MADEIRA_FEX_CALLRET_LOG_ONCE = 0 |
| 89 | batch4/connect-log-errno | 1 | ok 1 | None: log text only, no behaviour change. |
| 90 | batch4/d3d9-symbol-keep | 1 | ok 1 | none (build-script change; no runtime switch needed). A failed symbol dump only warns. |
| 91 | batch4/d3d9shim-cs-once | 1 | ok 1 | none. Precedent: dxmt-zero-init-infos. The old behaviour is a data race (undefined), and when there is no race the result is the same, so a switch bac |
| 92 | batch4/detach-probe-fls-bound | 1 | ok 1 | env.MADEIRA_DETACH_PROBE_FLS_WALK = 0 |
| 93 | batch4/dev-create-fail-hpdev | 1 | ok 1 | None. The change is on the failure path only, where the old behaviour is a dangling pointer. Precedent: arg-ring-grow-check. |
| 94 | batch4/dock-check-strnlen | 1 | ok 1 | none (host-check script; no runtime change). |
| 95 | batch4/dxgi-usage | 1 | ok 1 | env.MADEIRA_DXGI_USAGE = 0 |
| 96 | batch4/dxmt-so-queries | 1 | ok 1 | env.MADEIRA_DXMT_SO_QUERY = 0 |
| 97 | batch4/dxvk-x18-fail | 1 | ok 1 | build env `DXVK_ALLOW_X18=1` keeps the old warn-only result (build-script change, no runtime switch). |
| 98 | batch4/fault-handler-safe-reads | 1 | ok 1 | env.MADEIRA_FAULT_SAFE_READS = 0 |
| 99 | batch4/fh6-smc-block-v2 | 1 | ok 1 | Same as the queued patch, default OFF: |
| 100 | batch4/getctx-suspend-window | 2 | ok 2 | env.MADEIRA_GETCTX_SAFE_WINDOW = 0 |
| 101 | batch4/gnutls-symtab-sources | 1 | ok 1 | none (build script only). |
| 102 | batch4/guest-bytes-probe-off | 1 | ok 1 | env.MADEIRA_EC_GUEST_BYTES_SKIP = 0 |
| 103 | batch4/heal-host-page-prot | 1 | ok 1 | env.MADEIRA_HEAL_HOST_PAGE_PROT = 0 |
| 104 | batch4/hlsl-nocompat-slot | 1 | ok 1 | none. There is no behaviour change other than not writing past the table (a race could also let a name be logged twice, which is harmless). vkd3d has  |
| 105 | batch4/indirect-args-bounds | 1 | ok 1 | env.MADEIRA_D3D12_INDIRECT_BOUNDS = 0 |
| 106 | batch4/jumbo-hold-lock | 1 | ok 1 | None: it adds locking only and changes no result (same precedent as slot-reuse's hold-release mutex). |
| 107 | batch4/loader-fatal-visible | 1 | ok 1 | env.MADEIRA_LOADER_FATAL_EXIT = 0 |
| 108 | batch4/minidump-gate-switch | 1 | ok 1 | to the ml467 minidump gate. Today MiniDumpWriteDump always writes a header-only file and returns TRUE, for every caller in every process, with no way  |
| 109 | batch4/ndr-probe-gate | 1 | ok 1 | (default off; this puts the old probe back): |
| 110 | batch4/ods-log-safe-read | 1 | ok 1 | env.MADEIRA_ODS_SAFE_READ = 0 |
| 111 | batch4/playport-strip-orig | 4 | ok 3, ok-after-earlier 1 | - `grep '^+++ .*\.orig'` on the queued patches: 0001 adds `FEXCore/Source/CMakeLists.txt.orig`, `FEXCore/Source/Interface/Config/Config.json.in.orig`; |
| 112 | batch4/split-store-trap-check | 1 | ok 1 | env.MADEIRA_SPLIT_STORE_TRAP = 0 |
| 113 | batch4/stale-image-give-back | 1 | ok 1 | env.MADEIRA_STALE_IMAGE_GIVE_BACK = 0 |
| 114 | batch4/stuck-store-slots | 1 | ok 1 | env.MADEIRA_STUCK_SLOTS_BIG = 0 |
| 115 | batch4/tid-dead-atomic | 1 | ok 1 | None. The change keeps the exact same results and only makes each update atomic (same precedent as slot-reuse's always-on hold-release mutex). Nothing |
| 116 | batch4/upload-skip-log | 1 | ok 1 | env.MADEIRA_UPLOAD_SKIP_LOG = 0 |
| 117 | batch5 | 1 | ok 1 | repository variable MADEIRA_RPMALLOC_MIRROR = 0 (build only) |
| 118 | batch6 | 1 | ok 1 | env.MADEIRA_FEX_SMC_SIMD_DECLINE = 0 |
| 119 | arm64ec-acquire-release | 1 | ok 1 | none at run time. These are header macros compiled into every ARM64EC module. |
| 120 | bo3-getctx-dr-log | 1 | ok 1 | Off: env.MADEIRA_GETCTX_DR_LOG = 0 (default on; it is inside the existing ml715 cap of 48 lines, so 48 lines at most). |
| 121 | d3d12-dual-source-mrt | 1 | ok 1 | d3d12-dual-source-fix` (madeira.cfg / game config, default 1; 0 restores the old behaviour = Metal's validation abort). Key added to the catalog. |
| 122 | dock-offline-vpn-recheck | 1 | ok 1 | env.MADEIRA_DOCK_OFFLINE_CELLULAR_WAIT (see README for values) |
| 123 | dxmt-enqueue-setevent | 1 | ok 1 | env.MADEIRA_DXMT_ENQUEUE_SETEVENT = 0 (back to E_FAIL). Default ON. |
| 124 | dxmt-fork-picks-2 | 3 | ok 3 | env.MADEIRA_DXMT_LISTENER_SAFE = 0` keeps the old code (kept as *_legacy functions with their own struct; read once per process so create and destroy  |
| 125 | dxmt-icey-bg-map-nocopy | 1 | ok 1 | env.MADEIRA_DXMT_MAP_NULL_FAIL = 0, env.MADEIRA_DXMT_BG_NONFATAL = 0 |
| 126 | fork-scan-ntdll-killed-wait | 1 | ok 1 | env.MADEIRA_DEFER_SECTION_ABORT = 0 (existing) |
| 127 | fh6-keep-jit-regs | 1 | ok 1 | switch(es) read by the patch: MADEIRA_EC_KEEP_JIT_REGS (values: see README) |
| 128 | oversize-reserve-min-mb | 1 | REJECTS 1 | All off by default: `oversize-reserve-top` 0, `oversize-reserve-min-mb` 0 (unset), so no game changes behaviour until its own config sets them; they a |
| 129 | repo-backbuffer-probe-v2 | 1 | ok 1 | env.MADEIRA_PRESENT_PROBE (probe, off unless set) |
| 130 | token-secattr-empty | 1 | ok 1 | env.MADEIRA_TOKEN_SECATTR = 0 |
| 131 | vkd3d-kk-null-and-raw-view | 2 | CANNOT-PLACE 2 | env.MADEIRA_VKD3D_MUTABLE_NULL_TYPE = 0, env.MADEIRA_VKD3D_RAW_VIEW_CLAMP = 0 |
| 132 | get-help-screens-tidy | 2 | ok 2 | env.MADEIRA_GET_HELP_TIDY = 0; env.MADEIRA_STOPPED_SMART = 0 |
| 133 | get-help-froze-button | 1 | ok-after-earlier 1 | env.MADEIRA_GET_HELP_FROZE_ROW = 0 |
| 134 | app-review-bugs | 3 | ok-after-earlier 1, ok 2 | one per item: MADEIRA_BADGE_AFTER_STOP, MADEIRA_COPY_SETTINGS_REAL, MADEIRA_FIND_STEAM_KEEP_NAME, MADEIRA_ONBOARDING_TRANSLATE, MADEIRA_SHARED_SETUP_S |
| 135 | delphi-x87 | 1 | ok 1 | env.MADEIRA_DELPHI_X87 = 0 in madeira.cfg. A game's own x87 choice (Reduced or Full) or its own env.FEX_X87REDUCEDPRECISION line still wins. |
| 136 | unity-vdcfg | 1 | ok 1 | env.MADEIRA_UNITY_VDCFG = 0 in madeira.cfg. Also skipped when madeira.cfg has its own env.MADEIRA_VDCFG_PATH line; a game's own config line always win |
| 137 | steam-pin-client | 1 | ok 1 | env.MADEIRA_STEAM_PIN_CLIENT = 0` (madeira.cfg; on by default). |
| 138 | dock-client-reseed | 1 | ok 1 | off by default: the button shows only with env.MADEIRA_DOCK_CLIENT_RESEED = 1 (rev 2) |
| 139 | quit-force | 1 | ok 1 | env.MADEIRA_QUIT_FORCE_EXIT = 0 (madeira.cfg or the game config); ship quit-force-2.patch |
| 140 | steam-free-popup | 1 | ok 1 | env.MADEIRA_FREE_GAME_SHEET = 0 -> old alert, identical to 0.2.180. |
| 141 | stores-desktop-button | 1 | ok 1 | Off: env.MADEIRA_STORES_DESKTOP_BUTTON = 0 -> Accounts button and store pages exactly as 0.2.180. |
| 142 | library-select | 3 | ok 2, ok-after-earlier 1 | env.MADEIRA_LIBRARY_SELECT = 0 (or MADEIRA_STORAGE_DELETE = 0); ship with library-select.fix2.patch |
| 143 | game-lists-merged | 1 | ok-after-earlier 1 | per game: Reset to Recommended / edit the game's config lines (data only) |

Not in the main tree run (separate sources):
- Mesa / KosmicKrisp, in this order (all 24 build into libvulkan_kosmickrisp.dylib on the laptop, 0 warnings): kk-archive-cap 0010, kk-upstream-backports 0010 + 0011 rev 2 (-2.patch, replaces 0011), kk-position-float4, kk-metal-shift-miscompile 0012-0015 (singles), pp-kk-msl40, pp-kk-workaround6 0019 (laptop port), kk-playport-pack rev 2 0001-0014.
- DXVK / vkd3d-proton (source not in this tree, not test-applied here): pp-gfx-fixes dxvk 0003-0009 and vkd3d-proton 0006, vkd3d-kk-null-and-raw-view 0006-0007.
- Left out on purpose: jumbo-fit-pow2, cyberpunk-direct-start, bg3-cxx-unlink-guard, fork-setprogname (dropped / already in), string-probe (superseded), fh6-smc-block v1 and fex-playport-split-mono (replaced in batch 4), hadron-wine-picks (inert), ubisoft-farcry (own apply.sh), the 7 single game-list patches (replaced by game-lists-merged).

## ConfigCatalog: regenerate (on the PC/Mac, not Linux) — 92 env keys read by these patches are not in ConfigCatalog.generated.swift
- MADEIRA_ALIAS_REPLACE_ORDER (engine-review-batch3:va-census-fixes)
- MADEIRA_BADGE_AFTER_STOP (app-review-bugs)
- MADEIRA_BOOT_THREAD_END (engine-review-batch3:boot-thread-end)
- MADEIRA_CHILD_FAIL_EXIT (engine-review-batch3:child-boot-fail-exit)
- MADEIRA_COPY_SETTINGS_REAL (app-review-bugs)
- MADEIRA_D3D12_BARRIER_IN_PASS_LOG (engine-review-batch3:barrier-in-pass-log)
- MADEIRA_D3D12_CHILD_DEVREF (engine-review-batch2:child-devref)
- MADEIRA_D3D12_DEV_LEAK_ON_HANG (engine-review-batch2:dev-worker-leak)
- MADEIRA_D3D12_DROP_LOG (engine-review-batch3:drop-log)
- MADEIRA_D3D12_INDIRECT_BOUNDS (engine-review-batch4:indirect-args-bounds)
- MADEIRA_D3D12_LAZY_FAIL_LOG (engine-review-batch2:lazy-fail-log)
- MADEIRA_D3D12_MIP0_VIEW_NULL (engine-review-batch3:mip0-view-null)
- MADEIRA_D3D12_RENDER_PASS (engine-review-batch3:render-pass-emul)
- MADEIRA_D3D12_RS10_VOLATILE (engine-review-batch3:rs10-volatile)
- MADEIRA_D3D12_RS_HEAP_FLAGS (engine-review-batch2:rs-heap-flags)
- MADEIRA_D3D12_RTV_FORMAT (engine-review-batch3:rtv-format-view)
- MADEIRA_D3D12_SAMPLER_CACHE_GROW (engine-review-batch3:sampler-cache-grow)
- MADEIRA_D3D12_SCISSOR_PASS_CLAMP (engine-review-batch3:scissor-mip-clamp)
- MADEIRA_DELPHI_X87 (delphi-x87)
- MADEIRA_DETACH_PROBE_FLS_WALK (engine-review-batch4:detach-probe-fls-bound)
- MADEIRA_DOCK_CLIENT_RESEED (dock-client-reseed)
- MADEIRA_DOCK_EAC_ENTRY (dock-eac-entry)
- MADEIRA_DOCK_OFFLINE_CELLULAR_WAIT (dock-offline-vpn-recheck)
- MADEIRA_DONOR_UNZEROED_DROP (engine-review-batch3:donor-unzeroed-drop)
- MADEIRA_DXGI_USAGE (engine-review-batch4:dxgi-usage)
- MADEIRA_DXMT_CREATE_DRAIN (dxmt-fork-picks-2)
- MADEIRA_DXMT_LISTENER_SAFE (dxmt-fork-picks-2)
- MADEIRA_DXMT_SO_QUERY (engine-review-batch4:dxmt-so-queries)
- MADEIRA_EC_GUEST_BYTES_SKIP (engine-review-batch4:guest-bytes-probe-off)
- MADEIRA_EC_KEEP_JIT_REGS (fh6-keep-jit-regs)
- MADEIRA_EC_MONO_TEB_TSD (engine-review-batch2:mono-teb-tsd)
- MADEIRA_EC_SMC_BLOCK (engine-review-batch4:fh6-smc-block-v2)
- MADEIRA_EC_TERM_KEEP (engine-review-batch1:ec-thread-term-keep)
- MADEIRA_FAULT_SAFE_READS (engine-review-batch4:fault-handler-safe-reads)
- MADEIRA_FEX_CALLRET_LOG_ONCE (engine-review-batch4:callret-log-once)
- MADEIRA_FEX_DECODE_PAST_CALL (engine-review-batch4:playport-strip-orig)
- MADEIRA_FEX_L1_NULL_GUARD (l1-null-guard)
- MADEIRA_FEX_SMC_SIMD_DECLINE (engine-review-batch6)
- MADEIRA_FEX_SPLIT_ATOMIC (engine-review-batch4:playport-strip-orig)
- MADEIRA_FEX_TF_SYSCALL_L1 (tf-syscall-l1)
- MADEIRA_FIND_STEAM_KEEP_NAME (app-review-bugs)
- MADEIRA_FREE_GAME_SHEET (steam-free-popup)
- MADEIRA_GETCTX_SAFE_WINDOW (engine-review-batch4:getctx-suspend-window)
- MADEIRA_GET_HELP_FROZE_ROW (get-help-froze-button)
- MADEIRA_GET_HELP_TIDY (get-help-screens-tidy)
- MADEIRA_HEAL_ESCALATE_LOCK (engine-review-batch3:heal-escalate-lock)
- MADEIRA_HEAL_HOST_PAGE_PROT (engine-review-batch4:heal-host-page-prot)
- MADEIRA_IAT_SYNC_SLOT_CHECK (engine-review-batch2:iat-sync-snapshot)
- MADEIRA_LIBRARY_SCROLL_SHADOW (library-scroll-shadow)
- MADEIRA_LIBRARY_SELECT (library-select)
- MADEIRA_LOADER_FATAL_EXIT (engine-review-batch4:loader-fatal-visible)
- MADEIRA_LOG_LONG_LINES (engine-review-batch2:diag-log-limits)
- MADEIRA_METAL_GATE_SKIP_SYSTEM (metal-gate-skip-system)
- MADEIRA_MINIDUMP_GATE (engine-review-batch4:minidump-gate-switch)
- MADEIRA_NDR_PROBE (engine-review-batch4:ndr-probe-gate)
- MADEIRA_ODS_SAFE_READ (engine-review-batch4:ods-log-safe-read)
- MADEIRA_ONBOARDING_TRANSLATE (app-review-bugs)
- MADEIRA_POOL_FULL_KEEP (engine-review-batch2:pool-full-keep)
- MADEIRA_POOL_GRACE_SKIP_LOCKED (engine-review-batch1:pool-grace-no-sleep-locked)
- MADEIRA_POOL_RESERVE (pool-reserve)
- MADEIRA_PP_OFF (pp-audio-nan, pp-fork-wine-picks, pp-unix-fixes)
- MADEIRA_QUIT_FORCE_EXIT (quit-force)
- MADEIRA_RELOC_BOUNDS (engine-review-batch3:reloc-bounds)
- MADEIRA_RESPAWN_BUSYBOX (engine-review-batch2:respawn-busybox)
- MADEIRA_RWX_FAIL_HONEST (engine-review-batch1b:rwx-fail-honest)
- MADEIRA_SEGV_LOOP_ADDR (engine-review-batch2:segv-loop-addr)
- MADEIRA_SHARED_SETUP_SHOW_ALL (app-review-bugs)
- MADEIRA_SIGNING_WARNING (app-review-bugs)
- MADEIRA_SLOT_REUSE (engine-review-batch1b:slot-reuse)
- MADEIRA_SPLIT_STORE_TRAP (engine-review-batch4:split-store-trap-check)
- MADEIRA_SRV_QUEUES_ALL (engine-review-batch2:diag-log-limits)
- MADEIRA_STALE_IMAGE_GIVE_BACK (engine-review-batch4:stale-image-give-back)
- MADEIRA_STEAM_PIN_CLIENT (steam-pin-client)
- MADEIRA_STOPPED_OFFER_CHECKS (app-review-bugs)
- MADEIRA_STOPPED_SMART (get-help-screens-tidy)
- MADEIRA_STORAGE_FILES_LINK (storage-files-link)
- MADEIRA_STORAGE_TRASH_ROWS (storage-files-link)
- MADEIRA_STORES_DESKTOP_BUTTON (stores-desktop-button)
- MADEIRA_STP_SD_EMUL (bo3-stp-sd-emul)
- MADEIRA_STUCK_OWN_LOOP (engine-review-batch3:stuck-store-own-loop)
- MADEIRA_STUCK_SLOTS_BIG (engine-review-batch4:stuck-store-slots)
- MADEIRA_THIS_DEVICE_NAME (app-review-bugs)
- MADEIRA_THREAD_COUNT_PER_PROC (engine-review-batch3:thread-count-per-process)
- MADEIRA_UE_INI_SEED (subnautica2-engine-ini)
- MADEIRA_UNITY_VDCFG (unity-vdcfg)
- MADEIRA_UPLOAD_SKIP_LOG (engine-review-batch4:upload-skip-log)
- MADEIRA_WCP_IMPORT (wcp-import)
- MADEIRA_WOW_DR_HOST_ADDR (engine-review-batch3:wow64-dr-host-addr)
- MADEIRA_WOW_HOT_SMC_CHECK (engine-review-batch1:wow64-hot-smc-check)
- MADEIRA_WOW_JIT_INVAL (engine-review-batch3:wow64-jit-inval)
- MADEIRA_WOW_MIN_FREE_GB (game-lists-merged)
- MADEIRA_XP_PE_SAFE (engine-review-batch2:xprobe-pe-block-checked)
Also: oversize-reserve-min-mb's own ConfigCatalog hunk rejects (the one reject of the run): regenerating covers it. vdcfg-path-default changes MADEIRA_VDCFG_PATH's default to on (catalog note).

## Not reviewed by anyone other than the writer
- game-lists-merged (laptop wrote it; merged by hand from 7 list patches)
- app-review-bugs-all-2 (laptop rebase onto the Get Help pair; stopped-offer-checks part changed)
- library-select.fix2.patch (laptop)
- kosmickrisp-ios-0011-oom-kernel-panic-guard-2.patch (laptop; one-line fix, built into the driver)
- dock-install-dir-wait-nul-1.patch (laptop)
- pp-kk-workaround6 0019 laptop port (reviewed only by the laptop)
- all tests-*.patch host-test follow-ups (18 test-only patches; written by the laptop and its helpers, checked by the laptop)
- halo-steam-compat-appid list content (laptop wrote it; now inside game-lists-merged)

## Still marked FAIL in a RESULT.md
- ubisoft-farcry: Review FAIL (incomplete), not in this list (own apply.sh)
