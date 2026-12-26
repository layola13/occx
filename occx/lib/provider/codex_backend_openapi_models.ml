(* Provider backend openapi models semantics.
   Scope: generated backend OpenAPI models
   (codex-backend-openapi-models/src/models/*.rs), crate
   goldens registry extension, root adoption trace, and the
   precision-corner checks for local_providers/agent_registration/backend_openapi.
   Reuse (iron rule, copy-style): no ocaml_opencode_lib link;
   Codex_json / Codex_encoding_utilities and the live_interpreter-connector_runtime precision surfaces
   executed, not re-derived. The struct/enum registry below
   is transcribed field-by-field from the generated upstream
   models (wire name, Rust type spelling, serde presence
   regime). Transcription only: no network/login/dialogue. *)
module J = Codex_json
module U = Codex_encoding_utilities
module Local_providers = Codex_local_providers_websocket
module Agent_registration = Codex_agent_registration_verification
module Connector_goldens = Codex_connector_goldens_adoption

(* ================================================================== *)
(* 10. Backend OpenAPI models (generated; lib.rs has no hand types)   *)
(* ================================================================== *)

(* Presence regimes in the generated code:
   - Required: plain field; an Option<T> here serializes
     null, and serde derive still defaults a missing Option
     field to None on decode (analytics.rs style).
   - Skip_none: skip_serializing_if Option::is_none; decode
     defaults a missing field to None.
   - Double_option: Option<Option<T>> with serde_with
     double_option + default + skip when outer None: missing
     -> None (absent), explicit null -> Some(None), value ->
     Some(Some(v)); serialization mirrors it exactly. *)
type openapi_presence = Required | Skip_none | Double_option

let openapi_struct_registry =
  [
    ("additional_rate_limit_details.rs", "AdditionalRateLimitDetails",
     [ ("limit_name", "String", Required); ("metered_feature", "String", Required); ("rate_limit", "Option<Option<Box<models::RateLimitStatusDetails>>>", Double_option) ]);
    ("analytics.rs", "ActiveUsersSummary",
     [ ("total_users", "i64", Required); ("clients", "Vec<ClientActiveUsersCount>", Required); ("models", "Option<Vec<ModelActivitySummary>>", Required) ]);
    ("analytics.rs", "ClientActiveUsersCount",
     [ ("client_id", "String", Required); ("users", "i64", Required) ]);
    ("analytics.rs", "ClientWorkspaceUsageCount",
     [ ("client_id", "String", Required); ("users", "i64", Required); ("threads", "i64", Required); ("turns", "i64", Required); ("credits", "f64", Required); ("cost_usd", "Option<String>", Required); ("on_demand_credits", "Option<f64>", Required); ("uncached_text_input_tokens", "Option<i64>", Required); ("cached_text_input_tokens", "Option<i64>", Required); ("text_output_tokens", "Option<i64>", Required); ("text_total_tokens", "Option<i64>", Required) ]);
    ("analytics.rs", "ConsumptionUsageGroup",
     [ ("dimensions", "std::collections::BTreeMap<String, String>", Required); ("is_other", "Option<bool>", Required); ("credits", "f64", Required); ("on_demand_credits", "Option<f64>", Required); ("uncached_text_input_tokens", "Option<i64>", Required); ("cached_text_input_tokens", "Option<i64>", Required); ("text_output_tokens", "Option<i64>", Required); ("text_total_tokens", "Option<i64>", Required); ("total_tokens", "Option<i64>", Required) ]);
    ("analytics.rs", "CreditUsageEventBySurface",
     [ ("date", "String", Required); ("product_surface", "String", Required); ("credit_amount", "f64", Required); ("usage_id", "Option<String>", Required) ]);
    ("analytics.rs", "CreditUsageEventsResponse",
     [ ("data", "Vec<CreditUsageEventBySurface>", Required) ]);
    ("analytics.rs", "CurrentUserCreditUsageDatum",
     [ ("date", "String", Required); ("values", "std::collections::BTreeMap<String, f64>", Required) ]);
    ("analytics.rs", "CurrentUserCreditUsageResponse",
     [ ("breakdown", "String", Required); ("data", "Vec<CurrentUserCreditUsageDatum>", Required); ("series", "Vec<CurrentUserCreditUsageSeries>", Required); ("unit", "Option<String>", Required); ("data_freshness_ts", "Option<String>", Required) ]);
    ("analytics.rs", "CurrentUserCreditUsageSeries",
     [ ("key", "String", Required); ("label", "String", Required); ("total", "f64", Required) ]);
    ("analytics.rs", "DailyProductSurfaceUsage",
     [ ("attribution", "Option<Vec<PersonalUsageAttribution>>", Required); ("date", "String", Required); ("product_surface_usage_values", "std::collections::BTreeMap<String, f64>", Required); ("premium_usage_values", "Option<ProductSurfacePremiumUsageValues>", Required); ("models", "Option<Vec<ModelUsage>>", Required); ("groups", "Option<Vec<ConsumptionUsageGroup>>", Required) ]);
    ("analytics.rs", "DailyProductSurfaceUsageResponse",
     [ ("data", "Vec<DailyProductSurfaceUsage>", Required); ("units", "Option<String>", Required); ("data_freshness_ts", "Option<String>", Required); ("group_by", "Option<String>", Required); ("breakdown_by", "Option<Vec<String>>", Required) ]);
    ("analytics.rs", "DailySkillUsageMetricsResponse",
     [ ("data", "Vec<DailySkillUsageOverview>", Required); ("data_freshness_ts", "Option<String>", Required); ("group_by", "Option<String>", Required) ]);
    ("analytics.rs", "DailySkillUsageOverview",
     [ ("date", "String", Required); ("skill_usage_overviews", "Vec<SkillUsageOverview>", Required) ]);
    ("analytics.rs", "DailyWorkspaceUsageCount",
     [ ("date", "String", Required); ("totals", "WorkspaceUsageCount", Required); ("clients", "Vec<ClientWorkspaceUsageCount>", Required); ("models", "Option<Vec<ModelUsage>>", Required); ("groups", "Option<Vec<WorkspaceUsageGroup>>", Required) ]);
    ("analytics.rs", "DailyWorkspaceUsageCountResponse",
     [ ("data", "Vec<DailyWorkspaceUsageCount>", Required); ("balance_unit", "Option<String>", Required); ("active_users_summary", "Option<ActiveUsersSummary>", Required); ("group_by", "Option<String>", Required); ("breakdown_by", "Option<Vec<String>>", Required) ]);
    ("analytics.rs", "ModelActivitySummary",
     [ ("model", "String", Required); ("users", "i64", Required); ("threads", "i64", Required); ("turns", "i64", Required) ]);
    ("analytics.rs", "ModelUsage",
     [ ("model", "String", Required); ("speed", "Option<String>", Required); ("credits", "f64", Required); ("cost_usd", "Option<String>", Required); ("users", "Option<i64>", Required); ("threads", "Option<i64>", Required); ("turns", "Option<i64>", Required); ("on_demand_credits", "Option<f64>", Required); ("uncached_text_input_tokens", "Option<i64>", Required); ("cached_text_input_tokens", "Option<i64>", Required); ("text_output_tokens", "Option<i64>", Required); ("text_total_tokens", "Option<i64>", Required); ("total_tokens", "Option<i64>", Required) ]);
    ("analytics.rs", "PersonalUsageAttribution",
     [ ("thread_source", "String", Required); ("turn_trigger", "String", Required); ("model", "String", Required); ("surface", "String", Required); ("value", "f64", Required) ]);
    ("analytics.rs", "PluginUsageBucket",
     [ ("date", "String", Required); ("plugin_usage_overviews", "Vec<PluginUsageOverview>", Required) ]);
    ("analytics.rs", "PluginUsageMetricsResponse",
     [ ("data", "Vec<PluginUsageBucket>", Required); ("data_freshness_ts", "Option<String>", Required); ("group_by", "Option<String>", Required) ]);
    ("analytics.rs", "PluginUsageOverview",
     [ ("plugin_id", "Option<String>", Required); ("plugin_name", "String", Required); ("display_name", "String", Required); ("marketplace", "Option<String>", Required); ("invocation_counts", "i64", Required) ]);
    ("analytics.rs", "ProductSurfacePremiumUsageValues",
     [ ("total_usage_credits", "std::collections::BTreeMap<String, f64>", Required); ("credit_usage_credits", "std::collections::BTreeMap<String, f64>", Required); ("uncached_text_input_tokens_by_surface", "std::collections::BTreeMap<String, i64>", Required); ("cached_text_input_tokens_by_surface", "std::collections::BTreeMap<String, i64>", Required); ("text_output_tokens_by_surface", "std::collections::BTreeMap<String, i64>", Required); ("text_total_tokens_by_surface", "std::collections::BTreeMap<String, i64>", Required); ("total_tokens_by_surface", "Option<std::collections::BTreeMap<String, i64>>", Required) ]);
    ("analytics.rs", "SkillUsageOverview",
     [ ("skill_name", "String", Required); ("display_name", "String", Required); ("skill_ids", "Vec<String>", Required); ("invocation_counts", "i64", Required) ]);
    ("analytics.rs", "WorkspaceUsageCount",
     [ ("users", "i64", Required); ("threads", "i64", Required); ("turns", "i64", Required); ("credits", "f64", Required); ("cost_usd", "Option<String>", Required); ("on_demand_credits", "Option<f64>", Required); ("uncached_text_input_tokens", "Option<i64>", Required); ("cached_text_input_tokens", "Option<i64>", Required); ("text_output_tokens", "Option<i64>", Required); ("text_total_tokens", "Option<i64>", Required) ]);
    ("analytics.rs", "WorkspaceUsageGroup",
     [ ("dimensions", "std::collections::BTreeMap<String, String>", Required); ("is_other", "Option<bool>", Required); ("users", "i64", Required); ("turns", "i64", Required); ("cost_usd", "Option<String>", Required) ]);
    ("code_task_details_response.rs", "CodeTaskDetailsResponse",
     [ ("task", "Box<models::TaskResponse>", Required); ("current_user_turn", "Option<std::collections::HashMap<String, serde_json::Value>>", Skip_none); ("current_assistant_turn", "Option<std::collections::HashMap<String, serde_json::Value>>", Skip_none); ("current_diff_task_turn", "Option<std::collections::HashMap<String, serde_json::Value>>", Skip_none) ]);
    ("config_bundle_response.rs", "ConfigBundleResponse",
     [ ("config_toml", "Option<Option<Box<models::DeliveredConfigToml>>>", Double_option); ("requirements_toml", "Option<Option<Box<models::DeliveredRequirementsToml>>>", Double_option) ]);
    ("config_file_response.rs", "ConfigFileResponse",
     [ ("contents", "Option<String>", Skip_none); ("sha256", "Option<String>", Skip_none); ("updated_at", "Option<String>", Skip_none); ("updated_by_user_id", "Option<String>", Skip_none) ]);
    ("credit_status_details.rs", "CreditStatusDetails",
     [ ("has_credits", "bool", Required); ("unlimited", "bool", Required); ("balance", "Option<Option<String>>", Double_option); ("approx_local_messages", "Option<Option<Vec<serde_json::Value>>>", Double_option); ("approx_cloud_messages", "Option<Option<Vec<serde_json::Value>>>", Double_option) ]);
    ("delivered_config_toml.rs", "DeliveredConfigToml",
     [ ("enterprise_managed", "Option<Option<Vec<models::DeliveredTomlFragment>>>", Double_option); ("managed_layers", "Option<Option<Box<models::DeliveredManagedLayers>>>", Double_option) ]);
    ("delivered_managed_layers.rs", "DeliveredManagedLayers",
     [ ("baseline", "Vec<models::DeliveredTomlFragment>", Required); ("system_overlay", "Vec<models::DeliveredTomlFragment>", Required) ]);
    ("delivered_requirements_toml.rs", "DeliveredRequirementsToml",
     [ ("enterprise_managed", "Option<Option<Vec<models::DeliveredTomlFragment>>>", Double_option); ("managed_layers", "Option<Option<Box<models::DeliveredManagedLayers>>>", Double_option) ]);
    ("delivered_toml_fragment.rs", "DeliveredTomlFragment",
     [ ("id", "String", Required); ("name", "String", Required); ("contents", "String", Required) ]);
    ("external_pull_request_response.rs", "ExternalPullRequestResponse",
     [ ("id", "String", Required); ("assistant_turn_id", "String", Required); ("pull_request", "Box<models::GitPullRequest>", Required); ("codex_updated_sha", "Option<String>", Skip_none) ]);
    ("git_pull_request.rs", "GitPullRequest",
     [ ("number", "i32", Required); ("url", "String", Required); ("state", "String", Required); ("merged", "bool", Required); ("mergeable", "bool", Required); ("draft", "Option<bool>", Skip_none); ("title", "Option<String>", Skip_none); ("body", "Option<String>", Skip_none); ("base", "Option<String>", Skip_none); ("head", "Option<String>", Skip_none); ("base_sha", "Option<String>", Skip_none); ("head_sha", "Option<String>", Skip_none); ("merge_commit_sha", "Option<String>", Skip_none); ("comments", "Option<serde_json::Value>", Skip_none); ("diff", "Option<serde_json::Value>", Skip_none); ("user", "Option<serde_json::Value>", Skip_none) ]);
    ("paginated_list_task_list_item_.rs", "PaginatedListTaskListItem",
     [ ("items", "Vec<models::TaskListItem>", Required); ("cursor", "Option<String>", Skip_none) ]);
    ("rate_limit_status_details.rs", "RateLimitStatusDetails",
     [ ("allowed", "bool", Required); ("limit_reached", "bool", Required); ("primary_window", "Option<Option<Box<models::RateLimitWindowSnapshot>>>", Double_option); ("secondary_window", "Option<Option<Box<models::RateLimitWindowSnapshot>>>", Double_option) ]);
    ("rate_limit_status_payload.rs", "RateLimitStatusPayload",
     [ ("plan_type", "PlanType", Required); ("rate_limit", "Option<Option<Box<models::RateLimitStatusDetails>>>", Double_option); ("credits", "Option<Option<Box<models::CreditStatusDetails>>>", Double_option); ("spend_control", "Option<Option<Box<models::SpendControlStatusDetails>>>", Double_option); ("additional_rate_limits", "Option<Option<Vec<models::AdditionalRateLimitDetails>>>", Double_option); ("rate_limit_reached_type", "Option<Option<RateLimitReachedType>>", Double_option) ]);
    ("rate_limit_status_payload.rs", "RateLimitReachedType",
     [ ("type", "RateLimitReachedKind", Required) ]);
    ("rate_limit_window_snapshot.rs", "RateLimitWindowSnapshot",
     [ ("used_percent", "i32", Required); ("limit_window_seconds", "i32", Required); ("reset_after_seconds", "i32", Required); ("reset_at", "i32", Required) ]);
    ("spend_control_limit_details.rs", "SpendControlLimitDetails",
     [ ("source", "Option<Option<String>>", Double_option); ("unit", "Option<String>", Skip_none); ("limit", "String", Required); ("used", "String", Required); ("remaining", "String", Required); ("used_percent", "i32", Required); ("remaining_percent", "i32", Required); ("reset_after_seconds", "i32", Required); ("reset_at", "i32", Required) ]);
    ("spend_control_status_details.rs", "SpendControlStatusDetails",
     [ ("reached", "bool", Required); ("individual_limit", "Option<Option<Box<models::SpendControlLimitDetails>>>", Double_option) ]);
    ("task_list_item.rs", "TaskListItem",
     [ ("id", "String", Required); ("title", "String", Required); ("has_generated_title", "Option<bool>", Skip_none); ("updated_at", "Option<f64>", Skip_none); ("created_at", "Option<f64>", Skip_none); ("task_status_display", "Option<std::collections::HashMap<String, serde_json::Value>>", Skip_none); ("archived", "bool", Required); ("has_unread_turn", "bool", Required); ("pull_requests", "Option<Vec<models::ExternalPullRequestResponse>>", Skip_none) ]);
    ("task_response.rs", "TaskResponse",
     [ ("id", "String", Required); ("created_at", "Option<f64>", Skip_none); ("title", "String", Required); ("has_generated_title", "Option<bool>", Skip_none); ("current_turn_id", "Option<String>", Skip_none); ("has_unread_turn", "Option<bool>", Skip_none); ("denormalized_metadata", "Option<std::collections::HashMap<String, serde_json::Value>>", Skip_none); ("archived", "bool", Required); ("external_pull_requests", "Vec<models::ExternalPullRequestResponse>", Required) ]);
  ]

let openapi_enum_registry =
  [
    ("rate_limit_status_payload.rs", "RateLimitReachedKind",
     [ ("rate_limit_reached", "RateLimitReached", false); ("workspace_owner_credits_depleted", "WorkspaceOwnerCreditsDepleted", false); ("workspace_member_credits_depleted", "WorkspaceMemberCreditsDepleted", false); ("workspace_owner_usage_limit_reached", "WorkspaceOwnerUsageLimitReached", false); ("workspace_member_usage_limit_reached", "WorkspaceMemberUsageLimitReached", false); ("unknown", "Unknown", true) ]);
    ("rate_limit_status_payload.rs", "PlanType",
     [ ("guest", "Guest", false); ("free", "Free", false); ("go", "Go", false); ("plus", "Plus", false); ("pro", "Pro", false); ("prolite", "ProLite", false); ("promax", "ProMax", false); ("free_workspace", "FreeWorkspace", false); ("team", "Team", false); ("self_serve_business_prolite", "SelfServeBusinessProLite", false); ("self_serve_business_usage_based", "SelfServeBusinessUsageBased", false); ("business", "Business", false); ("ent26", "Ent26", false); ("hc_consumption", "HcConsumption", false); ("law", "Law", false); ("finserv", "FinServ", false); ("enterprise_cbp_automation", "EnterpriseCbpAutomation", false); ("enterprise_cbp_usage_based", "EnterpriseCbpUsageBased", false); ("education", "Education", false); ("quorum", "Quorum", false); ("k12", "K12", false); ("enterprise", "Enterprise", false); ("edu", "Edu", false); ("edu_plus", "EduPlus", false); ("edu_pro", "EduPro", false); ("sci", "Sci", false); ("sci_plus", "SciPlus", false); ("unknown", "Unknown", true) ]);
  ]

let openapi_registry_counts =
  ( List.length openapi_struct_registry,
    List.fold_left
      (fun acc (_, _, fields) -> acc + List.length fields)
      0 openapi_struct_registry,
    List.length openapi_enum_registry,
    List.fold_left
      (fun acc (_, _, variants) -> acc + List.length variants)
      0 openapi_enum_registry )

(* Registry invariant: wire names unique within a struct,
   exactly the two enums carry an `other` catch-all and it is
   the last variant spelling "unknown". *)
let openapi_registry_valid =
  let structs_ok =
    List.for_all
      (fun (_, _, fields) ->
        let names = List.map (fun (w, _, _) -> w) fields in
        List.length names
        = List.length (List.sort_uniq compare names))
      openapi_struct_registry
  in
  let enums_ok =
    List.for_all
      (fun (_, _, variants) ->
        let others =
          List.filter (fun (_, _, other) -> other) variants
        in
        match (others, List.rev variants) with
        | [ ("unknown", _, true) ], ("unknown", _, true) :: _ -> true
        | _ -> false)
      openapi_enum_registry
  in
  structs_ok && enums_ok

(* PlanType default is Guest; RateLimitReachedKind default is
   Unknown. Unknown wire values decode to Unknown for both
   (serde other) and serialize back as "unknown", losing the
   original spelling. *)
let openapi_plan_type_default = "guest"
let openapi_rate_limit_reached_kind_default = "unknown"

let openapi_enum_decode enum_name wire =
  match
    List.find_opt
      (fun (_, name, _) -> name = enum_name)
      openapi_enum_registry
  with
  | None -> None
  | Some (_, _, variants) ->
      if List.exists (fun (w, _, _) -> w = wire) variants then
        Some wire
      else Some "unknown"

(* Double-option decode/encode executed on JSON values. *)
type 'a double_option = Absent | Explicit_null | Present of 'a

let double_option_decode fields name =
  match List.assoc_opt name fields with
  | None -> Absent
  | Some J.Null -> Explicit_null
  | Some value -> Present value

let double_option_encode name = function
  | Absent -> []
  | Explicit_null -> [ (name, J.null) ]
  | Present value -> [ (name, value) ]

(* Skip-none: missing and explicit null both decode to None;
   None is omitted on encode. Required Option decodes the
   same way (serde derive defaults a missing Option field)
   but re-encodes None as an explicit null. *)
let skip_none_decode fields name =
  match List.assoc_opt name fields with
  | None | Some J.Null -> None
  | Some value -> Some value

let required_option_decode fields name =
  match List.assoc_opt name fields with
  | None | Some J.Null -> Ok None
  | Some value -> Ok (Some value)

(* Generated `new()` constructors take only the required
   non-Option fields and default the rest; e.g.
   RateLimitStatusPayload::new(plan_type). Unknown fields are
   ignored on decode (no deny_unknown_fields anywhere in the
   generated models). *)
let openapi_unknown_fields_ignored = true

(* Strict serde decode of a generated model (round 72): the
   registry type spelling is interpreted exactly as serde
   derive does — duplicate known fields fail, unknown fields
   are ignored, a missing non-Option field fails while a
   missing Option (any presence regime) defaults to None /
   absent, explicit null is None for single Option and the
   explicit-null arm for double_option, i32/i64 need integer
   spelling in range, f64 takes any JSON number, Vec elements
   and map values decode strictly (map duplicate keys keep
   the last value), and the two enums absorb unknown string
   spellings through their other arm but reject non-strings. *)
let openapi_int_in_range raw lo hi =
  let digits =
    if String.length raw > 0 && raw.[0] = '-' then
      String.sub raw 1 (String.length raw - 1)
    else raw
  in
  digits <> ""
  && String.for_all (fun c -> c >= '0' && c <= '9') digits
  &&
  match Int64.of_string_opt raw with
  | Some value -> value >= lo && value <= hi
  | None -> false

let rec openapi_value_matches ty json =
  let strip_prefix prefix s =
    let n = String.length prefix in
    if String.length s > n && String.sub s 0 n = prefix then
      Some (String.sub s n (String.length s - n))
    else None
  in
  let strip_suffix suffix s =
    let n = String.length suffix and m = String.length s in
    if m > n && String.sub s (m - n) n = suffix then
      Some (String.sub s 0 (m - n))
    else None
  in
  let inner_of prefix ty =
    Option.bind (strip_prefix prefix ty) (strip_suffix ">")
  in
  match ty with
  | "String" -> (match json with J.Str _ -> true | _ -> false)
  | "bool" -> (match json with J.Bool _ -> true | _ -> false)
  | "i32" -> (
      match json with
      | J.Num raw -> openapi_int_in_range raw (-2147483648L) 2147483647L
      | _ -> false)
  | "i64" -> (
      match json with
      | J.Num raw -> openapi_int_in_range raw Int64.min_int Int64.max_int
      | _ -> false)
  | "f64" -> (match json with J.Num _ -> true | _ -> false)
  | "serde_json::Value" -> true
  | "PlanType" | "RateLimitReachedKind" -> (
      match json with J.Str _ -> true | _ -> false)
  | _ -> (
      match
        Option.bind (strip_prefix "Option<Option<" ty) (strip_suffix ">>")
      with
      | Some inner -> (
          match json with
          | J.Null -> true
          | value -> openapi_value_matches inner value)
      | None -> (
          match inner_of "Option<" ty with
          | Some inner -> (
              match json with
              | J.Null -> true
              | value -> openapi_value_matches inner value)
          | None -> (
              match inner_of "Vec<" ty with
              | Some inner -> (
                  match json with
                  | J.Arr items ->
                      List.for_all (openapi_value_matches inner) items
                  | _ -> false)
              | None -> (
                  match inner_of "Box<" ty with
                  | Some inner -> openapi_value_matches inner json
                  | None -> (
                      match
                        ( inner_of "std::collections::BTreeMap<String, " ty,
                          inner_of "std::collections::HashMap<String, " ty )
                      with
                      | Some inner, _ | _, Some inner -> (
                          match json with
                          | J.Obj entries ->
                              List.for_all
                                (fun (_, value) ->
                                  openapi_value_matches inner value)
                                entries
                          | _ -> false)
                      | None, None -> (
                          let model_name =
                            match strip_prefix "models::" ty with
                            | Some name -> name
                            | None -> ty
                          in
                          openapi_model_matches model_name json))))))

and openapi_model_matches model_name json =
  match
    List.find_opt
      (fun (_, name, _) -> name = model_name)
      openapi_struct_registry
  with
  | None -> false
  | Some (_, _, fields) -> (
      match json with
      | J.Obj entries ->
          let known = List.map (fun (wire, _, _) -> wire) fields in
          let duplicated =
            List.exists
              (fun wire ->
                List.length
                  (List.filter (fun (name, _) -> name = wire) entries)
                > 1)
              known
          in
          (not duplicated)
          && List.for_all
               (fun (wire, ty, _presence) ->
                 match List.assoc_opt wire entries with
                 | None ->
                     (* serde derive: missing Option defaults *)
                     String.length ty >= 7
                     && String.sub ty 0 7 = "Option<"
                 | Some value -> openapi_value_matches ty value)
               fields
      | _ -> false)

let openapi_model_of_json model_name json =
  if openapi_model_matches model_name json then Some json else None

(* Rate-limit payload reading used by the backend client:
   plan_type plus the double-option arms, preserving the
   absent-vs-null distinction for rate_limit/credits/
   spend_control/additional_rate_limits/rate_limit_reached_type. *)
let openapi_rate_limit_payload_arms json =
  match json with
  | J.Obj fields when openapi_model_matches "RateLimitStatusPayload" json ->
      let plan =
        match List.assoc_opt "plan_type" fields with
        | Some (J.Str wire) -> openapi_enum_decode "PlanType" wire
        | _ -> None
      in
      (match plan with
       | None -> None
       | Some plan ->
           Some
             ( plan,
               double_option_decode fields "rate_limit",
               double_option_decode fields "credits",
               double_option_decode fields "spend_control",
               double_option_decode fields "additional_rate_limits",
               double_option_decode fields "rate_limit_reached_type" ))
  | _ -> None

(* ================================================================== *)
(* Crate goldens registry extension (measured at 52baeae)             *)
(* ================================================================== *)

(* (crate, .rs files, lines, .snap files, test files).
   Differing goldens are never auto-accepted. *)
let goldens_registry_local_providers =
  [ ("lmstudio", 2, 463, 0, 0);
    ("ollama", 7, 1056, 0, 1);
    ("websocket-auth", 2, 769, 0, 1);
    ("websocket-client", 6, 1852, 0, 4);
    ("network-policy-types", 1, 199, 0, 0);
    ("turn-milestones", 2, 235, 0, 1);
    ("runtime-agent-instance", 12, 2896, 0, 3);
    ("user-verification", 22, 1627, 0, 8);
    ("agent-message-board-client", 5, 982, 0, 0);
    ("codex-backend-openapi-models", 22, 1267, 0, 0) ]

let goldens_totals_local_providers =
  List.fold_left
    (fun (files, lines, snaps) (_, f, l, s, _) ->
      (files + f, lines + l, snaps + s))
    (0, 0, 0) goldens_registry_local_providers

let goldens_registry_r18_valid =
  goldens_totals_local_providers = (81, 11346, 0)
  && List.for_all
       (fun (_, files, lines, snaps, tests) ->
         files > 0 && lines > 0 && snaps = 0 && tests <= files)
       goldens_registry_local_providers

(* ================================================================== *)
(* Root adoption trace (provider side; bin/main untouched)            *)
(* ================================================================== *)

let root_adoption_r18_phases =
  [ "lmstudio_oss_ready";
    "ollama_oss_ready_and_version_gate";
    "websocket_auth_policy_load";
    "websocket_connector_construction";
    "network_policy_types_decode";
    "turn_milestone_registration";
    "runtime_registration_binding";
    "runtime_assertion_headers";
    "user_verification_provider";
    "message_board_client_and_notifications";
    "openapi_models_decode" ]

let root_trace_r18_validate phases =
  let rec go expected actual =
    match (expected, actual) with
    | [], [] -> Ok ()
    | [], extra :: _ -> Error ("unknown phase: " ^ extra)
    | missing :: _, [] -> Error ("missing phase: " ^ missing)
    | e :: er, a :: ar ->
        if e = a then go er ar
        else if List.mem a root_adoption_r18_phases then
          Error ("out of order phase: " ^ a)
        else Error ("unknown phase: " ^ a)
  in
  go root_adoption_r18_phases phases

(* ================================================================== *)
(* Precision corners VII                                              *)
(* ================================================================== *)

let jwt_test_token ~secret payload_json =
  let header =
    U.base64url_encode "{\"alg\":\"HS256\",\"typ\":\"JWT\"}"
  in
  let payload = U.base64url_encode payload_json in
  let signature =
    U.base64url_encode
      (Codex_statsig_cloud_config_webrtc.hmac_sha256 ~key:secret
         (header ^ "." ^ payload))
  in
  header ^ "." ^ payload ^ "." ^ signature

let precision_r18_checks =
  let open Local_providers in
  let open Agent_registration in
  [ ("lmstudio check transport collapse",
     lmstudio_check_server_verdict (Error "boom")
     = Error lmstudio_connection_error);
    ("lmstudio check status prefix",
     match lmstudio_check_server_verdict (Ok 404) with
     | Error e -> contains_sub e "Server returned error: 404"
     | Ok () -> false);
    ("lmstudio fetch drops id-less",
     lmstudio_fetch_models_verdict
       (Ok (200, {|{"data":[{"id":"a"},{"x":1},{"id":"a"}]}|}))
     = Ok [ "a"; "a" ]);
    ("lmstudio fetch no data",
     lmstudio_fetch_models_verdict (Ok (200, "{}"))
     = Error (Lm_invalid_data "No 'data' array in response"));
    ("lmstudio oss warn skips download",
     lmstudio_ensure_oss_plan ~model:None ~base_url:"http://h"
       (Error "down")
     = [ Lm_connect "http://h";
         Lm_fetch_models;
         Lm_warn_fetch
           "Failed to query local models from LM Studio: down.";
         Lm_spawn_load "openai/gpt-oss-20b" ]);
    ("ollama host root repeated v1",
     ollama_base_url_to_host_root "http://localhost:11434/v1/v1/"
     = "http://localhost:11434"
     && ollama_base_url_to_host_root "http://localhost:11434/v10"
        = "http://localhost:11434/v10");
    ("ollama fetch non-success empty",
     ollama_fetch_models_verdict (Ok (500, ""))
     = Ok []);
    ("ollama version vv prefix",
     match
       ollama_fetch_version_verdict
         (Ok (200, {|{"version":" vv0.14.1 "}|}))
     with
     | Ok (Some v) -> semver_to_string v = "0.14.1"
     | _ -> false);
    ("ollama version gate",
     ollama_supports_responses
       { sv_major = 0; sv_minor = 0; sv_patch = 0; sv_pre = []; sv_build = [] }
     && not
          (ollama_supports_responses
             { sv_major = 0; sv_minor = 13; sv_patch = 3; sv_pre = []; sv_build = [] })
     && ollama_supports_responses ollama_min_responses_version);
    ("ollama pull double success",
     let state = pull_stream_create () in
     ollama_pull_feed_chunk state "{\"status\":\"success\"}\n"
     = [ Pull_status "success"; Pull_success; Pull_success ]);
    ("ollama pull error ends stream",
     let state = pull_stream_create () in
     ollama_pull_feed_chunk state
       "{\"error\":\"nope\"}\n{\"status\":\"success\"}\n"
     = [ Pull_error "nope" ]);
    ("ollama pull partial line dropped",
     let state = pull_stream_create () in
     ollama_pull_feed_chunk state "{\"status\":\"verifying\"}"
     = []);
    ("ollama reporter manifest swallowed",
     let reporter = cli_pull_reporter_create 0.0 in
     cli_pull_reporter_on_event reporter ~now:0.0
       (Pull_status "Pulling Manifest")
     = "");
    ("ws auth args cross-mode bail",
     ws_auth_try_into_settings
       { wsa_mode = Some Ws_capability_token;
         wsa_token_file = None;
         wsa_token_sha256 = None;
         wsa_shared_secret_file = Some "/s";
         wsa_issuer = None;
         wsa_audience = None;
         wsa_max_clock_skew_seconds = None }
     = Error
         "`--ws-shared-secret-file`, `--ws-issuer`, \
          `--ws-audience`, and `--ws-max-clock-skew-seconds` \
          require `--ws-auth signed-bearer-token`");
    ("ws auth digest arg",
     (match
        ws_auth_sha256_digest_arg "--ws-token-sha256"
          (String.make 64 'A')
      with
      | Ok digest -> String.length digest = 32
      | Error _ -> false)
     && ws_auth_sha256_digest_arg "--ws-token-sha256" "xyz"
        = Error
            "--ws-token-sha256 must be a 64-character hex SHA-256 \
             digest");
    ("ws auth capability authorize",
     let digest = U.sha256 "sekret" in
     let policy =
       { wsap_mode = Some (Ws_mode_capability digest) }
     in
     ws_auth_authorize_upgrade ~now:0L
       [ ("Authorization", "bearer  sekret ") ] policy
     = Ok ()
     && ws_auth_authorize_upgrade ~now:0L [] policy
        = Error
            { wsae_status = 401;
              wsae_message = "missing websocket bearer token" });
    ("ws auth jwt roundtrip and expiry boundary",
     let secret = String.make 32 'k' in
     let token =
       jwt_test_token ~secret
         {|{"exp":1000,"iss":"i","aud":["a","b"]}|}
     in
     let policy =
       { wsap_mode =
           Some
             (Ws_mode_signed_bearer
                { secret;
                  issuer = Some "i";
                  audience = Some "b";
                  max_clock_skew_seconds = 30L }) }
     in
     ws_auth_authorize_upgrade ~now:1030L
       [ ("authorization", "Bearer " ^ token) ] policy
     = Ok ()
     && (match
           ws_auth_authorize_upgrade ~now:1031L
             [ ("authorization", "Bearer " ^ token) ] policy
         with
         | Error e -> e.wsae_message = "expired websocket jwt"
         | Ok () -> false));
    ("ws client loopback gate",
     ws_client_is_loopback_destination (Some "LOCALHOST")
     && ws_client_is_loopback_destination (Some "[::1]")
     && not (ws_client_is_loopback_destination (Some "example.com"))
     && not (ws_client_is_loopback_destination None));
    ("ws dialer https proxy port kept",
     match ws_proxy_endpoint_parse "https://proxy.example" with
     | Ok ep -> ep.wpe_port = 443 && ep.wpe_tls
     | Error _ -> false);
    ("ws happy eyeballs interleave",
     ws_happy_eyeballs_order
       [ "1.1.1.1"; "2.2.2.2"; "::1"; "3.3.3.3"; "::2" ]
     = [ "1.1.1.1"; "::1"; "2.2.2.2"; "::2"; "3.3.3.3" ]);
    ("network domain deny wins first-seen order",
     network_domain_effective_entries
       [ ("b.example", Ndp_allow);
         ("a.example", Ndp_allow);
         ("b.example", Ndp_deny);
         ("b.example", Ndp_none) ]
     = [ ("b.example", Ndp_deny); ("a.example", Ndp_allow) ]);
    ("credential config deny unknown",
     credential_provider_config_of_json
       (J.obj [ ("bogus", J.arr []) ])
     = None);
    ("milestone claim once",
     let watch = milestone_watch_create (fun _ -> true) in
     milestone_watch_try_claim watch
     && not (milestone_watch_try_claim watch));
    ("runtime registration endpoint gate",
     runtime_registration_endpoint_valid ~scheme:"http"
       ~host:(Some "127.0.0.1") ~username:"" ~has_password:false
       ~has_query:false ~has_fragment:false
     && not
          (runtime_registration_endpoint_valid ~scheme:"http"
             ~host:(Some "example.com") ~username:""
             ~has_password:false ~has_query:false
             ~has_fragment:false)
     && not
          (runtime_registration_endpoint_valid ~scheme:"https"
             ~host:(Some "example.com") ~username:""
             ~has_password:false ~has_query:true
             ~has_fragment:false));
    ("runtime registration rejected envelope",
     runtime_registration_response_verdict ~status:409
       ~body:{|{"error":{"code":"runtime_host_conflict"}}|}
     = Error (Reg_rejected (409, Some "runtime_host_conflict"))
     && runtime_registration_response_verdict ~status:500 ~body:"x"
        = Error (Reg_rejected (500, None)));
    ("runtime assertion shape",
     let instance =
       { rai_id = "rai-1";
         rai_actor =
           Actor_chatgpt { user_id = "u"; account_id = "acct" };
         rai_host_id = "host";
         rai_host_auth = Host_installation_id "uuid";
         rai_seed = String.make 32 '\x01' }
     in
     match
       runtime_agent_assertion instance ~issued_at:42L
         ~assertion_id:"id-1"
     with
     | Ok assertion ->
         starts_with assertion "1."
         && List.length (String.split_on_char '.' assertion) = 4
     | Error _ -> false);
    ("runtime cache ready serves other project",
     let reg =
       { reg_initialization_id = "init";
         reg_actor_auth = Actor_oauth "t";
         reg_host_auth = Host_installation_id "uuid";
         reg_metadata =
           { rrm_harness = None;
             rrm_harness_version = None;
             rrm_role = Role_orchestrator };
         reg_seed = String.make 32 '\x02' }
     in
     let cached =
       { cr_source_generation = 1L;
         cr_selection =
           { prs_organization_id = Some "org";
             prs_project_id = Some "p1" };
         cr_state = Cached_pending reg }
     in
     cached_runtime_invalidated cached ~source_generation:1L
       ~selection:
         { prs_organization_id = Some "org";
           prs_project_id = Some "p2" }
     && (cached.cr_state <-
           Cached_ready
             { rai_id = "r";
               rai_actor =
                 Actor_platform
                   { user_id = "u";
                     organization_id = "org";
                     project_id = Some "p1" };
               rai_host_id = "h";
               rai_host_auth = Host_installation_id "uuid";
               rai_seed = String.make 32 '\x02' };
         not
           (cached_runtime_invalidated cached ~source_generation:1L
              ~selection:
                { prs_organization_id = Some "org";
                  prs_project_id = Some "p2" })));
    ("runtime denied only on 403",
     let reg =
       { reg_initialization_id = "init";
         reg_actor_auth = Actor_oauth "t";
         reg_host_auth = Host_installation_id "uuid";
         reg_metadata =
           { rrm_harness = None;
             rrm_harness_version = None;
             rrm_role = Role_executor };
         reg_seed = String.make 32 '\x03' }
     in
     let cached =
       { cr_source_generation = 1L;
         cr_selection = platform_resource_selection_default;
         cr_state = Cached_pending reg }
     in
     (match
        cached_runtime_apply_result cached ~generation_changed:false
          (Error (Reg_rejected (500, None)))
      with
      | `Failed _ ->
          (match cached.cr_state with
           | Cached_pending _ -> true
           | _ -> false)
      | _ -> false)
     && (match
           cached_runtime_apply_result cached ~generation_changed:false
             (Error (Reg_rejected (403, None)))
         with
         | `Denied _ ->
             (match cached.cr_state with
              | Cached_denied _ -> true
              | _ -> false)
         | _ -> false));
    ("installation id reuse normalized",
     installation_id_first_read_verdict
       " 550E8400-E29B-41D4-A716-446655440000 \n"
     = Install_reuse "550e8400-e29b-41d4-a716-446655440000");
    ("uv namespace label hashed",
     starts_with (uv_key_namespace_label "user-1")
       "com.openai.codex.user-verification.plugin-service.v1."
     && not (contains_sub (uv_key_namespace_label "user-1") "user-1"));
    ("uv guard activity cancels permanently",
     let active = ref false in
     let guard =
       uv_guard_with_activity_check (fun () -> !active)
     in
     (not (uv_guard_is_active guard))
     && (active := true;
         not (uv_guard_is_active guard)));
    ("uv classify table",
     uv_classify_native_error "com.apple.LocalAuthentication" (-2)
     = Uv_cancelled (Uv_user_cancelled, "authentication was cancelled")
     && uv_classify_native_error "other" 1
        = Uv_failed
            ( Uv_provider_error,
              "the platform could not complete user verification" ));
    ("uv status credential missing only when ready",
     (match uv_verification_status None (Ok ()) with
      | Ok status ->
          status.uv_status_unavailable_reason
          = Some Uv_credential_missing
      | Error _ -> false)
     && (match
           uv_verification_status None
             (Error
                (Uv_unavailable
                   (Uv_biometrics_unavailable, "no")))
         with
         | Ok status ->
             status.uv_status_unavailable_reason
             = Some Uv_biometrics_unavailable
         | Error _ -> false));
    ("board token bounds",
     board_access_token_validate (String.make 31 'a')
     = Error "credentials must contain 32\226\128\1474096 bytes"
     && board_access_token_validate (String.make 32 'a')
        = Ok (String.make 32 'a')
     && (match
           board_access_token_validate (String.make 31 'a' ^ " ")
         with
         | Error _ -> true
         | Ok _ -> false));
    ("board decode permission denied",
     board_decode_error_verdict ~status:403
       ~body:
         {|{"code":"permission_denied","message":"no","action":"post","resource":"chan"}|}
     = Board_permission_denied
         { message = "no";
           action = Some "post";
           resource = Some "chan" });
    ("board notification skip kinds",
     board_notification_verdict ~caller:"c" ~turn_id:"t"
       ~event_name:"notification"
       ~data:
         {|{"recipient":"x","turn_id":"t","post":{"text_preview":"hi"}}|}
     = Error "wrong_recipient_or_turn");
    ("board sse frame reset on blank line",
     let counter = board_sse_counter_create () in
     board_sse_feed_chunk counter "data: x\r\n\r\n"
     = Ok ()
     && counter.bfc_frame_bytes = 0);
    ("openapi registry counts",
     openapi_registry_counts = (45, 217, 2, 34)
     && openapi_registry_valid);
    ("openapi double option arms",
     double_option_decode [] "rate_limit" = Absent
     && double_option_decode [ ("rate_limit", J.null) ] "rate_limit"
        = Explicit_null
     && double_option_encode "rate_limit" Explicit_null
        = [ ("rate_limit", J.null) ]
     && double_option_encode "rate_limit" Absent = []);
    ("openapi plan unknown collapses",
     openapi_enum_decode "PlanType" "future_plan" = Some "unknown"
     && openapi_enum_decode "PlanType" "guest" = Some "guest");
    ("goldens totals", goldens_totals_local_providers = (81, 11346, 0)
     && goldens_registry_r18_valid);
    ("root trace validator",
     root_trace_r18_validate root_adoption_r18_phases = Ok ()
     && (match root_trace_r18_validate [ "lmstudio_oss_ready" ] with
         | Error _ -> true
         | Ok () -> false)) ]

let precision_r18_report () =
  List.filter_map
    (fun (name, ok) -> if ok then None else Some name)
    precision_r18_checks

let local_providers_stack () =
  (Connector_goldens.connector_runtime_stack (), precision_r18_report ())
