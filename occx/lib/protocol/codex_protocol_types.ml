(* Core protocol types (OCCX-007).
   Upstream: codex-rs/protocol/src/protocol.rs (TokenUsage*, RateLimit*,
   SessionSource/ThreadSource, SessionMeta/SessionMetaLine,
   TurnContextItem, WorldStateItem, Event/EventMsg, Op),
   codex-rs/protocol/src/account.rs (PlanType, raw here).
   EventMsg: core variants typed; the long tail (collab, mcp, realtime,
   hooks, item lifecycle, ...) is preserved as Raw_event of the full
   JSON object so rollout replay round-trips losslessly.
   STUB: typed payloads for the remaining EventMsg variants
   (protocol.rs EventMsg, ~70 variants) - transcribe per consumer need.
   Op is not serde-serialized upstream (in-process submission); we keep
   variant + kind() string verbatim, payloads raw/unit. *)

module J = Codex_json
module Ids = Codex_ids
module Cfg = Codex_config_types
module Models = Codex_models
module Approvals = Codex_approvals

(* ---------- TokenUsage (protocol.rs) ---------- *)
type token_usage = {
  input_tokens : int64;
  cached_input_tokens : int64;
  cache_write_input_tokens : int64;
  output_tokens : int64;
  reasoning_output_tokens : int64;
  total_tokens : int64;
  (* codex_rollout_budget_units: serde skip_serializing upstream *)
}

let token_usage_default =
  {
    input_tokens = 0L;
    cached_input_tokens = 0L;
    cache_write_input_tokens = 0L;
    output_tokens = 0L;
    reasoning_output_tokens = 0L;
    total_tokens = 0L;
  }

let token_usage_to_json u =
  J.obj
    [
      ("input_tokens", J.some (J.int64 u.input_tokens));
      ("cached_input_tokens", J.some (J.int64 u.cached_input_tokens));
      ("cache_write_input_tokens", J.some (J.int64 u.cache_write_input_tokens));
      ("output_tokens", J.some (J.int64 u.output_tokens));
      ("reasoning_output_tokens", J.some (J.int64 u.reasoning_output_tokens));
      ("total_tokens", J.some (J.int64 u.total_tokens));
    ]

let token_usage_of_json j =
  {
    input_tokens = J.int64_or j "input_tokens" 0L;
    cached_input_tokens = J.int64_or j "cached_input_tokens" 0L;
    cache_write_input_tokens = J.int64_or j "cache_write_input_tokens" 0L;
    output_tokens = J.int64_or j "output_tokens" 0L;
    reasoning_output_tokens = J.int64_or j "reasoning_output_tokens" 0L;
    total_tokens = J.int64_or j "total_tokens" 0L;
  }

let token_usage_is_zero u = u.total_tokens = 0L
let token_usage_cached_input u = max u.cached_input_tokens 0L

let token_usage_non_cached_input u =
  max (Int64.sub u.input_tokens (token_usage_cached_input u)) 0L

let token_usage_blended_total u =
  max (Int64.add (token_usage_non_cached_input u) (max u.output_tokens 0L)) 0L

let baseline_tokens = 12000L (* upstream BASELINE_TOKENS *)

let token_usage_percent_of_context_window_remaining u context_window =
  if context_window <= baseline_tokens then 0L
  else
    let effective = Int64.sub context_window baseline_tokens in
    let used = max (Int64.sub u.total_tokens baseline_tokens) 0L in
    let remaining = max (Int64.sub effective used) 0L in
    let pct =
      Int64.to_float remaining /. Int64.to_float effective *. 100.0
    in
    Int64.of_float (Float.round (max 0.0 (min 100.0 pct)))

let token_usage_add a b =
  {
    input_tokens = Int64.add a.input_tokens b.input_tokens;
    cached_input_tokens = Int64.add a.cached_input_tokens b.cached_input_tokens;
    cache_write_input_tokens =
      Int64.add a.cache_write_input_tokens b.cache_write_input_tokens;
    output_tokens = Int64.add a.output_tokens b.output_tokens;
    reasoning_output_tokens =
      Int64.add a.reasoning_output_tokens b.reasoning_output_tokens;
    total_tokens = Int64.add a.total_tokens b.total_tokens;
  }

type token_usage_info = {
  total_token_usage : token_usage;
  last_token_usage : token_usage;
  last_usage_includes_reasoning : bool option;
  model_context_window : int64 option;
}

let token_usage_info_to_json i =
  J.obj
    [
      ("total_token_usage", J.some (token_usage_to_json i.total_token_usage));
      ("last_token_usage", J.some (token_usage_to_json i.last_token_usage));
      ( "last_usage_includes_reasoning",
        J.opt (fun b -> J.Bool b) i.last_usage_includes_reasoning );
      ( "model_context_window",
        J.some
          (match i.model_context_window with None -> J.Null | Some v -> J.int64 v) );
    ]

let token_usage_info_of_json j =
  {
    total_token_usage =
      token_usage_of_json
        (Option.value (J.find "total_token_usage" j) ~default:(J.Object []));
    last_token_usage =
      token_usage_of_json
        (Option.value (J.find "last_token_usage" j) ~default:(J.Object []));
    last_usage_includes_reasoning = J.opt_bool j "last_usage_includes_reasoning";
    model_context_window = J.opt_int64 j "model_context_window";
  }

(* upstream TokenUsageInfo::new_or_append / fill_to_context_window *)
let token_usage_info_new_or_append info last includes_reasoning model_context_window =
  let base =
    match info with
    | Some i -> i
    | None ->
        {
          total_token_usage = token_usage_default;
          last_token_usage = token_usage_default;
          last_usage_includes_reasoning = None;
          model_context_window;
        }
  in
  {
    total_token_usage = token_usage_add base.total_token_usage last;
    last_token_usage = last;
    last_usage_includes_reasoning = Some includes_reasoning;
    model_context_window =
      (match model_context_window with
       | Some _ as v -> v
       | None -> base.model_context_window);
  }

type token_usage_record = {
  thread_id : Ids.Thread_id.t;
  turn_id : string;
  session_id : Ids.Session_id.t;
  root_turn_id : string;
  response_id : string;
  model : string option;
  usage : token_usage;
  turn_token_usage : token_usage;
  thread_token_usage : token_usage;
}

let token_usage_record_to_json r =
  J.obj
    [
      ("thread_id", J.some (J.String r.thread_id));
      ("turn_id", J.some (J.String r.turn_id));
      ("session_id", J.some (J.String r.session_id));
      ("root_turn_id", J.some (J.String r.root_turn_id));
      ("response_id", J.some (J.String r.response_id));
      ("model", J.opt (fun s -> J.String s) r.model);
      ("usage", J.some (token_usage_to_json r.usage));
      ("turn_token_usage", J.some (token_usage_to_json r.turn_token_usage));
      ("thread_token_usage", J.some (token_usage_to_json r.thread_token_usage));
    ]

let token_usage_record_of_json j =
  Ok
    {
      thread_id = J.req_string "token_usage_record" j "thread_id";
      turn_id = J.req_string "token_usage_record" j "turn_id";
      session_id = J.req_string "token_usage_record" j "session_id";
      root_turn_id = J.req_string "token_usage_record" j "root_turn_id";
      response_id = J.req_string "token_usage_record" j "response_id";
      model = J.opt_string j "model";
      usage =
        token_usage_of_json (Option.value (J.find "usage" j) ~default:(J.Object []));
      turn_token_usage =
        token_usage_of_json
          (Option.value (J.find "turn_token_usage" j) ~default:(J.Object []));
      thread_token_usage =
        token_usage_of_json
          (Option.value (J.find "thread_token_usage" j) ~default:(J.Object []));
    }

(* ---------- Rate limits (protocol.rs) ---------- *)
type rate_limit_window = {
  used_percent : float;
  window_minutes : int64 option;
  resets_at : int64 option;
}

let rate_limit_window_to_json w =
  J.obj
    [
      ("used_percent", J.some (J.float w.used_percent));
      ( "window_minutes",
        J.some (match w.window_minutes with None -> J.Null | Some v -> J.int64 v) );
      ( "resets_at",
        J.some (match w.resets_at with None -> J.Null | Some v -> J.int64 v) );
    ]

let rate_limit_window_of_json j =
  {
    used_percent =
      (match J.find "used_percent" j with
       | Some v -> Option.value (J.as_float v) ~default:0.0
       | None -> 0.0);
    window_minutes = J.opt_int64 j "window_minutes";
    resets_at = J.opt_int64 j "resets_at";
  }

type credits_snapshot = {
  has_credits : bool;
  unlimited : bool;
  balance : string option;
}

type spend_control_unit = Spend_credit | Spend_usd (* camelCase: credit/usd *)

type spend_control_limit_snapshot = {
  unit : spend_control_unit;
  limit : string;
  used : string;
  remaining_percent : int64;
  resets_at : int64;
}

type rate_limit_reached_type =
  | Rate_limit_reached
  | Workspace_owner_credits_depleted
  | Workspace_member_credits_depleted
  | Workspace_owner_usage_limit_reached
  | Workspace_member_usage_limit_reached

let rate_limit_reached_type_to_string = function
  | Rate_limit_reached -> "rate_limit_reached"
  | Workspace_owner_credits_depleted -> "workspace_owner_credits_depleted"
  | Workspace_member_credits_depleted -> "workspace_member_credits_depleted"
  | Workspace_owner_usage_limit_reached -> "workspace_owner_usage_limit_reached"
  | Workspace_member_usage_limit_reached -> "workspace_member_usage_limit_reached"

let rate_limit_reached_type_of_string = function
  | "rate_limit_reached" -> Ok Rate_limit_reached
  | "workspace_owner_credits_depleted" -> Ok Workspace_owner_credits_depleted
  | "workspace_member_credits_depleted" -> Ok Workspace_member_credits_depleted
  | "workspace_owner_usage_limit_reached" -> Ok Workspace_owner_usage_limit_reached
  | "workspace_member_usage_limit_reached" -> Ok Workspace_member_usage_limit_reached
  | other -> Error (Printf.sprintf "unknown rate limit reached type: %s" other)

type rate_limit_snapshot = {
  limit_id : string option;
  limit_name : string option;
  normal_model_slug : string option;
  primary : rate_limit_window option;
  secondary : rate_limit_window option;
  credits : credits_snapshot option;
  individual_limit : spend_control_limit_snapshot option;
  spend_control_reached : bool option;
  plan_type : J.t option; (* account::PlanType raw; STUB typed *)
  rate_limit_reached_type : rate_limit_reached_type option;
}

let opt_or_null f = function None -> J.Null | Some v -> f v

let rate_limit_snapshot_to_json s =
  J.obj
    [
      ("limit_id", J.some (opt_or_null (fun v -> J.String v) s.limit_id));
      ("limit_name", J.some (opt_or_null (fun v -> J.String v) s.limit_name));
      ("normal_model_slug", J.opt (fun v -> J.String v) s.normal_model_slug);
      ("primary", J.some (opt_or_null rate_limit_window_to_json s.primary));
      ("secondary", J.some (opt_or_null rate_limit_window_to_json s.secondary));
      ( "credits",
        J.some
          (opt_or_null
             (fun c ->
               J.obj
                 [
                   ("has_credits", J.some (J.Bool c.has_credits));
                   ("unlimited", J.some (J.Bool c.unlimited));
                   ( "balance",
                     J.some (opt_or_null (fun v -> J.String v) c.balance) );
                 ])
             s.credits) );
      ( "individual_limit",
        J.some
          (opt_or_null
             (fun l ->
               J.obj
                 [
                   ( "unit",
                     J.some
                       (J.String
                          (match l.unit with
                           | Spend_credit -> "credit"
                           | Spend_usd -> "usd")) );
                   ("limit", J.some (J.String l.limit));
                   ("used", J.some (J.String l.used));
                   ("remaining_percent", J.some (J.int64 l.remaining_percent));
                   ("resets_at", J.some (J.int64 l.resets_at));
                 ])
             s.individual_limit) );
      ( "spend_control_reached",
        J.some (opt_or_null (fun b -> J.Bool b) s.spend_control_reached) );
      ("plan_type", J.some (opt_or_null (fun v -> v) s.plan_type));
      ( "rate_limit_reached_type",
        J.some
          (opt_or_null
             (fun t -> J.String (rate_limit_reached_type_to_string t))
             s.rate_limit_reached_type) );
    ]

let rate_limit_snapshot_of_json j =
  let opt_obj key f =
    match J.find key j with None | Some J.Null -> None | Some v -> Some (f v)
  in
  {
    limit_id = J.opt_string j "limit_id";
    limit_name = J.opt_string j "limit_name";
    normal_model_slug = J.opt_string j "normal_model_slug";
    primary = opt_obj "primary" rate_limit_window_of_json;
    secondary = opt_obj "secondary" rate_limit_window_of_json;
    credits =
      opt_obj "credits" (fun c ->
          {
            has_credits = J.bool_or c "has_credits" false;
            unlimited = J.bool_or c "unlimited" false;
            balance = J.opt_string c "balance";
          });
    individual_limit =
      opt_obj "individual_limit" (fun l ->
          {
            unit =
              (match J.opt_string l "unit" with
               | Some "usd" -> Spend_usd
               | _ -> Spend_credit);
            limit = Option.value (J.opt_string l "limit") ~default:"";
            used = Option.value (J.opt_string l "used") ~default:"";
            remaining_percent = J.int64_or l "remaining_percent" 0L;
            resets_at = J.int64_or l "resets_at" 0L;
          });
    spend_control_reached = J.opt_bool j "spend_control_reached";
    plan_type =
      (match J.find "plan_type" j with Some J.Null | None -> None | some -> some);
    rate_limit_reached_type =
      (match J.opt_string j "rate_limit_reached_type" with
       | Some s -> (
           match rate_limit_reached_type_of_string s with Ok v -> Some v | Error _ -> None)
       | None -> None);
  }

(* ---------- Session source (protocol.rs) ---------- *)
type internal_session_source = Internal_memory_consolidation | Internal_guardian

type sub_agent_source =
  | Sub_review
  | Sub_compact
  | Sub_thread_spawn of {
      parent_thread_id : Ids.Thread_id.t;
      depth : int;
      agent_path : string option;
      agent_nickname : string option;
      agent_role : string option;
    }
  | Sub_memory_consolidation
  | Sub_other of string

type session_source =
  | Source_cli
  | Source_vscode (* default *)
  | Source_exec
  | Source_mcp
  | Source_custom of string
  | Source_internal of internal_session_source
  | Source_sub_agent of sub_agent_source
  | Source_unknown

let internal_session_source_to_string = function
  | Internal_memory_consolidation -> "memory_consolidation"
  | Internal_guardian -> "guardian"

let sub_agent_source_to_json = function
  | Sub_review -> J.String "review"
  | Sub_compact -> J.String "compact"
  | Sub_memory_consolidation -> J.String "memory_consolidation"
  | Sub_other s -> J.obj [ ("other", J.some (J.String s)) ]
  | Sub_thread_spawn { parent_thread_id; depth; agent_path; agent_nickname; agent_role } ->
      J.obj
        [
          ( "thread_spawn",
            J.some
              (J.obj
                 [
                   ("parent_thread_id", J.some (J.String parent_thread_id));
                   ("depth", J.some (J.int depth));
                   ("agent_path", J.some (opt_or_null (fun s -> J.String s) agent_path));
                   ( "agent_nickname",
                     J.some (opt_or_null (fun s -> J.String s) agent_nickname) );
                   ("agent_role", J.some (opt_or_null (fun s -> J.String s) agent_role));
                 ]) );
        ]

let sub_agent_source_of_json = function
  | J.String "review" -> Ok Sub_review
  | J.String "compact" -> Ok Sub_compact
  | J.String "memory_consolidation" -> Ok Sub_memory_consolidation
  | J.Object _ as j -> (
      match J.find "thread_spawn" j with
      | Some inner ->
          Ok
            (Sub_thread_spawn
               {
                 parent_thread_id =
                   Option.value (J.opt_string inner "parent_thread_id") ~default:"";
                 depth = Int64.to_int (J.int64_or inner "depth" 0L);
                 agent_path = J.opt_string inner "agent_path";
                 agent_nickname = J.opt_string inner "agent_nickname";
                 agent_role =
                   (match J.opt_string inner "agent_role" with
                    | Some _ as v -> v
                    | None -> J.opt_string inner "agent_type");
               })
      | None -> (
          match J.opt_string j "other" with
          | Some s -> Ok (Sub_other s)
          | None -> Error "sub_agent_source: unknown shape"))
  | _ -> Error "sub_agent_source: expected string or object"

let session_source_to_json = function
  | Source_cli -> J.String "cli"
  | Source_vscode -> J.String "vscode"
  | Source_exec -> J.String "exec"
  | Source_mcp -> J.String "mcp"
  | Source_unknown -> J.String "unknown"
  | Source_custom s -> J.obj [ ("custom", J.some (J.String s)) ]
  | Source_internal src ->
      J.obj [ ("internal", J.some (J.String (internal_session_source_to_string src))) ]
  | Source_sub_agent sub -> J.obj [ ("sub_agent", J.some (sub_agent_source_to_json sub)) ]

let session_source_of_json = function
  | J.String "cli" -> Ok Source_cli
  | J.String "vscode" -> Ok Source_vscode
  | J.String "exec" -> Ok Source_exec
  | J.String "mcp" -> Ok Source_mcp
  | J.String _ -> Ok Source_unknown (* serde(other) *)
  | J.Object _ as j -> (
      match J.opt_string j "custom" with
      | Some s -> Ok (Source_custom s)
      | None -> (
          match J.opt_string j "internal" with
          | Some "memory_consolidation" -> Ok (Source_internal Internal_memory_consolidation)
          | Some "guardian" -> Ok (Source_internal Internal_guardian)
          | Some _ -> Ok Source_unknown
          | None -> (
              match J.find "sub_agent" j with
              | Some sub -> (
                  match sub_agent_source_of_json sub with
                  | Ok s -> Ok (Source_sub_agent s)
                  | Error e -> Error e)
              | None -> Ok Source_unknown)))
  | _ -> Ok Source_unknown

(* upstream Display for SessionSource *)
let session_source_to_string = function
  | Source_cli -> "cli"
  | Source_vscode -> "vscode"
  | Source_exec -> "exec"
  | Source_mcp -> "mcp"
  | Source_custom s -> s
  | Source_internal src -> "internal_" ^ internal_session_source_to_string src
  | Source_sub_agent sub ->
      "subagent_"
      ^
      (match sub with
       | Sub_review -> "review"
       | Sub_compact -> "compact"
       | Sub_memory_consolidation -> "memory_consolidation"
       | Sub_thread_spawn { parent_thread_id; depth; _ } ->
           Printf.sprintf "thread_spawn_%s_d%d" parent_thread_id depth
       | Sub_other s -> s)
  | Source_unknown -> "unknown"

(* upstream SessionSource::from_startup_arg *)
let session_source_from_startup_arg value =
  let trimmed = String.trim value in
  if trimmed = "" then Error "session source must not be empty"
  else
    let normalized = String.lowercase_ascii trimmed in
    Ok
      (match normalized with
       | "cli" -> Source_cli
       | "vscode" -> Source_vscode
       | "exec" -> Source_exec
       | "mcp" | "appserver" | "app-server" | "app_server" -> Source_mcp
       | "unknown" -> Source_unknown
       | _ -> Source_custom normalized)

(* ThreadSource (protocol.rs): plain string, Feature passthrough *)
type thread_source =
  | Thread_user
  | Thread_subagent
  | Thread_guardian_review
  | Thread_feature of string
  | Thread_memory_consolidation

let thread_source_tui_side_chat = "tui_side_chat"

let thread_source_to_string = function
  | Thread_user -> "user"
  | Thread_subagent -> "subagent"
  | Thread_guardian_review -> "guardian_review"
  | Thread_feature s -> s
  | Thread_memory_consolidation -> "memory_consolidation"

let thread_source_of_string = function
  | "user" -> Thread_user
  | "subagent" -> Thread_subagent
  | "guardian_review" -> Thread_guardian_review
  | "memory_consolidation" -> Thread_memory_consolidation
  | s -> Thread_feature s

(* ThreadHistoryMode / MultiAgentVersion (protocol.rs) *)
type thread_history_mode = History_legacy | History_paginated

let thread_history_mode_to_string = function
  | History_legacy -> "legacy"
  | History_paginated -> "paginated"

let thread_history_mode_of_string = function
  | "legacy" -> Ok History_legacy
  | "paginated" -> Ok History_paginated
  | v -> Error (Printf.sprintf "unknown thread history mode `%s`" v)

type multi_agent_version = Multi_disabled | Multi_v1 | Multi_v2 | Multi_v3

let multi_agent_version_to_string = function
  | Multi_disabled -> "disabled"
  | Multi_v1 -> "v1"
  | Multi_v2 -> "v2"
  | Multi_v3 -> "v3"

let multi_agent_version_of_string = function
  | "disabled" -> Some Multi_disabled
  | "v1" -> Some Multi_v1
  | "v2" -> Some Multi_v2
  | "v3" -> Some Multi_v3
  | _ -> None

let multi_agent_uses_v2_runtime = function Multi_v2 | Multi_v3 -> true | _ -> false

(* GitInfo (protocol.rs); repository_url sanitized upstream
   (sanitized_git_url.rs) - kept as plain string here.
   STUB: URL sanitization on decode. *)
type git_info = {
  commit_hash : string option;
  branch : string option;
  repository_url : string option;
}

let git_info_to_json g =
  J.obj
    [
      ("commit_hash", J.opt (fun s -> J.String s) g.commit_hash);
      ("branch", J.opt (fun s -> J.String s) g.branch);
      ("repository_url", J.opt (fun s -> J.String s) g.repository_url);
    ]

let git_info_of_json j =
  {
    commit_hash = J.opt_string j "commit_hash";
    branch = J.opt_string j "branch";
    repository_url = J.opt_string j "repository_url";
  }

(* DynamicToolSpec (dynamic_tools.rs, tag="type", camelCase) *)
type dynamic_tool_function_spec = {
  name : string;
  description : string;
  input_schema : J.t;
  output_schema : J.t option;
  defer_loading : bool;
}

type dynamic_tool_spec =
  | Dynamic_function of dynamic_tool_function_spec
  | Dynamic_namespace of {
      name : string;
      description : string;
      tools : dynamic_tool_function_spec list;
    }

let dynamic_function_fields f =
  [
    ("name", J.some (J.String f.name));
    ("description", J.some (J.String f.description));
    ("inputSchema", J.some f.input_schema);
    ("outputSchema", J.some (opt_or_null (fun v -> v) f.output_schema));
    ("deferLoading", if f.defer_loading then J.some (J.Bool true) else None);
  ]

let dynamic_tool_spec_to_json = function
  | Dynamic_function f ->
      J.obj (("type", J.some (J.String "function")) :: dynamic_function_fields f)
  | Dynamic_namespace { name; description; tools } ->
      J.obj
        [
          ("type", J.some (J.String "namespace"));
          ("name", J.some (J.String name));
          ("description", J.some (J.String description));
          ( "tools",
            J.some
              (J.Array
                 (List.map
                    (fun f ->
                      J.obj
                        (("type", J.some (J.String "function"))
                         :: dynamic_function_fields f))
                    tools)) );
        ]

let dynamic_function_of_json j =
  {
    name = Option.value (J.opt_string j "name") ~default:"";
    description = Option.value (J.opt_string j "description") ~default:"";
    input_schema =
      (match J.find "inputSchema" j with
       | Some v -> v
       | None -> Option.value (J.find "input_schema" j) ~default:J.Null);
    output_schema =
      (match J.find "outputSchema" j with
       | Some J.Null | None -> (
           match J.find "output_schema" j with Some J.Null | None -> None | some -> some)
       | some -> some);
    defer_loading =
      J.bool_or j "deferLoading" (J.bool_or j "defer_loading" false);
  }

let dynamic_tool_spec_of_json j =
  match J.opt_string j "type" with
  | Some "function" -> Ok (Dynamic_function (dynamic_function_of_json j))
  | Some "namespace" ->
      Ok
        (Dynamic_namespace
           {
             name = Option.value (J.opt_string j "name") ~default:"";
             description = Option.value (J.opt_string j "description") ~default:"";
             tools = List.map dynamic_function_of_json (J.array_or j "tools");
           })
  | Some other -> Error (Printf.sprintf "unknown dynamic tool spec type: %s" other)
  | None -> Error "dynamic_tool_spec: missing type"

(* ---------- SessionMeta (protocol.rs) ---------- *)
type history_position = {
  thread_id : Ids.Thread_id.t;
  end_ordinal_exclusive : int64;
  end_byte_offset : int64;
}

type session_meta = {
  account_scoped : bool;
  creator_user_id : string option;
  creator_account_id : string option;
  session_id : Ids.Session_id.t;
  id : Ids.Thread_id.t;
  forked_from_id : Ids.Thread_id.t option;
  attached_thread : bool;
  forked_from_ordinal_exclusive : int64 option;
  parent_thread_id : Ids.Thread_id.t option;
  timestamp : string;
  cwd : string;
  runtime_workspace_roots : string list option;
  originator : string;
  cli_version : string;
  source : session_source;
  thread_source : thread_source option;
  agent_nickname : string option;
  agent_role : string option;
  agent_path : string option;
  model_provider : string option;
  base_instructions : Models.base_instructions option;
  dynamic_tools : dynamic_tool_spec list option;
  selected_capability_roots : J.t list; (* raw; STUB typed *)
  memory_mode : string option;
  history_mode : thread_history_mode;
  history_base : history_position option;
  subagent_history_start_ordinal : int64 option;
  multi_agent_version : multi_agent_version option;
  context_window : string option; (* {window_id} flattened to id string *)
}

let session_meta_default () =
  let id = Ids.Thread_id.new_id () in
  {
    account_scoped = false;
    creator_user_id = None;
    creator_account_id = None;
    session_id = id;
    id;
    forked_from_id = None;
    attached_thread = false;
    forked_from_ordinal_exclusive = None;
    parent_thread_id = None;
    timestamp = "";
    cwd = "";
    runtime_workspace_roots = None;
    originator = "";
    cli_version = "";
    source = Source_vscode;
    thread_source = None;
    agent_nickname = None;
    agent_role = None;
    agent_path = None;
    model_provider = None;
    base_instructions = None;
    dynamic_tools = None;
    selected_capability_roots = [];
    memory_mode = None;
    history_mode = History_legacy;
    history_base = None;
    subagent_history_start_ordinal = None;
    multi_agent_version = None;
    context_window = None;
  }

let opt_str key v = (key, J.opt (fun s -> J.String s) v)
let opt_i64 key v = (key, J.opt (fun i -> J.int64 i) v)

let session_meta_fields m =
  [
    ("account_scoped", if m.account_scoped then J.some (J.Bool true) else None);
    opt_str "creator_user_id" m.creator_user_id;
    opt_str "creator_account_id" m.creator_account_id;
    ("session_id", J.some (J.String m.session_id));
    ("id", J.some (J.String m.id));
    opt_str "forked_from_id" m.forked_from_id;
    ("attached_thread", if m.attached_thread then J.some (J.Bool true) else None);
    opt_i64 "forked_from_ordinal_exclusive" m.forked_from_ordinal_exclusive;
    opt_str "parent_thread_id" m.parent_thread_id;
    ("timestamp", J.some (J.String m.timestamp));
    ("cwd", J.some (J.String m.cwd));
    ( "runtime_workspace_roots",
      J.opt
        (fun xs -> J.Array (List.map (fun s -> J.String s) xs))
        m.runtime_workspace_roots );
    ("originator", J.some (J.String m.originator));
    ("cli_version", J.some (J.String m.cli_version));
    ("source", J.some (session_source_to_json m.source));
    ( "thread_source",
      J.opt (fun s -> J.String (thread_source_to_string s)) m.thread_source );
    opt_str "agent_nickname" m.agent_nickname;
    opt_str "agent_role" m.agent_role;
    opt_str "agent_path" m.agent_path;
    ( "model_provider",
      J.some (opt_or_null (fun s -> J.String s) m.model_provider) );
    ( "base_instructions",
      J.some (opt_or_null Models.base_instructions_to_json m.base_instructions) );
    ( "dynamic_tools",
      J.opt
        (fun xs -> J.Array (List.map dynamic_tool_spec_to_json xs))
        m.dynamic_tools );
    ( "selected_capability_roots",
      if m.selected_capability_roots = [] then None
      else J.some (J.Array m.selected_capability_roots) );
    opt_str "memory_mode" m.memory_mode;
    ("history_mode", J.some (J.String (thread_history_mode_to_string m.history_mode)));
    ( "history_base",
      J.opt
        (fun h ->
          J.obj
            [
              ("thread_id", J.some (J.String h.thread_id));
              ("end_ordinal_exclusive", J.some (J.int64 h.end_ordinal_exclusive));
              ("end_byte_offset", J.some (J.int64 h.end_byte_offset));
            ])
        m.history_base );
    opt_i64 "subagent_history_start_ordinal" m.subagent_history_start_ordinal;
    ( "multi_agent_version",
      J.opt (fun v -> J.String (multi_agent_version_to_string v)) m.multi_agent_version );
    ( "context_window",
      J.opt
        (fun wid -> J.obj [ ("window_id", J.some (J.String wid)) ])
        m.context_window );
  ]

let session_meta_to_json m = J.obj (session_meta_fields m)

let session_meta_of_json j =
  (* upstream: missing session_id falls back to id *)
  let id = J.opt_string j "id" in
  let session_id =
    match J.opt_string j "session_id" with Some s -> Some s | None -> id
  in
  match (id, session_id) with
  | Some id, Some session_id ->
      let base_instructions =
        match J.find "base_instructions" j with
        | None | Some J.Null -> None
        | Some bi -> (
            match Models.base_instructions_of_json bi with
            | Ok v -> Some v
            | Error _ -> None)
      in
      let dynamic_tools =
        match J.opt_array j "dynamic_tools" with
        | None -> None
        | Some xs ->
            Some
              (List.filter_map
                 (fun x ->
                   match dynamic_tool_spec_of_json x with Ok v -> Some v | Error _ -> None)
                 xs)
      in
      Ok
        {
          account_scoped = J.bool_or j "account_scoped" false;
          creator_user_id = J.opt_string j "creator_user_id";
          creator_account_id = J.opt_string j "creator_account_id";
          session_id;
          id;
          forked_from_id = J.opt_string j "forked_from_id";
          attached_thread = J.bool_or j "attached_thread" false;
          forked_from_ordinal_exclusive = J.opt_int64 j "forked_from_ordinal_exclusive";
          parent_thread_id = J.opt_string j "parent_thread_id";
          timestamp = Option.value (J.opt_string j "timestamp") ~default:"";
          cwd = Option.value (J.opt_string j "cwd") ~default:"";
          runtime_workspace_roots =
            (match J.opt_array j "runtime_workspace_roots" with
             | None -> None
             | Some xs -> Some (List.filter_map J.as_string xs));
          originator = Option.value (J.opt_string j "originator") ~default:"";
          cli_version = Option.value (J.opt_string j "cli_version") ~default:"";
          source =
            (match J.find "source" j with
             | Some s -> (
                 match session_source_of_json s with Ok v -> v | Error _ -> Source_vscode)
             | None -> Source_vscode);
          thread_source =
            (match J.opt_string j "thread_source" with
             | Some s -> Some (thread_source_of_string s)
             | None -> None);
          agent_nickname = J.opt_string j "agent_nickname";
          agent_role =
            (match J.opt_string j "agent_role" with
             | Some _ as v -> v
             | None -> J.opt_string j "agent_type");
          agent_path = J.opt_string j "agent_path";
          model_provider = J.opt_string j "model_provider";
          base_instructions;
          dynamic_tools;
          selected_capability_roots = J.array_or j "selected_capability_roots";
          memory_mode = J.opt_string j "memory_mode";
          history_mode =
            (match J.opt_string j "history_mode" with
             | Some s -> (
                 match thread_history_mode_of_string s with
                 | Ok v -> v
                 | Error _ -> History_legacy)
             | None -> History_legacy);
          history_base =
            (match J.find "history_base" j with
             | Some (J.Object _ as h) ->
                 Some
                   {
                     thread_id = Option.value (J.opt_string h "thread_id") ~default:"";
                     end_ordinal_exclusive = J.int64_or h "end_ordinal_exclusive" 0L;
                     end_byte_offset = J.int64_or h "end_byte_offset" 0L;
                   }
             | _ -> None);
          subagent_history_start_ordinal = J.opt_int64 j "subagent_history_start_ordinal";
          multi_agent_version =
            (match J.opt_string j "multi_agent_version" with
             | Some s -> multi_agent_version_of_string s
             | None -> None);
          context_window =
            (match J.find "context_window" j with
             | Some cw -> J.opt_string cw "window_id"
             | None -> None);
        }
  | _ -> Error "session_meta: missing field `id`"

(* SessionMetaLine: meta flattened + optional git *)
type session_meta_line = { meta : session_meta; git : git_info option }

let session_meta_line_to_json l =
  J.obj
    (session_meta_fields l.meta
     @ [ ("git", J.opt git_info_to_json l.git) ])

let session_meta_line_of_json j =
  match session_meta_of_json j with
  | Error e -> Error e
  | Ok meta ->
      let git =
        match J.find "git" j with
        | None | Some J.Null -> None
        | Some g -> Some (git_info_of_json g)
      in
      Ok { meta; git }

(* WorldStateItem (protocol.rs) *)
type world_state_item = { full : bool; state : (string * J.t) list }

let world_state_item_to_json w =
  J.obj [ ("full", J.some (J.Bool w.full)); ("state", J.some (J.Object w.state)) ]

let world_state_item_of_json j =
  Ok
    {
      full = J.bool_or j "full" false;
      state =
        (match J.find "state" j with Some (J.Object pairs) -> pairs | _ -> []);
    }

(* TurnContextItem (protocol.rs). Legacy sandbox_policy-only records:
   upstream normalizes to a PermissionProfile; we surface the legacy
   policy separately instead of synthesizing a profile.
   STUB: legacy sandbox_policy -> PermissionProfile normalization
   (protocol.rs TurnContextItem Deserialize + permissions.rs). *)
type turn_context_item = {
  turn_id : string option;
  root_turn_id : string option;
  direct_only_tool_namespaces : string list option;
  disabled_plugin_ids : string list option;
  cwd : string;
  approval_policy : Cfg.ask_for_approval;
  approvals_reviewer : Cfg.approvals_reviewer option;
  permission_profile : Models.permission_profile option;
  legacy_sandbox_policy : Cfg.sandbox_policy option;
  active_permission_profile : Models.active_permission_profile option;
  model : string;
  comp_hash : string option;
  collaboration_mode : Cfg.collaboration_mode option;
  multi_agent_version : multi_agent_version option;
  realtime_active : bool option;
  cyber_access_program : J.t option; (* raw; STUB typed *)
  effort : Cfg.reasoning_effort option;
  summary : Cfg.reasoning_summary option;
}

let turn_context_item_to_json t =
  J.obj
    [
      opt_str "turn_id" t.turn_id;
      opt_str "root_turn_id" t.root_turn_id;
      ( "direct_only_tool_namespaces",
        J.opt
          (fun xs -> J.Array (List.map (fun s -> J.String s) xs))
          t.direct_only_tool_namespaces );
      ( "disabled_plugin_ids",
        J.opt
          (fun xs -> J.Array (List.map (fun s -> J.String s) xs))
          t.disabled_plugin_ids );
      ("cwd", J.some (J.String t.cwd));
      ("approval_policy", J.some (Cfg.ask_for_approval_to_json t.approval_policy));
      ( "approvals_reviewer",
        J.opt Cfg.approvals_reviewer_to_json t.approvals_reviewer );
      ( "permission_profile",
        J.opt Models.permission_profile_to_json t.permission_profile );
      ( "active_permission_profile",
        J.opt Models.active_permission_profile_to_json t.active_permission_profile );
      ("model", J.some (J.String t.model));
      opt_str "comp_hash" t.comp_hash;
      ("collaboration_mode", J.opt Cfg.collaboration_mode_to_json t.collaboration_mode);
      ( "multi_agent_version",
        J.opt (fun v -> J.String (multi_agent_version_to_string v)) t.multi_agent_version );
      ("realtime_active", J.opt (fun b -> J.Bool b) t.realtime_active);
      ("cyber_access_program", t.cyber_access_program);
      ("effort", J.opt Cfg.reasoning_effort_to_json t.effort);
      ( "summary",
        J.opt (fun s -> J.String (Cfg.reasoning_summary_to_string s)) t.summary );
    ]

let turn_context_item_of_json j =
  let approval_policy =
    match J.find "approval_policy" j with
    | Some v -> (
        match Cfg.ask_for_approval_of_json v with Ok a -> a | Error _ -> Cfg.On_request)
    | None -> Cfg.On_request
  in
  let permission_profile =
    match J.find "permission_profile" j with
    | None | Some J.Null -> None
    | Some v -> (
        match Models.permission_profile_of_json v with Ok p -> Some p | Error _ -> None)
  in
  let legacy_sandbox_policy =
    match (permission_profile, J.find "sandbox_policy" j) with
    | None, Some v -> (
        match Cfg.sandbox_policy_of_json v with Ok p -> Some p | Error _ -> None)
    | _ -> None
  in
  if permission_profile = None && legacy_sandbox_policy = None then
    Error "turn_context: missing field `permission_profile`"
  else
    Ok
      {
        turn_id = J.opt_string j "turn_id";
        root_turn_id = J.opt_string j "root_turn_id";
        direct_only_tool_namespaces =
          (match J.opt_array j "direct_only_tool_namespaces" with
           | None -> None
           | Some xs -> Some (List.filter_map J.as_string xs));
        disabled_plugin_ids =
          (match J.opt_array j "disabled_plugin_ids" with
           | None -> None
           | Some xs -> Some (List.filter_map J.as_string xs));
        cwd = Option.value (J.opt_string j "cwd") ~default:"";
        approval_policy;
        approvals_reviewer =
          (match J.find "approvals_reviewer" j with
           | Some v -> (
               match Cfg.approvals_reviewer_of_json v with Ok r -> Some r | Error _ -> None)
           | None -> None);
        permission_profile;
        legacy_sandbox_policy;
        active_permission_profile =
          (match J.find "active_permission_profile" j with
           | Some v -> (
               match Models.active_permission_profile_of_json v with
               | Ok a -> Some a
               | Error _ -> None)
           | None -> None);
        model = Option.value (J.opt_string j "model") ~default:"";
        comp_hash = J.opt_string j "comp_hash";
        collaboration_mode =
          (match J.find "collaboration_mode" j with
           | Some v -> (
               match Cfg.collaboration_mode_of_json v with Ok c -> Some c | Error _ -> None)
           | None -> None);
        multi_agent_version =
          (match J.opt_string j "multi_agent_version" with
           | Some s -> multi_agent_version_of_string s
           | None -> None);
        realtime_active = J.opt_bool j "realtime_active";
        cyber_access_program =
          (match J.find "cyber_access_program" j with
           | Some J.Null | None -> None
           | some -> some);
        effort =
          (match J.find "effort" j with
           | Some v -> (
               match Cfg.reasoning_effort_of_json v with Ok e -> Some e | Error _ -> None)
           | None -> None);
        summary =
          (match J.opt_string j "summary" with
           | Some s -> (
               match Cfg.reasoning_summary_of_string s with Ok v -> Some v | Error _ -> None)
           | None -> None);
      }

(* InterAgentCommunication (protocol.rs) *)
type inter_agent_communication = {
  id : string option;
  author : string; (* AgentPath *)
  recipient : string;
  other_recipients : string list;
  content : string;
  encrypted_content : string option;
  passthrough : J.t option;
  trigger_turn : bool;
}

let inter_agent_communication_to_json c =
  J.obj
    [
      opt_str "id" c.id;
      ("author", J.some (J.String c.author));
      ("recipient", J.some (J.String c.recipient));
      ( "other_recipients",
        J.some (J.Array (List.map (fun s -> J.String s) c.other_recipients)) );
      ("content", J.some (J.String c.content));
      opt_str "encrypted_content" c.encrypted_content;
      ("internal_chat_message_metadata_passthrough", c.passthrough);
      ("trigger_turn", J.some (J.Bool c.trigger_turn));
    ]

let inter_agent_communication_of_json j =
  Ok
    {
      id = J.opt_string j "id";
      author = J.req_string "inter_agent_communication" j "author";
      recipient = J.req_string "inter_agent_communication" j "recipient";
      other_recipients = J.string_list j "other_recipients";
      content = Option.value (J.opt_string j "content") ~default:"";
      encrypted_content = J.opt_string j "encrypted_content";
      passthrough =
        (match J.find "internal_chat_message_metadata_passthrough" j with
         | Some J.Null | None -> None
         | some -> some);
      trigger_turn = J.bool_or j "trigger_turn" false;
    }

(* ---------- Event / EventMsg (protocol.rs, tag="type", snake_case;
   TurnStarted wire "task_started" alias "turn_started",
   TurnComplete wire "task_complete" alias "turn_complete") ---------- *)
type error_event = { message : string; codex_error_info : J.t option }

let error_event_to_json e =
  J.obj
    [
      ("message", J.some (J.String e.message));
      ("codex_error_info", J.some (opt_or_null (fun v -> v) e.codex_error_info));
    ]

let error_event_of_json j =
  {
    message = Option.value (J.opt_string j "message") ~default:"";
    codex_error_info =
      (match J.find "codex_error_info" j with Some J.Null | None -> None | some -> some);
  }

type turn_started_event = {
  turn_id : string;
  client_turn_id : string option;
  root_turn_id : string option;
  trace_id : string option;
  started_at : int64 option;
  model_context_window : int64 option;
  collaboration_mode_kind : Cfg.mode_kind;
  turn_attribution : J.t option; (* raw; STUB typed TurnAttribution *)
}

type turn_complete_event = {
  root_turn_id : string option;
  turn_id : string;
  client_turn_id : string option;
  last_agent_message : string option;
  error : error_event option;
  started_at : int64 option;
  completed_at : int64 option;
  duration_ms : int64 option;
  time_to_first_token_ms : int64 option;
}

type turn_abort_reason =
  | Abort_interrupted
  | Abort_replaced
  | Abort_review_ended
  | Abort_budget_limited

let turn_abort_reason_to_string = function
  | Abort_interrupted -> "interrupted"
  | Abort_replaced -> "replaced"
  | Abort_review_ended -> "review_ended"
  | Abort_budget_limited -> "budget_limited"

type turn_aborted_event = {
  root_turn_id : string option;
  turn_id : string option;
  client_turn_id : string option;
  reason : turn_abort_reason;
  error : error_event option;
  started_at : int64 option;
  completed_at : int64 option;
  duration_ms : int64 option;
}

type agent_message_event = {
  message : string;
  phase : Models.message_phase option;
  memory_citation : J.t option;
  extra : (string * J.t) list; (* moderation/delivery/questions/... raw *)
}

type user_message_event = {
  client_id : string option;
  message : string;
  images : string list option;
  local_images : string list;
  text_elements : Models.text_element list;
  extra : (string * J.t) list;
}

type session_configured_event = {
  session_id : Ids.Session_id.t;
  thread_id : Ids.Thread_id.t;
  forked_from_id : Ids.Thread_id.t option;
  parent_thread_id : Ids.Thread_id.t option;
  thread_source : thread_source option;
  thread_name : string option;
  model : string;
  extra : (string * J.t) list;
}

type event_msg =
  | Error_event of error_event
  | Warning_event of { message : string }
  | Guardian_warning_event of { message : string }
  | Context_compacted_event
  | Thread_rolled_back_event of { num_turns : int64 }
  | Turn_started_event of turn_started_event
  | Turn_complete_event of turn_complete_event
  | Token_count_event of {
      info : token_usage_info option;
      rate_limits : rate_limit_snapshot option;
    }
  | Agent_message_event of agent_message_event
  | User_message_event of user_message_event
  | Agent_reasoning_event of { text : string }
  | Agent_reasoning_raw_content_event of { text : string }
  | Agent_reasoning_section_break_event of { item_id : string; summary_index : int64 }
  | Session_configured_event of session_configured_event
  | Exec_approval_request_event of Approvals.exec_approval_request_event
  | Apply_patch_approval_request_event of Approvals.apply_patch_approval_request_event
  | Plan_update_event of { explanation : string option; plan : J.t list }
  | Turn_aborted_event of turn_aborted_event
  | Shutdown_complete_event
  | Raw_event of J.t

let with_type tag fields = J.obj (("type", J.some (J.String tag)) :: fields)

let event_msg_to_json = function
  | Error_event e ->
      with_type "error"
        [
          ("message", J.some (J.String e.message));
          ("codex_error_info", J.some (opt_or_null (fun v -> v) e.codex_error_info));
        ]
  | Warning_event { message } ->
      with_type "warning" [ ("message", J.some (J.String message)) ]
  | Guardian_warning_event { message } ->
      with_type "guardian_warning" [ ("message", J.some (J.String message)) ]
  | Context_compacted_event -> with_type "context_compacted" []
  | Thread_rolled_back_event { num_turns } ->
      with_type "thread_rolled_back" [ ("num_turns", J.some (J.int64 num_turns)) ]
  | Turn_started_event e ->
      with_type "task_started"
        [
          ("turn_attribution", J.opt (fun v -> v) e.turn_attribution);
          ("turn_id", J.some (J.String e.turn_id));
          opt_str "client_turn_id" e.client_turn_id;
          opt_str "root_turn_id" e.root_turn_id;
          opt_str "trace_id" e.trace_id;
          opt_i64 "started_at" e.started_at;
          ( "model_context_window",
            J.some (opt_or_null (fun v -> J.int64 v) e.model_context_window) );
          ( "collaboration_mode_kind",
            J.some (J.String (Cfg.mode_kind_to_string e.collaboration_mode_kind)) );
        ]
  | Turn_complete_event e ->
      with_type "task_complete"
        [
          opt_str "root_turn_id" e.root_turn_id;
          ("turn_id", J.some (J.String e.turn_id));
          opt_str "client_turn_id" e.client_turn_id;
          ( "last_agent_message",
            J.some (opt_or_null (fun s -> J.String s) e.last_agent_message) );
          ("error", J.opt error_event_to_json e.error);
          opt_i64 "started_at" e.started_at;
          opt_i64 "completed_at" e.completed_at;
          opt_i64 "duration_ms" e.duration_ms;
          opt_i64 "time_to_first_token_ms" e.time_to_first_token_ms;
        ]
  | Token_count_event { info; rate_limits } ->
      with_type "token_count"
        [
          ("info", J.some (opt_or_null token_usage_info_to_json info));
          ("rate_limits", J.some (opt_or_null rate_limit_snapshot_to_json rate_limits));
        ]
  | Agent_message_event e ->
      with_type "agent_message"
        ([
           ("message", J.some (J.String e.message));
           ( "phase",
             J.some
               (opt_or_null
                  (fun p -> J.String (Models.message_phase_to_string p))
                  e.phase) );
           ("memory_citation", J.some (opt_or_null (fun v -> v) e.memory_citation));
         ]
         @ List.map (fun (k, v) -> (k, J.some v)) e.extra)
  | User_message_event e ->
      with_type "user_message"
        ([
           opt_str "client_id" e.client_id;
           ("message", J.some (J.String e.message));
           ( "images",
             J.opt (fun xs -> J.Array (List.map (fun s -> J.String s) xs)) e.images );
           ( "local_images",
             J.some (J.Array (List.map (fun s -> J.String s) e.local_images)) );
           ( "text_elements",
             J.some (J.Array (List.map Models.text_element_to_json e.text_elements)) );
         ]
         @ List.map (fun (k, v) -> (k, J.some v)) e.extra)
  | Agent_reasoning_event { text } ->
      with_type "agent_reasoning" [ ("text", J.some (J.String text)) ]
  | Agent_reasoning_raw_content_event { text } ->
      with_type "agent_reasoning_raw_content" [ ("text", J.some (J.String text)) ]
  | Agent_reasoning_section_break_event { item_id; summary_index } ->
      with_type "agent_reasoning_section_break"
        [
          ("item_id", J.some (J.String item_id));
          ("summary_index", J.some (J.int64 summary_index));
        ]
  | Session_configured_event e ->
      with_type "session_configured"
        ([
           ("session_id", J.some (J.String e.session_id));
           ("thread_id", J.some (J.String e.thread_id));
           opt_str "forked_from_id" e.forked_from_id;
           opt_str "parent_thread_id" e.parent_thread_id;
           ( "thread_source",
             J.opt (fun s -> J.String (thread_source_to_string s)) e.thread_source );
           opt_str "thread_name" e.thread_name;
           ("model", J.some (J.String e.model));
         ]
         @ List.map (fun (k, v) -> (k, J.some v)) e.extra)
  | Exec_approval_request_event e -> (
      match Approvals.exec_approval_request_to_json e with
      | J.Object fields -> J.Object (("type", J.String "exec_approval_request") :: fields)
      | other -> other)
  | Apply_patch_approval_request_event e -> (
      match Approvals.apply_patch_approval_request_to_json e with
      | J.Object fields ->
          J.Object (("type", J.String "apply_patch_approval_request") :: fields)
      | other -> other)
  | Plan_update_event { explanation; plan } ->
      with_type "plan_update"
        [
          ( "explanation",
            J.some (opt_or_null (fun s -> J.String s) explanation) );
          ("plan", J.some (J.Array plan));
        ]
  | Turn_aborted_event e ->
      with_type "turn_aborted"
        [
          opt_str "root_turn_id" e.root_turn_id;
          ( "turn_id",
            J.some (opt_or_null (fun s -> J.String s) e.turn_id) );
          opt_str "client_turn_id" e.client_turn_id;
          ("reason", J.some (J.String (turn_abort_reason_to_string e.reason)));
          ("error", J.opt error_event_to_json e.error);
          opt_i64 "started_at" e.started_at;
          opt_i64 "completed_at" e.completed_at;
          opt_i64 "duration_ms" e.duration_ms;
        ]
  | Shutdown_complete_event -> with_type "shutdown_complete" []
  | Raw_event raw -> raw

let extra_fields j known =
  match j with
  | J.Object fields ->
      List.filter (fun (k, _) -> k <> "type" && not (List.mem k known)) fields
  | _ -> []

let event_msg_of_json j =
  match J.opt_string j "type" with
  | Some "error" -> Ok (Error_event (error_event_of_json j))
  | Some "warning" ->
      Ok (Warning_event { message = Option.value (J.opt_string j "message") ~default:"" })
  | Some "guardian_warning" ->
      Ok
        (Guardian_warning_event
           { message = Option.value (J.opt_string j "message") ~default:"" })
  | Some "context_compacted" -> Ok Context_compacted_event
  | Some "thread_rolled_back" ->
      Ok (Thread_rolled_back_event { num_turns = J.int64_or j "num_turns" 0L })
  | Some ("task_started" | "turn_started") ->
      Ok
        (Turn_started_event
           {
             turn_id = Option.value (J.opt_string j "turn_id") ~default:"";
             client_turn_id = J.opt_string j "client_turn_id";
             root_turn_id = J.opt_string j "root_turn_id";
             trace_id = J.opt_string j "trace_id";
             started_at = J.opt_int64 j "started_at";
             model_context_window = J.opt_int64 j "model_context_window";
             collaboration_mode_kind =
               (match J.opt_string j "collaboration_mode_kind" with
                | Some s -> (
                    match Cfg.mode_kind_of_string s with Ok m -> m | Error _ -> Cfg.Mode_default)
                | None -> Cfg.Mode_default);
             turn_attribution =
               (match J.find "turn_attribution" j with
                | Some J.Null | None -> None
                | some -> some);
           })
  | Some ("task_complete" | "turn_complete") ->
      Ok
        (Turn_complete_event
           {
             root_turn_id = J.opt_string j "root_turn_id";
             turn_id = Option.value (J.opt_string j "turn_id") ~default:"";
             client_turn_id = J.opt_string j "client_turn_id";
             last_agent_message = J.opt_string j "last_agent_message";
             error =
               (match J.find "error" j with
                | Some (J.Object _ as e) -> Some (error_event_of_json e)
                | _ -> None);
             started_at = J.opt_int64 j "started_at";
             completed_at = J.opt_int64 j "completed_at";
             duration_ms = J.opt_int64 j "duration_ms";
             time_to_first_token_ms = J.opt_int64 j "time_to_first_token_ms";
           })
  | Some "token_count" ->
      Ok
        (Token_count_event
           {
             info =
               (match J.find "info" j with
                | Some (J.Object _ as v) -> Some (token_usage_info_of_json v)
                | _ -> None);
             rate_limits =
               (match J.find "rate_limits" j with
                | Some (J.Object _ as v) -> Some (rate_limit_snapshot_of_json v)
                | _ -> None);
           })
  | Some "agent_message" ->
      Ok
        (Agent_message_event
           {
             message = Option.value (J.opt_string j "message") ~default:"";
             phase =
               (match J.opt_string j "phase" with
                | Some s -> Models.message_phase_of_string s
                | None -> None);
             memory_citation =
               (match J.find "memory_citation" j with
                | Some J.Null | None -> None
                | some -> some);
             extra = extra_fields j [ "message"; "phase"; "memory_citation" ];
           })
  | Some "user_message" ->
      Ok
        (User_message_event
           {
             client_id = J.opt_string j "client_id";
             message = Option.value (J.opt_string j "message") ~default:"";
             images =
               (match J.opt_array j "images" with
                | None -> None
                | Some xs -> Some (List.filter_map J.as_string xs));
             local_images = J.string_list j "local_images";
             text_elements =
               List.map Models.text_element_of_json (J.array_or j "text_elements");
             extra =
               extra_fields j
                 [ "client_id"; "message"; "images"; "local_images"; "text_elements" ];
           })
  | Some "agent_reasoning" ->
      Ok (Agent_reasoning_event { text = Option.value (J.opt_string j "text") ~default:"" })
  | Some "agent_reasoning_raw_content" ->
      Ok
        (Agent_reasoning_raw_content_event
           { text = Option.value (J.opt_string j "text") ~default:"" })
  | Some "agent_reasoning_section_break" ->
      Ok
        (Agent_reasoning_section_break_event
           {
             item_id = Option.value (J.opt_string j "item_id") ~default:"";
             summary_index = J.int64_or j "summary_index" 0L;
           })
  | Some "session_configured" ->
      Ok
        (Session_configured_event
           {
             session_id = Option.value (J.opt_string j "session_id") ~default:"";
             thread_id = Option.value (J.opt_string j "thread_id") ~default:"";
             forked_from_id = J.opt_string j "forked_from_id";
             parent_thread_id = J.opt_string j "parent_thread_id";
             thread_source =
               (match J.opt_string j "thread_source" with
                | Some s -> Some (thread_source_of_string s)
                | None -> None);
             thread_name = J.opt_string j "thread_name";
             model = Option.value (J.opt_string j "model") ~default:"";
             extra =
               extra_fields j
                 [
                   "session_id";
                   "thread_id";
                   "forked_from_id";
                   "parent_thread_id";
                   "thread_source";
                   "thread_name";
                   "model";
                 ];
           })
  | Some "exec_approval_request" -> (
      match Approvals.exec_approval_request_of_json j with
      | Ok e -> Ok (Exec_approval_request_event e)
      | Error e -> Error e)
  | Some "apply_patch_approval_request" -> (
      match Approvals.apply_patch_approval_request_of_json j with
      | Ok e -> Ok (Apply_patch_approval_request_event e)
      | Error e -> Error e)
  | Some "plan_update" ->
      Ok
        (Plan_update_event
           { explanation = J.opt_string j "explanation"; plan = J.array_or j "plan" })
  | Some "turn_aborted" ->
      let reason =
        match J.opt_string j "reason" with
        | Some "replaced" -> Abort_replaced
        | Some "review_ended" -> Abort_review_ended
        | Some "budget_limited" -> Abort_budget_limited
        | _ -> Abort_interrupted
      in
      Ok
        (Turn_aborted_event
           {
             root_turn_id = J.opt_string j "root_turn_id";
             turn_id = J.opt_string j "turn_id";
             client_turn_id = J.opt_string j "client_turn_id";
             reason;
             error =
               (match J.find "error" j with
                | Some (J.Object _ as e) -> Some (error_event_of_json e)
                | _ -> None);
             started_at = J.opt_int64 j "started_at";
             completed_at = J.opt_int64 j "completed_at";
             duration_ms = J.opt_int64 j "duration_ms";
           })
  | Some "shutdown_complete" -> Ok Shutdown_complete_event
  | Some _ -> Ok (Raw_event j)
  | None -> Error "event_msg: missing type"

(* Event { id, msg } (protocol.rs) *)
type event = { id : string; msg : event_msg }

let event_to_json e =
  J.obj [ ("id", J.some (J.String e.id)); ("msg", J.some (event_msg_to_json e.msg)) ]

let event_of_json j =
  match J.find "msg" j with
  | Some msg -> (
      match event_msg_of_json msg with
      | Ok msg -> Ok { id = Option.value (J.opt_string j "id") ~default:""; msg }
      | Error e -> Error e)
  | None -> Error "event: missing msg"

(* ---------- Op (protocol.rs; in-process, not serde) ---------- *)
type op =
  | Op_interrupt
  | Op_interrupt_agent
  | Op_interrupt_if_no_pending_input of { turn_id : string }
  | Op_clean_background_terminals
  | Op_realtime_conversation_start of J.t
  | Op_realtime_conversation_attach of J.t
  | Op_realtime_conversation_attach_stream of J.t
  | Op_realtime_conversation_audio of J.t
  | Op_realtime_conversation_text of J.t
  | Op_realtime_conversation_speech of J.t
  | Op_realtime_conversation_close
  | Op_realtime_conversation_end of { realtime_session_id : string }
  | Op_realtime_conversation_detach of { realtime_session_id : string }
  | Op_realtime_conversation_list_voices
  | Op_recover_turn of J.t
  | Op_suspend_turn_and_shutdown of J.t
  | Op_thread_settings of J.t
  | Op_replace_dynamic_tools of J.t
  | Op_turn_settings of J.t
  | Op_inter_agent_communication of J.t
  | Op_exec_approval of { id : string; turn_id : string option; decision : Approvals.review_decision }
  | Op_patch_approval of { id : string; decision : Approvals.review_decision }
  | Op_cancel_patch_approval of { id : string; turn_id : string }
  | Op_resolve_elicitation of J.t
  | Op_dynamic_tool_response of J.t
  | Op_dynamic_tool_result of J.t
  | Op_refresh_mcp_servers
  | Op_reload_user_config
  | Op_compact
  | Op_set_thread_memory_mode of { mode : string }
  | Op_review of J.t
  | Op_approve_guardian_denied_action of J.t
  | Op_shutdown
  | Op_run_user_shell_command of { command : string; timeout_ms : int64 option }

(* upstream Op::kind() verbatim *)
let op_kind = function
  | Op_interrupt -> "interrupt"
  | Op_interrupt_agent -> "interrupt_agent"
  | Op_interrupt_if_no_pending_input _ -> "interrupt_if_no_pending_input"
  | Op_clean_background_terminals -> "clean_background_terminals"
  | Op_realtime_conversation_start _ -> "realtime_conversation_start"
  | Op_realtime_conversation_attach _ -> "realtime_conversation_attach"
  | Op_realtime_conversation_attach_stream _ -> "realtime_conversation_attach_stream"
  | Op_realtime_conversation_audio _ -> "realtime_conversation_audio"
  | Op_realtime_conversation_text _ -> "realtime_conversation_text"
  | Op_realtime_conversation_speech _ -> "realtime_conversation_speech"
  | Op_realtime_conversation_close -> "realtime_conversation_close"
  | Op_realtime_conversation_end _ -> "realtime_conversation_end"
  | Op_realtime_conversation_detach _ -> "realtime_conversation_detach"
  | Op_realtime_conversation_list_voices -> "realtime_conversation_list_voices"
  | Op_recover_turn _ -> "recover_turn"
  | Op_suspend_turn_and_shutdown _ -> "suspend_turn_and_shutdown"
  | Op_thread_settings _ -> "thread_settings"
  | Op_replace_dynamic_tools _ -> "replace_dynamic_tools"
  | Op_turn_settings _ -> "turn_settings"
  | Op_inter_agent_communication _ -> "inter_agent_communication"
  | Op_exec_approval _ -> "exec_approval"
  | Op_patch_approval _ | Op_cancel_patch_approval _ -> "patch_approval"
  | Op_resolve_elicitation _ -> "resolve_elicitation"
  | Op_dynamic_tool_response _ | Op_dynamic_tool_result _ -> "dynamic_tool_response"
  | Op_refresh_mcp_servers -> "refresh_mcp_servers"
  | Op_reload_user_config -> "reload_user_config"
  | Op_compact -> "compact"
  | Op_set_thread_memory_mode _ -> "set_thread_memory_mode"
  | Op_review _ -> "review"
  | Op_approve_guardian_denied_action _ -> "approve_guardian_denied_action"
  | Op_shutdown -> "shutdown"
  | Op_run_user_shell_command _ -> "run_user_shell_command"
