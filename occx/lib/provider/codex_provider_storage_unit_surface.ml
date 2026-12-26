(* Provider unit-test surface, round fifteen registry.
   Semantic 1:1 pins beyond the 652 cases registered in
   UNIT-TEST-VERDICT.md (denominator 1,254): login credential
   storage remainder (storage_policy_tests.rs 9 of 10,
   storage_tests.rs keyring/secrets remainder 7,
   storage_error_tests.rs 3, storage_commit_tests.rs 5,
   saved_sessions_tests.rs 6) and the websocket-client crate
   (16 of 18).  Lion four-class split: pure semantic 8
   (loopback destinations/addresses, proxy endpoint port,
   store key, JSON error redaction), mock IO 38 (mock keyring
   with one-shot typed errors over temp homes, forked lock
   holders, loopback echo/proxy/TLS websocket servers via the
   openssl helper), blocked 3 (storage metrics OTel subprocess
   aggregation and the two websocket subprocess wrappers;
   their in-process probe arms pin here, skip count 3),
   implementation detail 3 arms (serde line/column spelling,
   secrets io-kind, TLS-socket nodelay inside the openssl
   helper).  Negative rows are permanent: an unreadable
   keyring never authorizes an older fallback, a recovered
   keyring generation is never overwritten by a fallback
   refresh, credentials never appear in storage errors,
   routing/session cookies never cross scope, and revocation
   denies both split directions.  Synthetic values only. *)

module A = Codex_auth
module M = Codex_auth_modes
module J = Codex_json
module U = Codex_encoding_utilities
module K = Codex_keyring
module S = Codex_secrets_local
module ST = Codex_provider_auth_storage_execution_semantics
module MG = Codex_provider_auth_manager_execution_semantics
module H = Codex_http_client
module WS = Codex_websocket_client
module NP = Codex_provider_http_proxy_policy_execution_semantics
module F = Codex_engine_capability_frames

let registry_count = 30
let blocked_count = 3

let safe probe = try probe () with _ -> false

let temp_dir () =
  let dir = Filename.temp_file "occx-ut15" "" in
  Sys.remove dir;
  Unix.mkdir dir 0o700;
  dir

let read_file path =
  let ic = open_in_bin path in
  let buf = Buffer.create 4096 in
  (try
     while true do
       Buffer.add_channel buf ic 8192
     done
   with End_of_file -> ());
  close_in ic;
  Buffer.contents buf

let write_file path contents =
  let oc = open_out_bin path in
  output_string oc contents;
  close_out oc

let contains haystack needle =
  let n = String.length haystack and m = String.length needle in
  let rec go i =
    i + m <= n && (String.sub haystack i m = needle || go (i + 1))
  in
  m = 0 || go 0

let is_ok = function Ok _ -> true | Error _ -> false
let is_error = function Ok _ -> false | Error _ -> true

(* ---------- mock keyring (one-shot typed errors) ---------- *)

type mock_keyring = {
  mk_values : (string, string) Hashtbl.t;
  mk_errors : (string, K.credential_store_error) Hashtbl.t;
}

let mock_keyring () =
  { mk_values = Hashtbl.create 16; mk_errors = Hashtbl.create 16 }

let mock_set_error mock account error =
  Hashtbl.replace mock.mk_errors account error

let mock_saved_value mock account = Hashtbl.find_opt mock.mk_values account

let mock_store mock : ST.keyring_store =
  let take_error account =
    match Hashtbl.find_opt mock.mk_errors account with
    | Some error ->
        Hashtbl.remove mock.mk_errors account;
        Some error
    | None -> None
  in
  {
    ST.ks_load =
      (fun ~service:_ ~account ->
        match take_error account with
        | Some error -> Error error
        | None -> Ok (Hashtbl.find_opt mock.mk_values account));
    ST.ks_save =
      (fun ~service:_ ~account ~value ->
        match take_error account with
        | Some error -> Error error
        | None ->
            Hashtbl.replace mock.mk_values account value;
            Ok ());
    ST.ks_delete =
      (fun ~service:_ ~account ->
        match take_error account with
        | Some error -> Error error
        | None ->
            let existed = Hashtbl.mem mock.mk_values account in
            Hashtbl.remove mock.mk_values account;
            Ok existed);
  }

let invalid_keyring_error = K.Other "Invalid: error load"

(* ---------- auth fixtures ---------- *)

let jwt_with_payload payload =
  "e30." ^ U.base64url_encode payload ^ ".c2ln"

let id_token_with_prefix prefix =
  let payload =
    Printf.sprintf
      "{\"email\":\"%s@example.com\",\"https://api.openai.com/auth\":{\"chatgpt_account_id\":\"%s-account\"}}"
      prefix prefix
  in
  match A.parse_chatgpt_jwt_claims (jwt_with_payload payload) with
  | Ok info -> info
  | Error _ -> failwith "fixture jwt"

let auth_with_prefix prefix : A.auth_dot_json =
  {
    A.empty_auth with
    A.auth_mode = Some A.Api_key;
    A.openai_api_key = Some (prefix ^ "-api-key");
    A.tokens =
      Some
        {
          A.id_token = id_token_with_prefix prefix;
          A.access_token = prefix ^ "-access";
          A.refresh_token = prefix ^ "-refresh";
          A.oauth_provenance = None;
          A.login_owner_id = None;
          A.account_id = Some (prefix ^ "-account-id");
        };
  }

let credential user workspace : A.auth_dot_json =
  let payload =
    Printf.sprintf
      "{\"email\":\"%s@example.test\",\"https://api.openai.com/auth\":{\"chatgpt_user_id\":\"%s\",\"chatgpt_account_id\":\"%s\"}}"
      user user workspace
  in
  let id_token =
    match A.parse_chatgpt_jwt_claims (jwt_with_payload payload) with
    | Ok info -> info
    | Error _ -> failwith "fixture jwt"
  in
  {
    A.empty_auth with
    A.tokens =
      Some
        {
          A.id_token;
          A.access_token = "access-" ^ user;
          A.refresh_token = "refresh-" ^ user;
          A.oauth_provenance = None;
          A.login_owner_id = None;
          A.account_id = Some workspace;
        };
  }

let with_refresh auth refresh =
  match auth.A.tokens with
  | Some tokens ->
      { auth with A.tokens = Some { tokens with A.refresh_token = refresh } }
  | None -> auth

let storage_with mock home mode kind =
  ST.create_auth_storage_with_store ~codex_home:home ~mode
    ~store:(mock_store mock) ~kind

let file_storage home =
  ST.create_auth_storage_with_store ~codex_home:home ~mode:M.File
    ~store:(mock_store (mock_keyring ())) ~kind:M.Direct

let secrets_backend mock home =
  let store = mock_store mock in
  S.make_backend ~codex_home:home ~namespace:S.Codex_auth_ns
    ~load_key:(fun ~service ~account ->
      match store.ST.ks_load ~service ~account with
      | Ok v -> Ok v
      | Error e -> Error (K.credential_store_error_to_string e))
    ~save_key:(fun ~service ~account ~value ->
      match store.ST.ks_save ~service ~account ~value with
      | Ok () -> Ok ()
      | Error e -> Error (K.credential_store_error_to_string e))

let seed_secrets mock home auth =
  S.set (secrets_backend mock home) Codex_backend.Global
    ST.codex_auth_secret_name
    (J.to_string (A.auth_dot_json_to_json auth))

let encrypted_auth_file home =
  Filename.concat (Filename.concat home "secrets") "codex_auth.age"

let assert_keyring_saved mock home expected =
  match
    S.get (secrets_backend mock home) Codex_backend.Global
      ST.codex_auth_secret_name
  with
  | Ok (Some saved) ->
      saved = J.to_string (A.auth_dot_json_to_json expected)
      && mock_saved_value mock (ST.compute_store_key home) = None
      && mock_saved_value mock
           (S.compute_keyring_account ~codex_home:home S.Codex_auth_ns)
         <> None
      && Sys.file_exists (encrypted_auth_file home)
      && not (Sys.file_exists (ST.get_auth_file home))
  | _ -> false

let seed_secrets_and_fallback mock home auth =
  is_ok (seed_secrets mock home auth)
  && is_ok (ST.committed_save (file_storage home) auth)
  && Sys.file_exists (ST.get_auth_file home)

let persist storage tokens access refresh =
  MG.persist_tokens storage tokens None
    {
      MG.rr_id_token = None;
      MG.rr_access_token = access;
      MG.rr_refresh_token = refresh;
    }

let tokens_of auth =
  match auth.A.tokens with Some t -> t | None -> failwith "tokens"

(* ---------- storage_policy_tests.rs (9; metrics blocked) ---------- *)

let policy_probes =
  [
    ( "auto_auth_storage_load_prefers_keyring_value",
      safe (fun () ->
          let home = temp_dir () in
          let mock = mock_keyring () in
          let storage = storage_with mock home M.Auto M.Secrets in
          let keyring_auth = auth_with_prefix "keyring" in
          is_ok (seed_secrets mock home keyring_auth)
          && is_ok
               (ST.committed_save (file_storage home)
                  (auth_with_prefix "file"))
          && ST.committed_load storage = Ok (Some keyring_auth)) );
    ( "auto_auth_storage_load_uses_file_when_keyring_empty",
      safe (fun () ->
          let home = temp_dir () in
          let mock = mock_keyring () in
          let storage = storage_with mock home M.Auto M.Secrets in
          let expected = auth_with_prefix "file-only" in
          is_ok (ST.committed_save (file_storage home) expected)
          && ST.committed_load storage = Ok (Some expected)) );
    ( "auto_auth_storage_load_falls_back_when_keyring_errors",
      safe (fun () ->
          let home = temp_dir () in
          let mock = mock_keyring () in
          let storage = storage_with mock home M.Auto M.Secrets in
          let key =
            S.compute_keyring_account ~codex_home:home S.Codex_auth_ns
          in
          let encrypted = auth_with_prefix "encrypted" in
          let expected = auth_with_prefix "fallback" in
          let refreshed_fallback = auth_with_prefix "refreshed-fallback" in
          let step1 =
            is_ok (seed_secrets mock home encrypted)
            && ST.committed_load storage = Ok (Some encrypted)
          in
          mock_set_error mock key invalid_keyring_error;
          let step2 =
            is_ok (ST.committed_save (file_storage home) expected)
            && ST.committed_load storage = Ok (Some expected)
          in
          mock_set_error mock key invalid_keyring_error;
          let step3 =
            is_error (ST.committed_load_account_grant storage)
            && ST.committed_load storage = Ok (Some encrypted)
            && ST.committed_load (file_storage home) = Ok (Some expected)
          in
          mock_set_error mock key invalid_keyring_error;
          let step4 =
            is_ok
              (ST.committed_compare_and_save storage expected
                 refreshed_fallback)
            && ST.committed_load storage = Ok (Some encrypted)
            && ST.committed_load (file_storage home)
               = Ok (Some refreshed_fallback)
          in
          (* A recovered keyring may hold a newer generation than
             the fallback: never overwrite it with a response
             obtained using the fallback token. *)
          let previous =
            {
              (auth_with_prefix "same-login") with
              A.auth_mode = Some A.Chatgpt;
              A.openai_api_key = None;
            }
          in
          let recover_arm recover_before_persist =
            is_ok (seed_secrets mock home previous)
            &&
            let cached =
              if recover_before_persist then
                {
                  previous with
                  A.tokens =
                    Some
                      {
                        (tokens_of previous) with
                        A.access_token = "fallback-access";
                        A.refresh_token = "fallback-refresh";
                      };
                }
              else previous
            in
            is_ok (ST.committed_save (file_storage home) cached)
            &&
            (mock_set_error mock key invalid_keyring_error;
             (not recover_before_persist
             || ST.committed_load storage = Ok (Some cached))
             &&
             let refreshed =
               persist storage (tokens_of cached) (Some "rotated-access")
                 (Some "rotated-refresh")
             in
             if recover_before_persist then
               is_error refreshed
               && ST.committed_load storage = Ok (Some previous)
               && ST.committed_load (file_storage home) = Ok (Some cached)
             else
               match refreshed with
               | Ok refreshed ->
                   ST.committed_load storage = Ok (Some refreshed)
                   && assert_keyring_saved mock home refreshed
               | Error _ -> false)
          in
          let step5 = recover_arm false && recover_arm true in
          let step6 =
            match
              persist storage (tokens_of previous) (Some "rotated-access")
                (Some "rotated-refresh")
            with
            | Ok refreshed ->
                (tokens_of refreshed).A.access_token = "rotated-access"
                && (tokens_of refreshed).A.refresh_token = "rotated-refresh"
                && ST.committed_load storage = Ok (Some refreshed)
                && assert_keyring_saved mock home refreshed
            | Error _ -> false
          in
          (* An absent fallback must not select a plaintext
             destination for cached credentials. *)
          let step7 =
            is_ok (ST.committed_delete (file_storage home))
            &&
            (mock_set_error mock key invalid_keyring_error;
             ST.committed_load storage = Ok None
             && is_ok
                  (ST.committed_save storage (auth_with_prefix "cached"))
             && assert_keyring_saved mock home (auth_with_prefix "cached"))
          in
          step1 && step2 && step3 && step4 && step5 && step6 && step7) );
    ( "auto_auth_storage_refresh_preserves_fallback_when_keyring_stays_unreadable",
      safe (fun () ->
          let home = temp_dir () in
          let mock = mock_keyring () in
          let key = ST.compute_store_key home in
          Hashtbl.replace mock.mk_values key "unreadable credential document";
          let storage = storage_with mock home M.Auto M.Direct in
          let file = file_storage home in
          let previous =
            {
              (auth_with_prefix "fallback") with
              A.auth_mode = Some A.Chatgpt;
              A.openai_api_key = None;
            }
          in
          is_ok (ST.committed_save file previous)
          &&
          match
            persist storage (tokens_of previous) (Some "rotated-access")
              (Some "rotated-refresh")
          with
          | Error _ -> false
          | Ok refreshed ->
              (tokens_of refreshed).A.access_token = "rotated-access"
              && (tokens_of refreshed).A.refresh_token = "rotated-refresh"
              && (tokens_of refreshed).A.account_id
                 = (tokens_of previous).A.account_id
              && ST.committed_load storage = Ok (Some refreshed)
              && ST.committed_load file = Ok (Some refreshed)
              && is_error
                   (ST.committed_compare_and_save storage previous refreshed)
              && ST.committed_load file = Ok (Some refreshed)
              && is_ok (ST.committed_delete file)
              && is_error
                   (ST.committed_compare_and_save storage refreshed previous)
              && ST.committed_load file = Ok None
              && mock_saved_value mock key
                 = Some "unreadable credential document") );
    ( "auto_auth_storage_save_prefers_keyring",
      safe (fun () ->
          let home = temp_dir () in
          let mock = mock_keyring () in
          let storage = storage_with mock home M.Auto M.Secrets in
          let expected = auth_with_prefix "to-save" in
          is_ok
            (ST.committed_save (file_storage home) (auth_with_prefix "stale"))
          && is_ok (ST.committed_save storage expected)
          && assert_keyring_saved mock home expected) );
    ( "auto_auth_storage_save_falls_back_when_keyring_errors",
      safe (fun () ->
          let home = temp_dir () in
          let mock = mock_keyring () in
          let storage = storage_with mock home M.Auto M.Secrets in
          let key =
            S.compute_keyring_account ~codex_home:home S.Codex_auth_ns
          in
          mock_set_error mock key (K.Other "Invalid: error save");
          let auth = auth_with_prefix "fallback" in
          is_ok (ST.committed_save storage auth)
          && Sys.file_exists (ST.get_auth_file home)
          && ST.committed_load (file_storage home) = Ok (Some auth)
          && mock_saved_value mock key = None) );
    ( "auto_auth_storage_delete_removes_keyring_and_file",
      safe (fun () ->
          let home = temp_dir () in
          let mock = mock_keyring () in
          let storage = storage_with mock home M.Auto M.Secrets in
          seed_secrets_and_fallback mock home (auth_with_prefix "to-delete")
          && ST.committed_delete storage = Ok true
          && ST.committed_load storage = Ok None
          && not (Sys.file_exists (ST.get_auth_file home))) );
    ( "direct_keyring_auth_storage_saves_legacy_keyring_entry",
      safe (fun () ->
          let home = temp_dir () in
          let mock = mock_keyring () in
          let storage = storage_with mock home M.Keyring M.Direct in
          write_file (ST.get_auth_file home) "stale";
          let auth = auth_with_prefix "direct" in
          is_ok (ST.committed_save storage auth)
          && mock_saved_value mock (ST.compute_store_key home)
             = Some (J.to_string (A.auth_dot_json_to_json auth))
          && not (Sys.file_exists (encrypted_auth_file home))
          && not (Sys.file_exists (ST.get_auth_file home))
          && ST.committed_load storage = Ok (Some auth)) );
    ( "secrets_keyring_auth_storage_save_persists_and_removes_fallback_file",
      safe (fun () ->
          let home = temp_dir () in
          let mock = mock_keyring () in
          let storage = storage_with mock home M.Keyring M.Secrets in
          write_file (ST.get_auth_file home) "stale";
          let auth =
            {
              A.empty_auth with
              A.auth_mode = Some A.Chatgpt;
              A.tokens =
                Some
                  {
                    A.id_token = A.empty_id_token_info "";
                    A.access_token = "access";
                    A.refresh_token = "refresh";
                    A.oauth_provenance = None;
                    A.login_owner_id = None;
                    A.account_id = Some "account";
                  };
              A.last_refresh = Some (Unix.gettimeofday ());
            }
          in
          is_ok (ST.committed_save storage auth)
          && assert_keyring_saved mock home auth) );
  ]

(* ---------- storage_tests.rs keyring/secrets remainder (7) ---------- *)

let storage_remainder_probes =
  [
    ( "secrets_keyring_auth_storage_load_returns_deserialized_auth",
      safe (fun () ->
          let home = temp_dir () in
          let mock = mock_keyring () in
          let storage = storage_with mock home M.Keyring M.Secrets in
          let expected =
            {
              A.empty_auth with
              A.auth_mode = Some A.Api_key;
              A.openai_api_key = Some "sk-test";
            }
          in
          is_ok (seed_secrets mock home expected)
          && ST.committed_load storage = Ok (Some expected)) );
    ( "keyring_auth_storage_compute_store_key_for_home_directory",
      safe (fun () ->
          ST.compute_store_key "~/.codex" = "cli|940db7b1d0e4eb40") );
    ( "direct_keyring_auth_storage_delete_removes_keyring_and_file",
      safe (fun () ->
          let home = temp_dir () in
          let mock = mock_keyring () in
          let storage = storage_with mock home M.Keyring M.Direct in
          is_ok
            (ST.committed_save storage (auth_with_prefix "direct-delete"))
          &&
          (write_file (ST.get_auth_file home) "stale";
           ST.committed_delete storage = Ok true
           && ST.committed_load storage = Ok None
           && mock_saved_value mock (ST.compute_store_key home) = None
           && not (Sys.file_exists (ST.get_auth_file home))
           && not (Sys.file_exists (encrypted_auth_file home)))) );
    ( "factory_uses_secrets_backend_only_when_requested",
      safe (fun () ->
          let direct_home = temp_dir () in
          let direct_mock = mock_keyring () in
          let direct =
            storage_with direct_mock direct_home M.Keyring M.Direct
          in
          let secrets_home = temp_dir () in
          let secrets_mock = mock_keyring () in
          let secrets =
            storage_with secrets_mock secrets_home M.Keyring M.Secrets
          in
          is_ok
            (ST.committed_save direct (auth_with_prefix "factory-direct"))
          && mock_saved_value direct_mock (ST.compute_store_key direct_home)
             <> None
          && not (Sys.file_exists (encrypted_auth_file direct_home))
          && is_ok
               (ST.committed_save secrets
                  (auth_with_prefix "factory-secrets"))
          && mock_saved_value secrets_mock
               (S.compute_keyring_account ~codex_home:secrets_home
                  S.Codex_auth_ns)
             <> None
          && Sys.file_exists (encrypted_auth_file secrets_home)) );
    ( "secrets_keyring_auth_storage_delete_removes_keyring_and_file",
      safe (fun () ->
          let home = temp_dir () in
          let mock = mock_keyring () in
          let storage = storage_with mock home M.Keyring M.Secrets in
          seed_secrets_and_fallback mock home (auth_with_prefix "to-delete")
          && ST.committed_delete storage = Ok true
          && ST.committed_load storage = Ok None
          && not (Sys.file_exists (ST.get_auth_file home))) );
    ( "secrets_keyring_auth_storage_delete_removes_legacy_direct_keyring_entry",
      safe (fun () ->
          let home = temp_dir () in
          let mock = mock_keyring () in
          let direct = storage_with mock home M.Keyring M.Direct in
          let storage = storage_with mock home M.Keyring M.Secrets in
          is_ok
            (ST.committed_save direct (auth_with_prefix "legacy-direct"))
          && seed_secrets_and_fallback mock home
               (auth_with_prefix "to-delete")
          && ST.committed_delete storage = Ok true
          && ST.committed_load storage = Ok None
          && ST.committed_load direct = Ok None
          && not (Sys.file_exists (ST.get_auth_file home))) );
    ( "refreshing_the_root_preserves_the_other_grant_and_unknown_fields",
      safe (fun () ->
          let home = temp_dir () in
          let root =
            {
              (auth_with_prefix "first") with
              A.auth_mode = Some A.Chatgpt;
              A.openai_api_key = None;
            }
          in
          let other = auth_with_prefix "second" in
          let path = ST.get_auth_file home in
          let on_disk =
            match A.auth_dot_json_to_json root with
            | J.Obj fields ->
                J.obj
                  (fields
                  @ [
                      ("other_sessions", J.arr [ A.auth_dot_json_to_json other ]);
                      ("future_field", J.obj [ ("nested", J.bool true) ]);
                    ])
            | _ -> J.obj []
          in
          write_file path (J.to_string on_disk);
          let storage = file_storage home in
          let refreshed =
            {
              root with
              A.tokens =
                Some
                  { (tokens_of root) with A.access_token = "rotated-access" };
            }
          in
          is_ok (ST.committed_compare_and_save storage root refreshed)
          && is_error (ST.committed_compare_and_save storage root root)
          &&
          match J.of_string (read_file path) with
          | Ok (J.Obj fields) ->
              List.assoc_opt "future_field" fields
              = Some (J.obj [ ("nested", J.bool true) ])
              && List.assoc_opt "other_sessions" fields
                 = Some (J.arr [ A.auth_dot_json_to_json other ])
              && ST.committed_load storage = Ok (Some refreshed)
          | _ -> false) );
  ]

(* ---------- storage_error_tests.rs (3) ---------- *)

let storage_error_probes =
  [
    ( "secure_storage_errors_display_the_underlying_cause",
      safe (fun () ->
          List.for_all
            (fun kind ->
              List.for_all
                (fun (error_kind, cause) ->
                  let home = temp_dir () in
                  let mock = mock_keyring () in
                  let storage = storage_with mock home M.Keyring kind in
                  let auth = auth_with_prefix "private credential value" in
                  is_ok (ST.committed_save storage auth)
                  &&
                  let key =
                    match kind with
                    | M.Direct -> ST.compute_store_key home
                    | M.Secrets ->
                        S.compute_keyring_account ~codex_home:home
                          S.Codex_auth_ns
                  in
                  List.for_all
                    (fun operation ->
                      mock_set_error mock key
                        (K.Platform_failure (error_kind, cause));
                      match operation storage auth with
                      | Ok _ -> false
                      | Error (error : ST.io_error) ->
                          String.length error.ST.message >= 10
                          && String.sub error.ST.message 0 10 = "failed to "
                          && contains error.ST.message cause
                          && not
                               (contains error.ST.message
                                  "private credential value"))
                    [
                      (fun s _ ->
                        match ST.committed_load s with
                        | Ok _ -> Ok ()
                        | Error e -> Error e);
                      (fun s a -> ST.committed_save s a);
                      (fun s _ ->
                        match ST.committed_delete s with
                        | Ok _ -> Ok ()
                        | Error e -> Error e);
                    ])
                [
                  ("PermissionDenied", "permission denied by keyring");
                  ("NotConnected", "keyring unavailable");
                ])
            [ M.Direct; M.Secrets ]) );
    ( "json_syntax_and_eof_errors_preserve_diagnostics",
      safe (fun () ->
          List.for_all
            (fun input ->
              match ST.deserialize_auth "failed to load auth" input with
              | Ok _ -> false
              | Error error ->
                  ST.is_invalid_json error
                  && contains error.ST.message "failed to load auth"
                  && contains error.ST.message "invalid credential JSON"
                  && not (contains error.ST.message "private-credential-value"))
            [
              "{\"OPENAI_API_KEY\" \"private-credential-value\"}";
              "{\"OPENAI_API_KEY\":\"private-credential-value\"";
            ]) );
    ( "json_data_errors_redact_credential_values",
      safe (fun () ->
          match
            ST.deserialize_auth "failed to load auth"
              "{\"auth_mode\":\"private-credential-value\"}"
          with
          | Ok _ -> false
          | Error error ->
              ST.is_invalid_json error
              && ST.save_failure error "deserialize"
                 = ("deserialize", Some "invalid_json")
              && contains error.ST.message "invalid credential JSON (Data"
              && not (contains error.ST.message "private-credential-value")) );
  ]

(* ---------- storage_commit_tests.rs (5) ---------- *)

(* Forked lock holder: signals readiness, waits for release. *)
let fork_holder body =
  let ready_r, ready_w = Unix.pipe () in
  let release_r, release_w = Unix.pipe () in
  match Unix.fork () with
  | 0 ->
      Unix.close ready_r;
      Unix.close release_w;
      let release () =
        let buf = Bytes.create 1 in
        ignore (Unix.read release_r buf 0 1)
      in
      let ready () = ignore (Unix.write ready_w (Bytes.of_string "R") 0 1) in
      (try body ~ready ~release with _ -> ());
      Unix._exit 0
  | pid ->
      Unix.close ready_w;
      Unix.close release_r;
      let buf = Bytes.create 1 in
      ignore (Unix.read ready_r buf 0 1);
      Unix.close ready_r;
      (pid, release_w)

let release_holder (pid, release_w) =
  Unix.close release_w;
  match Unix.waitpid [] pid with
  | _, Unix.WEXITED 0 -> true
  | _ -> false
  | exception Unix.Unix_error _ -> false

let storage_commit_probes =
  [
    ( "keyring_commits_ignore_unusable_fallback_symlink_targets",
      safe (fun () ->
          List.for_all
            (fun kind ->
              List.for_all
                (fun target ->
                  let home = temp_dir () in
                  write_file (Filename.concat home "not-a-directory") "";
                  let auth_file = ST.get_auth_file home in
                  let mock = mock_keyring () in
                  let storage = storage_with mock home M.Keyring kind in
                  let first =
                    { A.empty_auth with A.openai_api_key = Some "first" }
                  in
                  let second =
                    { A.empty_auth with A.openai_api_key = Some "second" }
                  in
                  match ST.committed_lock_for_write storage with
                  | Error _ -> false
                  | Ok release ->
                      Unix.symlink target auth_file;
                      let step1 =
                        is_ok (ST.committed_save storage first)
                        && ST.committed_load storage = Ok (Some first)
                        && not (Sys.file_exists auth_file)
                        && (try
                              ignore (Unix.lstat auth_file);
                              false
                            with Unix.Unix_error (Unix.ENOENT, _, _) -> true)
                      in
                      Unix.symlink target auth_file;
                      let step2 =
                        is_ok
                          (ST.committed_compare_and_save storage first second)
                        && ST.committed_load storage = Ok (Some second)
                      in
                      Unix.symlink target auth_file;
                      let step3 =
                        ST.committed_delete storage = Ok true
                        && ST.committed_load storage = Ok None
                        && (try
                              ignore (Unix.lstat auth_file);
                              false
                            with Unix.Unix_error (Unix.ENOENT, _, _) -> true)
                      in
                      release ();
                      step1 && step2 && step3)
                [ "auth.json"; "not-a-directory/auth.json" ])
            [ M.Direct; M.Secrets ]) );
    ( "deleting_absent_file_store_does_not_create_home",
      safe (fun () ->
          let root = temp_dir () in
          let home = Filename.concat root "missing" in
          ST.committed_delete (file_storage home) = Ok false
          && not (Sys.file_exists home)) );
    ( "write_lock_coordinates_with_existing_auth_lock",
      safe (fun () ->
          let home = temp_dir () in
          let storage = file_storage home in
          match ST.committed_lock_for_write storage with
          | Error _ -> false
          | Ok release ->
              (* A second process cannot take auth.lock. *)
              let holder =
                fork_holder (fun ~ready ~release:_ ->
                    let fd =
                      Unix.openfile (Filename.concat home "auth.lock")
                        [ Unix.O_RDWR ] 0o600
                    in
                    let blocked =
                      try
                        Unix.lockf fd Unix.F_TLOCK 0;
                        false
                      with Unix.Unix_error _ -> true
                    in
                    if blocked then ready ()
                    else ignore (Unix.write Unix.stdout (Bytes.of_string "X") 0 1))
              in
              let ok = release_holder holder in
              release ();
              ok) );
    ( "commits_respect_another_process_lock",
      safe (fun () ->
          let home = temp_dir () in
          let storage = file_storage home in
          let old =
            { A.empty_auth with A.openai_api_key = Some "old" }
          in
          let new_auth =
            { A.empty_auth with A.openai_api_key = Some "new" }
          in
          is_ok (ST.committed_save storage old)
          &&
          let holder =
            fork_holder (fun ~ready ~release ->
                match ST.committed_lock (file_storage home) with
                | Ok unlock ->
                    ready ();
                    release ();
                    unlock ()
                | Error _ -> ())
          in
          let result = ST.committed_compare_and_save storage old new_auth in
          let child_ok = release_holder holder in
          child_ok
          && (match result with
             | Error error -> error.ST.kind = "TimedOut"
             | Ok () -> false)
          && ST.committed_load storage = Ok (Some old)
          && is_ok (ST.committed_compare_and_save storage old new_auth)
          && ST.committed_load storage = Ok (Some new_auth)) );
    ( "keyring_logout_coordinates_with_refresh_through_chained_symlinks",
      safe (fun () ->
          let old =
            { A.empty_auth with A.openai_api_key = Some "old" }
          in
          let new_auth =
            { A.empty_auth with A.openai_api_key = Some "new" }
          in
          List.for_all
            (fun kind ->
              let shared = temp_dir () in
              let keyring_home = temp_dir () in
              let writer_home = temp_dir () in
              let shared_storage = file_storage shared in
              is_ok (ST.committed_save shared_storage old)
              &&
              let middle = ST.get_auth_file keyring_home in
              Unix.symlink (ST.get_auth_file shared) middle;
              Unix.symlink middle (ST.get_auth_file writer_home);
              let mock = mock_keyring () in
              let storage = storage_with mock keyring_home M.Keyring kind in
              (* Fork before taking the write guard: the child
                 must not inherit a locked in-process mutex. *)
              let go_r, go_w = Unix.pipe () in
              let ready_r, ready_w = Unix.pipe () in
              let release_r, release_w = Unix.pipe () in
              let pid =
                match Unix.fork () with
                | 0 ->
                    Unix.close go_w;
                    Unix.close ready_r;
                    Unix.close release_w;
                    let buf = Bytes.create 1 in
                    ignore (Unix.read go_r buf 0 1);
                    let writer = file_storage writer_home in
                    (match
                       ( ST.committed_lock_for_write writer,
                         ST.committed_lock writer )
                     with
                    | Ok unlock_write, Ok unlock_commit ->
                        if
                          ST.committed_load_account_grant writer
                          = Ok (Some old)
                        then
                          ignore
                            (Unix.write ready_w (Bytes.of_string "R") 0 1);
                        ignore (Unix.read release_r buf 0 1);
                        ignore (ST.committed_save writer new_auth);
                        unlock_commit ();
                        unlock_write ()
                    | _ -> ());
                    Unix._exit 0
                | pid -> pid
              in
              Unix.close go_r;
              Unix.close ready_w;
              Unix.close release_r;
              match ST.committed_lock_for_write storage with
              | Error _ ->
                  Unix.close go_w;
                  Unix.close release_w;
                  ignore (Unix.waitpid [] pid);
                  false
              | Ok release_guard ->
                  ignore (Unix.write go_w (Bytes.of_string "G") 0 1);
                  Unix.close go_w;
                  let buf = Bytes.create 1 in
                  ignore (Unix.read ready_r buf 0 1);
                  Unix.close ready_r;
                  let result = ST.committed_delete storage in
                  Unix.close release_w;
                  let child_ok =
                    match Unix.waitpid [] pid with
                    | _, Unix.WEXITED 0 -> true
                    | _ -> false
                    | exception Unix.Unix_error _ -> false
                  in
                  let step1 =
                    child_ok
                    && (match result with
                       | Error error -> error.ST.kind = "TimedOut"
                       | Ok _ -> false)
                    && (Unix.lstat middle).Unix.st_kind = Unix.S_LNK
                    && ST.committed_load shared_storage = Ok (Some new_auth)
                  in
                  let step2 =
                    ST.committed_delete storage = Ok true
                    && (try
                          ignore (Unix.lstat middle);
                          false
                        with Unix.Unix_error (Unix.ENOENT, _, _) -> true)
                    && ST.committed_load shared_storage = Ok (Some new_auth)
                  in
                  release_guard ();
                  step1 && step2)
            [ M.Direct; M.Secrets ]) );
  ]

(* ---------- saved_sessions_tests.rs (6) ---------- *)

let enable_saved storage =
  ST.policy_set_enabled storage.ST.cs_saved_accounts true

let disable_saved storage =
  ST.policy_set_enabled storage.ST.cs_saved_accounts false

let add_session storage auth =
  ST.committed_edit_sessions storage (fun document ->
      match document with
      | None -> Error (ST.other_error "no document")
      | Some doc -> (
          match ST.document_add doc auth [] with
          | Ok doc -> Ok (Some doc)
          | Error e -> Error e))

let saved_sessions_probes =
  [
    ( "independent_login_survives_refresh",
      safe (fun () ->
          List.for_all
            (fun mode ->
              let home = temp_dir () in
              let mock = mock_keyring () in
              let store = storage_with mock home mode M.Direct in
              enable_saved store;
              let first = credential "ada" "team-a" in
              let second = credential "kai" "team-b" in
              is_ok (ST.committed_save store first)
              && is_ok (add_session store second)
              && ST.committed_load store = Ok (Some first)
              &&
              let refreshed = with_refresh first "rotated" in
              is_ok (ST.committed_compare_and_save store first refreshed)
              && is_error (add_session store (credential "third" "team-c"))
              && is_error
                   (persist store (tokens_of second) None
                      (Some "rotated-kai"))
              &&
              match ST.committed_sessions store with
              | Ok (Some doc) ->
                  doc.ST.active.ST.login_auth = refreshed
                  &&
                  (match doc.ST.other_sessions with
                  | [ other ] ->
                      (tokens_of other.ST.login_auth).A.refresh_token
                      = "rotated-kai"
                  | _ -> false)
                  &&
                  (mode <> M.File
                  ||
                  let bytes = read_file (Filename.concat home "auth.json") in
                  (match ST.deserialize_auth "load" bytes with
                  | Ok legacy -> legacy = refreshed
                  | Error _ -> false)
                  &&
                  (match J.of_string bytes with
                  | Ok (J.Obj fields) -> (
                      match List.assoc_opt "other_sessions" fields with
                      | Some (J.Arr [ J.Obj other_fields ]) ->
                          List.assoc_opt "other_sessions" other_fields = None
                      | _ -> false)
                  | _ -> false)
                  &&
                  (write_file (Filename.concat home "auth.json")
                     (J.to_string (A.auth_dot_json_to_json refreshed));
                   ST.committed_load store = Ok (Some refreshed)
                   &&
                   (match ST.committed_sessions store with
                   | Ok (Some doc) -> doc.ST.other_sessions = []
                   | _ -> false)
                   && is_ok (add_session store second)))
              | _ -> false)
            [ M.File; M.Keyring; M.Auto ]) );
    ( "cli_refresh_preserves_saved_login_while_explicit_disable_uses_single_login",
      safe (fun () ->
          let home = temp_dir () in
          let desktop = file_storage home in
          let cli = file_storage home in
          let first = credential "ada" "team-a" in
          let other = credential "kai" "team-b" in
          is_ok (ST.committed_save desktop first)
          && is_error (add_session desktop other)
          && List.for_all
               (fun refresh ->
                 enable_saved desktop;
                 is_ok (add_session desktop other)
                 &&
                 (match ST.committed_sessions cli with
                 | Ok (Some doc) -> doc.ST.other_sessions = []
                 | _ -> false)
                 &&
                 let rotated = with_refresh first "rotated" in
                 is_ok (ST.committed_compare_and_save cli first rotated)
                 && ST.committed_load desktop = Ok (Some rotated)
                 && is_error
                      (ST.committed_compare_and_save cli first first)
                 &&
                 (match ST.committed_sessions desktop with
                 | Ok (Some doc) -> (
                     match doc.ST.other_sessions with
                     | [ login ] -> login.ST.login_auth = other
                     | _ -> false)
                 | _ -> false)
                 &&
                 (disable_saved desktop;
                  ST.committed_load desktop = Ok (Some rotated)
                  &&
                  (match ST.committed_sessions cli with
                  | Ok (Some doc) -> doc.ST.other_sessions = []
                  | _ -> false)
                  && ST.committed_safe_to_auto_logout cli = Ok false
                  && is_error (add_session desktop other)
                  && is_ok
                       (if refresh then
                          ST.committed_compare_and_save desktop rotated first
                        else ST.committed_save desktop first)
                  &&
                  match
                    J.of_string (read_file (Filename.concat home "auth.json"))
                  with
                  | Ok stored -> stored = A.auth_dot_json_to_json first
                  | Error _ -> false))
               [ true; false ]) );
    ( "reauth_aborts_on_keyring_read_failure_and_preserves_both_logins_on_retry",
      safe (fun () ->
          List.for_all
            (fun mode ->
              let home = temp_dir () in
              let mock = mock_keyring () in
              let store = storage_with mock home mode M.Direct in
              enable_saved store;
              let first = credential "ada" "team-a" in
              let other = credential "kai" "team-b" in
              is_ok (ST.committed_save store first)
              &&
              let key = ST.compute_store_key home in
              mock_set_error mock key invalid_keyring_error;
              ST.committed_safe_to_auto_logout store = Ok true
              && is_ok (add_session store other)
              &&
              (mock_set_error mock key invalid_keyring_error;
               ST.committed_safe_to_auto_logout store = Ok false)
              &&
              (mock_set_error mock key invalid_keyring_error;
               let updated = credential "ada" "team-c" in
               is_error (ST.committed_save store updated)
               &&
               (match ST.committed_sessions store with
               | Ok (Some doc) ->
                   doc.ST.active.ST.login_auth = first
                   &&
                   (match ST.document_login doc "kai" with
                   | Ok login -> login.ST.login_auth = other
                   | Error _ -> false)
               | _ -> false)
               && is_ok (ST.committed_save store updated)
               &&
               match ST.committed_sessions store with
               | Ok (Some doc) ->
                   doc.ST.active.ST.login_auth = updated
                   &&
                   (match ST.document_login doc "kai" with
                   | Ok login -> login.ST.login_auth = other
                   | Error _ -> false)
               | _ -> false))
            [ M.Keyring; M.Auto ]) );
    ( "explicit_sign_in_recovers_malformed_credentials",
      safe (fun () ->
          let home = temp_dir () in
          let path = Filename.concat home "auth.json" in
          let first = credential "ada" "team-a" in
          let record =
            match A.auth_dot_json_to_json first with
            | J.Obj fields ->
                J.obj (fields @ [ ("other_sessions", J.str "invalid") ])
            | _ -> J.obj []
          in
          let bytes = J.to_string record in
          write_file path bytes;
          let store = file_storage home in
          enable_saved store;
          is_error (ST.committed_load store)
          && is_error (ST.committed_safe_to_auto_logout store)
          && is_error (ST.committed_compare_and_save store first first)
          && read_file path = bytes
          && is_ok (ST.committed_save store first)
          &&
          match J.of_string (read_file path) with
          | Ok stored -> stored = A.auth_dot_json_to_json first
          | Error _ -> false) );
    ( "logout_collects_the_keyring_grant_even_when_file_cleanup_fails",
      safe (fun () ->
          let home = temp_dir () in
          let mock = mock_keyring () in
          let store = storage_with mock home M.Auto M.Direct in
          let auth = credential "ada" "team-a" in
          is_ok (ST.committed_save store auth)
          &&
          (Unix.mkdir (ST.get_auth_file home) 0o700;
           let grants = ref [] in
           is_error (ST.committed_delete_for_logout store (Some grants))
           && !grants = [ auth ])) );
    ( "logout_collects_readable_grants_with_malformed_session_metadata",
      safe (fun () ->
          let home = temp_dir () in
          let store = file_storage home in
          let auth = credential "ada" "team-a" in
          let record =
            match A.auth_dot_json_to_json auth with
            | J.Obj fields ->
                J.obj (fields @ [ ("other_sessions", J.str "invalid") ])
            | _ -> J.obj []
          in
          write_file (ST.get_auth_file home) (J.to_string record);
          let grants = ref [] in
          ST.committed_delete_for_logout store (Some grants) = Ok true
          && !grants = [ auth ]) );
  ]

let probes =
  policy_probes @ storage_remainder_probes @ storage_error_probes
  @ storage_commit_probes @ saved_sessions_probes

let extra_probes = []

let production_agrees () =
  List.length probes = registry_count && List.for_all snd probes
