# arm64-library-entries (base 0.2.181, for build 185)
Library "+" refused native ARM64 Windows programs ("Only x86 and x64 executables are supported", Library.swift:1797). Now accepts PE machine 0xaa64; the entry shows as 64-bit. Launch side already handles it: madeira_use_arm64ec_for_target returns NO for 0xaa64 and picks aarch64-windows (WineProcessBridge.m).
First use: Microsoft OpenJDK aarch64 java.exe for native-Java Zomboid (plans/native-java-zomboid-2026-12-01.md, retest row 58).
Off switch: env.MADEIRA_ALLOW_ARM64_ENTRIES = 0 (madeira.cfg or process env; default on) -> same error as 0.2.181.
Files: files/Library.swift (diff arm64-library-entries.diff, one guard + one log line).
Status: NOT compiled (no Swift in the cloud: laptop compile check pending), NOT device-tested. Build thread: ConfigCatalog.generated.swift is generated; add env.MADEIRA_ALLOW_ARM64_ENTRIES (bool, default 1, source app/Madeira/Library.swift) if the catalog checker needs it.
