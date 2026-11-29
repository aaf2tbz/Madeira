# REVIEW: steam-cloud-pattern-siblings
Status: WRITTEN. Needs the compile check and a second review.
Check:
1. The `folders` tuple gained a fifth field (`siblings`), and both appends pass 5 values.
2. `siblings` has a default (`= []`), so the memberwise init elsewhere still compiles. grep found no other `SaveFile(root:` call.
3. `text(entry["siblings"])` returns "" for a missing or non-string key, so the result is empty.
4. A sibling equal to the matched file's own name (rule "*.sav" with sibling "sav") is skipped.
5. A sibling still passes through `known` (files the cloud lists) and `seen`, so it's never offered twice or offered when the cloud has it.
6. `paths.validateInstallURL` is called for the walked URL only. A sibling is in the same directory, so it's inside the same validated folder.
7. Off switch: with `MADEIRA_CLOUD_PATTERN_FIX = 0` the pattern is the raw string and siblings are [], which is the old behaviour.
