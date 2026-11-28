# RESULT: shared-setup-show-all

Checked on the Linux laptop against 0.2.180-og.

Present in this folder (it was not missing). Same change as singles/shared-setup-show-all on fix/app-review-bugs: applies cleanly to 0.2.180, and in the combined app-review-bugs-all whole-app swiftc typecheck it adds no error.
Review: PASS. Shows launch arguments with a trust warning, each setting and switch; the config goes through a plain-key filter: every key in ConfigCatalog and the recommended lists passes it, so nothing real is dropped; dropped lines are logged. Off: env.MADEIRA_SHARED_SETUP_SHOW_ALL = 0.
