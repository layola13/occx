(* Completeness deepening round 71 (appserver line, dispatch
   round 70): blocked-arm re-audit plus the environment/*
   production-arm wiring layer.

   Blocked-arm audit (upstream 52baeae, cfg provenance
   re-checked per entry against the source tree):
   - app-server-daemon backend windows_tests (4):
     backend/mod.rs gates [cfg(windows)] pub(crate) mod
     windows; the tests live under it transitively
     (windows.rs #[path = "windows_tests.rs"]).
   - app-server-daemon prepare_install_windows_tests (2):
     prepare_install.rs gates [cfg(windows)] mod windows
     (prepare_install_windows.rs, whose test module is
     prepare_install_windows_tests.rs); the junction test
     also carries its own cfg(windows), the publish-retry
     test none.
   - process_exec_processor_tests
     windows_terminal_reports_exit_before_closing_the_console
     (1): [cfg(windows)] on the test fn.
   - config_manager_service_tests managed-preferences (1):
     [cfg(target_os = "macos")] on the test fn and loader.
   - feedback_processor windows_sandbox_log_attachment (1):
     [cfg(target_os = "windows")] on test and helper.
   - suite/v2/windows_sandbox_setup
     setup_validates_permissions_before_provisioning (5 with
     test cases): [cfg(target_os = "windows")] on the test fn
     (#[cfg(target_os = "windows")] at line 115).
   All 14 are genuine native windows/macOS arms; none is
   convertible on this host and none is fake-converted.
   Rescan criteria stay registered per arm in the verdict
   registry (basis deepening66+67+68+69+70+71).

   Wiring layer: the environment/{add,info,status} and
   thread/environment/attach production arms
   (request_processors/environment_processor.rs over
   exec-server EnvironmentManager::upsert_environment_with_
   options + environment/connect_options.rs, and
   turn_processor thread_environment_attach over
   resolve_turn_environment_requests +
   core validate_environment_ids_and_cwds +
   session append_environment) answered fail-open while
   their decision cores sat unwired:
   - environment/add generated a random id when
     environmentId was missing, defaulted a (non-existent
     upstream) cwd field, and accepted an empty id, the
     reserved "local" id, a missing/blank/"none"
     execServerUrl, and -- security-relevant -- a bearer
     token / websocket request id over a plaintext ws://
     non-loopback URL.  Upstream validates the id first
     (empty / reserved local), then normalizes the URL
     (trim; blank requires a URL, "none" is the disabled
     sentinel and rejects for a remote environment), then,
     only when trusted headers are present, parses the URL
     and requires wss:// or a loopback destination, then
     validates header values.  A rejected add registers
     nothing and does not clobber an existing registration.
     Without headers the URL is not parsed upstream (a
     malformed URL registers and fails to connect behind
     the response); that asymmetry is preserved.
   - environment/info and environment/status answered a
     fabricated local shell / ready when environmentId was
     missing; the params field is required upstream, so a
     missing id is a decode rejection, while an unknown id
     keeps -32600 (info) / unknown+wording (status).
   - environment/status answered ready for a registered
     remote environment that has never connected; upstream
     reports pending until the executor answers, ready only
     for local / an answering executor.
   - thread/environment/attach silently succeeded with a
     missing turnId/environmentId/cwd, an unknown
     environment, a relative cwd, or no active turn, and
     set the thread cwd from the registration instead of
     the params cwd.  Upstream decodes all four fields,
     loads the thread, resolves the cwd (absolute POSIX or
     Windows syntax, 8 KiB cap, registered id), then
     requires the named turn to still be active
     ("environment attach turn is no longer active").
   Live executor connections, capability-root selection and
   thread-settings persistence stay behind these decisions.
   Overlap registered only: ococ has no app-server
   environment registry surface; no ococ code linked. *)

let blocked_count = 14
let blocked_windows_count = 13
let blocked_macos_count = 1
let blocked_converted_this_round = 0

let transcribed_modules =
  [
    ("app-server/src/request_processors/environment_processor.rs", 101);
    ("app-server-protocol/src/protocol/v2/environment.rs", 150);
    ("exec-server/src/environment/connect_options.rs", 116);
    ("core/src/session/environment_attach.rs", 139);
  ]

let local_environment_id = "local"

let trim text =
  let len = String.length text in
  let start = ref 0 in
  while
    !start < len
    && (text.[!start] = ' ' || text.[!start] = '\t'
       || text.[!start] = '\n' || text.[!start] = '\r')
  do
    incr start
  done;
  let stop = ref len in
  while
    !stop > !start
    && (text.[!stop - 1] = ' ' || text.[!stop - 1] = '\t'
       || text.[!stop - 1] = '\n' || text.[!stop - 1] = '\r')
  do
    decr stop
  done;
  String.sub text !start (!stop - !start)

let lowercase = String.lowercase_ascii

(* validate_environment_id (exec-server environment.rs):
   empty and the reserved local id reject; an id that
   cannot be used in env:// links only warns upstream. *)
let validate_environment_id environment_id =
  if environment_id = "" then
    Error "environment id cannot be empty"
  else if environment_id = local_environment_id then
    Error
      "environment id `local` is reserved for EnvironmentManager"
  else Ok ()

(* normalize_exec_server_url: trim; blank is absent, "none"
   (any case) is the disabled sentinel. *)
let normalize_exec_server_url url =
  match trim url with
  | "" -> (None, false)
  | trimmed when lowercase trimmed = "none" -> (None, true)
  | trimmed -> (Some trimmed, false)

let find_substring needle text =
  let ln = String.length needle and lt = String.length text in
  let rec go i =
    if i + ln > lt then None
    else if String.sub text i ln = needle then Some i
    else go (i + 1)
  in
  go 0

let is_scheme_char c =
  (c >= 'a' && c <= 'z')
  || (c >= 'A' && c <= 'Z')
  || (c >= '0' && c <= '9')
  || c = '+' || c = '-' || c = '.'

(* Minimal url::Url::parse surface for the header gate:
   scheme "://" authority with a non-empty host and a
   numeric port when present.  Error wording mirrors the
   url crate for the covered classes. *)
let parse_url url =
  match find_substring "://" url with
  | None -> Error "relative URL without a base"
  | Some scheme_end ->
      let scheme = String.sub url 0 scheme_end in
      if
        scheme = ""
        || not
             ((scheme.[0] >= 'a' && scheme.[0] <= 'z')
             || (scheme.[0] >= 'A' && scheme.[0] <= 'Z'))
        || not (String.for_all is_scheme_char scheme)
      then Error "relative URL without a base"
      else
        let rest =
          String.sub url (scheme_end + 3)
            (String.length url - scheme_end - 3)
        in
        let authority_end =
          let rec scan i =
            if i >= String.length rest then i
            else
              match rest.[i] with
              | '/' | '?' | '#' -> i
              | _ -> scan (i + 1)
          in
          scan 0
        in
        let authority = String.sub rest 0 authority_end in
        let host_port =
          match String.rindex_opt authority '@' with
          | Some at ->
              String.sub authority (at + 1)
                (String.length authority - at - 1)
          | None -> authority
        in
        let host, port =
          if String.length host_port > 0 && host_port.[0] = '['
          then
            match String.index_opt host_port ']' with
            | Some close ->
                let host = String.sub host_port 1 (close - 1) in
                let tail =
                  String.sub host_port (close + 1)
                    (String.length host_port - close - 1)
                in
                if tail = "" then (host, None)
                else if tail.[0] = ':' then
                  ( host,
                    Some
                      (String.sub tail 1 (String.length tail - 1))
                  )
                else (host, Some tail)
            | None -> (host_port, None)
          else
            match String.rindex_opt host_port ':' with
            | Some colon ->
                ( String.sub host_port 0 colon,
                  Some
                    (String.sub host_port (colon + 1)
                       (String.length host_port - colon - 1)) )
            | None -> (host_port, None)
        in
        if host = "" then Error "empty host"
        else
          match port with
          | Some digits
            when digits = ""
                 || not
                      (String.for_all
                         (fun c -> c >= '0' && c <= '9')
                         digits)
                 || (match int_of_string_opt digits with
                    | Some value -> value > 65535
                    | None -> true) ->
              Error "invalid port number"
          | _ -> Ok (lowercase scheme, host)

let is_loopback_host host =
  let host = lowercase host in
  if host = "localhost" || host = "::1" then true
  else
    match String.split_on_char '.' host with
    | [ "127"; _; _; _ ] ->
        List.for_all
          (fun part ->
            part <> ""
            && String.for_all (fun c -> c >= '0' && c <= '9') part)
          (String.split_on_char '.' host)
    | _ -> false

(* http::HeaderValue::from_str validity: HTAB, visible
   ASCII and obs-text; CR/LF and other controls reject. *)
let header_value_valid value =
  String.for_all
    (fun c ->
      let code = Char.code c in
      code = 9 || (code >= 32 && code <> 127) || code >= 128)
    value

(* environment/add decision (environment_processor +
   upsert_environment_with_options +
   into_transport_params), in upstream order: id, URL
   normalize, header transport gate, header values.
   Returns the normalized URL and the trusted headers in
   construction order (Authorization, then X-Request-ID);
   upstream stores them in a HashMap, so only the set is
   wire-relevant. *)
let validate_add ~environment_id ~exec_server_url
    ~auth_bearer_token ~websocket_request_id =
  match validate_environment_id environment_id with
  | Error _ as error -> error
  | Ok () -> (
      match normalize_exec_server_url exec_server_url with
      | _, true ->
          Error
            "remote environment cannot use disabled exec-server \
             url"
      | None, false ->
          Error "remote environment requires an exec-server url"
      | Some url, false ->
          let headers =
            (match auth_bearer_token with
            | Some token -> [ ("authorization", "Bearer " ^ token) ]
            | None -> [])
            @
            match websocket_request_id with
            | Some request_id -> [ ("x-request-id", request_id) ]
            | None -> []
          in
          if headers = [] then Ok (url, headers)
          else
            match parse_url url with
            | Error message ->
                Error
                  (Printf.sprintf
                     "invalid exec-server WebSocket URL: %s" message)
            | Ok (scheme, host) ->
                if scheme <> "wss" && not (is_loopback_host host)
                then
                  Error
                    "exec-server WebSocket headers require wss:// \
                     or a loopback destination"
                else
                  match
                    List.find_opt
                      (fun (_, value) ->
                        not (header_value_valid value))
                      headers
                  with
                  | Some (name, _) ->
                      Error
                        (Printf.sprintf
                           "invalid value for exec-server \
                            WebSocket header `%s`"
                           name)
                  | None -> Ok (url, headers))

(* connectTimeoutMs is Option<u64>: a JSON number token
   that is not a non-negative integer within u64 rejects
   at decode upstream. *)
let validate_connect_timeout_ms = function
  | None -> Ok None
  | Some token ->
      let digits =
        token <> ""
        && String.for_all (fun c -> c >= '0' && c <= '9') token
      in
      let within_u64 =
        digits
        &&
        let stripped =
          let rec strip i =
            if i < String.length token && token.[i] = '0' then
              strip (i + 1)
            else String.sub token i (String.length token - i)
          in
          strip 0
        in
        String.length stripped < 20
        || (String.length stripped = 20
           && stripped <= "18446744073709551615")
      in
      if within_u64 then Ok (Some token)
      else
        Error
          "invalid type for `connectTimeoutMs`: expected an \
           unsigned integer"

let unknown_environment_error environment_id =
  Printf.sprintf "unknown environment id `%s`" environment_id

(* environment/status decision: local is ready, a
   registered remote that has not answered is pending
   (never fabricated ready), an unconfigured id is unknown
   with the unknown-id wording. *)
type status = Ready | Pending | Unknown

let status_of ~known ~environment_id =
  if environment_id = local_environment_id then (Ready, None)
  else if known then (Pending, None)
  else (Unknown, Some (unknown_environment_error environment_id))

let status_wire = function
  | Ready -> "ready"
  | Pending -> "pending"
  | Unknown -> "unknown"

(* thread/environment/attach resolution
   (resolve_turn_environment_requests +
   validate_environment_ids_and_cwds): cwd syntax first,
   then the 8 KiB cwd cap, then the registered-id check. *)
let max_turn_environment_cwd_bytes = 8 * 1024

let absolute_path_syntax path =
  let len = String.length path in
  (len > 0 && path.[0] = '/')
  || (len >= 3
      && ((path.[0] >= 'A' && path.[0] <= 'Z')
         || (path.[0] >= 'a' && path.[0] <= 'z'))
      && path.[1] = ':'
      && (path.[2] = '\\' || path.[2] = '/'))
  || (len >= 2 && path.[0] = '\\' && path.[1] = '\\')

let validate_attach ~known ~environment_id ~cwd =
  if not (absolute_path_syntax cwd) then
    Error
      (Printf.sprintf
         "invalid cwd for environment `%s`: path `%s` does not \
          use absolute POSIX or Windows path syntax"
         environment_id cwd)
  else if String.length cwd > max_turn_environment_cwd_bytes then
    Error "turn environment working directory exceeds the maximum size"
  else if environment_id <> local_environment_id && not known then
    Error
      (Printf.sprintf "unknown turn environment id `%s`"
         environment_id)
  else Ok ()

let attach_turn_inactive_error =
  "environment attach turn is no longer active"
