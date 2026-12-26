(* Hook tool-event decision core (sandbox line, unit-test
   round 20).

   Transcribed from upstream hooks/src/engine/output_parser.rs
   (parse_pre_tool_use / parse_post_tool_use /
   parse_permission_request / parse_user_prompt_submit,
   looks_like_json, unsupported-field wording),
   hooks/src/events/pre_tool_use.rs, post_tool_use.rs and
   permission_request.rs (command_input shapes, parse_completed
   status/entry/data folding, latest_updated_input,
   resolve_permission_request_decision, serialization-failure
   outcomes) and hooks/src/events/common.rs (command_input_cwd,
   failure policy, run-id suffixing), against the wire shapes in
   hooks/src/schema.rs (deny_unknown_fields, camelCase,
   hookEventName enum, reserved PermissionRequest fields).

   Fail-closed notes: structured output that does not deserialize
   exactly (unknown fields, wrong types, missing hookEventName,
   non-object, trailing garbage) is rejected, never partially
   applied; unsupported control fields (continue:false /
   stopReason / suppressOutput on PreToolUse and
   PermissionRequest, updatedInput / updatedPermissions /
   interrupt:true on PermissionRequest, updatedMCPToolOutput on
   PostToolUse, permissionDecision:ask, decision:approve,
   allow-without-updatedInput) invalidate the decision instead
   of granting it; a deny/block without a non-empty reason is
   invalid, never a silent block or a silent allow with the
   reason dropped; exit code 2 blocks only with a stderr reason;
   async (non-control) handlers keep additional context but can
   never block, rewrite input, or decide permission; an
   environment-sourced PermissionRequest allow is suppressed
   (environment authority may restrict, never grant); any deny
   wins over earlier allows.  Hook execution itself (runner,
   dispatcher host wiring) stays registered residual; this is
   the synchronous decision core only.

   ococ overlap registered only: ococ has no hook engine.
   platform_verified = false. *)

let platform_verified = false

module J = Codex_linux_sandbox
module D = Codex_hook_dispatcher_selection

type json = J.json

type entry_kind = Context | Feedback | Error_entry | Warning | Stop_entry

type entry = { kind : entry_kind; text : string }

type status = D.run_status

type handler = {
  can_apply_control_effects : bool;
  failure_block_reason : string option;
  additional_context_limit : int option;
  environment_source : bool;
  executor_scoped : bool;
  source_path : string;
  display_order : int;
  event_label : string; (* run-id label, e.g. pre-tool-use *)
  event_name : string; (* failure wording, e.g. PreToolUse *)
}

let make_handler ~event_label ~event_name =
  { can_apply_control_effects = true;
    failure_block_reason = None;
    additional_context_limit = None;
    environment_source = false;
    executor_scoped = false;
    source_path = "/tmp/hooks.json";
    display_order = 0;
    event_label;
    event_name }

let failure_block_reason_for handler =
  (* engine/mod.rs failure_block_reason: opt-in Block policy,
     synchronous handlers only, never SessionEnd. *)
  if
    handler.can_apply_control_effects
    && handler.event_name <> "SessionEnd"
  then
    Some
      (handler.event_name
     ^ " hook failed. This hook is configured to block \
        continuation on failure.")
  else None

let with_failure_block handler =
  { handler with
    failure_block_reason = failure_block_reason_for handler }

let run_id handler =
  Printf.sprintf "%s:%d:%s" handler.event_label handler.display_order
    handler.source_path

let run_id_for_tool_use handler tool_use_id =
  run_id handler ^ ":" ^ tool_use_id

(* ---------- strict wire decoding (schema.rs) ---------- *)

exception Invalid_wire

let fields_of = function
  | J.JObject fields -> fields
  | _ -> raise Invalid_wire

let check_known allowed fields =
  List.iter
    (fun (key, _) ->
      if not (List.mem key allowed) then raise Invalid_wire)
    fields

let field fields key = List.assoc_opt key fields

let opt_string fields key =
  match field fields key with
  | None | Some J.JNull -> None
  | Some (J.JString value) -> Some value
  | Some _ -> raise Invalid_wire

let opt_bool fields key default =
  match field fields key with
  | None -> default
  | Some (J.JBool value) -> value
  | Some _ -> raise Invalid_wire

let opt_value fields key =
  match field fields key with
  | None | Some J.JNull -> None
  | Some value -> Some value

let hook_event_names =
  [ "PreToolUse"; "PermissionRequest"; "PostToolUse"; "PreCompact";
    "PostCompact"; "SessionStart"; "UserPromptSubmit";
    "SubagentStart"; "SubagentStop"; "Stop"; "Interrupt" ]

let hook_specific_fields allowed fields =
  match field fields "hookSpecificOutput" with
  | None | Some J.JNull -> None
  | Some value ->
      let specific = fields_of value in
      check_known ("hookEventName" :: allowed) specific;
      (match field specific "hookEventName" with
       | Some (J.JString name) when List.mem name hook_event_names ->
           ()
       | _ -> raise Invalid_wire);
      Some specific

type universal = {
  continue_processing : bool;
  stop_reason : string option;
  suppress_output : bool;
  system_message : string option;
}

let universal_fields =
  [ "continue"; "stopReason"; "suppressOutput"; "systemMessage" ]

let decode_universal fields =
  { continue_processing = opt_bool fields "continue" true;
    stop_reason = opt_string fields "stopReason";
    suppress_output = opt_bool fields "suppressOutput" false;
    system_message = opt_string fields "systemMessage" }

let parse_object stdout =
  let trimmed = String.trim stdout in
  if trimmed = "" then None
  else
    match
      (try Some (J.json_parse trimmed) with J.Json_error _ -> None)
    with
    | Some (J.JObject _ as value) -> Some value
    | _ -> None

let looks_like_json stdout =
  let rec skip i =
    if i < String.length stdout
       && (stdout.[i] = ' ' || stdout.[i] = '\t' || stdout.[i] = '\n'
          || stdout.[i] = '\r')
    then skip (i + 1)
    else i
  in
  let i = skip 0 in
  i < String.length stdout && (stdout.[i] = '{' || stdout.[i] = '[')

let trimmed_reason = function
  | None -> None
  | Some reason -> D.trimmed_non_empty reason

let invalid_block_message event_name =
  event_name
  ^ " hook returned decision:block without a non-empty reason"

(* ---------- output_parser.rs ---------- *)

type pre_tool_use_output = {
  pre_universal : universal;
  pre_block_reason : string option;
  pre_additional_context : string option;
  pre_updated_input : json option;
  pre_invalid_reason : string option;
}

let parse_pre_tool_use stdout =
  match parse_object stdout with
  | None -> None
  | Some value -> (
      try
        let fields = fields_of value in
        check_known
          (universal_fields
          @ [ "decision"; "reason"; "hookSpecificOutput" ])
          fields;
        let universal = decode_universal fields in
        let decision =
          match opt_string fields "decision" with
          | None -> None
          | Some ("approve" | "block" as decision) -> Some decision
          | Some _ -> raise Invalid_wire
        in
        let reason = opt_string fields "reason" in
        let specific =
          hook_specific_fields
            [ "permissionDecision"; "permissionDecisionReason";
              "updatedInput"; "additionalContext" ]
            fields
        in
        let permission_decision =
          match specific with
          | None -> None
          | Some specific -> (
              match opt_string specific "permissionDecision" with
              | None -> None
              | Some ("allow" | "deny" | "ask" as decision) ->
                  Some decision
              | Some _ -> raise Invalid_wire)
        in
        let permission_reason =
          match specific with
          | None -> None
          | Some specific ->
              opt_string specific "permissionDecisionReason"
        in
        let updated_input =
          match specific with
          | None -> None
          | Some specific -> opt_value specific "updatedInput"
        in
        let additional_context =
          match specific with
          | None -> None
          | Some specific -> opt_string specific "additionalContext"
        in
        let use_hook_specific =
          permission_decision <> None || permission_reason <> None
          || updated_input <> None
        in
        let invalid_reason =
          if not universal.continue_processing then
            Some "PreToolUse hook returned unsupported continue:false"
          else if universal.stop_reason <> None then
            Some "PreToolUse hook returned unsupported stopReason"
          else if universal.suppress_output then
            Some "PreToolUse hook returned unsupported suppressOutput"
          else if use_hook_specific then
            if
              updated_input <> None
              && permission_decision <> Some "allow"
            then
              Some
                "PreToolUse hook returned updatedInput without \
                 permissionDecision:allow"
            else
              match permission_decision with
              | Some "allow" ->
                  if updated_input = None then
                    Some
                      "PreToolUse hook returned unsupported \
                       permissionDecision:allow"
                  else None
              | Some "ask" ->
                  Some
                    "PreToolUse hook returned unsupported \
                     permissionDecision:ask"
              | Some "deny" ->
                  if trimmed_reason permission_reason = None then
                    Some
                      "PreToolUse hook returned \
                       permissionDecision:deny without a non-empty \
                       permissionDecisionReason"
                  else None
              | _ ->
                  if permission_reason <> None then
                    Some
                      "PreToolUse hook returned \
                       permissionDecisionReason without \
                       permissionDecision"
                  else None
          else
            match decision with
            | Some "approve" ->
                Some
                  "PreToolUse hook returned unsupported \
                   decision:approve"
            | Some "block" ->
                if trimmed_reason reason = None then
                  Some (invalid_block_message "PreToolUse")
                else None
            | _ ->
                if reason <> None then
                  Some "PreToolUse hook returned reason without decision"
                else None
        in
        let block_reason =
          if invalid_reason <> None then None
          else if use_hook_specific then
            if permission_decision = Some "deny" then
              trimmed_reason permission_reason
            else None
          else if decision = Some "block" then trimmed_reason reason
          else None
        in
        let updated_input =
          if invalid_reason = None
             && permission_decision = Some "allow"
          then updated_input
          else None
        in
        Some
          { pre_universal = universal;
            pre_block_reason = block_reason;
            pre_additional_context = additional_context;
            pre_updated_input = updated_input;
            pre_invalid_reason = invalid_reason }
      with Invalid_wire -> None)

type permission_decision = Allow | Deny of string

type permission_request_output = {
  permission_universal : universal;
  permission_decision : permission_decision option;
  permission_invalid_reason : string option;
}

let parse_permission_request stdout =
  match parse_object stdout with
  | None -> None
  | Some value -> (
      try
        let fields = fields_of value in
        check_known (universal_fields @ [ "hookSpecificOutput" ]) fields;
        let universal = decode_universal fields in
        let specific = hook_specific_fields [ "decision" ] fields in
        let decision_fields =
          match specific with
          | None -> None
          | Some specific -> (
              match field specific "decision" with
              | None | Some J.JNull -> None
              | Some decision ->
                  let decision = fields_of decision in
                  check_known
                    [ "behavior"; "updatedInput";
                      "updatedPermissions"; "message"; "interrupt" ]
                    decision;
                  Some decision)
        in
        let behavior =
          match decision_fields with
          | None -> None
          | Some decision -> (
              match field decision "behavior" with
              | Some (J.JString ("allow" | "deny" as behavior)) ->
                  Some behavior
              | _ -> raise Invalid_wire)
        in
        let invalid_reason =
          if not universal.continue_processing then
            Some
              "PermissionRequest hook returned unsupported \
               continue:false"
          else if universal.stop_reason <> None then
            Some
              "PermissionRequest hook returned unsupported stopReason"
          else if universal.suppress_output then
            Some
              "PermissionRequest hook returned unsupported \
               suppressOutput"
          else
            match decision_fields with
            | None -> None
            | Some decision ->
                if opt_value decision "updatedInput" <> None then
                  Some
                    "PermissionRequest hook returned unsupported \
                     updatedInput"
                else if
                  opt_value decision "updatedPermissions" <> None
                then
                  Some
                    "PermissionRequest hook returned unsupported \
                     updatedPermissions"
                else if opt_bool decision "interrupt" false then
                  Some
                    "PermissionRequest hook returned unsupported \
                     interrupt:true"
                else None
        in
        let decision =
          if invalid_reason <> None then None
          else
            match (behavior, decision_fields) with
            | Some "allow", _ -> Some Allow
            | Some "deny", Some decision ->
                let message =
                  match
                    trimmed_reason (opt_string decision "message")
                  with
                  | Some message -> message
                  | None -> "PermissionRequest hook denied approval"
                in
                Some (Deny message)
            | _ -> None
        in
        Some
          { permission_universal = universal;
            permission_decision = decision;
            permission_invalid_reason = invalid_reason }
      with Invalid_wire -> None)

type post_tool_use_output = {
  post_universal : universal;
  post_should_block : bool;
  post_reason : string option;
  post_invalid_block_reason : string option;
  post_additional_context : string option;
  post_invalid_reason : string option;
}

let parse_post_tool_use stdout =
  match parse_object stdout with
  | None -> None
  | Some value -> (
      try
        let fields = fields_of value in
        check_known
          (universal_fields
          @ [ "decision"; "reason"; "hookSpecificOutput" ])
          fields;
        let universal = decode_universal fields in
        let decision =
          match opt_string fields "decision" with
          | None -> None
          | Some "block" -> Some "block"
          | Some _ -> raise Invalid_wire
        in
        let reason = opt_string fields "reason" in
        let specific =
          hook_specific_fields
            [ "additionalContext"; "updatedMCPToolOutput" ] fields
        in
        let invalid_reason =
          if universal.suppress_output then
            Some "PostToolUse hook returned unsupported suppressOutput"
          else
            match specific with
            | Some specific
              when opt_value specific "updatedMCPToolOutput" <> None
              ->
                Some
                  "PostToolUse hook returned unsupported \
                   updatedMCPToolOutput"
            | _ -> None
        in
        let should_block = decision = Some "block" in
        let invalid_block_reason =
          if should_block && trimmed_reason reason = None then
            Some (invalid_block_message "PostToolUse")
          else if
            (not should_block) && universal.continue_processing
            && reason <> None
          then
            Some "PostToolUse hook returned reason without decision"
          else None
        in
        let additional_context =
          match specific with
          | None -> None
          | Some specific -> opt_string specific "additionalContext"
        in
        Some
          { post_universal = universal;
            post_should_block =
              should_block && invalid_reason = None
              && invalid_block_reason = None;
            post_reason = reason;
            post_invalid_block_reason = invalid_block_reason;
            post_additional_context = additional_context;
            post_invalid_reason = invalid_reason }
      with Invalid_wire -> None)

type user_prompt_submit_output = {
  prompt_universal : universal;
  prompt_should_block : bool;
  prompt_reason : string option;
  prompt_invalid_block_reason : string option;
  prompt_additional_context : string option;
}

let parse_user_prompt_submit stdout =
  match parse_object stdout with
  | None -> None
  | Some value -> (
      try
        let fields = fields_of value in
        check_known
          (universal_fields
          @ [ "decision"; "reason"; "hookSpecificOutput" ])
          fields;
        let explicitly_allowed =
          field fields "continue" = Some (J.JBool true)
        in
        let universal = decode_universal fields in
        let decision =
          match opt_string fields "decision" with
          | None -> None
          | Some "block" -> Some "block"
          | Some _ -> raise Invalid_wire
        in
        let should_block = decision = Some "block" in
        let reason =
          match opt_string fields "reason" with
          | Some reason
            when (should_block || explicitly_allowed)
                 && String.trim reason <> "" ->
              Some reason
          | _ -> None
        in
        let invalid_block_reason =
          if should_block && reason = None then
            Some (invalid_block_message "UserPromptSubmit")
          else None
        in
        let specific =
          hook_specific_fields [ "additionalContext" ] fields
        in
        let additional_context =
          match specific with
          | None -> None
          | Some specific -> opt_string specific "additionalContext"
        in
        Some
          { prompt_universal = universal;
            prompt_should_block =
              should_block && invalid_block_reason = None;
            prompt_reason = reason;
            prompt_invalid_block_reason = invalid_block_reason;
            prompt_additional_context = additional_context }
      with Invalid_wire -> None)

(* ---------- command_input (events) ---------- *)

(* common.rs command_input_cwd: a tool cwd URI keeps its own path
   convention (file:///C:/repo-B -> C:\repo-B, file:///repo-B ->
   /repo-B); without one the host cwd is used verbatim. *)
let native_path_of_file_uri uri =
  let prefix = "file://" in
  if
    String.length uri <= String.length prefix
    || String.sub uri 0 (String.length prefix) <> prefix
  then uri
  else
    let path =
      String.sub uri (String.length prefix)
        (String.length uri - String.length prefix)
    in
    if
      String.length path >= 3
      && path.[0] = '/'
      && ((path.[1] >= 'a' && path.[1] <= 'z')
         || (path.[1] >= 'A' && path.[1] <= 'Z'))
      && path.[2] = ':'
    then
      let rest =
        String.sub path 1 (String.length path - 1)
      in
      String.map (fun ch -> if ch = '/' then '\\' else ch) rest
    else path

let command_input_cwd cwd tool_cwd_uri =
  match tool_cwd_uri with
  | None -> cwd
  | Some uri -> native_path_of_file_uri uri

type command_input_request = {
  session_id : string;
  turn_id : string;
  agent_id : string option;
  agent_type : string option;
  transcript_path : string option;
  cwd : string;
  tool_cwd_uri : string option;
  model : string;
  permission_mode : string;
  tool_name : string;
  tool_input : json;
  tool_use_id : string;
  parent_tool_use_id : string option;
  tool_target_is_remote : bool option;
  review_only : bool;
}

let base_input_fields event_name request =
  let opt key = function
    | None -> []
    | Some value -> [ (key, J.JString value) ]
  in
  [ ("session_id", J.JString request.session_id);
    ("turn_id", J.JString request.turn_id) ]
  @ opt "agent_id" request.agent_id
  @ opt "agent_type" request.agent_type
  @ [ ( "transcript_path",
        match request.transcript_path with
        | None -> J.JNull
        | Some path -> J.JString path );
      ( "cwd",
        J.JString
          (command_input_cwd request.cwd request.tool_cwd_uri) );
      ("hook_event_name", J.JString event_name);
      ("model", J.JString request.model);
      ("permission_mode", J.JString request.permission_mode);
      ("tool_name", J.JString request.tool_name);
      ("tool_input", request.tool_input) ]

let pre_tool_use_command_input request =
  let fields = base_input_fields "PreToolUse" request in
  let fields =
    fields @ [ ("tool_use_id", J.JString request.tool_use_id) ]
  in
  let fields =
    match request.parent_tool_use_id with
    | None -> fields
    | Some parent ->
        fields
        @ [ ("parent_tool_use_id", J.JString parent);
            ("workspace_cwd", J.JString request.cwd) ]
  in
  let fields =
    match request.tool_target_is_remote with
    | None -> fields
    | Some remote ->
        fields @ [ ("tool_target_is_remote", J.JBool remote) ]
  in
  let fields =
    if request.review_only then
      fields @ [ ("review_only", J.JBool true) ]
    else fields
  in
  J.JObject fields

let post_tool_use_command_input request tool_response =
  let fields = base_input_fields "PostToolUse" request in
  let fields =
    fields
    @ [ ("tool_response", tool_response);
        ("tool_use_id", J.JString request.tool_use_id) ]
  in
  let fields =
    match request.parent_tool_use_id with
    | None -> fields
    | Some parent ->
        fields
        @ [ ("parent_tool_use_id", J.JString parent);
            ("workspace_cwd", J.JString request.cwd) ]
  in
  let fields =
    match request.tool_target_is_remote with
    | None -> fields
    | Some remote ->
        fields @ [ ("tool_target_is_remote", J.JBool remote) ]
  in
  J.JObject fields

let permission_request_command_input request =
  J.JObject (base_input_fields "PermissionRequest" request)

let json_field key = function
  | J.JObject fields -> List.assoc_opt key fields
  | _ -> None

(* ---------- parse_completed folding (events) ---------- *)

type run_result = {
  exit_code : int option;
  stdout : string;
  stderr : string;
  error : string option;
}

let run_result ?(error = None) exit_code stdout stderr =
  { exit_code; stdout; stderr; error }

type additional_context = { context : string; limit : int option }

let apply_failure handler status entries =
  if status <> D.Failed then (status, entries, None)
  else
    match handler.failure_block_reason with
    | None -> (status, entries, None)
    | Some reason ->
        ( D.Blocked,
          entries @ [ { kind = Feedback; text = reason } ],
          Some reason )

let context_entry handler contexts entries text =
  ( entries @ [ { kind = Context; text } ],
    contexts
    @ [ { context = text; limit = handler.additional_context_limit } ]
  )

type pre_tool_use_result = {
  pre_status : status;
  pre_entries : entry list;
  pre_should_block : bool;
  pre_block_reason_result : string option;
  pre_contexts : additional_context list;
  pre_updated_input_result : json option;
  pre_completion_order : int;
}

let parse_completed_pre_tool_use handler result =
  let status = ref D.Completed in
  let entries = ref [] in
  let should_block = ref false in
  let block_reason = ref None in
  let contexts = ref [] in
  let updated_input = ref None in
  (match result.error with
   | Some error ->
       status := D.Failed;
       entries := [ { kind = Error_entry; text = error } ]
   | None -> (
       match result.exit_code with
       | Some 0 -> (
           if String.trim result.stdout = "" then ()
           else begin
             match parse_pre_tool_use result.stdout with
             | Some parsed ->
                 (match parsed.pre_universal.system_message with
                  | Some message ->
                      entries :=
                        !entries
                        @ [ { kind = Warning; text = message } ]
                  | None -> ());
                 (if
                    (not handler.can_apply_control_effects)
                    || parsed.pre_invalid_reason = None
                  then
                    match parsed.pre_additional_context with
                    | Some context ->
                        let new_entries, new_contexts =
                          context_entry handler !contexts !entries
                            context
                        in
                        entries := new_entries;
                        contexts := new_contexts
                    | None -> ());
                 if handler.can_apply_control_effects then begin
                   match parsed.pre_invalid_reason with
                   | Some invalid ->
                       status := D.Failed;
                       entries :=
                         !entries
                         @ [ { kind = Error_entry; text = invalid } ]
                   | None -> (
                       match parsed.pre_block_reason with
                       | Some reason ->
                           status := D.Blocked;
                           should_block := true;
                           block_reason := Some reason;
                           entries :=
                             !entries
                             @ [ { kind = Feedback; text = reason } ]
                       | None ->
                           updated_input := parsed.pre_updated_input)
                 end
             | None ->
                 if looks_like_json result.stdout then begin
                   status := D.Failed;
                   entries :=
                     !entries
                     @ [ { kind = Error_entry;
                           text =
                             "hook returned invalid pre-tool-use \
                              JSON output" } ]
                 end
             end)
       | Some 2 when handler.can_apply_control_effects -> (
           match D.trimmed_non_empty result.stderr with
           | Some reason ->
               status := D.Blocked;
               should_block := true;
               block_reason := Some reason;
               entries :=
                 !entries @ [ { kind = Feedback; text = reason } ]
           | None ->
               status := D.Failed;
               entries :=
                 !entries
                 @ [ { kind = Error_entry;
                       text =
                         "PreToolUse hook exited with code 2 but \
                          did not write a blocking reason to stderr"
                     } ])
       | Some exit_code ->
           status := D.Failed;
           entries :=
             !entries
             @ [ { kind = Error_entry;
                   text =
                     Printf.sprintf "hook exited with code %d"
                       exit_code } ]
       | None ->
           status := D.Failed;
           entries :=
             !entries
             @ [ { kind = Error_entry;
                   text = "hook exited without a status code" } ]));
  let status, entries, failure_reason =
    apply_failure handler !status !entries
  in
  (match failure_reason with
   | Some reason ->
       should_block := true;
       block_reason := Some reason
   | None -> ());
  { pre_status = status;
    pre_entries = entries;
    pre_should_block = !should_block;
    pre_block_reason_result = !block_reason;
    pre_contexts = !contexts;
    pre_updated_input_result = !updated_input;
    pre_completion_order = 0 }

(* Competing rewrites resolve by completion order, not by
   configured order (latest_updated_input). *)
let latest_updated_input results =
  List.fold_left
    (fun best result ->
      match result.pre_updated_input_result with
      | None -> best
      | Some input -> (
          match best with
          | None -> Some (result.pre_completion_order, input)
          | Some (order, _) ->
              if result.pre_completion_order >= order then
                Some (result.pre_completion_order, input)
              else best))
    None results
  |> Option.map snd

type post_tool_use_result = {
  post_status : status;
  post_entries : entry list;
  post_should_block_result : bool;
  post_contexts : additional_context list;
  post_feedback : string list;
}

let parse_completed_post_tool_use handler result =
  let status = ref D.Completed in
  let entries = ref [] in
  let should_block = ref false in
  let contexts = ref [] in
  let feedback = ref [] in
  (match result.error with
   | Some error ->
       status := D.Failed;
       entries := [ { kind = Error_entry; text = error } ]
   | None -> (
       match result.exit_code with
       | Some 0 -> (
           if String.trim result.stdout = "" then ()
           else begin
             match parse_post_tool_use result.stdout with
             | Some parsed ->
                 (match parsed.post_universal.system_message with
                  | Some message ->
                      entries :=
                        !entries
                        @ [ { kind = Warning; text = message } ]
                  | None -> ());
                 (if
                    (not handler.can_apply_control_effects)
                    || (parsed.post_invalid_reason = None
                       && parsed.post_invalid_block_reason = None)
                  then
                    match parsed.post_additional_context with
                    | Some context ->
                        let new_entries, new_contexts =
                          context_entry handler !contexts !entries
                            context
                        in
                        entries := new_entries;
                        contexts := new_contexts
                    | None -> ());
                 if handler.can_apply_control_effects then begin
                   if not parsed.post_universal.continue_processing
                   then begin
                     status := D.Stopped;
                     let stop_text =
                       match parsed.post_universal.stop_reason with
                       | Some reason -> reason
                       | None -> "PostToolUse hook stopped execution"
                     in
                     entries :=
                       !entries
                       @ [ { kind = Stop_entry; text = stop_text } ];
                     let model_feedback =
                       match trimmed_reason parsed.post_reason with
                       | Some reason -> reason
                       | None -> stop_text
                     in
                     feedback := !feedback @ [ model_feedback ]
                   end
                   else
                     match parsed.post_invalid_reason with
                     | Some invalid ->
                         status := D.Failed;
                         entries :=
                           !entries
                           @ [ { kind = Error_entry; text = invalid } ]
                     | None -> (
                         match parsed.post_invalid_block_reason with
                         | Some invalid ->
                             status := D.Failed;
                             entries :=
                               !entries
                               @ [ { kind = Error_entry;
                                     text = invalid } ]
                         | None ->
                             if parsed.post_should_block then begin
                               status := D.Blocked;
                               should_block := true;
                               match parsed.post_reason with
                               | Some reason ->
                                   entries :=
                                     !entries
                                     @ [ { kind = Feedback;
                                           text = reason } ];
                                   feedback :=
                                     !feedback @ [ reason ]
                               | None -> ()
                             end)
                 end
             | None ->
                 if looks_like_json result.stdout then begin
                   status := D.Failed;
                   entries :=
                     !entries
                     @ [ { kind = Error_entry;
                           text =
                             "hook returned invalid post-tool-use \
                              JSON output" } ]
                 end
             end)
       | Some 2 when handler.can_apply_control_effects -> (
           match D.trimmed_non_empty result.stderr with
           | Some reason ->
               status := D.Blocked;
               should_block := true;
               entries :=
                 !entries @ [ { kind = Feedback; text = reason } ];
               feedback := !feedback @ [ reason ]
           | None ->
               status := D.Failed;
               entries :=
                 !entries
                 @ [ { kind = Error_entry;
                       text =
                         "PostToolUse hook exited with code 2 but \
                          did not write feedback to stderr" } ])
       | Some exit_code ->
           status := D.Failed;
           entries :=
             !entries
             @ [ { kind = Error_entry;
                   text =
                     Printf.sprintf "hook exited with code %d"
                       exit_code } ]
       | None ->
           status := D.Failed;
           entries :=
             !entries
             @ [ { kind = Error_entry;
                   text = "hook exited without a status code" } ]));
  let status, entries, failure_reason =
    apply_failure handler !status !entries
  in
  (match failure_reason with
   | Some reason ->
       should_block := true;
       feedback := !feedback @ [ reason ]
   | None -> ());
  { post_status = status;
    post_entries = entries;
    post_should_block_result = !should_block;
    post_contexts = !contexts;
    post_feedback = !feedback }

type permission_request_result = {
  permission_status : status;
  permission_entries : entry list;
  permission_decision_result : permission_decision option;
}

let parse_completed_permission_request handler result =
  let status = ref D.Completed in
  let entries = ref [] in
  let decision = ref None in
  (match result.error with
   | Some error ->
       status := D.Failed;
       entries := [ { kind = Error_entry; text = error } ]
   | None -> (
       match result.exit_code with
       | Some 0 -> (
           if String.trim result.stdout = "" then ()
           else begin
             match parse_permission_request result.stdout with
             | Some parsed ->
                 (match parsed.permission_universal.system_message with
                  | Some message ->
                      entries :=
                        !entries
                        @ [ { kind = Warning; text = message } ]
                  | None -> ());
                 if handler.can_apply_control_effects then begin
                   match parsed.permission_invalid_reason with
                   | Some invalid ->
                       status := D.Failed;
                       entries :=
                         !entries
                         @ [ { kind = Error_entry; text = invalid } ]
                   | None -> (
                       match parsed.permission_decision with
                       | Some Allow ->
                           (* Environment authority may restrict
                              the controller policy, never grant
                              it. *)
                           if not handler.environment_source then
                             decision := Some Allow
                       | Some (Deny message) ->
                           status := D.Blocked;
                           entries :=
                             !entries
                             @ [ { kind = Feedback; text = message } ];
                           decision := Some (Deny message)
                       | None -> ())
                 end
             | None ->
                 if looks_like_json result.stdout then begin
                   status := D.Failed;
                   entries :=
                     !entries
                     @ [ { kind = Error_entry;
                           text =
                             "hook returned invalid \
                              permission-request JSON output" } ]
                 end
             end)
       | Some 2 when handler.can_apply_control_effects -> (
           match D.trimmed_non_empty result.stderr with
           | Some message ->
               status := D.Blocked;
               entries :=
                 !entries @ [ { kind = Feedback; text = message } ];
               decision := Some (Deny message)
           | None ->
               status := D.Failed;
               entries :=
                 !entries
                 @ [ { kind = Error_entry;
                       text =
                         "PermissionRequest hook exited with code \
                          2 but did not write a denial reason to \
                          stderr" } ])
       | Some exit_code ->
           status := D.Failed;
           entries :=
             !entries
             @ [ { kind = Error_entry;
                   text =
                     Printf.sprintf "hook exited with code %d"
                       exit_code } ]
       | None ->
           status := D.Failed;
           entries :=
             !entries
             @ [ { kind = Error_entry;
                   text = "hook exited without a status code" } ]));
  let status, entries, failure_reason =
    apply_failure handler !status !entries
  in
  (match failure_reason with
   | Some message -> decision := Some (Deny message)
   | None -> ());
  { permission_status = status;
    permission_entries = entries;
    permission_decision_result = !decision }

(* Any deny wins immediately; otherwise the last allow stands. *)
let resolve_permission_request_decision decisions =
  let rec go resolved = function
    | [] -> resolved
    | Allow :: rest -> go (Some Allow) rest
    | Deny message :: _ -> Some (Deny message)
  in
  go None decisions

(* ---------- serialization failure (common.rs) ---------- *)

type completed_event = {
  completed_run_id : string;
  completed_status : status;
  completed_entries : entry list;
}

let serialization_failure_events handlers error_message =
  handlers
  |> List.filter (fun handler -> not handler.executor_scoped)
  |> List.map (fun handler ->
         let status, entries, _ =
           apply_failure handler D.Failed
             [ { kind = Error_entry; text = error_message } ]
         in
         { completed_run_id = run_id handler;
           completed_status = status;
           completed_entries = entries })

let serialization_failure_events_for_tool_use handlers error_message
    tool_use_id =
  serialization_failure_events handlers error_message
  |> List.map (fun event ->
         { event with
           completed_run_id =
             event.completed_run_id ^ ":" ^ tool_use_id })

let failure_block_reason_of_completed events =
  let rec find = function
    | [] -> None
    | event :: rest ->
        if event.completed_status <> D.Blocked then find rest
        else (
          match
            List.find_opt
              (fun entry -> entry.kind = Feedback)
              event.completed_entries
          with
          | Some entry -> Some entry.text
          | None -> find rest)
  in
  find events
