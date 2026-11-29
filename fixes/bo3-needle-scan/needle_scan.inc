/* bo3-needle-scan (LOG ONLY, rev needle-scan-1): paste into wine/dlls/ntdll/unix/file.c above NtReadFile
 * (inside #ifdef WINE_IOS), needs <unistd.h> <fcntl.h> <stdio.h> <stdlib.h> <string.h> <stdint.h> (file.c has them).
 *
 * Black Ops III's checker thread reads blackops3.exe (106 MB) into guest memory and searches it for 7 byte
 * strings (FNV-1a 64 over `len` bytes from a position whose first byte matches, each byte SIGN-EXTENDED, see
 * logs/bo3-2026-11-28/FINDINGS.md item 1). Our logs only say "likely NOT found". This probe answers two things
 * without touching the game:
 *   1. does the guest buffer the game was handed hold exactly the bytes of the file on disk? (first mismatch
 *      offset, else "identical");
 *   2. is any of the 7 strings in the buffer / in the file? (MATCH line with offset).
 * Read-only. Runs on the reading thread right after the read (~1-2 s for 106 MB), only when
 * env.MADEIRA_NEEDLE_SCAN = 1 (default off). Reads the file again through a private fd (open on F_GETPATH). */
#ifdef WINE_IOS
struct ios_ns_rec { uint64_t basis, tgt; unsigned len; unsigned char first; };
static const struct ios_ns_rec ios_ns_recs[7] =
{
    { 0xeeee931739149fceULL, 0xd720640a74a6874eULL, 13, 'V' },
    { 0xfebf30da266cb6b4ULL, 0x8f7694a5d8d1a4d8ULL, 57, 'S' },
    { 0x6a254a00d2645c3aULL, 0xf1891c32e501c2c6ULL, 90, 'C' },
    { 0xd72bef5176af7bf7ULL, 0x480e760a4c4db1c0ULL, 62, 'R' },
    { 0x6fd449a95f1beefeULL, 0x916c6451b5442280ULL, 52, 'A' },
    { 0xc10e85d0f02c38b3ULL, 0xc18c4ab0b4da5efeULL, 72, 'S' },
    { 0x2aa46047d0f9ba47ULL, 0xece9ac515294515cULL, 23, 'g' },
};

/* scans b[0..n); `base_off` is b's file offset (for the log). Returns matches printed. */
static int ios_ns_scan( const unsigned char *b, size_t n, unsigned long long base_off, const char *what )
{
    int hits = 0;
    unsigned k;
    size_t i, j;
    for (k = 0; k < 7; k++)
    {
        const struct ios_ns_rec *r = &ios_ns_recs[k];
        if (n < r->len) continue;
        for (i = 0; i + r->len <= n; i++)
        {
            uint64_t h;
            if (b[i] != r->first) continue;
            h = r->basis;
            for (j = 0; j < r->len; j++) h = (h ^ (uint64_t)(int64_t)(signed char)b[i + j]) * 0x100000001b3ULL;
            if (h != r->tgt) continue;
            dprintf( 2, "[needle-scan] MATCH %s rec%u len=%u first=0x%02x file-off=0x%llx\n", what, k, r->len, r->first, base_off + i );
            hits++;
        }
    }
    return hits;
}

static void ios_needle_scan_note( int unix_fd, const void *guest_buf, unsigned int total )
{
    static int on = -1, done;
    char path[1024];
    size_t len;
    int fd, hits_buf, hits_file = 0;
    unsigned char *chunk;
    const size_t CH = 8u << 20, OV = 128;       /* longest needle is 90 bytes; OV overlap catches matches across chunks */
    unsigned long long off = 0, first_diff = ~0ULL;
    ssize_t got;

    if (on < 0)
    {
        const char *e = getenv( "MADEIRA_NEEDLE_SCAN" );
        on = (e && e[0] == '1' && !e[1]) ? 1 : 0;
    }
    if (!on || !guest_buf || total < (16u << 20) || unix_fd < 0) return;
    if (fcntl( unix_fd, F_GETPATH, path ) == -1) return;
    len = strlen( path );
    if (len < 4 || path[len - 4] != '.' || (path[len - 3] | 0x20) != 'e' || (path[len - 2] | 0x20) != 'x' || (path[len - 1] | 0x20) != 'e') return;
    if (!__sync_bool_compare_and_swap( &done, 0, 1 )) return;     /* first big .exe read only */

    dprintf( 2, "[needle-scan] rev=needle-scan-1 on (MADEIRA_NEEDLE_SCAN = 0 turns it off) after a %u-byte read of %s\n", total, path );
    hits_buf = ios_ns_scan( guest_buf, total, 0, "guest-buffer" );
    dprintf( 2, "[needle-scan] guest buffer: %d match(es) in %u bytes\n", hits_buf, total );

    fd = open( path, O_RDONLY );
    if (fd < 0) { dprintf( 2, "[needle-scan] could not reopen the file (errno %d); file scan skipped\n", errno ); return; }
    chunk = malloc( CH + OV );
    if (!chunk) { close( fd ); dprintf( 2, "[needle-scan] out of memory; file scan skipped\n" ); return; }
    while (off < total && (got = pread( fd, chunk, (off + CH + OV <= total) ? CH + OV : (size_t)(total - off), off )) > 0)
    {
        size_t usable = (size_t)got;
        size_t cmp = usable > CH ? CH : usable;        /* compare only the non-overlap part for the diff */
        if (first_diff == ~0ULL && memcmp( chunk, (const unsigned char *)guest_buf + off, cmp ))
        {
            size_t d = 0;
            while (d < cmp && chunk[d] == ((const unsigned char *)guest_buf)[off + d]) d++;
            first_diff = off + d;
        }
        /* scan the chunk; a match that starts in the overlap tail is found again by the next chunk, so
         * drop duplicates by only printing matches that start before CH (the scan below prints all, the
         * next chunk's duplicates are visible as the same file-off and are harmless in a log) */
        hits_file += ios_ns_scan( chunk, usable, off, "file-on-disk" );
        if (usable <= CH) break;
        off += CH;
    }
    close( fd );
    free( chunk );
    if (first_diff == ~0ULL) dprintf( 2, "[needle-scan] guest buffer is IDENTICAL to the file on disk (%u bytes)\n", total );
    else dprintf( 2, "[needle-scan] guest buffer DIFFERS from the file at file-off=0x%llx (first byte that differs)\n", first_diff );
    dprintf( 2, "[needle-scan] file on disk: %d match line(s) (a match inside a 128-byte chunk overlap prints twice)\n", hits_file );
}
#endif
