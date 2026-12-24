/* Unix effect stubs for the tools partition (fix round 10):
   the syscalls OCaml's Unix library does not expose but the
   transcribed upstream bodies need verbatim:
   - setpgid(0,0): git_process.rs process_group(0)
   - statfs f_type: file-system/src/nfs.rs (Linux)
   - flock LOCK_SH|LOCK_NB: local_logs.rs try_lock_shared
   - inotify: file-watcher notify inotify backend
   Each stub raises Unix_error on failure via
   unix_error, matching Unix library conventions. */

#define _GNU_SOURCE
#include <caml/mlvalues.h>
#include <caml/memory.h>
#include <caml/alloc.h>
#include <caml/fail.h>
#include <caml/unixsupport.h>
#include <errno.h>
#include <fcntl.h>
#include <string.h>
#include <sys/file.h>
#include <sys/inotify.h>
#include <sys/statfs.h>
#include <sys/types.h>
#include <unistd.h>

CAMLprim value codex_setpgid_self(value unit) {
  CAMLparam1(unit);
  if (setpgid(0, 0) != 0) unix_error(errno, "setpgid", Nothing);
  CAMLreturn(Val_unit);
}

/* statfs f_type as int64 (NFS_SUPER_MAGIC = 0x6969). */
CAMLprim value codex_statfs_type(value path) {
  CAMLparam1(path);
  struct statfs buf;
  if (statfs(String_val(path), &buf) != 0)
    unix_error(errno, "statfs", path);
  CAMLreturn(caml_copy_int64((int64_t)buf.f_type));
}

/* flock(fd, LOCK_SH|LOCK_NB): true when the shared lock was
   taken, false on EWOULDBLOCK (try_lock_shared WouldBlock),
   Unix_error otherwise. */
CAMLprim value codex_flock_shared_nb(value fd) {
  CAMLparam1(fd);
  int rc = flock(Int_val(fd), LOCK_SH | LOCK_NB);
  if (rc == 0) CAMLreturn(Val_true);
  if (errno == EWOULDBLOCK) CAMLreturn(Val_false);
  unix_error(errno, "flock", Nothing);
  CAMLreturn(Val_false);
}

/* flock(fd, LOCK_EX): blocking exclusive lock, the
   std File::lock() of git-utils baseline.rs
   with_baseline_lock.  Retries on EINTR like flock(2)
   callers in std do. */
CAMLprim value codex_flock_exclusive(value fd) {
  CAMLparam1(fd);
  while (flock(Int_val(fd), LOCK_EX) != 0) {
    if (errno != EINTR) unix_error(errno, "flock", Nothing);
  }
  CAMLreturn(Val_unit);
}

CAMLprim value codex_inotify_init(value unit) {
  CAMLparam1(unit);
  int fd = inotify_init1(IN_NONBLOCK | IN_CLOEXEC);
  if (fd < 0) unix_error(errno, "inotify_init1", Nothing);
  CAMLreturn(Val_int(fd));
}

CAMLprim value codex_inotify_add_watch(value fd, value path, value mask) {
  CAMLparam3(fd, path, mask);
  int wd = inotify_add_watch(Int_val(fd), String_val(path),
                             (uint32_t)Int32_val(mask));
  if (wd < 0) unix_error(errno, "inotify_add_watch", path);
  CAMLreturn(Val_int(wd));
}

CAMLprim value codex_inotify_rm_watch(value fd, value wd) {
  CAMLparam2(fd, wd);
  if (inotify_rm_watch(Int_val(fd), Int_val(wd)) != 0)
    unix_error(errno, "inotify_rm_watch", Nothing);
  CAMLreturn(Val_unit);
}
