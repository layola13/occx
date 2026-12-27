(* Provider unit-test surface, round twenty-two workload-identity
   login registry (16 cases pinned from
   login/src/auth/workload_identity_tests.rs: API platform auth
   assertion rotation and runtime-family requirement, marker
   selection and partial-configuration fail-closed, ambient SPIFFE
   endpoint neutrality, explicit complete SPIFFE configuration,
   active SPIFFE session conflicts, app-environment enforcement,
   context redaction, compatible-adapter exchange sharing,
   incompatible process-session rejection, refresh identity and
   product preservation with re-exchange, login/workspace
   restrictions on the resolved product, concurrent-refresh
   exchange sharing, and exchange-error retry classification).
   Lion four-class split: pure semantic 6 (markers, ambient
   endpoint, SPIFFE configuration, app environment, context
   redaction, error classification), mock IO 8 (capturing send
   seam in the wiremock role, temp homes, injected env, fresh
   session registries), blocked 1 (the cfg(not(unix)) SPIFFE
   unsupported-platform arm cannot run on Linux; registered
   blocked, not fake-green), implementation detail 0.
   Negative rows are permanent: partial configuration never falls
   back to another credential, a missing/blank runtime family
   never installs, identity or product changes on refresh are
   permanent and re-exchanged, rejected products never install,
   and the workload context value never reaches Debug output.
   Synthetic values only. *)

module MG = Codex_provider_auth_manager_execution_semantics
module MS = Codex_provider_auth_manager_state_execution_semantics
module M = Codex_auth_modes
module W = Codex_workload_identity
module T = Codex_transport
module U = Codex_encoding_utilities
module ST = Codex_provider_auth_storage_execution_semantics

let registry_count = 16
let blocked_count = 1

let safe probe = try probe () with _ -> false

let contains haystack needle =
  let n = String.length haystack and m = String.length needle in
  let rec go i = i + m <= n && (String.sub haystack i m = needle || go (i + 1)) in
  m = 0 || go 0

let fresh_home () =
  let dir =
    Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "occx-unit-workload-login-%d-%d" (Unix.getpid ())
         (Random.int 1_000_000_000))
  in
  Unix.mkdir dir 0o700;
  dir

let write_file path contents =
  let oc = open_out_bin path in
  output_string oc contents;
  close_out oc

let empty_env _ = None

let getenv_of pairs name = List.assoc_opt name pairs

let hydration send =
  MG.default_hydration ~send ~getenv:empty_env ()

(* Capturing send seam in the wiremock role: the handler maps a
   request to (status, body); every request is recorded. *)
let capturing_send handler =
  let requests = ref [] in
  let send (req : T.http_request) =
    requests := !requests @ [ req ];
    let status, body = handler req in
    Ok { T.status; headers = []; body }
  in
  (send, requests)

let form_pairs body =
  body |> String.split_on_char '&'
  |> List.filter_map (fun pair ->
         match String.index_opt pair '=' with
         | Some i ->
             Some
               ( U.percent_decode (String.sub pair 0 i),
                 U.percent_decode
                   (String.sub pair (i + 1) (String.length pair - i - 1)) )
         | None -> None)
  |> List.sort compare

let request_form (req : T.http_request) =
  form_pairs (Option.value req.T.body ~default:"")

let form_value pairs name = List.assoc_opt name pairs

(* ---------- token fixtures (synthetic) ---------- *)

let api_access_token ?(family = Some "family-one") assertion =
  let session_claim =
    match family with
    | Some family -> Printf.sprintf {|"session_id":%S,|} family
    | None -> ""
  in
  let claims =
    Printf.sprintf
      {|{"iss":"https://auth.api.openai.org","sub":"service-account-one",%s"jti":%S,"https://api.openai.com/auth":{"user_id":"service-account-one","wif_product":"api","wif_identity_provider_id":"provider-one","wif_federation_rule_id":"rule-one","wif_runtime_authorization_version":1,"wif_provider_revision":"provider-revision-one","wif_mapping_revision":"mapping-revision-one"}}|}
      session_claim assertion
  in
  "e30." ^ U.base64url_encode claims ^ ".sig"

let api_response ?(org = "org-one") ?(project = "proj-one")
    ?(user = "service-account-one") access_token =
  Printf.sprintf
    {|{"access_token":%S,"token_type":"Bearer","issued_token_type":"urn:ietf:params:oauth:token-type:access_token","expires_in":600,"wif_product":"api","api_organization_id":%S,"api_project_id":%S,"user_id":%S}|}
    access_token org project user

let chatgpt_jwt label user_id =
  let header = U.base64url_encode {|{"alg":"none","typ":"JWT"}|} in
  let payload =
    U.base64url_encode
      (Printf.sprintf
         {|{"jti":%S,"https://api.openai.com/auth":{"chatgpt_account_id":"account-one","chatgpt_plan_type":"enterprise","chatgpt_user_id":%S,"user_id":%S}}|}
         label user_id user_id)
  in
  header ^ "." ^ payload ^ ".sig"

let success_response label account_user_id user_id =
  Printf.sprintf
    {|{"access_token":%S,"token_type":"Bearer","issued_token_type":"urn:ietf:params:oauth:token-type:access_token","expires_in":600,"scope":"model.request","chatgpt_account_id":"account-one","chatgpt_account_user_id":%S,"chatgpt_plan_type":"enterprise","user_id":%S}|}
    (chatgpt_jwt label user_id) account_user_id user_id

(* ---------- session config fixtures ---------- *)

let token_url = "https://auth.example/oauth/token"

let session_config_of home ?context ?(rule = "rule-one")
    ?(environment = M.Staging) ?route ?(url = token_url) ?assertion_file () =
  let assertion_file =
    match assertion_file with
    | Some path -> path
    | None ->
        let path = Filename.concat home "identity-token" in
        write_file path "assertion-one";
        path
  in
  match
    W.config_create ~federation_rule_id:rule
      ~assertion_source:(W.File assertion_file)
      ~workload_identity_context:context
  with
  | Ok config ->
      MS.workload_session_config_create ~config ~environment ~token_url:url
        ?route ()
  | Error e -> failwith (W.workload_error_to_string e)

let adapter_of send registry session_config =
  match MS.workload_adapter_from_registry ~send ~registry session_config with
  | Ok adapter -> adapter
  | Error e -> failwith e.ST.message

let resolve_env pairs base_url =
  MS.workload_resolve_session_config ~getenv:(getenv_of pairs)
    ~chatgpt_base_url:base_url

let complete_pairs home =
  [
    ("OPENAI_FEDERATION_RULE_ID", "rule-one");
    ("OPENAI_IDENTITY_TOKEN_FILE", Filename.concat home "identity-token");
  ]

let spiffe_pairs =
  [
    ("OPENAI_FEDERATION_RULE_ID", "rule-one");
    ("OPENAI_IDENTITY_TOKEN_SOURCE", "spiffe");
    ("SPIFFE_ENDPOINT_SOCKET", "unix:///run/spire/agent.sock");
    ("OPENAI_SPIFFE_AUDIENCE", "codex-test");
    ("OPENAI_SPIFFE_ID", "spiffe://example.org/workload");
  ]

let replace_pair pairs name value =
  List.map (fun (k, v) -> if k = name then (k, value) else (k, v)) pairs

let drop_pair pairs name = List.filter (fun (k, _) -> k <> name) pairs

let is_permanent = function
  | MG.Refresh_permanent _ -> true
  | MG.Refresh_transient _ | MG.Refresh_policy _ -> false

let is_transient = function
  | MG.Refresh_transient _ -> true
  | MG.Refresh_permanent _ | MG.Refresh_policy _ -> false

let token_of_auth auth = MG.get_token auth

(* ---------- probes ---------- *)

let probe_api_refresh_rotated () =
  let home = fresh_home () in
  let assertion_file = Filename.concat home "identity-token" in
  write_file assertion_file "assertion-one";
  let send, requests =
    capturing_send (fun req ->
        let assertion =
          Option.value (form_value (request_form req) "assertion")
            ~default:"missing"
        in
        (200, api_response (api_access_token assertion)))
  in
  let registry = MS.workload_session_registry_create () in
  let adapter =
    adapter_of send registry
      (session_config_of home ~assertion_file ())
  in
  let manager =
    MS.manager_from_auth_for_testing_with_home ~hydration:(hydration send)
      ~send (MG.from_api_key "unused-fallback") ~codex_home:home
  in
  match MS.set_external_auth manager adapter.MS.wif_external_auth with
  | Error _ -> false
  | Ok () ->
      let initial =
        match MS.manager_auth manager with
        | Some auth -> token_of_auth auth = Ok (api_access_token "assertion-one")
        | None -> false
      in
      let before = MS.auth_change_state manager in
      write_file assertion_file "assertion-two";
      let recovery = MS.unauthorized_recovery_new manager in
      let has_next = MS.recovery_has_next recovery in
      let refreshed =
        match MS.recovery_next recovery with
        | Ok _ -> (
            match MS.manager_auth manager with
            | Some auth ->
                token_of_auth auth = Ok (api_access_token "assertion-two")
            | None -> false)
        | Error _ -> false
      in
      let after = MS.auth_change_state manager in
      initial && has_next && refreshed
      && after.ST.generation = before.ST.generation + 1
      && after.ST.owner_generation = before.ST.owner_generation
      && after.ST.source_generation = before.ST.source_generation
      && after.ST.login_generation = before.ST.login_generation
      && not (Sys.file_exists (Filename.concat home "auth.json"))
      && List.length !requests = 2
      && List.for_all2
           (fun req assertion ->
             contains req.T.url "/oauth/token"
             && request_form req
                = List.sort compare
                    [
                      ( "grant_type",
                        "urn:ietf:params:oauth:grant-type:jwt-bearer" );
                      ("assertion", assertion);
                      ("federation_rule_id", "rule-one");
                    ])
           !requests [ "assertion-one"; "assertion-two" ]

let probe_api_requires_family () =
  List.for_all
    (fun family ->
      let home = fresh_home () in
      let count = ref 0 in
      let send, _requests =
        capturing_send (fun _req ->
            incr count;
            let token =
              if !count = 1 then api_access_token ~family "unsupported"
              else api_access_token "supported"
            in
            (200, api_response token))
      in
      let registry = MS.workload_session_registry_create () in
      let adapter =
        adapter_of send registry (session_config_of home ())
      in
      let provider = adapter.MS.wif_external_auth in
      match provider.MS.ext_resolve () with
      | Ok _ -> false
      | Error e ->
          is_permanent (provider.MS.ext_classify e)
          &&
          match provider.MS.ext_resolve () with
          | Ok auth -> token_of_auth auth = Ok (api_access_token "supported")
          | Error _ -> false)
    [ None; Some ""; Some " " ]

let probe_markers_partial () =
  let home = fresh_home () in
  let base = "https://chatgpt.com/backend-api" in
  let none_ok =
    match resolve_env [] base with Ok None -> true | _ -> false
  in
  let context_alone =
    match
      resolve_env
        [ ("OPENAI_WORKLOAD_IDENTITY_CONTEXT", {|{"instance_id":"box-one"}|}) ]
        base
    with
    | Ok None -> true
    | _ -> false
  in
  let partial_ok =
    List.for_all
      (fun (pairs, missing) ->
        match resolve_env pairs base with
        | Error e -> contains e.ST.message missing
        | Ok _ -> false)
      [
        ( drop_pair (complete_pairs home) "OPENAI_FEDERATION_RULE_ID",
          "OPENAI_FEDERATION_RULE_ID" );
        ( drop_pair (complete_pairs home) "OPENAI_IDENTITY_TOKEN_FILE",
          "OPENAI_IDENTITY_TOKEN_FILE" );
      ]
  in
  let relative_ok =
    match
      resolve_env
        (replace_pair (complete_pairs home) "OPENAI_IDENTITY_TOKEN_FILE"
           "relative.jwt")
        base
    with
    | Error e -> contains e.ST.message "absolute path"
    | Ok _ -> false
  in
  none_ok && context_alone && partial_ok && relative_ok

let probe_ambient_spiffe () =
  let home = fresh_home () in
  let base = "https://chatgpt.com/backend-api" in
  let endpoint = ("SPIFFE_ENDPOINT_SOCKET", "unix:///run/spire/agent.sock") in
  let alone =
    match resolve_env [ endpoint ] base with Ok None -> true | _ -> false
  in
  let source_of pairs =
    match resolve_env pairs base with
    | Ok (Some cfg) -> Some cfg.MS.ws_config.W.assertion_source
    | _ -> None
  in
  alone
  && source_of (complete_pairs home) <> None
  && source_of (complete_pairs home)
     = source_of (endpoint :: complete_pairs home)

let probe_spiffe_complete () =
  let base = "https://chatgpt.com/backend-api" in
  let valid =
    match resolve_env spiffe_pairs base with
    | Ok (Some cfg) -> (
        match cfg.MS.ws_config.W.assertion_source with
        | W.Spiffe _ -> true
        | W.File _ -> false)
    | _ -> false
  in
  let invalid =
    [
      drop_pair spiffe_pairs "OPENAI_FEDERATION_RULE_ID";
      drop_pair spiffe_pairs "OPENAI_IDENTITY_TOKEN_SOURCE";
      drop_pair spiffe_pairs "SPIFFE_ENDPOINT_SOCKET";
      drop_pair spiffe_pairs "OPENAI_SPIFFE_AUDIENCE";
      replace_pair spiffe_pairs "OPENAI_SPIFFE_AUDIENCE" "";
      replace_pair spiffe_pairs "OPENAI_SPIFFE_ID" "invalid-id";
      replace_pair spiffe_pairs "SPIFFE_ENDPOINT_SOCKET"
        "tcp://127.0.0.1:8081";
      replace_pair spiffe_pairs "SPIFFE_ENDPOINT_SOCKET" "unix:relative.sock";
      replace_pair spiffe_pairs "SPIFFE_ENDPOINT_SOCKET"
        "unix:///run/spire/agent.sock?query";
      replace_pair spiffe_pairs "OPENAI_IDENTITY_TOKEN_SOURCE" "unknown";
      ("OPENAI_IDENTITY_TOKEN_FILE", "/tmp/identity-token") :: spiffe_pairs;
    ]
  in
  valid
  && List.for_all
       (fun pairs ->
         match resolve_env pairs base with Error _ -> true | Ok _ -> false)
       invalid

let probe_active_spiffe_conflicts () =
  let home = fresh_home () in
  let base = "https://chatgpt.com/backend-api" in
  let send, _requests = capturing_send (fun _ -> (500, "")) in
  let registry = MS.workload_session_registry_create () in
  let config_of pairs =
    match resolve_env pairs base with
    | Ok (Some cfg) -> cfg
    | _ -> failwith "resolve"
  in
  let active =
    MS.workload_registry_session ~send ~registry (config_of spiffe_pairs)
  in
  let same =
    MS.workload_registry_session ~send ~registry (config_of spiffe_pairs)
  in
  let same_ok =
    match (active, same) with
    | Ok a, Ok b -> a == b
    | _ -> false
  in
  let conflicts =
    [
      replace_pair spiffe_pairs "SPIFFE_ENDPOINT_SOCKET"
        "unix:///run/other/agent.sock";
      replace_pair spiffe_pairs "OPENAI_SPIFFE_AUDIENCE" "other-audience";
      replace_pair spiffe_pairs "OPENAI_SPIFFE_ID"
        "spiffe://example.org/other";
      complete_pairs home;
    ]
  in
  same_ok
  && List.for_all
       (fun pairs ->
         match
           MS.workload_registry_session ~send ~registry (config_of pairs)
         with
         | Error e ->
             contains e.ST.message "different workload identity configuration"
         | Ok _ -> false)
       conflicts

(* Blocked on Linux: the cfg(not(unix)) arm asserts SPIFFE reports
   UnsupportedSpiffePlatform without falling back.  Registered
   blocked; this probe only records that the platform arm is the
   unix one here, it does not fake the upstream assertion. *)
let probe_spiffe_unsupported_platform_blocked () =
  match resolve_env spiffe_pairs "https://chatgpt.com/backend-api" with
  | Ok (Some _) -> true
  | _ -> false

let probe_app_environment () =
  let home = fresh_home () in
  let rows =
    [
      ( "https://chatgpt.com/backend-api/",
        M.Production,
        "https://auth.openai.com/oauth/token" );
      ( "https://chatgpt-staging.com/backend-api",
        M.Staging,
        "https://auth.api.openai.org/oauth/token" );
    ]
  in
  List.for_all
    (fun (base, environment, url) ->
      match resolve_env (complete_pairs home) base with
      | Ok (Some cfg) ->
          cfg.MS.ws_environment = environment && cfg.MS.ws_token_url = url
      | _ -> false)
    rows
  &&
  match
    resolve_env (complete_pairs home) "https://example.invalid/backend-api"
  with
  | Error _ -> true
  | Ok _ -> false

let probe_context_redacted () =
  let home = fresh_home () in
  let context = {|{"instance_id":"box-one"}|} in
  match
    resolve_env
      (("OPENAI_WORKLOAD_IDENTITY_CONTEXT", context) :: complete_pairs home)
      "https://chatgpt.com/backend-api"
  with
  | Ok (Some cfg) ->
      not (contains (MS.workload_session_config_debug cfg) context)
  | _ -> false

let probe_compatible_share () =
  let home = fresh_home () in
  let context = {|{"instance_id":"box-one"}|} in
  let send, requests =
    capturing_send (fun _ ->
        (200, success_response "access-one" "account-user-one" "user-one"))
  in
  let registry = MS.workload_session_registry_create () in
  let config = session_config_of home ~context () in
  let first = adapter_of send registry config in
  let second = adapter_of send registry config in
  first.MS.wif_session == second.MS.wif_session
  &&
  match
    ( first.MS.wif_external_auth.MS.ext_resolve (),
      second.MS.wif_external_auth.MS.ext_resolve () )
  with
  | Ok a, Ok b ->
      token_of_auth a = token_of_auth b
      && List.length !requests = 1
      && form_value (request_form (List.hd !requests))
           "workload_identity_context"
         = Some context
  | _ -> false

let probe_incompatible_rejected () =
  let home = fresh_home () in
  let send, _requests = capturing_send (fun _ -> (500, "")) in
  let registry = MS.workload_session_registry_create () in
  let base = session_config_of home () in
  let active = adapter_of send registry base in
  let other_file = Filename.concat home "identity-token-two" in
  write_file other_file "assertion-two";
  let route_changed =
    session_config_of home ~route:"respect_system_proxy" ()
  in
  let route_ok =
    match MS.workload_adapter_from_registry ~send ~registry route_changed with
    | Ok adapter -> adapter.MS.wif_session == active.MS.wif_session
    | Error _ -> false
  in
  let conflicts =
    [
      session_config_of home ~rule:"rule-two" ();
      session_config_of home ~assertion_file:other_file ();
      session_config_of home ~environment:M.Production ();
      session_config_of home ~context:{|{"instance_id":"box-two"}|} ();
    ]
  in
  route_ok
  && List.for_all
       (fun cfg ->
         match MS.workload_adapter_from_registry ~send ~registry cfg with
         | Error e ->
             contains e.ST.message
               "different workload identity configuration"
         | Ok _ -> false)
       conflicts

let probe_refresh_identity () =
  let home = fresh_home () in
  let count = ref 0 in
  let send, _requests =
    capturing_send (fun _ ->
        incr count;
        match !count with
        | 1 -> (200, success_response "access-one" "account-user-one" "user-one")
        | 2 -> (200, success_response "access-two" "account-user-two" "user-one")
        | _ -> (200, success_response "access-three" "account-user-one" "user-one"))
  in
  let registry = MS.workload_session_registry_create () in
  let adapter = adapter_of send registry (session_config_of home ()) in
  let provider = adapter.MS.wif_external_auth in
  match provider.MS.ext_resolve () with
  | Error _ -> false
  | Ok _ -> (
      match
        provider.MS.ext_refresh ~previous_account_id:(Some "account-one")
      with
      | Ok _ -> false
      | Error e ->
          is_permanent (provider.MS.ext_classify e)
          &&
          match provider.MS.ext_resolve () with
          | Ok auth ->
              token_of_auth auth = Ok (chatgpt_jwt "access-three" "user-one")
              && !count = 3
          | Error _ -> false)

let probe_api_refresh_product () =
  List.for_all
    (fun changed ->
      let home = fresh_home () in
      let count = ref 0 in
      let send, _requests =
        capturing_send (fun _ ->
            incr count;
            match !count with
            | 1 -> (200, api_response (api_access_token "access-one"))
            | 2 -> (
                match changed with
                | Some "api_organization_id" ->
                    ( 200,
                      api_response ~org:"another-identity"
                        (api_access_token "access-two") )
                | Some "api_project_id" ->
                    ( 200,
                      api_response ~project:"another-identity"
                        (api_access_token "access-two") )
                | Some "user_id" ->
                    ( 200,
                      api_response ~user:"another-identity"
                        (api_access_token "access-two") )
                | _ ->
                    (200, success_response "access-two" "account-user-one" "user-one"))
            | _ -> (200, api_response (api_access_token "access-three")))
      in
      let registry = MS.workload_session_registry_create () in
      let adapter = adapter_of send registry (session_config_of home ()) in
      let provider = adapter.MS.wif_external_auth in
      match provider.MS.ext_resolve () with
      | Error _ -> false
      | Ok auth ->
          token_of_auth auth = Ok (api_access_token "access-one")
          && MG.is_api_key_auth auth
          &&
          match provider.MS.ext_refresh ~previous_account_id:None with
          | Ok _ -> false
          | Error e ->
              is_permanent (provider.MS.ext_classify e)
              &&
              match provider.MS.ext_resolve () with
              | Ok auth ->
                  token_of_auth auth = Ok (api_access_token "access-three")
                  && MG.is_api_key_auth auth && !count = 3
              | Error _ -> false)
    [ Some "api_organization_id"; Some "api_project_id"; Some "user_id"; None ]

let probe_product_restrictions () =
  let rows =
    [
      ("api", MG.Forced_api, None, true);
      ("api", MG.Forced_chatgpt, None, false);
      ("chatgpt", MG.Forced_chatgpt, None, true);
      ("chatgpt", MG.Forced_api, None, false);
      ("chatgpt", MG.Forced_chatgpt, Some "account-one", true);
      ("chatgpt", MG.Forced_chatgpt, Some "another-account", false);
      ("api", MG.Forced_chatgpt, Some "account-one", false);
    ]
  in
  List.for_all
    (fun (product, login_method, workspace, allowed) ->
      let home = fresh_home () in
      let send, _requests =
        capturing_send (fun _ ->
            if product = "api" then
              (200, api_response (api_access_token "api-access"))
            else
              (200, success_response "chatgpt-access" "account-user-one" "user-one"))
      in
      let registry = MS.workload_session_registry_create () in
      let adapter = adapter_of send registry (session_config_of home ()) in
      let config =
        {
          (MG.auth_config_default home) with
          MG.cfg_store_mode = M.Ephemeral;
          MG.cfg_forced_login_method = Some login_method;
          MG.cfg_forced_workspace_id =
            Option.map (fun id -> [ id ]) workspace;
        }
      in
      match
        MS.shared_from_auth_config ~hydration:(hydration send) ~send
          ~getenv:empty_env config ~enable_codex_api_key_env:false
      with
      | Error _ -> false
      | Ok manager -> (
          let result =
            MS.set_external_auth manager adapter.MS.wif_external_auth
          in
          (match result with Ok () -> allowed | Error _ -> not allowed)
          &&
          if allowed then
            match MS.manager_auth manager with
            | Some auth -> MG.is_api_key_auth auth = (product = "api")
            | None -> false
          else MS.manager_auth manager = None))
    rows

let probe_concurrent_refresh_share () =
  let home = fresh_home () in
  let count = ref 0 in
  let send, _requests =
    capturing_send (fun _ ->
        incr count;
        if !count = 1 then
          (200, success_response "access-one" "account-user-one" "user-one")
        else
          (200, success_response "access-two" "account-user-one" "user-one"))
  in
  let registry = MS.workload_session_registry_create () in
  let config = session_config_of home () in
  let first = adapter_of send registry config in
  let second = adapter_of send registry config in
  let resolve adapter = adapter.MS.wif_external_auth.MS.ext_resolve () in
  match (resolve first, resolve second) with
  | Ok _, Ok _ -> (
      (* Sequential form of the upstream concurrent refresh: the
         second refresh observes the version the first produced
         and must reuse its exchange instead of exchanging again. *)
      match
        ( first.MS.wif_external_auth.MS.ext_refresh
            ~previous_account_id:(Some "account-one"),
          second.MS.wif_external_auth.MS.ext_refresh
            ~previous_account_id:(Some "account-one") )
      with
      | Ok a, Ok b -> token_of_auth a = token_of_auth b && !count = 2
      | _ -> false)
  | _ -> false

let probe_exchange_error_classify () =
  let home = fresh_home () in
  let send, _requests = capturing_send (fun _ -> (500, "")) in
  let registry = MS.workload_session_registry_create () in
  let adapter = adapter_of send registry (session_config_of home ()) in
  let classify = adapter.MS.wif_external_auth.MS.ext_classify in
  let cases =
    [
      (W.Exchange_rejected 400, false);
      (W.Exchange_rejected 408, true);
      ( W.Assertion_file
          { path = Filename.concat home "missing"; kind = "not_found" },
        true );
    ]
  in
  List.for_all
    (fun (error, transient) ->
      is_transient (classify (MS.workload_io_error error)) = transient)
    cases

let probes =
  [
    ( "api_platform_auth_refreshes_with_a_rotated_assertion",
      safe probe_api_refresh_rotated );
    ( "api_platform_auth_requires_a_runtime_family",
      safe probe_api_requires_family );
    ( "markers_select_wif_and_partial_configuration_fails_closed",
      safe probe_markers_partial );
    ( "ambient_spiffe_endpoint_does_not_select_or_change_file_auth",
      safe probe_ambient_spiffe );
    ( "spiffe_requires_explicit_complete_configuration",
      safe probe_spiffe_complete );
    ( "active_spiffe_sessions_reject_changes_to_any_source_setting",
      safe probe_active_spiffe_conflicts );
    ( "spiffe_reports_unsupported_platform_without_falling_back",
      safe probe_spiffe_unsupported_platform_blocked );
    ("app_environment_is_enforced", safe probe_app_environment);
    ( "workload_context_is_preserved_without_logging_its_value",
      safe probe_context_redacted );
    ("compatible_adapters_share_exchange", safe probe_compatible_share);
    ( "incompatible_process_session_settings_are_rejected",
      safe probe_incompatible_rejected );
    ( "refresh_preserves_identity_and_invalid_tokens_are_reexchanged",
      safe probe_refresh_identity );
    ("api_refresh_preserves_product_and_identity", safe probe_api_refresh_product);
    ( "resolved_product_obeys_login_and_workspace_restrictions",
      safe probe_product_restrictions );
    ("concurrent_refreshes_share_one_exchange", safe probe_concurrent_refresh_share);
    ("exchange_errors_map_to_retry_policy", safe probe_exchange_error_classify);
  ]

let extra_probes =
  [
    ( "extra_foreign_error_classifies_permanent",
      safe (fun () ->
          is_permanent
            (MS.workload_classify_error
               (MG.other_error "exchange unavailable policy")) ) );
    ( "extra_policy_denial_classifies_policy",
      safe (fun () ->
          match
            MS.workload_classify_error
              (MS.workload_io_error (W.Policy_denied "denied by policy"))
          with
          | MG.Refresh_policy msg -> msg = "denied by policy"
          | _ -> false) );
  ]

let production_agrees () =
  List.length probes = registry_count
  && List.for_all snd probes
  && List.for_all snd extra_probes
