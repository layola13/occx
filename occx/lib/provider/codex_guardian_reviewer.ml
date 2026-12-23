(* Guardian reviewer inference surface at the provider
   boundary.
   Upstream: core/src/client.rs (guardian_replay_tools,
   is_guardian_reviewer, additional_tools activation),
   core/src/responses_metadata.rs (CodexResponsesMetadata,
   turn-metadata payload + bounded fitting, extra-metadata
   validation, subagent header/kind),
   tools/src/tool_search.rs (deferred_namespace),
   tools/src/responses_api.rs (ResponsesApiNamespace,
   default_namespace_description),
   ext/guardian-reviewer/src/model.rs (select_review_model,
   preferred_reasoning_effort),
   thread-context-ids/src/lib.rs (request_ids.id_by_content),
   utils/string/src/json.rs (to_ascii_json_string, in
   Codex_json).
   Reuse: Codex_json/Codex_encoding_utilities (SHA-1 mechanism搬自 ococ
   lib/machine_link.ml for UUIDv5), Codex_models catalog
   types, Codex_turn_assembly request shaping (this module
   supplies the declaration/metadata values it previously
   took caller-supplied). No ococ guardian equivalent exists
   (opencode has no guardian reviewer), so the semantics are
   transcribed new; transport remains sqrequest via
   Codex_transport/Codex_responses_websocket. *)

module J = Codex_json
module U = Codex_encoding_utilities
module M = Codex_models

(* ---------- content-addressed request ids ----------
   ThreadContextIds::request_ids: namespace = UUIDv5(OID,
   thread_id string); id_by_content(kind, content) =
   "{kind}_{UUIDv5(namespace, content)}" (ResponseItemId
   with_suffix). *)

let request_id_namespace thread_id =
  match
    U.uuid_parse_bytes (U.uuid_v5 ~namespace:U.uuid_namespace_oid thread_id)
  with
  | Some bytes -> bytes
  | None -> U.uuid_namespace_oid

let id_by_content ~thread_id ~kind content =
  kind ^ "_" ^ U.uuid_v5 ~namespace:(request_id_namespace thread_id) content

let additional_tools_id ~thread_id tools_json =
  id_by_content ~thread_id ~kind:"at" tools_json

let base_instructions_id ~thread_id text =
  id_by_content ~thread_id ~kind:"msg" text

(* ---------- guardian replay tool declaration ---------- *)

let default_function_namespace = "functions"

let default_namespace_description namespace_name =
  if namespace_name = default_function_namespace then ""
  else Printf.sprintf "Tools in the %s namespace." namespace_name

(* A declaration entry is a namespace tool JSON object:
   {"type":"function", name, description, strict,
    defer_loading?, parameters} or {"type":"custom", ...}.
   output_schema is serde-skip upstream and never present. *)
let declaration_name declaration = J.get_string "name" declaration

let declaration_tools declaration =
  match J.get "tools" declaration with
  | Some (J.Arr tools) -> tools
  | _ -> []

let set_json_field name value = function
  | J.Obj fields ->
      let fields = List.remove_assoc name fields in
      J.obj (fields @ [ (name, value) ])
  | other -> other

let remove_json_field name = function
  | J.Obj fields -> J.obj (List.remove_assoc name fields)
  | other -> other

(* deferred_namespace: blank description gets the default;
   every tool defers loading; function tools drop
   output_schema (and the MCP schema byte cap, which is not
   serialized). Field order: defer_loading sits between
   strict and parameters for functions, between description
   and format for custom tools (declaration order). *)
let deferred_tool tool =
  match J.get_string "type" tool with
  | Some "function" -> (
      match tool with
      | J.Obj fields ->
          let fields = List.remove_assoc "defer_loading" fields in
          let fields = List.remove_assoc "output_schema" fields in
          let rec insert = function
            | [] -> [ ("defer_loading", J.bool true) ]
            | ("parameters", _) :: _ as rest ->
                ("defer_loading", J.bool true) :: rest
            | field :: rest -> field :: insert rest
          in
          J.obj (insert fields)
      | other -> other)
  | Some "custom" -> (
      match tool with
      | J.Obj fields ->
          let fields = List.remove_assoc "defer_loading" fields in
          let rec insert = function
            | [] -> [ ("defer_loading", J.bool true) ]
            | ("format", _) :: _ as rest ->
                ("defer_loading", J.bool true) :: rest
            | field :: rest -> field :: insert rest
          in
          J.obj (insert fields)
      | other -> other)
  | _ -> tool

let deferred_namespace declaration =
  let name = Option.value (declaration_name declaration) ~default:"" in
  let description =
    match J.get_string "description" declaration with
    | Some d when String.trim d <> "" -> d
    | _ -> default_namespace_description name
  in
  J.obj
    [
      ("type", J.str "namespace");
      ("name", J.str name);
      ("description", J.str description);
      ("tools", J.arr (List.map deferred_tool (declaration_tools declaration)));
    ]

(* Retained-item selection for replay: a declaration entry
   survives only when it is a Function tool and some input
   item is a function_call with namespace = declaration name
   and name = tool name. Custom entries never survive. *)
let retained_replay_tools declaration input =
  let namespace = declaration_name declaration in
  List.filter
    (fun tool ->
      J.get_string "type" tool = Some "function"
      &&
      match (namespace, J.get_string "name" tool) with
      | Some ns, Some tool_name ->
          List.exists
            (fun item ->
              J.get_string "type" item = Some "function_call"
              && J.get_string "namespace" item = Some ns
              && J.get_string "name" item = Some tool_name)
            input
      | _ -> false)
    (declaration_tools declaration)

(* guardian_replay_tools: retain, defer, serialize as the
   top-level tools array ([ToolSpec::Namespace]). *)
let guardian_replay_tools declaration input =
  let retained = retained_replay_tools declaration input in
  let namespace =
    match declaration with
    | J.Obj fields ->
        J.obj
          (List.map
             (fun (k, v) -> if k = "tools" then (k, J.arr retained) else (k, v))
             fields)
    | other -> other
  in
  J.arr [ deferred_namespace namespace ]

(* Activation rule (client.rs): replay without an existing
   additional_tools item needs an (possibly empty-tools)
   additional_tools prefix item so deferral is permitted;
   replay on a non-OpenAI provider is an error. *)
let guardian_replay_needs_activation ~has_replay_tool input =
  has_replay_tool
  && not
       (List.exists
          (fun item -> J.get_string "type" item = Some "additional_tools")
          input)

let guardian_replay_provider_error ~has_replay_tool ~is_openai =
  if has_replay_tool && not is_openai then
    Some "Encrypted MCP review requires OpenAI Responses"
  else None

(* is_guardian_reviewer: x-codex-guardian == "reviewer" *)
let is_guardian_reviewer headers =
  List.exists
    (fun (k, v) -> String.lowercase_ascii k = "x-codex-guardian" && v = "reviewer")
    headers

(* ---------- reviewer model / reasoning selection ----------
   ext/guardian-reviewer/src/model.rs *)

let preferred_reasoning_effort (model : M.model_info) fallback =
  if
    List.exists
      (fun (level : M.reasoning_effort_preset) -> level.effort = M.Low)
      model.supported_reasoning_levels
  then Some M.Low
  else fallback

type review_model = {
  review_model_id : string;
  review_reasoning_effort : M.reasoning_effort option;
  review_default_model_id : string;
  review_catalog_contains_auto_review : bool;
  review_model_overridden : bool;
  review_model_override : string option;
}

(* select_catalog_reviewer: exact slug match in the catalog *)
let select_catalog_reviewer catalog slug =
  List.find_opt (fun (model : M.model_info) -> model.slug = slug) catalog

let select_review_model ~(parent_model : M.model_info) ~parent_reasoning_effort
    ~default_review_model_id ~available_models =
  let model_override = parent_model.auto_review_model_override in
  let review_model_id = Option.value model_override ~default:default_review_model_id in
  let catalog_contains =
    List.exists
      (fun (model : M.model_info) -> model.slug = default_review_model_id)
      available_models
  in
  let reviewer = select_catalog_reviewer available_models review_model_id in
  let guardian_model, guardian_effort =
    match reviewer with
    | Some model ->
        ( review_model_id,
          preferred_reasoning_effort model
            (Some
               (Option.value model.default_reasoning_level
                  ~default:M.Effort_none)) )
    | None ->
        ( Option.value model_override ~default:parent_model.slug,
          preferred_reasoning_effort parent_model
            (match parent_reasoning_effort with
             | Some _ as effort -> effort
             | None -> parent_model.default_reasoning_level) )
  in
  ( {
      review_model_id = guardian_model;
      review_reasoning_effort = guardian_effort;
      review_default_model_id = default_review_model_id;
      review_catalog_contains_auto_review = catalog_contains;
      review_model_overridden = model_override <> None;
      review_model_override = model_override;
    },
    reviewer )

(* ---------- turn metadata (responses_metadata.rs) ---------- *)

let max_turn_metadata_bytes = 8096
let max_extra_metadata_entries = 16
let max_extra_metadata_key_bytes = 64
let max_extra_metadata_value_bytes = 128

let reserved_metadata_keys =
  [
    "x-codex-cyber-fallback";
    "ws_request_header_oai_client_session";
    "guardian_credits_requested";
    "guardian_recorded_items";
    "installation_id";
    "x-codex-installation-id";
    "session_id";
    "thread_id";
    "agent_name";
    "turn_id";
    "window_id";
    "window_number";
    "context_window_id";
    "x-codex-window-id";
    "x-codex-turn-metadata";
    "x-codex-parent-thread-id";
    "x-openai-subagent";
    "request_kind";
    "compaction";
    "code_mode_tool_names";
    "tool_namespaces_info";
    "turn_started_at_unix_ms";
    "history_ingest_requested";
    "analytics_enabled";
    "history_initialization";
    "forked_from_thread_id";
    "forked_from_ordinal_exclusive";
    "parent_thread_id";
    "parent_turn_id";
    "root_turn_id";
    "sampling_request_id";
    "predecessor_response_ids";
    "subagent_kind";
    "thread_source";
    "turn_trigger";
    "sandbox";
    "sandbox_mode";
    "auto_review_enabled";
    "node_repl_auto_review_required";
    "node_repl_disabled";
    "workspaces";
  ]

let backward_compatible_reserved_metadata_keys =
  [
    "sampling_request_id";
    "predecessor_response_ids";
    "ws_request_header_oai_client_session";
    "guardian_recorded_items";
    "window_number";
    "forked_from_ordinal_exclusive";
    "analytics_enabled";
  ]

let valid_extra_metadata_key key =
  String.length key > 0
  && ((key.[0] >= 'a' && key.[0] <= 'z') || (key.[0] >= 'A' && key.[0] <= 'Z'))
  && String.for_all
       (fun c ->
         (c >= 'a' && c <= 'z')
         || (c >= 'A' && c <= 'Z')
         || (c >= '0' && c <= '9')
         || c = '_' || c = '.' || c = '-')
       key

let validate_extra_metadata extra =
  let rec go count = function
    | [] -> Ok ()
    | (key, value) :: rest ->
        let count = count + 1 in
        if count > max_extra_metadata_entries then
          Error "responses_api_metadata may contain at most 16 entries"
        else if
          String.length key > max_extra_metadata_key_bytes
          || not (valid_extra_metadata_key key)
        then Error "responses_api_metadata keys must be short ASCII identifiers"
        else if
          List.mem key reserved_metadata_keys
          && not (List.mem key backward_compatible_reserved_metadata_keys)
        then Error "responses_api_metadata contains a reserved key"
        else if String.length value > max_extra_metadata_value_bytes then
          Error "responses_api_metadata values may contain at most 128 bytes"
        else go count rest
  in
  go 0 extra

(* filter_extra_metadata: reserved keys dropped, BTreeMap
   (sorted) result *)
let filter_extra_metadata extra =
  extra
  |> List.filter (fun (key, _) -> not (List.mem key reserved_metadata_keys))
  |> List.sort (fun (a, _) (b, _) -> String.compare a b)

type compaction_turn_metadata = {
  compaction_trigger : string;
  compaction_reason : string;
  compaction_implementation : string;
  compaction_phase : string;
  compaction_strategy : string;
}

(* CompactionTurnMetadata::new: strategy is always Memento *)
let compaction_turn_metadata ~trigger ~reason ~implementation ~phase =
  {
    compaction_trigger = trigger;
    compaction_reason = reason;
    compaction_implementation = implementation;
    compaction_phase = phase;
    compaction_strategy = "memento";
  }

let compaction_turn_metadata_to_json c =
  J.obj
    [
      ("trigger", J.str c.compaction_trigger);
      ("reason", J.str c.compaction_reason);
      ("implementation", J.str c.compaction_implementation);
      ("phase", J.str c.compaction_phase);
      ("strategy", J.str c.compaction_strategy);
    ]

type request_kind =
  | Request_turn
  | Request_prewarm
  | Request_compaction of compaction_turn_metadata
  | Request_memory

let request_kind_metadata = function
  | Request_turn -> ("turn", None)
  | Request_prewarm -> ("prewarm", None)
  | Request_compaction c -> ("compaction", Some c)
  | Request_memory -> ("memory", None)

let request_kind_has_thread_identity = function
  | Request_memory -> false
  | _ -> true

type turn_metadata_workspace = {
  workspace_associated_remote_urls : (string * string) list option;
  workspace_latest_git_commit_hash : string option;
  workspace_has_changes : bool option;
}

let workspace_to_json workspace =
  let fields = [] in
  let fields =
    match workspace.workspace_associated_remote_urls with
    | Some urls ->
        fields
        @ [
            ( "associated_remote_urls",
              J.obj
                (List.map
                   (fun (name, url) -> (name, J.str url))
                   (List.sort
                      (fun (a, _) (b, _) -> String.compare a b)
                      urls)) );
          ]
    | None -> fields
  in
  let fields =
    match workspace.workspace_latest_git_commit_hash with
    | Some hash -> fields @ [ ("latest_git_commit_hash", J.str hash) ]
    | None -> fields
  in
  let fields =
    match workspace.workspace_has_changes with
    | Some changes -> fields @ [ ("has_changes", J.bool changes) ]
    | None -> fields
  in
  J.obj fields

type turn_metadata = {
  tm_guardian_recorded_items : bool;
  tm_installation_id : string;
  tm_session_id : string;
  tm_thread_id : string;
  tm_agent_name : string option;
  tm_turn_id : string option;
  tm_window_id : string;
  tm_window_number : int64 option;
  tm_context_window_id : string option;
  tm_request_kind : request_kind option;
  tm_history_initialization : string option;
  tm_forked_from_thread_id : string option;
  tm_forked_from_ordinal_exclusive : int64 option;
  tm_parent_thread_id : string option;
  tm_parent_turn_id : string option;
  tm_root_turn_id : string option;
  tm_sampling_request_id : string option;
  tm_predecessor_response_ids : string list option;
  tm_subagent_kind : string option;
  tm_thread_source : string option;
  tm_turn_trigger : string option;
  tm_sandbox : string option;
  tm_sandbox_mode : string option;
  tm_auto_review_enabled : bool option;
  tm_node_repl_auto_review_required : bool option;
  tm_node_repl_disabled : bool option;
  tm_workspaces : (string * turn_metadata_workspace) list;
  tm_tool_namespaces_info : J.t option;
  tm_turn_started_at_unix_ms : int64 option;
  tm_history_ingest_requested : bool option;
  tm_analytics_enabled : bool option;
  tm_extra : (string * string) list;
}

let turn_metadata_create ~installation_id ~session_id ~thread_id ~window_id =
  {
    tm_guardian_recorded_items = false;
    tm_installation_id = installation_id;
    tm_session_id = session_id;
    tm_thread_id = thread_id;
    tm_agent_name = None;
    tm_turn_id = None;
    tm_window_id = window_id;
    tm_window_number = None;
    tm_context_window_id = None;
    tm_request_kind = None;
    tm_history_initialization = None;
    tm_forked_from_thread_id = None;
    tm_forked_from_ordinal_exclusive = None;
    tm_parent_thread_id = None;
    tm_parent_turn_id = None;
    tm_root_turn_id = None;
    tm_sampling_request_id = None;
    tm_predecessor_response_ids = None;
    tm_subagent_kind = None;
    tm_thread_source = None;
    tm_turn_trigger = None;
    tm_sandbox = None;
    tm_sandbox_mode = None;
    tm_auto_review_enabled = None;
    tm_node_repl_auto_review_required = None;
    tm_node_repl_disabled = None;
    tm_workspaces = [];
    tm_tool_namespaces_info = None;
    tm_turn_started_at_unix_ms = None;
    tm_history_ingest_requested = None;
    tm_analytics_enabled = None;
    tm_extra = [];
  }

let has_turn_metadata tm = tm.tm_request_kind <> None

(* turn_metadata_payload: identity fields gate on request
   kind (Memory has no thread identity; no kind has thread
   identity but not request identity). Extra metadata is
   flattened after the owned fields, BTreeMap-sorted. *)
let turn_metadata_payload_json ?(include_internal = false)
    ?(include_tool_namespaces = true) ?workspaces_override tm =
  let kind_value, compaction =
    match tm.tm_request_kind with
    | None -> (None, None)
    | Some kind ->
        let value, compaction = request_kind_metadata kind in
        (Some value, compaction)
  in
  let has_thread_identity =
    match tm.tm_request_kind with
    | None -> true
    | Some kind -> request_kind_has_thread_identity kind
  in
  let has_request_identity =
    match tm.tm_request_kind with
    | Some kind -> request_kind_has_thread_identity kind
    | None -> false
  in
  let fields = ref [] in
  let add name value = fields := !fields @ [ (name, value) ] in
  let add_opt_str name = function
    | Some value -> add name (J.str value)
    | None -> ()
  in
  let add_opt_bool name = function
    | Some value -> add name (J.bool value)
    | None -> ()
  in
  let add_opt_i64 name = function
    | Some value -> add name (J.int64 value)
    | None -> ()
  in
  if tm.tm_guardian_recorded_items then
    add "guardian_recorded_items" (J.bool true);
  if has_request_identity then add "installation_id" (J.str tm.tm_installation_id);
  if has_thread_identity then add "session_id" (J.str tm.tm_session_id);
  if has_thread_identity then add "thread_id" (J.str tm.tm_thread_id);
  if has_thread_identity then add_opt_str "agent_name" tm.tm_agent_name;
  add_opt_str "turn_id" tm.tm_turn_id;
  if has_request_identity then add "window_id" (J.str tm.tm_window_id);
  if has_request_identity then add_opt_i64 "window_number" tm.tm_window_number;
  if has_request_identity then
    add_opt_str "context_window_id" tm.tm_context_window_id;
  add_opt_str "request_kind" kind_value;
  add_opt_str "history_initialization" tm.tm_history_initialization;
  add_opt_str "forked_from_thread_id" tm.tm_forked_from_thread_id;
  add_opt_i64 "forked_from_ordinal_exclusive"
    tm.tm_forked_from_ordinal_exclusive;
  add_opt_str "parent_thread_id" tm.tm_parent_thread_id;
  add_opt_str "parent_turn_id" tm.tm_parent_turn_id;
  add_opt_str "root_turn_id" tm.tm_root_turn_id;
  if include_internal then begin
    add_opt_str "sampling_request_id" tm.tm_sampling_request_id;
    match tm.tm_predecessor_response_ids with
    | Some ids -> add "predecessor_response_ids" (J.arr (List.map J.str ids))
    | None -> ()
  end;
  add_opt_str "subagent_kind" tm.tm_subagent_kind;
  add_opt_str "thread_source" tm.tm_thread_source;
  add_opt_str "turn_trigger" tm.tm_turn_trigger;
  add_opt_str "sandbox" tm.tm_sandbox;
  add_opt_str "sandbox_mode" tm.tm_sandbox_mode;
  add_opt_bool "auto_review_enabled" tm.tm_auto_review_enabled;
  add_opt_bool "node_repl_auto_review_required"
    tm.tm_node_repl_auto_review_required;
  add_opt_bool "node_repl_disabled" tm.tm_node_repl_disabled;
  let workspaces =
    match workspaces_override with
    | Some workspaces -> workspaces
    | None -> tm.tm_workspaces
  in
  if workspaces <> [] then
    add "workspaces"
      (J.obj
         (List.map
            (fun (path, workspace) -> (path, workspace_to_json workspace))
            (List.sort (fun (a, _) (b, _) -> String.compare a b) workspaces)));
  if include_tool_namespaces then
    (match tm.tm_tool_namespaces_info with
     | Some info -> add "tool_namespaces_info" info
     | None -> ());
  add_opt_i64 "turn_started_at_unix_ms" tm.tm_turn_started_at_unix_ms;
  add_opt_bool "history_ingest_requested" tm.tm_history_ingest_requested;
  add_opt_bool "analytics_enabled" tm.tm_analytics_enabled;
  (match compaction with
   | Some c -> add "compaction" (compaction_turn_metadata_to_json c)
   | None -> ());
  List.iter
    (fun (key, value) -> add key (J.str value))
    (List.sort (fun (a, _) (b, _) -> String.compare a b) tm.tm_extra);
  J.obj !fields

(* bounded_turn_metadata_json: ASCII JSON; over 8096 bytes,
   drop predecessor_response_ids first, then
   sampling_request_id, then fit complete workspace remote
   URLs (origin first, then shortest) into the remaining
   budget. Returns (json, fitted_workspaces option). *)
let rec bounded_turn_metadata_json ?(include_internal = false)
    ?(include_tool_namespaces = true) tm =
  let full =
    J.to_ascii_string
      (turn_metadata_payload_json ~include_internal ~include_tool_namespaces
         tm)
  in
  if String.length full <= max_turn_metadata_bytes then (full, None)
  else if
    include_internal
    && (tm.tm_predecessor_response_ids <> None
       || tm.tm_sampling_request_id <> None)
  then
    let reduced =
      if tm.tm_predecessor_response_ids <> None then
        { tm with tm_predecessor_response_ids = None }
      else { tm with tm_sampling_request_id = None }
    in
    bounded_turn_metadata_json ~include_internal ~include_tool_namespaces
      reduced
  else if tm.tm_workspaces = [] then (full, None)
  else begin
    (* strip remotes, collect candidates *)
    let stripped =
      List.map
        (fun (path, workspace) ->
          ( path,
            { workspace with workspace_associated_remote_urls = None } ))
        tm.tm_workspaces
    in
    let candidates = ref [] in
    List.iter
      (fun (path, workspace) ->
        match workspace.workspace_associated_remote_urls with
        | None | Some [] -> ()
        | Some remotes ->
            let without =
              { workspace with workspace_associated_remote_urls = None }
            in
            let with_empty =
              {
                workspace with
                workspace_associated_remote_urls = Some [];
              }
            in
            let first_overhead =
              String.length (J.to_ascii_string (workspace_to_json with_empty))
              - String.length (J.to_ascii_string (workspace_to_json without))
            in
            List.iter
              (fun (name, url) ->
                let entry_len =
                  String.length
                    (J.to_ascii_string (J.arr [ J.str name; J.str url ]))
                  - 2
                in
                candidates :=
                  (path, name, url, entry_len, first_overhead) :: !candidates)
              remotes)
      tm.tm_workspaces;
    let projected =
      ref
        (String.length
           (J.to_ascii_string
              (turn_metadata_payload_json ~include_internal
                 ~include_tool_namespaces ~workspaces_override:stripped tm)))
    in
    if !projected > max_turn_metadata_bytes || !candidates = [] then
      (full, None)
    else begin
      let sorted =
        List.sort
          (fun (p1, n1, _, e1, _) (p2, n2, _, e2, _) ->
            let c = compare (n1 <> "origin") (n2 <> "origin") in
            if c <> 0 then c
            else
              let c = compare e1 e2 in
              if c <> 0 then c
              else
                let c = String.compare p1 p2 in
                if c <> 0 then c else String.compare n1 n2)
          !candidates
      in
      let fitted = ref stripped in
      List.iter
        (fun (path, name, url, entry_len, first_overhead) ->
          let workspace = List.assoc_opt path !fitted in
          match workspace with
          | None -> ()
          | Some workspace ->
              let overhead =
                match workspace.workspace_associated_remote_urls with
                | Some _ -> 1
                | None -> first_overhead
              in
              if entry_len + overhead <= max_turn_metadata_bytes - !projected
              then begin
                projected := !projected + entry_len + overhead;
                let urls =
                  Option.value workspace.workspace_associated_remote_urls
                    ~default:[]
                in
                fitted :=
                  List.map
                    (fun (p, w) ->
                      if p = path then
                        ( p,
                          {
                            w with
                            workspace_associated_remote_urls =
                              Some (urls @ [ (name, url) ]);
                          } )
                      else (p, w))
                    !fitted
              end)
        sorted;
      let json =
        J.to_ascii_string
          (turn_metadata_payload_json ~include_internal
             ~include_tool_namespaces ~workspaces_override:!fitted tm)
      in
      (json, Some !fitted)
    end
  end

let turn_metadata_json tm =
  if has_turn_metadata tm then
    Some (fst (bounded_turn_metadata_json tm))
  else None

let provider_turn_metadata_json ~include_internal tm =
  if has_turn_metadata tm then
    Some (fst (bounded_turn_metadata_json ~include_internal tm))
  else None

(* client_metadata projection (HashMap upstream; order here
   is insertion order for determinism) *)
let client_metadata_projection tm ~originator ~include_internal
    ~subagent_header =
  let fields =
    [
      ("x-codex-installation-id", tm.tm_installation_id);
      ("originator", originator);
      ("session_id", tm.tm_session_id);
      ("thread_id", tm.tm_thread_id);
      ("x-codex-window-id", tm.tm_window_id);
    ]
  in
  let add name = function Some value -> [ (name, value) ] | None -> [] in
  fields @ add "turn_id" tm.tm_turn_id
  @ add "x-openai-subagent" subagent_header
  @ add "x-codex-parent-thread-id" tm.tm_parent_thread_id
  @ add "parent_turn_id" tm.tm_parent_turn_id
  @ add "root_turn_id" tm.tm_root_turn_id
  @ add "x-codex-turn-metadata"
      (provider_turn_metadata_json ~include_internal tm)

(* compatibility_headers: window id always; turn metadata
   without the tool inventory; parent thread; subagent.
   Header values that are not valid header bytes are dropped
   (HeaderValue::from_str). *)
let valid_header_value value =
  String.for_all
    (fun c ->
      let code = Char.code c in
      code = 0x09 || (code >= 0x20 && code <> 0x7f))
    value

let compatibility_headers tm ~subagent_header =
  let fields = ref [] in
  let insert name value =
    if valid_header_value value then fields := !fields @ [ (name, value) ]
  in
  insert "x-codex-window-id" tm.tm_window_id;
  if has_turn_metadata tm then begin
    let json, _ =
      bounded_turn_metadata_json ~include_tool_namespaces:false tm
    in
    insert "x-codex-turn-metadata" json
  end;
  (match tm.tm_parent_thread_id with
   | Some parent -> insert "x-codex-parent-thread-id" parent
   | None -> ());
  (match subagent_header with
   | Some header -> insert "x-openai-subagent" header
   | None -> ());
  !fields

(* subagent_header_value / subagent_metadata_kind over the
   SessionSource spelling *)
let subagent_header_value session_source =
  match session_source with
  | "review" -> Some "review"
  | "compact" -> Some "compact"
  | "memory_consolidation" -> Some "memory_consolidation"
  | "collab_spawn" -> Some "collab_spawn"
  | _ -> None

let subagent_header_value_of_source ~source_kind ~label =
  match source_kind with
  | "subagent" -> (
      match label with
      | "review" | "compact" | "memory_consolidation" | "collab_spawn" ->
          Some label
      | other -> Some other)
  | "internal" -> Some label
  | _ -> None

let subagent_metadata_kind ~source_kind ~kind =
  if source_kind = "subagent" then Some kind else None
