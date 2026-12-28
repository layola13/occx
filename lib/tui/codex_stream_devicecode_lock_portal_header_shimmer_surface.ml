(* Markdown stream collector, headless device-code login,
   Linux session lock, sidebar file portal constants,
   status header reasoning lines and summary shimmer.
   Upstream: markdown_stream.rs (5 residual declarations),
   onboarding/auth/headless_chatgpt_login.rs (5),
   session_lock/linux.rs (5), sidebar_file/linux.rs (5),
   status_indicator_widget/header.rs (5) and
   summary_shimmer.rs (5) non-test bodies at 52baeae.
   Host bus/render effects are explicit plans; constants
   and wording follow upstream.  ococ overlap:
   tui_message/mini shapes registered only; no
   replacement. *)

(* Upstream declarations transcribed:
   MarkdownStreamCollector, commit_complete_source,
   committed_source, pending_source,
   finalize_and_take_source, start_headless_chatgpt_login,
   render_device_code_login, render_device_code_prompt,
   set_device_code_state_for_active_attempt,
   set_device_code_error_for_active_attempt, SERVICE,
   SESSION, unique_graphical_session, session_proxy,
   local_x_display, CHOOSER_TIMEOUT, MONITORING, PORTAL,
   OBJECT, OPEN_URI, StatusHeader, ReasoningLine,
   from_summary, is_reasoning, heading_text, START_DELAY,
   SWEEP_SECONDS, INTERVAL_SECONDS, REVEAL_SECONDS,
   SOFT_EDGE_COLUMNS *)

(* ---- markdown_stream.rs ---- *)

(* Newline-gated accumulator: production commits operate
   on raw source boundaries only; width/cwd serve
   test-only rendering helpers. *)
type markdown_stream_collector = {
  msc_buffer : string;
  msc_committed_source_len : int;
  msc_width : int option;
}

let markdown_stream_new width =
  { msc_buffer = ""; msc_committed_source_len = 0;
    msc_width = width }

let markdown_stream_push collector delta =
  { collector with msc_buffer = collector.msc_buffer ^ delta }

let markdown_stream_clear collector =
  { collector with msc_buffer = "";
    msc_committed_source_len = 0 }

(* Commit up to the last newline; no newline or nothing
   new returns None so incomplete blocks never render. *)
let commit_complete_source collector =
  match String.rindex_opt collector.msc_buffer '\n' with
  | None -> (collector, None)
  | Some idx ->
      let commit_end = idx + 1 in
      let commit_start = collector.msc_committed_source_len in
      if commit_end <= commit_start then (collector, None)
      else
        ( { collector with
            msc_committed_source_len = commit_end },
          Some (commit_start, commit_end) )

let committed_source collector =
  String.sub collector.msc_buffer 0
    collector.msc_committed_source_len

let pending_source collector =
  let start = collector.msc_committed_source_len in
  String.sub collector.msc_buffer start
    (String.length collector.msc_buffer - start)

(* Finalize transfers the complete source, newline-
   terminated when non-empty, and clears the collector;
   callers invoke only when truly complete/interrupted. *)
let finalize_and_take_source collector =
  let out = collector.msc_buffer in
  let out =
    if out <> "" && not (String.ends_with ~suffix:"\n" out)
    then out ^ "\n"
    else out
  in
  (markdown_stream_clear collector, out)

(* ---- onboarding/auth/headless_chatgpt_login.rs ---- *)

(* Start sets pending device-code state with a fresh
   request id and schedules a frame before spawning the
   LoginAccount ChatgptDeviceCode request. *)
let start_headless_chatgpt_login_plan ~request_id =
  [ "sign_in_state:ChatGptDeviceCode:pending:" ^ request_id;
    "schedule_frame";
    "spawn:LoginAccount:ChatgptDeviceCode" ]

let render_device_code_login_banner ~showing_copyable_auth =
  if showing_copyable_auth then
    "Finish signing in via your browser"
  else "Preparing device code login"

(* Animation reschedules every 100ms only when enabled
   and not suppressed. *)
let device_code_animation_plan ~enabled ~suppressed =
  if enabled && not suppressed then
    [ "schedule_frame_in:100ms" ]
  else []

(* Prompt layout: heading, blank, open-link line, blank,
   two-space cyan underlined URL, blank, enter-code and
   code, cancel hint. *)
let render_device_code_prompt_lines ~heading ~prompt
    ~open_link ~enter_code =
  match prompt with
  | None -> [ heading; "" ]
  | Some (url, code) ->
      [ heading; ""; open_link; ""; "  " ^ url; "";
        enter_code; "  " ^ code ]

(* State/error updates apply only to the active attempt;
   error returns to PickMode before recording the message
   and scheduling a frame. *)
let set_device_code_state_for_active_attempt ~matches =
  if matches then
    (true, [ "install_next_state"; "schedule_frame" ])
  else (false, [])

let set_device_code_error_for_active_attempt ~matches
    ~message =
  if matches then
    ( true,
      [ "sign_in_state:PickMode";
        "error:Some:" ^ message; "schedule_frame" ] )
  else (false, [])

(* ---- session_lock/linux.rs ---- *)

let login1_service = "org.freedesktop.login1"
let login1_session_interface = "org.freedesktop.login1.Session"
let login1_manager_path = "/org/freedesktop/login1"
let login1_manager_interface = "org.freedesktop.login1.Manager"

(* GNOME terminal servers may forward DISPLAY /
   WAYLAND_DISPLAY without a session ID: resolve only an
   unambiguous graphical login for this user. *)
let unique_graphical_session_guard ~local_display ~wayland =
  if local_display = None && not wayland then
    Error "no local graphical client environment"
  else Ok "ListSessions"

let unique_graphical_session_select sessions =
  match sessions with
  | [ only ] -> Some only
  | _ -> None

(* Session proxy: login1 destination, session interface,
   no property cache. *)
let session_proxy_plan path =
  (login1_service, path, login1_session_interface, "CacheProperties::No")

(* Local X display: ":N", "unix:N" or "unix/:N", optional
   ".screen" suffix, both parts numeric. *)
let local_x_display display =
  let strip prefix =
    if String.starts_with ~prefix display then
      Some
        (String.sub display (String.length prefix)
           (String.length display - String.length prefix))
    else None
  in
  let number =
    match strip ":" with
    | Some _ as found -> found
    | None -> (
        match strip "unix/:" with
        | Some _ as found -> found
        | None -> strip "unix:")
  in
  match number with
  | None -> None
  | Some number -> (
      match String.split_on_char '.' number with
      | [ n ] -> int_of_string_opt n
      | [ n; screen ] -> (
          match int_of_string_opt screen with
          | Some _ -> int_of_string_opt n
          | None -> None)
      | _ -> None)

(* ---- sidebar_file/linux.rs ---- *)

let chooser_timeout_secs = 120
let portal_unavailable = "Desktop portal unavailable"
let file_monitoring_unavailable = "File monitoring unavailable"
let file_changed_message = "File changed. Reopen preview."
let portal_service = "org.freedesktop.portal.Desktop"
let portal_object = "/org/freedesktop/portal/desktop"
let portal_open_uri_interface = "org.freedesktop.portal.OpenURI"

(* Guarded open is read-only O_NOFOLLOW|O_NONBLOCK|
   O_NOCTTY; loop/missing/not-dir read as changed, other
   errors as cannot-open. *)
let guarded_file_open_error = function
  | "ELOOP" | "ENOENT" | "ENOTDIR" -> file_changed_message
  | _ -> "Cannot open file"

let guarded_file_open_flags =
  [ "read"; "O_NOFOLLOW"; "O_NONBLOCK"; "O_NOCTTY" ]

(* ---- status_indicator_widget/header.rs ---- *)

type reasoning_line = {
  rl_item_id : string option;
  rl_part : int;
  rl_start : int;
}

type status_header = {
  sh_text : string;
  sh_source : reasoning_line option;
}

let status_header_from_text text =
  { sh_text = text; sh_source = None }

let status_header_is_reasoning header =
  header.sh_source <> None

(* Heading text trims, strips leading '#'s, rejects
   empty/comment fragments, and unwraps a leading bold
   span (empty bold alone rejects). *)
let heading_text raw =
  let line = String.trim raw in
  let rec strip_hashes s =
    if String.starts_with ~prefix:"#" s then
      strip_hashes (String.sub s 1 (String.length s - 1))
    else s
  in
  let line = String.trim (strip_hashes line) in
  if
    List.mem line [ ""; "*"; "<"; "<!"; "<!-" ]
    || String.starts_with ~prefix:"<!--" line
  then None
  else if String.starts_with ~prefix:"**" line then
    let rest = String.sub line 2 (String.length line - 2) in
    match String.split_on_char '*' rest with
    | bold :: "" :: trailing ->
        let trailing = String.concat "*" trailing in
        if bold = "" && trailing = "" then None
        else Some (bold ^ trailing)
    | _ -> None
  else Some line

(* from_summary scans lines from the end, taking the last
   line with heading text and recording its byte start. *)
let status_header_from_summary ~item_id ~part summary =
  let lines = String.split_on_char '\n' summary in
  let rec scan start = function
    | [] -> None
    | line :: rest -> (
        match scan (start + String.length line + 1) rest with
        | Some _ as found -> found
        | None ->
            Option.map
              (fun text ->
                { sh_text = text;
                  sh_source =
                    Some
                      { rl_item_id = item_id; rl_part = part;
                        rl_start = start } })
              (heading_text line))
  in
  scan 0 lines

(* Extend reads through the end of the same line even
   when a chunk contains the next one: same item/part,
   prefix empty or newline-ended, new text extends old. *)
let status_header_extend_plan header ~item_id ~part
    ~prefix_ok ~new_text =
  match (header.sh_source, new_text) with
  | Some source, Some text
    when source.rl_item_id = item_id && source.rl_part = part
         && prefix_ok
         && String.starts_with ~prefix:header.sh_text text ->
      Some
        (String.sub text (String.length header.sh_text)
           (String.length text - String.length header.sh_text))
  | _ -> None

(* ---- summary_shimmer.rs ---- *)

let shimmer_start_delay_ms = 600
let shimmer_sweep_seconds = 1.0
let shimmer_interval_seconds = 4.0
let shimmer_fade_seconds = 0.1
let shimmer_reveal_seconds = 0.74
let shimmer_soft_edge_columns = 2.0

(* Reduced motion renders plain text; no palette renders
   dim; otherwise the sampled header text shimmers. *)
let summary_shimmer_plan ~reduced ~has_palette ~has_sample =
  if reduced then `Plain
  else if not has_palette then `Dim
  else if has_sample then `Shimmer_sampled
  else `Shimmer
