(* Core protocol types (OCCX-007).
   Upstream: codex-rs/protocol/src/protocol.rs (TokenUsage*, RateLimit*,
   SessionSource/ThreadSource, SessionMeta/SessionMetaLine,
   TurnContextItem, WorldStateItem, Event/EventMsg, Op),
   codex-rs/protocol/src/account.rs (PlanType), capabilities.rs
   (SelectedCapabilityRoot), turn_input.rs (TurnAttribution,
   CyberAccessProgram), sanitized_git_url.rs.
   Depth: all 88 EventMsg variants typed (payload records below);
   Raw_event remains only for unknown future tags, lossless.
   Round 3: nested payload structs/enums typed via
   Codex_event_payloads (P) and Codex_items (Items); the only J.t
   fields left in event payloads are upstream serde_json::Value
   fields (marked at their definitions in Codex_event_payloads).
   Op is not serde-serialized upstream (in-process submission);
   variant + kind() string verbatim, payloads fully typed (round 4). *)

module J = Codex_json
module Ids = Codex_ids
module Cfg = Codex_config_types
module Models = Codex_models
module Approvals = Codex_approvals
module P = Codex_event_payloads
module Items = Codex_items

(* total-decode helpers for nested typed payloads *)
let typed_or f j key default =
  match J.find key j with
  | Some v -> ( match f v with Ok x -> x | Error _ -> default)
  | None -> default

(* Round 52 strict field validators for constraint-shaped
   event payloads (hook runs, collab agent statuses): the
   total decoders below fill the remaining fields only after
   these pass, so a malformed run/status is an event_msg
   Error instead of a typed_or default. *)
let ( let* ) = Result.bind

let req_opt_string_field_r ctx j key =
  match J.find key j with
  | None -> Error (Printf.sprintf "%s: missing field `%s`" ctx key)
  | Some J.Null -> Ok None
  | Some (J.String s) -> Ok (Some s)
  | Some _ -> Error (Printf.sprintf "%s.%s: expected string" ctx key)

let collab_status_field_r ctx j =
  match J.find "status" j with
  | None -> Error (Printf.sprintf "%s: missing field `status`" ctx)
  | Some v -> (
      match P.agent_status_of_json v with
      | Ok _ -> Ok ()
      | Error e -> Error e)



(* Round 53 strict validators for approval-shaped events
   (request_permissions / request_user_input / elicitation /
   guardian / patch_apply): total decoders fill fields only
   after these pass, so malformed constraint payloads are
   event_msg Errors instead of typed_or/enum_or defaults. *)
let req_string_field_r ctx j key =
  match J.find key j with
  | None -> Error (Printf.sprintf "%s: missing field `%s`" ctx key)
  | Some (J.String s) -> Ok s
  | Some _ -> Error (Printf.sprintf "%s.%s: expected string" ctx key)

let default_string_field_r ctx j key =
  match J.find key j with
  | None -> Ok ""
  | Some (J.String s) -> Ok s
  | Some _ -> Error (Printf.sprintf "%s.%s: expected string" ctx key)

let default_opt_string_field_r ctx j key =
  match J.find key j with
  | None | Some J.Null -> Ok None
  | Some (J.String s) -> Ok (Some s)
  | Some _ -> Error (Printf.sprintf "%s.%s: expected string" ctx key)

let req_bool_field_r ctx j key =
  match J.find key j with
  | None -> Error (Printf.sprintf "%s: missing field `%s`" ctx key)
  | Some (J.Bool b) -> Ok b
  | Some _ -> Error (Printf.sprintf "%s.%s: expected bool" ctx key)

let req_int64_field_r ctx j key =
  match J.find key j with
  | None -> Error (Printf.sprintf "%s: missing field `%s`" ctx key)
  | Some v -> (
      match J.as_int64 v with
      | Some i -> Ok i
      | None -> Error (Printf.sprintf "%s.%s: expected i64" ctx key))

let default_int64_field_r ctx j key =
  match J.find key j with
  | None -> Ok 0L
  | Some v -> (
      match J.as_int64 v with
      | Some i -> Ok i
      | None -> Error (Printf.sprintf "%s.%s: expected i64" ctx key))

let default_opt_int64_field_r ctx j key =
  match J.find key j with
  | None | Some J.Null -> Ok None
  | Some v -> (
      match J.as_int64 v with
      | Some i -> Ok (Some i)
      | None -> Error (Printf.sprintf "%s.%s: expected i64" ctx key))

let req_enum_field_r ctx j key of_string =
  let* s = req_string_field_r ctx j key in
  match of_string s with
  | Some v -> Ok v
  | None -> Error (Printf.sprintf "%s.%s: unknown variant `%s`" ctx key s)

let default_opt_enum_field_r ctx j key of_string =
  match J.find key j with
  | None | Some J.Null -> Ok None
  | Some (J.String s) -> (
      match of_string s with
      | Some v -> Ok (Some v)
      | None ->
          Error (Printf.sprintf "%s.%s: unknown variant `%s`" ctx key s))
  | Some _ -> Error (Printf.sprintf "%s.%s: expected string" ctx key)

let req_typed_field_r ctx j key decode =
  match J.find key j with
  | None -> Error (Printf.sprintf "%s: missing field `%s`" ctx key)
  | Some v -> decode v

let default_opt_typed_field_r _ctx j key decode =
  match J.find key j with
  | None | Some J.Null -> Ok None
  | Some v -> (
      match decode v with Ok x -> Ok (Some x) | Error e -> Error e)


(* Round 54 strict validators for tool-call lifecycle
   events: same pattern as rounds 52-53, total decoders
   fill fields only after these pass. *)
let no_duplicate_fields_r ctx j keys =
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

let req_string_list_field_r ctx j key =
  match J.find key j with
  | None -> Error (Printf.sprintf "%s: missing field `%s`" ctx key)
  | Some (J.Array xs) ->
      if List.for_all (function J.String _ -> true | _ -> false) xs then Ok xs
      else Error (Printf.sprintf "%s.%s: expected string array" ctx key)
  | Some _ -> Error (Printf.sprintf "%s.%s: expected array" ctx key)

let req_list_field_r ctx j key decode =
  match J.find key j with
  | None -> Error (Printf.sprintf "%s: missing field `%s`" ctx key)
  | Some (J.Array xs) ->
      let rec go = function
        | [] -> Ok ()
        | x :: rest -> (
            match decode x with Ok _ -> go rest | Error e -> Error e)
      in
      go xs
  | Some _ -> Error (Printf.sprintf "%s.%s: expected array" ctx key)

let default_list_field_r ctx j key decode =
  match J.find key j with
  | None -> Ok ()
  | Some _ -> req_list_field_r ctx j key decode

let default_opt_bool_field_r ctx j key =
  match J.find key j with
  | None | Some J.Null -> Ok None
  | Some (J.Bool b) -> Ok (Some b)
  | Some _ -> Error (Printf.sprintf "%s.%s: expected bool" ctx key)

let default_enum_field_r ctx j key of_string =
  match J.find key j with
  | None -> Ok ()
  | Some (J.String v) -> (
      match of_string v with
      | Some _ -> Ok ()
      | None ->
          Error (Printf.sprintf "%s.%s: unknown variant `%s`" ctx key v))
  | Some _ -> Error (Printf.sprintf "%s.%s: expected string" ctx key)

let default_opt_u64_field_r ctx j key =
  match J.find key j with
  | None | Some J.Null -> Ok None
  | Some v -> (
      match J.as_int64 v with
      | Some i when i >= 0L -> Ok (Some i)
      | _ -> Error (Printf.sprintf "%s.%s: expected u64" ctx key))

let enum_or of_string j key default =
  match Option.bind (J.opt_string j key) of_string with
  | Some v -> v
  | None -> default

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

(* codex_rollout_budget_units is #[serde(default, skip_serializing)]
   upstream: it decodes from provider usage but never serializes
   back, and the occx record carries no slot for it (adding one
   would break record literals in other lines).  This extractor
   preserves the decoded value exactly as a JSON number. *)
let token_usage_codex_rollout_budget_units_of_json j =
  match J.find "codex_rollout_budget_units" j with
  | Some (J.Number _ as n) -> Some n
  | _ -> None

(* Chunk (protocol.rs): one unified-diff chunk; orig_index is the
   1-based line index of the first line in the original file. *)
type chunk = {
  chunk_orig_index : int;
  chunk_deleted_lines : string list;
  chunk_inserted_lines : string list;
}

let chunk_to_json c =
  J.obj
    [
      ("orig_index", J.some (J.int c.chunk_orig_index));
      ( "deleted_lines",
        J.some (J.Array (List.map (fun s -> J.String s) c.chunk_deleted_lines)) );
      ( "inserted_lines",
        J.some
          (J.Array (List.map (fun s -> J.String s) c.chunk_inserted_lines)) );
    ]

let chunk_of_json j =
  let string_list key =
    match J.find key j with
    | Some (J.Array xs) ->
        Ok
          (List.filter_map
             (function J.String s -> Some s | _ -> None)
             xs)
    | _ -> Error ("chunk." ^ key ^ ": expected array of strings")
  in
  match (J.opt_int64 j "orig_index", string_list "deleted_lines") with
  | None, _ -> Error "chunk.orig_index: expected unsigned integer"
  | _, Error e -> Error e
  | Some orig_index, Ok chunk_deleted_lines -> (
      match string_list "inserted_lines" with
      | Error e -> Error e
      | Ok chunk_inserted_lines ->
          Ok
            {
              chunk_orig_index = Int64.to_int orig_index;
              chunk_deleted_lines;
              chunk_inserted_lines;
            })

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

(* upstream TokenUsageInfo::fill_to_context_window: total is
   reset to the window, last carries only the (clamped)
   delta from the previous total, reasoning flag cleared. *)
let token_usage_info_fill_to_context_window info context_window =
  let previous_total = info.total_token_usage.total_tokens in
  let delta = Int64.max 0L (Int64.sub context_window previous_total) in
  {
    total_token_usage =
      { token_usage_default with total_tokens = context_window };
    last_token_usage = { token_usage_default with total_tokens = delta };
    last_usage_includes_reasoning = None;
    model_context_window = Some context_window;
  }

(* upstream TokenUsageInfo::full_context_window *)
let token_usage_info_full_context_window context_window =
  token_usage_info_fill_to_context_window
    {
      total_token_usage = token_usage_default;
      last_token_usage = token_usage_default;
      last_usage_includes_reasoning = None;
      model_context_window = Some context_window;
    }
    context_window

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


(* PlanType (account.rs, lowercase renames verbatim; serde(other)=Unknown) *)
type plan_type =
  | Plan_free | Plan_go | Plan_plus | Plan_pro | Plan_prolite | Plan_promax
  | Plan_team | Plan_self_serve_business_prolite
  | Plan_self_serve_business_usage_based | Plan_business | Plan_ent26
  | Plan_hc_consumption | Plan_law | Plan_finserv
  | Plan_enterprise_cbp_automation | Plan_enterprise_cbp_usage_based
  | Plan_enterprise | Plan_edu | Plan_edu_plus | Plan_edu_pro | Plan_sci
  | Plan_sci_plus | Plan_unknown

let plan_type_to_string = function
  | Plan_free -> "free" | Plan_go -> "go" | Plan_plus -> "plus"
  | Plan_pro -> "pro" | Plan_prolite -> "prolite" | Plan_promax -> "promax"
  | Plan_team -> "team"
  | Plan_self_serve_business_prolite -> "self_serve_business_prolite"
  | Plan_self_serve_business_usage_based -> "self_serve_business_usage_based"
  | Plan_business -> "business" | Plan_ent26 -> "ent26"
  | Plan_hc_consumption -> "hc_consumption" | Plan_law -> "law"
  | Plan_finserv -> "finserv"
  | Plan_enterprise_cbp_automation -> "enterprise_cbp_automation"
  | Plan_enterprise_cbp_usage_based -> "enterprise_cbp_usage_based"
  | Plan_enterprise -> "enterprise" | Plan_edu -> "edu"
  | Plan_edu_plus -> "edu_plus" | Plan_edu_pro -> "edu_pro"
  | Plan_sci -> "sci" | Plan_sci_plus -> "sci_plus" | Plan_unknown -> "unknown"

let plan_type_of_string = function
  | "free" -> Plan_free | "go" -> Plan_go | "plus" -> Plan_plus
  | "pro" -> Plan_pro | "prolite" -> Plan_prolite | "promax" -> Plan_promax
  | "team" -> Plan_team
  | "self_serve_business_prolite" -> Plan_self_serve_business_prolite
  | "self_serve_business_usage_based" -> Plan_self_serve_business_usage_based
  | "business" -> Plan_business | "ent26" -> Plan_ent26
  | "hc_consumption" -> Plan_hc_consumption | "law" -> Plan_law
  | "finserv" -> Plan_finserv
  | "enterprise_cbp_automation" -> Plan_enterprise_cbp_automation
  | "enterprise_cbp_usage_based" -> Plan_enterprise_cbp_usage_based
  | "enterprise" -> Plan_enterprise | "edu" -> Plan_edu
  | "edu_plus" -> Plan_edu_plus | "edu_pro" -> Plan_edu_pro
  | "sci" -> Plan_sci | "sci_plus" -> Plan_sci_plus
  | _ -> Plan_unknown (* serde(other) *)

let plan_has_native_usd_thread_usage = function
  | Plan_ent26 | Plan_hc_consumption | Plan_law | Plan_finserv -> true
  | _ -> false

let plan_supports_thread_usage p =
  plan_has_native_usd_thread_usage p
  || (match p with
      | Plan_business | Plan_enterprise_cbp_usage_based
      | Plan_enterprise_cbp_automation -> true
      | _ -> false)

let plan_is_team_like = function
  | Plan_team | Plan_self_serve_business_prolite
  | Plan_self_serve_business_usage_based -> true
  | _ -> false

let plan_is_business_like = function
  | Plan_business | Plan_ent26 | Plan_hc_consumption | Plan_law | Plan_finserv
  | Plan_enterprise_cbp_automation | Plan_enterprise_cbp_usage_based -> true
  | _ -> false

let plan_is_education_like = function
  | Plan_edu | Plan_edu_plus | Plan_edu_pro -> true | _ -> false

let plan_is_workspace_account p =
  plan_is_team_like p || plan_is_business_like p || plan_is_education_like p
  || (match p with Plan_enterprise | Plan_sci | Plan_sci_plus -> true | _ -> false)

(* ProviderAccount (account.rs) *)
type provider_account =
  | Account_api_key
  | Account_chatgpt of { email : string option; plan_type : plan_type }
  | Account_amazon_bedrock of { uses_codex_managed_credentials : bool }
  | Account_gcp

type rate_limit_snapshot = {
  limit_id : string option;
  limit_name : string option;
  normal_model_slug : string option;
  primary : rate_limit_window option;
  secondary : rate_limit_window option;
  credits : credits_snapshot option;
  individual_limit : spend_control_limit_snapshot option;
  spend_control_reached : bool option;
  plan_type : plan_type option;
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
      ("plan_type", J.some (opt_or_null (fun v -> J.String (plan_type_to_string v)) s.plan_type));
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
    plan_type = Option.map plan_type_of_string (J.opt_string j "plan_type");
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

(* Round 64 strict serde forms (protocol.rs SessionSource /
   SubAgentSource, externally tagged): a known variant with
   malformed content is an error, never the vscode default or
   a fabricated thread_spawn parent/depth; an unknown variant
   name still degrades to Unknown via serde(other), and the
   legacy occx sub_agent spelling is such an unknown name. *)
let sub_agent_source_of_json = function
  | J.String "review" -> Ok Sub_review
  | J.String "compact" -> Ok Sub_compact
  | J.String "memory_consolidation" -> Ok Sub_memory_consolidation
  | J.Object [ ("thread_spawn", (J.Object _ as inner)) ] ->
      let ctx = "sub_agent_source.thread_spawn" in
      let* () =
        no_duplicate_fields_r ctx inner
          [ "parent_thread_id"; "depth"; "agent_path"; "agent_nickname";
            "agent_role"; "agent_type" ]
      in
      if J.find "agent_role" inner <> None
         && J.find "agent_type" inner <> None
      then Error (ctx ^ ": duplicate field `agent_role`")
      else
        let* parent_thread_id =
          req_string_field_r ctx inner "parent_thread_id"
        in
        let* depth =
          match J.find "depth" inner with
          | None -> Error (ctx ^ ": missing field `depth`")
          | Some v -> (
              match J.as_int64 v with
              | Some d when d >= -2147483648L && d <= 2147483647L ->
                  Ok (Int64.to_int d)
              | _ -> Error (ctx ^ ".depth: expected i32"))
        in
        let* agent_path = default_opt_string_field_r ctx inner "agent_path" in
        let* agent_nickname =
          default_opt_string_field_r ctx inner "agent_nickname"
        in
        let* agent_role =
          match J.find "agent_role" inner with
          | Some _ -> default_opt_string_field_r ctx inner "agent_role"
          | None -> default_opt_string_field_r ctx inner "agent_type"
        in
        Ok
          (Sub_thread_spawn
             { parent_thread_id; depth; agent_path; agent_nickname;
               agent_role })
  | J.Object [ ("other", J.String s) ] -> Ok (Sub_other s)
  | J.Object [ ("other", _) ] ->
      Error "sub_agent_source.other: expected string"
  | J.Object _ -> Error "sub_agent_source: unknown variant"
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
  | Source_sub_agent sub ->
      (* serde rename_all="lowercase": SubAgent -> "subagent" *)
      J.obj [ ("subagent", J.some (sub_agent_source_to_json sub)) ]

let session_source_of_json = function
  | J.String "cli" -> Ok Source_cli
  | J.String "vscode" -> Ok Source_vscode
  | J.String "exec" -> Ok Source_exec
  | J.String "mcp" -> Ok Source_mcp
  | J.String _ -> Ok Source_unknown (* serde(other) *)
  | J.Object [ ("custom", J.String s) ] -> Ok (Source_custom s)
  | J.Object [ ("custom", _) ] -> Error "session_source.custom: expected string"
  | J.Object [ ("internal", J.String "memory_consolidation") ] ->
      Ok (Source_internal Internal_memory_consolidation)
  | J.Object [ ("internal", J.String "guardian") ] ->
      Ok (Source_internal Internal_guardian)
  | J.Object [ ("internal", _) ] ->
      Error "session_source.internal: unknown variant"
  | J.Object [ ("subagent", sub) ] -> (
      match sub_agent_source_of_json sub with
      | Ok s -> Ok (Source_sub_agent s)
      | Error e -> Error e)
  | J.Object [ _ ] -> Ok Source_unknown (* serde(other) *)
  | J.Object _ -> Error "session_source: expected single variant"
  | _ -> Error "session_source: expected string or object"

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

(* SessionSource::get_agent_path *)
let session_source_get_agent_path = function
  | Source_sub_agent (Sub_thread_spawn { agent_path; _ }) -> agent_path
  | _ -> None

(* upstream SessionSource::from_startup_arg *)
let session_source_from_startup_arg value =
  let trimmed = J.rust_trim value in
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

(* Product (protocol.rs): restriction product of a session source.
   Non-subagent built-in sources default to Codex; subagent and
   internal sources do not guess a product; custom sources map by
   case-insensitive exact name only. *)
type product = Product_chatgpt | Product_codex | Product_atlas

let product_to_string = function
  | Product_chatgpt -> "chatgpt"
  | Product_codex -> "codex"
  | Product_atlas -> "atlas"

let product_of_session_source_name value =
  match String.lowercase_ascii (J.rust_trim value) with
  | "chatgpt" -> Some Product_chatgpt
  | "codex" -> Some Product_codex
  | "atlas" -> Some Product_atlas
  | _ -> None

let session_source_restriction_product = function
  | Source_cli | Source_vscode | Source_exec | Source_mcp | Source_unknown ->
      Some Product_codex
  | Source_custom name -> product_of_session_source_name name
  | Source_internal _ | Source_sub_agent _ -> None

let session_source_matches_product_restriction source restriction =
  restriction = []
  ||
  match session_source_restriction_product source with
  | Some product -> List.mem product restriction
  | None -> false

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


(* SanitizedGitUrl (sanitized_git_url.rs): strip credentials; ssh `git`
   user preserved; remote-helper `transport::` prefixes peeled without
   recursion (whitespace anywhere in the first helper payload rejected:
   helpers can receive executable command lines); malformed -> Error
   "invalid git remote URL" without exposing the input. gix-url parse
   approximated by authority inspection, preserving the original text
   whenever no credential needs removal (escaped paths stay escaped).
   SCP-style bracketed-IPv6 remotes take the upstream fallback: the
   path after `]:` is opaque and may contain spaces or raw percent
   bytes URL parsing would reject. *)
let sanitize_git_url value =
  let invalid = Error "invalid git remote URL" in
  let is_whitespace c =
    c = ' ' || c = '\t' || c = '\n' || c = '\r' || c = '\x0b' || c = '\x0c'
  in
  (* Rust char::is_whitespace also covers the Unicode
     White_Space code points; a helper payload or URL
     carrying one (e.g. a non-breaking space) is rejected
     upstream, never treated as path text. *)
  let has_whitespace s =
    String.exists is_whitespace s
    ||
    let n = String.length s in
    let byte i = if i < n then Char.code s.[i] else -1 in
    let rec go i =
      if i >= n then false
      else
        match byte i with
        | 0xC2 when byte (i + 1) = 0x85 || byte (i + 1) = 0xA0 -> true
        | 0xE1 when byte (i + 1) = 0x9A && byte (i + 2) = 0x80 -> true
        | 0xE2
          when byte (i + 1) = 0x80
               && ((byte (i + 2) >= 0x80 && byte (i + 2) <= 0x8A)
                   || byte (i + 2) = 0xA8 || byte (i + 2) = 0xA9
                   || byte (i + 2) = 0xAF) ->
            true
        | 0xE2 when byte (i + 1) = 0x81 && byte (i + 2) = 0x9F -> true
        | 0xE3 when byte (i + 1) = 0x80 && byte (i + 2) = 0x80 -> true
        | _ -> go (i + 1)
    in
    go 0
  in
  let is_helper_transport t =
    t <> ""
    && String.for_all
         (fun c ->
           (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
           || (c >= '0' && c <= '9') || c = '+' || c = '-' || c = '.')
         t
  in
  let find_sub_from s sub start =
    let ls = String.length s and ln = String.length sub in
    let rec go i =
      if i + ln > ls then None
      else if String.sub s i ln = sub then Some i
      else go (i + 1)
    in
    go start
  in
  let find_sub s sub = find_sub_from s sub 0 in
  (* Tail-recursive peel: deeply nested helpers (4096 prefixes
     upstream) must not overflow the stack. *)
  let rec peel address first =
    match find_sub address "::" with
    | Some i ->
        let transport = String.sub address 0 i in
        let nested =
          String.sub address (i + 2) (String.length address - i - 2)
        in
        if is_helper_transport transport then
          if first && has_whitespace nested then invalid
          else peel nested false
        else Ok address
    | None -> Ok address
  in
  (* Host validation approximating the gix parse: a bracketed
     host must carry a real IPv6 literal (hex groups, at most
     one :: compression, an optional dotted-quad tail) and
     only an optional u16 port; an unbracketed host carries
     no brackets and only an optional u16 port.  A forged
     bracket or an overflowing port is malformed, never a
     host to strip credentials toward. *)
  let host_is_valid host =
    let port_is_valid port =
      port <> ""
      && String.for_all (fun c -> c >= '0' && c <= '9') port
      &&
      let value =
        String.fold_left
          (fun acc c -> min 65536 ((acc * 10) + Char.code c - Char.code '0'))
          0 port
      in
      value <= 65535
    in
    let ipv6_is_valid text =
      let is_hex_group group =
        let len = String.length group in
        len >= 1 && len <= 4
        && String.for_all
             (fun c ->
               (c >= '0' && c <= '9')
               || (c >= 'a' && c <= 'f')
               || (c >= 'A' && c <= 'F'))
             group
      in
      let is_ipv4_tail group =
        match String.split_on_char '.' group with
        | [ a; b; c; d ] ->
            List.for_all
              (fun octet ->
                octet <> ""
                && String.for_all (fun ch -> ch >= '0' && ch <= '9') octet
                && (String.length octet = 1 || octet.[0] <> '0')
                &&
                let value =
                  String.fold_left
                    (fun acc ch ->
                      min 256 ((acc * 10) + Char.code ch - Char.code '0'))
                    0 octet
                in
                value <= 255)
              [ a; b; c; d ]
        | _ -> false
      in
      (* Count 16-bit groups; a dotted-quad tail counts as
         two and must be last.  None on any malformed group. *)
      let count_groups groups =
        let rec go acc = function
          | [] -> Some acc
          | [ last ] when String.contains last '.' ->
              if is_ipv4_tail last then Some (acc + 2) else None
          | group :: rest ->
              if is_hex_group group then go (acc + 1) rest else None
        in
        go 0 groups
      in
      let split_once_double_colon text =
        let len = String.length text in
        let rec go i =
          if i + 1 >= len then None
          else if text.[i] = ':' && text.[i + 1] = ':' then
            Some
              ( String.sub text 0 i,
                String.sub text (i + 2) (len - i - 2) )
          else go (i + 1)
        in
        go 0
      in
      if text = "" || String.contains text '%' then false
      else
        match split_once_double_colon text with
        | Some (left, right) ->
            if String.contains left '.' then false
            else if
              String.contains right ':'
              && (let len = String.length right in
                  let rec has_double i =
                    i + 1 < len
                    && ((right.[i] = ':' && right.[i + 1] = ':')
                        || has_double (i + 1))
                  in
                  has_double 0)
            then false
            else
              let side_groups side =
                if side = "" then Some 0
                else count_groups (String.split_on_char ':' side)
              in
              (match (side_groups left, side_groups right) with
               | Some a, Some b -> a + b <= 7
               | _ -> false)
        | None -> (
            match count_groups (String.split_on_char ':' text) with
            | Some total -> total = 8
            | None -> false)
    in
    if host = "" then false
    else if host.[0] = '[' then
      match String.index_opt host ']' with
      | None -> false
      | Some close ->
          ipv6_is_valid (String.sub host 1 (close - 1))
          &&
          let rest =
            String.sub host (close + 1) (String.length host - close - 1)
          in
          rest = ""
          || (String.length rest > 1 && rest.[0] = ':'
              && port_is_valid
                   (String.sub rest 1 (String.length rest - 1)))
    else if String.contains host '[' || String.contains host ']' then false
    else
      match String.rindex_opt host ':' with
      | None -> true
      | Some colon ->
          colon > 0
          && port_is_valid
               (String.sub host (colon + 1)
                  (String.length host - colon - 1))
  in
  match peel value true with
  | Error e -> Error e
  | Ok address ->
      let helper_prefix =
        String.sub value 0 (String.length value - String.length address)
      in
      if address = "" then invalid
      else
        (match find_sub address "://" with
         | Some si ->
             let scheme = String.sub address 0 si in
             let scheme_lower = String.lowercase_ascii scheme in
             let rest =
               String.sub address (si + 3) (String.length address - si - 3)
             in
             if
               (not (is_helper_transport scheme)) || has_whitespace address
             then invalid
             else
               let authority_end =
                 (* Git treats '?' and '#' as authority text on
                    non-HTTP transports, so credentials there may
                    contain those delimiters. *)
                 let stops =
                   if scheme_lower = "http" || scheme_lower = "https"
                   then [ '/'; '?'; '#' ]
                   else [ '/' ]
                 in
                 let rec go i =
                   if i >= String.length rest then String.length rest
                   else if List.mem rest.[i] stops then i
                   else go (i + 1)
                 in
                 go 0
               in
               let authority = String.sub rest 0 authority_end in
               let path =
                 String.sub rest authority_end
                   (String.length rest - authority_end)
               in
               if authority = "" then
                 (* file:///path has an empty authority and no
                    credentials to strip. *)
                 if scheme_lower = "file" then Ok value else invalid
               else
                 (match String.rindex_opt authority '@' with
                  | None ->
                      if host_is_valid authority then Ok value else invalid
                  | Some at ->
                      let userinfo = String.sub authority 0 at in
                      let host =
                        String.sub authority (at + 1)
                          (String.length authority - at - 1)
                      in
                      if
                        not
                          (host_is_valid host
                          || (host = "" && scheme_lower = "file"))
                      then invalid
                      else
                        let preserve_git =
                          scheme_lower = "ssh" && userinfo = "git"
                        in
                        if preserve_git then Ok value
                        else
                          let user =
                            if
                              scheme_lower = "ssh"
                              && (userinfo = "git"
                                  || (String.length userinfo >= 4
                                      && String.sub userinfo 0 4 = "git:"))
                            then "git@"
                            else ""
                          in
                          Ok
                            (helper_prefix ^ scheme ^ "://" ^ user ^ host
                           ^ path))
         | None -> (
             (* SCP-style [user@]host:path. A bracketed IPv6 host
                takes the upstream fallback (gix mistakes its
                first colon for the separator): validate the
                ssh authority, keep the opaque path verbatim. *)
             let bracket_form =
               match String.index_opt address '[' with
               | Some open_bracket -> (
                   match find_sub_from address "]:" open_bracket with
                   | Some close ->
                       let user_part =
                         String.sub address 0 open_bracket
                       in
                       let host =
                         String.sub address open_bracket
                           (close - open_bracket + 1)
                       in
                       let path =
                         String.sub address (close + 2)
                           (String.length address - close - 2)
                       in
                       Some (user_part, host, path)
                   | None -> None)
               | None -> None
             in
             match bracket_form with
             | Some (user_part, host, path) ->
                 if path = "" || not (host_is_valid host) then invalid
                 else if user_part = "" then Ok value
                 else if
                   String.length user_part > 1
                   && user_part.[String.length user_part - 1] = '@'
                 then
                   let user =
                     String.sub user_part 0 (String.length user_part - 1)
                   in
                   if
                     user = "" || has_whitespace user
                     || String.contains user '/'
                   then invalid
                   else if user = "git" then Ok value
                   else Ok (helper_prefix ^ host ^ ":" ^ path)
                 else invalid
             | None -> (
                 if has_whitespace address then invalid
                 else
                   match String.index_opt address ':' with
                   | None ->
                       (* A local-path remote (absolute, ./, ../
                          or bare) carries no authority and no
                          credentials; gix parses it as a file
                          path and upstream preserves it.  An
                          @ with no colon is not a path form
                          this accepts, so it fails closed. *)
                       if String.contains address '@' then invalid
                       else Ok value
                   | Some colon ->
                       let authority = String.sub address 0 colon in
                       let path =
                         String.sub address (colon + 1)
                           (String.length address - colon - 1)
                       in
                       if path = "" || authority = "" then invalid
                       else if String.contains authority '/' then
                         (* A slash before the colon makes this a
                            local path, not SCP authority text:
                            preserve it only when no @ anywhere
                            could be smuggling credentials past
                            the authority check (scheme-relative
                            //user:secret@host fails closed). *)
                         if String.contains address '@' then invalid
                         else Ok value
                       else
                         (match String.rindex_opt authority '@' with
                          | None ->
                              if host_is_valid authority then Ok value
                              else invalid
                          | Some at ->
                              let user = String.sub authority 0 at in
                              let host =
                                String.sub authority (at + 1)
                                  (String.length authority - at - 1)
                              in
                              if user = "" || not (host_is_valid host)
                              then invalid
                              else if user = "git" then Ok value
                              else
                                Ok
                                  (helper_prefix
                                  ^ String.sub address (at + 1)
                                      (String.length address - at - 1))))))

(* deserialize_optional_sanitized_git_url: malformed legacy origins
   degrade to None, never fail the rollout load. *)
let sanitize_git_url_opt = function
  | None -> None
  | Some v -> (match sanitize_git_url v with Ok u -> Some u | Error _ -> None)

(* GitInfo (protocol.rs); repository_url sanitized on decode. *)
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
    repository_url = sanitize_git_url_opt (J.opt_string j "repository_url");
  }

(* Round 64 strict serde form (protocol.rs GitInfo): wrong-typed
   commit_hash / branch / repository_url are errors; only a
   malformed repository_url string degrades to None under the
   sanitized-url deserialize_with. *)
let git_info_of_json_result j =
  let ctx = "git_info" in
  let* () =
    no_duplicate_fields_r ctx j [ "commit_hash"; "branch"; "repository_url" ]
  in
  let* commit_hash = default_opt_string_field_r ctx j "commit_hash" in
  let* branch = default_opt_string_field_r ctx j "branch" in
  let* repository_url =
    match J.find "repository_url" j with
    | None | Some J.Null -> Ok None
    | Some (J.String v) -> Ok (sanitize_git_url_opt (Some v))
    | Some _ -> Error "git_info.repository_url: expected string"
  in
  Ok { commit_hash; branch; repository_url }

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


(* dynamic_tools.rs normalize_dynamic_tool_specs: legacy flat
   SessionMeta shape ({namespace?, name, ..., exposeToContext?},
   no type tag) groups by namespace in first-seen order;
   defer_loading defaults to not expose_to_context, then false.
   Mixing canonical (type-tagged) and legacy entries is an error.
   Round 68: upstream reads Vec<serde_json::Value>, so duplicate
   keys collapse last-spelling-wins at every level before the
   legacy/canonical classification (a present but non-string
   type is canonical, never legacy), and both arms decode
   strict: legacy identity is never fabricated, a wrong-typed
   namespace / deferLoading / exposeToContext is an error
   instead of silently un-namespacing or defaulting the tool,
   non-object entries error, and canonical specs validate
   required fields and the deferLoading bool. *)
let rec dynamic_tool_collapse_value = function
  | J.Object fields ->
      let collapsed =
        List.fold_left
          (fun acc (k, v) ->
            (k, dynamic_tool_collapse_value v) :: List.remove_assoc k acc)
          [] fields
      in
      J.Object (List.rev collapsed)
  | J.Array xs -> J.Array (List.map dynamic_tool_collapse_value xs)
  | other -> other

let dynamic_tool_has_legacy_fields j =
  J.find "namespace" j <> None
  || J.find "exposeToContext" j <> None
  || J.find "type" j = None

let dynamic_tool_req_string ctx j key =
  match J.find key j with
  | Some (J.String v) -> Ok v
  | Some _ -> Error (Printf.sprintf "%s.%s: expected string" ctx key)
  | None -> Error (Printf.sprintf "%s: missing field `%s`" ctx key)

let dynamic_tool_opt_string ctx j key =
  match J.find key j with
  | None | Some J.Null -> Ok None
  | Some (J.String v) -> Ok (Some v)
  | Some _ -> Error (Printf.sprintf "%s.%s: expected string" ctx key)

let dynamic_tool_opt_bool ctx j key =
  match J.find key j with
  | None | Some J.Null -> Ok None
  | Some (J.Bool b) -> Ok (Some b)
  | Some _ -> Error (Printf.sprintf "%s.%s: expected bool" ctx key)

let dynamic_tool_function_validate ctx j =
  match j with
  | J.Object _ ->
      let* _ = dynamic_tool_req_string ctx j "name" in
      let* _ = dynamic_tool_req_string ctx j "description" in
      let* () =
        match J.find "inputSchema" j with
        | Some _ -> Ok ()
        | None -> Error (ctx ^ ": missing field `inputSchema`")
      in
      let* () =
        match J.find "deferLoading" j with
        | None | Some (J.Bool _) -> Ok ()
        | Some _ -> Error (ctx ^ ".deferLoading: expected bool")
      in
      Ok ()
  | _ -> Error (ctx ^ ": expected object")

let dynamic_tool_canonical_of_json j =
  let ctx = "dynamic_tool_spec" in
  match j with
  | J.Object _ -> (
      match J.find "type" j with
      | Some (J.String "function") ->
          let* () = dynamic_tool_function_validate ctx j in
          dynamic_tool_spec_of_json j
      | Some (J.String "namespace") ->
          let* _ = dynamic_tool_req_string ctx j "name" in
          let* _ = dynamic_tool_req_string ctx j "description" in
          let* tools =
            match J.find "tools" j with
            | Some (J.Array tools) -> Ok tools
            | Some _ -> Error (ctx ^ ".tools: expected array")
            | None -> Error (ctx ^ ": missing field `tools`")
          in
          let rec go = function
            | [] -> dynamic_tool_spec_of_json j
            | tool :: rest -> (
                match tool with
                | J.Object _ -> (
                    match J.find "type" tool with
                    | Some (J.String "function") ->
                        let* () = dynamic_tool_function_validate ctx tool in
                        go rest
                    | Some (J.String other) ->
                        Error
                          (Printf.sprintf
                             "%s.tools: unknown variant `%s`" ctx other)
                    | Some _ -> Error (ctx ^ ".tools.type: expected string")
                    | None -> Error (ctx ^ ".tools: missing field `type`"))
                | _ -> Error (ctx ^ ".tools: expected object"))
          in
          go tools
      | Some (J.String other) ->
          Error (Printf.sprintf "unknown dynamic tool spec type: %s" other)
      | Some _ -> Error (ctx ^ ".type: expected string")
      | None -> Error (ctx ^ ": missing type"))
  | _ -> Error (ctx ^ ": expected object")

let dynamic_tool_legacy_of_json j =
  let ctx = "legacy_dynamic_tool_spec" in
  match j with
  | J.Object _ ->
      let* namespace = dynamic_tool_opt_string ctx j "namespace" in
      let* _ = dynamic_tool_req_string ctx j "name" in
      let* _ = dynamic_tool_req_string ctx j "description" in
      let* () =
        match J.find "inputSchema" j with
        | Some _ -> Ok ()
        | None -> Error (ctx ^ ": missing field `inputSchema`")
      in
      let* defer_loading = dynamic_tool_opt_bool ctx j "deferLoading" in
      let* expose_to_context =
        dynamic_tool_opt_bool ctx j "exposeToContext"
      in
      let defer_loading =
        match defer_loading with
        | Some b -> b
        | None -> (
            match expose_to_context with
            | Some visible -> not visible
            | None -> false)
      in
      Ok (namespace, { (dynamic_function_of_json j) with defer_loading })
  | _ -> Error (ctx ^ ": expected object")

let group_dynamic_tools_by_namespace tools =
  let rec group acc = function
    | [] -> List.rev acc
    | (namespace, fn) :: rest -> (
        match namespace with
        | None -> group (Dynamic_function fn :: acc) rest
        | Some namespace ->
            if
              List.exists
                (function
                  | Dynamic_namespace ns -> ns.name = namespace | _ -> false)
                acc
            then
              group
                (List.map
                   (function
                     | Dynamic_namespace ns when ns.name = namespace ->
                         Dynamic_namespace
                           { ns with tools = ns.tools @ [ fn ] }
                     | other -> other)
                   acc)
                rest
            else
              group
                (Dynamic_namespace
                   { name = namespace; description = ""; tools = [ fn ] }
                 :: acc)
                rest)
  in
  group [] tools

let normalize_dynamic_tool_specs values =
  let values = List.map dynamic_tool_collapse_value values in
  let has_legacy =
    List.exists
      (fun v ->
        dynamic_tool_has_legacy_fields v
        ||
        match J.opt_array v "tools" with
        | Some tools -> List.exists dynamic_tool_has_legacy_fields tools
        | None -> false)
      values
  in
  let has_canonical =
    List.exists (fun v -> J.find "type" v <> None) values
  in
  if has_legacy && has_canonical then
    Error
      "dynamic tools must use either canonical or legacy format consistently"
  else if not has_legacy then
    let rec go acc = function
      | [] -> Ok (List.rev acc)
      | v :: rest -> (
          match dynamic_tool_canonical_of_json v with
          | Ok spec -> go (spec :: acc) rest
          | Error e -> Error e)
    in
    go [] values
  else
    let rec go acc = function
      | [] -> Ok (group_dynamic_tools_by_namespace (List.rev acc))
      | v :: rest -> (
          match dynamic_tool_legacy_of_json v with
          | Ok tool -> go (tool :: acc) rest
          | Error e -> Error e)
    in
    go [] values

(* dynamic_tools.rs deserialize_dynamic_tool_specs:
   Option<Vec<Value>> then normalize. *)
let deserialize_dynamic_tool_specs = function
  | J.Null -> Ok None
  | J.Array values -> (
      match normalize_dynamic_tool_specs values with
      | Ok specs -> Ok (Some specs)
      | Error e -> Error e)
  | _ -> Error "dynamic_tools: expected array"

(* SelectedCapabilityRoot (capabilities.rs, camelCase; location
   tag="type" camelCase, environmentId rename) *)
type capability_root_location =
  | Capability_environment of { environment_id : string; path : string }

type selected_capability_root = {
  root_id : string;
  location : capability_root_location;
}

let selected_capability_root_to_json r =
  let location =
    match r.location with
    | Capability_environment { environment_id; path } ->
        J.obj
          [ ("type", J.some (J.String "environment"));
            ("environmentId", J.some (J.String environment_id));
            ("path", J.some (J.String path)) ]
  in
  J.obj [ ("id", J.some (J.String r.root_id)); ("location", J.some location) ]

(* capabilities.rs deserialize_path_uri_from_api_path: a file URI
   (including a foreign-convention one such as file:///C:/...) is
   parsed as a PathUri first; only a non-URI spelling falls back
   to the legacy native-path conversion. The stored path is the
   canonical PathUri string, which is also the serialize form. *)
let capability_root_path_of_api_path path =
  match Codex_path_uri.path_uri_parse path with
  | Ok uri -> Ok (Codex_path_uri.path_uri_to_string uri)
  | Error _ -> (
      match
        Codex_path_uri.legacy_app_path_string_to_inferred_path_uri
          (Codex_path_uri.legacy_app_path_string_from_string path)
      with
      | Some uri -> Ok (Codex_path_uri.path_uri_to_string uri)
      | None ->
          Error
            (Printf.sprintf "path `%s` is not absolute" path))

let selected_capability_root_of_json j =
  (* Strict serde form: duplicated known fields (id/location
     and the tagged location interior) are deserialize
     errors, never first-spelling-wins identity or path. *)
  match
    ( no_duplicate_fields_r "selected_capability_root" j
        [ "id"; "location" ],
      J.find "location" j )
  with
  | Error e, _ -> Error e
  | Ok (), Some loc -> (
      match
        no_duplicate_fields_r "capability_root_location" loc
          [ "type"; "environmentId"; "path" ]
      with
      | Error e -> Error e
      | Ok () -> (
          match J.opt_string j "id" with
          | None ->
              Error "selected_capability_root: missing field `id`/`location`"
          | Some root_id -> (
              match J.opt_string loc "type" with
       | Some "environment" ->
           (match J.opt_string loc "environmentId", J.opt_string loc "path" with
            | Some environment_id, Some path -> (
                match capability_root_path_of_api_path path with
                | Ok path ->
                    Ok
                      { root_id;
                        location =
                          Capability_environment { environment_id; path } }
                | Error e -> Error e)
            | _ -> Error "capability_root_location: missing environmentId/path")
       | Some other ->
           Error ("unknown variant `" ^ other ^ "`, expected `environment`")
              | None ->
                  Error "capability_root_location: missing field `type`")))
  | Ok (), None ->
      Error "selected_capability_root: missing field `id`/`location`"

(* EnvironmentCapabilityRoots: split by environment keeping original
   indices, collect restores order (skill aliases e0,e1,... stable). *)
let capability_roots_for_environment environment_id roots =
  List.filter_map
    (fun (index, root) ->
      match root.location with
      | Capability_environment { environment_id = eid; _ }
        when eid = environment_id -> Some (index, root)
      | _ -> None)
    (List.mapi (fun i r -> (i, r)) roots)

let capability_roots_collect selections =
  List.concat selections
  |> List.sort (fun (a, _) (b, _) -> compare a b)
  |> List.map snd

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
  selected_capability_roots : selected_capability_root list;
  memory_mode : string option;
  history_mode : thread_history_mode;
  history_base : history_position option;
  subagent_history_start_ordinal : int64 option;
  multi_agent_version : multi_agent_version option;
  context_window : P.session_context_window option;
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
      else
        J.some
          (J.Array (List.map selected_capability_root_to_json
                      m.selected_capability_roots)) );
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
    ("context_window", J.opt P.session_context_window_to_json m.context_window);
  ]

let session_meta_to_json m = J.obj (session_meta_fields m)

(* Round 64 strict serde form (protocol.rs SessionMeta /
   SessionMetaLine): required scalars are never fabricated
   empty, malformed provenance / roots / history position /
   context window / dynamic tools are errors instead of being
   cleared or filtered, duplicate known fields (including the
   agent_type alias) are errors on the direct derive path.
   Option and serde(default) fields keep their upstream
   absent-or-null defaults. The line path first collapses the
   wire through serde_json::Value semantics (duplicate keys,
   last spelling wins, recursively) and inserts session_id
   from id when absent, exactly as upstream. *)
let default_bool_field_r ctx j key =
  match J.find key j with
  | None -> Ok false
  | Some (J.Bool b) -> Ok b
  | Some _ -> Error (Printf.sprintf "%s.%s: expected bool" ctx key)

let opt_string_list_field_r ctx j key =
  match J.find key j with
  | None | Some J.Null -> Ok None
  | Some (J.Array xs) ->
      if List.for_all (function J.String _ -> true | _ -> false) xs then
        Ok (Some (List.filter_map J.as_string xs))
      else Error (Printf.sprintf "%s.%s: expected string array" ctx key)
  | Some _ -> Error (Printf.sprintf "%s.%s: expected array" ctx key)

let dynamic_tools_strict_r ctx values =
  let function_strict j =
    let* () =
      no_duplicate_fields_r ctx j
        [ "type"; "name"; "description"; "inputSchema"; "outputSchema";
          "deferLoading"; "namespace"; "exposeToContext" ]
    in
    let* _ = req_string_field_r ctx j "name" in
    let* _ = req_string_field_r ctx j "description" in
    let* () =
      match J.find "inputSchema" j with
      | None -> Error (ctx ^ ": missing field `inputSchema`")
      | Some _ -> Ok ()
    in
    let* _ = default_opt_string_field_r ctx j "namespace" in
    let* () =
      List.fold_left
        (fun acc key ->
          let* () = acc in
          match J.find key j with
          | None | Some J.Null -> Ok ()
          | Some (J.Bool _) -> Ok ()
          | Some _ ->
              Error (Printf.sprintf "%s.%s: expected bool" ctx key))
        (Ok ()) [ "deferLoading"; "exposeToContext" ]
    in
    Ok ()
  in
  List.fold_left
    (fun acc value ->
      let* () = acc in
      match value with
      | J.Object _ -> (
          match J.find "type" value with
          | Some (J.String "function") -> function_strict value
          | Some (J.String "namespace") ->
              let* () =
                no_duplicate_fields_r ctx value
                  [ "type"; "name"; "description"; "tools" ]
              in
              let* _ = req_string_field_r ctx value "name" in
              let* _ = req_string_field_r ctx value "description" in
              req_list_field_r ctx value "tools" (fun tool ->
                  match J.find "type" tool with
                  | Some (J.String "function") -> function_strict tool
                  | _ -> Error (ctx ^ ".tools: expected function spec"))
          | Some (J.String other) ->
              Error (ctx ^ ": unknown variant `" ^ other ^ "`")
          | Some _ -> Error (ctx ^ ".type: expected string")
          | None -> function_strict value)
      | _ -> Error (ctx ^ ": expected object"))
    (Ok ()) values

let session_meta_known_fields =
  [ "account_scoped"; "creator_user_id"; "creator_account_id"; "session_id";
    "id"; "forked_from_id"; "attached_thread";
    "forked_from_ordinal_exclusive"; "parent_thread_id"; "timestamp"; "cwd";
    "runtime_workspace_roots"; "originator"; "cli_version"; "source";
    "thread_source"; "agent_nickname"; "agent_role"; "agent_type";
    "agent_path"; "model_provider"; "base_instructions"; "dynamic_tools";
    "selected_capability_roots"; "memory_mode"; "history_mode";
    "history_base"; "subagent_history_start_ordinal"; "multi_agent_version";
    "context_window" ]

let session_meta_of_json j =
  let ctx = "session_meta" in
  let* () = no_duplicate_fields_r ctx j session_meta_known_fields in
  if J.find "agent_role" j <> None && J.find "agent_type" j <> None then
    Error "session_meta: duplicate field `agent_role`"
  else
    let* account_scoped = default_bool_field_r ctx j "account_scoped" in
    let* creator_user_id =
      default_opt_string_field_r ctx j "creator_user_id"
    in
    let* creator_account_id =
      default_opt_string_field_r ctx j "creator_account_id"
    in
    let* session_id = req_string_field_r ctx j "session_id" in
    let* id = req_string_field_r ctx j "id" in
    let* forked_from_id = default_opt_string_field_r ctx j "forked_from_id" in
    let* attached_thread = default_bool_field_r ctx j "attached_thread" in
    let* forked_from_ordinal_exclusive =
      default_opt_u64_field_r ctx j "forked_from_ordinal_exclusive"
    in
    let* parent_thread_id =
      default_opt_string_field_r ctx j "parent_thread_id"
    in
    let* timestamp = req_string_field_r ctx j "timestamp" in
    let* cwd = req_string_field_r ctx j "cwd" in
    let* runtime_workspace_roots =
      opt_string_list_field_r ctx j "runtime_workspace_roots"
    in
    let* originator = req_string_field_r ctx j "originator" in
    let* cli_version = req_string_field_r ctx j "cli_version" in
    let* source =
      match J.find "source" j with
      | None -> Ok Source_vscode
      | Some v -> session_source_of_json v
    in
    let* thread_source =
      let* raw = default_opt_string_field_r ctx j "thread_source" in
      Ok (Option.map thread_source_of_string raw)
    in
    let* agent_nickname = default_opt_string_field_r ctx j "agent_nickname" in
    let* agent_role =
      match J.find "agent_role" j with
      | Some _ -> default_opt_string_field_r ctx j "agent_role"
      | None -> default_opt_string_field_r ctx j "agent_type"
    in
    let* agent_path = default_opt_string_field_r ctx j "agent_path" in
    let* model_provider = default_opt_string_field_r ctx j "model_provider" in
    let* base_instructions =
      match J.find "base_instructions" j with
      | None | Some J.Null -> Ok None
      | Some bi -> (
          match Models.base_instructions_of_json bi with
          | Ok v -> Ok (Some v)
          | Error e -> Error e)
    in
    let* dynamic_tools =
      match J.find "dynamic_tools" j with
      | None | Some J.Null -> Ok None
      | Some (J.Array xs) ->
          let* () = dynamic_tools_strict_r "dynamic_tools" xs in
          (match normalize_dynamic_tool_specs xs with
           | Ok specs -> Ok (Some specs)
           | Error e -> Error e)
      | Some _ -> Error "session_meta.dynamic_tools: expected array"
    in
    let* selected_capability_roots =
      match J.find "selected_capability_roots" j with
      | None -> Ok []
      | Some (J.Array xs) ->
          let rec go acc = function
            | [] -> Ok (List.rev acc)
            | x :: rest -> (
                let* () =
                  no_duplicate_fields_r "selected_capability_root" x
                    [ "id"; "location" ]
                in
                match selected_capability_root_of_json x with
                | Ok v -> go (v :: acc) rest
                | Error e -> Error e)
          in
          go [] xs
      | Some _ ->
          Error "session_meta.selected_capability_roots: expected array"
    in
    let* memory_mode = default_opt_string_field_r ctx j "memory_mode" in
    let* history_mode =
      match J.find "history_mode" j with
      | None -> Ok History_legacy
      | Some (J.String s) -> thread_history_mode_of_string s
      | Some _ -> Error "session_meta.history_mode: expected string"
    in
    let* history_base =
      match J.find "history_base" j with
      | None | Some J.Null -> Ok None
      | Some (J.Object _ as h) ->
          let hctx = "session_meta.history_base" in
          let* () =
            no_duplicate_fields_r hctx h
              [ "thread_id"; "end_ordinal_exclusive"; "end_byte_offset" ]
          in
          let* thread_id = req_string_field_r hctx h "thread_id" in
          let req_u64 key =
            match J.find key h with
            | None ->
                Error (Printf.sprintf "%s: missing field `%s`" hctx key)
            | Some v -> (
                match J.as_int64 v with
                | Some i when i >= 0L -> Ok i
                | _ ->
                    Error (Printf.sprintf "%s.%s: expected u64" hctx key))
          in
          let* end_ordinal_exclusive = req_u64 "end_ordinal_exclusive" in
          let* end_byte_offset = req_u64 "end_byte_offset" in
          Ok (Some { thread_id; end_ordinal_exclusive; end_byte_offset })
      | Some _ -> Error "session_meta.history_base: expected object"
    in
    let* subagent_history_start_ordinal =
      default_opt_u64_field_r ctx j "subagent_history_start_ordinal"
    in
    let* multi_agent_version =
      match J.find "multi_agent_version" j with
      | None | Some J.Null -> Ok None
      | Some (J.String s) -> (
          match multi_agent_version_of_string s with
          | Some v -> Ok (Some v)
          | None ->
              Error
                ("session_meta.multi_agent_version: unknown variant `" ^ s
               ^ "`"))
      | Some _ -> Error "session_meta.multi_agent_version: expected string"
    in
    let* context_window =
      match J.find "context_window" j with
      | None | Some J.Null -> Ok None
      | Some (J.Object _ as cw) -> (
          let* () =
            no_duplicate_fields_r "session_meta.context_window" cw
              [ "window_id" ]
          in
          match J.find "window_id" cw with
          | None ->
              Error "session_meta.context_window: missing field `window_id`"
          | Some _ -> (
              match P.session_context_window_of_json cw with
              | Some v -> Ok (Some v)
              | None ->
                  Error
                    "session_meta.context_window.window_id: invalid \
                     context window id"))
      | Some _ -> Error "session_meta.context_window: expected object"
    in
    Ok
      { account_scoped; creator_user_id; creator_account_id; session_id; id;
        forked_from_id; attached_thread; forked_from_ordinal_exclusive;
        parent_thread_id; timestamp; cwd; runtime_workspace_roots;
        originator; cli_version; source; thread_source; agent_nickname;
        agent_role; agent_path; model_provider; base_instructions;
        dynamic_tools; selected_capability_roots; memory_mode; history_mode;
        history_base; subagent_history_start_ordinal; multi_agent_version;
        context_window }

(* SessionMetaLine: meta flattened + optional git *)
type session_meta_line = { meta : session_meta; git : git_info option }

let session_meta_line_to_json l =
  J.obj
    (session_meta_fields l.meta
     @ [ ("git", J.opt git_info_to_json l.git) ])

(* serde_json::Value collapse: duplicate object keys keep the
   last spelling, recursively. *)
let rec value_collapse_duplicates = function
  | J.Object fields ->
      let rec keep_last = function
        | [] -> []
        | (k, v) :: rest ->
            if List.exists (fun (k', _) -> k' = k) rest then keep_last rest
            else (k, value_collapse_duplicates v) :: keep_last rest
      in
      J.Object (keep_last fields)
  | J.Array xs -> J.Array (List.map value_collapse_duplicates xs)
  | v -> v

let session_meta_line_of_json j =
  match value_collapse_duplicates j with
  | J.Object fields as value ->
      let* value =
        match J.find "session_id" value with
        | Some _ -> Ok value
        | None -> (
            match J.find "id" value with
            | Some id -> Ok (J.Object (fields @ [ ("session_id", id) ]))
            | None -> Error "session_meta: missing field `id`")
      in
      let* meta = session_meta_of_json value in
      let* git =
        match J.find "git" value with
        | None | Some J.Null -> Ok None
        | Some (J.Object _ as g) -> (
            match git_info_of_json_result g with
            | Ok v -> Ok (Some v)
            | Error e -> Error e)
        | Some _ -> Error "session_meta.git: expected object"
      in
      Ok { meta; git }
  | _ -> Error "session metadata must be an object"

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


(* CyberAccessProgram (turn_input.rs, snake_case) *)
type cyber_access_program =
  | Cyber_standard | Cyber_daybreak_blue | Cyber_daybreak_red

let cyber_access_program_to_string = function
  | Cyber_standard -> "standard"
  | Cyber_daybreak_blue -> "daybreak_blue"
  | Cyber_daybreak_red -> "daybreak_red"

let cyber_access_program_of_string = function
  | "standard" -> Ok Cyber_standard
  | "daybreak_blue" -> Ok Cyber_daybreak_blue
  | "daybreak_red" -> Ok Cyber_daybreak_red
  | s ->
      Error
        ("unknown variant `" ^ s
         ^ "`, expected one of `standard`, `daybreak_blue`, `daybreak_red`")

(* Legacy SandboxPolicy -> PermissionProfile normalization
   (models.rs from_legacy_sandbox_policy_for_cwd +
   permissions.rs FileSystemSandboxPolicy::from_legacy... +
   workspace_write_template; protected metadata subpaths appended
   when no explicit rule, .codex protected even when missing for cwd). *)
let protected_metadata_names = [ ".git"; ".agents"; ".codex"; ".aws" ]

let append_read_only_if_no_explicit entries path =
  let target = Models.Fs_path path in
  if List.exists (fun (e : Models.file_system_sandbox_entry) -> e.entry_path = target) entries
  then entries
  else entries @ [ Models.fs_entry target Models.Access_read ]

let default_read_only_subpaths root ~protect_missing_dot_codex =
  List.filter_map
    (fun name ->
      let path = root ^ "/" ^ name in
      if Sys.file_exists path || (protect_missing_dot_codex && name = ".codex")
      then Some path
      else None)
    protected_metadata_names

let workspace_write_entries ~writable_roots ~exclude_tmpdir_env_var
    ~exclude_slash_tmp =
  let open Models in
  let entries =
    [ fs_entry (Fs_special Special_root) Access_read;
      fs_entry (Fs_special (Special_project_roots { subpath = None })) Access_write ]
    @ (if exclude_slash_tmp then []
       else [ fs_entry (Fs_special Special_slash_tmp) Access_write ])
    @ (if exclude_tmpdir_env_var then []
       else [ fs_entry (Fs_special Special_tmpdir) Access_write ])
    @ List.map (fun p -> fs_entry (Fs_path p) Access_write) writable_roots
  in
  List.fold_left
    (fun entries name ->
      let target =
        Fs_special (Special_project_roots { subpath = Some name })
      in
      if List.exists
           (fun (e : file_system_sandbox_entry) -> e.entry_path = target)
           entries
      then entries
      else entries @ [ fs_entry target Access_read ])
    entries protected_metadata_names

let permission_profile_of_legacy_sandbox_policy ~cwd (policy : Cfg.sandbox_policy) =
  let open Models in
  match policy with
  | Cfg.Danger_full_access -> Permission_disabled
  | Cfg.External_sandbox { network_access } ->
      Permission_external
        { network =
            (match network_access with
             | Cfg.Network_enabled -> Network_enabled
             | Cfg.Network_restricted -> Network_restricted) }
  | Cfg.Read_only { network_access } ->
      Permission_managed
        { file_system =
            Managed_restricted
              { entries = read_only_file_system_entries ();
                glob_scan_max_depth = None };
          network = if network_access then Network_enabled else Network_restricted }
  | Cfg.Workspace_write
      { writable_roots; network_access; exclude_tmpdir_env_var; exclude_slash_tmp } ->
      let entries =
        workspace_write_entries ~writable_roots ~exclude_tmpdir_env_var
          ~exclude_slash_tmp
      in
      (* with_workspace_write_cwd + per-root protected subpaths *)
      let entries =
        List.fold_left append_read_only_if_no_explicit entries
          (default_read_only_subpaths cwd ~protect_missing_dot_codex:true)
      in
      let entries =
        List.fold_left
          (fun entries root ->
            List.fold_left append_read_only_if_no_explicit entries
              (default_read_only_subpaths root ~protect_missing_dot_codex:false))
          entries writable_roots
      in
      Permission_managed
        { file_system =
            Managed_restricted { entries; glob_scan_max_depth = None };
          network = if network_access then Network_enabled else Network_restricted }

(* TurnContextItem (protocol.rs). Legacy sandbox_policy-only records:
   upstream normalizes to a PermissionProfile
   (permission_profile_of_legacy_sandbox_policy above, applied on
   decode when only sandbox_policy is present); the legacy policy is
   also surfaced separately. *)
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
  cyber_access_program : cyber_access_program option;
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
      ("cyber_access_program", J.opt (fun c -> J.String (cyber_access_program_to_string c)) t.cyber_access_program);
      ("effort", J.opt Cfg.reasoning_effort_to_json t.effort);
      ( "summary",
        J.opt (fun s -> J.String (Cfg.reasoning_summary_to_string s)) t.summary );
    ]

(* Round 64 strict serde form (protocol.rs TurnContextItem
   Wire): cwd / approval_policy / model are required and never
   fabricated or downgraded, every Option field rejects a
   wrong-typed or unknown-variant spelling instead of being
   cleared, list elements are never filtered, duplicate known
   fields are errors, and the sibling policy fields are all
   decoded strictly even when a valid permission_profile wins
   (a malformed profile never falls back to legacy sandbox
   grants). The one upstream degradation kept: a split
   file_system_sandbox_policy whose raw shape decodes but
   whose paths fail conversion falls back to a restricted
   empty policy on the legacy path. *)
let turn_context_item_of_json j =
  let ctx = "turn_context" in
  let* () =
    no_duplicate_fields_r ctx j
      [ "turn_id"; "root_turn_id"; "direct_only_tool_namespaces";
        "disabled_plugin_ids"; "cwd"; "approval_policy";
        "approvals_reviewer"; "sandbox_policy"; "permission_profile";
        "active_permission_profile"; "file_system_sandbox_policy"; "model";
        "comp_hash"; "collaboration_mode"; "multi_agent_version";
        "realtime_active"; "cyber_access_program"; "effort"; "summary" ]
  in
  let* turn_id = default_opt_string_field_r ctx j "turn_id" in
  let* root_turn_id = default_opt_string_field_r ctx j "root_turn_id" in
  let* direct_only_tool_namespaces =
    opt_string_list_field_r ctx j "direct_only_tool_namespaces"
  in
  let* disabled_plugin_ids =
    opt_string_list_field_r ctx j "disabled_plugin_ids"
  in
  let* cwd = req_string_field_r ctx j "cwd" in
  let* approval_policy =
    match J.find "approval_policy" j with
    | None -> Error "turn_context: missing field `approval_policy`"
    | Some v -> Cfg.ask_for_approval_of_json v
  in
  let* approvals_reviewer =
    match J.find "approvals_reviewer" j with
    | None | Some J.Null -> Ok None
    | Some v -> (
        match Cfg.approvals_reviewer_of_json v with
        | Ok r -> Ok (Some r)
        | Error e -> Error e)
  in
  let* sandbox_policy =
    match J.find "sandbox_policy" j with
    | None | Some J.Null -> Ok None
    | Some v -> (
        match Cfg.sandbox_policy_of_json v with
        | Ok p -> Ok (Some p)
        | Error e -> Error e)
  in
  let* wire_permission_profile =
    match J.find "permission_profile" j with
    | None | Some J.Null -> Ok None
    | Some v -> (
        match Models.permission_profile_of_json v with
        | Ok p -> Ok (Some p)
        | Error e -> Error e)
  in
  let* active_permission_profile =
    match J.find "active_permission_profile" j with
    | None | Some J.Null -> Ok None
    | Some v -> (
        match Models.active_permission_profile_of_json v with
        | Ok a -> Ok (Some a)
        | Error e -> Error e)
  in
  let raw_path_valid path =
    (* path_uri_from_raw: absolute native path, else PathUri *)
    (String.length path > 0 && path.[0] = '/')
    || (match String.index_opt path ':' with
        | Some i ->
            i > 0
            && String.length path > i + 2
            && String.sub path (i + 1) 2 = "//"
            && path.[i + 3] <> '/'
        | None -> false)
  in
  (* RawFileSystemSandboxPolicy shape (permissions.rs): the
     Wire decode rejects a malformed raw shape outright, but a
     raw-valid policy whose paths fail TryInto conversion is
     the restricted-fallback case below. fs_policy_of_json
     conflates the two, so classify its errors by raw shape. *)
  let raw_fs_policy_shape_ok v =
    let entry_ok e =
      match e with
      | J.Object _ -> (
          match (J.find "path" e, J.opt_string e "access") with
          | Some (J.Object _ as pj), Some access
            when List.mem access [ "read"; "write"; "deny"; "none" ] -> (
              match J.opt_string pj "type" with
              | Some "path" -> J.opt_string pj "path" <> None
              | Some "glob_pattern" -> J.opt_string pj "pattern" <> None
              | Some "special" -> J.find "value" pj <> None
              | _ -> false)
          | _ -> false)
      | _ -> false
    in
    match v with
    | J.Object _ ->
        (match J.opt_string v "kind" with
         | Some ("restricted" | "unrestricted" | "external-sandbox") -> true
         | _ -> false)
        && (match J.find "entries" v with
            | None -> true
            | Some (J.Array xs) -> List.for_all entry_ok xs
            | Some _ -> false)
        && (match J.find "glob_scan_max_depth" v with
            | None | Some J.Null -> true
            | Some d -> (
                match J.as_int64 d with Some n -> n >= 0L | None -> false))
    | _ -> false
  in
  let* split_file_system_policy =
    match J.find "file_system_sandbox_policy" j with
    | None | Some J.Null -> Ok None
    | Some v -> (
        match Models.fs_policy_of_json v with
        | Ok policy ->
            if
              List.for_all
                (fun (e : Models.file_system_sandbox_entry) ->
                  match e.entry_path with
                  | Models.Fs_path path -> raw_path_valid path
                  | Models.Fs_glob_pattern _ | Models.Fs_special _ -> true)
                policy.fs_entries
            then Ok (Some (Ok policy))
            else Ok (Some (Error "malformed split policy"))
        | Error e ->
            if raw_fs_policy_shape_ok v then
              Ok (Some (Error "malformed split policy"))
            else Error e)
  in
  let* model = req_string_field_r ctx j "model" in
  let* comp_hash = default_opt_string_field_r ctx j "comp_hash" in
  let* collaboration_mode =
    match J.find "collaboration_mode" j with
    | None | Some J.Null -> Ok None
    | Some v -> (
        match Cfg.collaboration_mode_of_json v with
        | Ok c -> Ok (Some c)
        | Error e -> Error e)
  in
  let* multi_agent_version =
    match J.find "multi_agent_version" j with
    | None | Some J.Null -> Ok None
    | Some (J.String s) -> (
        match multi_agent_version_of_string s with
        | Some v -> Ok (Some v)
        | None ->
            Error
              ("turn_context.multi_agent_version: unknown variant `" ^ s
             ^ "`"))
    | Some _ -> Error "turn_context.multi_agent_version: expected string"
  in
  let* realtime_active =
    match J.find "realtime_active" j with
    | None | Some J.Null -> Ok None
    | Some (J.Bool b) -> Ok (Some b)
    | Some _ -> Error "turn_context.realtime_active: expected bool"
  in
  let* cyber_access_program =
    match J.find "cyber_access_program" j with
    | None | Some J.Null -> Ok None
    | Some (J.String s) -> (
        match cyber_access_program_of_string s with
        | Ok c -> Ok (Some c)
        | Error e -> Error e)
    | Some _ -> Error "turn_context.cyber_access_program: expected string"
  in
  let* effort =
    match J.find "effort" j with
    | None | Some J.Null -> Ok None
    | Some v -> (
        match Cfg.reasoning_effort_of_json v with
        | Ok e -> Ok (Some e)
        | Error e -> Error e)
  in
  let* summary =
    match J.find "summary" j with
    | None | Some J.Null -> Ok None
    | Some (J.String s) -> (
        match Cfg.reasoning_summary_of_string s with
        | Ok v -> Ok (Some v)
        | Error e -> Error e)
    | Some _ -> Error "turn_context.summary: expected string"
  in
  let* permission_profile =
    match (wire_permission_profile, sandbox_policy) with
    | Some profile, _ -> Ok (Some profile)
    | None, Some legacy -> (
        match split_file_system_policy with
        | None ->
            Ok (Some (permission_profile_of_legacy_sandbox_policy ~cwd legacy))
        | Some split ->
            let file_system =
              match split with
              | Ok policy -> policy
              | Error _ -> Models.fs_policy_restricted []
            in
            let enforcement =
              match legacy with
              | Cfg.Danger_full_access -> Models.Enforce_disabled
              | Cfg.External_sandbox _ -> Models.Enforce_external
              | Cfg.Read_only _ | Cfg.Workspace_write _ ->
                  Models.Enforce_managed
            in
            let network =
              if Cfg.sandbox_policy_has_full_network_access legacy then
                Models.Network_enabled
              else Models.Network_restricted
            in
            Ok
              (Some
                 (Models
                  .permission_profile_from_runtime_permissions_with_enforcement
                    enforcement file_system network)))
    | None, None -> Error "turn_context: missing field `permission_profile`"
  in
  Ok
    { turn_id; root_turn_id; direct_only_tool_namespaces;
      disabled_plugin_ids; cwd; approval_policy; approvals_reviewer;
      permission_profile; legacy_sandbox_policy = None;
      active_permission_profile; model; comp_hash; collaboration_mode;
      multi_agent_version; realtime_active; cyber_access_program; effort;
      summary }

(* InterAgentCommunication (protocol.rs) *)
type inter_agent_communication = {
  id : string option;
  author : string; (* AgentPath *)
  recipient : string;
  other_recipients : string list;
  content : string;
  encrypted_content : string option;
  passthrough : Models.internal_chat_message_metadata_passthrough option;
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
      ("internal_chat_message_metadata_passthrough", J.opt Models.passthrough_to_json c.passthrough);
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
         | Some (J.Object _ as v) -> Some (Models.passthrough_of_json v)
         | _ -> None);
      trigger_turn = J.bool_or j "trigger_turn" false;
    }

(* InterAgentCommunication constructors + conversions (protocol.rs).
   to_response_input_item clears id/passthrough and JSON-serializes
   the communication into an assistant commentary OutputText;
   to_model_input_item renders an AgentMessage envelope (NEW_TASK
   when trigger_turn, else MESSAGE; encrypted payloads get the
   Message Type / Task name / Sender header plus the encrypted
   part, plaintext is the bare content). *)
let inter_agent_communication_new ~author ~recipient ~other_recipients
    ~content ~trigger_turn =
  { id = None;
    author;
    recipient;
    other_recipients;
    content;
    encrypted_content = None;
    passthrough = None;
    trigger_turn }

let inter_agent_communication_new_encrypted ~author ~recipient
    ~other_recipients ~encrypted_content ~trigger_turn =
  { id = None;
    author;
    recipient;
    other_recipients;
    content = "";
    encrypted_content = Some encrypted_content;
    passthrough = None;
    trigger_turn }

let inter_agent_communication_set_turn_id_if_missing c turn_id =
  { c with
    passthrough =
      Models.passthrough_set_turn_id_if_missing c.passthrough turn_id }

let inter_agent_communication_to_response_input_item c =
  let stripped = { c with id = None; passthrough = None } in
  ( "assistant",
    [ Models.Output_text
        { text = J.to_string (inter_agent_communication_to_json stripped);
          annotations = None;
          logprobs = None } ],
    Some Models.Phase_commentary )

let inter_agent_communication_render_model_input_item c message_type =
  let content =
    match c.encrypted_content with
    | Some encrypted_content ->
        [ Models.Agent_input_text
            { text =
                Printf.sprintf
                  "Message Type: %s\nTask name: %s\nSender: %s\nPayload:\n"
                  message_type c.recipient c.author };
          Models.Agent_encrypted_content { encrypted_content } ]
    | None -> [ Models.Agent_input_text { text = c.content } ]
  in
  Models.Agent_message
    { id = c.id;
      author = c.author;
      recipient = c.recipient;
      content;
      passthrough = c.passthrough }

let inter_agent_communication_to_model_input_item_as_message c =
  inter_agent_communication_render_model_input_item c "MESSAGE"

let inter_agent_communication_to_model_input_item c =
  if c.trigger_turn then
    inter_agent_communication_render_model_input_item c "NEW_TASK"
  else inter_agent_communication_to_model_input_item_as_message c

(* ---------- Event / EventMsg (protocol.rs, tag="type", snake_case;
   TurnStarted wire "task_started" alias "turn_started",
   TurnComplete wire "task_complete" alias "turn_complete") ---------- *)
type error_event = {
  message : string;
  codex_error_info : P.codex_error_info option;
  (* misalignment: serde(skip) upstream, live only, never rollout *)
  misalignment : P.misalignment_error_details option;
}

let error_event_to_json e =
  J.obj
    [
      ("message", J.some (J.String e.message));
      ( "codex_error_info",
        J.some (opt_or_null P.codex_error_info_to_json e.codex_error_info) );
    ]

let error_event_of_json j =
  {
    message = Option.value (J.opt_string j "message") ~default:"";
    codex_error_info = P.opt_map P.codex_error_info_of_json j "codex_error_info";
    misalignment = None;
  }

(* ErrorEvent::affects_turn_status *)
let error_event_affects_turn_status e =
  match e.codex_error_info with
  | None -> true
  | Some info -> P.codex_error_info_affects_turn_status info


(* TurnAttribution (turn_input.rs) *)
type turn_attribution = {
  attribution_turn_id : string;
  attribution_client_turn_id : string option;
  turn_trigger : string option;
  parent_turn_id : string option;
  initiating_agent_path : string option;
  attribution_root_turn_id : string option;
}

let turn_attribution_to_json a =
  J.obj
    [ ("turn_id", J.some (J.String a.attribution_turn_id));
      ("client_turn_id", J.opt (fun s -> J.String s) a.attribution_client_turn_id);
      ("turn_trigger",
       J.some (opt_or_null (fun s -> J.String s) a.turn_trigger));
      ("parent_turn_id",
       J.some (opt_or_null (fun s -> J.String s) a.parent_turn_id));
      ("initiating_agent_path",
       J.some (opt_or_null (fun s -> J.String s) a.initiating_agent_path));
      ("root_turn_id",
       J.some (opt_or_null (fun s -> J.String s) a.attribution_root_turn_id)) ]

let turn_attribution_of_json j =
  { attribution_turn_id = Option.value (J.opt_string j "turn_id") ~default:"";
    attribution_client_turn_id = J.opt_string j "client_turn_id";
    turn_trigger = J.opt_string j "turn_trigger";
    parent_turn_id = J.opt_string j "parent_turn_id";
    initiating_agent_path = J.opt_string j "initiating_agent_path";
    attribution_root_turn_id = J.opt_string j "root_turn_id" }

type turn_started_event = {
  turn_id : string;
  client_turn_id : string option;
  root_turn_id : string option;
  trace_id : string option;
  started_at : int64 option;
  model_context_window : int64 option;
  collaboration_mode_kind : Cfg.mode_kind;
  turn_attribution : turn_attribution option;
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
  moderation : Items.targeted_answer_moderation option;
  message : string;
  phase : Models.message_phase option;
  memory_citation : P.memory_citation option;
  delivery : Items.agent_message_delivery option;
  questions : Items.async_user_input_question list option;
  file_environment : Items.message_file_environment option;
  extra : (string * J.t) list;
}

let agent_message_event_default =
  {
    moderation = None;
    message = "";
    phase = None;
    memory_citation = None;
    delivery = None;
    questions = None;
    file_environment = None;
    extra = [];
  }

type user_message_event = {
  client_id : string option;
  message : string;
  images : string list option;
  image_details : Models.image_detail option list;
  file_ids : string list option;
  file_id_details : Models.image_detail option list;
  image_order : P.user_message_image_kind list;
  local_images : string list;
  local_image_details : Models.image_detail option list;
  audio : string list option;
  audio_references : Models.audio_reference list option;
  audio_order : P.user_message_audio_kind list;
  local_audio : string list;
  text_elements : Models.text_element list;
  extra : (string * J.t) list;
}

let user_message_event_default =
  {
    client_id = None;
    message = "";
    images = None;
    image_details = [];
    file_ids = None;
    file_id_details = [];
    image_order = [];
    local_images = [];
    local_image_details = [];
    audio = None;
    audio_references = None;
    audio_order = [];
    local_audio = [];
    text_elements = [];
    extra = [];
  }

(* UserMessageEvent::has_complete_image_order / has_complete_audio_order *)
let user_message_has_complete_image_order e =
  if e.image_order = [] then false
  else
    let inline_count =
      List.length
        (List.filter (fun k -> k = P.User_image_inline) e.image_order)
    in
    let file_count =
      List.length (List.filter (fun k -> k = P.User_image_file) e.image_order)
    in
    inline_count = (match e.images with Some xs -> List.length xs | None -> 0)
    && file_count = (match e.file_ids with Some xs -> List.length xs | None -> 0)

let user_message_has_complete_audio_order e =
  if e.audio_order = [] then false
  else
    let inline_count =
      List.length
        (List.filter (fun k -> k = P.User_audio_inline) e.audio_order)
    in
    let file_count =
      List.length (List.filter (fun k -> k = P.User_audio_file) e.audio_order)
    in
    inline_count = (match e.audio with Some xs -> List.length xs | None -> 0)
    && file_count
       = (match e.audio_references with Some xs -> List.length xs | None -> 0)
    && (match e.audio_references with
        | None -> true
        | Some refs ->
            List.for_all
              (function Models.Audio_file _ -> true | Models.Audio_inline _ -> false)
              refs)

(* protocol.rs user_message_preview *)
let user_message_preview e =
  let message = Items.strip_user_message_prefix e.message in
  if message <> "" then Some message
  else if
    (match e.images with Some (_ :: _) -> true | _ -> false)
    || (match e.file_ids with Some (_ :: _) -> true | _ -> false)
    || e.local_images <> []
  then Some "[Image]"
  else if
    (match e.audio with Some (_ :: _) -> true | _ -> false)
    || (match e.audio_references with Some (_ :: _) -> true | _ -> false)
    || e.local_audio <> []
  then Some "[Audio]"
  else None

type session_configured_event = {
  session_id : Ids.Session_id.t;
  thread_id : Ids.Thread_id.t;
  forked_from_id : Ids.Thread_id.t option;
  parent_thread_id : Ids.Thread_id.t option;
  thread_source : thread_source option;
  thread_name : string option;
  model : string;
  model_provider_id : string;
  service_tier : string option;
  approval_policy : Cfg.ask_for_approval;
  approvals_reviewer : Cfg.approvals_reviewer;
  permission_profile : Models.permission_profile;
  active_permission_profile : Models.active_permission_profile option;
  cwd : string;
  reasoning_effort : Cfg.reasoning_effort option;
  network_proxy : P.session_network_proxy_runtime option;
  rollout_path : string option;
  extra : (string * J.t) list;
}

let extra_fields j known =
  match j with
  | J.Object fields ->
      List.filter (fun (k, _) -> k <> "type" && not (List.mem k known)) fields
  | _ -> []

(* ---- Depth: remaining EventMsg payloads typed (protocol.rs EventMsg,
   88 variants; payload structs in protocol.rs / approvals.rs /
   request_permissions.rs / request_user_input.rs / dynamic_tools.rs).
   Round 3: nested structs/enums typed via Codex_event_payloads /
   Codex_items; remaining J.t fields are upstream Value fields only
   (TurnModerationMetadata.metadata, dynamic-tool arguments,
   web-search results). Unknown fields preserved in [extra] for
   lossless rollout replay. serde(skip) fields (reply_id,
   model_context, content_format) are in-process only and never
   serialized, matching upstream. *)
(* AuthRecoveryEvent (protocol/src/protocol.rs) *)
type auth_recovery_event = {
  provider : string;
  message : string;
  extra : (string * J.t) list;
}
let auth_recovery_event_fields (e : auth_recovery_event) =
  [
    ("provider", J.some (J.String e.provider));
    ("message", J.some (J.String e.message));
  ] @ List.map (fun (k, v) -> (k, J.some v)) e.extra
let auth_recovery_event_of_json j : auth_recovery_event =
  {
    provider = (match (Option.value (J.find "provider" j) ~default:J.Null) with J.String s -> s | _ -> "");
    message = (match (Option.value (J.find "message" j) ~default:J.Null) with J.String s -> s | _ -> "");
    extra = extra_fields j [ "provider"; "message" ];
  }

(* RealtimeConversationStartedEvent (protocol/src/protocol.rs) *)
type realtime_conversation_started_event = {
  realtime_session_id : string option;
  version : P.realtime_conversation_version;
  extra : (string * J.t) list;
}
let realtime_conversation_started_event_fields (e : realtime_conversation_started_event) =
  [
    ("realtime_session_id", J.opt (fun v -> J.String v) e.realtime_session_id);
    ("version", J.some (J.String (P.realtime_conversation_version_to_string e.version)));
  ] @ List.map (fun (k, v) -> (k, J.some v)) e.extra
let realtime_conversation_started_event_of_json j : realtime_conversation_started_event =
  {
    realtime_session_id = (match J.find "realtime_session_id" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    version = enum_or P.realtime_conversation_version_of_string j "version" P.Realtime_v2;
    extra = extra_fields j [ "realtime_session_id"; "version" ];
  }

(* RealtimeConversationRealtimeEvent (protocol/src/protocol.rs) *)
type realtime_conversation_realtime_event = {
  payload : P.realtime_event;
  extra : (string * J.t) list;
}
let realtime_conversation_realtime_event_fields (e : realtime_conversation_realtime_event) =
  [
    ("payload", J.some (P.realtime_event_to_json e.payload));
  ] @ List.map (fun (k, v) -> (k, J.some v)) e.extra
let realtime_conversation_realtime_event_of_json j : realtime_conversation_realtime_event =
  {
    payload = typed_or P.realtime_event_of_json j "payload" (P.Rt_error "");
    extra = extra_fields j [ "payload" ];
  }

(* RealtimeConversationClosedEvent (protocol/src/protocol.rs) *)
type realtime_conversation_closed_event = {
  reason : string option;
  extra : (string * J.t) list;
}
let realtime_conversation_closed_event_fields (e : realtime_conversation_closed_event) =
  [
    ("reason", J.opt (fun v -> J.String v) e.reason);
  ] @ List.map (fun (k, v) -> (k, J.some v)) e.extra
let realtime_conversation_closed_event_of_json j : realtime_conversation_closed_event =
  {
    reason = (match J.find "reason" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    extra = extra_fields j [ "reason" ];
  }

(* RealtimeConversationSdpEvent (protocol/src/protocol.rs) *)
type realtime_conversation_sdp_event = {
  sdp : string;
  extra : (string * J.t) list;
}
let realtime_conversation_sdp_event_fields (e : realtime_conversation_sdp_event) =
  [
    ("sdp", J.some (J.String e.sdp));
  ] @ List.map (fun (k, v) -> (k, J.some v)) e.extra
let realtime_conversation_sdp_event_of_json j : realtime_conversation_sdp_event =
  {
    sdp = (match (Option.value (J.find "sdp" j) ~default:J.Null) with J.String s -> s | _ -> "");
    extra = extra_fields j [ "sdp" ];
  }

(* ModelRerouteEvent (protocol/src/protocol.rs) *)
type model_reroute_event = {
  from_model : string;
  to_model : string;
  reason : P.model_reroute_reason;
  extra : (string * J.t) list;
}
let model_reroute_event_fields (e : model_reroute_event) =
  [
    ("from_model", J.some (J.String e.from_model));
    ("to_model", J.some (J.String e.to_model));
    ("reason", J.some (J.String (P.model_reroute_reason_to_string e.reason)));
  ] @ List.map (fun (k, v) -> (k, J.some v)) e.extra
let model_reroute_event_of_json j : model_reroute_event =
  {
    from_model = (match (Option.value (J.find "from_model" j) ~default:J.Null) with J.String s -> s | _ -> "");
    to_model = (match (Option.value (J.find "to_model" j) ~default:J.Null) with J.String s -> s | _ -> "");
    reason = enum_or P.model_reroute_reason_of_string j "reason" P.Reroute_high_risk_cyber_activity;
    extra = extra_fields j [ "from_model"; "to_model"; "reason" ];
  }

(* ModelVerificationEvent (protocol/src/protocol.rs) *)
type model_verification_event = {
  verifications : P.model_verification list;
  extra : (string * J.t) list;
}
let model_verification_event_fields (e : model_verification_event) =
  [
    ("verifications", J.some (J.Array (List.map (fun v -> J.String (P.model_verification_to_string v)) e.verifications)));
  ] @ List.map (fun (k, v) -> (k, J.some v)) e.extra
let model_verification_event_of_json j : model_verification_event =
  {
    verifications = List.filter_map (fun v -> Option.bind (J.as_string v) P.model_verification_of_string) (J.array_or j "verifications");
    extra = extra_fields j [ "verifications" ];
  }

(* TurnModerationMetadataEvent (protocol/src/protocol.rs) *)
type turn_moderation_metadata_event = {
  metadata : J.t;
  extra : (string * J.t) list;
}
let turn_moderation_metadata_event_fields (e : turn_moderation_metadata_event) =
  [
    ("metadata", J.some (e.metadata));
  ] @ List.map (fun (k, v) -> (k, J.some v)) e.extra
let turn_moderation_metadata_event_of_json j : turn_moderation_metadata_event =
  {
    metadata = (Option.value (J.find "metadata" j) ~default:J.Null);
    extra = extra_fields j [ "metadata" ];
  }

(* SafetyBufferingEvent (protocol/src/protocol.rs) *)
type safety_buffering_event = {
  model : string;
  use_cases : string list;
  reasons : string list;
  show_buffering_ui : bool;
  faster_model : string option;
  extra : (string * J.t) list;
}
let safety_buffering_event_fields (e : safety_buffering_event) =
  [
    ("model", J.some (J.String e.model));
    ("use_cases", J.some (J.Array (List.map (fun v -> J.String v) e.use_cases)));
    ("reasons", J.some (J.Array (List.map (fun v -> J.String v) e.reasons)));
    ("show_buffering_ui", J.some (J.Bool e.show_buffering_ui));
    ("faster_model", J.opt (fun v -> J.String v) e.faster_model);
  ] @ List.map (fun (k, v) -> (k, J.some v)) e.extra
let safety_buffering_event_of_json j : safety_buffering_event =
  {
    model = (match (Option.value (J.find "model" j) ~default:J.Null) with J.String s -> s | _ -> "");
    use_cases = List.map (fun v -> (match v with J.String s -> s | _ -> "")) (J.array_or j "use_cases");
    reasons = List.map (fun v -> (match v with J.String s -> s | _ -> "")) (J.array_or j "reasons");
    show_buffering_ui = (match (Option.value (J.find "show_buffering_ui" j) ~default:J.Null) with J.Bool b -> b | _ -> false);
    faster_model = (match J.find "faster_model" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    extra = extra_fields j [ "model"; "use_cases"; "reasons"; "show_buffering_ui"; "faster_model" ];
  }

(* Round 58 strict serde forms for the realtime / auth /
   model auxiliary events: required identity, enum, list
   and bool fields are never fabricated, dropped or
   defaulted; Option fields are missing-as-None with wrong
   types as errors; moderation metadata is a required
   opaque Value (null is a real value, absence is not);
   duplicate known fields are errors. Total decoders above
   stay for other callers. *)
let auth_recovery_event_of_json_result j =
  let ctx = "AuthRecoveryEvent" in
  let* () =
    no_duplicate_fields_r ctx j [ "type"; "provider"; "message" ]
  in
  let* provider = req_string_field_r ctx j "provider" in
  let* message = req_string_field_r ctx j "message" in
  Ok { provider; message; extra = extra_fields j [ "provider"; "message" ] }

let realtime_conversation_started_event_of_json_result j =
  let ctx = "RealtimeConversationStartedEvent" in
  let* () =
    no_duplicate_fields_r ctx j [ "type"; "realtime_session_id"; "version" ]
  in
  let* realtime_session_id =
    default_opt_string_field_r ctx j "realtime_session_id"
  in
  let* version =
    req_enum_field_r ctx j "version" P.realtime_conversation_version_of_string
  in
  Ok
    { realtime_session_id; version;
      extra = extra_fields j [ "realtime_session_id"; "version" ] }

let realtime_conversation_realtime_event_of_json_result j =
  let ctx = "RealtimeConversationRealtimeEvent" in
  let* () = no_duplicate_fields_r ctx j [ "type"; "payload" ] in
  let* payload =
    req_typed_field_r ctx j "payload" P.realtime_event_of_json
  in
  Ok { payload; extra = extra_fields j [ "payload" ] }

let realtime_conversation_closed_event_of_json_result j =
  let ctx = "RealtimeConversationClosedEvent" in
  let* () = no_duplicate_fields_r ctx j [ "type"; "reason" ] in
  let* reason = default_opt_string_field_r ctx j "reason" in
  Ok { reason; extra = extra_fields j [ "reason" ] }

let realtime_conversation_sdp_event_of_json_result j =
  let ctx = "RealtimeConversationSdpEvent" in
  let* () = no_duplicate_fields_r ctx j [ "type"; "sdp" ] in
  let* sdp = req_string_field_r ctx j "sdp" in
  Ok { sdp; extra = extra_fields j [ "sdp" ] }

let model_reroute_event_of_json_result j =
  let ctx = "ModelRerouteEvent" in
  let* () =
    no_duplicate_fields_r ctx j
      [ "type"; "from_model"; "to_model"; "reason" ]
  in
  let* from_model = req_string_field_r ctx j "from_model" in
  let* to_model = req_string_field_r ctx j "to_model" in
  let* reason =
    req_enum_field_r ctx j "reason" P.model_reroute_reason_of_string
  in
  Ok
    { from_model; to_model; reason;
      extra = extra_fields j [ "from_model"; "to_model"; "reason" ] }

let model_verification_event_of_json_result j =
  let ctx = "ModelVerificationEvent" in
  let* () = no_duplicate_fields_r ctx j [ "type"; "verifications" ] in
  let* verifications_json = req_string_list_field_r ctx j "verifications" in
  let* verifications =
    let rec go acc = function
      | [] -> Ok (List.rev acc)
      | J.String s :: rest -> (
          match P.model_verification_of_string s with
          | Some x -> go (x :: acc) rest
          | None ->
              Error
                (Printf.sprintf "%s.verifications: unknown variant `%s`" ctx
                   s))
      | _ :: _ ->
          Error (Printf.sprintf "%s.verifications: expected string" ctx)
    in
    go [] verifications_json
  in
  Ok { verifications; extra = extra_fields j [ "verifications" ] }

let turn_moderation_metadata_event_of_json_result j =
  let ctx = "TurnModerationMetadataEvent" in
  let* () = no_duplicate_fields_r ctx j [ "type"; "metadata" ] in
  let* metadata = req_typed_field_r ctx j "metadata" (fun v -> Ok v) in
  Ok { metadata; extra = extra_fields j [ "metadata" ] }

let safety_buffering_event_of_json_result j =
  let ctx = "SafetyBufferingEvent" in
  let* () =
    no_duplicate_fields_r ctx j
      [ "type"; "model"; "use_cases"; "reasons"; "show_buffering_ui";
        "faster_model" ]
  in
  let* model = req_string_field_r ctx j "model" in
  let* use_cases_json = req_string_list_field_r ctx j "use_cases" in
  let* reasons_json = req_string_list_field_r ctx j "reasons" in
  let strings_of xs =
    List.filter_map (function J.String s -> Some s | _ -> None) xs
  in
  let* show_buffering_ui = req_bool_field_r ctx j "show_buffering_ui" in
  let* faster_model = default_opt_string_field_r ctx j "faster_model" in
  Ok
    { model; use_cases = strings_of use_cases_json;
      reasons = strings_of reasons_json; show_buffering_ui; faster_model;
      extra =
        extra_fields j
          [ "model"; "use_cases"; "reasons"; "show_buffering_ui";
            "faster_model" ] }

(* ThreadSettingsAppliedEvent (protocol/src/protocol.rs) *)
type thread_settings_applied_event = {
  thread_id : string option;
  thread_settings : P.thread_settings_snapshot;
  extra : (string * J.t) list;
}
let thread_settings_applied_event_fields (e : thread_settings_applied_event) =
  [
    ("thread_id", J.opt (fun v -> J.String v) e.thread_id);
    ("thread_settings", J.some (P.thread_settings_snapshot_to_json e.thread_settings));
  ] @ List.map (fun (k, v) -> (k, J.some v)) e.extra
let thread_settings_applied_event_of_json j : thread_settings_applied_event =
  {
    thread_id = (match J.find "thread_id" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    thread_settings = typed_or P.thread_settings_snapshot_of_json j "thread_settings" (typed_or P.thread_settings_snapshot_of_json (J.Object []) "x" (match P.thread_settings_snapshot_of_json (J.Object []) with Ok s -> s | Error _ -> assert false));
    extra = extra_fields j [ "thread_id"; "thread_settings" ];
  }

(* EnvironmentConnectionEvent (protocol/src/protocol.rs) *)
type environment_connection_event = {
  environment_id : string;
  extra : (string * J.t) list;
}
let environment_connection_event_fields (e : environment_connection_event) =
  [
    ("environment_id", J.some (J.String e.environment_id));
  ] @ List.map (fun (k, v) -> (k, J.some v)) e.extra
let environment_connection_event_of_json j : environment_connection_event =
  {
    environment_id = (match (Option.value (J.find "environment_id" j) ~default:J.Null) with J.String s -> s | _ -> "");
    extra = extra_fields j [ "environment_id" ];
  }

(* ThreadGoalUpdatedEvent (protocol/src/protocol.rs) *)
type thread_goal_updated_event = {
  thread_id : string;
  turn_id : string option;
  goal : P.thread_goal;
  extra : (string * J.t) list;
}
let thread_goal_updated_event_fields (e : thread_goal_updated_event) =
  [
    ("threadId", J.some (J.String e.thread_id));
    ("turnId", J.opt (fun v -> J.String v) e.turn_id);
    ("goal", J.some (P.thread_goal_to_json e.goal));
  ] @ List.map (fun (k, v) -> (k, J.some v)) e.extra
let thread_goal_updated_event_of_json j : thread_goal_updated_event =
  {
    thread_id = (match (Option.value (J.find "threadId" j) ~default:J.Null) with J.String s -> s | _ -> "");
    turn_id = (match J.find "turnId" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    goal = typed_or P.thread_goal_of_json j "goal" { P.goal_thread_id = ""; goal_objective = ""; goal_status = P.Goal_active; goal_token_budget = None; goal_tokens_used = 0L; goal_time_used_seconds = 0L; goal_created_at = 0L; goal_updated_at = 0L };
    extra = extra_fields j [ "threadId"; "turnId"; "goal" ];
  }

(* ThreadQueueChangedEvent (protocol/src/protocol.rs) *)
type thread_queue_changed_event = {
  thread_id : string;
  extra : (string * J.t) list;
}
let thread_queue_changed_event_fields (e : thread_queue_changed_event) =
  [
    ("threadId", J.some (J.String e.thread_id));
  ] @ List.map (fun (k, v) -> (k, J.some v)) e.extra
let thread_queue_changed_event_of_json j : thread_queue_changed_event =
  {
    thread_id = (match (Option.value (J.find "threadId" j) ~default:J.Null) with J.String s -> s | _ -> "");
    extra = extra_fields j [ "threadId" ];
  }

(* McpStartupUpdateEvent (protocol/src/protocol.rs) *)
type mcp_startup_update_event = {
  server : string;
  environment_id : string option;
  status : P.mcp_startup_status;
  duration_ms : int64 option;
  extra : (string * J.t) list;
}
let mcp_startup_update_event_fields (e : mcp_startup_update_event) =
  [
    ("server", J.some (J.String e.server));
    ("environment_id", J.opt (fun v -> J.String v) e.environment_id);
    ("status", J.some (P.mcp_startup_status_to_json e.status));
    ("duration_ms", J.opt (fun v -> J.int64 v) e.duration_ms);
  ] @ List.map (fun (k, v) -> (k, J.some v)) e.extra
let mcp_startup_update_event_of_json j : mcp_startup_update_event =
  {
    server = (match (Option.value (J.find "server" j) ~default:J.Null) with J.String s -> s | _ -> "");
    environment_id = (match J.find "environment_id" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    status = typed_or P.mcp_startup_status_of_json j "status" P.Mcp_startup_starting;
    duration_ms = (match J.find "duration_ms" j with None | Some J.Null -> None | Some v -> Some ((match J.as_int64 v with Some i -> i | None -> 0L)));
    extra = extra_fields j [ "server"; "environment_id"; "status"; "duration_ms" ];
  }

(* McpStartupCompleteEvent (protocol/src/protocol.rs) *)
type mcp_startup_complete_event = {
  ready : string list;
  failed : P.mcp_startup_failure list;
  cancelled : string list;
  extra : (string * J.t) list;
}
let mcp_startup_complete_event_fields (e : mcp_startup_complete_event) =
  [
    ("ready", J.some (J.Array (List.map (fun v -> J.String v) e.ready)));
    ("failed", J.some (J.Array (List.map P.mcp_startup_failure_to_json e.failed)));
    ("cancelled", J.some (J.Array (List.map (fun v -> J.String v) e.cancelled)));
  ] @ List.map (fun (k, v) -> (k, J.some v)) e.extra
let mcp_startup_complete_event_of_json j : mcp_startup_complete_event =
  {
    ready = List.map (fun v -> (match v with J.String s -> s | _ -> "")) (J.array_or j "ready");
    failed = P.list_map P.mcp_startup_failure_of_json j "failed";
    cancelled = List.map (fun v -> (match v with J.String s -> s | _ -> "")) (J.array_or j "cancelled");
    extra = extra_fields j [ "ready"; "failed"; "cancelled" ];
  }

(* McpToolCallBeginEvent (protocol/src/protocol.rs) *)
type mcp_tool_call_begin_event = {
  call_id : string;
  turn_id : string;
  invocation : P.mcp_invocation;
  connector_id : string option;
  mcp_app_resource_uri : string option;
  mcp_app_ui : P.mcp_app_ui option;
  link_id : string option;
  app_name : string option;
  action_name : string option;
  plugin_id : string option;
  read_only_hint : bool option;
  extra : (string * J.t) list;
}
let mcp_tool_call_begin_event_fields (e : mcp_tool_call_begin_event) =
  [
    ("call_id", J.some (J.String e.call_id));
    ("turn_id", J.some (J.String e.turn_id));
    ("invocation", J.some (P.mcp_invocation_to_json e.invocation));
    ("connector_id", J.opt (fun v -> J.String v) e.connector_id);
    ("mcp_app_resource_uri", J.opt (fun v -> J.String v) e.mcp_app_resource_uri);
    ("mcp_app_ui", J.opt P.mcp_app_ui_to_json e.mcp_app_ui);
    ("link_id", J.opt (fun v -> J.String v) e.link_id);
    ("app_name", J.opt (fun v -> J.String v) e.app_name);
    ("action_name", J.opt (fun v -> J.String v) e.action_name);
    ("plugin_id", J.opt (fun v -> J.String v) e.plugin_id);
    ("read_only_hint", J.opt (fun v -> J.Bool v) e.read_only_hint);
  ] @ List.map (fun (k, v) -> (k, J.some v)) e.extra
let mcp_tool_call_begin_event_of_json j : mcp_tool_call_begin_event =
  {
    call_id = (match (Option.value (J.find "call_id" j) ~default:J.Null) with J.String s -> s | _ -> "");
    turn_id = (match (Option.value (J.find "turn_id" j) ~default:J.Null) with J.String s -> s | _ -> "");
    invocation = typed_or P.mcp_invocation_of_json j "invocation" { P.mi_server = ""; mi_environment_id = None; mi_tool = ""; mi_arguments = None };
    connector_id = (match J.find "connector_id" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    mcp_app_resource_uri = (match J.find "mcp_app_resource_uri" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    mcp_app_ui = P.opt_map P.mcp_app_ui_of_json j "mcp_app_ui";
    link_id = (match J.find "link_id" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    app_name = (match J.find "app_name" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    action_name = (match J.find "action_name" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    plugin_id = (match J.find "plugin_id" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    read_only_hint = (match J.find "read_only_hint" j with None | Some J.Null -> None | Some v -> Some ((match v with J.Bool b -> b | _ -> false)));
    extra = extra_fields j [ "call_id"; "turn_id"; "invocation"; "connector_id"; "mcp_app_resource_uri"; "mcp_app_ui"; "link_id"; "app_name"; "action_name"; "plugin_id"; "read_only_hint" ];
  }

(* McpToolCallProgressEvent (protocol/src/protocol.rs) *)
type mcp_tool_call_progress_event = {
  call_id : string;
  turn_id : string;
  message : string;
  extra : (string * J.t) list;
}
let mcp_tool_call_progress_event_fields (e : mcp_tool_call_progress_event) =
  [
    ("call_id", J.some (J.String e.call_id));
    ("turn_id", J.some (J.String e.turn_id));
    ("message", J.some (J.String e.message));
  ] @ List.map (fun (k, v) -> (k, J.some v)) e.extra
let mcp_tool_call_progress_event_of_json j : mcp_tool_call_progress_event =
  {
    call_id = (match (Option.value (J.find "call_id" j) ~default:J.Null) with J.String s -> s | _ -> "");
    turn_id = (match (Option.value (J.find "turn_id" j) ~default:J.Null) with J.String s -> s | _ -> "");
    message = (match (Option.value (J.find "message" j) ~default:J.Null) with J.String s -> s | _ -> "");
    extra = extra_fields j [ "call_id"; "turn_id"; "message" ];
  }

(* McpToolCallEndEvent (protocol/src/protocol.rs) *)
type mcp_tool_call_end_event = {
  call_id : string;
  turn_id : string;
  invocation : P.mcp_invocation;
  connector_id : string option;
  mcp_app_resource_uri : string option;
  mcp_app_ui : P.mcp_app_ui option;
  link_id : string option;
  app_name : string option;
  action_name : string option;
  plugin_id : string option;
  read_only_hint : bool option;
  duration : P.duration;
  result : P.mcp_tool_call_result;
  extra : (string * J.t) list;
}
let mcp_tool_call_end_event_fields (e : mcp_tool_call_end_event) =
  [
    ("call_id", J.some (J.String e.call_id));
    ("turn_id", J.some (J.String e.turn_id));
    ("invocation", J.some (P.mcp_invocation_to_json e.invocation));
    ("connector_id", J.opt (fun v -> J.String v) e.connector_id);
    ("mcp_app_resource_uri", J.opt (fun v -> J.String v) e.mcp_app_resource_uri);
    ("mcp_app_ui", J.opt P.mcp_app_ui_to_json e.mcp_app_ui);
    ("link_id", J.opt (fun v -> J.String v) e.link_id);
    ("app_name", J.opt (fun v -> J.String v) e.app_name);
    ("action_name", J.opt (fun v -> J.String v) e.action_name);
    ("plugin_id", J.opt (fun v -> J.String v) e.plugin_id);
    ("read_only_hint", J.opt (fun v -> J.Bool v) e.read_only_hint);
    ("duration", J.some (P.duration_to_json e.duration));
    ("result", J.some (P.mcp_tool_call_result_to_json e.result));
  ] @ List.map (fun (k, v) -> (k, J.some v)) e.extra
let mcp_tool_call_end_event_of_json j : mcp_tool_call_end_event =
  {
    call_id = (match (Option.value (J.find "call_id" j) ~default:J.Null) with J.String s -> s | _ -> "");
    turn_id = (match (Option.value (J.find "turn_id" j) ~default:J.Null) with J.String s -> s | _ -> "");
    invocation = typed_or P.mcp_invocation_of_json j "invocation" { P.mi_server = ""; mi_environment_id = None; mi_tool = ""; mi_arguments = None };
    connector_id = (match J.find "connector_id" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    mcp_app_resource_uri = (match J.find "mcp_app_resource_uri" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    mcp_app_ui = P.opt_map P.mcp_app_ui_of_json j "mcp_app_ui";
    link_id = (match J.find "link_id" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    app_name = (match J.find "app_name" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    action_name = (match J.find "action_name" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    plugin_id = (match J.find "plugin_id" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    read_only_hint = (match J.find "read_only_hint" j with None | Some J.Null -> None | Some v -> Some ((match v with J.Bool b -> b | _ -> false)));
    duration = typed_or P.duration_of_json j "duration" P.duration_zero;
    result = typed_or P.mcp_tool_call_result_of_json j "result" (P.Mcp_result_err "");
    extra = extra_fields j [ "call_id"; "turn_id"; "invocation"; "connector_id"; "mcp_app_resource_uri"; "mcp_app_ui"; "link_id"; "app_name"; "action_name"; "plugin_id"; "read_only_hint"; "duration"; "result" ];
  }

(* WebSearchBeginEvent (protocol/src/protocol.rs) *)
type web_search_begin_event = {
  call_id : string;
  extra : (string * J.t) list;
}
let web_search_begin_event_fields (e : web_search_begin_event) =
  [
    ("call_id", J.some (J.String e.call_id));
  ] @ List.map (fun (k, v) -> (k, J.some v)) e.extra
let web_search_begin_event_of_json j : web_search_begin_event =
  {
    call_id = (match (Option.value (J.find "call_id" j) ~default:J.Null) with J.String s -> s | _ -> "");
    extra = extra_fields j [ "call_id" ];
  }

(* WebSearchEndEvent (protocol/src/protocol.rs) *)
type web_search_end_event = {
  call_id : string;
  query : string;
  action : Models.web_search_action;
  results : J.t list option;
  extra : (string * J.t) list;
}
let web_search_end_event_fields (e : web_search_end_event) =
  [
    ("call_id", J.some (J.String e.call_id));
    ("query", J.some (J.String e.query));
    ("action", J.some (Models.web_search_action_to_json e.action));
    ("results", J.opt (fun v -> J.Array (List.map (fun v -> v) v)) e.results);
  ] @ List.map (fun (k, v) -> (k, J.some v)) e.extra
let web_search_end_event_of_json j : web_search_end_event =
  {
    call_id = (match (Option.value (J.find "call_id" j) ~default:J.Null) with J.String s -> s | _ -> "");
    query = (match (Option.value (J.find "query" j) ~default:J.Null) with J.String s -> s | _ -> "");
    action = typed_or Models.web_search_action_of_json j "action" Models.Web_other;
    results = (match J.find "results" j with None | Some J.Null -> None | Some v -> Some ((match v with J.Array xs -> List.map (fun v -> v) xs | _ -> [])));
    extra = extra_fields j [ "call_id"; "query"; "action"; "results" ];
  }

(* ImageGenerationBeginEvent (protocol/src/protocol.rs) *)
type image_generation_begin_event = {
  call_id : string;
  extra : (string * J.t) list;
}
let image_generation_begin_event_fields (e : image_generation_begin_event) =
  [
    ("call_id", J.some (J.String e.call_id));
  ] @ List.map (fun (k, v) -> (k, J.some v)) e.extra
let image_generation_begin_event_of_json j : image_generation_begin_event =
  {
    call_id = (match (Option.value (J.find "call_id" j) ~default:J.Null) with J.String s -> s | _ -> "");
    extra = extra_fields j [ "call_id" ];
  }

(* ImageGenerationEndEvent (protocol/src/protocol.rs) *)
type image_generation_end_event = {
  saved_path_uri : string option;
  call_id : string;
  status : string;
  revised_prompt : string option;
  image : P.generated_image_ref; (* flattened fileId|result *)
  transparent_background : bool option;
  failure : P.image_generation_failure option;
  saved_path : string option;
  input_images : P.image_generation_input_image list;
  generation_id : string option;
  image_metadata : (string * J.t) list; (* upstream Map<String,Value> *)
  extra : (string * J.t) list;
}
let image_generation_end_event_fields (e : image_generation_end_event) =
  [
    ("saved_path_uri", J.opt (fun v -> J.String v) e.saved_path_uri);
    ("call_id", J.some (J.String e.call_id));
    ("status", J.some (J.String e.status));
    ("revised_prompt", J.opt (fun v -> J.String v) e.revised_prompt);
  ]
  @ P.generated_image_ref_fields e.image
  @ [
    ("transparent_background", J.opt (fun v -> J.Bool v) e.transparent_background);
    ("failure", J.opt P.image_generation_failure_to_json e.failure);
    ("saved_path", J.opt (fun v -> J.String v) e.saved_path);
    ("input_images", if e.input_images = [] then None else Some (J.Array (List.map P.image_generation_input_image_to_json e.input_images)));
    ("generation_id", J.opt (fun v -> J.String v) e.generation_id);
    ("image_metadata", if e.image_metadata = [] then None else Some (J.Object e.image_metadata));
  ] @ List.map (fun (k, v) -> (k, J.some v)) e.extra
let image_generation_end_event_of_json j : image_generation_end_event =
  {
    saved_path_uri = (match J.find "saved_path_uri" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    call_id = (match (Option.value (J.find "call_id" j) ~default:J.Null) with J.String s -> s | _ -> "");
    status = (match (Option.value (J.find "status" j) ~default:J.Null) with J.String s -> s | _ -> "");
    revised_prompt = (match J.find "revised_prompt" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    image = (match P.generated_image_ref_of_json j with Ok v -> v | Error _ -> P.Generated_image_inline { result = "" });
    transparent_background = (match J.find "transparent_background" j with None | Some J.Null -> None | Some v -> Some ((match v with J.Bool b -> b | _ -> false)));
    failure = P.opt_map P.image_generation_failure_of_json j "failure";
    saved_path = (match J.find "saved_path" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    input_images = P.list_map P.image_generation_input_image_of_json j "input_images";
    generation_id = (match J.find "generation_id" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    image_metadata = (match J.find "image_metadata" j with Some (J.Object fields) -> fields | _ -> []);
    extra = extra_fields j [ "saved_path_uri"; "call_id"; "status"; "revised_prompt"; "fileId"; "result"; "transparent_background"; "failure"; "saved_path"; "input_images"; "generation_id"; "image_metadata" ];
  }

(* ExecCommandBeginEvent (protocol/src/protocol.rs) *)
type exec_command_begin_event = {
  call_id : string;
  plugin_id : string option;
  script_path : string option;
  process_id : string option;
  turn_id : string;
  started_at_ms : int64;
  command : string list;
  cwd : string;
  parsed_cmd : Approvals.parsed_command list;
  source : P.exec_command_source;
  interaction_input : string option;
  extra : (string * J.t) list;
}
let exec_command_begin_event_fields (e : exec_command_begin_event) =
  [
    ("call_id", J.some (J.String e.call_id));
    ("plugin_id", J.opt (fun v -> J.String v) e.plugin_id);
    ("script_path", J.opt (fun v -> J.String v) e.script_path);
    ("process_id", J.opt (fun v -> J.String v) e.process_id);
    ("turn_id", J.some (J.String e.turn_id));
    ("started_at_ms", J.some (J.int64 e.started_at_ms));
    ("command", J.some (J.Array (List.map (fun v -> J.String v) e.command)));
    ("cwd", J.some (J.String e.cwd));
    ("parsed_cmd", J.some (J.Array (List.map Approvals.parsed_command_to_json e.parsed_cmd)));
    ("source", J.some (J.String (P.exec_command_source_to_string e.source)));
    ("interaction_input", J.opt (fun v -> J.String v) e.interaction_input);
  ] @ List.map (fun (k, v) -> (k, J.some v)) e.extra
let exec_command_begin_event_of_json j : exec_command_begin_event =
  {
    call_id = (match (Option.value (J.find "call_id" j) ~default:J.Null) with J.String s -> s | _ -> "");
    plugin_id = (match J.find "plugin_id" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    script_path = (match J.find "script_path" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    process_id = (match J.find "process_id" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    turn_id = (match (Option.value (J.find "turn_id" j) ~default:J.Null) with J.String s -> s | _ -> "");
    started_at_ms = (match J.as_int64 (Option.value (J.find "started_at_ms" j) ~default:J.Null) with Some i -> i | None -> 0L);
    command = List.map (fun v -> (match v with J.String s -> s | _ -> "")) (J.array_or j "command");
    cwd = (match (Option.value (J.find "cwd" j) ~default:J.Null) with J.String s -> s | _ -> "");
    parsed_cmd = P.list_map Approvals.parsed_command_of_json j "parsed_cmd";
    source = enum_or P.exec_command_source_of_string j "source" P.Exec_source_agent;
    interaction_input = (match J.find "interaction_input" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    extra = extra_fields j [ "call_id"; "plugin_id"; "script_path"; "process_id"; "turn_id"; "started_at_ms"; "command"; "cwd"; "parsed_cmd"; "source"; "interaction_input" ];
  }

(* ExecCommandOutputDeltaEvent (protocol/src/protocol.rs) *)
type exec_command_output_delta_event = {
  call_id : string;
  stream : P.exec_output_stream;
  chunk : string; (* Vec<u8>, base64 on the wire *)
  extra : (string * J.t) list;
}
let exec_command_output_delta_event_fields (e : exec_command_output_delta_event) =
  [
    ("call_id", J.some (J.String e.call_id));
    ("stream", J.some (J.String (P.exec_output_stream_to_string e.stream)));
    ("chunk", J.some (J.String (P.base64_encode e.chunk)));
  ] @ List.map (fun (k, v) -> (k, J.some v)) e.extra
let exec_command_output_delta_event_of_json j : exec_command_output_delta_event =
  {
    call_id = (match (Option.value (J.find "call_id" j) ~default:J.Null) with J.String s -> s | _ -> "");
    stream = enum_or P.exec_output_stream_of_string j "stream" P.Stream_stdout;
    chunk = (match J.opt_string j "chunk" with Some s -> (match P.base64_decode s with Ok b -> b | Error _ -> "") | None -> "");
    extra = extra_fields j [ "call_id"; "stream"; "chunk" ];
  }

(* TerminalInteractionEvent (protocol/src/protocol.rs) *)
type terminal_interaction_event = {
  call_id : string;
  process_id : string;
  stdin : string;
  extra : (string * J.t) list;
}
let terminal_interaction_event_fields (e : terminal_interaction_event) =
  [
    ("call_id", J.some (J.String e.call_id));
    ("process_id", J.some (J.String e.process_id));
    ("stdin", J.some (J.String e.stdin));
  ] @ List.map (fun (k, v) -> (k, J.some v)) e.extra
let terminal_interaction_event_of_json j : terminal_interaction_event =
  {
    call_id = (match (Option.value (J.find "call_id" j) ~default:J.Null) with J.String s -> s | _ -> "");
    process_id = (match (Option.value (J.find "process_id" j) ~default:J.Null) with J.String s -> s | _ -> "");
    stdin = (match (Option.value (J.find "stdin" j) ~default:J.Null) with J.String s -> s | _ -> "");
    extra = extra_fields j [ "call_id"; "process_id"; "stdin" ];
  }

(* ExecCommandEndEvent (protocol/src/protocol.rs) *)
type exec_command_end_event = {
  call_id : string;
  plugin_id : string option;
  script_path : string option;
  process_id : string option;
  turn_id : string;
  completed_at_ms : int64;
  command : string list;
  cwd : string;
  parsed_cmd : Approvals.parsed_command list;
  source : P.exec_command_source;
  interaction_input : string option;
  aggregated_output : string;
  exit_code : int64;
  duration : P.duration;
  status : P.exec_command_status;
  extra : (string * J.t) list;
}
let exec_command_end_event_fields (e : exec_command_end_event) =
  [
    ("call_id", J.some (J.String e.call_id));
    ("plugin_id", J.opt (fun v -> J.String v) e.plugin_id);
    ("script_path", J.opt (fun v -> J.String v) e.script_path);
    ("process_id", J.opt (fun v -> J.String v) e.process_id);
    ("turn_id", J.some (J.String e.turn_id));
    ("completed_at_ms", J.some (J.int64 e.completed_at_ms));
    ("command", J.some (J.Array (List.map (fun v -> J.String v) e.command)));
    ("cwd", J.some (J.String e.cwd));
    ("parsed_cmd", J.some (J.Array (List.map Approvals.parsed_command_to_json e.parsed_cmd)));
    ("source", J.some (J.String (P.exec_command_source_to_string e.source)));
    ("interaction_input", J.opt (fun v -> J.String v) e.interaction_input);
    ("aggregated_output", J.some (J.String e.aggregated_output));
    ("exit_code", J.some (J.int64 e.exit_code));
    ("duration", J.some (P.duration_to_json e.duration));
    ("status", J.some (J.String (P.exec_command_status_to_string e.status)));
  ] @ List.map (fun (k, v) -> (k, J.some v)) e.extra
let exec_command_end_event_of_json j : exec_command_end_event =
  {
    call_id = (match (Option.value (J.find "call_id" j) ~default:J.Null) with J.String s -> s | _ -> "");
    plugin_id = (match J.find "plugin_id" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    script_path = (match J.find "script_path" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    process_id = (match J.find "process_id" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    turn_id = (match (Option.value (J.find "turn_id" j) ~default:J.Null) with J.String s -> s | _ -> "");
    completed_at_ms = (match J.as_int64 (Option.value (J.find "completed_at_ms" j) ~default:J.Null) with Some i -> i | None -> 0L);
    command = List.map (fun v -> (match v with J.String s -> s | _ -> "")) (J.array_or j "command");
    cwd = (match (Option.value (J.find "cwd" j) ~default:J.Null) with J.String s -> s | _ -> "");
    parsed_cmd = P.list_map Approvals.parsed_command_of_json j "parsed_cmd";
    source = enum_or P.exec_command_source_of_string j "source" P.Exec_source_agent;
    interaction_input = (match J.find "interaction_input" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    aggregated_output = (match (Option.value (J.find "aggregated_output" j) ~default:J.Null) with J.String s -> s | _ -> "");
    exit_code = (match J.as_int64 (Option.value (J.find "exit_code" j) ~default:J.Null) with Some i -> i | None -> 0L);
    duration = typed_or P.duration_of_json j "duration" P.duration_zero;
    status = enum_or P.exec_command_status_of_string j "status" P.Exec_status_completed;
    extra = extra_fields j [ "call_id"; "plugin_id"; "script_path"; "process_id"; "turn_id"; "completed_at_ms"; "command"; "cwd"; "parsed_cmd"; "source"; "interaction_input"; "aggregated_output"; "exit_code"; "duration"; "status" ];
  }

(* ViewImageToolCallEvent (protocol/src/protocol.rs) *)
type view_image_tool_call_event = {
  environment_id : string option;
  call_id : string;
  path : string;
  extra : (string * J.t) list;
}
let view_image_tool_call_event_fields (e : view_image_tool_call_event) =
  [
    ("environment_id", J.opt (fun v -> J.String v) e.environment_id);
    ("call_id", J.some (J.String e.call_id));
    ("path", J.some (J.String e.path));
  ] @ List.map (fun (k, v) -> (k, J.some v)) e.extra
let view_image_tool_call_event_of_json j : view_image_tool_call_event =
  {
    environment_id = (match J.find "environment_id" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    call_id = (match (Option.value (J.find "call_id" j) ~default:J.Null) with J.String s -> s | _ -> "");
    path = (match (Option.value (J.find "path" j) ~default:J.Null) with J.String s -> s | _ -> "");
    extra = extra_fields j [ "environment_id"; "call_id"; "path" ];
  }

(* RequestPermissionsEvent (protocol/src/request_permissions.rs) *)
type request_permissions_event = {
  reply_id : string option; (* serde(skip) upstream *)
  call_id : string;
  turn_id : string;
  environment_id : string option;
  started_at_ms : int64;
  reason : string option;
  permissions : P.request_permission_profile;
  cwd : string option;
  extra : (string * J.t) list;
}
let request_permissions_event_fields (e : request_permissions_event) =
  [
    ("call_id", J.some (J.String e.call_id));
    ("turn_id", J.some (J.String e.turn_id));
    ("environmentId", J.opt (fun v -> J.String v) e.environment_id);
    ("started_at_ms", J.some (J.int64 e.started_at_ms));
    ("reason", J.opt (fun v -> J.String v) e.reason);
    ("permissions", J.some (P.request_permission_profile_to_json e.permissions));
    ("cwd", J.opt (fun v -> J.String v) e.cwd);
  ] @ List.map (fun (k, v) -> (k, J.some v)) e.extra
let request_permissions_event_of_json j : request_permissions_event =
  {
    reply_id = None;
    call_id = (match (Option.value (J.find "call_id" j) ~default:J.Null) with J.String s -> s | _ -> "");
    turn_id = (match (Option.value (J.find "turn_id" j) ~default:J.Null) with J.String s -> s | _ -> "");
    (* rename environmentId, alias environment_id (round 34:
       the alias was previously dropped on decode) *)
    environment_id =
      (match J.find "environmentId" j with
       | Some J.Null -> None
       | Some v -> Some ((match v with J.String s -> s | _ -> ""))
       | None -> (
           match J.find "environment_id" j with
           | None | Some J.Null -> None
           | Some v -> Some ((match v with J.String s -> s | _ -> ""))));
    started_at_ms = (match J.as_int64 (Option.value (J.find "started_at_ms" j) ~default:J.Null) with Some i -> i | None -> 0L);
    reason = (match J.find "reason" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    permissions = typed_or P.request_permission_profile_of_json j "permissions" { P.rpp_network = None; rpp_file_system = None };
    cwd = (match J.find "cwd" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    extra = extra_fields j [ "call_id"; "turn_id"; "environmentId"; "environment_id"; "started_at_ms"; "reason"; "permissions"; "cwd"; "reply_id" ];
  }


(* Round 53 strict form (request_permissions.rs): call_id /
   started_at_ms / permissions required, turn_id and
   environmentId defaulted, alias duplicate is an error.
   Round 69 correction: reason is Option + skip_serializing_if
   none with no default upstream, so an absent reason parses
   as None (serde Option missing-as-None), never an error. *)
let request_permissions_event_of_json_result j =
  let ctx = "request_permissions" in
  let* _ = req_string_field_r ctx j "call_id" in
  let* _ = default_string_field_r ctx j "turn_id" in
  let* () =
    if J.find "environmentId" j <> None && J.find "environment_id" j <> None
    then Error "duplicate field `environment_id`"
    else Ok ()
  in
  let* _ = default_opt_string_field_r ctx j "environmentId" in
  let* _ = default_opt_string_field_r ctx j "environment_id" in
  let* _ = req_int64_field_r ctx j "started_at_ms" in
  let* _ = default_opt_string_field_r ctx j "reason" in
  let* _ =
    req_typed_field_r ctx j "permissions"
      P.request_permission_profile_of_json
  in
  let* _ = default_opt_string_field_r ctx j "cwd" in
  Ok (request_permissions_event_of_json j)

(* RequestUserInputEvent (protocol/src/request_user_input.rs) *)
type request_user_input_event = {
  reply_id : string option; (* serde(skip) upstream *)
  call_id : string;
  turn_id : string;
  questions : P.request_user_input_question list;
  is_blocking : bool;
  auto_resolution_ms : int64 option;
  extra : (string * J.t) list;
}
let request_user_input_event_fields (e : request_user_input_event) =
  [
    ("call_id", J.some (J.String e.call_id));
    ("turn_id", J.some (J.String e.turn_id));
    ("questions", J.some (J.Array (List.map P.request_user_input_question_to_json e.questions)));
    ("isBlocking", J.some (J.Bool e.is_blocking));
    ("autoResolutionMs", J.opt (fun v -> J.int64 v) e.auto_resolution_ms);
  ] @ List.map (fun (k, v) -> (k, J.some v)) e.extra
let request_user_input_event_of_json j : request_user_input_event =
  {
    reply_id = None;
    call_id = (match (Option.value (J.find "call_id" j) ~default:J.Null) with J.String s -> s | _ -> "");
    turn_id = (match (Option.value (J.find "turn_id" j) ~default:J.Null) with J.String s -> s | _ -> "");
    questions = P.list_map P.request_user_input_question_of_json j "questions";
    is_blocking = J.bool_or j "isBlocking" true;
    auto_resolution_ms = J.opt_int64 j "autoResolutionMs";
    extra = extra_fields j [ "call_id"; "turn_id"; "questions"; "isBlocking"; "autoResolutionMs"; "reply_id" ];
  }


(* Strict form (request_user_input.rs custom Deserialize;
   round 71 correction of the round 53 overshoot): call_id
   and questions required, turn_id serde(default) string,
   isBlocking read as Option<bool> unwrap_or(true) so a
   missing or null flag is legacy-true while a wrong type
   errors, autoResolutionMs Option<u64> (missing or null
   is None), duplicate known fields error, a forged
   reply_id is ignored and never re-emitted. *)
let request_user_input_event_of_json_result j =
  let ctx = "request_user_input" in
  let* () =
    match j with
    | J.Object fields ->
        let rec go = function
          | [] -> Ok ()
          | key :: rest ->
              if List.length (List.filter (fun (k, _) -> k = key) fields) > 1
              then Error (Printf.sprintf "%s: duplicate field `%s`" ctx key)
              else go rest
        in
        go [ "call_id"; "turn_id"; "questions"; "isBlocking"; "autoResolutionMs" ]
    | _ -> Error (ctx ^ ": expected object")
  in
  let* _ = req_string_field_r ctx j "call_id" in
  let* _ = default_string_field_r ctx j "turn_id" in
  let* questions =
    match J.find "questions" j with
    | None -> Error (ctx ^ ": missing field `questions`")
    | Some (J.Array xs) -> Ok xs
    | Some _ -> Error (ctx ^ ".questions: expected array")
  in
  let* () =
    let rec go = function
      | [] -> Ok ()
      | q :: rest -> (
          match P.request_user_input_question_of_json_result q with
          | Ok _ -> go rest
          | Error e -> Error e)
    in
    go questions
  in
  let* () =
    match J.find "isBlocking" j with
    | None | Some J.Null | Some (J.Bool _) -> Ok ()
    | Some _ -> Error (ctx ^ ".isBlocking: expected bool")
  in
  let* () =
    match J.find "autoResolutionMs" j with
    | None | Some J.Null -> Ok ()
    | Some v -> (
        match J.as_int64 v with
        | Some i when i >= 0L -> Ok ()
        | _ -> Error (ctx ^ ".autoResolutionMs: expected u64"))
  in
  Ok (request_user_input_event_of_json j)

(* DynamicToolCallRequest (protocol/src/dynamic_tools.rs) *)
type dynamic_tool_call_request = {
  call_id : string;
  turn_id : string;
  started_at_ms : int64;
  namespace : string option;
  tool : string;
  arguments : J.t;
  extra : (string * J.t) list;
}
let dynamic_tool_call_request_fields (e : dynamic_tool_call_request) =
  [
    ("callId", J.some (J.String e.call_id));
    ("turnId", J.some (J.String e.turn_id));
    ("startedAtMs", J.some (J.int64 e.started_at_ms));
    ("namespace", J.opt (fun v -> J.String v) e.namespace);
    ("tool", J.some (J.String e.tool));
    ("arguments", J.some (e.arguments));
  ] @ List.map (fun (k, v) -> (k, J.some v)) e.extra
let dynamic_tool_call_request_of_json j : dynamic_tool_call_request =
  {
    call_id = (match (Option.value (J.find "callId" j) ~default:J.Null) with J.String s -> s | _ -> "");
    turn_id = (match (Option.value (J.find "turnId" j) ~default:J.Null) with J.String s -> s | _ -> "");
    started_at_ms = (match J.as_int64 (Option.value (J.find "startedAtMs" j) ~default:J.Null) with Some i -> i | None -> 0L);
    namespace = (match J.find "namespace" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    tool = (match (Option.value (J.find "tool" j) ~default:J.Null) with J.String s -> s | _ -> "");
    arguments = (Option.value (J.find "arguments" j) ~default:J.Null);
    extra = extra_fields j [ "callId"; "turnId"; "startedAtMs"; "namespace"; "tool"; "arguments" ];
  }

(* DynamicToolCallResponseEvent (protocol/src/protocol.rs) *)
type dynamic_tool_call_response_event = {
  call_id : string;
  turn_id : string;
  completed_at_ms : int64;
  namespace : string option;
  tool : string;
  arguments : J.t;
  content_items : P.dynamic_tool_call_output_content_item list;
  success : bool;
  error : string option;
  duration : P.duration;
  extra : (string * J.t) list;
}
let dynamic_tool_call_response_event_fields (e : dynamic_tool_call_response_event) =
  [
    ("call_id", J.some (J.String e.call_id));
    ("turn_id", J.some (J.String e.turn_id));
    ("completed_at_ms", J.some (J.int64 e.completed_at_ms));
    ("namespace", J.opt (fun v -> J.String v) e.namespace);
    ("tool", J.some (J.String e.tool));
    ("arguments", J.some (e.arguments));
    ("content_items", J.some (J.Array (List.map P.dynamic_tool_call_output_content_item_to_json e.content_items)));
    ("success", J.some (J.Bool e.success));
    ("error", J.opt (fun v -> J.String v) e.error);
    ("duration", J.some (P.duration_to_json e.duration));
  ] @ List.map (fun (k, v) -> (k, J.some v)) e.extra
let dynamic_tool_call_response_event_of_json j : dynamic_tool_call_response_event =
  {
    call_id = (match (Option.value (J.find "call_id" j) ~default:J.Null) with J.String s -> s | _ -> "");
    turn_id = (match (Option.value (J.find "turn_id" j) ~default:J.Null) with J.String s -> s | _ -> "");
    completed_at_ms = (match J.as_int64 (Option.value (J.find "completed_at_ms" j) ~default:J.Null) with Some i -> i | None -> 0L);
    namespace = (match J.find "namespace" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    tool = (match (Option.value (J.find "tool" j) ~default:J.Null) with J.String s -> s | _ -> "");
    arguments = (Option.value (J.find "arguments" j) ~default:J.Null);
    content_items = P.list_map P.dynamic_tool_call_output_content_item_of_json j "content_items";
    success = (match (Option.value (J.find "success" j) ~default:J.Null) with J.Bool b -> b | _ -> false);
    error = (match J.find "error" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    duration = typed_or P.duration_of_json j "duration" P.duration_zero;
    extra = extra_fields j [ "call_id"; "turn_id"; "completed_at_ms"; "namespace"; "tool"; "arguments"; "content_items"; "success"; "error"; "duration" ];
  }

(* ElicitationRequestEvent (protocol/src/approvals.rs) *)
type elicitation_request_event = {
  turn_id : string option;
  server_name : string;
  environment_id : string option;
  id : P.request_id;
  request : P.elicitation_request;
  extra : (string * J.t) list;
}
let elicitation_request_event_fields (e : elicitation_request_event) =
  [
    ("turn_id", J.opt (fun v -> J.String v) e.turn_id);
    ("server_name", J.some (J.String e.server_name));
    ("environment_id", J.opt (fun v -> J.String v) e.environment_id);
    ("id", J.some (P.request_id_to_json e.id));
    ("request", J.some (P.elicitation_request_to_json e.request));
  ] @ List.map (fun (k, v) -> (k, J.some v)) e.extra
let elicitation_request_event_of_json j : elicitation_request_event =
  {
    turn_id = (match J.find "turn_id" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    server_name = (match (Option.value (J.find "server_name" j) ~default:J.Null) with J.String s -> s | _ -> "");
    environment_id = (match J.find "environment_id" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    id = typed_or P.request_id_of_json j "id" (P.Request_id_string "");
    request = typed_or P.elicitation_request_of_json j "request" (P.Elicit_form { meta = None; message = ""; requested_schema = J.Null });
    extra = extra_fields j [ "turn_id"; "server_name"; "environment_id"; "id"; "request" ];
  }


(* Round 53 strict form (approvals.rs): server_name / id /
   request required; a malformed request never becomes a
   fabricated empty form. *)
let elicitation_request_event_of_json_result j =
  let ctx = "elicitation_request" in
  let* () =
    no_duplicate_fields_r ctx j
      [ "type"; "turn_id"; "server_name"; "environment_id"; "id"; "request" ]
  in
  let* _ = default_opt_string_field_r ctx j "turn_id" in
  let* _ = req_string_field_r ctx j "server_name" in
  let* _ = default_opt_string_field_r ctx j "environment_id" in
  let* _ = req_typed_field_r ctx j "id" P.request_id_of_json in
  let* _ =
    req_typed_field_r ctx j "request" P.elicitation_request_of_json_result
  in
  Ok (elicitation_request_event_of_json j)

(* ElicitationAbandonedEvent (protocol/src/approvals.rs) *)
type elicitation_abandoned_event = {
  server_name : string;
  id : P.request_id;
  extra : (string * J.t) list;
}
let elicitation_abandoned_event_fields (e : elicitation_abandoned_event) =
  [
    ("server_name", J.some (J.String e.server_name));
    ("id", J.some (P.request_id_to_json e.id));
  ] @ List.map (fun (k, v) -> (k, J.some v)) e.extra
let elicitation_abandoned_event_of_json j : elicitation_abandoned_event =
  {
    server_name = (match (Option.value (J.find "server_name" j) ~default:J.Null) with J.String s -> s | _ -> "");
    id = typed_or P.request_id_of_json j "id" (P.Request_id_string "");
    extra = extra_fields j [ "server_name"; "id" ];
  }


let elicitation_abandoned_event_of_json_result j =
  let ctx = "elicitation_abandoned" in
  let* () =
    no_duplicate_fields_r ctx j [ "type"; "server_name"; "id" ]
  in
  let* _ = req_string_field_r ctx j "server_name" in
  let* _ = req_typed_field_r ctx j "id" P.request_id_of_json in
  Ok (elicitation_abandoned_event_of_json j)

(* GuardianAssessmentEvent (protocol/src/approvals.rs) *)
type guardian_assessment_event = {
  review_reason : P.guardian_review_reason option;
  model_context : Items.model_invocation_context option; (* serde(skip) *)
  id : string;
  target_item_id : string option;
  plugin_id : string option;
  script_path : string option;
  turn_id : string;
  started_at_ms : int64;
  completed_at_ms : int64 option;
  status : P.guardian_assessment_status;
  risk_level : P.guardian_risk_level option;
  user_authorization : P.guardian_user_authorization option;
  rationale : string option;
  decision_source : P.guardian_assessment_decision_source option;
  action : P.guardian_assessment_action;
  extra : (string * J.t) list;
}
let guardian_assessment_event_fields (e : guardian_assessment_event) =
  [
    ("review_reason", J.opt (fun r -> J.String (P.guardian_review_reason_to_string r)) e.review_reason);
    ("id", J.some (J.String e.id));
    ("target_item_id", J.opt (fun v -> J.String v) e.target_item_id);
    ("plugin_id", J.opt (fun v -> J.String v) e.plugin_id);
    ("script_path", J.opt (fun v -> J.String v) e.script_path);
    ("turn_id", J.some (J.String e.turn_id));
    ("started_at_ms", J.some (J.int64 e.started_at_ms));
    ("completed_at_ms", J.opt (fun v -> J.int64 v) e.completed_at_ms);
    ("status", J.some (J.String (P.guardian_assessment_status_to_string e.status)));
    ("risk_level", J.opt (fun r -> J.String (P.guardian_risk_level_to_string r)) e.risk_level);
    ("user_authorization", J.opt (fun r -> J.String (P.guardian_user_authorization_to_string r)) e.user_authorization);
    ("rationale", J.opt (fun v -> J.String v) e.rationale);
    ("decision_source", J.opt (fun r -> J.String (P.guardian_assessment_decision_source_to_string r)) e.decision_source);
    ("action", J.some (P.guardian_assessment_action_to_json e.action));
  ] @ List.map (fun (k, v) -> (k, J.some v)) e.extra
let guardian_assessment_event_of_json j : guardian_assessment_event =
  {
    review_reason = Option.map P.guardian_review_reason_of_string (J.opt_string j "review_reason");
    model_context = None;
    id = (match (Option.value (J.find "id" j) ~default:J.Null) with J.String s -> s | _ -> "");
    target_item_id = (match J.find "target_item_id" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    plugin_id = (match J.find "plugin_id" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    script_path = (match J.find "script_path" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    turn_id = (match (Option.value (J.find "turn_id" j) ~default:J.Null) with J.String s -> s | _ -> "");
    started_at_ms = (match J.as_int64 (Option.value (J.find "started_at_ms" j) ~default:J.Null) with Some i -> i | None -> 0L);
    completed_at_ms = (match J.find "completed_at_ms" j with None | Some J.Null -> None | Some v -> Some ((match J.as_int64 v with Some i -> i | None -> 0L)));
    status = enum_or P.guardian_assessment_status_of_string j "status" P.Guardian_in_progress;
    risk_level = Option.bind (J.opt_string j "risk_level") P.guardian_risk_level_of_string;
    user_authorization = Option.bind (J.opt_string j "user_authorization") P.guardian_user_authorization_of_string;
    rationale = (match J.find "rationale" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    decision_source = Option.bind (J.opt_string j "decision_source") P.guardian_assessment_decision_source_of_string;
    action = typed_or P.guardian_assessment_action_of_json j "action" (P.Guardian_command { source = P.Guardian_shell; command = ""; cwd = "" });
    extra = extra_fields j [ "review_reason"; "model_context"; "id"; "target_item_id"; "plugin_id"; "script_path"; "turn_id"; "started_at_ms"; "completed_at_ms"; "status"; "risk_level"; "user_authorization"; "rationale"; "decision_source"; "action" ];
  }


(* Round 53 strict form (approvals.rs): status / action / id
   required, closed enums strict; review_reason keeps its
   upstream serde(other) Unknown arm, turn_id/started_at_ms
   keep serde(default). *)
let guardian_assessment_event_of_json_result j =
  let ctx = "guardian_assessment" in
  let* () =
    no_duplicate_fields_r ctx j
      [ "type"; "review_reason"; "id"; "target_item_id"; "plugin_id";
        "script_path"; "turn_id"; "started_at_ms"; "completed_at_ms";
        "status"; "risk_level"; "user_authorization"; "rationale";
        "decision_source"; "action" ]
  in
  let* () =
    match J.find "review_reason" j with
    | None | Some J.Null -> Ok ()
    | Some (J.String _) -> Ok ()
    | Some _ -> Error (ctx ^ ".review_reason: expected string")
  in
  let* _ = req_string_field_r ctx j "id" in
  let* _ = default_opt_string_field_r ctx j "target_item_id" in
  let* _ = default_opt_string_field_r ctx j "plugin_id" in
  let* _ = default_opt_string_field_r ctx j "script_path" in
  let* _ = default_string_field_r ctx j "turn_id" in
  let* _ = default_int64_field_r ctx j "started_at_ms" in
  let* _ = default_opt_int64_field_r ctx j "completed_at_ms" in
  let* _ =
    req_enum_field_r ctx j "status" P.guardian_assessment_status_of_string
  in
  let* _ =
    default_opt_enum_field_r ctx j "risk_level" P.guardian_risk_level_of_string
  in
  let* _ =
    default_opt_enum_field_r ctx j "user_authorization"
      P.guardian_user_authorization_of_string
  in
  let* _ = default_opt_string_field_r ctx j "rationale" in
  let* _ =
    default_opt_enum_field_r ctx j "decision_source"
      P.guardian_assessment_decision_source_of_string
  in
  let* _ =
    req_typed_field_r ctx j "action"
      P.guardian_assessment_action_of_json_result
  in
  Ok (guardian_assessment_event_of_json j)

(* DeprecationNoticeEvent (protocol/src/protocol.rs) *)
type deprecation_notice_event = {
  summary : string;
  details : string option;
  extra : (string * J.t) list;
}
let deprecation_notice_event_fields (e : deprecation_notice_event) =
  [
    ("summary", J.some (J.String e.summary));
    ("details", J.opt (fun v -> J.String v) e.details);
  ] @ List.map (fun (k, v) -> (k, J.some v)) e.extra
let deprecation_notice_event_of_json j : deprecation_notice_event =
  {
    summary = (match (Option.value (J.find "summary" j) ~default:J.Null) with J.String s -> s | _ -> "");
    details = (match J.find "details" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    extra = extra_fields j [ "summary"; "details" ];
  }

(* StreamErrorEvent (protocol/src/protocol.rs) *)
type stream_error_event = {
  message : string;
  codex_error_info : P.codex_error_info option;
  additional_details : string option;
  extra : (string * J.t) list;
}
let stream_error_event_fields (e : stream_error_event) =
  [
    ("message", J.some (J.String e.message));
    ("codex_error_info", J.some (opt_or_null P.codex_error_info_to_json e.codex_error_info));
    ("additional_details", J.opt (fun v -> J.String v) e.additional_details);
  ] @ List.map (fun (k, v) -> (k, J.some v)) e.extra
let stream_error_event_of_json j : stream_error_event =
  {
    message = (match (Option.value (J.find "message" j) ~default:J.Null) with J.String s -> s | _ -> "");
    codex_error_info = P.opt_map P.codex_error_info_of_json j "codex_error_info";
    additional_details = (match J.find "additional_details" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    extra = extra_fields j [ "message"; "codex_error_info"; "additional_details" ];
  }

(* PatchApplyBeginEvent (protocol/src/protocol.rs) *)
type patch_apply_begin_event = {
  environment_cwd : P.registered_path option;
  call_id : string;
  turn_id : string;
  auto_approved : bool;
  changes : P.file_changes;
  extra : (string * J.t) list;
}
let patch_apply_begin_event_fields (e : patch_apply_begin_event) =
  [
    ("environment_cwd", J.opt P.registered_path_to_json e.environment_cwd);
    ("call_id", J.some (J.String e.call_id));
    ("turn_id", J.some (J.String e.turn_id));
    ("auto_approved", J.some (J.Bool e.auto_approved));
    ("changes", J.some (P.file_changes_to_json e.changes));
  ] @ List.map (fun (k, v) -> (k, J.some v)) e.extra
let patch_apply_begin_event_of_json j : patch_apply_begin_event =
  {
    environment_cwd = P.opt_map P.registered_path_of_json j "environment_cwd";
    call_id = (match (Option.value (J.find "call_id" j) ~default:J.Null) with J.String s -> s | _ -> "");
    turn_id = (match (Option.value (J.find "turn_id" j) ~default:J.Null) with J.String s -> s | _ -> "");
    auto_approved = (match (Option.value (J.find "auto_approved" j) ~default:J.Null) with J.Bool b -> b | _ -> false);
    changes = P.file_changes_of_json (Option.value (J.find "changes" j) ~default:(J.Object []));
    extra = extra_fields j [ "environment_cwd"; "call_id"; "turn_id"; "auto_approved"; "changes" ];
  }


(* Round 53 strict forms (protocol.rs PatchApply events):
   auto_approved / success / status required and strictly
   typed; a near-miss failed never becomes completed and a
   malformed change never drops out of the map. *)
let patch_apply_begin_event_of_json_result j =
  let ctx = "patch_apply_begin" in
  let* () =
    no_duplicate_fields_r ctx j
      [ "type"; "environment_cwd"; "call_id"; "turn_id"; "auto_approved";
        "changes" ]
  in
  let* _ =
    default_opt_typed_field_r ctx j "environment_cwd"
      P.registered_path_of_json
  in
  let* _ = req_string_field_r ctx j "call_id" in
  let* _ = default_string_field_r ctx j "turn_id" in
  let* _ = req_bool_field_r ctx j "auto_approved" in
  let* _ = req_typed_field_r ctx j "changes" P.file_changes_of_json_result in
  Ok (patch_apply_begin_event_of_json j)

(* PatchApplyUpdatedEvent (protocol/src/protocol.rs) *)
type patch_apply_updated_event = {
  environment_cwd : P.registered_path option;
  call_id : string;
  changes : P.file_changes;
  extra : (string * J.t) list;
}
let patch_apply_updated_event_fields (e : patch_apply_updated_event) =
  [
    ("environment_cwd", J.opt P.registered_path_to_json e.environment_cwd);
    ("call_id", J.some (J.String e.call_id));
    ("changes", J.some (P.file_changes_to_json e.changes));
  ] @ List.map (fun (k, v) -> (k, J.some v)) e.extra
let patch_apply_updated_event_of_json j : patch_apply_updated_event =
  {
    environment_cwd = P.opt_map P.registered_path_of_json j "environment_cwd";
    call_id = (match (Option.value (J.find "call_id" j) ~default:J.Null) with J.String s -> s | _ -> "");
    changes = P.file_changes_of_json (Option.value (J.find "changes" j) ~default:(J.Object []));
    extra = extra_fields j [ "environment_cwd"; "call_id"; "changes" ];
  }


let patch_apply_updated_event_of_json_result j =
  let ctx = "patch_apply_updated" in
  let* () =
    no_duplicate_fields_r ctx j
      [ "type"; "environment_cwd"; "call_id"; "changes" ]
  in
  let* _ =
    default_opt_typed_field_r ctx j "environment_cwd"
      P.registered_path_of_json
  in
  let* _ = req_string_field_r ctx j "call_id" in
  let* _ = req_typed_field_r ctx j "changes" P.file_changes_of_json_result in
  Ok (patch_apply_updated_event_of_json j)

(* PatchApplyEndEvent (protocol/src/protocol.rs) *)
type patch_apply_end_event = {
  environment_cwd : P.registered_path option;
  call_id : string;
  turn_id : string;
  stdout : string;
  stderr : string;
  success : bool;
  changes : P.file_changes;
  status : P.patch_apply_status;
  extra : (string * J.t) list;
}
let patch_apply_end_event_fields (e : patch_apply_end_event) =
  [
    ("environment_cwd", J.opt P.registered_path_to_json e.environment_cwd);
    ("call_id", J.some (J.String e.call_id));
    ("turn_id", J.some (J.String e.turn_id));
    ("stdout", J.some (J.String e.stdout));
    ("stderr", J.some (J.String e.stderr));
    ("success", J.some (J.Bool e.success));
    ("changes", J.some (P.file_changes_to_json e.changes));
    ("status", J.some (J.String (P.patch_apply_status_to_string e.status)));
  ] @ List.map (fun (k, v) -> (k, J.some v)) e.extra
let patch_apply_end_event_of_json j : patch_apply_end_event =
  {
    environment_cwd = P.opt_map P.registered_path_of_json j "environment_cwd";
    call_id = (match (Option.value (J.find "call_id" j) ~default:J.Null) with J.String s -> s | _ -> "");
    turn_id = (match (Option.value (J.find "turn_id" j) ~default:J.Null) with J.String s -> s | _ -> "");
    stdout = (match (Option.value (J.find "stdout" j) ~default:J.Null) with J.String s -> s | _ -> "");
    stderr = (match (Option.value (J.find "stderr" j) ~default:J.Null) with J.String s -> s | _ -> "");
    success = (match (Option.value (J.find "success" j) ~default:J.Null) with J.Bool b -> b | _ -> false);
    changes = P.file_changes_of_json (Option.value (J.find "changes" j) ~default:(J.Object []));
    status = enum_or P.patch_apply_status_of_string j "status" P.Patch_completed;
    extra = extra_fields j [ "environment_cwd"; "call_id"; "turn_id"; "stdout"; "stderr"; "success"; "changes"; "status" ];
  }


let patch_apply_end_event_of_json_result j =
  let ctx = "patch_apply_end" in
  let* () =
    no_duplicate_fields_r ctx j
      [ "type"; "environment_cwd"; "call_id"; "turn_id"; "stdout"; "stderr";
        "success"; "changes"; "status" ]
  in
  let* _ =
    default_opt_typed_field_r ctx j "environment_cwd"
      P.registered_path_of_json
  in
  let* _ = req_string_field_r ctx j "call_id" in
  let* _ = default_string_field_r ctx j "turn_id" in
  let* _ = req_string_field_r ctx j "stdout" in
  let* _ = req_string_field_r ctx j "stderr" in
  let* _ = req_bool_field_r ctx j "success" in
  let* () =
    match J.find "changes" j with
    | None -> Ok ()
    | Some v -> (
        match P.file_changes_of_json_result v with
        | Ok _ -> Ok ()
        | Error e -> Error e)
  in
  let* _ =
    req_enum_field_r ctx j "status" P.patch_apply_status_of_string
  in
  Ok (patch_apply_end_event_of_json j)

(* TurnDiffEvent (protocol/src/protocol.rs) *)
type turn_diff_event = {
  unified_diff : string;
  extra : (string * J.t) list;
}
let turn_diff_event_fields (e : turn_diff_event) =
  [
    ("unified_diff", J.some (J.String e.unified_diff));
  ] @ List.map (fun (k, v) -> (k, J.some v)) e.extra
let turn_diff_event_of_json j : turn_diff_event =
  {
    unified_diff = (match (Option.value (J.find "unified_diff" j) ~default:J.Null) with J.String s -> s | _ -> "");
    extra = extra_fields j [ "unified_diff" ];
  }

(* RealtimeConversationListVoicesResponseEvent (protocol/src/protocol.rs) *)
type realtime_conversation_list_voices_response_event = {
  voices : P.realtime_voices_list;
  extra : (string * J.t) list;
}
let realtime_conversation_list_voices_response_event_fields (e : realtime_conversation_list_voices_response_event) =
  [
    ("voices", J.some (P.realtime_voices_list_to_json e.voices));
  ] @ List.map (fun (k, v) -> (k, J.some v)) e.extra
let realtime_conversation_list_voices_response_event_of_json j : realtime_conversation_list_voices_response_event =
  {
    voices = typed_or P.realtime_voices_list_of_json j "voices" P.realtime_voices_list_builtin;
    extra = extra_fields j [ "voices" ];
  }

let realtime_conversation_list_voices_response_event_of_json_result j =
  let ctx = "RealtimeConversationListVoicesResponseEvent" in
  let* () = no_duplicate_fields_r ctx j [ "type"; "voices" ] in
  let* voices =
    req_typed_field_r ctx j "voices" P.realtime_voices_list_of_json
  in
  Ok { voices; extra = extra_fields j [ "voices" ] }

(* EnteredReviewModeEvent (protocol/src/protocol.rs) *)
type entered_review_mode_event = {
  target : P.review_target;
  user_facing_hint : string option;
  turn_id : string option;
  item_id : string option;
  extra : (string * J.t) list;
}
let entered_review_mode_event_fields (e : entered_review_mode_event) =
  [
    ("target", J.some (P.review_target_to_json e.target));
    ("user_facing_hint", J.opt (fun v -> J.String v) e.user_facing_hint);
    ("turn_id", J.opt (fun v -> J.String v) e.turn_id);
    ("item_id", J.opt (fun v -> J.String v) e.item_id);
  ] @ List.map (fun (k, v) -> (k, J.some v)) e.extra
let entered_review_mode_event_of_json j : entered_review_mode_event =
  {
    target = typed_or P.review_target_of_json j "target" P.Review_uncommitted_changes;
    user_facing_hint = (match J.find "user_facing_hint" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    turn_id = (match J.find "turn_id" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    item_id = (match J.find "item_id" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    extra = extra_fields j [ "target"; "user_facing_hint"; "turn_id"; "item_id" ];
  }

(* ExitedReviewModeEvent (protocol/src/protocol.rs) *)
type exited_review_mode_event = {
  turn_id : string option;
  item_id : string option;
  review_output : P.review_output_event option;
  extra : (string * J.t) list;
}
let exited_review_mode_event_fields (e : exited_review_mode_event) =
  [
    ("turn_id", J.opt (fun v -> J.String v) e.turn_id);
    ("item_id", J.opt (fun v -> J.String v) e.item_id);
    ("review_output", J.some (opt_or_null P.review_output_event_to_json e.review_output));
  ] @ List.map (fun (k, v) -> (k, J.some v)) e.extra
let exited_review_mode_event_of_json j : exited_review_mode_event =
  {
    turn_id = (match J.find "turn_id" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    item_id = (match J.find "item_id" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    review_output = P.opt_map P.review_output_event_of_json j "review_output";
    extra = extra_fields j [ "turn_id"; "item_id"; "review_output" ];
  }

(* RawResponseItemEvent (protocol/src/protocol.rs) *)
type raw_response_item_event = {
  item : Models.response_item;
  extra : (string * J.t) list;
}
let raw_response_item_event_fields (e : raw_response_item_event) =
  [
    ("item", J.some (Models.response_item_to_json e.item));
  ] @ List.map (fun (k, v) -> (k, J.some v)) e.extra
let raw_response_item_event_of_json j : raw_response_item_event =
  {
    item = typed_or Models.response_item_of_json j "item" (Models.Other_item J.Null);
    extra = extra_fields j [ "item" ];
  }

(* RawResponseCompletedEvent (protocol/src/protocol.rs) *)
type raw_response_completed_event = {
  response_id : string;
  guardian : P.guardian_response_attribution option;
  token_usage : token_usage option;
  usage_metadata : P.response_usage_metadata option;
  extra : (string * J.t) list;
}
let raw_response_completed_event_fields (e : raw_response_completed_event) =
  [
    ("response_id", J.some (J.String e.response_id));
    ("guardian", J.opt P.guardian_response_attribution_to_json e.guardian);
    ("token_usage", J.some (opt_or_null token_usage_to_json e.token_usage));
    ("usage_metadata", J.some (opt_or_null P.response_usage_metadata_to_json e.usage_metadata));
  ] @ List.map (fun (k, v) -> (k, J.some v)) e.extra
let raw_response_completed_event_of_json j : raw_response_completed_event =
  {
    response_id = (match (Option.value (J.find "response_id" j) ~default:J.Null) with J.String s -> s | _ -> "");
    guardian = P.opt_map P.guardian_response_attribution_of_json j "guardian";
    token_usage = (match J.find "token_usage" j with Some (J.Object _ as v) -> Some (token_usage_of_json v) | _ -> None);
    usage_metadata = P.opt_map P.response_usage_metadata_of_json j "usage_metadata";
    extra = extra_fields j [ "response_id"; "guardian"; "token_usage"; "usage_metadata" ];
  }

(* PrivateSessionEventPayload (protocol.rs): in-process only upstream
   (serde(skip) on the EventMsg variant); externally-tagged shape is
   our lossless convention for the typed payload. *)
type private_session_event_payload =
  | Private_recorded_item of raw_response_item_event
  | Private_turn_aborted of turn_aborted_event

let turn_aborted_event_fields e =
  [
    opt_str "root_turn_id" e.root_turn_id;
    ("turn_id", J.some (opt_or_null (fun s -> J.String s) e.turn_id));
    opt_str "client_turn_id" e.client_turn_id;
    ("reason", J.some (J.String (turn_abort_reason_to_string e.reason)));
    ("error", J.opt error_event_to_json e.error);
    opt_i64 "started_at" e.started_at;
    opt_i64 "completed_at" e.completed_at;
    opt_i64 "duration_ms" e.duration_ms;
  ]

let turn_aborted_event_of_json j =
  {
    root_turn_id = J.opt_string j "root_turn_id";
    turn_id = J.opt_string j "turn_id";
    client_turn_id = J.opt_string j "client_turn_id";
    reason =
      (match J.opt_string j "reason" with
       | Some "replaced" -> Abort_replaced
       | Some "review_ended" -> Abort_review_ended
       | Some "budget_limited" -> Abort_budget_limited
       | _ -> Abort_interrupted);
    error =
      (match J.find "error" j with
       | Some (J.Object _ as e) -> Some (error_event_of_json e)
       | _ -> None);
    started_at = J.opt_int64 j "started_at";
    completed_at = J.opt_int64 j "completed_at";
    duration_ms = J.opt_int64 j "duration_ms";
  }

let private_session_event_payload_to_json = function
  | Private_recorded_item e ->
      J.obj
        [ ("RecordedItem", J.some (J.obj (raw_response_item_event_fields e))) ]
  | Private_turn_aborted e ->
      J.obj [ ("TurnAborted", J.some (J.obj (turn_aborted_event_fields e))) ]

let private_session_event_payload_of_json = function
  | J.Object [ ("RecordedItem", body) ] ->
      Private_recorded_item (raw_response_item_event_of_json body)
  | J.Object [ ("TurnAborted", body) ] ->
      Private_turn_aborted (turn_aborted_event_of_json body)
  | _ ->
      Private_turn_aborted
        {
          root_turn_id = None;
          turn_id = None;
          client_turn_id = None;
          reason = Abort_interrupted;
          error = None;
          started_at = None;
          completed_at = None;
          duration_ms = None;
        }

(* PrivateSessionEvent (protocol/src/protocol.rs) *)
type private_session_event = {
  thread_id : string;
  event : private_session_event_payload;
  extra : (string * J.t) list;
}
let private_session_event_fields (e : private_session_event) =
  [
    ("thread_id", J.some (J.String e.thread_id));
    ("event", J.some (private_session_event_payload_to_json e.event));
  ] @ List.map (fun (k, v) -> (k, J.some v)) e.extra
let private_session_event_of_json j : private_session_event =
  {
    thread_id = (match (Option.value (J.find "thread_id" j) ~default:J.Null) with J.String s -> s | _ -> "");
    event = private_session_event_payload_of_json (Option.value (J.find "event" j) ~default:J.Null);
    extra = extra_fields j [ "thread_id"; "event" ];
  }

(* ItemStartedEvent (protocol/src/protocol.rs) *)
type item_started_event = {
  thread_id : string;
  turn_id : string;
  item : Items.turn_item;
  started_at_ms : int64;
  extra : (string * J.t) list;
}
let item_started_event_fields (e : item_started_event) =
  [
    ("thread_id", J.some (J.String e.thread_id));
    ("turn_id", J.some (J.String e.turn_id));
    ("item", J.some (Items.turn_item_to_json e.item));
    ("started_at_ms", J.some (J.int64 e.started_at_ms));
  ] @ List.map (fun (k, v) -> (k, J.some v)) e.extra
let item_started_event_of_json j : item_started_event =
  {
    thread_id = (match (Option.value (J.find "thread_id" j) ~default:J.Null) with J.String s -> s | _ -> "");
    turn_id = (match (Option.value (J.find "turn_id" j) ~default:J.Null) with J.String s -> s | _ -> "");
    item = typed_or Items.turn_item_of_json j "item" (Items.Item_context_compaction { Items.cci_id = "" });
    started_at_ms = (match J.as_int64 (Option.value (J.find "started_at_ms" j) ~default:J.Null) with Some i -> i | None -> 0L);
    extra = extra_fields j [ "thread_id"; "turn_id"; "item"; "started_at_ms" ];
  }

(* ItemCompletedEvent (protocol/src/protocol.rs) *)
type item_completed_event = {
  thread_id : string;
  turn_id : string;
  item : Items.turn_item;
  content_token_count : int64 option;
  started_at_ms : int64 option;
  completed_at_ms : int64;
  extra : (string * J.t) list;
}
let item_completed_event_fields (e : item_completed_event) =
  [
    ("thread_id", J.some (J.String e.thread_id));
    ("turn_id", J.some (J.String e.turn_id));
    ("item", J.some (Items.turn_item_to_json e.item));
    ("content_token_count", J.opt (fun v -> J.int64 v) e.content_token_count);
    ("started_at_ms", J.opt (fun v -> J.int64 v) e.started_at_ms);
    ("completed_at_ms", J.some (J.int64 e.completed_at_ms));
  ] @ List.map (fun (k, v) -> (k, J.some v)) e.extra
let item_completed_event_of_json j : item_completed_event =
  {
    thread_id = (match (Option.value (J.find "thread_id" j) ~default:J.Null) with J.String s -> s | _ -> "");
    turn_id = (match (Option.value (J.find "turn_id" j) ~default:J.Null) with J.String s -> s | _ -> "");
    item = typed_or Items.turn_item_of_json j "item" (Items.Item_context_compaction { Items.cci_id = "" });
    content_token_count = (match J.find "content_token_count" j with None | Some J.Null -> None | Some v -> Some ((match J.as_int64 v with Some i -> i | None -> 0L)));
    started_at_ms = (match J.find "started_at_ms" j with None | Some J.Null -> None | Some v -> Some ((match J.as_int64 v with Some i -> i | None -> 0L)));
    completed_at_ms = (match J.as_int64 (Option.value (J.find "completed_at_ms" j) ~default:J.Null) with Some i -> i | None -> 0L);
    extra = extra_fields j [ "thread_id"; "turn_id"; "item"; "content_token_count"; "started_at_ms"; "completed_at_ms" ];
  }

(* Round 57 strict serde forms for item events: identity and
   the nested TurnItem are required (never fabricated), the
   completed timestamps / token count keep their upstream
   serde defaults only when absent, content_token_count is
   u64, duplicate known fields are errors. Total decoders
   above stay for other callers. *)
let item_started_event_of_json_result j =
  let ctx = "ItemStartedEvent" in
  let* () =
    no_duplicate_fields_r ctx j
      [ "type"; "thread_id"; "turn_id"; "item"; "started_at_ms" ]
  in
  let* thread_id = req_string_field_r ctx j "thread_id" in
  let* turn_id = req_string_field_r ctx j "turn_id" in
  let* item_json = req_typed_field_r ctx j "item" (fun v -> Ok v) in
  let* item = Items.turn_item_of_json item_json in
  let* started_at_ms = req_int64_field_r ctx j "started_at_ms" in
  Ok
    {
      thread_id;
      turn_id;
      item;
      started_at_ms;
      extra =
        extra_fields j [ "thread_id"; "turn_id"; "item"; "started_at_ms" ];
    }

let item_completed_event_of_json_result j =
  let ctx = "ItemCompletedEvent" in
  let* () =
    no_duplicate_fields_r ctx j
      [ "type"; "thread_id"; "turn_id"; "item"; "content_token_count";
        "started_at_ms"; "completed_at_ms" ]
  in
  let* thread_id = req_string_field_r ctx j "thread_id" in
  let* turn_id = req_string_field_r ctx j "turn_id" in
  let* item_json = req_typed_field_r ctx j "item" (fun v -> Ok v) in
  let* item = Items.turn_item_of_json item_json in
  let* content_token_count =
    default_opt_u64_field_r ctx j "content_token_count"
  in
  let* started_at_ms = default_opt_int64_field_r ctx j "started_at_ms" in
  let* completed_at_ms = default_int64_field_r ctx j "completed_at_ms" in
  Ok
    {
      thread_id;
      turn_id;
      item;
      content_token_count;
      started_at_ms;
      completed_at_ms;
      extra =
        extra_fields j
          [ "thread_id"; "turn_id"; "item"; "content_token_count";
            "started_at_ms"; "completed_at_ms" ];
    }

(* HookStartedEvent (protocol/src/protocol.rs) *)
type hook_started_event = {
  turn_id : string option;
  run : P.hook_run_summary;
  extra : (string * J.t) list;
}
let hook_started_event_fields (e : hook_started_event) =
  [
    ("turn_id", J.opt (fun v -> J.String v) e.turn_id);
    ("run", J.some (P.hook_run_summary_to_json e.run));
  ] @ List.map (fun (k, v) -> (k, J.some v)) e.extra
let hook_started_event_of_json j : hook_started_event =
  {
    turn_id = (match J.find "turn_id" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    run = typed_or P.hook_run_summary_of_json j "run" ({ P.hrs_builtin = false; P.hrs_id = ""; P.hrs_event_name = P.Hook_stop; P.hrs_handler_type = P.Hook_handler_command; P.hrs_execution_mode = P.Hook_sync; P.hrs_scope = P.Hook_scope_thread; P.hrs_source_path = ""; P.hrs_source = P.Hook_source_unknown; P.hrs_display_order = 0L; P.hrs_status = P.Hook_run_running; P.hrs_status_message = None; P.hrs_started_at = 0L; P.hrs_completed_at = None; P.hrs_duration_ms = None; P.hrs_entries = [] });
    extra = extra_fields j [ "turn_id"; "run" ];
  }

let hook_started_event_of_json_result j =
  let* () =
    no_duplicate_fields_r "HookStartedEvent" j [ "type"; "turn_id"; "run" ]
  in
  let* turn_id = default_opt_string_field_r "HookStartedEvent" j "turn_id" in
  let* run_json =
    match J.find "run" j with
    | Some v -> Ok v
    | None -> Error "HookStartedEvent: missing field `run`"
  in
  let* run = P.hook_run_summary_of_json run_json in
  Ok { turn_id; run; extra = extra_fields j [ "turn_id"; "run" ] }

(* HookCompletedEvent (protocol/src/protocol.rs) *)
type hook_completed_event = {
  turn_id : string option;
  run : P.hook_run_summary;
  extra : (string * J.t) list;
}
let hook_completed_event_fields (e : hook_completed_event) =
  [
    ("turn_id", J.opt (fun v -> J.String v) e.turn_id);
    ("run", J.some (P.hook_run_summary_to_json e.run));
  ] @ List.map (fun (k, v) -> (k, J.some v)) e.extra
let hook_completed_event_of_json j : hook_completed_event =
  {
    turn_id = (match J.find "turn_id" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    run = typed_or P.hook_run_summary_of_json j "run" ({ P.hrs_builtin = false; P.hrs_id = ""; P.hrs_event_name = P.Hook_stop; P.hrs_handler_type = P.Hook_handler_command; P.hrs_execution_mode = P.Hook_sync; P.hrs_scope = P.Hook_scope_thread; P.hrs_source_path = ""; P.hrs_source = P.Hook_source_unknown; P.hrs_display_order = 0L; P.hrs_status = P.Hook_run_running; P.hrs_status_message = None; P.hrs_started_at = 0L; P.hrs_completed_at = None; P.hrs_duration_ms = None; P.hrs_entries = [] });
    extra = extra_fields j [ "turn_id"; "run" ];
  }

let hook_completed_event_of_json_result j =
  let* () =
    no_duplicate_fields_r "HookCompletedEvent" j [ "type"; "turn_id"; "run" ]
  in
  let* turn_id =
    default_opt_string_field_r "HookCompletedEvent" j "turn_id"
  in
  let* run_json =
    match J.find "run" j with
    | Some v -> Ok v
    | None -> Error "HookCompletedEvent: missing field `run`"
  in
  let* run = P.hook_run_summary_of_json run_json in
  Ok { turn_id; run; extra = extra_fields j [ "turn_id"; "run" ] }

(* AgentMessageContentDeltaEvent (protocol/src/protocol.rs) *)
type agent_message_content_delta_event = {
  thread_id : string;
  turn_id : string;
  item_id : string;
  delta : string;
  content_format : Items.agent_message_format option; (* serde(skip) *)
  extra : (string * J.t) list;
}
let agent_message_content_delta_event_fields (e : agent_message_content_delta_event) =
  [
    ("thread_id", J.some (J.String e.thread_id));
    ("turn_id", J.some (J.String e.turn_id));
    ("item_id", J.some (J.String e.item_id));
    ("delta", J.some (J.String e.delta));
  ] @ List.map (fun (k, v) -> (k, J.some v)) e.extra
let agent_message_content_delta_event_of_json j : agent_message_content_delta_event =
  {
    thread_id = (match (Option.value (J.find "thread_id" j) ~default:J.Null) with J.String s -> s | _ -> "");
    turn_id = (match (Option.value (J.find "turn_id" j) ~default:J.Null) with J.String s -> s | _ -> "");
    item_id = (match (Option.value (J.find "item_id" j) ~default:J.Null) with J.String s -> s | _ -> "");
    delta = (match (Option.value (J.find "delta" j) ~default:J.Null) with J.String s -> s | _ -> "");
    content_format = None;
    extra = extra_fields j [ "thread_id"; "turn_id"; "item_id"; "delta" ];
  }

(* PlanDeltaEvent (protocol/src/protocol.rs) *)
type plan_delta_event = {
  thread_id : string;
  turn_id : string;
  item_id : string;
  delta : string;
  extra : (string * J.t) list;
}
let plan_delta_event_fields (e : plan_delta_event) =
  [
    ("thread_id", J.some (J.String e.thread_id));
    ("turn_id", J.some (J.String e.turn_id));
    ("item_id", J.some (J.String e.item_id));
    ("delta", J.some (J.String e.delta));
  ] @ List.map (fun (k, v) -> (k, J.some v)) e.extra
let plan_delta_event_of_json j : plan_delta_event =
  {
    thread_id = (match (Option.value (J.find "thread_id" j) ~default:J.Null) with J.String s -> s | _ -> "");
    turn_id = (match (Option.value (J.find "turn_id" j) ~default:J.Null) with J.String s -> s | _ -> "");
    item_id = (match (Option.value (J.find "item_id" j) ~default:J.Null) with J.String s -> s | _ -> "");
    delta = (match (Option.value (J.find "delta" j) ~default:J.Null) with J.String s -> s | _ -> "");
    extra = extra_fields j [ "thread_id"; "turn_id"; "item_id"; "delta" ];
  }

(* ReasoningContentDeltaEvent (protocol/src/protocol.rs) *)
type reasoning_content_delta_event = {
  thread_id : string;
  turn_id : string;
  item_id : string;
  delta : string;
  summary_index : int64;
  extra : (string * J.t) list;
}
let reasoning_content_delta_event_fields (e : reasoning_content_delta_event) =
  [
    ("thread_id", J.some (J.String e.thread_id));
    ("turn_id", J.some (J.String e.turn_id));
    ("item_id", J.some (J.String e.item_id));
    ("delta", J.some (J.String e.delta));
    ("summary_index", J.some (J.int64 e.summary_index));
  ] @ List.map (fun (k, v) -> (k, J.some v)) e.extra
let reasoning_content_delta_event_of_json j : reasoning_content_delta_event =
  {
    thread_id = (match (Option.value (J.find "thread_id" j) ~default:J.Null) with J.String s -> s | _ -> "");
    turn_id = (match (Option.value (J.find "turn_id" j) ~default:J.Null) with J.String s -> s | _ -> "");
    item_id = (match (Option.value (J.find "item_id" j) ~default:J.Null) with J.String s -> s | _ -> "");
    delta = (match (Option.value (J.find "delta" j) ~default:J.Null) with J.String s -> s | _ -> "");
    summary_index = (match J.as_int64 (Option.value (J.find "summary_index" j) ~default:J.Null) with Some i -> i | None -> 0L);
    extra = extra_fields j [ "thread_id"; "turn_id"; "item_id"; "delta"; "summary_index" ];
  }

(* ReasoningRawContentDeltaEvent (protocol/src/protocol.rs) *)
type reasoning_raw_content_delta_event = {
  thread_id : string;
  turn_id : string;
  item_id : string;
  delta : string;
  content_index : int64;
  extra : (string * J.t) list;
}
let reasoning_raw_content_delta_event_fields (e : reasoning_raw_content_delta_event) =
  [
    ("thread_id", J.some (J.String e.thread_id));
    ("turn_id", J.some (J.String e.turn_id));
    ("item_id", J.some (J.String e.item_id));
    ("delta", J.some (J.String e.delta));
    ("content_index", J.some (J.int64 e.content_index));
  ] @ List.map (fun (k, v) -> (k, J.some v)) e.extra
let reasoning_raw_content_delta_event_of_json j : reasoning_raw_content_delta_event =
  {
    thread_id = (match (Option.value (J.find "thread_id" j) ~default:J.Null) with J.String s -> s | _ -> "");
    turn_id = (match (Option.value (J.find "turn_id" j) ~default:J.Null) with J.String s -> s | _ -> "");
    item_id = (match (Option.value (J.find "item_id" j) ~default:J.Null) with J.String s -> s | _ -> "");
    delta = (match (Option.value (J.find "delta" j) ~default:J.Null) with J.String s -> s | _ -> "");
    content_index = (match J.as_int64 (Option.value (J.find "content_index" j) ~default:J.Null) with Some i -> i | None -> 0L);
    extra = extra_fields j [ "thread_id"; "turn_id"; "item_id"; "delta"; "content_index" ];
  }

(* CollabAgentSpawnBeginEvent (protocol/src/protocol.rs) *)
type collab_agent_spawn_begin_event = {
  call_id : string;
  started_at_ms : int64;
  sender_thread_id : string;
  prompt : string;
  model : string;
  reasoning_effort : Cfg.reasoning_effort;
  extra : (string * J.t) list;
}
let collab_agent_spawn_begin_event_fields (e : collab_agent_spawn_begin_event) =
  [
    ("call_id", J.some (J.String e.call_id));
    ("started_at_ms", J.some (J.int64 e.started_at_ms));
    ("sender_thread_id", J.some (J.String e.sender_thread_id));
    ("prompt", J.some (J.String e.prompt));
    ("model", J.some (J.String e.model));
    ("reasoning_effort", J.some (Cfg.reasoning_effort_to_json e.reasoning_effort));
  ] @ List.map (fun (k, v) -> (k, J.some v)) e.extra
let collab_agent_spawn_begin_event_of_json j : collab_agent_spawn_begin_event =
  {
    call_id = (match (Option.value (J.find "call_id" j) ~default:J.Null) with J.String s -> s | _ -> "");
    started_at_ms = (match J.as_int64 (Option.value (J.find "started_at_ms" j) ~default:J.Null) with Some i -> i | None -> 0L);
    sender_thread_id = (match (Option.value (J.find "sender_thread_id" j) ~default:J.Null) with J.String s -> s | _ -> "");
    prompt = (match (Option.value (J.find "prompt" j) ~default:J.Null) with J.String s -> s | _ -> "");
    model = (match (Option.value (J.find "model" j) ~default:J.Null) with J.String s -> s | _ -> "");
    reasoning_effort = typed_or Cfg.reasoning_effort_of_json j "reasoning_effort" Cfg.Effort_medium;
    extra = extra_fields j [ "call_id"; "started_at_ms"; "sender_thread_id"; "prompt"; "model"; "reasoning_effort" ];
  }

(* CollabAgentSpawnEndEvent (protocol/src/protocol.rs) *)
type collab_agent_spawn_end_event = {
  call_id : string;
  completed_at_ms : int64;
  sender_thread_id : string;
  new_thread_id : string option;
  new_agent_nickname : string option;
  new_agent_role : string option;
  prompt : string;
  model : string;
  reasoning_effort : Cfg.reasoning_effort;
  status : P.agent_status;
  extra : (string * J.t) list;
}
let collab_agent_spawn_end_event_fields (e : collab_agent_spawn_end_event) =
  [
    ("call_id", J.some (J.String e.call_id));
    ("completed_at_ms", J.some (J.int64 e.completed_at_ms));
    ("sender_thread_id", J.some (J.String e.sender_thread_id));
    ("new_thread_id", J.opt (fun v -> J.String v) e.new_thread_id);
    ("new_agent_nickname", J.opt (fun v -> J.String v) e.new_agent_nickname);
    ("new_agent_role", J.opt (fun v -> J.String v) e.new_agent_role);
    ("prompt", J.some (J.String e.prompt));
    ("model", J.some (J.String e.model));
    ("reasoning_effort", J.some (Cfg.reasoning_effort_to_json e.reasoning_effort));
    ("status", J.some (P.agent_status_to_json e.status));
  ] @ List.map (fun (k, v) -> (k, J.some v)) e.extra
let collab_agent_spawn_end_event_of_json j : collab_agent_spawn_end_event =
  {
    call_id = (match (Option.value (J.find "call_id" j) ~default:J.Null) with J.String s -> s | _ -> "");
    completed_at_ms = (match J.as_int64 (Option.value (J.find "completed_at_ms" j) ~default:J.Null) with Some i -> i | None -> 0L);
    sender_thread_id = (match (Option.value (J.find "sender_thread_id" j) ~default:J.Null) with J.String s -> s | _ -> "");
    new_thread_id = (match J.find "new_thread_id" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    new_agent_nickname = (match J.find "new_agent_nickname" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    new_agent_role = (match J.find "new_agent_role" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    prompt = (match (Option.value (J.find "prompt" j) ~default:J.Null) with J.String s -> s | _ -> "");
    model = (match (Option.value (J.find "model" j) ~default:J.Null) with J.String s -> s | _ -> "");
    reasoning_effort = typed_or Cfg.reasoning_effort_of_json j "reasoning_effort" Cfg.Effort_medium;
    status = typed_or P.agent_status_of_json j "status" P.Agent_pending_init;
    extra = extra_fields j [ "call_id"; "completed_at_ms"; "sender_thread_id"; "new_thread_id"; "new_agent_nickname"; "new_agent_role"; "prompt"; "model"; "reasoning_effort"; "status" ];
  }

(* CollabAgentInteractionBeginEvent (protocol/src/protocol.rs) *)
type collab_agent_interaction_begin_event = {
  call_id : string;
  started_at_ms : int64;
  sender_thread_id : string;
  receiver_thread_id : string;
  prompt : string;
  extra : (string * J.t) list;
}
let collab_agent_interaction_begin_event_fields (e : collab_agent_interaction_begin_event) =
  [
    ("call_id", J.some (J.String e.call_id));
    ("started_at_ms", J.some (J.int64 e.started_at_ms));
    ("sender_thread_id", J.some (J.String e.sender_thread_id));
    ("receiver_thread_id", J.some (J.String e.receiver_thread_id));
    ("prompt", J.some (J.String e.prompt));
  ] @ List.map (fun (k, v) -> (k, J.some v)) e.extra
let collab_agent_interaction_begin_event_of_json j : collab_agent_interaction_begin_event =
  {
    call_id = (match (Option.value (J.find "call_id" j) ~default:J.Null) with J.String s -> s | _ -> "");
    started_at_ms = (match J.as_int64 (Option.value (J.find "started_at_ms" j) ~default:J.Null) with Some i -> i | None -> 0L);
    sender_thread_id = (match (Option.value (J.find "sender_thread_id" j) ~default:J.Null) with J.String s -> s | _ -> "");
    receiver_thread_id = (match (Option.value (J.find "receiver_thread_id" j) ~default:J.Null) with J.String s -> s | _ -> "");
    prompt = (match (Option.value (J.find "prompt" j) ~default:J.Null) with J.String s -> s | _ -> "");
    extra = extra_fields j [ "call_id"; "started_at_ms"; "sender_thread_id"; "receiver_thread_id"; "prompt" ];
  }

(* CollabAgentInteractionEndEvent (protocol/src/protocol.rs) *)
type collab_agent_interaction_end_event = {
  call_id : string;
  completed_at_ms : int64;
  sender_thread_id : string;
  receiver_thread_id : string;
  receiver_agent_nickname : string option;
  receiver_agent_role : string option;
  prompt : string;
  status : P.agent_status;
  extra : (string * J.t) list;
}
let collab_agent_interaction_end_event_fields (e : collab_agent_interaction_end_event) =
  [
    ("call_id", J.some (J.String e.call_id));
    ("completed_at_ms", J.some (J.int64 e.completed_at_ms));
    ("sender_thread_id", J.some (J.String e.sender_thread_id));
    ("receiver_thread_id", J.some (J.String e.receiver_thread_id));
    ("receiver_agent_nickname", J.opt (fun v -> J.String v) e.receiver_agent_nickname);
    ("receiver_agent_role", J.opt (fun v -> J.String v) e.receiver_agent_role);
    ("prompt", J.some (J.String e.prompt));
    ("status", J.some (P.agent_status_to_json e.status));
  ] @ List.map (fun (k, v) -> (k, J.some v)) e.extra
let collab_agent_interaction_end_event_of_json j : collab_agent_interaction_end_event =
  {
    call_id = (match (Option.value (J.find "call_id" j) ~default:J.Null) with J.String s -> s | _ -> "");
    completed_at_ms = (match J.as_int64 (Option.value (J.find "completed_at_ms" j) ~default:J.Null) with Some i -> i | None -> 0L);
    sender_thread_id = (match (Option.value (J.find "sender_thread_id" j) ~default:J.Null) with J.String s -> s | _ -> "");
    receiver_thread_id = (match (Option.value (J.find "receiver_thread_id" j) ~default:J.Null) with J.String s -> s | _ -> "");
    receiver_agent_nickname = (match J.find "receiver_agent_nickname" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    receiver_agent_role = (match J.find "receiver_agent_role" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    prompt = (match (Option.value (J.find "prompt" j) ~default:J.Null) with J.String s -> s | _ -> "");
    status = typed_or P.agent_status_of_json j "status" P.Agent_pending_init;
    extra = extra_fields j [ "call_id"; "completed_at_ms"; "sender_thread_id"; "receiver_thread_id"; "receiver_agent_nickname"; "receiver_agent_role"; "prompt"; "status" ];
  }

(* CollabWaitingBeginEvent (protocol/src/protocol.rs) *)
type collab_waiting_begin_event = {
  started_at_ms : int64;
  sender_thread_id : string;
  receiver_thread_ids : string list;
  receiver_agents : P.collab_agent_ref list;
  call_id : string;
  extra : (string * J.t) list;
}
let collab_waiting_begin_event_fields (e : collab_waiting_begin_event) =
  [
    ("started_at_ms", J.some (J.int64 e.started_at_ms));
    ("sender_thread_id", J.some (J.String e.sender_thread_id));
    ("receiver_thread_ids", J.some (J.Array (List.map (fun v -> J.String v) e.receiver_thread_ids)));
    ("receiver_agents", if e.receiver_agents = [] then None else Some (J.Array (List.map P.collab_agent_ref_to_json e.receiver_agents)));
    ("call_id", J.some (J.String e.call_id));
  ] @ List.map (fun (k, v) -> (k, J.some v)) e.extra
let collab_waiting_begin_event_of_json j : collab_waiting_begin_event =
  {
    started_at_ms = (match J.as_int64 (Option.value (J.find "started_at_ms" j) ~default:J.Null) with Some i -> i | None -> 0L);
    sender_thread_id = (match (Option.value (J.find "sender_thread_id" j) ~default:J.Null) with J.String s -> s | _ -> "");
    receiver_thread_ids = List.map (fun v -> (match v with J.String s -> s | _ -> "")) (J.array_or j "receiver_thread_ids");
    receiver_agents = P.list_map P.collab_agent_ref_of_json j "receiver_agents";
    call_id = (match (Option.value (J.find "call_id" j) ~default:J.Null) with J.String s -> s | _ -> "");
    extra = extra_fields j [ "started_at_ms"; "sender_thread_id"; "receiver_thread_ids"; "receiver_agents"; "call_id" ];
  }

(* CollabWaitingEndEvent (protocol/src/protocol.rs) *)
type collab_waiting_end_event = {
  sender_thread_id : string;
  call_id : string;
  completed_at_ms : int64;
  agent_statuses : P.collab_agent_status_entry list;
  statuses : P.agent_statuses;
  extra : (string * J.t) list;
}
let collab_waiting_end_event_fields (e : collab_waiting_end_event) =
  [
    ("sender_thread_id", J.some (J.String e.sender_thread_id));
    ("call_id", J.some (J.String e.call_id));
    ("completed_at_ms", J.some (J.int64 e.completed_at_ms));
    ("agent_statuses", if e.agent_statuses = [] then None else Some (J.Array (List.map P.collab_agent_status_entry_to_json e.agent_statuses)));
    ("statuses", J.some (P.agent_statuses_to_json e.statuses));
  ] @ List.map (fun (k, v) -> (k, J.some v)) e.extra
let collab_waiting_end_event_of_json j : collab_waiting_end_event =
  {
    sender_thread_id = (match (Option.value (J.find "sender_thread_id" j) ~default:J.Null) with J.String s -> s | _ -> "");
    call_id = (match (Option.value (J.find "call_id" j) ~default:J.Null) with J.String s -> s | _ -> "");
    completed_at_ms = (match J.as_int64 (Option.value (J.find "completed_at_ms" j) ~default:J.Null) with Some i -> i | None -> 0L);
    agent_statuses = P.list_map P.collab_agent_status_entry_of_json j "agent_statuses";
    statuses =
      (match
         P.agent_statuses_of_json
           (Option.value (J.find "statuses" j) ~default:(J.Object []))
       with
       | Ok statuses -> statuses
       | Error _ -> []);
    extra = extra_fields j [ "sender_thread_id"; "call_id"; "completed_at_ms"; "agent_statuses"; "statuses" ];
  }

(* CollabCloseBeginEvent (protocol/src/protocol.rs) *)
type collab_close_begin_event = {
  call_id : string;
  started_at_ms : int64;
  sender_thread_id : string;
  receiver_thread_id : string;
  extra : (string * J.t) list;
}
let collab_close_begin_event_fields (e : collab_close_begin_event) =
  [
    ("call_id", J.some (J.String e.call_id));
    ("started_at_ms", J.some (J.int64 e.started_at_ms));
    ("sender_thread_id", J.some (J.String e.sender_thread_id));
    ("receiver_thread_id", J.some (J.String e.receiver_thread_id));
  ] @ List.map (fun (k, v) -> (k, J.some v)) e.extra
let collab_close_begin_event_of_json j : collab_close_begin_event =
  {
    call_id = (match (Option.value (J.find "call_id" j) ~default:J.Null) with J.String s -> s | _ -> "");
    started_at_ms = (match J.as_int64 (Option.value (J.find "started_at_ms" j) ~default:J.Null) with Some i -> i | None -> 0L);
    sender_thread_id = (match (Option.value (J.find "sender_thread_id" j) ~default:J.Null) with J.String s -> s | _ -> "");
    receiver_thread_id = (match (Option.value (J.find "receiver_thread_id" j) ~default:J.Null) with J.String s -> s | _ -> "");
    extra = extra_fields j [ "call_id"; "started_at_ms"; "sender_thread_id"; "receiver_thread_id" ];
  }

(* CollabCloseEndEvent (protocol/src/protocol.rs) *)
type collab_close_end_event = {
  call_id : string;
  completed_at_ms : int64;
  sender_thread_id : string;
  receiver_thread_id : string;
  receiver_agent_nickname : string option;
  receiver_agent_role : string option;
  status : P.agent_status;
  extra : (string * J.t) list;
}
let collab_close_end_event_fields (e : collab_close_end_event) =
  [
    ("call_id", J.some (J.String e.call_id));
    ("completed_at_ms", J.some (J.int64 e.completed_at_ms));
    ("sender_thread_id", J.some (J.String e.sender_thread_id));
    ("receiver_thread_id", J.some (J.String e.receiver_thread_id));
    ("receiver_agent_nickname", J.opt (fun v -> J.String v) e.receiver_agent_nickname);
    ("receiver_agent_role", J.opt (fun v -> J.String v) e.receiver_agent_role);
    ("status", J.some (P.agent_status_to_json e.status));
  ] @ List.map (fun (k, v) -> (k, J.some v)) e.extra
let collab_close_end_event_of_json j : collab_close_end_event =
  {
    call_id = (match (Option.value (J.find "call_id" j) ~default:J.Null) with J.String s -> s | _ -> "");
    completed_at_ms = (match J.as_int64 (Option.value (J.find "completed_at_ms" j) ~default:J.Null) with Some i -> i | None -> 0L);
    sender_thread_id = (match (Option.value (J.find "sender_thread_id" j) ~default:J.Null) with J.String s -> s | _ -> "");
    receiver_thread_id = (match (Option.value (J.find "receiver_thread_id" j) ~default:J.Null) with J.String s -> s | _ -> "");
    receiver_agent_nickname = (match J.find "receiver_agent_nickname" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    receiver_agent_role = (match J.find "receiver_agent_role" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    status = typed_or P.agent_status_of_json j "status" P.Agent_pending_init;
    extra = extra_fields j [ "call_id"; "completed_at_ms"; "sender_thread_id"; "receiver_thread_id"; "receiver_agent_nickname"; "receiver_agent_role"; "status" ];
  }

(* CollabResumeBeginEvent (protocol/src/protocol.rs) *)
type collab_resume_begin_event = {
  call_id : string;
  started_at_ms : int64;
  sender_thread_id : string;
  receiver_thread_id : string;
  receiver_agent_nickname : string option;
  receiver_agent_role : string option;
  extra : (string * J.t) list;
}
let collab_resume_begin_event_fields (e : collab_resume_begin_event) =
  [
    ("call_id", J.some (J.String e.call_id));
    ("started_at_ms", J.some (J.int64 e.started_at_ms));
    ("sender_thread_id", J.some (J.String e.sender_thread_id));
    ("receiver_thread_id", J.some (J.String e.receiver_thread_id));
    ("receiver_agent_nickname", J.opt (fun v -> J.String v) e.receiver_agent_nickname);
    ("receiver_agent_role", J.opt (fun v -> J.String v) e.receiver_agent_role);
  ] @ List.map (fun (k, v) -> (k, J.some v)) e.extra
let collab_resume_begin_event_of_json j : collab_resume_begin_event =
  {
    call_id = (match (Option.value (J.find "call_id" j) ~default:J.Null) with J.String s -> s | _ -> "");
    started_at_ms = (match J.as_int64 (Option.value (J.find "started_at_ms" j) ~default:J.Null) with Some i -> i | None -> 0L);
    sender_thread_id = (match (Option.value (J.find "sender_thread_id" j) ~default:J.Null) with J.String s -> s | _ -> "");
    receiver_thread_id = (match (Option.value (J.find "receiver_thread_id" j) ~default:J.Null) with J.String s -> s | _ -> "");
    receiver_agent_nickname = (match J.find "receiver_agent_nickname" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    receiver_agent_role = (match J.find "receiver_agent_role" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    extra = extra_fields j [ "call_id"; "started_at_ms"; "sender_thread_id"; "receiver_thread_id"; "receiver_agent_nickname"; "receiver_agent_role" ];
  }

(* CollabResumeEndEvent (protocol/src/protocol.rs) *)
type collab_resume_end_event = {
  call_id : string;
  completed_at_ms : int64;
  sender_thread_id : string;
  receiver_thread_id : string;
  receiver_agent_nickname : string option;
  receiver_agent_role : string option;
  status : P.agent_status;
  extra : (string * J.t) list;
}
let collab_resume_end_event_fields (e : collab_resume_end_event) =
  [
    ("call_id", J.some (J.String e.call_id));
    ("completed_at_ms", J.some (J.int64 e.completed_at_ms));
    ("sender_thread_id", J.some (J.String e.sender_thread_id));
    ("receiver_thread_id", J.some (J.String e.receiver_thread_id));
    ("receiver_agent_nickname", J.opt (fun v -> J.String v) e.receiver_agent_nickname);
    ("receiver_agent_role", J.opt (fun v -> J.String v) e.receiver_agent_role);
    ("status", J.some (P.agent_status_to_json e.status));
  ] @ List.map (fun (k, v) -> (k, J.some v)) e.extra
let collab_resume_end_event_of_json j : collab_resume_end_event =
  {
    call_id = (match (Option.value (J.find "call_id" j) ~default:J.Null) with J.String s -> s | _ -> "");
    completed_at_ms = (match J.as_int64 (Option.value (J.find "completed_at_ms" j) ~default:J.Null) with Some i -> i | None -> 0L);
    sender_thread_id = (match (Option.value (J.find "sender_thread_id" j) ~default:J.Null) with J.String s -> s | _ -> "");
    receiver_thread_id = (match (Option.value (J.find "receiver_thread_id" j) ~default:J.Null) with J.String s -> s | _ -> "");
    receiver_agent_nickname = (match J.find "receiver_agent_nickname" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    receiver_agent_role = (match J.find "receiver_agent_role" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    status = typed_or P.agent_status_of_json j "status" P.Agent_pending_init;
    extra = extra_fields j [ "call_id"; "completed_at_ms"; "sender_thread_id"; "receiver_thread_id"; "receiver_agent_nickname"; "receiver_agent_role"; "status" ];
  }

(* SubAgentActivityEvent (protocol/src/protocol.rs) *)
type sub_agent_activity_event = {
  model : string option;
  reasoning_effort : Cfg.reasoning_effort option;
  event_id : string;
  occurred_at_ms : int64;
  agent_thread_id : string;
  agent_path : string;
  kind : P.sub_agent_activity_kind;
  extra : (string * J.t) list;
}
let sub_agent_activity_event_fields (e : sub_agent_activity_event) =
  [
    ("model", J.opt (fun v -> J.String v) e.model);
    ("reasoning_effort", J.some (opt_or_null Cfg.reasoning_effort_to_json e.reasoning_effort));
    ("event_id", J.some (J.String e.event_id));
    ("occurred_at_ms", J.some (J.int64 e.occurred_at_ms));
    ("agent_thread_id", J.some (J.String e.agent_thread_id));
    ("agent_path", J.some (J.String e.agent_path));
    ("kind", J.some (J.String (P.sub_agent_activity_kind_to_string e.kind)));
  ] @ List.map (fun (k, v) -> (k, J.some v)) e.extra
let sub_agent_activity_event_of_json j : sub_agent_activity_event =
  {
    model = (match J.find "model" j with None | Some J.Null -> None | Some v -> Some ((match v with J.String s -> s | _ -> "")));
    reasoning_effort = P.opt_map Cfg.reasoning_effort_of_json j "reasoning_effort";
    event_id = (match (Option.value (J.find "event_id" j) ~default:J.Null) with J.String s -> s | _ -> "");
    occurred_at_ms = (match J.as_int64 (Option.value (J.find "occurred_at_ms" j) ~default:J.Null) with Some i -> i | None -> 0L);
    agent_thread_id = (match (Option.value (J.find "agent_thread_id" j) ~default:J.Null) with J.String s -> s | _ -> "");
    agent_path = (match (Option.value (J.find "agent_path" j) ~default:J.Null) with J.String s -> s | _ -> "");
    kind = enum_or P.sub_agent_activity_kind_of_string j "kind" P.Sub_agent_started;
    extra = extra_fields j [ "model"; "reasoning_effort"; "event_id"; "occurred_at_ms"; "agent_thread_id"; "agent_path"; "kind" ];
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
  | Plan_update_event of P.update_plan_args
  | Turn_aborted_event of turn_aborted_event
  | Shutdown_complete_event
  | Network_approval_resolved_event of { approval_id : string }
      (* serde(skip) upstream: in-process only *)
  | Permission_reply_error_event of { message : string }
      (* serde(skip) upstream: in-process only *)
  | AuthRecoveryStarted_event of auth_recovery_event
  | AuthRecoveryCompleted_event of auth_recovery_event
  | RealtimeConversationStarted_event of realtime_conversation_started_event
  | RealtimeConversationRealtime_event of realtime_conversation_realtime_event
  | RealtimeConversationClosed_event of realtime_conversation_closed_event
  | RealtimeConversationSdp_event of realtime_conversation_sdp_event
  | ModelReroute_event of model_reroute_event
  | ModelVerification_event of model_verification_event
  | TurnModerationMetadata_event of turn_moderation_metadata_event
  | SafetyBuffering_event of safety_buffering_event
  | ThreadSettingsApplied_event of thread_settings_applied_event
  | EnvironmentConnected_event of environment_connection_event
  | EnvironmentDisconnected_event of environment_connection_event
  | ThreadGoalUpdated_event of thread_goal_updated_event
  | ThreadQueueChanged_event of thread_queue_changed_event
  | McpStartupUpdate_event of mcp_startup_update_event
  | McpStartupComplete_event of mcp_startup_complete_event
  | McpToolCallBegin_event of mcp_tool_call_begin_event
  | McpToolCallProgress_event of mcp_tool_call_progress_event
  | McpToolCallEnd_event of mcp_tool_call_end_event
  | WebSearchBegin_event of web_search_begin_event
  | WebSearchEnd_event of web_search_end_event
  | ImageGenerationBegin_event of image_generation_begin_event
  | ImageGenerationEnd_event of image_generation_end_event
  | ExecCommandBegin_event of exec_command_begin_event
  | ExecCommandOutputDelta_event of exec_command_output_delta_event
  | TerminalInteraction_event of terminal_interaction_event
  | ExecCommandEnd_event of exec_command_end_event
  | ViewImageToolCall_event of view_image_tool_call_event
  | RequestPermissions_event of request_permissions_event
  | RequestUserInput_event of request_user_input_event
  | DynamicToolCallRequest_event of dynamic_tool_call_request
  | DynamicToolCallResponse_event of dynamic_tool_call_response_event
  | ElicitationRequest_event of elicitation_request_event
  | ElicitationAbandoned_event of elicitation_abandoned_event
  | GuardianAssessment_event of guardian_assessment_event
  | DeprecationNotice_event of deprecation_notice_event
  | StreamError_event of stream_error_event
  | PatchApplyBegin_event of patch_apply_begin_event
  | PatchApplyUpdated_event of patch_apply_updated_event
  | PatchApplyEnd_event of patch_apply_end_event
  | TurnDiff_event of turn_diff_event
  | RealtimeConversationListVoicesResponse_event of realtime_conversation_list_voices_response_event
  | EnteredReviewMode_event of entered_review_mode_event
  | ExitedReviewMode_event of exited_review_mode_event
  | RawResponseItem_event of raw_response_item_event
  | RawResponseCompleted_event of raw_response_completed_event
  | PrivateSessionEvent_event of private_session_event
  | ItemStarted_event of item_started_event
  | ItemCompleted_event of item_completed_event
  | HookStarted_event of hook_started_event
  | HookCompleted_event of hook_completed_event
  | AgentMessageContentDelta_event of agent_message_content_delta_event
  | PlanDelta_event of plan_delta_event
  | ReasoningContentDelta_event of reasoning_content_delta_event
  | ReasoningRawContentDelta_event of reasoning_raw_content_delta_event
  | CollabAgentSpawnBegin_event of collab_agent_spawn_begin_event
  | CollabAgentSpawnEnd_event of collab_agent_spawn_end_event
  | CollabAgentInteractionBegin_event of collab_agent_interaction_begin_event
  | CollabAgentInteractionEnd_event of collab_agent_interaction_end_event
  | CollabWaitingBegin_event of collab_waiting_begin_event
  | CollabWaitingEnd_event of collab_waiting_end_event
  | CollabCloseBegin_event of collab_close_begin_event
  | CollabCloseEnd_event of collab_close_end_event
  | CollabResumeBegin_event of collab_resume_begin_event
  | CollabResumeEnd_event of collab_resume_end_event
  | SubAgentActivity_event of sub_agent_activity_event
  | Raw_event of J.t (* unknown future tag, lossless *)

let with_type tag fields = J.obj (("type", J.some (J.String tag)) :: fields)

let event_msg_to_json = function
  | Error_event e ->
      with_type "error"
        [
          ("message", J.some (J.String e.message));
          ( "codex_error_info",
            J.some (opt_or_null P.codex_error_info_to_json e.codex_error_info) );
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
          ("turn_attribution", J.opt turn_attribution_to_json e.turn_attribution);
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
           ("moderation", J.opt Items.targeted_answer_moderation_to_json e.moderation);
           ("message", J.some (J.String e.message));
           ( "phase",
             J.some
               (opt_or_null
                  (fun p -> J.String (Models.message_phase_to_string p))
                  e.phase) );
           ( "memory_citation",
             J.some (opt_or_null P.memory_citation_to_json e.memory_citation) );
           ( "delivery",
             J.opt
               (fun d -> J.String (Items.agent_message_delivery_to_string d))
               e.delivery );
           ( "questions",
             J.opt
               (fun xs ->
                 J.Array (List.map Items.async_user_input_question_to_json xs))
               e.questions );
           ( "file_environment",
             J.opt Items.message_file_environment_to_json e.file_environment );
         ]
         @ List.map (fun (k, v) -> (k, J.some v)) e.extra)
  | User_message_event e ->
      let details_field key xs =
        ( key,
          if xs = [] then None
          else
            Some
              (J.Array
                 (List.map
                    (function
                      | None -> J.Null
                      | Some d -> J.String (Models.image_detail_to_string d))
                    xs)) )
      in
      with_type "user_message"
        ([
           opt_str "client_id" e.client_id;
           ("message", J.some (J.String e.message));
           ( "images",
             J.opt (fun xs -> J.Array (List.map (fun s -> J.String s) xs)) e.images );
           details_field "image_details" e.image_details;
           ( "file_ids",
             J.opt (fun xs -> J.Array (List.map (fun s -> J.String s) xs)) e.file_ids );
           details_field "file_id_details" e.file_id_details;
           ( "image_order",
             if e.image_order = [] then None
             else
               Some
                 (J.Array
                    (List.map
                       (fun k -> J.String (P.user_message_image_kind_to_string k))
                       e.image_order)) );
           ( "local_images",
             J.some (J.Array (List.map (fun s -> J.String s) e.local_images)) );
           details_field "local_image_details" e.local_image_details;
           ( "audio",
             J.opt (fun xs -> J.Array (List.map (fun s -> J.String s) xs)) e.audio );
           ( "audio_references",
             J.opt
               (fun xs ->
                 J.Array
                   (List.map
                      (fun r -> J.obj (Models.audio_reference_fields r))
                      xs))
               e.audio_references );
           ( "audio_order",
             if e.audio_order = [] then None
             else
               Some
                 (J.Array
                    (List.map
                       (fun k -> J.String (P.user_message_audio_kind_to_string k))
                       e.audio_order)) );
           ( "local_audio",
             J.some (J.Array (List.map (fun s -> J.String s) e.local_audio)) );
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
           ("model_provider_id", J.some (J.String e.model_provider_id));
           opt_str "service_tier" e.service_tier;
           ("approval_policy", J.some (Cfg.ask_for_approval_to_json e.approval_policy));
           ( "approvals_reviewer",
             J.some (Cfg.approvals_reviewer_to_json e.approvals_reviewer) );
           ( "permission_profile",
             J.some (Models.permission_profile_to_json e.permission_profile) );
           ( "active_permission_profile",
             J.opt Models.active_permission_profile_to_json
               e.active_permission_profile );
           ("cwd", J.some (J.String e.cwd));
           ( "reasoning_effort",
             J.opt Cfg.reasoning_effort_to_json e.reasoning_effort );
           ( "network_proxy",
             J.opt P.session_network_proxy_runtime_to_json e.network_proxy );
           opt_str "rollout_path" e.rollout_path;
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
  | Plan_update_event args -> (
      match P.update_plan_args_to_json args with
      | J.Object fields ->
          (* explanation always emitted upstream, null when None *)
          J.Object (("type", J.String "plan_update") :: fields)
      | other -> other)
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
  | Network_approval_resolved_event { approval_id } ->
      with_type "network_approval_resolved"
        [ ("approval_id", J.some (J.String approval_id)) ]
  | Permission_reply_error_event { message } ->
      with_type "permission_reply_error"
        [ ("message", J.some (J.String message)) ]
  | AuthRecoveryStarted_event e -> with_type "auth_recovery_started" (auth_recovery_event_fields e)
  | AuthRecoveryCompleted_event e -> with_type "auth_recovery_completed" (auth_recovery_event_fields e)
  | RealtimeConversationStarted_event e -> with_type "realtime_conversation_started" (realtime_conversation_started_event_fields e)
  | RealtimeConversationRealtime_event e -> with_type "realtime_conversation_realtime" (realtime_conversation_realtime_event_fields e)
  | RealtimeConversationClosed_event e -> with_type "realtime_conversation_closed" (realtime_conversation_closed_event_fields e)
  | RealtimeConversationSdp_event e -> with_type "realtime_conversation_sdp" (realtime_conversation_sdp_event_fields e)
  | ModelReroute_event e -> with_type "model_reroute" (model_reroute_event_fields e)
  | ModelVerification_event e -> with_type "model_verification" (model_verification_event_fields e)
  | TurnModerationMetadata_event e -> with_type "turn_moderation_metadata" (turn_moderation_metadata_event_fields e)
  | SafetyBuffering_event e -> with_type "safety_buffering" (safety_buffering_event_fields e)
  | ThreadSettingsApplied_event e -> with_type "thread_settings_applied" (thread_settings_applied_event_fields e)
  | EnvironmentConnected_event e -> with_type "environment_connected" (environment_connection_event_fields e)
  | EnvironmentDisconnected_event e -> with_type "environment_disconnected" (environment_connection_event_fields e)
  | ThreadGoalUpdated_event e -> with_type "thread_goal_updated" (thread_goal_updated_event_fields e)
  | ThreadQueueChanged_event e -> with_type "thread_queue_changed" (thread_queue_changed_event_fields e)
  | McpStartupUpdate_event e -> with_type "mcp_startup_update" (mcp_startup_update_event_fields e)
  | McpStartupComplete_event e -> with_type "mcp_startup_complete" (mcp_startup_complete_event_fields e)
  | McpToolCallBegin_event e -> with_type "mcp_tool_call_begin" (mcp_tool_call_begin_event_fields e)
  | McpToolCallProgress_event e -> with_type "mcp_tool_call_progress" (mcp_tool_call_progress_event_fields e)
  | McpToolCallEnd_event e -> with_type "mcp_tool_call_end" (mcp_tool_call_end_event_fields e)
  | WebSearchBegin_event e -> with_type "web_search_begin" (web_search_begin_event_fields e)
  | WebSearchEnd_event e -> with_type "web_search_end" (web_search_end_event_fields e)
  | ImageGenerationBegin_event e -> with_type "image_generation_begin" (image_generation_begin_event_fields e)
  | ImageGenerationEnd_event e -> with_type "image_generation_end" (image_generation_end_event_fields e)
  | ExecCommandBegin_event e -> with_type "exec_command_begin" (exec_command_begin_event_fields e)
  | ExecCommandOutputDelta_event e -> with_type "exec_command_output_delta" (exec_command_output_delta_event_fields e)
  | TerminalInteraction_event e -> with_type "terminal_interaction" (terminal_interaction_event_fields e)
  | ExecCommandEnd_event e -> with_type "exec_command_end" (exec_command_end_event_fields e)
  | ViewImageToolCall_event e -> with_type "view_image_tool_call" (view_image_tool_call_event_fields e)
  | RequestPermissions_event e -> with_type "request_permissions" (request_permissions_event_fields e)
  | RequestUserInput_event e -> with_type "request_user_input" (request_user_input_event_fields e)
  | DynamicToolCallRequest_event e -> with_type "dynamic_tool_call_request" (dynamic_tool_call_request_fields e)
  | DynamicToolCallResponse_event e -> with_type "dynamic_tool_call_response" (dynamic_tool_call_response_event_fields e)
  | ElicitationRequest_event e -> with_type "elicitation_request" (elicitation_request_event_fields e)
  | ElicitationAbandoned_event e -> with_type "elicitation_abandoned" (elicitation_abandoned_event_fields e)
  | GuardianAssessment_event e -> with_type "guardian_assessment" (guardian_assessment_event_fields e)
  | DeprecationNotice_event e -> with_type "deprecation_notice" (deprecation_notice_event_fields e)
  | StreamError_event e -> with_type "stream_error" (stream_error_event_fields e)
  | PatchApplyBegin_event e -> with_type "patch_apply_begin" (patch_apply_begin_event_fields e)
  | PatchApplyUpdated_event e -> with_type "patch_apply_updated" (patch_apply_updated_event_fields e)
  | PatchApplyEnd_event e -> with_type "patch_apply_end" (patch_apply_end_event_fields e)
  | TurnDiff_event e -> with_type "turn_diff" (turn_diff_event_fields e)
  | RealtimeConversationListVoicesResponse_event e -> with_type "realtime_conversation_list_voices_response" (realtime_conversation_list_voices_response_event_fields e)
  | EnteredReviewMode_event e -> with_type "entered_review_mode" (entered_review_mode_event_fields e)
  | ExitedReviewMode_event e -> with_type "exited_review_mode" (exited_review_mode_event_fields e)
  | RawResponseItem_event e -> with_type "raw_response_item" (raw_response_item_event_fields e)
  | RawResponseCompleted_event e -> with_type "raw_response_completed" (raw_response_completed_event_fields e)
  | PrivateSessionEvent_event e -> with_type "private_session_event" (private_session_event_fields e)
  | ItemStarted_event e -> with_type "item_started" (item_started_event_fields e)
  | ItemCompleted_event e -> with_type "item_completed" (item_completed_event_fields e)
  | HookStarted_event e -> with_type "hook_started" (hook_started_event_fields e)
  | HookCompleted_event e -> with_type "hook_completed" (hook_completed_event_fields e)
  | AgentMessageContentDelta_event e -> with_type "agent_message_content_delta" (agent_message_content_delta_event_fields e)
  | PlanDelta_event e -> with_type "plan_delta" (plan_delta_event_fields e)
  | ReasoningContentDelta_event e -> with_type "reasoning_content_delta" (reasoning_content_delta_event_fields e)
  | ReasoningRawContentDelta_event e -> with_type "reasoning_raw_content_delta" (reasoning_raw_content_delta_event_fields e)
  | CollabAgentSpawnBegin_event e -> with_type "collab_agent_spawn_begin" (collab_agent_spawn_begin_event_fields e)
  | CollabAgentSpawnEnd_event e -> with_type "collab_agent_spawn_end" (collab_agent_spawn_end_event_fields e)
  | CollabAgentInteractionBegin_event e -> with_type "collab_agent_interaction_begin" (collab_agent_interaction_begin_event_fields e)
  | CollabAgentInteractionEnd_event e -> with_type "collab_agent_interaction_end" (collab_agent_interaction_end_event_fields e)
  | CollabWaitingBegin_event e -> with_type "collab_waiting_begin" (collab_waiting_begin_event_fields e)
  | CollabWaitingEnd_event e -> with_type "collab_waiting_end" (collab_waiting_end_event_fields e)
  | CollabCloseBegin_event e -> with_type "collab_close_begin" (collab_close_begin_event_fields e)
  | CollabCloseEnd_event e -> with_type "collab_close_end" (collab_close_end_event_fields e)
  | CollabResumeBegin_event e -> with_type "collab_resume_begin" (collab_resume_begin_event_fields e)
  | CollabResumeEnd_event e -> with_type "collab_resume_end" (collab_resume_end_event_fields e)
  | SubAgentActivity_event e -> with_type "sub_agent_activity" (sub_agent_activity_event_fields e)
  | Raw_event raw -> raw

(* Round 61 strict forms (protocol.rs collab end / waiting
   events, superseding the round-52 status-only checks):
   required identity / prompt / model fields and enum
   spellings are serde-strict, upstream serde(default)
   timestamps and Option nickname / role fields stay
   defaulted, new_thread_id is a required Option (absence
   errors, null is None), receiver_thread_ids is a
   required Vec, receiver_agents / agent_statuses keep
   their Vec defaults with strict elements. *)
let collab_end_common_fields_r ctx j extra_keys =
  let* () =
    no_duplicate_fields_r ctx j
      ([ "type"; "call_id"; "completed_at_ms"; "sender_thread_id";
         "receiver_thread_id"; "receiver_agent_nickname";
         "receiver_agent_role"; "status" ]
      @ extra_keys)
  in
  let* _ = req_string_field_r ctx j "call_id" in
  let* _ = default_int64_field_r ctx j "completed_at_ms" in
  let* _ = req_string_field_r ctx j "sender_thread_id" in
  let* _ = req_string_field_r ctx j "receiver_thread_id" in
  let* _ = default_opt_string_field_r ctx j "receiver_agent_nickname" in
  let* _ = default_opt_string_field_r ctx j "receiver_agent_role" in
  collab_status_field_r ctx j

let collab_agent_spawn_end_event_of_json_result j =
  let ctx = "collab_agent_spawn_end" in
  let* () =
    no_duplicate_fields_r ctx j
      [ "type"; "call_id"; "completed_at_ms"; "sender_thread_id";
        "new_thread_id"; "new_agent_nickname"; "new_agent_role";
        "prompt"; "model"; "reasoning_effort"; "status" ]
  in
  let* _ = req_string_field_r ctx j "call_id" in
  let* _ = default_int64_field_r ctx j "completed_at_ms" in
  let* _ = req_string_field_r ctx j "sender_thread_id" in
  let* _ = req_opt_string_field_r ctx j "new_thread_id" in
  let* _ = default_opt_string_field_r ctx j "new_agent_nickname" in
  let* _ = default_opt_string_field_r ctx j "new_agent_role" in
  let* _ = req_string_field_r ctx j "prompt" in
  let* _ = req_string_field_r ctx j "model" in
  let* _ =
    req_typed_field_r ctx j "reasoning_effort" Cfg.reasoning_effort_of_json
  in
  let* () = collab_status_field_r ctx j in
  Ok (collab_agent_spawn_end_event_of_json j)

let collab_agent_interaction_end_event_of_json_result j =
  let ctx = "collab_agent_interaction_end" in
  let* () = collab_end_common_fields_r ctx j [ "prompt" ] in
  let* _ = req_string_field_r ctx j "prompt" in
  Ok (collab_agent_interaction_end_event_of_json j)

let collab_close_end_event_of_json_result j =
  let* () = collab_end_common_fields_r "collab_close_end" j [] in
  Ok (collab_close_end_event_of_json j)

let collab_resume_end_event_of_json_result j =
  let* () = collab_end_common_fields_r "collab_resume_end" j [] in
  Ok (collab_resume_end_event_of_json j)

let collab_waiting_begin_event_of_json_result j =
  let ctx = "collab_waiting_begin" in
  let* () =
    no_duplicate_fields_r ctx j
      [ "type"; "started_at_ms"; "sender_thread_id";
        "receiver_thread_ids"; "receiver_agents"; "call_id" ]
  in
  let* _ = default_int64_field_r ctx j "started_at_ms" in
  let* _ = req_string_field_r ctx j "sender_thread_id" in
  let* _ = req_string_list_field_r ctx j "receiver_thread_ids" in
  let* () =
    default_list_field_r ctx j "receiver_agents" P.collab_agent_ref_of_json
  in
  let* _ = req_string_field_r ctx j "call_id" in
  Ok (collab_waiting_begin_event_of_json j)

let collab_waiting_end_event_of_json_result j =
  let ctx = "collab_waiting_end" in
  let* () =
    no_duplicate_fields_r ctx j
      [ "type"; "sender_thread_id"; "call_id"; "completed_at_ms";
        "agent_statuses"; "statuses" ]
  in
  let* _ = req_string_field_r ctx j "sender_thread_id" in
  let* _ = req_string_field_r ctx j "call_id" in
  let* _ = default_int64_field_r ctx j "completed_at_ms" in
  let* () =
    default_list_field_r ctx j "agent_statuses"
      P.collab_agent_status_entry_of_json
  in
  let* statuses =
    req_typed_field_r ctx j "statuses" P.agent_statuses_of_json
  in
  Ok { (collab_waiting_end_event_of_json j) with statuses }


(* Round 54 strict forms (protocol.rs tool-call events):
   required fields and enum spellings are serde-strict,
   upstream serde(default) fields stay defaulted. *)
let mcp_startup_update_event_of_json_result j =
  let ctx = "mcp_startup_update" in
  let* () =
    no_duplicate_fields_r ctx j
      [ "type"; "server"; "environment_id"; "status"; "duration_ms" ]
  in
  let* _ = req_string_field_r ctx j "server" in
  let* _ = default_opt_string_field_r ctx j "environment_id" in
  let* _ =
    req_typed_field_r ctx j "status" P.mcp_startup_status_of_json_result
  in
  let* _ = default_opt_u64_field_r ctx j "duration_ms" in
  Ok (mcp_startup_update_event_of_json j)

let mcp_startup_complete_event_of_json_result j =
  let ctx = "mcp_startup_complete" in
  let* () =
    no_duplicate_fields_r ctx j [ "type"; "ready"; "failed"; "cancelled" ]
  in
  let* _ = req_string_list_field_r ctx j "ready" in
  let* () =
    req_list_field_r ctx j "failed" P.mcp_startup_failure_of_json_result
  in
  let* _ = req_string_list_field_r ctx j "cancelled" in
  Ok (mcp_startup_complete_event_of_json j)

let mcp_tool_call_common_fields_r ctx j extra_keys =
  let* () =
    no_duplicate_fields_r ctx j
      ([ "type"; "call_id"; "turn_id"; "invocation"; "connector_id";
         "mcp_app_resource_uri"; "mcp_app_ui"; "link_id"; "app_name";
         "action_name"; "plugin_id"; "read_only_hint" ]
      @ extra_keys)
  in
  let* _ = req_string_field_r ctx j "call_id" in
  let* _ = default_string_field_r ctx j "turn_id" in
  let* _ =
    req_typed_field_r ctx j "invocation" P.mcp_invocation_of_json_result
  in
  let* _ = default_opt_string_field_r ctx j "connector_id" in
  let* _ = default_opt_string_field_r ctx j "mcp_app_resource_uri" in
  let* _ =
    default_opt_typed_field_r ctx j "mcp_app_ui" P.mcp_app_ui_of_json_result
  in
  let* _ = default_opt_string_field_r ctx j "link_id" in
  let* _ = default_opt_string_field_r ctx j "app_name" in
  let* _ = default_opt_string_field_r ctx j "action_name" in
  let* _ = default_opt_string_field_r ctx j "plugin_id" in
  let* _ = default_opt_bool_field_r ctx j "read_only_hint" in
  Ok ()

let mcp_tool_call_begin_event_of_json_result j =
  let* () = mcp_tool_call_common_fields_r "mcp_tool_call_begin" j [] in
  Ok (mcp_tool_call_begin_event_of_json j)

let mcp_tool_call_progress_event_of_json_result j =
  let ctx = "mcp_tool_call_progress" in
  let* () =
    no_duplicate_fields_r ctx j [ "type"; "call_id"; "turn_id"; "message" ]
  in
  let* _ = req_string_field_r ctx j "call_id" in
  let* _ = req_string_field_r ctx j "turn_id" in
  let* _ = req_string_field_r ctx j "message" in
  Ok (mcp_tool_call_progress_event_of_json j)

let mcp_tool_call_end_event_of_json_result j =
  let ctx = "mcp_tool_call_end" in
  let* () = mcp_tool_call_common_fields_r ctx j [ "duration"; "result" ] in
  let* _ = req_typed_field_r ctx j "duration" P.duration_of_json_result in
  let* result =
    req_typed_field_r ctx j "result" P.mcp_tool_call_result_of_json_result
  in
  (* total decoder would re-read the result; keep the
     strictly decoded value (camelCase isError) *)
  Ok { (mcp_tool_call_end_event_of_json j) with result }

let web_search_begin_event_of_json_result j =
  let ctx = "web_search_begin" in
  let* () = no_duplicate_fields_r ctx j [ "type"; "call_id" ] in
  let* _ = req_string_field_r ctx j "call_id" in
  Ok (web_search_begin_event_of_json j)

let web_search_end_event_of_json_result j =
  let ctx = "web_search_end" in
  let* () =
    no_duplicate_fields_r ctx j
      [ "type"; "call_id"; "query"; "action"; "results" ]
  in
  let* _ = req_string_field_r ctx j "call_id" in
  let* _ = req_string_field_r ctx j "query" in
  let* _ =
    req_typed_field_r ctx j "action" Models.web_search_action_of_json
  in
  let* () =
    match J.find "results" j with
    | None | Some J.Null | Some (J.Array _) -> Ok ()
    | Some _ -> Error (ctx ^ ".results: expected array")
  in
  Ok (web_search_end_event_of_json j)

let image_generation_begin_event_of_json_result j =
  let ctx = "image_generation_begin" in
  let* () = no_duplicate_fields_r ctx j [ "type"; "call_id" ] in
  let* _ = req_string_field_r ctx j "call_id" in
  Ok (image_generation_begin_event_of_json j)

let image_generation_end_event_of_json_result j =
  let ctx = "image_generation_end" in
  let* () =
    no_duplicate_fields_r ctx j
      [ "type"; "saved_path_uri"; "call_id"; "status"; "revised_prompt";
        "fileId"; "result"; "transparent_background"; "failure";
        "saved_path"; "input_images"; "generation_id"; "image_metadata" ]
  in
  let* _ = default_opt_string_field_r ctx j "saved_path_uri" in
  let* _ = req_string_field_r ctx j "call_id" in
  let* _ = req_string_field_r ctx j "status" in
  (* revised_prompt: Option without serde(default) *)
  let* _ = req_opt_string_field_r ctx j "revised_prompt" in
  let* _ = P.generated_image_ref_of_json_result j in
  let* _ = default_opt_bool_field_r ctx j "transparent_background" in
  let* _ =
    default_opt_typed_field_r ctx j "failure"
      P.image_generation_failure_of_json_result
  in
  let* saved_path = default_opt_string_field_r ctx j "saved_path" in
  let* () =
    match saved_path with
    | None -> Ok ()
    | Some path when P.saved_image_path_is_absolute path -> Ok ()
    | Some _ -> Error (ctx ^ ".saved_path: expected absolute path")
  in
  let* () =
    default_list_field_r ctx j "input_images"
      P.image_generation_input_image_of_json_result
  in
  let* _ = default_opt_string_field_r ctx j "generation_id" in
  (* image_metadata is DefaultOnError upstream: any
     shape is accepted and defaults, never probed *)
  Ok (image_generation_end_event_of_json j)

let exec_command_common_fields_r ctx j extra_keys =
  let* () =
    no_duplicate_fields_r ctx j
      ([ "type"; "call_id"; "plugin_id"; "script_path"; "process_id";
         "turn_id"; "command"; "cwd"; "parsed_cmd"; "source";
         "interaction_input" ]
      @ extra_keys)
  in
  let* _ = req_string_field_r ctx j "call_id" in
  let* _ = default_opt_string_field_r ctx j "plugin_id" in
  let* _ = default_opt_string_field_r ctx j "script_path" in
  let* _ = default_opt_string_field_r ctx j "process_id" in
  let* _ = req_string_field_r ctx j "turn_id" in
  let* _ = req_string_list_field_r ctx j "command" in
  (* cwd is PathUri upstream, plain string in this
     tree's fixtures: type-strict only, registered *)
  let* _ = req_string_field_r ctx j "cwd" in
  let* () =
    req_list_field_r ctx j "parsed_cmd" Approvals.parsed_command_of_json
  in
  let* () =
    default_enum_field_r ctx j "source" P.exec_command_source_of_string
  in
  let* _ = default_opt_string_field_r ctx j "interaction_input" in
  Ok ()

let exec_command_begin_event_of_json_result j =
  let ctx = "exec_command_begin" in
  let* () = exec_command_common_fields_r ctx j [ "started_at_ms" ] in
  let* _ = default_int64_field_r ctx j "started_at_ms" in
  Ok (exec_command_begin_event_of_json j)

let exec_command_output_delta_event_of_json_result j =
  let ctx = "exec_command_output_delta" in
  let* () =
    no_duplicate_fields_r ctx j [ "type"; "call_id"; "stream"; "chunk" ]
  in
  let* _ = req_string_field_r ctx j "call_id" in
  let* _ = req_enum_field_r ctx j "stream" P.exec_output_stream_of_string in
  let* chunk = req_string_field_r ctx j "chunk" in
  let* () =
    match P.base64_decode chunk with
    | Ok _ -> Ok ()
    | Error e -> Error (ctx ^ ".chunk: " ^ e)
  in
  Ok (exec_command_output_delta_event_of_json j)

let terminal_interaction_event_of_json_result j =
  let ctx = "terminal_interaction" in
  let* () =
    no_duplicate_fields_r ctx j
      [ "type"; "call_id"; "process_id"; "stdin" ]
  in
  let* _ = req_string_field_r ctx j "call_id" in
  let* _ = req_string_field_r ctx j "process_id" in
  let* _ = req_string_field_r ctx j "stdin" in
  Ok (terminal_interaction_event_of_json j)

let exec_command_end_event_of_json_result j =
  let ctx = "exec_command_end" in
  let* () =
    exec_command_common_fields_r ctx j
      [ "completed_at_ms"; "aggregated_output"; "exit_code"; "duration";
        "status" ]
  in
  let* _ = default_int64_field_r ctx j "completed_at_ms" in
  let* _ = default_string_field_r ctx j "aggregated_output" in
  let* exit_code = req_int64_field_r ctx j "exit_code" in
  let* () =
    if exit_code < -2147483648L || exit_code > 2147483647L then
      Error (ctx ^ ".exit_code: expected i32")
    else Ok ()
  in
  let* _ = req_typed_field_r ctx j "duration" P.duration_of_json_result in
  let* _ = req_enum_field_r ctx j "status" P.exec_command_status_of_string in
  Ok (exec_command_end_event_of_json j)

let view_image_tool_call_event_of_json_result j =
  let ctx = "view_image_tool_call" in
  let* () =
    no_duplicate_fields_r ctx j
      [ "type"; "environment_id"; "call_id"; "path" ]
  in
  let* _ = default_opt_string_field_r ctx j "environment_id" in
  let* _ = req_string_field_r ctx j "call_id" in
  let* _ = req_string_field_r ctx j "path" in
  Ok (view_image_tool_call_event_of_json j)

let dynamic_tool_call_response_event_of_json_result j =
  let ctx = "dynamic_tool_call_response" in
  let* () =
    no_duplicate_fields_r ctx j
      [ "type"; "call_id"; "turn_id"; "completed_at_ms"; "namespace";
        "tool"; "arguments"; "content_items"; "success"; "error";
        "duration" ]
  in
  let* _ = req_string_field_r ctx j "call_id" in
  let* _ = req_string_field_r ctx j "turn_id" in
  let* _ = default_int64_field_r ctx j "completed_at_ms" in
  let* _ = default_opt_string_field_r ctx j "namespace" in
  let* _ = req_string_field_r ctx j "tool" in
  let* () =
    match J.find "arguments" j with
    | Some _ -> Ok ()
    | None -> Error (ctx ^ ": missing field `arguments`")
  in
  let* () =
    req_list_field_r ctx j "content_items"
      P.dynamic_tool_call_output_content_item_of_json_result
  in
  let* _ = req_bool_field_r ctx j "success" in
  (* error: Option without serde(default) *)
  let* _ = req_opt_string_field_r ctx j "error" in
  let* _ = req_typed_field_r ctx j "duration" P.duration_of_json_result in
  Ok (dynamic_tool_call_response_event_of_json j)

(* Round 55 strict forms (protocol.rs turn lifecycle
   events): required fields and enum spellings are
   serde-strict, upstream serde(default) fields stay
   defaulted, and Option fields follow serde: missing is
   None (protocol.rs turn_complete / turn_aborted tests),
   only a wrong type is an error. *)
let error_event_of_json_result j =
  let ctx = "error" in
  let* () =
    no_duplicate_fields_r ctx j [ "type"; "message"; "codex_error_info" ]
  in
  let* _ = req_string_field_r ctx j "message" in
  let* _ =
    default_opt_typed_field_r ctx j "codex_error_info"
      P.codex_error_info_of_json
  in
  Ok (error_event_of_json j)

let warning_event_of_json_result j =
  let ctx = "warning" in
  let* () = no_duplicate_fields_r ctx j [ "type"; "message" ] in
  let* message = req_string_field_r ctx j "message" in
  Ok message

let thread_rolled_back_event_of_json_result j =
  let ctx = "thread_rolled_back" in
  let* () = no_duplicate_fields_r ctx j [ "type"; "num_turns" ] in
  let* num_turns = req_int64_field_r ctx j "num_turns" in
  if num_turns < 0L || num_turns > 4294967295L then
    Error "thread_rolled_back.num_turns: expected u32"
  else Ok num_turns

(* agent_path.rs validate_absolute_path: "/morpheus" or
   "/root" plus lowercase/digit/underscore segments. *)
let agent_path_of_string_r s =
  let valid_segment seg =
    seg <> "" && seg <> "root" && seg <> "." && seg <> ".."
    && String.for_all
         (fun c ->
           (c >= 'a' && c <= 'z') || (c >= '0' && c <= '9') || c = '_')
         seg
  in
  if s = "/morpheus" || s = "/root" then Ok s
  else if
    String.length s > 6
    && String.sub s 0 6 = "/root/"
    && (not (String.ends_with ~suffix:"/" s))
    && List.for_all valid_segment
         (String.split_on_char '/' (String.sub s 6 (String.length s - 6)))
  then Ok s
  else Error (Printf.sprintf "initiating_agent_path: invalid agent path `%s`" s)

let turn_attribution_of_json_result j =
  let ctx = "turn_attribution" in
  let* () =
    no_duplicate_fields_r ctx j
      [
        "turn_id"; "client_turn_id"; "turn_trigger"; "parent_turn_id";
        "initiating_agent_path"; "root_turn_id";
      ]
  in
  let* _ = req_string_field_r ctx j "turn_id" in
  let* _ = default_opt_string_field_r ctx j "client_turn_id" in
  (* Round 67: only client_turn_id carries #[serde(default)]
     upstream; turn_trigger / parent_turn_id /
     initiating_agent_path / root_turn_id are required Option
     fields, so absence is a missing-field error, not None. *)
  let* _ = req_opt_string_field_r ctx j "turn_trigger" in
  let* _ = req_opt_string_field_r ctx j "parent_turn_id" in
  let* _ =
    match J.find "initiating_agent_path" j with
    | None -> Error "turn_attribution: missing field `initiating_agent_path`"
    | Some J.Null -> Ok None
    | Some (J.String s) -> (
        match agent_path_of_string_r s with
        | Ok _ -> Ok (Some s)
        | Error e -> Error e)
    | Some _ -> Error "turn_attribution.initiating_agent_path: expected string"
  in
  let* _ = req_opt_string_field_r ctx j "root_turn_id" in
  Ok (turn_attribution_of_json j)

let turn_started_event_of_json_result j =
  let ctx = "turn_started" in
  let* () =
    no_duplicate_fields_r ctx j
      [
        "type"; "turn_attribution"; "turn_id"; "client_turn_id";
        "root_turn_id"; "trace_id"; "started_at"; "model_context_window";
        "collaboration_mode_kind";
      ]
  in
  let* turn_attribution =
    default_opt_typed_field_r ctx j "turn_attribution"
      turn_attribution_of_json_result
  in
  let* turn_id = req_string_field_r ctx j "turn_id" in
  let* client_turn_id = default_opt_string_field_r ctx j "client_turn_id" in
  let* root_turn_id = default_opt_string_field_r ctx j "root_turn_id" in
  let* trace_id = default_opt_string_field_r ctx j "trace_id" in
  let* started_at = default_opt_int64_field_r ctx j "started_at" in
  let* model_context_window =
    default_opt_int64_field_r ctx j "model_context_window"
  in
  let* collaboration_mode_kind =
    match J.find "collaboration_mode_kind" j with
    | None -> Ok Cfg.Mode_default
    | Some (J.String s) -> Cfg.mode_kind_of_string s
    | Some _ -> Error "turn_started.collaboration_mode_kind: expected string"
  in
  Ok
    {
      turn_id;
      client_turn_id;
      root_turn_id;
      trace_id;
      started_at;
      model_context_window;
      collaboration_mode_kind;
      turn_attribution;
    }

let nested_error_event_field_r ctx j =
  default_opt_typed_field_r ctx j "error" error_event_of_json_result

let turn_complete_event_of_json_result j =
  let ctx = "turn_complete" in
  let* () =
    no_duplicate_fields_r ctx j
      [
        "type"; "root_turn_id"; "turn_id"; "client_turn_id";
        "last_agent_message"; "error"; "started_at"; "completed_at";
        "duration_ms"; "time_to_first_token_ms";
      ]
  in
  let* root_turn_id = default_opt_string_field_r ctx j "root_turn_id" in
  let* turn_id = req_string_field_r ctx j "turn_id" in
  let* client_turn_id = default_opt_string_field_r ctx j "client_turn_id" in
  let* last_agent_message = default_opt_string_field_r ctx j "last_agent_message" in
  let* error = nested_error_event_field_r ctx j in
  let* started_at = default_opt_int64_field_r ctx j "started_at" in
  let* completed_at = default_opt_int64_field_r ctx j "completed_at" in
  let* duration_ms = default_opt_int64_field_r ctx j "duration_ms" in
  let* time_to_first_token_ms =
    default_opt_int64_field_r ctx j "time_to_first_token_ms"
  in
  Ok
    {
      root_turn_id;
      turn_id;
      client_turn_id;
      last_agent_message;
      error;
      started_at;
      completed_at;
      duration_ms;
      time_to_first_token_ms;
    }

let turn_aborted_event_of_json_result j =
  let ctx = "turn_aborted" in
  let* () =
    no_duplicate_fields_r ctx j
      [
        "type"; "root_turn_id"; "turn_id"; "client_turn_id"; "reason";
        "error"; "started_at"; "completed_at"; "duration_ms";
      ]
  in
  let* root_turn_id = default_opt_string_field_r ctx j "root_turn_id" in
  let* turn_id = default_opt_string_field_r ctx j "turn_id" in
  let* client_turn_id = default_opt_string_field_r ctx j "client_turn_id" in
  let* reason =
    req_enum_field_r ctx j "reason" (function
      | "interrupted" -> Some Abort_interrupted
      | "replaced" -> Some Abort_replaced
      | "review_ended" -> Some Abort_review_ended
      | "budget_limited" -> Some Abort_budget_limited
      | _ -> None)
  in
  let* error = nested_error_event_field_r ctx j in
  let* started_at = default_opt_int64_field_r ctx j "started_at" in
  let* completed_at = default_opt_int64_field_r ctx j "completed_at" in
  let* duration_ms = default_opt_int64_field_r ctx j "duration_ms" in
  Ok
    {
      root_turn_id;
      turn_id;
      client_turn_id;
      reason;
      error;
      started_at;
      completed_at;
      duration_ms;
    }

let token_usage_of_json_result j =
  let ctx = "token_usage" in
  let* () =
    no_duplicate_fields_r ctx j
      [
        "input_tokens"; "cached_input_tokens"; "cache_write_input_tokens";
        "output_tokens"; "reasoning_output_tokens"; "total_tokens";
        "codex_rollout_budget_units";
      ]
  in
  let* _ = req_int64_field_r ctx j "input_tokens" in
  let* _ = req_int64_field_r ctx j "cached_input_tokens" in
  let* _ =
    match J.find "cache_write_input_tokens" j with
    | None -> Ok 0L
    | Some v -> (
        match J.as_int64 v with
        | Some i -> Ok i
        | None -> Error "token_usage.cache_write_input_tokens: expected i64")
  in
  let* _ = req_int64_field_r ctx j "output_tokens" in
  let* _ = req_int64_field_r ctx j "reasoning_output_tokens" in
  let* _ = req_int64_field_r ctx j "total_tokens" in
  let* _ =
    match J.find "codex_rollout_budget_units" j with
    | None | Some J.Null -> Ok ()
    | Some (J.Number _) -> Ok ()
    | Some _ -> Error "token_usage.codex_rollout_budget_units: expected number"
  in
  Ok (token_usage_of_json j)

let token_usage_info_of_json_result j =
  let ctx = "token_usage_info" in
  let* () =
    no_duplicate_fields_r ctx j
      [
        "total_token_usage"; "last_token_usage";
        "last_usage_includes_reasoning"; "model_context_window";
      ]
  in
  let* total_token_usage =
    req_typed_field_r ctx j "total_token_usage" token_usage_of_json_result
  in
  let* last_token_usage =
    req_typed_field_r ctx j "last_token_usage" token_usage_of_json_result
  in
  let* last_usage_includes_reasoning =
    default_opt_bool_field_r ctx j "last_usage_includes_reasoning"
  in
  let* model_context_window =
    default_opt_int64_field_r ctx j "model_context_window"
  in
  Ok
    {
      total_token_usage;
      last_token_usage;
      last_usage_includes_reasoning;
      model_context_window;
    }

(* Round 62 strict forms (rollout item payloads): required
   fields and enum spellings are serde-strict on the rollout
   main path, upstream serde(default) fields stay defaulted.
   The lenient total decoders above fill fields only after
   these pass, so identity is never fabricated and malformed
   payloads are Errors instead of defaults / raises. *)
let dynamic_function_spec_of_json_result j =
  let ctx = "dynamic_tool_function_spec" in
  let* () =
    no_duplicate_fields_r ctx j
      [ "type"; "name"; "description"; "inputSchema"; "outputSchema";
        "deferLoading" ]
  in
  let* _ = req_string_field_r ctx j "name" in
  let* _ = req_string_field_r ctx j "description" in
  let* _ =
    match J.find "inputSchema" j with
    | None -> Error "dynamic_tool_function_spec: missing field `inputSchema`"
    | Some _ -> Ok ()
  in
  let* _ =
    match J.find "deferLoading" j with
    | None -> Ok ()
    | Some (J.Bool _) -> Ok ()
    | Some _ -> Error "dynamic_tool_function_spec.deferLoading: expected bool"
  in
  Ok (dynamic_function_of_json j)

let dynamic_tool_spec_of_json_result j =
  match J.find "type" j with
  | Some (J.String "function") ->
      let* f = dynamic_function_spec_of_json_result j in
      Ok (Dynamic_function f)
  | Some (J.String "namespace") ->
      let ctx = "dynamic_tool_namespace_spec" in
      let* () =
        no_duplicate_fields_r ctx j [ "type"; "name"; "description"; "tools" ]
      in
      let* _ = req_string_field_r ctx j "name" in
      let* _ = req_string_field_r ctx j "description" in
      let* () =
        req_list_field_r ctx j "tools" (fun tool ->
            match J.find "type" tool with
            | Some (J.String "function") ->
                let* _ = dynamic_function_spec_of_json_result tool in
                Ok ()
            | Some (J.String other) ->
                Error
                  (Printf.sprintf
                     "dynamic_tool_namespace_spec.tools: unknown variant `%s`"
                     other)
            | _ ->
                Error "dynamic_tool_namespace_spec.tools: missing field `type`")
      in
      dynamic_tool_spec_of_json j
  | Some (J.String other) ->
      Error (Printf.sprintf "unknown dynamic tool spec type: %s" other)
  | Some _ -> Error "dynamic_tool_spec.type: expected string"
  | None -> Error "dynamic_tool_spec: missing type"

(* Round 85 strict validators for compaction resume
   metadata (history/src/compaction_resume_metadata.rs):
   the typed decoder in Codex_history was total, so a
   forged spawn-environment grant / dynamic-tool catalog
   was honoured with fabricated thread identity, malformed
   elements dropped, and required Option fields fabricated
   as None.  These validators run on the compacted rollout
   main path (Codex_rollout) and inside the history strict
   decoder; total fill only happens after they pass.
   multi_agent_version / last_started_turn_id /
   previous_turn_settings carry no serde(default) upstream
   (required, nullable); the rest default absent-or-null.
   rejected_audio_file_ids is a BTreeSet (absent defaults,
   null errors, duplicates dedupe in the fill). *)
let thread_id_field_r ctx j key =
  let* v = req_string_field_r ctx j key in
  match Ids.normalize_uuid v with
  | Ok _ -> Ok v
  | Error e -> Error (Printf.sprintf "%s.%s: %s" ctx key e)

let spawn_environment_grant_validate_r j =
  let ctx = "spawn_environment_grant" in
  let* () = no_duplicate_fields_r ctx j [ "thread_id"; "environment_ids" ] in
  let* _ = thread_id_field_r ctx j "thread_id" in
  let* _ = req_string_list_field_r ctx j "environment_ids" in
  Ok ()

let dynamic_tools_snapshot_validate_r j =
  let ctx = "dynamic_tools" in
  let* () = no_duplicate_fields_r ctx j [ "thread_id"; "tools" ] in
  let* _ = thread_id_field_r ctx j "thread_id" in
  req_list_field_r ctx j "tools" (fun tool ->
      match dynamic_tool_spec_of_json_result tool with
      | Ok _ -> Ok ()
      | Error e -> Error e)

let previous_turn_settings_validate_r j =
  let ctx = "previous_turn_settings" in
  let* () =
    no_duplicate_fields_r ctx j
      [ "model"; "cyber_access_program"; "comp_hash"; "realtime_active" ]
  in
  let* _ = req_string_field_r ctx j "model" in
  let* () =
    match J.find "cyber_access_program" j with
    | None | Some J.Null -> Ok ()
    | Some (J.String v) -> (
        match cyber_access_program_of_string v with
        | Ok _ -> Ok ()
        | Error e -> Error (ctx ^ ".cyber_access_program: " ^ e))
    | Some _ -> Error (ctx ^ ".cyber_access_program: expected string")
  in
  (* comp_hash / realtime_active are required Options
     upstream (no serde(default)) *)
  let* _ = req_opt_string_field_r ctx j "comp_hash" in
  match J.find "realtime_active" j with
  | None -> Error (ctx ^ ": missing field `realtime_active`")
  | Some (J.Null | J.Bool _) -> Ok ()
  | Some _ -> Error (ctx ^ ".realtime_active: expected bool")

let compaction_resume_metadata_validate_r j =
  let ctx = "resume_metadata" in
  let* () =
    no_duplicate_fields_r ctx j
      [ "next_item_ordinal"; "rejected_audio_file_ids";
        "spawn_environment_grant"; "dynamic_tools";
        "observation_clock_floor_ms"; "multi_agent_version";
        "last_started_turn_id"; "turn_attribution";
        "previous_turn_settings" ]
  in
  let* _ = default_opt_u64_field_r ctx j "next_item_ordinal" in
  let* () =
    match J.find "rejected_audio_file_ids" j with
    | None -> Ok ()
    | Some _ ->
        let* _ = req_string_list_field_r ctx j "rejected_audio_file_ids" in
        Ok ()
  in
  let opt_validate key validate =
    match J.find key j with
    | None | Some J.Null -> Ok ()
    | Some v -> validate v
  in
  let* () =
    opt_validate "spawn_environment_grant" spawn_environment_grant_validate_r
  in
  let* () = opt_validate "dynamic_tools" dynamic_tools_snapshot_validate_r in
  let* _ = default_opt_int64_field_r ctx j "observation_clock_floor_ms" in
  let* () =
    match J.find "multi_agent_version" j with
    | None -> Error (ctx ^ ": missing field `multi_agent_version`")
    | Some J.Null -> Ok ()
    | Some (J.String v) -> (
        match multi_agent_version_of_string v with
        | Some _ -> Ok ()
        | None ->
            Error
              (Printf.sprintf "%s.multi_agent_version: unknown variant `%s`"
                 ctx v))
    | Some _ -> Error (ctx ^ ".multi_agent_version: expected string")
  in
  let* _ = req_opt_string_field_r ctx j "last_started_turn_id" in
  let* () =
    opt_validate "turn_attribution" (fun v ->
        match turn_attribution_of_json_result v with
        | Ok _ -> Ok ()
        | Error e -> Error e)
  in
  match J.find "previous_turn_settings" j with
  | None -> Error (ctx ^ ": missing field `previous_turn_settings`")
  | Some J.Null -> Ok ()
  | Some v -> previous_turn_settings_validate_r v

let inter_agent_communication_of_json_result j =
  let ctx = "inter_agent_communication" in
  let* () =
    no_duplicate_fields_r ctx j
      [ "id"; "author"; "recipient"; "other_recipients"; "content";
        "encrypted_content"; "internal_chat_message_metadata_passthrough";
        "trigger_turn"; "id_allocation" ]
  in
  let* _ = default_opt_string_field_r ctx j "id" in
  let* author = req_string_field_r ctx j "author" in
  let* _ = P.agent_path_of_string_result author in
  let* recipient = req_string_field_r ctx j "recipient" in
  let* _ = P.agent_path_of_string_result recipient in
  let* () =
    match J.find "other_recipients" j with
    | None -> Ok ()
    | Some (J.Array xs) ->
        let rec go = function
          | [] -> Ok ()
          | J.String path :: rest -> (
              match P.agent_path_of_string_result path with
              | Ok _ -> go rest
              | Error e -> Error e)
          | _ :: _ ->
              Error "inter_agent_communication.other_recipients: expected string array"
        in
        go xs
    | Some _ ->
        Error "inter_agent_communication.other_recipients: expected array"
  in
  let* _ = req_string_field_r ctx j "content" in
  let* _ = default_opt_string_field_r ctx j "encrypted_content" in
  let* () =
    match J.find "internal_chat_message_metadata_passthrough" j with
    | None | Some J.Null -> Ok ()
    | Some (J.Object _ as v) -> (
        match Models.passthrough_of_json_result v with
        | Ok _ -> Ok ()
        | Error e -> Error e)
    | Some _ ->
        Error
          "inter_agent_communication.internal_chat_message_metadata_passthrough: expected object"
  in
  let* _ = req_bool_field_r ctx j "trigger_turn" in
  inter_agent_communication_of_json j

let token_usage_record_of_json_result j =
  let ctx = "token_usage_record" in
  let* () =
    no_duplicate_fields_r ctx j
      [ "thread_id"; "turn_id"; "session_id"; "root_turn_id"; "response_id";
        "model"; "usage"; "turn_token_usage"; "thread_token_usage" ]
  in
  let* thread_id = req_string_field_r ctx j "thread_id" in
  let* turn_id = req_string_field_r ctx j "turn_id" in
  let* session_id = req_string_field_r ctx j "session_id" in
  let* root_turn_id = req_string_field_r ctx j "root_turn_id" in
  let* response_id = req_string_field_r ctx j "response_id" in
  let* model = default_opt_string_field_r ctx j "model" in
  let* usage = req_typed_field_r ctx j "usage" token_usage_of_json_result in
  let* turn_token_usage =
    req_typed_field_r ctx j "turn_token_usage" token_usage_of_json_result
  in
  let* thread_token_usage =
    req_typed_field_r ctx j "thread_token_usage" token_usage_of_json_result
  in
  Ok
    {
      thread_id;
      turn_id;
      session_id;
      root_turn_id;
      response_id;
      model;
      usage;
      turn_token_usage;
      thread_token_usage;
    }

let world_state_item_of_json_result j =
  let ctx = "world_state" in
  let* () = no_duplicate_fields_r ctx j [ "full"; "state" ] in
  let* full = req_bool_field_r ctx j "full" in
  let* state =
    match J.find "state" j with
    | None -> Error "world_state: missing field `state`"
    | Some (J.Object pairs) -> Ok pairs
    | Some _ -> Error "world_state.state: expected object"
  in
  Ok { full; state }

let rate_limit_window_of_json_result j =
  let ctx = "rate_limit_window" in
  let* () =
    no_duplicate_fields_r ctx j
      [ "used_percent"; "window_minutes"; "resets_at" ]
  in
  let* _ =
    match J.find "used_percent" j with
    | None -> Error "rate_limit_window: missing field `used_percent`"
    | Some v -> (
        match J.as_float v with
        | Some f -> Ok f
        | None -> Error "rate_limit_window.used_percent: expected f64")
  in
  let* _ = default_opt_int64_field_r ctx j "window_minutes" in
  let* _ = default_opt_int64_field_r ctx j "resets_at" in
  Ok (rate_limit_window_of_json j)

let credits_snapshot_of_json_result j =
  let ctx = "credits_snapshot" in
  let* () =
    no_duplicate_fields_r ctx j [ "has_credits"; "unlimited"; "balance" ]
  in
  let* has_credits = req_bool_field_r ctx j "has_credits" in
  let* unlimited = req_bool_field_r ctx j "unlimited" in
  let* balance = default_opt_string_field_r ctx j "balance" in
  Ok { has_credits; unlimited; balance }

let spend_control_limit_snapshot_of_json_result j =
  let ctx = "spend_control_limit_snapshot" in
  let* () =
    no_duplicate_fields_r ctx j
      [ "unit"; "limit"; "used"; "remaining_percent"; "resets_at" ]
  in
  let* unit =
    match J.find "unit" j with
    | None -> Ok Spend_credit
    | Some (J.String "credit") -> Ok Spend_credit
    | Some (J.String "usd") -> Ok Spend_usd
    | Some (J.String s) ->
        Error (Printf.sprintf "%s.unit: unknown variant `%s`" ctx s)
    | Some _ -> Error "spend_control_limit_snapshot.unit: expected string"
  in
  let* limit = req_string_field_r ctx j "limit" in
  let* used = req_string_field_r ctx j "used" in
  let* remaining_percent = req_int64_field_r ctx j "remaining_percent" in
  let* resets_at = req_int64_field_r ctx j "resets_at" in
  if remaining_percent < -2147483648L || remaining_percent > 2147483647L then
    Error "spend_control_limit_snapshot.remaining_percent: expected i32"
  else Ok { unit; limit; used; remaining_percent; resets_at }

let rate_limit_snapshot_of_json_result j =
  let ctx = "rate_limit_snapshot" in
  let* () =
    no_duplicate_fields_r ctx j
      [
        "limit_id"; "limit_name"; "normal_model_slug"; "primary";
        "secondary"; "credits"; "individual_limit"; "spend_control_reached";
        "plan_type"; "rate_limit_reached_type";
      ]
  in
  let* limit_id = default_opt_string_field_r ctx j "limit_id" in
  let* limit_name = default_opt_string_field_r ctx j "limit_name" in
  let* normal_model_slug =
    default_opt_string_field_r ctx j "normal_model_slug"
  in
  let opt_typed key decode =
    match J.find key j with
    | None -> Ok None
    | Some J.Null -> Ok None
    | Some v -> (
        match decode v with Ok x -> Ok (Some x) | Error e -> Error e)
  in
  let* primary = opt_typed "primary" rate_limit_window_of_json_result in
  let* secondary = opt_typed "secondary" rate_limit_window_of_json_result in
  let* credits = opt_typed "credits" credits_snapshot_of_json_result in
  let* individual_limit =
    opt_typed "individual_limit" spend_control_limit_snapshot_of_json_result
  in
  let* spend_control_reached =
    default_opt_bool_field_r ctx j "spend_control_reached"
  in
  let* plan_type =
    match J.find "plan_type" j with
    | None -> Ok None
    | Some J.Null -> Ok None
    | Some (J.String s) -> Ok (Some (plan_type_of_string s))
    | Some _ -> Error "rate_limit_snapshot.plan_type: expected string"
  in
  let* rate_limit_reached_type =
    match J.find "rate_limit_reached_type" j with
    | None -> Ok None
    | Some J.Null -> Ok None
    | Some (J.String s) -> (
        match rate_limit_reached_type_of_string s with
        | Ok v -> Ok (Some v)
        | Error e -> Error e)
    | Some _ ->
        Error "rate_limit_snapshot.rate_limit_reached_type: expected string"
  in
  Ok
    {
      limit_id;
      limit_name;
      normal_model_slug;
      primary;
      secondary;
      credits;
      individual_limit;
      spend_control_reached;
      plan_type;
      rate_limit_reached_type;
    }

let token_count_event_of_json_result j =
  let ctx = "token_count" in
  let* () = no_duplicate_fields_r ctx j [ "type"; "info"; "rate_limits" ] in
  let opt_typed key decode =
    match J.find key j with
    | None -> Ok None
    | Some J.Null -> Ok None
    | Some v -> (
        match decode v with Ok x -> Ok (Some x) | Error e -> Error e)
  in
  let* info = opt_typed "info" token_usage_info_of_json_result in
  let* rate_limits = opt_typed "rate_limits" rate_limit_snapshot_of_json_result in
  Ok (info, rate_limits)


(* Round 56 strict forms (protocol.rs message / reasoning /
   delta / plan events): required fields and enum spellings
   are serde-strict, upstream serde(default) fields stay
   defaulted, Option fields follow serde (missing is None,
   only a wrong type is an error), deny_unknown_fields
   payloads (UpdatePlanArgs, PlanItemArg,
   AsyncUserInputQuestion) reject unknown keys, and the
   moderation decision keeps its fail-closed stored shape
   (display / promptWellbeingResults are opaque Values
   upstream, never a decode error). Total decoders below
   fill fields only after these pass. *)
let unknown_fields_r ctx j allowed =
  match j with
  | J.Object fields -> (
      match
        List.find_opt (fun (k, _) -> not (List.mem k allowed)) fields
      with
      | Some (k, _) ->
          Error (Printf.sprintf "%s: unknown field `%s`" ctx k)
      | None -> Ok ())
  | _ -> Error (Printf.sprintf "%s: expected object" ctx)

let req_u32_field_r ctx j key =
  let* v = req_int64_field_r ctx j key in
  if v < 0L || v > 4294967295L then
    Error (Printf.sprintf "%s.%s: expected u32" ctx key)
  else Ok v

let string_elements_r ctx key xs =
  if List.for_all (function J.String _ -> true | _ -> false) xs then Ok ()
  else Error (Printf.sprintf "%s.%s: expected string array" ctx key)

let opt_string_list_field_r ctx j key =
  match J.find key j with
  | None | Some J.Null -> Ok ()
  | Some (J.Array xs) -> string_elements_r ctx key xs
  | Some _ -> Error (Printf.sprintf "%s.%s: expected array" ctx key)

let default_string_list_field_r ctx j key =
  match J.find key j with
  | None -> Ok ()
  | Some (J.Array xs) -> string_elements_r ctx key xs
  | Some _ -> Error (Printf.sprintf "%s.%s: expected array" ctx key)

let default_detail_list_field_r ctx j key =
  match J.find key j with
  | None -> Ok ()
  | Some (J.Array xs) ->
      let rec go = function
        | [] -> Ok ()
        | J.Null :: rest -> go rest
        | J.String v :: rest -> (
            match Models.image_detail_of_string v with
            | Some _ -> go rest
            | None ->
                Error
                  (Printf.sprintf "%s.%s: unknown variant `%s`" ctx key v))
        | _ :: _ ->
            Error (Printf.sprintf "%s.%s: expected string or null" ctx key)
      in
      go xs
  | Some _ -> Error (Printf.sprintf "%s.%s: expected array" ctx key)

let default_kind_list_field_r ctx j key of_string =
  match J.find key j with
  | None -> Ok ()
  | Some (J.Array xs) ->
      let rec go = function
        | [] -> Ok ()
        | J.String v :: rest -> (
            match of_string v with
            | Some _ -> go rest
            | None ->
                Error
                  (Printf.sprintf "%s.%s: unknown variant `%s`" ctx key v))
        | _ :: _ ->
            Error (Printf.sprintf "%s.%s: expected string array" ctx key)
      in
      go xs
  | Some _ -> Error (Printf.sprintf "%s.%s: expected array" ctx key)

let opt_typed_list_field_r ctx j key decode =
  match J.find key j with
  | None | Some J.Null -> Ok ()
  | Some (J.Array xs) ->
      let rec go = function
        | [] -> Ok ()
        | x :: rest -> (
            match decode x with Ok _ -> go rest | Error e -> Error e)
      in
      go xs
  | Some _ -> Error (Printf.sprintf "%s.%s: expected array" ctx key)

let targeted_moderation_of_json_result j =
  let ctx = "moderation" in
  let* () =
    no_duplicate_fields_r ctx j
      [ "item_id"; "moderated"; "display"; "promptWellbeingResults" ]
  in
  let* _ = req_string_field_r ctx j "item_id" in
  let* _ = req_bool_field_r ctx j "moderated" in
  Ok ()

let async_question_of_json_result j =
  let ctx = "questions" in
  let* () = unknown_fields_r ctx j [ "title"; "options" ] in
  let* () = no_duplicate_fields_r ctx j [ "title"; "options" ] in
  let* _ = req_string_field_r ctx j "title" in
  opt_string_list_field_r ctx j "options"

let message_file_environment_of_json_result j =
  let ctx = "file_environment" in
  let* () =
    no_duplicate_fields_r ctx j
      [ "environmentId"; "cwd"; "workspaceRoots" ]
  in
  let* _ = req_string_field_r ctx j "environmentId" in
  let* _ = default_opt_string_field_r ctx j "cwd" in
  let* _ = req_string_list_field_r ctx j "workspaceRoots" in
  Ok ()

let memory_citation_entry_of_json_result j =
  let ctx = "memory_citation.entries" in
  let* () =
    no_duplicate_fields_r ctx j [ "path"; "lineStart"; "lineEnd"; "note" ]
  in
  let* _ = req_string_field_r ctx j "path" in
  let* _ = req_u32_field_r ctx j "lineStart" in
  let* _ = req_u32_field_r ctx j "lineEnd" in
  let* _ = req_string_field_r ctx j "note" in
  Ok ()

let memory_citation_of_json_result j =
  let ctx = "memory_citation" in
  let* () = no_duplicate_fields_r ctx j [ "entries"; "rolloutIds" ] in
  let* () =
    req_list_field_r ctx j "entries" memory_citation_entry_of_json_result
  in
  let* _ = req_string_list_field_r ctx j "rolloutIds" in
  Ok ()

let agent_message_event_of_json j : agent_message_event =
  {
    moderation =
      P.opt_map Items.targeted_answer_moderation_of_json j "moderation";
    message = Option.value (J.opt_string j "message") ~default:"";
    phase =
      (match J.opt_string j "phase" with
       | Some s -> Models.message_phase_of_string s
       | None -> None);
    memory_citation = P.opt_map P.memory_citation_of_json j "memory_citation";
    delivery =
      (if J.opt_string j "delivery" = Some "async" then
         Some Items.Delivery_async
       else None);
    questions =
      (match J.opt_array j "questions" with
       | None -> None
       | Some xs ->
           Some
             (List.filter_map
                (fun x ->
                  match Items.async_user_input_question_of_json x with
                  | Ok v -> Some v
                  | Error _ -> None)
                xs));
    file_environment =
      P.opt_map Items.message_file_environment_of_json j "file_environment";
    extra =
      extra_fields j
        [
          "moderation"; "message"; "phase"; "memory_citation"; "delivery";
          "questions"; "file_environment";
        ];
  }

let agent_message_event_of_json_result j =
  let ctx = "agent_message" in
  let* () =
    no_duplicate_fields_r ctx j
      [
        "type"; "moderation"; "message"; "phase"; "memory_citation";
        "delivery"; "questions"; "file_environment";
      ]
  in
  let* () =
    match J.find "moderation" j with
    | None | Some J.Null -> Ok ()
    | Some v -> targeted_moderation_of_json_result v
  in
  let* _ = req_string_field_r ctx j "message" in
  let* _ =
    default_opt_enum_field_r ctx j "phase" Models.message_phase_of_string
  in
  let* () =
    match J.find "memory_citation" j with
    | None | Some J.Null -> Ok ()
    | Some v -> memory_citation_of_json_result v
  in
  let* _ =
    default_opt_enum_field_r ctx j "delivery" (function
      | "async" -> Some Items.Delivery_async
      | _ -> None)
  in
  let* () =
    opt_typed_list_field_r ctx j "questions" async_question_of_json_result
  in
  let* () =
    match J.find "file_environment" j with
    | None | Some J.Null -> Ok ()
    | Some v -> message_file_environment_of_json_result v
  in
  Ok (agent_message_event_of_json j)

let audio_reference_of_json_result j =
  (* models.rs AudioReference is untagged: Inline
     { audio_url } is tried before File { file_id }. *)
  match (J.find "audio_url" j, J.find "file_id" j) with
  | Some (J.String _), _ -> Ok ()
  | _, Some (J.String _) -> Ok ()
  | _ -> Error "audio_references: expected audio_url or file_id string"

let user_message_event_of_json j : user_message_event =
  let details key =
    List.map
      (function
        | J.String s -> Models.image_detail_of_string s
        | _ -> None)
      (J.array_or j key)
  in
  let opt_strings key =
    match J.opt_array j key with
    | None -> None
    | Some xs -> Some (List.filter_map J.as_string xs)
  in
  {
    client_id = J.opt_string j "client_id";
    message = Option.value (J.opt_string j "message") ~default:"";
    images = opt_strings "images";
    image_details = details "image_details";
    file_ids = opt_strings "file_ids";
    file_id_details = details "file_id_details";
    image_order =
      List.filter_map
        (fun v ->
          Option.bind (J.as_string v) P.user_message_image_kind_of_string)
        (J.array_or j "image_order");
    local_images = J.string_list j "local_images";
    local_image_details = details "local_image_details";
    audio = opt_strings "audio";
    audio_references =
      (match J.opt_array j "audio_references" with
       | None -> None
       | Some xs ->
           Some
             (List.filter_map
                (fun x ->
                  match Models.audio_reference_of_json x with
                  | Ok v -> Some v
                  | Error _ -> None)
                xs));
    audio_order =
      List.filter_map
        (fun v ->
          Option.bind (J.as_string v) P.user_message_audio_kind_of_string)
        (J.array_or j "audio_order");
    local_audio = J.string_list j "local_audio";
    text_elements =
      List.map Models.text_element_of_json (J.array_or j "text_elements");
    extra =
      extra_fields j
        [
          "client_id"; "message"; "images"; "image_details"; "file_ids";
          "file_id_details"; "image_order"; "local_images";
          "local_image_details"; "audio"; "audio_references"; "audio_order";
          "local_audio"; "text_elements";
        ];
  }

let user_message_event_of_json_result j =
  let ctx = "user_message" in
  let* () =
    no_duplicate_fields_r ctx j
      [
        "type"; "client_id"; "message"; "images"; "image_details";
        "file_ids"; "file_id_details"; "image_order"; "local_images";
        "local_image_details"; "audio"; "audio_references"; "audio_order";
        "local_audio"; "text_elements";
      ]
  in
  let* _ = default_opt_string_field_r ctx j "client_id" in
  let* _ = req_string_field_r ctx j "message" in
  let* () = opt_string_list_field_r ctx j "images" in
  let* () = default_detail_list_field_r ctx j "image_details" in
  let* () = opt_string_list_field_r ctx j "file_ids" in
  let* () = default_detail_list_field_r ctx j "file_id_details" in
  let* () =
    default_kind_list_field_r ctx j "image_order"
      P.user_message_image_kind_of_string
  in
  let* () = default_string_list_field_r ctx j "local_images" in
  let* () = default_detail_list_field_r ctx j "local_image_details" in
  let* () = opt_string_list_field_r ctx j "audio" in
  let* () =
    opt_typed_list_field_r ctx j "audio_references"
      audio_reference_of_json_result
  in
  let* () =
    default_kind_list_field_r ctx j "audio_order"
      P.user_message_audio_kind_of_string
  in
  let* () = default_string_list_field_r ctx j "local_audio" in
  let* () =
    default_list_field_r ctx j "text_elements" (fun x ->
        match Models.text_element_of_json_result x with
        | Ok _ -> Ok ()
        | Error e -> Error e)
  in
  Ok (user_message_event_of_json j)

let agent_reasoning_event_of_json_result j =
  let ctx = "agent_reasoning" in
  let* () = no_duplicate_fields_r ctx j [ "type"; "text" ] in
  let* text = req_string_field_r ctx j "text" in
  Ok text

let agent_reasoning_raw_content_event_of_json_result j =
  let ctx = "agent_reasoning_raw_content" in
  let* () = no_duplicate_fields_r ctx j [ "type"; "text" ] in
  let* text = req_string_field_r ctx j "text" in
  Ok text

let agent_reasoning_section_break_event_of_json_result j =
  let ctx = "agent_reasoning_section_break" in
  let* () =
    no_duplicate_fields_r ctx j [ "type"; "item_id"; "summary_index" ]
  in
  let* item_id = default_string_field_r ctx j "item_id" in
  let* summary_index = default_int64_field_r ctx j "summary_index" in
  Ok (item_id, summary_index)

let delta_identity_fields_r ctx j =
  let* _ = req_string_field_r ctx j "thread_id" in
  let* _ = req_string_field_r ctx j "turn_id" in
  let* _ = req_string_field_r ctx j "item_id" in
  let* _ = req_string_field_r ctx j "delta" in
  Ok ()

let agent_message_content_delta_event_of_json_result j =
  let ctx = "agent_message_content_delta" in
  (* content_format is serde(skip) upstream: ignored. *)
  let* () =
    no_duplicate_fields_r ctx j
      [ "type"; "thread_id"; "turn_id"; "item_id"; "delta" ]
  in
  let* () = delta_identity_fields_r ctx j in
  Ok (agent_message_content_delta_event_of_json j)

let plan_delta_event_of_json_result j =
  let ctx = "plan_delta" in
  let* () =
    no_duplicate_fields_r ctx j
      [ "type"; "thread_id"; "turn_id"; "item_id"; "delta" ]
  in
  let* () = delta_identity_fields_r ctx j in
  Ok (plan_delta_event_of_json j)

let reasoning_content_delta_event_of_json_result j =
  let ctx = "reasoning_content_delta" in
  let* () =
    no_duplicate_fields_r ctx j
      [ "type"; "thread_id"; "turn_id"; "item_id"; "delta"; "summary_index" ]
  in
  let* () = delta_identity_fields_r ctx j in
  let* _ = default_int64_field_r ctx j "summary_index" in
  Ok (reasoning_content_delta_event_of_json j)

let reasoning_raw_content_delta_event_of_json_result j =
  let ctx = "reasoning_raw_content_delta" in
  let* () =
    no_duplicate_fields_r ctx j
      [ "type"; "thread_id"; "turn_id"; "item_id"; "delta"; "content_index" ]
  in
  let* () = delta_identity_fields_r ctx j in
  let* _ = default_int64_field_r ctx j "content_index" in
  Ok (reasoning_raw_content_delta_event_of_json j)

let plan_item_arg_of_json_result j =
  let ctx = "plan_update.plan" in
  let* () = unknown_fields_r ctx j [ "step"; "status" ] in
  let* () = no_duplicate_fields_r ctx j [ "step"; "status" ] in
  let* _ = req_string_field_r ctx j "step" in
  let* _ =
    req_enum_field_r ctx j "status" P.step_status_of_string
  in
  Ok ()

let plan_update_event_of_json_result j =
  let ctx = "plan_update" in
  let* () = unknown_fields_r ctx j [ "type"; "explanation"; "plan" ] in
  let* () = no_duplicate_fields_r ctx j [ "type"; "explanation"; "plan" ] in
  let* _ = default_opt_string_field_r ctx j "explanation" in
  let* () = req_list_field_r ctx j "plan" plan_item_arg_of_json_result in
  (* UpdatePlanArgs is deny_unknown_fields: strip the event
     envelope tag before the strict args decoder (round 70). *)
  match j with
  | J.Object fields ->
      P.update_plan_args_of_json
        (J.Object (List.filter (fun (k, _) -> k <> "type") fields))
  | _ -> P.update_plan_args_of_json j

(* Round 59 strict forms for thread-state / notice / review
   events: total decoders above fill fields only after
   these pass, so malformed payloads are event_msg Errors
   instead of fabricated defaults. *)
let thread_settings_applied_event_of_json_result j =
  let ctx = "ThreadSettingsAppliedEvent" in
  let* () =
    no_duplicate_fields_r ctx j [ "type"; "thread_id"; "thread_settings" ]
  in
  let* thread_id = default_opt_string_field_r ctx j "thread_id" in
  let* thread_settings =
    req_typed_field_r ctx j "thread_settings"
      P.thread_settings_snapshot_of_json
  in
  Ok
    { thread_id; thread_settings;
      extra = extra_fields j [ "thread_id"; "thread_settings" ] }

let environment_connection_event_of_json_result j =
  let ctx = "EnvironmentConnectionEvent" in
  let* () = no_duplicate_fields_r ctx j [ "type"; "environment_id" ] in
  let* environment_id = req_string_field_r ctx j "environment_id" in
  Ok { environment_id; extra = extra_fields j [ "environment_id" ] }

let thread_goal_updated_event_of_json_result j =
  let ctx = "ThreadGoalUpdatedEvent" in
  let* () =
    no_duplicate_fields_r ctx j [ "type"; "threadId"; "turnId"; "goal" ]
  in
  let* thread_id = req_string_field_r ctx j "threadId" in
  let* turn_id = default_opt_string_field_r ctx j "turnId" in
  let* goal = req_typed_field_r ctx j "goal" P.thread_goal_of_json in
  Ok
    { thread_id; turn_id; goal;
      extra = extra_fields j [ "threadId"; "turnId"; "goal" ] }

let thread_queue_changed_event_of_json_result j =
  let ctx = "ThreadQueueChangedEvent" in
  let* () = no_duplicate_fields_r ctx j [ "type"; "threadId" ] in
  let* thread_id = req_string_field_r ctx j "threadId" in
  Ok { thread_id; extra = extra_fields j [ "threadId" ] }

let deprecation_notice_event_of_json_result j =
  let ctx = "DeprecationNoticeEvent" in
  let* () = no_duplicate_fields_r ctx j [ "type"; "summary"; "details" ] in
  let* summary = req_string_field_r ctx j "summary" in
  let* details = default_opt_string_field_r ctx j "details" in
  Ok { summary; details; extra = extra_fields j [ "summary"; "details" ] }

let stream_error_event_of_json_result j =
  let ctx = "StreamErrorEvent" in
  let* () =
    no_duplicate_fields_r ctx j
      [ "type"; "message"; "codex_error_info"; "additional_details" ]
  in
  let* message = req_string_field_r ctx j "message" in
  let* codex_error_info =
    default_opt_typed_field_r ctx j "codex_error_info"
      P.codex_error_info_of_json
  in
  let* additional_details =
    default_opt_string_field_r ctx j "additional_details"
  in
  Ok
    { message; codex_error_info; additional_details;
      extra =
        extra_fields j [ "message"; "codex_error_info"; "additional_details" ]
    }

let turn_diff_event_of_json_result j =
  let ctx = "TurnDiffEvent" in
  let* () = no_duplicate_fields_r ctx j [ "type"; "unified_diff" ] in
  let* unified_diff = req_string_field_r ctx j "unified_diff" in
  Ok { unified_diff; extra = extra_fields j [ "unified_diff" ] }

let entered_review_mode_event_of_json_result j =
  let ctx = "EnteredReviewModeEvent" in
  let* () =
    no_duplicate_fields_r ctx j
      [ "type"; "target"; "user_facing_hint"; "turn_id"; "item_id" ]
  in
  let* target = req_typed_field_r ctx j "target" P.review_target_of_json in
  let* user_facing_hint =
    default_opt_string_field_r ctx j "user_facing_hint"
  in
  let* turn_id = default_opt_string_field_r ctx j "turn_id" in
  let* item_id = default_opt_string_field_r ctx j "item_id" in
  Ok
    { target; user_facing_hint; turn_id; item_id;
      extra =
        extra_fields j [ "target"; "user_facing_hint"; "turn_id"; "item_id" ]
    }

let exited_review_mode_event_of_json_result j =
  let ctx = "ExitedReviewModeEvent" in
  let* () =
    no_duplicate_fields_r ctx j
      [ "type"; "turn_id"; "item_id"; "review_output" ]
  in
  let* turn_id = default_opt_string_field_r ctx j "turn_id" in
  let* item_id = default_opt_string_field_r ctx j "item_id" in
  let* review_output =
    default_opt_typed_field_r ctx j "review_output"
      P.review_output_event_of_json
  in
  Ok
    { turn_id; item_id; review_output;
      extra = extra_fields j [ "turn_id"; "item_id"; "review_output" ] }


(* Round 60 strict forms for session / dynamic-request /
   raw-response / private-session / collab-begin /
   sub-agent-activity events: required identity, enum and
   nested fields are never fabricated, degraded or
   defaulted; Option fields are missing-as-None with wrong
   types as errors; duplicate known fields are errors.
   Total decoders above stay for other callers. *)
let session_configured_event_of_json_result j =
  let ctx = "SessionConfiguredEvent" in
  let known =
    [
      "session_id"; "thread_id"; "forked_from_id"; "parent_thread_id";
      "thread_source"; "thread_name"; "model"; "model_provider_id";
      "service_tier"; "approval_policy"; "approvals_reviewer";
      "permission_profile"; "sandbox_policy";
      "active_permission_profile"; "cwd"; "reasoning_effort";
      "network_proxy"; "rollout_path";
    ]
  in
  let* () = no_duplicate_fields_r ctx j ("type" :: known) in
  let* session_id = req_string_field_r ctx j "session_id" in
  let* thread_id_opt = default_opt_string_field_r ctx j "thread_id" in
  let* forked_from_id = default_opt_string_field_r ctx j "forked_from_id" in
  let* parent_thread_id =
    default_opt_string_field_r ctx j "parent_thread_id"
  in
  let* thread_source =
    let* raw = default_opt_string_field_r ctx j "thread_source" in
    Ok (Option.map thread_source_of_string raw)
  in
  let* thread_name = default_opt_string_field_r ctx j "thread_name" in
  let* model = req_string_field_r ctx j "model" in
  let* model_provider_id = req_string_field_r ctx j "model_provider_id" in
  let* service_tier = default_opt_string_field_r ctx j "service_tier" in
  let* approval_policy =
    req_typed_field_r ctx j "approval_policy" Cfg.ask_for_approval_of_json
  in
  let* approvals_reviewer =
    match J.find "approvals_reviewer" j with
    | None -> Ok Cfg.Reviewer_user
    | Some v -> Cfg.approvals_reviewer_of_json v
  in
  let* cwd = req_string_field_r ctx j "cwd" in
  (* Upstream Wire decodes both profile fields: a malformed
     permission_profile or legacy sandbox_policy is a hard
     error even when the other is usable, and neither
     present is missing_field, never a fabricated disabled
     profile. *)
  let* sandbox_policy =
    default_opt_typed_field_r ctx j "sandbox_policy"
      Cfg.sandbox_policy_of_json
  in
  let* permission_profile_opt =
    default_opt_typed_field_r ctx j "permission_profile"
      Models.permission_profile_of_json
  in
  let* permission_profile =
    match (permission_profile_opt, sandbox_policy) with
    | Some profile, _ -> Ok profile
    | None, Some policy ->
        Ok (permission_profile_of_legacy_sandbox_policy ~cwd policy)
    | None, None ->
        Error (ctx ^ ": missing field `permission_profile`")
  in
  let* active_permission_profile =
    default_opt_typed_field_r ctx j "active_permission_profile"
      Models.active_permission_profile_of_json
  in
  let* reasoning_effort =
    default_opt_typed_field_r ctx j "reasoning_effort"
      Cfg.reasoning_effort_of_json
  in
  let* network_proxy =
    default_opt_typed_field_r ctx j "network_proxy"
      P.session_network_proxy_runtime_of_json
  in
  let* rollout_path = default_opt_string_field_r ctx j "rollout_path" in
  Ok
    {
      session_id;
      thread_id = Option.value thread_id_opt ~default:session_id;
      forked_from_id;
      parent_thread_id;
      thread_source;
      thread_name;
      model;
      model_provider_id;
      service_tier;
      approval_policy;
      approvals_reviewer;
      permission_profile;
      active_permission_profile;
      cwd;
      reasoning_effort;
      network_proxy;
      rollout_path;
      extra = extra_fields j known;
    }

let dynamic_tool_call_request_of_json_result j =
  let ctx = "DynamicToolCallRequest" in
  let* () =
    no_duplicate_fields_r ctx j
      [ "type"; "callId"; "turnId"; "startedAtMs"; "namespace"; "tool";
        "arguments" ]
  in
  let* _ = req_string_field_r ctx j "callId" in
  let* _ = req_string_field_r ctx j "turnId" in
  let* _ = default_int64_field_r ctx j "startedAtMs" in
  let* _ = default_opt_string_field_r ctx j "namespace" in
  let* _ = req_string_field_r ctx j "tool" in
  let* _ =
    match J.find "arguments" j with
    | Some _ -> Ok ()
    | None -> Error (ctx ^ ": missing field `arguments`")
  in
  Ok (dynamic_tool_call_request_of_json j)

let raw_response_item_event_of_json_result j =
  let ctx = "RawResponseItemEvent" in
  let* () = no_duplicate_fields_r ctx j [ "type"; "item" ] in
  let* item = req_typed_field_r ctx j "item" Models.response_item_of_json in
  Ok { item; extra = extra_fields j [ "item" ] }

let raw_response_completed_event_of_json_result j =
  let ctx = "RawResponseCompletedEvent" in
  let* () =
    no_duplicate_fields_r ctx j
      [ "type"; "response_id"; "guardian"; "token_usage"; "usage_metadata" ]
  in
  let* response_id = req_string_field_r ctx j "response_id" in
  let* guardian =
    default_opt_typed_field_r ctx j "guardian"
      P.guardian_response_attribution_of_json
  in
  let* token_usage =
    default_opt_typed_field_r ctx j "token_usage"
      token_usage_of_json_result
  in
  let* usage_metadata =
    default_opt_typed_field_r ctx j "usage_metadata"
      P.response_usage_metadata_of_json
  in
  Ok
    {
      response_id;
      guardian;
      token_usage;
      usage_metadata;
      extra =
        extra_fields j
          [ "response_id"; "guardian"; "token_usage"; "usage_metadata" ];
    }

(* PrivateSessionEvent is in-process upstream (serde(skip)
   variant); the externally tagged shape is the occx
   lossless convention, decoded strictly so a malformed
   payload cannot fabricate an interrupted TurnAborted. *)
let private_session_event_of_json_result j =
  let ctx = "PrivateSessionEvent" in
  let* () = no_duplicate_fields_r ctx j [ "type"; "thread_id"; "event" ] in
  let* thread_id = req_string_field_r ctx j "thread_id" in
  let* event =
    match J.find "event" j with
    | None -> Error (ctx ^ ": missing field `event`")
    | Some (J.Object [ ("RecordedItem", body) ]) ->
        let* item = raw_response_item_event_of_json_result body in
        Ok (Private_recorded_item item)
    | Some (J.Object [ ("TurnAborted", body) ]) ->
        let* aborted = turn_aborted_event_of_json_result body in
        Ok (Private_turn_aborted aborted)
    | Some (J.Object [ (other, _) ]) ->
        Error (Printf.sprintf "%s.event: unknown variant `%s`" ctx other)
    | Some _ -> Error (ctx ^ ".event: expected externally tagged object")
  in
  Ok { thread_id; event; extra = extra_fields j [ "thread_id"; "event" ] }

let collab_agent_spawn_begin_event_of_json_result j =
  let ctx = "CollabAgentSpawnBeginEvent" in
  let* () =
    no_duplicate_fields_r ctx j
      [ "type"; "call_id"; "started_at_ms"; "sender_thread_id"; "prompt";
        "model"; "reasoning_effort" ]
  in
  let* _ = req_string_field_r ctx j "call_id" in
  let* _ = default_int64_field_r ctx j "started_at_ms" in
  let* _ = req_string_field_r ctx j "sender_thread_id" in
  let* _ = req_string_field_r ctx j "prompt" in
  let* _ = req_string_field_r ctx j "model" in
  let* _ =
    req_typed_field_r ctx j "reasoning_effort" Cfg.reasoning_effort_of_json
  in
  Ok (collab_agent_spawn_begin_event_of_json j)

let collab_agent_interaction_begin_event_of_json_result j =
  let ctx = "CollabAgentInteractionBeginEvent" in
  let* () =
    no_duplicate_fields_r ctx j
      [ "type"; "call_id"; "started_at_ms"; "sender_thread_id";
        "receiver_thread_id"; "prompt" ]
  in
  let* _ = req_string_field_r ctx j "call_id" in
  let* _ = default_int64_field_r ctx j "started_at_ms" in
  let* _ = req_string_field_r ctx j "sender_thread_id" in
  let* _ = req_string_field_r ctx j "receiver_thread_id" in
  let* _ = req_string_field_r ctx j "prompt" in
  Ok (collab_agent_interaction_begin_event_of_json j)

let collab_close_begin_event_of_json_result j =
  let ctx = "CollabCloseBeginEvent" in
  let* () =
    no_duplicate_fields_r ctx j
      [ "type"; "call_id"; "started_at_ms"; "sender_thread_id";
        "receiver_thread_id" ]
  in
  let* _ = req_string_field_r ctx j "call_id" in
  let* _ = default_int64_field_r ctx j "started_at_ms" in
  let* _ = req_string_field_r ctx j "sender_thread_id" in
  let* _ = req_string_field_r ctx j "receiver_thread_id" in
  Ok (collab_close_begin_event_of_json j)

let collab_resume_begin_event_of_json_result j =
  let ctx = "CollabResumeBeginEvent" in
  let* () =
    no_duplicate_fields_r ctx j
      [ "type"; "call_id"; "started_at_ms"; "sender_thread_id";
        "receiver_thread_id"; "receiver_agent_nickname";
        "receiver_agent_role" ]
  in
  let* _ = req_string_field_r ctx j "call_id" in
  let* _ = default_int64_field_r ctx j "started_at_ms" in
  let* _ = req_string_field_r ctx j "sender_thread_id" in
  let* _ = req_string_field_r ctx j "receiver_thread_id" in
  let* _ = default_opt_string_field_r ctx j "receiver_agent_nickname" in
  let* _ = default_opt_string_field_r ctx j "receiver_agent_role" in
  Ok (collab_resume_begin_event_of_json j)

let sub_agent_activity_event_of_json_result j =
  let ctx = "SubAgentActivityEvent" in
  let* () =
    no_duplicate_fields_r ctx j
      [ "type"; "model"; "reasoning_effort"; "event_id"; "occurred_at_ms";
        "agent_thread_id"; "agent_path"; "kind" ]
  in
  let* _ = default_opt_string_field_r ctx j "model" in
  let* _ =
    default_opt_typed_field_r ctx j "reasoning_effort"
      Cfg.reasoning_effort_of_json
  in
  let* _ = req_string_field_r ctx j "event_id" in
  let* _ = default_int64_field_r ctx j "occurred_at_ms" in
  let* _ = req_string_field_r ctx j "agent_thread_id" in
  let* agent_path = req_string_field_r ctx j "agent_path" in
  let* _ = P.agent_path_of_string_result agent_path in
  let* _ =
    req_enum_field_r ctx j "kind" P.sub_agent_activity_kind_of_string
  in
  Ok (sub_agent_activity_event_of_json j)

let event_msg_of_json j =
  match J.opt_string j "type" with
  | Some "error" -> (
      match error_event_of_json_result j with
      | Ok e -> Ok (Error_event e)
      | Error e -> Error e)
  | Some "warning" -> (
      match warning_event_of_json_result j with
      | Ok message -> Ok (Warning_event { message })
      | Error e -> Error e)
  | Some "guardian_warning" -> (
      match warning_event_of_json_result j with
      | Ok message -> Ok (Guardian_warning_event { message })
      | Error e -> Error e)
  | Some "context_compacted" -> Ok Context_compacted_event
  | Some "thread_rolled_back" -> (
      match thread_rolled_back_event_of_json_result j with
      | Ok num_turns -> Ok (Thread_rolled_back_event { num_turns })
      | Error e -> Error e)
  | Some ("task_started" | "turn_started") -> (
      match turn_started_event_of_json_result j with
      | Ok e -> Ok (Turn_started_event e)
      | Error e -> Error e)
  | Some ("task_complete" | "turn_complete") -> (
      (* Terminal records stay readable with unknown future
         codex_error_info tags (serde other -> Other), but a
         known struct variant with a malformed payload is a
         hard decode error, not a silent None. *)
      match turn_complete_event_of_json_result j with
      | Ok e -> Ok (Turn_complete_event e)
      | Error e -> Error e)
  | Some "token_count" -> (
      match token_count_event_of_json_result j with
      | Ok (info, rate_limits) -> Ok (Token_count_event { info; rate_limits })
      | Error e -> Error e)
  | Some "agent_message" -> (
      match agent_message_event_of_json_result j with
      | Ok e -> Ok (Agent_message_event e)
      | Error e -> Error e)
  | Some "user_message" -> (
      match user_message_event_of_json_result j with
      | Ok e -> Ok (User_message_event e)
      | Error e -> Error e)
  | Some "agent_reasoning" -> (
      match agent_reasoning_event_of_json_result j with
      | Ok text -> Ok (Agent_reasoning_event { text })
      | Error e -> Error e)
  | Some "agent_reasoning_raw_content" -> (
      match agent_reasoning_raw_content_event_of_json_result j with
      | Ok text -> Ok (Agent_reasoning_raw_content_event { text })
      | Error e -> Error e)
  | Some "agent_reasoning_section_break" -> (
      match agent_reasoning_section_break_event_of_json_result j with
      | Ok (item_id, summary_index) ->
          Ok (Agent_reasoning_section_break_event { item_id; summary_index })
      | Error e -> Error e)
  | Some "session_configured" -> (
      match session_configured_event_of_json_result j with
      | Ok e -> Ok (Session_configured_event e)
      | Error e -> Error e)
  | Some "exec_approval_request" -> (
      match Approvals.exec_approval_request_of_json j with
      | Ok e -> Ok (Exec_approval_request_event e)
      | Error e -> Error e)
  | Some "apply_patch_approval_request" -> (
      match Approvals.apply_patch_approval_request_of_json j with
      | Ok e -> Ok (Apply_patch_approval_request_event e)
      | Error e -> Error e)
  | Some "plan_update" -> (
      match plan_update_event_of_json_result j with
      | Ok args -> Ok (Plan_update_event args)
      | Error e -> Error e)
  | Some "turn_aborted" -> (
      match turn_aborted_event_of_json_result j with
      | Ok e -> Ok (Turn_aborted_event e)
      | Error e -> Error e)
  | Some "shutdown_complete" -> Ok Shutdown_complete_event
  | Some "auth_recovery_started" -> (match auth_recovery_event_of_json_result j with Ok e -> Ok (AuthRecoveryStarted_event e) | Error e -> Error e)
  | Some "auth_recovery_completed" -> (match auth_recovery_event_of_json_result j with Ok e -> Ok (AuthRecoveryCompleted_event e) | Error e -> Error e)
  | Some "realtime_conversation_started" -> (match realtime_conversation_started_event_of_json_result j with Ok e -> Ok (RealtimeConversationStarted_event e) | Error e -> Error e)
  | Some "realtime_conversation_realtime" -> (match realtime_conversation_realtime_event_of_json_result j with Ok e -> Ok (RealtimeConversationRealtime_event e) | Error e -> Error e)
  | Some "realtime_conversation_closed" -> (match realtime_conversation_closed_event_of_json_result j with Ok e -> Ok (RealtimeConversationClosed_event e) | Error e -> Error e)
  | Some "realtime_conversation_sdp" -> (match realtime_conversation_sdp_event_of_json_result j with Ok e -> Ok (RealtimeConversationSdp_event e) | Error e -> Error e)
  | Some "model_reroute" -> (match model_reroute_event_of_json_result j with Ok e -> Ok (ModelReroute_event e) | Error e -> Error e)
  | Some "model_verification" -> (match model_verification_event_of_json_result j with Ok e -> Ok (ModelVerification_event e) | Error e -> Error e)
  | Some "turn_moderation_metadata" -> (match turn_moderation_metadata_event_of_json_result j with Ok e -> Ok (TurnModerationMetadata_event e) | Error e -> Error e)
  | Some "safety_buffering" -> (match safety_buffering_event_of_json_result j with Ok e -> Ok (SafetyBuffering_event e) | Error e -> Error e)
  | Some "thread_settings_applied" -> (match thread_settings_applied_event_of_json_result j with Ok e -> Ok (ThreadSettingsApplied_event e) | Error e -> Error e)
  | Some "environment_connected" -> (match environment_connection_event_of_json_result j with Ok e -> Ok (EnvironmentConnected_event e) | Error e -> Error e)
  | Some "environment_disconnected" -> (match environment_connection_event_of_json_result j with Ok e -> Ok (EnvironmentDisconnected_event e) | Error e -> Error e)
  | Some "thread_goal_updated" -> (match thread_goal_updated_event_of_json_result j with Ok e -> Ok (ThreadGoalUpdated_event e) | Error e -> Error e)
  | Some "thread_queue_changed" -> (match thread_queue_changed_event_of_json_result j with Ok e -> Ok (ThreadQueueChanged_event e) | Error e -> Error e)
  | Some "mcp_startup_update" -> (match mcp_startup_update_event_of_json_result j with Ok e -> Ok (McpStartupUpdate_event e) | Error e -> Error e)
  | Some "mcp_startup_complete" -> (match mcp_startup_complete_event_of_json_result j with Ok e -> Ok (McpStartupComplete_event e) | Error e -> Error e)
  | Some "mcp_tool_call_begin" -> (match mcp_tool_call_begin_event_of_json_result j with Ok e -> Ok (McpToolCallBegin_event e) | Error e -> Error e)
  | Some "mcp_tool_call_progress" -> (match mcp_tool_call_progress_event_of_json_result j with Ok e -> Ok (McpToolCallProgress_event e) | Error e -> Error e)
  | Some "mcp_tool_call_end" -> (match mcp_tool_call_end_event_of_json_result j with Ok e -> Ok (McpToolCallEnd_event e) | Error e -> Error e)
  | Some "web_search_begin" -> (match web_search_begin_event_of_json_result j with Ok e -> Ok (WebSearchBegin_event e) | Error e -> Error e)
  | Some "web_search_end" -> (match web_search_end_event_of_json_result j with Ok e -> Ok (WebSearchEnd_event e) | Error e -> Error e)
  | Some "image_generation_begin" -> (match image_generation_begin_event_of_json_result j with Ok e -> Ok (ImageGenerationBegin_event e) | Error e -> Error e)
  | Some "image_generation_end" -> (match image_generation_end_event_of_json_result j with Ok e -> Ok (ImageGenerationEnd_event e) | Error e -> Error e)
  | Some "exec_command_begin" -> (match exec_command_begin_event_of_json_result j with Ok e -> Ok (ExecCommandBegin_event e) | Error e -> Error e)
  | Some "exec_command_output_delta" -> (match exec_command_output_delta_event_of_json_result j with Ok e -> Ok (ExecCommandOutputDelta_event e) | Error e -> Error e)
  | Some "terminal_interaction" -> (match terminal_interaction_event_of_json_result j with Ok e -> Ok (TerminalInteraction_event e) | Error e -> Error e)
  | Some "exec_command_end" -> (match exec_command_end_event_of_json_result j with Ok e -> Ok (ExecCommandEnd_event e) | Error e -> Error e)
  | Some "view_image_tool_call" -> (match view_image_tool_call_event_of_json_result j with Ok e -> Ok (ViewImageToolCall_event e) | Error e -> Error e)
  | Some "request_permissions" -> (match request_permissions_event_of_json_result j with Ok e -> Ok (RequestPermissions_event e) | Error e -> Error e)
  | Some "request_user_input" -> (match request_user_input_event_of_json_result j with Ok e -> Ok (RequestUserInput_event e) | Error e -> Error e)
  | Some "dynamic_tool_call_request" -> (match dynamic_tool_call_request_of_json_result j with Ok e -> Ok (DynamicToolCallRequest_event e) | Error e -> Error e)
  | Some "dynamic_tool_call_response" -> (match dynamic_tool_call_response_event_of_json_result j with Ok e -> Ok (DynamicToolCallResponse_event e) | Error e -> Error e)
  | Some "elicitation_request" -> (match elicitation_request_event_of_json_result j with Ok e -> Ok (ElicitationRequest_event e) | Error e -> Error e)
  | Some "elicitation_abandoned" -> (match elicitation_abandoned_event_of_json_result j with Ok e -> Ok (ElicitationAbandoned_event e) | Error e -> Error e)
  | Some "guardian_assessment" -> (match guardian_assessment_event_of_json_result j with Ok e -> Ok (GuardianAssessment_event e) | Error e -> Error e)
  | Some "deprecation_notice" -> (match deprecation_notice_event_of_json_result j with Ok e -> Ok (DeprecationNotice_event e) | Error e -> Error e)
  | Some "stream_error" -> (match stream_error_event_of_json_result j with Ok e -> Ok (StreamError_event e) | Error e -> Error e)
  | Some "patch_apply_begin" -> (match patch_apply_begin_event_of_json_result j with Ok e -> Ok (PatchApplyBegin_event e) | Error e -> Error e)
  | Some "patch_apply_updated" -> (match patch_apply_updated_event_of_json_result j with Ok e -> Ok (PatchApplyUpdated_event e) | Error e -> Error e)
  | Some "patch_apply_end" -> (match patch_apply_end_event_of_json_result j with Ok e -> Ok (PatchApplyEnd_event e) | Error e -> Error e)
  | Some "turn_diff" -> (match turn_diff_event_of_json_result j with Ok e -> Ok (TurnDiff_event e) | Error e -> Error e)
  | Some "realtime_conversation_list_voices_response" -> (match realtime_conversation_list_voices_response_event_of_json_result j with Ok e -> Ok (RealtimeConversationListVoicesResponse_event e) | Error e -> Error e)
  | Some "entered_review_mode" -> (match entered_review_mode_event_of_json_result j with Ok e -> Ok (EnteredReviewMode_event e) | Error e -> Error e)
  | Some "exited_review_mode" -> (match exited_review_mode_event_of_json_result j with Ok e -> Ok (ExitedReviewMode_event e) | Error e -> Error e)
  | Some "raw_response_item" -> (match raw_response_item_event_of_json_result j with Ok e -> Ok (RawResponseItem_event e) | Error e -> Error e)
  | Some "raw_response_completed" -> (match raw_response_completed_event_of_json_result j with Ok e -> Ok (RawResponseCompleted_event e) | Error e -> Error e)
  | Some "private_session_event" -> (match private_session_event_of_json_result j with Ok e -> Ok (PrivateSessionEvent_event e) | Error e -> Error e)
  | Some "item_started" -> (
      match item_started_event_of_json_result j with
      | Ok e -> Ok (ItemStarted_event e)
      | Error e -> Error e)
  | Some "item_completed" -> (
      match item_completed_event_of_json_result j with
      | Ok e -> Ok (ItemCompleted_event e)
      | Error e -> Error e)
  | Some "hook_started" -> (
      match hook_started_event_of_json_result j with
      | Ok e -> Ok (HookStarted_event e)
      | Error e -> Error e)
  | Some "hook_completed" -> (
      match hook_completed_event_of_json_result j with
      | Ok e -> Ok (HookCompleted_event e)
      | Error e -> Error e)
  | Some "agent_message_content_delta" -> (
      match agent_message_content_delta_event_of_json_result j with
      | Ok e -> Ok (AgentMessageContentDelta_event e)
      | Error e -> Error e)
  | Some "plan_delta" -> (
      match plan_delta_event_of_json_result j with
      | Ok e -> Ok (PlanDelta_event e)
      | Error e -> Error e)
  | Some "reasoning_content_delta" -> (
      match reasoning_content_delta_event_of_json_result j with
      | Ok e -> Ok (ReasoningContentDelta_event e)
      | Error e -> Error e)
  | Some "reasoning_raw_content_delta" -> (
      match reasoning_raw_content_delta_event_of_json_result j with
      | Ok e -> Ok (ReasoningRawContentDelta_event e)
      | Error e -> Error e)
  | Some "collab_agent_spawn_begin" -> (match collab_agent_spawn_begin_event_of_json_result j with Ok e -> Ok (CollabAgentSpawnBegin_event e) | Error e -> Error e)
  | Some "collab_agent_spawn_end" -> (
      match collab_agent_spawn_end_event_of_json_result j with
      | Ok e -> Ok (CollabAgentSpawnEnd_event e)
      | Error e -> Error e)
  | Some "collab_agent_interaction_begin" -> (match collab_agent_interaction_begin_event_of_json_result j with Ok e -> Ok (CollabAgentInteractionBegin_event e) | Error e -> Error e)
  | Some "collab_agent_interaction_end" -> (
      match collab_agent_interaction_end_event_of_json_result j with
      | Ok e -> Ok (CollabAgentInteractionEnd_event e)
      | Error e -> Error e)
  | Some "collab_waiting_begin" -> (
      match collab_waiting_begin_event_of_json_result j with
      | Ok e -> Ok (CollabWaitingBegin_event e)
      | Error e -> Error e)
  | Some "collab_waiting_end" -> (
      match collab_waiting_end_event_of_json_result j with
      | Ok e -> Ok (CollabWaitingEnd_event e)
      | Error e -> Error e)
  | Some "collab_close_begin" -> (match collab_close_begin_event_of_json_result j with Ok e -> Ok (CollabCloseBegin_event e) | Error e -> Error e)
  | Some "collab_close_end" -> (
      match collab_close_end_event_of_json_result j with
      | Ok e -> Ok (CollabCloseEnd_event e)
      | Error e -> Error e)
  | Some "collab_resume_begin" -> (match collab_resume_begin_event_of_json_result j with Ok e -> Ok (CollabResumeBegin_event e) | Error e -> Error e)
  | Some "collab_resume_end" -> (
      match collab_resume_end_event_of_json_result j with
      | Ok e -> Ok (CollabResumeEnd_event e)
      | Error e -> Error e)
  | Some "sub_agent_activity" -> (match sub_agent_activity_event_of_json_result j with Ok e -> Ok (SubAgentActivity_event e) | Error e -> Error e)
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

(* ---------- Op payloads, fully typed (round 4) -----------------------
   Upstream: protocol.rs (ConversationStartParams, RealtimeAttachment
   Options, RealtimeSidebandTransport, Conversation{Audio,Text,Speech}
   Params, TurnSettingsUpdate/Outcome, ThreadSettingsOverrides,
   AdditionalContextEntry, ThreadMemoryMode, InterAgentCommunication
   above), turn_input.rs (TurnStartOptions, TurnInputSubmission,
   NotSubmittedReason, SuspendTurnOutcome, RecoverTurnRequest,
   PromptCacheTtl, CyberFallback types), request_country.rs,
   environment.rs (TurnEnvironmentRequest(s)/Selection(s),
   EnvironmentConfigState/Config, has_full_access),
   permission_profile_snapshot.rs, config_types.rs
   (WindowsSandboxLevel, ShellEnvironmentPolicy), hooks.rs
   (HookEventsToml/MatcherGroup/HookHandlerConfig).
   Op is in-process upstream (not serde): reply channels are callback
   shapes -- oneshot::Sender<T> = T -> bool (false = receiver dropped,
   tokio send Err), watch::Receiver<bool> = unit -> bool,
   mpsc Receiver/Sender<String> = unit -> string option / string -> bool.
   CodexResult<T> = (T, string) result (CodexErr wording carried as
   text; taxonomy in Codex_protocol_auxiliary_types). Reuse: none from ococ
   (opencode submission shapes carry opencode semantics). *)

type 'a oneshot_sender = 'a -> bool
type 'a codex_result = ('a, string) result

(* request_country.rs *)
type request_country =
  | Country_omitted
  | Country_unknown
  | Country_known of string

let request_country_default = Country_omitted
let request_country_unknown = Country_unknown
let cloudflare_tor_code = "T1"

let request_country_from_iso_code code =
  let code = J.rust_trim code in
  if String.lowercase_ascii code = String.lowercase_ascii cloudflare_tor_code
  then Ok (Country_known cloudflare_tor_code)
  else if
    String.length code <> 2
    || not
         (String.for_all
            (fun c -> (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z'))
            code)
  then Error "request country must be two ASCII letters or T1"
  else
    let code = String.uppercase_ascii code in
    if code = "XX" then Ok Country_unknown else Ok (Country_known code)

let request_country_known_country = function
  | Country_known code -> Some code
  | Country_omitted | Country_unknown -> None

let request_country_is_omitted = function Country_omitted -> true | _ -> false

let request_country_to_json country =
  match request_country_known_country country with
  | Some code -> J.String code
  | None -> J.Null

(* config_types.rs WindowsSandboxLevel (kebab-case) *)
type windows_sandbox_level =
  | Windows_sandbox_disabled
  | Windows_sandbox_restricted_token
  | Windows_sandbox_elevated

let windows_sandbox_level_to_string = function
  | Windows_sandbox_disabled -> "disabled"
  | Windows_sandbox_restricted_token -> "restricted-token"
  | Windows_sandbox_elevated -> "elevated"

let windows_sandbox_level_of_string = function
  | "disabled" -> Some Windows_sandbox_disabled
  | "restricted-token" -> Some Windows_sandbox_restricted_token
  | "elevated" -> Some Windows_sandbox_elevated
  | _ -> None

let windows_sandbox_level_default = Windows_sandbox_disabled

(* config_types.rs ShellEnvironmentPolicy + EnvironmentVariablePattern
   (WildMatchPattern<'*','?'>); populate_env in Codex_protocol_auxiliary_types *)
type environment_variable_pattern = {
  evp_pattern : string;
  evp_case_insensitive : bool;
}

let environment_variable_pattern_new pattern =
  { evp_pattern = pattern; evp_case_insensitive = false }

let environment_variable_pattern_new_case_insensitive pattern =
  { evp_pattern = pattern; evp_case_insensitive = true }

let environment_variable_pattern_matches pattern name =
  let pat, name =
    if pattern.evp_case_insensitive then
      (String.lowercase_ascii pattern.evp_pattern, String.lowercase_ascii name)
    else (pattern.evp_pattern, name)
  in
  let lp = String.length pat and ln = String.length name in
  let memo = Hashtbl.create 64 in
  let rec go i j =
    match Hashtbl.find_opt memo (i, j) with
    | Some v -> v
    | None ->
        let v =
          if i >= lp then j >= ln
          else
            match pat.[i] with
            | '*' -> go (i + 1) j || (j < ln && go i (j + 1))
            | '?' -> j < ln && go (i + 1) (j + 1)
            | c -> j < ln && name.[j] = c && go (i + 1) (j + 1)
        in
        Hashtbl.replace memo (i, j) v;
        v
  in
  go 0 0

type shell_environment_policy_inherit =
  | Inherit_core
  | Inherit_all
  | Inherit_none

type shell_environment_policy = {
  sep_inherit : shell_environment_policy_inherit;
  sep_ignore_default_excludes : bool;
  sep_exclude : environment_variable_pattern list;
  sep_set : (string * string) list;
  sep_include_only : environment_variable_pattern list;
  sep_use_profile : bool;
}

let shell_environment_policy_default =
  {
    sep_inherit = Inherit_all;
    sep_ignore_default_excludes = true;
    sep_exclude = [];
    sep_set = [];
    sep_include_only = [];
    sep_use_profile = false;
  }

(* hooks.rs HookEventsToml / MatcherGroup / HookHandlerConfig *)
type hook_failure_policy = Hook_on_failure_continue | Hook_on_failure_block

let hook_failure_policy_to_string = function
  | Hook_on_failure_continue -> "continue"
  | Hook_on_failure_block -> "block"

type hook_handler_config =
  | Hook_handler_command of {
      command : string;
      command_windows : string option;
      timeout_sec : int64 option;
      async_ : bool;
      status_message : string option;
      on_failure : hook_failure_policy option;
      include_workspace_roots : bool;
      additional_context_limit : int64 option;
    }
  | Hook_handler_mcp_tool of {
      server : string;
      tool : string;
      input : (string * J.t) list; (* Map<String,Value>, TOML-representable *)
      timeout_sec : int64 option;
      status_message : string option;
      on_failure : hook_failure_policy option;
      include_workspace_roots : bool;
      additional_context_limit : int64 option;
    }
  | Hook_handler_prompt
  | Hook_handler_agent

let max_mcp_hook_context_tokens = 10_000

type matcher_group = {
  matcher : string option;
  hooks : hook_handler_config list;
}

type hook_events_toml = {
  pre_model_request : matcher_group list;
  post_model_request : matcher_group list;
  pre_tool_use : matcher_group list;
  permission_request : matcher_group list;
  post_tool_use : matcher_group list;
  pre_compact : matcher_group list;
  post_compact : matcher_group list;
  session_start : matcher_group list;
  session_end : matcher_group list;
  user_prompt_submit : matcher_group list;
  subagent_start : matcher_group list;
  subagent_stop : matcher_group list;
  stop : matcher_group list;
  interrupt : matcher_group list;
}

let hook_events_toml_default =
  {
    pre_model_request = [];
    post_model_request = [];
    pre_tool_use = [];
    permission_request = [];
    post_tool_use = [];
    pre_compact = [];
    post_compact = [];
    session_start = [];
    session_end = [];
    user_prompt_submit = [];
    subagent_start = [];
    subagent_stop = [];
    stop = [];
    interrupt = [];
  }

let hook_events_toml_groups e =
  [
    e.pre_model_request; e.post_model_request; e.pre_tool_use;
    e.permission_request; e.post_tool_use; e.pre_compact; e.post_compact;
    e.session_start; e.session_end; e.user_prompt_submit; e.subagent_start;
    e.subagent_stop; e.stop; e.interrupt;
  ]

let hook_events_toml_is_empty e =
  List.for_all (fun groups -> groups = []) (hook_events_toml_groups e)

let hook_events_toml_handler_count e =
  hook_events_toml_groups e
  |> List.concat
  |> List.fold_left (fun acc g -> acc + List.length g.hooks) 0

(* hooks.rs strict serde form (unit-test round 11): internally
   tagged by "type"; no deny_unknown_fields anywhere in this
   file, so unknown (even duplicated) fields are ignored, but
   duplicated known fields -- including the commandWindows /
   command_windows alias pair -- are duplicate-field errors.
   Option fields accept explicit null; defaulted bool/Vec
   fields reject null.  MCP tool input must be representable
   in TOML: no null anywhere, no u64 above i64::MAX. *)
let hook_failure_policy_of_string = function
  | "continue" -> Some Hook_on_failure_continue
  | "block" -> Some Hook_on_failure_block
  | _ -> None

let hook_failure_policy_of_string_result s =
  match hook_failure_policy_of_string s with
  | Some p -> Ok p
  | None ->
      Error
        (Printf.sprintf
           "unknown variant `%s`, expected `continue` or `block`" s)

let default_bool_field_r ctx j key =
  match J.find key j with
  | None -> Ok false
  | Some (J.Bool b) -> Ok b
  | Some _ -> Error (Printf.sprintf "%s.%s: expected bool" ctx key)

let toml_representable_json v =
  let rec go = function
    | J.Null -> false
    | J.Bool _ | J.String _ -> true
    | J.Number n ->
        (* serde_json Number: is_u64 && !is_i64 rejects; i64,
           negative and f64 spellings are representable *)
        let integer_spelling =
          not
            (String.contains n '.' || String.contains n 'e'
            || String.contains n 'E')
        in
        not
          (integer_spelling
          && J.json_number_is_u64 { J.number_text = n }
          && not (J.json_number_is_i64 { J.number_text = n }))
    | J.Array xs -> List.for_all go xs
    | J.Object fields -> List.for_all (fun (_, x) -> go x) fields
  in
  go v

let hook_handler_config_of_json_result j =
  let ctx = "HookHandlerConfig" in
  let* () = no_duplicate_fields_r ctx j [ "type" ] in
  let* tag = req_string_field_r ctx j "type" in
  match tag with
  | "command" ->
      let* () =
        no_duplicate_fields_r ctx j
          [
            "command";
            "commandWindows";
            "command_windows";
            "timeout";
            "async";
            "statusMessage";
            "onFailure";
            "includeWorkspaceRoots";
            "additionalContextLimit";
          ]
      in
      let* () =
        if
          J.find "commandWindows" j <> None
          && J.find "command_windows" j <> None
        then Error (ctx ^ ": duplicate field `commandWindows`")
        else Ok ()
      in
      let* command = req_string_field_r ctx j "command" in
      let* command_windows =
        match J.find "commandWindows" j with
        | Some _ -> default_opt_string_field_r ctx j "commandWindows"
        | None -> default_opt_string_field_r ctx j "command_windows"
      in
      let* timeout_sec = default_opt_u64_field_r ctx j "timeout" in
      let* async_ = default_bool_field_r ctx j "async" in
      let* status_message =
        default_opt_string_field_r ctx j "statusMessage"
      in
      let* on_failure =
        default_opt_enum_field_r ctx j "onFailure"
          hook_failure_policy_of_string
      in
      let* include_workspace_roots =
        default_bool_field_r ctx j "includeWorkspaceRoots"
      in
      let* additional_context_limit =
        default_opt_u64_field_r ctx j "additionalContextLimit"
      in
      Ok
        (Hook_handler_command
           {
             command;
             command_windows;
             timeout_sec;
             async_;
             status_message;
             on_failure;
             include_workspace_roots;
             additional_context_limit;
           })
  | "mcp_tool" ->
      let* () =
        no_duplicate_fields_r ctx j
          [
            "server";
            "tool";
            "input";
            "timeout";
            "statusMessage";
            "onFailure";
            "includeWorkspaceRoots";
            "additionalContextLimit";
          ]
      in
      let* server = req_string_field_r ctx j "server" in
      let* tool = req_string_field_r ctx j "tool" in
      let* input =
        match J.find "input" j with
        | None -> Ok []
        | Some (J.Object fields) ->
            if List.for_all (fun (_, v) -> toml_representable_json v) fields
            then Ok fields
            else Error "MCP hook input must be representable as TOML"
        | Some _ -> Error (ctx ^ ".input: expected object")
      in
      let* timeout_sec = default_opt_u64_field_r ctx j "timeout" in
      let* status_message =
        default_opt_string_field_r ctx j "statusMessage"
      in
      let* on_failure =
        default_opt_enum_field_r ctx j "onFailure"
          hook_failure_policy_of_string
      in
      let* include_workspace_roots =
        default_bool_field_r ctx j "includeWorkspaceRoots"
      in
      let* additional_context_limit =
        default_opt_u64_field_r ctx j "additionalContextLimit"
      in
      Ok
        (Hook_handler_mcp_tool
           {
             server;
             tool;
             input;
             timeout_sec;
             status_message;
             on_failure;
             include_workspace_roots;
             additional_context_limit;
           })
  | "prompt" -> Ok Hook_handler_prompt
  | "agent" -> Ok Hook_handler_agent
  | other ->
      Error
        (Printf.sprintf
           "unknown variant `%s`, expected one of `command`, \
            `mcp_tool`, `prompt`, `agent`"
           other)

let hook_handler_config_to_json = function
  | Hook_handler_command
      {
        command;
        command_windows;
        timeout_sec;
        async_;
        status_message;
        on_failure;
        include_workspace_roots;
        additional_context_limit;
      } ->
      J.obj
        [
          ("type", J.some (J.String "command"));
          ("command", J.some (J.String command));
          ( "commandWindows",
            J.some
              (match command_windows with
               | Some s -> J.String s
               | None -> J.Null) );
          ( "timeout",
            J.some
              (match timeout_sec with
               | Some i -> J.int64 i
               | None -> J.Null) );
          ("async", J.some (J.Bool async_));
          ( "statusMessage",
            J.some
              (match status_message with
               | Some s -> J.String s
               | None -> J.Null) );
          ( "onFailure",
            J.opt
              (fun p -> J.String (hook_failure_policy_to_string p))
              on_failure );
          ( "includeWorkspaceRoots",
            if include_workspace_roots then J.some (J.Bool true)
            else None );
          ( "additionalContextLimit",
            J.opt J.int64 additional_context_limit );
        ]
  | Hook_handler_mcp_tool
      {
        server;
        tool;
        input;
        timeout_sec;
        status_message;
        on_failure;
        include_workspace_roots;
        additional_context_limit;
      } ->
      J.obj
        [
          ("type", J.some (J.String "mcp_tool"));
          ("server", J.some (J.String server));
          ("tool", J.some (J.String tool));
          ("input", J.some (J.Object input));
          ( "timeout",
            J.some
              (match timeout_sec with
               | Some i -> J.int64 i
               | None -> J.Null) );
          ( "statusMessage",
            J.some
              (match status_message with
               | Some s -> J.String s
               | None -> J.Null) );
          ( "onFailure",
            J.opt
              (fun p -> J.String (hook_failure_policy_to_string p))
              on_failure );
          ( "includeWorkspaceRoots",
            if include_workspace_roots then J.some (J.Bool true)
            else None );
          ( "additionalContextLimit",
            J.opt J.int64 additional_context_limit );
        ]
  | Hook_handler_prompt ->
      J.obj [ ("type", J.some (J.String "prompt")) ]
  | Hook_handler_agent ->
      J.obj [ ("type", J.some (J.String "agent")) ]

let matcher_group_of_json_result j =
  let ctx = "MatcherGroup" in
  let* () = no_duplicate_fields_r ctx j [ "matcher"; "hooks" ] in
  let* matcher = default_opt_string_field_r ctx j "matcher" in
  let* hooks =
    match J.find "hooks" j with
    | None -> Ok []
    | Some (J.Array xs) ->
        let rec go acc = function
          | [] -> Ok (List.rev acc)
          | x :: rest -> (
              match hook_handler_config_of_json_result x with
              | Ok h -> go (h :: acc) rest
              | Error e -> Error e)
        in
        go [] xs
    | Some _ -> Error (ctx ^ ".hooks: expected array")
  in
  Ok { matcher; hooks }

let matcher_group_to_json g =
  J.obj
    [
      ( "matcher",
        J.some
          (match g.matcher with
           | Some s -> J.String s
           | None -> J.Null) );
      ( "hooks",
        J.some (J.Array (List.map hook_handler_config_to_json g.hooks)) );
    ]

let hook_events_toml_field_names =
  [
    "PreModelRequest";
    "PostModelRequest";
    "PreToolUse";
    "PermissionRequest";
    "PostToolUse";
    "PreCompact";
    "PostCompact";
    "SessionStart";
    "SessionEnd";
    "UserPromptSubmit";
    "SubagentStart";
    "SubagentStop";
    "Stop";
    "Interrupt";
  ]

let hook_events_toml_of_json_result j =
  let ctx = "HookEventsToml" in
  let* () = no_duplicate_fields_r ctx j hook_events_toml_field_names in
  let groups key =
    match J.find key j with
    | None -> Ok []
    | Some (J.Array xs) ->
        let rec go acc = function
          | [] -> Ok (List.rev acc)
          | x :: rest -> (
              match matcher_group_of_json_result x with
              | Ok g -> go (g :: acc) rest
              | Error e -> Error e)
        in
        go [] xs
    | Some _ -> Error (Printf.sprintf "%s.%s: expected array" ctx key)
  in
  let* pre_model_request = groups "PreModelRequest" in
  let* post_model_request = groups "PostModelRequest" in
  let* pre_tool_use = groups "PreToolUse" in
  let* permission_request = groups "PermissionRequest" in
  let* post_tool_use = groups "PostToolUse" in
  let* pre_compact = groups "PreCompact" in
  let* post_compact = groups "PostCompact" in
  let* session_start = groups "SessionStart" in
  let* session_end = groups "SessionEnd" in
  let* user_prompt_submit = groups "UserPromptSubmit" in
  let* subagent_start = groups "SubagentStart" in
  let* subagent_stop = groups "SubagentStop" in
  let* stop = groups "Stop" in
  let* interrupt = groups "Interrupt" in
  Ok
    {
      pre_model_request;
      post_model_request;
      pre_tool_use;
      permission_request;
      post_tool_use;
      pre_compact;
      post_compact;
      session_start;
      session_end;
      user_prompt_submit;
      subagent_start;
      subagent_stop;
      stop;
      interrupt;
    }

let hook_events_toml_to_json e =
  J.obj
    (List.map2
       (fun name groups ->
         ( name,
           J.some (J.Array (List.map matcher_group_to_json groups)) ))
       hook_events_toml_field_names (hook_events_toml_groups e))

(* permission_profile_snapshot.rs *)
type profile_workspace_root = { pwr_uri : P.path_uri }

let profile_workspace_root_of_path_uri uri = { pwr_uri = uri }

let profile_workspace_root_of_abs_path path =
  { pwr_uri = Codex_path_uri.from_abs_path path }

let profile_workspace_root_as_uri root = root.pwr_uri

(* PartialEq compares stored URI spelling, no Windows case folding *)
let profile_workspace_root_equal a b =
  P.path_uri_to_string a.pwr_uri = P.path_uri_to_string b.pwr_uri

type permission_profile_snapshot = {
  pps_permission_profile : Models.permission_profile;
  pps_active_permission_profile : Models.active_permission_profile option;
  pps_profile_workspace_roots : profile_workspace_root list;
}

let permission_profile_snapshot_legacy permission_profile =
  {
    pps_permission_profile = permission_profile;
    pps_active_permission_profile = None;
    pps_profile_workspace_roots = [];
  }

let permission_profile_snapshot_active permission_profile active =
  {
    pps_permission_profile = permission_profile;
    pps_active_permission_profile = Some active;
    pps_profile_workspace_roots = [];
  }

let permission_profile_snapshot_active_with_roots permission_profile active roots =
  {
    pps_permission_profile = permission_profile;
    pps_active_permission_profile = Some active;
    pps_profile_workspace_roots = roots;
  }

(* environment.rs plugins config *)
type plugins_default_config = { pdc_enabled : bool }

let plugins_default_config_default = { pdc_enabled = true }

type environment_plugin_config = { epc_enabled : bool option }

type environment_plugins_config = {
  epg_default : plugins_default_config option;
  epg_plugins : (string * environment_plugin_config) list;
  epg_invalid_plugin_ids : string list; (* BTreeSet, serde skip *)
}

let environment_plugins_config_default =
  { epg_default = None; epg_plugins = []; epg_invalid_plugin_ids = [] }

(* environment.rs plugins strict serde form (unit-test
   round 11): EnvironmentPluginsConfig flattens a BTreeMap
   of plugin entries beside the renamed "_default";
   invalid_plugin_ids is serde-skip (never on the wire, empty
   after decode).  EnvironmentPluginConfig is
   deny_unknown_fields; PluginsDefaultConfig ignores unknown
   keys (its deny_unknown_fields is schemars-only) and
   enabled defaults true.  Plugin entries decode sorted
   (BTreeMap) and serialize in that order. *)
let plugins_default_config_of_json_result j =
  let ctx = "PluginsDefaultConfig" in
  let* () = no_duplicate_fields_r ctx j [ "enabled" ] in
  match J.find "enabled" j with
  | None -> Ok plugins_default_config_default
  | Some (J.Bool b) -> Ok { pdc_enabled = b }
  | Some _ -> Error (ctx ^ ".enabled: expected bool")

let plugins_default_config_to_json c =
  J.obj [ ("enabled", J.some (J.Bool c.pdc_enabled)) ]

let environment_plugin_config_of_json_result j =
  let ctx = "EnvironmentPluginConfig" in
  match j with
  | J.Object fields ->
      let* () =
        match
          List.find_opt (fun (k, _) -> k <> "enabled") fields
        with
        | Some (k, _) ->
            Error (Printf.sprintf "%s: unknown field `%s`" ctx k)
        | None -> Ok ()
      in
      let* () = no_duplicate_fields_r ctx j [ "enabled" ] in
      let* enabled = default_opt_bool_field_r ctx j "enabled" in
      Ok { epc_enabled = enabled }
  | _ -> Error (ctx ^ ": expected object")

let environment_plugin_config_to_json c =
  J.obj [ ("enabled", J.opt J.bool c.epc_enabled) ]

let environment_plugins_config_of_json_result j =
  let ctx = "EnvironmentPluginsConfig" in
  match j with
  | J.Object fields ->
      let* () = no_duplicate_fields_r ctx j [ "_default" ] in
      let* default =
        match J.find "_default" j with
        | None | Some J.Null -> Ok None
        | Some v -> (
            match plugins_default_config_of_json_result v with
            | Ok c -> Ok (Some c)
            | Error e -> Error e)
      in
      let entries =
        List.filter (fun (k, _) -> k <> "_default") fields
      in
      let rec go acc = function
        | [] -> Ok (List.rev acc)
        | (name, v) :: rest -> (
            match environment_plugin_config_of_json_result v with
            | Ok c -> go ((name, c) :: acc) rest
            | Error e -> Error e)
      in
      let* plugins = go [] entries in
      (* BTreeMap: sorted keys, duplicate keys last-wins *)
      let plugins =
        List.sort (fun (a, _) (b, _) -> String.compare a b) plugins
        |> List.fold_left
             (fun acc (name, c) ->
               match acc with
               | (n, _) :: rest when n = name -> (name, c) :: rest
               | _ -> (name, c) :: acc)
             []
        |> List.rev
      in
      Ok
        {
          epg_default = default;
          epg_plugins = plugins;
          epg_invalid_plugin_ids = [];
        }
  | _ -> Error (ctx ^ ": expected object")

let environment_plugins_config_to_json cfg =
  let plugins =
    List.sort
      (fun (a, _) (b, _) -> String.compare a b)
      cfg.epg_plugins
  in
  J.obj
    (("_default", J.opt plugins_default_config_to_json cfg.epg_default)
     :: List.map
          (fun (name, c) ->
            (name, J.some (environment_plugin_config_to_json c)))
          plugins)

(* Owner-managed policy payloads owned by config/network crates
   upstream (RequirementsExecPolicy, EnvironmentNetworkPolicy):
   named records carrying their wire JSON until those lines type
   them; not anonymous J.t op payloads.  EnvironmentMcpPolicy is
   protocol-owned (protocol/src/mcp_policy.rs) and typed since
   round 27 in Codex_protocol_config_mcp_policy_surface. *)
type requirements_exec_policy = { rep_wire : J.t }

type environment_mcp_policy =
  Codex_protocol_config_mcp_policy_surface.environment_mcp_policy
type environment_network_policy = { enp_wire : J.t }

type environment_config = {
  ec_environment_hooks : hook_events_toml;
  ec_allow_login_shell : bool;
  ec_workspace_roots : P.path_uri list;
  ec_permission_profile : permission_profile_snapshot;
  ec_shell_environment_policy : shell_environment_policy;
  ec_windows_sandbox_level : windows_sandbox_level;
  ec_windows_sandbox_type : Items.sandbox_type;
  ec_use_legacy_landlock : bool;
  ec_exec_policy : requirements_exec_policy option;
  ec_plugins : environment_plugins_config;
  ec_mcp_policy : environment_mcp_policy option;
  ec_network_policy : environment_network_policy option;
  ec_selected_capability_roots : selected_capability_root list;
}

type environment_config_state =
  | Env_config_from_thread
  | Env_config_pending
  | Env_config_ready of environment_config
  | Env_config_failed of string

(* environment.rs has_full_access *)
let has_full_access approval_policy thread_profile environments =
  approval_policy = Cfg.Never
  &&
  match environments with
  | [] -> thread_profile = Models.Permission_disabled
  | _ ->
      List.for_all
        (function
          | Env_config_from_thread ->
              thread_profile = Models.Permission_disabled
          | Env_config_ready config ->
              config.ec_permission_profile.pps_permission_profile
              = Models.Permission_disabled
          | Env_config_pending | Env_config_failed _ -> false)
        environments

type turn_environment_request = {
  ter_environment_id : string;
  ter_cwd : P.path_uri;
  ter_workspace_roots : P.path_uri list;
  ter_config : environment_config_state;
}

type turn_environment_selection = {
  tes_environment_id : string;
  tes_cwd : P.path_uri;
  tes_workspace_roots : P.path_uri list;
  tes_config : environment_config_state;
  tes_selected_capability_roots : (int * selected_capability_root) list; (* EnvironmentCapabilityRoots *)
}

let turn_environment_selection_new request roots =
  {
    tes_selected_capability_roots =
      capability_roots_for_environment request.ter_environment_id roots;
    tes_environment_id = request.ter_environment_id;
    tes_cwd = request.ter_cwd;
    tes_workspace_roots = request.ter_workspace_roots;
    tes_config = request.ter_config;
  }

let turn_environment_selection_select_all requests roots =
  requests
  |> List.map (fun r -> turn_environment_selection_new r roots)
  |> List.sort (fun a b ->
         String.compare a.tes_environment_id b.tes_environment_id)

let turn_environment_selection_has_same_workspace a b =
  a.tes_environment_id = b.tes_environment_id
  && P.path_uri_to_string a.tes_cwd = P.path_uri_to_string b.tes_cwd
  && List.map P.path_uri_to_string a.tes_workspace_roots
     = List.map P.path_uri_to_string b.tes_workspace_roots

let turn_environment_selection_into_request selection =
  {
    ter_environment_id = selection.tes_environment_id;
    ter_cwd = selection.tes_cwd;
    ter_workspace_roots = selection.tes_workspace_roots;
    ter_config = selection.tes_config;
  }

type turn_environment_requests = {
  ters_legacy_fallback_cwd : string; (* AbsolutePathBuf *)
  ters_environment_requests : turn_environment_request list;
}

type turn_environment_selections = {
  tess_legacy_fallback_cwd : string;
  tess_environments : turn_environment_selection list;
}

let turn_environment_requests_select requests roots =
  {
    tess_legacy_fallback_cwd = requests.ters_legacy_fallback_cwd;
    tess_environments =
      turn_environment_selection_select_all requests.ters_environment_requests
        roots;
  }

let turn_environment_selections_into_requests selections =
  {
    ters_legacy_fallback_cwd = selections.tess_legacy_fallback_cwd;
    ters_environment_requests =
      List.map turn_environment_selection_into_request
        selections.tess_environments;
  }

(* protocol.rs ThreadSettingsOverrides / TurnSettingsUpdate *)
type thread_settings_overrides = {
  tso_request_country : request_country option;
  tso_environments : turn_environment_requests option;
  tso_runtime_workspace_roots : string list option; (* AbsolutePathBuf *)
  tso_profile_workspace_roots : profile_workspace_root list option;
  tso_approval_policy : Cfg.ask_for_approval option;
  tso_approvals_reviewer : Cfg.approvals_reviewer option;
  tso_sandbox_policy : Cfg.sandbox_policy option;
  tso_permission_profile : Models.permission_profile option;
  tso_active_permission_profile : Models.active_permission_profile option;
  tso_windows_sandbox_level : windows_sandbox_level option;
  tso_model : string option;
  tso_effort : Cfg.reasoning_effort option option;
  tso_summary : Cfg.reasoning_summary option;
  tso_service_tier : string option option;
  tso_collaboration_mode : Cfg.collaboration_mode option;
  tso_personality : Cfg.personality option;
  tso_disabled_plugin_ids : string list option;
}

let thread_settings_overrides_default =
  {
    tso_request_country = None;
    tso_environments = None;
    tso_runtime_workspace_roots = None;
    tso_profile_workspace_roots = None;
    tso_approval_policy = None;
    tso_approvals_reviewer = None;
    tso_sandbox_policy = None;
    tso_permission_profile = None;
    tso_active_permission_profile = None;
    tso_windows_sandbox_level = None;
    tso_model = None;
    tso_effort = None;
    tso_summary = None;
    tso_service_tier = None;
    tso_collaboration_mode = None;
    tso_personality = None;
    tso_disabled_plugin_ids = None;
  }

type turn_settings_update = {
  tsu_request_country : request_country option;
  tsu_approvals_reviewer : Cfg.approvals_reviewer option;
  tsu_environments : turn_environment_request list option;
  tsu_model : string option;
  tsu_effort : Cfg.reasoning_effort option option;
  tsu_summary : Cfg.reasoning_summary option;
  tsu_service_tier : string option option;
}

let turn_settings_update_default =
  {
    tsu_request_country = None;
    tsu_approvals_reviewer = None;
    tsu_environments = None;
    tsu_model = None;
    tsu_effort = None;
    tsu_summary = None;
    tsu_service_tier = None;
  }

type turn_settings_update_outcome =
  | Turn_settings_applied
  | Turn_settings_target_unavailable
  | Turn_settings_rejected of { reason : string }

(* protocol.rs AdditionalContextEntry *)
type additional_context_kind = Additional_untrusted | Additional_application

type additional_context_entry = {
  ace_value : string;
  ace_kind : additional_context_kind;
  ace_name : string option;
}

let additional_context_entry_new value kind =
  { ace_value = value; ace_kind = kind; ace_name = None }

let additional_context_entry_with_name entry name =
  { entry with ace_name = Some name }

let additional_context_entry_validate entry =
  match entry.ace_name with
  | None -> Ok ()
  | Some name ->
      if entry.ace_kind = Additional_application then
        Error "additional context name is only supported for untrusted context"
      else if
        name = "" || String.length name > 64
        || not (name.[0] >= 'a' && name.[0] <= 'z')
        || not
             (String.for_all
                (fun c ->
                  (c >= 'a' && c <= 'z') || (c >= '0' && c <= '9') || c = '_')
                name)
      then Error "additional context name must match [a-z][a-z0-9_]{0,63}"
      else Ok ()

(* protocol.rs W3cTraceContext / GitSha / ThreadMemoryMode *)
type w3c_trace_context = {
  traceparent : string option;
  tracestate : string option;
}

let w3c_trace_context_to_json t =
  J.obj
    [
      ("traceparent", J.opt (fun s -> J.String s) t.traceparent);
      ("tracestate", J.opt (fun s -> J.String s) t.tracestate);
    ]

let w3c_trace_context_of_json j =
  {
    traceparent = J.opt_string j "traceparent";
    tracestate = J.opt_string j "tracestate";
  }

type git_sha = string

type thread_memory_mode = Memory_enabled | Memory_disabled

let thread_memory_mode_to_string = function
  | Memory_enabled -> "enabled"
  | Memory_disabled -> "disabled"

let thread_memory_mode_of_string = function
  | "enabled" -> Some Memory_enabled
  | "disabled" -> Some Memory_disabled
  | _ -> None

(* turn_input.rs *)
type suspend_turn_outcome =
  | Suspended of { turn_id : string }
  | Suspend_not_active
  | Suspend_unsupported_task

type prompt_cache_ttl = Prompt_cache_30m | Prompt_cache_12h

let prompt_cache_ttl_to_string = function
  | Prompt_cache_30m -> "30m"
  | Prompt_cache_12h -> "12h"

type cyber_fallback_mode = Cyber_fallback_auto | Cyber_fallback_offer

type cyber_fallback_outcome =
  | Cyber_answered
  | Cyber_refused
  | Cyber_failed
  | Cyber_cancelled

type cyber_fallback_phase =
  | Cyber_phase_offer
  | Cyber_phase_started
  | Cyber_phase_finished of cyber_fallback_outcome

type cyber_fallback_progress = {
  cfp_turn_id : string;
  cfp_recovery_id : string;
  cfp_from_model : string;
  cfp_to_model : string;
  cfp_to_program : cyber_access_program;
  cfp_phase : cyber_fallback_phase;
}

(* CyberFallbackProgressSink: send returns false when listener lost *)
type cyber_fallback_request = {
  cfr_mode : cyber_fallback_mode;
  cfr_progress : cyber_fallback_progress -> bool;
}

type turn_start_options = {
  tsopt_client_turn_id : string option;
  tsopt_inferred_workspace_kind : string option;
  tsopt_turn_trigger : string option;
  tsopt_final_output_json_schema : J.t option; (* upstream Value *)
  tsopt_direct_only_tool_namespaces : string list option;
  tsopt_service_tier : string option;
  tsopt_prompt_cache_ttl : prompt_cache_ttl option;
  tsopt_parent_turn_id : string option;
  tsopt_initiating_agent_path : string option; (* AgentPath *)
  tsopt_root_turn_id : string option;
  tsopt_cyber_access_program : cyber_access_program option;
  tsopt_cyber_fallback : cyber_fallback_request option;
  tsopt_inherited_client_metadata : (string * string) list;
}

let turn_start_options_default =
  {
    tsopt_client_turn_id = None;
    tsopt_inferred_workspace_kind = None;
    tsopt_turn_trigger = None;
    tsopt_final_output_json_schema = None;
    tsopt_direct_only_tool_namespaces = None;
    tsopt_service_tier = None;
    tsopt_prompt_cache_ttl = None;
    tsopt_parent_turn_id = None;
    tsopt_initiating_agent_path = None;
    tsopt_root_turn_id = None;
    tsopt_cyber_access_program = None;
    tsopt_cyber_fallback = None;
    tsopt_inherited_client_metadata = [];
  }

type not_submitted_reason =
  | Not_submitted_superseded
  | Not_submitted_server_draining
  | Not_submitted_not_idle
  | Not_submitted_pending_trigger_turn
  | Not_submitted_plan_mode
  | Not_submitted_no_active_turn
  | Not_submitted_expected_turn_mismatch of { expected : string; actual : string }
  | Not_submitted_active_turn_not_steerable of {
      turn_kind : P.non_steerable_turn_kind;
    }
  | Not_submitted_active_turn_output_schema_mismatch
  | Not_submitted_empty_input

type turn_input_submission =
  | Submission_accepted
  | Submission_started of {
      turn_id : string;
      root_turn_id : string;
      user_item_uuid : string option;
    }
  | Submission_steered of {
      turn_id : string;
      root_turn_id : string;
      user_item_uuid : string option;
    }
  | Submission_not_submitted of { reason : not_submitted_reason }

type recover_turn_request = {
  rtr_turn_id : string;
  rtr_thread_settings : thread_settings_overrides;
  rtr_trace : w3c_trace_context option;
  rtr_prompt_cache_ttl : prompt_cache_ttl option;
  rtr_cyber_access_program : cyber_access_program option;
}

(* protocol.rs realtime conversation params *)
type realtime_output_modality = Realtime_output_text | Realtime_output_audio

let realtime_output_modality_to_string = function
  | Realtime_output_text -> "text"
  | Realtime_output_audio -> "audio"

let realtime_output_modality_of_string = function
  | "text" -> Some Realtime_output_text
  | "audio" -> Some Realtime_output_audio
  | _ -> None

type conversation_text_role = Text_role_user | Text_role_developer | Text_role_assistant

let conversation_text_role_to_string = function
  | Text_role_user -> "user"
  | Text_role_developer -> "developer"
  | Text_role_assistant -> "assistant"

let conversation_text_role_of_string = function
  | "user" -> Some Text_role_user
  | "developer" -> Some Text_role_developer
  | "assistant" -> Some Text_role_assistant
  | _ -> None

let conversation_text_role_default = Text_role_user

type conversation_text_params = {
  ctp_text : string;
  ctp_role : conversation_text_role;
}

type conversation_audio_params = { cap_frame : P.realtime_audio_frame }
type conversation_speech_params = { csp_text : string }

type conversation_start_transport =
  | Transport_websocket
  | Transport_webrtc of { sdp : string }
  | Transport_existing_call of {
      call_id : string;
      sideband_base_url : string option;
    }

type conversation_start_params = {
  csp_client_managed_handoffs : bool;
  csp_delegation_ack_filler : bool option;
  csp_flush_transcript_tail_on_session_end : bool;
  csp_codex_responses_as_items : bool;
  csp_codex_response_item_prefix : string option;
  csp_codex_response_handoff_mode : P.codex_response_handoff_mode;
  csp_backend_reasoning_status : bool;
  csp_codex_response_handoff_channel_prefixes :
    (string * string list) list option;
  csp_model : string option;
  csp_output_modality : realtime_output_modality;
  csp_include_startup_context : bool;
  csp_initial_items : conversation_text_params list;
  csp_realtime_start_instructions : string option;
  csp_realtime_end_instructions : string option;
  csp_prompt : string option option;
  csp_realtime_session_id : string option;
  csp_voice_session_id : string option;
  csp_transport : conversation_start_transport option;
  csp_version : P.realtime_conversation_version option;
}

(* ConversationStartParams Debug (protocol.rs): text,
   instructions and transport endpoints can contain credentials,
   so only output_modality, the initial-items count and version
   are rendered, non-exhaustively. *)
let conversation_start_params_debug params =
  let modality =
    match params.csp_output_modality with
    | Realtime_output_text -> "Text"
    | Realtime_output_audio -> "Audio"
  in
  let version =
    match params.csp_version with
    | None -> "None"
    | Some P.Realtime_v1 -> "Some(V1)"
    | Some P.Realtime_v2 -> "Some(V2)"
    | Some P.Realtime_v3 -> "Some(V3)"
  in
  Printf.sprintf
    "ConversationStartParams { output_modality: %s, \
     initial_items_count: %d, version: %s, .. }"
    modality
    (List.length params.csp_initial_items)
    version

type realtime_existing_call_auth =
  | Existing_call_model_provider
  | Existing_call_external_headers

type realtime_attachment_options = {
  rao_cancel : (unit -> bool) option; (* watch::Receiver<bool> *)
  rao_start_before_ms : int64 option; (* SystemTime, epoch ms *)
  rao_existing_call_auth : realtime_existing_call_auth;
  rao_attest_realtime_origin : bool;
}

let realtime_attachment_options_default =
  {
    rao_cancel = None;
    rao_start_before_ms = None;
    rao_existing_call_auth = Existing_call_model_provider;
    rao_attest_realtime_origin = false;
  }

type realtime_sideband_transport = {
  rst_incoming : unit -> string option; (* mpsc::Receiver<String> *)
  rst_outgoing : string -> bool; (* mpsc::Sender<String> *)
}

(* ---------- Op (protocol.rs; in-process, not serde) ---------- *)
type op =
  | Op_interrupt
  | Op_interrupt_agent
  | Op_interrupt_if_no_pending_input of {
      turn_id : string;
      reply : bool oneshot_sender;
    }
  | Op_clean_background_terminals
  | Op_realtime_conversation_start of conversation_start_params
  | Op_realtime_conversation_attach of {
      params : conversation_start_params;
      options : realtime_attachment_options;
      reply : unit codex_result oneshot_sender;
    }
  | Op_realtime_conversation_attach_stream of {
      params : conversation_start_params;
      transport : realtime_sideband_transport;
      reply : unit codex_result oneshot_sender;
    }
  | Op_realtime_conversation_audio of conversation_audio_params
  | Op_realtime_conversation_text of conversation_text_params
  | Op_realtime_conversation_speech of conversation_speech_params
  | Op_realtime_conversation_close
  | Op_realtime_conversation_end of {
      realtime_session_id : string;
      reply : unit codex_result oneshot_sender;
    }
  | Op_realtime_conversation_detach of {
      realtime_session_id : string;
      reply : unit codex_result oneshot_sender;
    }
  | Op_realtime_conversation_list_voices
  | Op_recover_turn of {
      thread_settings : thread_settings_overrides;
      start_options : turn_start_options;
      reply : turn_input_submission codex_result oneshot_sender;
    }
  | Op_suspend_turn_and_shutdown of {
      reply : suspend_turn_outcome codex_result oneshot_sender;
    }
  | Op_thread_settings of {
      thread_settings : thread_settings_overrides;
      reply : unit codex_result oneshot_sender option;
    }
  | Op_replace_dynamic_tools of {
      tools : dynamic_tool_spec list;
      reply : unit codex_result oneshot_sender;
    }
  | Op_turn_settings of {
      turn_id : string;
      update : turn_settings_update;
      reply : turn_settings_update_outcome oneshot_sender;
    }
  | Op_inter_agent_communication of {
      communication : inter_agent_communication;
      start_options : turn_start_options;
    }
  | Op_exec_approval of {
      id : string;
      turn_id : string option;
      decision : Approvals.review_decision;
    }
  | Op_patch_approval of { id : string; decision : Approvals.review_decision }
  | Op_cancel_patch_approval of { id : string; turn_id : string }
  | Op_resolve_elicitation of {
      server_name : string;
      request_id : P.request_id;
      decision : P.elicitation_action;
      content : J.t option; (* upstream Option<Value> *)
      meta : J.t option; (* upstream Option<Value> *)
    }
  | Op_dynamic_tool_response of { id : string; response : P.dynamic_tool_response }
  | Op_dynamic_tool_result of { id : string; response : P.dynamic_tool_call_result }
  | Op_refresh_mcp_servers
  | Op_reload_user_config
  | Op_compact
  | Op_set_thread_memory_mode of { mode : thread_memory_mode }
  | Op_review of { review_request : P.review_request }
  | Op_approve_guardian_denied_action of { event : guardian_assessment_event }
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

(* EventMsg::guardian_command_start (protocol.rs) *)
let event_msg_guardian_command_start = function
  | GuardianAssessment_event assessment
    when assessment.status = P.Guardian_in_progress
         && (match assessment.action with
             | P.Guardian_command _ | P.Guardian_execve _ -> true
             | _ -> false) -> (
      match assessment.target_item_id with
      | Some target -> Some (target, assessment.started_at_ms)
      | None -> None)
  | _ -> None

(* ---------- EventMsg pure display-text layer --------------------------
   Primary textual payload per variant, no styling (T7 owns TUI
   rendering). Sources: user_message_preview, review_format render,
   items display layer, FinalOutput wording for token counts is in
   token_usage display helpers above. *)
let event_msg_display_text = function
  | Error_event e -> e.message
  | Warning_event { message } -> message
  | Guardian_warning_event { message } -> message
  | Context_compacted_event -> ""
  | Thread_rolled_back_event _ -> ""
  | Turn_started_event _ -> ""
  | Turn_complete_event e -> Option.value e.last_agent_message ~default:""
  | Token_count_event _ -> ""
  | Agent_message_event e -> e.message
  | User_message_event e -> Option.value (user_message_preview e) ~default:""
  | Agent_reasoning_event { text } -> text
  | Agent_reasoning_raw_content_event { text } -> text
  | Agent_reasoning_section_break_event _ -> ""
  | Session_configured_event _ -> ""
  | Exec_approval_request_event e -> String.concat " " e.command
  | Apply_patch_approval_request_event e ->
      String.concat "\n" (List.map fst e.changes)
  | Plan_update_event args ->
      String.concat "\n"
        (List.map (fun p -> p.P.pia_step) args.P.upa_plan)
  | Turn_aborted_event _ -> ""
  | Shutdown_complete_event -> ""
  | Network_approval_resolved_event _ -> ""
  | Permission_reply_error_event { message } -> message
  | AuthRecoveryStarted_event e -> e.message
  | AuthRecoveryCompleted_event e -> e.message
  | RealtimeConversationStarted_event _ -> ""
  | RealtimeConversationRealtime_event _ -> ""
  | RealtimeConversationClosed_event e -> Option.value e.reason ~default:""
  | RealtimeConversationSdp_event _ -> ""
  | ModelReroute_event _ -> ""
  | ModelVerification_event _ -> ""
  | TurnModerationMetadata_event _ -> ""
  | SafetyBuffering_event _ -> ""
  | ThreadSettingsApplied_event _ -> ""
  | EnvironmentConnected_event _ -> ""
  | EnvironmentDisconnected_event _ -> ""
  | ThreadGoalUpdated_event e -> e.goal.P.goal_objective
  | ThreadQueueChanged_event _ -> ""
  | McpStartupUpdate_event _ -> ""
  | McpStartupComplete_event _ -> ""
  | McpToolCallBegin_event e -> e.invocation.P.mi_tool
  | McpToolCallProgress_event e -> e.message
  | McpToolCallEnd_event e -> (
      match e.result with
      | P.Mcp_result_ok result ->
          result.P.ctr_content
          |> List.filter_map P.mcp_plain_output_text
          |> String.concat "\n"
      | P.Mcp_result_err message -> message)
  | WebSearchBegin_event _ -> ""
  | WebSearchEnd_event e -> e.query
  | ImageGenerationBegin_event _ -> ""
  | ImageGenerationEnd_event e -> Option.value e.revised_prompt ~default:""
  | ExecCommandBegin_event e -> String.concat " " e.command
  | ExecCommandOutputDelta_event e -> e.chunk
  | TerminalInteraction_event e -> e.stdin
  | ExecCommandEnd_event e -> e.aggregated_output
  | ViewImageToolCall_event e -> e.path
  | RequestPermissions_event e -> Option.value e.reason ~default:""
  | RequestUserInput_event e ->
      String.concat "\n"
        (List.map (fun q -> q.P.ruiq_question) e.questions)
  | DynamicToolCallRequest_event e -> e.tool
  | DynamicToolCallResponse_event e ->
      String.concat "\n"
        (List.map Items.dynamic_content_display_text e.content_items)
  | ElicitationRequest_event e -> (
      match e.request with
      | P.Elicit_user_verification { title; _ } -> title
      | P.Elicit_form { message; _ } -> message
      | P.Elicit_openai_form { message; _ } -> message
      | P.Elicit_openai_elicitation_form { message; _ } -> message
      | P.Elicit_url { message; _ } -> message)
  | ElicitationAbandoned_event _ -> ""
  | GuardianAssessment_event e -> Option.value e.rationale ~default:""
  | DeprecationNotice_event e -> e.summary
  | StreamError_event e -> e.message
  | PatchApplyBegin_event e -> String.concat "\n" (List.map fst e.changes)
  | PatchApplyUpdated_event e -> String.concat "\n" (List.map fst e.changes)
  | PatchApplyEnd_event e -> e.stdout
  | TurnDiff_event e -> e.unified_diff
  | RealtimeConversationListVoicesResponse_event _ -> ""
  | EnteredReviewMode_event e -> Option.value e.user_facing_hint ~default:""
  | ExitedReviewMode_event e -> (
      match e.review_output with
      | Some output -> P.render_review_output_text output
      | None -> "")
  | RawResponseItem_event e -> Items.response_item_display_text e.item
  | RawResponseCompleted_event _ -> ""
  | PrivateSessionEvent_event e -> (
      match e.event with
      | Private_recorded_item item ->
          Items.response_item_display_text item.item
      | Private_turn_aborted _ -> "")
  | ItemStarted_event e -> Items.turn_item_display_text e.item
  | ItemCompleted_event e -> Items.turn_item_display_text e.item
  | HookStarted_event _ -> ""
  | HookCompleted_event e ->
      String.concat "\n"
        (List.map (fun entry -> entry.P.hoe_text) e.run.P.hrs_entries)
  | AgentMessageContentDelta_event e -> e.delta
  | PlanDelta_event e -> e.delta
  | ReasoningContentDelta_event e -> e.delta
  | ReasoningRawContentDelta_event e -> e.delta
  | CollabAgentSpawnBegin_event e -> e.prompt
  | CollabAgentSpawnEnd_event e -> e.prompt
  | CollabAgentInteractionBegin_event e -> e.prompt
  | CollabAgentInteractionEnd_event e -> e.prompt
  | CollabWaitingBegin_event _ -> ""
  | CollabWaitingEnd_event _ -> ""
  | CollabCloseBegin_event _ -> ""
  | CollabCloseEnd_event _ -> ""
  | CollabResumeBegin_event _ -> ""
  | CollabResumeEnd_event _ -> ""
  | SubAgentActivity_event e -> e.agent_path
  | Raw_event _ -> ""
