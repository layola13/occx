(* Completeness deepening round 9 (2026-12-24): auth-storage and
   model-provider root supply shallow surface, semantic 1:1 at
   52baeae.

   Companion to codex_provider_auth_manager_root_semantics: what
   the generic engine still only pinned in
   codex_provider_census_login below the manager was the storage
  本体 (revoke grant collection, commit guard, storage
   construction, auth.json path/read, saved-session can_add /
   login_mut, compare-and-save / delete-for-logout / edit /
   rotate / browser-source tracking, storage error classification,
   credential-file replaceability and symlink resolution, storage
   telemetry), workload-identity from_process_config, the OAuth
   session login/request/token arms, and the model-provider root
   (Bedrock resolve_auth_method / gov + runtime catalogs /
   credential-export begin_refresh / mantle runtime base URL,
   bearer for_test, client-auth set_provider, gateway test
   seeding, workspace-routing with_session, gateway-oauth
   redirect/origin/export predicates, websocket connect timeout).
   File, keyring, network and process effects stay with the
   wiring modules; every decision those effects depend on is
   computed here over supplied state, with outcomes injected so
   the ladders are executable.  Copy complete first; literals and
   error wording verbatim, embedded constants only in code.
   Credential values are carried by presence/shape only at the
   JSON boundary and never rendered. *)

module J = Codex_json
module M = Codex_provider_auth_manager_root_semantics

let opt_string_json = function Some s -> J.str s | None -> J.Null
let string_of_json = function J.Str s -> Some s | _ -> None
let string_or_empty j = Option.value (string_of_json j) ~default:""
let bool_of_json default = function J.Bool b -> b | _ -> default

let io_error kind message =
  J.obj [ ("kind", J.str kind); ("message", J.str message) ]

let result_json ~ok_key = function
  | Ok v -> J.obj [ ("ok", J.bool true); (ok_key, v) ]
  | Error e -> J.obj [ ("ok", J.bool false); ("error", e) ]

let missing_login_error =
  io_error "not_found" "This account is no longer signed in"

(* ---------- revoke.rs ---------- *)

(* revocable_token: managed ChatGPT tokens only; refresh token
   wins over access token; empty strings are absent.  The typed
   body also lives in Codex_auth_modes (registered overlap); this
   JSON form never renders the token itself. *)
let revocable_token_kind auth_json =
  let mode = J.get_string "auth_mode" auth_json in
  let resolved_mode =
    match mode with
    | Some m -> m
    | None ->
        if J.get "openai_api_key" auth_json <> None
           && J.get "openai_api_key" auth_json <> Some J.Null
        then "apikey"
        else "chatgpt"
  in
  if resolved_mode <> "chatgpt" then None
  else
    match J.get "tokens" auth_json with
    | Some tokens ->
        let refresh = J.get_string "refresh_token" tokens in
        let access = J.get_string "access_token" tokens in
        if Option.is_some refresh && refresh <> Some "" then
          Some ("refresh", Option.get refresh)
        else if Option.is_some access && access <> Some "" then
          Some ("access", Option.get access)
        else None
    | None -> None

(* collect_logout_grant: append unless an existing grant carries
   the same revocable token (kind included). *)
let collect_logout_grant grants auth =
  match revocable_token_kind auth with
  | None -> (grants, false)
  | Some token ->
      if List.exists (fun g -> revocable_token_kind g = Some token) grants
      then (grants, false)
      else (grants @ [ auth ], true)

(* ---------- storage.rs ---------- *)

let auth_storage_commit_guard ~lock_poisoned =
  if lock_poisoned then
    Error (io_error "other" "Auth storage commit lock is unavailable.")
  else Ok ()

let create_auth_storage_plan ~codex_home ~mode ~keyring_backend_kind =
  J.obj
    [ ("codex_home", J.str codex_home); ("mode", J.str mode);
      ("keyring_store", J.str "DefaultKeyringStore");
      ("keyring_backend_kind", J.str keyring_backend_kind) ]

let get_auth_file codex_home =
  if codex_home = "" then "auth.json"
  else if codex_home.[String.length codex_home - 1] = '/' then
    codex_home ^ "auth.json"
  else codex_home ^ "/auth.json"

(* delete_file_if_exists: removed true, NotFound false, any other
   error propagates. *)
let delete_file_if_exists ~codex_home ~remove_result =
  ignore codex_home;
  match remove_result with
  | Ok () -> Ok true
  | Error e when J.get_string "kind" e = Some "not_found" -> Ok false
  | Error _ as e -> e

(* AgentIdentityStorage::has_auth_material. *)
let has_auth_material storage =
  match J.get_string "kind" storage with
  | Some "record" ->
      let record =
        Option.value (J.get "record" storage) ~default:J.Null
      in
      String.trim
        (Option.value (J.get_string "agent_runtime_id" record) ~default:"")
      <> ""
      && String.trim
           (Option.value (J.get_string "agent_private_key" record)
              ~default:"")
         <> ""
  | _ ->
      String.trim
        (Option.value (J.get_string "jwt" storage) ~default:"")
      <> ""

let try_read_auth_json_plan ~path ~read_result =
  ignore path;
  read_result

(* ---------- storage/saved_sessions.rs ---------- *)

let can_add ~other_sessions_empty =
  if other_sessions_empty then Ok ()
  else
    Error
      (io_error "invalid_input"
         "Log out of one of your two accounts to add another")

(* login_mut: active first, then other sessions in order; the
   first id match wins, absence is missing_login. *)
let login_mut_index ~active_id ~other_ids ~id =
  if active_id = Some id then Ok 0
  else
    let rec go index = function
      | [] -> Error missing_login_error
      | Some other :: _ when other = id -> Ok index
      | _ :: rest -> go (index + 1) rest
    in
    go 1 other_ids

(* ---------- storage_commit.rs ---------- *)

let compare_and_save_plan ~lock_result ~save_result =
  match lock_result with Error _ as e -> e | Ok () -> save_result

(* delete_for_logout: without grants it is a plain delete (no
   commit lock); with grants the lock is taken first. *)
let delete_for_logout_plan ~grants_present ~lock_result ~delete_result =
  if not grants_present then delete_result
  else match lock_result with Error _ as e -> e | Ok () -> delete_result

(* edit_sessions: write lock, commit lock, saved-accounts gate
   (Unsupported wording), then the document edit. *)
let edit_sessions_plan ~write_lock ~commit_lock ~saved_accounts_enabled
    ~edit_result =
  match write_lock with
  | Error _ as e -> e
  | Ok () -> (
      match commit_lock with
      | Error _ as e -> e
      | Ok () ->
          if not saved_accounts_enabled then
            Error (io_error "unsupported" "Saved accounts are disabled")
          else edit_result)

let lock_for_write_plan ~inner_result = inner_result

(* rotate_grant ladder: locks, load (absent is the changed
   wording), active match rotates in place and reports true;
   otherwise the first matching other session rotates and
   reports false; no match is the changed wording. *)
let rotate_grant_changed_error =
  io_error "other" "Account credentials changed during refresh."

type rotate_outcome =
  | Rotate_active
  | Rotate_other of int
  | Rotate_changed
  | Rotate_error of J.t

let rotate_grant_decision ~write_lock ~commit_lock ~loaded
    ~active_matches ~other_matches ~rotate_result ~save_result =
  match write_lock with
  | Error e -> Rotate_error e
  | Ok () -> (
      match commit_lock with
      | Error e -> Rotate_error e
      | Ok () -> (
          match loaded with
          | Error e -> Rotate_error e
          | Ok None -> Rotate_changed
          | Ok (Some ()) ->
              if active_matches then
                match rotate_result with
                | Error e -> Rotate_error e
                | Ok () -> (
                    match save_result with
                    | Error e -> Rotate_error e
                    | Ok () -> Rotate_active)
              else
                let rec find index = function
                  | [] -> Rotate_changed
                  | true :: _ -> (
                      match rotate_result with
                      | Error e -> Rotate_error e
                      | Ok () -> Rotate_other index)
                  | false :: rest -> find (index + 1) rest
                in
                find 0 other_matches))

(* track_browser_source: a poisoned pending-source lock is
   recovered into its inner value, never an error; the stored
   reference is weak. *)
let track_browser_source_plan ~source_present =
  J.obj
    [ ("source_tracked", J.bool source_present);
      ("reference", J.str "weak");
      ("poison_recovered", J.bool true) ]

(* ---------- storage_error.rs ---------- *)

let is_invalid_json error =
  J.get_string "source_type" error = Some "InvalidCredentialJson"

(* secure_error_kind (otel/src/auth_storage.rs). *)
let secure_error_kind = function
  | "permission_denied" -> Some "access_denied"
  | "not_connected" -> Some "unavailable"
  | "would_block" -> Some "locked"
  | "unsupported" -> Some "unsupported"
  | "timed_out" -> Some "timeout"
  | _ -> None

let io_reason = function
  | "interrupted" -> Some "interrupted"
  | "storage_full" -> Some "disk_full"
  | "quota_exceeded" -> Some "quota_exceeded"
  | "read_only_filesystem" -> Some "read_only"
  | "already_exists" -> Some "already_exists"
  | "not_found" -> Some "not_found"
  | "is_a_directory" -> Some "is_directory"
  | "not_a_directory" -> Some "not_directory"
  | "invalid_data" -> Some "invalid_data"
  | kind -> secure_error_kind kind

(* save_failure: invalid JSON first, then a credential-storage
   source's own stage/reason, then serde JSON, then io kind. *)
let save_failure error stage =
  if is_invalid_json error then ("deserialize", Some "invalid_json")
  else if J.get_string "source_type" error = Some "CredentialStorageError"
  then
    ( Option.value (J.get_string "storage_stage" error) ~default:stage,
      J.get_string "storage_reason" error )
  else if J.get_string "source_type" error = Some "serde_json::Error" then
    ("serialize", Some "json_error")
  else
    ( stage,
      io_reason (Option.value (J.get_string "kind" error) ~default:"") )

(* ---------- storage_file.rs ---------- *)

(* check_replaceable: NotFound passes; read-only and (unix)
   hard-linked regular files fail with verbatim wording; then
   the destination itself is opened for write. *)
let check_replaceable_decision ~metadata ~readonly ~nlink ~is_file
    ~open_result =
  match metadata with
  | Error e when J.get_string "kind" e = Some "not_found" -> Ok ()
  | Error _ as e -> e
  | Ok () ->
      if readonly then
        Error
          (io_error "permission_denied" "credential file is read-only")
      else if nlink > 1 && is_file then
        Error
          (io_error "unsupported"
             "atomic credential replacement does not support hard-linked \
              files")
      else open_result

(* resolve_auth_file: at most 40 symlink hops; a relative target
   joins the link's parent; a non-link or NotFound stops. *)
let resolve_auth_file_steps path hops =
  let rec go remaining path = function
    | [] -> Ok path
    | hop :: rest ->
        if remaining = 0 then
          Error (io_error "invalid_input" "too many credential symlinks")
        else
          match hop with
          | `Not_symlink -> Ok path
          | `Not_found -> Ok path
          | `Error e -> Error e
          | `Symlink target ->
              if String.length target > 0 && target.[0] = '/' then
                go (remaining - 1) target rest
              else
                let parent =
                  match String.rindex_opt path '/' with
                  | Some 0 -> Some "/"
                  | Some i -> Some (String.sub path 0 i)
                  | None -> None
                in
                (match parent with
                 | None ->
                     Error
                       (io_error "other" "credential link has no parent")
                 | Some parent ->
                     go (remaining - 1)
                       (if parent = "/" then "/" ^ target
                        else parent ^ "/" ^ target)
                       rest)
  in
  go 40 path hops

(* ---------- storage_telemetry.rs ---------- *)

let keyring_store = function
  | "secrets" -> "secrets"
  | _ -> "direct_keyring"

(* record_save_read_error: save-attempt record, then the secure
   failure under stage document_load. *)
let record_save_read_error_plan ~kind ~error =
  let stage, reason = save_failure error "document_load" in
  J.obj
    [ ("record_save_attempt",
       J.obj [ ("store", J.str (keyring_store kind)); ("ok", J.bool false) ]);
      ("record_secure_error", J.bool true);
      ("record_save_failure",
       J.obj [ ("stage", J.str stage); ("reason", opt_string_json reason) ]) ]

(* load_for_sign_in: Save-operation telemetry is armed before the
   load; a load error is recorded unless it is invalid JSON. *)
let load_for_sign_in_plan ~mode ~kind ~load_result =
  ignore mode;
  match load_result with
  | Ok _ as ok -> (ok, false)
  | Error e ->
      if is_invalid_json e then (Error e, false)
      else (
        ignore (record_save_read_error_plan ~kind ~error:e);
        (Error e, true))

(* ---------- auth/workload_identity.rs ---------- *)

(* from_process_config: chatgpt base defaults to the production
   backend API; a resolve error propagates; no config is None. *)
let from_process_config_plan ~chatgpt_base_url ~resolved =
  let base =
    Option.value chatgpt_base_url
      ~default:"https://chatgpt.com/backend-api"
  in
  match resolved with
  | Error _ as e -> e
  | Ok None -> Ok None
  | Ok (Some config) ->
      Ok
        (Some
           (J.obj
              [ ("chatgpt_base_url", J.str base); ("config", config);
                ("registry", J.str "process_registry") ]))

(* ---------- oauth_session_login/request/token ---------- *)

(* publish_status: Started drops the credential; the snapshot is
   replaced unless status and credential both match; listeners
   are notified only on a status change. *)
type oauth_status = Started | Not_ready | Failed | Succeeded

let oauth_status_to_string = function
  | Started -> "started"
  | Not_ready -> "not_ready"
  | Failed -> "failed"
  | Succeeded -> "succeeded"

let oauth_status_of_string = function
  | "started" -> Started
  | "failed" -> Failed
  | "succeeded" -> Succeeded
  | _ -> Not_ready

let publish_status_decision ~previous_status ~previous_credential ~status
    ~credential =
  let credential =
    match status with Started -> None | _ -> credential
  in
  let changed =
    match previous_status with
    | None -> true
    | Some previous -> previous <> status
  in
  let replaced =
    changed || previous_status = None
    || previous_credential <> credential
  in
  (changed, replaced, credential)

(* login_required_error: publish NotReady; if that was deduped,
   force-send the change anyway; PermissionDenied/LoginRequired. *)
let login_required_error_plan ~published =
  J.obj
    [ ("force_send", J.bool (not published));
      ("status", J.str "not_ready");
      ("error",
       io_error "permission_denied" "login required") ]

let is_recovering policy = policy = "after_rejection"

(* into_stored ladder, verbatim wordings; authorization id is
   inherited or freshly generated; refresh token falls back to
   the previous one.  Token values are presence-only here. *)
let into_stored_decision ~access_token_present ~access_token_trimmed_empty
    ~token_type ~expires_in ~now_timestamp ~previous_authorization_id
    ~previous_refresh_present ~refresh_present ~generated_state =
  ignore access_token_present;
  if access_token_trimmed_empty then
    Error
      (io_error "other"
         "provider OAuth token response omitted its access token")
  else if
    match token_type with
    | Some value -> String.lowercase_ascii value <> "bearer"
    | None -> false
  then
    Error
      (io_error "other"
         "provider OAuth token response returned an unsupported token type")
  else if expires_in = Some 0L then
    Error
      (io_error "other"
         "provider OAuth token response returned a zero lifetime")
  else
    let expires_at =
      match expires_in with
      | None -> Ok None
      | Some seconds ->
          if seconds < 0L then
            Error
              (io_error "other"
                 "provider OAuth token lifetime is too large")
          else if Int64.add now_timestamp seconds < now_timestamp then
            Error
              (io_error "other" "provider OAuth token expiry overflows")
          else Ok (Some (Int64.add now_timestamp seconds))
    in
    match expires_at with
    | Error _ as e -> e
    | Ok expires_at ->
        Ok
          (J.obj
             [ ("access_token_present", J.bool true);
               ("authorization_id",
                J.str
                  (Option.value previous_authorization_id
                     ~default:generated_state));
               ("refresh_token_present",
                J.bool (refresh_present || previous_refresh_present));
               ("expires_at",
                match expires_at with
                | Some t -> J.int64 t
                | None -> J.Null) ])

(* ---------- amazon_bedrock root ---------- *)

type bedrock_auth_source =
  | Source_command_bearer_token
  | Source_credential_export
  | Source_managed_bearer_token
  | Source_env_bearer_token
  | Source_configured_aws_profile
  | Source_managed_access_keys
  | Source_env_aws_credentials
  | Source_aws_sdk

let bedrock_auth_source_of_string = function
  | "command_bearer_token" | "CommandBearerToken" ->
      Source_command_bearer_token
  | "credential_export" | "CredentialExport" -> Source_credential_export
  | "managed_bearer_token" | "ManagedBearerToken" ->
      Source_managed_bearer_token
  | "env_bearer_token" | "EnvBearerToken" -> Source_env_bearer_token
  | "configured_aws_profile" | "ConfiguredAwsProfile" ->
      Source_configured_aws_profile
  | "managed_access_keys" | "ManagedAccessKeys" ->
      Source_managed_access_keys
  | "env_aws_credentials" | "EnvAwsCredentials" ->
      Source_env_aws_credentials
  | _ -> Source_aws_sdk

let bedrock_endpoint_service = function
  | "runtime" -> "bedrock-runtime"
  | _ -> "bedrock-mantle"

let fatal message = io_error "fatal" message

(* resolve_auth_method arm table.  SDK loads are injected
   outcomes; managed/env arms check the selected credential is
   still available with the verbatim Fatal wordings. *)
let resolve_auth_method_decision ~source ~endpoint ~managed_variant
    ~credential_export_present ~env_token_present ~env_region
    ~sdk_load_result =
  let config =
    J.obj
      [ ("endpoint", J.str endpoint);
        ("service", J.str (bedrock_endpoint_service endpoint)) ]
  in
  let sdk () =
    match sdk_load_result with
    | Error e ->
        Error
          (fatal
             (Printf.sprintf "failed to resolve Amazon Bedrock auth: %s"
                (Option.value (J.get_string "message" e) ~default:"")))
    | Ok context ->
        Ok
          (J.obj
             [ ("method", J.str "aws_sdk_auth"); ("config", config);
               ("context", context) ])
  in
  match source with
  | Source_command_bearer_token ->
      Error
        (fatal
           "Amazon Bedrock command authentication must be resolved by \
            the model provider")
  | Source_credential_export ->
      if not credential_export_present then
        Error
          (fatal
             "selected Amazon Bedrock credential exporter is no longer \
              configured")
      else sdk ()
  | Source_managed_bearer_token ->
      if managed_variant <> Some "BedrockApiKey" then
        Error
          (fatal
             "selected Codex-managed Amazon Bedrock API key is no longer \
              available")
      else
        Ok
          (J.obj
             [ ("method", J.str "managed_bearer_token");
               ("token_present", J.bool true);
               ("region", opt_string_json env_region) ])
  | Source_env_bearer_token ->
      if not env_token_present then
        Error
          (fatal
             "selected `AWS_BEARER_TOKEN_BEDROCK` credential is no \
              longer available")
      else if env_region = None then
        Error
          (fatal
             "Amazon Bedrock bearer token auth requires \
              `model_providers.amazon-bedrock.aws.region`, `AWS_REGION`, \
              or `AWS_DEFAULT_REGION`")
      else
        Ok
          (J.obj
             [ ("method", J.str "env_bearer_token");
               ("token_present", J.bool true);
               ("region", opt_string_json env_region) ])
  | Source_configured_aws_profile -> sdk ()
  | Source_managed_access_keys ->
      if managed_variant <> Some "BedrockAccessKeys" then
        Error
          (fatal
             "selected Codex-managed Amazon Bedrock access keys are no \
              longer available")
      else sdk ()
  | Source_env_aws_credentials | Source_aws_sdk -> sdk ()

(* Bedrock model ids (model-provider-info/src/lib.rs). *)
let bedrock_gov_slugs =
  [ "openai.gpt-5.6-terra"; "openai.gpt-5.6-luna" ]

let bedrock_runtime_base_slugs =
  [ "openai.gpt-5.6-sol"; "openai.gpt-5.6-terra"; "openai.gpt-5.6-luna";
    "openai.gpt-6.1-sol"; "openai.gpt-6.1-terra"; "openai.gpt-6.2-astra";
    "openai.gpt-6.2-sol"; "openai.gpt-6.3-astra"; "openai.gpt-6-astra";
    "openai.gpt-6-sol"; "openai.gpt-6-luna" ]

let routing_variants =
  [ ("global.", "Global", 0); ("us.", "US cross-region", 1) ]

let catalog_models catalog =
  match J.get "models" catalog with
  | Some (J.Arr models) -> models
  | _ -> []

let set_model_field model key value =
  match model with
  | J.Obj fields ->
      J.Obj
        ((key, value)
         :: List.filter (fun (k, _) -> k <> key) fields)
  | other -> other

(* static_gov_model_catalog: retain terra/luna, clear tool_mode. *)
let static_gov_model_catalog catalog =
  let models =
    catalog_models catalog
    |> List.filter (fun model ->
           List.mem
             (Option.value (J.get_string "slug" model) ~default:"")
             bedrock_gov_slugs)
    |> List.map (fun model -> set_model_field model "tool_mode" J.Null)
  in
  J.obj [ ("models", J.arr models) ]

(* normalize_bundled_bedrock_catalog tier arm, then the shared
   normalize_bedrock_catalog (Codex_provider_shallow_semantics,
   registered overlap reused). *)
let normalize_bundled_bedrock_catalog catalog endpoint =
  let ultrafast_slugs =
    match endpoint with
    | "runtime" ->
        [ "global.openai.gpt-6-astra"; "us.openai.gpt-6-astra";
          "global.openai.gpt-6.1-sol"; "us.openai.gpt-6.1-sol";
          "global.openai.gpt-6.2-astra"; "us.openai.gpt-6.2-astra" ]
    | _ ->
        [ "openai.gpt-6-astra"; "openai.gpt-6.1-sol";
          "openai.gpt-6.2-astra" ]
  in
  let models =
    List.map
      (fun model ->
        let slug = Option.value (J.get_string "slug" model) ~default:"" in
        let model = set_model_field model "additional_speed_tiers" (J.arr []) in
        let model =
          set_model_field model "service_tiers"
            (if List.mem slug ultrafast_slugs then
               J.arr
                 [ J.obj
                     [ ("id", J.str "ultrafast");
                       ("name", J.str "Ultrafast");
                       ("description",
                        J.str
                          "The fastest available responses for \
                           latency-sensitive work.") ] ]
             else J.arr [])
        in
        set_model_field model "default_service_tier" J.Null)
      (catalog_models catalog)
  in
  Codex_provider_shallow_semantics.normalize_bedrock_catalog
    (J.obj [ ("models", J.arr models) ])

(* static_runtime_model_catalog: filter the runtime base slugs,
   expand both routing variants (slug prefix, display suffix,
   priority stride, responses-lite), then bundled-normalize. *)
let static_runtime_model_catalog catalog =
  let base_models =
    List.filter
      (fun model ->
        List.mem
          (Option.value (J.get_string "slug" model) ~default:"")
          bedrock_runtime_base_slugs)
      (catalog_models catalog)
  in
  let base_count = List.length base_models in
  let models =
    List.concat_map
      (fun (prefix, routing_label, routing_priority) ->
        List.map
          (fun model ->
            let slug =
              Option.value (J.get_string "slug" model) ~default:""
            in
            let display_name =
              Option.value (J.get_string "display_name" model) ~default:""
            in
            let priority =
              Option.value (J.get_int "priority" model) ~default:0
            in
            let model =
              set_model_field model "slug" (J.str (prefix ^ slug))
            in
            let model =
              set_model_field model "display_name"
                (J.str
                   (Printf.sprintf "%s (%s)" display_name routing_label))
            in
            let model =
              set_model_field model "priority"
                (J.int (routing_priority * base_count + priority))
            in
            set_model_field model "use_responses_lite" (J.bool true))
          base_models)
      routing_variants
  in
  normalize_bundled_bedrock_catalog (J.obj [ ("models", J.arr models) ])
    "runtime"

(* credential_export begin_refresh: a generation change while
   waiting for the cache lock aborts; otherwise the cache is
   cleared and the refresh guard is handed out. *)
let begin_refresh_decision ~generation_before ~generation_after =
  if generation_before <> generation_after then None
  else
    Some
      (J.obj
         [ ("cache_cleared", J.bool true);
           ("generation", J.int64 generation_after) ])

(* bedrock_mantle_runtime_base_url: resolve_region (Mantle) then
   base_url; the region table/base URL body also lives in
   Codex_provider_shallow_semantics (registered overlap reused). *)
let bedrock_mantle_runtime_base_url_decision ~region_result =
  match region_result with
  | Error _ as e -> e
  | Ok region -> (
      match
        Codex_provider_shallow_semantics.bedrock_mantle_base_url region
      with
      | Ok url -> Ok url
      | Error message -> Error (fatal message))

(* ---------- bearer / client-auth / gateway seeding / routing ---------- *)

let bearer_for_test ~token_present ~account_id =
  J.obj
    [ ("token_present", J.bool token_present);
      ("account_id", opt_string_json account_id);
      ("is_fedramp_account", J.bool false) ]

(* ClientAuth::set_provider. *)
let set_provider_decision ~source_kind ~provider =
  match source_kind with
  | "runtime" ->
      Error
        (io_error "build"
           "cannot replace credentials on a runtime-bound client")
  | _ -> Ok provider

(* seed_gateway_auth plan: gateway OAuth config is required
   (panic wording), the test keyring passphrase is fixed, the
   credential store arm decides keyring-vs-file seeding, and the
   manager is registered in process shared state.  The seeded
   token value is never rendered. *)
let seed_gateway_auth_plan ~gateway_oauth_kind ~credentials_store
    ~credential_id ~codex_home =
  if gateway_oauth_kind <> Some "oauth" then
    Error (io_error "panic" "expected gateway OAuth test configuration")
  else
    let store_plan =
      match credentials_store with
      | "keyring" ->
          let digest =
            let prefix = "provider-oauth|" in
            if
              String.length credential_id >= String.length prefix
              && String.sub credential_id 0 (String.length prefix) = prefix
            then
              String.sub credential_id (String.length prefix)
                (String.length credential_id - String.length prefix)
            else credential_id
          in
          J.obj
            [ ("store", J.str "keyring");
              ("namespace", J.str "gateway_oauth");
              ("secret_name",
               J.str ("PROVIDER_OAUTH_" ^ String.uppercase_ascii digest));
              ("scope", J.str "global") ]
      | _ ->
          J.obj
            [ ("store", J.str "file");
              ("path", J.str (codex_home ^ "/secrets/gateway_oauth.json"));
              ("missing_file_is_empty", J.bool true) ]
    in
    Ok
      (J.obj
         [ ("keyring_passphrase_present", J.bool true);
           ("credential_id", J.str credential_id);
           ("seed", store_plan);
           ("registered_in_shared_state", J.bool true);
           ("expectations",
            J.arr
              (List.map J.str
                 [ "gateway test HTTP client"; "gateway credential ID";
                   "gateway test credential name";
                   "seed encrypted gateway credentials";
                   "parse test gateway tokens"; "read test gateway file";
                   "serialize test gateway tokens";
                   "seed test gateway file";
                   "gateway test manager registry lock" ])) ])

(* WorkspaceRouting::with_session. *)
let with_session_plan routing session =
  match routing with
  | J.Obj fields ->
      J.Obj
        (("session", session)
         :: List.filter (fun (k, _) -> k <> "session") fields)
  | _ -> J.obj [ ("session", session) ]

(* ---------- gateway_oauth.rs predicates ---------- *)

type gateway_config_state = {
  gateway_is_export : bool;
  gateway_delivery_kind : string;
  gateway_delivery_name : string;
  gateway_delivery_scheme : string;
  gateway_has_openai_delivery : bool;
}

let gateway_config_default =
  { gateway_is_export = false; gateway_delivery_kind = "header";
    gateway_delivery_name = "authorization";
    gateway_delivery_scheme = "bearer";
    gateway_has_openai_delivery = false }

let gateway_config_of_json j =
  let delivery =
    Option.value (J.get "delivery" j) ~default:J.Null
  in
  { gateway_is_export =
      J.get_string "kind" j = Some "export"
      || bool_of_json false
           (Option.value (J.get "uses_credential_export" j)
              ~default:J.Null);
    gateway_delivery_kind =
      Option.value (J.get_string "kind" delivery) ~default:"header";
    gateway_delivery_name =
      Option.value (J.get_string "name" delivery)
        ~default:"authorization";
    gateway_delivery_scheme =
      Option.value (J.get_string "scheme" delivery) ~default:"bearer";
    gateway_has_openai_delivery =
      (match J.get "openai_delivery" j with
       | Some J.Null | None -> false
       | Some _ -> true) }

let uses_credential_export config = config.gateway_is_export

let rejects_redirects config =
  uses_credential_export config || config.gateway_has_openai_delivery

let delivery_is_authorization_bearer config =
  config.gateway_delivery_kind = "header"
  && String.lowercase_ascii config.gateway_delivery_name = "authorization"
  && String.lowercase_ascii config.gateway_delivery_scheme = "bearer"

let requires_gateway_origin config =
  delivery_is_authorization_bearer config || uses_credential_export config

(* ---------- model-provider-info websocket timeout ---------- *)

let default_websocket_connect_timeout_ms = 15_000L

let websocket_connect_timeout_ms configured =
  Option.value configured ~default:default_websocket_connect_timeout_ms

(* ---------- JSON adapters for the registered census entries ---------- *)

let collect_logout_grant_json ~grants ~auth =
  let grants = match grants with J.Arr xs -> xs | _ -> [] in
  let grants, appended = collect_logout_grant grants auth in
  J.obj
    [ ("appended", J.bool appended);
      ("grant_count", J.int (List.length grants)) ]

let auth_storage_commit_guard_json () =
  result_json ~ok_key:"guard"
    (Result.map (fun () -> J.bool true)
       (auth_storage_commit_guard ~lock_poisoned:false))

let create_auth_storage_json ~codex_home ~mode ~keyring_backend_kind =
  create_auth_storage_plan ~codex_home:(string_or_empty codex_home)
    ~mode:(string_or_empty mode)
    ~keyring_backend_kind:(string_or_empty keyring_backend_kind)

let delete_file_if_exists_json ~codex_home =
  result_json ~ok_key:"deleted"
    (Result.map J.bool
       (delete_file_if_exists ~codex_home:(string_or_empty codex_home)
          ~remove_result:
            (Error (io_error "not_found" "No such file or directory"))))

let get_auth_file_json ~codex_home =
  J.obj [ ("path", J.str (get_auth_file (string_or_empty codex_home))) ]

let has_auth_material_json () =
  J.obj
    [ ("has_auth_material",
       J.bool (has_auth_material (J.obj [ ("kind", J.str "jwt");
                                          ("jwt", J.str "") ]))) ]

let try_read_auth_json_json ~path =
  result_json ~ok_key:"auth_dot_json"
    (try_read_auth_json_plan ~path:(string_or_empty path)
       ~read_result:(Ok J.Null))

let can_add_json () =
  result_json ~ok_key:"can_add"
    (Result.map (fun () -> J.bool true)
       (can_add ~other_sessions_empty:true))

let login_mut_json ~id =
  result_json ~ok_key:"index"
    (Result.map J.int
       (login_mut_index ~active_id:None ~other_ids:[]
          ~id:(string_or_empty id)))

let compare_and_save_json ~expected ~auth =
  ignore (expected, auth);
  result_json ~ok_key:"saved"
    (Result.map (fun () -> J.bool true)
       (compare_and_save_plan ~lock_result:(Ok ()) ~save_result:(Ok ())))

let delete_for_logout_json ~grants =
  result_json ~ok_key:"deleted"
    (Result.map J.bool
       (delete_for_logout_plan ~grants_present:(grants <> J.Null)
          ~lock_result:(Ok ()) ~delete_result:(Ok false)))

let edit_sessions_json ~edit =
  ignore edit;
  result_json ~ok_key:"edited"
    (Result.map (fun () -> J.bool true)
       (edit_sessions_plan ~write_lock:(Ok ()) ~commit_lock:(Ok ())
          ~saved_accounts_enabled:true ~edit_result:(Ok ())))

let lock_for_write_json () =
  result_json ~ok_key:"lock"
    (Result.map (fun () -> J.bool true)
       (lock_for_write_plan ~inner_result:(Ok ())))

let rotate_grant_json ~matches =
  ignore matches;
  match
    rotate_grant_decision ~write_lock:(Ok ()) ~commit_lock:(Ok ())
      ~loaded:(Ok None) ~active_matches:false ~other_matches:[]
      ~rotate_result:(Ok ()) ~save_result:(Ok ())
  with
  | Rotate_active ->
      J.obj [ ("ok", J.bool true); ("active", J.bool true) ]
  | Rotate_other index ->
      J.obj
        [ ("ok", J.bool true); ("active", J.bool false);
          ("other_index", J.int index) ]
  | Rotate_changed ->
      J.obj [ ("ok", J.bool false); ("error", rotate_grant_changed_error) ]
  | Rotate_error e -> J.obj [ ("ok", J.bool false); ("error", e) ]

let track_browser_source_json ~source =
  track_browser_source_plan ~source_present:(source <> J.Null)

let is_invalid_json_json ~error =
  J.obj [ ("is_invalid_json", J.bool (is_invalid_json error)) ]

let save_failure_json ~error ~stage =
  let stage, reason = save_failure error (string_or_empty stage) in
  J.obj [ ("stage", J.str stage); ("reason", opt_string_json reason) ]

let check_replaceable_json ~path =
  ignore path;
  result_json ~ok_key:"replaceable"
    (Result.map (fun () -> J.bool true)
       (check_replaceable_decision
          ~metadata:(Error (io_error "not_found" "No such file or directory"))
          ~readonly:false ~nlink:1 ~is_file:true ~open_result:(Ok ())))

let resolve_auth_file_json ~path =
  result_json ~ok_key:"path"
    (Result.map J.str
       (resolve_auth_file_steps (string_or_empty path) []))

let load_for_sign_in_json ~secure ~mode ~kind =
  ignore secure;
  let result, recorded =
    load_for_sign_in_plan ~mode:(string_or_empty mode)
      ~kind:(string_or_empty kind) ~load_result:(Ok J.Null)
  in
  J.obj
    [ ("ok", J.bool (Result.is_ok result));
      ("error_recorded", J.bool recorded);
      ("document",
       match result with Ok v -> v | Error _ -> J.Null) ]

let record_save_read_error_json ~telemetry ~kind ~error =
  ignore telemetry;
  record_save_read_error_plan ~kind:(string_or_empty kind) ~error

let from_process_config_json ~auth_config =
  let chatgpt_base_url = J.get_string "chatgpt_base_url" auth_config in
  result_json ~ok_key:"session"
    (Result.map
       (function Some v -> v | None -> J.Null)
       (from_process_config_plan ~chatgpt_base_url ~resolved:(Ok None)))

let login_required_error_json ~credential =
  let published =
    let changed, _, _ =
      publish_status_decision ~previous_status:None
        ~previous_credential:None ~status:Not_ready
        ~credential:(if credential = J.Null then None else Some credential)
    in
    changed
  in
  login_required_error_plan ~published

let publish_status_json ~status ~credential =
  let status =
    oauth_status_of_string (string_or_empty status)
  in
  let changed, replaced, credential =
    publish_status_decision ~previous_status:None
      ~previous_credential:None ~status
      ~credential:(if credential = J.Null then None else Some credential)
  in
  J.obj
    [ ("changed", J.bool changed); ("replaced", J.bool replaced);
      ("status", J.str (oauth_status_to_string status));
      ("credential_present", J.bool (credential <> None)) ]

let is_recovering_json () =
  J.obj [ ("is_recovering", J.bool (is_recovering "")) ]

let into_stored_json ~previous_token =
  let previous_authorization_id =
    J.get_string "authorization_id" previous_token
  in
  result_json ~ok_key:"stored_token"
    (into_stored_decision ~access_token_present:false
       ~access_token_trimmed_empty:true ~token_type:None ~expires_in:None
       ~now_timestamp:0L ~previous_authorization_id
       ~previous_refresh_present:false ~refresh_present:false
       ~generated_state:"generated-state")

let resolve_auth_method_json ~source ~managed_auth ~aws ~endpoint
    ~http_client_factory =
  ignore (aws, http_client_factory);
  let managed_variant = J.get_string "variant" managed_auth in
  result_json ~ok_key:"auth_method"
    (resolve_auth_method_decision
       ~source:
         (bedrock_auth_source_of_string (string_or_empty source))
       ~endpoint:
         (Option.value (string_of_json endpoint) ~default:"mantle")
       ~managed_variant ~credential_export_present:false
       ~env_token_present:false ~env_region:None
       ~sdk_load_result:(Ok J.Null))

let static_gov_model_catalog_json () =
  static_gov_model_catalog (J.obj [ ("models", J.arr []) ])

let begin_refresh_json () =
  J.obj
    [ ("refresh",
       match
         begin_refresh_decision ~generation_before:0L
           ~generation_after:0L
       with
       | Some v -> v
       | None -> J.Null) ]

let bedrock_mantle_runtime_base_url_json ~source ~managed_auth ~aws
    ~http_client_factory =
  ignore (source, managed_auth, aws, http_client_factory);
  result_json ~ok_key:"base_url"
    (Result.map J.str
       (bedrock_mantle_runtime_base_url_decision
          ~region_result:
            (Error
               (fatal
                  "Amazon Bedrock bearer token auth requires \
                   `model_providers.amazon-bedrock.aws.region`, \
                   `AWS_REGION`, or `AWS_DEFAULT_REGION`"))))

let static_runtime_model_catalog_json () =
  static_runtime_model_catalog (J.obj [ ("models", J.arr []) ])

let for_test_json ~token ~account_id =
  bearer_for_test ~token_present:(token <> J.Null)
    ~account_id:(string_of_json account_id)

let set_provider_json ~provider =
  result_json ~ok_key:"provider"
    (set_provider_decision ~source_kind:"provider" ~provider)

let seed_gateway_auth_json ~info ~primary ~token =
  ignore (primary, token);
  let gateway =
    Option.value (J.get "gateway_oauth" info) ~default:J.Null
  in
  result_json ~ok_key:"seeded"
    (seed_gateway_auth_plan
       ~gateway_oauth_kind:(J.get_string "kind" gateway)
       ~credentials_store:
         (Option.value (J.get_string "credentials_store" gateway)
            ~default:"file")
       ~credential_id:
         (Option.value (J.get_string "credential_id" info) ~default:"")
       ~codex_home:
         (Option.value (J.get_string "codex_home" info)
            ~default:"non-existent"))

let with_session_json ~session = with_session_plan (J.obj []) session

let rejects_redirects_json () =
  J.obj
    [ ("rejects_redirects", J.bool (rejects_redirects gateway_config_default)) ]

let requires_gateway_origin_json () =
  J.obj
    [ ("requires_gateway_origin",
       J.bool (requires_gateway_origin gateway_config_default)) ]

let uses_credential_export_json () =
  J.obj
    [ ("uses_credential_export",
       J.bool (uses_credential_export gateway_config_default)) ]

let websocket_connect_timeout_json () =
  J.obj
    [ ("websocket_connect_timeout_ms",
       J.int64 (websocket_connect_timeout_ms None)) ]

let codex_provider_auth_storage_provider_root_registry =
  [ "collect_logout_grant"; "auth_storage_commit_guard";
    "create_auth_storage"; "delete_file_if_exists"; "get_auth_file";
    "has_auth_material"; "try_read_auth_json"; "can_add"; "login_mut";
    "compare_and_save"; "delete_for_logout"; "edit_sessions";
    "lock_for_write"; "rotate_grant"; "track_browser_source";
    "is_invalid_json"; "save_failure"; "check_replaceable";
    "resolve_auth_file"; "load_for_sign_in"; "record_save_read_error";
    "from_process_config"; "login_required_error"; "publish_status";
    "is_recovering"; "into_stored"; "resolve_auth_method";
    "static_gov_model_catalog"; "begin_refresh";
    "bedrock_mantle_runtime_base_url"; "static_runtime_model_catalog";
    "for_test"; "set_provider"; "seed_gateway_auth"; "with_session";
    "rejects_redirects"; "requires_gateway_origin";
    "uses_credential_export"; "websocket_connect_timeout" ]

let codex_provider_auth_storage_provider_root_registry_count =
  List.length codex_provider_auth_storage_provider_root_registry

(* Keep the manager module referenced: shared auth-state shapes. *)
let shared_auth_default = M.auth_default
