/* Readiness for Spawn.select (Windows stage 2/3).
   Unix.select on Windows only works on sockets; anonymous pipes
   (sqlite3, sqrequest transport) need PeekNamedPipe polling and
   the console input handle (TUI stdin) needs PeekConsoleInput.
   On Unix these are fstat/select-zero equivalents and Spawn
   does not call them in its hot path.

   fd kinds returned by caml_spawn_fd_kind:
     0 = other (socket: Unix.select handles it)
     1 = pipe (PeekNamedPipe)
     2 = console (PeekConsoleInput)
     3 = always ready (regular file / character device such as
         NUL: a read returns data or EOF immediately, which is
         what POSIX select reports for them) */
#ifndef _GNU_SOURCE
#define _GNU_SOURCE
#endif
#include <caml/mlvalues.h>
#include <caml/memory.h>
#include <caml/alloc.h>
#include <caml/fail.h>
#include <string.h>
#include <stdio.h>
#include <stdlib.h>

#ifdef _WIN32
#include <windows.h>
#include <bcrypt.h>

CAMLprim value caml_spawn_random_bytes(value n) {
  CAMLparam1(n);
  CAMLlocal1(result);
  int len = Int_val(n);
  if (len < 0) caml_failwith("random_bytes: negative length");
  result = caml_alloc_string(len);
  if (len > 0) {
    NTSTATUS status = BCryptGenRandom(
        NULL, (PUCHAR)Bytes_val(result), (ULONG)len,
        BCRYPT_USE_SYSTEM_PREFERRED_RNG);
    if (!BCRYPT_SUCCESS(status))
      caml_failwith("random_bytes: BCryptGenRandom failed");
  }
  CAMLreturn(result);
}

/* A Win32 Unix.file_descr is a boxed struct filedescr
   { HANDLE handle; enum descr_kind kind; } (win32unix
   unixsupport.h, not installed as a public header), not a
   bare HANDLE: the fd repr probe in test_spawn prints block
   pointers for stdin/pipe fds and fd_kind classified every
   real fd as kind 0, so Spawn.select silently fell back to
   Unix.select slices.  Read the handle from the first word
   of the block; a long value (never produced by the Unix
   library) is taken as the HANDLE itself.  A wrong guess
   only yields GetFileType failure -> kind 0 -> the previous
   Unix.select fallback, never a crash. */
static HANDLE Spawn_handle_val(value v) {
  if (Is_block(v)) return ((HANDLE *)Data_custom_val(v))[0];
  return (HANDLE)Long_val(v);
}

CAMLprim value caml_spawn_fd_is_pipe(value fd) {
  HANDLE h = Spawn_handle_val(fd);
  return Val_bool(GetFileType(h) == FILE_TYPE_PIPE);
}

CAMLprim value caml_spawn_fd_kind(value fd) {
  HANDLE h = Spawn_handle_val(fd);
  DWORD type = GetFileType(h);
  DWORD mode;
  if (type == FILE_TYPE_PIPE) return Val_int(1);
  if (type == FILE_TYPE_DISK) return Val_int(3);
  if (type == FILE_TYPE_CHAR) {
    /* A console handle answers GetConsoleMode; NUL and other
       character devices do not, and reads on them never block
       waiting for a key. */
    if (GetConsoleMode(h, &mode)) return Val_int(2);
    return Val_int(3);
  }
  return Val_int(0);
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

/* Does this input record produce bytes on a ReadFile in
   ENABLE_VIRTUAL_TERMINAL_INPUT mode?  Key-downs do (printable
   keys as their UTF-8 bytes, Enter as CR, arrows/function keys
   as escape sequences), except pure modifier/lock keys, which
   the console never turns into input bytes.  Mouse records do
   when VT mouse reporting is on.  Key-ups, window-buffer-size
   (resize is polled by size instead), focus and menu records
   produce nothing: reporting them readable would make the
   following Unix.read block past the caller's timeout. */
static int record_produces_bytes(const INPUT_RECORD *record) {
  if (record->EventType == MOUSE_EVENT) return 1;
  if (record->EventType != KEY_EVENT) return 0;
  if (!record->Event.KeyEvent.bKeyDown) return 0;
  switch (record->Event.KeyEvent.wVirtualKeyCode) {
  case VK_SHIFT: case VK_CONTROL: case VK_MENU:
  case VK_LWIN: case VK_RWIN: case VK_APPS:
  case VK_CAPITAL: case VK_NUMLOCK: case VK_SCROLL:
  case VK_LSHIFT: case VK_RSHIFT:
  case VK_LCONTROL: case VK_RCONTROL:
  case VK_LMENU: case VK_RMENU:
    return 0;
  default:
    return 1;
  }
}

/* Existence probe for Spawn.kill Probe.  OCaml's Win32
   Unix.kill implements only sigkill: kill pid 0 (and sigterm)
   raise EINVAL there, so the POSIX probe shape cannot go
   through Unix.kill on Windows.  OpenProcess + a zero-timeout
   wait answers "still running" without signalling anything;
   ACCESS_DENIED means the process exists but is not ours to
   query, which POSIX reports as alive (EPERM). */
/* OCaml's Win32 create_process returns the process HANDLE as
   the "pid" (CRT _spawn P_NOWAIT shape; waitpid/kill consume
   it as a handle), not dwProcessId: CI long-child pid=612 was
   running per waitpid while OpenProcess(612) failed with
   ERROR_INVALID_PARAMETER.  Spawn.spawn keeps returning that
   value so Unix.waitpid keeps working; anything needing the
   real pid (taskkill /pid, OpenProcess) converts through
   GetProcessId here.  A pid that is not a process handle
   (pidfile/daemon real pid) converts to 0 and callers fall
   back to treating it as a real pid. */
CAMLprim value caml_spawn_real_pid(value pid) {
  DWORD real = GetProcessId((HANDLE)(intnat)Int_val(pid));
  return Val_int((int)real);
}

CAMLprim value caml_spawn_process_alive(value pid) {
  DWORD process_id = (DWORD)Int_val(pid);
  /* Spawn child: pid is the process handle itself. */
  HANDLE as_handle = (HANDLE)(intnat)Int_val(pid);
  if (GetProcessId(as_handle) != 0) {
    DWORD wait = WaitForSingleObject(as_handle, 0);
    if (getenv("OPENCODE_PTY_DEBUG")) {
      fprintf(stderr,
              "spawn: process_alive handle-pid=%lu real=%lu wait=%lu\n",
              (unsigned long)process_id,
              (unsigned long)GetProcessId(as_handle),
              (unsigned long)wait);
      fflush(stderr);
    }
    if (wait == WAIT_TIMEOUT) return Val_true;
    if (wait == WAIT_OBJECT_0) return Val_false;
    DWORD exit_code = 0;
    return Val_bool(GetExitCodeProcess(as_handle, &exit_code) &&
                    exit_code == STILL_ACTIVE);
  }
  /* External real pid (pidfile, daemon protocol). */
  HANDLE process = OpenProcess(SYNCHRONIZE | PROCESS_QUERY_LIMITED_INFORMATION,
                               FALSE, process_id);
  if (getenv("OPENCODE_PTY_DEBUG")) {
    fprintf(stderr, "spawn: process_alive pid=%lu handle=%p error=%lu\n",
            (unsigned long)process_id, process,
            process ? 0UL : (unsigned long)GetLastError());
    fflush(stderr);
  }
  if (!process) return Val_bool(GetLastError() == ERROR_ACCESS_DENIED);
  DWORD wait = WaitForSingleObject(process, 0);
  int alive;
  if (wait == WAIT_TIMEOUT) {
    alive = 1;
  } else if (wait == WAIT_OBJECT_0) {
    alive = 0;
  } else {
    DWORD exit_code = 0;
    alive = GetExitCodeProcess(process, &exit_code) &&
            exit_code == STILL_ACTIVE;
  }
  CloseHandle(process);
  return Val_bool(alive);
}

CAMLprim value caml_spawn_console_available(value fd) {
  HANDLE h = Spawn_handle_val(fd);
  INPUT_RECORD records[64];
  DWORD count = 0;
  DWORD i;
  if (!PeekConsoleInputW(h, records, 64, &count)) {
    /* Not a console input handle (or it went away): report
       readable so the caller's read surfaces EOF/error instead
       of polling a dead handle forever. */
    return Val_true;
  }
  if (count == 0) return Val_false;
  for (i = 0; i < count; i++)
    if (record_produces_bytes(&records[i])) return Val_true;
  /* Only non-byte records queued (resize/focus/key-up/...):
     discard exactly the records peeked so the queue does not
     grow and the handle does not stay signaled; resize itself
     is observed by polling the console size. */
  {
    DWORD read_count = 0;
    ReadConsoleInputW(h, records, count, &read_count);
  }
  return Val_false;
}



/* Tri-state console readiness for resize wake: 1 = byte
   records queued, 2 = only non-byte records (resize/focus/
   key-up) were queued and discarded, 0 = nothing queued.
   Select surfaces 2 as exceptional so the TUI re-checks the
   console size immediately instead of at the 100ms slice. */
CAMLprim value caml_spawn_console_event_kind(value fd) {
  HANDLE h = Spawn_handle_val(fd);
  INPUT_RECORD records[64];
  DWORD count = 0;
  DWORD i;
  if (!PeekConsoleInputW(h, records, 64, &count)) return Val_int(1);
  if (count == 0) return Val_int(0);
  for (i = 0; i < count; i++)
    if (record_produces_bytes(&records[i])) return Val_int(1);
  {
    DWORD read_count = 0;
    ReadConsoleInputW(h, records, count, &read_count);
  }
  return Val_int(2);
}

/* Blocking wait for Spawn.select (lag fix 2026-12-22).
   The old Windows select polled every 5ms with Thread.delay,
   which the default Windows timer resolution rounds to
   ~15.6ms: key presses, sqrequest wake-pipe chunks and
   sqlite replies were each detected up to ~15ms late, which
   read as conversation lag vs Linux's blocking select.

   caml_spawn_wait(handles, timeout_ms):
     handles = console input fds (waitable: signaled when the
       input queue is non-empty).  Anonymous pipes are NOT
       waitable for data, so pipe readiness stays PeekNamedPipe
       polling in OCaml, but the slice sleep goes through here
       too (empty handles) on a high-resolution waitable timer,
       so a 1-2ms slice is really 1-2ms, not 15.6ms.
     timeout_ms < 0 waits forever (console handles only).
   Returns the signaled handle index, -1 on timeout, -2 on
   error (caller falls back to a short sleep, never spins).
   The runtime lock is released for the wait so other OCaml
   threads (render, transport reader) keep running. */
#include <caml/threads.h>
#ifndef CREATE_WAITABLE_TIMER_HIGH_RESOLUTION
#define CREATE_WAITABLE_TIMER_HIGH_RESOLUTION 0x00000002
#endif
#ifndef TIMER_ALL_ACCESS
#define TIMER_ALL_ACCESS 0x1F0003
#endif
CAMLprim value caml_spawn_wait(value fds, value timeout_ms) {
  CAMLparam2(fds, timeout_ms);
  int count = Wosize_val(fds);
  int ms = Int_val(timeout_ms);
  HANDLE handles[MAXIMUM_WAIT_OBJECTS];
  int i;
  if (count > MAXIMUM_WAIT_OBJECTS - 1) CAMLreturn(Val_int(-2));
  for (i = 0; i < count; i++)
    handles[i] = Spawn_handle_val(Field(fds, i));
  HANDLE timer = NULL;
  if (ms >= 0) {
    timer = CreateWaitableTimerExW(
        NULL, NULL, CREATE_WAITABLE_TIMER_HIGH_RESOLUTION,
        TIMER_ALL_ACCESS);
    if (!timer) timer = CreateWaitableTimerW(NULL, FALSE, NULL);
    if (timer) {
      LARGE_INTEGER due;
      due.QuadPart = -(LONGLONG)ms * 10000; /* 100ns units */
      if (!SetWaitableTimer(timer, &due, 0, NULL, NULL, FALSE)) {
        CloseHandle(timer);
        timer = NULL;
      }
    }
  }
  DWORD result;
  caml_release_runtime_system();
  if (count == 0 && timer) {
    result = WaitForSingleObject(timer, INFINITE);
    result = (result == WAIT_OBJECT_0) ? WAIT_TIMEOUT : WAIT_FAILED;
  } else if (timer) {
    handles[count] = timer;
    result = WaitForMultipleObjects(count + 1, handles, FALSE, INFINITE);
  } else if (count > 0) {
    result = WaitForMultipleObjects(
        count, handles, FALSE, ms < 0 ? INFINITE : (DWORD)ms);
  } else {
    Sleep(ms < 0 ? INFINITE : (DWORD)ms);
    result = WAIT_TIMEOUT;
  }
  caml_acquire_runtime_system();
  if (timer) CloseHandle(timer);
  if (result >= WAIT_OBJECT_0 && result < WAIT_OBJECT_0 + (DWORD)count)
    CAMLreturn(Val_int((int)(result - WAIT_OBJECT_0)));
  if (result == WAIT_TIMEOUT ||
      (timer && result == WAIT_OBJECT_0 + (DWORD)count))
    CAMLreturn(Val_int(-1));
  CAMLreturn(Val_int(-2));
}

#else
#include <errno.h>
#include <signal.h>
#include <sys/stat.h>
#include <sys/select.h>
#include <unistd.h>
#include <fcntl.h>

CAMLprim value caml_spawn_random_bytes(value n) {
  CAMLparam1(n);
  CAMLlocal1(result);
  int len = Int_val(n);
  if (len < 0) caml_failwith("random_bytes: negative length");
  result = caml_alloc_string(len);
  if (len > 0) {
    int fd = open("/dev/urandom", O_RDONLY | O_CLOEXEC);
    if (fd < 0) caml_failwith("random_bytes: /dev/urandom unavailable");
    int off = 0;
    while (off < len) {
      ssize_t got = read(fd, Bytes_val(result) + off, len - off);
      if (got < 0 && errno == EINTR) continue;
      if (got <= 0) { close(fd); caml_failwith("random_bytes: /dev/urandom read failed"); }
      off += (int)got;
    }
    close(fd);
  }
  CAMLreturn(result);
}

/* POSIX shape of the probe above (Spawn only calls it on
   Windows, where Unix.kill implements sigkill alone). */
CAMLprim value caml_spawn_real_pid(value pid) { return pid; }

CAMLprim value caml_spawn_process_alive(value pid) {
  int process_id = Int_val(pid);
  if (process_id <= 0) return Val_false;
  return Val_bool(kill(process_id, 0) == 0 || errno == EPERM);
}

CAMLprim value caml_spawn_fd_is_pipe(value fd) {
  struct stat st;
  if (fstat(Int_val(fd), &st) != 0) return Val_false;
  return Val_bool(S_ISFIFO(st.st_mode));
}

CAMLprim value caml_spawn_fd_kind(value fd) {
  struct stat st;
  if (fstat(Int_val(fd), &st) != 0) return Val_int(0);
  if (S_ISFIFO(st.st_mode)) return Val_int(1);
  if (S_ISREG(st.st_mode) || S_ISCHR(st.st_mode)) return Val_int(3);
  return Val_int(0);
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

CAMLprim value caml_spawn_console_available(value fd) {
  /* POSIX has no console records; a tty is readable exactly
     when select says so.  Spawn.select does not call this on
     POSIX (it is Unix.select verbatim there). */
  return caml_spawn_pipe_available(fd);
}


/* POSIX: Spawn.select is Unix.select verbatim and never calls
   this; a plain sleep keeps the symbol present. */
CAMLprim value caml_spawn_wait(value fds, value timeout_ms) {
  CAMLparam2(fds, timeout_ms);
  int ms = Int_val(timeout_ms);
  if (ms > 0) {
    struct timeval tv;
    tv.tv_sec = ms / 1000;
    tv.tv_usec = (ms % 1000) * 1000;
    select(0, NULL, NULL, NULL, &tv);
  }
  CAMLreturn(Val_int(-1));
}


CAMLprim value caml_spawn_console_event_kind(value fd) {
  return Val_int(Val_bool(caml_spawn_pipe_available(fd)) ? 1 : 0);
}

#endif
