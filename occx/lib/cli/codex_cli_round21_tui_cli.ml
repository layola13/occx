(* Cli round-21 tui/src/cli.rs body semantics (2026-12-23,
   no-network/no-debug; hard rule to 2026-12-24 07:36 CST).

   Upstream source: codex-rs/tui/src/cli.rs (175 lines,
   baseline 52baeae), the last flattened flag-definition
   source whose body was only transcribed at the flag
   surface (codex_cli_spec.tui_args) through round 20.
   This module transcribes the whole file as data +
   decision functions: the Cli field inventory in
   declaration order (14 clap(skip) internal controls vs
   8 visible/flattened fields), InitialApprovalPreset,
   the Deref/DerefMut chain Cli -> TuiSharedCliOptions
   -> SharedCliOptions, the Args/FromArgMatches wrapper
   semantics, and mark_tui_args (the two mut_arg
   conflict/help overrides applied on both augment
   paths).  The TUI rendering/session bodies that
   consume Cli stay the tui track's; SharedCliOptions /
   CloudOptions field bodies are round-20 utils/cli.

   Reuse: ococ lib/cli.ml / lib/completions.ml checked
   -- opencode TUI flag names/semantics, nothing
   carried verbatim per lion criterion; no link to
   ocaml_opencode_lib (copy-style reuse only).
   In-library reuse: Codex_cli_spec.tui_args (visible
   flag surface), Codex_cli_round20_utils_cli (shared
   options merge).  New-write share: 100% (field table
   and wording are upstream data copied 1:1). *)

(* ---- InitialApprovalPreset (cli.rs:8-13) ---- *)

(* "Permission preset and its precedence for the initial
   thread."  config is a CliConfigOverrides (utils/cli,
   round-20); overrides_root_permissions records whether
   the preset wins over root-level permission flags. *)
type tui_initial_approval_preset = {
  tui_preset_config_overrides : string list;
  (* raw -c key=value entries, argv order *)
  tui_preset_overrides_root_permissions : bool;
}

(* ---- Cli field inventory (cli.rs:15-103) ---- *)

type tui_field_visibility =
  | Tui_skip (* #[clap(skip)]: internal control, no flag *)
  | Tui_visible (* user-facing arg on the base command *)
  | Tui_flatten (* #[clap(flatten)] group *)

type tui_cli_field = {
  tui_field_name : string;
  tui_field_type : string;
  tui_field_visibility : tui_field_visibility;
  tui_field_doc : string; (* doc comment, verbatim *)
  tui_field_clap : string; (* attribute shape *)
}

let tui_field name ty vis doc clap =
  {
    tui_field_name = name;
    tui_field_type = ty;
    tui_field_visibility = vis;
    tui_field_doc = doc;
    tui_field_clap = clap;
  }

(* Declaration order is help/parse order for the visible
   fields; skip fields keep their positions because the
   wrapper subcommands (resume/fork/agents) set them by
   name after parsing.  #[command(version)] on Cli. *)
let tui_cli_command_attrs = [ "Parser"; "Clone"; "Debug"; "command(version)" ]

let tui_cli_fields =
  [
    tui_field "daemon_cli_executable" "Option<AbsolutePathBuf>" Tui_skip
      "Internal: launching CLI that handles daemon updates after the TUI \
       exits."
      "clap(skip)";
    tui_field "terminal_resume" "Option<terminal_resume::Launch>" Tui_skip
      "pub(crate); no doc comment" "clap(skip)";
    tui_field "prompt" "Option<String>" Tui_visible
      "Optional user prompt to start the session."
      "arg(value_name = \"PROMPT\", value_hint = ValueHint::Other)";
    tui_field "strict_config" "bool" Tui_visible
      "Error out when config.toml contains fields that are not recognized \
       by this version of Codex."
      "arg(long = \"strict-config\", default_value_t = false)";
    tui_field "resume_picker" "bool" Tui_skip
      "Internal controls set by the top-level `codex resume` subcommand. \
       These are not exposed as user flags on the base `codex` command."
      "clap(skip)";
    tui_field "resume_last" "bool" Tui_skip
      "Internal controls set by the top-level `codex resume` subcommand."
      "clap(skip)";
    tui_field "resume_session_id" "Option<String>" Tui_skip
      "Internal: resume a specific recorded session by id (UUID). Set by \
       the top-level `codex resume <SESSION_ID>` wrapper; not exposed as \
       a public flag."
      "clap(skip)";
    tui_field "initial_approval_preset" "Option<InitialApprovalPreset>"
      Tui_skip
      "Launch overrides including the approval preset, scoped to the \
       initial thread."
      "clap(skip)";
    tui_field "resume_show_all" "bool" Tui_skip
      "Internal: show all sessions (disables cwd filtering and shows CWD \
       column)."
      "clap(skip)";
    tui_field "resume_include_non_interactive" "bool" Tui_skip
      "Internal: include non-interactive sessions in resume listings."
      "clap(skip)";
    tui_field "agents_overview" "bool" Tui_skip
      "Internal: open the agents overview instead of starting a thread."
      "clap(skip)";
    tui_field "fork_picker" "bool" Tui_skip
      "Internal controls set by the top-level `codex fork` subcommand. \
       These are not exposed as user flags on the base `codex` command."
      "clap(skip)";
    tui_field "fork_last" "bool" Tui_skip
      "Internal controls set by the top-level `codex fork` subcommand."
      "clap(skip)";
    tui_field "fork_session_id" "Option<String>" Tui_skip
      "Internal: fork a specific recorded session by id (UUID). Set by \
       the top-level `codex fork <SESSION_ID>` wrapper; not exposed as a \
       public flag."
      "clap(skip)";
    tui_field "fork_show_all" "bool" Tui_skip
      "Internal: show all sessions (disables cwd filtering and shows CWD \
       column)."
      "clap(skip)";
    tui_field "cloud" "codex_utils_cli::CloudOptions" Tui_flatten
      "no doc comment" "clap(flatten)";
    tui_field "shared" "TuiSharedCliOptions" Tui_flatten "no doc comment"
      "clap(flatten)";
    tui_field "approval_policy" "Option<ApprovalModeCliArg>" Tui_visible
      "Configure when the model requires human approval before executing \
       a command."
      "arg(long = \"ask-for-approval\", short = 'a')";
    tui_field "web_search" "bool" Tui_visible
      "Enable live web search. When enabled, the native Responses \
       `web_search` tool is available to the model (no per-call \
       approval)."
      "arg(long = \"search\", default_value_t = false)";
    tui_field "no_alt_screen" "bool" Tui_visible
      "Disable alternate screen mode\n\nRuns the TUI in inline mode, \
       preserving terminal scrollback history."
      "arg(long = \"no-alt-screen\", default_value_t = false)";
    tui_field "no_daemon" "bool" Tui_visible
      "Run without the shared background server, even if it is already \
       running."
      "arg(long)";
    tui_field "config_overrides" "CliConfigOverrides" Tui_skip
      "no doc comment" "clap(skip)";
  ]

let tui_cli_field_count = List.length tui_cli_fields

let tui_fields_with vis =
  List.filter (fun f -> f.tui_field_visibility = vis) tui_cli_fields

let tui_skip_field_names =
  List.map (fun f -> f.tui_field_name) (tui_fields_with Tui_skip)

let tui_visible_field_names =
  List.map (fun f -> f.tui_field_name) (tui_fields_with Tui_visible)

let tui_flatten_field_names =
  List.map (fun f -> f.tui_field_name) (tui_fields_with Tui_flatten)

(* Internal-control groups, in upstream comment order:
   resume controls, then fork controls; agents_overview
   sits inside the resume block upstream. *)
let tui_resume_control_names =
  [
    "resume_picker";
    "resume_last";
    "resume_session_id";
    "initial_approval_preset";
    "resume_show_all";
    "resume_include_non_interactive";
    "agents_overview";
  ]

let tui_fork_control_names =
  [ "fork_picker"; "fork_last"; "fork_session_id"; "fork_show_all" ]

(* ---- Cli value + defaults ---- *)

(* Skip fields take Default::default() under clap(skip):
   None for options, false for bools, empty overrides.
   Visible bools default false (default_value_t = false
   where stated; no_daemon is a plain flag). *)
type tui_cli = {
  tui_daemon_cli_executable : string option;
  tui_terminal_resume : string option; (* opaque Launch *)
  tui_prompt : string option;
  tui_strict_config : bool;
  tui_resume_picker : bool;
  tui_resume_last : bool;
  tui_resume_session_id : string option;
  tui_initial_approval_preset : tui_initial_approval_preset option;
  tui_resume_show_all : bool;
  tui_resume_include_non_interactive : bool;
  tui_agents_overview : bool;
  tui_fork_picker : bool;
  tui_fork_last : bool;
  tui_fork_session_id : string option;
  tui_fork_show_all : bool;
  tui_approval_policy : string option;
  (* ApprovalModeCliArg spelling, utils/cli round-20 *)
  tui_web_search : bool;
  tui_no_alt_screen : bool;
  tui_no_daemon : bool;
  tui_config_overrides : string list;
}

let tui_cli_default =
  {
    tui_daemon_cli_executable = None;
    tui_terminal_resume = None;
    tui_prompt = None;
    tui_strict_config = false;
    tui_resume_picker = false;
    tui_resume_last = false;
    tui_resume_session_id = None;
    tui_initial_approval_preset = None;
    tui_resume_show_all = false;
    tui_resume_include_non_interactive = false;
    tui_agents_overview = false;
    tui_fork_picker = false;
    tui_fork_last = false;
    tui_fork_session_id = None;
    tui_fork_show_all = false;
    tui_approval_policy = None;
    tui_web_search = false;
    tui_no_alt_screen = false;
    tui_no_daemon = false;
    tui_config_overrides = [];
  }

(* Which internal entry the wrapper selected.  Upstream
   dispatch (cli/src/main.rs, rounds 3/13) sets exactly
   one group; the classification order here mirrors the
   field blocks: agents overview, fork, resume, plain.
   This is a projection of the skip fields, not a new
   upstream enum. *)
type tui_entry_mode =
  | Tui_plain
  | Tui_resume_picker
  | Tui_resume_last
  | Tui_resume_session of string
  | Tui_agents_overview
  | Tui_fork_picker
  | Tui_fork_last
  | Tui_fork_session of string

let tui_entry_mode cli =
  if cli.tui_agents_overview then Tui_agents_overview
  else if cli.tui_fork_picker then Tui_fork_picker
  else if cli.tui_fork_last then Tui_fork_last
  else
    match cli.tui_fork_session_id with
    | Some id -> Tui_fork_session id
    | None ->
        if cli.tui_resume_picker then Tui_resume_picker
        else if cli.tui_resume_last then Tui_resume_last
        else
          match cli.tui_resume_session_id with
          | Some id -> Tui_resume_session id
          | None -> Tui_plain

let tui_entry_mode_name = function
  | Tui_plain -> "plain"
  | Tui_resume_picker -> "resume_picker"
  | Tui_resume_last -> "resume_last"
  | Tui_resume_session _ -> "resume_session"
  | Tui_agents_overview -> "agents_overview"
  | Tui_fork_picker -> "fork_picker"
  | Tui_fork_last -> "fork_last"
  | Tui_fork_session _ -> "fork_session"

(* ---- Deref chain + wrapper (cli.rs:105-160) ---- *)

(* impl Deref for Cli { Target = SharedCliOptions }
   derefs through shared.0; DerefMut likewise.
   TuiSharedCliOptions(SharedCliOptions) is a tuple
   wrapper with into_inner, its own Deref/DerefMut to
   SharedCliOptions, and manual Args/FromArgMatches:
     augment_args          = mark_tui_args(Shared::augment_args)
     augment_args_for_update
                           = mark_tui_args(Shared::augment_args_for_update)
     from_arg_matches      = Shared::from_arg_matches.map(Self)
     update_from_arg_matches = self.0.update_from_arg_matches
   Both augment paths apply mark_tui_args, so the
   conflict/help overrides hold for parse and update. *)
let tui_deref_chain =
  [
    ("Cli", "SharedCliOptions", "deref via &self.shared.0");
    ("Cli", "SharedCliOptions", "deref_mut via &mut self.shared.0");
    ("TuiSharedCliOptions", "SharedCliOptions", "deref via &self.0");
    ("TuiSharedCliOptions", "SharedCliOptions", "deref_mut via &mut self.0");
  ]

let tui_wrapper_impls =
  [
    ("into_inner", "TuiSharedCliOptions -> SharedCliOptions (self.0)");
    ("augment_args", "mark_tui_args(SharedCliOptions::augment_args(cmd))");
    ( "augment_args_for_update",
      "mark_tui_args(SharedCliOptions::augment_args_for_update(cmd))" );
    ( "from_arg_matches",
      "SharedCliOptions::from_arg_matches(matches).map(Self)" );
    ( "update_from_arg_matches",
      "self.0.update_from_arg_matches(matches)" );
  ]

(* ---- mark_tui_args (cli.rs:162-175) ---- *)

type tui_marked_arg = {
  tui_marked_id : string;
  tui_marked_conflicts_with : string;
  tui_marked_help_override : string option;
}

(* mut_arg order is upstream order: the bypass flag
   first, then auto_review with its TUI-specific help
   (replacing the shared-options help; note the
   `codex agents` sentence). *)
let tui_marked_args =
  [
    {
      tui_marked_id = "dangerously_bypass_approvals_and_sandbox";
      tui_marked_conflicts_with = "approval_policy";
      tui_marked_help_override = None;
    };
    {
      tui_marked_id = "auto_review";
      tui_marked_conflicts_with = "approval_policy";
      tui_marked_help_override =
        Some
          "Route approval requests through automatic review using the \
           workspace-write sandbox. Applies to the initial conversation \
           only. With `codex agents`, applies throughout the session.";
    };
  ]

(* Conflict predicate the clap engine enforces from
   mark_tui_args: -a/--ask-for-approval together with
   either marked shared flag is a clap conflict error
   (exit 2, stderr; rendering is codex_clap's).  The two
   marked flags do not conflict with each other here. *)
let tui_approval_conflict ~approval_policy_present
    ~dangerously_bypass_present ~auto_review_present =
  if not approval_policy_present then None
  else if dangerously_bypass_present then
    Some "dangerously_bypass_approvals_and_sandbox"
  else if auto_review_present then Some "auto_review"
  else None

let tui21_goldens_check () =
  [
    ("22 Cli fields", tui_cli_field_count = 22);
    ("14 skip fields", List.length tui_skip_field_names = 14);
    ("6 visible fields", List.length tui_visible_field_names = 6);
    ("2 flatten fields", tui_flatten_field_names = [ "cloud"; "shared" ]);
    ( "visible order",
      tui_visible_field_names
      = [
          "prompt";
          "strict_config";
          "approval_policy";
          "web_search";
          "no_alt_screen";
          "no_daemon";
        ] );
    ("default entry is plain", tui_entry_mode tui_cli_default = Tui_plain);
    ( "agents overview wins classification",
      tui_entry_mode { tui_cli_default with tui_agents_overview = true }
      = Tui_agents_overview );
    ( "bypass conflicts with approval policy",
      tui_approval_conflict ~approval_policy_present:true
        ~dangerously_bypass_present:true ~auto_review_present:true
      = Some "dangerously_bypass_approvals_and_sandbox" );
    ( "no approval policy, no conflict",
      tui_approval_conflict ~approval_policy_present:false
        ~dangerously_bypass_present:true ~auto_review_present:true
      = None );
    ("2 marked args", List.length tui_marked_args = 2);
    ("4 deref impls", List.length tui_deref_chain = 4);
    ("5 wrapper impls", List.length tui_wrapper_impls = 5);
  ]
