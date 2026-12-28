(* App-server v2 exec/policy/MCP wire codecs (completeness
   round 16, 2026-12-25), semantic 1:1 for the next 50
   Registered_semantics cases of protocol/v2/tests.rs
   (command_exec_write_round_trips_close_only_payload ..
   audio_references_round_trip_through_core_and_json,
   upstream 52baeae): command/exec + process control params
   and output/exited notifications, command-execution output
   delta, SandboxPolicy <-> core conversions with the legacy
   access/readOnlyAccess deserialize rules and the permission
   -profile template projection, AskForApproval granular
   core conversion + experimental marking through Config,
   ConfigRequirements and the thread/turn client requests,
   config-requirements read (allowLocal default, foreign
   PathUri homes), MCP elicitation request/response with the
   typed 2025-11-25 primitive schema (deny_unknown_fields,
   untagged enum/string/number/boolean order, integer-schema
   number rendering), MCP server status inventory and
   startup-status notification, guardian approval review +
   action (foreign legacy cwd spellings, writeStdin core
   PathUri conversion), network requirements canonical +
   legacy fields, and audio user-input references through
   core.
   Modelled deltas, as in prior rounds: a typed value is its
   normalized camelCase wire JSON (Option fields render null
   unless skip_serializing_if, bool defaults skip when false,
   serde defaults fill on decode, unknown fields are dropped
   as serde ignores them except on deny_unknown_fields
   types); core values keep their typed OCaml forms
   (Codex_config_types sandbox/approval policies,
   Codex_app_server_v2_wire_codecs core filesystem entries
   over Codex_path_uri). JSON numbers keep source text, as
   serde_json::Number does.
   ococ overlap (registered only, per standing rule): ococ
   has no codex app-server v2 wire surface; nothing reused. *)

module J = Codex_json
module W = Codex_app_server_v2_wire_codecs
module Cfg = Codex_config_types
module Path_uri = Codex_path_uri

let ( let* ) = Result.bind

let fields_of = W.fields_of

let string_field json name =
  match J.find name json with
  | Some (J.String value) -> Ok value
  | Some _ -> Error ("invalid type for `" ^ name ^ "`, expected a string")
  | None -> Error ("missing field `" ^ name ^ "`")

let bool_field_default json name =
  match J.find name json with
  | None -> Ok false
  | Some (J.Bool value) -> Ok value
  | Some _ -> Error ("invalid type for `" ^ name ^ "`, expected a boolean")

let string_list_field_default json name =
  match J.find name json with
  | None -> Ok []
  | Some (J.Array items) ->
      let rec go acc = function
        | [] -> Ok (List.rev acc)
        | J.String value :: rest -> go (value :: acc) rest
        | _ -> Error ("invalid type for `" ^ name ^ "`, expected strings")
      in
      go [] items
  | Some _ -> Error ("invalid type for `" ^ name ^ "`, expected a sequence")

let validate_fields json checks =
  List.fold_left
    (fun acc check -> Result.bind acc (fun () -> check json))
    (Ok ()) checks

(* Round 78 negative probes: serde derived structs and
   internally tagged variants error on duplicate known
   fields; the hand-written decoders below must not let a
   first spelling win over a forged second one. *)
let check_no_duplicates json names =
  match json with
  | J.Object fields -> (
      match
        List.find_opt
          (fun name ->
            List.length (List.filter (fun (k, _) -> k = name) fields)
            > 1)
          names
      with
      | Some name -> Error ("duplicate field `" ^ name ^ "`")
      | None -> Ok ())
  | _ -> Ok ()

let check_no_duplicate_fields json =
  match json with
  | J.Object fields ->
      check_no_duplicates json (List.map fst fields)
  | _ -> Ok ()

let req_string_shape json name =
  match J.find name json with
  | Some (J.String _) -> Ok ()
  | Some _ ->
      Error ("invalid type for `" ^ name ^ "`, expected a string")
  | None -> Error ("missing field `" ^ name ^ "`")

let opt_string_shape json name =
  match J.find name json with
  | None | Some J.Null | Some (J.String _) -> Ok ()
  | Some _ ->
      Error ("invalid type for `" ^ name ^ "`, expected a string")

let req_bool_shape json name =
  match J.find name json with
  | Some (J.Bool _) -> Ok ()
  | Some _ ->
      Error ("invalid type for `" ^ name ^ "`, expected a boolean")
  | None -> Error ("missing field `" ^ name ^ "`")

let opt_bool_shape json name =
  match J.find name json with
  | None | Some J.Null | Some (J.Bool _) -> Ok ()
  | Some _ ->
      Error ("invalid type for `" ^ name ^ "`, expected a boolean")

let int_shape json name ~min ~max =
  match J.find name json with
  | Some (J.Number text) -> (
      match Int64.of_string_opt text with
      | Some value when value >= min && value <= max -> Ok ()
      | _ -> Error ("invalid value for `" ^ name ^ "`"))
  | Some _ -> Error ("invalid type for `" ^ name ^ "`, expected an integer")
  | None -> Error ("missing field `" ^ name ^ "`")

let opt_int_shape json name ~min ~max =
  match J.find name json with
  | None | Some J.Null -> Ok ()
  | Some _ -> int_shape json name ~min ~max

let req_string_list_shape json name =
  match J.find name json with
  | Some (J.Array items)
    when List.for_all (function J.String _ -> true | _ -> false) items ->
      Ok ()
  | Some _ ->
      Error ("invalid type for `" ^ name ^ "`, expected a sequence")
  | None -> Error ("missing field `" ^ name ^ "`")

let opt_string_list_shape json name =
  match J.find name json with
  | None | Some J.Null -> Ok ()
  | Some _ -> req_string_list_shape json name

let req_object_shape json name =
  match J.find name json with
  | Some (J.Object _) -> Ok ()
  | Some _ -> Error ("invalid type for `" ^ name ^ "`, expected a map")
  | None -> Error ("missing field `" ^ name ^ "`")

let req_array_shape json name =
  match J.find name json with
  | Some (J.Array _) -> Ok ()
  | Some _ ->
      Error ("invalid type for `" ^ name ^ "`, expected a sequence")
  | None -> Error ("missing field `" ^ name ^ "`")

(* ---- command/exec + process control ---- *)

let terminal_size_specs = [ W.req "rows"; W.req "cols" ]

let validate_terminal_size json name =
  match J.find name json with
  | None | Some J.Null -> Ok ()
  | Some size ->
      validate_fields size
        (List.map
           (fun field json ->
             match J.find field json with
             | Some (J.Number text) -> (
                 match int_of_string_opt text with
                 | Some value when value >= 0 && value <= 65535 -> Ok ()
                 | _ ->
                     Error
                       ("invalid value for `" ^ field
                      ^ "`, expected u16"))
             | _ -> Error ("missing field `" ^ field ^ "`"))
           [ "rows"; "cols" ])

let command_exec_write_params_specs =
  [ W.req "processId"; W.opt "deltaBase64"; W.bool_skip "closeStdin" ]

let command_exec_write_params_of_json json =
  let* normalized =
    W.normalize_specs command_exec_write_params_specs json
  in
  let* () = req_string_shape normalized "processId" in
  let* () = opt_string_shape normalized "deltaBase64" in
  Ok normalized

let command_exec_write_params_to_json = command_exec_write_params_of_json

let command_exec_terminate_params_specs = [ W.req "processId" ]

let command_exec_terminate_params_of_json json =
  let* normalized =
    W.normalize_specs command_exec_terminate_params_specs json
  in
  let* () = req_string_shape normalized "processId" in
  Ok normalized

let command_exec_terminate_params_to_json =
  command_exec_terminate_params_of_json

let command_exec_resize_params_specs =
  [ W.req "processId"; W.nested_req "size" terminal_size_specs ]

let command_exec_resize_params_of_json json =
  let* normalized =
    W.normalize_specs command_exec_resize_params_specs json
  in
  let* () = req_string_shape normalized "processId" in
  let* () = validate_terminal_size normalized "size" in
  Ok normalized

let command_exec_resize_params_to_json = command_exec_resize_params_of_json

let output_stream_variants = [ "stdout"; "stderr" ]

let command_exec_output_delta_notification_specs =
  [ W.req "processId"; W.req "stream"; W.req "deltaBase64";
    W.req "capReached" ]

let command_exec_output_delta_notification_of_json json =
  let* normalized =
    W.normalize_specs command_exec_output_delta_notification_specs json
  in
  let* () = req_string_shape normalized "processId" in
  let* () =
    W.validate_enum_field normalized "stream" output_stream_variants
  in
  let* () = req_string_shape normalized "deltaBase64" in
  let* () = req_bool_shape normalized "capReached" in
  Ok normalized

let command_exec_output_delta_notification_to_json =
  command_exec_output_delta_notification_of_json

let process_write_stdin_params_specs =
  [ W.req "processHandle"; W.opt "deltaBase64"; W.bool_skip "closeStdin" ]

let process_write_stdin_params_of_json json =
  let* normalized =
    W.normalize_specs process_write_stdin_params_specs json
  in
  let* () = req_string_shape normalized "processHandle" in
  let* () = opt_string_shape normalized "deltaBase64" in
  Ok normalized

let process_write_stdin_params_to_json = process_write_stdin_params_of_json

let process_resize_pty_params_specs =
  [ W.req "processHandle"; W.nested_req "size" terminal_size_specs ]

let process_resize_pty_params_of_json json =
  let* normalized = W.normalize_specs process_resize_pty_params_specs json in
  let* () = req_string_shape normalized "processHandle" in
  let* () = validate_terminal_size normalized "size" in
  Ok normalized

let process_resize_pty_params_to_json = process_resize_pty_params_of_json

let process_kill_params_specs = [ W.req "processHandle" ]

let process_kill_params_of_json json =
  let* normalized = W.normalize_specs process_kill_params_specs json in
  let* () = req_string_shape normalized "processHandle" in
  Ok normalized

let process_kill_params_to_json = process_kill_params_of_json

let process_output_delta_notification_specs =
  [ W.req "processHandle"; W.req "stream"; W.req "deltaBase64";
    W.req "capReached" ]

let process_output_delta_notification_of_json json =
  let* normalized =
    W.normalize_specs process_output_delta_notification_specs json
  in
  let* () = req_string_shape normalized "processHandle" in
  let* () =
    W.validate_enum_field normalized "stream" output_stream_variants
  in
  let* () = req_string_shape normalized "deltaBase64" in
  let* () = req_bool_shape normalized "capReached" in
  Ok normalized

let process_output_delta_notification_to_json =
  process_output_delta_notification_of_json

(* outputDrainTimedOut is a plain Option: older servers omit
   it and it reads None, rendering null. *)
let process_exited_notification_specs =
  [ W.req "processHandle"; W.req "exitCode"; W.opt "outputDrainTimedOut";
    W.req "stdout"; W.req "stdoutCapReached"; W.req "stderr";
    W.req "stderrCapReached" ]

let process_exited_notification_of_json json =
  let* normalized =
    W.normalize_specs process_exited_notification_specs json
  in
  let* () = req_string_shape normalized "processHandle" in
  let* () =
    int_shape normalized "exitCode" ~min:(-2147483648L)
      ~max:2147483647L
  in
  let* () = opt_bool_shape normalized "outputDrainTimedOut" in
  let* () = req_string_shape normalized "stdout" in
  let* () = req_bool_shape normalized "stdoutCapReached" in
  let* () = req_string_shape normalized "stderr" in
  let* () = req_bool_shape normalized "stderrCapReached" in
  Ok normalized

let process_exited_notification_to_json = process_exited_notification_of_json

let command_execution_output_delta_notification_specs =
  [ W.req "threadId"; W.req "turnId"; W.req "itemId"; W.req "delta" ]

let command_execution_output_delta_notification_of_json json =
  let* normalized =
    W.normalize_specs command_execution_output_delta_notification_specs
      json
  in
  let* () =
    validate_fields normalized
      (List.map
         (fun name json -> req_string_shape json name)
         [ "threadId"; "turnId"; "itemId"; "delta" ])
  in
  Ok normalized

let command_execution_output_delta_notification_to_json =
  command_execution_output_delta_notification_of_json

(* ---- SandboxPolicy (v2) <-> core ---- *)

type network_access = Network_restricted | Network_enabled

let network_access_to_string = function
  | Network_restricted -> "restricted"
  | Network_enabled -> "enabled"

let network_access_of_string = function
  | "restricted" -> Ok Network_restricted
  | "enabled" -> Ok Network_enabled
  | other ->
      Error
        ("unknown variant `" ^ other
       ^ "`, expected `restricted` or `enabled`")

type sandbox_policy =
  | Sandbox_danger_full_access
  | Sandbox_read_only of { network_access : bool }
  | Sandbox_external_sandbox of { network_access : network_access }
  | Sandbox_workspace_write of {
      writable_roots : string list;
      network_access : bool;
      exclude_tmpdir_env_var : bool;
      exclude_slash_tmp : bool;
    }

(* LegacyReadOnlyAccess: only fullAccess is still accepted
   (and dropped); restricted is a hard deserialize error
   naming the removed field. *)
let check_legacy_access json field label =
  match J.find field json with
  | None | Some J.Null -> Ok ()
  | Some access -> (
      match check_no_duplicates access [ "type" ] with
      | Error e -> Error e
      | Ok () -> (
      match J.find "type" access with
      | Some (J.String "fullAccess") -> Ok ()
      | Some (J.String "restricted") ->
          Error
            (label
           ^ " is no longer supported; use permissionProfile for \
              restricted reads")
      | Some (J.String other) ->
          Error
            ("unknown variant `" ^ other
           ^ "`, expected `fullAccess` or `restricted`")
      | _ -> Error "missing field `type`"))

let sandbox_policy_of_json json =
  (* serde duplicate known field is an error, not
     first-spelling-wins (round 54 sandbox scan) *)
  let duplicate =
    match json with
    | J.Object fields ->
        List.find_opt
          (fun name ->
            List.length (List.filter (fun (k, _) -> k = name) fields)
            > 1)
          [ "type"; "access"; "readOnlyAccess"; "writableRoots";
            "networkAccess"; "excludeTmpdirEnvVar"; "excludeSlashTmp" ]
    | _ -> None
  in
  match (duplicate, J.find "type" json) with
  | Some name, _ -> Error ("duplicate field `" ^ name ^ "`")
  | None, Some (J.String "dangerFullAccess") ->
      Ok Sandbox_danger_full_access
  | None, Some (J.String "readOnly") ->
      let* () = check_legacy_access json "access" "readOnly.access" in
      let* network_access = bool_field_default json "networkAccess" in
      Ok (Sandbox_read_only { network_access })
  | None, Some (J.String "externalSandbox") -> (
      match J.find "networkAccess" json with
      | None -> Ok (Sandbox_external_sandbox
                      { network_access = Network_restricted })
      | Some (J.String value) ->
          Result.map
            (fun network_access ->
              Sandbox_external_sandbox { network_access })
            (network_access_of_string value)
      | Some _ -> Error "invalid type for `networkAccess`")
  | None, Some (J.String "workspaceWrite") ->
      let* () =
        check_legacy_access json "readOnlyAccess"
          "workspaceWrite.readOnlyAccess"
      in
      let* writable_roots =
        string_list_field_default json "writableRoots"
      in
      let* network_access = bool_field_default json "networkAccess" in
      let* exclude_tmpdir_env_var =
        bool_field_default json "excludeTmpdirEnvVar"
      in
      let* exclude_slash_tmp = bool_field_default json "excludeSlashTmp" in
      Ok
        (Sandbox_workspace_write
           { writable_roots; network_access; exclude_tmpdir_env_var;
             exclude_slash_tmp })
  | None, Some (J.String other) ->
      Error
        ("unknown variant `" ^ other
       ^ "`, expected one of `dangerFullAccess`, `readOnly`, \
          `externalSandbox`, `workspaceWrite`")
  | None, _ -> Error "missing field `type`"

let sandbox_policy_to_json = function
  | Sandbox_danger_full_access ->
      J.Object [ ("type", J.String "dangerFullAccess") ]
  | Sandbox_read_only { network_access } ->
      J.Object
        [ ("type", J.String "readOnly");
          ("networkAccess", J.Bool network_access) ]
  | Sandbox_external_sandbox { network_access } ->
      J.Object
        [ ("type", J.String "externalSandbox");
          ( "networkAccess",
            J.String (network_access_to_string network_access) ) ]
  | Sandbox_workspace_write
      { writable_roots; network_access; exclude_tmpdir_env_var;
        exclude_slash_tmp } ->
      J.Object
        [ ("type", J.String "workspaceWrite");
          ( "writableRoots",
            J.Array (List.map (fun root -> J.String root) writable_roots) );
          ("networkAccess", J.Bool network_access);
          ("excludeTmpdirEnvVar", J.Bool exclude_tmpdir_env_var);
          ("excludeSlashTmp", J.Bool exclude_slash_tmp) ]

(* try_to_core: writable roots must be absolute on this host;
   a home-relative or foreign spelling is InvalidInput, not
   silently resolved. *)
let sandbox_policy_try_to_core = function
  | Sandbox_danger_full_access -> Ok Cfg.Danger_full_access
  | Sandbox_read_only { network_access } ->
      Ok (Cfg.Read_only { network_access })
  | Sandbox_external_sandbox { network_access } ->
      Ok
        (Cfg.External_sandbox
           { network_access =
               (match network_access with
                | Network_restricted -> Cfg.Network_restricted
                | Network_enabled -> Cfg.Network_enabled) })
  | Sandbox_workspace_write
      { writable_roots; network_access; exclude_tmpdir_env_var;
        exclude_slash_tmp } -> (
      match
        List.find_opt
          (fun root -> not (W.is_absolute_native_path root))
          writable_roots
      with
      | Some root ->
          W.invalid_input ("writable root is not absolute: " ^ root)
      | None ->
          Ok
            (Cfg.Workspace_write
               { writable_roots; network_access; exclude_tmpdir_env_var;
                 exclude_slash_tmp }))

let sandbox_policy_of_core = function
  | Cfg.Danger_full_access -> Sandbox_danger_full_access
  | Cfg.Read_only { network_access } -> Sandbox_read_only { network_access }
  | Cfg.External_sandbox { network_access } ->
      Sandbox_external_sandbox
        { network_access =
            (match network_access with
             | Cfg.Network_restricted -> Network_restricted
             | Cfg.Network_enabled -> Network_enabled) }
  | Cfg.Workspace_write
      { writable_roots; network_access; exclude_tmpdir_env_var;
        exclude_slash_tmp } ->
      Sandbox_workspace_write
        { writable_roots; network_access; exclude_tmpdir_env_var;
          exclude_slash_tmp }

(* permission_profile_template: the portable projection.
   WorkspaceWrite roots keep their PathUri identity (foreign
   roots included); the template entries are root=read,
   project_roots=write, slash_tmp/tmpdir=write unless
   excluded, each writable root=write, and the protected
   project-root metadata subpaths read-only. No concrete
   Path entry is ever read-only in the template. *)
type permission_profile_template = {
  template_entries : W.core_file_system_sandbox_entry list;
  template_network_enabled : bool;
  template_kind : string;
}

let workspace_write_template_entries writable_root_uris
    ~exclude_tmpdir_env_var ~exclude_slash_tmp =
  let open W in
  [ core_entry (Core_special Core_special_root) Access_read;
    core_entry (Core_special (Core_special_project_roots None)) Access_write ]
  @ (if exclude_slash_tmp then []
     else [ core_entry (Core_special Core_special_slash_tmp) Access_write ])
  @ (if exclude_tmpdir_env_var then []
     else [ core_entry (Core_special Core_special_tmpdir) Access_write ])
  @ List.map
      (fun uri -> core_entry (Core_path uri) Access_write)
      writable_root_uris
  @ List.map
      (fun name ->
        core_entry
          (Core_special (Core_special_project_roots (Some name)))
          Access_read)
      [ ".git"; ".agents"; ".codex"; ".aws" ]

let sandbox_policy_permission_profile_template policy =
  match policy with
  | Sandbox_workspace_write
      { writable_roots; network_access; exclude_tmpdir_env_var;
        exclude_slash_tmp } ->
      let rec to_uris acc = function
        | [] -> Ok (List.rev acc)
        | root :: rest -> (
            match W.permission_path_uri root with
            | Ok uri -> to_uris (uri :: acc) rest
            | Error e -> Error e)
      in
      Result.map
        (fun uris ->
          { template_entries =
              workspace_write_template_entries uris
                ~exclude_tmpdir_env_var ~exclude_slash_tmp;
            template_network_enabled = network_access;
            template_kind = "workspaceWrite" })
        (to_uris [] writable_roots)
  | Sandbox_danger_full_access ->
      Ok
        { template_entries =
            [ W.core_entry (W.Core_special W.Core_special_root)
                W.Access_write ];
          template_network_enabled = true;
          template_kind = "dangerFullAccess" }
  | Sandbox_read_only { network_access } ->
      Ok
        { template_entries =
            [ W.core_entry (W.Core_special W.Core_special_root)
                W.Access_read ];
          template_network_enabled = network_access;
          template_kind = "readOnly" }
  | Sandbox_external_sandbox { network_access } ->
      Ok
        { template_entries =
            [ W.core_entry (W.Core_special W.Core_special_root)
                W.Access_write ];
          template_network_enabled = network_access = Network_enabled;
          template_kind = "externalSandbox" }

(* to_legacy_sandbox_policy_template on a workspace-write
   template: writable roots are the concrete Path write
   entries (legacy spellings), the exclude flags are the
   absence of the slash_tmp/tmpdir entries. A template that
   does not re-project to itself is InvalidInput upstream;
   here the workspace-write shape check stands in for it. *)
let legacy_sandbox_policy_template_of_permission_profile_template template =
  if template.template_kind <> "workspaceWrite" then
    W.invalid_input
      "permission profile cannot be represented by a legacy sandbox \
       template"
  else
    let writable_roots =
      List.filter_map
        (fun entry ->
          match (entry.W.core_entry_path, entry.W.core_entry_access) with
          | W.Core_path uri, W.Access_write ->
              Some (W.legacy_path_string_of_path_uri uri)
          | _ -> None)
        template.template_entries
    in
    let has_special special =
      List.exists
        (fun entry -> entry.W.core_entry_path = W.Core_special special)
        template.template_entries
    in
    Ok
      (Sandbox_workspace_write
         { writable_roots;
           network_access = template.template_network_enabled;
           exclude_tmpdir_env_var = not (has_special W.Core_special_tmpdir);
           exclude_slash_tmp = not (has_special W.Core_special_slash_tmp) })

(* ---- AskForApproval + experimental marking ---- *)

type ask_for_approval = Cfg.ask_for_approval

let ask_for_approval_to_core (policy : ask_for_approval) :
    Cfg.ask_for_approval =
  policy

let ask_for_approval_of_core (policy : Cfg.ask_for_approval) :
    ask_for_approval =
  policy

let ask_for_approval_of_json = Cfg.ask_for_approval_of_json
let ask_for_approval_to_json = Cfg.ask_for_approval_to_json

let ask_for_approval_experimental_reason = function
  | Cfg.Granular _ -> Some "askForApproval.granular"
  | Cfg.Unless_trusted | Cfg.On_request | Cfg.Never -> None

let approval_policy_json_experimental_reason json =
  match json with
  | Some (J.Object fields) when List.mem_assoc "granular" fields ->
      Some "askForApproval.granular"
  | _ -> None

let present_non_null json name =
  match J.find name json with Some J.Null | None -> false | Some _ -> true

(* Config (snake_case wire): approval_policy is
   #[experimental(nested)], approvals_reviewer and apps carry
   their own reasons; first in declaration order wins. *)
let config_experimental_reason json =
  match
    approval_policy_json_experimental_reason
      (J.find "approval_policy" json)
  with
  | Some _ as reason -> reason
  | None ->
      if present_non_null json "approvals_reviewer" then
        Some "config/read.approvalsReviewer"
      else if present_non_null json "apps" then Some "config/read.apps"
      else None

(* ConfigRequirements (camelCase wire):
   allowedApprovalPolicies is #[experimental(nested)] over
   the vec, then the marked fields in declaration order. *)
let config_requirements_experimental_reason json =
  let granular_in_allowed =
    match J.find "allowedApprovalPolicies" json with
    | Some (J.Array policies) ->
        List.exists
          (fun policy ->
            approval_policy_json_experimental_reason (Some policy) <> None)
          policies
    | _ -> false
  in
  if granular_in_allowed then Some "askForApproval.granular"
  else if present_non_null json "allowedApprovalsReviewers" then
    Some "configRequirements/read.allowedApprovalsReviewers"
  else if present_non_null json "hooks" then
    Some "configRequirements/read.hooks"
  else if present_non_null json "network" then
    Some "configRequirements/read.network"
  else if present_non_null json "application" then
    Some "configRequirements/read.application"
  else None

(* ThreadStart/Resume/Fork and TurnStart params carry
   approvalPolicy as #[experimental(nested)]. *)
let client_request_experimental_reason variant params =
  match variant with
  | "ThreadStart" | "ThreadResume" | "ThreadFork" | "TurnStart" ->
      approval_policy_json_experimental_reason
        (J.find "approvalPolicy" params)
  | _ -> None

(* ---- config requirements read ---- *)

let config_requirements_specs =
  [ W.opt "modelProvider"; W.opt "allowedModelProviders";
    W.opt "modelProviders"; W.opt "allowedLoginMethods";
    W.opt "cliAuthCredentialsStore"; W.opt "chatgptBaseUrl";
    W.opt "additionalDeveloperInstructions";
    W.opt "workspaceAnnouncements"; W.opt "allowedApprovalPolicies";
    W.opt "allowedApprovalsReviewers"; W.opt "allowedSandboxModes";
    W.opt "allowedWindowsSandboxImplementations";
    W.opt "allowedPermissionProfiles"; W.opt "defaultPermissions";
    W.opt "allowedWebSearchModes"; W.opt "allowManagedHooksOnly";
    W.opt "allowBrowserAndComputerUse"; W.opt "allowAppshots";
    W.opt "allowRemoteControl";
    W.def "allowLocal" (J.Bool true);
    W.opt "computerUse"; W.opt "browserUse"; W.opt "inAppBrowser";
    W.opt "featureRequirements"; W.opt "hooks";
    W.opt "enforceResidency"; W.opt "network"; W.opt "application";
    W.opt "autoReview"; W.opt "models"; W.opt "sqliteHome";
    W.opt "logDir"; W.opt "modelCatalogJson";
    W.opt "checkForUpdateOnStartup"; W.opt "allowLoginShell";
    W.opt "feedback"; W.opt "otel" ]

let validate_path_uri_field json name =
  match J.find name json with
  | None | Some J.Null -> Ok ()
  | Some (J.String uri) -> (
      match Path_uri.path_uri_parse uri with
      | Ok _ -> Ok ()
      | Error _ -> Error ("invalid path URI for `" ^ name ^ "`: " ^ uri))
  | Some _ -> Error ("invalid type for `" ^ name ^ "`, expected a string")

let config_requirements_of_json json =
  let* normalized = W.normalize_specs config_requirements_specs json in
  let* () = req_bool_shape normalized "allowLocal" in
  let* () = opt_bool_shape normalized "allowManagedHooksOnly" in
  let* () =
    validate_fields normalized
      (List.map
         (fun name json -> validate_path_uri_field json name)
         [ "sqliteHome"; "logDir"; "modelCatalogJson" ])
  in
  Ok normalized

let config_requirements_to_json = config_requirements_of_json

let config_requirements_read_response_specs =
  [ W.opt "supportsIndependentSpeedModes";
    W.nested_opt "requirements" config_requirements_specs ]

let config_requirements_read_response_of_json json =
  let* normalized =
    W.normalize_specs config_requirements_read_response_specs json
  in
  match J.find "requirements" normalized with
  | Some (J.Object _ as requirements) ->
      let* requirements = config_requirements_of_json requirements in
      Ok
        (J.Object
           (List.map
              (fun (key, value) ->
                if key = "requirements" then (key, requirements)
                else (key, value))
              (fields_of normalized)))
  | _ -> Ok normalized

let config_requirements_read_response_to_json =
  config_requirements_read_response_of_json

(* ---- MCP elicitation schema (2025-11-25 primitives) ---- *)

let deny_unknown_fields json allowed =
  match
    List.find_opt
      (fun (key, _) -> not (List.mem key allowed))
      (fields_of json)
  with
  | Some (key, _) -> Error ("unknown field `" ^ key ^ "`")
  | None -> Ok ()

let opt_string_field json name =
  match J.find name json with
  | None | Some J.Null -> Ok None
  | Some (J.String value) -> Ok (Some value)
  | Some _ -> Error ("invalid type for `" ^ name ^ "`, expected a string")

let opt_bool_field json name =
  match J.find name json with
  | None | Some J.Null -> Ok None
  | Some (J.Bool value) -> Ok (Some value)
  | Some _ -> Error ("invalid type for `" ^ name ^ "`, expected a boolean")

let opt_u64_field json name =
  match J.find name json with
  | None | Some J.Null -> Ok None
  | Some (J.Number text) -> (
      match int_of_string_opt text with
      | Some value when value >= 0 -> Ok (Some value)
      | _ -> Error ("invalid value for `" ^ name ^ "`, expected u64"))
  | Some _ -> Error ("invalid type for `" ^ name ^ "`, expected u64")

let opt_string_list_field json name =
  match J.find name json with
  | None | Some J.Null -> Ok None
  | Some _ ->
      Result.map (fun values -> Some values)
        (string_list_field_default json name)

let emit_opt acc name = function
  | None -> acc
  | Some value -> acc @ [ (name, value) ]

let opt_u32_field json name =
  match J.find name json with
  | None | Some J.Null -> Ok None
  | Some (J.Number text) -> (
      match Int64.of_string_opt text with
      | Some value when value >= 0L && value <= 4294967295L ->
          Ok (Some (Int64.to_int value))
      | _ -> Error ("invalid value for `" ^ name ^ "`, expected u32"))
  | Some _ -> Error ("invalid type for `" ^ name ^ "`, expected u32")

let title_description_fields json =
  let* title = opt_string_field json "title" in
  let* description = opt_string_field json "description" in
  Ok
    (emit_opt
       (emit_opt [] "title" (Option.map (fun v -> J.String v) title))
       "description"
       (Option.map (fun v -> J.String v) description))

let const_options_field json name =
  match J.find name json with
  | Some (J.Array items) ->
      let rec go acc = function
        | [] -> Ok (List.rev acc)
        | item :: rest ->
            let* () = check_no_duplicate_fields item in
            let* () = deny_unknown_fields item [ "const"; "title" ] in
            let* const_ = string_field item "const" in
            let* title = string_field item "title" in
            go
              (J.Object
                 [ ("const", J.String const_); ("title", J.String title) ]
              :: acc)
              rest
      in
      go [] items
  | _ -> Error ("missing field `" ^ name ^ "`")

(* Each primitive arm returns (kind, normalized) or an error;
   untagged order is Enum, String, Number, Boolean, and
   within Enum: SingleSelect, MultiSelect, Legacy. *)
let elicitation_string_schema json =
  let* () =
    deny_unknown_fields json
      [ "type"; "title"; "description"; "minLength"; "maxLength";
        "format"; "default" ]
  in
  match J.find "type" json with
  | Some (J.String "string") ->
      let* head = title_description_fields json in
      let* min_length = opt_u32_field json "minLength" in
      let* max_length = opt_u32_field json "maxLength" in
      let* format = opt_string_field json "format" in
      let* () =
        match format with
        | None -> Ok ()
        | Some value
          when List.mem value [ "email"; "uri"; "date"; "date-time" ] ->
            Ok ()
        | Some other ->
            Error ("unknown variant `" ^ other ^ "` for `format`")
      in
      let* default = opt_string_field json "default" in
      Ok
        ( "string",
          J.Object
            ((("type", J.String "string") :: head)
            |> fun fields ->
            emit_opt fields "minLength" (Option.map J.int min_length)
            |> fun fields ->
            emit_opt fields "maxLength" (Option.map J.int max_length)
            |> fun fields ->
            emit_opt fields "format"
              (Option.map (fun v -> J.String v) format)
            |> fun fields ->
            emit_opt fields "default"
              (Option.map (fun v -> J.String v) default)) )
  | _ -> Error "expected `string` type"

(* Integer-typed schemas render integral float bounds as
   integers (99.0 -> 99); number-typed schemas and exact
   integer spellings (i64/u64 range) keep source text. *)
let elicitation_number_value type_ = function
  | J.Number text as value ->
      if type_ <> "integer" then value
      else if
        String.contains text '.' || String.contains text 'e'
        || String.contains text 'E'
      then
        match float_of_string_opt text with
        | Some number
          when number = Float.floor number
               && number >= -9223372036854775808.0
               && number < 9223372036854775808.0 ->
            J.Number (Int64.to_string (Int64.of_float number))
        | _ -> value
      else value
  | other -> other

let elicitation_number_schema json =
  let* () =
    deny_unknown_fields json
      [ "type"; "title"; "description"; "minimum"; "maximum"; "default" ]
  in
  match J.find "type" json with
  | Some (J.String (("number" | "integer") as type_)) ->
      let* head = title_description_fields json in
      let bound name =
        match J.find name json with
        | None | Some J.Null -> Ok None
        | Some (J.Number _ as value) ->
            Ok (Some (elicitation_number_value type_ value))
        | Some _ ->
            Error ("invalid type for `" ^ name ^ "`, expected a number")
      in
      let* minimum = bound "minimum" in
      let* maximum = bound "maximum" in
      let* default = bound "default" in
      Ok
        ( "number",
          J.Object
            ((("type", J.String type_) :: head)
            |> fun fields -> emit_opt fields "minimum" minimum
            |> fun fields -> emit_opt fields "maximum" maximum
            |> fun fields -> emit_opt fields "default" default) )
  | _ -> Error "expected `number` or `integer` type"

let elicitation_boolean_schema json =
  let* () =
    deny_unknown_fields json [ "type"; "title"; "description"; "default" ]
  in
  match J.find "type" json with
  | Some (J.String "boolean") ->
      let* head = title_description_fields json in
      let* default = opt_bool_field json "default" in
      Ok
        ( "boolean",
          J.Object
            (emit_opt
               (("type", J.String "boolean") :: head)
               "default"
               (Option.map (fun v -> J.Bool v) default)) )
  | _ -> Error "expected `boolean` type"

let elicitation_enum_schema json =
  let single_untitled () =
    let* () =
      deny_unknown_fields json
        [ "type"; "title"; "description"; "enum"; "default" ]
    in
    match (J.find "type" json, J.find "enum" json) with
    | Some (J.String "string"), Some _ ->
        let* head = title_description_fields json in
        let* values = string_list_field_default json "enum" in
        let* default = opt_string_field json "default" in
        Ok
          ( "enumSingleSelectUntitled",
            J.Object
              (emit_opt
                 ((("type", J.String "string") :: head)
                 @ [ ( "enum",
                       J.Array
                         (List.map (fun v -> J.String v) values) ) ])
                 "default"
                 (Option.map (fun v -> J.String v) default)) )
    | _ -> Error "expected untitled single-select enum"
  in
  let single_titled () =
    let* () =
      deny_unknown_fields json
        [ "type"; "title"; "description"; "oneOf"; "default" ]
    in
    match J.find "type" json with
    | Some (J.String "string") ->
        let* head = title_description_fields json in
        let* options = const_options_field json "oneOf" in
        let* default = opt_string_field json "default" in
        Ok
          ( "enumSingleSelectTitled",
            J.Object
              (emit_opt
                 ((("type", J.String "string") :: head)
                 @ [ ("oneOf", J.Array options) ])
                 "default"
                 (Option.map (fun v -> J.String v) default)) )
    | _ -> Error "expected titled single-select enum"
  in
  let multi items_kind =
    let* () =
      deny_unknown_fields json
        [ "type"; "title"; "description"; "minItems"; "maxItems"; "items";
          "default" ]
    in
    match (J.find "type" json, J.find "items" json) with
    | Some (J.String "array"), Some items ->
        let* head = title_description_fields json in
        let* min_items = opt_u64_field json "minItems" in
        let* max_items = opt_u64_field json "maxItems" in
        let* items_json =
          if items_kind = "untitled" then
            let* () = check_no_duplicate_fields items in
            let* () = deny_unknown_fields items [ "type"; "enum" ] in
            match J.find "type" items with
            | Some (J.String "string") ->
                let* values = string_list_field_default items "enum" in
                if J.find "enum" items = None then
                  Error "missing field `enum`"
                else
                  Ok
                    (J.Object
                       [ ("type", J.String "string");
                         ( "enum",
                           J.Array
                             (List.map (fun v -> J.String v) values) ) ])
            | _ -> Error "expected `string` items type"
          else
            let* () = check_no_duplicate_fields items in
            let* () =
              deny_unknown_fields items [ "anyOf"; "oneOf" ]
            in
            let* () =
              if
                J.find "anyOf" items <> None
                && J.find "oneOf" items <> None
              then Error "duplicate field `anyOf`"
              else Ok ()
            in
            (* anyOf is canonical; oneOf is its deserialize alias. *)
            let name =
              if J.find "anyOf" items <> None then "anyOf" else "oneOf"
            in
            Result.map
              (fun options -> J.Object [ ("anyOf", J.Array options) ])
              (const_options_field items name)
        in
        let* default = opt_string_list_field json "default" in
        Ok
          ( (if items_kind = "untitled" then "enumMultiSelectUntitled"
             else "enumMultiSelectTitled"),
            J.Object
              ((("type", J.String "array") :: head)
              |> fun fields ->
              emit_opt fields "minItems" (Option.map J.int min_items)
              |> fun fields ->
              emit_opt fields "maxItems" (Option.map J.int max_items)
              |> fun fields -> fields @ [ ("items", items_json) ]
              |> fun fields ->
              emit_opt fields "default"
                (Option.map
                   (fun values ->
                     J.Array (List.map (fun v -> J.String v) values))
                   default)) )
    | _ -> Error "expected multi-select enum"
  in
  let legacy () =
    let* () =
      deny_unknown_fields json
        [ "type"; "title"; "description"; "enum"; "enumNames"; "default" ]
    in
    match (J.find "type" json, J.find "enum" json) with
    | Some (J.String "string"), Some _ ->
        let* head = title_description_fields json in
        let* values = string_list_field_default json "enum" in
        let* names = opt_string_list_field json "enumNames" in
        let* default = opt_string_field json "default" in
        Ok
          ( "enumLegacy",
            J.Object
              ((("type", J.String "string") :: head)
              @ [ ( "enum",
                    J.Array (List.map (fun v -> J.String v) values) ) ]
              |> fun fields ->
              emit_opt fields "enumNames"
                (Option.map
                   (fun values ->
                     J.Array (List.map (fun v -> J.String v) values))
                   names)
              |> fun fields ->
              emit_opt fields "default"
                (Option.map (fun v -> J.String v) default)) )
    | _ -> Error "expected legacy titled enum"
  in
  match single_untitled () with
  | Ok _ as ok -> ok
  | Error _ -> (
      match single_titled () with
      | Ok _ as ok -> ok
      | Error _ -> (
          match multi "untitled" with
          | Ok _ as ok -> ok
          | Error _ -> (
              match multi "titled" with
              | Ok _ as ok -> ok
              | Error _ -> legacy ())))

let elicitation_primitive_schema_of_json json =
  match check_no_duplicate_fields json with
  | Error e -> Error e
  | Ok () -> (
      match elicitation_enum_schema json with
  | Ok _ as ok -> ok
  | Error _ -> (
      match elicitation_string_schema json with
      | Ok _ as ok -> ok
      | Error _ -> (
          match elicitation_number_schema json with
          | Ok _ as ok -> ok
          | Error _ -> (
              match elicitation_boolean_schema json with
              | Ok _ as ok -> ok
              | Error _ ->
                  Error
                    "data did not match any variant of untagged enum \
                     McpElicitationPrimitiveSchema"))))

let elicitation_primitive_schema_to_json json =
  Result.map snd (elicitation_primitive_schema_of_json json)

let elicitation_schema_of_json json =
  let* () = check_no_duplicate_fields json in
  let* () =
    deny_unknown_fields json [ "$schema"; "type"; "properties"; "required" ]
  in
  match (J.find "type" json, J.find "properties" json) with
  | Some (J.String "object"), Some (J.Object properties) ->
      let* schema_uri = opt_string_field json "$schema" in
      let* required = opt_string_list_field json "required" in
      let sorted =
        List.sort (fun (a, _) (b, _) -> String.compare a b) properties
      in
      let rec go acc = function
        | [] -> Ok (List.rev acc)
        | (name, property) :: rest -> (
            match elicitation_primitive_schema_of_json property with
            | Ok (_, normalized) -> go ((name, normalized) :: acc) rest
            | Error e -> Error e)
      in
      let* properties = go [] sorted in
      Ok
        (J.Object
           (emit_opt [] "$schema"
              (Option.map (fun v -> J.String v) schema_uri)
           @ [ ("type", J.String "object");
               ("properties", J.Object properties) ]
           |> fun fields ->
           emit_opt fields "required"
             (Option.map
                (fun values ->
                  J.Array (List.map (fun v -> J.String v) values))
                required)))
  | Some (J.String other), _ ->
      Error ("unknown variant `" ^ other ^ "`, expected `object`")
  | _ -> Error "missing field `type` or `properties`"

let elicitation_schema_to_json = elicitation_schema_of_json

(* ---- MCP elicitation request/response ---- *)

let elicitation_action_variants = [ "accept"; "decline"; "cancel" ]

let elicitation_response_specs =
  [ W.req "action"; W.opt "content"; W.opt "_meta" ]

let elicitation_response_of_json json =
  let* normalized = W.normalize_specs elicitation_response_specs json in
  let* () =
    W.validate_enum_field normalized "action" elicitation_action_variants
  in
  Ok normalized

let elicitation_response_to_json = elicitation_response_of_json

(* rmcp ElicitResult carries action + content only; the v2
   response adds _meta, always rendered (null when absent),
   and converting back drops it. *)
let elicitation_response_of_rmcp_result json =
  let* action = string_field json "action" in
  let content =
    match J.find "content" json with Some value -> value | None -> J.Null
  in
  elicitation_response_of_json
    (J.Object
       [ ("action", J.String action); ("content", content);
         ("_meta", J.Null) ])

let rmcp_result_of_elicitation_response json =
  let* normalized = elicitation_response_of_json json in
  let* action = string_field normalized "action" in
  let content =
    match J.find "content" normalized with
    | Some value -> value
    | None -> J.Null
  in
  Ok (J.Object [ ("action", J.String action); ("content", content) ])

(* v2 request: tag mode, camelCase fields, _meta always
   rendered. Form requestedSchema is the typed schema;
   openai/form and openaiForm keep it an opaque Value. *)
let elicitation_request_of_json json =
  let* () =
    check_no_duplicates json
      [ "mode"; "_meta"; "title"; "description"; "challenge"; "message";
        "requestedSchema"; "url"; "elicitationId" ]
  in
  let meta =
    match J.find "_meta" json with Some value -> value | None -> J.Null
  in
  match J.find "mode" json with
  | Some (J.String "openai/userVerification") ->
      let* title = string_field json "title" in
      let* description = string_field json "description" in
      let* challenge = string_field json "challenge" in
      Ok
        (J.Object
           [ ("mode", J.String "openai/userVerification");
             ("_meta", meta); ("title", J.String title);
             ("description", J.String description);
             ("challenge", J.String challenge) ])
  | Some (J.String "form") ->
      let* message = string_field json "message" in
      let* schema =
        match J.find "requestedSchema" json with
        | Some schema -> elicitation_schema_of_json schema
        | None -> Error "missing field `requestedSchema`"
      in
      Ok
        (J.Object
           [ ("mode", J.String "form"); ("_meta", meta);
             ("message", J.String message);
             ("requestedSchema", schema) ])
  | Some (J.String (("openai/form" | "openaiForm") as mode)) ->
      let* message = string_field json "message" in
      let* schema =
        match J.find "requestedSchema" json with
        | Some schema -> Ok schema
        | None -> Error "missing field `requestedSchema`"
      in
      Ok
        (J.Object
           [ ("mode", J.String mode); ("_meta", meta);
             ("message", J.String message);
             ("requestedSchema", schema) ])
  | Some (J.String "url") ->
      let* message = string_field json "message" in
      let* url = string_field json "url" in
      let* elicitation_id = string_field json "elicitationId" in
      Ok
        (J.Object
           [ ("mode", J.String "url"); ("_meta", meta);
             ("message", J.String message); ("url", J.String url);
             ("elicitationId", J.String elicitation_id) ])
  | Some (J.String other) ->
      Error ("unknown variant `" ^ other ^ "` for `mode`")
  | _ -> Error "missing field `mode`"

let elicitation_request_to_json = elicitation_request_of_json

(* Core ElicitationRequest wire is snake_case with _meta
   skipped when None; conversion camelizes the fields and
   parses the form schema into the typed form (null or
   invalid schemas are conversion errors). *)
let elicitation_request_of_core_json json =
  let* () =
    check_no_duplicates json
      [ "mode"; "_meta"; "title"; "description"; "challenge"; "message";
        "requested_schema"; "url"; "elicitation_id" ]
  in
  let meta =
    match J.find "_meta" json with Some value -> value | None -> J.Null
  in
  match J.find "mode" json with
  | Some (J.String "openai/userVerification") ->
      let* title = string_field json "title" in
      let* description = string_field json "description" in
      let* challenge = string_field json "challenge" in
      elicitation_request_of_json
        (J.Object
           [ ("mode", J.String "openai/userVerification");
             ("_meta", meta); ("title", J.String title);
             ("description", J.String description);
             ("challenge", J.String challenge) ])
  | Some (J.String "form") ->
      let* message = string_field json "message" in
      let* schema =
        match J.find "requested_schema" json with
        | Some schema -> elicitation_schema_of_json schema
        | None -> Error "missing field `requested_schema`"
      in
      Ok
        (J.Object
           [ ("mode", J.String "form"); ("_meta", meta);
             ("message", J.String message);
             ("requestedSchema", schema) ])
  | Some (J.String (("openai/form" | "openaiForm") as mode)) ->
      let* message = string_field json "message" in
      let* schema =
        match J.find "requested_schema" json with
        | Some schema -> Ok schema
        | None -> Error "missing field `requested_schema`"
      in
      Ok
        (J.Object
           [ ("mode", J.String mode); ("_meta", meta);
             ("message", J.String message);
             ("requestedSchema", schema) ])
  | Some (J.String "url") ->
      let* message = string_field json "message" in
      let* url = string_field json "url" in
      let* elicitation_id = string_field json "elicitation_id" in
      Ok
        (J.Object
           [ ("mode", J.String "url"); ("_meta", meta);
             ("message", J.String message); ("url", J.String url);
             ("elicitationId", J.String elicitation_id) ])
  | Some (J.String other) ->
      Error ("unknown variant `" ^ other ^ "` for `mode`")
  | _ -> Error "missing field `mode`"

(* ---- MCP server status ---- *)

let mcp_server_info_specs =
  [ W.req "name"; W.opt "title"; W.req "version"; W.opt "description";
    W.opt "icons"; W.opt "websiteUrl" ]

let mcp_auth_status_variants =
  [ "unknown"; "unsupported"; "notLoggedIn"; "bearerToken"; "oAuth" ]

let mcp_server_connection_status_variants =
  [ "notStarted"; "starting"; "connected"; "authenticationRequired";
    "failed"; "cancelled"; "disabled" ]

(* Older inventory omits the newer Option fields; they read
   None and render null. *)
let mcp_server_status_specs =
  [ W.req "name"; W.opt "environmentId"; W.opt "runtimeStatus";
    W.opt "pluginId"; W.opt "httpOrigin"; W.opt "httpUrl";
    W.nested_opt "serverInfo" mcp_server_info_specs;
    W.opt "serverCapabilities"; W.opt "toolListMeta"; W.req "tools";
    W.opt "toolsError"; W.req "resources"; W.req "resourceTemplates";
    W.req "authStatus" ]

let mcp_server_status_of_json json =
  let* normalized = W.normalize_specs mcp_server_status_specs json in
  let* () = req_string_shape normalized "name" in
  let* () = req_object_shape normalized "tools" in
  let* () = req_array_shape normalized "resources" in
  let* () = req_array_shape normalized "resourceTemplates" in
  let* () =
    W.validate_enum_field normalized "authStatus" mcp_auth_status_variants
  in
  let* () =
    W.validate_enum_field normalized "runtimeStatus"
      mcp_server_connection_status_variants
  in
  Ok normalized

let mcp_server_status_to_json = mcp_server_status_of_json

let list_mcp_server_status_response_specs =
  [ W.array_req "data" mcp_server_status_specs; W.opt "nextCursor" ]

let list_mcp_server_status_response_of_json json =
  let* normalized =
    W.normalize_specs list_mcp_server_status_response_specs json
  in
  match J.find "data" normalized with
  | Some (J.Array items) ->
      let rec go acc = function
        | [] -> Ok (List.rev acc)
        | item :: rest -> (
            match mcp_server_status_of_json item with
            | Ok status -> go (status :: acc) rest
            | Error e -> Error e)
      in
      let* data = go [] items in
      Ok
        (J.Object
           (List.map
              (fun (key, value) ->
                if key = "data" then (key, J.Array data) else (key, value))
              (fields_of normalized)))
  | _ -> Error "missing field `data`"

let list_mcp_server_status_response_to_json =
  list_mcp_server_status_response_of_json

let mcp_server_startup_state_variants =
  [ "starting"; "ready"; "failed"; "cancelled" ]

let mcp_server_status_updated_notification_specs =
  [ W.opt "threadId"; W.req "name"; W.opt "environmentId"; W.req "status";
    W.opt "durationMs"; W.opt "error"; W.opt "failureReason" ]

let mcp_server_status_updated_notification_of_json json =
  let* normalized =
    W.normalize_specs mcp_server_status_updated_notification_specs json
  in
  let* () = opt_string_shape normalized "threadId" in
  let* () = req_string_shape normalized "name" in
  let* () = opt_string_shape normalized "environmentId" in
  let* () =
    opt_int_shape normalized "durationMs" ~min:0L ~max:Int64.max_int
  in
  let* () = opt_string_shape normalized "error" in
  let* () =
    W.validate_enum_field normalized "status"
      mcp_server_startup_state_variants
  in
  let* () =
    W.validate_enum_field normalized "failureReason"
      [ "reauthenticationRequired" ]
  in
  Ok normalized

let mcp_server_status_updated_notification_to_json =
  mcp_server_status_updated_notification_of_json

let mcp_server_status_updated_server_notification json =
  Result.map
    (fun params ->
      J.Object
        [ ("method", J.String "mcpServer/startupStatus/updated");
          ("params", params) ])
    (mcp_server_status_updated_notification_of_json json)

(* ---- MCP client-request params (unit-test round 17) ----
   McpServerOauthLoginParams / McpResourceReadParams
   (protocol/v2/mcp.rs): the envelope previously kept these
   as Pass_object, so a login with no server name and a
   resource read with no server/uri decoded as valid
   requests.  scopes / timeoutSecs are default +
   skip_serializing_if Option::is_none; _meta is an
   Option<Map>; the read target linkId is required-nullable
   (deserialize_with Option::deserialize), so omitting it is
   an error while null explicitly requests no-auth access. *)
let mcp_server_oauth_login_params_specs =
  [ W.req "name";
    W.opt "environmentId";
    W.opt "threadId";
    W.opt "clientRegistration";
    W.opt_skip "scopes";
    W.opt_skip "timeoutSecs" ]

let mcp_server_oauth_login_params_of_json json =
  let* normalized =
    W.normalize_specs mcp_server_oauth_login_params_specs json
  in
  let* () = req_string_shape normalized "name" in
  let* () = opt_string_shape normalized "environmentId" in
  let* () = opt_string_shape normalized "threadId" in
  let* () =
    W.validate_enum_field normalized "clientRegistration"
      [ "auto"; "cimd"; "dcr" ]
  in
  let* () = opt_string_list_shape normalized "scopes" in
  let* () =
    opt_int_shape normalized "timeoutSecs" ~min:Int64.min_int
      ~max:Int64.max_int
  in
  Ok normalized

let mcp_server_oauth_login_params_to_json =
  mcp_server_oauth_login_params_of_json

let mcp_resource_read_target_specs =
  [ W.req "connectorId";
    W.custom "linkId" (function
      | None -> Error "missing field `linkId`"
      | Some J.Null -> Ok (Some J.Null)
      | Some (J.String _ as value) -> Ok (Some value)
      | Some _ -> Error "invalid type for linkId, expected a string") ]

let mcp_resource_read_params_specs =
  [ W.opt "_meta";
    W.opt "threadId";
    W.opt "originCallId";
    W.req "server";
    W.opt "environmentId";
    W.req "uri";
    W.opt "connectorId";
    W.nested_opt "target" mcp_resource_read_target_specs ]

let mcp_resource_read_params_of_json json =
  let* normalized =
    W.normalize_specs mcp_resource_read_params_specs json
  in
  let* () =
    match J.find "_meta" normalized with
    | None | Some J.Null | Some (J.Object _) -> Ok ()
    | Some _ -> Error "invalid type for _meta, expected a map"
  in
  let* () = opt_string_shape normalized "threadId" in
  let* () = opt_string_shape normalized "originCallId" in
  let* () = req_string_shape normalized "server" in
  let* () = opt_string_shape normalized "environmentId" in
  let* () = req_string_shape normalized "uri" in
  let* () = opt_string_shape normalized "connectorId" in
  let* () =
    match J.find "target" normalized with
    | Some (J.Object _ as target) -> req_string_shape target "connectorId"
    | _ -> Ok ()
  in
  Ok normalized

let mcp_resource_read_params_to_json = mcp_resource_read_params_of_json

(* ---- guardian approval review ---- *)

let guardian_approval_review_specs =
  [ W.req "status"; W.opt "riskLevel"; W.opt "userAuthorization";
    W.opt "rationale" ]

let guardian_approval_review_of_json json =
  let* normalized = W.normalize_specs guardian_approval_review_specs json in
  let* () =
    W.validate_enum_field normalized "status"
      [ "inProgress"; "approved"; "denied"; "timedOut"; "aborted" ]
  in
  let* () =
    W.validate_enum_field normalized "riskLevel"
      [ "low"; "medium"; "high"; "critical" ]
  in
  let* () =
    W.validate_enum_field normalized "userAuthorization"
      [ "unknown"; "low"; "medium"; "high" ]
  in
  Ok normalized

let guardian_approval_review_to_json = guardian_approval_review_of_json

(* cwd/files keep the LegacyAppPathString spelling verbatim
   (foreign drive/UNC included); only the writeStdin core
   conversion resolves through PathUri. *)
let guardian_approval_review_action_of_json json =
  match J.find "type" json with
  | Some (J.String "command") ->
      let* normalized =
        W.normalize_specs
          [ W.req "type"; W.req "source"; W.req "command"; W.req "cwd" ]
          json
      in
      let* () =
        W.validate_enum_field normalized "source"
          [ "shell"; "unifiedExec" ]
      in
      let* () = req_string_shape normalized "command" in
      let* () = req_string_shape normalized "cwd" in
      Ok normalized
  | Some (J.String "execve") ->
      let* normalized =
        W.normalize_specs
          [ W.req "type"; W.req "source"; W.req "program"; W.req "argv";
            W.req "cwd" ]
          json
      in
      let* () =
        W.validate_enum_field normalized "source"
          [ "shell"; "unifiedExec" ]
      in
      let* () = req_string_shape normalized "program" in
      let* () = req_string_list_shape normalized "argv" in
      let* () = req_string_shape normalized "cwd" in
      Ok normalized
  | Some (J.String "writeStdin") ->
      let* normalized =
        W.normalize_specs
          [ W.req "type"; W.req "approvalId"; W.req "processId";
            W.req "stdin"; W.req "cwd" ]
          json
      in
      let* () =
        validate_fields normalized
          (List.map
             (fun name json -> req_string_shape json name)
             [ "approvalId"; "processId"; "stdin"; "cwd" ])
      in
      Ok normalized
  | Some (J.String "applyPatch") ->
      let* normalized =
        W.normalize_specs [ W.req "type"; W.req "cwd"; W.req "files" ]
          json
      in
      let* () = req_string_shape normalized "cwd" in
      let* () = req_string_list_shape normalized "files" in
      Ok normalized
  | Some (J.String "networkAccess") ->
      let* normalized =
        W.normalize_specs
          [ W.req "type"; W.req "target"; W.req "host"; W.req "protocol";
            W.req "port" ]
          json
      in
      let* () = req_string_shape normalized "target" in
      let* () = req_string_shape normalized "host" in
      let* () =
        W.validate_enum_field normalized "protocol"
          [ "http"; "https"; "socks5Tcp"; "socks5Udp" ]
      in
      let* () = int_shape normalized "port" ~min:0L ~max:65535L in
      Ok normalized
  | Some (J.String "mcpToolCall") ->
      let* normalized =
        W.normalize_specs
          [ W.req "type"; W.req "server"; W.req "toolName";
            W.opt "connectorId"; W.opt "connectorName"; W.opt "toolTitle" ]
          json
      in
      let* () = req_string_shape normalized "server" in
      let* () = req_string_shape normalized "toolName" in
      let* () =
        validate_fields normalized
          (List.map
             (fun name json -> opt_string_shape json name)
             [ "connectorId"; "connectorName"; "toolTitle" ])
      in
      Ok normalized
  | Some (J.String "requestPermissions") ->
      let* normalized =
        W.normalize_specs
          [ W.req "type"; W.opt "reason"; W.req "permissions" ]
          json
      in
      let* () = opt_string_shape normalized "reason" in
      let* () = req_object_shape normalized "permissions" in
      Ok normalized
  | Some (J.String other) ->
      Error ("unknown variant `" ^ other ^ "` for `type`")
  | _ -> Error "missing field `type`"

let guardian_approval_review_action_to_json =
  guardian_approval_review_action_of_json

(* Core WriteStdin cwd is a PathUri; the v2 action renders
   its legacy native spelling, and converting back resolves
   the inferred convention to the same URI. *)
let guardian_write_stdin_action_of_core ~approval_id ~process_id ~stdin
    ~cwd_uri =
  match Path_uri.path_uri_parse cwd_uri with
  | Error _ -> Error ("invalid cwd URI: " ^ cwd_uri)
  | Ok uri ->
      Ok
        (J.Object
           [ ("type", J.String "writeStdin");
             ("approvalId", J.String approval_id);
             ("processId", J.String process_id);
             ("stdin", J.String stdin);
             ("cwd", J.String (W.legacy_path_string_of_path_uri uri)) ])

let guardian_write_stdin_core_cwd_uri action =
  let* normalized = guardian_approval_review_action_of_json action in
  let* cwd = string_field normalized "cwd" in
  match W.permission_path_uri cwd with
  | Ok uri -> Ok (Path_uri.path_uri_to_string uri)
  | Error e -> Error e.W.error_message

(* ---- network requirements ---- *)

let network_requirements_specs =
  [ W.opt "enabled"; W.opt "httpPort"; W.opt "socksPort";
    W.opt "allowUpstreamProxy"; W.opt "dangerouslyAllowNonLoopbackProxy";
    W.opt "dangerouslyAllowAllUnixSockets"; W.opt "domains";
    W.opt "reviewDomains"; W.opt "managedAllowedDomainsOnly";
    W.opt "allowedDomains"; W.opt "deniedDomains"; W.opt "unixSockets";
    W.opt "allowUnixSockets"; W.opt "allowLocalBinding" ]

let validate_permission_map json name =
  match J.find name json with
  | None | Some J.Null -> Ok ()
  | Some (J.Object entries) ->
      if
        List.for_all
          (fun (_, value) ->
            value = J.String "allow" || value = J.String "deny")
          entries
      then Ok ()
      else
        Error
          ("invalid value in `" ^ name ^ "`, expected `allow` or `deny`")
  | Some _ -> Error ("invalid type for `" ^ name ^ "`, expected a map")

let sort_permission_map json name =
  match J.find name json with
  | Some (J.Object entries) ->
      (* BTreeMap deserialize: a duplicate key keeps the
         last spelling, rendered once. *)
      let deduped =
        List.fold_left
          (fun acc (key, value) ->
            (key, value) :: List.remove_assoc key acc)
          [] entries
      in
      J.Object
        (List.map
           (fun (key, value) ->
             if key = name then
               ( key,
                 J.Object
                   (List.sort
                      (fun (a, _) (b, _) -> String.compare a b)
                      deduped) )
             else (key, value))
           (fields_of json))
  | _ -> json

(* Canonical domains/unixSockets maps (BTreeMap order) ride
   alongside the legacy allowed/denied/allow lists; every
   field is an Option rendering null when absent. *)
let network_requirements_of_json json =
  let* normalized = W.normalize_specs network_requirements_specs json in
  let* () =
    validate_fields normalized
      (List.map
         (fun name json -> opt_bool_shape json name)
         [ "enabled"; "allowUpstreamProxy";
           "dangerouslyAllowNonLoopbackProxy";
           "dangerouslyAllowAllUnixSockets"; "managedAllowedDomainsOnly";
           "allowLocalBinding" ])
  in
  let* () =
    validate_fields normalized
      (List.map
         (fun name json ->
           opt_int_shape json name ~min:0L ~max:65535L)
         [ "httpPort"; "socksPort" ])
  in
  let* () =
    validate_fields normalized
      (List.map
         (fun name json -> opt_string_list_shape json name)
         [ "reviewDomains"; "allowedDomains"; "deniedDomains";
           "allowUnixSockets" ])
  in
  let* () = validate_permission_map normalized "domains" in
  let* () = validate_permission_map normalized "unixSockets" in
  Ok
    (sort_permission_map
       (sort_permission_map normalized "domains")
       "unixSockets")

let network_requirements_to_json = network_requirements_of_json

(* ---- audio user input ---- *)

(* v2 Audio flattens the untagged reference ({url} inline
   first, then {fileId}); unknown fields such as a legacy
   durationMs are ignored on decode and never re-rendered. *)
let user_input_audio_of_json json =
  match check_no_duplicates json [ "type"; "url"; "fileId" ] with
  | Error e -> Error e
  | Ok () -> (
      match J.find "type" json with
  | Some (J.String "audio") -> (
      match (J.find "url" json, J.find "fileId" json) with
      | Some (J.String url), _ ->
          Ok
            (J.Object
               [ ("type", J.String "audio"); ("url", J.String url) ])
      | _, Some (J.String file_id) ->
          Ok
            (J.Object
               [ ("type", J.String "audio");
                 ("fileId", J.String file_id) ])
      | _ ->
          Error
            "data did not match any variant of untagged enum \
             AudioReference")
      | Some (J.String other) ->
          Error ("unknown variant `" ^ other ^ "`, expected `audio`")
      | _ -> Error "missing field `type`")

let user_input_audio_to_json = user_input_audio_of_json

(* Core AudioReference spells the file form file_id. *)
let user_input_audio_into_core json =
  let* normalized = user_input_audio_of_json json in
  match (J.find "url" normalized, J.find "fileId" normalized) with
  | Some (J.String url), _ ->
      Ok (J.Object [ ("type", J.String "audio"); ("url", J.String url) ])
  | _, Some (J.String file_id) ->
      Ok
        (J.Object
           [ ("type", J.String "audio"); ("file_id", J.String file_id) ])
  | _ -> Error "missing audio reference"

let user_input_audio_of_core json =
  match check_no_duplicates json [ "type"; "url"; "file_id" ] with
  | Error e -> Error e
  | Ok () -> (
      match (J.find "url" json, J.find "file_id" json) with
  | Some (J.String url), _ ->
      Ok (J.Object [ ("type", J.String "audio"); ("url", J.String url) ])
  | _, Some (J.String file_id) ->
      Ok
        (J.Object
           [ ("type", J.String "audio"); ("fileId", J.String file_id) ])
  | _ -> Error "missing audio reference")
