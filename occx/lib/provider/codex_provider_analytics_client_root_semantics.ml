(* Completeness deepening round 10 (2026-12-24): analytics client /
   events root supply shallow surface, semantic 1:1 at 52baeae.

   Rounds 2-9 transcribed the analytics wire schema, reducer tables
   and the login/http root supply.  What the generic engine still
   only pinned in codex_provider_surface_telemetry (66 entries) and
   codex_provider_census_analytics (retain_http_events) was the
   AnalyticsEventsClient本体 itself: destination selection
   (ChatgptBaseUrl resolve, capture-file debug arm, api-key header
   allowlist), queue admission (fact/thread-product try_send, drop
   reporting, product-generation bump), the app/plugin-used dedupe
   sets, every track_* fact construction with its guard ladder
   (plugin measurements, empty invocations/mentions, response
   variant + serializability gate, guardian session-event
   conversion, collab started/completed pair, notification
   allowlist), the events.rs metadata constructors (artifact
   operation, guardian result without/from session, app/plugin/
   hook metadata, compaction/goal params, runtime metadata,
   subagent thread-started), facts build_track_events_context,
   reducer tracked_tool_item_id / normalize_path_for_skill_id,
   accepted-lines repo hash, analytics capture append, and
   event_transport retain_http_events.  Effectful sends, queue
   workers and git probes stay with the wiring modules; every
   decision those calls depend on is computed here over supplied
   state, with outcomes injected so the ladders are executable.
   Copy complete first; literals verbatim, embedded constants only
   in code.  Credential values never cross the JSON boundary:
   auth managers, runtime-auth slots and transports are
   presence/shape only.

   JSON boundary convention (as registered): registry entries carry
   no [self], so adapters run over the default enabled client
   (queue present, Default base URL, generation 0, empty dedupe
   sets, sends succeed) unless a parameter object carries a
   supplied ["client"] state or a ["queue_send_error"]
   ("full"/"closed") outcome.  A fact is
   {fact_variant, custom_variant?, input?/fields...} with upstream
   variant names verbatim; enum values ride as their variant name
   or serialized string, whichever the caller supplied. *)

module J = Codex_json
module S = Codex_provider_shallow_semantics


let starts_with prefix s =
  let lp = String.length prefix in
  String.length s >= lp && String.sub s 0 lp = prefix

let ends_with suffix s =
  let ls = String.length suffix and n = String.length s in
  n >= ls && String.sub s (n - ls) ls = suffix

let trim_end_matches s c =
  let n = ref (String.length s) in
  while !n > 0 && s.[!n - 1] = c do
    decr n
  done;
  String.sub s 0 !n

let trim_matches s c =
  let n = String.length s in
  let i = ref 0 in
  while !i < n && s.[!i] = c do
    incr i
  done;
  let j = ref (n - 1) in
  while !j >= !i && s.[!j] = c do
    decr j
  done;
  if !j < !i then "" else String.sub s !i (!j - !i + 1)

let split_once s sep =
  let n = String.length s and m = String.length sep in
  let rec go i =
    if i + m > n then None
    else if String.sub s i m = sep then
      Some (String.sub s 0 i, String.sub s (i + m) (n - i - m))
    else go (i + 1)
  in
  if m = 0 then None else go 0

let rsplit_once s sep =
  let n = String.length s and m = String.length sep in
  let rec go i =
    if i < 0 then None
    else if i + m <= n && String.sub s i m = sep then
      Some (String.sub s 0 i, String.sub s (i + m) (n - i - m))
    else go (i - 1)
  in
  if m = 0 then None else go (n - m)

let index_of_char s c =
  let rec go i =
    if i >= String.length s then None
    else if s.[i] = c then Some i
    else go (i + 1)
  in
  go 0

let opt_string_json = function Some s -> J.str s | None -> J.Null
let string_of_json = function J.Str s -> Some s | _ -> None
let string_or_empty j = Option.value (string_of_json j) ~default:""
let bool_of_json default = function J.Bool b -> b | _ -> default

let int64_of_json default = function
  | J.Num n -> Option.value (Int64.of_string_opt n) ~default
  | _ -> default

let field name j = J.get name j
let field_string name j = J.get_string name j
let field_or_null name j = Option.value (J.get name j) ~default:J.Null

let pick_fields names j =
  List.map (fun name -> (name, field_or_null name j)) names

let variant_of_json j =
  match J.get_string "variant" j with
  | Some v -> Some v
  | None -> (
      match J.get_string "type" j with
      | Some v -> Some v
      | None -> string_of_json j)


let analytics_events_queue_size = 256
let analytics_events_timeout_secs = 10
let analytics_events_flush_timeout_secs = 25
let analytics_event_dedupe_max_keys = 4096
let max_plugin_measurements_per_batch = 100
let max_plugin_measurement_dimensions = 8
let max_plugin_measurement_identifier_bytes = 64
let analytics_events_capture_file_env_var = "CODEX_ANALYTICS_EVENTS_CAPTURE_FILE"
let openai_organization_header = "openai-organization"
let openai_project_header = "openai-project"
let default_chatgpt_base_url = "https://chatgpt.com/backend-api/"
let fedramp_chatgpt_base_url = "https://gov.chatgpt.com/backend-api/"


type chatgpt_base_url = Base_default | Base_configured of string

let chatgpt_base_url_of_json j =
  match j with
  | J.Str url -> Base_configured url
  | J.Null -> Base_default
  | _ -> (
      match variant_of_json j with
      | Some "Configured" ->
          Base_configured (string_or_empty (field_or_null "url" j))
      | Some "Default" -> Base_default
      | _ -> (
          match field_string "url" j with
          | Some url -> Base_configured url
          | None -> Base_default))

let chatgpt_base_url_to_json = function
  | Base_default -> J.obj [ ("variant", J.str "Default") ]
  | Base_configured url ->
      J.obj [ ("variant", J.str "Configured"); ("url", J.str url) ]

(* ChatgptBaseUrl::resolve: configured wins; Default is the FedRAMP
   host only for api-key auth on a FedRAMP account. *)
let chatgpt_base_url_resolve base ~is_api_key_auth ~is_fedramp_account =
  match base with
  | Base_configured url -> url
  | Base_default when is_api_key_auth && is_fedramp_account ->
      fedramp_chatgpt_base_url
  | Base_default -> default_chatgpt_base_url

type analytics_destination =
  | Destination_http of {
      base_url : chatgpt_base_url;
      api_key_headers : (string * string) list;
    }
  | Destination_capture_file of { path : string }

(* from_base_url_and_capture_file: the capture arm exists only
   under debug_assertions; a failed initialize still returns the
   capture destination (network delivery stays disabled) with the
   verbatim error log line. *)
let destination_from_base_url_and_capture_file base capture_file
    ~debug_assertions ~capture_initialize_error =
  match (debug_assertions, capture_file) with
  | true, Some path ->
      let logs =
        (match capture_initialize_error with
         | Some err ->
             [ Printf.sprintf
                 "failed to initialize analytics event capture; network \
                  delivery remains disabled: %s"
                 err ]
         | None -> [])
        @ [ "analytics event capture enabled; network delivery is disabled" ]
      in
      (Destination_capture_file { path }, logs)
  | _ ->
      ( Destination_http { base_url = base; api_key_headers = [] },
        [] )

(* from_base_url: only the organization/project headers cross onto
   analytics requests; model-provider secrets and gateway headers
   do not.  Header lookup is case-insensitive, insertion keeps the
   canonical name. *)
let destination_from_base_url base headers ~debug_assertions ~capture_file
    ~capture_initialize_error =
  let destination, logs =
    destination_from_base_url_and_capture_file base capture_file
      ~debug_assertions ~capture_initialize_error
  in
  match destination with
  | Destination_capture_file _ -> (destination, logs)
  | Destination_http http ->
      let pick name =
        List.find_map
          (fun (k, v) ->
            if String.lowercase_ascii k = name then Some (name, v) else None)
          headers
      in
      let api_key_headers =
        List.filter_map pick
          [ openai_organization_header; openai_project_header ]
      in
      ( Destination_http { http with api_key_headers },
        logs )

(* url_for_auth: trim_end_matches('/') then the events path;
   capture destinations have no URL. *)
let destination_url_for_auth destination ~is_api_key_auth ~is_fedramp_account
    =
  match destination with
  | Destination_capture_file _ -> None
  | Destination_http { base_url; _ } ->
      let resolved =
        chatgpt_base_url_resolve base_url ~is_api_key_auth ~is_fedramp_account
      in
      Some (trim_end_matches resolved '/' ^ "/codex/analytics-events/events")

let destination_to_json = function
  | Destination_http { base_url; api_key_headers } ->
      J.obj
        [ ("kind", J.str "Http");
          ("base_url", chatgpt_base_url_to_json base_url);
          ( "api_key_headers",
            J.obj (List.map (fun (k, v) -> (k, J.str v)) api_key_headers) ) ]
  | Destination_capture_file { path } ->
      J.obj [ ("kind", J.str "CaptureFile"); ("path", J.str path) ]

let analytics_capture_file_from_env ~debug_assertions env_value =
  if not debug_assertions then None
  else
    match env_value with
    | Some value when value <> "" -> Some value
    | _ -> None


let open_capture_file_plan path =
  J.obj
    [ ("path", J.str path);
      ("create", J.bool true);
      ("append", J.bool true);
      ("mode", J.int 0o600) ]

(* append_payload: serialize, push '\n', open, write_all, flush.
   Serialization failure is InvalidData; the byte count and plan
   are the decision surface, the write stays with the wiring. *)
let append_payload_decision ~path ~payload ~serialize_error =
  match serialize_error with
  | Some err ->
      Error
        (J.obj
           [ ("kind", J.str "InvalidData"); ("message", J.str err) ])
  | None ->
      let line = J.to_string payload ^ "\n" in
      Ok
        (J.obj
           [ ("open", open_capture_file_plan path);
             ("bytes", J.int (String.length line));
             ("line", J.str line);
             ("flush", J.bool true) ])


type analytics_client = {
  queue_present : bool;
  destination : analytics_destination;
  runtime_auth_present : bool;
  event_transport_present : bool;
  product_generation : int64;
  app_used_emitted_keys : (string * string) list;
  plugin_used_emitted_keys : (string * string) list;
}

let client_default =
  { queue_present = true;
    destination =
      Destination_http { base_url = Base_default; api_key_headers = [] };
    runtime_auth_present = false;
    event_transport_present = false;
    product_generation = 0L;
    app_used_emitted_keys = [];
    plugin_used_emitted_keys = [] }

let keys_of_json j =
  match j with
  | J.Arr xs ->
      List.filter_map
        (function
          | J.Arr [ J.Str a; J.Str b ] -> Some (a, b)
          | J.Obj _ as o -> (
              match (J.get_string "turn_id" o, J.get_string "key" o) with
              | Some a, Some b -> Some (a, b)
              | _ -> None)
          | _ -> None)
        xs
  | _ -> []

let keys_to_json keys =
  J.arr (List.map (fun (a, b) -> J.arr [ J.str a; J.str b ]) keys)

let client_of_json j =
  match j with
  | J.Obj _ ->
      let destination =
        match field "destination" j with
        | Some d when J.get_string "kind" d = Some "CaptureFile" ->
            Destination_capture_file
              { path = string_or_empty (field_or_null "path" d) }
        | Some d ->
            Destination_http
              { base_url =
                  chatgpt_base_url_of_json (field_or_null "base_url" d);
                api_key_headers =
                  (match field "api_key_headers" d with
                   | Some (J.Obj fields) ->
                       List.filter_map
                         (fun (k, v) ->
                           Option.map (fun s -> (k, s)) (string_of_json v))
                         fields
                   | _ -> []) }
        | None -> client_default.destination
      in
      { queue_present =
          bool_of_json true (field_or_null "queue_present" j);
        destination;
        runtime_auth_present =
          bool_of_json false (field_or_null "runtime_auth_present" j);
        event_transport_present =
          bool_of_json false (field_or_null "event_transport_present" j);
        product_generation =
          int64_of_json 0L (field_or_null "product_generation" j);
        app_used_emitted_keys =
          keys_of_json (field_or_null "app_used_emitted_keys" j);
        plugin_used_emitted_keys =
          keys_of_json (field_or_null "plugin_used_emitted_keys" j) }
  | _ -> client_default

let client_to_json client =
  J.obj
    [ ("queue_present", J.bool client.queue_present);
      ("destination", destination_to_json client.destination);
      ("runtime_auth_present", J.bool client.runtime_auth_present);
      ("event_transport_present", J.bool client.event_transport_present);
      ("product_generation", J.int64 client.product_generation);
      ("app_used_emitted_keys", keys_to_json client.app_used_emitted_keys);
      ( "plugin_used_emitted_keys",
        keys_to_json client.plugin_used_emitted_keys );
      ("queue_size", J.int analytics_events_queue_size);
      ("timeout_secs", J.int analytics_events_timeout_secs);
      ("flush_timeout_secs", J.int analytics_events_flush_timeout_secs) ]

(* Supplied-state extraction: a parameter object may carry the
   client state and/or the try_send outcome. *)
let client_of_params params =
  let rec go = function
    | [] -> client_default
    | j :: rest -> (
        match field "client" j with
        | Some c -> client_of_json c
        | None -> go rest)
  in
  go params

let queue_send_error_of_params params =
  let rec go = function
    | [] -> None
    | j :: rest -> (
        match field_string "queue_send_error" j with
        | Some ("full" | "closed" as reason) -> Some reason
        | _ -> go rest)
  in
  go params

let report_queue_drop kind reason =
  J.obj
    [ ("name", J.str "codex.analytics.queue_drop");
      ("target", J.str "codex_analytics::delivery");
      ("message", J.str "analytics queue dropped item");
      ("event.name", J.str "codex.analytics.queue_drop");
      ("kind", J.str kind);
      ("reason", J.str reason) ]

(* record_fact / Queue::try_send admission.  A disabled client
   (queue None) drops silently; a failed try_send reports the
   drop.  Returns the decision envelope every track_* shares. *)
let enqueue_fact client ~send_error fact =
  if not client.queue_present then
    J.obj
      [ ("enqueued", J.bool false);
        ("reason", J.str "queue_absent");
        ("fact", fact);
        ("client", client_to_json client) ]
  else
    match send_error with
    | Some reason ->
        J.obj
          [ ("enqueued", J.bool false);
            ("reason", J.str "queue_drop");
            ("drop", report_queue_drop "fact" reason);
            ("fact", fact);
            ("client", client_to_json client) ]
    | None ->
        J.obj
          [ ("enqueued", J.bool true);
            ( "queue_message",
              J.obj
                [ ("variant", J.str "Fact"); ("fact", fact) ] );
            ("client", client_to_json client) ]

let not_enqueued client reason =
  J.obj
    [ ("enqueued", J.bool false);
      ("reason", J.str reason);
      ("client", client_to_json client) ]

let custom_fact custom_variant input =
  J.obj
    [ ("fact_variant", J.str "Custom");
      ("custom_variant", J.str custom_variant);
      ("input", input) ]

let plain_fact fact_variant fields =
  J.obj (("fact_variant", J.str fact_variant) :: fields)


let headers_of_json j =
  match j with
  | J.Obj fields ->
      List.filter_map
        (fun (k, v) -> Option.map (fun s -> (k, s)) (string_of_json v))
        fields
  | J.Arr xs ->
      List.filter_map
        (function
          | J.Arr [ J.Str k; J.Str v ] -> Some (k, v)
          | J.Obj _ as o -> (
              match (J.get_string "name" o, J.get_string "value" o) with
              | Some k, Some v -> Some (k, v)
              | _ -> None)
          | _ -> None)
        xs
  | _ -> []

let analytics_enabled_of_json j =
  match j with J.Bool b -> Some b | _ -> None

(* Queue::new plan: channel capacity, generation 0, empty dedupe
   sets, worker reducer/thread-products defaults. *)
let queue_new_plan =
  J.obj
    [ ("channel_capacity", J.int analytics_events_queue_size);
      ("product_generation", J.int 0);
      ("registered_generation", J.int 0);
      ("app_used_emitted_keys", J.arr []);
      ("plugin_used_emitted_keys", J.arr []) ]

let new_client_decision ~base_url ~analytics_enabled ~runtime_auth_present
    ~event_transport_present ~api_key_headers ~debug_assertions ~capture_file
    ~capture_initialize_error =
  let destination, logs =
    destination_from_base_url base_url api_key_headers ~debug_assertions
      ~capture_file ~capture_initialize_error
  in
  let queue_present = analytics_enabled <> Some false in
  let client =
    { client_default with
      queue_present;
      destination;
      runtime_auth_present = runtime_auth_present && queue_present;
      event_transport_present = event_transport_present && queue_present }
  in
  J.obj
    [ ("client", client_to_json client);
      ("queue", if queue_present then queue_new_plan else J.Null);
      ("logs", J.arr (List.map J.str logs)) ]

let new_with_event_transport_decision ~base_url ~analytics_enabled
    ~debug_assertions ~capture_file ~capture_initialize_error =
  new_client_decision ~base_url ~analytics_enabled
    ~runtime_auth_present:false ~event_transport_present:true
    ~api_key_headers:[] ~debug_assertions ~capture_file
    ~capture_initialize_error

(* new_with_runtime: runtime auth survives only for the Default
   base or a configured URL that does not classify as Other. *)
let runtime_auth_kept base_url runtime_auth_present =
  runtime_auth_present
  &&
  match base_url with
  | Base_default -> true
  | Base_configured url ->
      Codex_http_client.classify_openai_api_url url
      <> Codex_http_client.Other

let new_with_runtime_decision ~base_url ~analytics_enabled
    ~runtime_auth_present ~api_key_headers ~debug_assertions ~capture_file
    ~capture_initialize_error =
  new_client_decision ~base_url ~analytics_enabled
    ~runtime_auth_present:(runtime_auth_kept base_url runtime_auth_present)
    ~event_transport_present:false ~api_key_headers ~debug_assertions
    ~capture_file ~capture_initialize_error

(* update_thread_product_sku: Set -> Some, Clear -> None; absent
   queue is a no-op; a failed try_send bumps the product
   generation (invalidating attribution) and reports the drop. *)
let update_thread_product_sku_decision client ~thread_id ~update ~send_error =
  let product_sku =
    match update with
    | J.Str product -> Some product
    | J.Null -> None
    | _ -> (
        match variant_of_json update with
        | Some "Set" -> field_string "product" update
        | Some "Clear" -> None
        | _ -> field_string "product_sku" update)
  in
  if not client.queue_present then not_enqueued client "queue_absent"
  else
    match send_error with
    | Some reason ->
        let client =
          { client with
            product_generation = Int64.succ client.product_generation }
        in
        J.obj
          [ ("enqueued", J.bool false);
            ("reason", J.str "queue_drop");
            ("drop", report_queue_drop "thread_product" reason);
            ("client", client_to_json client) ]
    | None ->
        J.obj
          [ ("enqueued", J.bool true);
            ( "queue_message",
              J.obj
                [ ("variant", J.str "ThreadProduct");
                  ("thread_id", J.str thread_id);
                  ("product_sku", opt_string_json product_sku);
                  ("generation", J.int64 client.product_generation) ] );
            ("client", client_to_json client) ]


(* Insert into a bounded emitted set: at the cap the whole set is
   cleared first, then insert reports whether the key was new. *)
let dedupe_insert keys key =
  let keys =
    if List.length keys >= analytics_event_dedupe_max_keys then [] else keys
  in
  if List.mem key keys then (keys, false) else (keys @ [ key ], true)

let turn_id_of_tracking tracking =
  string_or_empty (field_or_null "turn_id" tracking)

(* should_enqueue_app_used: no connector_id always enqueues and
   never touches the set. *)
let should_enqueue_app_used client ~tracking ~app =
  match field_string "connector_id" app with
  | None -> (client, true)
  | Some connector_id ->
      let keys, inserted =
        dedupe_insert client.app_used_emitted_keys
          (turn_id_of_tracking tracking, connector_id)
      in
      ({ client with app_used_emitted_keys = keys }, inserted)

(* PluginId::as_key is "{plugin_name}@{marketplace_name}"; over the
   boundary plugin_id may be that key string or the struct. *)
let plugin_id_key plugin =
  match field "plugin_id" plugin with
  | Some (J.Str key) -> Some key
  | Some (J.Obj _ as id) -> (
      match (J.get_string "plugin_name" id, J.get_string "marketplace_name" id)
      with
      | Some name, Some marketplace -> Some (name ^ "@" ^ marketplace)
      | _ -> None)
  | _ -> None

(* should_enqueue_plugin_used: the set is locked and possibly
   cleared before the plugin id is resolved; no id (neither local
   key nor remote) always enqueues. *)
let should_enqueue_plugin_used client ~tracking ~plugin =
  let keys =
    if List.length client.plugin_used_emitted_keys
       >= analytics_event_dedupe_max_keys
    then []
    else client.plugin_used_emitted_keys
  in
  let client = { client with plugin_used_emitted_keys = keys } in
  let plugin_id =
    match plugin_id_key plugin with
    | Some _ as key -> key
    | None -> field_string "remote_plugin_id" plugin
  in
  match plugin_id with
  | None -> (client, true)
  | Some plugin_id ->
      let keys, inserted =
        dedupe_insert client.plugin_used_emitted_keys
          (turn_id_of_tracking tracking, plugin_id)
      in
      ({ client with plugin_used_emitted_keys = keys }, inserted)


(* valid_plugin_measurement_identifier: first char a-z, at most 64
   bytes, remaining chars [a-z0-9_]. *)
let valid_plugin_measurement_identifier value =
  let n = String.length value in
  n >= 1 && n <= max_plugin_measurement_identifier_bytes
  && value.[0] >= 'a' && value.[0] <= 'z'
  &&
  let rec go i =
    i >= n
    || ((value.[i] >= 'a' && value.[i] <= 'z')
        || (value.[i] >= '0' && value.[i] <= '9')
        || value.[i] = '_')
       && go (i + 1)
  in
  go 1

let dimensions_of_json j =
  match j with
  | J.Obj fields ->
      List.filter_map
        (fun (k, v) -> Option.map (fun s -> (k, s)) (string_of_json v))
        fields
  | J.Arr xs ->
      List.filter_map
        (function
          | J.Arr [ J.Str k; J.Str v ] -> Some (k, v) | _ -> None)
        xs
  | _ -> []

(* valid_plugin_measurement_row: finite number, identifier name,
   at most 8 dimensions with identifier names and values. *)
let valid_plugin_measurement_row row =
  let number_ok =
    match field "number_value" row with
    | Some (J.Num n) -> (
        match float_of_string_opt n with
        | Some f -> Float.is_finite f
        | None -> false)
    | _ -> false
  in
  let dimensions = dimensions_of_json (field_or_null "dimensions" row) in
  number_ok
  && valid_plugin_measurement_identifier
       (string_or_empty (field_or_null "measurement_name" row))
  && List.length dimensions <= max_plugin_measurement_dimensions
  && List.for_all
       (fun (name, value) ->
         valid_plugin_measurement_identifier name
         && valid_plugin_measurement_identifier value)
       dimensions

(* track_plugin_measurements guard ladder: empty/oversized batch
   or invalid operation drops; invalid rows are retained out; an
   emptied batch drops. *)
let track_plugin_measurements_decision client ~send_error ~input =
  let rows =
    match field "rows" input with Some (J.Arr xs) -> xs | _ -> []
  in
  let operation = string_or_empty (field_or_null "operation" input) in
  if
    rows = []
    || List.length rows > max_plugin_measurements_per_batch
    || not (valid_plugin_measurement_identifier operation)
  then not_enqueued client "invalid_plugin_measurements"
  else
    let kept = List.filter valid_plugin_measurement_row rows in
    if kept = [] then not_enqueued client "no_valid_plugin_measurement_rows"
    else
      let input =
        match input with
        | J.Obj fields ->
            J.Obj
              (List.map
                 (fun (k, v) -> if k = "rows" then (k, J.Arr kept) else (k, v))
                 fields)
        | other -> other
      in
      enqueue_fact client ~send_error
        (custom_fact "PluginMeasurements" input)


let track_custom client ~send_error custom_variant input =
  enqueue_fact client ~send_error (custom_fact custom_variant input)

let track_skill_invocations_decision client ~send_error ~tracking
    ~invocations =
  match invocations with
  | J.Arr [] -> not_enqueued client "empty_invocations"
  | _ ->
      track_custom client ~send_error "SkillInvoked"
        (J.obj [ ("tracking", tracking); ("invocations", invocations) ])

let track_app_mentioned_decision client ~send_error ~tracking ~mentions =
  match mentions with
  | J.Arr [] -> not_enqueued client "empty_mentions"
  | _ ->
      track_custom client ~send_error "AppMentioned"
        (J.obj [ ("tracking", tracking); ("mentions", mentions) ])

(* current_runtime_metadata is defined with the events metadata
   below; track_initialize embeds it. *)

let track_app_used_decision client ~send_error ~tracking ~app
    ~elicitation_type =
  if not client.queue_present then not_enqueued client "queue_absent"
  else
    let client, should = should_enqueue_app_used client ~tracking ~app in
    if not should then not_enqueued client "duplicate_app_used"
    else
      track_custom client ~send_error "AppUsed"
        (J.obj
           [ ("tracking", tracking);
             ("app", app);
             ("elicitation_type", elicitation_type) ])

let track_plugin_used_decision client ~send_error ~tracking ~plugin =
  if not client.queue_present then not_enqueued client "queue_absent"
  else
    let client, should = should_enqueue_plugin_used client ~tracking ~plugin in
    if not should then not_enqueued client "duplicate_plugin_used"
    else
      track_custom client ~send_error "PluginUsed"
        (J.obj [ ("tracking", tracking); ("plugin", plugin) ])

(* PluginEventMetadata::from(PluginTelemetryMetadata): default
   install telemetry.  track_plugin_installed already carries the
   event metadata; uninstalled/enabled/disabled convert. *)
let plugin_event_metadata_of_telemetry plugin =
  J.obj
    [ ("plugin", plugin); ("install_telemetry", J.obj []) ]

let track_plugin_state_decision client ~send_error ~plugin ~state
    ~already_event_metadata =
  let plugin =
    if already_event_metadata then plugin
    else plugin_event_metadata_of_telemetry plugin
  in
  track_custom client ~send_error "PluginStateChanged"
    (J.obj [ ("plugin", plugin); ("state", J.str state) ])

(* GuardianReviewTrackContext::event_params: completion latency is
   elapsed millis saturated to u64::MAX, guardian_response_id is
   kept only when an outcome exists, tool_call_count is always
   None, started/completed are whole seconds. *)
let guardian_review_event_params ~tracking ~result ~completed_at_ms
    ~elapsed_ms =
  let outcome = field_or_null "outcome" result in
  let token_usage = field_or_null "token_usage" result in
  let usage_field name =
    match token_usage with
    | J.Obj _ -> field_or_null name token_usage
    | _ -> J.Null
  in
  let started_at_ms =
    int64_of_json 0L (field_or_null "started_at_ms" tracking)
  in
  J.obj
    [ ("guardian_context_mode", field_or_null "guardian_context_mode" result);
      ("thread_id", field_or_null "thread_id" tracking);
      ("turn_id", field_or_null "turn_id" tracking);
      ("root_turn_id", field_or_null "root_turn_id" tracking);
      ("review_id", field_or_null "review_id" tracking);
      ("target_item_id", field_or_null "target_item_id" tracking);
      ( "approval_request_source",
        field_or_null "approval_request_source" tracking );
      ("reviewed_action", field_or_null "reviewed_action" tracking);
      ( "reviewed_action_truncated",
        field_or_null "reviewed_action_truncated" result );
      ("decision", field_or_null "decision" result);
      ("terminal_status", field_or_null "terminal_status" result);
      ("failure_reason", field_or_null "failure_reason" result);
      ("attempt_count", field_or_null "attempt_count" result);
      ("risk_level", field_or_null "risk_level" result);
      ("user_authorization", field_or_null "user_authorization" result);
      ("outcome", outcome);
      ( "guardian_response_id",
        if outcome = J.Null then J.Null
        else field_or_null "guardian_response_id" result );
      ("guardian_thread_id", field_or_null "guardian_thread_id" result);
      ("guardian_session_kind", field_or_null "guardian_session_kind" result);
      ("guardian_model", field_or_null "guardian_model" result);
      ( "guardian_reasoning_effort",
        field_or_null "guardian_reasoning_effort" result );
      ( "guardian_default_review_model_id",
        field_or_null "guardian_default_review_model_id" result );
      ( "guardian_catalog_contains_auto_review",
        field_or_null "guardian_catalog_contains_auto_review" result );
      ( "guardian_review_model_overridden",
        field_or_null "guardian_review_model_overridden" result );
      ( "guardian_review_model_override",
        field_or_null "guardian_review_model_override" result );
      ( "guardian_model_provider_id",
        field_or_null "guardian_model_provider_id" result );
      ("had_prior_review_context", field_or_null "had_prior_review_context" result);
      ("review_timeout_ms", field_or_null "review_timeout_ms" tracking);
      ("tool_call_count", J.Null);
      ("time_to_first_token_ms", field_or_null "time_to_first_token_ms" result);
      ("completion_latency_ms", J.int64 elapsed_ms);
      ("started_at", J.int64 (Int64.div started_at_ms 1000L));
      ("completed_at", J.int64 (Int64.div completed_at_ms 1000L));
      ("input_tokens", usage_field "input_tokens");
      ("cached_input_tokens", usage_field "cached_input_tokens");
      ("cache_write_input_tokens", usage_field "cache_write_input_tokens");
      ("output_tokens", usage_field "output_tokens");
      ("reasoning_output_tokens", usage_field "reasoning_output_tokens");
      ("total_tokens", usage_field "total_tokens") ]

let elapsed_ms_of_json j =
  match j with
  | J.Num _ -> int64_of_json 0L j |> fun v -> if v < 0L then Int64.max_int else v
  | J.Obj _ ->
      let secs = int64_of_json 0L (field_or_null "secs" j) in
      let nanos = int64_of_json 0L (field_or_null "nanos" j) in
      let millis = field_or_null "millis" j in
      if millis <> J.Null then int64_of_json 0L millis
      else
        Int64.add (Int64.mul secs 1000L) (Int64.div nanos 1_000_000L)
  | _ -> 0L


let tracked_notification_variants =
  [ "ThreadArchived"; "ThreadClosed"; "ThreadUnarchived"; "TurnStarted";
    "TurnCompleted"; "TurnDiffUpdated"; "ItemStarted"; "ItemCompleted";
    "ItemGuardianApprovalReviewStarted";
    "ItemGuardianApprovalReviewCompleted" ]

(* track_notification: realtime started/closed/handoff get their
   own facts (handoff only for item type "handoff_request", and
   the arm returns either way); the allowlist becomes a
   Notification fact; everything else drops. *)
let track_notification_decision client ~send_error ~notification ~now_seconds =
  match variant_of_json notification with
  | Some "ThreadRealtimeStarted" ->
      enqueue_fact client ~send_error
        (plain_fact "RealtimeSessionStarted"
           [ ("thread_id", field_or_null "thread_id" notification);
             ( "realtime_session_id",
               field_or_null "realtime_session_id" notification );
             ("started_at", J.int64 now_seconds) ])
  | Some "ThreadRealtimeClosed" ->
      enqueue_fact client ~send_error
        (plain_fact "RealtimeSessionClosed"
           [ ("thread_id", field_or_null "thread_id" notification);
             ("closed_at", J.int64 now_seconds) ])
  | Some "ThreadRealtimeItemAdded" ->
      let item = field_or_null "item" notification in
      if J.get_string "type" item = Some "handoff_request" then
        enqueue_fact client ~send_error
          (plain_fact "RealtimeHandoffRequested"
             [ ("thread_id", field_or_null "thread_id" notification) ])
      else not_enqueued client "realtime_item_not_handoff"
  | Some variant when List.mem variant tracked_notification_variants ->
      enqueue_fact client ~send_error
        (plain_fact "Notification" [ ("notification", notification) ])
  | _ -> not_enqueued client "untracked_notification"

(* tracked_tool_item_id (reducer.rs): tool item variants carry an
   id; message/plan/reasoning/review/compaction items do not. *)
let tracked_tool_item_variants =
  [ "CommandExecution"; "FileChange"; "McpToolCall"; "DynamicToolCall";
    "CollabAgentToolCall"; "WebSearch"; "ImageGeneration" ]

let snake_to_pascal s =
  String.split_on_char '_' s
  |> List.map (fun part ->
         if part = "" then part
         else
           String.make 1 (Char.uppercase_ascii part.[0])
           ^ String.sub part 1 (String.length part - 1))
  |> String.concat ""

let tracked_tool_item_id item =
  let variant =
    match variant_of_json item with
    | Some v when List.mem v tracked_tool_item_variants -> Some v
    | Some v ->
        let pascal = snake_to_pascal v in
        if List.mem pascal tracked_tool_item_variants then Some pascal
        else None
    | None -> None
  in
  match variant with
  | None -> None
  | Some _ -> (
      match field_string "id" item with
      | Some _ as id -> id
      | None -> (
          match field "item" item with
          | Some inner -> field_string "id" inner
          | None -> field_string "id" (field_or_null "payload" item)))

let analytics_turn ~turn_id ~status =
  J.obj
    [ ("id", J.str turn_id);
      ("client_turn_id", J.Null);
      ("root_turn_id", J.Null);
      ("items", J.arr []);
      ("items_view", J.str "NotLoaded");
      ("status", J.str status);
      ("error", J.Null);
      ("started_at", J.Null);
      ("completed_at", J.Null);
      ("duration_ms", J.Null) ]

let set_fields obj updates =
  match obj with
  | J.Obj fields ->
      let kept =
        List.filter (fun (k, _) -> not (List.mem_assoc k updates)) fields
      in
      J.Obj (kept @ updates)
  | other -> other

(* session_event_to_analytics_notification: item events convert
   through item_event_to_server_notification (payload supplied),
   turn started/complete/aborted synthesize the analytics turn
   (complete: error message blanked, status Failed iff an error
   exists; aborted: turn id falls back to the event id), every
   other message drops so content never enters the queue.  Item
   notifications additionally require a tracked tool item id. *)
let session_event_to_analytics_notification ~thread_id ~event =
  let msg = field_or_null "msg" event in
  let notification =
    match variant_of_json msg with
    | Some ("ItemStarted" | "ItemCompleted" as variant) ->
        Some
          (J.obj
             [ ("variant", J.str variant);
               ("thread_id", field_or_null "thread_id" msg);
               ("turn_id", field_or_null "turn_id" msg);
               ("item", field_or_null "item" msg) ])
    | Some "TurnStarted" ->
        let turn =
          analytics_turn
            ~turn_id:(string_or_empty (field_or_null "turn_id" msg))
            ~status:"InProgress"
          |> fun t ->
          set_fields t
            [ ("started_at", field_or_null "started_at" msg);
              ("root_turn_id", field_or_null "root_turn_id" msg) ]
        in
        Some
          (J.obj
             [ ("variant", J.str "TurnStarted");
               ("thread_id", J.str thread_id);
               ("turn", turn) ])
    | Some "TurnComplete" ->
        let error = field_or_null "error" msg in
        let turn_error, status =
          if error = J.Null then (J.Null, "Completed")
          else
            ( J.obj
                [ ("message", J.str "");
                  ( "codex_error_info",
                    field_or_null "codex_error_info" error );
                  ("additional_details", J.Null);
                  ("misalignment", J.Null) ],
              "Failed" )
        in
        let turn =
          analytics_turn
            ~turn_id:(string_or_empty (field_or_null "turn_id" msg))
            ~status
          |> fun t ->
          set_fields t
            [ ("error", turn_error);
              ("started_at", field_or_null "started_at" msg);
              ("completed_at", field_or_null "completed_at" msg);
              ("duration_ms", field_or_null "duration_ms" msg) ]
        in
        Some
          (J.obj
             [ ("variant", J.str "TurnCompleted");
               ("thread_id", J.str thread_id);
               ("turn", turn) ])
    | Some "TurnAborted" ->
        let turn_id =
          match field_string "turn_id" msg with
          | Some id -> id
          | None -> string_or_empty (field_or_null "id" event)
        in
        let turn =
          analytics_turn ~turn_id ~status:"Interrupted"
          |> fun t ->
          set_fields t
            [ ("started_at", field_or_null "started_at" msg);
              ("completed_at", field_or_null "completed_at" msg);
              ("duration_ms", field_or_null "duration_ms" msg) ]
        in
        Some
          (J.obj
             [ ("variant", J.str "TurnCompleted");
               ("thread_id", J.str thread_id);
               ("turn", turn) ])
    | _ -> None
  in
  match notification with
  | Some n
    when (variant_of_json n = Some "ItemStarted"
         || variant_of_json n = Some "ItemCompleted")
         && tracked_tool_item_id (field_or_null "item" n) = None ->
      None
  | other -> other

let track_guardian_session_event_decision client ~send_error ~thread_id
    ~event =
  match session_event_to_analytics_notification ~thread_id ~event with
  | None -> not_enqueued client "no_analytics_notification"
  | Some notification ->
      track_notification_decision client ~send_error ~notification
        ~now_seconds:(S.now_unix_seconds ())

(* track_collab_tool_call: the completed payload keeps the
   original status, the started payload is forced InProgress;
   both notifications are tracked in order. *)
let track_collab_tool_call_decision client ~send_error ~turn_id ~item
    ~started_at_ms ~completed_at_ms =
  let thread_id = string_or_empty (field_or_null "sender_thread_id" item) in
  let payload status_item =
    set_fields status_item [ ("variant", J.str "CollabAgentToolCall") ]
  in
  let started_item = set_fields item [ ("status", J.str "InProgress") ] in
  let started =
    J.obj
      [ ("variant", J.str "ItemStarted");
        ("thread_id", J.str thread_id);
        ("turn_id", J.str turn_id);
        ("item", payload started_item);
        ("started_at_ms", J.int64 started_at_ms) ]
  in
  let completed =
    J.obj
      [ ("variant", J.str "ItemCompleted");
        ("thread_id", J.str thread_id);
        ("turn_id", J.str turn_id);
        ("item", payload item);
        ("started_at_ms", J.int64 started_at_ms);
        ("completed_at_ms", J.int64 completed_at_ms) ]
  in
  let now = S.now_unix_seconds () in
  J.obj
    [ ( "started",
        track_notification_decision client ~send_error
          ~notification:started ~now_seconds:now );
      ( "completed",
        track_notification_decision client ~send_error
          ~notification:completed ~now_seconds:now ) ]

(* track_response_inner gate: only thread/turn lifecycle response
   variants, and only when the payload serializes. *)
let tracked_response_variants =
  [ "ThreadStart"; "ThreadResume"; "ThreadFork"; "TurnStart"; "TurnSteer";
    "TurnInterrupt" ]

let track_response_decision client ~send_error ~connection_id ~request_id
    ~response ~thread_originator =
  let variant_ok =
    match variant_of_json response with
    | Some v -> List.mem v tracked_response_variants
    | None -> false
  in
  let serializable =
    bool_of_json true (field_or_null "serializable" response)
  in
  if not variant_ok then not_enqueued client "untracked_response_variant"
  else if not serializable then not_enqueued client "response_not_serializable"
  else
    enqueue_fact client ~send_error
      (plain_fact "ClientResponse"
         [ ("connection_id", connection_id);
           ("request_id", request_id);
           ("response", response);
           ("thread_originator", thread_originator) ])


(* TurnAnalyticsMetadata::turn_trigger over the supplied tracking
   context; absent metadata means no trigger. *)
let turn_trigger_of_tracking tracking =
  match field "turn_metadata" tracking with
  | Some (J.Obj _ as metadata) -> field_string "turn_trigger" metadata
  | _ -> None

let tracking_string name tracking = field_or_null name tracking

(* current_runtime_metadata: CARGO_PKG_VERSION is the workspace
   version (0.0.0 at baseline), OS/arch are std::env::consts, the
   OS version comes from os_info (supplied state; the wiring
   caches it in a LazyLock). *)
let cargo_pkg_version = "0.0.0"

let runtime_os =
  match Sys.os_type with
  | "Unix" -> "linux"
  | "Win32" -> "windows"
  | other -> String.lowercase_ascii other

let current_runtime_metadata ?os_version () =
  J.obj
    [ ("codex_rs_version", J.str cargo_pkg_version);
      ("runtime_os", J.str runtime_os);
      ("runtime_os_version", J.str (Option.value os_version ~default:""));
      ( "runtime_arch",
        J.str
          (match Sys.word_size with 64 -> "x86_64" | _ -> "x86") ) ]

let track_initialize_decision client ~send_error ~connection_id ~params
    ~product_client_id ~rpc_transport =
  enqueue_fact client ~send_error
    (plain_fact "Initialize"
       [ ("connection_id", connection_id);
         ("params", params);
         ("product_client_id", product_client_id);
         ("runtime", current_runtime_metadata ());
         ("rpc_transport", rpc_transport) ])

(* codex_artifact_operation_event_request: turn_trigger is
   skip-serialized when None. *)
let codex_artifact_operation_event_request ~tracking ~operation =
  let params =
    (match turn_trigger_of_tracking tracking with
     | Some trigger -> [ ("turn_trigger", J.str trigger) ]
     | None -> [])
    @ [ ("thread_id", tracking_string "thread_id" tracking);
        ("turn_id", tracking_string "turn_id" tracking);
        ("item_id", field_or_null "item_id" operation);
        ("lifecycle", field_or_null "lifecycle" operation);
        ("occurred_at_ms", field_or_null "occurred_at_ms" operation);
        ("product_client_id", tracking_string "product_client_id" tracking);
        ("runtime", current_runtime_metadata ());
        ("model_slug", tracking_string "model_slug" tracking);
        ("plugin_id", field_or_null "plugin_id" operation);
        ("script_path", field_or_null "script_path" operation);
        ("skill", field_or_null "skill" operation);
        ("artifact_type", field_or_null "artifact_type" operation);
        ("operation_kind", field_or_null "operation_kind" operation);
        ( "expected_output_count",
          field_or_null "expected_output_count" operation );
        ("output_format", field_or_null "output_format" operation);
        ("execution_backend", field_or_null "execution_backend" operation) ]
  in
  J.obj
    [ ("event_type", J.str "codex_artifact_operation");
      ("event_params", J.obj params) ]

let guardian_result_without_session =
  let n name = (name, J.Null) in
  J.obj
    [ n "guardian_context_mode"; n "verdict_validated_at";
      ("decision", J.str "Denied");
      ("terminal_status", J.str "FailedClosed"); n "failure_reason";
      ("attempt_count", J.int 1); ("context_changed", J.bool false);
      n "risk_level"; n "user_authorization"; n "outcome";
      n "guardian_response_id"; n "guardian_thread_id";
      n "guardian_session_kind"; n "guardian_model";
      n "guardian_reasoning_effort"; n "guardian_default_review_model_id";
      n "guardian_catalog_contains_auto_review";
      n "guardian_review_model_overridden"; n "guardian_review_model_override";
      n "guardian_model_provider_id"; n "had_prior_review_context";
      ("reviewed_action_truncated", J.bool false); n "token_usage";
      n "time_to_first_token_ms" ]

let guardian_result_from_session params =
  set_fields guardian_result_without_session
    [ ("guardian_thread_id", field_or_null "guardian_thread_id" params);
      ("guardian_session_kind", field_or_null "guardian_session_kind" params);
      ("guardian_model", field_or_null "guardian_model" params);
      ( "guardian_reasoning_effort",
        field_or_null "guardian_reasoning_effort" params );
      ( "guardian_default_review_model_id",
        field_or_null "guardian_default_review_model_id" params );
      ( "guardian_catalog_contains_auto_review",
        field_or_null "guardian_catalog_contains_auto_review" params );
      ( "guardian_review_model_overridden",
        field_or_null "guardian_review_model_overridden" params );
      ( "guardian_review_model_override",
        field_or_null "guardian_review_model_override" params );
      ( "guardian_model_provider_id",
        field_or_null "guardian_model_provider_id" params );
      ( "had_prior_review_context",
        field_or_null "had_prior_review_context" params ) ]

(* codex_app_metadata: tracking ids become Some, app fields pass
   through, turn_trigger skips when None. *)
let codex_app_metadata ~tracking ~app =
  J.obj
    ((match turn_trigger_of_tracking tracking with
      | Some trigger -> [ ("turn_trigger", J.str trigger) ]
      | None -> [])
    @ [ ("connector_id", field_or_null "connector_id" app);
        ("thread_id", tracking_string "thread_id" tracking);
        ("turn_id", tracking_string "turn_id" tracking);
        ("app_name", field_or_null "app_name" app);
        ("product_client_id", tracking_string "product_client_id" tracking);
        ("invoke_type", field_or_null "invocation_type" app);
        ("model_slug", tracking_string "model_slug" tracking) ])

(* codex_plugin_metadata_with_product_client_id: install telemetry
   flattens (default all-None fields skip-serialize, so the
   default contributes nothing), plugin id splits into key/name/
   marketplace, capability summary drives has_skills, MCP server
   count and connector ids. *)
let codex_plugin_metadata_with_product_client_id ~plugin ~product_client_id
    ~install_telemetry =
  let summary = field_or_null "capability_summary" plugin in
  let has_summary = match summary with J.Obj _ -> true | _ -> false in
  let plugin_id = field_or_null "plugin_id" plugin in
  let plugin_name, marketplace_name =
    match plugin_id with
    | J.Obj _ ->
        ( field_or_null "plugin_name" plugin_id,
          field_or_null "marketplace_name" plugin_id )
    | J.Str key -> (
        match rsplit_once key "@" with
        | Some (name, marketplace) -> (J.str name, J.str marketplace)
        | None -> (J.Null, J.Null))
    | _ -> (J.Null, J.Null)
  in
  let install_fields =
    match install_telemetry with
    | J.Obj fields -> List.filter (fun (_, v) -> v <> J.Null) fields
    | _ -> []
  in
  J.obj
    (install_fields
    @ [ ( "plugin_id",
          match plugin_id_key plugin with
          | Some key -> J.str key
          | None -> J.Null );
        ("remote_plugin_id", field_or_null "remote_plugin_id" plugin);
        ("plugin_name", plugin_name);
        ("marketplace_name", marketplace_name);
        ( "has_skills",
          if has_summary then field_or_null "has_skills" summary else J.Null );
        ( "mcp_server_count",
          if has_summary then
            match field "mcp_server_names" summary with
            | Some (J.Arr names) -> J.int (List.length names)
            | _ -> J.int 0
          else J.Null );
        ( "connector_ids",
          if has_summary then
            match field "app_connector_ids" summary with
            | Some (J.Arr ids) ->
                J.arr
                  (List.map
                     (function
                       | J.Obj _ as o -> field_or_null "0" o
                       | other -> other)
                     ids)
            | _ -> J.arr []
          else J.Null );
        ("product_client_id", J.str product_client_id) ])

(* codex_plugin_metadata: product client id is originator().value
   (reused from Codex_auth). *)
let codex_plugin_metadata plugin =
  codex_plugin_metadata_with_product_client_id ~plugin
    ~product_client_id:(Codex_auth.originator ())
    ~install_telemetry:(field_or_null "install_telemetry" plugin)

let codex_plugin_install_requested_metadata ~tracking ~request =
  let plugins =
    match field "plugins" request with
    | Some (J.Arr xs) ->
        J.arr
          (List.map
             (fun plugin ->
               J.obj
                 [ ("plugin_id", field_or_null "plugin_id" plugin);
                   ( "remote_plugin_id",
                     field_or_null "remote_plugin_id" plugin );
                   ("plugin_name", field_or_null "plugin_name" plugin);
                   ("connector_ids", field_or_null "connector_ids" plugin) ])
             xs)
    | _ -> J.arr []
  in
  J.obj
    [ ("suggestion_id", field_or_null "suggestion_id" request);
      ("plugins", plugins);
      ("source", field_or_null "source" request);
      ("thread_id", tracking_string "thread_id" tracking);
      ("turn_id", tracking_string "turn_id" tracking);
      ("model_slug", tracking_string "model_slug" tracking);
      ("product_client_id", J.str (Codex_auth.originator ())) ]

let codex_compaction_event_params ~input ~session_id ~app_server_client
    ~runtime ~thread_source ~subagent_source ~parent_thread_id =
  J.obj
    ([ ("thread_id", field_or_null "thread_id" input);
       ("session_id", session_id);
       ("turn_id", field_or_null "turn_id" input);
       ("app_server_client", app_server_client); ("runtime", runtime);
       ("thread_source", thread_source);
       ("subagent_source", subagent_source);
       ("parent_thread_id", parent_thread_id) ]
    @ pick_fields
        [ "trigger"; "reason"; "implementation"; "phase"; "strategy";
          "status" ]
        input
    @ [ ("voice_session_id", J.Null) ]
    @ pick_fields
        [ "codex_error_kind"; "codex_error_http_status_code";
          "usage_limit_window_minutes"; "active_context_tokens_before";
          "active_context_tokens_after"; "retained_image_count";
          "compaction_summary_tokens"; "cached_input_tokens";
          "cache_write_input_tokens"; "started_at"; "completed_at";
          "duration_ms" ]
        input)

let codex_goal_event_params ~input ~session_id ~app_server_client ~runtime
    ~thread_source ~subagent_source ~parent_thread_id =
  J.obj
    ([ ("thread_id", field_or_null "thread_id" input);
       ("session_id", session_id);
       ("turn_id", field_or_null "turn_id" input);
       ("app_server_client", app_server_client); ("runtime", runtime);
       ("thread_source", thread_source);
       ("subagent_source", subagent_source);
       ("parent_thread_id", parent_thread_id) ]
    @ pick_fields
        [ "goal_id"; "event_kind"; "goal_status"; "has_token_budget";
          "cumulative_tokens_accounted";
          "cumulative_time_accounted_seconds" ]
        input)

(* codex_plugin_used_metadata: MCP names are read before the
   plugin is consumed; product client id comes from tracking. *)
let codex_plugin_used_metadata ~tracking ~plugin =
  let summary = field_or_null "capability_summary" plugin in
  let mcp_server_names =
    match summary with
    | J.Obj _ -> field_or_null "mcp_server_names" summary
    | _ -> J.Null
  in
  J.obj
    ((match turn_trigger_of_tracking tracking with
      | Some trigger -> [ ("turn_trigger", J.str trigger) ]
      | None -> [])
    @ [ ( "plugin",
          codex_plugin_metadata_with_product_client_id ~plugin
            ~product_client_id:
              (string_or_empty (tracking_string "product_client_id" tracking))
            ~install_telemetry:(field_or_null "install_telemetry" plugin) );
        ("mcp_server_names", mcp_server_names);
        ("thread_id", tracking_string "thread_id" tracking);
        ("turn_id", tracking_string "turn_id" tracking);
        ("model_slug", tracking_string "model_slug" tracking) ])

let analytics_hook_event_names =
  [ "PreToolUse"; "PermissionRequest"; "PostToolUse"; "PreCompact";
    "PostCompact"; "PreModelRequest"; "PostModelRequest"; "SessionStart";
    "SessionEnd"; "UserPromptSubmit"; "SubagentStart"; "SubagentStop";
    "Stop"; "Interrupt" ]

let analytics_hook_source = function
  | "System" | "system" -> "system"
  | "User" | "user" -> "user"
  | "Project" | "project" -> "project"
  | "Mdm" | "mdm" -> "mdm"
  | "SessionFlags" | "session_flags" -> "session_flags"
  | "Plugin" | "plugin" -> "plugin"
  | "CloudRequirements" | "cloud_requirements" -> "cloud_requirements"
  | "CloudManagedConfig" | "cloud_managed_config" -> "cloud_managed_config"
  | "LegacyManagedConfigFile" | "legacy_managed_config_file" ->
      "legacy_managed_config_file"
  | "LegacyManagedConfigMdm" | "legacy_managed_config_mdm" ->
      "legacy_managed_config_mdm"
  | _ -> "unknown"

let analytics_hook_status status =
  if status = J.str "Running" || status = J.str "running" then
    J.str "Failed"
  else status

let codex_hook_run_metadata ~tracking ~hook =
  let event_name = string_or_empty (field_or_null "event_name" hook) in
  J.obj
    ((match turn_trigger_of_tracking tracking with
      | Some trigger -> [ ("turn_trigger", J.str trigger) ]
      | None -> [])
    @ [ ("thread_id", tracking_string "thread_id" tracking);
        ("turn_id", tracking_string "turn_id" tracking);
        ("product_client_id", tracking_string "product_client_id" tracking);
        ("model_slug", tracking_string "model_slug" tracking);
        ( "hook_name",
          if List.mem event_name analytics_hook_event_names then
            J.str event_name
          else J.Null );
        ( "hook_source",
          J.str
            (analytics_hook_source
               (string_or_empty (field_or_null "hook_source" hook))) );
        ("handler_type", field_or_null "handler_type" hook);
        ("execution_mode", field_or_null "execution_mode" hook);
        ("status", analytics_hook_status (field_or_null "status" hook)) ])

let subagent_source_name source =
  match variant_of_json source with
  | Some "Review" -> "review"
  | Some "Compact" -> "compact"
  | Some "ThreadSpawn" -> "thread_spawn"
  | Some "MemoryConsolidation" -> "memory_consolidation"
  | Some "Other" -> string_or_empty (field_or_null "0" source)
  | Some other -> other
  | None -> ""

let subagent_thread_started_event_request input =
  J.obj
    [ ("event_type", J.str "codex_thread_initialized");
      ( "event_params",
        J.obj
          [ ("thread_id", field_or_null "thread_id" input);
            ("session_id", field_or_null "session_id" input);
            ( "app_server_client",
              J.obj
                [ ( "product_client_id",
                    field_or_null "product_client_id" input );
                  ("client_name", field_or_null "client_name" input);
                  ("client_version", field_or_null "client_version" input);
                  ("rpc_transport", J.str "in_process");
                  ("experimental_api_enabled", J.Null) ] );
            ("runtime", current_runtime_metadata ());
            ("model", field_or_null "model" input);
            ("ephemeral", field_or_null "ephemeral" input);
            ("is_worktree", J.Null);
            ("thread_source", field_or_null "thread_source" input);
            ( "initialization_mode",
              field_or_null "initialization_mode" input );
            ( "subagent_source",
              J.str
                (subagent_source_name
                   (field_or_null "subagent_source" input)) );
            ("parent_thread_id", field_or_null "parent_thread_id" input);
            ( "forked_from_thread_id",
              field_or_null "forked_from_thread_id" input );
            ("created_at", field_or_null "created_at" input) ] ) ]

let build_track_events_context ~model_slug ~thread_id ~turn_id
    ~product_client_id ~turn_metadata =
  J.obj
    [ ("model_slug", model_slug);
      ("thread_id", thread_id);
      ("turn_id", turn_id);
      ("product_client_id", product_client_id);
      ("turn_metadata", turn_metadata) ]


(* Path strip_prefix over components; canonicalization outcomes are
   supplied state (resolved_path / resolved_root), defaulting to
   the path itself exactly like the upstream fallback. *)
let strip_path_prefix ~root path =
  let root = trim_end_matches root '/' in
  if root = "" then Some path
  else if path = root then Some ""
  else if starts_with (root ^ "/") path then
    Some
      (String.sub path (String.length root + 1)
         (String.length path - String.length root - 1))
  else None

let normalize_path_for_skill_id ~repo_url ~repo_root ~skill_path
    ~abs_path ~resolved_path ~resolved_root =
  let backslashes_to_slashes s =
    String.map (fun c -> if c = '\\' then '/' else c) s
  in
  match abs_path with
  | None ->
      backslashes_to_slashes skill_path
  | Some abs ->
      let resolved = Option.value resolved_path ~default:abs in
      (match (repo_url, repo_root) with
       | Some _, Some root ->
           let resolved_root = Option.value resolved_root ~default:root in
           let stripped =
             Option.value (strip_path_prefix ~root:resolved_root resolved)
               ~default:resolved
           in
           backslashes_to_slashes stripped
       | _ -> backslashes_to_slashes resolved)


let trim_git_suffix value =
  if ends_with ".git" value then
    String.sub value 0 (String.length value - 4)
  else value

let normalize_remote_host host default_port =
  let host = String.lowercase_ascii host in
  match default_port with
  | Some port -> (
      match rsplit_once host ":" with
      | Some (without_port, p) when p = port -> without_port
      | _ -> host)
  | None -> host

let canonicalize_git_remote_host_path host_part path default_port =
  let host_part =
    match rsplit_once host_part "@" with
    | Some (_, host) -> host
    | None -> host_part
  in
  let host =
    normalize_remote_host
      (trim_end_matches (String.trim host_part) '/')
      default_port
  in
  if host = "" then None
  else
    let path = trim_git_suffix (trim_matches (String.trim path) '/') in
    let components =
      List.filter (fun c -> c <> "") (String.split_on_char '/' path)
    in
    match components with
    | owner :: repo :: _ ->
        if owner = "." || owner = ".." || repo = "." || repo = ".." then
          None
        else
          let path = String.concat "/" components in
          if host = "github.com" then
            Some (host ^ "/" ^ String.lowercase_ascii path)
          else Some (host ^ "/" ^ path)
    | _ -> None

let canonicalize_git_remote_url url =
  let url = trim_git_suffix (trim_end_matches (String.trim url) '/') in
  if url = "" then None
  else
    match split_once url "://" with
    | Some (scheme, rest) ->
        let default_port =
          match scheme with
          | "git" -> Some "9418"
          | "http" -> Some "80"
          | "https" -> Some "443"
          | "ssh" -> Some "22"
          | _ -> None
        in
        (match default_port with
         | None -> None
         | Some _ ->
             let rest =
               let cut =
                 match (index_of_char rest '?', index_of_char rest '#') with
                 | Some a, Some b -> Some (min a b)
                 | Some a, None -> Some a
                 | None, Some b -> Some b
                 | None, None -> None
               in
               match cut with
               | Some i -> String.sub rest 0 i
               | None -> rest
             in
             (match split_once rest "/" with
              | Some (host_part, path) ->
                  canonicalize_git_remote_host_path host_part path
                    default_port
              | None -> None))
    | None ->
        let scp_like =
          let slash = index_of_char url '/' in
          let colon = index_of_char url ':' in
          match (slash, colon) with
          | Some s, Some c when s < c -> None
          | Some _, None -> None
          | _ -> (
              match split_once url ":" with
              | Some (host_part, path)
                when host_part <> "" && path <> "" ->
                  Some (host_part, path)
              | _ -> None)
        in
        (match scp_like with
         | Some (host_part, path) ->
             canonicalize_git_remote_host_path host_part path None
         | None -> (
             match split_once url "/" with
             | Some (host_part, path) ->
                 canonicalize_git_remote_host_path host_part path None
             | None -> None))

(* accepted_line_repo_hash_for_cwd: origin remote wins, else the
   first remote value; canonicalize or fall back to the raw URL;
   fingerprint_hash("repo", _) reused from shallow semantics.
   The git probe outcome is supplied state. *)
let accepted_line_repo_hash_of_remotes remotes =
  let remote_url =
    match List.assoc_opt "origin" remotes with
    | Some _ as url -> url
    | None -> ( match remotes with (_, url) :: _ -> Some url | [] -> None)
  in
  Option.map
    (fun remote_url ->
      let canonical =
        Option.value (canonicalize_git_remote_url remote_url)
          ~default:remote_url
      in
      S.fingerprint_hash ~domain:"repo" ~value:canonical)
    remote_url

let accepted_line_fingerprint_event_requests_of_input input =
  S.accepted_line_fingerprint_event_requests
    ~event_type:(string_or_empty (field_or_null "event_type" input))
    ~turn_id:(string_or_empty (field_or_null "turn_id" input))
    ~thread_id:(string_or_empty (field_or_null "thread_id" input))
    ~product_surface:(field_string "product_surface" input)
    ~model_slug:(field_string "model_slug" input)
    ~completed_at:(int64_of_json 0L (field_or_null "completed_at" input))
    ~repo_hash:(field_string "repo_hash" input)
    ~accepted_added_lines:
      (Option.value (J.get_int "accepted_added_lines" input) ~default:0)
    ~accepted_deleted_lines:
      (Option.value (J.get_int "accepted_deleted_lines" input) ~default:0)


(* Each event: unselected types stay HTTP; selected types publish
   (payload = the serialized event, product_sku attached) and
   stay HTTP only when delivery is Http; a payload preparation
   failure warns verbatim and stays HTTP.  Selection, delivery
   and serialization outcomes are supplied per event. *)
let retain_http_events_decision ~events ~product_sku ~transport =
  let selects event_type =
    match field "selects" transport with
    | Some (J.Arr types) ->
        List.exists (fun t -> string_of_json t = Some event_type) types
    | _ -> bool_of_json false (field_or_null "selects_all" transport)
  in
  let delivery_of event_type =
    match field "deliveries" transport with
    | Some (J.Obj fields) -> (
        match List.assoc_opt event_type fields with
        | Some (J.Str "Handled") -> "Handled"
        | _ -> "Http")
    | _ -> (
        match field_string "delivery" transport with
        | Some "Handled" -> "Handled"
        | _ -> "Http")
  in
  let http_events = ref [] in
  let published = ref [] in
  let warnings = ref [] in
  List.iter
    (fun event ->
      let event_type =
        string_or_empty (field_or_null "event_type" event)
      in
      if not (selects event_type) then http_events := event :: !http_events
      else if bool_of_json false (field_or_null "serialize_error" event) then begin
        warnings :=
          "failed to prepare event for host analytics transport"
          :: !warnings;
        http_events := event :: !http_events
      end
      else begin
        published :=
          J.obj
            [ ("event_type", J.str event_type);
              ("payload", event);
              ("product_sku", product_sku) ]
          :: !published;
        if delivery_of event_type = "Http" then
          http_events := event :: !http_events
      end)
    events;
  J.obj
    [ ("http_events", J.arr (List.rev !http_events));
      ("published", J.arr (List.rev !published));
      ("warnings", J.arr (List.map J.str (List.rev !warnings))) ]


let codex_provider_analytics_client_root_registry_count = 67

let ti variant input =
  track_custom (client_of_params [ input ])
    ~send_error:(queue_send_error_of_params [ input ]) variant input

let accepted_line_fingerprint_event_requests_json ~input =
  J.arr (accepted_line_fingerprint_event_requests_of_input input)

let accepted_line_repo_hash_for_cwd_json ~cwd =
  let remotes =
    match field "remotes" cwd with
    | Some (J.Obj fields) ->
        List.filter_map
          (fun (k, v) -> Option.map (fun s -> (k, s)) (string_of_json v))
          fields
    | _ -> []
  in
  opt_string_json (accepted_line_repo_hash_of_remotes remotes)

let append_payload_json ~path ~payload =
  match
    append_payload_decision ~path:(string_or_empty path) ~payload
      ~serialize_error:(field_string "serialize_error" payload)
  with
  | Ok plan -> J.obj [ ("ok", J.bool true); ("plan", plan) ]
  | Error e -> J.obj [ ("ok", J.bool false); ("error", e) ]

let update_thread_product_sku_json ~thread_id ~update =
  update_thread_product_sku_decision (client_of_params [ update ])
    ~thread_id:(string_or_empty thread_id) ~update
    ~send_error:(queue_send_error_of_params [ update ])

let debug_assertions_of auth_manager =
  bool_of_json false (field_or_null "debug_assertions" auth_manager)

let capture_file_of auth_manager =
  analytics_capture_file_from_env
    ~debug_assertions:(debug_assertions_of auth_manager)
    (match field_string "capture_file" auth_manager with
     | Some _ as path -> path
     | None -> Sys.getenv_opt analytics_events_capture_file_env_var)

let new_with_event_transport_json ~auth_manager ~base_url ~analytics_enabled
    ~event_transport:_ =
  new_with_event_transport_decision
    ~base_url:(chatgpt_base_url_of_json base_url)
    ~analytics_enabled:(analytics_enabled_of_json analytics_enabled)
    ~debug_assertions:(debug_assertions_of auth_manager)
    ~capture_file:(capture_file_of auth_manager)
    ~capture_initialize_error:(field_string "capture_initialize_error" auth_manager)

let new_with_runtime_json ~auth_manager ~base_url ~analytics_enabled
    ~runtime_auth ~api_key_headers =
  new_with_runtime_decision
    ~base_url:(chatgpt_base_url_of_json base_url)
    ~analytics_enabled:(analytics_enabled_of_json analytics_enabled)
    ~runtime_auth_present:(runtime_auth <> J.Null)
    ~api_key_headers:(headers_of_json api_key_headers)
    ~debug_assertions:(debug_assertions_of auth_manager)
    ~capture_file:(capture_file_of auth_manager)
    ~capture_initialize_error:(field_string "capture_initialize_error" auth_manager)

let track_plugin_measurements_json ~input =
  track_plugin_measurements_decision (client_of_params [ input ])
    ~send_error:(queue_send_error_of_params [ input ]) ~input

let track_skill_invocations_json ~tracking ~invocations =
  track_skill_invocations_decision (client_of_params [ tracking ])
    ~send_error:(queue_send_error_of_params [ tracking ]) ~tracking ~invocations

let track_artifact_operation_json ~tracking ~operation =
  track_custom (client_of_params [ tracking ])
    ~send_error:(queue_send_error_of_params [ tracking ]) "ArtifactOperation"
    (J.obj [ ("tracking", tracking); ("operation", operation) ])

let track_initialize_json ~connection_id ~params ~product_client_id
    ~rpc_transport =
  track_initialize_decision (client_of_params [ params ])
    ~send_error:(queue_send_error_of_params [ params ]) ~connection_id ~params
    ~product_client_id ~rpc_transport

let track_subagent_thread_started_json ~input = ti "SubAgentThreadStarted" input

let track_guardian_session_event_json ~thread_id ~event =
  track_guardian_session_event_decision (client_of_params [ event ])
    ~send_error:(queue_send_error_of_params [ event ])
    ~thread_id:(string_or_empty thread_id) ~event

let track_collab_tool_call_json ~turn_id ~item ~started_at_ms ~completed_at_ms =
  track_collab_tool_call_decision (client_of_params [ item ])
    ~send_error:(queue_send_error_of_params [ item ])
    ~turn_id:(string_or_empty turn_id) ~item
    ~started_at_ms:(int64_of_json 0L started_at_ms)
    ~completed_at_ms:(int64_of_json 0L completed_at_ms)

let track_code_mode_tool_call_json ~input = ti "CodeModeToolCall" input
let track_control_tool_call_json ~input = ti "ControlToolCall" input

let track_guardian_review_json ~tracking ~result ~completed_at_ms ~elapsed =
  track_custom (client_of_params [ tracking ])
    ~send_error:(queue_send_error_of_params [ tracking ]) "GuardianReview"
    (guardian_review_event_params ~tracking ~result
       ~completed_at_ms:(int64_of_json 0L completed_at_ms)
       ~elapsed_ms:(elapsed_ms_of_json elapsed))

let track_app_mentioned_json ~tracking ~mentions =
  track_app_mentioned_decision (client_of_params [ tracking ])
    ~send_error:(queue_send_error_of_params [ tracking ]) ~tracking ~mentions

let track_app_used_json ~tracking ~app ~elicitation_type =
  track_app_used_decision (client_of_params [ tracking; app ])
    ~send_error:(queue_send_error_of_params [ tracking; app ]) ~tracking ~app
    ~elicitation_type

let track_mcp_tool_call_elicitation_json ~input =
  ti "McpToolCallElicitation" input

let track_hook_run_json ~tracking ~hook =
  track_custom (client_of_params [ tracking ])
    ~send_error:(queue_send_error_of_params [ tracking ]) "HookRun"
    (J.obj [ ("tracking", tracking); ("hook", hook) ])

let track_plugin_used_json ~tracking ~plugin =
  track_plugin_used_decision (client_of_params [ tracking; plugin ])
    ~send_error:(queue_send_error_of_params [ tracking; plugin ]) ~tracking
    ~plugin

let track_plugin_install_requested_json ~tracking ~request =
  track_custom (client_of_params [ tracking ])
    ~send_error:(queue_send_error_of_params [ tracking ])
    "PluginInstallRequested"
    (J.obj [ ("tracking", tracking); ("request", request) ])

let track_compaction_json ~event = ti "Compaction" event

let track_realtime_session_updated_json ~thread_id ~realtime_session_id =
  enqueue_fact client_default ~send_error:None
    (plain_fact "RealtimeSessionUpdated"
       [ ("thread_id", thread_id);
         ("realtime_session_id", realtime_session_id) ])

let track_guardian_v2_event_json ~event = ti "GuardianV2" event
let track_goal_event_json ~event = ti "Goal" event

let track_model_fallback_json ~event =
  track_custom (client_of_params [ event ])
    ~send_error:(queue_send_error_of_params [ event ]) "ModelFallback"
    (J.obj
       [ ("event", event); ("occurred_at_ms", J.int64 (S.now_unix_millis ())) ])

let track_thread_hint_status_json ~event = ti "ThreadHintStatus" event
let track_mcp_runtime_refresh_json ~event = ti "McpRuntimeRefresh" event
let track_image_preparation_json ~fact = ti "ImagePreparation" fact
let track_turn_resolved_config_json ~fact = ti "TurnResolvedConfig" fact
let track_turn_token_usage_json ~fact = ti "TurnTokenUsage" fact
let track_turn_profile_json ~fact = ti "TurnProfile" fact
let track_turn_codex_error_json ~fact = ti "TurnCodexError" fact

let track_accepted_user_input_json ~turn_id ~used_dictation =
  track_custom client_default ~send_error:None "AcceptedUserInput"
    (J.obj [ ("turn_id", turn_id); ("used_dictation", used_dictation) ])

let track_plugin_installed_json ~plugin =
  track_plugin_state_decision (client_of_params [ plugin ])
    ~send_error:(queue_send_error_of_params [ plugin ]) ~plugin
    ~state:"Installed" ~already_event_metadata:true

let track_plugin_install_failed_json ~plugin ~source ~error_type
    ~sub_error_type =
  track_custom (client_of_params [ plugin ])
    ~send_error:(queue_send_error_of_params [ plugin ]) "PluginInstallFailed"
    (J.obj
       [ ("plugin", plugin); ("source", source);
         ("error_type", error_type); ("sub_error_type", sub_error_type) ])

let track_external_agent_config_import_completed_json ~input =
  ti "ExternalAgentConfigImportCompleted" input

let track_external_agent_config_import_failure_json ~input =
  ti "ExternalAgentConfigImportFailure" input

let track_plugin_state_json state plugin =
  track_plugin_state_decision (client_of_params [ plugin ])
    ~send_error:(queue_send_error_of_params [ plugin ]) ~plugin ~state
    ~already_event_metadata:false

let track_plugin_uninstalled_json ~plugin =
  track_plugin_state_json "Uninstalled" plugin

let track_plugin_enabled_json ~plugin = track_plugin_state_json "Enabled" plugin
let track_plugin_disabled_json ~plugin =
  track_plugin_state_json "Disabled" plugin

let record_fact_json ~input =
  enqueue_fact (client_of_params [ input ])
    ~send_error:(queue_send_error_of_params [ input ]) input

let track_response_json ~connection_id ~request_id ~response =
  track_response_decision (client_of_params [ response ])
    ~send_error:(queue_send_error_of_params [ response ]) ~connection_id
    ~request_id ~response ~thread_originator:J.Null

let track_response_with_thread_originator_json ~connection_id ~request_id
    ~response ~thread_originator =
  track_response_decision (client_of_params [ response ])
    ~send_error:(queue_send_error_of_params [ response ]) ~connection_id
    ~request_id ~response ~thread_originator

let track_error_response_json ~connection_id ~request_id ~error ~error_type =
  enqueue_fact (client_of_params [ error ])
    ~send_error:(queue_send_error_of_params [ error ])
    (plain_fact "ErrorResponse"
       [ ("connection_id", connection_id); ("request_id", request_id);
         ("error", error); ("error_type", error_type) ])

let track_server_request_json ~connection_id ~request =
  enqueue_fact (client_of_params [ request ])
    ~send_error:(queue_send_error_of_params [ request ])
    (plain_fact "ServerRequest"
       [ ("connection_id", connection_id); ("request", request) ])

let track_server_response_json ~completed_at_ms ~response =
  enqueue_fact (client_of_params [ response ])
    ~send_error:(queue_send_error_of_params [ response ])
    (plain_fact "ServerResponse"
       [ ("completed_at_ms", completed_at_ms); ("response", response) ])

let track_effective_permissions_approval_response_json ~completed_at_ms
    ~request_id ~response =
  enqueue_fact (client_of_params [ response ])
    ~send_error:(queue_send_error_of_params [ response ])
    (plain_fact "EffectivePermissionsApprovalResponse"
       [ ("completed_at_ms", completed_at_ms); ("request_id", request_id);
         ("response", response) ])

let track_server_request_aborted_json ~completed_at_ms ~request_id =
  enqueue_fact client_default ~send_error:None
    (plain_fact "ServerRequestAborted"
       [ ("completed_at_ms", completed_at_ms); ("request_id", request_id) ])

let codex_artifact_operation_event_request_json ~tracking ~operation =
  codex_artifact_operation_event_request ~tracking ~operation

let without_session_json () = guardian_result_without_session
let from_session_json ~params = guardian_result_from_session params
let codex_app_metadata_json ~tracking ~app = codex_app_metadata ~tracking ~app
let codex_plugin_metadata_json ~plugin = codex_plugin_metadata plugin

let codex_plugin_install_requested_metadata_json ~tracking ~request =
  codex_plugin_install_requested_metadata ~tracking ~request

let codex_compaction_event_params_json ~input ~session_id ~app_server_client
    ~runtime ~thread_source ~subagent_source ~parent_thread_id =
  codex_compaction_event_params ~input ~session_id ~app_server_client ~runtime
    ~thread_source ~subagent_source ~parent_thread_id

let codex_goal_event_params_json ~input ~session_id ~app_server_client ~runtime
    ~thread_source ~subagent_source ~parent_thread_id =
  codex_goal_event_params ~input ~session_id ~app_server_client ~runtime
    ~thread_source ~subagent_source ~parent_thread_id

let codex_plugin_used_metadata_json ~tracking ~plugin =
  codex_plugin_used_metadata ~tracking ~plugin

let codex_hook_run_metadata_json ~tracking ~hook =
  codex_hook_run_metadata ~tracking ~hook

let current_runtime_metadata_json () = current_runtime_metadata ()

let subagent_thread_started_event_request_json ~input =
  subagent_thread_started_event_request input

let subagent_source_name_json ~subagent_source =
  J.str (subagent_source_name subagent_source)

let build_track_events_context_json ~model_slug ~thread_id ~turn_id
    ~product_client_id ~turn_metadata =
  build_track_events_context ~model_slug ~thread_id ~turn_id
    ~product_client_id ~turn_metadata

let tracked_tool_item_id_json ~item = opt_string_json (tracked_tool_item_id item)

let normalize_path_for_skill_id_json ~repo_url ~repo_root ~skill_path =
  let skill_string = string_or_empty skill_path in
  let abs_path =
    match field_string "abs_path" skill_path with
    | Some _ as abs -> abs
    | None -> if starts_with "/" skill_string then Some skill_string else None
  in
  J.str
    (normalize_path_for_skill_id ~repo_url:(string_of_json repo_url)
       ~repo_root:(string_of_json repo_root) ~skill_path:skill_string ~abs_path
       ~resolved_path:(field_string "resolved_path" skill_path)
       ~resolved_root:(field_string "resolved_root" skill_path))

let retain_http_events_json ~events ~product_sku ~transport =
  retain_http_events_decision
    ~events:(match events with J.Arr xs -> xs | _ -> [])
    ~product_sku ~transport
