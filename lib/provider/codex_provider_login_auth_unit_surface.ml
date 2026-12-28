(* Provider unit-test surface, login auth cluster registry.
   Semantic 1:1 pins beyond the 344 cases registered in
   UNIT-TEST-VERDICT.md (denominator 1,254): account_user_id
   (6), bedrock_api_key (6), auth source (7), change_state
   (6 of 7; the captured-credential client-construction case
   is blocked on the http-client network-policy surface),
   and auth storage file/ephemeral/compare-commit (15).
   Lion four-class split: pure semantic 18 (account-user
   identity selection, bedrock debug redaction, source/owner
   generation tables, workload-identity retirement, platform
   WIF source continuity), mock IO 22 (tempdir file storage,
   symlink/hard-link/read-only arms, manager reload/logout/
   external-source sequences over in-process resolvers),
   blocked 1 arm set (network-policy permit revocation arms
   inside the change_state cases: owner-invalidation counts
   pin here, permit enforcement is http-client surface),
   implementation detail 0.  Every probe drives production
   entries (Codex_auth_modes manager state, constructors and
   accessors; Codex_auth file storage and compare-commit)
   with synthetic credentials only.  Negative rows are
   permanent: malformed/unscoped account-user claims yield
   None, a new login never revives a retired source, corrupt
   stored credentials neither leak values nor clear the
   cached identity, and a stale refresh commit never
   overwrites another writer. *)

module A = Codex_auth
module M = Codex_auth_modes
module J = Codex_json
module U = Codex_encoding_utilities

let registry_count = 40

let jwt payload = "e30." ^ U.base64url_encode payload ^ ".c2ln"

let access_token claims =
  jwt ("{\"https://api.openai.com/auth\":" ^ claims ^ "}")

let token_data ~access_token ~account_id =
  {
    A.id_token =
      {
        (A.empty_id_token_info "dummy-id-token") with
        A.chatgpt_user_id = Some "different-id-token-user";
      };
    A.access_token;
    A.refresh_token = "refresh-token";
    A.oauth_provenance = None;
    A.login_owner_id = None;
    A.account_id;
  }

let managed_auth token selected =
  M.Chatgpt_auth (token_data ~access_token:token ~account_id:selected)

let external_auth token workspace =
  M.from_external_chatgpt_tokens ~access_token:token
    ~chatgpt_account_id:workspace ~chatgpt_plan_type:None

let oauth_auth session token_id =
  let claims =
    Printf.sprintf
      "{\"iss\":\"https://auth.openai.com/\",\"session_id\":%S,\
       \"sub\":\"user-a\",\"jti\":%S,\"https://api.openai.com/auth\":\
       {\"user_id\":\"user-a\",\"chatgpt_account_id\":\"workspace-a\"}}"
      session token_id
  in
  external_auth (jwt claims) "workspace-a"

let chatgpt_auth user workspace token_id =
  let claims =
    Printf.sprintf
      "{\"jti\":%S,\"https://api.openai.com/auth\":\
       {\"chatgpt_user_id\":%S}}"
      token_id user
  in
  external_auth (jwt claims) workspace

let must = function Ok value -> value | Error _ -> failwith "probe setup"

let fresh_home () =
  let dir =
    Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "occx-unit-login-auth-%d-%d" (Unix.getpid ())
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

let contains haystack needle =
  let n = String.length needle and h = String.length haystack in
  let rec go i = i + n <= h && (String.sub haystack i n = needle || go (i + 1)) in
  n = 0 || go 0

let api_doc key =
  {
    A.empty_auth with
    A.auth_mode = Some A.Api_key;
    A.openai_api_key = Some key;
  }

let bedrock_doc =
  {
    A.empty_auth with
    A.auth_mode = Some A.Bedrock_api_key;
    A.bedrock_api_key =
      Some { A.api_key = "bedrock-api-key-test"; A.region = "us-east-1" };
  }

let load_doc home = M.load_auth ~codex_home:home ~mode:M.File

let manager_of_home home =
  let manager = M.auth_manager_create ~codex_home:home ~mode:M.File None in
  ignore (M.auth_manager_reload manager);
  manager

(* ---------- account_user_id_tests.rs (6) ---------- *)

let account_user_probes =
  [
    ( "account_user_id_comes_from_the_access_token_without_synthesis",
      let auth =
        managed_auth
          (access_token
             "{\"chatgpt_account_user_id\":\"opaque-membership\",\
              \"chatgpt_account_id\":\"workspace-a\",\
              \"chatgpt_user_id\":\"chatgpt-user\",\"user_id\":\"auth-user\"}")
          (Some "workspace-a")
      in
      M.codex_auth_chatgpt_account_user_id auth = Some "opaque-membership" );
    ( "account_user_id_rejects_missing_malformed_or_unscoped_claims",
      let claims_cases =
        [
          "null";
          "{\"user_id\":\"auth-user\",\"chatgpt_account_id\":\"workspace-a\"}";
          "{\"chatgpt_user_id\":\"chatgpt-user\",\
           \"chatgpt_account_id\":\"workspace-a\"}";
          "{\"chatgpt_account_user_id\":null,\
           \"chatgpt_account_id\":\"workspace-a\"}";
          "{\"chatgpt_account_user_id\":\"\",\
           \"chatgpt_account_id\":\"workspace-a\"}";
          "{\"chatgpt_account_user_id\":\" membership \",\
           \"chatgpt_account_id\":\"workspace-a\"}";
          "{\"chatgpt_account_user_id\":123,\
           \"chatgpt_account_id\":\"workspace-a\"}";
          "{\"chatgpt_account_user_id\":\"membership\"}";
          "{\"chatgpt_account_user_id\":\"membership\",\
           \"chatgpt_account_id\":\"workspace-b\"}";
          "{\"chatgpt_account_user_id\":\"membership\",\
           \"chatgpt_account_id\":123}";
        ]
      in
      List.for_all
        (fun claims ->
          M.codex_auth_chatgpt_account_user_id
            (managed_auth (access_token claims) (Some "workspace-a"))
          = None)
        claims_cases
      &&
      let good =
        access_token
          "{\"chatgpt_account_user_id\":\"membership\",\
           \"chatgpt_account_id\":\"workspace-a\"}"
      in
      List.for_all
        (fun token ->
          M.codex_auth_chatgpt_account_user_id
            (managed_auth token (Some "workspace-a"))
          = None)
        [ "not-a-jwt"; "e30.!.c2ln"; good ^ ".extra" ] );
    ( "account_user_id_requires_a_selected_account",
      let token =
        access_token
          "{\"chatgpt_account_user_id\":\"membership\",\
           \"chatgpt_account_id\":\"workspace-a\"}"
      in
      List.for_all
        (fun selected ->
          M.codex_auth_chatgpt_account_user_id (managed_auth token selected)
          = None)
        [ None; Some ""; Some " workspace-a " ] );
    ( "external_account_user_id_must_match_the_selected_workspace",
      let token =
        access_token
          "{\"chatgpt_account_user_id\":\"membership-a\",\
           \"chatgpt_account_id\":\"workspace-a\"}"
      in
      List.for_all
        (fun (workspace, expected) ->
          match external_auth token workspace with
          | Ok auth -> M.codex_auth_chatgpt_account_user_id auth = expected
          | Error _ -> false)
        [ ("workspace-a", Some "membership-a"); ("workspace-b", None) ] );
    ( "malformed_account_user_id_does_not_break_ordinary_external_auth",
      let token =
        access_token
          "{\"chatgpt_account_user_id\":123,\
           \"chatgpt_account_id\":\"workspace-a\",\
           \"chatgpt_user_id\":\"chatgpt-user\"}"
      in
      match external_auth token "workspace-a" with
      | Ok auth ->
          M.codex_auth_chatgpt_account_user_id auth = None
          && M.codex_auth_chatgpt_user_id auth = Some "chatgpt-user"
          && M.codex_auth_account_id auth = Some "workspace-a"
      | Error _ -> false );
    ( "api_key_and_header_auth_do_not_expose_an_account_user_id",
      M.codex_auth_chatgpt_account_user_id (M.api_key_auth_of_key "test-api-key")
      = None
      && M.codex_auth_chatgpt_account_user_id
           (M.Headers_auth [ ("chatgpt-account-id", "workspace-a") ])
         = None );
  ]

(* ---------- bedrock_api_key_tests.rs (6) ---------- *)

let bedrock_probes =
  [
    ( "bedrock_api_key_debug_redacts_secret",
      let auth =
        { A.api_key = "bedrock-api-key-test"; A.region = "us-east-1" }
      in
      M.bedrock_api_key_auth_debug auth
      = "BedrockApiKeyAuth { api_key: \"<redacted>\", region: \"us-east-1\" }"
      && M.codex_auth_debug (M.Bedrock_api_key_auth auth)
         = "BedrockApiKey(BedrockApiKeyAuth { api_key: \"<redacted>\", \
            region: \"us-east-1\" })" );
    ( "login_with_bedrock_api_key_replaces_openai_auth",
      let home = fresh_home () in
      M.save_auth ~codex_home:home ~mode:M.File (api_doc "sk-test-key") = Ok ()
      && M.login_with_bedrock_api_key ~codex_home:home ~mode:M.File
           ~api_key:"bedrock-api-key-test" ~region:"us-east-1"
         = Ok ()
      && load_doc home = Ok (Some bedrock_doc)
      &&
      let manager = manager_of_home home in
      M.auth_manager_mode manager = Some A.Bedrock_api_key
      && M.auth_manager_cached manager
         = Some
             (M.Bedrock_api_key_auth
                { A.api_key = "bedrock-api-key-test"; A.region = "us-east-1" }) );
    ( "logout_removes_bedrock_auth",
      let home = fresh_home () in
      M.login_with_bedrock_api_key ~codex_home:home ~mode:M.File
        ~api_key:"bedrock-api-key-test" ~region:"us-east-1"
      = Ok ()
      &&
      let manager = manager_of_home home in
      M.auth_manager_logout manager = Ok true
      && load_doc home = Ok None
      && M.auth_manager_cached manager = None );
    ( "access_keys_auth_round_trips_and_logs_out",
      let home = fresh_home () in
      M.login_with_bedrock_access_keys ~codex_home:home ~mode:M.File
        ~access_key_id:"access-key-id" ~secret_access_key:"secret-access-key"
        ~session_token:(Some "session-token")
      = Ok ()
      &&
      let manager = manager_of_home home in
      let expected =
        {
          A.access_key_id = "access-key-id";
          A.secret_access_key = "secret-access-key";
          A.session_token = Some "session-token";
        }
      in
      M.auth_manager_mode manager = Some A.Bedrock_access_keys
      && M.auth_manager_cached manager = Some (M.Bedrock_access_keys_auth expected)
      &&
      let revision = M.auth_manager_change_state manager in
      match load_doc home with
      | Ok (Some stored) ->
          M.save_auth ~codex_home:home ~mode:M.File
            { stored with A.auth_mode = None }
          = Ok ()
          && not (M.auth_manager_reload manager)
          && M.auth_manager_change_state manager = revision
          && M.auth_manager_logout manager = Ok true
          && load_doc home = Ok None
      | _ -> false );
    ( "bedrock_only_auth_storage_creates_primary_auth",
      let home = fresh_home () in
      M.save_auth ~codex_home:home ~mode:M.File
        { bedrock_doc with A.auth_mode = None }
      = Ok ()
      &&
      let manager = manager_of_home home in
      M.auth_manager_mode manager = Some A.Bedrock_api_key
      && M.auth_manager_cached manager
         = Some
             (M.Bedrock_api_key_auth
                { A.api_key = "bedrock-api-key-test"; A.region = "us-east-1" }) );
    ( "login_with_api_key_clears_bedrock_api_key",
      let home = fresh_home () in
      M.login_with_bedrock_api_key ~codex_home:home ~mode:M.File
        ~api_key:"bedrock-api-key-test" ~region:"us-east-1"
      = Ok ()
      && M.login_with_api_key ~codex_home:home ~mode:M.File
           ~api_key:"sk-test-key"
         = Ok ()
      && load_doc home = Ok (Some (api_doc "sk-test-key")) );
  ]

(* ---------- source_tests.rs (7) ---------- *)

let source_probes =
  [
    ( "refreshed_credentials_reuse_the_source_but_a_new_login_does_not",
      let original = must (oauth_auth "login-a" "token-1") in
      let manager = M.auth_manager_create (Some original) in
      match M.auth_manager_change_state_for manager original with
      | None -> false
      | Some initial ->
          ignore
            (M.auth_manager_set_cached_auth manager
               (Some (must (oauth_auth "login-a" "token-2"))));
          (match M.auth_manager_change_state_for manager original with
          | None -> false
          | Some refreshed ->
              initial.M.generation <> refreshed.M.generation
              && initial.M.source_generation = refreshed.M.source_generation)
          && (ignore
                (M.auth_manager_set_cached_auth manager
                   (Some (must (oauth_auth "login-b" "token-3"))));
              M.auth_manager_change_state_for manager original = None)
          && (ignore
                (M.auth_manager_set_cached_auth manager (Some original));
              match M.auth_manager_change_state_for manager original with
              | Some state ->
                  initial.M.source_generation <> state.M.source_generation
              | None -> false) );
    ( "token_rotation_does_not_hide_a_resource_or_workload_change",
      let original = must (oauth_auth "login-a" "token-1") in
      let changed_claims =
        [
          "{\"iss\":\"changed\",\"session_id\":\"login-a\",\
           \"sub\":\"user-a\",\"jti\":\"token-1\",\
           \"https://api.openai.com/auth\":{\"user_id\":\"user-a\",\
           \"chatgpt_account_id\":\"workspace-a\"}}";
          "{\"iss\":\"https://auth.openai.com/\",\"session_id\":\"login-a\",\
           \"sub\":\"changed\",\"jti\":\"token-1\",\
           \"https://api.openai.com/auth\":{\"user_id\":\"user-a\",\
           \"chatgpt_account_id\":\"workspace-a\"}}";
          "{\"iss\":\"https://auth.openai.com/\",\"session_id\":\"login-a\",\
           \"sub\":\"user-a\",\"client_id\":\"changed\",\"jti\":\"token-1\",\
           \"https://api.openai.com/auth\":{\"user_id\":\"user-a\",\
           \"chatgpt_account_id\":\"workspace-a\"}}";
          "{\"iss\":\"https://auth.openai.com/\",\"session_id\":\"login-a\",\
           \"sub\":\"user-a\",\"jti\":\"token-1\",\
           \"https://api.openai.com/auth\":{\"user_id\":\"changed\",\
           \"chatgpt_account_id\":\"workspace-a\"}}";
          "{\"iss\":\"https://auth.openai.com/\",\"session_id\":\"login-a\",\
           \"sub\":\"user-a\",\"jti\":\"token-1\",\
           \"https://api.openai.com/auth\":{\"user_id\":\"user-a\",\
           \"chatgpt_account_id\":\"workspace-a\",\
           \"chatgpt_backing_organization_id\":\"changed\"}}";
          "{\"iss\":\"https://auth.openai.com/\",\"session_id\":\"login-a\",\
           \"sub\":\"user-a\",\"jti\":\"token-1\",\
           \"https://api.openai.com/auth\":{\"user_id\":\"user-a\",\
           \"chatgpt_account_id\":\"workspace-a\",\
           \"wif_federation_rule_id\":\"changed\"}}";
        ]
      in
      List.for_all
        (fun claims ->
          let manager = M.auth_manager_create (Some original) in
          ignore
            (M.auth_manager_set_cached_auth manager
               (Some (must (external_auth (jwt claims) "workspace-a"))));
          M.auth_manager_change_state_for manager original = None)
        changed_claims
      &&
      let manager = M.auth_manager_create (Some original) in
      let token = must (M.codex_auth_get_token original) in
      ignore
        (M.auth_manager_set_cached_auth manager
           (Some (must (external_auth token "workspace-b"))));
      M.auth_manager_change_state_for manager original = None );
    ( "a_sessionless_token_cannot_claim_refresh_continuity",
      let claims jti =
        Printf.sprintf
          "{\"https://api.openai.com/auth\":{\"user_id\":\"user-a\"},\
           \"jti\":%S}"
          jti
      in
      let original = must (external_auth (jwt (claims "one")) "workspace-a") in
      let manager = M.auth_manager_create (Some original) in
      M.auth_manager_change_state_for manager original <> None
      && (ignore
            (M.auth_manager_set_cached_auth manager
               (Some (must (external_auth (jwt (claims "two")) "workspace-a"))));
          M.auth_manager_change_state_for manager original = None) );
    ( "api_key_replacement_and_logout_retire_the_previous_source",
      let key_a = M.api_key_auth_of_key "key-a" in
      let key_b = M.api_key_auth_of_key "key-b" in
      let manager = M.auth_manager_create (Some key_a) in
      match M.auth_manager_change_state_for manager key_a with
      | None -> false
      | Some first ->
          ignore (M.auth_manager_set_cached_auth manager (Some key_a));
          M.auth_manager_change_state_for manager key_a = Some first
          && (ignore (M.auth_manager_set_cached_auth manager (Some key_b));
              M.auth_manager_change_state_for manager key_a = None)
          &&
          (match M.auth_manager_change_state_for manager key_b with
          | None -> false
          | Some second ->
              ignore (M.auth_manager_set_cached_auth manager None);
              M.auth_manager_change_state_for manager key_b = None
              && (ignore (M.auth_manager_set_cached_auth manager (Some key_b));
                  match M.auth_manager_change_state_for manager key_b with
                  | Some state ->
                      second.M.source_generation <> state.M.source_generation
                  | None -> false)) );
    ( "explicit_api_key_never_reloads_an_ambient_credential",
      let home = fresh_home () in
      M.login_with_api_key ~codex_home:home ~mode:M.File
        ~api_key:"ambient-key"
      = Ok ()
      &&
      let manager = M.auth_manager_from_api_key ~codex_home:home "selected-key" in
      List.for_all
        (fun () ->
          ignore (M.auth_manager_reload manager);
          match M.auth_manager_auth manager with
          | Some auth -> M.codex_auth_api_key auth = Some "selected-key"
          | None -> false)
        [ (); () ]
      && manager.M.manager_home = home
      &&
      match load_doc home with
      | Ok (Some stored) -> stored.A.openai_api_key = Some "ambient-key"
      | _ -> false );
    ( "external_source_outage_keeps_cached_credentials_and_identity",
      let initial_auth = must (oauth_auth "login-a" "token-1") in
      let current = ref (Some initial_auth) in
      let resolver () =
        match !current with
        | Some auth -> Ok auth
        | None -> Error "credential source unavailable"
      in
      let manager = M.auth_manager_create (Some initial_auth) in
      M.auth_manager_set_external manager resolver = Ok ()
      &&
      match M.auth_manager_change_state_for manager initial_auth with
      | None -> false
      | Some initial ->
          current := None;
          M.auth_manager_auth manager = Some initial_auth
          && not (M.auth_manager_reload manager)
          && M.auth_manager_change_state_for manager initial_auth = Some initial
          &&
          let refreshed = must (oauth_auth "login-a" "token-2") in
          current := Some refreshed;
          M.auth_manager_auth manager = Some refreshed
          && (match M.auth_manager_change_state_for manager initial_auth with
             | Some state ->
                 initial.M.source_generation = state.M.source_generation
             | None -> false)
          && (M.auth_manager_clear_external manager;
              M.auth_manager_change_state_for manager initial_auth = None)
          && (current := Some initial_auth;
              M.auth_manager_set_external manager resolver = Ok ()
              && match M.auth_manager_change_state_for manager initial_auth with
                 | Some state ->
                     initial.M.source_generation <> state.M.source_generation
                 | None -> false) );
    ( "legacy_identity_persistence_does_not_reload_credentials",
      let home = fresh_home () in
      let original = must (oauth_auth "login-a" "token-1") in
      let replacement = must (oauth_auth "login-b" "token-2") in
      let original_tokens = must (M.codex_auth_token_data original) in
      let replacement_tokens = must (M.codex_auth_token_data replacement) in
      let stored =
        {
          A.empty_auth with
          A.auth_mode = Some A.Chatgpt;
          A.tokens = Some original_tokens;
          A.last_refresh = Some 1700000000.0;
        }
      in
      M.save_auth ~codex_home:home ~mode:M.File stored = Ok ()
      &&
      let manager = manager_of_home home in
      match M.auth_manager_cached manager with
      | None -> false
      | Some captured -> (
          match M.auth_manager_change_state_for manager captured with
          | None -> false
          | Some initial ->
              M.save_auth ~codex_home:home ~mode:M.File
                { stored with A.tokens = Some replacement_tokens }
              = Ok ()
              &&
              let stored_tokens =
                match load_doc home with
                | Ok (Some on_disk) -> on_disk.A.tokens
                | _ -> None
              in
              let record =
                {
                  M.agent_runtime_id = "legacy-runtime";
                  M.agent_private_key = "private-key";
                  M.account_id = "workspace-a";
                  M.chatgpt_user_id = "user-a";
                  M.email = None;
                  M.plan_type = "pro";
                  M.chatgpt_account_is_fedramp = false;
                  M.task_id = Some "legacy-task";
                }
              in
              M.persist_managed_agent_identity_record ~codex_home:home
                ~mode:M.File ~previous:original_tokens record
              = Ok ()
              && M.codex_auth_get_token captured
                 = M.codex_auth_get_token original
              && M.auth_manager_change_state_for manager captured = Some initial
              && (match load_doc home with
                 | Ok (Some on_disk) -> on_disk.A.tokens = stored_tokens
                 | _ -> false)
              && (ignore (M.auth_manager_reload manager);
                  match M.auth_manager_cached manager with
                  | Some reloaded ->
                      M.codex_auth_get_token reloaded
                      = M.codex_auth_get_token replacement
                      && (M.auth_manager_change_state manager).M.source_generation
                         <> initial.M.source_generation
                      && M.auth_manager_change_state_for manager captured = None
                      && M.codex_auth_get_token captured
                         = M.codex_auth_get_token original
                  | None -> false)) );
  ]

(* ---------- change_state_tests.rs (6) ---------- *)

let workload_metadata =
  {
    M.api_organization_id = "organization";
    M.api_project_id = "project";
    M.api_user_id = "service-account";
  }

let change_state_probes =
  [
    ( "chatgpt_preference_key_survives_refresh_but_is_bound_to_user_and_workspace",
      let key user workspace token_id =
        let auth = must (chatgpt_auth user workspace token_id) in
        let manager = M.auth_manager_create (Some auth) in
        match M.auth_manager_owner_generation_for manager auth with
        | Some owner ->
            M.auth_manager_chatgpt_preference_key manager
              ~owner_generation:owner
        | None -> None
      in
      let original = key "alice" "team-a" "token-1" in
      original <> None
      && original = key "alice" "team-a" "token-2"
      && original <> key "bob" "team-a" "token-1"
      && original <> key "alice" "team-b" "token-1"
      && key "" "team-a" "token-1" = None );
    ( "auth_owner_generation_distinguishes_refreshes_from_identity_changes",
      let initial = must (chatgpt_auth "user-a" "workspace-a" "token-1") in
      let sequence =
        [
          (Some initial, 1L, 1L);
          (Some initial, 1L, 1L);
          (Some (must (chatgpt_auth "user-a" "workspace-a" "token-2")), 2L, 1L);
          (Some (must (chatgpt_auth "user-b" "workspace-a" "token-3")), 3L, 2L);
          (Some (must (chatgpt_auth "user-b" "workspace-b" "token-4")), 4L, 3L);
          (Some (must (chatgpt_auth "" "workspace-b" "token-5")), 5L, 4L);
          (Some (must (chatgpt_auth "" "workspace-b" "token-6")), 6L, 5L);
          (Some (M.api_key_auth_of_key "key-1"), 7L, 6L);
          (Some (M.api_key_auth_of_key "key-2"), 8L, 7L);
        ]
      in
      let manager = M.auth_manager_create None in
      let previous_owner = ref 0L in
      let previous_invalidations = ref 0 in
      List.for_all
        (fun (auth, generation, owner_generation) ->
          ignore (M.auth_manager_set_cached_auth manager auth);
          let state = M.auth_manager_change_state manager in
          let invalidated =
            manager.M.manager_owner_invalidations > !previous_invalidations
          in
          let ok =
            state
            = {
                M.generation;
                M.owner_generation;
                M.source_generation = generation;
                M.login_generation = owner_generation;
              }
            && invalidated = (owner_generation <> !previous_owner)
          in
          previous_owner := owner_generation;
          previous_invalidations := manager.M.manager_owner_invalidations;
          ok)
        sequence );
    ( "api_workload_identity_changes_retire_previous_owner",
      let auth workload_identity =
        M.Api_key_auth { M.api_key = "api-key"; M.workload_identity }
      in
      let replacements =
        [
          None;
          Some
            { workload_metadata with M.api_organization_id = "another-organization" };
          Some { workload_metadata with M.api_project_id = "another-project" };
          Some { workload_metadata with M.api_user_id = "another-service-account" };
        ]
      in
      List.for_all
        (fun replacement ->
          let previous = auth (Some workload_metadata) in
          let current = auth replacement in
          List.for_all
            (fun (before_auth, after_auth) ->
              let manager = M.auth_manager_create (Some before_auth) in
              let before = M.auth_manager_change_state manager in
              ignore (M.auth_manager_set_cached_auth manager (Some after_auth));
              M.auth_manager_change_state manager
              = {
                  M.generation = Int64.succ before.M.generation;
                  M.owner_generation = Int64.succ before.M.owner_generation;
                  M.source_generation = Int64.succ before.M.source_generation;
                  M.login_generation = Int64.succ before.M.login_generation;
                })
            [ (previous, current); (current, previous) ])
        replacements );
    ( "platform_wif_refresh_preserves_source_but_family_changes_retire_it",
      let claims ~session ~provider_revision ~mapping_revision ~jti =
        Printf.sprintf
          "{\"iss\":\"https://auth.openai.com\",\"sub\":\"service-account\",\
           \"session_id\":%S,\"iat\":100,\"exp\":200,\"jti\":%S,\
           \"https://api.openai.com/auth\":{\"user_id\":\"service-account\",\
           \"wif_product\":\"api\",\"wif_identity_provider_id\":\"provider-a\",\
           \"wif_federation_rule_id\":\"mapping-a\",\
           \"wif_runtime_authorization_version\":1,\
           \"wif_provider_revision\":%S,\"wif_mapping_revision\":%S}}"
          session jti provider_revision mapping_revision
      in
      let auth payload =
        M.Api_key_auth
          {
            M.api_key = jwt payload;
            M.workload_identity = Some workload_metadata;
          }
      in
      let base =
        claims ~session:"family-a" ~provider_revision:"provider-revision-a"
          ~mapping_revision:"mapping-revision-a" ~jti:"token-a"
      in
      let refreshed =
        claims ~session:"family-a" ~provider_revision:"provider-revision-a"
          ~mapping_revision:"mapping-revision-a" ~jti:"token-b"
      in
      let variants =
        [
          (refreshed, true);
          ( claims ~session:"family-b"
              ~provider_revision:"provider-revision-a"
              ~mapping_revision:"mapping-revision-a" ~jti:"token-b",
            false );
          ( claims ~session:"family-a"
              ~provider_revision:"provider-revision-b"
              ~mapping_revision:"mapping-revision-a" ~jti:"token-b",
            false );
          ( claims ~session:"family-a"
              ~provider_revision:"provider-revision-a"
              ~mapping_revision:"mapping-revision-b" ~jti:"token-b",
            false );
          ( "{\"iss\":\"https://auth.openai.com\",\
             \"sub\":\"service-account\",\"jti\":\"token-b\",\
             \"https://api.openai.com/auth\":{\"user_id\":\"service-account\",\
             \"wif_product\":\"api\",\
             \"wif_identity_provider_id\":\"provider-a\",\
             \"wif_federation_rule_id\":\"mapping-a\",\
             \"wif_runtime_authorization_version\":1,\
             \"wif_provider_revision\":\"provider-revision-a\",\
             \"wif_mapping_revision\":\"mapping-revision-a\"}}",
            false );
          ( claims ~session:"" ~provider_revision:"provider-revision-a"
              ~mapping_revision:"mapping-revision-a" ~jti:"token-b",
            false );
        ]
      in
      List.for_all
        (fun (replacement, same_source) ->
          let manager = M.auth_manager_create (Some (auth base)) in
          let before = M.auth_manager_change_state manager in
          ignore
            (M.auth_manager_set_cached_auth manager (Some (auth replacement)));
          let after = M.auth_manager_change_state manager in
          (after.M.source_generation = before.M.source_generation) = same_source
          && after.M.generation = Int64.succ before.M.generation)
        variants );
    ( "auth_reload_and_refresh_read_failure_preserves_network_permit",
      let home = fresh_home () in
      let initial = must (chatgpt_auth "user-a" "workspace-a" "token-1") in
      let initial_tokens = must (M.codex_auth_token_data initial) in
      let stored =
        {
          A.empty_auth with
          A.auth_mode = Some A.Chatgpt;
          A.tokens = Some initial_tokens;
          A.last_refresh = Some 1700000000.0;
        }
      in
      M.save_auth ~codex_home:home ~mode:M.File stored = Ok ()
      &&
      let manager = manager_of_home home in
      let initial_state = M.auth_manager_change_state manager in
      let initial_tokens =
        match M.auth_manager_cached manager with
        | Some cached -> must (M.codex_auth_token_data cached)
        | None -> initial_tokens
      in
      let jwt_auth =
        Printf.sprintf "{\"agent_identity\":%S}"
          (jwt "{\"iat\":\"private-credential-value\"}")
      in
      let jwt_auth_with_key =
        Printf.sprintf "{\"OPENAI_API_KEY\":null,\"agent_identity\":%S}"
          (jwt "{\"iat\":\"private-credential-value\"}")
      in
      List.for_all
        (fun contents ->
          write_file (Filename.concat home "auth.json") contents;
          match
            ( M.auth_manager_reload_result manager,
              M.auth_manager_refresh_token manager )
          with
          | Error reload_error, Error (M.Refresh_transient refresh_error) ->
              (not (contains reload_error "private-credential-value"))
              && (not (contains refresh_error "private-credential-value"))
              && (match M.auth_manager_cached manager with
                 | Some cached ->
                     M.codex_auth_token_data cached = Ok initial_tokens
                 | None -> false)
              && M.auth_manager_change_state manager = initial_state
          | _ -> false)
        [
          "";
          "{\"auth_mode\":\"private-credential-value\"}";
          jwt_auth;
          jwt_auth_with_key;
        ] );
    ( "auth_owner_generation_preserves_logout_and_switches_when_coalesced",
      let home = fresh_home () in
      let initial = must (chatgpt_auth "user-a" "workspace-a" "token-1") in
      let manager =
        M.auth_manager_create ~codex_home:home ~mode:M.File (Some initial)
      in
      let generation = (M.auth_manager_change_state manager).M.generation in
      M.auth_manager_logout manager = Ok false
      && M.auth_manager_publish_reloaded manager ~generation (Some initial)
         = None
      && M.auth_manager_cached manager = None
      &&
      let generation = (M.auth_manager_change_state manager).M.generation in
      M.auth_manager_logout manager = Ok false
      && M.auth_manager_publish_reloaded manager ~generation (Some initial)
         = None
      && (ignore (M.auth_manager_set_cached_auth manager (Some initial));
          M.auth_manager_change_state manager
          = {
              M.generation = 4L;
              M.owner_generation = 2L;
              M.source_generation = 2L;
              M.login_generation = 2L;
            })
      && (ignore
            (M.auth_manager_set_cached_auth manager
               (Some (must (chatgpt_auth "user-b" "workspace-a" "token-2"))));
          ignore (M.auth_manager_set_cached_auth manager (Some initial));
          M.auth_manager_change_state manager
          = {
              M.generation = 6L;
              M.owner_generation = 4L;
              M.source_generation = 4L;
              M.login_generation = 4L;
            }) );
  ]

(* ---------- storage_tests.rs file/ephemeral subset (15) ---------- *)

let doc_of_json_string text =
  match J.of_string text with
  | Ok json -> A.auth_dot_json_of_json json
  | Error e -> Error e

let agent_record_json ?(email = Some "user@example.com") ?task_id () =
  let fields =
    [
      ("agent_runtime_id", J.str "agent-runtime-id");
      ("agent_private_key", J.str "private-key");
      ("account_id", J.str "account-id");
      ("chatgpt_user_id", J.str "user-id");
    ]
  in
  let fields =
    match email with
    | Some email -> fields @ [ ("email", J.str email) ]
    | None -> fields
  in
  let fields =
    fields
    @ [
        ("plan_type", J.str "pro");
        ("chatgpt_account_is_fedramp", J.bool false);
      ]
  in
  let fields =
    match task_id with
    | Some task_id -> fields @ [ ("task_id", J.str task_id) ]
    | None -> fields
  in
  J.obj fields

let agent_jwt =
  jwt
    "{\"agent_runtime_id\":\"agent-runtime-id\",\
     \"agent_private_key\":\"private-key\",\"account_id\":\"account-id\",\
     \"chatgpt_user_id\":\"user-id\",\"email\":\"user@example.com\",\
     \"plan_type\":\"pro\",\"chatgpt_account_is_fedramp\":false}"

let auth_with_prefix prefix =
  let id_token =
    must
      (A.parse_chatgpt_jwt_claims
         (jwt
            (Printf.sprintf
               "{\"email\":\"%s@example.com\",\
                \"https://api.openai.com/auth\":\
                {\"chatgpt_account_id\":\"%s-account\"}}"
               prefix prefix)))
  in
  {
    A.empty_auth with
    A.auth_mode = Some A.Api_key;
    A.openai_api_key = Some (prefix ^ "-key");
    A.tokens =
      Some
        {
          A.id_token;
          A.access_token = prefix ^ "-access-token";
          A.refresh_token = prefix ^ "-refresh-token";
          A.oauth_provenance = None;
          A.login_owner_id = None;
          A.account_id = Some (prefix ^ "-account-id");
        };
  }

let storage_probes =
  [
    ( "file_storage_creates_dangling_symlink_target_and_rejects_cycles",
      let home = fresh_home () in
      let auth = must (doc_of_json_string "{\"OPENAI_API_KEY\":\"fake-key\"}") in
      Unix.symlink "intermediate" (Filename.concat home "auth.json");
      Unix.symlink "new-target.json" (Filename.concat home "intermediate");
      A.save_auth_file home auth = Ok ()
      && A.load_auth_file home = Ok (Some auth)
      && (Unix.lstat (Filename.concat home "auth.json")).Unix.st_kind
         = Unix.S_LNK
      && (Unix.unlink (Filename.concat home "new-target.json");
          Unix.symlink "auth.json" (Filename.concat home "new-target.json");
          match A.save_auth_file home auth with Error _ -> true | Ok () -> false) );
    ( "file_storage_does_not_replace_read_only_or_hard_linked_credentials",
      let home = fresh_home () in
      let path = Filename.concat home "auth.json" in
      let first = must (doc_of_json_string "{\"OPENAI_API_KEY\":\"first\"}") in
      let second = must (doc_of_json_string "{\"OPENAI_API_KEY\":\"second\"}") in
      A.save_auth_file home first = Ok ()
      && (Unix.chmod path 0o400;
          match A.save_auth_file home second with
          | Error _ -> A.load_auth_file home = Ok (Some first)
          | Ok () -> false)
      && (Unix.chmod path 0o600;
          let peer = Filename.concat home "peer.json" in
          Unix.link path peer;
          match A.save_auth_file home second with
          | Error _ ->
              read_file path = read_file peer
              && A.load_auth_file home = Ok (Some first)
          | Ok () -> false) );
    ( "refresh_commit_does_not_overwrite_another_writer",
      let home = fresh_home () in
      let first = must (doc_of_json_string "{\"OPENAI_API_KEY\":\"first\"}") in
      let second = must (doc_of_json_string "{\"OPENAI_API_KEY\":\"second\"}") in
      let stale = must (doc_of_json_string "{\"OPENAI_API_KEY\":\"stale\"}") in
      M.save_auth ~codex_home:home ~mode:M.File first = Ok ()
      && M.save_auth ~codex_home:home ~mode:M.File second = Ok ()
      && (match
            M.compare_and_save_auth ~codex_home:home ~mode:M.File
              ~expected:first ~auth:stale
          with
         | Error _ -> load_doc home = Ok (Some second)
         | Ok () -> false) );
    ( "file_storage_load_returns_auth_dot_json",
      let home = fresh_home () in
      let auth =
        { (api_doc "sk-test-key") with A.last_refresh = Some 1700000000.0 }
      in
      A.save_auth_file home auth = Ok ()
      && A.load_auth_file home = Ok (Some auth) );
    ( "file_storage_save_persists_auth_dot_json",
      let home = fresh_home () in
      let auth =
        { (api_doc "sk-test-key") with A.last_refresh = Some 1700000000.0 }
      in
      let replacement = { auth with A.openai_api_key = Some "sk-other-key" } in
      let path = Filename.concat home "auth.json" in
      A.save_auth_file home auth = Ok ()
      && doc_of_json_string (read_file path) = Ok auth
      &&
      let reader = open_in_bin path in
      A.save_auth_file home replacement = Ok ()
      &&
      let original_contents =
        really_input_string reader (in_channel_length reader)
      in
      close_in reader;
      doc_of_json_string original_contents = Ok auth
      && A.load_auth_file home = Ok (Some replacement)
      && (Unix.stat path).Unix.st_perm land 0o777 = 0o600
      &&
      let linked_home = fresh_home () in
      let link = Filename.concat linked_home "auth.json" in
      Unix.symlink path link;
      A.save_auth_file linked_home auth = Ok ()
      && (Unix.lstat link).Unix.st_kind = Unix.S_LNK
      && A.load_auth_file home = Ok (Some auth) );
    ( "file_storage_failed_replacement_cleans_up_temporary_file",
      let home = fresh_home () in
      let path = Filename.concat home "auth.json" in
      Unix.mkdir path 0o700;
      let auth = must (doc_of_json_string "{\"OPENAI_API_KEY\":\"test-key\"}") in
      (match A.save_auth_file home auth with
      | Error _ -> true
      | Ok () -> false)
      && Array.to_list (Sys.readdir home) = [ "auth.json" ]
      && Sys.is_directory path );
    ( "file_storage_round_trips_agent_identity_auth",
      let home = fresh_home () in
      let auth =
        {
          A.empty_auth with
          A.auth_mode = Some A.Agent_identity;
          A.agent_identity = Some (J.str agent_jwt);
        }
      in
      A.save_auth_file home auth = Ok ()
      && A.load_auth_file home = Ok (Some auth) );
    ( "file_storage_round_trips_registered_agent_identity_auth",
      let home = fresh_home () in
      let auth =
        {
          A.empty_auth with
          A.auth_mode = Some A.Chatgpt;
          A.agent_identity =
            Some (agent_record_json ~task_id:"task-id" ());
        }
      in
      A.save_auth_file home auth = Ok ()
      && A.load_auth_file home = Ok (Some auth) );
    ( "file_storage_loads_empty_agent_identity_email_as_none",
      let home = fresh_home () in
      write_file (Filename.concat home "auth.json")
        "{\"auth_mode\":\"chatgpt\",\"OPENAI_API_KEY\":null,\
         \"agent_identity\":{\"agent_runtime_id\":\"agent-runtime-id\",\
         \"agent_private_key\":\"private-key\",\"account_id\":\"account-id\",\
         \"chatgpt_user_id\":\"user-id\",\"email\":\"\",\"plan_type\":\"pro\",\
         \"chatgpt_account_is_fedramp\":false}}";
      let expected =
        {
          A.empty_auth with
          A.auth_mode = Some A.Chatgpt;
          A.agent_identity = Some (agent_record_json ~email:None ());
        }
      in
      A.load_auth_file home = Ok (Some expected)
      &&
      match A.load_auth_file home with
      | Ok (Some loaded) -> (
          match loaded.A.agent_identity with
          | Some record -> (
              match M.agent_identity_record_of_json record with
              | Some parsed -> parsed.M.email = None && parsed.M.task_id = None
              | None -> false)
          | None -> false)
      | _ -> false );
    ( "file_storage_writes_missing_agent_identity_email_as_empty_string",
      let home = fresh_home () in
      let auth =
        {
          A.empty_auth with
          A.auth_mode = Some A.Chatgpt;
          A.agent_identity = Some (agent_record_json ~email:None ());
        }
      in
      A.save_auth_file home auth = Ok ()
      &&
      (match J.of_string (read_file (Filename.concat home "auth.json")) with
      | Ok saved -> (
          match J.get "agent_identity" saved with
          | Some record -> J.get_string "email" record = Some ""
          | None -> false)
      | Error _ -> false)
      && A.load_auth_file home = Ok (Some auth) );
    ( "file_storage_round_trips_personal_access_token_auth",
      let home = fresh_home () in
      let auth =
        {
          A.empty_auth with
          A.auth_mode = Some A.Personal_access_token;
          A.personal_access_token = Some "at-test-token";
        }
      in
      A.save_auth_file home auth = Ok ()
      && A.load_auth_file home = Ok (Some auth) );
    ( "file_storage_loads_agent_identity_as_jwt",
      let home = fresh_home () in
      write_file (Filename.concat home "auth.json")
        (Printf.sprintf
           "{\"auth_mode\":\"agentIdentity\",\"OPENAI_API_KEY\":null,\
            \"agent_identity\":%S}"
           agent_jwt);
      match A.load_auth_file home with
      | Ok (Some loaded) -> loaded.A.agent_identity = Some (J.str agent_jwt)
      | _ -> false );
    ( "file_storage_delete_removes_auth_file",
      let home = fresh_home () in
      M.save_auth ~codex_home:home ~mode:M.File (api_doc "sk-test-key") = Ok ()
      && Sys.file_exists (Filename.concat home "auth.json")
      && A.logout_file home = Ok true
      && not (Sys.file_exists (Filename.concat home "auth.json")) );
    ( "ephemeral_storage_save_load_delete_is_in_memory_only",
      let home = fresh_home () in
      let auth =
        { (api_doc "sk-test-key") with A.last_refresh = Some 1700000000.0 }
      in
      M.save_auth ~codex_home:home ~mode:M.Ephemeral auth = Ok ()
      && M.load_auth ~codex_home:home ~mode:M.Ephemeral = Ok (Some auth)
      && M.delete_auth_for_logout ~codex_home:home ~mode:M.Ephemeral = Ok true
      && M.load_auth ~codex_home:home ~mode:M.Ephemeral = Ok None
      && not (Sys.file_exists (Filename.concat home "auth.json")) );
    ( "refreshing_the_root_preserves_the_other_grant_and_unknown_fields",
      let home = fresh_home () in
      let root =
        {
          (auth_with_prefix "first") with
          A.auth_mode = Some A.Chatgpt;
          A.openai_api_key = None;
        }
      in
      let other = A.auth_dot_json_to_json (auth_with_prefix "second") in
      let on_disk =
        match A.auth_dot_json_to_json root with
        | J.Obj fields ->
            J.obj
              (fields
              @ [
                  ("other_sessions", J.arr [ other ]);
                  ("future_field", J.obj [ ("nested", J.bool true) ]);
                ])
        | other_json -> other_json
      in
      write_file (Filename.concat home "auth.json") (J.to_string on_disk);
      let refreshed =
        match root.A.tokens with
        | Some tokens ->
            {
              root with
              A.tokens =
                Some { tokens with A.access_token = "refreshed-access-token" };
            }
        | None -> root
      in
      M.compare_and_save_auth ~codex_home:home ~mode:M.File ~expected:root
        ~auth:refreshed
      = Ok ()
      && (match
            M.compare_and_save_auth ~codex_home:home ~mode:M.File
              ~expected:root ~auth:root
          with
         | Error _ -> true
         | Ok () -> false)
      &&
      match J.of_string (read_file (Filename.concat home "auth.json")) with
      | Ok after ->
          J.get "future_field" after = J.get "future_field" on_disk
          && J.get "other_sessions" after = J.get "other_sessions" on_disk
          && A.auth_dot_json_of_json after = Ok refreshed
      | Error _ -> false );
  ]

let probes =
  account_user_probes @ bedrock_probes @ source_probes @ change_state_probes
  @ storage_probes

let production_agrees () =
  List.length probes = registry_count && List.for_all snd probes
