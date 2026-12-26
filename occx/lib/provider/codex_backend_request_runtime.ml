(* Backend-client request execution + runtime-auth client
   (unit-test surface round ten).  Upstream:
   backend-client/src/client.rs (exec_request_detailed,
   exec_bootstrap_get, transcribe_audio,
   record_local_thread_delete_requests, get_accounts_check,
   get_config_bundle, with_bearer_token), client/statsig.rs,
   client_request_tests.rs, client/runtime_auth_tests.rs,
   model-provider/src/client_auth.rs and
   chatgpt/src/{chatgpt_client,connectors}.rs helpers.

   The transport is an injected send seam (the wiremock role
   upstream): it receives the fully shaped request plus the
   route the production code selected (default route or the
   system-proxy fallback route resolved for that destination)
   and answers a response or a classified transport failure.
   Everything else is production: header precedence, fresh
   per-request runtime proofs, credential-source binding,
   selector validation, destination validation, redirect
   credential stripping, network-policy denial, bootstrap
   fallback eligibility, and response decoding.

   Fail-closed rules pinned here: a runtime-bound client
   cannot have its credentials replaced, a switched session
   never signs, unsupported OpenAI destinations reject before
   registration, invalid organization/project selectors never
   fall back to the default resource, credentials never cross
   a redirect origin, policy denial never retries through the
   proxy, and only a 204 acknowledges a thread delete. *)

module B = Codex_backend
module C = Codex_backend_client
module J = Codex_json
module R = Codex_runtime_auth
module E = Codex_remote_control

let ( let* ) = Result.bind

(* ---------- transport seam ---------- *)

type route = Default_route | System_proxy_route of string

type transport_request = {
  meth : string;
  url : string;
  headers : (string * string) list;
  body : string option;
  route : route;
}

type transport_response = {
  status : int;
  resp_headers : (string * string) list;
  content_type : string;
  body : string;
}

(* Route_error kinds mirror RouteAwareRequestError
   classification: "connect" | "timeout" | "request" are the
   bootstrap-retryable arms; anything else is not.  Body_timeout
   is the elapsed 5s bootstrap budget (stalled body). *)
type transport_error =
  | Route_error of string
  | Body_timeout
  | Transport_other of string

type send = transport_request -> (transport_response, transport_error) result

(* ---------- network policy ---------- *)

type destination_policy = Unrestricted | Restricted of string list

type policy_denial = Policy_revoked | Policy_destination | Policy_unpublished

type network_policy = {
  mutable revision : int;
  mutable published : (int * destination_policy) option;
}

let make_network_policy () = { revision = 0; published = None }

let policy_revision policy = policy.revision

let policy_publish policy revision destination =
  if revision <> policy.revision then false
  else begin
    policy.published <- Some (revision, destination);
    true
  end

let policy_invalidate policy =
  policy.revision <- policy.revision + 1;
  policy.published <- None

(* A client captures the policy revision it was built under.
   An unpublished policy denies everything; a restricted
   policy denies unlisted hosts as a destination denial even
   for a stale client; a republished unrestricted policy
   denies stale clients as revoked. *)
let policy_check policy ~captured_revision ~url =
  match policy.published with
  | None -> Error Policy_unpublished
  | Some (revision, Restricted hosts) ->
      let host =
        match Codex_http_client.parse_url url with
        | Some parsed -> Option.value parsed.Codex_http_client.host ~default:""
        | None -> ""
      in
      if List.mem host hosts then
        if revision = captured_revision then Ok () else Error Policy_revoked
      else Error Policy_destination
  | Some (revision, Unrestricted) ->
      if revision = captured_revision then Ok () else Error Policy_revoked

(* ---------- factory / client ---------- *)

type redirect_policy = Follow_redirects | Reject_redirects

type factory = {
  proxy_policy : string;
  system_proxy_fallback : bool;
  redirects : redirect_policy;
  policy : network_policy option;
  resolve_system_proxy : string -> string option;
}

let make_factory ?(proxy_policy = "reqwest_default")
    ?(system_proxy_fallback = false) ?(redirects = Follow_redirects) ?policy
    ?(resolve_system_proxy = fun _ -> None) () =
  { proxy_policy; system_proxy_fallback; redirects; policy; resolve_system_proxy }

let with_system_proxy_fallback factory =
  { factory with system_proxy_fallback = true }

let with_network_policy factory policy = { factory with policy = Some policy }

let without_redirects factory = { factory with redirects = Reject_redirects }

(* ---------- credentials and runtime registration ---------- *)

type credential = {
  token : string;
  session_id : string option;
  account_id : string option;
}

type runtime_mode = Dual_header | Assertion_only

type runtime_registration = {
  runtime_id : string;
  actor : R.actor_info;
}

(* The manager owns registration caching per resource
   selection and the proof signer.  register is the injected
   registration endpoint seam; sign must mint a fresh proof
   per call. *)
type runtime_manager = {
  register :
    organization_id:string option ->
    project_id:string option ->
    (runtime_registration, string) result;
  sign : runtime_id:string -> credential -> string;
  registrations : (string * runtime_registration) list ref;
}

let make_runtime_manager ~register ~sign =
  { register; sign; registrations = ref [] }

let selection_key organization_id project_id =
  Option.value organization_id ~default:"" ^ "\000"
  ^ Option.value project_id ~default:""

let registration_for manager ~organization_id ~project_id =
  let key = selection_key organization_id project_id in
  match List.assoc_opt key !(manager.registrations) with
  | Some registration -> Ok registration
  | None ->
      let* registration = manager.register ~organization_id ~project_id in
      manager.registrations := (key, registration) :: !(manager.registrations);
      Ok registration

type client_auth =
  | Provider_auth of {
      provider_headers : unit -> (string * string) list;
      provider_fedramp : bool;
    }
  | Runtime_auth of {
      manager : runtime_manager;
      mode : runtime_mode;
      credential_source : unit -> credential;
      bound_session_id : string option;
      bound_account_id : string option;
    }

type client = {
  base_url : string;
  style : B.path_style;
  config_server_base_url : string option;
  factory : factory;
  captured_policy_revision : int;
  auth : client_auth;
  account_id : string option;
  fedramp_routing : bool;
  user_agent : string option;
  send : send;
}

type request_error =
  | Policy of policy_denial
  | Unexpected_status of {
      meth : string;
      url : string;
      status : int;
      content_type : string;
      body : string;
      identity_error_code : string option;
    }
  | Other_error of string

let request_error_status = function
  | Unexpected_status { status; _ } -> Some status
  | Policy _ | Other_error _ -> None

let is_runtime_auth_denial ~status ~body ~identity_error_code =
  if status <> 401 && status <> 403 then false
  else
    let terminal = function
      | Some
          ( "runtime_assertion_invalid" | "runtime_instance_paused"
          | "runtime_instance_revoked" | "invalid_agent_instance_assertion" ) ->
          true
      | _ -> false
    in
    if terminal identity_error_code then true
    else
      match J.of_string body with
      | Ok json ->
          terminal
            (match J.get "error" json with
             | Some error -> J.get_string "code" error
             | None -> None)
      | Error _ -> false

let request_error_is_unauthorized = function
  | Unexpected_status { status; body; identity_error_code; _ } ->
      status = 401
      && not (is_runtime_auth_denial ~status ~body ~identity_error_code)
  | Policy _ | Other_error _ -> false

let make_client ~base_url ?config_server_base_url ~factory ~send () =
  let base_url = B.normalize_backend_base_url base_url in
  {
    base_url;
    style = B.path_style_of_base_url base_url;
    config_server_base_url;
    factory;
    captured_policy_revision =
      (match factory.policy with
       | Some policy -> policy_revision policy
       | None -> 0);
    auth =
      Provider_auth { provider_headers = (fun () -> []); provider_fedramp = false };
    account_id = None;
    fedramp_routing = false;
    user_agent = None;
    send;
  }

let for_config_endpoint ~base_url ~factory ~send () =
  make_client ~base_url ~config_server_base_url:base_url
    ~factory:(without_redirects factory) ~send ()

let with_chatgpt_account_id client account_id =
  { client with account_id = Some account_id }

let with_user_agent client user_agent =
  match B.with_user_agent_decision ~current:client.user_agent ~candidate:user_agent with
  | Some _ as kept -> { client with user_agent = kept }
  | None -> client

let with_fedramp_routing_header client = { client with fedramp_routing = true }

let outbound_proxy_policy client = client.factory.proxy_policy

(* Replacing credentials on a runtime-bound client is an
   error, never a silent downgrade. *)
let with_auth_provider client provider_headers =
  match client.auth with
  | Runtime_auth _ ->
      Error "cannot replace credentials on a runtime-bound client"
  | Provider_auth _ ->
      Ok
        {
          client with
          auth =
            Provider_auth { provider_headers; provider_fedramp = false };
        }

let claims_error_is_data message =
  let starts prefix =
    String.length message >= String.length prefix
    && String.sub message 0 (String.length prefix) = prefix
  in
  starts "invalid type" || starts "duplicate field" || starts "missing field"

(* with_bearer_token: <redacted>
   data-shaped JWT claim errors bail; opaque tokens pass;
   a fedramp claim ORs into the provider routing flag, so a
   refreshed non-fedramp token drops the header again. *)
let with_bearer_token client token =
  let fedramp =
    if client.config_server_base_url <> None then Ok false
    else
      match Codex_auth.parse_chatgpt_jwt_claims token with
      | Ok claims -> Ok claims.Codex_auth.chatgpt_account_is_fedramp
      | Error message when claims_error_is_data message ->
          Error "Invalid ChatGPT access token claims"
      | Error _ -> Ok false
  in
  let* provider_fedramp = fedramp in
  match client.auth with
  | Runtime_auth _ ->
      Error "cannot replace credentials on a runtime-bound client"
  | Provider_auth _ ->
      Ok
        {
          client with
          auth =
            Provider_auth
              {
                provider_headers =
                  (fun () -> [ ("authorization", "Bearer " ^ token) ]);
                provider_fedramp;
              };
        }

(* ---------- header resolution ---------- *)

(* HeaderMap insert semantics: a later same-name value
   replaces the earlier one, so lookup takes the last. *)
let header_value headers name =
  List.fold_left
    (fun found (k, v) ->
      if String.lowercase_ascii k = String.lowercase_ascii name then Some v
      else found)
    None headers

let set_header headers name value =
  List.filter
    (fun (k, _) -> String.lowercase_ascii k <> String.lowercase_ascii name)
    headers
  @ [ (name, value) ]

let remove_header headers name =
  List.filter
    (fun (k, _) -> String.lowercase_ascii k <> String.lowercase_ascii name)
    headers

let valid_header_value value =
  String.for_all
    (fun c ->
      let code = Char.code c in
      code = 9 || (code >= 32 && code < 127))
    value

(* Selector headers must be valid header values; an invalid
   organization/project selector is an error, never a silent
   fall back to the default resource. *)
let validate_selector_headers headers =
  let check name =
    match header_value headers name with
    | Some value when not (valid_header_value value) ->
        Error ("invalid " ^ name ^ " selector")
    | _ -> Ok ()
  in
  let* () = check R.openai_organization_header in
  check R.openai_project_header

(* Resolve auth headers for one request.  Runtime clients
   re-read the credential source, refuse a switched session,
   register (cached) for the requested resource selection,
   validate the account/org selectors against the registered
   actor, and mint a fresh proof. *)
let resolve_auth_headers client initial =
  match client.auth with
  | Provider_auth { provider_headers; provider_fedramp } ->
      let headers =
        List.fold_left
          (fun acc (k, v) -> set_header acc k v)
          initial (provider_headers ())
      in
      Ok (headers, provider_fedramp)
  | Runtime_auth { manager; mode; credential_source; bound_session_id; _ } ->
      let credential = credential_source () in
      if
        bound_session_id <> None
        && credential.session_id <> bound_session_id
      then Error "credential session changed for runtime-bound client"
      else
        let* () = validate_selector_headers initial in
        let organization_id =
          header_value initial R.openai_organization_header
        in
        let project_id = header_value initial R.openai_project_header in
        let* registration =
          registration_for manager ~organization_id ~project_id
        in
        (* The selected account is part of selector validation:
           a workspace switch after binding fails closed. *)
        let selector_headers =
          match client.account_id with
          | Some account ->
              set_header initial R.chatgpt_account_id_header account
          | None -> initial
        in
        let* () =
          R.validate_runtime_selectors selector_headers registration.actor
        in
        let proof =
          manager.sign ~runtime_id:registration.runtime_id credential
        in
        let headers = remove_header initial "x-openai-agent-assertion" in
        let headers =
          match mode with
          | Dual_header ->
              let headers =
                set_header headers "authorization"
                  ("Bearer " ^ credential.token)
              in
              set_header headers "x-openai-agent-assertion" proof
          | Assertion_only ->
              set_header headers "authorization" ("AgentAssertion " ^ proof)
        in
        Ok (headers, false)

let headers_with client initial =
  let headers =
    set_header initial "user-agent"
      (Option.value client.user_agent ~default:B.backend_default_user_agent)
  in
  let* headers, provider_fedramp = resolve_auth_headers client headers in
  let headers =
    match client.account_id with
    | Some account when valid_header_value account ->
        set_header headers R.chatgpt_account_id_header account
    | _ -> headers
  in
  let headers =
    if client.fedramp_routing || provider_fedramp then
      set_header headers "X-OpenAI-Fedramp" "true"
    else remove_header headers "X-OpenAI-Fedramp"
  in
  Ok headers

let headers client = headers_with client []

(* ---------- destination + policy gates ---------- *)

let validate_destination client url =
  match client.auth with
  | Provider_auth _ -> Ok ()
  | Runtime_auth _ ->
      R.client_auth_validate_destination
        (R.Client_runtime { mode = "runtime"; source_generation = 0L })
        ~base_url:client.base_url ~url

let check_policy client url =
  match client.factory.policy with
  | None -> Ok ()
  | Some policy ->
      policy_check policy
        ~captured_revision:client.captured_policy_revision ~url
      |> Result.map_error (fun denial -> Policy denial)

(* ---------- request execution with redirects ---------- *)

let origin_of url =
  match Codex_http_client.parse_url url with
  | Some parsed ->
      Some
        ( parsed.Codex_http_client.scheme,
          parsed.Codex_http_client.host,
          parsed.Codex_http_client.port )
  | None -> None

let identity_error_code_of resp_headers =
  match header_value resp_headers "x-error-json" with
  | None -> None
  | Some encoded -> (
      match E.base64_decode encoded with
      | None -> None
      | Some decoded -> (
          match J.of_string decoded with
          | Ok json -> (
              match J.get "error" json with
              | Some error -> J.get_string "code" error
              | None -> None)
          | Error _ -> None))

(* One logical request: policy and destination gates run
   before any bytes leave; redirects are followed unless the
   factory rejects them, and credentials are stripped when a
   redirect crosses origin.  Returns the raw transport result
   so bootstrap can classify retryable failures. *)
let send_request client ~meth ~url ~headers ~body ~route =
  let rec follow redirects_left meth url headers body =
    match client.send { meth; url; headers; body; route } with
    | Error _ as failure -> failure
    | Ok resp ->
        let location = header_value resp.resp_headers "location" in
        if
          List.mem resp.status [ 301; 302; 303; 307; 308 ]
          && location <> None
          && client.factory.redirects = Follow_redirects
          && redirects_left > 0
        then
          let location = Option.get location in
          let headers =
            if origin_of location <> origin_of url then
              headers
              |> (fun h -> remove_header h "authorization")
              |> (fun h -> remove_header h "x-openai-agent-assertion")
              |> fun h -> remove_header h "cookie"
            else headers
          in
          let meth, body =
            if resp.status = 303 || ((resp.status = 301 || resp.status = 302) && meth = "POST")
            then ("GET", None)
            else (meth, body)
          in
          follow (redirects_left - 1) meth location headers body
        else Ok resp
  in
  follow 10 meth url headers body

let exec_detailed client ~meth ~url ?(initial = []) ?body ?(route = Default_route)
    () =
  match validate_destination client url with
  | Error message -> Error (Other_error message)
  | Ok () -> (
      match check_policy client url with
      | Error _ as denial -> denial
      | Ok () -> (
          match headers_with client initial with
          | Error message -> Error (Other_error message)
          | Ok headers -> (
              let headers =
                match body with
                | Some _ ->
                    if header_value headers "content-type" = None then
                      headers @ [ ("content-type", "application/json") ]
                    else headers
                | None -> headers
              in
              match send_request client ~meth ~url ~headers ~body ~route with
              | Error (Route_error kind) ->
                  Error (Other_error ("route error: " ^ kind))
              | Error Body_timeout -> Error (Other_error "request timed out")
              | Error (Transport_other message) -> Error (Other_error message)
              | Ok resp ->
                  if resp.status >= 200 && resp.status < 300 then Ok resp
                  else
                    Error
                      (Unexpected_status
                         {
                           meth;
                           url;
                           status = resp.status;
                           content_type = resp.content_type;
                           body = resp.body;
                           identity_error_code =
                             identity_error_code_of resp.resp_headers;
                         }))))

(* Bootstrap GET: only connect/timeout/request route errors
   or the elapsed budget retry once, through the system-proxy
   route resolved for this exact destination, with headers
   re-resolved (fresh proof) and preserved.  Any HTTP status
   response returns as-is; policy denial never retries. *)
let exec_bootstrap_get client url =
  let attempt route =
    match validate_destination client url with
    | Error message -> Error (`Gate (Other_error message))
    | Ok () -> (
        match check_policy client url with
        | Error denial -> Error (`Gate denial)
        | Ok () -> (
            match headers client with
            | Error message -> Error (`Gate (Other_error message))
            | Ok headers -> (
                match
                  send_request client ~meth:"GET" ~url ~headers ~body:None
                    ~route
                with
                | Ok resp -> Ok resp
                | Error transport -> Error (`Transport transport))))
  in
  let finish = function
    | Ok resp ->
        if resp.status >= 200 && resp.status < 300 then
          Ok (resp.body, resp.content_type)
        else
          Error
            (Unexpected_status
               {
                 meth = "GET";
                 url;
                 status = resp.status;
                 content_type = resp.content_type;
                 body = resp.body;
                 identity_error_code =
                   identity_error_code_of resp.resp_headers;
               })
    | Error (Route_error kind) -> Error (Other_error ("route error: " ^ kind))
    | Error Body_timeout -> Error (Other_error "request timed out")
    | Error (Transport_other message) -> Error (Other_error message)
  in
  match attempt Default_route with
  | Error (`Gate failure) -> Error failure
  | Ok resp -> finish (Ok resp)
  | Error (`Transport transport) ->
      let retryable =
        client.factory.system_proxy_fallback
        &&
        match transport with
        | Body_timeout -> true
        | Route_error kind ->
            kind = "connect" || kind = "timeout" || kind = "request"
        | Transport_other _ -> false
      in
      if not retryable then finish (Error transport)
      else
        let proxy = client.factory.resolve_system_proxy url in
        let route =
          match proxy with
          | Some proxy_url -> System_proxy_route proxy_url
          | None -> System_proxy_route ""
        in
        match attempt route with
        | Error (`Gate failure) -> Error failure
        | Ok resp -> finish (Ok resp)
        | Error (`Transport transport) -> finish (Error transport)

let get_accounts_check client =
  let url = B.accounts_check_url client.base_url client.style in
  match exec_bootstrap_get client url with
  | Error _ as failure -> failure
  | Ok (body, _) -> (
      match J.of_string body with
      | Ok (J.Obj _ as json) -> Ok json
      | _ -> Error (Other_error B.accounts_check_invalid_message))

let config_bundle_url client =
  B.config_bundle_url_for ~config_server_base_url:client.config_server_base_url
    ~base_url:client.base_url ~style:client.style

let get_config_bundle client =
  let url = config_bundle_url client in
  match exec_bootstrap_get client url with
  | Error _ as failure -> failure
  | Ok (body, content_type) -> (
      match J.of_string body with
      | Ok json -> Ok json
      | Error message ->
          Error
            (Other_error
               (B.decode_failure_message ~url ~error:message ~content_type
                  ~body)))

(* ---------- transcribe / statsig / delete ---------- *)

let boundary_counter = ref 0

let transcribe_audio client ~mime ~bytes =
  match B.transcribe_extension mime with
  | Error message -> Error message
  | Ok extension ->
      let url = client.base_url ^ "/transcribe" in
      (match validate_destination client url with
       | Error message -> Error message
       | Ok () -> (
           match check_policy client url with
           | Error (Policy _) -> Error "network policy denied"
           | Error _ -> Error "transcription failed"
           | Ok () -> (
               match headers client with
               | Error message -> Error message
               | Ok headers ->
                   incr boundary_counter;
                   let boundary =
                     Printf.sprintf "----codex-boundary-%d" !boundary_counter
                   in
                   let body =
                     B.transcribe_multipart_body ~boundary ~extension ~mime
                       ~bytes
                   in
                   let headers =
                     set_header headers "content-type"
                       ("multipart/form-data; boundary=" ^ boundary)
                   in
                   match
                     send_request client ~meth:"POST" ~url ~headers
                       ~body:(Some body) ~route:Default_route
                   with
                   | Error _ -> Error B.transcribe_failure_message
                   | Ok resp ->
                       if resp.status < 200 || resp.status >= 300 then
                         Error B.transcribe_failure_message
                       else if
                         String.length resp.body
                         > B.transcribe_max_response_bytes
                       then Error "response body too large"
                       else
                         match J.of_string resp.body with
                         | Ok json -> (
                             match J.get_string "text" json with
                             | Some text -> Ok text
                             | None -> Error "missing text field")
                         | Error message -> Error message)))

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

let statsig_bootstrap client context =
  let url = client.base_url ^ B.statsig_bootstrap_path client.style in
  let body =
    J.to_string
      (J.obj
         [
           ("target_app", J.str context.target_app);
           ("stable_id", J.str context.stable_id);
           ("app_version", J.str context.app_version);
           ( "locale",
             match context.locale with
             | Some locale -> J.str locale
             | None -> J.null );
           ("system_name", J.str context.system_name);
           ("system_version", J.str context.system_version);
           ("window_type", J.str context.window_type);
           ("brand_name", J.str context.brand_name);
         ])
  in
  match exec_detailed client ~meth:"POST" ~url ~body () with
  | Error (Unexpected_status { status; _ }) ->
      Error (B.http_status_display status)
  | Error (Policy _) -> Error "network policy denied"
  | Error (Other_error message) -> Error message
  | Ok resp -> (
      match J.of_string resp.body with
      | Ok json -> (
          match J.get_string "statsigPayload" json with
          | Some payload -> Ok payload
          | None ->
              Error
                ("Could not read the Statsig bootstrap response: "
                ^ B.http_status_display resp.status))
      | Error _ ->
          Error
            ("Could not read the Statsig bootstrap response: "
            ^ B.http_status_display resp.status))

type delete_error =
  | Delete_auth
  | Delete_timeout
  | Delete_transport
  | Delete_unexpected_status of int

(* Only an explicit 204 acknowledges the delete; every other
   status, including other 2xx and redirects, is unexpected. *)
let record_local_thread_delete_requests client ~thread_ids ~user_id ~account_id =
  let url = client.base_url ^ "/codex/analytics-events/events" in
  match validate_destination client url with
  | Error _ -> Error Delete_auth
  | Ok () -> (
      match headers client with
      | Error _ -> Error Delete_auth
      | Ok headers -> (
          match check_policy client url with
          | Error _ -> Error Delete_transport
          | Ok () ->
              let body =
                J.to_string (B.delete_events_body ~thread_ids ~user_id ~account_id)
              in
              let headers =
                set_header headers "content-type" "application/json"
              in
              match
                send_request client ~meth:"POST" ~url ~headers
                  ~body:(Some body) ~route:Default_route
              with
              | Error Body_timeout -> Error Delete_timeout
              | Error (Route_error "timeout") -> Error Delete_timeout
              | Error _ -> Error Delete_transport
              | Ok resp ->
                  if resp.status = 204 then Ok ()
                  else Error (Delete_unexpected_status resp.status)))

(* ---------- runtime client construction ---------- *)

let runtime_client ~base_url ~factory ~send ~manager ~mode ~credential_source
    ~initial_credential ~selector_headers =
  let* () = validate_selector_headers selector_headers in
  let organization_id =
    header_value selector_headers R.openai_organization_header
  in
  let project_id = header_value selector_headers R.openai_project_header in
  let* _registration =
    registration_for manager ~organization_id ~project_id
  in
  let client = make_client ~base_url ~factory ~send () in
  Ok
    {
      client with
      auth =
        Runtime_auth
          {
            manager;
            mode;
            credential_source;
            bound_session_id = initial_credential.session_id;
            bound_account_id = initial_credential.account_id;
          };
    }

(* Selected runtime: the caller already chose runtime auth
   for this destination, so registration happens even for a
   same-origin custom base. *)
let from_auth_with_selected_runtime ~base_url ~factory ~send ~manager ~mode
    ~credential_source ~initial_credential ~selector_headers =
  runtime_client ~base_url ~factory ~send ~manager ~mode ~credential_source
    ~initial_credential ~selector_headers

(* Gated runtime: unsupported OpenAI destinations reject
   before any registration; a custom backend keeps its own
   credential and never registers. *)
let from_auth_with_runtime ~base_url ~factory ~send ~runtime ~credential_source
    ~initial_credential ~selector_headers ~registration_url =
  match runtime with
  | None ->
      let client = make_client ~base_url ~factory ~send () in
      with_bearer_token client initial_credential.token
  | Some (manager, mode) -> (
      match
        R.runtime_auth_for_url ~has_runtime:true ~registration_url base_url
      with
      | Error message -> Error message
      | Ok false ->
          let client = make_client ~base_url ~factory ~send () in
          with_bearer_token client initial_credential.token
      | Ok true ->
          runtime_client ~base_url ~factory ~send ~manager ~mode
            ~credential_source ~initial_credential ~selector_headers)

let from_auth_with_runtime_without_redirects ~base_url ~factory ~send ~runtime
    ~credential_source ~initial_credential ~selector_headers ~registration_url =
  from_auth_with_runtime ~base_url ~factory:(without_redirects factory) ~send
    ~runtime ~credential_source ~initial_credential ~selector_headers
    ~registration_url

(* ---------- endpoints used by the runtime tests ---------- *)

let query_api_key_turn_costs_at client ~url ~turn_ids ~provider_headers =
  let body =
    J.to_string (J.obj [ ("turn_ids", J.arr (List.map J.str turn_ids)) ])
  in
  match
    exec_detailed client ~meth:"POST" ~url ~initial:provider_headers ~body ()
  with
  | Error _ as failure -> failure
  | Ok resp -> (
      match J.of_string resp.body with
      | Ok json -> (
          match J.get "turns" json with
          | Some (J.Arr turns) -> Ok (List.length turns)
          | _ -> Error (Other_error "Invalid API key turn costs response."))
      | Error _ -> Error (Other_error "Invalid API key turn costs response."))

let get_rate_limits client =
  let url = B.usage_url client.base_url client.style in
  match exec_detailed client ~meth:"GET" ~url () with
  | Error _ as failure -> failure
  | Ok resp -> (
      match J.of_string resp.body with
      | Error message -> Error (Other_error message)
      | Ok json -> (
          match C.rate_limit_snapshots_from_payload json with
          | Ok snapshots -> Ok snapshots
          | Error error -> Error (Other_error error)))

(* ---------- chatgpt helper requests ---------- *)

(* Helpers use the captured credential snapshot, never a
   reload: runtime helpers register once and sign each
   request; the account header rides along. *)
let chatgpt_helper_client ~base_url ~factory ~send ~manager ~mode
    ~credential =
  let* client =
    runtime_client ~base_url ~factory ~send ~manager ~mode
      ~credential_source:(fun () -> credential)
      ~initial_credential:credential ~selector_headers:[]
  in
  Ok (with_chatgpt_account_id client (Option.value credential.account_id ~default:""))

let chatgpt_helper_request client ~meth ~path ~body =
  let url =
    Codex_retry.trim_end_slashes client.base_url ^ "/"
    ^ (let p = ref path in
       while !p <> "" && (!p).[0] = '/' do
         p := String.sub !p 1 (String.length !p - 1)
       done;
       !p)
  in
  match exec_detailed client ~meth ~url ?body () with
  | Error (Unexpected_status { status; body; _ }) ->
      Error (Printf.sprintf "Request failed with status %d: %s" status body)
  | Error (Policy _) -> Error "network policy denied"
  | Error (Other_error message) -> Error message
  | Ok resp -> (
      match J.of_string resp.body with
      | Ok json -> Ok json
      | Error _ -> Error "Failed to parse JSON response")

(* Connector directory/metadata entries gate runtime auth by
   destination first: unsupported OpenAI destinations reject
   before any request; a custom destination keeps the bearer
   credential and carries no assertion. *)
let connector_runtime_gate ~base_url ~registration_url ~has_runtime =
  R.runtime_auth_for_url ~has_runtime ~registration_url base_url
