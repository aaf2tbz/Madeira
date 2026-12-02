# input-queue-keep-ups (R-W2) — for 185. Winios.m, NOT compiled in the app, host test of the ring passes (host-test-ring.c, clang).
Patch vs 0.2.181 `Winios.m`. winios_q_push_ev dropped the NEWEST event when the 256 ring was full (comment said oldest). Now a button-up or key-up that finds the ring full discards the oldest pure mouse move (else the oldest event) so the up is kept. Moves and downs still drop when full. Log (first 5): `[input-queue] ring full ...`.
Off: `MADEIRA_QUEUE_KEEP_UPS=0` env. Cause of any real stuck button is UNPROVEN (no log line shows a drop); the new log line will show it.
Online: no Wine/Winlator/GameNative/winemac PR on a driver ring dropping releases found (only unrelated sticky-key bug 57121).
