(* Provider statsig wire payload semantics.

   Scope (COVERAGE long tail: "statsig SDK internals (external
   crate, boundary transcribed)"): the payload half of the
   oai-statsig-rust-client boundary. Codex_statsig_native_boundary
   transcribed construction options, URLs, intervals and read
   defaults; this module transcribes what crosses the wire:
   the StatsigUser JSON shape, the anonymous user built in
   statsig/src/evaluations.rs, the backend bootstrap request
   and unwrap (backend-client/src/client/statsig.rs), the
   initialize request shape pinned by
   statsig/src/http_client_tests.rs (POST .../initialize?k=,
   content-type application/json, body {"user":{...}}), the
   evaluations response tables the SDK reads gates/configs
   from, exposure (rgstr) event batching under
   with_disable_all_logging, the sdk_exception report shape,
   the HTTP adapter body-limit/encoding/error mapping of
   statsig/src/lib.rs, and the failure classification +
   metric tag tables of statsig/src/telemetry.rs.

   The SDK key value is credential-shaped: it is carried as
   an opaque parameter into the query string and never
   transcribed as a constant. Gate/config evaluation itself
   (hashing, rule matching) is server-side for initialize
   responses and SDK-internal for bootstrap payloads; the
   tables below are the evaluated values exactly as read.
   No network is touched. Reuse: Codex_json executed,
   Codex_encoding_utilities percent-encoding for the query,
   sending stays the sqrequest subprocess engine. *)

module J = Codex_json
module U = Codex_encoding_utilities
module Boundary = Codex_statsig_native_boundary

(* ================================================================== *)
(* 1. StatsigUser JSON shape                                          *)
(* ================================================================== *)

(* StatsigUser serialization (statsig_client): userID,
   customIDs, email, ip, userAgent, country, locale,
   appVersion, custom, privateAttributes. Empty maps and
   absent optionals are omitted. Custom values are strings
   in every codex construction site. *)
type statsig_user = {
  user_id : string;
  custom_ids : (string * string) list;
  email : string option;
  ip : string option;
  user_agent : string option;
  country : string option;
  locale : string option;
  app_version : string option;
  custom : (string * string) list;
  private_attributes : (string * string) list;
}

let empty_user user_id =
  { user_id;
    custom_ids = [];
    email = None;
    ip = None;
    user_agent = None;
    country = None;
    locale = None;
    app_version = None;
    custom = [];
    private_attributes = [] }

let string_map_json pairs =
  J.obj (List.map (fun (key, value) -> (key, J.str value)) pairs)

let user_to_json user =
  let optional name = function
    | None -> []
    | Some value -> [ (name, J.str value) ]
  in
  let map_field name pairs =
    if pairs = [] then [] else [ (name, string_map_json pairs) ]
  in
  J.obj
    ([ ("userID", J.str user.user_id) ]
     @ map_field "customIDs" user.custom_ids
     @ optional "email" user.email
     @ optional "ip" user.ip
     @ optional "userAgent" user.user_agent
     @ optional "country" user.country
     @ optional "locale" user.locale
     @ optional "appVersion" user.app_version
     @ map_field "custom" user.custom
     @ map_field "privateAttributes" user.private_attributes)

(* Serde strictness (round 86): StatsigUser is a typed
   derive in the SDK boundary.  A duplicated known field
   (escaped spelling included) fails the decode instead of
   resolving last-wins through J.get; a wrong-typed Option
   field or map is a decode failure instead of being masked
   as absent/empty; map entries with unrepresentable values
   fail instead of being silently dropped.  Unknown fields
   (duplicated or not) stay ignored, Option fields may be
   absent or null, and duplicate map keys collapse
   last-wins like the upstream HashMap.  custom and
   privateAttributes values keep the string/number/bool
   coercion the local record shape carries; customIDs
   values are strings only. *)
let field_occurrences fields name =
  List.filter (fun (key, _) -> key = name) fields

let has_duplicate_known fields names =
  List.exists
    (fun name -> List.length (field_occurrences fields name) > 1)
    names

let collapse_map pairs =
  List.fold_left
    (fun acc (key, value) ->
      if List.mem_assoc key acc then
        List.map
          (fun (k, v) -> if k = key then (k, value) else (k, v))
          acc
      else acc @ [ (key, value) ])
    [] pairs

let string_map_of_json_strict ~coerce_scalar json =
  match json with
  | None | Some J.Null -> Some []
  | Some (J.Obj fields) ->
      let rec go acc = function
        | [] -> Some (collapse_map (List.rev acc))
        | (key, J.Str text) :: rest -> go ((key, text) :: acc) rest
        | (key, J.Num text) :: rest when coerce_scalar ->
            go ((key, text) :: acc) rest
        | (key, J.Bool flag) :: rest when coerce_scalar ->
            go ((key, string_of_bool flag) :: acc) rest
        | _ :: _ -> None
      in
      go [] fields
  | Some _ -> None

let string_map_of_json json =
  match string_map_of_json_strict ~coerce_scalar:true json with
  | Some pairs -> pairs
  | None -> []

let user_known_fields =
  [ "userID"; "customIDs"; "email"; "ip"; "userAgent"; "country";
    "locale"; "appVersion"; "custom"; "privateAttributes" ]

let user_of_json json =
  match json with
  | J.Obj fields when not (has_duplicate_known fields user_known_fields) ->
      let opt_string name =
        match field_occurrences fields name with
        | [] | [ (_, J.Null) ] -> Some None
        | [ (_, J.Str value) ] -> Some (Some value)
        | _ -> None
      in
      let map_field name coerce_scalar =
        match field_occurrences fields name with
        | [] -> Some []
        | [ (_, value) ] ->
            string_map_of_json_strict ~coerce_scalar (Some value)
        | _ -> None
      in
      (match
         ( field_occurrences fields "userID", map_field "customIDs" false,
           opt_string "email", opt_string "ip", opt_string "userAgent",
           opt_string "country", opt_string "locale",
           opt_string "appVersion", map_field "custom" true,
           map_field "privateAttributes" true )
       with
       | ( [ (_, J.Str user_id) ], Some custom_ids, Some email, Some ip,
           Some user_agent, Some country, Some locale, Some app_version,
           Some custom, Some private_attributes ) ->
           Some
             { user_id; custom_ids; email; ip; user_agent; country;
               locale; app_version; custom; private_attributes }
       | _ -> None)
  | _ -> None

(* StatsigBootstrapContext (backend-client): the JSON body of
   the bootstrap POST, snake_case field names in declaration
   order, locale omitted when absent. target_app names the
   Statsig target app the backend maps to a client SDK key;
   its value is supplied by the caller, never a constant
   here. *)
type bootstrap_context = {
  target_app : string;
  stable_id : string;
  app_version : string;
  locale : string option;
  system_name : string;
  system_version : string;
  window_type : string;
  brand_name : string;
}

let bootstrap_context_to_json context =
  J.obj
    ([ ("target_app", J.str context.target_app);
       ("stable_id", J.str context.stable_id);
       ("app_version", J.str context.app_version) ]
     @ (match context.locale with
        | None -> []
        | Some locale -> [ ("locale", J.str locale) ])
     @ [ ("system_name", J.str context.system_name);
         ("system_version", J.str context.system_version);
         ("window_type", J.str context.window_type);
         ("brand_name", J.str context.brand_name) ])

(* anonymous_user (evaluations.rs): ua-<stable_id> user id,
   stableID + source_surface_stable_id custom ids, app
   version, and the five custom attributes in builder order.
   auth_method is "apikey" for an API-key owner and
   "anonymous" for an installation identity; auth_status is
   always "logged_out" on this path. *)
let anonymous_user context auth_method =
  { (empty_user ("ua-" ^ context.stable_id)) with
    custom_ids =
      [ ("stableID", context.stable_id);
        ("source_surface_stable_id", context.stable_id) ];
    locale = context.locale;
    app_version = Some context.app_version;
    custom =
      [ ("auth_method", auth_method);
        ("auth_status", "logged_out");
        ("brand_name", context.brand_name);
        ("codex_window_type", context.window_type);
        ("systemName", context.system_name);
        ("systemVersion", context.system_version) ] }

(* ================================================================== *)
(* 2. Bootstrap request/unwrap and payload parse                      *)
(* ================================================================== *)

(* Path by backend path style; POST with auth headers and a
   10s timeout; the response unwraps statsigPayload
   (camelCase) to the raw evaluations string that is handed
   to initialize_local as bytes, unparsed by the backend
   client. *)
let bootstrap_path = function
  | `Codex_api -> "/api/codex/statsig/bootstrap"
  | `Chatgpt_api -> "/wham/statsig/bootstrap"

let bootstrap_timeout_s = 10

(* StatsigBootstrapResponse { statsig_payload: String }
   with rename_all camelCase: the payload field is
   required, a duplicated known field (escaped spelling
   included) fails the decode instead of resolving
   last-wins, and unknown fields are ignored. *)
let bootstrap_unwrap body =
  match J.of_string body with
  | Ok (J.Obj fields) -> (
      match field_occurrences fields "statsigPayload" with
      | [ (_, J.Str payload) ] -> Some payload
      | _ -> None)
  | Ok _ | Error _ -> None

(* Bootstrap payload parse (evaluations.rs Bootstrap /
   BootstrapUser): { user: { ...StatsigUser flattened,
   statsigEnvironment?: { tier?: string } } }. The tier
   defaults to "production" and is then sent on every direct
   SDK request so refresh cannot drop production-only gates
   that matched at bootstrap. *)
type bootstrap_payload = {
  bootstrap_user : statsig_user;
  bootstrap_tier : string;
}

let bootstrap_payload_parse payload =
  match J.of_string payload with
  | Error _ -> None
  | Ok (J.Obj fields) -> (
      (* Bootstrap { user: BootstrapUser }: user is required
         and a duplicated user field fails the derive;
         unknown top-level members (feature_gates and the
         rest of the SDK payload) are ignored. *)
      match field_occurrences fields "user" with
      | [ (_, (J.Obj user_fields as user_json)) ] -> (
          match user_of_json user_json with
          | None -> None
          | Some user ->
              (* statsigEnvironment is Option<StatsigEnvironment>:
                 absent or null defaults the tier to
                 "production"; a present environment is a
                 string map, so a non-string value (tier
                 included) fails the whole Bootstrap
                 deserialize, while duplicate map keys
                 collapse last-wins.  A duplicated
                 statsigEnvironment field itself is rejected
                 fail-closed (flatten duplicate handling is
                 registered, not silently claimed). *)
              let tier =
                match field_occurrences user_fields "statsigEnvironment" with
                | [] | [ (_, J.Null) ] -> Some "production"
                | [ (_, J.Obj environment) ] ->
                    if
                      List.for_all
                        (fun (_, value) ->
                          match value with J.Str _ -> true | _ -> false)
                        environment
                    then
                      match
                        List.fold_left
                          (fun acc (key, value) ->
                            if key = "tier" then
                              match value with
                              | J.Str tier -> Some tier
                              | _ -> acc
                            else acc)
                          None environment
                      with
                      | Some tier -> Some tier
                      | None -> Some "production"
                    else None
                | _ -> None
              in
              (match tier with
               | None -> None
               | Some tier ->
                   Some
                     { bootstrap_user = user; bootstrap_tier = tier }))
      | _ -> None)
  | Ok _ -> None

(* ================================================================== *)
(* 3. Initialize / refresh request shape                              *)
(* ================================================================== *)

(* The SDK posts to the initialize URL with the client key in
   the k query parameter and a JSON body whose only required
   member is user (http_client_tests.rs pins the exact
   shape). Refresh (update_user_with_opts) re-posts the
   current user the same way. FreshValuePolicy::RequireFresh
   and the 10s evaluation timeout ride the SDK options, not
   the body. *)
let initialize_url_with_key ~url ~sdk_key =
  url ^ "?k=" ^ U.percent_encode sdk_key

let initialize_headers =
  [ ("content-type", "application/json");
    ("accept-encoding", "identity") ]

let initialize_body user =
  J.to_string (J.obj [ ("user", user_to_json user) ])

let initialize_request ~sdk_key user =
  ( "POST",
    initialize_url_with_key
      ~url:Boundary.statsig_initialize_url ~sdk_key,
    initialize_headers,
    initialize_body user )

(* Evaluations response tables: feature_gates and
   dynamic_configs keyed by name, each entry carrying value,
   rule_id and the secondary exposures the SDK would log.
   Unknown top-level members (layer_configs, sdkParams,
   time, ...) are retained by name for diagnostics and never
   acted on. *)
type gate_evaluation = {
  gate_name : string;
  gate_value : bool;
  gate_rule_id : string;
  gate_reason : string;
}

type config_evaluation = {
  config_name : string;
  config_value : (string * J.t) list;
  config_rule_id : string;
  config_reason : string;
}

type evaluations = {
  gates : gate_evaluation list;
  configs : config_evaluation list;
  unknown_members : string list;
}

let empty_evaluations =
  { gates = []; configs = []; unknown_members = [] }

(* Serde strictness (round 86): the evaluations tables are
   typed maps in the SDK boundary.  A wrong-typed table,
   entry or known field fails the whole parse instead of
   being masked as empty/false/"" (a masked gate read as
   disabled and a masked config as empty, hiding a corrupt
   payload); duplicated known fields fail instead of
   resolving last-wins.  Absent tables default empty,
   unknown members and unknown entry fields are ignored,
   duplicate map keys (gate/config names, config value
   keys) collapse last-wins, and rule_id/reason may be
   absent or null. *)
let evaluations_parse payload =
  let entry_string fields name =
    match field_occurrences fields name with
    | [] | [ (_, J.Null) ] -> Some ""
    | [ (_, J.Str value) ] -> Some value
    | _ -> None
  in
  let parse_table fields name parse_entry =
    match field_occurrences fields name with
    | [] -> Some []
    | [ (_, J.Obj entries) ] ->
        let rec go acc = function
          | [] -> Some (collapse_map (List.rev acc))
          | (entry_name, entry) :: rest -> (
              match parse_entry entry_name entry with
              | Some parsed -> go ((entry_name, parsed) :: acc) rest
              | None -> None)
        in
        go [] entries
    | _ -> None
  in
  let parse_gate name entry =
    match entry with
    | J.Obj fields
      when not
             (has_duplicate_known fields [ "value"; "rule_id"; "reason" ]) -> (
        match
          ( field_occurrences fields "value",
            entry_string fields "rule_id", entry_string fields "reason" )
        with
        | [ (_, J.Bool value) ], Some rule_id, Some reason ->
            Some
              { gate_name = name; gate_value = value;
                gate_rule_id = rule_id; gate_reason = reason }
        | _ -> None)
    | _ -> None
  in
  let parse_config name entry =
    match entry with
    | J.Obj fields
      when not
             (has_duplicate_known fields [ "value"; "rule_id"; "reason" ]) -> (
        match
          ( field_occurrences fields "value",
            entry_string fields "rule_id", entry_string fields "reason" )
        with
        | [ (_, J.Obj value_fields) ], Some rule_id, Some reason ->
            Some
              { config_name = name;
                config_value = collapse_map value_fields;
                config_rule_id = rule_id; config_reason = reason }
        | _ -> None)
    | _ -> None
  in
  match J.of_string payload with
  | Error _ -> None
  | Ok (J.Obj fields) ->
      let known =
        [ "has_updates"; "hash_used"; "user"; "feature_gates";
          "dynamic_configs"; "layer_configs" ]
      in
      let scalar_ok name pred =
        match field_occurrences fields name with
        | [] -> true
        | [ (_, value) ] -> pred value
        | _ -> false
      in
      if
        has_duplicate_known fields known
        || not
             (scalar_ok "has_updates" (function
               | J.Bool _ -> true
               | _ -> false))
        || not
             (scalar_ok "hash_used" (function
               | J.Str _ -> true
               | _ -> false))
        || not
             (scalar_ok "layer_configs" (function
               | J.Obj _ -> true
               | _ -> false))
        || not
             (scalar_ok "user" (fun user ->
                  user_of_json user <> None))
      then None
      else (
        match
          ( parse_table fields "feature_gates" parse_gate,
            parse_table fields "dynamic_configs" parse_config )
        with
        | Some gates, Some configs ->
            let unknown_members =
              List.fold_left
                (fun acc (name, _) ->
                  if List.mem name known || List.mem name acc then acc
                  else acc @ [ name ])
                [] fields
            in
            Some
              { gates = List.map snd gates;
                configs = List.map snd configs; unknown_members }
        | _ -> None)
  | Ok _ -> None

(* sdk_reason (evaluations.rs): a reason ending in
   :Unrecognized reads "unrecognized", NoValues/Uninitialized
   read "no_values", everything else "evaluated". Reads with
   no runtime (including intentionally disabled) default
   false / empty with reason "pre_setup"; a stale identity
   reads "identity_changed". *)
let sdk_reason reason =
  let suffix = ":Unrecognized" in
  let ends_with text suffix =
    String.length text >= String.length suffix
    && String.sub text
         (String.length text - String.length suffix)
         (String.length suffix)
       = suffix
  in
  if ends_with reason suffix then "unrecognized"
  else if reason = "NoValues" || reason = "Uninitialized" then
    "no_values"
  else "evaluated"

type read_state =
  | Read_ready of evaluations
  | Read_pre_setup
  | Read_identity_changed
  | Read_bootstrap_in_progress
  | Read_shutdown
  | Read_failed of string

let read_state_reason = function
  | Read_ready _ -> None
  | Read_pre_setup -> Some "pre_setup"
  | Read_identity_changed -> Some "identity_changed"
  | Read_bootstrap_in_progress -> Some "bootstrap_in_progress"
  | Read_shutdown -> Some "shutdown"
  | Read_failed reason -> Some reason

let gate_read state name =
  match state with
  | Read_ready evaluations -> (
      match
        List.find_opt
          (fun gate -> gate.gate_name = name)
          evaluations.gates
      with
      | Some gate -> (gate.gate_value, sdk_reason gate.gate_reason)
      | None -> (false, "unrecognized"))
  | _ ->
      ( false,
        Option.value (read_state_reason state) ~default:"pre_setup" )

let config_read state name =
  match state with
  | Read_ready evaluations -> (
      match
        List.find_opt
          (fun config -> config.config_name = name)
          evaluations.configs
      with
      | Some config ->
          (config.config_value, sdk_reason config.config_reason)
      | None -> ([], "unrecognized"))
  | _ ->
      ( [],
        Option.value (read_state_reason state) ~default:"pre_setup" )

let evaluations_counts evaluations =
  (List.length evaluations.gates, List.length evaluations.configs)

(* ================================================================== *)
(* 4. Exposure logging (rgstr) and sdk_exception                      *)
(* ================================================================== *)

(* with_disable_all_logging(!exposure_logging_enabled): when
   exposure logging is off the SDK sends nothing to the log
   event URL, and gate/config reads stay local. When on,
   exposures batch as { events: [ { eventName, user, time,
   metadata } ], statsigMetadata } posts to the rgstr URL
   with the same k query parameter. Gate exposures carry the
   gate name, value, rule and reason in metadata; the SDK
   dedupes identical exposures inside one flush window. *)
type exposure_event = {
  exposure_name : string;
  exposure_user : statsig_user;
  exposure_time_ms : int64;
  exposure_metadata : (string * string) list;
}

let gate_exposure ~user ~time_ms gate =
  { exposure_name = "statsig::gate_exposure";
    exposure_user = user;
    exposure_time_ms = time_ms;
    exposure_metadata =
      [ ("gate", gate.gate_name);
        ("gateValue", string_of_bool gate.gate_value);
        ("ruleID", gate.gate_rule_id);
        ("reason", gate.gate_reason) ] }

let config_exposure ~user ~time_ms config =
  { exposure_name = "statsig::config_exposure";
    exposure_user = user;
    exposure_time_ms = time_ms;
    exposure_metadata =
      [ ("config", config.config_name);
        ("ruleID", config.config_rule_id);
        ("reason", config.config_reason) ] }

let exposure_event_to_json event =
  J.obj
    [ ("eventName", J.str event.exposure_name);
      ("user", user_to_json event.exposure_user);
      ("time", J.int64 event.exposure_time_ms);
      ("metadata", string_map_json event.exposure_metadata) ]

let exposure_dedupe_key event =
  event.exposure_name
  ^ "\x00" ^ event.exposure_user.user_id
  ^ "\x00"
  ^ String.concat "\x00"
      (List.map
         (fun (key, value) -> key ^ "=" ^ value)
         event.exposure_metadata)

let exposure_dedupe events =
  let rec go seen acc = function
    | [] -> List.rev acc
    | event :: rest ->
        let key = exposure_dedupe_key event in
        if List.mem key seen then go seen acc rest
        else go (key :: seen) (event :: acc) rest
  in
  go [] [] events

(* Flush decision: disabled logging drops the batch whole;
   an empty batch posts nothing; otherwise one POST carries
   the deduped events in first-seen order. *)
let exposure_flush ~exposure_logging_enabled ~sdk_key events =
  if not exposure_logging_enabled then None
  else
    match exposure_dedupe events with
    | [] -> None
    | deduped ->
        Some
          ( "POST",
            initialize_url_with_key
              ~url:Boundary.statsig_log_event_url ~sdk_key,
            initialize_headers,
            J.to_string
              (J.obj
                 [ ( "events",
                     J.arr (List.map exposure_event_to_json deduped) )
                 ]) )

(* sdk_exception: SDK-internal failures report to the
   exception URL with the same k parameter; the body names
   the exception and carries no user targeting values. *)
let sdk_exception_request ~sdk_key ~exception_name ~message =
  ( "POST",
    initialize_url_with_key
      ~url:Boundary.statsig_sdk_exception_url ~sdk_key,
    initialize_headers,
    J.to_string
      (J.obj
         [ ("exception", J.str exception_name);
           ("message", J.str message) ]) )

(* ================================================================== *)
(* 5. HTTP adapter (statsig/src/lib.rs)                               *)
(* ================================================================== *)

(* StatsigHttpClient::send: accept-encoding is forced to
   identity (insert replaces any SDK value); a response whose
   content-encoding names anything but identity (compared
   case-insensitively, any of the header values) fails with
   Network "unexpected Statsig response encoding"; the body
   accumulates chunk by chunk with saturating length and
   fails NetworkResponseTooLarge { limit, actual } the first
   chunk that crosses response_body_byte_limit; the final
   URL rides the response extensions. *)
(* HeaderMap::insert replaces the first existing entry in
   place (later duplicates dropped), appends when absent. *)
let adapter_request_headers headers =
  let rec go replaced acc = function
    | [] ->
        List.rev
          (if replaced then acc
           else ("accept-encoding", "identity") :: acc)
    | (name, value) :: rest ->
        if String.lowercase_ascii name = "accept-encoding" then
          if replaced then go true acc rest
          else go true (("accept-encoding", "identity") :: acc) rest
        else go replaced ((name, value) :: acc) rest
  in
  go false [] headers

let adapter_response_encoding_ok content_encodings =
  List.for_all
    (fun encoding ->
      String.lowercase_ascii encoding = "identity")
    content_encodings

let adapter_encoding_error = "unexpected Statsig response encoding"

type adapter_body_result =
  | Adapter_body of string
  | Adapter_body_too_large of { limit : int; actual : int }

let adapter_accumulate_body ~limit chunks =
  let rec go total acc = function
    | [] -> Adapter_body (String.concat "" (List.rev acc))
    | chunk :: rest ->
        let actual = total + String.length chunk in
        (match limit with
         | Some limit when actual > limit ->
             Adapter_body_too_large { limit; actual }
         | _ -> go actual (chunk :: acc) rest)
  in
  go 0 [] chunks

(* map_error: timeouts become NetworkTimeout(timeout), policy
   denials Network(POLICY_DENIED), everything else
   Network(error without URL). *)
let policy_denied_message = "Statsig request denied by network policy"

type adapter_error =
  | Adapter_timeout of int (* seconds *)
  | Adapter_policy_denied
  | Adapter_network of string

let adapter_map_error ~is_timeout ~is_policy ~message ~timeout_s =
  if is_timeout then Adapter_timeout timeout_s
  else if is_policy then Adapter_policy_denied
  else Adapter_network message

let adapter_error_to_string = function
  | Adapter_timeout seconds ->
      Printf.sprintf "NetworkTimeout(%ds)" seconds
  | Adapter_policy_denied -> policy_denied_message
  | Adapter_network message -> message

(* ================================================================== *)
(* 6. Telemetry classification and tags (statsig/src/telemetry.rs)    *)
(* ================================================================== *)

(* classify_failure: policy anywhere in the chain wins, then
   HTTP errors (timeout/policy/network + status), then SDK
   errors, then JSON errors, then the fixed context labels
   auth/http/waiting_auth; anything else is "other" so no
   unbounded string reaches a metric tag. *)
type failure_shape =
  | Failure_policy_in_chain
  | Failure_http of { is_timeout : bool; is_policy : bool; status : int option }
  | Failure_sdk_timeout
  | Failure_sdk_network of string
  | Failure_sdk_http of int
  | Failure_sdk_no_values
  | Failure_sdk_invalid_response
  | Failure_sdk_other
  | Failure_json
  | Failure_context_auth of int option
  | Failure_context_http of int option
  | Failure_context_waiting_auth
  | Failure_other

let classify_failure = function
  | Failure_policy_in_chain -> ("policy", None)
  | Failure_http { is_timeout; is_policy; status } ->
      let category =
        if is_timeout then "timeout"
        else if is_policy then "policy"
        else "network"
      in
      (category, status)
  | Failure_sdk_timeout -> ("timeout", None)
  | Failure_sdk_network message ->
      if message = policy_denied_message then ("policy", None)
      else ("network", None)
  | Failure_sdk_http status ->
      (* StatusCode::from_u16: outside 100..=999 drops. *)
      ("http", if status >= 100 && status <= 999 then Some status else None)
  | Failure_sdk_no_values -> ("no_values", None)
  | Failure_sdk_invalid_response -> ("invalid_response", None)
  | Failure_sdk_other -> ("other", None)
  | Failure_json -> ("invalid_response", None)
  | Failure_context_auth status -> ("auth", status)
  | Failure_context_http status -> ("http", status)
  | Failure_context_waiting_auth -> ("waiting_auth", None)
  | Failure_other -> ("other", None)

(* evaluation metric: codex.statsig.evaluation.count with
   name/kind/reason tags; an invalid name component retries
   once as "invalid_name" rather than dropping the count. *)
let evaluation_metric = "codex.statsig.evaluation.count"
let update_count_metric = "codex.statsig.update.count"
let update_duration_metric = "codex.statsig.update.duration"
let snapshot_gates_metric = "codex.statsig.snapshot.gates"
let snapshot_configs_metric = "codex.statsig.snapshot.configs"

let evaluation_tags ~name ~kind ~reason =
  [ ("name", name); ("kind", kind); ("reason", reason) ]

let evaluation_retry_name = "invalid_name"

(* update metric tags: operation, result (success/timeout/
   error), failure_category (none when absent), and
   http_status only when a failure exists. Snapshot
   histograms record only on success with an SDK present,
   counts clamped to i64::MAX. *)
let update_tags ~operation ~failure ~status =
  let result =
    match failure with
    | None -> "success"
    | Some "timeout" -> "timeout"
    | Some _ -> "error"
  in
  [ ("operation", operation);
    ("result", result);
    ( "failure_category",
      Option.value failure ~default:"none" ) ]
  @ (match failure with
     | None -> []
     | Some _ ->
         [ ( "http_status",
             match status with
             | Some code -> string_of_int code
             | None -> "none" ) ])

let snapshot_count_clamped count =
  if count < 0 then 0 else count

(* ================================================================== *)
(* 7. Refresh worker scheduling (evaluations.rs)                      *)
(* ================================================================== *)

(* One process worker: bootstrap publishes
   Err("bootstrap_in_progress") first; a failed bootstrap
   publishes the failure category (waiting_auth included;
   only its update metric is suppressed);
   a failed refresh keeps the previous values. The sleep
   between rounds is REFRESH_INTERVAL (600s) once values
   exist and INITIALIZE_RETRY_INTERVAL (60s) before; an auth
   change wakes the sleep early when the owner generation
   moves, or when any generation moves during a retry wait.
   Shutdown of replaced values and of the final values uses
   a 2s timeout, result ignored. *)
let evaluation_timeout_s = 10
let initialize_retry_interval_s = 60
let refresh_interval_s = 600
let shutdown_timeout_s = 2

let worker_sleep_interval_s ~has_values =
  if has_values then refresh_interval_s
  else initialize_retry_interval_s

let worker_wake_on_auth_change ~interval_s ~owner_changed
    ~generation_changed =
  owner_changed
  || (interval_s = initialize_retry_interval_s && generation_changed)

let worker_publish_on_bootstrap_failure failure_category =
  Some (Read_failed failure_category)

let worker_records_update_metric failure_category =
  failure_category <> Some "waiting_auth"

let worker_operation ~refresh = if refresh then "refresh" else "bootstrap"

(* Identity start order: sdk key shape is validated before
   any auth work; account identity waits for auth
   (waiting_auth), then owner, then bootstrap for ChatGPT
   sign-in, direct initialize for API key, and every other
   sign-in method is unsupported with this exact wording. *)
let unsupported_sign_in_error =
  "This Codex sign-in method is unsupported by Statsig"

let identity_changed_error =
  "Codex authentication changed during Statsig setup"

let refresh_identity_error = "Codex authentication changed"

type identity_plan =
  | Plan_bootstrap
  | Plan_direct_initialize of string (* auth_method *)
  | Plan_unsupported
  | Plan_waiting_auth

let identity_plan ~has_owner ~auth_kind =
  if not has_owner then Plan_direct_initialize "anonymous"
  else
    match auth_kind with
    | `Chatgpt | `Chatgpt_auth_tokens -> Plan_bootstrap
    | `Api_key -> Plan_direct_initialize "apikey"
    | `Other -> Plan_unsupported
    | `Waiting -> Plan_waiting_auth

(* Precision checks, registered not executed this round. *)
let statsig_wire_payloads_checks =
  [ ( "initialize body shape",
      initialize_body (empty_user "test-user")
      = "{\"user\":{\"userID\":\"test-user\"}}" );
    ( "bootstrap unwrap",
      bootstrap_unwrap "{\"statsigPayload\":\"{}\"}" = Some "{}" );
    ( "anonymous user id",
      (anonymous_user
         { target_app = "app";
           stable_id = "install";
           app_version = "1.0";
           locale = None;
           system_name = "os";
           system_version = "1";
           window_type = "cli";
           brand_name = "codex" }
         "anonymous")
        .user_id
      = "ua-install" );
    ( "sdk reason mapping",
      sdk_reason "Network:Unrecognized" = "unrecognized"
      && sdk_reason "NoValues" = "no_values"
      && sdk_reason "Network" = "evaluated" );
    ( "adapter body limit",
      adapter_accumulate_body ~limit:(Some 3) [ "ab"; "cd" ]
      = Adapter_body_too_large { limit = 3; actual = 4 } );
    ( "encoding gate",
      adapter_response_encoding_ok [ "Identity" ]
      && not (adapter_response_encoding_ok [ "gzip" ]) );
    ( "worker intervals",
      worker_sleep_interval_s ~has_values:true = 600
      && worker_sleep_interval_s ~has_values:false = 60 );
    ( "waiting auth publishes category, metric suppressed",
      worker_publish_on_bootstrap_failure "waiting_auth"
      = Some (Read_failed "waiting_auth")
      && not (worker_records_update_metric (Some "waiting_auth")) ) ]

let statsig_wire_payloads_checks_pass =
  List.for_all snd statsig_wire_payloads_checks
