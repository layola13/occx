(* Completeness deepening round 50 (2026-12-25): statsig
   evaluations / HTTP adapter / telemetry execution本体,
   semantic 1:1 at 52baeae.  Transcribes statsig/src whole —
   lib.rs (StatsigHttpClient over the configured pool:
   accept-encoding forced identity by HeaderMap insert,
   any non-identity content-encoding rejected, chunked body
   accumulation with saturating length and the first chunk
   crossing the byte limit failing with limit+actual, final
   URL in response extensions, map_error timeout > policy >
   url-stripped message), evaluations.rs (Gate/DynamicConfig
   local reads scoped to the initial auth owner, sdk_reason
   ladder, one process runtime shared by embedded callers,
   worker loop: bootstrap_in_progress first, previous values
   shut down before a re-bootstrap, refresh keeps values on
   failure, bootstrap failure publishes its category —
   waiting_auth included — while only the update metric is
   suppressed for waiting_auth, sleep 600s with values /
   60s without, auth-generation wake predicate, finish only
   when the last Arc drops), StatsigEvaluations::start
   ladder (client- key gate before any auth work, auth +
   refresh-failure filter = waiting_auth, owner capture,
   ChatGPT bootstrap vs API-key direct initialize vs
   unsupported sign-in, tier from statsigEnvironment else
   production, pool without redirects/request-logging,
   options tier/runtime/http-client/no-caching, bootstrap
   initialize_local vs RequireFresh 10s initialize,
   is_current re-check), refresh/shutdown, anonymous_user,
   and telemetry.rs (classify_failure chain order, bounded
   metric tags, invalid_name retry, snapshot histograms
   only on success).  SDK/pool/clock primitives are host
   callbacks with the same ordering.  Overlap registered
   only: wire shapes from Codex_statsig_wire_payloads,
   boundary constants from Codex_statsig_native_boundary;
   nothing replaced.  ococ overlap unchanged. *)

module W = Codex_statsig_wire_payloads

let registry =
  [
    "lib reexports bootstrap context gate config identity runtime";
    "http client wraps configured pool proxy tls policy";
    "http send accept encoding insert identity replaces";
    "http send method uri version headers body timeout forwarded";
    "http response any non identity content encoding rejected";
    "http response encoding compare ascii case insensitive";
    "http body chunk accumulate saturating length";
    "http body limit first crossing chunk limit actual";
    "http body at limit exactly accepted";
    "http final url inserted response extensions";
    "http map error timeout network timeout duration";
    "http map error policy denied fixed message";
    "http map error other message without url";
    "evaluations timeout ten seconds";
    "evaluations initialize retry sixty seconds";
    "evaluations refresh interval six hundred seconds";
    "gate read cached value default false";
    "gate read telemetry name gate reason";
    "config read cached object default empty";
    "config read telemetry name config reason";
    "current evaluations no runtime pre setup";
    "current evaluations stale owner identity changed";
    "current evaluations published error reason passthrough";
    "sdk reason unrecognized suffix";
    "sdk reason no values uninitialized";
    "sdk reason otherwise evaluated";
    "identity account or installation variants";
    "runtime current weak upgrade poison recovered";
    "runtime start process existing shared returned";
    "runtime start publishes bootstrap in progress first";
    "runtime auth change receiver account only";
    "worker publish closed breaks loop";
    "worker generation borrow and update snapshot";
    "worker current values filtered is current";
    "worker refresh when current values present";
    "worker rebootstrap shuts down previous first";
    "worker bootstrap urls initialize rgstr sdk exception";
    "worker disable all logging negated exposure flag";
    "worker bootstrap success publishes values";
    "worker bootstrap failure publishes category";
    "worker waiting auth failure still publishes";
    "worker refresh failure keeps previous values";
    "worker update metric suppressed waiting auth only";
    "worker update metric operation refresh bootstrap";
    "worker failure debug log line";
    "worker sleep refresh interval when values ok";
    "worker sleep retry interval when error published";
    "worker wake owner generation always";
    "worker wake any generation only retry wait";
    "worker plain sleep installation identity";
    "worker shutdown publishes shutdown shuts values";
    "runtime finish only last arc into inner";
    "runtime finish drop receiver await worker flush";
    "bootstrap user flatten identity environment rename";
    "start sdk key client prefix nonempty suffix gate";
    "start account auth factory refresh failure waiting";
    "start owner capture changed wording";
    "start chatgpt backend without redirects bootstrap";
    "start chatgpt auth tokens bootstrap same";
    "start api key no bootstrap apikey anonymous";
    "start other sign in unsupported wording";
    "start installation anonymous no owner";
    "start tier environment else production";
    "start pool api route no redirects no request logging";
    "start options tier runtime http client caching off";
    "start bootstrap initialize local bytes";
    "start direct initialize require fresh ten seconds";
    "start is current recheck changed wording";
    "refresh ensure current changed wording";
    "refresh clones current user update require fresh";
    "is current owner none or owner current";
    "shutdown two seconds result ignored";
    "anonymous user ua stable id custom ids";
    "anonymous user custom attrs builder order locale";
    "telemetry policy denied constant";
    "telemetry classify policy chain first";
    "telemetry classify http timeout policy network status";
    "telemetry classify sdk timeout variants";
    "telemetry classify sdk network policy message";
    "telemetry classify sdk http status validated";
    "telemetry classify sdk no values invalid other";
    "telemetry classify json invalid response";
    "telemetry classify context auth http waiting labels";
    "telemetry evaluation counter tags invalid name retry";
    "telemetry update tags result failure status presence";
    "telemetry snapshot histograms success sdk only clamped";
  ]

let registry_count = List.length registry

(* ---------- lib.rs: HTTP adapter executed over chunks ---------- *)

(* HeaderMap::insert: replaces the first existing entry in
   place (dropping later duplicates), appends when absent.
   Header names compare ASCII case-insensitively. *)
let header_insert headers name value =
  let lower = String.lowercase_ascii in
  let rec go replaced acc = function
    | [] ->
        List.rev (if replaced then acc else (name, value) :: acc)
    | (n, v) :: rest ->
        if lower n = lower name then
          if replaced then go true acc rest
          else go true ((name, value) :: acc) rest
        else go replaced ((n, v) :: acc) rest
  in
  go false [] headers

type http_request = {
  method_ : string;
  uri : string;
  version : string;
  headers : (string * string) list;
  body : string;
}

type http_response = {
  status : int;
  headers : (string * string) list;
  body : string;
  final_url : string option; (* response extension *)
}

type adapter_error =
  | Network_timeout of int (* timeout, ms *)
  | Network of string
  | Network_response_too_large of { limit : int; actual : int }

let policy_denied = "Statsig request denied by network policy"
let encoding_error = "unexpected Statsig response encoding"

type pool_error =
  | Pool_timeout
  | Pool_policy
  | Pool_other of string (* already url-stripped by caller *)

let map_error ~timeout_ms = function
  | Pool_timeout -> Network_timeout timeout_ms
  | Pool_policy -> Network policy_denied
  | Pool_other message -> Network message

(* send: force accept-encoding, forward method/uri/version/
   headers/body/timeout to the pool, reject any non-identity
   content-encoding value before reading the body, then
   accumulate chunks; the first chunk whose saturating
   cumulative length crosses the limit fails reporting that
   cumulative actual.  Success carries the final URL. *)
let http_send ~pool ~timeout_ms ~response_body_byte_limit
    (request : http_request) =
  let request =
    { request with
      headers = header_insert request.headers "accept-encoding" "identity" }
  in
  match pool ~request ~timeout_ms with
  | Error e -> Error (map_error ~timeout_ms e)
  | Ok (status, headers, chunks, final_url) ->
      let encodings =
        List.filter_map
          (fun (n, v) ->
            if String.lowercase_ascii n = "content-encoding" then Some v
            else None)
          headers
      in
      if
        List.exists
          (fun e -> String.lowercase_ascii e <> "identity")
          encodings
      then Error (Network encoding_error)
      else
        let rec accumulate total acc = function
          | [] ->
              Ok
                { status;
                  headers;
                  body = String.concat "" (List.rev acc);
                  final_url = Some final_url }
          | Error e :: _ -> Error (map_error ~timeout_ms e)
          | Ok chunk :: rest ->
              let actual = total + String.length chunk in
              (match response_body_byte_limit with
               | Some limit when actual > limit ->
                   Error (Network_response_too_large { limit; actual })
               | _ -> accumulate actual (chunk :: acc) rest)
        in
        accumulate 0 [] chunks

(* ---------- evaluations.rs: reads ---------- *)

let evaluation_timeout_s = 10
let initialize_retry_interval_s = 60
let refresh_interval_s = 600
let shutdown_timeout_s = 2

let sdk_reason = W.sdk_reason

(* Published state: Err(reason) or Ok(values, owner_current). *)
type 'a published = ('a * bool, string) result

let current_evaluations ~runtime_present published =
  if not runtime_present then Error "pre_setup"
  else
    match published with
    | Error reason -> Error reason
    | Ok (values, owner_current) ->
        if owner_current then Ok values else Error "identity_changed"

(* Gate::is_enabled / DynamicConfig::value: local read,
   default false / empty object, telemetry always recorded
   with kind gate/config and the bounded reason. *)
let gate_read ~runtime_present published ~sdk_gate ~record name =
  let value, reason =
    match current_evaluations ~runtime_present published with
    | Ok values ->
        let v, sdk_r = sdk_gate values name in
        (v, sdk_reason sdk_r)
    | Error reason -> (false, reason)
  in
  record ~name ~kind:"gate" ~reason;
  value

let config_read ~runtime_present published ~sdk_config ~record name =
  let value, reason =
    match current_evaluations ~runtime_present published with
    | Ok values ->
        let v, sdk_r = sdk_config values name in
        (v, sdk_reason sdk_r)
    | Error reason -> ([], reason)
  in
  record ~name ~kind:"config" ~reason;
  value

(* ---------- worker loop executed over rounds ---------- *)

type worker_round_input = {
  published : (string * bool, string) result;
      (* values id + owner_current, or Err reason *)
  update : (string, string) result;
      (* Ok new values id (bootstrap) / Ok same (refresh);
         Error failure category *)
  status : int option;
}

type worker_round_output = {
  refresh : bool;
  publish : (string * bool, string) result;
  shutdown_previous : string option;
  record_metric : bool;
  operation : string;
  failure : string option;
  status : int option;
  debug_log : bool;
  sleep_s : int;
}

(* One loop iteration.  Refresh iff current (owner-current)
   values are published.  Bootstrap first replaces the
   published state with Err(bootstrap_in_progress) and shuts
   the previous values down, then publishes Ok on success or
   Err(category) on failure — waiting_auth publishes too;
   only its update metric is suppressed.  A failed refresh
   publishes nothing (previous values stay).  Sleep is
   chosen from the post-update published state. *)
let worker_round input =
  let current =
    match input.published with
    | Ok (values, true) -> Some values
    | _ -> None
  in
  let refresh = current <> None in
  let shutdown_previous =
    if refresh then None
    else
      match input.published with Ok (values, _) -> Some values | Error _ -> None
  in
  let failure, publish =
    match input.update with
    | Ok values ->
        if refresh then (None, input.published)
        else (None, Ok (values, true))
    | Error category ->
        if refresh then (Some category, input.published)
        else (Some category, Error category)
  in
  { refresh;
    publish;
    shutdown_previous;
    record_metric = failure <> Some "waiting_auth";
    operation = (if refresh then "refresh" else "bootstrap");
    failure;
    status = (if failure = None then None else input.status);
    debug_log = failure <> None;
    sleep_s =
      (match publish with
       | Ok _ -> refresh_interval_s
       | Error _ -> initialize_retry_interval_s) }

(* Auth-change wake: owner generation movement always wakes;
   any generation movement wakes only a retry-interval wait.
   Installation identity has no channel: plain sleep. *)
let worker_wake ~account_identity ~interval_s ~owner_changed
    ~generation_changed =
  account_identity
  && (owner_changed
     || (interval_s = initialize_retry_interval_s && generation_changed))

let bootstrap_urls =
  [ ("initialize", "https://ab.chatgpt.com/v1/initialize");
    ("log_event", "https://ab.chatgpt.com/v1/rgstr");
    ("sdk_exception", "https://ab.chatgpt.com/v1/sdk_exception") ]

let disable_all_logging ~exposure_logging_enabled =
  not exposure_logging_enabled

(* start_process: an existing live runtime is returned
   unchanged; otherwise the channel starts at
   Err(bootstrap_in_progress).  finish acts only when the
   caller held the last Arc: drop receiver, await worker. *)
let start_process ~existing =
  match existing with
  | Some runtime -> (runtime, false)
  | None -> ("new-runtime", true)

let initial_published : (string * bool, string) result =
  Error "bootstrap_in_progress"

let finish ~last_arc =
  if last_arc then [ "drop_evaluations_receiver"; "await_worker_flush" ]
  else []

let worker_shutdown_publish : (string * bool, string) result =
  Error "shutdown"

(* ---------- StatsigEvaluations::start ladder ---------- *)

let sdk_key_valid key =
  String.length key > 7
  && String.sub key 0 7 = "client-"

let sdk_key_error = "Statsig requires a client SDK key"
let owner_changed_error =
  "Codex authentication changed during Statsig setup"
let unsupported_error =
  "This Codex sign-in method is unsupported by Statsig"
let refresh_changed_error = "Codex authentication changed"

type auth_kind =
  | Chatgpt
  | Chatgpt_auth_tokens
  | Api_key
  | Other_sign_in

type identity =
  | Account of {
      auth : (auth_kind * bool) option;
          (* auth kind + refresh_failure present *)
      owner : bool; (* owner captured *)
    }
  | Installation

type start_plan =
  | Start_error of string (* bounded category or wording *)
  | Start_bootstrap of { tier : string }
  | Start_direct of { auth_method : string; tier : string }

(* Order: key gate first; account auth missing or carrying a
   refresh failure is waiting_auth; owner capture failure is
   the changed wording; ChatGPT kinds bootstrap through the
   backend (auth-context / http failures keep their bounded
   categories), API key initializes directly as apikey,
   other sign-in is unsupported, installation is anonymous.
   Tier comes from the bootstrap environment, else
   production — including on the direct paths. *)
let start_plan ~sdk_key ~identity ~bootstrap =
  if not (sdk_key_valid sdk_key) then Start_error sdk_key_error
  else
    match identity with
    | Installation ->
        Start_direct { auth_method = "anonymous"; tier = "production" }
    | Account { auth = None; _ } -> Start_error "waiting_auth"
    | Account { auth = Some (_, true); _ } -> Start_error "waiting_auth"
    | Account { owner = false; _ } -> Start_error owner_changed_error
    | Account { auth = Some (Api_key, false); _ } ->
        Start_direct { auth_method = "apikey"; tier = "production" }
    | Account { auth = Some (Other_sign_in, false); _ } ->
        Start_error unsupported_error
    | Account { auth = Some ((Chatgpt | Chatgpt_auth_tokens), false); _ } -> (
        match bootstrap with
        | Error category -> Start_error category
        | Ok tier ->
            Start_bootstrap
              { tier =
                  (match tier with
                   | Some t -> t
                   | None -> "production") })

(* Pool + options assembly, in upstream order. *)
let start_options ~tier =
  [ "pool=route_aware_without_redirects_or_request_logging";
    "route_class=api";
    "environment_tier=" ^ tier;
    "runtime_handle=current";
    "http_client=statsig_pool_adapter";
    "disable_all_caching=true" ]

let initialize_step = function
  | Start_bootstrap _ -> "initialize_local_bootstrap_bytes"
  | Start_direct _ ->
      "initialize_with_opts_timeout_10s_require_fresh"
  | Start_error _ -> "none"

(* Post-initialize and pre-refresh currency gates. *)
let start_finish ~owner_current =
  if owner_current then Ok () else Error owner_changed_error

let refresh_plan ~owner_current =
  if not owner_current then Error refresh_changed_error
  else
    Ok
      [ "clone_current_user";
        "update_user_timeout_10s_require_fresh" ]

let is_current ~has_owner ~owner_current =
  (not has_owner) || owner_current

let shutdown_plan = [ "shutdown_timeout_2s"; "ignore_result" ]

let anonymous_user = W.anonymous_user

(* ---------- telemetry.rs ---------- *)

type failure_shape =
  | Policy_in_chain
  | Http_error of { is_timeout : bool; is_policy : bool; status : int option }
  | Sdk_timeout
  | Sdk_network of string
  | Sdk_http of int
  | Sdk_no_values
  | Sdk_invalid_response
  | Sdk_other
  | Json_error
  | Context_auth of int option
  | Context_http of int option
  | Context_waiting_auth
  | Other_error

(* Chain order: policy anywhere first, then the outermost
   typed error.  SDK Http status passes StatusCode::from_u16
   (100..=999) or drops to None.  Only the fixed context
   labels auth/http/waiting_auth survive; else other. *)
let classify_failure = function
  | Policy_in_chain -> ("policy", None)
  | Http_error { is_timeout; is_policy; status } ->
      ( (if is_timeout then "timeout"
         else if is_policy then "policy"
         else "network"),
        status )
  | Sdk_timeout -> ("timeout", None)
  | Sdk_network message ->
      if message = policy_denied then ("policy", None)
      else ("network", None)
  | Sdk_http status ->
      ("http", if status >= 100 && status <= 999 then Some status else None)
  | Sdk_no_values -> ("no_values", None)
  | Sdk_invalid_response -> ("invalid_response", None)
  | Sdk_other -> ("other", None)
  | Json_error -> ("invalid_response", None)
  | Context_auth status -> ("auth", status)
  | Context_http status -> ("http", status)
  | Context_waiting_auth -> ("waiting_auth", None)
  | Other_error -> ("other", None)

(* evaluation(): counter with name/kind/reason; an invalid
   name component retries once as invalid_name. *)
let evaluation_metric ~record ~name ~kind ~reason =
  match record ~name ~kind ~reason with
  | Ok () -> [ name ]
  | Error (`Invalid_tag | `Empty_tag) ->
      let _ = record ~name:"invalid_name" ~kind ~reason in
      [ name; "invalid_name" ]
  | Error `Other -> [ name ]

let update_tags = W.update_tags

(* Snapshot histograms: success with an SDK only, counts
   clamped to i64::MAX (negative impossible from usize). *)
let snapshot_histograms ~failure ~sdk_counts =
  match (failure, sdk_counts) with
  | None, Some (gates, configs) ->
      [ ("codex.statsig.snapshot.gates", max 0 gates);
        ("codex.statsig.snapshot.configs", max 0 configs) ]
  | _ -> []

let production_agrees () =
  W.worker_publish_on_bootstrap_failure "waiting_auth"
  = Some (W.Read_failed "waiting_auth")
  && W.classify_failure (W.Failure_sdk_http 1000) = ("http", None)
  && W.classify_failure (W.Failure_sdk_http 503) = ("http", Some 503)
  && W.adapter_request_headers
       [ ("x-a", "1"); ("Accept-Encoding", "gzip"); ("x-b", "2") ]
     = [ ("x-a", "1"); ("accept-encoding", "identity"); ("x-b", "2") ]
  && (worker_round
        { published = Error "bootstrap_in_progress";
          update = Error "waiting_auth";
          status = None })
       .publish
     = Error "waiting_auth"
  && (worker_round
        { published = Ok ("v1", true);
          update = Error "network";
          status = Some 503 })
       .publish
     = Ok ("v1", true)
  && sdk_key_valid "client-x"
  && not (sdk_key_valid "client-")
  && not (sdk_key_valid "server-x")
  && start_plan ~sdk_key:"client-x" ~identity:Installation
       ~bootstrap:(Ok None)
     = Start_direct { auth_method = "anonymous"; tier = "production" }
  && classify_failure (Sdk_http 99) = ("http", None)
  && header_insert [] "accept-encoding" "identity"
     = [ ("accept-encoding", "identity") ]
  && (match
        http_send
          ~pool:(fun ~request:_ ~timeout_ms:_ ->
            Ok
              ( 200,
                [ ("content-encoding", "Identity") ],
                [ Ok "ab"; Ok "cd" ],
                "https://ab.chatgpt.com/v1/initialize" ))
          ~timeout_ms:10_000 ~response_body_byte_limit:(Some 4)
          ({ method_ = "POST";
             uri = "https://ab.chatgpt.com/v1/initialize";
             version = "HTTP/1.1";
             headers = [];
             body = "{}" }
           : http_request)
      with
      | Ok response ->
          response.body = "abcd"
          && response.final_url
             = Some "https://ab.chatgpt.com/v1/initialize"
      | Error _ -> false)
