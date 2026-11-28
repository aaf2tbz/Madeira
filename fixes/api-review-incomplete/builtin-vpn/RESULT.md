# RESULT: builtin-vpn

Checked on the Linux laptop against 0.2.180-og.

Compile: FAIL as written. Written on 0.2.32: on 0.2.180 the JITSetup.swift hunk REJECTS (ensureLoopback changed since), and the project.pbxproj hunks target a project from 0.2.32 (risky even where they land). Its own check-packet-reflect.py (given the patch) PASSES: swapping IPv4 source/destination keeps the IP and TCP/UDP checksums valid (both are ones'-complement sums; the pseudo-header holds both addresses), so no recompute is needed, which is correct.
Review: NOT READY (test build only, as README says): it adds a Network Extension (packet-tunnel-provider) target and entitlement to the app; a signer or profile without it can refuse the whole install, so it must never go into a public build. Rebase JITSetup on 0.2.180 and regenerate the project changes before a test build. Off by default (env.MADEIRA_BUILTIN_VPN=1). Not compiled (Swift, needs the rebase).
