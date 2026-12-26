(* Completeness deepening round 72 (2026-12-26):
   backend OpenAPI models serde strictness execution本体,
   semantic 1:1 at 52baeae.  Upstream shape:
   codex-backend-openapi-models/src/models/*.rs (45 generated
   structs, PlanType/RateLimitReachedKind enums with other
   arms, double_option arms, skip-none Options, analytics
   required-Option fields).  Earlier rounds registered a
   truncated field census (172 of 217 fields) and read the
   rate-limit payload arms without validating them; this
   module executes the strict production decoder with
   negative probes.
   Deviations fixed this round: the struct registry silently
   dropped 45 fields (secondary_window, approx_cloud_messages,
   individual_limit, reset_at, requirements_toml,
   managed_layers, system_overlay, fragment contents,
   updated_by_user_id, pull_requests, external_pull_requests,
   code_task current_diff_task_turn, paginated cursor, git
   user, codex_updated_sha, the RateLimitReachedType type
   field, and the analytics tail fields); the payload arm
   reader accepted duplicated known fields and arbitrarily
   malformed nested arms (credits/spend/additional/reached
   type) instead of failing the decode; and required-Option
   decode claimed a missing Option field errors, where serde
   derive defaults it to None.  Upstream leniency is
   preserved where it exists: unknown fields are ignored,
   unknown plan/reached spellings collapse through the other
   arm, missing Options default, f64 takes integer spelling,
   and map duplicate keys keep the last value.
   Overlap registered only: the RateLimitSnapshot shaping in
   Codex_retry (protocol snapshot, distinct from these
   generated backend models); nothing replaced.
   DEMO web_search/default tool supply and the permissions
   bridge are untouched.  ococ overlap unchanged. *)

module B = Codex_backend_openapi_models
module J = Codex_json

let set_on name value = function
  | J.Obj fields ->
      J.Obj ((name, value) :: List.filter (fun (k, _) -> k <> name) fields)
  | other -> other

let add_on name value = function
  | J.Obj fields -> J.Obj (fields @ [ (name, value) ])
  | other -> other

let drop_on name fields =
  J.Obj (List.filter (fun (k, _) -> k <> name) fields)

let window_fields =
  [
    ("used_percent", J.int 10);
    ("limit_window_seconds", J.int 3600);
    ("reset_after_seconds", J.int 60);
    ("reset_at", J.int 123);
  ]

let window = J.obj window_fields
let window_set name value = set_on name value window
let window_drop name = drop_on name window_fields

let details_fields =
  [
    ("allowed", J.bool true);
    ("limit_reached", J.bool false);
    ("primary_window", window);
    ("secondary_window", J.null);
  ]

let details = J.obj details_fields
let details_set name value = set_on name value details
let details_drop name = drop_on name details_fields

let credits_fields =
  [
    ("has_credits", J.bool true);
    ("unlimited", J.bool false);
    ("balance", J.str "1.5");
    ("approx_local_messages", J.arr [ J.int 3 ]);
    ("approx_cloud_messages", J.null);
  ]

let credits = J.obj credits_fields
let credits_set name value = set_on name value credits
let credits_drop name = drop_on name credits_fields

let spend_limit_fields =
  [
    ("source", J.str "workspace");
    ("unit", J.str "usd");
    ("limit", J.str "10");
    ("used", J.str "1");
    ("remaining", J.str "9");
    ("used_percent", J.int 10);
    ("remaining_percent", J.int 90);
    ("reset_after_seconds", J.int 60);
    ("reset_at", J.int 123);
  ]

let spend_limit = J.obj spend_limit_fields
let spend_limit_set name value = set_on name value spend_limit
let spend_limit_drop name = drop_on name spend_limit_fields

let spend_fields =
  [ ("reached", J.bool false); ("individual_limit", spend_limit) ]

let spend = J.obj spend_fields

let additional_fields =
  [
    ("limit_name", J.str "weekly");
    ("metered_feature", J.str "codex");
    ("rate_limit", details);
  ]

let additional = J.obj additional_fields

let reached_fields = [ ("type", J.str "rate_limit_reached") ]
let reached = J.obj reached_fields

let payload_fields =
  [
    ("plan_type", J.str "plus");
    ("rate_limit", details);
    ("credits", credits);
    ("spend_control", spend);
    ("additional_rate_limits", J.arr [ additional ]);
    ("rate_limit_reached_type", reached);
  ]

let payload = J.obj payload_fields
let payload_set name value = set_on name value payload
let payload_drop name = drop_on name payload_fields

let fragment_fields =
  [
    ("id", J.str "f1"); ("name", J.str "base"); ("contents", J.str "x = 1");
  ]

let fragment = J.obj fragment_fields

let layers_fields =
  [
    ("baseline", J.arr [ fragment ]);
    ("system_overlay", J.arr []);
  ]

let layers = J.obj layers_fields

let delivered_fields =
  [
    ("enterprise_managed", J.arr [ fragment ]);
    ("managed_layers", layers);
  ]

let delivered = J.obj delivered_fields

let bundle_fields =
  [ ("config_toml", delivered); ("requirements_toml", J.null) ]

let bundle = J.obj bundle_fields
let bundle_set name value = set_on name value bundle

let pr_fields =
  [
    ("number", J.int 7);
    ("url", J.str "https://example.invalid/pr/7");
    ("state", J.str "open");
    ("merged", J.bool false);
    ("mergeable", J.bool true);
  ]

let pr = J.obj pr_fields
let pr_set name value = set_on name value pr
let pr_drop name = drop_on name pr_fields

let external_fields =
  [
    ("id", J.str "e1");
    ("assistant_turn_id", J.str "t1");
    ("pull_request", pr);
  ]

let external_pr = J.obj external_fields

let task_item_fields =
  [
    ("id", J.str "task1");
    ("title", J.str "Title");
    ("archived", J.bool false);
    ("has_unread_turn", J.bool true);
  ]

let task_item = J.obj task_item_fields
let task_item_set name value = set_on name value task_item
let task_item_drop name = drop_on name task_item_fields

let task_fields =
  [
    ("id", J.str "task1");
    ("title", J.str "Title");
    ("archived", J.bool false);
    ("external_pull_requests", J.arr [ external_pr ]);
  ]

let task = J.obj task_fields
let task_set name value = set_on name value task
let task_drop name = drop_on name task_fields

let usage_fields =
  [
    ("model", J.str "gpt-x");
    ("credits", J.Num "1.5");
  ]

let usage = J.obj usage_fields
let usage_set name value = set_on name value usage

let ok model json = Option.is_some (B.openapi_model_of_json model json)
let err model json = Option.is_none (B.openapi_model_of_json model json)

let payload_ok json = ok "RateLimitStatusPayload" json
let payload_err json = err "RateLimitStatusPayload" json

let arms json = B.openapi_rate_limit_payload_arms json

let probes =
  [
    ("payload full valid", payload_ok payload);
    ("payload plan only valid", payload_ok (J.obj [ ("plan_type", J.str "free") ]));
    ("payload missing plan rejected", payload_err (payload_drop "plan_type"));
    ("payload plan number rejected", payload_err (payload_set "plan_type" (J.int 1)));
    ("payload plan null rejected", payload_err (payload_set "plan_type" J.null));
    ("payload plan unknown arm absorbed", payload_ok (payload_set "plan_type" (J.str "future_plan")));
    ("payload plan uppercase absorbed", payload_ok (payload_set "plan_type" (J.str "PLUS")));
    ("payload non object rejected", payload_err (J.arr []));
    ("payload unknown field ignored", payload_ok (add_on "future" (J.int 1) payload));
    ("payload duplicate unknown ignored", payload_ok (add_on "future" (J.int 1) payload |> add_on "future" (J.int 2)));
    ("payload duplicate plan rejected", payload_err (add_on "plan_type" (J.str "free") payload));
    ("payload duplicate credits rejected", payload_err (add_on "credits" J.null payload));
    ("payload rate limit null arm kept", payload_ok (payload_set "rate_limit" J.null));
    ("payload credits null arm kept", payload_ok (payload_set "credits" J.null));
    ("payload additional null arm kept", payload_ok (payload_set "additional_rate_limits" J.null));
    ("payload rate limit string rejected", payload_err (payload_set "rate_limit" (J.str "x")));
    ("payload credits garbage rejected", payload_err (payload_set "credits" (J.obj [ ("has_credits", J.str "yes") ])));
    ("payload additional non array rejected", payload_err (payload_set "additional_rate_limits" (J.obj [])));
    ("payload additional malformed item rejected", payload_err (payload_set "additional_rate_limits" (J.arr [ J.obj [] ])));
    ("payload reached garbage rejected", payload_err (payload_set "rate_limit_reached_type" (J.obj [])));
    ("arms full payload read", Option.is_some (arms payload));
    ("arms plan normalized unknown", (match arms (payload_set "plan_type" (J.str "future")) with Some (plan, _, _, _, _, _) -> plan = "unknown" | None -> false));
    ("arms absent distinguished", (match arms (J.obj [ ("plan_type", J.str "plus") ]) with Some (_, B.Absent, B.Absent, _, _, _) -> true | _ -> false));
    ("arms explicit null distinguished", (match arms (payload_set "credits" J.null) with Some (_, _, B.Explicit_null, _, _, _) -> true | _ -> false));
    ("arms malformed nested rejected", Option.is_none (arms (payload_set "credits" (J.int 1))));
    ("arms duplicate plan rejected", Option.is_none (arms (add_on "plan_type" (J.str "free") payload)));
    ("details valid", ok "RateLimitStatusDetails" details);
    ("details missing allowed rejected", err "RateLimitStatusDetails" (details_drop "allowed"));
    ("details allowed string rejected", err "RateLimitStatusDetails" (details_set "allowed" (J.str "yes")));
    ("details windows absent valid", ok "RateLimitStatusDetails" (details_drop "primary_window" |> fun j -> match j with J.Obj f -> drop_on "secondary_window" f | other -> other));
    ("details secondary window kept", ok "RateLimitStatusDetails" (details_set "secondary_window" window));
    ("details secondary garbage rejected", err "RateLimitStatusDetails" (details_set "secondary_window" (J.int 1)));
    ("details duplicate allowed rejected", err "RateLimitStatusDetails" (add_on "allowed" (J.bool false) details));
    ("window valid", ok "RateLimitWindowSnapshot" window);
    ("window missing reset at rejected", err "RateLimitWindowSnapshot" (window_drop "reset_at"));
    ("window used percent fraction rejected", err "RateLimitWindowSnapshot" (window_set "used_percent" (J.Num "1.5")));
    ("window used percent exponent rejected", err "RateLimitWindowSnapshot" (window_set "used_percent" (J.Num "1e2")));
    ("window used percent i32 max kept", ok "RateLimitWindowSnapshot" (window_set "used_percent" (J.Num "2147483647")));
    ("window used percent i32 overflow rejected", err "RateLimitWindowSnapshot" (window_set "used_percent" (J.Num "2147483648")));
    ("window reset at negative kept", ok "RateLimitWindowSnapshot" (window_set "reset_at" (J.int (-1))));
    ("credits valid", ok "CreditStatusDetails" credits);
    ("credits missing unlimited rejected", err "CreditStatusDetails" (credits_drop "unlimited"));
    ("credits balance number rejected", err "CreditStatusDetails" (credits_set "balance" (J.int 1)));
    ("credits approx local any values kept", ok "CreditStatusDetails" (credits_set "approx_local_messages" (J.arr [ J.str "x"; J.obj [] ])));
    ("credits approx cloud non array rejected", err "CreditStatusDetails" (credits_set "approx_cloud_messages" (J.obj [])));
    ("credits duplicate balance rejected", err "CreditStatusDetails" (add_on "balance" J.null credits));
    ("spend valid", ok "SpendControlStatusDetails" spend);
    ("spend missing reached rejected", err "SpendControlStatusDetails" (drop_on "reached" spend_fields));
    ("spend individual garbage rejected", err "SpendControlStatusDetails" (set_on "individual_limit" (J.arr []) spend));
    ("spend limit valid", ok "SpendControlLimitDetails" spend_limit);
    ("spend limit missing reset at rejected", err "SpendControlLimitDetails" (spend_limit_drop "reset_at"));
    ("spend limit missing limit rejected", err "SpendControlLimitDetails" (spend_limit_drop "limit"));
    ("spend limit unit absent valid", ok "SpendControlLimitDetails" (spend_limit_drop "unit"));
    ("spend limit unit null valid", ok "SpendControlLimitDetails" (spend_limit_set "unit" J.null));
    ("spend limit unit number rejected", err "SpendControlLimitDetails" (spend_limit_set "unit" (J.int 1)));
    ("spend limit source absent valid", ok "SpendControlLimitDetails" (spend_limit_drop "source"));
    ("spend limit source number rejected", err "SpendControlLimitDetails" (spend_limit_set "source" (J.int 1)));
    ("spend limit used percent overflow rejected", err "SpendControlLimitDetails" (spend_limit_set "used_percent" (J.Num "9999999999")));
    ("additional valid", ok "AdditionalRateLimitDetails" additional);
    ("additional missing metered rejected", err "AdditionalRateLimitDetails" (drop_on "metered_feature" additional_fields));
    ("additional rate limit garbage rejected", err "AdditionalRateLimitDetails" (set_on "rate_limit" (J.bool true) additional));
    ("reached type valid", ok "RateLimitReachedType" reached);
    ("reached type missing kind rejected", err "RateLimitReachedType" (J.obj []));
    ("reached type unknown arm absorbed", ok "RateLimitReachedType" (set_on "type" (J.str "future_kind") reached));
    ("reached type number rejected", err "RateLimitReachedType" (set_on "type" (J.int 1) reached));
    ("reached type duplicate rejected", err "RateLimitReachedType" (add_on "type" (J.str "unknown") reached));
    ("bundle valid", ok "ConfigBundleResponse" bundle);
    ("bundle empty valid", ok "ConfigBundleResponse" (J.obj []));
    ("bundle requirements delivered kept", ok "ConfigBundleResponse" (bundle_set "requirements_toml" delivered));
    ("bundle config garbage rejected", err "ConfigBundleResponse" (bundle_set "config_toml" (J.str "toml")));
    ("bundle duplicate config rejected", err "ConfigBundleResponse" (add_on "config_toml" J.null bundle));
    ("delivered valid", ok "DeliveredConfigToml" delivered);
    ("delivered enterprise garbage item rejected", err "DeliveredConfigToml" (set_on "enterprise_managed" (J.arr [ J.obj [] ]) delivered));
    ("delivered managed layers garbage rejected", err "DeliveredConfigToml" (set_on "managed_layers" (J.arr []) delivered));
    ("layers valid", ok "DeliveredManagedLayers" layers);
    ("layers missing baseline rejected", err "DeliveredManagedLayers" (drop_on "baseline" layers_fields));
    ("layers missing system overlay rejected", err "DeliveredManagedLayers" (drop_on "system_overlay" layers_fields));
    ("layers baseline garbage item rejected", err "DeliveredManagedLayers" (set_on "baseline" (J.arr [ J.int 1 ]) layers));
    ("fragment valid", ok "DeliveredTomlFragment" fragment);
    ("fragment missing contents rejected", err "DeliveredTomlFragment" (drop_on "contents" fragment_fields));
    ("fragment contents number rejected", err "DeliveredTomlFragment" (set_on "contents" (J.int 1) fragment));
    ("fragment duplicate id rejected", err "DeliveredTomlFragment" (add_on "id" (J.str "f2") fragment));
    ("config file empty valid", ok "ConfigFileResponse" (J.obj []));
    ("config file full valid", ok "ConfigFileResponse" (J.obj [ ("contents", J.str "x"); ("sha256", J.str "abc"); ("updated_at", J.str "2026-01-01"); ("updated_by_user_id", J.str "u1") ]));
    ("config file contents number rejected", err "ConfigFileResponse" (J.obj [ ("contents", J.int 1) ]));
    ("config file duplicate sha rejected", err "ConfigFileResponse" (J.obj [ ("sha256", J.str "a"); ("sha256", J.str "b") ]));
    ("task item valid", ok "TaskListItem" task_item);
    ("task item missing archived rejected", err "TaskListItem" (task_item_drop "archived"));
    ("task item updated at integer f64 kept", ok "TaskListItem" (task_item_set "updated_at" (J.int 123)));
    ("task item updated at string rejected", err "TaskListItem" (task_item_set "updated_at" (J.str "now")));
    ("task item pull requests kept", ok "TaskListItem" (task_item_set "pull_requests" (J.arr [ external_pr ])));
    ("task item pull requests garbage rejected", err "TaskListItem" (task_item_set "pull_requests" (J.arr [ J.obj [] ])));
    ("task item status display map kept", ok "TaskListItem" (task_item_set "task_status_display" (J.obj [ ("k", J.int 1) ])));
    ("task item status display non map rejected", err "TaskListItem" (task_item_set "task_status_display" (J.arr [])));
    ("task item has generated title string rejected", err "TaskListItem" (task_item_set "has_generated_title" (J.str "yes")));
    ("task valid", ok "TaskResponse" task);
    ("task missing external prs rejected", err "TaskResponse" (task_drop "external_pull_requests"));
    ("task external prs null rejected", err "TaskResponse" (task_set "external_pull_requests" J.null));
    ("task has unread absent valid", ok "TaskResponse" (task_set "has_unread_turn" J.null));
    ("task duplicate title rejected", err "TaskResponse" (add_on "title" (J.str "Other") task));
    ("external pr valid", ok "ExternalPullRequestResponse" external_pr);
    ("external pr missing pull request rejected", err "ExternalPullRequestResponse" (drop_on "pull_request" external_fields));
    ("external pr updated sha kept", ok "ExternalPullRequestResponse" (add_on "codex_updated_sha" (J.str "abc") external_pr));
    ("external pr updated sha number rejected", err "ExternalPullRequestResponse" (add_on "codex_updated_sha" (J.int 1) external_pr));
    ("git pr valid", ok "GitPullRequest" pr);
    ("git pr missing number rejected", err "GitPullRequest" (pr_drop "number"));
    ("git pr number overflow rejected", err "GitPullRequest" (pr_set "number" (J.Num "2147483648")));
    ("git pr user any json kept", ok "GitPullRequest" (pr_set "user" (J.obj [ ("login", J.str "x") ])));
    ("git pr comments string kept", ok "GitPullRequest" (pr_set "comments" (J.str "c")));
    ("git pr merged string rejected", err "GitPullRequest" (pr_set "merged" (J.str "yes")));
    ("paginated valid", ok "PaginatedListTaskListItem" (J.obj [ ("items", J.arr [ task_item ]); ("cursor", J.str "next") ]));
    ("paginated missing items rejected", err "PaginatedListTaskListItem" (J.obj [ ("cursor", J.null) ]));
    ("paginated cursor number rejected", err "PaginatedListTaskListItem" (J.obj [ ("items", J.arr []); ("cursor", J.int 1) ]));
    ("paginated malformed item rejected", err "PaginatedListTaskListItem" (J.obj [ ("items", J.arr [ J.obj [] ]) ]));
    ("code task details valid", ok "CodeTaskDetailsResponse" (J.obj [ ("task", task) ]));
    ("code task details diff turn kept", ok "CodeTaskDetailsResponse" (J.obj [ ("task", task); ("current_diff_task_turn", J.obj [ ("k", J.str "v") ]) ]));
    ("code task details missing task rejected", err "CodeTaskDetailsResponse" (J.obj []));
    ("code task details user turn non map rejected", err "CodeTaskDetailsResponse" (J.obj [ ("task", task); ("current_user_turn", J.arr []) ]));
    ("analytics usage options missing valid", ok "ModelUsage" usage);
    ("analytics usage options null valid", ok "ModelUsage" (usage_set "speed" J.null));
    ("analytics usage credits integer f64 kept", ok "ModelUsage" (usage_set "credits" (J.int 2)));
    ("analytics usage credits string rejected", err "ModelUsage" (usage_set "credits" (J.str "1.5")));
    ("analytics usage users fraction rejected", err "ModelUsage" (usage_set "users" (J.Num "1.5")));
    ("analytics usage users i64 max kept", ok "ModelUsage" (usage_set "users" (J.Num "9223372036854775807")));
    ("analytics usage users i64 overflow rejected", err "ModelUsage" (usage_set "users" (J.Num "9223372036854775808")));
    ("analytics usage total tokens kept", ok "ModelUsage" (usage_set "total_tokens" (J.int 5)));
    ("analytics usage duplicate model rejected", err "ModelUsage" (add_on "model" (J.str "other") usage));
    ("analytics active users valid", ok "ActiveUsersSummary" (J.obj [ ("total_users", J.int 3); ("clients", J.arr [ J.obj [ ("client_id", J.str "cli"); ("users", J.int 3) ] ]) ]));
    ("analytics client missing users rejected", err "ClientActiveUsersCount" (J.obj [ ("client_id", J.str "cli") ]));
    ("analytics credit events valid", ok "CreditUsageEventsResponse" (J.obj [ ("data", J.arr [ J.obj [ ("date", J.str "2026-01-01"); ("product_surface", J.str "cli"); ("credit_amount", J.Num "0.5") ] ]) ]));
    ("analytics credit events missing data rejected", err "CreditUsageEventsResponse" (J.obj []));
    ("analytics datum values map kept", ok "CurrentUserCreditUsageDatum" (J.obj [ ("date", J.str "2026-01-01"); ("values", J.obj [ ("cli", J.Num "1.5") ]) ]));
    ("analytics datum values string rejected", err "CurrentUserCreditUsageDatum" (J.obj [ ("date", J.str "2026-01-01"); ("values", J.obj [ ("cli", J.str "x") ]) ]));
    ("analytics datum map duplicate last wins", ok "CurrentUserCreditUsageDatum" (J.obj [ ("date", J.str "2026-01-01"); ("values", J.obj [ ("cli", J.Num "1.0"); ("cli", J.Num "2.0") ]) ]));
    ("analytics series missing total rejected", err "CurrentUserCreditUsageSeries" (J.obj [ ("key", J.str "k"); ("label", J.str "L") ]));
    ("registry counts complete", B.openapi_registry_counts = (45, 217, 2, 34) && B.openapi_registry_valid);
    ("required option missing defaults", B.required_option_decode [] "speed" = Ok None);
    ("unknown model rejected", err "NoSuchModel" (J.obj []));
  ]

let registry = List.map fst probes
let registry_count = List.length registry
let production_agrees () = List.for_all snd probes
