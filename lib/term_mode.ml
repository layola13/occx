(* Terminal raw-mode abstraction (Windows stage 3).

   Every interactive surface (main TUI, mini, wizard, session
   selector, secret prompts) used to open-code
   [Unix.tcgetattr]/[Unix.tcsetattr], which do not exist on
   Windows.  [create] captures the current mode once; [apply]
   and [restore] switch between the requested mode and the
   captured one, so editor suspend/resume and exit restore keep
   their historical shape.

   - POSIX: [create] is [Unix.tcgetattr] (raising exactly where
     it raised before), [apply] is [tcsetattr TCSANOW] of the
     caller's transform of the captured termios, [restore] is
     [tcsetattr TCSANOW] of the captured termios.  Linux
     behaviour is verbatim.
   - Windows: the console counterpart.  Input gets
     ENABLE_VIRTUAL_TERMINAL_INPUT (keys arrive as the escape
     sequences the decoders parse; Enter is CR, ctrl+c is the
     0x03 byte once processed input is off), line/echo/processed
     bits follow the requested [windows] mode, stdout/stderr get
     ENABLE_VIRTUAL_TERMINAL_PROCESSING (ANSI output), and the
     console code pages switch to UTF-8.  Mouse/quick-edit/
     window-input bits are left exactly as the user configured
     them: resize is polled by size, and Windows Terminal /
     conpty deliver VT mouse reports as input bytes.  A
     non-console stdin (pipe/file) captures nothing and
     apply/restore are no-ops, so line prompts keep working
     there instead of crashing on a missing tcgetattr. *)

type windows_mode =
  | Raw_no_isig (* icanon/echo/isig/ixon/icrnl off: mini, wizard *)
  | Raw_isig (* icanon/echo off, signals kept: session selector *)
  | Echo_off (* line input kept, echo off: secret prompts *)
  | No_cr_translation
      (* VT input only, line/echo untouched: notty owns raw mode
         and clears icanon/echo itself; this only stops the
         console from turning CR into something else first *)

(* Win32 console mode bits (wincon.h). *)
let enable_processed_input = 0x0001
let enable_line_input = 0x0002
let enable_echo_input = 0x0004
let enable_virtual_terminal_input = 0x0200
let enable_virtual_terminal_processing = 0x0004
let disable_newline_auto_return = 0x0008

(* Pure mode transforms, exported for tests: the win32 shape is
   verifiable on Linux. *)
let windows_input_mode mode original =
  match mode with
  | Raw_no_isig ->
      (original
       land lnot
              (enable_line_input lor enable_echo_input
             lor enable_processed_input))
      lor enable_virtual_terminal_input
  | Raw_isig ->
      (original land lnot (enable_line_input lor enable_echo_input))
      lor enable_virtual_terminal_input
  | Echo_off -> original land lnot enable_echo_input
  | No_cr_translation -> original lor enable_virtual_terminal_input

(* VT output processing on, newline auto-return left as the user
   had it: mini/wizard frames mix explicit CR/LF with plain LF
   (print_endline scrollback), unlike the notty frame, which
   positions every row absolutely and disables auto-return in
   the vendored notty setup. *)
let windows_output_mode original =
  original lor enable_virtual_terminal_processing

external console_get_mode : Unix.file_descr -> int
  = "ocaml_term_console_get_mode"

external console_set_mode : Unix.file_descr -> int -> bool
  = "ocaml_term_console_set_mode"

external console_get_cp : bool -> int = "ocaml_term_console_get_cp"
external console_set_cp : bool -> int -> bool
  = "ocaml_term_console_set_cp"

type t = {
  fd : Unix.file_descr;
  (* POSIX captured termios; None on Windows *)
  saved_tc : Unix.terminal_io option;
  applied_tc : Unix.terminal_io option;
  (* Windows captured console modes; -1 = not a console *)
  saved_in_mode : int;
  applied_in_mode : int;
  saved_out_mode : int;
  saved_err_mode : int;
  saved_cp : int;
  saved_out_cp : int;
}

let cp_utf8 = 65001

let create fd ~windows transform =
  if Spawn.is_windows then begin
    let saved_in_mode = console_get_mode fd in
    {
      fd;
      saved_tc = None;
      applied_tc = None;
      saved_in_mode;
      applied_in_mode =
        (if saved_in_mode < 0 then -1
         else windows_input_mode windows saved_in_mode);
      saved_out_mode = console_get_mode Unix.stdout;
      saved_err_mode = console_get_mode Unix.stderr;
      saved_cp = console_get_cp false;
      saved_out_cp = console_get_cp true;
    }
  end
  else begin
    let saved = Unix.tcgetattr fd in
    {
      fd;
      saved_tc = Some saved;
      applied_tc = Some (transform saved);
      saved_in_mode = -1;
      applied_in_mode = -1;
      saved_out_mode = -1;
      saved_err_mode = -1;
      saved_cp = -1;
      saved_out_cp = -1;
    }
  end

let apply t =
  match t.applied_tc with
  | Some tc -> Unix.tcsetattr t.fd Unix.TCSANOW tc
  | None ->
      if t.applied_in_mode >= 0 then
        ignore (console_set_mode t.fd t.applied_in_mode);
      if t.saved_out_mode >= 0 then
        ignore
          (console_set_mode Unix.stdout
             (windows_output_mode t.saved_out_mode));
      if t.saved_err_mode >= 0 then
        ignore
          (console_set_mode Unix.stderr
             (windows_output_mode t.saved_err_mode));
      if t.saved_cp > 0 then ignore (console_set_cp false cp_utf8);
      if t.saved_out_cp > 0 then ignore (console_set_cp true cp_utf8)

let restore t =
  match t.saved_tc with
  | Some tc -> Unix.tcsetattr t.fd Unix.TCSANOW tc
  | None ->
      if t.saved_in_mode >= 0 then
        ignore (console_set_mode t.fd t.saved_in_mode);
      if t.saved_out_mode >= 0 then
        ignore (console_set_mode Unix.stdout t.saved_out_mode);
      if t.saved_err_mode >= 0 then
        ignore (console_set_mode Unix.stderr t.saved_err_mode);
      if t.saved_cp > 0 then ignore (console_set_cp false t.saved_cp);
      if t.saved_out_cp > 0 then
        ignore (console_set_cp true t.saved_out_cp)

(* Controlling-terminal device for input when stdin is piped:
   /dev/tty on POSIX, CONIN$ on Windows. *)
let controlling_terminal_path =
  if Spawn.is_windows then "CONIN$" else "/dev/tty"

(* Strip the CR a Windows console line leaves behind
   (input_line removes only LF).  Identity on POSIX, where a
   trailing CR is the user's byte. *)
let strip_line_cr line =
  if
    Spawn.is_windows && String.length line > 0
    && line.[String.length line - 1] = '\r'
  then String.sub line 0 (String.length line - 1)
  else line
