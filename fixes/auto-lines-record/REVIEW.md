# REVIEW auto-lines-record
Status: diff v2 written, NOT compiled, v2 NOT re-reviewed. First review (fresh Opus) found no certain compile error; its isAddedHeader finding is fixed in v2. Needs a fresh reviewer and a laptop compile before a build.
Check when writing: GetHelp.swift:288-300 (record save/merge), that a Record written here does not make Undo remove lines the player later edited (undo already leaves changed lines).
Off switch: present (env.MADEIRA_JIT_POOL_AUTO_RECORD = 0).
