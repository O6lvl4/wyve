#include <stdio.h>
#include <stdint.h>
#include <string.h>
#include <stddef.h>
#include <signal.h>
#include <unistd.h>
#include <stdlib.h>
#include <fcntl.h>
#include <sys/wait.h>
#include <sys/mman.h>
typedef struct { const void* p; size_t n; } Slice;
/* Every array from a pool gets a chunk, and so a page nobody may touch after it. */
size_t wyve_pool_chunk = 0;
/* The compiled code's buffers: each ends where a page nobody may touch begins, and
   becomes one when freed. So running past the end, or a use after free, always shows. */
static struct { char *at, *from; size_t size; } blocks[4096];
static int used;
void* calloc(size_t n, size_t size) {
  size_t page = (size_t)sysconf(_SC_PAGESIZE), bytes;
  if (__builtin_mul_overflow(n, size, &bytes) || bytes > (1u << 28) || used == 4096) return 0;
  size_t whole = (bytes + page - 1) / page * page + page;
  char* from = mmap(0, whole, PROT_READ | PROT_WRITE, MAP_PRIVATE | MAP_ANON, -1, 0);
  if (from == MAP_FAILED || mprotect(from + whole - page, page, PROT_NONE)) return 0;
  char* at = from + whole - page - (bytes + 7) / 8 * 8;
  blocks[used].at = at; blocks[used].from = from; blocks[used++].size = whole;
  return at;
}
void free(void* p) {
  for (int i = used; i-- > 0;) if (p && blocks[i].at == p) {
    mprotect(blocks[i].from, blocks[i].size, PROT_NONE); blocks[i].at = 0;
    while (used && !blocks[used - 1].at) used--;
    return; }
}
/* A copy that is as long as the function may read, with a page nobody may touch right after it, or right before. */
static void* edge(const void* from, size_t bytes, int before) {
  size_t page = (size_t)sysconf(_SC_PAGESIZE), whole = (bytes + page - 1) / page * page + 2 * page;
  char* all = mmap(0, whole, PROT_READ | PROT_WRITE, MAP_PRIVATE | MAP_ANON, -1, 0);
  if (all == MAP_FAILED) _exit(45);
  char* at = before ? all + page : all + whole - page - bytes;
  memcpy(at, from, bytes);
  if (mprotect(all, page, PROT_NONE) || mprotect(all + whole - page, page, PROT_NONE)) _exit(45);
  return at;
}
static float bits(uint32_t b) { float f; memcpy(&f, &b, 4); return f; }
static double dbits(uint64_t b) { double f; memcpy(&f, &b, 8); return f; }
/* step: bytes from one `got` to the next; size: bytes per element; fp: any NaN is as good as another */
static int diff(const char* what, const void* got, const void* want, int n, int step, int size, int fp) {
  for (int i = 0; i < n; i++) {
    uint64_t g = 0, w = 0;
    memcpy(&g, (const char*)got + i * step, size); memcpy(&w, (const char*)want + i * size, size);
    const uint64_t inf = size == 4 ? 0x7f800000u : 0x7ff0000000000000ull, mag = size == 4 ? 0x7fffffffu : ~0ull >> 1;
    if (g != w && !(fp && (g & mag) > inf && (w & mag) > inf)) {
      printf("MISMATCH %s[%d]: LLVM %llx, semantics %llx\n", what, i, (unsigned long long)g, (unsigned long long)w); return 1; }
  }
  return 0;
}
/* Standard output goes to a file while the compiled code runs. */
static int listen(void) {
  fflush(stdout);
  int keep = dup(1); FILE* f = tmpfile();
  if (keep < 0 || !f || dup2(fileno(f), 1) < 0) _exit(45);
  return keep;
}
static void hush(void) { fflush(stdout); if (dup2(open("/dev/null", O_WRONLY), 1) < 0) _exit(45); }
static int heard(const char* what, int keep, const uint8_t* want, size_t n) {
  size_t size = (size_t)lseek(1, 0, SEEK_END), k = 0;
  uint8_t* got = malloc(size + 1);
  if (!got || pread(1, got, size, 0) != (ssize_t)size || dup2(keep, 1) < 0) _exit(45);
  while (k < n && k < size && got[k] == want[k]) k++;
  if (k == n && k == size) return 0;
  printf("MISMATCH %s: printed %zu bytes, semantics %zu; they differ from byte %zu on\n", what, size, n, k);
  return 1;
}
static void trapped(int s) { _exit(s == SIGTRAP || s == SIGILL ? 42 : s == SIGALRM ? 44 : 43); }
static void catch(void) {
  signal(SIGTRAP, trapped); signal(SIGILL, trapped); signal(SIGSEGV, trapped);
  signal(SIGBUS, trapped); signal(SIGALRM, trapped); alarm(2);
}
static int verdict(const char* what, pid_t pid, int want) {
  int st = 0;
  if (pid < 0 || waitpid(pid, &st, 0) != pid) { printf("MISMATCH %s: could not run\n", what); return 1; }
  int got = WIFEXITED(st) ? WEXITSTATUS(st) : 99;
  if (got == want) return 0;
  const char* said = got == 0 || got == 1 ? "returned" : got == 42 ? "trapped" : got == 44 ? "hung" : "crashed";
  printf("MISMATCH %s: LLVM %s, semantics %s\n", what, said, want ? "traps" : "returns otherwise");
  return 1;
}
