# raft-tls-probe-clear-dprintf
Online: no web source needed (Madeira-internal logging question).

Problem: [tls-probe] "clear" lines in ntdll-unix/virtual_ios.c (~:31283) use ERR(), the `virtual` channel. The file's own comments (:35338) say err:virtual appears ZERO times in logs (MADEIRA_QUIET). The fatal-fault dump lines in signal_arm64_ios.c are ERR on channel `seh` and DO appear. So "0 clear lines" in raft-tls-probe-3 (and the 0.2.180 probe log: 0 err:virtual lines, 5 err:seh) is unproven, not a ruling-out of TlsFree.
Fix: change that ERR to dprintf( 2, ... ), same as [kusd-fill] (:31870). Logging only.
Off switch: MADEIRA_TLS_PROBE = 0 (existing).
Patch: replace `ERR( "[tls-probe] clear index=` with `dprintf( 2, "[tls-probe] clear index=` at virtual_ios.c ~31283 (add "\n" is already present).
Status: NOT yet reviewed by a fresh reviewer; do not run Raft row 15 before this is in, otherwise it shows nothing.
