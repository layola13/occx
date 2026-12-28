(* Completeness deepening round 43 (2026-12-25): codex-api
   memories/search/safety-buffering execution本体, semantic 1:1
   at 52baeae.  Transcribes the executing layer earlier rounds
   left as endpoint constants over supplied state —
   endpoint/memories.rs whole (POST memories/trace_summarize,
   SummarizeResponse strict decode, summarize_input encode-error
   wording), common.rs MemorySummarizeInput/Output whole (traces
   rename, reasoning skip, trace_summary alias raw_memory),
   endpoint/search.rs whole (POST alpha/search, encode/decode
   error wording, telemetry threading), search.rs whole (MCP
   resource action arms, request/commands/settings field order
   with skip_serializing_if, untagged input and external-web-
   access, lowercase/snake_case enum arms, SearchResponse
   opaque results with default), safety_buffering.rs whole
   (either header gates, enabled value does not gate the faster
   model, first-value to_str visibility).  Overlap registered
   only: endpoint shaping from Codex_api_endpoints, error
   shaping from Codex_api_error; nothing replaced.  ococ
   overlap unchanged. *)

module J = Codex_json
module E = Codex_api_endpoints
module Err = Codex_api_error

let registry =
  [
    "memories client new session";
    "memories with telemetry threading";
    "memories path trace summarize";
    "memories summarize post execute";
    "memories summarize parse output";
    "memories summarize stream error arm";
    "memories summarize input encode";
    "memories summarize input encode error";
    "memories input field order traces";
    "memories input reasoning skip";
    "memories raw memory field order";
    "memories output trace summary alias";
    "memories output duplicate alias fails";
    "memories output strict required";
    "search client new session";
    "search with telemetry threading";
    "search endpoint alpha search";
    "search post execute body";
    "search encode error wording";
    "search decode error wording";
    "search mcp connector constants";
    "search mcp resource action arms";
    "search mcp settings shape";
    "search request field order skips";
    "search input untagged arms";
    "search commands field order";
    "search commands default empty";
    "search query operation fields";
    "search open click find screenshot";
    "search finance asset arms";
    "search weather operation fields";
    "search sports enum arms";
    "search time response length arms";
    "search external web access untagged";
    "search settings field order skips";
    "search approximate location arms";
    "search context size arms";
    "search filters image settings";
    "search allowed caller arms";
    "search response decode opaque";
    "search response results default";
    "search response strict required";
    "search commands decode strict";
    "search settings decode strict";
    "safety header names";
    "safety neither header none";
    "safety enabled only treatment";
    "safety faster only treatment";
    "safety enabled false not gating";
    "safety faster unreadable none";
    "safety faster first value";
    "safety faster space tab visible";
    "api lib search reexports";
    "production agrees memories search safety";
  ]

let registry_count = List.length registry

(* ---------- shared strict-serde helpers ---------- *)

let fields_of = function J.Obj fields -> Some fields | _ -> None

let has_duplicate known fields =
  List.exists
    (fun k -> List.length (List.filter (fun (n, _) -> n = k) fields) > 1)
    known

let opt_field name fields = List.assoc_opt name fields

(* Option<T> field: missing or null is None, wrong type fails. *)
let opt_string name fields =
  match opt_field name fields with
  | None | Some J.Null -> Ok None
  | Some (J.Str v) -> Ok (Some v)
  | Some _ -> Error name

let req_string name fields =
  match opt_field name fields with
  | Some (J.Str v) -> Ok v
  | _ -> Error name

let is_u64_text n =
  n <> ""
  && String.for_all (fun c -> c >= '0' && c <= '9') n
  && (match Int64.of_string_opt n with
     | Some v -> v >= 0L
     | None -> String.length n <= 20)

let opt_u64 name fields =
  match opt_field name fields with
  | None | Some J.Null -> Ok None
  | Some (J.Num n) when is_u64_text n -> Ok (Some n)
  | Some _ -> Error name

let opt_bool name fields =
  match opt_field name fields with
  | None | Some J.Null -> Ok None
  | Some (J.Bool b) -> Ok (Some b)
  | Some _ -> Error name

let opt_string_list name fields =
  match opt_field name fields with
  | None | Some J.Null -> Ok None
  | Some (J.Arr items) ->
      let rec go acc = function
        | [] -> Ok (Some (List.rev acc))
        | J.Str v :: rest -> go (v :: acc) rest
        | _ -> Error name
      in
      go [] items
  | Some _ -> Error name

let ( let* ) = Result.bind

let skip_none name value fields =
  match value with None -> fields | Some v -> fields @ [ (name, v) ]

(* ---------- common.rs memory summarize types ---------- *)

type raw_memory_metadata = { source_path : string }

type raw_memory = {
  raw_id : string;
  raw_metadata : raw_memory_metadata;
  raw_items : J.t list;
}

type memory_summarize_input = {
  input_model : string;
  input_raw_memories : raw_memory list;
  input_reasoning : J.t option;
}

type memory_summarize_output = {
  output_raw_memory : string;
  output_memory_summary : string;
}

let raw_memory_to_json r =
  J.obj
    [
      ("id", J.str r.raw_id);
      ("metadata", J.obj [ ("source_path", J.str r.raw_metadata.source_path) ]);
      ("items", J.arr r.raw_items);
    ]

(* Field order model, traces (renamed raw_memories), reasoning
   skipped when None. *)
let memory_summarize_input_to_json input =
  let fields =
    [
      ("model", J.str input.input_model);
      ("traces", J.arr (List.map raw_memory_to_json input.input_raw_memories));
    ]
  in
  J.obj (skip_none "reasoning" input.input_reasoning fields)

(* trace_summary with alias raw_memory: either name binds the
   same field, both present is a duplicate-field failure;
   memory_summary required; unknown fields ignored. *)
let memory_summarize_output_of_json json =
  match fields_of json with
  | None -> Error "output item"
  | Some fields ->
      if has_duplicate [ "trace_summary"; "raw_memory"; "memory_summary" ] fields
      then Error "duplicate field"
      else
        let raw =
          match
            (opt_field "trace_summary" fields, opt_field "raw_memory" fields)
          with
          | Some (J.Str v), None | None, Some (J.Str v) -> Ok v
          | Some _, Some _ -> Error "duplicate field trace_summary"
          | _ -> Error "trace_summary"
        in
        let* raw = raw in
        let* summary = req_string "memory_summary" fields in
        Ok { output_raw_memory = raw; output_memory_summary = summary }

(* ---------- endpoint/memories.rs ---------- *)

let memories_path = "memories/trace_summarize"

(* Host session: EndpointSession::execute over the transport;
   Ok carries the response body bytes. *)
type endpoint_session = {
  execute :
    meth:string ->
    path:string ->
    extra_headers:(string * string) list ->
    body:J.t option ->
    (string, Err.t) result;
  request_telemetry : string option;
}

type memories_client = { memories_session : endpoint_session }

let memories_client_new session = { memories_session = session }

let memories_with_telemetry client request =
  {
    memories_session =
      { client.memories_session with request_telemetry = request };
  }

let parse_summarize_response body =
  match J.of_string body with
  | Error e -> Error (Err.Stream e)
  | Ok json -> (
      match fields_of json with
      | Some fields when not (has_duplicate [ "output" ] fields) -> (
          match opt_field "output" fields with
          | Some (J.Arr items) ->
              let rec go acc = function
                | [] -> Ok (List.rev acc)
                | item :: rest -> (
                    match memory_summarize_output_of_json item with
                    | Ok o -> go (o :: acc) rest
                    | Error e -> Error (Err.Stream e))
              in
              go [] items
          | _ -> Error (Err.Stream "output"))
      | _ -> Error (Err.Stream "output"))

let memories_summarize client ~body ~extra_headers =
  match
    client.memories_session.execute ~meth:"POST" ~path:memories_path
      ~extra_headers ~body:(Some body)
  with
  | Error e -> Error e
  | Ok resp_body -> parse_summarize_response resp_body

(* to_value failure wording; the typed encoder above cannot
   fail, so the host encoder arm is supplied explicitly. *)
let memories_summarize_input_with_encoder client ~encode ~extra_headers =
  match encode () with
  | Error e ->
      Error
        (Err.Stream
           (Printf.sprintf "failed to encode memory summarize input: %s" e))
  | Ok body -> memories_summarize client ~body ~extra_headers

let memories_summarize_input client input ~extra_headers =
  memories_summarize_input_with_encoder client
    ~encode:(fun () -> Ok (memory_summarize_input_to_json input))
    ~extra_headers

(* ---------- search.rs constants and MCP resource ---------- *)

let search_mcp_connector_id = "connector_openai_search_service"
let search_mcp_context_key = "openai/search_context"

(* trim_matches('/') both ends, exactly three segments,
   connector match, non-empty target and action. *)
let search_mcp_resource_action uri =
  let trim_slashes s =
    let n = String.length s in
    let i = ref 0 in
    while !i < n && s.[!i] = '/' do
      incr i
    done;
    let j = ref n in
    while !j > !i && s.[!j - 1] = '/' do
      decr j
    done;
    String.sub s !i (!j - !i)
  in
  match String.split_on_char '/' (trim_slashes uri) with
  | [ connector; target; action ]
    when connector = search_mcp_connector_id && target <> "" && action <> "" ->
      Some action
  | _ -> None

type search_mcp_settings = {
  mcp_allowed_domains : string list option;
  mcp_ephemeral : bool;
}

(* ---------- search.rs request types ---------- *)

type search_input = Search_text of string | Search_items of J.t list

let search_input_to_json = function
  | Search_text text -> J.str text
  | Search_items items -> J.arr items

type search_query = {
  query_q : string;
  query_recency : string option;
  query_domains : string list option;
}

type open_operation = {
  open_ref_id : string;
  open_lineno : string option;
}

type click_operation = { click_ref_id : string; click_id : string }

type find_operation = { find_ref_id : string; find_pattern : string }

type screenshot_operation = {
  screenshot_ref_id : string;
  screenshot_pageno : string;
}

type finance_asset_type = Equity | Fund | Crypto | Index

let finance_asset_type_to_string = function
  | Equity -> "equity"
  | Fund -> "fund"
  | Crypto -> "crypto"
  | Index -> "index"

let finance_asset_type_of_string = function
  | "equity" -> Some Equity
  | "fund" -> Some Fund
  | "crypto" -> Some Crypto
  | "index" -> Some Index
  | _ -> None

type finance_operation = {
  finance_ticker : string;
  finance_type : finance_asset_type;
  finance_market : string option;
}

type weather_operation = {
  weather_location : string;
  weather_start : string option;
  weather_duration : string option;
}

type sports_tool_name = Sports_tool

type sports_function = Schedule | Standings

type sports_league = Nba | Wnba | Nfl | Nhl | Mlb | Epl | Ncaamb | Ncaawb | Ipl

let sports_function_to_string = function
  | Schedule -> "schedule"
  | Standings -> "standings"

let sports_league_to_string = function
  | Nba -> "nba"
  | Wnba -> "wnba"
  | Nfl -> "nfl"
  | Nhl -> "nhl"
  | Mlb -> "mlb"
  | Epl -> "epl"
  | Ncaamb -> "ncaamb"
  | Ncaawb -> "ncaawb"
  | Ipl -> "ipl"

let sports_league_of_string = function
  | "nba" -> Some Nba
  | "wnba" -> Some Wnba
  | "nfl" -> Some Nfl
  | "nhl" -> Some Nhl
  | "mlb" -> Some Mlb
  | "epl" -> Some Epl
  | "ncaamb" -> Some Ncaamb
  | "ncaawb" -> Some Ncaawb
  | "ipl" -> Some Ipl
  | _ -> None

type sports_operation = {
  sports_tool : sports_tool_name option;
  sports_fn : sports_function;
  sports_league : sports_league;
  sports_team : string option;
  sports_opponent : string option;
  sports_date_from : string option;
  sports_date_to : string option;
  sports_num_games : string option;
  sports_locale : string option;
}

type time_operation = { time_utc_offset : string }

type search_response_length = Short | Medium_length | Long

let search_response_length_to_string = function
  | Short -> "short"
  | Medium_length -> "medium"
  | Long -> "long"

type search_commands = {
  cmd_search_query : search_query list option;
  cmd_literature_search_query : search_query list option;
  cmd_image_query : search_query list option;
  cmd_open : open_operation list option;
  cmd_click : click_operation list option;
  cmd_find : find_operation list option;
  cmd_screenshot : screenshot_operation list option;
  cmd_finance : finance_operation list option;
  cmd_weather : weather_operation list option;
  cmd_sports : sports_operation list option;
  cmd_time : time_operation list option;
  cmd_response_length : search_response_length option;
}

let default_search_commands =
  {
    cmd_search_query = None;
    cmd_literature_search_query = None;
    cmd_image_query = None;
    cmd_open = None;
    cmd_click = None;
    cmd_find = None;
    cmd_screenshot = None;
    cmd_finance = None;
    cmd_weather = None;
    cmd_sports = None;
    cmd_time = None;
    cmd_response_length = None;
  }

let u64_json n = J.Num n
let string_list_json xs = J.arr (List.map J.str xs)

let search_query_to_json q =
  let fields = [ ("q", J.str q.query_q) ] in
  let fields = skip_none "recency" (Option.map u64_json q.query_recency) fields in
  let fields =
    skip_none "domains" (Option.map string_list_json q.query_domains) fields
  in
  J.obj fields

let open_operation_to_json o =
  J.obj
    (skip_none "lineno" (Option.map u64_json o.open_lineno)
       [ ("ref_id", J.str o.open_ref_id) ])

let click_operation_to_json o =
  J.obj [ ("ref_id", J.str o.click_ref_id); ("id", u64_json o.click_id) ]

let find_operation_to_json o =
  J.obj [ ("ref_id", J.str o.find_ref_id); ("pattern", J.str o.find_pattern) ]

let screenshot_operation_to_json o =
  J.obj
    [
      ("ref_id", J.str o.screenshot_ref_id);
      ("pageno", u64_json o.screenshot_pageno);
    ]

let finance_operation_to_json o =
  J.obj
    (skip_none "market" (Option.map J.str o.finance_market)
       [
         ("ticker", J.str o.finance_ticker);
         ("type", J.str (finance_asset_type_to_string o.finance_type));
       ])

let weather_operation_to_json o =
  let fields = [ ("location", J.str o.weather_location) ] in
  let fields = skip_none "start" (Option.map J.str o.weather_start) fields in
  let fields =
    skip_none "duration" (Option.map u64_json o.weather_duration) fields
  in
  J.obj fields

let sports_operation_to_json o =
  let fields =
    skip_none "tool"
      (Option.map (fun Sports_tool -> J.str "sports") o.sports_tool)
      []
  in
  let fields =
    fields
    @ [
        ("fn", J.str (sports_function_to_string o.sports_fn));
        ("league", J.str (sports_league_to_string o.sports_league));
      ]
  in
  let fields = skip_none "team" (Option.map J.str o.sports_team) fields in
  let fields =
    skip_none "opponent" (Option.map J.str o.sports_opponent) fields
  in
  let fields =
    skip_none "date_from" (Option.map J.str o.sports_date_from) fields
  in
  let fields = skip_none "date_to" (Option.map J.str o.sports_date_to) fields in
  let fields =
    skip_none "num_games" (Option.map u64_json o.sports_num_games) fields
  in
  let fields = skip_none "locale" (Option.map J.str o.sports_locale) fields in
  J.obj fields

let time_operation_to_json o = J.obj [ ("utc_offset", J.str o.time_utc_offset) ]

let list_json f xs = J.arr (List.map f xs)

(* Declaration order, every field skipped when None; the
   Default value serializes to an empty object. *)
let search_commands_to_json c =
  let fields = [] in
  let fields =
    skip_none "search_query"
      (Option.map (list_json search_query_to_json) c.cmd_search_query)
      fields
  in
  let fields =
    skip_none "literature_search_query"
      (Option.map (list_json search_query_to_json)
         c.cmd_literature_search_query)
      fields
  in
  let fields =
    skip_none "image_query"
      (Option.map (list_json search_query_to_json) c.cmd_image_query)
      fields
  in
  let fields =
    skip_none "open" (Option.map (list_json open_operation_to_json) c.cmd_open)
      fields
  in
  let fields =
    skip_none "click"
      (Option.map (list_json click_operation_to_json) c.cmd_click)
      fields
  in
  let fields =
    skip_none "find" (Option.map (list_json find_operation_to_json) c.cmd_find)
      fields
  in
  let fields =
    skip_none "screenshot"
      (Option.map (list_json screenshot_operation_to_json) c.cmd_screenshot)
      fields
  in
  let fields =
    skip_none "finance"
      (Option.map (list_json finance_operation_to_json) c.cmd_finance)
      fields
  in
  let fields =
    skip_none "weather"
      (Option.map (list_json weather_operation_to_json) c.cmd_weather)
      fields
  in
  let fields =
    skip_none "sports"
      (Option.map (list_json sports_operation_to_json) c.cmd_sports)
      fields
  in
  let fields =
    skip_none "time" (Option.map (list_json time_operation_to_json) c.cmd_time)
      fields
  in
  let fields =
    skip_none "response_length"
      (Option.map
         (fun v -> J.str (search_response_length_to_string v))
         c.cmd_response_length)
      fields
  in
  J.obj fields

type external_web_access_mode = Cached | Indexed | Live

type external_web_access =
  | Access_boolean of bool
  | Access_mode of external_web_access_mode

let external_web_access_to_json = function
  | Access_boolean b -> J.bool b
  | Access_mode Cached -> J.str "cached"
  | Access_mode Indexed -> J.str "indexed"
  | Access_mode Live -> J.str "live"

type location_type = Approximate

type approximate_location = {
  location_type : location_type;
  location_country : string option;
  location_region : string option;
  location_city : string option;
  location_timezone : string option;
}

let approximate_location_to_json l =
  let fields = [ ("type", J.str "approximate") ] in
  let fields = skip_none "country" (Option.map J.str l.location_country) fields in
  let fields = skip_none "region" (Option.map J.str l.location_region) fields in
  let fields = skip_none "city" (Option.map J.str l.location_city) fields in
  let fields =
    skip_none "timezone" (Option.map J.str l.location_timezone) fields
  in
  J.obj fields

type search_context_size = Low_context | Medium_context | High_context

let search_context_size_to_string = function
  | Low_context -> "low"
  | Medium_context -> "medium"
  | High_context -> "high"

type search_filters = {
  filters_allowed_domains : string list option;
  filters_blocked_domains : string list option;
}

type search_image_settings = {
  image_max_results : string option;
  image_caption : bool option;
}

type allowed_caller = Direct | Shell | Code_interpreter

let allowed_caller_to_string = function
  | Direct -> "direct"
  | Shell -> "shell"
  | Code_interpreter -> "code_interpreter"

type search_settings = {
  settings_user_location : approximate_location option;
  settings_search_context_size : search_context_size option;
  settings_filters : search_filters option;
  settings_image_settings : search_image_settings option;
  settings_allowed_callers : allowed_caller list option;
  settings_external_web_access : external_web_access option;
}

let default_search_settings =
  {
    settings_user_location = None;
    settings_search_context_size = None;
    settings_filters = None;
    settings_image_settings = None;
    settings_allowed_callers = None;
    settings_external_web_access = None;
  }

let search_filters_to_json f =
  J.obj
    (skip_none "blocked_domains"
       (Option.map string_list_json f.filters_blocked_domains)
       (skip_none "allowed_domains"
          (Option.map string_list_json f.filters_allowed_domains)
          []))

let search_image_settings_to_json s =
  J.obj
    (skip_none "caption" (Option.map J.bool s.image_caption)
       (skip_none "max_results" (Option.map u64_json s.image_max_results) []))

let search_settings_to_json s =
  let fields = [] in
  let fields =
    skip_none "user_location"
      (Option.map approximate_location_to_json s.settings_user_location)
      fields
  in
  let fields =
    skip_none "search_context_size"
      (Option.map
         (fun v -> J.str (search_context_size_to_string v))
         s.settings_search_context_size)
      fields
  in
  let fields =
    skip_none "filters" (Option.map search_filters_to_json s.settings_filters)
      fields
  in
  let fields =
    skip_none "image_settings"
      (Option.map search_image_settings_to_json s.settings_image_settings)
      fields
  in
  let fields =
    skip_none "allowed_callers"
      (Option.map
         (list_json (fun v -> J.str (allowed_caller_to_string v)))
         s.settings_allowed_callers)
      fields
  in
  let fields =
    skip_none "external_web_access"
      (Option.map external_web_access_to_json s.settings_external_web_access)
      fields
  in
  J.obj fields

type search_request = {
  request_id : string;
  request_model : string;
  request_reasoning : J.t option;
  request_input : search_input option;
  request_commands : search_commands option;
  request_settings : search_settings option;
  request_max_output_tokens : string option;
}

let search_request_to_json r =
  let fields = [ ("id", J.str r.request_id); ("model", J.str r.request_model) ] in
  let fields = skip_none "reasoning" r.request_reasoning fields in
  let fields =
    skip_none "input" (Option.map search_input_to_json r.request_input) fields
  in
  let fields =
    skip_none "commands"
      (Option.map search_commands_to_json r.request_commands)
      fields
  in
  let fields =
    skip_none "settings"
      (Option.map search_settings_to_json r.request_settings)
      fields
  in
  let fields =
    skip_none "max_output_tokens"
      (Option.map u64_json r.request_max_output_tokens)
      fields
  in
  J.obj fields

(* ---------- search.rs decode (Deserialize arms) ---------- *)

let decode_list name decode fields =
  match opt_field name fields with
  | None | Some J.Null -> Ok None
  | Some (J.Arr items) ->
      let rec go acc = function
        | [] -> Ok (Some (List.rev acc))
        | item :: rest -> (
            match decode item with
            | Ok v -> go (v :: acc) rest
            | Error e -> Error e)
      in
      go [] items
  | Some _ -> Error name

let search_query_of_json json =
  match fields_of json with
  | Some fields
    when not (has_duplicate [ "q"; "recency"; "domains" ] fields) ->
      let* q = req_string "q" fields in
      let* recency = opt_u64 "recency" fields in
      let* domains = opt_string_list "domains" fields in
      Ok { query_q = q; query_recency = recency; query_domains = domains }
  | _ -> Error "search_query"

let open_operation_of_json json =
  match fields_of json with
  | Some fields when not (has_duplicate [ "ref_id"; "lineno" ] fields) ->
      let* ref_id = req_string "ref_id" fields in
      let* lineno = opt_u64 "lineno" fields in
      Ok { open_ref_id = ref_id; open_lineno = lineno }
  | _ -> Error "open"

let click_operation_of_json json =
  match fields_of json with
  | Some fields when not (has_duplicate [ "ref_id"; "id" ] fields) ->
      let* ref_id = req_string "ref_id" fields in
      let* id =
        match opt_field "id" fields with
        | Some (J.Num n) when is_u64_text n -> Ok n
        | _ -> Error "id"
      in
      Ok { click_ref_id = ref_id; click_id = id }
  | _ -> Error "click"

let find_operation_of_json json =
  match fields_of json with
  | Some fields when not (has_duplicate [ "ref_id"; "pattern" ] fields) ->
      let* ref_id = req_string "ref_id" fields in
      let* pattern = req_string "pattern" fields in
      Ok { find_ref_id = ref_id; find_pattern = pattern }
  | _ -> Error "find"

let screenshot_operation_of_json json =
  match fields_of json with
  | Some fields when not (has_duplicate [ "ref_id"; "pageno" ] fields) ->
      let* ref_id = req_string "ref_id" fields in
      let* pageno =
        match opt_field "pageno" fields with
        | Some (J.Num n) when is_u64_text n -> Ok n
        | _ -> Error "pageno"
      in
      Ok { screenshot_ref_id = ref_id; screenshot_pageno = pageno }
  | _ -> Error "screenshot"

let finance_operation_of_json json =
  match fields_of json with
  | Some fields
    when not (has_duplicate [ "ticker"; "type"; "market" ] fields) ->
      let* ticker = req_string "ticker" fields in
      let* ty =
        match opt_field "type" fields with
        | Some (J.Str v) -> (
            match finance_asset_type_of_string v with
            | Some t -> Ok t
            | None -> Error "type")
        | _ -> Error "type"
      in
      let* market = opt_string "market" fields in
      Ok { finance_ticker = ticker; finance_type = ty; finance_market = market }
  | _ -> Error "finance"

let weather_operation_of_json json =
  match fields_of json with
  | Some fields
    when not (has_duplicate [ "location"; "start"; "duration" ] fields) ->
      let* location = req_string "location" fields in
      let* start = opt_string "start" fields in
      let* duration = opt_u64 "duration" fields in
      Ok
        {
          weather_location = location;
          weather_start = start;
          weather_duration = duration;
        }
  | _ -> Error "weather"

let sports_operation_of_json json =
  match fields_of json with
  | Some fields
    when not
           (has_duplicate
              [
                "tool"; "fn"; "league"; "team"; "opponent"; "date_from";
                "date_to"; "num_games"; "locale";
              ]
              fields) ->
      let* tool =
        match opt_field "tool" fields with
        | None | Some J.Null -> Ok None
        | Some (J.Str "sports") -> Ok (Some Sports_tool)
        | Some _ -> Error "tool"
      in
      let* fn =
        match opt_field "fn" fields with
        | Some (J.Str "schedule") -> Ok Schedule
        | Some (J.Str "standings") -> Ok Standings
        | _ -> Error "fn"
      in
      let* league =
        match opt_field "league" fields with
        | Some (J.Str v) -> (
            match sports_league_of_string v with
            | Some l -> Ok l
            | None -> Error "league")
        | _ -> Error "league"
      in
      let* team = opt_string "team" fields in
      let* opponent = opt_string "opponent" fields in
      let* date_from = opt_string "date_from" fields in
      let* date_to = opt_string "date_to" fields in
      let* num_games = opt_u64 "num_games" fields in
      let* locale = opt_string "locale" fields in
      Ok
        {
          sports_tool = tool;
          sports_fn = fn;
          sports_league = league;
          sports_team = team;
          sports_opponent = opponent;
          sports_date_from = date_from;
          sports_date_to = date_to;
          sports_num_games = num_games;
          sports_locale = locale;
        }
  | _ -> Error "sports"

let time_operation_of_json json =
  match fields_of json with
  | Some fields when not (has_duplicate [ "utc_offset" ] fields) ->
      let* utc_offset = req_string "utc_offset" fields in
      Ok { time_utc_offset = utc_offset }
  | _ -> Error "time"

let search_commands_of_json json =
  match fields_of json with
  | Some fields
    when not
           (has_duplicate
              [
                "search_query"; "literature_search_query"; "image_query";
                "open"; "click"; "find"; "screenshot"; "finance"; "weather";
                "sports"; "time"; "response_length";
              ]
              fields) ->
      let* search_query = decode_list "search_query" search_query_of_json fields in
      let* literature =
        decode_list "literature_search_query" search_query_of_json fields
      in
      let* image_query = decode_list "image_query" search_query_of_json fields in
      let* open_ = decode_list "open" open_operation_of_json fields in
      let* click = decode_list "click" click_operation_of_json fields in
      let* find = decode_list "find" find_operation_of_json fields in
      let* screenshot =
        decode_list "screenshot" screenshot_operation_of_json fields
      in
      let* finance = decode_list "finance" finance_operation_of_json fields in
      let* weather = decode_list "weather" weather_operation_of_json fields in
      let* sports = decode_list "sports" sports_operation_of_json fields in
      let* time = decode_list "time" time_operation_of_json fields in
      let* response_length =
        match opt_field "response_length" fields with
        | None | Some J.Null -> Ok None
        | Some (J.Str "short") -> Ok (Some Short)
        | Some (J.Str "medium") -> Ok (Some Medium_length)
        | Some (J.Str "long") -> Ok (Some Long)
        | Some _ -> Error "response_length"
      in
      Ok
        {
          cmd_search_query = search_query;
          cmd_literature_search_query = literature;
          cmd_image_query = image_query;
          cmd_open = open_;
          cmd_click = click;
          cmd_find = find;
          cmd_screenshot = screenshot;
          cmd_finance = finance;
          cmd_weather = weather;
          cmd_sports = sports;
          cmd_time = time;
          cmd_response_length = response_length;
        }
  | _ -> Error "commands"

let approximate_location_of_json json =
  match fields_of json with
  | Some fields
    when not
           (has_duplicate
              [ "type"; "country"; "region"; "city"; "timezone" ]
              fields) ->
      let* () =
        match opt_field "type" fields with
        | Some (J.Str "approximate") -> Ok ()
        | _ -> Error "type"
      in
      let* country = opt_string "country" fields in
      let* region = opt_string "region" fields in
      let* city = opt_string "city" fields in
      let* timezone = opt_string "timezone" fields in
      Ok
        {
          location_type = Approximate;
          location_country = country;
          location_region = region;
          location_city = city;
          location_timezone = timezone;
        }
  | _ -> Error "user_location"

let external_web_access_of_json = function
  | J.Bool b -> Ok (Access_boolean b)
  | J.Str "cached" -> Ok (Access_mode Cached)
  | J.Str "indexed" -> Ok (Access_mode Indexed)
  | J.Str "live" -> Ok (Access_mode Live)
  | _ -> Error "external_web_access"

let search_settings_of_json json =
  match fields_of json with
  | Some fields
    when not
           (has_duplicate
              [
                "user_location"; "search_context_size"; "filters";
                "image_settings"; "allowed_callers"; "external_web_access";
              ]
              fields) ->
      let* user_location =
        match opt_field "user_location" fields with
        | None | Some J.Null -> Ok None
        | Some v ->
            Result.map Option.some (approximate_location_of_json v)
      in
      let* context_size =
        match opt_field "search_context_size" fields with
        | None | Some J.Null -> Ok None
        | Some (J.Str "low") -> Ok (Some Low_context)
        | Some (J.Str "medium") -> Ok (Some Medium_context)
        | Some (J.Str "high") -> Ok (Some High_context)
        | Some _ -> Error "search_context_size"
      in
      let* filters =
        match opt_field "filters" fields with
        | None | Some J.Null -> Ok None
        | Some v -> (
            match fields_of v with
            | Some ff
              when not
                     (has_duplicate [ "allowed_domains"; "blocked_domains" ] ff)
              ->
                let* allowed = opt_string_list "allowed_domains" ff in
                let* blocked = opt_string_list "blocked_domains" ff in
                Ok
                  (Some
                     {
                       filters_allowed_domains = allowed;
                       filters_blocked_domains = blocked;
                     })
            | _ -> Error "filters")
      in
      let* image_settings =
        match opt_field "image_settings" fields with
        | None | Some J.Null -> Ok None
        | Some v -> (
            match fields_of v with
            | Some ff
              when not (has_duplicate [ "max_results"; "caption" ] ff) ->
                let* max_results = opt_u64 "max_results" ff in
                let* caption = opt_bool "caption" ff in
                Ok
                  (Some
                     {
                       image_max_results = max_results;
                       image_caption = caption;
                     })
            | _ -> Error "image_settings")
      in
      let* allowed_callers =
        decode_list "allowed_callers"
          (function
            | J.Str "direct" -> Ok Direct
            | J.Str "shell" -> Ok Shell
            | J.Str "code_interpreter" -> Ok Code_interpreter
            | _ -> Error "allowed_callers")
          fields
      in
      let* external_web_access =
        match opt_field "external_web_access" fields with
        | None | Some J.Null -> Ok None
        | Some v -> Result.map Option.some (external_web_access_of_json v)
      in
      Ok
        {
          settings_user_location = user_location;
          settings_search_context_size = context_size;
          settings_filters = filters;
          settings_image_settings = image_settings;
          settings_allowed_callers = allowed_callers;
          settings_external_web_access = external_web_access;
        }
  | _ -> Error "settings"

type search_response = {
  response_encrypted_output : string option;
  response_output : string;
  response_results : J.t list option;
}

(* encrypted_output Option (missing is None), output required,
   results #[serde(default)] opaque values preserved verbatim,
   unknown fields ignored, duplicate known fields fail. *)
let search_response_of_json json =
  match fields_of json with
  | Some fields
    when not
           (has_duplicate [ "encrypted_output"; "output"; "results" ] fields) ->
      let* encrypted_output = opt_string "encrypted_output" fields in
      let* output = req_string "output" fields in
      let* results =
        match opt_field "results" fields with
        | None | Some J.Null -> Ok None
        | Some (J.Arr items) -> Ok (Some items)
        | Some _ -> Error "results"
      in
      Ok
        {
          response_encrypted_output = encrypted_output;
          response_output = output;
          response_results = results;
        }
  | _ -> Error "search response"

(* ---------- endpoint/search.rs ---------- *)

let search_endpoint = "alpha/search"

type search_client = { search_session : endpoint_session }

let search_client_new session = { search_session = session }

let search_with_telemetry client request =
  { search_session = { client.search_session with request_telemetry = request } }

let search_with_encoder client ~encode ~extra_headers =
  match encode () with
  | Error e ->
      Error (Err.Stream (Printf.sprintf "failed to encode search request: %s" e))
  | Ok body -> (
      match
        client.search_session.execute ~meth:"POST" ~path:search_endpoint
          ~extra_headers ~body:(Some body)
      with
      | Error e -> Error e
      | Ok resp_body -> (
          match J.of_string resp_body with
          | Error e ->
              Error
                (Err.Stream
                   (Printf.sprintf "failed to decode search response: %s" e))
          | Ok json -> (
              match search_response_of_json json with
              | Ok resp -> Ok resp
              | Error e ->
                  Error
                    (Err.Stream
                       (Printf.sprintf "failed to decode search response: %s" e)))))

let search client request ~extra_headers =
  search_with_encoder client
    ~encode:(fun () -> Ok (search_request_to_json request))
    ~extra_headers

(* ---------- safety_buffering.rs ---------- *)

let x_codex_safety_buffering_enabled_header =
  "x-codex-safety-buffering-enabled"

let x_codex_safety_buffering_faster_model_header =
  "x-codex-safety-buffering-faster-model"

type safety_buffering_treatment = { faster_model : string option }

(* HeaderValue::to_str visibility: tab or 32..=126. *)
let header_value_to_str value =
  if
    String.for_all
      (fun c ->
        let code = Char.code c in
        code = 9 || (code >= 32 && code <= 126))
      value
  then Some value
  else None

let treatment_from_headers headers =
  let has name =
    List.exists (fun (k, _) -> String.lowercase_ascii k = name) headers
  in
  if
    (not (has x_codex_safety_buffering_enabled_header))
    && not (has x_codex_safety_buffering_faster_model_header)
  then None
  else
    let faster_model =
      match
        List.find_opt
          (fun (k, _) ->
            String.lowercase_ascii k
            = x_codex_safety_buffering_faster_model_header)
          headers
      with
      | Some (_, value) -> header_value_to_str value
      | None -> None
    in
    Some { faster_model }

(* ---------- lib.rs re-export surface (this cluster) ---------- *)

let api_lib_search_reexports =
  [
    "SearchClient"; "AllowedCaller"; "ApproximateLocation"; "ClickOperation";
    "ExternalWebAccess"; "ExternalWebAccessMode"; "FinanceAssetType";
    "FinanceOperation"; "FindOperation"; "LocationType"; "OpenOperation";
    "SEARCH_MCP_CONNECTOR_ID"; "SEARCH_MCP_CONTEXT_KEY"; "ScreenshotOperation";
    "SearchCommands"; "SearchContextSize"; "SearchFilters";
    "SearchImageSettings"; "SearchInput"; "SearchMcpSettings"; "SearchQuery";
    "SearchRequest"; "SearchResponse"; "SearchResponseLength";
    "SearchSettings"; "SportsFunction"; "SportsLeague"; "SportsOperation";
    "SportsToolName"; "TimeOperation"; "WeatherOperation";
    "search_mcp_resource_action"; "MemoriesClient"; "MemorySummarizeInput";
    "MemorySummarizeOutput"; "RawMemory"; "RawMemoryMetadata";
  ]

let production_agrees () =
  E.search_endpoint = search_endpoint
  && E.memories_path = memories_path
  && E.search_mcp_connector_id = search_mcp_connector_id
  && E.search_mcp_context_key = search_mcp_context_key
  && E.x_codex_safety_buffering_enabled_header
     = x_codex_safety_buffering_enabled_header
  && E.x_codex_safety_buffering_faster_model_header
     = x_codex_safety_buffering_faster_model_header
  && E.search_mcp_resource_action
       "connector_openai_search_service/target/read"
     = Some "read"
  && (match
        E.safety_buffering_treatment_from_headers
          [ ("x-codex-safety-buffering-faster-model", "fast model") ]
      with
     | Some t -> t.faster_model = Some "fast model"
     | None -> false)
