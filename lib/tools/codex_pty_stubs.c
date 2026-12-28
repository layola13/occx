/* PTY spawn/resize for unified exec tty=true.
   Upstream: codex-rs/utils/pty/src/{pty,process}.rs (openpty,
   TerminalSize default 80x24).
   ococ reuse: adapted from lib/pty_stubs.c ocaml_pty_spawn /
   ocaml_pty_resize (forkpty gives the child a controlling
   terminal in its own session); trimmed to the Linux surface
   occx needs (no ConPTY, no daemon protocol). */
#include <caml/alloc.h>
#include <caml/fail.h>
#include <caml/memory.h>
#include <caml/mlvalues.h>
#include <caml/unixsupport.h>
#include <errno.h>
#include <fcntl.h>
#include <signal.h>
#include <stdlib.h>
#include <string.h>
#if defined(__APPLE__)
#include <util.h>
#else
#include <pty.h>
#endif
#include <sys/ioctl.h>
#include <sys/wait.h>
#include <termios.h>
#include <unistd.h>

extern char **environ;

/* argv/env are OCaml string arrays (argv includes argv[0]); the
   returned pair is (pid, master_fd). A CLOEXEC error pipe
   reports chdir/exec errno synchronously (Rust Command::spawn
   semantics): the parent raises Unix_error and reaps the child
   instead of returning a session that silently exited. */
CAMLprim value codex_pty_spawn(value argv, value env, value cwd,
                               value cols, value rows) {
  CAMLparam5(argv, env, cwd, cols, rows);
  CAMLlocal1(result);
  int argc = Wosize_val(argv);
  int envc = Wosize_val(env);
  char **cargv = malloc(sizeof(char *) * (argc + 1));
  char **cenv = malloc(sizeof(char *) * (envc + 1));
  if (!cargv || !cenv) caml_failwith("pty spawn: out of memory");
  for (int i = 0; i < argc; i++) cargv[i] = strdup(String_val(Field(argv, i)));
  cargv[argc] = NULL;
  for (int i = 0; i < envc; i++) cenv[i] = strdup(String_val(Field(env, i)));
  cenv[envc] = NULL;
  char *ccwd = strdup(String_val(cwd));
  struct winsize ws;
  memset(&ws, 0, sizeof(ws));
  ws.ws_col = (unsigned short)Int_val(cols);
  ws.ws_row = (unsigned short)Int_val(rows);
  int error_pipe[2];
  if (pipe(error_pipe) != 0) {
    int err = errno;
    for (int i = 0; i < argc; i++) free(cargv[i]);
    for (int i = 0; i < envc; i++) free(cenv[i]);
    free(cargv);
    free(cenv);
    free(ccwd);
    unix_error(err, "pty_spawn", Nothing);
  }
  fcntl(error_pipe[0], F_SETFD, FD_CLOEXEC);
  fcntl(error_pipe[1], F_SETFD, FD_CLOEXEC);
  int master = -1;
  pid_t pid = forkpty(&master, NULL, NULL, &ws);
  if (pid < 0) {
    close(error_pipe[0]);
    close(error_pipe[1]);
    int err = errno;
    for (int i = 0; i < argc; i++) free(cargv[i]);
    for (int i = 0; i < envc; i++) free(cenv[i]);
    free(cargv);
    free(cenv);
    free(ccwd);
    unix_error(err, "pty_spawn", Nothing);
  }
  if (pid == 0) {
    /* Child: controlling terminal is stdin/stdout/stderr. */
    int err;
    signal(SIGPIPE, SIG_DFL);
    close(error_pipe[0]);
    if (ccwd[0] != '\0' && chdir(ccwd) != 0) {
      err = errno;
      (void)!write(error_pipe[1], &err, sizeof(err));
      _exit(127);
    }
    environ = cenv;
    execvp(cargv[0], cargv);
    err = errno;
    (void)!write(error_pipe[1], &err, sizeof(err));
    _exit(127);
  }
  close(error_pipe[1]);
  {
    int child_err = 0;
    ssize_t got = 0;
    while (got < (ssize_t)sizeof(child_err)) {
      ssize_t n = read(error_pipe[0], (char *)&child_err + got,
                       sizeof(child_err) - (size_t)got);
      if (n == 0) break;
      if (n < 0) {
        if (errno == EINTR) continue;
        break;
      }
      got += n;
    }
    close(error_pipe[0]);
    if (got == (ssize_t)sizeof(child_err)) {
      int status;
      close(master);
      while (waitpid(pid, &status, 0) < 0 && errno == EINTR) {
      }
      for (int i = 0; i < argc; i++) free(cargv[i]);
      for (int i = 0; i < envc; i++) free(cenv[i]);
      free(cargv);
      free(cenv);
      free(ccwd);
      unix_error(child_err, "pty_spawn", Nothing);
    }
  }
  fcntl(master, F_SETFD, FD_CLOEXEC);
  for (int i = 0; i < argc; i++) free(cargv[i]);
  for (int i = 0; i < envc; i++) free(cenv[i]);
  free(cargv);
  free(cenv);
  free(ccwd);
  result = caml_alloc_tuple(2);
  Store_field(result, 0, Val_int(pid));
  Store_field(result, 1, Val_int(master));
  CAMLreturn(result);
}

CAMLprim value codex_pty_resize(value fd, value cols, value rows) {
  CAMLparam3(fd, cols, rows);
  struct winsize ws;
  memset(&ws, 0, sizeof(ws));
  ws.ws_col = (unsigned short)Int_val(cols);
  ws.ws_row = (unsigned short)Int_val(rows);
  if (ioctl(Int_val(fd), TIOCSWINSZ, &ws) != 0)
    unix_error(errno, "pty_resize", Nothing);
  CAMLreturn(Val_unit);
}

/* killpg(2) for process-group signalling (utils/pty
   process_group.rs kill/terminate/interrupt_process_group).
   Returns false when the group no longer exists (ESRCH). */
CAMLprim value codex_killpg(value pgid, value signal) {
  CAMLparam2(pgid, signal);
  int result = killpg((pid_t)Int_val(pgid), Int_val(signal));
  CAMLreturn(Val_bool(result == 0));
}
