(* Live execution bodies, round 17: terminal title +
   program-status protocols, terminal capability verdicts
   feeding them, terminal-size telemetry buckets, system
   sleep observation, thread label / turn tip / transcript
   mode, workspace headline, subscription labels, update
   version/cache semantics, user-prompt context heading.

   Upstream (52baeae): terminal_title.rs (282),
   terminal_program_status.rs (359),
   terminal_capabilities.rs (title_encoding / web_link /
   program-status support / telemetry labels /
   notification caps / pointer reset slice),
   terminal_size_telemetry.rs (59), system_sleep.rs (125,
   platform submodules modelled as injected observation),
   thread_label.rs (56), turn_tip.rs (33),
   transcript_mode.rs (24), workspace_messages.rs (29),
   subscription.rs (44), updates_cache.rs (51),
   update_versions.rs (220), version.rs (2),
   user_prompt.rs (83).  Earlier rounds registered these
   at surface level only; no sanitizer / cache state
   machine / bucket / semver body existed tui-side.

   Effects (stdout write, env/terminal probe, metrics
   counter, OS sleep monitor, filesystem) are injected
   inputs / returned plans, exactly as upstream separates
   the verdict from the write.  No tty, network, login or
   dialogue flow is exercised here.

   ococ reuse (header-named, no dune dep per CONTRACT
   section 6): mini/mini_live loop+footer is the title /
   status consumer, tui_notty paint/events/OSC the escape
   writer, tui_input editor the prompt consumer,
   tui_dialog picker the thread-label consumer,
   permission.ml hybrid Once/Always/Reject popup (the
   Blocked(Permission) producer), tui_util width engine
   under Codex_unicode_width (reused in code below).
   ococ has no OSC 7501/21337 program status, title
   sanitizer, sleep observation, subscription labels or
   update-version ordering; all new-written codex
   surface.  Estimate: 0 lines moved. *)

let codepoints = Codex_fuzzy_match.codepoints
let encode_cp = Codex_fuzzy_match.encode_cp
let display_width = Codex_unicode_width.display_width

let string_of_cps cps =
  let buf = Buffer.create 64 in
  List.iter (encode_cp buf) cps;
  Buffer.contents buf

let trim s =
  (* Rust str::trim: Unicode Pattern_White_Space.  ASCII +
     the common Unicode spaces; full table is a registered
     delta in codex_goldens_title_table. *)
  let is_ws cp =
    cp = 0x09 || cp = 0x0A || cp = 0x0B || cp = 0x0C
    || cp = 0x0D || cp = 0x20 || cp = 0x85 || cp = 0xA0
    || cp = 0x1680 || (cp >= 0x2000 && cp <= 0x200A)
    || cp = 0x2028 || cp = 0x2029 || cp = 0x202F
    || cp = 0x205F || cp = 0x3000
  in
  let cps = codepoints s in
  let rec drop = function
    | cp :: rest when is_ws cp -> drop rest
    | l -> l
  in
  string_of_cps (List.rev (drop (List.rev (drop cps))))

(* ================= terminal_title.rs ================= *)

let max_terminal_title_chars = 240

type title_encoding = Unicode | Ascii

type set_terminal_title_result = Applied | No_visible_content

(* char::is_whitespace (Unicode White_Space property). *)
let is_title_whitespace cp =
  (cp >= 0x09 && cp <= 0x0D) || cp = 0x20 || cp = 0x85
  || cp = 0xA0 || cp = 0x1680
  || (cp >= 0x2000 && cp <= 0x200A)
  || cp = 0x2028 || cp = 0x2029 || cp = 0x202F
  || cp = 0x205F || cp = 0x3000

let is_control cp = cp < 0x20 || (cp >= 0x7F && cp <= 0x9F)

let is_disallowed_terminal_title_char cp =
  is_control cp
  || cp = 0x00AD || cp = 0x034F || cp = 0x061C
  || cp = 0x180E
  || (cp >= 0x200B && cp <= 0x200F)
  || (cp >= 0x202A && cp <= 0x202E)
  || (cp >= 0x2060 && cp <= 0x206F)
  || (cp >= 0xFE00 && cp <= 0xFE0F)
  || cp = 0xFEFF
  || (cp >= 0xFFF9 && cp <= 0xFFFB)
  || (cp >= 0x1BCA0 && cp <= 0x1BCA3)
  || (cp >= 0xE0100 && cp <= 0xE01EF)

(* GNU Screen truncates Unicode OSC titles to a byte, so
   Ascii encoding maps the activity spinner / bullet to
   printable ASCII and every other non-ASCII char to '?'.
   The cloud variation selector U+FE0F survives only in
   Unicode encoding, directly after U+2601 with no
   pending space.  Whitespace runs collapse to one space;
   a pending space is dropped when it would consume the
   last of the 240 chars (visible char wins). *)
let sanitize_terminal_title title encoding =
  let out = ref [] in
  (* reversed codepoints *)
  let written = ref 0 in
  let pending_space = ref false in
  let stopped = ref false in
  List.iter
    (fun cp ->
      if not !stopped then
        if is_title_whitespace cp then
          pending_space := !out <> []
        else begin
          let cloud_selector =
            encoding = Unicode && cp = 0xFE0F
            && not !pending_space
            && (match !out with 0x2601 :: _ -> true | _ -> false)
          in
          if is_disallowed_terminal_title_char cp
             && not cloud_selector
          then ()
          else begin
            let cp =
              match (encoding, cp) with
              | Ascii, (0x280B | 0x283C | 0x2807) -> Char.code '|'
              | Ascii, (0x2819 | 0x2834 | 0x280F) -> Char.code '/'
              | Ascii, (0x2839 | 0x2826) -> Char.code '-'
              | Ascii, (0x2838 | 0x2827) -> Char.code '\\'
              | Ascii, 0x25CF -> Char.code '*'
              | Ascii, cp when cp >= 0x80 -> Char.code '?'
              | _, cp -> cp
            in
            if !pending_space then begin
              let remaining =
                max_terminal_title_chars - !written
              in
              if remaining > 1 then begin
                out := 0x20 :: !out;
                incr written;
                pending_space := false
              end
            end;
            if !written >= max_terminal_title_chars then
              stopped := true
            else begin
              out := cp :: !out;
              incr written
            end
          end
        end)
    (codepoints title);
  string_of_cps (List.rev !out)

(* OSC 0 terminated with BEL (not ST): some integrations
   expose the ST terminator in process decorations. *)
let set_window_title_ansi title = "\x1b]0;" ^ title ^ "\x07"

let set_window_title_winapi_error =
  "tried to execute SetWindowTitle using WinAPI; use ANSI instead"

(* set_terminal_title plan: non-terminal stdout is a
   successful no-op (Applied) before sanitization; empty
   post-sanitization is No_visible_content, never a clear
   (clearing is caller policy). *)
type title_write_plan =
  | Title_no_write of set_terminal_title_result
  | Title_write of string (* full OSC bytes *)

let set_terminal_title_plan ~stdout_is_terminal ~encoding title =
  if not stdout_is_terminal then Title_no_write Applied
  else
    let sanitized = sanitize_terminal_title title encoding in
    if sanitized = "" then Title_no_write No_visible_content
    else Title_write (set_window_title_ansi sanitized)

let clear_terminal_title_plan ~stdout_is_terminal =
  if not stdout_is_terminal then None
  else Some (set_window_title_ansi "")

(* ===== terminal_capabilities.rs (verdict slice) ===== *)

(* Screen stays an output hop inside another multiplexer;
   TERM=screen alone is not sufficient (tmux uses it too),
   so screen_active is the injected probe verdict. *)
let title_encoding_of ~screen_active =
  if screen_active then Ascii else Unicode

type terminal_name =
  | Apple_terminal | Ghostty | Rex | Orca | Iterm2
  | Warp_terminal | Vs_code | Wez_term | Kitty
  | Alacritty | Konsole | Gnome_terminal | Vte
  | Windows_terminal | Dumb | Unknown_terminal

type multiplexer = Tmux | Zellij

type web_link_display = Label_only | With_destination

(* Non-direct sessions always show the destination; direct
   sessions label-only except Apple/Warp/Dumb/Unknown. *)
let web_link_display ~is_direct name =
  if not is_direct then With_destination
  else
    match name with
    | Ghostty | Iterm2 | Wez_term | Rex | Orca | Kitty
    | Vs_code | Alacritty | Windows_terminal | Konsole
    | Gnome_terminal | Vte ->
        Label_only
    | Apple_terminal | Warp_terminal | Dumb
    | Unknown_terminal ->
        With_destination

let detect_web_link_display ~direct_stdout ~is_direct name =
  if not direct_stdout then With_destination
  else web_link_display ~is_direct name

(* VTE 0.54 introduced a parser that safely ignores
   unknown OSC sequences. *)
let min_vte_version_with_safe_osc = 5400

type program_status_support = {
  osc_7501 : bool;
  osc_21337 : bool;
}

(* backend: None = not VTE; Some None = VTE, version
   unknown (allowed); Some (Some v) gated at 5400.
   OSC 21337 additionally needs direct iTerm2: no
   multiplexer and no Screen hop. *)
let terminal_program_status_support ~name ~backend_vte_version
    ~has_multiplexer ~stdout_is_terminal ~screen_active =
  let osc_7501 =
    stdout_is_terminal
    &&
    match backend_vte_version with
    | Some (Some v) -> v >= min_vte_version_with_safe_osc
    | Some None -> true
    | None -> true
  in
  let osc_21337 =
    osc_7501 && name = Iterm2 && not has_multiplexer
    && not screen_active
  in
  { osc_7501; osc_21337 }

let interactive_terminal_warning name =
  if name = Dumb then Some "TERM is set to \"dumb\"" else None

type pointer_reset = Pointer_text | Pointer_release

(* Only request CSS pointer shapes when their OSC 22
   reset is known; any multiplexer disables. *)
let pointer_reset_detect ~name ~has_multiplexer =
  if has_multiplexer then None
  else
    match name with
    | Kitty -> Some Pointer_release
    | Ghostty -> Some Pointer_text
    | _ -> None

(* Fixed category labels, never the versioned or
   user-provided terminal identifier. *)
let telemetry_labels ~name ~multiplexer =
  let terminal_name =
    match name with
    | Apple_terminal -> "apple_terminal"
    | Ghostty -> "ghostty"
    | Rex -> "rex"
    | Orca -> "orca"
    | Iterm2 -> "iterm2"
    | Warp_terminal -> "warp"
    | Vs_code -> "vscode"
    | Wez_term -> "wezterm"
    | Kitty -> "kitty"
    | Alacritty -> "alacritty"
    | Konsole -> "konsole"
    | Gnome_terminal -> "gnome_terminal"
    | Vte -> "vte"
    | Windows_terminal -> "windows_terminal"
    | Dumb -> "dumb"
    | Unknown_terminal -> "unknown"
  in
  let mux =
    match multiplexer with
    | Some Tmux -> "tmux"
    | Some Zellij -> "zellij"
    | None -> "none"
  in
  (terminal_name, mux)

type notification_capabilities = {
  osc9 : bool;
  dcs_passthrough : bool;
  max_body_bytes : int option; (* None = usize::MAX *)
  focused_notice : string option;
}

(* Ghostty has a fixed notification buffer and suppresses
   focused banners. *)
let notification_capabilities ~name ~multiplexer =
  let ghostty = name = Ghostty in
  { osc9 =
      (match name with
       | Ghostty | Iterm2 | Kitty | Warp_terminal | Wez_term ->
           true
       | _ -> false);
    dcs_passthrough = multiplexer = Some Tmux;
    max_body_bytes = (if ghostty then Some 255 else None);
    focused_notice =
      (if ghostty then
         Some "Test sent \xc2\xb7 Ghostty hides banners while focused"
       else None) }

(* ======== terminal_program_status.rs ======== *)

type program_status_kind = Permission | Question | Auth

type program_status =
  | Idle
  | Working
  | Blocked of program_status_kind
  | Done
  | Error_status

(* StartupDialog::Update exists only in non-debug builds;
   modelled as a flag on the record lookup. *)
type startup_dialog = Trust | Hooks | Update_dialog

let startup_dialog_record ~debug_assertions = function
  | Trust -> Some ("startup/trust", Permission)
  | Hooks -> Some ("startup/hooks", Permission)
  | Update_dialog ->
      if debug_assertions then None
      else Some ("startup/update", Question)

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

let program_status_kind_name = function
  | Permission -> "permission"
  | Question -> "question"
  | Auth -> "auth"

(* iTerm detail: title-sanitized (Unicode), then ';' and
   '\\' backslash-escaped, in that order. *)
let sanitize_iterm_session_detail detail =
  let sanitized = sanitize_terminal_title detail Unicode in
  let buf = Buffer.create (String.length sanitized) in
  String.iter
    (fun c ->
      if c = ';' || c = '\\' then Buffer.add_char buf '\\';
      Buffer.add_char buf c)
    sanitized;
  Buffer.contents buf

(* SetTerminalProgramStatus::write_ansi: optional OSC
   21337 (BEL-terminated) first, then OSC 7501
   (ST-terminated) with :kind= only when Blocked and
   :id= only for dialog child records. *)
let set_program_status_ansi ~id ~status ~iterm_detail
    ~emit_iterm_status =
  let buf = Buffer.create 96 in
  if emit_iterm_status then
    Buffer.add_string buf
      (Printf.sprintf
         "\x1b]21337;status=%s;indicator=%s;status-color=;detail=%s\x07"
         (iterm_label status) (iterm_indicator status)
         iterm_detail);
  Buffer.add_string buf
    (Printf.sprintf "\x1b]7501;state=%s:app=codex"
       (protocol_state status));
  (match status with
   | Blocked kind ->
       Buffer.add_string buf
         (":kind=" ^ program_status_kind_name kind)
   | _ -> ());
  (match id with
   | Some id -> Buffer.add_string buf (":id=" ^ id)
   | None -> ());
  Buffer.add_string buf "\x1b\\";
  Buffer.contents buf

let clear_program_status_ansi ~id ~emit_iterm_status =
  let buf = Buffer.create 64 in
  if emit_iterm_status then
    Buffer.add_string buf
      "\x1b]21337;status=;indicator=;status-color=;detail=\x07";
  Buffer.add_string buf "\x1b]7501;state=clear";
  (match id with
   | Some id -> Buffer.add_string buf (":id=" ^ id)
   | None -> ());
  Buffer.add_string buf "\x1b\\";
  Buffer.contents buf

let set_program_status_winapi_error =
  "tried to set terminal program status using WinAPI; use ANSI instead"

let clear_program_status_winapi_error =
  "tried to clear terminal program status using WinAPI; use ANSI instead"

(* Process-wide cache: write+cache under one lock so
   panic-hook cleanup cannot interleave with a draw.
   Equal (status, detail) is a no-write; a failed emit
   leaves the cache untouched (emit precedes mutation);
   invalidate only moves non-Cleared to Invalidated, so
   the next draw re-emits after terminal handoff. *)
type cached_status =
  | Cached_cleared
  | Cached_reported of program_status
  | Cached_invalidated

type session_status_state = {
  cached : cached_status;
  detail : string;
}

let session_status_initial =
  { cached = Cached_cleared; detail = "" }

type status_update_plan =
  | Status_no_write of session_status_state
  | Status_emit of session_status_state
    (* state to commit only if the emit succeeds *)

let session_status_update st status detail =
  if st.cached = status && st.detail = detail then
    Status_no_write st
  else Status_emit { cached = status; detail }

let session_status_invalidate st =
  if st.cached = Cached_cleared then st
  else { st with cached = Cached_invalidated }

(* set/clear entry gates: cfg(test) and no OSC 7501 are
   successful no-ops; detail is sanitized only when OSC
   21337 is supported, else forced empty (so detail-only
   changes dedupe away on non-iTerm terminals). *)
let set_terminal_program_status_plan ~is_test ~support st
    status detail =
  if is_test || not support.osc_7501 then Status_no_write st
  else
    let detail =
      if support.osc_21337 then
        sanitize_iterm_session_detail
          (match detail with Some d -> d | None -> "")
      else ""
    in
    session_status_update st (Cached_reported status) detail

let clear_terminal_program_status_plan ~is_test ~support st =
  if is_test || not support.osc_7501 then Status_no_write st
  else session_status_update st Cached_cleared ""

(* DialogStatus: child record only -- never clears the
   root, never emits iTerm status.  Same value / test /
   no-7501 is a no-op; clearing the previous dialog must
   succeed before the new one is reported, and a failed
   step leaves the recorded dialog as it was at that
   point (None after a successful clear). *)
type dialog_status_step =
  | Dialog_clear of string (* id *)
  | Dialog_report of string * program_status_kind

let dialog_status_plan ~is_test ~support ~debug_assertions
    current next =
  if current = next || is_test || not support.osc_7501 then
    []
  else
    let clear_steps =
      match current with
      | Some d -> (
          match startup_dialog_record ~debug_assertions d with
          | Some (id, _) -> [ Dialog_clear id ]
          | None -> [])
      | None -> []
    in
    let report_steps =
      match next with
      | Some d -> (
          match startup_dialog_record ~debug_assertions d with
          | Some (id, kind) -> [ Dialog_report (id, kind) ]
          | None -> [])
      | None -> []
    in
    clear_steps @ report_steps

let dialog_step_ansi = function
  | Dialog_clear id ->
      clear_program_status_ansi ~id:(Some id)
        ~emit_iterm_status:false
  | Dialog_report (id, kind) ->
      set_program_status_ansi ~id:(Some id)
        ~status:(Blocked kind) ~iterm_detail:""
        ~emit_iterm_status:false

let dialog_clear_error_log = "failed to clear dialog status: "
let dialog_report_error_log = "failed to report dialog status: "

(* ===== terminal_size_telemetry.rs ===== *)

(* Bucket labels avoid '<' and '+' (metrics tag
   validation rejects them).  Ranges are half-open. *)
let terminal_size_tags ~width ~height =
  let columns =
    if width = 0 then "unknown"
    else if width < 40 then "under-40"
    else if width < 80 then "40-79"
    else if width < 120 then "80-119"
    else if width < 240 then "120-239"
    else if width < 480 then "240-479"
    else "480-and-up"
  in
  let rows =
    if height = 0 then "unknown"
    else if height < 15 then "under-15"
    else if height < 24 then "15-23"
    else if height < 40 then "24-39"
    else if height < 80 then "40-79"
    else if height < 120 then "80-119"
    else "120-and-up"
  in
  [ ("terminal_columns", columns); ("terminal_rows", rows) ]

type launch_tags = {
  labels : (string * string) list;
  analytics_enabled : bool;
}

let launch_tags_default = { labels = []; analytics_enabled = false }

let terminal_size_counter_name = "codex.tui.terminal_size"

(* record: empty launch labels (no exporter installed at
   startup) or no global metrics = silent no-op; else
   launch labels ++ size tags ++ observation_reason,
   increment 1, analytics-consent flag passed through,
   result discarded. *)
type terminal_size_record =
  | Size_not_recorded
  | Size_record of {
      counter : string;
      increment : int;
      labels : (string * string) list;
      analytics_enabled : bool;
    }

let terminal_size_record_plan ~context ~metrics_present
    ~reason ~width ~height =
  if context.labels = [] || not metrics_present then
    Size_not_recorded
  else
    Size_record
      { counter = terminal_size_counter_name;
        increment = 1;
        labels =
          context.labels
          @ terminal_size_tags ~width ~height
          @ [ ("observation_reason", reason) ];
        analytics_enabled = context.analytics_enabled }

(* read_size: Unix window_size (may spawn tput when the
   direct query fails), Windows size(); any error yields
   the default 0x0, which buckets as unknown/unknown. *)
let read_size_fallback = (0, 0)

(* ===== system_sleep.rs ===== *)

(* Every view shares one voice owner; observation and the
   current app mailbox travel together across view changes
   and reconnects.  Times are injected monotonic ms.
   Platform monitors (linux logind / macos IOKit / windows
   power / fallback no-op) only call publish / observe;
   their bodies are platform oracles, registered in
   codex_goldens_title_table. *)
type sleep_state = {
  sender_id : int;
  first_observed_ms : int option;
  started_ms : int option; (* macOS only upstream *)
}

let sleep_initial sender_id =
  { sender_id; first_observed_ms = None; started_ms = None }

(* replace: swap mailbox; if a sleep was already observed,
   re-send SystemSleep to the NEW mailbox (the old one may
   be discarded with a wakeup still queued). *)
let sleep_replace st new_sender_id =
  ( { st with sender_id = new_sender_id },
    st.first_observed_ms <> None )

(* begin_active_session: clears the old observation before
   accepting events (a delayed wakeup from a previous call
   must not kill the new session); returns start instant,
   recorded on macOS for the observe comparison. *)
let sleep_begin_active_session ~is_macos st now_ms =
  ( { st with
      first_observed_ms = None;
      started_ms = (if is_macos then Some now_ms else st.started_ms)
    },
    now_ms )

(* publish (linux/windows/test): first observation wins
   (get_or_insert), but the wakeup event is sent every
   time -- it only wakes the app. *)
let sleep_publish st now_ms =
  let first =
    match st.first_observed_ms with
    | Some _ as f -> f
    | None -> Some now_ms
  in
  ({ st with first_observed_ms = first }, true)

(* observed_at: macOS re-observes against last_sleep
   before reading (injected verdict: a sleep instant
   after session start becomes the first observation if
   none yet); other platforms read the stored value. *)
let sleep_observed_at ~is_macos ~macos_last_sleep_ms st =
  if not is_macos then (st, st.first_observed_ms)
  else
    match (st.first_observed_ms, st.started_ms, macos_last_sleep_ms) with
    | None, Some started, Some slept when slept > started ->
        let st = { st with first_observed_ms = Some slept } in
        (st, st.first_observed_ms)
    | _ -> (st, st.first_observed_ms)

(* ===== thread_label.rs ===== *)

type thread_label_style = Plain_label | Cloud_label

let thread_label_style_of_is_cloud = function
  | true -> Cloud_label
  | false -> Plain_label

(* U+FE0F requests emoji presentation. *)
let thread_label_prefix = function
  | Plain_label -> ""
  | Cloud_label -> "\xe2\x98\x81\xef\xb8\x8f "

(* span_width of the prefix: cloud + VS16 + space.
   Per-grapheme cell width (see precision_table_text); the VS16
   contributes 0, cloud 1, space 1. *)
let thread_label_prefix_width style =
  match style with Plain_label -> 0 | Cloud_label -> 2

(* render: prefix is dropped entirely when it cannot fit
   with at least one column of label (width <= prefix);
   otherwise the label truncates to width - prefix and
   the dim prefix span is inserted at the front.  The
   truncation itself lives in precision_table_text
   (truncate_line_with_ellipsis_if_overflow). *)
type thread_label_render_plan =
  | Label_truncate_only of int (* width *)
  | Label_with_prefix of int (* label width budget *)

let thread_label_render_plan style width =
  let prefix_width = thread_label_prefix_width style in
  if prefix_width = 0 || width <= prefix_width then
    Label_truncate_only width
  else Label_with_prefix (width - prefix_width)

let thread_label_decorate style title =
  thread_label_prefix style ^ title

(* render_text: Plain keeps the picker's plain-text
   grapheme truncation; Cloud goes through line render. *)
type thread_label_text_plan =
  | Label_text_plain_truncate
  | Label_text_line_render

let thread_label_text_plan = function
  | Plain_label -> Label_text_plain_truncate
  | Cloud_label -> Label_text_line_render

(* ===== turn_tip.rs ===== *)

(* One expendable tip row: drawing records exposure,
   measuring/clipping does not.  Render only when the
   area is non-empty AND the whole line fits the width
   (no truncation); height forced to 1, intersected with
   the buffer; rendered rect recorded only on draw. *)
type turn_tip_state = { rendered : (int * int * int * int) option }

let turn_tip_initial = { rendered = None }

let turn_tip_desired_height ~line_width ~width =
  if line_width <= width then 1 else 0

let turn_tip_render st ~line_width ~area ~buf_area =
  let (x, y, w, h) = area in
  if w = 0 || h = 0 || line_width > w then (st, None)
  else
    let (bx, by, bw, bh) = buf_area in
    let ix = max x bx and iy = max y by in
    let ix2 = min (x + w) (bx + bw) in
    let iy2 = min (y + 1) (by + bh) in
    if ix2 <= ix || iy2 <= iy then (st, None)
    else
      let rect = (ix, iy, ix2 - ix, iy2 - iy) in
      ({ rendered = Some rect }, Some rect)

(* ===== transcript_mode.rs ===== *)

(* Terminal restrictions beat the configured preference;
   the launch-time mode survives session changes so native
   scrollback never receives retained-only updates. *)
type transcript_mode = Owned_transcript | Terminal_transcript

let transcript_mode_resolve ~owned_enabled
    ~alternate_screen_enabled =
  if owned_enabled && alternate_screen_enabled then
    Owned_transcript
  else Terminal_transcript

let transcript_mode_is_owned = function
  | Owned_transcript -> true
  | Terminal_transcript -> false

(* ===== workspace_messages.rs ===== *)

let workspace_headline_refresh_interval_secs = 5 * 60

type workspace_message = {
  archived : bool;
  is_headline : bool;
  body : string;
}

type workspace_headline_result =
  | Headline_available of string option
  | Headline_feature_disabled

(* First unarchived headline whose trimmed body is
   non-empty; feature flag off short-circuits. *)
let workspace_headline_from_response ~feature_enabled messages =
  if not feature_enabled then Headline_feature_disabled
  else
    let rec find = function
      | [] -> None
      | m :: rest ->
          if (not m.archived) && m.is_headline then
            let headline = trim m.body in
            if headline <> "" then Some headline else find rest
          else find rest
    in
    Headline_available (find messages)

(* ===== subscription.rs ===== *)

type subscription_display = Status_display | Analytics_display

type plan_type =
  | Plan_free | Plan_go | Plan_plus | Plan_pro
  | Plan_pro_lite | Plan_pro_max | Plan_team
  | Plan_self_serve_business_usage_based | Plan_business
  | Plan_self_serve_business_pro_lite
  | Plan_enterprise_cbp_automation | Plan_enterprise
  | Plan_ent26 | Plan_enterprise_cbp_usage_based
  | Plan_edu | Plan_edu_plus | Plan_edu_pro
  | Plan_hc_consumption | Plan_law | Plan_fin_serv
  | Plan_sci | Plan_sci_plus | Plan_unknown

(* KnownPlan::display_name (protocol/auth.rs) for the
   pass-through plans. *)
let known_plan_display_name = function
  | Plan_hc_consumption | Plan_law | Plan_fin_serv ->
      "Enterprise"
  | Plan_sci -> "Academic Researchers"
  | Plan_sci_plus -> "Academic Researchers Plus"
  | _ -> ""

let subscription_label display plan =
  match (plan, display) with
  | Plan_free, _ -> "Free"
  | Plan_go, _ -> "Go"
  | Plan_plus, _ -> "Plus"
  | Plan_pro, _ -> "Pro 200"
  | Plan_pro_lite, _ -> "Pro 100"
  | Plan_pro_max, _ -> "Pro 500"
  | (Plan_team | Plan_self_serve_business_usage_based), _ ->
      "Business"
  | Plan_business, Status_display -> "Enterprise"
  | Plan_self_serve_business_pro_lite, Status_display ->
      "Business Premium"
  | (Plan_business | Plan_self_serve_business_pro_lite),
    Analytics_display ->
      "Business"
  | Plan_enterprise_cbp_automation, Status_display ->
      "Enterprise (Automation)"
  | Plan_enterprise_cbp_automation, Analytics_display
  | (Plan_enterprise | Plan_ent26
    | Plan_enterprise_cbp_usage_based), _ ->
      "Enterprise"
  | Plan_edu, Status_display -> "Edu"
  | Plan_edu_plus, Status_display -> "Edu Plus"
  | Plan_edu_pro, Status_display -> "Edu Pro"
  | (Plan_edu | Plan_edu_plus | Plan_edu_pro),
    Analytics_display ->
      "Education"
  | (Plan_hc_consumption | Plan_law | Plan_fin_serv
    | Plan_sci | Plan_sci_plus), _ ->
      known_plan_display_name plan
  | Plan_unknown, Status_display -> "Unknown"
  | Plan_unknown, Analytics_display -> "Account"

(* ===== version.rs / updates_cache.rs ===== *)

(* env!("CARGO_PKG_VERSION"); workspace version is 0.0.0
   in the source tree (source build). *)
let codex_cli_version_shape = "compile-time CARGO_PKG_VERSION"
let workspace_source_version = "0.0.0"

let version_filename = "version.json"

let version_filepath codex_home =
  if codex_home = "" then version_filename
  else if codex_home.[String.length codex_home - 1] = '/' then
    codex_home ^ version_filename
  else codex_home ^ "/" ^ version_filename

type version_info = {
  latest_version : string;
  last_checked_at : string; (* RFC3339 *)
  dismissed_version : string option;
}

let unix_epoch_rfc3339 = "1970-01-01T00:00:00Z"

(* dismiss_version: unreadable/corrupt cache is replaced
   with latest=version, last_checked=UNIX_EPOCH,
   dismissed=None, then dismissed is set; JSON line +
   trailing newline; parent dir created first.  Field
   order is declaration order; dismissed_version is
   always serialized (Option, no skip). *)
let dismiss_version_plan ~existing ~version =
  let info =
    match existing with
    | Some info -> info
    | None ->
        { latest_version = version;
          last_checked_at = unix_epoch_rfc3339;
          dismissed_version = None }
  in
  { info with dismissed_version = Some version }

let version_info_json_line info =
  let dismissed =
    match info.dismissed_version with
    | Some v -> Printf.sprintf "\"%s\"" v
    | None -> "null"
  in
  Printf.sprintf
    "{\"latest_version\":\"%s\",\"last_checked_at\":\"%s\",\"dismissed_version\":%s}\n"
    info.latest_version info.last_checked_at dismissed

(* ===== update_versions.rs ===== *)

(* Loose triple parse: trim, split '.', first three
   components must parse as u64 (a 4th component is never
   looked at, so "1.2.3.4" parses; "1.2.3-beta" fails on
   the patch).  Used by is_newer / is_source_build. *)
let parse_version_loose v =
  let parts = String.split_on_char '.' (trim v) in
  let parse_u64 s =
    if s = "" then None
    else
      let ok = ref true in
      String.iter
        (fun c -> if c < '0' || c > '9' then ok := false)
        s;
      if not !ok then None
      else (try Some (int_of_string s) with _ -> None)
  in
  match parts with
  | a :: b :: c :: _ -> (
      match (parse_u64 a, parse_u64 b, parse_u64 c) with
      | Some a, Some b, Some c -> Some (a, b, c)
      | _ -> None)
  | _ -> None

let is_newer ~latest ~current =
  match (parse_version_loose latest, parse_version_loose current) with
  | Some l, Some c -> Some (l > c)
  | _ -> None

let extract_version_from_latest_tag tag =
  let prefix = "rust-v" in
  let n = String.length prefix in
  if String.length tag >= n && String.sub tag 0 n = prefix then
    Ok (String.sub tag n (String.length tag - n))
  else
    Error
      (Printf.sprintf "Failed to parse latest tag name '%s'" tag)

let is_source_build_version v =
  parse_version_loose v = Some (0, 0, 0)

(* Strict semver (semver crate): numeric core without
   leading zeros, dot-separated prerelease identifiers
   ([0-9A-Za-z-], numeric ones no leading zeros), build
   metadata after '+' (identifiers, leading zeros ok). *)
type semver = {
  major : int;
  minor : int;
  patch : int;
  pre : string list;
  build : string;
}

let semver_ident_ok s =
  s <> ""
  &&
  let ok = ref true in
  String.iter
    (fun c ->
      if
        not
          ((c >= '0' && c <= '9')
          || (c >= 'A' && c <= 'Z')
          || (c >= 'a' && c <= 'z')
          || c = '-')
      then ok := false)
    s;
  !ok

let semver_numeric_no_leading_zero s =
  s <> ""
  && (String.length s = 1 || s.[0] <> '0')
  &&
  let ok = ref true in
  String.iter (fun c -> if c < '0' || c > '9' then ok := false) s;
  !ok

let parse_semver v =
  let core_pre, build =
    match String.index_opt v '+' with
    | Some i ->
        ( String.sub v 0 i,
          String.sub v (i + 1) (String.length v - i - 1) )
    | None -> (v, "")
  in
  let build_ok =
    build = ""
    || List.for_all semver_ident_ok
         (String.split_on_char '.' build)
  in
  let core, pre =
    match String.index_opt core_pre '-' with
    | Some i ->
        ( String.sub core_pre 0 i,
          String.split_on_char '.'
            (String.sub core_pre (i + 1)
               (String.length core_pre - i - 1)) )
    | None -> (core_pre, [])
  in
  let pre_ok =
    List.for_all
      (fun id ->
        semver_ident_ok id
        &&
        let numeric =
          let ok = ref true in
          String.iter
            (fun c -> if c < '0' || c > '9' then ok := false)
            id;
          !ok
        in
        (not numeric) || semver_numeric_no_leading_zero id)
      pre
  in
  match String.split_on_char '.' core with
  | [ a; b; c ]
    when build_ok && pre_ok
         && semver_numeric_no_leading_zero a
         && semver_numeric_no_leading_zero b
         && semver_numeric_no_leading_zero c -> (
      try
        Some
          { major = int_of_string a;
            minor = int_of_string b;
            patch = int_of_string c;
            pre;
            build }
      with _ -> None)
  | _ -> None

(* cmp_precedence: core, then release > prerelease,
   prerelease identifiers numeric < alphanumeric, numeric
   compared numerically, shorter prefix-equal list is
   smaller.  Build metadata ignored. *)
let semver_cmp_precedence a b =
  let core =
    compare (a.major, a.minor, a.patch)
      (b.major, b.minor, b.patch)
  in
  if core <> 0 then core
  else
    match (a.pre, b.pre) with
    | [], [] -> 0
    | [], _ -> 1
    | _, [] -> -1
    | _ ->
        let is_numeric s =
          let ok = ref (s <> "") in
          String.iter
            (fun c -> if c < '0' || c > '9' then ok := false)
            s;
          !ok
        in
        let rec go xs ys =
          match (xs, ys) with
          | [], [] -> 0
          | [], _ -> -1
          | _, [] -> 1
          | x :: xr, y :: yr ->
              let c =
                match (is_numeric x, is_numeric y) with
                | true, true ->
                    compare (int_of_string x) (int_of_string y)
                | true, false -> -1
                | false, true -> 1
                | false, false -> compare x y
              in
              if c <> 0 then c else go xr yr
        in
        go a.pre b.pre

(* Older daemons treat the preference as unconditional;
   source builds have no release order (0.0.0 client only
   matches an identical 0.0.0 server, string equality). *)
let daemon_supports_search_mcp ~client ~server =
  match server with
  | None -> false
  | Some server ->
      if client = "0.0.0" then server = client
      else
        match (parse_semver client, parse_semver server) with
        | Some c, Some s -> semver_cmp_precedence s c >= 0
        | _ -> false

type server_version_notice = Notice_older | Notice_different

(* Stable clients compare release precedence; prerelease
   clients only order within the same release line; local
   builds (0.0.0 core or any build metadata) and other
   release lines compare identity (full semver equality,
   build included).  Older additionally requires the
   server to have no build metadata and a non-0.0.0 core. *)
let server_version_notice_kind ~client ~server =
  match (parse_semver client, parse_semver server) with
  | Some c, Some s ->
      let client_release = (c.major, c.minor, c.patch) in
      let server_release = (s.major, s.minor, s.patch) in
      let client_is_local =
        client_release = (0, 0, 0) || c.build <> ""
      in
      if
        client_is_local
        || (c.pre <> [] && client_release <> server_release)
      then if c <> s then Some Notice_different else None
      else if
        s.build = "" && server_release <> (0, 0, 0)
        && semver_cmp_precedence c s > 0
      then Some Notice_older
      else None
  | _ -> None

(* ===== user_prompt.rs ===== *)

(* Context precedes this delimiter so transcript rendering
   across surfaces can show the user's request. *)
let request_heading = "## My request for Codex:"

type user_input_item =
  | Text_item of {
      text : string;
      elements : (int * int * string option) list;
        (* byte_range start/end, placeholder *)
    }
  | Other_item (* image etc.: relative order preserved *)

(* Prefix the FIRST text item in place (image/text order
   unchanged), shifting its element byte ranges by the
   prefix length; with no text item, insert a new text
   item at index 0 holding only the prefix.  Returns the
   byte offset of the heading: context_len + 1. *)
let apply_prompt_context_to_user_input ~context_text items =
  let prefix = context_text ^ "\n" ^ request_heading ^ "\n" in
  let prefix_len = String.length prefix in
  let rec go acc = function
    | [] -> None
    | Text_item { text; elements } :: rest ->
        let shifted =
          List.map
            (fun (start, end_, placeholder) ->
              (start + prefix_len, end_ + prefix_len, placeholder))
            elements
        in
        Some
          (List.rev acc
          @ Text_item { text = prefix ^ text; elements = shifted }
            :: rest)
    | item :: rest -> go (item :: acc) rest
  in
  let items =
    match go [] items with
    | Some items -> items
    | None ->
        Text_item { text = prefix; elements = [] } :: items
  in
  (items, String.length context_text + 1)

(* rsplit on the heading (last occurrence wins, so a
   heading inside the user's own prompt after ours is the
   delimiter); request is trimmed, offset points at the
   first non-whitespace byte of the request.  No heading:
   (message, 0) untrimmed. *)
let extract_prompt_request_with_offset message =
  let hlen = String.length request_heading in
  let mlen = String.length message in
  let rec find_last i acc =
    if i + hlen > mlen then acc
    else if String.sub message i hlen = request_heading then
      find_last (i + 1) (Some i)
    else find_last (i + 1) acc
  in
  match find_last 0 None with
  | None -> (message, 0)
  | Some idx ->
      let request =
        String.sub message (idx + hlen) (mlen - idx - hlen)
      in
      let trimmed = trim request in
      let leading =
        let rec count i =
          if i >= String.length request then i
          else
            let c = request.[i] in
            if c = ' ' || c = '\t' || c = '\n' || c = '\r'
            then count (i + 1)
            else i
        in
        (* ASCII fast path; Unicode trim_start length is
           computed on codepoints below when needed. *)
        let ascii = count 0 in
        if ascii < String.length request
           && Char.code request.[ascii] < 0x80
        then ascii
        else
          String.length request
          - String.length
              (let cps = codepoints request in
               let rec drop = function
                 | cp :: rest when is_title_whitespace cp ->
                     drop rest
                 | l -> l
               in
               string_of_cps (drop cps))
      in
      (trimmed, idx + hlen + leading)

let _ = display_width
