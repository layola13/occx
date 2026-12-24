(* ChatWidget constants/init + paste-burst detector surface.
   Upstream: chatwidget.rs residual constants/ChatWidgetInit/
   CloudIdleCheck (18) and bottom_pane/paste_burst.rs
   non-test residual body (18) at 52baeae.  Times are ms
   instants; the burst machine is pure state transitions.
   ococ overlap: tui_input paste shape; thresholds are codex. *)

let default_model_display_name = "loading"
let trusted_access_for_cyber_verification_warning =
  "Your conversations have multiple flags for possible cybersecurity risk. Responses may take longer because extra safety checks are on. To get authorized for security work, join the Trusted Access for Cyber program: https://chatgpt.com/cyber"
let memories_enable_notice = "Memories will be enabled in the next session."
let plan_mode_reasoning_scope_title = "Apply reasoning change"
let plan_mode_reasoning_scope_plan_only = "Apply to Plan mode override"
let plan_mode_reasoning_scope_all_modes =
  "Apply to global default and Plan mode override"
let connectors_selection_view_id = "connectors-selection"
let pet_selection_loading_view_id = "pet-selection-loading"
let ambient_pet_wrap_gap_columns = 2
let tui_stub_message = "Not available in TUI yet."
let user_shell_command_help_title = "Prefix a command with ! to run it locally"
let user_shell_command_help_hint = "Example: !ls"
let approve_for_me_label = "Approve for me"
let auto_review_description =
  "Only ask for actions detected as potentially unsafe"
let default_openai_base_url = "https://api.openai.com/v1"
let default_status_line_items =
  [ "model-with-reasoning"; "current-dir"; "thread-name" ]

type chat_widget_init = {
  config : string;
  local_settings : string;
  frame_requester : string;
  app_event_tx : string;
  workspace_command_runner : string option;
  initial_user_message : string option;
  enhanced_keys_supported : bool;
  has_chatgpt_account : bool;
  requires_openai_auth : bool;
  has_codex_backend_auth : bool;
  model_catalog : string;
  feedback : string;
  is_first_run : bool;
  status_account_display : string option;
  initial_plan_type : string option;
  model : string option;
  startup_tooltip_override : string option;
  status_line_invalid_items_warned : bool;
  terminal_title_invalid_items_warned : bool;
  session_telemetry : string;
}

(* (backend_id, thread_id, label, oneshot result) *)
type cloud_idle_check = string * string * string * (unit, string) result

(* ---- paste_burst.rs ---- *)

let paste_burst_min_chars = 3
let paste_enter_suppress_window_ms = 120
let paste_burst_char_interval_ms = 8
let paste_burst_active_idle_timeout_ms = 8 (* 60 on Windows *)

type paste_burst = {
  last_plain_char_time : int option;
  consecutive_plain_char_burst : int;
  burst_window_until : int option;
  buffer : string;
  active : bool;
  pending_first_char : (char * int) option;
}

let paste_burst_default =
  { last_plain_char_time = None; consecutive_plain_char_burst = 0;
    burst_window_until = None; buffer = ""; active = false;
    pending_first_char = None }

type char_decision =
  | Begin_buffer of { retro_chars : int }
  | Buffer_append
  | Retain_first_char
  | Begin_buffer_from_pending

type retro_grab = { start_byte : int; grabbed : string }

type flush_result = Flush_paste of string | Flush_typed of char | Flush_none

let recommended_flush_delay_ms = paste_burst_char_interval_ms + 1
let recommended_active_flush_delay_ms =
  paste_burst_active_idle_timeout_ms + 1

let pending_char burst = Option.map fst burst.pending_first_char

let exclude_preview_time burst elapsed_ms =
  match burst.pending_first_char with
  | None -> burst
  | Some (ch, held_at) ->
      let held_at = held_at + elapsed_ms in
      { burst with pending_first_char = Some (ch, held_at);
                   last_plain_char_time = Some held_at }

let is_active_internal burst = burst.active || burst.buffer <> ""
let is_active burst =
  is_active_internal burst || burst.pending_first_char <> None

let recent_plain_char_count burst now =
  match burst.last_plain_char_time with
  | Some t when now - t <= paste_burst_char_interval_ms ->
      burst.consecutive_plain_char_burst
  | _ -> 0

let note_plain_char burst now =
  { burst with
    consecutive_plain_char_burst = recent_plain_char_count burst now + 1;
    last_plain_char_time = Some now }

let on_plain_char_no_hold burst now =
  let burst = note_plain_char burst now in
  if burst.active then
    ( { burst with
        burst_window_until = Some (now + paste_enter_suppress_window_ms) },
      Some Buffer_append )
  else if burst.consecutive_plain_char_burst >= paste_burst_min_chars then
    ( burst,
      Some
        (Begin_buffer
           { retro_chars = max 0 (burst.consecutive_plain_char_burst - 1) }) )
  else (burst, None)

let in_burst_window burst now =
  match burst.burst_window_until with
  | Some until -> now <= until
  | None -> false

let newline_should_insert_instead_of_submit burst now =
  is_active burst || in_burst_window burst now

let direct_insert_newline_should_insert burst now =
  newline_should_insert_instead_of_submit burst now
  || recent_plain_char_count burst now > 0

let handoff_deadline burst =
  let interval =
    if is_active_internal burst then paste_burst_active_idle_timeout_ms
    else paste_burst_char_interval_ms
  in
  let from_last =
    Option.map (fun last -> last + interval) burst.last_plain_char_time
  in
  match (from_last, burst.burst_window_until) with
  | Some a, Some b -> Some (max a b)
  | Some _ as a, None -> a
  | None, b -> b

let extend_window burst now =
  { burst with
    burst_window_until = Some (now + paste_enter_suppress_window_ms) }

let begin_with_retro_grabbed burst grabbed now =
  { burst with
    buffer = burst.buffer ^ grabbed; active = true;
    burst_window_until = Some (now + paste_enter_suppress_window_ms) }

let append_char_to_buffer burst ch now =
  { burst with
    buffer = burst.buffer ^ String.make 1 ch;
    burst_window_until = Some (now + paste_enter_suppress_window_ms) }

let try_append_char_if_active burst ch now =
  if burst.active || burst.buffer <> "" then
    (append_char_to_buffer burst ch now, true)
  else (burst, false)

let clear_after_explicit_paste _burst = paste_burst_default

let char_indices s =
  let n = String.length s in
  let rec go i acc =
    if i >= n then List.rev acc
    else
      let b = Char.code s.[i] in
      let len =
        if b < 0x80 then 1 else if b < 0xe0 then 2
        else if b < 0xf0 then 3 else 4
      in
      go (i + len) (i :: acc)
  in
  go 0 []

let retro_start_index before retro_chars =
  if retro_chars = 0 then String.length before
  else
    let indices = char_indices before in
    let count = List.length indices in
    if retro_chars > count then 0
    else List.nth indices (count - retro_chars)
