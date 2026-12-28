(* TurnItem + items/display (T2 protocol, round 3).
   Upstream: codex-rs/protocol/src/items.rs (TurnItem 19 variants and
   every item struct, UserMessageItem accessors, hook-prompt XML
   build/parse, is_safe_plugin_relative_path, TurnItem::id) and
   items/display.rs (AgentMessageDisplay tree, PromptWellbeingResult,
   StoredModeration fail-closed decode).
   Reuse (iron rule): sub-codecs from Codex_models (UserInput,
   ContentItem, FunctionCallOutputBody, MessagePhase, WebSearchAction,
   ImageDetail, AudioReference, ContentItemMetadata), Codex_approvals
   (ParsedCommand, FileChange), Codex_config_types (ReasoningEffort),
   Codex_event_payloads (MemoryCitation, McpAppUi, CallToolResult,
   ExtensionItem, AgentStatus, CollabAgentRef, ReviewTarget/Output,
   PatchApplyStatus, ExecCommandSource/Status, SubAgentActivityKind,
   Duration). New code only where codex item semantics have no ococ
   equivalent; no dune dependency on the ococ main library.
   Rendering section at the end is the pure display-text layer:
   TurnItem / ResponseItem -> display text, transcribed from the
   upstream accessors named there (no TUI styling, that is T7). *)

module J = Codex_json
module Ids = Codex_ids
module Cfg = Codex_config_types
module Models = Codex_models
module Approvals = Codex_approvals
module P = Codex_event_payloads

let str_or = P.str_or
let opt_str_field = P.opt_str_field
let opt_i64_field = P.opt_i64_field

(* Round 73 strict helpers for the TurnItem message arms:
   serde-form errors instead of total-decoder defaults. *)
let ( let* ) = Result.bind

let no_duplicate_item_fields_early_r ctx j keys =
  P.no_duplicate_fields_early_r ctx j keys

let req_bool_item_r ctx j key =
  match J.find key j with
  | Some (J.Bool b) -> Ok b
  | Some _ -> Error (Printf.sprintf "%s.%s: expected bool" ctx key)
  | None -> Error (Printf.sprintf "%s: missing field `%s`" ctx key)

let default_bool_item_r ctx j key =
  match J.find key j with
  | None -> Ok false
  | Some (J.Bool b) -> Ok b
  | Some _ -> Error (Printf.sprintf "%s.%s: expected bool" ctx key)

let default_opt_enum_item_early_r ctx j key of_string =
  match J.find key j with
  | None | Some J.Null -> Ok None
  | Some (J.String v) -> (
      match of_string v with
      | Some x -> Ok (Some x)
      | None ->
          Error (Printf.sprintf "%s.%s: unknown variant `%s`" ctx key v))
  | Some _ -> Error (Printf.sprintf "%s.%s: expected string" ctx key)

let opt_typed_item_r j key decode =
  match J.find key j with
  | None | Some J.Null -> Ok None
  | Some v -> (
      match decode v with Ok x -> Ok (Some x) | Error e -> Error e)

(* Round 84 strict helpers for the remaining TurnItem arms. *)
let req_string_list_early_r ctx j key =
  match J.find key j with
  | None -> Error (Printf.sprintf "%s: missing field `%s`" ctx key)
  | Some (J.Array xs) ->
      if List.for_all (function J.String _ -> true | _ -> false) xs
      then Ok (List.map (function J.String x -> x | _ -> "") xs)
      else Error (Printf.sprintf "%s.%s: expected string array" ctx key)
  | Some _ -> Error (Printf.sprintf "%s.%s: expected array" ctx key)

let default_string_list_early_r ctx j key =
  match J.find key j with
  | None -> Ok []
  | Some _ -> req_string_list_early_r ctx j key

let default_opt_bool_early_r ctx j key =
  match J.find key j with
  | None | Some J.Null -> Ok None
  | Some (J.Bool b) -> Ok (Some b)
  | Some _ -> Error (Printf.sprintf "%s.%s: expected bool" ctx key)

let default_opt_i32_early_r ctx j key =
  match J.find key j with
  | None | Some J.Null -> Ok None
  | Some v -> (
      match J.as_int64 v with
      | Some i when i >= -2147483648L && i <= 2147483647L -> Ok (Some i)
      | _ -> Error (Printf.sprintf "%s.%s: expected i32" ctx key))

let default_opt_duration_early_r j key =
  match J.find key j with
  | None | Some J.Null -> Ok None
  | Some v -> (
      match P.duration_of_json_result v with
      | Ok d -> Ok (Some d)
      | Error e -> Error e)

let default_opt_effort_early_r j key =
  match J.find key j with
  | None | Some J.Null -> Ok None
  | Some v -> (
      match Cfg.reasoning_effort_of_json v with
      | Ok e -> Ok (Some e)
      | Error e -> Error e)

(* ThreadId (thread_id.rs): a UUID string, normalized. *)
let req_thread_id_early_r ctx j key =
  let* v = P.req_string_r ctx j key in
  match Ids.normalize_uuid v with
  | Ok u -> Ok u
  | Error _ -> Error (Printf.sprintf "%s.%s: invalid UUID" ctx key)

let default_thread_id_list_early_r ctx j key =
  let* xs = default_string_list_early_r ctx j key in
  P.map_result
    (fun v ->
      match Ids.normalize_uuid v with
      | Ok u -> Ok u
      | Error _ -> Error (Printf.sprintf "%s.%s: invalid UUID" ctx key))
    xs

let req_path_uri_early_r ctx j key =
  let* v = P.req_string_r ctx j key in
  match P.path_uri_parse v with
  | Ok u -> Ok u
  | Error _ -> Error (Printf.sprintf "%s.%s: invalid path uri" ctx key)

(* ---------- items/display.rs ------------------------------------------ *)

(* AgentMessageDisplayVersion: only 1 *)
type agent_message_display_version = Display_version_1

let agent_message_display_version_to_int = function Display_version_1 -> 1

let agent_message_display_version_of_int = function
  | 1 -> Ok Display_version_1
  | _ -> Error "unsupported answer display version"

type helpline_subject = Helpline_answer | Helpline_prompt

let helpline_subject_to_string = function
  | Helpline_answer -> "answer"
  | Helpline_prompt -> "prompt"

type trusted_contacts = Trusted_check | Trusted_skip

let trusted_contacts_to_string = function
  | Trusted_check -> "check"
  | Trusted_skip -> "skip"

type answer_annotation = Annotation_wellbeing_helpline of { subject : helpline_subject }

type answer_replacement = Replacement_wellbeing_prompt_helpline

type block_reason =
  | Block_protection of { protection_type : string }
  | Block_cyber of { trusted_access : bool option }

type agent_message_display =
  | Display_show of {
      version : agent_message_display_version;
      annotation : answer_annotation option;
      trusted_contacts : trusted_contacts;
    }
  | Display_hide of {
      version : agent_message_display_version;
      replacement : answer_replacement;
    }
  | Display_block of {
      version : agent_message_display_version;
      reason : block_reason;
    }

let answer_annotation_to_json = function
  | Annotation_wellbeing_helpline { subject } ->
      J.obj
        [
          ("kind", J.some (J.String "wellbeingHelpline"));
          ("subject", J.some (J.String (helpline_subject_to_string subject)));
        ]

(* Strict serde form (round 73): internally tagged by kind;
   subject is a required closed enum, never defaulted to
   answer. *)
let answer_annotation_of_json j =
  let ctx = "AnswerAnnotation" in
  let* () = no_duplicate_item_fields_early_r ctx j [ "kind"; "subject" ] in
  let* kind = P.req_string_r ctx j "kind" in
  match kind with
  | "wellbeingHelpline" ->
      let* subject =
        P.req_enum_r ctx j "subject" (function
          | "answer" -> Some Helpline_answer
          | "prompt" -> Some Helpline_prompt
          | _ -> None)
      in
      Ok (Annotation_wellbeing_helpline { subject })
  | other -> Error (Printf.sprintf "unknown answer annotation: %s" other)

let block_reason_to_json = function
  | Block_protection { protection_type } ->
      J.obj
        [
          ("kind", J.some (J.String "protection"));
          ("protectionType", J.some (J.String protection_type));
        ]
  | Block_cyber { trusted_access } ->
      J.obj
        [
          ("kind", J.some (J.String "cyber"));
          ("trustedAccess", J.opt J.bool trusted_access);
        ]

(* Strict serde form (round 73): protectionType is a
   required String; trustedAccess is a defaulted Option<bool>
   whose present wrong type errors instead of clearing. *)
let block_reason_of_json j =
  let ctx = "BlockReason" in
  let* () =
    no_duplicate_item_fields_early_r ctx j
      [ "kind"; "protectionType"; "trustedAccess" ]
  in
  let* kind = P.req_string_r ctx j "kind" in
  match kind with
  | "protection" ->
      let* protection_type = P.req_string_r ctx j "protectionType" in
      Ok (Block_protection { protection_type })
  | "cyber" ->
      let* trusted_access = P.default_opt_bool_r ctx j "trustedAccess" in
      Ok (Block_cyber { trusted_access })
  | other -> Error (Printf.sprintf "unknown block reason: %s" other)

let agent_message_display_to_json = function
  | Display_show { version; annotation; trusted_contacts } ->
      J.obj
        [
          ("mode", J.some (J.String "show"));
          ("version", J.some (J.int (agent_message_display_version_to_int version)));
          ("annotation", J.opt answer_annotation_to_json annotation);
          ( "trustedContacts",
            J.some (J.String (trusted_contacts_to_string trusted_contacts)) );
        ]
  | Display_hide { version; replacement = Replacement_wellbeing_prompt_helpline } ->
      J.obj
        [
          ("mode", J.some (J.String "hide"));
          ("version", J.some (J.int (agent_message_display_version_to_int version)));
          ( "replacement",
            J.some (J.obj [ ("kind", J.some (J.String "wellbeingPromptHelpline")) ]) );
        ]
  | Display_block { version; reason } ->
      J.obj
        [
          ("mode", J.some (J.String "block"));
          ("version", J.some (J.int (agent_message_display_version_to_int version)));
          ("reason", J.some (block_reason_to_json reason));
        ]

(* Strict serde form (round 73): internally tagged by mode;
   version is the u8 try_from contract (only 1), show's
   trustedContacts is a required closed enum (never
   defaulted to check), annotation is a defaulted Option
   whose malformed value errors here so StoredModeration
   fails closed above. Unknown fields are ignored (no
   deny_unknown_fields). *)
let agent_message_display_of_json j =
  let ctx = "AgentMessageDisplay" in
  let* () =
    no_duplicate_item_fields_early_r ctx j
      [ "mode"; "version"; "annotation"; "trustedContacts"; "replacement";
        "reason" ]
  in
  let* version =
    let* v = P.req_field_r ctx j "version" in
    match J.as_int v with
    | Some i when i >= 0 && i <= 255 ->
        agent_message_display_version_of_int i
    | _ -> Error "unsupported answer display version"
  in
  let* mode = P.req_string_r ctx j "mode" in
  match mode with
  | "show" ->
      let* annotation = opt_typed_item_r j "annotation" answer_annotation_of_json in
      let* trusted_contacts =
        P.req_enum_r ctx j "trustedContacts" (function
          | "check" -> Some Trusted_check
          | "skip" -> Some Trusted_skip
          | _ -> None)
      in
      Ok (Display_show { version; annotation; trusted_contacts })
  | "hide" -> (
      let* replacement = P.req_field_r ctx j "replacement" in
      let* () =
        no_duplicate_item_fields_early_r "AnswerReplacement" replacement
          [ "kind" ]
      in
      match J.opt_string replacement "kind" with
      | Some "wellbeingPromptHelpline" ->
          Ok
            (Display_hide
               { version; replacement = Replacement_wellbeing_prompt_helpline })
      | _ -> Error "agent_message_display hide: unknown replacement")
  | "block" ->
      let* reason_json = P.req_field_r ctx j "reason" in
      let* reason = block_reason_of_json reason_json in
      Ok (Display_block { version; reason })
  | other -> Error (Printf.sprintf "unknown display mode: %s" other)

type prompt_wellbeing_result = {
  pwr_input_item_id : string;
  (* BTreeMap<String, Number>: source text kept, sorted by key *)
  pwr_scores : (string * string) list;
  pwr_labels : string list;
}

let prompt_wellbeing_result_to_json r =
  J.obj
    [
      ("inputItemId", J.some (J.String r.pwr_input_item_id));
      ( "scores",
        J.some
          (J.Object
             (List.map (fun (k, v) -> (k, J.Number v)) r.pwr_scores)) );
      ( "labels",
        J.some (J.Array (List.map (fun s -> J.String s) r.pwr_labels)) );
    ]

(* Strict serde form (round 73): inputItemId / scores /
   labels are required; scores is a BTreeMap<String, Number>
   (a non-number value errors, duplicate keys are map
   last-wins, keys sorted), labels a strict string list.
   StoredModeration drops the whole list on any error. *)
let prompt_wellbeing_result_of_json j =
  let ctx = "PromptWellbeingResult" in
  let* () =
    no_duplicate_item_fields_early_r ctx j
      [ "inputItemId"; "scores"; "labels" ]
  in
  let* pwr_input_item_id = P.req_string_r ctx j "inputItemId" in
  let* pwr_scores =
    let* scores = P.req_field_r ctx j "scores" in
    match scores with
    | J.Object fields ->
        let* entries =
          P.map_result
            (fun (k, v) ->
              match v with
              | J.Number n -> Ok (k, n)
              | _ -> Error (ctx ^ ".scores: expected number map"))
            fields
        in
        Ok
          (entries
          |> List.fold_left
               (fun acc (k, v) ->
                 (k, v) :: List.filter (fun (k2, _) -> k2 <> k) acc)
               []
          |> List.sort (fun (a, _) (b, _) -> String.compare a b))
    | _ -> Error (ctx ^ ".scores: expected object")
  in
  let* pwr_labels = P.req_string_list_r ctx j "labels" in
  Ok { pwr_input_item_id; pwr_scores; pwr_labels }

(* AgentMessageModeration: decode via StoredModeration, fail-closed --
   an unreadable display instruction leaves the answer restricted
   (moderated || (has_display && display is None)); an invalid
   wellbeing result is dropped, never clearing the block. *)
type agent_message_moderation = {
  amm_prompt_wellbeing_results : prompt_wellbeing_result list option;
  amm_moderated : bool;
  amm_display : agent_message_display option;
}

let agent_message_moderation_to_json m =
  J.obj
    [
      ( "promptWellbeingResults",
        J.opt
          (fun xs -> J.Array (List.map prompt_wellbeing_result_to_json xs))
          m.amm_prompt_wellbeing_results );
      ("moderated", J.some (J.Bool m.amm_moderated));
      ("display", J.opt agent_message_display_to_json m.amm_display);
    ]

(* Strict StoredModeration form (round 73): moderated is a
   required bool -- a missing / wrong-typed flag is a decode
   error, never read as unmoderated; display /
   promptWellbeingResults stay fail-closed Values above. *)
let agent_message_moderation_of_json j =
  let ctx = "AgentMessageModeration" in
  let* () =
    no_duplicate_item_fields_early_r ctx j
      [ "moderated"; "display"; "promptWellbeingResults" ]
  in
  let* moderated = req_bool_item_r ctx j "moderated" in
  let display_value = J.find "display" j in
  let has_display =
    match display_value with Some J.Null | None -> false | Some _ -> true
  in
  let display =
    match display_value with
    | Some (J.Object _ as d) -> (
        match agent_message_display_of_json d with Ok x -> Some x | Error _ -> None)
    | _ -> None
  in
  let results =
    match J.find "promptWellbeingResults" j with
    | Some (J.Array xs) ->
        let decoded =
          List.map prompt_wellbeing_result_of_json xs
        in
        if List.exists (function Error _ -> true | Ok _ -> false) decoded then None
        else
          Some
            (List.filter_map (function Ok x -> Some x | Error _ -> None) decoded)
    | _ -> None
  in
  Ok
    {
      amm_prompt_wellbeing_results = results;
      amm_moderated = moderated || (has_display && display = None);
      amm_display = display;
    }

(* TargetedAnswerModeration (protocol.rs): stored shape flattens the
   moderation decision next to item_id. *)
type targeted_answer_moderation = {
  tam_prompt_wellbeing_results : prompt_wellbeing_result list option;
  tam_item_id : string;
  tam_moderated : bool;
  tam_display : agent_message_display option;
}

let targeted_answer_moderation_to_json t =
  J.obj
    [
      ( "promptWellbeingResults",
        J.opt
          (fun xs -> J.Array (List.map prompt_wellbeing_result_to_json xs))
          t.tam_prompt_wellbeing_results );
      ("item_id", J.some (J.String t.tam_item_id));
      ("moderated", J.some (J.Bool t.tam_moderated));
      ("display", J.opt agent_message_display_to_json t.tam_display);
    ]

(* Strict form (round 73): item_id is required next to the
   flattened StoredModeration decision, never fabricated. *)
let targeted_answer_moderation_of_json j =
  let ctx = "TargetedAnswerModeration" in
  let* () =
    no_duplicate_item_fields_early_r ctx j
      [ "item_id"; "moderated"; "display"; "promptWellbeingResults" ]
  in
  let* tam_item_id = P.req_string_r ctx j "item_id" in
  let* m = agent_message_moderation_of_json j in
  Ok
    {
      tam_prompt_wellbeing_results = m.amm_prompt_wellbeing_results;
      tam_item_id;
      tam_moderated = m.amm_moderated;
      tam_display = m.amm_display;
    }

(* ---------- items.rs scalar enums ------------------------------------- *)

type function_call_output_kind =
  | Fco_kind_tool_result
  | Fco_kind_delegation
  | Fco_kind_automation

let function_call_output_kind_to_string = function
  | Fco_kind_tool_result -> "toolResult"
  | Fco_kind_delegation -> "delegation"
  | Fco_kind_automation -> "automation"

let function_call_output_kind_of_string = function
  | "toolResult" -> Some Fco_kind_tool_result
  | "delegation" -> Some Fco_kind_delegation
  | "automation" -> Some Fco_kind_automation
  | _ -> None

let function_call_output_kind_is_prompt = function
  | Fco_kind_tool_result -> false
  | Fco_kind_delegation | Fco_kind_automation -> true

type agent_message_content = Agent_content_text of { text : string }

type agent_message_delivery = Delivery_async

let agent_message_delivery_to_string = function Delivery_async -> "async"

type async_user_input_question = {
  auiq_title : string;
  auiq_options : string list option;
}

let async_user_input_question_to_json q =
  J.obj
    [
      ("title", J.some (J.String q.auiq_title));
      ( "options",
        J.some
          (match q.auiq_options with
           | None -> J.Null
           | Some xs -> J.Array (List.map (fun s -> J.String s) xs)) );
    ]

(* Strict serde form (round 73): deny_unknown_fields
   upstream, title required, options a strict Option string
   list (absent-or-null None, never element-dropping). *)
let async_user_input_question_of_json j =
  let ctx = "AsyncUserInputQuestion" in
  let* () =
    match j with
    | J.Object fields ->
        if
          List.exists
            (fun (k, _) -> k <> "title" && k <> "options")
            fields
        then Error (ctx ^ ": unknown field")
        else Ok ()
    | _ -> Error (ctx ^ ": expected object")
  in
  let* () = no_duplicate_item_fields_early_r ctx j [ "title"; "options" ] in
  let* auiq_title = P.req_string_r ctx j "title" in
  let* auiq_options =
    match J.find "options" j with
    | None | Some J.Null -> Ok None
    | Some _ ->
        let* xs = P.req_string_list_r ctx j "options" in
        Ok (Some xs)
  in
  Ok { auiq_title; auiq_options }

type message_file_environment = {
  mfe_environment_id : string;
  mfe_cwd : P.legacy_app_path_string option;
  mfe_workspace_roots : P.legacy_app_path_string list;
}

let message_file_environment_to_json e =
  J.obj
    [
      ("environmentId", J.some (J.String e.mfe_environment_id));
      ( "cwd",
        J.some (match e.mfe_cwd with None -> J.Null | Some s -> J.String s) );
      ( "workspaceRoots",
        J.some (J.Array (List.map (fun s -> J.String s) e.mfe_workspace_roots)) );
    ]

(* Strict serde form (round 73): environmentId /
   workspaceRoots required, cwd a defaulted Option whose
   present wrong type errors instead of clearing. *)
let message_file_environment_of_json j =
  let ctx = "MessageFileEnvironment" in
  let* () =
    no_duplicate_item_fields_early_r ctx j
      [ "environmentId"; "cwd"; "workspaceRoots" ]
  in
  let* mfe_environment_id = P.req_string_r ctx j "environmentId" in
  let* mfe_cwd = P.default_opt_string_r ctx j "cwd" in
  let* mfe_workspace_roots = P.req_string_list_r ctx j "workspaceRoots" in
  Ok { mfe_environment_id; mfe_cwd; mfe_workspace_roots }

type agent_message_format = Format_intelligent_ui | Format_unknown

let agent_message_format_to_string = function
  | Format_intelligent_ui -> "intelligent_ui"
  | Format_unknown -> "unknown"

let agent_message_format_of_string = function
  | "intelligent_ui" -> Format_intelligent_ui
  | _ -> Format_unknown (* serde(other) *)

type rendered_agent_message = { ram_markdown : string option }

type command_execution_status =
  | Cmd_in_progress
  | Cmd_completed
  | Cmd_failed
  | Cmd_declined

let command_execution_status_to_string = function
  | Cmd_in_progress -> "in_progress"
  | Cmd_completed -> "completed"
  | Cmd_failed -> "failed"
  | Cmd_declined -> "declined"

let command_execution_status_of_string = function
  | "in_progress" -> Some Cmd_in_progress
  | "completed" -> Some Cmd_completed
  | "failed" -> Some Cmd_failed
  | "declined" -> Some Cmd_declined
  | _ -> None

let command_execution_status_of_exec_status = function
  | P.Exec_status_completed -> Cmd_completed
  | P.Exec_status_failed -> Cmd_failed
  | P.Exec_status_declined -> Cmd_declined

type dynamic_tool_call_status =
  | Dyn_in_progress
  | Dyn_completed
  | Dyn_failed

let dynamic_tool_call_status_to_string = function
  | Dyn_in_progress -> "in_progress"
  | Dyn_completed -> "completed"
  | Dyn_failed -> "failed"

let dynamic_tool_call_status_of_string = function
  | "in_progress" -> Some Dyn_in_progress
  | "completed" -> Some Dyn_completed
  | "failed" -> Some Dyn_failed
  | _ -> None

type collab_agent_tool =
  | Collab_spawn_agent
  | Collab_send_input
  | Collab_resume_agent
  | Collab_wait
  | Collab_close_agent
  | Collab_send_message
  | Collab_followup_task
  | Collab_interrupt_agent
  | Collab_list_agents

let collab_agent_tool_to_string = function
  | Collab_spawn_agent -> "spawn_agent"
  | Collab_send_input -> "send_input"
  | Collab_resume_agent -> "resume_agent"
  | Collab_wait -> "wait"
  | Collab_close_agent -> "close_agent"
  | Collab_send_message -> "send_message"
  | Collab_followup_task -> "followup_task"
  | Collab_interrupt_agent -> "interrupt_agent"
  | Collab_list_agents -> "list_agents"

let collab_agent_tool_of_string = function
  | "spawn_agent" -> Some Collab_spawn_agent
  | "send_input" -> Some Collab_send_input
  | "resume_agent" -> Some Collab_resume_agent
  | "wait" -> Some Collab_wait
  | "close_agent" -> Some Collab_close_agent
  | "send_message" -> Some Collab_send_message
  | "followup_task" -> Some Collab_followup_task
  | "interrupt_agent" -> Some Collab_interrupt_agent
  | "list_agents" -> Some Collab_list_agents
  | _ -> None

type collab_agent_tool_call_status =
  | Collab_in_progress
  | Collab_completed
  | Collab_failed
  | Collab_interrupted

let collab_agent_tool_call_status_to_string = function
  | Collab_in_progress -> "in_progress"
  | Collab_completed -> "completed"
  | Collab_failed -> "failed"
  | Collab_interrupted -> "interrupted"

let collab_agent_tool_call_status_of_string = function
  | "in_progress" -> Some Collab_in_progress
  | "completed" -> Some Collab_completed
  | "failed" -> Some Collab_failed
  | "interrupted" -> Some Collab_interrupted
  | _ -> None

type mcp_tool_call_status = Mcp_in_progress | Mcp_completed | Mcp_failed

let mcp_tool_call_status_to_string = function
  | Mcp_in_progress -> "inProgress"
  | Mcp_completed -> "completed"
  | Mcp_failed -> "failed"

let mcp_tool_call_status_of_string = function
  | "inProgress" -> Some Mcp_in_progress
  | "completed" -> Some Mcp_completed
  | "failed" -> Some Mcp_failed
  | _ -> None

type mcp_tool_call_error = { mtce_message : string }

(* ModelInvocationContext: in-process analytics labels, serde(skip)
   wherever carried *)
type model_invocation_context = {
  mic_model_slug : string;
  mic_reasoning_effort : string option;
}

(* is_safe_plugin_relative_path (items.rs) *)
let is_safe_plugin_relative_path path =
  path <> ""
  && path.[0] <> '/'
  && not (String.contains path '\\')
  && List.for_all
       (fun component ->
         component <> "" && component <> "." && component <> ".."
         && not
              (String.length component >= 2
               && component.[1] = ':'
               && ((component.[0] >= 'a' && component.[0] <= 'z')
                   || (component.[0] >= 'A' && component.[0] <= 'Z'))))
       (String.split_on_char '/' path)

(* SandboxType (sandbox.rs; metric tags verbatim) *)
type sandbox_type =
  | Sandbox_none
  | Sandbox_macos_seatbelt
  | Sandbox_linux_seccomp
  | Sandbox_windows_restricted_token
  | Sandbox_windows_mxc

let sandbox_type_metric_tag = function
  | Sandbox_none -> "none"
  | Sandbox_macos_seatbelt -> "seatbelt"
  | Sandbox_linux_seccomp -> "seccomp"
  | Sandbox_windows_restricted_token -> "windows_sandbox"
  | Sandbox_windows_mxc -> "windows_mxc"

(* SandboxType serde rename_all = "camelCase" (sandbox.rs; round 30
   variant wire census: only the metric tags were bodied). *)
let sandbox_type_to_wire = function
  | Sandbox_none -> "none"
  | Sandbox_macos_seatbelt -> "macosSeatbelt"
  | Sandbox_linux_seccomp -> "linuxSeccomp"
  | Sandbox_windows_restricted_token -> "windowsRestrictedToken"
  | Sandbox_windows_mxc -> "windowsMxc"

let sandbox_type_of_wire = function
  | "none" -> Ok Sandbox_none
  | "macosSeatbelt" -> Ok Sandbox_macos_seatbelt
  | "linuxSeccomp" -> Ok Sandbox_linux_seccomp
  | "windowsRestrictedToken" -> Ok Sandbox_windows_restricted_token
  | "windowsMxc" -> Ok Sandbox_windows_mxc
  | other ->
      Error
        (Printf.sprintf
           "unknown variant `%s`, expected one of `none`, \
            `macosSeatbelt`, `linuxSeccomp`, \
            `windowsRestrictedToken`, `windowsMxc`"
           other)

(* SandboxOverride (sandbox.rs, camelCase, default NoOverride):
   controller decision overriding normal sandbox selection. *)
type sandbox_override =
  | Override_none
  | Override_escalated_with_restrictions
  | Override_bypass_first_attempt

let sandbox_override_default = Override_none

let sandbox_override_is_no_override = function
  | Override_none -> true
  | Override_escalated_with_restrictions | Override_bypass_first_attempt ->
      false

let sandbox_override_to_wire = function
  | Override_none -> "noOverride"
  | Override_escalated_with_restrictions ->
      "escalatedSandboxWithRestrictions"
  | Override_bypass_first_attempt -> "bypassSandboxFirstAttempt"

let sandbox_override_of_wire = function
  | "noOverride" -> Ok Override_none
  | "escalatedSandboxWithRestrictions" ->
      Ok Override_escalated_with_restrictions
  | "bypassSandboxFirstAttempt" -> Ok Override_bypass_first_attempt
  | other ->
      Error
        (Printf.sprintf
           "unknown variant `%s`, expected one of `noOverride`, \
            `escalatedSandboxWithRestrictions`, \
            `bypassSandboxFirstAttempt`"
           other)

(* ---------- item structs ---------------------------------------------- *)

type user_message_item = {
  umi_id : string;
  umi_client_id : string option;
  umi_content : Models.user_input list;
}

type function_call_output_item = {
  fcoi_id : string;
  fcoi_name : string;
  fcoi_namespace : string option;
  fcoi_kind : function_call_output_kind option;
  fcoi_is_steer : bool;
  fcoi_output : Models.function_call_output_body;
}

type hook_prompt_fragment = {
  hpf_text : string;
  hpf_hook_run_id : string;
  (* metadata: serde(skip) upstream, persisted on the ResponseItem *)
  hpf_metadata : Models.content_item_metadata;
}

type hook_prompt_item = {
  hpi_id : string;
  hpi_fragments : hook_prompt_fragment list;
}

type agent_message_item = {
  ami_moderation : agent_message_moderation option;
  ami_id : string;
  ami_content : agent_message_content list;
  ami_phase : Models.message_phase option;
  ami_memory_citation : P.memory_citation option;
  ami_delivery : agent_message_delivery option;
  ami_questions : async_user_input_question list option;
  ami_file_environment : message_file_environment option;
  (* content_format / rendering: serde(skip) upstream *)
  ami_content_format : agent_message_format option;
  ami_rendering : rendered_agent_message option;
}

type entered_review_mode_item = {
  ermi_id : string;
  ermi_target : P.review_target;
  ermi_user_facing_hint : string;
}

type exited_review_mode_item = {
  exrmi_id : string;
  exrmi_review_output : P.review_output_event option;
}

type plan_item = { pi_id : string; pi_text : string }

type reasoning_item = {
  ri_id : string;
  ri_summary_text : string list;
  ri_raw_content : string list;
}

type command_execution_item = {
  (* sandbox_type / executor_environment_id / model_context:
     serde(skip) upstream, live analytics only *)
  cei_sandbox_type : sandbox_type option;
  cei_executor_environment_id : string option;
  cei_model_context : model_invocation_context option;
  cei_id : string;
  cei_plugin_id : string option;
  cei_script_path : string option;
  cei_process_id : string option;
  cei_command : string list;
  cei_cwd : P.path_uri;
  cei_parsed_cmd : Approvals.parsed_command list;
  cei_source : P.exec_command_source;
  cei_interaction_input : string option;
  cei_status : command_execution_status;
  cei_aggregated_output : string option;
  cei_exit_code : int64 option;
  cei_duration : P.duration option;
}

type dynamic_tool_call_item = {
  dtci_id : string;
  dtci_namespace : string option;
  dtci_tool : string;
  dtci_arguments : J.t; (* upstream Value *)
  dtci_status : dynamic_tool_call_status;
  dtci_content_items : P.dynamic_tool_call_output_content_item list option;
  dtci_success : bool option;
  dtci_error : string option;
  dtci_duration : P.duration option;
}

type collab_agent_tool_call_item = {
  catci_id : string;
  catci_tool : collab_agent_tool;
  catci_status : collab_agent_tool_call_status;
  catci_sender_thread_id : string;
  catci_receiver_thread_ids : string list;
  catci_receiver_agents : P.collab_agent_ref list;
  catci_prompt : string option;
  catci_model : string option;
  catci_reasoning_effort : Cfg.reasoning_effort option;
  catci_agents_states : P.agent_statuses;
}

type sub_agent_activity_item = {
  saai_model : string option;
  saai_reasoning_effort : Cfg.reasoning_effort option;
  saai_id : string;
  saai_kind : P.sub_agent_activity_kind;
  saai_agent_thread_id : string;
  saai_agent_path : string;
}

type web_search_item = {
  wsi_id : string;
  wsi_query : string;
  wsi_action : Models.web_search_action;
  wsi_results : J.t list option; (* upstream Option<Vec<Value>> *)
}

type image_view_item = {
  ivi_id : string;
  ivi_path : P.path_uri;
  ivi_environment_id : string option;
}

type image_generation_item = {
  igi_id : string;
  igi_status : string;
  igi_revised_prompt : string option;
  igi_result : string;
  igi_saved_path : string option;
}

type file_change_item = {
  fci_id : string;
  fci_changes : P.file_changes;
  fci_environment_cwd : P.registered_path option;
  fci_status : P.patch_apply_status option;
  fci_auto_approved : bool option;
  fci_stdout : string option;
  fci_stderr : string option;
}

(* McpToolCallItem is rename_all camelCase upstream *)
type mcp_tool_call_item = {
  mtci_id : string;
  mtci_server : string;
  mtci_environment_id : string option;
  mtci_tool : string;
  mtci_arguments : J.t; (* upstream Value *)
  mtci_connector_id : string option;
  mtci_mcp_app_resource_uri : string option;
  mtci_mcp_app_ui : P.mcp_app_ui option;
  mtci_link_id : string option;
  mtci_app_name : string option;
  mtci_action_name : string option;
  mtci_plugin_id : string option;
  mtci_read_only_hint : bool option;
  mtci_status : mcp_tool_call_status;
  mtci_result : P.call_tool_result option;
  mtci_error : mcp_tool_call_error option;
  mtci_duration : P.duration option;
}

type context_compaction_item = { cci_id : string }

type turn_item =
  | Item_user_message of user_message_item
  | Item_function_call_output of function_call_output_item
  | Item_hook_prompt of hook_prompt_item
  | Item_agent_message of agent_message_item
  | Item_plan of plan_item
  | Item_reasoning of reasoning_item
  | Item_command_execution of command_execution_item
  | Item_dynamic_tool_call of dynamic_tool_call_item
  | Item_collab_agent_tool_call of collab_agent_tool_call_item
  | Item_sub_agent_activity of sub_agent_activity_item
  | Item_web_search of web_search_item
  | Item_extension of P.extension_item
  | Item_image_view of image_view_item
  | Item_image_generation of image_generation_item
  | Item_entered_review_mode of entered_review_mode_item
  | Item_exited_review_mode of exited_review_mode_item
  | Item_file_change of file_change_item
  | Item_mcp_tool_call of mcp_tool_call_item
  | Item_context_compaction of context_compaction_item

let turn_item_kinds =
  [
    "UserMessage"; "FunctionCallOutput"; "HookPrompt"; "AgentMessage"; "Plan";
    "Reasoning"; "CommandExecution"; "DynamicToolCall"; "CollabAgentToolCall";
    "SubAgentActivity"; "WebSearch"; "ImageView"; "Extension";
    "ImageGeneration"; "EnteredReviewMode"; "ExitedReviewMode"; "FileChange";
    "McpToolCall"; "ContextCompaction";
  ]

let turn_item_id = function
  | Item_user_message i -> i.umi_id
  | Item_function_call_output i -> i.fcoi_id
  | Item_hook_prompt i -> i.hpi_id
  | Item_agent_message i -> i.ami_id
  | Item_plan i -> i.pi_id
  | Item_reasoning i -> i.ri_id
  | Item_command_execution i -> i.cei_id
  | Item_dynamic_tool_call i -> i.dtci_id
  | Item_collab_agent_tool_call i -> i.catci_id
  | Item_sub_agent_activity i -> i.saai_id
  | Item_web_search i -> i.wsi_id
  | Item_extension i -> P.extension_item_id i
  | Item_image_view i -> i.ivi_id
  | Item_image_generation i -> i.igi_id
  | Item_entered_review_mode i -> i.ermi_id
  | Item_exited_review_mode i -> i.exrmi_id
  | Item_file_change i -> i.fci_id
  | Item_mcp_tool_call i -> i.mtci_id
  | Item_context_compaction i -> i.cci_id

let new_item_id () = Ids.new_uuid_v7 ()
let context_compaction_item_new () = { cci_id = new_item_id () }

(* ---------- item codecs ----------------------------------------------- *)

let user_message_item_fields i =
  [
    ("id", J.some (J.String i.umi_id));
    opt_str_field "client_id" i.umi_client_id;
    ( "content",
      J.some (J.Array (List.map Models.user_input_to_json i.umi_content)) );
  ]

(* Strict serde form (round 73): id / content required,
   client_id a defaulted Option, duplicate known fields
   (including the type tag) error, unknown fields ignored. *)
let user_message_item_of_json j =
  let ctx = "UserMessageItem" in
  let* () =
    no_duplicate_item_fields_early_r ctx j
      [ "type"; "id"; "client_id"; "content" ]
  in
  let* umi_id = P.req_string_r ctx j "id" in
  let* umi_client_id = P.default_opt_string_r ctx j "client_id" in
  let* content = P.req_field_r ctx j "content" in
  let* umi_content =
    match content with
    | J.Array xs -> P.map_result Models.user_input_of_json xs
    | _ -> Error (ctx ^ ".content: expected array")
  in
  Ok { umi_id; umi_client_id; umi_content }

let function_call_output_item_fields i =
  [
    ("id", J.some (J.String i.fcoi_id));
    ("name", J.some (J.String i.fcoi_name));
    opt_str_field "namespace" i.fcoi_namespace;
    ( "kind",
      J.opt
        (fun k -> J.String (function_call_output_kind_to_string k))
        i.fcoi_kind );
    ("is_steer", if i.fcoi_is_steer then J.some (J.Bool true) else None);
    ( "output",
      J.some
        (Models.fco_payload_to_json
           { Models.body = i.fcoi_output; success = None }) );
  ]

(* Strict serde form (round 73): id / name / output
   required (a missing output is not an empty success),
   namespace / kind defaulted Options with a closed kind
   enum, is_steer a serde(default) bool. *)
let function_call_output_item_of_json j =
  let ctx = "FunctionCallOutputItem" in
  let* () =
    no_duplicate_item_fields_early_r ctx j
      [ "type"; "id"; "name"; "namespace"; "kind"; "is_steer"; "output" ]
  in
  let* fcoi_id = P.req_string_r ctx j "id" in
  let* fcoi_name = P.req_string_r ctx j "name" in
  let* fcoi_namespace = P.default_opt_string_r ctx j "namespace" in
  let* fcoi_kind =
    default_opt_enum_item_early_r ctx j "kind"
      function_call_output_kind_of_string
  in
  let* fcoi_is_steer = default_bool_item_r ctx j "is_steer" in
  let* output = P.req_field_r ctx j "output" in
  let* payload = Models.fco_payload_of_json output in
  Ok
    {
      fcoi_id;
      fcoi_name;
      fcoi_namespace;
      fcoi_kind;
      fcoi_is_steer;
      fcoi_output = payload.Models.body;
    }

let hook_prompt_fragment_to_json f =
  J.obj
    [
      ("text", J.some (J.String f.hpf_text));
      ("hookRunId", J.some (J.String f.hpf_hook_run_id));
    ]

(* Strict serde form (round 73): text / hookRunId required;
   metadata is serde(skip), ignored on input. *)
let hook_prompt_fragment_of_json j =
  let ctx = "HookPromptFragment" in
  let* () = no_duplicate_item_fields_early_r ctx j [ "text"; "hookRunId" ] in
  let* hpf_text = P.req_string_r ctx j "text" in
  let* hpf_hook_run_id = P.req_string_r ctx j "hookRunId" in
  Ok
    {
      hpf_text;
      hpf_hook_run_id;
      hpf_metadata = { Models.provenance = Models.Provenance_unknown };
    }

let hook_prompt_item_fields i =
  [
    ("id", J.some (J.String i.hpi_id));
    ( "fragments",
      J.some (J.Array (List.map hook_prompt_fragment_to_json i.hpi_fragments)) );
  ]

(* Strict serde form (round 73): id / fragments required,
   malformed fragments error instead of dropping. *)
let hook_prompt_item_of_json j =
  let ctx = "HookPromptItem" in
  let* () =
    no_duplicate_item_fields_early_r ctx j [ "type"; "id"; "fragments" ]
  in
  let* hpi_id = P.req_string_r ctx j "id" in
  let* fragments = P.req_field_r ctx j "fragments" in
  let* hpi_fragments =
    match fragments with
    | J.Array xs -> P.map_result hook_prompt_fragment_of_json xs
    | _ -> Error (ctx ^ ".fragments: expected array")
  in
  Ok { hpi_id; hpi_fragments }

let agent_message_item_fields i =
  [
    ("moderation", J.opt agent_message_moderation_to_json i.ami_moderation);
    ("id", J.some (J.String i.ami_id));
    ( "content",
      J.some
        (J.Array
           (List.map
              (fun (Agent_content_text { text }) ->
                J.obj
                  [
                    ("type", J.some (J.String "Text"));
                    ("text", J.some (J.String text));
                  ])
              i.ami_content)) );
    ( "phase",
      J.opt
        (fun p -> J.String (Models.message_phase_to_string p))
        i.ami_phase );
    ("memory_citation", J.opt P.memory_citation_to_json i.ami_memory_citation);
    ( "delivery",
      J.opt
        (fun d -> J.String (agent_message_delivery_to_string d))
        i.ami_delivery );
    ( "questions",
      J.opt
        (fun xs -> J.Array (List.map async_user_input_question_to_json xs))
        i.ami_questions );
    ( "file_environment",
      J.opt message_file_environment_to_json i.ami_file_environment );
  ]

(* Strict serde form (round 73): id / content required,
   content elements are the internally tagged Text variant
   with required text, phase / delivery are defaulted
   Options with closed enums, and the nested moderation /
   memory_citation / questions / file_environment payloads
   parse strictly or error -- never dropped or cleared.
   content_format / rendering are serde(skip), ignored. *)
let agent_message_item_of_json j =
  let ctx = "AgentMessageItem" in
  let* () =
    no_duplicate_item_fields_early_r ctx j
      [ "type"; "moderation"; "id"; "content"; "phase"; "memory_citation";
        "delivery"; "questions"; "file_environment" ]
  in
  let* ami_moderation =
    opt_typed_item_r j "moderation" agent_message_moderation_of_json
  in
  let* ami_id = P.req_string_r ctx j "id" in
  let* content = P.req_field_r ctx j "content" in
  let* ami_content =
    match content with
    | J.Array xs ->
        P.map_result
          (fun c ->
            let cctx = "AgentMessageContent" in
            let* () =
              no_duplicate_item_fields_early_r cctx c [ "type"; "text" ]
            in
            let* tag = P.req_string_r cctx c "type" in
            match tag with
            | "Text" ->
                let* text = P.req_string_r cctx c "text" in
                Ok (Agent_content_text { text })
            | other ->
                Error
                  (Printf.sprintf "%s: unknown variant `%s`" cctx other))
          xs
    | _ -> Error (ctx ^ ".content: expected array")
  in
  let* ami_phase =
    default_opt_enum_item_early_r ctx j "phase"
      Models.message_phase_of_string
  in
  let* ami_memory_citation =
    opt_typed_item_r j "memory_citation" P.memory_citation_of_json
  in
  let* ami_delivery =
    default_opt_enum_item_early_r ctx j "delivery" (function
      | "async" -> Some Delivery_async
      | _ -> None)
  in
  let* ami_questions =
    match J.find "questions" j with
    | None | Some J.Null -> Ok None
    | Some (J.Array xs) ->
        let* qs = P.map_result async_user_input_question_of_json xs in
        Ok (Some qs)
    | Some _ -> Error (ctx ^ ".questions: expected array")
  in
  let* ami_file_environment =
    opt_typed_item_r j "file_environment" message_file_environment_of_json
  in
  Ok
    {
      ami_moderation;
      ami_id;
      ami_content;
      ami_phase;
      ami_memory_citation;
      ami_delivery;
      ami_questions;
      ami_file_environment;
      ami_content_format = None;
      ami_rendering = None;
    }

let plan_item_fields i =
  [ ("id", J.some (J.String i.pi_id)); ("text", J.some (J.String i.pi_text)) ]

let reasoning_item_fields i =
  [
    ("id", J.some (J.String i.ri_id));
    ( "summary_text",
      J.some (J.Array (List.map (fun s -> J.String s) i.ri_summary_text)) );
    ( "raw_content",
      J.some (J.Array (List.map (fun s -> J.String s) i.ri_raw_content)) );
  ]

let command_execution_item_fields i =
  [
    ("id", J.some (J.String i.cei_id));
    opt_str_field "plugin_id" i.cei_plugin_id;
    opt_str_field "script_path" i.cei_script_path;
    opt_str_field "process_id" i.cei_process_id;
    ( "command",
      J.some (J.Array (List.map (fun s -> J.String s) i.cei_command)) );
    ("cwd", J.some (J.String (P.path_uri_to_string i.cei_cwd)));
    ( "parsed_cmd",
      J.some (J.Array (List.map Approvals.parsed_command_to_json i.cei_parsed_cmd)) );
    ("source", J.some (J.String (P.exec_command_source_to_string i.cei_source)));
    opt_str_field "interaction_input" i.cei_interaction_input;
    ( "status",
      J.some (J.String (command_execution_status_to_string i.cei_status)) );
    opt_str_field "aggregated_output" i.cei_aggregated_output;
    opt_i64_field "exit_code" i.cei_exit_code;
    ("duration", J.opt P.duration_to_json i.cei_duration);
  ]

(* Strict serde form (round 84): id / command / cwd /
   parsed_cmd / source / status required with closed enums,
   cwd a strict PathUri, parsed_cmd elements strict, exit_code
   i32, duration strict; sandbox_type /
   executor_environment_id / model_context are serde(skip),
   ignored. *)
let command_execution_item_of_json j =
  let ctx = "CommandExecutionItem" in
  let* () =
    no_duplicate_item_fields_early_r ctx j
      [ "type"; "id"; "plugin_id"; "script_path"; "process_id"; "command";
        "cwd"; "parsed_cmd"; "source"; "interaction_input"; "status";
        "aggregated_output"; "exit_code"; "duration" ]
  in
  let* cei_id = P.req_string_r ctx j "id" in
  let* cei_plugin_id = P.default_opt_string_r ctx j "plugin_id" in
  let* cei_script_path = P.default_opt_string_r ctx j "script_path" in
  let* cei_process_id = P.default_opt_string_r ctx j "process_id" in
  let* cei_command = req_string_list_early_r ctx j "command" in
  let* cei_cwd = req_path_uri_early_r ctx j "cwd" in
  let* parsed_json = P.req_field_r ctx j "parsed_cmd" in
  let* cei_parsed_cmd =
    match parsed_json with
    | J.Array xs -> P.map_result Approvals.parsed_command_of_json xs
    | _ -> Error (ctx ^ ".parsed_cmd: expected array")
  in
  let* cei_source =
    P.req_enum_r ctx j "source" P.exec_command_source_of_string
  in
  let* cei_interaction_input =
    P.default_opt_string_r ctx j "interaction_input"
  in
  let* cei_status =
    P.req_enum_r ctx j "status" command_execution_status_of_string
  in
  let* cei_aggregated_output =
    P.default_opt_string_r ctx j "aggregated_output"
  in
  let* cei_exit_code = default_opt_i32_early_r ctx j "exit_code" in
  let* cei_duration = default_opt_duration_early_r j "duration" in
  Ok
    {
      cei_sandbox_type = None;
      cei_executor_environment_id = None;
      cei_model_context = None;
      cei_id;
      cei_plugin_id;
      cei_script_path;
      cei_process_id;
      cei_command;
      cei_cwd;
      cei_parsed_cmd;
      cei_source;
      cei_interaction_input;
      cei_status;
      cei_aggregated_output;
      cei_exit_code;
      cei_duration;
    }

let dynamic_tool_call_item_fields i =
  [
    ("id", J.some (J.String i.dtci_id));
    opt_str_field "namespace" i.dtci_namespace;
    ("tool", J.some (J.String i.dtci_tool));
    ("arguments", J.some i.dtci_arguments);
    ("status", J.some (J.String (dynamic_tool_call_status_to_string i.dtci_status)));
    ( "content_items",
      J.opt
        (fun xs ->
          J.Array (List.map P.dynamic_tool_call_output_content_item_to_json xs))
        i.dtci_content_items );
    ("success", J.opt J.bool i.dtci_success);
    opt_str_field "error" i.dtci_error;
    ("duration", J.opt P.duration_to_json i.dtci_duration);
  ]

(* Strict serde form (round 84): id / tool / arguments /
   status required (arguments an opaque Value, null included),
   content_items elements strict, success/error/duration
   wrong types error instead of clearing to None. *)
let dynamic_tool_call_item_of_json j =
  let ctx = "DynamicToolCallItem" in
  let* () =
    no_duplicate_item_fields_early_r ctx j
      [ "type"; "id"; "namespace"; "tool"; "arguments"; "status";
        "content_items"; "success"; "error"; "duration" ]
  in
  let* dtci_id = P.req_string_r ctx j "id" in
  let* dtci_namespace = P.default_opt_string_r ctx j "namespace" in
  let* dtci_tool = P.req_string_r ctx j "tool" in
  let* dtci_arguments = P.req_field_r ctx j "arguments" in
  let* dtci_status =
    P.req_enum_r ctx j "status" dynamic_tool_call_status_of_string
  in
  let* dtci_content_items =
    match J.find "content_items" j with
    | None | Some J.Null -> Ok None
    | Some (J.Array xs) ->
        let* items =
          P.map_result P.dynamic_tool_call_output_content_item_of_json_result
            xs
        in
        Ok (Some items)
    | Some _ -> Error (ctx ^ ".content_items: expected array")
  in
  let* dtci_success = default_opt_bool_early_r ctx j "success" in
  let* dtci_error = P.default_opt_string_r ctx j "error" in
  let* dtci_duration = default_opt_duration_early_r j "duration" in
  Ok
    {
      dtci_id;
      dtci_namespace;
      dtci_tool;
      dtci_arguments;
      dtci_status;
      dtci_content_items;
      dtci_success;
      dtci_error;
      dtci_duration;
    }

let collab_agent_tool_call_item_fields i =
  [
    ("id", J.some (J.String i.catci_id));
    ("tool", J.some (J.String (collab_agent_tool_to_string i.catci_tool)));
    ( "status",
      J.some (J.String (collab_agent_tool_call_status_to_string i.catci_status)) );
    ("sender_thread_id", J.some (J.String i.catci_sender_thread_id));
    ( "receiver_thread_ids",
      J.some (J.Array (List.map (fun s -> J.String s) i.catci_receiver_thread_ids)) );
    ( "receiver_agents",
      J.some (J.Array (List.map P.collab_agent_ref_to_json i.catci_receiver_agents)) );
    opt_str_field "prompt" i.catci_prompt;
    opt_str_field "model" i.catci_model;
    ("reasoning_effort", J.opt Cfg.reasoning_effort_to_json i.catci_reasoning_effort);
    ("agents_states", J.some (P.agent_statuses_to_json i.catci_agents_states));
  ]

(* Strict serde form (round 84; round 52 receiver_agents /
   agents_states strictness kept): id / tool / status /
   sender_thread_id required with closed enums, ThreadId
   fields are UUIDs, receiver lists and agents_states are
   serde(default), reasoning_effort strict. *)
let collab_agent_tool_call_item_of_json j =
  let ctx = "CollabAgentToolCallItem" in
  let* () =
    no_duplicate_item_fields_early_r ctx j
      [ "type"; "id"; "tool"; "status"; "sender_thread_id";
        "receiver_thread_ids"; "receiver_agents"; "prompt"; "model";
        "reasoning_effort"; "agents_states" ]
  in
  let* catci_id = P.req_string_r ctx j "id" in
  let* catci_tool = P.req_enum_r ctx j "tool" collab_agent_tool_of_string in
  let* catci_status =
    P.req_enum_r ctx j "status" collab_agent_tool_call_status_of_string
  in
  let* catci_sender_thread_id =
    req_thread_id_early_r ctx j "sender_thread_id"
  in
  let* catci_receiver_thread_ids =
    default_thread_id_list_early_r ctx j "receiver_thread_ids"
  in
  let* catci_receiver_agents =
    match J.find "receiver_agents" j with
    | None -> Ok []
    | Some (J.Array xs) -> P.map_result P.collab_agent_ref_of_json xs
    | Some _ -> Error (ctx ^ ".receiver_agents: expected array")
  in
  let* catci_prompt = P.default_opt_string_r ctx j "prompt" in
  let* catci_model = P.default_opt_string_r ctx j "model" in
  let* catci_reasoning_effort =
    default_opt_effort_early_r j "reasoning_effort"
  in
  let* catci_agents_states =
    match J.find "agents_states" j with
    | None -> Ok []
    | Some v -> P.agent_statuses_of_json v
  in
  Ok
    {
      catci_id;
      catci_tool;
      catci_status;
      catci_sender_thread_id;
      catci_receiver_thread_ids;
      catci_receiver_agents;
      catci_prompt;
      catci_model;
      catci_reasoning_effort;
      catci_agents_states;
    }

let sub_agent_activity_item_fields i =
  [
    ( "model",
      J.some (match i.saai_model with None -> J.Null | Some s -> J.String s) );
    ( "reasoning_effort",
      J.some
        (match i.saai_reasoning_effort with
         | None -> J.Null
         | Some e -> Cfg.reasoning_effort_to_json e) );
    ("id", J.some (J.String i.saai_id));
    ("kind", J.some (J.String (P.sub_agent_activity_kind_to_string i.saai_kind)));
    ("agent_thread_id", J.some (J.String i.saai_agent_thread_id));
    ("agent_path", J.some (J.String i.saai_agent_path));
  ]

(* Strict serde form (round 84): id / kind / agent_thread_id /
   agent_path required, kind a closed enum, agent_thread_id a
   UUID, agent_path validated as AgentPath; model /
   reasoning_effort are Options (absent or null is None). *)
let sub_agent_activity_item_of_json j =
  let ctx = "SubAgentActivityItem" in
  let* () =
    no_duplicate_item_fields_early_r ctx j
      [ "type"; "model"; "reasoning_effort"; "id"; "kind";
        "agent_thread_id"; "agent_path" ]
  in
  let* saai_model = P.default_opt_string_r ctx j "model" in
  let* saai_reasoning_effort =
    default_opt_effort_early_r j "reasoning_effort"
  in
  let* saai_id = P.req_string_r ctx j "id" in
  let* saai_kind =
    P.req_enum_r ctx j "kind" P.sub_agent_activity_kind_of_string
  in
  let* saai_agent_thread_id =
    req_thread_id_early_r ctx j "agent_thread_id"
  in
  let* agent_path = P.req_string_r ctx j "agent_path" in
  let* saai_agent_path =
    match P.agent_path_of_string_result agent_path with
    | Ok v -> Ok v
    | Error e -> Error (ctx ^ ".agent_path: " ^ e)
  in
  Ok
    {
      saai_model;
      saai_reasoning_effort;
      saai_id;
      saai_kind;
      saai_agent_thread_id;
      saai_agent_path;
    }

let web_search_item_fields i =
  [
    ("id", J.some (J.String i.wsi_id));
    ("query", J.some (J.String i.wsi_query));
    ("action", J.some (Models.web_search_action_to_json i.wsi_action));
    ("results", J.opt (fun xs -> J.Array xs) i.wsi_results);
  ]

(* Strict serde form (round 84): id / query / action
   required, action strict (serde(other) Other kept for
   unknown tags), results an Option array. *)
let web_search_item_of_json j =
  let ctx = "WebSearchItem" in
  let* () =
    no_duplicate_item_fields_early_r ctx j
      [ "type"; "id"; "query"; "action"; "results" ]
  in
  let* wsi_id = P.req_string_r ctx j "id" in
  let* wsi_query = P.req_string_r ctx j "query" in
  let* action_json = P.req_field_r ctx j "action" in
  let* wsi_action = Models.web_search_action_of_json action_json in
  let* wsi_results =
    match J.find "results" j with
    | None | Some J.Null -> Ok None
    | Some (J.Array xs) -> Ok (Some xs)
    | Some _ -> Error (ctx ^ ".results: expected array")
  in
  Ok { wsi_id; wsi_query; wsi_action; wsi_results }

let image_view_item_fields i =
  [
    ("id", J.some (J.String i.ivi_id));
    ("path", J.some (J.String (P.path_uri_to_string i.ivi_path)));
    opt_str_field "environment_id" i.ivi_environment_id;
  ]

let image_generation_item_fields i =
  [
    ("id", J.some (J.String i.igi_id));
    ("status", J.some (J.String i.igi_status));
    opt_str_field "revised_prompt" i.igi_revised_prompt;
    ("result", J.some (J.String i.igi_result));
    opt_str_field "saved_path" i.igi_saved_path;
  ]

let file_change_item_fields i =
  [
    ("id", J.some (J.String i.fci_id));
    ("changes", J.some (P.file_changes_to_json i.fci_changes));
    ("environment_cwd", J.opt P.registered_path_to_json i.fci_environment_cwd);
    ( "status",
      J.opt (fun s -> J.String (P.patch_apply_status_to_string s)) i.fci_status );
    ("auto_approved", J.opt J.bool i.fci_auto_approved);
    opt_str_field "stdout" i.fci_stdout;
    opt_str_field "stderr" i.fci_stderr;
  ]


(* Round 57 strict validators for the lenient TurnItem arms:
   serde-form errors instead of fabricated empty identity /
   dropped elements / degraded status. Option fields are
   missing-as-None upstream; only wrong types are errors. *)
let ( let* ) = Result.bind

let no_duplicate_item_fields_r ctx j keys =
  match j with
  | J.Object fields ->
      let rec go = function
        | [] -> Ok ()
        | key :: rest ->
            if List.length (List.filter (fun (k, _) -> k = key) fields) > 1
            then Error (Printf.sprintf "%s: duplicate field `%s`" ctx key)
            else go rest
      in
      go keys
  | _ -> Error (Printf.sprintf "%s: expected object" ctx)

let req_string_list_item_r ctx j key =
  match J.find key j with
  | None -> Error (Printf.sprintf "%s: missing field `%s`" ctx key)
  | Some (J.Array xs) ->
      if List.for_all (function J.String _ -> true | _ -> false) xs
      then Ok (List.map (function J.String x -> x | _ -> "") xs)
      else Error (Printf.sprintf "%s.%s: expected string array" ctx key)
  | Some _ -> Error (Printf.sprintf "%s.%s: expected array" ctx key)

let default_string_list_item_r ctx j key =
  match J.find key j with
  | None -> Ok []
  | Some _ -> req_string_list_item_r ctx j key

let default_opt_bool_item_r ctx j key =
  match J.find key j with
  | None | Some J.Null -> Ok None
  | Some (J.Bool b) -> Ok (Some b)
  | Some _ -> Error (Printf.sprintf "%s.%s: expected bool" ctx key)

let default_opt_enum_item_r ctx j key of_string =
  match J.find key j with
  | None | Some J.Null -> Ok None
  | Some (J.String v) -> (
      match of_string v with
      | Some x -> Ok (Some x)
      | None ->
          Error (Printf.sprintf "%s.%s: unknown variant `%s`" ctx key v))
  | Some _ -> Error (Printf.sprintf "%s.%s: expected string" ctx key)

let file_change_item_of_json j =
  let ctx = "FileChangeItem" in
  let* () =
    no_duplicate_item_fields_r ctx j
      [ "type"; "id"; "changes"; "environment_cwd"; "status";
        "auto_approved"; "stdout"; "stderr" ]
  in
  let* fci_id = P.req_string_r ctx j "id" in
  let* changes_json = P.req_field_r ctx j "changes" in
  let* fci_changes = P.file_changes_of_json_result changes_json in
  let* fci_environment_cwd =
    match J.find "environment_cwd" j with
    | None | Some J.Null -> Ok None
    | Some v -> (
        match P.registered_path_of_json v with
        | Ok x -> Ok (Some x)
        | Error e -> Error e)
  in
  let* fci_status =
    default_opt_enum_item_r ctx j "status" P.patch_apply_status_of_string
  in
  let* fci_auto_approved = default_opt_bool_item_r ctx j "auto_approved" in
  let* fci_stdout = P.default_opt_string_r ctx j "stdout" in
  let* fci_stderr = P.default_opt_string_r ctx j "stderr" in
  Ok
    {
      fci_id;
      fci_changes;
      fci_environment_cwd;
      fci_status;
      fci_auto_approved;
      fci_stdout;
      fci_stderr;
    }

let mcp_tool_call_item_fields i =
  [
    ("id", J.some (J.String i.mtci_id));
    ("server", J.some (J.String i.mtci_server));
    opt_str_field "environmentId" i.mtci_environment_id;
    ("tool", J.some (J.String i.mtci_tool));
    ("arguments", J.some i.mtci_arguments);
    opt_str_field "connectorId" i.mtci_connector_id;
    opt_str_field "mcpAppResourceUri" i.mtci_mcp_app_resource_uri;
    ("mcpAppUi", J.opt P.mcp_app_ui_to_json i.mtci_mcp_app_ui);
    opt_str_field "linkId" i.mtci_link_id;
    opt_str_field "appName" i.mtci_app_name;
    opt_str_field "actionName" i.mtci_action_name;
    opt_str_field "pluginId" i.mtci_plugin_id;
    ("readOnlyHint", J.opt J.bool i.mtci_read_only_hint);
    ("status", J.some (J.String (mcp_tool_call_status_to_string i.mtci_status)));
    ("result", J.opt P.call_tool_result_to_json i.mtci_result);
    ( "error",
      J.opt
        (fun e -> J.obj [ ("message", J.some (J.String e.mtce_message)) ])
        i.mtci_error );
    ("duration", J.opt P.duration_to_json i.mtci_duration);
  ]

let mcp_tool_call_item_of_json j =
  let ctx = "McpToolCallItem" in
  let* () =
    no_duplicate_item_fields_r ctx j
      [ "type"; "id"; "server"; "environmentId"; "tool"; "arguments";
        "connectorId"; "mcpAppResourceUri"; "mcpAppUi"; "linkId";
        "appName"; "actionName"; "pluginId"; "readOnlyHint"; "status";
        "result"; "error"; "duration" ]
  in
  let* mtci_id = P.req_string_r ctx j "id" in
  let* mtci_server = P.req_string_r ctx j "server" in
  let* mtci_environment_id = P.default_opt_string_r ctx j "environmentId" in
  let* mtci_tool = P.req_string_r ctx j "tool" in
  let* mtci_arguments = P.req_field_r ctx j "arguments" in
  let* mtci_connector_id = P.default_opt_string_r ctx j "connectorId" in
  let* mtci_mcp_app_resource_uri =
    P.default_opt_string_r ctx j "mcpAppResourceUri"
  in
  let* mtci_mcp_app_ui =
    match J.find "mcpAppUi" j with
    | None | Some J.Null -> Ok None
    | Some v -> (
        match P.mcp_app_ui_of_json v with
        | Ok x -> Ok (Some x)
        | Error e -> Error e)
  in
  let* mtci_link_id = P.default_opt_string_r ctx j "linkId" in
  let* mtci_app_name = P.default_opt_string_r ctx j "appName" in
  let* mtci_action_name = P.default_opt_string_r ctx j "actionName" in
  let* mtci_plugin_id = P.default_opt_string_r ctx j "pluginId" in
  let* mtci_read_only_hint = default_opt_bool_item_r ctx j "readOnlyHint" in
  let* mtci_status =
    P.req_enum_r ctx j "status" mcp_tool_call_status_of_string
  in
  let* mtci_result =
    match J.find "result" j with
    | None | Some J.Null -> Ok None
    | Some v -> (
        match P.call_tool_result_of_json_result v with
        | Ok x -> Ok (Some x)
        | Error e -> Error e)
  in
  let* mtci_error =
    match J.find "error" j with
    | None | Some J.Null -> Ok None
    | Some (J.Object _ as e) -> (
        match P.req_string_r "McpToolCallError" e "message" with
        | Ok mtce_message -> Ok (Some { mtce_message })
        | Error e -> Error e)
    | Some _ -> Error "McpToolCallItem.error: expected object"
  in
  let* mtci_duration =
    match J.find "duration" j with
    | None | Some J.Null -> Ok None
    | Some v -> (
        match P.duration_of_json_result v with
        | Ok x -> Ok (Some x)
        | Error e -> Error e)
  in
  Ok
    {
      mtci_id;
      mtci_server;
      mtci_environment_id;
      mtci_tool;
      mtci_arguments;
      mtci_connector_id;
      mtci_mcp_app_resource_uri;
      mtci_mcp_app_ui;
      mtci_link_id;
      mtci_app_name;
      mtci_action_name;
      mtci_plugin_id;
      mtci_read_only_hint;
      mtci_status;
      mtci_result;
      mtci_error;
      mtci_duration;
    }

let turn_item_to_json item =
  let tagged tag fields = J.obj (("type", J.some (J.String tag)) :: fields) in
  match item with
  | Item_user_message i -> tagged "UserMessage" (user_message_item_fields i)
  | Item_function_call_output i ->
      tagged "FunctionCallOutput" (function_call_output_item_fields i)
  | Item_hook_prompt i -> tagged "HookPrompt" (hook_prompt_item_fields i)
  | Item_agent_message i -> tagged "AgentMessage" (agent_message_item_fields i)
  | Item_plan i -> tagged "Plan" (plan_item_fields i)
  | Item_reasoning i -> tagged "Reasoning" (reasoning_item_fields i)
  | Item_command_execution i ->
      tagged "CommandExecution" (command_execution_item_fields i)
  | Item_dynamic_tool_call i ->
      tagged "DynamicToolCall" (dynamic_tool_call_item_fields i)
  | Item_collab_agent_tool_call i ->
      tagged "CollabAgentToolCall" (collab_agent_tool_call_item_fields i)
  | Item_sub_agent_activity i ->
      tagged "SubAgentActivity" (sub_agent_activity_item_fields i)
  | Item_web_search i -> tagged "WebSearch" (web_search_item_fields i)
  | Item_extension i ->
      (* ExtensionItem envelope is flattened inside the TurnItem tag *)
      (match P.extension_item_to_json i with
       | J.Object fields -> J.obj (("type", J.some (J.String "Extension")) :: List.map (fun (k, v) -> (k, J.some v)) fields)
       | other -> other)
  | Item_image_view i -> tagged "ImageView" (image_view_item_fields i)
  | Item_image_generation i ->
      tagged "ImageGeneration" (image_generation_item_fields i)
  | Item_entered_review_mode i ->
      tagged "EnteredReviewMode"
        [
          ("id", J.some (J.String i.ermi_id));
          ("target", J.some (P.review_target_to_json i.ermi_target));
          ("user_facing_hint", J.some (J.String i.ermi_user_facing_hint));
        ]
  | Item_exited_review_mode i ->
      tagged "ExitedReviewMode"
        [
          ("id", J.some (J.String i.exrmi_id));
          ( "review_output",
            J.some
              (match i.exrmi_review_output with
               | None -> J.Null
               | Some o -> P.review_output_event_to_json o) );
        ]
  | Item_file_change i -> tagged "FileChange" (file_change_item_fields i)
  | Item_mcp_tool_call i -> tagged "McpToolCall" (mcp_tool_call_item_fields i)
  | Item_context_compaction i ->
      tagged "ContextCompaction" [ ("id", J.some (J.String i.cci_id)) ]

let turn_item_of_json j =
  match J.opt_string j "type" with
  | Some "UserMessage" -> (
      match user_message_item_of_json j with
      | Ok i -> Ok (Item_user_message i)
      | Error e -> Error e)
  | Some "FunctionCallOutput" -> (
      match function_call_output_item_of_json j with
      | Ok i -> Ok (Item_function_call_output i)
      | Error e -> Error e)
  | Some "HookPrompt" -> (
      match hook_prompt_item_of_json j with
      | Ok i -> Ok (Item_hook_prompt i)
      | Error e -> Error e)
  | Some "AgentMessage" -> (
      match agent_message_item_of_json j with
      | Ok i -> Ok (Item_agent_message i)
      | Error e -> Error e)
  | Some "Plan" -> (
      let ctx = "PlanItem" in
      let* () = no_duplicate_item_fields_r ctx j [ "type"; "id"; "text" ] in
      let* pi_id = P.req_string_r ctx j "id" in
      let* pi_text = P.req_string_r ctx j "text" in
      Ok (Item_plan { pi_id; pi_text }))
  | Some "Reasoning" -> (
      let ctx = "ReasoningItem" in
      let* () =
        no_duplicate_item_fields_r ctx j
          [ "type"; "id"; "summary_text"; "raw_content" ]
      in
      let* ri_id = P.req_string_r ctx j "id" in
      let* ri_summary_text = req_string_list_item_r ctx j "summary_text" in
      let* ri_raw_content = default_string_list_item_r ctx j "raw_content" in
      Ok (Item_reasoning { ri_id; ri_summary_text; ri_raw_content }))
  | Some "CommandExecution" -> (
      match command_execution_item_of_json j with
      | Ok i -> Ok (Item_command_execution i)
      | Error e -> Error e)
  | Some "DynamicToolCall" -> (
      match dynamic_tool_call_item_of_json j with
      | Ok i -> Ok (Item_dynamic_tool_call i)
      | Error e -> Error e)
  | Some "CollabAgentToolCall" -> (
      match collab_agent_tool_call_item_of_json j with
      | Ok i -> Ok (Item_collab_agent_tool_call i)
      | Error e -> Error e)
  | Some "SubAgentActivity" -> (
      match sub_agent_activity_item_of_json j with
      | Ok i -> Ok (Item_sub_agent_activity i)
      | Error e -> Error e)
  | Some "WebSearch" -> (
      match web_search_item_of_json j with
      | Ok i -> Ok (Item_web_search i)
      | Error e -> Error e)
  | Some "Extension" -> (
      match P.extension_item_of_json j with
      | Ok i -> Ok (Item_extension i)
      | Error e -> Error e)
  | Some "ImageView" -> (
      let ctx = "ImageViewItem" in
      let* () =
        no_duplicate_item_fields_r ctx j
          [ "type"; "id"; "path"; "environment_id" ]
      in
      let* ivi_id = P.req_string_r ctx j "id" in
      (* path is a PathUri upstream: strict parse, never the
         root-path degradation (round 84) *)
      let* ivi_path = req_path_uri_early_r ctx j "path" in
      let* ivi_environment_id =
        P.default_opt_string_r ctx j "environment_id"
      in
      Ok (Item_image_view { ivi_id; ivi_path; ivi_environment_id }))
  | Some "ImageGeneration" -> (
      let ctx = "ImageGenerationItem" in
      let* () =
        no_duplicate_item_fields_r ctx j
          [ "type"; "id"; "status"; "revised_prompt"; "result"; "saved_path" ]
      in
      let* igi_id = P.req_string_r ctx j "id" in
      let* igi_status = P.req_string_r ctx j "status" in
      let* igi_revised_prompt =
        P.default_opt_string_r ctx j "revised_prompt"
      in
      let* igi_result = P.req_string_r ctx j "result" in
      let* igi_saved_path = P.default_opt_string_r ctx j "saved_path" in
      (* saved_path is an AbsolutePathBuf upstream: an absolute
         spelling is required (round 84) *)
      let* () =
        match igi_saved_path with
        | None -> Ok ()
        | Some path
          when String.length path > 0
               && (path.[0] = '/'
                  || (String.length path >= 3
                      && path.[1] = ':'
                      && (path.[2] = '/' || path.[2] = '\\'))) ->
            Ok ()
        | Some _ -> Error (ctx ^ ".saved_path: expected absolute path")
      in
      Ok
        (Item_image_generation
           { igi_id; igi_status; igi_revised_prompt; igi_result; igi_saved_path }))
  | Some "EnteredReviewMode" -> (
      let ctx = "EnteredReviewModeItem" in
      let* () =
        no_duplicate_item_fields_r ctx j
          [ "type"; "id"; "target"; "user_facing_hint" ]
      in
      let* ermi_id = P.req_string_r ctx j "id" in
      let* target_json = P.req_field_r ctx j "target" in
      let* ermi_target = P.review_target_of_json target_json in
      let* ermi_user_facing_hint =
        P.req_string_r ctx j "user_facing_hint"
      in
      Ok
        (Item_entered_review_mode
           { ermi_id; ermi_target; ermi_user_facing_hint }))
  | Some "ExitedReviewMode" -> (
      let ctx = "ExitedReviewModeItem" in
      let* () =
        no_duplicate_item_fields_r ctx j [ "type"; "id"; "review_output" ]
      in
      let* exrmi_id = P.req_string_r ctx j "id" in
      (* review_output is an Option upstream (absent or null is
         None); a present payload parses strictly, never the
         default empty review (round 84) *)
      let* exrmi_review_output =
        match J.find "review_output" j with
        | None | Some J.Null -> Ok None
        | Some v -> (
            match P.review_output_event_of_json v with
            | Ok o -> Ok (Some o)
            | Error e -> Error e)
      in
      Ok (Item_exited_review_mode { exrmi_id; exrmi_review_output }))
  | Some "FileChange" -> (
      match file_change_item_of_json j with
      | Ok i -> Ok (Item_file_change i)
      | Error e -> Error e)
  | Some "McpToolCall" -> (
      match mcp_tool_call_item_of_json j with
      | Ok i -> Ok (Item_mcp_tool_call i)
      | Error e -> Error e)
  | Some "ContextCompaction" -> (
      let ctx = "ContextCompactionItem" in
      let* () = no_duplicate_item_fields_r ctx j [ "type"; "id" ] in
      let* cci_id = P.req_string_r ctx j "id" in
      Ok (Item_context_compaction { cci_id }))
  | Some other -> Error (Printf.sprintf "unknown turn item type: %s" other)
  | None -> Error "turn_item: missing type"

(* ---------- UserMessageItem accessors (items.rs) ---------------------- *)

let user_message_item_new content =
  { umi_id = new_item_id (); umi_client_id = None; umi_content = content }

let user_message_item_message item =
  item.umi_content
  |> List.map (function
       | Models.User_text { text; _ } -> text
       | _ -> "")
  |> String.concat ""

let text_element_placeholder text (te : Models.text_element) =
  match te.placeholder with
  | Some _ as p -> p
  | None ->
      let n = String.length text in
      if te.start >= 0 && te.end_ >= te.start && te.end_ <= n then
        Some (String.sub text te.start (te.end_ - te.start))
      else None

let user_message_item_text_elements item =
  let rec go offset acc = function
    | [] -> List.rev acc
    | Models.User_text { text; text_elements } :: rest ->
        let acc =
          List.fold_left
            (fun acc (elem : Models.text_element) ->
              {
                Models.start = offset + elem.start;
                end_ = offset + elem.end_;
                placeholder = text_element_placeholder text elem;
              }
              :: acc)
            acc text_elements
        in
        go (offset + String.length text) acc rest
    | _ :: rest -> go offset acc rest
  in
  go 0 [] item.umi_content

let trim_trailing_default_image_details details =
  let rec drop = function [] -> [] | None :: rest -> drop rest | xs -> xs in
  List.rev (drop (List.rev details))

let user_message_item_image_urls item =
  List.filter_map
    (function
      | Models.User_image { image = Models.Image_inline url; _ } -> Some url
      | _ -> None)
    item.umi_content

let user_message_item_image_details item =
  trim_trailing_default_image_details
    (List.filter_map
       (function
         | Models.User_image { image = Models.Image_inline _; detail } -> Some detail
         | _ -> None)
       item.umi_content)

let user_message_item_local_image_paths item =
  List.filter_map
    (function Models.User_local_image { path; _ } -> Some path | _ -> None)
    item.umi_content

let user_message_item_local_image_details item =
  trim_trailing_default_image_details
    (List.filter_map
       (function
         | Models.User_local_image { detail; _ } -> Some detail
         | _ -> None)
       item.umi_content)

let user_message_item_audio_urls item =
  List.filter_map
    (function
      | Models.User_audio { audio = Models.Audio_inline url } -> Some url
      | _ -> None)
    item.umi_content

let user_message_item_audio_references item =
  let refs =
    List.filter_map
      (function
        | Models.User_audio { audio = Models.Audio_file _ as audio } -> Some audio
        | _ -> None)
      item.umi_content
  in
  if refs = [] then None else Some refs

let user_message_item_audio_order item =
  let has_file =
    List.exists
      (function
        | Models.User_audio { audio = Models.Audio_file _ } -> true
        | _ -> false)
      item.umi_content
  in
  if not has_file then []
  else
    List.filter_map
      (function
        | Models.User_audio { audio = Models.Audio_inline _ } ->
            Some P.User_audio_inline
        | Models.User_audio { audio = Models.Audio_file _ } -> Some P.User_audio_file
        | _ -> None)
      item.umi_content

let user_message_item_local_audio_paths item =
  List.filter_map
    (function Models.User_local_audio { path } -> Some path | _ -> None)
    item.umi_content

(* AgentMessageItem::source_text *)
let agent_message_item_source_text item =
  item.ami_content
  |> List.map (fun (Agent_content_text { text }) -> text)
  |> String.concat ""

(* ---------- hook prompt XML (items.rs build/parse) -------------------- *)

let xml_escape_text s =
  let buf = Buffer.create (String.length s) in
  String.iter
    (function
      | '&' -> Buffer.add_string buf "&amp;"
      | '<' -> Buffer.add_string buf "&lt;"
      | '>' -> Buffer.add_string buf "&gt;"
      | c -> Buffer.add_char buf c)
    s;
  Buffer.contents buf

let xml_escape_attr s =
  let buf = Buffer.create (String.length s) in
  String.iter
    (function
      | '&' -> Buffer.add_string buf "&amp;"
      | '<' -> Buffer.add_string buf "&lt;"
      | '>' -> Buffer.add_string buf "&gt;"
      | '"' -> Buffer.add_string buf "&quot;"
      | '\'' -> Buffer.add_string buf "&apos;"
      | c -> Buffer.add_char buf c)
    s;
  Buffer.contents buf

(* Strict XML text/attribute unescape (unit-test round 8):
   only the five predefined entities and numeric character
   references to valid XML characters decode (as UTF-8);
   a bare &, an unknown entity or an invalid character
   reference is malformed XML and fails the parse instead
   of passing through as literal hook text. *)
let xml_unescape_opt s =
  let n = String.length s in
  let buf = Buffer.create n in
  let add_utf8 cp =
    if cp < 0x80 then Buffer.add_char buf (Char.chr cp)
    else if cp < 0x800 then begin
      Buffer.add_char buf (Char.chr (0xC0 lor (cp lsr 6)));
      Buffer.add_char buf (Char.chr (0x80 lor (cp land 0x3F)))
    end
    else if cp < 0x10000 then begin
      Buffer.add_char buf (Char.chr (0xE0 lor (cp lsr 12)));
      Buffer.add_char buf (Char.chr (0x80 lor ((cp lsr 6) land 0x3F)));
      Buffer.add_char buf (Char.chr (0x80 lor (cp land 0x3F)))
    end
    else begin
      Buffer.add_char buf (Char.chr (0xF0 lor (cp lsr 18)));
      Buffer.add_char buf (Char.chr (0x80 lor ((cp lsr 12) land 0x3F)));
      Buffer.add_char buf (Char.chr (0x80 lor ((cp lsr 6) land 0x3F)));
      Buffer.add_char buf (Char.chr (0x80 lor (cp land 0x3F)))
    end
  in
  let valid_xml_char cp =
    cp = 0x9 || cp = 0xA || cp = 0xD
    || (cp >= 0x20 && cp <= 0xD7FF)
    || (cp >= 0xE000 && cp <= 0xFFFD)
    || (cp >= 0x10000 && cp <= 0x10FFFF)
  in
  let rec go i =
    if i >= n then Some (Buffer.contents buf)
    else if s.[i] = '&' then
      match String.index_from_opt s i ';' with
      | Some j when j - i <= 12 ->
          let entity = String.sub s (i + 1) (j - i - 1) in
          let decoded =
            match entity with
            | "amp" -> Some "&"
            | "lt" -> Some "<"
            | "gt" -> Some ">"
            | "quot" -> Some "\""
            | "apos" -> Some "'"
            | _ when String.length entity > 1 && entity.[0] = '#' -> (
                let digits, base =
                  if String.length entity > 2 && entity.[1] = 'x' then
                    (String.sub entity 2 (String.length entity - 2), 16)
                  else
                    (String.sub entity 1 (String.length entity - 1), 10)
                in
                let value =
                  if digits = "" then None
                  else
                    try
                      Some
                        (int_of_string
                           (if base = 16 then "0x" ^ digits else digits))
                    with _ -> None
                in
                match value with
                | Some cp when valid_xml_char cp ->
                    let before = Buffer.length buf in
                    add_utf8 cp;
                    Some
                      (String.sub (Buffer.contents buf) before
                         (Buffer.length buf - before))
                | _ -> None)
            | _ -> None
          in
          (match decoded with
           | Some text ->
               (* numeric refs already appended by add_utf8 *)
               if String.length entity > 1 && entity.[0] = '#' then ()
               else Buffer.add_string buf text;
               go (j + 1)
           | None -> None)
      | _ -> None
    else begin
      Buffer.add_char buf s.[i];
      go (i + 1)
    end
  in
  go 0

let xml_unescape s =
  match xml_unescape_opt s with Some text -> text | None -> s

let hook_prompt_item_from_fragments id fragments =
  {
    hpi_id = (match id with Some id -> id | None -> new_item_id ());
    hpi_fragments = fragments;
  }

let hook_prompt_fragment_from_single_hook text hook_run_id =
  {
    hpf_text = text;
    hpf_hook_run_id = hook_run_id;
    hpf_metadata = { Models.provenance = Models.Provenance_unknown };
  }

let serialize_hook_prompt_fragment text hook_run_id =
  if J.rust_trim hook_run_id = "" then None
  else
    Some
      (Printf.sprintf "<hook_prompt hook_run_id=\"%s\">%s</hook_prompt>"
         (xml_escape_attr hook_run_id) (xml_escape_text text))

let build_hook_prompt_message fragments =
  let content = ref [] in
  let metadata = ref [] in
  List.iter
    (fun fragment ->
      match serialize_hook_prompt_fragment fragment.hpf_text fragment.hpf_hook_run_id with
      | Some text ->
          content := Models.Input_text { text } :: !content;
          metadata := fragment.hpf_metadata :: !metadata
      | None -> ())
    fragments;
  let content = List.rev !content in
  let metadata = List.rev !metadata in
  if content = [] then None
  else
    let default_metadata =
      { Models.provenance = Models.Provenance_unknown }
    in
    Some
      (Models.Message
         {
           encrypted_content = None;
           status = None;
           id = None;
           role = "user";
           content;
           phase = None;
           passthrough =
             (if List.exists (fun m -> m <> default_metadata) metadata then
                Some
                  {
                    Models.passthrough_default with
                    pt_content_item_metadata = Some metadata;
                  }
              else None);
         })

let parse_hook_prompt_fragment text =
  let trimmed = J.rust_trim text in
  let prefix = "<hook_prompt hook_run_id=\"" in
  let suffix = "</hook_prompt>" in
  let n = String.length trimmed in
  if
    n <= String.length prefix + String.length suffix
    || String.sub trimmed 0 (String.length prefix) <> prefix
    || String.sub trimmed (n - String.length suffix) (String.length suffix) <> suffix
  then None
  else
    match String.index_from_opt trimmed (String.length prefix) '"' with
    | None -> None
    | Some quote_end ->
        let raw_hook_run_id =
          String.sub trimmed (String.length prefix)
            (quote_end - String.length prefix)
        in
        match xml_unescape_opt raw_hook_run_id with
        | None -> None
        | Some hook_run_id ->
            if
              J.rust_trim hook_run_id = ""
              || String.contains raw_hook_run_id '<'
            then None
            else
              let body_start = quote_end + 1 in
              if body_start >= n || trimmed.[body_start] <> '>' then None
              else
                let body =
                  String.sub trimmed (body_start + 1)
                    (n - String.length suffix - body_start - 1)
                in
                (* Raw markup in the body is a nested element,
                   not hook text; malformed entities fail too. *)
                if String.contains body '<' then None
                else
                  match xml_unescape_opt body with
                  | None -> None
                  | Some text ->
                      Some
                        (hook_prompt_fragment_from_single_hook text
                           hook_run_id)

let parse_hook_prompt_message id content =
  let rec go acc = function
    | [] -> Some (List.rev acc)
    | Models.Input_text { text } :: rest -> (
        match parse_hook_prompt_fragment text with
        | Some fragment -> go (fragment :: acc) rest
        | None -> None)
    | _ :: _ -> None
  in
  match go [] content with
  | Some (_ :: _ as fragments) -> Some (hook_prompt_item_from_fragments id fragments)
  | _ -> None

(* ---------- pure display-text layer -----------------------------------
   Deterministic primary-text projection (no styling). Sources:
   UserMessageItem::message, AgentMessageItem::source_text (+ rendered
   markdown fallback for text-only clients, items.rs), review_format
   render, mcp plain_output_text, models fco_body_to_text /
   plaintext_agent_message_content, protocol.rs user_message_preview
   placeholders [Image]/[Audio]. *)

let user_message_begin = "## My request for Codex:"

let strip_user_message_prefix text =
  let n = String.length text in
  let m = String.length user_message_begin in
  let rec find i =
    if i + m > n then None
    else if String.sub text i m = user_message_begin then Some i
    else find (i + 1)
  in
  match find 0 with
  | Some idx -> J.rust_trim (String.sub text (idx + m) (n - idx - m))
  | None -> J.rust_trim text

let content_item_display_text = function
  | Models.Input_text { text } -> text
  | Models.Output_text { text; _ } -> text
  | Models.Input_image _ -> "[Image]"
  | Models.Input_audio _ -> "[Audio]"

let user_input_display_text = function
  | Models.User_text { text; _ } -> text
  | Models.User_image _ | Models.User_local_image _ -> "[Image]"
  | Models.User_audio _ | Models.User_local_audio _ -> "[Audio]"
  | Models.User_skill { name; _ } -> name
  | Models.User_mention { name; _ } -> name

let dynamic_content_display_text = function
  | P.Dyn_input_text { text } -> text
  | P.Dyn_input_image _ -> "[Image]"
  | P.Dyn_input_audio _ -> "[Audio]"

let extension_item_display_text = function
  | P.Extension_image_generation i ->
      Option.value i.P.eig_revised_prompt ~default:""
  | P.Extension_sleep _ -> ""
  | P.Extension_web_search i -> i.P.ews_query

let turn_item_display_text = function
  | Item_user_message i -> user_message_item_message i
  | Item_function_call_output i ->
      Option.value (Models.fco_body_to_text i.fcoi_output) ~default:""
  | Item_hook_prompt i ->
      String.concat "\n" (List.map (fun f -> f.hpf_text) i.hpi_fragments)
  | Item_agent_message i -> (
      match i.ami_rendering with
      | Some { ram_markdown = Some markdown } -> markdown
      | _ -> agent_message_item_source_text i)
  | Item_plan i -> i.pi_text
  | Item_reasoning i ->
      if i.ri_summary_text <> [] then String.concat "\n" i.ri_summary_text
      else String.concat "\n" i.ri_raw_content
  | Item_command_execution i ->
      Option.value i.cei_aggregated_output
        ~default:(String.concat " " i.cei_command)
  | Item_dynamic_tool_call i -> (
      match i.dtci_content_items with
      | Some items ->
          String.concat "\n" (List.map dynamic_content_display_text items)
      | None -> Option.value i.dtci_error ~default:"")
  | Item_collab_agent_tool_call i -> Option.value i.catci_prompt ~default:""
  | Item_sub_agent_activity i -> i.saai_agent_path
  | Item_web_search i -> i.wsi_query
  | Item_extension i -> extension_item_display_text i
  | Item_image_view i -> P.path_uri_to_string i.ivi_path
  | Item_image_generation i -> Option.value i.igi_revised_prompt ~default:""
  | Item_entered_review_mode i -> i.ermi_user_facing_hint
  | Item_exited_review_mode i -> (
      match i.exrmi_review_output with
      | Some output -> P.render_review_output_text output
      | None -> "")
  | Item_file_change i -> String.concat "\n" (List.map fst i.fci_changes)
  | Item_mcp_tool_call i -> (
      match i.mtci_result with
      | Some result ->
          result.P.ctr_content
          |> List.filter_map P.mcp_plain_output_text
          |> String.concat "\n"
      | None -> (
          match i.mtci_error with Some e -> e.mtce_message | None -> ""))
  | Item_context_compaction _ -> ""

let response_item_display_text = function
  | Models.Message { content; _ } ->
      String.concat "" (List.map content_item_display_text content)
  | Models.Agent_message { content; _ } ->
      Option.value (Models.plaintext_agent_message_content content) ~default:""
  | Models.Reasoning { summary; content; _ } ->
      let summary_text =
        List.map (fun (Models.Summary_text { text }) -> text) summary
      in
      if summary_text <> [] then String.concat "\n" summary_text
      else
        (match content with
         | Some items ->
             String.concat "\n"
               (List.map
                  (function
                    | Models.Reasoning_text { text }
                    | Models.Reasoning_plain_text { text } ->
                        text)
                  items)
         | None -> "")
  | Models.Function_call { arguments; _ } -> arguments
  | Models.Function_call_output { output; _ } ->
      Option.value (Models.fco_body_to_text output.Models.body) ~default:""
  | Models.Custom_tool_call { input; _ } -> input
  | Models.Custom_tool_call_output { output; _ } ->
      Option.value (Models.fco_body_to_text output.Models.body) ~default:""
  | Models.Web_search_call { action; _ } -> (
      match action with
      | Some (Models.Web_search { query; _ }) -> Option.value query ~default:""
      | Some (Models.Web_open_page { url }) -> Option.value url ~default:""
      | Some (Models.Web_find_in_page { pattern; _ }) ->
          Option.value pattern ~default:""
      | _ -> "")
  | Models.Image_generation_call { revised_prompt; _ } ->
      Option.value revised_prompt ~default:""
  | Models.Local_shell_call { action = Models.Local_shell_exec a; _ } ->
      String.concat " " a.Models.command
  | Models.Additional_tools _ | Models.Tool_search_call _
  | Models.Tool_search_output _ | Models.Compaction _
  | Models.Configuration_update _ | Models.Compaction_trigger
  | Models.Context_compaction _ | Models.Other_item _ ->
      ""
