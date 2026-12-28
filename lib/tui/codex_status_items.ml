(* Status-line item table transcribed from upstream
   codex-rs/tui/src/bottom_pane/status_line_setup.rs
   StatusLineItem (machine-extracted, declaration order).
   Default items when unset (config/src/types.rs):
   model-with-reasoning, current-dir, thread-name. *)

type item = {
  variant : string;
  id : string; (* canonical config id *)
  aliases : string list;
  description : string;
}

let all : item list =
  [
  { variant = "ModelName"; id = "model"; aliases = ["model-name"]; description = "Current model name" };
  { variant = "ModelWithReasoning"; id = "model-with-reasoning"; aliases = []; description = "Current model name with reasoning level" };
  { variant = "Reasoning"; id = "reasoning"; aliases = []; description = "Current reasoning level" };
  { variant = "CurrentDir"; id = "current-dir"; aliases = []; description = "Current working directory" };
  { variant = "ProjectRoot"; id = "project-name"; aliases = ["project"; "project-root"]; description = "Project name (omitted when unavailable)" };
  { variant = "Hostname"; id = "hostname"; aliases = []; description = "Current machine hostname (omitted when unavailable)" };
  { variant = "GitBranch"; id = "git-branch"; aliases = []; description = "Current Git branch (omitted when unavailable)" };
  { variant = "PullRequestNumber"; id = "pull-request-number"; aliases = []; description = "Open pull request number for the current branch (omitted when unavailable)" };
  { variant = "BranchChanges"; id = "branch-changes"; aliases = []; description = "Committed branch changes against the default branch (omitted when unavailable)" };
  { variant = "Status"; id = "run-state"; aliases = ["status"]; description = "Compact session run-state text (Ready, Working, Thinking)" };
  { variant = "Permissions"; id = "permissions"; aliases = []; description = "Active permission profile or sandbox mode" };
  { variant = "ApprovalMode"; id = "approval-mode"; aliases = ["approval"]; description = "Active command approval mode" };
  { variant = "ContextRemaining"; id = "context-remaining"; aliases = []; description = "Percentage of context window remaining (omitted when unknown)" };
  { variant = "ContextUsed"; id = "context-used"; aliases = ["context-usage"]; description = "Percentage of context window used (omitted when unknown)" };
  { variant = "FiveHourLimit"; id = "five-hour-limit"; aliases = []; description = "Remaining usage on the primary usage limit (omitted when unavailable)" };
  { variant = "WeeklyLimit"; id = "weekly-limit"; aliases = []; description = "Remaining usage on the secondary usage limit (omitted when unavailable)" };
  { variant = "CodexVersion"; id = "codex-version"; aliases = []; description = "Codex application version" };
  { variant = "ContextWindowSize"; id = "context-window-size"; aliases = []; description = "Total context window size in tokens (omitted when unknown)" };
  { variant = "UsedTokens"; id = "used-tokens"; aliases = []; description = "Total tokens used in session (omitted when zero)" };
  { variant = "TotalInputTokens"; id = "total-input-tokens"; aliases = []; description = "Total input tokens used in session" };
  { variant = "TotalOutputTokens"; id = "total-output-tokens"; aliases = []; description = "Total output tokens used in session" };
  { variant = "ThreadCredits"; id = "thread-credits"; aliases = []; description = "Estimated current-thread credits (Enterprise workspaces only; omitted when unavailable)" };
  { variant = "EstimatedThreadCost"; id = "estimated-thread-cost"; aliases = []; description = "Estimated current-thread cost in USD (Enterprise workspaces only; omitted when unavailable)" };
  { variant = "SessionId"; id = "thread-id"; aliases = ["session-id"]; description = "Current thread identifier (omitted until thread starts)" };
  { variant = "FastMode"; id = "fast-mode"; aliases = []; description = "Effective processing tier for the current model" };
  { variant = "Daybreak"; id = "daybreak"; aliases = []; description = "Whether Daybreak is enabled for this thread" };
  { variant = "RawOutput"; id = "raw-output"; aliases = []; description = "Whether raw scrollback mode is active" };
  { variant = "ThreadName"; id = "thread-name"; aliases = []; description = "Current thread name (omitted when unnamed)" };
  { variant = "ThreadTitle"; id = "thread-title"; aliases = []; description = "Current thread title, or thread identifier when unnamed" };
  { variant = "WorkspaceHeadline"; id = "workspace-headline"; aliases = []; description = "Workspace notification headline (Enterprise workspaces only; omitted when unavailable)" };
  { variant = "TaskProgress"; id = "task-progress"; aliases = []; description = "Latest task progress from update_plan (omitted until available)" };
  { variant = "Profile"; id = "profile"; aliases = []; description = "Config profile selected with --profile (omitted when unset)" };
  { variant = "Provider"; id = "provider"; aliases = ["model-provider"]; description = "Model provider for the active thread" };
  ]

let default_ids = [ "model-with-reasoning"; "current-dir"; "thread-name" ]

let of_id id =
  List.find_opt (fun i -> i.id = id || List.mem id i.aliases) all

(* Configured ids resolve through aliases to the
   canonical id, keep their first configured position,
   drop duplicates and unknown ids (status_line_setup
   picker_items enabled order). *)
let canonical_enabled_ids configured =
  let rec go seen = function
    | [] -> []
    | id :: rest -> (
        match of_id id with
        | Some item when not (List.mem item.id seen) ->
            item.id :: go (item.id :: seen) rest
        | _ -> go seen rest)
  in
  go [] configured
