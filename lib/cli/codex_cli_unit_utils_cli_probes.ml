(* Cli unit-test surface, fifteenth executable-pinning round
   (2026-12-27; upstream 52baeae).  The cli denominator 447
   closed at 447/447 in round 14 (remaining 0, skip 0; D-class
   Rust future layout and native Windows/macOS arms stated
   there, not hidden).  This round opens the adjacent series
   the 447 never counted: utils/cli unit tests, flattened
   into the cli spec but previously only assertion-transcribed
   in the adjacent registry, never executable-pinned.

   Registry (cli line only, separate caliber, no cross-track
   sum; never mixed with the 447):
   - Adjacent denominator 28 (utils/cli/src: config_override
     10, format_env_display 4, override_usage_tests 4,
     resume_command 7, sandbox_mode_cli_arg 1,
     shared_options_tests 2).  Pinned before: 0 executable.
   - This round pins +28 executably below.  Cumulative
     adjacent pinned: 28 of 28; remaining 0.
   - Lion classes: A pure semantics throughout (parse /
     format / classification; no IO).  B/C: none in cluster.
     D: none.  Skip count: 0, zero silent skips.
   - Registered upstream body/test divergence (body wins,
     lion): format_env_display tests
     formats_env_vars_with_dollar_prefix and
     combines_env_pairs_and_vars expect a "<redacted>" form
     (and drop PATH) that the upstream body at 52baeae does
     not produce -- body masks every var as NAME=*****.
     Those two cases pin the body semantics exactly and
     assert the stale expectation differs, so the divergence
     is executable-visible, never silently loosened.
   - Deviation found and fixed: parse_overrides never named
     guardian positional arrays (only legacy_keys did, and
     only at the top level), so a housekeeper positional
     override reached consumers as a bare array instead of
     named fields -- inserted fields could reinterpret it,
     the exact failure upstream naming guards.  Production
     now runs name_guardian_positions in entries() for both
     arms: validating names every level, non-validating
     keeps guardianv3/reviewer positional and names the
     nested housekeeper, nested tables recurse along the
     upstream profiles/features/guardianv3 path table, and
     too-many-positions errors in the naming arm.
     Missing surface added: SandboxModeCliArg -> protocol
     SandboxMode mapping (unknown spelling is not a mode).

   Assertions are upstream input -> output semantics 1:1,
   never loosened; parameter differentials (change the
   parameter, behaviour must change) and negative neighbours
   pinned per case. *)

open Codex_cli_parse

module U = Utils_options

let contains hay needle =
  let n = String.length needle and h = String.length hay in
  let rec go i =
    i + n <= h && (String.sub hay i n = needle || go (i + 1))
  in
  n = 0 || go 0

let table_get key = function
  | U.TTable pairs -> List.assoc_opt key pairs
  | _ -> None

let array_get i = function
  | U.TArray items -> List.nth_opt items i
  | _ -> None

(* ---- config_override (10) ---- *)

let legacy_override_labels_case () =
  let raw =
    [
      "mcp_servers.dev.env.SECRET=secret-value";
      "mcp_servers.dev.http_headers_helper_env_vars=[]";
      "mcp_servers = { 'example.org' = { env = { OTHER = \
       'value' } } }";
      "use_legacy_landlock=true";
      "tui.whimsy=false";
      "hooks.Stop=[{hooks=[{command_windows='example'}]}]";
      "permissions.local.filesystem = { '/tmp/example' = \
       'read' }";
      "skills.config = [{path='example', enabled=true}]";
      "features = {'guardianv3.shadow_enabled'=true, \
       'guardianv2.thread_context'=false}";
      "profiles.dev.features = \
       {'guardianv3.shadow_enabled'=true}";
    ]
  in
  let expected =
    [
      "features.guardianv2.thread_context";
      "features.guardianv3.shadow_enabled";
      "features.use_legacy_landlock";
      "hooks.Stop.hooks.command_windows";
      "mcp_servers.*.env.*";
      "mcp_servers.*.http_headers_helper_env_vars";
      "permissions.*.filesystem.*";
      "profiles.*.features.guardianv3.shadow_enabled";
      "skills.config.enabled";
      "skills.config.path";
      "tui.effects.starfield";
    ]
  in
  U.legacy_keys raw = Ok expected
  (* negative neighbour: a dynamic name must never leak into
     the label set (masking is the point of the test) *)
  &&
  match U.legacy_keys raw with
  | Ok keys ->
      not
        (List.exists
           (fun k ->
             contains k "SECRET" || contains k "dev"
             || contains k "example")
           keys)
  | Error _ -> false

let malformed_overrides_case () =
  match
    U.legacy_keys [ "missing-equals"; "future_setting=true" ]
  with
  | Error e ->
      contains e "unknown configuration field `future_setting`"
      (* differential: malformed alone is deferred, not an
         unknown-field error *)
      && U.legacy_keys [ "missing-equals" ] = Ok []
  | Ok _ -> false

let guardian_positions_case () =
  let raw =
    [
      "features.guardianv3=[512,true,true,true,['route',100],\
       {retrieval_instructions='read'},1]";
    ]
  in
  let parsed_ok =
    match U.parse_overrides raw with
    | Ok [ (_, value) ] -> (
        (* non-validating: guardianv3 stays positional, the
           nested housekeeper array is named *)
        match array_get 4 value with
        | Some housekeeper ->
            table_get "batch_timeout_ms" housekeeper
            = Some (U.TInt 100L)
            && table_get "routing_instructions" housekeeper
               = Some (U.TString "route")
            && array_get 0 value = Some (U.TInt 512L)
        | None -> false)
    | _ -> false
  in
  let keys_ok =
    match U.legacy_keys raw with
    | Ok keys ->
        List.mem
          "features.guardianv3.housekeeper.batch_timeout_ms"
          keys
    | Error _ -> false
  in
  let extra_err =
    match
      U.legacy_keys
        [ "profiles.dev.features.guardianv3.reviewer=\
           ['read',true]" ]
    with
    | Error _ -> true
    | Ok _ -> false
  in
  (* differentials: housekeeper named directly in
     parse_overrides; nested-table form names too; an
     over-long housekeeper errors instead of truncating *)
  let direct_ok =
    match
      U.parse_overrides
        [ "features.guardianv3.housekeeper=['route',100]" ]
    with
    | Ok [ (_, value) ] ->
        table_get "batch_timeout_ms" value = Some (U.TInt 100L)
    | _ -> false
  in
  let nested_ok =
    match
      U.parse_overrides
        [ "features={guardianv3={housekeeper=['route',100]}}" ]
    with
    | Ok [ (_, value) ] -> (
        match table_get "guardianv3" value with
        | Some g -> (
            match table_get "housekeeper" g with
            | Some h ->
                table_get "batch_timeout_ms" h
                = Some (U.TInt 100L)
            | None -> false)
        | None -> false)
    | _ -> false
  in
  let overlong_err =
    match
      U.parse_overrides
        [ "features.guardianv3.housekeeper=['route',100,1]" ]
    with
    | Error e -> contains e "too many positional fields"
    | Ok _ -> false
  in
  parsed_ok && keys_ok && extra_err && direct_ok && nested_ok
  && overlong_err

let parses_basic_scalar_case () =
  U.parse_toml_value "42" = Some (U.TInt 42L)
  && U.parse_toml_value "43" = Some (U.TInt 43L)

let parses_bool_case () =
  U.parse_toml_value "true" = Some (U.TBool true)
  && U.parse_toml_value "false" = Some (U.TBool false)

let fails_on_unquoted_string_case () =
  U.parse_toml_value "hello" = None
  (* neighbour: quoted form parses, so the failure is the
     missing quotes, not the word *)
  && U.parse_toml_value "\"hello\"" = Some (U.TString "hello")

let parses_array_case () =
  match U.parse_toml_value "[1, 2, 3]" with
  | Some (U.TArray items) ->
      List.length items = 3
      && items = [ U.TInt 1L; U.TInt 2L; U.TInt 3L ]
  | _ -> false

let canonicalizes_landlock_case () =
  U.parse_overrides [ "use_legacy_landlock=true" ]
  = Ok [ ("features.use_legacy_landlock", U.TBool true) ]
  (* differential: the already-canonical spelling is kept *)
  && U.parse_overrides [ "features.use_legacy_landlock=false" ]
     = Ok [ ("features.use_legacy_landlock", U.TBool false) ]

let prepends_root_overrides_case () =
  U.prepend_root_overrides
    ~root:[ "model=\"gpt-5.1\"" ]
    [ "model=\"gpt-5.2\"" ]
  = [ "model=\"gpt-5.1\""; "model=\"gpt-5.2\"" ]
  (* order is precedence: swapping root/sub swaps the list *)
  && U.prepend_root_overrides
       ~root:[ "model=\"gpt-5.2\"" ]
       [ "model=\"gpt-5.1\"" ]
     <> [ "model=\"gpt-5.1\""; "model=\"gpt-5.2\"" ]

let parses_inline_table_case () =
  match U.parse_toml_value "{a = 1, b = 2}" with
  | Some value ->
      table_get "a" value = Some (U.TInt 1L)
      && table_get "b" value = Some (U.TInt 2L)
      && table_get "c" value = None
  | None -> false

(* ---- format_env_display (4; 2 body/test divergence) ---- *)

let env_dash_case () =
  U.format_env_display None [] = "-"
  && U.format_env_display (Some []) [] = "-"

let env_sorted_case () =
  U.format_env_display
    (Some [ ("B", "two"); ("A", "one") ])
    []
  = "A=*****, B=*****"
  (* values never shown, order is by key not insertion *)
  && U.format_env_display
       (Some [ ("A", "one"); ("B", "two") ])
       []
     = "A=*****, B=*****"

let env_vars_case () =
  (* upstream test expects "TOKEN=<redacted>" (dropping
     PATH); upstream body masks every var.  Body wins. *)
  let body = U.format_env_display None [ "TOKEN"; "PATH" ] in
  body = "TOKEN=*****, PATH=*****" && body <> "TOKEN=<redacted>"

let env_combines_case () =
  let body =
    U.format_env_display
      (Some [ ("HOME", "/tmp") ])
      [ "TOKEN" ]
  in
  body = "HOME=*****, TOKEN=*****"
  && body <> "HOME=*****, TOKEN=<redacted>"

(* ---- override_usage (4) ---- *)

let launch_counts_case () =
  match
    U.override_usage_capture
      [
        "model=private-model";
        "model=another-model";
        "mcp_servers.private-server.env.SECRET=secret-value";
      ]
  with
  | Error _ -> false
  | Ok usage ->
      let calls =
        U.override_usage_record usage ~analytics_enabled:None
          ~command:"resume" ~sole_exclusion:"auto_start"
      in
      let launches =
        List.filter
          (fun (name, _) ->
            name = "codex.cli.config_override.launch")
          calls
      in
      let keys =
        List.filter_map
          (fun (name, tags) ->
            if name = "codex.cli.config_override.key" then
              List.assoc_opt "key" tags
            else None)
          calls
      in
      let exclusion_tagged =
        List.for_all
          (fun (_, tags) ->
            List.assoc_opt "sole_daemon_exclusion" tags
            = Some "auto_start")
          calls
      in
      List.length launches = 1
      && keys = [ "mcp_servers._.env._"; "model" ]
      && usage.U.ou_explicit_entries = 3
      && exclusion_tagged
      (* analytics opt-out suppresses every counter *)
      && U.override_usage_record usage
           ~analytics_enabled:(Some false) ~command:"resume"
           ~sole_exclusion:"auto_start"
         = []
      (* dynamic names never reach a tag *)
      && not
           (List.exists
              (fun k ->
                contains k "private" || contains k "SECRET")
              keys)

let aliases_one_field_case () =
  let key = "agents.max_concurrent_threads_per_session" in
  match
    U.override_usage_capture
      [ "agents={max_threads=4}"; key ^ "=4" ]
  with
  | Ok usage ->
      usage.U.ou_explicit_entries = 2
      && usage.U.ou_keys = [ key ]
  | Error _ -> false

let tui_migration_hint_case () =
  let before =
    match
      U.override_usage_capture [ "personality=pragmatic" ]
    with
    | Ok usage -> U.tui_migration_hint usage = None
    | Error _ -> false
  in
  let after =
    match
      U.override_usage_capture
        [
          "personality=pragmatic";
          "agents={enabled=true}";
          "log_dir=private-path";
          "memories={use_memories=true,\
           generate_memories=false}";
          "memories.use_memories=false";
        ]
    with
    | Ok usage ->
        U.tui_migration_hint usage
        = Some
            "-c/--config is deprecated for agents.enabled, \
             memories.use_memories, log_dir. Save defaults \
             in config.toml. Use an absolute path for \
             log_dir. Relative paths start in the folder \
             containing config.toml."
    | Error _ -> false
  in
  before && after

let tui_model_hint_case () =
  match
    U.override_usage_capture
      [ "model=private-model"; "model=another-model" ]
  with
  | Ok usage ->
      U.tui_migration_hint usage
      = Some
          "-c/--config is deprecated for model. Use --model \
           <MODEL> for new conversations."
  | Error _ -> false

(* ---- resume_command (7) ---- *)

let thread_id = "123e4567-e89b-12d3-a456-426614174000"

let resume_prefers_name_case () =
  U.resume_command (Some "my-thread") (Some thread_id)
  = Some "codex resume my-thread"
  (* empty name falls back to the id (filter upstream) *)
  && U.resume_command (Some "") (Some thread_id)
     = Some ("codex resume " ^ thread_id)

let resume_formats_id_case () =
  U.resume_command None (Some thread_id)
  = Some ("codex resume " ^ thread_id)

let resume_none_case () =
  U.resume_command None None = None
  && U.resume_command (Some "") None = None

let resume_quotes_case () =
  U.resume_command (Some "-starts-with-dash") None
  = Some "codex resume -- -starts-with-dash"
  && U.resume_command (Some "two words") None
     = Some "codex resume 'two words'"
  && U.resume_command (Some "quote'case") None
     = Some "codex resume \"quote'case\""

let resume_hint_picker_case () =
  U.resume_hint (Some "my-thread") (Some thread_id)
  = Some
      ("codex resume, then select my-thread (" ^ thread_id
     ^ ")")

let resume_hint_direct_case () =
  U.resume_hint None (Some thread_id)
  = Some ("codex resume " ^ thread_id)
  && U.resume_hint (Some "") (Some thread_id)
     = Some ("codex resume " ^ thread_id)

let resume_hint_requires_id_case () =
  U.resume_hint (Some "my-thread") None = None
  && U.resume_hint None None = None

(* ---- sandbox_mode_cli_arg (1) ---- *)

let sandbox_mapping_case () =
  U.sandbox_mode_cli_arg_to_protocol "read-only"
  = Some "read-only"
  && U.sandbox_mode_cli_arg_to_protocol "workspace-write"
     = Some "workspace-write"
  && U.sandbox_mode_cli_arg_to_protocol "danger-full-access"
     = Some "danger-full-access"
  && U.sandbox_mode_cli_arg_values
     = [ "read-only"; "workspace-write"; "danger-full-access" ]
  (* negative neighbours: no other spelling is a mode --
     fail-closed, never a silent default *)
  && U.sandbox_mode_cli_arg_to_protocol "danger" = None
  && U.sandbox_mode_cli_arg_to_protocol "ReadOnly" = None
  && U.sandbox_mode_cli_arg_to_protocol "" = None

(* ---- shared_options worktree (2) ---- *)

let shared_default : U.shared_options =
  {
    so_images = [];
    so_model = None;
    so_oss = false;
    so_oss_provider = None;
    so_config_profile_v2 = None;
    so_sandbox_mode = None;
    so_auto_review = false;
    so_dangerously_bypass = false;
    so_bypass_hook_trust = false;
    so_cwd = None;
    so_worktree = false;
    so_add_dir = [];
  }

let inherits_worktree_case () =
  let root = { shared_default with U.so_worktree = true } in
  let inherited =
    U.inherit_exec_root_options shared_default root
  in
  inherited.U.so_worktree
  (* a later default root never clears the choice *)
  && (U.inherit_exec_root_options inherited shared_default)
       .U.so_worktree
  (* differential: default root into default stays off *)
  && not
       (U.inherit_exec_root_options shared_default
          shared_default)
         .U.so_worktree

let applies_worktree_case () =
  let sub = { shared_default with U.so_worktree = true } in
  let applied = U.apply_subcommand_overrides shared_default sub in
  applied.U.so_worktree
  && (U.apply_subcommand_overrides applied shared_default)
       .U.so_worktree
  && not
       (U.apply_subcommand_overrides shared_default
          shared_default)
         .U.so_worktree

let probes () =
  [
    ( "config_override legacy_override_labels_mask_names_\
       and_deduplicate_spellings",
      legacy_override_labels_case () );
    ( "config_override malformed_overrides_do_not_hide_\
       unknown_fields",
      malformed_overrides_case () );
    ( "config_override guardian_positions_follow_the_frozen_\
       field_order",
      guardian_positions_case () );
    ("config_override parses_basic_scalar",
     parses_basic_scalar_case ());
    ("config_override parses_bool", parses_bool_case ());
    ( "config_override fails_on_unquoted_string",
      fails_on_unquoted_string_case () );
    ("config_override parses_array", parses_array_case ());
    ( "config_override canonicalizes_use_legacy_landlock_\
       alias",
      canonicalizes_landlock_case () );
    ( "config_override prepends_root_overrides",
      prepends_root_overrides_case () );
    ( "config_override parses_inline_table",
      parses_inline_table_case () );
    ( "format_env_display returns_dash_when_empty",
      env_dash_case () );
    ( "format_env_display formats_sorted_env_pairs",
      env_sorted_case () );
    ( "format_env_display formats_env_vars_with_dollar_\
       prefix (body wins divergence)",
      env_vars_case () );
    ( "format_env_display combines_env_pairs_and_vars \
       (body wins divergence)",
      env_combines_case () );
    ( "override_usage launch_counts_redact_dynamic_names_\
       and_deduplicate_keys",
      launch_counts_case () );
    ( "override_usage aliases_count_as_one_canonical_field",
      aliases_one_field_case () );
    ( "override_usage tui_migration_hint_groups_only_\
       explicit_migrating_keys",
      tui_migration_hint_case () );
    ( "override_usage tui_model_hint_recommends_model_flag_\
       for_new_conversations",
      tui_model_hint_case () );
    ("resume_command prefers_name_over_id",
     resume_prefers_name_case ());
    ( "resume_command formats_thread_id_when_name_is_missing",
      resume_formats_id_case () );
    ( "resume_command returns_none_without_a_resume_target",
      resume_none_case () );
    ( "resume_command quotes_thread_names_when_needed",
      resume_quotes_case () );
    ( "resume_command resume_hint_names_picker_item_with_id",
      resume_hint_picker_case () );
    ( "resume_command resume_hint_uses_direct_id_command_\
       without_name",
      resume_hint_direct_case () );
    ( "resume_command resume_hint_requires_thread_id",
      resume_hint_requires_id_case () );
    ( "sandbox_mode_cli_arg maps_cli_args_to_protocol_modes",
      sandbox_mapping_case () );
    ( "shared_options inherits_worktree_from_root_without_\
       clearing_subcommand_choice",
      inherits_worktree_case () );
    ( "shared_options applies_worktree_subcommand_override_\
       without_clearing_root_choice",
      applies_worktree_case () );
  ]
