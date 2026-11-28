# minidump-gate-switch (engine review E138, marker ml-erE138)

What: add an off switch to the ml467 minidump gate. Today MiniDumpWriteDump always writes a header-only file and returns TRUE, for every caller in every process, with no way to turn it off. With the switch at 0, dbghelp writes real dumps again. The default is unchanged (gate on).

Why:
- wine/dlls/dbghelp/minidump.c:1034-1061: the ml467 block (Steam crashhandler64 watchdog loop) runs unconditionally: `ERR("[minidump-gate] rev=ml467 refusing dump pid=%lu ...` at :1050 and `return TRUE;` at :1060. No getenv in the block.
- Upstream wine bcff0d415 ("dbghelp: Write minidump on the calling thread", in 11.22, from the review's online check) removed the helper thread that deadlocked crash handlers that suspend other threads. That may be the root cause behind the ml467 loop, so the gate may no longer be needed. Without a switch this cannot be tested on a device.
- Also: game crash reporters (Unreal CrashReportClient, CrashRpt, Bugsplat) get an empty dump while hunting a crash.
- Shipped 0.2.180 has the gate: "minidump-gate" is in all three dbghelp.dll copies (scratchpad/ipa180, checked).

Games: no reported game proven (BO3 link dropped: the gated pid 52 is dockhost.exe's Steam handler; CS2 unproven). The value is the retest of bcff0d415 and keeping real dumps while hunting a crash.

Switch:
```
env.MADEIRA_MINIDUMP_GATE = 0
```
0 = write real dumps (one "[minidump-gate] rev=ml-erE138 off" line per process). Unset or anything else = gated as before. Read once per process. The default is kept on because turning it off brings back the Steam crashhandler64 dump loop risk that ml467 was made for, until a device run shows 11.22 fixed it. Note: put it in a game's file, not globally, unless testing Steam itself.

ConfigCatalog: new key env.MADEIRA_MINIDUMP_GATE (bool, default 1, "Debugging / logs": "Refuse minidumps (Steam crash-handler loop, ml467). 0: write real dumps"). Build thread regenerates the catalog.

Online: https://github.com/wine-mirror/wine/commit/bcff0d415 (from the review's online note). Nothing else searched.

Test: with the switch at 0 in a Steam session, look for "[minidump-gate] rev=ml-erE138 off" and the absence of "refusing dump" lines; watch whether crashhandler64 loops (memory climbing, repeated dumps) as in ml466.

Needs rebuild of: dbghelp.dll (Wine PE; not in build-modules.sh default list, name it). i386/aarch64 copies separately (not checked how).
