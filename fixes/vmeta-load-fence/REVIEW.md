# REVIEW: not reviewed. Not compiled. Needs laptop compile + second review via the build thread.
Check: `ResetMetadataLoadOrder(BlockInForceTSOValidRange)` variable is in scope at Core.cpp ~1266; `_Fence(FenceType::Load)` exists in our FEXCore IR; `FEX_MadeiraVmetaLoadFence` extern/def link across xtajit64.
