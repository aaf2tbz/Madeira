# REVIEW: d3d12-resize-buffers

## Self-review
- Duplicates: pending-prs/d3d12-resize-target and d3d12-swap-factory are both already merged in pristine. The resize-target code is at madeira_d3d12.c:22438-22504 (env MADEIRA_D3D12_RESIZE_TARGET at :22460), and swap-factory's env read is at :22775. Neither one touches mad_swap_resize's size or reference logic, or GetFullscreenState. This patch does not touch their lines.
- No batch 1 or batch 2 patch touches these lines. diff pristine vs all2 shows no change between :21694 and :22800.
- Order in mad_swap_resize: the reference check runs after the queue drain (:22415), so queued presents and lists are finished. It runs before mad_swap_release_buffers, so a refused call changes nothing in the swapchain (desc, buffers, index).
- Internal references on back buffers: GetBuffer goes through res_QI (+1, the app's reference). Present jobs take none (mad_present_run reads s->buffers[idx]). The only internal ID3D12Resource_AddRef callers are diagnostics: upload guard :5290 and skin :7168 (upload buffers only), fi-field :13680 and fi-nan-clean :13738 (textures, opt-in), and query resolve :14457 (buffers). These are listed under Risk in the README.
- E064: the client size is read only when w or h is 0 and the switch is on. user32 is looked up through GetModuleHandleW/GetProcAddress, as mad_swap_resize_window does (:22465-22470), so the DLL's imports stay the same. A client size of 0 leaves w/h at 0, so the old size is kept.
- E069b: the output is kept in a new field `fs_output`, filled with InterlockedCompareExchangePointer, so two threads cannot leak a reference. It is AddRef'd for each caller and released in swap_Release. The GetContainingOutput forward declaration matches its definition (:22505).
- Markers: ml-erE064 and ml-erE069 are in every new comment and new log line.
- Applies cleanly: yes. `patch -p1 --dry-run` succeeds on pristine 0.2.180 (no offset) and on all2 (batch 1 + 2, offset 107). It also applies together with d3d12-no-drawable-log in either order.
- Host check: there is no mingw or d3d12 headers here, so the full file was NOT compiled. I copied the new code (mad_swap_env_on, the GetFullscreenState body, the reference-check and client-size block) into a stub harness (scratchpad/hc3/t.c), compiled it with clang -Wall -Wextra and ran it. It printed one warning, which came from my stub's wide-string macro, not from the patch. The results:
  - a held buffer -> 0x887a0001, size kept;
  - 0x0 -> 1408x648 from the stub client rect;
  - 800x0 -> 800x648;
  - windowed -> NULL output;
  - full screen twice -> same output, refs 3;
  - all three switches at "0" -> old behaviour.
- Not checked: a real PE build, the IDXGIOutput_AddRef/Release COBJMACROS in the toolchain headers (the file already uses IDXGIFactory1_Release and IDXGIAdapter1_Release), behaviour on a device, and which games really call ResizeBuffers(0,0).

## Laptop compile: pending

## Second review: pending
