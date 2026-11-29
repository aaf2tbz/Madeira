# REVIEW gethelp-remove-lines
Status: diff v2 written, NOT compiled, v2 NOT re-reviewed. Needs a fresh reviewer and a laptop compile before a build.
First review (fresh Opus, Nov 29) found no certain compile error and 15 logic problems in v1 (Undo restore, CRLF, no-final-newline false "could not write", isNoFix, dropped `removed`, ...). v2 fixes: restore/Record change dropped; CRLF trimmed; write check ignores trailing whitespace; isNoFix guard; `.failed`/`.already` after a removal counts as removed; "Remove:" text localized. Not fixed on purpose: trailing-comment rows stay; jit-pool-auto may re-add NOCOPY.
Check when reviewing: `if case .answer(let answer) = phase` inside the VStack (same pattern at GetHelpView.swift:1868 in 181); `GetHelp.removeLines` is inside `enum GetHelp`; `L("Remove: %@")` string-format use; category "App & front end" copied from env.MADEIRA_GET_HELP_FROZE_ROW.
Off switch: present (env.MADEIRA_GET_HELP_REMOVE = 0).
