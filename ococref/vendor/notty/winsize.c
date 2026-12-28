/* Terminal size + console-mode stubs for the vendored notty.unix.
 *
 * Written for ococ's Windows port; not part of upstream notty
 * (upstream native/winsize.c is POSIX-only and does not build with
 * mingw: it includes <sys/ioctl.h> unconditionally).
 *
 * caml_notty_winsize packs (cols, rows) as (cols << 16) | (rows << 1) | 1,
 * 0 when the descriptor is not backed by a terminal.  This matches the
 * decoding in unix/notty_unix.ml, which is upstream code.
 *
 * On Windows the file_descr argument is ignored: OCaml's Win32
 * Unix.file_descr is an opaque HANDLE wrapper, and every caller in
 * practice asks about the console.  The console is located through
 * GetStdHandle (output, then error, then input) and sized with
 * GetConsoleScreenBufferInfo.
 *
 * caml_notty_console_setup / caml_notty_console_restore are the Win32
 * counterpart of tcgetattr/tcsetattr raw mode: virtual-terminal input
 * (keys arrive as the escape sequences Notty.Unescape parses),
 * virtual-terminal output processing (ANSI escapes are interpreted),
 * echo/line input off, and UTF-8 console code pages.  Original modes
 * are saved on first setup and restored by console_restore.  On POSIX
 * both are no-ops (termios handling stays in OCaml).
 */

#define CAML_NAME_SPACE
#include <caml/mlvalues.h>

#if defined(_WIN32)

#define WIN32_LEAN_AND_MEAN
#include <windows.h>

#ifndef ENABLE_VIRTUAL_TERMINAL_PROCESSING
#define ENABLE_VIRTUAL_TERMINAL_PROCESSING 0x0004
#endif
#ifndef DISABLE_NEWLINE_AUTO_RETURN
#define DISABLE_NEWLINE_AUTO_RETURN 0x0008
#endif
#ifndef ENABLE_VIRTUAL_TERMINAL_INPUT
#define ENABLE_VIRTUAL_TERMINAL_INPUT 0x0200
#endif
#ifndef ENABLE_WINDOW_INPUT
#define ENABLE_WINDOW_INPUT 0x0008
#endif
#ifndef ENABLE_MOUSE_INPUT
#define ENABLE_MOUSE_INPUT 0x0010
#endif
#ifndef ENABLE_QUICK_EDIT_MODE
#define ENABLE_QUICK_EDIT_MODE 0x0040
#endif
#ifndef ENABLE_EXTENDED_FLAGS
#define ENABLE_EXTENDED_FLAGS 0x0080
#endif

CAMLprim value caml_notty_winsize(value fd)
{
  static const DWORD std_ids[3] = {
    STD_OUTPUT_HANDLE, STD_ERROR_HANDLE, STD_INPUT_HANDLE
  };
  int i;
  (void)fd;
  for (i = 0; i < 3; i++) {
    HANDLE h = GetStdHandle(std_ids[i]);
    CONSOLE_SCREEN_BUFFER_INFO info;
    if (h == NULL || h == INVALID_HANDLE_VALUE) continue;
    if (!GetConsoleScreenBufferInfo(h, &info)) continue;
    {
      int cols = (int)info.srWindow.Right - (int)info.srWindow.Left + 1;
      int rows = (int)info.srWindow.Bottom - (int)info.srWindow.Top + 1;
      if (cols <= 0 || rows <= 0) continue;
      if (rows > 0x7fff) rows = 0x7fff;
      return Val_int((cols << 16) | (rows << 1) | 1);
    }
  }
  return Val_int(0);
}

CAMLprim value caml_notty_winch_number(value unit)
{
  (void)unit;
  /* No SIGWINCH on Windows; notty_unix.ml polls the size instead and
     never passes this value to Sys.signal. */
  return Val_int(-1);
}

static int console_saved = 0;
static HANDLE saved_in = NULL, saved_out = NULL, saved_err = NULL;
static DWORD saved_in_mode = 0, saved_out_mode = 0, saved_err_mode = 0;
static int have_in = 0, have_out = 0, have_err = 0;
static UINT saved_cp = 0, saved_out_cp = 0;

static void setup_output(HANDLE h, HANDLE *saved_h, DWORD *saved_mode,
                         int *have)
{
  DWORD mode;
  if (h == NULL || h == INVALID_HANDLE_VALUE) return;
  if (!GetConsoleMode(h, &mode)) return;
  if (!console_saved) {
    *saved_h = h;
    *saved_mode = mode;
    *have = 1;
  }
  SetConsoleMode(h, mode | ENABLE_VIRTUAL_TERMINAL_PROCESSING
                          | DISABLE_NEWLINE_AUTO_RETURN);
}

CAMLprim value caml_notty_console_setup(value fd, value nosig)
{
  HANDLE hin;
  DWORD mode;
  (void)fd;
  hin = GetStdHandle(STD_INPUT_HANDLE);
  if (hin != NULL && hin != INVALID_HANDLE_VALUE
      && GetConsoleMode(hin, &mode)) {
    DWORD raw = mode;
    if (!console_saved) {
      saved_in = hin;
      saved_in_mode = mode;
      have_in = 1;
    }
    raw &= ~(ENABLE_LINE_INPUT | ENABLE_ECHO_INPUT);
    if (Bool_val(nosig)) raw &= ~ENABLE_PROCESSED_INPUT;
    /* Mouse capture, the crossterm shape: quick-edit must be
       off or the click that refocuses a legacy conhost window
       starts a text selection instead of delivering mouse
       input, and conhost pauses console output until the
       selection ends -- the TUI reads as frozen/laggy after
       switching back to it.  Extended flags make the
       quick-edit bit take effect.  The saved mode is restored
       on release, so the user's selection setting returns
       with the shell.  Re-calling setup (focus-in re-assert)
       recomputes from the current mode and keeps the first
       saved original. */
    raw &= ~ENABLE_QUICK_EDIT_MODE;
    raw |= ENABLE_VIRTUAL_TERMINAL_INPUT | ENABLE_MOUSE_INPUT
         | ENABLE_WINDOW_INPUT | ENABLE_EXTENDED_FLAGS;
    SetConsoleMode(hin, raw);
  }
  setup_output(GetStdHandle(STD_OUTPUT_HANDLE),
               &saved_out, &saved_out_mode, &have_out);
  setup_output(GetStdHandle(STD_ERROR_HANDLE),
               &saved_err, &saved_err_mode, &have_err);
  if (!console_saved) {
    saved_cp = GetConsoleCP();
    saved_out_cp = GetConsoleOutputCP();
  }
  SetConsoleCP(CP_UTF8);
  SetConsoleOutputCP(CP_UTF8);
  console_saved = 1;
  return Val_int(1);
}

/* Is a byte-producing input record queued?  Key-downs (Enter is
   CR) and mouse records produce VT bytes on ReadFile; key-ups,
   resize/focus/menu records do not, and reporting them readable
   would block the following read past a resize.  Non-byte
   records are discarded when they are all that is queued;
   resize itself is observed by polling the console size. */
static int record_produces_bytes(const INPUT_RECORD *record)
{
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

CAMLprim value caml_notty_console_input_available(value fd)
{
  /* Drain non-byte records from the queue head, looping past
     the first 64-record peek (same shape as spawn_stubs.c):
     a queue accumulated while unfocused must not be emptied
     64 records per poll, and a key behind more than 64
     non-byte records is readable now, not after the head
     clears.  The cap bounds a continuous generator. */
  INPUT_RECORD records[64];
  HANDLE hin;
  int budget = 8192;
  (void)fd;
  hin = GetStdHandle(STD_INPUT_HANDLE);
  if (hin == NULL || hin == INVALID_HANDLE_VALUE) return Val_int(1);
  for (;;) {
    DWORD count = 0;
    DWORD i;
    if (!PeekConsoleInputW(hin, records, 64, &count)) return Val_int(1);
    if (count == 0) return Val_int(0);
    for (i = 0; i < count; i++)
      if (record_produces_bytes(&records[i])) break;
    if (i > 0) {
      DWORD read_count = 0;
      ReadConsoleInputW(hin, records, i, &read_count);
      budget -= (int)i;
    }
    if (i < count) return Val_int(1);
    if (budget <= 0) return Val_int(0);
  }
}

CAMLprim value caml_notty_console_restore(value unit)
{
  (void)unit;
  if (!console_saved) return Val_unit;
  if (have_in) SetConsoleMode(saved_in, saved_in_mode);
  if (have_out) SetConsoleMode(saved_out, saved_out_mode);
  if (have_err) SetConsoleMode(saved_err, saved_err_mode);
  if (saved_cp) SetConsoleCP(saved_cp);
  if (saved_out_cp) SetConsoleOutputCP(saved_out_cp);
  console_saved = 0;
  have_in = have_out = have_err = 0;
  return Val_unit;
}

#else /* POSIX */

#include <sys/ioctl.h>
#include <signal.h>
#include <unistd.h>

CAMLprim value caml_notty_winsize(value fd)
{
  struct winsize ws;
  if (ioctl(Int_val(fd), TIOCGWINSZ, &ws) != 0) return Val_int(0);
  if (ws.ws_col == 0 || ws.ws_row == 0) return Val_int(0);
  {
    int rows = ws.ws_row > 0x7fff ? 0x7fff : (int)ws.ws_row;
    return Val_int(((int)ws.ws_col << 16) | (rows << 1) | 1);
  }
}

CAMLprim value caml_notty_winch_number(value unit)
{
  (void)unit;
#ifdef SIGWINCH
  return Val_int(SIGWINCH);
#else
  return Val_int(-1);
#endif
}

CAMLprim value caml_notty_console_setup(value fd, value nosig)
{
  (void)fd;
  (void)nosig;
  return Val_int(0);
}

CAMLprim value caml_notty_console_restore(value unit)
{
  (void)unit;
  return Val_unit;
}

CAMLprim value caml_notty_console_input_available(value fd)
{
  (void)fd;
  return Val_int(1);
}

#endif
