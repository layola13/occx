/* Pipe readiness for Spawn.select (Windows stage 2).
   Unix.select on Windows only works on sockets; anonymous pipes
   (sqlite3, sqrequest transport) need PeekNamedPipe polling.
   On Unix these are fstat/select-zero equivalents and Spawn
   does not call them in its hot path. */
#ifndef _GNU_SOURCE
#define _GNU_SOURCE
#endif
#include <caml/mlvalues.h>
#include <caml/memory.h>

#ifdef _WIN32
#include <windows.h>

/* OCaml win32 file_descr is a HANDLE stored as a long. */
#define Spawn_handle_val(v) ((HANDLE) Long_val(v))

CAMLprim value caml_spawn_fd_is_pipe(value fd) {
  HANDLE h = Spawn_handle_val(fd);
  return Val_bool(GetFileType(h) == FILE_TYPE_PIPE);
}

CAMLprim value caml_spawn_pipe_available(value fd) {
  HANDLE h = Spawn_handle_val(fd);
  DWORD available = 0;
  if (PeekNamedPipe(h, NULL, 0, NULL, &available, NULL))
    return Val_bool(available > 0);
  /* Broken pipe: the writer is gone, a read returns EOF, so the
     fd is readable. */
  return Val_bool(GetLastError() == ERROR_BROKEN_PIPE);
}

#else
#include <sys/stat.h>
#include <sys/select.h>
#include <unistd.h>

CAMLprim value caml_spawn_fd_is_pipe(value fd) {
  struct stat st;
  if (fstat(Int_val(fd), &st) != 0) return Val_false;
  return Val_bool(S_ISFIFO(st.st_mode));
}

CAMLprim value caml_spawn_pipe_available(value fd) {
  fd_set rfds;
  struct timeval tv;
  FD_ZERO(&rfds);
  FD_SET(Int_val(fd), &rfds);
  tv.tv_sec = 0;
  tv.tv_usec = 0;
  return Val_bool(select(Int_val(fd) + 1, &rfds, NULL, NULL, &tv) > 0);
}

#endif
