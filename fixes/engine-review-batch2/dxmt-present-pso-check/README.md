# dxmt-present-pso-check (engine review E052, marker ml-erE052)

## What
DXMT's presenter rebuilds its two final pipelines (blit and scale) whenever the backbuffer format, colorspace, HDR metadata, gamma ramp or sample count changes. Until now nothing checked whether those builds failed. A failure left a null pipeline that was then bound and drawn with: a black or undefined frame, or a Metal assert, with nothing in the log. Now:
- Each failure (shader function or pipeline) is logged once per rebuild, with Metal's error text.
- A null pipeline is never bound or drawn with. The present pass still runs, so its fences retire, and it clears the drawable to black.
- A missing shader function is not linked into a pipeline that lacks that stage.

## Why (0.2.180, read)
- `dxmt/src/dxmt/dxmt_presenter.cpp:233` and `:237`: `newFunctionWithConstants(..., error)`. `:244` `present_blit_ = device_.newRenderPipelineState(present_pipeline, error);` and `:246` `present_scale_ = ...`. `error` is never read after these calls.
- `:192` / `:194`: `encoder.setRenderPipelineState(present_blit_)` / `(present_scale_)` with no null check, then the draw.
- `:179`: the pass uses `WMTLoadActionDontCare`, so an undrawn frame is undefined contents.
- The rebuild runs only when `pso_valid` was cleared (`:133`), so a failed build stays failed until the next state change. That is why one line per rebuild is enough.
- `error` is overwritten by every call: `winemetal_thunks.c:387-396` writes `*err_out = params.ret_error` each time. So the patch reads it right after each call.
- The log format follows the other DXMT pipeline builds: `dxmt_command.cpp:437-441` (`error ? error.description().getUTF8String() : "unknown error"`) and `d3d11_pipeline.cpp:102-103`.

## Games
R.E.P.O. and Deep Rock Galactic (black screens). **Low confidence, unproven**: nothing shows these builds failing. Today such a failure could not be seen in a log at all; after this patch it can.

## Off switch
```
env.MADEIRA_DXMT_PRESENT_PSO_CHECK = 0
```
- 0 = old behaviour: bind and draw whatever was built, and link even when a function is missing. The new ERR lines still print, because logging changes no behaviour.
- 1, unset or anything else = the default, the new behaviour.
- The key is read once (static in `present_pso_check()`).

**ConfigCatalog:** new key `env.MADEIRA_DXMT_PRESENT_PSO_CHECK` (default 1; 0 = old unchecked present pipeline), source `dxmt/src/dxmt/dxmt_presenter.cpp`.

## Online
Upstream has the same unchecked code, and there is no fix to port.
- https://github.com/3Shain/dxmt and https://github.com/gamesir-labs/dxmt, `src/dxmt/dxmt_presenter.cpp` at HEAD, fetched Nov 28 2026 via raw.githubusercontent.com:
  - 3Shain: lines 215-230 build without checking `error`, and 176/178 bind without a check.
  - gamesir-labs: 246-261 and 200/202, the same.
- Web search (dxmt presenter black screen newRenderPipelineState error): nothing relevant.

## Credit
None. No outside code.

## Test (iPad log)
- A healthy run must show **no** new lines.
- If the presenter fails, the log shows `Presenter: present blit PSO (pixel format N) failed: <Metal text>` (or `scale`, or `fs_present_quad ... failed`), and the screen is black instead of garbage. Look for it in R.E.P.O. / DRG black-screen logs.
- A/B with `env.MADEIRA_DXMT_PRESENT_PSO_CHECK = 0`.

## Needs rebuild of
DXMT (the shared dxmt core, used by the d3d9/d3d10/d3d11 DLLs).
