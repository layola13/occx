(* Unit-test transcription round 14 (appserver line):
   command/exec policy admission (sandboxPolicy /
   permissionProfile), non-inheritable env scrub and
   timeout expiration, semantic 1:1 from upstream
   app-server/src/request_processors/
   command_exec_processor.rs (empty command, policy
   combination, size/cap/timeout combinations, env merge
   then non-inheritable retain, apply-patch env inject,
   timeout sign, permission-profile load and
   sandbox-policy try_to_core admission before spawn),
   process_exec_processor.rs (same env retain, timeout
   expiration arms), app-server-protocol
   v2/permissions.rs (SandboxPolicy variants and
   try_to_core writable-root validation),
   protocol/src/shell_environment.rs
   (NON_INHERITABLE_ENV_VARS, case-insensitive),
   protocol/src/models.rs (built-in permission profile
   ids), config/src/permissions_toml.rs (profile entries
   and extends resolution) and core/src/exec.rs +
   app-server/src/command_exec.rs (default timeout
   10_000 ms, timeout exit code 124).  Suite pins:
   tests/suite/v2/command_exec.rs
   command_exec_accepts_permission_profile,
   command_exec_rejects_sandbox_policy_with_permission_
   profile, command_exec_env_overrides_merge_with_server_
   environment_and_support_unset.

   Lion four-class: pure semantic = policy shape/type
   validation, profile resolution, env scrub table and
   timeout resolution below; mock IO = in-process
   processor dispatch probes in codex_selftest.ml
   (rejected policy/profile never executes the marker
   command, scrubbed vars never reach the child,
   timeout kills with 124); blocked = live sandbox
   enforcement behind an admitted restrictive policy
   (linux-sandbox/landlock supply is the sandbox track;
   admission here is fail-closed on invalid policy but
   a valid readOnly/workspaceWrite command still runs
   unsandboxed in this dispatch -- registered, not
   fake-converted), managed-requirements deny-read /
   allowed-profile admission, network-proxy startup and
   the 14 native census arms (13 windows / 1 macOS, cfg
   re-audited this round, none fake-converted);
   implementation detail = exact serde wording for
   shape errors (prefixes "invalid sandbox policy:" /
   "invalid permission profile:" are upstream) and the
   fresh user-config read standing in for the config
   layer stack.
   ococ overlap: none (no app-server command/exec
   policy surface); registered only. *)

module J = Codex_json

let blocked_count = 14
let blocked_windows_count = 13
let blocked_macos_count = 1
let blocked_converted_this_round = 0

let transcribed_modules =
  [
    ("app-server/src/request_processors/command_exec_processor.rs", 0);
    ("app-server/src/request_processors/process_exec_processor.rs", 0);
    ("app-server-protocol/src/protocol/v2/permissions.rs", 0);
    ("protocol/src/shell_environment.rs", 0);
    ("config/src/permissions_toml.rs", 0);
    ("core/src/exec.rs", 0);
  ]

let invalid_request_error_code = -32600
let default_timeout_ms = 10_000
let timeout_exit_code = 124

(* protocol/src/shell_environment.rs: model-reachable
   child processes must not inherit these, matched
   case-insensitively, retained out after env overrides
   merge (an explicit override cannot reintroduce one). *)
let non_inheritable_env_vars =
  [
    "CODEX_EXEC_SERVER_NOISE_AUTH_TOKEN";
    "NODE_REPL_AUTH_TOKEN";
    "CODEX_GUARDIAN_DECISIONS_API_KEY";
    "OPENAI_FEDERATION_RULE_ID";
    "OPENAI_IDENTITY_TOKEN_FILE";
    "OPENAI_IDENTITY_TOKEN_SOURCE";
    "OPENAI_SPIFFE_AUDIENCE";
    "OPENAI_SPIFFE_ID";
    "OPENAI_WORKLOAD_IDENTITY_CONTEXT";
  ]

let is_non_inheritable_env_var name =
  List.exists
    (fun restricted ->
      String.lowercase_ascii restricted
      = String.lowercase_ascii name)
    non_inheritable_env_vars

let scrub_env_pairs pairs =
  List.filter
    (fun (name, _) -> not (is_non_inheritable_env_var name))
    pairs

(* core/src/exec_env.rs inject_apply_patch_env: stale
   values (any case) are replaced with "1" on the
   command/exec arm. *)
let apply_patch_env_var = "CODEX_APPLY_PATCH_PRESERVE_LINE_ENDINGS"

let inject_apply_patch_env pairs =
  (apply_patch_env_var, "1")
  :: List.filter
       (fun (name, _) ->
         String.lowercase_ascii name
         <> String.lowercase_ascii apply_patch_env_var)
       pairs

(* ExecExpiration arms: disableTimeout = cancellation
   (no deadline), explicit timeoutMs = that deadline,
   absent = DefaultTimeout 10_000.  process/spawn
   double-optional: explicit null = cancellation. *)
let command_timeout_ms ~disable_timeout ~timeout_ms =
  if disable_timeout then None
  else
    match timeout_ms with
    | Some ms -> Some ms
    | None -> Some default_timeout_ms

let process_timeout_ms = function
  | None -> Some default_timeout_ms
  | Some None -> None
  | Some (Some ms) -> Some ms

(* ---- sandboxPolicy admission ---- *)

let policy_error detail = Error ("invalid sandbox policy: " ^ detail)

let bool_field fields name =
  match List.assoc_opt name fields with
  | None | Some J.Null -> Ok false
  | Some (J.Bool value) -> Ok value
  | Some _ -> policy_error (name ^ " must be a boolean")

let writable_roots fields =
  match List.assoc_opt "writableRoots" fields with
  | None | Some J.Null -> Ok []
  | Some (J.Array roots) ->
      let rec go acc = function
        | [] -> Ok (List.rev acc)
        | J.String root :: rest ->
            if String.length root > 0 && root.[0] = '/' then
              go (root :: acc) rest
            else
              (* try_to_core wording, processor prefix *)
              policy_error
                ("writable root is not absolute: " ^ root)
        | _ :: _ ->
            policy_error "writableRoots must be an array of strings"
      in
      go [] roots
  | Some _ -> policy_error "writableRoots must be an array of strings"

let legacy_access_field fields name =
  match List.assoc_opt name fields with
  | None | Some J.Null | Some (J.Object _) -> Ok ()
  | Some _ -> policy_error (name ^ " must be an object")

(* SandboxPolicy tagged union (type, camelCase):
   dangerFullAccess | readOnly{networkAccess,access?} |
   externalSandbox{networkAccess: restricted|enabled} |
   workspaceWrite{writableRoots,networkAccess,
   excludeTmpdirEnvVar,excludeSlashTmp,readOnlyAccess?}.
   Unknown type / wrong-typed field / relative writable
   root reject before anything executes; previously any
   object shape executed unsandboxed. *)
let validate_sandbox_policy = function
  | None -> Ok ()
  | Some (J.Object fields) -> (
      match List.assoc_opt "type" fields with
      | Some (J.String "dangerFullAccess") -> Ok ()
      | Some (J.String "readOnly") -> (
          match
            ( bool_field fields "networkAccess",
              legacy_access_field fields "access" )
          with
          | Ok _, Ok () -> Ok ()
          | Error _ as err, _ | _, (Error _ as err) -> err)
      | Some (J.String "externalSandbox") -> (
          match List.assoc_opt "networkAccess" fields with
          | None | Some J.Null
          | Some (J.String ("restricted" | "enabled")) ->
              Ok ()
          | Some _ ->
              policy_error
                "networkAccess must be \"restricted\" or \"enabled\"")
      | Some (J.String "workspaceWrite") -> (
          match
            ( writable_roots fields,
              bool_field fields "networkAccess",
              bool_field fields "excludeTmpdirEnvVar",
              bool_field fields "excludeSlashTmp",
              legacy_access_field fields "readOnlyAccess" )
          with
          | Ok _, Ok _, Ok _, Ok _, Ok () -> Ok ()
          | Error _ as err, _, _, _, _
          | _, (Error _ as err), _, _, _
          | _, _, (Error _ as err), _, _
          | _, _, _, (Error _ as err), _
          | _, _, _, _, (Error _ as err) ->
              err)
      | Some (J.String other) ->
          policy_error ("unknown sandbox policy type: " ^ other)
      | Some _ -> policy_error "type must be a string"
      | None -> policy_error "missing field `type`")
  | Some _ -> policy_error "sandboxPolicy must be an object"

let sandbox_policy_of_params params =
  match J.find "sandboxPolicy" params with
  | None | Some J.Null -> None
  | Some policy -> Some policy

(* ---- permissionProfile admission ---- *)

let built_in_permission_profiles =
  [ ":read-only"; ":workspace"; ":danger-full-access" ]

let profile_error detail =
  Error ("invalid permission profile: " ^ detail)

(* Config-defined profiles are the [permissions.<name>]
   entries of the user config; a profile may extend a
   built-in or another defined profile.  Undefined
   profile, undefined parent and extends cycles reject
   (permissions_toml resolve_profile); previously any
   string executed unsandboxed. *)
let validate_permission_profile ~config_profiles profile =
  let rec resolve seen name =
    if List.mem name built_in_permission_profiles then Ok ()
    else if List.mem name seen then
      profile_error
        (Printf.sprintf
           "permissions profile `%s` extends itself" name)
    else
      match List.assoc_opt name config_profiles with
      | None ->
          if seen = [] then
            profile_error
              (Printf.sprintf "unknown permission profile `%s`"
                 name)
          else
            profile_error
              (Printf.sprintf
                 "permissions profile `%s` extends undefined \
                  profile `%s`"
                 (List.hd seen) name)
      | Some parent -> (
          match parent with
          | None -> Ok ()
          | Some parent_name -> resolve (name :: seen) parent_name)
  in
  if profile = "" then
    profile_error "permission profile must not be empty"
  else resolve [] profile

(* [permissions] table of a parsed config value as
   (name, extends) pairs; non-table entries are not
   profiles. *)
let config_profiles_of_config config =
  match J.find "permissions" config with
  | Some (J.Object entries) ->
      List.filter_map
        (fun (name, value) ->
          match value with
          | J.Object fields ->
              Some
                ( name,
                  match List.assoc_opt "extends" fields with
                  | Some (J.String parent) -> Some parent
                  | _ -> None )
          | _ -> None)
        entries
  | _ -> []
