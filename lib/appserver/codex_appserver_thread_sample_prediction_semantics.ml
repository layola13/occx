(* Thread sample / composer prediction / luna-reserve decision core
   (completeness deepening round 36; appserver round35 dispatch).

   Semantic 1:1 transcription of the decision core behind the
   blocked census entries in
   app-server/tests/suite/v2/thread_sample.rs (29 blocked),
   thread_sample_daybreak.rs (12 blocked) and luna_reserve.rs
   (9 blocked).  Upstream sources: app-server/src/thread_sample.rs
   (generate_sample / SampleTask::run / collect_response),
   app-server-protocol v2/thread_sample.rs + v2/account.rs,
   core session/turn_context/continuation_cyber_access_program.rs,
   account_processor rate-limit read and backend-client
   rate_limit_resets.  Live fork/model/MCP/websocket/backend
   execution stays behind these decisions; nothing here claims a
   live sample ran.  ococ overlap (JSON framing) registered only,
   not substituted. *)

let transcribed_modules =
  [
    "app-server/src/thread_sample.rs";
    "app-server-protocol/src/protocol/v2/thread_sample.rs";
    "app-server/tests/suite/v2/thread_sample.rs";
    "app-server/tests/suite/v2/thread_sample_daybreak.rs";
    "app-server/tests/suite/v2/luna_reserve.rs";
    "core/src/session/turn_context/continuation_cyber_access_program.rs";
    "app-server/src/request_processors/account_processor.rs (rate limits)";
    "backend-client/src/client/rate_limit_resets.rs";
  ]

(* ---- constants (thread_sample.rs verbatim) ---- *)

let sample_timeout_secs = 30
let max_output_bytes = 64 * 1024
let delta_channel_buffer = 16

(* THREAD_SNAPSHOT_NOTE: leading newline, curly apostrophe. *)
let thread_snapshot_note =
  "\nThis snapshot is a copy of the source thread\xe2\x80\x99s history \
   taken while its turn was still running. Making the copy did not \
   stop the source turn. A tool call that was pending at capture may \
   appear as \"aborted\" in this copy.\n"

(* Rendered developer note in the child input: the additional-context
   wrapper around the note, immediately before the sample prompt. *)
let snapshot_note_rendered =
  "<thread_snapshot>" ^ thread_snapshot_note ^ "</thread_snapshot>"

(* ---- params wire shape (v2/thread_sample.rs) ---- *)

type sample_params = {
  thread_id : string;
  expected_turn_id : string;
  allow_in_progress_turn : bool;
  prompt : string;
  stream : bool;
  model : string option;
  effort : string option;
  thread_source : string option;
  turn_trigger : string option;
  disable_mcp : bool;
  interrupt_on_cancel : bool option;
}

let default_params =
  {
    thread_id = "";
    expected_turn_id = "";
    allow_in_progress_turn = false;
    prompt = "";
    stream = false;
    model = None;
    effort = None;
    thread_source = None;
    turn_trigger = None;
    disable_mcp = false;
    interrupt_on_cancel = None;
  }

(* allowInProgressTurn / stream / disableMcp are skip_serializing_if
   false; model/effort/threadSource/turnTrigger/
   responsesapiClientMetadata/interruptOnCancel are nullable. *)
let params_serialized_keys p =
  [ "threadId"; "expectedTurnId" ]
  @ (if p.allow_in_progress_turn then [ "allowInProgressTurn" ] else [])
  @ [ "prompt" ]
  @ (if p.stream then [ "stream" ] else [])
  @ [ "model"; "effort"; "threadSource"; "turnTrigger";
      "responsesapiClientMetadata" ]
  @ (if p.disable_mcp then [ "disableMcp" ] else [])
  @ [ "interruptOnCancel" ]

(* ---- admission + source guards, in upstream order ---- *)

type guard_error = Invalid_request of string | Internal of string

let guard_error_code = function
  | Invalid_request _ -> -32600
  | Internal _ -> -32603

let guard_error_message = function
  | Invalid_request m | Internal m -> m

(* generate_sample: checked before the task is spawned. *)
let admission_guard ~expected_turn_id ~prompt =
  if String.trim expected_turn_id = "" || String.trim prompt = "" then
    Some
      (Invalid_request
         "thread/sample requires a nonblank expectedTurnId and prompt")
  else None

type source_state = {
  loaded : bool;
  running : bool;
  ephemeral : bool;
  non_root_agent : bool;
  has_rollout : bool;
}

(* Run order: idle (unless allow_in_progress) before persistent-root.
   An unloaded source never reaches run (processor lookup wording
   "thread/sample requires a loaded source"); a fresh thread with no
   rollout fails history load; ephemeral/non-root is rejected here. *)
let source_guard ~allow_in_progress_turn source =
  if not source.loaded then
    Some (Invalid_request "thread/sample requires a loaded source")
  else if (not allow_in_progress_turn) && source.running then
    Some (Invalid_request "sample source must be idle")
  else if source.ephemeral || source.non_root_agent then
    Some
      (Invalid_request "sample source must be a persistent root thread")
  else if not source.has_rollout then
    Some (Invalid_request "sample source has no rollout history")
  else None

type history_mode = Legacy | Paginated

(* Latest-turn resolution: legacy scans rebuilt API turns, paginated
   lists one stored turn (page_size 1, desc, items not loaded); both
   require the latest turn id to equal expected_turn_id.  A finished
   latest turn (completed/failed/interrupted) is admitted with or
   without allow_in_progress; an in-progress latest turn only with
   it.  Returns Ok source_in_progress. *)
let latest_turn_admission ~allow_in_progress_turn ~latest_turn_id
    ~latest_in_progress ~expected_turn_id =
  if latest_turn_id <> Some expected_turn_id then
    Error
      (Invalid_request
         (if allow_in_progress_turn then
            "sample source turn must be the latest turn"
          else "sample source turn must be the latest finished turn"))
  else if latest_in_progress && not allow_in_progress_turn then
    Error
      (Invalid_request "sample source turn must be the latest finished turn")
  else Ok latest_in_progress

(* Post-cleanup: only the non-in-progress path rechecks the parent
   history version; an in-progress sample legitimately races it. *)
let source_changed_guard ~allow_in_progress_turn ~revision_before
    ~revision_after =
  if (not allow_in_progress_turn) && revision_before <> revision_after
  then Some (Invalid_request "sample source changed")
  else None

(* ---- fork options derived from params + parent snapshot ---- *)

type fork_plan = {
  ephemeral : bool;
  agent_interrupt_message_enabled : bool;
  reasoning_effort_override_enabled : bool;
  interrupt_on_cancel : bool option;
  auto_compaction_disabled : bool;
  mcp_servers_disabled : bool;
  sample_thread_marker : bool;
  session_source : string;
  thread_source : string;
  model : string;
  effort : string option;
  snapshot_note_injected : bool;
}

(* Model precedence: params.model, then fork config model, then the
   parent snapshot model.  The catalog is the parent's: a later
   default-provider switch does not re-resolve the sample model, so
   supports_reasoning_effort_updates is read from the parent catalog
   entry.  Effort is kept only when the model supports
   cache-preserving updates AND the provider is OpenAI; otherwise it
   is dropped and the inherited baseline stands (no
   configuration_update item). *)
let resolve_model ~param_model ~config_model ~snapshot_model =
  match param_model with
  | Some m -> m
  | None -> ( match config_model with Some m -> m | None -> snapshot_model)

let resolve_effort ~param_effort ~supports_effort_updates ~provider_openai =
  match param_effort with
  | Some _ when supports_effort_updates && provider_openai -> param_effort
  | _ -> None

(* McpServersDisabled is inserted only when disable_mcp is requested
   AND the model uses Responses Lite AND the inherited history
   already carries an AdditionalTools item (incremental tools).
   Without incremental tools the tools list is retained as-is; in
   every case the sample capture intercepts before any MCP tool
   executes, so the parent's tool list is never rewritten and no
   "no longer available" notice is appended. *)
let mcp_disable_effective ~disable_mcp ~responses_lite
    ~history_has_additional_tools =
  disable_mcp && responses_lite && history_has_additional_tools

let fork_plan (p : sample_params) ~config_model ~snapshot_model
    ~supports_effort_updates ~provider_openai ~responses_lite
    ~history_has_additional_tools ~source_in_progress =
  {
    ephemeral = true;
    (* Mid-turn copies get the snapshot note instead of the default
       interrupt message. *)
    agent_interrupt_message_enabled = not p.allow_in_progress_turn;
    reasoning_effort_override_enabled = true;
    interrupt_on_cancel = p.interrupt_on_cancel;
    auto_compaction_disabled = true;
    mcp_servers_disabled =
      mcp_disable_effective ~disable_mcp:p.disable_mcp ~responses_lite
        ~history_has_additional_tools;
    sample_thread_marker = true;
    session_source = "thread_sample";
    thread_source =
      (match p.thread_source with
       | Some s -> s
       | None -> "thread_sample");
    model =
      resolve_model ~param_model:p.model ~config_model ~snapshot_model;
    effort =
      resolve_effort ~param_effort:p.effort ~supports_effort_updates
        ~provider_openai;
    snapshot_note_injected = source_in_progress;
  }

(* ---- model / effort locality ---- *)

(* A model override announces itself to the sample only; inheriting
   the parent model announces nothing (no <model_instructions>, no
   <model_switch>), and the parent's next turn keeps its own model.
   The override never mutates the source thread. *)
let model_announcement ~param_model =
  match param_model with
  | None -> None
  | Some m ->
      Some
        (Printf.sprintf
           "<model_instructions>\nThe current model is %s.\n\
            </model_instructions>"
           m)

let model_sequence ~parent_model ~param_model =
  [ parent_model;
    (match param_model with Some m -> m | None -> parent_model);
    parent_model; parent_model ]

(* Reasoning-effort baseline: with ReasoningEffortOverride enabled
   the request effort stays pinned at the parent's initial effort;
   without it the parent's selected effort stands.  The sample's
   requested effort rides as a trailing configuration_update item
   (when supported), so sample, prediction fork and parent follow-up
   requests compare equal after stripping ids/client_metadata/
   create_time/turn_id. *)
let request_effort_baseline ~overrides_enabled ~initial_effort
    ~selected_effort =
  if overrides_enabled then initial_effort else selected_effort

let trailing_configuration_update ~resolved_effort =
  match resolved_effort with
  | None -> None
  | Some effort ->
      Some
        (Printf.sprintf
           "{\"type\":\"configuration_update\",\"reasoning\":{\"effort\":%S}}"
           effort)

(* Turn metadata stamped on the sample request: thread_source and
   turn_trigger come from params (defaults thread_sample / absent);
   client-supplied responsesapi metadata enriches but cannot spoof
   turn_trigger; the parent's own follow-up carries none of the
   sample's generation_trigger. *)
let sample_turn_metadata (p : sample_params) ~client_metadata =
  let base =
    [ ("thread_source",
       match p.thread_source with Some s -> s | None -> "thread_sample") ]
    @ (match p.turn_trigger with
       | Some t -> [ ("turn_trigger", t) ]
       | None -> [])
  in
  base
  @ List.filter
      (fun (k, _) -> k <> "turn_trigger" && k <> "thread_source")
      client_metadata

(* ---- inherited context invariants ---- *)

type inherited_context = {
  snapshot_markers : int;
  aborted_markers : int;
  service_tier : string option;
  has_parent_dynamic_tool : bool;
  has_request_permissions_tool : bool;
  compaction_encrypted_content : string option;
  source_rollout_unchanged : bool;
  thread_started_notified : bool;
  loaded_threads : string list;
}

(* Finished-source sample: no snapshot note; the only aborted marker
   is the parent's real interruption; compaction payload, service
   tier and tool surface are inherited verbatim; the source rollout
   file is byte-identical afterwards, no thread/started fires, and
   the ephemeral child never appears in thread/loaded/list. *)
let finished_source_context ~parent_status ~parent_id ~service_tier
    ~compaction_encrypted_content =
  {
    snapshot_markers = 0;
    aborted_markers = (if parent_status = "interrupted" then 1 else 0);
    service_tier;
    has_parent_dynamic_tool = true;
    has_request_permissions_tool = true;
    compaction_encrypted_content;
    source_rollout_unchanged = true;
    thread_started_notified = false;
    loaded_threads = [ parent_id ];
  }

(* In-progress capture: exactly one snapshot note (developer role)
   immediately before the user prompt, no turn_aborted marker; a
   pending tool call is paired with an "aborted" output in the child
   while the parent later receives the real result; a mid-turn
   compaction summary is inherited and, with no pending call, no
   call_id items appear at all. *)
type captured_item =
  | History_item of string
  | Function_call of string * string (* call_id, name *)
  | Function_call_output of string * string (* call_id, output *)
  | Snapshot_note
  | Sample_prompt of string

let capture_in_progress ~history ~pending_call ~prompt =
  let pending =
    match pending_call with
    | None -> []
    | Some (call_id, name) ->
        [ Function_call (call_id, name);
          Function_call_output (call_id, "aborted") ]
  in
  List.map (fun h -> History_item h) history
  @ pending @ [ Snapshot_note; Sample_prompt prompt ]

let marker_counts items =
  let count pred = List.length (List.filter pred items) in
  ( count (function Snapshot_note -> true | _ -> false),
    count
      (function
        | History_item h -> h = "<turn_aborted>"
        | _ -> false) )

(* Stop hooks are inherited config but the SampleThread marker skips
   them for the child: the parent's stop hook ran once, the sample
   adds no further run and cannot be blocked into another turn. *)
let stop_hook_runs ~parent_runs ~is_sample_child =
  if is_sample_child then parent_runs else parent_runs + 1

(* ---- collect_response state machine ---- *)

type response_event =
  | Item_added_message of {
      role : string;
      phase : string option;
      text : string;
    }
  | Item_added_tool of string (* function/custom/local-shell/tool-search *)
  | Item_done_message of {
      role : string;
      phase : string option;
      parts : (bool * string) list; (* is_output_text, text *)
    }
  | Item_done_reasoning
  | Item_done_other
  | Text_delta of string
  | Completed of {
      response_id : string;
      usage : (int * int * int) option;
        (* input, cached_input, output *)
    }
  | Stream_error of string

type sample_response = {
  source_turn_id : string;
  response_id : string;
  text : string option;
  input_tokens : int option;
  cached_input_tokens : int option;
  output_tokens : int option;
}

(* Mirrors collect_response: commentary and reasoning never reach
   the text or the delta stream; any tool item (added or done) or
   non-output-text content flips text_only off so the final text is
   null even when partial assistant text arrived (that partial text
   is still streamed provisionally when stream=true); blank text is
   null; usage is carried through even for tool-call responses and
   is all-None when the provider omits it; output/streamed bytes
   over 64 KiB error; a stream error after a tool call is surfaced,
   never hidden behind a null-text success. *)
let collect_response ~stream events =
  let text = Buffer.create 64 in
  let text_only = ref true in
  let streamed_item = ref None in
  let streamed_bytes = ref 0 in
  let deltas = ref [] in
  let emit delta =
    if stream && delta <> "" then begin
      streamed_bytes := !streamed_bytes + String.length delta;
      if !streamed_bytes > max_output_bytes then
        raise (Failure "sample output exceeds limit");
      (match !streamed_item with
       | Some buf -> Buffer.add_string buf delta
       | None -> ());
      deltas := delta :: !deltas
    end
  in
  let rec loop = function
    | [] -> Error (Internal "sample stream ended before completion")
    | Stream_error e :: _ ->
        Error (Internal (Printf.sprintf "sample failed: %s" e))
    | Completed { response_id; usage } :: _ ->
        let body = Buffer.contents text in
        Ok
          ( {
              source_turn_id = "";
              response_id;
              text =
                (if !text_only && String.trim body <> "" then Some body
                 else None);
              input_tokens = Option.map (fun (i, _, _) -> i) usage;
              cached_input_tokens =
                Option.map (fun (_, c, _) -> c) usage;
              output_tokens = Option.map (fun (_, _, o) -> o) usage;
            },
            List.rev !deltas )
    | Item_added_message { role; phase; text = initial } :: rest ->
        streamed_item := None;
        if stream && !text_only && role = "assistant"
           && phase <> Some "commentary"
        then begin
          streamed_item := Some (Buffer.create 64);
          emit initial
        end;
        loop rest
    | Item_added_tool _ :: rest ->
        streamed_item := None;
        text_only := false;
        loop rest
    | Text_delta part :: rest ->
        if Option.is_some !streamed_item then emit part;
        loop rest
    | Item_done_message { phase = Some "commentary"; _ } :: rest ->
        streamed_item := None;
        loop rest
    | Item_done_message { role = "assistant"; parts; _ } :: rest ->
        let prefix =
          match !streamed_item with
          | Some buf -> Buffer.contents buf
          | None -> ""
        in
        streamed_item := None;
        let start = Buffer.length text in
        List.iter
          (fun (is_output_text, part) ->
            if is_output_text then begin
              if Buffer.length text + String.length part
                 > max_output_bytes
              then raise (Failure "sample output exceeds limit");
              Buffer.add_string text part
            end
            else text_only := false)
          parts;
        if !text_only && stream then begin
          let body = Buffer.contents text in
          let tail =
            String.sub body start (String.length body - start)
          in
          let plen = String.length prefix in
          if String.length tail >= plen
             && String.sub tail 0 plen = prefix
          then
            emit
              (String.sub tail plen (String.length tail - plen))
        end;
        loop rest
    | Item_done_message _ :: rest ->
        streamed_item := None;
        loop rest
    | Item_done_reasoning :: rest ->
        streamed_item := None;
        loop rest
    | Item_done_other :: rest ->
        streamed_item := None;
        text_only := false;
        loop rest
  in
  try loop events
  with Failure msg -> Error (Internal msg)

(* ---- task event loop / stop decisions ---- *)

type task_event =
  | Capture_result
  | Turn_complete of string option (* error message *)
  | Turn_aborted
  | Shutdown_complete
  | Interaction_request of string
  | Other_event

let interaction_requests =
  [ "ExecApprovalRequest"; "ApplyPatchApprovalRequest";
    "RequestPermissions"; "RequestUserInput"; "DynamicToolCallRequest";
    "ElicitationRequest" ]

(* Biased select: capture result wins over thread events; a turn
   that completes without capture, aborts, shuts down, or asks for
   client interaction fails the sample with verbatim wording. *)
let task_event_decision = function
  | Capture_result -> `Deliver
  | Turn_complete (Some message) -> `Fail (Internal message)
  | Turn_complete None ->
      `Fail (Internal "sample completed without a response")
  | Turn_aborted | Shutdown_complete ->
      `Fail (Internal "sample turn stopped")
  | Interaction_request _ ->
      `Fail (Internal "sample turn requires client interaction")
  | Other_event -> `Continue

let admission_decision ~started =
  if started then None else Some (Internal "sample turn was not admitted")

(* Cancel/timeout are biased over the sample itself; the parent
   stays responsive throughout (the child is a separate fork) and
   is reclaimed afterwards either way.  Cancel is idempotent:
   repeating it, or cancelling an unknown request id, still returns
   the empty ThreadSampleCancelResponse. *)
type stop_reason = Timeout | Cancel

let stop_error = function
  | Timeout -> Internal "sample timed out"
  | Cancel -> Internal "sample canceled"

let cancel_response_keys = []
let cancel_is_idempotent = true
let parent_responsive_during_sample = true
let child_reclaimed_after_stop = true

(* Cleanup always runs (shutdown_and_wait, remove_thread_if_matches,
   capture removal); the sample result error wins over a cleanup
   error, and source_turn_id is stamped only on success. *)
let finish_sample ~result ~cleanup_error ~expected_turn_id =
  match result with
  | Error _ as e -> e
  | Ok response -> (
      match cleanup_error with
      | Some message -> Error (Internal message)
      | None -> Ok { response with source_turn_id = expected_turn_id })

(* Only Generation requests on a registered sample child are
   intercepted; compaction/other kinds and unregistered threads
   pass through.  Completion parks the interceptor (pending) so
   stop hooks/EOF recovery cannot fire before owner cleanup. *)
let intercept_decision ~kind ~registered =
  kind = "Generation" && registered

(* ---- daybreak / composer-prediction program omission ---- *)

type cyber_program = Daybreak_red | Daybreak_blue | Standard

let program_wire = function
  | Daybreak_red -> "daybreak_red"
  | Daybreak_blue -> "daybreak_blue"
  | Standard -> "standard"

(* Source-turn selections in test order, with wire names. *)
let program_selections =
  [ (Some Daybreak_red, Some "daybreak_red");
    (Some Daybreak_blue, Some "daybreak_blue");
    (None, None);
    (Some Standard, Some "standard") ]

(* The source turn carries its selected program; the prediction
   sample never does: access_programs is omitted on every sample
   request (completed or in-progress source, legacy or paginated,
   HTTP or websocket frames including prewarm generate=false),
   whether or not the composer markers (turnTrigger/threadSource/
   prediction_source metadata) are present, and after a cold resume.
   A prediction on a different model, or after model discovery
   changes post-startup, still succeeds with the requested or
   inherited model. *)
let source_access_program selection =
  Option.map (fun p -> ("cyber", program_wire p)) selection

let sample_access_program _selection = None

let prediction_model ~param_model ~parent_model =
  match param_model with Some m -> m | None -> parent_model

(* Enrollment: with daybreak_program_propagation enabled the thread
   reports daybreakProgramPropagationEnrolled=true even when the
   start params say false, and a cold resume keeps it true.
   Recording a prediction source additionally requires a root
   session and a request-auth owner; a selection that no longer
   matches the turn's program, or an invalid saved resolution,
   clears the recorded source.  A model switch invalidates a
   recorded selection for that turn only. *)
let daybreak_enrolled ~feature_enabled ~param_enrolled:_ = feature_enabled

let record_prediction_source ~non_root_agent ~feature_enabled
    ~selection_matches_turn ~saved_resolution_valid =
  if non_root_agent || not feature_enabled then `Not_recorded
  else if (not selection_matches_turn) || not saved_resolution_valid
  then `Cleared
  else `Recorded

let invalidate_for_model_switch ~recorded_turn_id ~switch_turn_id
    ~has_selection =
  recorded_turn_id = switch_turn_id && has_selection

(* ---- luna reserve usage capability ---- *)

type auth_kind = Chatgpt | Fedramp | Personal_access_token | Other_auth

(* account/rateLimits/read params default: omitted, null and {}
   all mean supportsLunaReserve=false, excludeResetCreditDetails=
   false. *)
let luna_params_of_shape = function
  | `Omitted | `Null | `Empty_object -> (false, false)
  | `Object (supports, exclude) -> (supports, exclude)

(* The x-openai-codex-luna-reserve: 1 header is sent on the usage
   request only for an eligible client: capability opted in AND
   ChatGPT auth AND not a FedRAMP account.  Personal-access-token
   and restricted accounts never get it. *)
let luna_header_sent ~supports_luna_reserve ~auth =
  supports_luna_reserve && auth = Chatgpt

let luna_header = ("x-openai-codex-luna-reserve", "1")
let usage_path = "/api/codex/usage"
let reset_credits_path = "/api/codex/rate-limit-reset-credits"

(* Lightweight polling: excludeResetCreditDetails skips the detailed
   reset-credits fetch entirely; the summary keeps available_count
   with credits=None instead of Some []. *)
let reset_credits_summary ~exclude_details ~available_count ~credits =
  ( available_count,
    if exclude_details then None else Some credits )

let detailed_credits_fetched ~exclude_details = not exclude_details
