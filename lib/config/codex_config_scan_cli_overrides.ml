(* Crate goldens + differential scan registry expansion
   for the CLI config-override / string-truncation /
   template bodies.

   Registration only: nothing here executes a comparison
   against the oracle, a crate, or the network (hard
   instruction to 2026-12-24 07:36 CST).  Computed goldens
   run over the new bodies; pending entries name the exact
   capture that closes them and never pass.  The scan
   expansion adds cfg-170..cfg-193; the resident filename
   norm item cfg-145 was re-run over this directory before
   writing (zero violations, no renames needed).

   Reuse (iron rule, copy-style; config links only unix/str,
   never ocaml_opencode_lib): registry types and validation
   from Codex_config_differential_scan, merged registry and
   filename-norm checker from
   Codex_config_scan_home_json_values, precomputed gate
   from Codex_config_pac_javascript_interpreter, bodies
   from Codex_config_cli_override_vocabulary,
   Codex_config_cli_config_overrides and
   Codex_config_string_truncation_template. *)

module Interp = Codex_config_pac_javascript_interpreter
module DifferentialScan = Codex_config_differential_scan
module ScanHomeJson = Codex_config_scan_home_json_values
module Vocabulary = Codex_config_cli_override_vocabulary
module Cli = Codex_config_cli_config_overrides
module Str = Codex_config_string_truncation_template

let scan_cli_overrides_coverage =
  [ ("scan registry expansion",
     "cfg-170..cfg-193 surfaces, methods, skew");
    ("scan detail procedures",
     "command/input/expected per expansion entry");
    ("registry merge validation",
     "193 entries, unique ids, census by method");
    ("crate goldens cli/string/template",
     "computed over new bodies; pending never passes");
    ("filename norm re-scan",
     "cfg-145 resident item re-run, zero violations") ]

(* ---------- differential scan registry expansion ---------- *)

let entry = DifferentialScan.entry
let skew_none = DifferentialScan.skew_none
let skew_oracle_older = DifferentialScan.skew_oracle_older
let skew_crate = DifferentialScan.skew_crate
let skew_platform = DifferentialScan.skew_platform

let differential_scan_expansion_cli_overrides =
  [ entry "cfg-170" "legacy field vocabulary census"
      "utils/cli/src/legacy_fields.rs"
      "Codex_config_cli_override_vocabulary"
      DifferentialScan.Method_oracle_bytes skew_oracle_older;
    entry "cfg-171" "unknown legacy field error wording"
      "utils/cli/src/config_override.rs (legacy_field)"
      "Codex_config_cli_config_overrides"
      DifferentialScan.Method_oracle_bytes skew_oracle_older;
    entry "cfg-172" "legacy_keys masking dedup alias coalescing"
      "utils/cli/src/config_override.rs (legacy_keys)"
      "Codex_config_cli_config_overrides"
      DifferentialScan.Method_state_compare skew_oracle_older;
    entry "cfg-173" "guardian positional field naming"
      "utils/cli/src/config_override.rs (name_guardian_positions)"
      "Codex_config_cli_config_overrides"
      DifferentialScan.Method_state_compare skew_oracle_older;
    entry "cfg-174" "parse_overrides TOML-or-literal fallback"
      "utils/cli/src/config_override.rs (entries, toml crate)"
      "Codex_config_cli_config_overrides"
      DifferentialScan.Method_crate_golden skew_crate;
    entry "cfg-175" "collect_config_overrides clap scope flatten"
      "utils/cli/src/config_override.rs (collect/localize)"
      "Codex_config_cli_config_overrides"
      DifferentialScan.Method_oracle_bytes skew_oracle_older;
    entry "cfg-176" "override usage launch/key counters"
      "utils/cli/src/override_usage.rs"
      "Codex_config_cli_config_overrides"
      DifferentialScan.Method_state_compare skew_oracle_older;
    entry "cfg-177" "conversation flag deprecation warnings"
      "utils/cli/src/conversation_flag.rs"
      "Codex_config_cli_config_overrides"
      DifferentialScan.Method_oracle_bytes skew_oracle_older;
    entry "cfg-178" "cloud options validation arms"
      "utils/cli/src/cloud_options.rs"
      "Codex_config_cli_config_overrides"
      DifferentialScan.Method_state_compare skew_oracle_older;
    entry "cfg-179" "shared options inherit/apply merging"
      "utils/cli/src/shared_options.rs"
      "Codex_config_cli_config_overrides"
      DifferentialScan.Method_state_compare skew_oracle_older;
    entry "cfg-180" "auto-review override expansion order"
      "utils/cli/src/shared_options.rs (take_auto_review)"
      "Codex_config_cli_config_overrides"
      DifferentialScan.Method_oracle_bytes skew_oracle_older;
    entry "cfg-181" "server startup apply order and warnings"
      "utils/cli/src/server_startup.rs"
      "Codex_config_cli_config_overrides"
      DifferentialScan.Method_state_compare skew_oracle_older;
    entry "cfg-182" "credential stores dev arm + startup path"
      "utils/cli/src/server_startup.rs (credential_stores)"
      "Codex_config_cli_config_overrides"
      DifferentialScan.Method_platform_capture skew_platform;
    entry "cfg-183" "tui migration hint + server option warnings"
      "utils/cli/src/server_startup.rs (OverrideUsage impl)"
      "Codex_config_cli_config_overrides"
      DifferentialScan.Method_oracle_bytes skew_oracle_older;
    entry "cfg-184" "approval/sandbox CLI arg kebab values"
      "utils/cli/src/approval_mode_cli_arg.rs, sandbox_mode_cli_arg.rs"
      "Codex_config_cli_config_overrides"
      DifferentialScan.Method_oracle_bytes skew_oracle_older;
    entry "cfg-185" "format_env_display redaction placeholder"
      "utils/cli/src/format_env_display.rs"
      "Codex_config_cli_config_overrides"
      DifferentialScan.Method_state_compare skew_oracle_older;
    entry "cfg-186" "resume command/hint shlex quoting"
      "utils/cli/src/resume_command.rs (shlex crate)"
      "Codex_config_cli_config_overrides"
      DifferentialScan.Method_crate_golden skew_crate;
    entry "cfg-187" "sanitize terminal text CSI/OSC8/controls"
      "utils/cli/src/terminal_text.rs"
      "Codex_config_cli_config_overrides"
      DifferentialScan.Method_crate_golden skew_crate;
    entry "cfg-188" "middle truncation token/chars/marker budgets"
      "utils/string/src/truncate.rs"
      "Codex_config_string_truncation_template"
      DifferentialScan.Method_crate_golden skew_crate;
    entry "cfg-189" "metric tag sanitize, uuid find, hash location"
      "utils/string/src/lib.rs"
      "Codex_config_string_truncation_template"
      DifferentialScan.Method_crate_golden skew_crate;
    entry "cfg-190" "ascii JSON escape + bounded JSON writer"
      "utils/string/src/json.rs (serde_json)"
      "Codex_config_string_truncation_template"
      DifferentialScan.Method_crate_golden skew_crate;
    entry "cfg-191" "template parse errors and positions"
      "utils/template/src/lib.rs"
      "Codex_config_string_truncation_template"
      DifferentialScan.Method_crate_golden skew_crate;
    entry "cfg-192" "template render duplicate/extra/missing"
      "utils/template/src/lib.rs"
      "Codex_config_string_truncation_template"
      DifferentialScan.Method_crate_golden skew_crate;
    entry "cfg-193" "shared/cloud/server flag help surfaces"
      "utils/cli/src/shared_options.rs, cloud_options.rs, server_startup.rs"
      "Codex_config_cli_config_overrides"
      DifferentialScan.Method_pty skew_oracle_older ]

type scan_detail_cli_overrides = {
  detail_id : string;
  detail_command : string;
  detail_input : string;
  detail_expected : string;
}

let differential_scan_detail_cli_overrides =
  let detail id command input expected =
    { detail_id = id; detail_command = command;
      detail_input = input; detail_expected = expected }
  in
  [ detail "cfg-170" "oracle -c probes over frozen vocabulary"
      "root/features/profile field names, wildcard map keys"
      "accepted set matches 295-path table, no new fields";
    detail "cfg-171" "oracle -c unknown fields"
      "future_setting=true, nested unknown, unknown in table"
      "unknown configuration field wording byte-exact";
    detail "cfg-172" "harness legacy_keys over override sets"
      "mcp env secrets, aliases, dotted table keys, dup spellings"
      "masked sorted key set, dynamic names never returned";
    detail "cfg-173" "harness guardian positional arrays"
      "guardianv3/housekeeper/reviewer arrays, profiles prefix, extra item"
      "named fields per frozen order, too-many wording";
    detail "cfg-174" "pinned toml crate parse_toml_value"
      "scalars, arrays, inline tables, bare words, quoted runs, = in value"
      "TOML value or literal-string fallback per arm";
    detail "cfg-175" "oracle -c before/after subcommand"
      "root and subcommand -c interleavings, deepest scope only"
      "argument-order flatten, root lower precedence";
    detail "cfg-176" "harness override usage record"
      "analytics on/off/unset, single/multiple keys, wildcard keys"
      "launch + per-key counters, wildcard masked in tags";
    detail "cfg-177" "oracle deprecated conversation keys"
      "each conversation key via -c with and without flag"
      "deprecation warning wording, flag value wins";
    detail "cfg-178" "harness cloud validate matrix"
      "--env without --cloud, local options, saved-settings resume"
      "rejection wording per arm in upstream order";
    detail "cfg-179" "harness shared options merge"
      "root vs subcommand sandbox/images/add-dir/model combos"
      "inherit and apply results per merge rule";
    detail "cfg-180" "oracle --approve-for-me expansion"
      "flag alone, with -c approvals keys, conflict flags"
      "three overrides appended in order, conflicts rejected";
    detail "cfg-181" "harness server startup apply"
      "all five options set, matching -c keys present/absent"
      "append order log/forced/catalog/provider/auth, warnings";
    detail "cfg-182" "dev vs release build credential stores"
      "version 0.0.0 vs release, ~/relative/absolute/non-UTF8 paths"
      "keyring offered only in release, tilde left unresolved";
    detail "cfg-183" "oracle tui migration hint surfaces"
      "model only, migrating keys, path keys, server keys"
      "hint and warning wording byte-exact";
    detail "cfg-184" "oracle --approval-mode/--sandbox values"
      "valid kebab values, invalid values, help listing"
      "accepted values and possible-values error wording";
    detail "cfg-185" "harness format_env_display"
      "env map + env_vars, empty, duplicates (upstream test/impl disagree)"
      "placeholder spelling settled against live body";
    detail "cfg-186" "pinned shlex try_join quoting"
      "dash names, spaces, quotes, empty, NUL, unicode names"
      "quoted resume command byte-exact";
    detail "cfg-187" "pinned sanitize_terminal_text"
      "CSI, OSC8 open/close, C1 controls, unterminated sequences"
      "visible text only, tab/newline preserved";
    detail "cfg-188" "pinned truncate.rs budgets"
      "token/chars/marker at boundaries, multibyte ends, marker overflow"
      "retained head/tail and marker counts byte-exact";
    detail "cfg-189" "pinned string lib helpers"
      "metric tags over cap, uuid adjacency, #L ranges without digits"
      "sanitized/found/normalized results per arm";
    detail "cfg-190" "pinned serde_json ascii/bounded"
      "non-ascii keys/values, astral chars, bound at/over limit"
      "\\uXXXX fragments, WriteZero wording on overflow";
    detail "cfg-191" "pinned template parse"
      "empty/nested/unmatched/unterminated, delimiter escapes, unicode"
      "error variant and byte position per case";
    detail "cfg-192" "pinned template render"
      "duplicate, extra, missing, repeated placeholder, sorted order"
      "error precedence duplicate then missing then extra";
    detail "cfg-193" "PTY --help for shared/cloud/server flags"
      "root, exec, app-server help frames"
      "flag spellings, aliases, conflicts, help text verbatim" ]

let scan_expansion_cli_overrides_count =
  List.length differential_scan_expansion_cli_overrides

let differential_scan_registry_cli_overrides =
  ScanHomeJson.differential_scan_registry_home_json
  @ differential_scan_expansion_cli_overrides

let scan_registry_cli_overrides_count =
  List.length differential_scan_registry_cli_overrides

let scan_registry_cli_overrides_validate () =
  DifferentialScan.scan_registry_validate
    differential_scan_registry_cli_overrides

let scan_registry_cli_overrides_census () =
  List.map
    (fun method_ ->
      ( DifferentialScan.diff_method_to_string method_,
        List.length
          (List.filter
             (fun e -> e.DifferentialScan.ds_method = method_)
             differential_scan_registry_cli_overrides) ))
    [ DifferentialScan.Method_oracle_bytes;
      DifferentialScan.Method_pty;
      DifferentialScan.Method_mock_sse;
      DifferentialScan.Method_state_compare;
      DifferentialScan.Method_crate_golden;
      DifferentialScan.Method_platform_capture ]

let scan_id_registered_cli_overrides id =
  List.exists
    (fun e -> e.DifferentialScan.ds_id = id)
    differential_scan_registry_cli_overrides

let scan_detail_cli_overrides_complete () =
  List.length differential_scan_detail_cli_overrides
  = scan_expansion_cli_overrides_count
  && List.for_all
       (fun e ->
         List.length
           (List.filter
              (fun d -> d.detail_id = e.DifferentialScan.ds_id)
              differential_scan_detail_cli_overrides)
         = 1)
       differential_scan_expansion_cli_overrides
  && List.for_all
       (fun d ->
         d.detail_command <> "" && d.detail_input <> ""
         && d.detail_expected <> "")
       differential_scan_detail_cli_overrides

(* ---------- pending differentials ---------- *)

type pending_cli_overrides = {
  pending_id : string;
  pending_surface : string;
  pending_scan_id : string;
  pending_capture : string;
}

let pending_differentials_cli_overrides =
  [ { pending_id = "clap-scope-flatten-live";
      pending_surface =
        "clap global-arg localization across real subcommands";
      pending_scan_id = "cfg-175";
      pending_capture =
        "oracle: -c at root/subcommand scopes, help/error bytes" };
    { pending_id = "toml-crate-fallback-edges";
      pending_surface =
        "toml crate parse edges + Unicode trim in entries";
      pending_scan_id = "cfg-174";
      pending_capture =
        "pinned toml: datetimes, dotted values, unicode spaces" };
    { pending_id = "format-env-display-discrepancy";
      pending_surface =
        "upstream tests expect a different env_vars placeholder than the body emits";
      pending_scan_id = "cfg-185";
      pending_capture =
        "live body capture settles placeholder spelling" };
    { pending_id = "shlex-quoting-table";
      pending_surface = "shlex crate quoting safe-char table";
      pending_scan_id = "cfg-186";
      pending_capture =
        "pinned shlex: punctuation/unicode/control tokens" };
    { pending_id = "server-startup-platform-arms";
      pending_surface =
        "std::path::absolute + dev-build credential stores";
      pending_scan_id = "cfg-182";
      pending_capture =
        "platform capture: windows paths, non-UTF8, dev build" };
    { pending_id = "serde-json-fragment-chunking";
      pending_surface =
        "serde_json formatter chunking at bounded writer";
      pending_scan_id = "cfg-190";
      pending_capture =
        "pinned serde_json: escape fragments, bound mid-string" };
    { pending_id = "template-unicode-trim";
      pending_surface = "Unicode whitespace trim in placeholders";
      pending_scan_id = "cfg-191";
      pending_capture =
        "pinned template: NBSP/ideographic-space placeholders" };
    { pending_id = "cli-help-rendering";
      pending_surface = "clap help wrapping for shared/cloud/server flags";
      pending_scan_id = "cfg-193";
      pending_capture = "PTY help frames at several widths" } ]

(* ---------- computed goldens ---------- *)

let precomputed_goldens_cli_overrides =
  let entry id input expected source =
    { Interp.pe_id = id; Interp.pe_kind = Interp.Pre_generic_text;
      Interp.pe_input = input; Interp.pe_expected = expected;
      Interp.pe_source = source }
  in
  [ entry "legacy-vocabulary-census"
      "295 paths, root/features field counts, wildcard arms"
      "legacy-vocabulary-shape" "utils/cli/src/legacy_fields.rs";
    entry "legacy-keys-masking"
      "upstream masking/dedup override set"
      "legacy-keys-shape" "utils/cli/src/config_override.rs";
    entry "guardian-positions"
      "positional guardianv3 array, extra reviewer item"
      "guardian-positions-shape"
      "utils/cli/src/config_override.rs";
    entry "parse-overrides-fallback"
      "toml values, bare-word fallback, error wordings"
      "parse-overrides-shape" "utils/cli/src/config_override.rs";
    entry "override-usage-record"
      "launch/key counters, analytics gate, wildcard mask"
      "override-usage-shape" "utils/cli/src/override_usage.rs";
    entry "conversation-cloud-shared"
      "flag warning/apply, cloud arms, shared merge rules"
      "conversation-cloud-shared-shape" "utils/cli/src";
    entry "server-startup-apply"
      "option order, warnings, migration hint wording"
      "server-startup-shape" "utils/cli/src/server_startup.rs";
    entry "env-resume-terminal"
      "env display, resume quoting, CSI/OSC8 sanitize"
      "env-resume-terminal-shape" "utils/cli/src";
    entry "string-truncation"
      "token/chars/marker budgets at boundaries"
      "string-truncation-shape" "utils/string/src/truncate.rs";
    entry "string-helpers-json"
      "metric tag, uuid, hash location, ascii/bounded json"
      "string-helpers-json-shape" "utils/string/src";
    entry "template-parse-render"
      "escapes, error positions, render precedence"
      "template-shape" "utils/template/src/lib.rs";
    entry "filename-norm-rescan"
      "new module filenames against resident checker"
      "filename-norm-rescan-shape" "user filename instruction";
    entry "scan-expansion-cli-overrides"
      "cfg-170..cfg-193 merged registry 193 + details"
      "scan-cli-overrides-shape" "occx differential registry" ]
  @ List.map
      (fun pending ->
        { Interp.pe_id = pending.pending_id;
          Interp.pe_kind = Interp.Pre_generic_text;
          Interp.pe_input = pending.pending_capture;
          Interp.pe_expected =
            "<pending:" ^ pending.pending_surface ^ ">";
          Interp.pe_source = "scan " ^ pending.pending_scan_id })
      pending_differentials_cli_overrides

let overrides_of raw = { Cli.raw_overrides = raw }

let precomputed_actual_cli_overrides entry =
  match entry.Interp.pe_id with
  | "legacy-vocabulary-census" ->
      let count path =
        List.length
          (Cli.split_ascii_whitespace
             (Vocabulary.legacy_fields path))
      in
      if
        Vocabulary.legacy_field_table_path_count = 295
        && count "" = 109 && count "features" = 244
        && count "profiles.*.features" = 244
        && Vocabulary.legacy_fields "desktop" = "**"
        && Vocabulary.legacy_fields "mcp_servers.*.env" = "*"
        && Vocabulary.legacy_fields "no.such.path" = ""
        && Cli.split_ascii_whitespace
             (Vocabulary.legacy_fields "features.guardianv3")
           = [ "shadow_board_limit_mib";
               "message_board_in_memory"; "enabled";
               "shadow_enabled"; "housekeeper"; "reviewer";
               "max_instruction_tokens" ]
      then "legacy-vocabulary-shape"
      else "legacy-vocabulary-mismatch"
  | "legacy-keys-masking" ->
      let overrides =
        overrides_of
          [ "mcp_servers.dev.env.SECRET=<redacted>";
            "mcp_servers.dev.http_headers_helper_env_vars=[]";
            "mcp_servers = { 'example.org' = { env = { OTHER = 'value' } } }";
            "use_legacy_landlock=true";
            "tui.whimsy=false";
            "hooks.Stop=[{hooks=[{command_windows='example'}]}]";
            "permissions.local.filesystem = { '/tmp/example' = 'read' }";
            "skills.config = [{path='example', enabled=true}]";
            "features = {'guardianv3.shadow_enabled'=true, 'guardianv2.thread_context'=false}";
            "profiles.dev.features = {'guardianv3.shadow_enabled'=true}" ]
      in
      if
        Cli.legacy_keys overrides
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
              "tui.effects.starfield" ]
        && (match
              Cli.legacy_keys
                (overrides_of
                   [ "missing-equals"; "future_setting=true" ])
            with
            | Error message ->
                Cli.starts_with message
                  "unknown configuration field `future_setting`"
            | Ok _ -> false)
      then "legacy-keys-shape"
      else "legacy-keys-mismatch"
  | "guardian-positions" ->
      let overrides =
        overrides_of
          [ "features.guardianv3=[512,true,true,true,['route',100],{retrieval_instructions='read'},1]" ]
      in
      let batch_timeout =
        match Cli.parse_overrides overrides with
        | Ok [ (_, Codex_toml.Array items) ] -> (
            match List.nth_opt items 4 with
            | Some (Codex_toml.Table entries) ->
                List.assoc_opt "batch_timeout_ms" entries
            | _ -> None)
        | _ -> None
      in
      if
        batch_timeout = Some (Codex_toml.Integer 100L)
        && (match Cli.legacy_keys overrides with
            | Ok keys ->
                List.mem
                  "features.guardianv3.housekeeper.batch_timeout_ms"
                  keys
            | Error _ -> false)
        && (match
              Cli.legacy_keys
                (overrides_of
                   [ "profiles.dev.features.guardianv3.reviewer=['read',true]" ])
            with
            | Error _ -> true
            | Ok _ -> false)
      then "guardian-positions-shape"
      else "guardian-positions-mismatch"
  | "parse-overrides-fallback" ->
      if
        Cli.parse_overrides
          (overrides_of
             [ "model=o3"; "model_reasoning_effort=\"high\"";
               "use_legacy_landlock=true"; "model=a=b";
               "background_terminal_max_timeout=42" ])
        = Ok
            [ ("model", Codex_toml.String "o3");
              ("model_reasoning_effort", Codex_toml.String "high");
              ( "features.use_legacy_landlock",
                Codex_toml.Boolean true );
              ("model", Codex_toml.String "a=b");
              ( "background_terminal_max_timeout",
                Codex_toml.Integer 42L ) ]
        && Cli.parse_overrides (overrides_of [ "missing" ])
           = Error "Invalid override (missing '='): missing"
        && Cli.parse_overrides (overrides_of [ "=true" ])
           = Error "Empty key in override: =true"
        && (Cli.prepend_root_overrides
              (overrides_of [ "model=\"b\"" ])
              (overrides_of [ "model=\"a\"" ]))
             .Cli.raw_overrides
           = [ "model=\"a\""; "model=\"b\"" ]
        && (Cli.collect_config_overrides
              [ [ "a=1" ]; [ "b=2"; "c=3" ] ])
             .Cli.raw_overrides
           = [ "a=1"; "b=2"; "c=3" ]
      then "parse-overrides-shape"
      else "parse-overrides-mismatch"
  | "override-usage-record" ->
      let usage =
        Cli.capture_override_usage
          (overrides_of
             [ "model=private-model"; "model=another-model";
               "mcp_servers.private-server.env.SECRET=<redacted>" ])
      in
      let launches = ref 0 and keys = ref [] in
      (match usage with
       | Ok usage ->
           Cli.record_override_usage usage None "resume"
             "auto_start" (fun name tags ->
               if name = "codex.cli.config_override.launch" then
                 incr launches
               else
                 match List.assoc_opt "key" tags with
                 | Some key -> keys := !keys @ [ key ]
                 | None -> ());
           Cli.record_override_usage usage (Some false) "resume"
             "auto_start" (fun _ _ -> incr launches)
       | Error _ -> ());
      if
        !launches = 1
        && !keys = [ "mcp_servers._.env._"; "model" ]
        && (match usage with
            | Ok usage -> usage.Cli.explicit_entries = 3
            | Error _ -> false)
        && Cli.tui_migration_hint
             (match
                Cli.capture_override_usage
                  (overrides_of
                     [ "agents={enabled=true}";
                       "log_dir=private-path";
                       "memories={use_memories=true,generate_memories=false}";
                       "memories.use_memories=false" ])
              with
              | Ok usage -> usage
              | Error _ -> Cli.empty_override_usage)
           = Some
               "-c/--config is deprecated for agents.enabled, \
                memories.use_memories, log_dir. Save defaults \
                in config.toml. Use an absolute path for \
                log_dir. Relative paths start in the folder \
                containing config.toml."
      then "override-usage-shape"
      else "override-usage-mismatch"
  | "conversation-cloud-shared" ->
      let usage =
        match
          Cli.capture_override_usage
            (overrides_of [ "model_reasoning_effort=high" ])
        with
        | Ok usage -> usage
        | Error _ -> Cli.empty_override_usage
      in
      let warning, applied =
        Cli.conversation_flag_apply Cli.conversation_flag_effort
          usage Cli.empty_overrides
          (Some (Codex_toml.String "high"))
      in
      let shared = Cli.default_shared_cli_options in
      let inherited =
        Cli.inherit_exec_root_options
          { shared with Cli.images = [ "b.png" ] }
          { shared with
            Cli.images = [ "a.png" ]; Cli.worktree = true;
            Cli.sandbox_mode = Some Cli.Sandbox_read_only }
      in
      let applied_sub =
        Cli.apply_subcommand_overrides inherited
          { shared with Cli.images = [ "c.png" ] }
      in
      if
        warning
        = Some
            "Warning: -c/--config for model_reasoning_effort \
             is deprecated. Use --effort <LEVEL>."
        && applied.Cli.raw_overrides
           = [ "model_reasoning_effort=\"high\"" ]
        && Cli.cloud_options_validate
             { Cli.cloud_enabled = false;
               Cli.cloud_environment = Some "env" }
             shared Cli.empty_overrides false
           = Error "--env requires --cloud"
        && Cli.cloud_options_validate
             { Cli.cloud_enabled = true;
               Cli.cloud_environment = None }
             shared
             (overrides_of [ "sandbox_mode=\"read-only\"" ])
             false
           = Error
               "--cloud cannot enforce the local config \
                override sandbox_mode"
        && Cli.cloud_options_validate
             { Cli.cloud_enabled = true;
               Cli.cloud_environment = Some "env" }
             shared (overrides_of [ "tui.theme=\"dark\"" ]) false
           = Ok ()
        && inherited.Cli.images = [ "a.png"; "b.png" ]
        && inherited.Cli.worktree
        && inherited.Cli.sandbox_mode
           = Some Cli.Sandbox_read_only
        && applied_sub.Cli.images = [ "c.png" ]
        && applied_sub.Cli.worktree
      then "conversation-cloud-shared-shape"
      else "conversation-cloud-shared-mismatch"
  | "server-startup-apply" ->
      let options =
        { Cli.default_server_startup_options with
          Cli.log_dir = Some "/tmp/logs";
          Cli.startup_model_provider = Some "provider" }
      in
      let warnings, raw =
        Cli.server_startup_apply false options
          (overrides_of [ "log_dir=\"/old\"" ])
      in
      let auto_options, auto_raw =
        Cli.take_auto_review_config_overrides
          { Cli.default_shared_cli_options with
            Cli.auto_review = true }
          Cli.empty_overrides
      in
      if
        warnings
        = [ "-c/--config for log_dir is deprecated. Use \
             --log-dir <DIR>." ]
        && raw.Cli.raw_overrides
           = [ "log_dir=\"/old\""; "log_dir=\"/tmp/logs\"";
               "model_provider=\"provider\"" ]
        && Cli.credential_stores true
           = [ "file"; "auto"; "ephemeral" ]
        && Cli.credential_stores false
           = [ "file"; "keyring"; "auto"; "ephemeral" ]
        && Cli.startup_path (fun p -> Ok ("/abs/" ^ p)) "~/logs"
           = Ok "~/logs"
        && Cli.startup_path (fun p -> Ok ("/abs/" ^ p)) "~logs"
           = Ok "/abs/~logs"
        && not auto_options.Cli.auto_review
        && auto_raw.Cli.raw_overrides
           = [ "approvals_reviewer=\"auto_review\"";
               "approval_policy=\"on-request\"";
               "sandbox_mode=\"workspace-write\"" ]
      then "server-startup-shape"
      else "server-startup-mismatch"
  | "env-resume-terminal" ->
      if
        Cli.format_env_display None [] = "-"
        && Cli.format_env_display
             (Some [ ("B", "two"); ("A", "one") ])
             [ "TOKEN" ]
           = "A=*****, B=*****, TOKEN=*****"
        && Cli.resume_command (Some "two words") None
           = Some "codex resume 'two words'"
        && Cli.resume_command (Some "-starts-with-dash") None
           = Some "codex resume -- -starts-with-dash"
        && Cli.resume_command (Some "quote'case") None
           = Some "codex resume \"quote'case\""
        && Cli.resume_hint (Some "my-thread") None = None
        && Cli.sanitize_terminal_text
             "\x1b[31mred\x1b[0m \x1b]8;;http://x\x07link\x1b]8;;\x07\x01\t\n"
           = "red link\t\n"
        && Cli.sanitize_terminal_text "keep\x1b[31" = "keep"
        && Cli.approval_mode_cli_arg_of_string "on-request"
           = Some Cli.Approval_on_request
        && Cli.sandbox_mode_cli_arg_of_string "workspace-write"
           = Some Cli.Sandbox_workspace_write
      then "env-resume-terminal-shape"
      else "env-resume-terminal-mismatch"
  | "string-truncation" ->
      if
        Str.approx_token_count "12345" = 2
        && Str.approx_bytes_for_tokens 5 = 20
        && Str.truncate_middle_chars "abcdefghij" 4
           = "ab\xe2\x80\xa66 chars truncated\xe2\x80\xa6ij"
        && Str.truncate_middle_with_marker "abcdefghij" 7 "..."
           = "ab...ij"
        && Str.truncate_middle_with_marker "abcdefghij" 2 "..."
           = "ab"
        && Str.truncate_middle_with_token_budget
             (String.make 40 'x') 5
           = ( String.make 10 'x'
               ^ "\xe2\x80\xa65 tokens truncated\xe2\x80\xa6"
               ^ String.make 10 'x',
               Some 10L )
        && Str.plan_token_truncation "short" 5 = None
        && Str.take_bytes_at_char_boundary "a\xc3\xa9b" 2 = "a"
      then "string-truncation-shape"
      else "string-truncation-mismatch"
  | "string-helpers-json" ->
      if
        Str.sanitize_metric_tag_value "bad value!" = "bad_value"
        && Str.sanitize_metric_tag_value "///" = "unspecified"
        && Str.find_uuids
             "x 00112233-4455-6677-8899-aabbccddeeff-k"
           = [ "00112233-4455-6677-8899-aabbccddeeff" ]
        && Str.normalize_markdown_hash_location_suffix
             "#L74C3-L76C9"
           = Some ":74:3-76:9"
        && Str.to_ascii_json_string
             "{\"k\":\"\xc3\xa9\xf0\x9f\x9a\x80\"}"
           = "{\"k\":\"\\u00e9\\ud83d\\ude80\"}"
        && Str.to_json_string_bounded "\"\xc3\xa9\"" 4
           = Ok "\"\xc3\xa9\""
        && (match Str.to_json_string_bounded "\"\xc3\xa9\"" 3 with
            | Error ("WriteZero", _) -> true
            | _ -> false)
        && Str.serialized_json_bytes [ "{\"a\":"; "1}" ] = 7
      then "string-helpers-json-shape"
      else "string-helpers-json-mismatch"
  | "template-parse-render" ->
      if
        Str.render_template
          "Hello, {{ name }}. {{{{x}}}} {{place}}"
          [ ("name", "Codex"); ("place", "codex-rs") ]
        = Ok "Hello, Codex. {{x}} codex-rs"
        && (match Str.template_parse "Hello, {{   }}." with
            | Error (Str.Empty_placeholder 7) -> true
            | _ -> false)
        && (match Str.template_parse "Hello, }} world." with
            | Error (Str.Unmatched_closing_delimiter 7) -> true
            | _ -> false)
        && (match
              Str.render_template "{{ a }}"
                [ ("a", "1"); ("a", "2") ]
            with
            | Error (Str.Template_render (Str.Duplicate_value "a")) ->
                true
            | _ -> false)
        && (match
              Str.render_template "{{ b }}" [ ("extra", "x") ]
            with
            | Error (Str.Template_render (Str.Missing_value "b")) ->
                true
            | _ -> false)
        && (match
              Str.render_template "{{ a }}"
                [ ("a", "1"); ("extra", "x") ]
            with
            | Error (Str.Template_render (Str.Extra_value "extra")) ->
                true
            | _ -> false)
      then "template-shape"
      else "template-mismatch"
  | "filename-norm-rescan" ->
      if
        ScanHomeJson.filename_norm_violations
          [ "codex_config_cli_override_vocabulary.ml";
            "codex_config_cli_config_overrides.ml";
            "codex_config_string_truncation_template.ml";
            "codex_config_scan_cli_overrides.ml" ]
        = []
      then "filename-norm-rescan-shape"
      else "filename-norm-rescan-mismatch"
  | "scan-expansion-cli-overrides" ->
      if
        scan_expansion_cli_overrides_count = 24
        && scan_registry_cli_overrides_count = 193
        && scan_registry_cli_overrides_validate () = Ok ()
        && scan_detail_cli_overrides_complete ()
        && List.for_all
             (fun p ->
               scan_id_registered_cli_overrides p.pending_scan_id)
             pending_differentials_cli_overrides
      then "scan-cli-overrides-shape"
      else "scan-cli-overrides-mismatch"
  | _ -> entry.Interp.pe_expected

let precomputed_verify_cli_overrides () =
  Interp.precomputed_run precomputed_goldens_cli_overrides
    precomputed_actual_cli_overrides

let scan_cli_overrides_remaining_long_tail =
  [ "pending goldens cli/string/template close only in the \
     differential loop (oracle/crate/platform/PTY capture); \
     pending never passes";
    "clap derive help/error rendering, ProfileV2Name \
     validation and ThreadId parsing stay with the cli / \
     protocol lines; decision semantics are here";
    "serde Serialize chunking for json.rs helpers is \
     modelled over serialized text, not a serializer";
    "filename norm scan is resident (cfg-145): re-run over \
     every occx directory each round, rename residue to \
     semantic class/module names before other work";
    "differential scan execution itself (193 surfaces: \
     cfg-01..cfg-193 in COVERAGE.md)" ]
