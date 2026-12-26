(* Strict serde-shape validation for the model-catalog
   interiors that the total decoders in Codex_openai_models
   fill leniently: ModelMessages tree, ModelAccessPrograms
   and GuardianModelPolicy (openai_models.rs,
   openai_models/{access_programs,guardian,guardian_v2,
   plugins,memento_v2,incremental_tools}.rs).  Upstream serde
   derive rejects wrong-typed known fields, duplicated known
   fields (aliases count as the same field) and missing
   required fields, while unknown fields are ignored and
   the documented tolerances stay tolerant: unknown
   access-program / daybreak / guardian-mode strings degrade
   exactly as upstream, and intelligent_ui_instructions is
   DefaultOnError.  The validators run before the total
   decoders fill fields, so a forged catalog entry is a
   deserialize Error instead of fabricated or silently
   cleared instructions, approval templates or review
   policy. *)

module J = Codex_json

type field_kind =
  | Opt_string (* Option<String>: missing/null/string *)
  | Req_string
  | Opt_bool
  | Default_bool (* bool with serde default: missing ok, null errors *)
  | Default_string (* enum with serde(other)/default: any string *)
  | Opt_enum of string list
  | Opt_effort (* Option<ReasoningEffort>: non-empty string *)
  | Opt_u16
  | Opt_u32
  | Req_u32
  | Opt_usize
  | Req_i64
  | Req_number (* serde_json::Number *)
  | Req_string_list
  | Opt_string_list
  | Opt_string_map (* Option<BTreeMap<String, String>> *)
  | Opt_object of field_spec list
  | Default_on_error (* intelligent_ui_instructions *)

and field_spec = { names : string list; kind : field_kind }

let field name kind = { names = [ name ]; kind }
let opt_strings names = List.map (fun name -> field name Opt_string) names

let err ctx name expected =
  Error (Printf.sprintf "%s.%s: expected %s" ctx name expected)

(* Integer wire text: optional minus, digits only (the JSON
   parser never produces other spellings; constructed values
   must not smuggle hex/underscore forms past the check). *)
let int64_of_wire = function
  | J.Number text ->
      let n = String.length text in
      let start = if n > 0 && text.[0] = '-' then 1 else 0 in
      let rec digits i =
        i = n || (text.[i] >= '0' && text.[i] <= '9' && digits (i + 1))
      in
      if n > start && digits start then
        try Some (Int64.of_string text) with _ -> None
      else None
  | _ -> None

let bounded ctx name lo hi value =
  match int64_of_wire value with
  | Some i when i >= lo && i <= hi -> Ok ()
  | _ -> err ctx name "integer in range"

let rec validate_kind ctx name kind value =
  match kind, value with
  | Default_on_error, _ -> Ok ()
  | Opt_string, (J.Null | J.String _) -> Ok ()
  | Opt_string, _ -> err ctx name "string"
  | Req_string, J.String _ -> Ok ()
  | Req_string, _ -> err ctx name "string"
  | Opt_bool, (J.Null | J.Bool _) -> Ok ()
  | Opt_bool, _ -> err ctx name "bool"
  | Default_bool, J.Bool _ -> Ok ()
  | Default_bool, _ -> err ctx name "bool"
  | Default_string, J.String _ -> Ok ()
  | Default_string, _ -> err ctx name "string"
  | Opt_enum _, J.Null -> Ok ()
  | Opt_enum variants, J.String s ->
      if List.mem s variants then Ok ()
      else
        Error (Printf.sprintf "%s.%s: unknown variant `%s`" ctx name s)
  | Opt_enum _, _ -> err ctx name "string"
  | Opt_effort, J.Null -> Ok ()
  | Opt_effort, J.String "" ->
      Error (Printf.sprintf "%s.%s: reasoning_effort must not be empty" ctx name)
  | Opt_effort, J.String _ -> Ok ()
  | Opt_effort, _ -> err ctx name "string"
  | Opt_u16, J.Null -> Ok ()
  | Opt_u16, v -> bounded ctx name 0L 65535L v
  | Opt_u32, J.Null -> Ok ()
  | Opt_u32, v -> bounded ctx name 0L 4294967295L v
  | Req_u32, v -> bounded ctx name 0L 4294967295L v
  | Opt_usize, J.Null -> Ok ()
  | Opt_usize, v -> bounded ctx name 0L Int64.max_int v
  | Req_i64, v -> (
      match int64_of_wire v with
      | Some _ -> Ok ()
      | None -> err ctx name "i64")
  | Req_number, J.Number _ -> Ok ()
  | Req_number, _ -> err ctx name "number"
  | Req_string_list, J.Array xs ->
      if List.for_all (function J.String _ -> true | _ -> false) xs then
        Ok ()
      else err ctx name "string list"
  | Req_string_list, _ -> err ctx name "array"
  | Opt_string_list, J.Null -> Ok ()
  | Opt_string_list, v -> validate_kind ctx name Req_string_list v
  | Opt_string_map, J.Null -> Ok ()
  | Opt_string_map, J.Object entries ->
      if
        List.for_all
          (fun (_, v) -> match v with J.String _ -> true | _ -> false)
          entries
      then Ok ()
      else err ctx name "string map"
  | Opt_string_map, _ -> err ctx name "object"
  | Opt_object _, J.Null -> Ok ()
  | Opt_object spec, (J.Object _ as v) ->
      validate_object (ctx ^ "." ^ name) spec v
  | Opt_object _, _ -> err ctx name "object"

and validate_object ctx spec json =
  match json with
  | J.Object fields ->
      let occurrences names =
        List.filter (fun (k, _) -> List.mem k names) fields
      in
      let rec go = function
        | [] -> Ok ()
        | { names; kind } :: rest -> (
            match occurrences names with
            | _ :: _ :: _ ->
                Error
                  (Printf.sprintf "%s: duplicate field `%s`" ctx
                     (List.hd names))
            | [ (name, value) ] -> (
                match validate_kind ctx name kind value with
                | Ok () -> go rest
                | Error _ as e -> e)
            | [] -> (
                match kind with
                | Req_string | Req_u32 | Req_i64 | Req_number
                | Req_string_list ->
                    Error
                      (Printf.sprintf "%s: missing field `%s`" ctx
                         (List.hd names))
                | _ -> go rest))
      in
      go spec
  | _ -> Error (Printf.sprintf "%s: expected object" ctx)

let tool_message_spec = opt_strings [ "description"; "parameters" ]

let tool_section_spec string_fields tool_fields =
  opt_strings string_fields
  @ List.map (fun name -> field name (Opt_object tool_message_spec)) tool_fields

let multi_agent_tool_spec =
  tool_section_spec []
    [ "spawn_agent"; "send_message"; "followup_task"; "wait_agent";
      "interrupt_agent"; "stop_agent"; "list_agents"; "create_channel";
      "get_channels"; "list_threads"; "search_posts"; "read_thread";
      "read_post"; "subscribe"; "unsubscribe"; "post" ]

let incremental_tool_messages_spec =
  opt_strings
    [ "tool_update_hint"; "removed_tools_header";
      "removed_namespaces_header";
      "added_direct_tool_namespaces_header";
      "removed_direct_tool_namespaces_header";
      "deferred_tools_exec_header"; "deferred_tools_search_header";
      "namespace_instructions_prefix";
      "namespace_instructions_cleared"; "exec_tools_update_hint";
      "exec_tools_removed_definitions_header" ]

let tool_messages_spec =
  [ field "history"
      (Opt_object
         (tool_section_spec [ "namespace_description" ]
            [ "list_windows"; "list_items"; "read_item"; "search_contents" ]));
    field "notes"
      (Opt_object
         (tool_section_spec [ "namespace_description" ]
            [ "list_files_by_prefix"; "read_file"; "search_contents";
              "append_to_file"; "write_file" ]));
    field "context_management"
      (Opt_object
         (tool_section_spec [] [ "new_context"; "get_context_remaining" ]));
    field "incremental_tools" (Opt_object incremental_tool_messages_spec);
    field "functions_namespace_functions_description_prefixes"
      Opt_string_map;
    field "description_prefix_budget_bytes" Opt_usize;
    field "indirect_description_prefixes"
      (Opt_object
         [ field "namespaces" Opt_string_map;
           field "builtin_tool_namespaces" Opt_string_map;
           field "mcp_servers" Opt_string_map ]);
    field "send_user_message_async" (Opt_object tool_message_spec);
    field "send_message_to_user_async" (Opt_object tool_message_spec);
    field "multi_agent" (Opt_object multi_agent_tool_spec);
    field "code_mode"
      (Opt_object
         (tool_section_spec
            [ "deferred_nested_tools_guidance"; "mcp_typescript_preamble" ]
            [ "exec"; "wait" ]));
    field "mcp_resources"
      (Opt_object
         (tool_section_spec []
            [ "list_mcp_resources"; "list_mcp_resource_templates";
              "read_mcp_resource" ])) ]

let approval_messages_spec =
  opt_strings
    [ "on_request"; "on_request_auto_review"; "never"; "unless_trusted" ]
  @ [ { names = [ "request_permissions"; "request_permissions_tool" ];
        kind = Opt_string };
      field "auto_review_suffix" Opt_string;
      field "granular"
        (Opt_object
           (opt_strings
              [ "intro"; "prompted_categories"; "rejected_categories" ])) ]

let guardian_v2_spec =
  [ field "async_classifier_mode"
      (Opt_enum [ "snapshot"; "conversation" ]);
    field "async_classifier_conversation_token_limit" Opt_usize;
    field "classifier_instructions" Opt_string;
    field "review_threshold_basis_points" Opt_u16;
    field "max_tool_call_lag" Opt_usize;
    field "reasoning_effort" Opt_effort;
    field "transcript"
      (Opt_object
         [ field "sources" Opt_string_list;
           field "include_images" Opt_bool;
           field "max_message_entry_tokens" Opt_usize;
           field "max_tool_entry_tokens" Opt_usize;
           field "max_message_transcript_tokens" Opt_usize;
           field "max_tool_transcript_tokens" Opt_usize;
           field "max_recent_non_user_entries" Opt_usize ]);
    field "max_action_tokens" Opt_usize;
    field "max_classifier_instruction_tokens" Opt_usize;
    field "reuse_parent_compaction" Opt_bool;
    field "max_parent_compaction_tokens" Opt_usize ]

let model_messages_spec =
  [ field "async_compaction"
      (Opt_object (opt_strings [ "before_suffix"; "after_suffix" ]));
    field "persistent_turn_budget"
      (Opt_object
         [ field "instructions" Req_string;
           field "deadline_template" Req_string;
           field "budget_seconds" Req_u32;
           field "refresh_interval_seconds" Opt_u32 ]);
    field "persistent_cost_budget"
      (Opt_object
         [ field "initial_budget" Req_number;
           field "cost_per_second" Req_number;
           field "cost_per_prefill_token" Req_number;
           field "cost_per_decode_token" Req_number;
           field "refresh_interval_seconds" Opt_u32 ]);
    field "apps" (Opt_object (opt_strings [ "usage_instructions" ]));
    field "plugins"
      (Opt_object
         [ field "generic"
             (Opt_object (opt_strings [ "intro"; "usage_instructions" ]));
           field "selected"
             (Opt_object
                (opt_strings
                   [ "intro"; "search_tools"; "skill_namespace"; "apps";
                     "mcp_servers"; "closing"; "omitted" ]));
           field "recommendations"
             (Opt_object (opt_strings [ "intro" ])) ]);
    field "content_filter_guidance" Opt_string;
    field "persistent_instructions" Opt_string;
    field "tools" (Opt_object tool_messages_spec);
    field "instructions_template" Opt_string;
    field "approvals" (Opt_object approval_messages_spec);
    field "collaboration_modes"
      (Opt_object (opt_strings [ "initial"; "default"; "plan" ]));
    field "auto_review"
      (Opt_object
         (field "deny_threshold_basis_points" Opt_u16
          :: opt_strings
               [ "policy"; "policy_template"; "node_repl_policy";
                 "rejection_instructions"; "timeout_instructions" ]));
    field "permissions"
      (Opt_object
         (opt_strings
            [ "danger_full_access"; "workspace_write"; "read_only";
              "approved_prefixes"; "approved_command_prefix_saved";
              "writable_root"; "writable_roots"; "omitted_paths";
              "denied_reads" ]));
    field "multi_agent"
      (Opt_object
         [ field "role" (Opt_object (opt_strings [ "root"; "subagent" ]));
           field "mode"
             (Opt_object
                (opt_strings [ "explicit"; "proactive"; "hint_text" ])) ]);
    field "token_budget"
      (Opt_object
         [ field "enabled" Default_bool;
           field "use_history_notes_extension" Default_bool;
           field "history_notes_tools_in_code_mode" Default_bool;
           field "history_notes_api_version" Opt_string;
           field "reminder_threshold_tokens" Req_i64;
           field "reminder_message_template" Req_string;
           field "guidance_message" Req_string;
           field "auto_compact_fallback_prompt" Req_string;
           field "auto_compact_fallback_buffer_tokens" Req_i64 ]);
    field "guardian_v2" (Opt_object guardian_v2_spec);
    field "confirmation_policies"
      (Opt_object (opt_strings [ "browser_use"; "computer_use" ]));
    field "intelligent_ui_instructions" Default_on_error ]

(* ModelMessages interior; [json] is the model_messages
   object itself (missing/null handled by the caller). *)
let model_messages_validate_r json =
  validate_object "model_messages" model_messages_spec json

(* ModelAccessPrograms: cyber is a required Vec<String>
   (unknown programs are filtered by the decoder, wrong
   types error); daybreak_availability is a serde(other)
   enum, so unknown strings degrade but wrong types error. *)
let access_programs_validate_r json =
  validate_object "available_access_programs"
    [ field "cyber" Req_string_list;
      field "daybreak_availability" Default_string ]
    json

(* Direct GuardianV2ModelConfig / IncrementalToolMessages
   deserialize (guardian_v2.rs / incremental_tools.rs,
   unit-test round 10): the same specs the catalog interiors
   use, applied to the object itself, so a forged interior
   errors instead of fabricating or clearing review policy
   or tool notices through the total decoders. *)
let guardian_v2_validate_r json =
  validate_object "guardian_v2" guardian_v2_spec json

let incremental_tool_messages_validate_r json =
  validate_object "incremental_tools" incremental_tool_messages_spec json

(* GuardianModelPolicy: scope modes are Option<serde(other)
   enum>, other_tools/unscored_action are defaulted
   serde(other) enums; wrong types error rather than
   silently disabling review. *)
let guardian_policy_validate_r json =
  validate_object "guardian"
    (opt_strings
       [ "computer_use"; "shell"; "file_changes"; "mcp"; "network";
         "permissions" ]
     @ [ field "other_tools" Default_string;
         field "unscored_action" Default_string;
         field "initial_cua_call" Opt_bool;
         field "sandboxed_exec_commands" Opt_bool ])
    json
