(* Cli unit-test surface, fourth executable-pinning round
   (2026-12-26; upstream 52baeae).  Cluster: cli/src/main.rs
   pure parse / guard / finalize semantics.

   Registry (cli line only, no cross-track sum):
   - Denominator 447; pinned before: 154; remaining was 293.
   - This round: +110 pinned executably -- cli/src/main.rs
     110/124 (profile-v2 5, worktree guard 2, exec resume
     parse 2, approve-for-me/permission conflicts 9, debug/
     queue/tcp-tunnel/responses 5, plugin namespace 8,
     update/archive/delete 3, sandbox parse 8, resume/fork
     finalize 21, app-server/strict-config/exec-server 9,
     remote-mode guards 9, app-server transport/auth 18,
     features 11).
     Cumulative pinned: 264 of 447.  Remaining: 183.
   - Blocked, not fake-pinned, in cluster: 14 --
     interactive_tui_future_stays_bounded (future-size
     implementation detail), windows update command
     resolution (platform), updater http client factory 3
     (ConfigBuilder/http-client, config+provider tracks),
     format_exit_messages 9 (tui AppExitInfo surface, tui
     track).  No production deviation found this round;
     every guard rejection (worktree, profile, strict-
     config, remote, feature toggles, code-mode host URL
     credential redaction) already matched upstream.
   - ococ overlap: none (no codex main.rs surface in ococ).
     New-write share: 100%.

   Assertions are upstream argv -> parse/guard/selection
   semantics 1:1, never loosened; neighbouring negative forms
   are pinned alongside.  Where occx keeps the auto-review
   preset as a flag occurrence expanded by the production
   take_auto_review_config_overrides / bin resolution instead
   of upstream's materialised raw_overrides vec, the probe
   pins the flag plus the exact three-override expansion. *)

open Codex_cli_parse

module D = Dispatch
module SD = Subcommand_driver

let contains hay needle =
  let n = String.length needle and h = String.length hay in
  let rec go i = i + n <= h && (String.sub hay i n = needle || go (i + 1)) in
  n = 0 || go 0

let parsed argv = match parse argv with Parsed m -> Some m | _ -> None

let path argv =
  match parsed argv with Some m -> m.Clap.command_path | None -> []

let flag argv id =
  match parsed argv with Some m -> Clap.get_flag m id | None -> false

let one argv id =
  match parsed argv with Some m -> Clap.get_one m id | None -> None

let allv argv id =
  match parsed argv with Some m -> Clap.get_all m id | None -> []

let pos argv id =
  match parsed argv with Some m -> Clap.get_positional m id | None -> None

let pos_all argv id =
  match parsed argv with
  | Some m -> Clap.get_positionals m id
  | None -> []

let is_error argv =
  match parse argv with
  | Error msg -> exit_code (Error msg) = 2
  | _ -> false

let error_contains argv substr =
  match parse argv with Error msg -> contains msg substr | _ -> false

let help argv = match parse argv with Help t -> Some t | _ -> None

let help_contains argv substr =
  match help argv with Some t -> contains t substr | None -> false

let help_lacks argv substr =
  match help argv with Some t -> not (contains t substr) | None -> false

(* Production root-guard chain (worktree / feature toggles /
   root strict-config / profile-v2 / remote rejection), as
   wired in Subcommand_driver.root_guard_outcome.  The final
   stdin-terminal arm only fires for the bare root path, so
   root-only cases below use the Dispatch guard directly. *)
let guard_error argv =
  match parsed argv with
  | None -> Some "parse error"
  | Some m -> (
      match SD.root_guard_outcome m with
      | None -> None
      | Some outcome -> Some outcome.SD.stderr)

let guard_ok argv = guard_error argv = None

let guard_error_contains argv substr =
  match guard_error argv with
  | Some text -> contains text substr
  | None -> false

let subcommand_of argv =
  match path argv with
  | "codex" :: name :: _ -> D.subcommand_of_name name
  | _ -> None

(* reject_unsupported_worktree_for_subcommand with inputs
   extracted from the parse exactly as root_guard_outcome
   does (any worktree occurrence, fork session/last, exec
   kind from the command path). *)
let worktree_result argv =
  match parsed argv with
  | None -> Stdlib.Error "parse error"
  | Some m ->
      let exec_kind =
        match m.Clap.command_path with
        | [ "codex"; "exec"; "resume" ] -> D.Exec_resume
        | [ "codex"; "exec"; "review" ] -> D.Exec_review
        | [ "codex"; "exec"; "fork" ] -> D.Exec_fork
        | _ -> D.Exec_plain
      in
      D.reject_unsupported_worktree
        ~root_worktree:(Clap.get_flag m "worktree")
        ~subcommand_worktree:false ~subcommand:(subcommand_of argv)
        ~fork_session_id:(Clap.get_positional m "session_id" <> None)
        ~fork_last:(Clap.get_flag m "last") ~exec_kind

let selection argv =
  match parsed argv with
  | None -> None
  | Some m ->
      Some
        (D.finalize_session_selection
           ~session_id:(Clap.get_positional m "session_id")
           ~last:(Clap.get_flag m "last")
           ~show_all:(Clap.get_flag m "all")
           ~prompt:(Clap.get_positional m "prompt"))

let sel_is argv ~picker ~last ~session_id ~show_all ~prompt =
  match selection argv with
  | Some s ->
      s.D.picker = picker && s.D.last = last && s.D.session_id = session_id
      && s.D.show_all = show_all && s.D.prompt = prompt
  | None -> false

let auto_review_overrides =
  [
    "approvals_reviewer=\"auto_review\"";
    "approval_policy=\"on-request\"";
    "sandbox_mode=\"workspace-write\"";
  ]

(* Production expansion of the auto-review preset
   (shared_options take_auto_review_config_overrides). *)
let expanded_auto_review argv =
  let options : Utils_options.shared_options =
    {
      so_images = [];
      so_model = None;
      so_oss = false;
      so_oss_provider = None;
      so_config_profile_v2 = None;
      so_sandbox_mode = one argv "sandbox_mode";
      so_auto_review = flag argv "auto_review";
      so_dangerously_bypass =
        flag argv "dangerously_bypass_approvals_and_sandbox";
      so_bypass_hook_trust = false;
      so_cwd = None;
      so_worktree = false;
      so_add_dir = [];
    }
  in
  let options, raw =
    Utils_options.take_auto_review_config_overrides options
      (allv argv "raw_overrides")
  in
  (options.Utils_options.so_auto_review, raw)

let feature_overrides enable disable =
  D.feature_toggles_to_overrides
    ~is_known:Feature_toggle_keys.is_known_feature_key ~enable ~disable

let probes () =
  [
    (* ---- profile-v2 (5) ---- *)
    ( "profile_loader_overrides_use_explicit_codex_home",
      let overrides =
        D.loader_overrides_for_profile ~codex_home:"/tmp/codex-home"
          (Some "work")
      in
      overrides.D.user_config_path
      = Some "/tmp/codex-home/work.config.toml"
      && overrides.D.user_config_profile = Some "work"
      (* negative neighbour: no profile, no overrides *)
      && (let none =
            D.loader_overrides_for_profile ~codex_home:"/tmp/codex-home" None
          in
          none.D.user_config_path = None
          && none.D.user_config_profile = None) );
    ( "profile_v2_is_rejected_for_config_management_subcommands",
      guard_error_contains
        [ "--profile"; "work"; "features"; "list" ]
        "--profile only applies to runtime commands"
      (* negative neighbour: same profile on a runtime command *)
      && guard_ok [ "--profile"; "work"; "resume" ] );
    ( "profile_v2_is_allowed_for_runtime_subcommands",
      List.for_all
        (fun argv ->
          guard_ok argv && one argv "config_profile_v2" = Some "work")
        [
          [ "--profile"; "work"; "resume" ];
          [ "--profile"; "work"; "debug"; "prompt-input" ];
          [ "--profile"; "work"; "mcp"; "list" ];
          [ "--profile"; "work"; "sandbox" ];
        ] );
    ( "import_remains_an_interactive_prompt",
      path [ "import" ] = [ "codex" ] && pos [ "import" ] "prompt" = Some "import"
      (* negative neighbour: a real subcommand still dispatches *)
      && path [ "resume" ] = [ "codex"; "resume" ] );
    ( "profile_v2_rejects_non_plain_names_at_parse_time",
      is_error [ "--profile"; "nested/work"; "resume" ]
      && error_contains
           [ "--profile"; "nested/work"; "resume" ]
           "invalid --profile value `nested/work`"
      && parsed [ "--profile"; "work"; "resume" ] <> None );
    (* ---- worktree guard (2) ---- *)
    ( "worktree_flag_supports_interactive_exec_and_explicit_fork_positions",
      List.for_all
        (fun argv -> worktree_result argv = Stdlib.Ok ())
        [
          [ "--worktree" ];
          [ "--worktree"; "hello" ];
          [ "--worktree"; "exec"; "hello" ];
          [ "exec"; "--worktree"; "hello" ];
          [ "fork"; "--worktree"; "019f1234-5678-7000-8000-000000000001" ];
          [
            "exec"; "fork"; "--worktree";
            "019f1234-5678-7000-8000-000000000001";
          ];
        ] );
    ( "worktree_flag_rejects_unsupported_session_and_management_commands",
      (* exact upstream snapshot lines, argv by argv *)
      List.for_all
        (fun (argv, expected) -> worktree_result argv = Stdlib.Error expected)
        [
          ( [ "--worktree"; "login" ],
            "`--worktree` supports new interactive sessions, `codex fork`, \
             `codex exec`, and `codex exec fork`" );
          ( [ "fork"; "--worktree" ],
            "`codex fork --worktree` requires an explicit session ID" );
          ( [ "fork"; "--worktree"; "--last" ],
            "`codex fork --worktree` requires an explicit session ID" );
          ( [ "exec"; "resume"; "--worktree"; "session" ],
            "`--worktree` cannot resume an existing session; use `codex \
             exec fork --worktree`" );
          ( [ "exec"; "review"; "--worktree" ],
            "`--worktree` is not supported for code review" );
          ( [ "resume"; "--worktree"; "session" ],
            "`--worktree` supports new interactive sessions, `codex fork`, \
             `codex exec`, and `codex exec fork`" );
          ( [ "archive"; "session"; "--worktree" ],
            "`--worktree` supports new interactive sessions, `codex fork`, \
             `codex exec`, and `codex exec fork`" );
          ( [
              "queue"; "--thread"; "session"; "--message"; "hi"; "--worktree";
            ],
            "`--worktree` supports new interactive sessions, `codex fork`, \
             `codex exec`, and `codex exec fork`" );
        ] );
    (* ---- exec resume parse (2) ---- *)
    ( "exec_resume_last_accepts_prompt_positional",
      match parsed [ "exec"; "--json"; "resume"; "--last"; "2+2" ] with
      | Some m ->
          let o = exec_options_of_matches m in
          o.subcommand = Some "resume" && o.last && o.session_id = None
          && o.prompt = Some "2+2"
      | None -> false );
    ( "exec_resume_accepts_output_flags_after_subcommand",
      match
        parsed
          [
            "exec"; "resume"; "session-123"; "-o"; "/tmp/resume-output.md";
            "--output-schema"; "/tmp/schema.json"; "re-review";
          ]
      with
      | Some m ->
          let o = exec_options_of_matches m in
          o.output_last_message = Some "/tmp/resume-output.md"
          && o.output_schema = Some "/tmp/schema.json"
          && o.session_id = Some "session-123"
          && o.prompt = Some "re-review"
      | None -> false );
    (* ---- approve-for-me / permission conflicts (8) ---- *)
    ( "dangerous_bypass_conflicts_with_approval_policy",
      is_error
        [
          "--dangerously-bypass-approvals-and-sandbox"; "--ask-for-approval";
          "on-request";
        ]
      (* negative neighbours: each flag alone parses *)
      && parsed [ "--dangerously-bypass-approvals-and-sandbox" ] <> None
      && parsed [ "--ask-for-approval"; "on-request" ] <> None );
    ( "approve_for_me_configures_interactive_mode",
      List.for_all
        (fun flag_name ->
          flag [ flag_name ] "auto_review"
          &&
          let cleared, raw = expanded_auto_review [ flag_name ] in
          cleared = false && raw = auto_review_overrides)
        [ "--approve-for-me"; "--not-so-yolo" ] );
    ( "approve_for_me_help_explains_interactive_scope_and_hides_alias",
      help_lacks [ "--help" ] "--not-so-yolo"
      && help_contains [ "--help" ] "initial conversation"
      && help_contains [ "--help" ] "codex agents"
      && help_lacks [ "exec"; "--help" ] "--not-so-yolo"
      && help_lacks [ "exec"; "--help" ] "initial conversation"
      && help_lacks [ "exec"; "--help" ] "codex agents" );
    ( "approve_for_me_defaults_propagate_from_root_to_exec",
      flag [ "--approve-for-me"; "exec"; "summarize" ] "auto_review"
      && one [ "--approve-for-me"; "exec"; "summarize" ] "sandbox_mode"
         = None
      &&
      let cleared, raw =
        expanded_auto_review [ "--approve-for-me"; "exec"; "summarize" ]
      in
      cleared = false && raw = auto_review_overrides );
    ( "later_exec_sandbox_partially_overrides_approve_for_me",
      one
        [ "--approve-for-me"; "exec"; "--sandbox"; "read-only" ]
        "sandbox_mode"
      = Some "read-only"
      && one
           [ "--approve-for-me"; "exec"; "--sandbox"; "read-only" ]
           "approval_policy"
         = Some "on-request"
      && allv
           [ "--approve-for-me"; "exec"; "--sandbox"; "read-only" ]
           "raw_overrides"
         = [ "approvals_reviewer=\"auto_review\"" ]
      && not
           (flag
              [ "--approve-for-me"; "exec"; "--sandbox"; "read-only" ]
              "auto_review") );
    ( "later_approve_for_me_overrides_root_exec_sandbox",
      flag
        [ "--sandbox"; "read-only"; "exec"; "--approve-for-me" ]
        "auto_review"
      &&
      let cleared, raw =
        expanded_auto_review
          [ "--sandbox"; "read-only"; "exec"; "--approve-for-me" ]
      in
      cleared = false && raw = auto_review_overrides );
    ( "later_resume_approval_policy_partially_overrides_approve_for_me",
      one
        [ "--approve-for-me"; "resume"; "--ask-for-approval"; "never" ]
        "approval_policy"
      = Some "never"
      && allv
           [ "--approve-for-me"; "resume"; "--ask-for-approval"; "never" ]
           "raw_overrides"
         = []
      && D.auto_review_preset ~root_auto_review:true ~sub_auto_review:false
         = Some false
      && expanded_auto_review
           [ "--approve-for-me"; "resume"; "--ask-for-approval"; "never" ]
         = (false, auto_review_overrides) );
    ( "approve_for_me_preserves_root_permissions_for_later_sessions",
      List.for_all
        (fun command ->
          let argv =
            [
              "--ask-for-approval"; "never"; "--sandbox"; "read-only";
              command; "--approve-for-me";
            ]
          in
          one argv "approval_policy" = Some "never"
          && one argv "sandbox_mode" = Some "read-only"
          && allv argv "raw_overrides" = []
          && D.auto_review_preset ~root_auto_review:false
               ~sub_auto_review:(flag argv "auto_review")
             = Some true)
        [ "resume"; "fork" ] );
    ( "approve_for_me_conflicts_with_explicit_interactive_permissions",
      List.for_all
        (fun conflicting -> is_error ("--approve-for-me" :: conflicting))
        [
          [ "--sandbox"; "read-only" ];
          [ "--ask-for-approval"; "on-request" ];
          [ "--dangerously-bypass-approvals-and-sandbox" ];
        ]
      && parsed [ "--approve-for-me" ] <> None );
    (* ---- debug / misc subcommand parse (5) ---- *)
    ( "debug_prompt_input_parses_prompt_and_images",
      path [ "debug"; "prompt-input"; "hello"; "--image"; "/tmp/a.png,/tmp/b.png" ]
      = [ "codex"; "debug"; "prompt-input" ]
      && pos
           [ "debug"; "prompt-input"; "hello"; "--image";
             "/tmp/a.png,/tmp/b.png" ]
           "prompt"
         = Some "hello"
      && allv
           [ "debug"; "prompt-input"; "hello"; "--image";
             "/tmp/a.png,/tmp/b.png" ]
           "images"
         = [ "/tmp/a.png"; "/tmp/b.png" ] );
    ( "debug_models_parses_bundled_flag",
      path [ "debug"; "models"; "--bundled" ] = [ "codex"; "debug"; "models" ]
      && flag [ "debug"; "models"; "--bundled" ] "bundled"
      && not (flag [ "debug"; "models" ] "bundled") );
    ( "responses_subcommand_is_not_registered",
      List.for_all
        (fun c -> c.Clap.name <> "responses")
        Spec.root.Clap.subcommands
      (* negative neighbour: responses-api-proxy is registered *)
      && List.exists
           (fun c -> c.Clap.name = "responses-api-proxy")
           Spec.root.Clap.subcommands );
    ( "queue_help_lists_supported_options",
      match help [ "queue"; "--help" ] with
      | None -> false
      | Some text -> (
          match
            let marker = "Local server options (without --remote):" in
            let rec find i =
              if i + String.length marker > String.length text then None
              else if String.sub text i (String.length marker) = marker then
                Some i
              else find (i + 1)
            in
            find 0
          with
          | None -> false
          | Some i ->
              let general = String.sub text 0 i in
              let local =
                String.sub text i (String.length text - i)
              in
              contains general "--message <TEXT>"
              && (not (contains general "--model"))
              && (not (contains general "-c model="))
              &&
              let local_flags =
                String.split_on_char '\n' local
                |> List.filter (fun line ->
                       let starts prefix =
                         String.length line >= String.length prefix
                         && String.sub line 0 (String.length prefix) = prefix
                       in
                       starts "  -" || starts "      --")
                |> List.map String.trim
              in
              local_flags = [ "-C, --cd <DIR>" ]) );
    ( "tcp_tunnel_is_hidden_and_accepts_an_ssh_proxy_route",
      help_lacks [ "--help" ] "tcp-tunnel"
      && path
           [
             "tcp-tunnel"; "--environment-id"; "ccarenv_test"; "--token-file";
             "/private/token";
           ]
         = [ "codex"; "tcp-tunnel" ] );
    (* ---- plugin namespace (8) ---- *)
    ( "plugin_marketplace_help_uses_plugin_namespace",
      help_contains [ "plugin"; "marketplace"; "--help" ]
        "Usage: codex plugin marketplace [OPTIONS] <COMMAND>"
      && List.for_all
           (fun sub ->
             help_contains
               [ "plugin"; "marketplace"; sub; "--help" ]
               ("Usage: codex plugin marketplace " ^ sub))
           [ "add"; "list"; "upgrade"; "remove" ] );
    ( "plugin_marketplace_add_parses_under_plugin",
      path [ "plugin"; "marketplace"; "add"; "owner/repo" ]
      = [ "codex"; "plugin"; "marketplace"; "add" ] );
    ( "plugin_marketplace_upgrade_parses_under_plugin",
      path [ "plugin"; "marketplace"; "upgrade"; "debug" ]
      = [ "codex"; "plugin"; "marketplace"; "upgrade" ] );
    ( "plugin_add_parses_under_plugin",
      path [ "plugin"; "add"; "sample"; "--marketplace"; "debug" ]
      = [ "codex"; "plugin"; "add" ] );
    ( "plugin_list_parses_under_plugin",
      path [ "plugin"; "list"; "--marketplace"; "debug" ]
      = [ "codex"; "plugin"; "list" ] );
    ( "plugin_remove_parses_under_plugin",
      path [ "plugin"; "remove"; "sample"; "--marketplace"; "debug" ]
      = [ "codex"; "plugin"; "remove" ] );
    ( "plugin_marketplace_remove_parses_under_plugin",
      path [ "plugin"; "marketplace"; "remove"; "debug" ]
      = [ "codex"; "plugin"; "marketplace"; "remove" ] );
    ( "marketplace_no_longer_parses_at_top_level",
      is_error [ "marketplace"; "add"; "owner/repo" ]
      && is_error [ "marketplace"; "upgrade"; "debug" ]
      && is_error [ "marketplace"; "remove"; "debug" ]
      (* negative neighbour: under plugin it parses *)
      && parsed [ "plugin"; "marketplace"; "add"; "owner/repo" ] <> None );
    ( "update_parses_as_update_subcommand",
      path [ "update" ] = [ "codex"; "update" ]
      (* negative neighbour: update stays a prompt after -- *)
      && pos [ "--"; "update" ] "prompt" = Some "update" );
    ( "archive_merges_scoped_tui_flags",
      let argv =
        [
          "-C"; "/root"; "archive"; "--remote"; "unix://archive.sock";
          "--strict-config"; "--dangerously-bypass-hook-trust"; "-m";
          "gpt-5.1-test"; "-p"; "work"; "-C"; "/archive"; "my-thread";
        ]
      in
      pos argv "target" = Some "my-thread"
      && one argv "remote" = Some "unix://archive.sock"
      && one argv "model" = Some "gpt-5.1-test"
      && one argv "config_profile_v2" = Some "work"
      && one argv "cwd" = Some "/archive"
      && flag argv "strict_config" && flag argv "bypass_hook_trust" );
    ( "delete_force_requires_uuid",
      D.delete_action ~target_is_uuid:true ~force:true
      = Stdlib.Ok (D.Delete_action D.Skip)
      && D.delete_action ~target_is_uuid:false ~force:true
         = Stdlib.Error
             "--force requires a session UUID; names must be confirmed \
              interactively"
      (* negative neighbour: a name without --force prompts *)
      && D.delete_action ~target_is_uuid:false ~force:false
         = Stdlib.Ok (D.Delete_action D.Prompt) );
    (* ---- sandbox subcommand parse (8) ---- *)
    ( "sandbox_runs_launcher_executable",
      path [ "sandbox"; "launcher"; "--help" ] = [ "codex"; "sandbox" ]
      && pos_all [ "sandbox"; "launcher"; "--help" ] "command"
         = [ "launcher"; "--help" ] );
    ( "sandbox_uninstall_respects_command_separator",
      path [ "sandbox"; "uninstall" ] = [ "codex"; "sandbox"; "uninstall" ]
      && List.for_all
           (fun argv ->
             path argv = [ "codex"; "sandbox" ]
             && pos_all argv "command" = [ "uninstall"; "--help" ])
           [
             [ "sandbox"; "--"; "uninstall"; "--help" ];
             [
               "sandbox"; "--profile"; "uninstall"; "--"; "uninstall";
               "--help";
             ];
           ] );
    ( "sandbox_parses_permission_profile",
      one
        [ "sandbox"; "--permission-profile"; ":workspace"; "--"; "echo" ]
        "permissions_profile"
      = Some ":workspace"
      && pos_all
           [ "sandbox"; "--permission-profile"; ":workspace"; "--"; "echo" ]
           "command"
         = [ "echo" ] );
    ( "sandbox_parses_legacy_permissions_profile_alias",
      one
        [ "sandbox"; "--permissions-profile"; ":workspace"; "--"; "echo" ]
        "permissions_profile"
      = Some ":workspace"
      && pos_all
           [ "sandbox"; "--permissions-profile"; ":workspace"; "--"; "echo" ]
           "command"
         = [ "echo" ] );
    ( "sandbox_help_only_shows_singular_permission_profile",
      help_contains [ "sandbox"; "--help" ] "--permission-profile"
      && help_lacks [ "sandbox"; "--help" ] "--permissions-profile" );
    ( "sandbox_parses_permissions_profile_short_alias",
      one [ "sandbox"; "-P"; ":workspace"; "--"; "echo" ] "permissions_profile"
      = Some ":workspace"
      && pos_all [ "sandbox"; "-P"; ":workspace"; "--"; "echo" ] "command"
         = [ "echo" ] );
    ( "sandbox_parses_config_profile",
      one [ "sandbox"; "--profile"; "work"; "--"; "echo" ] "config_profile"
      = Some "work"
      && pos_all [ "sandbox"; "--profile"; "work"; "--"; "echo" ] "command"
         = [ "echo" ] );
    ( "sandbox_rejects_explicit_profile_controls_without_profile",
      is_error [ "sandbox"; "-C"; "/tmp" ]
      (* negative neighbour: with the profile it parses *)
      && parsed
           [ "sandbox"; "-P"; ":workspace"; "-C"; "/tmp"; "--"; "echo" ]
         <> None );
    (* ---- resume / fork finalize (19) ---- *)
    ( "resume_model_flag_applies_when_no_root_flags",
      one [ "resume"; "-m"; "gpt-5.1-test" ] "model" = Some "gpt-5.1-test"
      && sel_is [ "resume"; "-m"; "gpt-5.1-test" ] ~picker:true ~last:false
           ~session_id:None ~show_all:false ~prompt:None );
    ( "resume_and_fork_preserve_no_daemon",
      List.for_all
        (fun command ->
          flag [ "--no-daemon"; command; "--last" ] "no_daemon"
          && flag [ command; "--last"; "--no-daemon" ] "no_daemon")
        [ "resume"; "fork" ] );
    ( "resume_and_fork_preserve_no_alt_screen",
      List.for_all
        (fun command ->
          flag [ command; "--no-alt-screen" ] "no_alt_screen"
          && flag [ "--no-alt-screen"; command ] "no_alt_screen"
          && not (flag [ command ] "no_alt_screen"))
        [ "resume"; "fork" ] );
    ( "resume_picker_logic_none_and_not_last",
      sel_is [ "resume" ] ~picker:true ~last:false ~session_id:None
        ~show_all:false ~prompt:None );
    ( "resume_picker_logic_last",
      sel_is [ "resume"; "--last" ] ~picker:false ~last:true
        ~session_id:None ~show_all:false ~prompt:None );
    ( "resume_last_accepts_prompt_positional",
      sel_is
        [ "resume"; "--last"; "/compact focus on auth" ]
        ~picker:false ~last:true ~session_id:None ~show_all:false
        ~prompt:(Some "/compact focus on auth") );
    ( "resume_last_rejects_explicit_session_and_prompt",
      is_error [ "resume"; "--last"; "1234"; "continue here" ]
      && parsed [ "resume"; "--last"; "continue here" ] <> None );
    ( "resume_picker_logic_with_session_id",
      sel_is [ "resume"; "1234" ] ~picker:false ~last:false
        ~session_id:(Some "1234") ~show_all:false ~prompt:None );
    ( "resume_with_session_id_accepts_prompt_positional",
      sel_is [ "resume"; "1234"; "continue here" ] ~picker:false ~last:false
        ~session_id:(Some "1234") ~show_all:false
        ~prompt:(Some "continue here") );
    ( "resume_all_flag_sets_show_all",
      sel_is [ "resume"; "--all" ] ~picker:true ~last:false ~session_id:None
        ~show_all:true ~prompt:None );
    ( "resume_include_non_interactive_flag_sets_source_filter_override",
      sel_is [ "resume"; "--include-non-interactive" ] ~picker:true
        ~last:false ~session_id:None ~show_all:false ~prompt:None
      && flag [ "resume"; "--include-non-interactive" ]
           "include_non_interactive"
      && D.resume_source_kinds ~include_non_interactive:true
         = [ "cli"; "vsCode"; "exec"; "appServer" ] );
    ( "resume_merges_option_flags",
      let argv =
        [
          "resume"; "sid"; "--oss"; "--search"; "--sandbox";
          "workspace-write"; "--ask-for-approval"; "on-request"; "-m";
          "gpt-5.1-test"; "-p"; "my-config"; "-C"; "/tmp"; "--strict-config";
          "-i"; "/tmp/a.png,/tmp/b.png";
        ]
      in
      one argv "model" = Some "gpt-5.1-test"
      && flag argv "oss"
      && one argv "config_profile_v2" = Some "my-config"
      && one argv "sandbox_mode" = Some "workspace-write"
      && one argv "approval_policy" = Some "on-request"
      && one argv "cwd" = Some "/tmp"
      && flag argv "web_search" && flag argv "strict_config"
      && List.mem "/tmp/a.png" (allv argv "images")
      && List.mem "/tmp/b.png" (allv argv "images")
      && sel_is argv ~picker:false ~last:false ~session_id:(Some "sid")
           ~show_all:false ~prompt:None );
    ( "resume_merges_dangerously_bypass_flag",
      flag
        [ "resume"; "--dangerously-bypass-approvals-and-sandbox" ]
        "dangerously_bypass_approvals_and_sandbox"
      && sel_is
           [ "resume"; "--dangerously-bypass-approvals-and-sandbox" ]
           ~picker:true ~last:false ~session_id:None ~show_all:false
           ~prompt:None );
    ( "resume_merges_bypass_hook_trust_flag",
      flag [ "resume"; "--dangerously-bypass-hook-trust" ] "bypass_hook_trust"
      && sel_is
           [ "resume"; "--dangerously-bypass-hook-trust" ]
           ~picker:true ~last:false ~session_id:None ~show_all:false
           ~prompt:None );
    ( "fork_picker_logic_none_and_not_last",
      sel_is [ "fork" ] ~picker:true ~last:false ~session_id:None
        ~show_all:false ~prompt:None );
    ( "fork_picker_logic_last",
      sel_is [ "fork"; "--last" ] ~picker:false ~last:true ~session_id:None
        ~show_all:false ~prompt:None );
    ( "fork_last_accepts_prompt_positional",
      sel_is
        [ "fork"; "--last"; "/compact focus on auth" ]
        ~picker:false ~last:true ~session_id:None ~show_all:false
        ~prompt:(Some "/compact focus on auth") );
    ( "fork_last_rejects_explicit_session_and_prompt",
      is_error [ "fork"; "--last"; "1234"; "continue here" ]
      && parsed [ "fork"; "--last"; "continue here" ] <> None );
    ( "fork_picker_logic_with_session_id",
      sel_is [ "fork"; "1234" ] ~picker:false ~last:false
        ~session_id:(Some "1234") ~show_all:false ~prompt:None );
    ( "fork_with_session_id_accepts_prompt_positional",
      sel_is [ "fork"; "1234"; "continue here" ] ~picker:false ~last:false
        ~session_id:(Some "1234") ~show_all:false
        ~prompt:(Some "continue here") );
    ( "fork_all_flag_sets_show_all",
      sel_is [ "fork"; "--all" ] ~picker:true ~last:false ~session_id:None
        ~show_all:true ~prompt:None );
    (* ---- app-server / strict-config / exec-server (8) ---- *)
    ( "app_server_analytics_default_disabled_without_flag",
      path [ "app-server" ] = [ "codex"; "app-server" ]
      && not (flag [ "app-server" ] "analytics_default_enabled")
      && not (flag [ "app-server" ] "remote_control")
      (* upstream materialises listen = Stdio; occx keeps the
         declared clap default stdio:// with no occurrence,
         and the driver treats absence as stdio *)
      && one [ "app-server" ] "listen" = None
      && (match Spec.find_command_path [ "app-server" ] with
         | Some cmd ->
             List.exists
               (fun a ->
                 a.Clap.id = "listen"
                 && a.Clap.default_value = Some "stdio://")
               cmd.Clap.args
         | None -> false) );
    ( "app_server_remote_control_startup_flag_enables_remote_control",
      flag [ "app-server"; "--remote-control" ] "remote_control" );
    ( "app_server_analytics_default_enabled_with_flag",
      flag [ "app-server"; "--analytics-default-enabled" ]
        "analytics_default_enabled" );
    ( "strict_config_parses_for_supported_commands",
      flag [ "--strict-config" ] "strict_config"
      && path
           [ "review"; "--strict-config"; "--trust"; "--uncommitted" ]
         = [ "codex"; "exec"; "review" ]
      && flag
           [ "review"; "--strict-config"; "--trust"; "--uncommitted" ]
           "strict_config"
      && flag
           [ "review"; "--strict-config"; "--trust"; "--uncommitted" ]
           "trust"
      && path [ "exec-server"; "--strict-config" ]
         = [ "codex"; "exec-server" ]
      && (flag [ "exec-server"; "--strict-config" ]
            "exec_server_strict_config"
          || flag [ "exec-server"; "--strict-config" ] "strict_config") );
    ( "exec_server_forward_parses_shared_remote_options",
      let argv =
        [
          "exec-server"; "forward"; "--connect"; "ws://127.0.0.1:8765";
          "--remote"; "https://example.openai.com"; "--environment-id";
          "env-1"; "--name"; "forwarded"; "--strict-config";
          "--use-agent-identity-auth";
        ]
      in
      path argv = [ "codex"; "exec-server"; "forward" ]
      && one argv "remote" = None
      && (flag argv "exec_server_strict_config" || flag argv "strict_config")
      && guard_ok argv );
    ( "exec_server_forward_requires_registration_and_destination",
      List.for_all
        (fun args -> is_error ("exec-server" :: args))
        [
          [ "forward"; "--connect"; "ws://127.0.0.1:8765" ];
          [
            "forward"; "--remote"; "https://example.openai.com";
            "--environment-id"; "env-1";
          ];
          [
            "forward"; "--connect"; "ws://127.0.0.1:8765"; "--remote";
            "https://example.openai.com";
          ];
        ] );
    ( "root_strict_config_is_supported_for_exec_server",
      parsed [ "--strict-config"; "exec-server" ] <> None
      && guard_ok [ "--strict-config"; "exec-server" ] );
    ( "root_strict_config_is_rejected_for_unsupported_subcommands",
      guard_error_contains [ "--strict-config"; "mcp"; "list" ]
        "`--strict-config` is not supported for `codex mcp`"
      && guard_error_contains [ "--strict-config"; "remote-control" ]
           "`--strict-config` is not supported for `codex remote-control`" );
    ( "app_server_subcommands_reject_strict_config",
      D.reject_strict_config_for_app_server_subcommand ~strict_config:true
        D.As_proxy
      = Stdlib.Error "`--strict-config` is not supported for `codex app-server proxy`"
      && parsed [ "app-server"; "--strict-config"; "proxy" ] <> None
      (* negative neighbour: bare app-server accepts it *)
      && D.reject_strict_config_for_app_server_subcommand ~strict_config:true
           D.As_none
         = Stdlib.Ok () );
    (* ---- remote mode guards (9) ---- *)
    ( "reject_remote_flag_for_remote_control",
      path [ "--remote"; "unix://"; "remote-control" ]
      = [ "codex"; "remote-control" ]
      && SD.remote_control_name_of_path [ "codex"; "remote-control" ]
         = "remote-control"
      && guard_error_contains
           [ "--remote"; "unix://"; "remote-control" ]
           "remote-control" );
    ( "remote_control_pair_parses",
      path [ "remote-control"; "pair" ] = [ "codex"; "remote-control"; "pair" ]
      && SD.remote_control_name_of_path
           [ "codex"; "remote-control"; "pair" ]
         = "remote-control pair" );
    ( "remote_flag_parses_for_interactive_root",
      path [ "--remote"; "unix://codex.sock" ] = [ "codex" ]
      && one [ "--remote"; "unix://codex.sock" ] "remote"
         = Some "unix://codex.sock" );
    ( "remote_auth_token_env_flag_parses_for_interactive_root",
      one
        [
          "--remote-auth-token-env"; "CODEX_REMOTE_AUTH_TOKEN"; "--remote";
          "ws://127.0.0.1:4500";
        ]
        "remote_auth_token_env"
      = Some "CODEX_REMOTE_AUTH_TOKEN" );
    ( "remote_flag_parses_for_resume_subcommand",
      path [ "resume"; "--remote"; "unix://codex.sock" ]
      = [ "codex"; "resume" ]
      && one [ "resume"; "--remote"; "unix://codex.sock" ] "remote"
         = Some "unix://codex.sock"
      && guard_ok [ "resume"; "--remote"; "unix://codex.sock" ] );
    ( "agents_subcommand_accepts_remote_session_options",
      let argv =
        [
          "agents"; "--remote"; "ws://127.0.0.1:4500";
          "--remote-auth-token-env"; "CODEX_REMOTE_AUTH_TOKEN"; "--cd";
          "/workspace"; "--no-alt-screen";
        ]
      in
      path argv = [ "codex"; "agents" ]
      && one argv "remote" = Some "ws://127.0.0.1:4500"
      && one argv "remote_auth_token_env" = Some "CODEX_REMOTE_AUTH_TOKEN"
      && one argv "cwd" = Some "/workspace"
      && flag argv "no_alt_screen" );
    ( "reject_remote_mode_for_non_interactive_subcommands",
      (match
         D.reject_remote_mode ~remote:(Some "127.0.0.1:4500")
           ~remote_auth_token_env:false ~subcommand:"exec"
       with
      | Stdlib.Error msg -> contains msg "only supported for interactive TUI commands"
      | Stdlib.Ok () -> false)
      && guard_error_contains [ "--remote"; "127.0.0.1:4500"; "exec"; "hi" ]
           "only supported for interactive TUI commands" );
    ( "reject_remote_auth_token_env_for_non_interactive_subcommands",
      (match
         D.reject_remote_mode ~remote:None ~remote_auth_token_env:true
           ~subcommand:"exec"
       with
      | Stdlib.Error msg -> contains msg "only supported for interactive TUI commands"
      | Stdlib.Ok () -> false)
      && guard_error_contains
           [ "--remote-auth-token-env"; "CODEX_REMOTE_AUTH_TOKEN"; "exec";
             "hi" ]
           "only supported for interactive TUI commands" );
    ( "reject_remote_auth_token_env_for_app_server_generate_internal_json_schema",
      match
        D.reject_remote_mode_for_app_server_subcommand ~remote:None
          ~remote_auth_token_env:true D.As_generate_internal_json_schema
      with
      | Stdlib.Error msg -> contains msg "generate-internal-json-schema"
      | Stdlib.Ok () -> false );
    (* ---- app-server transport / auth parse (15) ---- *)
    ( "app_server_grpc_code_mode_host_url_parses_independently_of_listen_transport",
      one
        [
          "app-server"; "--code-mode-host"; "https://example.test";
          "--listen"; "ws://127.0.0.1:4500";
        ]
        "code_mode_host"
      = Some "https://example.test"
      && one
           [
             "app-server"; "--code-mode-host"; "https://example.test";
             "--listen"; "ws://127.0.0.1:4500";
           ]
           "listen"
         = Some "ws://127.0.0.1:4500" );
    ( "app_server_rejects_invalid_code_mode_host_urls",
      List.for_all
        (fun endpoint ->
          let argv = [ "app-server"; "--code-mode-host"; endpoint ] in
          is_error argv
          && (not (error_contains argv "alice"))
          && not (error_contains argv "secret"))
        [
          "ftp://127.0.0.1:8765";
          "ws://";
          "ws://127.0.0.1:8765";
          "wss://example.test/code-mode";
          "ws://alice:secret@example.test/code-mode";
          "wss://alice:secret@example.test/code-mode";
          "wss://example.test/code-mode#fragment";
          "http://";
          "https://example.test/#fragment";
          "https://example.test/code-mode";
          "http://alice:secret@example.test";
          "https://alice:secret@example.test";
          "http://example.test/?token=<redacted>";
        ]
      (* negative neighbour: bare https host parses *)
      && parsed [ "app-server"; "--code-mode-host"; "https://example.test" ]
         <> None );
    ( "app_server_listen_websocket_url_parses",
      one [ "app-server"; "--listen"; "ws://127.0.0.1:4500" ] "listen"
      = Some "ws://127.0.0.1:4500" );
    ( "app_server_listen_stdio_url_parses",
      one [ "app-server"; "--listen"; "stdio://" ] "listen"
      = Some "stdio://" );
    ( "app_server_stdio_flag_parses",
      flag [ "app-server"; "--stdio" ] "stdio" );
    ( "app_server_stdio_flag_conflicts_with_listen",
      is_error [ "app-server"; "--stdio"; "--listen"; "stdio://" ]
      && parsed [ "app-server"; "--stdio" ] <> None );
    ( "app_server_listen_unix_socket_url_parses",
      one [ "app-server"; "--listen"; "unix://" ] "listen" = Some "unix://" );
    ( "app_server_listen_unix_socket_path_parses",
      one [ "app-server"; "--listen"; "unix:///tmp/codex.sock" ] "listen"
      = Some "unix:///tmp/codex.sock" );
    ( "app_server_listen_off_parses",
      one [ "app-server"; "--listen"; "off" ] "listen" = Some "off" );
    ( "app_server_listen_invalid_url_fails_to_parse",
      is_error [ "app-server"; "--listen"; "http://foo" ]
      && parsed [ "app-server"; "--listen"; "off" ] <> None );
    ( "app_server_proxy_subcommand_parses",
      path [ "app-server"; "proxy" ] = [ "codex"; "app-server"; "proxy" ]
      && one [ "app-server"; "proxy" ] "socket_path" = None );
    ( "app_server_daemon_subcommands_parse",
      List.for_all
        (fun (argv, expected_path) -> path argv = expected_path)
        [
          ( [ "app-server"; "daemon"; "bootstrap"; "--remote-control" ],
            [ "codex"; "app-server"; "daemon"; "bootstrap" ] );
          ( [ "app-server"; "daemon"; "start" ],
            [ "codex"; "app-server"; "daemon"; "start" ] );
          ( [ "app-server"; "daemon"; "restart" ],
            [ "codex"; "app-server"; "daemon"; "restart" ] );
          ( [ "app-server"; "daemon"; "enable-remote-control" ],
            [ "codex"; "app-server"; "daemon"; "enable-remote-control" ] );
          ( [ "app-server"; "daemon"; "disable-remote-control" ],
            [ "codex"; "app-server"; "daemon"; "disable-remote-control" ] );
          ( [ "app-server"; "daemon"; "stop" ],
            [ "codex"; "app-server"; "daemon"; "stop" ] );
          ( [ "app-server"; "daemon"; "version" ],
            [ "codex"; "app-server"; "daemon"; "version" ] );
        ]
      && flag
           [ "app-server"; "daemon"; "bootstrap"; "--remote-control" ]
           "remote_control" );
    ( "app_server_proxy_sock_path_parses",
      path [ "app-server"; "proxy"; "--sock"; "codex.sock" ]
      = [ "codex"; "app-server"; "proxy" ]
      &&
      match one [ "app-server"; "proxy"; "--sock"; "codex.sock" ] "socket_path" with
      | Some resolved ->
          (* AbsolutePathBuf::relative_to_current_dir *)
          String.length resolved > String.length "codex.sock"
          && String.sub resolved
               (String.length resolved - String.length "/codex.sock")
               (String.length "/codex.sock")
             = "/codex.sock"
      | None -> false );
    ( "reject_remote_auth_token_env_for_app_server_proxy",
      match
        D.reject_remote_mode_for_app_server_subcommand ~remote:None
          ~remote_auth_token_env:true D.As_proxy
      with
      | Stdlib.Error msg -> contains msg "app-server proxy"
      | Stdlib.Ok () -> false );
    ( "reject_remote_auth_token_env_for_app_server_version",
      match
        D.reject_remote_mode_for_app_server_subcommand ~remote:None
          ~remote_auth_token_env:true D.As_daemon_version
      with
      | Stdlib.Error msg -> contains msg "app-server daemon version"
      | Stdlib.Ok () -> false );
    ( "app_server_capability_token_flags_parse",
      one
        [
          "app-server"; "--ws-auth"; "capability-token"; "--ws-token-file";
          "/tmp/codex-token";
        ]
        "ws_auth"
      = Some "capability-token"
      && one
           [
             "app-server"; "--ws-auth"; "capability-token"; "--ws-token-file";
             "/tmp/codex-token";
           ]
           "ws_token_file"
         = Some "/tmp/codex-token" );
    ( "app_server_signed_bearer_flags_parse",
      let argv =
        [
          "app-server"; "--ws-auth"; "signed-bearer-token";
          "--ws-shared-secret-file"; "/tmp/codex-secret"; "--ws-issuer";
          "issuer"; "--ws-audience"; "audience";
          "--ws-max-clock-skew-seconds"; "9";
        ]
      in
      one argv "ws_auth" = Some "signed-bearer-token"
      && one argv "ws_shared_secret_file" = Some "/tmp/codex-secret"
      && one argv "ws_issuer" = Some "issuer"
      && one argv "ws_audience" = Some "audience"
      && one argv "ws_max_clock_skew_seconds" = Some "9" );
    ( "app_server_rejects_removed_insecure_non_loopback_flag",
      is_error [ "app-server"; "--allow-unauthenticated-non-loopback-ws" ]
      && parsed [ "app-server" ] <> None );
    (* ---- features (11) ---- *)
    ( "features_enable_parses_feature_name",
      path [ "features"; "enable"; "unified_exec" ]
      = [ "codex"; "features"; "enable" ]
      && pos [ "features"; "enable"; "unified_exec" ] "feature"
         = Some "unified_exec" );
    ( "features_disable_parses_feature_name",
      path [ "features"; "disable"; "shell_tool" ]
      = [ "codex"; "features"; "disable" ]
      && pos [ "features"; "disable"; "shell_tool" ] "feature"
         = Some "shell_tool" );
    ( "feature_toggles_known_features_generate_overrides",
      feature_overrides [ "web_search_request" ] [ "unified_exec" ]
      = Stdlib.Ok
          [
            "features.web_search_request=true";
            "features.unified_exec=false";
          ] );
    ( "feature_toggles_accept_legacy_linux_sandbox_flag",
      feature_overrides [ "use_linux_sandbox_bwrap" ] []
      = Stdlib.Ok [ "features.use_linux_sandbox_bwrap=true" ] );
    ( "feature_toggles_accept_removed_image_detail_original_flag",
      feature_overrides [ "image_detail_original" ] []
      = Stdlib.Ok [ "features.image_detail_original=true" ] );
    ( "feature_toggles_accept_removed_enable_fanout_flag",
      feature_overrides [ "enable_fanout" ] []
      = Stdlib.Ok [ "features.enable_fanout=true" ] );
    ( "feature_toggles_accept_removed_item_ids_flag",
      feature_overrides [ "item_ids" ] []
      = Stdlib.Ok [ "features.item_ids=true" ] );
    ( "feature_toggles_unknown_feature_errors",
      feature_overrides [ "does_not_exist" ] []
      = Stdlib.Error "Unknown feature flag: does_not_exist" );
    ( "strict_config_with_unknown_enable_errors",
      flag [ "--strict-config"; "--enable"; "does_not_exist" ] "strict_config"
      && guard_error_contains
           [ "--strict-config"; "--enable"; "does_not_exist"; "exec"; "hi" ]
           "Unknown feature flag: does_not_exist" );
    ( "strict_config_with_unknown_disable_errors",
      flag [ "--strict-config"; "--disable"; "does_not_exist" ] "strict_config"
      && guard_error_contains
           [ "--strict-config"; "--disable"; "does_not_exist"; "exec"; "hi" ]
           "Unknown feature flag: does_not_exist" );
    ( "strict_config_with_compound_enable_errors",
      flag
        [ "--strict-config"; "--enable"; "multi_agent_v2.subagent_usage_hint_text" ]
        "strict_config"
      && guard_error_contains
           [
             "--strict-config"; "--enable";
             "multi_agent_v2.subagent_usage_hint_text"; "exec"; "hi";
           ]
           "Unknown feature flag: multi_agent_v2.subagent_usage_hint_text" );
  ]
