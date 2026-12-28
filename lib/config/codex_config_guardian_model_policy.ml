(* Guardian model policy + legacy loader (config/src/guardian.rs
   over protocol GuardianModelPolicy, baseline 52baeae),
   completeness round 6.

   Catalog policies take precedence over the legacy guardianv2
   switch and feature requirements; the legacy scope only shapes
   the default policy for models without a catalog policy, and
   managed reviewer requirements constrain every resolved policy. *)

type review_mode = Disabled | Synchronous | Adaptive | Unknown_mode

type unscored_action = Ignore | Age_score | Invalidate_score

type guardian_model_policy = {
  computer_use : review_mode option;
  shell : review_mode option;
  file_changes : review_mode option;
  mcp : review_mode option;
  network : review_mode option;
  permissions : review_mode option;
  other_tools : review_mode;
  unscored_action : unscored_action;
  initial_cua_call : bool option;
  sandboxed_exec_commands : bool option;
}

let default_policy =
  {
    computer_use = None;
    shell = None;
    file_changes = None;
    mcp = None;
    network = None;
    permissions = None;
    other_tools = Disabled;
    unscored_action = Invalidate_score;
    initial_cua_call = None;
    sandboxed_exec_commands = None;
  }

let review_mode_of_string = function
  | "disabled" -> Disabled
  | "synchronous" -> Synchronous
  | "adaptive" -> Adaptive
  | _ -> Unknown_mode

let review_mode_to_string = function
  | Disabled -> "disabled"
  | Synchronous -> "synchronous"
  | Adaptive -> "adaptive"
  | Unknown_mode -> "unknown"

let unscored_action_of_string = function
  | "ignore" -> Ignore
  | "age_score" -> Age_score
  | _ -> Invalidate_score

(* Catalog JSON decode: omitted scopes are disabled, unknown
   fields/modes retain synchronous-review semantics (Unknown). *)
let policy_of_fields fields =
  let mode key =
    match List.assoc_opt key fields with
    | Some value -> Some (review_mode_of_string value)
    | None -> None
  in
  {
    computer_use = mode "computer_use";
    shell = mode "shell";
    file_changes = mode "file_changes";
    mcp = mode "mcp";
    network = mode "network";
    permissions = mode "permissions";
    other_tools =
      (match List.assoc_opt "other_tools" fields with
      | Some value -> review_mode_of_string value
      | None -> Disabled);
    unscored_action =
      (match List.assoc_opt "unscored_action" fields with
      | Some value -> unscored_action_of_string value
      | None -> Invalidate_score);
    initial_cua_call = None;
    sandboxed_exec_commands = None;
  }

let scoring_enabled policy =
  List.mem (Some Adaptive)
    [
      policy.computer_use;
      policy.shell;
      policy.file_changes;
      policy.mcp;
      policy.network;
      policy.permissions;
    ]

(* disable_scoring: adaptive scopes become synchronous and
   other_tools is forced synchronous; disabled/unknown scopes and
   the unscored action are untouched. *)
let disable_scoring policy =
  let downgrade = function
    | Some Adaptive -> Some Synchronous
    | other -> other
  in
  {
    policy with
    computer_use = downgrade policy.computer_use;
    shell = downgrade policy.shell;
    file_changes = downgrade policy.file_changes;
    mcp = downgrade policy.mcp;
    network = downgrade policy.network;
    permissions = downgrade policy.permissions;
    other_tools = Synchronous;
  }

let allows_initial_cua_call policy =
  match policy.initial_cua_call with
  | Some allowed -> allowed
  | None -> policy.computer_use = Some Adaptive

(* Legacy FeatureToml<GuardianV2ConfigToml>: either a bare bool or
   a config table carrying review_scope + enabled. *)
type legacy_config = {
  enabled : bool option;
  computer_use_only : bool option;
  sandboxed_exec_commands : bool option;
}

type legacy_guardian =
  | Legacy_enabled of bool
  | Legacy_config of legacy_config

let legacy_enabled = function
  | Legacy_enabled enabled -> Some enabled
  | Legacy_config { enabled; _ } -> enabled

type guardian_policy_loader = {
  default : guardian_model_policy;
  scoring_disabled : bool;
}

let loader_new legacy =
  let scope =
    match legacy with
    | Some (Legacy_config config) -> Some config
    | Some (Legacy_enabled _) | None -> None
  in
  let computer_use_only =
    match scope with
    | Some { computer_use_only = Some value; _ } -> value
    | _ -> true
  in
  let other = if computer_use_only then Synchronous else Adaptive in
  let default =
    {
      computer_use = Some Adaptive;
      shell = Some other;
      file_changes = Some other;
      mcp = Some other;
      network = Some other;
      permissions = Some other;
      other_tools = other;
      unscored_action = (if computer_use_only then Ignore else Age_score);
      initial_cua_call = Some computer_use_only;
      sandboxed_exec_commands =
        Some
          ((not computer_use_only)
          &&
          match scope with
          | Some { sandboxed_exec_commands = Some value; _ } -> value
          | _ -> false);
    }
  in
  let enabled =
    match legacy with Some legacy -> legacy_enabled legacy | None -> None
  in
  {
    default;
    scoring_disabled = not (Option.value enabled ~default:false);
  }

(* Managed constraints (ConfigRequirements): a reviewer allowlist
   that excludes user or auto_review disables all scoring for
   every model; a protected model keeps only its initial CUA
   allowance.  [reviewer_can_set] answers the allowlist check,
   [auto_review_required] the protected-model check. *)
let constrain_policy ~reviewer_can_set ~auto_review_required policy =
  if
    (not (reviewer_can_set "user"))
    || not (reviewer_can_set "auto_review")
  then disable_scoring policy
  else if auto_review_required then
    let computer_use = policy.computer_use in
    let initial = allows_initial_cua_call policy in
    let policy = disable_scoring policy in
    if initial then { policy with computer_use } else policy
  else policy

(* resolve: catalog wins outright (legacy gate bypassed); without
   a catalog policy a model that does not require node-repl review
   loses the initial CUA call, and a disabled legacy switch
   disables scoring.  Managed constraints apply last either way. *)
let resolve loader ~catalog ~model_present ~node_repl_auto_review_required
    ~reviewer_can_set ~auto_review_required =
  let policy = Option.value catalog ~default:loader.default in
  let policy =
    if
      catalog = None && allows_initial_cua_call policy && model_present
      && not node_repl_auto_review_required
    then
      {
        policy with
        computer_use = Some Synchronous;
        initial_cua_call = Some false;
        unscored_action = Invalidate_score;
      }
    else policy
  in
  let policy =
    if loader.scoring_disabled && catalog = None then disable_scoring policy
    else policy
  in
  constrain_policy ~reviewer_can_set ~auto_review_required policy

(* auto_review_required_for_model slug handling: a single
   namespace/ prefix of [A-Za-z0-9_-] is stripped before the
   protected-set lookup; any other slash shape never matches. *)
let auto_review_required_for_model ~protected_models model =
  let is_namespace_char c =
    (c >= 'a' && c <= 'z')
    || (c >= 'A' && c <= 'Z')
    || (c >= '0' && c <= '9')
    || c = '_' || c = '-'
  in
  match String.index_opt model '/' with
  | None -> List.mem model protected_models
  | Some i ->
      let namespace = String.sub model 0 i in
      let suffix =
        String.sub model (i + 1) (String.length model - i - 1)
      in
      if
        namespace = "" || String.contains suffix '/'
        || not (String.for_all is_namespace_char namespace)
      then false
      else List.mem suffix protected_models

(* ---------- catalog JSON exactness (round 57) ----------

   GuardianModelPolicy serde (protocol openai_models/guardian.rs):
   unknown fields ignored (future scopes), unknown mode strings
   deserialize as Unknown / InvalidateScore (#[serde(other)]),
   omitted Option scopes are None, other_tools/unscored_action
   default, duplicate known fields are serde errors, and the
   first present-field error in document order wins.  Serialize
   skips None options and always emits other_tools +
   unscored_action, in declaration order. *)

module Json = Codex_config_json_value_conversion

let unscored_action_to_string = function
  | Ignore -> "ignore"
  | Age_score -> "age_score"
  | Invalidate_score -> "invalidate_score"

let json_unexpected = function
  | Json.Json_null -> "unit value"
  | Json.Json_bool b -> Printf.sprintf "boolean `%b`" b
  | Json.Json_number spelling -> (
      match Json.json_number_as_i64 spelling with
      | Some i -> Printf.sprintf "integer `%Ld`" i
      | None -> Printf.sprintf "floating point `%s`" spelling)
  | Json.Json_string s -> Printf.sprintf "string %S" s
  | Json.Json_array _ -> "sequence"
  | Json.Json_object _ -> "map"

let decode_policy_json raw =
  match raw with
  | Json.Json_object entries ->
      let policy = ref default_policy in
      let seen = ref [] in
      let set_mode key value assign =
        match value with
        | Json.Json_null -> assign None; Ok ()
        | Json.Json_string s -> assign (Some (review_mode_of_string s)); Ok ()
        | v ->
            Error
              (Printf.sprintf
                 "invalid type: %s, expected enum GuardianReviewMode"
                 (json_unexpected v))
        |> fun r -> ignore key; r
      in
      let set_bool value assign =
        match value with
        | Json.Json_null -> assign None; Ok ()
        | Json.Json_bool b -> assign (Some b); Ok ()
        | v ->
            Error
              (Printf.sprintf "invalid type: %s, expected a boolean"
                 (json_unexpected v))
      in
      let rec loop = function
        | [] -> Ok !policy
        | (key, value) :: rest ->
            let known =
              List.mem key
                [ "computer_use"; "shell"; "file_changes"; "mcp"; "network";
                  "permissions"; "other_tools"; "unscored_action";
                  "initial_cua_call"; "sandboxed_exec_commands" ]
            in
            if not known then loop rest
            else if List.mem key !seen then
              Error (Printf.sprintf "duplicate field `%s`" key)
            else (
              seen := key :: !seen;
              let result =
                match key with
                | "computer_use" ->
                    set_mode key value (fun m ->
                        policy := { !policy with computer_use = m })
                | "shell" ->
                    set_mode key value (fun m ->
                        policy := { !policy with shell = m })
                | "file_changes" ->
                    set_mode key value (fun m ->
                        policy := { !policy with file_changes = m })
                | "mcp" ->
                    set_mode key value (fun m ->
                        policy := { !policy with mcp = m })
                | "network" ->
                    set_mode key value (fun m ->
                        policy := { !policy with network = m })
                | "permissions" ->
                    set_mode key value (fun m ->
                        policy := { !policy with permissions = m })
                | "other_tools" -> (
                    match value with
                    | Json.Json_string s ->
                        policy :=
                          { !policy with
                            other_tools = review_mode_of_string s };
                        Ok ()
                    | v ->
                        Error
                          (Printf.sprintf
                             "invalid type: %s, expected enum \
                              GuardianReviewMode"
                             (json_unexpected v)))
                | "unscored_action" -> (
                    match value with
                    | Json.Json_string s ->
                        policy :=
                          { !policy with
                            unscored_action = unscored_action_of_string s };
                        Ok ()
                    | v ->
                        Error
                          (Printf.sprintf
                             "invalid type: %s, expected enum \
                              GuardianUnscoredAction"
                             (json_unexpected v)))
                | "initial_cua_call" ->
                    set_bool value (fun b ->
                        policy := { !policy with initial_cua_call = b })
                | _ ->
                    set_bool value (fun b ->
                        policy :=
                          { !policy with sandboxed_exec_commands = b })
              in
              match result with Ok () -> loop rest | Error _ as e -> e)
      in
      loop entries
  | v ->
      Error
        (Printf.sprintf "invalid type: %s, expected struct GuardianModelPolicy"
           (json_unexpected v))

let encode_policy_json policy =
  let mode key = function
    | Some m -> [ (key, Json.Json_string (review_mode_to_string m)) ]
    | None -> []
  in
  let boolean key = function
    | Some b -> [ (key, Json.Json_bool b) ]
    | None -> []
  in
  Json.Json_object
    (mode "computer_use" policy.computer_use
    @ mode "shell" policy.shell
    @ mode "file_changes" policy.file_changes
    @ mode "mcp" policy.mcp
    @ mode "network" policy.network
    @ mode "permissions" policy.permissions
    @ [ ("other_tools", Json.Json_string (review_mode_to_string policy.other_tools));
        ( "unscored_action",
          Json.Json_string (unscored_action_to_string policy.unscored_action) ) ]
    @ boolean "initial_cua_call" policy.initial_cua_call
    @ boolean "sandboxed_exec_commands" policy.sandboxed_exec_commands)

let debug_review_mode = function
  | Disabled -> "Disabled"
  | Synchronous -> "Synchronous"
  | Adaptive -> "Adaptive"
  | Unknown_mode -> "Unknown"

let debug_unscored_action = function
  | Ignore -> "Ignore"
  | Age_score -> "AgeScore"
  | Invalidate_score -> "InvalidateScore"

let debug_policy policy =
  let mode = function
    | Some m -> Printf.sprintf "Some(%s)" (debug_review_mode m)
    | None -> "None"
  in
  let boolean = function
    | Some b -> Printf.sprintf "Some(%b)" b
    | None -> "None"
  in
  Printf.sprintf
    "GuardianModelPolicy { computer_use: %s, shell: %s, file_changes: %s, \
     mcp: %s, network: %s, permissions: %s, other_tools: %s, \
     unscored_action: %s, initial_cua_call: %s, sandboxed_exec_commands: %s }"
    (mode policy.computer_use) (mode policy.shell)
    (mode policy.file_changes) (mode policy.mcp) (mode policy.network)
    (mode policy.permissions)
    (debug_review_mode policy.other_tools)
    (debug_unscored_action policy.unscored_action)
    (boolean policy.initial_cua_call)
    (boolean policy.sandboxed_exec_commands)

(* ---------- GuardianScope classification ---------- *)

type guardian_scope =
  | Computer_use
  | Shell
  | File_changes
  | Mcp
  | Network
  | Permissions
  | Native_tool

let review_mode policy = function
  | Computer_use -> Option.value policy.computer_use ~default:Disabled
  | Shell -> Option.value policy.shell ~default:Disabled
  | File_changes -> Option.value policy.file_changes ~default:Disabled
  | Mcp -> Option.value policy.mcp ~default:Disabled
  | Network -> Option.value policy.network ~default:Disabled
  | Permissions -> Option.value policy.permissions ~default:Disabled
  | Native_tool -> Synchronous

let is_node_repl_backed_server server =
  server = "node_repl" || server = "cua_repl"

let is_node_repl_backed_connector server connector_id =
  is_node_repl_backed_server server
  || (server = "codex_apps" && connector_id = Some "connector_openai_browser")

let strip_prefix prefix s =
  let n = String.length prefix in
  if String.length s >= n && String.sub s 0 n = prefix then
    Some (String.sub s n (String.length s - n))
  else None

let strip_suffix suffix s =
  let n = String.length suffix and m = String.length s in
  if m >= n && String.sub s (m - n) n = suffix then
    Some (String.sub s 0 (m - n))
  else None

(* is_node_repl_backed_tool (protocol mcp.rs): an explicit
   namespace takes precedence over the tool name. *)
let is_node_repl_backed_tool name namespace =
  match namespace with
  | Some namespace ->
      let namespace =
        Option.value (strip_prefix "mcp__" namespace) ~default:namespace
      in
      let namespace =
        Option.value (strip_suffix "__" namespace) ~default:namespace
      in
      is_node_repl_backed_server namespace
  | None ->
      let name = Option.value (strip_prefix "mcp__" name) ~default:name in
      (match String.index_opt name '_' with
      | _ -> (
          (* split_once("__") *)
          let rec find i =
            if i + 1 >= String.length name then None
            else if name.[i] = '_' && name.[i + 1] = '_' then Some i
            else find (i + 1)
          in
          match find 0 with
          | Some i -> is_node_repl_backed_server (String.sub name 0 i)
          | None -> false))

let scope_for_mcp_server server =
  if is_node_repl_backed_server server then Computer_use else Mcp

let scope_for_mcp_connector server connector_id =
  if is_node_repl_backed_connector server connector_id then Computer_use
  else Mcp

let is_default_namespace = function
  | None | Some "" | Some "functions" -> true
  | Some _ -> false

let scope_for_multi_agent_tool ~namespace ~name =
  if
    (is_default_namespace namespace || namespace = Some "collaboration")
    && List.mem name
         [ "spawn_agent"; "send_message"; "followup_task"; "interrupt_agent";
           "stop_agent" ]
  then Some Native_tool
  else None

let scope_for_tool ~namespace ~name =
  if is_node_repl_backed_tool name namespace then Some Computer_use
  else if
    (match namespace with
    | Some ns -> strip_prefix "mcp__" ns <> None
    | None -> false)
    || strip_prefix "mcp__" name <> None
  then Some Mcp
  else if
    name = "request_permissions"
    && (is_default_namespace namespace || namespace = Some "permissions")
  then Some Permissions
  else if not (is_default_namespace namespace) then None
  else
    match name with
    | "shell" | "shell_command" | "exec_command" | "write_stdin" | "execve" ->
        Some Shell
    | "apply_patch" -> Some File_changes
    | _ -> None

(* ModelInfo arms: absent policy keeps the legacy bit; a present
   policy's computer_use mode decides (omitted = Disabled). *)
let guardian_review_mode guardian scope =
  Option.map (fun policy -> review_mode policy scope) guardian

let computer_use_review_required ~guardian ~node_repl_auto_review_required =
  match guardian_review_mode guardian Computer_use with
  | Some mode -> mode <> Disabled
  | None -> node_repl_auto_review_required
