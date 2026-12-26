(* Upstream unit-test assertion-semantics pins for the
   remaining claimed utils crates whose bodies live in this
   partition: elapsed (4 fns), oss (4), process (1,
   windows-only), rustls-provider (2 integration),
   plugins (9), model-facing-id (10 integration) and cli
   (28): 58 cases, a separate series beside the 640-case
   registry and the earlier unit series, same convention.
   This closes the round-5 long-tail list (approval-presets
   and redacted-string have 0 upstream tests;
   output-truncation stays protocol+provider owned).
   Input -> output/state/error semantics only; no upstream
   test code is transcribed.

   Lion four-class split of the 58:
   - pure semantic (A): elapsed arms, oss default models,
     plugin schema status inside discovery, model-facing-id
     pools/snapshots/known outputs, cli legacy keys /
     guardian positions / TOML values / usage accounting /
     env display / resume hints / sandbox mapping / shared
     worktree inheritance;
   - mock IO (B): oss readiness over injected provider ops
     (mock point outside the gate; error kind+wording
     asserted exactly), plugin manifest discovery over a
     real temp filesystem through the production facts
     boundary, rustls install/preserve over the injected
     process global;
   - blocked (C): 1 sub-arm -- the process crate's real
     Windows console probe (DETACHED_PROCESS parent,
     GetConsoleWindow) needs a Windows host; the
     CREATE_NO_WINDOW decision and flag-retention arms run
     here, the console observation does not and is not
     claimed;
   - implementation detail (D): serde_json round-trip of
     model-facing ids/snapshots is serializer-side, pinned
     by exact field values (salt/ordinal/value and
     version/seed/salt/next_ordinal kept separate).

   Negative probes ride inside the checks: unknown oss
   provider never evaluates the base_url gate, symlinked /
   non-regular plugin manifests fail closed before lower
   precedence, unsupported snapshot version and empty salt
   are rejected, analytics opt-out suppresses every counter,
   unknown -c fields are not hidden by malformed entries,
   extra guardian positional fields are rejected, env
   values never appear in the display. *)

module Blocking = Codex_config.Codex_config_blocking_lru_cache
module Home = Codex_config.Codex_config_home_directory
module Capped = Codex_config.Codex_config_capped_output_buffer
module Rustls = Codex_config.Codex_config_rustls_provider
module Plugins = Codex_config.Codex_config_plugin_namespace
module Feature = Codex_config.Codex_config_feature_configs
module Cli = Codex_config.Codex_config_cli_config_overrides
module Toml = Codex_config.Codex_toml

let results : (string, bool) Hashtbl.t = Hashtbl.create 128

let check name ok =
  Hashtbl.replace results name ok;
  if not ok then Printf.printf "FAIL %s\n%!" name

(* ---------- utils/elapsed (4) ---------- *)

let () =
  check "test_format_duration_subsecond"
    (Blocking.format_duration_secs_nanos 0L 250_000_000 = "250ms"
     && Blocking.format_duration_secs_nanos 0L 0 = "0ms"
     && Blocking.format_duration_secs_nanos 0L 999_999_999 = "999ms");
  check "test_format_duration_seconds"
    (Blocking.format_elapsed_millis 1_500L = "1.50s"
     && Blocking.format_elapsed_millis 59_999L = "60.00s"
     && Blocking.format_elapsed_millis 1_000L = "1.00s");
  check "test_format_duration_minutes"
    (Blocking.format_elapsed_millis 75_000L = "1m 15s"
     && Blocking.format_elapsed_millis 60_000L = "1m 00s"
     && Blocking.format_elapsed_millis 3_601_000L = "60m 01s");
  check "test_format_duration_one_hour_has_space"
    (Blocking.format_elapsed_millis 3_600_000L = "60m 00s")

(* ---------- utils/oss (4) ---------- *)

let oss_ops_fail =
  { Blocking.lmstudio_ensure_ready =
      (fun _ _ -> Error (Home.io_error Home.Kind_other "lm down"));
    ollama_connect =
      (fun _ -> Error (Home.io_error Home.Kind_other "no conn"));
    ollama_ensure_responses_supported = (fun _ -> Ok ());
    ollama_ensure_ready = (fun _ _ -> Ok ()) }

let oss_error result =
  match result with
  | Error e -> Some (e.Home.kind, e.Home.message)
  | Ok () -> None

let () =
  let provider =
    { Blocking.oss_provider_present = true; oss_base_url = None }
  in
  check "missing_base_url_preserves_provider_errors"
    (oss_error
       (Blocking.ensure_oss_provider_ready oss_ops_fail
          Blocking.ollama_oss_provider_id provider None)
     = Some (Home.Kind_invalid_data, "oss provider must have a base_url")
     && oss_error
          (Blocking.ensure_oss_provider_ready oss_ops_fail
             Blocking.lmstudio_oss_provider_id provider None)
        = Some
            ( Home.Kind_other,
              "OSS setup failed: oss provider must have a base_url" )
     (* negative: unknown provider is Ok and never gates *)
     && Blocking.ensure_oss_provider_ready oss_ops_fail "unknown"
          { Blocking.oss_provider_present = false; oss_base_url = None }
          None
        = Ok ()
     (* missing provider: NotFound, wrapped only for lmstudio *)
     && oss_error
          (Blocking.ensure_oss_provider_ready oss_ops_fail
             Blocking.ollama_oss_provider_id
             { Blocking.oss_provider_present = false; oss_base_url = None }
             None)
        = Some (Home.Kind_not_found, "Built-in provider ollama not found"));
  check "test_get_default_model_for_provider_lmstudio"
    (Blocking.get_default_model_for_oss_provider
       Blocking.lmstudio_oss_provider_id
     = Some "openai/gpt-oss-20b");
  check "test_get_default_model_for_provider_ollama"
    (Blocking.get_default_model_for_oss_provider
       Blocking.ollama_oss_provider_id
     = Some "gpt-oss:20b");
  check "test_get_default_model_for_provider_unknown"
    (Blocking.get_default_model_for_oss_provider "unknown-provider" = None
     && Blocking.get_default_model_for_oss_provider "" = None
     && Blocking.get_default_model_for_oss_provider "Ollama" = None)

(* ---------- utils/process (1, windows-only) ---------- *)

let () =
  (* Decision arms run; the real detached-console probe is
     blocked on a Windows host (class C, see header). *)
  let win = Capped.background_command_decision true "probe.exe" in
  let posix = Capped.background_command_decision false "probe" in
  check "background_commands_have_no_console_under_detached_parent"
    (win.Capped.command_creation_flags = Some 0x0800_0000
     && win.Capped.command_program = "probe.exe"
     && posix.Capped.command_creation_flags = None
     && Capped.retain_create_no_window 0x0000_0008
        = 0x0800_0008)

(* ---------- utils/rustls-provider (2) ---------- *)

let () =
  check "ensure_provider_installs_ecdsa_p521_sha512_support"
    (let init = Rustls.rustls_provider_init_new () in
     let global = Rustls.rustls_global_new () in
     Rustls.ensure_rustls_crypto_provider init global;
     (* Once: a second call is a no-op *)
     Rustls.ensure_rustls_crypto_provider init global;
     match Rustls.get_default global with
     | Some provider ->
         Rustls.provider_supports_required_signature_scheme provider
     | None -> false);
  check "ensure_provider_preserves_preinstalled_provider"
    (let init = Rustls.rustls_provider_init_new () in
     let global = Rustls.rustls_global_new () in
     let preinstalled =
       { Rustls.provider_name = "aws-lc-rs";
         provider_supported_schemes = [] }
     in
     let installed = Rustls.install_default global preinstalled in
     Rustls.ensure_rustls_crypto_provider init global;
     installed = Ok ()
     &&
     match Rustls.get_default global with
     | Some provider ->
         provider = preinstalled
         && not
              (Rustls.provider_supports_required_signature_scheme
                 provider)
     | None -> false)

(* ---------- utils/plugins (9) ---------- *)

let plugin_tmp_counter = ref 0

let fresh_dir () =
  incr plugin_tmp_counter;
  let dir =
    Filename.concat (Filename.get_temp_dir_name ())
      (Printf.sprintf "occx-plugins-%d-%d" (Unix.getpid ())
         !plugin_tmp_counter)
  in
  Unix.mkdir dir 0o755;
  dir

let mkdir_p path =
  let rec go p =
    if p = "/" || p = "." || Sys.file_exists p then ()
    else begin
      go (Filename.dirname p);
      Unix.mkdir p 0o755
    end
  in
  go path

let write_file path contents =
  mkdir_p (Filename.dirname path);
  let oc = open_out_bin path in
  output_string oc contents;
  close_out oc

let plugin_facts : Plugins.manifest_facts =
  { Plugins.symlink_metadata =
      (fun path ->
        try
          let st = Unix.lstat path in
          Ok
            (match st.Unix.st_kind with
             | Unix.S_REG -> Plugins.Manifest_regular_file
             | Unix.S_DIR -> Plugins.Manifest_directory
             | Unix.S_LNK -> Plugins.Manifest_symlink
             | _ -> Plugins.Manifest_other)
        with Unix.Unix_error (Unix.ENOENT, _, _) ->
          Error (Home.io_error Home.Kind_not_found "not found"));
    read_to_string =
      (fun path ->
        try
          let ic = open_in_bin path in
          let contents =
            really_input_string ic (in_channel_length ic)
          in
          close_in ic;
          Ok contents
        with _ -> Error (Home.io_error Home.Kind_other "unreadable")) }

let find_manifest root = Plugins.find_plugin_manifest_path plugin_facts root

let schema_manifest =
  Printf.sprintf "{\"$schema\":\"%s\",\"name\":\"sample\"}"
    Plugins.agent_plugin_schema_uri

let () =
  check "recognizes_schema_declared_root_plugin_manifest"
    (let tmp = fresh_dir () in
     let root = tmp ^ "/plugins/portable" in
     write_file (root ^ "/skills/search/SKILL.md") "skill";
     write_file (root ^ "/plugin.json") schema_manifest;
     find_manifest root = Some (root ^ "/plugin.json")
     (* unsupported schema under the prefix also wins *)
     && (write_file (root ^ "/plugin.json")
           "{\"$schema\":\"https://agent-plugins.org/schemas/9.9.9/plugin.schema.json\"}";
         find_manifest root = Some (root ^ "/plugin.json")));
  check "ignores_unrelated_root_plugin_manifest_before_legacy_fallback"
    (let tmp = fresh_dir () in
     let root = tmp ^ "/plugins/sample" in
     write_file (root ^ "/.codex-plugin/plugin.json") "{\"name\":\"sample\"}";
     write_file (root ^ "/plugin.json") "{\"name\":\"npm-package\"}";
     find_manifest root = Some (root ^ "/.codex-plugin/plugin.json"));
  check "rejects_nonregular_root_plugin_manifest"
    (let tmp = fresh_dir () in
     let root = tmp ^ "/plugins/sample" in
     mkdir_p (root ^ "/plugin.json");
     write_file (root ^ "/.codex-plugin/plugin.json") "{\"name\":\"sample\"}";
     find_manifest root = None);
  check "rejects_symlinked_root_plugin_manifest"
    (let tmp = fresh_dir () in
     let root = tmp ^ "/plugins/sample" in
     mkdir_p root;
     write_file (tmp ^ "/manifest.json") schema_manifest;
     Unix.symlink (tmp ^ "/manifest.json") (root ^ "/plugin.json");
     write_file (root ^ "/.codex-plugin/plugin.json") "{\"name\":\"sample\"}";
     find_manifest root = None);
  check "rejects_nonregular_legacy_plugin_manifest_before_lower_precedence_manifest"
    (let tmp = fresh_dir () in
     let root = tmp ^ "/plugins/sample" in
     mkdir_p (root ^ "/.codex-plugin/plugin.json");
     write_file (root ^ "/.claude-plugin/plugin.json") "{\"name\":\"sample\"}";
     find_manifest root = None);
  check "rejects_symlinked_legacy_plugin_manifest_before_lower_precedence_manifest"
    (let tmp = fresh_dir () in
     let root = tmp ^ "/plugins/sample" in
     mkdir_p (root ^ "/.codex-plugin");
     write_file (root ^ "/benign.json") "{\"name\":\"sample\"}";
     write_file (root ^ "/.claude-plugin/plugin.json") "{\"name\":\"sample\"}";
     Unix.symlink "../benign.json" (root ^ "/.codex-plugin/plugin.json");
     find_manifest root = None);
  check "rejects_symlinked_legacy_plugin_manifest_directory_before_lower_precedence_manifest"
    (let tmp = fresh_dir () in
     let root = tmp ^ "/plugins/sample" in
     write_file (tmp ^ "/manifest-directory/plugin.json")
       "{\"name\":\"sample\"}";
     write_file (root ^ "/.claude-plugin/plugin.json") "{\"name\":\"sample\"}";
     mkdir_p root;
     Unix.symlink (tmp ^ "/manifest-directory") (root ^ "/.codex-plugin");
     find_manifest root = None);
  check "rejects_symlinked_claude_manifest_before_cursor_manifest"
    (let tmp = fresh_dir () in
     let root = tmp ^ "/plugins/sample" in
     mkdir_p (root ^ "/.claude-plugin");
     write_file (root ^ "/benign.json") "{\"name\":\"sample\"}";
     write_file (root ^ "/.cursor-plugin/plugin.json") "{\"name\":\"sample\"}";
     Unix.symlink (root ^ "/benign.json")
       (root ^ "/.claude-plugin/plugin.json");
     find_manifest root = None);
  check "preserves_codex_claude_cursor_legacy_precedence"
    (let tmp = fresh_dir () in
     let root = tmp ^ "/plugins/sample" in
     let codex = root ^ "/.codex-plugin/plugin.json" in
     let claude = root ^ "/.claude-plugin/plugin.json" in
     let cursor = root ^ "/.cursor-plugin/plugin.json" in
     List.iter (fun p -> write_file p "{\"name\":\"sample\"}")
       [ codex; claude; cursor ];
     let first = find_manifest root = Some codex in
     Unix.unlink codex;
     let second = find_manifest root = Some claude in
     Unix.unlink claude;
     first && second && find_manifest root = Some cursor)

(* ---------- utils/model-facing-id (10) ---------- *)

let fetch state = Feature.generator21_fetch_next state

let fetch_n state n =
  let rec go state acc i =
    if i = 0 then (List.rev acc, state)
    else
      let id, state = fetch state in
      go state (id :: acc) (i - 1)
  in
  go state [] n

let display id = Feature.model_facing_id21_display id

let restored seed salt next =
  match
    Feature.generator21_restore
      { Feature.gs21_version = 1; gs21_seed = seed; gs21_salt = salt;
        gs21_next_ordinal = next }
  with
  | Ok state -> state
  | Error _ -> failwith "restore"

let () =
  check "exhausts_three_digit_ids_before_opening_the_six_digit_pool"
    (let state = Feature.generator21_new 42L "environment" in
     let ids, state = fetch_n state 1000 in
     let actual =
       List.sort String.compare (List.map display ids)
     in
     let expected =
       List.init 1000 (Printf.sprintf "environment%03d")
     in
     let next, _ = fetch state in
     actual = expected && display next = "environment825109");
  check "persisted_ids_keep_the_allocation_fields_separate"
    (let a =
       { Feature.mf21_salt = "env123"; mf21_ordinal = 8L;
         mf21_value = 0L }
     in
     let b =
       { Feature.mf21_salt = "env"; mf21_ordinal = 97L;
         mf21_value = 123_000L }
     in
     display a = "env123000" && display b = "env123000" && a <> b);
  check "an_allocated_id_recovers_the_next_value_without_a_generator_snapshot"
    (let original =
       Feature.generator21_starting_at 42L "item" 999L
     in
     let last, original = fetch original in
     let resumed =
       Feature.generator21_starting_at 42L "item"
         (Int64.succ last.Feature.mf21_ordinal)
     in
     let a, _ = fetch resumed in
     let b, _ = fetch original in
     last.Feature.mf21_ordinal = 999L
     && original.Feature.gs21_next_ordinal = 1000L && a = b);
  check "serialized_snapshots_resume_the_sequence"
    (List.for_all
       (fun next_ordinal ->
         let original = Feature.generator21_new (-1L) "env2" in
         let _, original = fetch_n original next_ordinal in
         let snapshot_ok =
           original
           = { Feature.gs21_version = 1;
               gs21_seed = 0x9e6e_7c74_2945_897eL; gs21_salt = "env2";
               gs21_next_ordinal = Int64.of_int next_ordinal }
         in
         let resumed =
           match Feature.generator21_restore original with
           | Ok s -> s
           | Error _ -> failwith "restore"
         in
         let a, _ = fetch_n resumed 1001 in
         let b, _ = fetch_n original 1001 in
         snapshot_ok && a = b)
       [ 437; 1000; 1437 ]);
  check "v1_known_outputs"
    (let seed = 0x1234_5678_9abc_def0L in
     let ids, _ = fetch_n (restored seed "environment" 0L) 8 in
     List.map display ids
     = List.map
         (fun d -> "environment" ^ d)
         [ "895"; "930"; "155"; "141"; "916"; "912"; "678"; "430" ]
     &&
     let id, _ = fetch (restored seed "environment" 1605L) in
     display id = "environment765577");
  check "v1_known_outputs_at_every_pool_boundary"
    (let seed = 0x1234_5678_9abc_def0L in
     List.for_all
       (fun (boundary, last, first) ->
         let state = restored seed "env" (Int64.pred boundary) in
         let last_id, state = fetch state in
         let resumed =
           match Feature.generator21_restore state with
           | Ok s -> s
           | Error _ -> failwith "restore"
         in
         let next, _ = fetch state in
         let resumed_next, _ = fetch resumed in
         display last_id = "env" ^ last
         && display next = "env" ^ first && resumed_next = next)
       [ (1_000L, "553", "661326");
         (1_000_000L, "753874", "286136338");
         (1_000_000_000L, "839882170", "813648058018");
         (1_000_000_000_000L, "634462456979", "134726697070558");
         ( 1_000_000_000_000_000L, "326088534089890",
           "563366069705075074" );
         ( 1_000_000_000_000_000_000L, "633936232025849076",
           "012827849051678362461" ) ]);
  check "salts_derive_the_seed_stored_in_snapshots"
    (List.for_all
       (fun (seed, salt, derived) ->
         Feature.generator21_new seed salt
         = { Feature.gs21_version = 1; gs21_seed = derived;
             gs21_salt = salt; gs21_next_ordinal = 0L })
       [ (42L, "environment", 0xc9b5_d0ac_9722_ea42L);
         (42L, "context-window", 0x2747_db8a_6513_485bL);
         (43L, "environment", 0x70aa_a9fd_4bf2_6e41L) ]);
  check "wraps_after_the_last_u64_ordinal"
    (let state = restored 17L "env" (-1L) in
     let id, state = fetch state in
     let digits =
       String.sub (display id) 3 (String.length (display id) - 3)
     in
     let value = Int64.of_string digits in
     let first = restored 17L "env" 0L in
     let a, state_a = fetch state in
     let b, state_b = fetch first in
     Int64.unsigned_compare value 1_000_000_000_000_000_000L >= 0
     && state = first && a = b && state_a = state_b);
  check "rejects_unsupported_snapshot_versions"
    (Feature.generator21_restore
       { Feature.gs21_version = 2; gs21_seed = 0L; gs21_salt = "env";
         gs21_next_ordinal = 0L }
     = Error (Feature.Unsupported_version21 2));
  check "rejects_empty_salts_on_restore"
    (Feature.generator21_restore
       { Feature.gs21_version = 1; gs21_seed = 42L; gs21_salt = "";
         gs21_next_ordinal = 0L }
     = Error Feature.Invalid_salt21)

(* ---------- utils/cli (28) ---------- *)

let overrides raw = { Cli.raw_overrides = raw }

let () =
  check "legacy_override_labels_mask_names_and_deduplicate_spellings"
    (Cli.legacy_keys
       (overrides
          [ "mcp_servers.dev.env.SECRET=x";
            "mcp_servers.dev.http_headers_helper_env_vars=[]";
            "mcp_servers = { 'example.org' = { env = { OTHER = 'value' } } }";
            "use_legacy_landlock=true";
            "tui.whimsy=false";
            "hooks.Stop=[{hooks=[{command_windows='example'}]}]";
            "permissions.local.filesystem = { '/tmp/example' = 'read' }";
            "skills.config = [{path='example', enabled=true}]";
            "features = {'guardianv3.shadow_enabled'=true, 'guardianv2.thread_context'=false}";
            "profiles.dev.features = {'guardianv3.shadow_enabled'=true}" ])
     = Ok
         [ "features.guardianv2.thread_context";
           "features.guardianv3.shadow_enabled";
           "features.use_legacy_landlock";
           "hooks.Stop.hooks.command_windows";
           "mcp_servers.*.env.*";
           "mcp_servers.*.http_headers_helper_env_vars";
           "permissions.*.filesystem.*";
           "profiles.*.features.guardianv3.shadow_enabled";
           "skills.config.enabled"; "skills.config.path";
           "tui.effects.starfield" ]);
  check "malformed_overrides_do_not_hide_unknown_fields"
    (match
       Cli.legacy_keys
         (overrides [ "missing-equals"; "future_setting=true" ])
     with
     | Error message ->
         let needle = "unknown configuration field `future_setting`" in
         let rec contains i =
           i + String.length needle <= String.length message
           && (String.sub message i (String.length needle) = needle
               || contains (i + 1))
         in
         contains 0
     | Ok _ -> false);
  check "guardian_positions_follow_the_frozen_field_order"
    (let raw =
       overrides
         [ "features.guardianv3=[512,true,true,true,['route',100],{retrieval_instructions='read'},1]" ]
     in
     (match Cli.parse_overrides raw with
      | Ok [ (_, Toml.Array items) ] -> (
          match List.nth items 4 with
          | Toml.Table entries ->
              List.assoc_opt "batch_timeout_ms" entries
              = Some (Toml.Integer 100L)
          | _ -> false)
      | _ -> false)
     && (match Cli.legacy_keys raw with
         | Ok keys ->
             List.mem
               "features.guardianv3.housekeeper.batch_timeout_ms" keys
         | Error _ -> false)
     && (match
           Cli.legacy_keys
             (overrides
                [ "profiles.dev.features.guardianv3.reviewer=['read',true]" ])
         with
         | Error _ -> true
         | Ok _ -> false));
  check "parses_basic_scalar"
    (Cli.parse_toml_value "42" = Ok (Toml.Integer 42L));
  check "parses_bool"
    (Cli.parse_toml_value "true" = Ok (Toml.Boolean true)
     && Cli.parse_toml_value "false" = Ok (Toml.Boolean false));
  check "fails_on_unquoted_string"
    (match Cli.parse_toml_value "hello" with
     | Error _ -> true
     | Ok _ -> false);
  check "parses_array"
    (match Cli.parse_toml_value "[1, 2, 3]" with
     | Ok (Toml.Array items) -> List.length items = 3
     | _ -> false);
  check "canonicalizes_use_legacy_landlock_alias"
    (Cli.parse_overrides (overrides [ "use_legacy_landlock=true" ])
     = Ok [ ("features.use_legacy_landlock", Toml.Boolean true) ]);
  check "prepends_root_overrides"
    ((Cli.prepend_root_overrides
        (overrides [ "model=\"gpt-5.2\"" ])
        (overrides [ "model=\"gpt-5.1\"" ]))
       .Cli.raw_overrides
     = [ "model=\"gpt-5.1\""; "model=\"gpt-5.2\"" ]);
  check "parses_inline_table"
    (match Cli.parse_toml_value "{a = 1, b = 2}" with
     | Ok (Toml.Table entries) ->
         List.assoc_opt "a" entries = Some (Toml.Integer 1L)
         && List.assoc_opt "b" entries = Some (Toml.Integer 2L)
     | _ -> false)

let () =
  check "returns_dash_when_empty"
    (Cli.format_env_display None [] = "-"
     && Cli.format_env_display (Some []) [] = "-");
  check "formats_sorted_env_pairs"
    (Cli.format_env_display (Some [ ("B", "two"); ("A", "one") ]) []
     = "A=*****, B=*****");
  check "formats_env_vars_with_dollar_prefix"
    (Cli.format_env_display None [ "$TOKEN"; "$PATH" ]
     = "$TOKEN=*****, $PATH=*****");
  check "combines_env_pairs_and_vars"
    (Cli.format_env_display (Some [ ("HOME", "/tmp") ]) [ "$TOKEN" ]
     = "HOME=*****, $TOKEN=*****")

let () =
  check "launch_counts_redact_dynamic_names_and_deduplicate_keys"
    (match
       Cli.capture_override_usage
         (overrides
            [ "model=private-model"; "model=another-model";
              "mcp_servers.private-server.env.SECRET=x" ])
     with
     | Error _ -> false
     | Ok usage ->
         let keys = ref [] in
         let launches = ref 0 in
         Cli.record_override_usage usage None "resume" "auto_start"
           (fun _name tags ->
             if not (List.mem ("sole_daemon_exclusion", "auto_start") tags)
             then incr launches
             else
               match List.assoc_opt "key" tags with
               | Some key -> keys := !keys @ [ key ]
               | None -> incr launches);
         let suppressed = ref false in
         Cli.record_override_usage usage (Some false) "resume"
           "auto_start" (fun _ _ -> suppressed := true);
         !launches = 1
         && !keys = [ "mcp_servers._.env._"; "model" ]
         && usage.Cli.explicit_entries = 3
         && not !suppressed);
  check "aliases_count_as_one_canonical_field"
    (match
       Cli.capture_override_usage
         (overrides
            [ "agents={max_threads=4}";
              "agents.max_concurrent_threads_per_session=4" ])
     with
     | Ok usage ->
         usage.Cli.explicit_entries = 2
         && usage.Cli.usage_keys
            = [ "agents.max_concurrent_threads_per_session" ]
     | Error _ -> false);
  check "tui_migration_hint_groups_only_explicit_migrating_keys"
    (let hint raw =
       match Cli.capture_override_usage (overrides raw) with
       | Ok usage -> Cli.tui_migration_hint usage
       | Error _ -> Some "error"
     in
     hint [ "personality=pragmatic" ] = None
     && hint
          [ "personality=pragmatic"; "agents={enabled=true}";
            "log_dir=private-path";
            "memories={use_memories=true,generate_memories=false}";
            "memories.use_memories=false" ]
        = Some
            "-c/--config is deprecated for agents.enabled, \
             memories.use_memories, log_dir. Save defaults in \
             config.toml. Use an absolute path for log_dir. \
             Relative paths start in the folder containing \
             config.toml.");
  check "tui_model_hint_recommends_model_flag_for_new_conversations"
    (match
       Cli.capture_override_usage
         (overrides [ "model=private-model"; "model=another-model" ])
     with
     | Ok usage ->
         Cli.tui_migration_hint usage
         = Some
             "-c/--config is deprecated for model. Use --model \
              <MODEL> for new conversations."
     | Error _ -> false)

let thread_id = "123e4567-e89b-12d3-a456-426614174000"

let () =
  check "prefers_name_over_id"
    (Cli.resume_command (Some "my-thread") (Some thread_id)
     = Some "codex resume my-thread");
  check "formats_thread_id_when_name_is_missing"
    (Cli.resume_command None (Some thread_id)
     = Some ("codex resume " ^ thread_id)
     && Cli.resume_command (Some "") (Some thread_id)
        = Some ("codex resume " ^ thread_id));
  check "returns_none_without_a_resume_target"
    (Cli.resume_command None None = None);
  check "quotes_thread_names_when_needed"
    (Cli.resume_command (Some "-starts-with-dash") None
     = Some "codex resume -- -starts-with-dash"
     && Cli.resume_command (Some "two words") None
        = Some "codex resume 'two words'"
     && Cli.resume_command (Some "quote'case") None
        = Some "codex resume \"quote'case\"");
  check "resume_hint_names_picker_item_with_id"
    (Cli.resume_hint (Some "my-thread") (Some thread_id)
     = Some
         (Printf.sprintf "codex resume, then select my-thread (%s)"
            thread_id));
  check "resume_hint_uses_direct_id_command_without_name"
    (Cli.resume_hint None (Some thread_id)
     = Some ("codex resume " ^ thread_id));
  check "resume_hint_requires_thread_id"
    (Cli.resume_hint (Some "my-thread") None = None)

let () =
  check "maps_cli_args_to_protocol_modes"
    (Cli.sandbox_mode_to_protocol Cli.Sandbox_read_only = "ReadOnly"
     && Cli.sandbox_mode_to_protocol Cli.Sandbox_workspace_write
        = "WorkspaceWrite"
     && Cli.sandbox_mode_to_protocol Cli.Sandbox_danger_full_access
        = "DangerFullAccess"
     && Cli.sandbox_mode_cli_arg_of_string "read-only"
        = Some Cli.Sandbox_read_only
     && Cli.sandbox_mode_cli_arg_of_string "workspace-write"
        = Some Cli.Sandbox_workspace_write
     && Cli.sandbox_mode_cli_arg_of_string "danger-full-access"
        = Some Cli.Sandbox_danger_full_access
     && Cli.sandbox_mode_cli_arg_of_string "full" = None);
  check "inherits_worktree_from_root_without_clearing_subcommand_choice"
    (let root =
       { Cli.default_shared_cli_options with Cli.worktree = true }
     in
     let options =
       Cli.inherit_exec_root_options Cli.default_shared_cli_options root
     in
     let options =
       Cli.inherit_exec_root_options options
         Cli.default_shared_cli_options
     in
     options.Cli.worktree);
  check "applies_worktree_subcommand_override_without_clearing_root_choice"
    (let sub =
       { Cli.default_shared_cli_options with Cli.worktree = true }
     in
     let options =
       Cli.apply_subcommand_overrides Cli.default_shared_cli_options sub
     in
     let options =
       Cli.apply_subcommand_overrides options
         Cli.default_shared_cli_options
     in
     options.Cli.worktree)

let registry =
  [ "test_format_duration_subsecond"; "test_format_duration_seconds";
    "test_format_duration_minutes";
    "test_format_duration_one_hour_has_space";
    "missing_base_url_preserves_provider_errors";
    "test_get_default_model_for_provider_lmstudio";
    "test_get_default_model_for_provider_ollama";
    "test_get_default_model_for_provider_unknown";
    "background_commands_have_no_console_under_detached_parent";
    "ensure_provider_installs_ecdsa_p521_sha512_support";
    "ensure_provider_preserves_preinstalled_provider";
    "recognizes_schema_declared_root_plugin_manifest";
    "ignores_unrelated_root_plugin_manifest_before_legacy_fallback";
    "rejects_nonregular_root_plugin_manifest";
    "rejects_symlinked_root_plugin_manifest";
    "rejects_nonregular_legacy_plugin_manifest_before_lower_precedence_manifest";
    "rejects_symlinked_legacy_plugin_manifest_before_lower_precedence_manifest";
    "rejects_symlinked_legacy_plugin_manifest_directory_before_lower_precedence_manifest";
    "rejects_symlinked_claude_manifest_before_cursor_manifest";
    "preserves_codex_claude_cursor_legacy_precedence";
    "exhausts_three_digit_ids_before_opening_the_six_digit_pool";
    "persisted_ids_keep_the_allocation_fields_separate";
    "an_allocated_id_recovers_the_next_value_without_a_generator_snapshot";
    "serialized_snapshots_resume_the_sequence"; "v1_known_outputs";
    "v1_known_outputs_at_every_pool_boundary";
    "salts_derive_the_seed_stored_in_snapshots";
    "wraps_after_the_last_u64_ordinal";
    "rejects_unsupported_snapshot_versions";
    "rejects_empty_salts_on_restore";
    "legacy_override_labels_mask_names_and_deduplicate_spellings";
    "malformed_overrides_do_not_hide_unknown_fields";
    "guardian_positions_follow_the_frozen_field_order";
    "parses_basic_scalar"; "parses_bool"; "fails_on_unquoted_string";
    "parses_array"; "canonicalizes_use_legacy_landlock_alias";
    "prepends_root_overrides"; "parses_inline_table";
    "returns_dash_when_empty"; "formats_sorted_env_pairs";
    "formats_env_vars_with_dollar_prefix";
    "combines_env_pairs_and_vars";
    "launch_counts_redact_dynamic_names_and_deduplicate_keys";
    "aliases_count_as_one_canonical_field";
    "tui_migration_hint_groups_only_explicit_migrating_keys";
    "tui_model_hint_recommends_model_flag_for_new_conversations";
    "prefers_name_over_id"; "formats_thread_id_when_name_is_missing";
    "returns_none_without_a_resume_target";
    "quotes_thread_names_when_needed";
    "resume_hint_names_picker_item_with_id";
    "resume_hint_uses_direct_id_command_without_name";
    "resume_hint_requires_thread_id"; "maps_cli_args_to_protocol_modes";
    "inherits_worktree_from_root_without_clearing_subcommand_choice";
    "applies_worktree_subcommand_override_without_clearing_root_choice" ]

let () =
  let failures =
    List.filter
      (fun name -> Hashtbl.find_opt results name <> Some true)
      registry
  in
  Printf.printf
    "%d remaining-utils unit cases registered; %d checks executed, \
     %d failures (1 blocked sub-arm: windows console probe)\n%!"
    (List.length registry) (Hashtbl.length results)
    (List.length failures);
  List.iter
    (fun name -> Printf.printf "REGISTRY FAIL %s\n%!" name)
    failures;
  if failures <> [] then exit 1
