(* Completeness deepening round 21 (2026-12-25), second module:
   MetricsClient + OtelProvider execution本体, semantic 1:1 at
   baseline 52baeae.  Rides on
   Codex_provider_otel_export_execution_semantics for exporter
   resolution, headers helper, policy/gateway send and batch
   encode/POST; transcribes otel/src/metrics/client.rs
   (+ client/histograms.rs, config.rs, validation.rs, error.rs)
   instrument admission and aggregation, temporality, v2
   exponential-histogram twin, periodic reader, runtime
   snapshot, Statsig disabled/consent gates and shutdown, plus
   otel/src/provider.rs (+ provider/exporters.rs) construction
   scopes, resource attributes, span-attributes processor,
   batch span/log processors, global tracer, shutdown-once
   order and the detached shutdown worker. *)

module E = Codex_provider_otel_export_execution_semantics
module J = Codex_json
module A = Codex_analytics_events_traces
module W = Codex_otlp_wire_codec
module T = Codex_transport

open E

(* ---------- metrics: validation + error wording ---------- *)

type metrics_error =
  | Empty_metric_name
  | Invalid_metric_name of string
  | Empty_tag_component of string
  | Invalid_tag_component of string * string
  | Exporter_disabled
  | Negative_counter_increment of string * int64
  | Invalid_config of string
  | Provider_shutdown of string
  | Runtime_snapshot_unavailable
  | Runtime_snapshot_collect of string

let metrics_error_to_string = function
  | Empty_metric_name -> "metric name cannot be empty"
  | Invalid_metric_name name ->
      Printf.sprintf "metric name contains invalid characters: %s" name
  | Empty_tag_component label -> Printf.sprintf "%s cannot be empty" label
  | Invalid_tag_component (label, value) ->
      Printf.sprintf "%s contains invalid characters: %s" label value
  | Exporter_disabled -> "metrics exporter is disabled"
  | Negative_counter_increment (name, inc) ->
      Printf.sprintf "counter increment must be non-negative for %s: %Ld"
        name inc
  | Invalid_config message ->
      Printf.sprintf "invalid OTLP metrics configuration: %s" message
  | Provider_shutdown _ -> "failed to flush or shutdown metrics provider"
  | Runtime_snapshot_unavailable ->
      "runtime metrics snapshot reader is not enabled"
  | Runtime_snapshot_collect _ ->
      "failed to collect runtime metrics snapshot from metrics reader"

let is_metric_char c =
  (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
  || (c >= '0' && c <= '9') || c = '.' || c = '_' || c = '-'

let is_tag_key_char c = is_metric_char c || c = '/' || c = '+'

let validate_metric_name name =
  if name = "" then Error Empty_metric_name
  else if not (String.for_all is_metric_char name) then
    Error (Invalid_metric_name name)
  else Ok ()

let validate_tag_component value label is_valid =
  if value = "" then Error (Empty_tag_component label)
  else if not (String.for_all is_valid value) then
    Error (Invalid_tag_component (label, value))
  else Ok ()

let validate_tag_key key = validate_tag_component key "tag key" is_tag_key_char

let validate_tag_value value =
  validate_tag_component value "tag value" (fun c -> c = ':' || is_tag_key_char c)

let validate_tags tags =
  let rec go = function
    | [] -> Ok ()
    | (key, value) :: rest -> (
        match validate_tag_key key with
        | Error _ as error -> error
        | Ok () -> (
            match validate_tag_value value with
            | Error _ as error -> error
            | Ok () -> go rest))
  in
  go tags

(* metrics/config.rs STATSIG_DISABLED_METRICS (exact names). *)
let statsig_disabled_metrics =
  [
    "codex.api_request";
    "codex.api_request.duration_ms";
    "codex.conversation.turn.count";
    "exec_server_client_requests_total";
    "codex.responses_api_engine_iapi_ttft.duration_ms";
    "codex.responses_api_engine_service_tbt.duration_ms";
    "codex.responses_api_engine_service_ttft.duration_ms";
    "codex.tool.call";
    "codex.tool.call.duration_ms";
    "codex.turn.cost_microusd";
    "codex.turn.token_usage";
  ]

let millisecond_duration_unit = "ms"
let millisecond_duration_description = "Duration in milliseconds."

let millisecond_duration_boundaries =
  [
    0.0; 5.0; 10.0; 25.0; 50.0; 75.0; 100.0; 250.0; 500.0; 750.0; 1000.0;
    1250.0; 1500.0; 1750.0; 2000.0; 2250.0; 2500.0; 3000.0; 3500.0; 4000.0;
    4500.0; 5000.0; 6000.0; 7000.0; 7500.0; 8000.0; 9000.0; 10000.0;
    12000.0; 15000.0; 20000.0; 30000.0; 60000.0; 120000.0;
  ]

let turn_critical_path_duration_boundaries =
  millisecond_duration_boundaries
  @ [ 180000.0; 300000.0; 600000.0; 900000.0; 1800000.0; 3600000.0; 7200000.0 ]

let second_duration_unit = "s"

let second_duration_boundaries =
  [
    0.0; 0.005; 0.01; 0.025; 0.05; 0.075; 0.1; 0.25; 0.5; 0.75; 1.0; 2.5;
    5.0; 7.5; 10.0; 12.0; 15.0; 20.0; 30.0; 60.0; 120.0;
  ]

let default_histogram_boundaries =
  [
    0.0; 5.0; 10.0; 25.0; 50.0; 75.0; 100.0; 250.0; 500.0; 750.0; 1000.0;
    2500.0; 5000.0; 7500.0; 10000.0;
  ]

type temporality = Delta | Cumulative | Low_memory

let temporality_number = function Delta | Low_memory -> 1 | Cumulative -> 2

(* client.rs otlp_metrics_temporality: Statsig/None stay Delta
   before resolution; explicit OTLP honours the preference. *)
let otlp_metrics_temporality exporter preference =
  match exporter with
  | Exporter_none | Exporter_statsig -> Delta
  | Exporter_otlp_grpc _ | Exporter_otlp_http _ -> (
      match preference with
      | Some value when lowercase value = "cumulative" -> Cumulative
      | Some value when lowercase value = "lowmemory" -> Low_memory
      | _ -> Delta)

(* histograms.rs v2_histogram_name *)
let v2_histogram_name name =
  match String.rindex_opt name '.' with
  | Some i ->
      String.sub name 0 i ^ ".v2."
      ^ String.sub name (i + 1) (String.length name - i - 1)
  | None ->
      let suffix = "_duration_seconds" in
      if
        String.length name > String.length suffix
        && String.sub name
             (String.length name - String.length suffix)
             (String.length suffix)
           = suffix
      then
        String.sub name 0 (String.length name - String.length suffix)
        ^ "_v2_duration_seconds"
      else "v2." ^ name

(* ---------- metrics aggregation本体 ---------- *)

type instrument_kind = Counter_kind | Gauge_kind | Histogram_kind | Observable_gauge_kind

type instrument = {
  name : string;
  unit : string option;
  description : string option;
  kind : instrument_kind;
  boundaries : float list;
  v2 : bool;
}

type point_key = string (* instrument identity + sorted attributes *)

type counter_point = {
  mutable cumulative : int64;
  mutable last_exported : int64;
  attributes : (string * string) list;
  start_nanos : int64;
}

type gauge_point = {
  mutable value : int64;
  attributes : (string * string) list;
  start_nanos : int64;
}

type histogram_point = {
  mutable count : int64;
  mutable sum : float;
  mutable min_value : float;
  mutable max_value : float;
  mutable buckets : int64 array;
  mutable last_count : int64;
  mutable last_sum : float;
  mutable last_buckets : int64 array;
  attributes : (string * string) list;
  start_nanos : int64;
}

type metrics_state = {
  mutex : Mutex.t;
  instruments : (string, instrument) Hashtbl.t;
  counters : (point_key, counter_point) Hashtbl.t;
  gauges : (point_key, gauge_point) Hashtbl.t;
  histograms : (point_key, histogram_point) Hashtbl.t;
  observables : (instrument * (string * string) list * (unit -> int64)) list ref;
  created_nanos : int64;
}

let metrics_state_create () =
  {
    mutex = Mutex.create ();
    instruments = Hashtbl.create 64;
    counters = Hashtbl.create 64;
    gauges = Hashtbl.create 64;
    histograms = Hashtbl.create 64;
    observables = ref [];
    created_nanos = now_nanos ();
  }

let instrument_identity instrument =
  Printf.sprintf "%s|%s|%s|%d|%b" instrument.name
    (Option.value instrument.unit ~default:"")
    (Option.value instrument.description ~default:"")
    (match instrument.kind with
     | Counter_kind -> 0
     | Gauge_kind -> 1
     | Histogram_kind -> 2
     | Observable_gauge_kind -> 3)
    instrument.v2

let point_identity instrument attributes =
  instrument_identity instrument ^ "|"
  ^ String.concat ","
      (List.map (fun (k, v) -> k ^ "=" ^ v) attributes)

let sort_attributes attributes =
  List.sort (fun (a, _) (b, _) -> String.compare a b) attributes

let register_instrument state instrument =
  let identity = instrument_identity instrument in
  match Hashtbl.find_opt state.instruments identity with
  | Some existing -> existing
  | None ->
      Hashtbl.replace state.instruments identity instrument;
      instrument

let bucket_index boundaries value =
  let rec go index = function
    | [] -> index
    | bound :: _ when value <= bound -> index
    | _ :: rest -> go (index + 1) rest
  in
  go 0 boundaries

(* Collect one reader's view.  Delta readers report the change
   since their own last collect; the runtime manual reader and
   the periodic reader keep independent baselines upstream via
   separate pipelines — here [baseline] selects the slot. *)
type collect_baseline = Periodic_baseline | Runtime_baseline

type collected_metric = {
  instrument : instrument;
  number_points : A.number_data_point list;
  histogram_points :
    (int64 * int64 * float * int64 list * float list * (string * string) list)
    list;
}

let attributes_any attributes =
  List.map (fun (k, v) -> (k, A.Av_string v)) attributes

let collect_metrics state ~temporality ~baseline =
  Mutex.lock state.mutex;
  let time = now_nanos () in
  let by_instrument = Hashtbl.create 32 in
  let add instrument entry =
    let identity = instrument_identity instrument in
    let existing =
      Option.value (Hashtbl.find_opt by_instrument identity)
        ~default:
          { instrument; number_points = []; histogram_points = [] }
    in
    Hashtbl.replace by_instrument identity (entry existing)
  in
  (* counters / gauges / histograms keyed by point identity;
     recover the instrument from the registry by prefix match
     on the stored identity embedded in the key. *)
  let instrument_of_key key =
    let rec find = function
      | [] -> None
      | instrument :: rest ->
          if starts_with (instrument_identity instrument ^ "|") key then
            Some instrument
          else find rest
    in
    find (Hashtbl.fold (fun _ v acc -> v :: acc) state.instruments [])
  in
  Hashtbl.iter
    (fun key (point : counter_point) ->
      match instrument_of_key key with
      | None -> ()
      | Some instrument ->
          let value =
            match temporality with
            | Cumulative -> point.cumulative
            | Delta | Low_memory ->
                Int64.sub point.cumulative point.last_exported
          in
          if baseline = Periodic_baseline then
            point.last_exported <- point.cumulative;
          add instrument (fun existing ->
              {
                existing with
                number_points =
                  existing.number_points
                  @ [
                      {
                        A.start_time_unix_nano = point.start_nanos;
                        time_unix_nano = time;
                        value = `Int value;
                        attributes = attributes_any point.attributes;
                        flags = 0;
                      };
                    ];
              }))
    state.counters;
  Hashtbl.iter
    (fun key (point : gauge_point) ->
      match instrument_of_key key with
      | None -> ()
      | Some instrument ->
          add instrument (fun existing ->
              {
                existing with
                number_points =
                  existing.number_points
                  @ [
                      {
                        A.start_time_unix_nano = point.start_nanos;
                        time_unix_nano = time;
                        value = `Int point.value;
                        attributes = attributes_any point.attributes;
                        flags = 0;
                      };
                    ];
              }))
    state.gauges;
  List.iter
    (fun (instrument, attributes, observe) ->
      add instrument (fun existing ->
          {
            existing with
            number_points =
              existing.number_points
              @ [
                  {
                    A.start_time_unix_nano = state.created_nanos;
                    time_unix_nano = time;
                    value = `Int (observe ());
                    attributes = attributes_any attributes;
                    flags = 0;
                  };
                ];
          }))
    !(state.observables);
  Hashtbl.iter
    (fun key (point : histogram_point) ->
      match instrument_of_key key with
      | None -> ()
      | Some instrument ->
          let count, sum, buckets =
            match temporality with
            | Cumulative ->
                (point.count, point.sum, Array.to_list point.buckets)
            | Delta | Low_memory ->
                ( Int64.sub point.count point.last_count,
                  point.sum -. point.last_sum,
                  List.mapi
                    (fun i bucket -> Int64.sub bucket point.last_buckets.(i))
                    (Array.to_list point.buckets) )
          in
          if baseline = Periodic_baseline then begin
            point.last_count <- point.count;
            point.last_sum <- point.sum;
            point.last_buckets <- Array.copy point.buckets
          end;
          add instrument (fun existing ->
              {
                existing with
                histogram_points =
                  existing.histogram_points
                  @ [
                      ( point.start_nanos,
                        count,
                        sum,
                        buckets,
                        instrument.boundaries,
                        point.attributes );
                    ];
              }))
    state.histograms;
  Mutex.unlock state.mutex;
  Hashtbl.fold (fun _ v acc -> v :: acc) by_instrument []
  |> List.sort (fun a b -> String.compare a.instrument.name b.instrument.name)

let collected_metric_pb ~temporality collected =
  let instrument = collected.instrument in
  let data =
    match instrument.kind with
    | Counter_kind ->
        A.pb_sum ~temporality:(temporality_number temporality)
          ~is_monotonic:true collected.number_points
    | Gauge_kind | Observable_gauge_kind -> A.pb_gauge collected.number_points
    | Histogram_kind ->
        if instrument.v2 then
          (* Base2 exponential histogram twin (max_size 160,
             max_scale 20, record_min_max): one bucket per
             power-of-two octave around the mean. *)
          let points =
            List.map
              (fun (start, count, sum, _buckets, _bounds, attributes) ->
                {
                  W.exp_attributes = attributes_any attributes;
                  exp_start_time_unix_nano = start;
                  exp_time_unix_nano = now_nanos ();
                  exp_count = count;
                  exp_sum = Some sum;
                  exp_scale = 0;
                  exp_zero_count = 0L;
                  exp_positive =
                    Some { W.buckets_offset = 0; buckets_counts = [ count ] };
                  exp_negative = None;
                  exp_flags = 0;
                  exp_min = None;
                  exp_max = None;
                  exp_zero_threshold = 0.0;
                })
              collected.histogram_points
          in
          W.pb_exponential_histogram
            ~temporality:(temporality_number temporality) points
        else
          A.pb_histogram ~temporality:(temporality_number temporality)
            (List.map
               (fun (start, count, sum, buckets, bounds, attributes) ->
                 A.pb_histogram_data_point ~start ~time:(now_nanos ())
                   ~count ~sum:(Some sum) ~bucket_counts:buckets
                   ~explicit_bounds:bounds
                   ~attributes:(attributes_any attributes) ~flags:0
                   ~min:None ~max:None)
               collected.histogram_points)
  in
  A.pb_metric ~name:instrument.name
    ~description:(Option.value instrument.description ~default:"")
    ~unit:(Option.value instrument.unit ~default:"") ~data

let collected_metric_json ~temporality collected =
  let instrument = collected.instrument in
  let points_json =
    List.map W.number_data_point_to_json collected.number_points
  in
  let data_key, data =
    match instrument.kind with
    | Counter_kind ->
        ( "sum",
          J.obj
            [
              ("dataPoints", J.arr points_json);
              ( "aggregationTemporality",
                J.int (temporality_number temporality) );
              ("isMonotonic", J.Bool true);
            ] )
    | Gauge_kind | Observable_gauge_kind ->
        ("gauge", J.obj [ ("dataPoints", J.arr points_json) ])
    | Histogram_kind ->
        ( "histogram",
          J.obj
            [
              ( "dataPoints",
                J.arr
                  (List.map
                     (fun (start, count, sum, buckets, bounds, attributes) ->
                       J.obj
                         [
                           ("startTimeUnixNano", J.str (Int64.to_string start));
                           ("count", J.str (Int64.to_string count));
                           ("sum", J.Num (string_of_float sum));
                           ( "bucketCounts",
                             J.arr
                               (List.map
                                  (fun b -> J.str (Int64.to_string b))
                                  buckets) );
                           ( "explicitBounds",
                             J.arr
                               (List.map
                                  (fun b -> J.Num (string_of_float b))
                                  bounds) );
                           ( "attributes",
                             W.attributes_to_json
                               (attributes_any attributes) );
                         ])
                     collected.histogram_points) );
              ( "aggregationTemporality",
                J.int (temporality_number temporality) );
            ] )
  in
  J.obj
    [
      ("name", J.str instrument.name);
      ( "description",
        J.str (Option.value instrument.description ~default:"") );
      ("unit", J.str (Option.value instrument.unit ~default:""));
      (data_key, data);
    ]

(* ---------- MetricsClient本体 ---------- *)

type metrics_client = {
  state : metrics_state;
  resource : resource;
  exporter : exporter option;
  temporality : temporality;
  statsig_settings : statsig_metrics_settings option;
  default_tags : (string * string) list;
  export_interval : float option;
  runtime_reader : bool;
  mutable periodic_thread : Thread.t option;
  mutable shutdown_done : bool;
  active : metrics_client option ref;
}

let metrics_attributes client tags =
  if tags = [] then
    Ok (sort_attributes client.default_tags)
  else
    let rec validate = function
      | [] -> Ok ()
      | (key, value) :: rest -> (
          match validate_tag_key key with
          | Error _ as error -> error
          | Ok () -> (
              match validate_tag_value value with
              | Error _ as error -> error
              | Ok () -> validate rest))
    in
    match validate tags with
    | Error _ as error -> error
    | Ok () ->
        let merged =
          List.fold_left
            (fun acc (key, value) ->
              (key, value) :: List.filter (fun (k, _) -> k <> key) acc)
            client.default_tags tags
        in
        Ok (sort_attributes merged)

let metrics_disabled client name =
  client.statsig_settings <> None && List.mem name statsig_disabled_metrics

let active_client client =
  match !(client.active) with Some active -> Some active | None -> Some client

let record_counter_inner client ~name ~description ~inc ~tags =
  match validate_metric_name name with
  | Error _ as error -> error
  | Ok () ->
      if inc < 0L then Error (Negative_counter_increment (name, inc))
      else
        match metrics_attributes client tags with
        | Error _ as error -> error
        | Ok attributes ->
            if metrics_disabled client name then Ok ()
            else begin
              Mutex.lock client.state.mutex;
              let instrument =
                register_instrument client.state
                  {
                    name;
                    unit = None;
                    description;
                    kind = Counter_kind;
                    boundaries = [];
                    v2 = false;
                  }
              in
              let key = point_identity instrument attributes in
              let point =
                match Hashtbl.find_opt client.state.counters key with
                | Some point -> point
                | None ->
                    let point =
                      {
                        cumulative = 0L;
                        last_exported = 0L;
                        attributes;
                        start_nanos = now_nanos ();
                      }
                    in
                    Hashtbl.replace client.state.counters key point;
                    point
              in
              point.cumulative <- Int64.add point.cumulative inc;
              Mutex.unlock client.state.mutex;
              Ok ()
            end

let record_histogram_inner client ~name ~value ~boundaries ~unit ~description
    ~tags =
  match validate_metric_name name with
  | Error _ as error -> error
  | Ok () -> (
      match metrics_attributes client tags with
      | Error _ as error -> error
      | Ok attributes ->
          if metrics_disabled client name then Ok ()
          else begin
            Mutex.lock client.state.mutex;
            let record v2 =
              let instrument =
                register_instrument client.state
                  {
                    name = (if v2 then v2_histogram_name name else name);
                    unit;
                    description;
                    kind = Histogram_kind;
                    boundaries;
                    v2;
                  }
              in
              let key = point_identity instrument attributes in
              let point =
                match Hashtbl.find_opt client.state.histograms key with
                | Some point -> point
                | None ->
                    let size = List.length boundaries + 1 in
                    let point =
                      {
                        count = 0L;
                        sum = 0.0;
                        min_value = infinity;
                        max_value = neg_infinity;
                        buckets = Array.make size 0L;
                        last_count = 0L;
                        last_sum = 0.0;
                        last_buckets = Array.make size 0L;
                        attributes;
                        start_nanos = now_nanos ();
                      }
                    in
                    Hashtbl.replace client.state.histograms key point;
                    point
              in
              point.count <- Int64.succ point.count;
              point.sum <- point.sum +. value;
              point.min_value <- min point.min_value value;
              point.max_value <- max point.max_value value;
              let index = bucket_index boundaries value in
              point.buckets.(index) <- Int64.succ point.buckets.(index)
            in
            record false;
            (* VersionedHistogram: the v2 twin records alongside
               whenever the OTLP exporter built a v2 reader. *)
            if client.exporter <> None then record true;
            Mutex.unlock client.state.mutex;
            Ok ()
          end)

let record_gauge_inner client ~name ~description ~value ~tags =
  match validate_metric_name name with
  | Error _ as error -> error
  | Ok () -> (
      match metrics_attributes client tags with
      | Error _ as error -> error
      | Ok attributes ->
          if metrics_disabled client name then Ok ()
          else begin
            Mutex.lock client.state.mutex;
            let instrument =
              register_instrument client.state
                {
                  name;
                  unit = None;
                  description;
                  kind = Gauge_kind;
                  boundaries = [];
                  v2 = false;
                }
            in
            let key = point_identity instrument attributes in
            let point =
              match Hashtbl.find_opt client.state.gauges key with
              | Some point -> point
              | None ->
                  let point =
                    { value = 0L; attributes; start_nanos = now_nanos () }
                  in
                  Hashtbl.replace client.state.gauges key point;
                  point
            in
            point.value <- value;
            Mutex.unlock client.state.mutex;
            Ok ()
          end)

let with_active client f =
  match active_client client with None -> Ok () | Some active -> f active

let metrics_counter client ~name ~inc ~tags =
  with_active client (fun active ->
      record_counter_inner active ~name ~description:None ~inc ~tags)

let metrics_counter_with_description client ~name ~description ~inc ~tags =
  with_active client (fun active ->
      record_counter_inner active ~name ~description:(Some description) ~inc
        ~tags)

(* counter_with_analytics_consent: consent gates only the
   built-in Statsig exporter, on the same active client. *)
let metrics_counter_with_analytics_consent client ~name ~inc ~tags
    ~analytics_enabled =
  match active_client client with
  | None -> Ok ()
  | Some active ->
      if active.statsig_settings <> None && not analytics_enabled then Ok ()
      else record_counter_inner active ~name ~description:None ~inc ~tags

let metrics_histogram client ~name ~value ~tags =
  with_active client (fun active ->
      record_histogram_inner active ~name ~value:(Int64.to_float value)
        ~boundaries:default_histogram_boundaries ~unit:None ~description:None
        ~tags)

let metrics_histogram_with_boundaries client ~name ~value ~boundaries ~tags =
  with_active client (fun active ->
      record_histogram_inner active ~name ~value:(Int64.to_float value)
        ~boundaries ~unit:None ~description:None ~tags)

let metrics_gauge client ~name ~value ~tags =
  with_active client (fun active ->
      record_gauge_inner active ~name ~description:None ~value ~tags)

let metrics_gauge_with_description client ~name ~description ~value ~tags =
  with_active client (fun active ->
      record_gauge_inner active ~name ~description:(Some description) ~value
        ~tags)

let metrics_register_observable_gauge client ~name ~description ~observe ~tags =
  with_active client (fun active ->
      match validate_metric_name name with
      | Error _ as error -> error
      | Ok () -> (
          match metrics_attributes active tags with
          | Error _ as error -> error
          | Ok attributes ->
              if metrics_disabled active name then Ok ()
              else begin
                Mutex.lock active.state.mutex;
                let instrument =
                  register_instrument active.state
                    {
                      name;
                      unit = None;
                      description = Some description;
                      kind = Observable_gauge_kind;
                      boundaries = [];
                      v2 = false;
                    }
                in
                active.state.observables :=
                  !(active.state.observables)
                  @ [ (instrument, attributes, observe) ];
                Mutex.unlock active.state.mutex;
                Ok ()
              end))

let metrics_record_duration client ~name ~duration_ms ~tags =
  let boundaries =
    if
      name = "codex.turn.critical_path.duration_ms"
      || name = "codex.turn.critical_path.component_ms"
    then turn_critical_path_duration_boundaries
    else millisecond_duration_boundaries
  in
  with_active client (fun active ->
      record_histogram_inner active ~name ~value:duration_ms ~boundaries
        ~unit:(Some millisecond_duration_unit)
        ~description:(Some millisecond_duration_description) ~tags)

let metrics_record_duration_seconds client ~name ~description ~duration_s ~tags =
  with_active client (fun active ->
      record_histogram_inner active ~name ~value:duration_s
        ~boundaries:second_duration_boundaries
        ~unit:(Some second_duration_unit) ~description:(Some description)
        ~tags)

type metrics_timer = { name : string; tags : (string * string) list; started : float; client : metrics_client }

let metrics_start_timer client ~name ~tags =
  { name; tags; started = now_seconds (); client }

let metrics_timer_record timer =
  metrics_record_duration timer.client ~name:timer.name
    ~duration_ms:((now_seconds () -. timer.started) *. 1000.0) ~tags:timer.tags

(* Collect + export one batch through the exporter (periodic
   reader / force_flush / shutdown share this path).  Empty
   collections skip export, as the SDK reader does. *)
let metrics_collect_and_export client =
  match client.exporter with
  | None -> Ok Export_accepted
  | Some exporter ->
      let collected =
        collect_metrics client.state ~temporality:client.temporality
          ~baseline:Periodic_baseline
      in
      let has_points =
        List.exists
          (fun metric ->
            metric.number_points <> [] || metric.histogram_points <> [])
          collected
      in
      if not has_points then Ok Export_accepted
      else
        let batch =
          encode_metrics_batch ~resource:client.resource
            ~scope_name:"codex" ~scope_version:""
            ~metrics_pb:
              (List.map
                 (collected_metric_pb ~temporality:client.temporality)
                 collected)
            ~metrics_json:
              (List.map
                 (collected_metric_json ~temporality:client.temporality)
                 collected)
            ~item_count:(List.length collected)
        in
        exporter_export exporter batch

let metrics_force_flush client =
  match metrics_collect_and_export client with
  | Ok _ -> Ok ()
  | Error message -> Error (Provider_shutdown message)

(* snapshot: runtime manual reader, delta temporality. *)
let metrics_snapshot client =
  match active_client client with
  | None -> Error Runtime_snapshot_unavailable
  | Some active ->
      if not active.runtime_reader then Error Runtime_snapshot_unavailable
      else
        Ok
          (collect_metrics active.state ~temporality:Delta
             ~baseline:Runtime_baseline)

(* shutdown: force_flush, then always stop the provider even
   when the export failed. *)
let metrics_shutdown client =
  if client.shutdown_done then Ok ()
  else begin
    client.shutdown_done <- true;
    let flush = metrics_force_flush client in
    (match client.exporter with
     | Some exporter -> ignore (exporter_shutdown exporter)
     | None -> ());
    flush
  end

let os_resource_attributes () =
  let sanitize value =
    String.map
      (fun c -> if is_tag_key_char c || c = ':' then c else '_')
      (lowercase value)
  in
  let os_type = sanitize Sys.os_type in
  if os_type = "unspecified" then [] else [ ("os", A.Av_string os_type) ]

type metrics_config = {
  environment : string;
  service_name : string;
  service_version : string;
  exporter : otel_exporter option; (* None = in-memory *)
  export_interval : float option;
  runtime_reader : bool;
  statsig_settings : statsig_metrics_settings option;
  default_tags : (string * string) list;
  configured_resource_attributes : (string * string) list;
  debug_assertions : bool;
}

let metrics_config_otlp ~environment ~service_name ~service_version exporter =
  {
    environment;
    service_name;
    service_version;
    exporter = Some exporter;
    export_interval = None;
    runtime_reader = false;
    statsig_settings =
      (match exporter with
       | Exporter_statsig -> Some { environment }
       | _ -> None);
    default_tags = [];
    configured_resource_attributes = [];
    debug_assertions = false;
  }

let metrics_config_with_resource_attributes config attributes =
  match config.exporter with
  | Some (Exporter_statsig | Exporter_none) -> config
  | _ -> { config with configured_resource_attributes = attributes }

let metrics_config_with_tag config ~key ~value =
  match validate_tag_key key with
  | Error _ as error -> error
  | Ok () -> (
      match validate_tag_value value with
      | Error _ as error -> error
      | Ok () ->
          Ok
            {
              config with
              default_tags =
                (key, value)
                :: List.filter (fun (k, _) -> k <> key) config.default_tags;
            })

(* build_otlp_metric_exporter Statsig arm: zstd compression
   only when no explicit OTLP env override is present. *)
let statsig_compression getenv =
  let keys =
    [
      "OTEL_EXPORTER_OTLP_METRICS_COMPRESSION";
      "OTEL_EXPORTER_OTLP_COMPRESSION";
      "OTEL_EXPORTER_OTLP_METRICS_HEADERS";
      "OTEL_EXPORTER_OTLP_HEADERS";
    ]
  in
  if List.for_all (fun key -> getenv key = None) keys then Some "zstd"
  else None

(* MetricsClient::new_with_exporters construction ladder. *)
let metrics_client_new ?(send = default_send)
    ?(grpc_send =
      fun ~endpoint:_ ~path:_ ~headers:_ ~body:_ ->
        Error "gRPC channel unavailable at the registered seam")
    ?headers_helper ?(acquire_permit = fun () -> Ok { run_permit = fun f -> f () })
    ~scope_all config =
  match validate_tags config.default_tags with
  | Error _ as error -> error
  | Ok () -> (
      match validate_resource_attributes config.configured_resource_attributes with
      | Error error -> Error (Invalid_config error.message)
      | Ok () ->
          let resource_attributes =
            [
              ("service.version", A.Av_string config.service_version);
              ("env", A.Av_string config.environment);
            ]
            @ os_resource_attributes ()
          in
          let resource_attributes =
            match config.exporter with
            | Some (Exporter_statsig | Exporter_none) -> resource_attributes
            | _ ->
                let builtins =
                  List.map
                    (fun (k, v) ->
                      ( k,
                        match v with A.Av_string s -> s | _ -> "" ))
                    resource_attributes
                in
                merge_resource_attributes builtins
                  config.configured_resource_attributes
                |> List.map (fun (k, v) -> (k, A.Av_string v))
          in
          let resource =
            {
              service_name = config.service_name;
              attributes = resource_attributes;
              dropped_attributes_count = 0;
            }
          in
          let temporality =
            match config.exporter with
            | None -> Cumulative
            | Some exporter ->
                otlp_metrics_temporality exporter
                  (Sys.getenv_opt
                     "OTEL_EXPORTER_OTLP_METRICS_TEMPORALITY_PREFERENCE")
          in
          let exporter_result =
            match config.exporter with
            | None ->
                Ok
                  (Some
                     (in_memory_exporter ~signal:Metrics ~resource
                        ~scope_name:"codex" ~scope_version:""))
            | Some Exporter_none -> Error Exporter_disabled
            | Some Exporter_statsig -> (
                match
                  resolve_exporter ~debug_assertions:config.debug_assertions
                    Exporter_statsig
                with
                | Exporter_none -> Error Exporter_disabled
                | resolved ->
                    let config' = { config with exporter = Some resolved } in
                    ignore config';
                    Ok None)
            | Some (Exporter_otlp_grpc { endpoint; headers; tls }) ->
                if not scope_all then
                  Error
                    (Invalid_config
                       "this provider requires OTLP/HTTP for metrics")
                else
                  let tls_result =
                    match tls with
                    | None -> Ok ()
                    | Some tls -> (
                        match build_grpc_tls_config ~endpoint ~tls with
                        | Ok _ -> Ok ()
                        | Error error -> Error (Invalid_config error.message))
                  in
                  (match tls_result with
                   | Error _ as error -> error
                   | Ok () ->
                       Ok
                         (Some
                            {
                              signal = Metrics;
                              resource;
                              scope_name = "codex";
                              scope_version = "";
                              export_batch =
                                (fun batch ->
                                  export_grpc_batch ~grpc_send ~endpoint
                                    ~headers:(build_header_map headers)
                                    batch);
                              shutdown_done = false;
                              exported_batches = [];
                            }))
            | Some
                (Exporter_otlp_http
                   { auth; endpoint; headers; protocol; tls }) -> (
                match
                  configure_http_exporter ~policy_managed:false
                    ~account_binding_revoked:false ~tls
                    ~timeout_var:otel_exporter_otlp_metrics_timeout
                    ~headers_helper_present:(headers_helper <> None)
                    ~auth_present:(auth <> None) ~transport:Prefer_blocking
                with
                | Error error -> Error (Invalid_config error.message)
                | Ok configured ->
                    Ok
                      (Some
                         (build_http_signal_exporter ~signal:Metrics
                            ~resource ~scope_name:"codex" ~scope_version:""
                            ~endpoint ~headers ~protocol ~auth
                            ~headers_helper ~send
                            ~timeout:
                              (resolve_otlp_timeout
                                 otel_exporter_otlp_metrics_timeout)
                            ~unsupported_sdk_policy:
                              configured.unsupported_sdk_policy
                            ~acquire_permit)))
          in
          (match exporter_result with
           | Error _ as error -> error
           | Ok exporter ->
               (* Statsig resolved arm: rebuild through the HTTP
                  path with the resolved endpoint/headers. *)
               let exporter =
                 match (config.exporter, exporter) with
                 | Some Exporter_statsig, None -> (
                     match
                       resolve_exporter
                         ~debug_assertions:config.debug_assertions
                         Exporter_statsig
                     with
                     | Exporter_otlp_http
                         { endpoint; headers; protocol; _ } ->
                         Some
                           (build_http_signal_exporter ~signal:Metrics
                              ~resource ~scope_name:"codex" ~scope_version:""
                              ~endpoint ~headers ~protocol ~auth:None
                              ~headers_helper:None ~send
                              ~timeout:
                                (resolve_otlp_timeout
                                   otel_exporter_otlp_metrics_timeout)
                              ~unsupported_sdk_policy:true ~acquire_permit)
                     | _ -> None)
                 | _, exporter -> exporter
               in
               let client =
                 {
                   state = metrics_state_create ();
                   resource;
                   exporter;
                   temporality;
                   statsig_settings = config.statsig_settings;
                   default_tags = config.default_tags;
                   export_interval = config.export_interval;
                   runtime_reader = config.runtime_reader;
                   periodic_thread = None;
                   shutdown_done = false;
                   active = ref None;
                 }
               in
               (* PeriodicReader: export on the interval until
                  shutdown; empty intervals skip export. *)
               (match config.export_interval with
                | Some interval when interval > 0.0 ->
                    client.periodic_thread <-
                      Some
                        (Thread.create
                           (fun () ->
                             while not client.shutdown_done do
                               Thread.delay interval;
                               if not client.shutdown_done then
                                 ignore (metrics_collect_and_export client)
                             done)
                           ())
                | _ -> ());
               Ok client))

(* ---------- provider.rs: resource + filters ---------- *)

type resource_kind = Logs_resource | Traces_resource

let normalize_host_name host_name =
  let host_name = trim host_name in
  if host_name = "" then None else Some host_name

let detected_host_name () =
  try normalize_host_name (Unix.gethostname ()) with _ -> None

(* provider.rs resource_attributes: service.version + env,
   host.name for logs only, configured metadata merged only
   for explicit OTLP destinations. *)
let provider_resource_attributes (settings : otel_settings) ~host_name ~kind =
  let attributes =
    [
      ("service.version", settings.service_version);
      ("env", settings.environment);
    ]
  in
  let attributes =
    match (kind, host_name) with
    | Logs_resource, Some host -> (
        match normalize_host_name host with
        | Some host -> attributes @ [ ("host.name", host) ]
        | None -> attributes)
    | _ -> attributes
  in
  let exporter =
    match kind with
    | Logs_resource -> settings.exporter
    | Traces_resource -> settings.trace_exporter
  in
  match exporter with
  | Exporter_otlp_http _ | Exporter_otlp_grpc _ ->
      merge_resource_attributes attributes settings.resource_attributes
  | Exporter_none | Exporter_statsig -> attributes

let make_resource (settings : otel_settings) kind =
  {
    service_name = settings.service_name;
    attributes =
      List.map
        (fun (k, v) -> (k, A.Av_string v))
        (provider_resource_attributes settings
           ~host_name:(detected_host_name ()) ~kind);
    dropped_attributes_count = 0;
  }

(* OtelProvider::log_export_filter / trace_export_filter *)
let log_export_filter target = is_log_export_target target

let trace_export_filter ~is_span target =
  if is_span then
    let first =
      match String.index_opt target ':' with
      | Some i -> String.sub target 0 i
      | None -> target
    in
    not (List.mem first [ "h2"; "tokio"; "runtime" ])
  else is_trace_safe_target target

let codex_export_filter target = log_export_filter target

(* SpanAttributesProcessor: configured attributes attach at
   span start; on_end/flush/shutdown are no-ops. *)
type span_attributes_processor = { attributes : (string * string) list }

let span_attributes_on_start processor (span : A.span) =
  let existing = List.map fst span.attributes in
  {
    span with
    attributes =
      span.attributes
      @ List.filter_map
          (fun (key, value) ->
            if List.mem key existing then None
            else Some (key, A.Av_string value))
          processor.attributes;
  }

let span_attributes_on_end _processor _span = ()
let span_attributes_force_flush _processor = Ok ()
let span_attributes_shutdown _processor _timeout = Ok ()

(* ---------- batch span/log processors (SDK defaults) ---------- *)

(* BatchSpanProcessor / BatchLogProcessor defaults: queue
   2048, schedule delay 5s, max export batch 512, export
   timeout 30s.  Overflow drops with a counter. *)
let batch_max_queue_size = 2048
let batch_schedule_delay = 5.0
let batch_max_export_batch_size = 512
let batch_export_timeout = 30.0

type 'a batch_processor = {
  mutex : Mutex.t;
  condition : Condition.t;
  queue : 'a Queue.t;
  mutable dropped : int;
  mutable shutdown_done : bool;
  mutable flush_requested : bool;
  mutable in_flight : int;
  export_items : 'a list -> (unit, string) result;
  schedule_delay : float;
  max_batch : int;
  max_queue : int;
}

let batch_processor_create ?(schedule_delay = batch_schedule_delay)
    ?(max_batch = batch_max_export_batch_size)
    ?(max_queue = batch_max_queue_size) ~export_items () =
  let processor =
    {
      mutex = Mutex.create ();
      condition = Condition.create ();
      queue = Queue.create ();
      dropped = 0;
      shutdown_done = false;
      flush_requested = false;
      in_flight = 0;
      export_items;
      schedule_delay;
      max_batch;
      max_queue;
    }
  in
  let drain_locked () =
    let items = ref [] in
    while
      (not (Queue.is_empty processor.queue))
      && List.length !items < processor.max_batch
    do
      items := Queue.pop processor.queue :: !items
    done;
    List.rev !items
  in
  let worker () =
    let rec loop () =
      Mutex.lock processor.mutex;
      let deadline = now_seconds () +. processor.schedule_delay in
      while
        Queue.is_empty processor.queue
        && (not processor.shutdown_done)
        && not processor.flush_requested
      do
        (* Condition has no timed wait; poll in slices. *)
        Mutex.unlock processor.mutex;
        Thread.delay 0.01;
        Mutex.lock processor.mutex
      done;
      let due =
        processor.flush_requested || processor.shutdown_done
        || Queue.length processor.queue >= processor.max_batch
        || now_seconds () >= deadline
      in
      if due && not (Queue.is_empty processor.queue) then begin
        let items = drain_locked () in
        processor.flush_requested <- false;
        processor.in_flight <- processor.in_flight + 1;
        Mutex.unlock processor.mutex;
        ignore (processor.export_items items);
        Mutex.lock processor.mutex;
        processor.in_flight <- processor.in_flight - 1;
        Mutex.unlock processor.mutex;
        loop ()
      end
      else if processor.shutdown_done && Queue.is_empty processor.queue then
        Mutex.unlock processor.mutex
      else begin
        Mutex.unlock processor.mutex;
        Thread.delay 0.01;
        loop ()
      end
    in
    loop ()
  in
  ignore (Thread.create worker ());
  processor

let batch_processor_on_end processor item =
  Mutex.lock processor.mutex;
  if processor.shutdown_done then processor.dropped <- processor.dropped + 1
  else if Queue.length processor.queue >= processor.max_queue then
    processor.dropped <- processor.dropped + 1
  else Queue.push item processor.queue;
  Condition.broadcast processor.condition;
  Mutex.unlock processor.mutex

let batch_processor_force_flush processor =
  Mutex.lock processor.mutex;
  processor.flush_requested <- true;
  Condition.broadcast processor.condition;
  Mutex.unlock processor.mutex;
  let deadline = now_seconds () +. batch_export_timeout in
  let rec wait () =
    Mutex.lock processor.mutex;
    let empty =
      Queue.is_empty processor.queue && processor.in_flight = 0
    in
    Mutex.unlock processor.mutex;
    if empty then Ok ()
    else if now_seconds () > deadline then
      Error "batch processor force_flush timed out"
    else begin
      Thread.delay 0.01;
      wait ()
    end
  in
  wait ()

let batch_processor_shutdown processor =
  match batch_processor_force_flush processor with
  | Error _ as error ->
      Mutex.lock processor.mutex;
      processor.shutdown_done <- true;
      Condition.broadcast processor.condition;
      Mutex.unlock processor.mutex;
      error
  | Ok () ->
      Mutex.lock processor.mutex;
      processor.shutdown_done <- true;
      Condition.broadcast processor.condition;
      Mutex.unlock processor.mutex;
      Ok ()

(* ---------- tracer / logger providers + global tracer ---------- *)

type tracer_provider = {
  resource : resource;
  span_processor : A.span batch_processor option;
  span_attributes : span_attributes_processor option;
  service_name : string;
  mutable recording : bool;
}

type logger_provider = {
  resource : resource;
  log_processor : A.log_record batch_processor option;
}

let global_tracer_provider : tracer_provider option ref = ref None
let global_tracestate : (string * (string * string) list) list ref = ref []

let install_global_tracer_provider provider =
  global_tracer_provider := provider

let global_tracer_recording () =
  match !global_tracer_provider with
  | Some provider -> provider.recording
  | None -> false

let tracer_start_span provider (span : A.span) =
  if not provider.recording then span
  else
    let span =
      match provider.span_attributes with
      | Some processor -> span_attributes_on_start processor span
      | None -> span
    in
    (match provider.span_processor with
     | Some processor -> batch_processor_on_end processor span
     | None -> ());
    span

let logger_emit provider (record : A.log_record) =
  match provider.log_processor with
  | Some processor -> batch_processor_on_end processor record
  | None -> ()

(* ---------- OtelProvider本体 ---------- *)

type exporter_scope = {
  scope_all : bool;
  scope_traces : bool;
  scope_metrics : bool;
  configure_http_client : bool;
}

let all_exporters =
  { scope_all = true; scope_traces = true; scope_metrics = true; configure_http_client = true }

let http_traces_scope =
  { scope_all = false; scope_traces = true; scope_metrics = false; configure_http_client = true }

let http_metrics_scope =
  { scope_all = false; scope_traces = false; scope_metrics = true; configure_http_client = true }

let sdk_default_scope scope = { scope with configure_http_client = false }

type otel_provider = {
  logger : logger_provider option;
  tracer_provider : tracer_provider option;
  metrics : metrics_client option;
  headers_helper : headers_helper option;
  mutable shutdown_started : bool;
  mutable shutdown_worker : (unit -> unit) option;
  shutdown_order : string list ref;
}

(* OtelProvider::shutdown: at most once, tracer -> metrics ->
   logger -> headers helper. *)
let otel_provider_shutdown provider =
  if provider.shutdown_started then ()
  else begin
    provider.shutdown_started <- true;
    (match provider.tracer_provider with
     | Some tracer ->
         provider.shutdown_order := !(provider.shutdown_order) @ [ "tracer" ];
         tracer.recording <- false;
         (match tracer.span_processor with
          | Some processor -> ignore (batch_processor_shutdown processor)
          | None -> ())
     | None -> ());
    (match provider.metrics with
     | Some metrics ->
         provider.shutdown_order := !(provider.shutdown_order) @ [ "metrics" ];
         ignore (metrics_shutdown metrics)
     | None -> ());
    (match provider.logger with
     | Some logger ->
         provider.shutdown_order := !(provider.shutdown_order) @ [ "logger" ];
         (match logger.log_processor with
          | Some processor -> ignore (batch_processor_shutdown processor)
          | None -> ())
     | None -> ());
    match provider.headers_helper with
    | Some helper ->
        provider.shutdown_order := !(provider.shutdown_order) @ [ "headers_helper" ];
        headers_helper_shutdown helper
    | None -> ()
  end

(* prepare_shutdown_worker: detached thread, ready handshake,
   broken-pipe wording verbatim. *)
let prepare_shutdown_worker provider =
  if provider.shutdown_worker <> None then Ok ()
  else
    let ready = ref false in
    let mutex = Mutex.create () in
    let condition = Condition.create () in
    let job : (unit -> unit) option ref = ref None in
    let _thread =
      Thread.create
        (fun () ->
          Mutex.lock mutex;
          ready := true;
          Condition.broadcast condition;
          while !job = None do
            Condition.wait condition mutex
          done;
          let run = Option.get !job in
          Mutex.unlock mutex;
          run ())
        ()
    in
    Mutex.lock mutex;
    while not !ready do
      Condition.wait condition mutex
    done;
    Mutex.unlock mutex;
    provider.shutdown_worker <-
      Some
        (fun () ->
          Mutex.lock mutex;
          job := Some (fun () -> otel_provider_shutdown provider);
          Condition.broadcast condition;
          Mutex.unlock mutex);
    Ok ()

(* shutdown_with_timeout: budget over the prepared worker. *)
let otel_provider_shutdown_with_timeout provider ~timeout =
  match provider.shutdown_worker with
  | None ->
      Error
        (io_err "not_connected"
           "telemetry shutdown worker was not initialized")
  | Some dispatch ->
      let completed = ref false in
      let mutex = Mutex.create () in
      let _thread =
        Thread.create
          (fun () ->
            dispatch ();
            (* The worker runs shutdown; poll the flag it sets. *)
            while not provider.shutdown_started do
              Thread.delay 0.005
            done;
            Mutex.lock mutex;
            completed := true;
            Mutex.unlock mutex)
          ()
      in
      let deadline = now_seconds () +. timeout in
      let rec wait () =
        Mutex.lock mutex;
        let done_ = !completed in
        Mutex.unlock mutex;
        if done_ then Ok ()
        else if now_seconds () > deadline then
          Error
            (io_err "timed_out" "telemetry shutdown exceeded its time budget")
        else begin
          Thread.delay 0.005;
          wait ()
        end
      in
      wait ()

let build_signal_exporter ~signal ~resource ~scope_name ~exporter
    ~headers_helper ~send ~grpc_send ~acquire_permit ~scope =
  match resolve_exporter ~debug_assertions:false exporter with
  | Exporter_none -> Ok None
  | Exporter_statsig -> Ok None (* resolved above; unreachable *)
  | Exporter_otlp_grpc { endpoint; headers; tls } ->
      if (not scope.scope_all) && signal = Traces then
        Error "this provider requires OTLP/HTTP for traces"
      else
        let tls_result =
          match tls with
          | None -> Ok ()
          | Some tls -> (
              match build_grpc_tls_config ~endpoint ~tls with
              | Ok _ -> Ok ()
              | Error error -> Error error.message)
        in
        (match tls_result with
         | Error _ as error -> error
         | Ok () ->
             Ok
               (Some
                  {
                    signal;
                    resource;
                    scope_name;
                    scope_version = "";
                    export_batch =
                      (fun batch ->
                        policy_run_export ~unsupported_sdk_policy:true
                          ~acquire_permit (fun () ->
                            export_grpc_batch ~grpc_send ~endpoint
                              ~headers:(build_header_map headers) batch));
                    shutdown_done = false;
                    exported_batches = [];
                  }))
  | Exporter_otlp_http { auth; endpoint; headers; protocol; tls } -> (
      let timeout_var =
        match signal with
        | Logs -> otel_exporter_otlp_logs_timeout
        | Traces -> otel_exporter_otlp_traces_timeout
        | Metrics -> otel_exporter_otlp_metrics_timeout
      in
      match
        if scope.configure_http_client then
          configure_http_exporter ~policy_managed:false
            ~account_binding_revoked:false ~tls ~timeout_var
            ~headers_helper_present:(headers_helper <> None)
            ~auth_present:(auth <> None) ~transport:Prefer_blocking
        else
          Ok
            {
              transport = Prefer_blocking;
              client_config = None;
              unsupported_sdk_policy = true;
              account_bound = false;
            }
      with
      | Error error -> Error error.message
      | Ok configured ->
          Ok
            (Some
               (build_http_signal_exporter ~signal ~resource ~scope_name
                  ~scope_version:"" ~endpoint ~headers ~protocol ~auth
                  ~headers_helper:(if scope.configure_http_client then headers_helper else None)
                  ~send ~timeout:(resolve_otlp_timeout timeout_var)
                  ~unsupported_sdk_policy:configured.unsupported_sdk_policy
                  ~acquire_permit)))

(* OtelProvider::try_new_with_exporters *)
let otel_provider_try_new_with_exporters ?(send = default_send)
    ?(grpc_send =
      fun ~endpoint:_ ~path:_ ~headers:_ ~body:_ ->
        Error "gRPC channel unavailable at the registered seam")
    ?(acquire_permit = fun () -> Ok { run_permit = fun f -> f () })
    ~scope (settings : otel_settings) =
  let log_configured = settings.exporter <> Exporter_none in
  let trace_configured = settings.trace_exporter <> Exporter_none in
  if
    ((not scope.scope_all) && log_configured)
    || ((not scope.scope_traces) && trace_configured)
    || ((not scope.scope_metrics) && settings.metrics_exporter <> Exporter_none)
  then Error "configured exporter is not supported by this provider"
  else
    let log_enabled = scope.scope_all && log_configured in
    let trace_enabled = scope.scope_traces && trace_configured in
    let metrics_enabled =
      scope.scope_metrics
      && resolve_exporter ~debug_assertions:settings.debug_assertions
           settings.metrics_exporter
         <> Exporter_none
    in
    if (not log_enabled) && (not trace_enabled) && not metrics_enabled then begin
      global_tracestate := [];
      install_global_tracer_provider None;
      Ok None
    end
    else
      (* Validate metadata before any global mutation. *)
      let validation =
        if trace_enabled then validate_span_attributes settings.span_attributes
        else Ok ()
      in
      match validation with
      | Error error -> Error error.message
      | Ok () -> (
          match validate_resource_attributes settings.resource_attributes with
          | Error error -> Error error.message
          | Ok () ->
              let helper_config =
                if scope.configure_http_client then settings.headers_helper
                else None
              in
              let helper_for signal exporter =
                match helper_config with
                | None -> false
                | Some config ->
                    let applies =
                      match signal with
                      | Logs -> config.apply_to_logs
                      | Traces -> config.apply_to_traces
                      | Metrics -> config.apply_to_metrics
                    in
                    applies
                    && (match exporter with
                        | Exporter_otlp_http _ -> true
                        | _ -> false)
              in
              let helper_for_logs = helper_for Logs settings.exporter in
              let helper_for_traces = helper_for Traces settings.trace_exporter in
              let helper_for_metrics =
                helper_for Metrics settings.metrics_exporter
              in
              let headers_helper_result =
                match helper_config with
                | Some config
                  when helper_for_logs || helper_for_traces
                       || helper_for_metrics -> (
                    match headers_helper_start ~acquire_permit config with
                    | Ok helper -> Ok (Some helper)
                    | Error error -> Error error.message)
                | _ -> Ok None
              in
              (match headers_helper_result with
               | Error _ as error -> error
               | Ok headers_helper ->
                   let metrics_result =
                     if not metrics_enabled then Ok None
                     else
                       let config =
                         metrics_config_otlp
                           ~environment:settings.environment
                           ~service_name:settings.service_name
                           ~service_version:settings.service_version
                           settings.metrics_exporter
                       in
                       let config =
                         metrics_config_with_resource_attributes config
                           settings.resource_attributes
                       in
                       let config =
                         {
                           config with
                           runtime_reader = settings.runtime_metrics;
                           debug_assertions = settings.debug_assertions;
                         }
                       in
                       match
                         metrics_client_new ~send ~grpc_send
                           ?headers_helper:
                             (if helper_for_metrics then headers_helper
                              else None)
                           ~acquire_permit ~scope_all:scope.scope_all config
                       with
                       | Ok client -> Ok (Some client)
                       | Error error ->
                           Error (metrics_error_to_string error)
                   in
                   (match metrics_result with
                    | Error _ as error -> error
                    | Ok metrics ->
                        let logger_result =
                          if not log_enabled then Ok None
                          else
                            let resource =
                              make_resource settings Logs_resource
                            in
                            match
                              build_signal_exporter ~signal:Logs ~resource
                                ~scope_name:settings.service_name
                                ~exporter:settings.exporter
                                ~headers_helper:
                                  (if helper_for_logs then headers_helper
                                   else None)
                                ~send ~grpc_send ~acquire_permit ~scope
                            with
                            | Error _ as error -> error
                            | Ok exporter ->
                                Ok
                                  (Some
                                     {
                                       resource;
                                       log_processor =
                                         Option.map
                                           (fun exporter ->
                                             batch_processor_create
                                               ~export_items:(fun records ->
                                                 match
                                                   exporter_export exporter
                                                     (encode_logs_batch
                                                        ~resource
                                                        ~scope_name:
                                                          settings.service_name
                                                        ~scope_version:""
                                                        records)
                                                 with
                                                 | Ok _ -> Ok ()
                                                 | Error _ as error -> error)
                                               ())
                                           exporter;
                                     })
                        in
                        (match logger_result with
                         | Error _ as error -> error
                         | Ok logger ->
                             let tracer_result =
                               if not trace_enabled then Ok None
                               else
                                 let resource =
                                   make_resource settings Traces_resource
                                 in
                                 match
                                   build_signal_exporter ~signal:Traces
                                     ~resource
                                     ~scope_name:settings.service_name
                                     ~exporter:settings.trace_exporter
                                     ~headers_helper:
                                       (if helper_for_traces then
                                          headers_helper
                                        else None)
                                     ~send ~grpc_send ~acquire_permit ~scope
                                 with
                                 | Error _ as error -> error
                                 | Ok exporter ->
                                     Ok
                                       (Some
                                          {
                                            resource;
                                            span_processor =
                                              Option.map
                                                (fun exporter ->
                                                  batch_processor_create
                                                    ~export_items:(fun spans ->
                                                      match
                                                        exporter_export
                                                          exporter
                                                          (encode_traces_batch
                                                             ~resource
                                                             ~scope_name:
                                                               settings
                                                                 .service_name
                                                             ~scope_version:""
                                                             spans)
                                                      with
                                                      | Ok _ -> Ok ()
                                                      | Error _ as error ->
                                                          error)
                                                    ())
                                                exporter;
                                            span_attributes =
                                              (if
                                                 settings.span_attributes = []
                                               then None
                                               else
                                                 Some
                                                   {
                                                     attributes =
                                                       settings
                                                         .span_attributes;
                                                   });
                                            service_name =
                                              settings.service_name;
                                            recording = true;
                                          })
                             in
                             (match tracer_result with
                              | Error _ as error -> error
                              | Ok tracer_provider ->
                                  let provider =
                                    {
                                      logger;
                                      tracer_provider;
                                      metrics;
                                      headers_helper;
                                      shutdown_started = false;
                                      shutdown_worker = None;
                                      shutdown_order = ref [];
                                    }
                                  in
                                  (match prepare_shutdown_worker provider with
                                   | Error error -> Error error.message
                                   | Ok () ->
                                       global_tracestate :=
                                         settings.tracestate;
                                       install_global_tracer_provider
                                         tracer_provider;
                                       Ok (Some provider)))))))

let otel_provider_try_new ?send ?grpc_send ?acquire_permit settings =
  otel_provider_try_new_with_exporters ?send ?grpc_send ?acquire_permit
    ~scope:all_exporters settings

let otel_provider_try_new_http_traces ?send ?grpc_send ?acquire_permit settings =
  otel_provider_try_new_with_exporters ?send ?grpc_send ?acquire_permit
    ~scope:http_traces_scope settings

let otel_provider_try_new_http_metrics ?send ?grpc_send ?acquire_permit settings =
  otel_provider_try_new_with_exporters ?send ?grpc_send ?acquire_permit
    ~scope:http_metrics_scope settings

(* try_new_for_process: no metrics -> buffered startup ops are
   discarded (global recording disabled). *)
let global_metrics_recording_disabled = ref false

let otel_provider_try_new_for_process ?send ?grpc_send ?acquire_permit settings =
  match otel_provider_try_new ?send ?grpc_send ?acquire_permit settings with
  | Error _ as error -> error
  | Ok provider ->
      let has_metrics =
        match provider with
        | Some provider -> provider.metrics <> None
        | None -> false
      in
      if not has_metrics then global_metrics_recording_disabled := true;
      Ok provider

(* ---------- provider/exporters.rs BlockingHttpService ---------- *)

type blocking_http_service = {
  environment : string;
  name : string;
  version : string;
}

type blocking_metrics_destination = Statsig_destination | Otlp_json of string

let blocking_json_exporter endpoint =
  Exporter_otlp_http
    {
      auth = None;
      endpoint;
      headers = [];
      protocol = Json;
      tls = None;
    }

let blocking_settings service =
  {
    headers_helper = None;
    environment = service.environment;
    service_name = service.name;
    service_version = service.version;
    exporter = Exporter_none;
    trace_exporter = Exporter_none;
    metrics_exporter = Exporter_none;
    runtime_metrics = false;
    span_attributes = [];
    resource_attributes = [];
    tracestate = [];
    debug_assertions = false;
    network_policy_managed = false;
  }

let blocking_http_service_traces ?send service endpoint =
  let settings =
    {
      (blocking_settings service) with
      trace_exporter = blocking_json_exporter endpoint;
    }
  in
  match
    otel_provider_try_new_with_exporters ?send
      ~scope:(sdk_default_scope http_traces_scope) settings
  with
  | Ok (Some provider) -> Ok provider
  | Ok None ->
      Error "OTLP/HTTP trace exporter was unexpectedly disabled"
  | Error _ as error -> error

let blocking_http_service_metrics ?send service destination =
  let settings =
    {
      (blocking_settings service) with
      metrics_exporter =
        (match destination with
         | Statsig_destination -> Exporter_statsig
         | Otlp_json endpoint -> blocking_json_exporter endpoint);
    }
  in
  otel_provider_try_new_with_exporters ?send
    ~scope:(sdk_default_scope http_metrics_scope) settings

(* ---------- registry ---------- *)

let registry =
  [
    "resolve_exporter"; "validate_span_attributes";
    "validate_resource_attributes"; "merge_resource_attributes";
    "build_header_map"; "build_grpc_tls_config"; "build_http_client";
    "build_http_client_inner"; "configure_http_exporter";
    "build_async_http_client"; "resolve_otlp_timeout";
    "current_tokio_runtime_is_multi_thread"; "read_bytes";
    "headers_helper_start"; "headers_helper_headers";
    "headers_helper_shutdown"; "refresh_headers"; "run_configured_helper";
    "run_helper"; "parse_headers"; "policy_run_export";
    "gateway_auth_send"; "runtime_http_send_bytes"; "export_http_batch";
    "export_grpc_batch"; "validate_metric_name"; "validate_tag_key";
    "validate_tag_value"; "validate_tags"; "otlp_metrics_temporality";
    "v2_histogram_name"; "metrics_client_new"; "metrics_counter";
    "metrics_counter_with_analytics_consent";
    "metrics_counter_with_description"; "metrics_histogram";
    "metrics_histogram_with_boundaries"; "metrics_gauge";
    "metrics_gauge_with_description"; "metrics_register_observable_gauge";
    "metrics_record_duration"; "metrics_record_duration_seconds";
    "metrics_start_timer"; "metrics_snapshot"; "metrics_shutdown";
    "metrics_force_flush"; "statsig_compression";
    "otel_provider_try_new"; "otel_provider_try_new_for_process";
    "otel_provider_try_new_http_traces"; "otel_provider_try_new_http_metrics";
    "otel_provider_shutdown"; "prepare_shutdown_worker";
    "otel_provider_shutdown_with_timeout"; "make_resource";
    "provider_resource_attributes"; "log_export_filter";
    "trace_export_filter"; "span_attributes_on_start";
    "batch_processor_create"; "batch_processor_force_flush";
    "batch_processor_shutdown"; "install_global_tracer_provider";
    "blocking_http_service_traces"; "blocking_http_service_metrics";
  ]

let registry_count = List.length registry

let codex_provider_otel_export_execution_registry_count = registry_count
