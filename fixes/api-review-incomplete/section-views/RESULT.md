# RESULT: section-views

Checked on the Linux laptop against 0.2.180-og.

ALREADY IN 0.2.180, in a later form. The patch (written on 0.2.82) neither applies nor fully reverses, but its code is in the tree: FEX_MadeiraSectionViews / env.MADEIRA_EC_SECTION_VIEWS in FEX ARM64EC Module.cpp, FEXCore Core.cpp and wine/dlls/ntdll/signal_arm64ec.c. Do not apply.
Review of what shipped, against REVIEW-2's two SHOULD-FIX:
1. `extern "C" uint32_t FEX_MadeiraSectionViews;` is still inside `#ifdef FEX_IOS_HOST` (Module.cpp:75). Only matters for a non-iOS ARM64EC build; the iOS build (and my full arm64ecfex.dll build) compiles.
2. signal_arm64ec.c:2943 still has the strict `status != STATUS_SECTION_NOT_IMAGE` check, so a data view whose handle lacks SECTION_QUERY (NtQuerySection -> STATUS_ACCESS_DENIED) is skipped without a log line. Still open; low risk, log it at least.
