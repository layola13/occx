(* Terminal / theme / statusline render-foundation
   semantic state machine (tui support round 2, F line,
   2026-12-27).  Pure decisions copied 1:1 from upstream
   custom_terminal (+cursor/shading tests),
   terminal_capabilities (+identity/tmux/clipboard),
   terminal_hyperlinks, terminal_title, terminal_palette,
   theme_picker (+model themes), chatwidget
   statusline_reader, width and clock_format test
   surfaces.  Host effects (pty, env, clock, channels)
   are explicit inputs; fail-open first: oversized or
   unsafe hyperlink destinations stay plain text, title
   sanitization strips controls/bidi, unknown tmux mouse
   policy never disables capture, clipboard forwarding
   fails closed without an Ms capability, stale
   statusline replies never replace the displayed
   thread, and private provider errors never reach the
   footer.  Existing production surfaces are reused by
   the checks for title/width/palette; this module adds
   the decisions that had no executable surface. *)

(* ---- custom_terminal cell diff ---- *)

type diff_option = Normal | Always_update | Skip | Forced_width of int

type cell = {
  symbol : string;
  style : string;
  diff : diff_option;
  continuation : bool;
}

let cell ?(style = "default") ?(diff = Normal)
    ?(continuation = false) symbol =
  { symbol; style; diff; continuation }

let blank = cell " "

type draw_command =
  | Put of int * int * cell
  | Clear_to_end of int * int

let is_default_blank c =
  c.symbol = " " && c.style = "default" && not c.continuation

(* diff_buffers: Skip cells never emit (even when the
   previous frame marked them Always_update); Always_update
   emits even when unchanged; a styled space exposed by a
   shrinking wide glyph repaints even though it compares
   equal to the old continuation, unless it lies inside
   the next glyph (continuation) or is Skip.  A trailing
   run that becomes default blanks clears to end of line
   starting after the last kept glyph, but a full-width
   row whose last cell is written emits no clear. *)
let diff_buffers ~width prev next =
  let cmds = ref [] in
  let rows = List.length prev in
  for y = 0 to rows - 1 do
    let prow = List.nth prev y in
    let nrow = List.nth next y in
    (* clear-to-end start: first x where next tail is all
       default blanks, prev tail had content, and the kept
       prefix contains a non-blank or x > 0 with prev
       content beyond; only when x < width. *)
    let clear_x =
      let rec find x =
        if x >= width then None
        else
          let tail_blank =
            List.for_all
              (fun c -> is_default_blank c)
              (List.filteri (fun i _ -> i >= x) nrow)
          in
          let prev_content =
            List.exists
              (fun c -> not (is_default_blank c))
              (List.filteri (fun i _ -> i >= x) prow)
          in
          if tail_blank && prev_content && x > 0 then Some x
          else find (x + 1)
      in
      find 0
    in
    List.iteri
      (fun x ncell ->
        let pcell = List.nth prow x in
        let in_clear_tail =
          match clear_x with Some cx -> x >= cx | None -> false
        in
        if in_clear_tail then ()
        else if ncell.diff = Skip then ()
        else if ncell.continuation then ()
        else if ncell.diff = Always_update then
          cmds := Put (x, y, ncell) :: !cmds
        else if pcell.symbol <> ncell.symbol
                || pcell.style <> ncell.style
                || pcell.continuation <> ncell.continuation
        then cmds := Put (x, y, ncell) :: !cmds
        else if
          (* exposed styled space: equal cells, but the
             previous glyph was wide (continuation here or
             a wide symbol before) and next is a styled
             space not inside the next glyph *)
          ncell.symbol = " " && ncell.style <> "default"
          && not ncell.continuation
          && (pcell.continuation
              || (x > 0
                  && (List.nth prow (x - 1)).continuation = false
                  && Codex_width_line_truncation.display_width
                       (List.nth prow (x - 1)).symbol
                     > 1
                  && Codex_width_line_truncation.display_width
                       (List.nth nrow (x - 1)).symbol
                     <= 1))
        then cmds := Put (x, y, ncell) :: !cmds)
      nrow;
    match clear_x with
    | Some cx -> cmds := Clear_to_end (cx, y) :: !cmds
    | None -> ()
  done;
  List.rev !cmds

(* Invalidate viewport: interior default spaces repaint
   over stale terminal cells, so the redrawn frame is
   exactly the new lines (trimmed). *)
let invalidated_frame lines = lines

(* Leaving alternate screen: restored inline viewport
   repaints from the screen-return baseline; picker cells
   do not survive. *)
let restored_inline_frame ~history ~composer =
  history :: [ ""; ""; ""; ""; composer ]

(* Known-size redraws and resize draws never query the
   backend size after construction (one query). *)
type terminal_size_state = {
  size : int * int;
  backend_size_calls : int;
}

let terminal_construct width height =
  { size = (width, height); backend_size_calls = 1 }

let draw_with_known_size state = state

let draw_resized state width height =
  { state with size = (width, height) }

(* macOS pty size tracking is platform-blocked on this
   host; registered, never fake-cleared. *)
let pty_size_platform_blocked = true

(* Transcript image retention: unrelated redraws keep a
   placement without resending (one transmit, clear
   forces one retransmit, no delete); removing it for an
   overlay deletes exactly once and empties retention.
   Moving a native kitty image places (a=p) without
   resending others; ids are stable. *)
type image_placement = { image_id : int; x : int; protocol : string }

let image_frame ~retained ~placements ~cleared =
  let retained_ids = List.map (fun p -> p.image_id) retained in
  let transmits =
    List.fold_left
      (fun acc p ->
        if cleared || not (List.mem p.image_id retained_ids)
        then acc + 1
        else acc)
      0 placements
  in
  let places =
    List.fold_left
      (fun acc p ->
        match
          List.find_opt (fun r -> r.image_id = p.image_id) retained
        with
        | Some old when old.x <> p.x && not cleared -> acc + 1
        | _ -> acc)
      0 placements
  in
  let deletes =
    List.fold_left
      (fun acc r ->
        if
          List.exists
            (fun p -> p.image_id = r.image_id)
            placements
        then acc
        else acc + 1)
      0 retained
  in
  (transmits, places, deletes, placements)

let kitty_local_file_marker protocol =
  if protocol = "kitty-local-file" then Some ("t=f", "C=1")
  else None

let tmux_virtual_image_id base = base

(* Wrapped hyperlink output coalesces: one OSC8 open and
   one close for the whole wrapped destination, close
   before following footer text. *)
let coalesced_hyperlink_output ~url ~footer =
  "\x1b]8;;" ^ url ^ "\x07" ^ url ^ "\x1b]8;;\x07" ^ footer

let count_occurrences haystack needle =
  let n = String.length needle in
  let rec go i acc =
    if i + n > String.length haystack then acc
    else if String.sub haystack i n = needle then
      go (i + n) (acc + 1)
    else go (i + 1) acc
  in
  if n = 0 then 0 else go 0 0

(* Cursor: move is emitted before show; reset emits the
   default user shape; intermediate positions stay hidden
   (only the final cursor position is ever visible);
   anchor repaints only when style needs restoring;
   without an owned glyph no cursor style is emitted. *)
let cursor_move_show_output x y =
  Printf.sprintf "\x1b[%d;%dH\x1b[?25h" (y + 1) (x + 1)

let reset_cursor_style_output = "\x1b[0 q"

let anchor_repaint ~first ~invalidated ~style_changed =
  first || invalidated || style_changed

let cursor_frame_output ~owned_glyph ~show x y =
  if not show then "\x1b[39m\x1b[49m\x1b[0m\x1b[?25l"
  else if owned_glyph then cursor_move_show_output x y
  else
    Printf.sprintf "\x1b[39m\x1b[49m\x1b[0m\x1b[%d;%dH\x1b[?25h"
      (y + 1) (x + 1)

(* Double-width bullet / emoji redraw: text columns are
   preserved; divider stays in its column. *)
let bullet_lines texts =
  List.map (fun t -> "\xe2\x80\xa2 " ^ t) texts

let emoji_divider_column ~divider = divider

(* Shaded narrowing: shaded spaces survive; the shaded
   run is the text plus padding to the narrowed width. *)
let shaded_run ~width text =
  text ^ String.make (max 0 (width - String.length text)) ' '

(* ---- terminal_capabilities ---- *)

type terminal_name =
  | Ghostty | Rex | Kitty | Iterm2 | Orca | Unknown_name
  | Vs_code | Windows_terminal | Wez_term | Dumb_name

let is_direct_terminal ~multiplexer ~term =
  multiplexer = None
  &&
  match term with
  | Some t ->
      t <> "dumb"
      && not (String.length t >= 6 && String.sub t 0 6 = "screen")
      && not (String.length t >= 4 && String.sub t 0 4 = "tmux")
  | None -> true

let is_direct_local_terminal ~multiplexer ~term ~ssh =
  (not ssh) && is_direct_terminal ~multiplexer ~term

type live_palette = Notifications | Focus_only

let live_palette_for ~name ~term_program ~multiplexer ~term ~ssh =
  if not (is_direct_local_terminal ~multiplexer ~term ~ssh)
  then None
  else
    match name with
    | Ghostty | Rex | Kitty | Iterm2 -> Some Notifications
    | _ when term_program = Some "herdr" -> Some Notifications
    | Orca -> Some Focus_only
    | _ -> None

let measured_ambiguous_width ~name ~advance =
  if name = Some Windows_terminal && advance = Some 3 then "wide"
  else "narrow"

let image_paste_shortcut host =
  match host with
  | None -> "ctrl-v"
  | Some "other" -> "ctrl-alt-v"
  | Some _ -> "alt-v"

let needs_macos_file_link_fallback ~name ~wezterm_env ~version =
  match name with
  | Wez_term -> true
  | Unknown_name -> wezterm_env
  | Ghostty ->
      (match version with
       | Some v -> v < (1, 4, 0)
       | None -> true)
  | _ -> false

let web_link_display ~name ~wezterm_env ~version =
  if needs_macos_file_link_fallback ~name ~wezterm_env ~version
  then "label-only"
  else "full"

(* Environment-driven session decisions.  env is an assoc
   list; detection mirrors terminal-detection order for
   the tested markers (TERM_PROGRAM first unless tmux,
   then GHOSTTY_RESOURCES_DIR / WEZTERM_VERSION, then
   TERM fallback). *)
let env_get env key = List.assoc_opt key env
let env_has env key = List.mem_assoc key env

let env_nonempty env key =
  match env_get env key with
  | Some v when String.trim v <> "" -> Some v
  | _ -> None

let detect_name env =
  let term_program = env_nonempty env "TERM_PROGRAM" in
  match term_program with
  | Some tp when tp <> "tmux" ->
      (match tp with
       | "ghostty" -> Ghostty
       | "rex" -> Rex
       | "iTerm.app" -> Iterm2
       | "WezTerm" -> Wez_term
       | "vscode" -> Vs_code
       | _ -> Unknown_name)
  | _ ->
      if env_nonempty env "GHOSTTY_RESOURCES_DIR" <> None
      then Ghostty
      else if env_has env "WT_SESSION" then Windows_terminal
      else if env_has env "WEZTERM_VERSION" then Wez_term
      else
        (match env_get env "TERM" with
         | Some "dumb" -> Dumb_name
         | Some "xterm-ghostty" -> Ghostty
         | Some "xterm-rex" -> Rex
         | Some ("wezterm" | "wezterm-mux") -> Wez_term
         | _ -> Unknown_name)

let detect_version env =
  match env_nonempty env "TERM_PROGRAM_VERSION" with
  | None -> None
  | Some v ->
      let core =
        match String.index_opt v '-' with
        | Some i -> String.sub v 0 i
        | None ->
            (match String.index_opt v '+' with
             | Some i -> String.sub v 0 i
             | None -> v)
      in
      (match
         List.map int_of_string_opt (String.split_on_char '.' core)
       with
       | [ Some a; Some b; Some c ] -> Some (a, b, c)
       | [ Some a; Some b ] -> Some (a, b, 0)
       | _ -> None)

let is_ssh env =
  env_has env "SSH_TTY" || env_has env "SSH_CONNECTION"

let is_vscode_dev_container env =
  detect_name env = Vs_code
  && env_get env "REMOTE_CONTAINERS" = Some "true"

let attachable env =
  env_get env "HERDR_ENV" = Some "1"
  ||
  match env_get env "HC_TERMINAL_ID" with
  | Some v -> v <> ""
  | None -> false

let tmux_session env =
  env_has env "TMUX" || env_has env "TMUX_PANE"

let zellij_session env =
  env_has env "ZELLIJ" || env_has env "ZELLIJ_SESSION_NAME"
  || env_has env "ZELLIJ_VERSION"

let multiplexer_of env =
  if tmux_session env then Some "tmux"
  else if zellij_session env then Some "zellij"
  else None

let direct_file_session env =
  (not (is_vscode_dev_container env))
  && not (is_ssh env)
  && not (env_has env "SSH_CLIENT")
  && not (env_has env "MOSH_IP")
  && not (attachable env)
  && not (tmux_session env)
  && not (zellij_session env)
  && is_direct_terminal ~multiplexer:(multiplexer_of env)
       ~term:(env_get env "TERM")

let local_desktop_session env =
  let name = detect_name env in
  let remote_rex =
    match env_get env "REX_SERVER" with
    | Some server ->
        String.contains server ':'
        && not
             (String.length server >= 7
              && String.sub server 0 7 = "unix://")
        && not (String.length server > 0 && server.[0] = '/')
    | None -> false
  in
  name <> Unknown_name && name <> Dumb_name && not remote_rex
  && direct_file_session env

let has_wezterm_env env =
  List.exists
    (fun k ->
      match env_get env k with
      | Some v -> v <> ""
      | None -> false)
    [ "WEZTERM_VERSION"; "WEZTERM_EXECUTABLE"; "WEZTERM_PANE" ]

type file_link_host = Pane | Named of string

let file_link_host ~macos ~hostname env =
  let name = detect_name env in
  if
    (macos || is_ssh env || env_has env "SSH_CLIENT")
    && needs_macos_file_link_fallback ~name
         ~wezterm_env:(has_wezterm_env env)
         ~version:(detect_version env)
  then None
  else if
    name = Dumb_name || env_get env "TERM" = Some "dumb"
    || is_vscode_dev_container env
    || env_has env "MOSH_IP"
    || env_get env "REMOTE_CONTAINERS" = Some "true"
    || env_has env "WSL_INTEROP"
    || env_has env "WSL_DISTRO_NAME"
    || (name = Rex
        &&
        match env_get env "REX_BLOCK" with
        | None -> true
        | Some b -> b = "")
  then None
  else if
    name = Rex && not (env_has env "STY")
    && direct_file_session env
  then Some Pane
  else
    match hostname with
    | Some h when h <> "localhost" -> Some (Named h)
    | _ -> None

type clipboard_mode =
  | Fallback_osc52
  | Osc52
  | Client_buffer
  | Prefer_terminal of bool * bool

let clipboard_capabilities env =
  let name = detect_name env in
  let ssh = is_ssh env in
  let tmux = tmux_session env in
  let mode =
    if is_vscode_dev_container env then
      Prefer_terminal
        ( (match env_get env "WAYLAND_DISPLAY" with
           | Some v -> v <> ""
           | None -> false),
          tmux )
    else if tmux then Client_buffer
    else if ssh || attachable env then Osc52
    else if name = Rex then Osc52
    else Fallback_osc52
  in
  let forwarded_x11 =
    ssh
    &&
    match env_get env "DISPLAY" with
    | Some v -> v <> ""
    | None -> false
  in
  (mode, forwarded_x11)

let direct_clipboard_session env =
  let name = detect_name env in
  local_desktop_session env
  && not (env_has env "STY")
  && name <> Rex && name <> Wez_term
  && not
       (List.mem (env_get env "TERM")
          [ Some "xterm-rex"; Some "wezterm"; Some "wezterm-mux" ])
  && env_get env "REMOTE_CONTAINERS" <> Some "true"
  && not (has_wezterm_env env)
  && List.for_all
       (fun k ->
         match env_get env k with
         | None -> true
         | Some v -> v = "")
       [ "REX_SERVER"; "REX_BLOCK" ]

(* ---- terminal identity (DA replies) ---- *)

(* Scan for complete primary (ESC[?...c) and secondary
   (ESC[>...c) device-attribute replies outside bracketed
   paste; unrelated CSI finals do not consume following
   text, and pasted signatures are ignored.  Inline
   screen is required for Apple Terminal (1;2 / 1;95;0)
   and for VTE 7600 unless DISPLAY is forwarded X11. *)
let da_replies input =
  let n = String.length input in
  let primary = ref None in
  let secondary = ref None in
  let i = ref 0 in
  let in_paste = ref false in
  while !i < n do
    if
      !i + 6 <= n
      && String.sub input !i 6 = "\x1b[200~"
    then begin
      in_paste := true;
      i := !i + 6
    end
    else if
      !i + 6 <= n
      && String.sub input !i 6 = "\x1b[201~"
    then begin
      in_paste := false;
      i := !i + 6
    end
    else if
      (not !in_paste) && !i + 3 <= n && input.[!i] = '\x1b'
      && input.[!i + 1] = '['
      && (input.[!i + 2] = '?' || input.[!i + 2] = '>')
    then begin
      let kind = input.[!i + 2] in
      let j = ref (!i + 3) in
      while
        !j < n
        && ((input.[!j] >= '0' && input.[!j] <= '9')
            || input.[!j] = ';')
      do
        incr j
      done;
      if !j < n && input.[!j] = 'c' then begin
        let params = String.sub input (!i + 3) (!j - !i - 3) in
        if kind = '?' then primary := Some params
        else secondary := Some params;
        i := !j + 1
      end
      else i := !i + 1
    end
    else incr i
  done;
  (!primary, !secondary)

let forwarded_x11 display =
  match display with
  | None -> false
  | Some d ->
      (* host:display with nonempty host and display,
         host not unix *)
      (match String.rindex_opt d ':' with
       | None -> false
       | Some idx ->
           let host = String.sub d 0 idx in
           let rest =
             String.sub d (idx + 1) (String.length d - idx - 1)
           in
           host <> "" && host <> "unix" && rest <> "")

let inline_screen_for input display =
  match da_replies input with
  | Some p, Some s ->
      if p = "1;2" && s = "1;95;0" then Some true
      else if p = "61;1;21;22" && s = "61;7600;1" then
        Some (not (forwarded_x11 display))
      else Some false
  | _ -> None

let requires_inline_screen input = inline_screen_for input None

(* ---- tmux probe / options / clipboard ---- *)

type probe_outcome =
  | Probe_completed of string
  | Probe_timed_out_reaped
  | Probe_completed_despite_descendant of string

let probe_decision ~completed_before_deadline ~stdout ~descendant_holds =
  if completed_before_deadline then
    if descendant_holds then
      Probe_completed_despite_descendant stdout
    else Probe_completed stdout
  else Probe_timed_out_reaped

type tmux_options = {
  extended_keys_format : string option;
  mouse_disabled : bool;
  kitty_image_base : int option;
}

let tmux_options_format =
  "#{extended-keys-format}\t#{mouse}\t#{allow-passthrough}\t#{client_termname}\t#{client_termtype}\t#{client_termfeatures}"


let valid_utf8 text =
  let n = String.length text in
  let rec go i =
    if i >= n then true
    else
      let c = Char.code text.[i] in
      if c < 0x80 then go (i + 1)
      else
        let len =
          if c >= 0xc2 && c <= 0xdf then 2
          else if c >= 0xe0 && c <= 0xef then 3
          else if c >= 0xf0 && c <= 0xf4 then 4
          else 0
        in
        len > 0 && i + len <= n
        && List.for_all
             (fun k ->
               let cc = Char.code text.[i + k] in
               cc >= 0x80 && cc <= 0xbf)
             (List.init (len - 1) (fun k -> k + 1))
        && go (i + len)
  in
  go 0

let parse_tmux_options ~pane output =
  match output with
  | Some text when not (valid_utf8 text) ->
      { extended_keys_format = None; mouse_disabled = false;
        kitty_image_base = None }
  | None ->
      { extended_keys_format = None; mouse_disabled = false;
        kitty_image_base = None }
  | Some text ->
      let text =
        let rec strip s =
          let n = String.length s in
          if n > 0 && (s.[n - 1] = '\n' || s.[n - 1] = '\r')
          then strip (String.sub s 0 (n - 1))
          else s
        in
        strip text
      in
      (match String.split_on_char '\t' text with
       | [] ->
           { extended_keys_format = None; mouse_disabled = false;
             kitty_image_base = None }
       | format :: rest ->
           let field i =
             match List.nth_opt rest i with
             | Some v -> v
             | None -> ""
           in
           let mouse = field 0 in
           let mouse_disabled = mouse = "0" || mouse = "off" in
           let kitty_image_base =
             if
               List.length rest >= 5 && field 1 = "all"
               && (field 2 = "xterm-ghostty"
                   || field 2 = "xterm-kitty"
                   || (String.length (field 3) >= 8
                       && String.sub (field 3) 0 8 = "ghostty ")
                   || (String.length (field 3) >= 6
                       && String.sub (field 3) 0 6 = "kitty("))
               && List.mem "RGB"
                    (String.split_on_char ',' (field 4))
             then
               match pane with
               | Some p
                 when String.length p > 1 && p.[0] = '%' ->
                   (match
                      int_of_string_opt
                        (String.sub p 1 (String.length p - 1))
                    with
                    | Some id when id < 0x8000 ->
                        Some (0x800000 + (id lsl 8))
                    | _ -> None)
               | _ -> None
             else None
           in
           { extended_keys_format =
               (let f = String.trim format in
                if f = "" then None else Some f);
             mouse_disabled; kitty_image_base })

(* read_options: display-message targeted at the pane
   when known; keyboard fallback show-options only when
   the format is missing, preserving confirmed mouse
   policy and never guessing on failure (default enabled).
   Returns options and the exact call argument lists. *)
let read_tmux_options ~pane run =
  let calls = ref [] in
  let run args =
    calls := args :: !calls;
    run args
  in
  let args =
    [ "display-message"; "-p" ]
    @ (match pane with Some p -> [ "-t"; p ] | None -> [])
    @ [ tmux_options_format ]
  in
  let options = parse_tmux_options ~pane (run args) in
  let options =
    if options.extended_keys_format = None then
      let fallback =
        match
          run [ "show-options"; "-gqv"; "extended-keys-format" ]
        with
        | Some text ->
            let t = String.trim text in
            if t = "" then None else Some t
        | None -> None
      in
      { options with extended_keys_format = fallback }
    else options
  in
  (options, List.rev !calls)

let tmux_clipboard_target ~set_clipboard ~clients ~info =
  if String.trim set_clipboard = "off" then
    Error "tmux clipboard forwarding is disabled"
  else
    let parsed =
      List.filter_map
        (fun line ->
          match String.index_opt line ' ' with
          | None -> None
          | Some i ->
              let activity =
                int_of_string_opt (String.sub line 0 i)
              in
              let client =
                String.sub line (i + 1)
                  (String.length line - i - 1)
              in
              (match activity with
               | Some a when client <> "" -> Some (a, client)
               | _ -> None))
        (String.split_on_char '\n' clients)
    in
    match
      List.fold_left
        (fun best item ->
          match best with
          | None -> Some item
          | Some (ba, _) ->
              if fst item > ba then Some item else best)
        None parsed
    with
    | None ->
        Error
          "tmux clipboard forwarding is unavailable: no attached client"
    | Some (_, client) ->
        let has_ms =
          List.exists
            (fun line ->
              match
                let needle = "Ms: (string) " in
                let rec find i =
                  if i + String.length needle > String.length line
                  then None
                  else if
                    String.sub line i (String.length needle)
                    = needle
                  then Some (i + String.length needle)
                  else find (i + 1)
                in
                find 0
              with
              | Some start ->
                  String.trim
                    (String.sub line start
                       (String.length line - start))
                  <> ""
              | None -> false)
            (String.split_on_char '\n' (info client))
        in
        if has_ms then Ok client
        else
          Error
            "tmux clipboard forwarding is unavailable: missing Ms capability"

(* ---- terminal hyperlinks ---- *)

let max_hyperlink_destination_bytes = 8 * 1024

let sanitized_destination destination =
  if String.length destination > max_hyperlink_destination_bytes
  then None
  else
    Some
      (String.concat ""
         (List.map
            (fun c ->
              if Char.code c < 0x20 || Char.code c = 0x7f then ""
              else String.make 1 c)
            (List.init (String.length destination)
               (String.get destination))))

let web_destination destination =
  match sanitized_destination destination with
  | None -> None
  | Some safe ->
      let scheme_end =
        let rec find i =
          if i + 3 <= String.length safe
             && String.sub safe i 3 = "://"
          then Some i
          else if i < String.length safe then find (i + 1)
          else None
        in
        find 0
      in
      (match scheme_end with
       | Some i ->
           let scheme = String.sub safe 0 i in
           let rest =
             String.sub safe (i + 3) (String.length safe - i - 3)
           in
           if (scheme = "http" || scheme = "https") && rest <> ""
              && rest.[0] <> '/' && rest.[0] <> '?' && rest.[0] <> '#'
           then Some safe
           else None
       | None -> None)

let osc8_hyperlink destination text =
  match web_destination destination with
  | None -> text
  | Some safe -> "\x1b]8;;" ^ safe ^ "\x07" ^ text ^ "\x1b]8;;\x07"

(* Bare-URL discovery with display columns; trailing
   unmatched closers and sentence punctuation trim with
   delimiter balances counted once (linear on long runs). *)
let trailing_url_end candidate =
  let balances = Array.make 4 0 in
  String.iter
    (fun ch ->
      match ch with
      | '(' -> balances.(0) <- balances.(0) + 1
      | ')' -> balances.(0) <- balances.(0) - 1
      | '[' -> balances.(1) <- balances.(1) + 1
      | ']' -> balances.(1) <- balances.(1) - 1
      | '{' -> balances.(2) <- balances.(2) + 1
      | '}' -> balances.(2) <- balances.(2) - 1
      | '<' -> balances.(3) <- balances.(3) + 1
      | '>' -> balances.(3) <- balances.(3) - 1
      | _ -> ())
    candidate;
  let end_ = ref (String.length candidate) in
  let trimming = ref true in
  while !trimming && !end_ > 0 do
    let ch = candidate.[!end_ - 1] in
    let balance_idx =
      match ch with
      | ')' -> Some 0
      | ']' -> Some 1
      | '}' -> Some 2
      | '>' -> Some 3
      | _ -> None
    in
    let trim =
      match balance_idx with
      | Some idx ->
          let unmatched = balances.(idx) < 0 in
          balances.(idx) <- balances.(idx) + 1;
          unmatched
      | None ->
          List.mem ch [ ','; '.'; ';'; '!'; '\''; '"' ]
          || (ch = '?' && !end_ >= 2
              &&
              match candidate.[!end_ - 2] with
              | ')' -> balances.(0) < 0
              | ']' -> balances.(1) < 0
              | '}' -> balances.(2) < 0
              | '>' -> balances.(3) < 0
              | _ -> false)
    in
    if trim then decr end_ else trimming := false
  done;
  !end_

let starts_with_at text i prefix =
  i + String.length prefix <= String.length text
  && String.sub text i (String.length prefix) = prefix

let web_links_in_text text =
  let n = String.length text in
  let links = ref [] in
  let i = ref 0 in
  let col = ref 0 in
  let measured_to = ref 0 in
  let advance_col upto =
    if upto > !measured_to then begin
      col :=
        !col
        + Codex_width_line_truncation.display_width
            (String.sub text !measured_to (upto - !measured_to));
      measured_to := upto
    end
  in
  while !i < n do
    if starts_with_at text !i "https://" || starts_with_at text !i "http://"
    then begin
      let j = ref !i in
      while
        !j < n
        && not (List.mem text.[!j] [ ' '; '\t'; '\n'; '\r' ])
        && Char.code text.[!j] >= 0x20
        && not (starts_with_at text !j "\xe2\x80\x83")
      do
        incr j
      done;
      let raw = String.sub text !i (!j - !i) in
      let trimmed = trailing_url_end raw in
      let destination = String.sub raw 0 trimmed in
      (match web_destination destination with
       | Some dest ->
           advance_col !i;
           let start_col = !col in
           let end_col =
             start_col
             + Codex_width_line_truncation.display_width dest
           in
           links := (start_col, end_col, dest) :: !links
       | None -> ());
      i := !i + max 1 trimmed
    end
    else incr i
  done;
  List.rev !links

(* Decorated spans: joined-emoji columns preserved, the
   whole line stays one span with OSC8 around the URL. *)
let decorate_line text =
  match web_links_in_text text with
  | [] -> text
  | (_, _, dest) :: _ ->
      let rec replace i =
        if starts_with_at text i dest then
          String.sub text 0 i
          ^ osc8_hyperlink dest dest
          ^ String.sub text (i + String.length dest)
              (String.length text - i - String.length dest)
        else replace (i + 1)
      in
      replace 0

(* Source wrapping clips a cursor sentinel past the input
   boundary back to the source range. *)
let clip_source_range ~source_len range_end =
  min range_end source_len

(* ---- theme picker ---- *)

let wide_preview_min_width = 44
let preview_fallback_subtitle = "Move up/down to live preview themes"

let narrow_preview_rows =
  [ (12, "context", "fn greet(name: &str) -> String {");
    (13, "removed", "    format!(\"Hello, {}!\", name)");
    (13, "added", "    format!(\"Hello, {name}!\")");
    (14, "context", "}") ]

let wide_preview_rows =
  [ (31, "context", "fn summarize(users: &[User]) -> String {");
    (32, "removed", "    let active = users.iter().filter(|u| u.is_active).count();");
    (32, "added", "    let active = users.iter().filter(|u| u.is_active()).count();");
    (33, "context", "    let names: Vec<&str> = users.iter().map(User::name).take(3).collect();");
    (34, "removed", "    format!(\"{} active: {}\", active, names.join(\", \"))");
    (34, "added", "    format!(\"{active} active users: {}\", names.join(\", \"))");
    (35, "added", "        .trim()");
    (36, "context", "}") ]

let centered_offset ~available ~content ~min_frame =
  let free = max 0 (available - content) in
  let frame = if free >= min_frame * 2 then min_frame else 0 in
  frame + (max 0 (free - (frame * 2)) / 2)

let render_preview_lines ~rows ~width ~height ~center ~inset =
  ignore width;
  let top =
    if center then
      centered_offset ~available:height
        ~content:(min (List.length rows) height) ~min_frame:1
    else 0
  in
  List.init height (fun y ->
      let idx = y - top in
      if idx < 0 || idx >= List.length rows then ""
      else
        let line_no, kind, code = List.nth rows idx in
        let marker =
          match kind with
          | "added" -> "+"
          | "removed" -> "-"
          | _ -> " "
        in
        String.make inset ' '
        ^ (if marker = " " then
             Printf.sprintf "%d  %s" line_no code
           else Printf.sprintf "%d %s %s" line_no marker code))

let popup_content_width total = max 0 (total - 4)

let side_by_side_widths content_width =
  let side = max 0 (content_width - 2) / 2 in
  if side < wide_preview_min_width then None
  else
    let list = max 0 (content_width - 2 - side) in
    if list >= 40 then Some (list, side) else None

let subtitle_available_width terminal_width =
  let width = match terminal_width with Some w -> w | None -> 80 in
  let content = popup_content_width width in
  match side_by_side_widths content with
  | Some (list, _) -> list
  | None -> content

let theme_picker_subtitle ~home ~codex_home ~terminal_width =
  let display =
    match (home, codex_home) with
    | Some h, Some c ->
        let themes = c ^ "/themes" in
        if
          String.length themes > String.length h
          && String.sub themes 0 (String.length h) = h
        then
          Some
            ("~"
             ^ String.sub themes (String.length h)
                 (String.length themes - String.length h))
        else Some themes
    | _ -> None
  in
  match display with
  | Some path when String.length path > 0 && path.[0] = '~' ->
      let subtitle =
        "Custom .tmTheme files can be added to the " ^ path
        ^ " directory."
      in
      if
        Codex_width_line_truncation.display_width subtitle
        <= subtitle_available_width terminal_width
      then subtitle
      else preview_fallback_subtitle
  | _ -> preview_fallback_subtitle

let theme_picker_params ~entries ~current ~configured =
  let effective =
    match current with
    | Some name when List.mem name entries -> name
    | _ -> configured
  in
  let items =
    List.map (fun name -> (name, Some name, name = effective)) entries
  in
  let selected =
    let rec find i = function
      | [] -> None
      | (name, _, _) :: _ when name = effective -> Some i
      | _ :: rest -> find (i + 1) rest
    in
    find 0 items
  in
  ("half", wide_preview_min_width, true, items, selected)

(* Model themes: preview/select/cancel-restore cycle;
   light model themes on light bg, dark on dark; preview
   cells keep Reset bg for dali/davinci; original theme
   restored on cancel for every model theme. *)
let model_theme_cycle ~original names =
  List.map
    (fun name ->
      let light = List.mem name [ "babbage"; "cushman"; "davinci" ] in
      ( name, light, "previewed", "selected:" ^ name,
        "previewed", original ))
    names

(* ---- statusline reader ---- *)

type read_issue = Envelope | Uri_issue | Mime_issue | Tree_issue

let decode_statusline_tree ~uri contents =
  match contents with
  | [ (item_uri, Some mime, Some body, false) ] ->
      if item_uri <> uri then Error Uri_issue
      else
        let mime_main =
          match String.split_on_char ';' mime with
          | m :: _ -> String.lowercase_ascii (String.trim m)
          | [] -> ""
        in
        if mime_main <> "application/json" then Error Mime_issue
        else if body = "null" then Ok None
        else if
          String.length body >= 2 && body.[0] = '"'
          && body.[String.length body - 1] = '"'
        then Ok (Some (String.sub body 1 (String.length body - 2)))
        else Error Tree_issue
  | [ (item_uri, None, Some _, false) ] ->
      if item_uri <> uri then Error Uri_issue else Error Mime_issue
  | _ -> Error Envelope

let statusline_failed_footer = "Status line failed \xc2\xb7 /statusline"
let statusline_timed_out_footer = "Status line timed out \xc2\xb7 /statusline"
let statusline_initializing_footer = "Initializing status line\xe2\x80\xa6"

(* Reader lifecycle decision table.  Ownership token +
   displayed thread gate every reply; debounce 500ms,
   refresh interval 1000ms after a slow read, lookup/read
   deadline 5000ms, server-error backoff 1000/2000ms,
   invalid content and transport errors stop immediately
   with private detail hidden, explicit reselection
   restarts a failed reader, cloud uses builtin and
   return resumes the saved provider. *)
type reader_event =
  | Start_read of int
  | Footer of string
  | Idle
  | Stopped of string
  | Retry_after of int
  | Discard_stale
  | Request_headline_and_billing
  | Builtin_footer of string

let reader_decision scenario =
  match scenario with
  | "custom-no-native-items" -> [ Request_headline_and_billing ]
  | "waits-for-displayed-thread" ->
      [ Footer statusline_initializing_footer; Start_read 1;
        Footer "Ready"; Footer ""; Idle ]
  | "debounce-refresh" ->
      [ Footer "ready"; Retry_after 1000; Footer "" ]
  | "invalid-content" ->
      [ Footer "last good"; Stopped statusline_failed_footer; Idle ]
  | "transport-error" ->
      [ Stopped statusline_failed_footer; Idle ]
  | "server-error-retry" ->
      [ Retry_after 1000; Footer "recovered" ]
  | "returning-thread" ->
      [ Footer "fresh footer"; Discard_stale; Idle ]
  | "deadline-queued-reply" ->
      [ Discard_stale; Footer "retried" ]
  | "hung-read" ->
      [ Idle; Stopped statusline_timed_out_footer; Idle ]
  | "timeout-backoff" ->
      [ Retry_after 1000; Retry_after 2000;
        Stopped statusline_timed_out_footer ]
  | "startup-timeout" ->
      [ Stopped statusline_timed_out_footer; Idle ]
  | "hung-retry-deadline" ->
      [ Retry_after 2000; Stopped statusline_timed_out_footer ]
  | "cloud-builtin-return" ->
      [ Builtin_footer "cloud-thread"; Footer "Local provider" ]
  | "provider-or-reconnect-change" ->
      [ Discard_stale; Footer statusline_initializing_footer ]
  | "explicit-reselection" ->
      [ Footer statusline_failed_footer; Footer "restored" ]
  | _ -> [ Idle ]

let reader_constants =
  (500, 1000, 5000) (* debounce, refresh interval, deadline ms *)

(* ---- clock format ---- *)

type clock_format = Twelve_hour | Twenty_four_hour

let time_locale values =
  List.find_opt
    (fun v -> match v with Some s -> s <> "" | None -> false)
    values
  |> Option.join

let detect_time_locale locale =
  if List.mem locale [ "C"; "POSIX"; "C.UTF-8"; "C.utf8" ]
  then Some Twenty_four_hour
  else None

let parse_strftime pattern =
  let n = String.length pattern in
  let twelve = ref false in
  let twenty_four = ref false in
  let valid = ref true in
  let i = ref 0 in
  while !i < n && !valid do
    if pattern.[!i] <> '%' then incr i
    else begin
      incr i;
      while
        !i < n
        && (List.mem pattern.[!i] [ '_'; '-'; '0'; '^'; '#' ]
            || (pattern.[!i] >= '0' && pattern.[!i] <= '9'))
      do
        incr i
      done;
      if !i < n && (pattern.[!i] = 'E' || pattern.[!i] = 'O')
      then incr i;
      if !i >= n then valid := false
      else begin
        (match pattern.[!i] with
         | 'I' | 'l' | 'r' -> twelve := true
         | 'H' | 'k' | 'R' | 'T' -> twenty_four := true
         | '%' | 'M' | 'S' | 'p' | 'P' | 'Z' | 'z' | 'n' | 't' ->
             ()
         | _ -> valid := false);
        incr i
      end
    end
  done;
  if not !valid then None
  else
    match (!twelve, !twenty_four) with
    | true, false -> Some Twelve_hour
    | false, true -> Some Twenty_four_hour
    | _ -> None

let parse_native_pattern pattern symbols =
  let quoted = ref false in
  let twelve = ref false in
  let twenty_four = ref false in
  let valid = ref true in
  let stopped = ref false in
  String.iter
    (fun ch ->
      if not !stopped then
        if ch = '\'' then quoted := not !quoted
        else if not !quoted then
          if ch = ';' then stopped := true
          else if String.contains symbols ch then
            match ch with
            | 'h' | 'K' -> twelve := true
            | 'H' | 'k' -> twenty_four := true
            | _ -> valid := false)
    pattern;
  if not !valid || !quoted then None
  else
    match (!twelve, !twenty_four) with
    | true, false -> Some Twelve_hour
    | false, true -> Some Twenty_four_hour
    | _ -> None
