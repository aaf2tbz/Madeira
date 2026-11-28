# dxmt-keep-unabsorbed-clear (engine review item 12, marker ml-er12)

## What
The DXMT encoder optimizer folds a Clear pass into the next render pass on the same attachment. It used to throw the clear away even when that pass could not take it, because the pass's attachment was no longer `Load`. Now the clear is retired only for the planes the pass really took. A clear the pass could not take stays as its own encoder, which costs one extra pass. This is a port of gamesir-labs/dxmt 0ff0b5c723.

## Why
- `dxmt/src/dxmt/dxmt_context.cpp:1774-1814`, function `checkEncoderRelation`, Clear->Render branch:
  - Depth: the clear is installed only `if (depth_attachment->load_action == WMTLoadActionLoad) {`, but `clear->clear_dsv &= ~1;` (line 1780) sits outside that check. Stencil has the same shape: `&= ~2` at 1787.
  - When `clear_dsv` reaches 0, the clear encoder is destroyed (1789-1797).
  - Colour: `if (attachment->load_action == WMTLoadActionLoad) {` (1801), and then the encoder is destroyed unconditionally (1805-1811).
- Render passes start with `Load` (`setColorAttachment` 2211, `setDepthStencilAttachment` 2230/2235). An attachment is something other than `Load` only because an earlier fold already put a clear there.
- See part7-dxmt.md finding 1 ("A clear that the next render pass cannot absorb is thrown away").
- My own read of this tree, for the second reviewer:
  - The optimizer walks encoders from last to first (`for (j = encoder_count - 2; ...`, 1124). So when a matched attachment is already `Clear`, that clear came from a *later* clear on the same `TextureViewRef`.
  - For two whole-view clears of the same view, dropping the earlier one gives the same pixels. In that common case the old drop was harmless, and the patch only adds a pass.
  - The drop loses something only when the same attachment handle can stand for different contents. Example: the d3d9 frontend sets `color.level`/`color.slice` beside `attachment` (`d3d9_device.cpp:8270-8271`), but `ClearEncoderData` has no level or slice (`dxmt_context.hpp:244-256`), and `isClearColorSignatureMatched` compares only `attachment` (2030-2039).
  - That case is inferred, not shown. gamesir's own message says it "fired whenever two clears folded into one pass" on their reordered tree, where the walk order differs.
  - So this is a cheap safety fix. It is not a proven cause of any black frame here.
- The review's extra worry was the render-render merge copying `a1.load_action = a0.load_action` (1883-1895). I checked: that cannot overwrite a folded clear. `isEncoderSignatureMatched` refuses the merge unless r1's attachments are `Load`: colour at 2025, writable depth at 1997, read-only depth `Clear` at 1992, stencil at 2005/2010. Not changed.

## Change
- Depth and stencil: retire the plane bit only inside the `Load` check. With the switch off, it is also retired in the else branch, as before.
- Colour: if the matched attachment is not `Load`, `break`, so the clear stays where it is. The code after the loop returns `hasDataDependency(...)` (1943), which keeps it ordered before the pass.
- A partly taken depth+stencil clear keeps only the bit the pass did not take. The Clear encoding (1419-1433) already encodes only the set bits.
- A comment carries the `ml-er12` marker and the credit.

## Games
- Inferred only (part7-dxmt.md): black or partly empty frames, such as R.E.P.O. and DRG/Grounded on -dx11, and missing UI/text such as BO2 menu text.
- Low confidence. No log ties a dropped clear to these games, and my reading above suggests the common case was already harmless in this tree.

## Off switch
```
env.MADEIRA_DXMT_KEEP_CLEAR = 0
```
- 0 = old behaviour (drop the clear). Unset or anything else = keep it. Read once (`static const bool`, first call).
- It fits the code: one bool chooses between the two retire sites and the colour `break`.
- I used `env::getEnvVar(...) != "0"` and not `madeiraSwitch()`. `madeiraSwitch()` would leave it off by default in the 64-bit modules (`util_madeira_switch.hpp:52-60`). This is a correctness fix for both, and FIX-BRIEF says the default is the new behaviour. Reviewer: flip it to `madeiraSwitch` if 64-bit must keep upstream behaviour by default.

**ConfigCatalog:** new key `env.MADEIRA_DXMT_KEEP_CLEAR`, source `dxmt/src/dxmt/dxmt_context.cpp`.

## Online
- gamesir-labs/dxmt 0ff0b5c723f594fef7d72d096cd096c99f4c551a, "fix(dxmt): keep a clear that the render pass cannot absorb" (David Acevedo, Aug 2 2026): https://github.com/gamesir-labs/dxmt/commit/0ff0b5c723 . I read it from a git clone.
  - It is on their `dev-main` branch only. It is not an ancestor of their default-branch HEAD 98bc489, which still has the old code.
  - dev-main (dd99192, Aug 7) has not reverted it.
- Upstream 3Shain/dxmt main (faa73e4a, Nov 24 2026) still has the old code (`clear->clear_dsv &= ~1;` outside the check, dxmt_context.cpp:1303-1309; checked by git clone).
- A web search for the symptom found nothing more.

## Credit
- Logic ported from gamesir-labs/dxmt commit 0ff0b5c723 by David Acevedo, "DXMT for GameHub", Copyright (c) 2026 GameSir Labs and contributors, derived from DXMT Copyright (c) 2023-2026 Feifan He for CodeWeavers.
- Licence: GNU LGPL 2.1 or later (their LICENSE and COPYING.LIB, checked in the clone).
- The lines are re-typed to fit this tree and the off switch. Their long comments were shortened to one comment here.
- Not BCD code.

## Test
- No new log line; the change is silent.
- On the iPad, check that games which showed black or empty frames or missing text (R.E.P.O., BO2 menus) draw correctly with the default setting, and compare an A/B with `env.MADEIRA_DXMT_KEEP_CLEAR = 0`.
- If DXMT frame statistics are logged, `clear_pass_optimized` can drop slightly: it counts only clears that really merged now.

## Needs rebuild of
DXMT (dxmt core, used by d3d9, d3d10 and d3d11).
