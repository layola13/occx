(* Account analytics report projection, display models,
   section layout and report client surface.  Upstream:
   analytics/report_data.rs (10 residual declarations),
   models.rs (9), sections.rs (9) and client.rs (9)
   non-test bodies at 52baeae.  Host HTTP/session effects
   are explicit plans; projection fields, section order,
   routing and error wording follow upstream.  Credentials
   never appear in plans.  ococ overlap: none beyond generic
   table shapes registered only; analytics policy is codex
   surface. *)

(* ---- report_data.rs ---- *)

(* Projects endpoint-specific backend models into inputs for
   display normalization; never used to deserialize HTTP
   responses.  Optional fields select each report's inputs;
   missing backend values stay missing. *)

type analytics_series = { series_key : string; series_label : string }

type premium_usage = { credit_usage_credits : (string * float) list }

type usage_attribution = {
  thread_source : string option;
  turn_trigger : string option;
  attribution_model : string option;
  surface : string option;
  attribution_value : float;
}

type analytics_count = { count_turns : float }

type analytics_model = {
  model : string;
  credits : float option;
  uncached_text_input_tokens : float option;
  cached_text_input_tokens : float option;
  text_output_tokens : float option;
  text_total_tokens : float option;
  model_turns : float option;
  on_demand_credits : float option;
  speed : string option;
}

(* Enterprise model groups carry text token counts
   independently of billing amounts. *)
type analytics_token_group = {
  dimensions : (string * string) list;
  is_other : bool;
  group_uncached_tokens : float option;
  group_cached_tokens : float option;
  group_output_tokens : float option;
}

type analytics_client = { client_id : string; client_turns : float }

type analytics_tool = {
  display_name : string;
  invocation_counts : float;
}

type analytics_record = {
  date : string;
  values : (string * float) list option;
  product_surface_usage_values : (string * float) list option;
  premium_usage_values : premium_usage option;
  attribution : usage_attribution list option;
  credit_amount : float option;
  product_surface : string option;
  totals : analytics_count option;
  models : analytics_model list option;
  groups : analytics_token_group list option;
  clients : analytics_client list option;
  plugin_usage_overviews : analytics_tool list option;
  skill_usage_overviews : analytics_tool list option;
}

let analytics_record_default date =
  { date; values = None; product_surface_usage_values = None;
    premium_usage_values = None; attribution = None;
    credit_amount = None; product_surface = None; totals = None;
    models = None; groups = None; clients = None;
    plugin_usage_overviews = None; skill_usage_overviews = None }

type analytics_data = {
  data : analytics_record list;
  units : string option;
  data_freshness_ts : string option;
  series : analytics_series list option;
}

let analytics_data_default =
  { data = []; units = None; data_freshness_ts = None; series = None }

type analytics_response_kind =
  | Usage_response
  | Credits_response
  | Enterprise_credits_response
  | Messages_response
  | Plugins_response
  | Skills_response

(* Which projected fields each endpoint populates. *)
let response_fields = function
  | Usage_response ->
      [ "units"; "data_freshness_ts"; "product_surface_usage_values";
        "premium_usage_values"; "attribution"; "models"; "groups" ]
  | Credits_response -> [ "credit_amount"; "product_surface" ]
  | Enterprise_credits_response ->
      [ "data_freshness_ts"; "series"; "values" ]
  | Messages_response -> [ "totals"; "clients"; "models" ]
  | Plugins_response -> [ "data_freshness_ts"; "plugin_usage_overviews" ]
  | Skills_response -> [ "data_freshness_ts"; "skill_usage_overviews" ]

(* Backend integer counts widen to f64; is_other defaults
   false. *)
let widen_count count = float_of_int count
let group_is_other = function Some value -> value | None -> false

(* ---- models.rs ---- *)

type account_kind = Consumer | Business | Enterprise | Unknown_kind

type plan_facts = {
  plan_present : bool;
  plan_unknown : bool;
  plan_sci : bool;
  plan_team_like : bool;
  plan_workspace : bool;
  plan_name : string;
}

(* Billing families match the App's consumer, business and
   workspace scopes. *)
let account_kind_of_plan plan =
  if (not plan.plan_present) || plan.plan_unknown then Unknown_kind
  else if plan.plan_sci then Business
  else if plan.plan_team_like then Business
  else if plan.plan_workspace then Enterprise
  else Consumer

(* thread_usage_supported: match the existing CLI capability
   without widening other workspace reports. *)
let thread_usage_supported plan_name =
  match plan_name with
  | Some ("Business" | "EnterpriseCbpUsageBased"
         | "EnterpriseCbpAutomation") ->
      true
  | _ -> false

type account_analytics_report =
  | Usage_report
  | Credits_report
  | Messages_report
  | Plugins_report
  | Skills_report

type account_analytics_grouping =
  | Feature
  | Model_grouping
  | Surface
  | Task_start
  | Speed_grouping
  | Reasoning
  | Token_type

(* credit_groupings per billing family. *)
let credit_groupings kind =
  match kind with
  | Business -> [ Surface; Model_grouping; Speed_grouping ]
  | Enterprise ->
      [ Surface; Model_grouping; Speed_grouping; Reasoning ]
  | Consumer -> [ Surface ]
  | Unknown_kind -> []

type account_analytics_unit =
  | Relative_usage
  | Credits_unit
  | Count_unit
  | Tokens_unit

type account_analytics_value = {
  value_key : string;
  value_label : string;
  value : float;
}

type account_analytics_day = {
  day_date : string;
  (* Full daily denominator, including non-task usage when
     grouped by task start. *)
  total : float;
  day_values : account_analytics_value list;
}

type account_analytics_history = {
  unit : account_analytics_unit;
  (* Source freshness in Unix seconds; not a completeness
     watermark. *)
  updated_at : int option;
  history_data : account_analytics_day list;
}

(* ---- sections.rs ---- *)

(* Stable identities preserve selections while account
   layouts change their order. *)
type section =
  | Usage_section
  | Plugins_section
  | Credits_section
  | Chats_section
  | Activity_section
  | Skills_section
  | Plan_section
  | Summary_section

let section_index = function
  | Usage_section -> 0
  | Plugins_section -> 1
  | Credits_section -> 2
  | Chats_section -> 3
  | Activity_section -> 4
  | Skills_section -> 5
  | Plan_section -> 6
  | Summary_section -> 7

let section_report = function
  | Usage_section -> Some Usage_report
  | Plugins_section -> Some Plugins_report
  | Credits_section -> Some Credits_report
  | Chats_section | Plan_section | Summary_section -> None
  | Activity_section -> Some Messages_report
  | Skills_section -> Some Skills_report

type section_state = {
  history_ready : bool;
  cursor : int;
  detail : int option;
  group : int;
  scroll_offset : int;
  follow_selection_on_focus : bool;
}

let section_state_default =
  { history_ready = false; cursor = 6; detail = None; group = 0;
    scroll_offset = 0; follow_selection_on_focus = false }

(* Section-only indexing keeps report identity separate from
   array positions. *)
let section_state_at states section = states.(section_index section)

let index_mut states section state =
  let states = Array.copy states in
  states.(section_index section) <- state;
  states

(* Usage, product activity and tools each share one range
   across their related sections. *)
type range_group = Usage_range | Activity_range | Tools_range

let range_group ~business section =
  match section with
  | Usage_section when business -> Activity_range
  | Usage_section | Credits_section | Chats_section | Plan_section
  | Summary_section ->
      Usage_range
  | Activity_section -> Activity_range
  | Plugins_section | Skills_section -> Tools_range

let range_group_index = function
  | Usage_range -> 0
  | Activity_range -> 1
  | Tools_range -> 2

(* visible_sections per account kind; resolving the account
   precedes report loading. *)
let visible_sections kind ~thread_usage =
  match kind with
  | None -> []
  | Some Unknown_kind -> [ Summary_section ]
  | Some Consumer ->
      [ Summary_section; Usage_section; Plan_section;
        Activity_section; Plugins_section; Skills_section;
        Chats_section ]
  | Some (Business | Enterprise) ->
      [ Summary_section; Credits_section; Usage_section;
        Plugins_section; Skills_section ]
      @ (if thread_usage then [ Chats_section ] else [])

(* poll_reports: identity invalidation refreshes everything;
   otherwise poll each load, start reports, clamp the Usage
   group for non-business accounts and the Chats cursor. *)
let poll_reports_decision ~identity_invalidated =
  if identity_invalidated then `Refresh else `Poll_and_start

let clamp_usage_group ~business ~consumer_attribution ~group =
  if (not business) && not consumer_attribution
     && group <> 0 && group <> 2
  then 0
  else group

let clamp_chats_cursor ~cursor ~rows =
  min cursor (max 0 (rows - 1))

(* start_reports group defaults. *)
let usage_group_choices ~business =
  if business then [ 6; 2 ] else [ 1; 2; 0; 3 ]

let default_usage_group kind ~business =
  match kind with
  | Some Business -> 2
  | _ -> List.hd (usage_group_choices ~business)

let chats_timeout_seconds ~business = if business then 90 else 120

(* section_date_range: 7 or 30 days ending at end_date. *)
let section_range_days range = if range = 0 then 7 else 30

(* change_range: toggle the group's range, shift cursors and
   details by the 23-day delta, reload report sections in
   the group (Chats/Plan/Summary excluded). *)
let change_range_cursor ~range ~cursor =
  if range = 1 then cursor + 23 else max 0 (cursor - 23)

let change_range_detail ~range ~detail =
  match detail with
  | None -> None
  | Some day ->
      if range = 1 then Some (day + 23)
      else if day >= 23 then Some (day - 23)
      else None

let change_range_reloads section ~same_group =
  same_group
  && (match section with
      | Chats_section | Plan_section | Summary_section -> false
      | _ -> section_report section <> None)

(* ---- client.rs ---- *)

let unavailable_error = "Analytics is unavailable for this connection."
let plan_error = "Couldn't load account plan. Press R to retry Analytics."
let changed_error = "Account changed. Press R to refresh Analytics."

(* account_label / credit_groups / attributed_usage /
   token_models read the captured session; credit groups
   default to [0] before it resolves. *)
let account_label session_email = session_email

let credit_groups session_groups =
  match session_groups with Some groups -> groups | None -> [ 0 ]

(* report_client trust gate: only open a view if the
   connected server permits direct bearer use -- https, no
   explicit port, allowed ChatGPT host, exact origin, no
   routing constraint, non-empty header-safe workspace. *)
type report_client_facts = {
  scheme : string;
  port_present : bool;
  host_allowed : bool;
  origin_matches : bool;
  routing_no_constraint : bool;
  workspace_nonempty : bool;
  workspace_header_safe : bool;
  is_test : bool;
  host : string;
}

let report_client_trusted facts =
  let trusted =
    (facts.scheme = "https" && not facts.port_present
     && facts.host_allowed)
    || (facts.is_test && facts.scheme = "http"
        && facts.host = "127.0.0.1")
  in
  trusted && facts.origin_matches && facts.routing_no_constraint
  && facts.workspace_nonempty && facts.workspace_header_safe

let report_client_base origin = origin ^ "/backend-api"

(* session() failure mapping. *)
type session_step =
  | Read_account
  | Chatgpt_account
  | User_id
  | Routing
  | Report_client
  | Rate_limits
  | Account_id_match
  | Plan_type

let session_step_error = function
  | Read_account | Chatgpt_account | User_id | Routing
  | Report_client ->
      unavailable_error
  | Rate_limits | Account_id_match | Plan_type -> plan_error

(* ensure_identity: every report shares the same privacy
   boundary, including cached loads; failure invalidates. *)
let ensure_identity ~session_ok ~is_current =
  match (session_ok, is_current) with
  | Ok (), true -> Ok ()
  | Ok (), false -> Error changed_error
  | Error error, _ -> Error error

(* plan_history is consumer-only. *)
let plan_history_applies kind = kind = Consumer

(* filtered_history grouping coercion: enterprise/business
   token reports force TokenType outside Model/TokenType;
   unattributed usage falls back Feature/TaskStart to
   Surface. *)
let filtered_grouping ~enterprise_tokens ~attributed ~report grouping =
  if enterprise_tokens then
    match grouping with
    | Model_grouping | Token_type -> grouping
    | _ -> Token_type
  else if report = Usage_report && not attributed then
    match grouping with
    | Feature | Task_start -> Surface
    | other -> other
  else grouping

let invalid_date_range_error = "Invalid analytics date range."

let unsupported_breakdown_error =
  "This credit breakdown is not supported for this account type."

(* Cache key: credit events have no range parameters; other
   grouping changes reuse the same payload.  History errors
   evict the cached response. *)
let history_cache_key ~is_credits ~start ~end_date =
  if is_credits then ("credits", "", "") else ("report", start, end_date)

(* route(): account type selects billing semantics, never
   activity-report eligibility. *)
type analytics_route =
  | Enterprise_tokens
  | Workspace_credits
  | Usage_route
  | Messages_route
  | Enterprise_credits of string
  | Credits_route
  | Plugins_route of int
  | Skills_route of int

let route report grouping kind =
  let enterprise = kind = Enterprise in
  match report with
  | Usage_report when enterprise -> Some Enterprise_tokens
  | Usage_report when kind = Business -> Some Workspace_credits
  | Usage_report -> Some Usage_route
  | Messages_report -> Some Messages_route
  | Credits_report
    when not (List.mem grouping (credit_groupings kind)) ->
      None
  | Credits_report when enterprise ->
      (match grouping with
       | Surface -> Some (Enterprise_credits "product")
       | Model_grouping -> Some (Enterprise_credits "model")
       | Speed_grouping -> Some (Enterprise_credits "speed")
       | Reasoning -> Some (Enterprise_credits "reasoning_effort")
       | Feature | Task_start | Token_type -> None)
  | Credits_report when kind = Business -> Some Workspace_credits
  | Credits_report -> Some Credits_route
  | Plugins_report -> Some (Plugins_route (if enterprise then 8 else 10))
  | Skills_report -> Some (Skills_route (if enterprise then 6 else 10))

let request_error status =
  match status with
  | Some 401 -> "Sign in again to load this report."
  | Some 403 -> "Access denied for this report."
  | Some 404 -> "This report endpoint is unavailable. Press R to retry."
  | _ -> "Report request failed. Press R to retry."

(* Session::request retry: one refresh on unauthorized when
   the fresh credential differs. *)
let request_retry ~unauthorized ~fresh_present ~fresh_differs =
  unauthorized && fresh_present && fresh_differs

(* token(): ChatGPT auth modes only, non-blank credential. *)
let token_accepted ~auth_mode ~nonblank =
  (auth_mode = "Chatgpt" || auth_mode = "ChatgptAuthTokens") && nonblank
