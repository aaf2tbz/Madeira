# RESULT: 183-hang-bytes-cloud (laptop, 2026-11-29T22:26Z; second review, independent)

## Apply: PASS on 0.2.181 (the laptop has a 181 tree)
Both patches apply at fuzz 0 with patch -p1.

## Compile
- build/ntdll-unix/server_ios.c **CAN be compiled on the laptop**: iOS clang, syntax only, with a stand-in config.h. The -Wall message set is identical before and after, with 0 errors.
- Swift whole-app typecheck with steam-cloud-pattern-siblings: 0 new errors (only the old Squeeze one).

## Review
**hang-dump-code-bytes: PASS WITH NOTES**
1. The read is safe: `ios_ts_read` → `vm_read_overwrite(...) == KERN_SUCCESS && got == n`, plus `a > 0x10000`. There is no plain deref. A bad or unmapped PC means no `code=` is printed.
2. The thread is already resumed when the bytes are read. Self-modifying code could log later bytes, but this is only the log.
3. The buffer fits: 54 chars, and the guard `n < sizeof(line) - 90` with line[2200].
4. **WoW64 bug (proven in code):** for 32-bit guest code (rip < 4G) the file's own notes say host = wbase + guest, but the new code reads at `rip`. With a non-zero window base the read either fails quietly or logs unrelated host bytes as `code=`, which would mislead. Fix: skip `code=` when rip < 4G, or read at wbase + rip.

**steam-cloud-pattern-siblings: PASS WITH NOTES**
1. Off (MADEIRA_CLOUD_PATTERN_FIX=0) is exactly the old path. `"*.*"` → `"*"` matches Windows FindFirstFile semantics and GameNative faf27cd1c.
2. `siblings` as a Steam ufs key is unproven: the only source is GameNative 4f7f4c49d. The port matches it (split on space/comma/semicolon, same folder, same stem, case-insensitive).
3. Extensionless and sibling files now upload automatically when the cloud doesn't have them. Nothing in the cloud is overwritten, but they use quota (for example logs or lock files under a `*.*` rule).
4. Siblings skip validateInstallURL. It is the same folder, so the risk is low, and symlinked siblings are probably skipped (`isRegularFile`).
5. contentsOfDirectory runs per matched file, which is O(n²) only for rules that have siblings. Dedup by key() avoids double uploads.
