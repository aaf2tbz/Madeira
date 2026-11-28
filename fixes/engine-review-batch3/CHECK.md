# engine-review-batch3 (25 patches, apply after batch 1 (12) and batch 2 (16))
Order and review flags: BATCH3-INDEX.html. All 53 applied in sequence on pristine 0.2.180 without rejects (engine-review thread).
Recommended extras: l1-null-guard-3, tf-syscall-l1, fex-wow-rax-zext.
Device tests needed: thread-count-per-process, boot-thread-end, render-pass-emul, rtv-format-view, d3d12-resize-buffers (INVALID_CALL with live back-buffer refs).
~25 new env keys (see READMEs): regenerate ConfigCatalog.
Laptop: apply in order, compile, run tests/host (trust your run over the writer's: 21 env-related failures there), write RESULT.md.
