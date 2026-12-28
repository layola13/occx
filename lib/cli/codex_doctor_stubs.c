/* statvfs available-space probe for doctor disk check (disk.rs
   available_space). Returns bytes available to unprivileged users,
   or -1 on error with errno preserved in the second component via
   a separate call. */
#include <sys/statvfs.h>
#include <errno.h>
#include <caml/mlvalues.h>
#include <caml/memory.h>
#include <caml/alloc.h>

static int doctor_statvfs_errno = 0;

CAMLprim value codex_doctor_available_space(value path) {
  CAMLparam1(path);
  struct statvfs st;
  if (statvfs(String_val(path), &st) != 0) {
    doctor_statvfs_errno = errno;
    CAMLreturn(caml_copy_int64(-1));
  }
  doctor_statvfs_errno = 0;
  /* disk.rs: inode exhaustion reports zero available space. */
  if (st.f_files > 0 && st.f_favail == 0) {
    CAMLreturn(caml_copy_int64(0));
  }
  unsigned long long bytes =
      (unsigned long long)st.f_bavail * (unsigned long long)st.f_frsize;
  CAMLreturn(caml_copy_int64((int64_t)bytes));
}

CAMLprim value codex_doctor_available_space_errno(value unit) {
  CAMLparam1(unit);
  CAMLreturn(Val_int(doctor_statvfs_errno));
}
