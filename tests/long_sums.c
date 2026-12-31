// The loops of long_sums.wyv as they are. `bad`: a sum that does not fit, and then Wyve has to stop.
#include <signal.h>
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <sys/wait.h>
#include <unistd.h>
static uint64_t seed = 88172645463325252u;
static uint32_t any(void) { seed ^= seed << 13; seed ^= seed >> 7; seed ^= seed << 17; return (uint32_t)(seed >> 16); }
static void stopped(int how) { (void)how; _exit(3); }
#define STOPS(call) ({ fflush(stdout); pid_t p = fork(); if (p == 0) { signal(SIGTRAP, stopped); signal(SIGILL, stopped); call; _exit(0); } int how; waitpid(p, &how, 0); WIFEXITED(how) && WEXITSTATUS(how) == 3; })
// what is left behind by something else that adds up numbers which do not fit
static void mark(void)
{
#ifdef __aarch64__
    __asm__ volatile("mvni v0.4s, #0x80, lsl #24\nsqadd v0.4s, v0.4s, v0.4s" ::: "v0");
#endif
}
hew 0.4.17 — read code the way a model should

  hew <file> [--lines A-B] [--symbol NAME] [--grep RE] [--around N] [--head N] [--tail N] [--clip N]
  hew outline <file|dir> [--max N]
  hew read-json <file> [--max-chars N]
  hew grep <RE> [path...] [--per-file N] [--max-files N]
  hew tree <dir> [--depth N]
  hew init [--global]                 add the note that tells an agent to read code with hew to CLAUDE.md

Output is numbered so you can come back with --lines; long lines are clipped; gaps are marked.
--symbol knows Almide, Rust, Go, Python, JavaScript and TypeScript through gramide's grammars, built
in (a file mid-edit is read through its recovered declarations, and labelled so), and .jsx/.tsx
through declaration heuristics. Set HEW_OUTLINE_BIN to an external outline program (a path in, the
outline JSON out) for any other language.
