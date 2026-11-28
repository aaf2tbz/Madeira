# RESULT: pp-audio-nan

Checked on the Linux laptop against 0.2.180-og.

## Compile
Applies cleanly (patch -p1 --dry-run at the root) to build/ntdll-unix/audio_null_ios.c. stdlib.h/string.h already included. Not compiled (ntdll unix needs a configured Wine); build.sh has no -ffast-math, so the NaN tests are not optimised away.

## Review: PASS
- Integer/float input mix: NaN or |v| > 1e9 (so inf too) becomes 0 before mixing. Output: NaN becomes 0 (counted as clamped); +/-inf still clamps to +/-1 there (inputs are already caught above).
- Switch read once, at the first ios_create_stream; MADEIRA_PP_OFF = all, or a comma list containing audio-nan.
