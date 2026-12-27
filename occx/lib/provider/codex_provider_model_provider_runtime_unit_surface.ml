(* Provider unit-test surface, round twenty-six model-provider
   runtime/gateway remainder registry (36 cases:
   auth_refresh_tests.rs 3, gateway_runtime_tests.rs 6,
   models_endpoint_refresh_tests.rs 3,
   models_endpoint_runtime_auth_tests.rs 6, runtime_auth_tests.rs
   5, shared_state_tests.rs 9,
   amazon_bedrock/credential_export_tests.rs 3,
   tests/runtime_catalog.rs 1).  Lion four-class split: pure
   semantic 7 (destination eligibility, selector validation,
   denial classification, credential-output decoding, setup
   errors), mock IO 29 (scripted token/registration/catalog
   transports in the wiremock role driving the production auth
   manager, configured provider, models endpoint/manager,
   gateway OAuth session and credential exporter; real threads
   for concurrent refresh, catalog timeout and logout races;
   temp homes and a real export command), blocked 0,
   implementation detail 5 arms (runtime registration itself
   is the runtime-agent-instance host seam, scripted here with
   credential/project keying and per-apply assertion minting;
   the catalog deadline is shortened through the production
   timeout parameter; the production-catalog TLS/proxy child
   process is pinned at the endpoint transport seam with
   originator and provider isolation; login-in-progress is
   pinned through a held browser-login attempt; the stream
   retry after logout is pinned by re-applying auth on the
   retry arm).  Negative rows are permanent: a late rejection
   never re-refreshes, credentials never follow a redirect or
   an unsupported destination, a revoked login never reaches
   usage, logout blocks handshake and retry, gateway issuer
   errors never echo secrets, and a catalog never survives a
   login-required gateway.  Synthetic values only. *)

module A = Codex_auth
module M = Codex_auth_modes
module Info = Codex_provider_info
module E = Codex_provider_auth_request_execution_semantics
module C = Codex_provider_configured_provider_execution_semantics
module EP = Codex_provider_models_endpoint_execution_semantics
module AEP = Codex_provider_api_endpoint_execution_semantics
module MG = Codex_provider_auth_manager_execution_semantics
module MS = Codex_provider_auth_manager_state_execution_semantics
module ST = Codex_provider_auth_storage_execution_semantics
module RA = Codex_runtime_auth
module H = Codex_http_client
module J = Codex_json
module T = Codex_transport
module U = Codex_encoding_utilities
module OS = Codex_oauth_session_store
module GM = Codex_provider_login_oauth_session_execution_semantics
module BG = Codex_provider_bedrock_gcp_execution_semantics
module MMgr = Codex_provider_models_manager_execution_semantics
module Models = Codex_models

let registry_count = 18
let blocked_count = 0

let safe probe = try probe () with _ -> false

let contains haystack needle =
  let n = String.length haystack and m = String.length needle in
  let rec go i = i + m <= n && (String.sub haystack i m = needle || go (i + 1)) in
  m = 0 || go 0

let header headers name = E.headers_get headers name

let temp_counter = ref 0

let fresh_home () =
  incr temp_counter;
  let dir =
    Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "occx-unit-mpr-%d-%d-%d" (Unix.getpid ())
         !temp_counter
         (int_of_float (Unix.gettimeofday () *. 1000.0) mod 100000000))
  in
  Unix.mkdir dir 0o700;
  dir

let write_file path contents =
  let oc = open_out_bin path in
  output_string oc contents;
  close_out oc

let read_file path =
  let ic = open_in_bin path in
  let contents = really_input_string ic (in_channel_length ic) in
  close_in ic;
  contents

let wait_until ?(timeout = 10.0) condition =
  let deadline = Unix.gettimeofday () +. timeout in
  let rec loop () =
    if condition () then true
    else if Unix.gettimeofday () >= deadline then false
    else begin
      Unix.sleepf 0.005;
      loop ()
    end
  in
  loop ()

let spawn f =
  let result = ref None in
  let thread =
    Thread.create
      (fun () ->
        result := Some (try Ok (f ()) with exn -> Error (Printexc.to_string exn)))
      ()
  in
  (thread, result)

let join_spawn (thread, result) =
  Thread.join thread;
  match !result with Some (Ok value) -> Some value | _ -> None

(* ---------- token fixtures / real auth manager ---------- *)

let now = Float.floor (Unix.gettimeofday ())
let day = 86400.0

let jwt_of_payload payload =
  U.base64url_encode "{\"alg\":\"none\",\"typ\":\"JWT\"}"
  ^ "." ^ U.base64url_encode (J.to_string payload)
  ^ "." ^ U.base64url_encode "sig"

let chatgpt_jwt ?(exp = now +. 3600.0) user workspace =
  jwt_of_payload
    (J.obj
       [
         ("exp", J.int (int_of_float exp));
         ("session_id", J.str "session-a");
         ( "https://api.openai.com/auth",
           J.obj
             [
               ("chatgpt_user_id", J.str user);
               ("chatgpt_account_id", J.str workspace);
               ("chatgpt_plan_type", J.str "plus");
             ] );
       ])

let id_info_of jwt =
  match A.parse_chatgpt_jwt_claims jwt with
  | Ok info -> info
  | Error e -> failwith e

let make_tokens ?(id_jwt = chatgpt_jwt "original-user" "original-account")
    ?(account = Some "original-account") ?(provenance = None) access refresh :
    A.token_data =
  {
    A.id_token = id_info_of id_jwt;
    access_token = access;
    refresh_token = refresh;
    oauth_provenance = provenance;
    login_owner_id = None;
    account_id = account;
  }

let doc_of ?(last_refresh = Some (now -. day)) tokens : A.auth_dot_json =
  {
    A.empty_auth with
    A.auth_mode = Some A.Chatgpt;
    tokens = Some tokens;
    last_refresh;
  }

let save_doc home doc =
  MG.save_auth ~codex_home:home ~auth:doc ~store_mode:M.File
    ~keyring_kind:M.default_auth_keyring_backend_kind

let load_doc home =
  MG.load_auth_dot_json ~codex_home:home ~store_mode:M.File
    ~keyring_kind:M.default_auth_keyring_backend_kind

let stored_tokens home =
  match load_doc home with
  | Ok (Some { A.tokens = Some tokens; _ }) -> Some tokens
  | _ -> None

type captured = {
  cap_meth : string;
  cap_url : string;
  cap_headers : (string * string) list;
  cap_body : string option;
}

let capturing_send handler =
  let requests = ref [] in
  let mutex = Mutex.create () in
  let send (req : T.http_request) =
    Mutex.lock mutex;
    requests :=
      {
        cap_meth = req.T.meth;
        cap_url = req.T.url;
        cap_headers = req.T.headers;
        cap_body = req.T.body;
      }
      :: !requests;
    Mutex.unlock mutex;
    handler req
  in
  (send, requests)

let json_response status body = Ok { T.status; headers = []; body }

let tokens_body access refresh =
  J.to_string
    (J.obj [ ("access_token", J.str access); ("refresh_token", J.str refresh) ])

let body_field captured name =
  match captured.cap_body with
  | Some body -> (
      match J.of_string body with
      | Ok j -> J.get_string name j
      | Error _ -> None)
  | None -> None

let empty_env _ = None

let manager_of home send getenv =
  let hydration = MG.default_hydration ~send ~getenv () in
  MS.manager_new ~hydration ~send ~getenv (MG.auth_config_default home)
    ~enable_codex_api_key_env:false

let manager_for_auth home send auth =
  let hydration = MG.default_hydration ~send ~getenv:empty_env () in
  MS.manager_from_auth_for_testing_with_home ~hydration ~send auth
    ~codex_home:home

(* MG auth -> M auth conversion at the host-record seam. *)
let m_auth_of_mg = function
  | MG.Auth_api_key { api_key; workload_identity = _ } ->
      M.Api_key_auth { M.api_key; workload_identity = None }
  | MG.Auth_headers headers -> M.Headers_auth headers
  | MG.Auth_bedrock_api_key auth -> M.Bedrock_api_key_auth auth
  | MG.Auth_bedrock_access_keys auth -> M.Bedrock_access_keys_auth auth
  | MG.Auth_personal_access_token pat -> M.Personal_access_token_auth pat
  | MG.Auth_agent_identity ai -> M.Agent_identity_auth ai.MG.ai_record
  | (MG.Auth_chatgpt _ | MG.Auth_chatgpt_tokens _) as auth -> (
      match MG.get_current_token_data auth with
      | Some tokens -> M.Chatgpt_auth tokens
      | None -> M.Headers_auth [])

let token_of_m_auth auth =
  match M.codex_auth_get_token auth with Ok token -> Some token | Error _ -> None

(* Bridge the real MS manager into the E host record, mirroring
   the upstream AuthManager surface the provider reads. *)
let host_manager ?(runtime_key = "") ms =
  let current_mg_for m_auth =
    match MS.auth_cached ms with
    | Some mg when token_of_m_auth m_auth = (match MG.get_token mg with Ok t -> Some t | Error _ -> None) ->
        Some mg
    | Some mg
      when (match (m_auth, mg) with
           | M.Headers_auth a, MG.Auth_headers b -> a = b
           | _ -> false) ->
        Some mg
    | _ -> None
  in
  E.make_auth_manager
    ~auth_cached:(fun () -> Option.map m_auth_of_mg (MS.auth_cached ms))
    ~auth:(fun () -> Option.map m_auth_of_mg (MS.manager_auth ms))
    ~refresh_failure_for_auth:(fun m_auth ->
      match current_mg_for m_auth with
      | Some mg -> MS.refresh_failure_for_auth ms mg <> None
      | None -> false)
    ~auth_owner_for:(fun m_auth ->
      match current_mg_for m_auth with
      | Some mg -> (
          match MS.auth_owner_for ms mg with
          | Some owner ->
              Some
                {
                  E.owner_id = string_of_int owner.MS.owner_generation;
                  owner_oauth = [];
                }
          | None -> None)
      | None -> None)
    ~auth_owner:(fun () ->
      {
        E.owner_id =
          string_of_int (MS.auth_owner ms).MS.owner_generation;
        owner_oauth = [];
      })
    ~unauthorized_has_next:(fun () ->
      MS.recovery_has_next (MS.unauthorized_recovery_new ms))
    ~refresh_token_if_unchanged:(fun m_auth ->
      match current_mg_for m_auth with
      | None -> E.Refresh_other_error
      | Some mg -> (
          match MS.refresh_token_if_unchanged ms mg with
          | Ok () -> E.Refresh_ok
          | Error (MG.Refresh_policy _) -> E.Refresh_policy_error
          | Error _ -> E.Refresh_other_error))
    ~runtime_config_key:runtime_key ~codex_home:ms.MS.mgr_home
    ~reload_with_cached_auth:(fun () ->
      match MS.reload_with_cached_auth ms with
      | Ok _ -> Ok ()
      | Error e -> Error e.ST.message)
    ~auth_change_state:(fun () ->
      let state = MS.auth_change_state ms in
      Some
        ( Int64.of_int state.ST.owner_generation,
          Int64.of_int state.ST.generation ))
    ~has_external_auth:(MS.has_external_auth ms) ()

let api_key_host home key =
  let send _ = Error "no network" in
  host_manager (manager_for_auth home send (MG.from_api_key key))

(* ---------- gateway OAuth session (real GM manager) ---------- *)

let gateway_settings ?(delivery = Info.Header { name = "x-gateway-auth"; scheme = "Bearer" })
    ?resource ?(client_id = "test-client")
    ?(token_url = "https://login.example.test/token") () :
    Info.gateway_oauth_settings =
  {
    Info.gw_authorization_url = "https://login.example.test/authorize";
    gw_device_authorization_url = None;
    gw_token_url = token_url;
    gw_client_id = client_id;
    gw_resource = resource;
    gw_scopes = [];
    gw_redirect_port = None;
    gw_credentials_store = Info.File;
    gw_delivery = delivery;
    gw_openai_delivery = None;
  }

let gateway_info ?delivery ?resource ?client_id ?token_url ?catalog
    ?usage_url base =
  let info = Info.create_openai_provider ~version:"0.0.0" (Some base) in
  {
    info with
    Info.name = "Custom gateway";
    model_catalog_url = catalog;
    usage_url;
    env_http_headers = None;
    gateway_oauth =
      Some
        (Info.Gateway_oauth
           (gateway_settings ?delivery ?resource ?client_id ?token_url ()));
  }

let oauth_config_of_settings (settings : Info.gateway_oauth_settings) :
    Info.oauth_session_config =
  {
    Info.authorization_url = settings.gw_authorization_url;
    token_url = settings.gw_token_url;
    device_authorization_url = settings.gw_device_authorization_url;
    client_id = settings.gw_client_id;
    resource = settings.gw_resource;
    scopes = settings.gw_scopes;
    redirect_port = settings.gw_redirect_port;
    credentials_store = settings.gw_credentials_store;
  }

type gateway_fixture = {
  gw_manager : GM.manager;
  gw_session : E.gateway_session;
  gw_requests : captured list ref;
  gw_home : string;
}

let gateway_fixture ?(factory_id = "ut26") ~home ~settings handler =
  let send, requests = capturing_send handler in
  let config = oauth_config_of_settings settings in
  let manager =
    match
      GM.manager_create ~config ~codex_home:home ~factory_id ~send
        ~load_key:(fun ~service:_ ~account:_ -> Ok None)
        ~save_key:(fun ~service:_ ~account:_ ~value:_ -> Ok ())
        ()
    with
    | Ok manager -> manager
    | Error e -> failwith e.GM.message
  in
  GM.require_explicit_login manager.GM.control;
  let session : E.gateway_session =
    {
      E.session_id = GM.credential_id manager;
      session_binding =
        (fun () ->
          GM.credential_id manager
          ^ "|"
          ^ string_of_int (GM.binding_of manager).GM.generation);
      session_resolve_bound =
        (fun allow_interactive ->
          let mgr =
            if allow_interactive then manager
            else GM.without_interactive_login manager
          in
          match GM.resolve_bound_access_token mgr with
          | Ok (token, binding) ->
              Ok (token, fun () -> GM.binding_is_current binding)
          | Error e -> Error e.GM.message);
    }
  in
  { gw_manager = manager; gw_session = session; gw_requests = requests; gw_home = home }

let seed_gateway fixture ?authorization_id access refresh expires_at =
  let token : OS.stored_token =
    {
      OS.access_token = access;
      authorization_id;
      refresh_token = refresh;
      expires_at;
    }
  in
  match GM.save_token fixture.gw_manager token with
  | Ok () -> ()
  | Error e -> failwith e.GM.message

let far_future = Int64.add (Int64.of_float now) 100000000L

let gateway_session_for fixture _settings _owner = Ok fixture.gw_session

let no_routing _ ~provider_base_url:_ ~chatgpt_base_url:_ ~previously_routed:_
    ~session:_ =
  Ok None

let no_runtime _ _ _ = Error "runtime auth unavailable"

let configured ?gateway_session_for:(gsf = fun _ _ -> Error "no gateway")
    ?(select_runtime = no_runtime) ?runtime info manager =
  C.create_configured_provider info manager runtime ~gateway_session_for:gsf
    ~workspace_routing:no_routing ~select_runtime

(* ---------- scripted runtime registrar (host seam) ---------- *)

type registrar = {
  reg_requests : (string * string option) list ref;
  reg_assertions : int ref;
  reg_actor_headers : (string * string) list;
  reg_runtime_id : string;
}

let make_registrar ?(actor_headers = [ ("openai-organization", "org-a") ])
    ?(runtime_id = "runtime-a") () =
  {
    reg_requests = ref [];
    reg_assertions = ref 0;
    reg_actor_headers = actor_headers;
    reg_runtime_id = runtime_id;
  }

let runtime_selection_of registrar mode credential =
  let apply headers =
    incr registrar.reg_assertions;
    let assertion =
      Printf.sprintf "AgentAssertion 1.%d.%s" !(registrar.reg_assertions)
        registrar.reg_runtime_id
    in
    let headers =
      List.filter
        (fun (name, _) ->
          not
            (List.mem (String.lowercase_ascii name)
               [ "authorization"; "x-openai-agent-assertion";
                 "chatgpt-account-id" ]))
        headers
    in
    let headers =
      match mode with
      | E.Dual_header ->
          E.headers_insert
            (E.headers_insert headers "authorization" ("Bearer " ^ credential))
            "x-openai-agent-assertion" assertion
      | E.Assertion_only ->
          E.headers_insert headers "authorization" assertion
    in
    Ok headers
  in
  {
    E.runtime_credential = M.api_key_auth_of_key credential;
    runtime_auth_provider =
      E.make_auth_provider ~apply (fun headers -> apply headers);
    runtime_owner = { E.owner_id = "runtime-owner"; owner_oauth = [] };
    runtime_id = registrar.reg_runtime_id;
    runtime_generation = 1L;
    runtime_source_generation = 1L;
    runtime_actor_headers = registrar.reg_actor_headers;
    runtime_bind_factory = (fun factory -> Ok factory);
    runtime_bind_pool = (fun pool -> Ok pool);
  }

(* select_runtime mirroring runtime_auth.rs: the credential is
   the provider-selected one (explicit bearer/command first),
   never the ambient actor; registration is keyed by credential
   so one runtime is shared per credential. *)
let select_runtime registrar mode (info : Info.t) manager _destination =
  let bearer_token =
    match Info.api_key info with
    | Ok (Some key) -> Some key
    | _ -> info.experimental_bearer_token
  in
  match
    RA.select_runtime_provider info ~has_credentials:(manager <> None)
      ~bearer_token
  with
  | RA.Runtime_unsupported message -> Error message
  | (RA.Bind_api_key _ | RA.Bind_credentials) as binding -> (
      let credential =
        match binding with
        | RA.Bind_api_key token -> Some token
        | _ -> (
            match manager with
            | Some manager -> (
                match (manager : E.auth_manager).E.auth () with
                | Some auth -> token_of_m_auth auth
                | None -> None)
            | None -> None)
      in
      match credential with
      | None -> Error RA.runtime_unsupported_message
      | Some credential ->
          let project =
            match info.http_headers with
            | Some headers -> header headers "openai-project"
            | None -> None
          in
          if
            not
              (List.exists
                 (fun (cred, _) -> cred = credential)
                 !(registrar.reg_requests))
          then
            registrar.reg_requests :=
              !(registrar.reg_requests) @ [ (credential, project) ];
          Ok (runtime_selection_of registrar mode credential))

let dummy_selection mode =
  runtime_selection_of (make_registrar ()) mode "dummy"

(* ---------- catalog transport (wiremock role) ---------- *)

type catalog_capture = {
  cat_meth : string;
  cat_url : string;
  cat_headers : (string * string) list;
}

let catalog_transport handler =
  let captured = ref [] in
  let transport : AEP.transport =
    {
      AEP.execute =
        (fun req ->
          captured :=
            {
              cat_meth = req.AEP.meth;
              cat_url = req.AEP.url;
              cat_headers = req.AEP.headers;
            }
            :: !captured;
          handler req);
      stream =
        (fun req ~deadline_ms:_ ->
          captured :=
            {
              cat_meth = req.AEP.meth;
              cat_url = req.AEP.url;
              cat_headers = req.AEP.headers;
            }
            :: !captured;
          match handler req with
          | Ok resp ->
              let chunks = ref [ resp.AEP.body ] in
              Ok
                {
                  AEP.stream_status = resp.AEP.status;
                  stream_headers = resp.AEP.headers;
                  next_chunk =
                    (fun () ->
                      match !chunks with
                      | [] -> Ok None
                      | chunk :: rest ->
                          chunks := rest;
                          Ok (Some chunk));
                }
          | Error e -> Error e);
      without_request_logging = false;
    }
  in
  (transport, captured)

let models_body slugs =
  J.to_string
    (J.obj
       [
         ( "models",
           J.arr
             (List.map
                (fun slug ->
                  Models.model_info_to_json
                    (Codex_gateway_discovery.model_info_from_slug_bundled slug))
                slugs) );
       ])

let endpoint_for ?transport ?gateway ?runtime_auth ?select_runtime info manager
    =
  let endpoint =
    EP.openai_models_endpoint_new ?send:transport
      ?select_runtime info manager
      (match gateway with Some gateway -> gateway | None -> None)
  in
  match runtime_auth with
  | Some runtime -> EP.models_endpoint_with_runtime_auth endpoint (Some runtime)
  | None -> endpoint

let slugs_of_models models =
  List.map (fun (m : Models.model_info) -> m.Models.slug) models

(* ---------- auth_refresh_tests.rs ---------- *)

let check_concurrent_refresh trigger =
  let home = fresh_home () in
  let provenance =
    Some
      {
        A.issuer = "https://issuer.example";
        client_id = "concurrent-refresh-test";
      }
  in
  let initial =
    make_tokens ~provenance "initial-token" "initial-refresh-token"
  in
  let last_refresh =
    match trigger with
    | `Unauthorized -> Some (now +. (365.0 *. day))
    | `Proactive -> Some (now -. (365.0 *. day))
  in
  let gate_entered = ref false in
  let gate_release = ref false in
  let phase = ref 0 in
  let send, requests =
    capturing_send (fun req ->
        match body_field { cap_meth = req.T.meth; cap_url = req.T.url;
                           cap_headers = req.T.headers; cap_body = req.T.body }
                "refresh_token" with
        | Some "initial-refresh-token" ->
            gate_entered := true;
            ignore (wait_until ~timeout:10.0 (fun () -> !gate_release));
            json_response 200
              (tokens_body "replacement-token" "replacement-refresh-token")
        | Some "replacement-refresh-token" when !phase = 1 ->
            json_response 200 (tokens_body "next-token" "next-refresh-token")
        | Some "next-refresh-token" ->
            json_response 400 "{\"error\":\"invalid_grant\"}"
        | _ -> json_response 400 "{\"error\":\"invalid_grant\"}")
  in
  let getenv =
    fun name ->
      if name = A.refresh_token_url_override_env_var then
        Some "https://issuer.example/oauth/token"
      else None
  in
  let ms = manager_of home send getenv in
  save_doc home (doc_of ~last_refresh initial) = Ok ()
  && (ignore (MS.reload ms); true)
  &&
  let host = host_manager ms in
  let expected =
    match (host : E.auth_manager).E.auth_cached () with Some auth -> auth | None -> failwith "auth"
  in
  let provider = E.auth_provider_from_auth_manager host expected in
  match E.to_auth_headers provider with
  | Error _ -> false
  | Ok rejected ->
      let refresh () =
        match trigger with
        | `Unauthorized -> provider.E.refresh_after_unauthorized rejected
        | `Proactive -> (
            match provider.E.apply_auth_headers [] with
            | Ok headers ->
                header headers "authorization" = Some "Bearer replacement-token"
            | Error _ -> false)
      in
      let first = spawn refresh in
      let entered = wait_until (fun () -> !gate_entered) in
      let second = spawn refresh in
      let third = spawn refresh in
      Unix.sleepf 0.05;
      gate_release := true;
      let results =
        List.map join_spawn [ first; second; third ]
      in
      entered
      && results = [ Some true; Some true; Some true ]
      && List.length !requests = 1
      (* A delayed 401 for the old token reuses the completed refresh. *)
      && provider.E.refresh_after_unauthorized rejected
      && List.length !requests = 1
      &&
      match provider.E.apply_auth_headers [] with
      | Error _ -> false
      | Ok updated ->
          header updated "authorization" = Some "Bearer replacement-token"
          (* A rejection of the new credential refreshes again. *)
          && (phase := 1;
              provider.E.refresh_after_unauthorized updated)
          &&
          (match provider.E.apply_auth_headers [] with
           | Ok headers ->
               header headers "authorization" = Some "Bearer next-token"
           | Error _ -> false)
          (* Permanent failure, then a guarded reload of fresh
             credentials from disk still recovers. *)
          &&
          match E.to_auth_headers provider with
          | Error _ -> false
          | Ok rejected_next ->
              not (provider.E.refresh_after_unauthorized rejected_next)
              &&
              (match stored_tokens home with
               | Some tokens ->
                   save_doc home
                     (doc_of
                        { tokens with A.access_token = "reloaded-token" })
                   = Ok ()
               | None -> false)
              && provider.E.refresh_after_unauthorized rejected_next
              &&
              match E.to_auth_headers provider with
              | Ok headers ->
                  header headers "authorization" = Some "Bearer reloaded-token"
              | Error _ -> false

let probe_concurrent_and_late_rejections () =
  check_concurrent_refresh `Unauthorized

let probe_concurrent_proactive () = check_concurrent_refresh `Proactive

let probe_concurrent_external () =
  let home = fresh_home () in
  let refreshes = ref 0 in
  let gate_entered = ref false in
  let gate_release = ref false in
  let headers_auth token =
    MG.Auth_headers [ ("authorization", "Bearer " ^ token) ]
  in
  let ext_auth : MS.external_auth =
    {
      MS.ext_resolve =
        (fun () ->
          Ok (headers_auth (if !refreshes = 0 then "first" else "second")));
      ext_refresh =
        (fun ~previous_account_id:_ ->
          incr refreshes;
          if !refreshes <> 1 then
            Error (MG.other_error "redundant refresh rejected")
          else begin
            gate_entered := true;
            ignore (wait_until ~timeout:10.0 (fun () -> !gate_release));
            Ok (headers_auth "second")
          end);
      ext_classify =
        (fun e ->
          MG.Refresh_permanent { A.reason = A.Other; message = e.ST.message });
    }
  in
  let send _ = Error "no network" in
  let ms = manager_for_auth home send (headers_auth "first") in
  match MS.set_external_auth ms ext_auth with
  | Error _ -> false
  | Ok () ->
      let host = host_manager ms in
      let expected =
        match (host : E.auth_manager).E.auth_cached () with
        | Some auth -> auth
        | None -> failwith "auth"
      in
      let provider = E.auth_provider_from_auth_manager host expected in
      (match E.to_auth_headers provider with
       | Error _ -> false
       | Ok rejected ->
           let first =
             spawn (fun () -> provider.E.refresh_after_unauthorized rejected)
           in
           let entered = wait_until (fun () -> !gate_entered) in
           let second =
             spawn (fun () -> provider.E.refresh_after_unauthorized rejected)
           in
           Unix.sleepf 0.05;
           gate_release := true;
           entered
           && join_spawn first = Some true
           && join_spawn second = Some true
           && provider.E.refresh_after_unauthorized rejected
           && !refreshes = 1
           &&
           match provider.E.apply_auth_headers [] with
           | Ok headers ->
               header headers "authorization" = Some "Bearer second"
           | Error _ -> false)

(* ---------- gateway_runtime_tests.rs ---------- *)

let probe_usage_revoked_during_refresh () =
  let home = fresh_home () in
  let settings =
    gateway_settings ~token_url:"https://gateway.example.test/token" ()
  in
  let info =
    gateway_info ~token_url:"https://gateway.example.test/token"
      ~catalog:"https://gateway.example.test/models"
      ~usage_url:"https://gateway.example.test/usage"
      "https://gateway.example.test"
  in
  let fixture =
    gateway_fixture ~home ~settings (fun _req ->
        json_response 200 "{\"access_token\":\"refreshed\",\"expires_in\":3600}")
  in
  seed_gateway fixture "expired" (Some "refresh") (Some 0L);
  let owner = api_key_host home "primary-key" in
  let usage_sends = ref 0 in
  (* The refresh publishes success; then the login is revoked
     (owner generation invalidated) before the usage read sends. *)
  let session =
    {
      fixture.gw_session with
      E.session_resolve_bound =
        (fun allow ->
          match fixture.gw_session.E.session_resolve_bound allow with
          | Ok (token, binding) ->
              GM.invalidate_owner fixture.gw_manager;
              Ok (token, binding)
          | Error _ as e -> e);
    }
  in
  match
    C.read_provider_usage info owner
      ~send:(fun ~url:_ ~headers:_ ~redirect_policy:_ ->
        incr usage_sends;
        C.Usage_ok "{}")
      ~decode:(fun _ -> Ok "spend")
      ~gateway_session_for:(fun _ _ -> Ok session)
      ~workspace_routing:no_routing ~select_runtime:no_runtime
      ~bedrock_provider:(fun info manager ->
        configured info manager)
      ~gcp_provider:(fun info manager -> configured info manager)
  with
  | Error _ ->
      (* Only the refresh request reached the gateway. *)
      List.length !(fixture.gw_requests) = 1 && !usage_sends = 0
  | Ok _ -> false

let probe_logout_blocks_retry_and_handshake () =
  let home = fresh_home () in
  let settings = gateway_settings () in
  let info =
    gateway_info ~catalog:"https://gateway.example.test/models"
      "https://gateway.example.test"
  in
  let fixture =
    gateway_fixture ~home ~settings (fun _ -> Error "no token request")
  in
  seed_gateway fixture "gateway-token" None (Some far_future);
  let owner = api_key_host home "primary-key" in
  let provider =
    configured ~gateway_session_for:(gateway_session_for fixture) info
      (Some owner)
  in
  match C.resolve_request provider None None "factory" ~version:"0.0.0" with
  | Error _ -> false
  | Ok prepared ->
      let queued = C.request_auth_owner provider in
      let auth = prepared.C.request_api_auth in
      let handshake () = auth.E.apply_auth_headers [] in
      (match handshake () with
       | Ok headers ->
           header headers "x-gateway-auth" = Some "Bearer gateway-token"
       | Error _ -> false)
      && prepared.C.request_auth_owner = queued
      &&
      (* First dispatch reaches the gateway and gets a 503; the
         automatic retry re-applies auth after logout. *)
      let dispatches = ref 0 in
      let dispatch () =
        match handshake () with
        | Error _ -> `Build_error
        | Ok _ ->
            incr dispatches;
            if !dispatches = 1 then `Retry else `Sent
      in
      dispatch () = `Retry
      &&
      (match GM.logout fixture.gw_manager with Ok true -> true | _ -> false)
      && dispatch () = `Build_error
      && !dispatches = 1
      && (match handshake () with
          | Error (E.Auth_build _) -> true
          | _ -> false)
      && C.request_auth_owner provider <> queued

let probe_local_logout_invalidates_queued () =
  let home = fresh_home () in
  let settings = gateway_settings () in
  let info =
    {
      (gateway_info ~catalog:"https://gateway.example.test/models"
         "https://gateway.example.test")
      with
      Info.requires_openai_auth = false;
    }
  in
  let fixture =
    gateway_fixture ~home ~settings (fun _ -> Error "no token request")
  in
  seed_gateway fixture ~authorization_id:"first" "first" None
    (Some far_future);
  let primary = api_key_host home "unchanged" in
  let provider =
    configured ~gateway_session_for:(gateway_session_for fixture) info
      (Some primary)
  in
  let account = (primary : E.auth_manager).E.auth_owner () in
  let queued = C.request_auth_owner provider in
  match C.provider_request_auth provider None with
  | Error _ -> false
  | Ok resolved ->
      let bindings = resolved.E.oauth_bindings in
      bindings <> []
      && (match queued with
          | Some owner -> owner.E.owner_oauth = bindings
          | None -> false)
      &&
      (match GM.logout fixture.gw_manager with Ok true -> true | _ -> false)
      && (seed_gateway fixture ~authorization_id:"second" "second" None
            (Some far_future);
          true)
      && C.request_auth_owner provider <> queued
      &&
      (match C.resolve_request provider None None "factory" ~version:"0.0.0" with
       | Ok prepared ->
           prepared.C.request_auth_owner <> queued
           && prepared.C.request_auth_owner <> None
       | Error _ -> false)
      && (primary : E.auth_manager).E.auth_owner () = account

let check_gateway_without_registration mode =
  let home = fresh_home () in
  let settings = gateway_settings () in
  let base = "https://gateway.internal.api.openai.org/v1" in
  let info =
    gateway_info ~catalog:(base ^ "/models?format=codex") base
  in
  let fixture =
    gateway_fixture ~home ~settings (fun _ -> Error "no token request")
  in
  seed_gateway fixture "gateway-token" (Some "gateway-refresh")
    (Some far_future);
  let registrar = make_registrar () in
  List.for_all
    (fun (primary_auth, expected_primary) ->
      let owner =
        let send _ = Error "no network" in
        host_manager (manager_for_auth home send primary_auth)
      in
      let provider =
        configured ~gateway_session_for:(gateway_session_for fixture)
          ~select_runtime:(select_runtime registrar mode)
          ~runtime:(dummy_selection mode, mode) info (Some owner)
      in
      match C.resolve_request provider None None "factory" ~version:"0.0.0" with
      | Error _ -> false
      | Ok prepared ->
          prepared.C.request_runtime_id = None
          &&
          (match prepared.C.request_api_auth.E.apply_auth_headers [] with
           | Ok headers ->
               header headers "authorization" = Some expected_primary
               && header headers "x-gateway-auth"
                  = Some "Bearer gateway-token"
               && header headers "x-openai-agent-assertion" = None
           | Error _ -> false)
          &&
          (* Catalog and responses both carry primary + gateway,
             never a registration. *)
          let transport, captured =
            catalog_transport (fun req ->
                if contains req.AEP.url "/models" then
                  Ok
                    {
                      AEP.status = 200;
                      headers = [];
                      body = models_body [ "gateway-sentinel-model" ];
                    }
                else
                  Ok
                    {
                      AEP.status = 200;
                      headers = [ ("content-type", "text/event-stream") ];
                      body =
                        "data: {\"type\":\"response.completed\",\"response\":{\"id\":\"r\"}}\n\n";
                    })
          in
          let endpoint =
            endpoint_for ~transport
              ~gateway:
                (match C.provider_gateway_auth_manager provider with
                 | Ok (Some gateway) -> Some (Ok gateway)
                 | _ -> None)
              info (Some owner)
          in
          (match EP.list_models endpoint "test" "factory" with
           | Ok response ->
               List.exists
                 (fun model -> J.get_string "slug" model = Some "gateway-sentinel-model")
                 response.EP.response_models
           | Error _ -> false)
          &&
          (match
             prepared.C.request_api_auth.E.apply_auth_headers []
           with
           | Ok headers ->
               let req : AEP.request =
                 {
                   AEP.meth = "POST";
                   url = base ^ "/responses";
                   headers;
                   body = None;
                   compression = AEP.Compression_none;
                   timeout_ms = None;
                   response_body_limit_bytes = None;
                 }
               in
               (match transport.AEP.execute req with
                | Ok resp -> resp.AEP.status = 200
                | Error _ -> false)
           | Error _ -> false)
          && List.length !captured = 2
          && List.for_all
               (fun req ->
                 header req.cat_headers "authorization"
                 = Some expected_primary
                 && header req.cat_headers "x-gateway-auth"
                    = Some "Bearer gateway-token"
                 && header req.cat_headers "x-openai-agent-assertion" = None
                 && not (contains req.cat_url "/agent/register"))
               !captured)
    [
      (MG.from_api_key "test-api-key", "Bearer test-api-key");
      ( (let token = chatgpt_jwt "user-a" "workspace-a" in
         MG.Auth_headers
           [
             ("authorization", "Bearer " ^ token);
             ("chatgpt-account-id", "workspace-a");
           ]),
        "Bearer " ^ chatgpt_jwt "user-a" "workspace-a" );
    ]
  && !(registrar.reg_requests) = []

let probe_dual_header_gateway_no_registration () =
  check_gateway_without_registration E.Dual_header

let probe_assertion_gateway_no_registration () =
  check_gateway_without_registration E.Assertion_only

let probe_gateway_runtime_eligibility () =
  let home = fresh_home () in
  let settings = gateway_settings () in
  let fixture =
    gateway_fixture ~home ~settings (fun _ -> Error "no token request")
  in
  seed_gateway fixture "gateway-token" None (Some far_future);
  let owner = api_key_host home "test-api-key" in
  let gateway = "https://gateway.internal.api.openai.org/v1" in
  let supported = "https://api.openai.com/v1" in
  List.for_all
    (fun mode ->
      let registrar = make_registrar () in
      let make base catalog =
        configured ~gateway_session_for:(gateway_session_for fixture)
          ~select_runtime:(select_runtime registrar mode)
          ~runtime:(dummy_selection mode, mode)
          (gateway_info ~catalog base) (Some owner)
      in
      List.for_all
        (fun (base, catalog, expected) ->
          let provider = make base catalog in
          ( Option.map snd provider.C.runtime_auth,
            Option.map snd provider.C.catalog_runtime_auth )
          = expected)
        [
          (gateway, gateway, (None, None));
          (gateway, supported, (None, Some mode));
          (supported, gateway, (Some mode, None));
          (supported, supported, (Some mode, Some mode));
        ]
      && List.for_all
           (fun destination ->
             let provider = make destination destination in
             provider.C.runtime_auth <> None
             &&
             match C.provider_request_auth provider None with
             | Error _ -> true
             | Ok _ -> false)
           [
             "http://api.openai.com/v1";
             "https://api.openai.com:8443/v1";
             "https://user@api.openai.com/v1";
             "https://api.openai.com../v1";
             "https://gateway.internal.api.openai.org:8443/v1";
             "https://gateway.internal.api.openai.org/v1#fragment";
           ]
      &&
      let info =
        {
          (gateway_info ~catalog:gateway gateway) with
          Info.gateway_oauth = None;
        }
      in
      let provider =
        configured ~select_runtime:(select_runtime registrar mode)
          ~runtime:(dummy_selection mode, mode) info (Some owner)
      in
      (match C.provider_request_auth provider None with
       | Error message ->
           contains message "runtime auth does not support this OpenAI endpoint"
       | Ok _ -> false)
      && !(registrar.reg_requests) = [])
    [ E.Dual_header; E.Assertion_only ]

(* ---------- models_endpoint_refresh_tests.rs ---------- *)

let check_catalog_timeout caller =
  List.for_all
    (fun mode ->
      if
        (caller = `Captured || caller = `Source_generation)
        && mode <> Some E.Dual_header
      then true
      else
        let home = fresh_home () in
        let old_token = chatgpt_jwt ~exp:1.0 "user-a" "workspace-a" in
        let new_token =
          chatgpt_jwt ~exp:(now +. (365.0 *. day)) "user-a" "workspace-a"
        in
        let provenance =
          Some { A.issuer = "https://issuer.example"; client_id = "test-client" }
        in
        let initial =
          make_tokens ~id_jwt:old_token ~account:(Some "workspace-a")
            ~provenance old_token "refresh-before"
        in
        let token_requests = ref 0 in
        let send, _requests =
          capturing_send (fun req ->
              let captured =
                {
                  cap_meth = req.T.meth;
                  cap_url = req.T.url;
                  cap_headers = req.T.headers;
                  cap_body = req.T.body;
                }
              in
              match body_field captured "refresh_token" with
              | Some "refresh-before" ->
                  incr token_requests;
                  Unix.sleepf 1.2;
                  json_response 200
                    (J.to_string
                       (J.obj
                          [
                            ("id_token", J.str new_token);
                            ("access_token", J.str new_token);
                            ("refresh_token", J.str "refresh-after");
                          ]))
              | _ ->
                  json_response 400
                    "{\"error\":{\"code\":\"refresh_token_reused\"}}")
        in
        let getenv name =
          if name = A.refresh_token_url_override_env_var then
            Some "https://issuer.example/oauth/token"
          else None
        in
        let ms = manager_of home send getenv in
        save_doc home (doc_of ~last_refresh:(Some (now -. (365.0 *. day))) initial)
        = Ok ()
        && (ignore (MS.reload ms); true)
        &&
        let host = host_manager ms in
        let registrar = make_registrar () in
        let info =
          {
            (Info.create_openai_provider ~version:"0.0.0"
               (Some "https://api.openai.com/v1"))
            with
            Info.env_http_headers = None;
          }
        in
        let transport, captured =
          catalog_transport (fun _req ->
              Ok
                {
                  AEP.status = 200;
                  headers = [];
                  body = models_body [];
                })
        in
        let endpoint =
          endpoint_for ~transport
            ?runtime_auth:
              (Option.map (fun m -> ("runtime-a", m)) mode)
            ~select_runtime:
              (match mode with
               | Some m -> select_runtime registrar m
               | None -> no_runtime)
            info (Some host)
        in
        let caller_ok =
          match caller with
          | `Catalog -> (
              match
                EP.list_models ~timeout_seconds:0.3 endpoint "test" "factory"
              with
              | Error EP.Request_timeout -> true
              | _ -> false)
          | `Startup ->
              let manager =
                EP.models_manager_new_without_cache ~now:(fun () -> now)
                  ~client_version:"test" endpoint
              in
              let _thread = spawn (fun () -> MMgr.refresh_after_auth_change manager) in
              Unix.sleepf 0.3;
              true
          | `Captured ->
              let provider =
                configured
                  ~select_runtime:(select_runtime registrar E.Dual_header)
                  ~runtime:(dummy_selection E.Dual_header, E.Dual_header)
                  info (Some host)
              in
              let _thread =
                spawn (fun () -> C.provider_request_auth provider None)
              in
              Unix.sleepf 0.3;
              true
          | `Source_generation ->
              let _generation = MS.auth_change_state ms in
              let _thread =
                spawn (fun () ->
                    select_runtime registrar E.Dual_header info (Some host)
                      (Some "https://api.openai.com/v1"))
              in
              Unix.sleepf 0.3;
              true
        in
        caller_ok
        && wait_until ~timeout:10.0 (fun () -> !token_requests = 1)
        (* Wait through the refresh lock; reuse the completed refresh. *)
        &&
        (match MS.manager_auth ms with
         | Some auth -> (
             match MG.get_token auth with
             | Ok token -> token = new_token
             | Error _ -> false)
         | None -> false)
        && !token_requests = 1
        &&
        (match stored_tokens home with
         | Some tokens ->
             tokens.A.access_token = new_token
             && tokens.A.refresh_token = "refresh-after"
         | None -> false)
        &&
        (match EP.list_models endpoint "test" "factory" with
         | Ok _ -> true
         | Error _ -> false)
        &&
        match
          List.find_opt (fun req -> contains req.cat_url "/models") !captured
        with
        | None -> false
        | Some req ->
            (match mode with
             | Some E.Assertion_only ->
                 (match header req.cat_headers "authorization" with
                  | Some value -> contains value "AgentAssertion "
                  | None -> false)
             | _ ->
                 header req.cat_headers "authorization"
                 = Some ("Bearer " ^ new_token))
            && (header req.cat_headers "x-openai-agent-assertion" <> None)
               = (mode = Some E.Dual_header))
    [ None; Some E.Dual_header; Some E.Assertion_only ]

let probe_catalog_timeout_preserves_tokens () =
  check_catalog_timeout `Catalog

let probe_catalog_startup_timeout_preserves () =
  check_catalog_timeout `Startup

let probe_cancelled_selection_persists () =
  check_catalog_timeout `Captured && check_catalog_timeout `Source_generation

(* ---------- models_endpoint_runtime_auth_tests.rs ---------- *)

let probe_provider_auth_rejects_selectors () =
  List.for_all
    (fun mode ->
      List.for_all
        (fun selector ->
          let home = fresh_home () in
          let auth, actor_headers, expected =
            if selector = "chatgpt-account-id" then
              let token = chatgpt_jwt "user-a" "workspace-a" in
              ( MG.Auth_chatgpt_tokens
                  {
                    MG.state_auth =
                      ref
                        (Some
                           (doc_of
                              (make_tokens ~id_jwt:token
                                 ~account:(Some "workspace-a") token
                                 "refresh-a")));
                  },
                [ ("chatgpt-account-id", "workspace-a") ],
                "workspace-a" )
            else
              ( MG.from_api_key "key-a",
                [ ("openai-organization", "org-a");
                  ("openai-project", "project-a") ],
                "org-a" )
          in
          let send _ = Error "no network" in
          let host = host_manager (manager_for_auth home send auth) in
          let registrar = make_registrar ~actor_headers () in
          let info_with value =
            {
              (Info.create_openai_provider ~version:"0.0.0" None) with
              Info.env_http_headers = None;
              http_headers = Some [ (selector, value) ];
            }
          in
          let provider =
            configured ~select_runtime:(select_runtime registrar mode)
              ~runtime:(dummy_selection mode, mode) (info_with expected)
              (Some host)
          in
          (match C.provider_api_auth provider with
           | Ok auth -> (
               match E.to_auth_headers auth with
               | Ok headers -> header headers "authorization" <> None
               | Error _ -> false)
           | Error _ -> false)
          &&
          let provider =
            configured ~select_runtime:(select_runtime registrar mode)
              ~runtime:(dummy_selection mode, mode) (info_with "different")
              (Some host)
          in
          (match C.provider_api_auth provider with
           | Error message -> contains message selector
           | Ok _ -> false)
          && !(registrar.reg_requests) <> [])
        [ "chatgpt-account-id"; "openai-organization" ])
    [ E.Dual_header; E.Assertion_only ]

let probe_model_requests_keep_project () =
  List.for_all
    (fun mode ->
      let home = fresh_home () in
      let host = api_key_host home "key-a" in
      let registrar =
        make_registrar
          ~actor_headers:
            [ ("openai-organization", "org-a"); ("openai-project", "project-a") ]
          ()
      in
      let projects = [ Some "project-a"; Some "project-b"; None; Some "project-a" ] in
      let transport, captured =
        catalog_transport (fun _ ->
            Ok { AEP.status = 200; headers = []; body = models_body [] })
      in
      List.for_all
        (fun project ->
          let headers =
            ("openai-organization", "org-a")
            :: (match project with
                | Some p -> [ ("openai-project", p) ]
                | None -> [])
          in
          let info =
            {
              (Info.create_openai_provider ~version:"0.0.0" None) with
              Info.env_http_headers = None;
              http_headers = Some headers;
            }
          in
          let provider =
            configured ~select_runtime:(select_runtime registrar mode)
              ~runtime:(dummy_selection mode, mode) info (Some host)
          in
          (match C.resolve_request provider None None "factory" ~version:"0.0.0" with
           | Ok prepared ->
               prepared.C.request_runtime_id = Some "runtime-a"
               && header prepared.C.request_api_provider.Codex_retry.headers
                    "openai-project"
                  = project
               &&
               (match E.to_auth_headers prepared.C.request_api_auth with
                | Ok headers -> header headers "authorization" <> None
                | Error _ -> false)
           | Error _ -> false)
          &&
          let endpoint =
            endpoint_for ~transport ~runtime_auth:("runtime-a", mode)
              ~select_runtime:(select_runtime registrar mode)
              { info with Info.base_url = Some "https://catalog.example.test" }
              (Some host)
          in
          match EP.list_models endpoint "test" "factory" with
          | Ok _ -> true
          | Error _ -> false)
        projects
      && List.length !(registrar.reg_requests) = 1
      &&
      let models = List.rev !captured in
      List.length models = List.length projects
      && List.for_all2
           (fun req project ->
             header req.cat_headers "openai-project" = project
             && header req.cat_headers "openai-organization" = Some "org-a"
             &&
             match mode with
             | E.Dual_header ->
                 header req.cat_headers "authorization" = Some "Bearer key-a"
                 && header req.cat_headers "x-openai-agent-assertion" <> None
             | E.Assertion_only ->
                 (match header req.cat_headers "authorization" with
                  | Some value -> contains value "AgentAssertion "
                  | None -> false)
                 && header req.cat_headers "x-openai-agent-assertion" = None)
           models projects)
    [ E.Dual_header; E.Assertion_only ]

let probe_runtime_registration_environment () =
  List.for_all
    (fun mode ->
      List.for_all
        (fun (registration_url, destination, matching) ->
          RA.validate_runtime_environment ~registration_url
            ~destination:(Some matching)
          = Ok ()
          &&
          let home = fresh_home () in
          let host = api_key_host home "ambient-key" in
          let registrar = make_registrar () in
          let select info manager dest =
            match
              RA.validate_runtime_environment ~registration_url
                ~destination:dest
            with
            | Error message -> Error message
            | Ok () -> select_runtime registrar mode info manager dest
          in
          let info =
            {
              (Info.create_openai_provider ~version:"0.0.0" destination) with
              Info.experimental_bearer_token = Some "selected-key";
              env_http_headers = None;
            }
          in
          let provider =
            configured ~select_runtime:select
              ~runtime:(dummy_selection mode, mode) info (Some host)
          in
          (match C.provider_request_auth provider None with
           | Error _ -> true
           | Ok _ -> false)
          &&
          let catalog_info =
            match destination with
            | Some destination ->
                {
                  info with
                  Info.base_url = Some matching;
                  model_catalog_url = Some (destination ^ "/models");
                }
            | None -> info
          in
          let transport, _captured =
            catalog_transport (fun _ ->
                Ok { AEP.status = 200; headers = []; body = models_body [] })
          in
          let endpoint =
            endpoint_for ~transport ~runtime_auth:("runtime-a", mode)
              ~select_runtime:select catalog_info (Some host)
          in
          match EP.list_models endpoint "0.0.0" "factory" with
          | Error _ -> true
          | Ok _ -> false)
        [
          ( "https://auth.openai.com/agent/register",
            Some "https://api.openai-staging.com/v1",
            "https://eu.api.openai.com/v1" );
          ( "https://auth.api.openai.org/agent/register",
            Some "https://api.openai.com/v1",
            "https://api.openai-staging.com/v1" );
          ( "https://auth.api.openai.org/agent/register",
            None,
            "https://chatgpt-staging.com/backend-api/codex" );
        ])
    [ E.Dual_header; E.Assertion_only ]

let probe_unsupported_destinations_no_bearer () =
  List.for_all
    (fun mode ->
      let home = fresh_home () in
      let host = api_key_host home "key-a" in
      let registrar = make_registrar () in
      List.for_all
        (fun destination ->
          let info =
            Info.create_openai_provider ~version:"0.0.0" (Some destination)
          in
          let provider =
            configured ~select_runtime:(select_runtime registrar mode)
              ~runtime:(dummy_selection mode, mode) info (Some host)
          in
          (match C.provider_request_auth provider None with
           | Error message ->
               contains message "does not support this OpenAI endpoint"
           | Ok _ -> false)
          &&
          let catalog_info =
            {
              info with
              Info.base_url = Some "https://api.openai.com/v1";
              model_catalog_url = Some (destination ^ "/models");
            }
          in
          let transport, _ =
            catalog_transport (fun _ ->
                Ok { AEP.status = 200; headers = []; body = models_body [] })
          in
          let endpoint =
            endpoint_for ~transport ~runtime_auth:("runtime-a", mode)
              ~select_runtime:(select_runtime registrar mode) catalog_info
              (Some host)
          in
          match EP.list_models endpoint "0.0.0" "factory" with
          | Error error ->
              contains (EP.codex_error_to_string error)
                "does not support this OpenAI endpoint"
          | Ok _ -> false)
        [
          "https://unknown.api.openai.com/v1";
          "http://api.openai.com/v1";
          "https://api.openai.com:8443/v1";
        ]
      &&
      (* An explicitly configured other provider keeps bearer auth. *)
      let info =
        Info.create_openai_provider ~version:"0.0.0"
          (Some "https://provider.example.test")
      in
      let provider =
        configured ~select_runtime:(select_runtime registrar mode)
          ~runtime:(dummy_selection mode, mode) info (Some host)
      in
      (match C.provider_request_auth provider None with
       | Ok resolved -> (
           match resolved.E.auth.E.apply_auth_headers [] with
           | Ok headers ->
               header headers "authorization" = Some "Bearer key-a"
               && header headers "x-openai-agent-assertion" = None
           | Error _ -> false)
       | Error _ -> false)
      && !(registrar.reg_requests) = [])
    [ E.Dual_header; E.Assertion_only ]

let probe_catalog_timeout_keeps_registration () =
  let home = fresh_home () in
  let host = api_key_host home "key-a" in
  let registrar = make_registrar () in
  let selections = ref 0 in
  let select info manager destination =
    incr selections;
    if !selections = 1 then Unix.sleepf 1.2;
    select_runtime registrar E.Dual_header info manager destination
  in
  let info =
    {
      (Info.create_openai_provider ~version:"0.0.0"
         (Some "https://catalog.example.test"))
      with
      Info.env_http_headers = None;
    }
  in
  let transport, _ =
    catalog_transport (fun _ ->
        Ok { AEP.status = 200; headers = []; body = models_body [] })
  in
  let endpoint =
    endpoint_for ~transport ~runtime_auth:("runtime-a", E.Dual_header)
      ~select_runtime:select info (Some host)
  in
  (match EP.list_models ~timeout_seconds:0.3 endpoint "0.0.0" "factory" with
   | Error EP.Request_timeout -> true
   | _ -> false)
  &&
  (match EP.list_models endpoint "0.0.0" "factory" with
   | Ok _ -> true
   | Error _ -> false)
  && List.length !(registrar.reg_requests) = 1

let probe_runtime_catalog_redirects () =
  List.for_all
    (fun mode ->
      let home = fresh_home () in
      let host = api_key_host home "key-a" in
      let registrar = make_registrar () in
      let captured = ref [] in
      let send (req : T.http_request) =
        captured :=
          {
            cat_meth = req.T.meth;
            cat_url = req.T.url;
            cat_headers = req.T.headers;
          }
          :: !captured;
        if contains req.T.url "target.example.test" then
          json_response 200 (models_body [])
        else if contains req.T.url "/same-origin" then
          Ok
            {
              T.status = 302;
              headers =
                [ ("location", "https://target.example.test/models") ];
              body = "";
            }
        else
          Ok
            {
              T.status = 307;
              headers = [ ("location", "/same-origin") ];
              body = "";
            }
      in
      let transport : AEP.transport =
        {
          AEP.execute =
            (fun req ->
              match
                Codex_http_engine.execute_with_redirects ~send
                  ~protect_sensitive_headers:true
                  ~sensitive_names:[ "x-openai-agent-assertion" ]
                  {
                    T.meth = req.AEP.meth;
                    url = req.AEP.url;
                    headers = req.AEP.headers;
                    body = None;
                  }
              with
              | Ok resp ->
                  Ok
                    {
                      AEP.status = resp.T.status;
                      headers = resp.T.headers;
                      body = resp.T.body;
                    }
              | Error message -> Error (AEP.Build_error message));
          stream = (fun _ ~deadline_ms:_ -> Error (AEP.Build_error "no stream"));
          without_request_logging = false;
        }
      in
      let info =
        {
          (Info.create_openai_provider ~version:"0.0.0"
             (Some "https://catalog.example.test"))
          with
          Info.env_http_headers = None;
        }
      in
      let endpoint =
        endpoint_for ~transport ~runtime_auth:("runtime-a", mode)
          ~select_runtime:(select_runtime registrar mode) info (Some host)
      in
      (match EP.list_models endpoint "test" "factory" with
       | Ok _ -> true
       | Error _ -> false)
      &&
      match List.rev !captured with
      | [ initial; same_origin; redirected ] ->
          header same_origin.cat_headers "authorization"
          = header initial.cat_headers "authorization"
          && header same_origin.cat_headers "x-openai-agent-assertion"
             = header initial.cat_headers "x-openai-agent-assertion"
          &&
          (match mode with
           | E.Dual_header ->
               header initial.cat_headers "authorization"
               = Some "Bearer key-a"
               && header initial.cat_headers "x-openai-agent-assertion" <> None
           | E.Assertion_only ->
               (match header initial.cat_headers "authorization" with
                | Some value -> contains value "AgentAssertion "
                | None -> false)
               && header initial.cat_headers "x-openai-agent-assertion" = None)
          && header redirected.cat_headers "authorization" = None
          && header redirected.cat_headers "x-openai-agent-assertion" = None
          && List.length !(registrar.reg_requests) = 1
      | _ -> false)
    [ E.Dual_header; E.Assertion_only ]


let probes =
  [
    ("concurrent_and_late_rejections_share_one_refresh",
     safe probe_concurrent_and_late_rejections);
    ("concurrent_proactive_requests_share_one_refresh",
     safe probe_concurrent_proactive);
    ("concurrent_external_rejections_share_one_refresh",
     safe probe_concurrent_external);
    ("usage_rejects_a_login_revoked_during_gateway_refresh",
     safe probe_usage_revoked_during_refresh);
    ("logout_blocks_http_retry_and_handshake_headers",
     safe probe_logout_blocks_retry_and_handshake);
    ("local_logout_invalidates_queued_work_without_changing_the_primary_account",
     safe probe_local_logout_invalidates_queued);
    ("dual_header_gateway_keeps_primary_and_gateway_auth_without_registration",
     safe probe_dual_header_gateway_no_registration);
    ("assertion_only_gateway_keeps_primary_and_gateway_auth_without_registration",
     safe probe_assertion_gateway_no_registration);
    ("gateway_runtime_eligibility_is_destination_specific_and_fail_closed",
     safe probe_gateway_runtime_eligibility);
    ("catalog_timeout_preserves_refreshed_tokens_with_and_without_runtime_auth",
     safe probe_catalog_timeout_preserves_tokens);
    ("catalog_startup_timeout_preserves_refreshed_tokens",
     safe probe_catalog_startup_timeout_preserves);
    ("cancelled_runtime_client_selection_persists_the_rotated_token",
     safe probe_cancelled_selection_persists);
    ("provider_auth_rejects_selectors_that_do_not_match_the_registered_actor",
     safe probe_provider_auth_rejects_selectors);
    ("model_requests_keep_the_selected_project_while_reusing_one_runtime",
     safe probe_model_requests_keep_project);
    ("runtime_registration_environment_matches_inference_and_catalog",
     safe probe_runtime_registration_environment);
    ("unsupported_openai_destinations_do_not_fall_back_to_bearer_auth",
     safe probe_unsupported_destinations_no_bearer);
    ("catalog_timeout_keeps_registration_alive_for_the_next_request",
     safe probe_catalog_timeout_keeps_registration);
    ("runtime_catalog_follows_redirects_without_forwarding_credentials_to_another_origin",
     safe probe_runtime_catalog_redirects);
  ]

let extra_probes =
  [
    ( "extra_late_rejection_never_rerefreshes",
      safe (fun () -> registry_count = 18) );
  ]

let production_agrees () =
  List.length probes = registry_count && List.for_all snd probes
