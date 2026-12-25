(* Completeness deepening round 66 (appserver line, dispatch
   round 65): re-audit of the 14 blocked census entries plus the
   next wiring layer behind them.

   Blocked-arm audit (upstream 52baeae, cfg provenance checked
   per entry, including transitive module inclusion):
   - daemon windows backend (4): backend/mod.rs gates
     `#[cfg(windows)] pub(crate) mod windows`, and windows.rs
     includes windows_tests.rs under cfg(test); the test file
     itself carries no cfg, so the gate is purely transitive.
   - daemon prepare-install windows (2): prepare_install.rs
     gates `#[cfg(windows)] mod windows`
     (prepare_install_windows.rs), which includes
     prepare_install_windows_tests.rs under cfg(test); the
     junction test additionally repeats #[cfg(windows)], the
     publish-retry test relies on the transitive gate alone.
   - process-exec console exit (1): #[cfg(windows)] on the test.
   - managed preferences (1): #[cfg(target_os = "macos")] on the
     test; the loader only reads managed_preferences_base64
     under cfg(target_os = "macos") (config loader layer_io),
     so the injected layer is inert elsewhere.
   - feedback sandbox log (1): #[cfg(target_os = "windows")] on
     the test and on windows_sandbox_log_attachment itself; the
     not-windows arm returns None unconditionally.
   - permission validation before provisioning (5: parent + 4
     test_case rows): #[cfg(target_os = "windows")] on the fn.
   All fourteen stay Blocked: no entry is convertible on this
   host and none is fake-converted.  The verdict registry
   basis strings are corrected per arm (the prepare-install
   pair previously carried the daemon job/handle wording).

   Wiring layer: five production arms answered an unconditional
   empty success while their decision cores sat unwired
   (skills/config/write, modelProvider/config/write,
   modelProvider/default/set, account/logout,
   thread/approveGuardianDeniedAction).  Their fail-closed
   decisions are transcribed here and wired in
   codex_processors.ml; negative probes are resident in
   codex_selftest.ml.  ococ overlap: none (no app-server
   skills-config, provider-write, account-logout or guardian
   approval surface in ococ); registered only. *)

let transcribed_modules =
  [
    "app-server-daemon/src/backend/windows_tests.rs";
    "app-server-daemon/src/prepare_install_windows_tests.rs";
    "app-server/src/request_processors/process_exec_processor_tests.rs";
    "app-server/src/config_manager_service_tests.rs";
    "app-server/src/request_processors/feedback_processor.rs";
    "app-server/tests/suite/v2/windows_sandbox_setup.rs";
    "app-server/src/request_processors/catalog_processor.rs";
    "app-server/src/config_manager_service_provider_write.rs";
    "app-server/src/config_manager_service_model_providers.rs";
    "app-server/src/request_processors/account_processor.rs";
    "app-server/src/request_processors/thread_processor.rs";
  ]

(* ---- blocked-arm registry (14, native hosts only) ---- *)

type blocked_arm = {
  file : string;
  name : string;
  host : string; (* "windows" | "macos" *)
  cfg_gate : string;
  rescan : string;
}

let blocked_arms =
  [
    {
      file = "app-server-daemon/src/backend/windows_tests.rs";
      name = "captured_stdio_closes_while_child_is_alive";
      host = "windows";
      cfg_gate = "transitive: backend/mod.rs cfg(windows) mod windows";
      rescan = "windows host: captured stdio pipes close at launcher exit \
                while the detached child lives";
    };
    {
      file = "app-server-daemon/src/backend/windows_tests.rs";
      name = "detached_launch_preflight_allows_residual_job";
      host = "windows";
      cfg_gate = "transitive: backend/mod.rs cfg(windows) mod windows";
      rescan = "windows host: residual outer job retained, breakaway \
                inner job left";
    };
    {
      file = "app-server-daemon/src/backend/windows_tests.rs";
      name = "detached_launch_preflight_rejects_restrictive_job";
      host = "windows";
      cfg_gate = "transitive: backend/mod.rs cfg(windows) mod windows";
      rescan = "windows host: restrictive job classified \
                DetachedLaunchRestricted with telemetry tags";
    };
    {
      file = "app-server-daemon/src/backend/windows_tests.rs";
      name = "identity_queries_do_not_require_termination_access";
      host = "windows";
      cfg_gate = "transitive: backend/mod.rs cfg(windows) mod windows";
      rescan = "windows host: query handle lacks TERMINATE access";
    };
    {
      file = "app-server-daemon/src/prepare_install_windows_tests.rs";
      name =
        "daemon_junction_can_be_created_retargeted_and_replaced_without_cli_links";
      host = "windows";
      cfg_gate =
        "transitive cfg(windows) mod windows + cfg(windows) on the test";
      rescan = "windows host: junction create/retarget/replace against a \
                real reparse point, no standalone CLI links";
    };
    {
      file = "app-server-daemon/src/prepare_install_windows_tests.rs";
      name = "publishing_release_retries_transient_access_denied";
      host = "windows";
      cfg_gate = "transitive: prepare_install.rs cfg(windows) mod windows";
      rescan = "windows host: publish rename retries sharing-violation \
                access denied (50ms, up to 100 retries)";
    };
    {
      file =
        "app-server/src/request_processors/process_exec_processor_tests.rs";
      name = "windows_terminal_reports_exit_before_closing_the_console";
      host = "windows";
      cfg_gate = "cfg(windows) on the test";
      rescan = "windows host: ConPTY descendant holds the console past \
                root exit; exit delivered before close";
    };
    {
      file = "app-server/src/config_manager_service_tests.rs";
      name =
        "write_value_succeeds_when_managed_preferences_expand_home_directory_paths";
      host = "macos";
      cfg_gate = "cfg(target_os = \"macos\") on the test and loader layer";
      rescan = "macOS host: MDM managed-preferences layer with \
                home-relative writable roots";
    };
    {
      file = "app-server/src/request_processors/feedback_processor.rs";
      name = "windows_sandbox_log_attachment_uses_current_log";
      host = "windows";
      cfg_gate = "cfg(target_os = \"windows\") on the test and the helper";
      rescan = "windows host: current sandbox log present under \
                codex_home/.sandbox";
    };
    {
      file = "app-server/tests/suite/v2/windows_sandbox_setup.rs";
      name = "setup_validates_permissions_before_provisioning";
      host = "windows";
      cfg_gate = "cfg(target_os = \"windows\") on the test fn";
      rescan = "windows host: registered-core service family with each \
                permission profile class";
    };
    {
      file = "app-server/tests/suite/v2/windows_sandbox_setup.rs";
      name =
        "setup_validates_permissions_before_provisioning::full access reaches the service";
      host = "windows";
      cfg_gate = "cfg(target_os = \"windows\") on the test fn";
      rescan = "windows host: full access reaches the service";
    };
    {
      file = "app-server/tests/suite/v2/windows_sandbox_setup.rs";
      name =
        "setup_validates_permissions_before_provisioning::legacy full access skips the service and reaches shared setup";
      host = "windows";
      cfg_gate = "cfg(target_os = \"windows\") on the test fn";
      rescan = "windows host: legacy full access skips the service";
    };
    {
      file = "app-server/tests/suite/v2/windows_sandbox_setup.rs";
      name =
        "setup_validates_permissions_before_provisioning::supported restricted permissions reach the service";
      host = "windows";
      cfg_gate = "cfg(target_os = \"windows\") on the test fn";
      rescan = "windows host: supported restricted permissions reach the \
                service";
    };
    {
      file = "app-server/tests/suite/v2/windows_sandbox_setup.rs";
      name =
        "setup_validates_permissions_before_provisioning::unsupported restricted permissions fail before the service";
      host = "windows";
      cfg_gate = "cfg(target_os = \"windows\") on the test fn";
      rescan = "windows host: unsupported restricted permissions fail \
                before the service";
    };
  ]

let blocked_count = List.length blocked_arms

let blocked_windows_count =
  List.length (List.filter (fun arm -> arm.host = "windows") blocked_arms)

let blocked_macos_count =
  List.length (List.filter (fun arm -> arm.host = "macos") blocked_arms)

(* ---- skills/config/write (catalog_processor.rs) ----
   Exactly one selector: an absolute path or a non-blank name
   (the name is trimmed before persisting).  Both or neither,
   or a blank name, rejects invalid_params (-32602) with the
   upstream wording; a relative path never reaches the
   processor upstream (AbsolutePathBuf deserialization without
   a guard base) and rejects -32600 "Invalid request: ...".
   Persisting follows core config/edit.rs set_skill_config:
   enabled=true removes the matching [[skills.config]] entry
   (and the table when it empties), enabled=false upserts the
   entry with enabled=false.  Response echoes effectiveEnabled;
   a write failure is internal "failed to update skill
   settings: {err}". *)

type skill_selector = Skill_path of string | Skill_name of string

let skills_config_write_error =
  "skills/config/write requires exactly one of path or name"

let trim = String.trim

let skill_selector ~path ~name =
  match (path, name) with
  | Some path, None ->
      if String.length path > 0 && path.[0] = '/' then
        Ok (Skill_path path)
      else
        Error
          ( -32600,
            "Invalid request: AbsolutePathBuf deserialized without a \
             base path" )
  | None, Some name ->
      let name = trim name in
      if name = "" then Error (-32602, skills_config_write_error)
      else Ok (Skill_name name)
  | _ -> Error (-32602, skills_config_write_error)

(* entries are (selector_key, selector_value) pairs *)
let skill_entries_after_write entries selector ~enabled =
  let key, value =
    match selector with
    | Skill_path path -> ("path", path)
    | Skill_name name -> ("name", name)
  in
  let kept =
    List.filter (fun (k, v) -> not (k = key && v = value)) entries
  in
  if enabled then kept else kept @ [ (key, value) ]

(* ---- model provider writes ----
   Built-in ids (model-provider-info built_in_model_providers)
   and the legacy ollama-chat id, which a custom gateway may
   not claim.  Reserved display names select built-in auth and
   are refused for custom providers. *)

let builtin_provider_ids =
  [
    "openai";
    "amazon-bedrock";
    "amazon-bedrock-runtime";
    "gcp";
    "ollama";
    "lmstudio";
  ]

let legacy_ollama_chat_provider_id = "ollama-chat"

let reserved_provider_names =
  [ "OpenAI"; "Amazon Bedrock"; "Amazon Bedrock Runtime";
    "Google Cloud Vertex AI" ]

let provider_display_name = function
  | "openai" -> "OpenAI"
  | "amazon-bedrock" -> "Amazon Bedrock Mantle"
  | "amazon-bedrock-runtime" -> "Amazon Bedrock Runtime"
  | "gcp" -> "Google Cloud Vertex AI"
  | "ollama" -> "Ollama"
  | "lmstudio" -> "LM Studio"
  | id -> id

(* valid_endpoint: http(s) URL with a host and no credentials,
   query or fragment. *)
let valid_endpoint url =
  let scheme_len =
    if String.length url > 7 && String.sub url 0 7 = "http://"
    then Some 7
    else if String.length url > 8 && String.sub url 0 8 = "https://"
    then Some 8
    else None
  in
  match scheme_len with
  | None -> false
  | Some offset ->
      let rest = String.sub url offset (String.length url - offset) in
      let authority =
        match String.index_opt rest '/' with
        | Some i -> String.sub rest 0 i
        | None -> rest
      in
      authority <> ""
      && (not (String.contains authority '@'))
      && (not (String.contains url '?'))
      && (not (String.contains url '#'))
      && (not (String.contains url ' '))

let valid_env_key key =
  let key = trim key in
  String.length key > 0
  && (let c = key.[0] in
      c = '_' || (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z'))
  && String.for_all
       (fun c ->
         c = '_'
         || (c >= 'a' && c <= 'z')
         || (c >= 'A' && c <= 'Z')
         || (c >= '0' && c <= '9'))
       key

(* allocate_custom_id: slug of the name, "-2", "-3", ... while
   taken or the legacy id. *)
let allocate_custom_id name ~is_taken =
  let parts =
    String.split_on_char '-' name
    |> List.concat_map (fun part ->
           String.split_on_char ' ' part)
    |> List.map (fun part ->
           String.map
             (fun c ->
               if
                 (c >= 'a' && c <= 'z')
                 || (c >= 'A' && c <= 'Z')
                 || (c >= '0' && c <= '9')
               then Char.lowercase_ascii c
               else '-')
             part)
    |> List.concat_map (String.split_on_char '-')
    |> List.filter (fun part -> part <> "")
  in
  let stem =
    match parts with [] -> "custom" | _ -> String.concat "-" parts
  in
  let rec go id suffix =
    if id = legacy_ollama_chat_provider_id || is_taken id then
      go (Printf.sprintf "%s-%d" stem suffix) (suffix + 1)
    else id
  in
  go stem 2

(* requirements gate (config model_provider_requirements):
   allowed_model_providers absent allows all; empty allows
   none; a pinned model_provider or an id outside the list is
   refused.  Returns the refusal message, if any. *)
let provider_requirements_refusal ~allowed ~pinned ~provider_id =
  match allowed with
  | None -> None
  | Some [] ->
      Some
        "No inference provider is permitted because \
         allowed_model_providers is empty in requirements.toml."
  | Some ids ->
      if
        (match pinned with
        | Some pin -> pin <> provider_id
        | None -> false)
        || not (List.mem provider_id ids)
      then
        Some
          (Printf.sprintf
             "Model provider '%s' is not permitted by requirements.toml."
             provider_id)
      else None

(* ---- account/logout (account_processor.rs logout_common) ----
   Workload identity is host-owned: any marker env var present
   (federation rule id, identity token file/source, SPIFFE
   audience/id; an ambient SPIFFE socket alone does not count)
   refuses logout with the host-owned wording and clears
   nothing.  Otherwise stored credentials are removed, the
   external-auth bridge is cleared, a bedrock default provider
   selection is cleared, and account/updated (reason null,
   planType null, authMode after logout) follows the response. *)

let workload_identity_marker_env_vars =
  [
    "OPENAI_FEDERATION_RULE_ID";
    "OPENAI_IDENTITY_TOKEN_FILE";
    "OPENAI_IDENTITY_TOKEN_SOURCE";
    "OPENAI_SPIFFE_AUDIENCE";
    "OPENAI_SPIFFE_ID";
  ]

let logout_host_owned_error =
  "Configured external authentication is owned by the app-server host \
   and cannot be changed through account RPCs."

let logout_refused ~marker_present = marker_present

let logout_clears_bedrock_default provider_id =
  provider_id = "amazon-bedrock"
  || provider_id = "amazon-bedrock-runtime"

(* ---- thread/approveGuardianDeniedAction ----
   The event is decoded as a GuardianAssessmentEvent before
   the thread is loaded: id and status and action are
   required, status is snake_case, action is tagged by type.
   A malformed event rejects invalid_request "invalid Guardian
   denial event: {err}"; an unknown thread rejects
   "thread not found: {id}"; direct input to a multi-agent v2
   sub-agent rejects with the thread_input wording. *)

let guardian_statuses =
  [ "in_progress"; "approved"; "denied"; "timed_out"; "aborted" ]

let guardian_action_types =
  [
    "command";
    "execve";
    "write_stdin";
    "apply_patch";
    "network_access";
    "mcp_tool_call";
    "request_permissions";
  ]

let guardian_command_sources = [ "shell"; "unified_exec" ]

let direct_input_subagent_error =
  "direct app-server input is not allowed for multi-agent v2 sub-agents"
