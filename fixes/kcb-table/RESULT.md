# RESULT: kcb-table (laptop, 2026-11-30T00:04Z; second review, independent)

## Apply: PASS. At fuzz 0 on 0.2.181 (offsets 72/275), and on 181 + the 182 steps 01-06 (it goes after halo, which also edits loader_ios.c).
## Compile: PASS. build/ntdll-unix/loader_ios.c and signal_arm64_ios.c with iOS clang (syntax, laptop config.h stand-in): the -Wall set is identical before and after, with 0 errors.
## Review: PASS WITH NOTES
1. Detection is right: ios_child_main_machine is set on the child's boot thread (process_ios.c:993), and the session machine is captured once with ios_initial_peb before any swap. Only 0x14c/0x1c4 sessions with a 64-bit child are affected, and a 32-bit child keeps wow64win's table.
2. user32 process_attach (user_main.c:206) puts the child's table back. The only readers are the PE dispatchers, which are reached only through KeUserModeCallback.
3. The refusal runs after the stack check and before any stack write. It takes no lock, and callers handle failure (cursoricon.c:788).
   - **Side effect:** the early callbacks in register_builtins (win32u-unix class_ios.c:1356-1370) are refused, so that child's builtin classes keep hCursor=0 and it skips load_uxtheme. The result is no cursor on builtin controls and no theming in Overwatch.exe. Not fatal.
4. BO3: no BO3 path touched. A working BO3 cannot get worse.
5. Off (MADEIRA_KCB_TABLE_FIX=0) is exactly the old path.
Added to fix/build-0.2.182 as step 07.
