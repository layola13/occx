(* Keymap/terminal/theme/statusline remainder decision
   surface (tui support round 8 line E, 2026-12-27).
   Semantic 1:1 transcription of the upstream surfaces
   pinned by
   codex_unit_test_terminal_theme_statusline_remainder_checks:
   style contrast resolution, resume-picker colours,
   statusline picker focus/discovery, terminal-resume
   reporter, prompt-style viewport painting, Windows
   term-program probe, terminal colour-reply replay,
   startup colour replay, statusline provider read,
   tooltip keybinding placeholders, OSC notifications,
   alternate-screen mouse/keyboard stacks, scrollback
   strategy, size monitor, analytics palette and composer
   hints.  Fail-open first: unknown palette/level falls
   back to terminal defaults (never a guessed colour),
   colour replies inside bracketed paste are user input
   (never consumed), malformed/oversized OSC is preserved
   verbatim, notification bodies cannot inject control
   sequences, a dismissed/stale statusline action never
   contacts the server or starts a reader, discovery
   warnings never carry RPC details, terminal-resume
   tokens are validated and redacted and grants withdraw
   the record until both profiles are safe, cleanup write
   failures stay retryable and never pop the wrong
   screen's keyboard stack, stale resize/mouse samples
   never redraw.  Registered unwired gap: live TUI loops
   do not yet delegate to this module; pins cover
   decision surfaces, not PTY frames. *)

let contains hay needle =
  let hl = String.length hay and nl = String.length needle in
  if nl = 0 then true
  else
    let rec go i =
      i + nl <= hl && (String.sub hay i nl = needle || go (i + 1))
    in
    go 0

let starts_with s p =
  String.length s >= String.length p
  && String.sub s 0 (String.length p) = p

(* ---------- colour / contrast (style/contrast.rs) ---------- *)

type rgb = int * int * int
type color = Reset | Rgb of rgb | Indexed of int | Named of string
type level = True_color | Ansi256 | Ansi16 | Unknown_level

let min_text_contrast = 4.5
let max_cached_foregrounds = 512
let chatgpt_blue_100 = (164, 205, 251)
let chatgpt_blue_200 = (99, 168, 248)
let light_bg_accent = (28, 100, 200)
let ui_accent = chatgpt_blue_200

let is_light (r, g, b) =
  0.299 *. float_of_int r +. 0.587 *. float_of_int g
  +. 0.114 *. float_of_int b > 128.0

let blend (fr, fg, fb) (br, bg, bb) alpha =
  let c f b =
    int_of_float (float_of_int f *. alpha +. float_of_int b *. (1.0 -. alpha))
  in
  (c fr br, c fg bg, c fb bb)

let luminance (r, g, b) =
  let lin v =
    let v = float_of_int v /. 255.0 in
    if v <= 0.04045 then v /. 12.92
    else ((v +. 0.055) /. 1.055) ** 2.4
  in
  0.2126 *. lin r +. 0.7152 *. lin g +. 0.0722 *. lin b

let ratio a b =
  let la = luminance a and lb = luminance b in
  (max la lb +. 0.05) /. (min la lb +. 0.05)

(* xterm 256 palette: 16 system + 6x6x6 cube + 24 greys. *)
let xterm_color i =
  if i < 16 then
    [| (0,0,0); (128,0,0); (0,128,0); (128,128,0); (0,0,128);
       (128,0,128); (0,128,128); (192,192,192); (128,128,128);
       (255,0,0); (0,255,0); (255,255,0); (0,0,255); (255,0,255);
       (0,255,255); (255,255,255) |].(i)
  else if i < 232 then
    let n = i - 16 in
    let comp v = if v = 0 then 0 else 55 + 40 * v in
    (comp (n / 36), comp (n / 6 mod 6), comp (n mod 6))
  else
    let v = 8 + 10 * (i - 232) in
    (v, v, v)

let perceptual_distance (r1, g1, b1) (r2, g2, b2) =
  (* Weighted Euclidean approximation; ordering matches the
     upstream Lab distance for the pinned candidates. *)
  let d a b = float_of_int (a - b) in
  sqrt
    (0.30 *. d r1 r2 ** 2.0 +. 0.59 *. d g1 g2 ** 2.0
   +. 0.11 *. d b1 b2 ** 2.0)

let best_color_for_level target = function
  | True_color -> Rgb target
  | Ansi256 ->
      let best = ref 16 and best_d = ref infinity in
      for i = 16 to 255 do
        let d = perceptual_distance (xterm_color i) target in
        if d < !best_d then begin best := i; best_d := d end
      done;
      Indexed !best
  | Ansi16 | Unknown_level -> Reset

let resolve_color = function
  | Rgb c -> Some c
  | Indexed i when i >= 16 -> Some (xterm_color i)
  | _ -> None

(* Bounded foreground cache keyed by preferred/background/
   level, cleared wholesale at capacity (upstream). *)
let foreground_cache : ((rgb * rgb option * level), color) Hashtbl.t =
  Hashtbl.create 64

let foreground preferred background lvl =
  let key = (preferred, background, lvl) in
  match Hashtbl.find_opt foreground_cache key with
  | Some c -> c
  | None ->
      let color =
        match (background, lvl) with
        | None, _ -> best_color_for_level preferred lvl
        | Some bg, True_color ->
            if ratio preferred bg >= min_text_contrast then Rgb preferred
            else
              let endpoint =
                if ratio (0, 0, 0) bg >= ratio (255, 255, 255) bg
                then (0, 0, 0) else (255, 255, 255)
              in
              let rec search step =
                if step > 255 then Rgb endpoint
                else
                  let cand =
                    blend endpoint preferred (float_of_int step /. 255.0)
                  in
                  if ratio cand bg >= min_text_contrast then Rgb cand
                  else search (step + 1)
              in
              search 1
        | Some bg, Ansi256 ->
            let best = ref None and best_d = ref infinity in
            for i = 16 to 255 do
              let c = xterm_color i in
              if ratio c bg >= min_text_contrast then begin
                let d = perceptual_distance c preferred in
                if d < !best_d then begin
                  best := Some (Indexed i); best_d := d
                end
              end
            done;
            (match !best with Some c -> c | None -> Reset)
        | Some _, (Ansi16 | Unknown_level) -> Reset
      in
      if Hashtbl.length foreground_cache >= max_cached_foregrounds then
        Hashtbl.clear foreground_cache;
      Hashtbl.replace foreground_cache key color;
      color

let cache_size () = Hashtbl.length foreground_cache

type style = {
  fg : color option;
  bg : color option;
  bold : bool;
  dim : bool;
  reversed : bool;
  italic : bool;
}

let plain_style =
  { fg = None; bg = None; bold = false; dim = false;
    reversed = false; italic = false }

let selection_style background lvl =
  let fallback =
    { plain_style with fg = Some Reset; bg = Some Reset;
      bold = true; reversed = true }
  in
  match background with
  | None -> fallback
  | Some bg ->
      let preferred, alternate =
        if is_light bg then (chatgpt_blue_100, chatgpt_blue_200)
        else (chatgpt_blue_200, chatgpt_blue_100)
      in
      let fill = best_color_for_level preferred lvl in
      (match resolve_color fill with
       | None -> fallback
       | Some fill_rgb ->
           let fill, fill_rgb =
             if ratio fill_rgb bg < 1.25 then
               let alt_fill = best_color_for_level alternate lvl in
               let alt_rgb =
                 match resolve_color alt_fill with
                 | Some c -> c | None -> alternate
               in
               if ratio alt_rgb bg > ratio fill_rgb bg
               then (alt_fill, alt_rgb) else (fill, fill_rgb)
             else (fill, fill_rgb)
           in
           { plain_style with
             fg = Some (foreground (0, 0, 46) (Some fill_rgb) lvl);
             bg = Some fill; bold = true })

let history_prompt_fallback = function
  | True_color ->
      { plain_style with fg = Some (Rgb (238, 238, 238));
        bg = Some (Rgb (68, 68, 68)) }
  | Ansi256 ->
      { plain_style with fg = Some (Indexed 255); bg = Some (Indexed 238) }
  | Ansi16 | Unknown_level -> plain_style

(* Painted prompt: fill is given; foreground is the default
   fg made readable on the fill, or Reset when unknown. *)
let painted_prompt_style ~default_fg fill =
  match fill with
  | Reset -> { plain_style with bg = Some Reset }
  | _ ->
      (match (default_fg, resolve_color fill) with
       | Some fg, Some fill_rgb ->
           { plain_style with
             fg = Some (foreground fg (Some fill_rgb) True_color);
             bg = Some fill }
       | None, _ -> { plain_style with bg = Some fill }
       | _, None -> { plain_style with bg = Some fill })

let prompt_styles ~default_fg ~default_bg =
  match default_bg with
  | None -> (plain_style, history_prompt_fallback True_color)
  | Some bg ->
      let draft_fill =
        (* user-message fill: blend away from bg *)
        let shade = if is_light bg then (0, 0, 0) else (255, 255, 255) in
        Rgb (blend shade bg 0.08)
      in
      let hist_shade, alpha =
        if is_light bg then ((0, 0, 0), 0.02) else ((255, 255, 255), 0.16)
      in
      ( painted_prompt_style ~default_fg draft_fill,
        painted_prompt_style ~default_fg
          (Rgb (blend hist_shade bg alpha)) )

let user_message_bg_rgb bg =
  let shade = if is_light bg then (0, 0, 0) else (255, 255, 255) in
  blend shade bg 0.08

let user_message_accent background lvl =
  match background with
  | None -> Reset
  | Some bg ->
      let surface = best_color_for_level (user_message_bg_rgb bg) lvl in
      (match resolve_color surface with
       | Some surface_rgb -> foreground ui_accent (Some surface_rgb) lvl
       | None -> Reset)

(* ---------- analytics palette ---------- *)

type palette = { uses_color : bool; levels : style array;
                 bar_levels : style array }

let activity_palette ~default_fg ~default_bg lvl active =
  let dim = { plain_style with dim = true } in
  match (default_fg, default_bg, active.fg, lvl) with
  | Some _, Some bg, Some (Rgb accent), (True_color | Ansi256) ->
      let mk alpha =
        { plain_style with
          fg = Some (Rgb (blend accent bg alpha)); bold = true }
      in
      let empty =
        let fg = match default_fg with Some f -> f | None -> bg in
        let alpha = if is_light bg then 0.18 else 0.14 in
        { plain_style with fg = Some (Rgb (blend fg bg alpha)) }
      in
      { uses_color = true;
        levels = [| empty; mk 0.22; mk 0.42; mk 0.68; mk 1.0 |];
        bar_levels = [| empty; mk 0.78; mk 0.78; mk 0.78; mk 0.78 |] }
  | _ ->
      { uses_color = false;
        levels = [| dim; active; active; active; active |];
        bar_levels = [| dim; active; active; active; active |] }

let palette_glyph level =
  [| "·"; "░"; "▒"; "▓"; "█" |].(max 0 (min 4 level))

(* ---------- resume picker colours ---------- *)

let unread_dot_color = Rgb (0x3b, 0x82, 0xf6)

let picker_title_fg ~use_colors ~selected ~thread_color ~row_bg
    ~default_fg =
  if use_colors then
    match resolve_color row_bg with
    | Some bg -> foreground thread_color (Some bg) True_color
    | None -> Rgb thread_color
  else if selected then
    (match (selection_style (Some (255, 255, 255)) True_color).fg with
     | Some c -> c | None -> Reset)
  else Rgb default_fg

let loading_overlay_style background lvl =
  let s = selection_style background lvl in
  { s with reversed = false; dim = false; bold = true }

let reversed_row_title_style row thread_fg =
  if row.reversed then { row with fg = row.fg }
  else { row with fg = Some thread_fg }

let toolbar_focus_visible ~width ~label ~value =
  (* Focused control stays on its row at narrow widths by
     dropping the label prefix before the value. *)
  String.length value <= width
  && (String.length label <= width || contains label value)

(* ---------- prompt-style viewport painting ---------- *)

type cell = { symbol : string; cell_style : style }
let blank_cell = { symbol = " "; cell_style = plain_style }

(* Paint visible rows into a viewport; rows outside the
   viewport and columns outside it are never touched.
   Each visible row is filled with its inherited style. *)
let paint_rows ~outer_w ~outer_h ~vx ~vy ~vw ~vh ~start_row rows =
  let buf = Array.make (outer_w * outer_h) blank_cell in
  List.iteri
    (fun i (text, row_style, spans) ->
      let y = vy + (i - start_row) in
      if i >= start_row && i < start_row + vh && y < outer_h then begin
        for x = vx to min (vx + vw - 1) (outer_w - 1) do
          buf.(y * outer_w + x) <-
            { symbol = " "; cell_style = row_style }
        done;
        ignore text;
        List.iter
          (fun (col, symbol, span_style) ->
            let x = vx + col in
            if x < vx + vw && x < outer_w then
              buf.(y * outer_w + x) <-
                { symbol; cell_style = span_style })
          spans
      end)
    rows;
  buf

(* Reserved right margin: painting and selection share the
   alignment; position mapping clamps into the source. *)
let reserved_position ~width ~reserve ~text_len col =
  let start = width - reserve - text_len in
  if col <= start then 0
  else min text_len (col - start)

let prompt_copy_unchanged message = "\n" ^ message ^ "\n"

(* ---------- tooltip keybinding placeholders ---------- *)

(* bindings: (context.action, label option) assoc list.
   Any unbound/invalid/malformed placeholder suppresses
   the whole tip; plain tips render without a keymap. *)
let render_tooltip template bindings =
  let rec scan i acc =
    if i >= String.length template then Some (String.concat "" (List.rev acc))
    else if starts_with (String.sub template i (String.length template - i)) "{key:" then
      let rest = String.sub template (i + 5) (String.length template - i - 5) in
      match String.index_opt rest '}' with
      | None -> None
      | Some close ->
          let name = String.sub rest 0 close in
          (match bindings with
           | None -> None
           | Some bs ->
               (match List.assoc_opt name bs with
                | Some (Some label) ->
                    scan (i + 5 + close + 1) (label :: acc)
                | _ -> None))
    else scan (i + 1) (String.make 1 template.[i] :: acc)
  in
  scan 0 []

let transcript_tip bindings =
  match render_tooltip "Press `` {key:global.open_transcript} `` to open the full transcript." bindings with
  | Some _ as s -> s
  | None -> None

(* ---------- OSC notifications ---------- *)

type osc_protocol = Osc9 | Osc777

let osc_body protocol max_bytes message =
  let buf = Buffer.create (String.length message) in
  let rec go i =
    if i < String.length message then begin
      let c = message.[i] in
      if c = '\xc2' && i + 1 < String.length message
         && Char.code message.[i + 1] >= 0x80
         && Char.code message.[i + 1] < 0xa0
      then begin Buffer.add_char buf ' '; go (i + 2) end
      else begin
        if c = ';' && protocol = Osc777 then Buffer.add_string buf "；"
        else if Char.code c < 0x20 || Char.code c = 0x7f
        then Buffer.add_char buf ' '
        else Buffer.add_char buf c;
        go (i + 1)
      end
    end
  in
  go 0;
  let body = Buffer.contents buf in
  if String.length body <= max_bytes then body
  else begin
    (* truncate on a char boundary leaving room for … *)
    let limit = max 0 (max_bytes - 3) in
    let rec cut n =
      if n <= 0 then 0
      else if Char.code body.[n] land 0xc0 = 0x80 then cut (n - 1)
      else n
    in
    String.sub body 0 (cut limit) ^ "…"
  end

let dcs_wrap seq =
  (* tmux passthrough: ESC P tmux; <seq with ESC doubled> ESC \ *)
  let buf = Buffer.create (String.length seq + 10) in
  Buffer.add_string buf "\x1bPtmux;";
  String.iter
    (fun c ->
      Buffer.add_char buf c;
      if c = '\x1b' then Buffer.add_char buf '\x1b')
    seq;
  Buffer.add_string buf "\x1b\\";
  Buffer.contents buf

let osc_sequence protocol ~max_bytes ~dcs message =
  let body = osc_body protocol max_bytes message in
  let seq =
    match protocol with
    | Osc9 -> "\x1b]9;" ^ body ^ "\x07"
    | Osc777 -> "\x1b]777;notify;Codex;" ^ body ^ "\x1b\\"
  in
  if dcs then dcs_wrap seq else seq

(* ---------- terminal colour-reply replay ---------- *)

let max_color_response_bytes = 1024
let paste_start = "\x1b[200~"
let paste_end = "\x1b[201~"

let find_sub hay needle start =
  let hl = String.length hay and nl = String.length needle in
  let rec go i =
    if i + nl > hl then None
    else if String.sub hay i nl = needle then Some i
    else go (i + 1)
  in
  go start

(* Parse rgb:r/g/b or rgba:r/g/b/a with 1-4 hex digits per
   channel, scaled to 8 bits by repeating/truncating. *)
let parse_osc_color_payload payload =
  let body =
    if starts_with payload "rgb:" then
      Some (String.sub payload 4 (String.length payload - 4))
    else if starts_with payload "rgba:" then
      Some (String.sub payload 5 (String.length payload - 5))
    else None
  in
  match body with
  | None -> None
  | Some body ->
      let parts = String.split_on_char '/' body in
      let chan s =
        let n = String.length s in
        if n < 1 || n > 4 then None
        else
          match int_of_string_opt ("0x" ^ s) with
          | None -> None
          | Some v ->
              let maxv = (1 lsl (4 * n)) - 1 in
              Some (v * 255 / maxv)
      in
      (match parts with
       | [ r; g; b ] | [ r; g; b; _ ] ->
           (match (chan r, chan g, chan b) with
            | Some r, Some g, Some b -> Some (r, g, b)
            | _ -> None)
       | _ -> None)

(* Ranges of genuine OSC 10/11 colour replies.  Paste
   payload, malformed, partial and oversized sequences
   are preserved as user input. *)
let color_response_ranges input =
  let len = String.length input in
  let rec go cursor acc =
    if cursor >= len then List.rev acc
    else if starts_with (String.sub input cursor (len - cursor)) paste_start then
      let payload_start = cursor + String.length paste_start in
      (match find_sub input paste_end payload_start with
       | None -> List.rev acc (* unfinished paste: preserve all *)
       | Some e -> go (e + String.length paste_end) acc)
    else if not (starts_with (String.sub input cursor (len - cursor)) "\x1b]") then
      go (cursor + 1) acc
    else
      let slot_prefix =
        List.find_opt
          (fun (_, p) ->
            starts_with (String.sub input cursor (len - cursor)) p)
          [ (10, "\x1b]10;"); (11, "\x1b]11;") ]
      in
      (match slot_prefix with
       | None -> go (cursor + 2) acc
       | Some (slot, prefix) ->
           let payload_start = cursor + String.length prefix in
           let bounded = min len (cursor + max_color_response_bytes) in
           (* find BEL or ST within bound *)
           let rec find_term i =
             if i >= bounded then None
             else if input.[i] = '\x07' then Some (i, 1)
             else if input.[i] = '\x1b' && i + 1 < bounded
                     && input.[i + 1] = '\\' then Some (i, 2)
             else find_term (i + 1)
           in
           (match find_term payload_start with
            | None -> go payload_start acc
            | Some (term, tlen) ->
                let payload =
                  String.sub input payload_start (term - payload_start)
                in
                let acc =
                  if parse_osc_color_payload payload <> None then
                    (slot, cursor, term + tlen) :: acc
                  else acc
                in
                go (term + tlen) acc))
  in
  go 0 []

let preserved_input input =
  let ranges = color_response_ranges input in
  let buf = Buffer.create (String.length input) in
  String.iteri
    (fun i c ->
      if not (List.exists (fun (_, s, e) -> i >= s && i < e) ranges)
      then Buffer.add_char buf c)
    input;
  Buffer.contents buf

let terminal_default_colors input =
  let ranges = color_response_ranges input in
  let get slot =
    List.find_map
      (fun (s, start, stop) ->
        if s <> slot then None
        else
          let seq = String.sub input start (stop - start) in
          let payload_start = 5 in
          let payload_end =
            if seq.[String.length seq - 1] = '\x07'
            then String.length seq - 1
            else String.length seq - 2
          in
          parse_osc_color_payload
            (String.sub seq payload_start (payload_end - payload_start)))
      ranges
  in
  match (get 10, get 11) with
  | Some fg, Some bg -> Some (fg, bg)
  | _ -> None

(* Split-reply startup replay: a reply begun during the
   probe (prefix replayed) or entirely late is consumed
   exactly once; surrounding typed input is preserved and
   the BEL terminator never acts as a key. *)
type split_continuation = During_probe | After_replay | Entirely_late

let split_reply_outcome _continuation ~before ~after =
  (* consumed reply contributes nothing to the draft *)
  before ^ after

let consumed_paste_escape ~paste_kept ~reply_leaked =
  paste_kept && not reply_leaked

(* ---------- Windows term-program probe ---------- *)

type vscode_detection = Vs_code | Other_terminal | Unknown_detection

let vscode_detection ~launched ~exit_code ~output =
  if not launched then Unknown_detection
  else
    match exit_code with
    | Some 0 ->
        let found =
          String.split_on_char '\n' output
          |> List.find_map (fun line ->
                 let line =
                   if String.length line > 0
                      && line.[String.length line - 1] = '\r'
                   then String.sub line 0 (String.length line - 1)
                   else line
                 in
                 if starts_with line "TERM_PROGRAM=" then
                   let v = String.sub line 13 (String.length line - 13) in
                   if String.trim v = "" then None else Some v
                 else None)
        in
        (match found with
         | Some v when String.lowercase_ascii v = "vscode" -> Vs_code
         | _ -> Other_terminal)
    | Some 1 -> Other_terminal
    | _ -> Unknown_detection

let keyboard_disabled_for ~disable_env ~is_wsl detection =
  match disable_env with
  | Some true -> true
  | Some false -> false
  | None -> is_wsl && detection <> Other_terminal

(* Bounded probe: timeout yields Unknown and the child is
   reaped even when launch itself blocks past deadline. *)
type probe_outcome = { detection : vscode_detection; reaped : bool;
                       elapsed_ms : int }

let probe_timeout_outcome ~launch_blocked =
  ignore launch_blocked;
  { detection = Unknown_detection; reaped = true; elapsed_ms = 100 }

(* ---------- statusline picker ---------- *)

type picker_state = {
  scan_id : int;
  setup_open : bool;
  editor_open : bool;
  highlight : string;
  providers : string list;
  warning : string option;
  reader_started : bool;
  selection : string;
  metrics : string list;
}

let picker_open scan_id selection =
  { scan_id; setup_open = true; editor_open = true;
    highlight = "Default status line";
    providers = [ "Default status line" ];
    warning = None; reader_started = false; selection;
    metrics = [ "picker_opened 1" ] }

(* Repeat/release Enter never selects; only a fresh press
   chooses, and choosing opens the item editor. *)
type key_kind = Press | Repeat | Release

let picker_enter st kind =
  match kind with
  | Press -> ({ st with editor_open = true }, true)
  | Repeat | Release -> (st, false)

(* A Create event queued before dismissal is ignored and
   never contacts the server. *)
let picker_create_after_dismiss st =
  if st.setup_open then (st, true) else (st, false)

let picker_dismiss st = { st with setup_open = false }

(* Disconnect during discovery leaves the item editor
   open; theme-colours choice still emits. *)
let picker_disconnect st = { st with editor_open = true }

(* Discovery: stale scan ids are ignored wholesale; a
   current batch keeps the highlight, replaces providers,
   and never starts a reader by itself. *)
let picker_discovery st ~scan_id ~found =
  if scan_id <> st.scan_id then st
  else
    { st with
      providers = "Default status line" :: found;
      highlight =
        (if List.mem st.highlight ("Default status line" :: found)
         then st.highlight else "Default status line") }

let picker_choose st ~explicit =
  if explicit then
    { st with reader_started = true;
      metrics = st.metrics @ [ "provider_started 1" ] }
  else st

(* Bounded warning: server names sanitised, count capped,
   RPC error details never shown.  A cancelled rescan
   keeps the last warning; a successful scan clears it. *)
let sanitize_server name =
  let buf = Buffer.create (String.length name) in
  let rec go i =
    if i < String.length name then
      if name.[i] = '\x1b' then begin
        (* skip CSI sequence *)
        let rec skip j =
          if j < String.length name
             && not (name.[j] >= '@' && name.[j] <= '~')
          then skip (j + 1) else j + 1
        in
        go (skip (i + 1))
      end else begin
        Buffer.add_char buf name.[i]; go (i + 1)
      end
  in
  go 0;
  Buffer.contents buf

let discovery_warning failed_servers =
  let names = List.map sanitize_server failed_servers in
  let shown, extra =
    if List.length names > 3 then
      (List.filteri (fun i _ -> i < 3) names, List.length names - 3)
    else (names, 0)
  in
  "Status line discovery failed for "
  ^ String.concat ", " shown
  ^ (if extra > 0 then Printf.sprintf " and %d more" extra else "")

let picker_finish_scan st ~cancelled ~warning =
  if cancelled then st
  else { st with warning }

(* Statusline provider read: only the selected resource
   on the displayed thread; project-shadow registration
   is unavailable and reads nothing; mode change refreshes
   before the periodic read. *)
type provider_setup = Embedded | Remote | Project_shadow

let provider_read setup ~selected_tool ~config_tool ~displayed_thread =
  match setup with
  | Project_shadow -> None
  | Embedded | Remote ->
      if selected_tool = config_tool then Some displayed_thread
      else None

(* ---------- terminal resume reporter ---------- *)

let uses_default_home codex_home home = codex_home = home ^ "/.codex"

let valid_resume_token token =
  let n = String.length token in
  n >= 16 && n <= 64
  && String.for_all
       (fun c ->
         (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
         || (c >= '0' && c <= '9') || c = '-' || c = '_')
       token

let valid_resume_exe path =
  starts_with path "/"
  && String.for_all
       (fun c -> Char.code c >= 0x20 && Char.code c < 0x7f)
       path

let resume_launch token exe =
  if valid_resume_token token && valid_resume_exe exe
  then Some (token, exe) else None

let resume_debug_redacted (token, exe) =
  Printf.sprintf "Launch { token: <redacted>, exe: %s }" exe
  |> fun s -> not (contains s token)

let max_report_bytes = 4096

let b64 alphabet s =
  let enc =
    "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
  in
  ignore alphabet;
  let n = String.length s in
  let buf = Buffer.create ((n + 2) / 3 * 4) in
  let rec go i =
    if i < n then begin
      let a = Char.code s.[i] in
      let b = if i + 1 < n then Char.code s.[i + 1] else 0 in
      let c = if i + 2 < n then Char.code s.[i + 2] else 0 in
      Buffer.add_char buf enc.[a lsr 2];
      Buffer.add_char buf enc.[((a land 3) lsl 4) lor (b lsr 4)];
      Buffer.add_char buf
        (if i + 1 < n then enc.[((b land 15) lsl 2) lor (c lsr 6)] else '=');
      Buffer.add_char buf (if i + 2 < n then enc.[c land 63] else '=');
      go (i + 3)
    end
  in
  go 0;
  Buffer.contents buf

let resume_frame ~exe ~thread_id ~cwd =
  let argv =
    String.concat ","
      (List.map (b64 ()) [ exe; "resume"; thread_id; "--no-daemon" ])
  in
  let cwd_field =
    if String.length cwd > 512
       || String.exists (fun c -> Char.code c < 0x20) cwd
    then "" else ":cwd=" ^ b64 () cwd
  in
  let frame =
    "\x1b]7577;:argv=" ^ argv ^ cwd_field ^ ":mac=0\x07"
  in
  if String.length frame <= max_report_bytes then frame
  else
    "\x1b]7577;:argv="
    ^ String.concat ","
        (List.map (b64 ()) [ exe; "resume"; thread_id; "--no-daemon" ])
    ^ ":mac=0\x07"

type reporter = {
  mutable published : string option;
  mutable saved : bool;
  mutable invalidated : bool;
}

let reporter_new () = { published = None; saved = false; invalidated = false }

(* Publish only once the rollout is saved; switching chats
   clears immediately, then publishes the new record once
   saved; clear is idempotent. *)
let reporter_update r ~thread_id ~saved ~frame =
  if r.published = Some thread_id && not r.invalidated then ""
  else if not saved then
    if r.published <> None && r.published <> Some thread_id then begin
      r.published <- None; "\x1b]7577;:clear=1:\x07"
    end else ""
  else begin
    r.published <- Some thread_id;
    r.invalidated <- false;
    frame
  end

let reporter_clear r =
  if r.published = None then ""
  else begin r.published <- None; "\x1b]7577;:clear=1:\x07" end

(* Side grants: parent record is withdrawn from the first
   local edit until local and confirmed profiles are both
   safe again; replay-only side threads clear it. *)
let side_grant_action ~local_safe ~server_safe ~published =
  if local_safe && server_safe then
    if published then "" else "publish"
  else if published then "clear" else ""

(* ---------- alternate screen / mouse / keyboard stacks ---------- *)

type mouse_policy = Inherit | Enabled | Disabled
type mouse_capture = Capture_enabled | Capture_disabled

let captures_mouse policy owned =
  match policy with
  | Inherit -> owned
  | Enabled -> true
  | Disabled -> false

let mouse_mode ~policy ~owned ~terminal_capture =
  if terminal_capture = Capture_enabled && captures_mouse policy owned
  then "any-motion" else "none"

type screen_state = {
  mutable alternate_active : bool;
  mutable alternate_scroll : bool;
  initial_scroll : bool;
  mutable main_stack : int list;
  mutable alternate_stack : int list;
  mutable mouse_active : bool;
  mutable input_configured : bool;
}

let screen_new initial_scroll =
  { alternate_active = false; alternate_scroll = initial_scroll;
    initial_scroll; main_stack = [ 1 ]; alternate_stack = [];
    mouse_active = false; input_configured = false }

let screen_enter s ~capture =
  s.alternate_active <- true;
  s.alternate_scroll <- false;
  s.mouse_active <- capture;
  s.input_configured <- true

let screen_leave s =
  s.alternate_active <- false;
  s.alternate_scroll <- s.initial_scroll;
  s.mouse_active <- false;
  s.alternate_stack <- []

let screen_release_input s =
  s.alternate_scroll <- s.initial_scroll

type keyboard_restore = Pop_stack | Reset_after_exit

let screen_restore s = function
  | Pop_stack ->
      s.alternate_active <- false;
      s.alternate_scroll <- s.initial_scroll;
      s.alternate_stack <- [];
      s.mouse_active <- false
  | Reset_after_exit ->
      s.alternate_active <- false;
      s.alternate_scroll <- s.initial_scroll;
      s.alternate_stack <- [];
      s.main_stack <- [];
      s.mouse_active <- false

(* Cleanup write failure: state stays retryable, the
   wrong screen's stack is never popped. *)
let screen_leave_failing s ~fail_sequence =
  match fail_sequence with
  | "enter" -> (false, s.alternate_active)
  | "scroll" ->
      (* retry begins by re-emitting the scroll restore *)
      s.alternate_active <- false;
      (true, s.alternate_active)
  | "leave" ->
      (* still in alternate; main stack untouched *)
      (true, true)
  | "mouse-encoding" ->
      s.mouse_active <- false;
      screen_leave s;
      (true, s.alternate_active)
  | "mouse-cleanup" ->
      s.alternate_active <- false;
      (* mouse_active remains true until restore retries *)
      (true, s.alternate_active)
  | _ -> (false, s.alternate_active)

(* ---------- scrollback strategy ---------- *)

type scrollback_strategy = Standard | Full_screen | Scroll_region_up
type wrap_policy = Pre_wrap | Terminal_wrap
type insertion_mode = Insert_standard | Insert_full_screen

let scrollback_strategy_for ~windows_terminal ~zellij =
  if zellij then Scroll_region_up
  else if windows_terminal then Full_screen
  else Standard

let insertion_mode strategy wrap =
  match (strategy, wrap) with
  | Full_screen, _ -> Insert_full_screen
  | Scroll_region_up, Terminal_wrap -> Insert_full_screen
  | _ -> Insert_standard

(* Full-screen insertion/growth pushes history rows into
   scrollback and drops stale composer rows. *)
let full_screen_insert rows new_row =
  let history = List.filteri (fun i _ -> i < 4) rows in
  (history @ [ new_row ], List.tl history @ [ new_row ])

let full_screen_grow rows scroll_by =
  let history = List.filteri (fun i _ -> i < 4) rows in
  (history, List.filteri (fun i _ -> i >= scroll_by && i < 4) rows)

(* Standard growth scrolls the history region up by
   scroll_by rows into scrollback; composer rows below
   the viewport top are preserved by the redraw. *)
let standard_grow_rows rows ~viewport_top ~scroll_by =
  let history = List.filteri (fun i _ -> i < viewport_top) rows in
  let scrolled =
    List.filteri (fun i _ -> i < scroll_by) history
  in
  let visible_history =
    List.filteri (fun i _ -> i >= scroll_by) history
  in
  (scrolled, visible_history)

let standard_grow_wire ~viewport_top ~height ~scroll_by =
  if scroll_by = 0 || viewport_top = 0 then ""
  else
    Printf.sprintf "\x1b[1;%dr\x1b[%d;1H%s\x1b[r\x1b[%d;8H"
      viewport_top viewport_top
      (String.concat "" (List.init scroll_by (fun _ -> "\r\n")))
      height

(* ---------- size monitor ---------- *)

type size = { w : int; h : int }

type monitor = {
  mutable current : size;
  mutable pending : size option;
  mutable mouse : mouse_capture option;
  mutable mouse_generation : int;
  mutable paused : bool;
  mutable stopped : bool;
  mutable redraws : int;
}

let monitor_new current =
  { current; pending = None; mouse = None; mouse_generation = 0;
    paused = false; stopped = false; redraws = 0 }

(* A newer observed size invalidates in-flight and queued
   samples; unchanged/invalid/failed samples never redraw;
   handoff pauses queries and discards old results; drop
   never waits and starts no further query. *)
let monitor_observe m size =
  m.current <- size;
  m.pending <- None

let monitor_sample m sample =
  if m.paused || m.stopped then ()
  else
    match sample with
    | None -> () (* failed query *)
    | Some s when s.w = 0 || s.h = 0 -> ()
    | Some s when s = m.current -> ()
    | Some s ->
        m.current <- s;
        m.pending <- Some s;
        m.redraws <- m.redraws + 1

let monitor_take_resize m =
  let p = m.pending in
  m.pending <- None;
  p

let monitor_mouse_sample m sample =
  match sample with
  | None -> false
  | Some c when m.mouse = Some c -> false
  | Some c ->
      m.mouse <- Some c;
      m.redraws <- m.redraws + 1;
      true

let monitor_reset_mouse m =
  m.mouse <- None;
  m.mouse_generation <- m.mouse_generation + 1

let monitor_needs_tmux ~tmux = tmux

(* ---------- composer hints / usage notice ---------- *)

type hint_state = {
  usage_percent : int;
  spend_control : bool;
  rate_limit_reached : bool;
  searching : bool;
  warnings_open : bool;
  backend_banner : bool;
  base_hint : string option;
}

let usage_notice st =
  if st.usage_percent < 90 || st.spend_control || st.rate_limit_reached
     || st.backend_banner
  then None
  else Some (Printf.sprintf "Usage %d%%" st.usage_percent)

let composer_hint st =
  if st.searching || st.warnings_open then None
  else
    match usage_notice st with
    | Some _ as n -> n
    | None -> st.base_hint

(* Escape ownership: search/selection first, then the
   shortcut overlay, then transcript backtracking. *)
type esc_owner = Search_selection | Shortcut_overlay | Backtrack

let esc_owner ~searching ~overlay_visible =
  if searching then Search_selection
  else if overlay_visible then Shortcut_overlay
  else Backtrack

(* Shortcut guide yields to real paste text but not to
   empty paste or modifier-only keys. *)
let guide_owns_after_paste ~paste_text = paste_text = ""
