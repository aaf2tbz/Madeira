# split-store-trap-check (engine review E194, marker ml-erE194)

Patch: `split-store-trap-check.patch`, against pristine 0.2.180. Apply with `patch -p1` from the Madeira root. File: `build/ntdll-unix/signal_arm64_ios.c` (Mach write-fault store emulator).

## What
Two store emulators in the Mach handler (ml1276: SIMD STR register offset; ml1283: immediate pair STP/STNP and SIMD STUR/STR pre/post-index) split a store at a 16 KB page and write each part through its alias. They never asked whether a part lands on a guest page that FEX has write-protected (for self-modifying-code tracking). The general `ios_alias_write` asks this for both ends of every fragment. With this patch the two emulators ask the same question for each part. If a part is protected, nothing is written, and the fault is sent to the guest (FEX) at that page through the existing `alias_fault` path, the same way `ios_alias_write` refusals already go.

## Why (evidence, 0.2.180 source)
- :2333-2381 `ios_alias_write` tests `ios_alias_write_is_trapped( at )` and `( at + length - 1 )` for each fragment, then sets `*blocked`.
- :5938-5940 (ml1276) and :6026-6028 (ml1283): `part_rw[parts] = (rx && rw && sz && ...) ? rw + (a - rx) : ios_jit_anon_alias_lookup( (uintptr_t)a ); if (!part_rw[parts]) break;` then `memcpy` per part, with no trapped test.
- :5436 only the faulting address is tested (`ios_alias_write_is_trapped( fault_addr )`) before the decoder runs.
- :6398-6402 `if (!emulated && alias_fault && honor_guest_prot) { fault_addr = alias_fault; goto dispatch_guest_fault; }` is the existing route this patch reuses.
- Effect (inferred, from the finding): a store whose second part lands on a FEX-protected page writes behind FEX's back, so stale translated code keeps running.

## Games
None tied by a log. Self-modifying x64 code that stores across a 16 KB boundary (packers, anti-tamper, .NET/Mono JIT buffers, the cases the ml1276/ml1283 comments name: Terraria Mono, a 64-bit .NET program). Unproven.

## Off switch
```
env.MADEIRA_SPLIT_STORE_TRAP = 0
```
`0` restores the old behaviour (only the fault address is tested). Unset or `1` = on (default). Read once, cached. Only acts when `honor_guest_prot` is set, so the FEX-handler path (:5426-5431, ml657) is unchanged.
**ConfigCatalog:** new key MADEIRA_SPLIT_STORE_TRAP (ntdll-unix, default on). Regenerate the catalog.

Online: findings.json online check: none found (Madeira-local code). Not re-searched in this batch.

Credit: none (own code).

## Test (iPad log)
- `[simd-str-reg] ml1276 ... REFUSED: a part is on a write-protected guest page (ml-erE194)` or `[imm-store] ml1283 ... REFUSED: a part is on a write-protected guest page (ml-erE194)`, followed by normal guest-fault dispatch (no `[store-undecoded]` line for that pc).
- Absence of the line is normal: most splits do not touch a protected page.

## Needs rebuild of
ntdll-unix.
