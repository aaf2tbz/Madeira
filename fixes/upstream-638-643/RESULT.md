# RESULT: upstream-638-643 (laptop, 2026-11-29T22:17Z; second review, independent)

## Apply: PASS on 0.2.181 (the laptop has a 181 tree: clean 180 + apply-all-0.2.181)
In order: 638 01 (git am), 639 01 (git am) + 02, 640 01b, 641 01 (git am) + 02, 642 01 (git am), 643 01 (git am) + 02. Everything applies clean and authorship is kept.
- 640's 01b creates tests/host/check-reset-latency.py.
- The inner Wine patches (patches/wine-http-response-summary.patch, patches/wine-wininet-response-summary.patch) apply in wine/ with patch -p1 at fuzz 0 (offsets 280 / 7).

## Compile
- build/ntdll-unix/virtual_ios.c (639): iOS clang syntax, -Wall warnings 42 = the 181 baseline.
- madeira_d3d12.c (640 + 642): arm64ec -Wall, only the 3 old warnings.
- winhttp request.c (641, inner patch applied): compiles for x86_64/arm64ec/i686, warnings 9 before and 9 after.
- wininet http.c (643): NOT compile-proven. My harness fails on winineti.h, but the error set is identical before and after. The reviewer checked the fields against internet.h.
- Host tests pass: check-d3d12-perf-window, check-replay-split, check-reset-latency, check-http-summary, check-wininet-summary, check-cbmeta-table.

## Review
- 638 PASS.
- 639 PASS WITH NOTES.
  - ios_pool_img_note runs on EVERY image copy, not only on failure. The cost is one leaf mutex and at most 8 strcmp.
  - No lock-order problem: ios_pool_lock is not held there.
  - Static size about 650 B.
  - It can over-count: an [image-reload] in place re-adds the size, and reused ranges still count.
  - Off switch OK.
- 640 PASS WITH NOTES. With replay-split off, `l->sub_tick = mad_tick();` still runs per submitted list (cheap), plus two zeroed stack arrays. The REVIEW's "nothing runs without it" is slightly wrong.
- 642 PASS WITH NOTES, with **one real bug (unproven on device)**.
  - The table key is the ObjC command buffer pointer, and it is released after retire, so addresses are reused.
  - Only slow buffers are ever taken, so fast buffers' entries stay in the table, and `mad_cbmeta_take` returns the first index match, not the newest.
  - So a slow buffer can be reported with an older buffer's list/command counts.
  - Fix: scan newest-first from g_cbmeta_i, or take/clear on every retire. The host test uses unique handles and cannot catch this.
  - Static 1536 B. One CAS per batch commit even with perf-log off.
- 641/643 code PASS WITH NOTES, **shipping FAIL**.
  - The query is stripped, there is no overflow, the switch is OK, and it prints one line per response.
  - Privacy: IDs in path segments are logged (for example Xbox `/users/xuid(...)/`).
  - The `https://` prefix is hardcoded: cosmetic for http and proxy URLs.
  - **The inner Wine patches would silently never ship.** Nothing in the build applies patches/ except build/ntdll-unix/build.sh:185 (only wine-opengl-winios.patch), and wine/ is vendored. Fix: apply them into wine/dlls/{winhttp/request.c, wininet/http.c} in the commit (they apply at fuzz 0), or add them to that build.sh block.
- ml numbers: ml1435-1438 are not used in 0.2.181 (ours reach ml1990), so there is no clash.
