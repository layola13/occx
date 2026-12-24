(* Completeness deepening round 17 (2026-12-25): analytics queue
   + delivery root supply, semantic 1:1 at 52baeae.
   Transcribes the本体 round 10 left as supplied state / injected
   outcomes: analytics/src/client.rs queue and delivery half
   (AnalyticsEventsDestination::{from_base_url,
   from_base_url_and_capture_file, url_for_auth},
   analytics_capture_file_from_env, AnalyticsEventsQueue::{new
   worker, try_send, should_enqueue_app_used,
   should_enqueue_plugin_used}, report_queue_drop,
   AnalyticsEventsClient::{update_thread_product_sku, new,
   new_with_event_transport, new_with_runtime, for_auth_context,
   disabled, flush, is_enabled}, send_track_events,
   track_event_request_batches, send_track_events_request,
   capture_track_events_request), analytics_capture.rs
   (initialize, append_payload, open_capture_file),
   event_transport.rs retain_http_events over a real host
   transport record, product_attribution.rs (ThreadProducts
   register/get, product_event_batches, event_thread_id),
   events.rs TrackEventRequest::{event_type,
   should_send_in_isolated_request, can_send_with_api_key_auth}
   over the wire JSON, accepted_lines.rs
   accepted_line_repo_hash_for_cwd over a real git probe
   (git-utils get_git_remote_urls_assume_git_repo: NUL-delimited
   config collection, insteadOf/empty-reset resolution through
   ls-remote --get-url, 5s deadline), and events.rs
   current_runtime_metadata with a real OS-version probe.

   The queue is a real bounded (256) channel with a worker
   thread: fact admission drops with the verbatim queue_drop
   record, a dropped thread-product registration bumps the
   product generation so the worker invalidates current and
   queued attribution, thread-product changes flush the thread
   (and the eviction candidate at the 4096 cap) before
   registering, flush is a barrier under the 25s timeout, and
   the app/plugin dedupe sets clear at 4096 keys exactly where
   upstream clears them.  Delivery is real: auth gating
   (api-key retain, non-backend drop, missing auth drop),
   product streams in parallel (16-batch attribution cap),
   isolated accepted-line requests, host-transport selection
   with Http/Handled retention, capture-file append under the
   global capture lock (create/append, mode 0o600, network
   delivery disabled even when initialize fails), runtime-auth
   destination validation + slot + resolution ladders, and the
   HTTP POST itself over the reused native engine (10s timeout,
   Content-Type, X-OpenAI-Product-Sku, api-key organization /
   project headers only, delivery_failed reason classification
   4xx/5xx/other_status/request with bodies never logged).
   Destination selection, base-URL resolution, canonical git
   URL and repo hash are reused from
   Codex_provider_analytics_client_root_semantics; runtime
   destination validation from Codex_runtime_auth; HTTP
   exchange / redirects / proxy routing from Codex_native_http.
   Copy complete first; literals verbatim.  Credential header
   values are applied in-process only and never returned across
   the JSON boundary (names / presence only).  The reducer,
   auth manager, runtime-auth slot and host transport are host
   records (the wiring the root hands down); everything they
   feed executes here.  debug_assertions is an explicit
   parameter defaulting to false (the release arm: capture file
   ignored) because OCaml has no cfg(debug_assertions). *)

module J = Codex_json
module A = Codex_provider_analytics_client_root_semantics
module N = Codex_native_http
module RA = Codex_runtime_auth

let registry_count = 34
let codex_provider_analytics_queue_delivery_root_registry_count =
  registry_count

let queue_size = A.analytics_events_queue_size
let timeout_secs = A.analytics_events_timeout_secs
let flush_timeout_secs = A.analytics_events_flush_timeout_secs
let dedupe_max_keys = A.analytics_event_dedupe_max_keys
let capture_file_env_var = A.analytics_events_capture_file_env_var
let max_thread_products = 4096
let max_product_batches = 16
let git_command_timeout_secs = 5.0
let max_concurrent_remote_lookups = 8

(* ---------- logs (tracing sink) ---------- *)

type log_sink = { mutex : Mutex.t; mutable lines : string list }

let make_log_sink () = { mutex = Mutex.create (); lines = [] }

let log_line sink line =
  Mutex.lock sink.mutex;
  sink.lines <- line :: sink.lines;
  Mutex.unlock sink.mutex

let log_lines sink =
  Mutex.lock sink.mutex;
  let lines = List.rev sink.lines in
  Mutex.unlock sink.mutex;
  lines

(* report_queue_drop: verbatim structured warn record. *)
let report_queue_drop sink kind reason =
  log_line sink (J.to_string (A.report_queue_drop kind reason))

(* ---------- analytics_capture.rs ---------- *)

let io_error_json err =
  J.obj
    [ ("kind", J.str "Other");
      ("message", J.str (Unix.error_message err)) ]

let open_capture_file path =
  try
    Ok
      (Unix.openfile path
         [ Unix.O_CREAT; Unix.O_APPEND; Unix.O_WRONLY ]
         0o600)
  with Unix.Unix_error (err, _, _) -> Error err

let write_all fd contents =
  let bytes = Bytes.of_string contents in
  let rec go offset =
    if offset < Bytes.length bytes then
      let written = Unix.write fd bytes offset (Bytes.length bytes - offset) in
      go (offset + written)
  in
  go 0

(* initialize: open (create/append 0o600) and drop the handle. *)
let capture_initialize path =
  match open_capture_file path with
  | Ok fd ->
      Unix.close fd;
      Ok ()
  | Error err -> Error err

(* append_payload: serialize, push '\n', open, write_all, flush
   (close).  J.to_string cannot fail, so the InvalidData
   serialization arm is unreachable over the JSON boundary. *)
let capture_append_payload path payload =
  let line = J.to_string payload ^ "\n" in
  match open_capture_file path with
  | Error err -> Error err
  | Ok fd -> (
      try
        write_all fd line;
        Unix.close fd;
        Ok ()
      with Unix.Unix_error (err, _, _) ->
        (try Unix.close fd with _ -> ());
        Error err)

(* capture_track_events_request: debug arm only; the global
   capture lock serializes appends; a failed append logs
   verbatim and still reports captured (network stays off). *)
let capture_lock = Mutex.create ()

let capture_track_events_request sink destination payload =
  match destination with
  | A.Destination_http _ -> false
  | A.Destination_capture_file { path } ->
      Mutex.lock capture_lock;
      (match capture_append_payload path payload with
       | Ok () -> ()
       | Error err ->
           log_line sink
             (Printf.sprintf
                "failed to capture analytics events; network delivery \
                 remains disabled: %s"
                (Unix.error_message err)));
      Mutex.unlock capture_lock;
      true

(* ---------- destination selection (real env + initialize) ---------- *)

let analytics_capture_file_from_env ~debug_assertions =
  A.analytics_capture_file_from_env ~debug_assertions
    (Sys.getenv_opt capture_file_env_var)

let destination_from_base_url_and_capture_file sink base capture_file
    ~debug_assertions =
  let capture_initialize_error =
    match (debug_assertions, capture_file) with
    | true, Some path -> (
        match capture_initialize path with
        | Ok () -> None
        | Error err -> Some (Unix.error_message err))
    | _ -> None
  in
  let destination, logs =
    A.destination_from_base_url_and_capture_file base capture_file
      ~debug_assertions ~capture_initialize_error
  in
  List.iter (log_line sink) logs;
  destination

let destination_from_base_url sink base headers ~debug_assertions =
  let capture_file = analytics_capture_file_from_env ~debug_assertions in
  let capture_initialize_error =
    match (debug_assertions, capture_file) with
    | true, Some path -> (
        match capture_initialize path with
        | Ok () -> None
        | Error err -> Some (Unix.error_message err))
    | _ -> None
  in
  let destination, logs =
    A.destination_from_base_url base headers ~debug_assertions ~capture_file
      ~capture_initialize_error
  in
  List.iter (log_line sink) logs;
  destination

let destination_url_for_auth = A.destination_url_for_auth

(* ---------- events.rs TrackEventRequest arms over wire JSON ---------- *)

let event_type event =
  Option.value (J.get_string "event_type" event) ~default:""

let event_params event =
  Option.value (J.get "event_params" event) ~default:J.Null

let should_send_in_isolated_request event =
  event_type event = "codex.accepted_line_fingerprints"

(* can_send_with_api_key_auth: plugin_id presence (Some) for
   PluginUsed / SkillInvocation / CuaToolCallStarted /
   McpToolCall, non-empty for ArtifactOperation /
   PluginMeasurement, false otherwise.  Paths follow the
   event_params shapes: plugin.plugin_id (PluginUsed),
   plugin_id at params top level for the rest. *)
let can_send_with_api_key_auth event =
  let params = event_params event in
  let plugin_id =
    match J.get_string "plugin_id" params with
    | Some _ as id -> id
    | None -> (
        match J.get "plugin" params with
        | Some plugin -> J.get_string "plugin_id" plugin
        | None -> None)
  in
  match event_type event with
  | "codex_plugin_used" | "skill_invocation"
  | "codex_cua_tool_call_started" | "codex_mcp_tool_call_event" ->
      plugin_id <> None
  | "codex_artifact_operation" | "codex_plugin_measurement_event" ->
      plugin_id <> None && plugin_id <> Some ""
  | _ -> false

(* product_attribution event_thread_id: per-variant params path;
   plugin-state / external-agent-import events carry none. *)
let event_thread_id event =
  let params = event_params event in
  let at path =
    List.fold_left
      (fun acc key ->
        match acc with Some j -> J.get key j | None -> None)
      (Some params) path
    |> Option.fold ~none:None ~some:J.as_string
  in
  match event_type event with
  | "skill_invocation" | "codex_app_mentioned" | "codex_hook_run"
  | "codex_plugin_used" ->
      at [ "thread_id" ]
  | "codex_thread_initialized" | "codex_thread_archive_event"
  | "codex_compaction_event" | "codex_goal_event"
  | "codex_thread_hint_status" | "codex_mcp_runtime_refresh_event"
  | "codex_turn_event" | "codex_turn_steer_event"
  | "codex_artifact_operation" | "codex_plugin_measurement_event"
  | "codex.accepted_line_fingerprints" | "codex_review_event"
  | "codex_plugin_install_requested" ->
      at [ "thread_id" ]
  | "codex_guardian_review" -> at [ "guardian_review"; "thread_id" ]
  | "codex_guardian_v2_event" -> at [ "guardian_v2"; "thread_id" ]
  | "codex_app_used" -> at [ "app"; "thread_id" ]
  | "codex_model_fallback" -> at [ "event"; "thread_id" ]
  | "codex_command_execution_event" | "codex_file_change_event"
  | "codex_mcp_tool_call_event" | "codex_dynamic_tool_call_event"
  | "codex_control_tool_call_event"
  | "codex_collab_agent_tool_call_event" | "codex_web_search_event"
  | "codex_image_generation_event" | "codex_cua_tool_call_started" ->
      at [ "base"; "thread_id" ]
  | _ -> None

(* ---------- product_attribution.rs ThreadProducts ---------- *)

type thread_products = {
  products : (string, string) Hashtbl.t;
  mutable registered_threads : string list; (* front = oldest *)
}

let make_thread_products () =
  { products = Hashtbl.create 64; registered_threads = [] }

let thread_products_get tp thread_id = Hashtbl.find_opt tp.products thread_id

let thread_products_register tp thread_id product =
  tp.registered_threads <-
    List.filter (fun id -> id <> thread_id) tp.registered_threads;
  Hashtbl.remove tp.products thread_id;
  match product with
  | None -> ()
  | Some product ->
      if
        Hashtbl.length tp.products >= max_thread_products
        && tp.registered_threads <> []
      then begin
        let oldest = List.hd tp.registered_threads in
        tp.registered_threads <- List.tl tp.registered_threads;
        Hashtbl.remove tp.products oldest
      end;
      tp.registered_threads <- tp.registered_threads @ [ thread_id ];
      Hashtbl.replace tp.products thread_id product

(* product_event_batches: order preserved within each product,
   batches in first-appearance order; more than 16 distinct
   products (None included) drops only attribution. *)
let product_event_batches events tp =
  let distinct =
    List.fold_left
      (fun acc event ->
        let product =
          Option.bind (event_thread_id event) (thread_products_get tp)
        in
        if List.mem product acc then acc else product :: acc)
      [] events
  in
  if List.length distinct > max_product_batches then [ (None, events) ]
  else
    let batches = ref [] in
    List.iter
      (fun event ->
        let product =
          Option.bind (event_thread_id event) (thread_products_get tp)
        in
        match List.assoc_opt product !batches with
        | Some batch -> batch := event :: !batch
        | None -> batches := !batches @ [ (product, ref [ event ]) ])
      events;
    List.map (fun (product, batch) -> (product, List.rev !batch)) !batches

(* track_event_request_batches: isolated events split the stream. *)
let track_event_request_batches events =
  let batches = ref [] in
  let current = ref [] in
  List.iter
    (fun event ->
      if should_send_in_isolated_request event then begin
        if !current <> [] then begin
          batches := List.rev !current :: !batches;
          current := []
        end;
        batches := [ event ] :: !batches
      end
      else current := event :: !current)
    events;
  if !current <> [] then batches := List.rev !current :: !batches;
  List.rev !batches

(* ---------- event_transport.rs ---------- *)

type analytics_event_delivery = Delivery_http | Delivery_handled

type analytics_transport_event = {
  transport_event_type : string;
  transport_payload : J.t;
  transport_product_sku : string option;
}

type event_transport = {
  selects : string -> bool;
  publish : analytics_transport_event -> analytics_event_delivery;
}

(* retain_http_events: unselected types stay HTTP; a selected
   event publishes its serialized payload (the wire JSON itself)
   and stays HTTP only on Delivery_http.  Serialization of wire
   JSON cannot fail, so the prepare-failure warn arm is
   unreachable here (round 10 keeps the decision shape). *)
let retain_http_events sink events product_sku transport =
  ignore sink;
  List.filter
    (fun event ->
      let event_type = event_type event in
      if not (transport.selects event_type) then true
      else
        transport.publish
          { transport_event_type = event_type;
            transport_payload = event;
            transport_product_sku = product_sku }
        = Delivery_http)
    events

(* ---------- auth / runtime-auth host records ---------- *)

type auth = {
  is_api_key_auth : bool;
  uses_codex_backend : bool;
  is_fedramp_account : bool;
  apply_auth_headers :
    (string * string) list -> ((string * string) list, string) result;
}

type runtime_auth = {
  slot_initialized : unit -> bool;
  apply_runtime_headers :
    (string * string) list -> ((string * string) list, string) result;
}

let delivery_failed_record ~reason ~event_count =
  J.obj
    [ ("name", J.str "codex.analytics.delivery_failed");
      ("target", J.str "codex_analytics::delivery");
      ("message", J.str "analytics delivery failed");
      ("event.name", J.str "codex.analytics.delivery_failed");
      ("reason", J.str reason);
      ("event_count", J.int event_count) ]

(* send_track_events_request: capture first (debug arm), then
   URL, runtime destination validation, runtime slot, header
   selection (api-key headers only for api-key auth), auth
   resolution, client build + POST under the 10s timeout.
   Failure reasons classify without bodies.  [timeout_secs]
   overrides the upstream 10s for tests. *)
let send_track_events_request ?(request_timeout_secs = float_of_int timeout_secs)
    sink ~auth ~destination ~events ~product_sku ~runtime_auth =
  if events = [] then ()
  else
    let payload = J.obj [ ("events", J.arr events) ] in
    if capture_track_events_request sink destination payload then ()
    else
      match
        destination_url_for_auth destination
          ~is_api_key_auth:auth.is_api_key_auth
          ~is_fedramp_account:auth.is_fedramp_account
      with
      | None -> ()
      | Some url -> (
          let runtime_gate =
            match runtime_auth with
            | None -> Ok None
            | Some runtime -> (
                match RA.validate_runtime_destination (Some url) with
                | Error error ->
                    log_line sink
                      (Printf.sprintf
                         "failed to authenticate events request: %s" error);
                    Error ()
                | Ok () ->
                    if not (runtime.slot_initialized ()) then begin
                      log_line sink
                        "runtime authentication has not been initialized \
                         for events";
                      Error ()
                    end
                    else Ok (Some runtime))
          in
          match runtime_gate with
          | Error () -> ()
          | Ok runtime -> (
              let headers =
                match destination with
                | A.Destination_http { api_key_headers; _ }
                  when auth.is_api_key_auth ->
                    api_key_headers
                | _ -> []
              in
              let resolved =
                match runtime with
                | Some runtime -> runtime.apply_runtime_headers headers
                | None -> auth.apply_auth_headers headers
              in
              match resolved with
              | Error error ->
                  log_line sink
                    (Printf.sprintf
                       "failed to authenticate events request: %s" error)
              | Ok headers ->
                  let headers =
                    headers
                    @ [ ("Content-Type", "application/json") ]
                    @ (match product_sku with
                       | Some sku -> [ ("X-OpenAI-Product-Sku", sku) ]
                       | None -> [])
                  in
                  let request : N.request =
                    { N.meth = "POST";
                      url;
                      headers;
                      body = Some (J.to_string payload);
                      client_identity = None }
                  in
                  let last_activity = ref (Unix.gettimeofday ()) in
                  let outcome =
                    N.send_streaming_idle
                      ~idle_timeout_ms:
                        (int_of_float (request_timeout_secs *. 1000.0))
                      ~activity:(fun () -> !last_activity)
                      ~fallback:(fun _ ->
                        Error (N.Transport_error "error sending request"))
                      request
                      ~on_head:(fun _ _ ->
                        last_activity := Unix.gettimeofday ())
                      (fun _ -> last_activity := Unix.gettimeofday ())
                  in
                  let reason =
                    match outcome with
                    | Some (Ok (status, _)) when status >= 200 && status < 300
                      ->
                        None
                    | Some (Ok (status, _))
                      when status >= 400 && status < 500 ->
                        Some "4xx"
                    | Some (Ok (status, _))
                      when status >= 500 && status < 600 ->
                        Some "5xx"
                    | Some (Ok _) -> Some "other_status"
                    | Some (Error _) | None -> Some "request"
                  in
                  match reason with
                  | None -> ()
                  | Some reason ->
                      log_line sink
                        (J.to_string
                           (delivery_failed_record ~reason
                              ~event_count:(List.length events)))))

(* send_track_events: empty / missing-auth / non-backend drops,
   api-key retain, then product streams in parallel, each
   stream's isolated batches sequential, host transport applied
   only on the Http destination.  A failed stream warns
   verbatim and never blocks the others. *)
let send_track_events ?request_timeout_secs sink ~auth_manager ~destination
    ~events ~thread_products ~runtime_auth ~event_transport =
  if events = [] then ()
  else
    match auth_manager () with
    | None -> ()
    | Some auth ->
        let events =
          if auth.is_api_key_auth then
            List.filter can_send_with_api_key_auth events
          else if not auth.uses_codex_backend then []
          else events
        in
        if events = [] then ()
        else
          let streams = product_event_batches events thread_products in
          let run_stream (product_sku, stream_events) =
            try
              List.iter
                (fun batch ->
                  let batch =
                    match (destination, event_transport) with
                    | A.Destination_http _, Some transport ->
                        retain_http_events sink batch product_sku transport
                    | _ -> batch
                  in
                  send_track_events_request ?request_timeout_secs sink ~auth
                    ~destination ~events:batch ~product_sku ~runtime_auth)
                (track_event_request_batches stream_events)
            with exn ->
              log_line sink
                (Printf.sprintf "analytics product stream failed: %s"
                   (Printexc.to_string exn))
          in
          let threads =
            List.map (fun stream -> Thread.create run_stream stream) streams
          in
          List.iter Thread.join threads

(* ---------- reducer host record ---------- *)

(* The reducer本体 (reducer.rs) is transcribed as tables in
   Codex_analytics_events_traces; the queue rides on the host
   record the wiring hands down, exactly as upstream rides on
   AnalyticsReducer::{ingest, flush, flush_thread}. *)
type reducer = {
  ingest : J.t -> J.t list;
  flush : unit -> J.t list;
  flush_thread : string -> J.t list;
}

(* Default reducer: a fact carrying an "events" array emits it;
   a fact that is itself a wire event emits itself; anything
   else emits nothing (pending reducer state). *)
let default_reducer =
  { ingest =
      (fun fact ->
        match J.get "events" fact with
        | Some (J.Arr events) -> events
        | _ ->
            if J.get_string "event_type" fact <> None then [ fact ] else []);
    flush = (fun () -> []);
    flush_thread = (fun _ -> []) }

(* ---------- AnalyticsEventsQueue: bounded channel + worker ---------- *)

type queue_message =
  | Fact of J.t
  | Thread_product of {
      thread_id : string;
      product_sku : string option;
      generation : int64;
    }
  | Flush of bool ref * Mutex.t * Condition.t

type send_error = Full | Closed

let send_error_reason = function Full -> "full" | Closed -> "closed"

type queue = {
  channel_mutex : Mutex.t;
  channel_condition : Condition.t;
  channel : queue_message Queue.t;
  mutable channel_closed : bool;
  generation_mutex : Mutex.t;
  mutable product_generation : int64;
  dedupe_mutex : Mutex.t;
  app_used_emitted_keys : (string * string, unit) Hashtbl.t;
  plugin_used_emitted_keys : (string * string, unit) Hashtbl.t;
  sink : log_sink;
  mutable worker : Thread.t option;
}

let queue_generation queue =
  Mutex.lock queue.generation_mutex;
  let generation = queue.product_generation in
  Mutex.unlock queue.generation_mutex;
  generation

let queue_bump_generation queue =
  Mutex.lock queue.generation_mutex;
  queue.product_generation <- Int64.succ queue.product_generation;
  Mutex.unlock queue.generation_mutex

(* mpsc try_send against the 256 bound. *)
let queue_try_send queue message =
  Mutex.lock queue.channel_mutex;
  let result =
    if queue.channel_closed then Error Closed
    else if Queue.length queue.channel >= queue_size then Error Full
    else begin
      Queue.add message queue.channel;
      Condition.signal queue.channel_condition;
      Ok ()
    end
  in
  Mutex.unlock queue.channel_mutex;
  result

let queue_close queue =
  Mutex.lock queue.channel_mutex;
  queue.channel_closed <- true;
  Condition.broadcast queue.channel_condition;
  Mutex.unlock queue.channel_mutex

let queue_recv queue =
  Mutex.lock queue.channel_mutex;
  let rec wait () =
    if not (Queue.is_empty queue.channel) then
      Some (Queue.take queue.channel)
    else if queue.channel_closed then None
    else begin
      Condition.wait queue.channel_condition queue.channel_mutex;
      wait ()
    end
  in
  let message = wait () in
  Mutex.unlock queue.channel_mutex;
  message

let queue_try_send_fact queue fact =
  match queue_try_send queue (Fact fact) with
  | Ok () -> true
  | Error error ->
      report_queue_drop queue.sink "fact" (send_error_reason error);
      false

(* should_enqueue_app_used: no connector id always enqueues
   (before the lock / clear); the 4096 clear runs before insert. *)
let should_enqueue_app_used queue ~turn_id ~connector_id =
  match connector_id with
  | None -> true
  | Some connector_id ->
      Mutex.lock queue.dedupe_mutex;
      if Hashtbl.length queue.app_used_emitted_keys >= dedupe_max_keys then
        Hashtbl.clear queue.app_used_emitted_keys;
      let key = (turn_id, connector_id) in
      let fresh = not (Hashtbl.mem queue.app_used_emitted_keys key) in
      if fresh then Hashtbl.replace queue.app_used_emitted_keys key ();
      Mutex.unlock queue.dedupe_mutex;
      fresh

(* should_enqueue_plugin_used: the clear runs under the lock
   before the plugin id is even extracted; no id enqueues. *)
let should_enqueue_plugin_used queue ~turn_id ~plugin_id ~remote_plugin_id =
  Mutex.lock queue.dedupe_mutex;
  if Hashtbl.length queue.plugin_used_emitted_keys >= dedupe_max_keys then
    Hashtbl.clear queue.plugin_used_emitted_keys;
  let result =
    match
      match plugin_id with Some _ as id -> id | None -> remote_plugin_id
    with
    | None -> true
    | Some plugin_id ->
        let key = (turn_id, plugin_id) in
        let fresh = not (Hashtbl.mem queue.plugin_used_emitted_keys key) in
        if fresh then Hashtbl.replace queue.plugin_used_emitted_keys key ();
        fresh
  in
  Mutex.unlock queue.dedupe_mutex;
  result

(* Queue::new worker: generation invalidation, thread-product
   flush-then-register (with the eviction-candidate flush at
   the cap), flush barrier, fact ingest; every event batch
   goes through send_track_events. *)
let queue_new sink ~auth_manager ~destination ~runtime_auth ~event_transport
    ~reducer =
  let queue =
    { channel_mutex = Mutex.create ();
      channel_condition = Condition.create ();
      channel = Queue.create ();
      channel_closed = false;
      generation_mutex = Mutex.create ();
      product_generation = 0L;
      dedupe_mutex = Mutex.create ();
      app_used_emitted_keys = Hashtbl.create 64;
      plugin_used_emitted_keys = Hashtbl.create 64;
      sink;
      worker = None }
  in
  let send events thread_products =
    send_track_events sink ~auth_manager ~destination ~events ~thread_products
      ~runtime_auth ~event_transport
  in
  let worker () =
    let thread_products = ref (make_thread_products ()) in
    let registered_generation = ref 0L in
    let rec loop () =
      match queue_recv queue with
      | None -> ()
      | Some message ->
          let generation = queue_generation queue in
          if generation <> !registered_generation then begin
            thread_products := make_thread_products ();
            registered_generation := generation
          end;
          (match message with
           | Thread_product { thread_id; product_sku; generation } ->
               if generation = !registered_generation then begin
                 let events = ref [] in
                 if thread_products_get !thread_products thread_id <> product_sku
                 then
                   events :=
                     !events @ reducer.flush_thread thread_id;
                 (match product_sku with
                  | Some _
                    when thread_products_get !thread_products thread_id = None
                         && Hashtbl.length !thread_products.products
                            >= max_thread_products
                         && !thread_products.registered_threads <> [] ->
                      let evicted =
                        List.hd !thread_products.registered_threads
                      in
                      events := !events @ reducer.flush_thread evicted
                  | _ -> ());
                 send !events !thread_products;
                 thread_products_register !thread_products thread_id
                   product_sku
               end
           | Flush (done_flag, done_mutex, done_condition) ->
               send (reducer.flush ()) !thread_products;
               Mutex.lock done_mutex;
               done_flag := true;
               Condition.broadcast done_condition;
               Mutex.unlock done_mutex
           | Fact fact -> send (reducer.ingest fact) !thread_products);
          loop ()
    in
    loop ()
  in
  queue.worker <- Some (Thread.create worker ());
  queue

(* ---------- AnalyticsEventsClient ---------- *)

type client = {
  queue : queue option;
  destination : A.analytics_destination;
  sink : log_sink;
  auth_manager : unit -> auth option;
  runtime_auth : runtime_auth option;
  event_transport : event_transport option;
  reducer : reducer;
  base_url : A.chatgpt_base_url;
  debug_assertions : bool;
}

let is_enabled client = client.queue <> None

let disabled sink =
  { queue = None;
    destination =
      A.Destination_http
        { base_url = A.Base_default; api_key_headers = [] };
    sink;
    auth_manager = (fun () -> None);
    runtime_auth = None;
    event_transport = None;
    reducer = default_reducer;
    base_url = A.Base_default;
    debug_assertions = false }

(* new_with_runtime: runtime auth survives only for Default or a
   configured OpenAI destination; analytics_enabled = Some false
   disables the queue. *)
let new_with_runtime ?(debug_assertions = false) ?(reducer = default_reducer)
    ?event_transport sink ~auth_manager ~base_url ~analytics_enabled
    ~runtime_auth ~api_key_headers =
  let runtime_auth =
    match base_url with
    | A.Base_default -> runtime_auth
    | A.Base_configured url -> (
        match RA.classify_openai_api_url url with
        | RA.Other -> None
        | RA.Supported | RA.Unsupported -> runtime_auth)
  in
  let destination =
    destination_from_base_url sink base_url api_key_headers ~debug_assertions
  in
  let queue =
    if analytics_enabled = Some false then None
    else
      Some
        (queue_new sink ~auth_manager ~destination ~runtime_auth
           ~event_transport ~reducer)
  in
  { queue;
    destination;
    sink;
    auth_manager;
    runtime_auth;
    event_transport;
    reducer;
    base_url;
    debug_assertions }

let new_client ?debug_assertions ?reducer sink ~auth_manager ~base_url
    ~analytics_enabled =
  new_with_runtime ?debug_assertions ?reducer sink ~auth_manager ~base_url
    ~analytics_enabled ~runtime_auth:None ~api_key_headers:[]

(* new_with_event_transport: disabled analytics and local capture
   never invoke the transport (send_track_events gates on the
   Http destination; a disabled client has no queue). *)
let new_with_event_transport ?debug_assertions ?reducer sink ~auth_manager
    ~base_url ~analytics_enabled ~event_transport =
  new_with_runtime ?debug_assertions ?reducer ~event_transport sink
    ~auth_manager ~base_url ~analytics_enabled ~runtime_auth:None
    ~api_key_headers:[]

(* for_auth_context: own queue, caller's analytics setting,
   transport reset to HTTP. *)
let for_auth_context client ~auth_manager ~base_url ~runtime_auth
    ~api_key_headers =
  new_with_runtime ~debug_assertions:client.debug_assertions
    ~reducer:client.reducer client.sink ~auth_manager
    ~base_url:(A.Base_configured base_url)
    ~analytics_enabled:(Some (client.queue <> None))
    ~runtime_auth ~api_key_headers

(* update_thread_product_sku: a full/closed queue clears shared
   attribution (generation bump) without blocking startup. *)
let update_thread_product_sku client ~thread_id ~product_sku =
  match client.queue with
  | None -> ()
  | Some queue -> (
      match
        queue_try_send queue
          (Thread_product
             { thread_id;
               product_sku;
               generation = queue_generation queue })
      with
      | Ok () -> ()
      | Error error ->
          queue_bump_generation queue;
          report_queue_drop queue.sink "thread_product"
            (send_error_reason error))

let record_fact client fact =
  match client.queue with
  | None -> false
  | Some queue -> queue_try_send_fact queue fact

(* flush: barrier under the 25s timeout (parameterizable);
   disabled is a no-op; timeout/failure warns verbatim.
   Returns whether the barrier completed (upstream returns
   unit; the bool is the testable surface). *)
let flush ?(flush_timeout = float_of_int flush_timeout_secs) client =
  match client.queue with
  | None -> true
  | Some queue ->
      let deadline = Unix.gettimeofday () +. flush_timeout in
      let done_flag = ref false in
      let done_mutex = Mutex.create () in
      let done_condition = Condition.create () in
      let rec send_blocking () =
        Mutex.lock queue.channel_mutex;
        let state =
          if queue.channel_closed then `Closed
          else if Queue.length queue.channel < queue_size then begin
            Queue.add
              (Flush (done_flag, done_mutex, done_condition))
              queue.channel;
            Condition.signal queue.channel_condition;
            `Sent
          end
          else `Full
        in
        Mutex.unlock queue.channel_mutex;
        match state with
        | `Sent -> true
        | `Closed -> false
        | `Full ->
            if Unix.gettimeofday () >= deadline then false
            else begin
              Thread.delay 0.005;
              send_blocking ()
            end
      in
      let flushed =
        send_blocking ()
        &&
        let rec wait_done () =
          Mutex.lock done_mutex;
          let done_now = !done_flag in
          Mutex.unlock done_mutex;
          if done_now then true
          else if Unix.gettimeofday () >= deadline then false
          else begin
            Thread.delay 0.005;
            wait_done ()
          end
        in
        wait_done ()
      in
      if not flushed then
        log_line client.sink "timed out or failed while flushing analytics events";
      flushed

(* Sender drop: close the channel; the worker drains and exits. *)
let close_client client =
  match client.queue with
  | None -> ()
  | Some queue ->
      queue_close queue;
      (match queue.worker with
       | Some worker -> Thread.join worker
       | None -> ())

(* ---------- accepted_lines git probe (real) ---------- *)

(* Run a command in [cwd] with the 5s git deadline, capturing
   stdout; None on spawn failure, timeout, or non-success. *)
let run_command_capture ~cwd ~timeout_secs argv =
  let read_fd, write_fd = Unix.pipe () in
  Unix.set_close_on_exec read_fd;
  let env =
    Unix.environment ()
    |> Array.to_list
    |> List.filter (fun entry ->
           not
             (String.length entry >= 11
             && String.sub entry 0 11 = "GIT_CONFIG="))
    |> Array.of_list
  in
  let pid =
    try
      Unix.create_process_env (List.hd argv) (Array.of_list argv) env
        Unix.stdin write_fd Unix.stderr
    with _ -> -1
  in
  Unix.close write_fd;
  if pid < 0 then begin
    Unix.close read_fd;
    None
  end
  else
    let deadline = Unix.gettimeofday () +. timeout_secs in
    let buffer = Buffer.create 4096 in
    let chunk = Bytes.create 8192 in
    let rec drain () =
      let remaining = deadline -. Unix.gettimeofday () in
      if remaining <= 0.0 then `Timeout
      else
        match Unix.select [ read_fd ] [] [] remaining with
        | [], _, _ -> `Timeout
        | _ -> (
            match Unix.read read_fd chunk 0 (Bytes.length chunk) with
            | 0 -> `Eof
            | count ->
                Buffer.add_subbytes buffer chunk 0 count;
                drain ()
            | exception Unix.Unix_error (Unix.EINTR, _, _) -> drain ())
    in
    (* cwd: create_process_env has no chdir; git -C carries it,
       and the reset probe runs with --git-dir instead. *)
    ignore cwd;
    let outcome = drain () in
    Unix.close read_fd;
    (match outcome with
     | `Timeout -> ( try Unix.kill pid Sys.sigkill with _ -> ())
     | `Eof -> ());
    let _, status = Unix.waitpid [] pid in
    match (outcome, status) with
    | `Eof, Unix.WEXITED 0 -> Some (Buffer.contents buffer)
    | _ -> None

let split_on_char char s =
  let rec go start acc =
    match String.index_from_opt s start char with
    | None -> List.rev (String.sub s start (String.length s - start) :: acc)
    | Some index -> go (index + 1) (String.sub s start (index - start) :: acc)
  in
  go 0 []

let starts_with prefix s =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

let ends_with suffix s =
  String.length s >= String.length suffix
  && String.sub s (String.length s - String.length suffix)
       (String.length suffix)
     = suffix

(* SanitizedGitUrl::try_from, boundary arm: trim_start, reject
   empty / embedded newline, strip userinfo credentials from
   scheme URLs so secrets never reach the hash input. *)
let sanitized_git_url raw =
  let trimmed =
    let rec drop i =
      if i < String.length raw && (raw.[i] = ' ' || raw.[i] = '\t') then
        drop (i + 1)
      else String.sub raw i (String.length raw - i)
    in
    drop 0
  in
  if
    trimmed = "" || String.contains trimmed '\n' || String.contains trimmed '\r'
  then None
  else
    match A.split_once trimmed "://" with
    | Some (scheme, rest) -> (
        match A.split_once rest "/" with
        | Some (authority, path) -> (
            match String.rindex_opt authority '@' with
            | Some at ->
                Some
                  (scheme ^ "://"
                  ^ String.sub authority (at + 1)
                      (String.length authority - at - 1)
                  ^ "/" ^ path)
            | None -> Some trimmed)
        | None -> Some trimmed)
    | None -> Some trimmed

(* git_resets_empty_fetch_url probe (verbatim argv shape). *)
let git_resets_empty_fetch_url cwd =
  let null_device = "/dev/null" in
  match
    run_command_capture ~cwd ~timeout_secs:git_command_timeout_secs
      [ "git"; "-C"; cwd; "--git-dir"; null_device; "-c";
        "remote.codex-reset-probe.url=before-reset"; "-c";
        "remote.codex-reset-probe.url="; "ls-remote"; "--get-url"; "--";
        "codex-reset-probe" ]
  with
  | None -> None
  | Some stdout -> (
      let trimmed =
        let rec drop_end i =
          if i > 0 && (stdout.[i - 1] = '\n' || stdout.[i - 1] = '\r') then
            drop_end (i - 1)
          else String.sub stdout 0 i
        in
        drop_end (String.length stdout)
      in
      match trimmed with
      | "before-reset" -> Some false
      | "codex-reset-probe" -> Some true
      | _ -> None)

(* get_git_remote_urls_assume_git_repo: NUL-delimited config
   collection; unambiguous first values publish directly,
   empty/rewritten remotes resolve through ls-remote --get-url
   (origin first, then known, then ambiguous; sequential here,
   bounded by the same 5s deadline per command); the result is
   name-sorted (BTreeMap) and None when empty. *)
let get_git_remote_urls_assume_git_repo cwd =
  match
    run_command_capture ~cwd ~timeout_secs:git_command_timeout_secs
      [ "git"; "-C"; cwd; "config"; "--null"; "--get-regexp";
        "^(remote\\.|url\\.)" ]
  with
  | None -> None
  | Some stdout ->
      let configured = ref [] in
      let rewrite_prefixes = ref [] in
      List.iter
        (fun entry ->
          if entry <> "" then
            let key, value =
              match String.index_opt entry '\n' with
              | Some index ->
                  ( String.sub entry 0 index,
                    Some
                      (String.sub entry (index + 1)
                         (String.length entry - index - 1)) )
              | None -> (entry, None)
            in
            match value with
            | None -> ()
            | Some value ->
                if starts_with "remote." key && ends_with ".url" key then begin
                  let name =
                    String.sub key 7 (String.length key - 7 - 4)
                  in
                  let name = if name = "" then ".url" else name in
                  let existing =
                    Option.value (List.assoc_opt name !configured) ~default:[]
                  in
                  configured :=
                    (name, existing @ [ value ])
                    :: List.remove_assoc name !configured
                end
                else if
                  starts_with "url." key && ends_with ".insteadof" key
                then rewrite_prefixes := value :: !rewrite_prefixes)
        (split_on_char '\000' stdout);
      let remotes = ref [] in
      let pending = ref [] in
      List.iter
        (fun (name, values) ->
          match values with
          | [] -> ()
          | first :: _ ->
              let has_empty = List.exists (fun v -> v = "") values in
              let rewritten =
                List.exists (fun prefix -> starts_with prefix first)
                  !rewrite_prefixes
              in
              if has_empty || rewritten then
                pending :=
                  (name, List.hd (List.rev values) = "") :: !pending
              else if
                (not (String.contains first '\n'))
                && (not (String.contains first '\r'))
                && String.trim first <> ""
              then
                match sanitized_git_url first with
                | Some url -> remotes := (name, url) :: !remotes
                | None -> ())
        !configured;
      let origin = List.assoc_opt "origin" !pending in
      let rest = List.remove_assoc "origin" !pending in
      let known, ambiguous = List.partition (fun (_, empty) -> not empty) rest in
      let ordered =
        (match origin with
         | Some empty -> [ ("origin", empty) ]
         | None -> [])
        @ known @ ambiguous
      in
      let resets = lazy (git_resets_empty_fetch_url cwd) in
      List.iter
        (fun (name, last_empty) ->
          let cleared =
            last_empty
            && (match Lazy.force resets with Some true -> true | _ -> false)
          in
          if not cleared then
            match
              run_command_capture ~cwd
                ~timeout_secs:git_command_timeout_secs
                [ "git"; "-C"; cwd; "ls-remote"; "--get-url"; "--"; name ]
            with
            | None -> ()
            | Some output -> (
                match split_on_char '\n' output with
                | url :: rest
                  when List.for_all (fun line -> line = "") rest
                       && (not (String.contains url '\r'))
                       && String.trim url <> "" -> (
                    match sanitized_git_url url with
                    | Some url -> remotes := (name, url) :: !remotes
                    | None -> ())
                | _ -> ()))
        ordered;
      let sorted =
        List.sort (fun (a, _) (b, _) -> String.compare a b) !remotes
      in
      if sorted = [] then None else Some sorted

(* accepted_line_repo_hash_for_cwd: origin wins, else the first
   (name-sorted) remote; canonicalize or raw; fingerprint hash
   reused from round 10. *)
let accepted_line_repo_hash_for_cwd cwd =
  Option.bind (get_git_remote_urls_assume_git_repo cwd)
    A.accepted_line_repo_hash_of_remotes

(* ---------- current_runtime_metadata (real OS probe) ---------- *)

let read_file_opt path =
  try
    let channel = open_in path in
    let contents =
      really_input_string channel (in_channel_length channel)
    in
    close_in channel;
    Some contents
  with _ -> None

(* os_info::get().version() on Linux reads the os-release
   VERSION_ID; fall back to the kernel release (uname -r). *)
let os_version () =
  let from_os_release =
    Option.bind (read_file_opt "/etc/os-release") (fun contents ->
        List.find_map
          (fun line ->
            if starts_with "VERSION_ID=" line then
              let value =
                String.sub line 11 (String.length line - 11)
              in
              let value = String.trim value in
              let value =
                if
                  String.length value >= 2
                  && value.[0] = '"'
                  && value.[String.length value - 1] = '"'
                then String.sub value 1 (String.length value - 2)
                else value
              in
              if value = "" then None else Some value
            else None)
          (split_on_char '\n' contents))
  in
  match from_os_release with
  | Some version -> version
  | None -> (
      match
        run_command_capture ~cwd:"." ~timeout_secs:git_command_timeout_secs
          [ "uname"; "-r" ]
      with
      | Some output -> String.trim output
      | None -> "")

let current_runtime_metadata () =
  A.current_runtime_metadata ~os_version:(os_version ()) ()

(* ---------- JSON boundary (names / presence only) ---------- *)

let destination_json destination = A.destination_to_json destination

let client_json client =
  J.obj
    [ ("enabled", J.bool (is_enabled client));
      ("destination", destination_json client.destination);
      ("runtime_auth_present", J.bool (client.runtime_auth <> None));
      ("event_transport_present", J.bool (client.event_transport <> None));
      ("queue_size", J.int queue_size);
      ("timeout_secs", J.int timeout_secs);
      ("flush_timeout_secs", J.int flush_timeout_secs);
      ("registry_count", J.int registry_count) ]

let accepted_line_repo_hash_for_cwd_json ~cwd =
  match accepted_line_repo_hash_for_cwd (Option.value (J.as_string cwd) ~default:"") with
  | Some hash -> J.str hash
  | None -> J.Null

let current_runtime_metadata_json () = current_runtime_metadata ()

let product_event_batches_json ~events ~products =
  let tp = make_thread_products () in
  (match products with
   | J.Obj fields ->
       List.iter
         (fun (thread_id, product) ->
           thread_products_register tp thread_id (J.as_string product))
         fields
   | _ -> ());
  J.arr
    (List.map
       (fun (product, batch) ->
         J.obj
           [ ( "product_sku",
               match product with Some sku -> J.str sku | None -> J.Null );
             ("events", J.arr batch) ])
       (product_event_batches
          (match events with J.Arr xs -> xs | _ -> [])
          tp))
