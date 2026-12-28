(* Upstream unit-test semantic pins for the config line.

   Selection (main paths + true-diff clusters, not the full 566
   config-crate tests): config_toml_tests, merge_tests,
   strict_config_tests, types_tests, shell_environment_policy_tests,
   permissions_toml_tests, fingerprint_tests, mcp_types_tests,
   marketplace_edit tests, loader layer_precedence / layer_selection /
   diagnostics tests.  Each upstream test fn is registered once with
   a verdict (consistent / drift / true / blocked); consistent and
   drift entries carry an executable check below pinning the same
   input -> output/state/error semantics (not the Rust test shape).
   Drift = occx follows source 52baeae where the oracle binary is
   older.  The fourteen formerly blocked entries were deepened
   2026-12-24 (codex_config_loader_blocked_surfaces); blocked = 0. *)

module T = Codex_config.Codex_toml
module Ty = Codex_config.Codex_config_toml_types
module M = Codex_config.Codex_config_merge
module L = Codex_config.Codex_config_loader
module LS = Codex_config.Codex_config_layer_source
module D = Codex_config.Codex_config_diagnostics
module Mcp = Codex_config.Codex_config_mcp
module Ext = Codex_config.Codex_config_extensions
module Shell = Codex_config.Codex_config_path_and_shell_env
module Tui = Codex_config.Codex_config_tui
module Edit = Codex_config.Codex_toml_edit
module State = Codex_config.Codex_config_layer_stack_state
module B = Codex_config.Codex_config_loader_blocked_surfaces
module Req = Codex_config.Codex_config_requirements
module Thread = Codex_config.Codex_config_thread_scoped_config
module Perm = Codex_config.Codex_config_permissions

let results : (string, bool) Hashtbl.t = Hashtbl.create 192

let check name ok =
  Hashtbl.replace results name ok;
  if not ok then Printf.printf "FAIL %s\n%!" name

let parse src = match T.parse src with Ok v -> v | Error e -> failwith e.message

let rec canon = function
  | T.Table entries ->
      T.Table
        (List.sort
           (fun (a, _) (b, _) -> String.compare a b)
           (List.map (fun (k, v) -> (k, canon v)) entries))
  | T.Array xs -> T.Array (List.map canon xs)
  | v -> v

let toml_eq a b = canon a = canon b
let merge_eq base overlay expected =
  toml_eq (M.merge_toml_values (parse base) (parse overlay)) (parse expected)

let cli_eq overrides expected =
  toml_eq (M.build_cli_overrides_layer overrides) (parse expected)

let decode_result src =
  match T.parse src with
  | Error e -> Error e.message
  | Ok v -> (
      match Ty.decode v with
      | Ok cfg -> Ok cfg
      | Error e -> Error (String.concat "." e.Ty.path ^ ": " ^ e.Ty.message))

let decode_ok src = Result.is_ok (decode_result src)

let decode_err_exact src expected =
  match decode_result src with Error e -> e = expected | Ok _ -> false

let raw_get path src =
  match decode_result src with
  | Ok cfg -> T.get_path path cfg.Ty.raw
  | Error _ -> None

let mcp_result src =
  match T.parse src with
  | Error e -> Error e.message
  | Ok v -> Mcp.decode_mcp_server "s" v

let mcp_err_exact src expected =
  match mcp_result src with Error e -> e = expected | Ok _ -> false

(* ---------- config_toml_tests ---------- *)

let () =
  check "parses_bundled_skills_config"
    (let src =
       "[skills]\ninclude_instructions = false\nmax_context_tokens = 1200\n\
        [skills.bundled]\nenabled = false\n"
     in
     let skills =
       Ext.decode_skills_config (Option.get (T.get "skills" (parse src)))
     in
     decode_ok src && skills.Ext.bundled_enabled = Some false
     && skills.Ext.include_instructions = Some false
     && skills.Ext.max_context_tokens = Some 1200
     && skills.Ext.config = []
     && decode_err_exact "[skills]\nmax_context_tokens = 0\n"
          "skills.max_context_tokens: invalid value: integer `0`, \
           expected a nonzero usize"
     && decode_err_exact "[skills]\nmax_context_tokens = -1\n"
          "skills.max_context_tokens: invalid value: integer `-1`, \
           expected a nonzero usize");
  check "tools_web_search_true_deserializes_to_none"
    (decode_ok "[tools]\nweb_search = true\n"
    && Ty.tools_toml_of_raw (parse "[tools]\nweb_search = true\n")
       = Ok
           {
             Ty.web_search = None;
             experimental_request_user_input = None;
             update_plan = None;
             image_generation_storage = None;
             history = None;
             notes = None;
           }
    && Ty.tools_web_search_config (parse "[tools]\nweb_search = true\n")
       = Ok None
    && Ty.tools_web_search_config
         (parse "[tools.web_search]\nallowed_domains = ['example.com']\n")
       = Ok
           (Some
              (T.Table
                 [
                   ( "allowed_domains",
                     T.Array [ T.String "example.com" ] );
                 ]))
    (* WebSearchToolConfig: no serde deny_unknown_fields, unknown
       keys ignored; known-field type errors fail the untagged enum *)
    && decode_ok
         "[tools.web_search]\nallowed_domains = ['example.com']\n\
          bogus = 1\n"
    && decode_ok "[tools.web_search.location]\nplanet = 'earth'\n"
    && List.for_all
         (fun src ->
           decode_err_exact src
             "tools.web_search: data did not match any variant of \
              untagged enum WebSearchToolConfigInput")
         [
           "[tools.web_search]\ncontext_size = 'huge'\n";
           "[tools.web_search]\nallowed_domains = [1]\n";
           "[tools.web_search.location]\ncountry = 1\n";
           "[tools.web_search.location]\nregion = 1\n";
           "[tools.web_search.location]\ncity = 1\n";
           "[tools.web_search.location]\ntimezone = 1\n";
           "[tools.web_search]\ncontext_size = 1\n";
           "[tools.web_search]\nallowed_domains = 'example.com'\n";
         ]
    && List.for_all
         (fun size ->
           Ty.tools_web_search_config
             (parse ("[tools.web_search]\ncontext_size = '" ^ size ^ "'\n"))
           = Ok (Some (T.Table [ ("context_size", T.String size) ]))
           && decode_ok
                ("[tools.web_search]\ncontext_size = '" ^ size ^ "'\n"))
         [ "low"; "medium"; "high" ]
    && Ty.tools_web_search_config
         (parse
            "[tools.web_search.location]\ncountry = 'US'\nregion = 'CA'\n\
             city = 'SF'\ntimezone = 'America/Los_Angeles'\n")
       = Ok
           (Some
              (T.Table
                 [
                   ( "location",
                     T.Table
                       [
                         ("country", T.String "US");
                         ("region", T.String "CA");
                         ("city", T.String "SF");
                         ("timezone", T.String "America/Los_Angeles");
                       ] );
                 ])));
  check "tools_web_search_false_deserializes_to_none"
    (decode_ok "[tools]\nweb_search = false\n"
     && Ty.tools_toml_of_raw (parse "[tools]\nweb_search = false\n")
        = Ok
            {
              Ty.web_search = None;
              experimental_request_user_input = None;
              update_plan = None;
              image_generation_storage = None;
              history = None;
              notes = None;
            }
     && Ty.tools_web_search_config (parse "[tools]\nweb_search = 'x'\n")
        = Error
            "data did not match any variant of untagged enum \
             WebSearchToolConfigInput"
     && Ty.tools_web_search_config (parse "[tools]\nweb_search = 1\n")
        = Error
            "data did not match any variant of untagged enum \
             WebSearchToolConfigInput");
  check "tools_experimental_request_user_input_defaults_to_enabled"
    (decode_ok "[tools.experimental_request_user_input]\n"
    && (match
          Ty.tools_toml_of_raw
            (parse "[tools.experimental_request_user_input]\n")
        with
       | Ok tools ->
           tools.Ty.web_search = None
           && tools.Ty.experimental_request_user_input = Some true
           && tools.Ty.update_plan = None
           && tools.Ty.image_generation_storage = None
           && tools.Ty.history = None && tools.Ty.notes = None
       | Error _ -> false)
    && (match Ty.tools_toml_of_raw (parse "") with
       | Ok tools -> tools.Ty.experimental_request_user_input = None
       | Error _ -> false));

  check "tools_experimental_request_user_input_can_be_disabled"
    (let src =
       "[tools.experimental_request_user_input]\nenabled = false\n"
     in
     decode_ok src
     && (match Ty.tools_toml_of_raw (parse src) with
        | Ok tools ->
            tools
            = {
                Ty.web_search = None;
                experimental_request_user_input = Some false;
                update_plan = None;
                image_generation_storage = None;
                history = None;
                notes = None;
              }
        | Error _ -> false));
  check "legacy_agent_job_max_runtime_seconds_is_accepted_as_noop"
    (let src = "[agents]\njob_max_runtime_seconds = 900\n" in
     decode_ok src
     && raw_get [ "agents"; "job_max_runtime_seconds" ] src
        = Some (T.Integer 900L)
     && List.for_all
          (fun key -> raw_get [ "agents"; key ] src = None)
          [
            "enabled";
            "max_concurrent_threads_per_session";
            "max_threads";
            "max_depth";
          ]);
  
  check "agents_max_threads_alias_matches_canonical_config"
    (let legacy = parse "[agents]\nmax_threads = 7\n" in
     let canonical =
       parse "[agents]\nmax_concurrent_threads_per_session = 7\n"
     in
     merge_eq "" "[agents]\nmax_threads = 7\n"
       "[agents]\nmax_concurrent_threads_per_session = 7\n"
     && raw_get [ "agents"; "max_threads" ] "[agents]\nmax_threads = 7\n"
        = Some (T.Integer 7L)
     && raw_get
          [ "agents"; "max_concurrent_threads_per_session" ]
          "[agents]\nmax_concurrent_threads_per_session = 7\n"
        = Some (T.Integer 7L)
     && toml_eq
          (M.merge_toml_values (parse "") legacy)
          (M.merge_toml_values (parse "") canonical)
     &&
     let serialized =
       T.to_string
         (M.merge_toml_values (parse "") legacy)
     in
     serialized = "\n[agents]\nmax_concurrent_threads_per_session = 7\n"
     (* round 25 alias exactness: ill-typed alias values report
        the canonical path; alias + canonical in one table is a
        duplicate field in direct decode, in document order *)
     && List.for_all
          (fun (src, message) -> decode_err_exact src message)
          [
            ( "[agents]\nmax_threads = \"x\"\n",
              "agents.max_concurrent_threads_per_session: invalid \
               type: string \"x\", expected usize" );
            ( "[agents]\nmax_threads = -1\n",
              "agents.max_concurrent_threads_per_session: invalid \
               value: integer `-1`, expected usize" );
            ( "[agents]\nmax_threads = 1.5\n",
              "agents.max_concurrent_threads_per_session: invalid \
               type: floating point `1.5`, expected usize" );
            ( "[agents]\nmax_threads = true\n",
              "agents.max_concurrent_threads_per_session: invalid \
               type: boolean `true`, expected usize" );
            ( "[agents]\nmax_threads = [7]\n",
              "agents.max_concurrent_threads_per_session: invalid \
               type: sequence, expected usize" );
            ( "[agents]\nmax_threads = { value = 7 }\n",
              "agents.max_concurrent_threads_per_session: invalid \
               type: map, expected usize" );
            ( "[agents]\nmax_threads = 7\n\
               max_concurrent_threads_per_session = 7\n",
              "agents: duplicate field \
               `max_concurrent_threads_per_session`" );
            ( "[agents]\nmax_concurrent_threads_per_session = 7\n\
               max_threads = 7\n",
              "agents: duplicate field \
               `max_concurrent_threads_per_session`" );
            (* duplicate is raised before the second value is
               type-checked, whichever spelling comes second *)
            ( "[agents]\nmax_threads = 7\n\
               max_concurrent_threads_per_session = \"x\"\n",
              "agents: duplicate field \
               `max_concurrent_threads_per_session`" );
            ( "[agents]\nmax_concurrent_threads_per_session = 7\n\
               max_threads = \"x\"\n",
              "agents: duplicate field \
               `max_concurrent_threads_per_session`" );
            (* an ill-typed first value errors before the
               duplicate is seen *)
            ( "[agents]\nmax_threads = \"x\"\n\
               max_concurrent_threads_per_session = 7\n",
              "agents.max_concurrent_threads_per_session: invalid \
               type: string \"x\", expected usize" );
            ( "[agents]\nmax_concurrent_threads_per_session = \"x\"\n\
               max_threads = 7\n",
              "agents.max_concurrent_threads_per_session: invalid \
               type: string \"x\", expected usize" );
          ]
     && decode_ok
          "[agents]\nmax_threads = 7\n[agents.researcher]\n\
           description = \"Research.\"\n"
     && decode_ok "[agents]\nmax_threads = 0\n");

  check "rejects_provider_auth_with_env_key"
    (decode_err_exact
       "[model_providers.corp]\nname = \"Corp\"\nenv_key = \"CORP_TOKEN\"\n\
        [model_providers.corp.auth]\ncommand = \"print-token\"\n"
       "model_providers: model_providers.corp: provider auth cannot be \
        combined with env_key");

  check "rejects_provider_aws_for_custom_provider"
    (decode_err_exact
       "[model_providers.custom]\nname = \"Custom Provider\"\n\
        [model_providers.custom.aws]\nprofile = \"codex-bedrock\"\n"
       "model_providers: model_providers.custom: provider aws is only \
        supported for `amazon-bedrock` or `amazon-bedrock-runtime`");
  check "accepts_amazon_bedrock_aws_profile_override"
    (let src =
       "[model_providers.amazon-bedrock.aws]\nprofile = \"codex-bedrock\"\n\
        region = \"us-west-2\"\n"
     in
     decode_ok src
     && raw_get [ "model_providers"; "amazon-bedrock"; "aws"; "profile" ] src
        = Some (T.String "codex-bedrock")
     && raw_get [ "model_providers"; "amazon-bedrock"; "aws"; "region" ] src
        = Some (T.String "us-west-2"));
  check "config_toml_rejects_unsupported_amazon_bedrock_overrides"
    (decode_err_exact
       "model_provider = \"amazon-bedrock\"\n\
        [model_providers.amazon-bedrock]\nname = \"Custom Bedrock\"\n\
        requires_openai_auth = true\nsupports_websockets = true\n"
       "model_providers: model_providers.amazon-bedrock only supports \
        changing \
        `base_url`, `auth`, `http_headers`, `aws.profile`, \
        `aws.region`, `aws.credential_export`, and `aws.auth_refresh`; \
        other non-default provider fields are not supported");
  check "config_toml_deserializes_auto_review_policy"
    (raw_get [ "auto_review"; "policy" ]
       "[auto_review]\npolicy = \"Use the user-configured guardian policy.\"\n"
     = Some (T.String "Use the user-configured guardian policy.")
    && decode_ok
         "[auto_review]\npolicy = \"Use the user-configured guardian policy.\"\n"
    && raw_get [ "auto_review"; "policy" ] "" = None);
  check "desktop_toml_round_trips_opaque_nested_values"
    (let src =
       "[desktop]\nappearanceTheme = \"dark\"\nselected-avatar-id = \"codex\"\n\
        recentViews = [\"threads\", \"settings\"]\n[desktop.workspace]\n\
        collapsed = true\nwidth = 320\npane = { selected = \"console\", \
        expanded = false }\n"
     in
     decode_ok src
     && raw_get [ "desktop"; "appearanceTheme" ] src
        = Some (T.String "dark")
     && raw_get [ "desktop"; "selected-avatar-id" ] src
        = Some (T.String "codex")
     && raw_get [ "desktop"; "recentViews" ] src
        = Some (T.Array [ T.String "threads"; T.String "settings" ])
     && raw_get [ "desktop"; "workspace"; "collapsed" ] src
        = Some (T.Boolean true)
     && raw_get [ "desktop"; "workspace"; "width" ] src
        = Some (T.Integer 320L)
     && raw_get [ "desktop"; "workspace"; "pane"; "selected" ] src
        = Some (T.String "console")
     && raw_get [ "desktop"; "workspace"; "pane"; "expanded" ] src
        = Some (T.Boolean false)
     && toml_eq (parse (T.to_string (parse src))) (parse src)
     && decode_ok (T.to_string (parse src)));
  check "otel_headers_helper_interval_must_be_positive"
    (decode_err_exact
       "[otel]\nheaders_helper = 'helper'\n\
        headers_helper_refresh_interval_ms = 0\n"
       "otel.headers_helper_refresh_interval_ms: invalid value: \
        integer `0`, expected a nonzero u64"
    && raw_get [ "otel"; "headers_helper" ]
         "[otel]\nheaders_helper = 'helper'\n\
          headers_helper_refresh_interval_ms = 900000\n"
       = Some (T.String "helper")
    && raw_get [ "otel"; "headers_helper_refresh_interval_ms" ]
         "[otel]\nheaders_helper = 'helper'\n\
          headers_helper_refresh_interval_ms = 900000\n"
       = Some (T.Integer 900000L))

(* ---------- merge_tests ---------- *)

let () =

  check "merge_toml_values_normalizes_legacy_key_from_base_layer"
    (let merged = M.merge_toml_values (parse "[memories]
no_memories_if_mcp_or_web_search = false
") (parse "[memories]
disable_on_external_context = true
") in
     toml_eq merged (parse "[memories]
disable_on_external_context = true
")
     &&
     match Ty.decode merged with
     | Ok cfg -> T.get_path ["memories"; "disable_on_external_context"] cfg.Ty.raw = Some (T.Boolean true)
     | Error _ -> false);

  check "merge_toml_values_normalizes_legacy_key_from_overlay_layer"
    (let merged = M.merge_toml_values (parse "[memories]
disable_on_external_context = false
") (parse "[memories]
no_memories_if_mcp_or_web_search = true
") in
     toml_eq merged (parse "[memories]
disable_on_external_context = true
")
     &&
     match Ty.decode merged with
     | Ok cfg -> T.get_path ["memories"; "disable_on_external_context"] cfg.Ty.raw = Some (T.Boolean true)
     | Error _ -> false);
  check "merge_toml_values_prefers_canonical_key_when_one_layer_has_both_names"
    (merge_eq ""
       "[memories]\ndisable_on_external_context = true\n\
        no_memories_if_mcp_or_web_search = false\n"
       "[memories]\ndisable_on_external_context = true\n"
     (* round 25 alias exactness: the three key_aliases.rs
        spellings canonicalize on merge (canonical wins in
        either order), ghost_snapshot serde aliases do not *)
     && merge_eq ""
          "[memories]\nno_memories_if_mcp_or_web_search = false\n\
           disable_on_external_context = true\n"
          "[memories]\ndisable_on_external_context = true\n"
     && merge_eq "" "[memories]\nno_memories_if_mcp_or_web_search = true\n"
          "[memories]\ndisable_on_external_context = true\n"
     && merge_eq ""
          "[agents]\nmax_threads = 4\n\
           max_concurrent_threads_per_session = 7\n"
          "[agents]\nmax_concurrent_threads_per_session = 7\n"
     && merge_eq ""
          "[agents]\nmax_concurrent_threads_per_session = 7\n\
           max_threads = 4\n"
          "[agents]\nmax_concurrent_threads_per_session = 7\n"
     && merge_eq "" "[tui]\nwhimsy = false\n"
          "[tui.effects]\nstarfield = false\n"
     && merge_eq ""
          "[tui]\nwhimsy = false\n[tui.effects]\nstarfield = true\n"
          "[tui.effects]\nstarfield = true\n"
     && merge_eq ""
          "[tui.effects]\nstarfield = true\n[tui]\nwhimsy = false\n"
          "[tui.effects]\nstarfield = true\n"
     (* whimsy under a scalar effects table is dropped, as
        upstream remove-then-continue does *)
     && merge_eq "" "[tui]\nwhimsy = false\neffects = true\n"
          "[tui]\neffects = true\n"
     && merge_eq ""
          "[ghost_snapshot]\nignore_untracked_files_over_bytes = 10\n\
           ignore_large_untracked_files = 20\n"
          "[ghost_snapshot]\nignore_untracked_files_over_bytes = 10\n\
           ignore_large_untracked_files = 20\n"
     (* ill-typed merged whimsy surfaces at the canonical path *)
     && (match
           Ty.decode
             (M.merge_toml_values (parse "") (parse "[tui]\nwhimsy = 'yes'\n"))
         with
         | Error e ->
             e.Ty.path = [ "tui"; "effects"; "starfield" ]
             && e.Ty.message
                = "invalid type: string \"yes\", expected a boolean"
         | Ok _ -> false)
     (* direct decode: memories/ghost alias values type-check
        at the canonical path *)
     && List.for_all
          (fun (src, message) -> decode_err_exact src message)
          [
            ( "[memories]\nno_memories_if_mcp_or_web_search = \"yes\"\n",
              "memories.disable_on_external_context: invalid type: \
               string \"yes\", expected a boolean" );
            ( "[memories]\nno_memories_if_mcp_or_web_search = 1\n",
              "memories.disable_on_external_context: invalid type: \
               integer `1`, expected a boolean" );
            ( "[memories]\nno_memories_if_mcp_or_web_search = 1.5\n",
              "memories.disable_on_external_context: invalid type: \
               floating point `1.5`, expected a boolean" );
            ( "[memories]\nno_memories_if_mcp_or_web_search = [true]\n",
              "memories.disable_on_external_context: invalid type: \
               sequence, expected a boolean" );
            ( "[memories]\nno_memories_if_mcp_or_web_search = {}\n",
              "memories.disable_on_external_context: invalid type: \
               map, expected a boolean" );
            ( "[ghost_snapshot]\n\
               ignore_untracked_files_over_bytes = \"10\"\n",
              "ghost_snapshot.ignore_large_untracked_files: invalid \
               type: string \"10\", expected i64" );
            ( "[ghost_snapshot]\n\
               ignore_untracked_files_over_bytes = 1.5\n",
              "ghost_snapshot.ignore_large_untracked_files: invalid \
               type: floating point `1.5`, expected i64" );
            ( "[ghost_snapshot]\n\
               ignore_untracked_files_over_bytes = true\n",
              "ghost_snapshot.ignore_large_untracked_files: invalid \
               type: boolean `true`, expected i64" );
            ( "[ghost_snapshot]\n\
               ignore_untracked_files_over_bytes = [10]\n",
              "ghost_snapshot.ignore_large_untracked_files: invalid \
               type: sequence, expected i64" );
            ( "[ghost_snapshot]\n\
               large_untracked_dir_warning_threshold = \"10\"\n",
              "ghost_snapshot.ignore_large_untracked_dirs: invalid \
               type: string \"10\", expected i64" );
            ( "[ghost_snapshot]\n\
               large_untracked_dir_warning_threshold = 1.5\n",
              "ghost_snapshot.ignore_large_untracked_dirs: invalid \
               type: floating point `1.5`, expected i64" );
            (* alias + canonical duplicates, both orders *)
            ( "[memories]\nno_memories_if_mcp_or_web_search = true\n\
               disable_on_external_context = false\n",
              "memories: duplicate field \
               `disable_on_external_context`" );
            ( "[memories]\ndisable_on_external_context = false\n\
               no_memories_if_mcp_or_web_search = true\n",
              "memories: duplicate field \
               `disable_on_external_context`" );
            ( "[memories]\ndisable_on_external_context = false\n\
               no_memories_if_mcp_or_web_search = \"yes\"\n",
              "memories: duplicate field \
               `disable_on_external_context`" );
            ( "[memories]\nno_memories_if_mcp_or_web_search = \"yes\"\n\
               disable_on_external_context = false\n",
              "memories.disable_on_external_context: invalid type: \
               string \"yes\", expected a boolean" );
            ( "[ghost_snapshot]\n\
               ignore_untracked_files_over_bytes = 10\n\
               ignore_large_untracked_files = 20\n",
              "ghost_snapshot: duplicate field \
               `ignore_large_untracked_files`" );
            ( "[ghost_snapshot]\nignore_large_untracked_files = 20\n\
               ignore_untracked_files_over_bytes = 10\n",
              "ghost_snapshot: duplicate field \
               `ignore_large_untracked_files`" );
            ( "[ghost_snapshot]\n\
               large_untracked_dir_warning_threshold = 10\n\
               ignore_large_untracked_dirs = 20\n",
              "ghost_snapshot: duplicate field \
               `ignore_large_untracked_dirs`" );
            ( "[ghost_snapshot]\nignore_large_untracked_dirs = 20\n\
               large_untracked_dir_warning_threshold = \"x\"\n",
              "ghost_snapshot: duplicate field \
               `ignore_large_untracked_dirs`" );
            ( "[ghost_snapshot]\n\
               large_untracked_dir_warning_threshold = \"x\"\n\
               ignore_large_untracked_dirs = 20\n",
              "ghost_snapshot.ignore_large_untracked_dirs: invalid \
               type: string \"x\", expected i64" );
          ]
     (* ghost aliases survive merge, so merged decode still
        duplicate-errors (no key-alias normalization) *)
     && (match
           Ty.decode
             (M.merge_toml_values (parse "")
                (parse
                   "[ghost_snapshot]\n\
                    ignore_untracked_files_over_bytes = 10\n\
                    ignore_large_untracked_files = 20\n"))
         with
         | Error e ->
             e.Ty.path = [ "ghost_snapshot" ]
             && e.Ty.message
                = "duplicate field `ignore_large_untracked_files`"
         | Ok _ -> false)
     && decode_ok
          "[ghost_snapshot]\nignore_untracked_files_over_bytes = -10\n\
           large_untracked_dir_warning_threshold = -20\n"
     && decode_ok "[memories]\nno_memories_if_mcp_or_web_search = true\n"
     && raw_get [ "ghost_snapshot"; "ignore_untracked_files_over_bytes" ]
          "[ghost_snapshot]\nignore_untracked_files_over_bytes = 10\n"
        = Some (T.Integer 10L));

  check "merge_toml_values_normalizes_legacy_agents_key_across_layers"
    (let merged = M.merge_toml_values (parse "[agents]
max_threads = 4
") (parse "[agents]
max_concurrent_threads_per_session = 7
") in
     toml_eq merged (parse "[agents]
max_concurrent_threads_per_session = 7
")
     &&
     match Ty.decode merged with
     | Ok cfg -> T.get_path ["agents"; "max_concurrent_threads_per_session"] cfg.Ty.raw = Some (T.Integer 7L)
     | Error _ -> false);

  check "merge_toml_values_normalizes_legacy_agents_key_from_overlay"
    (let merged = M.merge_toml_values (parse "[agents]
max_concurrent_threads_per_session = 4
") (parse "[agents]
max_threads = 7
") in
     toml_eq merged (parse "[agents]
max_concurrent_threads_per_session = 7
")
     &&
     match Ty.decode merged with
     | Ok cfg -> T.get_path ["agents"; "max_concurrent_threads_per_session"] cfg.Ty.raw = Some (T.Integer 7L)
     | Error _ -> false);
  check "merge_multi_agent_v2_table_preserves_legacy_boolean_toggle"
    (List.for_all
       (fun path ->
         merge_eq
           (Printf.sprintf "[%s]\nmulti_agent_v2 = true\n" path)
           (Printf.sprintf
              "[%s.multi_agent_v2]\nsubagent_usage_hint_text = \"Delegate \
               carefully.\"\n"
              path)
           (Printf.sprintf
              "[%s.multi_agent_v2]\nenabled = true\n\
               subagent_usage_hint_text = \"Delegate carefully.\"\n"
              path))
       [ "features"; "profiles.work.features" ]);
  check "merge_multi_agent_v2_boolean_preserves_existing_feature_table"
    (List.for_all
       (fun path ->
         merge_eq
           (Printf.sprintf
              "[%s.multi_agent_v2]\nenabled = true\n\
               subagent_usage_hint_text = \"Delegate carefully.\"\n"
              path)
           (Printf.sprintf "[%s]\nmulti_agent_v2 = false\n" path)
           (Printf.sprintf
              "[%s.multi_agent_v2]\nenabled = false\n\
               subagent_usage_hint_text = \"Delegate carefully.\"\n"
              path))
       [ "features"; "profiles.work.features" ]);
  check "merge_multi_agent_v2_compatibility_excludes_opaque_desktop_paths"
    (merge_eq "[desktop.features.multi_agent_v2]\nenabled = true\n"
       "[desktop.features]\nmulti_agent_v2 = false\n"
       "[desktop.features]\nmulti_agent_v2 = false\n"
    && merge_eq "[desktop.features]\nmulti_agent_v2 = true\n"
         "[desktop.features.multi_agent_v2]\ncustom = true\n"
         "[desktop.features.multi_agent_v2]\ncustom = true\n");
  check "multi_agent_v2_cli_overrides_preserve_boolean_and_nested_configuration"
    (List.for_all
       (fun path ->
         let instructions =
           ( path ^ ".multi_agent_v2.subagent_usage_hint_text",
             T.String "Delegate carefully." )
         in
         let enabled = (path ^ ".multi_agent_v2", T.Boolean true) in
         let table =
           ( path ^ ".multi_agent_v2",
             parse "subagent_usage_hint_text = \"Delegate carefully.\"\n" )
         in
         let expected =
           Printf.sprintf
             "[%s.multi_agent_v2]\nenabled = true\n\
              subagent_usage_hint_text = \"Delegate carefully.\"\n"
             path
         in
         List.for_all
           (fun ov -> cli_eq ov expected)
           [
             [ enabled; instructions ];
             [ instructions; enabled ];
             [ enabled; table ];
             [ table; enabled ];
           ])
       [ "features"; "profiles.work.features" ]);
  check "boolean_overrides_preserve_nested_option"
    (List.for_all
       (fun (feature, toggle, option) ->
         List.for_all
           (fun path ->
             List.for_all
               (fun enabled ->
                 let toggle_ov =
                   (path ^ "." ^ feature, T.Boolean enabled)
                 in
                 let nested =
                   (path ^ "." ^ feature ^ "." ^ option, T.Boolean true)
                 in
                 let expected =
                   Printf.sprintf "[%s.%s]\n%s = %b\n%s = true\n" path
                     feature toggle enabled option
                 in
                 cli_eq [ toggle_ov; nested ] expected
                 && cli_eq [ nested; toggle_ov ] expected
                 && merge_eq
                      (Printf.sprintf "[%s]\n%s = %b\n" path feature enabled)
                      (Printf.sprintf "[%s.%s]\n%s = true\n" path feature
                         option)
                      expected
                 && merge_eq
                      (Printf.sprintf "[%s.%s]\n%s = true\n" path feature
                         option)
                      (Printf.sprintf "[%s]\n%s = %b\n" path feature enabled)
                      expected)
               [ true; false ])
           [ "features"; "profiles.work.features" ])
       [
         ("code_mode", "enabled", "experimental_show_cell_overhead");
         ("guardianv2", "enabled", "async_elastic_budgeting");
         ("send_message_to_user_async", "root_agent", "subagents");
       ]);
  check "structured_feature_overrides_preserve_disabled_state_and_settings"
    (List.for_all
       (fun (feature, key, value) ->
         List.for_all
           (fun path ->
             let disabled = (path ^ "." ^ feature, T.Boolean false) in
             let setting =
               (path ^ "." ^ feature ^ "." ^ key, T.String value)
             in
             let expected =
               Printf.sprintf "[%s.%s]\nenabled = false\n%s = \"%s\"\n" path
                 feature key value
             in
             cli_eq [ disabled; setting ] expected
             && cli_eq [ setting; disabled ] expected
             && merge_eq
                  (Printf.sprintf "[%s]\n%s = false\n" path feature)
                  (Printf.sprintf "[%s.%s]\n%s = \"%s\"\n" path feature key
                     value)
                  expected
             && merge_eq
                  (Printf.sprintf "[%s.%s]\n%s = \"%s\"\n" path feature key
                     value)
                  (Printf.sprintf "[%s]\n%s = false\n" path feature)
                  expected)
           [ "features"; "profiles.work.features" ])
       [
         ("sleep_tool", "mode", "always_on");
         ("runtime_agent_instances", "mode", "assertion_only");
         ("guardianv3", "reviewer.retrieval_instructions", "Check revocations.");
       ]);
  check "network_proxy_feature_overrides_preserve_credential_broker_configuration"
    (let enabled = ("features.network_proxy", T.Boolean true) in
     let broker =
       ("features.network_proxy.credential_broker", T.Boolean true)
     in
     let expected =
       "[features.network_proxy]\nenabled = true\ncredential_broker = true\n"
     in
     cli_eq [ enabled; broker ] expected
     && cli_eq [ broker; enabled ] expected
     && merge_eq "[features]\nnetwork_proxy = true\n"
          "[features.network_proxy]\ncredential_broker = true\n" expected);
  check "higher_priority_credential_provider_replaces_overlapping_sources"
    (List.for_all
       (fun (path, base_source, overlay_source, keep_default) ->
         let default_provider =
           Printf.sprintf
             "[%s.network_proxy.credentials.default]\nenv = ['%s']\n\
              url_prefixes = ['https://default.example']\n"
             path base_source
         in
         let base =
           default_provider
           ^ Printf.sprintf
               "[%s.network_proxy.credentials.shared]\nenv = \
                ['SHARED_TOKEN']\npatterns = ['shared_[a-z]+']\n"
               path
         in
         let overlay =
           Printf.sprintf
             "[%s.network_proxy.credentials.override]\nenv = ['%s']\n\
              url_prefixes = ['https://override.example']\n\
              [%s.network_proxy.credentials.shared]\n\
              url_prefixes = ['https://shared.example']\n"
             path overlay_source path
         in
         let expected =
           (if keep_default then default_provider else "")
           ^ Printf.sprintf
               "[%s.network_proxy.credentials.override]\nenv = ['%s']\n\
                url_prefixes = ['https://override.example']\n\
                [%s.network_proxy.credentials.shared]\nenv = \
                ['SHARED_TOKEN']\npatterns = ['shared_[a-z]+']\n\
                url_prefixes = ['https://shared.example']\n"
               path overlay_source path
         in
         merge_eq base overlay expected)
       [
         ("features", "VENDOR_TOKEN", "VENDOR_TOKEN", false);
         ("profiles.work.features", "VENDOR_TOKEN", "VENDOR_TOKEN", false);
         ("features", "vendor_token", "VENDOR_TOKEN", true);
       ]);
  check "credential_provider_remapping_preserves_inherited_settings"
    (let base =
       "[features.network_proxy.credentials.a]\nenv = [\"OLD_AUTH\"]\n\
        patterns = [\"acme_[a-z]{24}\"]\nurl_prefixes = \
        [\"https://a.example\"]\nauth = [\"token\"]\n\
        [features.network_proxy.credentials.b]\nenv = [\"OTHER_AUTH\"]\n\
        patterns = [\"other_[a-z]{24}\"]\nurl_prefixes = \
        [\"https://b.example\"]\nauth = [\"bearer\"]\n"
     in
     List.for_all
       (fun new_a ->
         merge_eq base
           (Printf.sprintf
              "[features.network_proxy.credentials.a]\nenv = ['%s']\n\
               [features.network_proxy.credentials.b]\nenv = ['OLD_AUTH']\n"
              new_a)
           (Printf.sprintf
              "[features.network_proxy.credentials.a]\nenv = [\"%s\"]\n\
               patterns = [\"acme_[a-z]{24}\"]\nurl_prefixes = \
               [\"https://a.example\"]\nauth = [\"token\"]\n\
               [features.network_proxy.credentials.b]\nenv = [\"OLD_AUTH\"]\n\
               patterns = [\"other_[a-z]{24}\"]\nurl_prefixes = \
               [\"https://b.example\"]\nauth = [\"bearer\"]\n"
              new_a))
       [ "NEW_AUTH"; "OTHER_AUTH" ]);
  check "multi_agent_v2_cli_compatibility_excludes_opaque_desktop_paths"
    (let path = "desktop.features.multi_agent_v2" in
     let enabled = (path, T.Boolean true) in
     let table = (path, parse "custom = true\n") in
     cli_eq [ enabled; table ] "[desktop.features.multi_agent_v2]\ncustom = true\n"
     && cli_eq [ table; enabled ] "[desktop.features]\nmulti_agent_v2 = true\n");
  check "merge_toml_values_normalizes_permission_network_domains_before_overlaying"
    (merge_eq
       "[permissions.dev.network.domains]\n\"example.com\" = \"deny\"\n"
       "[permissions.dev.network.domains]\n\"EXAMPLE.COM\" = \"allow\"\n"
       "[permissions.dev.network.domains]\n\"example.com\" = \"allow\"\n");
  check "shell_environment_policy_legacy_array_overlay_replaces_legacy_array"
    (merge_eq
       "[shell_environment_policy]\nexclude = [\"LOW_*\", \"SHARED_*\"]\n"
       "[shell_environment_policy]\nexclude = [\"HIGH_*\"]\n"
       "[shell_environment_policy]\nexclude = [\"HIGH_*\"]\n");
  check "shell_environment_policy_set_overlay_preserves_case_distinct_keys"
    (let merged =
       M.merge_toml_values
         (parse
            "[features.network_proxy.credentials.stripe]\n\
             env = [\"STRIPE_API_KEY\"]\n\
             patterns = [\"stripe_[a-z]+\"]\n\
             url_prefix_from_env = \"STRIPE_HOST\"\n\
             [shell_environment_policy.set]\n\
             stripe_api_key = \"stale\"\n\
             stripe_host = \"stale.example\"\nfoo = \"lowercase\"\n")
         (parse
"[shell_environment_policy.set]\nSTRIPE_API_KEY = \"trusted\"\n\
             STRIPE_HOST = \"trusted.example\"\nFOO = \"uppercase\"\n")
     in
     match T.get_path [ "shell_environment_policy"; "set" ] merged with
     | Some (T.Table entries) ->
         List.length entries = 6
         && List.assoc_opt "foo" entries = Some (T.String "lowercase")
         && List.assoc_opt "FOO" entries = Some (T.String "uppercase")
         && List.assoc_opt "stripe_api_key" entries = Some (T.String "stale")
         && List.assoc_opt "STRIPE_API_KEY" entries
            = Some (T.String "trusted")
         && List.assoc_opt "stripe_host" entries
            = Some (T.String "stale.example")
         && List.assoc_opt "STRIPE_HOST" entries
            = Some (T.String "trusted.example")
         && T.get_path
              [ "features"; "network_proxy"; "credentials"; "stripe"; "env" ]
              merged
            = Some (T.Array [ T.String "STRIPE_API_KEY" ])
     | _ -> false);
  check "later_credential_provider_preserves_case_distinct_environment_overrides"
    (let merged =
       List.fold_left M.merge_toml_values
         (parse
            "[shell_environment_policy.set]\nstripe_api_key = 'stale'\n\
             stripe_host = 'stale.example'\n")
         (List.map parse
            [
              "[shell_environment_policy.set]\nSTRIPE_API_KEY = 'previous'\n\
               STRIPE_HOST = 'previous.example'\n";
              "[shell_environment_policy.set]\nstripe_api_key = 'trusted'\n\
               stripe_host = 'current.example'\n";
              "[features.network_proxy.credentials.stripe]\n\
               env = ['STRIPE_API_KEY']\nurl_prefix_from_env = 'STRIPE_HOST'\n";
            ])
     in
     match T.get_path [ "shell_environment_policy"; "set" ] merged with
     | Some set ->
         toml_eq set
           (parse
              "stripe_api_key = 'trusted'\nstripe_host = 'current.example'\n\
               STRIPE_API_KEY = 'previous'\n\
               STRIPE_HOST = 'previous.example'\n")
     | None -> false);
  check "shell_environment_policy_filters_overlay_merges_by_key_case_insensitively"
    (merge_eq
       "[shell_environment_policy.filters]\n\"FLIP_*\" = \"exclude\"\n\
        \"KEEP_*\" = \"include\"\n"
       "[shell_environment_policy.filters]\n\"ADD_*\" = \"exclude\"\n\
        \"flip_*\" = \"include\"\n"
       "[shell_environment_policy.filters]\n\"add_*\" = \"exclude\"\n\
        \"flip_*\" = \"include\"\n\"keep_*\" = \"include\"\n");
  check "shell_environment_policy_filters_overlay_merges_unicode_keys_case_insensitively"
    (merge_eq
       "[shell_environment_policy.filters]\n\"СЕКРЕТ_*\" = \"exclude\"\n"
       "[shell_environment_policy.filters]\n\"секрет_*\" = \"include\"\n"
       "[shell_environment_policy.filters]\n\"секрет_*\" = \"include\"\n");
  check "shell_environment_policy_filters_replace_lower_legacy_filter_fields"
    (merge_eq
       "[shell_environment_policy]\ninherit = \"core\"\n\
        exclude = [\"FLIP_TO_INCLUDE\", \"KEEP_EXCLUDED\"]\n\
        include_only = [\"FLIP_TO_EXCLUDE\", \"KEEP_INCLUDED\"]\n"
       "[shell_environment_policy.filters]\n\"ADD_INCLUDED\" = \"include\"\n\
        \"FLIP_TO_EXCLUDE\" = \"exclude\"\n\"FLIP_TO_INCLUDE\" = \"include\"\n"
       "[shell_environment_policy]\ninherit = \"core\"\n\
        [shell_environment_policy.filters]\n\"ADD_INCLUDED\" = \"include\"\n\
        \"FLIP_TO_EXCLUDE\" = \"exclude\"\n\"FLIP_TO_INCLUDE\" = \"include\"\n");
  check "shell_environment_policy_legacy_arrays_replace_lower_filters"
    (merge_eq
       "[shell_environment_policy]\ninherit = \"core\"\n\
        [shell_environment_policy.filters]\n\"FLIP_TO_EXCLUDE\" = \"include\"\n\
        \"LOW_EXCLUDED\" = \"exclude\"\n\"KEEP_INCLUDED\" = \"include\"\n"
       "[shell_environment_policy]\nexclude = [\"FLIP_TO_EXCLUDE\", \
        \"HIGH_EXCLUDED\"]\n"
       "[shell_environment_policy]\ninherit = \"core\"\n\
        exclude = [\"FLIP_TO_EXCLUDE\", \"HIGH_EXCLUDED\"]\n");
  check "empty_shell_environment_filter_representations_replace_the_other_form"
    (merge_eq
       "[shell_environment_policy]\nexclude = [\"AWS_*\"]\n\
        include_only = [\"PATH\"]\n"
       "[shell_environment_policy.filters]\n"
       "[shell_environment_policy.filters]\n"
    && merge_eq
         "[shell_environment_policy.filters]\n\"AWS_*\" = \"include\"\n"
         "[shell_environment_policy]\nexclude = []\n"
         "[shell_environment_policy]\nexclude = []\n");
  check "sparse_overlay_preserves_unvisited_base_aliases"
    (merge_eq
       "[memories]\nno_memories_if_mcp_or_web_search = false\n\
        [agents]\nmax_threads = 2\n"
       "[agents]\nmax_depth = 3\n"
       "[memories]\nno_memories_if_mcp_or_web_search = false\n\
        [agents]\nmax_concurrent_threads_per_session = 2\nmax_depth = 3\n")

(* ---------- strict_config_tests ---------- *)

let strict_error contents =
  D.unknown_field_error ~path:"/tmp/config.toml" ~contents (parse contents)

let () =
  check "ignored_toml_field_errors_accept_non_file_source_names"
    (let contents = "\nmodel = \"gpt-5\"\nunknown_key = true" in
     match
       D.unknown_field_error
         ~path:"com.openai.codex:config_toml_base64" ~contents
         (parse contents)
     with
     | Some e ->
         e.D.path = "com.openai.codex:config_toml_base64"
         && e.D.message = "unknown configuration field `unknown_key`"
         && e.D.range.D.start = { D.line = 3; column = 1 }
         && e.D.range.D.end_ = { D.line = 3; column = 11 }
     | None -> false);

  check "type_errors_take_precedence_over_ignored_fields"
    (let contents = "\nmodel_context_window = \"wide\"\nunknown_key = true" in
     (* strict_config.rs: the typed decode error wins over the
        ignored unknown_key, located at the value token *)
     match Ty.decode (parse contents) with
     | Error e ->
         e.Ty.path = [ "model_context_window" ]
         && e.Ty.message = "invalid type: string \"wide\", expected i64"
         &&
         let range = D.value_range_for_key_path contents e.Ty.path in
         range.D.start = { D.line = 2; column = 24 }
         && range.D.end_ = { D.line = 2; column = 29 }
         (* the unknown field is still there to be reported once the
            type error is fixed *)
         && (match strict_error "\nmodel_context_window = 100\nunknown_key = true" with
            | Some e ->
                e.D.path = "/tmp/config.toml"
                && e.D.message = "unknown configuration field `unknown_key`"
            | None -> false)
     | Ok _ -> false);

  check "strict_config_rejects_unknown_feature_key"
    (match strict_error "\n[features]\nfoo = true" with
     | Some e ->
         e.D.message = "unknown configuration field `features.foo`"
         && e.D.range.D.start = { D.line = 3; column = 1 }
         && e.D.range.D.end_ = { D.line = 3; column = 3 }
     | None -> false);
  check "strict_config_rejects_unknown_tui_key"
    ((match strict_error "\n[tui]\nbogus_key_xyz = 1" with
      | Some e ->
          e.D.message = "unknown configuration field `tui.bogus_key_xyz`"
          && e.D.range.D.start = { D.line = 3; column = 1 }
          && e.D.range.D.end_ = { D.line = 3; column = 13 }
      | None -> false)
     (* round 25: serde field aliases are consumed, not
        unknown; tui.whimsy is only a merge key alias, so
        strict decode still reports it unknown *)
     && strict_error "[agents]\nmax_threads = 7\n" = None
     && strict_error "[memories]\nno_memories_if_mcp_or_web_search = true\n"
        = None
     && strict_error
          "[ghost_snapshot]\nignore_untracked_files_over_bytes = 10\n\
           large_untracked_dir_warning_threshold = 20\n"
        = None
     && strict_error
          "[agents]\nmax_concurrent_threads_per_session = 7\n\
           [memories]\ndisable_on_external_context = true\n\
           [ghost_snapshot]\nignore_large_untracked_files = 10\n\
           ignore_large_untracked_dirs = 20\n"
        = None
     && (match strict_error "[tui]\nwhimsy = false\n" with
         | Some e ->
             e.D.message = "unknown configuration field `tui.whimsy`"
         | None -> false)
     && D.unknown_field_paths
          (parse
             "[agents]\nmax_threads = 7\nbogus_agent_key = 1\n\
              [memories]\nno_memories_if_mcp_or_web_search = true\n")
        = [ [ "agents"; "bogus_agent_key" ] ]
     && D.unknown_field_paths
          (parse
             "[ghost_snapshot]\nignore_untracked_files_over_bytes = 10\n\
              bogus_ghost_key = 1\n")
        = [ [ "ghost_snapshot"; "bogus_ghost_key" ] ]);
  check "strict_config_accepts_tui_notification_settings"
    (List.for_all
       (fun contents -> strict_error contents = None)
       [
         "[tui]\nnotifications = false\n";
         "[tui]\nnotification_method = \"bel\"\n";
         "[tui]\nnotification_condition = \"always\"\n";
       ]);
  check "strict_config_accepts_tool_registry_config"
    (List.for_all
       (fun contents -> strict_error contents = None)
       [
         "[features.tool_registry]\nerror_on_tool_collisions = true\n";
         "[profiles.work.features.tool_registry]\n\
          error_on_tool_collisions = true\n";
         "[features.tool_registry]\nturn_metadata_includes_tool_info = true\n";
         "[profiles.work.features.tool_registry]\n\
          turn_metadata_includes_tool_info = true\n";
       ]
    && (match strict_error "[features.tool_registry]\nunknown = true\n" with
        | Some e ->
            e.D.message
            = "unknown configuration field \
               `features.tool_registry.unknown`"
            && e.D.path = "/tmp/config.toml"
            && e.D.range.D.start = { D.line = 2; column = 1 }
            && e.D.range.D.end_ = { D.line = 2; column = 7 }
        | None -> false));
  check "strict_config_rejects_unknown_profile_feature_key"
    (match strict_error "\n[profiles.work.features]\nfoo = true" with
     | Some e ->
         e.D.message
         = "unknown configuration field `profiles.work.features.foo`"
         && e.D.range.D.start = { D.line = 3; column = 1 }
         && e.D.range.D.end_ = { D.line = 3; column = 3 }
     | None -> false);
  check "strict_config_accepts_opaque_desktop_keys"
    (strict_error
       "\n[desktop]\nappearanceTheme = \"dark\"\n[desktop.workspace]\n\
        collapsed = true"
     = None);
  check "checks_merged_config_and_ignores_disabled_layers"
    (let layers =
       [
         LS.make_layer
           (LS.Enterprise_managed { id = "cfg"; name = "Defaults" })
           (parse
              "[model_providers.custom]\nname = \"Custom\"\n\
               wire_api = \"responses\"\nunknown_timeout = 1\n\
               [model_providers.custom.http_headers]\n\
               custom_header = \"accepted\"\n");
         LS.make_layer ~disabled_reason:"not trusted" LS.Session_flags
           (parse "disabled_unknown = true\n");
         LS.make_layer LS.Session_flags
           (parse
              "[model_providers.custom]\nunknown_timeout = 42\n\
               [profiles.work.features]\n\
               include_view_image_tool = false\n");
       ]
     in
     B.ignored_config_warning_with_requirements ~layers ~requirements:[]
     = Some
         "Codex is ignoring 3 unrecognized configuration settings. Check \
          for typos or deprecated settings.\n  enterprise-managed \
          (Defaults, cfg): `model_providers.custom.unknown_timeout` is \
          ignored.\n  session-flags: \
          `model_providers.custom.unknown_timeout` is ignored.\n  \
          session-flags: `profiles.work.features.include_view_image_tool` \
          is ignored. Use [features].view_image to configure the image \
          tool.");
  check "removed_settings_have_migration_hints"
    (D.ignored_config_warning
       [ ("session-flags", [ "windows"; "sandbox_private_desktop" ]) ]
     = Some
         "Codex is ignoring 1 unrecognized configuration setting. Check \
          for typos or deprecated settings.\n  session-flags: \
          `windows.sandbox_private_desktop` is ignored. Remove \
          windows.sandbox_private_desktop; legacy Windows sandboxes \
          always use a private desktop."
    && D.ignored_config_warning
         [
           ("session-flags", [ "auto_review"; "experimental_policy_template" ]);
           ("session-flags", [ "auto_review"; "extra_policy" ]);
         ]
       = Some
           "Codex is ignoring 2 unrecognized configuration settings. \
            Check for typos or deprecated settings.\n  session-flags: \
            `auto_review.experimental_policy_template` is ignored. Remove \
            auto_review.experimental_policy_template from config.toml.\n  \
            session-flags: `auto_review.extra_policy` is ignored. To \
            enforce additional Guardian rules, set guardian_extra_policy \
            in managed requirements.toml.")

(* ---------- types_tests ---------- *)

let () =
  check "plugin_activation_inherits_defaults_without_explicit_enablement"
    (List.for_all
       (fun default_enabled ->
         let default_config =
           match default_enabled with
           | None -> ""
           | Some b -> Printf.sprintf "[_default]\nenabled = %b\n" b
         in
         let src =
           default_config
           ^ "[\"empty@market\"]\n[\"mcp@market\".mcp_servers.example]\n\
              enabled = false\n[\"approval@market\".mcp_servers.example]\n\
              default_tools_approval_mode = \"approve\"\n\
              [\"enabled@market\"]\nenabled = true\n\
              [\"disabled@market\"]\nenabled = false\n\
              [\"remote@market\"]\nremote_plugin_id = \"remote-plugin-123\"\n\
              release_id = \"plugin-release-123\"\nauto_provision = true\n"
         in
         let plugins = parse src in
         List.map (Ext.plugins_explicit_enabled plugins)
           [
             "empty@market";
             "mcp@market";
             "approval@market";
             "enabled@market";
             "disabled@market";
             "remote@market";
           ]
         = [ None; None; None; Some true; Some false; None ]
         && List.map (Ext.plugins_allows_plugin plugins)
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
         && raw_get [ "plugins" ] "[plugins]\n" = Some (T.Table []))
       [ None; Some false; Some true ]);
  check "max_conversation_width_is_optional_and_accepts_columns"
    (let module Surface = Codex_config.Codex_config_loader_state_surface in
     (match Surface.decode_tui_config (parse "") with
     | Ok view -> view.Surface.max_conversation_width = None
     | Error _ -> false)
     && (match
           Surface.decode_tui_config
             (parse "[tui]\nmax_conversation_width = 80\n")
         with
        | Ok view -> view.Surface.max_conversation_width = Some 80L
        | Error _ -> false));
  check "max_conversation_width_rejects_values_below_minimum"
    (decode_result "[tui]\nmax_conversation_width = 19\n"
     = Error
         "tui.max_conversation_width: tui.max_conversation_width must be \
          at least 20 columns"
     &&
     let module Surface = Codex_config.Codex_config_loader_state_surface in
     List.for_all
       (fun (src, expected) ->
         Surface.decode_tui_config
           (parse ("[tui]\nmax_conversation_width = " ^ src ^ "\n"))
         = Error expected)
       [
         ("19", "tui.max_conversation_width must be at least 20 columns");
         ("0", "tui.max_conversation_width must be at least 20 columns");
         ( "-5",
           "invalid value: integer `-5`, expected an unsigned 16-bit integer for `max_conversation_width`" );
         ( "65536",
           "invalid value: integer `65536`, expected an unsigned 16-bit integer for `max_conversation_width`" );
         ( "80.5",
           "invalid type: floating point `80.5`, expected an unsigned 16-bit integer for `max_conversation_width`" );
         ( "'80'",
           "invalid type: string \"80\", expected an unsigned 16-bit integer for `max_conversation_width`" );
       ]
     && (match
           Surface.decode_tui_config
             (parse "[tui]\nmax_conversation_width = 65535\n")
         with
        | Ok view -> view.Surface.max_conversation_width = Some 65535L
        | Error _ -> false));
  check "mouse_scroll_speed_accepts_integer_and_fractional_multipliers"
    (let module Surface = Codex_config.Codex_config_loader_state_surface in
     List.for_all
       (fun (src, expected) ->
         decode_ok ("[tui]\nmouse_scroll_speed = " ^ src ^ "\n")
         && (match
               Surface.decode_tui_config
                 (parse ("[tui]\nmouse_scroll_speed = " ^ src ^ "\n"))
             with
            | Ok view -> view.Surface.mouse_scroll_speed = Some expected
            | Error _ -> false))
       [ ("1", 1.0); ("0.5", 0.5); ("3.0", 3.0) ]);
  check "mouse_scroll_speed_rejects_nonpositive_and_nonfinite_values"
    (List.for_all
       (fun src ->
         decode_err_exact
           ("[tui]\nmouse_scroll_speed = " ^ src ^ "\n")
           "tui.mouse_scroll_speed: tui.mouse_scroll_speed must be a finite \
           positive number")
       [ "0"; "-0.5"; "nan"; "inf"; "-inf" ]);
  check "deserialize_skill_config_with_name_selector"
    (let skills =
       Ext.decode_skills_config
         (parse "config = [{ name = \"github:yeet\", enabled = false }]\n")
     in
     match skills.Ext.config with
     | [ entry ] ->
         entry.Ext.name = Some "github:yeet" && entry.Ext.path = None
         && not entry.Ext.enabled
     | _ -> false);
  check "deserialize_skill_config_with_path_selector"
    (let path = "/tmp/skills/demo/SKILL.md" in
     let skills =
       Ext.decode_skills_config
         (parse
            (Printf.sprintf
               "config = [{ path = \"%s\", enabled = false }]\n" path))
     in
     match skills.Ext.config with
     | [ entry ] ->
         entry.Ext.path = Some path && entry.Ext.name = None
         && not entry.Ext.enabled
     | _ -> false);
  check "memories_config_clamps_count_limits_to_nonzero_values"
    (let cfg =
       Ext.memories_config_of_toml
         (parse
            "max_raw_memories_for_consolidation = 0\n\
             max_rollouts_per_startup = 0\n")
     in
     cfg.Ext.max_raw_memories_for_consolidation = 1
     && cfg.Ext.max_rollouts_per_startup = 1
     && cfg = { (Ext.memories_config_of_toml (parse "")) with
                Ext.max_raw_memories_for_consolidation = 1;
                max_rollouts_per_startup = 1 });

  check "memories_config_clamps_rate_limit_remaining_threshold"
    (let default = Ext.memories_config_of_toml (T.Table []) in
     Ext.memories_config_of_toml
       (parse "min_rate_limit_remaining_percent = 101\n")
     = { default with Ext.min_rate_limit_remaining_percent = 100L }
     && Ext.memories_config_of_toml
          (parse "min_rate_limit_remaining_percent = -1\n")
        = { default with Ext.min_rate_limit_remaining_percent = 0L });
  check "memories_version_selects_pipeline_without_changing_other_defaults"
    (let defaults = Ext.memories_config_of_toml (parse "") in
     defaults.Ext.version = "v1"
     && { (Ext.memories_config_of_toml (parse "version = \"v2\"\n")) with
          Ext.version = "v1" }
        = defaults
     && (Ext.memories_config_of_toml (parse "version = \"v2\"\n")).Ext.version
        = "v2"
     && decode_err_exact "[memories]\nversion = \"v3\"\n"
          "memories.version: unknown variant `v3`, expected `v1` or `v2`");
  check "rendering_preferences_default_individually_and_ignore_animation_switch"
    (List.for_all
       (fun key ->
         let src =
           Printf.sprintf "[tui]\nanimations = false\n[tui.rendering]\n%s = false\n"
             key
         in
         decode_ok src
         &&
         let rendering =
           Tui.decode_tui_rendering
             (Option.get (T.get_path [ "tui"; "rendering" ] (parse src)))
         in
         rendering
         = {
             Tui.mermaid = key <> "mermaid";
             math = key <> "math";
             tables = key <> "tables";
             lists = key <> "lists";
           })
       [ "mermaid"; "math"; "tables"; "lists" ])

(* ---------- shell_environment_policy_tests ---------- *)

let shell_policy src =
  match decode_result ("[shell_environment_policy]\n" ^ src) with
  | Ok cfg -> Some cfg.Ty.shell_environment_policy
  | Error _ -> None

let () =
  check "shell_environment_policy_accepts_legacy_lists_or_filters"
    (let legacy =
       shell_policy
         "exclude = [\"LEGACY_*\", \"SHARED_*\"]\n\
          include_only = [\"PATH\", \"HOME\"]\n"
     in
     let filtered =
       shell_policy
         "[shell_environment_policy.filters]\n\"FLIP_TO_EXCLUDE\" = \
          \"exclude\"\n\"FLIP_TO_INCLUDE\" = \"include\"\n"
     in
     (match legacy with
      | Some p ->
          p.Ty.exclude = Some [ "LEGACY_*"; "SHARED_*" ]
          && p.Ty.include_only = Some [ "PATH"; "HOME" ]
      | None -> false)
     &&
     match filtered with
     | Some p ->
         let converted =
           Shell.shell_environment_policy_of_toml
             {
               Shell.inherit_ = None;
               ignore_default_excludes = None;
               exclude = None;
               set = None;
               include_only = None;
               filters =
                 Option.map
                   (List.map (fun (k, v) ->
                        ( k,
                          if v = "include" then Shell.Filter_include
                          else Shell.Filter_exclude )))
                   p.Ty.filters;
               experimental_use_profile = None;
             }
         in
         converted.Shell.policy_exclude = [ "FLIP_TO_EXCLUDE" ]
         && converted.Shell.policy_include_only = [ "FLIP_TO_INCLUDE" ]
     | None -> false);

  check "shell_environment_policy_rejects_mixed_legacy_lists_and_filters"
    (decode_err_exact
       "[shell_environment_policy]\nexclude = [\"LEGACY_*\"]\n\
        [shell_environment_policy.filters]\n\"CANONICAL_*\" = \"include\"\n"
       "shell_environment_policy: cannot mix `filters` with legacy \
        `exclude` or `include_only`");
  check "shell_environment_policy_rejects_case_variant_filters_within_layer"
    (decode_err_exact
       "[shell_environment_policy.filters]\n\"AWS_*\" = \"exclude\"\n\
        \"aws_*\" = \"include\"\n"
       "shell_environment_policy.filters: duplicate shell environment \
        filter `aws_*` ignoring case");
  check "shell_environment_policy_rejects_unicode_case_variant_filters_within_layer"
    (decode_err_exact
       "[shell_environment_policy.filters]\n\"СЕКРЕТ_*\" = \"exclude\"\n\
        \"секрет_*\" = \"include\"\n"
       "shell_environment_policy.filters: duplicate shell environment \
        filter `секрет_*` ignoring case")

(* ---------- permissions_toml_tests ---------- *)

let signing =
  "version = 2\n[actions.aws.aws_sigv4]\n\
   placeholder_access_key_id = \"MASKEDACCESSKEY\"\nregion = \"us-east-1\"\n\
   service = \"s3\"\naccess_key_id = { env_var = \"PROXY_ACCESS_KEY\" }\n\
   secret_access_key = { file = \"/trusted/aws-secret\" }\n\
   session_token = { env_var = \"PROXY_SESSION_TOKEN\" }\n\
   [[actions.substitute.inject_request_headers]]\nname = \"x-api-key\"\n\
   secret_env_var = \"PROXY_API_KEY\"\nplaceholder = \"dummy-key\"\n\
   [actions.body.body_secret_substitution]\nport = 443\n\
   max_body_bytes = 1024\nreplacements = [{ placeholder = \
   \"codex-secret-0123456789abcdef\", secret = { env_var = \"BODY_SECRET\" } }]\n\
   [hooks.bucket]\nhost = \"bucket.s3.amazonaws.com\"\nschemes = [\"https\"]\n\
   ports = [443]\nmethods = [\"PUT\"]\npath_prefixes = [\"/workspace/\"]\n\
   action = [\"substitute\", \"body\", \"aws\"]\n"

let replace_all src needle replacement =
  let buf = Buffer.create (String.length src) in
  let n = String.length src and m = String.length needle in
  let rec go i =
    if i + m <= n && String.sub src i m = needle then begin
      Buffer.add_string buf replacement;
      go (i + m)
    end
    else if i < n then begin
      Buffer.add_char buf src.[i];
      go (i + 1)
    end
  in
  go 0;
  Buffer.contents buf

let mitm_config mitm =
  let nested =
    replace_all
      (replace_all mitm "[[actions."
         "[[permissions.test.network.mitm.actions.")
      "[actions." "[permissions.test.network.mitm.actions."
  in
  "[permissions.test.network.mitm]\n"
  ^ replace_all nested "[hooks." "[permissions.test.network.mitm.hooks."

let () =
  check "resolves_native_signing_and_substitution_actions_from_toml"
    (let raw =
       match decode_result (mitm_config signing) with
       | Ok cfg -> cfg.Ty.raw
       | Error _ -> T.Table []
     in
     let mitm =
       [ "permissions"; "test"; "network"; "mitm" ]
     in
     T.get_path (mitm @ [ "hooks"; "bucket"; "schemes" ]) raw
     = Some (T.Array [ T.String "https" ])
     && T.get_path (mitm @ [ "hooks"; "bucket"; "ports" ]) raw
        = Some (T.Array [ T.Integer 443L ])
     && T.get_path
          (mitm
          @ [ "actions"; "aws"; "aws_sigv4"; "access_key_id"; "env_var" ])
          raw
        = Some (T.String "PROXY_ACCESS_KEY")
     && T.get_path
          (mitm
          @ [ "actions"; "body"; "body_secret_substitution"; "port" ])
          raw
        = Some (T.Integer 443L)
     && (match
           T.get_path
             (mitm
             @ [
                 "actions";
                 "substitute";
                 "inject_request_headers";
               ])
             raw
         with
         | Some (T.Array (first :: _)) ->
             T.get "placeholder" first = Some (T.String "dummy-key")
         | _ -> false));
  check "scoped_rules_reject_rollback_to_the_legacy_format"
    (let unversioned =
       let prefix = "version = 2\n" in
       String.sub signing (String.length prefix)
         (String.length signing - String.length prefix)
     in
     (match decode_result (mitm_config unversioned) with
      | Error e ->
          e
          = "permissions: scoped MITM actions require \
             network.mitm.version = 2"
      | Ok _ -> false)
     && raw_get
          [ "permissions"; "test"; "network"; "mitm"; "version" ]
          (mitm_config signing)
        = Some (T.Integer 2L)
     && unversioned
        = String.sub signing (String.length "version = 2\n")
            (String.length signing - String.length "version = 2\n"));
  check "profile_and_managed_requirements_reject_misspelled_mitm_matchers"
    (raw_get
       [ "permissions"; "test"; "network"; "mitm"; "hooks"; "bucket";
         "host" ]
       (mitm_config signing)
     = Some (T.String "bucket.s3.amazonaws.com")
     && (match
           Req.compose_requirements ~hostname:None
             [
               {
                 Req.source = Req.Unknown;
                 contents = mitm_config signing;
                 base_dir = None;
               };
             ]
         with
        | Ok (Some req) -> req.Req.source = Req.Unknown
        | _ -> false)
     && List.for_all
          (fun (key, value) ->
            let input = mitm_config signing ^ key ^ " = " ^ value ^ "\n" in
            (match decode_result input with
             | Error e ->
                 e
                 = Printf.sprintf
                     "permissions: unknown field `%s`, expected one of \
                      `schemes`, `ports`, `host`, `methods`, \
                      `path_prefixes`, `query`, `headers`, `body`, \
                      `action`"
                     key
             | Ok _ -> false)
            &&
            match
              Req.compose_requirements ~hostname:None
                [
                  {
                    Req.source = Req.Unknown;
                    contents = input;
                    base_dir = None;
                  };
                ]
            with
            | Error e ->
                Req.composition_error_to_string e
                = Printf.sprintf
                    "failed to parse requirements layer <unspecified>: \
                     unknown field `%s`"
                    key
            | Ok _ -> false)
          [
            ("header", "{ x-tenant = [\"allowed\"] }");
            ("port", "[443]");
            ("scheme", "[\"https\"]");
          ]);
  check "rejects_misspelled_header_placeholder"
    (let src =
       mitm_config
         (let needle = "placeholder = \"dummy-key\"" in
          let i = ref 0 in
          while
            !i + String.length needle <= String.length signing
            && String.sub signing !i (String.length needle) <> needle
          do
            incr i
          done;
          String.sub signing 0 !i
          ^ "unknown_placeholder = \"dummy-key\""
          ^ String.sub signing
              (!i + String.length needle)
              (String.length signing - !i - String.length needle))
     in
     (match decode_result src with
      | Error e ->
          e
          = "permissions: unknown field `unknown_placeholder`, \
             expected one of `placeholder`, `name`, `secret_env_var`, \
             `secret_file`, `prefix`"
      | Ok _ -> false));
  check "rejects_multiple_signing_actions_and_unknown_signing_parameters"
    (decode_err_exact
       (mitm_config
          (replace_all signing
             "action = [\"substitute\", \"body\", \"aws\"]"
             "action = [\"aws\", \"aws\"]"))
       "permissions: network.mitm.hooks.bucket must select at most \
        one AWS signing action"
     && decode_err_exact
          (mitm_config
             (replace_all signing "region = \"us-east-1\""
                "region = \"us-east-1\"\nallow_unsigned_payload = true"))
          "permissions: unknown field `allow_unsigned_payload`, \
           expected one of `placeholder_access_key_id`, `region`, \
           `service`, `access_key_id`, `secret_access_key`, \
           `session_token`, `port`, `max_body_bytes`");

  check "config_toml_deserializes_permission_profiles"
    (let src =
       "default_permissions = \"dev\"\n[permissions.dev]\n\
        description = \"Day-to-day workspace access.\"\n\
        [permissions.dev.workspace_roots]\n\"~/code/openai\" = true\n\
        \"~/code/ignored\" = false\n[permissions.dev.filesystem]\n\
        \":minimal\" = \"read\"\n\"/tmp/secret.env\" = \"deny\"\n\
        [permissions.dev.filesystem.\":workspace_roots\"]\n\".\" = \"write\"\n\
        \"docs\" = \"read\"\n[permissions.dev.network]\nenabled = true\n\
        proxy_url = \"http://127.0.0.1:43128\"\nenable_socks5 = false\n\
        transparent_tcp = false\nallow_upstream_proxy = false\nmode = \"full\"\n\
        [permissions.dev.network.domains]\n\"openai.com\" = \"allow\"\n\
        [permissions.dev.network.mitm.hooks.github_write]\n\
        host = \"api.github.com\"\nmethods = [\"POST\", \"PUT\"]\n\
        path_prefixes = [\"/repos/openai/\"]\naction = [\"strip_auth\"]\n\
        [permissions.dev.network.mitm.actions.strip_auth]\n\
        strip_request_headers = [\"authorization\"]\n"
     in
     decode_ok src
     && raw_get [ "default_permissions" ] src = Some (T.String "dev")
     &&
     match raw_get [ "permissions"; "dev" ] src with
     | Some profile_raw -> (
         match Perm.decode_profile profile_raw with
         | Ok profile ->
             profile.Perm.description
             = Some "Day-to-day workspace access."
             && profile.Perm.extends = None
             && (match profile.Perm.workspace_roots with
                | Some roots ->
                    List.sort compare roots
                    = [ ("~/code/ignored", false); ("~/code/openai", true) ]
                | None -> false)
             && profile.Perm.credentials = None
             &&
             let get path = T.get_path path profile_raw in
             get [ "filesystem"; ":minimal" ] = Some (T.String "read")
             && get [ "filesystem"; "/tmp/secret.env" ]
                = Some (T.String "deny")
             && get [ "filesystem"; ":workspace_roots"; "." ]
                = Some (T.String "write")
             && get [ "filesystem"; ":workspace_roots"; "docs" ]
                = Some (T.String "read")
             && get [ "network"; "enabled" ] = Some (T.Boolean true)
             && get [ "network"; "proxy_url" ]
                = Some (T.String "http://127.0.0.1:43128")
             && get [ "network"; "enable_socks5" ] = Some (T.Boolean false)
             && get [ "network"; "transparent_tcp" ] = Some (T.Boolean false)
             && get [ "network"; "allow_upstream_proxy" ]
                = Some (T.Boolean false)
             && get [ "network"; "mode" ] = Some (T.String "full")
             && get [ "network"; "domains"; "openai.com" ]
                = Some (T.String "allow")
             && get [ "network"; "mitm"; "hooks"; "github_write"; "host" ]
                = Some (T.String "api.github.com")
             && get [ "network"; "mitm"; "hooks"; "github_write"; "methods" ]
                = Some (T.Array [ T.String "POST"; T.String "PUT" ])
             && get
                  [ "network"; "mitm"; "hooks"; "github_write";
                    "path_prefixes" ]
                = Some (T.Array [ T.String "/repos/openai/" ])
             && get [ "network"; "mitm"; "hooks"; "github_write"; "action" ]
                = Some (T.Array [ T.String "strip_auth" ])
             && get
                  [ "network"; "mitm"; "actions"; "strip_auth";
                    "strip_request_headers" ]
                = Some (T.Array [ T.String "authorization" ])
         | Error _ -> false)
     | None -> false);

  check "config_toml_rejects_empty_mitm_action_reference_list"
    (decode_err_exact
       "default_permissions = \"workspace\"\n\
        [permissions.workspace.network.mitm.hooks.github_write]\n\
        host = \"api.github.com\"\nmethods = [\"POST\"]\n\
        path_prefixes = [\"/repos/openai/\"]\naction = []\n\
        [permissions.workspace.network.mitm.actions.strip_auth]\n\
        strip_request_headers = [\"authorization\"]\n"
       "permissions: network.mitm.hooks.github_write.action must not be \
        empty");
  check "config_toml_rejects_empty_mitm_action_definition"
    (decode_err_exact
       "default_permissions = \"workspace\"\n\
        [permissions.workspace.network.mitm.hooks.github_write]\n\
        host = \"api.github.com\"\nmethods = [\"POST\"]\n\
        path_prefixes = [\"/repos/openai/\"]\naction = [\"strip_auth\"]\n\
        [permissions.workspace.network.mitm.actions.strip_auth]\n"
       "permissions: network.mitm.actions.strip_auth must define at \
        least one operation")

(* ---------- fingerprint_tests ---------- *)

let () =
  check "fingerprint_preserves_nested_key_order_independence_and_existing_hash"
    (List.for_all
       (fun src ->
         State.version_for_toml (parse src)
         = "sha256:a5e4c8fbdbc75d185b0f2b5291bfb2de10e8c523d6c89248876fd78a97c83176")
       [
         "rows = [{ z = 2, a = 1 }, { z = 4, a = 3 }]\n[nested]\n\
          z = \"text\"\na = true\n";
         "rows = [{ a = 1, z = 2 }, { a = 3, z = 4 }]\n[nested]\n\
          a = true\nz = \"text\"\n";
       ])

(* ---------- mcp_types_tests ---------- *)

let stdio_of cfg =
  match cfg.Mcp.transport with
  | Mcp.Stdio { command; args; env; env_vars; cwd } ->
      Some (command, args, env, env_vars, cwd)
  | Mcp.Streamable_http _ -> None

let http_of cfg =
  match cfg.Mcp.transport with
  | Mcp.Streamable_http
      { url; bearer_token_env_var; http_headers; env_http_headers;
        http_headers_helper; http_headers_helper_env_vars } ->
      Some
        ( url,
          bearer_token_env_var,
          http_headers,
          env_http_headers,
          http_headers_helper,
          http_headers_helper_env_vars )
  | Mcp.Stdio _ -> None

let () =
  check "app_tool_approval_restrictions_never_weaken_either_policy"
    (let modes =
       [ Ty.Approval_approve; Ty.Approval_auto; Ty.Approval_writes;
         Ty.Approval_prompt ]
     in
     let expected =
       [
         [ Ty.Approval_approve; Ty.Approval_auto; Ty.Approval_writes;
           Ty.Approval_prompt ];
         [ Ty.Approval_auto; Ty.Approval_auto; Ty.Approval_prompt;
           Ty.Approval_prompt ];
         [ Ty.Approval_writes; Ty.Approval_prompt; Ty.Approval_writes;
           Ty.Approval_prompt ];
         [ Ty.Approval_prompt; Ty.Approval_prompt; Ty.Approval_prompt;
           Ty.Approval_prompt ];
       ]
     in
     List.map
       (fun parent -> List.map (Ty.app_tool_approval_restrict_to parent) modes)
       modes
     = expected);
  check "deserialize_stdio_command_server_config"
    (match mcp_result "command = \"echo\"\n" with
     | Ok cfg ->
         stdio_of cfg = Some ("echo", [], None, [], None)
         && cfg.Mcp.enabled && not cfg.Mcp.required
         && cfg.Mcp.omit_tools_from = None
         && cfg.Mcp.enabled_tools = None && cfg.Mcp.disabled_tools = None
         && cfg.Mcp.default_tools_approval_mode = None
         && cfg.Mcp.tools = []
         && cfg.Mcp.startup_timeout_sec = None
         && cfg.Mcp.tool_timeout_sec = None
         && cfg.Mcp.scopes = None && cfg.Mcp.oauth = None
         && not cfg.Mcp.supports_parallel_tool_calls
     | Error _ -> false);
  check "deserialize_stdio_command_server_config_with_args"
    (match mcp_result "command = \"echo\"\nargs = [\"hello\", \"world\"]\n" with
     | Ok cfg ->
         stdio_of cfg = Some ("echo", [ "hello"; "world" ], None, [], None)
         && cfg.Mcp.enabled && not cfg.Mcp.required
         && cfg.Mcp.enabled_tools = None && cfg.Mcp.disabled_tools = None
     | Error _ -> false);
  check "deserialize_remote_stdio_server_accepts_foreign_absolute_cwd"
    (match
       mcp_result
         "command = \"echo\"\nenvironment_id = \"remote\"\n\
          cwd = 'C:\\Users\\openai\\share'\n"
     with
     | Ok cfg ->
         stdio_of cfg
         = Some ("echo", [], None, [], Some "C:\\Users\\openai\\share")
         && cfg.Mcp.environment_id = "remote"
     | Error _ -> false);
  check "deserialize_stdio_command_server_config_with_arg_with_args_and_env"
    (match
       mcp_result
         "command = \"echo\"\nargs = [\"hello\", \"world\"]\n\
          env = { \"FOO\" = \"BAR\" }\n"
     with
     | Ok cfg ->
         stdio_of cfg
         = Some
             ("echo", [ "hello"; "world" ], Some [ ("FOO", "BAR") ], [], None)
     | Error _ -> false);
  check "deserialize_stdio_command_server_config_with_env_vars"
    (match mcp_result "command = \"echo\"\nenv_vars = [\"FOO\", \"BAR\"]\n" with
     | Ok cfg ->
         stdio_of cfg
         = Some
             ( "echo",
               [],
               None,
               [ Mcp.Env_name "FOO"; Mcp.Env_name "BAR" ],
               None )
     | Error _ -> false);
  check "deserialize_stdio_command_server_config_with_env_var_sources"
    (match
       mcp_result
         "command = \"echo\"\nenv_vars = [\"LEGACY_TOKEN\", \
          { name = \"LOCAL_TOKEN\", source = \"local\" }, \
          { name = \"REMOTE_TOKEN\", source = \"remote\" }]\n"
     with
     | Ok cfg -> (
         match stdio_of cfg with
         | Some (_, _, _, env_vars, _) ->
             env_vars
             = [
                 Mcp.Env_name "LEGACY_TOKEN";
                 Mcp.Env_config { name = "LOCAL_TOKEN"; source = Some "local" };
                 Mcp.Env_config
                   { name = "REMOTE_TOKEN"; source = Some "remote" };
               ]
         | None -> false)
     | Error _ -> false);
  check "deserialize_stdio_command_server_config_rejects_unknown_env_var_source"
    (mcp_err_exact
       "command = \"echo\"\nenv_vars = [{ name = \"TOKEN\", source = \
        \"elsewhere\" }]\n"
       "unsupported env_vars source `elsewhere`; expected `local` or \
        `remote`");
  check "deserialize_stdio_command_server_config_with_cwd"
    (match mcp_result "command = \"echo\"\ncwd = \"/tmp\"\n" with
     | Ok cfg ->
         stdio_of cfg = Some ("echo", [], None, [], Some "/tmp")
         && cfg.Mcp.enabled
         && cfg.Mcp.omit_tools_from = None
         && cfg.Mcp.environment_id = "local"
     | Error _ -> false);
  check "deserialize_disabled_server_config"
    (match mcp_result "command = \"echo\"\nenabled = false\n" with
     | Ok cfg ->
         not cfg.Mcp.enabled && not cfg.Mcp.required
         && stdio_of cfg = Some ("echo", [], None, [], None)
         && T.get "enabled" (Mcp.mcp_server_to_toml_value cfg)
            = Some (T.Boolean false)
     | Error _ -> false);
  check "deserialize_required_server_config"
    (match mcp_result "command = \"echo\"\nrequired = true\n" with
     | Ok cfg ->
         cfg.Mcp.required && cfg.Mcp.enabled
         && stdio_of cfg = Some ("echo", [], None, [], None)
     | Error _ -> false);
  check "deserialize_streamable_http_server_config"
    (match mcp_result "url = \"https://example.com/mcp\"\n" with
     | Ok cfg ->
         http_of cfg
         = Some ("https://example.com/mcp", None, None, None, None, None)
         && cfg.Mcp.enabled && not cfg.Mcp.required
         && cfg.Mcp.enabled_tools = None && cfg.Mcp.disabled_tools = None
         && cfg.Mcp.tools = []
     | Error _ -> false);
  check "deserialize_streamable_http_server_config_with_env_var"
    (match
       mcp_result
         "url = \"https://example.com/mcp\"\n\
          bearer_token_env_var = \"GITHUB_TOKEN\"\n"
     with
     | Ok cfg ->
         http_of cfg
         = Some
             ( "https://example.com/mcp",
               Some "GITHUB_TOKEN",
               None,
               None,
               None,
               None )
     | Error _ -> false);
  check "deserialize_streamable_http_server_config_with_headers"
    (match
       mcp_result
         "url = \"https://example.com/mcp\"\n\
          http_headers = { \"X-Foo\" = \"bar\" }\n\
          env_http_headers = { \"X-Token\" = \"TOKEN_ENV\" }\n\
          http_headers_helper = \"auth-cli headers\"\n\
          http_headers_helper_env_vars = [\"HTTPS_PROXY\"]\n"
     with
     | Ok cfg -> (
         match http_of cfg with
         | Some
             ( "https://example.com/mcp",
               None,
               Some [ ("X-Foo", "bar") ],
               Some [ ("X-Token", "TOKEN_ENV") ],
               Some helper,
               Some [ "HTTPS_PROXY" ] ) ->
             helper.Mcp.command = "auth-cli headers"
             (* upstream also round-trips transport through JSON and the
                whole config through TOML serialization *)
             && (match
                   Mcp.decode_mcp_server "s"
                     (Mcp.mcp_server_to_toml_value cfg)
                 with
                | Ok again -> http_of again = http_of cfg
                | Error _ -> false)
         | _ -> false)
     | Error _ -> false);
  check "rejects_http_headers_helper_outside_local_http_servers"
    (List.for_all
       (fun (src, expected) -> mcp_err_exact src expected)
       [
         ( "command = \"server\"\nhttp_headers_helper = \"auth-cli \
            headers\"\n",
           "http_headers_helper is not supported for stdio" );
         ( "url = \"https://example.com/mcp\"\nhttp_headers_helper = \
            \"  \"\n",
           "http_headers_helper must not be empty" );
         ( "url = \"https://example.com/mcp\"\nenvironment_id = \
            \"remote\"\nhttp_headers_helper = \"auth-cli headers\"\n",
           "http_headers_helper is only supported for local MCP servers" );
       ]);
  check "deserialize_streamable_http_server_config_with_oauth_resource"
    (match
       mcp_result
         "url = \"https://example.com/mcp\"\n\
          oauth_resource = \"https://api.example.com\"\n"
     with
     | Ok cfg -> cfg.Mcp.oauth_resource = Some "https://api.example.com"
     | Error _ -> false);
  check "deserialize_streamable_http_server_config_with_oauth_client_id"
    (match
       mcp_result
         "url = \"https://example.com/mcp\"\n[oauth]\n\
          client_id = \"eci-prd-pub-codex-123\"\n\
          callback_url = \"http://127.0.0.1/callback/registered\"\n\
          callback_port = 9876\n"
     with
     | Ok cfg -> (
         match cfg.Mcp.oauth with
         | Some oauth ->
             oauth.Mcp.client_id = Some "eci-prd-pub-codex-123"
             && oauth.Mcp.callback_url
                = Some "http://127.0.0.1/callback/registered"
             && oauth.Mcp.callback_port = Some 9876
         | None -> false)
     | Error _ -> false);
  
  check "oauth_client_secret_round_trips_without_debug_disclosure"
    (match
       mcp_result
         "url = \"https://example.com/mcp\"\n[oauth]\n\
          client_id = \"confidential-client\"\n\
          client_secret = \"test-client-secret\"\n"
     with
     | Ok cfg ->
         (match cfg.Mcp.oauth with
         | Some oauth ->
             oauth.Mcp.client_id = Some "confidential-client"
             && oauth.Mcp.client_secret = Some "test-client-secret"
         | None -> false)
         && Mcp.oauth_client_secret cfg = Some "test-client-secret"
         &&
         let serialized = Mcp.mcp_server_to_toml_value cfg in
         T.get_path [ "oauth"; "client_id" ] serialized
         = Some (T.String "confidential-client")
         && T.get_path [ "oauth"; "client_secret" ] serialized
            = Some (T.String "test-client-secret")
         &&
         (match Mcp.decode_mcp_server "s" serialized with
         | Ok round_tripped ->
             Mcp.oauth_client_secret round_tripped
             = Some "test-client-secret"
             && round_tripped.Mcp.transport = cfg.Mcp.transport
         | Error _ -> false)
         && (match Mcp.decode_mcp_server "s" (parse (T.to_string serialized)) with
            | Ok round_tripped ->
                Mcp.oauth_client_secret round_tripped
                = Some "test-client-secret"
            | Error _ -> false)
         && Mcp.mcp_server_debug cfg
            = "McpServerConfig { transport: StreamableHttp { url: \
               \"https://example.com/mcp\" }, enabled: true, required: \
               false, supports_parallel_tool_calls: false, oauth: \
               Some(McpServerOAuthConfig { client_id: \
               Some(\"confidential-client\"), client_secret: \
               Some(<redacted>) }), upstream_url: None }"
     | Error _ -> false);
  check "oauth_client_secret_requires_nonempty_secret_and_client_id"
    (List.for_all
       (fun (oauth, expected) ->
         mcp_err_exact
           ("url = \"https://example.com/mcp\"\n[oauth]\n" ^ oauth)
           expected)
       [
         ( "client_id = \"client\"\nclient_secret = \"\"\n",
           "oauth.client_secret must not be empty" );
         ( "client_id = \"client\"\nclient_secret = \" \\t\"\n",
           "oauth.client_secret must not be empty" );
         ( "client_secret = \"x\"\n",
           "oauth.client_secret requires oauth.client_id" );
         ( "client_id = \"\"\nclient_secret = \"x\"\n",
           "oauth.client_secret requires oauth.client_id" );
         ( "client_id = \" \\t\"\nclient_secret = \"x\"\n",
           "oauth.client_secret requires oauth.client_id" );
       ]);
  check "oauth_callback_port_prefers_server_port_over_global_port"
    (match
       mcp_result
         "url = \"https://example.com/mcp\"\n[oauth]\ncallback_port = 9876\n"
     with
     | Ok cfg -> (
         match cfg.Mcp.oauth with
         | Some oauth -> oauth.Mcp.callback_port = Some 9876
         | None -> false)
     | Error _ -> false);
  
  check "oauth_callback_port_falls_back_to_global_port"
    (match mcp_result "url = \"https://example.com/mcp\"\n" with
     | Ok cfg ->
         cfg.Mcp.oauth = None
         && Mcp.oauth_callback_port cfg (Some 4321) = Some 4321
         && Mcp.oauth_callback_port cfg None = None
         &&
         (match
            mcp_result
              "url = \"https://example.com/mcp\"\n[oauth]\n\
               callback_port = 9999\n"
          with
         | Ok configured ->
             Mcp.oauth_callback_port configured (Some 4321) = Some 9999
         | Error _ -> false)
     | Error _ -> false);
  check "deserialize_server_config_with_tool_filters"
    (match
       mcp_result
         "command = \"echo\"\nenabled_tools = [\"allowed\"]\n\
          disabled_tools = [\"blocked\"]\n"
     with
     | Ok cfg ->
         cfg.Mcp.enabled_tools = Some [ "allowed" ]
         && cfg.Mcp.disabled_tools = Some [ "blocked" ]
     | Error _ -> false);
  check "deserialize_server_config_with_parallel_tool_calls"
    (match
       mcp_result "command = \"echo\"\nsupports_parallel_tool_calls = true\n"
     with
     | Ok cfg ->
         cfg.Mcp.supports_parallel_tool_calls && cfg.Mcp.enabled
         && not cfg.Mcp.required
         && stdio_of cfg = Some ("echo", [], None, [], None)
     | Error _ -> false);
  check "serialize_round_trips_server_config_with_omitted_tool_exposure_surfaces"
    (List.for_all
       (fun surfaces ->
         let rendered =
           String.concat ", " (List.map (Printf.sprintf "\"%s\"") surfaces)
         in
         match
           mcp_result
             (Printf.sprintf "command = \"echo\"\nomit_tools_from = [%s]\n"
                rendered)
         with
         | Ok cfg ->
             cfg.Mcp.omit_tools_from = Some surfaces
             &&
             let serialized =
               T.to_string (Mcp.mcp_server_to_toml_value cfg)
             in
             serialized
             = Printf.sprintf
                 "command = \"echo\"\nenvironment_id = \
                  \"local\"\nomit_tools_from = [%s]\n"
                 rendered
             &&
             (match mcp_result serialized with
              | Ok round_tripped ->
                  round_tripped.Mcp.omit_tools_from = Some surfaces
                  && stdio_of round_tripped = stdio_of cfg
              | Error _ -> false)
         | Error _ -> false)
       [
         [];
         [ "code_mode" ];
         [ "deferred" ];
         [ "direct" ];
         [ "code_mode"; "deferred" ];
         [ "code_mode"; "direct" ];
         [ "deferred"; "direct" ];
         [ "code_mode"; "deferred"; "direct" ];
       ]);
  check "deserialize_server_config_with_default_tool_approval_mode"
    (match
       mcp_result
         "command = \"echo\"\ndefault_tools_approval_mode = \"approve\"\n\
          [tools.search]\napproval_mode = \"prompt\"\n\
          output_token_limit = 30000\n"
     with
     | Ok cfg ->
         cfg.Mcp.default_tools_approval_mode = Some Ty.Approval_approve
         && List.assoc_opt "search" cfg.Mcp.tools
            = Some
                {
                  Mcp.approval_mode = Some Ty.Approval_prompt;
                  output_token_limit = Some 30000;
                }
         &&
         let serialized = T.to_string (Mcp.mcp_server_to_toml_value cfg) in
         serialized
         = "command = \"echo\"\nenvironment_id = \"local\"\n\
            default_tools_approval_mode = \"approve\"\n\n[tools]\n\n\
            [tools.search]\napproval_mode = \"prompt\"\n\
            output_token_limit = 30000\n"
         &&
         (match Mcp.decode_mcp_server "s" (Mcp.mcp_server_to_toml_value cfg) with
          | Ok round_tripped ->
              round_tripped.Mcp.default_tools_approval_mode
              = cfg.Mcp.default_tools_approval_mode
              && round_tripped.Mcp.tools = cfg.Mcp.tools
              && stdio_of round_tripped = stdio_of cfg
          | Error _ -> false)
     | Error _ -> false);
  check "deserialize_rejects_nonpositive_mcp_tool_output_limits"
    (List.for_all
       (fun limit ->
         match
           mcp_result
             (Printf.sprintf
                "command = \"echo\"\n[tools.search]\noutput_token_limit \
                 = %d\n"
                limit)
         with
         | Error e ->
             e
             = Printf.sprintf
                 "invalid value: integer `%d`, expected \
                  output_token_limit to be a positive integer"
                 limit
         | Ok _ -> false)
       [ 0; -1 ]);
  
  check "serialize_round_trips_server_config_with_parallel_tool_calls"
    (match
       mcp_result
         "command = \"echo\"\nsupports_parallel_tool_calls = true\n\
          tool_timeout_sec = 2.0\n"
     with
     | Ok cfg ->
         cfg.Mcp.supports_parallel_tool_calls
         && cfg.Mcp.tool_timeout_sec = Some 2.0
         &&
         let serialized = T.to_string (Mcp.mcp_server_to_toml_value cfg) in
         serialized
         = "command = \"echo\"\nsupports_parallel_tool_calls = \
            true\ntool_timeout_sec = 2.0\nenvironment_id = \
            \"local\"\n"
         &&
         (match Mcp.decode_mcp_server "s" (parse serialized) with
         | Ok round_tripped ->
             round_tripped.Mcp.transport = cfg.Mcp.transport
             && round_tripped.Mcp.supports_parallel_tool_calls
             && round_tripped.Mcp.tool_timeout_sec = Some 2.0
             && round_tripped.Mcp.enabled = cfg.Mcp.enabled
         | Error _ -> false)
     | Error _ -> false);
  check "deserialize_rejects_command_and_url"
    (mcp_result "command = \"echo\"\nurl = \"https://example.com\"\n"
     = Error "url is not supported for stdio");
  check "deserialize_rejects_env_for_http_transport"
    (mcp_result "url = \"https://example.com\"\nenv = { \"FOO\" = \"BAR\" }\n"
     = Error "env is not supported for streamable_http");
  check "deserialize_rejects_headers_for_stdio"
    (mcp_result
       "command = \"echo\"\nhttp_headers = { \"X-Foo\" = \"bar\" }\n"
     = Error "http_headers is not supported for stdio"
    && mcp_result
         "command = \"echo\"\nenv_http_headers = { \"X-Foo\" = \"BAR_ENV\" }\n"
       = Error "env_http_headers is not supported for stdio"
    && mcp_err_exact
         "command = \"echo\"\noauth = { client_id = \"eci-prd-pub-codex-123\" }\n"
         "oauth is not supported for stdio"
    && mcp_err_exact
         "command = \"echo\"\noauth_resource = \"https://api.example.com\"\n"
         "oauth_resource is not supported for stdio");
  check "deserialize_rejects_inline_bearer_token_field"
    (mcp_err_exact
       "url = \"https://example.com\"\nbearer_token = \"x\"\n"
       "bearer_token is not supported for streamable_http");
  check "mcp_servers_toml_parses_per_tool_approval_overrides"
    (match
       decode_result
         "[mcp_servers.docs]\ncommand = \"docs-server\"\nname = \"Docs\"\n\
          default_tools_approval_mode = \"prompt\"\n\
          [mcp_servers.docs.tools.search]\napproval_mode = \"approve\"\n"
     with
     | Ok cfg -> (
         match
           List.find_opt (fun (s : Ty.mcp_server_config) -> s.Ty.name = "docs") cfg.Ty.mcp_servers
         with
         | Some server ->
             server.Ty.default_tools_approval_mode = Some Ty.Approval_prompt
             && T.get_path [ "tools"; "search"; "approval_mode" ]
                  server.Ty.raw
                = Some (T.String "approve")
             && T.get_path [ "tools"; "search"; "output_token_limit" ]
                  server.Ty.raw
                = None
             && server.Ty.command = Some "docs-server"
         | None -> false)
     | Error _ -> false);

  check "mcp_servers_toml_ignores_unknown_server_fields"
    (match
       mcp_result "command = \"docs-server\"\ntrust_level = \"trusted\"\n"
     with
     | Ok cfg ->
         stdio_of cfg = Some ("docs-server", [], None, [], None)
         && cfg.Mcp.environment_id = "local" && cfg.Mcp.enabled
         && not cfg.Mcp.required && cfg.Mcp.tools = []
         (* full default server: the unknown trust_level is dropped
            and every other field takes its serde default *)
         && cfg.Mcp.auth = Mcp.Auth_oauth
         && cfg.Mcp.startup_readiness = Mcp.Connection
         && not cfg.Mcp.supports_parallel_tool_calls
         && cfg.Mcp.tool_input_schema_max_bytes = None
         && cfg.Mcp.omit_tools_from = None
         && cfg.Mcp.disabled_reason = None
         && cfg.Mcp.upstream_url = None
         && cfg.Mcp.startup_timeout_sec = None
         && cfg.Mcp.tool_timeout_sec = None
         && cfg.Mcp.default_tools_approval_mode = None
         && cfg.Mcp.enabled_tools = None && cfg.Mcp.disabled_tools = None
         && cfg.Mcp.scopes = None && cfg.Mcp.oauth = None
         && cfg.Mcp.oauth_resource = None
     | Error _ -> false);

  check "mcp_servers_toml_parses_tool_approval_override_for_reserved_name"
    (match
       mcp_result
         "command = \"docs-server\"\n[tools.command]\n\
          approval_mode = \"approve\"\n"
     with
     | Ok cfg ->
         List.assoc_opt "command" cfg.Mcp.tools
         = Some
             { Mcp.approval_mode = Some Ty.Approval_approve;
               output_token_limit = None }
     | Error _ -> false)

(* ---------- marketplace_edit tests ---------- *)

let tmp_counter = ref 0

let make_tmp () =
  incr tmp_counter;
  let dir =
    Printf.sprintf "%s/occx-config-unit-%d-%d" (Filename.get_temp_dir_name ())
      (Unix.getpid ()) !tmp_counter
  in
  Unix.mkdir dir 0o755;
  dir

let write_file path contents =
  let oc = open_out_bin path in
  output_string oc contents;
  close_out oc

let read_file path =
  let ic = open_in_bin path in
  let contents = really_input_string ic (in_channel_length ic) in
  close_in ic;
  contents

let marketplace_update source_type source ref_name =
  {
    Edit.source_type;
    source;
    ref_name;
    sparse_paths = [];
  }

let () =
  check "record_user_marketplace_omits_runtime_update_metadata"
    (let home = make_tmp () in
     match
       Edit.record_user_marketplace ~codex_home:home ~marketplace_name:"debug"
         (marketplace_update "git" "https://github.com/owner/repo.git"
            (Some "main"))
     with
     | Error _ -> false
     | Ok () ->
         let config = parse (read_file (home ^ "/config.toml")) in
         T.get_path [ "marketplaces"; "debug"; "source_type" ] config
         = Some (T.String "git")
         && T.get_path [ "marketplaces"; "debug"; "source" ] config
            = Some (T.String "https://github.com/owner/repo.git")
         && T.get_path [ "marketplaces"; "debug"; "ref" ] config
            = Some (T.String "main")
         && T.get_path [ "marketplaces"; "debug"; "last_updated" ] config
            = None
         && T.get_path [ "marketplaces"; "debug"; "last_revision" ] config
            = None);
  check "readding_a_marketplace_keeps_auto_update_only_for_the_same_source"
    (let home = make_tmp () in
     let original = "https://example.com/team.git" in
     let existing =
       Printf.sprintf
         "marketplaces = { team = { source_type = \"git\", source = \"%s\", \
          auto_update = true } }"
         original
     in
     List.for_all
       (fun (source, expected) ->
         write_file (home ^ "/config.toml") existing;
         match
           Edit.record_user_marketplace ~codex_home:home
             ~marketplace_name:"team"
             (marketplace_update "git" source None)
         with
         | Error _ -> false
         | Ok () ->
             T.get_path [ "marketplaces"; "team"; "auto_update" ]
               (parse (read_file (home ^ "/config.toml")))
             = expected)
       [ (original, Some (T.Boolean true));
         ("https://example.com/other.git", None) ]);
  check "readding_a_local_marketplace_keeps_auto_update_for_an_equivalent_path"
    (let home = make_tmp () in
     let catalog = home ^ "/catalog" in
     Unix.mkdir catalog 0o755;
     let alias = catalog ^ "/../catalog" in
     write_file (home ^ "/config.toml")
       (Printf.sprintf
          "[marketplaces.team]\nsource_type = 'local'\nsource = '%s'\n\
           auto_update = true\n"
          alias);
     match
       Edit.record_user_marketplace ~codex_home:home ~marketplace_name:"team"
         (marketplace_update "local" catalog None)
     with
     | Error _ -> false
     | Ok () ->
         T.get_path [ "marketplaces"; "team"; "auto_update" ]
           (parse (read_file (home ^ "/config.toml")))
         = Some (T.Boolean true));
  check "remove_user_marketplace_removes_requested_entry"
    (let home = make_tmp () in
     let update =
       marketplace_update "git" "https://github.com/owner/repo.git"
         (Some "main")
     in
     ignore
       (Edit.record_user_marketplace ~codex_home:home
          ~marketplace_name:"debug" update);
     ignore
       (Edit.record_user_marketplace ~codex_home:home
          ~marketplace_name:"other" update);
     match
       Edit.remove_user_marketplace ~codex_home:home ~marketplace_name:"debug"
     with
     | Ok true -> (
         match
           T.get "marketplaces" (parse (read_file (home ^ "/config.toml")))
         with
         | Some (T.Table entries) ->
             List.length entries = 1 && List.mem_assoc "other" entries
         | _ -> false)
     | _ -> false);
  check "remove_user_marketplace_returns_false_when_missing"
    (let home = make_tmp () in
     Edit.remove_user_marketplace ~codex_home:home ~marketplace_name:"debug"
     = Ok false);
  check "remove_user_marketplace_config_reports_case_mismatch"
    (let home = make_tmp () in
     ignore
       (Edit.record_user_marketplace ~codex_home:home
          ~marketplace_name:"debug"
          (marketplace_update "git" "https://github.com/owner/repo.git"
             (Some "main")));
     Edit.remove_user_marketplace_config ~codex_home:home
       ~marketplace_name:"Debug"
     = Ok (Edit.Name_case_mismatch { configured_name = "debug" }));
  check "remove_user_marketplace_config_removes_inline_table_entry"
    (let home = make_tmp () in
     write_file (home ^ "/config.toml")
       "marketplaces = {\n  debug = { source_type = \"git\", source = \
        \"https://github.com/owner/repo.git\" },\n  other = { source_type = \
        \"local\", source = \"/tmp/marketplace\" },\n}\n";
     match
       Edit.remove_user_marketplace_config ~codex_home:home
         ~marketplace_name:"debug"
     with
     | Ok Edit.Removed -> (
         match
           T.get "marketplaces" (parse (read_file (home ^ "/config.toml")))
         with
         | Some (T.Table entries) ->
             List.length entries = 1 && List.mem_assoc "other" entries
         | _ -> false)
     | _ -> false)

(* ---------- loader tests ---------- *)

let load_in home ?cwd ?profile ?(session = []) ?packaged ?(strict = false)
    ?(ignore_user = false) ?(ignore_project = false) () =
  let options =
    {
      (L.default_options ~codex_home:home) with
      L.cwd;
      profile;
      session_overrides = session;
      packaged_defaults_path = packaged;
      strict_config = strict;
      ignore_user_config = ignore_user;
      ignore_project_config = ignore_project;
      system_config_path = home ^ "/system.toml";
      system_requirements_path = home ^ "/requirements.toml";
      legacy_managed_config_path = home ^ "/managed_config.toml";
    }
  in
  L.load options

let effective_get result path =
  match result with
  | Ok loaded -> T.get_path path loaded.L.effective
  | Error _ -> None

let () =
  check "merges_managed_config_layer_on_top"
    (let home = make_tmp () in
     write_file (home ^ "/config.toml") "foo = 1\n[nested]\nvalue = \"base\"\n";
     write_file (home ^ "/managed_config.toml")
       "foo = 2\n[nested]\nvalue = \"managed_config\"\nextra = true\n";
     let result = load_in home () in
     effective_get result [ "foo" ] = Some (T.Integer 2L)
     && effective_get result [ "nested"; "value" ]
        = Some (T.String "managed_config")
     && effective_get result [ "nested"; "extra" ] = Some (T.Boolean true)
     &&
     (match result with
     | Ok loaded ->
         T.get "nested" loaded.L.effective
         = Some
             (T.Table
                [
                  ("value", T.String "managed_config");
                  ("extra", T.Boolean true);
                ])
     | Error _ -> false)
     &&
     match result with
     | Ok loaded ->
         let names = List.map (fun layer -> layer.LS.name) loaded.L.layers in
         let index_of predicate =
           let rec go index = function
             | [] -> None
             | name :: rest ->
                 if predicate name then Some index else go (index + 1) rest
           in
           go 0 names
         in
         let user_index =
           index_of (function LS.User _ -> true | _ -> false)
         in
         let managed_index =
           index_of
             (function
               | LS.Legacy_managed_config_toml_from_file _ -> true
               | _ -> false)
         in
         (match (user_index, managed_index) with
          | Some user, Some managed -> managed > user
          | _ -> false)
     | Error _ -> false);
  check "managed_goal_token_budget_overrides_user_config"
    (let home = make_tmp () in
     write_file (home ^ "/config.toml")
       "[goals]\nmax_goal_token_budget = 20000\n";
     write_file (home ^ "/managed_config.toml")
       "[goals]\nmax_goal_token_budget = 5000\n";
     effective_get (load_in home ()) [ "goals"; "max_goal_token_budget" ]
     = Some (T.Integer 5000L));
  check "returns_packaged_defaults_when_other_layers_are_missing"
    (let home = make_tmp () in
     match load_in home () with
     | Error _ -> false
     | Ok loaded ->
         let user_layers =
           List.filter
             (fun layer ->
               match layer.LS.name with LS.User _ -> true | _ -> false)
             loaded.L.layers
         in
         let packaged =
           List.find_opt
             (fun layer ->
               match layer.LS.name with
               | LS.Packaged_defaults _ -> true
               | _ -> false)
             loaded.L.layers
         in
         let system_count =
           List.length
             (List.filter
                (fun layer ->
                  match layer.LS.name with LS.System _ -> true | _ -> false)
                loaded.L.layers)
         in
         (match user_layers with
          | [ layer ] ->
              layer.LS.name
              = LS.User { file = home ^ "/config.toml"; profile = None }
              && layer.LS.config = T.Table []
          | _ -> false)
         && (match packaged with
             | Some layer -> toml_eq loaded.L.effective layer.LS.config
             | None -> false)
         && system_count = 1);
  check "selected_user_config_file_layers_over_base_user_config"
    (let home = make_tmp () in
     write_file (home ^ "/config.toml")
       "model = \"gpt-main\"\napproval_policy = \"on-request\"\n";
     write_file (home ^ "/work.config.toml") "model = \"gpt-work\"\n";
     let result = load_in home ~profile:"work" () in
     effective_get result [ "model" ] = Some (T.String "gpt-work")
     && effective_get result [ "approval_policy" ]
        = Some (T.String "on-request")
     &&
     match result with
     | Ok loaded ->
         let user_layers =
           List.filter
             (fun layer ->
               match layer.LS.name with LS.User _ -> true | _ -> false)
             loaded.L.layers
         in
         List.length user_layers = 2
         && List.map (fun layer -> layer.LS.name) user_layers
            = [
                LS.User { file = home ^ "/config.toml"; profile = None };
                LS.User
                  { file = home ^ "/work.config.toml"; profile = Some "work" };
              ]
     | Error _ -> false);
  check "top_level_allow_managed_hooks_only_in_user_config_does_not_enable_requirements_policy"
    (let home = make_tmp () in
     write_file (home ^ "/config.toml") "allow_managed_hooks_only = true\n";
     match load_in home () with
     | Ok loaded ->
         (match loaded.L.requirements with
         | None -> true
         | Some req -> req.Req.allow_managed_hooks_only = None)
         && effective_get (Ok loaded) [ "allow_managed_hooks_only" ]
            = Some (T.Boolean true)
     | Error _ -> false);
  check "hooks_allow_managed_hooks_only_in_user_config_does_not_enable_requirements_policy"
    (let home = make_tmp () in
     write_file (home ^ "/config.toml")
       "[hooks]\nallow_managed_hooks_only = true\n[[hooks.PreToolUse]]\n\
        matcher = \"^Bash$\"\n[[hooks.PreToolUse.hooks]]\ntype = \"command\"\n\
        command = \"python3 /tmp/user-hook.py\"\n";
     match load_in home () with
     | Ok loaded ->
         loaded.L.requirements = None
         && T.get "hooks" loaded.L.effective
            = Some
                (parse
                   "allow_managed_hooks_only = true\n[[PreToolUse]]\n\
                    matcher = \"^Bash$\"\n[[PreToolUse.hooks]]\n\
                    type = \"command\"\n\
                    command = \"python3 /tmp/user-hook.py\"\n")
         &&
         (match
            List.find_opt
              (fun layer ->
                match layer.LS.name with LS.User _ -> true | _ -> false)
              loaded.L.layers
          with
          | Some layer ->
              T.get "hooks" layer.LS.config
              = T.get "hooks" loaded.L.effective
          | None -> false)
     | Error _ -> false);
  check "packaged_status_line_provider_is_ignored_but_strictly_validated"
    (let home = make_tmp () in
     let packaged = home ^ "/defaults.toml" in
     write_file packaged "[tui]\nstatus_line_provider = 42\n";
     (match load_in home ~packaged () with
      | Ok loaded -> T.get "tui" loaded.L.effective = None
      | Error _ -> false)
     &&
     match load_in home ~packaged ~strict:true () with
     | Error e ->
         (* upstream diagnostic: (path, range.start.line) = (path, 2);
            round 82: StatusLineSelection is untagged, so the
            message is the untagged wording, not "expected enum" *)
         e
         = packaged
           ^ ":2:24: data did not match any variant of untagged enum \
              StatusLineSelection\n  |\n2 | status_line_provider = 42\n\
              \  |                        ^^"
     | Ok _ -> false);
  check "packaged_defaults_have_lower_precedence_than_existing_config_layers"
    (let home = make_tmp () in
     let packaged = home ^ "/packaged-defaults.toml" in
     (* upstream spells the second key model_provider; occx loader
        validates provider existence at load (core-stage upstream),
        so the pin keeps the precedence shape on review_model *)
     write_file packaged
       "model = \"packaged-model\"\nreview_model = \"packaged-review\"\n\
        model_context_window = 120000\n";
     write_file (home ^ "/system.toml")
       "model = \"system-model\"\nreview_model = \"system-review\"\n";
     write_file (home ^ "/config.toml") "model = \"user-model\"\n";
     let result =
       load_in home ~packaged
         ~session:[ ("model", T.String "session-model") ]
         ()
     in
     effective_get result [ "model" ] = Some (T.String "session-model")
     && effective_get result [ "review_model" ]
        = Some (T.String "system-review")
     && effective_get result [ "model_context_window" ]
        = Some (T.Integer 120000L)
     &&
     (match result with
     | Ok loaded ->
         toml_eq loaded.L.effective
           (parse
              "model = \"session-model\"\nreview_model = \
               \"system-review\"\nmodel_context_window = 120000\n")
     | Error _ -> false)
     &&
     match result with
     | Ok loaded ->
         List.map (fun layer -> layer.LS.name) loaded.L.layers
         = [
             LS.Packaged_defaults { file = packaged };
             LS.System { file = home ^ "/system.toml" };
             LS.User { file = home ^ "/config.toml"; profile = None };
             LS.Session_flags;
           ]
     | Error _ -> false);
  check "missing_packaged_defaults_file_returns_an_error"
    (let home = make_tmp () in
     let packaged = home ^ "/packaged-defaults.toml" in
     match load_in home ~packaged () with
     | Error e ->
         e = Printf.sprintf "packaged defaults config file %s not found" packaged
     | Ok _ -> false);
  check "ensure_resolve_relative_paths_in_config_toml_preserves_all_fields"
    (let home = make_tmp () in
     write_file (home ^ "/some_file.md") "instructions\n";
     write_file (home ^ "/config.toml")
       "model_instructions_file = \"./some_file.md\"\nmodel = \"gpt-1000\"\n\
        foo = \"xyzzy\"\n";
     let result = load_in home () in
     effective_get result [ "model_instructions_file" ]
     = Some (T.String (home ^ "/some_file.md"))
     && effective_get result [ "model" ] = Some (T.String "gpt-1000")
     && effective_get result [ "foo" ] = Some (T.String "xyzzy"));
  check "ignore_user_config_keeps_empty_user_layer"
    (let home = make_tmp () in
     write_file (home ^ "/config.toml")
       "model = \"from-user-config\"\ninvalid = [";
     match load_in home ~ignore_user:true () with
     | Ok loaded ->
         T.get "model" loaded.L.effective = None
         &&
         (match
            List.find_opt
              (fun layer ->
                match layer.LS.name with LS.User _ -> true | _ -> false)
              loaded.L.layers
          with
          | Some layer ->
              layer.LS.config = T.Table []
              && layer.LS.name
                 = LS.User { file = home ^ "/config.toml"; profile = None }
          | None -> false)
     | Error _ -> false);
  check "ignore_project_config_skips_project_discovery"
    (let home = make_tmp () in
     let workspace = make_tmp () in
     Unix.mkdir (workspace ^ "/.git") 0o755;
     Unix.mkdir (workspace ^ "/.codex") 0o755;
     (* upstream trusts the workspace first, so only
        ignore_project_config can explain the missing layer *)
     write_file (home ^ "/config.toml")
       (Printf.sprintf "[projects.'%s']\ntrust_level = 'trusted'\n"
          workspace);
     write_file (workspace ^ "/.codex/config.toml")
       "model = \"from-project\"\ninvalid = [";
     let result =
       load_in home ~cwd:workspace ~ignore_project:true
         ~session:[ ("model", T.String "from-session") ]
         ()
     in
     effective_get result [ "model" ] = Some (T.String "from-session")
     &&
     match result with
     | Ok loaded ->
         List.for_all
           (fun layer ->
             match layer.LS.name with LS.Project _ -> false | _ -> true)
           loaded.L.layers
     | Error _ -> false);
  check "profile_v2_rejects_matching_legacy_profile_in_base_user_config"
    (List.for_all
       (fun (base, conflict) ->
         let home = make_tmp () in
         write_file (home ^ "/config.toml") base;
         write_file (home ^ "/work.config.toml") "model = \"gpt-work-v2\"\n";
         match load_in home ~profile:"work" () with
         | Error e ->
             (* exact upstream wording; identical for the
                [profiles.work] table and the profile = selector *)
             ignore conflict;
             e
             = Printf.sprintf
                 "--profile `work` cannot be used while %s/config.toml \
                  contains legacy `profile = \"work\"` or \
                  `[profiles.work]` config; move those settings into \
                  %s/work.config.toml and remove the legacy profile \
                  selector/table. See \
                  https://developers.openai.com/codex/config-advanced#profiles \
                  for more information."
                 home home
         | Ok _ -> false)
       [
         ("model = \"gpt-main\"\n[profiles.work]\nmodel = \"gpt-work\"\n",
          "[profiles.work]");
         ("profile = \"work\"\nmodel = \"gpt-main\"\n", "profile = \"work\"");
       ]);
  check "profile_v2_allows_unrelated_legacy_profiles_in_base_user_config"
    (let home = make_tmp () in
     write_file (home ^ "/config.toml")
       "model = \"gpt-main\"\n[profiles.dev]\nmodel = \"gpt-dev\"\n";
     write_file (home ^ "/work.config.toml") "model = \"gpt-work-v2\"\n";
     let result = load_in home ~profile:"work" () in
     (match result with Ok _ -> true | Error _ -> false)
     && effective_get result [ "model" ] = Some (T.String "gpt-work-v2"));
  check "returns_config_error_for_invalid_user_config_toml"
    (let home = make_tmp () in
     let contents = "model = \"gpt-4\"\ninvalid = [" in
     write_file (home ^ "/config.toml") contents;
     match load_in home ~cwd:home () with
     | Error e ->
         e
         = Printf.sprintf
             "Error: failed to load bootstrap configuration\n\nCaused \
              by:\n    0: %s/config.toml:2:12: unclosed array, expected \
              `]`\n    1: TOML parse error at line 2, column 12\n         \
              |\n       2 | invalid = [\n         |            ^\n       \
              unclosed array, expected `]`\n       "
             home
         &&
         (match T.parse contents with
         | Error parse_error ->
             let config_error =
               D.config_error_of_toml ~path:(home ^ "/config.toml")
                 parse_error
             in
             config_error.D.path = home ^ "/config.toml"
             && config_error.D.range.D.start = { D.line = 2; column = 12 }
             && config_error.D.message
                = "unclosed array, expected `]`"
         | Ok _ -> false)
     | Ok _ -> false);
  check "returns_config_error_for_invalid_managed_config_toml"
    (let home = make_tmp () in
     write_file (home ^ "/managed_config.toml")
       "model = \"gpt-4\"\ninvalid = [";
     match load_in home ~cwd:home () with
     | Error e ->
         e
         = Printf.sprintf
             "Error: failed to load bootstrap configuration\n\nCaused \
              by:\n    0: %s/managed_config.toml:2:12: unclosed array, \
              expected `]`\n    1: TOML parse error at line 2, column \
              12\n         |\n       2 | invalid = [\n         |            \
              ^\n       unclosed array, expected `]`\n       "
             home
         &&
         (match T.parse "model = \"gpt-4\"\ninvalid = [" with
         | Error parse_error ->
             let config_error =
               D.config_error_of_toml
                 ~path:(home ^ "/managed_config.toml") parse_error
             in
             config_error.D.range.D.start = { D.line = 2; column = 12 }
             && config_error.D.message
                = "unclosed array, expected `]`"
         | Ok _ -> false)
     | Ok _ -> false);
  check "strict_config_points_to_unknown_nested_key"
    (match
       strict_error "[mcp_servers.local]\ncommand = \"echo\"\nunknown_key = true"
     with
     | Some e ->
         e.D.message
         = "unknown configuration field `mcp_servers.local.unknown_key`"
         && e.D.range.D.start = { D.line = 3; column = 1 }
         && e.D.path = "/tmp/config.toml"
     | None -> false);
  check "schema_error_points_to_feature_value"
    (let contents = "[features]\ncollaboration_modes = \"true\"" in
     let module Blocked =
       Codex_config.Codex_config_loader_blocked_surfaces
     in
     let layer =
       LS.make_layer ~raw_toml:contents
         (LS.User { file = "/tmp/config.toml"; profile = None })
         (parse contents)
     in
     match Blocked.first_layer_config_error_from_entries [ layer ] with
     | Some error ->
         error.D.range.D.start.D.line = 2
         && error.D.range.D.start.D.column = 23
     | None -> false);
  check "multi_agent_warns_for_explicit_user_and_project_settings"
    (List.for_all
       (fun (user, project, session, warn) ->
         let home = make_tmp () in
         let workspace = make_tmp () in
         Unix.mkdir (workspace ^ "/.codex") 0o755;
         write_file (home ^ "/config.toml")
           (Printf.sprintf "[projects.\"%s\"]\ntrust_level = 'trusted'\n%s"
              workspace user);
         write_file (workspace ^ "/.codex/config.toml") project;
         match load_in home ~cwd:workspace ~session () with
         | Ok loaded ->
             T.get_path [ "features"; "multi_agent" ] loaded.L.effective
             = Some (T.Boolean false)
             && loaded.L.warnings
                = if warn then
                    [
                      "`[features].multi_agent` is deprecated. It still \
                       controls the V1 fallback.";
                    ]
                  else []
         | Error _ -> false)
       [
         ("", "", [ ("features.multi_agent", T.Boolean false) ], false);
         ("[features]\nmulti_agent = false\n", "", [], true);
         ( "",
           "[features]\nmulti_agent = true\n",
           [ ("features.multi_agent", T.Boolean false) ],
           true );
       ])

(* ---------- blocked-surface deepening pins ---------- *)

let mkdir_p path =
  let rec go dir =
    if dir <> "" && dir <> "/" && not (Sys.file_exists dir) then begin
      go (Filename.dirname dir);
      Unix.mkdir dir 0o755
    end
  in
  go path

let requirements_entry contents =
  { Req.source = Req.Unknown; contents; base_dir = None }

let () =
  check "generic_validation_does_not_apply_config_toml_tui_fields"
    (B.config_error_from_ignored_toml_fields B.Generic_string_int_map_target
       ~path:"/tmp/config.toml" ~contents:"[tui]\nplugin_key = 1\n"
     = None
    && (match
          B.config_error_from_ignored_toml_fields B.Config_toml_target
            ~path:"/tmp/config.toml" ~contents:"[tui]\nplugin_key = 1\n"
        with
        | Some e ->
            e.D.path = "/tmp/config.toml"
            && e.D.message = "unknown configuration field `tui.plugin_key`"
            && e.D.range.D.start = { D.line = 2; column = 1 }
            && e.D.range.D.end_ = { D.line = 2; column = 10 }
        | None -> false)
    && (match
          B.config_error_from_ignored_toml_fields
            B.Generic_string_int_map_target ~path:"/tmp/config.toml"
            ~contents:"[tui]\nplugin_key = \"x\"\n"
        with
        | Some e ->
            e.D.path = "/tmp/config.toml"
            && e.D.message = "invalid type: string \"x\", expected i32"
            && e.D.range.D.start = { D.line = 2; column = 14 }
            && e.D.range.D.end_ = { D.line = 2; column = 16 }
        | None -> false));
  check "wrapped_config_toml_still_rejects_unknown_feature_key"
    (match
       B.config_error_from_ignored_toml_fields B.Boxed_config_toml_target
         ~path:"/tmp/config.toml" ~contents:"[features]\nfoo = true\n"
     with
    | Some error ->
        error.D.path = "/tmp/config.toml"
        && error.range.start.line = 2 && error.range.start.column = 1
        && error.range.end_.line = 2 && error.range.end_.column = 3
        && error.message = "unknown configuration field `features.foo`"
        && B.config_error_from_ignored_toml_fields B.Boxed_config_toml_target
             ~path:"/tmp/config.toml" ~contents:"[tui]\nplugin_key = 1\n"
           = None
    | None -> false);
  check "sandbox_policy_must_precede_workspace_announcements"
    (let announcement =
       "[[workspace_announcements]]\nid = 'update'\nmessage = 'New release'"
     in
     let policy = "allowed_sandbox_modes = ['read-only']" in
     let misplaced = requirements_entry (announcement ^ "\n" ^ policy) in
     let valid = [ requirements_entry (policy ^ "\n" ^ announcement) ] in
     B.ignored_config_warning_with_requirements ~layers:[]
       ~requirements:[ misplaced ]
     = Some
         "Codex is ignoring 1 unrecognized configuration setting. Check \
          for typos or deprecated settings.\n  requirements \
          (<unspecified>): \
          `workspace_announcements.0.allowed_sandbox_modes` is ignored."
     && B.ignored_config_warning_with_requirements ~layers:[]
          ~requirements:valid
        = None
     &&
     match Req.compose_requirements ~hostname:None valid with
     | Ok (Some requirements) -> (
         requirements.Req.allowed_sandbox_modes = Some [ Req.Req_read_only ]
         &&
         match Req.constrained_requirements_of requirements with
         | Ok constrained -> (
             match
               Req.constrained_can_set
                 constrained.Req.sandbox_mode.Req.constrained
                 Ty.Danger_full_access
             with
             | Error
                 (Req.Invalid_value
                    { field_name; candidate; allowed; requirement_source }) ->
                 field_name = "sandbox_mode"
                 && candidate = "DangerFullAccess" && allowed = "[ReadOnly]"
                 && requirement_source = Req.Unknown
             | _ -> false)
         | Error _ -> false)
     | _ -> false);
  check "managed_network_unknown_fields_are_reported_for_each_spelling"
    (List.for_all
       (fun table ->
         let entry =
           requirements_entry
             (Printf.sprintf
                "[%s]\nenabld = true\n[%s.domains]\n'example.com' = \
                 'allow'\n[[%s.header_injections]]\nhost = 'example.com'\n\
                 methods = ['GET']\npath_prefixes = ['/']\nheaders = {}\n\
                 unknown = true\n"
                table table table)
         in
         B.ignored_config_warning_with_requirements ~layers:[]
           ~requirements:[ entry ]
         = Some
             (Printf.sprintf
                "Codex is ignoring 2 unrecognized configuration settings. \
                 Check for typos or deprecated settings.\n  requirements \
                 (<unspecified>): `%s.enabld` is ignored.\n  requirements \
                 (<unspecified>): `%s.header_injections.0.unknown` is \
                 ignored."
                table table))
       [ "network_proxy"; "experimental_network"; "permissions.network" ]);
  check "project_diagnostic_uses_the_current_file_and_ignores_its_provider"
    (let dir = make_tmp () in
     let path = dir ^ "/config.toml" in
     let layer =
       LS.make_layer (LS.Project { dot_codex_folder = dir }) (T.Table [])
     in
     write_file path
       "ignored_setting = true\n[tui]\nstatus_line_provider = 42\n\
        vim_mode_default = 43\n";
     match B.first_layer_config_error_from_entries [ layer ] with
     | Some error ->
         error.D.path = path && error.range.start.line = 4
         && error.message = "invalid type: integer `43`, expected a boolean"
     | None -> false);
  check "includes_thread_config_layers_in_stack"
    (let home = make_tmp () in
     let cwd = home ^ "/project" in
     mkdir_p cwd;
     let options =
       {
         (L.default_options ~codex_home:home) with
         L.cwd = Some cwd;
         session_overrides = [ ("features.plugins", T.Boolean true) ];
         system_config_path = home ^ "/system.toml";
         system_requirements_path = home ^ "/requirements.toml";
         legacy_managed_config_path = home ^ "/managed_config.toml";
       }
     in
     match L.load options with
     | Error _ -> false
     | Ok loaded ->
         let stack =
           B.stack_with_thread_config_layers (B.make_stack loaded.L.layers)
             [
               Thread.Session
                 {
                   Thread.empty_session_thread_config with
                   features = [ ("plugins", false) ];
                 };
             ]
         in
         let sources =
           List.map
             (fun (layer : LS.config_layer) -> layer.name)
             (B.stack_layers_high_to_low stack)
         in
         sources
         = [
             LS.Session_flags;
             LS.Session_flags;
             LS.User { file = home ^ "/config.toml"; profile = None };
             LS.System { file = home ^ "/system.toml" };
             LS.Packaged_defaults { file = "defaults.toml" };
           ]
         && T.get_path [ "features"; "plugins" ]
              (B.stack_effective_config stack)
            = Some (T.Boolean false));
  check "local_layer_projection_preserves_override_blockers_and_cloud_position"
    (let base_dir = make_tmp () in
     let layer source contents : LS.config_layer_source B.local_toml_layer =
       { B.source; base_dir; toml = parse contents }
     in
     let layers : B.local_config_layers =
       {
         config =
           {
             B.layers =
               [
                 layer
                   (LS.System { file = base_dir ^ "/system.toml" })
                   "ignored=true\n\"literal.key\"=\"literal\"\narray=[1,2]\n\
                    [a]\nb=1\nc=2\n";
                 layer LS.Session_flags "a=2\nignored=false\nonly_user=true";
                 layer LS.Legacy_managed_config_toml_from_mdm
                   "[a]\nunrequested=true";
               ];
             cloud_insertion_index = 1;
           };
         requirements = { B.layers = []; cloud_insertion_index = 0 };
       }
     in
     let only_user =
       B.project_local_config_layers layers ~config_paths:[ [ "only_user" ] ]
         ~requirements_paths:[]
     in
     List.length only_user.config.layers = 1
     && only_user.config.cloud_insertion_index = 0
     &&
     let projected =
       B.project_local_config_layers layers
         ~config_paths:
           [ [ "a"; "b" ]; [ "array"; "unused" ]; [ "literal.key" ] ]
         ~requirements_paths:[]
     in
     projected.config.cloud_insertion_index = 1
     && List.map (fun (l : _ B.local_toml_layer) -> l.B.toml)
          projected.config.layers
        = [
            parse "\"literal.key\"=\"literal\"\narray=[1,2]\n[a]\nb=1";
            parse "a=2";
            parse "[a]";
          ]
     &&
     let merged =
       List.fold_left
         (fun acc (l : _ B.local_toml_layer) ->
           M.merge_toml_values acc l.B.toml)
         (T.Table []) projected.config.layers
     in
     T.get "a" merged = Some (T.Table []));
  check "local_layers_keep_raw_paths_order_and_legacy_requirements"
    (let tmp = make_tmp () in
     let codex_home = tmp ^ "/codex-home" in
     let project = tmp ^ "/project" in
     let dot_codex = project ^ "/.codex" in
     let system_dir = tmp ^ "/system" in
     let managed_dir = tmp ^ "/managed" in
     List.iter mkdir_p [ codex_home; dot_codex; system_dir; managed_dir ];
     write_file (project ^ "/.project-root") "";
     let project_key = Unix.realpath project in
     let user_config trust_level =
       Printf.sprintf
         "project_root_markers=[\".project-root\"]\n\
          model_instructions_file=\"./user.md\"\n[projects.'%s']\n\
          trust_level=\"%s\""
         project_key trust_level
     in
     let user_file = codex_home ^ "/config.toml" in
     write_file user_file
       (user_config "trusted"
       ^ "\n[features.network_proxy]\nenabled=true\ncredential_broker=true\n");
     let system_file = system_dir ^ "/config.toml" in
     write_file system_file "model_instructions_file = \"./system.md\"";
     write_file (dot_codex ^ "/config.toml")
       "model_instructions_file = \"./project.md\"\n\
        openai_base_url = \"https://ignored\"";
     let managed_file = managed_dir ^ "/managed_config.toml" in
     write_file managed_file
       "approval_policy = \"never\"\nsandbox_mode = \"workspace-write\"\n\
        model_instructions_file = \"./managed.md\"";
     let requirements_file = managed_dir ^ "/requirements.toml" in
     write_file requirements_file
       "allowed_sandbox_modes = [\"future-mode\"]\nlog_dir = \"./logs\"";
     let load () =
       B.load_local_config_layers ~codex_home ~cwd:project
         ~system_config_path:system_file
         ~system_requirements_path:requirements_file
         ~managed_config_path:managed_file
     in
     match load () with
     | Error _ -> false
     | Ok layers ->
         List.map
           (fun (l : _ B.local_toml_layer) -> l.B.base_dir)
           layers.config.layers
         = [ system_dir; codex_home; dot_codex; managed_dir ]
         && layers.config.cloud_insertion_index = 1
         && layers.requirements.cloud_insertion_index = 1
         && (List.nth layers.config.layers 2).toml
            = parse "model_instructions_file = \"./project.md\""
         && T.get "model_instructions_file"
              (List.nth layers.config.layers 3).toml
            = Some (T.String "./managed.md")
         && T.get "log_dir" (List.nth layers.requirements.layers 0).toml
            = Some (T.String "./logs")
         && (List.nth layers.requirements.layers 1).toml
            = parse
                "allowed_approval_policies=[\"never\"]\n\
                 allowed_sandbox_modes=[\"read-only\",\"workspace-write\"]"
         &&
         (* credential-broker case-distinct shell env hosts: the
            project policy layer survives verbatim *)
         (write_file system_file
            "model_instructions_file='./system.md'\n\
             [shell_environment_policy.set]\n\
             GH_HOST='github.stale.example'\n\
             GH_ENTERPRISE_TOKEN='stale'\n";
          write_file user_file
            (user_config "trusted"
            ^ "\n[features.network_proxy]\nenabled=true\n\
               credential_broker=true\n[shell_environment_policy.set]\n\
               gh_host='github.trusted.example'\n\
               gh_enterprise_token='trusted'\n");
          write_file (dot_codex ^ "/config.toml")
            "[shell_environment_policy]\ninherit='none'\n";
          match load () with
          | Ok layers ->
              (List.nth layers.config.layers 2).toml
              = parse "[shell_environment_policy]\ninherit='none'"
          | Error _ -> false)
         &&
         (write_file user_file (user_config "untrusted");
          match load () with
          | Ok layers ->
              List.for_all
                (fun (l : _ B.local_toml_layer) ->
                  match l.B.source with LS.Project _ -> false | _ -> true)
                layers.config.layers
          | Error _ -> false));
  check "memory_preference_preserves_siblings_and_checks_policy_on_reload"
    (let layer name contents = LS.make_layer name (parse contents) in
     let stack_with managed_contents =
       B.make_stack
         [
           layer
             (LS.User { file = "/home/config.toml"; profile = None })
             "[mcp_servers.demo]\ncommand='echo'\n";
           layer
             (LS.User { file = "/home/work.config.toml"; profile = Some "work" })
             "memories=[\"v1\", false, false, false, true, true, 20, 20, \
              20, 20, 20, 10, \"extract\", \"consolidate\", \"default\"]\n\
              [mcp_servers.demo]\nenabled=false\n";
           LS.make_layer LS.Session_flags
             (parse "default_permissions = \":read-only\"\n");
           layer
             (LS.Legacy_managed_config_toml_from_file
                { file = "/home/managed_config.toml" })
             managed_contents;
         ]
     in
     match B.with_memory_preference (stack_with "sandbox_mode = 'workspace-write'")
             false with
     | Error _ -> false
     | Ok stack ->
         let effective = B.stack_effective_config stack in
         T.get_path [ "memories"; "generate_memories" ] effective
         = Some (T.Boolean false)
         && T.get_path [ "memories"; "use_memories" ] effective
            = Some (T.Boolean false)
         && Perm.resolve_permission_config
              ~layers:[ (true, None, Some ":read-only") ] ~sandbox_mode:None
              ~default_permissions:(Some ":read-only") ~workspace_write:None
              ~sandbox_mode_override:None
            = Some (Perm.Named { id = ":read-only" })
         &&
         (match
            B.with_memory_preference
              (stack_with "[memories]\nuse_memories=true\n")
              false
          with
         | Error message -> message
              = "managed configuration requires memory reads and \
                 prevents --no-read-memories"
         | Ok _ -> false));
  check "ignore_rules_marks_config_stack_for_exec_policy_rule_skip"
    (let stack =
       B.stack_with_exec_policy_rules_ignored (B.make_stack []) true
     in
     stack.B.ignore_user_and_project_exec_policy_rules
     && not (B.make_stack []).B.ignore_user_and_project_exec_policy_rules
     && not
          (B.stack_with_exec_policy_rules_ignored (B.make_stack []) false)
            .B.ignore_user_and_project_exec_policy_rules);
  check "windows_codex_system_dir_uses_expected_suffix"
    (B.windows_codex_system_dir ~program_data_dir:"D:\\ProgramData" ()
     = "D:\\ProgramData\\OpenAI\\Codex"
     && B.windows_codex_system_dir () = "C:\\ProgramData\\OpenAI\\Codex"
     && B.windows_path_ends_with (B.windows_codex_system_dir ())
          "OpenAI\\Codex");
  check "windows_system_config_toml_file_uses_expected_suffix"
    (B.windows_system_config_toml_file ~program_data_dir:"D:\\ProgramData" ()
     = "D:\\ProgramData\\OpenAI\\Codex\\config.toml"
     && B.windows_path_ends_with
          (B.windows_system_config_toml_file ~program_data_dir:"D:\\ProgramData" ())
          "OpenAI\\Codex\\config.toml"
     && B.windows_path_ends_with (B.windows_system_config_toml_file ())
          "OpenAI\\Codex\\config.toml");
  check "default_windows_managed_config_is_ignored_with_warning"
    (let home = make_tmp () in
     let codex_home = home ^ "/codex-home" in
     mkdir_p codex_home;
     let managed_config_path = codex_home ^ "/managed_config.toml" in
     write_file managed_config_path
       "model = \"legacy-model\"\napproval_policy = \"never\"\n\
        sandbox_mode = \"danger-full-access\"\n";
     write_file (codex_home ^ "/config.toml") "model = \"user-model\"";
     let decision =
       B.managed_config_decision ~platform:B.Windows_platform ~codex_home
         ~managed_config_path:None
     in
     let options =
       {
         (L.default_options ~codex_home) with
         L.system_config_path = home ^ "/system-config.toml";
         system_requirements_path = home ^ "/requirements.toml";
         legacy_managed_config_path =
           Option.value decision.B.load_path
             ~default:(home ^ "/absent-managed.toml");
       }
     in
     decision.load_path = None
     && decision.startup_warnings
        = [
            Printf.sprintf
              "Ignoring deprecated managed config file at %s; \
               CODEX_HOME/managed_config.toml is no longer supported on \
               Windows. Use \
               %%ProgramData%%\\OpenAI\\Codex\\requirements.toml for enforced \
               settings or config.toml for defaults."
              managed_config_path;
          ]
     &&
     match L.load options with
     | Error _ -> false
     | Ok loaded ->
         T.get "model" loaded.L.effective = Some (T.String "user-model")
         && (match loaded.requirements with
            | None -> true
            | Some requirements ->
                requirements.Req.allowed_approval_policies = None
                && requirements.allowed_sandbox_modes = None)
         && List.for_all
              (fun (layer : LS.config_layer) ->
                match layer.name with
                | LS.Legacy_managed_config_toml_from_file _ -> false
                | _ -> true)
              loaded.layers);
  check "windows_local_managed_configuration_ignores_legacy_file_but_detects_requirements"
    (let home = make_tmp () in
     let codex_home = home ^ "/codex-home" in
     mkdir_p codex_home;
     write_file (codex_home ^ "/managed_config.toml") "";
     let system_requirements_path = home ^ "/requirements.toml" in
     let legacy_only =
       B.has_local_managed_configuration ~platform:B.Windows_platform
         ~codex_home ~system_requirements_path ()
     in
     write_file system_requirements_path "";
     let with_system_requirements =
       B.has_local_managed_configuration ~platform:B.Windows_platform
         ~codex_home ~system_requirements_path ()
     in
     (legacy_only, with_system_requirements) = (false, true))


(* ---------- verdict registry ---------- *)

type verdict = Consistent | Drift | True_diff | Blocked

let registry : (string * verdict) list =
  let c names = List.map (fun n -> (n, Consistent)) names in
  c
    [
      "parses_bundled_skills_config";
      "tools_web_search_true_deserializes_to_none";
      "tools_web_search_false_deserializes_to_none";
      "tools_experimental_request_user_input_defaults_to_enabled";
      "tools_experimental_request_user_input_can_be_disabled";
      "legacy_agent_job_max_runtime_seconds_is_accepted_as_noop";
      "agents_max_threads_alias_matches_canonical_config";
      "rejects_provider_auth_with_env_key";
      "rejects_provider_aws_for_custom_provider";
      "accepts_amazon_bedrock_aws_profile_override";
      "config_toml_rejects_unsupported_amazon_bedrock_overrides";
      "config_toml_deserializes_auto_review_policy";
      "desktop_toml_round_trips_opaque_nested_values";
      "otel_headers_helper_interval_must_be_positive";
      "merge_toml_values_normalizes_legacy_key_from_base_layer";
      "merge_toml_values_normalizes_legacy_key_from_overlay_layer";
      "merge_toml_values_prefers_canonical_key_when_one_layer_has_both_names";
      "merge_toml_values_normalizes_legacy_agents_key_across_layers";
      "merge_toml_values_normalizes_legacy_agents_key_from_overlay";
      "merge_multi_agent_v2_table_preserves_legacy_boolean_toggle";
      "merge_multi_agent_v2_boolean_preserves_existing_feature_table";
      "merge_multi_agent_v2_compatibility_excludes_opaque_desktop_paths";
      "multi_agent_v2_cli_overrides_preserve_boolean_and_nested_configuration";
      "boolean_overrides_preserve_nested_option";
      "structured_feature_overrides_preserve_disabled_state_and_settings";
      "network_proxy_feature_overrides_preserve_credential_broker_configuration";
      "higher_priority_credential_provider_replaces_overlapping_sources";
      "credential_provider_remapping_preserves_inherited_settings";
      "multi_agent_v2_cli_compatibility_excludes_opaque_desktop_paths";
      "merge_toml_values_normalizes_permission_network_domains_before_overlaying";
      "shell_environment_policy_legacy_array_overlay_replaces_legacy_array";
      "shell_environment_policy_set_overlay_preserves_case_distinct_keys";
      "later_credential_provider_preserves_case_distinct_environment_overrides";
      "shell_environment_policy_filters_overlay_merges_by_key_case_insensitively";
      "shell_environment_policy_filters_overlay_merges_unicode_keys_case_insensitively";
      "shell_environment_policy_filters_replace_lower_legacy_filter_fields";
      "shell_environment_policy_legacy_arrays_replace_lower_filters";
      "empty_shell_environment_filter_representations_replace_the_other_form";
      "sparse_overlay_preserves_unvisited_base_aliases";
      "ignored_toml_field_errors_accept_non_file_source_names";
      "type_errors_take_precedence_over_ignored_fields";
      "strict_config_rejects_unknown_feature_key";
      "strict_config_rejects_unknown_tui_key";
      "strict_config_accepts_tui_notification_settings";
      "strict_config_accepts_tool_registry_config";
      "strict_config_rejects_unknown_profile_feature_key";
      "strict_config_accepts_opaque_desktop_keys";
      "checks_merged_config_and_ignores_disabled_layers";
      "removed_settings_have_migration_hints";
      "plugin_activation_inherits_defaults_without_explicit_enablement";
      "max_conversation_width_is_optional_and_accepts_columns";
      "mouse_scroll_speed_accepts_integer_and_fractional_multipliers";
      "mouse_scroll_speed_rejects_nonpositive_and_nonfinite_values";
      "deserialize_skill_config_with_name_selector";
      "deserialize_skill_config_with_path_selector";
      "memories_config_clamps_count_limits_to_nonzero_values";
      "memories_config_clamps_rate_limit_remaining_threshold";
      "memories_version_selects_pipeline_without_changing_other_defaults";
      "rendering_preferences_default_individually_and_ignore_animation_switch";
      "shell_environment_policy_accepts_legacy_lists_or_filters";
      "shell_environment_policy_rejects_mixed_legacy_lists_and_filters";
      "shell_environment_policy_rejects_case_variant_filters_within_layer";
      "shell_environment_policy_rejects_unicode_case_variant_filters_within_layer";
      "resolves_native_signing_and_substitution_actions_from_toml";
      "scoped_rules_reject_rollback_to_the_legacy_format";
      "profile_and_managed_requirements_reject_misspelled_mitm_matchers";
      "rejects_misspelled_header_placeholder";
      "rejects_multiple_signing_actions_and_unknown_signing_parameters";
      "config_toml_deserializes_permission_profiles";
      "config_toml_rejects_empty_mitm_action_reference_list";
      "config_toml_rejects_empty_mitm_action_definition";
      "fingerprint_preserves_nested_key_order_independence_and_existing_hash";
      "app_tool_approval_restrictions_never_weaken_either_policy";
      "deserialize_stdio_command_server_config";
      "deserialize_stdio_command_server_config_with_args";
      "deserialize_remote_stdio_server_accepts_foreign_absolute_cwd";
      "deserialize_stdio_command_server_config_with_arg_with_args_and_env";
      "deserialize_stdio_command_server_config_with_env_vars";
      "deserialize_stdio_command_server_config_with_env_var_sources";
      "deserialize_stdio_command_server_config_rejects_unknown_env_var_source";
      "deserialize_stdio_command_server_config_with_cwd";
      "deserialize_disabled_server_config";
      "deserialize_required_server_config";
      "deserialize_streamable_http_server_config";
      "deserialize_streamable_http_server_config_with_env_var";
      "deserialize_streamable_http_server_config_with_headers";
      "rejects_http_headers_helper_outside_local_http_servers";
      "deserialize_streamable_http_server_config_with_oauth_resource";
      "deserialize_streamable_http_server_config_with_oauth_client_id";
      "oauth_client_secret_round_trips_without_debug_disclosure";
      "oauth_client_secret_requires_nonempty_secret_and_client_id";
      "oauth_callback_port_prefers_server_port_over_global_port";
      "oauth_callback_port_falls_back_to_global_port";
      "deserialize_server_config_with_tool_filters";
      "deserialize_server_config_with_parallel_tool_calls";
      "serialize_round_trips_server_config_with_omitted_tool_exposure_surfaces";
      "deserialize_server_config_with_default_tool_approval_mode";
      "deserialize_rejects_nonpositive_mcp_tool_output_limits";
      "serialize_round_trips_server_config_with_parallel_tool_calls";
      "deserialize_rejects_command_and_url";
      "deserialize_rejects_env_for_http_transport";
      "deserialize_rejects_headers_for_stdio";
      "deserialize_rejects_inline_bearer_token_field";
      "mcp_servers_toml_parses_per_tool_approval_overrides";
      "mcp_servers_toml_ignores_unknown_server_fields";
      "mcp_servers_toml_parses_tool_approval_override_for_reserved_name";
      "record_user_marketplace_omits_runtime_update_metadata";
      "readding_a_marketplace_keeps_auto_update_only_for_the_same_source";
      "readding_a_local_marketplace_keeps_auto_update_for_an_equivalent_path";
      "remove_user_marketplace_removes_requested_entry";
      "remove_user_marketplace_returns_false_when_missing";
      "remove_user_marketplace_config_reports_case_mismatch";
      "remove_user_marketplace_config_removes_inline_table_entry";
      "merges_managed_config_layer_on_top";
      "managed_goal_token_budget_overrides_user_config";
      "returns_packaged_defaults_when_other_layers_are_missing";
      "selected_user_config_file_layers_over_base_user_config";
      "top_level_allow_managed_hooks_only_in_user_config_does_not_enable_requirements_policy";
      "hooks_allow_managed_hooks_only_in_user_config_does_not_enable_requirements_policy";
      "packaged_status_line_provider_is_ignored_but_strictly_validated";
      "packaged_defaults_have_lower_precedence_than_existing_config_layers";
      "missing_packaged_defaults_file_returns_an_error";
      "ensure_resolve_relative_paths_in_config_toml_preserves_all_fields";
      "ignore_user_config_keeps_empty_user_layer";
      "ignore_project_config_skips_project_discovery";
      "profile_v2_rejects_matching_legacy_profile_in_base_user_config";
      "profile_v2_allows_unrelated_legacy_profiles_in_base_user_config";
      "returns_config_error_for_invalid_user_config_toml";
      "returns_config_error_for_invalid_managed_config_toml";
      "strict_config_points_to_unknown_nested_key";
      "schema_error_points_to_feature_value";
      "multi_agent_warns_for_explicit_user_and_project_settings";
    ]
  @ [ ("max_conversation_width_rejects_values_below_minimum", Drift) ]
  @ c
      [
        "generic_validation_does_not_apply_config_toml_tui_fields";
        "wrapped_config_toml_still_rejects_unknown_feature_key";
        "sandbox_policy_must_precede_workspace_announcements";
        "managed_network_unknown_fields_are_reported_for_each_spelling";
        "includes_thread_config_layers_in_stack";
        "local_layer_projection_preserves_override_blockers_and_cloud_position";
        "local_layers_keep_raw_paths_order_and_legacy_requirements";
        "memory_preference_preserves_siblings_and_checks_policy_on_reload";
        "ignore_rules_marks_config_stack_for_exec_policy_rule_skip";
        "windows_codex_system_dir_uses_expected_suffix";
        "windows_system_config_toml_file_uses_expected_suffix";
        "default_windows_managed_config_is_ignored_with_warning";
        "windows_local_managed_configuration_ignores_legacy_file_but_detects_requirements";
        "project_diagnostic_uses_the_current_file_and_ignores_its_provider";
      ]

let () =
  let count v =
    List.length (List.filter (fun (_, verdict) -> verdict = v) registry)
  in
  let failures =
    List.filter
      (fun (name, verdict) ->
        match verdict with
        | Consistent | Drift -> Hashtbl.find_opt results name <> Some true
        | True_diff -> Hashtbl.find_opt results name = Some true
        | Blocked -> Hashtbl.mem results name)
      registry
  in
  Printf.printf
    "%d upstream unit cases: %d consistent, %d drift, %d true, %d blocked; \
     %d checks executed, %d failures\n%!"
    (List.length registry) (count Consistent) (count Drift)
    (count True_diff) (count Blocked) (Hashtbl.length results)
    (List.length failures);
  List.iter (fun (name, _) -> Printf.printf "REGISTRY FAIL %s\n%!" name) failures;
  if failures <> [] then exit 1
