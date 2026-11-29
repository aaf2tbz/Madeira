# Review: d3d12-swap-factory (non-author)

Reviewed Nov 20, 2026, against `sf/a` and `sf/b` copies of madeira_d3d12.c and log 9149a9e8. The patch applies cleanly (`patch -p1 --dry-run`). Not compiled: the PE toolchain headers are not here.

## Verdict
**Approve with changes.** Nothing blocks the code. The changes asked for are a README correction and one log-noise item.

## Must-fix
None.

## Should-fix
1. **The old "refused" line will still print after the fix.** `queue_QI` calls `mad_qi` first, and `mad_qi` logs `CommandQueue QueryInterface refused: {6c030003-...}` (madeira_d3d12.c:1524) before the tear-off is returned. So a tester will still see that line in a working run and may think the fix did not apply. It also uses one of the 24 shared refusal-log slots. Either check `IID_IMTLSwapChainFactory` (and `IID_IMTLDXGIDevice`) before calling `mad_qi`, or say in the README's "What to look for" that the refused line stays and the swap-factory lines are what count.
2. **The README overclaims in one heading and one quote.**
   - The heading "Cause (proven from the source plus the log)" covers two bullets that the README itself calls inferred: the NULL is the swapchain, and every game is affected. Change it to something like "Cause (log-proven up to the refusal; the crash link is inferred)".
   - The DXMT source claims (dxgi_factory.cpp:132, dxgi_interfaces.h:24, the "no longer asks for IMTLDXGIDevice" grep) are not quoted, and I could not check them because no DXMT tree is available here. Quote the lines, or mark them as checked in the DXMT source rather than in the log.
   - "on the thread that creates the swapchain": the refused and `err:` lines carry no thread id. Only the AV is tagged 16C (log 16773/16780), with `E 16C` at 16547 just before. Call it inferred.
   - The quoted crash line is put together from several log lines: 16780, plus 16684 for `8b 83 b8`, plus `[x86_live] RBX=0x0`. Say that it is assembled. One `[guest-state]` line shows `rbx=0x7075ef86e8`, while `x86_live` and x27 both show 0.
3. **The off switch only accepts the exact value `0`.** `00`, `off` or `false` leave the factory on. That is fine if it matches the other MADEIRA_* switches; otherwise, document it.

## Notes (checked, OK)
- **Vtable and ABI.** QI/AddRef/Release/CreateSwapChain match `IMTLSwapChainFactory : IUnknown` with one virtual. The GUID bytes match {6c030003-460a-4b19-909b-38f97d203e45}. On x64, STDMETHODCALLTYPE is the MS x64 ABI. The HRESULT return has no hidden-pointer issue, unlike `GetMTLDevice` in the mdd tear-off.
- **The x64/arm64ec boundary.** The existing `g_mdd_vtbl` has no extra wrapping: it is a plain `static const` table of C function pointers. Only the hot paths go through `MAD_X64_GRAPHICS_ENTRY` + `mad_x64_graphics_entry_pe`: queue ECL/Signal/Wait/GetDesc/timestamps (about line 21426) and swap Present/Present1/ResizeBuffers(1) (about line 22798). That is an opt-in fast path, not a requirement for x64 callability; arm64ec entry thunks come from the compiler for address-taken functions. The queue's own QI/AddRef/Release are also unwrapped. So `g_msf_vtbl` matches the existing tear-off, and that tear-off was the working path before DXMT v0.80.
- **Refcounting.** The tear-off starts at 1 and holds one queue ref, which it releases on the final Release. `mad_swapchain_create` takes its own queue and factory refs, so DXMT releasing its Com<> right after CreateSwapChain is safe. One weak point, which already exists in the mdd tear-off: each QI returns a new object, and QI(IUnknown) on the tear-off returns the tear-off rather than the queue (COM identity). This is harmless for DXMT's usage. The tear-off has no private data, so leaving out `mad_pd_purge` is correct.
- **Declaration order.** `mad_swapchain_create` is defined at line 22563, before `msf_CreateSwapChain`. `mad_swapfactory_enabled` and `mad_queue_swapfactory_tearoff` are forward-declared `static` before `queue_QI`, matching their definitions.
- **Thread safety.** The lazy env read has a benign race: two threads may both read the env and store the same value. A plain read of `state` alongside InterlockedExchange is fine here.
- **d3d12_log.** It is printf-like (vsnprintf into 1000 bytes, newline forced) but has no `format` attribute, so the compiler will not catch mismatches. Checked by hand: `%u` with UINT/(unsigned)Format, and `%#lx` with `(unsigned long)hr` (32-bit on LLP64), are both correct.
- The downstream `0xe0434352` in thread 19c is CrashReport.exe (log 22992), which follows the AV. It is not a separate cause.

## Author follow-up (Nov 20)
- Should-fix 1 applied: the IMTLSwapChainFactory check now runs before mad_qi, so no "refused" line is printed and no refusal-log slot is used. Re-checked with git apply --check.
- Should-fix 2 applied: the README now separates proven from inferred, quotes dxgi_factory.cpp:127-133, says the first lines carry no thread id, and spells out where the crash line and RBX=0 come from, including the other rbx value.
- Should-fix 3: documented. Only an exact "0" turns it off, matching the file's other switches.

## Second review (Claude API, Nov 28 2026)
Independent pass by claude-opus-5-5 (adaptive thinking) from the patch, README/REVIEW and excerpts of the 0.2.180 source. It had no compiler and no device, so 'unproven' means not shown by the text it saw. Its source excerpts were incomplete for Wine/FEX/build files, so 'applies' claims are replaced by the real `patch --dry-run` result below.
Apply check (patch --dry-run on merged 0.2.180 tree): d3d12-swap-factory.patch: FAIL: already applied/reversed 
**Likely ALREADY IN 0.2.180** (reverse-apply detected): confirm and drop from the queue.
Verdict: DROP; off switch: present.
- BLOCKER: The patch is already in 0.2.180. The added GUID, the forward declarations and the early IMTLSwapChainFactory check in queue_QI are all at the 0.2.180 lines. Re-applying it would be rejected or reverse-detected by `git apply -3`, or would duplicate definitions and break the build. | evidence: 0.2.180 1261| DEFINE_GUID(IID_IMTLSwapChainFactory, 0x6c030003, 0x460a, 0x4b19, 0x90, 0x9b, 0x38, 0xf9, 0x7d, 0x20, 0x3e, 0x45); / 2158|     if (out && IsEqualGUID(riid, &IID_IMTLSwapChainFactory) && mad_swapfactory_enabled()) / 22769| static int mad_swapfactory_enabled(void) { | fix: Take the folder out of the apply queue and mark it applied in INDEX/next-build-checklist. Also tell the laptop apply-all test to skip it, as was done for ipad-test-hooks.
- note: The third hunk differs slightly from what is in the tree, so a reworded version already landed. The patch has `static LONG state;   /* 0 = not read yet, 1 = on, 2 = off */`, while 0.2.180 has `/* On by default; 0 turns off the swapchain-factory answer ...` (22770). Its hunk header `@@ -22688` is also far from where the code now sits (22748+). Both confirm that the tree, not the patch, is the curre
- note: The excerpt stops at 22783 (inside msf_QI). That msf_Release, msf_CreateSwapChain, g_msf_vtbl and mad_queue_swapfactory_tearoff are present and match the patch is unproven from the excerpts. The forward declaration at 2153 strongly suggests the tear-off function exists, but check that the full file has them.
- note: Off switch: env.MADEIRA_D3D12_SWAP_FACTORY. Only the exact value `0` disables it: `(n == 1 && v[0] == '0') ? 2 : 1` (22776). The default is on, which changes the swapchain path for every DXGI→madeira-d3d12 D3D12 game. BO3 and OW2 are D3D11/DXMT-d3d11 titles, so whether they reach queue_QI is unproven. In any case this code has already shipped in 0.2.180.
- note: Known COM-identity weakness, the same as the existing mdd tear-off: QI(IID_IUnknown) on the tear-off returns the tear-off, not the queue: `if (IsEqualGUID(riid, &IID_IUnknown) || IsEqualGUID(riid, &IID_IMTLSwapChainFactory)) { ... *out = T;` (22782-22783). It is harmless for DXMT's usage as described in the README, but it is not strict COM.
- note: ConfigCatalog / gen-config-catalog entry for MADEIRA_D3D12_SWAP_FACTORY: unproven (not in the excerpts). Check that 0.2.180's catalog lists it. No test was added. No credit is needed: the code is original and only matches DXMT's public interface GUID.
- note: Device verification of the README's inferred crash link (that the NULL at re8+0x4BEB27E is the missing swapchain) is still unproven. Check RE Village on 0.2.180 for `swap-factory: CreateSwapChain ... -> hr 0` and confirm there is no `Unsupported device type`.
- conflict: Same file as cyberpunk-newbuffer-probe and d3d12-residency-noop (madeira_d3d12.c). Since this patch is already present, the only risk is an apply-all run re-applying it. Those two patches must be checked against the 0.2.180 tree, which already contains this code, not against 0.2.45 context.
