(* V8 isolate/runtime body (tools side): the engine
   semantics beneath Codex_code_mode_v8, transcribed 1:1
   from upstream code-mode-runtime/src/v8_init.rs,
   code-mode-runtime/src/runtime/mod.rs (spawn_runtime,
   run_runtime, command loop, supervision) and the value
   conversion precision of runtime/value.rs.  No JS
   engine is embedded or run (hard rule + AGENTS.md: no
   new JS hosts); this is the executable state machine an
   owner-line rusty_v8-equivalent isolate must reproduce:
   process-wide init-once, flags verbatim, isolate/context
   lifecycle, pending frontier, microtask checkpoints,
   termination, panic supervision, result capture order.

   ococ reuse (copy-style, no ocaml_opencode_lib link):
   Codex_code_mode_v8 globals/timers/module surfaces and
   Codex_image_resize_v8_conversion_body value model are
   reused unchanged; ococ codemode JS host shapes are not
   reused.  All 1:1 copied first, masking later. *)

module Host = Codex_code_mode_v8

(* ---- v8_init.rs: process-wide initialization ---- *)

type jit_mode = Jit_enabled | Jit_disabled

let jit_mode_description = function
  | Jit_enabled -> "enabled"
  | Jit_disabled -> "disabled"

(* Default is Enabled; code mode initializes with JIT
   enabled when initialize_v8 was never called. *)
let default_jit_mode = Jit_enabled

(* Flags set before platform init, verbatim.  The pinned
   V8 can inline Array.prototype.sort with incompatible
   element kinds; TurboFan/Maglev/Turbolev paths are
   disabled until the upstream mixed-element-sort fix. *)
let sort_workaround_flags =
  "--no-maglev --no-turbolev --no-turbo-inline-array-builtins"

let jitless_flag = "--jitless"
let icu_data_version = 78

type init_step =
  | Set_icu_common_data
  | Set_sort_workaround_flags
  | Set_jitless_flag
  | New_default_platform
  | Initialize_platform
  | Initialize_v8

(* new_default_platform(0, false): zero background
   threads requested, idle tasks not pumped by platform. *)
let platform_thread_pool_size = 0
let platform_idle_task_support = false

let init_steps = function
  | Jit_enabled ->
      [
        Set_icu_common_data;
        Set_sort_workaround_flags;
        New_default_platform;
        Initialize_platform;
        Initialize_v8;
      ]
  | Jit_disabled ->
      [
        Set_icu_common_data;
        Set_sort_workaround_flags;
        Set_jitless_flag;
        New_default_platform;
        Initialize_platform;
        Initialize_v8;
      ]

let icu_init_error code =
  Printf.sprintf "failed to initialize ICU data: %d" code

(* OnceLock<Result<..>>: the first call decides; a later
   call with the same mode is Ok, a different mode errors
   naming the installed mode, and a failed first init
   replays the same error text forever.  ensure_v8_
   initialized differs: it accepts whichever mode won. *)
type init_state =
  | Init_uninitialized
  | Init_ready of jit_mode
  | Init_failed of string

let initialize_v8 state requested =
  match state with
  | Init_uninitialized -> (Init_ready requested, Ok ())
  | Init_ready installed when installed = requested -> (state, Ok ())
  | Init_ready installed ->
      ( state,
        Error
          (Printf.sprintf "V8 was already initialized with JIT %s"
             (jit_mode_description installed)) )
  | Init_failed error_text -> (state, Error error_text)

let ensure_v8_initialized state =
  match state with
  | Init_uninitialized -> (Init_ready Jit_enabled, Ok ())
  | Init_ready _ -> (state, Ok ())
  | Init_failed error_text -> (state, Error error_text)

(* Linked V8 must have the sandbox enabled
   (v8__V8__IsSandboxEnabled); the upstream test asserts
   it with this wording. *)
let sandbox_enabled_assertion =
  "code mode must link against sandbox-enabled V8"

(* ---- runtime/mod.rs: spawn_runtime ---- *)

type runtime_command =
  | Tool_response of { id : string }
  | Tool_error of { id : string; error_text : string }
  | Timeout_fired of { id : int }
  | Observe_pending_frontier
  | Terminate_command

type runtime_control_command =
  | Control_continue
  | Control_resume
  | Control_terminate

type runtime_event =
  | Event_started
  | Event_pending
  | Event_content_item
  | Event_yield_requested
  | Event_tool_call of { id : string; name : string }
  | Event_notify of { call_id : string; text : string }
  | Event_result of { error_text : string option }
  | Event_thread_panicked

type pending_mode = Pending_continue_test_only | Pause_until_resumed

(* spawn order: ensure_v8_initialized first (error
   propagates before any thread), channels created,
   supervised thread spawned entering the caller's tokio
   runtime, then the caller blocks on the isolate-handle
   sync_channel(1); a dropped sender is the verbatim
   init failure. *)
let isolate_handle_channel_capacity = 1
let runtime_init_failure = "failed to initialize code mode runtime"
let runtime_panic_reason = "code-mode V8 runtime thread panicked"

type spawn_step =
  | Ensure_v8_initialized
  | Create_command_channels
  | Spawn_supervised_thread
  | Enter_tokio_runtime
  | Receive_isolate_handle

let spawn_steps =
  [
    Ensure_v8_initialized;
    Create_command_channels;
    Spawn_supervised_thread;
    Enter_tokio_runtime;
    Receive_isolate_handle;
  ]

(* Supervision: catch_unwind around the whole runtime;
   on panic the optional task-failure handler receives
   the verbatim reason and ThreadPanicked is sent on the
   event channel (send failure ignored).  A panic before
   initialization is reported the same way. *)
type panic_outcome = {
  notify_failure_handler : bool;
  send_thread_panicked : bool;
}

let panic_outcome ~handler_present =
  {
    notify_failure_handler = handler_present;
    send_thread_panicked = true;
  }

(* ---- run_runtime: isolate lifecycle ---- *)

type isolate_step =
  | Create_isolate_default_params
  | Send_thread_safe_handle
  | Set_dynamic_import_callback
  | Enter_handle_scope
  | Create_context_default
  | Enter_context_scope
  | Install_runtime_state_slot
  | Install_globals
  | Send_started_event
  | Evaluate_main_module
  | Check_completion_state
  | Enter_command_loop

(* The handle is sent before any JS runs; if the receiver
   is gone the thread returns silently.  Started is sent
   after globals install and before evaluation, so a
   Started event never proves user code ran.  A globals
   failure sends Result with empty stored writes; an
   evaluation failure sends the scope result (writes
   captured, exit suppression applied). *)
let isolate_steps =
  [
    Create_isolate_default_params;
    Send_thread_safe_handle;
    Set_dynamic_import_callback;
    Enter_handle_scope;
    Create_context_default;
    Enter_context_scope;
    Install_runtime_state_slot;
    Install_globals;
    Send_started_event;
    Evaluate_main_module;
    Check_completion_state;
    Enter_command_loop;
  ]

(* RuntimeState initial counters: tool-call ids and
   timeout ids both start at 1. *)
let first_tool_call_id = 1
let first_timeout_id = 1

type runtime_state = {
  mutable next_tool_call_id : int;
  mutable next_timeout_id : int;
  mutable pending_tool_call_ids : string list;
  mutable pending_timeout_ids : int list;
  mutable stored_value_write_keys : string list;
  mutable exit_requested : bool;
}

let runtime_state_new () =
  {
    next_tool_call_id = first_tool_call_id;
    next_timeout_id = first_timeout_id;
    pending_tool_call_ids = [];
    pending_timeout_ids = [];
    stored_value_write_keys = [];
    exit_requested = false;
  }

let allocate_tool_call_id state =
  let id = state.next_tool_call_id in
  state.next_tool_call_id <- id + 1;
  id

let allocate_timeout_id state =
  let id = state.next_timeout_id in
  state.next_timeout_id <- id + 1;
  id

(* ---- completion + command loop ---- *)

type completion_state =
  | Completion_pending
  | Completion_completed of string option

type promise_state = Promise_pending | Promise_fulfilled
  | Promise_rejected

(* After every handled command: perform_microtask_
   checkpoint, then completion check, then a settled
   pending promise is dropped (set to None) so later
   commands cannot resurrect it.  Terminate breaks the
   loop with no Result event from the loop itself. *)
type loop_step =
  | Handle_command
  | Microtask_checkpoint
  | Completion_check
  | Drop_settled_promise

let loop_steps =
  [
    Handle_command;
    Microtask_checkpoint;
    Completion_check;
    Drop_settled_promise;
  ]

let drop_settled_promise = function
  | Promise_pending -> false
  | Promise_fulfilled | Promise_rejected -> true

(* A resolve/reject/timer error inside the loop sends
   the scope result and returns immediately; it does not
   continue to the microtask checkpoint. *)
type command_outcome =
  | Command_continue_loop
  | Command_send_result_and_return of string
  | Command_break_loop

let command_outcome command ~handler_error =
  match (command, handler_error) with
  | Terminate_command, _ -> Command_break_loop
  | _, Some error_text -> Command_send_result_and_return error_text
  | _, None -> Command_continue_loop

(* next_runtime_command: try_recv first (a queued command
   wins without a Pending event); disconnected ends the
   loop.  Empty sends Pending, then: Continue (test
   only) blocks on the command channel; PauseUntilResumed
   blocks on control -- Continue then blocks on command,
   Resume loops back to try_recv (re-sending Pending if
   still empty), Terminate synthesizes Terminate.  A
   closed control channel ends the loop. *)
type frontier_decision =
  | Frontier_command_ready
  | Frontier_disconnected
  | Frontier_send_pending_then_block_command
  | Frontier_send_pending_then_block_control
  | Frontier_resume_recheck
  | Frontier_synthesize_terminate

let frontier_decision mode ~queued ~disconnected =
  if queued then Frontier_command_ready
  else if disconnected then Frontier_disconnected
  else
    match mode with
    | Pending_continue_test_only ->
        Frontier_send_pending_then_block_command
    | Pause_until_resumed -> Frontier_send_pending_then_block_control

let control_decision = function
  | Control_continue -> Frontier_send_pending_then_block_command
  | Control_resume -> Frontier_resume_recheck
  | Control_terminate -> Frontier_synthesize_terminate

(* ObservePendingFrontier is a no-op handler: its only
   effect is the checkpoint + completion check that
   follows every command. *)
let observe_frontier_is_noop = true

(* ---- result capture order ---- *)

(* send_scope_result captures stored writes only after
   every call into the exiting isolate returned (error
   rendering can run JS getters, including exit());
   error_text is dropped when exit was requested.  A
   missing state slot yields empty writes and keeps the
   error. *)
let scope_result ~state_present ~exit_requested ~error_text =
  let writes = if state_present then `Captured_writes else `Empty in
  let error_text =
    if state_present && exit_requested then None else error_text
  in
  (writes, error_text)

(* Termination: IsolateHandle::terminate_execution from
   another thread interrupts running JS, including JS
   re-entered through a getter during JSON fallback;
   the TryCatch must preserve termination, and the
   Result error_text is present (execution terminated
   wording in Host). *)
let termination_error_text = Host.execution_terminated_error
let termination_preserved_through_try_catch = true

(* Timers release their tasks when cleared or when the
   cell finishes: a cleared 1h timer and a post-completion
   1h timer leave zero alive tasks. *)
let timer_release_on_clear = true
let timer_release_on_cell_finish = true

(* ---- value.rs conversion precision ---- *)

(* serialize_output_text: undefined/null/boolean/number/
   bigint/string render via ToString lossy directly;
   other values try JSON.stringify, falling back to
   ToString under a TryCatch. *)
type js_value_kind =
  | Js_undefined
  | Js_null
  | Js_boolean
  | Js_number
  | Js_bigint
  | Js_string
  | Js_symbol
  | Js_object
  | Js_function

type serialize_path =
  | Serialize_to_string_lossy
  | Serialize_json_then_fallback

let serialize_path = function
  | Js_undefined | Js_null | Js_boolean | Js_number | Js_bigint
  | Js_string ->
      Serialize_to_string_lossy
  | Js_symbol | Js_object | Js_function ->
      Serialize_json_then_fallback

(* Number precision: JS numbers are f64; integer-valued
   rendering drops the fraction, -0 renders "0", NaN and
   infinities render their JS names, and bigint renders
   exact decimal digits (no n suffix in ToString). *)
let js_number_to_string value =
  if Float.is_nan value then "NaN"
  else if value = Float.infinity then "Infinity"
  else if value = Float.neg_infinity then "-Infinity"
  else if value = 0.0 then "0"
  else if Float.is_integer value && Float.abs value < 1e21 then
    Printf.sprintf "%.0f" value
  else
    let rendered = Printf.sprintf "%.17g" value in
    rendered

(* Lossy string conversion replaces unpaired surrogates
   with U+FFFD; valid surrogate pairs decode.  Modeled
   over UTF-16 code units. *)
let utf16_lossy units =
  let buf = Buffer.create (List.length units * 3) in
  let rec go = function
    | [] -> ()
    | high :: low :: rest
      when high >= 0xD800 && high <= 0xDBFF && low >= 0xDC00
           && low <= 0xDFFF ->
        let cp =
          0x10000 + ((high - 0xD800) lsl 10) + (low - 0xDC00)
        in
        Buffer.add_utf_8_uchar buf (Uchar.of_int cp);
        go rest
    | unit :: rest ->
        if unit >= 0xD800 && unit <= 0xDFFF then
          Buffer.add_utf_8_uchar buf Uchar.rep
        else Buffer.add_utf_8_uchar buf (Uchar.of_int unit);
        go rest
  in
  go units;
  Buffer.contents buf

(* content/image/audio helper wordings verbatim. *)
let content_helper_expects = "content expects one MCP ContentBlock"

let image_helper_expects =
  "image expects a non-empty image URL string, an object with \
   image_url and optional detail, or a raw MCP image block"

let audio_helper_expects =
  "audio expects a non-empty audio URL string, an object with \
   audio_url, or a raw MCP audio block"

let remote_image_url_error =
  "Tool call failed: remote image URLs are not supported in tool \
   outputs. Pass a base64 data URI instead"

let invalid_image_url_error =
  "Tool call failed: invalid image output. Pass a base64 data URI \
   instead"

let invalid_audio_url_error =
  "Tool call failed: invalid audio output. Pass a base64 data URI \
   instead"

let encrypted_content_error = "content cannot emit encrypted MCP text"

let image_detail_error =
  "image detail must be one of: auto, low, high, original"

let image_detail_type_error =
  "image detail must be a string when provided"

let image_helper_keys_error = "failed to allocate image helper keys"

(* Image scheme gate order: empty URL -> expects; no
   colon -> invalid; http/https (case-insensitive) ->
   remote; non-data -> invalid.  Detail is lowercased
   ASCII before enum parse; explicit detail beats MCP
   detail beats the default. *)
type image_url_decision =
  | Image_url_ok
  | Image_url_expects
  | Image_url_remote
  | Image_url_invalid

let image_url_decision url =
  if url = "" then Image_url_expects
  else
    match String.index_opt url ':' with
    | None -> Image_url_invalid
    | Some i ->
        let scheme =
          String.lowercase_ascii (String.sub url 0 i)
        in
        if scheme = "http" || scheme = "https" then Image_url_remote
        else if scheme = "data" then Image_url_ok
        else Image_url_invalid

(* MCP media block: type must match (verbatim wording),
   data must be a non-empty string, mimeType is preferred
   over the mime_type alias, and an empty/non-string
   mimeType is treated as absent (removed). *)
let mcp_block_type_error ~expected ~actual =
  Printf.sprintf "%s only accepts MCP %s blocks, got \"%s\"" expected
    expected actual

let mcp_block_data_error expected =
  Printf.sprintf "%s expected MCP %s data" expected expected

(* Registered precision gaps: exact f64 shortest
   rendering beyond the integer/exponent classes above
   (V8 double-conversion), JSON.stringify key order for
   integer-like keys, and stack-trace text shapes are
   isolate surfaces; byte-verify entries registered. *)
let registered_precision_gaps =
  [
    "v8 double-conversion shortest rendering edge classes";
    "json stringify integer-like key ordering";
    "v8 stack trace text shapes";
    "icu 78 collation/locale data identity";
  ]
