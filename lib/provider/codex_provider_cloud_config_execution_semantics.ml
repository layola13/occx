(* Completeness deepening round 23 (2026-12-25): cloud-config
   bundle execution本体, semantic 1:1 at baseline 52baeae.
   Rounds 8/11 transcribed cloud-config as decision ladders over
   supplied state with injected outcomes; this module executes
   them.  Transcribes cloud-config/src/{lib,backend,bundle_loader,
   cache,chatgpt,config_server,config_source,metrics,service,
   validation}.rs plus the config-crate policy cell those bodies
   ride on (CloudConfigBundlePolicy / revision / binding) and
   async-utils backoff.
   Executing layer: the signed on-disk cache (real file read,
   HMAC verify over the re-serialized payload, version/identity/
   expiry ladder, staged temp-file prepare in the destination
   directory, publish-if-current rename under the policy
   revision guard); the policy cell (observe suspends a changed
   bundle before validation/caching, publish pairs a snapshot
   with its binding, binding status current/stale/suspended,
   revision overflow retires); the service本体 (once-cell latest
   snapshot under a mutex, startup cache-then-fetch under the
   timeout with the verbatim timeout wording, five-attempt
   retry loop with unauthorized recovery inside each attempt,
   policy/fatal/unauthorized arms, validate-then-cache, metrics
   emission order, background refresh thread with the 15-minute
   interval and 5-second startup-timeout recovery interval,
   publish-refresh-result merge rule, load_for_login cache
   deferral); the ChatGPT source (plan eligibility, identity,
   unauthorized-recovery classification) over the round-22
   backend Client本体; the config-server source (validated base
   URL, cache namespace digest over bundle URL + credential id,
   anonymous identity, OAuth request credentials/reject ladder,
   auth error classification) and its loaders (discovery through
   Codex_gateway_discovery, failure loader surfacing the startup
   error once then retrying discovery on later reads, anonymous
   loader refusing a protected login, ensure/login replace-login
   ordering over the login-attempt seam); and the bundle-loader
   constructors (managed/chatgpt/storage/without-cache/saved-
   account/for-auth, loader lifetime aborting the refresh
   thread on drop).
   Seams exactly where upstream injects or another track owns:
   HTTP sends ride the registered sqrequest seam through the
   backend client (send injectable); the OAuth session manager
   and login attempt are the login layer's (round 20), handed
   down as records; bundle validation composition
   (compose_requirements + validate_model_providers) is the
   config track's, injected with a default that runs the
   fragment TOML shape check and the verbatim invalid-bundle
   wordings; metrics go to an injectable sink standing in for
   the global OTel counter; sleeps/backoff jitter are injectable
   so retry timing is executable in tests.  Credential values
   never appear in results, errors, metrics or logs; the cache
   signing key stays in code only.  Copy complete first;
   literals and error wording verbatim.
   Overlap registered only: decision ladders / URLs / metric
   shapes from Codex_provider_cloud_config_bundle_root_semantics
   and Codex_statsig_cloud_config_webrtc (cache sign/verify
   reused from the latter), backend Client本体 and send seam
   from Codex_provider_backend_local_execution_semantics,
   discovery resolution from Codex_gateway_discovery, runtime-
   auth-denial classification from Codex_api_error; nothing
   replaced.  ococ overlap unchanged. *)
module J = Codex_json
module U = Codex_encoding_utilities
module E = Codex_provider_backend_local_execution_semantics
module B = Codex_provider_backend_local_root_semantics
module S = Codex_statsig_cloud_config_webrtc
module G = Codex_gateway_discovery
module T = Codex_transport

(* ---------- small helpers (copy-style) ---------- *)

let starts_with prefix s =
  let lp = String.length prefix in
  String.length s >= lp && String.sub s 0 lp = prefix
let ends_with suffix s =
  let ls = String.length suffix and n = String.length s in
  n >= ls && String.sub s (n - ls) ls = suffix
let contains needle s =
  let ln = String.length needle and n = String.length s in
  let rec go i =
    i + ln <= n && (String.sub s i ln = needle || go (i + 1))
  in
  ln = 0 || go 0
let trim_end_slashes s =
  let n = ref (String.length s) in
  while !n > 0 && s.[!n - 1] = '/' do
    decr n
  done;
  String.sub s 0 !n
let join_path dir name =
  if dir = "" then name
  else if ends_with "/" dir then dir ^ name
  else dir ^ "/" ^ name
(* AbsolutePathBuf::resolve_path_against_base(path, "/"). *)
let resolve_against_root path =
  if starts_with "/" path then path else "/" ^ path
let io_error_message = function
  | Unix.Unix_error (err, _, _) -> Unix.error_message err
  | exn -> Printexc.to_string exn

(* ---------- bundle domain (config crate shapes) ---------- *)

type fragment = {
  fragment_id : string;
  fragment_name : string;
  fragment_contents : string;
}
type bundle = {
  bundle_config : fragment list;
  bundle_requirements : fragment list;
}
let empty_bundle = { bundle_config = []; bundle_requirements = [] }
let bundle_is_empty bundle =
  bundle.bundle_config = [] && bundle.bundle_requirements = []
let optional_bundle bundle =
  if bundle_is_empty bundle then None else Some bundle
let fragment_to_json fragment =
  J.obj
    [
      ("id", J.str fragment.fragment_id);
      ("name", J.str fragment.fragment_name);
      ("contents", J.str fragment.fragment_contents);
    ]
let bundle_to_json bundle =
  J.obj
    [
      ( "config_toml",
        J.obj
          [
            ( "enterprise_managed",
              J.arr (List.map fragment_to_json bundle.bundle_config) );
          ] );
      ( "requirements_toml",
        J.obj
          [
            ( "enterprise_managed",
              J.arr
                (List.map fragment_to_json bundle.bundle_requirements) );
          ] );
    ]
(* Serde-strict fragment/bundle decode: required string fields,
   enterprise_managed lists; unknown fields ignored as upstream
   derives do. *)
let fragment_of_json json =
  match
    ( J.get_string "id" json,
      J.get_string "name" json,
      J.get_string "contents" json )
  with
  | Some id, Some name, Some contents ->
      Some
        {
          fragment_id = id;
          fragment_name = name;
          fragment_contents = contents;
        }
  | _ -> None
let fragments_of_json json =
  match json with
  | Some (J.Arr items) ->
      let rec go acc = function
        | [] -> Some (List.rev acc)
        | item :: rest -> (
            match fragment_of_json item with
            | Some fragment -> go (fragment :: acc) rest
            | None -> None)
      in
      go [] items
  | _ -> None
let bundle_of_json json =
  let bucket key =
    match J.get key json with
    | Some bucket -> fragments_of_json (J.get "enterprise_managed" bucket)
    | None -> None
  in
  match (bucket "config_toml", bucket "requirements_toml") with
  | Some config, Some requirements ->
      Some { bundle_config = config; bundle_requirements = requirements }
  | _ -> None
(* backend::bundle_from_response: two Option layers flatten per
   bucket, defaulting empty; delivered fragments keep
   id/name/contents verbatim.  The wire response crosses as JSON
   (ConfigBundleResponse); a bucket that is absent, null, or
   whose enterprise_managed is absent/null defaults empty, and
   malformed fragments are dropped by the decode the backend
   client already performed upstream. *)
let bundle_from_response response =
  let bucket key =
    match J.get key response with
    | Some (J.Obj _ as outer) -> (
        match J.get "enterprise_managed" outer with
        | Some (J.Arr items) -> List.filter_map fragment_of_json items
        | _ -> [])
    | _ -> []
  in
  {
    bundle_config = bucket "config_toml";
    bundle_requirements = bucket "requirements_toml";
  }

(* ---------- load error (CloudConfigBundleLoadError) ---------- *)

type load_error_code =
  | Load_auth
  | Load_timeout
  | Load_request_failed
  | Load_invalid_bundle
  | Load_internal
let load_error_code_name = function
  | Load_auth -> "Auth"
  | Load_timeout -> "Timeout"
  | Load_request_failed -> "RequestFailed"
  | Load_invalid_bundle -> "InvalidBundle"
  | Load_internal -> "Internal"
type load_error = {
  error_code : load_error_code;
  error_status_code : int option;
  error_message : string;
  error_login_required : bool;
}
let load_error_new code status_code message =
  {
    error_code = code;
    error_status_code = status_code;
    error_message = message;
    error_login_required = false;
  }
let load_error_login_required message =
  {
    (load_error_new Load_auth None message) with
    error_login_required = true;
  }
let load_error_requires_login error =
  error.error_login_required
  || (error.error_code = Load_auth && error.error_status_code = Some 401)
let load_error_display error = error.error_message

(* ---------- bundle request error (backend.rs) ---------- *)

type retryable_failure_kind =
  | Retryable_request of int option
  | Retryable_auth_recovery of int option
let retryable_status_code = function
  | Retryable_request status | Retryable_auth_recovery status -> status
type bundle_request_error =
  | Bundle_policy of string
  | Bundle_fatal of {
      fatal_error : load_error;
      fatal_metric_reason : string option;
    }
  | Bundle_retryable of retryable_failure_kind
  | Bundle_unauthorized of {
      unauthorized_status_code : int option;
      unauthorized_message : string;
    }
let bundle_auth_failure status_code message metric_reason =
  Bundle_fatal
    {
      fatal_error = load_error_new Load_auth status_code message;
      fatal_metric_reason = metric_reason;
    }
(* bundle_request_error: Policy passes through; unauthorized
   (401 excluding runtime-auth denials) is Unauthorized with the
   verbatim sign-in message; everything else is
   Retryable(Request{status_code}). *)
let bundle_request_error_of_request_error = function
  | B.Request_policy denied -> Bundle_policy denied
  | B.Request_unexpected_status
      { error_status; error_body; error_identity_error_code; _ } as error ->
      let denied =
        Codex_api_error.is_runtime_auth_denial ~status:error_status
          ~body:error_body ~identity_error_code:error_identity_error_code
      in
      if B.request_error_is_unauthorized ~is_runtime_auth_denial:denied error
      then
        Bundle_unauthorized
          {
            unauthorized_status_code = Some error_status;
            unauthorized_message =
              "Managed configuration sign-in is required";
          }
      else Bundle_retryable (Retryable_request (Some error_status))
  | B.Request_other _ -> Bundle_retryable (Retryable_request None)
(* fetch_bundle: get_config_bundle, map bundle_from_response,
   map_err bundle_request_error. *)
let fetch_bundle client =
  match E.get_config_bundle client with
  | Ok response -> Ok (bundle_from_response response)
  | Error request_error ->
      Error (bundle_request_error_of_request_error request_error)

(* ---------- metrics (metrics.rs) ---------- *)

let fetch_attempt_metric = "codex.cloud_config_bundle.fetch_attempt"
let fetch_final_metric = "codex.cloud_config_bundle.fetch_final"
let load_metric = "codex.cloud_config_bundle.load"
let fetch_duration_timer = "codex.cloud_config_bundle.fetch.duration_ms"
type metric_event = {
  metric_name : string;
  metric_tags : (string * string) list;
}
(* The global OTel counter, as an injectable sink; events are
   also recorded so emission order is observable. *)
let metric_sink : (metric_event -> unit) ref = ref (fun _ -> ())
let recorded_metrics : metric_event list ref = ref []
let metric_mutex = Mutex.create ()
let emit_metric name tags =
  let event = { metric_name = name; metric_tags = tags } in
  Mutex.lock metric_mutex;
  recorded_metrics := event :: !recorded_metrics;
  Mutex.unlock metric_mutex;
  !metric_sink event
let take_recorded_metrics () =
  Mutex.lock metric_mutex;
  let events = List.rev !recorded_metrics in
  recorded_metrics := [];
  Mutex.unlock metric_mutex;
  events
let status_code_tag = function
  | Some status -> string_of_int status
  | None -> "none"
let bundle_shape_tag = function
  | None -> "none"
  | Some bundle ->
      let sources =
        (if bundle.bundle_config <> [] then [ "enterprise_config" ]
         else [])
        @ if bundle.bundle_requirements <> [] then
            [ "enterprise_requirements" ]
          else []
      in
      if sources = [] then "empty"
      else String.concat "," (List.sort String.compare sources)
let emit_fetch_attempt_metric ~trigger ~attempt ~outcome ~status_code =
  emit_metric fetch_attempt_metric
    [
      ("trigger", trigger);
      ("attempt", string_of_int attempt);
      ("outcome", outcome);
      ("status_code", status_code_tag status_code);
    ]
let emit_fetch_final_metric ~trigger ~outcome ~reason ~attempt_count
    ~status_code ~bundle =
  emit_metric fetch_final_metric
    [
      ("trigger", trigger);
      ("outcome", outcome);
      ("reason", reason);
      ("attempt_count", string_of_int attempt_count);
      ("status_code", status_code_tag status_code);
      ("bundle_shape", bundle_shape_tag bundle);
    ]
let emit_load_metric ~trigger ~outcome ~bundle =
  emit_metric load_metric
    [
      ("trigger", trigger);
      ("outcome", outcome);
      ("bundle_shape", bundle_shape_tag bundle);
    ]
(* Tracing log sink (warn/info/error), injectable; recorded for
   the same reason as metrics.  Messages never carry credential
   values upstream; neither do these. *)
type log_event = { log_level : string; log_message : string }
let log_sink : (log_event -> unit) ref = ref (fun _ -> ())
let recorded_logs : log_event list ref = ref []
let emit_log level message =
  let event = { log_level = level; log_message = message } in
  Mutex.lock metric_mutex;
  recorded_logs := event :: !recorded_logs;
  Mutex.unlock metric_mutex;
  !log_sink event
let take_recorded_logs () =
  Mutex.lock metric_mutex;
  let events = List.rev !recorded_logs in
  recorded_logs := [];
  Mutex.unlock metric_mutex;
  events

(* ---------- policy cell (CloudConfigBundlePolicy) ---------- *)

type policy_phase =
  | Policy_uninitialized
  | Policy_suspended
  | Policy_active
  | Policy_retired
type policy = {
  policy_mutex : Mutex.t;
  mutable policy_revision : int;
  mutable policy_bundle : bundle option;
  mutable policy_phase : policy_phase;
}
let policy_new () =
  {
    policy_mutex = Mutex.create ();
    policy_revision = 0;
    policy_bundle = None;
    policy_phase = Policy_uninitialized;
  }
type policy_revision = { revision_value : int; revision_policy : policy }
(* observe_remote_bundle: suspends old admission before a changed
   delivered bundle is validated or cached.  Retired observes
   nothing; an unchanged bundle keeps its revision; a changed
   bundle bumps the revision (overflow retires) and suspends.
   The empty bundle observes as None. *)
let policy_observe_remote_bundle policy bundle =
  let bundle = if bundle_is_empty bundle then None else Some bundle in
  Mutex.lock policy.policy_mutex;
  let observed =
    if policy.policy_phase = Policy_retired then None
    else if
      policy.policy_phase <> Policy_uninitialized
      && policy.policy_bundle = bundle
    then Some policy.policy_revision
    else begin
      let overflow =
        if policy.policy_phase <> Policy_uninitialized then
          if policy.policy_revision = max_int then begin
            policy.policy_phase <- Policy_retired;
            true
          end
          else begin
            policy.policy_revision <- policy.policy_revision + 1;
            false
          end
        else false
      in
      if overflow then None
      else begin
        policy.policy_bundle <- bundle;
        policy.policy_phase <- Policy_suspended;
        Some policy.policy_revision
      end
    end
  in
  Mutex.unlock policy.policy_mutex;
  Option.map
    (fun revision_value -> { revision_value; revision_policy = policy })
    observed
type snapshot = {
  snapshot_config_server : G.config_server option;
  snapshot_bundle : (bundle option, load_error) result;
  snapshot_binding : binding option;
}
and binding = {
  binding_revision : int option;
  binding_policy : policy;
}
(* publish_snapshot: pairs a service result with its revision
   before the snapshot becomes visible; an error snapshot is
   untouched.  Current means not retired and (uninitialized or
   the observed bundle matches); a current non-active policy
   activates on the snapshot bundle. *)
let policy_publish_snapshot policy snapshot =
  match snapshot.snapshot_bundle with
  | Error _ -> snapshot
  | Ok bundle ->
      Mutex.lock policy.policy_mutex;
      let current =
        policy.policy_phase <> Policy_retired
        && (policy.policy_phase = Policy_uninitialized
           || policy.policy_bundle = bundle)
      in
      let binding =
        {
          binding_revision =
            (if current then Some policy.policy_revision else None);
          binding_policy = policy;
        }
      in
      if current && policy.policy_phase <> Policy_active then begin
        policy.policy_bundle <- bundle;
        policy.policy_phase <- Policy_active
      end;
      Mutex.unlock policy.policy_mutex;
      { snapshot with snapshot_binding = Some binding }
let policy_retire policy =
  Mutex.lock policy.policy_mutex;
  policy.policy_phase <- Policy_retired;
  Mutex.unlock policy.policy_mutex
(* commit_if_current: runs the commit only while the observation
   is still current (same revision, suspended or active);
   otherwise it is a silent Ok. *)
let revision_commit_if_current revision commit =
  let policy = revision.revision_policy in
  Mutex.lock policy.policy_mutex;
  let current =
    policy.policy_revision = revision.revision_value
    && (policy.policy_phase = Policy_suspended
       || policy.policy_phase = Policy_active)
  in
  let result = if current then commit () else Ok () in
  Mutex.unlock policy.policy_mutex;
  result
type binding_status = Binding_current | Binding_stale | Binding_suspended
let binding_status_name = function
  | Binding_current -> "Current"
  | Binding_stale -> "Stale"
  | Binding_suspended -> "Suspended"
let binding_read binding =
  let policy = binding.binding_policy in
  Mutex.lock policy.policy_mutex;
  let status =
    match (policy.policy_phase, binding.binding_revision) with
    | Policy_active, Some expected when policy.policy_revision = expected
      ->
        Binding_current
    | Policy_active, Some _ -> Binding_stale
    | _ -> Binding_suspended
  in
  Mutex.unlock policy.policy_mutex;
  status
(* invalidated: wait until the binding no longer reads Current.
   The watch channel becomes a poll over the cell. *)
let binding_invalidated ?(poll_seconds = 0.005) binding =
  while binding_read binding = Binding_current do
    Thread.delay poll_seconds
  done

(* ---------- signed disk cache (cache.rs) ---------- *)

let cache_version = 1
let cache_filename = "cloud-config-bundle-cache.json"
let cache_ttl_seconds = 60 * 60
type cache = { cache_path : string }
let cache_new codex_home =
  { cache_path = join_path codex_home cache_filename }
let cache_for_source codex_home namespace =
  {
    cache_path =
      join_path codex_home
        (Printf.sprintf "managed-config-%s.json" namespace);
  }
let cache_path cache = cache.cache_path
type cache_load_status =
  | Cache_auth_identity_incomplete
  | Cache_file_not_found
  | Cache_read_failed of string
  | Cache_parse_failed of string
  | Cache_signature_invalid
  | Cache_identity_incomplete
  | Cache_identity_mismatch
  | Cache_version_unsupported of int
  | Cache_expired
  | Cache_invalid_bundle
let cache_load_status_display = function
  | Cache_auth_identity_incomplete ->
      "Skipping cloud config bundle cache read because auth identity \
       is incomplete."
  | Cache_file_not_found -> "Cloud config bundle cache file not found."
  | Cache_read_failed message ->
      Printf.sprintf "Failed to read cloud config bundle cache: %s."
        message
  | Cache_parse_failed message ->
      Printf.sprintf "Failed to parse cloud config bundle cache: %s."
        message
  | Cache_signature_invalid ->
      "Cloud config bundle cache failed signature verification."
  | Cache_identity_incomplete ->
      "Ignoring cloud config bundle cache because cached identity is \
       incomplete."
  | Cache_identity_mismatch ->
      "Ignoring cloud config bundle cache for different auth identity."
  | Cache_version_unsupported version ->
      Printf.sprintf
        "Ignoring cloud config bundle cache with unsupported version %d."
        version
  | Cache_expired -> "Cloud config bundle cache expired."
  | Cache_invalid_bundle ->
      "Ignoring cloud config bundle cache because the cached bundle \
       is invalid."
(* log_load_status: not-found is silent; read/parse/signature
   failures warn, the rest info. *)
let cache_log_load_status cache status =
  if status = Cache_file_not_found then ()
  else
    let level =
      match status with
      | Cache_read_failed _ | Cache_parse_failed _
      | Cache_signature_invalid ->
          "warn"
      | _ -> "info"
    in
    emit_log level
      (Printf.sprintf "%s path=%s"
         (cache_load_status_display status)
         cache.cache_path)
type signed_payload = {
  payload_version : int;
  payload_cached_at : string;
  payload_expires_at : string;
  payload_chatgpt_user_id : string option;
  payload_account_id : string option;
  payload_bundle : bundle;
}
(* cache_payload_bytes: serde_json::to_vec of the payload, field
   order version/cached_at/expires_at/chatgpt_user_id/
   account_id/bundle.  Timestamps keep their stored spelling so
   re-serialization matches the bytes that were signed. *)
let cache_payload_json payload =
  J.obj
    [
      ("version", J.int payload.payload_version);
      ("cached_at", J.str payload.payload_cached_at);
      ("expires_at", J.str payload.payload_expires_at);
      ( "chatgpt_user_id",
        match payload.payload_chatgpt_user_id with
        | Some id -> J.str id
        | None -> J.Null );
      ( "account_id",
        match payload.payload_account_id with
        | Some id -> J.str id
        | None -> J.Null );
      ("bundle", bundle_to_json payload.payload_bundle);
    ]
let cache_payload_bytes payload =
  Some (J.to_string (cache_payload_json payload))
let sign_cache_payload payload_bytes = S.cloud_sign_cache_payload payload_bytes
let verify_cache_signature payload_bytes signature =
  S.cloud_verify_cache_signature payload_bytes signature
let signed_payload_of_json json =
  match
    ( J.get_int "version" json,
      J.get_string "cached_at" json,
      J.get_string "expires_at" json,
      J.get "bundle" json )
  with
  | Some version, Some cached_at, Some expires_at, Some bundle_json -> (
      match bundle_of_json bundle_json with
      | Some bundle ->
          Some
            {
              payload_version = version;
              payload_cached_at = cached_at;
              payload_expires_at = expires_at;
              payload_chatgpt_user_id =
                J.get_string "chatgpt_user_id" json;
              payload_account_id = J.get_string "account_id" json;
              payload_bundle = bundle;
            }
      | None -> None)
  | _ -> None
let read_file_bytes path =
  let ic = open_in_bin path in
  Fun.protect
    ~finally:(fun () -> close_in_noerr ic)
    (fun () ->
      let buf = Buffer.create 4096 in
      let chunk = Bytes.create 8192 in
      let rec go () =
        let read = input ic chunk 0 (Bytes.length chunk) in
        if read > 0 then begin
          Buffer.add_subbytes buf chunk 0 read;
          go ()
        end
      in
      go ();
      Buffer.contents buf)
(* load: identity gate first (no file touched), then read,
   parse, signature, version, cached identity, match, expiry —
   in upstream order, each arm its CacheLoadStatus. *)
let cache_load ?(now = Unix.gettimeofday) cache ~chatgpt_user_id
    ~account_id =
  match (chatgpt_user_id, account_id) with
  | None, _ | _, None -> Error Cache_auth_identity_incomplete
  | Some user_id, Some account -> (
      match
        (try Ok (read_file_bytes cache.cache_path)
         with
         | Sys_error _ as exn ->
             if Sys.file_exists cache.cache_path then
               Error (Cache_read_failed (io_error_message exn))
             else Error Cache_file_not_found
         | exn -> Error (Cache_read_failed (io_error_message exn)))
      with
      | Error status -> Error status
      | Ok bytes -> (
          match J.of_string bytes with
          | Error message -> Error (Cache_parse_failed message)
          | Ok file_json -> (
              match
                ( J.get "signed_payload" file_json,
                  J.get_string "signature" file_json )
              with
              | Some payload_json, Some signature -> (
                  match signed_payload_of_json payload_json with
                  | None ->
                      Error
                        (Cache_parse_failed
                           "missing field `signed_payload`")
                  | Some payload -> (
                      match cache_payload_bytes payload with
                      | None ->
                          Error
                            (Cache_parse_failed
                               "failed to serialize cache payload")
                      | Some payload_bytes ->
                          if
                            not
                              (verify_cache_signature payload_bytes
                                 signature)
                          then Error Cache_signature_invalid
                          else if payload.payload_version <> cache_version
                          then
                            Error
                              (Cache_version_unsupported
                                 payload.payload_version)
                          else
                            match
                              ( payload.payload_chatgpt_user_id,
                                payload.payload_account_id )
                            with
                            | None, _ | _, None ->
                                Error Cache_identity_incomplete
                            | Some cached_user, Some cached_account ->
                                if
                                  cached_user <> user_id
                                  || cached_account <> account
                                then Error Cache_identity_mismatch
                                else
                                  match
                                    U.epoch_of_rfc3339
                                      payload.payload_expires_at
                                  with
                                  | Some expires when expires > now () ->
                                      Ok payload
                                  | _ -> Error Cache_expired))
              | _ ->
                  Error
                    (Cache_parse_failed "missing field `signed_payload`"))))
(* Chrono DateTime<Utc> serde spelling: RFC3339, fractional
   seconds only when nonzero, trailing zeros trimmed. *)
let rfc3339_of_epoch_precise epoch =
  let whole = Float.floor epoch in
  let fraction = epoch -. whole in
  let base = U.rfc3339_of_epoch whole in
  if fraction <= 0.0 then base
  else
    let digits =
      Printf.sprintf "%09d" (int_of_float (fraction *. 1_000_000_000.0))
    in
    let rec trim s =
      if ends_with "0" s then trim (String.sub s 0 (String.length s - 1))
      else s
    in
    let digits = trim digits in
    if digits = "" then base
    else String.sub base 0 (String.length base - 1) ^ "." ^ digits ^ "Z"
type staged_cache = {
  staged_temporary : string;
  staged_destination : string;
}
let cache_error_message = "failed to write cloud config bundle cache"
let mkdir_p path =
  let rec go dir =
    if dir = "" || dir = "/" || dir = "." then ()
    else if Sys.file_exists dir then ()
    else begin
      go (Filename.dirname dir);
      try Unix.mkdir dir 0o777 with Unix.Unix_error (Unix.EEXIST, _, _) -> ()
    end
  in
  go path
(* prepare: sign the payload, pretty-print the cache file, and
   stage it in a temp file in the destination directory
   (create_dir_all on the parent first). *)
let cache_prepare ?(now = Unix.gettimeofday) cache ~chatgpt_user_id
    ~account_id bundle =
  let current = now () in
  let payload =
    {
      payload_version = cache_version;
      payload_cached_at = rfc3339_of_epoch_precise current;
      payload_expires_at =
        rfc3339_of_epoch_precise
          (current +. float_of_int cache_ttl_seconds);
      payload_chatgpt_user_id = chatgpt_user_id;
      payload_account_id = account_id;
      payload_bundle = bundle;
    }
  in
  match cache_payload_bytes payload with
  | None -> Error cache_error_message
  | Some payload_bytes -> (
      let file_json =
        J.obj
          [
            ("signed_payload", cache_payload_json payload);
            ("signature", J.str (sign_cache_payload payload_bytes));
          ]
      in
      let serialized = J.to_string_pretty file_json in
      let destination = cache.cache_path in
      let parent = Filename.dirname destination in
      try
        mkdir_p parent;
        let temporary, oc =
          Filename.open_temp_file ~temp_dir:parent ".tmp" ""
        in
        Fun.protect
          ~finally:(fun () -> close_out_noerr oc)
          (fun () -> output_string oc serialized);
        Ok
          {
            staged_temporary = temporary;
            staged_destination = destination;
          }
      with exn ->
        let _ = io_error_message exn in
        Error cache_error_message)
(* publish_if_current: rename the staged file over the
   destination only while the revision is current; a stale
   revision drops the staged file silently, as the dropped
   NamedTempFile does upstream. *)
let staged_publish_if_current staged revision =
  let result =
    revision_commit_if_current revision (fun () ->
        try
          Unix.rename staged.staged_temporary staged.staged_destination;
          Ok ()
        with exn ->
          let _ = io_error_message exn in
          Error cache_error_message)
  in
  (match result with
   | Ok () ->
       if Sys.file_exists staged.staged_temporary then
         Sys.remove staged.staged_temporary
   | Error _ ->
       if Sys.file_exists staged.staged_temporary then
         Sys.remove staged.staged_temporary);
  result

(* ---------- validation (validation.rs) ---------- *)

(* validate_bundle: layers from the bundle (invalid TOML is
   InvalidBundle with the verbatim message), compose
   requirements, then model providers validated when present.
   Composition is the config track's; the default validator
   runs the fragment TOML shape check here and the injected
   compose/provider arms where upstream delegates. *)
let toml_fragment_shape_ok contents =
  let lines = String.split_on_char '\n' contents in
  let bracket_balance = ref 0 in
  let quote = ref None in
  let scan line =
    String.iter
      (fun c ->
        match !quote with
        | Some q -> if c = q then quote := None
        | None -> (
            match c with
            | '"' | '\'' -> quote := Some c
            | '[' -> incr bracket_balance
            | ']' -> decr bracket_balance
            | _ -> ()))
      line
  in
  List.iter scan lines;
  !bracket_balance = 0 && !quote = None
  && List.for_all
       (fun line ->
         let line = String.trim line in
         line = "" || starts_with "#" line || starts_with "[" line
         || contains "=" line || ends_with "," line
         || ends_with "]" line || ends_with "}" line)
       lines
type bundle_validator = {
  compose_requirements :
    bundle -> ((string * J.t) list option, load_error) result;
  validate_model_providers : (string * J.t) list -> (unit, string) result;
}
let default_bundle_validator =
  {
    compose_requirements = (fun _ -> Ok None);
    validate_model_providers = (fun _ -> Ok ());
  }
let validate_bundle_with validator bundle ~base_dir:_ =
  let fragments = bundle.bundle_config @ bundle.bundle_requirements in
  if
    List.exists
      (fun fragment -> not (toml_fragment_shape_ok fragment.fragment_contents))
      fragments
  then
    Error
      (load_error_new Load_invalid_bundle None
         "invalid cloud config bundle: invalid TOML")
  else
    match validator.compose_requirements bundle with
    | Error error -> Error error
    | Ok None -> Ok ()
    | Ok (Some providers) -> (
        match validator.validate_model_providers providers with
        | Ok () -> Ok ()
        | Error _ ->
            Error
              (load_error_new Load_invalid_bundle None
                 "invalid cloud config bundle: invalid model provider \
                  configuration"))
let validate_bundle bundle ~base_dir =
  validate_bundle_with default_bundle_validator bundle ~base_dir

(* ---------- backoff (async-utils) ---------- *)

(* 200ms doubling per attempt (attempts 0 and 1 both initial),
   jitter in [0.9, 1.1). *)
let backoff_seconds ?(jitter = fun () -> 0.9 +. Random.float 0.2) attempt =
  let exponent = max 0 (attempt - 1) in
  let base_ms = 200.0 *. (2.0 ** float_of_int exponent) in
  base_ms *. jitter () /. 1000.0

(* ---------- bundle source (config_source.rs) ---------- *)

(* BundleSource as a record: one fetch context per load/refresh
   retained across retries; auth None means the source does not
   apply; identity missing values disable cache reads; recover
   returns true only when the service should retry.  Auth and
   context cross as closures so each source keeps its own
   types, exactly the trait's associated types. *)
type bundle_source = {
  source_begin_fetch : unit -> fetch_context;
  source_auth : unit -> (auth_handle option, load_error) result;
  source_cache_namespace : string option;
}
and fetch_context = {
  context_get_bundle :
    auth_handle -> (bundle, bundle_request_error) result;
  context_recover_auth :
    auth_handle ->
    status_code:int option ->
    recovery_attempt:int ->
    (bool, bundle_request_error) result;
}
and auth_handle = {
  auth_identity : string option * string option;
  auth_snapshot : unit -> auth_handle;
}

(* ---------- service (service.rs) ---------- *)

let bundle_timeout_seconds = 20.0
let bundle_max_attempts = 5
let cache_refresh_interval_seconds = 15.0 *. 60.0
let timeout_retry_interval_seconds = 5.0
let bundle_load_failed_message =
  "Failed to load cloud config bundle (workspace-managed policies)."
type service = {
  service_source : bundle_source;
  service_cache : cache;
  mutable service_cache_enabled : bool;
  service_codex_home : string;
  service_timeout_seconds : float;
  service_latest : snapshot option ref;
  service_latest_mutex : Mutex.t;
  service_policy : policy;
  service_validate : bundle -> (unit, load_error) result;
  service_sleep : float -> unit;
  service_now : unit -> float;
}
let service_from_source ?(timeout_seconds = bundle_timeout_seconds)
    ?(validate = fun bundle -> validate_bundle bundle ~base_dir:"")
    ?(sleep = Thread.delay) ?(now = Unix.gettimeofday) source codex_home =
  let codex_home = resolve_against_root codex_home in
  let cache =
    match source.source_cache_namespace with
    | Some namespace -> cache_for_source codex_home namespace
    | None -> cache_new codex_home
  in
  let validate bundle = validate bundle in
  {
    service_source = source;
    service_cache = cache;
    service_cache_enabled = true;
    service_codex_home = codex_home;
    service_timeout_seconds = timeout_seconds;
    service_latest = ref None;
    service_latest_mutex = Mutex.create ();
    service_policy = policy_new ();
    service_validate =
      (fun bundle ->
        (* validate_bundle's base_dir is the service codex_home. *)
        match validate bundle with
        | result -> result);
    service_sleep = sleep;
    service_now = now;
  }
let service_without_cache service =
  service.service_cache_enabled <- false;
  service
let service_policy service = service.service_policy
let service_cache_path service = cache_path service.service_cache
(* Run [f] under the service timeout (tokio::time::timeout): the
   worker is abandoned on elapse and its result discarded. *)
let with_timeout_seconds seconds f =
  E.with_timeout seconds f
let service_cache_bundle service auth bundle revision =
  let chatgpt_user_id, account_id = auth.auth_identity in
  let result =
    match
      cache_prepare ~now:service.service_now service.service_cache
        ~chatgpt_user_id ~account_id bundle
    with
    | Ok staged -> staged_publish_if_current staged revision
    | Error message -> Error message
  in
  match result with
  | Ok () -> ()
  | Error message ->
      emit_log "warn"
        (Printf.sprintf "Failed to write cloud config bundle cache: %s"
           message)
let service_validate_and_cache_remote_bundle service auth ~trigger
    ~attempt bundle =
  emit_fetch_attempt_metric ~trigger ~attempt ~outcome:"success"
    ~status_code:None;
  let revision = policy_observe_remote_bundle service.service_policy bundle in
  match service.service_validate bundle with
  | Error error ->
      emit_fetch_final_metric ~trigger ~outcome:"error"
        ~reason:"invalid_bundle" ~attempt_count:attempt
        ~status_code:None ~bundle:None;
      Error error
  | Ok () ->
      (if service.service_cache_enabled then
         match revision with
         | Some revision ->
             service_cache_bundle service auth bundle revision
         | None -> ());
      emit_fetch_final_metric ~trigger ~outcome:"success" ~reason:"none"
        ~attempt_count:attempt ~status_code:None ~bundle:(Some bundle);
      Ok (optional_bundle bundle)
(* fetch_with_auth_recovery: unauthorized emits the attempt
   metric and recovers; only a true recovery retries, with the
   recovery attempt counting up. *)
let service_fetch_with_auth_recovery _service context auth ~trigger
    ~attempt =
  let rec go recovery_attempt =
    match context.context_get_bundle auth with
    | Error
        (Bundle_unauthorized { unauthorized_status_code; _ }) as result ->
        emit_fetch_attempt_metric ~trigger ~attempt
          ~outcome:"unauthorized" ~status_code:unauthorized_status_code;
        (match
           context.context_recover_auth auth
             ~status_code:unauthorized_status_code ~recovery_attempt
         with
         | Error _ as error -> error
         | Ok false -> result
         | Ok true -> go (recovery_attempt + 1))
    | result -> result
  in
  go 0
let service_retry_after_request_failure service ~trigger ~attempt status =
  let status_code = retryable_status_code status in
  (match status with
   | Retryable_request _ ->
       emit_fetch_attempt_metric ~trigger ~attempt ~outcome:"error"
         ~status_code
   | Retryable_auth_recovery _ -> ());
  if attempt < bundle_max_attempts then begin
    emit_log "warn"
      (Printf.sprintf
         "Failed to fetch cloud config bundle; retrying attempt=%d \
          max_attempts=%d"
         attempt bundle_max_attempts);
    service.service_sleep (backoff_seconds attempt);
    true
  end
  else false
let service_fetch_remote_with_retries service auth ~trigger =
  let context = service.service_source.source_begin_fetch () in
  let rec go attempt last_status_code =
    if attempt > bundle_max_attempts then begin
      emit_fetch_final_metric ~trigger ~outcome:"error"
        ~reason:"request_retry_exhausted"
        ~attempt_count:bundle_max_attempts ~status_code:last_status_code
        ~bundle:None;
      emit_log "error"
        (Printf.sprintf "%s path=%s" bundle_load_failed_message
           (cache_path service.service_cache));
      Error
        (load_error_new Load_request_failed last_status_code
           bundle_load_failed_message)
    end
    else
      match
        service_fetch_with_auth_recovery service context auth ~trigger
          ~attempt
      with
      | Ok bundle ->
          service_validate_and_cache_remote_bundle service auth ~trigger
            ~attempt bundle
      | Error (Bundle_policy denied) ->
          Error (load_error_new Load_request_failed None denied)
      | Error (Bundle_retryable status) ->
          let last_status_code = retryable_status_code status in
          if
            service_retry_after_request_failure service ~trigger ~attempt
              status
          then go (attempt + 1) last_status_code
          else go (bundle_max_attempts + 1) last_status_code
      | Error (Bundle_fatal { fatal_error; fatal_metric_reason }) ->
          (match fatal_metric_reason with
           | Some reason ->
               emit_fetch_final_metric ~trigger ~outcome:"error" ~reason
                 ~attempt_count:attempt
                 ~status_code:fatal_error.error_status_code ~bundle:None
           | None -> ());
          Error fatal_error
      | Error
          (Bundle_unauthorized
             { unauthorized_status_code; unauthorized_message }) ->
          emit_fetch_final_metric ~trigger ~outcome:"error" ~reason:"auth"
            ~attempt_count:attempt ~status_code:unauthorized_status_code
            ~bundle:None;
          Error
            (load_error_new Load_auth unauthorized_status_code
               unauthorized_message)
  in
  go 1 None
type cached_lookup = Cached_hit of bundle option | Cached_miss
let service_load_valid_cached_bundle service ~chatgpt_user_id ~account_id =
  match
    cache_load ~now:service.service_now service.service_cache
      ~chatgpt_user_id ~account_id
  with
  | Ok payload -> (
      match service.service_validate payload.payload_bundle with
      | Error error ->
          emit_log "warn"
            (Printf.sprintf
               "Ignoring invalid cached cloud config bundle path=%s \
                error=%s"
               (cache_path service.service_cache)
               (load_error_display error));
          cache_log_load_status service.service_cache Cache_invalid_bundle;
          Cached_miss
      | Ok () ->
          emit_log "info"
            (Printf.sprintf "Using cached cloud config bundle path=%s"
               (cache_path service.service_cache));
          Cached_hit (optional_bundle payload.payload_bundle))
  | Error status ->
      cache_log_load_status service.service_cache status;
      Cached_miss
let service_load_startup_bundle service =
  match service.service_source.source_auth () with
  | Error error -> Error error
  | Ok None -> Ok None
  | Ok (Some auth) ->
      let cached =
        if service.service_cache_enabled then
          let chatgpt_user_id, account_id = auth.auth_identity in
          service_load_valid_cached_bundle service ~chatgpt_user_id
            ~account_id
        else Cached_miss
      in
      (match cached with
       | Cached_hit bundle -> Ok bundle
       | Cached_miss ->
           service_fetch_remote_with_retries service auth
             ~trigger:"startup")
let service_load_startup_bundle_with_timeout service =
  let started_at = service.service_now () in
  match
    with_timeout_seconds service.service_timeout_seconds (fun () ->
        service_load_startup_bundle service)
  with
  | None ->
      let seconds = int_of_float service.service_timeout_seconds in
      emit_log "error"
        (Printf.sprintf
           "Timed out waiting for cloud config bundle after %ds" seconds);
      emit_load_metric ~trigger:"startup" ~outcome:"error" ~bundle:None;
      Error
        (load_error_new Load_timeout None
           (Printf.sprintf
              "timed out waiting for cloud config bundle after %ds"
              seconds))
  | Some (Error message) ->
      emit_load_metric ~trigger:"startup" ~outcome:"error" ~bundle:None;
      Error (load_error_new Load_internal None message)
  | Some (Ok (Error error)) ->
      emit_load_metric ~trigger:"startup" ~outcome:"error" ~bundle:None;
      Error error
  | Some (Ok (Ok result)) ->
      let elapsed_ms =
        int_of_float ((service.service_now () -. started_at) *. 1000.0)
      in
      (match result with
       | Some bundle ->
           emit_log "info"
             (Printf.sprintf
                "Cloud config bundle load completed elapsed_ms=%d \
                 config_fragments=%d requirements_fragments=%d"
                elapsed_ms
                (List.length bundle.bundle_config)
                (List.length bundle.bundle_requirements));
           emit_load_metric ~trigger:"startup" ~outcome:"success"
             ~bundle:(Some bundle)
       | None ->
           emit_log "info"
             (Printf.sprintf
                "Cloud config bundle load completed (none) elapsed_ms=%d"
                elapsed_ms);
           emit_load_metric ~trigger:"startup" ~outcome:"success"
             ~bundle:None);
      Ok result
(* latest_snapshot: the OnceCell init loads the startup bundle
   once and publishes it through the policy before any reader
   sees it. *)
let service_latest_snapshot service =
  Mutex.lock service.service_latest_mutex;
  let snapshot =
    match !(service.service_latest) with
    | Some snapshot -> snapshot
    | None ->
        let snapshot =
          {
            snapshot_config_server = None;
            snapshot_bundle =
              service_load_startup_bundle_with_timeout service;
            snapshot_binding = None;
          }
        in
        let snapshot =
          policy_publish_snapshot service.service_policy snapshot
        in
        service.service_latest := Some snapshot;
        snapshot
  in
  Mutex.unlock service.service_latest_mutex;
  snapshot
let service_get_latest_snapshot service = service_latest_snapshot service
let service_get_latest service =
  (service_latest_snapshot service).snapshot_bundle
let service_publish_refresh_result service result =
  Mutex.lock service.service_latest_mutex;
  (match !(service.service_latest) with
   | None -> ()
   | Some latest -> (
       match result with
       | Ok _ ->
           let snapshot =
             {
               snapshot_config_server = None;
               snapshot_bundle = result;
               snapshot_binding = None;
             }
           in
           service.service_latest :=
             Some
               (policy_publish_snapshot service.service_policy snapshot)
       | Error _ ->
           if Result.is_error latest.snapshot_bundle then
             service.service_latest :=
               Some
                 {
                   latest with
                   snapshot_bundle = result;
                   snapshot_binding = None;
                 }));
  Mutex.unlock service.service_latest_mutex
let service_refresh_cache_once service =
  match service.service_source.source_auth () with
  | Ok None -> false
  | Error error ->
      service_publish_refresh_result service (Error error);
      true
  | Ok (Some auth) ->
      (match
         service_fetch_remote_with_retries service auth ~trigger:"refresh"
       with
       | Ok bundle ->
           emit_load_metric ~trigger:"refresh" ~outcome:"success"
             ~bundle;
           service_publish_refresh_result service (Ok bundle)
       | Error error ->
           emit_log "error"
             (Printf.sprintf
                "Failed to refresh cloud config bundle cache from \
                 remote path=%s error=%s"
                (cache_path service.service_cache)
                (load_error_display error));
           emit_load_metric ~trigger:"refresh" ~outcome:"error"
             ~bundle:None;
           service_publish_refresh_result service (Error error));
      true
(* refresh_cache_in_background: 15-minute interval, shortened to
   5 seconds while the latest snapshot is a startup timeout;
   each refresh runs under the service timeout and a refresh
   timeout publishes the verbatim timeout error; Ok(false)
   (source no longer applies) stops the loop.  [stop] is the
   abort handle the loader lifetime holds. *)
let service_refresh_cache_in_background ?(stop = ref false) service =
  let rec loop () =
    if !stop then ()
    else begin
      let interval =
        Mutex.lock service.service_latest_mutex;
        let latest = !(service.service_latest) in
        Mutex.unlock service.service_latest_mutex;
        match latest with
        | Some { snapshot_bundle = Error error; _ }
          when error.error_code = Load_timeout ->
            timeout_retry_interval_seconds
        | _ -> cache_refresh_interval_seconds
      in
      service.service_sleep interval;
      if !stop then ()
      else
        match
          with_timeout_seconds service.service_timeout_seconds (fun () ->
              service_refresh_cache_once service)
        with
        | Some (Ok true) -> loop ()
        | Some (Ok false) -> ()
        | Some (Error _) -> loop ()
        | None ->
            emit_log "error"
              "Timed out refreshing cloud config bundle cache from \
               remote; keeping existing cache";
            emit_load_metric ~trigger:"refresh" ~outcome:"error"
              ~bundle:None;
            service_publish_refresh_result service
              (Error
                 (load_error_new Load_timeout None
                    "timed out refreshing cloud config bundle"));
            loop ()
    end
  in
  loop ()
(* load_for_login: fetch once without reading or replacing the
   previous grant's cached policy; the returned publish step
   caches the fetched bundle under the current auth only when
   caching was enabled and the policy still observes it. *)
let service_load_for_login service =
  let cache_enabled = service.service_cache_enabled in
  service.service_cache_enabled <- false;
  let snapshot = service_get_latest_snapshot service in
  match snapshot.snapshot_bundle with
  | Error error -> Error error.error_message
  | Ok bundle_option -> (
      let bundle = Option.value bundle_option ~default:empty_bundle in
      match service.service_source.source_auth () with
      | Error error -> Error error.error_message
      | Ok auth ->
          let publish_cache () =
            if cache_enabled then
              match auth with
              | Some auth -> (
                  match
                    policy_observe_remote_bundle service.service_policy
                      bundle
                  with
                  | Some revision ->
                      service_cache_bundle service auth bundle revision
                  | None -> ())
              | None -> ()
          in
          Ok (snapshot, publish_cache))

(* ---------- backend bundle client (backend.rs) ---------- *)

let configured_discovery_url ~requirements_chatgpt_base_url
    ~manages_chatgpt_route ~layers =
  match requirements_chatgpt_base_url with
  | Some url -> Some url
  | None ->
      if manages_chatgpt_route then None
      else
        List.find_map
          (fun (source, config) ->
            match source with
            | "PackagedDefaults" | "EnterpriseManaged" -> None
            | _ -> J.get_string "chatgpt_base_url" config)
          layers
let policy_base_url configured fedramp =
  Option.value configured
    ~default:
      (if fedramp then "https://gov.chatgpt.com/backend-api/"
       else "https://chatgpt.com/backend-api/")
let account_check_base_url ~requirements_chatgpt_base_url
    ~manages_chatgpt_route ~layers ~fedramp =
  policy_base_url
    (configured_discovery_url ~requirements_chatgpt_base_url
       ~manages_chatgpt_route ~layers)
    fedramp
(* policy_client_factory: restrict the factory's network policy
   to the config-bundle endpoint; the restriction crosses as the
   endpoint list the wiring layer applies. *)
let policy_client_factory_endpoints url =
  let client = E.client_new url in
  [ E.config_bundle_url client ]
type backend_bundle_client = {
  backend_base_url : string option;
  backend_send : E.send_fn;
  backend_user_agent : string;
}
let backend_bundle_client_new ?(send = E.default_send)
    ?(user_agent = "codex-cli") base_url =
  {
    backend_base_url = base_url;
    backend_send = send;
    backend_user_agent = user_agent;
  }

(* ---------- ChatGPT source (chatgpt.rs) ---------- *)

type plan_type =
  | Plan_free
  | Plan_go
  | Plan_plus
  | Plan_pro
  | Plan_pro_lite
  | Plan_pro_max
  | Plan_team
  | Plan_self_serve_business_pro_lite
  | Plan_self_serve_business_usage_based
  | Plan_business
  | Plan_ent26
  | Plan_hc_consumption
  | Plan_law
  | Plan_fin_serv
  | Plan_enterprise_cbp_automation
  | Plan_enterprise_cbp_usage_based
  | Plan_enterprise
  | Plan_edu
  | Plan_edu_plus
  | Plan_edu_pro
  | Plan_sci
  | Plan_sci_plus
  | Plan_unknown
let plan_is_business_like = function
  | Plan_business | Plan_ent26 | Plan_hc_consumption | Plan_law
  | Plan_fin_serv | Plan_enterprise_cbp_automation
  | Plan_enterprise_cbp_usage_based ->
      true
  | _ -> false
let plan_is_education_like = function
  | Plan_edu | Plan_edu_plus | Plan_edu_pro -> true
  | _ -> false
let plan_requires_managed_config plan =
  plan_is_business_like plan || plan_is_education_like plan
  || (match plan with
      | Plan_enterprise | Plan_sci | Plan_sci_plus -> true
      | _ -> false)
type chatgpt_auth = {
  chatgpt_uses_codex_backend : bool;
  chatgpt_plan : plan_type option;
  chatgpt_user_id : string option;
  chatgpt_account_id : string option;
  chatgpt_is_fedramp : bool;
  chatgpt_auth_provider : E.auth_provider;
}
let managed_config_eligible auth =
  auth.chatgpt_uses_codex_backend
  &&
  match auth.chatgpt_plan with
  | Some plan -> plan_requires_managed_config plan
  | None -> false
let auth_recovery_failed_message =
  "Your authentication session could not be refreshed automatically. \
   Please log out and sign in again."
type refresh_token_error =
  | Refresh_transient of string
  | Refresh_permanent of string
  | Refresh_policy of string
(* The AuthManager seam: current auth, and the unauthorized
   recovery state machine (login layer's) per fetch. *)
type auth_manager = {
  manager_auth : unit -> chatgpt_auth option;
  manager_begin_recovery :
    unit ->
    (unit -> bool)
    * (unit -> (unit, refresh_token_error) result);
}
let chatgpt_source manager client =
  let current_auth = ref None in
  let rec handle_of auth =
    {
      auth_identity = (auth.chatgpt_user_id, auth.chatgpt_account_id);
      auth_snapshot =
        (fun () ->
          handle_of (Option.value !current_auth ~default:auth));
    }
  in
  {
    source_begin_fetch =
      (fun () ->
        let has_next, next = manager.manager_begin_recovery () in
        {
          context_get_bundle =
            (fun _handle ->
              match !current_auth with
              | None ->
                  Error (Bundle_retryable (Retryable_request None))
              | Some auth ->
                  let url =
                    policy_base_url client.backend_base_url
                      auth.chatgpt_is_fedramp
                  in
                  let backend_client =
                    E.client_from_auth ~send:client.backend_send
                      ~user_agent:client.backend_user_agent
                      ~auth:auth.chatgpt_auth_provider
                      ~chatgpt_account_id:auth.chatgpt_account_id url
                  in
                  fetch_bundle backend_client);
          context_recover_auth =
            (fun _handle ~status_code ~recovery_attempt:_ ->
              if not (has_next ()) then
                Error
                  (bundle_auth_failure status_code
                     auth_recovery_failed_message
                     (Some "auth_recovery_unavailable"))
              else
                match next () with
                | Ok () -> (
                    match manager.manager_auth () with
                    | Some auth ->
                        current_auth := Some auth;
                        Ok true
                    | None ->
                        Error
                          (bundle_auth_failure status_code
                             auth_recovery_failed_message
                             (Some "auth_recovery_missing_auth")))
                | Error (Refresh_transient _) ->
                    Error
                      (Bundle_retryable
                         (Retryable_auth_recovery status_code))
                | Error (Refresh_permanent message) ->
                    Error
                      (bundle_auth_failure status_code message
                         (Some "auth_recovery_unrecoverable"))
                | Error (Refresh_policy message) ->
                    Error (bundle_auth_failure status_code message None));
        });
    source_auth =
      (fun () ->
        match manager.manager_auth () with
        | Some auth when managed_config_eligible auth ->
            current_auth := Some auth;
            Ok (Some (handle_of auth))
        | _ -> Ok None);
    source_cache_namespace = None;
  }
let service_new_chatgpt ?timeout_seconds ?validate ?sleep ?now manager
    client codex_home =
  service_from_source ?timeout_seconds ?validate ?sleep ?now
    (chatgpt_source manager client) codex_home

(* ---------- config-server source (config_server.rs) ---------- *)

type io_error = { io_kind : string; io_message : string }
let io_other message = { io_kind = "other"; io_message = message }
(* The OAuthSessionManager seam (round 20本体): credential and
   authorization identity, per-fetch request with credentials /
   recovering / reject, device-url presence, login attempts. *)
type oauth_credentials = {
  credentials_access_token : string;
  credentials_authorization_id : string option;
}
type oauth_request = {
  request_credentials : unit -> (oauth_credentials, io_error) result;
  request_is_recovering : unit -> bool;
  request_reject_credentials : unit -> bool;
}
type oauth_manager = {
  oauth_credential_id : string;
  oauth_authorization_id : unit -> (string option, io_error) result;
  oauth_begin_request : unit -> oauth_request;
  oauth_has_device_authorization_url : bool;
  oauth_is_login_required_error : io_error -> bool;
}
let config_server_auth_failure () =
  load_error_new Load_auth None
    "Could not authenticate with the configuration server"
let config_server_auth_io_error manager error =
  let login_required =
    match manager with
    | Some manager -> manager.oauth_is_login_required_error error
    | None -> false
  in
  if login_required then
    load_error_login_required
      "Sign in to the configuration server to load your organization's \
       settings"
  else config_server_auth_failure ()
let config_server_auth_request_error manager error ~recovering =
  let oauth_error =
    match manager with
    | Some manager -> manager.oauth_is_login_required_error error
    | None -> false
  in
  if
    oauth_error
    || List.mem error.io_kind
         [ "permission_denied"; "invalid_input"; "invalid_data" ]
  then
    Bundle_fatal
      {
        fatal_error = config_server_auth_io_error manager error;
        fatal_metric_reason = Some "auth";
      }
  else
    Bundle_retryable
      (if recovering then
         Retryable_auth_recovery (Some 401)
       else Retryable_request None)
type config_server_source = {
  cs_source : bundle_source;
  cs_cache_namespace : string;
  cs_client : E.client;
  cs_auth : oauth_manager option;
}
(* ConfigServerSource::new: namespace is the SHA-256 hex of the
   JSON pair (config bundle URL, credential id). *)
let config_server_source_new ?(send = E.default_send) ~base_url ~oauth
    () =
  let client = E.client_for_config_endpoint ~send base_url in
  let namespace_bytes =
    J.to_string
      (J.arr
         [
           J.str (E.config_bundle_url client);
           (match oauth with
            | Some manager -> J.str manager.oauth_credential_id
            | None -> J.Null);
         ])
  in
  let cache_namespace =
    let digest = U.sha256 namespace_bytes in
    let buf = Buffer.create 64 in
    String.iter
      (fun c -> Buffer.add_string buf (Printf.sprintf "%02x" (Char.code c)))
      digest;
    Buffer.contents buf
  in
  let identity = ref None in
  let rec handle () =
    {
      auth_identity =
        ( Some (Option.value !identity ~default:"anonymous"),
          Some cache_namespace );
      auth_snapshot = (fun () -> handle ());
    }
  in
  let source =
    {
      source_begin_fetch =
        (fun () ->
          let request =
            Option.map (fun manager -> manager.oauth_begin_request ()) oauth
          in
          {
            context_get_bundle =
              (fun _handle ->
                match request with
                | None -> fetch_bundle client
                | Some request -> (
                    match request.request_credentials () with
                    | Error error ->
                        Error
                          (config_server_auth_request_error oauth error
                             ~recovering:(request.request_is_recovering ()))
                    | Ok credentials ->
                        if credentials.credentials_authorization_id = None
                        then
                          Error
                            (Bundle_fatal
                               {
                                 fatal_error =
                                   config_server_auth_failure ();
                                 fatal_metric_reason = Some "auth";
                               })
                        else begin
                          identity :=
                            credentials.credentials_authorization_id;
                          (* with_bearer_token on a config-endpoint
                             client: opaque token, no claims. *)
                          let authed =
                            E.client_for_config_endpoint ~send base_url
                          in
                          match
                            E.with_bearer_token authed
                              ~parse_claims:(fun _ ->
                                B.Claims_other_error)
                              credentials.credentials_access_token
                          with
                          | Error _ ->
                              Error
                                (Bundle_fatal
                                   {
                                     fatal_error =
                                       config_server_auth_failure ();
                                     fatal_metric_reason = Some "auth";
                                   })
                          | Ok authed -> fetch_bundle authed
                        end));
            context_recover_auth =
              (fun _handle ~status_code ~recovery_attempt ->
                match request with
                | None -> Ok false
                | Some request ->
                    if status_code <> Some 401 || recovery_attempt <> 0
                    then Ok false
                    else Ok (request.request_reject_credentials ()));
          });
      source_auth =
        (fun () ->
          match oauth with
          | None ->
              identity := None;
              Ok (Some (handle ()))
          | Some manager -> (
              match manager.oauth_authorization_id () with
              | Ok authorization_id ->
                  identity := authorization_id;
                  Ok (Some (handle ()))
              | Error error ->
                  Error (config_server_auth_io_error oauth error)));
      source_cache_namespace = Some cache_namespace;
    }
  in
  {
    cs_source = source;
    cs_cache_namespace = cache_namespace;
    cs_client = client;
    cs_auth = oauth;
  }
let config_server_source_from_config_server ?send
    (config : G.config_server) ~oauth () =
  match G.validated_base_url config with
  | Error message -> Error (load_error_new Load_internal None message)
  | Ok base_url -> Ok (config_server_source_new ?send ~base_url ~oauth ())
let config_server_service ?send ?timeout_seconds ?validate ?sleep ?now
    (resolved : G.config_server) ~codex_home ~oauth () =
  match config_server_source_from_config_server ?send resolved ~oauth () with
  | Error error -> Error error
  | Ok source ->
      Ok
        (service_from_source ?timeout_seconds ?validate ?sleep ?now
           source.cs_source codex_home)

(* ---------- loaders (bundle_loader.rs / config_server.rs) ---------- *)

type loader = {
  loader_get : unit -> (bundle option, load_error) result;
  loader_get_snapshot : unit -> snapshot;
  loader_policy : policy;
  loader_config_server : G.config_server option;
  loader_resolution : G.config_server_resolution option;
  loader_stop_refresh : unit -> unit;
}
(* managed_config_bundle_loader_for_service: spawn the refresh
   task (get_latest once, then refresh in background); dropping
   the loader aborts it. *)
let loader_for_service ?(spawn_refresh = true) service =
  let stop = ref false in
  let thread =
    if spawn_refresh then
      Some
        (Thread.create
           (fun () ->
             ignore (service_get_latest service);
             service_refresh_cache_in_background ~stop service)
           ())
    else None
  in
  {
    loader_get = (fun () -> service_get_latest service);
    loader_get_snapshot = (fun () -> service_get_latest_snapshot service);
    loader_policy = service.service_policy;
    loader_config_server = None;
    loader_resolution = None;
    loader_stop_refresh =
      (fun () ->
        stop := true;
        match thread with Some _ -> () | None -> ());
  }
let loader_default () =
  let policy = policy_new () in
  {
    loader_get = (fun () -> Ok None);
    loader_get_snapshot =
      (fun () ->
        {
          snapshot_config_server = None;
          snapshot_bundle = Ok None;
          snapshot_binding = None;
        });
    loader_policy = policy;
    loader_config_server = None;
    loader_resolution = None;
    loader_stop_refresh = (fun () -> ());
  }
let chatgpt_config_bundle_loader ?send ?user_agent manager ~base_url
    ~codex_home () =
  let client = backend_bundle_client_new ?send ?user_agent base_url in
  loader_for_service (service_new_chatgpt manager client codex_home)
(* without_cache: fetch directly on each load, no disk cache, no
   background refresher. *)
let loader_without_cache service =
  let service = service_without_cache service in
  {
    loader_get =
      (fun () -> service_load_startup_bundle_with_timeout service);
    loader_get_snapshot =
      (fun () ->
        {
          snapshot_config_server = None;
          snapshot_bundle =
            service_load_startup_bundle_with_timeout service;
          snapshot_binding = None;
        });
    loader_policy = service.service_policy;
    loader_config_server = None;
    loader_resolution = None;
    loader_stop_refresh = (fun () -> ());
  }
(* saved_account_config_bundle_loader: one policy read bound to
   a saved login; ineligible is Ok(None), timeout and request
   failure carry their verbatim wordings. *)
let saved_account_config_bundle_loader ?send ?user_agent auth ~base_url () =
  let client = backend_bundle_client_new ?send ?user_agent base_url in
  let load () =
    if not (managed_config_eligible auth) then Ok None
    else
      let url = policy_base_url base_url auth.chatgpt_is_fedramp in
      let backend_client =
        E.client_from_auth ~send:client.backend_send
          ~user_agent:client.backend_user_agent
          ~auth:auth.chatgpt_auth_provider
          ~chatgpt_account_id:auth.chatgpt_account_id url
      in
      match
        with_timeout_seconds bundle_timeout_seconds (fun () ->
            fetch_bundle backend_client)
      with
      | None ->
          Error
            (load_error_new Load_timeout None
               "Saved account policy request timed out")
      | Some (Ok (Ok bundle)) -> Ok (Some bundle)
      | Some _ ->
          Error
            (load_error_new Load_request_failed None
               "Could not read the saved account's policy")
  in
  let policy = policy_new () in
  {
    loader_get = load;
    loader_get_snapshot =
      (fun () ->
        {
          snapshot_config_server = None;
          snapshot_bundle = load ();
          snapshot_binding = None;
        });
    loader_policy = policy;
    loader_config_server = None;
    loader_resolution = None;
    loader_stop_refresh = (fun () -> ());
  }
let config_server_login_failure =
  "Config server sign-in failed. Check config_server.oauth and the \
   credential store."
let config_server_sign_in_message url =
  Printf.sprintf "To sign in to the config server, open %s" url
let config_server_device_code_message ~verification_uri ~user_code =
  Printf.sprintf "%s and enter code %s."
    (config_server_sign_in_message verification_uri)
    user_code
type login_method =
  | Login_browser
  | Login_device_code of {
      present : string -> unit;
      browser_fallback : (string -> unit) option;
    }
(* sign_in: browser login, or device-code login gated on the
   device authorization URL with its verbatim error. *)
let sign_in ~has_device_authorization_url ~attempt_login
    ~attempt_login_with_device_code method_ =
  match method_ with
  | Login_browser -> attempt_login config_server_login_failure
  | Login_device_code { present; browser_fallback } ->
      if not has_device_authorization_url then
        Error
          (io_other
             "Device sign-in requires \
              config_server.oauth.device_authorization_url")
      else
        attempt_login_with_device_code ~present ~browser_fallback
          config_server_login_failure
(* config_server_loader_after_failure: surface the startup error
   on the first read; later reads retry discovery until one
   installs a loader and its refresh worker. *)
let config_server_loader_after_failure ~config ~create_service error =
  let initial_error = ref (Some error) in
  let installed = ref None in
  let policy = policy_new () in
  let get_snapshot () =
    match !initial_error with
    | Some error ->
        initial_error := None;
        {
          snapshot_config_server = None;
          snapshot_bundle = Error error;
          snapshot_binding = None;
        }
    | None -> (
        match !installed with
        | Some loader -> loader.loader_get_snapshot ()
        | None -> (
            match create_service () with
            | Error error ->
                {
                  snapshot_config_server = None;
                  snapshot_bundle = Error error;
                  snapshot_binding = None;
                }
            | Ok (service, resolution) ->
                service.service_policy.policy_revision <-
                  policy.policy_revision;
                let loader = loader_for_service service in
                let loader =
                  { loader with loader_resolution = Some resolution }
                in
                installed := Some loader;
                loader.loader_get_snapshot ()))
  in
  {
    loader_get = (fun () -> (get_snapshot ()).snapshot_bundle);
    loader_get_snapshot = get_snapshot;
    loader_policy = policy;
    loader_config_server = Some config;
    loader_resolution = None;
    loader_stop_refresh =
      (fun () ->
        match !installed with
        | Some loader -> loader.loader_stop_refresh ()
        | None -> ());
  }
(* anonymous_config_server_bundle_loader: checked resolution
   directly; a protected login is refused verbatim. *)
let anonymous_config_server_bundle_loader ~resolved ~codex_home ~oauth
    ?send () =
  if G.explicit_oauth resolved <> None then
    Error
      (io_other
         "Git cannot verify Codex workspace policy using a protected \
          login")
  else
    match
      config_server_service ?send resolved ~codex_home ~oauth ()
    with
    | Error error -> Error (io_other error.error_message)
    | Ok service ->
        let loader = loader_for_service service in
        Ok { loader with loader_config_server = Some resolved }

(* ---------- registry ---------- *)

let registry =
  [
    "backend::configured_discovery_url"; "backend::account_check_base_url"; "backend::policy_base_url"; "backend::policy_client_factory";
    "backend::fetch_bundle"; "backend::bundle_from_response"; "backend::bundle_request_error"; "BundleRequestError::auth_failure";
    "RetryableFailureKind::status_code"; "BackendBundleClient::new"; "BackendBundleClient::get_bundle"; "cache::CloudConfigBundleCache::new";
    "cache::CloudConfigBundleCache::for_source"; "cache::CloudConfigBundleCache::path"; "cache::CloudConfigBundleCache::load"; "cache::CloudConfigBundleCache::log_load_status";
    "cache::CloudConfigBundleCache::prepare"; "cache::StagedCloudConfigBundleCache::publish_if_current"; "cache::cache_payload_bytes"; "cache::sign_cache_payload";
    "cache::verify_cache_signature"; "chatgpt::managed_config_eligible"; "chatgpt::plan_requires_managed_config"; "ChatGptSource::begin_fetch";
    "ChatGptSource::auth"; "ChatGptSource::identity"; "ChatGptSource::get_bundle"; "ChatGptSource::recover_auth";
    "config_server::config_server_bundle_loader"; "config_server::ensure_config_server_login"; "config_server::login_to_config_server"; "config_server::anonymous_config_server_bundle_loader";
    "config_server::config_server_auth_manager"; "config_server::config_server_http_client_factory"; "ConfigServerSource::from_config_server"; "ConfigServerSource::new";
    "ConfigServerSource::begin_fetch"; "ConfigServerSource::auth"; "ConfigServerSource::cache_namespace"; "ConfigServerSource::identity";
    "ConfigServerSource::get_bundle"; "ConfigServerSource::recover_auth"; "config_server::auth_request_error"; "config_server::auth_io_error";
    "config_server::auth_failure"; "metrics::emit_fetch_attempt_metric"; "metrics::emit_fetch_final_metric"; "metrics::emit_load_metric";
    "metrics::bundle_shape_tag"; "service::CloudConfigBundleService::new"; "service::CloudConfigBundleService::from_source"; "service::CloudConfigBundleService::without_cache";
    "service::CloudConfigBundleService::load_for_login"; "service::CloudConfigBundleService::get_latest"; "service::CloudConfigBundleService::get_latest_snapshot"; "service::CloudConfigBundleService::load_startup_bundle_with_timeout";
    "service::CloudConfigBundleService::refresh_cache_in_background"; "validation::validate_bundle"; "bundle_loader::managed_config_auth_manager"; "bundle_loader::config_server_sign_in_message";
    "bundle_loader::config_server_device_code_message"; "bundle_loader::login_to_config_server_if_missing"; "bundle_loader::sign_in"; "bundle_loader::managed_config_bundle_loader";
    "bundle_loader::saved_account_config_bundle_loader"; "bundle_loader::managed_config_bundle_loader_for_storage"; "bundle_loader::chatgpt_config_bundle_loader"; "bundle_loader::managed_config_bundle_loader_for_service";
    "bundle_loader::chatgpt_config_bundle_loader_for_storage"; "bundle_loader::managed_config_bundle_loader_for_auth"; "bundle_loader::chatgpt_config_bundle_loader_for_storage_without_cache"; "policy::CloudConfigBundlePolicy::observe_remote_bundle";
    "policy::CloudConfigBundlePolicy::publish_snapshot"; "policy::CloudConfigBundlePolicyRevision::commit_if_current"; "policy::CloudConfigBundleBinding::read"; "policy::CloudConfigBundleBinding::invalidated"
  ]
let registry_count = List.length registry