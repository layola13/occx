(* Backend-client account analytics reports (unit-test
   surface round nine).  Upstream:
   backend-client/src/client/analytics.rs.  Each report
   decodes only its own contract; another report's shape is
   rejected and the error never echoes the body. *)

include Codex_backend_client

(* ---------- account analytics ---------- *)

type analytics_report =
  | Usage_report
  | Enterprise_tokens
  | Credits_report
  | Workspace_credits
  | Enterprise_credits of string
  | Messages_report
  | Plugins_report of int
  | Skills_report of int

let analytics_route = function
  | Usage_report -> "usage/daily-token-usage-breakdown"
  | Credits_report -> "usage/credit-usage-events"
  | Workspace_credits | Enterprise_tokens ->
      "usage/daily-workspace-user-token-usage-breakdown"
  | Enterprise_credits _ -> "usage/daily-workspace-user-credit-usage"
  | Messages_report -> "analytics/daily-workspace-usage-counts"
  | Plugins_report _ -> "analytics/daily-plugin-usage-metrics"
  | Skills_report _ -> "analytics/daily-skill-usage-metrics"

let form_encode value =
  let buf = Buffer.create (String.length value) in
  String.iter
    (fun c ->
      match c with
      | 'A' .. 'Z' | 'a' .. 'z' | '0' .. '9' | '*' | '-' | '.' | '_' ->
          Buffer.add_char buf c
      | ' ' -> Buffer.add_char buf '+'
      | _ -> Printf.bprintf buf "%%%02X" (Char.code c))
    value;
  Buffer.contents buf

let analytics_url client report ~start_date ~end_date =
  let pairs = ref [] in
  let append name value = pairs := !pairs @ [ (name, value) ] in
  if report <> Credits_report then begin
    append "start_date" start_date;
    append "end_date" end_date;
    match report with
    | Enterprise_credits breakdown -> append "breakdown" breakdown
    | _ -> append "group_by" "day"
  end;
  (match report with
  | Messages_report | Plugins_report _ | Skills_report _ ->
      append "workspace_user" "true"
  | _ -> ());
  (match report with
  | Enterprise_tokens ->
      append "breakdown_by" "model";
      append "modes" "codex";
      append "modes" "work"
  | Plugins_report limit -> append "top_plugin_limit" (string_of_int limit)
  | Skills_report limit -> append "top_skill_limit" (string_of_int limit)
  | _ -> ());
  let prefix =
    match client.style with B.Codex_api -> "api/codex" | B.Chatgpt_api -> "wham"
  in
  let base =
    Printf.sprintf "%s/%s/%s" client.base_url prefix (analytics_route report)
  in
  match !pairs with
  | [] -> base
  | pairs ->
      base ^ "?"
      ^ String.concat "&"
          (List.map
             (fun (name, value) -> form_encode name ^ "=" ^ form_encode value)
             pairs)

type daily_usage = {
  date : string;
  product_surface_usage_values : (string * float) list;
}

type usage_analytics = {
  usage_data : daily_usage list;
  units : string option;
  data_freshness_ts : string option;
  group_by : string option;
  breakdown_by : string list option;
}

type credit_event = {
  event_date : string;
  product_surface : string;
  credit_amount : float;
  usage_id : string option;
}

type enterprise_credit_datum = {
  datum_date : string;
  values : (string * float) list;
}

type enterprise_credit_series = { key : string; label : string; total : float }

type enterprise_credits_analytics = {
  breakdown : string;
  enterprise_data : enterprise_credit_datum list;
  series : enterprise_credit_series list;
  unit : string option;
  enterprise_freshness_ts : string option;
}

type workspace_usage_count = {
  users : int64;
  threads : int64;
  turns : int64;
  credits : float;
}

type daily_workspace_count = {
  count_date : string;
  totals : workspace_usage_count;
  clients_count : int;
}

type messages_analytics = {
  messages_data : daily_workspace_count list;
  balance_unit : string option;
  messages_group_by : string option;
  messages_breakdown_by : string list option;
}

type plugin_overview = {
  plugin_id : string option;
  plugin_name : string;
  display_name : string;
  marketplace : string option;
  invocation_counts : int64;
}

type plugin_bucket = { bucket_date : string; overviews : plugin_overview list }

type plugins_analytics = {
  plugins_data : plugin_bucket list;
  plugins_freshness_ts : string option;
  plugins_group_by : string option;
}

type skill_overview = {
  skill_name : string;
  skill_display_name : string;
  skill_ids : string list;
  skill_invocation_counts : int64;
}

type skill_bucket = {
  skill_bucket_date : string;
  skill_overviews : skill_overview list;
}

type skills_analytics = {
  skills_data : skill_bucket list;
  skills_freshness_ts : string option;
  skills_group_by : string option;
}

type analytics_response =
  | Usage_analytics of usage_analytics
  | Credits_analytics of credit_event list
  | Enterprise_credits_analytics of enterprise_credits_analytics
  | Messages_analytics of messages_analytics
  | Plugins_analytics of plugins_analytics
  | Skills_analytics of skills_analytics

let usage_analytics_of_json json =
  let* fields = fields_of json in
  let* raw_data = req_list "data" fields in
  let* usage_data =
    map_decode
      (fun row ->
        let* row_fields = fields_of row in
        let* date = req_string "date" row_fields in
        let* product_surface_usage_values =
          match lookup "product_surface_usage_values" row_fields with
          | Some values -> float_map_of_json values
          | None -> Error "missing product_surface_usage_values"
        in
        Ok { date; product_surface_usage_values })
      raw_data
  in
  let* units = opt_string "units" fields in
  let* data_freshness_ts = opt_string "data_freshness_ts" fields in
  let* group_by = opt_string "group_by" fields in
  let* breakdown_by = opt_string_list "breakdown_by" fields in
  Ok { usage_data; units; data_freshness_ts; group_by; breakdown_by }

let credits_analytics_of_json json =
  let* fields = fields_of json in
  let* raw_data = req_list "data" fields in
  map_decode
    (fun row ->
      let* row_fields = fields_of row in
      let* event_date = req_string "date" row_fields in
      let* product_surface = req_string "product_surface" row_fields in
      let* credit_amount = req_float "credit_amount" row_fields in
      let* usage_id = opt_string "usage_id" row_fields in
      Ok { event_date; product_surface; credit_amount; usage_id })
    raw_data

let enterprise_credits_analytics_of_json json =
  let* fields = fields_of json in
  let* breakdown = req_string "breakdown" fields in
  let* raw_data = req_list "data" fields in
  let* enterprise_data =
    map_decode
      (fun row ->
        let* row_fields = fields_of row in
        let* datum_date = req_string "date" row_fields in
        let* values =
          match lookup "values" row_fields with
          | Some values -> float_map_of_json values
          | None -> Error "missing values"
        in
        Ok { datum_date; values })
      raw_data
  in
  let* raw_series = req_list "series" fields in
  let* series =
    map_decode
      (fun row ->
        let* row_fields = fields_of row in
        let* key = req_string "key" row_fields in
        let* label = req_string "label" row_fields in
        let* total = req_float "total" row_fields in
        Ok { key; label; total })
      raw_series
  in
  let* unit = opt_string "unit" fields in
  let* enterprise_freshness_ts = opt_string "data_freshness_ts" fields in
  Ok { breakdown; enterprise_data; series; unit; enterprise_freshness_ts }

let messages_analytics_of_json json =
  let* fields = fields_of json in
  let* raw_data = req_list "data" fields in
  let* messages_data =
    map_decode
      (fun row ->
        let* row_fields = fields_of row in
        let* count_date = req_string "date" row_fields in
        let* totals =
          match lookup "totals" row_fields with
          | Some totals_json ->
              let* totals_fields = fields_of totals_json in
              let* users = req_int64 "users" totals_fields in
              let* threads = req_int64 "threads" totals_fields in
              let* turns = req_int64 "turns" totals_fields in
              let* credits = req_float "credits" totals_fields in
              Ok { users; threads; turns; credits }
          | None -> Error "missing totals"
        in
        let* clients = req_list "clients" row_fields in
        Ok { count_date; totals; clients_count = List.length clients })
      raw_data
  in
  let* balance_unit = opt_string "balance_unit" fields in
  let* messages_group_by = opt_string "group_by" fields in
  let* messages_breakdown_by = opt_string_list "breakdown_by" fields in
  Ok
    {
      messages_data;
      balance_unit;
      messages_group_by;
      messages_breakdown_by;
    }

let plugins_analytics_of_json json =
  let* fields = fields_of json in
  let* raw_data = req_list "data" fields in
  let* plugins_data =
    map_decode
      (fun row ->
        let* row_fields = fields_of row in
        let* bucket_date = req_string "date" row_fields in
        let* raw_overviews = req_list "plugin_usage_overviews" row_fields in
        let* overviews =
          map_decode
            (fun overview ->
              let* overview_fields = fields_of overview in
              let* plugin_id = opt_string "plugin_id" overview_fields in
              let* plugin_name = req_string "plugin_name" overview_fields in
              let* display_name =
                req_string "display_name" overview_fields
              in
              let* marketplace = opt_string "marketplace" overview_fields in
              let* invocation_counts =
                req_int64 "invocation_counts" overview_fields
              in
              Ok
                {
                  plugin_id;
                  plugin_name;
                  display_name;
                  marketplace;
                  invocation_counts;
                })
            raw_overviews
        in
        Ok { bucket_date; overviews })
      raw_data
  in
  let* plugins_freshness_ts = opt_string "data_freshness_ts" fields in
  let* plugins_group_by = opt_string "group_by" fields in
  Ok { plugins_data; plugins_freshness_ts; plugins_group_by }

let skills_analytics_of_json json =
  let* fields = fields_of json in
  let* raw_data = req_list "data" fields in
  let* skills_data =
    map_decode
      (fun row ->
        let* row_fields = fields_of row in
        let* skill_bucket_date = req_string "date" row_fields in
        let* raw_overviews = req_list "skill_usage_overviews" row_fields in
        let* skill_overviews =
          map_decode
            (fun overview ->
              let* overview_fields = fields_of overview in
              let* skill_name = req_string "skill_name" overview_fields in
              let* skill_display_name =
                req_string "display_name" overview_fields
              in
              let* raw_ids = req_list "skill_ids" overview_fields in
              let* skill_ids = string_list_of_json raw_ids in
              let* skill_invocation_counts =
                req_int64 "invocation_counts" overview_fields
              in
              Ok
                {
                  skill_name;
                  skill_display_name;
                  skill_ids;
                  skill_invocation_counts;
                })
            raw_overviews
        in
        Ok { skill_bucket_date; skill_overviews })
      raw_data
  in
  let* skills_freshness_ts = opt_string "data_freshness_ts" fields in
  let* skills_group_by = opt_string "group_by" fields in
  Ok { skills_data; skills_freshness_ts; skills_group_by }

(* Each report decodes only its own contract; another report's
   shape is rejected and the error never echoes the body. *)
let analytics_response_of_json report json =
  match report with
  | Usage_report | Enterprise_tokens | Workspace_credits ->
      usage_analytics_of_json json
      |> Result.map (fun value -> Usage_analytics value)
  | Credits_report ->
      credits_analytics_of_json json
      |> Result.map (fun value -> Credits_analytics value)
  | Enterprise_credits _ ->
      enterprise_credits_analytics_of_json json
      |> Result.map (fun value -> Enterprise_credits_analytics value)
  | Messages_report ->
      messages_analytics_of_json json
      |> Result.map (fun value -> Messages_analytics value)
  | Plugins_report _ ->
      plugins_analytics_of_json json
      |> Result.map (fun value -> Plugins_analytics value)
  | Skills_report _ ->
      skills_analytics_of_json json
      |> Result.map (fun value -> Skills_analytics value)

let get_account_analytics client report ~start_date ~end_date =
  let url = analytics_url client report ~start_date ~end_date in
  let* resp = exec client ~meth:"GET" ~url () in
  decode_body resp "Invalid analytics response."
    (analytics_response_of_json report)

