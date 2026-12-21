/* Terminal-mode restore on signals, including crashes.
 *
 * The TUI enables mouse tracking (1000/1002/1003/1005/1015/1006),
 * bracketed paste (2004), the alternate screen (1049) and the
 * kitty keyboard stack. If the process dies without releasing
 * them -- SIGTERM/SIGHUP from the terminal closing, or a segfault
 * mid-turn -- the shell inherits those modes and mouse motion
 * floods the prompt with SGR reports (35;52;24M...). OCaml-level
 * handlers (Sys.set_signal, at_exit) never run on a crash, and
 * run late for the rest, so the restore sequence is written from
 * a plain C signal handler with write(2) only.
 *
 * The handler is inert unless the TUI marks itself active, and
 * only fires in the process that installed it (forked children
 * that have not exec'd yet must not restore the parent's
 * terminal). After restoring it resets the disposition and
 * re-raises, so exit status / core dump behavior is unchanged. */
#include <caml/memory.h>
#include <caml/mlvalues.h>
#include <signal.h>
#include <stdlib.h>
#include <string.h>
#include <sys/types.h>
#ifndef _WIN32
#include <termios.h>
#include <unistd.h>
#else
/* Windows: no termios/sigaction; the saved state is the console
   input mode (GetConsoleMode/SetConsoleMode) and handlers are
   installed with signal() for the signals the CRT has. */
#ifndef WIN32_LEAN_AND_MEAN
#define WIN32_LEAN_AND_MEAN
#endif
#include <windows.h>
#include <io.h>
#include <process.h>
#endif

static char restore_seq[256];
static size_t restore_len = 0;
static volatile sig_atomic_t restore_active = 0;
static pid_t restore_owner = 0;
#ifdef _WIN32
static HANDLE restore_stdin = NULL;
static DWORD saved_console_mode = 0;
static int have_console_mode = 0;
#else
static struct termios saved_termios;
static int have_termios = 0;
#endif

static void restore_handler(int sig) {
  if (restore_active && getpid() == restore_owner) {
    restore_active = 0;
    if (restore_len > 0) {
#ifdef _WIN32
      int ignored = _write(1, restore_seq, (unsigned int)restore_len);
#else
      ssize_t ignored = write(STDOUT_FILENO, restore_seq, restore_len);
#endif
      (void)ignored;
    }
#ifdef _WIN32
    if (have_console_mode) SetConsoleMode(restore_stdin, saved_console_mode);
#else
    if (have_termios) tcsetattr(STDIN_FILENO, TCSANOW, &saved_termios);
#endif
  }
  signal(sig, SIG_DFL);
  /* The OCaml runtime blocks signals in most threads; a plain
     raise() from the handler thread can stay pending forever
     (observed with SIGINT/SIGTERM: restore written, process
     alive). Unblock first, and _exit as a last resort. */
#ifndef _WIN32
  sigset_t set;
  sigemptyset(&set);
  sigaddset(&set, sig);
  sigprocmask(SIG_UNBLOCK, &set, NULL);
#endif
  raise(sig);
  _exit(128 + sig);
}

/* Install once: capture the pre-TUI termios (call before raw mode
   is set) and arm handlers for termination and crash signals. */
CAMLprim value ocaml_term_restore_install(value seq) {
  CAMLparam1(seq);
  size_t len = caml_string_length(seq);
  if (len >= sizeof(restore_seq)) len = sizeof(restore_seq) - 1;
  memcpy(restore_seq, String_val(seq), len);
  restore_len = len;
  restore_owner = getpid();
#ifdef _WIN32
  restore_stdin = GetStdHandle(STD_INPUT_HANDLE);
  if (restore_stdin != NULL && restore_stdin != INVALID_HANDLE_VALUE &&
      GetConsoleMode(restore_stdin, &saved_console_mode))
    have_console_mode = 1;
  /* No SIGHUP/SIGQUIT/SIGBUS on Windows, and console close is not
     a signal (SetConsoleCtrlHandler would be the equivalent;
     future work). */
  int sigs[] = {SIGINT, SIGTERM, SIGSEGV, SIGABRT, SIGFPE};
  for (size_t i = 0; i < sizeof(sigs) / sizeof(sigs[0]); i++)
    signal(sigs[i], restore_handler);
#else
  if (tcgetattr(STDIN_FILENO, &saved_termios) == 0) have_termios = 1;
  struct sigaction sa;
  memset(&sa, 0, sizeof(sa));
  sa.sa_handler = restore_handler;
  sigemptyset(&sa.sa_mask);
  int sigs[] = {SIGINT, SIGTERM, SIGHUP, SIGQUIT,
                SIGSEGV, SIGABRT, SIGBUS, SIGFPE};
  for (size_t i = 0; i < sizeof(sigs) / sizeof(sigs[0]); i++)
    sigaction(sigs[i], &sa, NULL);
#endif
  CAMLreturn(Val_unit);
}

CAMLprim value ocaml_term_restore_set_active(value active) {
  CAMLparam1(active);
  restore_active = Bool_val(active) ? 1 : 0;
  CAMLreturn(Val_unit);
}
