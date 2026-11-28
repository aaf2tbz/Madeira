# heal-host-page-prot (engine review E251, marker ml-erE251)

Patch: `heal-host-page-prot.patch`, against pristine 0.2.180. Apply with `patch -p1` from the Madeira root. Files: `build/ntdll-unix/signal_arm64_ios.c` (bus_handler), `build/ntdll-unix/virtual_ios.c` (one new lock-free query).

## What
When the SIGBUS handler decides the host "stripped" write or read access from a page, it puts Wine's protection back with `mprotect` over the whole 16 KB host page. It took that protection from the single 4 KB Windows page that faulted, so the other three 4 KB pages in the host page got it too: a guard page or a no-access/read-only neighbour could become writable. With this patch the repair applies what Wine itself gives that host page in `mprotect_range` (the union of its four vprot bytes; a guard bit makes the whole host page PROT_NONE), and heals only if that protection still grants the access that faulted. Otherwise it falls to the access violation, as a failed heal already does.

## Why (evidence, 0.2.180 source)
- signal_arm64_ios.c:16253 `int want = ios_page_expected_prot( siginfo->si_addr );`, :16287-16289 `enum { WR_HPAGE = 0x4000 };` ... `if (!mprotect( hp, WR_HPAGE, want ))`, and :16329-16331 the same for `[bus-reheal]` with `BUS_HPAGE = 0x4000`.
- virtual_ios.c:32042-32046 `ios_page_expected_prot` reads one 4 KB page: `BYTE vprot = get_page_vprot( addr ); ... return get_unix_prot( vprot );`.
- virtual_ios.c:22482-22504 `mprotect_range_raw` (Wine's own path) uses `get_host_page_vprot` for each host page; :13901-13917 `get_host_page_vprot` is "the union of the page protection bytes of all the pages making up the host page"; :14465-14476 `get_unix_prot` returns PROT_NONE when VPROT_GUARD is set.
- The new `ios_host_page_expected_prot` is that same union, lock-free like the existing peek (its comment at :32034-32041 explains why no lock).

## Games
None tied by a log. Games with guard pages next to data (thread stacks, PAGE_GUARD probes) and copy protection that marks single 4 KB pages. Inferred.

## Off switch
```
env.MADEIRA_HEAL_HOST_PAGE_PROT = 0
```
`0` restores the old behaviour (the faulting 4 KB page's protection). Unset or `1` = on (default). Read once, cached.
**ConfigCatalog:** new key MADEIRA_HEAL_HOST_PAGE_PROT (ntdll-unix, default on). Regenerate the catalog.

Online: findings.json online check: none found (Madeira-local code). Not re-searched in this batch.

Credit: none (own code; the union rule is Wine's own get_host_page_vprot, already in the tree).

## Test (iPad log)
- `[heal-host-prot] ml-erE251 wr-strip|bus-reheal addr=... 4K-page prot=N host-page prot=M` appears only when the two differ (first 8).
- When the host page is not writable/readable, the old `[wr-strip] mprotect(..) FAILED errno=0` / `[bus-reheal] ... FAILED errno=0` line follows (errno 0 = not tried), then the usual AV.
- `[wr-strip] restored prot=` / `[bus-reheal] #n re-applied prot=` lines otherwise look as before.

## Needs rebuild of
ntdll-unix.
