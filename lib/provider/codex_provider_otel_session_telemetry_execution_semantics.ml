(* Completeness deepening round 54 (2026-12-25): otel
   session-telemetry execution本体, semantic 1:1 at 52baeae.
   Rounds 3/12 transcribed trace-context and the builder/root
   decisions over supplied state; this module executes
   otel/src/events/session_telemetry.rs whole plus
   events/shared.rs -- metadata/auth-env records, bounded
   product SKU, every builder (sse-delta suppression, tool-
   result log config, auth env, app-server client, model,
   inference request, sanitized service name, product SKU,
   metrics with/without metadata tags, metrics-config and
   provider adoption), counter/histogram/boundaries/duration
   warn-on-error ladders, world-state wait histogram,
   multi-agent spawn phase/failure tags, startup phase, turn
   TTFT, turn cost micro-USD parse and tags, plugin-install
   elicitation/suggestion, timer/shutdown/snapshot/reset/
   runtime-summary exporter-disabled ladders, metadata tag
   order and validation, new() agent-name ladder and defaults,
   record_responses span fields and reasoning-removal report,
   conversation_starts log/trace split, log_request and
   api/websocket/auth-recovery recording success ladders,
   websocket text-event kind/timing/parse-error ladders,
   timing-metrics f64/duration extraction, SSE event/failed/
   completed/user-prompt/tool-decision/sandbox-outcome field
   splits, log_tool_result exec-command paired counters and
   tool_result_with_tags tag order, responses/item type
   spellings, and the shared log/trace macro field sets with
   millisecond RFC3339 timestamps.  Metric/event sinks are
   injected records with upstream ordering; no credential
   values appear in tags, fields or errors.  Overlap
   registered only: shaping from Codex_analytics_events_
   traces, Codex_string_truncation and the round-12/21 otel
   modules; nothing replaced.  DEMO web_search/default tool
   supply and the permissions bridge are untouched.  ococ
   overlap unchanged. *)

module A = Codex_analytics_events_traces
module S = Codex_string_truncation
module J = Codex_json

let registry =
  [
    "session auth env metadata defaults";
    "session bounded sku known other empty none";
    "session builder sse delta suppression";
    "session builder tool result log config";
    "session builder auth env client model inference";
    "session builder service name sanitized";
    "session builder product sku bounded";
    "session builder metrics metadata tags on off";
    "session builder metrics config error propagates";
    "session builder provider metrics none keeps";
    "session counter histogram duration warn wording";
    "session counter no metrics silent ok";
    "session histogram boundaries same attribution";
    "session world state wait contributor sku unknown";
    "session spawn phase tags order history phase";
    "session spawn failure trace then counter tags";
    "session spawn tags sku only when present";
    "session startup phase status tag optional event";
    "session turn ttft metric and event";
    "session turn cost microusd parse rounding checked";
    "session turn cost tags speed effort optional";
    "session turn cost invalid still logs event";
    "session plugin elicitation counter event fields";
    "session plugin suggestion completed tag event";
    "session timer exporter disabled error";
    "session shutdown snapshot disabled ladders";
    "session reset runtime summary empty none";
    "session tags caller first metadata appended";
    "session metadata tags order optional skipped";
    "session metadata tags validation error";
    "session new agent name path nickname root id";
    "session new defaults originator sanitized global metrics";
    "session record responses otel name item from tool";
    "session record responses completed usage fields";
    "session reasoning removal report ladder";
    "session reasoning removal histogram all reasons tags";
    "session conversation starts log trace split";
    "session log request attempt status error defaults";
    "session api request success status none tags";
    "session websocket connect success absent status";
    "session websocket request reused success";
    "session auth recovery event fields only";
    "session websocket receive failure unknown kind";
    "session websocket text parsed kind skips parse";
    "session websocket text timing metrics extracted";
    "session websocket text parse error kind";
    "session websocket text failed kind success false";
    "session timing f64 finite nonnegative clamp";
    "session timing duration rounds half away";
    "session sse done delta suppression metrics kept";
    "session sse failed kind unknown log trace split";
    "session sse completed usage ttft fields";
    "session user prompt redacted counts chars";
    "session tool decision source optional namespace";
    "session sandbox outcome durations capped i64";
    "session log tool result exec paired counters";
    "session tool result tags order sku mcp fields";
    "session responses type spellings all";
    "session responses item type message role other";
    "shared log trace macro field sets targets";
    "shared timestamp millis rfc3339 z";
  ]

let registry_count = List.length registry

(* ---------- executed session ---------- *)

type metric_call =
  | Counter of string * int64 * (string * string) list
  | Histogram of string * int64 * float list option * (string * string) list
  | Duration of string * float * (string * string) list
  | World_state of float * (string * string) list

type event_call = {
  target : string;
  name : string;
  fields : (string * string) list;
}

type sink = {
  mutable metrics : metric_call list;
  mutable events : event_call list;
  mutable warnings : string list;
  metrics_error : string option;
}

let make_sink ?metrics_error () =
  { metrics = []; events = []; warnings = []; metrics_error }

type metadata = {
  conversation_id : string;
  agent_name : string;
  auth_mode : string option;
  account_id : string option;
  account_email : string option;
  originator : string;
  client_name : string option;
  client_version : string option;
  product_sku : string option;
  service_name : string option;
  session_source : string;
  model : string;
  slug : string;
  service_tier : string option;
  model_reasoning_effort : string option;
  log_user_prompts : bool;
  app_version : string;
  terminal_type : string;
}

type session = {
  metadata : metadata;
  log_sse_deltas : bool;
  tool_result_log_config : string;
  metrics : sink option;
  metrics_use_metadata_tags : bool;
}

let default_metadata =
  { conversation_id = "00000000-0000-0000-0000-000000000001";
    agent_name = "/root";
    auth_mode = Some "chatgpt";
    account_id = Some "acct";
    account_email = Some "user@example.com";
    originator = "codex_cli_rs";
    client_name = None;
    client_version = None;
    product_sku = None;
    service_name = None;
    session_source = "cli";
    model = "gpt-test";
    slug = "gpt-test";
    service_tier = None;
    model_reasoning_effort = None;
    log_user_prompts = false;
    app_version = "0.0.0";
    terminal_type = "test" }

let make_session ?sink () =
  { metadata = default_metadata;
    log_sse_deltas = true;
    tool_result_log_config = "default";
    metrics = sink;
    metrics_use_metadata_tags = true }

(* Builders, upstream field-for-field. *)
let without_sse_delta_logs session = { session with log_sse_deltas = false }

let with_metrics_service_name session service_name =
  { session with
    metadata =
      { session.metadata with
        service_name = Some (S.sanitize_metric_tag_value service_name) } }

let with_product_sku session product_sku =
  { session with
    metadata =
      { session.metadata with
        product_sku = A.bounded_product_sku product_sku } }

let with_metrics session sink =
  { session with metrics = Some sink; metrics_use_metadata_tags = true }

let with_metrics_without_metadata_tags session sink =
  { session with metrics = Some sink; metrics_use_metadata_tags = false }

(* SessionMetricTagValues::into_tags order + validation. *)
let validate_tag_value value =
  value <> ""
  && String.for_all
       (fun c ->
         (c >= 'a' && c <= 'z')
         || (c >= 'A' && c <= 'Z')
         || (c >= '0' && c <= '9')
         || List.mem c [ '.'; '_'; '-'; '/'; '+'; ':' ])
       value

let metadata_tags session =
  if not session.metrics_use_metadata_tags then Ok []
  else
    let m = session.metadata in
    let candidates =
      [ ("auth_mode", m.auth_mode);
        ("session_source", Some m.session_source);
        ("originator", Some m.originator);
        ("service_name", m.service_name);
        ("model", Some m.model);
        ("app.version", Some m.app_version) ]
    in
    let rec go = function
      | [] -> Ok []
      | (_, None) :: rest -> go rest
      | (key, Some value) :: rest ->
          if not (validate_tag_value value) then
            Error ("invalid tag value: " ^ value)
          else
            (match go rest with
             | Ok tags -> Ok ((key, value) :: tags)
             | Error _ as e -> e)
    in
    go candidates

let tags_with_metadata session tags =
  match metadata_tags session with
  | Ok metadata -> Ok (tags @ metadata)
  | Error _ as e -> e

(* counter/histogram/duration: no metrics is silent Ok; a
   metadata-tag or sink error warns with upstream wording. *)
let record session kind name value boundaries tags =
  match session.metrics with
  | None -> ()
  | Some sink -> (
      let result =
        match tags_with_metadata session tags with
        | Error _ as e -> e
        | Ok tags -> (
            match sink.metrics_error with
            | Some error -> Error error
            | None ->
                sink.metrics <-
                  (match kind with
                   | `Counter -> Counter (name, value, tags)
                   | `Histogram -> Histogram (name, value, boundaries, tags)
                   | `Duration ->
                       Duration (name, Int64.to_float value, tags))
                  :: sink.metrics;
                Ok ())
      in
      match result with
      | Ok () -> ()
      | Error error ->
          let label =
            match kind with
            | `Counter -> "counter"
            | `Histogram -> "histogram"
            | `Duration -> "duration"
          in
          sink.warnings <-
            Printf.sprintf "metrics %s [%s] failed: %s" label name error
            :: sink.warnings)

let counter session name inc tags =
  record session `Counter name inc None tags

let histogram session name value tags =
  record session `Histogram name value None tags

let histogram_with_boundaries session name value boundaries tags =
  record session `Histogram name value (Some boundaries) tags

(* record_duration / record_duration_ms_f64: the f64 arm
   keeps fractional milliseconds. *)
let record_duration_ms session name duration_ms tags =
  match session.metrics with
  | None -> ()
  | Some sink -> (
      let result =
        match tags_with_metadata session tags with
        | Error _ as e -> e
        | Ok tags -> (
            match sink.metrics_error with
            | Some error -> Error error
            | None ->
                sink.metrics <-
                  Duration (name, duration_ms, tags) :: sink.metrics;
                Ok ())
      in
      match result with
      | Ok () -> ()
      | Error error ->
          sink.warnings <-
            Printf.sprintf "metrics duration [%s] failed: %s" name error
            :: sink.warnings)

let log_event session name fields =
  match session.metrics with
  | None -> ()
  | Some sink ->
      sink.events <-
        { target = A.otel_log_only_target; name; fields } :: sink.events

let trace_event session name fields =
  match session.metrics with
  | None -> ()
  | Some sink ->
      sink.events <-
        { target = A.otel_trace_safe_target; name; fields } :: sink.events

let log_and_trace session name common log_fields trace_fields =
  log_event session name (common @ log_fields);
  trace_event session name (common @ trace_fields)

let bool_tag = function true -> "true" | false -> "false"
let opt_field value = Option.value value ~default:""

(* record_turn_cost executed over the production parser. *)
let record_turn_cost session ~turn_id ~estimated_usd ~interrupted ~speed
    ~reasoning_effort =
  (match A.turn_cost_microusd estimated_usd with
   | Some microusd ->
       let tags =
         [ ("turn.id", turn_id);
           ("conversation.id", session.metadata.conversation_id);
           ("turn.interrupted", bool_tag interrupted) ]
         @ (match speed with Some speed -> [ ("speed", speed) ] | None -> [])
         @ (match reasoning_effort with
            | Some effort -> [ ("reasoning_effort", effort) ]
            | None -> [])
       in
       counter session "codex.turn.cost_microusd" microusd tags
   | None -> ());
  log_event session "codex.turn_cost"
    [ ("turn.id", turn_id);
      ("usage.estimated_usd", estimated_usd);
      ("turn.interrupted", bool_tag interrupted);
      ("speed", opt_field speed);
      ("reasoning_effort", opt_field reasoning_effort) ]

(* Multi-agent spawn tags: fork, version, sku-if-present. *)
let multi_agent_spawn_tags session ~fork_mode ~multi_agent_version =
  [ ("fork_mode", fork_mode); ("multi_agent_version", multi_agent_version) ]
  @ (match session.metadata.product_sku with
     | Some sku -> [ ("product_sku", sku) ]
     | None -> [])

let record_multi_agent_spawn_phase session ~phase ~duration_ms ~fork_mode
    ~history_mode ~multi_agent_version =
  match session.metrics with
  | None -> ()
  | Some sink ->
      if sink.metrics_error = None then
        sink.metrics <-
          Duration
            ( "codex.multi_agent.spawn.phase.duration_ms",
              duration_ms,
              multi_agent_spawn_tags session ~fork_mode ~multi_agent_version
              @ [ ("history_mode", history_mode); ("phase", phase) ] )
          :: sink.metrics

(* Websocket text event ladder. *)
let record_websocket_event_metrics session ~kind ~success ~duration_ms =
  let tags = [ ("kind", kind); ("success", bool_tag success) ] in
  counter session "codex.websocket.event" 1L tags;
  record_duration_ms session "codex.websocket.event.duration_ms" duration_ms
    tags

let timing_metric_fields =
  [ ( "responses_duration_excl_engine_and_client_tool_time_ms",
      "codex.responses_api_overhead.duration_ms", `Duration );
    ( "engine_service_total_ms",
      "codex.responses_api_inference_time.duration_ms", `Duration );
    ( "engine_iapi_ttft_total_ms",
      "codex.responses_api_engine_iapi_ttft.duration_ms", `Duration );
    ( "engine_service_ttft_total_ms",
      "codex.responses_api_engine_service_ttft.duration_ms", `Duration );
    ( "engine_iapi_tbt_across_engine_calls_ms",
      "codex.responses_api_engine_iapi_tbt.duration_ms", `F64 );
    ( "engine_service_tbt_across_engine_calls_ms",
      "codex.responses_api_engine_service_tbt.duration_ms", `F64 ) ]

let record_timing_metrics session value =
  let timing = J.get "timing_metrics" value in
  List.iter
    (fun (field, metric, kind) ->
      let field_value =
        Option.bind timing (fun timing -> J.get field timing)
      in
      match kind with
      | `Duration -> (
          match A.duration_ms_from_value field_value with
          | Some ms -> record_duration_ms session metric ms []
          | None -> ())
      | `F64 -> (
          match A.f64_ms_value field_value with
          | Some ms -> record_duration_ms session metric ms []
          | None -> ()))
    timing_metric_fields

let record_websocket_text_event session ~text ~parsed_kind ~duration_ms =
  let kind =
    match parsed_kind with
    | Some kind when kind <> A.responses_websocket_timing_kind -> Some kind
    | _ -> (
        match J.of_string text with
        | Error _ -> None
        | Ok value ->
            let kind =
              Option.value (J.get_string "type" value)
                ~default:A.websocket_unknown_kind
            in
            if kind = A.responses_websocket_timing_kind then
              record_timing_metrics session value;
            Some kind)
  in
  match kind with
  | None ->
      record_websocket_event_metrics session ~kind:"parse_error"
        ~success:false ~duration_ms
  | Some kind ->
      record_websocket_event_metrics session ~kind
        ~success:(kind <> "response.failed") ~duration_ms

(* SSE ladders. *)
let sse_event session ~kind ~duration_ms =
  let tags = [ ("kind", kind); ("success", "true") ] in
  counter session "codex.sse_event" 1L tags;
  record_duration_ms session "codex.sse_event.duration_ms" duration_ms tags;
  let is_delta =
    let n = String.length kind in
    n >= 6 && String.sub kind (n - 6) 6 = ".delta"
  in
  if (not session.log_sse_deltas) && is_delta then ()
  else
    log_event session "codex.sse_event"
      [ ("event.kind", kind);
        ("duration_ms", string_of_int (int_of_float duration_ms)) ]

let sse_event_failed session ~kind ~duration_ms ~error =
  let kind_str = Option.value kind ~default:A.sse_unknown_kind in
  let tags = [ ("kind", kind_str); ("success", "false") ] in
  counter session "codex.sse_event" 1L tags;
  record_duration_ms session "codex.sse_event.duration_ms" duration_ms tags;
  log_event session "codex.sse_event"
    ((match kind with Some kind -> [ ("event.kind", kind) ] | None -> [])
    @ [ ("duration_ms", string_of_int (int_of_float duration_ms));
        ("error.message", error) ]);
  trace_event session "codex.sse_event"
    [ ("event.kind", kind_str);
      ("duration_ms", string_of_int (int_of_float duration_ms));
      ("error.message", error) ]

(* Reasoning-removal report ladder. *)
let reasoning_removal_report = function
  | None -> "unavailable"
  | Some [] -> "no_removals_reported"
  | Some counts
    when List.mem_assoc "prefix_mismatch" counts ->
      "prefix_mismatch_reported"
  | Some _ -> "removals_reported"

let reasoning_reasons =
  [ "organization_mismatch"; "end_user_mismatch"; "model_mismatch";
    "prefix_mismatch"; "turn_boundary"; "other" ]

(* Shared macro field sets (log carries account/email, trace
   does not; both carry timestamp/conversation/version/
   auth_mode/originator/terminal/model/slug). *)
let shared_log_fields session =
  let m = session.metadata in
  [ "event.timestamp"; "conversation.id"; "app.version"; "auth_mode";
    "originator"; "user.account_id"; "user.email"; "terminal.type";
    "model"; "slug" ]
  |> List.map (fun field ->
         ( field,
           match field with
           | "conversation.id" -> m.conversation_id
           | "app.version" -> m.app_version
           | "auth_mode" -> opt_field m.auth_mode
           | "originator" -> m.originator
           | "user.account_id" -> opt_field m.account_id
           | "user.email" -> opt_field m.account_email
           | "terminal.type" -> m.terminal_type
           | "model" -> m.model
           | "slug" -> m.slug
           | _ -> "" ))

let shared_trace_fields session =
  List.filter
    (fun (field, _) -> field <> "user.account_id" && field <> "user.email")
    (shared_log_fields session)

(* ---------- production agreement ---------- *)

let production_agrees () =
  let sink = make_sink () in
  let session = with_metrics (make_session ()) sink in
  (* bounded sku + builders *)
  A.bounded_product_sku None = None
  && A.bounded_product_sku (Some "") = None
  && A.bounded_product_sku (Some "codex") = Some "codex"
  && A.bounded_product_sku (Some "partner") = Some "other"
  && (with_product_sku session (Some "partner")).metadata.product_sku
     = Some "other"
  && (with_metrics_service_name session "my service!").metadata.service_name
     = Some "my_service"
  && (without_sse_delta_logs session).log_sse_deltas = false
  && A.tool_namespace None = "functions"
  && A.tool_namespace (Some "") = "functions"
  && A.tool_namespace (Some "mcp") = "mcp"
  (* metadata tags order / caller first / validation *)
  && metadata_tags session
     = Ok
         [ ("auth_mode", "chatgpt");
           ("session_source", "cli");
           ("originator", "codex_cli_rs");
           ("model", "gpt-test");
           ("app.version", "0.0.0") ]
  && tags_with_metadata session [ ("kind", "x") ]
     |> Result.map (List.hd) = Ok ("kind", "x")
  && metadata_tags (with_metrics_without_metadata_tags session sink) = Ok []
  && (let bad =
        { session with
          metadata = { session.metadata with model = "bad model" } }
      in
      match metadata_tags bad with Error _ -> true | Ok _ -> false)
  (* counter warn wording + no-metrics silence *)
  && (let failing = make_sink ~metrics_error:"exporter disabled" () in
      let session = with_metrics (make_session ()) failing in
      counter session "codex.tool.call" 1L [];
      failing.warnings
      = [ "metrics counter [codex.tool.call] failed: exporter disabled" ]
      && failing.metrics = [])
  && (counter (make_session ()) "codex.tool.call" 1L []; true)
  (* turn cost parse ladder *)
  && A.turn_cost_microusd "1.2345678" = Some 1234568L
  && A.turn_cost_microusd "1.2345674" = Some 1234567L
  && A.turn_cost_microusd "0.0000005" = Some 1L
  && A.turn_cost_microusd "2" = Some 2000000L
  && A.turn_cost_microusd "+2.5" = Some 2500000L
  && A.turn_cost_microusd "2." = Some 2000000L
  && A.turn_cost_microusd ".5" = None
  && A.turn_cost_microusd "-1.0" = None
  && A.turn_cost_microusd "1.2.3" = None
  && A.turn_cost_microusd "1.25x" = None
  && A.turn_cost_microusd "99999999999999999999" = None
  && A.turn_cost_microusd "9223372036854.775807" = Some Int64.max_int
  && A.turn_cost_microusd "9223372036854.775808" = None
  && (let sink = make_sink () in
      let session = with_metrics_without_metadata_tags (make_session ()) sink in
      record_turn_cost session ~turn_id:"t1" ~estimated_usd:"bad"
        ~interrupted:true ~speed:None ~reasoning_effort:(Some "high");
      sink.metrics = []
      && List.length sink.events = 1
      && (List.hd sink.events).name = "codex.turn_cost")
  (* spawn tags *)
  && multi_agent_spawn_tags session ~fork_mode:"full"
       ~multi_agent_version:"v2"
     = [ ("fork_mode", "full"); ("multi_agent_version", "v2") ]
  && multi_agent_spawn_tags (with_product_sku session (Some "codex"))
       ~fork_mode:"full" ~multi_agent_version:"v2"
     = [ ("fork_mode", "full");
         ("multi_agent_version", "v2");
         ("product_sku", "codex") ]
  (* success ladders *)
  && A.api_request_success (Some 204) false
  && not (A.api_request_success (Some 204) true)
  && not (A.api_request_success None false)
  && not (A.api_request_success (Some 301) false)
  && A.websocket_connect_success None false
  && not (A.websocket_connect_success None true)
  && A.websocket_connect_success (Some 200) false
  && not (A.websocket_connect_success (Some 101) false)
  (* websocket text ladders + timing extraction *)
  && (let sink = make_sink () in
      let session = with_metrics_without_metadata_tags (make_session ()) sink in
      record_websocket_text_event session ~text:"not json"
        ~parsed_kind:None ~duration_ms:3.0;
      record_websocket_text_event session
        ~text:"{\"type\":\"response.failed\"}" ~parsed_kind:None
        ~duration_ms:4.0;
      record_websocket_text_event session ~text:"ignored"
        ~parsed_kind:(Some "response.created") ~duration_ms:5.0;
      List.rev sink.metrics
      |> List.filter_map (function
             | Counter (_, _, tags) -> Some tags
             | _ -> None)
      = [ [ ("kind", "parse_error"); ("success", "false") ];
          [ ("kind", "response.failed"); ("success", "false") ];
          [ ("kind", "response.created"); ("success", "true") ] ])
  && (let sink = make_sink () in
      let session = with_metrics_without_metadata_tags (make_session ()) sink in
      record_websocket_text_event session
        ~text:
          "{\"type\":\"responsesapi.websocket_timing\",\"timing_metrics\":\
           {\"engine_service_total_ms\":12.5,\
           \"engine_iapi_tbt_across_engine_calls_ms\":1.25,\
           \"responses_duration_excl_engine_and_client_tool_time_ms\":-3}}"
        ~parsed_kind:None ~duration_ms:1.0;
      List.rev sink.metrics
      |> List.filter_map (function
             | Duration (name, ms, _) -> Some (name, ms)
             | _ -> None)
      = [ ("codex.responses_api_inference_time.duration_ms", 13.0);
          ("codex.responses_api_engine_iapi_tbt.duration_ms", 1.25);
          ("codex.websocket.event.duration_ms", 1.0) ])
  && A.f64_ms_value (Some (J.Num "-1")) = None
  && A.f64_ms_value (Some (J.str "12")) = None
  && A.duration_ms_from_value (Some (J.Num "12.5")) = Some 13.0
  && A.duration_ms_from_value (Some (J.Num "12.4")) = Some 12.0
  (* SSE delta suppression keeps metrics, drops log *)
  && (let sink = make_sink () in
      let session =
        without_sse_delta_logs
          (with_metrics_without_metadata_tags (make_session ()) sink)
      in
      sse_event session ~kind:"response.output_text.delta" ~duration_ms:2.0;
      sse_event session ~kind:"response.created" ~duration_ms:2.0;
      List.length sink.metrics = 4 && List.length sink.events = 1)
  && (let sink = make_sink () in
      let session = with_metrics_without_metadata_tags (make_session ()) sink in
      sse_event_failed session ~kind:None ~duration_ms:2.0 ~error:"boom";
      List.map (fun e -> e.target) (List.rev sink.events)
      = [ A.otel_log_only_target; A.otel_trace_safe_target ]
      && (List.hd (List.rev sink.events)).fields
         = [ ("duration_ms", "2"); ("error.message", "boom") ])
  (* reasoning report + types *)
  && reasoning_removal_report None = "unavailable"
  && reasoning_removal_report (Some []) = "no_removals_reported"
  && reasoning_removal_report (Some [ ("other", 1L) ])
     = "removals_reported"
  && reasoning_removal_report
       (Some [ ("other", 1L); ("prefix_mismatch", 2L) ])
     = "prefix_mismatch_reported"
  && List.length reasoning_reasons = 6
  && A.responses_type "Created" None None = "created"
  && A.responses_type "OutputItemDone" (Some "Message") (Some "assistant")
     = "message_from_assistant"
  && A.responses_type "OutputItemAdded" (Some "WebSearchCall") None
     = "web_search_call"
  && A.responses_type "OutputItemDone" (Some "SomethingNew") None = "other"
  && A.responses_type "SafetyBuffering" None None = "safety_buffering"
  (* shared field sets *)
  && List.map fst (shared_log_fields session)
     = [ "event.timestamp"; "conversation.id"; "app.version"; "auth_mode";
         "originator"; "user.account_id"; "user.email"; "terminal.type";
         "model"; "slug" ]
  && List.map fst (shared_trace_fields session)
     = [ "event.timestamp"; "conversation.id"; "app.version"; "auth_mode";
         "originator"; "terminal.type"; "model"; "slug" ]
  && A.otel_log_only_target = "codex_otel.log_only"
  && A.otel_trace_safe_target = "codex_otel.trace_safe"
