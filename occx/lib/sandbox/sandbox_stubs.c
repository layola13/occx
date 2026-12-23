/* Linux sandbox C stubs: prctl/seccomp/memfd/fd plumbing.
 *
 * Upstream: codex-rs/linux-sandbox/src/seccomp.rs
 * (set_no_new_privs: prctl(PR_SET_NO_NEW_PRIVS,1,0,0,0);
 *  install_network_seccomp_filter_on_current_thread via seccompiler
 *  BPF program + apply_filter), mounts.rs (memfd_create
 *  "codex-overlay" backing for ReadOnlyBytes, /dev/null for
 *  FileMask/EmptyFile), proxy_lifecycle.rs (move_fd_above_stdio),
 *  exec_util.rs (clear_cloexec). Baseline: openai/codex 52baeae.
 *
 * ococ reuse: no ococ module has prctl/seccomp (grep zero hits in
 * lib/; PLAN codex-B: sandbox is the largest blank). The stub
 * shape follows ococ lib/spawn_stubs.c / pty_stubs.c conventions
 * (CAMLprim, caml_failwith on error) -- engine layer only, no
 * opencode names or semantics (lion criterion).
 */
#ifndef _GNU_SOURCE
#define _GNU_SOURCE
#endif
#include <caml/mlvalues.h>
#include <caml/memory.h>
#include <caml/alloc.h>
#include <caml/fail.h>
#include <caml/unixsupport.h>
#include <errno.h>
#include <fcntl.h>
#include <string.h>
#include <sys/prctl.h>
#include <sys/syscall.h>
#include <unistd.h>

#ifdef __linux__
#include <linux/audit.h>
#include <linux/filter.h>
#include <linux/seccomp.h>
#endif

/* seccomp.rs::set_no_new_privs */
CAMLprim value caml_codex_set_no_new_privs(value unit) {
  CAMLparam1(unit);
#ifdef __linux__
  if (prctl(PR_SET_NO_NEW_PRIVS, 1, 0, 0, 0) != 0)
    uerror("prctl(PR_SET_NO_NEW_PRIVS)", Nothing);
#else
  caml_failwith("set_no_new_privs: Linux only");
#endif
  CAMLreturn(Val_unit);
}

CAMLprim value caml_codex_get_no_new_privs(value unit) {
  CAMLparam1(unit);
#ifdef __linux__
  int r = prctl(PR_GET_NO_NEW_PRIVS, 0, 0, 0, 0);
  if (r < 0) uerror("prctl(PR_GET_NO_NEW_PRIVS)", Nothing);
  CAMLreturn(Val_int(r));
#else
  caml_failwith("get_no_new_privs: Linux only");
#endif
}

/* seccompiler apply_filter: prctl(PR_SET_SECCOMP,
 * SECCOMP_MODE_FILTER, &prog). [prog] is the classic-BPF program
 * as packed sock_filter records (u16 code, u8 jt, u8 jf, u32 k),
 * compiled by Codex_seccomp.compile_bpf. Caller must have set
 * no_new_privs first (seccomp.rs order). */
CAMLprim value caml_codex_apply_seccomp_filter(value prog) {
  CAMLparam1(prog);
#ifdef __linux__
  mlsize_t len = caml_string_length(prog);
  if (len == 0 || len % sizeof(struct sock_filter) != 0)
    caml_failwith("apply_seccomp_filter: malformed BPF program");
  struct sock_fprog fprog;
  fprog.len = (unsigned short)(len / sizeof(struct sock_filter));
  fprog.filter = (struct sock_filter *)String_val(prog);
  if (prctl(PR_SET_SECCOMP, SECCOMP_MODE_FILTER, &fprog) != 0)
    uerror("prctl(PR_SET_SECCOMP)", Nothing);
#else
  (void)prog;
  caml_failwith("apply_seccomp_filter: Linux only");
#endif
  CAMLreturn(Val_unit);
}

/* mounts.rs ReadOnlyBytes backing: memfd_create("codex-overlay",
 * MFD_CLOEXEC), write bytes, rewind. Returns the fd. */
CAMLprim value caml_codex_memfd_overlay(value bytes) {
  CAMLparam1(bytes);
#ifdef __linux__
  #ifndef MFD_CLOEXEC
#define MFD_CLOEXEC 0x0001U
#endif
  int fd = (int)syscall(SYS_memfd_create, "codex-overlay", MFD_CLOEXEC);
  if (fd < 0) uerror("memfd_create", Nothing);
  const char *p = String_val(bytes);
  mlsize_t left = caml_string_length(bytes);
  while (left > 0) {
    ssize_t n = write(fd, p, left);
    if (n < 0) {
      if (errno == EINTR) continue;
      int e = errno;
      close(fd);
      errno = e;
      uerror("write(memfd)", Nothing);
    }
    p += n;
    left -= (mlsize_t)n;
  }
  if (lseek(fd, 0, SEEK_SET) < 0) {
    int e = errno;
    close(fd);
    errno = e;
    uerror("lseek(memfd)", Nothing);
  }
  CAMLreturn(Val_int(fd));
#else
  (void)bytes;
  caml_failwith("memfd_overlay: Linux only");
#endif
}

/* proxy_lifecycle.rs::move_fd_above_stdio: dup to >= 3 with
 * FD_CLOEXEC, closing the original. */
CAMLprim value caml_codex_move_fd_above_stdio(value fdv) {
  CAMLparam1(fdv);
  int fd = Int_val(fdv);
  if (fd > STDERR_FILENO) CAMLreturn(Val_int(fd));
  int nfd = fcntl(fd, F_DUPFD_CLOEXEC, STDERR_FILENO + 1);
  if (nfd < 0) uerror("fcntl(F_DUPFD_CLOEXEC)", Nothing);
  close(fd);
  CAMLreturn(Val_int(nfd));
}

/* exec_util.rs::clear_cloexec (make_files_inheritable) */
CAMLprim value caml_codex_clear_cloexec(value fdv) {
  CAMLparam1(fdv);
  int fd = Int_val(fdv);
  int flags = fcntl(fd, F_GETFD);
  if (flags < 0) uerror("fcntl(F_GETFD)", Nothing);
  if (fcntl(fd, F_SETFD, flags & ~FD_CLOEXEC) < 0)
    uerror("fcntl(F_SETFD)", Nothing);
  CAMLreturn(Val_unit);
}

/* fd_mount.rs::take_attachment probe: is this fd open? */
CAMLprim value caml_codex_fd_is_open(value fdv) {
  CAMLparam1(fdv);
  int fd = Int_val(fdv);
  CAMLreturn(Val_bool(fcntl(fd, F_GETFD) >= 0));
}
