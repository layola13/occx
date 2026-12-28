(* Completeness deepening round 6 (overall round 5, appserver line):
   behavioral 1:1 transcription of generic-note Partial modules
   request_processors/turn_processor.rs and message_processor.rs
   (openai/codex 52baeae).  Validation order, error wording, gate
   decision tables, dispatch routing and synchronous state machines;
   live core thread, realtime, guardian and transport backends stay
   in COVERAGE.md. *)

module J = Codex_json
module E = Codex_appserver_core_small_module_semantics

let transcribed_modules =
  [
    ("app-server/src/request_processors/turn_processor.rs", 1910);
    ("app-server/src/message_processor.rs", 2238);
  ]

let starts_with prefix s =
  let n = String.length prefix in
  String.length s >= n && String.sub s 0 n = prefix

let contains_substring needle haystack =
  let n = String.length needle and m = String.length haystack in
  let rec go i =
    i + n <= m && (String.sub haystack i n = needle || go (i + 1))
  in
  n = 0 || go 0

(* Unicode scalar count (Rust chars().count()). *)
let char_count s =
  let count = ref 0 in
  String.iter
    (fun c -> if Char.code c land 0xC0 <> 0x80 then incr count)
    s;
  !count

let trim = String.trim

(* ---------- turn_processor.rs: image URL validation ---------- *)

let remote_image_url_error =
  "remote image URLs are not supported; use an inline data URL instead"

(* image_url::is_remote_image_url: scheme before the first colon,
   case-insensitive http/https only. *)
let is_remote_image_url url =
  match String.index_opt url ':' with
  | None -> false
  | Some i ->
      let scheme = String.lowercase_ascii (String.sub url 0 i) in
      scheme = "http" || scheme = "https"

(* A user-input item as the validator sees it: only inline images
   can be remote; local/file references never trip the gate. *)
type user_input_item =
  | Text_input of string
  | Inline_image of string
  | Local_image of string
  | Other_input

let user_input_text_chars = function
  | Text_input text -> char_count text
  | Inline_image _ | Local_image _ | Other_input -> 0

let validate_user_input_image_urls items =
  if
    List.exists
      (function Inline_image url -> is_remote_image_url url | _ -> false)
      items
  then Error (E.invalid_request remote_image_url_error)
  else Ok ()

(* ResponseItem shapes the injected-item validator inspects: message
   content and function/custom tool-call output content items.  Every
   other variant is unconditionally clean. *)
type response_item =
  | Message_item of user_input_item list
  | Function_call_output_item of user_input_item list option
  | Custom_tool_call_output_item of user_input_item list option
  | Other_response_item

let response_item_has_remote_image = function
  | Message_item content ->
      List.exists
        (function Inline_image url -> is_remote_image_url url | _ -> false)
        content
  | Function_call_output_item (Some content)
  | Custom_tool_call_output_item (Some content) ->
      List.exists
        (function Inline_image url -> is_remote_image_url url | _ -> false)
        content
  | Function_call_output_item None | Custom_tool_call_output_item None
  | Other_response_item ->
      false

let validate_response_item_image_urls items =
  if List.exists response_item_has_remote_image items then
    Error (E.invalid_request remote_image_url_error)
  else Ok ()

(* parse_injected_items: decode every item first (first decode error
   wins, indexed), then image-validate in order. *)
let parse_injected_items ~decode values =
  let rec go index acc = function
    | [] -> Ok (List.rev acc)
    | value :: rest -> (
        match decode value with
        | Ok item -> go (index + 1) (item :: acc) rest
        | Error err ->
            Error
              (E.invalid_request
                 (Printf.sprintf
                    "items[%d] is not a valid response item: %s" index err)))
  in
  match go 0 [] values with
  | Error _ as e -> e
  | Ok items -> (
      match
        validate_response_item_image_urls (List.map fst items)
      with
      | Error _ as e -> e
      | Ok () -> Ok items)

(* ---------- turn_processor.rs: input size limit ---------- *)

let max_user_input_text_chars = 1 lsl 20
let input_too_large_error_code = "input_too_large"

let input_too_large_error actual_chars =
  E.jsonrpc_error E.invalid_params_error_code
    (Printf.sprintf "Input exceeds the maximum length of %d characters."
       max_user_input_text_chars)
    (Some
       (J.Object
          [
            ("input_error_code", J.String input_too_large_error_code);
            ("max_chars", J.int max_user_input_text_chars);
            ("actual_chars", J.int actual_chars);
          ]))

let validate_v2_input_limit items =
  let actual =
    List.fold_left (fun a item -> a + user_input_text_chars item) 0 items
  in
  if actual > max_user_input_text_chars then
    Error (input_too_large_error actual)
  else Ok ()

(* ---------- turn_processor.rs: processor shape ---------- *)

(* TurnRequestProcessor fields, in constructor order; the steer
   recency writer is a fresh 1-permit semaphore, not an argument. *)
let turn_processor_fields =
  [
    "thread_manager";
    "thread_store";
    "outgoing";
    "analytics_events_client";
    "config";
    "config_manager";
    "pending_thread_unloads";
    "thread_state_manager";
    "thread_watch_manager";
    "steer_recency_writer";
    "skills_watcher";
    "turn_cost_worker";
  ]

let steer_recency_writer_permits = 1

(* map_additional_context: HashMap -> BTreeMap, so keys come out
   sorted; kind maps 1:1, value/name pass through. *)
type additional_context_entry = {
  value : string;
  kind : string; (* "untrusted" | "application" *)
  name : string option;
}

let map_additional_context entries =
  List.sort (fun (a, _) (b, _) -> String.compare a b) entries

(* ---------- turn_processor.rs: load_thread / workspace kind ---------- *)

let load_thread_error ~parse_error ~found thread_id =
  match parse_error with
  | Some err ->
      Error (E.invalid_request (Printf.sprintf "invalid thread id: %s" err))
  | None ->
      if found then Ok thread_id
      else
        Error
          (E.invalid_request
             (Printf.sprintf "thread not found: %s" thread_id))

(* thread_workspace_kind: staged project assignment is read before
   the saved assignment; any store failure yields None. *)
let thread_workspace_kind ~has_state_db ~staged_project_id ~assigned
    ~store_ok =
  if (not has_state_db) || not store_ok then None
  else
    let _ = staged_project_id in
    Some (if assigned then "project" else "projectless")

(* normalize_collaboration_mode: fill missing developer instructions
   from the builtin preset for the mode, only when non-empty. *)
let normalize_collaboration_mode ~mode ~developer_instructions ~presets =
  match developer_instructions with
  | Some _ as kept -> kept
  | None ->
      List.find_map
        (fun (preset_mode, instructions) ->
          if preset_mode = mode then
            match instructions with
            | Some text when text <> "" -> Some text
            | _ -> None
          else None)
        presets

(* ---------- turn_processor.rs: review target ---------- *)

type review_target =
  | Uncommitted_changes
  | Base_branch of string
  | Commit of string * string option
  | Custom_review of string

(* review_request_from_target: trim, reject empty, drop empty title;
   the user-facing hint is both display text and request hint. *)
let review_request_from_target ~hint target =
  let normalized =
    match target with
    | Uncommitted_changes -> Ok Uncommitted_changes
    | Base_branch branch ->
        let branch = trim branch in
        if branch = "" then
          Error (E.invalid_request "branch must not be empty")
        else Ok (Base_branch branch)
    | Commit (sha, title) ->
        let sha = trim sha in
        if sha = "" then Error (E.invalid_request "sha must not be empty")
        else
          let title =
            Option.map trim title
            |> Option.fold ~none:None ~some:(fun t ->
                   if t = "" then None else Some t)
          in
          Ok (Commit (sha, title))
    | Custom_review instructions ->
        let instructions = trim instructions in
        if instructions = "" then
          Error (E.invalid_request "instructions must not be empty")
        else Ok (Custom_review instructions)
  in
  Result.map (fun target -> (target, hint target)) normalized

(* build_review_turn: synthetic in-progress turn whose single user
   message item reuses the turn id and carries the hint text. *)
let build_review_turn turn_id display_text =
  J.Object
    [
      ("id", J.String turn_id);
      ("clientTurnId", J.Null);
      ("rootTurnId", J.Null);
      ( "items",
        J.Array
          [
            J.Object
              [
                ("type", J.String "userMessage");
                ("id", J.String turn_id);
                ("clientId", J.Null);
                ( "content",
                  J.Array
                    [
                      J.Object
                        [
                          ("type", J.String "text");
                          ("text", J.String display_text);
                          ("textElements", J.Array []);
                        ];
                    ] );
              ];
          ] );
      ("itemsView", J.String "notLoaded");
      ("error", J.Null);
      ("status", J.String "inProgress");
      ("startedAt", J.Null);
      ("completedAt", J.Null);
      ("durationMs", J.Null);
    ]

(* ---------- turn_processor.rs: guardian review ---------- *)

(* Gate order: load, direct-input, model-provider check, listener
   attach (closed connection -> Ok None), then the GuardianV3
   rootEvidence rejection.  usedRootEvidence echoes presence. *)
type guardian_review_gate =
  | Guardian_proceed of string (* "attached" | "transcript" *)
  | Guardian_connection_closed
  | Guardian_rejected of J.t

let guardian_review_gate ~listener_attached ~guardian_v3 ~has_root_evidence
    =
  if not listener_attached then Guardian_connection_closed
  else if guardian_v3 && has_root_evidence then
    Guardian_rejected
      (E.invalid_request
         "Guardian V3 recorded review does not support rootEvidence")
  else Guardian_proceed (if guardian_v3 then "attached" else "transcript")

let guardian_review_error ~is_invalid_request ~message =
  if is_invalid_request then E.invalid_request message
  else
    E.internal_error (Printf.sprintf "Guardian review failed: %s" message)

(* ---------- turn_processor.rs: approved plan / environment attach ---------- *)

(* Order: load, direct-input, markdown char cap, attachmentPath
   absoluteness, then core. *)
let prepare_approved_plan_gate ~markdown ~attachment_path_absolute =
  let actual = char_count markdown in
  if actual > max_user_input_text_chars then
    Error (input_too_large_error actual)
  else if not attachment_path_absolute then
    Error
      (E.invalid_params "`attachmentPath` must be absolute on the app server")
  else Ok ()

let prepare_approved_plan_error ~is_invalid_request ~message =
  if is_invalid_request then E.invalid_request message
  else
    E.internal_error
      (Printf.sprintf "failed to prepare the approved plan: %s" message)

let environment_attach_error ~is_invalid_request ~message =
  if is_invalid_request then E.invalid_request message
  else
    E.internal_error
      (Printf.sprintf "failed to attach environment: %s" message)

let missing_resolved_environment_error =
  E.internal_error "missing resolved environment for attach"

(* ---------- turn_processor.rs: turn settings update ---------- *)

(* Public null effort does not clear: Some effort wraps in Some. *)
let turn_settings_effort effort = Option.map (fun e -> Some e) effort

type turn_settings_outcome =
  | Settings_applied
  | Settings_target_unavailable
  | Settings_rejected of string

let turn_settings_update_result = function
  | Settings_applied -> Ok "applied"
  | Settings_target_unavailable -> Ok "targetUnavailable"
  | Settings_rejected reason -> Error (E.invalid_request reason)

let turn_settings_submit_error message =
  E.internal_error (Printf.sprintf "failed to submit turn settings: %s" message)

let turn_settings_no_reply_error =
  E.internal_error "turn settings operation ended before replying"

(* ---------- turn_processor.rs: turn/start gates ---------- *)

type tool_output = {
  name : string;
  namespace : string option;
  kind : string option; (* "delegation" | "automation" are prompt kinds *)
  output_is_text : bool;
  output_text_chars : int;
  retain : bool;
}

let tool_output_kind_is_prompt = function
  | Some ("delegation" | "automation") -> true
  | _ -> false

(* toolOutput gates run after load/direct-input/provider checks and
   before the size cap; order: combined input, empty name, prompt
   kind with non-string output. *)
let turn_start_tool_output_gate ~input_nonempty tool_output =
  match tool_output with
  | None -> Ok ()
  | Some output ->
      if input_nonempty then
        Error
          (E.invalid_request
             "`toolOutput` cannot be combined with nonempty `input`")
      else if output.name = "" then
        Error (E.invalid_request "`toolOutput.name` must not be empty")
      else if
        tool_output_kind_is_prompt output.kind && not output.output_is_text
      then
        Error
          (E.invalid_request
             "`toolOutput.output` must be a string when `toolOutput.kind` \
              is `delegation` or `automation`")
      else Ok ()

(* Size accounting: input text chars plus tool-output text chars
   (content items count only their input-text parts). *)
let turn_start_actual_chars ~input_items ~tool_output_text_chars =
  List.fold_left (fun a i -> a + user_input_text_chars i) 0 input_items
  + Option.value tool_output_text_chars ~default:0

(* Workspace-kind inference only for TUI composer prompts: client
   name codex-tui plus a client user message id. *)
let inferred_workspace_kind_applies ~client_name ~has_client_message_id =
  client_name = Some "codex-tui" && has_client_message_id

(* Annotated item only when retain or a kind is present. *)
let tool_output_turn_input_kind output =
  if output.retain || Option.is_some output.kind then
    "annotatedResponseItem"
  else "responseItem"

type turn_submission =
  | Submission_accepted
  | Submission_started of string * string
  | Submission_steered of string * string
  | Submission_not_submitted of string

(* Accepted is an internal error for user input; draining maps to
   the draining error, other reasons embed their debug form. *)
let turn_start_submission_result = function
  | Submission_accepted ->
      Error
        (E.internal_error
           "user input unexpectedly returned agent acceptance")
  | Submission_started (turn_id, root_turn_id) ->
      Ok (turn_id, root_turn_id, true)
  | Submission_steered (turn_id, root_turn_id) ->
      Ok (turn_id, root_turn_id, false)
  | Submission_not_submitted reason ->
      if reason = "ServerDraining" then Error (E.server_draining_error ())
      else
        Error
          (E.internal_error
             (Printf.sprintf "failed to submit turn input: %s" reason))

(* Memories startup task only for a freshly started turn with input
   on a thread with configured environments. *)
let memories_startup_applies ~turn_has_input ~started
    ~environments_configured =
  turn_has_input && started && environments_configured

let turn_start_response_turn turn_id root_turn_id =
  J.Object
    [
      ("id", J.String turn_id);
      ("clientTurnId", J.Null);
      ("rootTurnId", J.String root_turn_id);
      ("items", J.Array []);
      ("itemsView", J.String "notLoaded");
      ("error", J.Null);
      ("status", J.String "inProgress");
      ("startedAt", J.Null);
      ("completedAt", J.Null);
      ("durationMs", J.Null);
    ]

let set_client_info_error message =
  E.internal_error
    (Printf.sprintf "failed to set app server client info: %s" message)

(* ---------- turn_processor.rs: environment override ---------- *)

type environment_request = {
  environment_id : string;
  cwd : string option; (* absolute form when convertible *)
  workspace_roots : string list;
}

let local_environment_id = "local"

(* build_environment_override decision table.  Explicit requests
   pass through with a legacy fallback cwd (explicit cwd, else the
   local request's cwd, else the thread cwd) and never replace the
   persisted root selection.  Default-environment updates replace
   the old cwd inside the fallback roots when roots are omitted. *)
type environment_override = {
  override_requests : environment_request list option;
  legacy_fallback_cwd : string option;
  persisted_workspace_roots : string list option;
}

let replace_path_and_deduplicate roots old_path new_path =
  let replaced =
    List.map (fun r -> if r = old_path then new_path else r) roots
  in
  let seen = ref [] in
  List.filter
    (fun r ->
      if List.mem r !seen then false
      else (
        seen := r :: !seen;
        true))
    replaced

let build_environment_override ~cwd ~workspace_roots ~environment_requests
    ~thread_cwd ~snapshot_cwd ~snapshot_roots ~default_requests =
  match (cwd, workspace_roots, environment_requests) with
  | None, None, None ->
      {
        override_requests = None;
        legacy_fallback_cwd = None;
        persisted_workspace_roots = None;
      }
  | _, _, Some requests ->
      let fallback =
        match cwd with
        | Some cwd -> cwd
        | None -> (
            match
              List.find_opt
                (fun r -> r.environment_id = local_environment_id)
                requests
            with
            | Some { cwd = Some cwd; _ } -> cwd
            | _ -> thread_cwd)
      in
      {
        override_requests = Some requests;
        legacy_fallback_cwd = Some fallback;
        persisted_workspace_roots = None;
      }
  | _ ->
      let fallback = Option.value cwd ~default:snapshot_cwd in
      let roots =
        match workspace_roots with
        | Some roots -> roots
        | None ->
            replace_path_and_deduplicate
              (Option.value snapshot_roots ~default:[])
              snapshot_cwd fallback
      in
      {
        override_requests = Some (default_requests fallback roots);
        legacy_fallback_cwd = Some fallback;
        persisted_workspace_roots = Some roots;
      }

(* ---------- turn_processor.rs: thread settings overrides ---------- *)

type thread_settings_params = {
  method_name : string;
  has_disabled_plugin_ids : bool;
  has_environment_override : bool;
  has_approval_policy : bool;
  has_approvals_reviewer : bool;
  has_sandbox_policy : bool;
  has_permissions : bool;
  has_model : bool;
  has_service_tier : bool;
  has_effort : bool;
  has_summary : bool;
  has_collaboration_mode : bool;
  has_personality : bool;
}

let settings_has_any_overrides p =
  p.has_environment_override || p.has_disabled_plugin_ids
  || p.has_approval_policy || p.has_approvals_reviewer
  || p.has_sandbox_policy || p.has_permissions || p.has_model
  || p.has_service_tier || p.has_effort || p.has_summary
  || p.has_collaboration_mode || p.has_personality

(* permissions + sandboxPolicy is rejected before anything else. *)
let settings_combination_gate p =
  if p.has_sandbox_policy && p.has_permissions then
    Error
      (E.invalid_request "`permissions` cannot be combined with `sandboxPolicy`")
  else Ok ()

(* Legacy-profile writableRoots: only with a legacy profile id and
   non-empty roots; exactly one selected environment is required,
   every root must be inside its workspace roots (or a local system
   alias), and echoed roots are cleared afterwards. *)
let legacy_writable_roots_gate ~has_legacy_profile ~writable_roots
    ~selected_environments ~root_inside =
  if (not has_legacy_profile) || writable_roots = [] then Ok writable_roots
  else
    match selected_environments with
    | [ _ ] ->
        if List.exists (fun root -> not (root_inside root)) writable_roots
        then
          Error
            (E.invalid_request
               "sandboxPolicy.writableRoots exceeds the selected workspace \
                roots")
        else Ok []
    | _ ->
        Error
          (E.invalid_request
             "sandboxPolicy.writableRoots requires one selected environment")

let invalid_sandbox_policy_error message =
  E.invalid_request (Printf.sprintf "invalid sandboxPolicy: %s" message)

let missing_snapshot_error method_name =
  E.internal_error
    (Printf.sprintf "%s permission selection missing thread snapshot"
       method_name)

let provider_requirements_changed_error =
  E.invalid_request "provider requirements changed during turn/start, please retry"

(* Explicit profile selection rejects a disallowed-profile startup
   warning instead of falling back. *)
let disallowed_profile_warning warnings =
  List.find_opt
    (fun w ->
      contains_substring
        "Configured value for `permission_profile` is disallowed" w)
    warnings

let invalid_settings_override_error message =
  E.invalid_request
    (Printf.sprintf "invalid thread settings override: %s" message)

(* Preview runs only when some override is present. *)
let settings_preview_applies p = settings_has_any_overrides p

(* thread/settings/update: a default (empty) override set skips the
   core op entirely; reply-channel loss and core errors map as
   below. *)
let thread_settings_submit_applies ~is_default_override = not is_default_override

let thread_settings_update_error ~is_invalid_request ~message =
  if is_invalid_request then E.invalid_request message
  else
    E.internal_error
      (Printf.sprintf "failed to update thread settings: %s" message)

let thread_settings_no_reply_error =
  E.internal_error "thread settings operation ended before replying"

(* ---------- turn_processor.rs: inject items ---------- *)

(* Agent-mail exception: native children only (direct input not
   allowed), non-empty all-unspecified-retention agent messages with
   single text content and valid agent paths, native tools enabled.
   Parse errors still surface after the direct-input gate decision. *)
let inject_agent_mail ~can_accept_direct ~items_ok ~items_nonempty
    ~all_agent_mail_shaped ~native_tools_disabled =
  (not can_accept_direct) && items_ok && items_nonempty
  && all_agent_mail_shaped && not native_tools_disabled

let agent_path_valid path =
  path <> "" && (starts_with "/" path || not (contains_substring " " path))

let inject_items_error ~is_invalid_request ~message =
  if is_invalid_request then E.invalid_request message
  else
    E.internal_error
      (Printf.sprintf "failed to inject response items: %s" message)

(* ---------- turn_processor.rs: steer ---------- *)

let steer_expected_turn_gate expected_turn_id =
  if expected_turn_id = "" then
    Error (E.invalid_request "expectedTurnId must not be empty")
  else Ok ()

type steer_not_submitted =
  | Steer_server_draining
  | Steer_no_active_turn
  | Steer_not_idle
  | Steer_expected_mismatch of string * string
  | Steer_review_turn
  | Steer_compact_turn
  | Steer_empty_input
  | Steer_output_schema_mismatch
  | Steer_pending_trigger_turn
  | Steer_plan_mode
  | Steer_superseded

(* (message, analytics error tag, codexErrorInfo turn kind) *)
let steer_not_submitted_mapping = function
  | Steer_server_draining -> None (* draining error, returned directly *)
  | Steer_no_active_turn | Steer_not_idle | Steer_pending_trigger_turn
  | Steer_plan_mode | Steer_superseded ->
      Some ("no active turn to steer", Some "NoActiveTurn", None)
  | Steer_expected_mismatch (expected, actual) ->
      Some
        ( Printf.sprintf "expected active turn id `%s` but found `%s`"
            expected actual,
          Some "ExpectedTurnMismatch",
          None )
  | Steer_review_turn ->
      Some
        ("cannot steer a review turn", Some "NonSteerableReview", Some "review")
  | Steer_compact_turn ->
      Some
        ( "cannot steer a compact turn",
          Some "NonSteerableCompact",
          Some "compact" )
  | Steer_empty_input -> Some ("input must not be empty", Some "Empty", None)
  | Steer_output_schema_mismatch ->
      Some ("active turn uses a different output schema", None, None)

let steer_not_submitted_error reason =
  match steer_not_submitted_mapping reason with
  | None -> E.server_draining_error ()
  | Some (message, _, turn_kind) ->
      let data =
        Option.map
          (fun kind ->
            J.Object
              [
                ("message", J.String message);
                ( "codexErrorInfo",
                  J.Object
                    [
                      ( "activeTurnNotSteerable",
                        J.Object [ ("turnKind", J.String kind) ] );
                    ] );
                ("additionalDetails", J.Null);
              ])
          turn_kind
      in
      E.jsonrpc_error E.invalid_request_error_code message data

let steer_submit_error ~is_invalid_request ~message =
  if is_invalid_request then E.invalid_request message
  else E.internal_error (Printf.sprintf "failed to steer turn: %s" message)

(* Recency write: allocate before spawning; one writer permit; a
   missed touch flushes the rollout and retries once. *)
let steer_recency_steps ~has_state_db ~first_touch_applied =
  if not has_state_db then []
  else if first_touch_applied then [ "allocate"; "acquire"; "touch" ]
  else [ "allocate"; "acquire"; "touch"; "flushRollout"; "touch" ]

(* ---------- turn_processor.rs: realtime ---------- *)

(* Existing-call unsupported options, in check order.  initialItems
   is allowed only for a live_ call with a sideband URL. *)
let realtime_existing_call_unsupported ~include_startup_context ~has_prompt
    ~has_initial_items ~sideband_base_url ~call_id ~has_model
    ~has_delegation_ack_filler =
  if include_startup_context = Some true then Some "includeStartupContext"
  else if has_prompt then Some "prompt"
  else if
    has_initial_items
    && not
         (Option.is_some sideband_base_url
         && Option.fold ~none:false
              ~some:(fun id -> starts_with "live_" id)
              call_id)
  then Some "initialItems"
  else if has_model then Some "model"
  else if has_delegation_ack_filler then Some "delegationAckFiller"
  else None

let realtime_existing_call_error option =
  E.invalid_request
    (Printf.sprintf "existingCall transport does not support %s" option)

(* Realtime start defaults: booleans default false except
   includeStartupContext, which defaults on unless attaching. *)
let realtime_start_defaults ~attaches_existing_call ~include_startup_context =
  ( false,
    false,
    false,
    Option.value include_startup_context
      ~default:(not attaches_existing_call) )

let realtime_error ~operation ~message =
  E.internal_error
    (Printf.sprintf "failed to %s realtime conversation: %s" operation
       message)

let realtime_append_error ~kind ~message =
  E.internal_error
    (Printf.sprintf "failed to append realtime conversation %s: %s" kind
       message)

(* ---------- turn_processor.rs: interrupt ---------- *)

(* interrupt_terminal_turn_id: a forwarded (delegate) id resolves to
   the outer last-started turn when its summary exists; an already
   terminal turn is ineligible. *)
let interrupt_terminal_turn_id ~forwarded_turn_id ~last_started_turn_id
    ~summary_turn_ids ~last_terminal_turn_id turn_id =
  let terminal_id =
    if forwarded_turn_id = Some turn_id then
      match last_started_turn_id with
      | Some outer when List.mem outer summary_turn_ids -> Some outer
      | _ -> None
    else Some turn_id
  in
  match terminal_id with
  | Some id when last_terminal_turn_id <> Some id -> Some id
  | _ -> None

type interrupt_decision =
  | Interrupt_startup_ack
  | Interrupt_submit
  | Interrupt_wait_terminal
  | Interrupt_rejected of J.t

(* turn_interrupt_inner decision table (non-empty turn id). *)
let interrupt_decision ~listener_shutdown ~shutdown_drain_present
    ~listener_matches ~listener_active_turn_id ~turn_id
    ~terminal_turn_id ~awaiting_review_delegate ~core_current_turn_id
    ~core_running ~pending_interrupt_ids =
  if
    listener_shutdown
    || (shutdown_drain_present && not listener_matches)
  then
    Interrupt_rejected
      (E.invalid_request "thread runtime is no longer accepting interrupts")
  else if
    Option.is_some listener_active_turn_id
    && listener_active_turn_id <> Some turn_id
  then
    Interrupt_rejected
      (E.invalid_request
         (Printf.sprintf "expected active turn id %s but found %s" turn_id
            (Option.get listener_active_turn_id)))
  else
    match terminal_turn_id with
    | None ->
        Interrupt_rejected (E.invalid_request "no active turn to interrupt")
    | Some terminal -> (
        match core_current_turn_id with
        | Some id
          when id = terminal
               && (Option.is_some listener_active_turn_id
                  || awaiting_review_delegate || core_running) ->
            Interrupt_submit
        | None when List.mem terminal pending_interrupt_ids ->
            Interrupt_wait_terminal
        | None when awaiting_review_delegate -> Interrupt_submit
        | None when Option.is_some listener_active_turn_id ->
            (* summary presence is implied by terminal resolution *)
            Interrupt_wait_terminal
        | Some _ | None ->
            Interrupt_rejected
              (E.invalid_request "no active turn to interrupt"))

let interrupt_startup_error message =
  E.internal_error (Printf.sprintf "failed to interrupt startup: %s" message)

let interrupt_submit_error message =
  E.internal_error (Printf.sprintf "failed to interrupt turn: %s" message)

(* On submit failure the pending entry is removed only if the
   listener has not already settled the request. *)
let interrupt_failure_outcome ~pending_entry_present =
  if pending_entry_present then "removeAndError" else "alreadySettled"

(* ---------- message_processor.rs: request decoding ---------- *)

let connection_rpc_drain_timeout_secs = 30

let removed_permission_profile_methods =
  [ "thread/start"; "thread/resume"; "thread/fork"; "turn/start" ]

let reject_removed_permission_profile ~method_name ~params =
  if
    List.mem method_name removed_permission_profile_methods
    && Option.is_some (J.find "permissionProfile" params)
  then
    Error
      (E.invalid_params
         (Printf.sprintf
            "`permissionProfile` is no longer supported for `%s`; use \
             `permissions` with a named profile id instead"
            method_name))
  else Ok ()

let deserialize_client_request_error message =
  E.invalid_request (Printf.sprintf "Invalid request: %s" message)

(* ---------- message_processor.rs: connection session ---------- *)

type connection_session = {
  mutable initialized_state : initialized_session option;
  origin : string; (* "stdio" | other transport origins *)
}

and initialized_session = {
  experimental_api : bool;
  opt_out_methods : string list;
  app_server_client_name : string;
  client_version : string;
  request_attestation : bool;
  client_mcp_extensions : (string * J.t) list;
}

let connection_session_new origin =
  { initialized_state = None; origin }

let session_initialized session = Option.is_some session.initialized_state

let session_experimental_api_enabled session =
  Option.fold ~none:false ~some:(fun s -> s.experimental_api)
    session.initialized_state

let session_opts_out session method_name =
  Option.fold ~none:false
    ~some:(fun s -> List.mem method_name s.opt_out_methods)
    session.initialized_state

let session_client_name session =
  Option.map (fun s -> s.app_server_client_name) session.initialized_state

let session_client_version session =
  Option.map (fun s -> s.client_version) session.initialized_state

let session_request_attestation session =
  Option.fold ~none:false ~some:(fun s -> s.request_attestation)
    session.initialized_state

let session_client_mcp_extensions session =
  Option.fold ~none:[] ~some:(fun s -> s.client_mcp_extensions)
    session.initialized_state

(* OnceLock set: second initialize fails. *)
let session_initialize session state =
  match session.initialized_state with
  | Some _ -> Error ()
  | None ->
      session.initialized_state <- Some state;
      Ok ()

(* Activation requires the committed session; the router keeps
   defaults until the initialize reply enqueue attempt returns. *)
let session_activate session =
  Option.map
    (fun s -> (s.request_attestation, "publishPolicy"))
    session.initialized_state

(* ---------- message_processor.rs: construction decisions ---------- *)

let message_processor_fields =
  [
    "turn_admission";
    "user_verification";
    "outgoing";
    "startup_warnings";
    "models_refresh_worker";
    "turn_cost_worker";
    "skills_watcher";
    "account_processor";
    "apps_processor";
    "catalog_processor";
    "command_exec_processor";
    "process_exec_processor";
    "config_processor";
    "environment_processor";
    "external_agent_config_processor";
    "feedback_processor";
    "fs_processor";
    "git_processor";
    "initialize_processor";
    "marketplace_processor";
    "mcp_processor";
    "plugin_processor";
    "project_processor";
    "remote_control_processor";
    "search_processor";
    "thread_goal_processor";
    "thread_queue_processor";
    "thread_processor";
    "turn_processor";
    "windows_sandbox_processor";
    "request_serialization_queues";
  ]

(* Queue persistence needs SQLite: local store plus a state db. *)
let queue_store_present ~thread_store_is_local ~has_state_db =
  thread_store_is_local && has_state_db

(* Parent MCP bindings only over stdio. *)
let parent_mcp_bindings_apply rpc_transport = rpc_transport = "stdio"

(* clear_runtime_references order. *)
let clear_runtime_references_steps =
  [
    "account.clearExternalAuth";
    "apps.shutdown";
    "modelsRefresh.shutdown";
    "skillsWatcher.shutdown";
  ]

let drain_background_tasks_steps =
  [ "modelsRefresh.shutdown"; "turnCost.shutdown?"; "thread.drain" ]

(* connection_closed order: cancel disconnect, stop replays, close
   the rpc gate, gateway cleanup, discard queued serialization,
   verification disconnect, clear event streams, drain with the
   30s timeout, then per-processor close. *)
let connection_closed_steps =
  [
    "disconnect.cancel";
    "outgoing.stopConnectionReplays";
    "rpcGate.close";
    "account.gatewayConnectionClosed";
    "serialization.discardClosed";
    "outgoing.disconnectUserVerification";
    "mcpEventStreams.clear";
    "rpcGate.shutdownTimeout30s";
    "outgoing.connectionClosed";
    "fs.connectionClosed";
    "commandExec.connectionClosed";
    "processExec.connectionClosed";
    "thread.connectionClosed";
  ]

(* finish_json_initialize: startup messages queue for the joining
   client before broadcasts open. *)
let finish_json_initialize_steps =
  [
    "startupWarnings.sendConfig";
    "remoteControlStatusChanged";
    "catalog.connectionInitialized";
    "connectionInitialized";
    "broadcasts.open";
  ]

let connection_initialized_steps =
  [
    "outgoing.connectionInitialized";
    "account.notifyWorkspaceRouting";
    "thread.connectionInitialized";
  ]

(* Typed (in-process) initialize opens broadcasts, runs
   connection_initialized, then sends config warnings to all. *)
let process_client_request_initialize_steps =
  [ "broadcasts.open"; "connectionInitialized"; "startupWarnings.sendAll" ]

(* restore_daemon_threads: admission failure stops the loop;
   resume excludes turns and failures only warn. *)
let restore_daemon_thread_params thread_id =
  J.Object
    [
      ("threadId", J.String thread_id);
      ("excludeTurns", J.Bool true);
    ]

let notifications_are_logged_only = true

(* ---------- message_processor.rs: dispatch gates ---------- *)

(* Turn admission classes.  Rechecked requests re-admit inside the
   serialization queue; runtime changes finish once admitted. *)
let admission_no_recheck_requests =
  [
    "ThreadStart";
    "ThreadFork";
    "ThreadResume";
    "ThreadRevert";
    "ThreadSettingsUpdate";
    "ThreadEnvironmentAttach";
    "TurnSettingsUpdate";
    "ThreadDelete";
    "ThreadArchive";
  ]

let admission_recheck_requests =
  [
    "ThreadSample";
    "ThreadGuardianReview";
    "TurnStart";
    "TurnSteer";
    "ReviewStart";
    "ThreadCompactStart";
    "ThreadShellCommand";
    "ThreadQueueStart";
    "ThreadRealtimeStart";
  ]

let turn_admission_class request =
  if List.mem request admission_no_recheck_requests then
    Some ("admit", false)
  else if List.mem request admission_recheck_requests then
    Some ("admit", true)
  else None

(* dispatch_initialized_client_request gate order. *)
let dispatch_gate ~initialized ~experimental_reason ~experimental_enabled =
  if not initialized then Error (E.invalid_request "Not initialized")
  else
    match experimental_reason with
    | Some reason when not experimental_enabled ->
        Error
          (E.invalid_request
             (Printf.sprintf "%s requires experimentalApi capability" reason))
    | _ -> Ok ()

(* Pre-dispatch reservations: MCP event stream start and thread
   search cancellation targets are captured before queueing. *)
let pre_dispatch_reservation = function
  | "McpServerEventStreamStart" -> Some "mcpEventStream"
  | "ThreadSearchCancel" -> Some "searchCancelFinalOnly"
  | "ThreadSearchStreamCancel" -> Some "searchCancelStreaming"
  | _ -> None

(* handle_client_request: initialize is the only pre-initialization
   request; errors send an error and yield no activation. *)
let handle_client_request_route = function
  | "Initialize" -> "initializeProcessor"
  | _ -> "dispatchInitialized"

(* Search delivery payloads; disconnect cancels then still awaits
   the search result. *)
let thread_search_payload_kind = function
  | "FinalOnly" -> "ThreadSearch"
  | _ -> "ThreadSearchStream"

(* ---------- message_processor.rs: request routing table ---------- *)

(* ClientRequest variant -> owning processor, transcribed from
   handle_initialized_client_request. *)
let request_processor_table =
  [
    ("Initialize", "panic:handledBeforeDispatch");
    ("UserVerificationCancel", "outgoing");
    ("UserVerificationStatus", "userVerification");
    ("UserVerificationEnroll", "userVerification");
    ("UserVerificationDelete", "userVerification");
    ("UserVerificationVerify", "userVerification");
    ("ServerDiagnostics", "diagnostics");
    ("ConfigRead", "config");
    ("WindowsSandboxReadiness", "windowsSandbox");
    ("ExternalAgentConfigDetect", "externalAgentConfig");
    ("ExternalAgentConfigImport", "externalAgentConfig");
    ("ExternalAgentConfigImportHistoryRecord", "externalAgentConfig");
    ("ExternalAgentConfigImportHistoriesRead", "externalAgentConfig");
    ("ConfigValueWrite", "config");
    ("ConfigBatchWrite", "config");
    ("ExperimentalFeatureEnablementSet", "config");
    ("RemoteControlEnable", "remoteControl");
    ("RemoteControlDisable", "remoteControl");
    ("RemoteControlStatusRead", "remoteControl");
    ("RemoteControlPairingStart", "remoteControl");
    ("RemoteControlPairingStatus", "remoteControl");
    ("RemoteControlClientsList", "remoteControl");
    ("RemoteControlClientsRevoke", "remoteControl");
    ("ConfigRequirementsRead", "config");
    ("EnvironmentAdd", "environment");
    ("EnvironmentInfo", "environment");
    ("EnvironmentStatus", "environment");
    ("FsReadFile", "fs");
    ("FsWriteFile", "fs");
    ("FsCreateDirectory", "fs");
    ("FsCreateUniqueDirectory", "fs");
    ("FsGetMetadata", "fs");
    ("FsReadDirectory", "fs");
    ("FsRemove", "fs");
    ("FsCopy", "fs");
    ("FsWatch", "fs");
    ("FsUnwatch", "fs");
    ("ModelProviderList", "config");
    ("ModelProviderConfigWrite", "config");
    ("ModelProviderDefaultSet", "config");
    ("ModelProviderCapabilitiesRead", "config");
    ("ThreadStart", "thread");
    ("ThreadUnsubscribe", "thread");
    ("ThreadResume", "thread");
    ("ThreadFork", "thread");
    ("ThreadSample", "thread");
    ("ThreadSampleCancel", "thread");
    ("ThreadArchive", "thread");
    ("ThreadDelete", "thread");
    ("ThreadIncrementElicitation", "thread");
    ("ThreadDecrementElicitation", "thread");
    ("ThreadSetName", "thread");
    ("ThreadGoalSet", "threadGoal");
    ("ThreadGoalGet", "threadGoal");
    ("ThreadGoalClear", "threadGoal");
    ("ThreadQueueAdd", "threadQueue");
    ("ThreadQueueList", "threadQueue");
    ("ThreadQueueUpdate", "threadQueue");
    ("ThreadQueueDelete", "threadQueue");
    ("ThreadQueueReorder", "threadQueue");
    ("ThreadQueueStart", "threadQueue");
    ("ThreadMetadataUpdate", "thread");
    ("ThreadAttachmentAdd", "thread");
    ("ThreadAttachmentList", "thread");
    ("ThreadAttachmentOwnerList", "thread");
    ("ThreadAttachmentRemove", "thread");
    ("ThreadSectionMove", "thread");
    ("ThreadSectionList", "thread");
    ("ThreadSectionCreate", "thread");
    ("ThreadSectionUpdate", "thread");
    ("ThreadSectionDelete", "thread");
    ("ThreadEnvironmentAttach", "turn");
    ("ThreadSettingsUpdate", "turn");
    ("ThreadMemoryModeSet", "thread");
    ("MemoryStatus", "thread");
    ("ThreadMemoryRead", "thread");
    ("MemoryReset", "thread");
    ("RolloutCompress", "thread");
    ("ThreadUnarchive", "thread");
    ("ThreadPredictionRequest", "methodNotFound");
    ("ThreadCompactStart", "thread");
    ("ThreadBackgroundTerminalsClean", "thread");
    ("ThreadBackgroundTerminalsList", "thread");
    ("ThreadBackgroundTerminalsTerminate", "thread");
    ("ThreadRevert", "thread");
    ("ThreadList", "thread");
    ("ProjectList", "project");
    ("ProjectRead", "project");
    ("ProjectCreate", "project");
    ("ProjectImport", "project");
    ("ProjectUpdate", "project");
    ("ProjectMove", "project");
    ("ProjectDelete", "project");
    ("ThreadSearch", "threadSearch");
    ("ThreadSearchStream", "threadSearch");
    ("ThreadSearchCancel", "searchCancel");
    ("ThreadSearchStreamCancel", "searchCancel");
    ("ThreadSearchOccurrences", "thread");
    ("ThreadLoadedList", "thread");
    ("ThreadRead", "thread");
    ("ThreadReadStateUpdate", "thread");
    ("ThreadTurnsList", "thread");
    ("ThreadMetadataList", "thread");
    ("ThreadItemsList", "thread");
    ("ThreadItemsRead", "thread");
    ("ThreadImageRead", "thread");
    ("ThreadShellCommand", "thread");
    ("ThreadApproveGuardianDeniedAction", "thread");
    ("GetConversationSummary", "thread");
    ("SkillsList", "catalog");
    ("SkillsExtraRootsSet", "catalog");
    ("HooksList", "catalog");
    ("MarketplaceAdd", "marketplace");
    ("MarketplaceRemove", "marketplace");
    ("MarketplaceUpgrade", "marketplace");
    ("PluginList", "plugin");
    ("PluginSearch", "plugin");
    ("PluginInstalled", "plugin");
    ("PluginReconcile", "plugin");
    ("PluginRead", "plugin");
    ("PluginSkillRead", "plugin");
    ("PluginShareSave", "plugin");
    ("PluginShareUpdateTargets", "plugin");
    ("PluginShareList", "plugin");
    ("PluginShareCheckout", "plugin");
    ("PluginShareDelete", "plugin");
    ("AppsRead", "apps");
    ("AppsList", "apps");
    ("AppsInstalled", "apps");
    ("SkillsConfigWrite", "catalog");
    ("PluginInstall", "plugin");
    ("PluginUninstall", "plugin");
    ("ModelList", "catalog");
    ("ExperimentalFeatureList", "catalog");
    ("PermissionProfileList", "catalog");
    ("CollaborationModeList", "catalog");
    ("MockExperimentalMethod", "catalog");
    ("TurnStart", "turn");
    ("ThreadGuardianReview", "turn");
    ("ThreadInjectItems", "turn");
    ("ThreadPrepareApprovedPlan", "turn");
    ("TurnSteer", "turn");
    ("TurnSettingsUpdate", "turn");
    ("TurnInterrupt", "turn");
    ("ThreadRealtimeStart", "turn");
    ("ThreadRealtimeAppendAudio", "turn");
    ("ThreadRealtimeAppendText", "turn");
    ("ThreadRealtimeAppendSpeech", "turn");
    ("ThreadRealtimeStop", "turn");
    ("ThreadTimelineList", "thread");
    ("ThreadRealtimeList", "thread");
    ("ThreadRealtimeListVoices", "turn");
    ("ReviewStart", "turn");
    ("McpServerOauthLogin", "mcp");
    ("McpServerRefresh", "mcp");
    ("McpServerStatusList", "mcp");
    ("McpResourceRead", "mcp");
    ("McpServerEventStreamStart", "mcpEventStream");
    ("McpServerEventStreamStop", "mcpEventStream");
    ("McpServerToolCall", "mcp");
    ("WindowsSandboxSetupStart", "windowsSandbox");
    ("LoginAccount", "account");
    ("BedrockDiscover", "account");
    ("BedrockSetup", "account");
    ("GcpSetup", "account");
    ("BedrockCheckGovCloudRequirements", "account");
    ("GatewayOAuthRead", "account");
    ("GatewayOAuthLogin", "account");
    ("GatewayOAuthCancel", "account");
    ("AccountSessionsAdd", "account");
    ("AccountSessionsList", "account");
    ("AccountSessionsSwitch", "account");
    ("LogoutAccount", "account");
    ("CancelLoginAccount", "account");
    ("GetAccount", "account");
    ("GetAuthStatus", "account");
    ("GetAccountSecuritySetup", "account");
    ("GetAccountRateLimits", "account");
    ("ConsumeAccountRateLimitResetCredit", "account");
    ("GetAccountTokenUsage", "account");
    ("AccountVoiceSettingsRead", "account");
    ("AccountVoiceSettingsWrite", "account");
    ("GetWorkspaceMessages", "account");
    ("DismissOrganizationMessage", "account");
    ("SendAddCreditsNudgeEmail", "account");
    ("GitDiffToRemote", "git");
    ("FuzzyFileSearch", "search");
    ("FuzzyFileSearchSessionStart", "search");
    ("FuzzyFileSearchSessionUpdate", "search");
    ("FuzzyFileSearchSessionStop", "search");
    ("OneOffCommandExec", "commandExec");
    ("CommandExecWrite", "commandExec");
    ("CommandExecResize", "commandExec");
    ("CommandExecTerminate", "commandExec");
    ("ProcessSpawn", "processExec");
    ("ProcessWriteStdin", "processExec");
    ("ProcessKill", "processExec");
    ("ProcessResizePty", "processExec");
    ("FeedbackUpload", "feedback");
    ("FeedbackSave", "feedback");
  ]

let processor_for_request request =
  List.assoc_opt request request_processor_table

(* Special dispatch arms inside the table. *)
let thread_prediction_error =
  E.method_not_found "thread/prediction/request is not implemented yet"

let environment_attach_origin_gate origin =
  if origin <> "stdio" then
    Error (E.invalid_request "environment attach requires the stdio host")
  else Ok ()

let gateway_oauth_login_gate session =
  if session_opts_out session "account/gatewayOAuth/changed" then
    Error
      (E.invalid_request
         "Gateway login requires account/gatewayOAuth/changed notifications")
  else Ok ()

(* FsReadFile payload defers encoding only for stdio. *)
let fs_read_file_payload_kind origin =
  if origin = "stdio" then "FsReadFileBytes" else "FsReadFile"

(* Remote-control enable/disable ephemeral defaults false; the
   client name is forwarded for attribution. *)
let remote_control_ephemeral = function
  | Some ephemeral -> ephemeral
  | None -> false

let mcp_event_stream_not_reserved_error =
  E.internal_error "MCP event subscription was not reserved before startup"

(* Result handling: Some response is sent, None is silent (the
   handler already replied), errors send an error envelope. *)
let dispatch_result_action = function
  | Ok (Some _) -> "sendResponse"
  | Ok None -> "silent"
  | Error _ -> "sendError"

(* User-verification responses use the checked send path. *)
let user_verification_send_kind = "sendResponseAsChecked"
