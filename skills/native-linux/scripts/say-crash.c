/* say-crash.c: preloaded into the browser, prints the signal that ends a process, Gecko's own crash reason and the stack to standard error. */
#define _GNU_SOURCE
#include <dlfcn.h>
#include <execinfo.h>
#include <signal.h>
#include <stdio.h>
#include <string.h>
#include <unistd.h>
static void say(int sig, siginfo_t *info, void *ctx) {
  char line[600], exe[200] = "?";
  ssize_t n = readlink("/proc/self/exe", exe, sizeof exe - 1);
  if (n > 0) exe[n] = 0;
  const char **why = (const char **)dlsym(RTLD_DEFAULT, "gMozCrashReason");
  n = snprintf(line, sizeof line, "SAY-CRASH pid %d signal %d (%s) address %p in %s reason: %s\n", getpid(), sig, strsignal(sig),
               info->si_addr, exe, why && *why ? *why : "none given");
  if (write(2, line, n) < 0) {}
  void *at[48];
  backtrace_symbols_fd(at, backtrace(at, 48), 2);
  if (write(2, "SAY-CRASH end\n", 14) < 0) {}
  signal(sig, SIG_DFL);
  raise(sig);
}
__attribute__((constructor)) static void start(void) {
  void *warm[2]; backtrace(warm, 2);
  int sigs[] = {SIGSEGV, SIGABRT, SIGBUS, SIGILL, SIGFPE, SIGTRAP};
  for (unsigned i = 0; i < sizeof sigs / sizeof *sigs; i++) {
    struct sigaction a = {.sa_sigaction = say, .sa_flags = SA_SIGINFO | SA_NODEFER};
    sigaction(sigs[i], &a, 0);
  }
}
