(* Tui support round 6 line F production state (2026-12-27).
   Terminal probe / startup replay / image support / resize
   reflow / primary selection / program status / screen
   reader seeding / event stream / frame scheduling / link
   pointer / screen size policy, semantic 1:1 with upstream
   codex-rs/tui.  Fail-open first: malformed or partial
   terminal replies never become capabilities, paste is
   never consumed as a reply, queued gestures without mouse
   capture are dropped, failed writes keep cleanup armed,
   and a detected screen reader reduces motion even when
   persistence fails.  Registered unwired gap: live TUI
   loops do not yet delegate to this module; pins cover
   decision surfaces, not PTY frames. *)

(* ---- byte helpers ---- *)

let starts_with_at s i prefix =
  let n = String.length s and m = String.length prefix in
  i >= 0 && i + m <= n && String.sub s i m = prefix

let find_sub_from s start needle =
  let n = String.length s and m = String.length needle in
  let rec go i =
    if i + m > n then None
    else if String.sub s i m = needle then Some i
    else go (i + 1)
  in
  go (max 0 start)

let find_sub s needle = find_sub_from s 0 needle

let contains_sub s needle = find_sub s needle <> None

let all_indices s needle =
  let rec go i acc =
    match find_sub_from s i needle with
    | None -> List.rev acc
    | Some j -> go (j + 1) (j :: acc)
  in
  go 0 []

let is_digit c = c >= '0' && c <= '9'

let parse_u16 s =
  if s = "" || not (String.for_all is_digit s) then None
  else
    match int_of_string_opt s with
    | Some v when v <= 65535 -> Some v
    | _ -> None

(* ---- terminal probe reading ---- *)

let max_terminal_probe_bytes = 1024
let max_startup_probe_bytes = 64 * 1024
let max_terminal_csi_bytes = 64
let max_replayed_osc_bytes = 1024

(* Model of Tty.read_available: nothing is read once the
   deadline has passed or the byte budget is full; unread
   input stays queued for the normal event reader. *)
let probe_read_available ~queue ~buffer ~deadline_passed ~max_bytes =
  if deadline_passed || String.length buffer >= max_bytes then
    (buffer, queue)
  else
    let room = max_bytes - String.length buffer in
    let take = min room (String.length queue) in
    ( buffer ^ String.sub queue 0 take,
      String.sub queue take (String.length queue - take) )

let alternate_scroll_report input =
  match input with
  | "\x1b[?1007;1$y" | "\x1b[?1007;3$y" -> Some true
  | "\x1b[?1007;0$y" | "\x1b[?1007;2$y" | "\x1b[?1007;4$y" -> Some false
  | _ -> None

let find_device_status buffer =
  if contains_sub buffer "\x1b[0n" || contains_sub buffer "\x1b[3n"
  then Some ()
  else None

let parse_cursor_position buffer =
  let rec go = function
    | [] -> None
    | start :: rest ->
        let payload_start = start + 2 in
        let limit =
          min (String.length buffer)
            (payload_start + max_terminal_csi_bytes)
        in
        let rec find_r i =
          if i >= limit then None
          else if buffer.[i] = 'R' then Some i
          else find_r (i + 1)
        in
        (match find_r payload_start with
         | None -> go rest
         | Some end_ ->
             let payload =
               String.sub buffer payload_start (end_ - payload_start)
             in
             (match String.split_on_char ';' payload with
              | [ row; col ] ->
                  (match (parse_u16 row, parse_u16 col) with
                   | Some r, Some c ->
                       Some (max 0 (c - 1), max 0 (r - 1))
                   | _ -> go rest)
              | _ -> go rest))
  in
  go (all_indices buffer "\x1b[")

let find_keyboard_flags buffer =
  let rec go = function
    | [] -> None
    | start :: rest ->
        let payload_start = start + 3 in
        let limit =
          min (String.length buffer)
            (payload_start + max_terminal_csi_bytes)
        in
        let rec find_u i =
          if i >= limit then None
          else if buffer.[i] = 'u' then Some i
          else find_u (i + 1)
        in
        (match find_u payload_start with
         | Some end_ when end_ > payload_start ->
             let text =
               String.sub buffer payload_start (end_ - payload_start)
             in
             (match parse_u16 text with
              | Some bits when bits <= 255 -> Some bits
              | _ -> go rest)
         | _ -> go rest)
  in
  go (all_indices buffer "\x1b[?")

let find_primary_device_attributes buffer =
  let rec go = function
    | [] -> false
    | start :: rest ->
        let payload_start = start + 3 in
        let limit =
          min (String.length buffer)
            (payload_start + max_terminal_csi_bytes)
        in
        let rec find_c i =
          if i >= limit then None
          else if buffer.[i] = 'c' then Some i
          else find_c (i + 1)
        in
        (match find_c payload_start with
         | Some end_
           when end_ > payload_start
                && String.for_all
                     (fun ch -> is_digit ch || ch = ';')
                     (String.sub buffer payload_start
                        (end_ - payload_start)) ->
             true
         | _ -> go rest)
  in
  go (all_indices buffer "\x1b[?")

type keyboard_probe_state =
  | Pending
  | Unsupported_fallback
  | Supported
  | Supported_and_fallback

let parse_keyboard_enhancement_support buffer =
  match
    ( find_keyboard_flags buffer <> None,
      find_primary_device_attributes buffer )
  with
  | true, true -> Supported_and_fallback
  | true, false -> Supported
  | false, true -> Unsupported_fallback
  | false, false -> Pending

(* ---- OSC default colors ---- *)

let osc_payload_end buffer start =
  let n = String.length buffer in
  let rec go i =
    if i >= n then None
    else if buffer.[i] = '\x07' then Some (i - start, 1)
    else if buffer.[i] = '\x1b' && i + 1 < n && buffer.[i + 1] = '\\'
    then Some (i - start, 2)
    else go (i + 1)
  in
  go start

let hex_value s =
  let n = String.length s in
  if n = 0 || n > 4 then None
  else
    let rec go i acc =
      if i = n then Some acc
      else
        let c = s.[i] in
        let d =
          if is_digit c then Char.code c - Char.code '0'
          else if c >= 'a' && c <= 'f' then Char.code c - Char.code 'a' + 10
          else if c >= 'A' && c <= 'F' then Char.code c - Char.code 'A' + 10
          else -1
        in
        if d < 0 then None else go (i + 1) ((acc * 16) + d)
    in
    match go 0 0 with
    | None -> None
    | Some v ->
        let max_v = (1 lsl (4 * n)) - 1 in
        Some (v * 255 / max_v)

let parse_osc_rgb payload =
  let parts = String.split_on_char '/' payload in
  let comps =
    if starts_with_at payload 0 "rgba:" then
      match parts with
      | [ first; g; b; _alpha ] ->
          Some (String.sub first 5 (String.length first - 5), g, b)
      | _ -> None
    else if starts_with_at payload 0 "rgb:" then
      match parts with
      | [ first; g; b ] ->
          Some (String.sub first 4 (String.length first - 4), g, b)
      | _ -> None
    else None
  in
  match comps with
  | None -> None
  | Some (r, g, b) ->
      (match (hex_value r, hex_value g, hex_value b) with
       | Some r, Some g, Some b -> Some (r, g, b)
       | _ -> None)

let parse_osc_color buffer slot =
  let prefix = Printf.sprintf "\x1b]%d;" slot in
  match find_sub buffer prefix with
  | None -> None
  | Some start ->
      let payload_start = start + String.length prefix in
      (match osc_payload_end buffer payload_start with
       | None -> None
       | Some (len, _) ->
           parse_osc_rgb (String.sub buffer payload_start len))

type default_colors = {
  fg : (int * int * int) option;
  bg : int * int * int;
}

let parse_default_colors buffer =
  match parse_osc_color buffer 11 with
  | None -> None
  | Some bg -> Some { fg = parse_osc_color buffer 10; bg }

let user_message_bg_rgb (r, g, b) =
  let is_light = (r + g + b) / 3 > 128 in
  let shade c =
    if is_light then int_of_float (float_of_int c *. 0.96 +. 0.5)
    else
      int_of_float
        ((255.0 *. 0.12) +. (float_of_int c *. 0.88) +. 0.5)
  in
  (shade r, shade g, shade b)

(* ---- terminal identity / inline screen ---- *)

let device_attributes input prefix =
  let n = String.length input in
  let rec go i inside_paste =
    if i >= n then None
    else if input.[i] <> '\x1b' then go (i + 1) inside_paste
    else if starts_with_at input i "\x1b[200~" then go (i + 1) true
    else if starts_with_at input i "\x1b[201~" then go (i + 1) false
    else if inside_paste then go (i + 1) true
    else if starts_with_at input (i + 1) prefix then
      let payload_start = i + 1 + String.length prefix in
      let limit = min n (payload_start + 64) in
      let rec find_final j =
        if j >= limit then None
        else
          let code = Char.code input.[j] in
          if code >= 0x40 && code <= 0x7e then Some j
          else find_final (j + 1)
      in
      (match find_final payload_start with
       | Some end_ when input.[end_] = 'c' ->
           Some (String.sub input payload_start (end_ - payload_start))
       | _ -> go (i + 1) false)
    else go (i + 1) false
  in
  go 0 false

let requires_inline_screen ?display input =
  match
    (device_attributes input "[?", device_attributes input "[>")
  with
  | Some primary, Some secondary ->
      Some
        (match (primary, secondary) with
         | "1;2", "1;95;0" -> true
         | "61;1;21;22", "61;7600;1" ->
             not
               (match display with
                | Some value ->
                    (match String.rindex_opt value ':' with
                     | Some idx ->
                         let host = String.sub value 0 idx in
                         let number =
                           String.sub value (idx + 1)
                             (String.length value - idx - 1)
                         in
                         List.mem host
                           [ "localhost"; "127.0.0.1"; "[::1]"; "::1" ]
                         && String.length number > 0
                         && is_digit number.[0]
                     | None -> false)
                | None -> false)
         | _ -> false)
  | _ -> None

(* ---- startup probe ---- *)

type startup_probe = {
  alternate_scroll_enabled : bool option;
  cursor_position : (int * int) option;
  default_colors : default_colors option;
  keyboard_enhancement_supported : bool option;
  prefer_inline_screen : bool option;
  implicit_bidi : bool option;
  kitty_graphics : bool;
}

let empty_startup_probe =
  { alternate_scroll_enabled = None; cursor_position = None;
    default_colors = None; keyboard_enhancement_supported = None;
    prefer_inline_screen = None; implicit_bidi = None;
    kitty_graphics = false }

type keyboard_probe_mode = Query | Skip

let update_startup_probe probe saw_supported buffer mode =
  let probe =
    if probe.alternate_scroll_enabled = None then
      let rec scan i =
        if i + 11 > String.length buffer then None
        else
          match alternate_scroll_report (String.sub buffer i 11) with
          | Some _ as v -> v
          | None -> scan (i + 1)
      in
      { probe with alternate_scroll_enabled = scan 0 }
    else probe
  in
  let probe =
    if probe.cursor_position = None then
      { probe with cursor_position = parse_cursor_position buffer }
    else probe
  in
  let probe =
    match probe.default_colors with
    | None -> { probe with default_colors = parse_default_colors buffer }
    | Some colors when colors.fg = None ->
        { probe with default_colors = parse_default_colors buffer }
    | Some _ -> probe
  in
  let probe =
    if probe.prefer_inline_screen = None then
      { probe with
        prefer_inline_screen = requires_inline_screen buffer }
    else probe
  in
  if mode = Skip || probe.keyboard_enhancement_supported <> None then
    (probe, saw_supported)
  else
    match parse_keyboard_enhancement_support buffer with
    | Supported_and_fallback ->
        ({ probe with keyboard_enhancement_supported = Some true },
         saw_supported)
    | Supported -> (probe, true)
    | Unsupported_fallback ->
        ({ probe with keyboard_enhancement_supported = Some false },
         saw_supported)
    | Pending -> (probe, saw_supported)

let startup_probe_complete probe mode =
  probe.cursor_position <> None
  && (match probe.default_colors with
      | Some colors -> colors.fg <> None
      | None -> false)
  && probe.prefer_inline_screen <> None
  && (mode = Skip || probe.keyboard_enhancement_supported <> None)

let finish_startup_probe probe mode saw_supported =
  if mode = Query && probe.keyboard_enhancement_supported = None then
    { probe with
      keyboard_enhancement_supported =
        (if saw_supported then Some true else None) }
  else probe

(* Deadline-expired startup read: one update over the bytes
   already buffered, then finish. *)
let startup_probe_at_deadline ~buffer ~mode ~query_identity =
  let probe =
    { empty_startup_probe with
      prefer_inline_screen =
        (if query_identity then None else Some false) }
  in
  let probe, saw = update_startup_probe probe false buffer mode in
  finish_startup_probe probe mode saw

(* ---- startup replay ---- *)

type pending_color = { foreground : bool; background : bool }

let complete_color_frame_end input start =
  let limit = min (String.length input) (start + max_replayed_osc_bytes) in
  let rec go i =
    if i >= limit then None
    else
      match input.[i] with
      | '\x07' -> Some (i + 1 - start)
      | '\x03' | '\x04' -> None
      | '\x1b' ->
          if i + 1 < limit && input.[i + 1] = '\\' then
            Some (i + 2 - start)
          else None
      | _ -> go (i + 1)
  in
  go (start + 2)

let pending_color_replies input =
  let n = String.length input in
  let rec go cursor inside_paste pending =
    if cursor >= n then pending
    else if inside_paste then
      if starts_with_at input cursor "\x1b[201~" then
        go (cursor + 6) false pending
      else go (cursor + 1) true pending
    else if starts_with_at input cursor "\x1b[200~" then
      go (cursor + 6) true pending
    else if starts_with_at input cursor "\x1b]" then
      match complete_color_frame_end input cursor with
      | Some len ->
          let pending =
            if starts_with_at input cursor "\x1b]10;" then
              { pending with foreground = false }
            else if starts_with_at input cursor "\x1b]11;" then
              { pending with background = false }
            else pending
          in
          go (cursor + len) false pending
      | None -> go (cursor + 1) false pending
    else go (cursor + 1) false pending
  in
  go 0 false { foreground = true; background = true }

type startup_input = {
  replay : string;
  kitty_graphics : bool;
  implicit_bidi : bool option;
  pending : pending_color;
}

let parse_startup_input input ~probe_kitty_graphics ~probe_bidi =
  let n = String.length input in
  let pending0 = pending_color_replies input in
  let rec go cursor inside_paste replay kitty bidi pending =
    if cursor >= n then
      { replay; kitty_graphics = kitty; implicit_bidi = bidi; pending }
    else if
      cursor + 11 <= n
      && alternate_scroll_report (String.sub input cursor 11) <> None
    then go (cursor + 11) inside_paste replay kitty bidi pending
    else if
      probe_bidi && cursor + 7 <= n
      && starts_with_at input cursor "\x1b[8;"
      && input.[cursor + 4] >= '0' && input.[cursor + 4] <= '4'
      && input.[cursor + 5] = '$' && input.[cursor + 6] = 'y'
    then
      let mode = input.[cursor + 4] in
      let bidi =
        if mode = '0' then None else Some (mode = '1' || mode = '3')
      in
      go (cursor + 7) inside_paste replay kitty bidi pending
    else if inside_paste then
      if starts_with_at input cursor "\x1b[201~" then
        go (cursor + 6) false (replay ^ "\x1b[201~") kitty bidi pending
      else
        let slot =
          if starts_with_at input cursor "\x1b]10;" then Some 10
          else if starts_with_at input cursor "\x1b]11;" then Some 11
          else None
        in
        (match slot with
         | Some slot ->
             let bounded_end =
               min n (cursor + max_replayed_osc_bytes)
             in
             (match osc_payload_end input (cursor + 2) with
              | Some (len, term_len)
                when cursor + 2 + len + term_len <= bounded_end ->
                  let response =
                    String.sub input cursor (2 + len + term_len)
                  in
                  if
                    contains_sub response "\x1b[201~"
                    || parse_osc_color response slot = None
                  then
                    go (cursor + 1) true
                      (replay ^ String.make 1 input.[cursor])
                      kitty bidi pending
                  else
                    let pending =
                      if slot = 10 then
                        { pending with foreground = false }
                      else { pending with background = false }
                    in
                    go (cursor + 2 + len + term_len) true replay kitty
                      bidi pending
              | _ ->
                  go (cursor + 1) true
                    (replay ^ String.make 1 input.[cursor])
                    kitty bidi pending)
         | None ->
             go (cursor + 1) true
               (replay ^ String.make 1 input.[cursor])
               kitty bidi pending)
    else if starts_with_at input cursor "\x1b[200~" then
      go (cursor + 6) true (replay ^ "\x1b[200~") kitty bidi pending
    else if
      probe_kitty_graphics
      && starts_with_at input cursor "\x1b_Gi=31;"
    then
      let msg_start = cursor + 8 in
      let rec find_end i =
        if i >= n then None
        else
          let code = Char.code input.[i] in
          if code < 0x20 || code > 0x7e then Some i
          else find_end (i + 1)
      in
      (match find_end msg_start with
       | Some end_ when starts_with_at input end_ "\x1b\\" ->
           let message =
             String.sub input msg_start (end_ - msg_start)
           in
           go (end_ + 2) false replay (message = "OK") bidi pending
       | _ ->
           go (cursor + 1) false
             (replay ^ String.make 1 input.[cursor])
             kitty bidi pending)
    else if starts_with_at input cursor "\x1b]" then
      match osc_payload_end input (cursor + 2) with
      | Some (len, term_len) ->
          go (cursor + 2 + len + term_len) false replay kitty bidi
            pending
      | None ->
          let end_ = min n (cursor + max_replayed_osc_bytes) in
          { replay = replay ^ String.sub input cursor (end_ - cursor);
            kitty_graphics = kitty; implicit_bidi = bidi; pending }
    else
      go (cursor + 1) false
        (replay ^ String.make 1 input.[cursor])
        kitty bidi pending
  in
  go 0 false "" false None pending0

(* ---- pet image support ---- *)

type terminal_name =
  | Vs_code
  | Windows_terminal
  | Wez_term
  | Alacritty
  | Apple_terminal
  | Ghostty
  | Rex
  | Orca
  | Iterm2
  | Warp_terminal
  | Kitty_term
  | Konsole
  | Gnome_terminal
  | Vte
  | Dumb
  | Unknown_term

type multiplexer = Tmux | Zellij

type terminal_info = {
  name : terminal_name;
  term_program : string option;
  version : string option;
  term : string option;
  multiplexer : multiplexer option;
  backend_vte_version : int option option;
}

let terminal_info ?(term_program = None) ?(version = None)
    ?(term = None) ?(multiplexer = None) ?(backend_vte_version = None)
    name =
  { name; term_program; version; term; multiplexer;
    backend_vte_version }

type image_protocol = Kitty | Kitty_local_file | Sixel

type pet_unsupported =
  | Requires_virtual_placement
  | Unsafe_pane_placement
  | Upgrade_required
  | Terminal_unsupported

type pet_support =
  | Supported of image_protocol
  | Unsupported of pet_unsupported

let pet_unsupported_message = function
  | Requires_virtual_placement ->
      "Pets are unavailable in this tmux pane. Use fullscreen Codex \
       with allow-passthrough all, or run Codex outside tmux."
  | Unsafe_pane_placement ->
      "Pets are disabled in Zellij. Terminal images don\xe2\x80\x99t \
       stay reliably pane-local in Zellij. Run Codex outside Zellij \
       to use pets."
  | Upgrade_required ->
      "Pets require iTerm2 3.6 or newer. Upgrade iTerm2 to use \
       terminal pets."
  | Terminal_unsupported ->
      "Pets aren\xe2\x80\x99t available in this terminal. Terminal \
       pets need image support, and this terminal environment \
       doesn\xe2\x80\x99t expose a supported image protocol. Try a \
       terminal with Kitty graphics or Sixel support, or run Codex \
       outside tmux."

let parse_dotted_version version =
  match version with
  | None -> None
  | Some v ->
      let num s =
        if s <> "" && String.for_all is_digit s then
          int_of_string_opt s
        else None
      in
      (match String.split_on_char '.' v with
       | [ major ] ->
           (match num major with
            | Some a -> Some (a, 0, 0)
            | None -> None)
       | [ major; minor ] ->
           (match (num major, num minor) with
            | Some a, Some b -> Some (a, b, 0)
            | _ -> None)
       | [ major; minor; patch ] ->
           (match (num major, num minor, num patch) with
            | Some a, Some b, Some c -> Some (a, b, c)
            | _ -> None)
       | _ -> None)

let field_contains value needle =
  match value with
  | None -> false
  | Some v -> contains_sub (String.lowercase_ascii v) needle

let is_iterm2 info =
  info.name = Iterm2 || field_contains info.term_program "iterm"

let pet_image_support_for_terminal info =
  match info.multiplexer with
  | Some Tmux -> Unsupported Requires_virtual_placement
  | Some Zellij -> Unsupported Unsafe_pane_placement
  | None ->
      if
        is_iterm2 info
        && (match parse_dotted_version info.version with
            | Some v -> v >= (3, 6, 0)
            | None -> false)
      then Supported Kitty_local_file
      else if is_iterm2 info then Unsupported Upgrade_required
      else if
        List.mem info.name [ Ghostty; Kitty_term; Rex; Wez_term ]
        || field_contains info.term "kitty"
        || field_contains info.term "ghostty"
        || field_contains info.term "wezterm"
        || field_contains info.term_program "kitty"
        || field_contains info.term_program "ghostty"
        || field_contains info.term_program "wezterm"
      then Supported Kitty
      else if
        info.name = Windows_terminal
        || field_contains info.term "sixel"
        || field_contains info.term "mlterm"
        || field_contains info.term "foot"
      then Supported Sixel
      else Unsupported Terminal_unsupported

let supports_orca_kitty_graphics info protocol term sty_present =
  info.multiplexer = None
  && protocol = Some "kitty"
  && not sty_present
  && not
       (match term with
        | Some t ->
            t = "dumb" || starts_with_at t 0 "screen"
            || starts_with_at t 0 "tmux"
        | None -> false)

let image_support_for_environment info ~orca_protocol ~term_env
    ~sty_present ~kitty_window_id ~wezterm_env =
  if info.name = Orca then
    if supports_orca_kitty_graphics info orca_protocol term_env
         sty_present
    then Supported Kitty
    else Unsupported Terminal_unsupported
  else if kitty_window_id then Supported Kitty
  else if wezterm_env then Supported Kitty
  else pet_image_support_for_terminal info

(* ---- resize reflow cap ---- *)

let fallback_max_rows = 1000

type reflow_config = Auto | Disabled | Limit of int

let auto_resize_reflow_max_rows name running_in_vscode =
  if running_in_vscode then 1000
  else
    match name with
    | Vs_code -> 1000
    | Windows_terminal -> 9001
    | Wez_term -> 3500
    | Alacritty -> 10000
    | _ -> fallback_max_rows

let resize_reflow_max_rows config name running_in_vscode =
  match config with
  | Auto -> Some (auto_resize_reflow_max_rows name running_in_vscode)
  | Disabled -> None
  | Limit n -> Some n

(* ---- Wayland primary selection ---- *)

type primary_probe = Probe_ok of bool | Missing_protocol | No_seats

let wayland_primary_available probe display same_session =
  let number =
    match display with
    | None -> None
    | Some d ->
        (match String.rindex_opt d ':' with
         | None -> None
         | Some idx ->
             let host = String.sub d 0 idx in
             if host <> "" && host <> "unix/" then None
             else
               let suffix =
                 String.sub d (idx + 1) (String.length d - idx - 1)
               in
               let first =
                 match String.split_on_char '.' suffix with
                 | f :: _ -> f
                 | [] -> ""
               in
               if first <> "" && String.for_all is_digit first then
                 int_of_string_opt first
               else None)
  in
  match probe with
  | Probe_ok supported ->
      supported && (display = None || number <> None)
  | Missing_protocol ->
      (match number with Some n -> same_session n | None -> false)
  | No_seats -> false

(* ---- terminal program status ---- *)

type program_status_kind = Permission | Question | Auth

type program_status =
  | Idle
  | Working
  | Blocked of program_status_kind
  | Done
  | Error_status

let iterm_label = function
  | Idle | Done | Error_status -> "Idle"
  | Working -> "Working"
  | Blocked _ -> "Waiting"

let iterm_indicator = function
  | Idle | Done | Error_status -> "#00d75f"
  | Working -> "#ff9500"
  | Blocked _ -> "#5f87ff"

let protocol_state = function
  | Idle -> "idle"
  | Working -> "working"
  | Blocked _ -> "blocked"
  | Done -> "done"
  | Error_status -> "error"

let encode_program_status ?id status detail emit_iterm =
  let buf = Buffer.create 64 in
  if emit_iterm then
    Buffer.add_string buf
      (Printf.sprintf
         "\x1b]21337;status=%s;indicator=%s;status-color=;detail=%s\x07"
         (iterm_label status) (iterm_indicator status) detail);
  Buffer.add_string buf
    (Printf.sprintf "\x1b]7501;state=%s:app=codex"
       (protocol_state status));
  (match status with
   | Blocked kind ->
       Buffer.add_string buf
         (":kind="
         ^ (match kind with
            | Permission -> "permission"
            | Question -> "question"
            | Auth -> "auth"))
   | _ -> ());
  (match id with
   | Some id -> Buffer.add_string buf (":id=" ^ id)
   | None -> ());
  Buffer.add_string buf "\x1b\\";
  Buffer.contents buf

let encode_clear_program_status ?id emit_iterm =
  let buf = Buffer.create 64 in
  if emit_iterm then
    Buffer.add_string buf
      "\x1b]21337;status=;indicator=;status-color=;detail=\x07";
  Buffer.add_string buf "\x1b]7501;state=clear";
  (match id with
   | Some id -> Buffer.add_string buf (":id=" ^ id)
   | None -> ());
  Buffer.add_string buf "\x1b\\";
  Buffer.contents buf

(* UTF-8 decode to codepoints with byte slices preserved. *)
let utf8_chars s =
  let n = String.length s in
  let rec go i acc =
    if i >= n then List.rev acc
    else
      let b = Char.code s.[i] in
      let len, cp =
        if b < 0x80 then (1, b)
        else if b >= 0xC2 && b < 0xE0 && i + 1 < n then
          (2, ((b land 0x1F) lsl 6) lor (Char.code s.[i + 1] land 0x3F))
        else if b >= 0xE0 && b < 0xF0 && i + 2 < n then
          ( 3,
            ((b land 0x0F) lsl 12)
            lor ((Char.code s.[i + 1] land 0x3F) lsl 6)
            lor (Char.code s.[i + 2] land 0x3F) )
        else if b >= 0xF0 && i + 3 < n then
          ( 4,
            ((b land 0x07) lsl 18)
            lor ((Char.code s.[i + 1] land 0x3F) lsl 12)
            lor ((Char.code s.[i + 2] land 0x3F) lsl 6)
            lor (Char.code s.[i + 3] land 0x3F) )
        else (1, b)
      in
      go (i + len) ((cp, String.sub s i len) :: acc)
  in
  go 0 []

let is_disallowed_title_char cp =
  cp < 0x20 || (cp >= 0x7F && cp <= 0x9F)
  || List.mem cp [ 0x00AD; 0x034F; 0x061C; 0x180E; 0xFEFF ]
  || (cp >= 0x200B && cp <= 0x200F)
  || (cp >= 0x202A && cp <= 0x202E)
  || (cp >= 0x2060 && cp <= 0x206F)
  || (cp >= 0xFE00 && cp <= 0xFE0F)
  || (cp >= 0xFFF9 && cp <= 0xFFFB)
  || (cp >= 0x1BCA0 && cp <= 0x1BCA3)
  || (cp >= 0xE0100 && cp <= 0xE01EF)

let sanitize_terminal_title title =
  let buf = Buffer.create 64 in
  let written = ref 0 in
  let pending_space = ref false in
  List.iter
    (fun (cp, bytes) ->
      if cp = 0x20 || cp = 0x09 || cp = 0x0A || cp = 0x0D
         || cp = 0x0B || cp = 0x0C
      then pending_space := Buffer.length buf > 0
      else if is_disallowed_title_char cp then ()
      else if !written < 240 then begin
        if !pending_space && 240 - !written > 1 then begin
          Buffer.add_char buf ' ';
          incr written;
          pending_space := false
        end;
        if !written < 240 then begin
          Buffer.add_string buf bytes;
          incr written
        end
      end)
    (utf8_chars title);
  Buffer.contents buf

let sanitize_iterm_session_detail detail =
  let detail = sanitize_terminal_title detail in
  let buf = Buffer.create (String.length detail + 8) in
  String.iter
    (fun c ->
      if c = ';' || c = '\\' then Buffer.add_char buf '\\';
      Buffer.add_char buf c)
    detail;
  Buffer.contents buf

type cached_status = Cleared | Reported of program_status | Invalidated

type session_status_state = {
  mutable last_status : cached_status;
  mutable last_detail : string;
}

let new_session_status () =
  { last_status = Cleared; last_detail = "" }

(* Cache changes only after a successful emit; identical
   status+detail is deduplicated. *)
let session_status_update state status detail emit =
  if state.last_status = status && state.last_detail = detail then
    Ok ()
  else
    match emit () with
    | Error e -> Error e
    | Ok () ->
        state.last_status <- status;
        state.last_detail <- detail;
        Ok ()

let session_status_invalidate state =
  if state.last_status <> Cleared then state.last_status <- Invalidated

type program_status_support = { osc_7501 : bool; osc_21337 : bool }

let terminal_program_status_support info stdout_is_terminal
    screen_active =
  let osc_7501 =
    stdout_is_terminal
    &&
    match info.backend_vte_version with
    | Some version ->
        (match version with None -> true | Some v -> v >= 5400)
    | None -> true
  in
  let osc_21337 =
    osc_7501 && info.name = Iterm2 && info.multiplexer = None
    && not screen_active
  in
  { osc_7501; osc_21337 }

(* ---- screen reader seeding ---- *)

let detection_timeout_ms = 450

type motion_mode = Animated | Reduced

let motion_of_animations_enabled enabled =
  if enabled then Animated else Reduced

(* Minimal TOML surface for the seeded keys: table headers,
   comments, and scalar assignments.  Anything else is
   invalid and its contents are never echoed in the error. *)
let toml_line_valid line =
  let t = String.trim line in
  if t = "" || t.[0] = '#' then true
  else if t.[0] = '[' then
    String.length t >= 3 && t.[String.length t - 1] = ']'
  else
    match String.index_opt t '=' with
    | None -> false
    | Some idx ->
        let key = String.trim (String.sub t 0 idx) in
        let rest =
          String.trim
            (String.sub t (idx + 1) (String.length t - idx - 1))
        in
        let value =
          match String.index_opt rest '#' with
          | Some h when not (String.length rest > 0 && rest.[0] = '"') ->
              String.trim (String.sub rest 0 h)
          | _ -> rest
        in
        key <> ""
        && String.for_all
             (fun c ->
               (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
               || is_digit c || c = '_' || c = '-' || c = '.')
             key
        && (value = "true" || value = "false"
            || (String.length value >= 2 && value.[0] = '"'
                && value.[String.length value - 1] = '"')
            || (value <> ""
                && String.for_all
                     (fun c -> is_digit c || c = '-' || c = '.')
                     value))

let toml_valid contents =
  List.for_all toml_line_valid (String.split_on_char '\n' contents)

let tui_key_present contents key =
  let in_tui = ref false in
  let found = ref false in
  List.iter
    (fun line ->
      let t = String.trim line in
      if String.length t >= 2 && t.[0] = '[' then
        in_tui := t = "[tui]"
      else if !in_tui then
        match String.index_opt t '=' with
        | Some idx ->
            if String.trim (String.sub t 0 idx) = key then
              found := true
        | None -> ())
    (String.split_on_char '\n' contents);
  !found

type sr_result = {
  file : string option;
  error : string option;
  probed : bool;
  elapsed_ms : int;
  mode : motion_mode;
}

(* [during] models edits landing while detection runs;
   [detected]=None models the detection timeout.  A marker
   already present (either value) skips probing entirely. *)
let screen_reader_initialize_file ~initial ~animations_configured
    ~during ~detected ~write_fails =
  let initial_text = Option.value initial ~default:"" in
  if initial <> None && not (toml_valid initial_text) then
    { file = initial; error = Some "invalid TOML in user config";
      probed = false; elapsed_ms = 0; mode = Animated }
  else if
    initial <> None
    && tui_key_present initial_text "screen_reader_detection_done"
  then
    { file = initial; error = None; probed = false; elapsed_ms = 0;
      mode = Animated }
  else
    let elapsed_ms, detected =
      match detected with
      | None -> (detection_timeout_ms, false)
      | Some d -> (0, d)
    in
    let mode = motion_of_animations_enabled (not detected) in
    let current = match during with Some c -> Some c | None -> initial in
    let current_text = Option.value current ~default:"" in
    if current <> None && not (toml_valid current_text) then
      { file = current; error = Some "invalid TOML in user config";
        probed = true; elapsed_ms; mode }
    else if
      current <> None
      && tui_key_present current_text "screen_reader_detection_done"
    then
      { file = current; error = None; probed = true; elapsed_ms; mode }
    else
      let seed_animations =
        detected && not animations_configured
        && not (tui_key_present current_text "animations")
      in
      let additions =
        (if seed_animations then "animations = false\n" else "")
        ^ "screen_reader_detection_done = true\n"
      in
      let text =
        if contains_sub current_text "[tui]" then
          current_text ^ additions
        else "[tui]\n" ^ additions
      in
      if write_fails then
        { file = current; error = Some "write failed"; probed = true;
          elapsed_ms; mode }
      else
        { file = Some text; error = None; probed = true; elapsed_ms;
          mode }

(* Layer-aware entry: a temporary CLI override is not a
   configured user preference and never suppresses seeding;
   the detected mode survives failed persistence. *)
let screen_reader_initialize_with_probe ~user_animations_present
    ~detection_done_present ~initial ~detected ~write_fails =
  if detection_done_present then
    { file = initial; error = None; probed = false; elapsed_ms = 0;
      mode = Animated }
  else
    screen_reader_initialize_file ~initial
      ~animations_configured:user_animations_present ~during:None
      ~detected:(Some detected) ~write_fails

(* Persisted animations=false renders the status header
   without scheduling animation frames (D snapshot surface:
   wording pinned, frame format frozen). *)
let status_header_render ~animations ~header =
  let frame_requested = animations in
  let line =
    Printf.sprintf "%s (0s \xe2\x80\xa2 esc to interrupt)" header
  in
  let display_width = List.length (utf8_chars line) in
  let padded =
    line ^ String.make (max 0 (60 - display_width)) ' '
  in
  (frame_requested, padded)

(* ---- event stream ---- *)

type mouse_kind =
  | Down_left
  | Up_left
  | Drag_left
  | Moved
  | Scroll_up
  | Scroll_down

type key_kind = Press | Repeat | Release

type term_event =
  | Key of string * key_kind * bool (* code, kind, plain modifiers *)
  | Paste of string
  | Mouse of mouse_kind * int * int * string
  | Focus_gained
  | Focus_lost
  | Resize of (int * int)
  | Cell_size
  | Draw
  | Resume
  | Select_mention
  | Stream_error
  | Stream_eof

let should_forward_mouse kind capture_disabled =
  (not capture_disabled) || kind = Scroll_up || kind = Scroll_down

let is_left_drag = function Mouse (Drag_left, _, _, _) -> true | _ -> false

type event_stream = {
  mutable queue : term_event list;
  mutable pending : term_event list;
  mutable paused : bool;
  mutable focused : bool;
  mutable coalesce_divider_drags : bool;
  mutable capture_disabled : bool;
  mutable draw_pending : bool;
  mutable draw_lagged : bool;
  mutable drain_failed : bool;
  mutable source_restarted : bool;
}

let new_event_stream () =
  { queue = []; pending = []; paused = false; focused = true;
    coalesce_divider_drags = false; capture_disabled = false;
    draw_pending = false; draw_lagged = false; drain_failed = false;
    source_restarted = false }

let send_event stream event = stream.queue <- stream.queue @ [ event ]

(* Broadcast capacity 1: a second send before receipt lags. *)
let send_draw stream =
  if stream.draw_pending then stream.draw_lagged <- true;
  stream.draw_pending <- true

let map_event stream event =
  match event with
  | Focus_gained ->
      stream.focused <- true;
      Some Focus_gained
  | Focus_lost ->
      stream.focused <- false;
      Some Focus_lost
  | Mouse (kind, _, _, _) ->
      if should_forward_mouse kind stream.capture_disabled then
        Some event
      else None
  | Cell_size -> None
  | other -> Some other

type poll_result = Ready of term_event option | Pending_poll

let rec next_event stream =
  if stream.drain_failed && not stream.paused then Ready None
  else
    match stream.pending with
    | event :: rest when not stream.paused ->
        stream.pending <- rest;
        (match event with
         | Select_mention -> Ready (Some Select_mention)
         | _ ->
             (match map_event stream event with
              | Some mapped -> Ready (Some mapped)
              | None -> next_event stream))
    | _ ->
        if stream.paused then Pending_poll
        else
          match stream.queue with
          | [] ->
              if stream.draw_pending || stream.draw_lagged then begin
                stream.draw_pending <- false;
                stream.draw_lagged <- false;
                Ready (Some Draw)
              end
              else Pending_poll
          | (Stream_error | Stream_eof) :: rest ->
              stream.queue <- rest;
              stream.source_restarted <- true;
              Ready None
          | event :: rest ->
              let event, rest =
                if stream.coalesce_divider_drags && is_left_drag event
                then
                  let rec coalesce current remaining budget =
                    match remaining with
                    | next :: tail
                      when budget > 0 && is_left_drag next ->
                        coalesce next tail (budget - 1)
                    | _ -> (current, remaining)
                  in
                  coalesce event rest 63
                else (event, rest)
              in
              stream.queue <- rest;
              (match map_event stream event with
               | Some mapped -> Ready (Some mapped)
               | None -> next_event stream)

let pause_events stream =
  stream.paused <- true;
  stream.pending <-
    List.filter
      (fun e -> e = Focus_gained || e = Focus_lost)
      stream.pending

let resume_events stream =
  stream.paused <- false;
  stream.source_restarted <- true

(* Consume only the cancel key; earlier input is preserved
   in order, with sending Enter/Tab demoted to a mention
   selection and other sending keys dropped. *)
let wait_for_cancel stream ~cancel ~sends =
  let rec scan before = function
    | [] -> false
    | (Key (code, kind, plain) as event) :: rest
      when cancel code kind ->
        let kept =
          List.filter_map
            (fun e ->
              match e with
              | Key (c, _, p) when sends c ->
                  if p && (c = "Enter" || c = "Tab") then
                    Some Select_mention
                  else None
              | other -> Some other)
            (List.rev before)
        in
        stream.pending <- stream.pending @ kept;
        stream.queue <- rest;
        ignore event;
        ignore plain;
        true
    | event :: rest -> scan (event :: before) rest
  in
  if stream.drain_failed || stream.paused then false
  else scan [] stream.queue

let selection_escape_benign = function
  | Key (_, Release, _) -> true
  | Mouse (Moved, _, _, _) -> true
  | Focus_gained | Focus_lost | Resize _ | Cell_size -> true
  | _ -> false

(* Escape never overtakes earlier Enter/paste input. *)
let wait_for_selection_escape stream =
  wait_for_cancel stream
    ~cancel:(fun code kind ->
      code = "Esc" && kind = Press
      && List.for_all selection_escape_benign stream.pending
      && List.for_all selection_escape_benign
           (let rec before_esc acc = function
              | [] -> List.rev acc
              | Key ("Esc", Press, _) :: _ -> List.rev acc
              | e :: rest -> before_esc (e :: acc) rest
            in
            before_esc [] stream.queue))
    ~sends:(fun _ -> false)
  || begin
       (* Not consumed: everything scanned stays pending in
          order, Escape included. *)
       if
         List.exists
           (function Key ("Esc", Press, _) -> true | _ -> false)
           stream.queue
       then begin
         stream.pending <- stream.pending @ stream.queue;
         stream.queue <- []
       end;
       false
     end

(* ---- frame scheduling ---- *)

let min_frame_interval_ns = 8_333_334

type frame_scheduler = {
  mutable now_ns : int;
  mutable requests : int list;
  mutable next_deadline : int option;
  mutable last_emitted : int option;
  mutable draws : int list;
}

let new_frame_scheduler () =
  { now_ns = 0; requests = []; next_deadline = None;
    last_emitted = None; draws = [] }

let clamp_deadline scheduler requested =
  match scheduler.last_emitted with
  | None -> requested
  | Some last -> max requested (last + min_frame_interval_ns)

let schedule_frame_in scheduler delay_ns =
  scheduler.requests <-
    scheduler.requests @ [ scheduler.now_ns + delay_ns ]

let schedule_frame scheduler = schedule_frame_in scheduler 0

(* Advance the paused clock; requests received before the
   deadline coalesce into one draw, emitted at the moment
   the scheduler observes the deadline has passed. *)
let advance_frames scheduler delta_ns =
  scheduler.now_ns <- scheduler.now_ns + delta_ns;
  List.iter
    (fun req ->
      let clamped = clamp_deadline scheduler req in
      scheduler.next_deadline <-
        Some
          (match scheduler.next_deadline with
           | None -> clamped
           | Some cur -> min cur clamped))
    scheduler.requests;
  scheduler.requests <- [];
  match scheduler.next_deadline with
  | Some deadline when deadline <= scheduler.now_ns ->
      scheduler.next_deadline <- None;
      scheduler.last_emitted <- Some scheduler.now_ns;
      scheduler.draws <- scheduler.draws @ [ scheduler.now_ns ];
      1
  | _ -> 0

let frame_rate_clamp last_emitted requested =
  match last_emitted with
  | None -> requested
  | Some last -> max requested (last + min_frame_interval_ns)

(* ---- link pointer ---- *)

type pointer_shape = Default_shape | Link_shape | Resize_shape

type pointer_reset = Reset_text | Reset_release

let pointer_reset_detect name multiplexer =
  if multiplexer <> None then None
  else
    match name with
    | Kitty_term -> Some Reset_release
    | Ghostty -> Some Reset_text
    | _ -> None

type link_pointer = { mutable state : int }

let new_link_pointer () = { state = 0 }

let shape_code = function
  | Default_shape -> 1
  | Link_shape -> 2
  | Resize_shape -> 3

let shape_sequence = function
  | Default_shape -> "\x1b]22;default\x1b\\"
  | Link_shape -> "\x1b]22;pointer\x1b\\"
  | Resize_shape -> "\x1b]22;ew-resize\x1b\\"

(* A failed write leaves the previous shape unknown (255)
   so cleanup stays armed and the update is retried. *)
let pointer_update pointer ~write_fails shape =
  let next = shape_code shape in
  if pointer.state = next || (pointer.state = 0 && shape = Default_shape)
  then Ok ""
  else begin
    pointer.state <- next;
    if write_fails then begin
      pointer.state <- 255;
      Error "write failed"
    end
    else Ok (shape_sequence shape)
  end

let pointer_restore pointer ~write_fails reset =
  if pointer.state = 0 then Ok ""
  else if write_fails then Error "write failed"
  else begin
    pointer.state <- 0;
    Ok
      (match reset with
       | Reset_release -> "\x1b]22;\x1b\\"
       | Reset_text -> "\x1b]22;text\x1b\\")
  end

type pointer_screen = {
  pointer : link_pointer;
  reset : pointer_reset option;
  mutable capture : bool;
}

let new_pointer_screen reset =
  { pointer = new_link_pointer (); reset; capture = false }

let screen_configure_capture screen capture =
  screen.capture <- capture

let screen_set_pointer screen shape =
  match screen.reset with
  | Some _ when screen.capture ->
      pointer_update screen.pointer ~write_fails:false shape
  | _ -> Ok ""

(* Release restores the pointer first, even after moving
   off the link, and disables further shape updates. *)
let screen_release_input screen =
  let out =
    match screen.reset with
    | Some reset ->
        pointer_restore screen.pointer ~write_fails:false reset
    | None -> Ok ""
  in
  screen.capture <- false;
  out

type link_hover = { mutable mouse : term_event option }

let new_link_hover () = { mouse = None }

let hover_observe hover event =
  match event with
  | Mouse (kind, _, _, _) ->
      hover.mouse <-
        (match kind with
         | Down_left | Drag_left -> None
         | _ -> Some event)
  | Key (_, _, _) -> ()
  | Focus_lost | Resize _ | Resume -> hover.mouse <- None
  | _ -> ()

(* ---- screen size policy ---- *)

type screen_size_policy = {
  mutable backend : int * int;
  mutable cached : int * int;
  mutable pending_recheck_at : int option;
  mutable pending_draw_size : (int * int) option;
  mutable deferred_size : (int * int) option;
  mutable now_ms : int;
  mutable frame_requests : int list;
}

let new_screen_size_policy backend =
  { backend; cached = backend; pending_recheck_at = None;
    pending_draw_size = None; deferred_size = None; now_ms = 0;
    frame_requests = [] }

let schedule_screen_size_recheck policy delay_ms =
  policy.pending_recheck_at <- Some (policy.now_ms + delay_ms);
  policy.frame_requests <- policy.frame_requests @ [ delay_ms ]

let defer_screen_size policy size = policy.deferred_size <- Some size

let rec screen_size_for_event policy event =
  (match event with
   | Resize _ -> schedule_screen_size_recheck policy 75
   | Draw | Focus_gained ->
       (match policy.pending_recheck_at with
        | Some deadline when policy.now_ms < deadline ->
            policy.frame_requests <-
              policy.frame_requests @ [ deadline - policy.now_ms ]
        | Some _ -> ()
        | None -> ())
   | _ -> ());
  let recheck_due =
    match (event, policy.pending_recheck_at) with
    | (Draw | Focus_gained), Some deadline ->
        policy.now_ms >= deadline
    | _ -> false
  in
  if recheck_due then screen_size_for_event policy Resume
  else
    let size =
      match event with
      | Resize size ->
          policy.deferred_size <- None;
          size
      | Resume ->
          policy.pending_recheck_at <- None;
          policy.deferred_size <- None;
          policy.backend
      | Draw | Focus_gained ->
          (match policy.deferred_size with
           | Some size ->
               policy.deferred_size <- None;
               size
           | None -> policy.cached)
      | _ -> policy.cached
    in
    policy.pending_draw_size <-
      (match event with
       | Key _ | Mouse _ | Paste _ | Focus_lost -> None
       | _ -> Some size);
    size

let take_event_screen_size policy =
  match policy.pending_draw_size with
  | Some size ->
      policy.pending_draw_size <- None;
      size
  | None ->
      policy.pending_recheck_at <- None;
      policy.deferred_size <- None;
      policy.backend

(* An early paint must not cancel the settled-size recheck. *)
let prepare_draw_size policy =
  let pending = policy.pending_recheck_at in
  let size = take_event_screen_size policy in
  policy.pending_recheck_at <- pending;
  policy.pending_draw_size <- Some size;
  size

let draw_with_resize_reflow policy =
  policy.pending_draw_size <- None

let terminal_resize_cached policy size = policy.cached <- size

let enter_alt_screen policy = policy.cached <- policy.backend
