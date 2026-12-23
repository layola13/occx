(* Public entry point of the occx CLI parsing layer (OCCX-010/011/015).

   Aligns with the existing skeleton command table in
   occx/lib/codex_cli.ml (same 28 commands, order, alias, hidden
   flags); the coordinator wires this parser into occx/bin.  Version
   string is supplied by the caller (occx/lib/codex_version.ml owns
   the baseline identity), so this library stays dependency-free. *)

module Clap = Codex_clap
module Spec = Codex_cli_spec
module Exec_events = Codex_exec_events
module Completion = Codex_completion
module Arg0 = Codex_arg0
module Exec_logic = Codex_exec_logic
module Doctor = Codex_doctor
module Cli_logic = Codex_cli_logic
module Feedback_bundle = Codex_cli_feedback_bundle
module Bundle_update = Codex_cli_bundle_update
module Live_exec = Codex_cli_live_exec
module Live_bodies = Codex_cli_live_bodies
module Live_primitives = Codex_cli_live_primitives
module Longtail = Codex_cli_longtail
module Round12 = Codex_cli_round12
module Round13 = Codex_cli_round13
module Round14 = Codex_cli_round14
module Round15 = Codex_cli_round15
module Round16 = Codex_cli_round16
module Round17 = Codex_cli_round17
module Round18 = Codex_cli_round18
module Round19 = Codex_cli_round19
module Round20 = Codex_cli_round20
module Round21 = Codex_cli_round21
module Dispatch = Codex_cli_dispatch

type outcome = Codex_clap.outcome =
  | Parsed of Codex_clap.matches
  | Help of string
  | Version
  | Error of string

let exit_code = Codex_clap.exit_code

(* Parse argv without argv[0]. *)
let parse argv = Codex_clap.parse Codex_cli_spec.root argv

let help_text ?width ?long path =
  match Codex_cli_spec.find_command_path path with
  | Some cmd -> Some (Codex_clap.render_help ?width ?long cmd)
  | None -> None

(* ---- typed view of `codex exec ...` (exec/src/cli.rs Cli) ---- *)

type exec_options = {
  prompt : string option;
  subcommand : string option; (* "resume" | "fork" | "review" *)
  session_id : string option;
  last : bool;
  all : bool;
  json : bool;
  output_schema : string option;
  output_last_message : string option;
  ephemeral : bool;
  ignore_user_config : bool;
  ignore_rules : bool;
  skip_git_repo_check : bool;
  strict_config : bool;
  trust : bool;
  color : string; (* Color::Auto default *)
  model : string option;
  sandbox_mode : string option;
  approve_for_me : bool;
  dangerously_bypass_approvals_and_sandbox : bool;
  cwd : string option;
  add_dir : string list;
  images : string list;
  config_overrides : string list; (* raw -c key=value, argv order *)
  enable : string list;
  disable : string list;
  remote : string option;
  ephemeral_explicit : bool;
  (* second pass: remaining exec/src/cli.rs + launch_flags +
     conversation_options surface *)
  remote_auth_token_env : string option;
  cloud : bool;
  cloud_env : string option;
  web_search : string option;
  approvals_reviewer : string option;
  read_memories : bool;
  no_read_memories : bool;
  service_tier : string option;
  subagents : bool;
  no_subagents : bool;
  reasoning_summary : string option;
  verbosity : string option;
  effort : string option;
  thread_source : string option;
  cyber_access_program : string option;
  oss : bool;
  oss_provider : string option;
  profile : string option;
  approval_policy : string option;
  bypass_hook_trust : bool;
  worktree : bool;
  uncommitted : bool;
  base : string option;
  commit : string option;
  commit_title : string option;
}

let exec_options_of_matches (m : Codex_clap.matches) =
  let open Codex_clap in
  let subcommand =
    match m.command_path with
    | [ "codex"; "exec"; sub ] -> Some sub
    | _ -> None
  in
  let last = get_flag m "last" in
  (* exec/src/cli.rs ResumeArgs::from: with --last and no explicit
     prompt, the SESSION_ID positional is reinterpreted as the prompt. *)
  let session_id, prompt =
    let sid = get_positional m "session_id" in
    let prompt = get_positional m "prompt" in
    if subcommand = Some "resume" && last && prompt = None then (None, sid)
    else (sid, prompt)
  in
  {
    prompt;
    subcommand;
    session_id;
    last;
    all = get_flag m "all";
    json = get_flag m "json";
    output_schema = get_one m "output_schema";
    output_last_message = get_one m "last_message_file";
    ephemeral = get_flag m "ephemeral";
    ignore_user_config = get_flag m "ignore_user_config";
    ignore_rules = get_flag m "ignore_rules";
    skip_git_repo_check = get_flag m "skip_git_repo_check";
    strict_config = get_flag m "strict_config";
    trust = get_flag m "trust";
    color = Option.value (get_one m "color") ~default:"auto";
    model = get_one m "model";
    sandbox_mode = get_one m "sandbox_mode";
    approve_for_me = get_flag m "auto_review";
    dangerously_bypass_approvals_and_sandbox =
      get_flag m "dangerously_bypass_approvals_and_sandbox";
    cwd = get_one m "cwd";
    add_dir = get_all m "add_dir";
    images = get_all m "images";
    config_overrides = get_all m "raw_overrides";
    enable = get_all m "enable";
    disable = get_all m "disable";
    remote = get_one m "exec_remote";
    ephemeral_explicit = present m "ephemeral";
    remote_auth_token_env = get_one m "exec_remote_auth_token_env";
    cloud = get_flag m "cloud";
    cloud_env = get_one m "cloud_env";
    web_search = get_one m "web_search";
    approvals_reviewer = get_one m "approvals_reviewer";
    read_memories = get_flag m "read_memories";
    no_read_memories = get_flag m "no_read_memories";
    service_tier = get_one m "service_tier";
    subagents = get_flag m "subagents";
    no_subagents = get_flag m "no_subagents";
    reasoning_summary = get_one m "reasoning_summary";
    verbosity = get_one m "verbosity";
    effort = get_one m "effort";
    thread_source = get_one m "thread_source";
    cyber_access_program = get_one m "cyber_access_program";
    oss = get_flag m "oss";
    oss_provider = get_one m "oss_provider";
    profile = get_one m "config_profile_v2";
    approval_policy = get_one m "approval_policy";
    bypass_hook_trust = get_flag m "bypass_hook_trust";
    worktree = get_flag m "worktree";
    uncommitted = get_flag m "uncommitted";
    base = get_one m "base";
    commit = get_one m "commit";
    commit_title = get_one m "commit_title";
  }
