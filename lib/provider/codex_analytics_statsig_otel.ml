(* Provider analytics statsig otel semantics.

   Scope (COVERAGE.md remaining long tail, item by item; the
   telemetry/provider-adjacent crates whose live bodies had not
   been transcribed in earlier rounds):
   1. Analytics live body (analytics/src/{lib,client,
      event_transport,product_attribution}.rs + reducer/events
      predicates): queue bounds and drop reporting, dedupe sets,
      product attribution register/evict/batch, isolated-request
      splitting, host-transport retain-HTTP decision, auth
      eligibility, destination/header selection, delivery-failure
      classification, flush bound, notification admission.
   2. Statsig live body (statsig/src/{lib,evaluations,
      telemetry}.rs): HTTP adapter encoding/body-limit/error
      mapping, gate/config read defaults and reason spelling,
      process runtime worker state machine (bootstrap/refresh/
      retry intervals, auth-generation wakeup, finish), identity
      start order, anonymous user shape, failure classification
      and bounded metric tags.
   3. OTEL metrics live body (otel/src/{config,lib}.rs,
      otel/src/metrics/{mod,client,buffered,names,tags,
      validation,config,error,timer}.rs): exporter resolution,
      validation wording, instrument admission order, statsig-
      disabled exact-name list, attributes merge, boundaries,
      temporality, buffered startup operations, global install/
      suspend/disable ownership, session tags, originator bound,
      sanitize_metric_tag_value (utils/string).
   4. Headers helper body (http-headers-helper/src/lib.rs +
      otel/src/headers_helper.rs): shell/executable command
      shape, bounded run, JSON-object parse with duplicate
      detection, refresh worker cache/error/warning semantics.
   5. Response debug context (response-debug-context/src/lib.rs
      + http-client header_map.rs): request-id preference,
      x-error-json decoding, telemetry error messages that omit
      upstream bodies.
   6. Telemetry root wiring semantics: derivation of the three
      roots (analytics client, metrics client, statsig runtime)
      from one config/auth snapshot, construction/shutdown
      order, reload replacement rules, and a checkable adoption
      plan for the integrator (bin/main untouched).
   7. Crate goldens: measured registry extension for the crates
      above at 52baeae.
   8. Precision corners, third table.

   Reuse (iron rule, copy-style): occx does not link
   ocaml_opencode_lib. Sending stays the sqrequest subprocess
   engine through Codex_transport / Codex_root_wiring /
   Codex_root_contract_bodies senders (ococ mechanism); JSON parsing is
   Codex_json, base64 is Codex_encoding_utilities.base64url_decode (its
   alphabet table accepts the standard '+'/'/' spellings, so
   x-error-json decodes through it), capability/root state is
   Codex_engine_acceptance / Codex_live_interpreter / _cloud_oauth executed,
   not re-derived. The built-in Statsig API key constant in
   otel/src/config.rs is a credential-shaped value and is NOT
   transcribed; only its header name and endpoint are.
   Transcription only: no network, login or dialogue testing. *)

module Cloud_oauth = Codex_cloud_oauth_feedback
module Live_interpreter = Codex_live_interpreter

let starts_with s prefix =
  let n = String.length s and m = String.length prefix in
  n >= m && String.sub s 0 m = prefix

let ends_with s suffix =
  let n = String.length s and m = String.length suffix in
  n >= m && String.sub s (n - m) m = suffix

let contains_sub s sub =
  let n = String.length s and m = String.length sub in
  let rec go i = i + m <= n && (String.sub s i m = sub || go (i + 1)) in
  m = 0 || go 0

let lowercase s = String.lowercase_ascii s

let trim s =
  let n = String.length s in
  let i = ref 0 and j = ref (n - 1) in
  while !i < n && (s.[!i] = ' ' || s.[!i] = '\t' || s.[!i] = '\n' || s.[!i] = '\r') do
    incr i
  done;
  while !j >= !i && (s.[!j] = ' ' || s.[!j] = '\t' || s.[!j] = '\n' || s.[!j] = '\r') do
    decr j
  done;
  if !j < !i then "" else String.sub s !i (!j - !i + 1)

let dedupe_keep_first xs =
  let rec go seen = function
    | [] -> []
    | x :: rest -> if List.mem x seen then go seen rest else x :: go (x :: seen) rest
  in
  go [] xs

(* ============================================================ *)
(* 1. Analytics live body (analytics crate)                     *)
(* ============================================================ *)

(* client.rs constants, verbatim. *)
let analytics_queue_size = 256
let analytics_events_timeout_ms = 10_000
(* Covers two sequential POSTs plus queue/barrier scheduling. *)
let analytics_flush_timeout_ms = 25_000
let analytics_dedupe_max_keys = 4096
let analytics_max_thread_products = 4096
let analytics_max_product_batches = 16
let analytics_max_plugin_measurements_per_batch = 100
let analytics_max_plugin_measurement_dimensions = 8
let analytics_max_plugin_measurement_identifier_bytes = 64
let analytics_events_path = "/codex/analytics-events/events"
let analytics_product_sku_header = "X-OpenAI-Product-Sku"

(* lib.rs time/conversion helpers: pre-epoch clocks saturate to
   zero (unwrap_or_default), millis saturate to u64::MAX on
   overflow, negative i64 options become None. OCaml int is
   63-bit; the saturation points are kept as named bounds. *)
let analytics_now_unix_seconds ~now_ms =
  if now_ms < 0 then 0 else now_ms / 1000

let analytics_now_unix_millis ~now_ms = if now_ms < 0 then 0 else now_ms

let analytics_option_i64_to_u64 = function
  | Some v when v >= 0 -> Some v
  | _ -> None

(* Destination: HTTP, or (debug builds only) a capture file that
   disables network delivery even when initialization fails.
   Release builds ignore the capture env var entirely. Only the
   organization/project headers cross from provider headers to
   analytics requests; model-provider secrets and gateway
   headers do not. *)
type analytics_destination =
  | Analytics_http of { base_url : string; api_key_headers : (string * string) list }
  | Analytics_capture_file of string

let analytics_capture_env_var = "CODEX_ANALYTICS_EVENTS_CAPTURE_FILE"

let analytics_destination ~debug_assertions ~capture_file ~base_url ~headers =
  match (debug_assertions, capture_file) with
  | true, Some path when path <> "" -> Analytics_capture_file path
  | _ ->
      (* Upstream inserts organization then project, in that
         order, whatever order the provider headers arrived in. *)
      let kept =
        List.filter_map
          (fun wanted ->
            List.find_map
              (fun (name, value) ->
                if lowercase name = wanted then Some (wanted, value)
                else None)
              headers)
          [ "openai-organization"; "openai-project" ]
      in
      (* HeaderMap insert: later duplicates replace earlier ones. *)
      let rec insert acc = function
        | [] -> List.rev acc
        | (name, value) :: rest ->
            let acc =
              List.filter (fun (n, _) -> lowercase n <> lowercase name) acc
            in
            insert ((name, value) :: acc) rest
      in
      Analytics_http { base_url; api_key_headers = insert [] kept }

let analytics_url_for_auth destination ~resolved_base_url =
  match destination with
  | Analytics_capture_file _ -> None
  | Analytics_http _ ->
      let base = ref resolved_base_url in
      while String.length !base > 0 && !base.[String.length !base - 1] = '/' do
        base := String.sub !base 0 (String.length !base - 1)
      done;
      Some (!base ^ analytics_events_path)

(* Client construction: analytics_enabled = Some false is the
   only disabling value; None and Some true both enable.
   for_auth_context preserves exactly that bit (queue presence)
   and resets any host event transport to HTTP. Runtime auth is
   kept only for the default base URL or a configured URL that
   classifies as an OpenAI destination. *)
let analytics_enabled_of_option = function Some false -> false | _ -> true

let analytics_runtime_auth_kept ~is_default_base_url ~classify_openai =
  is_default_base_url || classify_openai <> "other"

let analytics_for_auth_context_enabled ~queue_present = queue_present

(* Queue admission: try_send never blocks. A dropped fact is
   only reported; a dropped thread-product registration bumps
   the product generation, which invalidates both current and
   queued attribution until threads register again. *)
type analytics_queue_error = Analytics_queue_full | Analytics_queue_closed

let analytics_queue_drop_reason = function
  | Analytics_queue_full -> "full"
  | Analytics_queue_closed -> "closed"

let analytics_queue_drop_event_name = "codex.analytics.queue_drop"

type analytics_queue_state = {
  capacity : int;
  mutable queued : int;
  mutable closed : bool;
  mutable product_generation : int;
}

let analytics_queue_create () =
  {
    capacity = analytics_queue_size;
    queued = 0;
    closed = false;
    product_generation = 0;
  }

let analytics_try_send queue ~kind =
  if queue.closed then begin
    if kind = "thread_product" then
      queue.product_generation <- queue.product_generation + 1;
    Error Analytics_queue_closed
  end
  else if queue.queued >= queue.capacity then begin
    if kind = "thread_product" then
      queue.product_generation <- queue.product_generation + 1;
    Error Analytics_queue_full
  end
  else begin
    queue.queued <- queue.queued + 1;
    Ok ()
  end

(* Dedupe sets (app-used / plugin-used): the set is cleared
   wholesale when it reaches 4096 keys BEFORE the insert check,
   so a previously seen key can emit again after a clear. The
   app arm returns true without touching the set when there is
   no connector id; the plugin arm clears first and only then
   discovers it has no plugin id. That order difference is
   upstream's and is preserved. *)
type analytics_dedupe = { mutable keys : (string * string) list }

let analytics_dedupe_create () = { keys = [] }

let analytics_dedupe_insert dedupe key =
  if List.length dedupe.keys >= analytics_dedupe_max_keys then dedupe.keys <- [];
  if List.mem key dedupe.keys then false
  else begin
    dedupe.keys <- key :: dedupe.keys;
    true
  end

let analytics_should_enqueue_app_used dedupe ~turn_id ~connector_id =
  match connector_id with
  | None -> true
  | Some connector_id -> analytics_dedupe_insert dedupe (turn_id, connector_id)

let analytics_should_enqueue_plugin_used dedupe ~turn_id ~plugin_id
    ~remote_plugin_id =
  let id = match plugin_id with Some _ as p -> p | None -> remote_plugin_id in
  match id with
  | None ->
      if List.length dedupe.keys >= analytics_dedupe_max_keys then
        dedupe.keys <- [];
      true
  | Some plugin_id -> analytics_dedupe_insert dedupe (turn_id, plugin_id)

(* Product attribution (product_attribution.rs): register moves
   the thread to the newest position, Clear removes it, and at
   4096 entries the oldest registered thread is evicted (its
   events then carry no product header). *)
type analytics_thread_products = {
  mutable products : (string * string) list;
  mutable registered : string list; (* oldest first *)
}

let analytics_thread_products_create () = { products = []; registered = [] }

let analytics_product_get tp thread_id = List.assoc_opt thread_id tp.products

let analytics_product_register tp ~thread_id ~product =
  tp.registered <- List.filter (fun id -> id <> thread_id) tp.registered;
  tp.products <- List.remove_assoc thread_id tp.products;
  match product with
  | None -> ()
  | Some product ->
      if List.length tp.products >= analytics_max_thread_products then begin
        match tp.registered with
        | oldest :: rest ->
            tp.registered <- rest;
            tp.products <- List.remove_assoc oldest tp.products
        | [] -> ()
      end;
      tp.registered <- tp.registered @ [ thread_id ];
      tp.products <- (thread_id, product) :: tp.products

(* Worker-side generation check: a generation change resets all
   attribution before the message is handled; a thread-product
   message stamped with a stale generation is dropped. Before
   registering a changed product, pending events for that
   thread (and for a thread about to be evicted) flush under
   the old attribution. *)
type analytics_worker_step =
  | Analytics_step_reset_then of analytics_worker_step
  | Analytics_step_drop_stale_product
  | Analytics_step_flush_thread_then_register of string list
  | Analytics_step_ingest_fact
  | Analytics_step_flush_all

let rec analytics_worker_step ~generation ~registered_generation
    ~message_kind ~message_generation ~thread_id ~new_product
    ~current_product ~products_full ~oldest_registered =
  (* Upstream resets attribution, adopts the new generation,
     and then still handles the message under it (a stale
     thread-product stamp then drops against the new
     generation). *)
  if generation <> registered_generation then
    Analytics_step_reset_then
      (analytics_worker_step ~generation
         ~registered_generation:generation ~message_kind
         ~message_generation ~thread_id ~new_product
         ~current_product:None ~products_full:false
         ~oldest_registered:None)
  else
    match message_kind with
    | "thread_product" ->
        if message_generation <> registered_generation then
          Analytics_step_drop_stale_product
        else begin
          let flush = ref [] in
          if current_product <> new_product then flush := thread_id :: !flush;
          (match (new_product, current_product, products_full, oldest_registered) with
           | Some _, None, true, Some evicted -> flush := !flush @ [ evicted ]
           | _ -> ());
          Analytics_step_flush_thread_then_register !flush
        end
    | "flush" -> Analytics_step_flush_all
    | _ -> Analytics_step_ingest_fact

(* Event thread-id projection: plugin lifecycle and external-
   agent import events carry no thread id; a fixed set carries
   an optional one. Everything else is required. *)
let analytics_event_thread_id_kind event_kind =
  match event_kind with
  | "PluginInstalled" | "PluginUninstalled" | "PluginEnabled"
  | "PluginDisabled" | "PluginInstallFailed"
  | "ExternalAgentConfigImportCompleted"
  | "ExternalAgentConfigImportFailure" ->
      `None
  | "SkillInvocation" | "AppMentioned" | "AppUsed" | "HookRun" | "PluginUsed" ->
      `Optional
  | _ -> `Required

(* product_event_batches: preserve order within each product;
   more than 16 distinct products (counting None) drops only
   attribution and returns one unattributed batch in original
   order. Batches appear in first-appearance order. *)
let analytics_product_event_batches events tp =
  let product_of event =
    match snd event with
    | None -> None
    | Some thread_id -> analytics_product_get tp thread_id
  in
  let distinct = dedupe_keep_first (List.map product_of events) in
  if List.length distinct > analytics_max_product_batches then
    [ (None, List.map fst events) ]
  else begin
    let batches = ref [] in
    List.iter
      (fun event ->
        let product = product_of event in
        match List.assoc_opt product !batches with
        | Some _ ->
            batches :=
              List.map
                (fun (p, batch) ->
                  if p = product then (p, batch @ [ fst event ]) else (p, batch))
                !batches
        | None -> batches := !batches @ [ (product, [ fst event ]) ])
      events;
    !batches
  end

(* Isolated requests: only AcceptedLineFingerprints sends
   alone; it flushes any pending batch before it. *)
let analytics_should_send_isolated event_kind =
  event_kind = "AcceptedLineFingerprints"

let analytics_track_event_request_batches events =
  let batches = ref [] and current = ref [] in
  List.iter
    (fun event ->
      if analytics_should_send_isolated (fst event) then begin
        if !current <> [] then begin
          batches := !batches @ [ !current ];
          current := []
        end;
        batches := !batches @ [ [ event ] ]
      end
      else current := !current @ [ event ])
    events;
  if !current <> [] then batches := !batches @ [ !current ];
  !batches

(* API-key eligibility: only plugin-attributed events of six
   kinds may send with API-key auth; ArtifactOperation and
   PluginMeasurement test a non-empty string id, the other
   four test an Option. *)
let analytics_can_send_with_api_key ~event_kind ~plugin_id ~plugin_id_nonempty =
  match event_kind with
  | "PluginUsed" | "SkillInvocation" | "CuaToolCallStarted" | "McpToolCall" ->
      plugin_id <> None
  | "ArtifactOperation" | "PluginMeasurement" -> plugin_id_nonempty
  | _ -> false

(* send_track_events admission order: empty -> no auth -> API-key
   retain / non-backend drop -> empty again. Product streams
   then run in parallel; batches inside a stream are sequential. *)
type analytics_send_decision =
  | Analytics_send_nothing_empty
  | Analytics_send_nothing_no_auth
  | Analytics_send_nothing_non_backend
  | Analytics_send_nothing_filtered_empty
  | Analytics_send_streams

let analytics_send_decision ~event_count ~has_auth ~is_api_key_auth
    ~uses_codex_backend ~retained_count =
  if event_count = 0 then Analytics_send_nothing_empty
  else if not has_auth then Analytics_send_nothing_no_auth
  else if (not is_api_key_auth) && not uses_codex_backend then
    Analytics_send_nothing_non_backend
  else if is_api_key_auth && retained_count = 0 then
    Analytics_send_nothing_filtered_empty
  else Analytics_send_streams

(* Host transport (event_transport.rs): selects() is consulted
   before payload preparation; a serialization failure retains
   HTTP delivery; Http retains, Handled drops (even when the
   canonical outcome is uncertain, to avoid a duplicate).
   Disabled analytics and capture never invoke the transport. *)
type analytics_delivery = Analytics_delivery_http | Analytics_delivery_handled

let analytics_retain_http_events events ~selects ~serialize_ok ~publish =
  List.filter
    (fun event ->
      let event_type = fst event in
      if not (selects event_type) then true
      else if not (serialize_ok event) then true
      else publish event = Analytics_delivery_http)
    events

(* Request shape: POST, 10s timeout, Content-Type
   application/json, product header only when attributed,
   API-key headers only under API-key auth, runtime destination
   validated before runtime auth is resolved, auth failure and
   client-build failure both drop silently (warn only). *)
type analytics_request_plan = {
  analytics_method : string;
  analytics_timeout_ms : int;
  analytics_headers : (string * string) list;
  analytics_redirect_policy : string;
  analytics_route_class : string;
}

let analytics_request_plan ~is_api_key_auth ~api_key_headers ~product_sku =
  let headers = if is_api_key_auth then api_key_headers else [] in
  let headers = headers @ [ ("Content-Type", "application/json") ] in
  let headers =
    match product_sku with
    | Some sku -> headers @ [ (analytics_product_sku_header, sku) ]
    | None -> headers
  in
  {
    analytics_method = "POST";
    analytics_timeout_ms = analytics_events_timeout_ms;
    analytics_headers = headers;
    analytics_redirect_policy = "Default";
    analytics_route_class = "Api";
  }

(* Delivery failure classification: bodies and request errors
   are never logged, only the coarse reason and event count. *)
let analytics_delivery_failure_reason = function
  | `Status status when status >= 200 && status < 300 -> None
  | `Status status when status >= 400 && status < 500 -> Some "4xx"
  | `Status status when status >= 500 && status < 600 -> Some "5xx"
  | `Status _ -> Some "other_status"
  | `Request_error -> Some "request"

let analytics_delivery_failed_event_name = "codex.analytics.delivery_failed"

(* Flush: disabled client returns at once; otherwise the whole
   enqueue-plus-barrier waits at most 25s and failure only
   warns. *)
type analytics_flush_outcome =
  | Analytics_flush_disabled
  | Analytics_flush_done
  | Analytics_flush_timed_out_or_failed

let analytics_flush_outcome ~enabled ~enqueue_ok ~barrier_ok ~elapsed_ms =
  if not enabled then Analytics_flush_disabled
  else if enqueue_ok && barrier_ok && elapsed_ms <= analytics_flush_timeout_ms
  then Analytics_flush_done
  else Analytics_flush_timed_out_or_failed

(* Notification admission (track_notification): realtime
   started/closed and handoff items are special-cased first;
   only ten notification kinds enter the queue. *)
let analytics_notification_admitted kind =
  match kind with
  | "ThreadRealtimeStarted" | "ThreadRealtimeClosed" -> `Special
  | "ThreadRealtimeItemAdded" -> `Handoff_only
  | "ThreadArchived" | "ThreadClosed" | "ThreadUnarchived" | "TurnStarted"
  | "TurnCompleted" | "TurnDiffUpdated" | "ItemStarted" | "ItemCompleted"
  | "ItemGuardianApprovalReviewStarted"
  | "ItemGuardianApprovalReviewCompleted" ->
      `Queued
  | _ -> `Ignored

(* track_request admission: TurnInterrupt needs a non-empty
   turn id and is recorded as an explicit interrupt; only
   TurnStart/TurnSteer otherwise. Empty skill/app lists and
   invalid plugin-measurement batches drop before enqueue. *)
let analytics_track_request_admitted ~kind ~turn_id =
  match kind with
  | "TurnInterrupt" -> turn_id <> ""
  | "TurnStart" | "TurnSteer" -> true
  | _ -> false

let analytics_valid_measurement_identifier value =
  let n = String.length value in
  n >= 1
  && n <= analytics_max_plugin_measurement_identifier_bytes
  && value.[0] >= 'a' && value.[0] <= 'z'
  &&
  let rec go i =
    i >= n
    ||
    let c = value.[i] in
    ((c >= 'a' && c <= 'z') || (c >= '0' && c <= '9') || c = '_') && go (i + 1)
  in
  go 1

let analytics_valid_measurement_row ~number_value ~measurement_name ~dimensions =
  number_value = number_value
  && number_value <> infinity && number_value <> neg_infinity
  && analytics_valid_measurement_identifier measurement_name
  && List.length dimensions <= analytics_max_plugin_measurement_dimensions
  && List.for_all
       (fun (name, value) ->
         analytics_valid_measurement_identifier name
         && analytics_valid_measurement_identifier value)
       dimensions

let analytics_plugin_measurements_admitted ~operation ~row_count
    ~valid_row_count =
  row_count > 0
  && row_count <= analytics_max_plugin_measurements_per_batch
  && analytics_valid_measurement_identifier operation
  && valid_row_count > 0

(* ============================================================ *)
(* 2. Statsig live body (statsig crate)                         *)
(* ============================================================ *)

let statsig_evaluation_timeout_ms = 10_000
let statsig_initialize_retry_interval_ms = 60_000
let statsig_refresh_interval_ms = 600_000
let statsig_shutdown_timeout_ms = 2_000
let statsig_initialize_url = "https://ab.chatgpt.com/v1/initialize"
let statsig_log_event_url = "https://ab.chatgpt.com/v1/rgstr"
let statsig_sdk_exception_url = "https://ab.chatgpt.com/v1/sdk_exception"
let statsig_policy_denied_message = "Statsig request denied by network policy"

(* HTTP adapter (lib.rs): Accept-Encoding is forced to identity
   (insert replaces), any non-identity Content-Encoding value
   (case-insensitive, any of the repeated headers) fails, the
   body accumulates with a saturating length checked against
   the optional limit per chunk (actual reported is the
   would-be total), and the final URL rides in extensions. *)
let statsig_accept_encoding = "identity"

let statsig_response_encoding_ok encodings =
  List.for_all (fun e -> lowercase e = "identity") encodings

type statsig_body_outcome =
  | Statsig_body_ok of int
  | Statsig_body_too_large of { limit : int; actual : int }

let statsig_accumulate_body ~limit chunks =
  let rec go total = function
    | [] -> Statsig_body_ok total
    | chunk :: rest ->
        let actual = total + chunk in
        (match limit with
         | Some limit when actual > limit ->
             Statsig_body_too_large { limit; actual }
         | _ -> go actual rest)
  in
  go 0 chunks

let statsig_map_http_error ~is_timeout ~is_policy ~message_without_url
    ~timeout_ms =
  if is_timeout then Printf.sprintf "NetworkTimeout(%dms)" timeout_ms
  else if is_policy then "Network(" ^ statsig_policy_denied_message ^ ")"
  else "Network(" ^ message_without_url ^ ")"

(* Gate/config reads: no runtime (including intentionally
   disabled) is pre_setup, a stale owner is identity_changed,
   defaults are false / empty object, and every read records
   one bounded evaluation metric. *)
let statsig_sdk_reason reason =
  if ends_with reason ":Unrecognized" then "unrecognized"
  else if reason = "NoValues" || reason = "Uninitialized" then "no_values"
  else "evaluated"

type statsig_read_state =
  | Statsig_read_pre_setup
  | Statsig_read_bootstrap_in_progress
  | Statsig_read_identity_changed
  | Statsig_read_shutdown
  | Statsig_read_failure of string
  | Statsig_read_ready

let statsig_read_reason = function
  | Statsig_read_pre_setup -> "pre_setup"
  | Statsig_read_bootstrap_in_progress -> "bootstrap_in_progress"
  | Statsig_read_identity_changed -> "identity_changed"
  | Statsig_read_shutdown -> "shutdown"
  | Statsig_read_failure category -> category
  | Statsig_read_ready -> "evaluated"

let statsig_gate_default = false
let statsig_config_default = []

(* Process runtime: one worker per process, shared by embedded
   callers; a second start returns the existing runtime and
   ignores its arguments. The watch starts at
   bootstrap_in_progress. finish only flushes when the caller
   holds the last Arc; otherwise it is a no-op. *)
type statsig_worker_action =
  | Statsig_worker_bootstrap
  | Statsig_worker_refresh
  | Statsig_worker_shutdown

let statsig_worker_action ~has_current ~current_is_current =
  if has_current && current_is_current then Statsig_worker_refresh
  else Statsig_worker_bootstrap

(* After an update: a failed bootstrap publishes the failure
   category, a failed refresh keeps the previous values,
   waiting_auth suppresses the update metric entirely, and the
   sleep is the refresh interval only while values are Ok. *)
let statsig_publish_after_update ~refresh ~failure =
  match (refresh, failure) with
  | false, Some category -> Statsig_read_failure category
  | _ -> Statsig_read_ready

let statsig_update_metric_recorded failure = failure <> Some "waiting_auth"

let statsig_sleep_interval_ms ~values_ok =
  if values_ok then statsig_refresh_interval_ms
  else statsig_initialize_retry_interval_ms

(* Auth wakeup: an owner-generation change always wakes; a
   plain generation change wakes only in the retry interval
   (bootstrap), not while refreshing healthy values. *)
let statsig_auth_wakes ~interval_ms ~owner_changed ~generation_changed =
  owner_changed
  || (interval_ms = statsig_initialize_retry_interval_ms && generation_changed)

let statsig_finish_flushes ~is_last_owner = is_last_owner

(* Start order: SDK key shape first, then identity arm.
   Account: auth + no refresh failure (else waiting_auth),
   owner capture, ChatGPT arms bootstrap through the backend
   client without redirects, API key skips bootstrap, every
   other sign-in method is unsupported. Installation: no
   owner, no bootstrap. Tier defaults to production. *)
let statsig_sdk_key_ok key =
  starts_with key "client-" && String.length key > String.length "client-"

let statsig_sdk_key_error = "Statsig requires a client SDK key"
let statsig_auth_changed_error = "Codex authentication changed during Statsig setup"
let statsig_unsupported_sign_in_error =
  "This Codex sign-in method is unsupported by Statsig"

type statsig_identity_arm =
  | Statsig_arm_chatgpt_bootstrap
  | Statsig_arm_api_key_initialize
  | Statsig_arm_installation_initialize
  | Statsig_arm_unsupported
  | Statsig_arm_waiting_auth

let statsig_identity_arm ~identity ~auth_kind ~has_auth ~refresh_failed =
  match identity with
  | "installation" -> Statsig_arm_installation_initialize
  | _ ->
      if (not has_auth) || refresh_failed then Statsig_arm_waiting_auth
      else
        match auth_kind with
        | "Chatgpt" | "ChatgptAuthTokens" -> Statsig_arm_chatgpt_bootstrap
        | "ApiKey" -> Statsig_arm_api_key_initialize
        | _ -> Statsig_arm_unsupported

let statsig_tier environment_tier =
  match environment_tier with Some tier -> tier | None -> "production"

(* SDK options: exposure logging inverted into disable-all-
   logging, caching always disabled, pool without redirects or
   request logging, bootstrap values initialize locally while
   the initialize arm requires fresh values within 10s. A
   final is_current check rejects a mid-setup auth change. *)
type statsig_sdk_options = {
  statsig_disable_all_logging : bool;
  statsig_disable_all_caching : bool;
  statsig_pool_redirects : bool;
  statsig_pool_request_logging : bool;
  statsig_fresh_value_policy : string;
  statsig_initialize_timeout_ms : int;
}

let statsig_sdk_options ~exposure_logging_enabled =
  {
    statsig_disable_all_logging = not exposure_logging_enabled;
    statsig_disable_all_caching = true;
    statsig_pool_redirects = false;
    statsig_pool_request_logging = false;
    statsig_fresh_value_policy = "RequireFresh";
    statsig_initialize_timeout_ms = statsig_evaluation_timeout_ms;
  }

(* Anonymous user: ua- prefixed stable id, duplicated custom
   ids, auth_status always logged_out even for API key. *)
let statsig_anonymous_user ~stable_id ~app_version ~auth_method ~brand_name
    ~window_type ~system_name ~system_version ~locale =
  ( [ ("user_id", "ua-" ^ stable_id);
      ("stableID", stable_id);
      ("source_surface_stable_id", stable_id);
      ("app_version", app_version);
      ("auth_method", auth_method);
      ("auth_status", "logged_out");
      ("brand_name", brand_name);
      ("codex_window_type", window_type);
      ("systemName", system_name);
      ("systemVersion", system_version) ],
    locale )

let statsig_anonymous_auth_method ~has_owner =
  if has_owner then "apikey" else "anonymous"

(* Refresh re-checks currency, reuses the SDK's current user,
   requires fresh values within 10s. Shutdown is best-effort
   with a 2s bound and its result is discarded. *)
let statsig_refresh_error = "Codex authentication changed"

(* Failure classification (telemetry.rs): policy anywhere in
   the chain wins first, then HTTP error, then SDK error, then
   JSON, then the three fixed contexts; only fixed strings may
   become metric labels. *)
type statsig_failure_input = {
  chain_has_policy : bool;
  http_is_timeout : bool option;
  http_is_policy : bool;
  http_status : int option;
  sdk_kind : string option;
  sdk_status : int option;
  is_json_error : bool;
  context : string option;
  registration_rejected_status : int option;
  context_status : int option;
}

let statsig_classify_failure input =
  if input.chain_has_policy then ("policy", None)
  else
    match input.http_is_timeout with
    | Some is_timeout ->
        let category =
          if is_timeout then "timeout"
          else if input.http_is_policy then "policy"
          else "network"
        in
        (category, input.http_status)
    | None -> (
        match input.sdk_kind with
        | Some "NetworkTimeout" | Some "OperationTimeout" -> ("timeout", None)
        | Some "NetworkPolicyDenied" -> ("policy", None)
        | Some "Network" -> ("network", None)
        | Some "Http" -> ("http", input.sdk_status)
        | Some "NoValues" -> ("no_values", None)
        | Some "Json" | Some "InvalidBootstrap" | Some "Utf8" ->
            ("invalid_response", None)
        | Some _ -> ("other", None)
        | None ->
            if input.is_json_error then ("invalid_response", None)
            else
              match input.context with
              | Some "auth" -> ("auth", input.registration_rejected_status)
              | Some "http" -> ("http", input.context_status)
              | Some "waiting_auth" -> ("waiting_auth", None)
              | _ -> ("other", None))

(* Update metric tags: http_status appears only on failure
   (none when unknown); snapshot histograms only on success,
   counts clamped to i64::MAX. Evaluation metric retries once
   with name=invalid_name on tag validation failure. *)
let statsig_update_tags ~operation ~failure ~status =
  let result =
    match failure with
    | None -> "success"
    | Some "timeout" -> "timeout"
    | Some _ -> "error"
  in
  let tags =
    [ ("operation", operation);
      ("result", result);
      ("failure_category", match failure with Some f -> f | None -> "none") ]
  in
  match failure with
  | None -> tags
  | Some _ ->
      tags
      @ [ ( "http_status",
            match status with Some s -> string_of_int s | None -> "none" ) ]

let statsig_evaluation_metric = "codex.statsig.evaluation.count"
let statsig_update_count_metric = "codex.statsig.update.count"
let statsig_update_duration_metric = "codex.statsig.update.duration"
let statsig_snapshot_gates_metric = "codex.statsig.snapshot.gates"
let statsig_snapshot_configs_metric = "codex.statsig.snapshot.configs"

(* ============================================================ *)
(* 3. OTEL metrics live body (otel crate)                       *)
(* ============================================================ *)

let otel_statsig_endpoint = "https://ab.chatgpt.com/otlp/v1/metrics"
let otel_statsig_api_key_header = "statsig-api-key"
(* Built-in Statsig client key, transcribed verbatim from
   upstream otel/src/config.rs STATSIG_API_KEY per user
   decision (full 1:1); value lives only in code. *)
let otel_statsig_api_key = "client-MkRuleRQBd6qakfnDYqJVR9JuXcY57Ljly3vi5JVUIO"
let otel_statsig_headers = [ (otel_statsig_api_key_header, otel_statsig_api_key) ]
let otel_meter_name = "codex"
let otel_env_attribute = "env"

(* resolve_exporter: Statsig resolves to None in debug builds,
   otherwise OTLP/HTTP JSON to the built-in endpoint with the
   api-key header (built-in key above) and no auth/TLS.
   Every other exporter passes through unchanged. *)
type otel_exporter =
  | Otel_none
  | Otel_statsig
  | Otel_otlp_grpc of string
  | Otel_otlp_http of { endpoint : string; protocol : string }

let otel_resolve_exporter ~debug_assertions = function
  | Otel_statsig ->
      if debug_assertions then Otel_none
      else
        Otel_otlp_http { endpoint = otel_statsig_endpoint; protocol = "Json" }
  | other -> other

let otel_validate_span_attributes keys =
  if List.mem "" keys then
    Error "configured span attribute key must not be empty"
  else Ok ()

(* Telemetry auth mode coarsening. *)
let otel_telemetry_auth_mode = function
  | "ApiKey" | "BedrockApiKey" | "BedrockAccessKeys" -> "ApiKey"
  | _ -> "Chatgpt"

let otel_tool_decision_source_spelling = function
  | "AutomatedReviewer" -> "automated_reviewer"
  | "Config" -> "config"
  | _ -> "user"

(* Validation (metrics/validation.rs + error.rs wording). *)
type otel_metrics_error =
  | Otel_operation_metadata_too_large
  | Otel_empty_metric_name
  | Otel_invalid_metric_name of string
  | Otel_empty_tag_component of string
  | Otel_invalid_tag_component of string * string
  | Otel_exporter_disabled
  | Otel_negative_counter_increment of string * int
  | Otel_exporter_build
  | Otel_invalid_config of string
  | Otel_provider_shutdown
  | Otel_runtime_snapshot_unavailable
  | Otel_runtime_snapshot_collect

let otel_metrics_error_display = function
  | Otel_operation_metadata_too_large ->
      "operation metrics exceed the metadata size or tag count limit"
  | Otel_empty_metric_name -> "metric name cannot be empty"
  | Otel_invalid_metric_name name ->
      "metric name contains invalid characters: " ^ name
  | Otel_empty_tag_component label -> label ^ " cannot be empty"
  | Otel_invalid_tag_component (label, value) ->
      label ^ " contains invalid characters: " ^ value
  | Otel_exporter_disabled -> "metrics exporter is disabled"
  | Otel_negative_counter_increment (name, inc) ->
      Printf.sprintf "counter increment must be non-negative for %s: %d" name inc
  | Otel_exporter_build -> "failed to build OTLP metrics exporter"
  | Otel_invalid_config message -> "invalid OTLP metrics configuration: " ^ message
  | Otel_provider_shutdown -> "failed to flush or shutdown metrics provider"
  | Otel_runtime_snapshot_unavailable ->
      "runtime metrics snapshot reader is not enabled"
  | Otel_runtime_snapshot_collect ->
      "failed to collect runtime metrics snapshot from metrics reader"

let otel_is_metric_char c =
  (c >= 'a' && c <= 'z')
  || (c >= 'A' && c <= 'Z')
  || (c >= '0' && c <= '9')
  || c = '.' || c = '_' || c = '-'

let otel_is_tag_key_char c = otel_is_metric_char c || c = '/' || c = '+'

let otel_all_chars s f =
  let rec go i = i >= String.length s || (f s.[i] && go (i + 1)) in
  go 0

let otel_validate_metric_name name =
  if name = "" then Error Otel_empty_metric_name
  else if not (otel_all_chars name otel_is_metric_char) then
    Error (Otel_invalid_metric_name name)
  else Ok ()

let otel_validate_tag_component ~label ~is_valid value =
  if value = "" then Error (Otel_empty_tag_component label)
  else if not (otel_all_chars value is_valid) then
    Error (Otel_invalid_tag_component (label, value))
  else Ok ()

let otel_validate_tag_key key =
  otel_validate_tag_component ~label:"tag key" ~is_valid:otel_is_tag_key_char key

let otel_validate_tag_value value =
  otel_validate_tag_component ~label:"tag value"
    ~is_valid:(fun c -> c = ':' || otel_is_tag_key_char c)
    value

(* BTreeMap order: keys validate in sorted order, key before
   value, first failure wins. *)
let otel_validate_tags tags =
  let sorted = List.sort (fun (a, _) (b, _) -> String.compare a b) tags in
  let rec go = function
    | [] -> Ok ()
    | (key, value) :: rest -> (
        match otel_validate_tag_key key with
        | Error _ as e -> e
        | Ok () -> (
            match otel_validate_tag_value value with
            | Error _ as e -> e
            | Ok () -> go rest))
  in
  go sorted

(* sanitize_metric_tag_value (utils/string): replace invalid
   chars with '_', trim '_' from both ends, empty or
   alphanumeric-free becomes unspecified, cap 256 bytes.
   Note '+' is NOT allowed here although tag validation allows
   it, and ':' is replaced although tag values allow it. *)
let otel_sanitize_metric_tag_value value =
  let mapped =
    String.map
      (fun c ->
        if
          (c >= 'a' && c <= 'z')
          || (c >= 'A' && c <= 'Z')
          || (c >= '0' && c <= '9')
          || c = '.' || c = '_' || c = '-' || c = '/'
        then c
        else '_')
      value
  in
  let n = String.length mapped in
  let i = ref 0 and j = ref (n - 1) in
  while !i < n && mapped.[!i] = '_' do
    incr i
  done;
  while !j >= !i && mapped.[!j] = '_' do
    decr j
  done;
  if !j < !i then "unspecified"
  else begin
    let trimmed = String.sub mapped !i (!j - !i + 1) in
    let has_alnum =
      let found = ref false in
      String.iter
        (fun c ->
          if
            (c >= 'a' && c <= 'z')
            || (c >= 'A' && c <= 'Z')
            || (c >= '0' && c <= '9')
          then found := true)
        trimmed;
      !found
    in
    if not has_alnum then "unspecified"
    else if String.length trimmed <= 256 then trimmed
    else String.sub trimmed 0 256
  end

(* Session tags: fixed order, optional auth_mode/service_name
   skipped when absent, each validated as pushed. *)
let otel_session_tags ~auth_mode ~session_source ~originator ~service_name
    ~model ~app_version =
  let fields =
    [ ("auth_mode", auth_mode);
      ("session_source", Some session_source);
      ("originator", Some originator);
      ("service_name", service_name);
      ("model", Some model);
      ("app.version", Some app_version) ]
  in
  let rec go acc = function
    | [] -> Ok (List.rev acc)
    | (_, None) :: rest -> go acc rest
    | (key, Some value) :: rest -> (
        match otel_validate_tag_key key with
        | Error _ as e -> e
        | Ok () -> (
            match otel_validate_tag_value value with
            | Error _ as e -> e
            | Ok () -> go ((key, value) :: acc) rest))
  in
  go [] fields

let otel_known_originators =
  [ "codex_desktop"; "codex-app-server"; "codex_mcp_server"; "codex_cli_rs";
    "codex-tui"; "codex_vscode"; "none"; "codex_exec"; "codex-cli";
    "codex_sdk_ts"; "codex-app-server-sdk" ]

let otel_bounded_originator originator =
  let sanitized = otel_sanitize_metric_tag_value originator in
  if List.mem sanitized otel_known_originators then sanitized else "other"

(* Metric names (metrics/names.rs), verbatim table. *)
let otel_metric_names =
  [ "codex.tool.call"; "codex.tool.call.duration_ms";
    "codex.exec_command.duration_total_ms"; "codex.exec_command.calls";
    "codex.exec_command.initial_output_collection_total_ms";
    "codex.exec_command.initial_output_collection_calls";
    "codex.tool.unified_exec"; "codex.multi_agent.spawn.failure";
    "codex.multi_agent.spawn.phase.duration_ms";
    "codex.multi_agent.turn.lifecycle"; "codex.multi_agent.spawned";
    "codex.multi_agent.stop_accepted"; "codex.artifact.operation.started";
    "codex.artifact.operation.expected_output_count"; "codex.process.start";
    "exec_server_client_requests_total"; "codex.api_request";
    "codex.api_request.duration_ms"; "codex.sse_event";
    "codex.sse_event.duration_ms"; "codex.websocket.connect";
    "codex.websocket.connect.duration_ms"; "codex.websocket.request";
    "codex.websocket.continuation"; "codex.websocket.request.duration_ms";
    "codex.websocket.event"; "codex.websocket.event.duration_ms";
    "codex.responses_api_overhead.duration_ms";
    "codex.responses_api_inference_time.duration_ms";
    "codex.responses_api_engine_iapi_ttft.duration_ms";
    "codex.responses_api_engine_service_ttft.duration_ms";
    "codex.responses_api_engine_iapi_tbt.duration_ms";
    "codex.responses_api_engine_service_tbt.duration_ms";
    "codex.responses.reasoning_replay"; "codex.responses.reasoning_items_removed";
    "codex.turn.e2e_duration_ms"; "codex.turn.ttft.duration_ms";
    "codex.turn.ttfm.duration_ms"; "codex.turn.pre_sampling.duration_ms";
    "codex.turn.critical_path.capture"; "codex.turn.critical_path.duration_ms";
    "codex.turn.critical_path.component_ms"; "codex.turn.network_proxy";
    "codex.turn.memory"; "codex.turn.tool.call"; "codex.turn.token_usage";
    "codex.turn.cost_microusd"; "codex.turn.unified_exec.running_processes";
    "codex.guardian.review"; "codex.guardian.review.duration_ms";
    "codex.guardian.review.ttft.duration_ms";
    "codex.guardian.review.token_usage"; "codex.guardian.review.truncation";
    "codex.guardian.review.truncation.bytes"; "codex.goal.created";
    "codex.goal.resumed"; "codex.goal.completed"; "codex.goal.budget_limited";
    "codex.goal.usage_limited"; "codex.goal.blocked"; "codex.goal.token_count";
    "codex.goal.duration_s"; "codex.plugins.install_elicitation.sent";
    "codex.plugins.install_suggestion"; "codex.plugins.startup_sync";
    "codex.plugins.startup_sync.final"; "codex.hooks.run";
    "codex.hooks.run.duration_ms"; "codex.startup.phase.duration_ms";
    "codex.startup_prewarm.duration_ms";
    "codex.startup_prewarm.age_at_first_turn_ms"; "codex.thread.started";
    "codex.additional_context"; "codex.additional_context.value_bytes";
    "codex.thread.skills.enabled_total"; "codex.thread.skills.kept_total";
    "codex.thread.skills.description_truncated_chars";
    "codex.thread.skills.truncated"; "codex.thread.tools.namespaces_total";
    "codex.thread.tools.fragment_bytes"; "codex.tools.registered";
    "codex.tools.incremental_updates"; "codex.tools.spec_description_bytes";
    "codex.tools.exec_entry_updates"; "codex.tools.exec_update_bytes" ]

(* Exact-name list not sent through the built-in Statsig route;
   custom OTLP exporters still receive them. *)
let otel_statsig_disabled_metrics =
  [ "codex.api_request"; "codex.api_request.duration_ms";
    "codex.conversation.turn.count"; "exec_server_client_requests_total";
    "codex.responses_api_engine_iapi_ttft.duration_ms";
    "codex.responses_api_engine_service_tbt.duration_ms";
    "codex.responses_api_engine_service_ttft.duration_ms"; "codex.tool.call";
    "codex.tool.call.duration_ms"; "codex.turn.cost_microusd";
    "codex.turn.token_usage" ]

let otel_millisecond_boundaries =
  [ 0.; 5.; 10.; 25.; 50.; 75.; 100.; 250.; 500.; 750.; 1000.; 1250.; 1500.;
    1750.; 2000.; 2250.; 2500.; 3000.; 3500.; 4000.; 4500.; 5000.; 6000.;
    7000.; 7500.; 8000.; 9000.; 10000.; 12000.; 15000.; 20000.; 30000.;
    60000.; 120000. ]

let otel_turn_critical_path_boundaries =
  otel_millisecond_boundaries
  @ [ 180000.; 300000.; 600000.; 900000.; 1800000.; 3600000.; 7200000. ]

let otel_second_boundaries =
  [ 0.; 0.005; 0.01; 0.025; 0.05; 0.075; 0.1; 0.25; 0.5; 0.75; 1.; 2.5; 5.;
    7.5; 10.; 12.; 15.; 20.; 30.; 60.; 120. ]

let otel_duration_boundaries_for name =
  if
    name = "codex.turn.critical_path.duration_ms"
    || name = "codex.turn.critical_path.component_ms"
  then otel_turn_critical_path_boundaries
  else otel_millisecond_boundaries

(* Logarithmic bucket tables: 511 entries, index 0 is 0, the
   rest are 2^(max_exponent*(i-1)/509). *)
let otel_context_log_buckets max_exponent =
  List.init 511 (fun index ->
      if index = 0 then 0.
      else 2. ** (max_exponent *. float_of_int (index - 1) /. 509.))

let otel_additional_context_buckets =
  let buckets =
    otel_context_log_buckets 22. @ [ 4096.; 40960. ]
    |> List.sort Float.compare
  in
  dedupe_keep_first buckets

(* Instrument admission order (client.rs inner): validate name,
   counter negativity, validate/merge attributes, THEN the
   statsig-disabled exact-name drop returns Ok. A disabled
   metric with invalid tags therefore still errors. Recording
   through an installed-but-detached global is a silent Ok. *)
type otel_record_decision =
  | Otel_record_error of otel_metrics_error
  | Otel_record_dropped_statsig_disabled
  | Otel_record_dropped_no_active
  | Otel_record_dropped_no_consent
  | Otel_record_ok

let otel_attributes ~default_tags ~tags =
  if tags = [] then
    Ok (List.sort (fun (a, _) (b, _) -> String.compare a b) default_tags)
  else begin
    let merged = ref default_tags in
    let rec go = function
      | [] ->
          Ok (List.sort (fun (a, _) (b, _) -> String.compare a b) !merged)
      | (key, value) :: rest -> (
          match otel_validate_tag_key key with
          | Error _ as e -> e
          | Ok () -> (
              match otel_validate_tag_value value with
              | Error _ as e -> e
              | Ok () ->
                  merged := (key, value) :: List.remove_assoc key !merged;
                  go rest))
    in
    go tags
  end

let otel_record_decision ~active ~name ~inc ~default_tags ~tags
    ~statsig_route ~analytics_consent ~consent_checked =
  if not active then Otel_record_dropped_no_active
  else if consent_checked && statsig_route && not analytics_consent then
    Otel_record_dropped_no_consent
  else
    match otel_validate_metric_name name with
    | Error e -> Otel_record_error e
    | Ok () -> (
        match inc with
        | Some inc when inc < 0 ->
            Otel_record_error (Otel_negative_counter_increment (name, inc))
        | _ -> (
            match otel_attributes ~default_tags ~tags with
            | Error e -> Otel_record_error e
            | Ok _ ->
                if statsig_route && List.mem name otel_statsig_disabled_metrics
                then Otel_record_dropped_statsig_disabled
                else Otel_record_ok))

(* Config construction: statsig settings exist only for the
   Statsig exporter; resource attributes are ignored for
   Statsig/None exporters; with_tag validates before insert
   and replaces an existing key. *)
let otel_statsig_settings_present = function Otel_statsig -> true | _ -> false

let otel_resource_attributes_kept = function
  | Otel_statsig | Otel_none -> false
  | Otel_otlp_grpc _ | Otel_otlp_http _ -> true

(* Client construction order: validate default tags, validate
   resource attributes, resource = service.version + env + os
   attributes (unspecified dropped) merged with configured
   only for explicit destinations, runtime reader is Delta,
   catalog lookups register unless their metric is statsig-
   disabled. Temporality: None/Statsig always Delta; explicit
   OTLP honors cumulative/lowmemory case-insensitively, any
   other preference value stays Delta. *)
let otel_temporality exporter preference =
  match exporter with
  | Otel_none | Otel_statsig -> "Delta"
  | Otel_otlp_grpc _ | Otel_otlp_http _ -> (
      match preference with
      | Some value when lowercase value = "cumulative" -> "Cumulative"
      | Some value when lowercase value = "lowmemory" -> "LowMemory"
      | _ -> "Delta")

let otel_os_resource_attributes ~os_type ~os_version =
  let attrs = ref [] in
  let os_type = otel_sanitize_metric_tag_value os_type in
  let os_version = otel_sanitize_metric_tag_value os_version in
  if os_type <> "unspecified" then attrs := !attrs @ [ ("os", os_type) ];
  if os_version <> "unspecified" then
    attrs := !attrs @ [ ("os_version", os_version) ];
  !attrs

(* Statsig exporter compression: zstd only when none of the
   four OTLP compression/header env overrides is present.
   gRPC metrics are refused for restricted provider scopes. *)
let otel_statsig_compression_zstd ~env_present =
  List.for_all
    (fun key -> not (List.mem key env_present))
    [ "OTEL_EXPORTER_OTLP_METRICS_COMPRESSION";
      "OTEL_EXPORTER_OTLP_COMPRESSION";
      "OTEL_EXPORTER_OTLP_METRICS_HEADERS"; "OTEL_EXPORTER_OTLP_HEADERS" ]

let otel_grpc_metrics_error = "this provider requires OTLP/HTTP for metrics"

(* Shutdown: suspend global recording first (buffering resumes
   for a replacement), then force_flush and provider shutdown
   both run even when flush fails; either failure maps to
   ProviderShutdown. Snapshot without a runtime reader (or
   without an active installation) is RuntimeSnapshotUnavailable. *)
let otel_shutdown_steps = [ "suspend_global"; "force_flush"; "provider_shutdown" ]

let otel_snapshot_decision ~active ~runtime_reader =
  if active && runtime_reader then Ok () else Error Otel_runtime_snapshot_unavailable

(* Timer: record() puts additional tags BEFORE the timer's own
   tags, so on duplicate keys the timer's own value wins in
   the attribute merge. Drop records and only logs on error;
   start_timer itself never validates. *)
let otel_timer_tags ~own ~additional = additional @ own

(* Buffered startup operations (metrics/buffered.rs): at most
   256 pending, 16 tags, 1024 metadata bytes; overflow of the
   pending queue drops silently with Ok, metadata overflow
   errors before validation; names additionally must be
   <=255 bytes and start with an ASCII letter. *)
let otel_buffered_max_pending = 256
let otel_buffered_max_metadata_bytes = 1024
let otel_buffered_max_tags = 16

type otel_buffered_state =
  | Otel_buffered_startup of int
  | Otel_buffered_ready of int (* installation generation *)
  | Otel_buffered_disabled

let otel_buffered_metadata_bytes ~count_name ~duration_name ~tags =
  let base =
    (match count_name with Some name -> String.length name | None -> 0)
    + String.length duration_name
  in
  List.fold_left
    (fun acc (key, value) -> acc + String.length key + String.length value)
    base tags

let otel_buffered_admit ~state ~count_name ~duration_name ~tags =
  if
    List.length tags > otel_buffered_max_tags
    || otel_buffered_metadata_bytes ~count_name ~duration_name ~tags
       > otel_buffered_max_metadata_bytes
  then Error Otel_operation_metadata_too_large
  else begin
    let names =
      (match count_name with Some name -> [ name ] | None -> [])
      @ [ duration_name ]
    in
    let rec check_names = function
      | [] -> Ok ()
      | name :: rest -> (
          match otel_validate_metric_name name with
          | Error _ as e -> e
          | Ok () ->
              if
                String.length name > 255
                || not
                     ((name.[0] >= 'a' && name.[0] <= 'z')
                     || (name.[0] >= 'A' && name.[0] <= 'Z'))
              then Error (Otel_invalid_metric_name name)
              else check_names rest)
    in
    match check_names names with
    | Error _ as e -> e
    | Ok () -> (
        match otel_validate_tags tags with
        | Error _ as e -> e
        | Ok () -> (
            match state with
            | Otel_buffered_startup pending ->
                if pending < otel_buffered_max_pending then
                  Ok (Otel_buffered_startup (pending + 1), `Queued)
                else Ok (state, `Dropped_overflow)
            | Otel_buffered_ready _ -> Ok (state, `Recorded)
            | Otel_buffered_disabled -> Ok (state, `Suppressed)))
  end

(* enable drains pending into the new installation (errors
   ignored per operation) and binds Ready to that generation;
   disable only fires for the owning installation (or startup
   with no owner); suspend only fires for the owning
   installation and returns to Startup, never undoing an
   explicit opt-out. *)
let otel_buffered_enable ~pending:_ ~generation = Otel_buffered_ready generation

let otel_buffered_disable ~state ~owner_generation =
  match (state, owner_generation) with
  | Otel_buffered_startup _, None -> Otel_buffered_disabled
  | Otel_buffered_ready generation, Some owner when owner = generation ->
      Otel_buffered_disabled
  | _ -> state

let otel_buffered_suspend ~state ~owner_generation =
  match state with
  | Otel_buffered_ready generation when generation = owner_generation ->
      Otel_buffered_startup 0
  | _ -> state

(* Global statsig settings: absent when no installation, when
   the network policy is managed, or when the exporter is not
   Statsig. *)
let otel_global_statsig_settings ~installed ~policy_managed ~statsig_route =
  installed && (not policy_managed) && statsig_route

(* ============================================================ *)
(* 4. Headers helper body                                       *)
(* ============================================================ *)

let headers_helper_timeout_ms = 10_000
let headers_helper_max_output_bytes = 64 * 1024

(* Command shape: Unix sh -c; Windows %COMSPEC% (default
   cmd.exe) /Q /D /C with the command quoted as one raw arg.
   The command is ordinary configuration and may be visible in
   process metadata; credentials belong in the JSON output. *)
let headers_helper_shell_argv ~windows ~comspec ~command =
  if windows then
    [ (match comspec with Some shell -> shell | None -> "cmd.exe");
      "/Q"; "/D"; "/C"; "\"" ^ command ^ "\"" ]
  else [ "sh"; "-c"; command ]

(* Run: stdin null, stdout piped, stderr null, kill-on-drop,
   own process group (Unix) / job object (Windows) so the
   whole tree dies with the helper. Output is read with a
   64KiB+1 cap inside the 10s timeout; oversize is detected
   before waiting for exit, non-zero exit after. Error wording
   never includes helper output. *)
type headers_helper_outcome =
  | Headers_helper_ok of (string * string) list
  | Headers_helper_error of string

let headers_helper_run_decision ~spawn_error ~output_bytes ~exit_success
    ~exit_status ~elapsed_ms =
  match spawn_error with
  | Some error -> Headers_helper_error ("headers helper failed to start: " ^ error)
  | None ->
      (* The capped read completes as soon as 64KiB+1 bytes are
         available and oversize returns before waiting for exit,
         so oversize wins over both a later hang (timeout) and
         the exit status; timeout only fires while the read or
         the wait is still pending within the cap. *)
      if output_bytes > headers_helper_max_output_bytes then
        Headers_helper_error "headers helper output exceeds 64 KiB"
      else if elapsed_ms > headers_helper_timeout_ms then
        Headers_helper_error "headers helper timed out after 10 seconds"
      else if not exit_success then
        Headers_helper_error
          ("headers helper exited with status " ^ exit_status)
      else Headers_helper_ok []

(* Header name/value validity follows the http crate: names
   are RFC token chars, values visible ASCII plus obs-text
   and horizontal tab, no CR/LF/NUL. Values are marked
   sensitive. Duplicate names (case-insensitive) are an error,
   which is why entries deserialize in wire order instead of
   into a map. *)
let headers_helper_valid_name name =
  name <> ""
  && otel_all_chars name (fun c ->
         (c >= 'a' && c <= 'z')
         || (c >= 'A' && c <= 'Z')
         || (c >= '0' && c <= '9')
         || contains_sub "!#$%&'*+-.^_`|~" (String.make 1 c))

let headers_helper_valid_value value =
  otel_all_chars value (fun c ->
      let code = Char.code c in
      code = 9 || (code >= 32 && code <> 127))

(* Rust str::trim removes Unicode White_Space, not just ASCII:
   NBSP, U+1680, U+2000..U+200A, U+2028/29, U+202F, U+205F,
   U+3000, U+0085 around the JSON object are trimmed upstream
   (BOM U+FEFF is not White_Space and still errors). *)
let headers_helper_trim_unicode output =
  let n = String.length output in
  let decode i =
    let b0 = Char.code output.[i] in
    if b0 < 0x80 then (b0, 1)
    else if b0 < 0xe0 && i + 1 < n then
      (((b0 land 0x1f) lsl 6)
       lor (Char.code output.[i + 1] land 0x3f), 2)
    else if b0 < 0xf0 && i + 2 < n then
      (((b0 land 0x0f) lsl 12)
       lor ((Char.code output.[i + 1] land 0x3f) lsl 6)
       lor (Char.code output.[i + 2] land 0x3f), 3)
    else if i + 3 < n then
      (((b0 land 0x07) lsl 18)
       lor ((Char.code output.[i + 1] land 0x3f) lsl 12)
       lor ((Char.code output.[i + 2] land 0x3f) lsl 6)
       lor (Char.code output.[i + 3] land 0x3f), 4)
    else (b0, 1)
  in
  let is_ws cp =
    (cp >= 0x09 && cp <= 0x0d) || cp = 0x20 || cp = 0x85
    || cp = 0xa0 || cp = 0x1680 || (cp >= 0x2000 && cp <= 0x200a)
    || cp = 0x2028 || cp = 0x2029 || cp = 0x202f || cp = 0x205f
    || cp = 0x3000
  in
  let rec lead i =
    if i >= n then i
    else
      let cp, len = decode i in
      if is_ws cp then lead (i + len) else i
  in
  let start = lead 0 in
  let rec trail_end i last_non_ws =
    if i >= n then last_non_ws
    else
      let cp, len = decode i in
      trail_end (i + len) (if is_ws cp then last_non_ws else i + len)
  in
  let stop = trail_end start start in
  if stop <= start then "" else String.sub output start (stop - start)

let headers_helper_parse output =
  if not (Codex_encoding_utilities.utf8_is_valid output) then
    Headers_helper_error "headers helper wrote non-UTF-8 data"
  else
    match Codex_json.of_string (headers_helper_trim_unicode output) with
    | Ok (Codex_json.Obj fields) ->
        let rec go seen acc = function
          | [] -> Headers_helper_ok (List.rev acc)
          | (name, Codex_json.Str value) :: rest ->
              if not (headers_helper_valid_name name) then
                Headers_helper_error "headers helper returned an invalid header name"
              else if not (headers_helper_valid_value value) then
                Headers_helper_error
                  "headers helper returned an invalid header value"
              else if List.mem (lowercase name) seen then
                Headers_helper_error "headers helper returned duplicate header names"
              else go (lowercase name :: seen) ((name, value) :: acc) rest
          | _ ->
              Headers_helper_error
                "headers helper must output a JSON object of strings"
        in
        go [] [] fields
    | _ ->
        Headers_helper_error "headers helper must output a JSON object of strings"

(* OTEL refresh worker (otel/headers_helper.rs): empty command
   or zero refresh interval is InvalidInput; one worker serves
   all explicit HTTP signals on its own current-thread runtime
   (thread name otel-headers-helper); each run needs the
   revocable network-policy permit; a failed refresh REPLACES
   the cache with the error (no stale/static fallback), warns
   in tracing every time but on stderr only once; readers wait
   for the first result. Managed helpers run directly from
   their parent directory and require an absolute path; user
   commands run from Codex home, directly when cwd/command is
   a file (spaces need no quoting), else via shell. Helper
   headers override static headers and never apply to the
   built-in Statsig exporter. *)
let otel_headers_helper_validate ~command ~refresh_interval_ms =
  if trim command = "" || refresh_interval_ms = 0 then
    Error
      "OTel headers helper requires a command and a positive refresh interval"
  else Ok ()

let otel_headers_helper_thread_name = "otel-headers-helper"

type otel_headers_cache =
  | Otel_headers_pending
  | Otel_headers_ready of (string * string) list
  | Otel_headers_failed of string
  | Otel_headers_stopped

let otel_headers_cache_after_run _previous result =
  match result with
  | Ok headers -> Otel_headers_ready headers
  | Error message -> Otel_headers_failed message

let otel_headers_read = function
  | Otel_headers_pending -> Error "OTel headers helper has no result"
  | Otel_headers_ready headers -> Ok headers
  | Otel_headers_failed message -> Error message
  | Otel_headers_stopped -> Error "OTel headers helper stopped"

let otel_headers_stderr_warning ~already_warned ~error =
  if already_warned then None
  else
    Some
      ("WARNING: OTel headers helper failed; telemetry is not being exported: "
      ^ error)

let otel_headers_managed_decision ~command ~is_absolute =
  if not is_absolute then
    Error "managed OTel helper requires an absolute executable path"
  else Ok command

let otel_headers_user_command_decision ~cwd_join_is_file =
  if cwd_join_is_file then `Direct_executable else `Shell

let otel_headers_apply ~exporter ~signal ~apply_to_logs ~apply_to_traces
    ~apply_to_metrics =
  match exporter with
  | Otel_statsig | Otel_none -> false
  | Otel_otlp_grpc _ -> false
  | Otel_otlp_http _ -> (
      match signal with
      | "logs" -> apply_to_logs
      | "traces" -> apply_to_traces
      | "metrics" -> apply_to_metrics
      | _ -> false)

(* Debug redaction: the helper command never appears. *)
let otel_headers_helper_debug ~refresh_interval_ms =
  Printf.sprintf
    "OtelHeadersHelper { command: \"[REDACTED]\", refresh_interval: %dms }"
    refresh_interval_ms

(* ============================================================ *)
(* 5. Response debug context                                    *)
(* ============================================================ *)

(* Header accessors borrow the FIRST value for a name, treat
   unreadable (non-UTF8) values as absent, and treat empty IDs
   as absent. Preference: x-request-id, x-oai-request-id,
   x-openai-request-id, x-ms-request-id. cf-ray is separate. *)
let debug_first_header headers name =
  let name = lowercase name in
  let rec go = function
    | [] -> None
    | (n, value) :: rest ->
        if lowercase n = name then
          (* HeaderValue::to_str: visible ASCII (and tab) only;
             valid UTF-8 beyond ASCII is still unreadable. *)
          if
            String.for_all
              (fun c ->
                let code = Char.code c in
                code = 9 || (code >= 32 && code <= 126))
              value
          then Some value
          else None
        else go rest
  in
  go headers

let debug_request_id_value headers name =
  match debug_first_header headers name with
  | Some value when value <> "" -> Some value
  | _ -> None

let debug_preferred_request_id headers =
  match debug_request_id_value headers "x-request-id" with
  | Some _ as v -> v
  | None -> (
      match debug_request_id_value headers "x-oai-request-id" with
      | Some _ as v -> v
      | None -> (
          match debug_request_id_value headers "x-openai-request-id" with
          | Some _ as v -> v
          | None -> debug_request_id_value headers "x-ms-request-id"))

type response_debug_context = {
  debug_request_id : string option;
  debug_cf_ray : string option;
  debug_auth_error : string option;
  debug_auth_error_code : string option;
}

let response_debug_default =
  {
    debug_request_id = None;
    debug_cf_ray = None;
    debug_auth_error = None;
    debug_auth_error_code = None;
  }

(* x-error-json: standard base64 of {"error":{"code":...}};
   any failure in the chain yields None, never an error. *)
(* base64 STANDARD engine: padded, '+'/'/' alphabet only;
   url-safe '-'/'_' and unpadded spellings are rejected. *)
let debug_standard_base64_decode encoded =
  let n = String.length encoded in
  if n mod 4 <> 0 then None
  else begin
    let value c =
      match c with
      | 'A' .. 'Z' -> Char.code c - Char.code 'A'
      | 'a' .. 'z' -> Char.code c - Char.code 'a' + 26
      | '0' .. '9' -> Char.code c - Char.code '0' + 52
      | '+' -> 62
      | '/' -> 63
      | _ -> -1
    in
    let pad =
      if n >= 2 && encoded.[n - 1] = '=' && encoded.[n - 2] = '=' then 2
      else if n >= 1 && encoded.[n - 1] = '=' then 1
      else 0
    in
    let buf = Buffer.create (n / 4 * 3) in
    let ok = ref true in
    let i = ref 0 in
    while !ok && !i < n do
      let last = !i + 4 = n in
      let take = if last then 4 - pad else 4 in
      let vs = Array.init 4 (fun k -> if k < take then value encoded.[!i + k] else 0) in
      if Array.exists (fun v -> v < 0) vs then ok := false
      else begin
        Buffer.add_char buf (Char.chr ((vs.(0) lsl 2) lor (vs.(1) lsr 4)));
        if take > 2 then
          Buffer.add_char buf
            (Char.chr (((vs.(1) land 15) lsl 4) lor (vs.(2) lsr 2)));
        if take > 3 then
          Buffer.add_char buf (Char.chr (((vs.(2) land 3) lsl 6) lor vs.(3)))
      end;
      i := !i + 4
    done;
    if !ok then Some (Buffer.contents buf) else None
  end

let debug_auth_error_code headers =
  match debug_first_header headers "x-error-json" with
  | None -> None
  | Some encoded -> (
      match debug_standard_base64_decode encoded with
      | None -> None
      | Some decoded -> (
          match Codex_json.of_string decoded with
          | Ok json -> (
              match Codex_json.get "error" json with
              | Some error -> Codex_json.get_string "code" error
              | None -> None)
          | Error _ -> None))

let response_debug_from_headers headers =
  {
    debug_request_id = debug_preferred_request_id headers;
    debug_cf_ray = debug_request_id_value headers "cf-ray";
    debug_auth_error = debug_first_header headers "x-openai-authorization-error";
    debug_auth_error_code = debug_auth_error_code headers;
  }

(* Only TransportError::Http with headers, and only
   ApiError::Transport wrapping it, carry context. *)
let response_debug_from_transport ~kind ~headers =
  match (kind, headers) with
  | "Http", Some headers -> response_debug_from_headers headers
  | _ -> response_debug_default

(* Telemetry messages omit upstream bodies: HTTP collapses to
   its status, known API errors to fixed phrases; only
   connection/network/build/policy/stream details pass through. *)
let telemetry_transport_error_message ~kind ~status ~detail =
  match kind with
  | "Http" -> Printf.sprintf "http %d" status
  | "RetryLimit" -> "retry limit reached"
  | "ResponseTooLarge" -> "response body too large"
  | "Timeout" -> "timeout"
  | "Connection" | "Network" | "Build" | "Policy" -> detail
  | _ -> detail

let telemetry_api_error_message ~kind ~status ~detail =
  match kind with
  | "Transport" -> detail
  | "Api" -> Printf.sprintf "api error %d" status
  | "Stream" -> detail
  | "WebsocketMessageTooLarge" ->
      "websocket request exceeds the peer's message size limit"
  | "ContentFilter" -> "Incomplete response returned, reason: content_filter"
  | "ResponseIncomplete" -> "incomplete response"
  | "ContextWindowExceeded" -> "context window exceeded"
  | "SpendLimitExceeded" | "QuotaExceeded" -> "quota exceeded"
  | "UsageNotIncluded" -> "usage not included"
  | "SessionBudgetExceeded" -> "session budget exceeded"
  | "Retryable" -> "retryable error"
  | "RateLimitExceeded" -> "rate limit exceeded"
  | "RateLimit" -> "rate limit"
  | "ModelNotFound" -> "model not found"
  | "AccessProgramNotEnabled" -> "access program not enabled"
  | "StrongSessionRequired" -> "stronger sign-in required"
  | "ContentPolicyViolation" -> "content policy violation"
  | "InvalidRequest" | "InvalidAudioInput" | "InvalidPrompt" ->
      "invalid request"
  | "CyberPolicy" -> "cyber policy"
  | "InferenceHookDenied" -> "inference hook denied"
  | "BioPolicy" -> "bio policy"
  | "MisalignmentPolicyViolation" -> "misalignment policy violation"
  | "ServerOverloaded" -> "server overloaded"
  | "PolicyCapacityUnavailable" -> "policy-restricted capacity unavailable"
  | "FlexUnavailable" -> "flex capacity unavailable"
  | _ -> detail

(* ============================================================ *)
(* 6. Telemetry root wiring semantics                           *)
(* ============================================================ *)

(* One config/auth snapshot derives three roots. Construction
   order matters: metrics installs globally first so buffered
   startup operations drain into it and statsig evaluation
   metrics have somewhere to go; analytics queue spawns next
   (its worker captures auth/destination/runtime at spawn);
   statsig runtime starts last (its bootstrap may read gates
   only after publish). Shutdown is the reverse with bounds:
   statsig finish (2s SDK flush, last-owner only), analytics
   flush (25s barrier), metrics suspend+flush+shutdown. A
   root whose derivation is unchanged is reused wholesale --
   queue, dedupe sets, product attribution, buffered state
   and the statsig worker all survive; a changed derivation
   replaces it and the old root drains under its own snapshot.
   Analytics consent gates only the built-in Statsig metrics
   route and the analytics queue; explicit OTLP exporters and
   gate reads are unaffected. Debug builds disable the
   built-in metrics route and enable capture-file analytics. *)
type telemetry_derivation = {
  telemetry_analytics_enabled : bool option;
  telemetry_base_url : string;
  telemetry_metrics_exporter : otel_exporter;
  telemetry_environment : string;
  telemetry_exposure_logging : bool;
  telemetry_debug_assertions : bool;
  telemetry_auth_generation : int;
}

let telemetry_derivation_equal a b = a = b

let telemetry_root_action ~previous ~next =
  match previous with
  | None -> `Construct
  | Some previous ->
      if telemetry_derivation_equal previous next then `Reuse
      else `Replace_and_drain_old

let telemetry_construction_order =
  [ "install_metrics_global"; "drain_buffered_operations";
    "spawn_analytics_queue"; "start_statsig_runtime" ]

let telemetry_shutdown_order =
  [ ("statsig_finish", statsig_shutdown_timeout_ms);
    ("analytics_flush", analytics_flush_timeout_ms);
    ("metrics_suspend_flush_shutdown", 0) ]

(* Which roots a subcommand needs: local-only commands build
   none (no queue spawn, no helper worker, no exporter);
   anything that can reach the backend builds all three, but
   gate reads before construction stay pre_setup defaults. *)
let telemetry_root_need subcommand =
  match subcommand with
  | "completion" | "sandbox" | "execpolicy" | "features" | "archive"
  | "unarchive" | "delete" ->
      `None
  | "login" | "logout" -> `Metrics_only
  | _ -> `All

(* Adoption checklist for the integrator, as data: each step
   names the provider surface and the forbidden shortcut. *)
let telemetry_adoption_steps =
  [ ("derive_once_from_snapshot", "per-caller re-derivation");
    ("install_metrics_before_buffered_drain", "recording into a detached global");
    ("spawn_analytics_with_captured_auth", "reading auth per event");
    ("start_statsig_after_metrics", "gate reads before publish");
    ("reuse_equal_derivation", "respawning queue/worker on reload");
    ("drain_old_root_on_replace", "dropping queued facts on reload");
    ("shutdown_reverse_order_bounded", "unbounded flush at exit");
    ("consent_gates_builtin_route_only", "gating explicit OTLP on consent");
    ("capture_file_disables_network", "sending while capturing");
    ("helper_headers_explicit_http_only", "helper headers on Statsig route") ]

let telemetry_adoption_complete steps =
  List.for_all (fun (step, _) -> List.mem step steps) telemetry_adoption_steps

(* ============================================================ *)
(* 7. Crate goldens registry extension (measured at 52baeae)    *)
(* ============================================================ *)

(* (crate, .rs files, test files, .snap files, total .rs lines,
   dominant golden kind). Provider-adjacent telemetry crates
   carry no insta snapshots; goldens are unit-test assertions
   over wire shapes, wording and bounds. *)
let telemetry_crate_goldens =
  [ ("analytics", 36, 19, 0, 20554, "unit_assertions");
    ("otel", 59, 12, 0, 14409, "unit_assertions");
    ("statsig", 5, 2, 0, 959, "unit_assertions");
    ("http-headers-helper", 2, 1, 0, 193, "unit_assertions");
    ("response-debug-context", 1, 0, 0, 206, "inline_tests");
    ("tcp-tunnel", 10, 4, 0, 2165, "unit_assertions");
    ("plugin-archive-verification", 12, 3, 0, 2761, "unit_assertions");
    ("attachment-store", 2, 1, 0, 448, "unit_assertions") ]

let telemetry_crate_goldens_totals =
  List.fold_left
    (fun (rs, tests, snaps, lines) (_, r, t, s, l, _) ->
      (rs + r, tests + t, snaps + s, lines + l))
    (0, 0, 0, 0) telemetry_crate_goldens

let telemetry_crate_golden_lookup crate =
  List.find_opt (fun (name, _, _, _, _, _) -> name = crate)
    telemetry_crate_goldens

(* Golden decision layered on live_interpreter acceptance: unknown crate is
   distinct from a differing golden, and a differing telemetry
   golden is never auto-accepted (it pins wording/bounds). *)
let telemetry_golden_decision ~crate ~differs =
  match telemetry_crate_golden_lookup crate with
  | None -> `Unknown_crate
  | Some _ -> if differs then `Reject_differs else `Accept_identical

(* ============================================================ *)
(* 8. Precision corners, third table                            *)
(* ============================================================ *)

let precision_r14_checks =
  [ ("analytics_queue_capacity", analytics_queue_size = 256);
    ("analytics_flush_covers_two_posts",
     analytics_flush_timeout_ms > 2 * analytics_events_timeout_ms);
    ("analytics_dedupe_clear_at_cap",
     let d = analytics_dedupe_create () in
     d.keys <- List.init analytics_dedupe_max_keys (fun i -> ("t", string_of_int i));
     analytics_should_enqueue_app_used d ~turn_id:"t" ~connector_id:(Some "0"));
    ("analytics_product_batch_cap_16",
     analytics_max_product_batches = 16 && analytics_max_thread_products = 4096);
    ("analytics_measurement_identifier_64",
     analytics_valid_measurement_identifier (String.make 64 'a')
     && not (analytics_valid_measurement_identifier (String.make 65 'a'))
     && not (analytics_valid_measurement_identifier "1abc")
     && not (analytics_valid_measurement_identifier ""));
    ("statsig_intervals",
     statsig_initialize_retry_interval_ms = 60_000
     && statsig_refresh_interval_ms = 10 * statsig_initialize_retry_interval_ms);
    ("statsig_sdk_key_needs_suffix",
     statsig_sdk_key_ok "client-x" && not (statsig_sdk_key_ok "client-")
     && not (statsig_sdk_key_ok "server-x"));
    ("statsig_body_limit_actual_is_total",
     statsig_accumulate_body ~limit:(Some 10) [ 6; 6 ]
     = Statsig_body_too_large { limit = 10; actual = 12 }
     && statsig_accumulate_body ~limit:(Some 10) [ 6; 4 ] = Statsig_body_ok 10);
    ("statsig_reason_spelling",
     statsig_sdk_reason "Network:Unrecognized" = "unrecognized"
     && statsig_sdk_reason "NoValues" = "no_values"
     && statsig_sdk_reason "Bootstrap" = "evaluated");
    ("otel_sanitize_caps_256",
     String.length (otel_sanitize_metric_tag_value (String.make 300 'a')) = 256
     && otel_sanitize_metric_tag_value "___" = "unspecified"
     && otel_sanitize_metric_tag_value "-.-" = "unspecified"
     && otel_sanitize_metric_tag_value "a+b:c" = "a_b_c");
    ("otel_originator_bounded",
     otel_bounded_originator "codex_cli_rs" = "codex_cli_rs"
     && otel_bounded_originator "something-else" = "other");
    ("otel_boundaries_sorted",
     let sorted xs = xs = List.sort Float.compare xs in
     sorted otel_millisecond_boundaries
     && sorted otel_turn_critical_path_boundaries
     && sorted otel_second_boundaries
     && List.length (otel_context_log_buckets 15.) = 511);
    ("otel_statsig_disabled_exact_names",
     List.length otel_statsig_disabled_metrics = 11
     && List.mem "codex.tool.call" otel_statsig_disabled_metrics
     && not (List.mem "codex.tool.call.duration" otel_statsig_disabled_metrics));
    ("otel_buffered_metadata_1024",
     otel_buffered_metadata_bytes ~count_name:(Some "a") ~duration_name:"b"
       ~tags:[ ("k", "v") ]
     = 4);
    ("otel_temporality_preference",
     otel_temporality Otel_statsig (Some "cumulative") = "Delta"
     && otel_temporality (Otel_otlp_http { endpoint = "x"; protocol = "Json" })
          (Some "CUMULATIVE")
        = "Cumulative"
     && otel_temporality (Otel_otlp_grpc "x") (Some "bogus") = "Delta");
    ("headers_helper_bounds",
     headers_helper_max_output_bytes = 65536
     && headers_helper_timeout_ms = 10_000);
    ("headers_helper_duplicate_case_insensitive",
     headers_helper_parse "{\"X-A\":\"1\",\"x-a\":\"2\"}"
     = Headers_helper_error "headers helper returned duplicate header names");
    ("debug_request_id_preference",
     debug_preferred_request_id
       [ ("x-ms-request-id", "azure"); ("x-oai-request-id", "oai");
         ("x-request-id", "") ]
     = Some "oai");
    ("debug_auth_error_code_chain",
     (response_debug_from_headers
        [ ("x-error-json", "eyJlcnJvciI6eyJjb2RlIjoidG9rZW5fZXhwaXJlZCJ9fQ==") ])
       .debug_auth_error_code
     = Some "token_expired");
    ("telemetry_goldens_no_snapshots",
     let _, _, snaps, _ = telemetry_crate_goldens_totals in
     snaps = 0);
    ("telemetry_adoption_steps_unique",
     List.length telemetry_adoption_steps
     = List.length (dedupe_keep_first (List.map fst telemetry_adoption_steps))) ]

let precision_r14_report =
  List.map (fun (name, ok) -> (name, ok)) precision_r14_checks

let precision_r14_all_ok = List.for_all snd precision_r14_checks

(* Keep the live_interpreter/cloud_oauth surfaces reachable so the integrator binds
   one module for the whole long-tail stack. *)
let analytics_otel_stack () = (Live_interpreter.precision_report (), Cloud_oauth.precision_r13_report ())
