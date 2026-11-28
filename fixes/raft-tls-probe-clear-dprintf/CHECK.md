# CHECK: raft-tls-probe-clear-dprintf
One-line logging change (ERR -> dprintf) in the TLS probe, off switch env.MADEIRA_TLS_PROBE = 0. Apply on 0.2.180 (check the raft-tls-probe-3 base is in 0.2.180), compile/syntax check, review. RESULT.md "Compile:" and "Review:" PASS or FAIL.
