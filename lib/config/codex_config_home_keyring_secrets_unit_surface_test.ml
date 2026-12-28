(* Upstream unit-test assertion-semantics pins for the
   config-adjacent crates codex-home (7 fns), keyring-store
   (9 fns) and secrets (12 fns): a separate series beside
   the 640-case registry (config + cloud-config +
   model-provider-info) and the features-crate series,
   same convention as the features transcription.

   Lion four-class split of the 28:
   - pure semantic: keyring error display/classify (9,
     incl. the macOS/Linux cfg arms, run through the
     platform-parameterized native-code model) and the
     secrets sanitizer bearer arms (2);
   - mock IO: codex-home instructions (7, real temp-home
     filesystem through the production metadata/read
     gates) and secrets local store (9, mock keyring +
     real temp-home age files) plus environment-id (1);
   - blocked: 0 (no live keyring, network or credential
     case in these files);
   - implementation detail: concurrent cold-read thread
     interleaving inside shared_namespace_caches... is
     pinned by its observable outcome (one shared snapshot
     identity), not by thread scheduling.

   Negative probes ride inside the checks: credential
   payloads absent from error formatting, cache never
   serving plaintext after file removal / key rotation /
   keyring error, bearer false positives unchanged. *)

module Inj = Codex_config.Codex_config_callback_boundaries
module Home = Codex_config.Codex_config_headers_helper_keyring
module Secrets = Codex_config.Codex_config_secrets_local_store
module Sanitizer = Codex_config.Codex_config_feature_configs
module Crypto = Codex_config.Codex_config_tls_crypto

let results : (string, bool) Hashtbl.t = Hashtbl.create 32

let check name ok =
  Hashtbl.replace results name ok;
  if not ok then Printf.printf "FAIL %s\n%!" name

let temp_home () =
  let dir =
    Filename.temp_file "occx-config-home-" ""
  in
  Unix.unlink dir;
  Unix.mkdir dir 0o700;
  dir

let write_file path contents =
  let channel = open_out_bin path in
  Fun.protect
    ~finally:(fun () -> close_out_noerr channel)
    (fun () -> output_string channel contents)

let read_file path =
  let channel = open_in_bin path in
  Fun.protect
    ~finally:(fun () -> close_in_noerr channel)
    (fun () -> In_channel.input_all channel)

let contains text needle =
  let n = String.length text and m = String.length needle in
  let rec go i =
    i + m <= n && (String.sub text i m = needle || go (i + 1))
  in
  m = 0 || go 0

(* ---------- codex-home instructions (7) ---------- *)

let load_home state home =
  Home.provider_load_from_home_fs20 state ~home

let instructions_text loaded =
  match loaded.Home.li20_instructions with
  | Some instructions -> Some instructions.Home.in20_text
  | None -> None

let instructions_source loaded =
  match loaded.Home.li20_instructions with
  | Some instructions -> Some instructions.Home.in20_source
  | None -> None

let () =
  let home = temp_home () in
  let loaded, _ = load_home Home.provider_state20_empty home in
  check "missing_files_return_no_instructions"
    (loaded.Home.li20_instructions = None
    && loaded.Home.li20_warnings = [])

let () =
  let home = temp_home () in
  write_file (home ^ "/AGENTS.md") "default";
  write_file (home ^ "/AGENTS.override.md") "override";
  let loaded, _ = load_home Home.provider_state20_empty home in
  check "override_takes_precedence_over_default"
    (instructions_text loaded = Some "override"
    && instructions_source loaded = Some (home ^ "/AGENTS.override.md")
    && loaded.Home.li20_warnings = [])

let () =
  let home = temp_home () in
  write_file (home ^ "/AGENTS.override.md") " \n\t";
  write_file (home ^ "/AGENTS.md") "\n  default instructions  \n";
  let loaded, _ = load_home Home.provider_state20_empty home in
  check "empty_override_falls_back_to_trimmed_default"
    (instructions_text loaded = Some "default instructions"
    && instructions_source loaded = Some (home ^ "/AGENTS.md")
    && loaded.Home.li20_warnings = [])

let () =
  let home = temp_home () in
  Unix.mkdir (home ^ "/AGENTS.override.md") 0o700;
  write_file (home ^ "/AGENTS.md") "default";
  let loaded, _ = load_home Home.provider_state20_empty home in
  check "directory_override_falls_back_to_default"
    (instructions_text loaded = Some "default"
    && instructions_source loaded = Some (home ^ "/AGENTS.md")
    && loaded.Home.li20_warnings = [])

let symlink_loop path =
  Unix.symlink (Filename.basename path) path

let () =
  let home = temp_home () in
  let override_path = home ^ "/AGENTS.override.md" in
  symlink_loop override_path;
  write_file (home ^ "/AGENTS.md") "default";
  let warning =
    Printf.sprintf
      "Failed to read global AGENTS.md instructions from `%s`: Too many \
       levels of symbolic links (os error 40)"
      override_path
  in
  let first, state = load_home Home.provider_state20_empty home in
  (* a clone shares the warning history: second load is silent *)
  let second, state = load_home state home in
  Unix.unlink override_path;
  let third, state = load_home state home in
  symlink_loop override_path;
  let fourth, _ = load_home state home in
  check "recoverable_override_read_error_warns_and_falls_back_to_default"
    (instructions_text first = Some "default"
    && first.Home.li20_warnings = [ warning ]
    && instructions_text second = Some "default"
    && second.Home.li20_warnings = []
    && instructions_text third = Some "default"
    && third.Home.li20_warnings = []
    && instructions_text fourth = Some "default"
    && fourth.Home.li20_warnings = [ warning ])

let () =
  let home = temp_home () in
  let path = home ^ "/AGENTS.md" in
  write_file path "initial";
  let initial, state = load_home Home.provider_state20_empty home in
  Unix.unlink path;
  symlink_loop path;
  let failed, state = load_home state home in
  let again, state = load_home state home in
  Unix.unlink path;
  write_file path "recovered";
  let recovered, state = load_home state home in
  write_file path " \n";
  let cleared, state = load_home state home in
  Unix.unlink path;
  symlink_loop path;
  let failed_after_clear, state = load_home state home in
  Unix.unlink path;
  let gone, _ = load_home state home in
  check "failed_refresh_retains_last_success_until_recovery_or_removal"
    (instructions_text initial = Some "initial"
    && failed.Home.li20_instructions = initial.Home.li20_instructions
    && List.length failed.Home.li20_warnings = 1
    && again = initial
    && instructions_text recovered = Some "recovered"
    && recovered.Home.li20_warnings = []
    && cleared.Home.li20_instructions = None
    && cleared.Home.li20_warnings = []
    && failed_after_clear.Home.li20_instructions = None
    && List.length failed_after_clear.Home.li20_warnings = 1
    && gone.Home.li20_instructions = None
    && gone.Home.li20_warnings = [])

let () =
  let home = temp_home () in
  write_file (home ^ "/AGENTS.md") "global\xff doc";
  let loaded, _ = load_home Home.provider_state20_empty home in
  check "invalid_utf8_is_lossy"
    (instructions_text loaded = Some "global\xef\xbf\xbd doc"
    && instructions_source loaded = Some (home ^ "/AGENTS.md")
    && loaded.Home.li20_warnings = [])

(* ---------- keyring-store error surface (9) ---------- *)

let () =
  let cases =
    [ (Inj.Keyring_ambiguous 1, "Entry is matched by 1 credentials",
       "ambiguous");
      (Inj.Keyring_bad_encoding, "Data is not UTF-8 encoded",
       "bad_encoding") ]
  in
  check "payload_bearing_errors_redact_credentials_and_end_the_source_chain"
    (List.for_all
       (fun (error, message, reason) ->
         Home.credential_error_failure_reason20 error = Some reason
         && Home.credential_error_display20 error = message
         && Home.credential_error_debug20 error = message
         && not (Home.credential_error_has_source20 error)
         && not (contains message "private-credential-value"))
       cases)

let () =
  let error =
    Inj.Keyring_platform_failure
      ("Platform secure storage failure: permission denied by keyring",
       None)
  in
  check "debug_preserves_native_error_details"
    (Home.credential_error_debug20 error
     = "Platform secure storage failure: permission denied by keyring")

let () =
  let cases =
    [ ( Inj.Keyring_no_storage_access
          ("No access to the platform secure storage: locked timeout \
            access denied", None),
        [ Home.Chain_io Inj.Io_other ],
        Inj.Io_other );
      ( Inj.Keyring_platform_failure
          ("Platform secure storage failure: private account", None),
        [ Home.Chain_io Inj.Io_timed_out ],
        Inj.Io_timed_out );
      ( Inj.Keyring_platform_failure
          ("Platform secure storage failure: private D-Bus socket", None),
        [ Home.Chain_arc_io Inj.Io_permission_denied ],
        Inj.Io_permission_denied );
      ( Inj.Keyring_invalid "private account: private reason",
        [ Home.Chain_opaque ],
        Inj.Io_other ) ]
  in
  check "preserves_typed_causes_without_guessing_from_messages"
    (List.for_all
       (fun (error, chain, expected) ->
         Home.credential_error_failure_reason20 error = None
         && Home.credential_error_to_io20 error chain = (expected, error))
       cases)

let () =
  let error = Inj.Keyring_too_long ("private account", 32) in
  check "length_error_omits_attribute_and_limit"
    (Home.credential_error_failure_reason20 error = Some "too_long")

let () =
  let cases =
    [ (-25299, Some "duplicate_entry");
      (-25308, Some "interaction_not_allowed");
      (-128, Some "user_canceled");
      (-25295, None) ]
  in
  check "keychain_details_preserve_the_original_io_kind"
    (List.for_all
       (fun (code, reason) ->
         let error =
           Inj.Keyring_platform_failure
             ("Platform secure storage failure: native", Some code)
         in
         Home.credential_error_failure_reason20 error = reason
         && Home.classify_error_chain20
              [ Home.Chain_credential error;
                Home.Chain_native (Inj.Native_macos_security code) ]
            = Inj.Io_other)
       cases)

let () =
  let error =
    Inj.Keyring_no_storage_access
      ("No access to the platform secure storage: locked", None)
  in
  check "classifies_native_backend_errors"
    (Home.classify_error_chain20
       [ Home.Chain_credential error;
         Home.Chain_native Inj.Native_linux_secret_service_locked ]
     = Inj.Io_would_block)

let () =
  let error =
    Inj.Keyring_platform_failure
      ("Platform secure storage failure: unavailable", None)
  in
  check "unavailable_secret_service_is_not_connected"
    (fst
       (Home.credential_error_to_io20 error
          [ Home.Chain_native
              Inj.Native_linux_secret_service_unavailable ])
     = Inj.Io_not_connected)

let () =
  let error =
    Inj.Keyring_platform_failure
      ("Platform secure storage failure: private D-Bus socket", None)
  in
  check "secret_service_dbus_io_error_preserves_its_kind"
    (fst
       (Home.credential_error_to_io20 error
          [ Home.Chain_linux_secret_service_other;
            Home.Chain_io Inj.Io_permission_denied ])
     = Inj.Io_permission_denied)

let () =
  let error =
    Inj.Keyring_no_storage_access
      ("No access to the platform secure storage: read only", Some (-25292))
  in
  check "read_only_keychain_is_permission_denied"
    (fst
       (Home.credential_error_to_io20 error
          [ Home.Chain_native (Inj.Native_macos_security (-25292)) ])
     = Inj.Io_permission_denied)

(* ---------- secrets sanitizer (2) ---------- *)

let () =
  let cases =
    [ ("Bearer abcdefghijklmnop", "Bearer [REDACTED_SECRET]");
      ("Bearer abcdefghijklmno.p_q-r~s/t+u=",
       "Bearer [REDACTED_SECRET]");
      ("Bearer abcdefghijklmnop; echo done",
       "Bearer [REDACTED_SECRET]; echo done");
      ( "authorization: bEaReR\tabcdefghijklmnop",
        "authorization: Bearer [REDACTED_SECRET]" );
      ("Bearer   abcdefghijklmnop", "Bearer [REDACTED_SECRET]") ]
  in
  check "redacts_supported_bearer_tokens"
    (List.for_all
       (fun (input, expected) ->
         Sanitizer.redact_secrets21 input = expected)
       cases)

let () =
  let cases =
    [ "Bearer short good news";
      "Bearer abcdefghijklmno";
      "NotABearer abcdefghijklmnop";
      "Bearerabcdefghijklmnop";
      "Bearer\nabcdefghijklmnop";
      "Bearer\xc2\xa0abcdefghijklmnop";
      "Bearer abcdefghijklm\xe2\x84\xaaop" ]
  in
  check "avoids_bearer_false_positives"
    (List.for_all
       (fun input -> Sanitizer.redact_secrets21 input = input)
       cases)

(* ---------- secrets local store (10) ---------- *)

let name raw =
  match Secrets.secret_name_of_string raw with
  | Ok name -> name
  | Error error -> failwith error.Secrets.message

let ok_exn = function
  | Ok value -> value
  | Error error -> failwith error.Secrets.message

let mock_keyring () =
  let store = ref Home.mock_empty20 in
  (store, Secrets.keyring_store_of_mock store)

let () =
  let home = temp_home () in
  let canonical = Unix.realpath home in
  let hex = Crypto.hex_of_string (Crypto.sha256 canonical) in
  check "environment_id_fallback_has_cwd_prefix"
    (Secrets.environment_id_from_cwd home
     = "cwd-" ^ String.sub hex 0 12)

let () =
  let home = temp_home () in
  let _store, keyring = mock_keyring () in
  let manager =
    Secrets.manager_with_keyring ~codex_home:home ~keyring
      Secrets.Managed_secrets
  in
  let secret = name "GITHUB_TOKEN" in
  ok_exn (Secrets.manager_set manager Secrets.Global secret "token-1");
  let got = ok_exn (Secrets.manager_get manager Secrets.Global secret) in
  let listed = ok_exn (Secrets.manager_list manager None) in
  let deleted =
    ok_exn (Secrets.manager_delete manager Secrets.Global secret)
  in
  let after = ok_exn (Secrets.manager_get manager Secrets.Global secret) in
  check "manager_round_trips_local_backend"
    (got = Some "token-1"
    && List.length listed = 1
    && (List.hd listed).Secrets.entry_name = secret
    && deleted && after = None)

let () =
  let home = temp_home () in
  let _store, keyring = mock_keyring () in
  let backend =
    Secrets.make_backend ~codex_home:home ~keyring Secrets.Managed_secrets
  in
  let passphrase = ok_exn (Secrets.load_or_create_passphrase backend) in
  ok_exn
    (Secrets.save_file backend
       { Secrets.file_version = Secrets.secrets_version + 1;
         Secrets.file_secrets = [] }
       passphrase);
  let ciphertext =
    match ok_exn (Secrets.read_snapshot backend) with
    | Some ciphertext -> ciphertext
    | None -> failwith "file was saved"
  in
  let outcome = Secrets.open_snapshot backend ciphertext in
  check "load_file_rejects_newer_schema_versions"
    (match outcome with
     | Error error ->
         Secrets.local_failure error = Some ("version_check", None)
         && contains error.Secrets.message "newer than supported version"
     | Ok _ -> false)

let () =
  let home = temp_home () in
  let store, keyring = mock_keyring () in
  let account =
    Secrets.compute_keyring_account ~codex_home:home
      Secrets.Managed_secrets
  in
  store :=
    Home.mock_set_error20 !store account
      (Inj.Keyring_invalid "error: load");
  let backend =
    Secrets.make_backend ~codex_home:home ~keyring Secrets.Managed_secrets
  in
  let outcome =
    Secrets.set_secret backend Secrets.Global (name "TEST_SECRET")
      "secret-value"
  in
  check "set_fails_when_keyring_is_unavailable"
    (match outcome with
     | Error error ->
         contains error.Secrets.message
           "failed to load secrets key from keyring"
     | Ok () -> false)

let () =
  let home = temp_home () in
  let _store, keyring = mock_keyring () in
  let backend =
    Secrets.make_backend ~codex_home:home ~keyring Secrets.Managed_secrets
  in
  let secret = name "TEST_SECRET" in
  ok_exn (Secrets.set_secret backend Secrets.Global secret "one");
  ok_exn (Secrets.set_secret backend Secrets.Global secret "two");
  let entries =
    Sys.readdir (Secrets.secrets_dir backend) |> Array.to_list
  in
  let mcp_backend =
    Secrets.make_backend ~codex_home:home ~keyring Secrets.Mcp_oauth
  in
  check "save_file_does_not_leave_temp_files"
    (entries = [ "local.age" ]
    && ok_exn (Secrets.get_secret backend Secrets.Global secret)
       = Some "two"
    && Secrets.decrypted_cache_path mcp_backend
       <> Some (Secrets.secrets_path backend))

let () =
  let home = temp_home () in
  let store, keyring = mock_keyring () in
  let codex_auth =
    Secrets.make_backend ~codex_home:home ~keyring Secrets.Codex_auth
  in
  let mcp =
    Secrets.make_backend ~codex_home:home ~keyring Secrets.Mcp_oauth
  in
  let gateway =
    Secrets.make_backend ~codex_home:home ~keyring Secrets.Gateway_oauth
  in
  let secret = name "TEST_SECRET" in
  ok_exn
    (Secrets.set_secret codex_auth Secrets.Global secret "codex-auth-value");
  ok_exn (Secrets.set_secret mcp Secrets.Global secret "mcp-value");
  ok_exn
    (Secrets.set_secret gateway Secrets.Global secret "gateway-value");
  let auth_value =
    ok_exn (Secrets.get_secret codex_auth Secrets.Global secret)
  in
  let mcp_cache_elsewhere =
    Secrets.decrypted_cache_path mcp
    <> Some (Secrets.secrets_path codex_auth)
  in
  let mcp_value = ok_exn (Secrets.get_secret mcp Secrets.Global secret) in
  let files_ok =
    Sys.file_exists (home ^ "/secrets/codex_auth.age")
    && Sys.file_exists (home ^ "/secrets/mcp_oauth.age")
    && not (Sys.file_exists (home ^ "/secrets/local.age"))
    && Sys.file_exists (home ^ "/secrets/gateway_oauth.age")
  in
  (* primary-auth key removal must not break the gateway file *)
  let account =
    Secrets.compute_keyring_account ~codex_home:home Secrets.Codex_auth
  in
  let store', deleted =
    Home.mock_delete20 !store ~service:Secrets.keyring_service ~account
  in
  store := store';
  let gateway_value =
    ok_exn (Secrets.get_secret gateway Secrets.Global secret)
  in
  check "local_namespaces_write_separate_files"
    (auth_value = Some "codex-auth-value"
    && mcp_cache_elsewhere && mcp_value = Some "mcp-value" && files_ok
    && deleted = Ok true
    && gateway_value = Some "gateway-value")

let cache_identity backend =
  match Secrets.decrypted_cache_file backend with
  | Some file -> file
  | None -> failwith "credentials should be cached"

let () =
  let secret = name "TEST_SECRET" in
  let per_namespace namespace =
    let home = temp_home () in
    let _store, keyring = mock_keyring () in
    let first =
      Secrets.make_backend ~codex_home:home ~keyring namespace
    in
    let second =
      Secrets.make_backend ~codex_home:home ~keyring namespace
    in
    ok_exn (Secrets.set_secret first Secrets.Global secret "one");
    let original_ciphertext = read_file (Secrets.secrets_path first) in
    Secrets.clear_decrypted_cache first;
    let first_read =
      ok_exn (Secrets.get_secret first Secrets.Global secret)
    in
    let first_cached = cache_identity first in
    let second_read =
      ok_exn (Secrets.get_secret second Secrets.Global secret)
    in
    let second_cached = cache_identity second in
    let reread = ok_exn (Secrets.get_secret second Secrets.Global secret) in
    let same_after_reread = cache_identity first == first_cached in
    ok_exn (Secrets.set_secret first Secrets.Global secret "two");
    let updated_cached = cache_identity first in
    let second_two =
      ok_exn (Secrets.get_secret second Secrets.Global secret)
    in
    let same_updated = cache_identity first == updated_cached in
    (* another process replaces the file behind the cache *)
    write_file (Secrets.secrets_path first) original_ciphertext;
    let external_read =
      ok_exn (Secrets.get_secret second Secrets.Global secret)
    in
    let deleted =
      ok_exn (Secrets.delete_secret first Secrets.Global secret)
    in
    let deleted_cached = cache_identity first in
    let after_delete =
      ok_exn (Secrets.get_secret second Secrets.Global secret)
    in
    first_read = Some "one" && second_read = Some "one"
    && first_cached == second_cached
    && reread = Some "one" && same_after_reread
    && not (first_cached == updated_cached)
    && second_two = Some "two" && same_updated
    && external_read = Some "one"
    && deleted && after_delete = None
    && cache_identity first == deleted_cached
  in
  check "shared_namespace_caches_reuse_plaintext_and_detect_ciphertext_changes"
    (List.for_all per_namespace
       [ Secrets.Managed_secrets; Secrets.Codex_auth; Secrets.Mcp_oauth ])

let () =
  let secret = name "TEST_SECRET" in
  let per_namespace namespace =
    let home = temp_home () in
    let store, keyring = mock_keyring () in
    let backend = Secrets.make_backend ~codex_home:home ~keyring namespace in
    ok_exn (Secrets.set_secret backend Secrets.Global secret "original");
    let first_read =
      ok_exn (Secrets.get_secret backend Secrets.Global secret)
    in
    let ciphertext = read_file (Secrets.secrets_path backend) in
    let account =
      Secrets.compute_keyring_account ~codex_home:home namespace
    in
    let original_key =
      match
        Home.mock_load20 !store ~service:Secrets.keyring_service ~account
      with
      | _, Ok (Some key) -> key
      | _ -> failwith "persisted encryption key"
    in
    (* a cached snapshot cannot make a removed file exist *)
    Unix.unlink (Secrets.secrets_path backend);
    let removed_read =
      ok_exn (Secrets.get_secret backend Secrets.Global secret)
    in
    let removed_list = ok_exn (Secrets.list_secrets backend None) in
    write_file (Secrets.secrets_path backend) ciphertext;
    let restored_read =
      ok_exn (Secrets.get_secret backend Secrets.Global secret)
    in
    (* neither a changed key nor a keyring error reuses plaintext *)
    let store', _ =
      Home.mock_delete20 !store ~service:Secrets.keyring_service ~account
    in
    store := store';
    let missing_key_read =
      Secrets.get_secret backend Secrets.Global secret
    in
    let missing_key_set =
      Secrets.set_secret backend Secrets.Global secret "replacement"
    in
    let key_still_absent =
      match
        Home.mock_load20 !store ~service:Secrets.keyring_service ~account
      with
      | _, Ok None -> true
      | _ -> false
    in
    let replacement_key = ok_exn (Secrets.generate_passphrase ()) in
    let store', _ =
      Home.mock_save20 !store ~service:Secrets.keyring_service ~account
        ~value:replacement_key
    in
    store := store';
    let rotated_read = Secrets.get_secret backend Secrets.Global secret in
    let store', _ =
      Home.mock_save20 !store ~service:Secrets.keyring_service ~account
        ~value:original_key
    in
    store := store';
    let original_again =
      ok_exn (Secrets.get_secret backend Secrets.Global secret)
    in
    store :=
      Home.mock_set_error20 !store account
        (Inj.Keyring_platform_failure
           ("Platform secure storage failure: keyring is locked", None));
    let locked_read = Secrets.get_secret backend Secrets.Global secret in
    write_file (Secrets.secrets_path backend) "invalid ciphertext";
    let invalid_read = Secrets.get_secret backend Secrets.Global secret in
    write_file (Secrets.secrets_path backend) ciphertext;
    let final_read =
      ok_exn (Secrets.get_secret backend Secrets.Global secret)
    in
    let snapshot =
      match ok_exn (Secrets.read_snapshot backend) with
      | Some ciphertext -> ciphertext
      | None -> failwith "stored ciphertext"
    in
    ok_exn (Secrets.set_secret backend Secrets.Global secret "replacement");
    let snapshot_value =
      ok_exn (Secrets.snapshot_get backend snapshot Secrets.Global secret)
    in
    let current_value =
      ok_exn (Secrets.get_secret backend Secrets.Global secret)
    in
    first_read = Some "original"
    && removed_read = None && removed_list = []
    && restored_read = Some "original"
    && Result.is_error missing_key_read
    && (match missing_key_set with
        | Error error ->
            Secrets.local_failure error = Some ("key_missing", None)
        | Ok () -> false)
    && key_still_absent
    && (match rotated_read with
        | Error error ->
            Secrets.local_failure error
            = Some ("decrypt", Some "decryption_failed")
        | Ok _ -> false)
    && original_again = Some "original"
    && Result.is_error locked_read
    && Result.is_error invalid_read
    && final_read = Some "original"
    && snapshot_value = Some "original"
    && current_value = Some "replacement"
  in
  check "cached_reads_check_file_presence_key_rotation_and_keyring_errors"
    (List.for_all per_namespace
       [ Secrets.Managed_secrets; Secrets.Codex_auth ])

let () =
  let secret = name "TEST_SECRET" in
  let homes = [ temp_home (); temp_home () ] in
  let _store, keyring = mock_keyring () in
  let backends =
    List.concat
      (List.mapi
         (fun index home ->
           List.map
             (fun (namespace, label) ->
               let backend =
                 Secrets.make_backend ~codex_home:home ~keyring namespace
               in
               let value = Printf.sprintf "%d-%s" index label in
               ok_exn
                 (Secrets.set_secret backend Secrets.Global secret value);
               (backend, value))
             [ (Secrets.Managed_secrets, "ManagedSecrets");
               (Secrets.Codex_auth, "CodexAuth");
               (Secrets.Mcp_oauth, "McpOAuth") ])
         homes)
  in
  let verify (backend, value) =
    ok_exn (Secrets.get_secret backend Secrets.Global secret) = Some value
    && ok_exn (Secrets.list_secrets backend (Some Secrets.Global))
       = [ { Secrets.entry_scope = Secrets.Global;
             Secrets.entry_name = secret } ]
  in
  check "shared_caches_keep_homes_and_namespaces_isolated"
    (List.for_all verify (List.rev backends)
    && List.for_all verify backends)

let () =
  let secret = name "TEST_SECRET" in
  let per_namespace namespace =
    let home = temp_home () in
    let _store, keyring = mock_keyring () in
    let backend = Secrets.make_backend ~codex_home:home ~keyring namespace in
    ok_exn (Secrets.set_secret backend Secrets.Global secret "committed");
    let committed = cache_identity backend in
    let clone_read =
      ok_exn
        (Secrets.get_secret (Secrets.clone_backend backend) Secrets.Global
           secret)
    in
    let retained_after_read = cache_identity backend == committed in
    (* a directory at the destination fails the atomic replace *)
    let path = Secrets.secrets_path backend in
    let backup = home ^ "/committed.age" in
    Unix.rename path backup;
    Unix.mkdir path 0o700;
    let attempted = Secrets.empty_secrets_file in
    let passphrase = ok_exn (Secrets.load_or_create_passphrase backend) in
    let failed_save = Secrets.save_file backend attempted passphrase in
    let retained_after_failure = cache_identity backend == committed in
    Unix.rmdir path;
    Unix.rename backup path;
    let final_read =
      ok_exn (Secrets.get_secret backend Secrets.Global secret)
    in
    clone_read = Some "committed" && retained_after_read
    && (match failed_save with
        | Error error ->
            Secrets.local_failure error = Some ("file_replace", None)
        | Ok () -> false)
    && retained_after_failure
    && final_read = Some "committed"
  in
  check "saves_cache_committed_contents_and_preserve_them_after_a_failed_commit"
    (List.for_all per_namespace
       [ Secrets.Managed_secrets;
         Secrets.Codex_auth;
         Secrets.Mcp_oauth;
         Secrets.Gateway_oauth ])

let registry =
  [ "missing_files_return_no_instructions";
    "override_takes_precedence_over_default";
    "empty_override_falls_back_to_trimmed_default";
    "directory_override_falls_back_to_default";
    "recoverable_override_read_error_warns_and_falls_back_to_default";
    "failed_refresh_retains_last_success_until_recovery_or_removal";
    "invalid_utf8_is_lossy";
    "payload_bearing_errors_redact_credentials_and_end_the_source_chain";
    "debug_preserves_native_error_details";
    "preserves_typed_causes_without_guessing_from_messages";
    "length_error_omits_attribute_and_limit";
    "keychain_details_preserve_the_original_io_kind";
    "classifies_native_backend_errors";
    "unavailable_secret_service_is_not_connected";
    "secret_service_dbus_io_error_preserves_its_kind";
    "read_only_keychain_is_permission_denied";
    "environment_id_fallback_has_cwd_prefix";
    "manager_round_trips_local_backend";
    "load_file_rejects_newer_schema_versions";
    "set_fails_when_keyring_is_unavailable";
    "save_file_does_not_leave_temp_files";
    "local_namespaces_write_separate_files";
    "shared_namespace_caches_reuse_plaintext_and_detect_ciphertext_changes";
    "redacts_supported_bearer_tokens";
    "avoids_bearer_false_positives";
    "cached_reads_check_file_presence_key_rotation_and_keyring_errors";
    "shared_caches_keep_homes_and_namespaces_isolated";
    "saves_cache_committed_contents_and_preserve_them_after_a_failed_commit" ]

let () =
  let failures =
    List.filter
      (fun name -> Hashtbl.find_opt results name <> Some true)
      registry
  in
  Printf.printf
    "%d home/keyring/secrets unit cases registered; %d checks executed, \
     %d failures\n%!"
    (List.length registry) (Hashtbl.length results)
    (List.length failures);
  List.iter (fun name -> Printf.printf "REGISTRY FAIL %s\n%!" name) failures;
  if failures <> [] then exit 1
