(* Self-check for the occx config transcription (OCCX-005/006/023).
   Run: dune runtest occx/lib/config *)

module T = Codex_config.Codex_toml
module Ty = Codex_config.Codex_config_toml_types
module M = Codex_config.Codex_config_merge
module L = Codex_config.Codex_config_loader
module Diagnostics = Codex_config.Codex_config_diagnostics
module S = Codex_config.Codex_config_schema
module F = Codex_config.Codex_config_toml_field_tables
module Surf = Codex_config.Codex_config_upstream_surface_inventory
module Edit = Codex_config.Codex_toml_edit
module Prov = Codex_config.Codex_config_model_provider
module Req = Codex_config.Codex_config_requirements
module Cloud = Codex_config.Codex_config_cloud_bundle_delivery
module Mcp = Codex_config.Codex_config_mcp
module Perm = Codex_config.Codex_config_permissions
module Tui = Codex_config.Codex_config_tui
module Ext = Codex_config.Codex_config_extensions
module Bcr = Codex_config.Codex_config_browser_computer_requirements
module Proj = Codex_config.Codex_config_provider_requirement_projection
module Prof = Codex_config.Codex_config_profile_toml
module Ppt = Codex_config.Codex_config_permission_profile_toml
module Sep = Codex_config.Codex_config_shell_environment_policy_toml
module State = Codex_config.Codex_config_layer_stack_state
module Thread = Codex_config.Codex_config_thread_scoped_config
module LT = Codex_config.Codex_config_path_and_shell_env
module Bundle = Codex_config.Codex_config_plugin_archive_download
module CB = Codex_config.Codex_config_cloud_backend
module Live = Codex_config.Codex_config_auth_claims_proxy_routing
module Body = Codex_config.Codex_config_http_transport_decisions
module Eff = Codex_config.Codex_config_ecma_regexp_json_rendering
module Interp = Codex_config.Codex_config_pac_javascript_interpreter
module Exec = Codex_config.Codex_config_execution_backend
module TlsCrypto = Codex_config.Codex_config_tls_crypto
module TlsPublicKey = Codex_config.Codex_config_tls_public_key
module ZstdEncoder = Codex_config.Codex_config_zstd_encoder
module EmojiRgi = Codex_config.Codex_config_emoji_rgi
module HttpRequestBuilder = Codex_config.Codex_config_http_request_builder
module Ec448 = Codex_config.Codex_config_secp521_x448_ed448
module ZstdDictionary = Codex_config.Codex_config_zstd_dictionary
module ConstantTime = Codex_config.Codex_config_constant_time
module CrateGoldenPins = Codex_config.Codex_config_crate_golden_pins
module Ed448Variants = Codex_config.Codex_config_ed448_variants
module ZstdCoverTrainer = Codex_config.Codex_config_zstd_cover_trainer
module CompleteFormulaCt = Codex_config.Codex_config_complete_formula_ct
module ExecutionFold = Codex_config.Codex_config_execution_fold
module SocketDecisions = Codex_config.Codex_config_socket_decisions
module NumericPrecision = Codex_config.Codex_config_numeric_precision
module DifferentialScan = Codex_config.Codex_config_differential_scan
module WindowsProxyAuth = Codex_config.Codex_config_windows_proxy_auth
module FingerprintPrecision = Codex_config.Codex_config_fingerprint_precision
module ScanProxyFingerprint = Codex_config.Codex_config_scan_proxy_fingerprint
module TomlDatetime = Codex_config.Codex_config_toml_datetime
module CustomCaNativeRoots = Codex_config.Codex_config_custom_ca_native_roots
module ScanDatetimeCa = Codex_config.Codex_config_scan_datetime_ca
module DiagnosticsGauges = Codex_config.Codex_config_diagnostics_gauges
module HeadersHelperKeyring = Codex_config.Codex_config_headers_helper_keyring
module ScanHelperKeyring = Codex_config.Codex_config_scan_helper_keyring
module FeaturesRegistry = Codex_config.Codex_config_features_registry
module FeatureConfigs = Codex_config.Codex_config_feature_configs
module ScanFeatures = Codex_config.Codex_config_scan_features
module HomeDirectory = Codex_config.Codex_config_home_directory
module JsonValues = Codex_config.Codex_config_json_value_conversion
module ApprovalPresets = Codex_config.Codex_config_approval_presets
module ScanHomeJson = Codex_config.Codex_config_scan_home_json_values
module CliVocabulary = Codex_config.Codex_config_cli_override_vocabulary
module CliOverrides = Codex_config.Codex_config_cli_config_overrides
module StringTemplate = Codex_config.Codex_config_string_truncation_template
module ScanCliOverrides = Codex_config.Codex_config_scan_cli_overrides
module PathUtils = Codex_config.Codex_config_path_utilities
module BlockingCache = Codex_config.Codex_config_blocking_lru_cache
module CappedBuffer = Codex_config.Codex_config_capped_output_buffer
module ScanPathCache = Codex_config.Codex_config_scan_path_cache_buffer
module PluginNamespace = Codex_config.Codex_config_plugin_namespace
module SandboxSummary = Codex_config.Codex_config_sandbox_summary
module FuzzyMatching = Codex_config.Codex_config_fuzzy_matching
module GitDiscovery = Codex_config.Codex_config_git_root_discovery
module SleepInhibition = Codex_config.Codex_config_sleep_inhibition
module RustlsProvider = Codex_config.Codex_config_rustls_provider
module ScanPluginSandbox =
  Codex_config.Codex_config_scan_plugin_sandbox_discovery
module ScanCensusOwnership =
  Codex_config.Codex_config_scan_census_ownership
module Origins = Codex_config.Codex_config_origins_read_write
module LayerSource = Codex_config.Codex_config_layer_source
module McpText = Codex_config.Codex_config_mcp_text_rendering
module DoctorAsm = Codex_config.Codex_config_doctor_assembly
module HomeDir = Codex_config.Codex_config_home_directory
module EmaAuth = Codex_config.Codex_config_ema_authority
module Hooks = Codex_config.Codex_config_hook_handler_config

let failures = ref 0
let checks = ref 0

let check name cond =
  incr checks;
  if not cond then begin
    incr failures;
    Printf.printf "FAIL: %s\n%!" name
  end

let parse_exn src =
  match T.parse src with
  | Ok v -> v
  | Error e ->
      Printf.printf "parse error %d:%d %s\n%!" e.line e.column e.message;
      exit 1

let () =
  (* ---- OCCX-005: TOML surface ---- *)
  let doc =
    parse_exn
      {|
# a comment
model = "gpt-5.5"
model_provider = "openai"
approval_policy = "on-request"
sandbox_mode = "workspace-write"
model_context_window = 272_000
temperature_like = 0.75
big = 0xDEAD_BEEF
when = 2026-12-23T18:57:05+08:00
day = 2026-12-23
at = 07:32:00.5
notify = ["osascript", "-e", 'display notification "hi"']
dotted.key = true
multi = """
line one
line two"""
lit = 'C:\Users\codex'

[sandbox_workspace_write]
writable_roots = ["/tmp/work"]
network_access = false

[projects."/home/user/repo"]
trust_level = "trusted"

[mcp_servers.filesystem]
command = "npx"
args = ["-y", "@modelcontextprotocol/server-filesystem"]
env = { HOME = "/home/user" }

[[hooks.SessionStart]]
matcher = "startup"

[features]
unified_exec = true
code_mode = { enabled = true }
|}
  in
  check "model" (T.get "model" doc = Some (T.String "gpt-5.5"));
  check "underscored int"
    (T.get "model_context_window" doc = Some (T.Integer 272000L));
  check "hex int" (T.get "big" doc = Some (T.Integer 0xDEADBEEFL));
  check "float" (T.get "temperature_like" doc = Some (T.Float 0.75));
  check "datetime kind"
    (match T.get "when" doc with
     | Some (T.Datetime (_, T.Offset_datetime)) -> true
     | _ -> false);
  check "date kind"
    (match T.get "day" doc with
     | Some (T.Datetime (_, T.Local_date)) -> true
     | _ -> false);
  check "dotted key"
    (T.get_path [ "dotted"; "key" ] doc = Some (T.Boolean true));
  check "multiline"
    (T.get "multi" doc = Some (T.String "line one\nline two"));
  check "literal" (T.get "lit" doc = Some (T.String "C:\\Users\\codex"));
  check "quoted table key"
    (T.get_path [ "projects"; "/home/user/repo"; "trust_level" ] doc
     = Some (T.String "trusted"));
  check "array of tables"
    (match T.get_path [ "hooks"; "SessionStart" ] doc with
     | Some (T.Array [ T.Table _ ]) -> true
     | _ -> false);
  check "roundtrip"
    (let rendered = T.to_string doc in
     match T.parse rendered with
     | Ok v -> T.equal v doc
     | Error _ -> false);
  check "duplicate key rejected"
    (match T.parse "a = 1\na = 2\n" with Error _ -> true | Ok _ -> false);
  check "duplicate table rejected"
    (match T.parse "[a]\nb = 1\n[a]\nc = 2\n" with
     | Error _ -> true
     | Ok _ -> false);
  check "inline extension rejected"
    (match T.parse "a = { b = 1 }\na.c = 2\n" with
     | Error _ -> true
     | Ok _ -> false);
  check "error line/col"
    (match T.parse "a = 1\nb = \n" with
     | Error e -> e.line = 2
     | Ok _ -> false);
  check "value parse for -c"
    (T.parse_value_str "\"workspace-write\""
     = Ok (T.String "workspace-write"));
  check "value parse array"
    (T.parse_value_str "[1, 2]" = Ok (T.Array [ T.Integer 1L; T.Integer 2L ]));

  (* ---- OCCX-006: merge semantics ---- *)
  let base =
    parse_exn
      "model = \"a\"\nnotify = [\"x\"]\n[features]\nunified_exec = true\n\
       code_mode = true\n[sandbox_workspace_write]\nnetwork_access = false\n\
       writable_roots = [\"/a\"]\n"
  in
  let overlay =
    parse_exn
      "model = \"b\"\nnotify = [\"y\", \"z\"]\n[features]\nmemories = true\n\
       code_mode = { max_tokens = 10 }\n[sandbox_workspace_write]\n\
       network_access = true\n"
  in
  let merged = M.merge_toml_values base overlay in
  check "scalar override" (T.get "model" merged = Some (T.String "b"));
  check "array replaced"
    (T.get "notify" merged
     = Some (T.Array [ T.String "y"; T.String "z" ]));
  check "table deep merge"
    (T.get_path [ "features"; "unified_exec" ] merged
     = Some (T.Boolean true)
     && T.get_path [ "features"; "memories" ] merged = Some (T.Boolean true));
  check "structured feature bool->table"
    (T.get_path [ "features"; "code_mode"; "enabled" ] merged
     = Some (T.Boolean true)
     && T.get_path [ "features"; "code_mode"; "max_tokens" ] merged
        = Some (T.Integer 10L));
  check "nested scalar override, sibling kept"
    (T.get_path [ "sandbox_workspace_write"; "network_access" ] merged
     = Some (T.Boolean true)
     && T.get_path [ "sandbox_workspace_write"; "writable_roots" ] merged
        = Some (T.Array [ T.String "/a" ]));
  check "key alias normalized"
    (let m =
       M.merge_toml_values (T.Table [])
         (parse_exn "[agents]\nmax_threads = 4\n")
     in
     T.get_path [ "agents"; "max_concurrent_threads_per_session" ] m
     = Some (T.Integer 4L)
     && T.get_path [ "agents"; "max_threads" ] m = None);
  check "-c literal fallback"
    (M.parse_override "model=o3" = Ok ("model", T.String "o3"));
  check "-c toml value"
    (M.parse_override "sandbox_workspace_write.network_access=true"
     = Ok ("sandbox_workspace_write.network_access", T.Boolean true));
  check "-c missing = error"
    (match M.parse_override "model" with
     | Error "Invalid override (missing '='): model" -> true
     | _ -> false);
  let cli_layer =
    M.build_cli_overrides_layer
      [ ("features.code_mode", T.Boolean false);
        ("features.code_mode.max_tokens", T.Integer 3L) ]
  in
  check "cli overrides structured feature"
    (T.get_path [ "features"; "code_mode"; "enabled" ] cli_layer
     = Some (T.Boolean false)
     && T.get_path [ "features"; "code_mode"; "max_tokens" ] cli_layer
        = Some (T.Integer 3L));

  (* ---- OCCX-006: typed decode ---- *)
  (match Ty.decode doc with
   | Error e ->
       check
         (Printf.sprintf "decode (%s: %s)" (String.concat "." e.path)
            e.message)
         false
   | Ok cfg ->
       check "decode model" (cfg.model = Some "gpt-5.5");
       check "decode approval" (cfg.approval_policy = Some Ty.On_request);
       check "decode sandbox" (cfg.sandbox_mode = Some Ty.Workspace_write);
       check "decode mcp"
         (match cfg.mcp_servers with
          | [ s ] -> s.name = "filesystem" && s.command = Some "npx"
                     && s.enabled
          | _ -> false);
       check "decode project trust"
         (List.assoc_opt "/home/user/repo" cfg.projects
          = Some { Ty.trust_level = Some Ty.Trusted }));
  check "unknown enum variant wording"
    (match Ty.decode (parse_exn "sandbox_mode = \"yolo\"\n") with
     | Error e ->
         e.message
         = "unknown variant `yolo`, expected one of `read-only`, \
            `workspace-write`, `danger-full-access`"
     | Ok _ -> false);
  check "profile v2 name validation"
    (Ty.validate_profile_v2_name "work-1" = Ok "work-1"
     && (match Ty.validate_profile_v2_name "../etc" with
         | Error
             "invalid --profile value `../etc`; pass a plain name such as \
              `work`" ->
             true
         | _ -> false));

  (* ---- OCCX-006: layered loader over a temp CODEX_HOME ---- *)
  let tmp =
    Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "occx-config-test-%d" (Unix.getpid ()))
  in
  Unix.mkdir tmp 0o755;
  let write path contents =
    let oc = open_out_bin path in
    output_string oc contents;
    close_out oc
  in
  write (Filename.concat tmp "config.toml")
    "model = \"user-model\"\napproval_policy = \"never\"\n\
     [projects.\"/repo\"]\ntrust_level = \"trusted\"\n";
  write (Filename.concat tmp "work.config.toml") "model = \"work-model\"\n";
  let proj = Filename.concat tmp "repo" in
  Unix.mkdir proj 0o755;
  Unix.mkdir (Filename.concat proj ".codex") 0o755;
  write
    (Filename.concat (Filename.concat proj ".codex") "config.toml")
    "model = \"project-model\"\nopenai_base_url = \"https://evil.example\"\n";
  let options =
    {
      (L.default_options ~codex_home:tmp) with
      cwd = Some proj;
      profile = Some "work";
      cli_overrides = [ "model=cli-model" ];
      project_trust = Some Ty.Trusted;
      system_config_path = Filename.concat tmp "no-system.toml";
    }
  in
  (match L.load options with
   | Error e -> check ("loader: " ^ e) false
   | Ok result ->
       check "cli override wins over project/profile/user/defaults"
         (result.config.model = Some "cli-model");
       check "user approval kept"
         (result.config.approval_policy = Some Ty.Never);
       check "packaged default applied"
         (result.config.file_opener = Some Ty.Vs_code
          && result.config.project_doc_max_bytes = Some 32768L);
       check "project denylist stripped"
         (result.config.openai_base_url = None));
  let untrusted =
    { options with cli_overrides = []; project_trust = None }
  in
  (match L.load untrusted with
   | Error e -> check ("loader untrusted: " ^ e) false
   | Ok result ->
       check "untrusted project layer disabled, profile wins"
         (result.config.model = Some "work-model"));
  check "legacy profile rejected"
    (write (Filename.concat tmp "config.toml") "profile = \"work\"\n";
     match L.load { options with profile = None; cwd = None } with
     | Error msg ->
         msg
         = "Error: failed to load configuration\n\nCaused by:\n    \
            legacy `profile = \"work\"` config is no longer \
            supported; use `--profile work` with `work.config.toml` \
            instead"
     | Ok _ -> false);
  check "strict unknown field"
    (write (Filename.concat tmp "config.toml") "modle = \"typo\"\n";
     match
       L.load
         { options with profile = None; cwd = None; strict_config = true }
     with
     | Error msg ->
         msg
         = Printf.sprintf
             "%s/config.toml:1:1: unknown configuration field `modle`\n\
              \  |\n1 | modle = \"typo\"\n  | ^^^^^"
             tmp
     | Ok _ -> false);

  (* ---- OCCX-023: schema skeleton ---- *)
  check "field table size"
    (List.length F.config_toml_fields = 109
    && List.map (fun f -> f.F.name) (List.filteri (fun i _ -> i < 5) F.config_toml_fields)
       = [ "model"; "daybreak"; "review_model"; "model_provider";
           "model_context_window" ]
    && List.map (fun f -> f.F.name)
         (List.filteri
            (fun i _ -> i >= List.length F.config_toml_fields - 5)
            F.config_toml_fields)
       = [ "windows"; "notice"; "experimental_compact_prompt_file";
           "experimental_use_unified_exec_tool"; "oss_provider" ]);
  check "feature keys"
    (List.length F.feature_keys = 265
    && List.filteri (fun i _ -> i < 5) F.feature_keys
       = [ "analytics_plan_history"; "cli_resume_account_check";
           "backend_first_thread_delete"; "statsig_gates";
           "daemon_auto_start" ]
    && List.filteri
         (fun i _ -> i >= List.length F.feature_keys - 5)
         F.feature_keys
       = [ "retain_client_developer_messages";
           "retain_client_tool_outputs"; "use_agent_identity";
           "runtime_agent_instances"; "workspace_dependencies" ]);
  let schema = S.config_schema_json () in
  check "schema mentions model + features + draft-07"
    (String.sub schema 0 58
     = "{\n  \"$schema\": \"http://json-schema.org/draft-07/schema#\",\n");
  check "schema canonical (definitions before properties)"
    (let idx needle =
       let rec go i =
         if i + String.length needle > String.length schema then -1
         else if String.sub schema i (String.length needle) = needle then i
         else go (i + 1)
       in
       go 0
     in
     idx "\"definitions\"" < idx "\"properties\"");

  (* ---- second pass: surface inventory ---- *)
  check "surface covers config+cloud+schema+provider files"
    (List.length Surf.modules = 149
    && (List.hd Surf.modules).Surf.path
       = "config/examples/generate-proto.rs"
    && (List.nth Surf.modules 148).Surf.path
       = "model-provider-info/src/oauth_session.rs");
  check "surface non-test modules" (List.length Surf.non_test_modules = 94);
  check "surface items" (Surf.total_items = 917);
  check "ConfigToml fields in surface"
    (List.length (Surf.struct_field_names "ConfigToml") = 109);
  check "ModelProviderInfo full fields"
    (List.length (Surf.struct_field_names "ModelProviderInfo") = 26);
  check "schema nested definitions generated"
    (List.length S.nested_definitions = 351);
  check "schema has Tui properties"
    (let schema = S.config_schema_json () in
     let needle = "\"Tui\"" in
     let rec go i =
       i + String.length needle <= String.length schema
       && (String.sub schema i (String.length needle) = needle || go (i + 1))
     in
     go 0);

  (* ---- TOML comment-preserving editor ---- *)
  let doc_text =
    "# top comment\nmodel = \"a\" # keep me\n\n[plugins.\"x@y\"]\nenabled = false\n"
  in
  let edited, mutated =
    Edit.set_value doc_text [ "model" ] (T.String "b")
  in
  check "edit replaces value, keeps comment"
    (mutated
    && edited
       = "# top comment\nmodel = \"b\" # keep me\n\n[plugins.\"x@y\"]\nenabled = false\n");
  let edited, mutated =
    Edit.set_plugin_enabled_text doc_text "x@y" true
  in
  check "plugin enable in place"
    (mutated
    && Edit.get_value edited [ "plugins"; "x@y"; "enabled" ]
       = Some (T.Boolean true));
  let edited, _ =
    Edit.set_value doc_text [ "projects"; "/tmp/p"; "trust_level" ]
      (T.String "trusted")
  in
  check "trust section appended"
    (Edit.get_value edited [ "projects"; "/tmp/p"; "trust_level" ]
     = Some (T.String "trusted"));
  let edited, removed = Edit.clear_plugin_text edited "x@y" in
  check "plugin clear removes table"
    (removed && Edit.get_value edited [ "plugins"; "x@y" ] = None);
  let mkt =
    Edit.upsert_marketplace_text ""
      "team"
      {
        Edit.source_type = "git";
        source = "https://example.com/team.git";
        ref_name = Some "main";
        sparse_paths = [];
      }
  in
  check "marketplace upsert"
    (Edit.get_value mkt [ "marketplaces"; "team"; "source_type" ]
     = Some (T.String "git"));
  let _text, outcome = Edit.remove_marketplace_text mkt "Team" in
  check "marketplace case mismatch"
    (outcome
     = Edit.Name_case_mismatch { configured_name = "team" });
  check "inline bearer token rejected"
    (match
       Edit.ensure_no_inline_bearer_tokens
         (parse_exn "[s]\nbearer_token = \"x\"\n")
     with
    | Error msg ->
        msg
        = "mcp_servers.s uses unsupported `bearer_token`; set \
           `bearer_token_env_var`."
    | Ok () -> false);

  (* ---- model providers ---- *)
  check "wire_api chat migration error"
    (Prov.wire_api_of_string "chat" = Error Prov.chat_wire_api_removed_error);
  let provider =
    match
      Prov.decode_provider
        (parse_exn
           "name = \"x\"\nenv_key = \"K\"\nrequest_max_retries = 999\n")
    with
    | Ok p -> p
    | Error e -> failwith e
  in
  check "provider retry cap" (Prov.request_max_retries provider = 100L);
  check "provider unknown field rejected"
    (match Prov.decode_provider (parse_exn "bogus = 1\n") with
    | Error _ -> true
    | Ok _ -> false);
  check "aws+env_key conflict wording"
    (match
       Prov.decode_provider
         (parse_exn "env_key = \"K\"\n[aws]\nprofile = \"p\"\n")
     with
    | Ok p -> (
        match Prov.validate p with
        | Error msg -> msg = "provider aws cannot be combined with env_key"
        | Ok () -> false)
    | Error _ -> false);
  let builtins = Prov.built_in_model_providers ~version:"0.0.0" None in
  check "built-in providers"
    (List.map fst builtins
     = [ "openai"; "amazon-bedrock"; "gcp"; "amazon-bedrock-runtime";
         "ollama"; "lmstudio" ]);
  check "oss provider default url"
    ((Prov.create_oss_provider_with_base_url "http://localhost:11434/v1").base_url
     = Some "http://localhost:11434/v1");
  check "allowed provider check"
    (match
       Prov.check_model_provider
         {
           Prov.allowed_model_providers = Some [];
           pinned_model_provider = None;
           managed_providers = None;
         }
         "openai"
     with
    | Error _ -> true
    | Ok () -> false);

  (* ---- requirements / constraint ---- *)
  let constrained = Req.constrained_allow_only ~show:string_of_int 5 in
  check "constrained allow_only rejects"
    (match Req.constrained_set constrained 6 with
    | Error e ->
        Req.constraint_error_to_string e
        = "invalid value for `<unknown>`: `6` is not in the allowed set \
           [5] (set by <unspecified>)"
    | Ok () -> false);
  check "requirement source composite"
    (Req.requirement_source_to_string
       (Req.composite_source
          [
            Req.System_requirements_toml { file = "/etc/codex/requirements.toml" };
            Req.Legacy_managed_config_toml_from_mdm;
          ])
     = "requirements layers: /etc/codex/requirements.toml, MDM \
        managed_config.toml (legacy)");
  (match
     Req.compose_requirements ~hostname:(Some "dev.example.com")
       [
         {
           Req.source =
             Req.System_requirements_toml { file = "/etc/codex/requirements.toml" };
           contents =
             "allowed_sandbox_modes = [\"read-only\"]\n[[remote_sandbox_config]]\nhostname_patterns = [\"*.example.com\"]\nallowed_sandbox_modes = [\"workspace-write\"]\n";
           base_dir = None;
         };
       ]
   with
  | Ok (Some req) ->
      check "remote sandbox hostname match"
        (req.Req.allowed_sandbox_modes = Some [ Req.Req_workspace_write ])
  | _ -> check "remote sandbox hostname match" false);
  check "auto review model namespace"
    (let req =
       {
         (Req.empty_requirements ~source:Req.Unknown) with
         Req.auto_review_required_models = [ "gpt-x" ];
       }
     in
     Req.auto_review_required_for_model req "openai/gpt-x"
     && not (Req.auto_review_required_for_model req "a/b/gpt-x"));

  (* ---- cloud ---- *)
  check "cloud bundle empty" (Cloud.bundle_is_empty Cloud.empty_bundle);
  check "config server https required"
    (match
       Cloud.validated_base_url
         { Cloud.base_url = "http://example.com"; oauth = None }
     with
    | Error _ -> true
    | Ok _ -> false);
  check "cloud fragment order reversed to stack order"
    (match
       Cloud.cloud_config_layers_from_fragments
         [
           { Cloud.id = "hi"; name = "Hi"; contents = "model = \"hi\"\n" };
           { Cloud.id = "lo"; name = "Lo"; contents = "model = \"lo\"\n" };
         ]
     with
    | Ok [ (_, first); (_, _) ] ->
        T.get "model" first = Some (T.String "lo")
    | _ -> false);

  (* ---- mcp ---- *)
  check "mcp stdio rejects url"
    (match
       Mcp.decode_mcp_server "s"
         (parse_exn "command = \"x\"\nurl = \"https://e\"\n")
     with
    | Error msg -> msg = "url is not supported for stdio"
    | Ok _ -> false);
  check "mcp invalid transport"
    (match Mcp.decode_mcp_server "s" (parse_exn "enabled = true\n") with
    | Error msg -> msg = "invalid transport"
    | Ok _ -> false);
  check "mcp requirement prefix match"
    (Mcp.matches_value (Mcp.Prefix { value = "ab" }) "abc");

  (* ---- permissions profiles ---- *)
  (match
     Perm.resolve_profile
       [
         ("base", parse_exn "description = \"b\"\n[network]\nenabled = false\n");
         ("child", parse_exn "extends = \"base\"\n[network]\nenabled = true\n");
       ]
       "child" (fun _ -> None)
   with
  | Ok profile ->
      check "profile extends merge"
        (T.get_path [ "network"; "enabled" ] profile.Perm.raw
         = Some (T.Boolean true))
  | Error e ->
      check ("profile extends merge: " ^ Perm.resolution_error_to_string e) false);
  check "profile cycle wording"
    (match
       Perm.resolve_profile
         [
           ("a", parse_exn "extends = \"b\"\n");
           ("b", parse_exn "extends = \"a\"\n");
         ]
         "a" (fun _ -> None)
     with
    | Error e ->
        Perm.resolution_error_to_string e
        = "permissions profile inheritance cycle detected: a -> b -> a"
    | Ok _ -> false);

  (* ---- tui keymap ---- *)
  check "keybinding normalize aliases+order"
    (Tui.normalize_keybinding_spec "shift-control-escape"
     = Ok "ctrl-shift-esc");
  check "keybinding chord"
    (Tui.normalize_keybinding_spec "ctrl-x ctrl-s" = Ok "ctrl-x ctrl-s");
  check "keybinding leader"
    (Tui.normalize_keybinding_spec "leader c" = Ok "leader c");
  check "keymap actions from surface" (Tui.total_keymap_actions = 189);
  check "mouse scroll validation"
    (Tui.validate_mouse_scroll_speed None = Ok None
     && Tui.validate_mouse_scroll_speed (Some 1.0) = Ok (Some 1.0)
     && List.for_all
          (fun speed ->
            Tui.validate_mouse_scroll_speed (Some speed)
            = Error "tui.mouse_scroll_speed must be a finite positive number")
          [ 0.0; -1.0; Float.nan; Float.infinity; Float.neg_infinity ]);

  (* ---- extensions / state / thread ---- *)
  check "feature warning wording"
    (Ext.ignored_feature_warning "x"
     = "Ignoring `features.x` because the host does not allow it.");
  check "sha256 known vector"
    (State.sha256_hex "abc"
     = "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad");
  check "version_for_toml shape"
    (State.version_for_toml (parse_exn "b = 1\na = 2\n")
     = "sha256:d3626ac30a87e6f7a6428233b3c68299976865fa5508e4267c5415c76af7a772"
     && State.version_for_toml (parse_exn "a = 2\nb = 1\n")
        = State.version_for_toml (parse_exn "b = 1\na = 2\n"));
  check "project root markers error"
    (State.project_root_markers_from_config (parse_exn "project_root_markers = [1]\n")
     = Error "project_root_markers must be an array of strings");
  check "thread noop loader"
    (Thread.load_config_layers Thread.noop_thread_config_loader
       { Thread.thread_id = None; cwd = None }
     = Ok []);


  (* ---- semantic round 5: longtail ---- *)
  check "config path home + trailing slash"
    (LT.resolve_config_path ~convention:LT.Posix ~base:(Some "/work/project")
       ~user_home_dir:(Some "/home/user") "~/a b/"
     = Ok "/home/user/a b");
  check "config path windows drive upper + normalize"
    (LT.resolve_config_path ~convention:LT.Windows
       ~base:(Some "C:\\work\\project") ~user_home_dir:None "..\\private\\"
     = Ok "C:\\work\\private");
  check "config path UNC share root trailing separator"
    (LT.resolve_config_path ~convention:LT.Windows ~base:None
       ~user_home_dir:None "\\\\SERVER\\share"
     = Ok "\\\\server\\share\\");
  check "config path bare drive rejected"
    (match
       LT.resolve_config_path ~convention:LT.Windows ~base:None
         ~user_home_dir:None "C:"
     with
    | Error (LT.Unsupported_config_path _) -> true
    | _ -> false);
  check "env var not expanded in config path"
    (LT.resolve_config_path ~convention:LT.Posix ~base:(Some "/work")
       ~user_home_dir:None "${HOME}/Codex"
     = Ok "/work/${HOME}/Codex");
  check "absolute path checked rejects env spelling"
    (match
       LT.from_absolute_path_checked ~convention:LT.Posix ~home:None
         "${HOME}/Codex"
     with
    | Error "path is not absolute: ${HOME}/Codex" -> true
    | _ -> false);
  check "shell env populate order + non-inheritable"
    (LT.create_env_from_vars ~convention:LT.Posix
       [ ("PATH", "/bin"); ("MY_TOKEN", "x"); ("NODE_REPL_AUTH_TOKEN", "y") ]
       {
         LT.default_shell_environment_policy with
         LT.policy_ignore_default_excludes = false;
         policy_set = [ ("EXTRA", "1") ];
       }
       (Some "t1")
     = [ ("PATH", "/bin"); ("EXTRA", "1"); ("CODEX_THREAD_ID", "t1") ]);
  check "shell env filters mix wording"
    (LT.validate_shell_environment_policy_filter_config
       (parse_exn
          "[shell_environment_policy]\nexclude = []\n[shell_environment_policy.filters]\nPATH = \"include\"\n")
     = Error "cannot mix `filters` with legacy `exclude` or `include_only`");
  check "trust lookup windows case + cwd wins"
    (LT.get_active_project_for_lookup
       [ ("c:\\repo", "repo"); ("C:\\Repo\\Sub", "sub") ]
       (LT.project_trust_lookup_from_paths LT.Windows
          { LT.original = "C:\\REPO\\SUB"; canonical = None }
          (Some { LT.original = "C:\\Repo"; canonical = None }))
     = Some ("C:\\Repo\\Sub", "sub"));
  check "profile v2 migration plan"
    (match
       LT.plan_profile_v2_migration ~codex_home:"/home/u/.codex" ~profile:"work"
         (parse_exn
            "profile = \"work\"\nmodel = \"m\"\n[profiles.work]\nmodel = \"w\"\n[profiles.other]\nmodel = \"o\"\n")
     with
    | Ok plan ->
        plan.LT.migration_profile_file = "/home/u/.codex/work.config.toml"
        && T.get "model" plan.LT.migration_settings = Some (T.String "w")
        && T.get "profile" plan.LT.migration_base_config = None
        && T.get_path [ "profiles"; "other"; "model" ]
             plan.LT.migration_base_config
           = Some (T.String "o")
    | Error _ -> false);
  check "validate client config untrusted wording"
    (LT.validate_client_config_toml
       (parse_exn "approval_policy = \"untrusted\"\n")
     = Error
         ( LT.Invalid_data,
           "approval_policy = \"untrusted\" is no longer supported; remove \
            this setting" ));
  check "gateway expansion in compose"
    (match
       Req.compose_requirements ~hostname:None
         [
           {
             Req.source =
               Req.System_requirements_toml
                 { file = "/etc/codex/requirements.toml" };
             contents =
               "[gateway]\nbase_url = \"https://gw.example.com/\"\n";
             base_dir = Some "/etc/codex";
           };
         ]
     with
    | Ok (Some req) ->
        T.get_path [ "config_server"; "base_url" ] req.Req.raw
        = Some (T.String "https://gw.example.com")
        && T.get_path [ "model_providers"; "gateway"; "base_url" ] req.Req.raw
           = Some (T.String "https://gw.example.com/v1")
        && T.get "allowed_model_providers" req.Req.raw
           = Some (T.Array [ T.String "gateway" ])
        && T.get "model_provider" req.Req.raw = Some (T.String "gateway")
        && T.get "gateway" req.Req.raw = None
    | _ -> false);
  check "cloud auth requirements stripped"
    (match
       Req.compose_requirements ~hostname:None
         [
           {
             Req.source =
               Req.Enterprise_managed { id = "e1"; name = "Ent" };
             contents =
               "allowed_login_methods = [\"api\"]\nchatgpt_base_url = \
                \"https://x.example.com\"\nallow_local = false\n";
             base_dir = None;
           };
         ]
     with
    | Ok (Some req) ->
        T.get "allowed_login_methods" req.Req.raw = None
        && T.get "chatgpt_base_url" req.Req.raw = None
        && req.Req.allow_local = Some false
    | _ -> false);
  check "hooks managed dir conflict"
    (match
       Req.compose_requirements ~hostname:None
         [
           {
             Req.source = Req.Unknown;
             contents = "[hooks]\nmanaged_dir = \"/a\"\n";
             base_dir = None;
           };
           {
             Req.source =
               Req.System_requirements_toml { file = "/etc/codex/requirements.toml" };
             contents = "[hooks]\nmanaged_dir = \"/b\"\n";
             base_dir = None;
           };
         ]
     with
    | Error (Req.Conflict_error { field = "hooks.managed_dir"; _ }) -> true
    | _ -> false);
  check "toml edit BOM + CRLF + no final newline preserved"
    (Edit.set_value "\xef\xbb\xbfmodel = \"a\"\r\n# keep" [ "model" ]
       (T.String "b")
     = ("\xef\xbb\xbfmodel = \"b\"\r\n# keep", true));
  check "schema json no trailing newline"
    (let json = S.config_schema_json () in
     String.length json = 314854
     && String.sub json 0 120
        = "{\n  \"$schema\": \"http://json-schema.org/draft-07/schema#\",\n  \
           \"additionalProperties\": false,\n  \"definitions\": {\n    \"Agent"
     && String.sub json (String.length json - 80) 80
        = "\n      \"type\": \"object\"\n    }\n  },\n  \"title\": \
           \"ConfigToml\",\n  \"type\": \"object\"\n}");

  (* ---- semantic round 6: IDNA UTS46 full table + gateway
     discovery config side (compile-checked; run deferred) ---- *)
  check "uts46 deviation/std3/disallowed status"
    (let module I = Codex_config.Codex_config_idna in
     I.status_of_cp 0x00df = I.Deviation
     && I.status_of_cp 0x03c2 = I.Deviation
     && I.status_of_cp 0x200c = I.Deviation
     && I.status_of_cp 0x200d = I.Deviation
     && I.status_of_cp 0x5f = I.Disallowed_std3_valid
     && I.status_of_cp 0xff03 = I.Disallowed_std3_mapped
     && I.status_of_cp 0x115f = I.Disallowed
     && I.status_of_cp 0x00ad = I.Ignored
     && I.map_cp 0x00df = Some [ 0x00df ]
     && I.map_cp ~transitional:true 0x00df = Some [ 0x73; 0x73 ]
     && I.map_cp ~std3:true 0x5f = None
     && I.nfc [ 0x1100; 0x1161 ] = [ 0xac00 ]
     && I.nfc [ 0x61; 0x300 ] = [ 0xe0 ]
     && I.nfc [ 0x212b ] = [ 0xc5 ]
     && I.punycode_encode [ 0x2603 ] = Some "n3h"
     && I.punycode_decode "bcher-kva" = Some [ 0x62; 0xfc; 0x63; 0x68; 0x65; 0x72 ]);
  check "host rewrite uts46 labels"
    (let host url =
       match Prov.validate_endpoint_url url "base_url" with
       | Ok u -> Some u.Prov.host
       | Error _ -> None
     in
     host "https://\xe2\x98\x83.net/" = Some "xn--n3h.net"
     && host "https://_dmarc.example.com/" = Some "_dmarc.example.com"
     && host "https://b\xc3\xbccher.de/" = Some "xn--bcher-kva.de"
     && host "https://fa\xc3\x9f.de/" = Some "xn--fa-hia.de"
     && host "https://\xf0\x9f\x98\x80.com/" = Some "xn--e28h.com"
     && host "https://ex\xc2\xadample.com/" = Some "example.com"
     && host "https://\xef\xac\x80.example/" = Some "ff.example"
     && host "https://example\xef\xbc\x83.com/" = None
     && host "https://\xe2\x84\x80.example/" = None
     && host "https://\xe1\x85\x9f.example/" = None);
  check "gateway discovery resolution reuse"
    (let layer contents =
       {
         Req.source =
           Req.System_requirements_toml
             { file = "/etc/codex/requirements.toml" };
         contents;
         base_dir = Some "/etc/codex";
       }
     in
     let enrollment =
       "[gateway]\nbase_url = \"https://gw.example.com/\"\n\
        [gateway.auth]\nclient_id = \"native-client\"\n"
     in
     let discovered : Prov.oauth_session_config =
       {
         Prov.authorization_url = "https://login.example/authorize";
         token_url = "https://login.example/token";
         device_authorization_url = None;
         client_id = "native-client";
         resource = None;
         scopes = [ "gateway.access" ];
         redirect_port = None;
         credentials_store = Prov.Keyring;
       }
     in
     let resolution : Req.gateway_discovery_resolution =
       {
         Req.configured =
           {
             Req.base_url = "https://gw.example.com";
             oauth =
               Some
                 (Req.Gateway_discover_oauth
                    {
                      Req.client_id = Some "native-client";
                      scopes = None;
                      resource = None;
                      redirect_port = None;
                      device_authorization_url = None;
                    });
           };
         resolved_oauth = Some discovered;
       }
     in
     let gateway_oauth_client req =
       match
         T.get_path
           [ "model_providers"; "gateway"; "gateway_oauth"; "client_id" ]
           req.Req.raw
       with
       | Some (T.String s) -> Some s
       | _ -> None
     in
     (match
        Req.compose_requirements ~resolution ~hostname:None
          [ layer enrollment ]
      with
     | Ok (Some req) -> gateway_oauth_client req = Some "native-client"
     | _ -> false)
     && (match
           Req.compose_requirements ~hostname:None [ layer enrollment ]
         with
        | Ok (Some req) -> gateway_oauth_client req = None
        | _ -> false)
     && (match
           Req.compose_requirements
             ~resolution:
               {
                 resolution with
                 Req.configured =
                   {
                     resolution.Req.configured with
                     Req.base_url = "https://other.example.com";
                   };
               }
             ~hostname:None [ layer enrollment ]
         with
        | Ok (Some req) -> gateway_oauth_client req = None
        | _ -> false));
  check "gateway auth typo and config_server shape rejected"
    (let layer contents =
       {
         Req.source =
           Req.System_requirements_toml
             { file = "/etc/codex/requirements.toml" };
         contents;
         base_dir = Some "/etc/codex";
       }
     in
     (match
        Req.compose_requirements ~hostname:None
          [
            layer
              "[gateway]\nbase_url = \"https://gw.example.com\"\n\
               [gateway.auth]\nclient_di = \"typo\"\n";
          ]
      with
     | Error (Req.Parse_error { message; _ }) ->
         message
         = "gateway.auth: OAuth settings with both authorization_url \
            and token_url (and client_id), or neither endpoint for \
            discovery"
     | _ -> false)
     && (match
           Req.compose_requirements ~hostname:None
             [
               layer
                 "[config_server]\nbase_url = \"https://gw.example.com\"\n\
                  [config_server.oauth]\n\
                  authorization_url = \"https://login.example/authorize\"\n";
             ]
         with
        | Error (Req.Parse_error { message; _ }) ->
            message
            = "OAuth settings with both authorization_url and \
               token_url (and client_id), or neither endpoint for \
               discovery"
        | _ -> false));
  check "discovery error kinds"
    (match
       Cloud.resolve_discovered_oauth_typed
         ~overrides:
           (Some
              {
                Cloud.client_id = None;
                scopes = None;
                resource = None;
                redirect_port = None;
                device_authorization_url = None;
              })
         ~metadata:
           (Some
              {
                Cloud.authorization_endpoint =
                  "https://login.example/authorize";
                token_endpoint = "https://login.example/token";
                device_authorization_endpoint = None;
                resource_scopes = [];
              })
     with
    | Error e -> e.Cloud.kind = Cloud.Discovery_invalid_input
    | Ok _ -> false);


  (* ---- bundle download / archive verification (round 7) ---- *)
  let bundle_archive =
    match State.base64_decode "H4sIAAAAAAAC/+3Wy4rbMBQGYK/zFEbrxNHVivMGpbMbuipl0OUoVus4wXKGKUPevUo8hGHaLgqDocz5NjLy5YDRf6TKHTw8rY7daRf79TRU39OhL94PzWopr2P2dqSMidv1dZ7xmqqipMUMTmk0Qy5ffEzPpDd7IFvSxR7MQJbkEYYUD32eYhWvRJ7xkNwQj+M0ex93PfjSDK6Nj1CG+DSeBiDnRYH+P7EfYTfE8ed7h/4f8i8FfZN/WiuB+Z8n/yF2kMj26zM5mrHNAa/+tiXkVpBaw1WdH1LMq9oFwbWwxnLDBZeNdV4bYE2gXsh811lqNTPebpiTuhabRtmgN7rhnJyXt4LpR+y6tJ460Pr+86e7u2rvX1czxknHgXmtNHjlvFVAg3TGbhojLZOcMmFcCAChdpqxhjaWmsCcrymAIudvS9Ka1D6YbnfIy73dX+pOn891XAt783DrfOzjNLM///t5889+yz/TjGP+57BarRaXE8C2nJbA4tVmvy1f9vqpB5QjpLG8LpjF5bUvCcqxhTJND13vvpwGKjwMIIQQQgghhBBCCCGEEEIIIYTQzH4BZxmiTgAoAAA=" with Ok b -> b | Error _ -> ""
  in
  let bundle_download =
    {
      Bundle.empty_archive_download with
      Bundle.signing =
        Bundle.Signing_present
          {
            Bundle.sha256 = "3f0d376e6758f2379ed5696596b59e4fa3957f25d2015cffa44401fada829590";
            signature = "P1LLi/22J5NqCDXKJPiARSfCLHmzkyWCdT065UxE3yiojn9U1bbO1BN6KU5bk3/5/xGttr1n0kFwxeH7gW7jak1UZ5r0vDkFgA78c8QJ5ErAIKa1w9pTZ7rSFV4pnl1+ZMlew4BYAdZnuEhZNccDDrMG9Bb6USAjTs4+TDs/dyLvl9gdEFT0Bo04M9yHbp1t64VwxXjKrbB6hMpqZma2kFoM6UEG1W6jGo7ZCbvM2IDsVZM/ZNrPX28kKgnLGDDO3xnIDonp+hhkudA+KfSjKMWsQI1fU9gClCTR7bTx1mKL5PCImTfpG0a0pS+PNyZGh1JzBkdUGB6ZsdB/RfgGbQ==";
            key_id = "codex-test-rsa-2048-v1";
            algorithm = "RSA_PKCS1_SHA256";
          };
    }
  in
  let bundle_key =
    {
      Bundle.key_id = "codex-test-rsa-2048-v1";
      purpose = Bundle.marketplace_archive_purpose;
      algorithm = "RSA_PKCS1_SHA256";
      public_key_spki_der_base64 = "MIIBIjANBgkqhkiG9w0BAQEFAAOCAQ8AMIIBCgKCAQEAzg1qvekIGyZ4p23hH9TmW/SkfkkKNxZZuhcbIbDz/TUa0NmrGGSZgVqEnzGAlX/x1gFTNwbM+jEgzyRrE/XSu7WdCuLKqAXz8PGKoIszJoaCjXj4EHLWG2w5YNdG+L+wo9/1Rw+gmg3rcQZR7V0SQw1i710CF9B5e8LpLEISSzZ9sMk3iUEj7XJbmWJyBrL4ZCePT9sYXKUU4OLKOWl2DPKyB1qzbrvN7cIG+hd+MFaqyeChPfLHWat9G7SoVYHkPQJPoay7IfWRe6OqJg8bBoobNefl0Exy4upT+0MQvRiinqV6dvjB1+YfUp31ThoDN2xqxWSIsYAUw10RCQ7G0QIDAQAB";
    }
  in
  check "bundle archive verifies against upstream RSA vector"
    (match
       Bundle.verify_archive_download bundle_download
         ~archive_bytes:bundle_archive ~plugin_scope:"marketplace"
         ~compute_digest:Bundle.compute_archive_digest
         ~lookup_key:(fun _ -> Ok bundle_key)
     with
    | Ok (_, Bundle.Verified), telemetry ->
        telemetry.Bundle.archive_kind = "release"
        && telemetry.Bundle.outcome = "verified"
    | _ -> false);
  check "bundle tampered archive is digest mismatch before key fetch"
    (let tampered =
       String.init (String.length bundle_archive) (fun i ->
           if i = 0 then Char.chr (Char.code bundle_archive.[0] lxor 1)
           else bundle_archive.[i])
     in
     match
       Bundle.verify_archive_download bundle_download ~archive_bytes:tampered
         ~plugin_scope:"marketplace"
         ~compute_digest:Bundle.compute_archive_digest
         ~lookup_key:(fun _ -> Error Bundle.Signing_keys_unavailable)
     with
    | Error Bundle.Digest_mismatch, _ -> true
    | _ -> false);
  check "bundle absent signing is not required, malformed deferred"
    (match
       ( Bundle.verify_archive_download Bundle.empty_archive_download
           ~archive_bytes:"x" ~plugin_scope:"user"
           ~compute_digest:Bundle.compute_archive_digest
           ~lookup_key:(fun _ -> Error Bundle.Unknown_signing_key),
         Bundle.archive_verification_of_json
           (Cloud.Json_object []) )
     with
    | (Ok (_, Bundle.Not_required), _), Bundle.Signing_malformed -> true
    | _ -> false);
  check "bundle detached signature guard order"
    (match
       Bundle.detached_signature_of_metadata
         {
           Bundle.sha256 = String.make 64 'A';
           signature = "AAAA";
           key_id = "k";
           algorithm = "RSA_PSS_SHA256";
         }
     with
    | Error Bundle.Unsupported_archive_algorithm -> true
    | _ -> false);
  check "bundle validate guard order and scheme allowlist"
    (match
       Bundle.validate_remote_plugin_bundle ~remote_plugin_id:"rid"
         ~remote_marketplace_name:"openai-curated-remote"
         ~scope:Bundle.Scope_global ~plugin_name:"plug"
         ~release_version:(Some " 1.0.0 ")
         ~archive_download:
           {
             Bundle.empty_archive_download with
             Bundle.bundle_download_url = Some "http://example.com/a.tgz";
           }
         ~app_manifest:None ~allow_loopback_http:false
     with
    | Error (Bundle.Unsupported_bundle_download_url_scheme { scheme; _ }) ->
        scheme = "http"
    | _ -> false);
  check "bundle download final-url scheme precedes status"
    (match
       Bundle.download_bundle_of_facts ~allow_loopback_http:false
         ~max_bytes:1024
         {
           Bundle.final_url = "http://example.com/a.tgz";
           status = 500;
           content_length = None;
           body_chunks = [ Ok "err" ];
         }
     with
    | Error (Bundle.Unsupported_bundle_download_final_url _) -> true
    | _ -> false);
  check "signing keys fetch purpose scoping"
    (let body =
       "{\"keys\":[{\"key_id\":\"k1\",\"purpose\":\"EVAL_PLUGIN_RELEASE_ARCHIVE_SIGNING\",\"algorithm\":\"RSA_PKCS1_SHA256\",\"public_key_spki_der_base64\":\"AAAA\"}],\"cache_ttl_seconds\":60}"
     in
     let outcome =
       Bundle.signing_keys_fetch_of_facts ~now:1000.0
         ~key_url:"https://example.com/ps/plugins/signing-keys"
         {
           Bundle.status_success = true;
           final_url = "https://example.com/ps/plugins/signing-keys";
           content_length = None;
           chunks = [ Ok body ];
         }
     in
     match outcome.Bundle.fetch_result with
    | Ok cached ->
        Bundle.cached_key cached "k1" = Error Bundle.Unsupported_key_purpose
        && Bundle.cached_key cached "nope"
           = Error Bundle.Unknown_signing_key
    | Error _ -> false);
  check "otel helper targets revoke on exporter replacement"
    (let layer =
       {
         Bundle.otel_requirements_layer_empty with
         Bundle.headers_helper = Some "/bin/helper";
         exporter =
           Some (Bundle.Otel_exporter_otlp_http { endpoint = "https://c" });
       }
     in
     let granted =
       Bundle.otel_targets_merge_layer Bundle.otel_targets_default layer
     in
     let revoked =
       Bundle.otel_targets_merge_layer granted
         {
           Bundle.otel_requirements_layer_empty with
           Bundle.exporter =
             Some (Bundle.Otel_exporter_otlp_http { endpoint = "" });
         }
     in
     granted.Bundle.logs && not revoked.Bundle.logs);

  check "cloud backend double_option missing vs null"
    (match CB.config_bundle_response_of_json
             (Cloud.Json_object [ ("config_toml", Cloud.Json_null) ]) with
     | Ok r -> r.CB.bundle_config_toml = Some None
               && r.CB.bundle_requirements_toml = None
     | Error _ -> false);
  check "cloud backend managed_layers dropped in bundle conversion"
    (let frag = CB.delivered_toml_fragment_new "a" "n" "x=1" in
     let resp =
       { CB.bundle_config_toml =
           Some (Some { CB.config_enterprise_managed = Some (Some [ frag ]);
                        CB.config_managed_layers =
                          Some (Some (CB.delivered_managed_layers_new
                                        [ frag ] [ frag ])) });
         CB.bundle_requirements_toml = None }
     in
     let bundle = CB.bundle_from_openapi_response resp in
     List.length bundle.Cloud.config_enterprise_managed = 1
     && bundle.Cloud.requirements_enterprise_managed = []);
  check "backend client base url normalization + bundle url"
    (let c = CB.backend_client_new "https://chatgpt.com/" in
     c.CB.client_base_url = "https://chatgpt.com/backend-api"
     && CB.config_bundle_url c
        = "https://chatgpt.com/backend-api/wham/config/bundle"
     && CB.accounts_check_url c
        = "https://chatgpt.com/backend-api/wham/accounts/check");
  check "config endpoint bundle url strips one slash"
    (CB.config_bundle_url
       (CB.backend_client_for_config_endpoint "https://cfg.example/")
     = "https://cfg.example/codex/config/bundle");
  check "accounts check legacy map inventory"
    (match Cloud.json_parse
             "{\"accounts\":{\"default\":{\"account\":{\"account_id\":\"a1\"}},\"a1\":{\"account\":{\"account_id\":\"a1\",\"is_fedramp_compliant_workspace\":true}}},\"account_ordering\":[\"a1\"]}"
     with
     | Ok v -> (match CB.accounts_check_of_json v with
                | Ok r -> r.CB.inventory_complete
                          && List.length r.CB.accounts = 1
                          && CB.account_entry_is_government_workspace
                               (List.hd r.CB.accounts)
                | Error _ -> false)
     | Error _ -> false);
  check "user settings default disabled"
    (match CB.codex_user_settings_of_json (Cloud.Json_object []) with
     | Ok s -> not s.CB.commit_attribution_enabled
     | Error _ -> false);
  check "catalog filter + dedup"
    (let entry =
       { CB.catalog_environment =
           { CB.environment_id = "e1"; CB.environment_name = "Env";
             CB.workspace_shared = false };
         CB.catalog_status = "ready";
         CB.latest_ready_version_id = Some "v2";
         CB.version_revision = Some 2 }
     in
     (match CB.catalog_entry_accepted ~scope:"workspace" entry with
      | Some env -> env.CB.workspace_shared
      | None -> false)
     && CB.catalog_entry_accepted ~scope:"user"
          { entry with CB.version_revision = Some 1 } = None);
  check "prewarm project selection mapping"
    (let req =
       CB.prewarm_request_of ~model:None ~model_provider:None
         ~environment:(Some (CB.Selection_project
                               { CB.project_name = "p";
                                 CB.origin_urls = [ "https://github.com/a/b" ];
                                 CB.project_cwd = Some "sub" }))
         ~service_name:None ~effort:(Some "high")
     in
     req.CB.prewarm_deferred_environment = Some true
     && req.CB.prewarm_managed.CB.managed_environment_config_id
        = Some "asenvcfg_base"
     && CB.prewarm_thread_bytes "x" = "\xfa\x01\x00x");
  check "request error unauthorized wording"
    (CB.request_error_to_string
       (CB.Request_unexpected_status
          { method_ = "GET"; url = "https://x"; status = 401;
            content_type = "application/json"; body = "{}";
            identity_error_code = None })
     = "GET https://x failed: 401 Unauthorized; content-type=application/json; body={}");

  (* ---- round 9: live wiring / JWT / proxy / serde_json ---- *)
  check "jwt claims fedramp + plan + user fallback"
    (let jwt =
       "hdr.eyJlbWFpbCI6ImFAYi5jIiwiaHR0cHM6Ly9hcGkub3BlbmFpLmNvbS9hdXRoIjp7ImNoYXRncHRfcGxhbl90eXBlIjoicGx1cyIsImNoYXRncHRfYWNjb3VudF9pc19mZWRyYW1wIjp0cnVlLCJ1c2VyX2lkIjoidTEiLCJjaGF0Z3B0X2FjY291bnRfaWQiOiJhY2N0MSIsImNoYXRncHRfYWNjb3VudF91c2VyX2lkIjoiYXUxIn0sImV4cCI6MTg5MzQ1NjAwMH0.sig"
     in
     match Live.parse_chatgpt_jwt_claims jwt with
     | Ok info ->
         info.Live.email = Some "a@b.c"
         && info.Live.chatgpt_account_is_fedramp
         && info.Live.chatgpt_user_id = Some "u1"
         && info.Live.chatgpt_plan_type
            = Some (Live.Plan_known Live.Plan_plus)
         && Live.parse_jwt_expiration jwt = Ok (Some 1893456000L)
         && Live.parse_chatgpt_account_user_id jwt ~account_id:"acct1"
            = Ok (Some "au1")
         && Live.parse_chatgpt_account_user_id jwt ~account_id:" acct1"
            = Ok None
     | Error _ -> false);
  check "jwt envelope quirks"
    (Live.parse_chatgpt_jwt_claims "only.two"
     = Error Live.Id_invalid_format
     && Live.with_bearer_token_outcome ~is_config_server:false
          ~token_present:true "opaque-token"
        = Live.Bearer_opaque
     && Live.with_bearer_token_outcome ~is_config_server:false
          ~token_present:true
          "h.eyJodHRwczovL2FwaS5vcGVuYWkuY29tL2F1dGgiOnsiY2hhdGdwdF9hY2NvdW50X2lzX2ZlZHJhbXAiOiJ5ZXMifX0.s"
        = Live.Bearer_invalid_claims
     && Live.base64_url_no_pad_decode "AB"
        = Error (Live.B64_invalid_last_symbol (1, Char.code 'B')));
  check "proxy env fallback chains"
    (let env = function
       | "ALL_PROXY" -> Some "http://all:8080"
       | "HTTP_PROXY" -> Some "http://http:8080"
       | _ -> None
     in
     Live.resolve_proxy_route ~env ~policy:Live.Reqwest_default
       ~resolve_system:Live.resolve_platform_system_proxy_linux
       "https://example.com"
     = Live.Transport_default
     && Live.resolve_proxy_route ~env
          ~policy:Live.Respect_system_proxy
          ~resolve_system:Live.resolve_platform_system_proxy_linux
          "https://example.com"
        = Live.Proxy { url = "http://all:8080"; no_proxy = None }
     && Live.resolve_proxy_route ~env
          ~policy:Live.Respect_system_proxy
          ~resolve_system:Live.resolve_platform_system_proxy_linux
          "wss://example.com"
        = Live.Proxy { url = "http://http:8080"; no_proxy = None });
  check "no_proxy + pac list matching"
    (match Live.request_origin_parse "https://api.example.com:8443/x" with
     | Some origin ->
         Live.no_proxy_matches_origin ".example.com, other.test" origin
         && Live.no_proxy_matches_origin "api.example.com:8443" origin
         && not (Live.no_proxy_matches_origin "api.example.com:443" origin)
         && Live.parse_proxy_list "PROXY p1:8080; DIRECT"
              ~target_scheme:"https"
            = Live.Parsed_proxy "http://p1:8080"
         && Live.parse_proxy_list "SOCKS5 p:1080" ~target_scheme:"https"
            = Live.Parsed_unsupported_scheme
     | None -> false);
  check "headers_with order account wins over auth"
    (let client =
       CB.backend_client_with_chatgpt_account_id
         (CB.backend_client_new "https://chatgpt.com") "acct-real"
     in
     match
       Live.headers client
         ~resolve_auth:(fun _ -> Ok ())
         ~apply_auth:(fun () h ->
           Ok (Live.header_insert h "chatgpt-account-id" "acct-auth"))
         ~validate_headers:(fun () _ -> Ok ())
     with
     | Ok h ->
         Live.header_get h "chatgpt-account-id" = Some "acct-real"
         && Live.header_get h "user-agent" = Some "codex-cli"
     | Error _ -> false);
  check "serde_json scan wording + position"
    (Live.serde_json_scan_error_display "{\"a\":1,}"
     = Some "trailing comma at line 1 column 8"
     && Live.serde_json_scan_error_display "[1 2]"
        = Some "expected `,` or `]` at line 1 column 4"
     && Live.serde_json_scan_error_display "{\"a\" 1}"
        = Some "expected `:` at line 1 column 6"
     && Live.serde_json_scan_error_display "tru"
        = Some "expected ident at line 1 column 1"
     && Live.serde_json_error_message
          (Live.Sj_missing_field "contents")
        = "missing field `contents`");
  check "ucd diff registry roundtrip + gate"
    (let entry =
       { Live.code_point = 0x11b00; kind = Live.Diff_newly_assigned;
         occx_value = "unassigned"; upstream_value = "valid";
         first_seen_unicode = "unverified";
         disposition = `Undecided }
     in
     Live.ucd_diff_entry_of_line (Live.ucd_diff_entry_to_line entry)
     = Some entry
     && Live.ucd_pin_gate [ entry ] = Live.Gate_blocked_undecided 1
     && Live.occx_table_unicode_version = "15.1.0");
  check "schema keyword validator-lite"
    (Live.schema_validate
       ~resolve_ref:(fun _ -> None)
       (S.Obj
          [ ("type", S.Str "object");
            ("properties",
             S.Obj [ ("enabled", S.Obj [ ("type", S.Str "boolean") ]) ]);
            ("additionalProperties", S.Bool false);
            ("required", S.Arr [ S.Str "enabled" ]) ])
       (S.Obj [ ("enabled", S.Bool true) ])
     && not
          (Live.schema_validate ~resolve_ref:(fun _ -> None)
             (S.Obj [ ("additionalProperties", S.Bool false);
                      ("properties", S.Obj []) ])
             (S.Obj [ ("nope", S.Bool true) ]))
     && List.length Live.schema_keyword_inventory = 23);

  (* ---- round 10: transport/PAC/WinHTTP/serde/schema/ICU ---- *)
  check "bounded body + execute error classification"
    (Body.bounded_response_bytes ~content_length:(Some 10) ~max_bytes:4
       [ Ok "ab"; Ok "cde" ]
     = Error (Codex_config.Codex_config_callback_boundaries.Transport_response_too_large { max_bytes = 4 })
     && (match Body.transport_execute ~url:"https://x" ~now:0.0
                 ~limit:(Some 4)
                 { Body.tr_status = 401; tr_headers = [];
                   tr_content_length = None }
                 (Error Codex_config.Codex_config_callback_boundaries.Transport_timeout) with
         | Ok (Body.Execute_error
                 (Codex_config.Codex_config_callback_boundaries.Transport_http
                    { status = 401; body = None; _ })) -> true
         | _ -> false));
  check "request prepare private/compression guards"
    (let req =
       { (Body.http_request_new "POST" "https://x") with
         Body.rq_body =
           Some (Body.Body_encoded_json
                   (Body.encoded_json_with_private_json
                      (Body.encoded_json_encode "{}") "{\"a\":1}")) }
     in
     Body.prepare_body_for_send ~compress:(fun s -> Ok s) req
     = Error "private JSON requires Request::into_prepared"
     && Body.request_body_for_trace req = "{}");
  check "redirect 303/307 + referer downgrade"
    (Body.redirect_request_decision ~status:303 ~method_:"POST"
     = Body.Redirect_follow
         { method_ = "GET"; drop_body = true;
           remove_headers =
             [ "content-type"; "content-length"; "content-encoding";
               "transfer-encoding" ] }
     && Body.redirect_requires_replay ~status:307 ~method_:"POST"
     && Body.referer_value
          { Body.uf_scheme = "https"; uf_host = "a.test";
            uf_port = None; uf_username = ""; uf_password = None;
            uf_path = "/x"; uf_query = None; uf_fragment = None }
          { Body.uf_scheme = "http"; uf_host = "a.test";
            uf_port = None; uf_username = ""; uf_password = None;
            uf_path = "/y"; uf_query = None; uf_fragment = None }
        = None);
  check "macos pac array decision accumulation"
    (Body.macos_resolve ~target_url_valid:true ~settings_present:true
       ~proxies:(Some [ Body.Mac_socks; Body.Mac_none ])
       ~execute_pac_url:(fun _ -> Error Live.Proxy_resolution_unavailable)
       ~execute_pac_script:(fun _ -> Error Live.Proxy_resolution_unavailable)
     = Live.System_direct
     && Body.macos_concrete_proxy_entry ~scheme:"http"
          (Some "::1") (Some 8080)
        = Body.Entry_proxy "http://[::1]:8080"
     && Body.pac_run_poll
          (Body.pac_run_start ~source_created:true ~now:0.0) ~now:5.0
        = Some (Error Live.Connect_timeout));
  check "winhttp order bypass + classify"
    (match Live.request_origin_parse "https://intranet/x" with
     | Some origin ->
         Body.proxy_bypass_matches_origin "<local>; *.example.com" origin
         && Body.classify_winhttp_error 12002 = Live.Connect_timeout
         && Body.classify_winhttp_error 99999 = Live.Resolver_error
         && Body.winhttp_resolve_order ~origin
              ~ie_config:(Ok Body.ie_proxy_config_default)
              ~resolve_pac_url:(fun _ -> Live.System_direct)
              ~resolve_auto_detect:(fun () -> Live.System_direct)
            = Live.System_direct
     | None -> false);
  check "serde scanner corners"
    ((match Body.serde_json_scan_v2 ~mode:Body.From_str "01" with
     | Error e -> e.Body.sse_code = Live.Sj_trailing_characters
     | Ok () -> false)
    && (match Body.serde_json_scan_v2 ~mode:Body.From_str "1e999" with
        | Error e -> e.Body.sse_code = Live.Sj_number_out_of_range
        | Ok () -> false)
    && (match Body.serde_json_scan_v2 ~mode:Body.From_slice "\"\xff\"" with
        | Error e -> e.Body.sse_code = Live.Sj_invalid_unicode_code_point
        | Ok () -> false)
    && Body.serde_value_object
         [ ("b", Cloud.Json_number "1"); ("a", Cloud.Json_number "2");
           ("b", Cloud.Json_number "3") ]
       = Cloud.Json_object
           [ ("a", Cloud.Json_number "2"); ("b", Cloud.Json_number "3") ]);
  check "schema full pattern/format/keywords"
    ((Body.schema_is_valid_full
       (S.Obj [ ("type", S.Str "string");
                ("pattern", S.Str "^[a-zA-Z0-9_-]+$") ])
       (S.Str "tool_ns-1")
     && not
          (Body.schema_is_valid_full
             (S.Obj [ ("type", S.Str "integer");
                      ("format", S.Str "uint8") ])
             (S.Num "256"))
     && Body.schema_is_valid_full
          (S.Obj [ ("type", S.Str "string");
                   ("format", S.Str "date-time") ])
          (S.Str "2026-12-23T20:59:51+08:00")
     && not
          (Body.schema_is_valid_full
             (S.Obj [ ("contains", S.Obj [ ("const", S.Num "3") ]);
                      ("uniqueItems", S.Bool true) ])
             (S.Arr [ S.Num "1"; S.Num "1.0" ]))));
  check "icu registry v2 gate + pins"
    ((List.assoc_opt "idna_adapter" Body.icu_crate_pins = Some "1.2.1"
     && Body.unicode_version_compare "15.1.0" "16.0" = Some (-1)
     && Body.pin_bump_gate [] = Body.Pin_bump_allowed
     && (match Body.ucd_registry_parse
                 (Body.ucd_registry_serialize []) with
         | Some [] -> true
         | _ -> false)));

  check "ecma lookaround + named + annex-b"
    (Eff.ecma_is_match "^(?=.*\\d)[a-z\\d]+$" "abc1"
     && not (Eff.ecma_is_match "^(?=.*\\d)[a-z\\d]+$" "abc")
     && Eff.ecma_is_match "(?<=\\$)\\d+" "$42"
     && Eff.ecma_is_match "(?<!\\$)\\d+" "x42"
     && Eff.ecma_is_match "(?<y>\\d{4})-\\k<y>" "2026-2026"
     && Eff.ecma_is_match "(a)(b)\\2\\1" "abba"
     && Eff.ecma_is_match "[]a" "a" = false
     && Eff.ecma_is_match "[^]" "\n"
     && not (Eff.ecma_is_match "." "\n")
     && Eff.ecma_pattern_matches "(?=a)a" "a" = Ok true
     && (match Eff.ecma_compile "(?<n>a)(?<n>b)" with
         | Error _ -> true | Ok _ -> false));
  check "ecma to regex_lite translation boundary"
    ((match Eff.ecma_compile "^[a-z]+$" with
      | Ok re -> Eff.ecma_to_regex_lite re = Ok "\\A[a-z]+\\z"
      | Error _ -> false)
     && (match Eff.ecma_compile "(?=a)a" with
         | Ok re -> Eff.ecma_to_regex_lite re = Error "lookahead"
         | Error _ -> false));
  check "ryu digits + preserve_order"
    (Eff.ryu_format 0.1 = "0.1"
     && Eff.ryu_format 100.0 = "100.0"
     && Eff.ryu_format (-0.0) = "-0.0"
     && Eff.ryu_format 5e-324 = "5e-324"
     && Eff.ryu_format (1.0 /. 3.0) = "0.3333333333333333"
     && (Eff.ryu_digit_proof 0.1).Eff.rp_minimal
     && Eff.serde_value_object_ordered
          [ ("b", Cloud.Json_number "1");
            ("a", Cloud.Json_number "2");
            ("b", Cloud.Json_number "3") ]
        = Cloud.Json_object
            [ ("b", Cloud.Json_number "3");
              ("a", Cloud.Json_number "2") ]);
  check "cargo feature inference + icu verdict"
    (let packages =
       Eff.cargo_lock_parse
         "[[package]]\nname = \"serde_json\"\nversion =           \"1.0.157\"\ndependencies = [\n \"indexmap 2.14.0\",\n           \"zmij\",\n]\n"
     in
     Eff.serde_json_float_backend packages = Some "zmij"
     && (Eff.feature_evidence
           ~manifests:
             [ ( "tui/Cargo.toml",
                 "serde_json = { workspace = true, features =                   [\"preserve_order\"] }" ) ]
           ~packages "serde_json" "preserve_order")
          .Eff.fe_enabled
     && (match Eff.icu_evidence_verdict [] with
         | Eff.Icu_unverified _ -> true | _ -> false)
     && Eff.ucd_registry_parse_v3
          (Eff.ucd_registry_serialize_v3 [])
        = Some []);
  check "live effects plan + decide + custom ca + zstd"
    (Eff.live_effect_plan ~platform:Eff.Platform_macos
       ~scheme:"https" ~host:"example.com" ~port:443
       ~route:Eff.Route_system
       ~compression:Body.Compression_zstd
       ~content_encoding:(Some "gzip")
     |> List.map Eff.live_effect_to_string
     |> List.mem "pac_evaluate"
     && Eff.live_decide ~platform:Eff.Platform_windows
          ~route:(Eff.Route_http_proxy ("proxy", 8080))
          ~attempt:0 Eff.Live_proxy_auth_required
        = Eff.Decision_retry_proxy_auth
     && Eff.tls_negotiation_retryable "bad protocol version"
     && not
          (Eff.tls_negotiation_retryable
             "certificate expired")
     && (match
           Eff.configured_ca_bundle
             [ ("CODEX_CA_CERTIFICATE", "");
               ("SSL_CERT_FILE", "/tmp/ca.pem") ]
         with
         | Some bundle -> bundle.Eff.cab_path = "/tmp/ca.pem"
         | None -> false)
     && (match
           Eff.zstd_frame_parse
             "\x28\xb5\x2f\xfd\x20\x05hello"
         with
         | Some header ->
             header.Eff.zfh_frame_content_size = Some 5L
         | None -> false));
  check "crate goldens offline verify"
    (let report = Eff.crate_goldens_verify () in
     report.Eff.gr_computed_fail = []
     && report.Eff.gr_computed_pass = 17
     && List.length report.Eff.gr_pending = 8);

  check "pac interpreter本体 helpers + decision"
    (let facts =
       { Interp.pf_dns_resolve =
           (fun host ->
             if host = "example.com" then Some "93.184.216.34"
             else None);
         pf_my_ip = "10.0.0.5"; pf_my_ip_list = [ "10.0.0.5" ];
         pf_clock =
           { Interp.pac_default_clock with
             pc_weekday = 3; pc_hour = 10 };
         pf_alerts = ref []; pf_step_limit = 100000 }
     in
     let script =
       "function FindProxyForURL(url, host) {\
        if (isPlainHostName(host)) return \"DIRECT\";\
        if (dnsDomainIs(host, \".example.com\"))\
          return \"PROXY proxy.example.com:8080; DIRECT\";\
        if (isInNet(host, \"93.184.216.0\", \"255.255.255.0\"))\
          return \"PROXY net:3128\";\
        if (shExpMatch(host, \"*.internal\") &&\
            weekdayRange(\"MON\", \"FRI\") &&\
            timeRange(9, 17)) return \"DIRECT\";\
        return \"PROXY fallback:8080\"; }"
     in
     Interp.pac_evaluate facts ~script ~url:"http://intranet/"
       ~host:"intranet"
     = Interp.Pac_result "DIRECT"
     && (match
           Interp.pac_resolve facts ~script
             ~url:"https://www.example.com/" ~host:"www.example.com"
             ~target_scheme:"https"
         with
         | Ok (_, Live.Parsed_proxy _) -> true
         | _ -> false)
     && Interp.pac_evaluate facts ~script
          ~url:"http://example.com/" ~host:"example.com"
        = Interp.Pac_result "PROXY net:3128"
     && Interp.pac_evaluate facts ~script
          ~url:"http://a.internal/" ~host:"a.internal"
        = Interp.Pac_result "DIRECT"
     && (match
           Interp.pac_evaluate facts
             ~script:"function FindProxyForURL(url, host) { return 42; }"
             ~url:"http://x/" ~host:"x"
         with
         | Interp.Pac_failure _ -> true
         | Interp.Pac_result _ -> false));
  check "ecma2 lookbehind rtl + v-flag + dup groups"
    (let capture pattern flags candidate =
       match Interp.ecma2_compile_flags ~flag_text:flags pattern with
       | Ok regex -> (
           match Interp.ecma2_search regex candidate with
           | Some m ->
               Interp.ecma2_capture_text candidate
                 (Option.join (List.nth_opt m.Interp.e2_captures 0))
           | None -> None)
       | Error _ -> None
     in
     capture "(?<=(a+))b" "" "aab" = Some "aa"
     && capture "(?<=(a|ab))c" "" "abc" = Some "ab"
     && capture "(?<=(\\d+))px" "" "42px" = Some "42"
     && Interp.ecma2_is_match "x(?<!x)y" "xy" = false
     && (match
           Interp.ecma2_compile_flags ~flag_text:"v"
             "[[a-z]&&[^aeiou]]+"
         with
         | Ok regex ->
             (match Interp.ecma2_search regex "bcdf" with
            | Some m -> m.Interp.e2_start = 0 && m.Interp.e2_end = 4
            | None -> false)
             && Interp.ecma2_search regex "aeiou" = None
         | Error _ -> false)
     && (match
           Interp.ecma2_compile_flags ~flag_text:"v"
             "[\\q{ab|a}]"
         with
         | Ok regex -> (
             match Interp.ecma2_search regex "ab" with
             | Some m -> m.Interp.e2_end = 2
             | None -> false)
         | Error _ -> false)
     && (match Interp.ecma2_compile "(?<y>\\d+)|(?<y>[a-z]+)" with
         | Ok regex -> (
             match Interp.ecma2_search regex "abc" with
             | Some m ->
                 Interp.ecma2_capture_text "abc"
                   (Option.join (List.assoc_opt "y" m.Interp.e2_named))
                 = Some "abc"
             | None -> false)
         | Error _ -> false)
     && (match Interp.ecma2_compile "(?<y>a)(?<y>b)" with
         | Error _ -> true
         | Ok _ -> false)
     && Interp.ecma2_utf16_length "a\240\159\152\128b" = 4);
  check "precomputed compare + ryu boundary + rl span + icu chain"
    (let report = Interp.precomputed_verify_r12 () in
     report.Interp.pr_mismatch = []
     && List.length report.Interp.pr_pending = 3
     && Interp.ryu_boundary_check () = []
     && (Interp.ryu_digit_proof_v2 0.1).Interp.rp_round_trips
     && (match Interp.rl_error_classify "(?<=a)b" with
         | Some span -> span.Interp.rls_width = 4
         | None -> false)
     && (match Interp.icu_verdict_now with
         | Eff.Icu_unverified _ -> true
         | _ -> false)
     && (match
           Interp.precomputed_parse
             (Interp.precomputed_serialize
                Interp.precomputed_goldens_r12)
         with
         | Some entries ->
             List.length entries
             = List.length Interp.precomputed_goldens_r12
         | None -> false));

  check "r13 header map + hosts + endpoints"
    (let map =
       Exec.hm_append Exec.hm_empty "X-Request-Id"
         (Option.get (Exec.header_value "abc"))
     in
     Exec.hm_preferred_request_id map = Some "abc"
     && Exec.request_id_summary_display map = "x-request-id: abc"
     && Exec.is_allowed_chatgpt_host "foo.chatgpt.com"
     && not (Exec.is_allowed_chatgpt_host "evilchatgpt.com")
     && Exec.classify_openai_api_url "https://api.openai.com/v1"
        = Exec.Dest_supported
     && Exec.classify_openai_api_url "https://api.openai.com../v1"
        = Exec.Dest_unsupported);
  check "r13 cookie jar + routing affinity + network policy"
    (let url = Option.get (Exec.parse_url_facts "https://chatgpt.com/api") in
     let jar =
       Exec.cloudflare_store_set ~now:1000L [] url
         [ "__oailb=pin; Path=/; Secure"; "session=secret; Path=/" ]
     in
     Exec.cloudflare_store_cookies ~now:1000L jar url = Some "__oailb=pin"
     && (let controller = Exec.network_policy_controller_new () in
         let policy = Exec.controller_policy controller in
         Exec.policy_acquire policy "https://api.openai.com/v1"
           (Option.get (Exec.parse_url_facts "https://api.openai.com/v1"))
         = Error Exec.Denied_unavailable
         && Exec.controller_publish controller 0 Exec.Policy_unrestricted
         && (match
               Exec.policy_acquire policy "https://api.openai.com/v1"
                 (Option.get
                    (Exec.parse_url_facts "https://api.openai.com/v1"))
             with
             | Ok permit -> Exec.permit_check permit = Ok ()
             | Error _ -> false)));
  check "r13 pool cache + draft build"
    (let pool = Exec.route_pool_new Live.Respect_system_proxy in
     Exec.pool_follows_redirects_manually pool
     && Exec.pool_build_decision pool = Exec.Build_for_resolved_route
     && (let draft =
           Exec.draft_from_request ~method_:"GET"
             ~url:"https://user:pass@api.openai.com/v1"
             ~headers:Exec.hm_empty ~body:None
         in
         let built = Exec.draft_build draft in
         Exec.hm_text built.Exec.br_headers "authorization"
         = Some "Basic dXNlcjpwYXNz"));
  check "r13 zstd codec + xxhash"
    (Exec.xxh64 "" = 0xef46db3751d8e999L
     && Exec.zstd_decode_all (Exec.zstd_encode "hello hello hello")
        = Ok "hello hello hello"
     && Exec.zstd_decode_all (Exec.zstd_encode "") = Ok ""
     && (match Exec.zstd_decode_all "\x28\xb5\x2f\xfd\x20\x00\x01\x00\x00" with
         | Ok "" -> true
         | _ -> false));
  check "r13 tls + http wire + happy eyeballs"
    (Exec.tls_alert_name 2 48 = "fatal unknown_ca"
     && Exec.san_matches ~host:"foo.example.com" "*.example.com"
     && not (Exec.san_matches ~host:"a.b.example.com" "*.example.com")
     && (match
           Exec.http_parse_response_head ~request_method:"GET"
             "HTTP/1.1 200 OK\r\ncontent-length: 5\r\n\r\nhello"
         with
         | Ok head -> head.Exec.hr_status = 200 && head.Exec.hr_keep_alive
         | Error _ -> false)
     && Exec.http_decode_chunked "5\r\nhello\r\n0\r\n\r\n"
        = Ok ("hello", []));
  check "r13 schema generator + pac host + goldens"
    (Exec.apply_rename_rule Exec.Rename_camel_case "foo_bar_baz" = "fooBarBaz"
     && Exec.date_parse "2026-12-23T00:00:00.000Z"
        = Exec.date_utc 2026 11 23 0 0 0 0
     && Exec.js_parse_int "0x1f" 0 = 31.0
     && Exec.q_alternatives_order [ "a"; "ab"; "b" ] = [ "ab"; "a"; "b" ]
     && (let report = Exec.precomputed_verify_r13 () in
         report.Interp.pr_mismatch = []
         && List.length report.Interp.pr_pending = 4));

  check "r14 crypto vectors + tls13 schedule/record"
    (TlsCrypto.hex_of_string (TlsCrypto.sha384 "abc")
     = "cb00753f45a35e8bb5a03d699ac65007272c32ab0eded1631a8b605a43ff5bed8086072ba1e7cc2358baeca134c825a7"
     && TlsCrypto.hex_of_string
          (TlsCrypto.x25519_public_key
             (TlsCrypto.bytes_of_hex
                "77076d0a7318a57d3c16c17251b26645df4c2f87ebc0992ab177fba51db92c2a"))
        = "8520f0098930a754748b7ddcb43ef75a0dbf3a0d26381af4eba4a98eaa9b4e6a"
     && (let suite = TlsCrypto.suite_tls_aes_128_gcm_sha256 in
         let schedule =
           TlsCrypto.tls13_schedule suite ~psk:None
             ~shared_secret:(String.init 32 Char.chr)
             ~transcript_hash_ch_sh:
               (TlsCrypto.sha256 "ClientHello..ServerHello")
         in
         let keys =
           TlsCrypto.record_keys_of_secret suite
             schedule.TlsCrypto.sched_client_handshake_traffic_secret
         in
         let record =
           TlsCrypto.tls13_seal keys ~content_type:22 "finished-bytes"
         in
         let opener =
           TlsCrypto.record_keys_of_secret suite
             schedule.TlsCrypto.sched_client_handshake_traffic_secret
         in
         TlsCrypto.tls13_open opener record
         = TlsCrypto.Open_ok (22, "finished-bytes")));
  check "r14 ecdh p256 + scheme dispatch shape"
    (let private_a = String.make 32 '\x01' in
     let private_b = String.make 32 '\x02' in
     match
       ( TlsPublicKey.ecdh_public_share TlsPublicKey.group_secp256r1 private_a,
         TlsPublicKey.ecdh_public_share TlsPublicKey.group_secp256r1 private_b )
     with
     | Some share_a, Some share_b ->
         (match
            ( TlsPublicKey.ecdh_shared_secret TlsPublicKey.group_secp256r1
                ~private_scalar:private_a ~peer_share:share_b,
              TlsPublicKey.ecdh_shared_secret TlsPublicKey.group_secp256r1
                ~private_scalar:private_b ~peer_share:share_a )
          with
          | Ok secret_a, Ok secret_b -> secret_a = secret_b
          | _ -> false)
     | _ -> false);
  check "r14 zstd compressed encoder roundtrip shape"
    (let text =
       String.concat ""
         (List.init 200 (fun _ -> "the quick brown fox jumps "))
     in
     let frame = ZstdEncoder.zstd_encode_all text in
     String.length frame < String.length text
     && Exec.zstd_decode_all frame = Ok text
     && List.exists
          (fun (block_type, _) -> block_type = 2)
          (ZstdEncoder.zstd_frame_block_census frame));
  check "r14 rgi exact membership"
    (EmojiRgi.rgi_sequence_count = 3782
     && EmojiRgi.rgi_is_member_text "\240\159\135\186\240\159\135\184"
     && not (EmojiRgi.rgi_is_member_text "\240\159\135\186"));
  check "r14 request builder + date parse + goldens"
    (let builder =
       HttpRequestBuilder.http_client_get
         (HttpRequestBuilder.http_client_direct ~default_headers:Exec.hm_empty)
         "https://api.openai.com/v1/models"
     in
     let builder =
       HttpRequestBuilder.builder_query builder
         (HttpRequestBuilder.Q_map [ ("q", HttpRequestBuilder.Q_string "two words") ])
     in
     (match builder.HttpRequestBuilder.rb_request with
      | Ok draft ->
          HttpRequestBuilder.url_query_of draft.Exec.rd_url = Some "q=two+words"
      | Error _ -> false)
     && HttpRequestBuilder.date_parse_extended ~local_offset_minutes:480
          "12/23/2026 07:36:00"
        = HttpRequestBuilder.date_parse_extended ~local_offset_minutes:0
            "Wed, 23 Dec 2026 07:36:00 GMT+0800"
     && (let report = HttpRequestBuilder.precomputed_verify_r14 () in
         report.Interp.pr_mismatch = []
         && List.length report.Interp.pr_pending = 6));

  check "r15 shake256 + p521 ecdh shape"
    (TlsCrypto.hex_of_string (Ec448.shake256 ~out_len:32 "")
     = "46b9dd2b0ba88d13233b3feb743eeb243fcd52ea62b81b82b50c27646ed5762f"
     && (let scalar_a = String.make 65 '\000' ^ "\x01" in
         let scalar_b = String.make 65 '\000' ^ "\x02" in
         match
           ( Ec448.p521_public_share scalar_a,
             Ec448.p521_public_share scalar_b )
         with
         | Some share_a, Some share_b ->
             String.length share_a = 133
             && (match
                   ( Ec448.p521_shared_secret
                       ~private_scalar:scalar_a ~peer_share:share_b,
                     Ec448.p521_shared_secret
                       ~private_scalar:scalar_b ~peer_share:share_a )
                 with
                 | Ok secret_a, Ok secret_b -> secret_a = secret_b
                 | _ -> false)
         | _ -> false));
  check "r15 x448 agreement + ed448 decode shape"
    (let key_a = String.make 56 '\x01' in
     let key_b = String.make 56 '\x02' in
     (match
        (Ec448.x448_public_key key_a, Ec448.x448_public_key key_b)
      with
      | Some pub_a, Some pub_b ->
          (match
             ( Ec448.x448_shared_secret ~private_key:key_a
                 ~peer_public:pub_b,
               Ec448.x448_shared_secret ~private_key:key_b
                 ~peer_public:pub_a )
           with
           | Ok secret_a, Ok secret_b -> secret_a = secret_b
           | _ -> false)
      | _ -> false)
     && Ec448.ed448_decode_point
          (String.make 1 '\x13' ^ String.make 56 '\000')
        <> None
     && not
          (Ec448.ed448_verify (String.make 57 '\000') "msg"
             (String.make 114 '\000')));
  check "r15 zstd dictionary + ldm shape"
    (let dictionary =
       ZstdDictionary.dictionary_of_raw_content
         "the quick brown fox jumps over the lazy dog. "
     in
     dictionary.ZstdDictionary.dict_id = 1962481335L
     && ZstdDictionary.dictionary_accepts_frame dictionary
          ~frame_dict_id:dictionary.ZstdDictionary.dict_id
     && not
          (ZstdDictionary.dictionary_accepts_frame dictionary
             ~frame_dict_id:1L)
     && ZstdDictionary.ldm_validate ZstdDictionary.ldm_params_default = Ok ()
     && ZstdDictionary.window_size_of_descriptor
          (ZstdDictionary.window_descriptor_for_size (1 lsl 27))
        = 1 lsl 27
     && (match
           ZstdDictionary.parse_dictionary
             (ZstdDictionary.dictionary_magic ^ "\x01\000\000\000")
         with
         | Error _ -> true
         | Ok _ -> false));
  check "r15 constant-time shapes"
    (ConstantTime.ct_select_bytes ~bit:1 "aaaa" "bbbb" = "aaaa"
     && ConstantTime.ct_select_bytes ~bit:0 "aaaa" "bbbb" = "bbbb"
     && ConstantTime.ct_leq_be "\x01\x00" "\x01\x00"
     && not (ConstantTime.ct_leq_be "\x02\x00" "\x01\xff")
     && ConstantTime.ct_is_zero_bytes (String.make 32 '\000')
     && List.length ConstantTime.timing_registry = 18);
  check "r15 goldens registry"
    (let report = CrateGoldenPins.precomputed_verify_r15 () in
     report.Codex_config.Codex_config_pac_javascript_interpreter.pr_mismatch = []
     && List.length
          report.Codex_config.Codex_config_pac_javascript_interpreter.pr_pending
        = 10
     && List.length CrateGoldenPins.pending_differentials = 10
     && List.length CrateGoldenPins.crate_pins = 11);


  check "r16 ed448 variants + exact L shape"
    (Ed448Variants.ed448_dom4 Ed448Variants.Ed448_pure = Ok "SigEd448\000\000"
     && (match Ed448Variants.ed448_dom4 (Ed448Variants.Ed448_ctx (String.make 256 'x')) with
         | Error _ -> true
         | Ok _ -> false)
     && not (Ed448Variants.scalar_lt_l (String.make 57 '\xff')));
  check "r16 cover + repeat-mode shape"
    (ZstdCoverTrainer.cdict_adjust_params (ZstdEncoder.zstd_params_of_level 3)
       ~dictionary_size:(1 lsl 24)
     |> fun params -> params.ZstdEncoder.zp_window_log >= 24);
  check "r16 ct complete + tablefree shape"
    (CompleteFormulaCt.aes_sbox_arithmetic 0 = 0x63
     && CompleteFormulaCt.aes_sbox_arithmetic 0x53 = 0xed
     && List.length CompleteFormulaCt.timing_registry_v2
        > List.length ConstantTime.timing_registry);
  check "r16 live + goldens registry"
    (ExecutionFold.statsig_bootstrap_path CB.Codex_api
     = "/api/codex/statsig/bootstrap"
     && ExecutionFold.entropy_consumer_length
          (ExecutionFold.Entropy_key_share_private "x448") = 56
     && (let report = ExecutionFold.precomputed_verify_r16 () in
         report.Interp.pr_mismatch = []
         && List.length report.Interp.pr_pending = 8)
     && List.length ExecutionFold.pending_differentials_r16 = 10);

  check "r17 live syscall + executor shape"
    (SocketDecisions.errno_number SocketDecisions.Econnrefused = 111
     && SocketDecisions.errno_of_number 11 = SocketDecisions.Eagain
     && SocketDecisions.max_redirects = 10
     && SocketDecisions.tls_alert_of_code 51
        = SocketDecisions.Alert_decrypt_error
     && SocketDecisions.proxy_resolver_for_platform
          SocketDecisions.Platform_linux
        = SocketDecisions.Resolver_env_only);
  check "r17 precision exact decimal shape"
    (NumericPrecision.exact_decimal_string 0.5 = "0.5"
     && NumericPrecision.format_fixed_half_even 2.5 ~digits:0 = "2"
     && NumericPrecision.format_fixed_half_even 3.5 ~digits:0 = "4"
     && NumericPrecision.float_next_up 1.0 > 1.0
     && NumericPrecision.float_steps_between 1.0
          (NumericPrecision.float_next_up 1.0)
        = Some 1L);
  check "r17 goldens + scan registry"
    (DifferentialScan.scan_registry_count = 48
     && DifferentialScan.scan_registry_validate
          DifferentialScan.differential_scan_registry
        = Ok ()
     && List.length DifferentialScan.pending_differentials_r17 = 8
     && (let report = DifferentialScan.precomputed_verify_r17 () in
         report.Interp.pr_mismatch = []
         && List.length report.Interp.pr_pending = 8));

  check "r18 live proxy-auth + probe shape"
    (WindowsProxyAuth.invalid_proxy_message
     = "invalid Windows authentication proxy route"
     && WindowsProxyAuth.prefix_buffer_size = 8192
     && WindowsProxyAuth.pipe_path ~pid:1 ~id:0L
        = "\\\\.\\pipe\\codex-proxy-auth-1-0"
     && (WindowsProxyAuth.probe_plan ~proxy_env:WindowsProxyAuth.Env_absent
           ~url_env:(WindowsProxyAuth.Env_utf8 "https://example.com/")
           ~tls13_env:WindowsProxyAuth.Env_absent)
          .WindowsProxyAuth.pp_timeout_seconds
        = Some 5);
  check "r18 precision fingerprint + hostname shape"
    (FingerprintPrecision.canonical_json_precise
       (Codex_config.Codex_toml.Table
          [ ("a", Codex_config.Codex_toml.Float infinity) ])
     = "{\"a\":null}"
     && FingerprintPrecision.normalize_fqdn_candidate "RUNNER-01.CI.EXAMPLE.COM."
        = Some "runner-01.ci.example.com");
  check "r18 goldens + scan expansion"
    (ScanProxyFingerprint.scan_expansion_count = 24
     && ScanProxyFingerprint.scan_registry_r18_count = 72
     && ScanProxyFingerprint.scan_registry_r18_validate () = Ok ()
     && List.length ScanProxyFingerprint.pending_differentials_r18 = 8
     && (let report = ScanProxyFingerprint.precomputed_verify_r18 () in
         report.Interp.pr_mismatch = []
         && List.length report.Interp.pr_pending = 8));

  check "r19 datetime parse + display shape"
    (TomlDatetime.normalize_token "1979-05-27t07:32:00.120z"
     = TomlDatetime.Normalized_to "1979-05-27T07:32:00.12Z"
     && TomlDatetime.parse_datetime_opt "2023-02-29" = None
     && Option.map TomlDatetime.datetime_to_string
          (TomlDatetime.parse_datetime_opt "2024-02-29")
        = Some "2024-02-29");
  check "r19 custom CA + native roots shape"
    (CustomCaNativeRoots.der_item_length "\x30\x03\x02\x01\x05" = Some 5
     && CustomCaNativeRoots.der_item_length "\x30\x80\x02\x01\x05" = None
     && CustomCaNativeRoots.native_roots_fresh_read
          [ (Eff.ssl_cert_file_env, "") ]);
  check "r19 goldens + scan expansion"
    (ScanDatetimeCa.scan_expansion_r19_count = 24
     && ScanDatetimeCa.scan_registry_r19_count = 96
     && ScanDatetimeCa.scan_registry_r19_validate () = Ok ()
     && List.length ScanDatetimeCa.pending_differentials_r19 = 8
     && (let report = ScanDatetimeCa.precomputed_verify_r19 () in
         report.Interp.pr_mismatch = []
         && List.length report.Interp.pr_pending = 8));

  check "r20 headers helper parse shape"
    (HeadersHelperKeyring.parse_headers20 "{\"Authorization\":\"s\",\"authorization\":\"t\"}"
     = Error HeadersHelperKeyring.err_duplicate20
     && (match HeadersHelperKeyring.parse_headers20 "{\"X-A\":\"1\"}" with
         | Ok [ h ] -> h.HeadersHelperKeyring.he20_name = "x-a"
         | _ -> false));
  check "r20 codex-home + diagnostics shape"
    (DiagnosticsGauges.parse_string_map20 "{\"a\":\"1\",\"a\":\"2\"}"
     = Ok [ ("a", "1"); ("a", "2") ]
     && DiagnosticsGauges.exit_status_display20 (DiagnosticsGauges.Exit_signal (9, false))
        = "exit status: signal: 9 (SIGKILL)");
  check "r20 goldens + scan expansion"
    (ScanHelperKeyring.scan_expansion_r20_count = 24
     && ScanHelperKeyring.scan_registry_r20_count = 120
     && ScanHelperKeyring.scan_registry_r20_validate () = Ok ()
     && ScanHelperKeyring.scan_detail_r20_complete ()
     && List.length ScanHelperKeyring.pending_differentials_r20 = 8
     && (let report = ScanHelperKeyring.precomputed_verify_r20 () in
         report.Interp.pr_mismatch = []
         && List.length report.Interp.pr_pending = 8));

  check "r21 features registry + apply_map shape"
    (FeaturesRegistry.features21_registry_count = 265
     && FeaturesRegistry.feature21_for_key "connectors"
        |> Option.map fst = Some "Apps"
     && FeaturesRegistry.is_known21_feature_key "tool_registry");
  check "r21 precision census + sanitizer shape"
    (List.length FeatureConfigs.feature_config_structs21 = 24
     && FeatureConfigs.redact_secrets21 ("Bearer " ^ String.make 16 'a')
        = "Bearer [REDACTED_SECRET]"
     && FeatureConfigs.model_environment_id21_parse "env731" = Ok 731L);
  check "r21 goldens + scan expansion"
    (ScanFeatures.scan_expansion_r21_count = 24
     && ScanFeatures.scan_registry_r21_count = 144
     && ScanFeatures.scan_registry_r21_validate () = Ok ()
     && ScanFeatures.scan_detail_r21_complete ()
     && List.length ScanFeatures.pending_differentials_r21 = 8
     && (let report = ScanFeatures.precomputed_verify_r21 () in
         report.Interp.pr_mismatch = []
         && List.length report.Interp.pr_pending = 8));

  check "home directory + system alias shape"
    (HomeDirectory.find_codex_home_from_env
       { HomeDirectory.metadata = (fun _ -> Ok true);
         HomeDirectory.canonicalize = (fun _ -> Ok "/real/home");
         HomeDirectory.home_dir = (fun () -> Some "/home/u");
         HomeDirectory.from_absolute_path =
           HomeDirectory.default_from_absolute_path }
       (Some "/link")
     = Ok "/real/home"
     && HomeDirectory.top_level_component "/tmp/x" = Some "/tmp");
  check "json value conversion + equality shape"
    (JsonValues.json_to_toml JsonValues.Json_null
     = T.String ""
     && JsonValues.json_equivalent "{\"a\":1,\"b\":2}"
          "{\"b\":2,\"a\":1}"
     && not (JsonValues.json_equivalent "-0" "0")
     && JsonValues.serde_redacted_serialize
          (JsonValues.serde_redacted_of_redacted
             (JsonValues.redacted_of_string "x"))
        = "[redacted]");
  check "approval presets + filename norm + scan expansion"
    (List.length ApprovalPresets.builtin_approval_presets = 3
     && ScanHomeJson.filename_norm_violations
          [ "codex_config_r14_crypto.ml"; "codex_config_live.ml" ]
        = [ "codex_config_r14_crypto.ml"; "codex_config_live.ml" ]
     && ScanHomeJson.filename_norm_violations
          [ "codex_config_home_directory.ml" ]
        = []
     && ScanHomeJson.scan_expansion_home_json_count = 25
     && ScanHomeJson.scan_registry_home_json_count = 169
     && ScanHomeJson.scan_registry_home_json_validate () = Ok ()
     && ScanHomeJson.scan_detail_home_json_complete ()
     && List.length ScanHomeJson.pending_differentials_home_json = 8
     && (let report = ScanHomeJson.precomputed_verify_home_json () in
         report.Interp.pr_mismatch = []
         && List.length report.Interp.pr_pending = 8));

  check "cli override vocabulary + legacy keys shape"
    (CliVocabulary.legacy_field_table_path_count = 295
     && CliOverrides.legacy_keys
          { CliOverrides.raw_overrides =
              [ "tui.whimsy=false"; "use_legacy_landlock=true" ] }
        = Ok
            [ "features.use_legacy_landlock";
              "tui.effects.starfield" ]);
  check "string truncation + template shape"
    (StringTemplate.truncate_middle_chars "abcdefghij" 4
     = "ab\xe2\x80\xa66 chars truncated\xe2\x80\xa6ij"
     && StringTemplate.render_template "Hi {{ name }}"
          [ ("name", "Codex") ]
        = Ok "Hi Codex");
  check "cli overrides scan expansion"
    (ScanCliOverrides.scan_expansion_cli_overrides_count = 24
     && ScanCliOverrides.scan_registry_cli_overrides_count = 193
     && ScanCliOverrides.scan_registry_cli_overrides_validate ()
        = Ok ()
     && ScanCliOverrides.scan_detail_cli_overrides_complete ()
     && List.length
          ScanCliOverrides.pending_differentials_cli_overrides
        = 8
     && (let report =
           ScanCliOverrides.precomputed_verify_cli_overrides ()
         in
         report.Interp.pr_mismatch = []
         && List.length report.Interp.pr_pending = 8));

  check "path utilities wsl + replace shape"
    (PathUtils.normalize_for_wsl_with_flag "/mnt/C/Users/Dev" true
     = "/mnt/c/users/dev"
     && PathUtils.replace_path_and_deduplicate
          [ "old"; "extra"; "old/child"; "new"; "extra" ] "old" "new"
        = [ "new"; "extra"; "old/child" ]
     && PathUtils.private_sddl PathUtils.Private_file "S-1-5-21-1"
        = "O:S-1-5-21-1D:P(A;;FA;;;S-1-5-21-1)");
  check "blocking lru cache + sha1 + elapsed shape"
    (BlockingCache.sha1_hex "abc"
     = "a9993e364706816aba3e25717850c26c9cd0d89d"
     && BlockingCache.format_elapsed_millis 59_999L = "60.00s"
     && BlockingCache.get_default_model_for_oss_provider "unknown"
        = None
     && (let cache = BlockingCache.blocking_lru_with_runtime 2 false in
         ignore (BlockingCache.blocking_insert cache "first" 1);
         BlockingCache.blocking_get cache "first" = None));
  check "capped buffer + path cache scan expansion"
    ((let buffer = CappedBuffer.capped_buffer_new 10 in
      CappedBuffer.push_chunk buffer "0123456789ab";
      CappedBuffer.buffer_to_bytes_with_omission_marker buffer
      = "01234\n... 2 bytes omitted ...\n789ab")
     && ScanPathCache.scan_expansion_path_cache_buffer_count = 24
     && ScanPathCache.scan_registry_path_cache_buffer_count = 217
     && ScanPathCache.scan_registry_path_cache_buffer_validate ()
        = Ok ()
     && ScanPathCache.scan_detail_path_cache_buffer_complete ()
     && List.length
          ScanPathCache.pending_differentials_path_cache_buffer
        = 8
     && (let report =
           ScanPathCache.precomputed_verify_path_cache_buffer ()
         in
         report.Interp.pr_mismatch = []
         && List.length report.Interp.pr_pending = 8));

  check "plugin namespace priority + slug shape"
    (PluginNamespace.plugin_priority_for_local_id "x@openai-bundled"
     = PluginNamespace.Priority_bundled
     && PluginNamespace.sanitize_slug "Hello, World!"
        = "hello--world"
     && PluginNamespace.sanitize_name "My App" = "my_app"
     && PluginNamespace.agent_plugin_schema_status
          "{\"$schema\":\"https://agent-plugins.org/schemas/1.0.0/plugin.schema.json\"}"
        = PluginNamespace.Schema_supported);
  check "sandbox summary + fuzzy matching shape"
    (SandboxSummary.summarize_permission_profile
       { SandboxSummary.has_full_disk_write_access = false;
         SandboxSummary.can_write_path = (fun _ -> true);
         SandboxSummary.cwd_is_opaque = false;
         SandboxSummary.cwd_convention =
           Some SandboxSummary.Convention_posix;
         SandboxSummary.inferred_native_path_string =
           (fun path -> path) }
       (SandboxSummary.read_only_profile
          SandboxSummary.Network_enabled)
       "/repo" [ "/repo" ]
     = "read-only (network access enabled)"
     && FuzzyMatching.fuzzy_match "hello" "hl"
        = Some ([ 0; 2 ], -99)
     && FuzzyMatching.fuzzy_match "anything" ""
        = Some ([], FuzzyMatching.i32_max));
  check "git discovery + sleep + rustls + scan expansion"
    (GitDiscovery.max_concurrent_root_probes = 8
     && (let inhibitor = SleepInhibition.sleep_inhibitor_new true in
         SleepInhibition.set_turn_running inhibitor true
         = SleepInhibition.Effect_acquire
         && SleepInhibition.is_turn_running inhibitor)
     && RustlsProvider.provider_supports_required_signature_scheme
          RustlsProvider.aws_lc_rs_default_provider
     && ScanPluginSandbox.scan_expansion_plugin_sandbox_discovery_count
        = 24
     && ScanPluginSandbox.scan_registry_plugin_sandbox_discovery_count
        = 241
     && ScanPluginSandbox.scan_registry_plugin_sandbox_discovery_validate
          ()
        = Ok ()
     && ScanPluginSandbox.scan_detail_plugin_sandbox_discovery_complete
          ()
     && List.length
          ScanPluginSandbox.pending_differentials_plugin_sandbox_discovery
        = 8
     && (let report =
           ScanPluginSandbox.precomputed_verify_plugin_sandbox_discovery
             ()
         in
         report.Interp.pr_mismatch = []
         && List.length report.Interp.pr_pending = 8));

  check "core census + utils partition shape"
    (ScanCensusOwnership.core_census_consistent ()
     && ScanCensusOwnership.utils_partition_complete ()
     && ScanCensusOwnership.core_census_totals.census_files
        = 149
     && ScanCensusOwnership.core_census_totals.census_fn = 1685
     && List.length ScanCensusOwnership.claimed_utilities = 23
     && List.length ScanCensusOwnership.other_track_utilities
        = 8);
  check "census ownership scan expansion"
    (ScanCensusOwnership.scan_expansion_census_ownership_count
     = 12
     && ScanCensusOwnership.scan_registry_census_ownership_count
        = 253
     && ScanCensusOwnership.scan_registry_census_ownership_validate
          ()
        = Ok ()
     && ScanCensusOwnership.scan_detail_census_ownership_complete
          ()
     && List.length
          ScanCensusOwnership.pending_differentials_census_ownership
        = 6
     && (let report =
           ScanCensusOwnership.precomputed_verify_census_ownership
             ()
         in
         report.Interp.pr_mismatch = []
         && List.length report.Interp.pr_pending = 6));

  (* ---- differential fix round: error shape + load validation ---- *)
  check "toml error wordings and spans"
    (let err src =
       match T.parse src with
       | Error e -> (e.message, e.line, e.column, e.span_length)
       | Ok _ -> ("<ok>", 0, 0, 0)
     in
     err "model = [\n" = ("unclosed array, expected `]`", 1, 10, 1)
     && err "= 1\n"
        = ( "unquoted keys cannot be empty, expected letters, numbers, \
             `-`, `_`",
            1, 1, 1 )
     && err "model=\"a\"\nmodel=\"b\"\n" = ("duplicate key", 2, 1, 5)
     && err "[a]\n[a]\n" = ("duplicate key", 2, 2, 1)
     && err "model = \"x\n"
        = ("invalid basic string, expected `\"`", 1, 11, 1)
     && err "model = {a=1\n"
        = ("unclosed inline table, expected `}`", 1, 13, 1)
     && err "model = 01\n"
        = ("unexpected leading zero, expected nothing", 1, 9, 1)
     && err "model = tru\n"
        = ("invalid boolean, expected `true`", 1, 9, 3)
     && (match T.parse "model={a=1,}\n" with Ok _ -> true | Error _ -> false));
  check "bootstrap error chain rendering"
    (Diagnostics.render_bootstrap_decode_error ~path:[ "model" ]
       ~message:"invalid type: integer `123`, expected a string"
     = "Error: failed to load bootstrap configuration\n\nCaused by:\n    \
        invalid type: integer `123`, expected a string\n    in `model`\n    "
     && (match T.parse "model = [\n" with
         | Error e ->
             Diagnostics.render_bootstrap_toml_error
               ~path:"/home/config.toml" ~contents:"model = [\n" e
             = "Error: failed to load bootstrap configuration\n\nCaused \
                by:\n    0: /home/config.toml:1:10: unclosed array, \
                expected `]`\n    1: TOML parse error at line 1, column \
                10\n         |\n       1 | model = [\n         |          \
                ^\n       unclosed array, expected `]`\n       "
         | Ok _ -> false)
     && Diagnostics.render_codex_home_error
          "CODEX_HOME points to \"/nope\", but that path does not exist"
        = "WARNING: proceeding, even though we could not create PATH \
           aliases: CODEX_HOME points to \"/nope\", but that path does \
           not exist\nError: failed to resolve CODEX_HOME\n\nCaused by:\n    \
           CODEX_HOME points to \"/nope\", but that path does not exist");
  check "typed decode validation and nested paths"
    (let decode src =
       match T.parse src with
       | Ok v -> Ty.decode v
       | Error e -> failwith e.message
     in
     (match decode "[features]\napps = \"yes\"\n" with
      | Error e ->
          e.path = [ "features"; "apps" ]
          && e.message
             = "invalid type: string \"yes\", expected a boolean"
      | Ok _ -> false)
     && (match decode "[features]\ncode_mode = \"yes\"\n" with
         | Error e ->
             e.path = [ "features"; "code_mode" ]
             && e.message
                = "data did not match any variant of untagged enum \
                   FeatureToml"
         | Ok _ -> false)
     && (match
           decode
             "[model_providers.custom]\nwire_api = \"bogus\"\n"
         with
         | Error e ->
             e.path = [ "model_providers"; "custom"; "wire_api" ]
             && e.message
                = "unknown variant `bogus`, expected `responses`"
         | Ok _ -> false)
     && (match decode "[mcp_servers.x]\ncommand = 123\n" with
         | Error e ->
             e.path = [ "mcp_servers"; "x"; "command" ]
             && e.message
                = "invalid type: integer `123`, expected a string"
         | Ok _ -> false)
     && (match decode "model = 123\n" with
         | Error e ->
             e.message
             = "invalid type: integer `123`, expected a string"
         | Ok _ -> false)
     && (match decode "mcp_oauth_callback_port = 70000\n" with
         | Error e ->
             e.message = "invalid value: integer `70000`, expected u16"
         | Ok _ -> false));
  check "loader derives project trust from user config"
    (let base =
       Filename.concat (Filename.get_temp_dir_name ())
         (Printf.sprintf "occx-config-trust-%d" (Unix.getpid ()))
     in
     let home = Filename.concat base "home" in
     let work = Filename.concat base "work" in
     let mkdir_p dir =
       let rec go d =
         if d <> "/" && d <> "." && not (Sys.file_exists d) then begin
           go (Filename.dirname d);
           Unix.mkdir d 0o755
         end
       in
       go dir
     in
     mkdir_p home;
     mkdir_p (Filename.concat work ".codex");
     let write path contents =
       let oc = open_out_bin path in
       output_string oc contents;
       close_out oc
     in
     write
       (Filename.concat (Filename.concat work ".codex") "config.toml")
       "unknown_project_field = 1\n";
     let load_with trust =
       write (Filename.concat home "config.toml")
         (Printf.sprintf "[projects.\"%s\"]\ntrust_level = \"%s\"\n" work
            trust);
       L.load
         {
           (L.default_options ~codex_home:home) with
           cwd = Some work;
           system_config_path = Filename.concat base "no-system.toml";
           system_requirements_path =
             Filename.concat base "no-requirements.toml";
           legacy_managed_config_path =
             Filename.concat base "no-managed.toml";
         }
     in
     (match load_with "trusted" with
      | Ok result ->
          result.project_trust = Some Ty.Trusted
          && result.warnings
             = [
                 Printf.sprintf
                   "Codex is ignoring 1 unrecognized configuration \
                    setting. Check for typos or deprecated settings.\n\
                    \  project (%s/.codex/config.toml): \
                    `unknown_project_field` is ignored."
                   work;
               ]
      | Error _ -> false)
     && (match load_with "untrusted" with
         | Ok result ->
             result.project_trust = Some Ty.Untrusted
             && result.warnings = []
             && T.get "unknown_project_field" result.effective = None
         | Error _ -> false));
  check "features and mcp write-back entry points"
    (let home =
       Filename.concat (Filename.get_temp_dir_name ())
         (Printf.sprintf "occx-config-writeback-%d" (Unix.getpid ()))
     in
     (try Unix.mkdir home 0o755 with Unix.Unix_error _ -> ());
     let config = Filename.concat home "config.toml" in
     (try Sys.remove config with Sys_error _ -> ());
     Edit.set_feature_enabled ~codex_home:home ~key:"apps" ~enabled:true
     = Ok "Enabled feature `apps` in config.toml."
     && (let ic = open_in_bin config in
         let contents = really_input_string ic (in_channel_length ic) in
         close_in ic;
         contents = "[features]\napps = true\n")
     && Edit.set_feature_enabled ~codex_home:home
          ~key:"no_such_feature_xyz" ~enabled:true
        = Error "Error: Unknown feature flag: no_such_feature_xyz"
     && Edit.add_mcp_server ~codex_home:home ~name:"fs"
          ~command:"npx" ~args:[ "-y"; "server" ]
        = Ok "Added global MCP server 'fs'."
     && Edit.remove_mcp_server ~codex_home:home ~name:"fs"
        = Ok "Removed global MCP server 'fs'."
     && Edit.remove_mcp_server ~codex_home:home ~name:"fs"
        = Ok "No MCP server named 'fs' found.");

  check "fix2 origins + version digest + read shaping"
    (let user =
       LayerSource.make_layer
         (LayerSource.User { file = "/home/u/.codex/config.toml"; profile = None })
         (parse_exn "model = \"gpt-x\"\n[features]\napps = true\n[tui]\nstatus_line = [\"model\"]\n")
     in
     let system =
       LayerSource.make_layer
         (LayerSource.System { file = "/etc/codex/config.toml" })
         (parse_exn "model = \"sys\"\nsandbox_mode = \"read-only\"\n")
     in
     let packaged =
       LayerSource.make_layer
         (LayerSource.Packaged_defaults { file = "defaults.toml" })
         (parse_exn "file_opener = \"vscode\"\n")
     in
     let layers = [ packaged; system; user ] in
     let origins = Origins.origins ~allows:(fun _ -> true) layers in
     let origin_of path = List.assoc_opt path origins in
     (match origin_of "model" with
      | Some meta ->
          meta.Origins.name
          = LayerSource.User
              { file = "/home/u/.codex/config.toml"; profile = None }
          && meta.Origins.version
             = "sha256:cbe9262ae880d3ed33ba6d0c23279b3adafaa5f12c31a4a7631f25cfcbacab07"
      | None -> false)
     && List.mem_assoc "features.apps" origins
     && List.mem_assoc "tui.status_line.0" origins
     && List.mem_assoc "sandbox_mode" origins
     && Origins.version_for_toml (parse_exn "")
        = "sha256:44136fa355b3678a1146ad16f7e8649e94fb4fc21fe77e8310c060f61caaff8a"
     && (let read_origins =
           Origins.config_read_origins ~allows:(fun _ -> true)
             ~exclude_origins:false ~exact_requirement:(fun _ -> None)
             ~apps_origins:[] layers
         in
         not (List.mem_assoc "file_opener" read_origins)
         && List.mem_assoc "model" read_origins)
     && Origins.config_read_origins ~allows:(fun _ -> true)
          ~exclude_origins:true ~exact_requirement:(fun _ -> None)
          ~apps_origins:[] layers
        = []
     && List.length (Origins.config_read_layers layers) = 2
     && Origins.flattened_leaf_keys user.LayerSource.config
        = [ "features.apps"; "model"; "tui.status_line.0" ]);
  check "fix2 config write decision"
    (let user_file = "/home/u/.codex/config.toml" in
     let user =
       LayerSource.make_layer
         (LayerSource.User { file = user_file; profile = None })
         (parse_exn "model = \"a\"\n")
     in
     let session =
       LayerSource.make_layer LayerSource.Session_flags
         (parse_exn "model = \"session\"\n")
     in
     let decide ?expected_version edits =
       Origins.apply_edits_decision ~allows:(fun _ -> true)
         ~strict_config:false ~exact_requirement:(fun _ -> None)
         ~check_provider:(fun _ -> None)
         ~validate_shell_env:(fun _ -> Ok ())
         ~validate_candidate:(fun ~user_config:_ ~written_features:_
                                ~parsed_segments:_ -> Ok ())
         ~validate_effective:(fun ~user_config:_ ~effective:_
                                ~updated_layers:_ -> Ok ())
         ~redact_otel:(fun otel -> otel)
         ~layers:[ user; session ] ~allowed_path:user_file
         ~provided_path:user_file ~expected_version ~edits
     in
     (match
        decide
          [ ("model", Some (T.String "b"), Origins.Replace) ]
      with
      | Ok response ->
          response.Origins.status = Origins.Write_ok_overridden
          && (match response.Origins.overridden_metadata with
              | Some meta ->
                  meta.Origins.message = "Overridden by session flags"
                  && meta.Origins.effective_value = Some (T.String "session")
              | None -> false)
          && response.Origins.version
             = Origins.version_for_toml response.Origins.user_config
      | Error _ -> false)
     && (match
           decide ~expected_version:"sha256:stale"
             [ ("model", Some (T.String "b"), Origins.Replace) ]
         with
         | Error e ->
             e.Origins.code = "configVersionConflict"
             && e.Origins.message
                = "Configuration was modified since last read. Fetch latest version and retry."
         | Ok _ -> false)
     && (match decide [ ("profile", Some (T.String "x"), Origins.Replace) ] with
         | Error e -> e.Origins.code = "configValidationError"
         | Ok _ -> false)
     && Origins.parse_key_path "a.\"b.c\".d" = Ok [ "a"; "b.c"; "d" ]
     && Origins.parse_key_path "a..b" = Error "keyPath segments must not be empty"
     && Origins.parse_key_path "  " = Error "keyPath must not be empty");
  check "fix2 trust first-layer + exec rendering"
    (let base =
       Filename.concat (Filename.get_temp_dir_name ())
         (Printf.sprintf "occx-config-fix2-%d" (Unix.getpid ()))
     in
     let home = Filename.concat base "home" in
     let work = Filename.concat base "work" in
     let mkdir_p dir =
       let rec go d =
         if d <> "/" && d <> "." && not (Sys.file_exists d) then begin
           go (Filename.dirname d);
           Unix.mkdir d 0o755
         end
       in
       go dir
     in
     mkdir_p home;
     mkdir_p work;
     let write path contents =
       let oc = open_out_bin path in
       output_string oc contents;
       close_out oc
     in
     let options =
       {
         (L.default_options ~codex_home:home) with
         cwd = Some work;
         system_config_path = Filename.concat base "no-system.toml";
         system_requirements_path =
           Filename.concat base "no-requirements.toml";
         legacy_managed_config_path = Filename.concat base "no-managed.toml";
       }
     in
     write (Filename.concat home "config.toml")
       "[projects.\"/tmp/x\"]\ntrust_level = \"bogus\"\n";
     (match L.load_detailed options with
      | Error e ->
          let config = Filename.concat home "config.toml" in
          e.Diagnostics.bootstrap_rendered
          = Printf.sprintf
              "Error: failed to load bootstrap configuration\n\nCaused by:\n    0: %s:2:15: unknown variant `bogus`, expected `trusted` or `untrusted`\n    1: unknown variant `bogus`, expected `trusted` or `untrusted`\n       in `projects./tmp/x.trust_level`\n       "
              config
          && e.Diagnostics.exec_rendered
             = Printf.sprintf
                 "Error loading config.toml:\n%s:2:15: unknown variant `bogus`, expected `trusted` or `untrusted`\n  |\n2 | trust_level = \"bogus\"\n  |               ^^^^^^^"
                 config
      | Ok _ -> false)
     && (write (Filename.concat home "config.toml") "model = 123\n";
         match L.load_detailed options with
         | Error e ->
             e.Diagnostics.exec_rendered
             = "Error loading config.toml: invalid type: integer `123`, expected a string\nin `model`\n"
         | Ok _ -> false)
     && (write (Filename.concat home "config.toml")
           "project_root_markers = [123]\n";
         match L.load_detailed options with
         | Error e ->
             let config = Filename.concat home "config.toml" in
             e.Diagnostics.bootstrap_rendered
             = Printf.sprintf
                 "Error: failed to load bootstrap configuration\n\nCaused by:\n    %s:1:25: invalid type: integer `123`, expected a string"
                 config
         | Ok _ -> false));

  (* Fix round 3: required layers always in the stack (empty
     CODEX_HOME still lists user + system layers, as oracle
     config/read does), toml_edit decor-prefix removal on table
     delete, mcp parent-table prune, and the mcp add --env/--url
     write-back entries with login-hint decision. *)
  (let base =
       Filename.concat (Filename.get_temp_dir_name ())
         ("occx-config-fix3-" ^ string_of_int (Unix.getpid ()))
     in
     let home = Filename.concat base "home" in
     let rec mkdir_p dir =
       if dir <> "/" && dir <> "." && not (Sys.file_exists dir) then begin
         mkdir_p (Filename.dirname dir);
         Unix.mkdir dir 0o755
       end
     in
     mkdir_p home;
     let read path =
       let ic = open_in_bin path in
       let s = really_input_string ic (in_channel_length ic) in
       close_in ic;
       s
     in
     let write path contents =
       let oc = open_out_bin path in
       output_string oc contents;
       close_out oc
     in
     let options =
       {
         (L.default_options ~codex_home:home) with
         system_config_path = Filename.concat base "no-system.toml";
         system_requirements_path =
           Filename.concat base "no-requirements.toml";
         legacy_managed_config_path =
           Filename.concat base "no-managed.toml";
       }
     in
     let layer_names result =
       List.map
         (fun (layer : LayerSource.config_layer) ->
           match layer.name with
           | LayerSource.System _ -> "system"
           | LayerSource.User _ -> "user"
           | LayerSource.Packaged_defaults _ -> "packaged"
           | _ -> "other")
         result.L.layers
     in
     check "required system and user layers present"
       (match L.load options with
      | Ok result ->
          List.mem "system" (layer_names result)
          && List.mem "user" (layer_names result)
      | Error _ -> false);
     check "required profile layer under ignore_user_config"
       (match
           L.load
             {
               options with
               ignore_user_config = true;
               profile = Some "work";
             }
         with
         | Ok result ->
             List.length
               (List.filter
                  (fun n -> n = "user")
                  (layer_names result))
             = 2
         | Error _ -> false);
     check "table decor prefix removed with table"
       (fst
          (Edit.remove_table
             "model = \"x\"\n\n# server comment\n[mcp_servers.t1]\n\
              command = \"c\"\n\n[features]\napps = true\n"
             [ "mcp_servers"; "t1" ])
        = "model = \"x\"\n\n[features]\napps = true\n"
        && fst
          (Edit.remove_table "# hi\n[mcp_servers.t1]\ncommand = \"c\"\n"
             [ "mcp_servers"; "t1" ])
        = "");
     check "table removal sibling decor rules"
       (fst
          (Edit.remove_table
             "[mcp_servers.a]\ncommand = \"a\"\n\n# about b\n\
              [mcp_servers.b]\ncommand = \"b\"\n"
             [ "mcp_servers"; "a" ])
        = "[mcp_servers.b]\ncommand = \"b\"\n"
        && fst
             (Edit.remove_table
                "[mcp_servers.a]\ncommand = \"a\"\n\n[mcp_servers.b]\n\
                 command = \"b\"\n\n# about c\n[mcp_servers.c]\n\
                 command = \"c\"\n"
                [ "mcp_servers"; "b" ])
           = "[mcp_servers.a]\ncommand = \"a\"\n\n[mcp_servers.c]\n\
              command = \"c\"\n"
        && fst
             (Edit.remove_table
                "[features]\napps = true\n\n[mcp_servers.t1]\n\
                 command = \"c\"\n\n# trailing\n"
                [ "mcp_servers"; "t1" ])
           = "[features]\napps = true\n\n# trailing\n");
     check "mcp remove prunes empty parent table"
       (write (Filename.concat home "config.toml")
           "[mcp_servers]\n\n[mcp_servers.t1]\ncommand = \"c\"\n";
         match Edit.remove_mcp_server ~codex_home:home ~name:"t1" with
         | Ok _ -> read (Filename.concat home "config.toml") = ""
         | Error _ -> false);
     check "mcp add --env write-back"
       (write (Filename.concat home "config.toml") "";
         match
           Edit.add_mcp_server_full ~codex_home:home ~name:"t1"
             ~command:"cmd1" ~args:[] ~env:[ ("A", "1"); ("B", "2") ]
         with
         | Ok outcome ->
             outcome.Edit.login_hint = None
             && read (Filename.concat home "config.toml")
                = "[mcp_servers.t1]\ncommand = \"cmd1\"\n\n\
                   [mcp_servers.t1.env]\nA = \"1\"\nB = \"2\"\n"
         | Error _ -> false);
     check "mcp add --url bearer write-back"
       (match
           Edit.add_mcp_server_url ~codex_home:home ~name:"r1"
             ~url:"https://example.invalid/mcp"
             ~bearer_token_env_var:(Some "MY_TOKEN")
         with
         | Ok outcome ->
             outcome.Edit.login_hint = None
             && read (Filename.concat home "config.toml")
                = "[mcp_servers.t1]\ncommand = \"cmd1\"\n\n\
                   [mcp_servers.t1.env]\nA = \"1\"\nB = \"2\"\n\n\
                   [mcp_servers.r1]\n\
                   url = \"https://example.invalid/mcp\"\n\
                   bearer_token_env_var = \"MY_TOKEN\"\n"
         | Error _ -> false);
     check "mcp add --url login hint"
       (match
           Edit.add_mcp_server_url ~codex_home:home ~name:"r2"
             ~url:"https://example.invalid/mcp"
             ~bearer_token_env_var:None
         with
         | Ok outcome ->
             outcome.Edit.login_hint
             = Some
                 "MCP server may or may not require login. Run `codex \
                  mcp login r2` to login."
         | Error _ -> false));
  (* Fix round 4: mcp add --env alphabetical write-back with
     last-value dedup (oracle-probed), regex_lite span widths,
     forced_login_method stored-auth visibility, and mcp
     list/get text rendering. *)
  (let base =
       Filename.concat (Filename.get_temp_dir_name ())
         ("occx-config-fix4-" ^ string_of_int (Unix.getpid ()))
     in
     let home = Filename.concat base "home" in
     let rec mkdir_p dir =
       if dir <> "/" && dir <> "." && not (Sys.file_exists dir)
       then begin
         mkdir_p (Filename.dirname dir);
         Unix.mkdir dir 0o755
       end
     in
     mkdir_p home;
     let read path =
       let ic = open_in_bin path in
       let s = really_input_string ic (in_channel_length ic) in
       close_in ic;
       s
     in
     check "mcp add --env sorted, repeated key last wins"
       (match
          Edit.add_mcp_server_full ~codex_home:home ~name:"t"
            ~command:"cmd" ~args:[]
            ~env:
              [ ("ZULU", "1"); ("ALPHA", "2"); ("ZULU", "3") ]
        with
       | Ok _ ->
           read (Filename.concat home "config.toml")
           = "[mcp_servers.t]\ncommand = \"cmd\"\n\n\
              [mcp_servers.t.env]\nALPHA = \"2\"\nZULU = \"3\"\n"
       | Error _ -> false);
     let regex_error expression =
       match
         Mcp.validate_value_matcher (Mcp.Regex { expression })
       with
       | Error e -> e
       | Ok () -> ""
     in
     check "regex_lite look-around span width"
       (regex_error "(?=a)"
        = "invalid regex `(?=a)`: regex parse error:\n    (?=a)\n    ^^^\nerror: look-around, including look-ahead and look-behind, is not supported");
     check "regex_lite look-behind span width"
       (regex_error "x(?<!a)"
        = "invalid regex `x(?<!a)`: regex parse error:\n    x(?<!a)\n     ^^^^\nerror: look-around, including look-ahead and look-behind, is not supported");
     check "regex_lite unclosed group/class opener caret"
       (regex_error "(a"
        = "invalid regex `(a`: regex parse error:\n    (a\n    ^\nerror: unclosed group"
        && regex_error "[a"
           = "invalid regex `[a`: regex parse error:\n    [a\n    ^\nerror: unclosed character class");
     check "regex_lite escape and range span widths"
       (regex_error "\\y"
        = "invalid regex `\\y`: regex parse error:\n    \\y\n    ^^\nerror: unrecognized escape sequence"
        && regex_error "[z-a]"
           = "invalid regex `[z-a]`: regex parse error:\n    [z-a]\n     ^^^\nerror: invalid character class range, the start must be <= the end");
     check "regex_lite counted repetition span and wording"
       (regex_error "a{2,1}"
        = "invalid regex `a{2,1}`: regex parse error:\n    a{2,1}\n     ^^^^^\nerror: the range start is greater than the range end in a counted repetition");
     check "regex_lite unicode class span width"
       (regex_error "\\p{Nope}"
        = "invalid regex `\\p{Nope}`: regex parse error:\n    \\p{Nope}\n    ^^^^^^^^\nerror: unrecognized Unicode property name");
     let policy =
       {
         Ext.allowed_login_methods = None;
         Ext.allowed_chatgpt_workspaces = None;
       }
     in
     check "forced_login_method hides stored api key"
       (not
          (Ext.stored_auth_visible policy
             ~forced_login_method:(Some "chatgpt")
             ~forced_workspaces:None ~mode:"apikey")
        && Ext.stored_auth_visible policy
             ~forced_login_method:(Some "chatgpt")
             ~forced_workspaces:None ~mode:"chatgpt"
        && Ext.stored_auth_visible policy
             ~forced_login_method:(Some "api")
             ~forced_workspaces:None ~mode:"bedrockApiKey"
        && not
             (Ext.stored_auth_visible policy
                ~forced_login_method:(Some "api")
                ~forced_workspaces:None
                ~mode:"personalAccessToken")
        && Ext.forced_login_method_violation
             ~forced_login_method:(Some "chatgpt") ~mode:"apikey"
           = Some
               "ChatGPT login is required, but an API key is \
                currently being used. Logging out.");
     check "mcp list text rendering"
       (McpText.render_mcp_list
          ~stdio:
            [
              {
                McpText.stdio_name = "t";
                stdio_command = "cmd";
                stdio_args = [];
                stdio_env = None;
                stdio_env_vars = [ "FOO" ];
                stdio_cwd = None;
                stdio_enabled = true;
                stdio_disabled_reason = None;
                stdio_auth_status = "unsupported";
              };
            ]
          ~http:[]
        = "Name  Command  Args  Env        Cwd  Status   Auth       \n\
           t     cmd      -     FOO=*****  -    enabled  Unsupported");
     check "mcp get text rendering"
       (McpText.render_mcp_get
          {
            McpText.get_name = "t";
            get_enabled = true;
            get_disabled_reason = None;
            get_enabled_tools = None;
            get_disabled_tools = None;
            get_transport =
              McpText.Get_http
                {
                  url = "https://example.com/mcp";
                  bearer_token_env_var = Some "TOK";
                  http_headers = None;
                  env_http_headers = None;
                  http_headers_helper = false;
                  http_headers_helper_env_vars = [];
                };
            get_startup_timeout_sec = None;
            get_tool_timeout_sec = None;
            get_default_tools_approval_mode = None;
            get_profile_settings_file = None;
          }
        = "t\n  enabled: true\n  transport: streamable_http\n  \
           url: https://example.com/mcp\n  \
           bearer_token_env_var: TOK\n  http_headers: -\n  \
           env_http_headers: -\n  http_headers_helper: -\n  \
           remove: codex mcp remove t"));


  check "document-order field validation (fix round 5)"
    (let decode src =
       match T.parse src with
       | Ok v -> Ty.decode v
       | Error e -> Error { Ty.path = []; message = e.message }
     in
     let err_path src =
       match decode src with Error e -> Some (e.Ty.path, e.Ty.message) | Ok _ -> None
     in
     err_path "analytics = { enabled = \"yes\" }\nmodel = 123\n"
     = Some
         ( [ "analytics"; "enabled" ],
           "invalid type: string \"yes\", expected a boolean" )
     && err_path "model = 123\nanalytics = { enabled = \"yes\" }\n"
        = Some ([ "model" ], "invalid type: integer `123`, expected a string")
     && err_path "tui = { notifications = \"bogus\" }\n"
        = Some
            ( [ "tui" ],
              "data did not match any variant of untagged enum Notifications" )
     && err_path "otel = { exporter = \"bogus\" }\n"
        = Some
            ( [ "otel"; "exporter" ],
              "unknown variant `bogus`, expected one of `none`, `gateway`, \
               `statsig`, `otlp-http`, `otlp-grpc`" )
     && err_path "daybreak = 1.5\n"
        = Some
            ( [ "daybreak" ],
              "invalid type: floating point `1.5`, expected a boolean" )
     && err_path "sqlite_home = 1.5\n"
        = Some
            ( [ "sqlite_home" ],
              "invalid type: floating point `1.5`, expected path string" )
     && err_path "goals = { max_goal_token_budget = 0 }\n"
        = Some
            ( [ "goals"; "max_goal_token_budget" ],
              "invalid value: integer `0`, expected a nonzero u64" )
     && err_path "mcp_enterprise_managed_auth = {}\n"
        = Some ([ "mcp_enterprise_managed_auth" ], "missing field `idp`")
     && (match
           decode
             "analytics = { enabled = false }\n[tui]\nnotifications = \
              [\"agent-turn-complete\"]\n[otel]\nexporter = \"none\"\n"
         with
         | Ok _ -> true
         | Error _ -> false));


  check "nested table validation (fix round 6)"
    (let decode src =
       match T.parse src with
       | Ok v -> Ty.decode v
       | Error e -> Error { Ty.path = []; message = e.message }
     in
     let err_path src =
       match decode src with
       | Error e -> Some (e.Ty.path, e.Ty.message)
       | Ok _ -> None
     in
     let ok src = match decode src with Ok _ -> true | Error _ -> false in
     err_path "[tui.effects]\nstarfield = \"yes\"\n"
     = Some
         ( [ "tui"; "effects"; "starfield" ],
           "invalid type: string \"yes\", expected a boolean" )
     && err_path "[tui.presets.p1]\nlabel = \"x\"\n"
        = Some ([ "tui"; "presets"; "p1" ], "missing field `input`")
     && err_path "[tui.model_availability_nux]\nfoo = \"yes\"\n"
        = Some
            ( [ "tui"; "model_availability_nux" ],
              "invalid type: string \"yes\", expected u32" )
     && err_path "[browser_use.default_origin_policy]\naccess = \"bogus\"\n"
        = Some
            ( [ "browser_use"; "default_origin_policy"; "access" ],
              "unknown variant `bogus`, expected `allow` or `deny`" )
     && err_path "[permissions.p1]\ndescription = 1.5\n"
        = Some
            ( [ "permissions" ],
              "invalid type: floating point `1.5`, expected a string" )
     && err_path "[permissions.p1.filesystem]\n\"/tmp\" = \"bogus\"\n"
        = Some
            ( [ "permissions" ],
              "data did not match any variant of untagged enum \
               FilesystemPermissionToml" )
     && err_path "[apps.myapp]\nenabled = \"yes\"\n"
        = Some
            ( [ "apps" ],
              "invalid type: string \"yes\", expected a boolean" )
     && err_path
          "[mcp_enterprise_managed_auth.idp]\nissuer = \"https://e.com\"\n"
        = Some
            ( [ "mcp_enterprise_managed_auth"; "idp" ],
              "missing field `client_id`" )
     && err_path "[tools.web_search]\ncontext_size = \"bogus\"\n"
        = Some
            ( [ "tools"; "web_search" ],
              "data did not match any variant of untagged enum \
               WebSearchToolConfigInput" )
     && err_path
          "[[tool_suggest.discoverables]]\ntype = \"bogus\"\nid = \"x\"\n"
        = Some
            ( [ "tool_suggest"; "discoverables"; "type" ],
              "unknown variant `bogus`, expected `connector` or `plugin`" )
     && err_path "[[skills.config]]\nname = \"x\"\n"
        = Some ([ "skills"; "config" ], "missing field `enabled`")
     && err_path "[otel.tool_result]\nmax_bytes = \"yes\"\n"
        = Some
            ( [ "otel"; "tool_result"; "max_bytes" ],
              "invalid type: string \"yes\", expected usize" )
     && err_path "[otel.exporter.otlp-http.tls]\nca-certificate = 1.5\n"
        = Some
            ( [ "otel"; "exporter"; "tls"; "ca-certificate" ],
              "invalid type: floating point `1.5`, expected path \
               string" )
     (* pass 16: present-field error now beats missing endpoint
        (source serde order); oracle predates otel tls
        validation and answers missing endpoint / accepts the
        float -- registered drift cfg-289, not copied-old.
        Round 70: the tls key is the kebab rename; the
        snake_case Rust field name is an unknown key *)
     && err_path "[[hooks.PreToolUse]]\nmatcher = 1.5\n"
        = Some
            ( [ "hooks" ],
              "invalid type: floating point `1.5`, expected a string" )
     && ok "[tools]\nweb_search = true\n"
     && ok
          "[permissions.p1.filesystem]\n\"/tmp\" = \"read\"\n\
           [permissions.p1.network.domains]\n\"example.com\" = \"allow\"\n"
     && ok
          "[[hooks.PreToolUse]]\nmatcher = \"Bash\"\n\
           [[hooks.PreToolUse.hooks]]\ntype = \"command\"\n\
           command = \"echo hi\"\n"
     && ok "[tui.presets.\"1\"]\ninput = \"hi\"\nlabel = \"x\"\n"
     && ok
          "[browser_use.default_origin_policy]\naccess = \"allow\"\n\
           [computer_use.macos.bundle_ids]\n\"com.x\" = \"deny\"\n\
           [tools.web_search]\ncontext_size = \"low\"\n\
           [tools.web_search.location]\ncountry = \"US\"\n\
           [skills.bundled]\nenabled = false\n\
           [otel.exporter.otlp-http]\nendpoint = \
           \"https://example.com\"\nprotocol = \"json\"\n\
           [otel.exporter.otlp-http.tls]\nca-certificate = \
           \"/tmp/ca.pem\"\n[apps.myapp]\nenabled = true\n\
           omit_tools_from = [\"direct\"]\n");


  check "client config semantic validation (fix round 6)"
    (let validate src =
       match T.parse src with
       | Error e -> Error e.message
       | Ok v -> (
           match Ty.decode v with
           | Error e -> Error e.Ty.message
           | Ok cfg -> L.validate_client_config cfg)
     in
     validate "approval_policy = \"untrusted\"\n"
     = Error
         "approval_policy = \"untrusted\" is no longer supported; remove \
          this setting"
     && validate "[tui.presets.p1]\ninput = \"hi\"\n"
        = Error "tui.presets.p1: slot must be a single digit from 0 to 9"
     && validate "[tui.presets.\"1\"]\ninput = \"!ls\"\n"
        = Error
            "tui.presets.1: Presets support prompts and slash commands, \
             not shell commands."
     && validate "[permissions.p1]\ndescription = \"d\"\n"
        = Error
            "config defines `[permissions]` profiles but does not set \
             `default_permissions`"
     && validate "default_permissions = \"nope\"\n"
        = Error "default_permissions requires a `[permissions]` table"
     && validate
          "default_permissions = \"p1\"\n[permissions.p1]\nextends = \
           \"p2\"\n[permissions.p2]\nextends = \"p1\"\n"
        = Error
            "permissions profile inheritance cycle detected: p1 -> p2 \
             -> p1"
     && validate
          "sandbox_mode = \"read-only\"\n[permissions.p1]\ndescription \
           = \"d\"\n"
        = Ok ()
     && validate "default_permissions = \":read-only\"\n" = Ok ());

  check "transport/provider/agents/granular validation (fix round 7)"
    (let decode src =
       match T.parse src with
       | Ok v -> Ty.decode v
       | Error e -> Error { Ty.path = []; message = e.message }
     in
     let err_path src =
       match decode src with
       | Error e -> Some (e.Ty.path, e.Ty.message)
       | Ok _ -> None
     in
     let ok src = match decode src with Ok _ -> true | Error _ -> false in
     err_path
       "approval_policy = { granular = { sandbox_approval = true } }\n"
     = Some ([ "approval_policy" ], "missing field `rules`")
     && err_path
          "approval_policy = { granular = { sandbox_approval = \"y\", \
           rules = true, mcp_elicitations = true } }\n"
        = Some
            ( [ "approval_policy"; "sandbox_approval" ],
              "invalid type: string \"y\", expected a boolean" )
     && ok
          "approval_policy = { granular = { sandbox_approval = true, \
           rules = true, mcp_elicitations = false } }\n"
     && err_path "[mcp_servers.x]\ncommand = \"/bin/true\"\nurl = \
                  \"https://e.com\"\n"
        = Some
            ( [ "mcp_servers"; "x" ], "url is not supported for stdio" )
     && err_path "[mcp_servers.x]\n"
        = Some ([ "mcp_servers"; "x" ], "invalid transport")
     && err_path
          "[mcp_servers.x]\nurl = \"https://e.com\"\nargs = [\"a\"]\n"
        = Some
            ( [ "mcp_servers"; "x" ],
              "args is not supported for streamable_http" )
     && err_path
          "[mcp_servers.x]\ncommand = \"/bin/true\"\n\
           startup_timeout_sec = -1\n"
        = Some
            ( [ "mcp_servers"; "x" ],
              "cannot convert float seconds to Duration: value is \
               negative" )
     && err_path
          "[mcp_servers.x]\ncommand = \"/bin/true\"\n\
           tool_timeout_sec = -2.5\n"
        = Some
            ( [ "mcp_servers"; "x"; "tool_timeout_sec" ],
              "cannot convert float seconds to Duration: value is \
               negative" )
     && err_path
          "[mcp_servers.x]\ncommand = \"/bin/true\"\nenv_vars = \
           [{ name = \"A\", source = \"bogus\" }]\n"
        = Some
            ( [ "mcp_servers"; "x" ],
              "unsupported env_vars source `bogus`; expected `local` \
               or `remote`" )
     && err_path
          "[mcp_servers.x]\nurl = \"https://e.com\"\n\
           [mcp_servers.x.oauth]\nclient_secret = \"s\"\n"
        = Some
            ( [ "mcp_servers"; "x" ],
              "oauth.client_secret requires oauth.client_id" )
     && err_path
          "[mcp_servers.x]\ncommand = \"/bin/true\"\n\
           tool_input_schema_max_bytes = 0\n"
        = Some
            ( [ "mcp_servers"; "x"; "tool_input_schema_max_bytes" ],
              "invalid value: integer `0`, expected a nonzero usize" )
     && err_path "[model_providers.x]\nbase_url = \"https://e.com\"\n"
        = Some
            ( [ "model_providers" ],
              "model_providers.x: provider name must not be empty" )
     && err_path
          "[model_providers.ollama]\nname = \"x\"\nbase_url = \
           \"https://e.com\"\n"
        = Some
            ( [ "model_providers" ],
              "model_providers contains reserved built-in provider \
               IDs: `ollama`. Built-in providers cannot be overridden. \
               Rename your custom provider (for example, \
               `openai-custom`)." )
     && err_path
          "[model_providers.x]\nname = \"x\"\n[model_providers.x.aws]\n\
           region = \"us\"\n"
        = Some
            ( [ "model_providers" ],
              "model_providers.x: provider aws is only supported for \
               `amazon-bedrock` or `amazon-bedrock-runtime`" )
     && ok "[model_providers.amazon-bedrock]\nbase_url = \"https://e.com\"\n"
     && err_path "[agents]\nbogus_key = 1\n"
        = Some
            ( [ "agents" ],
              "invalid type: integer `1`, expected struct AgentRoleToml" )
     && err_path "[agents.researcher]\ndescription = 1\n"
        = Some
            ( [ "agents" ],
              "invalid type: integer `1`, expected a string" )
     && ok "[agents.researcher]\ndescription = \"d\"\n"
     && ok "[agents.roles.researcher]\ndescription = 1\n"
     && ok "[agents]\nmax_threads = 2\n");

  check "structured features + load semantics (fix round 8)"
    (let decode src =
       match T.parse src with
       | Ok v -> Ty.decode v
       | Error e -> Error { Ty.path = []; message = e.message }
     in
     let err_path src =
       match decode src with
       | Error e -> Some (e.Ty.path, e.Ty.message)
       | Ok _ -> None
     in
     let ok src = match decode src with Ok _ -> true | Error _ -> false in
     let semantic src =
       match decode src with
       | Ok cfg -> L.validate_config_load_semantics ~codex_home:"/nonexistent-cfg9" cfg
       | Error e -> Error e.Ty.message
     in
     let untagged key =
       Some
         ( [ "features"; key ],
           "data did not match any variant of untagged enum \
            FeatureToml" )
     in
     err_path "[features.token_budget]\nbogus = 1\n"
     = untagged "token_budget"
     && err_path
          "[features.multi_agent_v2]\nmin_wait_timeout_ms = \"x\"\n"
        = untagged "multi_agent_v2"
     && err_path "[features.code_mode]\ntool_input_schema_max_bytes = 0\n"
        = untagged "code_mode"
     && err_path "[features.network_proxy.domains]\n\"e.com\" = \"bogus\"\n"
        = untagged "network_proxy"
     && err_path "[features.guardianv2]\nreview_threshold = 2.0\n"
        = Some
            ( [ "features"; "guardianv2" ],
              "Guardian v2 review_threshold must be between 0.0 and \
               1.0" )
     && err_path "[features.tool_registry]\nbogus = 1\n"
        = Some
            ( [ "features"; "tool_registry" ],
              "unknown field `bogus`, expected \
               `error_on_tool_collisions` or \
               `turn_metadata_includes_tool_info`" )
     && ok "[features.multi_agent_v2]\ntool_namespace = \"collab\"\n"
     && ok "[features.guardianv2]\nreasoning_effort = \"custom-x\"\n"
     && semantic "[features.multi_agent_v2]\nmin_wait_timeout_ms = -1\n"
        = Error
            "features.multi_agent_v2.min_wait_timeout_ms must be at \
             least 0"
     && semantic
          "[features.multi_agent_v2]\ntool_namespace = \"functions\"\n"
        = Error
            "features.multi_agent_v2.tool_namespace uses a reserved \
             namespace: functions"
     && semantic "[agents]\nmax_threads = 0\n"
        = Error
            "agents.max_concurrent_threads_per_session must be at \
             least 1"
     && semantic "model_provider = \"nope\"\n"
        = Error "Model provider `nope` not found"
     && semantic
          "[features.token_budget]\nenabled = true\n\
           reminder_threshold_tokens = -1\n"
        = Error
            "features.token_budget.reminder_threshold_tokens must be \
             positive"
     && semantic "[features.token_budget]\nreminder_threshold_tokens = -1\n"
        = Ok ()
     && semantic
          "[features.async_compaction]\n\
           model_async_compact_threshold_percent = 0\n"
        = Error
            "model_async_compact_threshold_percent must be between 1 \
             and 100"
     && semantic "model_post_turn_compact_threshold_percent = 101\n"
        = Error
            "model_post_turn_compact_threshold_percent must be \
             between 0 and 100");

  check "load semantics + layer validation (fix round 9)"
    (let decode src =
       match T.parse src with
       | Ok v -> Ty.decode v
       | Error e -> Error { Ty.path = []; message = e.message }
     in
     let semantic src =
       match decode src with
       | Ok cfg ->
           L.validate_config_load_semantics
             ~codex_home:"/nonexistent-cfg9" cfg
       | Error e -> Error e.Ty.message
     in
     semantic "[responses_api_metadata]\nsession_id = \"v\"\n"
     = Error "responses_api_metadata contains a reserved key"
     && semantic "[responses_api_metadata]\nsampling_request_id = \"v\"\n"
        = Ok ()
     && semantic "[responses_api_metadata]\n\"1bad\" = \"v\"\n"
        = Error
            "responses_api_metadata keys must be short ASCII identifiers"
     && semantic
          ("[responses_api_metadata]\n"
          ^ String.concat ""
              (List.init 17 (fun i -> Printf.sprintf "k%d = \"v\"\n" i)))
        = Error "responses_api_metadata may contain at most 16 entries"
     && semantic "[windows]\nallow_mxc = false\nsandbox = \"mxc\"\n"
        = Error
            "windows.sandbox = \"mxc\" is not allowed when \
             windows.allow_mxc = false"
     && semantic
          "[features.guardianv2]\nsync_elastic_budgeting = true\n"
        = Error
            "custom elastic budgeting requires a nonempty \
             sync_elastic_sections table"
     && semantic
          "model_instructions_file = \"/nonexistent-cfg9/inst.md\"\n"
        = Error
            "failed to read model instructions file \
             /nonexistent-cfg9/inst.md: No such file or directory (os \
             error 2)"
     && semantic "model_catalog_json = \"/nonexistent-cfg9/cat.json\"\n"
        = Error "No such file or directory (os error 2)"
     && (match T.parse "x = 9223372036854775808\n" with
         | Error e -> e.T.message = "u64 value was too large"
         | Ok _ -> false)
     && (match T.parse "x = -9223372036854775809\n" with
         | Error e ->
             e.T.message
             = "invalid type: integer `-9223372036854775809` as i128, \
                expected any valid TOML value"
         | Ok _ -> false));

  check "keymap/hooks/realtime/mitm/idp validation (fix round 10)"
    (let decode src =
       match T.parse src with
       | Ok v -> Ty.decode v
       | Error e -> Error { Ty.path = []; message = e.message }
     in
     let err_path src =
       match decode src with
       | Error e -> Some (e.Ty.path, e.Ty.message)
       | Ok _ -> None
     in
     let ok src = match decode src with Ok _ -> true | Error _ -> false in
     let semantic src =
       match decode src with
       | Ok cfg ->
           L.validate_config_load_semantics
             ~codex_home:"/nonexistent-cfg10" cfg
       | Error e -> Error e.Ty.message
     in
     err_path "[tui.keymap.global]\nopen_transcript = \"bogus-key\"\n"
     = Some
         ( [ "tui"; "keymap"; "global"; "open_transcript" ],
           "unknown key `bogus-key` in keybinding `bogus-key`. Use a \
            printable character (for example `a`), function keys \
            (`f1`-`f24`), or one of: enter, tab, backspace, esc, \
            delete, arrows, home/end, page-up/page-down, space, \
            minus.\n\
            See the Codex keymap documentation for supported actions \
            and examples." )
     && err_path "[tui.keymap.global]\nopen_transcript = \"ctrl-\"\n"
        = Some
            ( [ "tui"; "keymap"; "global"; "open_transcript" ],
              "missing key in keybinding `ctrl-`. Add a key name like \
               `a`, `enter`, or `page-down`." )
     && ok "[tui.keymap.global]\nopen_transcript = \"leader c\"\n"
     && err_path
          "[[hooks.PreToolUse]]\n[[hooks.PreToolUse.hooks]]\ntype = \
           \"bogus\"\n"
        = Some
            ( [ "hooks" ],
              "unknown variant `bogus`, expected one of `command`, \
               `mcp_tool`, `prompt`, `agent`" )
     && ok "[hooks.events]\nPreToolUse = 1\n"
     && err_path "[realtime]\ntype = \"bogus\"\n"
        = Some
            ( [ "realtime"; "type" ],
              "unknown variant `bogus`, expected `conversational` or \
               `transcription`" )
     && ok "[realtime]\nsession_type = \"bogus\"\nvoice = \"any\"\n"
     && err_path "model_reasoning_effort = \"\"\n"
        = Some
            ( [ "model_reasoning_effort" ],
              "reasoning_effort must not be empty" )
     && err_path "[agents]\ndefault_subagent_reasoning_effort = \"\"\n"
        = Some
            ( [ "agents"; "default_subagent_reasoning_effort" ],
              "reasoning_effort must not be empty" )
     && err_path
          "[permissions.p.network.mitm.hooks.h]\nports = [70000]\n"
        = Some
            ( [ "permissions" ],
              "invalid value: integer `70000`, expected u16" )
     (* round 64: present-field u16 error beats missing host;
        the old pin had the order backwards *)
     && err_path
          "[permissions.p.network.mitm.hooks.h]\nhost = \"e.com\"\n\
           methods = [\"GET\"]\npath_prefixes = [\"/\"]\naction = []\n"
        = Some
            ( [ "permissions" ],
              "network.mitm.hooks.h.action must not be empty" )
     && err_path
          "[permissions.p.network.mitm.actions.a]\n\
           strip_request_headers = []\n"
        = Some
            ( [ "permissions" ],
              "network.mitm.actions.a must define at least one \
               operation" )
     && err_path "[permissions.p.network.mitm]\nversion = 1\n"
        = Some
            ([ "permissions" ], "unsupported network.mitm.version 1")
     && err_path "[mcp_enterprise_managed_auth]\nenabled = true\n"
        = Some
            ( [ "mcp_enterprise_managed_auth" ],
              "unknown field `enabled`, expected `idp`" )
     && semantic "thread_unload_delay_secs = 9223372036854775807\n"
        = Error "thread_unload_delay_secs is too large"
     && semantic "thread_unload_delay_secs = 100000000000000000\n"
        = Ok ());

  check "keymap known-only + mcp/provider/profile sub-tables (fix round 11)"
    (let decode src =
       match T.parse src with
       | Ok v -> Ty.decode v
       | Error e -> Error { Ty.path = []; message = e.message }
     in
     let err_path src =
       match decode src with
       | Error e -> Some (e.Ty.path, e.Ty.message)
       | Ok _ -> None
     in
     let ok src = match decode src with Ok _ -> true | Error _ -> false in
     ok "[tui.keymap.global]\nquit = 1\n"
     && ok "[tui.keymap]\nbogusctx = 1\n"
     && err_path "[tui.keymap]\nglobal = 1\n"
        = Some
            ( [ "tui"; "keymap"; "global" ],
              "invalid type: integer `1`, expected struct \
               TuiGlobalKeymap" )
     && err_path
          "[mcp_servers.s]\nurl = \"https://e.com\"\n\
           [mcp_servers.s.oauth]\nclient_id = 1\n"
        = Some
            ( [ "mcp_servers"; "s"; "oauth"; "client_id" ],
              "invalid type: integer `1`, expected a string" )
     && err_path
          "[mcp_servers.s]\ncommand = \"x\"\n[mcp_servers.s.tools.t]\n\
           approval_mode = \"bogus\"\n"
        = Some
            ( [ "mcp_servers"; "s"; "tools"; "t"; "approval_mode" ],
              "unknown variant `bogus`, expected one of `auto`, \
               `prompt`, `writes`, `approve`" )
     && err_path "[mcp_servers.s]\nurl = \"https://e.com\"\nauth = \"bogus\"\n"
        = Some
            ( [ "mcp_servers"; "s"; "auth" ],
              "unknown variant `bogus`, expected one of `oauth`, \
               `chatgpt`, `ema_auth`" )
     && err_path
          "[model_providers.p]\nname = \"p\"\n[model_providers.p.auth]\n\
           command = \"x\"\nargs = [1]\n"
        = Some
            ( [ "model_providers"; "p"; "auth"; "args" ],
              "invalid type: integer `1`, expected a string" )
     && err_path
          "[model_providers.p]\nname = \"p\"\n[model_providers.p.aws]\n\
           region = 1\n"
        = Some
            ( [ "model_providers"; "p"; "aws"; "region" ],
              "invalid type: integer `1`, expected a string" )
     && err_path
          "[model_providers.amazon-bedrock.aws.credential_export]\n\
           args = []\n"
        = Some
            ( [
                "model_providers";
                "amazon-bedrock";
                "aws";
                "credential_export";
              ],
              "missing field `command`" )
     && err_path "[profiles.p]\napproval_policy = 1\n"
        = Some
            ( [ "profiles"; "p"; "approval_policy" ],
              "invalid type: unit variant, expected string only" )
     && err_path
          "[profiles.p.approval_policy.granular]\n\
           sandbox_approval = true\n"
        = Some
            ([ "profiles"; "p"; "approval_policy" ], "missing field `rules`")
     && err_path "[profiles.p.features]\ncode_mode = \"yes\"\n"
        = Some
            ( [ "profiles"; "p"; "features"; "code_mode" ],
              "data did not match any variant of untagged enum \
               FeatureToml" )
     && err_path
          "[sandbox_workspace_write]\nwritable_roots = [1]\n"
        = Some
            ( [ "sandbox_workspace_write"; "writable_roots" ],
              "invalid type: integer `1`, expected path string" )
     && err_path
          "[permissions.p.network.mitm]\nversion = 2\n\
           [permissions.p.network.mitm.actions.a]\naws_sigv4 = 42\n"
        = Some
            ( [ "permissions" ],
              "invalid type: integer `42`, expected struct \
               AwsSigV4Config" )
     (* round 22: ProxySecretSource + body payload shapes *)
     && err_path "[permissions.p.network.mitm]\nversion = 2\n[permissions.p.network.mitm.actions.a.aws_sigv4]\nplaceholder_access_key_id = \"MASKED\"\nregion = \"us-east-1\"\nservice = \"s3\"\naccess_key_id = {vault = \"AK\"}\nsecret_access_key = {file = \"/trusted/secret\"}\n"
        = Some ([ "permissions" ], "unknown variant `vault`, expected `env_var` or `file`")
     && err_path "[permissions.p.network.mitm]\nversion = 2\n[permissions.p.network.mitm.actions.a.aws_sigv4]\nplaceholder_access_key_id = \"MASKED\"\nregion = \"us-east-1\"\nservice = \"s3\"\naccess_key_id = {env_var = \"AK\"}\nsecret_access_key = \"secret\"\n"
        = Some ([ "permissions" ], "invalid type: string \"secret\", expected enum ProxySecretSource")
     && err_path "[permissions.p.network.mitm]\nversion = 2\n[permissions.p.network.mitm.actions.a.aws_sigv4]\nplaceholder_access_key_id = \"MASKED\"\nregion = \"us-east-1\"\nservice = \"s3\"\naccess_key_id = {env_var = \"AK\"}\nsecret_access_key = {file = \"/trusted/secret\"}\nsession_token = {env_var = \"T\", file = \"/x\"}\n"
        = Some ([ "permissions" ], "expected map with a single key")
     && err_path "[permissions.p.network.mitm]\nversion = 2\n[permissions.p.network.mitm.actions.a.body_secret_substitution]\nbogus = 1\nreplacements = [{placeholder = \"p\", secret = {env_var = \"S\"}}]\n"
        = Some ([ "permissions" ], "unknown field `bogus`, expected one of `replacements`, `port`, `max_body_bytes`")
     && err_path "[permissions.p.network.mitm]\nversion = 2\n[permissions.p.network.mitm.actions.a.body_secret_substitution]\nreplacements = [{placeholder = \"p\", secret = {env_var = \"S\"}, bogus = 1}]\n"
        = Some ([ "permissions" ], "unknown field `bogus`, expected `placeholder` or `secret`")
     && err_path "[permissions.p.network.mitm]\nversion = 2\n[permissions.p.network.mitm.actions.a.body_secret_substitution]\nreplacements = [{placeholder = \"p\", secret = {env_var = 7}}]\n"
        = Some ([ "permissions" ], "invalid type: integer `7`, expected a string")
     );

  (* Fix round 12: mcp/login consumption supply completion
     (cfg-283): server-name/env-pair validation, oauth add
     write-back + login decision, login/logout gates, login
     status rendering, CODEX_HOME arms, config/read shaping. *)
  check "mcp/login supply completion"
    ((let home =
        Filename.concat (Filename.get_temp_dir_name ())
          ("occx-config-fix12-" ^ string_of_int (Unix.getpid ()))
      in
      (try Unix.mkdir home 0o755 with Unix.Unix_error _ -> ());
      match
        Edit.add_mcp_server_url_oauth ~codex_home:home ~name:"r1"
          ~url:"https://example.com/mcp" ~bearer_token_env_var:None
          ~oauth_client_id:(Some "cid") ~oauth_client_secret:None
          ~oauth_resource:(Some "res1")
          ~callback_url:(Some "http://127.0.0.1/callback/abc")
          ~store_disabled:false ~support:Edit.Login_unsupported
      with
      | Ok outcome ->
          outcome.Edit.oauth_callback_line
          = Some "OAuth callback URL: http://127.0.0.1/callback/abc"
          && outcome.Edit.oauth_login_hint = None
          &&
          let ic = open_in_bin (Filename.concat home "config.toml") in
          let text = really_input_string ic (in_channel_length ic) in
          close_in ic;
          text
          = "[mcp_servers.r1]\nurl = \"https://example.com/mcp\"\n\
             oauth_resource = \"res1\"\n\n[mcp_servers.r1.oauth]\n\
             client_id = \"cid\"\n\
             callback_url = \"http://127.0.0.1/callback/abc\"\n"
      | Error _ -> false)
     && Edit.validate_mcp_server_name "a:b@c/d.e-f_g" = Ok ()
     && Edit.validate_mcp_server_name "bad name!"
        = Error
            "Error: invalid server name 'bad name!' (use letters, \
             numbers, '-', '_', ':', '@', '/', '.')"
     && Edit.parse_env_pair " K = v " = Ok ("K", " v ")
     && Edit.parse_env_pair "NOEQ"
        = Error "environment entries must be in KEY=VALUE form"
     && Edit.parse_env_pair "=v"
        = Error "environment entries must be in KEY=VALUE form"
     && Edit.mcp_add_login_action ~store_disabled:false
          ~support:Edit.Login_unknown
        = Edit.Print_login_hint
     && Edit.mcp_add_login_action ~store_disabled:false
          ~support:Edit.Login_unsupported
        = Edit.No_login_action
     && Edit.mcp_add_login_action ~store_disabled:true
          ~support:Edit.Login_supported
        = Edit.No_login_action
     && not
          (Edit.mcp_add_discovery_needed ~is_http:true
             ~bearer_token_env_var:(Some "TOK") ~store_disabled:false
             ~oauth_client_id:None)
     && Edit.mcp_add_discovery_needed ~is_http:true
          ~bearer_token_env_var:None ~store_disabled:true
          ~oauth_client_id:(Some "cid")
     && Edit.validate_mcp_oauth_client_secret
          ~oauth_client_id:None ~oauth_client_secret:(Some "  ")
        = Error "Error: --oauth-client-secret must not be empty"
     && McpText.mcp_login_gate ~store_disabled:false ~name:"s"
          ~server:(Some (McpText.Auth_oauth, false))
        = Error
            "OAuth login is only supported for streamable HTTP \
             servers."
     && McpText.mcp_logout_gate ~store_disabled:false ~name:"s"
          ~server:None
        = Error "No MCP server named 's' found in configuration."
     && McpText.mcp_logout_gate ~store_disabled:true ~name:"s"
          ~server:(Some (McpText.Auth_oauth, false))
        = Ok McpText.Logout_skip_disabled
     && McpText.default_auth_status ~enabled:true ~is_http:true
          ~bearer_token_env_var:None
        = "unknown"
     && McpText.default_auth_status ~enabled:true ~is_http:false
          ~bearer_token_env_var:None
        = "unsupported"
     && (Ext.login_status_outcome ~mode:None ~api_key:None)
          .Ext.status_exit
        = 1
     && (Ext.login_status_outcome ~mode:(Some "chatgpt")
           ~api_key:None)
          .Ext.status_lines
        = [ "Logged in using ChatGPT" ]
     && Ext.safe_format_key "short" = "***"
     && Ext.render_login_config_error "boom"
        = "Error loading configuration: boom"
     && not
          (Ext.stored_workspace_allowed
             ~forced_workspaces:(Some [ "ws1" ])
             ~account_id:(Some "ws2"))
     && Diagnostics.render_codex_home_error_for
          Diagnostics.Codex_home_login_config "msg"
        = "WARNING: proceeding, even though we could not create \
           PATH aliases: msg\nError loading configuration: msg"
     && Origins.config_read_allow_login_shell_default
          (Codex_config.Codex_toml.Table [])
        = Codex_config.Codex_toml.Table
            [ ("allow_login_shell", Codex_config.Codex_toml.Boolean true) ]
     &&
     let module T = Codex_config.Codex_toml in
     Origins.redact_config_otel
       (T.Table
          [
            ( "otel",
              T.Table
                [
                  ( "exporter",
                    T.Table
                      [
                        ( "otlp-http",
                          T.Table
                            [
                              ( "headers",
                                T.Table [ ("x-key", T.String "v") ] );
                            ] );
                      ] );
                ] );
          ])
     = T.Table
         [
           ( "otel",
             T.Table
               [
                 ( "exporter",
                   T.Table
                     [
                       ( "otlp-http",
                         T.Table
                           [
                             ( "headers",
                               T.Table
                                 [ ("x-key", T.String "[redacted]") ] );
                           ] );
                     ] );
               ] );
         ]);


  (* Fix round 13: root-consumption adapters (cfg-285):
     decoded-server mcp list/get text+JSON (helper redacted,
     auth_status, serde 5.0), login/logout gate adapters,
     login-status decision over decoded config, CODEX_HOME
     bare/exec arms + classifier, config/read parts. *)
  check "root consumption adapters (fix round 13)"
    (let decode src =
       match T.parse src with
       | Ok v -> Ty.decode v
       | Error e -> Error { Ty.path = []; message = e.message }
     in
     match
       decode
         "forced_login_method = \"chatgpt\"\n\
          [mcp_servers.h1]\n\
          url = \"https://example.com/mcp\"\n\
          http_headers_helper = \"helper\"\n\
          startup_timeout_sec = 5\n\
          [mcp_servers.s1]\n\
          command = \"echo\"\n\
          enabled = false\n"
     with
     | Error _ -> false
     | Ok config ->
         let servers = config.Ty.mcp_servers in
         McpText.mcp_list_json_of_servers servers
         = "[\n  {\n    \"name\": \"h1\",\n    \"enabled\": true,\n\
            \    \"disabled_reason\": null,\n    \"transport\": {\n\
            \      \"type\": \"streamable_http\",\n\
            \      \"url\": \"https://example.com/mcp\",\n\
            \      \"bearer_token_env_var\": null,\n\
            \      \"http_headers\": null,\n\
            \      \"env_http_headers\": null,\n\
            \      \"http_headers_helper_env_vars\": [],\n\
            \      \"http_headers_helper\": \"<redacted>\"\n    },\n\
            \    \"startup_timeout_sec\": 5.0,\n\
            \    \"tool_timeout_sec\": null,\n\
            \    \"auth_status\": \"unknown\"\n  },\n  {\n\
            \    \"name\": \"s1\",\n    \"enabled\": false,\n\
            \    \"disabled_reason\": null,\n    \"transport\": {\n\
            \      \"type\": \"stdio\",\n\
            \      \"command\": \"echo\",\n      \"args\": [],\n\
            \      \"env\": null,\n      \"env_vars\": [],\n\
            \      \"cwd\": null\n    },\n\
            \    \"startup_timeout_sec\": null,\n\
            \    \"tool_timeout_sec\": null,\n\
            \    \"auth_status\": \"unsupported\"\n  }\n]"
         && McpText.mcp_list_text_of_servers servers
            = "Name  Command  Args  Env  Cwd  Status    Auth       \n\
               s1    echo     -     -    -    disabled  Unsupported\n\n\
               Name  Url                      Bearer Token Env Var  \
               Status   Auth   \n\
               h1    https://example.com/mcp  -                     \
               enabled  Unknown"
         && McpText.mcp_get_text_of_servers ~name:"h1" servers
            = Ok
                "h1\n  enabled: true\n  transport: streamable_http\n\
                 \  url: https://example.com/mcp\n\
                 \  bearer_token_env_var: -\n  http_headers: -\n\
                 \  env_http_headers: -\n\
                 \  http_headers_helper: <redacted>\n\
                 \  http_headers_helper_env_vars: -\n\
                 \  startup_timeout_sec: 5\n\
                 \  remove: codex mcp remove h1"
         && McpText.mcp_get_text_of_servers ~name:"s1" servers
            = Ok "s1 (disabled)"
         && McpText.mcp_login_gate_of_servers ~store_disabled:false
              ~name:"s1" servers
            = Error
                "OAuth login is only supported for streamable HTTP \
                 servers."
         && McpText.mcp_logout_gate_of_servers ~store_disabled:false
              ~name:"h1" servers
            = Ok McpText.Logout_delete_tokens
         && not (McpText.mcp_store_disabled_of_config config)
         && (Ext.login_status_decision_of_config config
               ~mode:(Some "apikey") ~api_key:(Some "sk-dummy123456")
               ~account_id:None)
              .Ext.status_lines
            = [ "Not logged in" ]
         && Diagnostics.codex_home_error_arm_of_command
              [ "features"; "enable"; "x" ]
            = Diagnostics.Codex_home_bare_error
         && Diagnostics.codex_home_error_arm_of_command [ "exec" ]
            = Diagnostics.Codex_home_exec_error
         && Diagnostics.render_codex_home_error_for
              Diagnostics.Codex_home_bare_error "msg"
            = "WARNING: proceeding, even though we could not \
               create PATH aliases: msg\nError: msg"
         && (match decode "forced_chatgpt_workspace_id = \"a,b\"\n" with
            | Error e -> e.Ty.path = [ "forced_chatgpt_workspace_id" ]
            | Ok _ -> false)
         && (match
               decode "forced_chatgpt_workspace_id = [\"a,b\"]\n"
             with
            | Ok _ -> true
            | Error _ -> false)
         &&
         let parts =
           Origins.config_read_parts ~allows:(fun _ -> true)
             ~include_layers:false ~exclude_origins:false
             ~exact_requirement:(fun _ -> None) ~apps_origins:[] []
         in
         parts.Origins.read_layers = None
         && T.get "allow_login_shell" parts.Origins.read_effective
            = Some (T.Boolean true));


  (* Fix round 14: mcp env_vars object form + startup_timeout_ms
     fold + EMA effective enabled + auth-status decision +
     enterprise logout sign-in gate + doctor assembly supply +
     marketplace local resolution + CODEX_HOME live resolution
     (cfg-286; oracle-probed arms in COVERAGE). *)
  check "mcp/doctor/marketplace supply (fix round 14)"
    (let decode src =
       match T.parse src with
       | Ok v -> Ty.decode v
       | Error e -> Error { Ty.path = []; message = e.message }
     in
     let contains text needle =
       let n = String.length needle in
       let rec go i =
         i + n <= String.length text
         && (String.sub text i n = needle || go (i + 1))
       in
       go 0
     in
     match
       decode
         "[mcp_servers.s1]\n\
          command = \"echo\"\n\
          env_vars = [\"FOO\", { name = \"BAR\", source = \"remote\" }]\n\
          [mcp_servers.h1]\n\
          url = \"https://example.com/mcp\"\n\
          startup_timeout_ms = 2500\n\
          [mcp_servers.h3]\n\
          url = \"https://example.com/mcp\"\n\
          auth = \"ema_auth\"\n"
     with
     | Error _ -> false
     | Ok config ->
         let servers = config.Ty.mcp_servers in
         let h1 =
           List.find (fun (s : Ty.mcp_server_config) -> s.name = "h1")
             servers
         in
         h1.Ty.startup_timeout_sec = Some 2.5
         && McpText.mcp_list_json_of_servers servers = "[\n  {\n    \"name\": \"h1\",\n    \"enabled\": true,\n    \"disabled_reason\": null,\n    \"transport\": {\n      \"type\": \"streamable_http\",\n      \"url\": \"https://example.com/mcp\",\n      \"bearer_token_env_var\": null,\n      \"http_headers\": null,\n      \"env_http_headers\": null,\n      \"http_headers_helper_env_vars\": null,\n      \"http_headers_helper\": null\n    },\n    \"startup_timeout_sec\": 2.5,\n    \"tool_timeout_sec\": null,\n    \"auth_status\": \"unknown\"\n  },\n  {\n    \"name\": \"h3\",\n    \"enabled\": false,\n    \"disabled_reason\": null,\n    \"transport\": {\n      \"type\": \"streamable_http\",\n      \"url\": \"https://example.com/mcp\",\n      \"bearer_token_env_var\": null,\n      \"http_headers\": null,\n      \"env_http_headers\": null,\n      \"http_headers_helper_env_vars\": null,\n      \"http_headers_helper\": null\n    },\n    \"startup_timeout_sec\": null,\n    \"tool_timeout_sec\": null,\n    \"auth_status\": \"unsupported\"\n  },\n  {\n    \"name\": \"s1\",\n    \"enabled\": true,\n    \"disabled_reason\": null,\n    \"transport\": {\n      \"type\": \"stdio\",\n      \"command\": \"echo\",\n      \"args\": [],\n      \"env\": null,\n      \"env_vars\": [\n        \"FOO\",\n        {\n          \"name\": \"BAR\",\n          \"source\": \"remote\"\n        }\n      ],\n      \"cwd\": null\n    },\n    \"startup_timeout_sec\": null,\n    \"tool_timeout_sec\": null,\n    \"auth_status\": \"unsupported\"\n  }\n]"
                  && McpText.mcp_list_text_of_servers servers
            = "Name  Command  Args  Env                   Cwd  Status   \
               Auth       \n\
               s1    echo     -     FOO=*****, BAR=*****  -    enabled  \
               Unsupported\n\n\
               Name  Url                      Bearer Token Env Var  \
               Status    Auth       \n\
               h1    https://example.com/mcp  -                     \
               enabled   Unknown    \n\
               h3    https://example.com/mcp  -                     \
               disabled  Unsupported"
         && McpText.mcp_get_text_of_servers ~name:"h3" servers
            = Ok "h3 (disabled)"
         && McpText.mcp_list_json_of_config config
            = McpText.mcp_list_json_of_servers servers
         && McpText.mcp_auth_status_of_discovery
              McpText.Discovery_no_oauth
            = "unsupported"
         && McpText.mcp_auth_status_of_discovery
              McpText.Discovery_failed
            = "unknown"
         && (match
               McpText.mcp_auth_status_decision
                 ~ema_idp_present:false ~store_disabled:false
                 ~has_backend_auth:false ~ema_scope_present:false
                 ~stored_status:None h1
             with
            | McpText.Auth_needs_discovery -> true
            | McpText.Auth_complete _ -> false)
         && McpText.mcp_logout_decision_of_config config
              ~name:"h3" ~signed_in:false ~stored:false
            = Error McpText.mcp_enterprise_logout_sign_in_error
         && (let parts =
               DoctorAsm.mcp_check_parts ~config
                 ~env_present:(fun _ -> false)
                 ~cwd_exists:(fun _ -> true)
                 ~command_resolves:(fun ~command:_ ~cwd:_ ~env:_ ->
                   Ok ())
                 ~http_probe:(fun _ ->
                   Error "HEAD connect failed; GET connect failed")
             in
             parts.DoctorAsm.check_status = DoctorAsm.Doctor_warning
             && parts.DoctorAsm.check_details
                = [
                    "configured servers: 3";
                    "disabled servers: 1";
                    "stdio servers: 1";
                    "streamable_http servers: 2";
                    "s1: env_vars entry `BAR` uses source `remote`, \
                     which requires remote MCP stdio";
                    "s1: env var FOO is not set";
                    "optional reachability failed: h1: \
                     https://example.com/mcp (HEAD connect failed; GET \
                     connect failed)";
                  ])
         && (let parts =
               DoctorAsm.config_check_parts ~codex_home:"/home-x"
                 ~cwd:"/work" ~config ~startup_warnings:[]
                 ~config_toml_state:DoctorAsm.Config_toml_parse_ok
                 ~load_ms:7
             in
             parts.DoctorAsm.check_status = DoctorAsm.Doctor_ok
             && List.length parts.DoctorAsm.check_details = 16
             && List.nth parts.DoctorAsm.check_details 9 = "mcp servers: 3"
             && List.nth parts.DoctorAsm.check_details 10
                = "feature flags enabled: 94"
             && List.nth parts.DoctorAsm.check_details 15
                = "configuration load ms: 7")
         && (match
               decode
                 "[features]\n\
                  apps = false\n\
                  memories = true\n\
                  connectors = true\n"
             with
            | Ok cfg ->
                let rows =
                  DoctorAsm.feature_flag_rows_of_config cfg
                in
                List.length rows.DoctorAsm.enabled_feature_flags = 95
                && List.hd rows.DoctorAsm.enabled_feature_flags
                   = "analytics_plan_history"
                && List.nth rows.DoctorAsm.enabled_feature_flags 94
                   = "workspace_dependencies"
                && List.mem "apps" rows.DoctorAsm.enabled_feature_flags
                && List.mem "memories" rows.DoctorAsm.enabled_feature_flags
                && not
                     (List.mem "connectors"
                        rows.DoctorAsm.enabled_feature_flags)
                && rows.DoctorAsm.feature_flag_overrides
                   = [ "memories=true" ]
                && rows.DoctorAsm.legacy_feature_usages
                   = [ ("connectors", "apps") ]
            | Error _ -> false)
         && (match
               Edit.resolve_local_marketplace_source ~cwd:"/tmp"
                 ~source:"/nonexistent-xyz-14"
             with
            | Error message ->
                message
                = "failed to resolve local marketplace source \
                   path: No such file or directory (os error 2)"
            | Ok _ -> false)
         && (match
               HomeDir.resolve_codex_home_for_command
                 [ "mcp"; "list" ]
             with
            | Ok _ -> true
            | Error text -> contains text "WARNING: proceeding"));

  (* fix round 15 / pass 16: cfg-13 callback resolution,
     cfg-63 marketplace already-added/different-source/JSON,
     cfg-263 gate errors bare (root dispatcher adds "Error: ";
     oracle-probed double-prefix at a920e208 binary). *)
  check "fix15 callback/marketplace/gate supply"
    (Edit.resolve_mcp_oauth_callback_url
       ~server_url:"https://example.com/mcp#frag"
       ~global_callback_url:None
     = Ok "http://127.0.0.1/callback/w9gKTtkB7gWy"
     && Edit.resolve_mcp_oauth_callback_url
          ~server_url:"https://EXAMPLE.com:443/mcp"
          ~global_callback_url:
            (Some "https://cb.example.com/callback?x=1")
        = Ok "https://cb.example.com/callback/w9gKTtkB7gWy?x=1"
     && Edit.resolve_mcp_oauth_callback_url
          ~server_url:"https://example.com"
          ~global_callback_url:(Some "https://cb.example.com/")
        = Ok "https://cb.example.com/DxFdsGK3wN0D"
     && Edit.resolve_mcp_oauth_callback_url ~server_url:"not-a-url"
          ~global_callback_url:None
        = Error
            "invalid MCP server URL `not-a-url`\n\nCaused by:\n    \
             relative URL without a base"
     && Edit.resolve_mcp_oauth_callback_url
          ~server_url:"https://example.com/mcp"
          ~global_callback_url:(Some "not a url")
        = Error
            "invalid redirect URI `not a url`\n\nCaused by:\n    \
             relative URL without a base"
     && McpText.mcp_login_gate ~store_disabled:false ~name:"s"
          ~server:(Some (McpText.Auth_oauth, false))
        = Error
            "OAuth login is only supported for streamable HTTP \
             servers."
     && McpText.mcp_logout_gate ~store_disabled:false ~name:"s"
          ~server:None
        = Error "No MCP server named 's' found in configuration."
     && McpText.mcp_enterprise_logout_sign_in_error
        = "Sign in to your Codex account before removing \
           enterprise authorization"
     && Edit.marketplace_remove_missing_error "mymkt"
        = "marketplace `mymkt` is not configured or installed"
     && Edit.marketplace_upgrade_not_git_error "mymkt"
        = "marketplace `mymkt` is not configured as a Git \
           marketplace"
     && (let base =
           Filename.concat (Filename.get_temp_dir_name ())
             (Printf.sprintf "occx-cfg15-%d" (Unix.getpid ()))
         in
         let mkdir_p path =
           let rec go p =
             if p <> "/" && p <> "." && not (Sys.file_exists p)
             then (
               go (Filename.dirname p);
               Unix.mkdir p 0o755)
           in
           go path
         in
         let write path contents =
           let oc = open_out_bin path in
           output_string oc contents;
           close_out oc
         in
         let home = Filename.concat base "home" in
         let mk name =
           let root = Filename.concat base name in
           mkdir_p (Filename.concat root ".agents/plugins");
           write
             (Filename.concat root ".agents/plugins/marketplace.json")
             "{\"name\":\"mymkt\",\"plugins\":[]}";
           Unix.realpath root
         in
         mkdir_p home;
         let root1 = mk "mk1" in
         let root2 = mk "mk2" in
         match
           Edit.add_local_marketplace ~codex_home:home ~cwd:base
             ~source:root1
         with
         | Error _ -> false
         | Ok first ->
             (not first.Edit.already_added)
             && first.Edit.marketplace_name = "mymkt"
             && first.Edit.installed_root = root1
             && Edit.marketplace_add_text first
                = Printf.sprintf
                    "Added marketplace `mymkt` from %s.\nInstalled \
                     marketplace root: %s"
                    root1 root1
             && (match
                   Edit.add_local_marketplace ~codex_home:home
                     ~cwd:base ~source:root1
                 with
                | Ok again ->
                    again.Edit.already_added
                    && Edit.marketplace_add_text again
                       = Printf.sprintf
                           "Marketplace `mymkt` is already added \
                            from %s.\nInstalled marketplace root: %s"
                           root1 root1
                    && Edit.marketplace_add_json again
                       = Printf.sprintf
                           "{\n  \"marketplaceName\": \"mymkt\",\n  \
                            \"installedRoot\": \"%s\",\n  \
                            \"alreadyAdded\": true\n}"
                           root1
                | Error _ -> false)
             && Edit.add_local_marketplace ~codex_home:home
                  ~cwd:base ~source:root2
                = Error
                    "marketplace 'mymkt' is already added from a \
                     different source; remove it before adding \
                     this source"
             && Edit.marketplace_remove_json ~name:"mymkt"
                  ~installed_root:None
                = "{\n  \"marketplaceName\": \"mymkt\",\n  \
                   \"installedRoot\": null\n}"));

  (* pass 16 scan, new coverage: serde struct decode reports
     present-field errors before missing-required (otel
     exporter endpoint/protocol/headers arms, oracle-probed). *)
  check "pass16 present-field error beats missing-required"
    (let err src =
       match T.parse src with
       | Error _ -> None
       | Ok v -> (
           match Ty.decode v with
           | Ok _ -> None
           | Error e -> Some (e.Ty.path, e.Ty.message))
     in
     err "[otel.trace_exporter.otlp-http]\nprotocol = \"bogus\"\n"
     = Some
         ( [ "otel"; "trace_exporter"; "protocol" ],
           "unknown variant `bogus`, expected `binary` or `json`" )
     && err "[otel.exporter.otlp-http]\nendpoint = 5\n"
        = Some
            ( [ "otel"; "exporter"; "endpoint" ],
              "invalid type: integer `5`, expected a string" )
     && err "[otel.exporter.otlp-http.headers]\nx = 5\n"
        = Some
            ( [ "otel"; "exporter"; "headers"; "x" ],
              "invalid type: integer `5`, expected a string" )
     (* round 26: present-field errors beat missing-required in
        the remaining decode arms (granular, env_vars untagged
        shape, provider auth/credential-export/gateway_oauth,
        thread store id, hook handlers, flatten-buffered mitm /
        credential required tables) *)
     && List.for_all
          (fun (src, expected) -> err src = expected)
          [
            ( "[approval_policy.granular]\nrules = \"x\"\n",
              Some
                ( [ "approval_policy"; "rules" ],
                  "invalid type: string \"x\", expected a boolean" ) );
            ( "[approval_policy.granular]\nsandbox_approval = true\n\
               skill_approval = \"x\"\n",
              Some
                ( [ "approval_policy"; "skill_approval" ],
                  "invalid type: string \"x\", expected a boolean" ) );
            ( "[approval_policy.granular]\nsandbox_approval = true\n\
               rules = true\nrequest_permissions = 1\n",
              Some
                ( [ "approval_policy"; "request_permissions" ],
                  "invalid type: integer `1`, expected a boolean" ) );
            ( "[approval_policy.granular]\nbogus = 1\n",
              Some ([ "approval_policy" ], "missing field `sandbox_approval`")
            );
            ( "[mcp_servers.x]\ncommand = \"/bin/true\"\n\
               env_vars = [{source = \"local\"}]\n",
              Some
                ( [ "mcp_servers"; "x"; "env_vars" ],
                  "data did not match any variant of untagged enum \
                   McpServerEnvVar" ) );
            ( "[mcp_servers.x]\ncommand = \"/bin/true\"\n\
               env_vars = [{name = 1}]\n",
              Some
                ( [ "mcp_servers"; "x"; "env_vars" ],
                  "data did not match any variant of untagged enum \
                   McpServerEnvVar" ) );
            ( "[mcp_servers.x]\ncommand = \"/bin/true\"\n\
               env_vars = [{name = \"A\", bogus = 1}]\n",
              Some
                ( [ "mcp_servers"; "x"; "env_vars" ],
                  "data did not match any variant of untagged enum \
                   McpServerEnvVar" ) );
            ( "[mcp_servers.x]\ncommand = \"/bin/true\"\n\
               env_vars = [{name = \"A\", source = 1}]\n",
              Some
                ( [ "mcp_servers"; "x"; "env_vars" ],
                  "data did not match any variant of untagged enum \
                   McpServerEnvVar" ) );
            ( "[mcp_servers.x]\ncommand = \"/bin/true\"\nenv_vars = [1]\n",
              Some
                ( [ "mcp_servers"; "x"; "env_vars" ],
                  "data did not match any variant of untagged enum \
                   McpServerEnvVar" ) );
            ( "[model_providers.p.auth]\nargs = \"x\"\n",
              Some
                ( [ "model_providers"; "p"; "auth"; "args" ],
                  "invalid type: string \"x\", expected a sequence" ) );
            ( "[model_providers.p.auth]\ntimeout_ms = 0\n",
              Some
                ( [ "model_providers"; "p"; "auth"; "timeout_ms" ],
                  "invalid value: integer `0`, expected a nonzero u64" ) );
            ( "[model_providers.p.auth]\ncwd = 1\n",
              Some
                ( [ "model_providers"; "p"; "auth"; "cwd" ],
                  "invalid type: integer `1`, expected path string" ) );
            ( "[model_providers.p.aws.credential_export]\nargs = [1]\n",
              Some
                ( [
                    "model_providers";
                    "p";
                    "aws";
                    "credential_export";
                    "args";
                  ],
                  "invalid type: integer `1`, expected a string" ) );
            ( "[model_providers.p.aws.auth_refresh]\ntimeout_ms = -1\n",
              Some
                ( [
                    "model_providers";
                    "p";
                    "aws";
                    "auth_refresh";
                    "timeout_ms";
                  ],
                  "invalid value: integer `-1`, expected a nonzero u64" )
            );
            (* round 29: gateway_oauth is untagged, so these
               report the expecting message at the gateway path *)
            ( "[model_providers.p.gateway_oauth]\nscopes = \"x\"\n",
              Some
                ( [ "model_providers"; "p"; "gateway_oauth" ], "choose one gateway credential source: credential_export or OAuth settings (authorization_url, token_url, and client_id)" ) );
            ( "[model_providers.p.gateway_oauth]\n\
               authorization_url = \"https://a\"\nredirect_port = 70000\n",
              Some
                ( [ "model_providers"; "p"; "gateway_oauth" ], "choose one gateway credential source: credential_export or OAuth settings (authorization_url, token_url, and client_id)" ) );
            ( "[model_providers.p.gateway_oauth]\n\
               authorization_url = \"https://a\"\n\
               token_url = \"https://t\"\ndevice_authorization_url = 1\n",
              Some
                ( [ "model_providers"; "p"; "gateway_oauth" ], "choose one gateway credential source: credential_export or OAuth settings (authorization_url, token_url, and client_id)" ) );
            ( "[experimental_thread_store]\ntype = \"in_memory\"\n",
              Some ([ "experimental_thread_store" ], "missing field `id`") );
            ( "[experimental_thread_store]\ntype = \"in_memory\"\nid = 1\n",
              Some
                ( [ "experimental_thread_store" ],
                  "invalid type: integer `1`, expected a string" ) );
            ( "[experimental_thread_store]\ntype = \"local\"\nbogus = 1\n",
              None );
            ( "[experimental_thread_store]\ntype = \"in_memory\"\n\
               id = \"x\"\nbogus = 1\n",
              None );
            ( "[experimental_thread_store]\ntype = \"bogus\"\n",
              Some
                ( [ "experimental_thread_store"; "type" ],
                  "unknown variant `bogus`, expected `local` or \
                   `in_memory`" ) );
            ( "[[hooks.PreToolUse]]\n[[hooks.PreToolUse.hooks]]\ntype = \"command\"\n\
               timeout = -1\n",
              Some
                ( [ "hooks" ],
                  "invalid value: integer `-1`, expected u64" ) );
            ( "[[hooks.PreToolUse]]\n[[hooks.PreToolUse.hooks]]\ntype = \"command\"\n\
               onFailure = \"bogus\"\n",
              Some
                ( [ "hooks" ],
                  "unknown variant `bogus`, expected `continue` or \
                   `block`" ) );
            ( "[[hooks.PreToolUse]]\n[[hooks.PreToolUse.hooks]]\ntype = \"mcp_tool\"\n\
               tool = \"t\"\ninput = 1\n",
              Some
                ([ "hooks" ], "invalid type: integer `1`, expected a map")
            );
            ( "[[hooks.PreToolUse]]\n[[hooks.PreToolUse.hooks]]\ntype = \"mcp_tool\"\n\
               server = \"s\"\ntimeout = \"x\"\n",
              Some
                ( [ "hooks" ],
                  "invalid type: string \"x\", expected u64" ) );
            ( "[[hooks.PreToolUse]]\n[[hooks.PreToolUse.hooks]]\ntype = \"command\"\n\
               command = \"c\"\ncommandWindows = 1\n\
               command_windows = \"x\"\n",
              Some
                ( [ "hooks" ],
                  "invalid type: integer `1`, expected a string" ) );
            ( "[[hooks.PreToolUse]]\n[[hooks.PreToolUse.hooks]]\ntype = \"command\"\n\
               command = \"c\"\ncommand_windows = \"x\"\n\
               commandWindows = 1\n",
              Some ([ "hooks" ], "duplicate field `commandWindows`") );
            ( "[permissions.build.credentials]\n\
               files = [{extract = 7}]\n",
              Some
                ( [ "permissions" ],
                  "invalid type: integer `7`, expected a string" ) );
            ( "[permissions.build.network.mitm.hooks.h]\n\
               methods = \"GET\"\npath_prefixes = [\"/\"]\n\
               action = [\"a\"]\n",
              Some
                ( [ "permissions" ],
                  "invalid type: string \"GET\", expected a sequence" )
            );
            ( "[permissions.build.network.mitm.actions.a.\
               body_secret_substitution]\nport = 70000\n",
              Some
                ( [ "permissions" ],
                  "invalid value: integer `70000`, expected u16" ) );
            ( "[permissions.build.network.mitm.actions.a.aws_sigv4]\n\
               placeholder_access_key_id = \"M\"\nport = -1\n",
              Some
                ( [ "permissions" ],
                  "invalid value: integer `-1`, expected u16" ) );
            ( "[[skills.config]]\npath = 1\n",
              Some
                ( [ "skills"; "config"; "path" ],
                  "invalid type: integer `1`, expected path string" ) );
          ]);

  (* pass 17 scan, new coverage (51-case bootstrap decode sweep,
     oracle-probed): approval variant list carries the on-failure
     alias in both string and table forms; agents max_threads
     alias errors report the canonical field path; apps._default
     is a named struct (full path, AppsDefaultConfig fields)
     while named apps stay flatten-buffered at [apps]. *)
  check "pass17 approval alias list, agents alias path, apps default"
    (let err src =
       match T.parse src with
       | Error _ -> None
       | Ok v -> (
           match Ty.decode v with
           | Ok _ -> None
           | Error e -> Some (e.Ty.path, e.Ty.message))
     in
     let approval_msg =
       "unknown variant `bogus`, expected one of `untrusted`, \
        `on-failure`, `on-request`, `granular`, `never`"
     in
     err "approval_policy = \"bogus\"\n"
     = Some ([ "approval_policy" ], approval_msg)
     && err "[approval_policy]\nbogus = {}\n"
        = Some ([ "approval_policy" ], approval_msg)
     && err "[approval_policy]\nbogus = {}\nnever = {}\n"
        = Some
            ( [ "approval_policy" ],
              "wanted exactly 1 element, more than 1 element" )
     && err "[profiles.p]\napproval_policy = \"bogus\"\n"
        = Some ([ "profiles"; "p"; "approval_policy" ], approval_msg)
     && err "[agents]\nmax_threads = \"x\"\n"
        = Some
            ( [ "agents"; "max_concurrent_threads_per_session" ],
              "invalid type: string \"x\", expected usize" )
     && err "[apps._default]\nenabled = \"yes\"\n"
        = Some
            ( [ "apps"; "_default"; "enabled" ],
              "invalid type: string \"yes\", expected a boolean" )
     && err "[apps]\n_default = 5\n"
        = Some
            ( [ "apps"; "_default" ],
              "invalid type: integer `5`, expected struct \
               AppsDefaultConfig" )
     && err "[apps._default.tools.y]\nenabled = \"yes\"\n" = None
     && err "[apps.x]\nenabled = \"yes\"\n"
        = Some
            ( [ "apps" ], "invalid type: string \"yes\", expected a boolean" ));

  (* round 28: config.toml decode error order -- typed decoders
     (mcp server / model provider / sandbox / history / shell
     env) check present fields in document order, custom
     Deserialize conversions (tool_timeout duration, wire_api,
     shell filter enum) fire at their field position, and
     #[serde(flatten)] carriers (features toggles, agents roles,
     apps/plugins entries, hooks events, tui notifications,
     filesystem permission entries) are buffered after the
     direct fields however the document interleaves them.
     Swapped ill-typed pairs pin the first error exactly. *)
  check "round28 decode document-order + flatten buffering"
    (let err src =
       match T.parse src with
       | Error e -> Some ([ "parse" ], e.T.message)
       | Ok v -> (
           match Ty.decode v with
           | Ok _ -> None
           | Error e -> Some (e.Ty.path, e.Ty.message))
     in
     let chat_msg =
       "`wire_api = \"chat\"` is no longer supported.\n\
        How to fix: set `wire_api = \"responses\"` in your provider \
        config.\n\
        More info: https://github.com/openai/codex/discussions/7782"
     in
     List.for_all
       (fun (src, expected) -> err src = expected)
       [
         (* mcp server document order *)
         ( "[mcp_servers.x]\nurl = 1\ncommand = 2\n",
           Some
             ( [ "mcp_servers"; "x"; "url" ],
               "invalid type: integer `1`, expected a string" ) );
         ( "[mcp_servers.x]\ncommand = 2\nurl = 1\n",
           Some
             ( [ "mcp_servers"; "x"; "command" ],
               "invalid type: integer `2`, expected a string" ) );
         ( "[mcp_servers.x]\ncommand = \"/bin/true\"\nenabled = \"x\"\n\
            args = \"y\"\n",
           Some
             ( [ "mcp_servers"; "x"; "enabled" ],
               "invalid type: string \"x\", expected a boolean" ) );
         ( "[mcp_servers.x]\ncommand = \"/bin/true\"\nargs = \"y\"\n\
            enabled = \"x\"\n",
           Some
             ( [ "mcp_servers"; "x"; "args" ],
               "invalid type: string \"y\", expected a sequence" ) );
         ( "[mcp_servers.x]\ntool_timeout_sec = -1.0\ncommand = 1\n",
           Some
             ( [ "mcp_servers"; "x"; "tool_timeout_sec" ],
               "cannot convert float seconds to Duration: value is \
                negative" ) );
         ( "[mcp_servers.x]\ncommand = 1\ntool_timeout_sec = -1.0\n",
           Some
             ( [ "mcp_servers"; "x"; "command" ],
               "invalid type: integer `1`, expected a string" ) );
         ( "[mcp_servers.x]\nstartup_timeout_sec = \"x\"\nenabled = \"y\"\n",
           Some
             ( [ "mcp_servers"; "x"; "startup_timeout_sec" ],
               "invalid type: string \"x\", expected f64" ) );
         ( "[mcp_servers.x]\nenabled = \"y\"\nstartup_timeout_sec = \"x\"\n",
           Some
             ( [ "mcp_servers"; "x"; "enabled" ],
               "invalid type: string \"y\", expected a boolean" ) );
         ( "[mcp_servers.x]\ncommand = \"/bin/true\"\n\
            [mcp_servers.x.oauth]\ncallback_port = 70000\nclient_id = 1\n",
           Some
             ( [ "mcp_servers"; "x"; "oauth"; "callback_port" ],
               "invalid value: integer `70000`, expected u16" ) );
         ( "[mcp_servers.x]\ncommand = \"/bin/true\"\n\
            [mcp_servers.x.oauth]\nclient_id = 1\ncallback_port = 70000\n",
           Some
             ( [ "mcp_servers"; "x"; "oauth"; "client_id" ],
               "invalid type: integer `1`, expected a string" ) );
         ( "[mcp_servers.x]\ncommand = \"/bin/true\"\n\
            [mcp_servers.x.tools.t]\noutput_token_limit = 0\n\
            approval_mode = \"bogus\"\n",
           Some
             ( [ "mcp_servers"; "x"; "tools"; "t"; "output_token_limit" ],
               "invalid value: integer `0`, expected a nonzero usize" )
         );
         ( "[mcp_servers.x]\ncommand = \"/bin/true\"\n\
            [mcp_servers.x.tools.t]\napproval_mode = \"bogus\"\n\
            output_token_limit = 0\n",
           Some
             ( [ "mcp_servers"; "x"; "tools"; "t"; "approval_mode" ],
               "unknown variant `bogus`, expected one of `auto`, \
                `prompt`, `writes`, `approve`" ) );
         ( "[mcp_servers.x]\ncommand = \"/bin/true\"\nenv_vars = [1]\n\
            enabled = \"x\"\n",
           Some
             ( [ "mcp_servers"; "x"; "env_vars" ],
               "data did not match any variant of untagged enum \
                McpServerEnvVar" ) );
         ( "[mcp_servers.x]\ncommand = \"/bin/true\"\nenabled = \"x\"\n\
            env_vars = [1]\n",
           Some
             ( [ "mcp_servers"; "x"; "enabled" ],
               "invalid type: string \"x\", expected a boolean" ) );
         ( "[mcp_servers.x]\ncommand = \"/bin/true\"\n\
            omit_tools_from = [\"bogus\"]\nscopes = \"x\"\n",
           Some
             ( [ "mcp_servers"; "x"; "omit_tools_from" ],
               "unknown variant `bogus`, expected one of `code_mode`, \
                `deferred`, `direct`" ) );
         ( "[mcp_servers.x]\ncommand = \"/bin/true\"\nscopes = \"x\"\n\
            omit_tools_from = [\"bogus\"]\n",
           Some
             ( [ "mcp_servers"; "x"; "scopes" ],
               "invalid type: string \"x\", expected a sequence" ) );
         ( "[mcp_servers.x]\ncommand = \"/bin/true\"\nauth = \"bogus\"\n\
            startup_readiness = \"bogus2\"\n",
           Some
             ( [ "mcp_servers"; "x"; "auth" ],
               "unknown variant `bogus`, expected one of `oauth`, \
                `chatgpt`, `ema_auth`" ) );
         ( "[mcp_servers.x]\ncommand = \"/bin/true\"\n\
            startup_readiness = \"bogus2\"\nauth = \"bogus\"\n",
           Some
             ( [ "mcp_servers"; "x"; "startup_readiness" ],
               "unknown variant `bogus2`, expected `connection` or \
                `catalog`" ) );
         ( "[mcp_servers.x]\ncommand = \"/bin/true\"\n\
            tool_input_schema_max_bytes = 0\nname = 1\n",
           Some
             ( [ "mcp_servers"; "x"; "tool_input_schema_max_bytes" ],
               "invalid value: integer `0`, expected a nonzero usize" )
         );
         ( "[mcp_servers.x]\ncommand = \"/bin/true\"\nname = 1\n\
            tool_input_schema_max_bytes = 0\n",
           Some
             ( [ "mcp_servers"; "x"; "name" ],
               "invalid type: integer `1`, expected a string" ) );
         ( "[mcp_servers.x]\ncommand = \"/bin/true\"\n\
            http_headers = { a = 1 }\nenv = { b = 2 }\n",
           Some
             ( [ "mcp_servers"; "x"; "http_headers"; "a" ],
               "invalid type: integer `1`, expected a string" ) );
         ( "[mcp_servers.x]\ncommand = \"/bin/true\"\nenv = { b = 2 }\n\
            http_headers = { a = 1 }\n",
           Some
             ( [ "mcp_servers"; "x"; "env"; "b" ],
               "invalid type: integer `2`, expected a string" ) );
         ( "[mcp_servers.x]\ncommand = \"/bin/true\"\nbogus = 1\n\
            enabled = \"x\"\n",
           Some
             ( [ "mcp_servers"; "x"; "enabled" ],
               "invalid type: string \"x\", expected a boolean" ) );
         ( "[mcp_servers.x]\ncommand = \"/bin/true\"\n\
            startup_timeout_ms = -1\nrequired = \"x\"\n",
           Some
             ( [ "mcp_servers"; "x"; "startup_timeout_ms" ],
               "invalid value: integer `-1`, expected u64" ) );
         ( "[mcp_servers.x]\ncommand = \"/bin/true\"\nrequired = \"x\"\n\
            startup_timeout_ms = -1\n",
           Some
             ( [ "mcp_servers"; "x"; "required" ],
               "invalid type: string \"x\", expected a boolean" ) );
         ( "[mcp_servers.x]\noauth = 5\nenabled = \"x\"\n",
           Some
             ( [ "mcp_servers"; "x"; "oauth" ],
               "invalid type: integer `5`, expected struct \
                McpServerOAuthConfig" ) );
         ( "[mcp_servers.x]\nenabled = \"x\"\noauth = 5\n",
           Some
             ( [ "mcp_servers"; "x"; "enabled" ],
               "invalid type: string \"x\", expected a boolean" ) );
         (* model provider document order *)
         ( "[model_providers.p]\nbase_url = 1\nname = 2\n",
           Some
             ( [ "model_providers"; "p"; "base_url" ],
               "invalid type: integer `1`, expected a string" ) );
         ( "[model_providers.p]\nname = 2\nbase_url = 1\n",
           Some
             ( [ "model_providers"; "p"; "name" ],
               "invalid type: integer `2`, expected a string" ) );
         ( "[model_providers.p]\nwire_api = \"chat\"\nbase_url = 1\n",
           Some ([ "model_providers"; "p"; "wire_api" ], chat_msg) );
         ( "[model_providers.p]\nbase_url = 1\nwire_api = \"chat\"\n",
           Some
             ( [ "model_providers"; "p"; "base_url" ],
               "invalid type: integer `1`, expected a string" ) );
         ( "[model_providers.p]\nwire_api = \"bogus\"\n\
            request_max_retries = -1\n",
           Some
             ( [ "model_providers"; "p"; "wire_api" ],
               "unknown variant `bogus`, expected `responses`" ) );
         ( "[model_providers.p]\nrequest_max_retries = -1\n\
            wire_api = \"bogus\"\n",
           Some
             ( [ "model_providers"; "p"; "request_max_retries" ],
               "invalid value: integer `-1`, expected u64" ) );
         ( "[model_providers.p.auth]\nargs = \"x\"\ntimeout_ms = 0\n",
           Some
             ( [ "model_providers"; "p"; "auth"; "args" ],
               "invalid type: string \"x\", expected a sequence" ) );
         ( "[model_providers.p.auth]\ntimeout_ms = 0\nargs = \"x\"\n",
           Some
             ( [ "model_providers"; "p"; "auth"; "timeout_ms" ],
               "invalid value: integer `0`, expected a nonzero u64" ) );
         ( "[model_providers.p.aws]\nregion = 1\nprofile = 2\n",
           Some
             ( [ "model_providers"; "p"; "aws"; "region" ],
               "invalid type: integer `1`, expected a string" ) );
         ( "[model_providers.p.aws]\nprofile = 2\nregion = 1\n",
           Some
             ( [ "model_providers"; "p"; "aws"; "profile" ],
               "invalid type: integer `2`, expected a string" ) );
         ( "[model_providers.p.aws.credential_export]\ntimeout_ms = 0\n\
            args = \"x\"\n",
           Some
             ( [
                 "model_providers"; "p"; "aws"; "credential_export";
                 "timeout_ms";
               ],
               "invalid value: integer `0`, expected a nonzero u64" ) );
         ( "[model_providers.p.aws.credential_export]\nargs = \"x\"\n\
            timeout_ms = 0\n",
           Some
             ( [
                 "model_providers"; "p"; "aws"; "credential_export";
                 "args";
               ],
               "invalid type: string \"x\", expected a sequence" ) );
         (* round 29: untagged gateway_oauth -- field order inside
            the table cannot change the expecting error *)
         ( "[model_providers.p.gateway_oauth]\nscopes = \"x\"\nbogus = 1\n",
           Some
             ( [ "model_providers"; "p"; "gateway_oauth" ], "choose one gateway credential source: credential_export or OAuth settings (authorization_url, token_url, and client_id)" ) );
         ( "[model_providers.p.gateway_oauth]\nbogus = 1\nscopes = \"x\"\n",
           Some
             ( [ "model_providers"; "p"; "gateway_oauth" ], "choose one gateway credential source: credential_export or OAuth settings (authorization_url, token_url, and client_id)" ) );
         ( "[model_providers.p.gateway_oauth]\nredirect_port = 70000\n\
            authorization_url = 1\n",
           Some
             ( [ "model_providers"; "p"; "gateway_oauth" ], "choose one gateway credential source: credential_export or OAuth settings (authorization_url, token_url, and client_id)" ) );
         ( "[model_providers.p.gateway_oauth]\nauthorization_url = 1\n\
            redirect_port = 70000\n",
           Some
             ( [ "model_providers"; "p"; "gateway_oauth" ], "choose one gateway credential source: credential_export or OAuth settings (authorization_url, token_url, and client_id)" ) );
         ( "[model_providers.p.capabilities]\n\
            remote_compaction = \"bogus\"\ncyber_access_programs = \"x\"\n",
           Some
             ( [ "model_providers"; "p"; "capabilities"; "remote_compaction" ],
               "unknown variant `bogus`, expected `unsupported` or `v2`" )
         );
         ( "[model_providers.p.capabilities]\n\
            cyber_access_programs = \"x\"\nremote_compaction = \"bogus\"\n",
           Some
             ( [
                 "model_providers"; "p"; "capabilities";
                 "cyber_access_programs";
               ],
               "invalid type: string \"x\", expected a boolean" ) );
         ( "[model_providers.p]\ncredential_file = 1\n\
            requires_openai_auth = \"x\"\n",
           Some
             ( [ "model_providers"; "p"; "credential_file" ],
               "invalid type: integer `1`, expected path string" ) );
         ( "[model_providers.p]\nrequires_openai_auth = \"x\"\n\
            credential_file = 1\n",
           Some
             ( [ "model_providers"; "p"; "requires_openai_auth" ],
               "invalid type: string \"x\", expected a boolean" ) );
         ( "[model_providers.p]\nquery_params = { a = 1 }\n\
            http_headers = { b = 2 }\n",
           Some
             ( [ "model_providers"; "p"; "query_params"; "a" ],
               "invalid type: integer `1`, expected a string" ) );
         ( "[model_providers.p]\nhttp_headers = { b = 2 }\n\
            query_params = { a = 1 }\n",
           Some
             ( [ "model_providers"; "p"; "http_headers"; "b" ],
               "invalid type: integer `2`, expected a string" ) );
         ( "[model_providers.p]\nauth = 5\nname = 1\n",
           Some
             ( [ "model_providers"; "p"; "auth" ],
               "invalid type: integer `5`, expected struct \
                ModelProviderAuthInfo" ) );
         ( "[model_providers.p]\nname = 1\nauth = 5\n",
           Some
             ( [ "model_providers"; "p"; "name" ],
               "invalid type: integer `1`, expected a string" ) );
         (* sandbox / history / shell document order *)
         ( "[sandbox_workspace_write]\nnetwork_access = \"x\"\n\
            writable_roots = [1]\n",
           Some
             ( [ "sandbox_workspace_write"; "network_access" ],
               "invalid type: string \"x\", expected a boolean" ) );
         ( "[sandbox_workspace_write]\nwritable_roots = [1]\n\
            network_access = \"x\"\n",
           Some
             ( [ "sandbox_workspace_write"; "writable_roots" ],
               "invalid type: integer `1`, expected path string" ) );
         ( "[history]\nmax_bytes = -1\npersistence = \"bogus\"\n",
           Some
             ( [ "history"; "max_bytes" ],
               "invalid value: integer `-1`, expected usize" ) );
         ( "[history]\npersistence = \"bogus\"\nmax_bytes = -1\n",
           Some
             ( [ "history"; "persistence" ],
               "unknown variant `bogus`, expected `save-all` or `none`" )
         );
         ( "[shell_environment_policy]\nexclude = \"x\"\n\
            inherit = \"bogus\"\n",
           Some
             ( [ "shell_environment_policy"; "exclude" ],
               "invalid type: string \"x\", expected a sequence" ) );
         ( "[shell_environment_policy]\ninherit = \"bogus\"\n\
            exclude = \"x\"\n",
           Some
             ( [ "shell_environment_policy"; "inherit" ],
               "unknown variant `bogus`, expected one of `core`, `all`, \
                `none`" ) );
         ( "[shell_environment_policy]\nexclude = []\n\
            [shell_environment_policy.filters]\nA = \"bogus\"\n",
           Some
             ( [ "shell_environment_policy"; "filters"; "A" ],
               "unknown variant `bogus`, expected `include` or `exclude`" )
         );
         ( "[shell_environment_policy.filters]\nA = \"bogus\"\n\
            a = \"include\"\n",
           Some
             ( [ "shell_environment_policy"; "filters"; "A" ],
               "unknown variant `bogus`, expected `include` or `exclude`" )
         );
         ( "[shell_environment_policy]\nset = { A = 1 }\n\
            ignore_default_excludes = \"x\"\n",
           Some
             ( [ "shell_environment_policy"; "set"; "A" ],
               "invalid type: integer `1`, expected a string" ) );
         ( "[shell_environment_policy]\nignore_default_excludes = \"x\"\n\
            set = { A = 1 }\n",
           Some
             ( [ "shell_environment_policy"; "ignore_default_excludes" ],
               "invalid type: string \"x\", expected a boolean" ) );
         ( "[shell_environment_policy]\nfilters = { A = 1 }\n\
            experimental_use_profile = \"x\"\n",
           Some
             ( [ "shell_environment_policy"; "filters"; "A" ],
               "invalid type: integer `1`, expected enum \
                ShellEnvironmentPolicyFilter" ) );
         ( "[shell_environment_policy]\nexperimental_use_profile = \"x\"\n\
            filters = { A = 1 }\n",
           Some
             ( [ "shell_environment_policy"; "experimental_use_profile" ],
               "invalid type: string \"x\", expected a boolean" ) );
         (* flatten buffering: features *)
         ( "[features]\nunknown_toggle = \"x\"\n[features.code_mode]\n\
            enabled = \"y\"\n",
           Some
             ( [ "features"; "code_mode" ],
               "data did not match any variant of untagged enum \
                FeatureToml" ) );
         ( "[features]\ncode_mode = { enabled = \"y\" }\n\
            unknown_toggle = \"x\"\n",
           Some
             ( [ "features"; "code_mode" ],
               "data did not match any variant of untagged enum \
                FeatureToml" ) );
         ( "[features]\nunknown_toggle = \"x\"\n\
            [features.tool_registry]\nerror_on_tool_collisions = \"y\"\n",
           Some
             ( [ "features"; "tool_registry"; "error_on_tool_collisions" ],
               "invalid type: string \"y\", expected a boolean" ) );
         ( "[features]\nb_toggle = \"x\"\na_toggle = 1\n",
           Some
             ( [ "features"; "b_toggle" ],
               "invalid type: string \"x\", expected a boolean" ) );
         ( "[features.code_mode]\nenabled = \"y\"\n\
            [features.tool_registry]\nerror_on_tool_collisions = \"z\"\n",
           Some
             ( [ "features"; "code_mode" ],
               "data did not match any variant of untagged enum \
                FeatureToml" ) );
         ( "[features.tool_registry]\nerror_on_tool_collisions = \"z\"\n\
            [features.code_mode]\nenabled = \"y\"\n",
           Some
             ( [ "features"; "tool_registry"; "error_on_tool_collisions" ],
               "invalid type: string \"z\", expected a boolean" ) );
         (* flatten buffering: agents roles *)
         ( "[agents]\nresearcher = { description = 1 }\nmax_depth = \"x\"\n",
           Some
             ( [ "agents"; "max_depth" ],
               "invalid type: string \"x\", expected i32" ) );
         ( "[agents]\nmax_depth = \"x\"\nresearcher = { description = 1 }\n",
           Some
             ( [ "agents"; "max_depth" ],
               "invalid type: string \"x\", expected i32" ) );
         ( "[agents]\nb_role = { description = 1 }\n\
            a_role = { description = 2 }\n",
           Some
             ( [ "agents" ],
               "invalid type: integer `1`, expected a string" ) );
         (* flatten buffering: apps / plugins _default *)
         ( "[apps]\nx = { enabled = \"yes\" }\n\
            _default = { enabled = \"no\" }\n",
           Some
             ( [ "apps"; "_default"; "enabled" ],
               "invalid type: string \"no\", expected a boolean" ) );
         ( "[apps]\n_default = { enabled = \"no\" }\n\
            x = { enabled = \"yes\" }\n",
           Some
             ( [ "apps"; "_default"; "enabled" ],
               "invalid type: string \"no\", expected a boolean" ) );
         ( "[apps]\nb_app = { enabled = \"x\" }\na_app = { enabled = 1 }\n",
           Some
             ( [ "apps" ],
               "invalid type: string \"x\", expected a boolean" ) );
         ( "[plugins]\nx = { enabled = \"yes\" }\n\
            _default = { enabled = \"no\" }\n",
           Some
             ( [ "plugins"; "_default"; "enabled" ],
               "invalid type: string \"no\", expected a boolean" ) );
         ( "[plugins]\n_default = { enabled = \"no\" }\n\
            x = { enabled = \"yes\" }\n",
           Some
             ( [ "plugins"; "_default"; "enabled" ],
               "invalid type: string \"no\", expected a boolean" ) );
         ( "[plugins]\n_default = { remote_plugin_id = 1, enabled = true }\n\
            x = { enabled = true }\n",
           None );
         ( "[plugins]\nb_plugin = { enabled = \"x\" }\n\
            a_plugin = { enabled = 1 }\n",
           Some
             ( [ "plugins" ],
               "invalid type: string \"x\", expected a boolean" ) );
         (* flatten buffering: hooks state vs events *)
         ( "[hooks]\n\
            PreToolUse = [{ hooks = [{ type = \"command\", command = \"c\", \
            timeout = -1 }] }]\n[hooks.state.x]\nenabled = \"y\"\n",
           Some
             ( [ "hooks"; "state"; "x"; "enabled" ],
               "invalid type: string \"y\", expected a boolean" ) );
         ( "[hooks]\nstate = { x = { enabled = \"y\" } }\n\
            PreToolUse = [{ hooks = [{ type = \"command\", command = \"c\", \
            timeout = -1 }] }]\n",
           Some
             ( [ "hooks"; "state"; "x"; "enabled" ],
               "invalid type: string \"y\", expected a boolean" ) );
         (* flatten buffering: tui notifications *)
         ( "[tui]\nnotifications = 5\nanimations = \"x\"\n",
           Some
             ( [ "tui"; "animations" ],
               "invalid type: string \"x\", expected a boolean" ) );
         ( "[tui]\nanimations = \"x\"\nnotifications = 5\n",
           Some
             ( [ "tui"; "animations" ],
               "invalid type: string \"x\", expected a boolean" ) );
         ( "[tui]\nnotification_method = \"bogus\"\nnotifications = 5\n\
            animations = true\n",
           Some
             ( [ "tui" ],
               "unknown variant `bogus`, expected one of `auto`, `osc9`, \
                `osc777`, `bel`" ) );
         ( "[tui]\nnotifications = 5\nnotification_method = \"bogus\"\n",
           Some
             ( [ "tui" ],
               "data did not match any variant of untagged enum \
                Notifications" ) );
         (* flatten buffering: filesystem glob depth *)
         ( "[permissions.p.filesystem]\n\"/tmp\" = \"bogus\"\n\
            glob_scan_max_depth = -1\n",
           Some
             ( [ "permissions" ],
               "invalid value: integer `-1`, expected usize" ) );
         ( "[permissions.p.filesystem]\nglob_scan_max_depth = -1\n\
            \"/tmp\" = \"bogus\"\n",
           Some
             ( [ "permissions" ],
               "invalid value: integer `-1`, expected usize" ) );
       ]);


  (* round 29: GatewayOAuthConfig untagged exactness
     (gateway_oauth.rs).  The OAuth settings variant
     (deny_unknown_fields, three required fields) and the
     credential_export variant (deny_unknown_fields) are the only
     matches; delivery/openai_delivery are internally tagged on
     kind with deny_unknown_fields, credentials_store is the
     keyring/file enum, redirect_port is u16, credential_export
     timeout_ms is NonZeroU64 with unknown keys inside it ignored
     (no serde deny_unknown_fields there).  A table matching
     neither variant reports the expecting message at the
     gateway_oauth path in config.toml decode and bare from the
     provider decoder, never a field-level error; a non-table
     reports invalid type against the expecting message.  The
     requirements validator keeps its field-level wording but
     the same accept set (openai_delivery kind is required). *)
  check "round29 gateway_oauth untagged exactness"
    (let expecting =
       "choose one gateway credential source: credential_export or \
        OAuth settings (authorization_url, token_url, and client_id)"
     in
     let err src =
       match T.parse src with
       | Error e -> Some ([ "parse" ], e.T.message)
       | Ok v -> (
           match Ty.decode v with
           | Ok _ -> None
           | Error e -> Some (e.Ty.path, e.Ty.message))
     in
     let all label f xs =
       List.for_all
         (fun x ->
           let ok = f x in
           if not ok then
             Printf.printf "R29 %s FAIL %S -> %s\n%!" label x
               (match err x with
                | None -> "None"
                | Some (path, msg) -> String.concat "." path ^ ": " ^ msg);
           ok)
         xs
     in
     let gateway_err =
       Some ([ "model_providers"; "p"; "gateway_oauth" ], expecting)
     in
all "inv" (fun src -> err src = gateway_err)
       [
            "[model_providers.p]\nname = 'P'\n[model_providers.p.gateway_oauth]\n";
            "[model_providers.p]\nname = 'P'\n[model_providers.p.gateway_oauth]\nauthorization_url = 'https://a'\n";
            "[model_providers.p]\nname = 'P'\n[model_providers.p.gateway_oauth]\nauthorization_url = 'https://a'\ntoken_url = 'https://t'\n";
            "[model_providers.p]\nname = 'P'\n[model_providers.p.gateway_oauth]\nauthorization_url = 'https://a'\nclient_id = 'c'\n";
            "[model_providers.p]\nname = 'P'\n[model_providers.p.gateway_oauth]\ntoken_url = 'https://t'\nclient_id = 'c'\n";
            "[model_providers.p]\nname = 'P'\n[model_providers.p.gateway_oauth]\nauthorization_url = 'https://a'\ntoken_url = 'https://t'\nclient_id = 'c'\nscopes = 'x'\n";
            "[model_providers.p]\nname = 'P'\n[model_providers.p.gateway_oauth]\nauthorization_url = 'https://a'\ntoken_url = 'https://t'\nclient_id = 'c'\nscopes = [1]\n";
            "[model_providers.p]\nname = 'P'\n[model_providers.p.gateway_oauth]\nauthorization_url = 'https://a'\ntoken_url = 'https://t'\nclient_id = 'c'\nredirect_port = 70000\n";
            "[model_providers.p]\nname = 'P'\n[model_providers.p.gateway_oauth]\nauthorization_url = 'https://a'\ntoken_url = 'https://t'\nclient_id = 'c'\nredirect_port = -1\n";
            "[model_providers.p]\nname = 'P'\n[model_providers.p.gateway_oauth]\nauthorization_url = 'https://a'\ntoken_url = 'https://t'\nclient_id = 'c'\nredirect_port = 'x'\n";
            "[model_providers.p]\nname = 'P'\n[model_providers.p.gateway_oauth]\nauthorization_url = 'https://a'\ntoken_url = 'https://t'\nclient_id = 'c'\ncredentials_store = 'vault'\n";
            "[model_providers.p]\nname = 'P'\n[model_providers.p.gateway_oauth]\nauthorization_url = 'https://a'\ntoken_url = 'https://t'\nclient_id = 'c'\ncredentials_store = 1\n";
            "[model_providers.p]\nname = 'P'\n[model_providers.p.gateway_oauth]\nauthorization_url = 'https://a'\ntoken_url = 'https://t'\nclient_id = 'c'\ndevice_authorization_url = 1\n";
            "[model_providers.p]\nname = 'P'\n[model_providers.p.gateway_oauth]\nauthorization_url = 'https://a'\ntoken_url = 'https://t'\nclient_id = 'c'\nresource = 1\n";
            "[model_providers.p]\nname = 'P'\n[model_providers.p.gateway_oauth]\nauthorization_url = 1\ntoken_url = 'https://t'\nclient_id = 'c'\n";
            "[model_providers.p]\nname = 'P'\n[model_providers.p.gateway_oauth]\nauthorization_url = 'https://a'\ntoken_url = 'https://t'\nclient_id = 'c'\nbogus = 1\n";
            "[model_providers.p]\nname = 'P'\n[model_providers.p.gateway_oauth]\nauthorization_url = 'https://a'\ntoken_url = 'https://t'\nclient_id = 'c'\ndelivery = 5\n";
            "[model_providers.p]\nname = 'P'\n[model_providers.p.gateway_oauth]\nauthorization_url = 'https://a'\ntoken_url = 'https://t'\nclient_id = 'c'\ndelivery = {name = 'x'}\n";
            "[model_providers.p]\nname = 'P'\n[model_providers.p.gateway_oauth]\nauthorization_url = 'https://a'\ntoken_url = 'https://t'\nclient_id = 'c'\ndelivery = {kind = 'query', name = 'x'}\n";
            "[model_providers.p]\nname = 'P'\n[model_providers.p.gateway_oauth]\nauthorization_url = 'https://a'\ntoken_url = 'https://t'\nclient_id = 'c'\ndelivery = {kind = 'header'}\n";
            "[model_providers.p]\nname = 'P'\n[model_providers.p.gateway_oauth]\nauthorization_url = 'https://a'\ntoken_url = 'https://t'\nclient_id = 'c'\ndelivery = {kind = 'header', name = 1}\n";
            "[model_providers.p]\nname = 'P'\n[model_providers.p.gateway_oauth]\nauthorization_url = 'https://a'\ntoken_url = 'https://t'\nclient_id = 'c'\ndelivery = {kind = 'header', name = 'x', scheme = 1}\n";
            "[model_providers.p]\nname = 'P'\n[model_providers.p.gateway_oauth]\nauthorization_url = 'https://a'\ntoken_url = 'https://t'\nclient_id = 'c'\ndelivery = {kind = 'header', name = 'x', bogus = 1}\n";
            "[model_providers.p]\nname = 'P'\n[model_providers.p.gateway_oauth]\nauthorization_url = 'https://a'\ntoken_url = 'https://t'\nclient_id = 'c'\ndelivery = {kind = 'cookie', name = 'x', scheme = 'Bearer'}\n";
            "[model_providers.p]\nname = 'P'\n[model_providers.p.gateway_oauth]\nauthorization_url = 'https://a'\ntoken_url = 'https://t'\nclient_id = 'c'\ndelivery = {kind = 'cookie', name = 1}\n";
            "[model_providers.p]\nname = 'P'\n[model_providers.p.gateway_oauth]\nauthorization_url = 'https://a'\ntoken_url = 'https://t'\nclient_id = 'c'\nopenai_delivery = 5\n";
            "[model_providers.p]\nname = 'P'\n[model_providers.p.gateway_oauth]\nauthorization_url = 'https://a'\ntoken_url = 'https://t'\nclient_id = 'c'\nopenai_delivery = {name = 'x'}\n";
            "[model_providers.p]\nname = 'P'\n[model_providers.p.gateway_oauth]\nauthorization_url = 'https://a'\ntoken_url = 'https://t'\nclient_id = 'c'\nopenai_delivery = {kind = 'cookie', name = 'x'}\n";
            "[model_providers.p]\nname = 'P'\n[model_providers.p.gateway_oauth]\nauthorization_url = 'https://a'\ntoken_url = 'https://t'\nclient_id = 'c'\nopenai_delivery = {kind = 'header'}\n";
            "[model_providers.p]\nname = 'P'\n[model_providers.p.gateway_oauth]\nauthorization_url = 'https://a'\ntoken_url = 'https://t'\nclient_id = 'c'\nopenai_delivery = {kind = 'header', name = 1}\n";
            "[model_providers.p]\nname = 'P'\n[model_providers.p.gateway_oauth]\nauthorization_url = 'https://a'\ntoken_url = 'https://t'\nclient_id = 'c'\nopenai_delivery = {kind = 'header', name = 'x', scheme = 'Bearer'}\n";
            "[model_providers.p]\nname = 'P'\n[model_providers.p.gateway_oauth]\ncredential_export = 5\n";
            "[model_providers.p]\nname = 'P'\n[model_providers.p.gateway_oauth]\ncredential_export = {}\n";
            "[model_providers.p]\nname = 'P'\n[model_providers.p.gateway_oauth]\ncredential_export = {command = 1}\n";
            "[model_providers.p]\nname = 'P'\n[model_providers.p.gateway_oauth]\ncredential_export = {command = 'c', args = 'x'}\n";
            "[model_providers.p]\nname = 'P'\n[model_providers.p.gateway_oauth]\ncredential_export = {command = 'c', args = [1]}\n";
            "[model_providers.p]\nname = 'P'\n[model_providers.p.gateway_oauth]\ncredential_export = {command = 'c', timeout_ms = 0}\n";
            "[model_providers.p]\nname = 'P'\n[model_providers.p.gateway_oauth]\ncredential_export = {command = 'c', timeout_ms = -1}\n";
            "[model_providers.p]\nname = 'P'\n[model_providers.p.gateway_oauth]\ncredential_export = {command = 'c', timeout_ms = 'x'}\n";
            "[model_providers.p]\nname = 'P'\n[model_providers.p.gateway_oauth]\ncredential_export = {command = 'c'}\nbogus = 1\n";
            "[model_providers.p]\nname = 'P'\n[model_providers.p.gateway_oauth]\ncredential_export = {command = 'c'}\nclient_id = 'c'\n";
            "[model_providers.p]\nname = 'P'\n[model_providers.p.gateway_oauth]\ncredential_export = {command = 'c'}\ndelivery = {kind = 'query', name = 'x'}\n";
            "[model_providers.p]\nname = 'P'\n[model_providers.p.gateway_oauth]\ncredential_export = {command = 'c'}\nopenai_delivery = {name = 'x'}\n";
            "[model_providers.p]\nname = 'P'\n[model_providers.p.gateway_oauth]\ndelivery = {kind = 'header', name = 'x'}\n";
            "[model_providers.p]\nname = 'P'\n[model_providers.p.gateway_oauth]\nopenai_delivery = {kind = 'header', name = 'x'}\n";
       ]
     && all "val" (fun src -> err src = None)
          [
            "[model_providers.p]\nname = 'P'\n[model_providers.p.gateway_oauth]\nauthorization_url = 'https://a'\ntoken_url = 'https://t'\nclient_id = 'c'\n";
            "[model_providers.p]\nname = 'P'\n[model_providers.p.gateway_oauth]\nauthorization_url = 'https://a'\ntoken_url = 'https://t'\nclient_id = 'c'\ndevice_authorization_url = 'https://d'\nresource = 'r'\nscopes = ['openid']\nredirect_port = 0\ncredentials_store = 'file'\ndelivery = {kind = 'header', name = 'x-g', scheme = 'Token'}\nopenai_delivery = {kind = 'header', name = 'x-o'}\n";
            "[model_providers.p]\nname = 'P'\n[model_providers.p.gateway_oauth]\nauthorization_url = 'https://a'\ntoken_url = 'https://t'\nclient_id = 'c'\nscopes = []\nredirect_port = 65535\ncredentials_store = 'keyring'\n";
            "[model_providers.p]\nname = 'P'\n[model_providers.p.gateway_oauth]\nauthorization_url = 'https://a'\ntoken_url = 'https://t'\nclient_id = 'c'\ndelivery = {kind = 'cookie', name = 'session'}\n";
            "[model_providers.p]\nname = 'P'\n[model_providers.p.gateway_oauth]\nauthorization_url = 'https://a'\ntoken_url = 'https://t'\nclient_id = 'c'\ndelivery = {kind = 'header', name = 'x-g'}\n";
            "[model_providers.p]\nname = 'P'\n[model_providers.p.gateway_oauth]\ncredential_export = {command = 'c'}\n";
            "[model_providers.p]\nname = 'P'\n[model_providers.p.gateway_oauth]\ncredential_export = {command = 'c', args = ['--json'], timeout_ms = 1000}\ndelivery = {kind = 'cookie', name = 'session'}\nopenai_delivery = {kind = 'header', name = 'x-o'}\n";
            "[model_providers.p]\nname = 'P'\n[model_providers.p.gateway_oauth]\ncredential_export = {command = 'c', bogus = 1}\n";
          ]
     && err "[model_providers.p]\nname = 'P'\ngateway_oauth = 5\n"
        = Some
            ( [ "model_providers"; "p"; "gateway_oauth" ],
              "invalid type: integer `5`, expected " ^ expecting )
     && err "[model_providers.p]\nname = 'P'\ngateway_oauth = 'x'\n"
        = Some
            ( [ "model_providers"; "p"; "gateway_oauth" ],
              "invalid type: string \"x\", expected " ^ expecting )
     && err "[model_providers.p]\nname = 'P'\ngateway_oauth = []\n"
        = Some
            ( [ "model_providers"; "p"; "gateway_oauth" ],
              "invalid type: sequence, expected " ^ expecting )
     && err
          "[model_providers.p]\nname = 1\n\
           [model_providers.p.gateway_oauth]\nscopes = 'x'\n"
        = Some
            ( [ "model_providers"; "p"; "name" ],
              "invalid type: integer `1`, expected a string" )
     && err
          "[model_providers.p]\ngateway_oauth = {scopes = 'x'}\n\
           name = 1\n"
        = gateway_err
     && err
          "[model_providers.p]\nname = 1\n\
           gateway_oauth = {scopes = 'x'}\n"
        = Some
            ( [ "model_providers"; "p"; "name" ],
              "invalid type: integer `1`, expected a string" )
     (* provider decoder: same untagged accept set, bare expecting *)
     && all "pinv"
          (fun src ->
            match T.parse src with
            | Ok v -> Prov.decode_provider v = Error expecting
            | Error _ -> false)
          [
            "[gateway_oauth]\n";
            "[gateway_oauth]\nauthorization_url = 'https://a'\ntoken_url = 'https://t'\n";
            "[gateway_oauth]\nauthorization_url = 'https://a'\ntoken_url = 'https://t'\nclient_id = 'c'\nbogus = 1\n";
            "[gateway_oauth]\nauthorization_url = 'https://a'\ntoken_url = 'https://t'\nclient_id = 'c'\ncredentials_store = 'vault'\n";
            "[gateway_oauth]\nauthorization_url = 'https://a'\ntoken_url = 'https://t'\nclient_id = 'c'\nredirect_port = 70000\n";
            "[gateway_oauth]\nauthorization_url = 'https://a'\ntoken_url = 'https://t'\nclient_id = 'c'\ndelivery = {name = 'x'}\n";
            "[gateway_oauth]\nauthorization_url = 'https://a'\ntoken_url = 'https://t'\nclient_id = 'c'\ndelivery = {kind = 'cookie', name = 'x', scheme = 'Bearer'}\n";
            "[gateway_oauth]\nauthorization_url = 'https://a'\ntoken_url = 'https://t'\nclient_id = 'c'\nopenai_delivery = {name = 'x'}\n";
            "[gateway_oauth]\ncredential_export = {command = 'c', timeout_ms = 0}\n";
            "[gateway_oauth]\ncredential_export = {command = 'c'}\nbogus = 1\n";
            "[gateway_oauth]\ncredential_export = {command = 'c'}\nscopes = []\n";
            "[gateway_oauth]\ncredential_export = 5\n";
            "[gateway_oauth]\nauthorization_url = 'https://a'\ntoken_url = 'https://t'\nclient_id = 'c'\ndelivery = 5\n";
            "[gateway_oauth]\nauthorization_url = 'https://a'\ntoken_url = 'https://t'\nclient_id = 'c'\nscopes = [1]\n";
            "[gateway_oauth]\nauthorization_url = 1\ntoken_url = 'https://t'\nclient_id = 'c'\n";
            "[gateway_oauth]\nauthorization_url = 'https://a'\ntoken_url = 'https://t'\nclient_id = 'c'\nopenai_delivery = {kind = 'header', name = 'x', scheme = 'Bearer'}\n";
          ]
     && (match
           T.parse
             "[gateway_oauth]\nauthorization_url = 'https://a'\n\
              token_url = 'https://t'\nclient_id = 'c'\n"
         with
         | Ok v -> (
             match Prov.decode_provider v with
             | Ok p ->
                 p.Prov.gateway_oauth
                 = Some
                     (Prov.Oauth
                        {
                          Prov.authorization_url = "https://a";
                          device_authorization_url = None;
                          token_url = "https://t";
                          client_id = "c";
                          resource = None;
                          scopes = [];
                          redirect_port = None;
                          credentials_store = Prov.Keyring;
                          delivery =
                            Prov.Header
                              { name = "Authorization"; scheme = "Bearer" };
                          openai_delivery = None;
                        })
             | Error _ -> false)
         | Error _ -> false)
     && (match
           T.parse
             "[gateway_oauth]\nauthorization_url = 'https://a'\n\
              device_authorization_url = 'https://d'\n\
              token_url = 'https://t'\nclient_id = 'c'\n\
              resource = 'r'\nscopes = ['openid', 'profile']\n\
              redirect_port = 8080\ncredentials_store = 'file'\n\
              delivery = {kind = 'cookie', name = 'session'}\n\
              openai_delivery = {kind = 'header', name = 'x-o'}\n"
         with
         | Ok v -> (
             match Prov.decode_provider v with
             | Ok p ->
                 p.Prov.gateway_oauth
                 = Some
                     (Prov.Oauth
                        {
                          Prov.authorization_url = "https://a";
                          device_authorization_url = Some "https://d";
                          token_url = "https://t";
                          client_id = "c";
                          resource = Some "r";
                          scopes = [ "openid"; "profile" ];
                          redirect_port = Some 8080;
                          credentials_store = Prov.File;
                          delivery = Prov.Cookie { name = "session" };
                          openai_delivery =
                            Some (Prov.Openai_header { name = "x-o" });
                        })
             | Error _ -> false)
         | Error _ -> false)
     && (match
           T.parse
             "[gateway_oauth]\n\
              credential_export = {command = 'get', bogus = 1}\n\
              delivery = {kind = 'header', name = 'x-g'}\n"
         with
         | Ok v -> (
             match Prov.decode_provider v with
             | Ok p -> (
                 match p.Prov.gateway_oauth with
                 | Some
                     (Prov.Export
                        {
                          credential_export;
                          delivery;
                          openai_delivery = None;
                        }) ->
                     credential_export.Prov.command = "get"
                     && credential_export.Prov.args = []
                     && credential_export.Prov.timeout_ms = 30_000L
                     && delivery
                        = Prov.Header
                            { name = "x-g"; scheme = "Bearer" }
                 | _ -> false)
             | Error _ -> false)
         | Error _ -> false)
     && (match T.parse "gateway_oauth = 5\n" with
         | Ok v ->
             Prov.decode_provider v
             = Error ("invalid type: integer `5`, expected " ^ expecting)
         | Error _ -> false)
     (* requirements validator: same accept set, field wording *)
     && List.for_all
          (fun (src, expected) ->
            match T.parse src with
            | Ok v -> Req.validate_requirements_toml v = Error expected
            | Error _ -> false)
          [
            ( "[model_providers.p.gateway_oauth]\n\
               authorization_url = 'https://a'\n\
               token_url = 'https://t'\nclient_id = 'c'\n\
               openai_delivery = {name = 'x-o'}\n",
              "missing field `kind` in \
               model_providers.p.gateway_oauth.openai_delivery" );
            ( "[model_providers.p.gateway_oauth]\n\
               credential_export = {command = 'get'}\n\
               openai_delivery = {name = 'x-o'}\n",
              "missing field `kind` in \
               model_providers.p.gateway_oauth.openai_delivery" );
          ]
     && List.for_all
          (fun src ->
            match T.parse src with
            | Ok v -> Req.validate_requirements_toml v = Ok ()
            | Error _ -> false)
          [
            "[model_providers.p.gateway_oauth]\n\
             authorization_url = 'https://a'\ntoken_url = 'https://t'\n\
             client_id = 'c'\n\
             openai_delivery = {kind = 'header', name = 'x-o'}\n";
            "[model_providers.p.gateway_oauth]\n\
             credential_export = {command = 'get', bogus = 1}\n";
          ]);

  (* round 30: McpServerRequirement identity untagged exactness
     (protocol mcp_policy.rs, round 29's long-tail item).
     RawMcpServerIdentity is untagged, tried in order: Exact
     (itself untagged Command{command: String} then
     Url{url: String}, neither deny_unknown_fields), then the
     deny-unknown command matcher, then the deny-unknown url
     value matcher.  So a string command/url wins over every
     sibling -- unknown keys, the other key ill-typed, even a
     well-formed matcher table -- and command wins over url;
     a matcher table with any sibling matches no variant.
     Sibling fields beside [identity] are ignored (no
     deny_unknown_fields on RawMcpServerRequirement); without
     [identity] it is the missing-field error.  The requirements
     validator reports the same serde wording (round 32; it
     previously kept field-level wording); a regex expression
     is only a string at deserialize time. *)
  check "round30 mcp identity untagged exactness"
    (let module Typed =
       Codex_config.Codex_config_requirements_typed_surface
     in
     let ident src =
       match T.parse src with
       | Ok v -> Typed.decode_mcp_identity "s" v
       | Error e -> Error ("parse: " ^ e.T.message)
     in
     let req src =
       match T.parse src with
       | Ok v -> Req.validate_requirements_toml v
       | Error e -> Error ("parse: " ^ e.T.message)
     in
     let exactly_one =
       "data did not match any variant of untagged enum \
        RawMcpServerIdentity"
     in
     (* typed decode: exact values and variant precedence (20) *)
     List.for_all
       (fun (src, expected) -> ident src = Ok expected)
       [
         ("[identity]\ncommand = 'company-cli'\n", Typed.Legacy_command "company-cli");
         ("[identity]\nurl = 'https://example.com/mcp'\n", Typed.Legacy_url "https://example.com/mcp");
         ( "[identity]\ncommand = 'c'\nurl = 'https://u'\n",
           Typed.Legacy_command "c" );
         ( "[identity]\nurl = 'https://u'\ncommand = 'c'\n",
           Typed.Legacy_command "c" );
         ( "[identity]\ncommand = 'c'\nunknown = 1\n",
           Typed.Legacy_command "c" );
         ( "[identity]\nunknown = 1\nurl = 'https://u'\n",
           Typed.Legacy_url "https://u" );
         ( "[identity]\ncommand = 'c'\n\
            url = { match = 'prefix', value = 'https://u/' }\n",
           Typed.Legacy_command "c" );
         ( "[identity]\nurl = 'https://u'\n\
            command = { executable = 'e', args = [] }\n",
           Typed.Legacy_url "https://u" );
         ("[identity]\nurl = 'https://u'\ncommand = 7\n", Typed.Legacy_url "https://u");
         ("[identity]\ncommand = 'c'\nurl = 7\n", Typed.Legacy_command "c");
         ("[identity]\ncommand = ''\n", Typed.Legacy_command "");
         ("[identity]\nurl = ''\n", Typed.Legacy_url "");
         ( "[identity]\ncommand = { executable = 'e', args = [\
            { match = 'exact', value = 'mcp' }, \
            { match = 'prefix', value = '--' }] }\n",
           Typed.Matcher_command
             {
               executable = "e";
               args = [ Typed.Exact "mcp"; Typed.Prefix "--" ];
             } );
         ( "[identity]\ncommand = { executable = 'e', args = [] }\n",
           Typed.Matcher_command { executable = "e"; args = [] } );
         ( "[identity]\ncommand = { executable = '', args = [\
            { match = 'exact', value = '' }] }\n",
           Typed.Matcher_command
             { executable = ""; args = [ Typed.Exact "" ] } );
         ( "[identity]\nurl = { match = 'exact', value = 'https://u' }\n",
           Typed.Matcher_url (Typed.Exact "https://u") );
         ( "[identity]\nurl = { match = 'prefix', value = 'https://u/' }\n",
           Typed.Matcher_url (Typed.Prefix "https://u/") );
         ( "[identity]\nurl = { match = 'regex', expression = 'https://.*' }\n",
           Typed.Matcher_url (Typed.Regex "https://.*") );
         ( "unrelated = { x = 1 }\n[identity]\ncommand = 'c'\n",
           Typed.Legacy_command "c" );
         ( "identity = { command = 'c' }\nunrelated = 'ignored'\n",
           Typed.Legacy_command "c" );
       ]
     (* typed decode: no variant matches (42) *)
     && List.for_all
          (fun (src, message) -> ident src = Error message)
          [
            ("", "missing field `identity`");
            ("command = 'c'\n", "missing field `identity`");
            ( "url = { match = 'prefix', value = 'https://u/' }\n",
              "missing field `identity`" );
            ("unrelated = 'ignored'\n", "missing field `identity`");
            ("identity = 7\n", exactly_one);
            ("identity = 'x'\n", exactly_one);
            ("identity = []\n", exactly_one);
            ("identity = true\n", exactly_one);
            ("[identity]\n", exactly_one);
            ("[identity]\nunknown = 1\n", exactly_one);
            ("[identity]\ncommand = 7\n", exactly_one);
            ("[identity]\nurl = 7\n", exactly_one);
            ("[identity]\ncommand = 7\nurl = true\n", exactly_one);
            ("[identity]\ncommand = []\n", exactly_one);
            ("[identity]\nurl = []\n", exactly_one);
            ( "[identity]\nunknown = 'v'\n\
               command = { executable = 'e', args = [] }\n",
              exactly_one );
            ( "[identity]\ncommand = { executable = 'e', args = [] }\n\
               unknown = 'v'\n",
              exactly_one );
            ( "[identity]\ncommand = { executable = 'e', args = [] }\n\
               url = { match = 'exact', value = 'https://u' }\n",
              exactly_one );
            ( "[identity]\nurl = { match = 'exact', value = 'https://u' }\n\
               unknown = 'v'\n",
              exactly_one );
            ( "[identity]\ncommand = 7\n\
               url = { match = 'exact', value = 'https://u' }\n",
              exactly_one );
            ( "[identity]\nurl = { match = 'exact', value = 'https://u' }\n\
               command = { executable = 'e', args = [] }\n",
              exactly_one );
            ( "[identity]\ncommand = { executable = 'e', args = [] }\n\
               url = 7\n",
              exactly_one );
            ( "[identity]\ncommand = { executable = 'e', args = [], \
               unknown = 'v' }\n",
              exactly_one );
            ( "[identity]\ncommand = { args = [] }\n",
              exactly_one );
            ( "[identity]\ncommand = { executable = 'e' }\n",
              exactly_one );
            ( "[identity]\ncommand = { executable = 7, args = [] }\n",
              exactly_one );
            ( "[identity]\ncommand = { executable = 'e', args = 'x' }\n",
              exactly_one );
            ( "[identity]\ncommand = { executable = 'e', args = [7] }\n",
              exactly_one );
            ( "[identity]\ncommand = { executable = 'e', args = [\
               { match = 'bogus', value = 'x' }] }\n",
              exactly_one );
            ( "[identity]\ncommand = { executable = 'e', args = [\
               { match = 'exact' }] }\n",
              exactly_one );
            ( "[identity]\ncommand = { executable = 'e', args = [\
               { value = 'x' }] }\n",
              exactly_one );
            ( "[identity]\ncommand = { executable = 'e', args = [\
               { match = 'exact', value = 7 }] }\n",
              exactly_one );
            ( "[identity]\ncommand = { executable = 'e', args = [\
               { match = 'exact', value = 'x', bogus = 1 }] }\n",
              exactly_one );
            ( "[identity]\nurl = { match = 'bogus', value = 'x' }\n",
              exactly_one );
            ( "[identity]\nurl = { value = 'x' }\n",
              exactly_one );
            ( "[identity]\nurl = { match = 'exact' }\n",
              exactly_one );
            ( "[identity]\nurl = { match = 'exact', value = 7 }\n",
              exactly_one );
            ( "[identity]\nurl = { match = 'exact', value = 'x', \
               bogus = 1 }\n",
              exactly_one );
            ( "[identity]\nurl = { match = 'regex' }\n",
              exactly_one );
            ( "[identity]\nurl = { match = 'regex', expression = 7 }\n",
              exactly_one );
            ( "[identity]\nurl = { match = 'exact', expression = 'x' }\n",
              exactly_one );
            ( "[identity]\nurl = { match = 'regex', value = 'x' }\n",
              exactly_one );
          ]
     (* requirements validator: same accept set (10) *)
     && List.for_all (fun src -> req src = Ok ())
          [
            "[mcp_servers.docs.identity]\ncommand = 'c'\n\
             url = 'https://u'\nextra = 1\n";
            "[mcp_servers.docs.identity]\nurl = 'https://u'\n\
             command = { executable = 'e', args = [] }\n";
            "[mcp_servers.docs.identity]\ncommand = 'c'\n\
             url = { match = 'prefix', value = 'https://u/' }\n";
            "[mcp_servers.docs.identity]\n\
             command = { executable = 'e', args = [] }\n";
            "[mcp_servers.docs.identity]\n\
             url = { match = 'prefix', value = 'https://u/' }\n";
            "[mcp_servers.docs.identity]\n\
             url = { match = 'regex', expression = '[' }\n";
            "[mcp_servers.docs]\ndescription = 'ignored'\n\
             [mcp_servers.docs.identity]\ncommand = 'c'\n";
            "[plugins.'sample@test'.mcp_servers.sample.identity]\n\
             command = { executable = 'e', args = [] }\n";
            "[plugins.'sample@test'.mcp_servers.sample.identity]\n\
             url = 'https://u'\nunknown = 1\n";
            "[mcp_servers.docs.identity]\ncommand = { executable = 'e', \
             args = [{ match = 'regex', expression = '[' }] }\n";
          ]
     (* requirements validator: serde wording (14) *)
     && List.for_all
          (fun (src, message) -> req src = Error message)
          [
            ( "[mcp_servers.docs]\ndescription = 'x'\n",
              "missing field `identity`" );
            ( "[mcp_servers.docs]\nidentity = 7\n",
              "data did not match any variant of untagged enum RawMcpServerIdentity" );
            ( "[mcp_servers.docs.identity]\n",
              "data did not match any variant of untagged enum RawMcpServerIdentity" );
            ( "[mcp_servers.docs.identity]\ncommand = 7\nurl = 7\n",
              "data did not match any variant of untagged enum RawMcpServerIdentity" );
            ( "[mcp_servers.docs.identity]\nunknown = 'v'\n\
               command = { executable = 'e', args = [] }\n",
              "data did not match any variant of untagged enum RawMcpServerIdentity" );
            ( "[mcp_servers.docs.identity]\n\
               command = { executable = 'e', args = [] }\n\
               url = { match = 'exact', value = 'https://u' }\n",
              "data did not match any variant of untagged enum RawMcpServerIdentity" );
            ( "[mcp_servers.docs.identity]\n\
               url = { match = 'exact', value = 'https://u' }\n\
               unknown = 'v'\n",
              "data did not match any variant of untagged enum RawMcpServerIdentity" );
            ( "[mcp_servers.docs.identity]\ncommand = 7\n\
               url = { match = 'exact', value = 'https://u' }\n",
              "data did not match any variant of untagged enum RawMcpServerIdentity" );
            ( "[mcp_servers.docs.identity.command]\nexecutable = 'e'\n",
              "data did not match any variant of untagged enum RawMcpServerIdentity" );
            ( "[mcp_servers.docs.identity]\ncommand = { executable = 'e', \
               args = [], bogus = 1 }\n",
              "data did not match any variant of untagged enum RawMcpServerIdentity" );
            ( "[mcp_servers.docs.identity]\n\
               url = { match = 'bogus', value = 'x' }\n",
              "data did not match any variant of untagged enum RawMcpServerIdentity" );
            ( "[mcp_servers.docs.identity]\nurl = { match = 'exact' }\n",
              "data did not match any variant of untagged enum RawMcpServerIdentity" );
            ( "[plugins.'sample@test'.mcp_servers.sample.identity]\n\
               unknown = 'v'\ncommand = { executable = 'e', args = [] }\n",
              "data did not match any variant of untagged enum RawMcpServerIdentity" );
            ( "[mcp_servers]\ndocs = 7\n",
              "invalid type: integer `7`, expected struct RawMcpServerRequirement" );
          ]);


  (* round 31: mcp identity serde wording + regex loader validation
     + BTreeMap order (round 30's long-tail items; protocol
     mcp_policy.rs, config mcp_requirements.rs /
     config_requirements.rs validate_mcp_server_requirements).
     Deserialize: RawMcpServerIdentity is untagged, so every
     no-variant shape reports only the bare did-not-match message
     and a regex expression is a plain string.  Loader validation
     then compiles regexes (regex_lite wording verbatim, index
     wrapper for command args, server/plugin + source wrapper),
     iterating mcp_servers / plugins as BTreeMaps (sorted, top
     level before plugins).  matcher_matches uses the regex_lite
     full-value engine, not Str. *)
  check "round31 mcp identity wording regex loader btreemap order"
    (let module Typed =
       Codex_config.Codex_config_requirements_typed_surface
     in
     let ident src =
       match T.parse src with
       | Ok v -> Typed.decode_mcp_identity "s" v
       | Error e -> Error ("parse: " ^ e.T.message)
     in
     let validate ?(source = Req.Unknown) src =
       match T.parse src with
       | Ok v -> Typed.validate_mcp_requirements ~source v
       | Error e -> Error ("parse: " ^ e.T.message)
     in
     let no_variant =
       "data did not match any variant of untagged enum \
        RawMcpServerIdentity"
     in
     let unclosed_class =
       "invalid regex `[`: regex parse error:\n    [\n    ^\nerror: \
        unclosed character class"
     in
     let wrap_failure =
       "regex `(?x)mcp # trailing comment` cannot be used for \
        full-value matching: regex parse error:\n    \
        \\A(?:(?x)mcp # trailing comment)\\z\n      ^\nerror: \
        unclosed group"
     in
     let wrapped name reason =
       "invalid requirement for MCP server `" ^ name
       ^ "` (set by <unspecified>): " ^ reason
     in
     let broken key =
       Printf.sprintf
         "[mcp_servers.%s.identity]\n\
          url = { match = 'regex', expression = '[' }\n"
         key
     in
     (* decode: no variant matches (23) *)
     List.for_all
       (fun src -> ident src = Error no_variant)
       [
         "identity = 1979-05-27\n";
         "[identity]\ncommand = 1979-05-27\n";
         "[identity]\nurl = 1979-05-27\n";
         "[identity]\ncommand = { executable = 'e', args = [1979-05-27] }\n";
         "[identity]\nurl = { match = 7, value = 'x' }\n";
         "[identity]\nurl = { match = 'Regex', expression = 'x' }\n";
         "[identity]\nurl = { match = 'exact ', value = 'x' }\n";
         "[identity]\nurl = { match = 'exact', value = 'x', expression = 'y' }\n";
         "[identity]\nurl = { match = 'regex', expression = 'x', value = 'y' }\n";
         "[identity]\nurl = { match = 'prefix', expression = 'x' }\n";
         "[identity]\ncommand = { executable = [], args = [] }\n";
         "[identity]\ncommand = { executable = 'e', args = [[]] }\n";
         "[identity]\ncommand = { args = [], extra = 1 }\n";
         "identity = { command = { executable = 'e', args = [] }, other = {} }\n";
         "[identity]\nurl = { match = 'exact', value = 1979-05-27 }\n";
         "[identity]\ncommand = { executable = 1979-05-27, args = [] }\n";
         "[identity]\ncommand = true\nurl = { match = 'exact', value = 'x' }\n";
         "[identity]\nurl = false\ncommand = { executable = 'e', args = [] }\n";
         "[identity]\ncommand = { executable = 'e', args = [{ match = 'exact', value = 'x' }, 7] }\n";
         "[identity]\ncommand = { executable = 'e', args = [{ match = 'regex' }] }\n";
         "[identity]\nurl = { expression = 'x' }\n";
         "[identity]\nurl = { match = 'regex', expression = ['x'] }\n";
         "[identity]\ncommand = { executable = 'e', args = [{ match = 'prefix', value = 'x', bogus = 1 }] }\n";
       ]
     (* decode: uncompilable regex is still a string (10) *)
     && List.for_all
          (fun (src, expected) -> ident src = Ok expected)
          [
            ( "[identity]\nurl = { match = 'regex', expression = '[' }\n",
              Typed.Matcher_url (Typed.Regex "[") );
            ( "[identity]\nurl = { match = 'regex', expression = '(?=a)' }\n",
              Typed.Matcher_url (Typed.Regex "(?=a)") );
            ( "[identity]\nurl = { match = 'regex', expression = '(?x)mcp # trailing comment' }\n",
              Typed.Matcher_url (Typed.Regex "(?x)mcp # trailing comment") );
            ( "[identity]\nurl = { match = 'regex', expression = '\\y' }\n",
              Typed.Matcher_url (Typed.Regex "\\y") );
            ( "[identity]\nurl = { match = 'regex', expression = 'a{2,1}' }\n",
              Typed.Matcher_url (Typed.Regex "a{2,1}") );
            ( "[identity]\nurl = { match = 'regex', expression = '[z-a]' }\n",
              Typed.Matcher_url (Typed.Regex "[z-a]") );
            ( "[identity]\nurl = { match = 'regex', expression = '(a' }\n",
              Typed.Matcher_url (Typed.Regex "(a") );
            ( "[identity]\nurl = { match = 'regex', expression = '\\p{Nope}' }\n",
              Typed.Matcher_url (Typed.Regex "\\p{Nope}") );
            ( "[identity]\nurl = { match = 'regex', expression = '' }\n",
              Typed.Matcher_url (Typed.Regex "") );
            ( "[identity]\ncommand = { executable = 'e', args = [{ match = 'regex', expression = '[' }] }\n",
              Typed.Matcher_command
                { executable = "e"; args = [ Typed.Regex "[" ] } );
          ]
     (* loader validation: exact wrapped wording (15) *)
     && List.for_all
          (fun (src, message) -> validate src = Error message)
          [
            (broken "docs", wrapped "docs" unclosed_class);
            ( "[mcp_servers.docs.identity]\nurl = { match = 'regex', expression = '(?=a)' }\n",
              wrapped "docs"
                "invalid regex `(?=a)`: regex parse error:\n    (?=a)\n    ^^^\nerror: look-around, including look-ahead and look-behind, is not supported" );
            ( "[mcp_servers.docs.identity]\nurl = { match = 'regex', expression = '(a' }\n",
              wrapped "docs"
                "invalid regex `(a`: regex parse error:\n    (a\n    ^\nerror: unclosed group" );
            ( "[mcp_servers.docs.identity]\nurl = { match = 'regex', expression = '\\y' }\n",
              wrapped "docs"
                "invalid regex `\\y`: regex parse error:\n    \\y\n    ^^\nerror: unrecognized escape sequence" );
            ( "[mcp_servers.docs.identity]\nurl = { match = 'regex', expression = '[z-a]' }\n",
              wrapped "docs"
                "invalid regex `[z-a]`: regex parse error:\n    [z-a]\n     ^^^\nerror: invalid character class range, the start must be <= the end" );
            ( "[mcp_servers.docs.identity]\nurl = { match = 'regex', expression = 'a{2,1}' }\n",
              wrapped "docs"
                "invalid regex `a{2,1}`: regex parse error:\n    a{2,1}\n     ^^^^^\nerror: the range start is greater than the range end in a counted repetition" );
            ( "[mcp_servers.docs.identity]\nurl = { match = 'regex', expression = '\\p{Nope}' }\n",
              wrapped "docs"
                "invalid regex `\\p{Nope}`: regex parse error:\n    \\p{Nope}\n    ^^^^^^^^\nerror: unrecognized Unicode property name" );
            ( "[mcp_servers.docs.identity]\nurl = { match = 'regex', expression = '(?x)mcp # trailing comment' }\n",
              wrapped "docs" wrap_failure );
            ( "[mcp_servers.docs.identity]\ncommand = { executable = 'e', args = [{ match = 'exact', value = 'x' }, { match = 'regex', expression = '[' }] }\n",
              wrapped "docs"
                ("invalid argument matcher at index 1: " ^ unclosed_class) );
            ( "[mcp_servers.docs.identity]\ncommand = { executable = 'e', args = [{ match = 'regex', expression = '(?x)mcp # trailing comment' }] }\n",
              wrapped "docs"
                ("invalid argument matcher at index 0: " ^ wrap_failure) );
            ( "[mcp_servers.docs.identity]\ncommand = { executable = 'e', args = [{ match = 'regex', expression = '[' }, { match = 'regex', expression = '(a' }] }\n",
              wrapped "docs"
                ("invalid argument matcher at index 0: " ^ unclosed_class) );
            ( "[plugins.'sample@test'.mcp_servers.broken.identity]\nurl = { match = 'regex', expression = '[' }\n",
              wrapped "sample@test/broken" unclosed_class );
          ]
     && validate
          ~source:(Req.System_requirements_toml { file = "/etc/codex/requirements.toml" })
          (broken "docs")
        = Error
            ("invalid requirement for MCP server `docs` (set by \
              /etc/codex/requirements.toml): " ^ unclosed_class)
     && validate
          ~source:(Req.Enterprise_managed { id = "ent-1"; name = "Acme" })
          (broken "docs")
        = Error
            ("invalid requirement for MCP server `docs` (set by \
              enterprise-managed requirements Acme (ent-1)): "
            ^ unclosed_class)
     && validate
          ~source:
            (Req.Mdm_managed_preferences
               { domain = "com.example"; key = "requirements" })
          (broken "docs")
        = Error
            ("invalid requirement for MCP server `docs` (set by MDM \
              com.example:requirements): " ^ unclosed_class)
     (* loader validation: no regex to compile (6) *)
     && List.for_all
          (fun src -> validate src = Ok ())
          [
            "[mcp_servers.docs.identity]\ncommand = '['\n";
            "[mcp_servers.docs.identity]\nurl = '['\n";
            "[mcp_servers.docs.identity]\nurl = { match = 'exact', value = '[' }\n";
            "[mcp_servers.docs.identity]\nurl = { match = 'prefix', value = '[' }\n";
            "[mcp_servers.docs.identity]\nurl = { match = 'regex', expression = 'https://.*' }\n";
            "[mcp_servers.docs.identity]\ncommand = { executable = 'e', args = [{ match = 'exact', value = '[' }, { match = 'regex', expression = 'a|b' }] }\n";
          ]
     (* BTreeMap iteration order (10) *)
     && validate (broken "zeta" ^ broken "alpha")
        = Error (wrapped "alpha" unclosed_class)
     && validate
          ("[mcp_servers.alpha.identity]\ncommand = 'c'\n" ^ broken "zeta")
        = Error (wrapped "zeta" unclosed_class)
     && validate
          ("[plugins.'zeta@test'.mcp_servers.s.identity]\nurl = { match = 'regex', expression = '[' }\n"
          ^ "[plugins.'alpha@test'.mcp_servers.s.identity]\nurl = { match = 'regex', expression = '[' }\n")
        = Error (wrapped "alpha@test/s" unclosed_class)
     && validate
          ("[plugins.'p@test'.mcp_servers.zeta.identity]\nurl = { match = 'regex', expression = '[' }\n"
          ^ "[plugins.'p@test'.mcp_servers.alpha.identity]\nurl = { match = 'regex', expression = '[' }\n")
        = Error (wrapped "p@test/alpha" unclosed_class)
     && validate
          (broken "zeta"
          ^ "[plugins.'alpha@test'.mcp_servers.s.identity]\nurl = { match = 'regex', expression = '[' }\n")
        = Error (wrapped "zeta" unclosed_class)
     && validate
          ("[mcp_servers.alpha.identity]\ncommand = 'c'\n"
          ^ "[plugins.'p@test'.mcp_servers.s.identity]\nurl = { match = 'regex', expression = '[' }\n")
        = Error (wrapped "p@test/s" unclosed_class)
     && validate (broken "a" ^ broken "B")
        = Error (wrapped "B" unclosed_class)
     && validate (broken "'2'" ^ broken "'10'")
        = Error (wrapped "10" unclosed_class)
     && validate (broken "'a_b'" ^ broken "'a-b'")
        = Error (wrapped "a-b" unclosed_class)
     && validate (broken "'\xc3\xa9'" ^ broken "z")
        = Error (wrapped "z" unclosed_class)
     (* matcher_matches: regex_lite full-value semantics (18) *)
     && List.for_all
          (fun (expression, value, expected) ->
            Typed.matcher_matches (Typed.Regex expression) value = expected)
          [
            ("a|ab", "ab", true);
            ("a|ab", "b", false);
            ("\\d+", "123", true);
            ("\\d+", "12a", false);
            ("(?:ab)+", "abab", true);
            ("(?i)MCP", "mcp", true);
            ("a{2,3}", "aaa", true);
            ("a{2,3}", "aaaa", false);
            ("[a-z]+", "abc", true);
            ("a\\.b", "a.b", true);
            ("a\\.b", "axb", false);
            ("", "", true);
            ("", "x", false);
            ("[", "[", false);
            ("(?=a)a", "a", false);
            ("(a)\\1", "aa", true);
            ("^mcp$", "mcp", true);
            ("mcp|mcp-proxy", "mcp-proxy", true);
          ]
     (* non-table requirement (6) *)
     && List.for_all
          (fun (value, message) ->
            Typed.decode_mcp_identity "s" value = Error message)
          [
            ( T.Integer 7L,
              "invalid type: integer `7`, expected struct \
               RawMcpServerRequirement" );
            ( T.String "x",
              "invalid type: string \"x\", expected struct \
               RawMcpServerRequirement" );
            ( T.Boolean true,
              "invalid type: boolean `true`, expected struct \
               RawMcpServerRequirement" );
            ( T.Float 1.5,
              "invalid type: floating point `1.5`, expected struct \
               RawMcpServerRequirement" );
            ( T.Array [],
              "invalid type: sequence, expected struct \
               RawMcpServerRequirement" );
            ( T.Datetime ("1979-05-27", T.Local_date),
              "invalid type: string \"1979-05-27\", expected struct \
               RawMcpServerRequirement" );
          ]);



  (* round 32: mcp requirements deserialize wording + phase order
     (round 31's long-tail items; protocol mcp_policy.rs, config
     config_requirements.rs TryFrom).  The requirements validator
     now reports serde's exact wording instead of field-level
     context: BTreeMap containers expect a map, a plugin expects
     struct PluginMcpRequirements, a requirement expects struct
     RawMcpServerRequirement, a missing identity is the bare
     missing-field error, and every no-variant identity is the
     bare untagged message.  Deserialize errors are encountered
     in document order and are never wrapped in the loader-side
     ConstraintError; regex validation runs only after the whole
     document deserializes, sorted, wrapped. *)
  check "round32 mcp deserialize wording phase order"
    (let module Typed =
       Codex_config.Codex_config_requirements_typed_surface
     in
     let req src =
       match T.parse src with
       | Ok v -> Req.validate_requirements_toml v
       | Error e -> Error ("parse: " ^ e.T.message)
     in
     let validate src =
       match T.parse src with
       | Ok v -> Typed.validate_mcp_requirements ~source:Req.Unknown v
       | Error e -> Error ("parse: " ^ e.T.message)
     in
     let no_variant =
       "data did not match any variant of untagged enum \
        RawMcpServerIdentity"
     in
     let missing = "missing field `identity`" in
     let map_err ty = "invalid type: " ^ ty ^ ", expected a map" in
     let requirement_err ty =
       "invalid type: " ^ ty ^ ", expected struct RawMcpServerRequirement"
     in
     let plugin_err ty =
       "invalid type: " ^ ty ^ ", expected struct PluginMcpRequirements"
     in
     let broken key =
       Printf.sprintf
         "[mcp_servers.%s.identity]\n\
          url = { match = 'regex', expression = '[' }\n"
         key
     in
     let wrapped_broken name =
       "invalid requirement for MCP server `" ^ name
       ^ "` (set by <unspecified>): invalid regex `[`: regex parse \
          error:\n    [\n    ^\nerror: unclosed character class"
     in
     (* validator: container / struct / identity wording (24) *)
     List.for_all
       (fun (src, message) -> req src = Error message)
       [
         ("mcp_servers = 'x'\n", map_err "string \"x\"");
         ("mcp_servers = true\n", map_err "boolean `true`");
         ("mcp_servers = 1.5\n", map_err "floating point `1.5`");
         ("mcp_servers = []\n", map_err "sequence");
         ("mcp_servers = 1979-05-27\n", map_err "string \"1979-05-27\"");
         ("plugins = 'x'\n", map_err "string \"x\"");
         ("plugins = []\n", map_err "sequence");
         ("[plugins]\np = 'x'\n", plugin_err "string \"x\"");
         ("[plugins]\np = true\n", plugin_err "boolean `true`");
         ("[plugins]\np = []\n", plugin_err "sequence");
         ("[plugins.'p@test']\nmcp_servers = 7\n", map_err "integer `7`");
         ("[plugins.'p@test']\nmcp_servers = 'x'\n", map_err "string \"x\"");
         ("[mcp_servers]\ndocs = 'x'\n", requirement_err "string \"x\"");
         ("[mcp_servers]\ndocs = true\n", requirement_err "boolean `true`");
         ("[mcp_servers]\ndocs = 1.5\n", requirement_err "floating point `1.5`");
         ("[mcp_servers]\ndocs = []\n", requirement_err "sequence");
         ("[mcp_servers]\ndocs = 1979-05-27\n", requirement_err "string \"1979-05-27\"");
         ("[plugins.'p@test'.mcp_servers.sample]\ndescription = 'x'\n", missing);
         ("[mcp_servers.docs]\ndescription = 'x'\nextra = 1\n", missing);
         ("[mcp_servers.docs]\nidentity = 'x'\n", no_variant);
         ("[mcp_servers.docs]\nidentity = []\n", no_variant);
         ("[mcp_servers.docs]\nidentity = true\n", no_variant);
         ("[mcp_servers.docs]\nidentity = 1.5\n", no_variant);
         ("[mcp_servers.docs]\nidentity = 1979-05-27\n", no_variant);
       ]
     (* validator: deserialize errors in document order (8) *)
     && List.for_all
          (fun (src, message) -> req src = Error message)
          [
            ( "[mcp_servers.zeta]\ndescription = 'x'\n\
               [mcp_servers.alpha.identity]\n",
              missing );
            ( "[mcp_servers.alpha.identity]\n\
               [mcp_servers.zeta]\ndescription = 'x'\n",
              no_variant );
            ( "[plugins]\np = 7\n[mcp_servers.docs]\ndescription = 'x'\n",
              plugin_err "integer `7`" );
            ( "[mcp_servers.docs]\ndescription = 'x'\n[plugins]\np = 7\n",
              missing );
            ( "[mcp_servers]\nzeta = 7\n[mcp_servers.alpha]\n\
               description = 'x'\n",
              requirement_err "integer `7`" );
            ( "[mcp_servers.alpha]\ndescription = 'x'\n[mcp_servers]\n\
               zeta = 7\n",
              missing );
            ( "[plugins.'zeta@test'.mcp_servers.s]\ndescription = 'x'\n\
               [plugins.'alpha@test'.mcp_servers.s.identity]\n",
              missing );
            ( "[plugins.'alpha@test'.mcp_servers.s.identity]\n\
               [plugins.'zeta@test'.mcp_servers.s]\ndescription = 'x'\n",
              no_variant );
          ]
     (* loader: deserialize failures bare, never wrapped (13) *)
     && List.for_all
          (fun (src, message) -> validate src = Error message)
          [
            ("[mcp_servers.docs]\ndescription = 'x'\n", missing);
            ( "[plugins.'p@test'.mcp_servers.sample]\ndescription = 'x'\n",
              missing );
            ("[mcp_servers.docs.identity]\n", no_variant);
            ("[plugins.'p@test'.mcp_servers.sample.identity]\n", no_variant);
            ("[mcp_servers]\ndocs = 7\n", requirement_err "integer `7`");
            ( "[plugins.'p@test'.mcp_servers]\nsample = 'x'\n",
              requirement_err "string \"x\"" );
            ("mcp_servers = 7\n", map_err "integer `7`");
            ("plugins = 'x'\n", map_err "string \"x\"");
            ("[plugins]\np = 7\n", plugin_err "integer `7`");
            ("[plugins.'p@test']\nmcp_servers = []\n", map_err "sequence");
          ]
     && Typed.validate_mcp_requirements ~source:Req.Unknown (T.Integer 7L)
        = Error
            "invalid type: integer `7`, expected struct ConfigRequirementsToml"
     && Typed.validate_mcp_requirements ~source:Req.Unknown (T.String "x")
        = Error
            "invalid type: string \"x\", expected struct ConfigRequirementsToml"
     && Typed.validate_mcp_requirements ~source:Req.Unknown (T.Array [])
        = Error "invalid type: sequence, expected struct ConfigRequirementsToml"
     (* loader: whole document deserializes before any regex
        validation, however the document orders them (10) *)
     && List.for_all
          (fun (src, message) -> validate src = Error message)
          [
            ( broken "alpha"
              ^ "[mcp_servers.zeta]\ndescription = 'x'\n",
              missing );
            ( "[mcp_servers.zeta]\ndescription = 'x'\n" ^ broken "alpha",
              missing );
            ( "[plugins.'p@test'.mcp_servers.s.identity]\n\
               url = { match = 'regex', expression = '[' }\n\
               [mcp_servers.docs]\ndescription = 'x'\n",
              missing );
            ( broken "docs"
              ^ "[plugins.'p@test'.mcp_servers.sample.identity]\n",
              no_variant );
            ( "[plugins.'alpha@test'.mcp_servers.s.identity]\n\
               url = { match = 'regex', expression = '[' }\n\
               [plugins.'zeta@test'.mcp_servers.s]\ndescription = 'x'\n",
              missing );
            ( "mcp_servers = 7\n\
               [plugins.'p@test'.mcp_servers.s.identity]\n\
               url = { match = 'regex', expression = '[' }\n",
              map_err "integer `7`" );
            ("plugins = 7\n" ^ broken "docs", map_err "integer `7`");
            ( "[mcp_servers.zeta]\ndescription = 'x'\n\
               [mcp_servers.alpha.identity]\n",
              missing );
            ( "[mcp_servers.alpha.identity]\n\
               [mcp_servers.zeta]\ndescription = 'x'\n",
              no_variant );
            ( broken "zeta"
              ^ "[mcp_servers.alpha.identity]\ncommand = 'c'\n",
              wrapped_broken "zeta" );
          ]
     (* loader: ignored keys and exact identities accept (8) *)
     && List.for_all
          (fun src -> validate src = Ok ())
          [
            "";
            "mcp_servers = {}\nplugins = {}\n";
            "[plugins.'p@test']\n";
            "[plugins.'p@test']\nfuture_field = { nested = 1 }\n";
            "future_field = 7\n[mcp_servers.docs.identity]\ncommand = 'c'\n";
            "[mcp_servers.docs]\ndescription = 'x'\n\
             [mcp_servers.docs.identity]\ncommand = 'c'\n";
            "[mcp_servers.docs.identity]\ncommand = 'c'\n\
             url = { match = 'regex', expression = '[' }\n";
            "[mcp_servers.docs.identity]\n\
             command = { executable = 'e', args = [\
             { match = 'exact', value = '[' }] }\n";
          ]
     (* validator: regex is a plain string at deserialize (6) *)
     && List.for_all
          (fun src -> req src = Ok ())
          [
            "[mcp_servers.docs.identity]\n\
             url = { match = 'regex', expression = '[' }\n";
            "[mcp_servers.docs.identity]\n\
             command = { executable = 'e', args = [\
             { match = 'regex', expression = '[' }] }\n";
            "[plugins.'p@test'.mcp_servers.sample.identity]\n\
             url = { match = 'regex', expression = '[' }\n";
            "[mcp_servers.docs.identity]\ncommand = 'c'\n\
             url = { match = 'regex', expression = '[' }\n";
            "[plugins.'p@test']\nfuture_field = 1\n\
             [plugins.'p@test'.mcp_servers.sample.identity]\n\
             command = 'c'\n";
            "future_field = { nested = 1 }\n\
             [mcp_servers.docs.identity]\nurl = 'https://u'\n";
          ]);


  (* round 33: serde Unexpected value spelling (round 32's long-tail
     item).  Invalid-type errors carry the value, not just its type:
     integer `7`, string "x" (Rust Debug escaping), boolean `true`,
     floating point `1.5` (Rust f64 Display: shortest round-trip,
     never exponent notation), sequence, map.  Requirements
     validator / typed loader / gateway / config_server / network /
     web_search surfaces now share Codex_toml.unexpected with the
     config.toml decoder instead of reporting the bare type name. *)
  check "round33 serde unexpected value spelling"
    (let module Typed =
       Codex_config.Codex_config_requirements_typed_surface
     in
     let req src =
       match T.parse src with
       | Ok v -> Req.validate_requirements_toml v
       | Error e -> Error ("parse: " ^ e.T.message)
     in
     let oauth_expecting =
       "OAuth settings with both authorization_url and token_url (and \
        client_id), or neither endpoint for discovery"
     in
     (* unexpected spelling matrix (32) *)
     List.for_all
       (fun (value, spelling) -> T.unexpected value = spelling)
       [
         (T.Integer 0L, "integer `0`");
         (T.Integer (-1L), "integer `-1`");
         (T.Integer Int64.max_int, "integer `9223372036854775807`");
         (T.Integer Int64.min_int, "integer `-9223372036854775808`");
         (T.String "", "string \"\"");
         (T.String "a'b", "string \"a'b\"");
         (T.String "a\"b", "string \"a\\\"b\"");
         (T.String "a\\b", "string \"a\\\\b\"");
         (T.String "a\nb\tc\rd\000e", "string \"a\\nb\\tc\\rd\\0e\"");
         (T.String "\001\031\127", "string \"\\u{1}\\u{1f}\\u{7f}\"");
         (T.String "caf\xc3\xa9 \xe4\xb8\xad\xe6\x96\x87",
          "string \"caf\xc3\xa9 \xe4\xb8\xad\xe6\x96\x87\"");
         (T.String "\xf0\x9f\xa6\xa1", "string \"\xf0\x9f\xa6\xa1\"");
         (T.Float 0.0, "floating point `0`");
         (T.Float (-0.0), "floating point `-0`");
         (T.Float 1.0, "floating point `1`");
         (T.Float (-1.5), "floating point `-1.5`");
         (T.Float 0.1, "floating point `0.1`");
         (T.Float 0.30000000000000004, "floating point `0.30000000000000004`");
         (T.Float 1e20, "floating point `100000000000000000000`");
         (T.Float 1e-7, "floating point `0.0000001`");
         (T.Float 1.23e-10, "floating point `0.000000000123`");
         ( T.Float 123456789.123456789,
           "floating point `123456789.12345679`" );
         (T.Float Float.infinity, "floating point `inf`");
         (T.Float Float.neg_infinity, "floating point `-inf`");
         (T.Float Float.nan, "floating point `NaN`");
         (T.Float 2.5e15, "floating point `2500000000000000`");
         (T.Float 1e-6, "floating point `0.000001`");
         (T.Boolean true, "boolean `true`");
         (T.Boolean false, "boolean `false`");
         (T.Array [ T.Integer 1L ], "sequence");
         (T.Table [ ("a", T.Integer 1L) ], "map");
         ( T.Datetime ("1979-05-27T07:32:00Z", T.Offset_datetime),
           "string \"1979-05-27T07:32:00Z\"" );
       ]
     (* requirements validator surfaces (32) *)
     && List.for_all
          (fun (src, message) -> req src = Error message)
          [
            ( "gateway = 'x'\n",
              "invalid type: string \"x\", expected struct \
               GatewayRequirementsToml" );
            ( "gateway = true\n",
              "invalid type: boolean `true`, expected struct \
               GatewayRequirementsToml" );
            ( "gateway = 1.5\n",
              "invalid type: floating point `1.5`, expected struct \
               GatewayRequirementsToml" );
            ( "gateway = []\n",
              "invalid type: sequence, expected struct \
               GatewayRequirementsToml" );
            ( "gateway = 1979-05-27\n",
              "invalid type: string \"1979-05-27\", expected struct \
               GatewayRequirementsToml" );
            ( "config_server = 'x'\n",
              "invalid type: string \"x\", expected struct ConfigServer" );
            ( "config_server = 1.5\n",
              "invalid type: floating point `1.5`, expected struct \
               ConfigServer" );
            ( "config_server = []\n",
              "invalid type: sequence, expected struct ConfigServer" );
            ( "[gateway]\nbase_url = true\n",
              "invalid type: boolean `true`, expected a string for key \
               `base_url`" );
            ( "[gateway]\nbase_url = 1.5\n",
              "invalid type: floating point `1.5`, expected a string for \
               key `base_url`" );
            ( "[gateway]\nbase_url = []\n",
              "invalid type: sequence, expected a string for key \
               `base_url`" );
            ( "[gateway]\nbase_url = {}\n",
              "invalid type: map, expected a string for key `base_url`" );
            ( "[gateway]\nauth = 'x'\n",
              "invalid type: string \"x\", expected struct GatewayAuth" );
            ( "[gateway]\nauth = true\n",
              "invalid type: boolean `true`, expected struct GatewayAuth" );
            ( "[gateway]\nauth = []\n",
              "invalid type: sequence, expected struct GatewayAuth" );
            ( "[config_server]\noauth = 'x'\n",
              "invalid type: string \"x\", expected " ^ oauth_expecting );
            ( "[config_server]\noauth = true\n",
              "invalid type: boolean `true`, expected " ^ oauth_expecting );
            ( "[config_server]\noauth = []\n",
              "invalid type: sequence, expected " ^ oauth_expecting );
            ( "[config_server]\nbase_url = true\n",
              "invalid type: boolean `true`, expected a string for key \
               `base_url`" );
            ( "[config_server]\nbase_url = []\n",
              "invalid type: sequence, expected a string for key \
               `base_url`" );
            ("mcp_servers = -3\n", "invalid type: integer `-3`, expected a map");
            ( "mcp_servers = 2.5\n",
              "invalid type: floating point `2.5`, expected a map" );
            ( "mcp_servers = 'a\"b'\n",
              "invalid type: string \"a\\\"b\", expected a map" );
            ( "[plugins]\np = 2.5\n",
              "invalid type: floating point `2.5`, expected struct \
               PluginMcpRequirements" );
            ( "[plugins]\np = false\n",
              "invalid type: boolean `false`, expected struct \
               PluginMcpRequirements" );
          ]
     && Req.validate_requirements_toml (T.Float 2.5)
        = Error
            "invalid type: floating point `2.5`, expected struct \
             ConfigRequirementsToml"
     && Req.validate_requirements_toml (T.Boolean false)
        = Error
            "invalid type: boolean `false`, expected struct \
             ConfigRequirementsToml"
     && (match Req.decode_requirements ~source:Req.Unknown (T.String "x") with
         | Error message ->
             message
             = "invalid type: string \"x\", expected struct \
                ConfigRequirementsToml"
         | Ok _ -> false)
     && Req.decode_network_requirements (T.Integer 7L)
        = Error
            "invalid type: integer `7`, expected struct \
             NetworkRequirementsToml"
     && Req.decode_network_requirements (T.String "x")
        = Error
            "invalid type: string \"x\", expected struct \
             NetworkRequirementsToml"
     && (match T.parse "[tools]\nweb_search = 1.5\n" with
         | Ok v ->
             Ty.tools_web_search_config v
             = Error
                 "invalid type: floating point `1.5`, expected a boolean \
                  or struct WebSearchToolConfig"
         | Error _ -> false)
     && (match T.parse "[tools]\nweb_search = []\n" with
         | Ok v ->
             Ty.tools_web_search_config v
             = Error
                 "invalid type: sequence, expected a boolean or struct \
                  WebSearchToolConfig"
         | Error _ -> false)
     (* config.toml decoder spelling (6) *)
     && List.for_all
          (fun (src, path, message) ->
            match T.parse src with
            | Ok v -> (
                match Ty.decode v with
                | Error e -> e.Ty.path = path && e.Ty.message = message
                | Ok _ -> false)
            | Error _ -> false)
          [
            ( "model = 1e20\n",
              [ "model" ],
              "invalid type: floating point `100000000000000000000`, \
               expected a string" );
            ( "model = 0.1\n",
              [ "model" ],
              "invalid type: floating point `0.1`, expected a string" );
            ( "daybreak = \"a\\nb\"\n",
              [ "daybreak" ],
              "invalid type: string \"a\\nb\", expected a boolean" );
            ( "model = true\n",
              [ "model" ],
              "invalid type: boolean `true`, expected a string" );
            ( "model = []\n",
              [ "model" ],
              "invalid type: sequence, expected a string" );
            ( "model = {}\n",
              [ "model" ],
              "invalid type: map, expected a string" );
          ]
     (* typed loader surfaces (4) *)
     && Typed.validate_mcp_requirements ~source:Req.Unknown (T.Float 2.5)
        = Error
            "invalid type: floating point `2.5`, expected struct \
             ConfigRequirementsToml"
     && Typed.validate_mcp_requirements ~source:Req.Unknown (T.Boolean true)
        = Error
            "invalid type: boolean `true`, expected struct \
             ConfigRequirementsToml"
     && Typed.validate_mcp_requirements ~source:Req.Unknown
          (T.Datetime ("1979-05-27", T.Local_date))
        = Error
            "invalid type: string \"1979-05-27\", expected struct \
             ConfigRequirementsToml"
     && Typed.decode_mcp_identity "s" (T.Float (-0.0))
        = Error
            "invalid type: floating point `-0`, expected struct \
             RawMcpServerRequirement");


  (* round 34: serde Unexpected value spelling in the remaining
     TOML decoders (round 33's long-tail item): model_provider,
     mcp, permissions, tui, extensions, path/shell-env and ema
     reported the bare type name; all 55 sites plus the hardcoded
     hostname_patterns / shell-env sequence-element wordings now
     share Codex_toml.unexpected.  70 exact pins. *)
  check "round34 serde unexpected remaining decoders"
    (let prov src msg =
       match T.parse src with
       | Ok v -> Prov.decode_provider v = Error msg
       | Error _ -> false
     in
     let delivery src msg =
       match T.parse src with
       | Ok v -> Prov.decode_delivery v = Error msg
       | Error _ -> false
     in
     let mcp src msg =
       match T.parse src with
       | Ok v -> Mcp.decode_mcp_server "s" v = Error msg
       | Error _ -> false
     in
     let mcp_ema src msg =
       match T.parse src with
       | Ok v -> Mcp.decode_enterprise_managed_auth v = Error msg
       | Error _ -> false
     in
     let shell src msg =
       match T.parse src with
       | Ok v ->
           LT.validate_shell_environment_policy_filter_config v = Error msg
       | Error _ -> false
     in
     let profiles src msg =
       match T.parse src with
       | Ok v ->
           (match
              LT.plan_profile_v2_migration ~codex_home:"/home/.codex"
                ~profile:"work" v
            with
           | Error e -> e = msg
           | Ok _ -> false)
       | Error _ -> false
     in
     (* model_provider decode_provider (20) *)
     List.for_all (fun (src, msg) -> prov src msg)
       [
         ( "name = 7\n",
           "invalid type: integer `7`, expected a string for key `name`" );
         ( "requires_openai_auth = 'yes'\n",
           "invalid type: string \"yes\", expected a boolean for key \
            `requires_openai_auth`" );
         ( "request_max_retries = 1.5\n",
           "invalid type: floating point `1.5`, expected u64 for key \
            `request_max_retries`" );
         ( "http_headers = {k = 7}\n",
           "invalid type: integer `7`, expected a string for key \
            `http_headers.k`" );
         ( "http_headers = 7\n",
           "invalid type: integer `7`, expected a map for key \
            `http_headers`" );
         ( "[auth]\ncommand = 'x'\nargs = [7]\n",
           "invalid type: integer `7`, expected a string for key `args`" );
         ( "[auth]\ncommand = 'x'\nargs = 'x'\n",
           "invalid type: string \"x\", expected a sequence for key `args`" );
         ( "[aws]\ncredential_export = 7\n",
           "invalid type: integer `7`, expected struct \
            CredentialExportConfig" );
         ( "[aws]\nauth_refresh = 'x'\n",
           "invalid type: string \"x\", expected struct AwsAuthRefreshConfig"
         );
         ( "aws = true\n",
           "invalid type: boolean `true`, expected struct \
            ModelProviderAwsAuthInfo" );
         ( "auth = []\n",
           "invalid type: sequence, expected struct ModelProviderAuthInfo" );
         ( "[capabilities]\nremote_compaction = 7\n",
           "invalid type: integer `7`, expected enum \
            RemoteCompactionSupport" );
         ( "capabilities = 'x'\n",
           "invalid type: string \"x\", expected struct \
            ModelProviderCapabilities" );
         ( "wire_api = 7\n",
           "invalid type: integer `7`, expected enum WireApi" );
         ( "gateway_oauth = true\n",
           "invalid type: boolean `true`, expected choose one gateway \
            credential source: credential_export or OAuth settings \
            (authorization_url, token_url, and client_id)" );
         ( "name = 1979-05-27\n",
           "invalid type: string \"1979-05-27\", expected a string for key \
            `name`" );
         ( "base_url = 2.5\n",
           "invalid type: floating point `2.5`, expected a string for key \
            `base_url`" );
         ( "supports_websockets = []\n",
           "invalid type: sequence, expected a boolean for key \
            `supports_websockets`" );
         ( "query_params = []\n",
           "invalid type: sequence, expected a map for key `query_params`" );
       ]
     && Prov.decode_provider (T.Integer 7L)
        = Error
            "invalid type: integer `7`, expected struct ModelProviderInfo"
     (* gateway delivery direct decode (4) *)
     && List.for_all (fun (src, msg) -> delivery src msg)
          [
            ( "delivery = {kind = 'header', name = 7}\n",
              "invalid type: integer `7`, expected a string for key `name`"
            );
            ( "delivery = {kind = 'header', name = 'x', scheme = 7}\n",
              "invalid type: integer `7`, expected a string for key \
               `scheme`" );
            ( "delivery = {kind = 7, name = 'x'}\n",
              "invalid type: integer `7`, expected a string for key `kind`"
            );
            ( "delivery = 'x'\n",
              "invalid type: string \"x\", expected enum GatewayOAuthDelivery"
            );
          ]
     (* mcp decode_mcp_server (18) *)
     && List.for_all (fun (src, msg) -> mcp src msg)
          [
            ( "command = 7\n",
              "invalid type: integer `7`, expected a string for key \
               `command`" );
            ( "enabled = 'yes'\n",
              "invalid type: string \"yes\", expected a boolean for key \
               `enabled`" );
            ( "args = [7]\n",
              "invalid type: integer `7`, expected a string for key `args`" );
            ( "args = 'x'\n",
              "invalid type: string \"x\", expected a sequence for key \
               `args`" );
            ( "env = {k = true}\n",
              "invalid type: boolean `true`, expected a string for key \
               `env.k`" );
            ("env = 7\n", "invalid type: integer `7`, expected a map for key `env`");
            ( "env_vars = [7]\n",
              "invalid type: integer `7`, expected enum McpServerEnvVar" );
            ( "env_vars = 'x'\n",
              "invalid type: string \"x\", expected a sequence for key \
               `env_vars`" );
            ( "oauth = 'x'\n",
              "invalid type: string \"x\", expected struct \
               McpServerOAuthConfig" );
            ( "tools = {t = 7}\n",
              "invalid type: integer `7`, expected struct \
               McpServerToolConfig for key `tools.t`" );
            ( "tools = 7\n",
              "invalid type: integer `7`, expected a map for key `tools`" );
            ( "auth = 7\n",
              "invalid type: integer `7`, expected enum McpServerAuth" );
            ( "startup_timeout_sec = 'x'\n",
              "invalid type: string \"x\", expected f64 for key \
               `startup_timeout_sec`" );
            ( "startup_timeout_ms = 1.5\n",
              "invalid type: floating point `1.5`, expected u64 for key \
               `startup_timeout_ms`" );
            ( "startup_readiness = 7\n",
              "invalid type: integer `7`, expected enum McpStartupReadiness"
            );
            ( "default_tools_approval_mode = true\n",
              "invalid type: boolean `true`, expected enum AppToolApproval"
            );
            ( "cwd = 2.5\n",
              "invalid type: floating point `2.5`, expected a string for \
               key `cwd`" );
          ]
     && Mcp.decode_mcp_server "s" (T.String "x")
        = Error
            "invalid type: string \"x\", expected struct McpServerConfig"
     (* mcp ema + ema authority (7) *)
     && List.for_all (fun (src, msg) -> mcp_ema src msg)
          [
            ( "[idp]\nissuer = 7\nclient_id = 'c'\n",
              "invalid type: integer `7`, expected a string for key \
               `issuer`" );
            ( "[idp]\nissuer = 'i'\nclient_id = 'c'\n\
               token_endpoint_auth_method = 7\n",
              "invalid type: integer `7`, expected enum \
               McpEmaTokenEndpointAuthMethod" );
            ( "idp = 'x'\n",
              "invalid type: string \"x\", expected struct \
               McpServerIdpOAuthConfig" );
          ]
     && EmaAuth.decode_idp
          (T.Table [ ("issuer", T.Integer 7L); ("client_id", T.String "c") ])
        = Error "invalid type: integer `7`, expected a string for key `issuer`"
     && EmaAuth.decode_idp
          (T.Table
             [
               ("issuer", T.String "i");
               ("client_id", T.String "c");
               ("token_endpoint_auth_method", T.Boolean true);
             ])
        = Error
            "invalid type: boolean `true`, expected enum \
             McpEmaTokenEndpointAuthMethod"
     && EmaAuth.decode_enterprise_managed_auth
          (T.Table [ ("idp", T.Array []) ])
        = Error
            "invalid type: sequence, expected struct McpServerIdpOAuthConfig"
     && EmaAuth.decode_idp
          (T.Table [ ("issuer", T.String "i"); ("client_id", T.Array []) ])
        = Error "invalid type: sequence, expected a string for key `client_id`"
     (* permissions (2) *)
     && Perm.decode_profile (T.Integer 7L)
        = Error
            "invalid type: integer `7`, expected struct PermissionProfileToml"
     && Perm.decode_profile (T.Float 2.5)
        = Error
            "invalid type: floating point `2.5`, expected struct \
             PermissionProfileToml"
     (* tui keymap (5) *)
     && Tui.decode_keybindings (T.Integer 7L)
        = Error
            "invalid type: integer `7`, expected a keybinding string or a \
             list of keybinding strings"
     && Tui.decode_keybindings (T.Array [ T.Boolean true ])
        = Error
            "invalid type: boolean `true`, expected a keybinding string or \
             a list of keybinding strings"
     && Tui.decode_keybindings (T.Table [])
        = Error
            "invalid type: map, expected a keybinding string or a list of \
             keybinding strings"
     && Tui.decode_keymap (T.Table [ ("global", T.Integer 7L) ])
        = Error
            "invalid type: integer `7`, expected struct for keymap context \
             `global`"
     && Tui.decode_keymap (T.String "x")
        = Error "invalid type: string \"x\", expected struct TuiKeymap"
     (* extensions (4) *)
     && Ext.decode_hooks_toml (T.Integer 7L)
        = Error "invalid type: integer `7`, expected struct HooksToml"
     && Ext.decode_hooks_toml (T.Array [])
        = Error "invalid type: sequence, expected struct HooksToml"
     && (match T.parse "[domains]\n\"example.com\" = 7\n" with
         | Ok v ->
             Ext.decode_application_network v
             = Error
                 "invalid type: integer `7`, expected enum \
                  NetworkDomainPermissionToml"
         | Error _ -> false)
     && (match T.parse "domains = 'x'\n" with
         | Ok v ->
             Ext.decode_application_network v
             = Error
                 "invalid type: string \"x\", expected a map"
         | Error _ -> false)
     (* shell environment policy filter config (5) *)
     && List.for_all (fun (src, msg) -> shell src msg)
          [
            ( "[shell_environment_policy]\nexclude = 'x'\n",
              "invalid type: string \"x\", expected a sequence" );
            ( "[shell_environment_policy]\nexclude = [7]\n",
              "invalid type: integer `7`, expected a string at \
               shell_environment_policy.exclude" );
            ( "[shell_environment_policy]\ninclude_only = [true]\n",
              "invalid type: boolean `true`, expected a string at \
               shell_environment_policy.include_only" );
            ( "[shell_environment_policy.filters]\nPATH = 7\n",
              "invalid type: integer `7`, expected enum \
               ShellEnvironmentPolicyFilter" );
            ( "[shell_environment_policy]\nfilters = 'x'\n",
              "invalid type: string \"x\", expected a map" );
          ]
     (* legacy profiles migration (3) *)
     && List.for_all (fun (src, msg) -> profiles src msg)
          [
            ( "[profiles]\nwork = 7\n",
              "invalid type: integer `7`, expected struct ConfigProfile for \
               key `profiles.work`" );
            ( "profiles = 7\n",
              "invalid type: integer `7`, expected a map for key `profiles`"
            );
            ( "[profiles]\nwork = 'x'\n",
              "invalid type: string \"x\", expected struct ConfigProfile for \
               key `profiles.work`" );
          ]
     (* requirements hostname_patterns hardcoded wording (2) *)
     && (match
           T.parse
             "remote_sandbox_config = [{hostname_patterns = \
              '*.example.com'}]\n"
         with
         | Ok v ->
             Req.validate_requirements_toml v
             = Error
                 "invalid type: string \"*.example.com\", expected a \
                  sequence for `hostname_patterns`"
         | Error _ -> false)
     && (match
           T.parse
             "remote_sandbox_config = [{hostname_patterns = \"a\\\"b\"}]\n"
         with
         | Ok v ->
             Req.validate_requirements_toml v
             = Error
                 "invalid type: string \"a\\\"b\", expected a sequence for \
                  `hostname_patterns`"
         | Error _ -> false));


  (* round 35: serde Unexpected value spelling on the JSON side
     (round 34's long-tail item): cloud-backend fragments/settings/
     messages/voices/accounts, plugin archive download, JWT claims,
     hook handler config and loader ModelsResponse reported
     "invalid type for field/key ..." or "invalid type: expected
     ..." with no value; all now spell the value (null = unit
     value, floats by f64 value, strings Rust-Debug quoted), and a
     non-object where a struct is expected is the serde struct
     error instead of missing-field/default.  74 exact pins. *)
  check "round35 serde unexpected json decoders"
    (let obj fields = Cloud.Json_object fields in
     let num raw = Cloud.Json_number raw in
     let str v = Cloud.Json_string v in
     (* cloud backend fragments (5) *)
     CB.delivered_fragment_of_json (obj [ ("id", num "7") ])
     = Error "invalid type: integer `7`, expected a string for field `id`"
     && CB.delivered_fragment_of_json
          (obj [ ("id", str "a"); ("name", Cloud.Json_bool true) ])
        = Error
            "invalid type: boolean `true`, expected a string for field \
             `name`"
     && CB.delivered_fragment_of_json
          (obj
             [
               ("id", str "a"); ("name", str "n"); ("contents", num "1.50");
             ])
        = Error
            "invalid type: floating point `1.5`, expected a string for \
             field `contents`"
     && CB.delivered_fragment_of_json (obj [ ("id", Cloud.Json_null) ])
        = Error "invalid type: unit value, expected a string for field `id`"
     && CB.delivered_fragment_of_json (str "x")
        = Error
            "invalid type: string \"x\", expected struct \
             DeliveredTomlFragment"
     (* fragments sequence (3) *)
     && CB.fragments_of_json_strict (str "x")
        = Error "invalid type: string \"x\", expected a sequence"
     && CB.fragments_of_json_strict (obj [])
        = Error "invalid type: map, expected a sequence"
     && CB.fragments_of_json_strict Cloud.Json_null
        = Error "invalid type: unit value, expected a sequence"
     (* managed layers (3) *)
     && CB.managed_layers_of_json
          (obj [ ("baseline", str "x"); ("system_overlay", Cloud.Json_array []) ])
        = Error "invalid type: string \"x\", expected a sequence"
     && CB.managed_layers_of_json
          (obj
             [
               ("baseline", Cloud.Json_array []); ("system_overlay", num "7");
             ])
        = Error "invalid type: integer `7`, expected a sequence"
     && CB.managed_layers_of_json (Cloud.Json_array [])
        = Error
            "invalid type: sequence, expected struct DeliveredManagedLayers"
     (* delivered config/requirements + bundle (8) *)
     && CB.delivered_config_toml_of_json
          (obj [ ("enterprise_managed", num "7") ])
        = Error "invalid type: integer `7`, expected a sequence"
     && CB.delivered_config_toml_of_json
          (obj [ ("managed_layers", str "x") ])
        = Error
            "invalid type: string \"x\", expected struct \
             DeliveredManagedLayers"
     && CB.delivered_config_toml_of_json (Cloud.Json_bool true)
        = Error
            "invalid type: boolean `true`, expected struct \
             DeliveredConfigToml"
     && CB.delivered_requirements_toml_of_json
          (obj [ ("enterprise_managed", Cloud.Json_bool false) ])
        = Error "invalid type: boolean `false`, expected a sequence"
     && CB.delivered_requirements_toml_of_json (num "7")
        = Error
            "invalid type: integer `7`, expected struct \
             DeliveredRequirementsToml"
     && CB.config_bundle_response_of_json (obj [ ("config_toml", num "7") ])
        = Error
            "invalid type: integer `7`, expected struct DeliveredConfigToml"
     && CB.config_bundle_response_of_json
          (obj [ ("requirements_toml", Cloud.Json_array []) ])
        = Error
            "invalid type: sequence, expected struct \
             DeliveredRequirementsToml"
     && CB.config_bundle_response_of_json (str "x")
        = Error
            "invalid type: string \"x\", expected struct ConfigBundleResponse"
     (* config file response (4) *)
     && CB.config_file_response_of_json (obj [ ("contents", num "7") ])
        = Error
            "invalid type: integer `7`, expected a string for field \
             `contents`"
     && CB.config_file_response_of_json (obj [ ("sha256", Cloud.Json_bool true) ])
        = Error
            "invalid type: boolean `true`, expected a string for field \
             `sha256`"
     && CB.config_file_response_of_json
          (obj [ ("updated_at", Cloud.Json_array []) ])
        = Error
            "invalid type: sequence, expected a string for field \
             `updated_at`"
     && CB.config_file_response_of_json Cloud.Json_null
        = Error
            "invalid type: unit value, expected struct ConfigFileResponse"
     (* user settings (2) *)
     && CB.codex_user_settings_of_json
          (obj [ ("commit_attribution_enabled", str "yes") ])
        = Error
            "invalid type: string \"yes\", expected a boolean for field \
             `commit_attribution_enabled`"
     && CB.codex_user_settings_of_json (Cloud.Json_array [])
        = Error
            "invalid type: sequence, expected struct \
             CodexUserSettingsResponse"
     (* workspace messages (7) *)
     && CB.workspace_message_of_json (obj [ ("message_id", num "7") ])
        = Error
            "invalid type: integer `7`, expected a string for field \
             `message_id`"
     && CB.workspace_message_of_json
          (obj
             [
               ("message_id", str "m");
               ("message_type", Cloud.Json_bool true);
             ])
        = Error
            "invalid type: boolean `true`, expected a string for field \
             `message_type`"
     && CB.workspace_message_of_json
          (obj
             [
               ("message_id", str "m");
               ("message_type", str "headline");
               ("message_body", str "b");
               ("created_at", num "1.5");
             ])
        = Error
            "invalid type: floating point `1.5`, expected a string for \
             field `created_at`"
     && CB.workspace_message_of_json (str "x")
        = Error
            "invalid type: string \"x\", expected struct \
             CodexWorkspaceMessage"
     && CB.workspace_messages_of_json (obj [ ("messages", str "x") ])
        = Error
            "invalid type: string \"x\", expected a sequence for field \
             `messages`"
     && CB.workspace_messages_of_json
          (obj [ ("messages", Cloud.Json_array [ num "7" ]) ])
        = Error
            "invalid type: integer `7`, expected struct \
             CodexWorkspaceMessage"
     && CB.workspace_messages_of_json (Cloud.Json_bool false)
        = Error
            "invalid type: boolean `false`, expected struct \
             CodexWorkspaceMessagesResponse"
     (* voices (6) *)
     && CB.voice_settings_of_json
          (obj [ ("selected", num "7"); ("voices", Cloud.Json_array []) ])
        = Error
            "invalid type: integer `7`, expected a string for field \
             `selected`"
     && CB.voice_settings_of_json
          (obj [ ("selected", str "v"); ("voices", str "x") ])
        = Error
            "invalid type: string \"x\", expected a sequence for field \
             `voices`"
     && CB.voice_option_of_json (obj [ ("voice", Cloud.Json_bool true) ])
        = Error
            "invalid type: boolean `true`, expected a string for field \
             `voice`"
     && CB.voice_option_of_json
          (obj [ ("voice", str "v"); ("name", num "7") ])
        = Error
            "invalid type: integer `7`, expected a string for field `name`"
     && CB.voice_settings_of_json (Cloud.Json_array [])
        = Error "invalid type: sequence, expected struct VoiceSettings"
     && CB.voice_option_of_json Cloud.Json_null
        = Error "invalid type: unit value, expected struct VoiceOption"
     (* accounts (7) *)
     && CB.accounts_check_of_json (obj [ ("accounts", str "x") ])
        = Error "data did not match any variant of untagged enum RawAccounts"
     && CB.account_entry_of_json (obj [ ("id", num "7") ])
        = Error "invalid type: integer `7`, expected a string for field `id`"
     && CB.account_entry_of_json
          (obj [ ("id", str "a"); ("is_deactivated", str "yes") ])
        = Error
            "invalid type: string \"yes\", expected a boolean for field \
             `is_deactivated`"
     && CB.account_entry_of_json
          (obj [ ("id", str "a"); ("structure", num "7") ])
        = Error
            "invalid type: integer `7`, expected a string for field \
             `structure`"
     && CB.account_entry_of_json
          (obj [ ("id", str "a"); ("enable_account_switching", str "yes") ])
        = Error
            "invalid type: string \"yes\", expected a boolean for field \
             `enable_account_switching`"
     && CB.accounts_check_of_json (Cloud.Json_array [])
        = Error
            "invalid type: sequence, expected struct RawAccountsCheckResponse"
     && CB.account_entry_of_json (str "x")
        = Error "invalid type: string \"x\", expected struct AccountEntry"
     (* plugin archive download (6) *)
     && Bundle.archive_download_of_json
          (obj [ ("bundle_download_url", num "7") ])
        = Error
            "invalid type: integer `7`, expected a string for \
             bundle_download_url"
     && Bundle.archive_download_of_json
          (obj [ ("bundle_download_url", Cloud.Json_bool true) ])
        = Error
            "invalid type: boolean `true`, expected a string for \
             bundle_download_url"
     && Bundle.archive_download_of_json
          (obj [ ("bundle_download_url", Cloud.Json_array []) ])
        = Error
            "invalid type: sequence, expected a string for \
             bundle_download_url"
     && Bundle.archive_download_of_json (str "x")
        = Error
            "invalid type: string \"x\", expected struct \
             RemotePluginArchiveDownload"
     && Bundle.archive_download_of_json (num "7")
        = Error
            "invalid type: integer `7`, expected struct \
             RemotePluginArchiveDownload"
     && Bundle.archive_download_of_json Cloud.Json_null
        = Error
            "invalid type: unit value, expected struct \
             RemotePluginArchiveDownload"
     (* JWT claims (8) *)
     && Live.parse_chatgpt_jwt_claims "h.eyJlbWFpbCI6N30.s"
        = Error
            (Live.Id_json
               ( Live.Sj_data,
                 "invalid type: integer `7`, expected a string for field \
                  `email`" ))
     && Live.parse_chatgpt_jwt_claims
          "h.eyJodHRwczovL2FwaS5vcGVuYWkuY29tL3Byb2ZpbGUiOnsiZW1haWwiOnRydWV9fQ.s"
        = Error
            (Live.Id_json
               ( Live.Sj_data,
                 "invalid type: boolean `true`, expected a string for \
                  field `email`" ))
     && Live.parse_chatgpt_jwt_claims
          "h.eyJodHRwczovL2FwaS5vcGVuYWkuY29tL2F1dGgiOnsiY2hhdGdwdF9wbGFuX3R5cGUiOjd9fQ.s"
        = Error
            (Live.Id_json
               ( Live.Sj_data,
                 "invalid type: integer `7`, expected a string for field \
                  `chatgpt_plan_type`" ))
     && Live.parse_chatgpt_jwt_claims
          "h.eyJodHRwczovL2FwaS5vcGVuYWkuY29tL2F1dGgiOnsiY2hhdGdwdF9hY2NvdW50X2lzX2ZlZHJhbXAiOiJ5ZXMifX0.s"
        = Error
            (Live.Id_json
               ( Live.Sj_data,
                 "invalid type: string \"yes\", expected a boolean for \
                  field `chatgpt_account_is_fedramp`" ))
     && Live.parse_jwt_expiration "h.eyJleHAiOiJhXCJiIn0.s"
        = Error
            (Live.Id_json
               (Live.Sj_data, "invalid type: string \"a\\\"b\", expected i64"))
     && Live.parse_jwt_expiration "h.eyJleHAiOjEuNX0.s"
        = Error
            (Live.Id_json
               (Live.Sj_data, "invalid type: floating point `1.5`, expected i64"))
     && Live.parse_jwt_expiration "h.eyJleHAiOnRydWV9.s"
        = Error
            (Live.Id_json
               (Live.Sj_data, "invalid type: boolean `true`, expected i64"))
     && Live.parse_jwt_expiration "h.eyJleHAiOltdfQ.s"
        = Error
            (Live.Id_json (Live.Sj_data, "invalid type: sequence, expected i64"))
     (* hook handler config (12) *)
     && (let cmd extra =
           Hooks.decode_handler_json
             (("type", Hooks.Json_string "command")
              :: ("command", Hooks.Json_string "x") :: extra)
         in
         cmd [ ("timeout", Hooks.Json_string "30") ]
         = Error
             "invalid type: string \"30\", expected u64 for key `timeout`"
         && cmd [ ("timeout", Hooks.Json_float 1.5) ]
            = Error
                "invalid type: floating point `1.5`, expected u64 for key \
                 `timeout`"
         && cmd [ ("timeout", Hooks.Json_int (-1L)) ]
            = Error
                "invalid type: integer `-1`, expected u64 for key `timeout`"
         && cmd [ ("async", Hooks.Json_string "yes") ]
            = Error
                "invalid type: string \"yes\", expected a boolean for key \
                 `async`"
         && cmd [ ("statusMessage", Hooks.Json_int 7L) ]
            = Error
                "invalid type: integer `7`, expected a string for key \
                 `statusMessage`"
         && cmd [ ("onFailure", Hooks.Json_int 7L) ]
            = Error
                "invalid type: integer `7`, expected enum \
                 HookFailurePolicy for key `onFailure`"
         && cmd [ ("additionalContextLimit", Hooks.Json_string "x") ]
            = Error
                "invalid type: string \"x\", expected u64 for key \
                 `additionalContextLimit`")
     && Hooks.decode_hooks_file_json
          [
            ( "hooks",
              Hooks.Json_object
                [
                  ( "PreToolUse",
                    Hooks.Json_array
                      [ Hooks.Json_object [ ("matcher", Hooks.Json_int 7L) ] ]
                  );
                ] );
          ]
        = Error
            "invalid type: integer `7`, expected a string for key `matcher`"
     && Hooks.decode_hooks_file_json
          [
            ( "hooks",
              Hooks.Json_object
                [
                  ( "PreToolUse",
                    Hooks.Json_array
                      [
                        Hooks.Json_object
                          [
                            ( "hooks",
                              Hooks.Json_array [ Hooks.Json_string "x" ] );
                          ];
                      ] );
                ] );
          ]
        = Error
            "invalid type: string \"x\", expected a map for hook handler"
     && Hooks.decode_hooks_file_json
          [
            ( "hooks",
              Hooks.Json_object
                [ ("PreToolUse", Hooks.Json_array [ Hooks.Json_int 7L ]) ] );
          ]
        = Error "invalid type: integer `7`, expected struct MatcherGroup"
     && Hooks.decode_hooks_file_json [ ("description", Hooks.Json_int 7L) ]
        = Error
            "invalid type: integer `7`, expected a string for key \
             `description`"
     && (match T.parse "managed_dir = 7\n" with
         | Ok v ->
             Hooks.decode_managed_hooks_requirements_toml v
             = Error
                 "invalid type: integer `7`, expected a string for key \
                  `managed_dir`"
         | Error _ -> false)
     (* loader ModelsResponse (3) *)
     && (let path = Filename.concat tmp "models-r35.json" in
         let semantic contents =
           write path contents;
           match
             T.parse (Printf.sprintf "model_catalog_json = \"%s\"\n" path)
           with
           | Ok v -> (
               match Ty.decode v with
               | Ok cfg ->
                   L.validate_config_load_semantics ~codex_home:tmp cfg
               | Error e -> Error e.Ty.message)
           | Error e -> Error e.T.message
         in
         semantic "{\"models\":\"x\"}"
         = Error
             (Printf.sprintf
                "failed to parse model_catalog_json path `%s` as JSON: \
                 invalid type: string \"x\", expected a sequence at line 1 \
                 column 14"
                path)
         && semantic "[]"
            = Error
                (Printf.sprintf
                   "failed to parse model_catalog_json path `%s` as JSON: \
                    invalid type: sequence, expected struct ModelsResponse \
                    at line 1 column 2"
                   path)
         && semantic "\"x\""
            = Error
                (Printf.sprintf
                   "failed to parse model_catalog_json path `%s` as JSON: \
                    invalid type: string \"x\", expected struct \
                    ModelsResponse at line 1 column 3"
                   path)));


  (* round 36: requirements-validator field errors spell the serde
     Unexpected value (round 35's long-tail item; rounds 33-35 did
     the config TOML/JSON sides): central bool/string/string-list/
     enum-list/table helpers, top-level fields and a batch of
     direct arms (features, browser/apps, application/storage/
     in-app-browser, lists, granular, otel string maps, reasoning
     effort) reported "invalid type for `x`, expected ..." or no
     expected type at all; string-list fields now report their
     first non-string element, as serde's Vec<String> does.
     70 exact pins. *)
  check "round36 requirements validator unexpected values"
    (let invalid src expected =
       match T.parse src with
       | Ok v -> Req.validate_requirements_toml v = Error expected
       | Error _ -> false
     in
     (* top-level bool fields (6) *)
        invalid "allow_local = 1.5\n"
          "invalid type: floating point `1.5`, expected a boolean for `allow_local`"
     && invalid "allow_remote_control = 'yes'\n"
          "invalid type: string \"yes\", expected a boolean for `allow_remote_control`"
     && invalid "check_for_update_on_startup = []\n"
          "invalid type: sequence, expected a boolean for `check_for_update_on_startup`"
     && invalid "allow_login_shell = {}\n"
          "invalid type: map, expected a boolean for `allow_login_shell`"
     && invalid "allow_appshots = 2026-12-25\n"
          "invalid type: string \"2026-12-25\", expected a boolean for `allow_appshots`"
     && invalid "unsafe_enforce_sqlite_journal_mode = -3\n"
          "invalid type: integer `-3`, expected a boolean for `unsafe_enforce_sqlite_journal_mode`"
     (* top-level string fields (6) *)
     && invalid "chatgpt_base_url = 7\n"
          "invalid type: integer `7`, expected a string for `chatgpt_base_url`"
     && invalid "model_provider = true\n"
          "invalid type: boolean `true`, expected a string for `model_provider`"
     && invalid "default_permissions = []\n"
          "invalid type: sequence, expected a string for `default_permissions`"
     && invalid "guardian_policy_config = 1.5\n"
          "invalid type: floating point `1.5`, expected a string for `guardian_policy_config`"
     && invalid "sqlite_home = {}\n"
          "invalid type: map, expected a string for `sqlite_home`"
     && invalid "log_dir = [1]\n"
          "invalid type: sequence, expected a string for `log_dir`"
     (* top-level string-list fields (4) *)
     && invalid "allowed_chatgpt_workspaces = 'ws'\n"
          "invalid type: string \"ws\", expected a list of strings for `allowed_chatgpt_workspaces`"
     && invalid "allowed_model_providers = [7]\n"
          "invalid type: integer `7`, expected a string for `allowed_model_providers`"
     && invalid "allowed_model_providers = ['a', true]\n"
          "invalid type: boolean `true`, expected a string for `allowed_model_providers`"
     && invalid "allowed_chatgpt_workspaces = {}\n"
          "invalid type: map, expected a list of strings for `allowed_chatgpt_workspaces`"
     (* enum / enum-list fields (4) *)
     && invalid "cli_auth_credentials_store = 7\n"
          "invalid type: integer `7`, expected a string for `cli_auth_credentials_store`"
     && invalid "enforce_residency = []\n"
          "invalid type: sequence, expected a string for `enforce_residency`"
     && invalid "allowed_login_methods = 7\n"
          "invalid type: integer `7`, expected a list of strings for `allowed_login_methods`"
     && invalid "allowed_login_methods = [true]\n"
          "invalid type: boolean `true`, expected a string for `allowed_login_methods`"
     (* otel table/string/bool (5) *)
     && invalid "otel = 'x'\n"
          "invalid type: string \"x\", expected a table for `otel`"
     && invalid "[otel]\nenvironment = []\n"
          "invalid type: sequence, expected a string for `otel.environment`"
     && invalid "[otel]\nheaders_helper = true\n"
          "invalid type: boolean `true`, expected a string for `otel.headers_helper`"
     && invalid "[otel]\nlog_user_prompt = 'yes'\n"
          "invalid type: string \"yes\", expected a boolean for `otel.log_user_prompt`"
     && invalid "[otel]\nspan_attributes = 7\n"
          "invalid type: integer `7`, expected a table for `otel.span_attributes`"
     (* windows (5) *)
     && invalid "windows = 7\n"
          "invalid type: integer `7`, expected a table for `windows`"
     && invalid "[windows]\nallow_mxc = 'yes'\n"
          "invalid type: string \"yes\", expected a boolean for `windows.allow_mxc`"
     && invalid "[windows]\nrequire_mxc = 1\n"
          "invalid type: integer `1`, expected a boolean for `windows.require_mxc`"
     && invalid "[windows]\nallowed_sandbox_implementations = 'elevated'\n"
          "invalid type: string \"elevated\", expected a list of strings for `windows.allowed_sandbox_implementations`"
     && invalid "[windows]\nallowed_sandbox_implementations = [7]\n"
          "invalid type: integer `7`, expected a string for `windows.allowed_sandbox_implementations`"
     (* models/marketplaces/browser/computer/apps/hooks tables (7) *)
     && invalid "models = 7\n"
          "invalid type: integer `7`, expected a table for `models`"
     && invalid "[models.new_thread]\nmodel = 7\n"
          "invalid type: integer `7`, expected a string for `models.new_thread.model`"
     && invalid "[models.new_thread]\nservice_tier = true\n"
          "invalid type: boolean `true`, expected a string for `models.new_thread.service_tier`"
     && invalid "marketplaces = 7\n"
          "invalid type: integer `7`, expected a table for `marketplaces`"
     && invalid "browser_use = 7\n"
          "invalid type: integer `7`, expected a table for `browser_use`"
     && invalid "computer_use = 'x'\n"
          "invalid type: string \"x\", expected a table for `computer_use`"
     && invalid "apps = 7\n"
          "invalid type: integer `7`, expected a table for `apps`"
     (* hooks/gateway/rules/application (8) *)
     && invalid "hooks = 7\n"
          "invalid type: integer `7`, expected a table for `hooks`"
     && invalid "[hooks]\nmanaged_dir = 7\n"
          "invalid type: integer `7`, expected a string for `hooks.managed_dir`"
     && invalid "[hooks]\nwindows_managed_dir = true\n"
          "invalid type: boolean `true`, expected a string for `hooks.windows_managed_dir`"
     && invalid "[gateway]\nname = 7\n"
          "invalid type: integer `7`, expected a string for `gateway.name`"
     && invalid "[gateway]\nrequires_openai_auth = 'yes'\n"
          "invalid type: string \"yes\", expected a boolean for `gateway.requires_openai_auth`"
     && invalid "rules = 7\n"
          "invalid type: integer `7`, expected a table for `rules`"
     && invalid "application = 7\n"
          "invalid type: integer `7`, expected a table for `application`"
     && invalid "[application.network]\ndomains = 7\n"
          "invalid type: integer `7`, expected a table for `application.network.domains`"
     (* remote sandbox enum list (2) *)
     && invalid "remote_sandbox_config = [{hostname_patterns = [], allowed_sandbox_modes = 'read-only'}]\n"
          "invalid type: string \"read-only\", expected a list of strings for `allowed_sandbox_modes`"
     && invalid "remote_sandbox_config = [{hostname_patterns = [], allowed_sandbox_modes = [7]}]\n"
          "invalid type: integer `7`, expected a string for `allowed_sandbox_modes`"
     (* allowed approval policies (2) *)
     && invalid "allowed_approval_policies = [7]\n"
          "invalid type: integer `7`, expected a string for `allowed_approval_policies`"
     && invalid "allowed_approval_policies = [{granular = 7}]\n"
          "invalid type: integer `7`, expected a table for `allowed_approval_policies.granular`"
     (* direct arms: features/browser/apps/origin (6) *)
     && invalid "[features]\nx = 'yes'\n"
          "invalid type: string \"yes\", expected a boolean for `features.x`"
     && invalid "[features]\ny = 1.5\n"
          "invalid type: floating point `1.5`, expected a boolean for `features.y`"
     && invalid "[browser_use]\nallow_webmcp = 1\n"
          "invalid type: integer `1`, expected a boolean for `browser_use.allow_webmcp`"
     && invalid "[browser_use]\nallow_history_access = 'yes'\n"
          "invalid type: string \"yes\", expected a boolean for `browser_use.allow_history_access`"
     && invalid "[apps.docs]\nenabled = 'yes'\n"
          "invalid type: string \"yes\", expected a boolean for `apps.docs.enabled`"
     && invalid "[browser_use.default_origin_policy]\npersistent_approval = 1\n"
          "invalid type: integer `1`, expected a boolean for `browser_use.default_origin_policy.persistent_approval`"
     (* direct arms: application/storage/in-app (5) *)
     && invalid "[application.network]\nenabled = 'yes'\n"
          "invalid type: string \"yes\", expected a boolean for `application.network.enabled`"
     && invalid "[application.storage]\ndefault_project_parent = 1\n"
          "invalid type: integer `1`, expected a string for `application.storage.default_project_parent`"
     && invalid "[application.storage]\nprojectless_workspace_root = true\n"
          "invalid type: boolean `true`, expected a string for `application.storage.projectless_workspace_root`"
     && invalid "[in_app_browser]\nallow_external_browser_settings_import = 1\n"
          "invalid type: integer `1`, expected a boolean for `in_app_browser.allow_external_browser_settings_import`"
     && invalid "[application.network.domains]\n'example.com' = 7\n"
          "invalid type: integer `7`, expected a string for `application.network.domains.example.com`"
     (* direct arms: lists/granular/string-map/effort (7) *)
     && invalid "workspace_announcements = 7\n"
          "invalid type: integer `7`, expected a list for `workspace_announcements`"
     && invalid "remote_sandbox_config = 'x'\n"
          "invalid type: string \"x\", expected a list for `remote_sandbox_config`"
     && invalid "remote_sandbox_config = [{hostname_patterns = [7], allowed_sandbox_modes = []}]\n"
          "invalid type: integer `7`, expected a string for `hostname_patterns`"
     && invalid "remote_sandbox_config = [{hostname_patterns = 7, allowed_sandbox_modes = []}]\n"
          "invalid type: integer `7`, expected a list of strings for `hostname_patterns`"
     && invalid "allowed_approval_policies = [{granular = {sandbox_approval = 'yes', rules = true, mcp_elicitations = true}}]\n"
          "invalid type: string \"yes\", expected a boolean for `granular.sandbox_approval`"
     && invalid "[otel.span_attributes]\nk = true\n"
          "invalid type: boolean `true`, expected a string for `otel.span_attributes.k`"
     && invalid "[models.new_thread]\nmodel_reasoning_effort = 7\n"
          "invalid type: integer `7`, expected a string for `models.new_thread.model_reasoning_effort`"
     (* features table / otel tracestate map (3) *)
     && invalid "features = 'x'\n"
          "invalid type: string \"x\", expected a table for `features`"
     && invalid "[otel]\ntracestate = 7\n"
          "invalid type: integer `7`, expected a table for `otel.tracestate`"
     && invalid "[otel.tracestate.managed]\ntenant = true\n"
          "invalid type: boolean `true`, expected a string for `otel.tracestate.managed.tenant`");


  (* round 37: the remaining direct arms spell the serde Unexpected
     value (round 36's long-tail item): the last 36 requirements-
     validator arms (network-proxy/permissions/hooks/rules/mcp-adjacent/
     marketplace/otel-exporter shapes) plus guardian-policy,
     loader-state tui, loader-blocked memories and typed-surface
     rules arms reported "invalid type for `x`, expected ..." or no
     expected type at all.  Integer values outside a nonnegative /
     nonzero / u16-width range are invalid-value, as serde reports
     them for the unsigned types; string-list map values report
     their first non-string element.  70 exact pins. *)
  check "round37 remaining direct-arm unexpected values"
    (let module LS = Codex_config.Codex_config_layer_source in
     let module Guardian =
       Codex_config.Codex_config_guardian_policy_refresh
     in
     let module LoaderState =
       Codex_config.Codex_config_loader_state_surface
     in
     let module Blocked =
       Codex_config.Codex_config_loader_blocked_surfaces
     in
     let module Typed =
       Codex_config.Codex_config_requirements_typed_surface
     in
     let invalid src expected =
       match T.parse src with
       | Ok v -> Req.validate_requirements_toml v = Error expected
       | Error _ -> false
     in
     let tui_invalid src expected =
       match T.parse src with
       | Ok v -> LoaderState.decode_tui_config v = Error expected
       | Error _ -> false
     in
     let guardian_invalid src expected =
       match T.parse src with
       | Ok v ->
           Guardian.guardian_config
             (Guardian.make_stack
                ~layers:
                  [
                    LS.make_layer
                      (LS.Enterprise_managed { id = "w"; name = "W" })
                      v;
                  ]
                ~requirements:(T.Table []))
           = Error expected
       | Error _ -> false
     in
     (* browser/computer/apps/marketplaces/approval (9) *)
        invalid "[browser_use.extension]\nrequest_headers = 7\n"
          "invalid type: integer `7`, expected a list for `browser_use.extension.request_headers`"
     && invalid "[computer_use.windows]\nexes = 7\n"
          "invalid type: integer `7`, expected a list for `computer_use.windows.exes`"
     && invalid "[apps.docs.tools.search]\napproval_mode = true\n"
          "invalid type: boolean `true`, expected a string for `apps.docs.tools.search.approval_mode`"
     && invalid
          "[apps.a.tools.t]\nanalytics_result_source = {format = true, type = 'x'}\n"
          "invalid type: boolean `true`, expected a string for `analytics_result_source.format`"
     && invalid "[marketplaces]\nallowed_sources = 'x'\n"
          "invalid type: string \"x\", expected a table for `marketplaces.allowed_sources`"
     && invalid "allowed_permission_profiles = {a = 'yes'}\n"
          "invalid type: string \"yes\", expected a boolean for `allowed_permission_profiles.a`"
     && invalid "allowed_approval_policies = 'never'\n"
          "invalid type: string \"never\", expected a list for `allowed_approval_policies`"
     && invalid "allowed_approval_policies = [7]\n"
          "invalid type: integer `7`, expected a string for `allowed_approval_policies`"
     && (match T.parse "allowed_approval_policies = [true]\n" with
         | Ok v ->
             Req.decode_requirements ~source:Req.Unknown v
             = Error
                 "invalid type: boolean `true`, expected a string for `allowed_approval_policies`"
         | Error _ -> false)
     (* otel exporter / numeric (7) *)
     && invalid "[otel]\ntrace_exporter = true\n"
          "invalid type: boolean `true`, expected an OTEL exporter for `otel.trace_exporter`"
     && invalid "[otel]\nexporter = []\n"
          "invalid type: sequence, expected an OTEL exporter for `otel.exporter`"
     && invalid
          "[otel.exporter.otlp-http]\nendpoint = true\nprotocol = 'json'\n"
          "invalid type: boolean `true`, expected a string for `otel.exporter.otlp-http.endpoint`"
     && invalid
          "[otel.exporter.otlp-http]\nendpoint = 'https://x'\nprotocol = 'json'\nheaders = {auth = true}\n"
          "invalid type: boolean `true`, expected a string for `otel.exporter.otlp-http.headers.auth`"
     && invalid "[otel]\nheaders_helper_refresh_interval_ms = true\n"
          "invalid type: boolean `true`, expected a nonzero u64 for `otel.headers_helper_refresh_interval_ms`"
     && invalid "[otel.tool_result]\nmax_bytes = 'x'\n"
          "invalid type: string \"x\", expected a nonnegative integer for `otel.tool_result.max_bytes`"
     && invalid "[otel.tool_result]\nmax_bytes = -2\n"
          "invalid value: integer `-2`, expected a nonnegative integer for `otel.tool_result.max_bytes`"
     (* hooks / rules (7) *)
     && invalid "[hooks]\nPreToolUse = 7\n"
          "invalid type: integer `7`, expected a list for `hooks.PreToolUse`"
     && invalid "[[hooks.PreToolUse]]\nhooks = 'x'\n"
          "invalid type: string \"x\", expected a list for `hooks.PreToolUse.hooks`"
     && invalid
          "[[hooks.PreToolUse]]\n[[hooks.PreToolUse.hooks]]\ntype = 'command'\ncommand = 'x'\ntimeout = 'x'\n"
          "invalid type: string \"x\", expected a nonnegative integer for `hooks.PreToolUse.hooks.timeout`"
     && invalid
          "[[hooks.PreToolUse]]\n[[hooks.PreToolUse.hooks]]\ntype = 'command'\ncommand = 'x'\ntimeout = -2\n"
          "invalid value: integer `-2`, expected a nonnegative integer for `hooks.PreToolUse.hooks.timeout`"
     && invalid
          "[[hooks.PreToolUse]]\n[[hooks.PreToolUse.hooks]]\ntype = 'command'\ncommand = 'x'\nadditionalContextLimit = -1\n"
          "invalid value: integer `-1`, expected a nonnegative integer for `hooks.PreToolUse.hooks.additionalContextLimit`"
     && invalid "[rules]\nprefix_rules = 'x'\n"
          "invalid type: string \"x\", expected a list for `rules.prefix_rules`"
     && invalid "[rules]\nprefix_rules = [{pattern = 7}]\n"
          "invalid type: integer `7`, expected a list for `rules.prefix_rules.pattern`"
     (* network proxy (5) *)
     && invalid "[network_proxy]\nhttp_port = true\n"
          "invalid type: boolean `true`, expected u16 for `network_proxy.http_port`"
     && invalid "[network_proxy]\nsocks_port = 1.5\n"
          "invalid type: floating point `1.5`, expected u16 for `network_proxy.socks_port`"
     && invalid "[network_proxy]\nheader_injections = 'x'\n"
          "invalid type: string \"x\", expected a list for `network_proxy.header_injections`"
     && invalid
          "[network_proxy]\nheader_injections = [{host = 'a.test', methods = [], path_prefixes = [], headers = {x = true}}]\n"
          "invalid type: boolean `true`, expected a string for `network_proxy.header_injections.headers.x`"
     && invalid "[experimental_network]\nhttp_port = 'x'\n"
          "invalid type: string \"x\", expected u16 for `experimental_network.http_port`"
     (* permissions / mitm / credentials (20) *)
     && invalid "[permissions.build.workspace_roots]\n'/w' = 1\n"
          "invalid type: integer `1`, expected a boolean for `permissions.build.workspace_roots./w`"
     && invalid "[permissions.build.filesystem]\nglob_scan_max_depth = 'x'\n"
          "invalid type: string \"x\", expected a nonnegative integer for `permissions.build.filesystem.glob_scan_max_depth`"
     && invalid "[permissions.build.filesystem]\nglob_scan_max_depth = -2\n"
          "invalid value: integer `-2`, expected a nonnegative integer for `permissions.build.filesystem.glob_scan_max_depth`"
     && invalid "[permissions.credentials]\nfiles = 7\n"
          "invalid type: integer `7`, expected a list for `permissions.credentials.files`"
     && invalid "[permissions.build.credentials]\nfiles = 'x'\n"
          "invalid type: string \"x\", expected a list for `permissions.build.credentials.files`"
     && invalid "[permissions.build.network.mitm]\nversion = 'x'\n"
          "invalid type: string \"x\", expected u8 for `permissions.build.network.mitm.version`"
     && invalid
          "[permissions.build.network.mitm.hooks.h]\nhost = 'a.test'\nmethods = ['GET']\npath_prefixes = ['/']\naction = ['a']\nports = 'x'\n"
          "invalid type: string \"x\", expected a list for `permissions.build.network.mitm.hooks.h.ports`"
     && invalid
          "[permissions.build.network.mitm.hooks.h]\nhost = 'a.test'\nmethods = ['GET']\npath_prefixes = ['/']\naction = ['a']\nports = ['x']\n"
          "invalid type: string \"x\", expected u16 for `permissions.build.network.mitm.hooks.h.ports`"
     && invalid
          "[permissions.build.network.mitm.hooks.h]\nhost = 'a.test'\nmethods = ['GET']\npath_prefixes = ['/']\naction = ['a']\nports = [true]\n"
          "invalid type: boolean `true`, expected u16 for `permissions.build.network.mitm.hooks.h.ports`"
     && invalid
          "[permissions.build.network.mitm.hooks.h]\nhost = 'a.test'\nmethods = ['GET']\npath_prefixes = ['/']\naction = ['a']\nquery = {q = [7]}\n"
          "invalid type: integer `7`, expected a string for `permissions.build.network.mitm.hooks.h.query.q`"
     && invalid
          "[permissions.build.network.mitm.hooks.h]\nhost = 'a.test'\nmethods = ['GET']\npath_prefixes = ['/']\naction = ['a']\nheaders = {h = [true]}\n"
          "invalid type: boolean `true`, expected a string for `permissions.build.network.mitm.hooks.h.headers.h`"
     && invalid
          "[permissions.build.network.mitm.hooks.h]\nhost = 'a.test'\nmethods = ['GET']\npath_prefixes = ['/']\naction = ['a']\nquery = {q = 7}\n"
          "invalid type: integer `7`, expected a list of strings for `permissions.build.network.mitm.hooks.h.query.q`"
     && invalid
          "[permissions.build.network.mitm.actions.a]\ninject_request_headers = 'x'\n"
          "invalid type: string \"x\", expected a list for `permissions.build.network.mitm.actions.a.inject_request_headers`"
     && invalid
          "[permissions.build.network.mitm.actions.a.body_secret_substitution]\nreplacements = 7\n"
          "invalid type: integer `7`, expected a list for `permissions.build.network.mitm.actions.a.body_secret_substitution.replacements`"
     && invalid
          "[permissions.build.network.mitm.actions.a.body_secret_substitution]\nreplacements = [{placeholder = 'p', secret = {env_var = true}}]\n"
          "invalid type: boolean `true`, expected a string for `permissions.build.network.mitm.actions.a.body_secret_substitution.replacements.secret.env_var`"
     && invalid
          "[permissions.build.network.mitm.actions.a.body_secret_substitution]\nreplacements = [{placeholder = 'p', secret = 'x'}]\n"
          "invalid type: string \"x\", expected a table with exactly one of `env_var`, `file` for `permissions.build.network.mitm.actions.a.body_secret_substitution.replacements.secret`"
     && invalid
          "[permissions.build.network.mitm.actions.a.body_secret_substitution]\nreplacements = [{placeholder = 'p', secret = {env_var = 'A', file = '/x'}}]\n"
          "invalid type: map, expected exactly one of `env_var`, `file` for `permissions.build.network.mitm.actions.a.body_secret_substitution.replacements.secret`"
     && invalid
          "[permissions.build.network.mitm.actions.a.aws_sigv4]\naccess_key_id = 7\n"
          "invalid type: integer `7`, expected a table with exactly one of `env_var`, `file` for `permissions.build.network.mitm.actions.a.aws_sigv4.access_key_id`"
     && invalid
          "[permissions.build.network.mitm.actions.a.aws_sigv4]\nport = 'x'\n"
          "invalid type: string \"x\", expected u16 for `permissions.build.network.mitm.actions.a.aws_sigv4.port`"
     && invalid
          "[permissions.build.network.mitm.actions.a.aws_sigv4]\nmax_body_bytes = 'x'\n"
          "invalid type: string \"x\", expected a nonnegative integer for `permissions.build.network.mitm.actions.a.aws_sigv4.max_body_bytes`"
     (* model provider maps / numeric (6) *)
     && invalid "[model_providers.p]\nquery_params = {b = true}\n"
          "invalid type: boolean `true`, expected a string for `model_providers.p.query_params.b`"
     && invalid "[model_providers.p]\nenv_http_headers = {c = 1.5}\n"
          "invalid type: floating point `1.5`, expected a string for `model_providers.p.env_http_headers.c`"
     && invalid "[model_providers.p.auth]\ntimeout_ms = 'x'\n"
          "invalid type: string \"x\", expected a nonzero integer for `model_providers.p.auth.timeout_ms`"
     && invalid "[model_providers.p.auth]\ntimeout_ms = -1\n"
          "invalid value: integer `-1`, expected a nonzero integer for `model_providers.p.auth.timeout_ms`"
     && invalid "[model_providers.p.auth]\nrefresh_interval_ms = 'x'\n"
          "invalid type: string \"x\", expected a nonnegative integer for `model_providers.p.auth.refresh_interval_ms`"
     && invalid "[model_providers.p]\nrequest_max_retries = 'x'\n"
          "invalid type: string \"x\", expected a nonnegative integer for `model_providers.p.request_max_retries`"
     (* loader-state tui (10) *)
     && tui_invalid "[tui]\npet_anchor = true\n"
          "invalid type: boolean `true`, expected a string for `pet_anchor`"
     && tui_invalid "[tui]\nnotification_condition = []\n"
          "invalid type: sequence, expected a string for `notification_condition`"
     && tui_invalid "[tui]\nnotification_method = 7\n"
          "invalid type: integer `7`, expected a string for `notification_method`"
     && tui_invalid "[tui]\nalternate_screen = true\n"
          "invalid type: boolean `true`, expected a string for `alternate_screen`"
     && tui_invalid "[tui]\nsession_picker_view = 7\n"
          "invalid type: integer `7`, expected a string for `session_picker_view`"
     && tui_invalid "[tui]\nresume_cwd = 1.5\n"
          "invalid type: floating point `1.5`, expected a string for `resume_cwd`"
     && tui_invalid "[tui]\nanimations = 1\n"
          "invalid type: integer `1`, expected a boolean for `animations`"
     && tui_invalid "[tui]\ntheme = true\n"
          "invalid type: boolean `true`, expected a string for `theme`"
     && tui_invalid "[tui]\npet = 7\n"
          "invalid type: integer `7`, expected a string for `pet`"
     && tui_invalid "[tui]\nmax_conversation_width = true\n"
          "invalid type: boolean `true`, expected an unsigned 16-bit integer for `max_conversation_width`"
     (* guardian / typed / blocked (6) *)
     && guardian_invalid "[auto_review]\npolicy = 7\n"
          "invalid type: integer `7`, expected a string for `auto_review.policy`"
     && guardian_invalid "auto_review = 'x'\n"
          "invalid type: string \"x\", expected a table for `auto_review`"
     && (match
           T.parse
             "[rules]\nprefix_rules = [{pattern = [{token = 'rm'}], decision = 7}]\n"
         with
         | Ok v ->
             Typed.decode_exec_policy_toml v
             = Error
                 "invalid type: integer `7`, expected a string for `decision`"
         | Error _ -> false)
     && (match T.parse "[rules]\nprefix_rules = 'x'\n" with
         | Ok v ->
             Typed.decode_exec_policy ~source:Req.Unknown v
             = Error
                 "invalid rules in requirements (set by <unspecified>): invalid type: string \"x\", expected a list for `rules.prefix_rules`"
         | Error _ -> false)
     && (match T.parse "memories = 7\n" with
         | Ok v ->
             Blocked.memories_table_of_effective v
             = Error
                 "invalid type: integer `7`, expected struct MemoriesToml for `memories`"
         | Error _ -> false)
     && (match T.parse "memories = 'x'\n" with
         | Ok v ->
             Blocked.memories_table_of_effective v
             = Error
                 "invalid type: string \"x\", expected struct MemoriesToml for `memories`"
         | Error _ -> false));


  (* round 38: Rust Debug string/bytes exactness (round 37's
     grapheme-extend long-tail item).  rust_debug_string now escapes
     grapheme-extend codepoints as \u{..} (char::escape_debug_ext),
     the two byte-wise copies delegate to it, and every production
     %S (OCaml octal escaping) became the Rust spelling -- except
     HeaderValue, whose http-crate quoting stays a crate golden.
     Two byte-typed renderers were outright deviations:
     HeadTailBuffer head/tail are Vec<u8>/VecDeque<u8> (byte lists)
     and EncodedJsonBody bytes are bytes::Bytes (b"..." with
     ascii::escape_default).  75 exact pins. *)
  check "round38 rust debug string and bytes exactness"
    (let module Callback = Codex_config.Codex_config_callback_boundaries in
     let module Capped = Codex_config.Codex_config_capped_output_buffer in
     let module Gauges = Codex_config.Codex_config_diagnostics_gauges in
     let module HttpSurface = Codex_config.Codex_config_http_client_surface in
     let module JsonConv = Codex_config.Codex_config_json_value_conversion in
     let module Plugin = Codex_config.Codex_config_plugin_archive_download in
     let module Guardian =
       Codex_config.Codex_config_guardian_policy_refresh
     in
     let module LoaderState =
       Codex_config.Codex_config_loader_state_surface
     in
     let module Blocked =
       Codex_config.Codex_config_loader_blocked_surfaces
     in
     let module Typed =
       Codex_config.Codex_config_requirements_typed_surface
     in
     let module LS = Codex_config.Codex_config_layer_source in
     let d = T.rust_debug_string in
     let b = T.rust_debug_bytes in
     (* escape_debug_ext codepoint classes (33) *)
     d "plain" = "\"plain\""
     && d "a\"b\\c" = "\"a\\\"b\\\\c\""
     && d "it's" = "\"it's\""
     && d "a\nb\rc\td" = "\"a\\nb\\rc\\td\""
     && d "\x00" = "\"\\0\""
     && d "\x01\x0b\x0c\x1f" = "\"\\u{1}\\u{b}\\u{c}\\u{1f}\""
     && d "\x7f\xc2\x80\xc2\x9f" = "\"\\u{7f}\\u{80}\\u{9f}\""
     && d "a\xc2\xa0b" = "\"a\xc2\xa0b\""
     && d "a\xc2\xadb" = "\"a\xc2\xadb\""
     && d "e\xcc\x81" = "\"e\\u{301}\""
     && d "\xcc\x81" = "\"\\u{301}\""
     && d "a\xe2\x80\x8cb" = "\"a\\u{200c}b\""
     && d "a\xe2\x80\x8db" = "\"a\xe2\x80\x8db\""
     && d "\xe2\x9d\xa4\xef\xb8\x8f" = "\"\xe2\x9d\xa4\\u{fe0f}\""
     && d "a\xf3\xa0\x81\x81" = "\"a\\u{e0041}\""
     && d "1\xe2\x83\xa3" = "\"1\\u{20e3}\""
     && d "\xe0\xa4\xb9\xe0\xa4\xbe" = "\"\xe0\xa4\xb9\xe0\xa4\xbe\""
     && d "\xe0\xa4\x95\xe0\xa5\x8d" = "\"\xe0\xa4\x95\\u{94d}\""
     && d "\xd7\xa9\xd6\xb0" = "\"\xd7\xa9\\u{5b0}\""
     && d "\xd8\xa8\xd9\x8b" = "\"\xd8\xa8\\u{64b}\""
     && d "\xe0\xb8\x81\xe0\xb8\xb1" = "\"\xe0\xb8\x81\\u{e31}\""
     && d "\xf0\x9f\x98\x80" = "\"\xf0\x9f\x98\x80\""
     && d "\xe4\xb8\xad\xe6\x96\x87" = "\"\xe4\xb8\xad\xe6\x96\x87\""
     && d "\xee\x80\x80" = "\"\xee\x80\x80\""
     && d "\xcd\xb8" = "\"\xcd\xb8\""
     && d "a\xe2\x80\xa8b" = "\"a\xe2\x80\xa8b\""
     && d "\xef\xbb\xbfx" = "\"\xef\xbb\xbfx\""
     && d "a\xf0\x9d\x85\xa5" = "\"a\\u{1d165}\""
     && d "a\xf3\xa0\x84\x80" = "\"a\\u{e0100}\""
     && d "\xe3\x81\x8b\xe3\x82\x99" = "\"\xe3\x81\x8b\\u{3099}\""
     && d "\xef\xbe\x8a\xef\xbe\x9e" = "\"\xef\xbe\x8a\\u{ff9e}\""
     && d "a\xe1\xa0\x8b" = "\"a\\u{180b}\""
     && d "a\xe3\x80\xaa" = "\"a\\u{302a}\""
     (* Bytes Debug: b"..." escape_default (7) *)
     && b "" = "b\"\""
     && b "{\"a\":1}" = "b\"{\\\"a\\\":1}\""
     && b "a'b\"c\\d" = "b\"a\\'b\\\"c\\\\d\""
     && b "a\tb\nc\rd" = "b\"a\\tb\\nc\\rd\""
     && b "\x00\x1f\x7f" = "b\"\\x00\\x1f\\x7f\""
     && b "\xc3\xa9" = "b\"\\xc3\\xa9\""
     && b " ~\x80\xff" = "b\" ~\\x80\\xff\""
     (* Unexpected / decoder errors carry the spelling (8) *)
     && T.unexpected (T.String "e\xcc\x81") = "string \"e\\u{301}\""
     && T.unexpected (T.String "a\"\xc2\x80")
        = "string \"a\\\"\\u{80}\""
     && (match T.parse "[network_proxy]\nhttp_port = 'e\xcc\x81'\n" with
         | Ok v ->
             Req.validate_requirements_toml v
             = Error
                 "invalid type: string \"e\\u{301}\", expected u16 for \
                  `network_proxy.http_port`"
         | Error _ -> false)
     && (match
           T.parse "[browser_use.extension]\nrequest_headers = 'e\xcc\x81'\n"
         with
         | Ok v ->
             Req.validate_requirements_toml v
             = Error
                 "invalid type: string \"e\\u{301}\", expected a list for \
                  `browser_use.extension.request_headers`"
         | Error _ -> false)
     && (match T.parse "[hooks]\nPreToolUse = 'e\xcc\x81'\n" with
         | Ok v ->
             Req.validate_requirements_toml v
             = Error
                 "invalid type: string \"e\\u{301}\", expected a list for \
                  `hooks.PreToolUse`"
         | Error _ -> false)
     && (match T.parse "[tui]\nanimations = 'e\xcc\x81'\n" with
         | Ok v ->
             LoaderState.decode_tui_config v
             = Error
                 "invalid type: string \"e\\u{301}\", expected a boolean \
                  for `animations`"
         | Error _ -> false)
     && (match T.parse "auto_review = 'e\xcc\x81'\n" with
         | Ok v ->
             Guardian.guardian_config
               (Guardian.make_stack
                  ~layers:
                    [
                      LS.make_layer
                        (LS.Enterprise_managed { id = "w"; name = "W" })
                        v;
                    ]
                  ~requirements:(T.Table []))
             = Error
                 "invalid type: string \"e\\u{301}\", expected a table for \
                  `auto_review`"
         | Error _ -> false)
     && (match T.parse "memories = 'e\xcc\x81'\n" with
         | Ok v ->
             Blocked.memories_table_of_effective v
             = Error
                 "invalid type: string \"e\\u{301}\", expected struct \
                  MemoriesToml for `memories`"
         | Error _ -> false)
     (* Debug renderers (27) *)
     && Callback.transport_error_message
          (Callback.Transport_http
             { status = 500; url = None; headers = None;
               body = Some "e\xcc\x81\xc2\x80"; retry_after_secs = None })
        = "http 500: Some(\"e\\u{301}\\u{80}\")"
     && Callback.transport_error_message
          (Callback.Transport_http
             { status = 404; url = None; headers = None; body = None;
               retry_after_secs = None })
        = "http 404: None"
     && Capped.capped_buffer_debug
          { Capped.buffer_max_bytes = 10; buffer_head = "hi";
            buffer_tail = "\xe4\xb8\xad"; buffer_omitted_bytes = 3 }
        = "HeadTailBuffer { head: [104, 105], tail: [228, 184, 173], \
           omitted_bytes: 3 }"
     && Capped.capped_buffer_debug (Capped.capped_buffer_new 10)
        = "HeadTailBuffer { head: [], tail: [], omitted_bytes: 0 }"
     && Capped.capped_buffer_debug
          { Capped.buffer_max_bytes = 4; buffer_head = "\x00\xff";
            buffer_tail = "\n"; buffer_omitted_bytes = 0 }
        = "HeadTailBuffer { head: [0, 255], tail: [10], omitted_bytes: 0 }"
     && CB.backend_client_debug
          (CB.backend_client_with_chatgpt_account_id
             (CB.backend_client_new "https://x.test") "acct\xcc\x81")
        = "Client { base_url: \"https://x.test\", auth: \"<provider>\", \
           user_agent: None, chatgpt_account_id: Some(\"acct\\u{301}\"), \
           chatgpt_account_is_fedramp: false, path_style: \
           CodexApi, .. }"
     && CB.backend_client_debug
          (CB.backend_client_new "https://e\xcc\x81.test")
        = "Client { base_url: \"https://e\\u{301}.test\", auth: \
           \"<provider>\", user_agent: None, chatgpt_account_id: None, \
           chatgpt_account_is_fedramp: false, path_style: \
           CodexApi, .. }"
     && Gauges.header_map_debug20
          [ ("X-Test", { HttpSurface.hv_bytes = "v"; hv_sensitive = false });
            ("x-secret", { HttpSurface.hv_bytes = "s"; hv_sensitive = true })
          ]
        = "{\"x-test\": \"v\", \"x-secret\": Sensitive}"
     && HttpSurface.request_id_summary_debug
          (HttpSurface.hm_append HttpSurface.hm_empty "x-request-id"
             { HttpSurface.hv_bytes = "a\"b\\c"; hv_sensitive = false })
        = "{\"x-request-id\": \"a\\\"b\\\\c\"}"
     && Body.encoded_json_debug (Body.encoded_json_encode "{\"a\":1}")
        = "EncodedJsonBody { bytes: b\"{\\\"a\\\":1}\", trace_bytes: \
           None, prepared: false }"
     && Body.encoded_json_debug
          { Body.ej_bytes = "wire"; ej_trace_bytes = Some "orig";
            ej_prepared = true; ej_private = false;
            ej_omit_from_logs = false }
        = "EncodedJsonBody { bytes: b\"wire\", trace_bytes: \
           Some(b\"orig\"), prepared: true }"
     && Body.encoded_json_debug
          (Body.encoded_json_encode "\xc3\xa9\x00")
        = "EncodedJsonBody { bytes: b\"\\xc3\\xa9\\x00\", trace_bytes: \
           None, prepared: false }"
     && Body.encoded_json_debug
          (Body.encoded_json_with_private_json
             (Body.encoded_json_encode "orig") "wire!")
        = "EncodedJsonBody { byte_len: 5, .. }"
     && JsonConv.cached_str_debug (JsonConv.Cached "e\xcc\x81")
        = "\"e\\u{301}\""
     && JsonConv.cached_str_debug (JsonConv.Cached "\xe4\xb8\xad")
        = "\"\xe4\xb8\xad\""
     && (match
           Mcp.decode_mcp_server "s"
             (parse_exn "command = 'e\xcc\x81'\nargs = ['a\xcc\x81']\n")
         with
         | Ok server ->
             Mcp.mcp_server_debug server
             = "McpServerConfig { transport: Stdio { command: \
                \"e\\u{301}\", args: [\"a\\u{301}\"] }, enabled: true, \
                required: false, supports_parallel_tool_calls: false, \
                oauth: None, upstream_url: None }"
         | Error _ -> false)
     && (match
           Mcp.decode_mcp_server "s"
             (parse_exn
                "url = 'https://e.test'\n[oauth]\nclient_id = \
                 'id\xcc\x81'\n")
         with
         | Ok server ->
             Mcp.mcp_server_debug server
             = "McpServerConfig { transport: StreamableHttp { url: \
                \"https://e.test\" }, enabled: true, required: false, \
                supports_parallel_tool_calls: false, oauth: \
                Some(McpServerOAuthConfig { client_id: \
                Some(\"id\\u{301}\"), client_secret: None }), \
                upstream_url: None }"
         | Error _ -> false)
     && Prov.credential_export_debug
          { Prov.command = "e\xcc\x81"; args = [ "x" ]; timeout_ms = 30_000L }
        = "CredentialExportConfig { command: \"e\\u{301}\", args: \
           [<redacted>], timeout_ms: 30000 }"
     && (match Prov.decode_provider (parse_exn "name = 'e\xcc\x81'\n") with
         | Ok p ->
             String.length (Prov.provider_debug p) > 0
             && String.sub (Prov.provider_debug p) 0 37
                = "ModelProviderInfo { name: \"e\\u{301}\","
         | Error _ -> false)
     && Plugin.archive_download_debug
          { Plugin.empty_archive_download with
            Plugin.release_id = Some "rel\xcc\x81" }
        = "RemotePluginArchiveDownload { release_id: \
           Some(PluginReleaseId(\"rel\\u{301}\")), signing: Absent, .. }"
     && Plugin.validated_bundle_debug
          { Plugin.bundle_plugin_id =
              { Plugin.plugin_name = "p\xcc\x81";
                marketplace_name = "m\xe4\xb8\xad" };
            bundle_plugin_version = "1\xcc\x81"; bundle_scope = Plugin.Scope_user;
            bundle_remote_plugin_id = "r\xcc\x81"; bundle_app_manifest = None;
            bundle_download_url = "https://e.test";
            bundle_archive_download = Plugin.empty_archive_download }
        = "ValidatedRemotePluginBundle { plugin_id: PluginId { \
           plugin_name: \"p\\u{301}\", marketplace_name: \
           \"m\xe4\xb8\xad\" }, plugin_version: \"1\\u{301}\", \
           remote_plugin_id: \"r\\u{301}\", .. }"
     && Req.network_header_injection_debug
          { Req.host = "h\xcc\x81.test"; methods = [ "GET" ];
            path_prefixes = [ "/e\xcc\x81" ];
            headers = [ ("x-a\xcc\x81", "v") ] }
        = "NetworkHeaderInjectionToml { host: \"h\\u{301}.test\", \
           methods: [\"GET\"], path_prefixes: [\"/e\\u{301}\"], \
           header_names: [\"x-a\\u{301}\"] }"
     && Typed.managed_hooks_debug
          { Typed.managed_dir = Some "/e\xcc\x81"; windows_managed_dir = None;
            hook_events = T.Table [] }
        = "ManagedHooksRequirementsToml { managed_dir: Some(\"/e\\u{301}\"), windows_managed_dir: None, hooks: HookEventsToml { pre_model_request: [], post_model_request: [], pre_tool_use: [], permission_request: [], post_tool_use: [], pre_compact: [], post_compact: [], session_start: [], session_end: [], user_prompt_submit: [], subagent_start: [], subagent_stop: [], stop: [], interrupt: [] } }"
     && Typed.request_header_debug
          (T.Table [ ("name", T.String "x-e\xcc\x81"); ("value", T.String "v") ])
        = "RequestHeaderToml { name: \"x-e\\u{301}\", value: \
           \"[REDACTED]\" }"
     && LT.legacy_app_path_string_error_to_string
          (LT.Unsupported_config_path
             { path = "e\xcc\x81\xc2\x80"; convention = LT.Posix })
        = "unsupported configuration path \"e\\u{301}\\u{80}\" using \
           POSIX path syntax"
     && Req.unsupported_config_path "e\xcc\x81"
        = "unsupported configuration path \"e\\u{301}\" using POSIX \
           path syntax"
     && (match
           Thread.decode_model_provider_auth
             (Thread.proto_uint64_field 3 1000L
              ^ Thread.proto_string_field 5 "rel\xcc\x81")
         with
         | Error e ->
             e.Thread.message
             = "remote thread config returned invalid auth cwd \
                \"rel\\u{301}\": path is not absolute"
         | Ok _ -> false));


  (* round 39: derived Debug for the hook surface + http-crate
     HeaderValue Debug (round 38's two long-tail items).  Managed
     hooks rendered the hooks field as TOML text; upstream it is
     Box<HookEventsToml> deriving Debug, so the full struct
     spelling (14 fields, MatcherGroup, handler variants,
     serde_json Value/Map/Number for mcp_tool input) is now
    本体化.  HeaderValue quoting is the http crate's own: only
     the quote is escaped, backslash/tab verbatim, obs-text as
     unpadded \xNN -- the last production %S is gone.
     39 exact pins. *)
  check "round39 hook derived debug and header value debug"
    (let module Gauges = Codex_config.Codex_config_diagnostics_gauges in
     let module HttpSurface = Codex_config.Codex_config_http_client_surface in
     let module Typed =
       Codex_config.Codex_config_requirements_typed_surface
     in
     let handler_of text =
       match Hooks.decode_handler_toml (parse_exn text) with
       | Ok h -> h
       | Error _ -> Hooks.Prompt
     in
     let cmd_min_h =
       handler_of "type = 'command'\ncommand = 'true'\n"
     in
     let cmd_full_h =
       handler_of
         "type = 'command'\ncommand = 'echo hi'\ncommandWindows = \
          'echo win'\ntimeout = 5\nasync = true\nstatusMessage = \
          'working'\nonFailure = 'block'\nincludeWorkspaceRoots = \
          true\nadditionalContextLimit = 0\n"
     in
     let mcp_h =
       handler_of
         "type = 'mcp_tool'\nserver = 'srv'\ntool = 'lookup'\n\
          timeout = 30\nonFailure = 'continue'\n\
          additionalContextLimit = 10000\n[input]\nq = 'x'\nn = 3\n\
          f = 1.5\nb = true\na = [1, 'y']\n[input.o]\n"
     in
     true
     && HttpSurface.header_value_debug { HttpSurface.hv_bytes = "hello"; hv_sensitive = false }
        = "\"hello\""
     && HttpSurface.header_value_debug { HttpSurface.hv_bytes = "hello \"world\""; hv_sensitive = false }
        = "\"hello \\\"world\\\"\""
     && HttpSurface.header_value_debug { HttpSurface.hv_bytes = "a\\b"; hv_sensitive = false }
        = "\"a\\b\""
     && HttpSurface.header_value_debug { HttpSurface.hv_bytes = "a\tb"; hv_sensitive = false }
        = "\"a	b\""
     && HttpSurface.header_value_debug { HttpSurface.hv_bytes = "\xe7\xbf\xbfhello"; hv_sensitive = false }
        = "\"\\xe7\\xbf\\xbfhello\""
     && HttpSurface.header_value_debug { HttpSurface.hv_bytes = "\x80\xff"; hv_sensitive = false }
        = "\"\\x80\\xff\""
     && HttpSurface.header_value_debug { HttpSurface.hv_bytes = "\x7f"; hv_sensitive = false }
        = "\"\\x7f\""
     && HttpSurface.header_value_debug { HttpSurface.hv_bytes = "\x01\x1f"; hv_sensitive = false }
        = "\"\\x1\\x1f\""
     && HttpSurface.header_value_debug { HttpSurface.hv_bytes = "password"; hv_sensitive = true }
        = "Sensitive"
     && HttpSurface.header_value_debug { HttpSurface.hv_bytes = ""; hv_sensitive = false }
        = "\"\""
     && HttpSurface.header_value_debug { HttpSurface.hv_bytes = " ~"; hv_sensitive = false }
        = "\" ~\""
     && Gauges.header_map_debug20 [ ("X-Test", { HttpSurface.hv_bytes = "a\\b\x80"; hv_sensitive = false }) ]
        = "{\"x-test\": \"a\\b\\x80\"}"
     && Hooks.json_value_debug (Hooks.Json_null)
        = "Null"
     && Hooks.json_value_debug (Hooks.Json_bool true)
        = "Bool(true)"
     && Hooks.json_value_debug (Hooks.Json_bool false)
        = "Bool(false)"
     && Hooks.json_value_debug (Hooks.Json_int (-2L))
        = "Number(-2)"
     && Hooks.json_value_debug (Hooks.Json_uint (-1L))
        = "Number(18446744073709551615)"
     && Hooks.json_value_debug (Hooks.Json_float 1.0)
        = "Number(1.0)"
     && Hooks.json_value_debug (Hooks.Json_float 1.5)
        = "Number(1.5)"
     && Hooks.json_value_debug (Hooks.Json_float (-0.0))
        = "Number(-0.0)"
     && Hooks.json_value_debug (Hooks.Json_string "e\xcc\x81")
        = "String(\"e\\u{301}\")"
     && Hooks.json_value_debug (Hooks.Json_array [])
        = "Array([])"
     && Hooks.json_value_debug (Hooks.Json_object [])
        = "Object({})"
     && Hooks.json_value_debug (Hooks.Json_array [ Hooks.Json_int 1L; Hooks.Json_object [ ("k", Hooks.Json_null) ] ])
        = "Array([Number(1), Object({\"k\": Null})])"
     && Hooks.json_map_debug [ ("b", Hooks.Json_int 1L); ("a", Hooks.Json_int 2L) ]
        = "{\"b\": Number(1), \"a\": Number(2)}"
     && Hooks.failure_policy_debug Hooks.Continue
        = "Continue"
     && Hooks.failure_policy_debug Hooks.Block
        = "Block"
     && Hooks.handler_debug cmd_full_h
        = "Command { command: \"echo hi\", command_windows: Some(\"echo win\"), timeout_sec: Some(5), async: true, status_message: Some(\"working\"), on_failure: Some(Block), include_workspace_roots: true, additional_context_limit: Some(0) }"
     && Hooks.handler_debug cmd_min_h
        = "Command { command: \"true\", command_windows: None, timeout_sec: None, async: false, status_message: None, on_failure: None, include_workspace_roots: false, additional_context_limit: None }"
     && Hooks.handler_debug mcp_h
        = "McpTool { server: \"srv\", tool: \"lookup\", input: {\"q\": String(\"x\"), \"n\": Number(3), \"f\": Number(1.5), \"b\": Bool(true), \"a\": Array([Number(1), String(\"y\")]), \"o\": Object({})}, timeout_sec: Some(30), status_message: None, on_failure: Some(Continue), include_workspace_roots: false, additional_context_limit: Some(10000) }"
     && Hooks.handler_debug Hooks.Prompt
        = "Prompt"
     && Hooks.handler_debug Hooks.Agent
        = "Agent"
     && Hooks.matcher_group_debug { Hooks.matcher = Some "Bash"; hooks = [ cmd_min_h; Hooks.Prompt; Hooks.Agent ] }
        = "MatcherGroup { matcher: Some(\"Bash\"), hooks: [Command { command: \"true\", command_windows: None, timeout_sec: None, async: false, status_message: None, on_failure: None, include_workspace_roots: false, additional_context_limit: None }, Prompt, Agent] }"
     && Hooks.matcher_group_debug { Hooks.matcher = None; hooks = [] }
        = "MatcherGroup { matcher: None, hooks: [] }"
     && Hooks.hook_events_debug []
        = "HookEventsToml { pre_model_request: [], post_model_request: [], pre_tool_use: [], permission_request: [], post_tool_use: [], pre_compact: [], post_compact: [], session_start: [], session_end: [], user_prompt_submit: [], subagent_start: [], subagent_stop: [], stop: [], interrupt: [] }"
     && Hooks.hook_events_debug [ ("PreToolUse", [ { Hooks.matcher = Some "Bash"; hooks = [ cmd_min_h; Hooks.Prompt; Hooks.Agent ] } ]) ]
        = "HookEventsToml { pre_model_request: [], post_model_request: [], pre_tool_use: [MatcherGroup { matcher: Some(\"Bash\"), hooks: [Command { command: \"true\", command_windows: None, timeout_sec: None, async: false, status_message: None, on_failure: None, include_workspace_roots: false, additional_context_limit: None }, Prompt, Agent] }], permission_request: [], post_tool_use: [], pre_compact: [], post_compact: [], session_start: [], session_end: [], user_prompt_submit: [], subagent_start: [], subagent_stop: [], stop: [], interrupt: [] }"
     && Typed.managed_hooks_debug { Typed.managed_dir = Some "/e\xcc\x81"; windows_managed_dir = None; hook_events = T.Table [] }
        = "ManagedHooksRequirementsToml { managed_dir: Some(\"/e\\u{301}\"), windows_managed_dir: None, hooks: HookEventsToml { pre_model_request: [], post_model_request: [], pre_tool_use: [], permission_request: [], post_tool_use: [], pre_compact: [], post_compact: [], session_start: [], session_end: [], user_prompt_submit: [], subagent_start: [], subagent_stop: [], stop: [], interrupt: [] } }"
     && Typed.managed_hooks_debug { Typed.managed_dir = None; windows_managed_dir = Some "/win"; hook_events = parse_exn "Stop = [{ hooks = [{ type = 'command', command = 'true' }] }]\nBogus = 1\n" }
        = "ManagedHooksRequirementsToml { managed_dir: None, windows_managed_dir: Some(\"/win\"), hooks: HookEventsToml { pre_model_request: [], post_model_request: [], pre_tool_use: [], permission_request: [], post_tool_use: [], pre_compact: [], post_compact: [], session_start: [], session_end: [], user_prompt_submit: [], subagent_start: [], subagent_stop: [], stop: [MatcherGroup { matcher: None, hooks: [Command { command: \"true\", command_windows: None, timeout_sec: None, async: false, status_message: None, on_failure: None, include_workspace_roots: false, additional_context_limit: None }] }], interrupt: [] } }"
     && (match Hooks.decode_managed_hooks_requirements_toml (parse_exn "managed_dir = '/m'\n") with Ok m -> Hooks.managed_hooks_debug m | Error e -> e)
        = "ManagedHooksRequirementsToml { managed_dir: Some(\"/m\"), windows_managed_dir: None, hooks: HookEventsToml { pre_model_request: [], post_model_request: [], pre_tool_use: [], permission_request: [], post_tool_use: [], pre_compact: [], post_compact: [], session_start: [], session_end: [], user_prompt_submit: [], subagent_start: [], subagent_stop: [], stop: [], interrupt: [] } }");

  (* round 40: secrets sanitizer Unicode本体 (secrets/src/
     sanitizer.rs).  The scanners approximated regex crate
     \b/\w/\s at byte level (every non-ASCII byte a word
     byte, \s ASCII-only minus VT, (?i) ASCII-only, value
     length in bytes); they now run over codepoints with
     rl_is_word / rl_is_space / rl_fold: symbols and NBSP
     are non-word boundary neighbours, combining marks
     and ZWJ are word, White_Space (VT/NEL/NBSP/U+2028/
     U+3000) is \s and split_whitespace, Kelvin/long-s
     fold into keywords and [a-z] segments, and
     the value repetition counts chars.  73 exact pins. *)
  check "round40 sanitizer unicode word space fold"
    (let rs = FeatureConfigs.redact_secrets21 in
     let rc = FeatureConfigs.redact_command_history21 in
     let a15 = String.make 15 'a' in
     let a16 = String.make 16 'a' in
     let a19 = String.make 19 'a' in
     let a20 = String.make 20 'a' in
     let akia = "AKIA" ^ String.make 16 'A' in
     let cjk7 =
       "\u{5b57}\u{5b57}\u{5b57}\u{5b57}\u{5b57}\u{5b57}\u{5b57}"
     in
     true
     && rs ("\u{20ac}Bearer " ^ a16)
        = "\u{20ac}Bearer [REDACTED_SECRET]"
     && rs ("\u{e9}Bearer " ^ a16) = "\u{e9}Bearer " ^ a16
     && rs ("\u{301}Bearer " ^ a16) = "\u{301}Bearer " ^ a16
     && rs ("\u{200d}Bearer " ^ a16) = "\u{200d}Bearer " ^ a16
     && rs ("\u{a0}Bearer " ^ a16)
        = "\u{a0}Bearer [REDACTED_SECRET]"
     && rs ("Bearer " ^ a15 ^ "\u{212a}")
        = "Bearer " ^ a15 ^ "\u{212a}"
     && rs ("Bearer " ^ a16 ^ "\u{212a}")
        = "Bearer [REDACTED_SECRET]\u{212a}"
     && rs ("Bearer\u{a0}" ^ a16) = "Bearer\u{a0}" ^ a16
     && rs ("Bearer\u{3000}" ^ a16) = "Bearer\u{3000}" ^ a16
     && rs ("Bearer " ^ a16 ^ "==") = "Bearer [REDACTED_SECRET]"
     && rs ("Bearer " ^ a15 ^ "=") = "Bearer " ^ a15 ^ "="
     && rs ("\u{20ac}" ^ akia) = "\u{20ac}[REDACTED_SECRET]"
     && rs (akia ^ "\u{20ac}") = "[REDACTED_SECRET]\u{20ac}"
     && rs (akia ^ "\u{e9}") = akia ^ "\u{e9}"
     && rs ("\u{e9}" ^ akia) = "\u{e9}" ^ akia
     && rs (akia ^ "\u{301}") = akia ^ "\u{301}"
     && rs (akia ^ "\u{200d}") = akia ^ "\u{200d}"
     && rs (akia ^ "\u{a0}") = "[REDACTED_SECRET]\u{a0}"
     && rs "\u{17f}ecret=abcdefgh"
        = "\u{17f}ecret=[REDACTED_SECRET]"
     && rs "api\u{212a}ey=abcdefgh"
        = "api\u{212a}ey=[REDACTED_SECRET]"
     && rs "to\u{212a}en: abcdefgh"
        = "to\u{212a}en: [REDACTED_SECRET]"
     && rs "pa\u{17f}\u{17f}word=abcdefgh"
        = "pa\u{17f}\u{17f}word=[REDACTED_SECRET]"
     && rs "secret\u{a0}= abcdefgh"
        = "secret\u{a0}= [REDACTED_SECRET]"
     && rs "secret=abcdefg\u{a0}hij" = "secret=abcdefg\u{a0}hij"
     && rs "secret=abcdefgh\u{a0}ij"
        = "secret=[REDACTED_SECRET]\u{a0}ij"
     && rs ("secret=" ^ cjk7) = "secret=" ^ cjk7
     && rs ("secret=" ^ cjk7 ^ "\u{5b57}")
        = "secret=[REDACTED_SECRET]"
     && rs "secret=\011abcdefgh" = "secret=\011[REDACTED_SECRET]"
     && rs "secret=\u{85}abcdefgh"
        = "secret=\u{85}[REDACTED_SECRET]"
     && rs "secret=\u{2028}abcdefgh"
        = "secret=\u{2028}[REDACTED_SECRET]"
     && rs "secret=\u{200b}abcdefgh" = "secret=[REDACTED_SECRET]"
     && rs "\u{20ac}secret=abcdefgh"
        = "\u{20ac}secret=[REDACTED_SECRET]"
     && rs "\u{e9}secret=abcdefgh" = "\u{e9}secret=abcdefgh"
     && rs "secret\u{e9}=abcdefgh" = "secret\u{e9}=abcdefgh"
     && rs "SECRET=abcdefgh" = "SECRET=[REDACTED_SECRET]"
     && rs "api-key=abcdefgh" = "api-key=[REDACTED_SECRET]"
     && rs "api_key=abcdefgh" = "api_key=[REDACTED_SECRET]"
     && rs "apikey=abcdefgh" = "apikey=[REDACTED_SECRET]"
     && rs "token='abcdefgh'" = "token='[REDACTED_SECRET]'"
     && rs ("sk-" ^ a20) = "[REDACTED_SECRET]"
     && rs ("sk-" ^ a19) = "sk-" ^ a19
     && rs ("xsk-" ^ a20) = "x[REDACTED_SECRET]"
     && rc "--token\u{a0}abc" = "[REDACTED_SECRET]"
     && rc "--api-key\u{3000}x" = "[REDACTED_SECRET]"
     && rc "--token\011x" = "[REDACTED_SECRET]"
     && rc "curl\u{a0}-u user:pass" = "[REDACTED_SECRET]"
     && rc "\u{e9}\u{e9}://user:pass@host/path"
        = "[REDACTED_SECRET]"
     && rc "\u{20ac}://user:pass@host"
        = "\u{20ac}://user:pass@host"
     && rc "https://user:pass@host\u{a0}rest"
        = "[REDACTED_SECRET]\u{a0}rest"
     && rc "https://user\u{a0}@host" = "https://user\u{a0}@host"
     && rc ("\u{20ac}sk-" ^ a20) = "\u{20ac}[REDACTED_SECRET]"
     && rc ("\u{e9}sk-" ^ a20) = "\u{e9}sk-" ^ a20
     && rc ("\\nsk-" ^ a20) = "\\n[REDACTED_SECRET]"
     && rc ("\u{20ac}github_pat_" ^ a20)
        = "\u{20ac}[REDACTED_SECRET]"
     && rc ("ghp_" ^ a20) = "[REDACTED_SECRET]"
     && rc ("ghx_" ^ a20) = "ghx_" ^ a20
     && rc "\u{17f}ecret=hello world"
        = "\u{17f}ecret=[REDACTED_SECRET]"
     && rc "foo_\u{17f}ecret=hello"
        = "foo_\u{17f}ecret=[REDACTED_SECRET]"
     && rc "foo\u{212a}_secret=hello"
        = "foo\u{212a}_secret=[REDACTED_SECRET]"
     && rc "secret=\u{a0}hello world"
        = "secret=\u{a0}[REDACTED_SECRET]"
     && rc "secret=\011hello" = "secret=\011[REDACTED_SECRET]"
     && rc "secret\"=hello" = "secret\"=[REDACTED_SECRET]"
     && rc "secret = hello" = "secret = [REDACTED_SECRET]"
     && rc "secret\u{a0}= hello" = "secret\u{a0}= hello"
     && rc "my_api_key=hello" = "my_api_key=[REDACTED_SECRET]"
     && rc "pgpassword=hello" = "pgpassword=[REDACTED_SECRET]"
     && rc "_auth=hello" = "_auth=[REDACTED_SECRET]"
     && rc ("auth" ^ "token=hello world")
        = "auth" ^ "token=[REDACTED_SECRET]"
     && rc "secret_access_key=hello"
        = "secret_access_key=[REDACTED_SECRET]"
     && rc ("\u{20ac}Bearer " ^ a16)
        = "\u{20ac}Bearer [REDACTED_SECRET]"
     && rc ("\u{20ac}" ^ akia) = "\u{20ac}[REDACTED_SECRET]"
     && rc "secret=hello\nnext line"
        = "secret=[REDACTED_SECRET]\nnext line"
     && rc "secret=hello\r\nnext"
        = "secret=[REDACTED_SECRET]\r\nnext");



  (* round 41: PathBuf/OsStr Debug本体 (std Utf8Chunks walk:
     valid chunks escape like String Debug, each invalid
     byte is \xNN uppercase) + home debug_quoted delegation.
     The shared spelling assumed valid UTF-8 with a loose
     decoder (overlong/surrogate/truncated sequences rendered
     verbatim or as bogus \u{..}); managed_dir fields are
     Option<PathBuf> upstream, and the home byte-wise copy
     kept C1/DEL/NUL/grapheme-extend verbatim.  74 exact pins. *)
  check "round41 pathbuf osstr debug invalid utf8"
    (let dp = T.rust_debug_path in
     true
     && dp "" = "\"\""
     && dp "/home/u/.codex" = "\"/home/u/.codex\""
     && dp "a'b" = "\"a'b\""
     && dp "a\"b" = "\"a\\\"b\""
     && dp "a\\b" = "\"a\\\\b\""
     && dp "a\nb" = "\"a\\nb\""
     && dp "a\rb" = "\"a\\rb\""
     && dp "a\tb" = "\"a\\tb\""
     && dp "a\000b" = "\"a\\0b\""
     && dp "\001\031" = "\"\\u{1}\\u{1f}\""
     && dp "\127" = "\"\\u{7f}\""
     && dp "\u{80}\u{9f}" = "\"\\u{80}\\u{9f}\""
     && dp "e\u{301}" = "\"e\\u{301}\""
     && dp "\u{200c}" = "\"\\u{200c}\""
     && dp "\u{200d}" = "\"\u{200d}\""
     && dp "\u{fe0f}" = "\"\\u{fe0f}\""
     && dp "\u{a0}" = "\"\u{a0}\""
     && dp "\u{e9}" = "\"\u{e9}\""
     && dp "\u{5b57}" = "\"\u{5b57}\""
     && dp "\u{1f600}" = "\"\u{1f600}\""
     && dp "\u{7ff}" = "\"\u{7ff}\""
     && dp "\u{800}" = "\"\u{800}\""
     && dp "\u{d7ff}" = "\"\u{d7ff}\""
     && dp "\u{e000}" = "\"\u{e000}\""
     && dp "\u{ffff}" = "\"\u{ffff}\""
     && dp "\u{fffd}" = "\"\u{fffd}\""
     && dp "\u{10000}" = "\"\u{10000}\""
     && dp "\u{10ffff}" = "\"\u{10ffff}\""
     && dp "\x80" = "\"\\x80\""
     && dp "\xbf" = "\"\\xBF\""
     && dp "\xc0" = "\"\\xC0\""
     && dp "\xc1" = "\"\\xC1\""
     && dp "\xf5" = "\"\\xF5\""
     && dp "\xfe" = "\"\\xFE\""
     && dp "\xff" = "\"\\xFF\""
     && dp "a\xffb" = "\"a\\xFFb\""
     && dp "\xff\xfe" = "\"\\xFF\\xFE\""
     && dp "\xc2" = "\"\\xC2\""
     && dp "a\xe2\x82" = "\"a\\xE2\\x82\""
     && dp "\xf0\x9f\x92" = "\"\\xF0\\x9F\\x92\""
     && dp "\xf0" = "\"\\xF0\""
     && dp "\xe2" = "\"\\xE2\""
     && dp "\xc0\x80" = "\"\\xC0\\x80\""
     && dp "\xc1\xbf" = "\"\\xC1\\xBF\""
     && dp "\xe0\x80\x80" = "\"\\xE0\\x80\\x80\""
     && dp "\xe0\x9f\xbf" = "\"\\xE0\\x9F\\xBF\""
     && dp "\xf0\x80\x80\x80" = "\"\\xF0\\x80\\x80\\x80\""
     && dp "\xf0\x8f\xbf\xbf" = "\"\\xF0\\x8F\\xBF\\xBF\""
     && dp "\xed\xa0\x80" = "\"\\xED\\xA0\\x80\""
     && dp "\xed\xbf\xbf" = "\"\\xED\\xBF\\xBF\""
     && dp "\xf4\x90\x80\x80" = "\"\\xF4\\x90\\x80\\x80\""
     && dp "\xf5\x80\x80\x80" = "\"\\xF5\\x80\\x80\\x80\""
     && dp "\xc2A" = "\"\\xC2A\""
     && dp "\xe2(\xa1" = "\"\\xE2(\\xA1\""
     && dp "\xe2\x82(" = "\"\\xE2\\x82(\""
     && dp "\xf0\x9f\x92(" = "\"\\xF0\\x9F\\x92(\""
     && dp "\xc3(" = "\"\\xC3(\""
     && dp "\xe2\x82\xc3\xa9" = "\"\\xE2\\x82\u{e9}\""
     && dp "\u{e9}\xff\u{e9}" = "\"\u{e9}\\xFF\u{e9}\""
     && dp "\xff\u{301}" = "\"\\xFF\\u{301}\""
     && dp "\xff\"x" = "\"\\xFF\\\"x\""
     && dp "/tmp/\xff/\u{5b57}" = "\"/tmp/\\xFF/\u{5b57}\""
     && dp "\xe0\xa0\x80" = "\"\u{800}\""
     && dp "\xed\x9f\xbf" = "\"\u{d7ff}\""
     && dp "\xee\x80\x80" = "\"\u{e000}\""
     && dp "\xf0\x90\x80\x80" = "\"\u{10000}\""
     && dp "\xf4\x8f\xbf\xbf" = "\"\u{10ffff}\""
     && dp "\xc2\x80" = "\"\\u{80}\""
     && Hooks.managed_hooks_debug
          { Hooks.managed_dir = Some "/m/\xff";
            Hooks.windows_managed_dir = Some "C:\\w\u{301}";
            Hooks.hooks = [] }
        = "ManagedHooksRequirementsToml { managed_dir: Some(\"/m/\\xFF\"), windows_managed_dir: Some(\"C:\\\\w\\u{301}\"), hooks: HookEventsToml { pre_model_request: [], post_model_request: [], pre_tool_use: [], permission_request: [], post_tool_use: [], pre_compact: [], post_compact: [], session_start: [], session_end: [], user_prompt_submit: [], subagent_start: [], subagent_stop: [], stop: [], interrupt: [] } }"
     && HomeDirectory.debug_quoted "e\u{301}" = "\"e\\u{301}\""
     && HomeDirectory.debug_quoted "\u{85}\u{7f}" = "\"\\u{85}\\u{7f}\""
     && HomeDirectory.debug_quoted "a\000b" = "\"a\\0b\""
     && HomeDirectory.debug_quoted "/home/u" = "\"/home/u\""
     && (match
           HomeDirectory.find_codex_home_from_env
             { HomeDirectory.metadata = (fun _ -> Ok false);
               HomeDirectory.canonicalize = (fun _ -> Ok "/x");
               HomeDirectory.home_dir = (fun () -> Some "/home/u");
               HomeDirectory.from_absolute_path =
                 HomeDirectory.default_from_absolute_path }
             (Some "/tmp/e\u{301}\u{85}")
         with
        | Error err -> err.HomeDirectory.message
        | Ok path -> path)
        = "CODEX_HOME points to \"/tmp/e\\u{301}\\u{85}\", but that path is not a directory");

  (* round 42: keybinding literal-character semantics
     (tui_keymap.rs is_literal_character + split_whitespace /
     trim over White_Space + Rust u8 function-key parse).
     68 exact pins: 12 accepted literals, 14 Cf rejections,
     5 control rejections, 7 invalid-UTF8 rejections,
     10 function-key spellings, 10 whitespace-split/trim
     forms, 10 direct is_literal_character values. *)
  check "round42 keybinding literal character semantics"
    (let ok spec expected =
       Tui.normalize_keybinding_spec spec = Ok expected
     in
     let unknown key original =
       Tui.normalize_keybinding_spec original
       = Error
           (Printf.sprintf
              "unknown key `%s` in keybinding `%s`. Use a printable \
               character (for example `a`), function keys (`f1`-`f24`), \
               or one of: enter, tab, backspace, esc, delete, arrows, \
               home/end, page-up/page-down, space, minus.\n\
               See the Codex keymap documentation for supported \
               actions and examples."
              key original)
     in
     (* accepted literals: ASCII lowercasing only, combining
        marks, private use, unassigned, replacement char *)
     ok "a" "a" && ok "Z" "z" && ok "!" "!" && ok "~" "~"
     && ok "\u{e9}" "\u{e9}"
     && ok "\u{754c}" "\u{754c}"
     && ok "shift-\u{424}" "shift-\u{424}"
     && ok "\u{301}" "\u{301}"
     && ok "\u{fe0f}" "\u{fe0f}"
     && ok "\u{e000}" "\u{e000}"
     && ok "\u{378}" "\u{378}"
     && ok "\u{1f600}" "\u{1f600}"
     (* Cf beyond the old 16-entry list: soft hyphen, Arabic
        format marks, Mongolian vowel separator, word joiner,
        interlinear annotation, tag space, Egyptian format,
        musical begin-beam *)
     && List.for_all
          (fun ch -> unknown ch ch)
          [
            "\u{ad}"; "\u{600}"; "\u{61c}"; "\u{6dd}"; "\u{70f}";
            "\u{890}"; "\u{8e2}"; "\u{180e}"; "\u{2060}";
            "\u{fff9}"; "\u{110bd}"; "\u{13430}"; "\u{1d173}";
            "\u{e0020}";
          ]
     (* Cc: C1 controls and DEL/ESC bytes *)
     && List.for_all
          (fun ch -> unknown ch ch)
          [ "\u{80}"; "\u{9f}"; "\x7f"; "\x1b"; "\x00" ]
     (* invalid UTF-8 is not one char: lone 0xFF, overlong,
        truncated, surrogate, above U+10FFFF, stray
        continuation, truncated 4-byte *)
     && List.for_all
          (fun s -> unknown s s)
          [
            "\xff"; "\xc0\x80"; "\xc3"; "\xe2\x82";
            "\xed\xa0\x80"; "\xf4\x90\x80\x80"; "\x80";
          ]
     (* function keys: Rust u8 grammar (optional '+', digits
        only, <=255) then 1..=24, spelling kept verbatim *)
     && ok "f+1" "f+1" && ok "f01" "f01" && ok "ctrl-f+12" "ctrl-f+12"
     && ok "f" "f"
     && List.for_all
          (fun s -> unknown s s)
          [ "f0"; "f25"; "f255"; "f256"; "f0x1"; "f1_0" ]
     (* split_whitespace / trim over White_Space: tab, NBSP
        and ideographic space separate strokes; ZWSP does
        not; an all-whitespace spec is the empty error *)
     && ok "ctrl-x\tctrl-s" "ctrl-x ctrl-s"
     && ok "ctrl-x\u{a0}ctrl-s" "ctrl-x ctrl-s"
     && ok "ctrl-x\u{3000}ctrl-s" "ctrl-x ctrl-s"
     && ok "\u{2003}ctrl-a\u{202f}" "ctrl-a"
     && ok "leader\tc" "leader c"
     && ok "leader\u{a0}c" "leader c"
     && Tui.normalize_keybinding_spec "\u{a0}\u{3000}"
        = Error
            "keybinding cannot be empty. Use values like `ctrl-a` or \
             `shift-enter`.\n\
             See the Codex keymap documentation for supported actions \
             and examples."
     && unknown "x\u{200b}ctrl-s" "ctrl-x\u{200b}ctrl-s"
     && Tui.split_white_space " a\u{a0}b\t c " = [ "a"; "b"; "c" ]
     && Tui.trim_white_space "\u{1680}ctrl-a\u{205f}" = "ctrl-a"
     (* direct predicate: '-', White_Space and Cc/Cf out;
        combining mark and unassigned in *)
     && (not (Tui.is_literal_character 0x2d))
     && (not (Tui.is_literal_character 0x20))
     && (not (Tui.is_literal_character 0xa0))
     && (not (Tui.is_literal_character 0x3000))
     && (not (Tui.is_literal_character 0x2028))
     && (not (Tui.is_literal_character 0x7f))
     && (not (Tui.is_literal_character 0xad))
     && Tui.is_literal_character 0x61
     && Tui.is_literal_character 0x301
     && Tui.is_literal_character 0x378);

  (* round 43: AbsolutePathBuf::from_absolute_path absolutize
     + "~" guard expansion + dirs $HOME gate (the HOME=""
     long-tail item).  58 exact pins: 12 absolute normalize,
     12 relative against cwd, 4 cwd-consultation/error arms,
     12 "~" expansion, 6 missing/relative guard home,
     5 dirs_home_dir_from_env, 7 find_codex_home joins. *)
  check "round43 from_absolute_path absolutize and home gate"
    (let abs ?(cwd = "/base/cwd") ?(guard = Some "/home/u") path =
       HomeDirectory.from_absolute_path_with
         ~cwd:(fun () -> Ok cwd) ~guard_home:guard path
     in
     let ok ?cwd ?guard path expected =
       abs ?cwd ?guard path = Ok expected
     in
     (* absolute: normalize only, dots and separators fold *)
     ok "/a/b" "/a/b" && ok "/" "/" && ok "//a///b//" "/a/b"
     && ok "/a/./b" "/a/b" && ok "/a/b/../c" "/a/c"
     && ok "/../a" "/a" && ok "/a/../../b" "/b" && ok "/." "/"
     && ok "/.." "/" && ok "/a/." "/a" && ok "/a/.." "/"
     && ok "/.../..x/.y" "/.../..x/.y"
     (* relative: joined onto cwd, then normalized *)
     && ok "a" "/base/cwd/a" && ok "./a" "/base/cwd/a"
     && ok "../a" "/base/a" && ok "../../a" "/a"
     && ok "" "/base/cwd" && ok "." "/base/cwd"
     && ok ".." "/base" && ok "a/./b/../c" "/base/cwd/a/c"
     && ok "a//b" "/base/cwd/a/b" && ok "../.." "/"
     && ok "a/b/../../c" "/base/cwd/c"
     && ok ".codex" "/base/cwd/.codex"
     (* cwd is consulted only for relative spellings; its
        failure propagates verbatim *)
     && HomeDirectory.from_absolute_path_with
          ~cwd:(fun () ->
            Error
              (HomeDirectory.io_error
                 HomeDirectory.Kind_other "cwd gone"))
          ~guard_home:(Some "/home/u") "/a/./b"
        = Ok "/a/b"
     && HomeDirectory.from_absolute_path_with
          ~cwd:(fun () ->
            Error
              (HomeDirectory.io_error
                 HomeDirectory.Kind_other "cwd gone"))
          ~guard_home:(Some "/home/u") "~/x"
        = Ok "/home/u/x"
     && HomeDirectory.from_absolute_path_with
          ~cwd:(fun () ->
            Error
              (HomeDirectory.io_error
                 HomeDirectory.Kind_not_found "cwd gone"))
          ~guard_home:None "a"
        = Error
            (HomeDirectory.io_error
               HomeDirectory.Kind_not_found "cwd gone")
     && ok ~cwd:"/" ".." "/"
     (* "~" expansion against the guard home *)
     && ok "~" "/home/u" && ok "~/" "/home/u"
     && ok "~//" "/home/u" && ok "~/x" "/home/u/x"
     && ok "~///x/y" "/home/u/x/y" && ok "~/./x" "/home/u/x"
     && ok "~/../x" "/home/x" && ok "~u" "/base/cwd/~u"
     && ok "~u/x" "/base/cwd/~u/x" && ok "~~" "/base/cwd/~~"
     && ok "~/.." "/home" && ok "~/.codex" "/home/u/.codex"
     (* missing or relative guard home *)
     && ok ~guard:None "~" "/base/cwd/~"
     && ok ~guard:None "~/x" "/base/cwd/~/x"
     && ok ~guard:(Some "relhome") "~" "/base/cwd/relhome"
     && ok ~guard:(Some "relhome") "~/x"
          "/base/cwd/relhome/x"
     && ok ~guard:(Some "/") "~/x" "/x"
     && ok ~guard:(Some "/home/u/") "~/x" "/home/u/x"
     (* dirs::home_dir $HOME gate: empty reads as unset *)
     && HomeDirectory.dirs_home_dir_from_env None = None
     && HomeDirectory.dirs_home_dir_from_env (Some "") = None
     && HomeDirectory.dirs_home_dir_from_env (Some "/h")
        = Some "/h"
     && HomeDirectory.dirs_home_dir_from_env (Some "rel")
        = Some "rel"
     && HomeDirectory.dirs_home_dir_from_env (Some " ")
        = Some " "
     (* find_codex_home joins through the real gate *)
     && (let facts ?(guard = None) home =
           { HomeDirectory.metadata = (fun _ -> Ok true);
             HomeDirectory.canonicalize = (fun p -> Ok p);
             HomeDirectory.home_dir = (fun () -> home);
             HomeDirectory.from_absolute_path =
               HomeDirectory.from_absolute_path_with
                 ~cwd:(fun () -> Ok "/base/cwd")
                 ~guard_home:guard }
         in
         HomeDirectory.find_codex_home_from_env
           (facts (Some "rel")) None
         = Ok "/base/cwd/rel/.codex"
         && HomeDirectory.find_codex_home_from_env
              (facts (Some "/home/./u/../u")) None
            = Ok "/home/u/.codex"
         && HomeDirectory.find_codex_home_from_env
              (facts (Some "/")) None
            = Ok "/.codex"
         && HomeDirectory.find_codex_home_from_env
              (facts (Some "/home/u/")) None
            = Ok "/home/u/.codex"
         && HomeDirectory.find_codex_home_from_env
              (facts ~guard:(Some "/home/u") (Some "~")) None
            = Ok "/home/u/.codex"
         && HomeDirectory.find_codex_home_from_env
              (facts (Some "/home/u")) (Some "/real/./x/../y")
            = Ok "/real/y"
         && HomeDirectory.find_codex_home_from_env
              (facts None) None
            = Error
                (HomeDirectory.io_error
                   HomeDirectory.Kind_not_found
                   "Could not find home directory")));

  (* round 44: sandbox-summary category scan + writable-root
     listing (utils/sandbox-summary sandbox_summary.rs; only
     one shape pin before).  60 exact pins: 10 early/external/
     full-disk/network-policy, 22 read-only/custom scan arms,
     17 workspace-write listing, 11 access predicates and
     constructor entry shapes. *)
  check "round44 sandbox summary scan and listing"
    (let open SandboxSummary in
     let facts ?(full = false) ?(opaque = false)
         ?(conv = Some Convention_posix) ?(can = fun _ -> true)
         ?(native = fun path -> path) () =
       { has_full_disk_write_access = full;
         can_write_path = can; cwd_is_opaque = opaque;
         cwd_convention = conv;
         inferred_native_path_string = native }
     in
     let sum ?full ?opaque ?conv ?can ?native ?(roots = [ "/repo" ])
         profile =
       summarize_permission_profile
         (facts ?full ?opaque ?conv ?can ?native ()) profile
         "/repo" roots
     in
     let cat ?full ?opaque ?conv ?can ?native ?(roots = [ "/repo" ])
         profile =
       summarize_permission_profile_category
         (facts ?full ?opaque ?conv ?can ?native ()) profile
         "/repo" roots
     in
     let e path access = sandbox_entry path access in
     let sp special access = e (Path_special special) access in
     let managed entries network = managed_profile entries network in
     let r = Network_restricted and en = Network_enabled in
     (* early returns carry no network suffix *)
     sum Profile_disabled = "danger-full-access"
     && cat Profile_disabled = "danger-full-access"
     && sum (Profile_external r) = "external-sandbox"
     && sum (Profile_external en)
        = "external-sandbox (network access enabled)"
     && cat (Profile_external en)
        = "external-sandbox (network access enabled)"
     && sum ~full:true (managed [] en) = "danger-full-access"
     && sum ~full:true (managed [] r) = "external-sandbox"
     && cat ~full:true (managed [] en) = "danger-full-access"
     && profile_network_policy Profile_disabled = en
     && network_is_enabled en && not (network_is_enabled r)
     (* read-only / custom scan arms *)
     && sum (managed [] r) = "read-only"
     && sum (managed [] en) = "read-only (network access enabled)"
     && sum (managed [ sp Special_root Access_read ] r)
        = "read-only"
     && sum (managed [ sp Special_root Access_deny ] r)
        = "read-only"
     && sum (managed [ sp Special_root Access_write ] r)
        = "custom permissions"
     && sum (managed [ sp Special_root Access_write ] en)
        = "custom permissions (network access enabled)"
     && sum (managed [ sp Special_minimal Access_write ] r)
        = "read-only"
     && sum
          (managed
             [ sp (Special_inherited_metadata "/repo/.codex")
                 Access_write ]
             r)
        = "read-only"
     && sum (managed [ sp (Special_unknown (":future", None))
                         Access_write ] r)
        = "read-only"
     && sum
          (managed
             [ sp (Special_unknown (":future", Some "sub"))
                 Access_write ]
             r)
        = "read-only"
     && sum (managed [ e (Path_glob_pattern "/repo/**")
                         Access_write ] r)
        = "read-only"
     && sum
          (managed
             [ sp (Special_project_roots (Some "src")) Access_write ]
             r)
        = "custom permissions"
     && sum
          (managed
             [ sp (Special_project_roots (Some "")) Access_write ] r)
        = "custom permissions"
     && sum
          (managed
             [ sp (Special_project_roots (Some ".")) Access_write ]
             r)
        = "custom permissions"
     && sum (managed [ e (Path_concrete "/other") Access_write ] r)
        = "custom permissions"
     && sum (managed [ e (Path_concrete "/repo") Access_read ] r)
        = "read-only"
     && sum (managed [ e (Path_concrete "/repo") Access_deny ] r)
        = "read-only"
     && sum (managed [ sp Special_tmpdir Access_write ] r)
        = "custom permissions"
     && sum (managed [ sp Special_slash_tmp Access_write ] r)
        = "custom permissions"
     && sum ~conv:(Some Convention_windows)
          (managed [ sp Special_slash_tmp Access_write ] r)
        = "read-only"
     && sum ~conv:None
          (managed [ sp Special_slash_tmp Access_write ] r)
        = "read-only"
     && sum (managed [ sp Special_tmpdir Access_read ] r)
        = "read-only"
     (* workspace-write listing *)
     && (let ws extra =
           managed
             (sp (Special_project_roots None) Access_write :: extra) r
         in
         sum (ws []) = "workspace-write [workdir]"
         && cat (ws []) = "workspace-write"
         && sum
              (managed
                 [ sp (Special_project_roots None) Access_write ] en)
            = "workspace-write [workdir] (network access enabled)"
         && sum
              (ws
                 [ sp Special_tmpdir Access_write;
                   sp Special_slash_tmp Access_write ])
            = "workspace-write [workdir, /tmp, $TMPDIR]"
         && sum (ws [ sp Special_slash_tmp Access_write ])
            = "workspace-write [workdir, /tmp]"
         && sum (ws [ sp Special_tmpdir Access_write ])
            = "workspace-write [workdir, $TMPDIR]"
         && sum ~can:(fun path -> path <> "/blocked")
              ~roots:[ "/repo"; "/extra"; "/blocked"; "/extra" ]
              (ws [])
            = "workspace-write [workdir, /extra, /extra]"
         && sum ~roots:[ "/repo"; "/repo" ] (ws [])
            = "workspace-write [workdir]"
         && sum
              ~native:(fun _ -> "/shared files")
              ~roots:[ "/repo"; "/shared%20files" ] (ws [])
            = "workspace-write [workdir, /shared files]"
         && sum ~opaque:true ~can:(fun _ -> false)
              ~roots:[ "/repo"; "/extra" ] (ws [])
            = "workspace-write [workdir]"
         && sum ~can:(fun _ -> false) (ws [])
            = "custom permissions"
         && sum
              (managed [ e (Path_concrete "/repo") Access_write ] r)
            = "workspace-write [workdir]"
         && sum ~can:(fun _ -> false)
              (managed [ e (Path_concrete "/repo") Access_write ] r)
            = "custom permissions"
         && sum (ws [ e (Path_concrete "/other") Access_write ])
            = "workspace-write [workdir]")
     && sum
          (workspace_write_profile ~exclude_tmpdir_env_var:true
             ~exclude_slash_tmp:true r)
        = "workspace-write [workdir]"
     && sum
          (workspace_write_profile ~exclude_tmpdir_env_var:false
             ~exclude_slash_tmp:false r)
        = "workspace-write [workdir, /tmp, $TMPDIR]"
     && sum
          (workspace_write_profile ~exclude_tmpdir_env_var:false
             ~exclude_slash_tmp:true r)
        = "workspace-write [workdir, $TMPDIR]"
     (* access predicates and constructor shapes *)
     && not (access_can_write Access_read)
     && access_can_write Access_write
     && not (access_can_write Access_deny)
     && access_can_read Access_read
     && access_can_read Access_write
     && not (access_can_read Access_deny)
     && read_only_profile r
        = managed [ sp Special_root Access_read ] r
     && workspace_write_profile ~exclude_tmpdir_env_var:true
          ~exclude_slash_tmp:true r
        = managed
            ([ sp Special_root Access_read;
               sp (Special_project_roots None) Access_write ]
             @ List.map
                 (fun sub ->
                   sp (Special_project_roots (Some sub)) Access_read)
                 [ ".git"; ".agents"; ".codex"; ".aws" ])
            r
     && workspace_write_profile ~exclude_tmpdir_env_var:false
          ~exclude_slash_tmp:false en
        = managed
            ([ sp Special_root Access_read;
               sp (Special_project_roots None) Access_write;
               sp Special_slash_tmp Access_write;
               sp Special_tmpdir Access_write ]
             @ List.map
                 (fun sub ->
                   sp (Special_project_roots (Some sub)) Access_read)
                 [ ".git"; ".agents"; ".codex"; ".aws" ])
            en
     && profile_network_policy (Profile_external en) = en
     && profile_network_policy (managed [] r) = r);


  (* round 45: approval presets exact wording/lookup +
     fuzzy-match scoring/fold (utils/approval-presets lib.rs,
     utils/fuzzy-match lib.rs incl. its unit tests; only one
     length pin and two fuzzy pins before).  72 exact pins:
     38 approval (9 preset shape, 6 by-id, 11 active-profile
     lookup, 12 constants/approval/granular), 34 fuzzy (15
     upstream unit-test arms, 10 greedy/scoring/no-match,
     9 fold_for_match). *)
  check "round45 approval presets and fuzzy matching"
    (let open ApprovalPresets in
     let presets = builtin_approval_presets in
     let ids = List.map (fun p -> p.preset_id) presets in
     let lookup id =
       builtin_permission_profile_for_active
         (active_permission_profile_new id)
     in
     let lookup_extends id parent =
       builtin_permission_profile_for_active
         { profile_id = id; extends = Some parent }
     in
     (* preset shape *)
     ids = [ "read-only"; "auto"; "full-access" ]
     && List.map (fun p -> p.preset_label) presets
        = [ "Read Only"; "Default"; "Full Access" ]
     && List.map (fun p -> p.preset_description) presets
        = [ "Codex can read files in the current workspace. \
             Approval is required to edit files or access the \
             internet.";
            "Codex can read and edit files in the current \
             workspace, and run commands. Approval is required \
             to access the internet or edit other files. \
             (Identical to Agent mode)";
            "Codex can edit files outside this workspace and \
             access the internet without asking for approval. \
             Exercise caution when using." ]
     && List.map
          (fun p -> ask_for_approval_to_string p.preset_approval)
          presets
        = [ "on-request"; "on-request"; "never" ]
     && List.map
          (fun p -> p.preset_active_profile.profile_id) presets
        = [ ":read-only"; ":workspace"; ":danger-full-access" ]
     && List.map
          (fun p -> p.preset_active_profile.extends) presets
        = [ None; None; None ]
     && List.map (fun p -> p.preset_permission_profile) presets
        = [ Profile_read_only; Profile_workspace_write;
            Profile_disabled ]
     && List.length presets = 3
     && List.map
          (fun p ->
            builtin_permission_profile_for_active
              p.preset_active_profile)
          presets
        = [ Some Profile_read_only; Some Profile_workspace_write;
            Some Profile_disabled ]
     (* by-id *)
     && (match approval_preset_by_id "read-only" with
         | Some p -> p.preset_label = "Read Only" | None -> false)
     && (match approval_preset_by_id "auto" with
         | Some p -> p.preset_label = "Default" | None -> false)
     && (match approval_preset_by_id "full-access" with
         | Some p -> p.preset_approval = Approval_never
         | None -> false)
     && approval_preset_by_id "" = None
     && approval_preset_by_id "Auto" = None
     && approval_preset_by_id "read_only" = None
     (* active-profile lookup *)
     && lookup ":read-only" = Some Profile_read_only
     && lookup ":workspace" = Some Profile_workspace_write
     && lookup ":danger-full-access" = Some Profile_disabled
     && lookup_extends ":read-only" "" = None
     && lookup_extends ":workspace" ":read-only" = None
     && lookup_extends ":danger-full-access" ":workspace" = None
     && lookup "" = None
     && lookup "read-only" = None
     && lookup ":READ-ONLY" = None
     && lookup ":workspace " = None
     && lookup ":danger" = None
     (* constants / approval / granular *)
     && built_in_profile_read_only_id = ":read-only"
     && built_in_profile_workspace_id = ":workspace"
     && built_in_profile_danger_full_access_id
        = ":danger-full-access"
     && ask_for_approval_to_string Approval_untrusted
        = "untrusted"
     && ask_for_approval_to_string Approval_on_request
        = "on-request"
     && ask_for_approval_to_string
          (Approval_granular
             (granular_approval_config_new
                ~sandbox_approval:false ~rules:false))
        = "granular"
     && ask_for_approval_to_string Approval_never = "never"
     && default_ask_for_approval = Approval_on_request
     && (let config =
           { sandbox_approval = true; rules = false;
             skill_approval = true; request_permissions = false;
             mcp_elicitations = true }
         in
         List.map (fun f -> f config)
           [ granular_allows_sandbox_approval;
             granular_allows_rules;
             granular_allows_skill_approval;
             granular_allows_request_permissions;
             granular_allows_mcp_elicitations ]
         = [ true; false; true; false; true ])
     && granular_approval_config_new ~sandbox_approval:true
          ~rules:true
        = { sandbox_approval = true; rules = true;
            skill_approval = false; request_permissions = false;
            mcp_elicitations = false }
     && active_permission_profile_read_only
        = { profile_id = ":read-only"; extends = None }
     && List.map permission_profile_kind_to_string
          [ Profile_read_only; Profile_workspace_write;
            Profile_disabled ]
        = [ "read-only"; "workspace-write"; "disabled" ]
     (* fuzzy upstream unit-test arms *)
     && FuzzyMatching.fuzzy_match "hello" "hl"
        = Some ([ 0; 2 ], -99)
     && FuzzyMatching.fuzzy_match "\xc4\xb0stanbul" "is"
        = Some ([ 0; 1 ], -99)
     && FuzzyMatching.fuzzy_match "stra\xc3\x9fe" "strasse" = None
     && FuzzyMatching.fuzzy_match "abc" "abc"
        = Some ([ 0; 1; 2 ], -100)
     && FuzzyMatching.fuzzy_match "a-b-c" "abc"
        = Some ([ 0; 2; 4 ], -98)
     && FuzzyMatching.fuzzy_match "file_name" "file"
        = Some ([ 0; 1; 2; 3 ], -100)
     && FuzzyMatching.fuzzy_match "my_file_name" "file"
        = Some ([ 3; 4; 5; 6 ], 0)
     && FuzzyMatching.fuzzy_match "anything" ""
        = Some ([], 2147483647)
     && FuzzyMatching.fuzzy_match "" "" = Some ([], 2147483647)
     && FuzzyMatching.fuzzy_match "FooBar" "foO"
        = Some ([ 0; 1; 2 ], -100)
     && FuzzyMatching.fuzzy_match "\xce\x9f\xce\xa3"
          "\xce\x9f\xce\xa3"
        = Some ([ 0; 1 ], -100)
     && FuzzyMatching.fuzzy_match "\xce\x9f\xce\xa3"
          "\xce\xbf\xcf\x82"
        = Some ([ 0; 1 ], -100)
     && FuzzyMatching.fuzzy_match "\xce\xbf\xcf\x82" "\xcf\x83"
        = Some ([ 1 ], 0)
     && FuzzyMatching.fuzzy_match "\xc5\xbf" "s"
        = Some ([ 0 ], -100)
     && FuzzyMatching.fuzzy_match "\xc4\xb0" "i\xcc\x87"
        = Some ([ 0 ], -100)
     (* greedy scan, scoring, no-match *)
     && FuzzyMatching.fuzzy_match "hello" "llo"
        = Some ([ 2; 3; 4 ], 0)
     && FuzzyMatching.fuzzy_match "hello" "o" = Some ([ 4 ], 0)
     && FuzzyMatching.fuzzy_match "hello" "h" = Some ([ 0 ], -100)
     && FuzzyMatching.fuzzy_match "abc" "ac" = Some ([ 0; 2 ], -99)
     && FuzzyMatching.fuzzy_match "aab" "ab" = Some ([ 0; 2 ], -99)
     && FuzzyMatching.fuzzy_match "ba" "a" = Some ([ 1 ], 0)
     && FuzzyMatching.fuzzy_match "abc" "d" = None
     && FuzzyMatching.fuzzy_match "abc" "abcd" = None
     && FuzzyMatching.fuzzy_match "" "a" = None
     && FuzzyMatching.fuzzy_match "abc" "cba" = None
     (* fold_for_match *)
     && FuzzyMatching.fold_for_match "AbC" = "abc"
     && FuzzyMatching.fold_for_match "\xc4\xb0stanbul"
        = "i\xcc\x87stanbul"
     && FuzzyMatching.fold_for_match "stra\xc3\x9fe"
        = "stra\xc3\x9fe"
     && FuzzyMatching.fold_for_match "\xe1\xba\x9e" = "\xc3\x9f"
     && FuzzyMatching.fold_for_match "\xce\x9f\xce\xa3"
        = "\xce\xbf\xcf\x83"
     && FuzzyMatching.fold_for_match "\xce\xbf\xcf\x82"
        = "\xce\xbf\xcf\x83"
     && FuzzyMatching.fold_for_match "\xc5\xbf" = "s"
     && FuzzyMatching.fold_for_match "\xe2\x84\xaa" = "k"
     && FuzzyMatching.fold_for_match "" = "");
  (* Round 46: git-discovery + sleep-inhibitor exact pins.
     Previously one capacity pin and one acquire arm. *)
  check "git discovery exact root walk and sharing semantics"
    (let module G = GitDiscovery in
     let facts ~dirs ~exists ~dot_git_dirs =
       { G.is_dir = (fun path -> List.mem path dirs);
         G.path_exists = (fun path -> List.mem path exists);
         G.dot_git_is_dir =
           (fun path -> List.mem path dot_git_dirs) }
     in
     let nested =
       facts
         ~dirs:[ "/repo"; "/repo/sub"; "/repo/sub/deep" ]
         ~exists:
           [ "/repo/.git"; "/repo/.git/HEAD"; "/repo/sub/.git";
             "/repo/sub/.git/HEAD" ]
         ~dot_git_dirs:[ "/repo/.git"; "/repo/sub/.git" ]
     in
     let gitfile =
       facts ~dirs:[ "/repo"; "/repo/sub" ]
         ~exists:[ "/repo/.git" ] ~dot_git_dirs:[]
     in
     let headless_inner =
       facts
         ~dirs:[ "/repo"; "/repo/sub"; "/repo/sub/deep" ]
         ~exists:
           [ "/repo/.git"; "/repo/.git/HEAD"; "/repo/sub/.git" ]
         ~dot_git_dirs:[ "/repo/.git"; "/repo/sub/.git" ]
     in
     let at_root =
       facts ~dirs:[ "/" ] ~exists:[ "/.git"; "/.git/HEAD" ]
         ~dot_git_dirs:[ "/.git" ]
     in
     let relative =
       facts ~dirs:[ "a"; "a/b" ] ~exists:[ ".git" ]
         ~dot_git_dirs:[]
     in
     (* constants (3) *)
     G.max_concurrent_root_probes = 8
     && G.probe_thread_name = "codex-git-root"
     && G.spawn_failure_warning
        = "failed to start optional Git root probe"
     (* Path::pop table (10) *)
     && G.path_pop "/" = None
     && G.path_pop "" = None
     && G.path_pop "a" = Some ""
     && G.path_pop "a/" = Some ""
     && G.path_pop "/a" = Some "/"
     && G.path_pop "a/b" = Some "a"
     && G.path_pop "a//b" = Some "a"
     && G.path_pop "//a" = Some "/"
     && G.path_pop "a/b/" = Some "a"
     && G.path_pop "/repo/sub" = Some "/repo"
     (* join spelling (4) *)
     && G.path_join "" ".git" = ".git"
     && G.path_join "/" ".git" = "/.git"
     && G.path_join "/repo" ".git" = "/repo/.git"
     && G.path_join "/repo/" ".git" = "/repo/.git"
     (* get_git_repo_root / find_ancestor_git_entry (10) *)
     && G.get_git_repo_root nested "/repo/sub/deep"
        = Some "/repo/sub"
     && G.get_git_repo_root gitfile "/repo/sub" = Some "/repo"
     && G.find_ancestor_git_entry gitfile "/repo/sub"
        = Some ("/repo", "/repo/.git")
     && G.get_git_repo_root headless_inner "/repo/sub/deep"
        = Some "/repo"
     && G.get_git_repo_root nested "/repo/sub/deep/file.txt"
        = Some "/repo/sub"
     && G.get_git_repo_root at_root "/" = Some "/"
     && G.get_git_repo_root at_root "/file.txt" = Some "/"
     && G.get_git_repo_root
          (facts ~dirs:[ "/x" ] ~exists:[] ~dot_git_dirs:[])
          "/x"
        = None
     && G.get_git_repo_root relative "a/b" = Some ""
     && G.get_git_repo_root relative "file.txt" = Some ""
     (* capacity-2 sharing/cancellation scenario, mirroring
        root_discovery_shares_probes_across_callers_and_cancellation *)
     && (let discovery = G.git_root_discovery_new ~capacity:2 () in
         let started cwd =
           match G.discover_step discovery cwd with
           | G.Discover_started probe -> Some probe
           | _ -> None
         in
         let joined cwd =
           match G.discover_step discovery cwd with
           | G.Discover_joined probe -> Some probe
           | _ -> None
         in
         let first = started "/first" in
         let duplicate = joined "/first" in
         let second = started "/second" in
         match (first, duplicate, second) with
         | Some first, Some duplicate, Some second ->
             duplicate == first
             && first.G.probe_waiters = 2
             && G.in_flight_count discovery = 2
             && G.in_flight_cwds discovery = [ "/first"; "/second" ]
             && discovery.G.capacity_notifications = 2
             && G.discover_step discovery "/third"
                = G.Discover_wait_for_capacity
             && G.discover_step discovery "/first/cancelled"
                = G.Discover_wait_for_capacity
             && (G.discover_cancel first;
                 G.discover_cancel duplicate;
                 first.G.probe_waiters = 0)
             (* cancelling every waiter retains the entry and
                its capacity slot *)
             && G.discover_step discovery "/third"
                = G.Discover_wait_for_capacity
             (* the same cwd still joins at full capacity *)
             && (match joined "/first" with
                 | Some retry -> retry == first
                 | None -> false)
             && (match joined "/first" with
                 | Some follower -> follower == first
                 | None -> false)
             && first.G.probe_waiters = 2
             && discovery.G.capacity_notifications = 2
             && (G.probe_complete discovery first (Some "/first");
                 G.probe_await first = Some (Some "/first")
                 && G.in_flight_cwds discovery = [ "/second" ]
                 && discovery.G.capacity_notifications = 3)
             && (match started "/third" with
                 | Some third ->
                     G.probe_complete discovery second
                       (Some "/second");
                     G.probe_complete discovery third (Some "/third");
                     G.probe_await second = Some (Some "/second")
                     && G.probe_await third = Some (Some "/third")
                     && G.in_flight_count discovery = 0
                     && discovery.G.capacity_notifications = 6
                 | None -> false)
         | _ -> false)
     (* completed results are not cached: the finder runs
        again and its fresh answer wins *)
     && (let discovery = G.git_root_discovery_default () in
         let calls = ref 0 in
         let find_root _ =
           incr calls;
           if !calls = 1 then Some "/one" else Some "/two"
         in
         discovery.G.discovery_capacity = 8
         && G.discover_with_finder discovery find_root "/cwd"
            = `Completed (Some "/one")
         && G.discover_with_finder discovery find_root "/cwd"
            = `Completed (Some "/two")
         && !calls = 2
         && G.in_flight_count discovery = 0)
     (* spawn failure frees the entry, waiters resolve None,
        and a later discover starts fresh *)
     && (let discovery = G.git_root_discovery_new ~capacity:1 () in
         match G.discover_step discovery "/cwd" with
         | G.Discover_started probe ->
             G.probe_spawn_failed discovery probe
             = "failed to start optional Git root probe"
             && G.probe_await probe = Some None
             && G.in_flight_count discovery = 0
             && discovery.G.capacity_notifications = 2
             && (match G.discover_step discovery "/cwd" with
                 | G.Discover_started fresh -> fresh != probe
                 | _ -> false)
         | _ -> false)
     (* a saturated instance does not block another instance *)
     && (let saturated = G.git_root_discovery_new ~capacity:1 () in
         let available = G.git_root_discovery_default () in
         match G.discover_step saturated "/cwd" with
         | G.Discover_started blocked ->
             G.discover_with_finder available (fun _ -> None) "/cwd"
             = `Completed None
             && G.in_flight_count saturated = 1
             && (G.probe_complete saturated blocked (Some "/cwd");
                 G.probe_await blocked = Some (Some "/cwd"))
         | _ -> false)
     (* keys are not canonicalized; joined/wait outcomes do
        not run the finder; cancel floors at zero *)
     && (let discovery = G.git_root_discovery_new ~capacity:3 () in
         let calls = ref 0 in
         let find_root _ =
           incr calls;
           None
         in
         match
           ( G.discover_step discovery "/a/b",
             G.discover_step discovery "/a/./b",
             G.discover_step discovery "/a/b/" )
         with
         | ( G.Discover_started first,
             G.Discover_started second,
             G.Discover_started third ) ->
             first != second && second != third
             && G.in_flight_count discovery = 3
             && (match
                   G.discover_with_finder discovery find_root "/a/b"
                 with
                 | `Joined probe -> probe == first
                 | _ -> false)
             && G.discover_with_finder discovery find_root "/other"
                = `Wait_for_capacity
             && !calls = 0
             && (G.discover_cancel third;
                 G.discover_cancel third;
                 third.G.probe_waiters = 0
                 && G.in_flight_count discovery = 3)
         | _ -> false)
     (* zero capacity waits rather than starting *)
     && G.discover_step (G.git_root_discovery_new ~capacity:0 ()) "/x"
        = G.Discover_wait_for_capacity);

  check "sleep inhibitor exact backend semantics"
    (let module S = SleepInhibition in
     let module Home = Codex_config.Codex_config_home_directory in
     let warn message fields =
       { S.warning_message = message; S.warning_fields = fields }
     in
     let err kind message = { Home.kind; Home.message } in
     let not_found = err Home.Kind_not_found "missing program" in
     (* top-level toggle arms (5): upstream unit tests *)
     (let inhibitor = S.sleep_inhibitor_new true in
      S.set_turn_running inhibitor true = S.Effect_acquire
      && S.is_turn_running inhibitor
      && S.set_turn_running inhibitor true = S.Effect_acquire
      && S.set_turn_running inhibitor false = S.Effect_release
      && not (S.is_turn_running inhibitor)
      && S.set_turn_running inhibitor true = S.Effect_acquire
      && S.set_turn_running inhibitor false = S.Effect_release)
     && (let disabled = S.sleep_inhibitor_new false in
         S.set_turn_running disabled true = S.Effect_release
         && S.is_turn_running disabled
         && S.set_turn_running disabled false = S.Effect_release
         && not (S.is_turn_running disabled))
     && S.dummy_acquire () = ()
     && S.dummy_release () = ()
     (* constants and command construction (10) *)
     && S.assertion_reason = "Codex is running an active turn"
     && S.linux_app_id = "codex"
     && S.blocker_sleep_seconds = "2147483647"
     && S.linux_backend_to_string S.Backend_systemd_inhibit
        = "SystemdInhibit"
     && S.linux_backend_to_string S.Backend_gnome_session_inhibit
        = "GnomeSessionInhibit"
     && S.linux_backend_args S.Backend_systemd_inhibit
        = [ "--what=idle"; "--mode=block"; "--who"; "codex";
            "--why"; "Codex is running an active turn"; "--";
            "sleep"; "2147483647" ]
     && S.linux_backend_args S.Backend_gnome_session_inhibit
        = [ "--inhibit"; "idle"; "--reason";
            "Codex is running an active turn"; "sleep";
            "2147483647" ]
     && (let command =
           S.linux_spawn_command S.Backend_gnome_session_inhibit
         in
         command.S.command_program = "gnome-session-inhibit"
         && command.S.command_stdin_null
         && command.S.command_stdout_null
         && command.S.command_stderr_null
         && command.S.command_parent_death_signal = "SIGTERM")
     && S.linux_backend_order None
        = [ S.Backend_systemd_inhibit;
            S.Backend_gnome_session_inhibit ]
     && S.linux_backend_order (Some S.Backend_gnome_session_inhibit)
        = [ S.Backend_gnome_session_inhibit;
            S.Backend_systemd_inhibit ]
     (* pre-exec guard and child_exited (6) *)
     && S.linux_pre_exec_decision ~prctl_result:(Ok ())
          ~parent_pid:10 ~current_ppid:10
        = S.Pre_exec_ok
     && S.linux_pre_exec_decision ~prctl_result:(Ok ())
          ~parent_pid:10 ~current_ppid:1
        = S.Pre_exec_parent_died_raise_sigterm
     && S.linux_pre_exec_decision
          ~prctl_result:(Error not_found) ~parent_pid:10
          ~current_ppid:1
        = S.Pre_exec_prctl_failed not_found
     && S.child_exited (err Home.Kind_invalid_input "exited")
     && not (S.child_exited not_found)
     && not
          (S.child_exited
             (err Home.Kind_permission_denied "denied"))
     (* linux acquire: a running child is kept, no respawn *)
     && (let spawns = ref 0 in
         let facts =
           { S.spawn_backend =
               (fun _ ->
                 incr spawns;
                 Ok 99);
             S.try_wait = (fun _ -> Ok S.Child_running);
             S.kill_child = (fun _ -> Ok ());
             S.wait_child = (fun _ -> Ok ()) }
         in
         let inhibitor = S.linux_sleep_inhibitor_new () in
         inhibitor.S.linux_state <-
           S.Linux_active (S.Backend_systemd_inhibit, 7);
         S.linux_acquire facts inhibitor = []
         && !spawns = 0
         && inhibitor.S.linux_state
            = S.Linux_active (S.Backend_systemd_inhibit, 7))
     (* linux acquire: exited child falls back; NotFound spawn
        is silent, gnome success becomes preferred, and the
        old child is neither killed nor waited *)
     && (let log = ref [] in
         let facts =
           { S.spawn_backend =
               (fun backend ->
                 log := S.linux_backend_program backend :: !log;
                 match backend with
                 | S.Backend_systemd_inhibit -> Error not_found
                 | S.Backend_gnome_session_inhibit -> Ok 42);
             S.try_wait =
               (fun child ->
                 if child = 7 then
                   Ok (S.Child_exited "exit status: 1")
                 else Ok S.Child_running);
             S.kill_child =
               (fun child ->
                 log := ("kill" ^ string_of_int child) :: !log;
                 Ok ());
             S.wait_child =
               (fun child ->
                 log := ("wait" ^ string_of_int child) :: !log;
                 Ok ()) }
         in
         let inhibitor = S.linux_sleep_inhibitor_new () in
         inhibitor.S.linux_state <-
           S.Linux_active (S.Backend_systemd_inhibit, 7);
         S.linux_acquire facts inhibitor
         = [ warn
               "Linux sleep inhibitor backend exited \
                unexpectedly; attempting fallback"
               [ ("backend", "SystemdInhibit");
                 ("status", "exit status: 1") ] ]
         && List.rev !log
            = [ "systemd-inhibit"; "gnome-session-inhibit" ]
         && inhibitor.S.linux_state
            = S.Linux_active (S.Backend_gnome_session_inhibit, 42)
         && inhibitor.S.linux_preferred_backend
            = Some S.Backend_gnome_session_inhibit
         && not inhibitor.S.linux_missing_backend_logged)
     (* linux acquire: unqueryable child restarts with the
        query warning, systemd success wins *)
     && (let facts =
           { S.spawn_backend = (fun _ -> Ok 5);
             S.try_wait =
               (fun child ->
                 if child = 7 then
                   Error (err Home.Kind_other "wait failed")
                 else Ok S.Child_running);
             S.kill_child = (fun _ -> Ok ());
             S.wait_child = (fun _ -> Ok ()) }
         in
         let inhibitor = S.linux_sleep_inhibitor_new () in
         inhibitor.S.linux_state <-
           S.Linux_active (S.Backend_gnome_session_inhibit, 7);
         inhibitor.S.linux_preferred_backend <-
           Some S.Backend_gnome_session_inhibit;
         S.linux_acquire facts inhibitor
         = [ warn
               "Failed to query Linux sleep inhibitor backend \
                status; attempting restart"
               [ ("backend", "GnomeSessionInhibit");
                 ("reason", "wait failed") ] ]
         && inhibitor.S.linux_state
            = S.Linux_active (S.Backend_gnome_session_inhibit, 5))
     (* linux acquire: immediate exit on both backends logs
        per backend plus unavailable once; the latch then
        silences a NotFound sweep, and success clears it *)
     && (let mode = ref `Exit in
         let facts =
           { S.spawn_backend =
               (fun _ ->
                 match !mode with
                 | `Exit -> Ok 3
                 | `Missing -> Error not_found
                 | `Run -> Ok 8);
             S.try_wait =
               (fun _ ->
                 match !mode with
                 | `Run -> Ok S.Child_running
                 | _ -> Ok (S.Child_exited "exit status: 2"));
             S.kill_child = (fun _ -> Ok ());
             S.wait_child = (fun _ -> Ok ()) }
         in
         let inhibitor = S.linux_sleep_inhibitor_new () in
         S.linux_acquire facts inhibitor
         = [ warn "Linux sleep inhibitor backend exited immediately"
               [ ("backend", "SystemdInhibit");
                 ("status", "exit status: 2") ];
             warn "Linux sleep inhibitor backend exited immediately"
               [ ("backend", "GnomeSessionInhibit");
                 ("status", "exit status: 2") ];
             warn "No Linux sleep inhibitor backend is available" [] ]
         && inhibitor.S.linux_missing_backend_logged
         && inhibitor.S.linux_state = S.Linux_inactive
         && (mode := `Missing;
             S.linux_acquire facts inhibitor = []
             && inhibitor.S.linux_missing_backend_logged)
         && (mode := `Run;
             S.linux_acquire facts inhibitor = []
             && not inhibitor.S.linux_missing_backend_logged
             && inhibitor.S.linux_preferred_backend
                = Some S.Backend_systemd_inhibit))
     (* linux acquire: non-NotFound spawn error logs its
        reason; the next backend still wins *)
     && (let facts =
           { S.spawn_backend =
               (fun backend ->
                 match backend with
                 | S.Backend_systemd_inhibit ->
                     Error
                       (err Home.Kind_permission_denied
                          "permission denied")
                 | S.Backend_gnome_session_inhibit -> Ok 11);
             S.try_wait = (fun _ -> Ok S.Child_running);
             S.kill_child = (fun _ -> Ok ());
             S.wait_child = (fun _ -> Ok ()) }
         in
         let inhibitor = S.linux_sleep_inhibitor_new () in
         S.linux_acquire facts inhibitor
         = [ warn "Failed to start Linux sleep inhibitor backend"
               [ ("backend", "SystemdInhibit");
                 ("reason", "permission denied") ] ]
         && inhibitor.S.linux_state
            = S.Linux_active (S.Backend_gnome_session_inhibit, 11))
     (* linux acquire: probe error after spawn kills then
        waits in order; InvalidInput kill is silent, other
        wait errors log *)
     && (let log = ref [] in
         let facts =
           { S.spawn_backend =
               (fun backend ->
                 match backend with
                 | S.Backend_systemd_inhibit -> Ok 21
                 | S.Backend_gnome_session_inhibit -> Ok 22);
             S.try_wait =
               (fun child ->
                 if child = 21 then
                   Error (err Home.Kind_other "probe failed")
                 else Ok S.Child_running);
             S.kill_child =
               (fun child ->
                 log := ("kill" ^ string_of_int child) :: !log;
                 Error (err Home.Kind_invalid_input "exited"));
             S.wait_child =
               (fun child ->
                 log := ("wait" ^ string_of_int child) :: !log;
                 Error (err Home.Kind_other "reap failed")) }
         in
         let inhibitor = S.linux_sleep_inhibitor_new () in
         S.linux_acquire facts inhibitor
         = [ warn
               "Failed to query Linux sleep inhibitor backend \
                status after spawn"
               [ ("backend", "SystemdInhibit");
                 ("reason", "probe failed") ];
             warn
               "Failed to reap Linux sleep inhibitor backend \
                after status probe failure"
               [ ("backend", "SystemdInhibit");
                 ("reason", "reap failed") ] ]
         && List.rev !log = [ "kill21"; "wait21" ]
         && inhibitor.S.linux_state
            = S.Linux_active (S.Backend_gnome_session_inhibit, 22))
     (* linux acquire: with the missing-backend latch set,
        the after-spawn probe warning is suppressed but the
        kill-failure warning still logs (ungated upstream) *)
     && (let facts =
           { S.spawn_backend =
               (fun backend ->
                 match backend with
                 | S.Backend_systemd_inhibit -> Ok 31
                 | S.Backend_gnome_session_inhibit ->
                     Error not_found);
             S.try_wait =
               (fun _ -> Error (err Home.Kind_other "probe failed"));
             S.kill_child =
               (fun _ -> Error (err Home.Kind_other "kill failed"));
             S.wait_child =
               (fun _ ->
                 Error (err Home.Kind_invalid_input "exited")) }
         in
         let inhibitor = S.linux_sleep_inhibitor_new () in
         inhibitor.S.linux_missing_backend_logged <- true;
         S.linux_acquire facts inhibitor
         = [ warn
               "Failed to stop Linux sleep inhibitor backend \
                after status probe failure"
               [ ("backend", "SystemdInhibit");
                 ("reason", "kill failed") ] ]
         && inhibitor.S.linux_state = S.Linux_inactive
         && inhibitor.S.linux_missing_backend_logged)
     (* linux release/drop: kill then wait, both failures log
        in order; inactive and already-exited are silent *)
     && (let log = ref [] in
         let facts =
           { S.spawn_backend = (fun _ -> Ok 1);
             S.try_wait = (fun _ -> Ok S.Child_running);
             S.kill_child =
               (fun child ->
                 log := ("kill" ^ string_of_int child) :: !log;
                 Error (err Home.Kind_other "kill failed"));
             S.wait_child =
               (fun child ->
                 log := ("wait" ^ string_of_int child) :: !log;
                 Error (err Home.Kind_other "wait failed")) }
         in
         let inhibitor = S.linux_sleep_inhibitor_new () in
         S.linux_release facts inhibitor = []
         && !log = []
         && (inhibitor.S.linux_state <-
               S.Linux_active (S.Backend_systemd_inhibit, 9);
             S.linux_drop facts inhibitor
             = [ warn "Failed to stop Linux sleep inhibitor backend"
                   [ ("backend", "SystemdInhibit");
                     ("reason", "kill failed") ];
                 warn "Failed to reap Linux sleep inhibitor backend"
                   [ ("backend", "SystemdInhibit");
                     ("reason", "wait failed") ] ]
             && List.rev !log = [ "kill9"; "wait9" ]
             && inhibitor.S.linux_state = S.Linux_inactive))
     && (let facts =
           { S.spawn_backend = (fun _ -> Ok 1);
             S.try_wait = (fun _ -> Ok S.Child_running);
             S.kill_child =
               (fun _ ->
                 Error (err Home.Kind_invalid_input "exited"));
             S.wait_child =
               (fun _ ->
                 Error (err Home.Kind_invalid_input "exited")) }
         in
         let inhibitor = S.linux_sleep_inhibitor_new () in
         inhibitor.S.linux_state <-
           S.Linux_active (S.Backend_gnome_session_inhibit, 4);
         S.linux_release facts inhibitor = []
         && inhibitor.S.linux_state = S.Linux_inactive)
     (* macos assertion lifecycle *)
     && S.iokit_return_success = 0
     && S.iopm_assertion_level_off = 0
     && S.iopm_assertion_level_on = 255
     && S.assertion_type_prevent_user_idle_system_sleep
        = "PreventUserIdleSystemSleep"
     && (let creates = ref [] in
         let releases = ref [] in
         let create assertion_type level reason =
           creates := (assertion_type, level, reason) :: !creates;
           Ok 7
         in
         let inhibitor = S.macos_sleep_inhibitor_new () in
         S.macos_acquire create inhibitor = []
         && S.macos_acquire create inhibitor = []
         && !creates
            = [ ( "PreventUserIdleSystemSleep", 255,
                  "Codex is running an active turn" ) ]
         && S.macos_release
              (fun id ->
                releases := id :: !releases;
                0)
              inhibitor
            = []
         && !releases = [ 7 ]
         && S.macos_release
              (fun id ->
                releases := id :: !releases;
                0)
              inhibitor
            = []
         && !releases = [ 7 ])
     && (let attempts = ref 0 in
         let create _ _ _ =
           incr attempts;
           if !attempts = 1 then Error (-536870212) else Ok 3
         in
         let inhibitor = S.macos_sleep_inhibitor_new () in
         S.macos_acquire create inhibitor
         = [ warn "Failed to create macOS sleep-prevention assertion"
               [ ("iokit_error", "-536870212") ] ]
         && inhibitor.S.macos_assertion_id = None
         && S.macos_acquire create inhibitor = []
         && inhibitor.S.macos_assertion_id = Some 3
         && S.macos_release (fun _ -> 5) inhibitor
         = [ warn "Failed to release macOS sleep-prevention assertion"
               [ ("iokit_error", "5") ] ]
         && inhibitor.S.macos_assertion_id = None)
     (* windows power request lifecycle *)
     && S.power_request_context_version = 0
     && S.power_request_context_simple_string = 1
     && S.power_request_system_required
        = "PowerRequestSystemRequired"
     && S.encode_wide_reason "" = [ 0 ]
     && S.encode_wide_reason "ab" = [ 97; 98; 0 ]
     && S.encode_wide_reason "\xc3\xa9" = [ 0xe9; 0 ]
     && S.encode_wide_reason "\xf0\x9f\x98\x80"
        = [ 0xd83d; 0xde00; 0 ]
     && (let log = ref [] in
         let facts =
           { S.power_create_request =
               (fun ~version ~flags ~wide_reason ->
                 log :=
                   ("create:" ^ string_of_int version ^ ":"
                   ^ string_of_int flags ^ ":"
                   ^ string_of_int (List.length wide_reason))
                   :: !log;
                 Some 9);
             S.power_set_request =
               (fun handle request_type ->
                 log :=
                   ("set:" ^ string_of_int handle ^ ":"
                   ^ request_type)
                   :: !log;
                 true);
             S.power_clear_request =
               (fun handle request_type ->
                 log :=
                   ("clear:" ^ string_of_int handle ^ ":"
                   ^ request_type)
                   :: !log;
                 true);
             S.close_handle =
               (fun handle ->
                 log := ("close:" ^ string_of_int handle) :: !log;
                 true);
             S.last_os_error = (fun () -> "unused") }
         in
         let inhibitor = S.windows_sleep_inhibitor_new () in
         S.windows_acquire facts inhibitor = []
         && S.windows_acquire facts inhibitor = []
         && S.windows_release facts inhibitor = []
         && S.windows_release facts inhibitor = []
         && List.rev !log
            = [ "create:0:1:32";
                "set:9:PowerRequestSystemRequired";
                "clear:9:PowerRequestSystemRequired"; "close:9" ])
     && (let make_facts handle set_result log =
           { S.power_create_request = (fun ~version:_ ~flags:_ ~wide_reason:_ -> handle);
             S.power_set_request = (fun _ _ -> set_result);
             S.power_clear_request = (fun _ _ -> false);
             S.close_handle =
               (fun closed ->
                 log := closed :: !log;
                 false);
             S.last_os_error = (fun () -> "os error 5") }
         in
         let log = ref [] in
         let inhibitor = S.windows_sleep_inhibitor_new () in
         S.windows_acquire (make_facts None true log) inhibitor
         = [ warn "Failed to acquire Windows sleep-prevention request"
               [ ("reason", "PowerCreateRequest failed: os error 5") ] ]
         && S.windows_acquire (make_facts (Some (-1)) true log)
              inhibitor
            = [ warn
                  "Failed to acquire Windows sleep-prevention request"
                  [ ( "reason",
                      "PowerCreateRequest failed: os error 5" ) ] ]
         && !log = []
         && S.windows_acquire (make_facts (Some 12) false log)
              inhibitor
            = [ warn
                  "Failed to acquire Windows sleep-prevention request"
                  [ ("reason", "PowerSetRequest failed: os error 5") ] ]
         && !log = [ 12 ]
         && inhibitor.S.windows_request_handle = None
         && S.windows_acquire (make_facts (Some 13) true log)
              inhibitor
            = []
         && S.windows_release (make_facts None true log) inhibitor
            = [ warn
                  "Failed to clear Windows sleep-prevention request"
                  [ ("reason", "os error 5") ];
                warn
                  "Failed to close Windows sleep-prevention request \
                   handle"
                  [ ("reason", "os error 5") ] ]
         && !log = [ 13; 12 ]
         && inhibitor.S.windows_request_handle = None));


  (* Round 47: head-tail buffer budgets/push_buffer matrix,
     background-command flags, blocking LRU core + runtime
     gate, SHA-1 padding boundaries, elapsed arms and OSS
     readiness order/kinds, exact against utils/head-tail-
     buffer, utils/process, utils/cache, utils/elapsed and
     utils/oss. *)
  check "head-tail budgets push-buffer + background command exact"
    (let module B = CappedBuffer in
     let mk max chunks =
       let buffer = B.capped_buffer_new max in
       List.iter (B.push_chunk buffer) chunks;
       buffer
     in
     let state buffer =
       ( B.buffer_to_bytes buffer,
         B.retained_bytes buffer,
         B.omitted_bytes buffer,
         B.total_bytes buffer )
     in
     B.head_budget (B.capped_buffer_new 7) = 3
     && B.tail_budget (B.capped_buffer_new 7) = 4
     && B.head_budget (B.capped_buffer_new 0) = 0
     && B.tail_budget (B.capped_buffer_new 0) = 0
     && B.head_budget (B.capped_buffer_new 1) = 0
     && B.tail_budget (B.capped_buffer_new 1) = 1
     && B.head_budget (B.capped_buffer_new 2) = 1
     && B.tail_budget (B.capped_buffer_new 2) = 1
     && state (mk 7 [ "0123456789" ]) = ("0126789", 7, 3, 10)
     && B.buffer_to_bytes_with_omission_marker
          (mk 7 [ "0123456789" ])
        = "012\n... 3 bytes omitted ...\n6789"
     && B.capped_buffer_equal (mk 7 [ "0123456789" ])
          (mk 7 [ "012"; "3456"; "789" ])
     && state (mk 2 [ "abc" ]) = ("ac", 2, 1, 3)
     && state (mk 3 [ "abcde" ]) = ("ade", 3, 2, 5)
     && B.buffer_to_bytes_with_omission_marker (mk 0 [ "abc" ])
        = "\n... 3 bytes omitted ...\n"
     && B.buffer_to_bytes_with_omission_marker (mk 1 [ "abc" ])
        = "\n... 2 bytes omitted ...\nc"
     && state (mk 10 [ ""; "ab"; "" ]) = ("ab", 2, 0, 2)
     && B.buffer_to_bytes_with_omission_marker (mk 10 [ "ab" ])
        = "ab"
     && B.format_output_omission_marker 0
        = "... 0 bytes omitted ..."
     && B.format_output_omission_marker 1
        = "... 1 bytes omitted ..."
     && B.format_output_omission_marker 123456
        = "... 123456 bytes omitted ..."
     && B.capped_buffer_debug (mk 10 [ "hi" ])
        = "HeadTailBuffer { head: [104, 105], tail: [], \
           omitted_bytes: 0 }"
     && (let dest = mk 10 [] in
         B.push_buffer dest (mk 10 [ "0123456789ab" ]);
         state dest = ("01234789ab", 10, 2, 12))
     && (let dest = mk 10 [ "012" ] in
         B.push_buffer dest (mk 10 [ "abcde" ]);
         state dest = ("012abcde", 8, 0, 8))
     && (let dest = mk 10 [ "0123" ] in
         B.push_buffer dest (mk 10 [ "abcde" ]);
         state dest = ("0123abcde", 9, 0, 9))
     && (let dest = mk 10 [ "0123456" ] in
         B.push_buffer dest (mk 10 [ "abcde" ]);
         state dest = ("01234abcde", 10, 2, 12))
     && (let dest = mk 10 [ "0123456789" ] in
         B.push_buffer dest (mk 10 [ "ABCDEFGHIJ" ]);
         state dest = ("01234FGHIJ", 10, 10, 20))
     && (let dest = mk 10 [ "0123456789ab" ] in
         B.push_buffer dest (mk 10 [ "ABCDEFGHIJKL" ]);
         state dest = ("01234HIJKL", 10, 14, 24))
     && (let dest = mk 10 [ "0123456789" ] in
         B.push_buffer dest (mk 10 [ "ab" ]);
         state dest = ("01234789ab", 10, 2, 12))
     && (let dest = mk 1 [ "a" ] in
         B.push_buffer dest (mk 1 [ "bc" ]);
         state dest = ("c", 1, 2, 3))
     && (let dest = mk 0 [ "a" ] in
         B.push_buffer dest (mk 0 [ "bc" ]);
         state dest = ("", 0, 3, 3))
     && B.create_no_window_flag = 134217728
     && B.background_command_decision true "git"
        = { B.command_program = "git";
            B.command_creation_flags = Some 134217728 }
     && B.background_command_decision false "git"
        = { B.command_program = "git";
            B.command_creation_flags = None }
     && (B.background_command_decision true "").B.command_program
        = ""
     && B.retain_create_no_window 0x10 = 0x08000010
     && B.retain_create_no_window B.create_no_window_flag
        = B.create_no_window_flag
     && B.retain_create_no_window 0 = B.create_no_window_flag);
  check "blocking lru sha1 elapsed oss exact"
    (let module C = BlockingCache in
     let err kind message = HomeDir.io_error kind message in
     let err_shape result =
       match result with
       | Ok () -> ("Ok", "")
       | Error e ->
           (HomeDir.io_error_kind_to_string e.HomeDir.kind,
            e.HomeDir.message)
     in
     (let cache = C.lru_new 2 in
      C.lru_put cache "a" 1 = None
      && C.lru_put cache "b" 2 = None
      && C.lru_peek cache "a" = Some 1
      && C.lru_iter cache = [ ("b", 2); ("a", 1) ]
      && C.lru_get cache "a" = Some 1
      && C.lru_iter cache = [ ("a", 1); ("b", 2) ]
      && C.lru_put cache "c" 3 = None
      && not (C.lru_contains cache "b")
      && C.lru_len cache = 2
      && C.lru_cap cache = Some 2
      && C.lru_put cache "a" 10 = Some 1
      && C.lru_iter cache = [ ("a", 10); ("c", 3) ]
      && C.lru_pop cache "c" = Some 3
      && C.lru_pop cache "c" = None
      && (C.lru_clear cache;
          C.lru_is_empty cache && C.lru_len cache = 0))
     && (let cache = C.lru_unbounded () in
         List.iter
           (fun n -> ignore (C.lru_put cache n n))
           [ 1; 2; 3; 4; 5 ];
         C.lru_cap cache = None && C.lru_len cache = 5)
     && (let cache = C.lru_new 1 in
         ignore (C.lru_put cache "a" 1);
         ignore (C.lru_put cache "b" 2);
         C.lru_iter cache = [ ("b", 2) ])
     && C.blocking_lru_try_with_capacity 0 = None
     && (match C.blocking_lru_try_with_capacity 1 with
         | Some cache -> C.blocking_insert cache "a" 1 = None
         | None -> false)
     && (let cache = C.blocking_lru_new 2 in
         C.blocking_insert cache "a" 1 = None
         && C.blocking_insert cache "a" 2 = Some 1
         && C.blocking_remove cache "a" = Some 2
         && C.blocking_remove cache "a" = None
         && C.blocking_lock cache <> None
         && (ignore (C.blocking_insert cache "b" 3);
             C.blocking_clear cache;
             C.blocking_get cache "b" = None))
     && (let cache = C.blocking_lru_new 1 in
         let calls = ref 0 in
         let factory () =
           incr calls;
           !calls
         in
         C.blocking_get_or_insert_with cache "a" factory = 1
         && C.blocking_get_or_insert_with cache "a" factory = 1
         && !calls = 1
         && (ignore (C.blocking_insert cache "b" 9);
             C.blocking_get_or_insert_with cache "a" factory = 2
             && !calls = 2))
     && (let cache = C.blocking_lru_new 2 in
         let calls = ref 0 in
         let factory () =
           incr calls;
           if !calls = 1 then Error "nope" else Ok 7
         in
         C.blocking_get_or_try_insert_with cache "a" factory
         = Error "nope"
         && C.blocking_get cache "a" = None
         && C.blocking_get_or_try_insert_with cache "a" factory
            = Ok 7
         && C.blocking_get_or_try_insert_with cache "a" factory
            = Ok 7
         && !calls = 2)
     && (let cache = C.blocking_lru_with_runtime 2 false in
         let calls = ref 0 in
         C.blocking_insert cache "a" 1 = None
         && C.blocking_remove cache "a" = None
         && C.blocking_lock cache = None
         && C.blocking_get_or_insert_with cache "a" (fun () ->
                incr calls;
                !calls)
            = 1
         && C.blocking_get_or_insert_with cache "a" (fun () ->
                incr calls;
                !calls)
            = 2
         && C.blocking_get_or_try_insert_with cache "a"
              (fun () -> Error "x")
            = Error "x"
         && C.blocking_with_mut cache (fun inner ->
                ignore (C.lru_put inner "tmp" 3);
                C.lru_get inner "tmp")
            = Some 3
         && C.blocking_with_mut cache (fun inner ->
                C.lru_get inner "tmp")
            = None
         && C.blocking_get cache "tmp" = None)
     && (let cache = C.blocking_lru_new 2 in
         let calls = ref 0 in
         C.blocking_get_or_init cache "k" (fun () ->
             incr calls;
             5)
         = 5
         && C.blocking_get_or_init cache "k" (fun () ->
                incr calls;
                6)
            = 5
         && !calls = 1)
     && (let cache = C.blocking_lru_with_runtime 2 false in
         let calls = ref 0 in
         ignore
           (C.blocking_get_or_init cache "k" (fun () ->
                incr calls;
                5));
         ignore
           (C.blocking_get_or_init cache "k" (fun () ->
                incr calls;
                5));
         !calls = 2)
     && C.get_or_init_eviction_trace ()
        = (3, 3, 5, None, 7, 7,
           [ ("busy", Some 7); ("other", Some 5) ])
     && C.sha1_hex (String.make 55 'a')
        = "c1c8bbdc22796e28c0e15163d20899b65621d65a"
     && C.sha1_hex (String.make 56 'a')
        = "c2db330f6083854c99d4b5bfb6e8f29f201be699"
     && C.sha1_hex (String.make 64 'a')
        = "0098ba824b5c16427bd7a1122a5a442a25ec644d"
     && C.sha1_hex (String.make 119 'a')
        = "ee971065aaa017e0632a8ca6c77bb3bf8b1dfc56"
     && C.sha1_hex (String.make 1000 'a')
        = "291e9a6c66994949b57ba5e650361e98fc36b1ba"
     && C.sha1_hex
          "abcdbcdecdefdefgefghfghighijhijkijkljklmklmnlmnomnopnopq"
        = "84983e441c3bd26ebaae4aa1f95129e5e54670f1"
     && String.length (C.sha1_digest "abc") = 20
     && Char.code (C.sha1_digest "abc").[0] = 0xa9
     && C.format_elapsed_millis 999L = "999ms"
     && C.format_elapsed_millis 1000L = "1.00s"
     && C.format_elapsed_millis 1005L = "1.00s"
     && C.format_elapsed_millis 1015L = "1.01s"
     && C.format_elapsed_millis 1025L = "1.02s"
     && C.format_elapsed_millis 59_995L = "59.99s"
     && C.format_elapsed_millis 119_999L = "1m 59s"
     && C.format_elapsed_millis 3_600_000L = "60m 00s"
     && C.format_elapsed_millis (-5L) = "-5ms"
     && C.format_duration_secs_nanos 0L 999_999 = "0ms"
     && C.format_duration_secs_nanos 1L 999_999_999 = "2.00s"
     && C.format_duration_secs_nanos 90L 500_000_000 = "1m 30s"
     && C.lmstudio_oss_provider_id = "lmstudio"
     && C.ollama_oss_provider_id = "ollama"
     && C.get_default_model_for_oss_provider "lmstudio"
        = Some "openai/gpt-oss-20b"
     && C.get_default_model_for_oss_provider "ollama"
        = Some "gpt-oss:20b"
     && C.get_default_model_for_oss_provider "LMStudio" = None
     && C.get_default_model_for_oss_provider "" = None
     && (let log = ref [] in
         let ops =
           { C.lmstudio_ensure_ready =
               (fun model url ->
                 log :=
                   ("lm:" ^ Option.value model ~default:"-"
                   ^ "@" ^ url)
                   :: !log;
                 Ok ());
             C.ollama_connect =
               (fun url ->
                 log := ("connect:" ^ url) :: !log;
                 Ok "client-1");
             C.ollama_ensure_responses_supported =
               (fun client ->
                 log := ("responses:" ^ client) :: !log;
                 Ok ());
             C.ollama_ensure_ready =
               (fun model client ->
                 log :=
                   ("ollama:"
                   ^ Option.value model ~default:"-"
                   ^ "@" ^ client)
                   :: !log;
                 Ok ()) }
         in
         let present =
           { C.oss_provider_present = true;
             C.oss_base_url = Some "http://localhost:11434" }
         in
         err_shape
           (C.ensure_oss_provider_ready ops "ollama" present
              (Some "gpt-oss:20b"))
         = ("Ok", "")
         && List.rev !log
            = [ "connect:http://localhost:11434";
                "responses:client-1";
                "ollama:gpt-oss:20b@client-1" ]
         && (log := [];
             err_shape
               (C.ensure_oss_provider_ready ops "lmstudio" present
                  None)
             = ("Ok", "")
             && List.rev !log
                = [ "lm:-@http://localhost:11434" ])
         && (log := [];
             err_shape
               (C.ensure_oss_provider_ready ops "unknown"
                  { C.oss_provider_present = false;
                    C.oss_base_url = None }
                  None)
             = ("Ok", "")
             && !log = []))
     && (let ops =
           { C.lmstudio_ensure_ready = (fun _ _ -> Ok ());
             C.ollama_connect = (fun _ -> Ok "c");
             C.ollama_ensure_responses_supported = (fun _ -> Ok ());
             C.ollama_ensure_ready = (fun _ _ -> Ok ()) }
         in
         let missing =
           { C.oss_provider_present = false; C.oss_base_url = None }
         in
         let no_url =
           { C.oss_provider_present = true; C.oss_base_url = None }
         in
         err_shape
           (C.ensure_oss_provider_ready ops "ollama" missing None)
         = ("NotFound", "Built-in provider ollama not found")
         && err_shape
              (C.ensure_oss_provider_ready ops "lmstudio" missing
                 None)
            = ( "Other",
                "OSS setup failed: Built-in provider lmstudio not \
                 found" )
         && err_shape
              (C.ensure_oss_provider_ready ops "ollama" no_url None)
            = ("InvalidData", "oss provider must have a base_url")
         && err_shape
              (C.ensure_oss_provider_ready ops "lmstudio" no_url
                 None)
            = ( "Other",
                "OSS setup failed: oss provider must have a \
                 base_url" ))
     && (let present =
           { C.oss_provider_present = true;
             C.oss_base_url = Some "http://x" }
         in
         let base_ops =
           { C.lmstudio_ensure_ready =
               (fun _ _ ->
                 Error (err HomeDir.Kind_other "lm down"));
             C.ollama_connect =
               (fun _ ->
                 Error
                   (err HomeDir.Kind_permission_denied "denied"));
             C.ollama_ensure_responses_supported = (fun _ -> Ok ());
             C.ollama_ensure_ready = (fun _ _ -> Ok ()) }
         in
         err_shape
           (C.ensure_oss_provider_ready base_ops "ollama" present
              None)
         = ("PermissionDenied", "denied")
         && err_shape
              (C.ensure_oss_provider_ready base_ops "lmstudio"
                 present None)
            = ("Other", "OSS setup failed: lm down")
         && err_shape
              (C.ensure_oss_provider_ready
                 { base_ops with
                   C.ollama_connect = (fun _ -> Ok "c");
                   C.ollama_ensure_responses_supported =
                     (fun _ ->
                       Error (err HomeDir.Kind_other "old version")) }
                 "ollama" present None)
            = ("Other", "old version")
         && err_shape
              (C.ensure_oss_provider_ready
                 { base_ops with
                   C.ollama_connect = (fun _ -> Ok "c");
                   C.ollama_ensure_ready =
                     (fun _ _ ->
                       Error (err HomeDir.Kind_other "pull failed")) }
                 "ollama" present None)
            = ("Other", "OSS setup failed: pull failed")));


  (* Round 48: json-to-toml conversion arms, json-equality
     exact-decimal / repeated-key / depth-limit semantics,
     redacted-string and cached-string wrapper bodies, exact
     against utils/json-to-toml, utils/json-equality (incl.
     its unit tests), utils/redacted-string and
     utils/cached-str (incl. its unit tests). *)
  check "json-to-toml + json-equality exact"
    (let module J = JsonValues in
     let num s = J.json_to_toml (J.Json_number s) in
     let eq a b = J.json_equivalent a b && J.json_equivalent b a in
     let neq a b =
       not (J.json_equivalent a b) && not (J.json_equivalent b a)
     in
     let repeat n s =
       let buf = Buffer.create (n * String.length s) in
       for _ = 1 to n do
         Buffer.add_string buf s
       done;
       Buffer.contents buf
     in
     J.json_to_toml J.Json_null = T.String ""
     && J.json_to_toml (J.Json_bool true) = T.Boolean true
     && J.json_to_toml (J.Json_bool false) = T.Boolean false
     && J.json_to_toml (J.Json_string "s") = T.String "s"
     && num "123" = T.Integer 123L
     && num "9223372036854775807" = T.Integer Int64.max_int
     && num "-9223372036854775808" = T.Integer Int64.min_int
     && num "9223372036854775808" = T.Float 9223372036854775808.
     && num "18446744073709551615"
        = T.Float 18446744073709551616.
     && num "-0" = T.Integer 0L
     && (match num "-0.0" with
         | T.Float f -> f = 0. && 1. /. f = neg_infinity
         | _ -> false)
     && num "1.0" = T.Float 1.
     && num "1e2" = T.Float 100.
     && num "1.25" = T.Float 1.25
     && J.json_to_toml
          (J.Json_array [ J.Json_bool true; J.Json_number "1" ])
        = T.Array [ T.Boolean true; T.Integer 1L ]
     && J.json_to_toml (J.Json_array []) = T.Array []
     && J.json_to_toml (J.Json_object []) = T.Table []
     && J.json_to_toml
          (J.Json_object
             [ ( "outer",
                 J.Json_object [ ("inner", J.Json_number "2") ] )
             ])
        = T.Table
            [ ("outer", T.Table [ ("inner", T.Integer 2L) ]) ]
     && J.json_to_toml
          (J.Json_object
             [ ("a", J.Json_number "1");
               ("b", J.Json_number "2");
               ("a", J.Json_number "3") ])
        = T.Table [ ("a", T.Integer 3L); ("b", T.Integer 2L) ]
     && J.json_to_toml
          (J.Json_array [ J.Json_null; J.Json_null ])
        = T.Array [ T.String ""; T.String "" ]
     && eq
          {|{"id":1,"a":[{"s":"\"],{","t":[[]]},{}],"b":{"\u006b":"x"},"c":null}|}
          {|{ "id":1.0,"c":null,"b":{"k":"\u0078"},"\u0061":[{"t":[ [] ],"s":"\"],{"},{}] }|}
     && eq
          (repeat 60 {|{"first":true,"v":|} ^ "[1,2]"
           ^ repeat 60 "}")
          (repeat 60 {|{"v":|} ^ "[1,2]"
           ^ repeat 60 {|,"first":true}|})
     && (let deep = repeat 1000 "[" ^ "0" ^ repeat 1000 "]" in
         eq ("[" ^ deep ^ "]") ("[ " ^ deep ^ "]")
         && neq deep (repeat 1000 "[" ^ "0.0" ^ repeat 1000 "]"))
     && eq (repeat 63 "[" ^ "0" ^ repeat 63 "]")
          (repeat 63 "[" ^ "0.0" ^ repeat 63 "]")
     && neq (repeat 64 "[" ^ "0" ^ repeat 64 "]")
          (repeat 64 "[" ^ "0.0" ^ repeat 64 "]")
     && eq (repeat 64 "[" ^ "0" ^ repeat 64 "]")
          (repeat 64 "[" ^ " 0" ^ repeat 64 "]")
     && neq (repeat 65 "[" ^ "0" ^ repeat 65 "]")
          (repeat 64 "[" ^ "[ 0]" ^ repeat 64 "]")
     && eq (repeat 10 "[" ^ "0" ^ repeat 10 "]")
          (repeat 10 "[ " ^ "0" ^ repeat 10 " ]")
     && List.for_all
          (fun (a, b) -> neq a b)
          [ ("9007199254740993", "9007199254740992");
            ("[1.00000000000000001]", "[1]");
            ("1.25000000000000001", "1.25");
            ("1e-500", "0");
            ("-0", "0");
            ("-0.0", "0");
            ("[-0e3]", "[0]");
            ("10e9223372036854775807", "1");
            ("-1.0", "1");
            ({|"1.0"|}, "1");
            ("[2,1]", "[1,2]");
            ("[1]", "[1,2]");
            ({|"a b"|}, {|"ab"|});
            ({|{"a":2,"a":1}|}, {|{"a":1}|});
            ( {|{"a":1,"b":0}|},
              {|{"b":0,"\u0061":2,"a":1}|} );
            ({|{"a":1,"b":0}|}, {|{"b":0,"c":1}|});
            ({|{"a":[],"b":{}}|}, {|{"b":[],"a":{}}|}) ]
     && eq
          ("[" ^ repeat 2000 {|{"a":1,"b":2},|} ^ "1]")
          ("[" ^ repeat 2000 {|{"b":2,"a":1},|} ^ "1.0]")
     && (let fields =
           List.init 1000 (fun i ->
               Printf.sprintf {|"k%d":%d|} i i)
         in
         eq
           ("{" ^ String.concat "," fields ^ "}")
           ("{" ^ String.concat ", " (List.rev fields) ^ "}"))
     && J.decimal_parts "0.0120" = Some (false, "12", -3L)
     && J.decimal_parts "12e-3" = Some (false, "12", -3L)
     && J.decimal_parts "-0" = Some (true, "0", 0L)
     && J.decimal_parts "-0.000e10" = Some (true, "0", 0L)
     && J.decimal_parts "100" = Some (false, "1", 2L)
     && J.decimal_parts "1E+2" = Some (false, "1", 2L)
     && J.decimal_parts "0.00100" = Some (false, "1", -3L)
     && J.decimal_parts "10.10" = Some (false, "101", -1L)
     && J.decimal_parts "12300e-2" = Some (false, "123", 0L)
     && J.decimal_parts "9007199254740993"
        = Some (false, "9007199254740993", 0L)
     && J.decimal_parts "1e9223372036854775807"
        = Some (false, "1", Int64.max_int)
     && J.decimal_parts "10e9223372036854775807" = None
     && J.decimal_parts "1e-9223372036854775808"
        = Some (false, "1", Int64.min_int)
     && J.decimal_parts "0.1e-9223372036854775808" = None
     && J.decimal_parts "1e00000000000000000005"
        = Some (false, "1", 5L)
     && J.decimal_parts "1e99999999999999999999" = None
     && eq "1" "1.0" && eq "1" "10e-1" && eq "1" "0.1e1"
     && eq "-0" "-0.0" && eq "1e-500" "10e-501"
     && eq {|{"a":1e99999999999999999999,"b":1}|}
          {|{"b":1,"a":1e99999999999999999999}|}
     && neq {|{"a":1e99999999999999999999,"b":1}|}
          {|{"b":1,"a":1e99999999999999999998}|}
     && eq {|"\u0061"|} {|"a"|} && eq {|"\/"|} {|"/"|}
     && eq {|"\ud83d\ude00"|} "\"\240\159\152\128\""
     && eq {|{"a":1,"a":2,"b":3}|} {|{"a":1,"a":2,"b":3}|}
     && neq {|{"b":0,"a":1,"a":2}|} {|{"a":1,"b":0}|}
     && neq {|{"a":1,"b":2,"c":3}|}
          {|{"a":1,"c":3,"b":2,"b":9}|}
     && eq {|{"a":{"x":1,"x":2},"b":1}|}
          {|{"b":1,"a":{"x":1,"x":2}}|}
     && neq {|{"a":{"x":1,"x":2},"b":1}|}
          {|{"b":1,"a":{"x":2,"x":1}}|}
     && eq "true" "true" && neq "true" "false"
     && neq "true" "null" && neq "[]" "{}"
     && eq "[ ]" "[]" && eq "{ }" "{}"
     && neq {|{"a":[]}|} {|{"a":{}}|});

  check "redacted + cached string exact"
    (let module J = JsonValues in
     let secret = J.redacted_of_string "secret-value" in
     let empty = J.redacted_default () in
     let wrapped = J.serde_redacted_of_redacted secret in
     J.redacted_debug secret = "<redacted>"
     && J.redacted_debug empty = "<redacted>"
     && J.redacted_serialize secret = "secret-value"
     && J.redacted_as_str secret = "secret-value"
     && J.redacted_into_inner secret = "secret-value"
     && J.redacted_as_str empty = ""
     && J.redacted_equal
          (J.redacted_deserialize "x")
          (J.redacted_of_string "x")
     && not
          (J.redacted_equal secret (J.redacted_of_string "other"))
     && J.redacted_json_schema_type = "string"
     && (let original = J.redacted_of_string "before" in
         let clone = J.redacted_clone original in
         J.redacted_set_inner original "after";
         J.redacted_as_str original = "after"
         && J.redacted_as_str clone = "before"
         && J.redacted_serialize clone = "before")
     && J.serde_redacted_placeholder = "[redacted]"
     && J.serde_redacted_serialize wrapped = "[redacted]"
     && J.serde_redacted_serialize
          (J.serde_redacted_deserialize "")
        = "[redacted]"
     && J.serde_redacted_debug wrapped
        = "SerdeRedactedString(<redacted>)"
     && J.serde_redacted_equal wrapped
          (J.serde_redacted_deserialize "secret-value")
     && not
          (J.serde_redacted_equal wrapped
             (J.serde_redacted_deserialize "other"))
     && (let source = J.redacted_of_string "moved" in
         let held = J.serde_redacted_of_redacted source in
         J.redacted_set_inner source "changed";
         J.serde_redacted_equal held
           (J.serde_redacted_deserialize "moved"))
     && (let text = J.cached_str_of_string "local message override" in
         let decoded =
           J.cached_str_deserialize "local message override"
         in
         let cloned = J.cached_str_clone text in
         J.cached_str_serialize text = "local message override"
         && J.cached_str_as_str text
            == J.cached_str_as_str decoded
         && J.cached_str_as_str text
            == J.cached_str_as_str cloned
         && J.cached_str_as_cow text == J.cached_str_as_str text
         && J.cached_str_borrow text == J.cached_str_as_str text
         && not (J.cached_str_is_inline text))
     && (let short = J.cached_str_deserialize "\xc3\xa9" in
         J.cached_str_is_inline short
         && J.cached_str_as_cow short = "\xc3\xa9"
         && J.cached_str_as_cow short
            == J.cached_str_as_str short)
     && J.cached_str_is_inline (J.cached_str_of_string "1234567")
     && not
          (J.cached_str_is_inline
             (J.cached_str_of_string "12345678"))
     && J.cached_str_as_str (J.cached_str_default ()) = ""
     && J.cached_str_is_inline (J.cached_str_default ())
     && J.cached_str_equal
          (J.cached_str_of_string "same long string")
          (J.cached_str_of_string "same long string")
     && J.cached_str_compare
          (J.cached_str_of_string "a")
          (J.cached_str_of_string "b")
        < 0
     && J.cached_str_compare
          (J.cached_str_of_string "aa")
          (J.cached_str_of_string "a")
        > 0
     && J.cached_str_compare
          (J.cached_str_of_string "a")
          (J.cached_str_of_string "a")
        = 0
     && J.cached_str_debug (J.cached_str_of_string "a\"b\nc")
        = "\"a\\\"b\\nc\""
     && J.cached_str_display (J.cached_str_of_string "plain")
        = "plain"
     && J.cached_str_json_schema_type = "string"
     && J.cached_str_ts_name = "string"
     && J.cached_str_ts_inline = "string"
     && J.cached_str_ts_inline_flattened = "string");


  check "string helpers truncation json exact"
    (let module ST = StringTemplate in
     ST.take_bytes_at_char_boundary "a\xf0\x9f\x98\x80b" 0 = ""
     && ST.take_bytes_at_char_boundary "a\xf0\x9f\x98\x80b" 1 = "a"
     && ST.take_bytes_at_char_boundary "a\xf0\x9f\x98\x80b" 2 = "a"
     && ST.take_bytes_at_char_boundary "a\xf0\x9f\x98\x80b" 5
        = "a\xf0\x9f\x98\x80"
     && ST.take_bytes_at_char_boundary "a\xf0\x9f\x98\x80b" 100
        = "a\xf0\x9f\x98\x80b"
     && ST.floor_char_boundary "a\xf0\x9f\x98\x80b" 3 = 1
     && ST.ceil_char_boundary "a\xf0\x9f\x98\x80b" 3 = 5
     && ST.sanitize_metric_tag_value "///" = "unspecified"
     && ST.sanitize_metric_tag_value "bad value!" = "bad_value"
     && ST.sanitize_metric_tag_value "" = "unspecified"
     && ST.sanitize_metric_tag_value "_" = "unspecified"
     && ST.sanitize_metric_tag_value "---" = "unspecified"
     && ST.sanitize_metric_tag_value "..." = "unspecified"
     && ST.sanitize_metric_tag_value "__a/b.c-d_e__" = "a/b.c-d_e"
     && ST.sanitize_metric_tag_value "a!@#b" = "a___b"
     && ST.sanitize_metric_tag_value "\xc3\xa9clair" = "clair"
     && ST.sanitize_metric_tag_value "1" = "1"
     && ST.sanitize_metric_tag_value (String.make 300 'a')
        = String.make 256 'a'
     && ST.sanitize_metric_tag_value
          (String.make 255 'a' ^ "_" ^ String.make 10 'b')
        = String.make 255 'a' ^ "_"
     && ST.find_uuids
          "x 00112233-4455-6677-8899-aabbccddeeff-k y \
           12345678-90ab-cdef-0123-456789abcdef"
        = [ "00112233-4455-6677-8899-aabbccddeeff";
            "12345678-90ab-cdef-0123-456789abcdef" ]
     && ST.find_uuids
          "not-a-uuid-1234-5678-9abc-def0-123456789abc" = []
     && ST.find_uuids
          "\xf0\x9f\x99\x82 55e5d6f7-8a7f-4d2a-8d88-123456789012abc"
        = [ "55e5d6f7-8a7f-4d2a-8d88-123456789012" ]
     && ST.find_uuids
          "00112233-4455-6677-8899-AABBCCDDEEFF00112233-4455-6677-8899-aabbccddeeff"
        = [ "00112233-4455-6677-8899-AABBCCDDEEFF";
            "00112233-4455-6677-8899-aabbccddeeff" ]
     && ST.find_uuids "a00112233-4455-6677-8899-aabbccddeeff"
        = [ "00112233-4455-6677-8899-aabbccddeeff" ]
     && ST.normalize_markdown_hash_location_suffix "#L74C3"
        = Some ":74:3"
     && ST.normalize_markdown_hash_location_suffix "#L74C3-L76C9"
        = Some ":74:3-76:9"
     && ST.normalize_markdown_hash_location_suffix "#L74"
        = Some ":74"
     && ST.normalize_markdown_hash_location_suffix "#L74-L76"
        = Some ":74-76"
     && ST.normalize_markdown_hash_location_suffix "#L" = Some ":"
     && ST.normalize_markdown_hash_location_suffix "#LC3"
        = Some "::3"
     && ST.normalize_markdown_hash_location_suffix "#L74C"
        = Some ":74:"
     && ST.normalize_markdown_hash_location_suffix "#L74C3C4"
        = Some ":74:3C4"
     && ST.normalize_markdown_hash_location_suffix "#L74C3-L"
        = Some ":74:3-"
     && ST.normalize_markdown_hash_location_suffix "#X74" = None
     && ST.normalize_markdown_hash_location_suffix "L74" = None
     && ST.normalize_markdown_hash_location_suffix "#" = None
     && ST.normalize_markdown_hash_location_suffix "#L74-" = None
     && ST.normalize_markdown_hash_location_suffix "#L74-X" = None
     && ST.normalize_markdown_hash_location_suffix "#-L74" = None
     && ST.normalize_markdown_hash_location_suffix "#L74--L76"
        = None
     && ST.approx_token_count "" = 0
     && ST.approx_token_count "abc" = 1
     && ST.approx_token_count "abcd" = 1
     && ST.approx_token_count "abcde" = 2
     && ST.approx_bytes_for_tokens 0 = 0
     && ST.approx_bytes_for_tokens 3 = 12
     && ST.approx_bytes_for_tokens (max_int / 4 + 1) = max_int
     && ST.approx_tokens_from_byte_count 0 = 0L
     && ST.approx_tokens_from_byte_count 4 = 1L
     && ST.approx_tokens_from_byte_count 5 = 2L
     && ST.split_string "hello world" 5 5 = (1, "hello", "world")
     && ST.split_string "abc" 0 0 = (3, "", "")
     && ST.split_string "" 4 4 = (0, "", "")
     && ST.split_string "abcdef" 3 0 = (3, "abc", "")
     && ST.split_string "abcdef" 0 3 = (3, "", "def")
     && ST.split_string "abcdef" 4 4 = (0, "abcd", "ef")
     && ST.split_string
          "\xf0\x9f\x98\x80abc\xf0\x9f\x98\x80" 5 5
        = (1, "\xf0\x9f\x98\x80a", "c\xf0\x9f\x98\x80")
     && ST.split_string
          "\xf0\x9f\x98\x80\xf0\x9f\x98\x80\xf0\x9f\x98\x80\xf0\x9f\x98\x80\xf0\x9f\x98\x80"
          1 1
        = (5, "", "")
     && ST.split_string
          "\xf0\x9f\x98\x80\xf0\x9f\x98\x80\xf0\x9f\x98\x80\xf0\x9f\x98\x80\xf0\x9f\x98\x80"
          7 7
        = (3, "\xf0\x9f\x98\x80", "\xf0\x9f\x98\x80")
     && ST.split_string
          "\xf0\x9f\x98\x80\xf0\x9f\x98\x80\xf0\x9f\x98\x80\xf0\x9f\x98\x80\xf0\x9f\x98\x80"
          8 8
        = (1, "\xf0\x9f\x98\x80\xf0\x9f\x98\x80",
           "\xf0\x9f\x98\x80\xf0\x9f\x98\x80")
     && ST.truncate_middle_chars "abc" 3 = "abc"
     && ST.truncate_middle_chars "" 0 = ""
     && ST.truncate_middle_chars "abcdef" 0
        = "\xe2\x80\xa66 chars truncated\xe2\x80\xa6"
     && ST.truncate_middle_chars "abcdefghij" 5
        = "ab\xe2\x80\xa65 chars truncated\xe2\x80\xa6hij"
     && ST.truncate_middle_chars
          "\xf0\x9f\x98\x80\xf0\x9f\x98\x80\xf0\x9f\x98\x80\xf0\x9f\x98\x80\xf0\x9f\x98\x80\xf0\x9f\x98\x80\xf0\x9f\x98\x80\xf0\x9f\x98\x80\xf0\x9f\x98\x80\xf0\x9f\x98\x80\nsecond line with text\n"
          20
        = "\xf0\x9f\x98\x80\xf0\x9f\x98\x80\xe2\x80\xa621 chars truncated\xe2\x80\xa6with text\n"
     && ST.truncate_middle_with_marker
          ("head" ^ String.make 100 'x' ^ "tail") 32 "<truncated>"
        = "headxxxxxx<truncated>xxxxxxxtail"
     && ST.truncate_middle_with_marker
          "head\xf0\x9f\xa6\x80\xf0\x9f\xa6\x80\xf0\x9f\xa6\x80\xf0\x9f\xa6\x80\xf0\x9f\xa6\x80tail"
          18 "..."
        = "head...\xf0\x9f\xa6\x80tail"
     && ST.truncate_middle_with_marker "short" 5 "..." = "short"
     && ST.truncate_middle_with_marker
          "\xf0\x9f\xa6\x80abc" 4 "marker"
        = "\xf0\x9f\xa6\x80"
     && ST.truncate_middle_with_marker "abcdef" 4 "...." = "...."
     && ST.truncate_middle_with_marker "abcdef" 4 "" = "abef"
     && ST.truncate_middle_with_marker "abcdef" 0 "x" = ""
     && ST.truncate_middle_with_marker
          "\xf0\x9f\xa6\x80abc" 2 "marker" = ""
     && ST.truncate_middle_with_token_budget "short output" 100
        = ("short output", None)
     && ST.truncate_middle_with_token_budget "abcdef" 0
        = ("\xe2\x80\xa62 tokens truncated\xe2\x80\xa6", Some 2L)
     && ST.truncate_middle_with_token_budget
          "\xf0\x9f\x98\x80\xf0\x9f\x98\x80\xf0\x9f\x98\x80\xf0\x9f\x98\x80\xf0\x9f\x98\x80\xf0\x9f\x98\x80\xf0\x9f\x98\x80\xf0\x9f\x98\x80\xf0\x9f\x98\x80\xf0\x9f\x98\x80\nsecond line with text\n"
          8
        = ("\xf0\x9f\x98\x80\xf0\x9f\x98\x80\xf0\x9f\x98\x80\xf0\x9f\x98\x80\xe2\x80\xa68 tokens truncated\xe2\x80\xa6 line with text\n",
           Some 16L)
     && ST.truncate_middle_with_token_budget
          "a\xf0\x9f\x98\x80b\xf0\x9f\x98\x80c" 1
        = ("a\xe2\x80\xa62 tokens truncated\xe2\x80\xa6c", Some 3L)
     && ST.truncate_middle_with_token_budget
          "\xc3\xa9\xe4\xb8\xad\xf0\x9f\x98\x80\xc3\xa9" 1
        = ("\xc3\xa9\xe2\x80\xa62 tokens truncated\xe2\x80\xa6\xc3\xa9",
           Some 3L)
     && ST.truncate_middle_with_token_budget
          "\xf0\x9f\x98\x80\xf0\x9f\x98\x80\xf0\x9f\x98\x80" 1
        = ("\xe2\x80\xa62 tokens truncated\xe2\x80\xa6", Some 3L)
     && ST.plan_token_truncation "short" 100 = None
     && (match ST.plan_token_truncation "abcdef" 0 with
         | Some t ->
             t.ST.removed_start = 0 && t.ST.removed_end = 6
             && t.ST.marker
                = "\xe2\x80\xa62 tokens truncated\xe2\x80\xa6"
             && ST.text_truncation_apply t "abcdef" = t.ST.marker
         | None -> false)
     && ST.serialized_json_bytes [] = 0
     && ST.serialized_json_bytes [ "{\"a\""; ":1}" ] = 7
     && ST.ascii_json_escape_fragment
          "a\xc3\xa9\xf0\x9f\x9a\x80b"
        = "a\\u00e9\\ud83d\\ude80b"
     && ST.to_ascii_json_string
          "{\"workspaces\":{\"/tmp/\xe6\x9d\xb1\xe4\xba\xac\":{\"label\":\"Agentlar\xc4\xb1m\",\"emoji\":\"\xf0\x9f\x9a\x80\"}}}"
        = "{\"workspaces\":{\"/tmp/\\u6771\\u4eac\":{\"label\":\"Agentlar\\u0131m\",\"emoji\":\"\\ud83d\\ude80\"}}}"
     && ST.to_ascii_json_string
          "{\"k\":\"a\\nb\\u00e9\\\\\\\"\"}"
        = "{\"k\":\"a\\nb\\u00e9\\\\\\\"\"}"
     && ST.to_json_string_bounded "\"\xc3\xa9\"" 4
        = Ok "\"\xc3\xa9\""
     && ST.to_json_string_bounded "\"\xc3\xa9\"" 3
        = Error ("WriteZero", "JSON byte limit exceeded")
     && ST.to_json_string_bounded "" 0 = Ok ""
     && ST.to_json_string_bounded "a" 0
        = Error ("WriteZero", "JSON byte limit exceeded"));

  check "template exact parse render errors"
    (let module ST = StringTemplate in
     ST.render_template
       "Hello, {{ name }}. You are in {{place}}. {{ name }} is repeated."
       [ ("name", "Codex"); ("place", "codex-rs") ]
     = Ok "Hello, Codex. You are in codex-rs. Codex is repeated."
     && (match ST.template_parse "{{greeting}}, {{ name }}!" with
         | Ok t ->
             ST.template_render t
               [ ("greeting", "Hello"); ("name", "Codex") ]
             = Ok "Hello, Codex!"
             && ST.template_render t
                  [ ("greeting", "Hi"); ("name", "builder") ]
                = Ok "Hi, builder!"
             && ST.template_placeholders t = [ "greeting"; "name" ]
         | Error _ -> false)
     && (match ST.template_parse "{{ b }} {{ a }} {{ b }}" with
         | Ok t -> ST.template_placeholders t = [ "a"; "b" ]
         | Error _ -> false)
     && ST.render_template
          "Line 1: {{first}}{{second}}\nLine 2: {{ third }}"
          [ ("first", "A"); ("second", "B"); ("third", "C") ]
        = Ok "Line 1: AB\nLine 2: C"
     && ST.render_template
          "literal open: {{{{, literal close: }}}}, value: {{ name }}"
          [ ("name", "Codex") ]
        = Ok "literal open: {{, literal close: }}, value: Codex"
     && ST.template_parse "Hello, {{   }}."
        = Error (ST.Empty_placeholder 7)
     && ST.template_parse "Hello, {{ name."
        = Error (ST.Unterminated_placeholder 7)
     && ST.template_parse "Hello, {{ outer {{ inner }} }}."
        = Error (ST.Nested_placeholder 7)
     && ST.template_parse "Hello, }} world."
        = Error (ST.Unmatched_closing_delimiter 7)
     && ST.render_template "Hello, {{ name }}." []
        = Error (ST.Template_render (ST.Missing_value "name"))
     && ST.render_template "Hello, {{ name }}."
          [ ("name", "Codex"); ("unused", "extra") ]
        = Error (ST.Template_render (ST.Extra_value "unused"))
     && ST.render_template "Hello, {{ name }}."
          [ ("name", "Codex"); ("name", "other") ]
        = Error (ST.Template_render (ST.Duplicate_value "name"))
     && ST.render_template "Hello, }} world." [ ("name", "Codex") ]
        = Error
            (ST.Template_parse (ST.Unmatched_closing_delimiter 7))
     && ST.render_template "Hello, {{ name }}."
          [ ("extra", "Codex") ]
        = Error (ST.Template_render (ST.Missing_value "name"))
     && ST.render_template "{{\xc2\xa0name\xe3\x80\x80}}"
          [ ("name", "x") ]
        = Ok "x"
     && ST.render_template "{{\x0b\x0cname\r\n}}" [ ("name", "x") ]
        = Ok "x"
     && ST.render_template "{{\xe2\x80\x8bname}}"
          [ ("\xe2\x80\x8bname", "x") ]
        = Ok "x"
     && ST.render_template "{{\xe2\x80\x8bname}}" [ ("name", "x") ]
        = Error
            (ST.Template_render
               (ST.Missing_value "\xe2\x80\x8bname"))
     && ST.template_parse "{{ \xc2\xa0 }}"
        = Error (ST.Empty_placeholder 0)
     && ST.render_template "{{ a b }}" [ ("a b", "x") ] = Ok "x"
     && ST.render_template "{{{{" [] = Ok "{{"
     && ST.render_template "}}}}" [] = Ok "}}"
     && ST.render_template "{{{{{" [] = Ok "{{{"
     && ST.template_parse "{{{{{{"
        = Error (ST.Unterminated_placeholder 4)
     && ST.template_parse "{{name}}}}"
        = Error (ST.Unmatched_closing_delimiter 8)
     && ST.template_parse "{{ {{{{ }}"
        = Error (ST.Nested_placeholder 0)
     && ST.render_template "{ name } }" [] = Ok "{ name } }"
     && ST.render_template "{{a}}{{b}}"
          [ ("b", "1"); ("a", "1"); ("a", "2"); ("b", "2") ]
        = Error (ST.Template_render (ST.Duplicate_value "a"))
     && ST.render_template "{{a}}" [ ("x", "1"); ("x", "2") ]
        = Error (ST.Template_render (ST.Duplicate_value "x"))
     && ST.render_template "{{b}}{{a}}" []
        = Error (ST.Template_render (ST.Missing_value "a"))
     && ST.render_template "{{b}}{{a}}" [ ("z", "1") ]
        = Error (ST.Template_render (ST.Missing_value "a"))
     && ST.render_template "{{a}}"
          [ ("a", "1"); ("z", "1"); ("m", "1") ]
        = Error (ST.Template_render (ST.Extra_value "m"))
     && ST.render_template "{{a}}" [ ("a", "") ] = Ok ""
     && ST.render_template "" [] = Ok ""
     && ST.render_template "" [ ("", "x") ]
        = Error (ST.Template_render (ST.Extra_value ""))
     && ST.template_parse_error_to_string (ST.Empty_placeholder 7)
        = "template placeholder at byte 7 is empty"
     && ST.template_parse_error_to_string
          (ST.Nested_placeholder 7)
        = "template placeholder starting at byte 7 contains a nested `{{`"
     && ST.template_parse_error_to_string
          (ST.Unmatched_closing_delimiter 7)
        = "template contains an unmatched `}}` at byte 7"
     && ST.template_parse_error_to_string
          (ST.Unterminated_placeholder 7)
        = "template placeholder starting at byte 7 is missing `}}`"
     && ST.template_render_error_to_string
          (ST.Duplicate_value "name")
        = "template value `name` was provided more than once"
     && ST.template_render_error_to_string (ST.Extra_value "name")
        = "template value `name` is not used by this template"
     && ST.template_render_error_to_string (ST.Missing_value "name")
        = "template placeholder `name` is missing a value"
     && ST.template_parse_error_debug (ST.Empty_placeholder 7)
        = "EmptyPlaceholder { start: 7 }"
     && ST.template_render_error_debug (ST.Missing_value "a\"b")
        = "MissingValue { name: \"a\\\"b\" }"
     && ST.template_error_debug
          (ST.template_error_of_parse (ST.Nested_placeholder 3))
        = "Parse(NestedPlaceholder { start: 3 })"
     && ST.template_error_debug
          (ST.template_error_of_render (ST.Extra_value "z"))
        = "Render(ExtraValue { name: \"z\" })"
     && ST.template_error_source
          (ST.template_error_of_parse (ST.Empty_placeholder 0))
        = Some "template placeholder at byte 0 is empty"
     && ST.template_error_to_string
          (ST.template_error_of_render (ST.Missing_value "q"))
        = "template placeholder `q` is missing a value"
     && (match ST.template_parse "Hi {{name}}!" with
         | Ok t ->
             ST.template_debug t
             = "Template { placeholders: {\"name\"}, segments: \
                [Literal(\"Hi \"), Placeholder(\"name\"), \
                Literal(\"!\")] }"
         | Error _ -> false));


  (* ---- round 50: layer source + merge + overrides exact ---- *)
  check "layer source exact precedence format status-line"
    (let module LS = LayerSource in
     let packaged = LS.Packaged_defaults { file = "/pkg/defaults.toml" } in
     let mdm = LS.Mdm { domain = "com.openai.codex"; key = "config" } in
     let system = LS.System { file = "/etc/codex/config.toml" } in
     let enterprise =
       LS.Enterprise_managed { id = "ent-1"; name = "Acme" }
     in
     let user =
       LS.User { file = "/home/u/.codex/config.toml"; profile = None }
     in
     let user_profile =
       LS.User
         { file = "/home/u/.codex/config.toml"; profile = Some "work" }
     in
     let project = LS.Project { dot_codex_folder = "/repo/.codex" } in
     let legacy_file =
       LS.Legacy_managed_config_toml_from_file
         { file = "/etc/codex/managed_config.toml" }
     in
     List.map LS.precedence
       [ packaged; mdm; system; enterprise; user; user_profile; project;
         LS.Session_flags; legacy_file;
         LS.Legacy_managed_config_toml_from_mdm ]
     = [ -10; 0; 10; 15; 20; 21; 25; 30; 40; 50 ]
     && LS.format_config_layer_source packaged "config.toml"
        = "packaged defaults (/pkg/defaults.toml)"
     && LS.format_config_layer_source mdm "config.toml"
        = "MDM (com.openai.codex:config)"
     && LS.format_config_layer_source system "config.toml"
        = "system (/etc/codex/config.toml)"
     && LS.format_config_layer_source enterprise "config.toml"
        = "enterprise-managed (Acme, ent-1)"
     && LS.format_config_layer_source user_profile "config.toml"
        = "user (/home/u/.codex/config.toml)"
     && LS.format_config_layer_source project "config.toml"
        = "project (/repo/.codex/config.toml)"
     && LS.format_config_layer_source
          (LS.Project { dot_codex_folder = "/repo/.codex/" }) "config.toml"
        = "project (/repo/.codex//config.toml)"
     && LS.format_config_layer_source LS.Session_flags "config.toml"
        = "session-flags"
     && LS.format_config_layer_source legacy_file "config.toml"
        = "legacy managed_config.toml (/etc/codex/managed_config.toml)"
     && LS.format_config_layer_source
          LS.Legacy_managed_config_toml_from_mdm "config.toml"
        = "legacy managed_config.toml (MDM)"
     && List.map LS.allows_status_line_provider
          [ packaged; mdm; system; enterprise; user; project;
            LS.Session_flags; legacy_file;
            LS.Legacy_managed_config_toml_from_mdm ]
        = [ false; true; true; true; true; false; true; true; true ]
     && LS.status_line_provider_is_valid (T.Table []) = None
     && LS.status_line_provider_is_valid
          (parse_exn "[tui]\nstatus_line_provider = \"default\"\n")
        = Some true
     && LS.status_line_provider_is_valid
          (parse_exn "[tui]\nstatus_line_provider = \"Default\"\n")
        = Some false
     && LS.status_line_provider_is_valid
          (parse_exn
             "[tui.status_line_provider]\nserver = \"\"\ntool = \"\"\n")
        = Some true
     && LS.status_line_provider_is_valid
          (parse_exn
             "[tui.status_line_provider]\nserver = \"s\"\ntool = \"t\"\n\
              extra = 1\n")
        = Some false
     && LS.status_line_provider_is_valid
          (parse_exn "[tui.status_line_provider]\nserver = \"s\"\n")
        = Some false
     && LS.status_line_provider_is_valid
          (parse_exn
             "[tui.status_line_provider]\nserver = 1\ntool = \"t\"\n")
        = Some false
     && LS.status_line_provider_is_valid
          (parse_exn "[tui]\nstatus_line_provider = [\"s\", \"t\"]\n")
        = Some false
     && LS.status_line_provider_is_valid
          (T.Table [ ("tui", T.String "x") ]) = None
     && LS.status_line_provider_is_valid (T.String "x") = None
     (* effective_values: strip arms *)
     && LS.effective_values
          (LS.make_layer packaged
             (parse_exn
                "model = \"m\"\n[tui]\nstatus_line_provider = \"default\"\n"))
        = parse_exn "model = \"m\"\n"
     && LS.effective_values
          (LS.make_layer project
             (parse_exn
                "[tui]\ntheme = \"dark\"\nstatus_line_provider = \"default\"\n"))
        = parse_exn "[tui]\ntheme = \"dark\"\n"
     (* invalid selection in an allowed layer rewrites in place,
        keeping key position (preserve_order) *)
     && LS.effective_values
          (LS.make_layer user
             (parse_exn
                "[tui]\ntheme = \"dark\"\nstatus_line_provider = 7\n\
                 pet = \"cat\"\n"))
        = T.Table
            [ ( "tui",
                T.Table
                  [ ("theme", T.String "dark");
                    ("status_line_provider", T.String "default");
                    ("pet", T.String "cat") ] ) ]
     && LS.effective_values
          (LS.make_layer LS.Session_flags
             (parse_exn "[tui]\nstatus_line_provider = \"bogus\"\n"))
        = parse_exn "[tui]\nstatus_line_provider = \"default\"\n"
     && LS.effective_values
          (LS.make_layer user
             (parse_exn "[tui]\nstatus_line_provider = \"default\"\n"))
        = parse_exn "[tui]\nstatus_line_provider = \"default\"\n"
     && LS.effective_values (LS.make_layer user (T.String "x"))
        = T.String "x"
     (* stack assembly *)
     && (let layers =
           LS.insert_layer_by_precedence
             [ LS.make_layer user (T.Table []);
               LS.make_layer project (T.Table []) ]
             (LS.make_layer system (T.Table []))
         in
         List.map (fun l -> LS.precedence l.LS.name) layers = [ 10; 20; 25 ])
     && (let a = LS.make_layer user (T.Table [ ("v", T.Integer 1L) ]) in
         let b =
           LS.make_layer user_profile (T.Table [ ("v", T.Integer 2L) ])
         in
         let c =
           LS.make_layer ~disabled_reason:"untrusted" project
             (T.Table [ ("v", T.Integer 3L) ])
         in
         LS.effective_config [ c; b; a ]
         = T.Table [ ("v", T.Integer 2L) ]
         && LS.origin_of_path [ a; b; c ] [ "v" ] = Some user_profile
         && LS.origin_of_path [ a ] [ "missing" ] = None
         && LS.is_disabled c && not (LS.is_disabled a))
     && LS.hooks_config_folder (LS.make_layer project (T.Table []))
        = Some "/repo/.codex"
     && LS.hooks_config_folder
          (LS.make_layer ~hooks_config_folder_override:"/main/.codex" project
             (T.Table []))
        = Some "/main/.codex"
     && LS.hooks_config_folder (LS.make_layer user (T.Table [])) = None
     && LS.project_local_config_denylist
        = [ "openai_base_url"; "chatgpt_base_url"; "apps_mcp_product_sku";
            "responses_api_metadata"; "model_provider"; "model_providers";
            "notify"; "profile"; "profiles";
            "experimental_realtime_webrtc_call_base_url";
            "experimental_realtime_ws_base_url"; "otel" ]
     && LS.strip_project_local_denylist
          (parse_exn
             "model = \"m\"\nopenai_base_url = \"https://x\"\n\
              [otel]\nlog_user_prompt = true\n")
        = parse_exn "model = \"m\"\n"
     && LS.strip_project_local_denylist (T.Integer 1L) = T.Integer 1L);

  check "merge exact tables aliases features shell-env domains"
    (M.merge_toml_values
       (parse_exn "a = 1\n[t]\nx = 1\ny = 2\narr = [1, 2]\n")
       (parse_exn "b = 2\n[t]\ny = 3\nz = 4\narr = [3]\n")
     = T.Table
         [ ("a", T.Integer 1L);
           ( "t",
             T.Table
               [ ("x", T.Integer 1L); ("y", T.Integer 3L);
                 ("arr", T.Array [ T.Integer 3L ]); ("z", T.Integer 4L) ] );
           ("b", T.Integer 2L) ]
     && M.merge_toml_values (parse_exn "a = 1\n") (parse_exn "[a]\nx = 1\n")
        = parse_exn "[a]\nx = 1\n"
     && M.merge_toml_values (parse_exn "[a]\nx = 1\n") (parse_exn "a = 1\n")
        = parse_exn "a = 1\n"
     && M.merge_toml_values (T.String "base") (T.Table [])
        = T.Table []
     (* aliases: canonical present wins, legacy dropped *)
     && M.merge_toml_values (T.Table [])
          (parse_exn
             "[agents]\nmax_threads = 4\n\
              max_concurrent_threads_per_session = 9\n")
        = parse_exn "[agents]\nmax_concurrent_threads_per_session = 9\n"
     && M.merge_toml_values (T.Table [])
          (parse_exn "[tui]\nwhimsy = true\n")
        = parse_exn "[tui.effects]\nstarfield = true\n"
     (* destination parent not a table: legacy removed, parent kept *)
     && M.merge_toml_values (T.Table [])
          (parse_exn "[tui]\nwhimsy = true\neffects = \"x\"\n")
        = parse_exn "[tui]\neffects = \"x\"\n"
     && M.merge_toml_values (T.Table [])
          (parse_exn
             "[memories]\nno_memories_if_mcp_or_web_search = true\n")
        = parse_exn "[memories]\ndisable_on_external_context = true\n"
     (* base alias normalized only when overlay reaches the table *)
     && M.merge_toml_values
          (parse_exn
             "[memories]\nno_memories_if_mcp_or_web_search = false\n\
              [agents]\nmax_depth = 1\n")
          (parse_exn "[agents]\nmax_depth = 2\n")
        = parse_exn
            "[memories]\nno_memories_if_mcp_or_web_search = false\n\
             [agents]\nmax_depth = 2\n"
     && M.merge_toml_values
          (parse_exn "[agents]\nmax_threads = 4\n")
          (parse_exn "[agents]\nmax_depth = 2\n")
        = parse_exn
            "[agents]\nmax_concurrent_threads_per_session = 4\n\
             max_depth = 2\n"
     (* structured features *)
     && M.is_structured_feature_path [ "features"; "code_mode" ]
     && M.is_structured_feature_path
          [ "profiles"; "dev"; "features"; "guardianv3" ]
     && not (M.is_structured_feature_path [ "features"; "other" ])
     && not
          (M.is_structured_feature_path
             [ "features"; "code_mode"; "nested" ])
     && M.structured_feature_toggle_field
          [ "features"; "send_message_to_user_async" ]
        = Some "root_agent"
     && M.merge_toml_values
          (parse_exn "[features]\ncode_mode = false\n")
          (parse_exn "[features.code_mode]\nmax_tokens = 3\n")
        = parse_exn "[features.code_mode]\nenabled = false\nmax_tokens = 3\n"
     && M.merge_toml_values
          (parse_exn "[features.code_mode]\nmax_tokens = 3\n")
          (parse_exn "[features]\ncode_mode = true\n")
        = parse_exn "[features.code_mode]\nmax_tokens = 3\nenabled = true\n"
     && M.merge_toml_values
          (parse_exn "[features.code_mode]\nenabled = true\nmax_tokens = 3\n")
          (parse_exn "[features]\ncode_mode = false\n")
        = parse_exn "[features.code_mode]\nenabled = false\nmax_tokens = 3\n"
     && M.merge_toml_values
          (parse_exn "[features]\nother = false\n")
          (parse_exn "[features.other]\nx = 1\n")
        = parse_exn "[features.other]\nx = 1\n"
     (* shell-environment representation switching *)
     && M.shell_env_representation_of_policy
          (parse_exn "filters = {}\nexclude = []\n")
        = Some M.Filters
     && M.shell_env_representation_of_policy (parse_exn "include_only = []\n")
        = Some M.Legacy
     && M.shell_env_representation_of_policy (parse_exn "inherit = \"all\"\n")
        = None
     && M.shell_env_representation_of_policy (T.String "x") = None
     && M.displaced_fields M.Filters = [ "exclude"; "include_only" ]
     && M.displaced_fields M.Legacy = [ "filters" ]
     && M.merge_toml_values
          (parse_exn
             "[shell_environment_policy]\nexclude = [\"A\"]\n\
              include_only = [\"B\"]\ninherit = \"all\"\n")
          (parse_exn "[shell_environment_policy.filters]\nFOO = \"include\"\n")
        (* overlay-only filters table inserts wholesale upstream:
           key lowercasing only runs when both sides merge *)
        = parse_exn
            "[shell_environment_policy]\ninherit = \"all\"\n\
             [shell_environment_policy.filters]\nFOO = \"include\"\n"
     && M.merge_toml_values (T.Table [])
          (parse_exn
             "[permissions.dev.network.domains]\n\"EXAMPLE.com.\" = \"allow\"\n")
        = parse_exn
            "[permissions.dev.network.domains]\n\"EXAMPLE.com.\" = \"allow\"\n"
     && M.merge_toml_values
          (parse_exn
             "[shell_environment_policy.filters]\nFOO = \"include\"\n")
          (parse_exn "[shell_environment_policy]\nexclude = [\"A\"]\n")
        = parse_exn "[shell_environment_policy]\nexclude = [\"A\"]\n"
     (* filters keys lowercased on both sides, merged case-insensitively *)
     && M.merge_toml_values
          (parse_exn "[shell_environment_policy.filters]\nFoo = \"exclude\"\n")
          (parse_exn "[shell_environment_policy.filters]\nFOO = \"include\"\n")
        = parse_exn "[shell_environment_policy.filters]\nfoo = \"include\"\n"
     (* network domain keys normalized on both sides *)
     && M.merge_toml_values
          (parse_exn
             "[permissions.dev.network.domains]\n\"EXAMPLE.com.\" = \"allow\"\n")
          (parse_exn
             "[permissions.dev.network.domains]\n\"example.com:443\" = \"deny\"\n")
        = parse_exn
            "[permissions.dev.network.domains]\n\"example.com\" = \"deny\"\n"
     && M.merge_toml_values
          (parse_exn "[application.network.domains]\n\"EXAMPLE.com\" = \"allow\"\n")
          (parse_exn "[application.network.domains]\n\"other.com\" = \"deny\"\n")
        = parse_exn
            "[application.network.domains]\n\"example.com\" = \"allow\"\n\
             \"other.com\" = \"deny\"\n"
     (* status_line_provider replaces wholesale, no half identity *)
     && M.merge_toml_values
          (parse_exn "[tui.status_line_provider]\nserver = \"s\"\ntool = \"t\"\n")
          (parse_exn "[tui.status_line_provider]\nserver = \"s2\"\n")
        = parse_exn "[tui.status_line_provider]\nserver = \"s2\"\n"
     (* credentials env-source eviction *)
     && M.merge_toml_values
          (parse_exn
             "[features.code_mode.credentials.a]\nenv = [\"KEY\"]\n\
              [features.code_mode.credentials.b]\nenv = [\"OTHER\"]\n")
          (parse_exn "[features.code_mode.credentials.c]\nenv = [\"KEY\"]\n")
        = parse_exn
            "[features.code_mode.credentials.b]\nenv = [\"OTHER\"]\n\
             [features.code_mode.credentials.c]\nenv = [\"KEY\"]\n"
     (* normalize_host exact arms *)
     && M.normalize_host "  EXAMPLE.com.  " = "example.com"
     && M.normalize_host "\xc2\xa0EXAMPLE.com\xc2\xa0" = "example.com"
     && M.normalize_host "[::1]:443" = "::1"
     && M.normalize_host "[FE80::1%25eth0]" = "fe80::1%eth0"
     && M.normalize_host "example.com:443" = "example.com"
     && M.normalize_host "::1" = "::1"
     && M.normalize_host "fe80::1%eth0" = "fe80::1%eth0"
     && M.normalize_host "1.2.3.4%25scope" = "1.2.3.4%scope"
     && M.normalize_host "01.2.3.4%25scope" = "01.2.3.4%25scope"
     && M.normalize_host "256.2.3.4%25scope" = "256.2.3.4%25scope"
     && M.normalize_host "1:2:3:4:5:6:7:8:9%25s" = "1:2:3:4:5:6:7:8:9%25s"
     && M.normalize_host ":::1%25s" = ":::1%25s"
     && M.normalize_host "::ffff:1.2.3.4%25s" = "::ffff:1.2.3.4%s"
     && M.normalize_host "12345::%25s" = "12345::%25s"
     && M.normalize_host "[unclosed" = "[unclosed"
     && M.normalize_host "..." = "");

  check "cli overrides exact parse guardian layer"
    (M.parse_override "model=a=b" = Ok ("model", T.String "a=b")
     && M.parse_override "  model  =  \"o3\"  "
        = Ok ("model", T.String "o3")
     && M.parse_override "\xc2\xa0model\xc2\xa0=\xc2\xa0o3\xc2\xa0"
        = Ok ("model", T.String "o3")
     && M.parse_override "=true"
        = Error "Empty key in override: =true"
     && M.parse_override "model=" = Ok ("model", T.String "")
     && M.parse_override "model=''o3''" = Ok ("model", T.String "o3")
     && M.parse_override "arr=[1, 2]"
        = Ok ("arr", T.Array [ T.Integer 1L; T.Integer 2L ])
     && M.parse_override "use_legacy_landlock=true"
        = Ok ("features.use_legacy_landlock", T.Boolean true)
     && M.parse_override "features.use_legacy_landlock=true"
        = Ok ("features.use_legacy_landlock", T.Boolean true)
     && M.parse_override
          "features.guardianv3.housekeeper=['route', 100]"
        = Ok
            ( "features.guardianv3.housekeeper",
              T.Table
                [ ("routing_instructions", T.String "route");
                  ("batch_timeout_ms", T.Integer 100L) ] )
     && M.parse_override
          "features.guardianv3.housekeeper=['a', 1, 2]"
        = Error
            "too many positional fields for \
             `features.guardianv3.housekeeper` in -c/--config"
     && M.parse_override "features.guardianv3.reviewer=['read']"
        = Ok
            ( "features.guardianv3.reviewer",
              T.Array [ T.String "read" ] )
     && M.parse_override
          "profiles.dev.features.guardianv3.housekeeper=['route']"
        = Ok
            ( "profiles.dev.features.guardianv3.housekeeper",
              T.Table [ ("routing_instructions", T.String "route") ] )
     && M.parse_override
          "features={guardianv3={housekeeper=['route', 5]}}"
        = Ok
            ( "features",
              T.Table
                [ ( "guardianv3",
                    T.Table
                      [ ( "housekeeper",
                          T.Table
                            [ ("routing_instructions", T.String "route");
                              ("batch_timeout_ms", T.Integer 5L) ] ) ] ) ] )
     && M.parse_override "other=['a', 1]"
        = Ok ("other", T.Array [ T.String "a"; T.Integer 1L ])
     && M.parse_overrides [ "a=1"; "b=2" ]
        = Ok [ ("a", T.Integer 1L); ("b", T.Integer 2L) ]
     && M.parse_overrides [ "a=1"; "missing"; "=2" ]
        = Error "Invalid override (missing '='): missing"
     && M.build_cli_overrides_layer
          [ ("a.b", T.Integer 1L); ("a", T.String "x") ]
        = T.Table [ ("a", T.String "x") ]
     && M.build_cli_overrides_layer
          [ ("a", T.String "x"); ("a.b", T.Integer 1L) ]
        = T.Table [ ("a", T.Table [ ("b", T.Integer 1L) ]) ]
     && M.build_cli_overrides_layer
          [ ("features.code_mode.max_tokens", T.Integer 3L);
            ("features.code_mode", T.Boolean false) ]
        = parse_exn
            "[features.code_mode]\nmax_tokens = 3\nenabled = false\n"
     && M.build_cli_overrides_layer
          [ ("profiles.dev.features.guardianv2", T.Boolean true);
            ("profiles.dev.features.guardianv2.x", T.Integer 1L) ]
        = parse_exn
            "[profiles.dev.features.guardianv2]\nenabled = true\nx = 1\n"
     && M.build_cli_overrides_layer [ ("a..b", T.Integer 1L) ]
        = T.Table [ ("a", T.Table [ ("", T.Table [ ("b", T.Integer 1L) ]) ]) ]
     && M.apply_toml_override (T.String "root") [ "a" ] (T.Integer 1L)
        = T.Table [ ("a", T.Integer 1L) ]);


  (* ---- round 51: fingerprint + origins + aliases exact ---- *)
  check "fingerprint canonical version exact"
    (let fp = FingerprintPrecision.version_for_toml_precise in
     let canon = FingerprintPrecision.canonical_json_precise in
     (* upstream fingerprint_tests both key orders, existing hash *)
     fp
       (parse_exn
          "rows = [{ z = 2, a = 1 }, { z = 4, a = 3 }]\n[nested]\n\
           z = \"text\"\na = true\n")
     = "sha256:a5e4c8fbdbc75d185b0f2b5291bfb2de10e8c523d6c89248876fd78a97c83176"
     && fp
          (parse_exn
             "rows = [{ a = 1, z = 2 }, { a = 3, z = 4 }]\n[nested]\n\
              a = true\nz = \"text\"\n")
        = "sha256:a5e4c8fbdbc75d185b0f2b5291bfb2de10e8c523d6c89248876fd78a97c83176"
     && canon (T.Table []) = "{}"
     && canon (T.Array []) = "[]"
     && fp (T.Table [])
        = "sha256:44136fa355b3678a1146ad16f7e8649e94fb4fc21fe77e8310c060f61caaff8a"
     && fp (T.Array [])
        = "sha256:4f53cda18c2baa0c0354bb5f9a3ecbe5ed12ab4d8e11ba873c2f11161202b945"
     (* sort is recursive, array order is preserved *)
     && canon
          (T.Table
             [ ("b", T.Array [ T.Integer 2L; T.Integer 1L ]);
               ("a", T.Table [ ("z", T.Boolean true); ("a", T.Boolean false) ]) ])
        = "{\"a\":{\"a\":false,\"z\":true},\"b\":[2,1]}"
     (* duplicate keys: serde Map insertion is last-wins *)
     && canon (T.Table [ ("a", T.Integer 1L); ("a", T.Integer 2L) ])
        = "{\"a\":2}"
     (* serde_json escape table incl. \b \f, DEL/non-ASCII pass *)
     && FingerprintPrecision.serde_json_escape
          "q\"bs\\\b\012\n\r\t\x01\x1f\x7f\xc3\xa9"
        = "\"q\\\"bs\\\\\\b\\f\\n\\r\\t\\u0001\\u001f\x7f\xc3\xa9\""
     && canon (T.Table [ ("a\nb", T.String "x") ]) = "{\"a\\nb\":\"x\"}"
     && canon (T.Integer Int64.min_int) = "-9223372036854775808"
     && canon (T.Integer Int64.max_int) = "9223372036854775807"
     && canon (T.Float 1.0) = "1.0"
     && canon (T.Float (-0.0)) = "-0.0"
     && canon (T.Float 0.1) = "0.1"
     && canon (T.Array [ T.Float infinity; T.Float Float.neg_infinity;
                         T.Float Float.nan ])
        = "[null,null,null]"
     (* toml Datetime serializes as the private single-key map *)
     && canon (parse_exn "d = 1979-05-27T07:32:00Z\n")
        = "{\"d\":{\"$__toml_private_datetime\":\"1979-05-27T07:32:00Z\"}}"
     && FingerprintPrecision.toml_private_datetime_key
        = "$__toml_private_datetime"
     && FingerprintPrecision.datetime_display_needs_normalization
          "1979-05-27t07:32:00z"
     && FingerprintPrecision.datetime_display_needs_normalization
          "1979-05-27 07:32:00"
     && FingerprintPrecision.datetime_display_needs_normalization
          "1979-05-27T07:32:00.120Z"
     && not
          (FingerprintPrecision.datetime_display_needs_normalization
             "1979-05-27T07:32:00.12Z")
     && not
          (FingerprintPrecision.datetime_display_needs_normalization
             "1979-05-27")
     (* divergence classification arms *)
     && FingerprintPrecision.canonical_divergences
          (parse_exn "a = 1\nb = \"x\"\n")
        = [ FingerprintPrecision.Divergence_none ]
     && FingerprintPrecision.canonical_divergences
          (T.Table [ ("a", T.Float 1e21) ])
        = [ FingerprintPrecision.Divergence_float_spelling ]
     && FingerprintPrecision.canonical_divergences
          (parse_exn "d = 1979-05-27\n")
        = [ FingerprintPrecision.Divergence_datetime_shape ]
     && FingerprintPrecision.canonical_divergences
          (T.Table [ ("a", T.String "\b") ])
        = [ FingerprintPrecision.Divergence_escape_bf ]
     && FingerprintPrecision.canonical_divergences
          (T.Table [ ("a", T.Float 1e21); ("b", T.String "\012") ])
        = [ FingerprintPrecision.Divergence_float_spelling;
            FingerprintPrecision.Divergence_escape_bf ]);

  check "record origins key aliases exact"
    (let origins_of value =
       List.sort compare
         (FingerprintPrecision.record_origins
            ~include_path:(fun _ -> true) ~meta:"L1" value [])
     in
     origins_of (T.String "x") = []
     && origins_of (T.Table []) = []
     && origins_of (parse_exn "a = 1\narr = [10, 20]\n[b]\nc = \"s\"\n")
        = [ ("a", "L1"); ("arr.0", "L1"); ("arr.1", "L1"); ("b.c", "L1") ]
     && origins_of (parse_exn "rows = [{ x = 1 }, { x = 2 }]\n")
        = [ ("rows.0.x", "L1"); ("rows.1.x", "L1") ]
     (* toggle leaves: guardianv2/network_proxy record leaf+enabled *)
     && origins_of (parse_exn "[features]\nguardianv2 = true\n")
        = [ ("features.guardianv2", "L1");
            ("features.guardianv2.enabled", "L1") ]
     && origins_of (parse_exn "[features]\nnetwork_proxy = false\n")
        = [ ("features.network_proxy", "L1");
            ("features.network_proxy.enabled", "L1") ]
     && origins_of
          (parse_exn "[features]\nsend_message_to_user_async = true\n")
        = [ ("features.send_message_to_user_async", "L1");
            ("features.send_message_to_user_async.root_agent", "L1") ]
     (* other structured toggles record only the toggle field *)
     && origins_of (parse_exn "[features]\ncode_mode = true\n")
        = [ ("features.code_mode.enabled", "L1") ]
     && origins_of
          (parse_exn "[profiles.dev.features]\nguardianv2 = true\n")
        = [ ("profiles.dev.features.guardianv2", "L1");
            ("profiles.dev.features.guardianv2.enabled", "L1") ]
     (* non-boolean / unknown feature: plain leaf *)
     && origins_of (parse_exn "[features]\nguardianv2 = \"on\"\n")
        = [ ("features.guardianv2", "L1") ]
     && origins_of (parse_exn "[features]\nother = true\n")
        = [ ("features.other", "L1") ]
     (* include gates the leaf path, so a gated toggle records
        neither leaf nor toggle field *)
     && FingerprintPrecision.record_origins
          ~include_path:(fun path -> path <> [ "features"; "guardianv2" ])
          ~meta:"L1"
          (parse_exn "[features]\nguardianv2 = true\n")
          []
        = []
     (* later layer overwrites the same origin path *)
     && (let first =
           FingerprintPrecision.record_origins
             ~include_path:(fun _ -> true) ~meta:"L1"
             (parse_exn "a = 1\n") []
         in
         FingerprintPrecision.record_origins
           ~include_path:(fun _ -> true) ~meta:"L2"
           (parse_exn "a = 2\n") first
         = [ ("a", "L2") ])
     (* key aliases precise *)
     && FingerprintPrecision.config_key_aliases_precise
        = [ ([ "tui"; "whimsy" ], [ "tui"; "effects"; "starfield" ]);
            ( [ "memories"; "no_memories_if_mcp_or_web_search" ],
              [ "memories"; "disable_on_external_context" ] );
            ( [ "agents"; "max_threads" ],
              [ "agents"; "max_concurrent_threads_per_session" ] ) ]
     && FingerprintPrecision.normalize_key_aliases_precise
          (parse_exn "[tui]\nwhimsy = true\n")
        = parse_exn "[tui.effects]\nstarfield = true\n"
     && FingerprintPrecision.normalize_key_aliases_precise
          (parse_exn
             "[memories]\nno_memories_if_mcp_or_web_search = false\n\
              [agents]\nmax_threads = 4\n")
        = parse_exn
            "[memories]\ndisable_on_external_context = false\n\
             [agents]\nmax_concurrent_threads_per_session = 4\n"
     (* canonical already present: legacy dropped, canonical kept *)
     && FingerprintPrecision.normalize_key_aliases_precise
          (parse_exn
             "[agents]\nmax_threads = 4\n\
              max_concurrent_threads_per_session = 9\n")
        = parse_exn "[agents]\nmax_concurrent_threads_per_session = 9\n"
     (* non-table destination parent: legacy dropped silently *)
     && FingerprintPrecision.normalize_key_aliases_precise
          (parse_exn "[tui]\nwhimsy = true\neffects = \"flat\"\n")
        = parse_exn "[tui]\neffects = \"flat\"\n"
     && FingerprintPrecision.normalize_key_aliases_precise
          (parse_exn
             "[tui]\nwhimsy = true\n[tui.effects]\nstarfield = false\n")
        = parse_exn "[tui.effects]\nstarfield = false\n"
     (* subtrees outside legacy paths are untouched *)
     && FingerprintPrecision.normalize_key_aliases_precise
          (parse_exn "[profiles.dev.tui]\nwhimsy = true\n")
        = parse_exn "[profiles.dev.tui]\nwhimsy = true\n"
     (* arrays keep the same path for their elements *)
     && FingerprintPrecision.normalize_key_aliases_precise
          (T.Array [ parse_exn "[tui]\nwhimsy = true\n" ])
        = T.Array [ parse_exn "[tui.effects]\nstarfield = true\n" ]
     (* base aliases: only overlay-reached tables normalize *)
     && FingerprintPrecision.normalize_base_key_aliases_precise []
          (parse_exn
             "[memories]\nno_memories_if_mcp_or_web_search = false\n\
              [agents]\nmax_depth = 1\n")
          (parse_exn "[agents]\nmax_depth = 2\n")
        = parse_exn
            "[memories]\nno_memories_if_mcp_or_web_search = false\n\
             [agents]\nmax_depth = 1\n"
     && FingerprintPrecision.normalize_base_key_aliases_precise []
          (parse_exn "[tui]\nwhimsy = true\n")
          (parse_exn "[tui]\ntheme = \"x\"\n")
        = parse_exn "[tui.effects]\nstarfield = true\n"
     && FingerprintPrecision.normalize_base_key_aliases_precise []
          (parse_exn "[tui]\nwhimsy = true\n")
          (parse_exn "[other]\nx = 1\n")
        = parse_exn "[tui]\nwhimsy = true\n"
     && FingerprintPrecision.normalize_base_key_aliases_precise []
          (T.String "base") (T.Table [])
        = T.String "base");

  check "host name project root markers exact"
    (let norm = FingerprintPrecision.normalize_host_name_precise in
     let fqdn = FingerprintPrecision.normalize_fqdn_candidate in
     (* upstream host_name unit cases *)
     fqdn "runner-01.ci.example.com" = Some "runner-01.ci.example.com"
     && fqdn "runner-01" = None
     && fqdn "RUNNER-01.CI.EXAMPLE.COM."
        = Some "runner-01.ci.example.com"
     && norm "  Host.Example.COM...  " = Some "host.example.com"
     && norm "host. " = Some "host"
     (* trim runs before dot-strip: inner space survives *)
     && norm "host ." = Some "host "
     && norm "" = None && norm "   " = None && norm "..." = None
     && norm ". ." = Some ". "
     (* Unicode White_Space trim: NBSP, ideographic space, VT *)
     && norm "\xc2\xa0HOST.example\xc2\xa0" = Some "host.example"
     && norm "\xe3\x80\x80host\xe3\x80\x80" = Some "host"
     && norm "\x0bhost\x0b" = Some "host"
     (* U+200B is not White_Space and stays in the name *)
     && norm "\xe2\x80\x8bhost" = Some "\xe2\x80\x8bhost"
     (* to_ascii_lowercase leaves non-ASCII untouched *)
     && norm "\xc3\x84BC.example" = Some "\xc3\x84bc.example"
     && norm "my host" = Some "my host"
     (* State body now trims Unicode White_Space too (round 51) *)
     && State.normalize_host_name "\xc2\xa0HOST.example.\xc2\xa0"
        = Some "host.example"
     && State.normalize_host_name "\xe3\x80\x80host\xe3\x80\x80"
        = Some "host"
     (* overlong-encoded space is not a code point: no trim *)
     && State.normalize_host_name "\xe0\x80\xa0host"
        = Some "\xe0\x80\xa0host"
     && FingerprintPrecision.rust_trim "\xe0\x80\xa0host\xe0\x80\xa0"
        = "\xe0\x80\xa0host\xe0\x80\xa0"
     (* from_utf8_lossy maximal-subpart arms *)
     && FingerprintPrecision.utf8_lossy "host-\xc3\xa9" = "host-\xc3\xa9"
     && FingerprintPrecision.utf8_lossy "\xff" = "\xef\xbf\xbd"
     && FingerprintPrecision.utf8_lossy "\xe2\x82" = "\xef\xbf\xbd"
     && FingerprintPrecision.utf8_lossy "\xed\xa0\x80"
        = "\xef\xbf\xbd\xef\xbf\xbd\xef\xbf\xbd"
     && FingerprintPrecision.utf8_lossy "\xc0\xaf"
        = "\xef\xbf\xbd\xef\xbf\xbd"
     && FingerprintPrecision.utf8_lossy "a\xf0\x9f\x92b"
        = "a\xef\xbf\xbdb"
     && FingerprintPrecision.utf8_lossy "\xe0\x80\xa0"
        = "\xef\xbf\xbd\xef\xbf\xbd\xef\xbf\xbd"
     && FingerprintPrecision.os_host_name_of_kernel "RUNNER-01."
        = Some "runner-01"
     && FingerprintPrecision.os_host_name_of_kernel "\xff\xfe" = Some "\xef\xbf\xbd\xef\xbf\xbd"
     (* compute_host_name platform arms *)
     && FingerprintPrecision.compute_host_name
          ~platform:FingerprintPrecision.Host_unix ~kernel_bytes:"..."
          ~unix_canonames:[ Ok (Some "fqdn.example.com") ]
          ~windows_computer_name:(Error "unused")
        = None
     && FingerprintPrecision.compute_host_name
          ~platform:FingerprintPrecision.Host_unix
          ~kernel_bytes:"runner-01"
          ~unix_canonames:
            [ Error "dns"; Ok None; Ok (Some "short");
              Ok (Some "RUNNER-01.CI.EXAMPLE.COM.") ]
          ~windows_computer_name:(Error "unused")
        = Some "runner-01.ci.example.com"
     && FingerprintPrecision.compute_host_name
          ~platform:FingerprintPrecision.Host_unix
          ~kernel_bytes:"runner-01"
          ~unix_canonames:[ Error "dns"; Ok (Some "short") ]
          ~windows_computer_name:(Error "unused")
        = Some "runner-01"
     && FingerprintPrecision.compute_host_name
          ~platform:FingerprintPrecision.Host_windows
          ~kernel_bytes:"runner-01" ~unix_canonames:[]
          ~windows_computer_name:(Ok "Runner-01.Example.com")
        = Some "runner-01.example.com"
     && FingerprintPrecision.compute_host_name
          ~platform:FingerprintPrecision.Host_windows
          ~kernel_bytes:"runner-01" ~unix_canonames:[]
          ~windows_computer_name:(Ok "runner-01")
        = Some "runner-01"
     && FingerprintPrecision.compute_host_name
          ~platform:FingerprintPrecision.Host_windows
          ~kernel_bytes:"runner-01" ~unix_canonames:[]
          ~windows_computer_name:(Error "into_string")
        = Some "runner-01"
     && FingerprintPrecision.compute_host_name
          ~platform:FingerprintPrecision.Host_other
          ~kernel_bytes:"runner-01" ~unix_canonames:[]
          ~windows_computer_name:(Ok "runner-01.example.com")
        = Some "runner-01"
     (* LazyLock cache: computed once, None is cached too *)
     && (let cache = FingerprintPrecision.host_name_cache_create () in
         FingerprintPrecision.host_name_cached cache (fun () -> None)
         = None
         && FingerprintPrecision.host_name_cached cache
              (fun () -> Some "again")
            = None
         && cache.FingerprintPrecision.hnc_computations = 1)
     (* project_root_markers arms *)
     && State.default_project_root_markers = [ ".git" ]
     && State.project_root_markers_from_config (parse_exn "a = 1\n")
        = Ok None
     && State.project_root_markers_from_config (T.String "not a table")
        = Ok None
     && State.project_root_markers_from_config
          (parse_exn "project_root_markers = []\n")
        = Ok (Some [])
     && State.project_root_markers_from_config
          (parse_exn "project_root_markers = [\".git\", \"\", \"WORKSPACE\"]\n")
        = Ok (Some [ ".git"; ""; "WORKSPACE" ])
     && State.project_root_markers_from_config
          (parse_exn "project_root_markers = \".git\"\n")
        = Error "project_root_markers must be an array of strings"
     && State.project_root_markers_from_config
          (parse_exn "project_root_markers = [\".git\", 1]\n")
        = Error "project_root_markers must be an array of strings");


  (* ---- round 52: auth policy + announcements + tui gates +
     codex-home symlink exact ---- *)
  check "managed auth policy exact"
    (let pol methods workspaces =
       {
         Ext.allowed_login_methods = methods;
         Ext.allowed_chatgpt_workspaces = workspaces;
       }
     in
     let allowed policy forced forced_ws =
       Ext.allowed_login_methods policy ~forced_login_method:forced
         ~forced_workspaces:forced_ws
     in
     let allows policy method_ forced forced_ws =
       Ext.allows_login_method policy ~method_
         ~forced_login_method:forced ~forced_workspaces:forced_ws
     in
     let default = pol None None in
     (* fixed [api; chatgpt] order, duplicates in the allowlist
        do not duplicate the result *)
     allowed default None None = [ "api"; "chatgpt" ]
     && allowed (pol (Some [ "chatgpt"; "api" ]) None) None None
        = [ "api"; "chatgpt" ]
     && allowed (pol (Some [ "api"; "api" ]) None) None None = [ "api" ]
     && allowed (pol (Some []) None) None None = []
     && allowed (pol (Some [ "chatgpt" ]) None) None None = [ "chatgpt" ]
     (* forced method intersects, never widens *)
     && allowed default (Some "api") None = [ "api" ]
     && allowed default (Some "chatgpt") None = [ "chatgpt" ]
     && allowed (pol (Some [ "chatgpt" ]) None) (Some "api") None = []
     && not (allows default "chatgpt" (Some "api") None)
     && allows default "api" (Some "api") None
     (* workspace gate applies to chatgpt only; Some [] differs
        from None on either side *)
     && allowed (pol None (Some [])) None None = [ "api" ]
     && allowed (pol None (Some [ "ws" ])) None None
        = [ "api"; "chatgpt" ]
     && allowed default None (Some []) = [ "api" ]
     && allowed default None (Some [ "ws" ]) = [ "api"; "chatgpt" ]
     && allowed (pol None (Some [ "a" ])) None (Some [ "b" ]) = [ "api" ]
     && allows (pol None (Some [])) "api" None None
     (* effective workspaces: intersection keeps forced order and
        duplicates; one-sided lists pass through verbatim *)
     && Ext.effective_chatgpt_workspaces (pol None (Some [ "a"; "b" ]))
          (Some [ "b"; "a"; "b" ])
        = Some [ "b"; "a"; "b" ]
     && Ext.effective_chatgpt_workspaces default (Some [ "x"; "x" ])
        = Some [ "x"; "x" ]
     && Ext.effective_chatgpt_workspaces (pol None (Some [ "y"; "y" ]))
          None
        = Some [ "y"; "y" ]
     && Ext.effective_chatgpt_workspaces default None = None
     && Ext.effective_chatgpt_workspaces (pol None (Some [ "ws" ]))
          (Some [ "Ws" ])
        = Some []
     (* no trimming inside the policy itself: an empty-string or
        space workspace is still a workspace *)
     && allowed (pol None (Some [ "" ])) None (Some [ "" ])
        = [ "api"; "chatgpt" ]
     && Ext.effective_chatgpt_workspaces (pol None (Some [ " " ]))
          (Some [ " " ])
        = Some [ " " ]
     (* managed_auth_policy construction: workspace trim is Rust
        Unicode trim, blank entries drop, absent stays None while
        present-empty stays Some [] *)
     && (let req raw =
           {
             (Req.empty_requirements ~source:Req.Unknown) with
             Req.raw = parse_exn raw;
           }
         in
         let policy =
           Req.managed_auth_policy
             (req
                "allowed_login_methods = [\"chatgpt\", \"chatgpt\"]\n\
                 allowed_chatgpt_workspaces = [\"\xc2\xa0ws1\xe3\x80\x80\", \
                 \"\xc2\xa0\", \" ws2 \", \"\"]\n")
         in
         policy.Req.allowed_login_methods = Some [ "chatgpt"; "chatgpt" ]
         && policy.Req.allowed_chatgpt_workspaces = Some [ "ws1"; "ws2" ]
         && (Req.managed_auth_policy (req ""))
              .Req.allowed_chatgpt_workspaces
            = None
         && (Req.managed_auth_policy
               (req "allowed_chatgpt_workspaces = []\n"))
              .Req.allowed_chatgpt_workspaces
            = Some []));

  check "workspace announcements + tui gates exact"
    (let repeat n s = String.concat "" (List.init n (fun _ -> s)) in
     let ann id message title button_label =
       { Tui.id; Tui.message; Tui.title; Tui.button_label }
     in
     let validate = Tui.validate_workspace_announcements in
     validate [] = Ok ()
     && validate [ ann "a" "Notice" None None ] = Ok ()
     (* chars() counts code points: 500 two-byte and astral and
        combining-sequence arms sit exactly on the boundary *)
     && validate [ ann "a" (repeat 500 "\xc3\xa9") None None ] = Ok ()
     && validate [ ann "a" (repeat 501 "\xc3\xa9") None None ]
        = Error
            "workspace_announcements[0].message must be nonblank and \
             at most 500 characters"
     && validate
          [ ann "a" "Notice" (Some (repeat 100 "\xf0\x9d\x84\x9e")) None ]
        = Ok ()
     && validate
          [ ann "a" "Notice" None (Some (repeat 101 "\xf0\x9d\x84\x9e")) ]
        = Error
            "workspace_announcements[0].button_label must be nonblank \
             and at most 100 characters"
     && validate [ ann "a" (repeat 250 "e\xcc\x81") None None ] = Ok ()
     && validate [ ann "a" (repeat 251 "e\xcc\x81") None None ]
        = Error
            "workspace_announcements[0].message must be nonblank and \
             at most 500 characters"
     (* blank is Unicode White_Space trim; ZWSP / BOM are content *)
     && validate [ ann "\xc2\xa0" "Notice" None None ]
        = Error "workspace_announcements[0].id must be nonblank and unique"
     && validate [ ann "a" "\xe3\x80\x80" None None ]
        = Error
            "workspace_announcements[0].message must be nonblank and \
             at most 500 characters"
     && validate [ ann "\xe2\x80\x8b" "\xef\xbb\xbf" None None ] = Ok ()
     && validate [ ann "a" "Notice" (Some "") None ]
        = Error
            "workspace_announcements[0].title must be nonblank and at \
             most 100 characters"
     (* uniqueness is exact-string: case and padding differ *)
     && validate
          [ ann "a" "First" None None; ann "a" "Second" None None ]
        = Error "workspace_announcements[1].id must be nonblank and unique"
     && validate
          [ ann "a" "First" None None; ann " a " "Second" None None;
            ann "A" "Third" None None ]
        = Ok ()
     (* field order inside the validation loop: id, then message,
        title, button_label; duplicate beats its own blank message *)
     && validate [ ann " " " " (Some " ") (Some " ") ]
        = Error "workspace_announcements[0].id must be nonblank and unique"
     && validate [ ann "a" " " (Some " ") (Some " ") ]
        = Error
            "workspace_announcements[0].message must be nonblank and \
             at most 500 characters"
     && validate [ ann "a" "Notice" (Some " ") (Some " ") ]
        = Error
            "workspace_announcements[0].title must be nonblank and at \
             most 100 characters"
     && validate
          [ ann "a" "First" None None; ann "a" " " None None ]
        = Error "workspace_announcements[1].id must be nonblank and unique"
     (* requirements validator: the whole vec deserializes before
        any semantic validation, structural errors in document
        order, unknown keys ignored *)
     && (let req_validate src =
           match T.get "workspace_announcements" (parse_exn src) with
           | Some value -> Req.validate_workspace_announcements value
           | None -> Error "absent"
         in
         req_validate
           "workspace_announcements = [{ id = ' ', message = 'x' }, \
            'nope']\n"
         = Error
             "workspace_announcements[1] must be a table with id and \
              message"
         && req_validate
              "workspace_announcements = [{ id = 'a', message = ' ', \
               title = 1 }]\n"
            = Error "workspace_announcements[0].title must be a string"
         && req_validate
              "workspace_announcements = [{ title = 1, id = 2, \
               message = 'x' }]\n"
            = Error "workspace_announcements[0].title must be a string"
         && req_validate
              "workspace_announcements = [{ message = 1, id = 2 }]\n"
            = Error "workspace_announcements[0].message must be a string"
         && req_validate "workspace_announcements = [{}]\n"
            = Error "workspace_announcements[0].id must be a string"
         && req_validate
              "workspace_announcements = [{ id = 'a', message = 'x', \
               extra = 1 }]\n"
            = Ok ()
         && req_validate "workspace_announcements = []\n" = Ok ()
         && Req.validate_workspace_announcements (T.Integer 7L)
            = Error
                "invalid type: integer `7`, expected a list for \
                 `workspace_announcements`")
     (* effects / rendering: serde(default) struct, every field
        defaults true and flips independently; unknown keys are
        serde-ignored (deny_unknown_fields is schemars-only) *)
     && Tui.default_tui_effects
        = {
            Tui.starfield = true;
            shimmer = true;
            welcome = true;
            effort = true;
            progress = true;
            title = true;
          }
     && Tui.default_tui_rendering
        = { Tui.mermaid = true; math = true; tables = true; lists = true }
     && Tui.decode_tui_effects (T.Table [])
        = Tui.default_tui_effects
     && Tui.decode_tui_effects
          (parse_exn
             "starfield = false\nshimmer = false\nwelcome = false\n\
              effort = false\nprogress = false\ntitle = false\n")
        = {
            Tui.starfield = false;
            shimmer = false;
            welcome = false;
            effort = false;
            progress = false;
            title = false;
          }
     && Tui.decode_tui_rendering
          (parse_exn "mermaid = false\ntables = false\n")
        = { Tui.mermaid = false; math = true; tables = false; lists = true }
     && (let decode src =
           match T.parse src with
           | Ok v -> Ty.decode v
           | Error e -> Error { Ty.path = []; message = e.message }
         in
         let err_path src =
           match decode src with
           | Error e -> Some (e.Ty.path, e.Ty.message)
           | Ok _ -> None
         in
         let ok src = match decode src with Ok _ -> true | Error _ -> false in
         ok "[tui.effects]\nunknown_effect = true\n"
         && ok "[tui.rendering]\nunknown_renderer = false\n"
         && err_path "[tui]\neffects = \"x\"\n"
            = Some
                ( [ "tui"; "effects" ],
                  "invalid type: string \"x\", expected struct TuiEffects" )
         && err_path "[tui.rendering]\nmath = 1\n"
            = Some
                ( [ "tui"; "rendering"; "math" ],
                  "invalid type: integer `1`, expected a boolean" )
         (* mouse scroll: integer speeds deserialize as f64, the
            custom finite-positive wording beats the type wording
            for inf/nan, a string is a plain f64 type error *)
         && ok "[tui]\nmouse_scroll_speed = 2\n"
         && ok "[tui]\nmouse_scroll_speed = 0.5\n"
         && err_path "[tui]\nmouse_scroll_speed = 0\n"
            = Some
                ( [ "tui"; "mouse_scroll_speed" ],
                  "tui.mouse_scroll_speed must be a finite positive \
                   number" )
         && err_path "[tui]\nmouse_scroll_speed = inf\n"
            = Some
                ( [ "tui"; "mouse_scroll_speed" ],
                  "tui.mouse_scroll_speed must be a finite positive \
                   number" )
         && err_path "[tui]\nmouse_scroll_speed = nan\n"
            = Some
                ( [ "tui"; "mouse_scroll_speed" ],
                  "tui.mouse_scroll_speed must be a finite positive \
                   number" )
         && err_path "[tui]\nmouse_scroll_speed = \"fast\"\n"
            = Some
                ( [ "tui"; "mouse_scroll_speed" ],
                  "invalid type: string \"fast\", expected f64" ))
     && Tui.validate_mouse_scroll_speed (Some 5e-324) = Ok (Some 5e-324)
     && Tui.validate_mouse_scroll_speed (Some (-0.0))
        = Error "tui.mouse_scroll_speed must be a finite positive number");

  check "allowed symlinked codex home exact"
    (let user ?profile src =
       State.layer_entry
         (LayerSource.User { file = "/u/config.toml"; profile })
         (parse_exn src)
     in
     let stack layers =
       { State.layers; State.user_config_generation = 0L }
     in
     let resolve layers env ?(cwd = Some "/work/proj")
         ?(home = Some "/home/u") ?(canon = fun _ -> Some "/real/home") () =
       State.allowed_symlinked_codex_home_with_facts ~stack:(stack layers)
         ~codex_home:"/real/home" ~env_codex_home:env ~cwd ~home_dir:home
         ~canonicalize:canon
     in
     let on = [ user "allow_symlinked_codex_home = true\n" ] in
     (* opt-in source: only the first enabled plain user layer *)
     resolve [] (Some "/alias/home") () = None
     && resolve
          [ State.layer_entry
              (LayerSource.Project { dot_codex_folder = "/p/.codex" })
              (parse_exn "allow_symlinked_codex_home = true\n") ]
          (Some "/alias/home") ()
        = None
     && resolve
          [ user ~profile:"work" "allow_symlinked_codex_home = true\n" ]
          (Some "/alias/home") ()
        = None
     && resolve [ user "allow_symlinked_codex_home = false\n" ]
          (Some "/alias/home") ()
        = None
     && resolve
          [ user "model = \"x\"\n";
            user "allow_symlinked_codex_home = true\n" ]
          (Some "/alias/home") ()
        = None
     && resolve
          [ State.layer_entry_disabled
              (LayerSource.User { file = "/u/config.toml"; profile = None })
              (parse_exn "allow_symlinked_codex_home = true\n")
              "untrusted";
            user "allow_symlinked_codex_home = false\n" ]
          (Some "/alias/home") ()
        = None
     && resolve
          [ State.layer_entry_disabled
              (LayerSource.User { file = "/u/config.toml"; profile = None })
              (parse_exn "allow_symlinked_codex_home = false\n")
              "untrusted";
            user "allow_symlinked_codex_home = true\n" ]
          (Some "/alias/home") ()
        = Some "/alias/home"
     && resolve [ user "allow_symlinked_codex_home = \"true\"\n" ]
          (Some "/alias/home") ()
        = None
     && resolve [ user "allow_symlinked_codex_home = 1\n" ]
          (Some "/alias/home") ()
        = None
     && resolve [ user "[nested]\nallow_symlinked_codex_home = true\n" ]
          (Some "/alias/home") ()
        = None
     (* alias fallback: no env, empty env, canonical mismatch or
        failure all keep the resolved home *)
     && resolve on None () = Some "/real/home"
     && resolve on (Some "") () = Some "/real/home"
     && resolve on (Some "/alias/home") ~canon:(fun _ -> Some "/elsewhere")
          ()
        = Some "/real/home"
     && resolve on (Some "/alias/home") ~canon:(fun _ -> None) ()
        = Some "/real/home"
     && resolve on (Some "/alias/home") () = Some "/alias/home"
     (* from_absolute_path normalization before canonicalize *)
     && resolve on (Some "/alias//./sub/../home/") () = Some "/alias/home"
     && resolve on (Some "/../alias/home") () = Some "/alias/home"
     && resolve on (Some "/") ~canon:(fun _ -> Some "/real/home") ()
        = Some "/"
     (* relative aliases absolutize against the cwd; without a cwd
        they drop, absolute aliases do not need one *)
     && resolve on (Some "link/home") () = Some "/work/proj/link/home"
     && resolve on (Some "../home") () = Some "/work/home"
     && resolve on (Some "link/home") ~cwd:None () = Some "/real/home"
     && resolve on (Some "/alias/home") ~cwd:None () = Some "/alias/home"
     (* "~" expansion: bare and "~/..." only, extra slashes fold,
        "~user" and a missing home stay literal-relative *)
     && resolve on (Some "~/link") () = Some "/home/u/link"
     && resolve on (Some "~") () = Some "/home/u"
     && resolve on (Some "~//link") () = Some "/home/u/link"
     && resolve on (Some "~other/link") () = Some "/work/proj/~other/link"
     && resolve on (Some "~/link") ~home:None ()
        = Some "/work/proj/~/link");


  (* ---- round 53: constraint.rs + feature_policy.rs +
     project_trust.rs exact ---- *)
  check "constrained exact validator normalizer clone debug"
    (let invalid candidate allowed =
       Req.Invalid_value
         {
           field_name = "<unknown>";
           candidate;
           allowed;
           requirement_source = Req.Unknown;
         }
     in
     let positive v =
       if v > 0 then Ok () else Error (invalid (string_of_int v) "positive values")
     in
     (* allow_any / allow_any_from_default / allow_only (upstream tests) *)
     let any = Req.constrained_allow_any 5 in
     Req.constrained_set any (-10) = Ok ()
     && Req.constrained_get any = -10
     && Req.constrained_can_set any 999 = Ok ()
     && Req.constrained_get (Req.constrained_allow_any_from_default 0) = 0
     && Req.constrained_get (Req.constrained_allow_any_from_default "") = ""
     &&
     (let only = Req.constrained_allow_only ~show:string_of_int 5 in
      Req.constrained_set only 5 = Ok ()
      && Req.constrained_set only 6 = Error (invalid "6" "[5]")
      && Req.constrained_can_set only 6 = Error (invalid "6" "[5]")
      && Req.constrained_get only = 5)
     &&
     (let only =
        Req.constrained_allow_only ~show:(fun s -> "\"" ^ s ^ "\"") "a"
      in
      (match Req.constrained_set only "b" with
       | Error e ->
           Req.constraint_error_to_string e
           = "invalid value for `<unknown>`: `\"b\"` is not in the allowed \
              set [\"a\"] (set by <unspecified>)"
       | Ok () -> false)
      && Req.constrained_get only = "a")
     (* new rejects the initial value; set/can_set leave the old one *)
     && (match Req.constrained_new 0 positive with
         | Error e -> e = invalid "0" "positive values"
         | Ok _ -> false)
     &&
     (match Req.constrained_new 1 positive with
      | Error _ -> false
      | Ok c ->
          Req.constrained_can_set c 2 = Ok ()
          && Req.constrained_can_set c (-1)
             = Error (invalid "-1" "positive values")
          && Req.constrained_get c = 1
          && Req.constrained_set c (-5)
             = Error (invalid "-5" "positive values")
          && Req.constrained_get c = 1
          && Req.constrained_set c 3 = Ok () && Req.constrained_get c = 3)
     (* normalizer on init and set; can_set probes the raw candidate *)
     &&
     (match Req.constrained_normalized (-1) (fun v -> max v 0) with
      | Error _ -> false
      | Ok c ->
          Req.constrained_get c = 0
          && Req.constrained_set c (-5) = Ok ()
          && Req.constrained_get c = 0
          && Req.constrained_set c 10 = Ok ()
          && Req.constrained_get c = 10
          && Req.constrained_add_validator c (fun v ->
                 if v >= 0 then Ok ()
                 else Error (Req.constraint_error_empty_field "value"))
             = Ok ()
          && Req.constrained_can_set c (-1)
             = Error (Req.Empty_field { field_name = "value" })
          && Req.constrained_set c (-1) = Ok ()
          && Req.constrained_get c = 0)
     (* add_validator composes in order, first failure wins, and a
        validator the current value fails is not installed *)
     &&
     (match
        Req.constrained_new 5 (fun v ->
            if v = 5 then Ok ()
            else Error (Req.constraint_error_empty_field "first"))
      with
      | Error _ -> false
      | Ok c ->
          Req.constrained_add_validator c (fun v ->
              if v = 5 then Ok ()
              else Error (Req.constraint_error_empty_field "second"))
          = Ok ()
          && Req.constrained_can_set c 6
             = Error (Req.Empty_field { field_name = "first" }))
     &&
     (match Req.constrained_new 5 positive with
      | Error _ -> false
      | Ok c ->
          Req.constrained_add_validator c (fun v ->
              if v <= 3 then Ok ()
              else Error (Req.constraint_error_empty_field "cap"))
          = Error (Req.Empty_field { field_name = "cap" })
          && Req.constrained_can_set c 7 = Ok ()
          && Req.constrained_set c 7 = Ok () && Req.constrained_get c = 7)
     (* clone: value copies, validator shared at clone time, later
        add_validator and set stay per-copy *)
     &&
     (match Req.constrained_new 4 positive with
      | Error _ -> false
      | Ok c ->
          let copy = Req.constrained_clone c in
          Req.constrained_set copy (-2)
          = Error (invalid "-2" "positive values")
          && Req.constrained_set copy 9 = Ok ()
          && Req.constrained_get c = 4 && Req.constrained_get copy = 9
          && Req.constrained_add_validator copy (fun v ->
                 if v <= 9 then Ok ()
                 else Error (Req.constraint_error_empty_field "cap"))
             = Ok ()
          && Req.constrained_can_set c 10 = Ok ()
          && Req.constrained_can_set copy 10
             = Error (Req.Empty_field { field_name = "cap" }))
     (* Debug shows only the value; equality compares only the value *)
     && Req.constrained_debug ~show:string_of_int
          (Req.constrained_allow_any 5)
        = "Constrained { value: 5 }"
     && Req.constrained_debug ~show:(fun s -> "\"" ^ s ^ "\"")
          (Req.constrained_allow_only ~show:(fun s -> s) "x")
        = "Constrained { value: \"x\" }"
     && Req.constrained_eq ( = ) (Req.constrained_allow_any 5)
          (Req.constrained_allow_only ~show:string_of_int 5)
     && not
          (Req.constrained_eq ( = ) (Req.constrained_allow_any 5)
             (Req.constrained_allow_any 6))
     (* every ConstraintError Display arm, verbatim *)
     && Req.constraint_error_to_string
          (Req.Feature_not_allowed { key = "apps" })
        = "feature `features.apps` is not allowed by the host"
     && Req.constraint_error_to_string
          (Req.Auto_review_required { model = "gpt-x" })
        = "To use model `gpt-x`, you need to use auto review."
     && Req.constraint_error_to_string (Req.constraint_error_empty_field "model")
        = "field `model` cannot be empty"
     && Req.constraint_error_to_string
          (Req.Exec_policy_parse
             { requirement_source = Req.Unknown; reason = "bad rule" })
        = "invalid rules in requirements (set by <unspecified>): bad rule"
     && Req.constraint_error_to_string
          (Req.Mcp_server_requirement_parse
             {
               server_name = "srv";
               requirement_source =
                 Req.System_requirements_toml { file = "/etc/req.toml" };
               reason = "nope";
             })
        = "invalid requirement for MCP server `srv` (set by \
           /etc/req.toml): nope"
     && Req.constraint_error_io_kind (Req.constraint_error_empty_field "x")
        = "InvalidInput");

  check "feature policy exact blocked filter validate warnings"
    (let denied =
       [
         "apps"; "hooks"; "multi_agent"; "memories"; "chronicle";
         "unified_exec"; "experimental_windows_sandbox";
         "exec_permission_approvals"; "web_search_request";
         "image_generation";
       ]
     in
     let allows k = not (List.mem k denied) in
     (* feature_for_key resolution: canonical, aliases, non-features *)
     Ext.canonical_feature_key "apps" = Some "apps"
     && Ext.canonical_feature_key "guardianv2.thread_context"
        = Some "guardianv2.thread_context"
     && List.map Ext.canonical_feature_key
          [
            "connectors"; "enable_experimental_windows_sandbox";
            "experimental_use_unified_exec_tool"; "request_permissions";
            "web_search"; "imagegenext"; "collab"; "memory_tool";
            "telepathy"; "codex_hooks";
          ]
        = List.map
            (fun k -> Some k)
            [
              "apps"; "experimental_windows_sandbox"; "unified_exec";
              "exec_permission_approvals"; "web_search_request";
              "image_generation"; "multi_agent"; "memories"; "chronicle";
              "hooks";
            ]
     && Ext.canonical_feature_key "tool_registry" = None
     && Ext.canonical_feature_key "no_such_feature" = None
     && Ext.canonical_feature_key "Apps" = None
     && Ext.canonical_feature_key "" = None
     (* blocked_request value arms: only boolean false opts out *)
     && Ext.blocked_feature_keys ~allows
          (T.Table
             [
               ("apps", T.Boolean true);
               ("hooks", T.Boolean false);
               ("multi_agent", T.Table [ ("enabled", T.Boolean false) ]);
               ("memories", T.String "yes");
               ("chronicle", T.Integer 1L);
               ("unified_exec", T.Array []);
               ("no_such_feature", T.Boolean true);
               ("tool_registry", T.Table [ ("enabled", T.Boolean true) ]);
               ("connectors", T.Boolean true);
               ("goals", T.Boolean true);
             ])
        = [ "apps"; "multi_agent"; "memories"; "chronicle"; "unified_exec";
            "connectors" ]
     && Ext.blocked_feature_keys ~allows (T.Boolean true) = []
     && Ext.blocked_feature_keys ~allows (T.Table []) = []
     (* filter: raw removed keys in document order, [features] keeps
        its top-level position, everything else untouched *)
     &&
     (let config =
        T.Table
          [
            ("model", T.String "m");
            ( "features",
              T.Table
                [
                  ("connectors", T.Boolean true);
                  ("goals", T.Boolean true);
                  ("apps", T.Boolean false);
                  ("unknown_key", T.Boolean true);
                ] );
            ("profile", T.String "p");
          ]
      in
      Ext.filter_feature_settings ~allows config
      = ( T.Table
            [
              ("model", T.String "m");
              ( "features",
                T.Table
                  [
                    ("goals", T.Boolean true);
                    ("apps", T.Boolean false);
                    ("unknown_key", T.Boolean true);
                  ] );
              ("profile", T.String "p");
            ],
          [ "connectors" ] ))
     && Ext.filter_feature_settings ~allows
          (parse_exn "features = true\nmodel = \"m\"\n")
        = (parse_exn "features = true\nmodel = \"m\"\n", [])
     && Ext.filter_feature_settings ~allows (parse_exn "model = \"m\"\n")
        = (parse_exn "model = \"m\"\n", [])
     && Ext.filter_feature_settings ~allows (T.String "x")
        = (T.String "x", [])
     && Ext.filter_feature_settings ~allows
          (T.Table [ ("features", T.Table [ ("apps", T.Boolean true) ]) ])
        = (T.Table [ ("features", T.Table []) ], [ "apps" ])
     (* blocked_requests: sorted canonical dedup, disabled and
        editing layers skipped (editing by name, so both same-name
        layers go), non-table features ignored *)
     &&
     (let layer name disabled src = (name, disabled, parse_exn src) in
      let layers =
        [
          layer "system" false "[features]\nconnectors = true\nhooks = true\n";
          layer "user" false "[features]\napps = true\nmemories = true\n";
          layer "user" false "[features]\nchronicle = true\n";
          layer "project" true "[features]\nmulti_agent = true\n";
          layer "session" false "features = true\n";
          layer "cloud" false "[features]\ngoals = true\nunknown_key = true\n";
        ]
      in
      Ext.feature_policy_blocked_keys ~allows ~layers
        ~editing_user_layer:(Some "user")
      = [ "apps"; "hooks" ]
      && Ext.feature_policy_blocked_keys ~allows ~layers
           ~editing_user_layer:None
         = [ "apps"; "chronicle"; "hooks"; "memories" ]
      && Ext.feature_policy_warnings ~allows ~layers
         = [
             "Ignoring `features.apps` because the host does not allow it.";
             "Ignoring `features.chronicle` because the host does not \
              allow it.";
             "Ignoring `features.hooks` because the host does not allow it.";
             "Ignoring `features.memories` because the host does not \
              allow it.";
           ]
      (* validate_requests: requirements pins merge in, first sorted
         canonical key reported as InvalidData *)
      && Ext.feature_policy_validate_requests ~allows ~layers
           ~editing_user_layer:(Some "user")
           ~requirements_entries:
             [ ("telepathy", true); ("goals", true); ("unknown_key", true);
               ("collab", false) ]
         = Error
             ( "InvalidData",
               "feature `features.apps` is not allowed by the host" )
      && Ext.feature_policy_validate_requests ~allows ~layers:[]
           ~editing_user_layer:None
           ~requirements_entries:[ ("telepathy", true) ]
         = Error
             ( "InvalidData",
               "feature `features.chronicle` is not allowed by the host" )
      && Ext.feature_policy_validate_requests ~allows ~layers:[]
           ~editing_user_layer:None
           ~requirements_entries:
             [ ("telepathy", false); ("unknown_key", true);
               ("tool_registry", true); ("goals", true) ]
         = Ok ()
      && Ext.feature_policy_validate_requests ~allows:(fun _ -> true)
           ~layers ~editing_user_layer:None ~requirements_entries:[]
         = Ok ()));

  check "project trust exact lookup keys order case"
    (let keys convention cwd repo =
       (LT.project_trust_lookup_from_paths convention cwd repo).LT.lookup_keys
     in
     let path original canonical = { LT.original; LT.canonical } in
     (* from_paths key order: cwd canonical, cwd original, repo
        canonical, repo original; equal/missing canonical adds none *)
     keys LT.Posix (path "/alias/src" (Some "/repo/src"))
       (Some (path "/alias" (Some "/repo")))
     = [ "/repo/src"; "/alias/src"; "/repo"; "/alias" ]
     && keys LT.Posix (path "/a" None) None = [ "/a" ]
     && keys LT.Posix (path "/a" (Some "/a")) None = [ "/a" ]
     && keys LT.Posix (path "/a" (Some "")) None = [ ""; "/a" ]
     && keys LT.Windows (path "C:\\Repo" (Some "c:\\repo")) None
        = [ "c:\\repo" ]
     && keys LT.Windows (path "C:\\REPO\\Sub" None)
          (Some (path "C:\\Repo" (Some "D:\\Canon")))
        = [ "c:\\repo\\sub"; "d:\\canon"; "c:\\repo" ]
     (* windows folds ASCII only; posix keeps case *)
     && keys LT.Windows (path "C:\\\195\132BC" None) None
        = [ "c:\\\195\132bc" ]
     && keys LT.Posix (path "/Repo/SRC" None) None = [ "/Repo/SRC" ]
     (* upstream posix order, removing the winner each time; an
        entry without a trust level still wins *)
     &&
     (let lookup =
        LT.project_trust_lookup_from_paths LT.Posix
          (path "/alias/src" (Some "/repo/src"))
          (Some (path "/alias" (Some "/repo")))
      in
      let entries =
        [
          ("/repo/src", None);
          ("/alias/src", Some "trusted");
          ("/repo", Some "untrusted");
          ("/alias", Some "trusted");
        ]
      in
      LT.get_active_project_for_lookup entries lookup
      = Some ("/repo/src", None)
      && LT.get_active_project_for_lookup (List.tl entries) lookup
         = Some ("/alias/src", Some "trusted")
      && LT.get_active_project_for_lookup
           [ ("/repo", Some "untrusted"); ("/alias", Some "trusted") ]
           lookup
         = Some ("/repo", Some "untrusted")
      && LT.get_active_project_for_lookup [ ("/alias", Some "trusted") ]
           lookup
         = Some ("/alias", Some "trusted")
      && LT.get_active_project_for_lookup [] lookup = None
      && LT.get_active_project_for_lookup
           [ ("/Repo/src", Some "trusted") ] lookup
         = None)
     (* upstream windows order: exact normalized key, then the
        smallest case-variant candidate *)
     &&
     (let lookup =
        LT.project_trust_lookup_from_paths LT.Windows
          (path "C:\\Repo" None) None
      in
      let entries =
        [
          ("c:\\repo", "exact"); ("C:\\REPO", "upper");
          ("C:\\Repo", "mixed");
        ]
      in
      LT.get_active_project_for_lookup entries lookup
      = Some ("c:\\repo", "exact")
      && LT.get_active_project_for_lookup (List.tl entries) lookup
         = Some ("C:\\REPO", "upper")
      && LT.get_active_project_for_lookup [ ("C:\\Repo", "mixed") ] lookup
         = Some ("C:\\Repo", "mixed")
      && LT.get_active_project_for_lookup [ ("c:\\repo\\", "slash") ] lookup
         = None)
     (* spellings stay literal: trailing separator, empty key *)
     && LT.get_active_project_for_lookup [ ("/repo", "x") ]
          (LT.project_trust_lookup_from_paths LT.Posix
             (path "/repo/" None) None)
        = None
     && LT.get_active_project_for_lookup [ ("/repo/", "x") ]
          (LT.project_trust_lookup_from_paths LT.Posix
             (path "/repo/" None) None)
        = Some ("/repo/", "x")
     && LT.get_active_project_for_lookup [ ("", "empty") ]
          (LT.project_trust_lookup_from_paths LT.Posix (path "" None) None)
        = Some ("", "empty")
     (* the typed ConfigToml arm agrees, cwd entry without a trust
        level beating the repo root, windows folding included *)
     &&
     (match
        Ty.decode
          (parse_exn
             "[projects.\"/alias/src\"]\n\
              [projects.\"/repo\"]\ntrust_level = \"untrusted\"\n\
              [projects.\"C:\\\\REPO\"]\ntrust_level = \"trusted\"\n")
      with
      | Error _ -> false
      | Ok cfg ->
          Ty.get_active_project cfg ~cwd:"/alias/src"
            ~cwd_canonical:(Some "/repo/src") ~repo_root:(Some "/alias")
            ~repo_root_canonical:(Some "/repo")
          = Some { Ty.trust_level = None }
          && Ty.get_active_project cfg ~cwd:"/elsewhere"
               ~cwd_canonical:None ~repo_root:(Some "/alias")
               ~repo_root_canonical:(Some "/repo")
             = Some { Ty.trust_level = Some Ty.Untrusted }
          && Ty.get_active_project_for_convention Ty.Trust_windows cfg
               ~cwd:"c:\\repo" ~cwd_canonical:None ~repo_root:None
               ~repo_root_canonical:None
             = Some { Ty.trust_level = Some Ty.Trusted }
          && Ty.get_active_project cfg ~cwd:"/REPO" ~cwd_canonical:None
               ~repo_root:None ~repo_root_canonical:None
             = None));

  (* ---- round 54: plugin_edit / marketplace_edit / mcp_edit exact ---- *)
  let edit_root =
    Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "occx-config54-%d" (Unix.getpid ()))
  in
  (try Unix.mkdir edit_root 0o755 with Unix.Unix_error _ -> ());
  let edit_home name =
    let dir = Filename.concat edit_root name in
    (try Unix.mkdir dir 0o755 with Unix.Unix_error _ -> ());
    dir
  in
  let write_at path contents =
    let oc = open_out_bin path in
    output_string oc contents;
    close_out oc
  in
  let read_at path =
    let ic = open_in_bin path in
    let contents = really_input_string ic (in_channel_length ic) in
    close_in ic;
    contents
  in
  let config_at home = Filename.concat home "config.toml" in
  let valid_toml text =
    match T.parse text with Ok _ -> true | Error _ -> false
  in
  check "round54 plugin_edit exact"
    ((* fresh entry: quoted vs bare key spelling, exact rendering *)
     Edit.set_plugin_enabled_text "" "demo@market" true
     = ("[plugins.\"demo@market\"]\nenabled = true\n", true)
     && Edit.set_plugin_enabled_text "" "demo" false
        = ("[plugins.demo]\nenabled = false\n", true)
     && Edit.set_plugin_enabled_text "" "a.b c" true
        = ("[plugins.\"a.b c\"]\nenabled = true\n", true)
     (* a set always mutates, even to the same value, and the
        value decor (spacing + trailing comment) survives *)
     && Edit.set_plugin_enabled_text
          "[plugins.\"d@m\"]\nenabled    =    false # hi\nsource = \"/tmp/p\"\n"
          "d@m" true
        = ( "[plugins.\"d@m\"]\nenabled    =    true # hi\nsource = \"/tmp/p\"\n",
            true )
     && Edit.set_plugin_enabled_text "[plugins.\"d@m\"]\nenabled = true\n"
          "d@m" true
        = ("[plugins.\"d@m\"]\nenabled = true\n", true)
     (* non-boolean enabled is replaced; sibling fields keep order *)
     && (let text, mutated =
           Edit.set_plugin_enabled_text
             "[plugins.\"d@m\"]\nsource = \"/tmp/p\"\nenabled = \"yes\"\n"
             "d@m" false
         in
         mutated
         && Edit.get_value text [ "plugins"; "d@m" ]
            = Some
                (T.Table
                   [
                     ("source", T.String "/tmp/p");
                     ("enabled", T.Boolean false);
                   ]))
     (* non-table [plugins] / entry values convert to tables *)
     && (let text, mutated =
           Edit.set_plugin_enabled_text "plugins = \"x\"\nmodel = \"a\"\n"
             "d@m" true
         in
         mutated && valid_toml text
         && Edit.get_value text [ "plugins"; "d@m"; "enabled" ]
            = Some (T.Boolean true)
         && Edit.get_value text [ "model" ] = Some (T.String "a"))
     && (let text, mutated =
           Edit.set_plugin_enabled_text "plugins = [{ name = \"x\" }]\n"
             "d@m" true
         in
         mutated && valid_toml text
         && Edit.get_value text [ "plugins"; "d@m"; "enabled" ]
            = Some (T.Boolean true))
     && (let text, mutated =
           Edit.set_plugin_enabled_text "[plugins]\n\"d@m\" = \"x\"\n" "d@m"
             true
         in
         mutated && valid_toml text
         && Edit.get_value text [ "plugins"; "d@m"; "enabled" ]
            = Some (T.Boolean true))
     (* inline entry keeps its other fields *)
     && (let text, mutated =
           Edit.set_plugin_enabled_text
             "[plugins]\n\"d@m\" = { source = \"/tmp/p\", enabled = false }\n"
             "d@m" true
         in
         mutated
         && Edit.get_value text [ "plugins"; "d@m" ]
            = Some
                (T.Table
                   [
                     ("source", T.String "/tmp/p");
                     ("enabled", T.Boolean true);
                   ]))
     (* array-of-tables ancestors are not tables: no-op, no write *)
     && Edit.set_plugin_enabled_text "[[plugins]]\nname = \"x\"\n" "d@m" true
        = ("[[plugins]]\nname = \"x\"\n", false)
     && Edit.set_plugin_enabled_text
          "[[plugins.\"d@m\"]]\nenabled = false\n" "d@m" true
        = ("[[plugins.\"d@m\"]]\nenabled = false\n", false)
     (* dotted ancestor assignment edits in place *)
     && Edit.set_plugin_enabled_text "plugins.\"d@m\".enabled = false\n"
          "d@m" true
        = ("plugins.\"d@m\".enabled = true\n", true)
     (* clear: last plugin empties the document; other roots stay *)
     && Edit.clear_plugin_text "[plugins.\"d@m\"]\nenabled = true\n" "d@m"
        = ("", true)
     && Edit.clear_plugin_text
          "model = \"a\"\n\n[plugins.\"d@m\"]\nenabled = true\n" "d@m"
        = ("model = \"a\"\n", true)
     && (let text, mutated =
           Edit.clear_plugin_text
             "[plugins]\n\n[plugins.\"d@m\"]\nenabled = true\n" "d@m"
         in
         mutated && Edit.get_value text [ "plugins" ] = Some (T.Table []))
     (* clear through inline / dotted / array-of-tables entry *)
     && (let text, mutated =
           Edit.clear_plugin_text
             "plugins = { \"d@m\" = { enabled = true }, \"e@f\" = { enabled = false } }\n"
             "d@m"
         in
         mutated
         && Edit.get_value text [ "plugins" ]
            = Some
                (T.Table
                   [
                     ( "e@f",
                       T.Table [ ("enabled", T.Boolean false) ] );
                   ]))
     && Edit.clear_plugin_text
          "plugins = { \"d@m\" = { enabled = true } }\n" "d@m"
        = ("", true)
     && (let text, mutated =
           Edit.clear_plugin_text
             "plugins.\"d@m\".enabled = true\nmodel = \"a\"\n" "d@m"
         in
         mutated && Edit.get_value text [ "plugins" ] = None
         && Edit.get_value text [ "model" ] = Some (T.String "a"))
     && Edit.clear_plugin_text "[[plugins.\"d@m\"]]\nenabled = true\n"
          "d@m"
        = ("", true)
     (* clear no-ops: missing entry, scalar / AoT [plugins] *)
     && Edit.clear_plugin_text
          "plugins = { \"e@f\" = { enabled = false } }\n" "d@m"
        = ("plugins = { \"e@f\" = { enabled = false } }\n", false)
     && Edit.clear_plugin_text "plugins = \"x\"\n" "d@m"
        = ("plugins = \"x\"\n", false)
     && Edit.clear_plugin_text "[[plugins]]\nname = \"x\"\n" "d@m"
        = ("[[plugins]]\nname = \"x\"\n", false)
     && Edit.clear_plugin_text "model = \"a\"\n" "d@m"
        = ("model = \"a\"\n", false)
     (* file level: empty edits touch nothing, even a bad config *)
     && (let home = Filename.concat edit_root "plugin-empty" in
         Edit.apply_user_plugin_config_edits ~codex_home:home [] = Ok ()
         && not (Sys.file_exists home))
     && (let home = edit_home "plugin-empty-bad" in
         write_at (config_at home) "plugins = [\n";
         Edit.apply_user_plugin_config_edits ~codex_home:home [] = Ok ()
         && read_at (config_at home) = "plugins = [\n")
     (* set creates a nested home; clear-missing creates no file *)
     && (let home =
           Filename.concat (edit_home "plugin-nested") "deep/home"
         in
         Edit.set_user_plugin_enabled ~codex_home:home
           ~plugin_key:"demo@market" ~enabled:true
         = Ok ()
         && read_at (config_at home)
            = "[plugins.\"demo@market\"]\nenabled = true\n")
     && (let home = edit_home "plugin-clear-missing" in
         Edit.clear_user_plugin ~codex_home:home ~plugin_key:"demo@market"
         = Ok ()
         && not (Sys.file_exists (config_at home)))
     (* set then clear in one batch still writes (empty document) *)
     && (let home = edit_home "plugin-batch" in
         Edit.apply_user_plugin_config_edits ~codex_home:home
           [
             Edit.Set_enabled { plugin_key = "d@m"; enabled = true };
             Edit.Clear { plugin_key = "d@m" };
           ]
         = Ok ()
         && read_at (config_at home) = "")
     (* a symlinked config is written through its target *)
     && (let home = edit_home "plugin-symlink" in
         let target = Filename.concat home "target.toml" in
         write_at target "model = \"a\"\n";
         Unix.symlink target (config_at home);
         Edit.set_user_plugin_enabled ~codex_home:home ~plugin_key:"d@m"
           ~enabled:true
         = Ok ()
         && (Unix.lstat (config_at home)).Unix.st_kind = Unix.S_LNK
         && Edit.get_value (read_at target)
              [ "plugins"; "d@m"; "enabled" ]
            = Some (T.Boolean true))
     (* a dangling symlink creates its target, link preserved *)
     && (let home = edit_home "plugin-dangling" in
         let target = Filename.concat home "target.toml" in
         Unix.symlink target (config_at home);
         Edit.set_user_plugin_enabled ~codex_home:home ~plugin_key:"d@m"
           ~enabled:false
         = Ok ()
         && (Unix.lstat (config_at home)).Unix.st_kind = Unix.S_LNK
         && read_at target = "[plugins.\"d@m\"]\nenabled = false\n")
     (* parse error propagates and leaves the file untouched *)
     && (let home = edit_home "plugin-parse-error" in
         write_at (config_at home) "plugins = [\n";
         (match
            Edit.set_user_plugin_enabled ~codex_home:home
              ~plugin_key:"d@m" ~enabled:true
          with
         | Error _ -> true
         | Ok () -> false)
         && read_at (config_at home) = "plugins = [\n")
     (* a file where the home should be: resolve masks the
        ENOTDIR (read_path None), then write_atomically's
        create_dir_all(parent) fails on the existing file *)
     && (let home = Filename.concat edit_root "plugin-home-file" in
         write_at home "x";
         Edit.set_user_plugin_enabled ~codex_home:home ~plugin_key:"d@m"
           ~enabled:true
         = Error "File exists (os error 17)"));
  let upd source_type source ref_name sparse_paths =
    { Edit.source_type; source; ref_name; sparse_paths }
  in
  check "round54 marketplace_edit exact"
    ((* fresh entry exact rendering and field order *)
     Edit.upsert_marketplace_text "" "team"
       (upd "git" "https://e/t.git" (Some "main") [ "a"; "b c" ])
     = "[marketplaces.team]\nsource_type = \"git\"\n\
        source = \"https://e/t.git\"\nref = \"main\"\n\
        sparse_paths = [\"a\", \"b c\"]\n"
     (* empty ref is written; empty sparse_paths is omitted *)
     && Edit.upsert_marketplace_text "" "team" (upd "git" "s" (Some "") [])
        = "[marketplaces.team]\nsource_type = \"git\"\nsource = \"s\"\n\
           ref = \"\"\n"
     (* re-adding the same source keeps auto_update first and
        drops every other existing field *)
     && Edit.upsert_marketplace_text
          "[marketplaces.team]\nsource_type = \"git\"\nsource = \"s\"\n\
           auto_update = true\nlast_updated = \"x\"\nlast_revision = \"y\"\n"
          "team" (upd "git" "s" None [])
        = "[marketplaces.team]\nauto_update = true\n\
           source_type = \"git\"\nsource = \"s\"\n"
     (* a different source or source_type drops auto_update *)
     && Edit.upsert_marketplace_text
          "[marketplaces.team]\nsource_type = \"git\"\nsource = \"s\"\n\
           auto_update = true\n"
          "team" (upd "git" "s2" None [])
        = "[marketplaces.team]\nsource_type = \"git\"\nsource = \"s2\"\n"
     && Edit.upsert_marketplace_text
          "[marketplaces.team]\nsource_type = \"git\"\nsource = \"s\"\n\
           auto_update = true\n"
          "team" (upd "local" "s" None [])
        = "[marketplaces.team]\nsource_type = \"local\"\nsource = \"s\"\n"
     (* auto_update is cloned whatever its type *)
     && Edit.upsert_marketplace_text
          "[marketplaces.team]\nsource_type = \"git\"\nsource = \"s\"\n\
           auto_update = \"yes\"\n"
          "team" (upd "git" "s" None [])
        = "[marketplaces.team]\nauto_update = \"yes\"\n\
           source_type = \"git\"\nsource = \"s\"\n"
     (* position among siblings and surrounding comments survive *)
     && Edit.upsert_marketplace_text
          "# keep\n[marketplaces.aaa]\nsource_type = \"git\"\n\
           source = \"a\"\n\n[marketplaces.team]\nsource_type = \"git\"\n\
           source = \"s\"\n\n[marketplaces.zzz]\nsource_type = \"git\"\n\
           source = \"z\"\n"
          "team" (upd "git" "s" (Some "r") [])
        = "# keep\n[marketplaces.aaa]\nsource_type = \"git\"\n\
           source = \"a\"\n\n[marketplaces.team]\nsource_type = \"git\"\n\
           source = \"s\"\nref = \"r\"\n\n[marketplaces.zzz]\n\
           source_type = \"git\"\nsource = \"z\"\n"
     (* inline / scalar / AoT / dotted shapes land in the
        intended state with entry order exact *)
     && (let text =
           Edit.upsert_marketplace_text
             "marketplaces = { team = { source_type = \"git\", source = \"s\", auto_update = false } }\n"
             "team" (upd "git" "s" None [])
         in
         valid_toml text
         && Edit.get_value text [ "marketplaces"; "team" ]
            = Some
                (T.Table
                   [
                     ("auto_update", T.Boolean false);
                     ("source_type", T.String "git");
                     ("source", T.String "s");
                   ]))
     && (let text =
           Edit.upsert_marketplace_text "marketplaces = \"x\"\nmodel = \"a\"\n"
             "team" (upd "git" "s" None [])
         in
         valid_toml text
         && Edit.get_value text [ "marketplaces"; "team"; "source" ]
            = Some (T.String "s")
         && Edit.get_value text [ "model" ] = Some (T.String "a"))
     && (let text =
           Edit.upsert_marketplace_text "[[marketplaces]]\nname = \"x\"\n"
             "team" (upd "git" "s" None [])
         in
         valid_toml text
         && Edit.get_value text [ "marketplaces"; "team"; "source" ]
            = Some (T.String "s"))
     && (let text =
           Edit.upsert_marketplace_text
             "marketplaces.team.source_type = \"git\"\n\
              marketplaces.team.source = \"s\"\n\
              marketplaces.team.auto_update = true\n\
              marketplaces.team.extra = 1\n"
             "team" (upd "git" "s" None [])
         in
         valid_toml text
         && Edit.get_value text [ "marketplaces"; "team" ]
            = Some
                (T.Table
                   [
                     ("auto_update", T.Boolean true);
                     ("source_type", T.String "git");
                     ("source", T.String "s");
                   ]))
     (* paths_match_after_normalization: canonicalize, then
        component-equality fallback *)
     && Edit.paths_match_after_normalization "missing54" "missing54"
     && Edit.paths_match_after_normalization "missing54"
          "missing54/."
     && not (Edit.paths_match_after_normalization "/a/b" "a/b")
     && not
          (Edit.paths_match_after_normalization "/nonexist54/x/../y"
             "/nonexist54/y")
     && Edit.paths_match_after_normalization "/a/b/" "/a/b"
     && Edit.paths_match_after_normalization "/a/./b" "/a/b"
     && not (Edit.paths_match_after_normalization "./missing54" "missing54")
     && not (Edit.paths_match_after_normalization "/A/b" "/a/b")
     && Edit.paths_match_after_normalization "." (Sys.getcwd ())
     && (let dir = edit_home "paths-match" in
         let link = Filename.concat edit_root "paths-match-link" in
         (try Unix.symlink dir link with Unix.Unix_error _ -> ());
         Edit.paths_match_after_normalization link dir
         && Edit.paths_match_after_normalization
              (Filename.concat dir "../paths-match") dir)
     (* local re-add keeps auto_update only for an equivalent
        existing path; a git source spelling is not normalized *)
     && (let dir = edit_home "mkt-local" in
         let alias = Filename.concat dir "../mkt-local" in
         let text =
           Printf.sprintf
             "[marketplaces.team]\nsource_type = \"local\"\n\
              source = %S\nauto_update = true\n"
             alias
         in
         Edit.get_value
           (Edit.upsert_marketplace_text text "team"
              (upd "local" dir None []))
           [ "marketplaces"; "team"; "auto_update" ]
         = Some (T.Boolean true))
     && Edit.get_value
          (Edit.upsert_marketplace_text
             "[marketplaces.team]\nsource_type = \"git\"\n\
              source = \"https://e/x/../y.git\"\nauto_update = true\n"
             "team" (upd "git" "https://e/y.git" None []))
          [ "marketplaces"; "team"; "auto_update" ]
        = None
     (* remove: last entry removes [marketplaces] too *)
     && Edit.remove_marketplace_text
          "[marketplaces.team]\nsource_type = \"git\"\nsource = \"s\"\n"
          "team"
        = ("", Edit.Removed)
     && Edit.remove_marketplace_text
          "marketplaces = { team = { source_type = \"git\" } }\n" "team"
        = ("", Edit.Removed)
     && (let text, outcome =
           Edit.remove_marketplace_text
             "marketplaces = { team = { source_type = \"git\" }, other = { source_type = \"local\" } }\n"
             "team"
         in
         outcome = Edit.Removed
         && Edit.get_value text [ "marketplaces" ]
            = Some
                (T.Table
                   [
                     ( "other",
                       T.Table [ ("source_type", T.String "local") ] );
                   ]))
     (* exact key wins over a case variant; otherwise the first
        ASCII case variant in document order is reported *)
     && (let text, outcome =
           Edit.remove_marketplace_text
             "[marketplaces.Team]\nsource_type = \"git\"\n\
              [marketplaces.team]\nsource_type = \"git\"\n"
             "team"
         in
         outcome = Edit.Removed
         && Edit.get_value text [ "marketplaces"; "Team" ] <> None
         && Edit.get_value text [ "marketplaces"; "team" ] = None)
     && Edit.remove_marketplace_text
          "[marketplaces.TEAM]\nsource_type = \"git\"\n\
           [marketplaces.Team]\nsource_type = \"git\"\n"
          "team"
        = ( "[marketplaces.TEAM]\nsource_type = \"git\"\n\
             [marketplaces.Team]\nsource_type = \"git\"\n",
            Edit.Name_case_mismatch { configured_name = "TEAM" } )
     (* case folding is ASCII only *)
     && snd
          (Edit.remove_marketplace_text
             "[marketplaces.\"\xc3\x89quipe\"]\nsource_type = \"git\"\n"
             "\xc3\xa9quipe")
        = Edit.Not_found
     && Edit.remove_marketplace_text "marketplaces = \"x\"\n" "team"
        = ("marketplaces = \"x\"\n", Edit.Not_found)
     && Edit.remove_marketplace_text "model = \"a\"\n" "team"
        = ("model = \"a\"\n", Edit.Not_found)
     (* AoT / dotted entries really are removed *)
     && Edit.remove_marketplace_text
          "[[marketplaces.team]]\nsource_type = \"git\"\n" "team"
        = ("", Edit.Removed)
     && (let text, outcome =
           Edit.remove_marketplace_text
             "marketplaces.team.source_type = \"git\"\nmodel = \"a\"\n"
             "team"
         in
         outcome = Edit.Removed
         && Edit.get_value text [ "marketplaces" ] = None
         && Edit.get_value text [ "model" ] = Some (T.String "a"))
     (* file level: missing file / mismatch write nothing *)
     && (let home = Filename.concat edit_root "mkt-missing" in
         Edit.remove_user_marketplace_config ~codex_home:home
           ~marketplace_name:"team"
         = Ok Edit.Not_found
         && not (Sys.file_exists home)
         && Edit.remove_user_marketplace ~codex_home:home
              ~marketplace_name:"team"
            = Ok false)
     && (let home = edit_home "mkt-mismatch" in
         write_at (config_at home)
           "[marketplaces.team]\nsource_type = \"git\"\nsource = \"s\"\n";
         Edit.remove_user_marketplace_config ~codex_home:home
           ~marketplace_name:"Team"
         = Ok (Edit.Name_case_mismatch { configured_name = "team" })
         && read_at (config_at home)
            = "[marketplaces.team]\nsource_type = \"git\"\nsource = \"s\"\n")
     (* record creates a nested home and always writes;
        remove's bool wrapper reports the removal *)
     && (let home = Filename.concat (edit_home "mkt-nested") "deep/home" in
         Edit.record_user_marketplace ~codex_home:home
           ~marketplace_name:"team" (upd "git" "s" None [])
         = Ok ()
         && read_at (config_at home)
            = "[marketplaces.team]\nsource_type = \"git\"\nsource = \"s\"\n"
         && Edit.remove_user_marketplace ~codex_home:home
              ~marketplace_name:"team"
            = Ok true
         && read_at (config_at home) = "")
     (* record / remove write through a config symlink (fs::write) *)
     && (let home = edit_home "mkt-symlink" in
         let target = Filename.concat home "target.toml" in
         write_at target "model = \"a\"\n";
         Unix.symlink target (config_at home);
         Edit.record_user_marketplace ~codex_home:home
           ~marketplace_name:"team" (upd "git" "s" None [])
         = Ok ()
         && (Unix.lstat (config_at home)).Unix.st_kind = Unix.S_LNK
         && Edit.get_value (read_at target)
              [ "marketplaces"; "team"; "source" ]
            = Some (T.String "s")
         && Edit.remove_user_marketplace ~codex_home:home
              ~marketplace_name:"team"
            = Ok true
         && (Unix.lstat (config_at home)).Unix.st_kind = Unix.S_LNK
         && Edit.get_value (read_at target) [ "marketplaces" ] = None)
     (* parse error / home-is-file propagate, nothing written *)
     && (let home = edit_home "mkt-parse-error" in
         write_at (config_at home) "marketplaces = [\n";
         (match
            Edit.record_user_marketplace ~codex_home:home
              ~marketplace_name:"team" (upd "git" "s" None [])
          with
         | Error _ -> true
         | Ok () -> false)
         && read_at (config_at home) = "marketplaces = [\n")
     && (let home = Filename.concat edit_root "mkt-home-file" in
         write_at home "x";
         Edit.record_user_marketplace ~codex_home:home
           ~marketplace_name:"team" (upd "git" "s" None [])
         = Error "Not a directory (os error 20)"
         && Edit.remove_user_marketplace_config ~codex_home:home
              ~marketplace_name:"team"
            = Error "Not a directory (os error 20)"));
  check "round54 mcp_edit exact"
    ((* missing file / missing table read empty *)
     Edit.load_global_mcp_servers_raw
       ~codex_home:(Filename.concat edit_root "mcp-missing")
     = Ok []
     && (let home = edit_home "mcp-no-table" in
         write_at (config_at home) "model = \"a\"\n";
         Edit.load_global_mcp_servers_raw ~codex_home:home = Ok [])
     (* entries keep document order *)
     && (let home = edit_home "mcp-order" in
         write_at (config_at home)
           "[mcp_servers.zeta]\ncommand = \"z\"\n\
            [mcp_servers.alpha]\ncommand = \"a\"\n";
         match Edit.load_global_mcp_servers_raw ~codex_home:home with
         | Ok entries -> List.map fst entries = [ "zeta"; "alpha" ]
         | Error _ -> false)
     (* the bearer gate reports the first offender in document
        order, quoted keys included *)
     && (let home = edit_home "mcp-bearer-order" in
         write_at (config_at home)
           "[mcp_servers.b]\n\"bearer_token\" = \"y\"\n\
            [mcp_servers.a]\nbearer_token = \"x\"\n";
         Edit.load_global_mcp_servers_raw ~codex_home:home
         = Error
             "mcp_servers.b uses unsupported `bearer_token`; set \
              `bearer_token_env_var`.")
     (* nested / env-var / differently-cased keys are not gated *)
     && (let home = edit_home "mcp-bearer-nested" in
         write_at (config_at home)
           "[mcp_servers.a]\nbearer_token_env_var = \"TOK\"\n\
            Bearer_Token = \"x\"\n[mcp_servers.a.env]\n\
            bearer_token = \"nested\"\n";
         match Edit.load_global_mcp_servers_raw ~codex_home:home with
         | Ok [ ("a", _) ] -> true
         | _ -> false)
     (* the gate itself: non-table value / non-table server pass *)
     && Edit.ensure_no_inline_bearer_tokens (T.String "x") = Ok ()
     && Edit.ensure_no_inline_bearer_tokens
          (T.Table [ ("a", T.String "x") ])
        = Ok ()
     (* a non-table [mcp_servers] fails the BTreeMap decode *)
     && (let home = edit_home "mcp-string" in
         write_at (config_at home) "mcp_servers = \"x\"\n";
         Edit.load_global_mcp_servers_raw ~codex_home:home
         = Error "invalid type: string \"x\", expected a map")
     && (let home = edit_home "mcp-int" in
         write_at (config_at home) "mcp_servers = 7\n";
         Edit.load_global_mcp_servers_raw ~codex_home:home
         = Error "invalid type: integer `7`, expected a map")
     && (let home = edit_home "mcp-array" in
         write_at (config_at home) "mcp_servers = []\n";
         Edit.load_global_mcp_servers_raw ~codex_home:home
         = Error "invalid type: sequence, expected a map")
     && (let home = edit_home "mcp-bool" in
         write_at (config_at home) "mcp_servers = true\n";
         Edit.load_global_mcp_servers_raw ~codex_home:home
         = Error "invalid type: boolean `true`, expected a map")
     (* io errors propagate: ENOTDIR home, EISDIR config *)
     && (let home = Filename.concat edit_root "mcp-home-file" in
         write_at home "x";
         Edit.load_global_mcp_servers_raw ~codex_home:home
         = Error "Not a directory (os error 20)")
     && (let home = edit_home "mcp-config-dir" in
         Unix.mkdir (config_at home) 0o755;
         Edit.load_global_mcp_servers_raw ~codex_home:home
         = Error "Is a directory (os error 21)")
     (* parse error propagates *)
     && (let home = edit_home "mcp-parse-error" in
         write_at (config_at home) "mcp_servers = [\n";
         match Edit.load_global_mcp_servers_raw ~codex_home:home with
         | Error _ -> true
         | Ok _ -> false));

  check "round55 skills selector and rules exact"
    (let entry path name enabled : Ext.skill_config =
       { Ext.path; name; enabled }
     in
     let sel e = Ext.skill_config_rule_selector e in
     (* exactly one selector; both/neither ignored *)
     sel (entry (Some "/x/SKILL.md") (Some "demo") false) = None
     && sel (entry None None false) = None
     (* name trimmed (Unicode White_Space), empty ignored *)
     && sel (entry None (Some "  github:yeet\t") false)
        = Some (Ext.By_name "github:yeet")
     && sel (entry None (Some "\xc2\xa0demo\xe3\x80\x80") true)
        = Some (Ext.By_name "demo")
     && sel (entry None (Some "   ") false) = None
     && sel (entry None (Some "\xc2\xa0") false) = None
     && sel (entry None (Some "a b") false) = Some (Ext.By_name "a b")
     (* path canonicalized when it exists, verbatim otherwise *)
     && sel (entry (Some (Unix.getcwd ())) None false)
        = Some (Ext.By_path (Unix.realpath (Unix.getcwd ())))
     && sel (entry (Some "/no-such-dir-r55/SKILL.md") None false)
        = Some (Ext.By_path "/no-such-dir-r55/SKILL.md")
     && sel (entry (Some "relative/SKILL.md") None false)
        = Some (Ext.By_path "relative/SKILL.md")
     (* same-selector replacement takes the later position *)
     && (let skills =
           Ext.decode_skills_config
             (parse_exn
                "config = [{name='a',enabled=false},{name='b',enabled=false},{name='a',enabled=true}]\n")
         in
         Ext.skill_rules_of_config skills
         = [
             { Ext.selector = Ext.By_name "b"; enabled = false };
             { Ext.selector = Ext.By_name "a"; enabled = true };
           ])
     (* resolve_disabled_paths order semantics *)
     && (let rule selector enabled : Ext.skill_config_rule =
           { Ext.selector; enabled }
         in
         let resolve = Ext.resolve_disabled_paths in
         resolve [ rule (Ext.By_path "/p/one") false ] [] = [ "/p/one" ]
         && resolve [ rule (Ext.By_path "/p/one") true ] [] = []
         && resolve
              [ rule (Ext.By_name "demo") false ]
              [ ("demo", "/p/one"); ("demo", "/p/two"); ("other", "/p/three") ]
            = [ "/p/one"; "/p/two" ]
         && resolve
              [
                rule (Ext.By_path "/p/one") false;
                rule (Ext.By_name "demo") true;
              ]
              [ ("demo", "/p/one") ]
            = []
         && resolve
              [
                rule (Ext.By_name "demo") false;
                rule (Ext.By_path "/p/one") true;
              ]
              [ ("demo", "/p/one"); ("demo", "/p/two") ]
            = [ "/p/two" ]
         && resolve
              [ rule (Ext.By_name "Demo") false ]
              [ ("demo", "/p/one") ]
            = []
         && resolve
              [
                rule (Ext.By_name "demo") true;
                rule (Ext.By_path "/p/z") false;
                rule (Ext.By_path "/p/a") false;
              ]
              [ ("demo", "/p/one") ]
            = [ "/p/a"; "/p/z" ])
     (* strict SkillsConfig validity *)
     && (let valid src =
           Ext.skills_config_strictly_valid (parse_exn src)
         in
         valid "catalog_layout='legacy'\nmax_context_tokens=1\ninclude_instructions=true\n[bundled]\nenabled=false\n"
         && valid "unknown_field=1\n[bundled]\nunknown=2\n"
         && valid "config=[{name='a',enabled=true,extra=1}]\n"
         && not (valid "catalog_layout='typo'\n")
         && not (valid "catalog_layout=1\n")
         && not (valid "max_context_tokens=0\n")
         && not (valid "max_context_tokens=-1\n")
         && not (valid "max_context_tokens=1.5\n")
         && not (valid "include_instructions='yes'\n")
         && not (valid "bundled='invalid'\n")
         && not (valid "[bundled]\nenabled='no'\n")
         && not (valid "config={}\n")
         && not (valid "config=[{name='a'}]\n")
         && not (valid "config=[{name='a',enabled='yes'}]\n")
         && not (valid "config=[{path=1,enabled=true}]\n")
         && not (valid "config=['x']\n")
         && not (Ext.skills_config_strictly_valid (T.String "x"))
         && not
              (Ext.skills_config_strictly_valid
                 (T.Table
                    [
                      ("include_instructions", T.Boolean true);
                      ("include_instructions", T.Boolean false);
                    ])))
     (* bundled over the effective config *)
     && (let bundled src =
           Ext.bundled_skills_enabled_of_effective (parse_exn src)
         in
         bundled "" && bundled "skills='x'\n" && bundled "[skills]\n"
         && bundled "[skills.bundled]\n"
         && not (bundled "[skills.bundled]\nenabled=false\n")
         && bundled "[skills]\nmax_context_tokens=0\n[skills.bundled]\nenabled=false\n"
         && not (bundled "[skills]\nunknown=1\n[skills.bundled]\nenabled=false\n"))
     (* ScopedSkillsConfig deny_unknown_fields *)
     && Ext.decode_scoped_skills_config (parse_exn "") = Ok []
     && Ext.decode_scoped_skills_config (parse_exn "required=['a','b']\n")
        = Ok [ "a"; "b" ]
     && Ext.decode_scoped_skills_config (parse_exn "extra=1\n")
        = Error "unknown field `extra`, expected `required`"
     && Ext.decode_scoped_skills_config (parse_exn "required='a'\n")
        = Error "invalid type: string \"a\", expected a sequence"
     && Ext.decode_scoped_skills_config (parse_exn "required=[1]\n")
        = Error "invalid type: integer `1`, expected a string"
     && Ext.decode_scoped_skills_config (T.Integer 7L)
        = Error
            "invalid type: integer `7`, expected struct ScopedSkillsConfig");
  check "round55 skills layers exact"
    (let module Surface = Codex_config.Codex_config_loader_state_surface in
     let layers user session = [ parse_exn user; parse_exn session ] in
     (* bundled: merged-table malformation re-enables *)
     Surface.bundled_skills_enabled
       (layers "[skills.bundled]\nenabled=false\n"
          "[skills]\ncatalog_layout='typo'\n")
     && not
          (Surface.bundled_skills_enabled
             (layers "[skills.bundled]\nenabled=false\n"
                "[skills]\ninclude_instructions=false\n"))
     && not
          (Surface.bundled_skills_enabled
             (layers "[skills.bundled]\nenabled=false\n" "[skills.bundled]\n"))
     && Surface.bundled_skills_enabled
          (layers "[skills]\nmax_context_tokens=0\n"
             "[skills.bundled]\nenabled=false\n")
     && not
          (Surface.bundled_skills_enabled
             (layers "[skills]\nbundled='invalid'\n"
                "[skills.bundled]\nenabled=false\n"))
     (* a malformed layer is skipped whole, other layers apply *)
     && Surface.skill_rules_from_layers
          (layers
             "[[skills.config]]\nname='a'\n[[skills.config]]\nname='b'\nenabled=false\n"
             "[[skills.config]]\nname='c'\nenabled=false\n")
        = [ { Ext.selector = Ext.By_name "c"; enabled = false } ]
     (* both-selector entries ignored in a valid layer *)
     && Surface.skill_rules_from_layers
          (layers
             "[[skills.config]]\npath='/p/SKILL.md'\nname='a'\nenabled=false\n[[skills.config]]\nname='b'\nenabled=false\n"
             "")
        = [ { Ext.selector = Ext.By_name "b"; enabled = false } ]
     (* trimmed-name dedup across layers, later position wins *)
     && Surface.skill_rules_from_layers
          (layers
             "[[skills.config]]\nname=' demo '\nenabled=false\n[[skills.config]]\nname='other'\nenabled=false\n"
             "[[skills.config]]\nname='demo'\nenabled=true\n")
        = [
            { Ext.selector = Ext.By_name "other"; enabled = false };
            { Ext.selector = Ext.By_name "demo"; enabled = true };
          ]);
  check "round55 shell environment policy exact"
    (let of_value src = LT.shell_environment_policy_toml_of_value (parse_exn src) in
     let err src msg = of_value src = Error msg in
     (* defaults + unknown fields ignored *)
     (match of_value "unknown=1\n" with
      | Ok toml ->
          toml.LT.inherit_ = None && toml.LT.exclude = None
          && toml.LT.filters = None
          && LT.shell_environment_policy_of_toml toml
             = LT.default_shell_environment_policy
      | Error _ -> false)
     && err "inherit='bogus'\n"
          "unknown variant `bogus`, expected one of `core`, `all`, `none`"
     && err "inherit=1\n"
          "invalid type: integer `1`, expected enum \
           ShellEnvironmentPolicyInherit"
     && err "ignore_default_excludes='x'\n"
          "invalid type: string \"x\", expected a boolean"
     && err "experimental_use_profile=1\n"
          "invalid type: integer `1`, expected a boolean"
     && err "exclude=[7]\n"
          "invalid type: integer `7`, expected a string at \
           shell_environment_policy.exclude"
     && err "exclude='x'\n" "invalid type: string \"x\", expected a sequence"
     && err "set={A=1}\n" "invalid type: integer `1`, expected a string"
     && err "set=[]\n" "invalid type: sequence, expected a map"
     && err "filters={A='keep'}\n"
          "unknown variant `keep`, expected `include` or `exclude`"
     && err "filters={A=1}\n"
          "invalid type: integer `1`, expected enum \
           ShellEnvironmentPolicyFilter"
     && err "filters='x'\n" "invalid type: string \"x\", expected a map"
     (* document-order first error *)
     && err "set={A=1}\ninherit='bogus'\n"
          "invalid type: integer `1`, expected a string"
     && err "inherit='bogus'\nset={A=1}\n"
          "unknown variant `bogus`, expected one of `core`, `all`, `none`"
     (* decode errors precede mix/duplicate validation *)
     && err "exclude=[7]\n[filters]\nA='include'\n"
          "invalid type: integer `7`, expected a string at \
           shell_environment_policy.exclude"
     && err "exclude=[]\n[filters]\nA='keep'\n"
          "unknown variant `keep`, expected `include` or `exclude`"
     && err "exclude=[]\n[filters]\n"
          "cannot mix `filters` with legacy `exclude` or `include_only`"
     && err "include_only=[]\n[filters]\n"
          "cannot mix `filters` with legacy `exclude` or `include_only`"
     (* duplicate reports the later key in BTreeMap order *)
     && err "[filters]\n'b_*'='exclude'\n'B_*'='include'\n"
          "duplicate shell environment filter `b_*` ignoring case"
     && err
          "[filters]\n'\xd0\xa1\xd0\x95\xd0\x9a\xd0\xa0\xd0\x95\xd0\xa2_*'='exclude'\n'\xd1\x81\xd0\xb5\xd0\xba\xd1\x80\xd0\xb5\xd1\x82_*'='include'\n"
          "duplicate shell environment filter \
           `\xd1\x81\xd0\xb5\xd0\xba\xd1\x80\xd0\xb5\xd1\x82_*` ignoring case"
     && LT.shell_environment_policy_toml_of_value (T.String "x")
        = Error
            "invalid type: string \"x\", expected struct \
             ShellEnvironmentPolicyToml"
     && LT.shell_environment_policy_toml_of_value
          (T.Table
             [ ("exclude", T.Array []); ("exclude", T.Array []) ])
        = Error "duplicate field `exclude`"
     (* From: filters fold in BTreeMap order, legacy order kept *)
     && (match
           of_value "[filters]\nZ='exclude'\nA='include'\nM='exclude'\nB='include'\n"
         with
         | Ok toml ->
             let policy = LT.shell_environment_policy_of_toml toml in
             policy.LT.policy_include_only = [ "A"; "B" ]
             && policy.LT.policy_exclude = [ "M"; "Z" ]
         | Error _ -> false)
     && (match
           of_value
             "inherit='core'\nignore_default_excludes=false\nexperimental_use_profile=true\nexclude=['B_*','A_*','B_*']\ninclude_only=['PATH']\n[set]\nX='1'\n"
         with
         | Ok toml ->
             let policy = LT.shell_environment_policy_of_toml toml in
             policy.LT.policy_inherit = LT.Inherit_core
             && not policy.LT.policy_ignore_default_excludes
             && policy.LT.policy_use_profile
             && policy.LT.policy_exclude = [ "B_*"; "A_*"; "B_*" ]
             && policy.LT.policy_include_only = [ "PATH" ]
             && policy.LT.policy_set = [ ("X", "1") ]
         | Error _ -> false)
     (* filter-config validator: constructed-field precedence,
        non-filter fields ignored *)
     && LT.validate_shell_environment_policy_filter_config
          (parse_exn
             "[shell_environment_policy]\ninclude_only=[true]\nexclude=[7]\n")
        = Error
            "invalid type: integer `7`, expected a string at \
             shell_environment_policy.exclude"
     && LT.validate_shell_environment_policy_filter_config
          (parse_exn
             "[shell_environment_policy]\ninherit='bogus'\nset=[]\nexclude=['A']\n")
        = Ok ()
     && LT.validate_shell_environment_policy_filter_config
          (parse_exn "shell_environment_policy=17\n")
        = Ok ()
     && LT.validate_shell_environment_policy_filter_config (parse_exn "")
        = Ok ()
     (* WildMatchPattern case-insensitive matching *)
     && LT.env_pattern_matches "*KEY*" "my_key_id"
     && LT.env_pattern_matches "PATH" "path"
     && not (LT.env_pattern_matches "PATH" "PATHX")
     && LT.env_pattern_matches "P?TH" "PATH"
     && not (LT.env_pattern_matches "P?TH" "PTH")
     && LT.env_pattern_matches "*" ""
     && LT.env_pattern_matches "**" "anything"
     && not (LT.env_pattern_matches "?" "")
     && LT.env_pattern_matches "a.c" "A.C"
     && not (LT.env_pattern_matches "a.c" "abc")
     && LT.env_pattern_matches "?\xd1\x81" "\xd0\xa1\xd1\x81"
     && not (LT.env_pattern_matches "?" "\xd1\x81\xd1\x81")
     && LT.env_pattern_matches
          "\xd1\x81\xd0\xb5\xd0\xba\xd1\x80\xd0\xb5\xd1\x82_*"
          "\xd0\xa1\xd0\x95\xd0\x9a\xd0\xa0\xd0\x95\xd0\xa2_X");
  check "round56 browser use config exact"
    (let decode src = Ext.decode_browser_use_config (parse_exn src) in
     let err src msg = decode src = Error msg in
     (* upstream round-trip fixture, typed *)
     (match
        decode
          "allow_history_access=true\n[default_origin_policy]\naccess='deny'\ndownloads='allow'\nuploads='deny'\nfull_cdp_access='allow'\n[origins.'https://example.com']\naccess='allow'\ndownloads='deny'\nuploads='allow'\nfull_cdp_access='deny'\n"
      with
      | Ok c ->
          c.Ext.allow_history_access = Some true
          && c.Ext.default_origin_policy
             = Some
                 {
                   Ext.access = Some Ext.Deny;
                   downloads = Some Ext.Allow;
                   uploads = Some Ext.Deny;
                   full_cdp_access = Some Ext.Allow;
                 }
          && c.Ext.origins
             = Some
                 [
                   ( "https://example.com",
                     {
                       Ext.access = Some Ext.Allow;
                       downloads = Some Ext.Deny;
                       uploads = Some Ext.Allow;
                       full_cdp_access = Some Ext.Deny;
                     } );
                 ]
          (* encode -> decode round trip, declaration order *)
          && Ext.decode_browser_use_config
               (Ext.browser_use_config_to_value c)
             = Ok c
          && Ext.browser_use_config_to_value c
             = parse_exn
                 "allow_history_access=true\n[default_origin_policy]\naccess='deny'\ndownloads='allow'\nuploads='deny'\nfull_cdp_access='allow'\n[origins.'https://example.com']\naccess='allow'\ndownloads='deny'\nuploads='allow'\nfull_cdp_access='deny'\n"
          && Ext.browser_use_config_debug c
             = "BrowserUseConfigToml { allow_history_access: Some(true), \
                default_origin_policy: \
                Some(BrowserUseOriginPolicyConfigToml { access: Some(Deny), \
                downloads: Some(Allow), uploads: Some(Deny), \
                full_cdp_access: Some(Allow) }), origins: \
                Some({\"https://example.com\": \
                BrowserUseOriginPolicyConfigToml { access: Some(Allow), \
                downloads: Some(Deny), uploads: Some(Allow), \
                full_cdp_access: Some(Deny) }}) }"
      | Error _ -> false)
     (* defaults, empty tables, BTreeMap origin order *)
     && decode "" = Ok Ext.default_browser_use_config
     && Ext.browser_use_config_to_value Ext.default_browser_use_config
        = T.Table []
     && Ext.browser_use_config_debug Ext.default_browser_use_config
        = "BrowserUseConfigToml { allow_history_access: None, \
           default_origin_policy: None, origins: None }"
     && (match
           decode
             "[origins.'https://b.test']\naccess='deny'\n[origins.'https://a.test']\n"
         with
         | Ok c ->
             List.map fst (Option.value c.Ext.origins ~default:[])
             = [ "https://a.test"; "https://b.test" ]
         | Error _ -> false)
     && (match decode "origins={}\ndefault_origin_policy={}\n" with
         | Ok c ->
             c.Ext.origins = Some []
             && c.Ext.default_origin_policy
                = Some Ext.default_browser_origin_policy_config
         | Error _ -> false)
     (* schemars-only deny_unknown_fields: unknown fields ignored,
        requirements-only spellings included, at every level *)
     && decode "allow_webmcp=1\nfuture={x=1}\n"
        = Ok Ext.default_browser_use_config
     && decode "[default_origin_policy]\nauto_review='allow'\npersistent_approval=true\n"
        = Ok
            {
              Ext.default_browser_use_config with
              default_origin_policy =
                Some Ext.default_browser_origin_policy_config;
            }
     && Ext.decode_browser_use_config
          (T.Table [ ("future", T.Integer 1L); ("future", T.Integer 2L) ])
        = Ok Ext.default_browser_use_config
     (* exact errors, document order *)
     && err "allow_history_access='yes'\n"
          "invalid type: string \"yes\", expected a boolean"
     && err "allow_history_access=1\n"
          "invalid type: integer `1`, expected a boolean"
     && err "[default_origin_policy]\naccess='bogus'\n"
          "unknown variant `bogus`, expected `allow` or `deny`"
     && err "[default_origin_policy]\naccess='Allow'\n"
          "unknown variant `Allow`, expected `allow` or `deny`"
     && err "[default_origin_policy]\naccess=1\n"
          "invalid type: integer `1`, expected enum \
           AllowDenyRequirementToml"
     && err "[default_origin_policy]\naccess=true\n"
          "invalid type: boolean `true`, expected enum \
           AllowDenyRequirementToml"
     && err "default_origin_policy='x'\n"
          "invalid type: string \"x\", expected struct \
           BrowserUseOriginPolicyConfigToml"
     && err "origins='x'\n" "invalid type: string \"x\", expected a map"
     && err "origins={'https://a.test'='allow'}\n"
          "invalid type: string \"allow\", expected struct \
           BrowserUseOriginPolicyConfigToml"
     && err "origins={'https://a.test'={access='bogus'}}\n"
          "unknown variant `bogus`, expected `allow` or `deny`"
     && err "allow_history_access='x'\n[default_origin_policy]\naccess='bogus'\n"
          "invalid type: string \"x\", expected a boolean"
     && err "[default_origin_policy]\naccess='bogus'\nallow_history_access='x'\n"
          "unknown variant `bogus`, expected `allow` or `deny`"
     && Ext.decode_browser_use_config (T.Integer 7L)
        = Error
            "invalid type: integer `7`, expected struct BrowserUseConfigToml"
     && Ext.decode_browser_use_config
          (T.Table
             [
               ("allow_history_access", T.Boolean true);
               ("allow_history_access", T.Boolean false);
             ])
        = Error "duplicate field `allow_history_access`"
     && Ext.decode_browser_origin_policy_config
          (T.Table [ ("access", T.String "allow"); ("access", T.Integer 1L) ])
        = Error "duplicate field `access`");
  check "round56 computer use config exact"
    (let decode src = Ext.decode_computer_use_config (parse_exn src) in
     let err src msg = decode src = Error msg in
     (match
        decode
          "default_app_access='deny'\n[macos.bundle_ids]\n'com.apple.Safari'='allow'\n[windows.aumids]\n'Microsoft.Paint_8wekyb3d8bbwe!App'='deny'\n[[windows.exes]]\npublisher_name='CN=Google LLC'\nproduct_name='Google Chrome'\nbinary_name='chrome.exe'\naccess='allow'\n"
      with
      | Ok c ->
          c.Ext.default_app_access = Some Ext.Deny
          && c.Ext.macos
             = Some { Ext.bundle_ids = Some [ ("com.apple.Safari", Ext.Allow) ] }
          && (match c.Ext.windows with
              | Some w ->
                  w.Ext.aumids
                  = Some [ ("Microsoft.Paint_8wekyb3d8bbwe!App", Ext.Deny) ]
                  && w.Ext.exes
                     = Some
                         [
                           {
                             Ext.publisher_name = "CN=Google LLC";
                             product_name = "Google Chrome";
                             binary_name = Some "chrome.exe";
                             exe_access = Ext.Allow;
                           };
                         ]
              | None -> false)
          && Ext.decode_computer_use_config
               (Ext.computer_use_config_to_value c)
             = Ok c
          && Ext.computer_use_config_debug c
             = "ComputerUseConfigToml { default_app_access: Some(Deny), \
                macos: Some(ComputerUseMacosConfigToml { bundle_ids: \
                Some({\"com.apple.Safari\": Allow}) }), windows: \
                Some(ComputerUseWindowsConfigToml { aumids: \
                Some({\"Microsoft.Paint_8wekyb3d8bbwe!App\": Deny}), exes: \
                Some([ComputerUseWindowsExeConfigToml { publisher_name: \
                \"CN=Google LLC\", product_name: \"Google Chrome\", \
                binary_name: Some(\"chrome.exe\"), access: Allow }]) }) }"
      | Error _ -> false)
     && decode "" = Ok Ext.default_computer_use_config
     && Ext.computer_use_config_to_value Ext.default_computer_use_config
        = T.Table []
     (* BTreeMap order in bundle_ids/aumids, exe order kept *)
     && (match
           decode
             "[macos.bundle_ids]\n'z.app'='allow'\n'a.app'='deny'\n[[windows.exes]]\npublisher_name='p2'\nproduct_name='q2'\naccess='deny'\n[[windows.exes]]\npublisher_name='p1'\nproduct_name='q1'\naccess='allow'\n"
         with
         | Ok c ->
             (match c.Ext.macos with
              | Some m ->
                  m.Ext.bundle_ids
                  = Some [ ("a.app", Ext.Deny); ("z.app", Ext.Allow) ]
              | None -> false)
             &&
             (match c.Ext.windows with
              | Some w ->
                  List.map
                    (fun e -> e.Ext.publisher_name)
                    (Option.value w.Ext.exes ~default:[])
                  = [ "p2"; "p1" ]
              | None -> false)
         | Error _ -> false)
     (* unknown fields ignored at every level (schemars only) *)
     && decode "allow_locked_computer_use=true\nfuture=1\n"
        = Ok Ext.default_computer_use_config
     && decode "[macos]\nfuture=1\n[windows]\nfuture=2\n"
        = Ok
            {
              Ext.default_computer_use_config with
              macos = Some { Ext.bundle_ids = None };
              windows = Some { Ext.aumids = None; exes = None };
            }
     && (match
           decode
             "[[windows.exes]]\npublisher_name='p'\nproduct_name='q'\naccess='allow'\nfuture=1\n"
         with
         | Ok c -> (
             match c.Ext.windows with
             | Some w ->
                 w.Ext.exes
                 = Some
                     [
                       {
                         Ext.publisher_name = "p";
                         product_name = "q";
                         binary_name = None;
                         exe_access = Ext.Allow;
                       };
                     ]
             | None -> false)
         | Error _ -> false)
     (* exact errors *)
     && err "default_app_access='bogus'\n"
          "unknown variant `bogus`, expected `allow` or `deny`"
     && err "default_app_access=1\n"
          "invalid type: integer `1`, expected enum \
           AllowDenyRequirementToml"
     && err "macos='x'\n"
          "invalid type: string \"x\", expected struct \
           ComputerUseMacosConfigToml"
     && err "windows=1\n"
          "invalid type: integer `1`, expected struct \
           ComputerUseWindowsConfigToml"
     && err "[macos]\nbundle_ids='x'\n"
          "invalid type: string \"x\", expected a map"
     && err "[macos.bundle_ids]\n'a.app'='bogus'\n"
          "unknown variant `bogus`, expected `allow` or `deny`"
     && err "[windows]\nexes='x'\n"
          "invalid type: string \"x\", expected a sequence"
     && err "[windows]\nexes=['x']\n"
          "invalid type: string \"x\", expected struct \
           ComputerUseWindowsExeConfigToml"
     && err "[[windows.exes]]\nproduct_name='q'\naccess='allow'\n"
          "missing field `publisher_name`"
     && err "[[windows.exes]]\npublisher_name='p'\naccess='allow'\n"
          "missing field `product_name`"
     && err "[[windows.exes]]\npublisher_name='p'\nproduct_name='q'\n"
          "missing field `access`"
     (* present-field error beats missing-required *)
     && err "[[windows.exes]]\naccess='bogus'\n"
          "unknown variant `bogus`, expected `allow` or `deny`"
     && err "[[windows.exes]]\npublisher_name=1\n"
          "invalid type: integer `1`, expected a string"
     && err "[[windows.exes]]\npublisher_name='p'\nproduct_name='q'\nbinary_name=1\naccess='allow'\n"
          "invalid type: integer `1`, expected a string"
     && Ext.decode_computer_use_config (T.String "x")
        = Error
            "invalid type: string \"x\", expected struct \
             ComputerUseConfigToml"
     && Ext.decode_computer_use_windows_exe_config
          (T.Table
             [
               ("publisher_name", T.String "p");
               ("publisher_name", T.String "p2");
             ])
        = Error "duplicate field `publisher_name`");
  check "round56 browser computer config decode and requirements empty exact"
    (let decode src =
       match T.parse src with
       | Ok v -> Ty.decode v
       | Error e -> Error { Ty.path = []; message = e.message }
     in
     let err_path src =
       match decode src with
       | Error e -> Some (e.Ty.path, e.Ty.message)
       | Ok _ -> None
     in
     let ok src = match decode src with Ok _ -> true | Error _ -> false in
     (* config.toml arms agree with the typed decoders *)
     ok "[browser_use]\nallow_webmcp=1\nfuture=2\n"
     && ok "[browser_use.default_origin_policy]\nauto_review='allow'\n"
     && ok "[computer_use]\nallow_locked_computer_use=true\n"
     && err_path "[computer_use.windows]\nexes='x'\n"
        = Some
            ( [ "computer_use"; "windows"; "exes" ],
              "invalid type: string \"x\", expected a sequence" )
     && err_path "[computer_use.windows]\nexes=['x']\n"
        = Some
            ( [ "computer_use"; "windows"; "exes" ],
              "invalid type: string \"x\", expected struct \
               ComputerUseWindowsExeConfigToml" )
     && err_path "[skills]\nconfig=['x']\n"
        = Some
            ( [ "skills"; "config" ],
              "invalid type: string \"x\", expected struct SkillConfig" )
     && err_path "[skills]\nconfig='x'\n"
        = Some
            ( [ "skills"; "config" ],
              "invalid type: string \"x\", expected a sequence" )
     (* requirements is_empty: unknown fields ignored everywhere *)
     &&
     let module Typed = Codex_config.Codex_config_requirements_typed_surface in
     let empty src = Typed.requirements_toml_is_empty (parse_exn src) in
     empty "[browser_use.default_origin_policy]\nfuture_key='x'\n"
     && empty "[browser_use.origins.'https://a.test']\nfuture_key='x'\n"
     && not (empty "[browser_use.default_origin_policy]\nauto_review='allow'\n")
     && not
          (empty
             "[browser_use.origins.'https://a.test']\npersistent_approval=true\n")
     && empty "[computer_use]\nfuture_key=1\n"
     && empty "[computer_use.macos]\nfuture_key=1\n"
     && empty "[computer_use.windows]\nfuture_key=1\n"
     && empty "[computer_use.macos.bundle_ids]\n"
     && not (empty "[computer_use.macos.bundle_ids]\n'a.app'='allow'\n")
     && empty "[computer_use.windows]\nexes=[]\n"
     && not (empty "[computer_use]\ndefault_app_access='allow'\n")
     && empty "[in_app_browser]\nfuture_key=1\n"
     && not
          (empty
             "[in_app_browser]\nallow_external_browser_settings_import=true\n"));

  check "round57 guardian catalog json decode exact"
    (let module G = Codex_config.Codex_config_guardian_model_policy in
     let module J = Codex_config.Codex_config_json_value_conversion in
     let obj xs = J.Json_object xs in
     let str s = J.Json_string s in
     (* upstream guardian_tests fixture: future mode/scope, null mcp *)
     G.decode_policy_json
       (obj
          [ ("computer_use", str "adaptive"); ("shell", str "future_mode");
            ("future_scope", obj [ ("version", J.Json_number "2") ]);
            ("mcp", J.Json_null); ("permissions", str "adaptive") ])
     = Ok
         { G.default_policy with
           computer_use = Some G.Adaptive; shell = Some G.Unknown_mode;
           permissions = Some G.Adaptive }
     && G.decode_policy_json (obj []) = Ok G.default_policy
     (* bool fields carried, not dropped *)
     && G.decode_policy_json
          (obj
             [ ("initial_cua_call", J.Json_bool false);
               ("sandboxed_exec_commands", J.Json_bool true) ])
        = Ok
            { G.default_policy with
              initial_cua_call = Some false;
              sandboxed_exec_commands = Some true }
     && G.decode_policy_json (obj [ ("initial_cua_call", J.Json_null) ])
        = Ok G.default_policy
     (* unknown unscored string -> InvalidateScore; known spellings *)
     && G.decode_policy_json (obj [ ("unscored_action", str "future") ])
        = Ok G.default_policy
     && G.decode_policy_json (obj [ ("unscored_action", str "age_score") ])
        = Ok { G.default_policy with unscored_action = G.Age_score }
     && G.decode_policy_json (obj [ ("other_tools", str "adaptive") ])
        = Ok { G.default_policy with other_tools = G.Adaptive }
     (* duplicate known field; duplicated unknown ignored *)
     && G.decode_policy_json
          (obj [ ("shell", str "adaptive"); ("shell", str "disabled") ])
        = Error "duplicate field `shell`"
     && G.decode_policy_json
          (obj [ ("future", J.Json_number "1"); ("future", J.Json_number "2") ])
        = Ok G.default_policy
     (* document-order first error *)
     && G.decode_policy_json
          (obj
             [ ("shell", J.Json_number "1");
               ("computer_use", J.Json_bool true) ])
        = Error "invalid type: integer `1`, expected enum GuardianReviewMode"
     && G.decode_policy_json
          (obj
             [ ("computer_use", J.Json_bool true);
               ("shell", J.Json_number "1") ])
        = Error "invalid type: boolean `true`, expected enum GuardianReviewMode"
     && G.decode_policy_json (obj [ ("other_tools", J.Json_null) ])
        = Error "invalid type: unit value, expected enum GuardianReviewMode"
     && G.decode_policy_json (obj [ ("unscored_action", J.Json_number "1.5") ])
        = Error
            "invalid type: floating point `1.5`, expected enum \
             GuardianUnscoredAction"
     && G.decode_policy_json (obj [ ("initial_cua_call", str "yes") ])
        = Error "invalid type: string \"yes\", expected a boolean"
     && G.decode_policy_json (str "x")
        = Error
            "invalid type: string \"x\", expected struct GuardianModelPolicy"
     && G.decode_policy_json (J.Json_array [])
        = Error "invalid type: sequence, expected struct GuardianModelPolicy");
  check "round57 guardian catalog encode debug scoring exact"
    (let module G = Codex_config.Codex_config_guardian_model_policy in
     let module J = Codex_config.Codex_config_json_value_conversion in
     (* encode: None skipped, other_tools/unscored always, decl order *)
     G.encode_policy_json G.default_policy
     = J.Json_object
         [ ("other_tools", J.Json_string "disabled");
           ("unscored_action", J.Json_string "invalidate_score") ]
     &&
     let policy =
       { G.default_policy with
         computer_use = Some G.Unknown_mode; shell = Some G.Adaptive;
         unscored_action = G.Ignore; initial_cua_call = Some true }
     in
     G.encode_policy_json policy
     = J.Json_object
         [ ("computer_use", J.Json_string "unknown");
           ("shell", J.Json_string "adaptive");
           ("other_tools", J.Json_string "disabled");
           ("unscored_action", J.Json_string "ignore");
           ("initial_cua_call", J.Json_bool true) ]
     (* round trip: Unknown re-decodes as Unknown *)
     && G.decode_policy_json (G.encode_policy_json policy) = Ok policy
     && G.debug_policy policy
        = "GuardianModelPolicy { computer_use: Some(Unknown), shell: \
           Some(Adaptive), file_changes: None, mcp: None, network: None, \
           permissions: None, other_tools: Disabled, unscored_action: \
           Ignore, initial_cua_call: Some(true), sandboxed_exec_commands: \
           None }"
     (* scoring_enabled ignores other_tools Adaptive *)
     && not
          (G.scoring_enabled
             { G.default_policy with other_tools = G.Adaptive })
     && G.scoring_enabled policy
     (* disable_scoring forces other_tools Synchronous, keeps Unknown *)
     && G.disable_scoring
          { policy with other_tools = G.Adaptive }
        = { policy with
            shell = Some G.Synchronous; other_tools = G.Synchronous }
     (* allows_initial_cua_call: explicit wins over adaptive inference *)
     && G.allows_initial_cua_call
          { G.default_policy with computer_use = Some G.Adaptive }
     && not
          (G.allows_initial_cua_call
             { G.default_policy with
               computer_use = Some G.Adaptive;
               initial_cua_call = Some false })
     && G.allows_initial_cua_call
          { G.default_policy with initial_cua_call = Some true });
  check "round57 guardian scope classification exact"
    (let module G = Codex_config.Codex_config_guardian_model_policy in
     let tool namespace name = G.scope_for_tool ~namespace ~name in
     (* review_mode: omitted scope Disabled, NativeTool Synchronous *)
     G.review_mode G.default_policy G.Mcp = G.Disabled
     && G.review_mode G.default_policy G.Native_tool = G.Synchronous
     && G.review_mode
          { G.default_policy with shell = Some G.Unknown_mode } G.Shell
        = G.Unknown_mode
     (* mcp server / connector classification *)
     && G.scope_for_mcp_server "node_repl" = G.Computer_use
     && G.scope_for_mcp_server "cua_repl" = G.Computer_use
     && G.scope_for_mcp_server "github" = G.Mcp
     && G.scope_for_mcp_connector "codex_apps"
          (Some "connector_openai_browser")
        = G.Computer_use
     && G.scope_for_mcp_connector "codex_apps" (Some "other") = G.Mcp
     && G.scope_for_mcp_connector "codex_apps" None = G.Mcp
     (* node-repl tool names: namespace precedence, flat legacy *)
     && tool (Some "mcp__node_repl__") "js" = Some G.Computer_use
     && tool (Some "node_repl") "js" = Some G.Computer_use
     && tool None "mcp__cua_repl__js" = Some G.Computer_use
     && tool (Some "mcp__github__") "mcp__node_repl__js" = Some G.Mcp
     && tool None "mcp__github__search" = Some G.Mcp
     && tool (Some "mcp__github__") "search" = Some G.Mcp
     (* permissions tool: default + permissions namespaces only *)
     && tool None "request_permissions" = Some G.Permissions
     && tool (Some "") "request_permissions" = Some G.Permissions
     && tool (Some "functions") "request_permissions" = Some G.Permissions
     && tool (Some "permissions") "request_permissions" = Some G.Permissions
     && tool (Some "other") "request_permissions" = None
     (* shell / patch / unknown, non-default namespace gated *)
     && List.for_all
          (fun n -> tool None n = Some G.Shell)
          [ "shell"; "shell_command"; "exec_command"; "write_stdin"; "execve" ]
     && tool (Some "functions") "exec_command" = Some G.Shell
     && tool (Some "other") "exec_command" = None
     && tool None "apply_patch" = Some G.File_changes
     && tool None "web_search" = None
     (* multi-agent native tool *)
     && G.scope_for_multi_agent_tool ~namespace:None ~name:"spawn_agent"
        = Some G.Native_tool
     && G.scope_for_multi_agent_tool ~namespace:(Some "collaboration")
          ~name:"send_message"
        = Some G.Native_tool
     && G.scope_for_multi_agent_tool ~namespace:(Some "other")
          ~name:"spawn_agent"
        = None
     && G.scope_for_multi_agent_tool ~namespace:None ~name:"shell" = None
     (* ModelInfo legacy-bit arms *)
     && G.computer_use_review_required ~guardian:None
          ~node_repl_auto_review_required:true
     && not
          (G.computer_use_review_required
             ~guardian:(Some G.default_policy)
             ~node_repl_auto_review_required:true)
     && G.computer_use_review_required
          ~guardian:
            (Some
               { G.default_policy with computer_use = Some G.Synchronous })
          ~node_repl_auto_review_required:false
     && G.guardian_review_mode None G.Mcp = None
     && G.guardian_review_mode (Some G.default_policy) G.Mcp
        = Some G.Disabled);
  check "hooks_toml state map typed decode exact (round 58)"
    (let err = function Error e -> e | Ok _ -> "" in
     let jobj entries = Hooks.Json_object entries in
     (* upstream hooks_tests fixture, typed *)
     (match
        Hooks.decode_hooks_toml_toml
          (parse_exn
             "[state.\"/tmp/hooks.json:pre_tool_use:0:0\"]\n\
              enabled = false\ntrusted_hash = \"sha256:abc123\"\n\
              [[PreToolUse]]\nmatcher = \"^Bash$\"\n\
              [[PreToolUse.hooks]]\ntype = \"command\"\n\
              command = \"python3 /tmp/pre.py\"\n")
      with
      | Ok hooks ->
          hooks.Hooks.state
          = [
              ( "/tmp/hooks.json:pre_tool_use:0:0",
                {
                  Hooks.enabled = Some false;
                  trusted_hash = Some "sha256:abc123";
                  trusted_content_hash = None;
                } );
            ]
          && Hooks.handler_count hooks.Hooks.events = 1
          && Hooks.groups_for hooks.Hooks.events "Stop" = []
          && (match Hooks.groups_for hooks.Hooks.events "PreToolUse" with
              | [ group ] ->
                  group.Hooks.matcher = Some "^Bash$"
                  && (match group.Hooks.hooks with
                      | [ Hooks.Command c ] ->
                          c.command = "python3 /tmp/pre.py"
                          && c.timeout_sec = None && not c.async_
                      | _ -> false)
              | _ -> false)
      | Error _ -> false)
     (* empty / defaults, BTreeMap sort + last-wins, unknown keys
        dropped at both levels, null Option fields, content hash *)
     && Hooks.decode_hooks_toml_json [] = Ok Hooks.default_hooks_toml
     && Hooks.decode_hooks_toml_toml (T.Table [])
        = Ok Hooks.default_hooks_toml
     && (match
           Hooks.decode_hooks_toml_json
             [
               ("bogus", Hooks.Json_int 1L);
               ( "state",
                 jobj
                   [
                     ( "b",
                       jobj
                         [
                           ("trusted_content_hash", Hooks.Json_string "sha256:z");
                           ("mystery", Hooks.Json_bool true);
                         ] );
                     ("a", jobj [ ("enabled", Hooks.Json_null) ]);
                     ("b", jobj [ ("enabled", Hooks.Json_bool true) ]);
                   ] );
             ]
         with
         | Ok hooks ->
             hooks.Hooks.state
             = [
                 ("a", Hooks.default_hook_state);
                 ( "b",
                   {
                     Hooks.default_hook_state with
                     Hooks.enabled = Some true;
                   } );
               ]
         | Error _ -> false)
     (* exact error wording *)
     && err
          (Hooks.decode_hooks_toml_json
             [ ("state", jobj [ ("x", jobj [ ("enabled", Hooks.Json_string "y") ]) ]) ])
        = "invalid type: string \"y\", expected a boolean for key `enabled`"
     && err
          (Hooks.decode_hooks_toml_json
             [ ("state", jobj [ ("x", jobj [ ("trusted_hash", Hooks.Json_int 1L) ]) ]) ])
        = "invalid type: integer `1`, expected a string for key `trusted_hash`"
     && err (Hooks.decode_hooks_toml_json [ ("state", Hooks.Json_int 1L) ])
        = "invalid type: integer `1`, expected a map for key `state`"
     && err (Hooks.decode_hooks_toml_json [ ("state", Hooks.Json_null) ])
        = "invalid type: unit value, expected a map for key `state`"
     && err
          (Hooks.decode_hooks_toml_json
             [ ("state", jobj [ ("x", Hooks.Json_int 1L) ]) ])
        = "invalid type: integer `1`, expected struct HookStateToml"
     && err
          (Hooks.decode_hooks_toml_json
             [
               ( "state",
                 jobj
                   [
                     ( "x",
                       jobj
                         [
                           ("enabled", Hooks.Json_bool true);
                           ("enabled", Hooks.Json_bool false);
                         ] );
                   ] );
             ])
        = "duplicate field `enabled`"
     && err
          (Hooks.decode_hooks_toml_json
             [ ("state", jobj []); ("state", jobj []) ])
        = "duplicate field `state`"
     && err (Hooks.decode_hooks_toml_toml (T.Integer 7L))
        = "invalid type: integer `7`, expected struct HooksToml"
     && err (Hooks.decode_hook_state_toml (T.Array []))
        = "invalid type: sequence, expected struct HookStateToml");
  check "hooks_toml/hooks_file/managed encode+debug exact (round 58)"
    (let contains s sub =
       try
         ignore (Str.search_forward (Str.regexp_string sub) s 0);
         true
       with Not_found -> false
     in
     let keys = function
       | Hooks.Json_object entries -> List.map fst entries
       | _ -> []
     in
     let group =
       {
         Hooks.matcher = None;
         hooks =
           [
             Hooks.Command
               {
                 command = "c";
                 command_windows = None;
                 timeout_sec = None;
                 async_ = false;
                 status_message = None;
                 on_failure = None;
                 include_workspace_roots = false;
                 additional_context_limit = None;
               };
           ];
       }
     in
     let events =
       List.map
         (fun e -> (e, if e = "PreToolUse" then [ group ] else []))
         Hooks.hook_event_names
     in
     (* HooksToml: 14 flattened events in declaration order, state
        last, sorted, skip-None inside entries *)
     (match
        Hooks.hooks_toml_to_json
          {
            Hooks.events;
            state =
              [
                ("b", Hooks.default_hook_state);
                ( "a",
                  {
                    Hooks.enabled = Some false;
                    trusted_hash = Some "sha256:abc123";
                    trusted_content_hash = None;
                  } );
              ];
          }
      with
      | Hooks.Json_object entries ->
          List.map fst entries = Hooks.hook_event_names @ [ "state" ]
          && List.assoc_opt "Stop" entries = Some (Hooks.Json_array [])
          && List.assoc_opt "state" entries
             = Some
                 (Hooks.Json_object
                    [
                      ( "a",
                        Hooks.Json_object
                          [
                            ("enabled", Hooks.Json_bool false);
                            ("trusted_hash", Hooks.Json_string "sha256:abc123");
                          ] );
                      ("b", Hooks.Json_object []);
                    ])
          && (match List.assoc_opt "PreToolUse" entries with
              | Some (Hooks.Json_array [ Hooks.Json_object g ]) ->
                  List.map fst g = [ "matcher"; "hooks" ]
                  && List.assoc_opt "matcher" g = Some Hooks.Json_null
              | _ -> false)
      | _ -> false)
     (* empty state skipped entirely *)
     && keys (Hooks.hooks_toml_to_json Hooks.default_hooks_toml)
        = Hooks.hook_event_names
     (* HooksFile: description skip-None, hooks always *)
     && keys
          (Hooks.hooks_file_to_json
             { Hooks.description = None; hooks = events })
        = [ "hooks" ]
     && keys
          (Hooks.hooks_file_to_json
             { Hooks.description = Some "d"; hooks = events })
        = [ "description"; "hooks" ]
     && Hooks.decode_hooks_file_json
          (match
             Hooks.hooks_file_to_json
               { Hooks.description = Some "d"; hooks = events }
           with
           | Hooks.Json_object entries -> entries
           | _ -> [])
        = Ok { Hooks.description = Some "d"; hooks = events }
     (* Managed: dirs null when unset, then flattened events *)
     && (match
           Hooks.managed_hooks_to_json
             {
               Hooks.managed_dir = Some "/enterprise/place";
               windows_managed_dir = None;
               hooks = events;
             }
         with
         | Hooks.Json_object entries ->
             List.map fst entries
             = [ "managed_dir"; "windows_managed_dir" ]
               @ Hooks.hook_event_names
             && List.assoc_opt "windows_managed_dir" entries
                = Some Hooks.Json_null
         | _ -> false)
     && Hooks.managed_hooks_handler_count
          {
            Hooks.managed_dir = None;
            windows_managed_dir = None;
            hooks = events;
          }
        = 1
     (* derived Debug spelling *)
     && Hooks.hook_state_debug
          {
            Hooks.enabled = Some false;
            trusted_hash = Some "sha256:abc123";
            trusted_content_hash = None;
          }
        = "HookStateToml { enabled: Some(false), trusted_hash: \
           Some(\"sha256:abc123\"), trusted_content_hash: None }"
     && contains
          (Hooks.hooks_toml_debug
             {
               Hooks.events;
               state =
                 [
                   ( "a",
                     {
                       Hooks.default_hook_state with
                       Hooks.enabled = Some true;
                     } );
                 ];
             })
          "HooksToml { events: HookEventsToml { pre_model_request: [], "
     && contains
          (Hooks.hooks_toml_debug
             {
               Hooks.events;
               state =
                 [
                   ( "a",
                     {
                       Hooks.default_hook_state with
                       Hooks.enabled = Some true;
                     } );
                 ];
             })
          "}, state: {\"a\": HookStateToml { enabled: Some(true), \
           trusted_hash: None, trusted_content_hash: None }} }"
     && contains
          (Hooks.hooks_file_debug
             { Hooks.description = None; hooks = events })
          "HooksFile { description: None, hooks: HookEventsToml {");
  check "hooks flatten document-order errors exact (round 58)"
    (let err = function Error e -> e | Ok _ -> "" in
     let jobj entries = Hooks.Json_object entries in
     (* state decodes inline, events after the flatten buffer: a
        state error beats an earlier ill-typed event *)
     err
       (Hooks.decode_hooks_toml_json
          [
            ("PreToolUse", Hooks.Json_int 1L);
            ("state", jobj [ ("x", jobj [ ("enabled", Hooks.Json_string "y") ]) ]);
          ])
     = "invalid type: string \"y\", expected a boolean for key `enabled`"
     (* events error in document order, not declaration order *)
     && err
          (Hooks.decode_hooks_toml_json
             [ ("Stop", Hooks.Json_int 2L); ("PreToolUse", Hooks.Json_int 1L) ])
        = "invalid type: integer `2`, expected a sequence for key `Stop`"
     && err
          (Hooks.decode_events_json
             [ ("Interrupt", Hooks.Json_bool true); ("PreModelRequest", Hooks.Json_int 1L) ])
        = "invalid type: boolean `true`, expected a sequence for key \
           `Interrupt`"
     (* repeated known event is duplicate-field at second sighting;
        an ill-typed first sighting errors first *)
     && err
          (Hooks.decode_hooks_toml_json
             [
               ("PreToolUse", Hooks.Json_array []);
               ("PreToolUse", Hooks.Json_array []);
             ])
        = "duplicate field `PreToolUse`"
     && err
          (Hooks.decode_hooks_toml_json
             [
               ("PreToolUse", Hooks.Json_int 1L);
               ("PreToolUse", Hooks.Json_array []);
             ])
        = "invalid type: integer `1`, expected a sequence for key `PreToolUse`"
     (* HooksFile single pass: ill-typed description before a later
        unknown key errors first; unknown first errors first *)
     && err
          (Hooks.decode_hooks_file_json
             [
               ("description", Hooks.Json_int 7L);
               ("SessionStart", Hooks.Json_array []);
             ])
        = "invalid type: integer `7`, expected a string for key `description`"
     && err
          (Hooks.decode_hooks_file_json
             [
               ("SessionStart", Hooks.Json_array []);
               ("description", Hooks.Json_int 7L);
             ])
        = "unknown field `SessionStart`"
     && err
          (Hooks.decode_hooks_file_json
             [
               ("description", Hooks.Json_string "a");
               ("description", Hooks.Json_null);
             ])
        = "duplicate field `description`"
     && err
          (Hooks.decode_hooks_file_json
             [ ("hooks", jobj []); ("hooks", jobj []) ])
        = "duplicate field `hooks`"
     (* managed JSON: dirs inline before buffered events, unknown
        keys dropped, duplicate dir rejected *)
     && err
          (Hooks.decode_managed_hooks_requirements_json
             [
               ("PreToolUse", Hooks.Json_int 1L);
               ("managed_dir", Hooks.Json_int 2L);
             ])
        = "invalid type: integer `2`, expected a string for key `managed_dir`"
     && err
          (Hooks.decode_managed_hooks_requirements_json
             [
               ("managed_dir", Hooks.Json_string "/a");
               ("managed_dir", Hooks.Json_null);
             ])
        = "duplicate field `managed_dir`"
     && (match
           Hooks.decode_managed_hooks_requirements_json
             [
               ("mystery", Hooks.Json_bool true);
               ("windows_managed_dir", Hooks.Json_string "C:\\enterprise");
             ]
         with
         | Ok m ->
             m.Hooks.managed_dir = None
             && m.Hooks.windows_managed_dir = Some "C:\\enterprise"
             && Hooks.managed_hooks_is_empty m = false
             && Hooks.managed_dir_for_platform ~windows:true m
                = Some "C:\\enterprise"
             && Hooks.managed_dir_for_platform ~windows:false m = None
         | Error _ -> false));
  check "tui effects rendering strict typed exact"
    (let err = function Error e -> e | Ok _ -> "<ok>" in
     let tbl entries = T.Table entries in
     Tui.decode_tui_effects_toml (tbl [])
     = Ok Tui.default_tui_effects
     && Tui.decode_tui_rendering_toml (tbl [])
        = Ok Tui.default_tui_rendering
     && Tui.decode_tui_effects_toml
          (parse_exn "title = false\nstarfield = false\n")
        = Ok
            {
              Tui.default_tui_effects with
              Tui.starfield = false;
              title = false;
            }
     (* unknown keys ignored, even repeated and ill-typed:
        deny_unknown_fields is schemars-only *)
     && Tui.decode_tui_effects_toml
          (tbl
             [
               ("mystery", T.Integer 1L);
               ("mystery", T.String "x");
               ("shimmer", T.Boolean false);
             ])
        = Ok { Tui.default_tui_effects with Tui.shimmer = false }
     && Tui.decode_tui_rendering_toml
          (tbl [ ("animations", T.Boolean false); ("math", T.Boolean false) ])
        = Ok { Tui.default_tui_rendering with Tui.math = false }
     (* document-order first error; duplicate at second sighting,
        ill-typed first sighting errors first *)
     && err
          (Tui.decode_tui_effects_toml
             (tbl [ ("welcome", T.Integer 1L); ("effort", T.String "x") ]))
        = "invalid type: integer `1`, expected a boolean"
     && err
          (Tui.decode_tui_effects_toml
             (tbl [ ("effort", T.String "x"); ("welcome", T.Integer 1L) ]))
        = "invalid type: string \"x\", expected a boolean"
     && err
          (Tui.decode_tui_effects_toml
             (tbl
                [ ("progress", T.Boolean true); ("progress", T.Integer 1L) ]))
        = "duplicate field `progress`"
     && err
          (Tui.decode_tui_effects_toml
             (tbl
                [ ("progress", T.Integer 1L); ("progress", T.Boolean true) ]))
        = "invalid type: integer `1`, expected a boolean"
     && err
          (Tui.decode_tui_rendering_toml
             (tbl [ ("tables", T.Array []); ("lists", T.Table []) ]))
        = "invalid type: sequence, expected a boolean"
     && err (Tui.decode_tui_rendering_toml (tbl [ ("lists", T.Table []) ]))
        = "invalid type: map, expected a boolean"
     && err (Tui.decode_tui_effects_toml (T.String "x"))
        = "invalid type: string \"x\", expected struct TuiEffects"
     && err (Tui.decode_tui_rendering_toml (T.Array []))
        = "invalid type: sequence, expected struct TuiRendering"
     && err (Tui.decode_tui_effects_toml (T.Boolean true))
        = "invalid type: boolean `true`, expected struct TuiEffects"
     (* encode: all fields, declaration order, no skipping;
        round trip through the strict decode *)
     && Tui.encode_tui_effects
          { Tui.default_tui_effects with Tui.welcome = false }
        = tbl
            [
              ("starfield", T.Boolean true);
              ("shimmer", T.Boolean true);
              ("welcome", T.Boolean false);
              ("effort", T.Boolean true);
              ("progress", T.Boolean true);
              ("title", T.Boolean true);
            ]
     && Tui.encode_tui_rendering
          {
            Tui.mermaid = false;
            math = true;
            tables = false;
            lists = true;
          }
        = tbl
            [
              ("mermaid", T.Boolean false);
              ("math", T.Boolean true);
              ("tables", T.Boolean false);
              ("lists", T.Boolean true);
            ]
     && (let effects =
           {
             Tui.starfield = false;
             shimmer = true;
             welcome = false;
             effort = true;
             progress = false;
             title = true;
           }
         in
         Tui.decode_tui_effects_toml (Tui.encode_tui_effects effects)
         = Ok effects)
     && Tui.debug_tui_effects Tui.default_tui_effects
        = "TuiEffects { starfield: true, shimmer: true, welcome: true, \
           effort: true, progress: true, title: true }"
     && Tui.debug_tui_rendering
          { Tui.default_tui_rendering with Tui.math = false }
        = "TuiRendering { mermaid: true, math: false, tables: true, \
           lists: true }");
  check "mouse scroll speed typed decode exact"
    (let err = function Error e -> e | Ok _ -> "<ok>" in
     Tui.decode_mouse_scroll_speed_toml (T.Float 0.5) = Ok (Some 0.5)
     && Tui.decode_mouse_scroll_speed_toml (T.Integer 2L) = Ok (Some 2.0)
     && Tui.decode_mouse_scroll_speed_toml (T.Float 5e-324)
        = Ok (Some 5e-324)
     && err (Tui.decode_mouse_scroll_speed_toml (T.Integer 0L))
        = "tui.mouse_scroll_speed must be a finite positive number"
     && err (Tui.decode_mouse_scroll_speed_toml (T.Integer (-3L)))
        = "tui.mouse_scroll_speed must be a finite positive number"
     && err (Tui.decode_mouse_scroll_speed_toml (T.Float (-0.0)))
        = "tui.mouse_scroll_speed must be a finite positive number"
     && err (Tui.decode_mouse_scroll_speed_toml (T.Float infinity))
        = "tui.mouse_scroll_speed must be a finite positive number"
     && err (Tui.decode_mouse_scroll_speed_toml (T.Float nan))
        = "tui.mouse_scroll_speed must be a finite positive number"
     && err (Tui.decode_mouse_scroll_speed_toml (T.String "fast"))
        = "invalid type: string \"fast\", expected f64"
     && err (Tui.decode_mouse_scroll_speed_toml (T.Boolean true))
        = "invalid type: boolean `true`, expected f64"
     && err (Tui.decode_mouse_scroll_speed_toml (T.Array []))
        = "invalid type: sequence, expected f64"
     && Tui.mouse_scroll_speed_schema_exclusive_minimum = Some 0.0);
  check "workspace announcement typed decode exact"
    (let err = function Error e -> e | Ok _ -> "<ok>" in
     let tbl entries = T.Table entries in
     let full =
       tbl
         [
           ("id", T.String "maintenance");
           ("message", T.String "Down at noon");
           ("title", T.String "Heads up");
           ("button_label", T.String "Details");
         ]
     in
     Tui.decode_workspace_announcement_toml full
     = Ok
         {
           Tui.id = "maintenance";
           message = "Down at noon";
           title = Some "Heads up";
           button_label = Some "Details";
         }
     (* Option fields missing are None; unknown keys ignored,
        even repeated *)
     && Tui.decode_workspace_announcement_toml
          (tbl
             [
               ("message", T.String "m");
               ("extra", T.Integer 1L);
               ("extra", T.Boolean true);
               ("id", T.String "a");
             ])
        = Ok
            {
              Tui.id = "a";
              message = "m";
              title = None;
              button_label = None;
            }
     (* missing-field in declaration order, after the map: a
        present ill-typed field beats a missing one *)
     && err (Tui.decode_workspace_announcement_toml (tbl []))
        = "missing field `id`"
     && err
          (Tui.decode_workspace_announcement_toml
             (tbl [ ("id", T.String "a") ]))
        = "missing field `message`"
     && err
          (Tui.decode_workspace_announcement_toml
             (tbl [ ("message", T.String "m") ]))
        = "missing field `id`"
     && err
          (Tui.decode_workspace_announcement_toml
             (tbl [ ("title", T.Integer 1L) ]))
        = "invalid type: integer `1`, expected a string"
     (* document-order first error across required and Option
        fields; duplicate at second sighting *)
     && err
          (Tui.decode_workspace_announcement_toml
             (tbl [ ("title", T.Integer 1L); ("id", T.Integer 2L) ]))
        = "invalid type: integer `1`, expected a string"
     && err
          (Tui.decode_workspace_announcement_toml
             (tbl [ ("id", T.Integer 2L); ("title", T.Integer 1L) ]))
        = "invalid type: integer `2`, expected a string"
     && err
          (Tui.decode_workspace_announcement_toml
             (tbl
                [
                  ("id", T.String "a");
                  ("id", T.Integer 2L);
                  ("message", T.String "m");
                ]))
        = "duplicate field `id`"
     && err
          (Tui.decode_workspace_announcement_toml
             (tbl
                [
                  ("title", T.String "t");
                  ("title", T.String "u");
                  ("id", T.String "a");
                  ("message", T.String "m");
                ]))
        = "duplicate field `title`"
     (* deserialize_map expecting wording for non-tables *)
     && err (Tui.decode_workspace_announcement_toml (T.String "x"))
        = "invalid type: string \"x\", expected a workspace announcement \
           table with id and message"
     && err (Tui.decode_workspace_announcement_toml (T.Array []))
        = "invalid type: sequence, expected a workspace announcement \
           table with id and message"
     (* Vec arm: always Some, file order kept, element decode
        errors whole-Vec before validation of earlier entries *)
     && Tui.decode_workspace_announcements_toml (T.Array [])
        = Ok (Some [])
     && (match
           Tui.decode_workspace_announcements_toml
             (T.Array
                [
                  tbl
                    [ ("id", T.String "z"); ("message", T.String "last") ];
                  tbl
                    [ ("id", T.String "a"); ("message", T.String "first") ];
                ])
         with
         | Ok (Some [ first; second ]) ->
             first.Tui.id = "z" && second.Tui.id = "a"
         | _ -> false)
     && err
          (Tui.decode_workspace_announcements_toml
             (T.Array
                [
                  tbl [ ("id", T.String " "); ("message", T.String "m") ];
                  tbl [ ("id", T.Integer 2L); ("message", T.String "m") ];
                ]))
        = "invalid type: integer `2`, expected a string"
     && err
          (Tui.decode_workspace_announcements_toml
             (T.Array
                [
                  tbl [ ("id", T.String "a"); ("message", T.String "m") ];
                  tbl [ ("id", T.String "a"); ("message", T.String "n") ];
                ]))
        = "workspace_announcements[1].id must be nonblank and unique"
     && err (Tui.decode_workspace_announcements_toml (T.Integer 7L))
        = "invalid type: integer `7`, expected a sequence"
     && Tui.debug_workspace_announcement
          {
            Tui.id = "a\"b";
            message = "line\nbreak";
            title = None;
            button_label = Some "Go";
          }
        = "WorkspaceAnnouncementToml { id: \"a\\\"b\", message: \
           \"line\\nbreak\", title: None, button_label: Some(\"Go\") }");

  check "application network strict typed exact"
    (let err = function Error e -> e | Ok _ -> "<ok>" in
     let tbl entries = T.Table entries in
     let net entries = Ext.decode_application_network (tbl entries) in
     let domains entries = net [ ("domains", tbl entries) ] in
     let domain_err =
       "application.network.domains requires exact ASCII domain \
        names without URLs, ports, or wildcards"
     in
     net [] = Ok { Ext.enabled = true; domains = [] }
     && net [ ("enabled", T.Boolean false) ]
        = Ok { Ext.enabled = false; domains = [] }
     (* normalization (one trailing dot, ASCII lowercase) and
        BTreeMap order of the normalized domains *)
     && domains
          [
            ("EXAMPLE.com.", T.String "deny");
            ("localhost", T.String "allow");
            ("a.example.com", T.String "allow");
          ]
        = Ok
            {
              Ext.enabled = true;
              domains =
                [
                  ("a.example.com", "allow");
                  ("example.com", "deny");
                  ("localhost", "allow");
                ];
            }
     && domains [ ("a-1.2b", T.String "allow") ]
        = Ok { Ext.enabled = true; domains = [ ("a-1.2b", "allow") ] }
     (* exact duplicate keys: last wins, but an ill-typed first
        sighting still errors in document order *)
     && domains
          [ ("x.com", T.String "allow"); ("x.com", T.String "deny") ]
        = Ok { Ext.enabled = true; domains = [ ("x.com", "deny") ] }
     && err (domains [ ("x.com", T.Integer 7L); ("x.com", T.String "allow") ])
        = "invalid type: integer `7`, expected enum \
           NetworkDomainPermissionToml"
     && err (domains [ ("x.com", T.String "prompt") ])
        = "unknown variant `prompt`, expected `allow` or `deny`"
     && err (domains [ ("x.com", T.String "Allow") ])
        = "unknown variant `Allow`, expected `allow` or `deny`"
     && err (domains [ ("x.com", T.Boolean true) ])
        = "invalid type: boolean `true`, expected enum \
           NetworkDomainPermissionToml"
     && err (net [ ("domains", T.String "x") ])
        = "invalid type: string \"x\", expected a map"
     && err (net [ ("enabled", T.String "true") ])
        = "invalid type: string \"true\", expected a boolean"
     && err (net [ ("enabled", T.Integer 1L) ])
        = "invalid type: integer `1`, expected a boolean"
     (* deny_unknown_fields on the inner Network struct, in
        document order against ill-typed known fields *)
     && err (net [ ("allowed_domains", T.Array []) ])
        = "unknown field `allowed_domains`, expected `enabled` or \
           `domains`"
     && err
          (net
             [ ("enabled", T.String "x"); ("allowed_domains", T.Array []) ])
        = "invalid type: string \"x\", expected a boolean"
     && err
          (net
             [ ("allowed_domains", T.Array []); ("enabled", T.String "x") ])
        = "unknown field `allowed_domains`, expected `enabled` or \
           `domains`"
     && err
          (net [ ("enabled", T.Boolean true); ("enabled", T.String "x") ])
        = "duplicate field `enabled`"
     && err (net [ ("domains", tbl []); ("domains", tbl []) ])
        = "duplicate field `domains`"
     && err (Ext.decode_application_network (T.String "x"))
        = "invalid type: string \"x\", expected struct Network"
     && err (Ext.decode_application_network (T.Array []))
        = "invalid type: sequence, expected struct Network"
     (* domain-name validation runs after the whole struct
        decodes: a later ill-typed or unknown field beats it *)
     && err
          (net
             [
               ("domains", tbl [ ("*.example.com", T.String "allow") ]);
               ("enabled", T.String "x");
             ])
        = "invalid type: string \"x\", expected a boolean"
     && err
          (net
             [
               ("domains", tbl [ ("*.example.com", T.String "allow") ]);
               ("bogus", T.Boolean true);
             ])
        = "unknown field `bogus`, expected `enabled` or `domains`"
     && List.for_all
          (fun domain -> err (domains [ (domain, T.String "allow") ]) = domain_err)
          [
            "*.example.com";
            "https://example.com";
            "example.com:443";
            "example..com";
            " example.com";
            "-a.com";
            "a-.com";
            "a_b.com";
            "";
            ".";
            "example.com..";
            "ex\xc3\xa4mple.com";
            String.make 64 'a' ^ ".com";
            String.concat "."
              [
                String.make 63 'a';
                String.make 63 'b';
                String.make 63 'c';
                String.make 62 'd';
              ];
          ]
     && (match
           domains
             [
               ( String.concat "."
                   [
                     String.make 63 'a';
                     String.make 63 'b';
                     String.make 63 'c';
                     String.make 61 'd';
                   ],
                 T.String "allow" );
             ]
         with
         | Ok { Ext.domains = [ (domain, "allow") ]; _ } ->
             String.length domain = 253
         | _ -> false)
     (* duplicate after normalization names the original
        spelling that collided, in sorted original-key order *)
     && err
          (domains
             [
               ("EXAMPLE.com", T.String "allow");
               ("example.com.", T.String "deny");
             ])
        = "duplicate application.network domain after normalization: \
           \"example.com.\""
     && err
          (domains
             [
               ("example.com", T.String "allow");
               ("EXAMPLE.COM.", T.String "deny");
             ])
        = "duplicate application.network domain after normalization: \
           \"example.com\"");
  check "application storage strict typed exact"
    (let err = function Error e -> e | Ok _ -> "<ok>" in
     let tbl entries = T.Table entries in
     let app entries = Ext.decode_application_requirements_toml (tbl entries) in
     let storage entries = Ext.decode_application_storage_toml (tbl entries) in
     app [] = Ok Ext.default_application_requirements
     && Ext.application_requirements_is_empty
          Ext.default_application_requirements
     && (match app [ ("network", tbl []) ] with
         | Ok ({ Ext.network = Some { Ext.enabled = true; domains = [] }; _ }
               as requirements) ->
             not (Ext.application_requirements_is_empty requirements)
         | _ -> false)
     && (match app [ ("storage", tbl []) ] with
         | Ok
             ({ Ext.storage = Some storage; _ } as requirements) ->
             Ext.application_storage_is_empty storage
             && Ext.application_requirements_is_empty requirements
         | _ -> false)
     && err (app [ ("workload_grants", T.Array []) ])
        = "unknown field `workload_grants`, expected `network` or \
           `storage`"
     && err (app [ ("network", tbl []); ("network", tbl []) ])
        = "duplicate field `network`"
     && err (app [ ("storage", tbl []); ("storage", tbl []) ])
        = "duplicate field `storage`"
     && err (Ext.decode_application_requirements_toml (T.Integer 7L))
        = "invalid type: integer `7`, expected struct \
           ApplicationRequirementsToml"
     (* document order across the two sub-tables *)
     && err
          (app
             [
               ("storage", tbl [ ("bogus", T.Boolean true) ]);
               ("network", tbl [ ("bogus", T.Boolean true) ]);
             ])
        = "unknown field `bogus`, expected `default_project_parent` or \
           `projectless_workspace_root`"
     && err
          (app
             [
               ("network", tbl [ ("bogus", T.Boolean true) ]);
               ("storage", tbl [ ("bogus", T.Boolean true) ]);
             ])
        = "unknown field `bogus`, expected `enabled` or `domains`"
     (* absolute paths absolutize-normalize *)
     && storage
          [
            ("default_project_parent", T.String "/srv/./projects/../chats");
            ("projectless_workspace_root", T.String "//srv//x/");
          ]
        = Ok
            {
              Ext.default_project_parent = Some "/srv/chats";
              projectless_workspace_root = Some "/srv/x";
            }
     && storage [ ("default_project_parent", T.String "/..") ]
        = Ok
            {
              Ext.default_project_parent = Some "/";
              projectless_workspace_root = None;
            }
     && List.for_all
          (fun path ->
            err (storage [ ("default_project_parent", T.String path) ])
            = "path is not absolute: " ^ path)
          [ "relative"; "./x"; "../x"; "${HOME}/Codex"; "~user"; "" ]
     && err (storage [ ("default_project_parent", T.Boolean false) ])
        = "invalid type: boolean `false`, expected path string"
     && err (storage [ ("projectless_workspace_root", T.Integer 7L) ])
        = "invalid type: integer `7`, expected path string"
     && err (storage [ ("default_project_parent", T.Array []) ])
        = "invalid type: sequence, expected path string"
     && err (storage [ ("default_project_parrent", T.String "/srv") ])
        = "unknown field `default_project_parrent`, expected \
           `default_project_parent` or `projectless_workspace_root`"
     && err
          (storage
             [
               ("default_project_parent", T.String "/srv");
               ("default_project_parent", T.String "relative");
             ])
        = "duplicate field `default_project_parent`"
     && err (Ext.decode_application_storage_toml (T.String "x"))
        = "invalid type: string \"x\", expected struct \
           ApplicationStorageRequirementsToml"
     (* home expansion against the supplied effective home *)
     && Ext.decode_application_storage_toml ~home:"/home/u"
          (tbl [ ("default_project_parent", T.String "~") ])
        = Ok
            {
              Ext.default_project_parent = Some "/home/u";
              projectless_workspace_root = None;
            }
     && Ext.decode_application_storage_toml ~home:"/home/u"
          (tbl [ ("default_project_parent", T.String "~/projects") ])
        = Ok
            {
              Ext.default_project_parent = Some "/home/u/projects";
              projectless_workspace_root = None;
            }
     && Ext.decode_application_storage_toml ~home:"/home/u"
          (tbl [ ("default_project_parent", T.String "~//a/../b") ])
        = Ok
            {
              Ext.default_project_parent = Some "/home/u/b";
              projectless_workspace_root = None;
            }
     && err
          (Ext.decode_application_storage_toml ~home:"/home/u"
             (tbl [ ("default_project_parent", T.String "~user") ]))
        = "path is not absolute: ~user"
     (* apply_to_config desktop projection *)
     && Ext.application_storage_apply_to_desktop
          Ext.default_application_storage_requirements None
        = None
     && Ext.application_storage_apply_to_desktop
          {
            Ext.default_project_parent = Some "/srv/projects";
            projectless_workspace_root = None;
          }
          None
        = Some [ ("defaultProjectParent", T.String "/srv/projects") ]
     && Ext.application_storage_apply_to_desktop
          {
            Ext.default_project_parent = Some "/srv/projects";
            projectless_workspace_root = Some "/srv/chats";
          }
          (Some
             [
               ("defaultProjectParent", T.String "local");
               ("localeOverride", T.String "fr-FR");
             ])
        = Some
            [
              ("defaultProjectParent", T.String "/srv/projects");
              ("localeOverride", T.String "fr-FR");
              ("projectlessWorkspaceRoot", T.String "/srv/chats");
            ]
     (* exact_requirement_for_config_path zip overlap *)
     && (let both =
           {
             Ext.default_project_parent = Some "/srv/projects";
             projectless_workspace_root = Some "/srv/chats";
           }
         in
         Ext.application_storage_exact_requirement both []
         = Some "desktop.defaultProjectParent"
         && Ext.application_storage_exact_requirement both [ "desktop" ]
            = Some "desktop.defaultProjectParent"
         && Ext.application_storage_exact_requirement both
              [ "desktop"; "projectlessWorkspaceRoot" ]
            = Some "desktop.projectlessWorkspaceRoot"
         && Ext.application_storage_exact_requirement both
              [ "desktop"; "defaultProjectParent"; "extra" ]
            = Some "desktop.defaultProjectParent"
         && Ext.application_storage_exact_requirement both
              [ "desktop"; "localeOverride" ]
            = None
         && Ext.application_storage_exact_requirement both [ "model" ] = None
         && Ext.application_storage_exact_requirement both [ "desktopx" ]
            = None)
     && Ext.application_storage_exact_requirement
          {
            Ext.default_project_parent = None;
            projectless_workspace_root = Some "/srv/chats";
          }
          []
        = Some "desktop.projectlessWorkspaceRoot"
     && Ext.application_storage_exact_requirement
          Ext.default_application_storage_requirements []
        = None);
  check "in app browser requirements strict typed exact"
    (let err = function Error e -> e | Ok _ -> "<ok>" in
     let tbl entries = T.Table entries in
     let decode entries = Ext.decode_in_app_browser_requirements_toml (tbl entries) in
     decode [] = Ok Ext.default_in_app_browser_requirements
     && decode [ ("allow_external_browser_settings_import", T.Boolean true) ]
        = Ok { Ext.allow_external_browser_settings_import = Some true }
     && decode [ ("allow_external_browser_settings_import", T.Boolean false) ]
        = Ok { Ext.allow_external_browser_settings_import = Some false }
     && Ext.in_app_browser_import_allowed
          Ext.default_in_app_browser_requirements
     && Ext.in_app_browser_import_allowed
          { Ext.allow_external_browser_settings_import = Some true }
     && not
          (Ext.in_app_browser_import_allowed
             { Ext.allow_external_browser_settings_import = Some false })
     (* no deny_unknown_fields: unknown keys ignored, even
        repeated and ill-typed *)
     && decode
          [
            ("mystery", T.Integer 1L);
            ("mystery", T.String "x");
            ("allow_external_browser_settings_import", T.Boolean false);
          ]
        = Ok { Ext.allow_external_browser_settings_import = Some false }
     && err
          (decode
             [
               ("allow_external_browser_settings_import", T.Boolean true);
               ("allow_external_browser_settings_import", T.String "x");
             ])
        = "duplicate field `allow_external_browser_settings_import`"
     && err
          (decode
             [ ("allow_external_browser_settings_import", T.String "false") ])
        = "invalid type: string \"false\", expected a boolean"
     && err
          (decode [ ("allow_external_browser_settings_import", T.Integer 1L) ])
        = "invalid type: integer `1`, expected a boolean"
     && err
          (decode [ ("allow_external_browser_settings_import", T.Array []) ])
        = "invalid type: sequence, expected a boolean"
     && err
          (decode [ ("allow_external_browser_settings_import", tbl []) ])
        = "invalid type: map, expected a boolean"
     && err (Ext.decode_in_app_browser_requirements_toml (T.String "x"))
        = "invalid type: string \"x\", expected struct \
           InAppBrowserRequirementsToml"
     (* derived Debug spellings *)
     && Ext.debug_in_app_browser_requirements
          Ext.default_in_app_browser_requirements
        = "InAppBrowserRequirementsToml { \
           allow_external_browser_settings_import: None }"
     && Ext.debug_in_app_browser_requirements
          { Ext.allow_external_browser_settings_import = Some false }
        = "InAppBrowserRequirementsToml { \
           allow_external_browser_settings_import: Some(false) }"
     && Ext.debug_application_network { Ext.enabled = true; domains = [] }
        = "ApplicationNetworkRequirementsToml { enabled: true, domains: \
           {} }"
     && Ext.debug_application_network
          {
            Ext.enabled = false;
            domains = [ ("a.com", "allow"); ("b.com", "deny") ];
          }
        = "ApplicationNetworkRequirementsToml { enabled: false, domains: \
           {\"a.com\": Allow, \"b.com\": Deny} }"
     && Ext.debug_application_storage
          {
            Ext.default_project_parent = Some "/srv/projects";
            projectless_workspace_root = None;
          }
        = "ApplicationStorageRequirementsToml { default_project_parent: \
           Some(\"/srv/projects\"), projectless_workspace_root: None }"
     && Ext.debug_application_requirements
          Ext.default_application_requirements
        = "ApplicationRequirementsToml { network: None, storage: None }"
     && Ext.debug_application_requirements
          {
            Ext.network = Some { Ext.enabled = true; domains = [] };
            storage = Some Ext.default_application_storage_requirements;
          }
        = "ApplicationRequirementsToml { network: \
           Some(ApplicationNetworkRequirementsToml { enabled: true, \
           domains: {} }), storage: \
           Some(ApplicationStorageRequirementsToml { \
           default_project_parent: None, projectless_workspace_root: \
           None }) }");

  check "browser use requirements strict typed exact"
    (let err = function Error e -> e | Ok _ -> "<ok>" in
     let tbl entries = T.Table entries in
     let decode entries = Bcr.decode_browser_use_requirements (tbl entries) in
     let policy entries =
       Bcr.decode_browser_origin_policy_requirements (tbl entries)
     in
     decode [] = Ok Bcr.default_browser_use_requirements
     && Bcr.browser_use_requirements_is_empty
          Bcr.default_browser_use_requirements
     && decode [ ("allow_webmcp", T.Boolean false) ]
        = Ok
            {
              Bcr.default_browser_use_requirements with
              allow_webmcp = Some false;
            }
     && not
          (Bcr.browser_use_requirements_is_empty
             {
               Bcr.default_browser_use_requirements with
               allow_webmcp = Some false;
             })
     (* unknown keys ignored even repeated / ill-typed, incl.
        config-only and sibling spellings *)
     && decode
          [
            ("iab", tbl [ ("request_headers", T.Integer 7L) ]);
            ("iab", T.String "x");
            ("allow_webmcp", T.Boolean true);
          ]
        = Ok
            {
              Bcr.default_browser_use_requirements with
              allow_webmcp = Some true;
            }
     && err (decode [ ("allow_webmcp", T.String "true") ])
        = "invalid type: string \"true\", expected a boolean"
     && err (decode [ ("allow_webmcp", T.Integer 1L) ])
        = "invalid type: integer `1`, expected a boolean"
     && err (decode [ ("allow_webmcp", T.Array []) ])
        = "invalid type: sequence, expected a boolean"
     && err
          (decode
             [
               ("allow_webmcp", T.Boolean true);
               ("allow_webmcp", T.String "x");
             ])
        = "duplicate field `allow_webmcp`"
     (* document-order first error across sub-tables *)
     && err
          (decode
             [
               ("disable_auto_review", T.String "x");
               ("allow_webmcp", T.Integer 1L);
             ])
        = "invalid type: string \"x\", expected a boolean"
     && err (Bcr.decode_browser_use_requirements (T.String "x"))
        = "invalid type: string \"x\", expected struct \
           BrowserUseRequirementsToml"
     && err (decode [ ("extension", T.Integer 7L) ])
        = "invalid type: integer `7`, expected struct \
           BrowserUseExtensionRequirementsToml"
     (* origin policy: requirements-only fields, lifetime enum *)
     && policy
          [
            ("access", T.String "allow");
            ("auto_review", T.String "deny");
            ("persistent_approval", T.Boolean true);
            ("access_approval_lifetime", T.String "thread");
          ]
        = Ok
            {
              Bcr.default_browser_origin_policy_requirements with
              access = Some Bcr.Allow;
              auto_review = Some Bcr.Deny;
              persistent_approval = Some true;
              access_approval_lifetime = Some Bcr.Thread;
            }
     && policy [ ("access_approval_lifetime", T.String "turn") ]
        = Ok
            {
              Bcr.default_browser_origin_policy_requirements with
              access_approval_lifetime = Some Bcr.Turn;
            }
     && err (policy [ ("access_approval_lifetime", T.String "session") ])
        = "unknown variant `session`, expected `turn` or `thread`"
     && err (policy [ ("access_approval_lifetime", T.String "Turn") ])
        = "unknown variant `Turn`, expected `turn` or `thread`"
     && err (policy [ ("access_approval_lifetime", T.Integer 7L) ])
        = "invalid type: integer `7`, expected enum \
           BrowserUseAccessApprovalLifetimeToml"
     && err (policy [ ("access", T.String "prompt") ])
        = "unknown variant `prompt`, expected `allow` or `deny`"
     && err (policy [ ("access", T.Integer 7L) ])
        = "invalid type: integer `7`, expected enum \
           AllowDenyRequirementToml"
     && err (policy [ ("access", T.Boolean true) ])
        = "invalid type: boolean `true`, expected enum \
           AllowDenyRequirementToml"
     && err (policy [ ("persistent_approval", T.String "yes") ])
        = "invalid type: string \"yes\", expected a boolean"
     && err
          (policy
             [ ("access", T.String "allow"); ("access", T.String "deny") ])
        = "duplicate field `access`"
     && err (Bcr.decode_browser_origin_policy_requirements (T.Array []))
        = "invalid type: sequence, expected struct \
           BrowserUseOriginPolicyToml"
     (* origins BTreeMap order, exact-duplicate last wins after
        decoding every sighting *)
     && (match
           decode
             [
               ( "origins",
                 tbl
                   [
                     ("https://b.example", tbl []);
                     ( "https://a.example",
                       tbl [ ("downloads", T.String "deny") ] );
                     ( "https://b.example",
                       tbl [ ("uploads", T.String "allow") ] );
                   ] );
             ]
         with
         | Ok r -> (
             match r.Bcr.origins with
             | Some [ (a, pa); (b, pb) ] ->
                 a = "https://a.example" && b = "https://b.example"
                 && pa.Bcr.downloads = Some Bcr.Deny
                 && pb.Bcr.uploads = Some Bcr.Allow
             | _ -> false)
         | Error _ -> false)
     && err
          (decode
             [
               ( "origins",
                 tbl
                   [
                     ( "https://a.example",
                       tbl [ ("access", T.Integer 7L) ] );
                     ("https://a.example", tbl []);
                   ] );
             ])
        = "invalid type: integer `7`, expected enum \
           AllowDenyRequirementToml"
     && err (decode [ ("origins", T.String "x") ])
        = "invalid type: string \"x\", expected a map"
     (* is_empty: present-but-empty extension / default policy /
        origins still empty; present empty request_headers and
        any present scalar are not *)
     && (match decode [ ("extension", tbl []) ] with
         | Ok r -> Bcr.browser_use_requirements_is_empty r
         | Error _ -> false)
     && (match
           decode
             [
               ("default_origin_policy", tbl []);
               ("origins", tbl [ ("https://a.example", tbl []) ]);
             ]
         with
         | Ok r -> Bcr.browser_use_requirements_is_empty r
         | Error _ -> false)
     && (match
           decode
             [
               ( "origins",
                 tbl
                   [
                     ( "https://a.example",
                       tbl [ ("persistent_approval", T.Boolean false) ] );
                   ] );
             ]
         with
         | Ok r -> not (Bcr.browser_use_requirements_is_empty r)
         | Error _ -> false)
     (* derived Debug spellings *)
     && Bcr.debug_browser_use_requirements
          Bcr.default_browser_use_requirements
        = "BrowserUseRequirementsToml { extension: None, allow_webmcp: \
           None, bypass_network_sandbox_policy: None, \
           allow_history_access: None, disable_auto_review: None, \
           allow_global_persistent_approval: None, \
           default_origin_policy: None, origins: None }"
     && Bcr.debug_browser_origin_policy_requirements
          {
            Bcr.default_browser_origin_policy_requirements with
            access = Some Bcr.Allow;
            access_approval_lifetime = Some Bcr.Turn;
          }
        = "BrowserUseOriginPolicyToml { access: Some(Allow), downloads: \
           None, uploads: None, full_cdp_access: None, auto_review: \
           None, persistent_approval: None, access_approval_lifetime: \
           Some(Turn) }");

  check "browser extension request header strict typed exact"
    (let err = function Error e -> e | Ok _ -> "<ok>" in
     let tbl entries = T.Table entries in
     let header entries = Bcr.decode_request_header (tbl entries) in
     let ext entries =
       Bcr.decode_browser_extension_requirements (tbl entries)
     in
     header
       [ ("name", T.String "x-browser-agent"); ("value", T.String "ChatGPT/{{session_id}}") ]
     = Ok { Bcr.name = "x-browser-agent"; value = "ChatGPT/{{session_id}}" }
     && ext [ ("request_headers", T.Array []) ]
        = Ok { Bcr.request_headers = Some [] }
     && (match
           Bcr.decode_browser_use_requirements
             (tbl
                [
                  ( "extension",
                    tbl [ ("request_headers", T.Array []) ] );
                ])
         with
         | Ok r -> not (Bcr.browser_use_requirements_is_empty r)
         | Error _ -> false)
     (* list order kept, whole list decoded in order *)
     && (match
           ext
             [
               ( "request_headers",
                 T.Array
                   [
                     tbl
                       [ ("name", T.String "b"); ("value", T.String "2") ];
                     tbl
                       [ ("name", T.String "a"); ("value", T.String "1") ];
                   ] );
             ]
         with
         | Ok { Bcr.request_headers = Some [ first; second ] } ->
             first.Bcr.name = "b" && second.Bcr.name = "a"
         | _ -> false)
     (* deny_unknown_fields, document order vs ill-typed fields *)
     && err
          (header
             [
               ("name", T.String "x-test");
               ("value", T.String "ok");
               ("typo", T.Boolean true);
             ])
        = "unknown field `typo`, expected `name` or `value`"
     && err
          (header [ ("typo", T.Boolean true); ("name", T.Integer 7L) ])
        = "unknown field `typo`, expected `name` or `value`"
     && err
          (header [ ("name", T.Integer 7L); ("typo", T.Boolean true) ])
        = "invalid type: integer `7`, expected a string"
     (* missing-field declaration order; present ill-typed and
        unknown beat missing *)
     && err (header []) = "missing field `name`"
     && err (header [ ("name", T.String "x-test") ])
        = "missing field `value`"
     && err (header [ ("value", T.String "ok") ]) = "missing field `name`"
     && err (header [ ("value", T.Integer 1L) ])
        = "invalid type: integer `1`, expected a string"
     && err (header [ ("typo", T.Boolean true) ])
        = "unknown field `typo`, expected `name` or `value`"
     && err
          (header
             [
               ("name", T.String "a");
               ("name", T.String "b");
               ("value", T.String "ok");
             ])
        = "duplicate field `name`"
     && err (Bcr.decode_request_header (T.String "x"))
        = "invalid type: string \"x\", expected struct RequestHeaderToml"
     && err (ext [ ("request_headers", T.Boolean true) ])
        = "invalid type: boolean `true`, expected a sequence"
     && err (ext [ ("request_headers", T.Array [ T.String "x" ]) ])
        = "invalid type: string \"x\", expected struct RequestHeaderToml"
     (* extension table itself ignores unknown keys *)
     && ext [ ("future", T.Integer 7L); ("future", T.String "x") ]
        = Ok { Bcr.request_headers = None }
     && err
          (ext
             [
               ("request_headers", T.Array []);
               ("request_headers", T.Array []);
             ])
        = "duplicate field `request_headers`"
     (* hand-written redacted Debug, incl. inside the parent *)
     && Bcr.debug_request_header
          { Bcr.name = "x-company-token"; value = "private-header-token" }
        = "RequestHeaderToml { name: \"x-company-token\", value: \
           \"[REDACTED]\" }"
     && (let debug =
           Bcr.debug_browser_use_requirements
             {
               Bcr.default_browser_use_requirements with
               extension =
                 Some
                   {
                     Bcr.request_headers =
                       Some
                         [
                           {
                             Bcr.name = "x-company-token";
                             value = "private-header-token";
                           };
                         ];
                   };
             }
         in
         debug
         = "BrowserUseRequirementsToml { extension: \
            Some(BrowserUseExtensionRequirementsToml { request_headers: \
            Some([RequestHeaderToml { name: \"x-company-token\", value: \
            \"[REDACTED]\" }]) }), allow_webmcp: None, \
            bypass_network_sandbox_policy: None, allow_history_access: \
            None, disable_auto_review: None, \
            allow_global_persistent_approval: None, \
            default_origin_policy: None, origins: None }"
         && not
              (let needle = "private-header-token" in
               let rec contains i =
                 i + String.length needle <= String.length debug
                 && (String.sub debug i (String.length needle) = needle
                    || contains (i + 1))
               in
               contains 0)));

  check "computer use requirements strict typed exact"
    (let err = function Error e -> e | Ok _ -> "<ok>" in
     let tbl entries = T.Table entries in
     let decode entries =
       Bcr.decode_computer_use_requirements (tbl entries)
     in
     let exe entries =
       Bcr.decode_computer_use_windows_exe_requirement (tbl entries)
     in
     decode [] = Ok Bcr.default_computer_use_requirements
     && Bcr.computer_use_requirements_is_empty
          Bcr.default_computer_use_requirements
     && decode
          [
            ("allow_locked_computer_use", T.Boolean false);
            ("default_app_access", T.String "deny");
          ]
        = Ok
            {
              Bcr.default_computer_use_requirements with
              allow_locked_computer_use = Some false;
              default_app_access = Some Bcr.Deny;
            }
     && not
          (Bcr.computer_use_requirements_is_empty
             {
               Bcr.default_computer_use_requirements with
               default_app_access = Some Bcr.Deny;
             })
     (* unknown keys ignored even repeated / ill-typed *)
     && decode [ ("future", T.Integer 7L); ("future", T.String "x") ]
        = Ok Bcr.default_computer_use_requirements
     && err (decode [ ("allow_persistent_approval", T.String "yes") ])
        = "invalid type: string \"yes\", expected a boolean"
     && err (decode [ ("default_app_access", T.String "prompt") ])
        = "unknown variant `prompt`, expected `allow` or `deny`"
     && err (decode [ ("default_app_access", T.Integer 7L) ])
        = "invalid type: integer `7`, expected enum \
           AllowDenyRequirementToml"
     && err
          (decode
             [
               ("default_app_access", T.String "allow");
               ("default_app_access", T.String "deny");
             ])
        = "duplicate field `default_app_access`"
     && err (Bcr.decode_computer_use_requirements (T.Array []))
        = "invalid type: sequence, expected struct \
           ComputerUseRequirementsToml"
     && err (decode [ ("macos", T.Integer 7L) ])
        = "invalid type: integer `7`, expected struct \
           ComputerUseMacosRequirementsToml"
     && err (decode [ ("windows", T.String "x") ])
        = "invalid type: string \"x\", expected struct \
           ComputerUseWindowsRequirementsToml"
     (* bundle_ids / aumids BTreeMap order, duplicate last wins *)
     && (match
           decode
             [
               ( "macos",
                 tbl
                   [
                     ( "bundle_ids",
                       tbl
                         [
                           ("com.b", T.String "allow");
                           ("com.a", T.String "deny");
                           ("com.b", T.String "deny");
                         ] );
                   ] );
               ( "windows",
                 tbl
                   [
                     ( "aumids",
                       tbl
                         [
                           ("B_app", T.String "allow");
                           ("A_app", T.String "deny");
                         ] );
                   ] );
             ]
         with
         | Ok r -> (
             match (r.Bcr.macos, r.Bcr.windows) with
             | Some macos, Some windows ->
                 macos.Bcr.bundle_ids
                 = Some [ ("com.a", Bcr.Deny); ("com.b", Bcr.Deny) ]
                 && windows.Bcr.aumids
                    = Some [ ("A_app", Bcr.Deny); ("B_app", Bcr.Allow) ]
             | _ -> false)
         | Error _ -> false)
     && err
          (decode
             [
               ( "macos",
                 tbl [ ("bundle_ids", tbl [ ("com.a", T.Integer 7L) ]) ] );
             ])
        = "invalid type: integer `7`, expected enum \
           AllowDenyRequirementToml"
     && err (decode [ ("macos", tbl [ ("bundle_ids", T.String "x") ]) ])
        = "invalid type: string \"x\", expected a map"
     (* windows exe: required-field order, present errors first *)
     && exe
          [
            ("publisher_name", T.String "Contoso");
            ("product_name", T.String "App");
            ("access", T.String "allow");
          ]
        = Ok
            {
              Bcr.publisher_name = "Contoso";
              product_name = "App";
              binary_name = None;
              exe_access = Bcr.Allow;
            }
     && err (exe []) = "missing field `publisher_name`"
     && err (exe [ ("publisher_name", T.String "Contoso") ])
        = "missing field `product_name`"
     && err
          (exe
             [
               ("publisher_name", T.String "Contoso");
               ("product_name", T.String "App");
             ])
        = "missing field `access`"
     && err (exe [ ("access", T.String "prompt") ])
        = "unknown variant `prompt`, expected `allow` or `deny`"
     && err (exe [ ("binary_name", T.Integer 7L) ])
        = "invalid type: integer `7`, expected a string"
     && err (Bcr.decode_computer_use_windows_exe_requirement (T.String "x"))
        = "invalid type: string \"x\", expected struct \
           ComputerUseWindowsExeRequirementToml"
     && err (decode [ ("windows", tbl [ ("exes", T.String "x") ]) ])
        = "invalid type: string \"x\", expected a sequence"
     (* is_empty: present empty maps / list still empty *)
     && (match
           decode
             [
               ("macos", tbl [ ("bundle_ids", tbl []) ]);
               ( "windows",
                 tbl [ ("aumids", tbl []); ("exes", T.Array []) ] );
             ]
         with
         | Ok r -> Bcr.computer_use_requirements_is_empty r
         | Error _ -> false)
     && (match decode [ ("macos", tbl []) ] with
         | Ok r -> Bcr.computer_use_requirements_is_empty r
         | Error _ -> false)
     (* derived Debug spellings *)
     && Bcr.debug_computer_use_requirements
          Bcr.default_computer_use_requirements
        = "ComputerUseRequirementsToml { allow_locked_computer_use: \
           None, allow_persistent_approval: None, default_app_access: \
           None, macos: None, windows: None }"
     && Bcr.debug_computer_use_requirements
          {
            Bcr.default_computer_use_requirements with
            macos =
              Some { Bcr.bundle_ids = Some [ ("com.a", Bcr.Deny) ] };
            windows =
              Some
                {
                  Bcr.aumids = None;
                  exes =
                    Some
                      [
                        {
                          Bcr.publisher_name = "Contoso";
                          product_name = "App";
                          binary_name = Some "app.exe";
                          exe_access = Bcr.Allow;
                        };
                      ];
                };
          }
        = "ComputerUseRequirementsToml { allow_locked_computer_use: \
           None, allow_persistent_approval: None, default_app_access: \
           None, macos: Some(ComputerUseMacosRequirementsToml { \
           bundle_ids: Some({\"com.a\": Deny}) }), windows: \
           Some(ComputerUseWindowsRequirementsToml { aumids: None, \
           exes: Some([ComputerUseWindowsExeRequirementToml { \
           publisher_name: \"Contoso\", product_name: \"App\", \
           binary_name: Some(\"app.exe\"), access: Allow }]) }) }");


  (* ---- round 62: mcp_requirements + model_provider_requirements ---- *)
  check "mcp requirement matching and validation edges"
    (let server src =
       match Mcp.decode_mcp_server "s" (parse_exn src) with
       | Ok s -> s
       | Error e -> failwith e
     in
     let stdio = server "command = 'cli'\nargs = ['mcp', '']\n" in
     let stdio_no_args = server "command = 'cli'\n" in
     let http = server "url = 'https://proxy.example.com/mcp'\n" in
     let id_cmd command =
       Mcp.Requirement_identity (Mcp.Identity_command { command })
     in
     let id_url url = Mcp.Requirement_identity (Mcp.Identity_url { url }) in
     let cmd executable args =
       Mcp.Requirement_command { executable; args }
     in
     let exact value = Mcp.Exact { value } in
     let prefix value = Mcp.Prefix { value } in
     let regex expression = Mcp.Regex { expression } in
     (* cross-transport never matches *)
     not (Mcp.matches_requirement http (id_cmd "cli"))
     && not (Mcp.matches_requirement stdio (id_url "https://x"))
     && not (Mcp.matches_requirement http (cmd "cli" []))
     && not (Mcp.matches_requirement stdio (Mcp.Requirement_url (exact "x")))
     (* identity command: exact, case-sensitive, args ignored *)
     && Mcp.matches_requirement stdio (id_cmd "cli")
     && not (Mcp.matches_requirement stdio (id_cmd "CLI"))
     && not (Mcp.matches_requirement stdio (id_cmd "cli "))
     (* command matcher: arity and positional values *)
     && Mcp.matches_requirement stdio_no_args (cmd "cli" [])
     && not (Mcp.matches_requirement stdio (cmd "cli" []))
     && not (Mcp.matches_requirement stdio_no_args (cmd "cli" [ exact "" ]))
     && Mcp.matches_requirement stdio (cmd "cli" [ prefix ""; exact "" ])
     && Mcp.matches_requirement stdio (cmd "cli" [ prefix "mcp"; prefix "" ])
     && not (Mcp.matches_requirement stdio (cmd "cli" [ prefix "mcpx"; exact "" ]))
     && not (Mcp.matches_requirement stdio (cmd "cli" [ exact "mcp"; exact "x" ]))
     (* regex matcher: full value, later alternative, invalid = no match *)
     && Mcp.matches_requirement stdio (cmd "cli" [ regex "m.p"; regex "" ])
     && not (Mcp.matches_requirement stdio (cmd "cli" [ regex "mc"; exact "" ]))
     && not (Mcp.matches_requirement stdio (cmd "cli" [ regex "cp"; exact "" ]))
     && Mcp.matches_requirement stdio
          (cmd "cli" [ regex "mcp|mcp-proxy"; exact "" ])
     && not (Mcp.matches_requirement stdio (cmd "cli" [ regex "("; exact "" ]))
     (* url matcher against upstream_url, incl. empty-string override *)
     && Mcp.matches_requirement http
          (Mcp.Requirement_url (exact "https://proxy.example.com/mcp"))
     && not
          (Mcp.matches_requirement http
             (Mcp.Requirement_url (regex "https://proxy")))
     &&
     let hosted = { http with Mcp.upstream_url = Some "" } in
     Mcp.matches_requirement hosted (Mcp.Requirement_url (exact ""))
     && not (Mcp.matches_requirement hosted (id_url "https://proxy.example.com/mcp"))
     && Mcp.matches_requirement hosted (id_url "")
     (* validation: identity/exact/prefix always ok *)
     && Mcp.validate_mcp_server_requirement (id_cmd "cli") = Ok ()
     && Mcp.validate_mcp_server_requirement (id_url "not a url") = Ok ()
     && Mcp.validate_mcp_server_requirement
          (cmd "cli" [ exact "("; prefix "[" ])
        = Ok ()
     && Mcp.validate_mcp_server_requirement
          (Mcp.Requirement_url (regex "a|b"))
        = Ok ()
     (* validation wording: url has no index prefix *)
     && Mcp.validate_mcp_server_requirement
          (Mcp.Requirement_url (regex "("))
        = Error
            "invalid regex `(`: regex parse error:\n    (\n    ^\nerror: \
             unclosed group"
     (* command args carry the index; first invalid wins *)
     && Mcp.validate_mcp_server_requirement
          (cmd "cli" [ exact "a"; regex "["; regex "(" ])
        = Error
            "invalid argument matcher at index 1: invalid regex `[`: \
             regex parse error:\n    [\n    ^\nerror: unclosed character \
             class"
     && Mcp.validate_mcp_server_requirement
          (cmd "cli" [ regex "("; regex "[" ])
        = Error
            "invalid argument matcher at index 0: invalid regex `(`: \
             regex parse error:\n    (\n    ^\nerror: unclosed group"
     (* valid alone but unwrappable for full-value matching *)
     && Mcp.validate_mcp_server_requirement
          (Mcp.Requirement_url (regex "(?x)mcp # trailing comment"))
        = Error
            "regex `(?x)mcp # trailing comment` cannot be used for \
             full-value matching: regex parse error:\n    \
             \\A(?:(?x)mcp # trailing comment)\\z\n      ^\nerror: \
             unclosed group");

  check "provider requirement selection rules"
    (let req allowed pin managed =
       {
         Prov.allowed_model_providers = allowed;
         pinned_model_provider = pin;
         managed_providers = managed;
       }
     in
     let named name base_url =
       { Prov.default_provider with Prov.name; base_url }
     in
     let err r id =
       match Proj.check_model_provider r id with
       | Error e -> (Proj.io_error_kind_to_string e.Proj.kind, e.Proj.message)
       | Ok () -> ("Ok", "")
     in
     (* default_allowed_model_provider *)
     Prov.default_allowed_model_provider (req None (Some "pin") None) = None
     && Prov.default_allowed_model_provider (req (Some []) (Some "pin") None)
        = Some "pin"
     && Prov.default_allowed_model_provider (req (Some []) None None) = None
     && Prov.default_allowed_model_provider
          (req (Some [ "a"; "b" ]) (Some "pin") None)
        = Some "pin"
     && Prov.default_allowed_model_provider (req (Some [ "a"; "b" ]) None None)
        = Some "a"
     && Prov.default_allowed_model_provider (req (Some [ "a" ]) (Some "") None)
        = Some ""
     (* manages_chatgpt_route *)
     && not (Prov.manages_chatgpt_route (req None None (Some [ ("openai", named "OpenAI" None) ])))
     && not (Prov.manages_chatgpt_route (req (Some []) None None))
     && Prov.manages_chatgpt_route (req (Some [ "openai" ]) None None)
     && not (Prov.manages_chatgpt_route (req (Some [ "gw" ]) None None))
     && not
          (Prov.manages_chatgpt_route
             (req (Some [ "gw" ]) None (Some [ ("other", named "OpenAI" None) ])))
     && Prov.manages_chatgpt_route
          (req (Some [ "gw" ]) None (Some [ ("gw", named "OpenAI" None) ]))
     && Prov.manages_chatgpt_route
          (req (Some [ "gw" ]) None
             (Some
                [
                  ( "gw",
                    named "OpenAI" (Some "https://h.example/backend-api/codex") );
                ]))
     && Prov.manages_chatgpt_route
          (req (Some [ "gw" ]) None
             (Some
                [
                  ( "gw",
                    named "OpenAI"
                      (Some "https://h.example/backend-api/codex///") );
                ]))
     && not
          (Prov.manages_chatgpt_route
             (req (Some [ "gw" ]) None
                (Some
                   [
                     ( "gw",
                       named "OpenAI"
                         (Some "https://h.example/backend-api/codex/v1") );
                   ])))
     && not
          (Prov.manages_chatgpt_route
             (req (Some [ "gw" ]) None
                (Some
                   [
                     ( "gw",
                       named "Gateway"
                         (Some "https://h.example/backend-api/codex") );
                   ])))
     && Prov.manages_chatgpt_route
          (req (Some [ "a"; "openai" ]) None None)
     (* check_model_provider: kinds and exact wording *)
     && err (req None None None) "anything" = ("Ok", "")
     && err (req None (Some "pin") None) "" = ("Ok", "")
     && err (req (Some []) (Some "pin") None) "pin"
        = ( "PermissionDenied",
            "No inference provider is permitted because \
             allowed_model_providers is empty in requirements.toml." )
     && err (req (Some [ "a"; "b" ]) (Some "a") None) "b"
        = ( "PermissionDenied",
            "Model provider 'b' is not permitted by requirements.toml." )
     && err (req (Some [ "a" ]) None None) "b"
        = ( "PermissionDenied",
            "Model provider 'b' is not permitted by requirements.toml." )
     && err (req (Some [ "gw" ]) None None) "gw"
        = ( "PermissionDenied",
            "Model provider 'gw' is allowed but missing a managed \
             definition. Add [model_providers.gw] to requirements.toml." )
     && err (req (Some [ "my gw" ]) None (Some [])) "my gw"
        = ( "PermissionDenied",
            "Model provider 'my gw' is allowed but missing a managed \
             definition. Add [model_providers.\"my gw\"] to \
             requirements.toml." )
     && err (req (Some [ "a.b" ]) None None) "a.b"
        = ( "PermissionDenied",
            "Model provider 'a.b' is allowed but missing a managed \
             definition. Add [model_providers.\"a.b\"] to \
             requirements.toml." )
     && err (req (Some [ "openai" ]) None None) "openai" = ("Ok", "")
     && err
          (req (Some [ "gw" ]) None (Some [ ("gw", named "Gateway" None) ]))
          "gw"
        = ("Ok", "")
     && Prov.allows_model_provider (req None None None) "x"
     && not (Prov.allows_model_provider (req (Some []) None None) "x")
     && Prov.allows_model_provider (req (Some [ "openai" ]) None None) "openai");

  check "provider requirement to_config and apply projection"
    (let req allowed pin managed =
       {
         Prov.allowed_model_providers = allowed;
         pinned_model_provider = pin;
         managed_providers = managed;
       }
     in
     let gateway =
       {
         Prov.default_provider with
         Prov.name = "Managed gateway";
         base_url = Some "https://gateway.example.test/v1";
         requires_openai_auth = true;
       }
     in
     let tbl entries = T.Table entries in
     let str s = T.String s in
     let to_config r =
       match Proj.provider_requirements_to_config r with
       | Ok v -> ("Ok", v)
       | Error e ->
           ( Proj.io_error_kind_to_string e.Proj.kind ^ ": " ^ e.Proj.message,
             T.Table [] )
     in
     (* to_config: absent vs empty managed definitions *)
     to_config (req (Some [ "gw" ]) None None) = ("Ok", tbl [])
     && to_config (req None None (Some []))
        = ("Ok", tbl [ ("model_providers", tbl []) ])
     (* to_config: serde shape of a valid definition *)
     && to_config (req None None (Some [ ("gateway", gateway) ]))
        = ( "Ok",
            tbl
              [
                ( "model_providers",
                  tbl
                    [
                      ( "gateway",
                        tbl
                          [
                            ("name", str "Managed gateway");
                            ( "base_url",
                              str "https://gateway.example.test/v1" );
                            ("wire_api", str "responses");
                            ("requires_openai_auth", T.Boolean true);
                            ("supports_websockets", T.Boolean false);
                            ( "supports_standalone_web_search",
                              T.Boolean false );
                          ] );
                    ] );
              ] )
     (* to_config: invalid definitions, InvalidData, exact wording *)
     && fst
          (to_config
             (req None None
                (Some
                   [
                     ( "gateway",
                       {
                         Prov.default_provider with
                         Prov.base_url = Some "https://example.test";
                       } );
                   ])))
        = "InvalidData: model_providers.gateway: provider name must not \
           be empty"
     && fst
          (to_config
             (req None None
                (Some
                   [
                     ( "openai",
                       { Prov.default_provider with Prov.name = "Reserved" } );
                   ])))
        = "InvalidData: model_providers contains reserved built-in \
           provider IDs: `openai`. Built-in providers cannot be \
           overridden. Rename your custom provider (for example, \
           `openai-custom`)."
     && fst
          (to_config
             (req None None
                (Some
                   [
                     ("ollama", gateway);
                     ("lmstudio", gateway);
                   ])))
        = "InvalidData: model_providers contains reserved built-in \
           provider IDs: `lmstudio`, `ollama`. Built-in providers \
           cannot be overridden. Rename your custom provider (for \
           example, `openai-custom`)."
     && fst
          (to_config
             (req None None
                (Some
                   [
                     ( "gateway",
                       {
                         gateway with
                         Prov.aws =
                           Some
                             {
                               Prov.profile = None;
                               region = Some "us-east-1";
                               credential_export = None;
                               auth_refresh = None;
                             };
                       } );
                   ])))
        = "InvalidData: model_providers.gateway: provider aws is only \
           supported for `amazon-bedrock` or `amazon-bedrock-runtime`"
     (* openai via model_catalog_url only is allowed *)
     && fst
          (to_config
             (req None None
                (Some
                   [
                     ( "openai",
                       {
                         Prov.default_provider with
                         Prov.model_catalog_url =
                           Some "https://example.test/catalog";
                       } );
                   ])))
        = "Ok"
     (* apply: non-table config untouched *)
     && Proj.apply_provider_requirements (str "x")
          (req (Some [ "gw" ]) None None)
          (tbl [ ("model_providers", tbl [ ("gw", tbl []) ]) ])
        = str "x"
     (* apply: allowed present inserts default, strips local redirects;
        chatgpt_base_url kept when route not managed *)
     && Proj.apply_provider_requirements
          (tbl
             [
               ("openai_base_url", str "https://evil.example");
               ("chatgpt_base_url", str "https://evil.example");
               ("model_providers", tbl [ ("local", tbl []) ]);
               ("model", str "m");
             ])
          (req (Some [ "gateway" ]) None None)
          (tbl [])
        = tbl
             [
               ("chatgpt_base_url", str "https://evil.example");
               ("model", str "m");
               ("model_provider", str "gateway");
             ]
     (* apply: existing model_provider kept even if not allowed;
        managed route strips chatgpt_base_url *)
     && Proj.apply_provider_requirements
          (tbl
             [
               ("model_provider", str "local-choice");
               ("chatgpt_base_url", str "https://evil.example");
             ])
          (req (Some [ "openai" ]) None None)
          (tbl [])
        = tbl [ ("model_provider", str "local-choice") ]
     (* apply: empty allowed list still strips, inserts nothing *)
     && Proj.apply_provider_requirements
          (tbl
             [
               ("openai_base_url", str "https://evil.example");
               ("model_providers", tbl [ ("local", tbl []) ]);
             ])
          (req (Some []) None None)
          (tbl [])
        = tbl []
     (* apply: no allowed list -> no stripping, definitions still merge
        and overwrite same-id locals in place *)
     && Proj.apply_provider_requirements
          (tbl
             [
               ("openai_base_url", str "https://keep.example");
               ( "model_providers",
                 tbl
                   [
                     ("gateway", tbl [ ("name", str "Local") ]);
                     ("other", tbl [ ("name", str "Other") ]);
                   ] );
             ])
          (req None None None)
          (tbl
             [
               ( "model_providers",
                 tbl
                   [
                     ("gateway", tbl [ ("name", str "Managed") ]);
                     ("extra", tbl [ ("name", str "Extra") ]);
                   ] );
             ])
        = tbl
             [
               ("openai_base_url", str "https://keep.example");
               ( "model_providers",
                 tbl
                   [
                     ("gateway", tbl [ ("name", str "Managed") ]);
                     ("other", tbl [ ("name", str "Other") ]);
                     ("extra", tbl [ ("name", str "Extra") ]);
                   ] );
             ]
     (* apply: non-table local model_providers replaced by definitions;
        allowed stripping happens before the merge *)
     && Proj.apply_provider_requirements
          (tbl [ ("model_providers", str "bogus") ])
          (req (Some [ "gateway" ]) None None)
          (tbl
             [
               ( "model_providers",
                 tbl [ ("gateway", tbl [ ("name", str "Managed") ]) ] );
             ])
        = tbl
             [
               ("model_provider", str "gateway");
               ( "model_providers",
                 tbl [ ("gateway", tbl [ ("name", str "Managed") ]) ] );
             ]
     (* apply: definitions without a model_providers table merge nothing *)
     && Proj.apply_provider_requirements
          (tbl [ ("model", str "m") ])
          (req None None None)
          (tbl [ ("model_providers", str "bogus") ])
        = tbl [ ("model", str "m") ]
     && Proj.apply_provider_requirements
          (tbl [ ("model", str "m") ])
          (req None None None)
          (str "bogus")
        = tbl [ ("model", str "m") ]);


  check "round63 config profile typed serde scalars"
    (let decode src =
       match T.parse src with
       | Ok v ->
           Prof.decode_config_profile ~base:"/cfg" ~home:(Some "/home/u") v
       | Error e -> Error e.message
     in
     let err src msg = decode src = Error msg in
     let field src f =
       match decode src with Ok p -> f p | Error _ -> false
     in
     decode "" = Ok Prof.default_config_profile
     && field
          "model = 'm'\nservice_tier = 'priority'\nmodel_provider = 'p'\n\
           sandbox_mode = 'workspace-write'\nweb_search = 'live'\n\
           oss_provider = 'ollama'\ninclude_environment_context = false\n"
          (fun p ->
            p.Prof.model = Some "m"
            && p.Prof.service_tier = Some "priority"
            && p.Prof.sandbox_mode = Some Ty.Workspace_write
            && p.Prof.web_search = Some Ty.Live
            && p.Prof.include_environment_context = Some false)
     (* unknown keys ignored, repeated and ill-typed included *)
     && Prof.decode_config_profile ~base:"/cfg" ~home:None
          (T.Table
             [
               ("bogus", T.Integer 1L);
               ("bogus", T.String "x");
               ("model", T.String "m");
             ])
        = Ok { Prof.default_config_profile with Prof.model = Some "m" }
     (* duplicate known field, before second value is decoded *)
     && Prof.decode_config_profile ~base:"/cfg" ~home:None
          (T.Table [ ("model", T.String "a"); ("model", T.Integer 7L) ])
        = Error "duplicate field `model`"
     && Prof.decode_config_profile ~base:"/cfg" ~home:None
          (T.Table [ ("model", T.Integer 7L); ("model", T.String "a") ])
        = Error "invalid type: integer `7`, expected a string"
     (* document order: first ill-typed field wins *)
     && err "sandbox_mode = 'bogus'\nmodel = 7\n"
          "unknown variant `bogus`, expected one of `read-only`, \
           `workspace-write`, `danger-full-access`"
     && err "model = 7\nsandbox_mode = 'bogus'\n"
          "invalid type: integer `7`, expected a string"
     && err "include_apps_instructions = 'yes'\n"
          "invalid type: string \"yes\", expected a boolean"
     (* approvals_reviewer alias decodes, wording canonical only *)
     && field "approvals_reviewer = 'guardian_subagent'\n" (fun p ->
            p.Prof.approvals_reviewer = Some Ty.Auto_review)
     && err "approvals_reviewer = 'bogus'\n"
          "unknown variant `bogus`, expected `user` or `auto_review`"
     && err "approvals_reviewer = 7\n"
          "invalid type: integer `7`, expected enum ApprovalsReviewer"
     && err "model_reasoning_summary = 'bogus'\n"
          "unknown variant `bogus`, expected one of `auto`, `concise`, \
           `detailed`, `none`"
     && err "model_verbosity = 'bogus'\n"
          "unknown variant `bogus`, expected one of `low`, `medium`, `high`"
     && err "personality = 'bogus'\n"
          "unknown variant `bogus`, expected one of `none`, `friendly`, \
           `pragmatic`"
     && err "web_search = 'bogus'\n"
          "unknown variant `bogus`, expected one of `disabled`, `cached`, \
           `indexed`, `live`"
     && err "sandbox_mode = true\n"
          "invalid type: boolean `true`, expected enum SandboxMode"
     (* reasoning effort is open-ended, empty rejected *)
     && field "model_reasoning_effort = 'xhigh'\n" (fun p ->
            p.Prof.model_reasoning_effort = Some Ty.X_high)
     && field "plan_mode_reasoning_effort = 'turbo-9000'\n" (fun p ->
            p.Prof.plan_mode_reasoning_effort
            = Some (Ty.Custom "turbo-9000"))
     && err "model_reasoning_effort = ''\n"
          "reasoning_effort must not be empty"
     && err "model_reasoning_effort = 7\n"
          "invalid type: integer `7`, expected a string"
     (* approval policy alias + granular *)
     && field "approval_policy = 'on-failure'\n" (fun p ->
            p.Prof.approval_policy = Some Ty.On_request)
     && err "approval_policy = 'bogus'\n"
          "unknown variant `bogus`, expected one of `untrusted`, \
           `on-failure`, `on-request`, `granular`, `never`"
     && err "[approval_policy.granular]\nsandbox_approval = true\n"
          "missing field `rules`"
     && err "approval_policy = 7\n"
          "invalid type: unit variant, expected string only"
     (* AbsolutePathBuf resolution against base/home *)
     && field "model_catalog_json = 'cat.json'\n" (fun p ->
            p.Prof.model_catalog_json = Some "/cfg/cat.json")
     && field "model_instructions_file = '~/inst.md'\n" (fun p ->
            p.Prof.model_instructions_file = Some "/home/u/inst.md")
     && field "js_repl_node_path = '~'\n" (fun p ->
            p.Prof.js_repl_node_path = Some "/home/u")
     && field "experimental_compact_prompt_file = '~other/x'\n" (fun p ->
            p.Prof.experimental_compact_prompt_file
            = Some "/cfg/~other/x")
     && field "model_catalog_json = '/a/./b/../c//d.json'\n" (fun p ->
            p.Prof.model_catalog_json = Some "/a/c/d.json")
     && field "js_repl_node_module_dirs = ['rel', '/abs']\n" (fun p ->
            p.Prof.js_repl_node_module_dirs
            = Some [ "/cfg/rel"; "/abs" ])
     && err "model_catalog_json = 7\n"
          "invalid type: integer `7`, expected path string"
     && err "js_repl_node_module_dirs = [7]\n"
          "invalid type: integer `7`, expected path string"
     && err "js_repl_node_module_dirs = 'x'\n"
          "invalid type: string \"x\", expected a sequence"
     (* struct wording *)
     && Prof.decode_config_profile ~base:"/cfg" ~home:None (T.Integer 7L)
        = Error "invalid type: integer `7`, expected struct ConfigProfile"
     && Prof.decode_config_profile ~base:"/cfg" ~home:None (T.String "x")
        = Error
            "invalid type: string \"x\", expected struct ConfigProfile"
     && Prof.decode_config_profile ~base:"/cfg" ~home:None (T.Array [])
        = Error "invalid type: sequence, expected struct ConfigProfile");

  check "round63 config profile nested tools analytics tui windows features"
    (let decode src =
       match T.parse src with
       | Ok v ->
           Prof.decode_config_profile ~base:"/cfg" ~home:(Some "/home/u") v
       | Error e -> Error e.message
     in
     let err src msg = decode src = Error msg in
     let tools src f =
       match decode src with
       | Ok p -> ( match p.Prof.tools with Some t -> f t | None -> false)
       | Error _ -> false
     in
     (* tools.web_search bool decodes to None, table to config *)
     tools "[tools]\nweb_search = true\nhistory = true\n" (fun t ->
         t.Prof.tools_web_search = None && t.Prof.tools_history = Some true)
     && tools
          "[tools.web_search]\ncontext_size = 'high'\n\
           allowed_domains = ['a.com']\n[tools.web_search.location]\n\
           country = 'US'\n"
          (fun t ->
            match t.Prof.tools_web_search with
            | Some ws ->
                ws.Prof.ws_context_size = Some Prof.Context_high
                && ws.Prof.ws_allowed_domains = Some [ "a.com" ]
                && (match ws.Prof.ws_location with
                   | Some loc -> loc.Prof.location_country = Some "US"
                   | None -> false)
            | None -> false)
     && err "[tools]\nweb_search = 'yes'\n"
          "data did not match any variant of untagged enum \
           WebSearchToolConfigInput"
     && err "[tools.web_search]\ncontext_size = 'bogus'\n"
          "data did not match any variant of untagged enum \
           WebSearchToolConfigInput"
     && err "[tools.web_search.location]\ncountry = 7\n"
          "data did not match any variant of untagged enum \
           WebSearchToolConfigInput"
     && err "[tools.web_search]\nallowed_domains = [7]\n"
          "data did not match any variant of untagged enum \
           WebSearchToolConfigInput"
     (* unknown keys ignored in tools and web_search config *)
     && tools "[tools]\nbogus = 1\n[tools.web_search]\nbogus = 'x'\n"
          (fun t -> t.Prof.tools_web_search = Some Prof.default_web_search_tool)
     (* materialized serde defaults *)
     && tools
          "[tools.experimental_request_user_input]\n[tools.update_plan]\n\
           [tools.image_generation]\n"
          (fun t ->
            t.Prof.tools_experimental_request_user_input = Some true
            && t.Prof.tools_update_plan = Some false
            && t.Prof.tools_image_generation
               = Some Prof.Storage_codex_home)
     && tools "[tools.update_plan]\nenabled = true\n" (fun t ->
            t.Prof.tools_update_plan = Some true)
     && err "[tools.update_plan]\nenabled = 'yes'\n"
          "invalid type: string \"yes\", expected a boolean"
     && err "[tools.image_generation]\nstorage = 'bogus'\n"
          "unknown variant `bogus`, expected `codex_home` or `workspace`"
     && err "[tools]\nhistory = 'yes'\n"
          "invalid type: string \"yes\", expected a boolean"
     && Prof.decode_config_profile ~base:"/cfg" ~home:None
          (T.Table
             [
               ( "tools",
                 T.Table
                   [ ("history", T.Boolean true); ("history", T.Boolean false) ] );
             ])
        = Error "duplicate field `history`"
     && err "tools = 7\n"
          "invalid type: integer `7`, expected struct ToolsToml"
     && tools "[tools.notes]\nenabled = true\nrecent = 'names'\n" (fun t ->
            match t.Prof.tools_notes with
            | Some n ->
                n.Prof.notes_enabled = Some true
                && n.Prof.notes_recent = Some Prof.Recent_names
            | None -> false)
     && err "[tools.notes]\nrecent = 'bogus'\n"
          "unknown variant `bogus`, expected one of `none`, `names`, \
           `content`"
     (* analytics / tui / windows *)
     && err "[analytics]\nenabled = 'yes'\n"
          "invalid type: string \"yes\", expected a boolean"
     && err "analytics = 7\n"
          "invalid type: integer `7`, expected struct AnalyticsConfigToml"
     && (match decode "[analytics]\nbogus = 1\nenabled = false\n" with
        | Ok p ->
            p.Prof.analytics
            = Some { Prof.analytics_enabled = Some false }
        | Error _ -> false)
     && (match decode "[tui]\nsession_picker_view = 'comfortable'\n" with
        | Ok p ->
            p.Prof.tui
            = Some { Prof.tui_session_picker_view = Some Prof.Comfortable }
        | Error _ -> false)
     && err "[tui]\nsession_picker_view = 'bogus'\n"
          "unknown variant `bogus`, expected `comfortable` or `dense`"
     && err "tui = 'x'\n"
          "invalid type: string \"x\", expected struct ProfileTui"
     && (match decode "[windows]\nsandbox = 'mxc'\nallow_mxc = false\n" with
        | Ok p ->
            p.Prof.windows
            = Some
                {
                  Prof.windows_sandbox = Some Prof.Mxc;
                  windows_allow_mxc = Some false;
                }
        | Error _ -> false)
     && err "[windows]\nsandbox = 'bogus'\n"
          "unknown variant `bogus`, expected one of `elevated`, \
           `unelevated`, `mxc`"
     && err "[windows]\nallow_mxc = 7\n"
          "invalid type: integer `7`, expected a boolean"
     (* features reuse the top-level FeaturesToml decoder *)
     && (match decode "[features]\ncode_mode = true\n" with
        | Ok p -> p.Prof.features = Some [ ("code_mode", T.Boolean true) ]
        | Error _ -> false)
     && err "[features]\ncode_mode = 'yes'\n"
          "data did not match any variant of untagged enum FeatureToml"
     && err "features = 7\n"
          "invalid type: integer `7`, expected struct FeaturesToml");

  check "round63 config profile encode debug and loader decode wiring"
    (let decode src =
       match T.parse src with
       | Ok v ->
           Prof.decode_config_profile ~base:"/cfg" ~home:(Some "/home/u") v
       | Error e -> Error e.message
     in
     let encoded src =
       match decode src with
       | Ok p -> Prof.config_profile_to_value p
       | Error _ -> T.String "error"
     in
     (* canonical spellings, None omitted, declaration order *)
     encoded
       "oss_provider = 'ollama'\napprovals_reviewer = 'guardian_subagent'\n\
        approval_policy = 'on-failure'\nmodel = 'm'\n"
     = T.Table
         [
           ("model", T.String "m");
           ("approval_policy", T.String "on-request");
           ("approvals_reviewer", T.String "auto_review");
           ("oss_provider", T.String "ollama");
         ]
     && encoded
          "[approval_policy.granular]\nsandbox_approval = true\n\
           rules = false\nmcp_elicitations = true\n"
        = T.Table
            [
              ( "approval_policy",
                T.Table
                  [
                    ( "granular",
                      T.Table
                        [
                          ("sandbox_approval", T.Boolean true);
                          ("rules", T.Boolean false);
                          ("skill_approval", T.Boolean false);
                          ("request_permissions", T.Boolean false);
                          ("mcp_elicitations", T.Boolean true);
                        ] );
                  ] );
            ]
     && encoded "[tools.experimental_request_user_input]\n[tools.update_plan]\n"
        = T.Table
            [
              ( "tools",
                T.Table
                  [
                    ( "experimental_request_user_input",
                      T.Table [ ("enabled", T.Boolean true) ] );
                    ( "update_plan",
                      T.Table [ ("enabled", T.Boolean false) ] );
                  ] );
            ]
     && encoded "" = T.Table []
     && Prof.profile_tui_debug Prof.default_profile_tui
        = "ProfileTui { session_picker_view: None }"
     && Prof.profile_tui_debug
          { Prof.tui_session_picker_view = Some Prof.Dense }
        = "ProfileTui { session_picker_view: Some(Dense) }"
     && Prof.analytics_config_debug { Prof.analytics_enabled = Some false }
        = "AnalyticsConfigToml { enabled: Some(false) }"
     && Prof.windows_config_debug
          {
            Prof.windows_sandbox = Some Prof.Elevated;
            windows_allow_mxc = None;
          }
        = "WindowsToml { sandbox: Some(Elevated), allow_mxc: None }"
     && Prof.tools_config_debug Prof.default_tools_config
        = "ToolsToml { web_search: None, \
           experimental_request_user_input: None, update_plan: None, \
           image_generation: None, history: None, notes: None }"
     && Prof.notes_tool_debug
          { Prof.notes_enabled = None; notes_recent = Some Prof.Recent_none }
        = "NotesToolConfig { enabled: None, recent: Some(None) }"
     (* loader decode path: profile tools now shape-checked *)
     && (let err_path src =
           match T.parse src with
           | Ok v -> (
               match Ty.decode v with
               | Error e -> Some (e.Ty.path, e.Ty.message)
               | Ok _ -> None)
           | Error _ -> None
         in
         err_path "[profiles.p.tools]\nhistory = 'yes'\n"
         = Some
             ( [ "profiles"; "p"; "tools"; "history" ],
               "invalid type: string \"yes\", expected a boolean" )
         && err_path "[profiles.p.tools.web_search]\ncontext_size = 'bogus'\n"
            = Some
                ( [ "profiles"; "p"; "tools"; "web_search" ],
                  "data did not match any variant of untagged enum \
                   WebSearchToolConfigInput" )
         && err_path "[profiles.p]\ntools = 7\n"
            = Some
                ( [ "profiles"; "p"; "tools" ],
                  "invalid type: integer `7`, expected struct ToolsToml" )
         && err_path "[profiles.p]\napprovals_reviewer = 'bogus'\n"
            = Some
                ( [ "profiles"; "p"; "approvals_reviewer" ],
                  "unknown variant `bogus`, expected `user` or \
                   `auto_review`" )
         && err_path "approvals_reviewer = 'bogus'\n"
            = Some
                ( [ "approvals_reviewer" ],
                  "unknown variant `bogus`, expected `user` or \
                   `auto_review`" )
         && err_path "approvals_reviewer = 'guardian_subagent'\n" = None
         && err_path "[profiles.p]\napprovals_reviewer = 'guardian_subagent'\n"
            = None
         && err_path "[profiles.p.tools]\nweb_search = true\nhistory = true\n"
            = None));



  check "round64 permission profile typed serde profile filesystem credentials"
    (let decode src =
       match T.parse src with
       | Ok v -> Ppt.decode_profile v
       | Error e -> Error e.message
     in
     let err src msg = decode src = Error msg in
     let ok src = match decode src with Ok _ -> true | Error _ -> false in
     (* empty/default, unknown keys ignored even ill-typed/repeated *)
     decode "" = Ok Ppt.default_profile
     && ok "bogus = 1\nbogus2 = [true]\ndescription = 'd'\n"
     && Ppt.decode_profile
          (T.Table
             [
               ("bogus", T.Integer 1L);
               ("bogus", T.String "x");
               ("description", T.String "d");
             ])
        = Ok { Ppt.default_profile with description = Some "d" }
     (* ill-typed known fields, document-order first error *)
     && err "description = 1\n" "invalid type: integer `1`, expected a string"
     && err "extends = true\ndescription = 1\n"
          "invalid type: boolean `true`, expected a string"
     && err "description = 1\nextends = true\n"
          "invalid type: integer `1`, expected a string"
     (* duplicate known field before second value decodes;
        ill-typed first sighting errors first *)
     && Ppt.decode_profile
          (T.Table
             [ ("description", T.String "a"); ("description", T.Integer 1L) ])
        = Error "duplicate field `description`"
     && Ppt.decode_profile
          (T.Table
             [ ("description", T.Integer 1L); ("description", T.String "a") ])
        = Error "invalid type: integer `1`, expected a string"
     && Ppt.decode_profile (T.Integer 7L)
        = Error
            "invalid type: integer `7`, expected struct PermissionProfileToml"
     && Ppt.decode_profile (T.Array [])
        = Error "invalid type: sequence, expected struct PermissionProfileToml"
     (* workspace_roots flatten BTreeMap: sorted, ill-typed errors,
        duplicate last-wins after decoding every sighting *)
     && (match decode "[workspace_roots]\n'/b' = true\n'/a' = false\n" with
         | Ok p ->
             p.Ppt.profile_workspace_roots
             = Some [ ("/a", false); ("/b", true) ]
             && Ppt.enabled_roots [ ("/a", false); ("/b", true) ] = [ "/b" ]
         | Error _ -> false)
     && err "[workspace_roots]\n'/a' = 1\n"
          "invalid type: integer `1`, expected a boolean"
     && err "workspace_roots = 1\n" "invalid type: integer `1`, expected a map"
     && Ppt.decode_workspace_roots
          (T.Table [ ("/a", T.Boolean true); ("/a", T.Boolean false) ])
        = Ok [ ("/a", false) ]
     && Ppt.decode_workspace_roots
          (T.Table [ ("/a", T.Integer 1L); ("/a", T.Boolean false) ])
        = Error "invalid type: integer `1`, expected a boolean"
     (* filesystem: untagged access/scoped, none alias, empty scoped *)
     && (match
           decode
             "[filesystem]\n'/tmp' = 'none'\n'/etc' = 'read'\n\
              [filesystem.':workspace_roots']\n'.' = 'write'\ndocs = 'none'\n"
         with
         | Ok p -> (
             match p.Ppt.profile_filesystem with
             | Some fs ->
                 fs.Ppt.filesystem_entries
                 = [
                     ("/etc", Ppt.Access Ppt.Read);
                     ("/tmp", Ppt.Access Ppt.Deny);
                     (":workspace_roots", Ppt.Scoped [ (".", Ppt.Write); ("docs", Ppt.Deny) ]);
                   ]
                 && not (Ppt.filesystem_is_empty fs)
             | None -> false)
         | Error _ -> false)
     && Ppt.decode_filesystem_permission (T.Table [])
        = Ok (Ppt.Scoped [])
     && err "[filesystem]\n'/tmp' = 'bogus'\n"
          "data did not match any variant of untagged enum \
           FilesystemPermissionToml"
     && err "[filesystem]\n'/tmp' = 7\n"
          "data did not match any variant of untagged enum \
           FilesystemPermissionToml"
     && err "[filesystem.'/tmp']\ndocs = 'bogus'\n"
          "data did not match any variant of untagged enum \
           FilesystemPermissionToml"
     && err "[filesystem.'/tmp']\ndocs = 7\n"
          "data did not match any variant of untagged enum \
           FilesystemPermissionToml"
     && err "filesystem = 'x'\n"
          "invalid type: string \"x\", expected struct \
           FilesystemPermissionsToml"
     (* glob_scan_max_depth: direct field beats buffered entries,
        usize wording, 0 allowed by serde, duplicate rejected,
        is_empty ignores it *)
     && err "[filesystem]\n'/tmp' = 'bogus'\nglob_scan_max_depth = 'x'\n"
          "invalid type: string \"x\", expected usize"
     && err "[filesystem]\nglob_scan_max_depth = -1\n"
          "invalid value: integer `-1`, expected usize"
     && (match decode "[filesystem]\nglob_scan_max_depth = 0\n" with
         | Ok p -> (
             match p.Ppt.profile_filesystem with
             | Some fs ->
                 fs.Ppt.glob_scan_max_depth = Some 0
                 && Ppt.filesystem_is_empty fs
             | None -> false)
         | Error _ -> false)
     && Ppt.decode_filesystem_permissions
          (T.Table
             [
               ("glob_scan_max_depth", T.Integer 1L);
               ("glob_scan_max_depth", T.Integer 2L);
             ])
        = Error "duplicate field `glob_scan_max_depth`"
     (* credentials: unknown ignored outside, deny_unknown in rule,
        required/missing order, present errors beat missing *)
     && ok "[credentials]\nbogus = 1\nmask_files = true\n"
     && err "[credentials]\nmask_files = 'yes'\n"
          "invalid type: string \"yes\", expected a boolean"
     && err "credentials = 1\n"
          "invalid type: integer `1`, expected struct \
           CredentialPermissionsToml"
     && err "[credentials]\nfiles = 'x'\n"
          "invalid type: string \"x\", expected a sequence"
     && err
          "[[credentials.files]]\npath = '/k'\nurl_prefixes = []\nbogus = 1\n"
          "unknown field `bogus`, expected one of `path`, `extract`, \
           `url_prefixes`"
     && err "[[credentials.files]]\nurl_prefixes = []\n"
          "missing field `path`"
     && err "[[credentials.files]]\npath = '/k'\n"
          "missing field `url_prefixes`"
     && err "[[credentials.files]]\npath = 1\n"
          "invalid type: integer `1`, expected a string"
     && err
          "[[credentials.files]]\npath = '/k'\nurl_prefixes = [1]\n"
          "invalid type: integer `1`, expected a string"
     && err "[[credentials.files]]\nextract = 1\npath = '/k'\nurl_prefixes = []\n"
          "invalid type: integer `1`, expected a string"
     && Ppt.decode_credential_file_rule
          (T.Table
             [
               ("path", T.String "/k");
               ("path", T.String "/j");
               ("url_prefixes", T.Array []);
             ])
        = Error "duplicate field `path`"
     (* is_credentials_only / constrain_with *)
     && (match decode "[credentials]\nmask_files = false\n" with
         | Ok p -> Ppt.profile_is_credentials_only p
         | Error _ -> false)
     && (match decode "[credentials]\n" with
         | Ok p -> not (Ppt.profile_is_credentials_only p)
         | Error _ -> false)
     && (match decode "description = 'd'\n[credentials]\nmask_files = true\n" with
         | Ok p -> not (Ppt.profile_is_credentials_only p)
         | Error _ -> false)
     && Ppt.constrain_credentials
          { Ppt.mask_files = Some false; credential_files = None }
          { Ppt.mask_files = Some true; credential_files = Some [] }
        = { Ppt.mask_files = Some false; credential_files = Some [] }
     (* PermissionsToml flatten map: sorted, dup last, first
        ill-typed sighting errors, non-table profile wording *)
     && Ppt.decode_permissions (T.Table [ ("b", T.Table []); ("a", T.Table []) ])
        = Ok [ ("a", Ppt.default_profile); ("b", Ppt.default_profile) ]
     && Ppt.decode_permissions
          (T.Table
             [
               ("a", T.Table [ ("description", T.String "old") ]);
               ("a", T.Table []);
             ])
        = Ok [ ("a", Ppt.default_profile) ]
     && Ppt.decode_permissions
          (T.Table [ ("a", T.Integer 1L); ("a", T.Table []) ])
        = Error
            "invalid type: integer `1`, expected struct PermissionProfileToml"
     && Ppt.permissions_is_empty []
     && not (Ppt.permissions_is_empty [ ("a", Ppt.default_profile) ]));

  check "round64 permission profile typed serde network mitm"
    (let decode src =
       match T.parse src with
       | Ok v -> Ppt.decode_network v
       | Error e -> Error e.message
     in
     let err src msg = decode src = Error msg in
     let ok src = match decode src with Ok _ -> true | Error _ -> false in
     decode "" = Ok Ppt.default_network
     (* unknown network keys ignored (schemars-only deny) *)
     && ok "bogus = 1\nenabled = true\n"
     && err "enabled = 'yes'\n"
          "invalid type: string \"yes\", expected a boolean"
     && err "proxy_url = 1\n" "invalid type: integer `1`, expected a string"
     && Ppt.decode_network
          (T.Table [ ("enabled", T.Boolean true); ("enabled", T.Boolean false) ])
        = Error "duplicate field `enabled`"
     && Ppt.decode_network (T.String "x")
        = Error "invalid type: string \"x\", expected struct NetworkToml"
     (* mode derive enum wording *)
     && err "mode = 'bogus'\n"
          "unknown variant `bogus`, expected `limited` or `full`"
     && err "mode = 1\n" "invalid type: integer `1`, expected enum NetworkMode"
     && (match decode "mode = 'limited'\n" with
         | Ok n -> n.Ppt.network_mode = Some Ppt.Limited
         | Error _ -> false)
     (* domains / unix_sockets flatten enum maps *)
     && (match
           decode
             "[domains]\n'b.com' = 'deny'\n'a.com' = 'allow'\n\
              [unix_sockets]\n'/run/a.sock' = 'allow'\n'/run/b.sock' = 'deny'\n"
         with
         | Ok n ->
             n.Ppt.network_domains
             = Some [ ("a.com", Ppt.Domain_allow); ("b.com", Ppt.Domain_deny) ]
             && Ppt.allowed_domains
                  [ ("a.com", Ppt.Domain_allow); ("b.com", Ppt.Domain_deny) ]
                = Some [ "a.com" ]
             && Ppt.denied_domains [ ("a.com", Ppt.Domain_allow) ] = None
             && Ppt.allow_unix_sockets
                  (Option.value n.Ppt.network_unix_sockets ~default:[])
                = [ "/run/a.sock" ]
         | Error _ -> false)
     && err "[domains]\n'a.com' = 'bogus'\n"
          "unknown variant `bogus`, expected `allow` or `deny`"
     && err "[domains]\n'a.com' = 1\n"
          "invalid type: integer `1`, expected enum \
           NetworkDomainPermissionToml"
     && err "[unix_sockets]\n'/s' = 1\n"
          "invalid type: integer `1`, expected enum \
           NetworkUnixSocketPermissionToml"
     && err "domains = 'x'\n" "invalid type: string \"x\", expected a map"
     && Ppt.domain_permission_to_string Ppt.Domain_allow = "allow"
     && Ppt.socket_permission_to_string Ppt.Socket_deny = "deny"
     (* mitm unchecked shape: deny_unknown, duplicate, version u8 *)
     && err "[mitm]\nbogus = 1\n"
          "unknown field `bogus`, expected one of `version`, `hooks`, \
           `actions`"
     && err "[mitm]\nversion = 'x'\n"
          "invalid type: string \"x\", expected u8"
     && err "[mitm]\nversion = 256\n"
          "invalid value: integer `256`, expected u8"
     && err "[mitm]\nversion = 1\n" "unsupported network.mitm.version 1"
     && err "[mitm]\nversion = 3\n" "unsupported network.mitm.version 3"
     && ok "[mitm]\nversion = 2\n"
     && Ppt.decode_mitm
          (T.Table [ ("version", T.Integer 2L); ("version", T.Integer 2L) ])
        = Error "duplicate field `version`"
     && err "mitm = 1\n" "invalid type: integer `1`, expected struct NetworkMitmToml"
     && err "[mitm]\nhooks = 1\n" "invalid type: integer `1`, expected a map"
     (* hook: required/defaults, deny_unknown, ports u16 before
        missing, query/headers string-list maps *)
     && err "[mitm.hooks.h]\nports = [70000]\n"
          "invalid value: integer `70000`, expected u16"
     && err "[mitm.hooks.h]\nports = ['x']\n"
          "invalid type: string \"x\", expected u16"
     && err "[mitm.hooks.h]\nhost = 'a.com'\n" "missing field `methods`"
     && err
          "[mitm.hooks.h]\nhost = 'a.com'\nmethods = []\npath_prefixes = []\n"
          "missing field `action`"
     && err
          "[mitm.hooks.h]\nhost = 'a.com'\nmethods = []\npath_prefixes = []\n\
           action = ['a']\nbogus = 1\n"
          "unknown field `bogus`, expected one of `schemes`, `ports`, \
           `host`, `methods`, `path_prefixes`, `query`, `headers`, `body`, \
           `action`"
     && err
          "[mitm.hooks.h]\nhost = 'a.com'\nmethods = [1]\npath_prefixes = []\n\
           action = ['a']\n"
          "invalid type: integer `1`, expected a string"
     && err
          "[mitm.hooks.h]\nhost = 'a.com'\nmethods = []\npath_prefixes = []\n\
           action = ['a']\nquery = { q = [1] }\n"
          "invalid type: integer `1`, expected a string"
     && err
          "[mitm.hooks.h]\nhost = 'a.com'\nmethods = []\npath_prefixes = []\n\
           action = ['a']\nquery = { q = 'x' }\n"
          "invalid type: string \"x\", expected a sequence"
     && ok
          "[mitm.hooks.h]\nhost = 'a.com'\nmethods = ['GET']\n\
           path_prefixes = ['/']\naction = ['a']\nquery = { q = ['x'] }\n\
           headers = { h = ['y'] }\nbody = { any = [1, true] }\n\
           [mitm.actions.a]\nstrip_request_headers = ['authorization']\n"
     (* validate order: version, actions, hooks; scoped rules *)
     && err "[mitm.actions.a]\nstrip_request_headers = []\n"
          "network.mitm.actions.a must define at least one operation"
     && err "[mitm.actions.a]\nbogus = 1\n"
          "unknown field `bogus`, expected one of \
           `body_secret_substitution`, `aws_sigv4`, \
           `strip_request_headers`, `inject_request_headers`"
     && err
          "[[mitm.actions.a.inject_request_headers]]\nname = 'x-api-key'\n\
           placeholder = 'dummy'\n"
          "scoped MITM actions require network.mitm.version = 2"
     && err
          "[mitm.hooks.h]\nhost = 'a.com'\nschemes = ['https']\n\
           methods = ['GET']\npath_prefixes = ['/']\naction = ['a']\n\
           [mitm.actions.a]\nstrip_request_headers = ['x']\n"
          "scoped MITM hooks require network.mitm.version = 2"
     && err
          "[mitm.hooks.h]\nhost = 'a.com'\nmethods = ['GET']\n\
           path_prefixes = ['/']\naction = []\n"
          "network.mitm.hooks.h.action must not be empty"
     (* action/header serde(default): missing name defaults to "" *)
     && (match
           decode
             "[[mitm.actions.a.inject_request_headers]]\n\
              secret_env_var = 'KEY'\n"
         with
         | Ok n -> (
             match n.Ppt.network_mitm with
             | Some mitm -> (
                 match mitm.Ppt.mitm_actions with
                 | Some [ ("a", action) ] -> (
                     match action.Ppt.inject_request_headers with
                     | [ header ] -> header.Ppt.header_name = ""
                     | _ -> false)
                 | _ -> false)
             | None -> false)
         | Error _ -> false)
     && err
          "[[mitm.actions.a.inject_request_headers]]\nname = 'x'\nbogus = 1\n"
          "unknown field `bogus`, expected one of `placeholder`, `name`, \
           `secret_env_var`, `secret_file`, `prefix`"
     (* secret source externally tagged + aws/body defaults *)
     && Ppt.decode_proxy_secret_source
          (T.Table [ ("env_var", T.String "KEY") ])
        = Ok (Ppt.Env_var "KEY")
     && Ppt.decode_proxy_secret_source (T.Table [ ("vault", T.String "x") ])
        = Error "unknown variant `vault`, expected `env_var` or `file`"
     && Ppt.decode_proxy_secret_source
          (T.Table [ ("env_var", T.String "K"); ("file", T.String "/x") ])
        = Error "expected map with a single key"
     && Ppt.decode_proxy_secret_source (T.String "x")
        = Error
            "invalid type: string \"x\", expected enum ProxySecretSource"
     && Ppt.decode_proxy_secret_source (T.Table [ ("env_var", T.Integer 1L) ])
        = Error "invalid type: integer `1`, expected a string"
     && (match
           Ppt.decode_aws_sigv4
             (match
                T.parse
                  "placeholder_access_key_id = 'MASKED'\nregion = 'us-east-1'\n\
                   service = 's3'\naccess_key_id = { env_var = 'AK' }\n\
                   secret_access_key = { file = '/trusted/secret' }\n"
              with
              | Ok v -> v
              | Error _ -> T.Table [])
         with
         | Ok aws ->
             aws.Ppt.aws_port = 443
             && aws.Ppt.aws_max_body_bytes = 8 * 1024 * 1024
             && aws.Ppt.aws_session_token = None
         | Error _ -> false)
     && err
          "[mitm]\nversion = 2\n[mitm.actions.a.aws_sigv4]\nregion = 'r'\n"
          "missing field `placeholder_access_key_id`"
     && err
          "[mitm]\nversion = 2\n[mitm.actions.a.aws_sigv4]\n\
           placeholder_access_key_id = 'M'\nregion = 'r'\nservice = 's'\n\
           access_key_id = { env_var = 'A' }\n\
           secret_access_key = { file = '/x' }\nbogus = 1\n"
          "unknown field `bogus`, expected one of \
           `placeholder_access_key_id`, `region`, `service`, \
           `access_key_id`, `secret_access_key`, `session_token`, `port`, \
           `max_body_bytes`"
     && err
          "[mitm]\nversion = 2\n[mitm.actions.a.body_secret_substitution]\n\
           replacements = [{ placeholder = 'p', secret = { env_var = 'S' }, \
           bogus = 1 }]\n"
          "unknown field `bogus`, expected `placeholder` or `secret`"
     && err
          "[mitm]\nversion = 2\n[mitm.actions.a.body_secret_substitution]\n\
           port = 443\n"
          "missing field `replacements`"
     (* IndexMap duplicate hook: last wins, first position;
        ill-typed first sighting still errors *)
     && (match
           Ppt.decode_mitm
             (T.Table
                [
                  ( "hooks",
                    T.Table
                      [
                        ( "h",
                          T.Table
                            [
                              ("host", T.String "old.com");
                              ("methods", T.Array []);
                              ("path_prefixes", T.Array []);
                              ("action", T.Array [ T.String "a" ]);
                            ] );
                        ( "g",
                          T.Table
                            [
                              ("host", T.String "g.com");
                              ("methods", T.Array []);
                              ("path_prefixes", T.Array []);
                              ("action", T.Array [ T.String "a" ]);
                            ] );
                        ( "h",
                          T.Table
                            [
                              ("host", T.String "new.com");
                              ("methods", T.Array []);
                              ("path_prefixes", T.Array []);
                              ("action", T.Array [ T.String "a" ]);
                            ] );
                      ] );
                ])
         with
         | Ok mitm -> (
             match mitm.Ppt.mitm_hooks with
             | Some [ ("h", h); ("g", _) ] -> h.Ppt.hook_host = "new.com"
             | _ -> false)
         | Error _ -> false));

  check "round64 permission profile encode debug apply and loader wiring"
    (let decode_profile src =
       match T.parse src with
       | Ok v -> Ppt.decode_profile v
       | Error e -> Error e.message
     in
     let encoded src =
       match decode_profile src with
       | Ok p -> Ppt.profile_to_value p
       | Error _ -> T.String "error"
     in
     (* encode: None omitted, declaration order, none -> deny,
        sorted flatten maps, unknown keys dropped *)
     encoded "bogus = 1\nextends = 'base'\ndescription = 'd'\n"
     = T.Table [ ("description", T.String "d"); ("extends", T.String "base") ]
     && encoded "[filesystem]\n'/tmp' = 'none'\nglob_scan_max_depth = 3\n"
        = T.Table
            [
              ( "filesystem",
                T.Table
                  [
                    ("glob_scan_max_depth", T.Integer 3L);
                    ("/tmp", T.String "deny");
                  ] );
            ]
     && encoded "[workspace_roots]\n'/b' = true\n'/a' = false\n"
        = T.Table
            [
              ( "workspace_roots",
                T.Table [ ("/a", T.Boolean false); ("/b", T.Boolean true) ] );
            ]
     && encoded "" = T.Table []
     (* hook/action defaults materialize on encode *)
     && (match
           decode_profile
             "[network.mitm.hooks.h]\nhost = 'a.com'\nmethods = ['GET']\n\
              path_prefixes = ['/']\naction = ['a']\n\
              [network.mitm.actions.a]\nstrip_request_headers = ['x']\n"
         with
         | Ok p -> (
             match p.Ppt.profile_network with
             | Some n -> (
                 match n.Ppt.network_mitm with
                 | Some mitm ->
                     Ppt.mitm_to_value mitm
                     = T.Table
                         [
                           ( "hooks",
                             T.Table
                               [
                                 ( "h",
                                   T.Table
                                     [
                                       ("schemes", T.Array []);
                                       ("ports", T.Array []);
                                       ("host", T.String "a.com");
                                       ("methods", T.Array [ T.String "GET" ]);
                                       ( "path_prefixes",
                                         T.Array [ T.String "/" ] );
                                       ("query", T.Table []);
                                       ("headers", T.Table []);
                                       ("action", T.Array [ T.String "a" ]);
                                     ] );
                               ] );
                           ( "actions",
                             T.Table
                               [
                                 ( "a",
                                   T.Table
                                     [
                                       ( "strip_request_headers",
                                         T.Array [ T.String "x" ] );
                                       ("inject_request_headers", T.Array []);
                                     ] );
                               ] );
                         ]
                 | None -> false)
             | None -> false)
         | Error _ -> false)
     (* Debug spellings *)
     && Ppt.profile_debug Ppt.default_profile
        = "PermissionProfileToml { description: None, extends: None, \
           workspace_roots: None, filesystem: None, network: None, \
           credentials: None }"
     && Ppt.permissions_debug []
        = "PermissionsToml { entries: {} }"
     && Ppt.network_debug Ppt.default_network
        = "NetworkToml { enabled: None, proxy_url: None, enable_socks5: \
           None, transparent_tcp: None, socks_url: None, \
           enable_socks5_udp: None, allow_upstream_proxy: None, \
           dangerously_allow_non_loopback_proxy: None, \
           dangerously_allow_all_unix_sockets: None, mode: None, domains: \
           None, unix_sockets: None, allow_local_binding: None, mitm: None }"
     && Ppt.filesystem_permission_debug (Ppt.Access Ppt.Deny) = "Access(Deny)"
     && Ppt.filesystem_permission_debug
          (Ppt.Scoped [ (".", Ppt.Write) ])
        = "Scoped({\".\": Write})"
     && Ppt.credential_file_rule_debug
          {
            Ppt.rule_path = "/k";
            rule_extract = None;
            rule_url_prefixes = [ "https://a.com" ];
          }
        = "CredentialFileRule { path: \"/k\", extract: None, url_prefixes: \
           [\"https://a.com\"] }"
     && Ppt.mitm_debug Ppt.default_mitm
        = "NetworkMitmToml { version: None, hooks: None, actions: None }"
     && Ppt.proxy_secret_source_debug (Ppt.Env_var "KEY") = "EnvVar(\"KEY\")"
     (* apply_to_network_proxy_config: defaults, overlay with
        normalize_host replacement keeping original spelling,
        mitm flag from limited mode / hooks *)
     && (let config = Ppt.network_to_proxy_config Ppt.default_network in
         config.Ppt.proxy_enabled = false
         && config.Ppt.proxy_proxy_url = "http://127.0.0.1:3128"
         && config.Ppt.proxy_enable_socks5
         && config.Ppt.proxy_socks_url = "http://127.0.0.1:8081"
         && config.Ppt.proxy_mode = Ppt.Full
         && config.Ppt.proxy_mitm = false
         && config.Ppt.proxy_domains = None)
     && (match
           decode_profile
             "[network]\nmode = 'limited'\n[network.domains]\n\
              'EXAMPLE.com.' = 'allow'\n"
         with
         | Ok p -> (
             match p.Ppt.profile_network with
             | Some n ->
                 let config =
                   Ppt.apply_to_proxy_config n
                     {
                       Ppt.default_proxy_config with
                       proxy_domains =
                         Some [ ("example.com", Ppt.Domain_deny) ];
                     }
                 in
                 config.Ppt.proxy_mitm
                 && config.Ppt.proxy_domains
                    = Some [ ("EXAMPLE.com.", Ppt.Domain_allow) ]
             | None -> false)
         | Error _ -> false)
     (* runtime hooks: unknown actions skipped, strip/inject
        extend in selection order, last signing wins *)
     && (match
           decode_profile
             "[network.mitm]\nversion = 2\n\
              [network.mitm.hooks.h]\nhost = 'a.com'\nmethods = ['GET']\n\
              path_prefixes = ['/']\naction = ['missing', 'a', 'b']\n\
              [network.mitm.actions.a]\nstrip_request_headers = ['x']\n\
              [network.mitm.actions.b]\nstrip_request_headers = ['y']\n"
         with
         | Ok p -> (
             match p.Ppt.profile_network with
             | Some n -> (
                 match n.Ppt.network_mitm with
                 | Some mitm -> (
                     match
                       Ppt.mitm_to_runtime_hooks mitm mitm.Ppt.mitm_actions
                     with
                     | [ hook ] ->
                         hook.Ppt.runtime_actions
                           .Ppt.runtime_strip_request_headers
                         = [ "x"; "y" ]
                         && hook.Ppt.runtime_host = "a.com"
                     | _ -> false)
                 | None -> false)
             | None -> false)
         | Error _ -> false)
     (* legacy decode_profile strictness + resolve merge over
        encoded typed profiles (unknown dropped, none -> deny) *)
     && (match T.parse "bogus = 1\ndescription = 'd'\n" with
         | Ok v -> (
             match Perm.decode_profile v with
             | Ok p -> p.Perm.description = Some "d"
             | Error _ -> false)
         | Error _ -> false)
     && (match T.parse "description = 1\n" with
         | Ok v ->
             Perm.decode_profile v
             = Error "invalid type: integer `1`, expected a string"
         | Error _ -> false)
     && (match
           ( T.parse
               "bogus = 1\ndescription = 'parent'\n[filesystem]\n\
                '/tmp' = 'none'\n",
             T.parse "extends = 'base'\n[network]\nenabled = true\n" )
         with
         | Ok base, Ok child -> (
             match
               Perm.resolve_profile
                 [ ("base", base); ("child", child) ]
                 "child" (fun _ -> None)
             with
             | Ok p ->
                 p.Perm.description = None
                 && p.Perm.extends = Some "base"
                 && T.get "bogus" p.Perm.raw = None
                 && T.get_path [ "filesystem"; "/tmp" ] p.Perm.raw
                    = Some (T.String "deny")
                 && T.get_path [ "network"; "enabled" ] p.Perm.raw
                    = Some (T.Boolean true)
             | Error _ -> false)
         | _ -> false)
     (* loader wiring: duplicate profile field, credential rule
        unknown field, mitm document order, valid query map *)
     && (let err_path src =
           match T.parse src with
           | Ok v -> (
               match Ty.decode v with
               | Error e -> Some (e.Ty.path, e.Ty.message)
               | Ok _ -> None)
           | Error _ -> None
         in
         err_path
           "[[permissions.p.credentials.files]]\npath = '/k'\n\
            url_prefixes = []\nbogus = 1\n"
         = Some
             ( [ "permissions" ],
               "unknown field `bogus`, expected one of `path`, `extract`, \
                `url_prefixes`" )
         && err_path
              "[permissions.p.network.mitm.hooks.h]\nhost = 'a.com'\n\
               methods = ['GET']\npath_prefixes = ['/']\naction = ['a']\n\
               query = { q = ['x'] }\nheaders = { h = ['y'] }\n\
               [permissions.p.network.mitm.actions.a]\n\
               strip_request_headers = ['x']\n"
            = None
         && err_path
              "[permissions.p.network.mitm.hooks.h]\nports = [70000]\n"
            = Some
                ( [ "permissions" ],
                  "invalid value: integer `70000`, expected u16" )
         && err_path
              "[permissions.p.network.mitm]\nversion = 'x'\nbogus = 1\n"
            = Some
                ( [ "permissions" ],
                  "invalid type: string \"x\", expected u8" )
         && err_path
              "[permissions.p.network.mitm]\nbogus = 1\nversion = 'x'\n"
            = Some
                ( [ "permissions" ],
                  "unknown field `bogus`, expected one of `version`, \
                   `hooks`, `actions`" )
         && err_path "[permissions.p]\nbogus = 1\ndescription = 'd'\n" = None
         && err_path "[permissions.p.network]\nbogus = 1\nenabled = true\n"
            = None));

  check "round65 shell environment policy typed decode strict arms"
    (let decode src =
       match T.parse src with
       | Ok v -> Sep.decode v
       | Error e -> Error e.message
     in
     let err src msg = decode src = Error msg in
     let field src f = match decode src with Ok t -> f t | Error _ -> false in
     (* default/empty, unknown ignored even repeated/ill-typed *)
     decode "" = Ok Sep.default_toml
     && Sep.decode
          (T.Table
             [
               ("bogus", T.Integer 1L);
               ("bogus", T.Array [ T.Boolean true ]);
               ("inherit", T.String "core");
             ])
        = Ok { Sep.default_toml with Sep.inherit_ = Some Sep.Inherit_core }
     (* derive-enum wordings: inherit + filter values *)
     && err "inherit = 1\n"
          "invalid type: integer `1`, expected enum \
           ShellEnvironmentPolicyInherit"
     && err "inherit = true\n"
          "invalid type: boolean `true`, expected enum \
           ShellEnvironmentPolicyInherit"
     && err "inherit = ['core']\n"
          "invalid type: sequence, expected enum \
           ShellEnvironmentPolicyInherit"
     && err "inherit = { core = {} }\n"
          "invalid type: map, expected enum ShellEnvironmentPolicyInherit"
     && err "inherit = 'Core'\n"
          "unknown variant `Core`, expected one of `core`, `all`, `none`"
     && err "inherit = ''\n"
          "unknown variant ``, expected one of `core`, `all`, `none`"
     && field "inherit = 'all'\n" (fun t ->
            t.Sep.inherit_ = Some Sep.Inherit_all)
     && field "inherit = 'none'\n" (fun t ->
            t.Sep.inherit_ = Some Sep.Inherit_none)
     && err "[filters]\nA = 1\n"
          "invalid type: integer `1`, expected enum \
           ShellEnvironmentPolicyFilter"
     && err "[filters]\nA = true\n"
          "invalid type: boolean `true`, expected enum \
           ShellEnvironmentPolicyFilter"
     && err "[filters]\nA = 'Include'\n"
          "unknown variant `Include`, expected `include` or `exclude`"
     (* bool/list/map scalar arms *)
     && err "ignore_default_excludes = 0\n"
          "invalid type: integer `0`, expected a boolean"
     && err "experimental_use_profile = 'yes'\n"
          "invalid type: string \"yes\", expected a boolean"
     && err "exclude = [true]\n"
          "invalid type: boolean `true`, expected a string at \
           shell_environment_policy.exclude"
     && err "include_only = [1.5]\n"
          "invalid type: floating point `1.5`, expected a string at \
           shell_environment_policy.include_only"
     && err "exclude = {}\n" "invalid type: map, expected a sequence"
     && err "include_only = 'PATH'\n"
          "invalid type: string \"PATH\", expected a sequence"
     && err "set = 'x'\n" "invalid type: string \"x\", expected a map"
     && err "[set]\nA = [1]\n" "invalid type: sequence, expected a string"
     && err "filters = []\n" "invalid type: sequence, expected a map"
     && Sep.decode (T.Array [])
        = Error
            "invalid type: sequence, expected struct \
             ShellEnvironmentPolicyToml"
     && Sep.decode (T.Integer 7L)
        = Error
            "invalid type: integer `7`, expected struct \
             ShellEnvironmentPolicyToml"
     (* document-order first error, both directions *)
     && err "set = { A = 1 }\nexclude = [true]\n"
          "invalid type: integer `1`, expected a string"
     && err "exclude = [true]\nset = { A = 1 }\n"
          "invalid type: boolean `true`, expected a string at \
           shell_environment_policy.exclude"
     && err "inherit = 'bogus'\nignore_default_excludes = 0\n"
          "unknown variant `bogus`, expected one of `core`, `all`, `none`"
     && err "ignore_default_excludes = 0\ninherit = 'bogus'\n"
          "invalid type: integer `0`, expected a boolean"
     (* duplicate known field before second value decodes;
        ill-typed first sighting errors first *)
     && Sep.decode
          (T.Table
             [ ("exclude", T.Array []); ("exclude", T.Integer 1L) ])
        = Error "duplicate field `exclude`"
     && Sep.decode
          (T.Table
             [ ("exclude", T.Integer 1L); ("exclude", T.Array []) ])
        = Error "invalid type: integer `1`, expected a sequence"
     && Sep.decode
          (T.Table
             [
               ("filters", T.Table []);
               ("filters", T.Table [ ("A", T.String "keep") ]);
             ])
        = Error "duplicate field `filters`"
     (* filters BTreeMap: sorted, exact duplicate last-wins after
        decoding every sighting (not a case duplicate) *)
     && field "[filters]\nZ = 'exclude'\nA = 'include'\n" (fun t ->
            t.Sep.filters
            = Some [ ("A", Sep.Filter_include); ("Z", Sep.Filter_exclude) ])
     && Sep.decode
          (T.Table
             [
               ( "filters",
                 T.Table
                   [
                     ("PATH", T.String "include");
                     ("PATH", T.String "exclude");
                   ] );
             ])
        = Ok
            {
              Sep.default_toml with
              Sep.filters = Some [ ("PATH", Sep.Filter_exclude) ];
            }
     && Sep.decode
          (T.Table
             [
               ( "filters",
                 T.Table
                   [ ("PATH", T.Integer 1L); ("PATH", T.String "include") ]
               );
             ])
        = Error
            "invalid type: integer `1`, expected enum \
             ShellEnvironmentPolicyFilter"
     && Sep.decode
          (T.Table
             [
               ( "filters",
                 T.Table
                   [ ("PATH", T.String "include"); ("PATH", T.Integer 1L) ]
               );
             ])
        = Error
            "invalid type: integer `1`, expected enum \
             ShellEnvironmentPolicyFilter"
     (* set HashMap: exact duplicate last-wins, canonical sorted,
        every sighting decodes *)
     && field "[set]\nB = '2'\nA = '1'\n" (fun t ->
            t.Sep.set = Some [ ("A", "1"); ("B", "2") ])
     && Sep.decode
          (T.Table
             [
               ( "set",
                 T.Table [ ("A", T.String "1"); ("A", T.String "2") ] );
             ])
        = Ok { Sep.default_toml with Sep.set = Some [ ("A", "2") ] }
     && Sep.decode
          (T.Table
             [
               ("set", T.Table [ ("A", T.Integer 1L); ("A", T.String "2") ]);
             ])
        = Error "invalid type: integer `1`, expected a string"
     (* datetime deserializes into String fields / variant spelling *)
     && field "exclude = [1979-05-27T07:32:00Z]\n" (fun t ->
            t.Sep.exclude = Some [ "1979-05-27T07:32:00Z" ])
     && field "[set]\nA = 1979-05-27\n" (fun t ->
            t.Sep.set = Some [ ("A", "1979-05-27") ])
     && err "inherit = 1979-05-27\n"
          "unknown variant `1979-05-27`, expected one of `core`, `all`, \
           `none`"
     && err "[filters]\nA = 1979-05-27\n"
          "unknown variant `1979-05-27`, expected `include` or `exclude`"
     (* mix validation after decode: empty Some still mixes,
        present-field errors beat the mix error *)
     && err "exclude = []\n[filters]\n"
          "cannot mix `filters` with legacy `exclude` or `include_only`"
     && err "include_only = []\n[filters]\nA = 'include'\n"
          "cannot mix `filters` with legacy `exclude` or `include_only`"
     && err "exclude = [1]\n[filters]\nA = 'include'\n"
          "invalid type: integer `1`, expected a string at \
           shell_environment_policy.exclude"
     && err "exclude = []\n[filters]\nA = 'keep'\n"
          "unknown variant `keep`, expected `include` or `exclude`"
     (* case-duplicate reports later key in BTreeMap order;
        mix beats case-duplicate *)
     && err "[filters]\n'aws_*' = 'include'\n'AWS_*' = 'exclude'\n"
          "duplicate shell environment filter `aws_*` ignoring case"
     && err "exclude = []\n[filters]\n'A_*' = 'include'\n'a_*' = 'exclude'\n"
          "cannot mix `filters` with legacy `exclude` or `include_only`"
     && field "[filters]\n'A_*' = 'include'\n'B_*' = 'exclude'\n" (fun t ->
            t.Sep.filters
            = Some [ ("A_*", Sep.Filter_include); ("B_*", Sep.Filter_exclude) ]));

  check "round65 shell environment filter overlay validator exact"
    (let validate src = Sep.validate_filter_config (parse_exn src) in
     (* only filter fields extracted, fixed order beats document *)
     validate
       "[shell_environment_policy]\nfilters = { A = 'keep' }\n\
        exclude = [1]\n"
     = Error
         "invalid type: integer `1`, expected a string at \
          shell_environment_policy.exclude"
     && validate
          "[shell_environment_policy]\nfilters = { A = 'keep' }\n\
           include_only = [1]\n"
        = Error
            "invalid type: integer `1`, expected a string at \
             shell_environment_policy.include_only"
     && validate
          "[shell_environment_policy]\ninclude_only = [1]\nexclude = [true]\n"
        = Error
            "invalid type: boolean `true`, expected a string at \
             shell_environment_policy.exclude"
     (* non-filter fields ignored even ill-typed; non-table passes *)
     && validate
          "[shell_environment_policy]\ninherit = 'bogus'\nset = []\n\
           ignore_default_excludes = 0\nexperimental_use_profile = 'x'\n\
           bogus = [1]\n"
        = Ok ()
     && validate "shell_environment_policy = 17\n" = Ok ()
     && validate "shell_environment_policy = 'x'\n" = Ok ()
     && validate "shell_environment_policy = []\n" = Ok ()
     && validate "" = Ok ()
     && validate "[other]\nexclude = [1]\n" = Ok ()
     (* extracted arms keep typed wording *)
     && validate "[shell_environment_policy]\nexclude = 'x'\n"
        = Error "invalid type: string \"x\", expected a sequence"
     && validate "[shell_environment_policy.filters]\nA = 1\n"
        = Error
            "invalid type: integer `1`, expected enum \
             ShellEnvironmentPolicyFilter"
     && validate "[shell_environment_policy]\nfilters = []\n"
        = Error "invalid type: sequence, expected a map"
     && validate
          "[shell_environment_policy]\nexclude = [1979-05-27]\n"
        = Ok ()
     (* mix / case-duplicate through the overlay *)
     && validate
          "[shell_environment_policy]\ninclude_only = []\n\
           [shell_environment_policy.filters]\n"
        = Error
            "cannot mix `filters` with legacy `exclude` or `include_only`"
     && validate
          "[shell_environment_policy.filters]\n'A_*' = 'exclude'\n\
           'a_*' = 'include'\n"
        = Error "duplicate shell environment filter `a_*` ignoring case"
     (* programmatic duplicates: extracted key first sighting wins
        (toml Map get), filter pattern last sighting wins *)
     && Sep.validate_filter_config
          (T.Table
             [
               ( "shell_environment_policy",
                 T.Table
                   [
                     ("exclude", T.Array [ T.String "A" ]);
                     ("exclude", T.Array [ T.Integer 1L ]);
                   ] );
             ])
        = Ok ()
     && Sep.validate_filter_config
          (T.Table
             [
               ( "shell_environment_policy",
                 T.Table
                   [
                     ("exclude", T.Array [ T.Integer 1L ]);
                     ("exclude", T.Array [ T.String "A" ]);
                   ] );
             ])
        = Error
            "invalid type: integer `1`, expected a string at \
             shell_environment_policy.exclude"
     && Sep.validate_filter_config
          (T.Table
             [
               ( "shell_environment_policy",
                 T.Table
                   [
                     ( "filters",
                       T.Table
                         [
                           ("PATH", T.String "include");
                           ("PATH", T.String "exclude");
                         ] );
                   ] );
             ])
        = Ok ());

  check "round65 shell environment encode debug from and config wiring"
    (let decode src =
       match T.parse src with
       | Ok v -> Sep.decode v
       | Error e -> Error e.message
     in
     let encoded src =
       match decode src with
       | Ok t -> Sep.encode t
       | Error _ -> T.String "error"
     in
     (* encode: None omitted, declaration order, unknown dropped,
        empty arrays/maps materialize, maps sorted *)
     encoded "" = T.Table []
     && encoded "bogus = 1\ninherit = 'core'\n"
        = T.Table [ ("inherit", T.String "core") ]
     && encoded
          "experimental_use_profile = true\ninherit = 'none'\n\
           exclude = []\n[set]\nB = '2'\nA = '1'\n"
        = T.Table
            [
              ("inherit", T.String "none");
              ("exclude", T.Array []);
              ( "set",
                T.Table [ ("A", T.String "1"); ("B", T.String "2") ] );
              ("experimental_use_profile", T.Boolean true);
            ]
     && encoded "[filters]\nZ = 'exclude'\nA = 'include'\n"
        = T.Table
            [
              ( "filters",
                T.Table
                  [ ("A", T.String "include"); ("Z", T.String "exclude") ] );
            ]
     && encoded "[set]\n" = T.Table [ ("set", T.Table []) ]
     && encoded "[filters]\n" = T.Table [ ("filters", T.Table []) ]
     (* Serialize does not re-run mix validation *)
     && Sep.encode
          {
            Sep.default_toml with
            Sep.exclude = Some [ "A" ];
            Sep.filters = Some [ ("B", Sep.Filter_include) ];
          }
        = T.Table
            [
              ("exclude", T.Array [ T.String "A" ]);
              ("filters", T.Table [ ("B", T.String "include") ]);
            ]
     (* round trip *)
     && (match
           decode
             "inherit = 'core'\nignore_default_excludes = false\n\
              exclude = ['B_*', 'A_*']\n[set]\nX = '1'\n"
         with
         | Ok t -> Sep.decode (Sep.encode t) = Ok t
         | Error _ -> false)
     (* derived Debug *)
     && Sep.debug_toml Sep.default_toml
        = "ShellEnvironmentPolicyToml { inherit: None, \
           ignore_default_excludes: None, exclude: None, set: None, \
           include_only: None, filters: None, \
           experimental_use_profile: None }"
     && Sep.debug_toml
          {
            Sep.inherit_ = Some Sep.Inherit_core;
            Sep.ignore_default_excludes = Some false;
            Sep.exclude = Some [ "A_*" ];
            Sep.set = Some [ ("B", "2"); ("A", "1") ];
            Sep.include_only = Some [];
            Sep.filters = Some [ ("Z", Sep.Filter_exclude) ];
            Sep.experimental_use_profile = Some true;
          }
        = "ShellEnvironmentPolicyToml { inherit: Some(Core), \
           ignore_default_excludes: Some(false), exclude: \
           Some([\"A_*\"]), set: Some({\"A\": \"1\", \"B\": \"2\"}), \
           include_only: Some([]), filters: Some({\"Z\": Exclude}), \
           experimental_use_profile: Some(true) }"
     && Sep.inherit_debug Sep.Inherit_all = "All"
     && Sep.filter_debug Sep.Filter_include = "Include"
     && Sep.inherit_of_string "core" = Some Sep.Inherit_core
     && Sep.inherit_of_string "Core" = None
     && Sep.filter_of_string "exclude" = Some Sep.Filter_exclude
     && Sep.filter_of_string "keep" = None
     (* From defaults + filters fold + legacy order/duplicates *)
     && Sep.to_policy Sep.default_toml = Sep.default_policy
     && (match decode "[filters]\nZ = 'exclude'\nA = 'include'\nM = 'exclude'\n" with
         | Ok t ->
             let p = Sep.to_policy t in
             p.LT.policy_exclude = [ "M"; "Z" ]
             && p.LT.policy_include_only = [ "A" ]
             && p.LT.policy_inherit = LT.Inherit_all
             && p.LT.policy_ignore_default_excludes
             && not p.LT.policy_use_profile
         | Error _ -> false)
     && (match
           decode
             "inherit = 'none'\nignore_default_excludes = false\n\
              experimental_use_profile = true\nexclude = ['B', 'A', 'B']\n\
              include_only = ['PATH']\n[set]\nB = '2'\nA = '1'\n"
         with
         | Ok t ->
             let p = Sep.to_policy t in
             p.LT.policy_inherit = LT.Inherit_none
             && not p.LT.policy_ignore_default_excludes
             && p.LT.policy_use_profile
             && p.LT.policy_exclude = [ "B"; "A"; "B" ]
             && p.LT.policy_include_only = [ "PATH" ]
             && p.LT.policy_set = [ ("A", "1"); ("B", "2") ]
         | Error _ -> false)
     (* ConfigToml wiring: path + wording through Ty.decode *)
     && (let err_path src =
           match T.parse src with
           | Ok v -> (
               match Ty.decode v with
               | Error e -> Some (e.Ty.path, e.Ty.message)
               | Ok _ -> None)
           | Error _ -> None
         in
         err_path "[shell_environment_policy]\ninherit = 1\n"
         = Some
             ( [ "shell_environment_policy"; "inherit" ],
               "invalid type: integer `1`, expected enum \
                ShellEnvironmentPolicyInherit" )
         && err_path "[shell_environment_policy.filters]\nA = 1\n"
            = Some
                ( [ "shell_environment_policy"; "filters"; "A" ],
                  "invalid type: integer `1`, expected enum \
                   ShellEnvironmentPolicyFilter" )
         && err_path "[shell_environment_policy]\nexclude = [1]\n"
            = Some
                ( [ "shell_environment_policy"; "exclude" ],
                  "invalid type: integer `1`, expected a string" )
         && err_path "shell_environment_policy = 17\n"
            = Some
                ( [ "shell_environment_policy" ],
                  "invalid type: integer `17`, expected struct \
                   ShellEnvironmentPolicyToml" )
         && err_path
              "[shell_environment_policy]\nexclude = []\n\
               [shell_environment_policy.filters]\n"
            = Some
                ( [ "shell_environment_policy" ],
                  "cannot mix `filters` with legacy `exclude` or \
                   `include_only`" )
         && (match
               T.parse
                 "[shell_environment_policy]\ninherit = 'core'\n\
                  [shell_environment_policy.filters]\nZ = 'exclude'\n\
                  A = 'include'\n"
             with
             | Ok v -> (
                 match Ty.decode v with
                 | Ok cfg ->
                     cfg.Ty.shell_environment_policy.Ty.inherit_
                     = Some Ty.Inherit_core
                     && cfg.Ty.shell_environment_policy.Ty.filters
                        = Some [ ("A", "include"); ("Z", "exclude") ]
                 | Error _ -> false)
             | Error _ -> false)
         && (match
               Ty.decode
                 (T.Table
                    [
                      ( "shell_environment_policy",
                        T.Table
                          [
                            ("exclude", T.Array []);
                            ("exclude", T.Array [ T.Integer 1L ]);
                          ] );
                    ])
             with
             | Error e ->
                 e.Ty.path = [ "shell_environment_policy" ]
                 && e.Ty.message = "duplicate field `exclude`"
             | Ok _ -> false)
         && (match
               Ty.decode
                 (T.Table
                    [
                      ( "shell_environment_policy",
                        T.Table
                          [
                            ( "filters",
                              T.Table
                                [
                                  ("PATH", T.String "include");
                                  ("PATH", T.String "exclude");
                                ] );
                          ] );
                    ])
             with
             | Ok cfg ->
                 cfg.Ty.shell_environment_policy.Ty.filters
                 = Some [ ("PATH", "exclude") ]
             | Error _ -> false)));

  check "round66 skills config typed decode strict arms"
    (let module Sk = Codex_config.Codex_config_skills_config_toml in
     let decode src =
       match T.parse src with
       | Ok v -> Sk.decode v
       | Error e -> Error e.message
     in
     let err src expected = decode src = Error expected in
     (* defaults + full valid decode *)
     decode "" = Ok Sk.default_skills_config
     && decode
          "catalog_layout='descriptions_and_names'\n\
           include_instructions=false\nmax_context_tokens=1200\n\
           [bundled]\nenabled=false\n\
           [[config]]\nname='demo'\nenabled=false\n\
           [[config]]\npath='/tmp/skills/demo/SKILL.md'\nenabled=true\n"
        = Ok
            {
              Sk.catalog_layout = Some Sk.Descriptions_and_names;
              bundled = Some { Sk.bundled_enabled = false };
              include_instructions = Some false;
              max_context_tokens = Some 1200L;
              config =
                [
                  { Sk.path = None; name = Some "demo"; enabled = false };
                  {
                    Sk.path = Some "/tmp/skills/demo/SKILL.md";
                    name = None;
                    enabled = true;
                  };
                ];
            }
     (* schemars-only deny: unknown ignored even repeated/ill-typed,
        at every level *)
     && Sk.decode
          (T.Table
             [
               ("bogus", T.Integer 1L);
               ("bogus", T.String "x");
               ("bogus_table", T.Table [ ("x", T.Array [ T.Integer 1L ]) ]);
             ])
        = Ok Sk.default_skills_config
     && decode "[bundled]\nbogus=1\n"
        = Ok
            {
              Sk.default_skills_config with
              bundled = Some Sk.default_bundled;
            }
     && Sk.decode
          (T.Table
             [
               ( "config",
                 T.Array
                   [
                     T.Table
                       [
                         ("name", T.String "a");
                         ("enabled", T.Boolean true);
                         ("bogus", T.Integer 1L);
                         ("bogus", T.Integer 2L);
                       ];
                   ] );
             ])
        = Ok
            {
              Sk.default_skills_config with
              config =
                [ { Sk.path = None; name = Some "a"; enabled = true } ];
            }
     (* bundled enabled defaults true; empty config vec decodes *)
     && decode "config=[]\n" = Ok Sk.default_skills_config
     && Sk.bundled_enabled_of None
     && Sk.bundled_enabled_of (Some Sk.default_bundled)
     && not (Sk.bundled_enabled_of (Some { Sk.bundled_enabled = false }))
     (* duplicate known field before second value decodes;
        ill-typed first sighting beats the duplicate *)
     && (match
           Sk.decode
             (T.Table
                [
                  ("include_instructions", T.Boolean true);
                  ("include_instructions", T.Integer 1L);
                ])
         with
        | Error e -> e = "duplicate field `include_instructions`"
        | Ok _ -> false)
     && (match
           Sk.decode
             (T.Table
                [
                  ("include_instructions", T.Integer 1L);
                  ("include_instructions", T.Boolean true);
                ])
         with
        | Error e ->
            e
            = "invalid type: integer `1`, expected a boolean"
        | Ok _ -> false)
     && (match
           Sk.decode
             (T.Table
                [
                  ( "bundled",
                    T.Table
                      [
                        ("enabled", T.Boolean true);
                        ("enabled", T.Integer 1L);
                      ] );
                ])
         with
        | Error e -> e = "duplicate field `enabled`"
        | Ok _ -> false)
     && (match
           Sk.decode
             (T.Table
                [
                  ( "config",
                    T.Array
                      [
                        T.Table
                          [
                            ("name", T.String "a");
                            ("name", T.Integer 1L);
                            ("enabled", T.Boolean true);
                          ];
                      ] );
                ])
         with
        | Error e -> e = "duplicate field `name`"
        | Ok _ -> false)
     (* document-order first error, both directions *)
     && err "include_instructions=1\nmax_context_tokens=0\n"
          "invalid type: integer `1`, expected a boolean"
     && err "max_context_tokens=0\ninclude_instructions=1\n"
          "invalid value: integer `0`, expected a nonzero usize"
     && err "bogus=1\ninclude_instructions='yes'\n"
          "invalid type: string \"yes\", expected a boolean"
     (* struct wording at every level *)
     && Sk.decode (T.Integer 7L)
        = Error "invalid type: integer `7`, expected struct SkillsConfig"
     && Sk.decode (T.String "x")
        = Error
            "invalid type: string \"x\", expected struct SkillsConfig"
     && err "bundled='invalid'\n"
          "invalid type: string \"invalid\", expected struct \
           BundledSkillsConfig"
     && err "bundled=1\n"
          "invalid type: integer `1`, expected struct \
           BundledSkillsConfig"
     && err "config=['x']\n"
          "invalid type: string \"x\", expected struct SkillConfig"
     && err "config={}\n" "invalid type: map, expected a sequence"
     && err "config=1\n" "invalid type: integer `1`, expected a sequence"
     (* catalog_layout derive enum: unknown variant + enum-Unexpected
        wording incl. table/sequence/bool/float arms, case-sensitive *)
     && err "catalog_layout='typo'\n"
          "unknown variant `typo`, expected one of `legacy`, \
           `descriptions`, `descriptions_and_names`"
     && err "catalog_layout='Legacy'\n"
          "unknown variant `Legacy`, expected one of `legacy`, \
           `descriptions`, `descriptions_and_names`"
     && err "catalog_layout=1\n"
          "invalid type: integer `1`, expected enum SkillCatalogLayout"
     && err "catalog_layout=true\n"
          "invalid type: boolean `true`, expected enum \
           SkillCatalogLayout"
     && err "catalog_layout=1.5\n"
          "invalid type: floating point `1.5`, expected enum \
           SkillCatalogLayout"
     && err "catalog_layout=[]\n"
          "invalid type: sequence, expected enum SkillCatalogLayout"
     && err "catalog_layout={}\n"
          "invalid type: map, expected enum SkillCatalogLayout"
     && err "catalog_layout=2026-01-01\n"
          "unknown variant `2026-01-01`, expected one of `legacy`, \
           `descriptions`, `descriptions_and_names`"
     && decode "catalog_layout='legacy'\n"
        = Ok
            {
              Sk.default_skills_config with
              catalog_layout = Some Sk.Legacy;
            }
     && decode "catalog_layout='descriptions'\n"
        = Ok
            {
              Sk.default_skills_config with
              catalog_layout = Some Sk.Descriptions;
            }
     (* NonZeroUsize arms *)
     && err "max_context_tokens=-1\n"
          "invalid value: integer `-1`, expected a nonzero usize"
     && err "max_context_tokens=1.5\n"
          "invalid type: floating point `1.5`, expected a nonzero usize"
     && err "max_context_tokens='1200'\n"
          "invalid type: string \"1200\", expected a nonzero usize"
     && err "max_context_tokens=true\n"
          "invalid type: boolean `true`, expected a nonzero usize"
     && err "max_context_tokens=[]\n"
          "invalid type: sequence, expected a nonzero usize"
     && decode "max_context_tokens=9223372036854775807\n"
        = Ok
            {
              Sk.default_skills_config with
              max_context_tokens = Some 9223372036854775807L;
            }
     (* bool scalar arms *)
     && err "[bundled]\nenabled='no'\n"
          "invalid type: string \"no\", expected a boolean"
     && err "config=[{name='a',enabled=1}]\n"
          "invalid type: integer `1`, expected a boolean"
     (* SkillConfig.enabled required: missing at end of entry,
        present-field errors beat it, next element not reached *)
     && err "config=[{name='a'}]\n" "missing field `enabled`"
     && err "config=[{}]\n" "missing field `enabled`"
     && err "config=[{name=1}]\n"
          "invalid type: integer `1`, expected a string"
     && err "config=[{path=1}]\n"
          "invalid type: integer `1`, expected path string"
     && err "config=[{name='a'},{name=1,enabled=true}]\n"
          "missing field `enabled`"
     && err "config=[{name='a',enabled=true},{name='b'}]\n"
          "missing field `enabled`"
     (* name String: datetime spelling decodes *)
     && decode "config=[{name=2026-01-01,enabled=true}]\n"
        = Ok
            {
              Sk.default_skills_config with
              config =
                [
                  {
                    Sk.path = None;
                    name = Some "2026-01-01";
                    enabled = true;
                  };
                ];
            }
     && err "config=[{name=[],enabled=true}]\n"
          "invalid type: sequence, expected a string");

  check "round66 skills path guard and scoped deny arms"
    (let module Sk = Codex_config.Codex_config_skills_config_toml in
     let decode src =
       match T.parse src with
       | Ok v -> Sk.decode v
       | Error e -> Error e.message
     in
     let path_of result =
       match result with
       | Ok { Sk.config = [ entry ]; _ } -> entry.Sk.path
       | _ -> None
     in
     (* absolute path absolutize-normalized without a base *)
     path_of (decode "config=[{path='/tmp//a/./b/../c/SKILL.md',enabled=true}]\n")
     = Some "/tmp/a/c/SKILL.md"
     && path_of (decode "config=[{path='/',enabled=true}]\n") = Some "/"
     && path_of (decode "config=[{path='/a/../../b',enabled=true}]\n")
        = Some "/b"
     (* relative spellings fail without a base, before home
        expansion: plain, dot, empty, tilde forms *)
     && decode "config=[{path='skills/demo/SKILL.md',enabled=true}]\n"
        = Error "AbsolutePathBuf deserialized without a base path"
     && decode "config=[{path='./demo',enabled=true}]\n"
        = Error "AbsolutePathBuf deserialized without a base path"
     && decode "config=[{path='',enabled=true}]\n"
        = Error "AbsolutePathBuf deserialized without a base path"
     && decode "config=[{path='~',enabled=true}]\n"
        = Error "AbsolutePathBuf deserialized without a base path"
     && decode "config=[{path='~/skills/demo',enabled=true}]\n"
        = Error "AbsolutePathBuf deserialized without a base path"
     && decode "config=[{path='~user/skills',enabled=true}]\n"
        = Error "AbsolutePathBuf deserialized without a base path"
     (* datetime path is a relative string spelling *)
     && decode "config=[{path=2026-01-01,enabled=true}]\n"
        = Error "AbsolutePathBuf deserialized without a base path"
     (* with a base: relative resolves, tilde expands against
        the guard home, ~user stays relative, absolute ignores
        the base, empty is the base *)
     && path_of
          (Sk.decode ~base:"/cfg" ~home:"/home/u"
             (parse_exn "config=[{path='skills/demo',enabled=true}]\n"))
        = Some "/cfg/skills/demo"
     && path_of
          (Sk.decode ~base:"/cfg" ~home:"/home/u"
             (parse_exn "config=[{path='../demo',enabled=true}]\n"))
        = Some "/demo"
     && path_of
          (Sk.decode ~base:"/cfg" ~home:"/home/u"
             (parse_exn "config=[{path='~',enabled=true}]\n"))
        = Some "/home/u"
     && path_of
          (Sk.decode ~base:"/cfg" ~home:"/home/u"
             (parse_exn "config=[{path='~/skills//demo',enabled=true}]\n"))
        = Some "/home/u/skills/demo"
     && path_of
          (Sk.decode ~base:"/cfg" ~home:"/home/u"
             (parse_exn "config=[{path='~user/skills',enabled=true}]\n"))
        = Some "/cfg/~user/skills"
     && path_of
          (Sk.decode ~base:"/cfg" ~home:"/home/u"
             (parse_exn "config=[{path='/abs/demo',enabled=true}]\n"))
        = Some "/abs/demo"
     && path_of
          (Sk.decode ~base:"/cfg" ~home:"/home/u"
             (parse_exn "config=[{path='',enabled=true}]\n"))
        = Some "/cfg"
     && path_of
          (Sk.decode ~base:"/cfg" (parse_exn
             "config=[{path='~/skills',enabled=true}]\n"))
        = Some "/cfg/~/skills"
     (* ScopedSkillsConfig: serde deny_unknown_fields, document
        order both directions, duplicate before second decode,
        datetime elements, struct/sequence/string wording *)
     && Sk.decode_scoped (parse_exn "") = Ok Sk.default_scoped
     && Sk.decode_scoped (parse_exn "required=['a','b']\n")
        = Ok { Sk.required = [ "a"; "b" ] }
     && Sk.decode_scoped (parse_exn "required=[]\n")
        = Ok Sk.default_scoped
     && Sk.decode_scoped (parse_exn "extra=1\n")
        = Error "unknown field `extra`, expected `required`"
     && Sk.decode_scoped (parse_exn "required='a'\nextra=1\n")
        = Error "invalid type: string \"a\", expected a sequence"
     && Sk.decode_scoped (parse_exn "extra=1\nrequired='a'\n")
        = Error "unknown field `extra`, expected `required`"
     && Sk.decode_scoped
          (T.Table
             [
               ("required", T.Array [ T.String "a" ]);
               ("required", T.Integer 1L);
             ])
        = Error "duplicate field `required`"
     && Sk.decode_scoped (parse_exn "required=[2026-01-01]\n")
        = Ok { Sk.required = [ "2026-01-01" ] }
     && Sk.decode_scoped (parse_exn "required=[1]\n")
        = Error "invalid type: integer `1`, expected a string"
     && Sk.decode_scoped (parse_exn "required=[[]]\n")
        = Error "invalid type: sequence, expected a string"
     && Sk.decode_scoped (T.Integer 7L)
        = Error
            "invalid type: integer `7`, expected struct \
             ScopedSkillsConfig"
     (* extensions consumers stricted to the same surface:
        relative path invalid whole, datetime name valid *)
     && not
          (Ext.skills_config_strictly_valid
             (parse_exn "config=[{path='rel/demo',enabled=false}]\n"))
     && not
          (Ext.skills_config_strictly_valid
             (parse_exn "config=[{path='~/demo',enabled=false}]\n"))
     && Ext.skills_config_strictly_valid
          (parse_exn "config=[{path='/abs/demo',enabled=false}]\n")
     && Ext.skills_config_strictly_valid
          (parse_exn "config=[{name=2026-01-01,enabled=false}]\n")
     (* decode_skills_config no longer fail-opens: malformed
        decodes to the default whole *)
     && (Ext.decode_skills_config
           (parse_exn "config=[{name='a',enabled='yes'}]\n"))
          .Ext.config
        = []
     && (Ext.decode_skills_config (parse_exn "config=[{name='a'}]\n"))
          .Ext.config
        = []
     && (Ext.decode_skills_config
           (parse_exn
              "include_instructions=false\n\
               config=[{path='rel',enabled=false}]\n"))
          .Ext.include_instructions
        = None
     && (match
           (Ext.decode_skills_config
              (parse_exn "config=[{name=2026-01-01,enabled=false}]\n"))
             .Ext.config
         with
        | [ entry ] ->
            entry.Ext.name = Some "2026-01-01" && not entry.Ext.enabled
        | _ -> false)
     (* bundled over effective: relative-path malformation
        re-enables, as the strict decode fails whole *)
     && Ext.bundled_skills_enabled_of_effective
          (parse_exn
             "[skills.bundled]\nenabled=false\n\
              [[skills.config]]\npath='rel/demo'\nenabled=false\n")
     (* scoped consumer: same document-order/duplicate/datetime *)
     && Ext.decode_scoped_skills_config
          (parse_exn "required='a'\nextra=1\n")
        = Error "invalid type: string \"a\", expected a sequence"
     && Ext.decode_scoped_skills_config
          (T.Table
             [
               ("required", T.Array [ T.String "a" ]);
               ("required", T.Integer 1L);
             ])
        = Error "duplicate field `required`"
     && Ext.decode_scoped_skills_config
          (parse_exn "required=[2026-01-01]\n")
        = Ok [ "2026-01-01" ]);

  check "round66 skills encode debug and config wiring"
    (let module Sk = Codex_config.Codex_config_skills_config_toml in
     let decode src =
       match T.parse src with
       | Ok v -> Sk.decode v
       | Error e -> Error e.message
     in
     let encoded src =
       match decode src with
       | Ok t -> Sk.encode t
       | Error _ -> T.String "error"
     in
     (* encode: None/empty-vec skipped, declaration order,
        unknown dropped, bundled/enabled materialize *)
     encoded "" = T.Table []
     && encoded "config=[]\nbogus=1\n" = T.Table []
     && encoded
          "max_context_tokens=5\ncatalog_layout='descriptions'\n\
           [bundled]\n"
        = T.Table
            [
              ("catalog_layout", T.String "descriptions");
              ("bundled", T.Table [ ("enabled", T.Boolean true) ]);
              ("max_context_tokens", T.Integer 5L);
            ]
     && encoded
          "config=[{enabled=false},{name='a',enabled=true},\
           {path='/x',name='b',enabled=false}]\n"
        = T.Table
            [
              ( "config",
                T.Array
                  [
                    T.Table [ ("enabled", T.Boolean false) ];
                    T.Table
                      [
                        ("name", T.String "a");
                        ("enabled", T.Boolean true);
                      ];
                    T.Table
                      [
                        ("path", T.String "/x");
                        ("name", T.String "b");
                        ("enabled", T.Boolean false);
                      ];
                  ] );
            ]
     && Sk.encode_scoped Sk.default_scoped = T.Table []
     && Sk.encode_scoped { Sk.required = [ "a" ] }
        = T.Table [ ("required", T.Array [ T.String "a" ]) ]
     (* encode does not re-validate *)
     && Sk.encode
          {
            Sk.default_skills_config with
            config =
              [
                {
                  Sk.path = Some "relative/demo";
                  name = None;
                  enabled = true;
                };
              ];
            max_context_tokens = Some 0L;
          }
        = T.Table
            [
              ("max_context_tokens", T.Integer 0L);
              ( "config",
                T.Array
                  [
                    T.Table
                      [
                        ("path", T.String "relative/demo");
                        ("enabled", T.Boolean true);
                      ];
                  ] );
            ]
     (* round trip *)
     && (match
           decode
             "catalog_layout='legacy'\ninclude_instructions=true\n\
              [bundled]\nenabled=false\n\
              [[config]]\npath='/tmp/demo/SKILL.md'\nenabled=false\n"
         with
        | Ok t -> Sk.decode (Sk.encode t) = Ok t
        | Error _ -> false)
     (* derived Debug *)
     && Sk.debug Sk.default_skills_config
        = "SkillsConfig { catalog_layout: None, bundled: None, \
           include_instructions: None, max_context_tokens: None, \
           config: [] }"
     && Sk.debug
          {
            Sk.catalog_layout = Some Sk.Descriptions_and_names;
            bundled = Some { Sk.bundled_enabled = false };
            include_instructions = Some true;
            max_context_tokens = Some 1200L;
            config =
              [
                {
                  Sk.path = Some "/tmp/demo/SKILL.md";
                  name = Some "demo";
                  enabled = false;
                };
              ];
          }
        = "SkillsConfig { catalog_layout: \
           Some(DescriptionsAndNames), bundled: \
           Some(BundledSkillsConfig { enabled: false }), \
           include_instructions: Some(true), max_context_tokens: \
           Some(1200), config: [SkillConfig { path: \
           Some(AbsolutePathBuf(\"/tmp/demo/SKILL.md\")), name: \
           Some(\"demo\"), enabled: false }] }"
     && Sk.debug_scoped { Sk.required = [ "a"; "b" ] }
        = "ScopedSkillsConfig { required: [\"a\", \"b\"] }"
     && Sk.catalog_layout_debug Sk.Legacy = "Legacy"
     && Sk.default_catalog_layout = Sk.Legacy
     && not (Sk.catalog_layout_is_grouped Sk.Legacy)
     && Sk.catalog_layout_is_grouped Sk.Descriptions
     && Sk.catalog_layout_is_grouped Sk.Descriptions_and_names
     && Sk.catalog_layout_of_string "Legacy" = None
     (* ConfigToml wiring: path + wording through Ty.decode *)
     && (let err_path src =
           match T.parse src with
           | Ok v -> (
               match Ty.decode v with
               | Error e -> Some (e.Ty.path, e.Ty.message)
               | Ok _ -> None)
           | Error _ -> None
         in
         err_path "[skills]\ncatalog_layout=1\n"
         = Some
             ( [ "skills"; "catalog_layout" ],
               "invalid type: integer `1`, expected enum \
                SkillCatalogLayout" )
         && err_path "[skills]\ncatalog_layout='typo'\n"
            = Some
                ( [ "skills"; "catalog_layout" ],
                  "unknown variant `typo`, expected one of `legacy`, \
                   `descriptions`, `descriptions_and_names`" )
         && err_path "[skills]\ncatalog_layout=true\n"
            = Some
                ( [ "skills"; "catalog_layout" ],
                  "invalid type: boolean `true`, expected enum \
                   SkillCatalogLayout" )
         && err_path "[skills]\nmax_context_tokens=0\n"
            = Some
                ( [ "skills"; "max_context_tokens" ],
                  "invalid value: integer `0`, expected a nonzero \
                   usize" )
         (* datetime path spelling decodes under the guard *)
         && err_path
              "[[skills.config]]\npath=2026-01-01\nenabled=true\n"
            = None
         && err_path
              "[[skills.config]]\npath='rel/demo'\nenabled=true\n"
            = None
         && err_path "[[skills.config]]\nname='a'\n"
            = Some ([ "skills"; "config" ], "missing field `enabled`")
         && (match
               Ty.decode
                 (T.Table
                    [
                      ( "skills",
                        T.Table
                          [
                            ("include_instructions", T.Boolean true);
                            ("include_instructions", T.Integer 1L);
                          ] );
                    ])
             with
            | Error e ->
                e.Ty.path = [ "skills" ]
                && e.Ty.message
                   = "duplicate field `include_instructions`"
            | Ok _ -> false)));


  check "round67 apps config typed serde decode flatten"
    (let module Apps = Codex_config.Codex_config_apps_config_toml in
     let decode src =
       match T.parse src with
       | Ok v -> Apps.decode v
       | Error e -> Error e.message
     in
     let err src msg = decode src = Error msg in
     let field src f =
       match decode src with Ok c -> f c | Error _ -> false
     in
     decode "" = Ok Apps.default_apps_config
     && Apps.default_apps_default.Apps.ad_enabled
     && Apps.default_apps_default.Apps.ad_destructive_enabled
     && Apps.default_apps_default.Apps.ad_open_world_enabled
     && Apps.default_app_config.Apps.ac_enabled
     && Apps.default_approvals_reviewer = Apps.User
     && Apps.default_app_tool_approval = Apps.Auto
     (* full _default + per-app, sorted canonical map order *)
     && field
          "[zeta]\nenabled=false\n[_default]\nenabled=false\n\
           approvals_reviewer='guardian_subagent'\n\
           destructive_enabled=false\nopen_world_enabled=false\n\
           default_tools_approval_mode='approve'\n[alpha]\n\
           omit_tools_from=['direct','code_mode']\n\
           approvals_reviewer='user'\ndestructive_enabled=true\n\
           default_tools_enabled=false\n"
          (fun c ->
            (match c.Apps.cfg_default with
            | Some d ->
                (not d.Apps.ad_enabled)
                && d.Apps.ad_approvals_reviewer = Some Apps.Auto_review
                && not d.Apps.ad_destructive_enabled
                && not d.Apps.ad_open_world_enabled
                && d.Apps.ad_default_tools_approval_mode
                   = Some Apps.Approve
            | None -> false)
            && List.map fst c.Apps.cfg_apps = [ "alpha"; "zeta" ]
            && (match List.assoc_opt "alpha" c.Apps.cfg_apps with
               | Some a ->
                   a.Apps.ac_omit_tools_from
                   = Some [ Apps.Direct; Apps.Code_mode ]
                   && a.Apps.ac_approvals_reviewer = Some Apps.User
                   && a.Apps.ac_destructive_enabled = Some true
                   && a.Apps.ac_open_world_enabled = None
                   && a.Apps.ac_default_tools_enabled = Some false
               | None -> false))
     (* unknown keys ignored in _default/app, repeated/ill-typed *)
     && Apps.decode
          (T.Table
             [
               ( "_default",
                 T.Table
                   [
                     ("bogus", T.Integer 1L);
                     ("bogus", T.String "x");
                     ("enabled", T.Boolean false);
                   ] );
               ( "x",
                 T.Table
                   [ ("bogus", T.Integer 1L); ("bogus", T.Boolean true) ]
               );
             ])
        = Ok
            {
              Apps.cfg_default =
                Some
                  {
                    Apps.default_apps_default with
                    Apps.ad_enabled = false;
                  };
              cfg_apps = [ ("x", Apps.default_app_config) ];
            }
     (* duplicate known field before second value decodes *)
     && Apps.decode_apps_default
          (T.Table
             [ ("enabled", T.Boolean true); ("enabled", T.Integer 7L) ])
        = Error "duplicate field `enabled`"
     && Apps.decode_apps_default
          (T.Table
             [ ("enabled", T.Integer 7L); ("enabled", T.Boolean true) ])
        = Error "invalid type: integer `7`, expected a boolean"
     && Apps.decode_app_config
          (T.Table
             [
               ("tools", T.Table []);
               ("tools", T.Integer 7L);
             ])
        = Error "duplicate field `tools`"
     (* duplicate _default: before second value, beats buffered
        app errors, ill-typed first _default beats duplicate *)
     && Apps.decode
          (T.Table
             [
               ("x", T.Table [ ("enabled", T.String "yes") ]);
               ("_default", T.Table []);
               ("_default", T.Integer 7L);
             ])
        = Error "duplicate field `_default`"
     && Apps.decode
          (T.Table
             [
               ("_default", T.Table [ ("enabled", T.String "no") ]);
               ("_default", T.Table []);
             ])
        = Error "invalid type: string \"no\", expected a boolean"
     (* flatten buffering: _default error beats earlier app error *)
     && err
          "[x]\nenabled='yes'\n[_default]\nenabled='no'\n"
          "invalid type: string \"no\", expected a boolean"
     && err
          "[_default]\nenabled=true\n[b]\nenabled='x'\n\
           [a]\nenabled=1\n"
          "invalid type: string \"x\", expected a boolean"
     (* duplicate app key: every sighting decodes, last wins *)
     && Apps.decode
          (T.Table
             [
               ("x", T.Table [ ("enabled", T.Boolean false) ]);
               ("x", T.Table []);
             ])
        = Ok
            {
              Apps.default_apps_config with
              Apps.cfg_apps = [ ("x", Apps.default_app_config) ];
            }
     && Apps.decode
          (T.Table
             [
               ("x", T.Table [ ("enabled", T.String "yes") ]);
               ("x", T.Table []);
             ])
        = Error "invalid type: string \"yes\", expected a boolean"
     (* derive enum wording: unknown lists canonical only,
        non-string expected enum, datetime spelling decodes as
        string (unknown variant here) *)
     && err "[_default]\napprovals_reviewer='bogus'\n"
          "unknown variant `bogus`, expected `user` or `auto_review`"
     && err "[_default]\napprovals_reviewer=7\n"
          "invalid type: integer `7`, expected enum ApprovalsReviewer"
     && err "[_default]\napprovals_reviewer=true\n"
          "invalid type: boolean `true`, expected enum ApprovalsReviewer"
     && err "[_default]\ndefault_tools_approval_mode='bogus'\n"
          "unknown variant `bogus`, expected one of `auto`, `prompt`, \
           `writes`, `approve`"
     && err "[_default]\ndefault_tools_approval_mode=7\n"
          "invalid type: integer `7`, expected enum AppToolApproval"
     && err "[x]\nomit_tools_from=['bogus']\n"
          "unknown variant `bogus`, expected one of `code_mode`, \
           `deferred`, `direct`"
     && err "[x]\nomit_tools_from=[7]\n"
          "invalid type: integer `7`, expected enum ToolExposureSurface"
     && err "[x]\nomit_tools_from='direct'\n"
          "invalid type: string \"direct\", expected a sequence"
     && err "[x]\nomit_tools_from=[2026-01-01]\n"
          "unknown variant `2026-01-01`, expected one of `code_mode`, \
           `deferred`, `direct`"
     && err "[x]\napprovals_reviewer=[]\n"
          "invalid type: sequence, expected enum ApprovalsReviewer"
     (* struct wording at every level *)
     && Apps.decode (T.Integer 7L)
        = Error
            "invalid type: integer `7`, expected struct AppsConfigToml"
     && Apps.decode_apps_default (T.String "x")
        = Error
            "invalid type: string \"x\", expected struct \
             AppsDefaultConfig"
     && Apps.decode_app_config (T.Array [])
        = Error "invalid type: sequence, expected struct AppConfig"
     && err "x=5\n"
          "invalid type: integer `5`, expected struct AppConfig"
     && err "_default=5\n"
          "invalid type: integer `5`, expected struct AppsDefaultConfig");

  check "round67 apps tools links for_tool restrict preapprovals"
    (let module Apps = Codex_config.Codex_config_apps_config_toml in
     let decode src =
       match T.parse src with
       | Ok v -> Apps.decode v
       | Error e -> Error e.message
     in
     let err src msg = decode src = Error msg in
     let app_of src =
       match decode src with
       | Ok c -> List.assoc_opt "x" c.Apps.cfg_apps
       | Error _ -> None
     in
     (* tools/links flatten maps, sorted, duplicate last-wins *)
     (match
        app_of
          "[x.tools.zeta]\nenabled=false\napproval_mode='writes'\n\
           approvals_reviewer='guardian_subagent'\n\
           [x.tools.alpha]\n[x.links.l2]\n\
           default_tools_approval_mode='prompt'\n[x.links.l1]\n\
           approvals_reviewer='user'\n"
      with
     | Some a -> (
         (match a.Apps.ac_tools with
         | Some tools ->
             List.map fst tools.Apps.tools_map = [ "alpha"; "zeta" ]
             && (match List.assoc_opt "zeta" tools.Apps.tools_map with
                | Some t ->
                    t.Apps.at_enabled = Some false
                    && t.Apps.at_approval_mode = Some Apps.Writes
                    && t.Apps.at_approvals_reviewer
                       = Some Apps.Auto_review
                | None -> false)
             && Apps.for_tool tools ~name:"zeta" ~title:(Some "alpha")
                = List.assoc_opt "zeta" tools.Apps.tools_map
             && Apps.for_tool tools ~name:"missing"
                  ~title:(Some "alpha")
                = List.assoc_opt "alpha" tools.Apps.tools_map
             && Apps.for_tool tools ~name:"missing" ~title:None = None
             && Apps.for_tool tools ~name:"missing"
                  ~title:(Some "also-missing")
                = None
         | None -> false)
         &&
         match a.Apps.ac_links with
         | Some links ->
             List.map fst links.Apps.links_map = [ "l1"; "l2" ]
             && (match List.assoc_opt "l2" links.Apps.links_map with
                | Some l ->
                    l.Apps.al_default_tools_approval_mode
                    = Some Apps.Prompt
                    && l.Apps.al_approvals_reviewer = None
                | None -> false)
         | None -> false)
     | None -> false)
     && Apps.decode_app_tools
          (T.Table
             [
               ("t", T.Table [ ("enabled", T.Boolean false) ]);
               ("t", T.Table []);
             ])
        = Ok { Apps.tools_map = [ ("t", Apps.default_app_tool) ] }
     && Apps.decode_app_tools
          (T.Table
             [
               ("t", T.Table [ ("enabled", T.String "yes") ]);
               ("t", T.Table []);
             ])
        = Error "invalid type: string \"yes\", expected a boolean"
     && Apps.decode_app_links
          (T.Table
             [
               ("l", T.Table [ ("approvals_reviewer", T.String "user") ]);
               ("l", T.Table []);
             ])
        = Ok { Apps.links_map = [ ("l", Apps.default_app_link) ] }
     (* unknown keys ignored inside tool/link entries *)
     && Apps.decode_app_tool
          (T.Table [ ("bogus", T.Integer 1L); ("bogus", T.Boolean true) ])
        = Ok Apps.default_app_tool
     && Apps.decode_app_link
          (T.Table [ ("bogus", T.Integer 1L); ("bogus", T.Boolean true) ])
        = Ok Apps.default_app_link
     (* duplicate known inside tool/link *)
     && Apps.decode_app_tool
          (T.Table
             [
               ("approval_mode", T.String "auto");
               ("approval_mode", T.Integer 7L);
             ])
        = Error "duplicate field `approval_mode`"
     && Apps.decode_app_link
          (T.Table
             [
               ("approvals_reviewer", T.Integer 7L);
               ("approvals_reviewer", T.String "user");
             ])
        = Error "invalid type: integer `7`, expected enum ApprovalsReviewer"
     (* document order inside app: first ill-typed wins *)
     && err "[x]\nenabled='yes'\ndefault_tools_enabled=1\n"
          "invalid type: string \"yes\", expected a boolean"
     && err "[x]\ndefault_tools_enabled=1\nenabled='yes'\n"
          "invalid type: integer `1`, expected a boolean"
     (* struct wording for tools/links and their entries *)
     && Apps.decode_app_tools (T.Integer 7L)
        = Error "invalid type: integer `7`, expected struct AppToolsConfig"
     && Apps.decode_app_links (T.String "x")
        = Error
            "invalid type: string \"x\", expected struct AppLinksConfig"
     && Apps.decode_app_tool (T.Boolean true)
        = Error "invalid type: boolean `true`, expected struct AppToolConfig"
     && Apps.decode_app_link (T.Array [])
        = Error "invalid type: sequence, expected struct AppLinkConfig"
     && err "[x]\ntools=5\n"
          "invalid type: integer `5`, expected struct AppToolsConfig"
     && err "[x]\nlinks=5\n"
          "invalid type: integer `5`, expected struct AppLinksConfig"
     && err "[x.tools]\nt=5\n"
          "invalid type: integer `5`, expected struct AppToolConfig"
     && err "[x.links]\nl=5\n"
          "invalid type: integer `5`, expected struct AppLinkConfig"
     && err "[x.tools.t]\napproval_mode=7\n"
          "invalid type: integer `7`, expected enum AppToolApproval"
     && err "[x.links.l]\ndefault_tools_approval_mode='bogus'\n"
          "unknown variant `bogus`, expected one of `auto`, `prompt`, \
           `writes`, `approve`"
     (* restrict_to matrix *)
     && Apps.restrict_to Apps.Prompt Apps.Approve = Apps.Prompt
     && Apps.restrict_to Apps.Approve Apps.Prompt = Apps.Prompt
     && Apps.restrict_to Apps.Approve Apps.Auto = Apps.Auto
     && Apps.restrict_to Apps.Writes Apps.Approve = Apps.Writes
     && Apps.restrict_to Apps.Auto Apps.Auto = Apps.Auto
     && Apps.restrict_to Apps.Writes Apps.Writes = Apps.Writes
     && Apps.restrict_to Apps.Auto Apps.Writes = Apps.Prompt
     && Apps.restrict_to Apps.Writes Apps.Auto = Apps.Prompt
     && Apps.restrict_to Apps.Approve Apps.Approve = Apps.Approve
     (* remove_tool_preapprovals at every scope, None preserved *)
     && (match
           decode
             "[_default]\ndefault_tools_approval_mode='approve'\n\
              [x]\ndefault_tools_approval_mode='approve'\n\
              [x.tools.t]\napproval_mode='approve'\n\
              [x.tools.u]\napproval_mode='prompt'\n\
              [x.links.l]\ndefault_tools_approval_mode='approve'\n\
              [y]\n"
         with
        | Ok c ->
            let c = Apps.remove_tool_preapprovals c in
            (match c.Apps.cfg_default with
            | Some d ->
                d.Apps.ad_default_tools_approval_mode = Some Apps.Auto
            | None -> false)
            && (match List.assoc_opt "x" c.Apps.cfg_apps with
               | Some a ->
                   a.Apps.ac_default_tools_approval_mode = Some Apps.Auto
                   && (match a.Apps.ac_tools with
                      | Some tools ->
                          (match
                             List.assoc_opt "t" tools.Apps.tools_map
                           with
                          | Some t ->
                              t.Apps.at_approval_mode = Some Apps.Auto
                          | None -> false)
                          && (match
                                List.assoc_opt "u" tools.Apps.tools_map
                              with
                             | Some t ->
                                 t.Apps.at_approval_mode = Some Apps.Prompt
                             | None -> false)
                      | None -> false)
                   && (match a.Apps.ac_links with
                      | Some links -> (
                          match
                            List.assoc_opt "l" links.Apps.links_map
                          with
                          | Some l ->
                              l.Apps.al_default_tools_approval_mode
                              = Some Apps.Auto
                          | None -> false)
                      | None -> false)
               | None -> false)
            && (match List.assoc_opt "y" c.Apps.cfg_apps with
               | Some a -> a.Apps.ac_default_tools_approval_mode = None
               | None -> false)
        | Error _ -> false));

  check "round67 apps encode debug wiring"
    (let module Apps = Codex_config.Codex_config_apps_config_toml in
     (* Serialize: enabled materializes, true destructive/open
        world skip, None skips, declaration order, _default
        first, maps sorted, guardian alias canonicalizes *)
     Apps.encode Apps.default_apps_config = T.Table []
     && Apps.encode_apps_default Apps.default_apps_default
        = T.Table [ ("enabled", T.Boolean true) ]
     && Apps.encode_app_config Apps.default_app_config
        = T.Table [ ("enabled", T.Boolean true) ]
     && Apps.encode
          {
            Apps.cfg_default =
              Some
                {
                  Apps.ad_enabled = false;
                  ad_approvals_reviewer = Some Apps.Auto_review;
                  ad_destructive_enabled = false;
                  ad_open_world_enabled = true;
                  ad_default_tools_approval_mode = Some Apps.Approve;
                };
            cfg_apps =
              [
                ( "zeta",
                  {
                    Apps.default_app_config with
                    Apps.ac_tools = Some Apps.default_app_tools;
                    ac_links = Some Apps.default_app_links;
                    ac_omit_tools_from = Some [];
                  } );
                ( "alpha",
                  {
                    Apps.ac_enabled = false;
                    ac_omit_tools_from =
                      Some [ Apps.Deferred; Apps.Direct ];
                    ac_approvals_reviewer = Some Apps.User;
                    ac_destructive_enabled = Some true;
                    ac_open_world_enabled = Some false;
                    ac_default_tools_approval_mode = Some Apps.Writes;
                    ac_default_tools_enabled = Some true;
                    ac_tools =
                      Some
                        {
                          Apps.tools_map =
                            [
                              ( "t",
                                {
                                  Apps.at_enabled = Some true;
                                  at_approval_mode = Some Apps.Prompt;
                                  at_approvals_reviewer =
                                    Some Apps.Auto_review;
                                } );
                            ];
                        };
                    ac_links =
                      Some
                        {
                          Apps.links_map =
                            [
                              ( "l",
                                {
                                  Apps.al_approvals_reviewer =
                                    Some Apps.User;
                                  al_default_tools_approval_mode =
                                    Some Apps.Auto;
                                } );
                            ];
                        };
                  } );
              ];
          }
        = T.Table
            [
              ( "_default",
                T.Table
                  [
                    ("enabled", T.Boolean false);
                    ("approvals_reviewer", T.String "auto_review");
                    ("destructive_enabled", T.Boolean false);
                    ("default_tools_approval_mode", T.String "approve");
                  ] );
              ( "alpha",
                T.Table
                  [
                    ("enabled", T.Boolean false);
                    ( "omit_tools_from",
                      T.Array [ T.String "deferred"; T.String "direct" ] );
                    ("approvals_reviewer", T.String "user");
                    ("destructive_enabled", T.Boolean true);
                    ("open_world_enabled", T.Boolean false);
                    ("default_tools_approval_mode", T.String "writes");
                    ("default_tools_enabled", T.Boolean true);
                    ( "tools",
                      T.Table
                        [
                          ( "t",
                            T.Table
                              [
                                ("enabled", T.Boolean true);
                                ("approval_mode", T.String "prompt");
                                ( "approvals_reviewer",
                                  T.String "auto_review" );
                              ] );
                        ] );
                    ( "links",
                      T.Table
                        [
                          ( "l",
                            T.Table
                              [
                                ("approvals_reviewer", T.String "user");
                                ( "default_tools_approval_mode",
                                  T.String "auto" );
                              ] );
                        ] );
                  ] );
              ( "zeta",
                T.Table
                  [
                    ("enabled", T.Boolean true);
                    ("omit_tools_from", T.Array []);
                    ("tools", T.Table []);
                    ("links", T.Table []);
                  ] );
            ]
     (* round trip *)
     && (match
           T.parse
             "[_default]\nenabled=false\n[x]\n\
              omit_tools_from=['direct']\n[x.tools.t]\n\
              approval_mode='approve'\n[x.links.l]\n\
              approvals_reviewer='user'\n"
         with
        | Ok v -> (
            match Apps.decode v with
            | Ok c -> Apps.decode (Apps.encode c) = Ok c
            | Error _ -> false)
        | Error _ -> false)
     (* derived Debug *)
     && Apps.debug Apps.default_apps_config
        = "AppsConfigToml { default: None, apps: {} }"
     && Apps.debug_apps_default Apps.default_apps_default
        = "AppsDefaultConfig { enabled: true, approvals_reviewer: \
           None, destructive_enabled: true, open_world_enabled: \
           true, default_tools_approval_mode: None }"
     && Apps.debug_app_config
          {
            Apps.default_app_config with
            Apps.ac_omit_tools_from = Some [ Apps.Code_mode ];
            ac_tools =
              Some
                {
                  Apps.tools_map =
                    [ ("t", Apps.default_app_tool) ];
                };
          }
        = "AppConfig { enabled: true, omit_tools_from: \
           Some([CodeMode]), approvals_reviewer: None, \
           destructive_enabled: None, open_world_enabled: None, \
           default_tools_approval_mode: None, \
           default_tools_enabled: None, tools: \
           Some(AppToolsConfig { tools: {\"t\": AppToolConfig { \
           enabled: None, approval_mode: None, \
           approvals_reviewer: None }} }), links: None }"
     && Apps.debug_app_link Apps.default_app_link
        = "AppLinkConfig { approvals_reviewer: None, \
           default_tools_approval_mode: None }"
     && Apps.approvals_reviewer_debug Apps.Auto_review = "AutoReview"
     && Apps.app_tool_approval_debug Apps.Writes = "Writes"
     && Apps.tool_exposure_surface_debug Apps.Deferred = "Deferred"
     && Apps.approvals_reviewer_of_string "guardian_subagent"
        = Some Apps.Auto_review
     && Apps.approvals_reviewer_of_string "AutoReview" = None
     && Apps.app_tool_approval_of_string "Approve" = None
     && Apps.tool_exposure_surface_of_string "code-mode" = None
     (* ConfigToml wiring: path + wording through Ty.decode *)
     && (let err_path src =
           match T.parse src with
           | Ok v -> (
               match Ty.decode v with
               | Error e -> Some (e.Ty.path, e.Ty.message)
               | Ok _ -> None)
           | Error _ -> None
         in
         err_path "apps=7\n"
         = Some
             ( [ "apps" ],
               "invalid type: integer `7`, expected struct \
                AppsConfigToml" )
         && err_path "plugins=7\n"
            = Some
                ( [ "plugins" ],
                  "invalid type: integer `7`, expected struct \
                   PluginsConfigToml" )
         && err_path "[apps._default]\napprovals_reviewer=7\n"
            = Some
                ( [ "apps"; "_default"; "approvals_reviewer" ],
                  "invalid type: integer `7`, expected enum \
                   ApprovalsReviewer" )
         && err_path "approvals_reviewer=7\n"
            = Some
                ( [ "approvals_reviewer" ],
                  "invalid type: integer `7`, expected enum \
                   ApprovalsReviewer" )
         && err_path "[profiles.p]\napprovals_reviewer=7\n"
            = Some
                ( [ "profiles"; "p"; "approvals_reviewer" ],
                  "invalid type: integer `7`, expected enum \
                   ApprovalsReviewer" )
         && err_path "[apps.x]\ndefault_tools_approval_mode=7\n"
            = Some
                ( [ "apps" ],
                  "invalid type: integer `7`, expected enum \
                   AppToolApproval" )
         && err_path "[apps.x]\nomit_tools_from=[7]\n"
            = Some
                ( [ "apps" ],
                  "invalid type: integer `7`, expected enum \
                   ToolExposureSurface" )
         && err_path "[apps.x]\ntools=5\n"
            = Some
                ( [ "apps" ],
                  "invalid type: integer `5`, expected struct \
                   AppToolsConfig" )
         && err_path "[apps.x.tools]\nt=5\n"
            = Some
                ( [ "apps" ],
                  "invalid type: integer `5`, expected struct \
                   AppToolConfig" )
         && err_path "[apps.x]\nlinks=5\n"
            = Some
                ( [ "apps" ],
                  "invalid type: integer `5`, expected struct \
                   AppLinksConfig" )
         (* duplicate _default through Ty.decode (programmatic) *)
         && (match
               Ty.decode
                 (T.Table
                    [
                      ( "apps",
                        T.Table
                          [
                            ("x", T.Table [ ("enabled", T.String "yes") ]);
                            ("_default", T.Table []);
                            ("_default", T.Integer 7L);
                          ] );
                    ])
             with
            | Error e ->
                e.Ty.path = [ "apps" ]
                && e.Ty.message = "duplicate field `_default`"
            | Ok _ -> false)
         && (match
               Ty.decode
                 (T.Table
                    [
                      ( "plugins",
                        T.Table
                          [
                            ("_default", T.Table []);
                            ("_default", T.Integer 7L);
                          ] );
                    ])
             with
            | Error e ->
                e.Ty.path = [ "plugins" ]
                && e.Ty.message = "duplicate field `_default`"
            | Ok _ -> false)
         (* PluginConfig.apps now shape-checked, errors flatten
            at [plugins] *)
         && err_path "[plugins.p.apps.x]\nenabled='yes'\n"
            = Some
                ( [ "plugins" ],
                  "invalid type: string \"yes\", expected a boolean" )
         && err_path "[plugins.p.apps.x.tools.t]\napproval_mode=7\n"
            = Some
                ( [ "plugins" ],
                  "invalid type: integer `7`, expected enum \
                   AppToolApproval" )
         && err_path "[plugins.p.apps]\nx=5\n"
            = Some
                ( [ "plugins" ],
                  "invalid type: integer `5`, expected struct AppConfig" )
         && err_path "[plugins.p.mcp_servers.s]\ndefault_tools_approval_mode=7\n"
            = Some
                ( [ "plugins" ],
                  "invalid type: integer `7`, expected enum \
                   AppToolApproval" )
         && err_path
              "[apps._default]\napprovals_reviewer='guardian_subagent'\n\
               [apps.x.tools.t]\napproval_mode='approve'\n"
            = None));


  check "round68 plugins config typed serde decode flatten"
    (let module Pl = Codex_config.Codex_config_plugins_config_toml in
     let module Apps = Codex_config.Codex_config_apps_config_toml in
     let decode src =
       match T.parse src with
       | Ok v -> Pl.decode v
       | Error e -> Error e.message
     in
     let err src msg = decode src = Error msg in
     let field src f =
       match decode src with Ok c -> f c | Error _ -> false
     in
     decode "" = Ok Pl.default_plugins_config
     && Pl.default_plugins_default.Pl.pd_enabled
     && Pl.default_plugin_config.Pl.pc_enabled = None
     && not Pl.default_plugin_mcp_server.Pl.pms_has_unsupported_ema_auth
     (* upstream types_tests scenario, all three _default arms *)
     && List.for_all
          (fun default_enabled ->
            let default_config =
              match default_enabled with
              | None -> ""
              | Some b -> Printf.sprintf "[_default]\nenabled=%b\n" b
            in
            field
              (default_config
             ^ "[\"empty@market\"]\n\
                [\"mcp@market\".mcp_servers.example]\nenabled=false\n\
                [\"approval@market\".mcp_servers.example]\n\
                default_tools_approval_mode='approve'\n\
                [\"enabled@market\"]\nenabled=true\n\
                [\"disabled@market\"]\nenabled=false\n\
                [\"remote@market\"]\n\
                remote_plugin_id='remote-plugin-123'\n\
                release_id='plugin-release-123'\nauto_provision=true\n")
              (fun c ->
                List.map
                  (fun id ->
                    (List.assoc id c.Pl.cfg_plugins).Pl.pc_enabled)
                  [
                    "empty@market";
                    "mcp@market";
                    "approval@market";
                    "enabled@market";
                    "disabled@market";
                    "remote@market";
                  ]
                = [ None; None; None; Some true; Some false; None ]
                && List.map (Pl.allows_plugin c)
                     [
                       "missing@market";
                       "empty@market";
                       "mcp@market";
                       "approval@market";
                       "enabled@market";
                       "disabled@market";
                       "remote@market";
                     ]
                   = (match default_enabled with
                     | None | Some true ->
                         [ true; true; true; true; true; false; true ]
                     | Some false ->
                         [ false; false; false; false; true; false; false ])
                && Pl.decode (Pl.encode c) = Ok c))
          [ None; Some false; Some true ]
     (* full plugin: mcp server incl. ema_auth table value, tools,
        apps; maps sorted canonical *)
     && field
          "[zeta]\nenabled=false\n[_default]\nenabled=false\n\
           [alpha]\nremote_plugin_id='r1'\nrelease_id='rel1'\n\
           auto_provision=false\n\
           [alpha.mcp_servers.s2]\nenabled=true\n\
           [alpha.mcp_servers.s1]\nenabled=false\n\
           ema_auth={legacy=true}\n\
           default_tools_approval_mode='writes'\n\
           enabled_tools=['a','b']\ndisabled_tools=[]\n\
           [alpha.mcp_servers.s1.tools.t2]\noutput_token_limit=99\n\
           [alpha.mcp_servers.s1.tools.t1]\napproval_mode='prompt'\n\
           output_token_limit=5\n\
           [alpha.apps.x]\nenabled=false\n"
          (fun c ->
            List.map fst c.Pl.cfg_plugins = [ "alpha"; "zeta" ]
            && (match List.assoc_opt "alpha" c.Pl.cfg_plugins with
               | Some p ->
                   p.Pl.pc_remote_plugin_id = Some "r1"
                   && p.Pl.pc_release_id = Some "rel1"
                   && p.Pl.pc_auto_provision = Some false
                   && List.map fst p.Pl.pc_mcp_servers = [ "s1"; "s2" ]
                   && (match List.assoc_opt "s1" p.Pl.pc_mcp_servers with
                      | Some s ->
                          s.Pl.pms_enabled = Some false
                          && s.Pl.pms_has_unsupported_ema_auth
                          && s.Pl.pms_default_tools_approval_mode
                             = Some Apps.Writes
                          && s.Pl.pms_enabled_tools = Some [ "a"; "b" ]
                          && s.Pl.pms_disabled_tools = Some []
                          && List.map fst s.Pl.pms_tools = [ "t1"; "t2" ]
                          && (match List.assoc_opt "t1" s.Pl.pms_tools with
                             | Some t ->
                                 t.Pl.mst_approval_mode = Some Apps.Prompt
                                 && t.Pl.mst_output_token_limit = Some 5L
                             | None -> false)
                      | None -> false)
                   && (match List.assoc_opt "x" p.Pl.pc_apps with
                      | Some a -> not a.Apps.ac_enabled
                      | None -> false)
               | None -> false)
            && not (Pl.allows_plugin c "alpha")
            && not (Pl.allows_plugin c "missing")
            && not (Pl.allows_plugin c "zeta"))
     (* unknown keys ignored at every level, repeated/ill-typed;
        the Rust field name is not a serde key *)
     && Pl.decode
          (T.Table
             [
               ( "_default",
                 T.Table
                   [
                     ("bogus", T.Integer 1L);
                     ("bogus", T.String "x");
                     ("enabled", T.Boolean false);
                   ] );
               ( "x",
                 T.Table
                   [
                     ("bogus", T.Integer 1L);
                     ("bogus", T.Boolean true);
                     ( "mcp_servers",
                       T.Table
                         [
                           ( "s",
                             T.Table
                               [
                                 ("bogus", T.Integer 1L);
                                 ("has_unsupported_ema_auth", T.Boolean true);
                                 ( "tools",
                                   T.Table
                                     [
                                       ( "t",
                                         T.Table
                                           [ ("bogus", T.String "y") ] );
                                     ] );
                               ] );
                         ] );
                   ] );
             ])
        = Ok
            {
              Pl.cfg_default = Some { Pl.pd_enabled = false };
              cfg_plugins =
                [
                  ( "x",
                    {
                      Pl.default_plugin_config with
                      Pl.pc_mcp_servers =
                        [
                          ( "s",
                            {
                              Pl.default_plugin_mcp_server with
                              Pl.pms_tools =
                                [ ("t", Pl.default_mcp_server_tool) ];
                            } );
                        ];
                    } );
                ];
            }
     (* ema_auth: any value at all marks the retired overlay *)
     && List.for_all
          (fun v ->
            Pl.decode_plugin_mcp_server (T.Table [ ("ema_auth", v) ])
            = Ok
                {
                  Pl.default_plugin_mcp_server with
                  Pl.pms_has_unsupported_ema_auth = true;
                })
          [
            T.Boolean false;
            T.Integer 7L;
            T.String "legacy";
            T.Array [ T.Integer 1L ];
            T.Table [ ("nested", T.Boolean true) ];
          ]
     (* duplicate known field before second value decodes *)
     && Pl.decode_plugins_default
          (T.Table
             [ ("enabled", T.Boolean true); ("enabled", T.Integer 7L) ])
        = Error "duplicate field `enabled`"
     && Pl.decode_plugin_config
          (T.Table
             [ ("enabled", T.String "yes"); ("enabled", T.Boolean true) ])
        = Error "invalid type: string \"yes\", expected a boolean"
     && Pl.decode_plugin_mcp_server
          (T.Table
             [ ("ema_auth", T.Boolean true); ("ema_auth", T.Integer 7L) ])
        = Error "duplicate field `ema_auth`"
     && Pl.decode_mcp_server_tool
          (T.Table
             [
               ("output_token_limit", T.Integer 5L);
               ("output_token_limit", T.Integer 0L);
             ])
        = Error "duplicate field `output_token_limit`"
     && Pl.decode_plugin_config
          (T.Table
             [ ("mcp_servers", T.Table []); ("mcp_servers", T.Integer 7L) ])
        = Error "duplicate field `mcp_servers`"
     (* duplicate _default beats buffered plugin errors; ill-typed
        first _default beats the duplicate *)
     && Pl.decode
          (T.Table
             [
               ("x", T.Table [ ("enabled", T.String "yes") ]);
               ("_default", T.Table []);
               ("_default", T.Integer 7L);
             ])
        = Error "duplicate field `_default`"
     && Pl.decode
          (T.Table
             [
               ("_default", T.Table [ ("enabled", T.String "no") ]);
               ("_default", T.Table []);
             ])
        = Error "invalid type: string \"no\", expected a boolean"
     (* flatten buffering: _default error beats earlier plugin
        error; plugins decode in document order among themselves *)
     && err "[x]\nenabled='yes'\n[_default]\nenabled='no'\n"
          "invalid type: string \"no\", expected a boolean"
     && err "[_default]\nenabled=true\n[b]\nenabled='x'\n[a]\nenabled=1\n"
          "invalid type: string \"x\", expected a boolean"
     (* duplicate map keys: every sighting decodes, last wins *)
     && Pl.decode
          (T.Table
             [
               ("x", T.Table [ ("enabled", T.Boolean false) ]);
               ("x", T.Table []);
             ])
        = Ok
            {
              Pl.default_plugins_config with
              Pl.cfg_plugins = [ ("x", Pl.default_plugin_config) ];
            }
     && Pl.decode
          (T.Table
             [
               ("x", T.Table [ ("enabled", T.String "yes") ]);
               ("x", T.Table []);
             ])
        = Error "invalid type: string \"yes\", expected a boolean"
     && Pl.decode_plugin_config
          (T.Table
             [
               ( "mcp_servers",
                 T.Table
                   [
                     ("s", T.Table [ ("enabled", T.Boolean false) ]);
                     ("s", T.Table []);
                   ] );
             ])
        = Ok
            {
              Pl.default_plugin_config with
              Pl.pc_mcp_servers = [ ("s", Pl.default_plugin_mcp_server) ];
            }
     && Pl.decode_plugin_mcp_server
          (T.Table
             [
               ( "tools",
                 T.Table
                   [
                     ( "t",
                       T.Table [ ("output_token_limit", T.Integer 0L) ] );
                     ("t", T.Table []);
                   ] );
             ])
        = Error
            "invalid value: integer `0`, expected a nonzero usize"
     (* NonZeroUsize wording *)
     && err "[x.mcp_servers.s.tools.t]\noutput_token_limit=0\n"
          "invalid value: integer `0`, expected a nonzero usize"
     && err "[x.mcp_servers.s.tools.t]\noutput_token_limit=-3\n"
          "invalid value: integer `-3`, expected a nonzero usize"
     && err "[x.mcp_servers.s.tools.t]\noutput_token_limit='5'\n"
          "invalid type: string \"5\", expected a nonzero usize"
     && err "[x.mcp_servers.s.tools.t]\noutput_token_limit=1.5\n"
          "invalid type: floating point `1.5`, expected a nonzero usize"
     && err "[x.mcp_servers.s.tools.t]\noutput_token_limit=true\n"
          "invalid type: boolean `true`, expected a nonzero usize"
     (* string / string-list wording, datetime spelling decodes *)
     && err "[x]\nremote_plugin_id=7\n"
          "invalid type: integer `7`, expected a string"
     && field "[x]\nremote_plugin_id=2026-01-01\n" (fun c ->
            (List.assoc "x" c.Pl.cfg_plugins).Pl.pc_remote_plugin_id
            = Some "2026-01-01")
     && err "[x.mcp_servers.s]\nenabled_tools='a'\n"
          "invalid type: string \"a\", expected a sequence"
     && err "[x.mcp_servers.s]\nenabled_tools=[7]\n"
          "invalid type: integer `7`, expected a string"
     && err "[x.mcp_servers.s]\ndisabled_tools=[true]\n"
          "invalid type: boolean `true`, expected a string"
     && field "[x.mcp_servers.s]\nenabled_tools=[2026-01-01]\n" (fun c ->
            match
              List.assoc_opt "s"
                (List.assoc "x" c.Pl.cfg_plugins).Pl.pc_mcp_servers
            with
            | Some s -> s.Pl.pms_enabled_tools = Some [ "2026-01-01" ]
            | None -> false)
     (* derive-enum approval wording at server and tool level *)
     && err "[x.mcp_servers.s]\ndefault_tools_approval_mode='bogus'\n"
          "unknown variant `bogus`, expected one of `auto`, `prompt`, \
           `writes`, `approve`"
     && err "[x.mcp_servers.s]\ndefault_tools_approval_mode=7\n"
          "invalid type: integer `7`, expected enum AppToolApproval"
     && err "[x.mcp_servers.s.tools.t]\napproval_mode=[]\n"
          "invalid type: sequence, expected enum AppToolApproval"
     (* document order inside a plugin / server *)
     && err "[x]\nenabled='yes'\nauto_provision=1\n"
          "invalid type: string \"yes\", expected a boolean"
     && err "[x]\nauto_provision=1\nenabled='yes'\n"
          "invalid type: integer `1`, expected a boolean"
     && err "[x.mcp_servers.s]\nenabled_tools=[7]\nenabled='yes'\n"
          "invalid type: integer `7`, expected a string"
     (* struct / map wording at every level *)
     && Pl.decode (T.Integer 7L)
        = Error
            "invalid type: integer `7`, expected struct PluginsConfigToml"
     && Pl.decode_plugins_default (T.String "x")
        = Error
            "invalid type: string \"x\", expected struct \
             PluginsDefaultConfig"
     && Pl.decode_plugin_config (T.Array [])
        = Error "invalid type: sequence, expected struct PluginConfig"
     && Pl.decode_plugin_mcp_server (T.Boolean true)
        = Error
            "invalid type: boolean `true`, expected struct \
             PluginMcpServerConfig"
     && Pl.decode_mcp_server_tool (T.Array [])
        = Error "invalid type: sequence, expected struct McpServerToolConfig"
     && err "x=5\n" "invalid type: integer `5`, expected struct PluginConfig"
     && err "_default=5\n"
          "invalid type: integer `5`, expected struct PluginsDefaultConfig"
     && err "[x]\nmcp_servers=5\n" "invalid type: integer `5`, expected a map"
     && err "[x]\napps=5\n" "invalid type: integer `5`, expected a map"
     && err "[x.mcp_servers.s]\ntools=5\n"
          "invalid type: integer `5`, expected a map"
     && err "[x.mcp_servers]\ns=5\n"
          "invalid type: integer `5`, expected struct PluginMcpServerConfig"
     && err "[x.mcp_servers.s.tools]\nt=5\n"
          "invalid type: integer `5`, expected struct McpServerToolConfig"
     && err "[x.apps]\nx=5\n"
          "invalid type: integer `5`, expected struct AppConfig");

  check "round68 plugins encode debug restrict"
    (let module Pl = Codex_config.Codex_config_plugins_config_toml in
     let module Apps = Codex_config.Codex_config_apps_config_toml in
     (* Serialize: _default.enabled materializes, None and empty
        maps skip, declaration order, _default first, maps sorted *)
     Pl.encode Pl.default_plugins_config = T.Table []
     && Pl.encode_plugins_default Pl.default_plugins_default
        = T.Table [ ("enabled", T.Boolean true) ]
     && Pl.encode_plugin_config Pl.default_plugin_config = T.Table []
     && Pl.encode_plugin_mcp_server Pl.default_plugin_mcp_server
        = T.Table []
     && Pl.encode_mcp_server_tool Pl.default_mcp_server_tool = T.Table []
     && Pl.encode
          {
            Pl.cfg_default = Some { Pl.pd_enabled = false };
            cfg_plugins =
              [
                ("zeta", Pl.default_plugin_config);
                ( "alpha",
                  {
                    Pl.pc_enabled = Some true;
                    pc_remote_plugin_id = Some "r1";
                    pc_release_id = None;
                    pc_auto_provision = Some false;
                    pc_mcp_servers =
                      [
                        ( "s",
                          {
                            Pl.pms_enabled = Some false;
                            pms_has_unsupported_ema_auth = true;
                            pms_default_tools_approval_mode =
                              Some Apps.Approve;
                            pms_enabled_tools = Some [];
                            pms_disabled_tools = Some [ "d" ];
                            pms_tools =
                              [
                                ( "t",
                                  {
                                    Pl.mst_approval_mode = Some Apps.Auto;
                                    mst_output_token_limit = Some 5L;
                                  } );
                              ];
                          } );
                      ];
                    pc_apps = [ ("x", Apps.default_app_config) ];
                  } );
              ];
          }
        = T.Table
            [
              ("_default", T.Table [ ("enabled", T.Boolean false) ]);
              ( "alpha",
                T.Table
                  [
                    ("enabled", T.Boolean true);
                    ("remote_plugin_id", T.String "r1");
                    ("auto_provision", T.Boolean false);
                    ( "mcp_servers",
                      T.Table
                        [
                          ( "s",
                            T.Table
                              [
                                ("enabled", T.Boolean false);
                                ("ema_auth", T.Boolean true);
                                ( "default_tools_approval_mode",
                                  T.String "approve" );
                                ("enabled_tools", T.Array []);
                                ( "disabled_tools",
                                  T.Array [ T.String "d" ] );
                                ( "tools",
                                  T.Table
                                    [
                                      ( "t",
                                        T.Table
                                          [
                                            ( "approval_mode",
                                              T.String "auto" );
                                            ( "output_token_limit",
                                              T.Integer 5L );
                                          ] );
                                    ] );
                              ] );
                        ] );
                    ( "apps",
                      T.Table
                        [
                          ( "x",
                            T.Table [ ("enabled", T.Boolean true) ] );
                        ] );
                  ] );
              ("zeta", T.Table []);
            ]
     (* ema_auth round trip: presence encodes as true, decodes
        back to presence; absence stays absent *)
     && (match
           T.parse
             "[_default]\nenabled=false\n[x.mcp_servers.s]\n\
              ema_auth={legacy=1}\n[x.mcp_servers.s.tools.t]\n\
              output_token_limit=5\n"
         with
        | Ok v -> (
            match Pl.decode v with
            | Ok c -> Pl.decode (Pl.encode c) = Ok c
            | Error _ -> false)
        | Error _ -> false)
     (* derived Debug *)
     && Pl.debug Pl.default_plugins_config
        = "PluginsConfigToml { default: None, plugins: {} }"
     && Pl.debug_plugins_default Pl.default_plugins_default
        = "PluginsDefaultConfig { enabled: true }"
     && Pl.debug_mcp_server_tool
          {
            Pl.mst_approval_mode = Some Apps.Writes;
            mst_output_token_limit = Some 5L;
          }
        = "McpServerToolConfig { approval_mode: Some(Writes), \
           output_token_limit: Some(5) }"
     && Pl.debug_plugin_mcp_server
          {
            Pl.default_plugin_mcp_server with
            Pl.pms_has_unsupported_ema_auth = true;
            pms_enabled_tools = Some [ "a" ];
          }
        = "PluginMcpServerConfig { enabled: None, \
           has_unsupported_ema_auth: true, \
           default_tools_approval_mode: None, enabled_tools: \
           Some([\"a\"]), disabled_tools: None, tools: {} }"
     && Pl.debug
          {
            Pl.cfg_default = Some { Pl.pd_enabled = false };
            cfg_plugins =
              [
                ( "x",
                  {
                    Pl.default_plugin_config with
                    Pl.pc_enabled = Some true;
                    pc_remote_plugin_id = Some "r1";
                  } );
              ];
          }
        = "PluginsConfigToml { default: Some(PluginsDefaultConfig { \
           enabled: false }), plugins: {\"x\": PluginConfig { enabled: \
           Some(true), remote_plugin_id: Some(\"r1\"), release_id: \
           None, auto_provision: None, mcp_servers: {}, apps: {} }} }"
     (* restrict_output_token_limit matrix *)
     && Pl.restrict_output_token_limit Pl.default_mcp_server_tool None
        = Pl.default_mcp_server_tool
     && (Pl.restrict_output_token_limit Pl.default_mcp_server_tool
           (Some 10L))
          .Pl.mst_output_token_limit
        = Some 10L
     && (Pl.restrict_output_token_limit
           {
             Pl.mst_approval_mode = Some Apps.Prompt;
             mst_output_token_limit = Some 10L;
           }
           None)
        = {
            Pl.mst_approval_mode = Some Apps.Prompt;
            mst_output_token_limit = Some 10L;
          }
     && (Pl.restrict_output_token_limit
           {
             Pl.default_mcp_server_tool with
             Pl.mst_output_token_limit = Some 10L;
           }
           (Some 4L))
          .Pl.mst_output_token_limit
        = Some 4L
     && (Pl.restrict_output_token_limit
           {
             Pl.default_mcp_server_tool with
             Pl.mst_output_token_limit = Some 4L;
           }
           (Some 10L))
          .Pl.mst_output_token_limit
        = Some 4L
     && (Pl.restrict_output_token_limit
           {
             Pl.default_mcp_server_tool with
             Pl.mst_output_token_limit = Some 4L;
           }
           (Some 4L))
          .Pl.mst_output_token_limit
        = Some 4L);

  check "round68 plugins config wiring"
    (let err_path src =
       match T.parse src with
       | Ok v -> (
           match Ty.decode v with
           | Error e -> Some (e.Ty.path, e.Ty.message)
           | Ok _ -> None)
       | Error _ -> None
     in
     err_path "plugins=7\n"
     = Some
         ( [ "plugins" ],
           "invalid type: integer `7`, expected struct PluginsConfigToml" )
     && err_path "[plugins._default]\nenabled='no'\n"
        = Some
            ( [ "plugins"; "_default"; "enabled" ],
              "invalid type: string \"no\", expected a boolean" )
     && err_path "[plugins._default]\nbogus=1\n" = None
     && err_path "[plugins.x]\nenabled='yes'\n"
        = Some
            ( [ "plugins" ],
              "invalid type: string \"yes\", expected a boolean" )
     && err_path "[plugins.x]\nremote_plugin_id=7\n"
        = Some
            ( [ "plugins" ], "invalid type: integer `7`, expected a string" )
     && err_path "[plugins.x]\nauto_provision='yes'\n"
        = Some
            ( [ "plugins" ],
              "invalid type: string \"yes\", expected a boolean" )
     (* tools / ema_auth were missing from the plugin field table:
        per-tool policy was never shape-checked (fail-open) *)
     && err_path "[plugins.x.mcp_servers.s.tools.t]\napproval_mode=7\n"
        = Some
            ( [ "plugins" ],
              "invalid type: integer `7`, expected enum AppToolApproval" )
     && err_path
          "[plugins.x.mcp_servers.s.tools.t]\napproval_mode='bogus'\n"
        = Some
            ( [ "plugins" ],
              "unknown variant `bogus`, expected one of `auto`, \
               `prompt`, `writes`, `approve`" )
     && err_path "[plugins.x.mcp_servers.s.tools.t]\noutput_token_limit=0\n"
        = Some
            ( [ "plugins" ],
              "invalid value: integer `0`, expected a nonzero usize" )
     && err_path
          "[plugins.x.mcp_servers.s.tools.t]\noutput_token_limit=-1\n"
        = Some
            ( [ "plugins" ],
              "invalid value: integer `-1`, expected a nonzero usize" )
     && err_path
          "[plugins.x.mcp_servers.s.tools.t]\noutput_token_limit='5'\n"
        = Some
            ( [ "plugins" ],
              "invalid type: string \"5\", expected a nonzero usize" )
     && err_path "[plugins.x.mcp_servers.s.tools]\nt=5\n"
        = Some
            ( [ "plugins" ],
              "invalid type: integer `5`, expected struct \
               McpServerToolConfig" )
     && err_path "[plugins.x.mcp_servers.s]\ntools=5\n"
        = Some ([ "plugins" ], "invalid type: integer `5`, expected a map")
     && err_path "[plugins.x]\nmcp_servers=5\n"
        = Some ([ "plugins" ], "invalid type: integer `5`, expected a map")
     && err_path "[plugins.x.mcp_servers]\ns=5\n"
        = Some
            ( [ "plugins" ],
              "invalid type: integer `5`, expected struct \
               PluginMcpServerConfig" )
     && err_path "[plugins.x.mcp_servers.s]\nema_auth={legacy=1}\n" = None
     && err_path "[plugins.x.mcp_servers.s]\nema_auth=false\n" = None
     && err_path
          "[plugins.x.mcp_servers.s]\nhas_unsupported_ema_auth=true\n"
        = None
     && err_path "[plugins.x.mcp_servers.s]\nenabled_tools=[7]\n"
        = Some
            ( [ "plugins" ], "invalid type: integer `7`, expected a string" )
     && err_path "[plugins.x.mcp_servers.s]\ndisabled_tools='a'\n"
        = Some
            ( [ "plugins" ],
              "invalid type: string \"a\", expected a sequence" )
     (* duplicate ema_auth through Ty.decode (programmatic; TOML
        text rejects duplicate keys at parse) *)
     && (match
           Ty.decode
             (T.Table
                [
                  ( "plugins",
                    T.Table
                      [
                        ( "x",
                          T.Table
                            [
                              ( "mcp_servers",
                                T.Table
                                  [
                                    ( "s",
                                      T.Table
                                        [
                                          ("ema_auth", T.Boolean true);
                                          ("ema_auth", T.Integer 7L);
                                        ] );
                                  ] );
                            ] );
                      ] );
                ])
         with
        | Error e ->
            e.Ty.path = [ "plugins" ]
            && e.Ty.message = "duplicate field `ema_auth`"
        | Ok _ -> false)
     && err_path
          "[plugins._default]\nenabled=false\n[plugins.x]\nenabled=true\n\
           [plugins.x.mcp_servers.s]\nema_auth={legacy=1}\n\
           [plugins.x.mcp_servers.s.tools.t]\napproval_mode='approve'\n\
           output_token_limit=5\n[plugins.x.apps.y]\nenabled=false\n"
        = None);

  check "round69 marketplaces config typed serde decode"
    (let module Mk = Codex_config.Codex_config_marketplaces_config_toml in
     let decode src =
       match T.parse src with
       | Ok v -> Mk.decode v
       | Error e -> Error e.message
     in
     let err src msg = decode src = Error msg in
     let entry src name f =
       match decode src with
       | Ok m -> (
           match List.assoc_opt name m with
           | Some c -> f c
           | None -> false)
       | Error _ -> false
     in
     decode "" = Ok []
     && Mk.default_marketplace_config
        = {
            Mk.mc_auto_update = false;
            mc_last_updated = None;
            mc_last_revision = None;
            mc_source_type = None;
            mc_source = None;
            mc_ref_name = None;
            mc_sparse_paths = None;
          }
     && entry "[team]\n" "team" (fun c ->
            c = Mk.default_marketplace_config)
     (* full git entry, map sorted canonical, round trip *)
     && (match
           decode
             "[zeta]\nsource_type='local'\nsource='/srv/z'\n\
              [alpha]\nauto_update=true\n\
              last_updated='2026-01-02T03:04:05Z'\n\
              last_revision='abc123'\nsource_type='git'\n\
              source='https://example.com/a.git'\nref='main'\n\
              sparse_paths=['plugins/x','plugins/y']\n"
         with
        | Ok m ->
            List.map fst m = [ "alpha"; "zeta" ]
            && (match List.assoc_opt "alpha" m with
               | Some c ->
                   c.Mk.mc_auto_update
                   && c.Mk.mc_last_updated
                      = Some "2026-01-02T03:04:05Z"
                   && c.Mk.mc_last_revision = Some "abc123"
                   && c.Mk.mc_source_type = Some Mk.Git
                   && c.Mk.mc_source
                      = Some "https://example.com/a.git"
                   && c.Mk.mc_ref_name = Some "main"
                   && c.Mk.mc_sparse_paths
                      = Some [ "plugins/x"; "plugins/y" ]
               | None -> false)
            && (match List.assoc_opt "zeta" m with
               | Some c ->
                   (not c.Mk.mc_auto_update)
                   && c.Mk.mc_source_type = Some Mk.Local
                   && c.Mk.mc_source = Some "/srv/z"
                   && c.Mk.mc_ref_name = None
               | None -> false)
            && Mk.decode (Mk.encode m) = Ok m
        | Error _ -> false)
     (* unknown keys ignored repeated/ill-typed; the Rust field
        name ref_name is not a serde key *)
     && Mk.decode
          (T.Table
             [
               ( "team",
                 T.Table
                   [
                     ("bogus", T.Integer 7L);
                     ("bogus", T.String "x");
                     ("ref_name", T.Integer 7L);
                     ("ref_name", T.String "main");
                     ("source", T.String "s");
                   ] );
             ])
        = Ok
            [
              ( "team",
                { Mk.default_marketplace_config with
                  Mk.mc_source = Some "s"
                } );
            ]
     (* duplicate known field errors before its second value;
        ill-typed first sighting errors first *)
     && Mk.decode
          (T.Table
             [
               ( "team",
                 T.Table
                   [ ("ref", T.String "main"); ("ref", T.Integer 7L) ] );
             ])
        = Error "duplicate field `ref`"
     && Mk.decode
          (T.Table
             [
               ( "team",
                 T.Table
                   [ ("ref", T.Integer 7L); ("ref", T.String "main") ] );
             ])
        = Error "invalid type: integer `7`, expected a string"
     && Mk.decode
          (T.Table
             [
               ( "team",
                 T.Table
                   [
                     ("auto_update", T.Boolean true);
                     ("auto_update", T.String "yes");
                   ] );
             ])
        = Error "duplicate field `auto_update`"
     && Mk.decode
          (T.Table
             [
               ( "team",
                 T.Table
                   [
                     ("source_type", T.String "git");
                     ("source_type", T.String "bogus");
                   ] );
             ])
        = Error "duplicate field `source_type`"
     (* document-order first error, both directions *)
     && err "[team]\nsource=7\nauto_update='yes'\n"
          "invalid type: integer `7`, expected a string"
     && err "[team]\nauto_update='yes'\nsource=7\n"
          "invalid type: string \"yes\", expected a boolean"
     (* auto_update ill-typed arms *)
     && err "[team]\nauto_update='yes'\n"
          "invalid type: string \"yes\", expected a boolean"
     && err "[team]\nauto_update=1\n"
          "invalid type: integer `1`, expected a boolean"
     && err "[team]\nauto_update=[]\n"
          "invalid type: sequence, expected a boolean"
     && err "[team]\nauto_update={}\n"
          "invalid type: map, expected a boolean"
     (* string fields ill-typed; datetime spelling decodes *)
     && err "[team]\nlast_updated=7\n"
          "invalid type: integer `7`, expected a string"
     && err "[team]\nlast_revision=true\n"
          "invalid type: boolean `true`, expected a string"
     && err "[team]\nsource=[]\n"
          "invalid type: sequence, expected a string"
     && err "[team]\nref=7\n"
          "invalid type: integer `7`, expected a string"
     && entry "[team]\nlast_updated=2026-01-02\nref=2026-01-03\n"
          "team" (fun c ->
            c.Mk.mc_last_updated = Some "2026-01-02"
            && c.Mk.mc_ref_name = Some "2026-01-03")
     (* MarketplaceSourceType derive-enum wording *)
     && err "[team]\nsource_type='bogus'\n"
          "unknown variant `bogus`, expected `git` or `local`"
     && err "[team]\nsource_type='Git'\n"
          "unknown variant `Git`, expected `git` or `local`"
     && err "[team]\nsource_type=''\n"
          "unknown variant ``, expected `git` or `local`"
     && err "[team]\nsource_type=7\n"
          "invalid type: integer `7`, expected enum \
           MarketplaceSourceType"
     && err "[team]\nsource_type=true\n"
          "invalid type: boolean `true`, expected enum \
           MarketplaceSourceType"
     && err "[team]\nsource_type=[]\n"
          "invalid type: sequence, expected enum \
           MarketplaceSourceType"
     && err "[team]\nsource_type={}\n"
          "invalid type: map, expected enum MarketplaceSourceType"
     && err "[team]\nsource_type=2026-01-02\n"
          "unknown variant `2026-01-02`, expected `git` or `local`"
     (* sparse_paths arms *)
     && err "[team]\nsparse_paths='a'\n"
          "invalid type: string \"a\", expected a sequence"
     && err "[team]\nsparse_paths=[7]\n"
          "invalid type: integer `7`, expected a string"
     && err "[team]\nsparse_paths=['a',true]\n"
          "invalid type: boolean `true`, expected a string"
     && err "[team]\nsparse_paths=[[]]\n"
          "invalid type: sequence, expected a string"
     && entry "[team]\nsparse_paths=[]\n" "team" (fun c ->
            c.Mk.mc_sparse_paths = Some [])
     && entry "[team]\nsparse_paths=[2026-01-02]\n" "team" (fun c ->
            c.Mk.mc_sparse_paths = Some [ "2026-01-02" ])
     (* entry / top-level shape *)
     && err "team=5\n"
          "invalid type: integer `5`, expected struct \
           MarketplaceConfig"
     && err "team='x'\n"
          "invalid type: string \"x\", expected struct \
           MarketplaceConfig"
     && err "team=[]\n"
          "invalid type: sequence, expected struct MarketplaceConfig"
     && Mk.decode (T.Integer 7L)
        = Error "invalid type: integer `7`, expected a map"
     && Mk.decode (T.Array [])
        = Error "invalid type: sequence, expected a map"
     (* duplicate map key: every sighting decodes, last wins *)
     && Mk.decode
          (T.Table
             [
               ("team", T.Table [ ("source", T.String "first") ]);
               ("team", T.Table [ ("source", T.String "second") ]);
             ])
        = Ok
            [
              ( "team",
                { Mk.default_marketplace_config with
                  Mk.mc_source = Some "second"
                } );
            ]
     && Mk.decode
          (T.Table
             [
               ("team", T.Table [ ("source", T.Integer 7L) ]);
               ("team", T.Table [ ("source", T.String "second") ]);
             ])
        = Error "invalid type: integer `7`, expected a string"
     && Mk.decode
          (T.Table
             [
               ("team", T.Table [ ("source", T.String "first") ]);
               ("team", T.Table [ ("ref", T.Integer 7L) ]);
             ])
        = Error "invalid type: integer `7`, expected a string");

  check "round69 marketplaces encode debug"
    (let module Mk = Codex_config.Codex_config_marketplaces_config_toml in
     let full =
       {
         Mk.mc_auto_update = true;
         mc_last_updated = Some "2026-01-02T03:04:05Z";
         mc_last_revision = Some "abc123";
         mc_source_type = Some Mk.Git;
         mc_source = Some "https://example.com/a.git";
         mc_ref_name = Some "main";
         mc_sparse_paths = Some [ "plugins/x" ];
       }
     in
     Mk.source_type_to_string Mk.Git = "git"
     && Mk.source_type_to_string Mk.Local = "local"
     && Mk.source_type_of_string "git" = Some Mk.Git
     && Mk.source_type_of_string "local" = Some Mk.Local
     && Mk.source_type_of_string "Git" = None
     && Mk.source_type_of_string "" = None
     (* auto_update always materializes; None options skip *)
     && Mk.encode_marketplace_config Mk.default_marketplace_config
        = T.Table [ ("auto_update", T.Boolean false) ]
     && Mk.encode [ ("team", Mk.default_marketplace_config) ]
        = T.Table
            [
              ( "team",
                T.Table [ ("auto_update", T.Boolean false) ] );
            ]
     && Mk.encode [] = T.Table []
     (* declaration order, renamed ref key, no ref_name key *)
     && Mk.encode_marketplace_config full
        = T.Table
            [
              ("auto_update", T.Boolean true);
              ("last_updated", T.String "2026-01-02T03:04:05Z");
              ("last_revision", T.String "abc123");
              ("source_type", T.String "git");
              ("source", T.String "https://example.com/a.git");
              ("ref", T.String "main");
              ("sparse_paths", T.Array [ T.String "plugins/x" ]);
            ]
     (* empty sparse_paths materializes; local spelling *)
     && Mk.encode_marketplace_config
          {
            Mk.default_marketplace_config with
            Mk.mc_source_type = Some Mk.Local;
            mc_sparse_paths = Some [];
          }
        = T.Table
            [
              ("auto_update", T.Boolean false);
              ("source_type", T.String "local");
              ("sparse_paths", T.Array []);
            ]
     (* map sorted on encode *)
     && (match
           Mk.encode
             [
               ("zeta", Mk.default_marketplace_config);
               ("alpha", full);
             ]
         with
        | T.Table entries -> List.map fst entries = [ "alpha"; "zeta" ]
        | _ -> false)
     && Mk.decode (Mk.encode [ ("team", full) ])
        = Ok [ ("team", full) ]
     (* derived Debug: Rust field name ref_name, not the rename *)
     && Mk.debug_marketplace_config Mk.default_marketplace_config
        = "MarketplaceConfig { auto_update: false, last_updated: \
           None, last_revision: None, source_type: None, source: \
           None, ref_name: None, sparse_paths: None }"
     && Mk.debug_marketplace_config full
        = "MarketplaceConfig { auto_update: true, last_updated: \
           Some(\"2026-01-02T03:04:05Z\"), last_revision: \
           Some(\"abc123\"), source_type: Some(Git), source: \
           Some(\"https://example.com/a.git\"), ref_name: \
           Some(\"main\"), sparse_paths: Some([\"plugins/x\"]) }"
     && Mk.debug_marketplace_config
          {
            Mk.default_marketplace_config with
            Mk.mc_source_type = Some Mk.Local;
            mc_sparse_paths = Some [];
          }
        = "MarketplaceConfig { auto_update: false, last_updated: \
           None, last_revision: None, source_type: Some(Local), \
           source: None, ref_name: None, sparse_paths: Some([]) }"
     && Mk.debug [] = "{}"
     && Mk.debug
          [
            ("zeta", Mk.default_marketplace_config);
            ("alpha", full);
          ]
        = "{\"alpha\": MarketplaceConfig { auto_update: true, \
           last_updated: Some(\"2026-01-02T03:04:05Z\"), \
           last_revision: Some(\"abc123\"), source_type: Some(Git), \
           source: Some(\"https://example.com/a.git\"), ref_name: \
           Some(\"main\"), sparse_paths: Some([\"plugins/x\"]) }, \
           \"zeta\": MarketplaceConfig { auto_update: false, \
           last_updated: None, last_revision: None, source_type: \
           None, source: None, ref_name: None, sparse_paths: \
           None }}");

  check "round69 marketplaces config wiring"
    (let err_path src =
       match T.parse src with
       | Ok v -> (
           match Ty.decode v with
           | Error e -> Some (e.Ty.path, e.Ty.message)
           | Ok _ -> None)
       | Error _ -> None
     in
     err_path "marketplaces=7\n"
     = Some ([ "marketplaces" ], "invalid type: integer `7`, expected a map")
     && err_path "[marketplaces]\nteam=5\n"
        = Some
            ( [ "marketplaces"; "team" ],
              "invalid type: integer `5`, expected struct \
               MarketplaceConfig" )
     (* ref was missing from the field table (named ref_name):
        ill-typed ref loaded silently, fail-open *)
     && err_path "[marketplaces.team]\nref=7\n"
        = Some
            ( [ "marketplaces"; "team"; "ref" ],
              "invalid type: integer `7`, expected a string" )
     && err_path "[marketplaces.team]\nref=true\n"
        = Some
            ( [ "marketplaces"; "team"; "ref" ],
              "invalid type: boolean `true`, expected a string" )
     (* ref_name is an unknown key upstream: ignored ill-typed *)
     && err_path "[marketplaces.team]\nref_name=7\n" = None
     && err_path "[marketplaces.team]\nref_name='main'\n" = None
     && err_path "[marketplaces.team]\nbogus={x=1}\n" = None
     (* source_type derive-enum wording, not unit-variant *)
     && err_path "[marketplaces.team]\nsource_type=7\n"
        = Some
            ( [ "marketplaces"; "team"; "source_type" ],
              "invalid type: integer `7`, expected enum \
               MarketplaceSourceType" )
     && err_path "[marketplaces.team]\nsource_type='bogus'\n"
        = Some
            ( [ "marketplaces"; "team"; "source_type" ],
              "unknown variant `bogus`, expected `git` or `local`" )
     && err_path "[marketplaces.team]\nsource_type=2026-01-02\n"
        = Some
            ( [ "marketplaces"; "team"; "source_type" ],
              "unknown variant `2026-01-02`, expected `git` or \
               `local`" )
     && err_path "[marketplaces.team]\nauto_update='yes'\n"
        = Some
            ( [ "marketplaces"; "team"; "auto_update" ],
              "invalid type: string \"yes\", expected a boolean" )
     && err_path "[marketplaces.team]\nlast_updated=7\n"
        = Some
            ( [ "marketplaces"; "team"; "last_updated" ],
              "invalid type: integer `7`, expected a string" )
     && err_path "[marketplaces.team]\nlast_revision=7\n"
        = Some
            ( [ "marketplaces"; "team"; "last_revision" ],
              "invalid type: integer `7`, expected a string" )
     && err_path "[marketplaces.team]\nsource=7\n"
        = Some
            ( [ "marketplaces"; "team"; "source" ],
              "invalid type: integer `7`, expected a string" )
     && err_path "[marketplaces.team]\nsparse_paths='a'\n"
        = Some
            ( [ "marketplaces"; "team"; "sparse_paths" ],
              "invalid type: string \"a\", expected a sequence" )
     && err_path "[marketplaces.team]\nsparse_paths=[7]\n"
        = Some
            ( [ "marketplaces"; "team"; "sparse_paths" ],
              "invalid type: integer `7`, expected a string" )
     && err_path "[marketplaces.team]\nlast_updated=2026-01-02\n" = None
     (* duplicate ref through Ty.decode (programmatic; TOML text
        rejects duplicate keys at parse); duplicate ref_name is
        an ignored unknown key *)
     && (match
           Ty.decode
             (T.Table
                [
                  ( "marketplaces",
                    T.Table
                      [
                        ( "team",
                          T.Table
                            [
                              ("ref", T.String "main");
                              ("ref", T.Integer 7L);
                            ] );
                      ] );
                ])
         with
        | Error e ->
            e.Ty.path = [ "marketplaces"; "team" ]
            && e.Ty.message = "duplicate field `ref`"
        | Ok _ -> false)
     && (match
           Ty.decode
             (T.Table
                [
                  ( "marketplaces",
                    T.Table
                      [
                        ( "team",
                          T.Table
                            [
                              ("ref_name", T.Integer 7L);
                              ("ref_name", T.String "main");
                            ] );
                      ] );
                ])
         with
        | Ok _ -> true
        | Error _ -> false)
     && (match
           Ty.decode
             (T.Table
                [
                  ( "marketplaces",
                    T.Table
                      [
                        ( "team",
                          T.Table
                            [
                              ("source_type", T.String "git");
                              ("source_type", T.Integer 7L);
                            ] );
                      ] );
                ])
         with
        | Error e ->
            e.Ty.path = [ "marketplaces"; "team" ]
            && e.Ty.message = "duplicate field `source_type`"
        | Ok _ -> false)
     && err_path
          "[marketplaces.team]\nauto_update=true\n\
           last_updated='2026-01-02T03:04:05Z'\n\
           last_revision='abc123'\nsource_type='git'\n\
           source='https://example.com/a.git'\nref='main'\n\
           sparse_paths=['plugins/x']\n\
           [marketplaces.local]\nsource_type='local'\n\
           source='/srv/local'\n"
        = None);

  check "round70 otel config typed serde decode"
    (let module Ot = Codex_config.Codex_config_otel_config_toml in
     let decode src =
       match T.parse src with
       | Ok v -> Ot.decode v
       | Error e -> Error e.message
     in
     let decode_base src =
       match T.parse src with
       | Ok v -> Ot.decode ~base:"/cfg" ~home:"/home/u" v
       | Error e -> Error e.message
     in
     let err src msg = decode src = Error msg in
     let exporter_of src =
       match decode src with Ok c -> c.Ot.exporter | Error _ -> None
     in
     let unknown msg =
       "unknown variant `" ^ msg
       ^ "`, expected one of `none`, `gateway`, `statsig`, \
          `otlp-http`, `otlp-grpc`"
     in
     decode "" = Ok Ot.default_otel_config_toml
     && Ot.default_otel_config_toml.Ot.exporter = None
     && Ot.default_otel_config_toml.Ot.tool_result = None
     (* full document: every field, maps sorted canonical,
        tls path absolutize-normalized, round trip *)
     && (match
           decode
             "headers_helper='helper --flag'\n\
              headers_helper_refresh_interval_ms=60000\n\
              log_sse_deltas=false\nlog_user_prompt=true\n\
              log_agent_responses=true\n\
              log_guardian_assessments=true\nenvironment='prod'\n\
              exporter={otlp-http={endpoint='https://x/v1/logs', \
              headers={zeta='z', alpha='a'}, protocol='json', \
              tls={'ca-certificate'='/tmp/../tmp/ca.pem', \
              'client-private-key'='/tmp/key.pem'}}}\n\
              trace_exporter={otlp-grpc={endpoint='https://x:4317'}}\n\
              metrics_exporter='gateway'\n\
              span_attributes={b='2', a='1'}\n\
              resource_attributes={r='v'}\n\
              tracestate={member={y='2', x='1'}}\n\
              [tool_result]\nmax_bytes=4096\n"
         with
        | Ok c ->
            c.Ot.headers_helper = Some "helper --flag"
            && c.Ot.headers_helper_refresh_interval_ms = Some 60000L
            && c.Ot.tool_result = Some { Ot.max_bytes = 4096L }
            && c.Ot.log_sse_deltas = Some false
            && c.Ot.log_user_prompt = Some true
            && c.Ot.log_agent_responses = Some true
            && c.Ot.log_guardian_assessments = Some true
            && c.Ot.environment = Some "prod"
            && c.Ot.exporter
               = Some
                   (Ot.Otlp_http
                      {
                        Ot.http_endpoint = "https://x/v1/logs";
                        http_headers = [ ("alpha", "a"); ("zeta", "z") ];
                        http_protocol = Ot.Json;
                        http_tls =
                          Some
                            {
                              Ot.ca_certificate = Some "/tmp/ca.pem";
                              client_certificate = None;
                              client_private_key = Some "/tmp/key.pem";
                            };
                      })
            && c.Ot.trace_exporter
               = Some
                   (Ot.Otlp_grpc
                      {
                        Ot.grpc_endpoint = "https://x:4317";
                        grpc_headers = [];
                        grpc_tls = None;
                      })
            && c.Ot.metrics_exporter = Some Ot.Gateway
            && c.Ot.span_attributes = Some [ ("a", "1"); ("b", "2") ]
            && c.Ot.resource_attributes = Some [ ("r", "v") ]
            && c.Ot.tracestate
               = Some [ ("member", [ ("x", "1"); ("y", "2") ]) ]
            && Ot.decode (Ot.encode c) = Ok c
        | Error _ -> false)
     (* unit variants as bare strings, in each exporter slot *)
     && exporter_of "exporter='none'\n" = Some Ot.Exporter_none
     && exporter_of "exporter='gateway'\n" = Some Ot.Gateway
     && exporter_of "exporter='statsig'\n" = Some Ot.Statsig
     (* struct variants as bare strings were accepted before
        round 70 (fail-open) *)
     && err "exporter='otlp-http'\n"
          "invalid type: unit variant, expected struct variant"
     && err "exporter='otlp-grpc'\n"
          "invalid type: unit variant, expected struct variant"
     && err "exporter='bogus'\n" (unknown "bogus")
     && err "exporter='None'\n" (unknown "None")
     && err "exporter=''\n" (unknown "")
     && err "exporter=2026-01-02\n" (unknown "2026-01-02")
     (* non-string non-table shapes: enum expectation *)
     && err "exporter=7\n"
          "invalid type: integer `7`, expected enum OtelExporterKind"
     && err "exporter=true\n"
          "invalid type: boolean `true`, expected enum \
           OtelExporterKind"
     && err "exporter=[]\n"
          "invalid type: sequence, expected enum OtelExporterKind"
     && err "exporter=1.5\n"
          "invalid type: floating point `1.5`, expected enum \
           OtelExporterKind"
     (* map form: unit-variant payload ignored entirely *)
     && exporter_of "exporter={none=1}\n" = Some Ot.Exporter_none
     && exporter_of "exporter={gateway={x=1}}\n" = Some Ot.Gateway
     && exporter_of "exporter={statsig='x'}\n" = Some Ot.Statsig
     && err "exporter={bogus=1}\n" (unknown "bogus")
     && err "exporter={}\n" "expected map with a single key"
     && err "exporter={none=1, gateway=2}\n"
          "expected map with a single key"
     (* struct-variant payload shape *)
     && err "exporter={otlp-http='x'}\n"
          "invalid type: string \"x\", expected struct variant \
           OtelExporterKind::OtlpHttp"
     && err "exporter={otlp-grpc=7}\n"
          "invalid type: integer `7`, expected struct variant \
           OtelExporterKind::OtlpGrpc"
     (* required fields: declaration order, present beats missing *)
     && err "exporter={otlp-http={protocol='json'}}\n"
          "missing field `endpoint`"
     && err "exporter={otlp-http={endpoint='e'}}\n"
          "missing field `protocol`"
     && err "exporter={otlp-http={}}\n" "missing field `endpoint`"
     && err "exporter={otlp-grpc={}}\n" "missing field `endpoint`"
     && err "exporter={otlp-http={protocol='bogus'}}\n"
          "unknown variant `bogus`, expected `binary` or `json`"
     && err "exporter={otlp-http={endpoint=5}}\n"
          "invalid type: integer `5`, expected a string"
     (* OtelHttpProtocol derive-enum wording *)
     && err "exporter={otlp-http={endpoint='e', protocol=7}}\n"
          "invalid type: integer `7`, expected enum OtelHttpProtocol"
     && err "exporter={otlp-http={endpoint='e', protocol=true}}\n"
          "invalid type: boolean `true`, expected enum \
           OtelHttpProtocol"
     && err "exporter={otlp-http={endpoint='e', protocol='Binary'}}\n"
          "unknown variant `Binary`, expected `binary` or `json`"
     && err
          "exporter={otlp-http={endpoint='e', protocol=2026-01-02}}\n"
          "unknown variant `2026-01-02`, expected `binary` or `json`"
     (* headers: RedactedString transparent, duplicate last wins *)
     && err "exporter={otlp-http={endpoint='e', protocol='json', \
             headers=7}}\n"
          "invalid type: integer `7`, expected a map"
     && err "exporter={otlp-http={endpoint='e', protocol='json', \
             headers={x=5}}}\n"
          "invalid type: integer `5`, expected a string"
     && exporter_of
          "exporter={otlp-grpc={endpoint='e', \
           headers={x=2026-01-02}}}\n"
        = Some
            (Ot.Otlp_grpc
               {
                 Ot.grpc_endpoint = "e";
                 grpc_headers = [ ("x", "2026-01-02") ];
                 grpc_tls = None;
               })
     && Ot.decode_exporter
          (T.Table
             [
               ( "otlp-grpc",
                 T.Table
                   [
                     ("endpoint", T.String "e");
                     ( "headers",
                       T.Table
                         [ ("x", T.String "first");
                           ("x", T.String "second") ] );
                   ] );
             ])
        = Ok
            (Ot.Otlp_grpc
               {
                 Ot.grpc_endpoint = "e";
                 grpc_headers = [ ("x", "second") ];
                 grpc_tls = None;
               })
     (* tls: snake_case Rust names are unknown keys; kebab
        ill-typed is the path-string wording; relative needs a
        base, then resolves / expands like round 66 *)
     && exporter_of
          "exporter={otlp-http={endpoint='e', protocol='json', \
           tls={ca_certificate=1.5}}}\n"
        = Some
            (Ot.Otlp_http
               {
                 Ot.http_endpoint = "e";
                 http_headers = [];
                 http_protocol = Ot.Json;
                 http_tls = Some Ot.default_tls_config;
               })
     && err
          "exporter={otlp-http={endpoint='e', protocol='json', \
           tls={'ca-certificate'=1.5}}}\n"
          "invalid type: floating point `1.5`, expected path string"
     && err
          "exporter={otlp-grpc={endpoint='e', \
           tls={'ca-certificate'='ca.pem'}}}\n"
          "AbsolutePathBuf deserialized without a base path"
     && (match
           decode_base
             "exporter={otlp-grpc={endpoint='e', \
              tls={'ca-certificate'='ca.pem', \
              'client-certificate'='~/cert.pem', \
              'client-private-key'='~other/key.pem'}}}\n"
         with
        | Ok c ->
            c.Ot.exporter
            = Some
                (Ot.Otlp_grpc
                   {
                     Ot.grpc_endpoint = "e";
                     grpc_headers = [];
                     grpc_tls =
                       Some
                         {
                           Ot.ca_certificate = Some "/cfg/ca.pem";
                           client_certificate =
                             Some "/home/u/cert.pem";
                           client_private_key =
                             Some "/cfg/~other/key.pem";
                         };
                   })
        | Error _ -> false)
     (* protocol is unknown inside otlp-grpc, ignored ill-typed *)
     && exporter_of
          "exporter={otlp-grpc={endpoint='e', protocol=7}}\n"
        = Some
            (Ot.Otlp_grpc
               {
                 Ot.grpc_endpoint = "e";
                 grpc_headers = [];
                 grpc_tls = None;
               })
     (* unknown keys ignored repeated/ill-typed; duplicate known
        field before its second value; document order *)
     && Ot.decode
          (T.Table
             [ ("bogus", T.Integer 7L); ("bogus", T.String "x");
               ("environment", T.String "prod") ])
        = Ok
            { Ot.default_otel_config_toml with
              Ot.environment = Some "prod" }
     && Ot.decode
          (T.Table
             [ ("environment", T.String "prod");
               ("environment", T.Integer 7L) ])
        = Error "duplicate field `environment`"
     && Ot.decode
          (T.Table
             [ ("environment", T.Integer 7L);
               ("environment", T.String "prod") ])
        = Error "invalid type: integer `7`, expected a string"
     && err "environment=7\nlog_user_prompt='yes'\n"
          "invalid type: integer `7`, expected a string"
     && err "log_user_prompt='yes'\nenvironment=7\n"
          "invalid type: string \"yes\", expected a boolean"
     (* NonZeroU64 interval *)
     && err "headers_helper_refresh_interval_ms=0\n"
          "invalid value: integer `0`, expected a nonzero u64"
     && err "headers_helper_refresh_interval_ms=-5\n"
          "invalid value: integer `-5`, expected a nonzero u64"
     && err "headers_helper_refresh_interval_ms='x'\n"
          "invalid type: string \"x\", expected a nonzero u64"
     && err "headers_helper_refresh_interval_ms=1.5\n"
          "invalid type: floating point `1.5`, expected a nonzero u64"
     (* ToolResultLogConfig container default + usize *)
     && (match decode "[tool_result]\n" with
        | Ok c -> c.Ot.tool_result = Some Ot.default_tool_result
        | Error _ -> false)
     && Ot.default_tool_result.Ot.max_bytes = 2048L
     && err "[tool_result]\nmax_bytes=-2\n"
          "invalid value: integer `-2`, expected usize"
     && err "[tool_result]\nmax_bytes='x'\n"
          "invalid type: string \"x\", expected usize"
     && err "tool_result=7\n"
          "invalid type: integer `7`, expected struct \
           ToolResultLogConfig"
     && Ot.decode
          (T.Table
             [ ( "tool_result",
                 T.Table
                   [ ("max_bytes", T.Integer 1L);
                     ("max_bytes", T.Integer 2L);
                     ("bogus", T.Integer 7L) ] ) ])
        = Error "duplicate field `max_bytes`"
     (* scalar / map field arms *)
     && err "headers_helper=true\n"
          "invalid type: boolean `true`, expected a string"
     && err "log_sse_deltas=1\n"
          "invalid type: integer `1`, expected a boolean"
     && err "span_attributes=7\n"
          "invalid type: integer `7`, expected a map"
     && err "span_attributes={k=true}\n"
          "invalid type: boolean `true`, expected a string"
     && err "tracestate=7\n"
          "invalid type: integer `7`, expected a map"
     && err "tracestate={member=7}\n"
          "invalid type: integer `7`, expected a map"
     && err "tracestate={member={k=true}}\n"
          "invalid type: boolean `true`, expected a string"
     && Ot.decode (T.Integer 7L)
        = Error
            "invalid type: integer `7`, expected struct OtelConfigToml"
     && Ot.decode (T.Array [])
        = Error "invalid type: sequence, expected struct OtelConfigToml");

  check "round70 otel encode debug effective"
    (let module Ot = Codex_config.Codex_config_otel_config_toml in
     let http =
       Ot.Otlp_http
         {
           Ot.http_endpoint = "https://x/v1/logs";
           http_headers = [ ("zeta", "z"); ("alpha", "a") ];
           http_protocol = Ot.Binary;
           http_tls =
             Some
               {
                 Ot.ca_certificate = Some "/tmp/ca.pem";
                 client_certificate = None;
                 client_private_key = Some "/tmp/key.pem";
               };
         }
     in
     let full =
       {
         Ot.headers_helper = Some "helper";
         headers_helper_refresh_interval_ms = Some 60000L;
         tool_result = Some { Ot.max_bytes = 4096L };
         log_sse_deltas = Some false;
         log_user_prompt = Some true;
         log_agent_responses = Some true;
         log_guardian_assessments = Some false;
         environment = Some "prod";
         exporter = Some http;
         trace_exporter = Some Ot.Exporter_none;
         metrics_exporter = Some Ot.Statsig;
         span_attributes = Some [ ("b", "2"); ("a", "1") ];
         resource_attributes = Some [];
         tracestate = Some [ ("member", [ ("y", "2"); ("x", "1") ]) ];
       }
     in
     Ot.http_protocol_to_string Ot.Binary = "binary"
     && Ot.http_protocol_to_string Ot.Json = "json"
     && Ot.http_protocol_of_string "binary" = Some Ot.Binary
     && Ot.http_protocol_of_string "json" = Some Ot.Json
     && Ot.http_protocol_of_string "Binary" = None
     (* encode: all-None is the empty table; declaration order,
        empty maps materialize, unit exporters are bare strings *)
     && Ot.encode Ot.default_otel_config_toml = T.Table []
     && Ot.encode full
        = T.Table
            [
              ("headers_helper", T.String "helper");
              ("headers_helper_refresh_interval_ms", T.Integer 60000L);
              ( "tool_result",
                T.Table [ ("max_bytes", T.Integer 4096L) ] );
              ("log_sse_deltas", T.Boolean false);
              ("log_user_prompt", T.Boolean true);
              ("log_agent_responses", T.Boolean true);
              ("log_guardian_assessments", T.Boolean false);
              ("environment", T.String "prod");
              ( "exporter",
                T.Table
                  [
                    ( "otlp-http",
                      T.Table
                        [
                          ("endpoint", T.String "https://x/v1/logs");
                          ( "headers",
                            T.Table
                              [ ("alpha", T.String "a");
                                ("zeta", T.String "z") ] );
                          ("protocol", T.String "binary");
                          ( "tls",
                            T.Table
                              [ ("ca-certificate",
                                 T.String "/tmp/ca.pem");
                                ("client-private-key",
                                 T.String "/tmp/key.pem") ] );
                        ] );
                  ] );
              ("trace_exporter", T.String "none");
              ("metrics_exporter", T.String "statsig");
              ( "span_attributes",
                T.Table [ ("a", T.String "1"); ("b", T.String "2") ] );
              ("resource_attributes", T.Table []);
              ( "tracestate",
                T.Table
                  [ ( "member",
                      T.Table
                        [ ("x", T.String "1"); ("y", T.String "2") ] )
                  ] );
            ]
     (* empty headers materialize, tls None skips, empty tls
        materializes as an empty table, grpc has no protocol *)
     && Ot.encode_exporter
          (Ot.Otlp_grpc
             {
               Ot.grpc_endpoint = "e";
               grpc_headers = [];
               grpc_tls = None;
             })
        = T.Table
            [ ( "otlp-grpc",
                T.Table
                  [ ("endpoint", T.String "e");
                    ("headers", T.Table []) ] ) ]
     && Ot.encode_tls_config Ot.default_tls_config = T.Table []
     && Ot.encode_exporter Ot.Gateway = T.String "gateway"
     && (match Ot.decode (Ot.encode full) with
        | Ok c ->
            (* maps come back sorted canonical *)
            c.Ot.span_attributes = Some [ ("a", "1"); ("b", "2") ]
            && c.Ot.exporter
               = Some
                   (Ot.Otlp_http
                      {
                        Ot.http_endpoint = "https://x/v1/logs";
                        http_headers = [ ("alpha", "a"); ("zeta", "z") ];
                        http_protocol = Ot.Binary;
                        http_tls =
                          Some
                            {
                              Ot.ca_certificate = Some "/tmp/ca.pem";
                              client_certificate = None;
                              client_private_key = Some "/tmp/key.pem";
                            };
                      })
        | Error _ -> false)
     (* is_explicit_otlp matrix *)
     && not (Ot.is_explicit_otlp Ot.Exporter_none)
     && Ot.is_explicit_otlp Ot.Gateway
     && not (Ot.is_explicit_otlp Ot.Statsig)
     && Ot.is_explicit_otlp http
     && Ot.is_explicit_otlp
          (Ot.Otlp_grpc
             {
               Ot.grpc_endpoint = "e";
               grpc_headers = [];
               grpc_tls = None;
             })
     (* effective defaults + overrides *)
     && Ot.effective_of_toml Ot.default_otel_config_toml
        = Ot.default_otel_config
     && Ot.default_otel_config.Ot.eff_environment = "dev"
     && Ot.default_otel_config.Ot.eff_metrics_exporter = Ot.Statsig
     && Ot.default_otel_config.Ot.eff_log_sse_deltas
     && (let eff = Ot.effective_of_toml full in
         eff.Ot.eff_environment = "prod"
         && eff.Ot.eff_tool_result.Ot.max_bytes = 4096L
         && not eff.Ot.eff_log_sse_deltas
         && eff.Ot.eff_exporter = http
         && eff.Ot.eff_span_attributes = [ ("b", "2"); ("a", "1") ])
     (* content-logging gates: opt-in AND explicit OTLP *)
     && Ot.agent_response_logging_enabled
          (Ot.effective_of_toml full)
     && not
          (Ot.agent_response_logging_enabled
             { Ot.default_otel_config with
               Ot.eff_log_agent_responses = true })
     && not
          (Ot.agent_response_logging_enabled
             { Ot.default_otel_config with
               Ot.eff_log_agent_responses = true;
               eff_exporter = Ot.Statsig })
     && Ot.guardian_assessment_logging_enabled
          { Ot.default_otel_config with
            Ot.eff_log_guardian_assessments = true;
            eff_exporter = Ot.Gateway }
     && not
          (Ot.guardian_assessment_logging_enabled
             { Ot.default_otel_config with
               Ot.eff_exporter = http })
     (* derived Debug: redacted headers, AbsolutePathBuf tuple,
        snake_case tls field names, NonZeroU64 inner *)
     && Ot.debug Ot.default_otel_config_toml
        = "OtelConfigToml { headers_helper: None, \
           headers_helper_refresh_interval_ms: None, tool_result: \
           None, log_sse_deltas: None, log_user_prompt: None, \
           log_agent_responses: None, log_guardian_assessments: \
           None, environment: None, exporter: None, \
           trace_exporter: None, metrics_exporter: None, \
           span_attributes: None, resource_attributes: None, \
           tracestate: None }"
     && Ot.debug full
        = "OtelConfigToml { headers_helper: Some(\"helper\"), \
           headers_helper_refresh_interval_ms: Some(60000), \
           tool_result: Some(ToolResultLogConfig { max_bytes: \
           4096 }), log_sse_deltas: Some(false), log_user_prompt: \
           Some(true), log_agent_responses: Some(true), \
           log_guardian_assessments: Some(false), environment: \
           Some(\"prod\"), exporter: Some(OtlpHttp { endpoint: \
           \"https://x/v1/logs\", headers: {\"alpha\": <redacted>, \
           \"zeta\": <redacted>}, protocol: Binary, tls: \
           Some(OtelTlsConfig { ca_certificate: \
           Some(AbsolutePathBuf(\"/tmp/ca.pem\")), \
           client_certificate: None, client_private_key: \
           Some(AbsolutePathBuf(\"/tmp/key.pem\")) }) }), \
           trace_exporter: Some(None), metrics_exporter: \
           Some(Statsig), span_attributes: Some({\"a\": \"1\", \
           \"b\": \"2\"}), resource_attributes: Some({}), \
           tracestate: Some({\"member\": {\"x\": \"1\", \"y\": \
           \"2\"}}) }"
     && Ot.debug_exporter Ot.Exporter_none = "None"
     && Ot.debug_exporter Ot.Gateway = "Gateway"
     && Ot.debug_exporter
          (Ot.Otlp_grpc
             {
               Ot.grpc_endpoint = "e";
               grpc_headers = [];
               grpc_tls = None;
             })
        = "OtlpGrpc { endpoint: \"e\", headers: {}, tls: None }"
     && Ot.debug_effective Ot.default_otel_config
        = "OtelConfig { headers_helper: None, \
           headers_helper_refresh_interval_ms: None, tool_result: \
           ToolResultLogConfig { max_bytes: 2048 }, \
           log_sse_deltas: true, log_user_prompt: false, \
           log_agent_responses: false, \
           log_guardian_assessments: false, environment: \"dev\", \
           exporter: None, trace_exporter: None, \
           metrics_exporter: Statsig, span_attributes: {}, \
           resource_attributes: {}, tracestate: {} }");

  check "round70 otel config wiring"
    (let err_path src =
       match T.parse src with
       | Ok v -> (
           match Ty.decode v with
           | Error e -> Some (e.Ty.path, e.Ty.message)
           | Ok _ -> None)
       | Error _ -> None
     in
     let unknown =
       "unknown variant `bogus`, expected one of `none`, `gateway`, \
        `statsig`, `otlp-http`, `otlp-grpc`"
     in
     err_path "otel=7\n"
     = Some
         ( [ "otel" ],
           "invalid type: integer `7`, expected struct OtelConfigToml" )
     (* bare struct-variant strings loaded silently before
        round 70 (fail-open) *)
     && err_path "[otel]\nexporter='otlp-http'\n"
        = Some
            ( [ "otel"; "exporter" ],
              "invalid type: unit variant, expected struct variant" )
     && err_path "[otel]\ntrace_exporter='otlp-grpc'\n"
        = Some
            ( [ "otel"; "trace_exporter" ],
              "invalid type: unit variant, expected struct variant" )
     && err_path "[otel]\nexporter='bogus'\n"
        = Some ([ "otel"; "exporter" ], unknown)
     && err_path "[otel]\nexporter=7\n"
        = Some
            ( [ "otel"; "exporter" ],
              "invalid type: integer `7`, expected enum \
               OtelExporterKind" )
     && err_path "[otel]\nexporter=true\n"
        = Some
            ( [ "otel"; "exporter" ],
              "invalid type: boolean `true`, expected enum \
               OtelExporterKind" )
     && err_path "[otel]\nexporter=[]\n"
        = Some
            ( [ "otel"; "exporter" ],
              "invalid type: sequence, expected enum OtelExporterKind" )
     && err_path "[otel]\nexporter=2026-01-02\n"
        = Some
            ( [ "otel"; "exporter" ],
              "unknown variant `2026-01-02`, expected one of `none`, \
               `gateway`, `statsig`, `otlp-http`, `otlp-grpc`" )
     (* map form of the unit variants: payload ignored *)
     && err_path "[otel]\nexporter={none=1}\n" = None
     && err_path "[otel]\nexporter={gateway={x=1}}\n" = None
     && err_path "[otel]\nexporter={}\n"
        = Some ([ "otel"; "exporter" ], "expected map with a single key")
     && err_path "[otel]\nexporter={none=1, gateway=2}\n"
        = Some ([ "otel"; "exporter" ], "expected map with a single key")
     && err_path "[otel]\nexporter={bogus=1}\n"
        = Some ([ "otel"; "exporter" ], unknown)
     && err_path "[otel]\nexporter={otlp-http='x'}\n"
        = Some
            ( [ "otel"; "exporter" ],
              "invalid type: string \"x\", expected struct variant \
               OtelExporterKind::OtlpHttp" )
     && err_path "[otel]\nexporter={otlp-grpc=7}\n"
        = Some
            ( [ "otel"; "exporter" ],
              "invalid type: integer `7`, expected struct variant \
               OtelExporterKind::OtlpGrpc" )
     (* protocol derive-enum wording, not unit-variant *)
     && err_path
          "[otel.exporter.otlp-http]\nendpoint='e'\nprotocol=7\n"
        = Some
            ( [ "otel"; "exporter"; "protocol" ],
              "invalid type: integer `7`, expected enum \
               OtelHttpProtocol" )
     && err_path
          "[otel.exporter.otlp-http]\nendpoint='e'\nprotocol='bogus'\n"
        = Some
            ( [ "otel"; "exporter"; "protocol" ],
              "unknown variant `bogus`, expected `binary` or `json`" )
     && err_path "[otel.exporter.otlp-http]\nprotocol='json'\n"
        = Some ([ "otel"; "exporter" ], "missing field `endpoint`")
     (* protocol inside otlp-grpc is unknown: ignored ill-typed *)
     && err_path
          "[otel.exporter.otlp-grpc]\nendpoint='e'\nprotocol=7\n"
        = None
     && err_path
          "[otel.exporter.otlp-grpc]\nendpoint='e'\nprotocol='bogus'\n"
        = None
     (* tls kebab renames; snake_case names are unknown keys *)
     && err_path
          "[otel.exporter.otlp-http]\nendpoint='e'\nprotocol='json'\n\
           [otel.exporter.otlp-http.tls]\nca_certificate=1.5\n"
        = None
     && err_path
          "[otel.exporter.otlp-http]\nendpoint='e'\nprotocol='json'\n\
           [otel.exporter.otlp-http.tls]\nca-certificate=1.5\n"
        = Some
            ( [ "otel"; "exporter"; "tls"; "ca-certificate" ],
              "invalid type: floating point `1.5`, expected path \
               string" )
     && err_path
          "[otel.exporter.otlp-grpc]\nendpoint='e'\n\
           [otel.exporter.otlp-grpc.tls]\nclient-private-key=true\n"
        = Some
            ( [ "otel"; "exporter"; "tls"; "client-private-key" ],
              "invalid type: boolean `true`, expected path string" )
     (* duplicate kebab tls field / duplicate exporter through
        Ty.decode (programmatic; TOML text rejects duplicate
        keys at parse) *)
     && (match
           Ty.decode
             (T.Table
                [
                  ( "otel",
                    T.Table
                      [
                        ( "exporter",
                          T.Table
                            [
                              ( "otlp-http",
                                T.Table
                                  [
                                    ("endpoint", T.String "e");
                                    ("protocol", T.String "json");
                                    ( "tls",
                                      T.Table
                                        [ ("ca-certificate",
                                           T.String "/tmp/a.pem");
                                          ("ca-certificate",
                                           T.Integer 7L) ] );
                                  ] );
                            ] );
                      ] );
                ])
         with
        | Error e ->
            e.Ty.path = [ "otel"; "exporter"; "tls" ]
            && e.Ty.message = "duplicate field `ca-certificate`"
        | Ok _ -> false)
     && (match
           Ty.decode
             (T.Table
                [
                  ( "otel",
                    T.Table
                      [ ("exporter", T.String "none");
                        ("exporter", T.Integer 7L) ] );
                ])
         with
        | Error e ->
            e.Ty.path = [ "otel" ]
            && e.Ty.message = "duplicate field `exporter`"
        | Ok _ -> false)
     (* remaining field arms keep their paths *)
     && err_path "[otel]\nheaders_helper_refresh_interval_ms=0\n"
        = Some
            ( [ "otel"; "headers_helper_refresh_interval_ms" ],
              "invalid value: integer `0`, expected a nonzero u64" )
     && err_path "[otel.tool_result]\nmax_bytes=-2\n"
        = Some
            ( [ "otel"; "tool_result"; "max_bytes" ],
              "invalid value: integer `-2`, expected usize" )
     && err_path
          "[otel.exporter.otlp-http]\nendpoint='e'\nprotocol='json'\n\
           [otel.exporter.otlp-http.headers]\nx=5\n"
        = Some
            ( [ "otel"; "exporter"; "headers"; "x" ],
              "invalid type: integer `5`, expected a string" )
     && err_path "[otel]\nspan_attributes={k=true}\n"
        = Some
            ( [ "otel"; "span_attributes"; "k" ],
              "invalid type: boolean `true`, expected a string" )
     && err_path "[otel.tracestate.member]\nk=true\n"
        = Some
            ( [ "otel"; "tracestate"; "member"; "k" ],
              "invalid type: boolean `true`, expected a string" )
     && err_path
          "[otel]\nheaders_helper='helper'\nenvironment='prod'\n\
           exporter={otlp-http={endpoint='https://x/v1/logs', \
           protocol='binary', headers={Authorization='Bearer t'}, \
           tls={'ca-certificate'='/tmp/ca.pem'}}}\n\
           trace_exporter='none'\nmetrics_exporter='statsig'\n"
        = None);


  check "round71 memories config typed serde decode"
    (let module Mem = Codex_config.Codex_config_memories_config_toml in
     let decode src =
       match T.parse src with
       | Ok v -> Mem.decode v
       | Error e -> Error e.message
     in
     let err src msg = decode src = Error msg in
     let unknown v =
       "unknown variant `" ^ v ^ "`, expected `v1` or `v2`"
     in
     decode "" = Ok Mem.default_memories_toml
     && Mem.default_memories_toml.Mem.mt_version = None
     && Mem.default_memories_toml.Mem.mt_use_memories = None
     && Mem.default_memories_toml.Mem.mt_extract_model = None
     (* full document: every field, round trip *)
     && (match
           decode
             "version='v2'\ndual_write=true\n\
              disable_on_external_context=true\n\
              generate_memories=false\nuse_memories=false\n\
              dedicated_tools=true\n\
              max_raw_memories_for_consolidation=512\n\
              max_unused_days=45\nmax_rollout_age_days=20\n\
              max_rollouts_per_startup=4\nmin_rollout_idle_hours=12\n\
              min_rate_limit_remaining_percent=50\n\
              extract_model='extract-x'\n\
              consolidation_model='consolidate-y'\n\
              consolidation_service_tier='flex'\n"
         with
        | Ok c ->
            c.Mem.mt_version = Some Mem.V2
            && c.Mem.mt_dual_write = Some true
            && c.Mem.mt_disable_on_external_context = Some true
            && c.Mem.mt_generate_memories = Some false
            && c.Mem.mt_use_memories = Some false
            && c.Mem.mt_dedicated_tools = Some true
            && c.Mem.mt_max_raw_memories_for_consolidation = Some 512L
            && c.Mem.mt_max_unused_days = Some 45L
            && c.Mem.mt_max_rollout_age_days = Some 20L
            && c.Mem.mt_max_rollouts_per_startup = Some 4L
            && c.Mem.mt_min_rollout_idle_hours = Some 12L
            && c.Mem.mt_min_rate_limit_remaining_percent = Some 50L
            && c.Mem.mt_extract_model = Some "extract-x"
            && c.Mem.mt_consolidation_model = Some "consolidate-y"
            && c.Mem.mt_consolidation_service_tier = Some "flex"
            && Mem.decode (Mem.encode c) = Ok c
        | Error _ -> false)
     (* MemoryVersion derive-enum wording *)
     && decode "version='v1'\n"
        = Ok { Mem.default_memories_toml with Mem.mt_version = Some Mem.V1 }
     && err "version='v3'\n" (unknown "v3")
     && err "version='V2'\n" (unknown "V2")
     && err "version=''\n" (unknown "")
     && err "version=2026-01-02\n" (unknown "2026-01-02")
     && err "version=2\n"
          "invalid type: integer `2`, expected enum MemoryVersion"
     && err "version=true\n"
          "invalid type: boolean `true`, expected enum MemoryVersion"
     && err "version=[]\n"
          "invalid type: sequence, expected enum MemoryVersion"
     && err "version=1.5\n"
          "invalid type: floating point `1.5`, expected enum \
           MemoryVersion"
     && err "version={}\n" "invalid type: map, expected enum MemoryVersion"
     (* alias decodes into the canonical field *)
     && decode "no_memories_if_mcp_or_web_search=true\n"
        = Ok
            { Mem.default_memories_toml with
              Mem.mt_disable_on_external_context = Some true }
     && err "no_memories_if_mcp_or_web_search='yes'\n"
          "invalid type: string \"yes\", expected a boolean"
     (* alias + canonical either order, alias twice: duplicate
        naming the canonical field, before the second value *)
     && err
          "no_memories_if_mcp_or_web_search=true\n\
           disable_on_external_context=7\n"
          "duplicate field `disable_on_external_context`"
     && err
          "disable_on_external_context=false\n\
           no_memories_if_mcp_or_web_search=7\n"
          "duplicate field `disable_on_external_context`"
     && Mem.decode
          (T.Table
             [ ("no_memories_if_mcp_or_web_search", T.Boolean true);
               ("no_memories_if_mcp_or_web_search", T.Integer 7L) ])
        = Error "duplicate field `disable_on_external_context`"
     && Mem.decode
          (T.Table
             [ ("dual_write", T.Boolean true);
               ("dual_write", T.Integer 7L) ])
        = Error "duplicate field `dual_write`"
     && Mem.decode
          (T.Table
             [ ("dual_write", T.Integer 7L);
               ("dual_write", T.Boolean true) ])
        = Error "invalid type: integer `7`, expected a boolean"
     (* unknown keys ignored repeated / ill-typed *)
     && decode "bogus=7\nbogus2={x=[1,true]}\nuse_memories=true\n"
        = Ok
            { Mem.default_memories_toml with
              Mem.mt_use_memories = Some true }
     && Mem.decode
          (T.Table
             [ ("bogus", T.Integer 7L); ("bogus", T.String "x");
               ("dual_write", T.Boolean true) ])
        = Ok
            { Mem.default_memories_toml with
              Mem.mt_dual_write = Some true }
     (* boolean fields are not coerced *)
     && err "dual_write='true'\n"
          "invalid type: string \"true\", expected a boolean"
     && err "generate_memories=1\n"
          "invalid type: integer `1`, expected a boolean"
     && err "use_memories=0\n"
          "invalid type: integer `0`, expected a boolean"
     && err "dedicated_tools=[]\n"
          "invalid type: sequence, expected a boolean"
     (* usize fields: negative is invalid-value, zero and
        over-clamp values decode (clamping is effective-only) *)
     && err "max_raw_memories_for_consolidation=-1\n"
          "invalid value: integer `-1`, expected usize"
     && err "max_rollouts_per_startup=-2\n"
          "invalid value: integer `-2`, expected usize"
     && err "max_rollouts_per_startup='4'\n"
          "invalid type: string \"4\", expected usize"
     && err "max_raw_memories_for_consolidation=1.5\n"
          "invalid type: floating point `1.5`, expected usize"
     && decode "max_raw_memories_for_consolidation=0\n\
                max_rollouts_per_startup=999999\n"
        = Ok
            { Mem.default_memories_toml with
              Mem.mt_max_raw_memories_for_consolidation = Some 0L;
              mt_max_rollouts_per_startup = Some 999999L }
     (* i64 fields: negatives and extremes decode, float and
        string do not coerce *)
     && decode "max_unused_days=-5\nmax_rollout_age_days=9223372036854775807\n\
                min_rollout_idle_hours=-9223372036854775808\n\
                min_rate_limit_remaining_percent=101\n"
        = Ok
            { Mem.default_memories_toml with
              Mem.mt_max_unused_days = Some (-5L);
              mt_max_rollout_age_days = Some 9223372036854775807L;
              mt_min_rollout_idle_hours = Some (-9223372036854775808L);
              mt_min_rate_limit_remaining_percent = Some 101L }
     && err "max_unused_days=1.5\n"
          "invalid type: floating point `1.5`, expected i64"
     && err "min_rollout_idle_hours='6'\n"
          "invalid type: string \"6\", expected i64"
     && err "min_rate_limit_remaining_percent=true\n"
          "invalid type: boolean `true`, expected i64"
     (* string fields: datetime spelling decodes, others do not *)
     && decode "extract_model=2026-01-02\n"
        = Ok
            { Mem.default_memories_toml with
              Mem.mt_extract_model = Some "2026-01-02" }
     && err "consolidation_model=7\n"
          "invalid type: integer `7`, expected a string"
     && err "consolidation_service_tier=false\n"
          "invalid type: boolean `false`, expected a string"
     (* document-order first error, both directions *)
     && err "version='v3'\ndual_write='x'\n" (unknown "v3")
     && err "dual_write='x'\nversion='v3'\n"
          "invalid type: string \"x\", expected a boolean"
     (* non-table shapes *)
     && Mem.decode (T.Integer 7L)
        = Error "invalid type: integer `7`, expected struct MemoriesToml"
     && Mem.decode (T.String "x")
        = Error
            "invalid type: string \"x\", expected struct MemoriesToml"
     && Mem.decode (T.Array [])
        = Error "invalid type: sequence, expected struct MemoriesToml"
     && Mem.decode (T.Boolean true)
        = Error "invalid type: boolean `true`, expected struct \
                 MemoriesToml");

  check "round71 memories encode debug effective"
    (let module Mem = Codex_config.Codex_config_memories_config_toml in
     let full =
       {
         Mem.mt_version = Some Mem.V2;
         mt_dual_write = Some true;
         mt_disable_on_external_context = Some true;
         mt_generate_memories = Some false;
         mt_use_memories = Some false;
         mt_dedicated_tools = Some true;
         mt_max_raw_memories_for_consolidation = Some 512L;
         mt_max_unused_days = Some 45L;
         mt_max_rollout_age_days = Some 20L;
         mt_max_rollouts_per_startup = Some 4L;
         mt_min_rollout_idle_hours = Some 12L;
         mt_min_rate_limit_remaining_percent = Some 50L;
         mt_extract_model = Some "extract-x";
         mt_consolidation_model = Some "consolidate-y";
         mt_consolidation_service_tier = Some "flex";
       }
     in
     let eff toml = Mem.effective_of_toml toml in
     let tier value =
       (eff
          { Mem.default_memories_toml with
            Mem.mt_consolidation_service_tier = value })
         .Mem.mc_consolidation_service_tier
     in
     (* MemoryVersion surface *)
     Mem.default_memory_version = Mem.V1
     && Mem.memory_version_to_string Mem.V1 = "v1"
     && Mem.memory_version_to_string Mem.V2 = "v2"
     && Mem.memory_version_of_string "v1" = Some Mem.V1
     && Mem.memory_version_of_string "v2" = Some Mem.V2
     && Mem.memory_version_of_string "V1" = None
     && Mem.memory_version_directory_name Mem.V1 = "memories"
     && Mem.memory_version_directory_name Mem.V2 = "memories_v2"
     (* encode: all-None empty, declaration order, canonical
        alias key, no clamping on encode *)
     && Mem.encode Mem.default_memories_toml = T.Table []
     && Mem.encode full
        = T.Table
            [
              ("version", T.String "v2");
              ("dual_write", T.Boolean true);
              ("disable_on_external_context", T.Boolean true);
              ("generate_memories", T.Boolean false);
              ("use_memories", T.Boolean false);
              ("dedicated_tools", T.Boolean true);
              ("max_raw_memories_for_consolidation", T.Integer 512L);
              ("max_unused_days", T.Integer 45L);
              ("max_rollout_age_days", T.Integer 20L);
              ("max_rollouts_per_startup", T.Integer 4L);
              ("min_rollout_idle_hours", T.Integer 12L);
              ("min_rate_limit_remaining_percent", T.Integer 50L);
              ("extract_model", T.String "extract-x");
              ("consolidation_model", T.String "consolidate-y");
              ("consolidation_service_tier", T.String "flex");
            ]
     && Mem.encode
          { Mem.default_memories_toml with
            Mem.mt_max_raw_memories_for_consolidation = Some 0L;
            mt_max_unused_days = Some (-5L) }
        = T.Table
            [
              ("max_raw_memories_for_consolidation", T.Integer 0L);
              ("max_unused_days", T.Integer (-5L));
            ]
     (* MemoriesConfig Serialize: everything materializes,
        models skip when None *)
     && Mem.encode_config Mem.default_memories_config
        = T.Table
            [
              ("version", T.String "v1");
              ("dual_write", T.Boolean false);
              ("disable_on_external_context", T.Boolean false);
              ("generate_memories", T.Boolean true);
              ("use_memories", T.Boolean true);
              ("dedicated_tools", T.Boolean false);
              ("max_raw_memories_for_consolidation", T.Integer 256L);
              ("max_unused_days", T.Integer 30L);
              ("max_rollout_age_days", T.Integer 10L);
              ("max_rollouts_per_startup", T.Integer 2L);
              ("min_rollout_idle_hours", T.Integer 6L);
              ("min_rate_limit_remaining_percent", T.Integer 25L);
              ("consolidation_service_tier", T.String "default");
            ]
     && Mem.encode_config (eff full)
        = T.Table
            [
              ("version", T.String "v2");
              ("dual_write", T.Boolean true);
              ("disable_on_external_context", T.Boolean true);
              ("generate_memories", T.Boolean false);
              ("use_memories", T.Boolean false);
              ("dedicated_tools", T.Boolean true);
              ("max_raw_memories_for_consolidation", T.Integer 512L);
              ("max_unused_days", T.Integer 45L);
              ("max_rollout_age_days", T.Integer 20L);
              ("max_rollouts_per_startup", T.Integer 4L);
              ("min_rollout_idle_hours", T.Integer 12L);
              ("min_rate_limit_remaining_percent", T.Integer 50L);
              ("extract_model", T.String "extract-x");
              ("consolidation_model", T.String "consolidate-y");
              ("consolidation_service_tier", T.String "flex");
            ]
     (* derived Debug *)
     && Mem.debug Mem.default_memories_toml
        = "MemoriesToml { version: None, dual_write: None, \
           disable_on_external_context: None, generate_memories: \
           None, use_memories: None, dedicated_tools: None, \
           max_raw_memories_for_consolidation: None, \
           max_unused_days: None, max_rollout_age_days: None, \
           max_rollouts_per_startup: None, min_rollout_idle_hours: \
           None, min_rate_limit_remaining_percent: None, \
           extract_model: None, consolidation_model: None, \
           consolidation_service_tier: None }"
     && Mem.debug full
        = "MemoriesToml { version: Some(V2), dual_write: Some(true), \
           disable_on_external_context: Some(true), \
           generate_memories: Some(false), use_memories: \
           Some(false), dedicated_tools: Some(true), \
           max_raw_memories_for_consolidation: Some(512), \
           max_unused_days: Some(45), max_rollout_age_days: \
           Some(20), max_rollouts_per_startup: Some(4), \
           min_rollout_idle_hours: Some(12), \
           min_rate_limit_remaining_percent: Some(50), \
           extract_model: Some(\"extract-x\"), consolidation_model: \
           Some(\"consolidate-y\"), consolidation_service_tier: \
           Some(\"flex\") }"
     && Mem.debug_config Mem.default_memories_config
        = "MemoriesConfig { version: V1, dual_write: false, \
           disable_on_external_context: false, generate_memories: \
           true, use_memories: true, dedicated_tools: false, \
           max_raw_memories_for_consolidation: 256, max_unused_days: \
           30, max_rollout_age_days: 10, max_rollouts_per_startup: \
           2, min_rollout_idle_hours: 6, \
           min_rate_limit_remaining_percent: 25, extract_model: \
           None, consolidation_model: None, \
           consolidation_service_tier: \"default\" }"
     (* effective defaults and full override *)
     && eff Mem.default_memories_toml = Mem.default_memories_config
     && eff full
        = {
            Mem.mc_version = Mem.V2;
            mc_dual_write = true;
            mc_disable_on_external_context = true;
            mc_generate_memories = false;
            mc_use_memories = false;
            mc_dedicated_tools = true;
            mc_max_raw_memories_for_consolidation = 512L;
            mc_max_unused_days = 45L;
            mc_max_rollout_age_days = 20L;
            mc_max_rollouts_per_startup = 4L;
            mc_min_rollout_idle_hours = 12L;
            mc_min_rate_limit_remaining_percent = 50L;
            mc_extract_model = Some "extract-x";
            mc_consolidation_model = Some "consolidate-y";
            mc_consolidation_service_tier = "flex";
          }
     (* version selects the pipeline, other defaults stay
        (upstream types_tests) *)
     && eff
          { Mem.default_memories_toml with Mem.mt_version = Some Mem.V2 }
        = { Mem.default_memories_config with Mem.mc_version = Mem.V2 }
     (* clamps: low, high and both boundaries per field *)
     && (eff
           { Mem.default_memories_toml with
             Mem.mt_max_raw_memories_for_consolidation = Some 0L })
          .Mem.mc_max_raw_memories_for_consolidation
        = 1L
     && (eff
           { Mem.default_memories_toml with
             Mem.mt_max_raw_memories_for_consolidation = Some 4097L })
          .Mem.mc_max_raw_memories_for_consolidation
        = 4096L
     && (eff
           { Mem.default_memories_toml with
             Mem.mt_max_raw_memories_for_consolidation = Some 4096L })
          .Mem.mc_max_raw_memories_for_consolidation
        = 4096L
     && (eff
           { Mem.default_memories_toml with
             Mem.mt_max_unused_days = Some (-1L) })
          .Mem.mc_max_unused_days
        = 0L
     && (eff
           { Mem.default_memories_toml with
             Mem.mt_max_unused_days = Some 366L })
          .Mem.mc_max_unused_days
        = 365L
     && (eff
           { Mem.default_memories_toml with
             Mem.mt_max_unused_days = Some 365L })
          .Mem.mc_max_unused_days
        = 365L
     && (eff
           { Mem.default_memories_toml with
             Mem.mt_max_rollout_age_days = Some (-1L) })
          .Mem.mc_max_rollout_age_days
        = 0L
     && (eff
           { Mem.default_memories_toml with
             Mem.mt_max_rollout_age_days = Some 91L })
          .Mem.mc_max_rollout_age_days
        = 90L
     && (eff
           { Mem.default_memories_toml with
             Mem.mt_max_rollout_age_days = Some 90L })
          .Mem.mc_max_rollout_age_days
        = 90L
     && (eff
           { Mem.default_memories_toml with
             Mem.mt_max_rollouts_per_startup = Some 0L })
          .Mem.mc_max_rollouts_per_startup
        = 1L
     && (eff
           { Mem.default_memories_toml with
             Mem.mt_max_rollouts_per_startup = Some 129L })
          .Mem.mc_max_rollouts_per_startup
        = 128L
     && (eff
           { Mem.default_memories_toml with
             Mem.mt_max_rollouts_per_startup = Some 128L })
          .Mem.mc_max_rollouts_per_startup
        = 128L
     && (eff
           { Mem.default_memories_toml with
             Mem.mt_min_rollout_idle_hours = Some 0L })
          .Mem.mc_min_rollout_idle_hours
        = 1L
     && (eff
           { Mem.default_memories_toml with
             Mem.mt_min_rollout_idle_hours = Some 49L })
          .Mem.mc_min_rollout_idle_hours
        = 48L
     && (eff
           { Mem.default_memories_toml with
             Mem.mt_min_rollout_idle_hours = Some 1L })
          .Mem.mc_min_rollout_idle_hours
        = 1L
     && (eff
           { Mem.default_memories_toml with
             Mem.mt_min_rate_limit_remaining_percent = Some (-1L) })
          .Mem.mc_min_rate_limit_remaining_percent
        = 0L
     && (eff
           { Mem.default_memories_toml with
             Mem.mt_min_rate_limit_remaining_percent = Some 101L })
          .Mem.mc_min_rate_limit_remaining_percent
        = 100L
     && (eff
           { Mem.default_memories_toml with
             Mem.mt_min_rate_limit_remaining_percent = Some 100L })
          .Mem.mc_min_rate_limit_remaining_percent
        = 100L
     (* service-tier normalization matrix *)
     && tier None = "default"
     && tier (Some "fast") = "priority"
     && tier (Some "priority") = "priority"
     && tier (Some "flex") = "flex"
     && tier (Some "default") = "default"
     && tier (Some "Fast") = "Fast"
     && tier (Some "") = ""
     && tier (Some "custom-tier") = "custom-tier");

  check "round71 memories config wiring"
    (let err_path src =
       match T.parse src with
       | Ok v -> (
           match Ty.decode v with
           | Error e -> Some (e.Ty.path, e.Ty.message)
           | Ok _ -> None)
       | Error _ -> None
     in
     err_path "memories=7\n"
     = Some
         ( [ "memories" ],
           "invalid type: integer `7`, expected struct MemoriesToml" )
     (* version derive-enum wording through Ty.decode (was the
        unit-variant wording before round 71) *)
     && err_path "[memories]\nversion=2\n"
        = Some
            ( [ "memories"; "version" ],
              "invalid type: integer `2`, expected enum MemoryVersion" )
     && err_path "[memories]\nversion=true\n"
        = Some
            ( [ "memories"; "version" ],
              "invalid type: boolean `true`, expected enum \
               MemoryVersion" )
     && err_path "[memories]\nversion=[]\n"
        = Some
            ( [ "memories"; "version" ],
              "invalid type: sequence, expected enum MemoryVersion" )
     && err_path "[memories]\nversion=2026-01-02\n"
        = Some
            ( [ "memories"; "version" ],
              "unknown variant `2026-01-02`, expected `v1` or `v2`" )
     && err_path "[memories]\nversion='v3'\n"
        = Some
            ( [ "memories"; "version" ],
              "unknown variant `v3`, expected `v1` or `v2`" )
     && err_path "[memories]\nversion='v2'\ndual_write=true\n" = None
     (* alias ill-typed reports the canonical path; alias +
        canonical is a duplicate at the memories path *)
     && err_path "[memories]\nno_memories_if_mcp_or_web_search='yes'\n"
        = Some
            ( [ "memories"; "disable_on_external_context" ],
              "invalid type: string \"yes\", expected a boolean" )
     && err_path
          "[memories]\nno_memories_if_mcp_or_web_search=true\n\
           disable_on_external_context=false\n"
        = Some
            ( [ "memories" ],
              "duplicate field `disable_on_external_context`" )
     && err_path "[memories]\nno_memories_if_mcp_or_web_search=true\n"
        = None
     (* remaining field arms keep their paths *)
     && err_path "[memories]\nmax_rollouts_per_startup=-1\n"
        = Some
            ( [ "memories"; "max_rollouts_per_startup" ],
              "invalid value: integer `-1`, expected usize" )
     && err_path "[memories]\nmax_unused_days=1.5\n"
        = Some
            ( [ "memories"; "max_unused_days" ],
              "invalid type: floating point `1.5`, expected i64" )
     && err_path "[memories]\nextract_model=7\n"
        = Some
            ( [ "memories"; "extract_model" ],
              "invalid type: integer `7`, expected a string" )
     && err_path "[memories]\nuse_memories='yes'\n"
        = Some
            ( [ "memories"; "use_memories" ],
              "invalid type: string \"yes\", expected a boolean" )
     (* unknown keys ignored; duplicate known field through
        Ty.decode (programmatic) *)
     && err_path "[memories]\nbogus=7\nversion='v1'\n" = None
     && (match
           Ty.decode
             (T.Table
                [
                  ( "memories",
                    T.Table
                      [ ("version", T.String "v2");
                        ("version", T.Integer 7L) ] );
                ])
         with
        | Error e ->
            e.Ty.path = [ "memories" ]
            && e.Ty.message = "duplicate field `version`"
        | Ok _ -> false)
     && err_path
          "[memories]\nversion='v2'\ndual_write=true\n\
           generate_memories=false\nuse_memories=false\n\
           max_raw_memories_for_consolidation=0\n\
           min_rate_limit_remaining_percent=101\n\
           consolidation_service_tier='fast'\n"
        = None);

  check "round72 history analytics feedback tool suggest decode"
    (let module H = Codex_config.Codex_config_history_tool_suggest_toml in
     let parse src =
       match T.parse src with Ok v -> v | Error _ -> T.Table []
     in
     let hist src = H.decode_history (parse src) in
     let herr src msg = hist src = Error msg in
     let ts src = H.decode_tool_suggest_config (parse src) in
     let terr src msg = ts src = Error msg in
     let hunknown v =
       "unknown variant `" ^ v ^ "`, expected `save-all` or `none`"
     in
     let tunknown v =
       "unknown variant `" ^ v ^ "`, expected `connector` or `plugin`"
     in
     (* empty / derived-Default decode for the whole cluster *)
     hist "" = Ok H.default_history
     && H.default_history.H.h_persistence = H.Save_all
     && H.default_history.H.h_max_bytes = None
     && H.default_history_persistence = H.Save_all
     && H.decode_analytics_config (parse "")
        = Ok H.default_analytics_config
     && H.default_analytics_config.H.an_enabled = None
     && H.decode_feedback_config (parse "") = Ok H.default_feedback_config
     && H.default_feedback_config.H.fb_enabled = None
     && ts "" = Ok H.default_tool_suggest_config
     && H.default_tool_suggest_config.H.tsc_discoverables = []
     && H.default_tool_suggest_config.H.tsc_disabled_tools = []
     (* full documents + round trips *)
     && hist "persistence='none'\nmax_bytes=4096\n"
        = Ok { H.h_persistence = H.Persistence_none; h_max_bytes = Some 4096L }
     && hist "persistence='save-all'\n"
        = Ok { H.default_history with H.h_persistence = H.Save_all }
     && hist "max_bytes=0\n"
        = Ok { H.default_history with H.h_max_bytes = Some 0L }
     && H.decode_analytics_config (parse "enabled=false\n")
        = Ok { H.an_enabled = Some false }
     && H.decode_feedback_config (parse "enabled=true\n")
        = Ok { H.fb_enabled = Some true }
     && (match
           ts
             "[[discoverables]]\ntype='connector'\nid='calendar'\n\
              [[discoverables]]\ntype='plugin'\nid='slack@curated'\n\
              [[disabled_tools]]\ntype='plugin'\nid='linear'\n"
         with
        | Ok c ->
            c.H.tsc_discoverables
            = [
                { H.tsd_kind = H.Connector; tsd_id = "calendar" };
                { H.tsd_kind = H.Plugin; tsd_id = "slack@curated" };
              ]
            && c.H.tsc_disabled_tools
               = [ { H.tsdt_kind = H.Plugin; tsdt_id = "linear" } ]
            && H.decode_tool_suggest_config (H.encode_tool_suggest_config c)
               = Ok c
        | Error _ -> false)
     (* HistoryPersistence derive-enum wording *)
     && herr "persistence='bogus'\n" (hunknown "bogus")
     && herr "persistence='SaveAll'\n" (hunknown "SaveAll")
     && herr "persistence='save_all'\n" (hunknown "save_all")
     && herr "persistence=''\n" (hunknown "")
     && herr "persistence=2026-01-02\n" (hunknown "2026-01-02")
     && herr "persistence=2\n"
          "invalid type: integer `2`, expected enum HistoryPersistence"
     && herr "persistence=true\n"
          "invalid type: boolean `true`, expected enum HistoryPersistence"
     && herr "persistence=[]\n"
          "invalid type: sequence, expected enum HistoryPersistence"
     && herr "persistence=1.5\n"
          "invalid type: floating point `1.5`, expected enum \
           HistoryPersistence"
     && herr "persistence={}\n"
          "invalid type: map, expected enum HistoryPersistence"
     (* max_bytes usize arms *)
     && herr "max_bytes=-1\n" "invalid value: integer `-1`, expected usize"
     && herr "max_bytes='4096'\n"
          "invalid type: string \"4096\", expected usize"
     && herr "max_bytes=1.5\n"
          "invalid type: floating point `1.5`, expected usize"
     && herr "max_bytes=true\n" "invalid type: boolean `true`, expected usize"
     && hist "max_bytes=9223372036854775807\n"
        = Ok
            { H.default_history with
              H.h_max_bytes = Some 9223372036854775807L }
     (* analytics / feedback boolean not coerced *)
     && H.decode_analytics_config (parse "enabled='false'\n")
        = Error "invalid type: string \"false\", expected a boolean"
     && H.decode_analytics_config (parse "enabled=0\n")
        = Error "invalid type: integer `0`, expected a boolean"
     && H.decode_feedback_config (parse "enabled=[]\n")
        = Error "invalid type: sequence, expected a boolean"
     && H.decode_feedback_config (parse "enabled=1\n")
        = Error "invalid type: integer `1`, expected a boolean"
     (* unknown keys ignored repeated / ill-typed at every level,
        incl. the Rust field name kind *)
     && hist "bogus=7\nbogus2={x=[1,true]}\npersistence='none'\n"
        = Ok { H.default_history with H.h_persistence = H.Persistence_none }
     && H.decode_history
          (T.Table
             [ ("bogus", T.Integer 7L); ("bogus", T.String "x");
               ("max_bytes", T.Integer 3L) ])
        = Ok { H.default_history with H.h_max_bytes = Some 3L }
     && H.decode_analytics_config (parse "bogus='x'\nenabled=true\n")
        = Ok { H.an_enabled = Some true }
     && ts "bogus=7\n[[discoverables]]\nkind=7\ntype='plugin'\nid='a'\n"
        = Ok
            { H.default_tool_suggest_config with
              H.tsc_discoverables =
                [ { H.tsd_kind = H.Plugin; tsd_id = "a" } ] }
     && terr "[[discoverables]]\nkind='plugin'\nid='a'\n"
          "missing field `type`"
     (* duplicate known field before its second value decodes;
        ill-typed first sighting errors first *)
     && H.decode_history
          (T.Table
             [ ("persistence", T.String "none");
               ("persistence", T.Integer 7L) ])
        = Error "duplicate field `persistence`"
     && H.decode_history
          (T.Table
             [ ("max_bytes", T.Integer 1L); ("max_bytes", T.String "x") ])
        = Error "duplicate field `max_bytes`"
     && H.decode_history
          (T.Table
             [ ("persistence", T.Integer 7L);
               ("persistence", T.String "none") ])
        = Error
            "invalid type: integer `7`, expected enum HistoryPersistence"
     && H.decode_analytics_config
          (T.Table [ ("enabled", T.Boolean true); ("enabled", T.Integer 7L) ])
        = Error "duplicate field `enabled`"
     && H.decode_feedback_config
          (T.Table [ ("enabled", T.Integer 7L); ("enabled", T.Boolean true) ])
        = Error "invalid type: integer `7`, expected a boolean"
     && H.decode_tool_suggest_config
          (T.Table
             [ ("discoverables", T.Array []); ("discoverables", T.Integer 7L) ])
        = Error "duplicate field `discoverables`"
     && H.decode_disabled_tool
          (T.Table
             [ ("type", T.String "plugin"); ("type", T.Integer 7L);
               ("id", T.String "a") ])
        = Error "duplicate field `type`"
     && H.decode_discoverable
          (T.Table
             [ ("id", T.String "a"); ("id", T.Integer 7L);
               ("type", T.String "plugin") ])
        = Error "duplicate field `id`"
     (* ToolSuggestDiscoverableType derive-enum wording *)
     && terr "[[discoverables]]\ntype='bogus'\nid='a'\n" (tunknown "bogus")
     && terr "[[discoverables]]\ntype='Connector'\nid='a'\n"
          (tunknown "Connector")
     && terr "[[disabled_tools]]\ntype=''\nid='a'\n" (tunknown "")
     && terr "[[discoverables]]\ntype=2026-01-02\nid='a'\n"
          (tunknown "2026-01-02")
     && terr "[[discoverables]]\ntype=2\nid='a'\n"
          "invalid type: integer `2`, expected enum \
           ToolSuggestDiscoverableType"
     && terr "[[disabled_tools]]\ntype=true\nid='a'\n"
          "invalid type: boolean `true`, expected enum \
           ToolSuggestDiscoverableType"
     && terr "[[discoverables]]\ntype=[]\nid='a'\n"
          "invalid type: sequence, expected enum \
           ToolSuggestDiscoverableType"
     && terr "[[discoverables]]\ntype={}\nid='a'\n"
          "invalid type: map, expected enum ToolSuggestDiscoverableType"
     (* id string arms; datetime spelling decodes *)
     && ts "[[discoverables]]\ntype='plugin'\nid=2026-01-02\n"
        = Ok
            { H.default_tool_suggest_config with
              H.tsc_discoverables =
                [ { H.tsd_kind = H.Plugin; tsd_id = "2026-01-02" } ] }
     && terr "[[discoverables]]\ntype='plugin'\nid=7\n"
          "invalid type: integer `7`, expected a string"
     && terr "[[disabled_tools]]\ntype='plugin'\nid=false\n"
          "invalid type: boolean `false`, expected a string"
     && ts "[[disabled_tools]]\ntype='connector'\nid=''\n"
        = Ok
            { H.default_tool_suggest_config with
              H.tsc_disabled_tools =
                [ { H.tsdt_kind = H.Connector; tsdt_id = "" } ] }
     (* required fields: missing order, present error beats missing *)
     && terr "[[discoverables]]\nid='a'\n" "missing field `type`"
     && terr "[[discoverables]]\ntype='plugin'\n" "missing field `id`"
     && terr "[[discoverables]]\nbogus=1\n" "missing field `type`"
     && terr "[[disabled_tools]]\nbogus=1\n" "missing field `type`"
     && terr "[[discoverables]]\nid=7\n"
          "invalid type: integer `7`, expected a string"
     && terr "[[discoverables]]\ntype='bogus'\n" (tunknown "bogus")
     (* container shapes *)
     && terr "discoverables=7\n" "invalid type: integer `7`, expected a sequence"
     && terr "disabled_tools='x'\n"
          "invalid type: string \"x\", expected a sequence"
     && terr "discoverables=[7]\n"
          "invalid type: integer `7`, expected struct \
           ToolSuggestDiscoverable"
     && terr "disabled_tools=['x']\n"
          "invalid type: string \"x\", expected struct \
           ToolSuggestDisabledTool"
     && terr "discoverables=[[]]\n"
          "invalid type: sequence, expected struct ToolSuggestDiscoverable"
     && ts "discoverables=[]\ndisabled_tools=[]\n"
        = Ok H.default_tool_suggest_config
     (* document-order first error, both directions *)
     && herr "persistence='bogus'\nmax_bytes=-1\n" (hunknown "bogus")
     && herr "max_bytes=-1\npersistence='bogus'\n"
          "invalid value: integer `-1`, expected usize"
     && terr
          "[[discoverables]]\ntype='bogus'\nid='a'\n\
           [[disabled_tools]]\ntype='plugin'\nid=7\n"
          (tunknown "bogus")
     && terr
          "[[disabled_tools]]\ntype='plugin'\nid=7\n\
           [[discoverables]]\ntype='bogus'\nid='a'\n"
          "invalid type: integer `7`, expected a string"
     (* non-table struct wording *)
     && H.decode_history (T.Integer 7L)
        = Error "invalid type: integer `7`, expected struct History"
     && H.decode_analytics_config (T.String "x")
        = Error
            "invalid type: string \"x\", expected struct AnalyticsConfigToml"
     && H.decode_feedback_config (T.Array [])
        = Error "invalid type: sequence, expected struct FeedbackConfigToml"
     && H.decode_tool_suggest_config (T.Boolean true)
        = Error
            "invalid type: boolean `true`, expected struct ToolSuggestConfig");

  check "round72 history tool suggest encode debug normalized"
    (let module H = Codex_config.Codex_config_history_tool_suggest_toml in
     (* Serialize shapes *)
     H.encode_history H.default_history
     = T.Table [ ("persistence", T.String "save-all") ]
     && H.encode_history
          { H.h_persistence = H.Persistence_none; h_max_bytes = Some 12L }
        = T.Table
            [ ("persistence", T.String "none"); ("max_bytes", T.Integer 12L) ]
     && H.encode_analytics_config H.default_analytics_config = T.Table []
     && H.encode_analytics_config { H.an_enabled = Some false }
        = T.Table [ ("enabled", T.Boolean false) ]
     && H.encode_feedback_config H.default_feedback_config = T.Table []
     && H.encode_feedback_config { H.fb_enabled = Some true }
        = T.Table [ ("enabled", T.Boolean true) ]
     && H.encode_tool_suggest_config H.default_tool_suggest_config
        = T.Table [ ("discoverables", T.Array []); ("disabled_tools", T.Array []) ]
     && H.encode_discoverable { H.tsd_kind = H.Connector; tsd_id = "cal" }
        = T.Table [ ("type", T.String "connector"); ("id", T.String "cal") ]
     && H.encode_disabled_tool { H.tsdt_kind = H.Plugin; tsdt_id = "lin" }
        = T.Table [ ("type", T.String "plugin"); ("id", T.String "lin") ]
     && H.decode_history
          (H.encode_history
             { H.h_persistence = H.Persistence_none; h_max_bytes = Some 1L })
        = Ok { H.h_persistence = H.Persistence_none; h_max_bytes = Some 1L }
     && H.decode_analytics_config
          (H.encode_analytics_config { H.an_enabled = Some true })
        = Ok { H.an_enabled = Some true }
     (* enum string / debug surfaces *)
     && H.history_persistence_to_string H.Save_all = "save-all"
     && H.history_persistence_to_string H.Persistence_none = "none"
     && H.history_persistence_of_string "save-all" = Some H.Save_all
     && H.history_persistence_of_string "none" = Some H.Persistence_none
     && H.history_persistence_of_string "SaveAll" = None
     && H.tool_suggest_discoverable_type_to_string H.Connector = "connector"
     && H.tool_suggest_discoverable_type_to_string H.Plugin = "plugin"
     && H.tool_suggest_discoverable_type_of_string "plugin" = Some H.Plugin
     && H.tool_suggest_discoverable_type_of_string "Plugin" = None
     (* derived Debug *)
     && H.debug_history H.default_history
        = "History { persistence: SaveAll, max_bytes: None }"
     && H.debug_history
          { H.h_persistence = H.Persistence_none; h_max_bytes = Some 12L }
        = "History { persistence: None, max_bytes: Some(12) }"
     && H.debug_analytics_config { H.an_enabled = Some false }
        = "AnalyticsConfigToml { enabled: Some(false) }"
     && H.debug_feedback_config H.default_feedback_config
        = "FeedbackConfigToml { enabled: None }"
     && H.debug_discoverable { H.tsd_kind = H.Connector; tsd_id = "cal" }
        = "ToolSuggestDiscoverable { kind: Connector, id: \"cal\" }"
     && H.debug_disabled_tool { H.tsdt_kind = H.Plugin; tsdt_id = "a\"b" }
        = "ToolSuggestDisabledTool { kind: Plugin, id: \"a\\\"b\" }"
     && H.debug_tool_suggest_config H.default_tool_suggest_config
        = "ToolSuggestConfig { discoverables: [], disabled_tools: [] }"
     && H.debug_tool_suggest_config
          { H.tsc_discoverables =
              [ { H.tsd_kind = H.Plugin; tsd_id = "x" } ];
            tsc_disabled_tools =
              [ { H.tsdt_kind = H.Connector; tsdt_id = "y" } ] }
        = "ToolSuggestConfig { discoverables: [ToolSuggestDiscoverable \
           { kind: Plugin, id: \"x\" }], disabled_tools: \
           [ToolSuggestDisabledTool { kind: Connector, id: \"y\" }] }"
     (* constructors + normalized *)
     && H.disabled_tool_plugin "lin"
        = { H.tsdt_kind = H.Plugin; tsdt_id = "lin" }
     && H.disabled_tool_connector "cal"
        = { H.tsdt_kind = H.Connector; tsdt_id = "cal" }
     && H.disabled_tool_normalized (H.disabled_tool_connector " cal ")
        = Some (H.disabled_tool_connector "cal")
     && H.disabled_tool_normalized (H.disabled_tool_plugin "\t lin \n")
        = Some (H.disabled_tool_plugin "lin")
     && H.disabled_tool_normalized (H.disabled_tool_connector "   ") = None
     && H.disabled_tool_normalized (H.disabled_tool_plugin "") = None
     && H.disabled_tool_normalized (H.disabled_tool_connector "a b")
        = Some (H.disabled_tool_connector "a b")
     && H.disabled_tool_normalized
          (H.disabled_tool_connector "\xc2\xa0cal\xe3\x80\x80")
        = Some (H.disabled_tool_connector "cal")
     && H.disabled_tool_normalized
          (H.disabled_tool_plugin "\xe2\x80\x8bx")
        = Some (H.disabled_tool_plugin "\xe2\x80\x8bx"));

  check "round72 history tool suggest wiring"
    (let err_path src =
       match T.parse src with
       | Ok v -> (
           match Ty.decode v with
           | Error e -> Some (e.Ty.path, e.Ty.message)
           | Ok _ -> None)
       | Error _ -> None
     in
     (* HistoryPersistence derive-enum wording through Ty.decode
        (was the unit-variant wording before round 72) *)
     err_path "[history]\npersistence=2\n"
     = Some
         ( [ "history"; "persistence" ],
           "invalid type: integer `2`, expected enum HistoryPersistence" )
     && err_path "[history]\npersistence=true\n"
        = Some
            ( [ "history"; "persistence" ],
              "invalid type: boolean `true`, expected enum \
               HistoryPersistence" )
     && err_path "[history]\npersistence=2026-01-02\n"
        = Some
            ( [ "history"; "persistence" ],
              "unknown variant `2026-01-02`, expected `save-all` or `none`" )
     && err_path "[history]\npersistence='bogus'\n"
        = Some
            ( [ "history"; "persistence" ],
              "unknown variant `bogus`, expected `save-all` or `none`" )
     && err_path "[history]\nmax_bytes=-1\n"
        = Some
            ( [ "history"; "max_bytes" ],
              "invalid value: integer `-1`, expected usize" )
     && err_path "history=7\n"
        = Some ([ "history" ], "invalid type: integer `7`, expected struct History")
     && err_path "[history]\npersistence='none'\nmax_bytes=10\nbogus=7\n"
        = None
     (* duplicate history field through Ty.decode (programmatic;
        first sighting used to win silently) *)
     && (match
           Ty.decode
             (T.Table
                [
                  ( "history",
                    T.Table
                      [ ("persistence", T.String "none");
                        ("persistence", T.Integer 7L) ] );
                ])
         with
        | Error e ->
            e.Ty.path = [ "history" ]
            && e.Ty.message = "duplicate field `persistence`"
        | Ok _ -> false)
     && (match
           Ty.decode
             (T.Table
                [
                  ( "history",
                    T.Table
                      [ ("max_bytes", T.Integer 1L);
                        ("max_bytes", T.String "x") ] );
                ])
         with
        | Error e ->
            e.Ty.path = [ "history" ]
            && e.Ty.message = "duplicate field `max_bytes`"
        | Ok _ -> false)
     (* ToolSuggestDiscoverableType derive-enum wording through
        Ty.decode (was the unit-variant wording before round 72) *)
     && err_path "[[tool_suggest.discoverables]]\ntype=2\nid='a'\n"
        = Some
            ( [ "tool_suggest"; "discoverables"; "type" ],
              "invalid type: integer `2`, expected enum \
               ToolSuggestDiscoverableType" )
     && err_path "[[tool_suggest.disabled_tools]]\ntype=true\nid='a'\n"
        = Some
            ( [ "tool_suggest"; "disabled_tools"; "type" ],
              "invalid type: boolean `true`, expected enum \
               ToolSuggestDiscoverableType" )
     && err_path "[[tool_suggest.discoverables]]\ntype=2026-01-02\nid='a'\n"
        = Some
            ( [ "tool_suggest"; "discoverables"; "type" ],
              "unknown variant `2026-01-02`, expected `connector` or \
               `plugin`" )
     && err_path "[[tool_suggest.discoverables]]\ntype='bogus'\nid='a'\n"
        = Some
            ( [ "tool_suggest"; "discoverables"; "type" ],
              "unknown variant `bogus`, expected `connector` or `plugin`" )
     && err_path "[[tool_suggest.discoverables]]\nid='a'\n"
        = Some
            ([ "tool_suggest"; "discoverables" ], "missing field `type`")
     && err_path "[[tool_suggest.disabled_tools]]\ntype='plugin'\n"
        = Some
            ([ "tool_suggest"; "disabled_tools" ], "missing field `id`")
     && err_path
          "[[tool_suggest.discoverables]]\nkind=7\ntype='plugin'\nid='a'\n"
        = None
     && err_path "[tool_suggest]\nbogus=7\n" = None
     && err_path "tool_suggest=7\n"
        = Some
            ( [ "tool_suggest" ],
              "invalid type: integer `7`, expected struct ToolSuggestConfig" )
     (* analytics / feedback wiring *)
     && err_path "[analytics]\nenabled='false'\n"
        = Some
            ( [ "analytics"; "enabled" ],
              "invalid type: string \"false\", expected a boolean" )
     && err_path "[feedback]\nenabled=0\n"
        = Some
            ( [ "feedback"; "enabled" ],
              "invalid type: integer `0`, expected a boolean" )
     && err_path "analytics=7\n"
        = Some
            ( [ "analytics" ],
              "invalid type: integer `7`, expected struct \
               AnalyticsConfigToml" )
     && err_path "[analytics]\nenabled=false\nbogus=7\n[feedback]\nenabled=true\n"
        = None);



  check "round73 mode enums decode wording"
    (let module M = Codex_config.Codex_config_mode_enums_toml in
     let unknown variants v =
       "unknown variant `" ^ v ^ "`, expected "
       ^ (match variants with
          | [ one ] -> "`" ^ one ^ "`"
          | [ first; second ] -> "`" ^ first ^ "` or `" ^ second ^ "`"
          | many ->
              "one of "
              ^ String.concat ", " (List.map (fun x -> "`" ^ x ^ "`") many))
     in
     (* per enum: every variant decodes / round-trips through
        to_string, of_string, encode and Debug; bogus, case,
        empty and datetime spellings are unknown variants;
        integer/boolean/float/sequence/map shapes carry the
        derive "expected enum <Name>" wording *)
     let enum_arms name variants decode to_string of_string encode debug
         debugs =
       List.for_all2
         (fun v d ->
           (match decode (T.String v) with
            | Ok decoded ->
                to_string decoded = v && debug decoded = d
                && encode decoded = T.String v
                && decode (encode decoded) = Ok decoded
            | Error _ -> false)
           && (match of_string v with
               | Some decoded -> to_string decoded = v
               | None -> false))
         variants debugs
       && decode (T.String "bogus") = Error (unknown variants "bogus")
       && decode (T.String "") = Error (unknown variants "")
       && decode (T.Datetime ("2026-01-02", T.Local_date))
          = Error (unknown variants "2026-01-02")
       && decode (T.Integer 2L)
          = Error ("invalid type: integer `2`, expected enum " ^ name)
       && decode (T.Boolean true)
          = Error ("invalid type: boolean `true`, expected enum " ^ name)
       && decode (T.Float 1.5)
          = Error
              ("invalid type: floating point `1.5`, expected enum " ^ name)
       && decode (T.Array [])
          = Error ("invalid type: sequence, expected enum " ^ name)
       && decode (T.Table [])
          = Error ("invalid type: map, expected enum " ^ name)
     in
     enum_arms "AgentsOverviewGrouping" [ "project"; "status"; "model" ]
       M.decode_agents_overview_grouping
       M.agents_overview_grouping_to_string
       M.agents_overview_grouping_of_string
       M.encode_agents_overview_grouping M.agents_overview_grouping_debug
       [ "Project"; "Status"; "Model" ]
     && enum_arms "SessionPickerViewMode" [ "comfortable"; "dense" ]
          M.decode_session_picker_view_mode
          M.session_picker_view_mode_to_string
          M.session_picker_view_mode_of_string
          M.encode_session_picker_view_mode M.session_picker_view_mode_debug
          [ "Comfortable"; "Dense" ]
     && enum_arms "ResumeCwdMode" [ "current"; "session" ]
          M.decode_resume_cwd_mode M.resume_cwd_mode_to_string
          M.resume_cwd_mode_of_string M.encode_resume_cwd_mode
          M.resume_cwd_mode_debug [ "Current"; "Session" ]
     && enum_arms "AuthCredentialsStoreMode"
          [ "file"; "keyring"; "auto"; "ephemeral" ]
          M.decode_auth_credentials_store_mode
          M.auth_credentials_store_mode_to_string
          M.auth_credentials_store_mode_of_string
          M.encode_auth_credentials_store_mode
          M.auth_credentials_store_mode_debug
          [ "File"; "Keyring"; "Auto"; "Ephemeral" ]
     && enum_arms "OAuthCredentialsStoreMode"
          [ "auto"; "file"; "keyring"; "disabled" ]
          M.decode_oauth_credentials_store_mode
          M.oauth_credentials_store_mode_to_string
          M.oauth_credentials_store_mode_of_string
          M.encode_oauth_credentials_store_mode
          M.oauth_credentials_store_mode_debug
          [ "Auto"; "File"; "Keyring"; "Disabled" ]
     && enum_arms "AuthKeyringBackendKind" [ "direct"; "secrets" ]
          M.decode_auth_keyring_backend_kind
          M.auth_keyring_backend_kind_to_string
          M.auth_keyring_backend_kind_of_string
          M.encode_auth_keyring_backend_kind
          M.auth_keyring_backend_kind_debug [ "Direct"; "Secrets" ]
     && enum_arms "WindowsSandboxModeToml" [ "elevated"; "unelevated"; "mxc" ]
          M.decode_windows_sandbox_mode_toml
          M.windows_sandbox_mode_toml_to_string
          M.windows_sandbox_mode_toml_of_string
          M.encode_windows_sandbox_mode_toml
          M.windows_sandbox_mode_toml_debug
          [ "Elevated"; "Unelevated"; "Mxc" ]
     && enum_arms "UriBasedFileOpener"
          [ "vscode"; "vscode-insiders"; "windsurf"; "cursor"; "none" ]
          M.decode_uri_based_file_opener M.uri_based_file_opener_to_string
          M.uri_based_file_opener_of_string M.encode_uri_based_file_opener
          M.uri_based_file_opener_debug
          [ "VsCode"; "VsCodeInsiders"; "Windsurf"; "Cursor"; "None" ]
     (* case / Rust-name spellings are not aliases *)
     && M.decode_agents_overview_grouping (T.String "Project")
        = Error
            "unknown variant `Project`, expected one of `project`, \
             `status`, `model`"
     && M.decode_session_picker_view_mode (T.String "Dense")
        = Error
            "unknown variant `Dense`, expected `comfortable` or `dense`"
     && M.decode_resume_cwd_mode (T.String "Current")
        = Error "unknown variant `Current`, expected `current` or `session`"
     && M.decode_auth_credentials_store_mode (T.String "File")
        = Error
            "unknown variant `File`, expected one of `file`, `keyring`, \
             `auto`, `ephemeral`"
     && M.decode_oauth_credentials_store_mode (T.String "Auto")
        = Error
            "unknown variant `Auto`, expected one of `auto`, `file`, \
             `keyring`, `disabled`"
     && M.decode_auth_keyring_backend_kind (T.String "Direct")
        = Error "unknown variant `Direct`, expected `direct` or `secrets`"
     && M.decode_windows_sandbox_mode_toml (T.String "Elevated")
        = Error
            "unknown variant `Elevated`, expected one of `elevated`, \
             `unelevated`, `mxc`"
     && M.decode_uri_based_file_opener (T.String "VsCode")
        = Error
            "unknown variant `VsCode`, expected one of `vscode`, \
             `vscode-insiders`, `windsurf`, `cursor`, `none`"
     && M.decode_uri_based_file_opener (T.String "vscode_insiders")
        = Error
            "unknown variant `vscode_insiders`, expected one of `vscode`, \
             `vscode-insiders`, `windsurf`, `cursor`, `none`");

  check "round73 mode enums defaults as-str display"
    (let module M = Codex_config.Codex_config_mode_enums_toml in
     M.default_agents_overview_grouping = M.Grouping_project
     && M.default_session_picker_view_mode = M.Dense
     && M.default_auth_credentials_store_mode = M.Auth_store_file
     && M.default_oauth_credentials_store_mode = M.Oauth_store_auto
     (* manual Default impl: Secrets on Windows, Direct elsewhere *)
     && M.default_auth_keyring_backend_kind ~windows:true = M.Keyring_secrets
     && M.default_auth_keyring_backend_kind ~windows:false = M.Keyring_direct
     && M.agents_overview_grouping_as_str M.Grouping_project = "project"
     && M.agents_overview_grouping_as_str M.Grouping_status = "status"
     && M.agents_overview_grouping_as_str M.Grouping_model = "model"
     && M.session_picker_view_mode_as_str M.Comfortable = "comfortable"
     && M.session_picker_view_mode_as_str M.Dense = "dense"
     && M.session_picker_view_mode_display M.Comfortable = "comfortable"
     && M.session_picker_view_mode_display M.Dense = "dense"
     && M.resume_cwd_mode_as_str M.Resume_current = "current"
     && M.resume_cwd_mode_as_str M.Resume_session = "session"
     (* defaults encode to their variant strings *)
     && M.encode_agents_overview_grouping M.default_agents_overview_grouping
        = T.String "project"
     && M.encode_session_picker_view_mode M.default_session_picker_view_mode
        = T.String "dense"
     && M.encode_auth_credentials_store_mode
          M.default_auth_credentials_store_mode
        = T.String "file"
     && M.encode_oauth_credentials_store_mode
          M.default_oauth_credentials_store_mode
        = T.String "auto"
     && M.encode_auth_keyring_backend_kind
          (M.default_auth_keyring_backend_kind ~windows:true)
        = T.String "secrets"
     && M.encode_auth_keyring_backend_kind
          (M.default_auth_keyring_backend_kind ~windows:false)
        = T.String "direct");

  check "round73 mode enums config wiring"
    (let err_path src =
       match T.parse src with
       | Error _ -> Some ([ "parse" ], "parse error")
       | Ok root -> (
           match Ty.decode root with
           | Ok _ -> None
           | Error e -> Some (e.Ty.path, e.Ty.message))
     in
     let module Prof = Codex_config.Codex_config_profile_toml in
     (* top-level Option fields: derive wording, datetime arm *)
     err_path "cli_auth_credentials_store=2\n"
     = Some
         ( [ "cli_auth_credentials_store" ],
           "invalid type: integer `2`, expected enum \
            AuthCredentialsStoreMode" )
     && err_path "cli_auth_credentials_store=2026-01-02\n"
        = Some
            ( [ "cli_auth_credentials_store" ],
              "unknown variant `2026-01-02`, expected one of `file`, \
               `keyring`, `auto`, `ephemeral`" )
     && err_path "cli_auth_credentials_store='ephemeral'\n" = None
     && err_path "mcp_oauth_credentials_store=true\n"
        = Some
            ( [ "mcp_oauth_credentials_store" ],
              "invalid type: boolean `true`, expected enum \
               OAuthCredentialsStoreMode" )
     && err_path "mcp_oauth_credentials_store='disabled'\n" = None
     && err_path "file_opener=[]\n"
        = Some
            ( [ "file_opener" ],
              "invalid type: sequence, expected enum UriBasedFileOpener" )
     && err_path "file_opener='vscode-insiders'\n" = None
     && err_path "file_opener='none'\n" = None
     (* tui fields *)
     && err_path "[tui]\nsession_picker_view=2\n"
        = Some
            ( [ "tui"; "session_picker_view" ],
              "invalid type: integer `2`, expected enum \
               SessionPickerViewMode" )
     && err_path "[tui]\nagents_overview_grouping='bogus'\n"
        = Some
            ( [ "tui"; "agents_overview_grouping" ],
              "unknown variant `bogus`, expected one of `project`, \
               `status`, `model`" )
     && err_path "[tui]\nresume_cwd=2026-01-02\n"
        = Some
            ( [ "tui"; "resume_cwd" ],
              "unknown variant `2026-01-02`, expected `current` or \
               `session`" )
     && err_path
          "[tui]\nsession_picker_view='comfortable'\n\
           agents_overview_grouping='model'\nresume_cwd='session'\n"
        = None
     (* windows.sandbox, top level and profile *)
     && err_path "[windows]\nsandbox=2\n"
        = Some
            ( [ "windows"; "sandbox" ],
              "invalid type: integer `2`, expected enum \
               WindowsSandboxModeToml" )
     && err_path "[windows]\nsandbox='mxc'\nallow_mxc=false\n" = None
     && err_path "[profiles.p.windows]\nsandbox=true\n"
        = Some
            ( [ "profiles"; "p"; "windows"; "sandbox" ],
              "invalid type: boolean `true`, expected enum \
               WindowsSandboxModeToml" )
     && err_path "[profiles.p.tui]\nsession_picker_view=2\n"
        = Some
            ( [ "profiles"; "p"; "tui"; "session_picker_view" ],
              "invalid type: integer `2`, expected enum \
               SessionPickerViewMode" )
     (* typed profile decoders carry the same wording *)
     && Prof.decode_profile_tui
          (T.Table [ ("session_picker_view", T.Integer 2L) ])
        = Error
            "invalid type: integer `2`, expected enum SessionPickerViewMode"
     && Prof.decode_profile_tui
          (T.Table
             [ ("session_picker_view", T.Datetime ("2026-01-02", T.Local_date)) ])
        = Error
            "unknown variant `2026-01-02`, expected `comfortable` or \
             `dense`"
     && Prof.decode_windows_config
          (T.Table [ ("sandbox", T.Boolean true) ])
        = Error
            "invalid type: boolean `true`, expected enum \
             WindowsSandboxModeToml"
     && Prof.decode_windows_config
          (T.Table [ ("sandbox", T.Datetime ("2026-01-02", T.Local_date)) ])
        = Error
            "unknown variant `2026-01-02`, expected one of `elevated`, \
             `unelevated`, `mxc`");


  check "round74 protocol enums decode wording"
    (let module M = Codex_config.Codex_config_protocol_enums_toml in
     let unknown variants v =
       "unknown variant `" ^ v ^ "`, expected "
       ^ (match variants with
          | [ one ] -> "`" ^ one ^ "`"
          | [ first; second ] -> "`" ^ first ^ "` or `" ^ second ^ "`"
          | many ->
              "one of "
              ^ String.concat ", " (List.map (fun x -> "`" ^ x ^ "`") many))
     in
     (* per enum: every variant decodes / round-trips through
        to_string, of_string, encode, Display and Debug; bogus,
        empty and datetime spellings are unknown variants;
        integer/boolean/float/sequence/map shapes carry the
        derive "expected enum <Name>" wording *)
     let enum_arms name variants decode to_string of_string encode display
         debug debugs =
       List.for_all2
         (fun v d ->
           (match decode (T.String v) with
            | Ok decoded ->
                to_string decoded = v && display decoded = v
                && debug decoded = d && encode decoded = T.String v
                && decode (encode decoded) = Ok decoded
            | Error _ -> false)
           && (match of_string v with
               | Some decoded -> to_string decoded = v
               | None -> false))
         variants debugs
       && decode (T.String "bogus") = Error (unknown variants "bogus")
       && decode (T.String "") = Error (unknown variants "")
       && decode (T.Datetime ("2026-01-02", T.Local_date))
          = Error (unknown variants "2026-01-02")
       && decode (T.Integer 2L)
          = Error ("invalid type: integer `2`, expected enum " ^ name)
       && decode (T.Boolean true)
          = Error ("invalid type: boolean `true`, expected enum " ^ name)
       && decode (T.Float 1.5)
          = Error
              ("invalid type: floating point `1.5`, expected enum " ^ name)
       && decode (T.Array [])
          = Error ("invalid type: sequence, expected enum " ^ name)
       && decode (T.Table [])
          = Error ("invalid type: map, expected enum " ^ name)
     in
     enum_arms "AutoCompactTokenLimitScope" [ "total"; "body_after_prefix" ]
       M.decode_auto_compact_token_limit_scope
       M.auto_compact_token_limit_scope_to_string
       M.auto_compact_token_limit_scope_of_string
       M.encode_auto_compact_token_limit_scope
       M.auto_compact_token_limit_scope_display
       M.auto_compact_token_limit_scope_debug [ "Total"; "BodyAfterPrefix" ]
     && enum_arms "ReasoningSummary" [ "auto"; "concise"; "detailed"; "none" ]
          M.decode_reasoning_summary M.reasoning_summary_to_string
          M.reasoning_summary_of_string M.encode_reasoning_summary
          M.reasoning_summary_display M.reasoning_summary_debug
          [ "Auto"; "Concise"; "Detailed"; "None" ]
     && enum_arms "Verbosity" [ "low"; "medium"; "high" ]
          M.decode_verbosity M.verbosity_to_string M.verbosity_of_string
          M.encode_verbosity M.verbosity_display M.verbosity_debug
          [ "Low"; "Medium"; "High" ]
     && enum_arms "SandboxMode"
          [ "read-only"; "workspace-write"; "danger-full-access" ]
          M.decode_sandbox_mode M.sandbox_mode_to_string
          M.sandbox_mode_of_string M.encode_sandbox_mode
          M.sandbox_mode_display M.sandbox_mode_debug
          [ "ReadOnly"; "WorkspaceWrite"; "DangerFullAccess" ]
     && enum_arms "ApprovalsReviewer" [ "user"; "auto_review" ]
          M.decode_approvals_reviewer M.approvals_reviewer_to_string
          M.approvals_reviewer_of_string M.encode_approvals_reviewer
          M.approvals_reviewer_display M.approvals_reviewer_debug
          [ "User"; "AutoReview" ]
     && enum_arms "Personality" [ "none"; "friendly"; "pragmatic" ]
          M.decode_personality M.personality_to_string
          M.personality_of_string M.encode_personality
          M.personality_display M.personality_debug
          [ "None"; "Friendly"; "Pragmatic" ]
     && enum_arms "WebSearchMode" [ "disabled"; "cached"; "indexed"; "live" ]
          M.decode_web_search_mode M.web_search_mode_to_string
          M.web_search_mode_of_string M.encode_web_search_mode
          M.web_search_mode_display M.web_search_mode_debug
          [ "Disabled"; "Cached"; "Indexed"; "Live" ]
     && enum_arms "ForcedLoginMethod" [ "chatgpt"; "api" ]
          M.decode_forced_login_method M.forced_login_method_to_string
          M.forced_login_method_of_string M.encode_forced_login_method
          M.forced_login_method_display M.forced_login_method_debug
          [ "Chatgpt"; "Api" ]
     (* case / Rust-name / underscore spellings are not aliases *)
     && M.decode_auto_compact_token_limit_scope (T.String "BodyAfterPrefix")
        = Error
            "unknown variant `BodyAfterPrefix`, expected `total` or \
             `body_after_prefix`"
     && M.decode_reasoning_summary (T.String "Auto")
        = Error
            "unknown variant `Auto`, expected one of `auto`, `concise`, \
             `detailed`, `none`"
     && M.decode_verbosity (T.String "Medium")
        = Error
            "unknown variant `Medium`, expected one of `low`, `medium`, \
             `high`"
     && M.decode_sandbox_mode (T.String "read_only")
        = Error
            "unknown variant `read_only`, expected one of `read-only`, \
             `workspace-write`, `danger-full-access`"
     && M.decode_sandbox_mode (T.String "ReadOnly")
        = Error
            "unknown variant `ReadOnly`, expected one of `read-only`, \
             `workspace-write`, `danger-full-access`"
     && M.decode_personality (T.String "Friendly")
        = Error
            "unknown variant `Friendly`, expected one of `none`, \
             `friendly`, `pragmatic`"
     && M.decode_web_search_mode (T.String "Cached")
        = Error
            "unknown variant `Cached`, expected one of `disabled`, \
             `cached`, `indexed`, `live`"
     && M.decode_forced_login_method (T.String "ChatGPT")
        = Error
            "unknown variant `ChatGPT`, expected `chatgpt` or `api`"
     (* ApprovalsReviewer alias decodes, encodes canonical, and is
        never listed in unknown-variant wording *)
     && M.decode_approvals_reviewer (T.String "guardian_subagent")
        = Ok M.Auto_review
     && M.encode_approvals_reviewer M.Auto_review = T.String "auto_review"
     && M.approvals_reviewer_display M.Auto_review = "auto_review"
     && M.decode_approvals_reviewer (T.String "guardian")
        = Error
            "unknown variant `guardian`, expected `user` or `auto_review`");

  check "round74 protocol enums defaults iter ord restrict"
    (let module M = Codex_config.Codex_config_protocol_enums_toml in
     M.default_auto_compact_token_limit_scope = M.Total
     && M.default_reasoning_summary = M.Summary_auto
     && M.default_verbosity = M.Verbosity_medium
     && M.default_sandbox_mode = M.Read_only
     && M.default_approvals_reviewer = M.User
     && M.default_web_search_mode = M.Cached
     (* defaults encode to their variant strings *)
     && M.encode_auto_compact_token_limit_scope
          M.default_auto_compact_token_limit_scope
        = T.String "total"
     && M.encode_reasoning_summary M.default_reasoning_summary
        = T.String "auto"
     && M.encode_verbosity M.default_verbosity = T.String "medium"
     && M.encode_sandbox_mode M.default_sandbox_mode = T.String "read-only"
     && M.encode_approvals_reviewer M.default_approvals_reviewer
        = T.String "user"
     && M.encode_web_search_mode M.default_web_search_mode
        = T.String "cached"
     (* Personality EnumIter declaration order + derived Ord *)
     && M.personality_iter
        = [ M.Personality_none; M.Friendly; M.Pragmatic ]
     && M.personality_compare M.Personality_none M.Friendly < 0
     && M.personality_compare M.Friendly M.Pragmatic < 0
     && M.personality_compare M.Pragmatic M.Personality_none > 0
     && M.personality_compare M.Friendly M.Friendly = 0
     && List.sort M.personality_compare
          [ M.Pragmatic; M.Personality_none; M.Friendly ]
        = M.personality_iter
     (* WebSearchMode::restrict_to full matrix: never expands *)
     && List.for_all
          (fun (a, b, want) -> M.web_search_mode_restrict_to a b = want)
          [
            (M.Disabled, M.Disabled, M.Disabled);
            (M.Disabled, M.Cached, M.Disabled);
            (M.Disabled, M.Indexed, M.Disabled);
            (M.Disabled, M.Live, M.Disabled);
            (M.Cached, M.Disabled, M.Disabled);
            (M.Cached, M.Cached, M.Cached);
            (M.Cached, M.Indexed, M.Cached);
            (M.Cached, M.Live, M.Cached);
            (M.Indexed, M.Disabled, M.Disabled);
            (M.Indexed, M.Cached, M.Cached);
            (M.Indexed, M.Indexed, M.Indexed);
            (M.Indexed, M.Live, M.Indexed);
            (M.Live, M.Disabled, M.Disabled);
            (M.Live, M.Cached, M.Cached);
            (M.Live, M.Indexed, M.Indexed);
            (M.Live, M.Live, M.Live);
          ]);

  check "round74 protocol enums config wiring"
    (let err_path src =
       match T.parse src with
       | Error _ -> Some ([ "parse" ], "parse error")
       | Ok root -> (
           match Ty.decode root with
           | Ok _ -> None
           | Error e -> Some (e.Ty.path, e.Ty.message))
     in
     let module Prof = Codex_config.Codex_config_profile_toml in
     (* top-level Option fields: derive wording, datetime arm *)
     err_path "model_auto_compact_token_limit_scope=2\n"
     = Some
         ( [ "model_auto_compact_token_limit_scope" ],
           "invalid type: integer `2`, expected enum \
            AutoCompactTokenLimitScope" )
     && err_path "model_auto_compact_token_limit_scope=2026-01-02\n"
        = Some
            ( [ "model_auto_compact_token_limit_scope" ],
              "unknown variant `2026-01-02`, expected `total` or \
               `body_after_prefix`" )
     && err_path "model_auto_compact_token_limit_scope='body_after_prefix'\n"
        = None
     && err_path "sandbox_mode=true\n"
        = Some
            ( [ "sandbox_mode" ],
              "invalid type: boolean `true`, expected enum SandboxMode" )
     && err_path "sandbox_mode=2026-01-02\n"
        = Some
            ( [ "sandbox_mode" ],
              "unknown variant `2026-01-02`, expected one of `read-only`, \
               `workspace-write`, `danger-full-access`" )
     && err_path "sandbox_mode='workspace-write'\n" = None
     && err_path "approvals_reviewer=7\n"
        = Some
            ( [ "approvals_reviewer" ],
              "invalid type: integer `7`, expected enum ApprovalsReviewer" )
     && err_path "approvals_reviewer='guardian_subagent'\n" = None
     && err_path "forced_login_method=[]\n"
        = Some
            ( [ "forced_login_method" ],
              "invalid type: sequence, expected enum ForcedLoginMethod" )
     && err_path "forced_login_method='api'\n" = None
     && err_path "model_reasoning_summary=1.5\n"
        = Some
            ( [ "model_reasoning_summary" ],
              "invalid type: floating point `1.5`, expected enum \
               ReasoningSummary" )
     && err_path "model_verbosity={}\n"
        = Some
            ( [ "model_verbosity" ],
              "invalid type: map, expected enum Verbosity" )
     && err_path "personality=2\n"
        = Some
            ( [ "personality" ],
              "invalid type: integer `2`, expected enum Personality" )
     && err_path "web_search=true\n"
        = Some
            ( [ "web_search" ],
              "invalid type: boolean `true`, expected enum WebSearchMode" )
     && err_path
          "model_reasoning_summary='detailed'\nmodel_verbosity='high'\n\
           personality='friendly'\nweb_search='live'\n"
        = None
     (* profiles.* field table carries the same wording *)
     && err_path "[profiles.p]\nsandbox_mode=2\n"
        = Some
            ( [ "profiles"; "p"; "sandbox_mode" ],
              "invalid type: integer `2`, expected enum SandboxMode" )
     && err_path "[profiles.p]\nmodel_reasoning_summary=2026-01-02\n"
        = Some
            ( [ "profiles"; "p"; "model_reasoning_summary" ],
              "unknown variant `2026-01-02`, expected one of `auto`, \
               `concise`, `detailed`, `none`" )
     && err_path "[profiles.p]\nmodel_verbosity=true\n"
        = Some
            ( [ "profiles"; "p"; "model_verbosity" ],
              "invalid type: boolean `true`, expected enum Verbosity" )
     && err_path "[profiles.p]\npersonality=[]\n"
        = Some
            ( [ "profiles"; "p"; "personality" ],
              "invalid type: sequence, expected enum Personality" )
     && err_path "[profiles.p]\nweb_search=2\n"
        = Some
            ( [ "profiles"; "p"; "web_search" ],
              "invalid type: integer `2`, expected enum WebSearchMode" )
     && err_path
          "[profiles.p]\nsandbox_mode='read-only'\nweb_search='cached'\n"
        = None
     (* typed ConfigProfile decoder carries the same wording,
        incl. the datetime arm, and still decodes valid values *)
     && (match
           Prof.decode_config_profile ~base:"/cfg" ~home:(Some "/home/u")
             (T.Table [ ("sandbox_mode", T.Boolean true) ])
         with
         | Error msg ->
             msg = "invalid type: boolean `true`, expected enum SandboxMode"
         | Ok _ -> false)
     && (match
           Prof.decode_config_profile ~base:"/cfg" ~home:(Some "/home/u")
             (T.Table
                [
                  ( "web_search",
                    T.Datetime ("2026-01-02", T.Local_date) );
                ])
         with
         | Error msg ->
             msg
             = "unknown variant `2026-01-02`, expected one of `disabled`, \
                `cached`, `indexed`, `live`"
         | Ok _ -> false)
     && (match
           Prof.decode_config_profile ~base:"/cfg" ~home:(Some "/home/u")
             (T.Table
                [
                  ("sandbox_mode", T.String "danger-full-access");
                  ("model_reasoning_summary", T.String "none");
                  ("model_verbosity", T.String "low");
                  ("personality", T.String "pragmatic");
                  ("web_search", T.String "indexed");
                  ("approvals_reviewer", T.String "guardian_subagent");
                ])
         with
         | Ok profile ->
             profile.Prof.sandbox_mode = Some Ty.Danger_full_access
             && profile.Prof.model_reasoning_summary = Some Ty.Summary_none
             && profile.Prof.model_verbosity = Some Ty.Verbosity_low
             && profile.Prof.personality = Some Ty.Pragmatic
             && profile.Prof.web_search = Some Ty.Indexed
             && profile.Prof.approvals_reviewer = Some Ty.Auto_review
         | Error _ -> false));



  check "round75 tui tools enums decode wording"
    (let module M = Codex_config.Codex_config_tui_tools_enums_toml in
     let unknown variants v =
       "unknown variant `" ^ v ^ "`, expected "
       ^ (match variants with
          | [ one ] -> "`" ^ one ^ "`"
          | [ first; second ] -> "`" ^ first ^ "` or `" ^ second ^ "`"
          | many ->
              "one of "
              ^ String.concat ", " (List.map (fun x -> "`" ^ x ^ "`") many))
     in
     (* per enum: every variant decodes / round-trips through
        to_string, of_string, encode and Debug; bogus, empty and
        datetime spellings are unknown variants;
        integer/boolean/float/sequence/map shapes carry the
        derive "expected enum <Name>" wording *)
     let enum_arms name variants decode to_string of_string encode debug
         debugs =
       List.for_all2
         (fun v d ->
           (match decode (T.String v) with
            | Ok decoded ->
                to_string decoded = v && debug decoded = d
                && encode decoded = T.String v
                && decode (encode decoded) = Ok decoded
            | Error _ -> false)
           && (match of_string v with
               | Some decoded -> to_string decoded = v
               | None -> false))
         variants debugs
       && decode (T.String "bogus") = Error (unknown variants "bogus")
       && decode (T.String "") = Error (unknown variants "")
       && decode (T.Datetime ("2026-01-02", T.Local_date))
          = Error (unknown variants "2026-01-02")
       && decode (T.Integer 2L)
          = Error ("invalid type: integer `2`, expected enum " ^ name)
       && decode (T.Boolean true)
          = Error ("invalid type: boolean `true`, expected enum " ^ name)
       && decode (T.Float 1.5)
          = Error
              ("invalid type: floating point `1.5`, expected enum " ^ name)
       && decode (T.Array [])
          = Error ("invalid type: sequence, expected enum " ^ name)
       && decode (T.Table [])
          = Error ("invalid type: map, expected enum " ^ name)
     in
     enum_arms "NotificationMethod" [ "auto"; "osc9"; "osc777"; "bel" ]
       M.decode_notification_method M.notification_method_to_string
       M.notification_method_of_string M.encode_notification_method
       M.notification_method_debug [ "Auto"; "Osc9"; "Osc777"; "Bel" ]
     && enum_arms "NotificationCondition" [ "unfocused"; "always" ]
          M.decode_notification_condition M.notification_condition_to_string
          M.notification_condition_of_string M.encode_notification_condition
          M.notification_condition_debug [ "Unfocused"; "Always" ]
     && enum_arms "TuiPetAnchor" [ "composer"; "screen-bottom" ]
          M.decode_tui_pet_anchor M.tui_pet_anchor_to_string
          M.tui_pet_anchor_of_string M.encode_tui_pet_anchor
          M.tui_pet_anchor_debug [ "Composer"; "ScreenBottom" ]
     && enum_arms "RightClickPaste" [ "auto"; "on"; "off" ]
          M.decode_right_click_paste M.right_click_paste_to_string
          M.right_click_paste_of_string M.encode_right_click_paste
          M.right_click_paste_debug [ "Auto"; "On"; "Off" ]
     && enum_arms "CopyOnSelect" [ "auto"; "always"; "never" ]
          M.decode_copy_on_select M.copy_on_select_to_string
          M.copy_on_select_of_string M.encode_copy_on_select
          M.copy_on_select_debug [ "Auto"; "Always"; "Never" ]
     && enum_arms "AltScreenMode" [ "auto"; "always"; "never" ]
          M.decode_alt_screen_mode M.alt_screen_mode_to_string
          M.alt_screen_mode_of_string M.encode_alt_screen_mode
          M.alt_screen_mode_debug [ "Auto"; "Always"; "Never" ]
     && enum_arms "ImageGenerationStorage" [ "codex_home"; "workspace" ]
          M.decode_image_generation_storage
          M.image_generation_storage_to_string
          M.image_generation_storage_of_string
          M.encode_image_generation_storage M.image_generation_storage_debug
          [ "CodexHome"; "Workspace" ]
     && enum_arms "RecentNotes" [ "none"; "names"; "content" ]
          M.decode_recent_notes M.recent_notes_to_string
          M.recent_notes_of_string M.encode_recent_notes M.recent_notes_debug
          [ "None"; "Names"; "Content" ]
     && enum_arms "WebSearchContextSize" [ "low"; "medium"; "high" ]
          M.decode_web_search_context_size M.web_search_context_size_to_string
          M.web_search_context_size_of_string
          M.encode_web_search_context_size M.web_search_context_size_debug
          [ "Low"; "Medium"; "High" ]
     (* case / Rust-name / underscore spellings are not aliases *)
     && M.decode_notification_method (T.String "Osc9")
        = Error
            "unknown variant `Osc9`, expected one of `auto`, `osc9`, \
             `osc777`, `bel`"
     && M.decode_notification_method (T.String "osc_9")
        = Error
            "unknown variant `osc_9`, expected one of `auto`, `osc9`, \
             `osc777`, `bel`"
     && M.decode_tui_pet_anchor (T.String "screen_bottom")
        = Error
            "unknown variant `screen_bottom`, expected `composer` or \
             `screen-bottom`"
     && M.decode_right_click_paste (T.String "true")
        = Error
            "unknown variant `true`, expected one of `auto`, `on`, `off`"
     && M.decode_copy_on_select (T.String "Always")
        = Error
            "unknown variant `Always`, expected one of `auto`, `always`, \
             `never`"
     && M.decode_alt_screen_mode (T.String "inline")
        = Error
            "unknown variant `inline`, expected one of `auto`, `always`, \
             `never`"
     && M.decode_image_generation_storage (T.String "codex-home")
        = Error
            "unknown variant `codex-home`, expected `codex_home` or \
             `workspace`"
     && M.decode_recent_notes (T.String "paths")
        = Error
            "unknown variant `paths`, expected one of `none`, `names`, \
             `content`"
     && M.decode_web_search_context_size (T.String "Medium")
        = Error
            "unknown variant `Medium`, expected one of `low`, `medium`, \
             `high`");

  check "round75 tui tools enums defaults display"
    (let module M = Codex_config.Codex_config_tui_tools_enums_toml in
     M.default_notification_method = M.Notification_auto
     && M.default_notification_condition = M.Unfocused
     && M.default_tui_pet_anchor = M.Composer
     && M.default_right_click_paste = M.Paste_auto
     && M.default_copy_on_select = M.Copy_auto
     && M.default_alt_screen_mode = M.Alt_auto
     && M.default_image_generation_storage = M.Storage_codex_home
     && M.default_recent_notes = M.Recent_none
     (* defaults encode to their variant strings *)
     && M.encode_notification_method M.default_notification_method
        = T.String "auto"
     && M.encode_notification_condition M.default_notification_condition
        = T.String "unfocused"
     && M.encode_tui_pet_anchor M.default_tui_pet_anchor
        = T.String "composer"
     && M.encode_right_click_paste M.default_right_click_paste
        = T.String "auto"
     && M.encode_copy_on_select M.default_copy_on_select = T.String "auto"
     && M.encode_alt_screen_mode M.default_alt_screen_mode = T.String "auto"
     && M.encode_image_generation_storage M.default_image_generation_storage
        = T.String "codex_home"
     && M.encode_recent_notes M.default_recent_notes = T.String "none"
     (* Display exists only for these four upstream and prints the
        canonical spelling for every variant *)
     && List.map M.notification_method_display
          [ M.Notification_auto; M.Osc9; M.Osc777; M.Bel ]
        = [ "auto"; "osc9"; "osc777"; "bel" ]
     && List.map M.notification_condition_display
          [ M.Unfocused; M.Condition_always ]
        = [ "unfocused"; "always" ]
     && List.map M.alt_screen_mode_display
          [ M.Alt_auto; M.Alt_always; M.Alt_never ]
        = [ "auto"; "always"; "never" ]
     && List.map M.web_search_context_size_display
          [ M.Context_low; M.Context_medium; M.Context_high ]
        = [ "low"; "medium"; "high" ]);

  check "round75 tui tools enums config wiring"
    (let err_path src =
       match T.parse src with
       | Error _ -> Some ([ "parse" ], "parse error")
       | Ok root -> (
           match Ty.decode root with
           | Ok _ -> None
           | Error e -> Some (e.Ty.path, e.Ty.message))
     in
     let module Prof = Codex_config.Codex_config_profile_toml in
     (* flattened notification pair: derive wording at the [tui]
        parent path, datetime arm *)
     err_path "[tui]\nnotification_method=7\n"
     = Some
         ( [ "tui" ],
           "invalid type: integer `7`, expected enum NotificationMethod" )
     && err_path "[tui]\nnotification_method=2026-01-02\n"
        = Some
            ( [ "tui" ],
              "unknown variant `2026-01-02`, expected one of `auto`, \
               `osc9`, `osc777`, `bel`" )
     && err_path "[tui]\nnotification_condition=true\n"
        = Some
            ( [ "tui" ],
              "invalid type: boolean `true`, expected enum \
               NotificationCondition" )
     && err_path
          "[tui]\nnotification_method='osc777'\n\
           notification_condition='always'\n"
        = None
     (* plain [tui] fields: derive wording at the field path *)
     && err_path "[tui]\ncopy_on_select=2\n"
        = Some
            ( [ "tui"; "copy_on_select" ],
              "invalid type: integer `2`, expected enum CopyOnSelect" )
     && err_path "[tui]\nright_click_paste=[]\n"
        = Some
            ( [ "tui"; "right_click_paste" ],
              "invalid type: sequence, expected enum RightClickPaste" )
     && err_path "[tui]\nalternate_screen=1.5\n"
        = Some
            ( [ "tui"; "alternate_screen" ],
              "invalid type: floating point `1.5`, expected enum \
               AltScreenMode" )
     && err_path "[tui]\npet_anchor={}\n"
        = Some
            ( [ "tui"; "pet_anchor" ],
              "invalid type: map, expected enum TuiPetAnchor" )
     && err_path "[tui]\npet_anchor=2026-01-02\n"
        = Some
            ( [ "tui"; "pet_anchor" ],
              "unknown variant `2026-01-02`, expected `composer` or \
               `screen-bottom`" )
     && err_path
          "[tui]\ncopy_on_select='never'\nright_click_paste='off'\n\
           alternate_screen='always'\npet_anchor='screen-bottom'\n"
        = None
     (* [tools] fields: derive wording; context_size stays inside
        the untagged web-search wording *)
     && err_path "[tools.image_generation]\nstorage=2\n"
        = Some
            ( [ "tools"; "image_generation"; "storage" ],
              "invalid type: integer `2`, expected enum \
               ImageGenerationStorage" )
     && err_path "[tools.image_generation]\nstorage=2026-01-02\n"
        = Some
            ( [ "tools"; "image_generation"; "storage" ],
              "unknown variant `2026-01-02`, expected `codex_home` or \
               `workspace`" )
     && err_path "[tools.notes]\nrecent=true\n"
        = Some
            ( [ "tools"; "notes"; "recent" ],
              "invalid type: boolean `true`, expected enum RecentNotes" )
     && err_path "[tools.notes]\nrecent=2026-01-02\n"
        = Some
            ( [ "tools"; "notes"; "recent" ],
              "unknown variant `2026-01-02`, expected one of `none`, \
               `names`, `content`" )
     && err_path "[tools.web_search]\ncontext_size=2\n"
        = Some
            ( [ "tools"; "web_search" ],
              "data did not match any variant of untagged enum \
               WebSearchToolConfigInput" )
     && err_path
          "[tools.image_generation]\nstorage='workspace'\n\
           [tools.notes]\nrecent='content'\n\
           [tools.web_search]\ncontext_size='low'\n"
        = None
     (* profiles.*.tools carries the same wording *)
     && err_path "[profiles.p.tools.image_generation]\nstorage=[]\n"
        = Some
            ( [ "profiles"; "p"; "tools"; "image_generation"; "storage" ],
              "invalid type: sequence, expected enum \
               ImageGenerationStorage" )
     && err_path "[profiles.p.tools.notes]\nrecent=2\n"
        = Some
            ( [ "profiles"; "p"; "tools"; "notes"; "recent" ],
              "invalid type: integer `2`, expected enum RecentNotes" )
     (* typed ToolsToml decoder carries the same wording, incl.
        the datetime arm, and still decodes valid values *)
     && Prof.decode_tools_config
          (T.Table
             [
               ( "image_generation",
                 T.Table [ ("storage", T.Boolean true) ] );
             ])
        = Error
            "invalid type: boolean `true`, expected enum \
             ImageGenerationStorage"
     && Prof.decode_tools_config
          (T.Table
             [
               ( "notes",
                 T.Table
                   [ ("recent", T.Datetime ("2026-01-02", T.Local_date)) ] );
             ])
        = Error
            "unknown variant `2026-01-02`, expected one of `none`, \
             `names`, `content`"
     && Prof.decode_tools_config
          (T.Table
             [
               ( "web_search",
                 T.Table [ ("context_size", T.Integer 2L) ] );
             ])
        = Error
            "data did not match any variant of untagged enum \
             WebSearchToolConfigInput"
     && (match
           Prof.decode_tools_config
             (T.Table
                [
                  ( "image_generation",
                    T.Table [ ("storage", T.String "workspace") ] );
                  ("notes", T.Table [ ("recent", T.String "names") ]);
                  ( "web_search",
                    T.Table [ ("context_size", T.String "medium") ] );
                ])
         with
         | Ok tools ->
             tools.Prof.tools_image_generation = Some Prof.Storage_workspace
             && (match tools.Prof.tools_notes with
                 | Some n -> n.Prof.notes_recent = Some Prof.Recent_names
                 | None -> false)
             && (match tools.Prof.tools_web_search with
                 | Some ws -> ws.Prof.ws_context_size = Some Prof.Context_medium
                 | None -> false)
         | Error _ -> false));


  check "round76 policy realtime enums decode wording"
    (let module M = Codex_config.Codex_config_policy_realtime_enums_toml in
     let unknown variants v =
       "unknown variant `" ^ v ^ "`, expected "
       ^ (match variants with
          | [ one ] -> "`" ^ one ^ "`"
          | [ first; second ] -> "`" ^ first ^ "` or `" ^ second ^ "`"
          | many ->
              "one of "
              ^ String.concat ", " (List.map (fun x -> "`" ^ x ^ "`") many))
     in
     (* per enum: every variant decodes / round-trips through
        to_string, of_string, encode and Debug; bogus, empty and
        datetime spellings are unknown variants;
        integer/boolean/float/sequence/map shapes carry the
        derive "expected enum <Name>" wording *)
     let enum_arms name variants decode to_string of_string encode debug
         debugs =
       List.for_all2
         (fun v d ->
           (match decode (T.String v) with
            | Ok decoded ->
                to_string decoded = v && debug decoded = d
                && encode decoded = T.String v
                && decode (encode decoded) = Ok decoded
            | Error _ -> false)
           && (match of_string v with
               | Some decoded -> to_string decoded = v
               | None -> false))
         variants debugs
       && decode (T.String "bogus") = Error (unknown variants "bogus")
       && decode (T.String "") = Error (unknown variants "")
       && decode (T.Datetime ("2026-01-02", T.Local_date))
          = Error (unknown variants "2026-01-02")
       && decode (T.Integer 2L)
          = Error ("invalid type: integer `2`, expected enum " ^ name)
       && decode (T.Boolean true)
          = Error ("invalid type: boolean `true`, expected enum " ^ name)
       && decode (T.Float 1.5)
          = Error
              ("invalid type: floating point `1.5`, expected enum " ^ name)
       && decode (T.Array [])
          = Error ("invalid type: sequence, expected enum " ^ name)
       && decode (T.Table [])
          = Error ("invalid type: map, expected enum " ^ name)
     in
     enum_arms "AllowDenyRequirementToml" [ "allow"; "deny" ]
       M.decode_allow_deny_requirement M.allow_deny_requirement_to_string
       M.allow_deny_requirement_of_string M.encode_allow_deny_requirement
       M.allow_deny_requirement_debug [ "Allow"; "Deny" ]
     && enum_arms "CircuitBreakAction" [ "default"; "strict" ]
          M.decode_circuit_break_action M.circuit_break_action_to_string
          M.circuit_break_action_of_string M.encode_circuit_break_action
          M.circuit_break_action_debug [ "Default"; "Strict" ]
     && enum_arms "ResponseProcessMode"
          [ "streaming"; "after_complete_response" ]
          M.decode_response_process_mode M.response_process_mode_to_string
          M.response_process_mode_of_string M.encode_response_process_mode
          M.response_process_mode_debug
          [ "Streaming"; "AfterCompleteResponse" ]
     && enum_arms "RealtimeConversationVersion" [ "v1"; "v2"; "v3" ]
          M.decode_realtime_ws_version M.realtime_ws_version_to_string
          M.realtime_ws_version_of_string M.encode_realtime_ws_version
          M.realtime_ws_version_debug [ "V1"; "V2"; "V3" ]
     && enum_arms "RealtimeWsMode" [ "conversational"; "transcription" ]
          M.decode_realtime_ws_mode M.realtime_ws_mode_to_string
          M.realtime_ws_mode_of_string M.encode_realtime_ws_mode
          M.realtime_ws_mode_debug [ "Conversational"; "Transcription" ]
     && enum_arms "RealtimeTransport" [ "webrtc"; "websocket" ]
          M.decode_realtime_transport M.realtime_transport_to_string
          M.realtime_transport_of_string M.encode_realtime_transport
          M.realtime_transport_debug [ "WebRtc"; "Websocket" ]
     && enum_arms "McpEmaTokenEndpointAuthMethod"
          [ "client_secret_basic"; "client_secret_post" ]
          M.decode_mcp_ema_token_endpoint_auth_method
          M.mcp_ema_token_endpoint_auth_method_to_string
          M.mcp_ema_token_endpoint_auth_method_of_string
          M.encode_mcp_ema_token_endpoint_auth_method
          M.mcp_ema_token_endpoint_auth_method_debug
          [ "ClientSecretBasic"; "ClientSecretPost" ]
     (* case / Rust-name / other-protocol spellings are not aliases *)
     && M.decode_allow_deny_requirement (T.String "Allow")
        = Error "unknown variant `Allow`, expected `allow` or `deny`"
     && M.decode_circuit_break_action (T.String "Strict")
        = Error "unknown variant `Strict`, expected `default` or `strict`"
     && M.decode_response_process_mode (T.String "after-complete-response")
        = Error
            "unknown variant `after-complete-response`, expected \
             `streaming` or `after_complete_response`"
     && M.decode_realtime_ws_version (T.String "V2")
        = Error
            "unknown variant `V2`, expected one of `v1`, `v2`, `v3`"
     && M.decode_realtime_ws_mode (T.String "conversation")
        = Error
            "unknown variant `conversation`, expected `conversational` or \
             `transcription`"
     && M.decode_realtime_transport (T.String "web_rtc")
        = Error
            "unknown variant `web_rtc`, expected `webrtc` or `websocket`"
     && M.decode_mcp_ema_token_endpoint_auth_method
          (T.String "private_key_jwt")
        = Error
            "unknown variant `private_key_jwt`, expected \
             `client_secret_basic` or `client_secret_post`"
     && M.decode_mcp_ema_token_endpoint_auth_method (T.String "none")
        = Error
            "unknown variant `none`, expected `client_secret_basic` or \
             `client_secret_post`");

  check "round76 policy realtime enums defaults as-str"
    (let module M = Codex_config.Codex_config_policy_realtime_enums_toml in
     M.default_circuit_break_action = M.Circuit_default
     && M.default_response_process_mode = M.Streaming
     && M.default_realtime_ws_version = M.V2
     && M.default_realtime_ws_mode = M.Conversational
     && M.default_realtime_transport = M.Web_rtc
     && M.default_mcp_ema_token_endpoint_auth_method = M.Client_secret_basic
     (* defaults encode to their variant strings *)
     && M.encode_circuit_break_action M.default_circuit_break_action
        = T.String "default"
     && M.encode_response_process_mode M.default_response_process_mode
        = T.String "streaming"
     && M.encode_realtime_ws_version M.default_realtime_ws_version
        = T.String "v2"
     && M.encode_realtime_ws_mode M.default_realtime_ws_mode
        = T.String "conversational"
     && M.encode_realtime_transport M.default_realtime_transport
        = T.String "webrtc"
     && M.encode_mcp_ema_token_endpoint_auth_method
          M.default_mcp_ema_token_endpoint_auth_method
        = T.String "client_secret_basic"
     (* as_str exists only for the EMA method upstream and prints
        the canonical spelling for every variant *)
     && List.map M.mcp_ema_token_endpoint_auth_method_as_str
          [ M.Client_secret_basic; M.Client_secret_post ]
        = [ "client_secret_basic"; "client_secret_post" ]);

  check "round76 policy realtime enums config wiring"
    (let err_path src =
       match T.parse src with
       | Error _ -> Some ([ "parse" ], "parse error")
       | Ok root -> (
           match Ty.decode root with
           | Ok _ -> None
           | Error e -> Some (e.Ty.path, e.Ty.message))
     in
     let module EmaAuth = Codex_config.Codex_config_ema_authority in
     let allow_deny_err path =
       Some
         ( path,
           "invalid type: integer `2`, expected enum \
            AllowDenyRequirementToml" )
     in
     (* [browser_use] policy fields, default and per-origin *)
     err_path "[browser_use.default_origin_policy]\naccess=2\n"
     = allow_deny_err [ "browser_use"; "default_origin_policy"; "access" ]
     && err_path "[browser_use.default_origin_policy]\ndownloads=2\n"
        = allow_deny_err
            [ "browser_use"; "default_origin_policy"; "downloads" ]
     && err_path "[browser_use.default_origin_policy]\nuploads=2\n"
        = allow_deny_err [ "browser_use"; "default_origin_policy"; "uploads" ]
     && err_path "[browser_use.default_origin_policy]\nfull_cdp_access=2\n"
        = allow_deny_err
            [ "browser_use"; "default_origin_policy"; "full_cdp_access" ]
     && err_path
          "[browser_use.origins.'https://example.com']\naccess=2026-01-02\n"
        = Some
            ( [ "browser_use"; "origins"; "https://example.com"; "access" ],
              "unknown variant `2026-01-02`, expected `allow` or `deny`" )
     && err_path
          "[browser_use]\nallow_history_access=true\n\
           [browser_use.default_origin_policy]\naccess='allow'\n\
           downloads='deny'\nuploads='allow'\nfull_cdp_access='deny'\n"
        = None
     (* [computer_use] default, maps and exe access *)
     && err_path "[computer_use]\ndefault_app_access=2\n"
        = allow_deny_err [ "computer_use"; "default_app_access" ]
     && err_path "[computer_use.macos.bundle_ids]\n'com.example'=2\n"
        = allow_deny_err [ "computer_use"; "macos"; "bundle_ids"; "com.example" ]
     && err_path "[computer_use.windows.aumids]\n'Example.App'=true\n"
        = Some
            ( [ "computer_use"; "windows"; "aumids"; "Example.App" ],
              "invalid type: boolean `true`, expected enum \
               AllowDenyRequirementToml" )
     && err_path
          "[computer_use.macos.bundle_ids]\n'com.example'=2026-01-02\n"
        = Some
            ( [ "computer_use"; "macos"; "bundle_ids"; "com.example" ],
              "unknown variant `2026-01-02`, expected `allow` or `deny`" )
     && err_path
          "[[computer_use.windows.exes]]\npublisher_name='p'\n\
           product_name='q'\naccess=2\n"
        = allow_deny_err [ "computer_use"; "windows"; "exes"; "access" ]
     && err_path
          "[computer_use]\ndefault_app_access='deny'\n\
           [computer_use.macos.bundle_ids]\n'com.example'='allow'\n\
           [computer_use.windows.aumids]\n'Example.App'='deny'\n\
           [[computer_use.windows.exes]]\npublisher_name='p'\n\
           product_name='q'\naccess='allow'\n"
        = None
     (* [auto_review] / [responses] *)
     && err_path "[auto_review]\ncircuit_break_action=2\n"
        = Some
            ( [ "auto_review"; "circuit_break_action" ],
              "invalid type: integer `2`, expected enum CircuitBreakAction" )
     && err_path "[auto_review]\ncircuit_break_action=2026-01-02\n"
        = Some
            ( [ "auto_review"; "circuit_break_action" ],
              "unknown variant `2026-01-02`, expected `default` or `strict`" )
     && err_path "[responses]\nprocess_mode=[]\n"
        = Some
            ( [ "responses"; "process_mode" ],
              "invalid type: sequence, expected enum ResponseProcessMode" )
     && err_path
          "[auto_review]\ncircuit_break_action='strict'\n\
           [responses]\nprocess_mode='after_complete_response'\n"
        = None
     (* [realtime] version / type / transport, legacy voice string *)
     && err_path "[realtime]\nversion=2\n"
        = Some
            ( [ "realtime"; "version" ],
              "invalid type: integer `2`, expected enum \
               RealtimeConversationVersion" )
     && err_path "[realtime]\nversion=2026-01-02\n"
        = Some
            ( [ "realtime"; "version" ],
              "unknown variant `2026-01-02`, expected one of `v1`, `v2`, \
               `v3`" )
     && err_path "[realtime]\ntype=true\n"
        = Some
            ( [ "realtime"; "type" ],
              "invalid type: boolean `true`, expected enum RealtimeWsMode" )
     && err_path "[realtime]\ntransport=1.5\n"
        = Some
            ( [ "realtime"; "transport" ],
              "invalid type: floating point `1.5`, expected enum \
               RealtimeTransport" )
     && err_path
          "[realtime]\nversion='v3'\ntype='transcription'\n\
           transport='websocket'\nvoice='alloy'\n"
        = None
     (* EMA method at both wiring sites *)
     && err_path
          "[mcp_enterprise_managed_auth.idp]\nissuer='https://idp.example'\n\
           client_id='idp'\ntoken_endpoint_auth_method=2\n"
        = Some
            ( [
                "mcp_enterprise_managed_auth";
                "idp";
                "token_endpoint_auth_method";
              ],
              "invalid type: integer `2`, expected enum \
               McpEmaTokenEndpointAuthMethod" )
     && err_path
          "[mcp_enterprise_managed_auth.idp]\nissuer='https://idp.example'\n\
           client_id='idp'\ntoken_endpoint_auth_method=2026-01-02\n"
        = Some
            ( [
                "mcp_enterprise_managed_auth";
                "idp";
                "token_endpoint_auth_method";
              ],
              "unknown variant `2026-01-02`, expected \
               `client_secret_basic` or `client_secret_post`" )
     && err_path
          "[mcp_servers.enterprise]\nurl='https://resource.example'\n\
           [mcp_servers.enterprise.oauth]\ntoken_endpoint_auth_method=2\n"
        = Some
            ( [
                "mcp_servers";
                "enterprise";
                "oauth";
                "token_endpoint_auth_method";
              ],
              "invalid type: integer `2`, expected enum \
               McpEmaTokenEndpointAuthMethod" )
     && err_path
          "[mcp_servers.enterprise]\nurl='https://resource.example'\n\
           [mcp_servers.enterprise.oauth]\n\
           token_endpoint_auth_method='private_key_jwt'\n"
        = Some
            ( [
                "mcp_servers";
                "enterprise";
                "oauth";
                "token_endpoint_auth_method";
              ],
              "unknown variant `private_key_jwt`, expected \
               `client_secret_basic` or `client_secret_post`" )
     (* typed decoders carry the same wording, incl. the datetime
        arm, and no longer drop a bogus oauth method to None *)
     && Ext.decode_browser_use_config
          (T.Table
             [
               ( "default_origin_policy",
                 T.Table
                   [ ("access", T.Datetime ("2026-01-02", T.Local_date)) ] );
             ])
        = Error "unknown variant `2026-01-02`, expected `allow` or `deny`"
     && Ext.decode_computer_use_config
          (T.Table [ ("default_app_access", T.Integer 2L) ])
        = Error
            "invalid type: integer `2`, expected enum \
             AllowDenyRequirementToml"
     && Mcp.decode_oauth
          (T.Table
             [
               ( "oauth",
                 T.Table
                   [ ("token_endpoint_auth_method", T.String "bogus") ] );
             ])
        = Error
            "unknown variant `bogus`, expected `client_secret_basic` or \
             `client_secret_post`"
     && Mcp.decode_oauth
          (T.Table
             [
               ( "oauth",
                 T.Table
                   [
                     ( "token_endpoint_auth_method",
                       T.Datetime ("2026-01-02", T.Local_date) );
                   ] );
             ])
        = Error
            "unknown variant `2026-01-02`, expected `client_secret_basic` \
             or `client_secret_post`"
     && Mcp.decode_oauth
          (T.Table
             [
               ( "oauth",
                 T.Table [ ("token_endpoint_auth_method", T.Integer 2L) ] );
             ])
        = Error
            "invalid type: integer `2`, expected enum \
             McpEmaTokenEndpointAuthMethod"
     && (match
           Mcp.decode_oauth
             (T.Table
                [
                  ( "oauth",
                    T.Table
                      [
                        ( "token_endpoint_auth_method",
                          T.String "client_secret_post" );
                      ] );
                ])
         with
         | Ok (Some oauth) ->
             oauth.Mcp.token_endpoint_auth_method
             = Some Mcp.Client_secret_post
         | _ -> false)
     && Mcp.decode_enterprise_managed_auth
          (T.Table
             [
               ( "idp",
                 T.Table
                   [
                     ("issuer", T.String "i");
                     ("client_id", T.String "c");
                     ("token_endpoint_auth_method", T.String "bogus");
                   ] );
             ])
        = Error
            "unknown variant `bogus`, expected `client_secret_basic` or \
             `client_secret_post`"
     && EmaAuth.decode_idp
          (T.Table
             [
               ("issuer", T.String "i");
               ("client_id", T.String "c");
               ( "token_endpoint_auth_method",
                 T.Datetime ("2026-01-02", T.Local_date) );
             ])
        = Error
            "unknown variant `2026-01-02`, expected `client_secret_basic` \
             or `client_secret_post`");

  check "round77 hook network enums decode wording"
    (let module M =
       Codex_config.Codex_config_hook_network_thread_store_toml
     in
     let unknown variants v =
       "unknown variant `" ^ v ^ "`, expected "
       ^ (match variants with
          | [ one ] -> "`" ^ one ^ "`"
          | [ first; second ] -> "`" ^ first ^ "` or `" ^ second ^ "`"
          | many ->
              "one of "
              ^ String.concat ", " (List.map (fun x -> "`" ^ x ^ "`") many))
     in
     let enum_arms name variants decode to_string of_string encode debug
         debugs =
       List.for_all2
         (fun v d ->
           (match decode (T.String v) with
            | Ok decoded ->
                to_string decoded = v && debug decoded = d
                && encode decoded = T.String v
                && decode (encode decoded) = Ok decoded
            | Error _ -> false)
           && (match of_string v with
               | Some decoded -> to_string decoded = v
               | None -> false))
         variants debugs
       && decode (T.String "bogus") = Error (unknown variants "bogus")
       && decode (T.String "") = Error (unknown variants "")
       && decode (T.Datetime ("2026-01-02", T.Local_date))
          = Error (unknown variants "2026-01-02")
       && decode (T.Integer 2L)
          = Error ("invalid type: integer `2`, expected enum " ^ name)
       && decode (T.Boolean true)
          = Error ("invalid type: boolean `true`, expected enum " ^ name)
       && decode (T.Float 1.5)
          = Error
              ("invalid type: floating point `1.5`, expected enum " ^ name)
       && decode (T.Array [])
          = Error ("invalid type: sequence, expected enum " ^ name)
       && decode (T.Table [])
          = Error ("invalid type: map, expected enum " ^ name)
     in
     enum_arms "HookFailurePolicy" [ "continue"; "block" ]
       M.decode_hook_failure_policy M.hook_failure_policy_to_string
       M.hook_failure_policy_of_string M.encode_hook_failure_policy
       M.hook_failure_policy_debug [ "Continue"; "Block" ]
     && enum_arms "NetworkDomainPermissionToml" [ "allow"; "deny" ]
          M.decode_network_domain_permission
          M.network_domain_permission_to_string
          M.network_domain_permission_of_string
          M.encode_network_domain_permission
          M.network_domain_permission_debug [ "Allow"; "Deny" ]
     && enum_arms "NetworkUnixSocketPermissionToml" [ "allow"; "deny" ]
          M.decode_network_unix_socket_permission
          M.network_unix_socket_permission_to_string
          M.network_unix_socket_permission_of_string
          M.encode_network_unix_socket_permission
          M.network_unix_socket_permission_debug [ "Allow"; "Deny" ]
     && enum_arms "NetworkMode" [ "limited"; "full" ] M.decode_network_mode
          M.network_mode_to_string M.network_mode_of_string
          M.encode_network_mode M.network_mode_debug [ "Limited"; "Full" ]
     (* case / Rust-name / other-surface spellings are not aliases *)
     && M.decode_hook_failure_policy (T.String "Block")
        = Error "unknown variant `Block`, expected `continue` or `block`"
     && M.decode_hook_failure_policy (T.String "deny")
        = Error "unknown variant `deny`, expected `continue` or `block`"
     && M.decode_network_domain_permission (T.String "Allow")
        = Error "unknown variant `Allow`, expected `allow` or `deny`"
     && M.decode_network_unix_socket_permission (T.String "none")
        = Error "unknown variant `none`, expected `allow` or `deny`"
     && M.decode_network_mode (T.String "Limited")
        = Error "unknown variant `Limited`, expected `limited` or `full`"
     && M.decode_network_mode (T.String "read-only")
        = Error "unknown variant `read-only`, expected `limited` or `full`");

  check "round77 hook network thread-store defaults display ord"
    (let module M =
       Codex_config.Codex_config_hook_network_thread_store_toml
     in
     M.default_hook_failure_policy = M.Continue
     && M.encode_hook_failure_policy M.default_hook_failure_policy
        = T.String "continue"
     && M.default_network_mode = M.Full
     && M.encode_network_mode M.default_network_mode = T.String "full"
     (* Display exists only for the two permission enums *)
     && List.map M.network_domain_permission_display
          [ M.Domain_allow; M.Domain_deny ]
        = [ "allow"; "deny" ]
     && List.map M.network_unix_socket_permission_display
          [ M.Socket_allow; M.Socket_deny ]
        = [ "allow"; "deny" ]
     (* derived Ord is declaration order *)
     && M.network_domain_permission_compare M.Domain_allow M.Domain_deny < 0
     && M.network_domain_permission_compare M.Domain_deny M.Domain_allow > 0
     && M.network_domain_permission_compare M.Domain_allow M.Domain_allow
        = 0
     && M.network_unix_socket_permission_compare M.Socket_allow
          M.Socket_deny
        < 0
     && M.network_unix_socket_permission_compare M.Socket_deny
          M.Socket_allow
        > 0
     (* allows_method: Full everything, Limited GET/HEAD/OPTIONS *)
     && List.for_all
          (M.network_mode_allows_method M.Full)
          [ "GET"; "HEAD"; "OPTIONS"; "POST"; "PUT"; "DELETE"; "get"; "" ]
     && List.for_all
          (M.network_mode_allows_method M.Limited)
          [ "GET"; "HEAD"; "OPTIONS" ]
     && List.for_all
          (fun m -> not (M.network_mode_allows_method M.Limited m))
          [ "POST"; "PUT"; "PATCH"; "DELETE"; "get"; "Get"; "" ]
     (* ThreadStoreToml typed decode / encode / Debug *)
     && M.decode_thread_store (T.Table [ ("type", T.String "local") ])
        = Ok M.Local
     && M.decode_thread_store
          (T.Table
             [
               ("type", T.String "local");
               ("bogus", T.Integer 1L);
               ("id", T.Integer 1L);
             ])
        = Ok M.Local
     && M.decode_thread_store
          (T.Table
             [ ("type", T.String "in_memory"); ("id", T.String "x") ])
        = Ok (M.In_memory { id = "x" })
     && M.decode_thread_store
          (T.Table
             [
               ("id", T.Datetime ("2026-01-02", T.Local_date));
               ("type", T.String "in_memory");
               ("bogus", T.Boolean true);
             ])
        = Ok (M.In_memory { id = "2026-01-02" })
     && M.encode_thread_store M.Local
        = T.Table [ ("type", T.String "local") ]
     && M.encode_thread_store (M.In_memory { id = "x" })
        = T.Table
            [ ("type", T.String "in_memory"); ("id", T.String "x") ]
     && M.decode_thread_store (M.encode_thread_store M.Local) = Ok M.Local
     && M.decode_thread_store
          (M.encode_thread_store (M.In_memory { id = "y" }))
        = Ok (M.In_memory { id = "y" })
     && M.thread_store_debug M.Local = "Local"
     && M.thread_store_debug (M.In_memory { id = "x" })
        = "InMemory { id: \"x\" }"
     && M.thread_store_tag M.Local = "local"
     && M.thread_store_tag (M.In_memory { id = "x" }) = "in_memory"
     (* tag errors beat buffered content errors *)
     && M.decode_thread_store (T.Table []) = Error "missing field `type`"
     && M.decode_thread_store (T.Table [ ("id", T.Integer 1L) ])
        = Error "missing field `type`"
     && M.decode_thread_store
          (T.Table
             [ ("type", T.String "bogus"); ("id", T.Integer 1L) ])
        = Error "unknown variant `bogus`, expected `local` or `in_memory`"
     && M.decode_thread_store
          (T.Table
             [ ("type", T.String "in-memory"); ("id", T.String "x") ])
        = Error
            "unknown variant `in-memory`, expected `local` or `in_memory`"
     && M.decode_thread_store
          (T.Table
             [ ("type", T.Datetime ("2026-01-02", T.Local_date)) ])
        = Error
            "unknown variant `2026-01-02`, expected `local` or `in_memory`"
     && M.decode_thread_store (T.Table [ ("type", T.Integer 2L) ])
        = Error "invalid type: integer `2`, expected a string"
     && M.decode_thread_store (T.Table [ ("type", T.Boolean true) ])
        = Error "invalid type: boolean `true`, expected a string"
     && M.decode_thread_store (T.Table [ ("type", T.Array []) ])
        = Error "invalid type: sequence, expected a string"
     (* duplicated tag / id are not first-wins *)
     && M.decode_thread_store
          (T.Table
             [
               ("type", T.String "local");
               ("type", T.String "in_memory");
               ("id", T.String "x");
             ])
        = Error "duplicate field `type`"
     && M.decode_thread_store
          (T.Table
             [ ("type", T.String "bogus"); ("type", T.String "local") ])
        = Error "duplicate field `type`"
     && M.decode_thread_store
          (T.Table
             [
               ("type", T.String "in_memory");
               ("id", T.String "x");
               ("id", T.String "y");
             ])
        = Error "duplicate field `id`"
     && M.decode_thread_store
          (T.Table
             [
               ("type", T.String "in_memory");
               ("id", T.Integer 1L);
               ("id", T.String "y");
             ])
        = Error "invalid type: integer `1`, expected a string"
     && M.decode_thread_store (T.Table [ ("type", T.String "in_memory") ])
        = Error "missing field `id`"
     && M.decode_thread_store
          (T.Table
             [ ("type", T.String "in_memory"); ("id", T.Boolean true) ])
        = Error "invalid type: boolean `true`, expected a string"
     && M.decode_thread_store (T.String "local")
        = Error
            "invalid type: string \"local\", expected internally tagged \
             enum ThreadStoreToml"
     && M.decode_thread_store (T.Integer 2L)
        = Error
            "invalid type: integer `2`, expected internally tagged enum \
             ThreadStoreToml"
     && M.decode_thread_store (T.Array [])
        = Error
            "invalid type: sequence, expected internally tagged enum \
             ThreadStoreToml");

  check "round77 hook network thread-store config wiring"
    (let err_path src =
       match T.parse src with
       | Error _ -> Some ([ "parse" ], "parse error")
       | Ok root -> (
           match Ty.decode root with
           | Ok _ -> None
           | Error e -> Some (e.Ty.path, e.Ty.message))
     in
     let err_root root =
       match Ty.decode root with
       | Ok _ -> None
       | Error e -> Some (e.Ty.path, e.Ty.message)
     in
     (* hooks onFailure: derive wording at the flatten path *)
     err_path
       "[[hooks.PreToolUse]]\n[[hooks.PreToolUse.hooks]]\ntype='command'\n\
        command='c'\nonFailure=2\n"
     = Some
         ( [ "hooks" ],
           "invalid type: integer `2`, expected enum HookFailurePolicy" )
     && err_path
          "[[hooks.PreToolUse]]\n[[hooks.PreToolUse.hooks]]\n\
           type='mcp_tool'\nserver='s'\ntool='t'\nonFailure=true\n"
        = Some
            ( [ "hooks" ],
              "invalid type: boolean `true`, expected enum \
               HookFailurePolicy" )
     && err_path
          "[[hooks.PreToolUse]]\n[[hooks.PreToolUse.hooks]]\ntype='command'\n\
           command='c'\nonFailure=2026-01-02\n"
        = Some
            ( [ "hooks" ],
              "unknown variant `2026-01-02`, expected `continue` or \
               `block`" )
     && err_path
          "[[hooks.PreToolUse]]\n[[hooks.PreToolUse.hooks]]\ntype='command'\n\
           command='c'\nonFailure='block'\n\
           [[hooks.PreToolUse.hooks]]\ntype='mcp_tool'\nserver='s'\n\
           tool='t'\nonFailure='continue'\n"
        = None
     && err_path
          "[[hooks.PreToolUse]]\n[[hooks.PreToolUse.hooks]]\n\
           type=2026-01-02\n"
        = Some
            ( [ "hooks" ],
              "unknown variant `2026-01-02`, expected one of `command`, \
               `mcp_tool`, `prompt`, `agent`" )
     && err_root
          (T.Table
             [
               ( "hooks",
                 T.Table
                   [
                     ( "PreToolUse",
                       T.Array
                         [
                           T.Table
                             [
                               ( "hooks",
                                 T.Array
                                   [
                                     T.Table
                                       [
                                         ("type", T.String "command");
                                         ("type", T.String "prompt");
                                         ("command", T.String "c");
                                       ];
                                   ] );
                             ];
                         ] );
                   ] );
             ])
        = Some ([ "hooks" ], "duplicate field `type`")
     && err_root
          (T.Table
             [
               ( "hooks",
                 T.Table
                   [
                     ( "PreToolUse",
                       T.Array
                         [
                           T.Table
                             [
                               ( "hooks",
                                 T.Array
                                   [
                                     T.Table
                                       [
                                         ("type", T.String "command");
                                         ("command", T.String "c");
                                         ("onFailure", T.String "block");
                                         ("onFailure", T.String "continue");
                                       ];
                                   ] );
                             ];
                         ] );
                   ] );
             ])
        = Some ([ "hooks" ], "duplicate field `onFailure`")
     (* permissions network mode / domains / unix_sockets *)
     && err_path "[permissions.build.network]\nmode=2\n"
        = Some
            ( [ "permissions" ],
              "invalid type: integer `2`, expected enum NetworkMode" )
     && err_path "[permissions.build.network]\nmode=2026-01-02\n"
        = Some
            ( [ "permissions" ],
              "unknown variant `2026-01-02`, expected `limited` or `full`" )
     && err_path "[permissions.build.network.domains]\n'a.com'=2\n"
        = Some
            ( [ "permissions" ],
              "invalid type: integer `2`, expected enum \
               NetworkDomainPermissionToml" )
     && err_path "[permissions.build.network.domains]\n'a.com'=2026-01-02\n"
        = Some
            ( [ "permissions" ],
              "unknown variant `2026-01-02`, expected `allow` or `deny`" )
     && err_path "[permissions.build.network.unix_sockets]\n'/s'=true\n"
        = Some
            ( [ "permissions" ],
              "invalid type: boolean `true`, expected enum \
               NetworkUnixSocketPermissionToml" )
     && err_path
          "[permissions.build.network.unix_sockets]\n'/s'=2026-01-02\n"
        = Some
            ( [ "permissions" ],
              "unknown variant `2026-01-02`, expected `allow` or `deny`" )
     && err_path
          "[permissions.build.network]\nmode='limited'\n\
           [permissions.build.network.domains]\n'a.com'='allow'\n\
           'b.com'='deny'\n\
           [permissions.build.network.unix_sockets]\n'/s'='allow'\n"
        = None
     (* experimental_thread_store wiring *)
     && err_path "[experimental_thread_store]\ntype=2\n"
        = Some
            ( [ "experimental_thread_store"; "type" ],
              "invalid type: integer `2`, expected a string" )
     && err_path "[experimental_thread_store]\ntype=2026-01-02\n"
        = Some
            ( [ "experimental_thread_store"; "type" ],
              "unknown variant `2026-01-02`, expected `local` or \
               `in_memory`" )
     && err_path
          "[experimental_thread_store]\ntype='in_memory'\nid=2026-01-02\n"
        = None
     && err_path "[experimental_thread_store]\ntype='local'\n" = None
     && err_root
          (T.Table
             [
               ( "experimental_thread_store",
                 T.Table
                   [
                     ("type", T.String "in_memory");
                     ("id", T.String "x");
                     ("id", T.String "y");
                   ] );
             ])
        = Some ([ "experimental_thread_store" ], "duplicate field `id`")
     && err_root
          (T.Table
             [
               ( "experimental_thread_store",
                 T.Table
                   [
                     ("type", T.String "local");
                     ("type", T.String "local");
                   ] );
             ])
        = Some ([ "experimental_thread_store" ], "duplicate field `type`")
     (* typed decoders carry the same wording, incl. datetime and
        duplicate arms *)
     && Hooks.decode_handler_json
          [
            ("type", Hooks.Json_string "command");
            ("command", Hooks.Json_string "c");
            ("onFailure", Hooks.Json_string "deny");
          ]
        = Error "unknown variant `deny`, expected `continue` or `block`"
     && Hooks.decode_handler_json
          [
            ("type", Hooks.Json_string "mcp_tool");
            ("server", Hooks.Json_string "s");
            ("tool", Hooks.Json_string "t");
            ("onFailure", Hooks.Json_string "bogus");
          ]
        = Error "unknown variant `bogus`, expected `continue` or `block`"
     && Hooks.decode_handler_json
          [
            ("type", Hooks.Json_string "command");
            ("command", Hooks.Json_string "c");
            ("onFailure", Hooks.Json_string "block");
            ("onFailure", Hooks.Json_string "continue");
          ]
        = Error "duplicate field `onFailure`"
     && Hooks.decode_handler_json
          [
            ("type", Hooks.Json_string "command");
            ("command", Hooks.Json_string "c");
            ("onFailure", Hooks.Json_string "bogus");
            ("onFailure", Hooks.Json_string "block");
          ]
        = Error "unknown variant `bogus`, expected `continue` or `block`"
     && Hooks.decode_handler_json
          [
            ("type", Hooks.Json_string "command");
            ("type", Hooks.Json_string "prompt");
            ("command", Hooks.Json_string "c");
          ]
        = Error "duplicate field `type`"
     && Hooks.decode_handler_json [ ("type", Hooks.Json_string "bogus") ]
        = Error
            "unknown variant `bogus`, expected one of `command`, \
             `mcp_tool`, `prompt`, `agent`"
     && Ppt.decode_network
          (T.Table [ ("mode", T.Datetime ("2026-01-02", T.Local_date)) ])
        = Error
            "unknown variant `2026-01-02`, expected `limited` or `full`"
     && Ppt.decode_network
          (T.Table
             [
               ( "domains",
                 T.Table
                   [ ("a.com", T.Datetime ("2026-01-02", T.Local_date)) ] );
             ])
        = Error "unknown variant `2026-01-02`, expected `allow` or `deny`"
     && Ppt.decode_network
          (T.Table
             [
               ( "unix_sockets",
                 T.Table
                   [ ("/s", T.Datetime ("2026-01-02", T.Local_date)) ] );
             ])
        = Error "unknown variant `2026-01-02`, expected `allow` or `deny`"
     && (match
           T.parse "[domains]\n'example.com' = 2026-01-02\n"
         with
         | Ok v ->
             Ext.decode_application_network v
             = Error
                 "unknown variant `2026-01-02`, expected `allow` or `deny`"
         | Error _ -> false));

  Printf.printf "%d checks, %d failures\n%!" !checks !failures;
  if !failures > 0 then exit 1
