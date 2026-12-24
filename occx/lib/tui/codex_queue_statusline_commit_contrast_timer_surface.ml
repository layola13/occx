(* Session queue commands, statusline provider resolution,
   streaming commit ticks, contrast resolution and status
   timer surface.  Upstream: session_queue_commands.rs (7
   residual declarations), statusline_provider.rs (7),
   streaming/commit_tick.rs (7), style/contrast.rs (7) and
   status_indicator_widget/timer.rs (6) non-test bodies at
   52baeae.  Host server/terminal effects are explicit
   plans; constants, wording and guard order follow
   upstream.  ococ overlap: mini/streaming shapes
   registered only; no replacement. *)

(* Upstream declarations transcribed: THREAD_QUEUE_ADD_METHOD,
   ensure_no_local_daemon, run_session_queue_command,
   run_session_queue_action_with_app_server,
   resume_if_unloaded, ReadResponse, is_unsupported_queue_error,
   LOOKUP_TIMEOUT, ProviderLookupError, McpServerName,
   McpToolName, ProviderSelection, ResolvedStatuslineProvider,
   has_project_field, CommitTickScope, CommitTickOutput,
   stream_queue_snapshot, resolve_chunking_plan,
   apply_commit_tick_plan, drain_stream_controller,
   drain_plan_stream_controller, MIN_TEXT_CONTRAST,
   MAX_CACHED_FOREGROUNDS, ForegroundKey, FOREGROUNDS,
   selection_style, Contrast, code_style_at, StatusTimer,
   display_elapsed_at, next_tick_delay, pause_at, resume_at,
   elapsed_at *)

(* ---- session_queue_commands.rs ---- *)

let jsonrpc_invalid_request = -32600
let jsonrpc_method_not_found = -32601
let thread_queue_add_method = "thread/queue/add"

(* ensure_no_local_daemon: queuing through an embedded
   server while a daemon runs would split the queue. *)
let ensure_no_local_daemon ~daemon_socket_present =
  if daemon_socket_present then
    Error
      "cannot queue through an embedded app server while a \
       local app-server daemon is running; remove \
       configuration overrides or use --remote"
  else Ok ()

(* run_session_queue_command guard order: --no-daemon
   without an explicit remote rejects first; after embedded
   startup the daemon probe repeats (one may have started);
   unsupported queue errors from an implicit daemon or
   explicit remote get update guidance; resume failure is
   a stderr warning, the queue still succeeded. *)
let run_session_queue_command_plan ~no_daemon ~explicit_remote
    ~embedded =
  if no_daemon && not explicit_remote then
    Error
      "--no-daemon cannot be used with codex queue. Queuing \
       must discover the shared server to avoid writing \
       through a separate server."
  else
    Ok
      ([ "find_codex_home"; "start_app_server(Queue)" ]
       @ (if (not explicit_remote) && embedded then
            [ "ensure_no_local_daemon" ]
          else [])
       @ [ "run_session_queue_action_with_app_server" ])

let queue_unsupported_guidance ~explicit_remote =
  let server =
    if explicit_remote then "remote app server"
    else "local app-server daemon"
  in
  Printf.sprintf
    "the %s does not support thread/queue/add; update or \
     restart the %s"
    server server

let queued_message_line ~submission_id ~thread_id =
  Printf.sprintf "Queued message %s for thread %s."
    submission_id thread_id

let queue_resume_warning ~thread_id ~error =
  Printf.sprintf
    "Warning: message was queued, but could not resume \
     thread %s: %s"
    thread_id error

(* run_session_queue_action_with_app_server: a parseable
   thread id is used directly; otherwise named lookup over
   active sessions (non-interactive kinds plus the empty
   Atlas/ChatGPT filter) with label verification. *)
let queue_target_resolution ~target_is_thread_id =
  if target_is_thread_id then `Direct
  else `Lookup_active_with_label_verification

let queue_no_session_error target =
  Printf.sprintf "No active session found matching '%s'." target

let queue_invalid_session_id_error id =
  Printf.sprintf "app server returned invalid session id `%s`" id

let thread_queue_add_params ~thread_id ~message
    ~client_message_id =
  [ ("thread_id", thread_id);
    ("input", "Text:" ^ message);
    ("client_user_message_id", client_message_id);
    ("responsesapi_client_metadata", "None") ]

(* resume_if_unloaded: embedded servers cannot resume;
   only the status decodes (remote paths may be foreign);
   a loaded thread needs nothing, NotLoaded resumes
   excluding turns. *)
type read_response = { rr_status : string }

let resume_if_unloaded_plan ~embedded ~status =
  if embedded then
    Error "start a local daemon or specify a server with --remote"
  else if status <> "NotLoaded" then Ok []
  else Ok [ "ThreadResume(exclude_turns=true)" ]

(* is_unsupported_queue_error: method-not-found, or invalid
   request carrying the experimental-required message or
   the unknown-variant prefix, on thread/queue/add only. *)
let is_unsupported_queue_error ~method_ ~code ~message
    ~experimental_message =
  method_ = thread_queue_add_method
  && (code = jsonrpc_method_not_found
      || (code = jsonrpc_invalid_request
          && (message = experimental_message
              || String.length message >= 46
                 && String.sub message 0 46
                    = "Invalid request: unknown variant \
                       `thread/queue/add`")))

(* ---- statusline_provider.rs ---- *)

let lookup_timeout_secs = 5

type provider_lookup_error =
  | Lookup_timed_out
  | Lookup_request of string

let provider_lookup_error_message = function
  | Lookup_timed_out ->
      "statusline provider lookup timed out after 5 seconds"
  | Lookup_request error -> error

(* Saved identity is independent of display title and URI. *)
type mcp_server_name = string
type mcp_tool_name = string

type provider_id = {
  pid_server : mcp_server_name;
  pid_tool : mcp_tool_name;
}

type provider_selection =
  | Selection_saved of provider_id
  | Selection_discovered of provider_id * string option

type resolved_statusline_provider = {
  rsp_thread : string;
  rsp_provider : provider_id;
  rsp_uri : string;
}

(* Lookup races the deadline biased toward timeout; a
   result landing at or after the deadline still times out. *)
let provider_lookup_outcome ~finished_before_deadline =
  if finished_before_deadline then `Resolved else `Timed_out

(* Resolve gates: project-defined server, plugin or
   marketplace registrations never resolve globally; the
   live registration must keep the same owner and be
   connected. *)
let provider_resolve_gate ~project_sets_server
    ~project_sets_plugin ~project_sets_marketplace
    ~global_found ~global_has_tool ~live_found ~owner_matches
    ~live_connected ~server_name =
  if project_sets_server then Ok None
  else if not global_found then Ok None
  else if not global_has_tool then Ok None
  else if project_sets_plugin || project_sets_marketplace then
    Ok None
  else if not live_found then Ok None
  else if not owner_matches then Ok None
  else if not live_connected then
    Error (Printf.sprintf "MCP server %s is not connected" server_name)
  else Ok (Some "provider")

let statusline_read_meta_key =
  "com.openai/codex-statusline-state"

(* has_project_field: layers arrive highest first.  A
   scalar/array first definition decides by its origin;
   objects recurse per field until a non-object breaks the
   chain; all-same-origin short-circuits. *)
type config_value =
  | Scalar
  | Object of (string * config_value) list

let rec has_project_field definitions =
  match definitions with
  | [] -> false
  | (project, first) :: rest ->
      if first = Scalar
         || List.for_all (fun (origin, _) -> origin = project) rest
      then project
      else
        (* Field-wise recursion with origins preserved; the
           first non-object definition breaks the chain. *)
        let field_definitions =
          let rec go acc = function
            | [] -> acc
            | (origin, Object table) :: tail ->
                go
                  (List.fold_left
                     (fun acc (key, value) ->
                       let existing =
                         Option.value
                           (List.assoc_opt key acc)
                           ~default:[]
                       in
                       (key, existing @ [ (origin, value) ])
                       :: List.remove_assoc key acc)
                     acc table)
                  tail
            | (_, Scalar) :: _ -> acc
          in
          go [] definitions
        in
        if field_definitions = [] then project
        else
          List.exists
            (fun (_, values) -> has_project_field values)
            field_definitions

(* ---- streaming/commit_tick.rs ---- *)

type commit_tick_scope = Any_mode | Catch_up_only | Replay

type commit_tick_output = {
  cto_cells : string list;
  cto_has_controller : bool;
  cto_all_idle : bool;
}

let commit_tick_output_default =
  { cto_cells = []; cto_has_controller = false;
    cto_all_idle = true }

(* stream_queue_snapshot sums depth and keeps the maximum
   oldest age across controllers. *)
let stream_queue_snapshot controllers =
  List.fold_left
    (fun (queued, oldest) (lines, age) ->
      ( queued + lines,
        match (oldest, age) with
        | Some a, Some b -> Some (max a b)
        | Some a, None -> Some a
        | None, other -> other ))
    (0, None) controllers

(* resolve_chunking_plan logs only mode transitions. *)
let resolve_chunking_plan ~prior_mode ~decision_mode
    ~queued_lines ~oldest_age_ms ~entered_catch_up =
  if decision_mode = prior_mode then []
  else
    [ Printf.sprintf
        "stream chunking mode transition %s->%s queued=%d \
         oldest=%s entered_catch_up=%b"
        prior_mode decision_mode queued_lines
        (match oldest_age_ms with
         | Some ms -> string_of_int ms
         | None -> "none")
        entered_catch_up ]

(* Scope handling: Replay batches the whole snapshot before
   restoring the reader; CatchUpOnly still runs policy but
   commits only in CatchUp, else the default output. *)
let commit_tick_plan ~scope ~queued_lines ~decision_mode
    ~decision_plan =
  match scope with
  | Replay -> `Batch queued_lines
  | Catch_up_only when decision_mode <> "CatchUp" -> `Suppressed
  | Any_mode | Catch_up_only -> `Plan decision_plan

(* apply_commit_tick_plan drains stream then plan
   controller from queue heads, preserving order; idle is
   the conjunction over present controllers. *)
let apply_commit_tick_plan results =
  List.fold_left
    (fun output (cell, is_idle) ->
      { cto_cells =
          output.cto_cells
          @ (match cell with Some c -> [ c ] | None -> []);
        cto_has_controller = true;
        cto_all_idle = output.cto_all_idle && is_idle })
    commit_tick_output_default results

(* Single is a one-line drain; Batch is multi-line,
   including instant catch-up of the full backlog. *)
let drain_stream_controller = function
  | `Single -> "on_commit_tick"
  | `Batch max_lines ->
      Printf.sprintf "on_commit_tick_batch(%d)" max_lines

let drain_plan_stream_controller = drain_stream_controller

(* ---- style/contrast.rs ---- *)

let min_text_contrast = 4.5
let max_cached_foregrounds = 512

type contrast =
  | Readable of (int * int * int) option
  | Preserve of (int * int * int) option

type foreground_key = {
  fk_preferred : int * int * int;
  fk_background : (int * int * int) option;
  fk_level : string;
  fk_contrast : contrast;
}

(* FOREGROUNDS cache: resolved background and capability
   are part of the key; a full cache clears wholesale. *)
let foreground_cache_insert ~size =
  if size >= max_cached_foregrounds then `Clear_then_insert
  else `Insert

let luminance (r, g, b) =
  let channel value =
    let value = float_of_int value /. 255.0 in
    if value <= 0.04045 then value /. 12.92
    else ((value +. 0.055) /. 1.055) ** 2.4
  in
  0.2126 *. channel r +. 0.7152 *. channel g
  +. 0.0722 *. channel b

let contrast_ratio a b =
  let a = luminance a and b = luminance b in
  (max a b +. 0.05) /. (min a b +. 0.05)

(* selection_style: no background or an unresolvable fill
   is the reversed fallback; light backgrounds take the
   lighter blue first; a fill under 1.25 ratio swaps to the
   alternate when it contrasts more; text is (0,0,46)
   resolved readable on the fill. *)
let selection_style_plan ~has_background ~background_is_light
    ~fill_resolvable ~fill_ratio ~alternate_ratio =
  if not has_background || not fill_resolvable then
    ("Reset", "Reset", [ "bold"; "not_dim"; "reversed" ])
  else
    let preferred, alternate =
      if background_is_light then ("CHATGPT_BLUE_100", "CHATGPT_BLUE_200")
      else ("CHATGPT_BLUE_200", "CHATGPT_BLUE_100")
    in
    let fill =
      if fill_ratio < 1.25 && alternate_ratio > fill_ratio then
        alternate
      else preferred
    in
    ( "foreground(0,0,46 on fill)",
      fill,
      [ "bold"; "not_dim"; "not_reversed" ] )

(* Resolve minimum: Preserve keeps subtle theme differences
   up to the target; Readable always targets 4.5. *)
let resolve_minimum contrast ~preferred ~background =
  match (contrast, background) with
  | Preserve _, Some bg ->
      min (contrast_ratio preferred bg) min_text_contrast
  | _ -> min_text_contrast

(* TrueColor resolution blends toward the better endpoint
   in 255 steps, preserving hue as far as possible;
   Ansi256 picks the nearest indexed color at/above the
   minimum, prose color last; Ansi16/Unknown reset. *)
let resolve_level_plan ~has_background ~level ~ratio_ok =
  match (has_background, level) with
  | false, _ -> "best_color_for_level(preferred)"
  | true, "TrueColor" ->
      if ratio_ok then "rgb(preferred)"
      else "blend(endpoint,preferred,step/255) first >= 4.5"
  | true, "Ansi256" ->
      "nearest XTERM_COLORS[16..] >= minimum, prose last"
  | true, _ -> "Reset"

(* code_style_at: table cells recurse with rebased byte
   offsets; otherwise literal/formatted ranges binary
   search by range end. *)
let code_style_at ~ranges ~byte =
  List.exists (fun (start, end_) -> start <= byte && byte < end_) ranges

let code_style_table_rebase ~cell_range_start ~byte
    ~fragment_start =
  cell_range_start + byte - fragment_start

(* Literal cue: first unused of bold/underlined/italic,
   else reversed+underlined; bare reverse stays for Find
   and selection. *)
let literal_cue ~used =
  match
    List.find_opt
      (fun modifier -> not (List.mem modifier used))
      [ "BOLD"; "UNDERLINED"; "ITALIC" ]
  with
  | Some modifier -> [ modifier ]
  | None -> [ "REVERSED"; "UNDERLINED" ]

(* ---- status_indicator_widget/timer.rs ---- *)

type status_timer = {
  st_display_started_at : int option;
  st_elapsed_running_ms : int;
  st_last_resume_at : int;
  st_is_paused : bool;
}

let status_timer_default ~now =
  { st_display_started_at = None;
    st_elapsed_running_ms = 0;
    st_last_resume_at = now;
    st_is_paused = false }

let saturating_since ~now ~since = max 0 (now - since)

let elapsed_at timer ~now =
  timer.st_elapsed_running_ms
  + (if timer.st_is_paused then 0
     else saturating_since ~now ~since:timer.st_last_resume_at)

(* A phase display origin overrides the shown clock without
   changing turn accounting. *)
let display_elapsed_at timer ~now =
  match timer.st_display_started_at with
  | Some started -> saturating_since ~now ~since:started
  | None -> elapsed_at timer ~now

(* next_tick_delay: paused with no display origin never
   ticks; otherwise time to the next displayed second. *)
let next_tick_delay timer ~now =
  if timer.st_is_paused && timer.st_display_started_at = None
  then None
  else
    let elapsed = display_elapsed_at timer ~now in
    Some (1000 - (elapsed mod 1000))

(* pause_at/resume_at are idempotent; reset keeps the
   modal pause state. *)
let pause_at timer ~now =
  if timer.st_is_paused then timer
  else
    { timer with
      st_elapsed_running_ms =
        timer.st_elapsed_running_ms
        + saturating_since ~now ~since:timer.st_last_resume_at;
      st_is_paused = true }

let resume_at timer ~now =
  if timer.st_is_paused then
    { timer with st_last_resume_at = now; st_is_paused = false }
  else timer

let status_timer_reset timer ~elapsed_ms ~now =
  { timer with
    st_elapsed_running_ms = elapsed_ms;
    st_last_resume_at = now }
