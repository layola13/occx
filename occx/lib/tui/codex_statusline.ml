(* Status line + terminal title item rendering.
   Upstream: codex-rs/tui/src/bottom_pane/status_line.rs,
   status_line_setup.rs (33 StatusLineItem in
   Codex_status_items), title_setup.rs (24 TerminalTitleItem,
   kebab-case ids + aliases below), statusline_metrics.rs,
   statusline_provider/, terminal_title.rs
   (MAX_TERMINAL_TITLE_CHARS=240, sanitize).
   ococ reuse: lib/tui_event_loop.ml / lib/mini_live.ml footer
   fields are opencode surface; item ids/rendering here are
   codex config surface, transcribed.
   Depth pass: git branch/dirty providers + rate-limit
   labels below; PR data arrives from the app layer. *)

type context = {
  model : string option;
  reasoning_effort : string option;
  current_dir : string option;
  project_name : string option;
  hostname : string option;
  git_branch : string option;
  pr_number : int option;
  run_state : string option; (* Ready/Working/Thinking *)
  permissions : string option;
  approval_mode : string option;
  context_remaining_pct : int option;
  context_used_pct : int option;
  five_hour_limit_pct : int option;
  weekly_limit_pct : int option;
  thread_name : string option;
  thread_id : string option;
  version : string option;
  used_tokens : int option;
  session_cost : string option;
}

let empty_context =
  { model = None; reasoning_effort = None; current_dir = None;
    project_name = None; hostname = None; git_branch = None;
    pr_number = None; run_state = None; permissions = None;
    approval_mode = None; context_remaining_pct = None;
    context_used_pct = None; five_hour_limit_pct = None;
    weekly_limit_pct = None; thread_name = None; thread_id = None;
    version = None; used_tokens = None; session_cost = None }

let model_with_reasoning ctx =
  match (ctx.model, ctx.reasoning_effort) with
  | Some m, Some e -> Some (m ^ " " ^ e)
  | Some m, None -> Some m
  | None, _ -> None

(* Render one status-line item id; None = omitted upstream
   ("omitted when unavailable" descriptions). *)
let render_item ctx id =
  match id with
  | "model" | "model-name" -> ctx.model
  | "model-with-reasoning" -> model_with_reasoning ctx
  | "reasoning" -> ctx.reasoning_effort
  | "current-dir" -> ctx.current_dir
  | "project-name" | "project" | "project-root" -> ctx.project_name
  | "hostname" -> ctx.hostname
  | "git-branch" -> ctx.git_branch
  | "pull-request-number" ->
      Option.map (fun n -> "#" ^ string_of_int n) ctx.pr_number
  | "run-state" | "status" -> ctx.run_state
  | "permissions" -> ctx.permissions
  | "approval-mode" | "approval" -> ctx.approval_mode
  | "context-remaining" ->
      Option.map (fun p -> Printf.sprintf "%d%% left" p)
        ctx.context_remaining_pct
  | "context-used" | "context-usage" ->
      Option.map (fun p -> Printf.sprintf "%d%% used" p) ctx.context_used_pct
  | "five-hour-limit" ->
      Option.map (fun p -> Printf.sprintf "5h %d%%" p) ctx.five_hour_limit_pct
  | "weekly-limit" ->
      Option.map (fun p -> Printf.sprintf "weekly %d%%" p) ctx.weekly_limit_pct
  | "thread-name" -> ctx.thread_name
  | "thread-id" | "session-id" -> ctx.thread_id
  | "codex-version" | "version" -> ctx.version
  | "used-tokens" ->
      Option.map Codex_text.format_tokens_compact ctx.used_tokens
  | "session-cost" | "estimated-thread-cost" -> ctx.session_cost
  | _ -> None

(* Default items (config types.rs): model-with-reasoning,
   current-dir, thread-name. Separator " · ". *)
let default_items = [ "model-with-reasoning"; "current-dir"; "thread-name" ]

let render ctx item_ids =
  item_ids
  |> List.filter_map (render_item ctx)
  |> List.filter (fun s -> s <> "")
  |> String.concat " \xc2\xb7 "

(* TerminalTitleItem table (title_setup.rs, declaration
   order, canonical id + aliases). *)
type title_item = { variant : string; id : string; aliases : string list }

let title_items =
  [ { variant = "AppName"; id = "app-name"; aliases = [] };
    { variant = "Project"; id = "project-name"; aliases = [ "project" ] };
    { variant = "CurrentDir"; id = "current-dir"; aliases = [] };
    { variant = "Spinner"; id = "activity"; aliases = [ "spinner" ] };
    { variant = "Status"; id = "run-state"; aliases = [ "status" ] };
    { variant = "ThreadName"; id = "thread-name"; aliases = [] };
    { variant = "Thread"; id = "thread-title"; aliases = [ "thread" ] };
    { variant = "GitBranch"; id = "git-branch"; aliases = [] };
    { variant = "ContextRemaining"; id = "context-remaining"; aliases = [] };
    { variant = "ContextUsed"; id = "context-used";
      aliases = [ "context-usage" ] };
    { variant = "FiveHourLimit"; id = "five-hour-limit"; aliases = [] };
    { variant = "WeeklyLimit"; id = "weekly-limit"; aliases = [] };
    { variant = "CodexVersion"; id = "codex-version"; aliases = [] };
    { variant = "UsedTokens"; id = "used-tokens"; aliases = [] };
    { variant = "TotalInputTokens"; id = "total-input-tokens"; aliases = [] };
    { variant = "TotalOutputTokens"; id = "total-output-tokens";
      aliases = [] };
    { variant = "ThreadCredits"; id = "thread-credits"; aliases = [] };
    { variant = "EstimatedThreadCost"; id = "estimated-thread-cost";
      aliases = [] };
    { variant = "SessionId"; id = "thread-id"; aliases = [ "session-id" ] };
    { variant = "FastMode"; id = "fast-mode"; aliases = [] };
    { variant = "Daybreak"; id = "daybreak"; aliases = [] };
    { variant = "Model"; id = "model"; aliases = [ "model-name" ] };
    { variant = "ModelWithReasoning"; id = "model-with-reasoning";
      aliases = [] };
    { variant = "Reasoning"; id = "reasoning"; aliases = [] };
    { variant = "TaskProgress"; id = "task-progress"; aliases = [] } ]

let max_terminal_title_chars = 240

(* terminal_title.rs sanitize: strip control/invisible format
   chars, collapse whitespace, truncate to 240 chars. *)
let sanitize_title title =
  let cps = Codex_text.codepoints title in
  let kept =
    List.filter_map
      (fun (cp, g) ->
        if cp < 32 || cp = 127 then Some " "
        else if
          cp = 0x200b || cp = 0x200c || cp = 0x200d || cp = 0xfeff
          || (cp >= 0x202a && cp <= 0x202e)
        then None
        else Some g)
      cps
  in
  let s = String.concat "" kept in
  let s =
    String.split_on_char ' ' s
    |> List.filter (fun w -> w <> "")
    |> String.concat " "
  in
  if Codex_text.char_count s <= max_terminal_title_chars then s
  else
    Codex_text.codepoints s
    |> List.filteri (fun i _ -> i < max_terminal_title_chars)
    |> List.map snd |> String.concat "" |> String.trim

let render_title ctx item_ids =
  let parts =
    List.filter_map
      (fun id ->
        if id = "app-name" then Some "Codex" else render_item ctx id)
      item_ids
  in
  sanitize_title (String.concat " \xc2\xb7 " parts)

(* OSC 0 title sequence, BEL terminator (terminal_title.rs). *)
let osc_title_sequence title = "\x1b]0;" ^ sanitize_title title ^ "\x07"

(* --- data providers (statusline_provider/): local git
   branch + dirty flag via the git CLI in [cwd]; PR and
   rate-limit values arrive from the app layer and are
   formatted here. --- *)
let git_branch ~cwd =
  try
    let ic =
      Unix.open_process_args_in "git"
        [| "git"; "-C"; cwd; "rev-parse"; "--abbrev-ref"; "HEAD" |]
    in
    let line = try String.trim (input_line ic) with End_of_file -> "" in
    ignore (Unix.close_process_in ic);
    if line = "" || line = "HEAD" then None else Some line
  with _ -> None

let git_dirty ~cwd =
  try
    let ic =
      Unix.open_process_args_in "git"
        [| "git"; "-C"; cwd; "status"; "--porcelain" |]
    in
    let dirty =
      try
        ignore (input_line ic);
        true
      with End_of_file -> false
    in
    ignore (Unix.close_process_in ic);
    dirty
  with _ -> false

let context_with_git ctx ~cwd =
  { ctx with git_branch = git_branch ~cwd }

let rate_limit_label ~label ~used_pct =
  Printf.sprintf "%s %d%%" label (max 0 (min 100 used_pct))

(* parse_terminal_title_items (title_setup.rs): all-or-
   nothing -- any unknown id rejects the whole list;
   canonical ids and legacy aliases both resolve, order
   preserved. *)
let title_item_of_id id =
  List.find_opt
    (fun item -> item.id = id || List.mem id item.aliases)
    title_items

let parse_terminal_title_items ids =
  let rec go acc = function
    | [] -> Some (List.rev acc)
    | id :: rest -> (
        match title_item_of_id id with
        | Some item -> go (item :: acc) rest
        | None -> None)
  in
  go [] ids
