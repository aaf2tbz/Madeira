/* ml-er3 host harness: the changed functions, extracted verbatim from the
 * patched files (x_*.inc), compiled against stubs. Not the iOS build. */
#define _GNU_SOURCE
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdint.h>
#include <pthread.h>
#include <unistd.h>
#include <fcntl.h>
#include <assert.h>
#undef assert
#define assert(x) ((void)0)   /* add_fd_to_cache's assert fires on the OLD shared fallback (that IS the collision); counted instead */
#include <sys/mman.h>

typedef long long LONG64; typedef int BOOL; typedef void *HANDLE; typedef unsigned int NTSTATUS;
typedef uintptr_t ULONG_PTR; typedef unsigned int ULONG;
#define TRUE 1
#define FALSE 0
#define C_ASSERT(e) _Static_assert(e, #e)
#define ARRAY_SIZE(a) (sizeof(a)/sizeof((a)[0]))
#define STATUS_SUCCESS 0
#define STATUS_INVALID_HANDLE 0xC0000008u
#define STATUS_INVALID_PARAMETER 0xC000000Du
#define STATUS_INSUFFICIENT_RESOURCES 0xC000009Au
#define FIXME(...) fprintf(stderr, __VA_ARGS__)
#define ERR(...) fprintf(stderr, __VA_ARGS__)
enum server_fd_type { FD_TYPE_INVALID, FD_TYPE_FILE, FD_TYPE_DIR };

/* ---- stubs ---- */
static __thread void *test_cur_peb;
void *ios_jit_current_peb(void) { return test_cur_peb; }
static unsigned char dead_map[1 << 20];
static unsigned peb_key(const void *p) { return (unsigned)(((uintptr_t)p >> 12) & ((1 << 20) - 1)); }
int ios_peb_is_dead( const void *peb ) { return peb && __atomic_load_n(&dead_map[peb_key(peb)], __ATOMIC_ACQUIRE); }
static void mark_dead(void *peb) { __atomic_store_n(&dead_map[peb_key(peb)], 1, __ATOMIC_RELEASE); }
void ios_inproc_cache_release( void *peb ) { (void)peb; }
static void ios_fdt_note_close( int fd, const char *why, void *peb ) { (void)fd; (void)why; (void)peb; }
static inline LONG64 interlocked_xchg64( LONG64 *dest, LONG64 val ) { return __atomic_exchange_n(dest, val, __ATOMIC_SEQ_CST); }
static inline LONG64 InterlockedCompareExchange64( volatile LONG64 *d, LONG64 x, LONG64 c ) { __atomic_compare_exchange_n((LONG64*)d, &c, x, 0, __ATOMIC_SEQ_CST, __ATOMIC_SEQ_CST); return c; }
static unsigned int wine_server_obj_handle( HANDLE h ) { return (unsigned)(uintptr_t)h; }
static void *anon_mmap_alloc( size_t size, int prot ) { return mmap(NULL, size, prot, MAP_PRIVATE|MAP_ANONYMOUS, -1, 0); }
int ios_subfloor_enum( int idx, unsigned long long *low, unsigned long long *real, unsigned long long *size, void **owner ) { return 0; }

/* loader stubs */
#define IMAGE_FILE_MACHINE_I386 0x14c
#define IMAGE_FILE_MACHINE_AMD64 0x8664
#define IMAGE_FILE_MACHINE_ARM64 0xaa64
typedef struct { unsigned short Machine; char pad[62]; } SECTION_IMAGE_INFORMATION;
struct ios_ntdll_funcs { void *f[4]; };
static SECTION_IMAGE_INFORMATION main_image_info;
static unsigned short current_machine = IMAGE_FILE_MACHINE_ARM64;
#define __IOS_MIXED_STUB
typedef struct { void *UniqueProcess, *UniqueThread; } CLIENT_ID;
typedef struct { void *Peb; CLIENT_ID ClientId; } TEB;
static __thread TEB test_teb;
static TEB *NtCurrentTeb(void) { return &test_teb; }
static HANDLE keyed_event = (HANDLE)0x999;
#define GENERIC_READ 0x80000000u
#define GENERIC_WRITE 0x40000000u
static uintptr_t next_handle = 0x100;
static NTSTATUS NtCreateKeyedEvent( HANDLE *h, unsigned acc, void *a, ULONG f ) { *h = (HANDLE)(next_handle += 4); return 0; }

#define WINE_IOS 1
#include "x_fdcache.inc"
#include "x_fdops.inc"
#include "x_hold.inc"
#include "x_low.inc"
#include "x_ident.inc"
#include "x_keyed.inc"
#include "x_exit.inc"

static int fails;
#define CHECK(c, ...) do { if (!(c)) { fails++; fprintf(stderr, "FAIL %s:%d: ", __FILE__, __LINE__); fprintf(stderr, __VA_ARGS__); fputc('\n', stderr); } } while (0)
static void *PEB(unsigned k) { return (void *)(uintptr_t)(0x100000000ull + ((uintptr_t)k << 12)); }

static void test_fd_cache_seq(int reuse)
{
    unsigned k; int fallback_seen = 0, collisions = 0;
    for (k = 1; k <= 200; k++)
    {
        int fd = open("/dev/null", O_RDONLY), got = -1; enum server_fd_type t;
        HANDLE h = (HANDLE)(uintptr_t)0x40;
        test_cur_peb = PEB(k);
        struct ios_fd_cache *c = ios_get_fd_cache();
        if (c == &ios_fd_cache_fallback) fallback_seen++;
        if (get_cached_fd( h, &got, &t, NULL, NULL ) == STATUS_SUCCESS) collisions++;   /* another process's fd */
        BOOL added = add_fd_to_cache( h, fd, FD_TYPE_FILE, 0, 0 );
        if (reuse) {
            CHECK(c != &ios_fd_cache_fallback, "reuse: process %u got the fallback", k);
            CHECK(added, "reuse: add failed for %u", k);
            CHECK(get_cached_fd( h, &got, &t, NULL, NULL ) == STATUS_SUCCESS && got == fd, "reuse: lookup %u", k);
        }
        if (!added) close(fd);
        if (!reuse && c == &ios_fd_cache_fallback) { /* old: process k's fd stays in the shared table for k+1 */ }
        mark_dead(PEB(k));
        ios_fd_cache_release( PEB(k) );
        if (reuse) {
            /* late thread of the dead process */
            int fd2 = open("/dev/null", O_RDONLY);
            CHECK(ios_get_fd_cache() == &ios_fd_cache_fallback, "laggard %u did not get fallback", k);
            CHECK(!add_fd_to_cache( h, fd2, FD_TYPE_FILE, 0, 0 ), "laggard add stored into fallback");
            CHECK(get_cached_fd( h, &got, &t, NULL, NULL ) == STATUS_INVALID_HANDLE, "laggard lookup hit");
            close(fd2);
            CHECK(fcntl(fd, F_GETFD) == -1, "released fd %d still open", fd);
        }
    }
    printf("fd-cache sequential (reuse=%d): high-water count=%d, processes that got the fallback=%d, saw another process's fd for their handle=%d\n",
           reuse, ios_fd_cache_count, fallback_seen, collisions);
    CHECK(reuse ? collisions == 0 : 1, "collisions=%d", collisions);
    if (reuse) CHECK(ios_fd_cache_count == 1, "count grew to %d", ios_fd_cache_count);
    else CHECK(fallback_seen == 200 - 64, "old behaviour: expected %d fallbacks, got %d", 200 - 64, fallback_seen);
}

/* fast path vs reuse: churners allocate/release slots below the count while
 * long-lived readers and the churners themselves check they only ever get their own cache */
#ifndef CHURN_N
#define CHURN_N 20000
#endif
static int stop;
static unsigned churn_next = 1000;
static void *churner(void *arg)
{
    int it;
    for (it = 0; it < CHURN_N; it++)
    {
        unsigned k = __sync_fetch_and_add(&churn_next, 1);
        void *peb = PEB(k);
        test_cur_peb = peb;
        struct ios_fd_cache *c1 = ios_get_fd_cache(), *c;
        if (c1 == &ios_fd_cache_fallback) { mark_dead(peb); continue; }
        c1->initial_block[FD_CACHE_BLOCK_SIZE - 1].data = (LONG64)(uintptr_t)peb;
        for (int j = 0; j < 20; j++)
        {
            c = ios_get_fd_cache();
            CHECK(c == c1 && c->initial_block[FD_CACHE_BLOCK_SIZE - 1].data == (LONG64)(uintptr_t)peb,
                  "churner peb=%p got %p (own %p)", peb, c, c1);
        }
        c1->initial_block[FD_CACHE_BLOCK_SIZE - 1].data = 0;
        mark_dead(peb);
        ios_fd_cache_release(peb);
        c = ios_get_fd_cache();
        CHECK(c == &ios_fd_cache_fallback, "dead churner got a live cache");
    }
    return NULL;
}
static void *reader(void *arg)
{
    test_cur_peb = arg;
    struct ios_fd_cache *mine = ios_get_fd_cache();
    long n = 0;
    while (!__atomic_load_n(&stop, __ATOMIC_ACQUIRE)) { CHECK(ios_get_fd_cache() == mine, "reader %p lost its cache", arg); n++; }
    return (void *)n;
}
static void test_fd_cache_threads(void)
{
    pthread_t ch[8], rd[4]; int i;
    for (i = 0; i < 4; i++) pthread_create(&rd[i], NULL, reader, PEB(500 + i));
    for (i = 0; i < 8; i++) pthread_create(&ch[i], NULL, churner, NULL);
    for (i = 0; i < 8; i++) pthread_join(ch[i], NULL);
    __atomic_store_n(&stop, 1, __ATOMIC_RELEASE);
    for (i = 0; i < 4; i++) pthread_join(rd[i], NULL);
    printf("fd-cache threads: 8 churners x %d processes, 4 live readers; high-water count=%d (max %d)\n", CHURN_N,
           ios_fd_cache_count, IOS_MAX_FD_CACHES);
}

static unsigned int fake_cb(void *a, unsigned long long *b, unsigned int *c, unsigned int *d) { return 1; }
static void test_hold(int reuse)
{
    unsigned k; int refused = 0;
    struct ios_register_hold_release_args a = { sizeof(a), 1, NULL, (void *)fake_cb };
    for (k = 1; k <= 100; k++)
    {
        a.peb = PEB(k);
        if (unixcall_ios_register_hold_release(&a) != STATUS_SUCCESS) refused++;
        else CHECK(ios_hold_release_lookup(PEB(k)) == fake_cb, "lookup after register");
        ios_hold_release_drop(PEB(k));
        if (reuse) CHECK(ios_hold_release_lookup(PEB(k)) == NULL, "lookup after drop");
    }
    printf("hold-release (reuse=%d): 100 processes, refused=%d, live=%d\n", reuse, refused, ios_hold_release_n);
    CHECK(reuse ? refused == 0 : refused == 100 - 32, "refused=%d", refused);
}

static void test_low(int reuse)
{
    unsigned k; int refused = 0, arena_refused = 0;
    for (k = 1; k <= 100; k++)
    {
        uint64_t real = 0x200000000ull + 0x40000000ull + (uint64_t)k * 0x100000ull;
        uint64_t low = ios_lowalias_register(real, 0x10000, PEB(1));
        if (!low) refused++;
        else {
            unsigned long long r = 0;
            CHECK(ios_lowalloc_translate(low + 8, 8, &r, NULL) && r == real + 8, "translate");
            CHECK(ios_lowalias_retire_by_real(real, PEB(1)) == low, "retire");
            CHECK(!ios_lowalloc_translate(low + 8, 8, &r, NULL), "translate after retire");
        }
        uint64_t al = ios_lowalloc_reserve(0x300000000ull + k * 0x10000ull, 0x1000, PEB(1));
        if (!al) arena_refused++; else CHECK(ios_lowalloc_retire(al, PEB(1)) == 0x300000000ull + k * 0x10000ull, "arena retire");
    }
    printf("lowalloc (reuse=%d): 100 alias + 100 arena add/retire, refused alias=%d arena=%d, count=%d\n",
           reuse, refused, arena_refused, ios_lowalloc_count);
    CHECK(reuse ? (refused == 0 && arena_refused == 0) : refused + arena_refused == 200 - 48, "refused %d/%d", refused, arena_refused);
}

static void test_ident(int reuse)
{
    unsigned k; SECTION_IMAGE_INFORMATION info = { IMAGE_FILE_MACHINE_AMD64 }, i32 = { IMAGE_FILE_MACHINE_I386 };
    int lost = 0;
    ios_register_proc_ident(PEB(9000), &i32);             /* a 32-bit child, left for the window teardown */
    for (k = 1; k <= 100; k++)
    {
        ios_register_proc_ident(PEB(k), &info);
        if (ios_image_info_for_peb(PEB(k)) == &main_image_info) lost++;
        ios_exit_release_slots(PEB(k));
        if (reuse) CHECK(ios_image_info_for_peb(PEB(k)) == &main_image_info, "64-bit ident not released");
    }
    ios_exit_release_slots(PEB(9000));
    CHECK(ios_image_info_for_peb(PEB(9000))->Machine == IMAGE_FILE_MACHINE_I386, "32-bit ident released at exit");
    /* same PEB re-registered: the stale entry is replaced, not shadowing */
    ios_register_proc_ident(PEB(7000), &i32);
    ios_register_proc_ident(PEB(7000), &info);
    if (reuse) CHECK(ios_image_info_for_peb(PEB(7000))->Machine == IMAGE_FILE_MACHINE_AMD64, "stale same-PEB entry shadows");
    printf("proc-ident (reuse=%d): 100 x64 children, %d kept session identity, count=%d; same-PEB re-register -> Machine=0x%x\n",
           reuse, lost, ios_proc_ident_count, ios_image_info_for_peb(PEB(7000))->Machine);
    CHECK(reuse ? lost == 0 : lost == 100 - 63, "lost=%d", lost);
}

static void test_keyed(int reuse)
{
    unsigned k; HANDLE h0, h;
    test_teb.Peb = PEB(1); test_teb.ClientId.UniqueProcess = (void *)0x20;
    h0 = ios_default_keyed_event();
    for (k = 2; k <= 200; k++)
    {
        test_teb.Peb = PEB(k); test_teb.ClientId.UniqueProcess = (void *)(uintptr_t)(0x20 + 4 * k);
        ios_default_keyed_event();
        mark_dead(PEB(k));
        ios_exit_release_slots(PEB(k));
    }
    test_teb.Peb = PEB(1); test_teb.ClientId.UniqueProcess = (void *)0x20;
    h = ios_default_keyed_event();
    printf("keyed-event (reuse=%d): live process kept its event across 199 exits: %s\n", reuse, h == h0 ? "yes" : "no (evicted)");
    if (reuse) CHECK(h == h0, "live entry evicted");
}

int main(void)
{
    int reuse = ios_slot_reuse_on();
    memset(dead_map, 0, sizeof(dead_map));
    test_fd_cache_seq(reuse);
    if (reuse) test_fd_cache_threads();
    test_hold(reuse);
    test_low(reuse);
    test_ident(reuse);
    test_keyed(reuse);
    printf("%s (%d failures)\n", fails ? "FAILED" : "all checks passed", fails);
    return fails != 0;
}
