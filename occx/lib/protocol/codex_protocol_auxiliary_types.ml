(* Remaining protocol-crate surface (round 2 breadth).
   Upstream: codex-rs/protocol/src/{account,agent_error,agent_path,auth,
   budget_units,capabilities,codex_error_info,context_window_id,
   dynamic_tools,environment,error,exec_output,guardian_transcript,
   hooks,items,legacy_events,mcp,mcp_approval_meta,mcp_policy,
   memory_citation,memory_version,network_policy,num_format,
   parse_command,permission_profile_intersection,
   permission_profile_snapshot,permissions,plan_tool,realtime,
   request_country,request_permissions,request_user_input,
   response_item_id,response_usage,review_format,sandbox,
   sanitized_git_url,security_risk,shell_environment,tool_name,
   turn_input}.rs + items/display.rs, models/{configuration_update,
   executed_tool_calls,item_metadata,mcp_content}.rs,
   openai_models/{access_programs,catalog_selection,guardian,
   guardian_v2,incremental_tools,memento_v2,plugins,reasoning_effort}.rs,
   permissions/{deny_read_validator,enforcement,local_aliases,
   path_access,protected_targets,target,windows_glob}.rs.
   Core types already in codex_{ids,config_types,models,approvals,
   protocol_types,openai_models}.ml (round 1).
   Reuse: none from ococ - these carry codex semantics only; pure
   helpers (num_format, sanitized url) re-transcribed verbatim logic.
   Depth: permissions.rs path-policy engine + intersection at the
   end of this file; items display + error taxonomy wording there. *)

module J = Codex_json
module P = Codex_event_payloads
module Items = Codex_items
module Proto = Codex_protocol_types

(* auth.rs AuthMode (lowercase + renames verbatim) *)
type auth_mode =
  | Auth_api_key | Auth_chatgpt | Auth_chatgpt_auth_tokens | Auth_headers
  | Auth_agent_identity | Auth_personal_access_token | Auth_bedrock_api_key
  | Auth_bedrock_access_keys

let auth_mode_to_string = function
  | Auth_api_key -> "apikey"
  | Auth_chatgpt -> "chatgpt"
  | Auth_chatgpt_auth_tokens -> "chatgptAuthTokens"
  | Auth_headers -> "headers"
  | Auth_agent_identity -> "agentIdentity"
  | Auth_personal_access_token -> "personalAccessToken"
  | Auth_bedrock_api_key -> "bedrockApiKey"
  | Auth_bedrock_access_keys -> "bedrockAccessKeys"

let auth_mode_of_string = function
  | "apikey" -> Ok Auth_api_key
  | "chatgpt" -> Ok Auth_chatgpt
  | "chatgptAuthTokens" -> Ok Auth_chatgpt_auth_tokens
  | "headers" -> Ok Auth_headers
  | "agentIdentity" -> Ok Auth_agent_identity
  | "personalAccessToken" -> Ok Auth_personal_access_token
  | "bedrockApiKey" -> Ok Auth_bedrock_api_key
  | "bedrockAccessKeys" -> Ok Auth_bedrock_access_keys
  | s -> Error ("unknown auth_mode: " ^ s)

(* strum Display (auth.rs): no serialize_all, so ApiKey/Chatgpt
   render as variant names; the rest carry explicit strum
   serialize spellings equal to their serde renames.  This is
   NOT the serde wire form above (apikey/chatgpt). *)
let auth_mode_display = function
  | Auth_api_key -> "ApiKey"
  | Auth_chatgpt -> "Chatgpt"
  | Auth_chatgpt_auth_tokens -> "chatgptAuthTokens"
  | Auth_headers -> "headers"
  | Auth_agent_identity -> "agentIdentity"
  | Auth_personal_access_token -> "personalAccessToken"
  | Auth_bedrock_api_key -> "bedrockApiKey"
  | Auth_bedrock_access_keys -> "bedrockAccessKeys"

(* account.rs/auth.rs PlanType: raw string + known spellings *)
let known_plan_types =
  [ "free"; "go"; "plus"; "pro"; "prolite"; "team"; "self_serve_business_prolite";
    "self_serve_business_usage_based"; "business"; "enterprise";
    "enterprise_cbp_automation"; "enterprise_cbp_usage_based"; "edu";
    "edu_plus"; "edu_pro"; "hc_consumption"; "sci_plus"; "unknown" ]

let plan_type_is_known s = List.mem s known_plan_types

(* plan_tool.rs: canonical in Codex_event_payloads (round 3) *)
type step_status = P.step_status =
  | Step_pending
  | Step_in_progress
  | Step_completed

let step_status_to_string = P.step_status_to_string
let step_status_of_string = P.step_status_of_string

type plan_item_arg = P.plan_item_arg = {
  pia_step : string;
  pia_status : step_status;
}

type update_plan_args = P.update_plan_args = {
  upa_explanation : string option;
  upa_plan : plan_item_arg list;
}

(* sandbox.rs: canonical in Codex_items (round 3) *)
type sandbox_type = Items.sandbox_type =
  | Sandbox_none
  | Sandbox_macos_seatbelt
  | Sandbox_linux_seccomp
  | Sandbox_windows_restricted_token
  | Sandbox_windows_mxc

let sandbox_type_metric_tag = Items.sandbox_type_metric_tag

(* security_risk.rs / memory_version.rs / guardian_transcript.rs *)
type security_risk_score = { score : float option; raw : J.t }
type memory_version = Memory_v1 | Memory_v2

let memory_version_default = Memory_v1
let memory_version_dir = function Memory_v1 -> "memories" | Memory_v2 -> "memories_v2"

(* memory_version.rs: serde rename_all lowercase, closed enum *)
let memory_version_to_string = function Memory_v1 -> "v1" | Memory_v2 -> "v2"

let memory_version_of_string = function
  | "v1" -> Ok Memory_v1
  | "v2" -> Ok Memory_v2
  | s -> Error (Printf.sprintf "unknown variant `%s`, expected `v1` or `v2`" s)

(* guardian_transcript.rs TranscriptFormat: serde snake_case,
   Line is the default; plain/structured are the legacy occx
   constructor names for Line/Json *)
type transcript_format = Transcript_plain | Transcript_structured

let transcript_format_default = Transcript_plain

let transcript_format_to_string = function
  | Transcript_plain -> "line"
  | Transcript_structured -> "json"

let transcript_format_of_string = function
  | "line" -> Ok Transcript_plain
  | "json" -> Ok Transcript_structured
  | s ->
      Error (Printf.sprintf "unknown variant `%s`, expected `line` or `json`" s)

(* num_format.rs format_with_separators (en-US grouping).
   Int64.min_int has no positive counterpart, so strip the
   sign from the rendered digits instead of taking abs. *)
let format_with_separators n =
  let rendered = Int64.to_string n in
  let s =
    if n < 0L then String.sub rendered 1 (String.length rendered - 1)
    else rendered
  in
  let len = String.length s in
  let buf = Buffer.create (len + (len / 3)) in
  if n < 0L then Buffer.add_char buf '-';
  String.iteri
    (fun i c ->
      if i > 0 && (len - i) mod 3 = 0 then Buffer.add_char buf ',';
      Buffer.add_char buf c)
    s;
  Buffer.contents buf

(* tool_name.rs *)
let default_function_namespace = "functions"
type tool_name = { namespace : string; name : string }

(* Display for ToolName (tool_name.rs): a default (or empty,
   modelling None) namespace renders the bare name; any other
   namespace is concatenated directly -- it carries its own
   separator, no dot is inserted. *)
(* is_default_namespace: None (modelled as ""), Some "" and
   Some "functions" are all the default namespace. *)
let tool_name_is_default_namespace t =
  t.namespace = "" || t.namespace = default_function_namespace

(* with_default_namespace: fills in "functions" only when the
   namespace is absent or empty; an explicit namespace --
   including "functions" itself -- is kept as is. *)
let tool_name_with_default_namespace t =
  if t.namespace = "" then { t with namespace = default_function_namespace }
  else t

let tool_name_qualified t =
  if tool_name_is_default_namespace t then t.name
  else t.namespace ^ t.name

(* Ord for ToolName (tool_name.rs): plain names key as
   (name, None), namespaced as (namespace, Some name); the
   empty namespace models None here. *)
let tool_name_compare a b =
  let key t =
    if t.namespace = "" then (t.name, None) else (t.namespace, Some t.name)
  in
  compare (key a) (key b)

(* Strict serde form (unit-test round 10): ToolName is a plain
   derive struct -- name is a required String, namespace is
   Option<String> (missing/null = None, modelled as ""),
   duplicated known fields error, unknown fields ignored.
   Both fields serialize always (no skip_serializing_if). *)
let tool_name_to_json t =
  J.obj
    [
      ("name", J.some (J.String t.name));
      ( "namespace",
        J.some (if t.namespace = "" then J.Null else J.String t.namespace) );
    ]

let tool_name_of_json_result j =
  match j with
  | J.Object fields ->
      let occurrences name =
        List.filter_map
          (fun (k, v) -> if k = name then Some v else None)
          fields
      in
      (match (occurrences "name", occurrences "namespace") with
       | _ :: _ :: _, _ -> Error "ToolName: duplicate field `name`"
       | _, _ :: _ :: _ -> Error "ToolName: duplicate field `namespace`"
       | [], _ -> Error "ToolName: missing field `name`"
       | [ J.String name ], [] -> Ok { namespace = ""; name }
       | [ J.String name ], [ J.Null ] -> Ok { namespace = ""; name }
       | [ J.String name ], [ J.String namespace ] -> Ok { namespace; name }
       | [ J.String _ ], [ _ ] ->
           Error "ToolName.namespace: expected string or null"
       | [ _ ], _ -> Error "ToolName.name: expected string")
  | _ -> Error "ToolName: expected object"

(* agent_path.rs: AgentPath, serde try_from/into String.
   /root[/segment...] or exactly /morpheus; segments are
   lowercase letters, digits, underscores; `root`, `.`, `..`
   reserved as names. Error wording verbatim. *)
type agent_path = string

let agent_path_root = "/root"
let agent_path_morpheus = "/morpheus"
let agent_path_root_segment = "root"

let validate_agent_name agent_name =
  if agent_name = "" then Error "agent_name must not be empty"
  else if agent_name = agent_path_root_segment then
    Error "agent_name `root` is reserved"
  else if agent_name = "." || agent_name = ".." then
    Error (Printf.sprintf "agent_name `%s` is reserved" agent_name)
  else if String.contains agent_name '/' then
    Error "agent_name must not contain `/`"
  else if
    not
      (String.for_all
         (fun ch ->
           (ch >= 'a' && ch <= 'z')
           || (ch >= '0' && ch <= '9')
           || ch = '_')
         agent_name)
  then
    Error
      "agent_name must use only lowercase letters, digits, and \
       underscores"
  else Ok ()

let validate_absolute_agent_path path =
  if path = agent_path_morpheus then Ok ()
  else if String.length path = 0 || path.[0] <> '/' then
    Error "absolute agent paths must start with `/root` or be `/morpheus`"
  else
    let stripped = String.sub path 1 (String.length path - 1) in
    match String.split_on_char '/' stripped with
    | [] -> Error "absolute agent path must not be empty"
    | root :: segments ->
        if root <> agent_path_root_segment then
          Error
            "absolute agent paths must start with `/root` or be \
             `/morpheus`"
        else if
          String.length stripped > 0
          && stripped.[String.length stripped - 1] = '/'
        then Error "absolute agent path must not end with `/`"
        else
          let rec check = function
            | [] -> Ok ()
            | segment :: rest -> (
                match validate_agent_name segment with
                | Ok () -> check rest
                | Error _ as error -> error)
          in
          check segments

let agent_path_from_string path =
  match validate_absolute_agent_path path with
  | Ok () -> Ok path
  | Error _ as error -> error

let agent_path_is_valid p =
  match agent_path_from_string p with Ok _ -> true | Error _ -> false

let agent_path_is_root p = p = agent_path_root

let agent_path_name p =
  if agent_path_is_root p then agent_path_root_segment
  else
    match String.rindex_opt p '/' with
    | Some i when i + 1 < String.length p ->
        String.sub p (i + 1) (String.length p - i - 1)
    | _ -> agent_path_root_segment

let agent_path_join p agent_name =
  match validate_agent_name agent_name with
  | Error _ as error -> error
  | Ok () -> agent_path_from_string (p ^ "/" ^ agent_name)

let validate_relative_agent_reference reference =
  if
    String.length reference > 0
    && reference.[String.length reference - 1] = '/'
  then Error "relative agent path must not end with `/`"
  else
    let rec check = function
      | [] -> Ok ()
      | segment :: rest -> (
          match validate_agent_name segment with
          | Ok () -> check rest
          | Error _ as error -> error)
    in
    check (String.split_on_char '/' reference)

let agent_path_resolve p reference =
  if reference = "" then Error "agent path must not be empty"
  else if reference = agent_path_root then Ok agent_path_root
  else if reference.[0] = '/' then agent_path_from_string reference
  else
    match validate_relative_agent_reference reference with
    | Error _ as error -> error
    | Ok () -> agent_path_from_string (p ^ "/" ^ reference)

let agent_path_parent p =
  match String.rindex_opt p '/' with
  | Some 0 -> None
  | Some i -> Some (String.sub p 0 i)
  | None -> None

(* budget_units.rs BudgetUnitsSum: compensated f64 accumulation of
   nonnegative charges (round 4; was int64 placeholder). checked_add
   verbatim: invalid/overflow inputs leave the sum intact (None). *)
type budget_units_sum = { total : float; remainder : float }

let budget_units_sum_default = { total = 0.0; remainder = 0.0 }

let budget_units_checked_add sum units =
  if Float.is_nan units || Float.is_infinite units || units < 0.0 then None
  else if units = 0.0 then Some sum
  else begin
    let scale = if Float.is_finite (sum.total +. units) then 1.0 else 0.5 in
    let previous = sum.total *. scale in
    let units = units *. scale in
    let total_sum = previous +. units in
    let lost =
      if previous >= units then previous -. total_sum +. units
      else units -. total_sum +. previous
    in
    let remainder = (sum.remainder *. scale) +. lost in
    let next = Float.max (total_sum +. remainder) previous in
    let total = next /. scale in
    let remainder = (total_sum -. next +. remainder) /. scale in
    if Float.is_finite total && Float.is_finite remainder then
      Some { total; remainder }
    else None
  end

let budget_units_total sum = sum.total

(* legacy name kept: total-only view of checked_add *)
let budget_units_add a b =
  match budget_units_checked_add a b.total with Some s -> s | None -> a

(* context_window_id.rs / response_item_id.rs / response_usage.rs *)
type context_window_id = string
type response_item_id = string
type response_usage_metadata = { raw : J.t }

(* request_country.rs RequestCountry (round 4 typed; was option) *)
let cloudflare_tor_code = "T1"

type request_country = Proto.request_country =
  | Country_omitted
  | Country_unknown
  | Country_known of string

let request_country_default = Country_omitted
let request_country_unknown = Country_unknown

let invalid_request_country_message =
  "request country must be two ASCII letters or T1"

let request_country_from_iso_code = Proto.request_country_from_iso_code
let request_country_known_country = function
  | Country_known code -> Some code
  | Country_omitted | Country_unknown -> None

let request_country_is_omitted = function Country_omitted -> true | _ -> false

(* Serialize: known_country() as Option<String> *)
let request_country_to_json country =
  match request_country_known_country country with
  | Some code -> J.String code
  | None -> J.Null

let request_country_of_code code =
  match request_country_from_iso_code code with
  | Ok country -> Ok (request_country_known_country country)
  | Error e -> Error e

(* shell_environment.rs constants verbatim *)
let codex_session_id_env_var = "CODEX_SESSION_ID"
let codex_thread_id_env_var = "CODEX_THREAD_ID"
let codex_tool_call_id_env_var = "CODEX_TOOL_CALL_ID"
let codex_exec_server_noise_auth_token_env_var =
  "CODEX_EXEC_SERVER_NOISE_AUTH_TOKEN"

let non_inheritable_env_vars =
  [ codex_exec_server_noise_auth_token_env_var; "NODE_REPL_AUTH_TOKEN";
    "CODEX_GUARDIAN_DECISIONS_API_KEY"; "OPENAI_FEDERATION_RULE_ID";
    "OPENAI_IDENTITY_TOKEN_FILE"; "OPENAI_IDENTITY_TOKEN_SOURCE";
    "OPENAI_SPIFFE_AUDIENCE"; "OPENAI_SPIFFE_ID";
    "OPENAI_WORKLOAD_IDENTITY_CONTEXT" ]

let is_non_inheritable_env_var name =
  List.exists
    (fun v -> String.lowercase_ascii v = String.lowercase_ascii name)
    non_inheritable_env_vars

let scrub_non_inheritable_env_vars env =
  List.filter (fun (k, _) -> not (is_non_inheritable_env_var k)) env

let openai_federation_rule_id_env_var = "OPENAI_FEDERATION_RULE_ID"
let openai_identity_token_file_env_var = "OPENAI_IDENTITY_TOKEN_FILE"
let openai_identity_token_source_env_var = "OPENAI_IDENTITY_TOKEN_SOURCE"
let openai_spiffe_audience_env_var = "OPENAI_SPIFFE_AUDIENCE"
let openai_spiffe_id_env_var = "OPENAI_SPIFFE_ID"
let spiffe_endpoint_socket_env_var = "SPIFFE_ENDPOINT_SOCKET"
let openai_workload_identity_context_env_var =
  "OPENAI_WORKLOAD_IDENTITY_CONTEXT"

(* set_tool_call_id_env_var: Windows removes every
   case-insensitive spelling of the name, POSIX only the exact
   name; a NUL-bearing id is dropped entirely. *)
let set_tool_call_id_env_var_for_platform ~is_windows env tool_call_id =
  let env =
    List.filter
      (fun (k, _) ->
        if is_windows then
          String.lowercase_ascii k
          <> String.lowercase_ascii codex_tool_call_id_env_var
        else k <> codex_tool_call_id_env_var)
      env
  in
  match tool_call_id with
  | Some id when not (String.contains id '\x00') ->
      env @ [ (codex_tool_call_id_env_var, id) ]
  | _ -> env

let set_tool_call_id_env_var env tool_call_id =
  set_tool_call_id_env_var_for_platform ~is_windows:false env tool_call_id

(* EnvironmentVariablePattern = WildMatchPattern<'*','?'>
   (config_types.rs): '*' any run, '?' single char; case-insensitive
   variant folds ASCII case on both sides. *)
type environment_variable_pattern = Proto.environment_variable_pattern = {
  evp_pattern : string;
  evp_case_insensitive : bool;
}

let environment_variable_pattern_new pattern =
  { evp_pattern = pattern; evp_case_insensitive = false }

let environment_variable_pattern_new_case_insensitive pattern =
  { evp_pattern = pattern; evp_case_insensitive = true }

let environment_variable_pattern_matches pattern name =
  let pat, name =
    if pattern.evp_case_insensitive then
      (String.lowercase_ascii pattern.evp_pattern, String.lowercase_ascii name)
    else (pattern.evp_pattern, name)
  in
  let lp = String.length pat and ln = String.length name in
  let memo = Hashtbl.create 64 in
  let rec go i j =
    match Hashtbl.find_opt memo (i, j) with
    | Some v -> v
    | None ->
        let v =
          if i >= lp then j >= ln
          else
            match pat.[i] with
            | '*' -> go (i + 1) j || (j < ln && go i (j + 1))
            | '?' -> j < ln && go (i + 1) (j + 1)
            | c -> j < ln && name.[j] = c && go (i + 1) (j + 1)
        in
        Hashtbl.replace memo (i, j) v;
        v
  in
  go 0 0

(* redact pattern table (shell_environment.rs step 2): default excludes
   applied unless ignore_default_excludes *)
let default_env_exclude_patterns =
  List.map environment_variable_pattern_new_case_insensitive
    [ "*KEY*"; "*SECRET*"; "*TOKEN*" ]

let env_name_is_redacted_by_default name =
  List.exists
    (fun p -> environment_variable_pattern_matches p name)
    default_env_exclude_patterns

(* utils/redacted-string: RedactedString debug = "<redacted>",
   SerdeRedactedString serializes as "[redacted]" *)
type redacted_string = { redacted_value : string }

let redacted_string_of_string s = { redacted_value = s }
let redacted_string_into_inner s = s.redacted_value
let redacted_string_debug _ = "<redacted>"
let redacted_string_to_json s = J.String s.redacted_value

let serde_redacted_placeholder = "[redacted]"
let serde_redacted_string_to_json _ = J.String serde_redacted_placeholder

(* ShellEnvironmentPolicy (config_types.rs) + populate_env steps 1-6
   (shell_environment.rs, POSIX branch) *)
type shell_environment_policy_inherit = Proto.shell_environment_policy_inherit =
  | Inherit_core
  | Inherit_all
  | Inherit_none

let shell_environment_policy_inherit_to_string = function
  | Inherit_core -> "core"
  | Inherit_all -> "all"
  | Inherit_none -> "none"

type shell_environment_policy = Proto.shell_environment_policy = {
  sep_inherit : shell_environment_policy_inherit;
  sep_ignore_default_excludes : bool;
  sep_exclude : environment_variable_pattern list;
  sep_set : (string * string) list;
  sep_include_only : environment_variable_pattern list;
  sep_use_profile : bool;
}

let shell_environment_policy_default =
  {
    sep_inherit = Inherit_all;
    sep_ignore_default_excludes = true;
    sep_exclude = [];
    sep_set = [];
    sep_include_only = [];
    sep_use_profile = false;
  }

let unix_core_env_vars =
  [
    "PATH"; "SHELL"; "TMPDIR"; "TEMP"; "TMP"; "HOME"; "LANG"; "LC_ALL";
    "LC_CTYPE"; "LOGNAME"; "USER";
  ]

let windows_core_env_vars =
  [
    "PATH"; "PATHEXT"; "SHELL"; "COMSPEC"; "SYSTEMROOT"; "WINDIR";
    "SYSTEMDRIVE"; "USERNAME"; "USERDOMAIN"; "USERPROFILE"; "HOMEDRIVE";
    "HOMEPATH"; "PROGRAMFILES"; "PROGRAMFILES(X86)"; "PROGRAMW6432";
    "PROGRAMDATA"; "LOCALAPPDATA"; "APPDATA"; "TEMP"; "TMP"; "TMPDIR";
    "POWERSHELL"; "PWSH";
  ]

(* populate_env steps 1-6; the platform arm selects the core
   allowlist and, on Windows, case-insensitive override removal
   in step 4. The plain entry is the POSIX arm. *)
let populate_env_for_platform ~is_windows vars policy thread_id =
  let core_env_vars =
    if is_windows then windows_core_env_vars else unix_core_env_vars
  in
  let env_map =
    match policy.sep_inherit with
    | Inherit_all -> vars
    | Inherit_none -> []
    | Inherit_core ->
        List.filter
          (fun (k, _) ->
            List.exists
              (fun allowed ->
                String.lowercase_ascii allowed = String.lowercase_ascii k)
              core_env_vars)
          vars
  in
  let matches_any name patterns =
    List.exists (fun p -> environment_variable_pattern_matches p name) patterns
  in
  let env_map =
    if policy.sep_ignore_default_excludes then env_map
    else
      List.filter
        (fun (k, _) -> not (matches_any k default_env_exclude_patterns))
        env_map
  in
  let env_map =
    if policy.sep_exclude = [] then env_map
    else
      List.filter (fun (k, _) -> not (matches_any k policy.sep_exclude)) env_map
  in
  let env_map =
    List.fold_left
      (fun acc (key, value) ->
        List.filter
          (fun (k, _) ->
            if is_windows then
              String.lowercase_ascii k <> String.lowercase_ascii key
            else k <> key)
          acc
        @ [ (key, value) ])
      env_map policy.sep_set
  in
  let env_map =
    if policy.sep_include_only = [] then env_map
    else
      List.filter (fun (k, _) -> matches_any k policy.sep_include_only) env_map
  in
  let env_map =
    match thread_id with
    | Some id ->
        List.filter (fun (k, _) -> k <> codex_thread_id_env_var) env_map
        @ [ (codex_thread_id_env_var, id) ]
    | None -> env_map
  in
  List.filter (fun (name, _) -> not (is_non_inheritable_env_var name)) env_map

let populate_env vars policy thread_id =
  populate_env_for_platform ~is_windows:false vars policy thread_id

(* create_env_from_vars (shell_environment.rs): populate_env,
   plus the Windows PATHEXT workaround -- inserted only when
   no case-variant of the name is already present. *)
let create_env_from_vars_for_platform ~is_windows vars policy thread_id =
  let env_map = populate_env_for_platform ~is_windows vars policy thread_id in
  if
    is_windows
    && not
         (List.exists
            (fun (k, _) -> String.lowercase_ascii k = "pathext")
            env_map)
  then env_map @ [ ("PATHEXT", ".COM;.EXE;.BAT;.CMD") ]
  else env_map

let create_env_from_vars vars policy thread_id =
  create_env_from_vars_for_platform ~is_windows:false vars policy thread_id

(* mcp.rs / mcp_approval_meta.rs constants verbatim *)
let openai_elicitation_extension_id = "openai/elicitation"
let openai_form_extension_id = "openai/form"
let openai_standard_form_input_extension_id = "openai/standard-form-input"
let mcp_app_ui_extension_id = "io.modelcontextprotocol/ui"
let confirmation_policies_meta_key = "openai/confirmation_policies"
let approval_kind_key = "codex_approval_kind"
let approval_kind_mcp_tool_call = "mcp_tool_call"
let conversation_grant_key = "codex_conversation_grant"
let approval_kind_browser_auth = "browser_auth"
let approval_kind_tool_suggestion = "tool_suggestion"
let requires_user_input_key = "codex_requires_user_input"
let request_type_key = "codex_request_type"
let request_type_approval_request = "approval_request"
let strict_auto_review_key = "codex_strict_auto_review"
let sensitive_action_key = "codex_sensitive_action"
let approvals_reviewer_key = "approvals_reviewer"
let persist_key = "persist"
let persist_session = "session"
let persist_always = "always"
let cancellation_reason_key = "codex_approval_cancellation_reason"
let source_key = "source"
let source_connector = "connector"
let connector_id_key = "connector_id"
let connector_name_key = "connector_name"
let connector_description_key = "connector_description"
let tool_name_key = "tool_name"
let tool_annotations_key = "tool_annotations"
let tool_title_key = "tool_title"
let tool_description_key = "tool_description"
let tool_params_key = "tool_params"
let tool_params_display_key = "tool_params_display"

(* mcp_approval_meta.rs McpApprovalCancellationReason:
   serde snake_case, closed enum *)
type mcp_approval_cancellation_reason =
  | Cancellation_user
  | Cancellation_interrupted
  | Cancellation_non_interactive

let mcp_approval_cancellation_reason_to_string = function
  | Cancellation_user -> "user"
  | Cancellation_interrupted -> "interrupted"
  | Cancellation_non_interactive -> "non_interactive"

let mcp_approval_cancellation_reason_of_string = function
  | "user" -> Ok Cancellation_user
  | "interrupted" -> Ok Cancellation_interrupted
  | "non_interactive" -> Ok Cancellation_non_interactive
  | s ->
      Error
        (Printf.sprintf
           "unknown variant `%s`, expected `user`, `interrupted` or \
            `non_interactive`"
           s)

(* mcp.rs Resource + Resource::from_mcp_value: camelCase wire
   (mimeType, alias mime_type), _meta rename, and the lossy
   size decode -- an integer that fits i64 is kept exactly
   (including negatives and values beyond i32), a u64 beyond
   i64 or a non-integer degrades to None instead of failing. *)
type mcp_resource = {
  mr_annotations : J.t option;
  mr_description : string option;
  mr_mime_type : string option;
  mr_name : string;
  mr_size : int64 option;
  mr_title : string option;
  mr_uri : string;
  mr_icons : J.t list option;
  mr_meta : J.t option;
}

let deserialize_lossy_opt_i64 = function
  | J.Number n -> (
      try Some (Int64.of_string n)
      with _ -> None)
  | _ -> None

(* Strict serde form (unit-test round 8): name and uri are
   required strings; duplicate known fields (the mimeType /
   mime_type alias pair counts as one field) error instead
   of first-wins; wrong-typed optionals error; size is the
   lossy i64 decode over a JSON number or null -- a
   non-number size is a deserialize error, an out-of-i64
   number degrades to None.  Unknown fields are ignored. *)
let mcp_resource_from_mcp_value j =
  let fields = match j with J.Object fields -> fields | _ -> [] in
  let occurrences names =
    List.filter (fun (k, _) -> List.mem k names) fields
  in
  let duplicate =
    List.find_opt
      (fun names -> List.length (occurrences names) > 1)
      [
        [ "annotations" ];
        [ "description" ];
        [ "mimeType"; "mime_type" ];
        [ "name" ];
        [ "size" ];
        [ "title" ];
        [ "uri" ];
        [ "icons" ];
        [ "_meta" ];
      ]
  in
  let opt_string_r key =
    match J.find key j with
    | None | Some J.Null -> Ok None
    | Some (J.String v) -> Ok (Some v)
    | Some _ ->
        Error
          (Printf.sprintf "invalid type for `%s`, expected a string" key)
  in
  match duplicate with
  | Some (name :: _) -> Error (Printf.sprintf "duplicate field `%s`" name)
  | _ -> (
      match (J.find "name" j, J.find "uri" j) with
      | None, _ -> Error "missing field `name`"
      | _, None -> Error "missing field `uri`"
      | Some (J.String mr_name), Some (J.String mr_uri) -> (
          let mime =
            match J.find "mimeType" j with
            | Some _ -> opt_string_r "mimeType"
            | None -> opt_string_r "mime_type"
          in
          let size =
            match J.find "size" j with
            | None | Some J.Null -> Ok None
            | Some (J.Number _ as v) ->
                Ok (deserialize_lossy_opt_i64 v)
            | Some _ ->
                Error "invalid type for `size`, expected a number"
          in
          let icons =
            match J.find "icons" j with
            | None | Some J.Null -> Ok None
            | Some (J.Array xs) -> Ok (Some xs)
            | Some _ ->
                Error "invalid type for `icons`, expected an array"
          in
          match
            ( opt_string_r "description",
              mime,
              opt_string_r "title",
              size,
              icons )
          with
          | Ok mr_description, Ok mr_mime_type, Ok mr_title, Ok mr_size,
            Ok mr_icons ->
              let opt_value key =
                match J.find key j with
                | Some J.Null | None -> None
                | Some v -> Some v
              in
              Ok
                { mr_annotations = opt_value "annotations";
                  mr_description;
                  mr_mime_type;
                  mr_name;
                  mr_size;
                  mr_title;
                  mr_uri;
                  mr_icons;
                  mr_meta = opt_value "_meta" }
          | Error e, _, _, _, _ -> Error e
          | _, Error e, _, _, _ -> Error e
          | _, _, Error e, _, _ -> Error e
          | _, _, _, Error e, _ -> Error e
          | _, _, _, _, Error e -> Error e)
      | Some (J.String _), Some _ ->
          Error "invalid type for `uri`, expected a string"
      | Some _, _ ->
          Error "invalid type for `name`, expected a string")

type mcp_server_connection_status =
  | Mcp_connecting | Mcp_connected | Mcp_failed | Mcp_disabled

(* mcp.rs plain_output_text is per-block and returns None for
   JSON/fenced payloads; canonical in Codex_event_payloads (round 3).
   This list form joins the per-block results. *)
let mcp_plain_output_text = P.mcp_plain_output_text

let plain_output_text (content : J.t list) =
  content |> List.filter_map P.mcp_plain_output_text |> String.concat "\n"

(* hooks.rs *)
let hook_timing_target = "codex_hook_timing"

(* hooks.rs MAX_MCP_HOOK_CONTEXT_TOKENS (was 2000 here, a
   divergence from upstream 10_000 and from
   Codex_protocol_types / config) *)
let max_mcp_hook_context_tokens = 10_000

(* memory_citation.rs: canonical in Codex_event_payloads (round 3;
   camelCase wire, note field) *)
type memory_citation_entry = P.memory_citation_entry = {
  mce_path : string;
  mce_line_start : int64;
  mce_line_end : int64;
  mce_note : string;
}

type memory_citation = P.memory_citation = {
  mc_entries : memory_citation_entry list;
  mc_rollout_ids : string list;
}

(* network_policy.rs NetworkPolicyDecisionPayload (serde
   rename_all camelCase; decision/source closed enums from
   network-policy-types, protocol the approvals enum with
   https aliases).  Strict serde form: decision and source
   are required, protocol is #[serde(default)] Option
   (absent or null is None), host/reason/port are required
   Options (present-but-nullable, port a u16), duplicate
   known fields are rejected, unknown fields are ignored
   (no deny_unknown_fields).  Previously this was an
   untyped {decision:string; raw} pair and
   is_ask_from_decider string-compared the raw wire, so a
   forged duplicate/wrong-typed ask+decider provenance was
   honoured. *)
type network_policy_decision = Npd_deny | Npd_ask

let network_policy_decision_to_string = function
  | Npd_deny -> "deny"
  | Npd_ask -> "ask"

let network_policy_decision_of_string = function
  | "deny" -> Ok Npd_deny
  | "ask" -> Ok Npd_ask
  | s ->
      Error (Printf.sprintf "unknown variant `%s`, expected `deny` or `ask`" s)

type network_decision_source =
  | Nds_baseline_policy
  | Nds_mode_guard
  | Nds_proxy_state
  | Nds_decider

let network_decision_source_to_string = function
  | Nds_baseline_policy -> "baseline_policy"
  | Nds_mode_guard -> "mode_guard"
  | Nds_proxy_state -> "proxy_state"
  | Nds_decider -> "decider"

let network_decision_source_of_string = function
  | "baseline_policy" -> Ok Nds_baseline_policy
  | "mode_guard" -> Ok Nds_mode_guard
  | "proxy_state" -> Ok Nds_proxy_state
  | "decider" -> Ok Nds_decider
  | s ->
      Error
        (Printf.sprintf
           "unknown variant `%s`, expected `baseline_policy`, `mode_guard`, \
            `proxy_state` or `decider`"
           s)

type network_policy_decision_payload = {
  npd_decision : network_policy_decision;
  npd_source : network_decision_source;
  npd_protocol : Codex_approvals.network_approval_protocol option;
  npd_host : string option;
  npd_reason : string option;
  npd_port : int option;
}

let network_policy_decision_payload_is_ask_from_decider p =
  p.npd_decision = Npd_ask && p.npd_source = Nds_decider

let network_policy_decision_payload_of_json_result j =
  let ctx = "network_policy_decision_payload" in
  match j with
  | J.Object fields -> (
      let known =
        [ "decision"; "source"; "protocol"; "host"; "reason"; "port" ]
      in
      match
        List.find_opt
          (fun name ->
            List.length (List.filter (fun (k, _) -> k = name) fields) > 1)
          known
      with
      | Some name -> Error (Printf.sprintf "%s: duplicate field `%s`" ctx name)
      | None -> (
          let req_string name =
            match J.find name j with
            | None -> Error (Printf.sprintf "%s: missing field `%s`" ctx name)
            | Some (J.String s) -> Ok s
            | Some _ ->
                Error
                  (Printf.sprintf "%s.%s: expected a string" ctx name)
          in
          let req_opt_string name =
            match J.find name j with
            | None -> Error (Printf.sprintf "%s: missing field `%s`" ctx name)
            | Some J.Null -> Ok None
            | Some (J.String s) -> Ok (Some s)
            | Some _ ->
                Error
                  (Printf.sprintf "%s.%s: expected a string or null" ctx name)
          in
          match (req_string "decision", req_string "source") with
          | Error e, _ | _, Error e -> Error e
          | Ok decision_s, Ok source_s -> (
              match
                ( network_policy_decision_of_string decision_s,
                  network_decision_source_of_string source_s )
              with
              | Error e, _ | _, Error e -> Error (ctx ^ ": " ^ e)
              | Ok npd_decision, Ok npd_source -> (
                  let protocol =
                    match J.find "protocol" j with
                    | None | Some J.Null -> Ok None
                    | Some (J.String s) ->
                        Result.map Option.some
                          (Codex_approvals.network_approval_protocol_of_string
                             s)
                    | Some _ ->
                        Error (ctx ^ ".protocol: expected a string or null")
                  in
                  let port =
                    match J.find "port" j with
                    | None -> Error (ctx ^ ": missing field `port`")
                    | Some J.Null -> Ok None
                    | Some (J.Number n) -> (
                        match Int64.of_string_opt n with
                        | Some v when v >= 0L && v <= 65535L ->
                            Ok (Some (Int64.to_int v))
                        | _ ->
                            Error
                              (Printf.sprintf
                                 "%s.port: invalid value %s, expected u16" ctx
                                 n))
                    | Some _ -> Error (ctx ^ ".port: expected u16 or null")
                  in
                  match
                    ( protocol,
                      req_opt_string "host",
                      req_opt_string "reason",
                      port )
                  with
                  | Error e, _, _, _
                  | _, Error e, _, _
                  | _, _, Error e, _
                  | _, _, _, Error e ->
                      Error e
                  | Ok npd_protocol, Ok npd_host, Ok npd_reason, Ok npd_port ->
                      Ok
                        {
                          npd_decision;
                          npd_source;
                          npd_protocol;
                          npd_host;
                          npd_reason;
                          npd_port;
                        }))))
  | _ -> Error (ctx ^ ": expected object")

let network_policy_decision_payload_to_json p =
  J.Object
    [
      ("decision", J.String (network_policy_decision_to_string p.npd_decision));
      ("source", J.String (network_decision_source_to_string p.npd_source));
      ( "protocol",
        match p.npd_protocol with
        | None -> J.Null
        | Some proto ->
            J.String
              (Codex_approvals.network_approval_protocol_to_string proto) );
      ("host", match p.npd_host with None -> J.Null | Some s -> J.String s);
      ( "reason",
        match p.npd_reason with None -> J.Null | Some s -> J.String s );
      ( "port",
        match p.npd_port with
        | None -> J.Null
        | Some n -> J.Number (string_of_int n) );
    ]

(* parse_command.rs: typed form in Codex_approvals.parsed_command *)
type parsed_command = Codex_approvals.parsed_command

(* capabilities.rs: typed form in Codex_protocol_types *)
type selected_capability_root =
  Codex_protocol_types.selected_capability_root

type capability_root_location =
  Codex_protocol_types.capability_root_location

(* dynamic_tools.rs: normalize = sort by namespace+name, dedupe *)
let normalize_dynamic_tool_specs specs =
  let key s =
    ( Option.value (J.opt_string s "namespace") ~default:default_function_namespace,
      Option.value (J.opt_string s "name") ~default:"" )
  in
  specs
  |> List.sort (fun a b -> compare (key a) (key b))
  |> List.fold_left
       (fun acc s ->
         match acc with
         | prev :: _ when key prev = key s -> acc
         | _ -> s :: acc)
       []
  |> List.rev

let group_dynamic_tools_by_namespace specs =
  List.fold_left
    (fun acc s ->
      let ns =
        Option.value (J.opt_string s "namespace")
          ~default:default_function_namespace
      in
      match List.assoc_opt ns acc with
      | Some xs -> (ns, xs @ [ s ]) :: List.remove_assoc ns acc
      | None -> (ns, [ s ]) :: acc)
    [] specs

(* environment.rs *)
type environment_config = { raw : J.t }
let environment_has_full_access j = J.bool_or j "full_access" false

(* exec_output.rs bytes_to_string_smart: valid UTF-8 passes
   through; upstream then runs chardetng + encoding_rs
   detection for legacy code pages before lossy UTF-8.
   Fix round 4: detection/decode transcribed in
   Codex_legacy_encoding_detection (windows-1252 punctuation
   coercion + error fallback verbatim; detector modelled). *)
let bytes_to_string_smart = Codex_legacy_encoding_detection.bytes_to_string_smart

(* error.rs / codex_error_info.rs classification kinds *)
type codex_error_kind =
  | Err_context_window_exceeded | Err_usage_limit_reached
  | Err_server_overloaded | Err_cyber_policy | Err_connection_failed
  | Err_response_stream_failed | Err_retry_limit_reached
  | Err_sandbox | Err_other of string

let codex_error_kind_to_string = function
  | Err_context_window_exceeded -> "context_window_exceeded"
  | Err_usage_limit_reached -> "usage_limit_reached"
  | Err_server_overloaded -> "server_overloaded"
  | Err_cyber_policy -> "cyber_policy"
  | Err_connection_failed -> "connection_failed"
  | Err_response_stream_failed -> "response_stream_failed"
  | Err_retry_limit_reached -> "retry_limit_reached"
  | Err_sandbox -> "sandbox_error"
  | Err_other s -> s

(* items.rs TurnItem kinds: PascalCase serde tags, canonical in
   Codex_items (round 3) *)
let turn_item_kinds = Items.turn_item_kinds

let is_safe_plugin_relative_path = Items.is_safe_plugin_relative_path

(* legacy_events.rs: legacy event type names still decoded *)
let legacy_event_types =
  [ "session_configured"; "mcp_tool_call_begin"; "mcp_tool_call_end";
    "exec_command_begin"; "exec_command_end"; "patch_apply_begin";
    "patch_apply_end"; "turn_diff"; "get_history_entry_response" ]

(* permissions.rs constants *)
let protected_metadata_path_names = [ ".git"; ".agents"; ".codex"; ".aws" ]

let is_protected_metadata_name name =
  List.mem name protected_metadata_path_names

type file_system_access_mode = Access_read | Access_write | Access_deny

let file_system_access_mode_to_string = function
  | Access_read -> "read"
  | Access_write -> "write"
  | Access_deny -> "deny"

(* permission_profile_snapshot.rs / intersection entry point *)
type permission_profile_snapshot = { raw : J.t }

let intersect_effective_permission_profiles a b =
  (* snapshot-JSON wrapper; typed engine:
     intersect_permission_profiles at end of file *)
  if a = b then Ok a
  else Error "permission profile intersection requires typed profiles"

(* realtime.rs: canonical in Codex_event_payloads (round 3;
   handoff start|steer, input reason chunk|session_end) *)
type realtime_handoff_mode = P.realtime_handoff_mode =
  | Realtime_handoff_start
  | Realtime_handoff_steer

type session_input_reason = P.session_input_reason =
  | Session_input_chunk
  | Session_input_session_end

(* request_permissions.rs / request_user_input.rs *)
type permission_grant_scope = P.permission_grant_scope =
  | Grant_turn
  | Grant_session

let permission_grant_scope_to_string = P.permission_grant_scope_to_string

(* canonical typed form in Codex_event_payloads (round 4 alias; was
   simplified label/description record). Fields: ruiq_id/header/
   question/is_other/is_secret/options. *)
type request_user_input_question_option =
  P.request_user_input_question_option = {
  ruiqo_label : string;
  ruiqo_description : string;
}

type request_user_input_question = P.request_user_input_question = {
  ruiq_id : string;
  ruiq_header : string;
  ruiq_question : string;
  ruiq_is_other : bool;
  ruiq_is_secret : bool;
  ruiq_options : request_user_input_question_option list option;
}

let request_user_input_question_to_json = P.request_user_input_question_to_json
let request_user_input_question_of_json = P.request_user_input_question_of_json

(* review_format.rs: canonical in Codex_event_payloads (round 3).
   render_review_output_text takes the typed review output there;
   this findings-list form keeps the old surface with the corrected
   fallback wording. *)
let review_fallback_message = P.review_fallback_message

let render_review_output_text findings =
  if findings = [] then review_fallback_message
  else String.concat "\n" findings

(* sanitized_git_url.rs: the canonical body is
   Codex_protocol_types.sanitize_git_url (round 4: this module
   previously carried a divergent https-only strip that kept
   ssh/file/helper credentials). This string form fails closed
   to the empty string on a malformed remote rather than
   exposing its embedded credentials. *)
let sanitize_git_url url =
  match Proto.sanitize_git_url url with Ok sanitized -> sanitized | Error _ -> ""

(* turn_input.rs ItemRetention (camelCase serde; Unspecified is
   serde(skip) raw-item form) + CyberFallbackMode/Outcome/Progress *)
type item_retention =
  | Retention_unspecified
  | Retention_default
  | Retention_always
  | Retention_always_in_thread
  | Retention_always_in_children

let item_retention_to_string = function
  | Retention_unspecified -> "unspecified" (* never serialized upstream *)
  | Retention_default -> "default"
  | Retention_always -> "always"
  | Retention_always_in_thread -> "alwaysInThread"
  | Retention_always_in_children -> "alwaysInChildren"

let item_retention_of_string = function
  | "default" -> Some Retention_default
  | "always" -> Some Retention_always
  | "alwaysInThread" -> Some Retention_always_in_thread
  | "alwaysInChildren" -> Some Retention_always_in_children
  | _ -> None

type cyber_fallback_mode = Proto.cyber_fallback_mode =
  | Cyber_fallback_auto
  | Cyber_fallback_offer

type cyber_fallback_outcome = Proto.cyber_fallback_outcome =
  | Cyber_answered
  | Cyber_refused
  | Cyber_failed
  | Cyber_cancelled

type cyber_fallback_phase = Proto.cyber_fallback_phase =
  | Cyber_phase_offer
  | Cyber_phase_started
  | Cyber_phase_finished of cyber_fallback_outcome

type cyber_fallback_progress = {
  cfp_turn_id : string;
  cfp_recovery_id : string;
  cfp_from_model : string;
  cfp_to_model : string;
  cfp_to_program : string; (* CyberAccessProgram snake_case *)
  cfp_phase : cyber_fallback_phase;
}

type prompt_cache_ttl = Proto.prompt_cache_ttl =
  | Prompt_cache_30m
  | Prompt_cache_12h

let prompt_cache_ttl_to_string = function
  | Prompt_cache_30m -> "30m"
  | Prompt_cache_12h -> "12h"

let prompt_cache_ttl_of_string = function
  | "30m" -> Some Prompt_cache_30m
  | "12h" -> Some Prompt_cache_12h
  | _ -> None

(* models/executed_tool_calls.rs bound *)
let max_tool_result_source_field_bytes = 128 (* MAX_TOOL_RESULT_SOURCE_FIELD_BYTES *)

(* models/item_metadata.rs *)
type content_item_kind = Kind_text | Kind_image | Kind_audio | Kind_file

(* openai_models/catalog_selection.rs entry points over the
   preset wire shape: find_model matches the exact model name
   (hidden models remain selectable) and on failure suggests
   only picker-visible names in catalog order, capped at
   max_suggestions; ensure_reasoning_effort_supported accepts
   exactly the advertised efforts and lists them all in the
   upstream error wording.  The typed forms live in
   Codex_model_catalog_precision. *)
let find_model models requested max_suggestions =
  match
    List.find_opt (fun m -> J.opt_string m "model" = Some requested) models
  with
  | Some preset -> Ok preset
  | None ->
      let rec take n = function
        | [] -> []
        | _ when n <= 0 -> []
        | x :: rest -> x :: take (n - 1) rest
      in
      Error
        (models
         |> List.filter (fun m -> J.bool_or m "show_in_picker" false)
         |> take max_suggestions
         |> List.filter_map (fun m -> J.opt_string m "model"))

let ensure_reasoning_effort_supported model supported requested =
  if List.mem requested supported then Ok ()
  else
    Error
      (Printf.sprintf
         "Reasoning effort `%s` is not supported for model `%s`. \
          Supported reasoning efforts: %s"
         requested model (String.concat ", " supported))

(* agent_error.rs *)
type agent_error_context = { raw : J.t }

(* ---- Depth: permissions.rs path-policy engine (3194L) +
   permission_profile_intersection.rs (644L), Linux/POSIX surface.
   Upstream: codex-rs/protocol/src/permissions.rs,
   permissions/{path_access,protected_targets,deny_read_validator,
   enforcement,local_aliases,target,windows_glob}.rs.
   Reuse: none from ococ (sandbox/approval semantics re-transcribed,
   CONTRACT 6); entry types from Codex_models. Windows glob/convention
   branches are represented as data, not executed on Linux. *)
module Models = Codex_models

let protected_metadata_path_names_full = [ ".git"; ".agents"; ".codex"; ".aws" ]

let is_protected_metadata_name_exact name =
  List.mem name protected_metadata_path_names_full

(* globset matcher (permissions.rs build_read_deny_glob:
   literal_separator(true), allow_unclosed_class(true),
   backslash_escape(POSIX), case_insensitive(Windows --
   handled by the windows wrapper normalizing case and
   separators before calling here, as upstream replaces
   backslashes with slashes first). Fix round 9: the
   previous subset missed {a,b} alternates, backslash
   escapes, POSIX classes, codepoint-wise ?/classes,
   unclosed-class literal fallback beyond '[', and the
   component rule for ** (a**b is two component stars,
   not recursive). Invalid patterns (dangling escape,
   unclosed/empty alternate, reversed range) never
   match and fail glob_is_valid, mirroring GlobBuilder
   build errors; an unclosed class is literal text. *)

let glob_utf8_decode s i =
  let n = String.length s in
  if i >= n then None
  else
    let b0 = Char.code s.[i] in
    let cont k =
      i + k < n && Char.code s.[i + k] land 0xC0 = 0x80
    in
    let byte k = Char.code s.[i + k] land 0x3F in
    if b0 < 0x80 then Some (b0, 1)
    else if b0 >= 0xC2 && b0 <= 0xDF && cont 1 then
      Some (((b0 land 0x1F) lsl 6) lor byte 1, 2)
    else if b0 >= 0xE0 && b0 <= 0xEF && cont 1 && cont 2 then
      let cp = ((b0 land 0x0F) lsl 12) lor (byte 1 lsl 6) lor byte 2 in
      if cp >= 0x800 && not (cp >= 0xD800 && cp <= 0xDFFF) then
        Some (cp, 3)
      else Some (b0, 1)
    else if b0 >= 0xF0 && b0 <= 0xF4 && cont 1 && cont 2 && cont 3
    then
      let cp =
        ((b0 land 0x07) lsl 18) lor (byte 1 lsl 12)
        lor (byte 2 lsl 6) lor byte 3
      in
      if cp >= 0x10000 && cp <= 0x10FFFF then Some (cp, 4)
      else Some (b0, 1)
    else Some (b0, 1)

(* Expand {a,b} alternates (nested, escape- and
   class-aware). None = GlobBuilder error (unclosed or
   empty alternate, dangling escape). *)
let glob_expand_alternates pattern =
  let n = String.length pattern in
  let rec expand s =
    let m = String.length s in
    let rec scan i in_class =
      if i >= m then Ok [ s ]
      else
        match s.[i] with
        | '\\' -> if i + 1 >= m then Error () else scan (i + 2) in_class
        | '[' when not in_class -> scan (i + 1) true
        | ']' when in_class -> scan (i + 1) false
        | '{' when not in_class -> (
            (* split top-level commas until matching } *)
            let rec collect j depth in_class parts start =
              if j >= m then Error ()
              else
                match s.[j] with
                | '\\' ->
                    if j + 1 >= m then Error ()
                    else collect (j + 2) depth in_class parts start
                | '[' when not in_class ->
                    collect (j + 1) depth true parts start
                | ']' when in_class ->
                    collect (j + 1) depth false parts start
                | '{' when not in_class ->
                    collect (j + 1) (depth + 1) in_class parts start
                | '}' when not in_class && depth = 0 ->
                    Ok
                      ( List.rev
                          (String.sub s start (j - start) :: parts),
                        j + 1 )
                | '}' when not in_class ->
                    collect (j + 1) (depth - 1) in_class parts start
                | ',' when not in_class && depth = 0 ->
                    collect (j + 1) depth in_class
                      (String.sub s start (j - start) :: parts)
                      (j + 1)
                | _ -> collect (j + 1) depth in_class parts start
            in
            match collect (i + 1) 0 false [] (i + 1) with
            | Error () -> Error ()
            | Ok (parts, after) ->
                if List.exists (fun p -> p = "") parts then Error ()
                else
                  let prefix = String.sub s 0 i in
                  let suffix = String.sub s after (m - after) in
                  let rec join acc = function
                    | [] -> Ok (List.rev acc)
                    | part :: rest -> (
                        match expand (prefix ^ part ^ suffix) with
                        | Error () -> Error ()
                        | Ok expanded ->
                            if List.length acc + List.length expanded
                               > 4096
                            then Error ()
                            else join (List.rev_append expanded acc) rest)
                  in
                  join [] parts)
        | _ -> scan (i + 1) in_class
    in
    scan 0 false
  in
  ignore n;
  expand pattern

let glob_posix_class name cp =
  let alpha =
    (cp >= 0x41 && cp <= 0x5A) || (cp >= 0x61 && cp <= 0x7A)
  in
  let digit = cp >= 0x30 && cp <= 0x39 in
  match name with
  | "alpha" -> Some alpha
  | "digit" -> Some digit
  | "alnum" -> Some (alpha || digit)
  | "upper" -> Some (cp >= 0x41 && cp <= 0x5A)
  | "lower" -> Some (cp >= 0x61 && cp <= 0x7A)
  | "space" ->
      Some
        (cp = 0x20 || (cp >= 0x09 && cp <= 0x0D))
  | "blank" -> Some (cp = 0x20 || cp = 0x09)
  | "cntrl" -> Some (cp < 0x20 || cp = 0x7F)
  | "graph" -> Some (cp > 0x20 && cp < 0x7F)
  | "print" -> Some (cp >= 0x20 && cp < 0x7F)
  | "punct" ->
      Some
        (cp > 0x20 && cp < 0x7F && not alpha && not digit)
  | "xdigit" ->
      Some
        (digit
        || (cp >= 0x41 && cp <= 0x46)
        || (cp >= 0x61 && cp <= 0x66))
  | _ -> None

(* Parse a character class at pattern.[i]='['. Returns
   (negated, items, next_index) where items are
   (lo, hi) codepoint ranges plus POSIX class names as
   negative sentinels encoded in [posix]; None when the
   class is unclosed (literal '[' upstream). A reversed
   range is a build error, reported as Error. *)
let glob_parse_class pattern i =
  let lp = String.length pattern in
  let neg = i + 1 < lp && pattern.[i + 1] = '!' in
  let start = if neg then i + 2 else i + 1 in
  (* find closing ] (a ] right after [ or [! is literal) *)
  let rec find_close k first =
    if k >= lp then None
    else if pattern.[k] = '\\' && k + 1 < lp then
      find_close (k + 2) false
    else if
      pattern.[k] = '[' && k + 1 < lp && pattern.[k + 1] = ':'
    then
      (* skip a [:name:] POSIX class inside the class *)
      let rec find_end j =
        if j + 1 >= lp then None
        else if pattern.[j] = ':' && pattern.[j + 1] = ']' then
          Some (j + 2)
        else find_end (j + 1)
      in
      (match find_end (k + 2) with
       | Some after -> find_close after false
       | None -> find_close (k + 1) false)
    else if pattern.[k] = ']' && not first then Some k
    else find_close (k + 1) false
  in
  match find_close start true with
  | None -> Ok None
  | Some close ->
      let rec items k acc posix =
        if k >= close then Ok (List.rev acc, List.rev posix)
        else if
          pattern.[k] = '[' && k + 1 < close && pattern.[k + 1] = ':'
        then
          (* [:name:] inside the class *)
          let rec find_end j =
            if j + 1 >= close then None
            else if pattern.[j] = ':' && pattern.[j + 1] = ']' then
              Some j
            else find_end (j + 1)
          in
          (match find_end (k + 2) with
           | Some e ->
               let name = String.sub pattern (k + 2) (e - k - 2) in
               (match glob_posix_class name 0 with
                | Some _ -> items (e + 2) acc (name :: posix)
                | None -> Error ())
           | None ->
               (* literal '[' then continue *)
               items (k + 1) ((0x5B, 0x5B) :: acc) posix)
        else
          let lo, k' =
            if pattern.[k] = '\\' && k + 1 < close then
              match glob_utf8_decode pattern (k + 1) with
              | Some (cp, len) -> (cp, k + 1 + len)
              | None -> (Char.code pattern.[k], k + 1)
            else
              match glob_utf8_decode pattern k with
              | Some (cp, len) -> (cp, k + len)
              | None -> (Char.code pattern.[k], k + 1)
          in
          if
            k' < close && pattern.[k'] = '-'
            && k' + 1 < close
          then
            let hi, k'' =
              if pattern.[k' + 1] = '\\' && k' + 2 < close then
                match glob_utf8_decode pattern (k' + 2) with
                | Some (cp, len) -> (cp, k' + 2 + len)
                | None -> (Char.code '-', k' + 1)
              else
                match glob_utf8_decode pattern (k' + 1) with
                | Some (cp, len) -> (cp, k' + 1 + len)
                | None -> (Char.code '-', k' + 1)
            in
            if lo > hi then Error ()
            else items k'' ((lo, hi) :: acc) posix
          else items k' ((lo, lo) :: acc) posix
      in
      (match items start [] [] with
       | Error () -> Error ()
       | Ok (ranges, posix) -> Ok (Some (neg, ranges, posix, close + 1)))

(* globset validity (build_read_deny_glob upstream): besides
   unclosed alternates/classes and dangling escapes, a star
   run of two or more is the recursive wildcard and must be
   one whole path component -- "**a", "a**", "a**b" and "***"
   are invalid patterns, so a deny glob using them fails
   closed instead of silently matching as a component star. *)
let glob_pattern_valid pattern =
  match glob_expand_alternates pattern with
  | Error () -> false
  | Ok expanded ->
      List.for_all
        (fun pat ->
          let lp = String.length pat in
          let rec go i =
            if i >= lp then true
            else
              match pat.[i] with
              | '\\' -> i + 1 < lp && go (i + 2)
              | '[' -> (
                  match glob_parse_class pat i with
                  | Error () -> false
                  | Ok None -> go (i + 1)
                  | Ok (Some (_, _, _, next)) -> go next)
              | '*' ->
                  let rec run_end k =
                    if k < lp && pat.[k] = '*' then run_end (k + 1) else k
                  in
                  let after = run_end i in
                  let run = after - i in
                  (run = 1
                   || (run = 2
                       && (i = 0 || pat.[i - 1] = '/')
                       && (after >= lp || pat.[after] = '/')))
                  && go after
              | _ -> go (i + 1)
          in
          go 0)
        expanded

let glob_match_one pattern path =
  let lp = String.length pattern and ls = String.length path in
  let memo = Hashtbl.create 64 in
  let rec go i j =
    match Hashtbl.find_opt memo (i, j) with
    | Some v -> v
    | None ->
        let v =
          if i >= lp then j >= ls
          else if pattern.[i] = '*' then
            let recursive =
              i + 1 < lp && pattern.[i + 1] = '*'
              && (i = 0 || pattern.[i - 1] = '/')
              && (i + 2 >= lp || pattern.[i + 2] = '/')
            in
            if recursive then
              if i + 2 >= lp then true (* trailing **: rest *)
              else
                (* **/ : zero components, or consume one
                   component (through its slash) and retry *)
                go (i + 3) j
                ||
                (let rec next_slash k =
                   if k >= ls then None
                   else if path.[k] = '/' then Some k
                   else next_slash (k + 1)
                 in
                 match next_slash j with
                 | Some k -> go i (k + 1)
                 | None -> false)
            else
              (* component star (a**b collapses to this) *)
              let next =
                if i + 1 < lp && pattern.[i + 1] = '*' then
                  (* skip the whole star run *)
                  let rec skip k =
                    if k < lp && pattern.[k] = '*' then skip (k + 1)
                    else k
                  in
                  skip i
                else i + 1
              in
              go next j
              || (j < ls && path.[j] <> '/'
                  && go i (j + 1))
          else if pattern.[i] = '/' && i + 3 = lp
                  && pattern.[i + 1] = '*' && pattern.[i + 2] = '*'
          then
            (* a/** : everything under a/, and a itself is
               not matched (the slash is required) *)
            j < ls && path.[j] = '/'
          else if j >= ls then false
          else if pattern.[i] = '?' then
            path.[j] <> '/'
            &&
            (match glob_utf8_decode path j with
             | Some (_, len) -> go (i + 1) (j + len)
             | None -> false)
          else if pattern.[i] = '\\' then
            i + 1 < lp
            &&
            (match
               ( glob_utf8_decode pattern (i + 1),
                 glob_utf8_decode path j )
             with
             | Some (pcp, plen), Some (scp, slen) ->
                 pcp = scp && go (i + 1 + plen) (j + slen)
             | _ -> false)
          else if pattern.[i] = '[' then
            (match glob_parse_class pattern i with
             | Error () -> false
             | Ok None ->
                 path.[j] = '[' && go (i + 1) (j + 1)
             | Ok (Some (neg, ranges, posix, next)) ->
                 path.[j] <> '/'
                 &&
                 (match glob_utf8_decode path j with
                  | Some (cp, len) ->
                      let matched =
                        List.exists
                          (fun (lo, hi) -> cp >= lo && cp <= hi)
                          ranges
                        || List.exists
                             (fun name ->
                               glob_posix_class name cp
                               = Some true)
                             posix
                      in
                      (if neg then not matched else matched)
                      && go next (j + len)
                  | None -> false))
          else
            match
              (glob_utf8_decode pattern i, glob_utf8_decode path j)
            with
            | Some (pcp, plen), Some (scp, slen) ->
                pcp = scp && go (i + plen) (j + slen)
            | _ -> false
        in
        Hashtbl.replace memo (i, j) v;
        v
  in
  go 0 0

let glob_match pattern path =
  match glob_expand_alternates pattern with
  | Error () -> false
  | Ok expanded ->
      List.exists (fun pat -> glob_match_one pat path) expanded

let glob_is_valid pattern = glob_pattern_valid pattern

type policy_context = {
  ctx_cwd : string;
  ctx_workspace_roots : string list;
  ctx_user_home_dir : string option;
  ctx_temporary_directories : string list option;
}

let normalize_path path =
  let absolute = String.length path > 0 && path.[0] = '/' in
  let parts =
    List.fold_left
      (fun acc part ->
        match part with
        | "" | "." -> acc
        | ".." -> (match acc with _ :: rest -> rest | [] -> acc)
        | p -> p :: acc)
      [] (String.split_on_char '/' path)
    |> List.rev
  in
  (if absolute then "/" else "") ^ String.concat "/" parts
  |> fun s -> if s = "" then if absolute then "/" else "." else s

let path_starts_with path root =
  let path = normalize_path path and root = normalize_path root in
  root = "/"
  || path = root
  || (String.length path > String.length root
      && String.sub path 0 (String.length root + 1) = root ^ "/")

let path_depth path =
  List.length
    (List.filter (fun p -> p <> "") (String.split_on_char '/' (normalize_path path)))

let path_parent path =
  let p = normalize_path path in
  match String.rindex_opt p '/' with
  | Some 0 -> if p = "/" then None else Some "/"
  | Some i -> Some (String.sub p 0 i)
  | None -> None

let path_basename path =
  let p = normalize_path path in
  match String.rindex_opt p '/' with
  | Some i -> String.sub p (i + 1) (String.length p - i - 1)
  | None -> p

let path_join root name =
  if root = "/" then "/" ^ name else normalize_path root ^ "/" ^ name

(* resolve_entry_path / resolve_file_system_special_path (permissions.rs) *)
let resolve_special_path ctx = function
  | Models.Special_root -> [ "/" ]
  | Models.Special_minimal -> [] (* platform defaults, enforcement layer *)
  | Models.Special_project_roots { subpath } ->
      let roots =
        if ctx.ctx_workspace_roots = [] then [ ctx.ctx_cwd ]
        else ctx.ctx_workspace_roots
      in
      List.map
        (fun root ->
          match subpath with
          | None -> normalize_path root
          | Some sub -> path_join root sub)
        roots
  | Models.Special_tmpdir ->
      (match ctx.ctx_temporary_directories with
       | Some dirs -> dirs
       | None ->
           [ (match Sys.getenv_opt "TMPDIR" with
              | Some d when d <> "" -> d
              | _ -> "/tmp") ])
  | Models.Special_slash_tmp -> [ "/tmp" ]
  | Models.Special_inherited_metadata { source } -> [ source ]
  | Models.Special_unknown _ -> [] (* warn-and-ignore forward compat *)

(* An Fs_path string is a PathUri spelling or a legacy
   absolute native spelling; native resolution converts the
   URI form to its inferred native path (file:/// is /,
   file:///C:/work is C:\\work) instead of treating the
   scheme as a relative path component. *)
let entry_path_native_string path =
  if
    String.length path >= 7 && String.sub path 0 7 = "file://"
  then
    match Codex_path_uri.path_uri_parse path with
    | Ok uri -> Codex_path_uri.inferred_native_path_string uri
    | Error _ -> path
  else path

let resolved_entries ctx (policy : Models.file_system_sandbox_policy) =
  List.concat_map
    (fun (e : Models.file_system_sandbox_entry) ->
      match e.entry_path with
      | Models.Fs_path path ->
          [ (normalize_path (entry_path_native_string path), e.entry_access) ]
      | Models.Fs_special sp ->
          List.map (fun root -> (root, e.entry_access))
            (resolve_special_path ctx sp)
      | Models.Fs_glob_pattern _ -> [])
    policy.fs_entries

(* deny_read_globs (permissions.rs): home-relative patterns
   resolve against the executor home (leading separators of
   the suffix trimmed), every other pattern joins onto the
   cwd (an absolute pattern replaces it, PathUri::join);
   join failure is the unable-to-resolve wording. Fix round
   14: relative patterns were returned unresolved, so they
   never matched an absolute path. *)
let cwd_is_windows cwd =
  let len = String.length cwd in
  (len >= 2 && cwd.[0] = '\\' && cwd.[1] = '\\')
  || (len >= 3
      && ((cwd.[0] >= 'a' && cwd.[0] <= 'z')
         || (cwd.[0] >= 'A' && cwd.[0] <= 'Z'))
      && cwd.[1] = ':' && (cwd.[2] = '\\' || cwd.[2] = '/'))

let deny_read_glob_patterns ctx (policy : Models.file_system_sandbox_policy) =
  let is_windows = cwd_is_windows ctx.ctx_cwd in
  let join_pattern root pattern =
    if String.contains pattern '\000' then None
    else if pattern = "" then Some (normalize_path root)
    else if pattern.[0] = '/' then Some (normalize_path pattern)
    else Some (normalize_path (root ^ "/" ^ pattern))
  in
  let results =
    List.filter_map
      (fun (e : Models.file_system_sandbox_entry) ->
        match e.entry_path with
        | Models.Fs_glob_pattern pattern
          when e.entry_access = Models.Access_deny ->
            let home_suffix =
              if
                String.length pattern >= 2
                && String.sub pattern 0 2 = "~/"
              then
                Some
                  (String.sub pattern 2 (String.length pattern - 2))
              else if
                is_windows && String.length pattern >= 2
                && String.sub pattern 0 2 = "~\\"
              then
                Some
                  (String.sub pattern 2 (String.length pattern - 2))
              else None
            in
            let resolved =
              match home_suffix with
              | Some suffix -> (
                  match ctx.ctx_user_home_dir with
                  | None ->
                      Error
                        (Printf.sprintf
                           "unable to resolve deny-read glob pattern `%s` \
                            without executor home"
                           pattern)
                  | Some home ->
                      let rec trim i =
                        if
                          i < String.length suffix
                          && (suffix.[i] = '/'
                             || (is_windows && suffix.[i] = '\\'))
                        then trim (i + 1)
                        else
                          String.sub suffix i
                            (String.length suffix - i)
                      in
                      (match join_pattern home (trim 0) with
                       | Some joined -> Ok joined
                       | None ->
                           Error
                             (Printf.sprintf
                                "unable to resolve deny-read glob \
                                 pattern `%s`"
                                pattern)))
              | None -> (
                  match join_pattern ctx.ctx_cwd pattern with
                  | Some joined -> Ok joined
                  | None ->
                      Error
                        (Printf.sprintf
                           "unable to resolve deny-read glob pattern `%s`"
                           pattern))
            in
            Some resolved
        | _ -> None)
      policy.fs_entries
  in
  match List.find_opt (function Error _ -> true | Ok _ -> false) results with
  | Some (Error e) -> Error e
  | _ ->
      Ok
        (List.filter_map
           (function Ok p -> Some p | Error _ -> None)
           results)

type read_deny_matcher = {
  denied_roots : string list;
  deny_globs : string list;
  invalid_pattern : bool;
}

(* InvalidDenyReadGlobBehavior: FailClosed keeps valid globs
   and marks invalid_pattern (local matching); ReturnError
   fails on the first invalid glob with the upstream
   wording (try_new_with_context). Fix round 14: only the
   FailClosed shape existed, so the strict constructor
   silently accepted invalid globs. The globset error
   detail is the modelled part (glob_is_valid is boolean);
   the wording frame is verbatim. *)
type invalid_deny_read_glob_behavior =
  | Invalid_glob_fail_closed
  | Invalid_glob_return_error

let prepare_read_deny_matcher_with_behavior behavior ctx policy =
  let filesystem_root =
    if cwd_is_windows ctx.ctx_cwd then
      if String.length ctx.ctx_cwd >= 3 && ctx.ctx_cwd.[1] = ':' then
        String.sub ctx.ctx_cwd 0 2 ^ "\\"
      else ctx.ctx_cwd
    else "/"
  in
  let denied_roots =
    resolved_entries ctx policy
    |> List.filter (fun (_, access) -> access = Models.Access_deny)
    |> List.filter (fun (root, _) ->
           not
             (path_starts_with root filesystem_root
              && path_starts_with filesystem_root root))
    |> List.map fst
  in
  match deny_read_glob_patterns ctx policy with
  | Error e -> (
      match behavior with
      | Invalid_glob_return_error -> Error e
      | Invalid_glob_fail_closed ->
          Ok { denied_roots; deny_globs = []; invalid_pattern = true })
  | Ok patterns -> (
      match
        List.find_opt (fun p -> not (glob_is_valid p)) patterns
      with
      | Some invalid when behavior = Invalid_glob_return_error ->
          Error
            (Printf.sprintf
               "invalid deny-read glob pattern `%s`: invalid glob \
                pattern"
               invalid)
      | invalid_opt ->
          Ok
            { denied_roots;
              deny_globs = List.filter glob_is_valid patterns;
              invalid_pattern = invalid_opt <> None })

let prepare_read_deny_matcher ctx policy =
  prepare_read_deny_matcher_with_behavior Invalid_glob_fail_closed ctx
    policy

let read_deny_matcher_matches matcher path =
  matcher.invalid_pattern
  || List.exists (path_starts_with path) matcher.denied_roots
  || List.exists (fun pattern -> glob_match pattern path) matcher.deny_globs

(* has_denied_read_restrictions / has_root_access
   (permissions.rs): inherited-metadata boundaries are not
   denied-read restrictions, and root access is the
   Special Root entry only -- an explicit "/" path entry
   is not full-disk access (unit-test round 2:
   identical_unrestricted_and_disabled_profiles). *)
let has_denied_read_restrictions (policy : Models.file_system_sandbox_policy) =
  policy.fs_kind = Models.Fs_kind_restricted
  && List.exists
       (fun (e : Models.file_system_sandbox_entry) ->
         e.entry_access = Models.Access_deny
         && Models.fs_entry_inherited_metadata_source e = None)
       policy.fs_entries

let has_root_access _ctx policy predicate =
  policy.Models.fs_kind = Models.Fs_kind_restricted
  && List.exists
       (fun (e : Models.file_system_sandbox_entry) ->
         e.entry_path = Models.Fs_special Models.Special_root
         && predicate e.entry_access)
       policy.fs_entries

let has_full_disk_read_access ctx (policy : Models.file_system_sandbox_policy) =
  match policy.fs_kind with
  | Models.Fs_kind_unrestricted | Models.Fs_kind_external_sandbox -> true
  | Models.Fs_kind_restricted ->
      has_root_access ctx policy Models.access_can_read
      && not (has_denied_read_restrictions policy)

let has_write_narrowing_entries _ctx (policy : Models.file_system_sandbox_policy) =
  let same_target_write_override (entry : Models.file_system_sandbox_entry) =
    List.exists
      (fun (candidate : Models.file_system_sandbox_entry) ->
        Models.access_can_write candidate.entry_access
        && Models.access_precedence candidate.entry_access
           > Models.access_precedence entry.entry_access
        && candidate.entry_path = entry.entry_path)
      policy.fs_entries
  in
  policy.fs_kind = Models.Fs_kind_restricted
  && List.exists
       (fun (e : Models.file_system_sandbox_entry) ->
         if Models.access_can_write e.entry_access then false
         else
           match e.entry_path with
           | Models.Fs_path _ -> not (same_target_write_override e)
           | Models.Fs_glob_pattern _ -> true
           | Models.Fs_special value -> (
               match value with
               | Models.Special_root -> e.entry_access = Models.Access_deny
               | Models.Special_inherited_metadata _ -> true
               | Models.Special_minimal | Models.Special_unknown _ -> false
               | _ -> not (same_target_write_override e)))
       policy.fs_entries

let has_full_disk_write_access ctx (policy : Models.file_system_sandbox_policy) =
  match policy.fs_kind with
  | Models.Fs_kind_unrestricted | Models.Fs_kind_external_sandbox -> true
  | Models.Fs_kind_restricted ->
      has_root_access ctx policy Models.access_can_write
      && not (has_write_narrowing_entries ctx policy)

let include_platform_defaults ctx (policy : Models.file_system_sandbox_policy) =
  (not (has_full_disk_read_access ctx policy))
  && policy.fs_kind = Models.Fs_kind_restricted
  && List.exists
       (fun (e : Models.file_system_sandbox_entry) ->
         e.entry_path = Models.Fs_special Models.Special_minimal
         && Models.access_can_read e.entry_access)
       policy.fs_entries

(* PathAccessMatcher::matching_rule: deepest root wins; equal depth by
   conflict precedence deny > write > read (access Ord). *)
let fst3 (a, _, _) = a
let snd3 (_, b, _) = b

let matching_rule ctx policy path =
  resolved_entries ctx policy
  |> List.filter (fun (root, _) -> path_starts_with path root)
  |> List.fold_left
       (fun best (root, access) ->
         let candidate = (path_depth root, Models.access_precedence access, access) in
         match best with
         | None -> Some candidate
         | Some (d, p, _) ->
             if (fst3 candidate, snd3 candidate) > (d, p) then Some candidate
             else best)
       None
  |> Option.map (fun (_, _, access) -> access)

let resolve_access ctx (policy : Models.file_system_sandbox_policy) path =
  match policy.fs_kind with
  | Models.Fs_kind_unrestricted | Models.Fs_kind_external_sandbox ->
      Models.Access_write
  | Models.Fs_kind_restricted ->
      Option.value (matching_rule ctx policy path) ~default:Models.Access_deny

let metadata_write_denial ctx (policy : Models.file_system_sandbox_policy) path =
  if policy.fs_kind <> Models.Fs_kind_restricted then None
  else
    let writable_roots =
      resolved_entries ctx policy
      |> List.filter (fun (_, access) -> Models.access_can_write access)
      |> List.map fst
    in
    let protected =
      List.concat_map
        (fun root ->
          List.map
            (fun name -> (path_join root name, name))
            protected_metadata_path_names_full)
        writable_roots
    in
    match
      List.find_opt (fun (root, _) -> path_starts_with path root) protected
    with
    | None -> None
    | Some (protected_root, name) ->
        if List.exists
             (fun root ->
               path_starts_with path root
               && path_starts_with root protected_root)
             writable_roots
        then None
        else Some name

let can_write_path ctx policy path =
  Models.access_can_write (resolve_access ctx policy path)
  && (has_full_disk_write_access ctx policy
      || metadata_write_denial ctx policy path = None)

let can_read_path ctx policy path =
  Models.access_can_read (resolve_access ctx policy path)
  &&
  match prepare_read_deny_matcher ctx policy with
  | Ok matcher -> not (read_deny_matcher_matches matcher path)
  | Error _ -> false (* fail closed *)

let forbidden_agent_metadata_write ctx policy path =
  if policy.Models.fs_kind <> Models.Fs_kind_restricted then None
  else
    match metadata_write_denial ctx policy path with
    | Some name when not (can_write_path ctx policy path) -> Some name
    | _ -> None

let grants_root_write ctx (policy : Models.file_system_sandbox_policy) =
  let entries = resolved_entries ctx policy in
  List.exists
    (fun (root, access) ->
      root = "/" && Models.access_can_write access
      && not
           (List.exists
              (fun (other_root, other_access) ->
                other_access = Models.Access_deny && other_root = "/")
              entries))
    entries

(* permissions.rs PROJECT_ROOTS_GLOB_PATTERN_PREFIX verbatim
   (fix round 10: was ":project_roots/", which never matched
   an upstream-generated pattern). *)
let project_roots_glob_pattern_prefix = "codex-project-roots://"

let project_roots_glob_pattern subpath =
  project_roots_glob_pattern_prefix ^ subpath

let get_readable_roots ctx (policy : Models.file_system_sandbox_policy) =
  resolved_entries ctx policy
  |> List.filter (fun (_, access) -> Models.access_can_read access)
  |> List.map fst
  |> List.sort_uniq String.compare

let get_writable_roots ctx (policy : Models.file_system_sandbox_policy) =
  resolved_entries ctx policy
  |> List.filter (fun (_, access) -> Models.access_can_write access)
  |> List.map fst
  |> List.sort_uniq String.compare
  |> List.map (fun root ->
         let read_only_subpaths =
           List.filter_map
             (fun name ->
               let sub = path_join root name in
               if can_write_path ctx policy sub then None else Some sub)
             protected_metadata_path_names_full
         in
         (root, read_only_subpaths))

let get_unreadable_roots ctx (policy : Models.file_system_sandbox_policy) =
  resolved_entries ctx policy
  |> List.filter (fun (_, access) -> access = Models.Access_deny)
  |> List.map fst
  |> List.sort_uniq String.compare

let get_unreadable_globs ctx policy =
  match deny_read_glob_patterns ctx policy with
  | Ok patterns -> patterns
  | Error _ -> []

let path_is_windows_spelling path =
  let len = String.length path in
  (len >= 2 && path.[0] = '\\' && path.[1] = '\\')
  || (len >= 3
      && ((path.[0] >= 'a' && path.[0] <= 'z')
          || (path.[0] >= 'A' && path.[0] <= 'Z'))
      && path.[1] = ':' && (path.[2] = '\\' || path.[2] = '/'))

let with_additional_roots access roots (policy : Models.file_system_sandbox_policy) =
  { policy with
    Models.fs_entries =
      policy.fs_entries
      @ List.map
          (fun root -> Models.fs_entry (Models.Fs_path root) access)
          roots }

let remove_skip_missing_path_entries (policy : Models.file_system_sandbox_policy) =
  { policy with
    Models.fs_entries =
      List.filter
        (fun e -> not (Models.fs_entry_skips_missing e))
        policy.fs_entries }

let preserve_deny_read_restrictions_from
    (policy : Models.file_system_sandbox_policy)
    (existing : Models.file_system_sandbox_policy) =
  let denies =
    List.filter
      (fun (e : Models.file_system_sandbox_entry) ->
        e.entry_access = Models.Access_deny
        && not (List.mem e policy.fs_entries))
      existing.fs_entries
  in
  { policy with Models.fs_entries = policy.fs_entries @ denies }

let is_semantically_equivalent ctx a b =
  let norm policy =
    resolved_entries ctx policy |> List.sort compare
  in
  a.Models.fs_kind = b.Models.fs_kind && norm a = norm b

(* to_legacy_sandbox_policy (permissions.rs): only representable shapes
   convert; otherwise Error with upstream-style wording. *)
let to_legacy_sandbox_policy ctx network (policy : Models.file_system_sandbox_policy) =
  let module Cfg = Codex_config_types in
  match policy.fs_kind with
  | Models.Fs_kind_unrestricted -> Ok Cfg.Danger_full_access
  | Models.Fs_kind_external_sandbox ->
      Ok
        (Cfg.External_sandbox
           { network_access =
               (match network with
                | Models.Network_enabled -> Cfg.Network_enabled
                | Models.Network_restricted -> Cfg.Network_restricted) })
  | Models.Fs_kind_restricted ->
      let entries = resolved_entries ctx policy in
      let network_access = network = Models.Network_enabled in
      if entries = [ ("/", Models.Access_read) ] then
        Ok (Cfg.Read_only { network_access })
      else
        let writable =
          entries
          |> List.filter (fun (_, a) -> Models.access_can_write a)
          |> List.map fst
        in
        let has_deny =
          List.exists (fun (_, a) -> a = Models.Access_deny) entries
        in
        if has_deny then
          Error "filesystem policy with deny entries has no legacy sandbox policy"
        else if not (List.mem ("/", Models.Access_read) entries) then
          Error "filesystem policy without root read has no legacy sandbox policy"
        else
          Ok
            (Cfg.Workspace_write
               { writable_roots =
                   List.filter
                     (fun r -> r <> "/tmp" && r <> ctx.ctx_cwd)
                     writable;
                 network_access;
                 exclude_tmpdir_env_var = not (List.mem "/tmp" writable);
                 exclude_slash_tmp = not (List.mem "/tmp" writable) })

(* ---- permission_profile_intersection.rs ---- *)
type permission_intersection_error =
  | Intersection_external_sandbox
  | Intersection_platform_defaults
  | Intersection_unsupported_path of string

let permission_intersection_error_to_string = function
  | Intersection_external_sandbox ->
      "externally enforced filesystem permissions cannot be intersected safely"
  | Intersection_platform_defaults ->
      "platform-default filesystem permissions cannot be intersected safely"
  | Intersection_unsupported_path path -> "unsupported permission path: " ^ path

let intersect_access left right =
  match (left, right) with
  | Models.Access_deny, _ | _, Models.Access_deny -> Models.Access_deny
  | Models.Access_write, Models.Access_write -> Models.Access_write
  | _ -> Models.Access_read

let effective_access ctx policy path =
  match prepare_read_deny_matcher ctx policy with
  | Ok matcher when read_deny_matcher_matches matcher path ->
      Models.Access_deny
  | _ ->
      if can_write_path ctx policy path then Models.Access_write
      else if can_read_path ctx policy path then Models.Access_read
      else Models.Access_deny

(* Full intersection (permission_profile_intersection.rs,
   unit-test round 2 transcription): normalize both
   policies to physical paths (mutable symlink aliases
   canonicalized, symlinked restrictions rejected,
   metadata-link reads kept literal), reject optional
   non-metadata permissions and invalid deny globs,
   bind a shared :slash_tmp to its physical root while
   keeping temp provenance boundaries, collect metadata
   sources so dropping a project cannot seal siblings or
   expose link targets, then per-path effective-access
   intersection over entry paths + protected metadata
   children of writable entries.  Unsupported shapes
   fail closed with upstream wording. *)

let intersection_is_symlink path =
  match Unix.lstat path with
  | stats -> stats.Unix.st_kind = Unix.S_LNK
  | exception Unix.Unix_error _ -> false

let intersection_path_exists path =
  match Unix.lstat path with
  | _ -> true
  | exception Unix.Unix_error _ -> false

let rec intersection_resolve_symlink_chain path hops =
  if hops > 40 then Error "Too many levels of symbolic links"
  else
    match Unix.readlink path with
    | target ->
        let resolved =
          if String.length target > 0 && target.[0] = '/' then target
          else path_join (Filename.dirname path) target
        in
        intersection_resolve_symlink_chain (normalize_path resolved)
          (hops + 1)
    | exception Unix.Unix_error (Unix.EINVAL, _, _) -> Ok path
    | exception Unix.Unix_error (Unix.ENOENT, _, _) -> Ok path
    | exception Unix.Unix_error (err, _, _) ->
        Error (Unix.error_message err)

let intersection_canonicalize path =
  if not (intersection_path_exists path) then
    Error "No such file or directory"
  else
    let absolute = normalize_path path in
    let parts =
      String.split_on_char '/' absolute
      |> List.filter (fun p -> p <> "")
    in
    let rec go prefix = function
      | [] -> Ok (if prefix = "" then "/" else prefix)
      | part :: rest -> (
          let candidate = prefix ^ "/" ^ part in
          match intersection_resolve_symlink_chain candidate 0 with
          | Error e -> Error e
          | Ok resolved -> go resolved rest)
    in
    go "" parts

let intersection_ancestors path =
  let rec go p =
    p :: (match path_parent p with Some parent -> go parent | None -> [])
  in
  go (normalize_path path)

let intersection_should_preserve_logical logical =
  List.exists
    (fun ancestor ->
      intersection_is_symlink ancestor
      &&
      match path_parent ancestor with
      | Some parent -> path_parent parent <> None
      | None -> false)
    (intersection_ancestors logical)

let intersection_canonicalize_preserving path =
  let logical = normalize_path path in
  match intersection_canonicalize logical with
  | Ok canonical
    when intersection_should_preserve_logical logical
         && canonical <> logical ->
      Ok logical
  | Ok canonical -> Ok canonical
  | Error _ -> Ok logical

let intersection_physical_path path =
  let path = normalize_path path in
  let rec go = function
    | [] -> Error (Intersection_unsupported_path path)
    | ancestor :: rest -> (
        match intersection_canonicalize ancestor with
        | Error _ -> go rest
        | Ok physical ->
            if ancestor = path then Ok physical
            else if ancestor = "/" then
              Ok
                (path_join physical
                   (String.sub path 1 (String.length path - 1)))
            else
              Ok
                (path_join physical
                   (String.sub path
                      (String.length ancestor + 1)
                      (String.length path - String.length ancestor - 1))))
  in
  go (intersection_ancestors path)

let intersection_is_metadata_name path =
  List.mem (path_basename path) protected_metadata_path_names_full

let intersection_slash_tmp_root () = intersection_physical_path "/tmp"

let intersect_permission_profiles ~cwd authority requested =
  let open Models in
  let ctx =
    { ctx_cwd = cwd; ctx_workspace_roots = [ cwd ];
      ctx_user_home_dir = Sys.getenv_opt "HOME";
      ctx_temporary_directories = None }
  in
  if (match authority with Permission_external _ -> true | _ -> false)
     || (match requested with Permission_external _ -> true | _ -> false)
  then Error Intersection_external_sandbox
  else if not (String.length cwd > 0 && cwd.[0] = '/') then
    Error (Intersection_unsupported_path ("path is not absolute: " ^ cwd))
  else
    let validate profile =
      let policy = permission_profile_file_system_policy profile in
      List.fold_left
        (fun acc (e : file_system_sandbox_entry) ->
          match acc with
          | Error _ -> acc
          | Ok () -> (
              match e.entry_path with
              | Fs_path path ->
                  let native = entry_path_native_string path in
                  if String.length native > 0 && native.[0] = '/' then
                    Ok ()
                  else
                    Error
                      (Intersection_unsupported_path
                         ("path is not absolute: " ^ native))
              | Fs_special (Special_project_roots _) ->
                  Error
                    (Intersection_unsupported_path
                       "workspace permissions must already be materialized")
              | Fs_glob_pattern pattern
                when String.length pattern
                     >= String.length project_roots_glob_pattern_prefix
                     && String.sub pattern 0
                          (String.length project_roots_glob_pattern_prefix)
                        = project_roots_glob_pattern_prefix ->
                  Error (Intersection_unsupported_path pattern)
              | _ -> Ok ()))
        (Ok ()) policy.fs_entries
    in
    match validate authority, validate requested with
    | Error e, _ | _, Error e -> Error e
    | Ok (), Ok () ->
        let authority_policy0 =
          permission_profile_file_system_policy authority
        in
        let requested_policy0 =
          permission_profile_file_system_policy requested
        in
        let network =
          if network_is_enabled (permission_profile_network_policy authority)
             && network_is_enabled (permission_profile_network_policy requested)
          then Network_enabled
          else Network_restricted
        in
        if authority = Permission_disabled && requested = Permission_disabled
        then Ok Permission_disabled
        else if authority_policy0 = requested_policy0 then
          Ok
            (permission_profile_from_runtime_permissions authority_policy0
               network)
        else if authority_policy0.fs_kind = Fs_kind_unrestricted then
          Ok
            (permission_profile_from_runtime_permissions requested_policy0
               network)
        else if requested_policy0.fs_kind = Fs_kind_unrestricted then
          Ok
            (permission_profile_from_runtime_permissions authority_policy0
               network)
        else
          let minimal = fs_entry (Fs_special Special_minimal) Access_read in
          let shared_defaults =
            List.mem minimal authority_policy0.fs_entries
            && List.mem minimal requested_policy0.fs_entries
          in
          let boundaries = ref [] in
          let strip policy =
            { policy with
              fs_entries =
                List.filter
                  (fun e ->
                    match fs_entry_inherited_metadata_source e with
                    | Some source ->
                        if not (List.mem source !boundaries) then
                          boundaries := source :: !boundaries;
                        false
                    | None -> not (shared_defaults && e = minimal))
                  policy.fs_entries }
          in
          let normalize_policy policy =
            if include_platform_defaults ctx policy then
              Error Intersection_platform_defaults
            else
              let rec go acc = function
                | [] -> Ok { policy with fs_entries = List.rev acc }
                | (e : file_system_sandbox_entry) :: rest -> (
                    match e.entry_path with
                    | Fs_path raw -> (
                        let path = normalize_path (entry_path_native_string raw) in
                        let metadata_link =
                          if
                            e.entry_access = Access_read
                            && intersection_is_metadata_name path
                            && intersection_is_symlink path
                          then
                            match path_parent path with
                            | Some parent -> (
                                match intersection_canonicalize parent with
                                | Ok physical
                                  when intersection_canonicalize_preserving
                                         parent
                                       = Ok physical ->
                                    Some
                                      (path_join physical
                                         (path_basename path))
                                | _ -> None)
                            | None -> None
                          else None
                        in
                        match metadata_link with
                        | Some literal ->
                            go
                              ({ e with entry_path = Fs_path literal } :: acc)
                              rest
                        | None -> (
                            let physical_result =
                              if
                                access_can_write e.entry_access
                                || (e.entry_access = Access_read
                                    && not (fs_entry_skips_missing e)
                                    && intersection_path_exists path)
                              then
                                match intersection_canonicalize path with
                                | Ok physical -> Ok physical
                                | Error err ->
                                    Error
                                      (Intersection_unsupported_path
                                         (path ^ ": " ^ err))
                              else intersection_physical_path path
                            in
                            match physical_result with
                            | Error err -> Error err
                            | Ok physical ->
                                let logical =
                                  List.find_map
                                    (fun ancestor ->
                                      if
                                        not
                                          (intersection_path_exists ancestor)
                                      then None
                                      else
                                        match
                                          intersection_canonicalize_preserving
                                            ancestor
                                        with
                                        | Error _ -> None
                                        | Ok preserved ->
                                            if ancestor = path then
                                              Some preserved
                                            else if ancestor = "/" then
                                              Some
                                                (path_join preserved
                                                   (String.sub path 1
                                                      (String.length path
                                                       - 1)))
                                            else
                                              Some
                                                (path_join preserved
                                                   (String.sub path
                                                      (String.length ancestor
                                                       + 1)
                                                      (String.length path
                                                       - String.length
                                                           ancestor
                                                       - 1))))
                                    (intersection_ancestors path)
                                in
                                if
                                  (not (access_can_write e.entry_access))
                                  && logical <> Some physical
                                then
                                  Error
                                    (Intersection_unsupported_path
                                       ("symlinked restriction: " ^ path))
                                else
                                  go
                                    ({ e with entry_path = Fs_path physical }
                                     :: acc)
                                    rest))
                    | Fs_glob_pattern pattern
                      when e.entry_access <> Access_deny
                           || fs_entry_skips_missing e ->
                        Error
                          (Intersection_unsupported_path
                             ("glob permissions: " ^ pattern))
                    | Fs_glob_pattern _ -> go (e :: acc) rest
                    | Fs_special (Special_root | Special_tmpdir) ->
                        go (e :: acc) rest
                    | Fs_special Special_slash_tmp ->
                        if access_can_write e.entry_access then
                          go (e :: acc) rest
                        else (
                          match intersection_slash_tmp_root () with
                          | Error err -> Error err
                          | Ok root ->
                              go
                                ({ e with entry_path = Fs_path root } :: acc)
                                rest)
                    | Fs_special Special_minimal ->
                        Error Intersection_platform_defaults
                    | Fs_special _ ->
                        Error
                          (Intersection_unsupported_path
                             "unsupported special permission path"))
              in
              go [] policy.fs_entries
          in
          (match
             ( normalize_policy (strip authority_policy0),
               normalize_policy (strip requested_policy0) )
           with
           | Error e, _ | _, Error e -> Error e
           | Ok authority_policy, Ok requested_policy ->
               let tmpdir_path = Fs_special Special_tmpdir in
               let temp_entries policy =
                 List.filter
                   (fun (e : file_system_sandbox_entry) ->
                     e.entry_path = tmpdir_path)
                   policy.fs_entries
               in
               let common_temp =
                 match
                   (temp_entries authority_policy, temp_entries requested_policy)
                 with
                 | [ left ], [ right ]
                   when access_can_write left.entry_access
                        && access_can_write right.entry_access
                        && not (fs_entry_skips_missing left)
                        && not (fs_entry_skips_missing right) ->
                     Ok (Some (fs_entry tmpdir_path left.entry_access))
                 | [], [] -> Ok None
                 | [ entry ], [] | [], [ entry ]
                   when access_can_write entry.entry_access
                        && not (fs_entry_skips_missing entry) ->
                     Ok None
                 | _ ->
                     Error
                       (Intersection_unsupported_path
                          ":tmpdir restrictions require executor-local \
                           bindings")
               in
               (match common_temp with
                | Error e -> Error e
                | Ok common_temp ->
                    let strip_tmp policy =
                      { policy with
                        fs_entries =
                          List.filter
                            (fun (e : file_system_sandbox_entry) ->
                              e.entry_path <> tmpdir_path)
                            policy.fs_entries }
                    in
                    let authority_policy = strip_tmp authority_policy in
                    let requested_policy = strip_tmp requested_policy in
                    let deny_matcher policy =
                      match
                        prepare_read_deny_matcher_with_behavior
                          Invalid_glob_return_error ctx policy
                      with
                      | Ok matcher -> Ok matcher
                      | Error message ->
                          Error (Intersection_unsupported_path message)
                    in
                    (match
                       (deny_matcher authority_policy, deny_matcher requested_policy)
                     with
                     | Error e, _ | _, Error e -> Error e
                     | Ok authority_denies, Ok requested_denies ->
                         let slash_tmp =
                           fs_entry (Fs_special Special_slash_tmp) Access_write
                         in
                         let shared_tmp =
                           ( List.mem slash_tmp authority_policy.fs_entries,
                             List.mem slash_tmp requested_policy.fs_entries )
                         in
                         let tmp_root =
                           if fst shared_tmp || snd shared_tmp then
                             match intersection_slash_tmp_root () with
                             | Ok root -> Some root
                             | Error _ -> None
                           else None
                         in
                         let literal_tmp =
                           Option.map
                             (fun root -> fs_entry (Fs_path root) Access_write)
                             tmp_root
                         in
                         let explicit_tmp = ref false in
                         let unrestricted_reads =
                           has_full_disk_read_access ctx authority_policy
                           && has_full_disk_read_access ctx requested_policy
                         in
                         let paths = ref [] in
                         let denies = ref [] in
                         let glob_depth = ref None in
                         let glob_depth_seen = ref false in
                         let metadata_sources = ref [] in
                         let entry_path (e : file_system_sandbox_entry) =
                           match e.entry_path with
                           | Fs_path path ->
                               Some (normalize_path (entry_path_native_string path))
                           | Fs_special Special_root -> Some "/"
                           | Fs_special (Special_tmpdir | Special_slash_tmp) ->
                               None
                           | Fs_special _ -> None
                           | Fs_glob_pattern _ -> None
                         in
                         let collect policy =
                           let full_read =
                             has_full_disk_read_access ctx policy
                           in
                           let policy =
                             match literal_tmp with
                             | Some literal ->
                                 if List.mem literal policy.fs_entries then
                                   explicit_tmp := true;
                                 { policy with
                                   fs_entries =
                                     List.map
                                       (fun e ->
                                         if e = slash_tmp then literal else e)
                                       policy.fs_entries }
                             | None -> policy
                           in
                           let rec go = function
                             | [] -> Ok policy
                             | (e : file_system_sandbox_entry) :: rest ->
                                 if
                                   e.entry_access = Access_deny
                                   && not (List.mem e !denies)
                                 then denies := e :: !denies;
                                 (match e.entry_path with
                                  | Fs_glob_pattern _ ->
                                      glob_depth :=
                                        Some
                                          (match !glob_depth with
                                           | None when not !glob_depth_seen ->
                                               policy.glob_scan_max_depth
                                           | Some (Some previous) -> (
                                               match policy.glob_scan_max_depth with
                                               | Some depth ->
                                                   Some (max previous depth)
                                               | None -> None)
                                           | _ -> None);
                                      glob_depth_seen := true
                                  | _ -> ());
                                 (match entry_path e with
                                  | None -> go rest
                                  | Some path ->
                                      if
                                        access_can_write e.entry_access
                                        && path_parent path <> None
                                      then
                                        List.iter
                                          (fun name ->
                                            let source = path_join path name in
                                            if
                                              not
                                                (can_write_path ctx policy
                                                   source)
                                            then begin
                                              if
                                                not
                                                  (List.mem source
                                                     !metadata_sources)
                                              then
                                                metadata_sources :=
                                                  source
                                                  :: !metadata_sources;
                                              paths := source :: !paths
                                            end)
                                          protected_metadata_path_names_full;
                                      let read = e.entry_access = Access_read in
                                      let metadata =
                                        read
                                        && intersection_is_metadata_name path
                                      in
                                      let source =
                                        metadata
                                        && (intersection_is_symlink path
                                            || (fs_entry_skips_missing e
                                                &&
                                                match path_parent path with
                                                | Some parent ->
                                                    can_read_path ctx policy
                                                      parent
                                                | None -> false))
                                      in
                                      let inherited =
                                        source || (metadata && full_read)
                                        || (read && unrestricted_reads)
                                      in
                                      if source then begin
                                        if
                                          not
                                            (List.mem path !metadata_sources)
                                        then
                                          metadata_sources :=
                                            path :: !metadata_sources
                                      end;
                                      let optional_allowed =
                                        inherited
                                        || (read
                                            && intersection_path_exists path
                                            &&
                                            match e.entry_path with
                                            | Fs_path _ -> true
                                            | _ -> false)
                                        || (e.entry_access = Access_read
                                            &&
                                            match path_parent path with
                                            | Some parent ->
                                                intersection_is_metadata_name
                                                  path
                                                && List.exists
                                                     (fun
                                                        (w :
                                                          file_system_sandbox_entry)
                                                       ->
                                                       access_can_write
                                                         w.entry_access
                                                       && entry_path w
                                                          = Some parent)
                                                     policy.fs_entries
                                            | None -> false)
                                      in
                                      if
                                        fs_entry_skips_missing e
                                        && not optional_allowed
                                      then
                                        Error
                                          (Intersection_unsupported_path
                                             "non-metadata optional \
                                              permissions")
                                      else begin
                                        paths := path :: !paths;
                                        go rest
                                      end)
                           in
                           go policy.fs_entries
                         in
                         (match
                            (collect authority_policy, collect requested_policy)
                          with
                          | Error e, _ | _, Error e -> Error e
                          | Ok authority_policy, Ok requested_policy ->
                              let sorted_paths =
                                List.sort_uniq
                                  (fun a b ->
                                    match compare (path_depth a) (path_depth b) with
                                    | 0 -> String.compare a b
                                    | c -> c)
                                  !paths
                              in
                              let sorted_denies =
                                List.sort
                                  (fun a b -> compare a.entry_path b.entry_path)
                                  !denies
                              in
                              let intersection =
                                ref
                                  { fs_kind = Fs_kind_restricted;
                                    glob_scan_max_depth =
                                      (match !glob_depth with
                                       | Some depth -> depth
                                       | None -> None);
                                    fs_entries = sorted_denies }
                              in
                              let intersection_denies =
                                match deny_matcher !intersection with
                                | Ok matcher -> matcher
                                | Error _ ->
                                    { denied_roots = []; deny_globs = [];
                                      invalid_pattern = true }
                              in
                              let effective policy matcher path =
                                if read_deny_matcher_matches matcher path then
                                  Access_deny
                                else if can_write_path ctx policy path then
                                  Access_write
                                else if can_read_path ctx policy path then
                                  Access_read
                                else Access_deny
                              in
                              let retained_writes = ref [] in
                              let failure = ref None in
                              List.iter
                                (fun path ->
                                  if !failure = None then begin
                                    let left =
                                      effective authority_policy
                                        authority_denies path
                                    in
                                    let right =
                                      effective requested_policy
                                        requested_denies path
                                    in
                                    let access = intersect_access left right in
                                    let current =
                                      effective !intersection
                                        intersection_denies path
                                    in
                                    let optional_metadata =
                                      List.exists
                                        (fun policy ->
                                          List.exists
                                            (fun
                                              (e : file_system_sandbox_entry) ->
                                              fs_entry_skips_missing e
                                              && entry_path e = Some path)
                                            policy.fs_entries)
                                        [ authority_policy; requested_policy ]
                                    in
                                    let required_restriction =
                                      List.exists
                                        (fun policy ->
                                          List.exists
                                            (fun
                                              (e : file_system_sandbox_entry) ->
                                              (not (fs_entry_skips_missing e))
                                              && not
                                                   (access_can_write
                                                      e.entry_access)
                                              && entry_path e = Some path)
                                            policy.fs_entries)
                                        [ authority_policy; requested_policy ]
                                    in
                                    let skip = ref false in
                                    if List.mem path !metadata_sources then begin
                                      (match path_parent path with
                                       | Some parent
                                         when List.mem parent
                                                !retained_writes ->
                                           ()
                                       | _ ->
                                           if
                                             not
                                               (List.mem path !boundaries)
                                           then
                                             boundaries :=
                                               path :: !boundaries);
                                      if
                                        (not required_restriction)
                                        && access_can_read current
                                        && access = Access_read
                                      then skip := true
                                      else if
                                        access = Access_read
                                        && not unrestricted_reads
                                        && intersection_is_symlink path
                                      then
                                        match intersection_canonicalize path with
                                        | Error err ->
                                            failure :=
                                              Some
                                                (Intersection_unsupported_path
                                                   err)
                                        | Ok target ->
                                            if
                                              (not
                                                 (access_can_read
                                                    (effective authority_policy
                                                       authority_denies target)))
                                              || not
                                                   (access_can_read
                                                      (effective
                                                         requested_policy
                                                         requested_denies
                                                         target))
                                            then
                                              failure :=
                                                Some
                                                  (Intersection_unsupported_path
                                                     ("metadata link escapes \
                                                       readable roots: "
                                                      ^ path))
                                    end;
                                    let keep_tmp =
                                      shared_tmp = (true, true)
                                      && access_can_write access
                                      && tmp_root = Some path
                                    in
                                    if
                                      (not !skip) && !failure = None
                                      && not
                                           (access = current && not keep_tmp
                                            && not required_restriction
                                            && ((not optional_metadata)
                                                || access = Access_deny
                                                || common_temp = None))
                                    then begin
                                      if
                                        access_can_write access
                                        && access <> current
                                      then
                                        retained_writes :=
                                          path :: !retained_writes;
                                      let entry_path_value =
                                        if
                                          path_parent path = None
                                          && path_starts_with cwd path
                                          && List.for_all
                                               (fun policy ->
                                                 List.exists
                                                   (fun
                                                     (e :
                                                       file_system_sandbox_entry)
                                                     ->
                                                     e.entry_path
                                                     = Fs_special Special_root)
                                                   policy.fs_entries)
                                               [ authority_policy;
                                                 requested_policy ]
                                        then Fs_special Special_root
                                        else Fs_path path
                                      in
                                      let entry =
                                        if
                                          optional_metadata
                                          && not required_restriction
                                          && access = Access_read
                                        then
                                          fs_entry_skip_missing
                                            entry_path_value access
                                        else fs_entry entry_path_value access
                                      in
                                      if
                                        not
                                          (List.mem entry
                                             !intersection.fs_entries)
                                      then
                                        intersection :=
                                          { !intersection with
                                            fs_entries =
                                              !intersection.fs_entries
                                              @ [ entry ] }
                                    end
                                  end)
                                sorted_paths;
                              (match !failure with
                               | Some e -> Error e
                               | None ->
                                   let entries = !intersection.fs_entries in
                                   let entries =
                                     if
                                       shared_tmp = (true, true)
                                       &&
                                       match (literal_tmp, tmp_root) with
                                       | Some literal, Some root ->
                                           root = "/tmp"
                                           && List.mem literal entries
                                       | _ -> false
                                     then
                                       match literal_tmp with
                                       | Some literal ->
                                           if !explicit_tmp then
                                             entries @ [ slash_tmp ]
                                           else
                                             List.map
                                               (fun e ->
                                                 if e = literal then slash_tmp
                                                 else e)
                                               entries
                                       | None -> entries
                                     else entries
                                   in
                                   let entries =
                                     if shared_defaults then
                                       entries @ [ minimal ]
                                     else entries
                                   in
                                   let entries =
                                     match common_temp with
                                     | Some temp -> entries @ [ temp ]
                                     | None -> entries
                                   in
                                   let entries =
                                     entries
                                     @ List.map
                                         (fun source ->
                                           fs_entry
                                             (Fs_special
                                                (Special_inherited_metadata
                                                   { source }))
                                             Access_deny)
                                         (List.sort_uniq String.compare
                                            !boundaries)
                                   in
                                   Ok
                                     (permission_profile_from_runtime_permissions
                                        { !intersection with
                                          fs_entries = entries }
                                        network))))))

(* items.rs / items/display.rs: TurnItem display text (subset with
   upstream wording for command/file-change/mcp summaries) *)
let turn_item_display kind fields =
  let get k = Option.value (J.opt_string fields k) ~default:"" in
  match kind with
  | "user_message" -> get "text"
  | "agent_message" -> get "text"
  | "plan" -> get "text"
  | "reasoning" -> get "summary"
  | "command_execution" ->
      let cmd = get "command" in
      let status = get "status" in
      if status = "" then cmd else cmd ^ " (" ^ status ^ ")"
  | "file_change" ->
      let path = get "path" in
      let change = get "kind" in
      if change = "" then path else change ^ " " ^ path
  | "mcp_tool_call" -> get "server" ^ "." ^ get "tool"
  | "web_search" -> "Web search: " ^ get "query"
  | "image_view" -> "View image: " ^ get "path"
  | "context_compaction" -> "Context compacted"
  | "entered_review_mode" -> "Entered review mode"
  | "exited_review_mode" -> "Exited review mode"
  | other -> other

(* error.rs CodexErr taxonomy: Display wording table (kind -> message
   prefix) + retryability classification *)
let codex_error_display kind detail =
  let prefix =
    match kind with
    | Err_context_window_exceeded -> "Context window exceeded"
    | Err_usage_limit_reached -> "Usage limit reached"
    | Err_server_overloaded -> "Server overloaded"
    | Err_cyber_policy -> "Cyber policy violation"
    | Err_connection_failed -> "Connection failed"
    | Err_response_stream_failed -> "Response stream failed"
    | Err_retry_limit_reached -> "Retry limit reached"
    | Err_sandbox -> "Sandbox error"
    | Err_other s -> s
  in
  if detail = "" then prefix else prefix ^ ": " ^ detail

let codex_error_is_retryable = function
  | Err_server_overloaded | Err_connection_failed
  | Err_response_stream_failed -> true
  | _ -> false
