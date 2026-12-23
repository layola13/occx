(* Clipboard + external-editor live semantics, round 14.

   clipboard_copy.rs routing (native / WSL Windows / tmux
   client buffer / OSC 52, PreferTerminal dev-container
   mode, lease retention, confirmed vs unconfirmed),
   OSC 52 sequence construction (100_000 raw-byte cap,
   tmux escaped DCS, GNU screen 252-byte chunked DCS),
   clipboard_paste.rs path/search normalization and image
   format inference, and external_editor.rs command
   resolution + editor-directory trust rules + run_editor
   protocol.  Backend calls are injected results; the
   routing decision itself is transcribed 1:1.

   ococ reuse (header-named, no dune dep per CONTRACT
   section 6): ococ tui_notty carries OSC emission at
   wiring, tui_input paste folding, mini/mini_live the
   handoff loop (Codex_tui_event_loop run_with_paused_input).
   ococ has no clipboard routing, OSC 52 caps, or editor
   directory policy; those are codex surface.  Base64 and
   shlex are reimplemented pure (shlex via
   Codex_slash_prompt_args at wiring).  Estimate: 0 moved. *)

(* ---- copy vocabulary ---- *)

let osc52_max_raw_bytes = 100_000

let unconfirmed_copy_message =
  "Try pasting. If the text isn’t there, use /export to save the chat."

type copy_format =
  | Plain_text
  | Markdown
  | Markdown_selection of string (* semantic source for HTML *)

type copy_mode =
  | Fallback_osc52
  | Osc52
  | Client_buffer
  | Prefer_terminal of {
      native_for_large_copies : bool;
      client_buffer : bool;
    }

type copy_environment = {
  terminal_copy : copy_mode;
  forwarded_x11 : bool;
  wsl_session : bool;
}

type copy_status = Confirmed | Unconfirmed | Pending of int | Busy

let copy_status_message status label =
  match status with
  | Confirmed -> "Copied " ^ label ^ " to clipboard"
  | Unconfirmed -> unconfirmed_copy_message
  | Pending _ -> "Copying " ^ label ^ "…"
  | Busy -> "Copy already in progress"

(* CopyOutcome::store: status from the variant; the lease
   slot is replaced only when the outcome carries a new
   lease (a terminal-only copy never drops native
   ownership). *)
type 'lease copy_outcome = Copied of 'lease option | Unconfirmed_out of 'lease option

let store_outcome outcome lease =
  match outcome with
  | Copied (Some next) -> (Confirmed, Some next)
  | Copied None -> (Confirmed, lease)
  | Unconfirmed_out (Some next) -> (Unconfirmed, Some next)
  | Unconfirmed_out None -> (Unconfirmed, lease)

(* uses_native: PreferTerminal uses native only for large
   copies when the shared-Wayland flag allows it, and
   large means strictly over the OSC 52 cap; every other
   mode always tries native. *)
let uses_native env text =
  match env.terminal_copy with
  | Prefer_terminal { native_for_large_copies; _ } ->
      native_for_large_copies && String.length text > osc52_max_raw_bytes
  | Fallback_osc52 | Osc52 | Client_buffer -> true

(* HTML is offered only for Markdown formats; a selection
   copies visible text literally and renders HTML from
   the semantic source.  Terminal/WSL fallbacks retain
   the original text, never the HTML. *)
let html_source format text =
  match format with
  | Plain_text -> None
  | Markdown -> Some text
  | Markdown_selection source -> Some source

(* arboard_copy: set_html(html, alt=text) falls back to
   set_text on any error; failure wording is
   "failed to set clipboard text: {e}".  A lease is
   returned only on Linux/OpenBSD (owner must stay alive
   to serve paste requests). *)
let arboard_plan ~html ~linux_or_openbsd =
  (match html with
   | Some _ -> [ "set_html(html, Some(text)) or set_text(text)" ]
   | None -> [ "set_text(text)" ])
  @ if linux_or_openbsd then [ "return Some(lease)" ] else [ "return None" ]

(* ---- routing ---- *)

type backend_results = {
  native : (unit, string) result; (* lease presence abstracted *)
  wsl : (unit, string) result;
  client_buffer : (unit, string) result;
  osc52 : (unit, string) result;
}

type routing = {
  attempts : string list;
  outcome : (copy_status, string) result;
}

(* copy_to_clipboard_with, decision-for-decision:
   - empty text errors before any backend:
     "nothing to copy: the selected content is empty";
   - terminal_copy: ClientBuffer mode (or PreferTerminal
     with client_buffer) tries the tmux client buffer with
     its own cap error, falling back to OSC 52 with
     combined wording; otherwise OSC 52 directly;
   - PreferTerminal returns early: native-for-large maps
     to Unconfirmed (host delivery unproven), terminal
     maps to Unconfirmed(None); errors propagate bare;
   - WSL without forwarded X11 tries Windows clipboard
     first, then native, combined wording
     "Windows clipboard: {w}; native clipboard: {n}";
   - native runs before terminal forwarding (X11
     SelectionClear race), forwarding still happens after
     native success except in FallbackOsc52 mode, and its
     result is discarded when native succeeded;
   - native failure falls back to terminal (running it
     now if FallbackOsc52 had skipped it), success is
     Unconfirmed, double failure combines
     "{native}; terminal clipboard: {terminal}". *)
let copy_routing ~text ~env ~results =
  if text = "" then
    { attempts = [];
      outcome = Error "nothing to copy: the selected content is empty" }
  else
    let terminal_attempts, terminal_result =
      let client =
        match env.terminal_copy with
        | Client_buffer -> true
        | Prefer_terminal { client_buffer; _ } -> client_buffer
        | Fallback_osc52 | Osc52 -> false
      in
      if client then
        let raw = String.length text in
        let client_result =
          if raw > osc52_max_raw_bytes then
            Error
              (Printf.sprintf
                 "tmux clipboard payload too large (%d bytes; max %d)" raw
                 osc52_max_raw_bytes)
          else results.client_buffer
        in
        ( [ "client_buffer" ],
          match client_result with
          | Ok () -> Ok ()
          | Error ce -> (
              match results.osc52 with
              | Ok () -> Ok ()
              | Error oe ->
                  Error
                    (Printf.sprintf "tmux clipboard: %s; OSC 52 fallback: %s"
                       ce oe)) )
      else ([ "osc52" ], results.osc52)
    in
    match env.terminal_copy with
    | Prefer_terminal _ ->
        if uses_native env text then
          { attempts = [ "native" ];
            outcome =
              (match results.native with
               | Ok () -> Ok Unconfirmed
               | Error e -> Error ("native clipboard: " ^ e)) }
        else
          { attempts = terminal_attempts;
            outcome =
              (match terminal_result with
               | Ok () -> Ok Unconfirmed
               | Error e -> Error e) }
    | Fallback_osc52 | Osc52 | Client_buffer ->
        let native_attempts, native_result =
          if env.wsl_session && not env.forwarded_x11 then
            ( [ "wsl_windows" ],
              match results.wsl with
              | Ok () -> Ok ()
              | Error we -> (
                  match results.native with
                  | Ok () -> Ok ()
                  | Error ne ->
                      Error
                        (Printf.sprintf
                           "Windows clipboard: %s; native clipboard: %s" we
                           ne)) )
          else
            ( [ "native" ],
              match results.native with
              | Ok () -> Ok ()
              | Error ne -> Error ("native clipboard: " ^ ne) )
        in
        let forwarded = env.terminal_copy <> Fallback_osc52 in
        (match native_result with
         | Ok () ->
             { attempts =
                 native_attempts @ if forwarded then terminal_attempts else [];
               outcome = Ok Confirmed }
         | Error native_error ->
             { attempts = native_attempts @ terminal_attempts;
               outcome =
                 (match terminal_result with
                  | Ok () -> Ok Unconfirmed
                  | Error te ->
                      Error
                        (Printf.sprintf "%s; terminal clipboard: %s"
                           native_error te)) })

(* copy_to_clipboard setup order: WSL deadline is now+5s
   taken before capability detection; native clipboard is
   constructed eagerly only when uses_native and not WSL
   (WSL construction is deferred inside the closure
   because even initialization can block); begin_delivery
   is decided before setup success/failure propagates, so
   an abandoned request starts neither write nor
   fallback.  Android native always errors
   "native clipboard unavailable on Android". *)
let wsl_deadline_seconds = 5
let android_native_error = "native clipboard unavailable on Android"

let copy_setup_plan env text =
  [ "wsl_deadline := now + 5s"; "capabilities := detect()" ]
  @ (if uses_native env text && not env.wsl_session then
       [ "clipboard := arboard::Clipboard::new (eager)" ]
     else [ "clipboard construction deferred" ])
  @ [ "begin_delivery()?"; "copy_to_clipboard_with(...)" ]

(* ---- OSC 52 sequence ---- *)

let base64_alphabet =
  "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"

let base64_encode s =
  let n = String.length s in
  let buf = Buffer.create ((n + 2) / 3 * 4) in
  let rec loop i =
    if i < n then begin
      let b0 = Char.code s.[i] in
      let b1 = if i + 1 < n then Char.code s.[i + 1] else 0 in
      let b2 = if i + 2 < n then Char.code s.[i + 2] else 0 in
      Buffer.add_char buf base64_alphabet.[b0 lsr 2];
      Buffer.add_char buf base64_alphabet.[((b0 land 3) lsl 4) lor (b1 lsr 4)];
      Buffer.add_char buf
        (if i + 1 < n then
           base64_alphabet.[((b1 land 15) lsl 2) lor (b2 lsr 6)]
         else '=');
      Buffer.add_char buf
        (if i + 2 < n then base64_alphabet.[b2 land 63] else '=');
      loop (i + 3)
    end
  in
  loop 0;
  Buffer.contents buf

type osc52_target = Direct | Escaped_dcs | Chunked_dcs

(* escaped_dcs (tmux passthrough): every ESC doubled,
   wrapped ESC P tmux; ... ESC \. *)
let escaped_dcs command =
  let buf = Buffer.create (String.length command + 16) in
  Buffer.add_string buf "\x1bPtmux;";
  String.iter
    (fun c ->
      if c = '\x1b' then Buffer.add_string buf "\x1b\x1b"
      else Buffer.add_char buf c)
    command;
  Buffer.add_string buf "\x1b\\";
  Buffer.contents buf

(* osc52_sequence: cap checked on raw bytes before
   encoding; payload is ESC ] 52 ; c ; base64 BEL;
   ChunkedDcs (GNU screen) splits the whole OSC into
   252-byte DCS chunks (below screen's older 256-byte
   string limit), each ESC P ... ESC \. *)
let osc52_chunk_size = 252

let osc52_sequence text target =
  let raw = String.length text in
  if raw > osc52_max_raw_bytes then
    Error
      (Printf.sprintf "OSC 52 payload too large (%d bytes; max %d)" raw
         osc52_max_raw_bytes)
  else
    let osc = "\x1b]52;c;" ^ base64_encode text ^ "\x07" in
    Ok
      (match target with
       | Direct -> osc
       | Escaped_dcs -> escaped_dcs osc
       | Chunked_dcs ->
           let buf = Buffer.create (String.length osc + 64) in
           let rec loop start =
             if start < String.length osc then begin
               let len = min osc52_chunk_size (String.length osc - start) in
               Buffer.add_string buf "\x1bP";
               Buffer.add_substring buf osc start len;
               Buffer.add_string buf "\x1b\\";
               loop (start + len)
             end
           in
           loop 0;
           Buffer.contents buf)

(* write_osc52: unix tries /dev/tty first (open or write
   failure debug-logs and falls back to stdout lock);
   write and flush errors have distinct wording. *)
let write_osc52_plan ~unix =
  (if unix then [ "open /dev/tty; write; on failure fall back" ] else [])
  @ [ "write stdout lock"; "flush" ]

let osc52_write_error e = "failed to write OSC 52: " ^ e
let osc52_flush_error e = "failed to flush OSC 52: " ^ e

(* ---- paste normalization ---- *)

(* normalize_pasted_search_query: split on Unicode
   whitespace, join single spaces, empty is None.
   (ASCII whitespace here; Unicode White_Space table is
   Codex_bidi_masking's generated set at wiring.) *)
let normalize_pasted_search_query pasted =
  let parts =
    String.split_on_char ' ' pasted
    |> List.concat_map (String.split_on_char '\t')
    |> List.concat_map (String.split_on_char '\n')
    |> List.concat_map (String.split_on_char '\r')
    |> List.filter (fun s -> s <> "")
  in
  match parts with [] -> None | _ -> Some (String.concat " " parts)

let is_windows_drive_path s =
  String.length s >= 3
  && (let c = s.[0] in (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z'))
  && s.[1] = ':' && (s.[2] = '\\' || s.[2] = '/')

let trim s =
  let n = String.length s in
  let is_ws c = c = ' ' || c = '\t' || c = '\n' || c = '\r' in
  let rec lo i = if i < n && is_ws s.[i] then lo (i + 1) else i in
  let rec hi i = if i > 0 && is_ws s.[i - 1] then hi (i - 1) else i in
  let a = lo 0 and b = hi n in
  if a >= b then "" else String.sub s a (b - a)

(* normalize_pasted_path decision order: trim; strip one
   pair of matching double or single quotes for the URL
   test; file:// URL converts via Url::to_file_path
   (failure is None, no fallthrough); Windows drive/UNC
   paths bypass POSIX shlex; otherwise shlex over the
   ORIGINAL trimmed text (not the unquoted form):
   parse error keeps the exact pasted spelling, more
   than one part is None, zero parts is None.  On Linux
   a Windows drive path under WSL converts or fails. *)
type pasted_path_input = {
  file_url_path : string option option;
    (* Some (Some p) converted, Some None conversion
       failed, None not a file URL *)
  shlex_parts : string list;
  shlex_had_error : bool;
  is_wsl : bool;
  wsl_converted : string option;
}

let normalize_pasted_path_decision pasted input =
  let pasted = trim pasted in
  let unquoted =
    let strip q =
      let n = String.length pasted in
      if n >= 2 && pasted.[0] = q && pasted.[n - 1] = q then
        Some (String.sub pasted 1 (n - 2))
      else None
    in
    match strip '"' with Some s -> s | None -> (
      match strip '\'' with Some s -> s | None -> pasted)
  in
  match input.file_url_path with
  | Some converted -> converted
  | None ->
      let path =
        if is_windows_drive_path unquoted
           || (String.length unquoted >= 2
               && String.sub unquoted 0 2 = "\\\\")
        then Some unquoted
        else if input.shlex_had_error then Some pasted
        else
          match input.shlex_parts with
          | [ one ] -> Some one
          | _ -> None
      in
      (match path with
       | Some p when is_windows_drive_path p && input.is_wsl ->
           input.wsl_converted
       | other -> other)

(* is_probably_wsl: /proc/version containing microsoft or
   wsl (case-insensitive) first, then WSL_DISTRO_NAME /
   WSL_INTEROP presence. *)
let is_probably_wsl ~proc_version ~env_present =
  let contains_ci hay needle =
    let h = String.lowercase_ascii hay in
    let nh = String.length h and nn = String.length needle in
    let rec go i =
      i + nn <= nh && (String.sub h i nn = needle || go (i + 1))
    in
    go 0
  in
  (match proc_version with
   | Some v -> contains_ci v "microsoft" || contains_ci v "wsl"
   | None -> false)
  || env_present

(* windows_path_on_default_mount: mountinfo field five
   must be exactly /mnt/<lowercase drive> (an ordinary
   directory is insufficient); components split on both
   separators, "" and "." skipped, ".." pops but never
   above the mount point (escape is None). *)
let windows_path_on_default_mount input mountinfo =
  if not (is_windows_drive_path input) then None
  else
    let drive = Char.lowercase_ascii input.[0] in
    let mount_point = "/mnt/" ^ String.make 1 drive in
    let mounted =
      String.split_on_char '\n' mountinfo
      |> List.exists (fun line ->
             match String.split_on_char ' ' line with
             | _ :: _ :: _ :: _ :: field5 :: _ -> field5 = mount_point
             | _ -> false)
    in
    if not mounted then None
    else
      let rest = String.sub input 2 (String.length input - 2) in
      let components =
        String.split_on_char '\\' rest
        |> List.concat_map (String.split_on_char '/')
      in
      let rec go stack = function
        | [] -> Some (mount_point :: List.rev stack)
        | ("" | ".") :: tl -> go stack tl
        | ".." :: tl -> (
            match stack with [] -> None | _ :: rest -> go rest tl)
        | c :: tl -> go (c :: stack) tl
      in
      (match go [] components with
       | None -> None
       | Some parts -> Some (String.concat "/" parts))

(* convert_windows_path: wslpath missing (NotFound) falls
   back to the default-mount rule; other metadata errors
   are None.  Present helper runs /bin/wslpath -u <input>
   with cwd /, null stdin/stderr, 1s deadline; output
   must end in exactly one stripped newline and be
   absolute. *)
let wslpath_deadline_seconds = 1

type wslpath_state = Wslpath_present | Wslpath_not_found | Wslpath_other_error

let convert_windows_path_decision ~state ~helper_output ~mountinfo input =
  match state with
  | Wslpath_not_found -> windows_path_on_default_mount input mountinfo
  | Wslpath_other_error -> None
  | Wslpath_present -> (
      match helper_output with
      | None -> None
      | Some out ->
          let n = String.length out in
          if n = 0 || out.[n - 1] <> '\n' then None
          else
            let path = String.sub out 0 (n - 1) in
            if String.length path > 0 && path.[0] = '/' then Some path
            else None)

type encoded_image_format = Png | Jpeg | Other_format

let image_format_label = function
  | Png -> "PNG"
  | Jpeg -> "JPEG"
  | Other_format -> "image"

(* pasted_image_format: extension after the last dot of
   the final component, ASCII-lowercased; png / jpg /
   jpeg, everything else Other.  A leading-dot name has
   no extension (Path::extension semantics). *)
let pasted_image_format path =
  let base =
    match String.rindex_opt path '/' with
    | Some i -> String.sub path (i + 1) (String.length path - i - 1)
    | None -> path
  in
  match String.rindex_opt base '.' with
  | None | Some 0 -> Other_format
  | Some i -> (
      let ext =
        String.lowercase_ascii
          (String.sub base (i + 1) (String.length base - i - 1))
      in
      match ext with "png" -> Png | "jpg" | "jpeg" -> Jpeg | _ -> Other_format)

let max_pasted_image_bytes = 1024 * 1024 * 1024

(* PasteImageError text fallback: only the no-image
   class allows falling back to text paste; IO and
   oversized errors surface.  (Variant wording pinned in
   codex_analytics_backtrack_panels; the gate is transcribed here.) *)
type paste_image_error = No_image | Paste_io of string | Too_large

let allows_text_fallback = function No_image -> true | _ -> false

(* ---- external editor ---- *)

type editor_error = Missing_editor | Parse_failed | Empty_command

let editor_error_message = function
  | Missing_editor -> "neither VISUAL nor EDITOR is set"
  | Parse_failed -> "failed to parse editor command"
  | Empty_command -> "editor command is empty"

(* resolve_editor_command: VISUAL beats EDITOR; a set-but
   -empty VISUAL does NOT fall through (env::var Ok("")),
   it parses to zero parts -> EmptyCommand.  Non-UTF8
   values error like unset.  Unix splits with shlex
   (parse failure is its own error), windows winsplit. *)
let resolve_editor_command ~visual ~editor ~split =
  let raw =
    match visual with Some v -> Some v | None -> editor
  in
  match raw with
  | None -> Error Missing_editor
  | Some raw -> (
      match split raw with
      | None -> Error Parse_failed
      | Some [] -> Error Empty_command
      | Some parts -> Ok parts)

(* editor_directory candidate walk: for each candidate
   home, canonicalize (NotFound: canonical parent + file
   name; no parent or no file name records
   "editor directory has no parent"; other errors record
   the io error), editor dir = <home>/editor.  Unless
   full-disk write access, the directory is rejected
   writable when either the logical or canonical form (or
   its parent) is writable under the policy, or a
   writable root contains it or is contained by it
   (windows adds TEMP/TMP roots both directions).
   create_dir_all, then canonical form must equal the
   constructed path or it is rejected for symbolic links.
   Final error: writable rejection outranks the last
   recorded error. *)
type editor_candidate = {
  canonical_home : (string, string) result;
  writable : bool;
  create_ok : bool;
  canonical_editor : (string, string) result;
}

let editor_directory_decision ~full_disk_write candidates =
  let rec go last_error rejected_writable = function
    | [] ->
        if rejected_writable then
          Error "editor directory must not be writable"
        else Error last_error
    | c :: rest -> (
        match c.canonical_home with
        | Error e -> go e rejected_writable rest
        | Ok home ->
            let dir = home ^ "/editor" in
            if (not full_disk_write) && c.writable then
              go "editor directory must not be writable" true rest
            else if not c.create_ok then
              go "create_dir_all failed" rejected_writable rest
            else
              match c.canonical_editor with
              | Ok path when path = dir -> Ok dir
              | Ok _ ->
                  go "editor directory must not contain symbolic links"
                    rejected_writable rest
              | Error e -> go e rejected_writable rest)
  in
  go "editor directory must not be writable" false candidates

(* run_editor: empty command errors before any directory
   work ("editor command is empty"); candidate homes are
   codex_home, ~/.codex, and on macOS/Linux cwd/.codex;
   temp file suffix .md inside the editor directory,
   handle closed immediately (TempPath, windows), seed
   written, editor argv = cmd[0] + cmd[1..] + temp path
   with inherited stdio; nonzero status errors
   "editor exited with status {status}"; contents read
   back as UTF-8 string (invalid UTF-8 is an error, the
   seed is not returned). *)
let run_editor_plan ~editor_cmd ~macos_or_linux =
  if editor_cmd = [] then Error "editor command is empty"
  else
    Ok
      ([ "candidate_homes := [codex_home; ~/.codex]" ]
       @ (if macos_or_linux then [ "candidate_homes += cwd/.codex" ] else [])
       @ [ "editor_directory(candidates, policy, cwd)";
           "tempfile_in(dir, suffix=.md) -> TempPath"; "write seed";
           "spawn editor_cmd + [temp_path], inherit stdio";
           "status success or error"; "read_to_string(temp_path)" ])

let editor_exit_error status = "editor exited with status " ^ status

(* ---- deciding goldens (registered, not run) ---- *)

type golden_case = {
  id : string;
  source : string;
  probe : string;
  pinned : string;
  alternative : string;
}

let golden_cases =
  [ { id = "clipboard-empty-no-backend";
      source = "upstream unit test";
      probe = "copy empty selection in tmux";
      pinned = "error nothing to copy, no backend attempted";
      alternative = "OSC 52 of empty payload emitted" };
    { id = "clipboard-osc52-cap-boundary";
      source = "upstream unit test";
      probe = "100000 and 100001 raw bytes";
      pinned = "100000 encodes, 100001 errors before encoding";
      alternative = "cap applies to encoded length" };
    { id = "clipboard-screen-chunk-252";
      source = "oracle pty";
      probe = "OSC 52 under GNU screen, long payload";
      pinned = "DCS chunks of at most 252 bytes";
      alternative = "single DCS passthrough" };
    { id = "clipboard-prefer-terminal-large";
      source = "upstream routing test";
      probe = "dev container, payload over cap, native ok";
      pinned = "native attempted, outcome Unconfirmed";
      alternative = "Confirmed, or terminal attempted first" };
    { id = "editor-empty-visual";
      source = "upstream unit test";
      probe = "VISUAL='' EDITOR=vi";
      pinned = "EmptyCommand, EDITOR not consulted";
      alternative = "falls through to EDITOR" };
    { id = "editor-writable-dir-rejected";
      source = "upstream unit test";
      probe = "editor dir inside writable root, second candidate clean";
      pinned = "second candidate used; all-writable errors writable wording";
      alternative = "first candidate used despite policy" };
    { id = "paste-path-unmatched-quote";
      source = "upstream unit test";
      probe = "paste O'Brien.png";
      pinned = "exact spelling kept as path";
      alternative = "None, or partial shlex result" } ]

let golden_ids_unique =
  let ids = List.map (fun c -> c.id) golden_cases in
  List.length ids = List.length (List.sort_uniq compare ids)

(* Precision corners stated as predicates over the
   transcribed functions. *)
let corner_osc52_cap_exact =
  (match osc52_sequence (String.make osc52_max_raw_bytes 'a') Direct with
   | Ok _ -> true
   | Error _ -> false)
  && (match osc52_sequence (String.make (osc52_max_raw_bytes + 1) 'a') Direct with
      | Ok _ -> false
      | Error _ -> true)

let corner_base64_padding =
  base64_encode "" = "" && base64_encode "f" = "Zg=="
  && base64_encode "fo" = "Zm8=" && base64_encode "foo" = "Zm9v"

let corner_chunk_reassembles =
  match osc52_sequence (String.make 500 'x') Chunked_dcs with
  | Error _ -> false
  | Ok wrapped ->
      (* every DCS chunk body <= 252 bytes *)
      let parts = String.split_on_char '\x1b' wrapped in
      List.for_all (fun p -> String.length p <= osc52_chunk_size + 2) parts
