(* Completeness deepening round 85 (appserver line): blocked-arm
   re-audit plus the config-write production-arm wiring layer.
   Blocked-arm audit (upstream 52baeae, cfg provenance checked
   per entry again this round): daemon windows backend (4,
   transitive cfg(windows) mod windows -> windows_tests.rs),
   prepare-install windows (2, transitive cfg(windows) mod
   windows at prepare_install.rs:629, junction test repeats
   cfg(windows)), process-exec console exit (1, cfg(windows)
   on the test), managed preferences (1, cfg(target_os =
   "macos") on test and loader), feedback sandbox log (1,
   cfg(target_os = "windows") on test and helper), permission
   validation before provisioning (5, cfg(target_os =
   "windows") on the fn).  All fourteen stay Blocked (13
   windows / 1 macOS); none is fake-converted and the rescan
   criteria in the verdict registry are unchanged (basis now
   deepening66+...+85).
   Wiring layer: the config-write arms answered fail-open at
   decode while serde derive in app-server-protocol v2
   {plugin,model_provider,config,thread}.rs rejects before
   any processor body upstream:
   - skills/config/write read enabled as bool_field = Some
     true, so a missing/null/wrong-typed enabled silently
     became false and the arm persisted a skill-disable
     entry; wrong-typed path/name collapsed to None and
     could select the other selector.
   - modelProvider/default/set read a missing/wrong-typed
     providerId as "" and answered the not-configured
     configValidationError instead of the decode error.
   - modelProvider/config/write collapsed a missing or
     non-object settings to {} ("Unknown provider settings
     type"), dropped wrong-typed double-option patch fields
     to Patch_absent (preserve + success), read a wrong-typed
     customGateway providerId as absent (allocating a new
     provider), a null/wrong-typed name as preserve
     (deserialize_patch_name rejects both), defaulted a
     missing bedrock providerId to amazon-bedrock, ignored
     the required gcp providerId enum entirely, and ignored
     unknown fields despite deny_unknown_fields on the
     ProviderSettingsPatch tag and every variant struct.
   - config/batchWrite ignored a wrong-typed
     reloadUserConfig (serde default bool: null also
     rejects) and wrote anyway.
   - thread/environment/attach read wrong-typed fields as
     missing and ignored unknown fields despite
     deny_unknown_fields; thread/backgroundTerminals/list
     read a wrong-typed threadId as missing.
   Decisions transcribed here, wired fail-closed in
   codex_processors.ml before any config write, registration
   or load; negative probes resident in codex_selftest.ml.
   ococ overlap: none (no app-server config-write surface);
   registered only.  Hot-reload of loaded threads behind
   reloadUserConfig stays behind this decode decision. *)

module J = Codex_json

let blocked_count = 14
let blocked_windows_count = 13
let blocked_macos_count = 1
let blocked_converted_this_round = 0

let transcribed_modules =
  [
    ("app-server-protocol/src/protocol/v2/plugin.rs", 0);
    ("app-server-protocol/src/protocol/v2/model_provider.rs", 0);
    ("app-server-protocol/src/protocol/v2/config.rs", 0);
    ("app-server-protocol/src/protocol/v2/thread.rs", 0);
  ]

let type_error name expected =
  Printf.sprintf "invalid type for `%s`: expected %s" name expected

let missing name = Printf.sprintf "missing field `%s`" name

let required_string params name =
  match J.find name params with
  | None -> Error (missing name)
  | Some (J.String value) -> Ok value
  | Some _ -> Error (type_error name "a string")

let optional_string params name =
  match J.find name params with
  | None | Some J.Null -> Ok None
  | Some (J.String value) -> Ok (Some value)
  | Some _ -> Error (type_error name "a string")

let required_bool params name =
  match J.find name params with
  | None -> Error (missing name)
  | Some (J.Bool value) -> Ok value
  | Some _ -> Error (type_error name "a boolean")

(* serde(default) bool: absent is false, null/wrong type rejects. *)
let bool_default params name =
  match J.find name params with
  | None -> Ok false
  | Some (J.Bool value) -> Ok value
  | Some _ -> Error (type_error name "a boolean")

let unknown_field_error params allowed =
  match params with
  | J.Object fields ->
      List.find_map
        (fun (key, _) ->
          if List.mem key allowed then None
          else Some (Printf.sprintf "unknown field `%s`" key))
        fields
  | _ -> None

let ( let* ) = Result.bind

(* SkillsConfigWriteParams { path: Option<AbsolutePathBuf>,
   name: Option<String>, enabled: bool } (v2/plugin.rs).  The
   absolute-path check itself stays in the selector decision. *)
type skills_config_write = {
  skill_path : string option;
  skill_name : string option;
  skill_enabled : bool;
}

let skills_config_write_of_params params =
  let* skill_path = optional_string params "path" in
  let* skill_name = optional_string params "name" in
  let* skill_enabled = required_bool params "enabled" in
  Ok { skill_path; skill_name; skill_enabled }

(* ModelProviderDefaultSetParams { providerId: String }. *)
let provider_default_set_of_params params =
  required_string params "providerId"

(* Double-option patch field (deserialize_double_option):
   absent preserves, explicit null clears, a string sets;
   any other type is a decode error, never a silent preserve. *)
type patch_field = Patch_absent | Patch_clear | Patch_value of string

let patch_field_of_params params name =
  match J.find name params with
  | None -> Ok Patch_absent
  | Some J.Null -> Ok Patch_clear
  | Some (J.String value) -> Ok (Patch_value value)
  | Some _ -> Error (type_error name "a string")

(* deserialize_patch_name: absent preserves, but an explicitly
   supplied name must be a string (null rejects). *)
let patch_name_of_params params =
  match J.find "name" params with
  | None -> Ok None
  | Some (J.String value) -> Ok (Some value)
  | Some _ -> Error (type_error "name" "a string")

let provider_settings_kinds = [ "customGateway"; "bedrock"; "gcp" ]
let bedrock_provider_ids = [ "amazon-bedrock"; "amazon-bedrock-runtime" ]

(* ModelProviderConfigWriteParams { settings:
   ProviderSettingsPatch } (v2/model_provider.rs): internally
   tagged by type, deny_unknown_fields on the enum and on
   CustomGatewaySettingsParams / BedrockSettingsParams /
   GcpSettingsParams.  Bedrock providerId is the required
   BedrockProviderId enum, gcp providerId the required
   GcpProviderId enum ("gcp" only); neither defaults.  The
   processor body re-reads the now type-guaranteed fields. *)
let provider_settings_of_params params =
  let* settings =
    match J.find "settings" params with
    | None -> Error (missing "settings")
    | Some (J.Object _ as settings) -> Ok settings
    | Some _ -> Error (type_error "settings" "struct ProviderSettingsPatch")
  in
  let* kind = required_string settings "type" in
  if not (List.mem kind provider_settings_kinds) then
    Error
      (Printf.sprintf
         "unknown variant `%s`, expected one of `customGateway`, \
          `bedrock`, `gcp`"
         kind)
  else
    let allowed, check =
      match kind with
      | "customGateway" ->
          ( [ "type"; "providerId"; "name"; "baseUrl"; "envKey" ],
            fun () ->
              let* _ = optional_string settings "providerId" in
              let* _ = patch_name_of_params settings in
              let* _ = patch_field_of_params settings "baseUrl" in
              let* _ = patch_field_of_params settings "envKey" in
              Ok () )
      | "bedrock" ->
          ( [ "type"; "providerId"; "profile"; "region" ],
            fun () ->
              let* provider_id = required_string settings "providerId" in
              if not (List.mem provider_id bedrock_provider_ids) then
                Error
                  (Printf.sprintf
                     "unknown variant `%s`, expected `amazon-bedrock` \
                      or `amazon-bedrock-runtime`"
                     provider_id)
              else
                let* _ = patch_field_of_params settings "profile" in
                let* _ = patch_field_of_params settings "region" in
                Ok () )
      | _ ->
          ( [ "type"; "providerId"; "projectId"; "location";
              "credentialFile" ],
            fun () ->
              let* provider_id = required_string settings "providerId" in
              if provider_id <> "gcp" then
                Error
                  (Printf.sprintf "unknown variant `%s`, expected `gcp`"
                     provider_id)
              else
                let* _ = patch_field_of_params settings "projectId" in
                let* _ = patch_field_of_params settings "location" in
                let* _ = patch_field_of_params settings "credentialFile" in
                Ok () )
    in
    match unknown_field_error settings allowed with
    | Some message -> Error message
    | None -> check ()

(* ConfigBatchWriteParams.reloadUserConfig: serde(default)
   bool.  ConfigValueWriteParams has no such field and no
   deny_unknown_fields, so only the batch arm decodes it. *)
let reload_user_config_of_params params =
  bool_default params "reloadUserConfig"

(* ThreadEnvironmentAttachParams (deny_unknown_fields):
   threadId/turnId/environmentId/cwd all required strings;
   the cwd path-string validation stays in the attach
   decision behind this decode. *)
type environment_attach = {
  attach_thread_id : string;
  attach_turn_id : string;
  attach_environment_id : string;
  attach_cwd : string;
}

let environment_attach_of_params params =
  match
    unknown_field_error params
      [ "threadId"; "turnId"; "environmentId"; "cwd" ]
  with
  | Some message -> Error message
  | None ->
      let* attach_thread_id = required_string params "threadId" in
      let* attach_turn_id = required_string params "turnId" in
      let* attach_environment_id =
        required_string params "environmentId"
      in
      let* attach_cwd = required_string params "cwd" in
      Ok
        {
          attach_thread_id;
          attach_turn_id;
          attach_environment_id;
          attach_cwd;
        }

(* ThreadBackgroundTerminalsListParams.threadId: required
   String (cursor/limit already decode strictly in the arm). *)
let background_terminals_thread_of_params params =
  required_string params "threadId"
