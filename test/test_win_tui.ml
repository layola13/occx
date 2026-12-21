open Ocaml_opencode_lib

let check name condition =
  if not condition then failwith ("win_tui: " ^ name)

(* A typical conhost/Windows Terminal default input mode:
   processed|line|echo|window|mouse|insert|quick-edit|extended
   |auto-position. *)
let default_in_mode =
  0x0001 lor 0x0002 lor 0x0004 lor 0x0008 lor 0x0010 lor 0x0020
  lor 0x0040 lor 0x0080 lor 0x0100

let has mode bit = mode land bit <> 0

let () =
  (* Console mode transforms (pure: verifiable on Linux). *)
  let raw =
    Term_mode.windows_input_mode Term_mode.Raw_no_isig default_in_mode
  in
  check "raw clears line" (not (has raw Term_mode.enable_line_input));
  check "raw clears echo" (not (has raw Term_mode.enable_echo_input));
  check "raw clears processed (ctrl+c is a byte)"
    (not (has raw Term_mode.enable_processed_input));
  check "raw sets VT input"
    (has raw Term_mode.enable_virtual_terminal_input);
  check "raw keeps window/mouse/quick-edit bits"
    (raw land 0x01f8 = default_in_mode land 0x01f8);
  let raw_isig =
    Term_mode.windows_input_mode Term_mode.Raw_isig default_in_mode
  in
  check "raw_isig keeps processed"
    (has raw_isig Term_mode.enable_processed_input);
  check "raw_isig clears line/echo, sets VT"
    (not (has raw_isig Term_mode.enable_line_input)
    && not (has raw_isig Term_mode.enable_echo_input)
    && has raw_isig Term_mode.enable_virtual_terminal_input);
  let echo_off =
    Term_mode.windows_input_mode Term_mode.Echo_off default_in_mode
  in
  check "echo_off keeps line/processed, no VT input"
    (has echo_off Term_mode.enable_line_input
    && has echo_off Term_mode.enable_processed_input
    && not (has echo_off Term_mode.enable_echo_input)
    && not (has echo_off Term_mode.enable_virtual_terminal_input));
  let no_cr =
    Term_mode.windows_input_mode Term_mode.No_cr_translation
      default_in_mode
  in
  check "no_cr only adds VT input"
    (no_cr = default_in_mode lor Term_mode.enable_virtual_terminal_input);
  let out_mode = Term_mode.windows_output_mode 0x0003 in
  check "output sets VT processing, keeps auto-return bit as-is"
    (has out_mode Term_mode.enable_virtual_terminal_processing
    && not (has out_mode Term_mode.disable_newline_auto_return)
    && Term_mode.windows_output_mode
         (0x0003 lor Term_mode.disable_newline_auto_return)
       land Term_mode.disable_newline_auto_return
       <> 0);
  check "controlling terminal path"
    (Term_mode.controlling_terminal_path
     = if Spawn.is_windows then "CONIN$" else "/dev/tty");
  check "strip_line_cr identity on POSIX / strips on Windows"
    (Term_mode.strip_line_cr "secret\r"
     = if Spawn.is_windows then "secret" else "secret\r");
  check "strip_line_cr keeps plain line"
    (Term_mode.strip_line_cr "secret" = "secret");

  (* Enter is CR on a Windows console (VT input): it must submit,
     LF (ctrl+j) must stay a newline, in both decoders. *)
  check "mini CR is Enter" (Mini.decode_keys "\r" = [ Mini.Enter ]);
  check "mini LF is Newline" (Mini.decode_keys "\n" = [ Mini.Newline ]);
  check "mini ctrl+c byte" (Mini.decode_keys "\003" = [ Mini.Ctrl_c ]);
  let decoder = Tui_notty.create_input_decoder () in
  Tui_notty.decoder_feed decoder "\r";
  (match Tui_notty.decoder_next decoder with
   | Some event -> check "main CR is return" (Tui_notty.is_return event)
   | None -> check "main CR decoded" false);
  let decoder = Tui_notty.create_input_decoder () in
  Tui_notty.decoder_feed decoder "\n";
  (match Tui_notty.decoder_next decoder with
   | Some event ->
       check "main LF is newline, not return"
         (Tui_notty.is_newline event && not (Tui_notty.is_return event))
   | None -> check "main LF decoded" false);

  (* Spawn.select readiness for non-socket fds: a regular file
     and the null device are readable immediately on every
     platform (Windows Unix.select would raise on both). *)
  let tmp = Filename.temp_file "win-tui" ".txt" in
  let oc = open_out tmp in
  output_string oc "x";
  close_out oc;
  let fd = Unix.openfile tmp [ Unix.O_RDONLY ] 0 in
  let readable, _, _ = Spawn.select [ fd ] [] [] 0. in
  check "select regular file readable" (readable = [ fd ]);
  Unix.close fd;
  Sys.remove tmp;
  let devnull = Spawn.open_devnull [ Unix.O_RDONLY ] in
  let readable, _, _ = Spawn.select [ devnull ] [] [] 0. in
  check "select devnull readable" (readable = [ devnull ]);
  Unix.close devnull;
  (* An idle pipe times out empty instead of raising. *)
  let pipe_r, pipe_w = Unix.pipe ~cloexec:true () in
  let readable, _, _ = Spawn.select [ pipe_r ] [] [] 0.05 in
  check "select idle pipe timeout" (readable = []);
  ignore (Unix.write pipe_w (Bytes.of_string "\r") 0 1);
  let readable, _, _ = Spawn.select [ pipe_r ] [] [] 1. in
  check "select pipe readable after write" (readable = [ pipe_r ]);
  Unix.close pipe_r;
  Unix.close pipe_w;

  (* Term_mode on a non-tty: POSIX create raises exactly like
     tcgetattr did; Windows captures no console and apply/
     restore are no-ops, so line prompts keep working. *)
  let pipe_r, pipe_w = Unix.pipe ~cloexec:true () in
  (match
     Term_mode.create pipe_r ~windows:Term_mode.Echo_off (fun tc ->
         { tc with Unix.c_echo = false })
   with
   | mode ->
       check "term_mode non-tty only on windows" Spawn.is_windows;
       Term_mode.apply mode;
       Term_mode.restore mode
   | exception Unix.Unix_error _ ->
       check "term_mode non-tty raises on POSIX" (not Spawn.is_windows));
  Unix.close pipe_r;
  Unix.close pipe_w;
  print_endline "test_win_tui ok"
