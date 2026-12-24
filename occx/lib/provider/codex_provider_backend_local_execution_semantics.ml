(* Completeness deepening round 22 (2026-12-25): backend execution本体, semantic 1:1 at baseline 52baeae.  Round 7
   transcribed backend-client as
   decision plans over supplied state and left the live effects
   "with their owners"; this module is that owner.  The backend
   Client本体 executes: construction normalization, header
   assembly in upstream insert order (user-agent, resolved auth,
   chatgpt-account-id, X-OpenAI-Fedramp, validate_headers),
   exec_request / exec_request_detailed (destination validation,
   content-type capture, identity error code decoded from the
   x-error-json base64 header, verbatim failure wording),
   exec_bootstrap_get (5s bound on the first attempt, retry only
   on connect/timeout/request or elapsed, under the system-proxy
   send), decode_json wording, and every endpoint: accounts
   check, token-usage profile, account profile, add-credits
   nudge, config bundle, user settings, workspace messages,
   gateway organization messages, account analytics, plan-limit
   history (404-as-absent), Statsig bootstrap (10s bound, status
   as error), rate limits with reset credits (luna-reserve opt-in
   header, snapshot mapping incl. additional limits and
   normal-model slug), reset-credit list/consume, thread usage
   (1-100 distinct, unexpected/omitted ladders), task usage
   (disjoint-batch validation, percentage/credits validation),
   ChatGPT turn costs (settled ids always requested, legacy
   native-USD default), API-key turn costs (analytics host
   rewrite, provider-scope header filter, auth applied after
   provider headers), voice settings get/set, transcribe
   (multipart file field, 64KiB bounded response), local-thread
   delete receipts (204-only, Auth/Timeout/Transport/
   UnexpectedStatus, no body in errors) and share_feedback
   (workspace gate, forwarded routing/residency headers only).
   HTTP sends ride the registered sqrequest seam; the send
   function is injectable exactly where upstream injects the
   RouteAwareClientPool, and auth application / destination
   validation are injectable exactly where upstream injects the
   ClientAuth.  Credential header values are applied in-process
   only and never appear in results or errors.  Copy complete
   first; literals and error wording verbatim. *)

module J = Codex_json
module B = Codex_provider_backend_local_root_semantics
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
  if ln = 0 then true
  else
    let rec go i =
      i + ln <= n && (String.sub s i ln = needle || go (i + 1))
    in
    go 0

let trim_end_char c s =
  let n = ref (String.length s) in
  while !n > 0 && s.[!n - 1] = c do
    decr n
  done;
  String.sub s 0 !n

let trim_start_char c s =
  let n = String.length s in
  let i = ref 0 in
  while !i < n && s.[!i] = c do
    incr i
  done;
  String.sub s !i (n - !i)

let trim_ascii s =
  let n = String.length s in
  let i = ref 0 and j = ref n in
  while
    !i < n
    && (s.[!i] = ' ' || s.[!i] = '\t' || s.[!i] = '\n' || s.[!i] = '\r')
  do
    incr i
  done;
  while
    !j > !i
    && (s.[!j - 1] = ' ' || s.[!j - 1] = '\t' || s.[!j - 1] = '\n'
       || s.[!j - 1] = '\r')
  do
    decr j
  done;
  String.sub s !i (!j - !i)

let lowercase = String.lowercase_ascii

let is_success_status status = status >= 200 && status < 300

(* http::StatusCode Display: "{code} {canonical reason}". *)
let status_display = B.status_display

let header_value_valid = B.header_value_valid

(* HeaderMap insert: replaces any existing values for the name
   (case-insensitive), keeping the new pair at the end of the
   surviving order as reqwest renders it. *)
let header_insert headers (name, value) =
  let lname = lowercase name in
  List.filter (fun (n, _) -> lowercase n <> lname) headers
  @ [ (name, value) ]

let header_get headers name =
  let lname = lowercase name in
  List.find_map
    (fun (n, v) -> if lowercase n = lname then Some v else None)
    headers

let headers_insert_all headers additions =
  List.fold_left header_insert headers additions

(* ---------- send seam ---------- *)

(* RouteAwareRequestError / HttpError arms the ladders branch on. *)
type send_error_kind =
  | Send_connect
  | Send_timeout
  | Send_request
  | Send_route
  | Send_policy
  | Send_other

type send_error = { kind : send_error_kind; message : string }

let send_error kind message = { kind; message }

let send_error_kind_name = function
  | Send_connect -> "connect"
  | Send_timeout -> "timeout"
  | Send_request -> "request"
  | Send_route -> "route"
  | Send_policy -> "policy"
  | Send_other -> "other"

type send_fn = T.http_request -> (T.http_response, send_error) result

(* Default send over the registered sqrequest seam; the seam
   reports transport failures as text, classified by the same
   connect/timeout vocabulary upstream branches on. *)
let default_send : send_fn =
 fun request ->
  match T.Sqrequest_transport.send request with
  | Ok response -> Ok response
  | Error message ->
      let lower = lowercase message in
      let kind =
        if contains "timed out" lower || contains "timeout" lower then
          Send_timeout
        else if
          contains "connect" lower || contains "connection" lower
          || contains "dns" lower || contains "resolve" lower
        then Send_connect
        else Send_request
      in
      Error { kind; message }

(* Run [f] under a wall-clock bound (tokio::time::timeout): the
   worker thread is abandoned on elapse, as the dropped future
   is; its result is discarded. *)
let with_timeout seconds f =
  let cell = ref None in
  let mutex = Mutex.create () in
  let _thread =
    Thread.create
      (fun () ->
        let result =
          try Ok (f ()) with exn -> Error (Printexc.to_string exn)
        in
        Mutex.lock mutex;
        cell := Some result;
        Mutex.unlock mutex)
      ()
  in
  let deadline = Unix.gettimeofday () +. seconds in
  let rec poll () =
    Mutex.lock mutex;
    let result = !cell in
    Mutex.unlock mutex;
    match result with
    | Some result -> Some result
    | None ->
        if Unix.gettimeofday () >= deadline then None
        else begin
          Thread.delay 0.002;
          poll ()
        end
  in
  poll ()

(* ---------- backend Client本体 ---------- *)

type auth_provider = {
  apply_auth_headers :
    (string * string) list -> ((string * string) list, string) result;
  validate_destination : base_url:string -> url:string -> (unit, string) result;
  validate_headers : (string * string) list -> (unit, string) result;
  runtime_bound : bool;
  is_fedramp_account : bool;
}

let unauthenticated_auth =
  {
    apply_auth_headers = (fun headers -> Ok headers);
    validate_destination = (fun ~base_url:_ ~url:_ -> Ok ());
    validate_headers = (fun _ -> Ok ());
    runtime_bound = false;
    is_fedramp_account = false;
  }

let bearer_auth token =
  {
    unauthenticated_auth with
    apply_auth_headers =
      (fun headers ->
        Ok (header_insert headers ("authorization", "Bearer " ^ token)));
  }

type client = {
  mutable base_url : string;
  mutable path_style : B.path_style;
  mutable auth : auth_provider;
  mutable user_agent : string option;
  mutable chatgpt_account_id : string option;
  mutable chatgpt_account_is_fedramp : bool;
  mutable config_server_base_url : string option;
  mutable pool : string;
  send : send_fn;
  system_proxy_send : send_fn;
  allows_system_proxy_fallback : bool;
  new_boundary : unit -> string;
}

let uuid_v4 () =
  let bytes = Bytes.create 16 in
  let ic = open_in_bin "/dev/urandom" in
  Fun.protect
    ~finally:(fun () -> close_in_noerr ic)
    (fun () -> really_input ic bytes 0 16);
  Bytes.set bytes 6
    (Char.chr ((Char.code (Bytes.get bytes 6) land 0x0f) lor 0x40));
  Bytes.set bytes 8
    (Char.chr ((Char.code (Bytes.get bytes 8) land 0x3f) lor 0x80));
  let hex i = Printf.sprintf "%02x" (Char.code (Bytes.get bytes i)) in
  String.concat ""
    [
      hex 0; hex 1; hex 2; hex 3; "-"; hex 4; hex 5; "-"; hex 6; hex 7;
      "-"; hex 8; hex 9; "-"; hex 10; hex 11; hex 12; hex 13; hex 14;
      hex 15;
    ]

let with_http ?(send = default_send) ?system_proxy_send
    ?(allows_system_proxy_fallback = false) ?(new_boundary = uuid_v4)
    ~base_url ~pool () =
  let base_url = B.normalize_backend_base_url base_url in
  {
    base_url;
    path_style = B.path_style_from_base_url base_url;
    auth = unauthenticated_auth;
    user_agent = None;
    chatgpt_account_id = None;
    chatgpt_account_is_fedramp = false;
    config_server_base_url = None;
    pool;
    send;
    system_proxy_send =
      (match system_proxy_send with Some send -> send | None -> send);
    allows_system_proxy_fallback;
    new_boundary;
  }

(* Client::new / new_without_redirects / for_config_endpoint,
   all ClientRouteClass::Api pools. *)
let client_new ?send ?system_proxy_send ?allows_system_proxy_fallback
    ?new_boundary base_url =
  with_http ?send ?system_proxy_send ?allows_system_proxy_fallback
    ?new_boundary ~base_url
    ~pool:"with_chatgpt_cloudflare_cookies_without_request_logging" ()

let client_new_without_redirects ?send ?system_proxy_send
    ?allows_system_proxy_fallback ?new_boundary base_url =
  with_http ?send ?system_proxy_send ?allows_system_proxy_fallback
    ?new_boundary ~base_url
    ~pool:
      "with_chatgpt_cloudflare_cookies_without_redirects_or_request_logging"
    ()

let client_for_config_endpoint ?send ?system_proxy_send
    ?allows_system_proxy_fallback ?new_boundary base_url =
  let client =
    with_http ?send ?system_proxy_send ?allows_system_proxy_fallback
      ?new_boundary ~base_url
      ~pool:"new_without_redirects_or_request_logging" ()
  in
  (* config_server_base_url keeps the un-normalized input. *)
  client.config_server_base_url <- Some base_url;
  client

let with_user_agent client ua =
  if header_value_valid ua then client.user_agent <- Some ua;
  client

let with_chatgpt_account_id client account_id =
  client.chatgpt_account_id <- Some account_id;
  client

let with_fedramp_routing_header client =
  client.chatgpt_account_is_fedramp <- true;
  client

let with_path_style client style =
  client.path_style <- style;
  client

(* from_auth: new + codex user agent + auth_provider_from_auth;
   the user agent and account/fedramp routing come from the
   captured auth snapshot the caller hands down. *)
let client_from_auth ?send ?system_proxy_send ?allows_system_proxy_fallback
    ?new_boundary ~user_agent ~auth ~chatgpt_account_id base_url =
  let client =
    client_new ?send ?system_proxy_send ?allows_system_proxy_fallback
      ?new_boundary base_url
  in
  ignore (with_user_agent client user_agent);
  client.auth <- auth;
  (match chatgpt_account_id with
   | Some account_id -> ignore (with_chatgpt_account_id client account_id)
   | None -> ());
  if auth.is_fedramp_account then
    ignore (with_fedramp_routing_header client);
  client

(* with_auth_provider errors for a runtime-bound client
   (set_provider); otherwise replaces the provider. *)
let with_auth_provider client auth =
  if client.auth.runtime_bound then
    Error "runtime-bound auth provider cannot be replaced"
  else begin
    client.auth <- auth;
    Ok client
  end

(* with_bearer_token: JWT claims are parsed only without a config
   server; a JSON data error bails, every other parse failure is
   an opaque token.  The claims parser is the login layer's,
   injected with its outcome shape. *)
let with_bearer_token client ~parse_claims token =
  let auth = bearer_auth token in
  let auth =
    if client.config_server_base_url = None then
      match parse_claims token with
      | B.Claims_ok fedramp ->
          { auth with is_fedramp_account = fedramp }
      | B.Claims_json_data_error -> auth
      | B.Claims_other_error -> auth
    else auth
  in
  if
    client.config_server_base_url = None
    && parse_claims token = B.Claims_json_data_error
  then Error B.invalid_chatgpt_access_token_claims_message
  else with_auth_provider client auth

let client_debug_fields client =
  B.backend_client_debug_fields
    {
      B.client_base_url = client.base_url;
      client_path_style = client.path_style;
      client_user_agent = client.user_agent;
      client_chatgpt_account_id = client.chatgpt_account_id;
      client_chatgpt_account_is_fedramp =
        client.chatgpt_account_is_fedramp;
      client_config_server_base_url = client.config_server_base_url;
      client_pool = client.pool;
      client_auth = "<provider>";
    }

let state_of client : B.backend_client_state =
  {
    B.client_base_url = client.base_url;
    client_path_style = client.path_style;
    client_user_agent = client.user_agent;
    client_chatgpt_account_id = client.chatgpt_account_id;
    client_chatgpt_account_is_fedramp = client.chatgpt_account_is_fedramp;
    client_config_server_base_url = client.config_server_base_url;
    client_pool = client.pool;
    client_auth = "<provider>";
  }

(* headers_with: user-agent (configured or "codex-cli"), resolved
   auth headers applied over the supplied map, chatgpt-account-id
   when a valid header value, X-OpenAI-Fedramp: true, then
   validate_headers. *)
let headers_with client supplied =
  let ua =
    match client.user_agent with Some ua -> ua | None -> "codex-cli"
  in
  let headers = header_insert supplied ("user-agent", ua) in
  match client.auth.apply_auth_headers headers with
  | Error message -> Error (B.Request_other message)
  | Ok headers ->
      let headers =
        match client.chatgpt_account_id with
        | Some account_id when header_value_valid account_id ->
            header_insert headers ("chatgpt-account-id", account_id)
        | _ -> headers
      in
      let headers =
        if client.chatgpt_account_is_fedramp then
          header_insert headers ("X-OpenAI-Fedramp", "true")
        else headers
      in
      (match client.auth.validate_headers headers with
       | Ok () -> Ok headers
       | Error message -> Error (B.Request_other message))

let headers client = headers_with client []

(* ---------- exec ladders ---------- *)

let content_type_of response =
  match header_get response.T.headers "content-type" with
  | Some value -> value
  | None -> ""

(* response-debug-context: x-error-json carries base64 JSON
   {"error":{"code":...}}; any failure is absent. *)
let base64_decode_standard s =
  let value_of c =
    match c with
    | 'A' .. 'Z' -> Char.code c - Char.code 'A'
    | 'a' .. 'z' -> Char.code c - Char.code 'a' + 26
    | '0' .. '9' -> Char.code c - Char.code '0' + 52
    | '+' -> 62
    | '/' -> 63
    | _ -> -1
  in
  let n = String.length s in
  if n mod 4 <> 0 then None
  else
    let out = Buffer.create (n / 4 * 3) in
    let rec go i =
      if i >= n then Some (Buffer.contents out)
      else
        let a = value_of s.[i] and b = value_of s.[i + 1] in
        let c = if s.[i + 2] = '=' then 0 else value_of s.[i + 2] in
        let d = if s.[i + 3] = '=' then 0 else value_of s.[i + 3] in
        if a < 0 || b < 0 || c < 0 || d < 0 then None
        else begin
          Buffer.add_char out (Char.chr ((a lsl 2) lor (b lsr 4)));
          if s.[i + 2] <> '=' then
            Buffer.add_char out
              (Char.chr (((b land 15) lsl 4) lor (c lsr 2)));
          if s.[i + 3] <> '=' then
            Buffer.add_char out
              (Char.chr (((c land 3) lsl 6) lor d));
          go (i + 4)
        end
    in
    go 0

let identity_error_code response =
  match header_get response.T.headers "x-error-json" with
  | None -> None
  | Some encoded -> (
      match base64_decode_standard encoded with
      | None -> None
      | Some decoded -> (
          match J.of_string decoded with
          | Error _ -> None
          | Ok parsed -> (
              match J.get "error" parsed with
              | Some error -> J.get_string "code" error
              | None -> None)))

let request_error_of_send_error error =
  B.request_error_from_kind
    ~is_policy:(error.kind = Send_policy)
    ~display:error.message

(* exec_request: validate_destination, send, content-type or "",
   body, bail on non-success with the verbatim wording. *)
let exec_request_with client ~send ~meth ~url ~headers ~body =
  match client.auth.validate_destination ~base_url:client.base_url ~url with
  | Error message -> Error message
  | Ok () -> (
      match send { T.meth; url; headers; body } with
      | Error error -> Error error.message
      | Ok response ->
          B.exec_request_decision ~method_:meth ~url
            ~status:response.T.status
            ~content_type:(content_type_of response)
            ~body:response.T.body)

let exec_request client ~meth ~url ~headers ~body =
  exec_request_with client ~send:client.send ~meth ~url ~headers ~body

(* exec_request_detailed: typed UnexpectedStatus carrying the
   identity error code; send failures keep their kind so the
   bootstrap ladder can classify them. *)
type detailed_error = {
  request_error : B.request_error;
  send_kind : send_error_kind option;
}

let exec_request_detailed_with client ~send ~meth ~url ~headers ~body =
  match client.auth.validate_destination ~base_url:client.base_url ~url with
  | Error message ->
      Error { request_error = B.Request_other message; send_kind = None }
  | Ok () -> (
      match send { T.meth; url; headers; body } with
      | Error error ->
          Error
            {
              request_error = request_error_of_send_error error;
              send_kind = Some error.kind;
            }
      | Ok response -> (
          match
            B.exec_request_detailed_decision ~method_:meth ~url
              ~status:response.T.status
              ~content_type:(content_type_of response)
              ~body:response.T.body
              ~identity_error_code:(identity_error_code response)
          with
          | Ok pair -> Ok pair
          | Error request_error ->
              Error { request_error; send_kind = None }))

let exec_request_detailed client ~meth ~url ~headers ~body =
  exec_request_detailed_with client ~send:client.send ~meth ~url ~headers
    ~body

let detailed_to_request_error result =
  match result with
  | Ok pair -> Ok pair
  | Error detailed -> Error detailed.request_error

(* exec_bootstrap_get: without system-proxy fallback the detailed
   result stands.  With it, the first attempt (headers + send +
   body) is bounded to 5s; only a connect/timeout/request send
   error or the elapsed bound falls through to a retry under
   RespectSystemProxy with freshly assembled headers. *)
let bootstrap_timeout_seconds = 5.0

let exec_bootstrap_get client url =
  match headers client with
  | Error request_error -> Error request_error
  | Ok request_headers ->
      if not client.allows_system_proxy_fallback then
        detailed_to_request_error
          (exec_request_detailed client ~meth:"GET" ~url
             ~headers:request_headers ~body:None)
      else
        let first () =
          exec_request_detailed client ~meth:"GET" ~url
            ~headers:request_headers ~body:None
        in
        let retry () =
          match headers client with
          | Error request_error -> Error request_error
          | Ok retry_headers ->
              detailed_to_request_error
                (exec_request_detailed_with client
                   ~send:client.system_proxy_send ~meth:"GET" ~url
                   ~headers:retry_headers ~body:None)
        in
        (match with_timeout bootstrap_timeout_seconds first with
         | None -> retry ()
         | Some (Error message) -> Error (B.Request_other message)
         | Some (Ok (Ok pair)) -> Ok pair
         | Some (Ok (Error detailed)) -> (
             match detailed.send_kind with
             | Some (Send_connect | Send_timeout | Send_request) ->
                 retry ()
             | _ -> Error detailed.request_error))

let decode_json ~url ~content_type ~body =
  match J.of_string body with
  | Ok value -> Ok value
  | Error error ->
      Error
        (B.decode_json_error ~url ~error ~content_type ~body)

let decode_json_detailed ~url ~content_type ~body =
  match decode_json ~url ~content_type ~body with
  | Ok value -> Ok value
  | Error message -> Error (B.Request_other message)

(* A plain GET endpoint: headers, exec, decode. *)
let get_json client url =
  match headers client with
  | Error request_error -> Error (B.request_error_display request_error)
  | Ok request_headers -> (
      match
        exec_request client ~meth:"GET" ~url ~headers:request_headers
          ~body:None
      with
      | Error message -> Error message
      | Ok (body, content_type) -> decode_json ~url ~content_type ~body)

let get_json_detailed ?(extra_headers = []) client url =
  match headers client with
  | Error request_error -> Error request_error
  | Ok request_headers -> (
      let request_headers =
        headers_insert_all request_headers extra_headers
      in
      match
        detailed_to_request_error
          (exec_request_detailed client ~meth:"GET" ~url
             ~headers:request_headers ~body:None)
      with
      | Error request_error -> Error request_error
      | Ok (body, content_type) ->
          decode_json_detailed ~url ~content_type ~body)

let post_json client url payload =
  match headers client with
  | Error request_error -> Error request_error
  | Ok request_headers -> (
      let request_headers =
        header_insert request_headers ("content-type", "application/json")
      in
      match
        detailed_to_request_error
          (exec_request_detailed client ~meth:"POST" ~url
             ~headers:request_headers ~body:(Some (J.to_string payload)))
      with
      | Error request_error -> Error request_error
      | Ok (body, content_type) ->
          decode_json_detailed ~url ~content_type ~body)

(* ---------- backend endpoints ---------- *)

(* get_accounts_check: bootstrap GET, decode failure is the
   fixed wording. *)
let get_accounts_check client =
  let url = B.accounts_check_url (state_of client) in
  match exec_bootstrap_get client url with
  | Error request_error -> Error request_error
  | Ok (body, _) -> (
      match J.of_string body with
      | Ok value -> Ok value
      | Error _ ->
          Error (B.Request_other B.invalid_accounts_response_message))

let get_token_usage_profile client =
  get_json client (B.token_usage_profile_url (state_of client))

(* get_account_profile: same route, detailed exec, fixed decode
   wording; unknown invocation kinds are absorbed by the
   profile_invocation_kind projection. *)
let get_account_profile client =
  let url = B.token_usage_profile_url (state_of client) in
  match headers client with
  | Error request_error -> Error request_error
  | Ok request_headers -> (
      match
        detailed_to_request_error
          (exec_request_detailed client ~meth:"GET" ~url
             ~headers:request_headers ~body:None)
      with
      | Error request_error -> Error request_error
      | Ok (body, _) -> (
          match J.of_string body with
          | Ok value -> Ok value
          | Error _ ->
              Error
                (B.Request_other
                   B.invalid_account_profile_response_message)))

let send_add_credits_nudge_email client credit_type =
  let url = B.send_add_credits_nudge_email_url (state_of client) in
  match headers client with
  | Error request_error -> Error request_error
  | Ok request_headers -> (
      let request_headers =
        header_insert request_headers
          ("content-type", "application/json")
      in
      let body =
        J.obj
          [
            ( "credit_type",
              J.str (B.add_credits_nudge_credit_type_name credit_type) );
          ]
      in
      match
        detailed_to_request_error
          (exec_request_detailed client ~meth:"POST" ~url
             ~headers:request_headers ~body:(Some (J.to_string body)))
      with
      | Ok _ -> Ok ()
      | Error request_error -> Error request_error)

let config_bundle_url client = B.config_bundle_url (state_of client)

let get_config_bundle client =
  let url = config_bundle_url client in
  match exec_bootstrap_get client url with
  | Error request_error -> Error request_error
  | Ok (body, content_type) ->
      decode_json_detailed ~url ~content_type ~body

let get_user_settings client =
  get_json_detailed
    ~extra_headers:[ ("cache-control", B.user_settings_cache_control) ]
    client
    (B.user_settings_url (state_of client))

let list_workspace_messages client =
  get_json_detailed
    ~extra_headers:
      [ ("cache-control", B.workspace_messages_cache_control) ]
    client
    (B.workspace_messages_url (state_of client))

let get_gateway_organization_messages client =
  match
    B.gateway_organization_messages_url client.config_server_base_url
  with
  | Error message -> Error (B.Request_other message)
  | Ok url ->
      get_json_detailed
        ~extra_headers:
          [ ("cache-control", B.gateway_messages_cache_control) ]
        client url

(* get_account_analytics: query-pair order from round 7; the
   response variant is tagged, decode failure never carries the
   untyped billing body. *)
let get_account_analytics client report ~start_date ~end_date =
  let url =
    B.analytics_url (state_of client) report ~start_date ~end_date
  in
  match headers client with
  | Error request_error -> Error request_error
  | Ok request_headers -> (
      match
        detailed_to_request_error
          (exec_request_detailed client ~meth:"GET" ~url
             ~headers:request_headers ~body:None)
      with
      | Error request_error -> Error request_error
      | Ok (body, _) -> (
          match J.of_string body with
          | Ok value -> Ok (B.analytics_response_variant report, value)
          | Error _ ->
              Error
                (B.Request_other B.invalid_analytics_response_message)))

(* get_plan_limit_history: an undeployed route (404) has no
   report; approximate defaults true and unknown dimensions are
   absorbed in the projection. *)
let project_plan_limit_history value =
  let approximate =
    match J.get_bool "approximate" value with
    | Some approximate -> approximate
    | None -> B.plan_limit_approximate_default
  in
  let periods =
    match J.get_list "periods" value with
    | None -> []
    | Some periods ->
        List.map
          (fun period ->
            let breakdowns =
              match J.get "breakdowns" period with
              | Some (J.Arr breakdowns) ->
                  J.arr
                    (List.map
                       (fun breakdown ->
                         let dimension =
                           match J.get_string "dimension" breakdown with
                           | Some dimension ->
                               B.plan_limit_dimension dimension
                           | None -> "unknown"
                         in
                         match breakdown with
                         | J.Obj fields ->
                             J.obj
                               (List.map
                                  (fun (name, field) ->
                                    if name = "dimension" then
                                      (name, J.str dimension)
                                    else (name, field))
                                  fields)
                         | other -> other)
                       breakdowns)
              | Some other -> other
              | None -> J.Null
            in
            match period with
            | J.Obj fields ->
                J.obj
                  (List.map
                     (fun (name, field) ->
                       if name = "breakdowns" then (name, breakdowns)
                       else (name, field))
                     fields)
            | other -> other)
          periods
  in
  match value with
  | J.Obj fields ->
      let fields =
        List.filter
          (fun (name, _) -> name <> "approximate" && name <> "periods")
          fields
      in
      J.obj
        (fields
        @ [
            ("approximate", J.bool approximate);
            ("periods", J.arr periods);
          ])
  | other -> other

let get_plan_limit_history client =
  let url = B.plan_limit_history_url (state_of client) in
  match headers client with
  | Error request_error -> Error request_error
  | Ok request_headers -> (
      match
        exec_request_detailed client ~meth:"GET" ~url
          ~headers:request_headers ~body:None
      with
      | Ok (body, _) -> (
          match J.of_string body with
          | Ok value -> Ok (Some (project_plan_limit_history value))
          | Error _ ->
              Error
                (B.Request_other B.invalid_plan_history_response_message))
      | Error detailed -> (
          match B.request_error_status detailed.request_error with
          | Some 404 -> Ok None
          | _ -> Error detailed.request_error))

(* statsig_bootstrap: 10s bound, destination validated first,
   non-success status is the error itself, payload decode
   failure keeps the status as cause under the context. *)
type statsig_context = {
  target_app : string;
  stable_id : string;
  app_version : string;
  locale : string option;
  system_name : string;
  system_version : string;
  window_type : string;
  brand_name : string;
}

let statsig_context_json context =
  J.obj
    [
      ("target_app", J.str context.target_app);
      ("stable_id", J.str context.stable_id);
      ("app_version", J.str context.app_version);
      ( "locale",
        match context.locale with
        | Some locale -> J.str locale
        | None -> J.Null );
      ("system_name", J.str context.system_name);
      ("system_version", J.str context.system_version);
      ("window_type", J.str context.window_type);
      ("brand_name", J.str context.brand_name);
    ]

let statsig_bootstrap client context =
  let url = B.statsig_bootstrap_url (state_of client) in
  match client.auth.validate_destination ~base_url:client.base_url ~url with
  | Error message -> Error message
  | Ok () -> (
      match headers client with
      | Error request_error ->
          Error (B.request_error_display request_error)
      | Ok request_headers ->
          let request_headers =
            header_insert request_headers
              ("content-type", "application/json")
          in
          let send () =
            client.send
              {
                T.meth = "POST";
                url;
                headers = request_headers;
                body = Some (J.to_string (statsig_context_json context));
              }
          in
          (match
             with_timeout
               (float_of_int B.statsig_bootstrap_timeout_seconds)
               send
           with
           | None -> Error "timeout"
           | Some (Error message) -> Error message
           | Some (Ok (Error error)) ->
               (* without_url: the send error loses the URL. *)
               Error error.message
           | Some (Ok (Ok response)) ->
               let payload =
                 match J.of_string response.T.body with
                 | Ok value ->
                     J.get_string B.statsig_bootstrap_response_field
                       value
                 | Error _ -> None
               in
               B.statsig_bootstrap_decision ~status:response.T.status
                 ~payload))

(* ---------- rate limits ---------- *)

let json_field name value =
  match J.get name value with Some field -> field | None -> J.Null

let opt_json_field name value =
  match J.get name value with
  | Some J.Null | None -> None
  | Some field -> Some field

let window_of_json = function
  | None -> None
  | Some details ->
      let used_percent =
        match J.get "used_percent" details with
        | Some (J.Num n) -> float_of_string_opt n
        | _ -> None
      in
      let limit_window_seconds = J.get_int "limit_window_seconds" details in
      let reset_at = J.get_int64 "reset_at" details in
      (match (used_percent, limit_window_seconds, reset_at) with
       | Some used_percent, Some seconds, Some reset_at ->
           Some
             {
               B.window_used_percent = used_percent;
               window_minutes = B.window_minutes_from_seconds seconds;
               window_resets_at = Some reset_at;
             }
       | _ -> None)

let credits_of_json = function
  | None -> None
  | Some details ->
      B.map_credits
        (Some
           ( (match J.get_bool "has_credits" details with
              | Some value -> value
              | None -> false),
             (match J.get_bool "unlimited" details with
              | Some value -> value
              | None -> false),
             (match opt_json_field "balance" details with
              | Some (J.Str balance) -> Some balance
              | Some other -> Some (J.to_string other)
              | None -> None) ))

let individual_limit_of_json = function
  | None -> None
  | Some details ->
      let string_field name =
        match J.get_string name details with
        | Some value -> value
        | None -> ""
      in
      let int_field name =
        match J.get_int name details with Some value -> value | None -> 0
      in
      let reset_at =
        match J.get_int "reset_at" details with
        | Some value -> value
        | None -> 0
      in
      B.map_individual_limit
        ~unit:(J.get_string "unit" details)
        ~limit:(string_field "limit") ~used:(string_field "used")
        ~remaining_percent:(int_field "remaining_percent") ~reset_at

let snapshot_of_details ~limit_id ~limit_name ~details ~credits
    ~spend_control ~plan_type ~reached_type =
  let primary, secondary =
    match details with
    | None -> (None, None)
    | Some details ->
        ( window_of_json (opt_json_field "primary_window" details),
          window_of_json (opt_json_field "secondary_window" details) )
  in
  let spend_control_reached =
    match spend_control with
    | None -> None
    | Some spend_control -> J.get_bool "reached" spend_control
  in
  let individual_limit =
    match spend_control with
    | None -> None
    | Some spend_control ->
        individual_limit_of_json
          (opt_json_field "individual_limit" spend_control)
  in
  B.make_rate_limit_snapshot ~limit_id ~limit_name ~primary ~secondary
    ~credits:(credits_of_json credits) ~individual_limit
    ~spend_control_reached ~plan_type ~reached_type

let additional_snapshot_of_json ~plan_type details =
  let metered_feature =
    match J.get_string "metered_feature" details with
    | Some value -> value
    | None -> ""
  in
  let limit_name =
    match J.get_string "limit_name" details with
    | Some value -> value
    | None -> ""
  in
  let rate_limit = opt_json_field "rate_limit" details in
  let primary, secondary =
    match rate_limit with
    | None -> (None, None)
    | Some details ->
        ( window_of_json (opt_json_field "primary_window" details),
          window_of_json (opt_json_field "secondary_window" details) )
  in
  B.make_additional_rate_limit_snapshot ~metered_feature ~limit_name
    ~primary ~secondary ~plan_type

let snapshots_from_payload payload =
  let plan_type =
    Some
      (B.map_plan_type
         (match J.get_string "plan_type" payload with
          | Some plan_type -> plan_type
          | None -> "unknown"))
  in
  let reached_type =
    match opt_json_field "rate_limit_reached_type" payload with
    | None -> None
    | Some details -> (
        match J.get_string "kind" details with
        | None -> None
        | Some kind -> B.map_rate_limit_reached_type kind)
  in
  let primary =
    snapshot_of_details ~limit_id:(Some "codex") ~limit_name:None
      ~details:(opt_json_field "rate_limit" payload)
      ~credits:(opt_json_field "credits" payload)
      ~spend_control:(opt_json_field "spend_control" payload)
      ~plan_type ~reached_type
  in
  let additional =
    match opt_json_field "additional_rate_limits" payload with
    | Some (J.Arr entries) ->
        List.map (additional_snapshot_of_json ~plan_type) entries
    | _ -> []
  in
  B.rate_limit_snapshots_from_payload ~primary ~additional

type rate_limits_with_reset_credits = {
  rate_limits : B.rate_limit_snapshot list;
  ordinary_usage_allowed : bool option;
  rate_limit_reset_credits : J.t;
  account_id : J.t;
  user_id : J.t;
  rate_limit_upsell : J.t;
}

let get_rate_limit_status client ~supports_luna_reserve =
  let url = B.rate_limit_status_url (state_of client) in
  match headers client with
  | Error request_error ->
      Error (B.request_error_display request_error)
  | Ok request_headers -> (
      let request_headers =
        headers_insert_all request_headers
          (B.rate_limit_status_headers ~supports_luna_reserve)
      in
      match
        exec_request client ~meth:"GET" ~url ~headers:request_headers
          ~body:None
      with
      | Error message -> Error message
      | Ok (body, content_type) -> decode_json ~url ~content_type ~body)

let get_rate_limits_for_usage client ~supports_luna_reserve =
  match get_rate_limit_status client ~supports_luna_reserve with
  | Error message -> Error message
  | Ok payload ->
      let rate_limits_payload = json_field "rate_limits" payload in
      let ordinary_usage_allowed =
        B.ordinary_usage_allowed
          (match opt_json_field "rate_limit" rate_limits_payload with
           | None -> None
           | Some limit -> J.get_bool "allowed" limit)
      in
      let rate_limits = snapshots_from_payload rate_limits_payload in
      let plan_type =
        match rate_limits with
        | first :: _ -> first.B.snapshot_plan_type
        | [] -> None
      in
      let additional =
        match opt_json_field "additional_rate_limits" payload with
        | Some (J.Arr entries) ->
            List.filter_map
              (fun entry ->
                match opt_json_field "details" entry with
                | None -> None
                | Some details ->
                    let snapshot =
                      additional_snapshot_of_json ~plan_type details
                    in
                    Some
                      (B.attach_normal_model_slug snapshot
                         (J.get_string "normal_model_slug" entry)))
              entries
        | _ -> []
      in
      Ok
        {
          rate_limits = rate_limits @ additional;
          ordinary_usage_allowed;
          rate_limit_reset_credits =
            json_field "rate_limit_reset_credits" payload;
          account_id = json_field "account_id" payload;
          user_id = json_field "user_id" payload;
          rate_limit_upsell = json_field "rate_limit_upsell" payload;
        }

let get_rate_limits_with_reset_credits client =
  get_rate_limits_for_usage client ~supports_luna_reserve:false

let get_rate_limits_with_luna_reserve client =
  get_rate_limits_for_usage client ~supports_luna_reserve:true

let get_rate_limits_many client =
  match get_rate_limits_with_reset_credits client with
  | Ok result -> Ok result.rate_limits
  | Error message -> Error message

let get_rate_limits client =
  match get_rate_limits_many client with
  | Error message -> Error message
  | Ok snapshots -> (
      match B.preferred_rate_limit_snapshot snapshots with
      | Some snapshot -> Ok snapshot
      | None -> Error "rate limit snapshots are empty")

let list_rate_limit_reset_credits client =
  get_json client (B.rate_limit_reset_credits_url (state_of client))

let consume_rate_limit_reset_credit_request client ~redeem_request_id
    ~credit_id =
  let url = B.consume_rate_limit_reset_credit_url (state_of client) in
  match headers client with
  | Error request_error ->
      Error (B.request_error_display request_error)
  | Ok request_headers -> (
      let request_headers =
        header_insert request_headers
          ("content-type", "application/json")
      in
      let body = B.consume_reset_credit_body ~redeem_request_id ~credit_id in
      match
        exec_request client ~meth:"POST" ~url ~headers:request_headers
          ~body:(Some (J.to_string body))
      with
      | Error message -> Error message
      | Ok (body, content_type) -> decode_json ~url ~content_type ~body)

let consume_rate_limit_reset_credit client redeem_request_id =
  consume_rate_limit_reset_credit_request client ~redeem_request_id
    ~credit_id:None

let consume_rate_limit_reset_credit_by_id client ~redeem_request_id
    ~credit_id =
  consume_rate_limit_reset_credit_request client ~redeem_request_id
    ~credit_id:(Some credit_id)

(* ---------- thread / task usage ---------- *)

type thread_usage = {
  usage_thread_id : string;
  estimated_usage_credits_micros : int64;
  estimated_usage_usd_micros : int64 option;
  native_usage_usd_micros : int64 option;
  groups : J.t list;
}

let get_threads_usage client thread_ids =
  if not (B.thread_usage_batch_valid thread_ids) then
    Error (B.Request_other B.thread_usage_batch_error)
  else
    let url = B.thread_usage_url (state_of client) in
    let body =
      J.obj
        [ ("thread_ids", J.arr (List.map J.str thread_ids)) ]
    in
    match post_json client url body with
    | Error request_error -> Error request_error
    | Ok response -> (
        match J.get_list "threads" response with
        | None ->
            Error (B.Request_other B.invalid_thread_usage_response_message)
        | Some rows ->
            let parsed =
              List.map
                (fun row ->
                  ( (match J.get_string "thread_id" row with
                     | Some id -> id
                     | None -> ""),
                    J.get_int64 "estimated_usage_credits_micros" row,
                    row ))
                rows
            in
            (match
               B.thread_usage_filter ~requested:thread_ids
                 ~rows:
                   (List.map
                      (fun (id, estimate, _) -> (id, estimate))
                      parsed)
             with
             | Error message -> Error (B.Request_other message)
             | Ok _ ->
                 Ok
                   (List.filter_map
                      (fun (id, estimate, row) ->
                        match estimate with
                        | None -> None
                        | Some estimate ->
                            Some
                              {
                                usage_thread_id = id;
                                estimated_usage_credits_micros = estimate;
                                estimated_usage_usd_micros =
                                  J.get_int64
                                    "estimated_usage_usd_micros" row;
                                native_usage_usd_micros =
                                  J.get_int64 "native_usage_usd_micros"
                                    row;
                                groups =
                                  (match J.get_list "groups" row with
                                   | Some groups -> groups
                                   | None -> []);
                              })
                      parsed)))

let get_thread_usage client thread_id =
  match get_threads_usage client [ thread_id ] with
  | Error request_error -> Error request_error
  | Ok rows -> (
      match
        List.find_opt
          (fun row -> row.usage_thread_id = thread_id)
          rows
      with
      | Some row -> Ok row
      | None -> Error (B.Request_other B.thread_usage_omitted_error))

type task_usage_thread = {
  task_thread_id : string;
  created_at : string option;
  descendant_thread_ids : string list;
}

let task_amounts_percentages amounts =
  List.map
    (fun name ->
      match J.get name amounts with
      | Some (J.Num n) -> float_of_string_opt n
      | _ -> None)
    [ "five_hour_limit_percent"; "weekly_limit_percent" ]

let task_amounts_credits_valid amounts =
  match J.get "balance_usage_credits" amounts with
  | None | Some J.Null -> true
  | Some (J.Str credits) -> B.task_credits_valid credits
  | Some _ -> false

let get_task_usage client threads =
  let batch =
    List.map
      (fun thread ->
        (thread.task_thread_id, thread.descendant_thread_ids))
      threads
  in
  if not (B.task_usage_batch_valid batch) then
    Error (B.Request_other B.task_usage_batch_error)
  else
    let url = B.task_usage_url (state_of client) in
    let body =
      J.obj
        [
          ( "threads",
            J.arr
              (List.map
                 (fun thread ->
                   J.obj
                     [
                       ("thread_id", J.str thread.task_thread_id);
                       ( "created_at",
                         match thread.created_at with
                         | Some created_at -> J.str created_at
                         | None -> J.Null );
                       ( "descendant_thread_ids",
                         J.arr
                           (List.map J.str
                              thread.descendant_thread_ids) );
                     ])
                 threads) );
        ]
    in
    match post_json client url body with
    | Error request_error -> Error request_error
    | Ok response -> (
        match J.get_list "threads" response with
        | None ->
            Error (B.Request_other B.invalid_task_usage_response_message)
        | Some rows ->
            let requested_roots =
              List.map (fun thread -> thread.task_thread_id) threads
            in
            let returned =
              List.map
                (fun row ->
                  let groups =
                    match J.get_list "groups" row with
                    | Some groups -> groups
                    | None -> []
                  in
                  ( (match J.get_string "thread_id" row with
                     | Some id -> id
                     | None -> ""),
                    task_amounts_percentages row
                    @ List.concat_map task_amounts_percentages groups ))
                rows
            in
            let credits_ok =
              List.for_all
                (fun row ->
                  task_amounts_credits_valid row
                  && List.for_all task_amounts_credits_valid
                       (match J.get_list "groups" row with
                        | Some groups -> groups
                        | None -> []))
                rows
            in
            let status_ok =
              List.for_all
                (fun row ->
                  match J.get_string "data_status" row with
                  | Some status -> B.task_usage_status_name status <> None
                  | None -> false)
                rows
            in
            if
              (not
                 (B.task_usage_response_valid ~requested_roots ~returned))
              || not credits_ok || not status_ok
            then
              Error
                (B.Request_other B.invalid_task_usage_response_message)
            else Ok response)

(* ---------- turn costs ---------- *)

type chatgpt_turn_cost = {
  cost_turn_id : string;
  cost_model : string option;
  estimated_usage_usd_micros : int64 option;
  native_usage_usd_micros : int64 option;
  settled_response_ids : string list option;
}

let visible_total_usd_micros cost =
  B.visible_total_usd_micros
    ~estimated:cost.estimated_usage_usd_micros
    ~native:cost.native_usage_usd_micros

let turn_cost_of_json row =
  {
    cost_turn_id =
      (match J.get_string "turn_id" row with
       | Some id -> id
       | None -> "");
    cost_model = J.get_string "model" row;
    estimated_usage_usd_micros =
      J.get_int64 "estimated_usage_usd_micros" row;
    native_usage_usd_micros =
      (match J.get "native_usage_usd_micros" row with
       | None -> B.legacy_native_usd_micros
       | Some J.Null -> None
       | Some (J.Num n) -> Int64.of_string_opt n
       | Some _ -> None);
    settled_response_ids =
      (match J.get_list "settled_response_ids" row with
       | None -> None
       | Some ids ->
           Some
             (List.filter_map
                (function J.Str id -> Some id | _ -> None)
                ids));
  }

(* BTreeMap order: threads sorted by id before serialization. *)
let query_chatgpt_turn_costs client threads =
  let threads =
    List.sort (fun (a, _) (b, _) -> String.compare a b) threads
  in
  let url = B.chatgpt_turn_costs_url (state_of client) in
  match post_json client url (B.turn_costs_request_body threads) with
  | Error request_error -> Error request_error
  | Ok response -> (
      match J.get_list "threads" response with
      | None -> Error (B.Request_other "missing threads in response")
      | Some rows ->
          Ok
            (List.map
               (fun row ->
                 ( (match J.get_string "thread_id" row with
                    | Some id -> id
                    | None -> ""),
                   List.map turn_cost_of_json
                     (match J.get_list "turns" row with
                      | Some turns -> turns
                      | None -> []) ))
               rows))

(* API-key turn costs: host rewrite, path replacement, query and
   fragment cleared, provider-scope headers only, client auth
   applied after provider headers. *)
let split_url url =
  let scheme_end =
    let rec find i =
      if i + 3 > String.length url then None
      else if String.sub url i 3 = "://" then Some i
      else find (i + 1)
    in
    find 0
  in
  match scheme_end with
  | None -> None
  | Some i ->
      let rest = String.sub url (i + 3) (String.length url - i - 3) in
      let authority_end =
        let rec find j =
          if j >= String.length rest then String.length rest
          else if rest.[j] = '/' || rest.[j] = '?' || rest.[j] = '#'
          then j
          else find (j + 1)
        in
        find 0
      in
      let authority = String.sub rest 0 authority_end in
      let host =
        match String.rindex_opt authority '@' with
        | Some at ->
            String.sub authority (at + 1)
              (String.length authority - at - 1)
        | None -> authority
      in
      let host =
        match String.index_opt host ':' with
        | Some colon -> String.sub host 0 colon
        | None -> host
      in
      Some (String.sub url 0 (i + 3), authority, host)

let api_key_turn_cost_url base_url =
  match split_url base_url with
  | None -> Error ("invalid url: " ^ base_url)
  | Some (scheme, authority, host) ->
      let authority =
        match B.api_key_turn_cost_analytics_host (Some host) with
        | None -> authority
        | Some analytics_host ->
            (* Replace the host, keeping userinfo/port shape. *)
            let suffix =
              String.sub authority (String.length host)
                (String.length authority - String.length host)
            in
            let prefix =
              match String.rindex_opt authority '@' with
              | Some at -> String.sub authority 0 (at + 1)
              | None -> ""
            in
            prefix ^ analytics_host ^ suffix
      in
      Ok (scheme ^ authority ^ B.api_key_turn_cost_path)

let query_api_key_turn_costs_at client ~url ~turn_ids ~provider_headers =
  match headers_with client provider_headers with
  | Error request_error -> Error request_error
  | Ok request_headers -> (
      let request_headers =
        header_insert request_headers
          ("content-type", "application/json")
      in
      let body =
        J.obj [ ("turn_ids", J.arr (List.map J.str turn_ids)) ]
      in
      match
        detailed_to_request_error
          (exec_request_detailed client ~meth:"POST" ~url
             ~headers:request_headers ~body:(Some (J.to_string body)))
      with
      | Error request_error -> Error request_error
      | Ok (body, content_type) -> (
          match decode_json_detailed ~url ~content_type ~body with
          | Error request_error -> Error request_error
          | Ok response -> (
              match J.get_list "turns" response with
              | None ->
                  Error
                    (B.Request_other "missing turns in response")
              | Some turns ->
                  let valid =
                    List.for_all
                      (fun turn ->
                        match J.get_string "status" turn with
                        | Some status ->
                            B.api_key_turn_cost_status status <> None
                        | None -> false)
                      turns
                  in
                  if valid then Ok turns
                  else
                    Error
                      (B.Request_other
                         "invalid api key turn cost status"))))

let query_api_key_turn_costs client ~turn_ids ~provider_headers =
  match api_key_turn_cost_url client.base_url with
  | Error message -> Error (B.Request_other message)
  | Ok url ->
      query_api_key_turn_costs_at client ~url ~turn_ids
        ~provider_headers:
          (B.api_key_provider_scope_headers provider_headers)

(* ---------- voice settings / transcribe / delete / share ---------- *)

let query_string pairs =
  String.concat "&"
    (List.map
       (fun (name, value) -> name ^ "=" ^ value)
       pairs)

let voice_settings_request client ~meth ~path ~query =
  let url =
    B.voice_settings_url client.base_url path ^ "?" ^ query_string query
  in
  match headers client with
  | Error request_error ->
      Error (B.request_error_display request_error)
  | Ok request_headers -> (
      match
        client.auth.validate_destination ~base_url:client.base_url ~url
      with
      | Error message -> Error message
      | Ok () -> (
          match
            client.send
              { T.meth; url; headers = request_headers; body = None }
          with
          | Error error -> Error error.message
          | Ok response -> (
              match B.voice_settings_status_decision response.T.status with
              | Ok () -> Ok response
              | Error message -> Error message)))

let get_voice_settings client spoken_language =
  match
    voice_settings_request client ~meth:"GET"
      ~path:B.voice_settings_path
      ~query:(B.voice_settings_query spoken_language)
  with
  | Error message -> Error message
  | Ok response -> (
      match J.of_string response.T.body with
      | Ok value -> Ok value
      | Error error -> Error error)

let set_voice client voice =
  match
    voice_settings_request client ~meth:"PATCH" ~path:B.set_voice_path
      ~query:(B.set_voice_query voice)
  with
  | Ok _ -> Ok ()
  | Error message -> Error message

(* transcribe_audio: multipart file field, bounded response,
   {text} decode. *)
let transcribe_audio client ~mime ~bytes =
  match B.transcribe_extension mime with
  | Error message -> Error message
  | Ok extension -> (
      let url = B.transcribe_url client.base_url in
      match
        client.auth.validate_destination ~base_url:client.base_url ~url
      with
      | Error message -> Error message
      | Ok () -> (
          match headers client with
          | Error request_error ->
              Error (B.request_error_display request_error)
          | Ok request_headers ->
              let boundary = client.new_boundary () in
              let body =
                B.transcribe_multipart ~boundary ~extension ~mime ~bytes
              in
              let request_headers =
                header_insert request_headers
                  ("content-type", B.transcribe_content_type boundary)
              in
              (match
                 client.send
                   {
                     T.meth = "POST";
                     url;
                     headers = request_headers;
                     body = Some body;
                   }
               with
               | Error error -> Error error.message
               | Ok response -> (
                   match
                     B.transcribe_status_decision response.T.status
                   with
                   | Error message -> Error message
                   | Ok () ->
                       if
                         String.length response.T.body
                         > B.transcribe_max_response_bytes
                       then
                         Error
                           "response body exceeded the maximum size"
                       else
                         (match J.of_string response.T.body with
                          | Ok value -> (
                              match J.get_string "text" value with
                              | Some text -> Ok text
                              | None ->
                                  Error
                                    "missing field `text` in \
                                     transcription response")
                          | Error error -> Error error)))))

(* record_local_thread_delete_requests: one acknowledgment for
   all eligible threads; receipt errors carry no request data
   or response body. *)
let record_local_thread_delete_requests client ~thread_ids ~user_id
    ~account_id =
  let url = B.local_thread_delete_url client.base_url in
  match client.auth.validate_destination ~base_url:client.base_url ~url with
  | Error _ -> Error B.Delete_auth
  | Ok () -> (
      match headers client with
      | Error _ -> Error B.Delete_auth
      | Ok request_headers ->
          let events =
            List.map
              (fun thread_id ->
                J.obj
                  [
                    ("event_type", J.str B.local_thread_delete_event_type);
                    ( "event_params",
                      J.obj
                        [
                          ("thread_id", J.str thread_id);
                          ("user_id", J.str user_id);
                          ("account_id", J.str account_id);
                        ] );
                  ])
              thread_ids
          in
          let request_headers =
            header_insert request_headers
              ("content-type", "application/json")
          in
          (match
             client.send
               {
                 T.meth = "POST";
                 url;
                 headers = request_headers;
                 body =
                   Some
                     (J.to_string
                        (J.obj [ ("events", J.arr events) ]));
               }
           with
           | Error error ->
               if error.kind = Send_timeout then Error B.Delete_timeout
               else Error B.Delete_transport
           | Ok response ->
               if response.T.status = 204 then Ok ()
               else Error (B.Delete_unexpected_status response.T.status)))

(* share_feedback: workspace gate, no-redirect client, only the
   account-routing and residency headers forwarded. *)
let is_openai_api_url url =
  match split_url url with
  | None -> false
  | Some (_, _, host) ->
      host = "api.openai.com" || host = "chatgpt.com"
      || host = "chat.openai.com"
      || ends_with ".openai.com" host
      || ends_with ".chatgpt.com" host

let url_path url =
  match split_url url with
  | None -> ""
  | Some (scheme, authority, _) ->
      let prefix = scheme ^ authority in
      let rest =
        String.sub url (String.length prefix)
          (String.length url - String.length prefix)
      in
      let stop =
        let rec find i =
          if i >= String.length rest then String.length rest
          else if rest.[i] = '?' || rest.[i] = '#' then i
          else find (i + 1)
        in
        find 0
      in
      String.sub rest 0 stop

let share_feedback ~send ~redirect_reject ~provider_base_url
    ~provider_headers ~auth ~report_id ~session_id ~thread_id ~turn_ids =
  let model = trim_end_char '/' provider_base_url in
  let gate =
    B.share_feedback_gate ~redirect_reject
      ~is_openai_api_url:(is_openai_api_url model)
      ~path:(url_path model)
      ~has_query:(contains "?" model)
      ~has_fragment:(contains "#" model)
  in
  if not gate then Error "share feedback gate rejected the provider route"
  else
    (* Url::join("wham/feedback/share") replaces the last path
       segment of .../backend-api/codex. *)
    let url =
      let parent =
        match String.rindex_opt model '/' with
        | Some i -> String.sub model 0 (i + 1)
        | None -> model ^ "/"
      in
      parent ^ B.share_feedback_path
    in
    let client =
      client_new_without_redirects ~send provider_base_url
    in
    match with_auth_provider client auth with
    | Error message -> Error message
    | Ok client -> (
        match
          client.auth.validate_destination ~base_url:client.base_url
            ~url
        with
        | Error message -> Error message
        | Ok () ->
            let forwarded =
              List.filter_map
                (fun name ->
                  match header_get provider_headers name with
                  | Some value -> Some (name, value)
                  | None -> None)
                B.share_feedback_forwarded_headers
            in
            (match headers_with client forwarded with
             | Error request_error ->
                 Error (B.request_error_display request_error)
             | Ok request_headers ->
                 let request_headers =
                   header_insert request_headers
                     ("content-type", "application/json")
                 in
                 let body =
                   J.obj
                     [
                       ("report_id", J.str report_id);
                       ("session_id", J.str session_id);
                       ("thread_id", J.str thread_id);
                       ("turn_ids", J.arr (List.map J.str turn_ids));
                     ]
                 in
                 (match
                    client.send
                      {
                        T.meth = "POST";
                        url;
                        headers = request_headers;
                        body = Some (J.to_string body);
                      }
                  with
                  | Error error -> Error error.message
                  | Ok response ->
                      if is_success_status response.T.status then Ok ()
                      else
                        Error
                          (Printf.sprintf "HTTP %s"
                             (status_display response.T.status)))))

(* ---------- registry ---------- *)

let registry =
  [
    "Client::new"; "Client::new_without_redirects";
    "Client::for_config_endpoint"; "Client::from_auth";
    "Client::with_auth_provider"; "Client::with_bearer_token";
    "Client::with_user_agent"; "Client::with_chatgpt_account_id";
    "Client::with_fedramp_routing_header"; "Client::with_path_style";
    "Client::headers"; "Client::headers_with";
    "Client::exec_request"; "Client::exec_request_detailed";
    "Client::exec_bootstrap_get"; "Client::decode_json";
    "Client::get_accounts_check"; "Client::get_token_usage_profile";
    "Client::get_account_profile";
    "Client::send_add_credits_nudge_email";
    "Client::get_config_bundle"; "Client::config_bundle_url";
    "Client::get_user_settings"; "Client::list_workspace_messages";
    "Client::get_gateway_organization_messages";
    "Client::get_account_analytics";
    "Client::get_plan_limit_history"; "Client::statsig_bootstrap";
    "Client::get_rate_limits"; "Client::get_rate_limits_many";
    "Client::get_rate_limits_with_reset_credits";
    "Client::get_rate_limits_with_luna_reserve";
    "Client::list_rate_limit_reset_credits";
    "Client::consume_rate_limit_reset_credit";
    "Client::consume_rate_limit_reset_credit_by_id";
    "Client::get_thread_usage"; "Client::get_threads_usage";
    "Client::get_task_usage"; "Client::query_chatgpt_turn_costs";
    "Client::query_api_key_turn_costs";
    "Client::query_api_key_turn_costs_at";
    "Client::get_voice_settings"; "Client::set_voice";
    "Client::transcribe_audio";
    "Client::record_local_thread_delete_requests";
    "Client::share_feedback";
    "ChatgptTurnCost::visible_total_usd_micros";
    "RequestError::status"; "RequestError::is_unauthorized";
    "extract_response_debug_context_from_headers";
  ]

let registry_count = List.length registry
