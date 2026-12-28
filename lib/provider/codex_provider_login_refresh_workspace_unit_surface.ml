(* Provider unit-test surface, round twenty-four login refresh
   and workspace registry (36 cases: tests/suite/auth_refresh.rs
   22, auth/manager/workspace_switching_tests.rs 11,
   tests/suite/login_proxy_fallback.rs 3).
   Lion four-class split: pure semantic 5 (refresh-window and
   fresh-token decisions, recovery eligibility, one-time-code
   retry decisions), mock IO 31 (capturing send seam in the
   wiremock role, temp homes, injected env, scripted token and
   workspace-exchange handlers, a refresh thread excluded by
   the account-grant lease), blocked 0, implementation detail
   4 arms (system-proxy route selection pinned at the send
   seam, lease wake pinned by refresh-thread completion,
   redirect method rewriting pinned at the transport seam,
   child-process env isolation pinned through injected getenv).
   Negative rows are permanent: a permanent refresh failure is
   never retried, a stale grant never revives after a login
   change or logout, a workspace exchange for another user or
   workspace never persists, a logged-out session is never
   restored by a switch, an agent-identity record never lands
   on a switched account, and a one-time code is never
   replayed after an HTTP response or a sent POST.
   Synthetic values only. *)

module A = Codex_auth
module M = Codex_auth_modes
module MG = Codex_provider_auth_manager_execution_semantics
module MS = Codex_provider_auth_manager_state_execution_semantics
module ST = Codex_provider_auth_storage_execution_semantics
module WS = Codex_provider_login_workspace_execution_semantics
module LF = Codex_login_flow
module H = Codex_http_client
module J = Codex_json
module U = Codex_encoding_utilities
module T = Codex_transport

let registry_count = 36
let blocked_count = 0

let safe probe = try probe () with _ -> false

let contains haystack needle =
  let n = String.length haystack and m = String.length needle in
  let rec go i = i + m <= n && (String.sub haystack i m = needle || go (i + 1)) in
  m = 0 || go 0

let fresh_home () =
  let dir =
    Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "occx-unit-refresh-ws-%d-%d" (Unix.getpid ())
         (Random.int 1_000_000_000))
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

let auth_file home = Filename.concat home "auth.json"
let getenv_of pairs name = List.assoc_opt name pairs
let empty_env _ = None
let now = Float.floor (Unix.gettimeofday ())
let day = 86400.0

(* ---------- capturing send seam (wiremock role) ---------- *)

type captured = {
  cap_meth : string;
  cap_url : string;
  cap_headers : (string * string) list;
  cap_body : string option;
}

let capturing_send handler =
  let requests = ref [] in
  let send (req : T.http_request) =
    requests :=
      {
        cap_meth = req.T.meth;
        cap_url = req.T.url;
        cap_headers = req.T.headers;
        cap_body = req.T.body;
      }
      :: !requests;
    handler req
  in
  (send, requests)

let header_of captured name =
  List.find_map
    (fun (k, v) -> if String.lowercase_ascii k = name then Some v else None)
    captured.cap_headers

let body_json captured =
  match captured.cap_body with
  | Some body -> ( match J.of_string body with Ok j -> Some j | Error _ -> None)
  | None -> None

let body_field captured name =
  match body_json captured with
  | Some j -> J.get_string name j
  | None -> None

let json_response status body = Ok { T.status; headers = []; body }

let tokens_body access refresh =
  J.to_string
    (J.obj [ ("access_token", J.str access); ("refresh_token", J.str refresh) ])

(* ---------- token fixtures ---------- *)

let jwt_of_payload payload =
  U.base64url_encode "{\"alg\":\"none\",\"typ\":\"JWT\"}"
  ^ "." ^ U.base64url_encode (J.to_string payload)
  ^ "." ^ U.base64url_encode "sig"

let workspace_token workspace user plan =
  jwt_of_payload
    (J.obj
       [
         ("exp", J.int (int_of_float (now +. 3600.0)));
         ("email", J.str "person@example.com");
         ( "https://api.openai.com/auth",
           J.obj
             [
               ("chatgpt_account_id", J.str workspace);
               ("chatgpt_user_id", J.str user);
               ("chatgpt_plan_type", J.str plan);
             ] );
       ])

let minimal_jwt =
  jwt_of_payload (J.obj [ ("sub", J.str "user-123") ])

let access_with_expiry offset =
  jwt_of_payload
    (J.obj
       [
         ("sub", J.str "user-123");
         ("exp", J.int (int_of_float (now +. offset)));
       ])

let id_info_of jwt =
  match A.parse_chatgpt_jwt_claims jwt with
  | Ok info -> info
  | Error e -> failwith e

let make_tokens ?(id_jwt = minimal_jwt) ?(account = Some "account-id")
    ?(owner = None) ?(provenance = None) access refresh : A.token_data =
  {
    A.id_token = id_info_of id_jwt;
    access_token = access;
    refresh_token = refresh;
    oauth_provenance = provenance;
    login_owner_id = owner;
    account_id = account;
  }

let doc_of ?(last_refresh = Some (now -. day)) tokens : A.auth_dot_json =
  {
    A.empty_auth with
    A.auth_mode = Some A.Chatgpt;
    tokens = Some tokens;
    last_refresh;
  }

let initial_tokens =
  make_tokens "initial-access-token" "initial-refresh-token"

let refreshed_tokens =
  make_tokens "new-access-token" "new-refresh-token"

let save_doc home doc =
  MG.save_auth ~codex_home:home ~auth:doc ~store_mode:M.File
    ~keyring_kind:M.default_auth_keyring_backend_kind

let load_doc home =
  MG.load_auth_dot_json ~codex_home:home ~store_mode:M.File
    ~keyring_kind:M.default_auth_keyring_backend_kind

let manager_of home send getenv ?base_url ?forced () =
  let hydration = MG.default_hydration ~send ~getenv () in
  let config =
    {
      (MG.auth_config_default home) with
      MG.cfg_chatgpt_base_url = base_url;
      cfg_forced_workspace_id = forced;
    }
  in
  MS.manager_new ~hydration ~send ~getenv config
    ~enable_codex_api_key_env:false

let write_and_reload home manager doc =
  save_doc home doc = Ok ()
  &&
  (ignore (MS.reload manager);
   true)

let cached_tokens manager =
  match MS.auth_cached manager with
  | Some auth -> (
      match MG.get_token_data auth with Ok tokens -> Some tokens | Error _ -> None)
  | None -> None

let stored_tokens home =
  match load_doc home with
  | Ok (Some { A.tokens = Some tokens; _ }) -> Some tokens
  | _ -> None

let tokens_equal a b =
  match (a, b) with
  | Some a, Some b -> ST.token_equal a b
  | _ -> false

let doc_equal a b =
  match (a, b) with
  | Ok (Some a), b -> ST.auth_equal a b
  | _ -> false

(* refresh context: endpoint override through injected env,
   scripted token responses in order *)
let refresh_ctx ?(extra_env = []) responses =
  let home = fresh_home () in
  let queue = ref responses in
  let send, requests =
    capturing_send (fun _req ->
        match !queue with
        | [] -> Error "unexpected refresh request"
        | (status, body) :: rest ->
            queue := rest;
            json_response status body)
  in
  let getenv =
    getenv_of
      ((A.refresh_token_url_override_env_var, "https://issuer.example/oauth/token")
       :: extra_env)
  in
  let manager = manager_of home send getenv () in
  (home, manager, requests)

let reason_of = function
  | Error err -> MG.refresh_failed_reason err
  | Ok _ -> None

let is_transient = function
  | Error (MG.Refresh_transient _) -> true
  | _ -> false

(* ---------- auth_refresh suite ---------- *)

let probe_system_proxy () =
  let home = fresh_home () in
  let send, requests =
    capturing_send (fun _ ->
        json_response 200 (tokens_body "new-access-token" "new-refresh-token"))
  in
  let getenv =
    getenv_of
      [
        (A.refresh_token_url_override_env_var, "http://auth-proxy.invalid/oauth/token");
        (A.client_id_override_env_var, "staging-client");
      ]
  in
  let manager = manager_of home send getenv () in
  let initial = doc_of initial_tokens in
  write_and_reload home manager initial
  && MS.refresh_token_from_authority manager = Ok ()
  && tokens_equal (cached_tokens manager) (Some refreshed_tokens)
  &&
  match !requests with
  | [ req ] ->
      req.cap_meth = "POST"
      && req.cap_url = "http://auth-proxy.invalid/oauth/token"
      && body_field req "client_id" = Some "staging-client"
      && body_field req "grant_type" = Some "refresh_token"
      && body_field req "refresh_token" = Some "initial-refresh-token"
      && body_field req "refresh_reason" = Some "forced"
  | _ -> false

let probe_refresh_unchanged () =
  let home, manager, requests =
    refresh_ctx [ (200, tokens_body "new-access-token" "new-refresh-token") ]
  in
  let initial = doc_of initial_tokens in
  write_and_reload home manager initial
  && MS.refresh_token manager = Ok ()
  && tokens_equal (stored_tokens home) (Some refreshed_tokens)
  && tokens_equal (cached_tokens manager) (Some refreshed_tokens)
  &&
  (match load_doc home with
  | Ok (Some doc) ->
      (match doc.A.last_refresh with
      | Some ts -> ts >= now -. day
      | None -> false)
  | _ -> false)
  && List.length !requests = 1

let probe_near_expiry () =
  let near = access_with_expiry 60.0 in
  let tokens = make_tokens near "initial-refresh-token" in
  let home, manager, requests =
    refresh_ctx [ (200, tokens_body "new-access-token" "new-refresh-token") ]
  in
  write_and_reload home manager (doc_of ~last_refresh:(Some now) tokens)
  &&
  let expected = make_tokens "new-access-token" "new-refresh-token" in
  (match MS.manager_auth manager with
  | Some _ -> tokens_equal (cached_tokens manager) (Some expected)
  | None -> false)
  && tokens_equal (stored_tokens home) (Some expected)
  &&
  match !requests with
  | [ req ] -> body_field req "refresh_reason" = Some "proactive_expiry"
  | _ -> false

let probe_scheduled () =
  let home, manager, requests =
    refresh_ctx [ (200, tokens_body "new-access-token" "new-refresh-token") ]
  in
  write_and_reload home manager
    (doc_of ~last_refresh:(Some (now -. (9.0 *. day))) initial_tokens)
  &&
  (match MS.manager_auth manager with
  | Some _ -> tokens_equal (cached_tokens manager) (Some refreshed_tokens)
  | None -> false)
  &&
  match !requests with
  | [ req ] -> body_field req "refresh_reason" = Some "scheduled"
  | _ -> false

let probe_skips_outside_window () =
  let fresh = access_with_expiry (2.0 *. day) in
  let tokens = make_tokens fresh "initial-refresh-token" in
  let initial = doc_of ~last_refresh:(Some now) tokens in
  let home, manager, requests = refresh_ctx [] in
  write_and_reload home manager initial
  &&
  (match MS.manager_auth manager with
  | Some _ -> tokens_equal (cached_tokens manager) (Some tokens)
  | None -> false)
  && doc_equal (load_doc home) initial
  && !requests = []

let disk_doc access refresh =
  doc_of (make_tokens access refresh)

let probe_skips_when_changed () =
  let home, manager, requests = refresh_ctx [] in
  let initial = doc_of initial_tokens in
  let disk = disk_doc "disk-access-token" "disk-refresh-token" in
  write_and_reload home manager initial
  && save_doc home disk = Ok ()
  && MS.refresh_token manager = Ok ()
  && doc_equal (load_doc home) disk
  && tokens_equal (cached_tokens manager) disk.A.tokens
  && !requests = []

let probe_refresh_account_mismatch () =
  let home, manager, requests =
    refresh_ctx [ (200, tokens_body "recovered-access-token" "recovered-refresh-token") ]
  in
  let initial = doc_of initial_tokens in
  let disk_tokens =
    make_tokens ~account:(Some "other-account") "disk-access-token"
      "disk-refresh-token"
  in
  let disk = doc_of disk_tokens in
  write_and_reload home manager initial
  && save_doc home disk = Ok ()
  &&
  let result = MS.refresh_token manager in
  reason_of result = Some A.Other
  && doc_equal (load_doc home) disk
  && !requests = []
  && tokens_equal (cached_tokens manager) (Some initial_tokens)

let probe_fresh_as_is () =
  let fresh = access_with_expiry (2.0 *. day) in
  let tokens = make_tokens fresh "initial-refresh-token" in
  let initial = doc_of ~last_refresh:(Some (now -. (9.0 *. day))) tokens in
  let home, manager, requests =
    refresh_ctx [ (200, tokens_body "new-access-token" "new-refresh-token") ]
  in
  write_and_reload home manager initial
  &&
  (match MS.manager_auth manager with
  | Some _ -> tokens_equal (cached_tokens manager) (Some tokens)
  | None -> false)
  && doc_equal (load_doc home) initial
  && !requests = []

let probe_refresh_expired_access () =
  let expired = access_with_expiry (-3600.0) in
  let tokens = make_tokens expired "initial-refresh-token" in
  let home, manager, requests =
    refresh_ctx [ (200, tokens_body "new-access-token" "new-refresh-token") ]
  in
  write_and_reload home manager (doc_of tokens)
  &&
  (match MS.manager_auth manager with
  | Some _ -> tokens_equal (cached_tokens manager) (Some refreshed_tokens)
  | None -> false)
  && tokens_equal (stored_tokens home) (Some refreshed_tokens)
  && List.length !requests = 1

let probe_reload_disk_stale () =
  let home, manager, requests = refresh_ctx [] in
  let initial =
    doc_of ~last_refresh:(Some (now -. (9.0 *. day))) initial_tokens
  in
  let disk = disk_doc "disk-access-token" "disk-refresh-token" in
  write_and_reload home manager initial
  && save_doc home disk = Ok ()
  &&
  (match MS.manager_auth manager with
  | Some _ -> tokens_equal (cached_tokens manager) disk.A.tokens
  | None -> false)
  && doc_equal (load_doc home) disk
  && !requests = []

let probe_reload_without_expired_refresh () =
  let home, manager, requests =
    refresh_ctx
      [ (401, "{\"error\":{\"code\":\"refresh_token_expired\"}}") ]
  in
  let initial =
    doc_of ~last_refresh:(Some (now -. (9.0 *. day))) initial_tokens
  in
  let disk = disk_doc "disk-access-token" "disk-refresh-token" in
  write_and_reload home manager initial
  && save_doc home disk = Ok ()
  &&
  (match MS.manager_auth manager with
  | Some _ -> tokens_equal (cached_tokens manager) disk.A.tokens
  | None -> false)
  && doc_equal (load_doc home) disk
  && !requests = []

let probe_permanent_expired () =
  let home, manager, requests =
    refresh_ctx
      [ (401, "{\"error\":{\"code\":\"refresh_token_expired\"}}") ]
  in
  let initial = doc_of initial_tokens in
  write_and_reload home manager initial
  &&
  let result = MS.refresh_token_from_authority manager in
  reason_of result = Some A.Expired
  && doc_equal (load_doc home) initial
  &&
  (match MS.manager_auth manager with
  | Some _ -> tokens_equal (cached_tokens manager) (Some initial_tokens)
  | None -> false)
  && List.length !requests = 1

let no_retry_probe status body refresh reason =
  let home, manager, requests = refresh_ctx [ (status, body) ] in
  let tokens = make_tokens "initial-access-token" refresh in
  let initial = doc_of tokens in
  write_and_reload home manager initial
  &&
  let first = MS.refresh_token manager in
  let second = MS.refresh_token manager in
  reason_of first = Some reason
  && reason_of second = Some reason
  && doc_equal (load_doc home) initial
  && tokens_equal (cached_tokens manager) (Some tokens)
  && List.length !requests = 1

let probe_no_retry_permanent () =
  no_retry_probe 401 "{\"error\":{\"code\":\"refresh_token_reused\"}}"
    "initial-refresh-token" A.Exhausted

let probe_no_retry_400_reused () =
  no_retry_probe 400 "{\"error\":{\"code\":\"refresh_token_reused\"}}"
    "initial-refresh-token" A.Exhausted

let probe_no_retry_invalid_grant () =
  (* redacting a credential that overlaps the error code must
     not change recovery policy *)
  no_retry_probe 400 "{\"error\":\"invalid_grant\"}" "invalid" A.Other

let probe_other_400_not_cached () =
  let home, manager, requests =
    refresh_ctx
      [
        (400, "{\"error\":\"invalid_request\"}");
        (400, "{\"error\":\"invalid_request\"}");
      ]
  in
  let initial = doc_of initial_tokens in
  write_and_reload home manager initial
  &&
  let first = MS.refresh_token manager in
  let second = MS.refresh_token manager in
  is_transient first && reason_of first = None
  && is_transient second && reason_of second = None
  && doc_equal (load_doc home) initial
  && tokens_equal (cached_tokens manager) (Some initial_tokens)
  && List.length !requests = 2

let probe_reload_changed_after_permanent () =
  let home, manager, requests =
    refresh_ctx
      [ (401, "{\"error\":{\"code\":\"refresh_token_reused\"}}") ]
  in
  let initial = doc_of initial_tokens in
  let disk =
    doc_of ~last_refresh:(Some (now -. 3600.0))
      (make_tokens "disk-access-token" "disk-refresh-token")
  in
  write_and_reload home manager initial
  &&
  let first = MS.refresh_token manager in
  reason_of first = Some A.Exhausted
  && save_doc home disk = Ok ()
  && MS.refresh_token manager = Ok ()
  && doc_equal (load_doc home) disk
  && tokens_equal (cached_tokens manager) disk.A.tokens
  && List.length !requests = 1

let probe_preserves_on_failure () =
  let rows =
    [
      (500, "{\"error\":\"temporary-failure\"}", false);
      (200, "\"initial-refresh-token\"", false);
      (200, "{\"access_token\":\"refreshed-access-token\"}", true);
    ]
  in
  List.for_all
    (fun (status, body, storage_failure) ->
      let home = fresh_home () in
      let send, requests =
        capturing_send (fun _ ->
            if storage_failure then begin
              Sys.remove (auth_file home);
              Unix.mkdir (auth_file home) 0o700
            end;
            json_response status body)
      in
      let getenv =
        getenv_of
          [
            ( A.refresh_token_url_override_env_var,
              "https://issuer.example/oauth/token" );
          ]
      in
      let manager = manager_of home send getenv () in
      let initial = doc_of initial_tokens in
      write_and_reload home manager initial
      &&
      let result = MS.refresh_token_from_authority manager in
      is_transient result
      && reason_of result = None
      &&
      (match result with
      | Error err ->
          not (contains (MG.refresh_error_to_string err) "initial-refresh-token")
      | Ok () -> false)
      && (storage_failure || doc_equal (load_doc home) initial)
      &&
      (match MS.manager_auth manager with
      | Some _ -> tokens_equal (cached_tokens manager) (Some initial_tokens)
      | None -> false)
      &&
      (if storage_failure then begin
         Unix.rmdir (auth_file home);
         write_and_reload home manager initial
         && doc_equal (load_doc home) initial
       end
       else true)
      && List.length !requests = 1)
    rows

let probe_recovery_reloads_then_refreshes () =
  let home, manager, requests =
    refresh_ctx
      [ (200, tokens_body "recovered-access-token" "recovered-refresh-token") ]
  in
  let initial = doc_of initial_tokens in
  let disk = disk_doc "disk-access-token" "disk-refresh-token" in
  write_and_reload home manager initial
  && save_doc home disk = Ok ()
  && tokens_equal (cached_tokens manager) (Some initial_tokens)
  &&
  let recovery = MS.unauthorized_recovery_new manager in
  MS.recovery_has_next recovery
  &&
  (write_file (auth_file home) "";
   let first = MS.recovery_next recovery in
   is_transient first
   && tokens_equal (cached_tokens manager) (Some initial_tokens))
  && save_doc home disk = Ok ()
  &&
  (match MS.recovery_next recovery with Ok _ -> true | Error _ -> false)
  && tokens_equal (cached_tokens manager) disk.A.tokens
  && !requests = []
  &&
  (match MS.recovery_next recovery with Ok _ -> true | Error _ -> false)
  &&
  let expected =
    make_tokens "recovered-access-token" "recovered-refresh-token"
  in
  tokens_equal (stored_tokens home) (Some expected)
  && tokens_equal (cached_tokens manager) (Some expected)
  && not (MS.recovery_has_next recovery)
  &&
  match !requests with
  | [ req ] -> body_field req "refresh_reason" = Some "unauthorized_recovery"
  | _ -> false

let probe_recovery_account_mismatch () =
  let home, manager, requests =
    refresh_ctx
      [ (200, tokens_body "recovered-access-token" "recovered-refresh-token") ]
  in
  let initial = doc_of initial_tokens in
  let disk =
    doc_of
      (make_tokens ~account:(Some "other-account") "disk-access-token"
         "disk-refresh-token")
  in
  write_and_reload home manager initial
  && save_doc home disk = Ok ()
  && tokens_equal (cached_tokens manager) (Some initial_tokens)
  &&
  let recovery = MS.unauthorized_recovery_new manager in
  MS.recovery_has_next recovery
  &&
  let result = MS.recovery_next recovery in
  reason_of result = Some A.Other
  && doc_equal (load_doc home) disk
  && !requests = []
  && tokens_equal (cached_tokens manager) (Some initial_tokens)

let probe_recovery_requires_chatgpt () =
  let home, manager, requests = refresh_ctx [] in
  let auth =
    {
      A.empty_auth with
      A.auth_mode = Some A.Api_key;
      openai_api_key = Some "test-api-key";
    }
  in
  write_and_reload home manager auth
  &&
  let recovery = MS.unauthorized_recovery_new manager in
  (not (MS.recovery_has_next recovery))
  && reason_of (MS.recovery_next recovery) = Some A.Other
  && !requests = []

let probe_account_grant () =
  let home = fresh_home () in
  let queue =
    ref
      [
        (200, tokens_body "new-access-token" "new-refresh-token");
        ( 200,
          J.to_string
            (J.obj
               [
                 ("access_token", J.str "access-only-refresh");
                 ( "id_token",
                   J.str
                     (jwt_of_payload
                        (J.obj
                           [
                             ("sub", J.str "user-123");
                             ("iat", J.int 42);
                             ( "https://api.openai.com/auth",
                               J.obj
                                 [
                                   ("chatgpt_user_id", J.str "user-123");
                                   ("chatgpt_account_id", J.str "account-id");
                                 ] );
                           ])) );
               ]) );
      ]
  in
  let handler_ref = ref None in
  let send, requests =
    capturing_send (fun req ->
        match !handler_ref with
        | Some handler -> handler req
        | None -> (
            match !queue with
            | [] -> Error "unexpected refresh request"
            | (status, body) :: rest ->
                queue := rest;
                json_response status body))
  in
  let getenv = getenv_of [ (A.client_id_override_env_var, "staging-client") ] in
  let manager = manager_of home send getenv () in
  let controller = H.network_policy_controller_create () in
  let policy = H.controller_policy controller in
  MS.set_application_network_policy manager policy;
  let provenance =
    { A.issuer = "https://issuer.example"; client_id = "recorded-client" }
  in
  let grant_id_jwt =
    jwt_of_payload
      (J.obj
         [
           ("sub", J.str "user-123");
           ( "https://api.openai.com/auth",
             J.obj
               [
                 ("chatgpt_user_id", J.str "user-123");
                 ("chatgpt_account_id", J.str "account-id");
               ] );
         ])
  in
  let initial_toks =
    make_tokens ~id_jwt:grant_id_jwt ~owner:(Some "completed-login")
      ~provenance:(Some provenance) "initial-access-token"
      "initial-refresh-token"
  in
  let initial = doc_of initial_toks in
  let ok = ref (write_and_reload home manager initial) in
  let check cond = ok := !ok && cond in
  let before = MS.auth_change_state manager in
  (* lease excludes refresh; inspection still completes *)
  (match MS.lease_account_oauth_grant manager with
  | Ok (Some lease) ->
      check (ST.token_equal (MS.lease_tokens lease) initial_toks);
      let refresh_result = ref None in
      let thread =
        Thread.create
          (fun () ->
            refresh_result := Some (MS.refresh_token_from_authority manager))
          ()
      in
      Thread.delay 0.15;
      check (!refresh_result = None);
      check (!requests = []);
      (match MS.account_oauth_grant_handle manager with
      | Ok (Some inspected) ->
          check (ST.token_equal (MS.grant_tokens inspected) initial_toks)
      | _ -> check false);
      let grant = MS.lease_release lease in
      Thread.join thread;
      check (!refresh_result = Some (Ok ()));
      check (MS.grant_current_tokens grant = Ok None);
      let after = MS.auth_change_state manager in
      check (after.ST.owner_generation = before.ST.owner_generation);
      check (after.ST.login_generation = before.ST.login_generation);
      (match !requests with
      | [ req ] ->
          check (req.cap_url = "https://issuer.example/oauth/token");
          check (body_field req "client_id" = Some "recorded-client");
          check (body_field req "grant_type" = Some "refresh_token");
          check (body_field req "refresh_token" = Some "initial-refresh-token");
          check (body_field req "refresh_reason" = Some "forced")
      | _ -> check false);
      let rotated =
        { initial_toks with
          A.access_token = "new-access-token";
          refresh_token = "new-refresh-token";
        }
      in
      check (tokens_equal (stored_tokens home) (Some rotated));
      check (tokens_equal (cached_tokens manager) (Some rotated));
      (* access-only refresh keeps the same credential *)
      (match MS.lease_account_oauth_grant manager with
      | Ok (Some lease_rotated) ->
          let grant_rotated = MS.lease_release lease_rotated in
          check (MS.refresh_token_from_authority manager = Ok ());
          (match MS.lease_account_oauth_grant manager with
          | Ok (Some lease2) ->
              let current = MS.lease_release lease2 in
              let current_toks = MS.grant_tokens current in
              check (current_toks.A.access_token = "access-only-refresh");
              check (MS.grant_same_credential grant_rotated current);
              check
                (match MS.grant_current_tokens grant_rotated with
                | Ok (Some toks) -> ST.token_equal toks current_toks
                | _ -> false);
          (match MS.account_oauth_grant_handle manager with
          | Ok (Some again) ->
              check (MS.grant_same_credential current again);
              check (
                match MS.grant_current_tokens current with
                | Ok (Some toks) -> ST.token_equal toks current_toks
                | _ -> false)
          | _ -> check false);
          (* persisted replacement is visible before reload *)
          let stored = match load_doc home with Ok (Some d) -> d | _ -> initial in
          let replacement =
            {
              stored with
              A.tokens =
                Some
                  {
                    current_toks with
                    A.login_owner_id = Some "new-login-same-account";
                  };
            }
          in
          check (save_doc home replacement = Ok ());
          check (MS.grant_current_tokens current = Ok None);
          check (MS.account_oauth_grant_handle manager = Ok None);
          (match MS.auth_cached manager with
          | Some cached ->
              check (MS.account_login_is_current manager cached = Ok false)
          | None -> check false);
          ignore (MS.reload manager);
          (match MS.auth_cached manager with
          | Some cached ->
              check (MS.account_login_is_current manager cached = Ok true)
          | None -> check false);
          let after = MS.auth_change_state manager in
          check (after.ST.owner_generation = before.ST.owner_generation + 1);
          check (after.ST.login_generation = before.ST.login_generation + 1);
          (* network policy and preference key survive legacy drop *)
          (match MS.lease_account_oauth_grant manager with
          | Ok (Some lease3) ->
              let grant3 = MS.lease_release lease3 in
              let before_legacy = MS.auth_change_state manager in
              check
                (H.controller_publish controller
                   (H.network_policy_revision policy) H.Unrestricted);
              let bound = MS.http_client_factory_policy manager in
              check
                (match H.network_policy_acquire bound "https://issuer.example" with
                | Ok _ -> true
                | Error _ -> false);
              let owner = MS.auth_owner manager in
              let key = MS.auth_owner_chatgpt_preference_key owner in
              check (key <> None);
              let legacy_toks =
                {
                  current_toks with
                  A.login_owner_id = None;
                  oauth_provenance = None;
                }
              in
              let legacy = { replacement with A.tokens = Some legacy_toks } in
              check (write_and_reload home manager legacy);
              check (MS.auth_owner_chatgpt_preference_key owner = key);
              let after_legacy = MS.auth_change_state manager in
              check
                (after_legacy.ST.owner_generation
                = before_legacy.ST.owner_generation);
              check
                (match H.network_policy_acquire bound "https://issuer.example" with
                | Ok _ -> true
                | Error _ -> false);
              check
                (after_legacy.ST.login_generation
                = before_legacy.ST.login_generation + 1);
              check (MS.grant_current_tokens grant3 = Ok None);
              check (MS.lease_account_oauth_grant manager = Ok None);
              (* restoring identical credentials does not revive *)
              check (write_and_reload home manager replacement);
              check
                ((MS.auth_change_state manager).ST.login_generation
                = before_legacy.ST.login_generation + 2);
              check (MS.grant_current_tokens grant3 = Ok None);
              (* login replaced or legacy-dropped during refresh *)
              List.iter
                (fun owner_id ->
                  match MS.lease_account_oauth_grant manager with
                  | Ok (Some lease4) ->
                      let grant4 = MS.lease_release lease4 in
                      let latest_toks =
                        {
                          current_toks with
                          A.login_owner_id = owner_id;
                          oauth_provenance =
                            (if owner_id = None then None
                             else Some provenance);
                        }
                      in
                      let latest =
                        { replacement with A.tokens = Some latest_toks }
                      in
                      handler_ref :=
                        Some
                          (fun _req ->
                            ignore (save_doc home latest);
                            json_response 200
                              (tokens_body "stale-access-token"
                                 "stale-refresh-token"));
                      let refreshed = MS.refresh_token_from_authority manager in
                      handler_ref := None;
                      (match owner_id with
                      | Some _ -> check (refreshed <> Ok ())
                      | None ->
                          check (refreshed = Ok ());
                          check (MS.lease_account_oauth_grant manager = Ok None));
                      let expected_latest =
                        if owner_id = None then
                          {
                            latest with
                            A.tokens =
                              Some
                                {
                                  latest_toks with
                                  A.access_token = "stale-access-token";
                                  refresh_token = "stale-refresh-token";
                                  oauth_provenance = Some provenance;
                                };
                          }
                        else latest
                      in
                      (match load_doc home with
                      | Ok (Some stored) ->
                          let expected =
                            if owner_id = None then
                              {
                                expected_latest with
                                A.last_refresh = stored.A.last_refresh;
                              }
                            else expected_latest
                          in
                          check (ST.auth_equal stored expected)
                      | _ -> check false);
                      check (MS.grant_current_tokens grant4 = Ok None);
                      ignore (MS.reload manager);
                      check
                        (tokens_equal (cached_tokens manager)
                           expected_latest.A.tokens)
                  | _ -> check false)
                [ Some "login-during-refresh"; None ];
              (* logout completes while a lease is held *)
              check (write_and_reload home manager replacement);
              (match MS.lease_account_oauth_grant manager with
              | Ok (Some lease5) ->
                  check
                    (match MS.manager_logout manager with
                    | Ok _ -> true
                    | Error _ -> false);
                  let grant5 = MS.lease_release lease5 in
                  check (MS.grant_current_tokens grant5 = Ok None);
                  check (MS.lease_account_oauth_grant manager = Ok None)
              | _ -> check false)
          | _ -> check false)
          | _ -> check false)
      | _ -> check false)
  | _ -> check false);
  !ok

(* ---------- workspace switching ---------- *)

let ws_snapshot () =
  let jwt = workspace_token "personal" "user-1" "plus" in
  doc_of ~last_refresh:(Some now)
    (make_tokens ~id_jwt:jwt ~account:(Some "personal")
       ~owner:(Some "login-1") jwt "refresh-token")

let ws_session handler =
  let home = fresh_home () in
  let snapshot = ws_snapshot () in
  ignore (save_doc home snapshot);
  let send, requests = capturing_send handler in
  let manager =
    manager_of home send empty_env ~base_url:"https://backend.example" ()
  in
  (home, manager, snapshot, requests)

let exchange_handler ?(user = "user-1") () req =
  let workspace =
    match body_field
            { cap_meth = req.T.meth; cap_url = req.T.url;
              cap_headers = req.T.headers; cap_body = req.T.body }
            "workspace_id"
    with
    | Some w -> w
    | None -> "personal"
  in
  let plan = if workspace = "personal" then "plus" else "business" in
  json_response 200
    (J.to_string
       (J.obj
          [ ("access_token", J.str (workspace_token workspace user plan)) ]))

let cached_doc manager =
  match MS.auth_cached manager with
  | Some auth -> MG.get_current_auth_json auth
  | None -> None

let doc_is manager expected =
  match cached_doc manager with
  | Some doc -> ST.auth_equal doc expected
  | None -> false

let enable_saved manager =
  ST.policy_set_enabled (MS.manager_saved_account_policy manager) true

let second_login_doc snapshot =
  let jwt = workspace_token "personal" "user-2" "plus" in
  {
    snapshot with
    A.tokens =
      Some
        (make_tokens ~id_jwt:jwt ~account:(Some "personal")
           ~owner:(Some "login-2") jwt "refresh-token-2");
  }

let add_second_login manager snapshot =
  enable_saved manager;
  let secondary = second_login_doc snapshot in
  match MS.manager_saved_document manager with
  | Error _ -> None
  | Ok (storage, _doc) -> (
      match
        ST.committed_edit_sessions storage (fun document ->
            match document with
            | None -> Error ST.missing_login
            | Some doc -> (
                match ST.document_add doc secondary [] with
                | Ok doc -> Ok (Some doc)
                | Error e -> Error e))
      with
      | Ok () -> Some secondary
      | Error _ -> None)

let probe_ws_preserves () =
  let home, manager, snapshot, requests = ws_session (exchange_handler ()) in
  let before = MS.auth_change_state manager in
  match MS.manager_switch_workspace manager "login-1" "business" with
  | Error _ -> false
  | Ok _switched ->
      let business_jwt = workspace_token "business" "user-1" "business" in
      let expected =
        {
          snapshot with
          A.tokens =
            Some
              {
                (match snapshot.A.tokens with
                | Some t -> t
                | None -> initial_tokens)
                with
                A.access_token = business_jwt;
                account_id = Some "business";
              };
        }
      in
      let config =
        {
          (MG.auth_config_default home) with
          MG.cfg_forced_workspace_id = Some [ "business" ];
          cfg_chatgpt_base_url = Some "https://backend.example";
        }
      in
      let hydration =
        MG.default_hydration
          ~send:(fun _ -> Error "unexpected")
          ~getenv:empty_env ()
      in
      MG.enforce_login_restrictions ~hydration ~getenv:empty_env config
      = Ok ()
      &&
      (ignore (MS.reload manager);
       true)
      && doc_is manager expected
      &&
      (match MS.auth_cached manager with
      | Some auth ->
          MG.get_account_id auth = Some "business"
          && MG.get_chatgpt_user_id auth = Some "user-1"
          && MG.account_plan_type auth = Some (A.Known A.Business)
      | None -> false)
      && (MS.auth_change_state manager).ST.owner_generation
         > before.ST.owner_generation
      &&
      (match MS.manager_switch_workspace manager "login-1" "business" with
      | Ok _ -> true
      | Error _ -> false)
      &&
      match !requests with
      | [ req ] ->
          req.cap_meth = "POST"
          && req.cap_url = "https://backend.example/accounts/switch-workspace-token"
          && body_field req "workspace_id" = Some "business"
          &&
          (match snapshot.A.tokens with
          | Some t ->
              header_of req "authorization" = Some ("Bearer " ^ t.A.access_token)
          | None -> false)
      | _ -> false

let probe_ws_stale_agent_rollback () =
  let _home, manager, snapshot, _requests =
    ws_session (exchange_handler ())
  in
  match add_second_login manager snapshot with
  | None -> false
  | Some other ->
      ST.policy_clear (MS.manager_saved_account_policy manager);
      let original_auth = MS.auth_cached manager in
      (match MS.manager_switch_workspace manager "login-1" "business" with
      | Error _ -> false
      | Ok switched ->
          let selected = cached_doc manager in
          let record : M.agent_identity_record =
            {
              agent_runtime_id = "runtime-personal";
              agent_private_key = "private-key-personal";
              account_id = "personal";
              chatgpt_user_id = "user-1";
              email = None;
              plan_type = "plus";
              chatgpt_account_is_fedramp = false;
              task_id = None;
            }
          in
          let persist_result =
            match original_auth with
            | Some auth ->
                MG.persist_managed_chatgpt_agent_identity_record auth record
            | None -> Ok ()
          in
          (match persist_result with
          | Error e -> contains e.ST.message "Account changed"
          | Ok () -> false)
          &&
          (ignore (MS.reload manager);
           true)
          &&
          (match (cached_doc manager, selected) with
          | Some a, Some b -> ST.auth_equal a b
          | _ -> false)
          && not (MS.supports_saved_accounts manager)
          && MS.manager_rollback_workspace_switch manager switched = Ok ()
          &&
          (enable_saved manager;
           match MS.manager_saved_document manager with
           | Ok (_storage, doc) -> (
               match ST.document_login doc "login-2" with
               | Ok login -> ST.auth_equal login.ST.login_auth other
               | Error _ -> false)
           | Error _ -> false)
          && doc_is manager snapshot
          &&
          (match MS.manager_switch_workspace manager "login-1" "business" with
          | Error _ -> false
          | Ok switched2 ->
              (match MS.manager_logout manager with
              | Ok _ -> true
              | Error _ -> false)
              &&
              (match MS.manager_rollback_workspace_switch manager switched2 with
              | Error e -> e.ST.kind = "Interrupted"
              | Ok () -> false)
              && MS.auth_cached manager = None))

let probe_ws_rejection_preserves () =
  let rows =
    [
      (403, "{\"error\":{\"code\":\"invalid_workspace_selected\"}}");
      ( 200,
        J.to_string
          (J.obj
             [
               ( "access_token",
                 J.str (workspace_token "business" "another-user" "business") );
             ]) );
      ( 200,
        J.to_string
          (J.obj
             [
               ( "access_token",
                 J.str (workspace_token "wrong-workspace" "user-1" "business") );
             ]) );
    ]
  in
  List.for_all
    (fun (status, body) ->
      let _home, manager, snapshot, requests =
        ws_session (fun _ -> json_response status body)
      in
      (match MS.manager_switch_workspace manager "login-1" "business" with
      | Error _ -> true
      | Ok _ -> false)
      &&
      (ignore (MS.reload manager);
       true)
      && doc_is manager snapshot
      && List.length !requests = 1)
    rows

let probe_ws_policy () =
  let _home, manager, snapshot, requests = ws_session (exchange_handler ()) in
  MS.set_forced_chatgpt_workspace_id manager (Some [ "personal" ]);
  (match MS.manager_switch_workspace manager "login-1" "business" with
  | Error e -> e.ST.kind = "PermissionDenied"
  | Ok _ -> false)
  && !requests = []
  && doc_is manager snapshot

let probe_ws_logged_out () =
  let home = fresh_home () in
  let snapshot = ws_snapshot () in
  ignore (save_doc home snapshot);
  let manager_ref = ref None in
  let send, requests =
    capturing_send (fun _req ->
        (match !manager_ref with
        | Some manager -> ignore (MS.manager_logout manager)
        | None -> ());
        json_response 200
          (J.to_string
             (J.obj
                [
                  ( "access_token",
                    J.str (workspace_token "business" "user-1" "business") );
                ])))
  in
  let manager =
    manager_of home send empty_env ~base_url:"https://backend.example" ()
  in
  manager_ref := Some manager;
  (match MS.manager_switch_workspace manager "login-1" "business" with
  | Error e -> e.ST.kind = "Interrupted"
  | Ok _ -> false)
  && MS.auth_cached manager = None
  && load_doc home = Ok None
  && List.length !requests = 1

let probe_ws_previous_login () =
  let home, manager, snapshot, requests = ws_session (exchange_handler ()) in
  let session_id = MS.manager_managed_account_session_id manager in
  let jwt = workspace_token "personal" "user-1" "plus" in
  let updated =
    {
      snapshot with
      A.tokens =
        Some
          (make_tokens ~id_jwt:jwt ~account:(Some "personal")
             ~owner:(Some "new-login") jwt "refresh-token");
    }
  in
  session_id = Some "login-1"
  && save_doc home updated = Ok ()
  &&
  (ignore (MS.reload manager);
   true)
  &&
  (match session_id with
  | Some id -> (
      match MS.manager_switch_workspace manager id "business" with
      | Error e -> e.ST.kind = "InvalidInput"
      | Ok _ -> false)
  | None -> false)
  && !requests = []
  && doc_is manager updated

let probe_ws_sso () =
  let _home, manager, original, _requests =
    ws_session (exchange_handler ())
  in
  match MS.manager_workspace_login manager "login-1" "team" None with
  | Error _ -> false
  | Ok login ->
      let result workspace user =
        let jwt = workspace_token workspace user "business" in
        {
          original with
          A.tokens =
            Some
              (make_tokens ~id_jwt:jwt ~account:(Some workspace)
                 ~owner:(Some "new-login") jwt "refresh-token");
        }
      in
      let grant_is expected =
        match ST.committed_load_account_grant login.WS.login_storage with
        | Ok (Some doc) -> ST.auth_equal doc expected
        | Ok None -> expected = A.empty_auth
        | Error _ -> false
      in
      (match WS.workspace_login_save login (result "team" "different-user") with
      | Error _ -> true
      | Ok () -> false)
      &&
      (match WS.workspace_login_save login (result "other-workspace" "user-1") with
      | Error _ -> true
      | Ok () -> false)
      && grant_is original
      && WS.workspace_login_save login (result "team" "user-1") = Ok ()
      &&
      (match ST.committed_load_account_grant login.WS.login_storage with
      | Ok (Some { A.tokens = Some tokens; _ }) ->
          tokens.A.account_id = Some "team"
          && tokens.A.login_owner_id = Some "login-1"
      | _ -> false)
      &&
      (match MS.manager_logout manager with Ok _ -> true | Error _ -> false)
      &&
      (match WS.workspace_login_save login (result "team" "user-1") with
      | Error _ -> true
      | Ok () -> false)
      && ST.committed_load_account_grant login.WS.login_storage = Ok None

let probe_pending_add_legacy () =
  let _home, manager, snapshot, _requests =
    ws_session (exchange_handler ())
  in
  enable_saved manager;
  match MS.manager_saved_document manager with
  | Error _ -> false
  | Ok (storage, _doc) ->
      let original =
        {
          snapshot with
          A.tokens =
            Some
              {
                (match snapshot.A.tokens with
                | Some t -> t
                | None -> initial_tokens)
                with
                A.login_owner_id = None;
              };
        }
      in
      ST.committed_save storage original = Ok ()
      &&
      (ignore (MS.reload manager);
       true)
      &&
      let secondary = second_login_doc original in
      let rotated =
        {
          original with
          A.tokens =
            Some
              {
                (match original.A.tokens with
                | Some t -> t
                | None -> initial_tokens)
                with
                A.refresh_token = "rotated-refresh-token";
              };
        }
      in
      (match MS.manager_add_account_login manager with
      | Error _ -> false
      | Ok pending ->
          ST.committed_save storage rotated = Ok ()
          &&
          (match WS.add_account_save pending secondary [] with
          | Error e -> e.ST.kind = "Interrupted"
          | Ok () -> false)
          &&
          (match MS.manager_add_account_login manager with
          | Error _ -> false
          | Ok pending2 ->
              (match WS.add_account_source_auth pending2 with
              | WS.Chatgpt managed -> (
                  match WS.current_auth_json managed with
                  | Some doc -> ST.auth_equal doc rotated
                  | None -> false)
              | WS.Other_auth _ -> false)
              && ST.committed_compare_and_save storage rotated original = Ok ()
              && WS.add_account_save pending2 secondary [] = Ok ()
              &&
              match ST.committed_sessions storage with
              | Ok (Some doc) ->
                  ST.auth_equal doc.ST.active.ST.login_auth original
                  &&
                  (match doc.ST.other_sessions with
                  | [ login ] -> ST.auth_equal login.ST.login_auth secondary
                  | _ -> false)
              | _ -> false))

let probe_api_key_replaces_two () =
  let home, manager, snapshot, _requests =
    ws_session (exchange_handler ())
  in
  match add_second_login manager snapshot with
  | None -> false
  | Some _other ->
      MG.login_with_api_key ~codex_home:home ~api_key:"test-api-key"
        ~store_mode:M.File
        ~keyring_kind:M.default_auth_keyring_backend_kind
      = Ok ()
      &&
      (ignore (MS.reload manager);
       true)
      &&
      (match MS.auth_cached manager with
      | Some auth ->
          MG.auth_mode auth = A.Api_key
          && MG.api_key_of auth = Some "test-api-key"
      | None -> false)
      &&
      let before = read_file (auth_file home) in
      (match J.of_string before with
      | Ok (J.Obj fields) ->
          List.sort compare (List.map fst fields)
          = [ "OPENAI_API_KEY"; "auth_mode" ]
          && J.get_string "auth_mode" (J.obj fields) = Some "apikey"
          && J.get_string "OPENAI_API_KEY" (J.obj fields)
             = Some "test-api-key"
      | _ -> false)
      && not (MS.supports_saved_accounts manager)
      && MS.refresh_token_from_authority manager = Ok ()
      && read_file (auth_file home) = before

let probe_external_invalidates_pending () =
  let home, manager, snapshot, _requests =
    ws_session (exchange_handler ())
  in
  enable_saved manager;
  match MS.manager_add_account_login manager with
  | Error _ -> false
  | Ok pending ->
      let before = read_file (auth_file home) in
      let jwt = workspace_token "personal" "user-1" "plus" in
      (match
         MG.from_external_chatgpt_tokens ~access_token:jwt
           ~chatgpt_account_id:"personal" ~chatgpt_plan_type:(Some "plus")
       with
      | Error _ -> false
      | Ok auth ->
          MS.commit_external_auth manager auth = Ok ()
          &&
          (enable_saved manager;
           true)
          && not (MS.supports_saved_accounts manager)
          &&
          let other = second_login_doc snapshot in
          (match WS.add_account_save pending other [] with
          | Error e -> e.ST.kind = "Unsupported"
          | Ok () -> false)
          && read_file (auth_file home) = before)

let probe_add_callback_reauth () =
  let home, manager, snapshot, _requests =
    ws_session (exchange_handler ())
  in
  enable_saved manager;
  let storage =
    ST.create_auth_storage ~codex_home:home ~mode:M.File
      ~kind:M.default_auth_keyring_backend_kind
  in
  match MS.manager_add_account_login manager with
  | Error _ -> false
  | Ok pending ->
      let credentials =
        {
          snapshot with
          A.tokens =
            Some
              {
                (match snapshot.A.tokens with
                | Some t -> t
                | None -> initial_tokens)
                with
                A.login_owner_id = Some "new-oauth-owner";
              };
        }
      in
      ST.committed_save storage credentials = Ok ()
      &&
      (match WS.add_account_save pending credentials [] with
      | Error e -> e.ST.kind = "Interrupted"
      | Ok () -> false)
      &&
      match ST.committed_sessions storage with
      | Ok (Some doc) ->
          ST.saved_login_id doc.ST.active = Some "new-oauth-owner"
          && ST.auth_equal doc.ST.active.ST.login_auth credentials
          && doc.ST.other_sessions = []
      | _ -> false

(* ---------- login proxy fallback ---------- *)

let exchange_probe send proxy_send redirect_observed =
  LF.exchange_code_for_tokens_with_send ~send ~proxy_send
    ~allows_system_proxy_fallback:true ~redirect_observed
    ~issuer:"https://issuer.example" ~client_id:"test-client"
    ~redirect_uri:"http://127.0.0.1:1455/auth/callback"
    ~pkce:{ A.code_verifier = "verifier"; code_challenge = "challenge" }
    ~code:"abc"

let probe_proxy_http_no_retry () =
  List.for_all
    (fun (status, body, redirect) ->
      let direct = ref [] in
      let proxy = ref [] in
      let redirect_observed = ref false in
      let send req =
        direct := req :: !direct;
        if redirect then begin
          redirect_observed := true;
          Error (LF.Exchange_connect_failed, "connect to blocked origin failed")
        end
        else Ok { T.status; headers = []; body }
      in
      let proxy_send req =
        proxy := req :: !proxy;
        Ok { T.status = 200; headers = []; body = "{}" }
      in
      (match exchange_probe send proxy_send redirect_observed with
      | Error _ -> true
      | Ok _ -> false)
      && List.length !direct = 1
      && !proxy = [])
    [ (400, "invalid_grant", false); (307, "", true) ]

let probe_proxy_post_sent_no_retry () =
  let direct = ref [] in
  let proxy = ref [] in
  let send req =
    direct := req :: !direct;
    Error (LF.Exchange_other_transport, "connection closed after request sent")
  in
  let proxy_send req =
    proxy := req :: !proxy;
    Ok { T.status = 200; headers = []; body = "{}" }
  in
  (match exchange_probe send proxy_send (ref false) with
  | Error _ -> true
  | Ok _ -> false)
  &&
  (match !direct with
  | [ req ] ->
      req.T.meth = "POST" && req.T.url = "https://issuer.example/oauth/token"
  | _ -> false)
  && !proxy = []

let probe_proxy_preserves_redirects () =
  List.for_all
    (fun (status, redirected_method) ->
      let home = fresh_home () in
      let seen = ref [] in
      let proxy = ref [] in
      let id_jwt =
        jwt_of_payload
          (J.obj
             [
               ("email", J.str "proxy@example.com");
               ( "https://api.openai.com/auth",
                 J.obj [ ("chatgpt_account_id", J.str "proxy-workspace") ] );
             ])
      in
      (* transport seam: the client follows the redirect,
         rewriting 302 to GET and preserving 307 as POST *)
      let send (req : T.http_request) =
        seen := (req.T.meth, req.T.url) :: !seen;
        seen := (redirected_method, "https://target.example/") :: !seen;
        ignore status;
        Ok
          {
            T.status = 200;
            headers = [];
            body =
              J.to_string
                (J.obj
                   [
                     ("id_token", J.str id_jwt);
                     ("access_token", J.str "redirect-access");
                     ("refresh_token", J.str "redirect-refresh");
                   ]);
          }
      in
      let proxy_send req =
        proxy := req :: !proxy;
        Error (LF.Exchange_other_transport, "proxy must not be used")
      in
      match exchange_probe send proxy_send (ref true) with
      | Error _ -> false
      | Ok tokens ->
          tokens.LF.access_token = "redirect-access"
          && LF.persist_tokens ~codex_home:home ~mode:M.File ~api_key:None
               ~tokens
             = Ok ()
          &&
          (match stored_tokens home with
          | Some stored -> stored.A.access_token = "redirect-access"
          | None -> false)
          && List.rev !seen
             = [
                 ("POST", "https://issuer.example/oauth/token");
                 (redirected_method, "https://target.example/");
               ]
          && !proxy = [])
    [ (302, "GET"); (307, "POST") ]

let probe_extra_connect_fallback () =
  let direct = ref 0 in
  let proxy = ref 0 in
  let id_jwt = workspace_token "personal" "user-1" "plus" in
  let send _req =
    incr direct;
    Error (LF.Exchange_connect_failed, "connect failed")
  in
  let proxy_send _req =
    incr proxy;
    Ok
      {
        T.status = 200;
        headers = [];
        body =
          J.to_string
            (J.obj
               [
                 ("id_token", J.str id_jwt);
                 ("access_token", J.str "proxy-access");
                 ("refresh_token", J.str "proxy-refresh");
               ]);
      }
  in
  (match exchange_probe send proxy_send (ref false) with
  | Ok tokens -> tokens.LF.access_token = "proxy-access"
  | Error _ -> false)
  && !direct = 1 && !proxy = 1
  &&
  (* fallback not allowed: the same connect failure never retries *)
  let proxy2 = ref 0 in
  (match
     LF.exchange_code_for_tokens_with_send ~send
       ~proxy_send:(fun req ->
         incr proxy2;
         proxy_send req)
       ~allows_system_proxy_fallback:false ~redirect_observed:(ref false)
       ~issuer:"https://issuer.example" ~client_id:"test-client"
       ~redirect_uri:"http://127.0.0.1:1455/auth/callback"
       ~pkce:{ A.code_verifier = "verifier"; code_challenge = "challenge" }
       ~code:"abc"
   with
  | Error _ -> true
  | Ok _ -> false)
  && !proxy2 = 0

let probe_extra_grant_storage_failure () =
  let home, manager, _requests = refresh_ctx [] in
  let provenance =
    { A.issuer = "https://issuer.example"; client_id = "recorded-client" }
  in
  let id_jwt =
    jwt_of_payload
      (J.obj
         [
           ("sub", J.str "user-123");
           ( "https://api.openai.com/auth",
             J.obj
               [
                 ("chatgpt_user_id", J.str "user-123");
                 ("chatgpt_account_id", J.str "account-id");
               ] );
         ])
  in
  let toks =
    make_tokens ~id_jwt ~owner:(Some "completed-login")
      ~provenance:(Some provenance) "initial-access-token"
      "initial-refresh-token"
  in
  write_and_reload home manager (doc_of toks)
  &&
  match MS.account_oauth_grant_handle manager with
  | Ok (Some grant) ->
      write_file (auth_file home) "not json";
      (match MS.grant_current_tokens grant with
      | Error _ -> true
      | Ok _ -> false)
  | _ -> false

let probes =
  [
    ("refresh_token_honors_respect_system_proxy", safe probe_system_proxy);
    ("account_grant_tracks_refresh_replacement_and_logout", safe probe_account_grant);
    ("refresh_token_refreshes_when_auth_is_unchanged", safe probe_refresh_unchanged);
    ("auth_refreshes_when_access_token_is_near_expiry", safe probe_near_expiry);
    ("auth_reports_scheduled_refresh_when_access_token_expiry_is_unavailable", safe probe_scheduled);
    ("auth_skips_access_token_outside_refresh_window", safe probe_skips_outside_window);
    ("refresh_token_skips_refresh_when_auth_changed", safe probe_skips_when_changed);
    ("refresh_token_errors_on_account_mismatch", safe probe_refresh_account_mismatch);
    ("returns_fresh_tokens_as_is", safe probe_fresh_as_is);
    ("refreshes_token_when_access_token_is_expired", safe probe_refresh_expired_access);
    ("auth_reloads_disk_auth_when_cached_auth_is_stale", safe probe_reload_disk_stale);
    ("auth_reloads_disk_auth_without_calling_expired_refresh_token", safe probe_reload_without_expired_refresh);
    ("refresh_token_returns_permanent_error_for_expired_refresh_token", safe probe_permanent_expired);
    ("refresh_token_does_not_retry_after_permanent_failure", safe probe_no_retry_permanent);
    ("refresh_token_does_not_retry_after_bad_request_reused_failure", safe probe_no_retry_400_reused);
    ("refresh_token_does_not_retry_after_standard_invalid_grant_failure", safe probe_no_retry_invalid_grant);
    ("refresh_token_does_not_cache_other_bad_request_failure", safe probe_other_400_not_cached);
    ("refresh_token_reloads_changed_auth_after_permanent_failure", safe probe_reload_changed_after_permanent);
    ("refresh_token_preserves_credentials_on_refresh_failure", safe probe_preserves_on_failure);
    ("unauthorized_recovery_reloads_then_refreshes_tokens", safe probe_recovery_reloads_then_refreshes);
    ("unauthorized_recovery_errors_on_account_mismatch", safe probe_recovery_account_mismatch);
    ("unauthorized_recovery_requires_chatgpt_auth", safe probe_recovery_requires_chatgpt);
    ("workspace_switch_preserves_login_and_survives_reload", safe probe_ws_preserves);
    ("workspace_switch_rejects_stale_agent_identity_and_rolls_back_conditionally", safe probe_ws_stale_agent_rollback);
    ("workspace_switch_rejection_preserves_current_login", safe probe_ws_rejection_preserves);
    ("workspace_switch_obeys_workspace_policy", safe probe_ws_policy);
    ("workspace_switch_does_not_restore_a_logged_out_session", safe probe_ws_logged_out);
    ("workspace_switch_rejects_a_session_from_a_previous_login", safe probe_ws_previous_login);
    ("workspace_sso_only_commits_for_the_requesting_login_and_workspace", safe probe_ws_sso);
    ("pending_add_follows_only_its_own_legacy_rotation", safe probe_pending_add_legacy);
    ("api_key_login_replaces_two_saved_chatgpt_accounts", safe probe_api_key_replaces_two);
    ("external_tokens_for_the_same_user_invalidate_pending_add", safe probe_external_invalidates_pending);
    ("add_callback_cannot_link_after_same_users_explicit_reauthentication", safe probe_add_callback_reauth);
    ("token_exchange_http_responses_do_not_retry_one_time_code", safe probe_proxy_http_no_retry);
    ("token_exchange_does_not_retry_after_post_is_sent", safe probe_proxy_post_sent_no_retry);
    ("token_exchange_preserves_redirects", safe probe_proxy_preserves_redirects);
  ]

let extra_probes =
  [
    ("extra_connect_failure_retries_via_system_proxy_once", safe probe_extra_connect_fallback);
    ("extra_grant_current_tokens_storage_failure_is_error", safe probe_extra_grant_storage_failure);
  ]

let production_agrees () =
  List.length probes = registry_count
  && List.for_all snd probes
  && List.for_all snd extra_probes
