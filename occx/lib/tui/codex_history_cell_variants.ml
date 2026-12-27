(* History-cell depth transcription (T7 stub-clearing round).
   Upstream: codex-rs/tui/src/history_cell/{mod,base,
   activity_details,activity_group,activity_preview,approvals,
   async_questions,async_replies,computer_activity,
   delivered_prompt,dynamic,exec,hook_cell,
   markdown_render_cache,mcp,mcp_active,mcp_preview,mcp_result,
   messages,notices,patches,plans,request_user_input,search,
   separators,session,spoken_artifacts,startup_warnings,
   warnings}.rs at 52baeae.
   Types, state machines, labels and pure rendering logic
   transcribed; ratatui Buffer painting is represented as
   plain string lines (styled spans live in Codex_style /
   Codex_history_render).
   ococ reuse: lib/mini.ml scrollback entry model and
   lib/tui_message.ml markdown/diff kernel are the engines at
   wiring; cell semantics/wording below are codex surface. *)

(* ---- mod.rs ---- *)
let raw_diff_summary_width = 10_000

type render_mode = Rich | Raw

(* HistoryCell trait surface (mod.rs): every cell answers
   these; defaults transcribed. *)
type cell_ops = {
  display_lines : int -> string list;
  transcript_lines : int -> string list;
  raw_lines : unit -> string list;
  live_raw_lines : unit -> string list;
  tool_call_labels : unit -> string list;
  activity_ids : unit -> string list;
  is_active : unit -> bool;
  desired_height : int -> int;
  has_stable_transcript_height : unit -> bool;
  transcript_animation_tick : unit -> int option;
}

let default_ops ~display ~raw =
  {
    display_lines = display;
    transcript_lines = display;
    raw_lines = raw;
    live_raw_lines = raw;
    tool_call_labels = (fun () -> []);
    activity_ids = (fun () -> []);
    is_active = (fun () -> false);
    desired_height = (fun w -> List.length (display w));
    has_stable_transcript_height = (fun () -> true);
    transcript_animation_tick = (fun () -> None);
  }

(* ---- base.rs ---- *)
type plain_cell = { lines : string list }

let plain lines = { lines }
let plain_display c _width = c.lines
let plain_raw c = c.lines

(* LabeledToolCell: header label joined to the cell's first
   line with " · " (base.rs with_tool_header/label). *)
type labeled_cell = { cell : plain_cell; label : string }

let with_tool_label cell label = { cell; label }

let with_tool_header cell count =
  let label =
    if count = 1 then "1 tool call"
    else Printf.sprintf "%d tool calls" count
  in
  { cell; label }

let labeled_lines c =
  match c.cell.lines with
  | [] -> [ c.label ]
  | first :: rest -> (c.label ^ " · " ^ first) :: rest

let labeled_tool_call_labels c = [ c.label ]

type hyperlink_cell = { hlines : string list }

let hyperlink_cell hlines = { hlines }

(* PrefixedWrappedHistoryCell: wrap text, initial prefix on
   first row, subsequent prefix after (base.rs). *)
type prefixed_cell = {
  text : string;
  initial_prefix : string;
  subsequent_prefix : string;
}

let prefixed_display c width =
  let pw = Codex_text.display_width c.initial_prefix in
  let inner = max 1 (width - pw) in
  let wrapped =
    List.concat_map
      (fun l -> Codex_text.wrap_line (Codex_text.wrap_options inner) l)
      (String.split_on_char '\n' c.text)
  in
  List.mapi
    (fun i l ->
      (if i = 0 then c.initial_prefix else c.subsequent_prefix) ^ l)
    wrapped

let prefixed_raw c =
  List.mapi
    (fun i l ->
      (if i = 0 then c.initial_prefix else c.subsequent_prefix) ^ l)
    (String.split_on_char '\n' c.text)

(* CompositeHistoryCell: parts concatenated in order. *)
type composite_cell = { parts : cell_ops list }

let composite_display c w =
  List.concat_map (fun p -> p.display_lines w) c.parts

let composite_raw c = List.concat_map (fun p -> p.raw_lines ()) c.parts

let composite_live_raw c =
  List.concat_map (fun p -> p.live_raw_lines ()) c.parts

let composite_tool_labels c =
  List.concat_map (fun p -> p.tool_call_labels ()) c.parts

let composite_stable_height c =
  List.for_all (fun p -> p.has_stable_transcript_height ()) c.parts

(* ---- activity_preview.rs ---- *)
let detail_preview_lines = 3

type activity_disclosure = Generic | Output_lines of int

let clipped_line line width =
  Codex_text.truncate_to_width line width

(* ---- activity_details.rs / activity_group.rs ---- *)
(* Entries keyed by number of preceding calls; prepend shifts
   positions by older call count, sharing detail cells. *)
type 'a activity_details = { entries : (int * 'a) list }

let details_empty = { entries = [] }
let details_push d after_calls cell =
  { entries = d.entries @ [ (after_calls, cell) ] }

let details_prepend d ~older ~older_calls =
  let shifted =
    List.map (fun (pos, c) -> (pos + older_calls, c)) d.entries
  in
  { entries = older.entries @ shifted }

(* lines_after: rich mode inserts a blank separator line
   before non-empty detail output. *)
let details_lines_after d after_calls ~mode ~render =
  List.concat_map
    (fun (pos, cell) ->
      if pos <> after_calls then []
      else
        let lines = render cell in
        if mode = Rich && lines <> [] then "" :: lines else lines)
    d.entries

type 'a activity_group = {
  calls : 'a list;
  details : string list activity_details;
}

let group_new calls = { calls; details = details_empty }

let group_push_detail g cell_lines =
  { g with details = details_push g.details (List.length g.calls) cell_lines }

let group_prepend g older =
  {
    calls = older.calls @ g.calls;
    details =
      details_prepend g.details ~older:older.details
        ~older_calls:(List.length older.calls);
  }

(* ---- markdown_render_cache.rs ---- *)
(* Single-entry cache; key covers width, list spacing, theme
   revision, terminal fg/bg, color level, document links. *)
type markdown_cache_key = {
  width : int;
  list_spacing : string;
  syntax_theme_revision : int;
  terminal_fg : (int * int * int) option;
  terminal_bg : (int * int * int) option;
  color_level : string;
  document_links : string;
}

type markdown_cache = {
  mutable cached : (markdown_cache_key * string list) option;
}

let markdown_cache_new () = { cached = None }

let markdown_cache_render c key render =
  match c.cached with
  | Some (k, lines) when k = key -> lines
  | _ ->
      let lines = render () in
      c.cached <- Some (key, lines);
      lines

(* ---- warnings.rs ---- *)
type warning_id =
  | Warning_message of string
  | Warning_mcp_server of string
  | Warning_statusline_discovery of string (* uuid *)

type warning_entry = {
  id : warning_id;
  source : string;
  details : string;
}

(* warning_entries: dedupe by id, first-seen order; repeat
   details appended with blank line only if not contained. *)
let merge_warning_entries entries =
  let rec go acc = function
    | [] -> List.rev acc
    | e :: rest -> (
        match List.find_opt (fun x -> x.id = e.id) acc with
        | None -> go (e :: acc) rest
        | Some existing ->
            let merged =
              if
                let needle = e.details in
                let hay = existing.details in
                let nl = String.length needle and hl = String.length hay in
                let rec find i =
                  i + nl <= hl
                  && (String.sub hay i nl = needle || find (i + 1))
                in
                nl = 0 || find 0
              then existing
              else
                {
                  existing with
                  details = existing.details ^ "\n\n" ^ e.details;
                }
            in
            go
              (List.map (fun x -> if x.id = e.id then merged else x) acc)
              rest)
  in
  go [] entries

type warning_key = Key_message of string | Key_mcp_server of string

let warning_count keys =
  List.length (List.sort_uniq compare keys)

type warning_cell = {
  server_version_notice : bool;
  visible_in_transcript : bool;
  key : string;
  diagnostic : string;
  details : prefixed_cell;
}

let warning_display c width =
  if c.visible_in_transcript then prefixed_display c.details width
  else []

let warning_live_raw c =
  if c.visible_in_transcript then prefixed_raw c.details else []

let warning_entry_of_cell c =
  {
    id = Warning_message c.key;
    source = "Warning";
    details = c.diagnostic;
  }

(* ---- startup_warnings.rs ---- *)
type startup_warnings = {
  messages : string list;
  other_sources : string list;
  mcp_servers : string list;
  mcp_details : (string * string list) list;
  sign_in_servers : string list;
  pending_header : bool;
}

let startup_warnings_new messages =
  {
    messages;
    other_sources = [];
    mcp_servers = [];
    mcp_details = [];
    sign_in_servers = [];
    pending_header = true;
  }

let startup_warning_entries c =
  List.map
    (fun m ->
      { id = Warning_message m; source = "Startup"; details = m })
    c.messages
  @ List.map
      (fun s ->
        {
          id = Warning_mcp_server s;
          source = "MCP · " ^ s;
          details =
            "MCP startup incomplete: " ^ s
            ^ (if List.mem s c.sign_in_servers then
                 "\n\nSign-in required."
               else "");
        })
      c.mcp_servers

(* ---- approvals.rs ---- *)
type review_decision =
  | Approved
  | Approved_execpolicy_amendment of string list
  | Approved_for_session
  | Network_policy_amendment of { host : string; persisted : bool }
  | Denied
  | Timed_out
  | Abort

type approval_subject =
  | Subject_command of string list
  | Subject_network_access of string (* host *)

type approval_actor = Actor_user | Actor_guardian

let actor_label = function
  | Actor_user -> "You"
  | Actor_guardian -> "Auto-reviewer"

(* exec_snippet (approvals.rs): strip the shell wrapper,
   escape, then truncate: first line plus " ..." for
   multiline, 80 graphemes max.  The previous plain
   space-join leaked "bash -lc" and embedded newlines
   into the one-line decision cell. *)
(* Local copies: this module sits below app_info /
   guardian in the dependency order, so the strip and
   grapheme truncation are transcribed here rather than
   referenced (dependency cycle otherwise). *)
let snippet_shell_quote arg =
  if arg = "" then "''"
  else
    let safe c =
      (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
      || (c >= '0' && c <= '9')
      || String.contains "_@%+=:,./-" c
    in
    let rec all i =
      i >= String.length arg || (safe arg.[i] && all (i + 1))
    in
    if all 0 then arg
    else
      "'"
      ^ String.concat "'\\''" (String.split_on_char '\'' arg)
      ^ "'"

let snippet_strip_bash_lc command =
  let stem shell =
    let base = Filename.basename shell in
    match String.rindex_opt base '.' with
    | Some idx when idx > 0 -> String.sub base 0 idx
    | _ -> base
  in
  match command with
  | [ shell; flag; script ]
    when (flag = "-lc" || flag = "-c")
         && List.mem (stem shell) [ "bash"; "zsh"; "sh" ] ->
      script
  | _ ->
      if List.exists (fun a -> String.contains a '\x00') command
      then String.concat " " command
      else String.concat " " (List.map snippet_shell_quote command)

let truncate_exec_snippet full_cmd =
  let snippet =
    match String.index_opt full_cmd '\n' with
    | Some i -> String.sub full_cmd 0 i ^ " ..."
    | None -> full_cmd
  in
  let gs = Codex_buffer_grapheme_diff.graphemes snippet in
  if List.length gs <= 80 then snippet
  else
    let rec take n = function
      | [] -> []
      | _ when n <= 0 -> []
      | g :: rest -> g :: take (n - 1) rest
    in
    String.concat "" (take 77 gs) ^ "..."

let exec_snippet command =
  truncate_exec_snippet (snippet_strip_bash_lc command)

(* approvals.rs non_empty_exec_snippet tests is_empty
   only -- a whitespace-only snippet stays Some. *)
let non_empty_exec_snippet command =
  let s = exec_snippet command in
  if s = "" then None else Some s

(* Decision cell wording (approvals.rs): check/cross
   bullet, actor, verb phrase per decision x subject;
   empty command falls back to "this request". *)
let approval_decision_line ~actor ~subject ~decision =
  let who = actor_label actor in
  let snippet =
    match subject with
    | Subject_command c -> non_empty_exec_snippet c
    | Subject_network_access _ -> None
  in
  let target =
    match subject with
    | Subject_network_access t -> t
    | Subject_command _ -> ""
  in
  match (decision, subject, snippet) with
  | Approved, Subject_command _, Some cmd ->
      Printf.sprintf "\xe2\x9c\x94 %s approved codex to run %s this time"
        who cmd
  | Approved, Subject_command _, None ->
      Printf.sprintf "\xe2\x9c\x94 %s approved this request this time"
        who
  | Approved, Subject_network_access _, _ ->
      Printf.sprintf
        "\xe2\x9c\x94 %s approved codex network access to %s this time"
        who target
  | Approved_execpolicy_amendment prefix, _, _ ->
      Printf.sprintf
        "\xe2\x9c\x94 %s approved codex to always run commands that start with %s"
        who (exec_snippet prefix)
  | Approved_for_session, Subject_command _, Some cmd ->
      Printf.sprintf
        "\xe2\x9c\x94 %s approved codex to run %s every time this session"
        who cmd
  | Approved_for_session, Subject_command _, None ->
      Printf.sprintf
        "\xe2\x9c\x94 %s approved this request every time this session"
        who
  | Approved_for_session, Subject_network_access _, _ ->
      Printf.sprintf
        "\xe2\x9c\x94 %s approved codex network access to %s every time this session"
        who target
  | Network_policy_amendment { host; persisted = true }, _, _ ->
      Printf.sprintf
        "\xe2\x9c\x94 %s persisted Codex network access to %s" who
        (match subject with
         | Subject_network_access t -> t
         | Subject_command _ -> host)
  | Network_policy_amendment { host; persisted = false }, _, _ ->
      Printf.sprintf
        "\xe2\x9c\x97 %s denied codex network access to %s and saved that rule"
        who
        (match subject with
         | Subject_network_access t -> t
         | Subject_command _ -> host)
  | Denied, Subject_command _, Some cmd -> (
      match actor with
      | Actor_user ->
          Printf.sprintf
            "\xe2\x9c\x97 %s did not approve codex to run %s" who cmd
      | Actor_guardian ->
          Printf.sprintf
            "\xe2\x9c\x97 Request denied for codex to run %s" cmd)
  | Denied, Subject_command _, None -> (
      match actor with
      | Actor_user ->
          Printf.sprintf "\xe2\x9c\x97 %s did not approve this request"
            who
      | Actor_guardian -> "\xe2\x9c\x97 Request denied")
  | Denied, Subject_network_access _, _ ->
      Printf.sprintf
        "\xe2\x9c\x97 %s did not approve codex network access to %s"
        who target
  | Timed_out, Subject_command _, Some cmd ->
      Printf.sprintf
        "\xe2\x9c\x97 Review timed out before codex could run %s" cmd
  | Timed_out, Subject_command _, None ->
      "\xe2\x9c\x97 Review timed out before this request could be approved"
  | Timed_out, Subject_network_access _, _ ->
      Printf.sprintf
        "\xe2\x9c\x97 Review timed out before codex could access %s"
        target
  | Abort, Subject_command _, Some cmd ->
      Printf.sprintf "\xe2\x9c\x97 %s canceled the request to run %s"
        who cmd
  | Abort, Subject_command _, None ->
      Printf.sprintf "\xe2\x9c\x97 %s canceled this request" who
  | Abort, Subject_network_access _, _ ->
      Printf.sprintf
        "\xe2\x9c\x97 %s canceled the request for codex network access to %s"
        who target

let guardian_denied_patch_line files =
  Printf.sprintf
    "✗ Auto-reviewer denied the request for codex to apply a patch touching %d files"
    (List.length files)

let guardian_denied_action_line summary =
  "✗ Auto-reviewer denied the request for " ^ summary

let guardian_timed_out_patch_line files =
  Printf.sprintf
    "✗ Review timed out before codex could apply a patch touching %d files"
    (List.length files)

let guardian_timed_out_action_line summary =
  "✗ Review timed out before " ^ summary

let review_status_line message = [ "• " ^ message ]

(* ---- async_questions.rs / async_replies.rs ---- *)
(* Question titles are located in the source by range; render
   marks them with "? " gutter, body indented two spaces,
   "- " for option rows. *)
let async_question_lines ~titles ~body_lines =
  List.map (fun t -> "? " ^ t) titles
  @ List.map (fun l -> "  " ^ l) body_lines

let async_option_line text = "- " ^ text

(* Replies render with "↪ " marker and "Re: " subject. *)
let async_reply_lines ~subject ~body_lines =
  ("↪ Re: " ^ subject) :: List.map (fun l -> "  " ^ l) body_lines

(* ---- delivered_prompt.rs / dynamic.rs ---- *)
type delivered_prompt = { text : string; queued : bool }

let delivered_prompt_lines p =
  [ (if p.queued then "› " else "› ") ^ p.text ]

(* Dynamic cells carry an opaque kind tag + pre-rendered
   lines; raw projection is the source text. *)
type dynamic_cell = {
  kind : string;
  source : string;
  rendered : string list;
}

let dynamic_display c _w = c.rendered
let dynamic_raw c = String.split_on_char '\n' c.source

(* ---- exec.rs (unified exec interaction/processes) ---- *)
type unified_exec_interaction = {
  command_display : string option;
  stdin : string;
}

(* Empty stdin = waited; non-empty = sent input. *)
let interaction_label c =
  match (c.command_display, c.stdin = "") with
  | None, true -> "Waited for background terminal"
  | Some cmd, _ ->
      "Interacted with background terminal · " ^ cmd
  | None, false -> "Interacted with background terminal"

(* Detailed transcript retains every stdin line. *)
let interaction_lines c =
  if c.command_display = None && c.stdin = "" then
    [ "• " ^ interaction_label c ]
  else
    ("↳ " ^ interaction_label c)
    :: List.mapi
         (fun i l -> (if i = 0 then "  └ " else "    ") ^ l)
         (let lines = String.split_on_char '\n' c.stdin in
          match List.rev lines with
          | "" :: rest -> List.rev rest
          | _ -> lines)

type unified_exec_process = {
  proc_command : string;
  recent_chunks : string list;
}

let max_processes_shown = 16

let processes_lines procs =
  let header = [ "/ps"; ""; "Background terminals"; "" ] in
  if procs = [] then
    header @ [ "  • No background terminals running." ]
  else
    let shown, rest =
      let rec take n = function
        | [] -> ([], [])
        | x :: xs ->
            if n <= 0 then ([], x :: xs)
            else
              let a, b = take (n - 1) xs in
              (x :: a, b)
      in
      take max_processes_shown procs
    in
    header
    @ List.concat_map
         (fun p ->
           ("  • " ^ p.proc_command)
           :: List.mapi
                (fun i ch ->
                  (if i = 0 then "    ↳ " else "      ") ^ ch)
                p.recent_chunks)
         shown
    @
    if rest = [] then []
    else
      [
        Printf.sprintf "  • ... and %d more running"
          (List.length rest);
      ]

(* ---- hook_cell.rs ---- *)
let hook_run_reveal_delay_ms = 300
let quiet_hook_min_visible_ms = 600
let hook_output_indent = "  "
let hook_output_body_indent = "    "

type hook_run_status = Hook_running | Hook_completed | Hook_failed
  | Hook_blocked | Hook_stopped

type hook_run_state =
  | Pending_reveal of int (* start ms *)
  | Visible_running of int
  | Quiet_linger of int (* completed ms *)
  | Hook_done of hook_run_status * string list (* output entries *)

type hook_run = {
  id : string;
  status_message : string option;
  state : hook_run_state;
}

let hook_run_active r =
  match r.state with Hook_done _ -> false | _ -> true

let hook_run_visible r =
  match r.state with
  | Pending_reveal _ -> false
  | _ -> true

(* Reveal after 300ms; quiet success lingers until 600ms
   minimum visibility then expires. *)
let hook_advance r now_ms =
  match r.state with
  | Pending_reveal start when now_ms - start >= hook_run_reveal_delay_ms ->
      { r with state = Visible_running start }
  | Quiet_linger done_at
    when now_ms - done_at >= quiet_hook_min_visible_ms ->
      { r with state = Hook_done (Hook_completed, []) }
  | _ -> r

let hook_complete r ~now_ms ~status ~entries ~quiet_success =
  match (status, quiet_success) with
  | Hook_completed, true when entries = [] ->
      { r with state = Quiet_linger now_ms }
  | _ -> { r with state = Hook_done (status, entries) }

let hook_next_deadline r =
  match r.state with
  | Pending_reveal start -> Some (start + hook_run_reveal_delay_ms)
  | Quiet_linger done_at -> Some (done_at + quiet_hook_min_visible_ms)
  | _ -> None

let hook_status_label = function
  | Hook_running -> "Hook running"
  | Hook_completed -> "Hook completed"
  | Hook_failed -> "Hook failed"
  | Hook_blocked -> "Blocked by hook"
  | Hook_stopped -> "Hook stopped"

let hook_running_summary runs =
  let visible =
    List.filter
      (fun r ->
        match r.state with Visible_running _ -> true | _ -> false)
      runs
  in
  match visible with
  | [] -> None
  | [ r ] ->
      Some
        (Option.value r.status_message ~default:"Running hook")
  | rs -> Some (Printf.sprintf "Running hooks (%d)" (List.length rs))

let hook_output_lines r =
  match r.state with
  | Hook_done (status, entries) ->
      ("↳ Hook · " ^ hook_status_label status)
      :: List.map (fun e -> hook_output_body_indent ^ e) entries
  | Visible_running _ ->
      [ "↳ Hook · "
        ^ Option.value r.status_message ~default:"Running hook" ]
  | _ -> []

(* ---- mcp_result.rs / mcp_preview.rs / mcp_active.rs / mcp.rs ---- *)
type mcp_result_kind = Mcp_standard | Mcp_node_repl

type mcp_content_display =
  | Mcp_text of string
  | Mcp_summary of string
  | Mcp_json of string

type mcp_content_block = {
  display : mcp_content_display;
  is_image : bool;
  original_text : string option;
}

type mcp_tool_result = {
  content : mcp_content_block list;
  is_error : bool;
  has_image : bool;
}

let mcp_block_text b =
  match b.display with
  | Mcp_text s | Mcp_summary s | Mcp_json s -> s

let mcp_result_text r =
  String.concat "\n" (List.map mcp_block_text r.content)

(* Content classification labels (mcp_result.rs). *)
let mcp_content_label = function
  | `Text -> "text"
  | `Image -> "Returned image"
  | `Audio -> "<audio content>"
  | `Embedded_resource uri -> "embedded resource: " ^ uri
  | `Embedded_unknown -> "<unknown embedded resource>"
  | `Link uri -> "link: " ^ uri

(* Three-row preview budget across all result blocks (mcp.rs
   header); overflow collapses to the "  └ " tail marker. *)
let mcp_preview_budget = 3

let mcp_preview_lines r =
  let lines =
    List.concat_map
      (fun b -> String.split_on_char '\n' (mcp_block_text b))
      r.content
  in
  if List.length lines <= mcp_preview_budget then lines
  else
    let head =
      List.filteri (fun i _ -> i < mcp_preview_budget) lines
    in
    head
    @ [
        Printf.sprintf "  └ … +%d lines"
          (List.length lines - mcp_preview_budget);
      ]

let mcp_auth_status_label = function
  | `Unknown -> "Unknown"
  | `Unsupported -> "Unsupported"
  | `Not_logged_in -> "Not logged in"
  | `Bearer_token -> "Bearer token"
  | `OAuth -> "OAuth"

(* ActiveMcpCalls: start/update-progress/complete by call id;
   take_completed drains finished calls in order. *)
type mcp_call = {
  call_id : string;
  server : string;
  tool : string;
  progress : string option;
  result : mcp_tool_result option;
  duration_ms : int option;
  failed : bool;
}

type active_mcp = { calls : mcp_call list }

let active_mcp_empty = { calls = [] }
let active_mcp_start a call = { calls = a.calls @ [ call ] }

let active_mcp_update_progress a id message =
  if List.exists (fun c -> c.call_id = id) a.calls then
    ( {
        calls =
          List.map
            (fun c ->
              if c.call_id = id then { c with progress = Some message }
              else c)
            a.calls;
      },
      true )
  else (a, false)

let active_mcp_complete a id ~duration_ms result =
  {
    calls =
      List.map
        (fun c ->
          if c.call_id = id then
            {
              c with
              result = Some result;
              duration_ms = Some duration_ms;
              failed = result.is_error;
            }
          else c)
        a.calls;
  }

let active_mcp_mark_failed a id =
  {
    calls =
      List.map
        (fun c -> if c.call_id = id then { c with failed = true } else c)
        a.calls;
  }

let active_mcp_take_completed a =
  let done_, pending =
    List.partition (fun c -> c.result <> None || c.failed) a.calls
  in
  ({ calls = pending }, done_)

let mcp_call_label c = c.server ^ "." ^ c.tool
let mcp_activity_id c = "mcp:" ^ c.call_id

(* ---- computer_activity.rs ---- *)
type computer_activity = { group : mcp_call activity_group }

let computer_start a call =
  { group = { a.group with calls = a.group.calls @ [ call ] } }

let computer_is_active a =
  List.exists (fun c -> c.result = None && not c.failed) a.group.calls

let computer_failures a =
  List.length (List.filter (fun c -> c.failed) a.group.calls)

let computer_header a =
  let count = List.length a.group.calls in
  let unit = if count = 1 then "action" else "actions" in
  let label =
    if computer_is_active a then "Computer action"
    else "Computer actions"
  in
  Printf.sprintf "• %s · %d %s%s" label count unit
    (let f = computer_failures a in
     if f > 0 then Printf.sprintf " · %d failed" f else "")

let computer_call_line c =
  let title =
    Option.value c.progress ~default:(mcp_call_label c)
  in
  if c.failed then "  ├ Failed: " ^ title
  else if c.result <> None && (Option.get c.result).has_image then
    "  ├ Captured screenshot · " ^ title
  else "  ├ " ^ title

(* ---- messages.rs ---- *)
type user_message_kind = Typed | Spoken | Async_replies

type user_cell = {
  message : string;
  image_count : int;
  local_image_paths : string list;
  remote_image_urls : string list;
  kind : user_message_kind;
  cloud_prompt_id : string option;
}

let user_uses_markdown c = c.kind = Spoken

(* messages.rs has_visible_content trims with Rust
   str::trim (Unicode White_Space), not OCaml String.trim
   (ASCII only). *)
let user_has_visible_content c =
  Codex_markdown_table_render.trim_whitespace c.message <> ""
  || c.image_count > 0

(* Image labels not already in the message are appended. *)
let user_image_labels c =
  List.init c.image_count (fun i ->
      Printf.sprintf "[Image #%d]" (i + 1))
  |> List.filter (fun label ->
         let hay = c.message in
         let nl = String.length label and hl = String.length hay in
         let rec find i =
           i + nl <= hl && (String.sub hay i nl = label || find (i + 1))
         in
         not (find 0))

let user_lines c width =
  let text =
    match user_image_labels c with
    | [] -> c.message
    | labels -> c.message ^ " " ^ String.concat " " labels
  in
  prefixed_display
    {
      text;
      initial_prefix = "› ";
      subsequent_prefix = "  ";
    }
    width

type reasoning_cell = {
  header : string;
  content : string;
  transcript_only : bool;
  source_item_id : string option;
}

let reasoning_display c width =
  if c.transcript_only then []
  else
    prefixed_display
      {
        text = c.content;
        initial_prefix = "• ";
        subsequent_prefix = "  ";
      }
      width

type agent_cell = { lines : string list; is_first_line : bool }

let agent_display c =
  match c.lines with
  | [] -> []
  | first :: rest ->
      ((if c.is_first_line then "• " else "  ") ^ first)
      :: List.map (fun l -> "  " ^ l) rest

type agent_markdown_cell = {
  markdown_source : string;
  copy_source : string option;
  phase : string option;
  completed_item_id : string option;
  spoken_artifacts : bool;
}

let agent_markdown_copy_source c =
  Option.value c.copy_source ~default:c.markdown_source

(* Whitespace-only rendered lines normalize to empty. *)
let normalize_whitespace_lines lines =
  List.map
    (fun l ->
      if Codex_markdown_table_render.trim_whitespace l = ""
      then ""
      else l)
    lines

(* ---- notices.rs ---- *)
let recap_heading = "Conversation recap"
let safety_access_block_learn_more_url =
  "https://help.openai.com/en/articles/20001326"

type update_available = {
  latest_version : string;
  update_action : string option;
}

let update_available_lines u =
  [
    Printf.sprintf "✨ Update available! %s" u.latest_version;
    (match u.update_action with
     | Some cmd -> "Run " ^ cmd ^ " to update."
     | None ->
         "See https://github.com/openai/codex for installation options.");
    "";
    "See full release notes:";
    "https://github.com/openai/codex/releases/latest";
  ]

type safety_block = {
  title : string;
  explanation : string option;
  body : string;
  actions : (string * string) list;
}

let safety_access_block =
  {
    title = "This content can't be shown";
    explanation = None;
    body =
      "We take extra caution with requests involving biological research and applications that could pose safety risks. Eligible researchers can apply for Trusted Access.";
    actions =
      [
        ( "Trusted Access",
          "https://chatgpt.com/r/b749fb02595e04c3007a54375f3f4374" );
        ("Learn more", safety_access_block_learn_more_url);
      ];
  }

let safety_block_lines b =
  ("ⓘ " ^ b.title)
  :: (match b.explanation with Some e -> [ "  " ^ e ] | None -> [])
  @ [ "  " ^ b.body ]
  @ List.map
      (fun (label, url) ->
        "  " ^ label ^ if url = "" then "" else ": " ^ url)
      b.actions

type deprecation_notice = {
  summary : string;
  details : string option;
}

let deprecation_lines d =
  ("⚠ " ^ d.summary)
  :: (match d.details with
      | Some details -> [ "  " ^ details ]
      | None -> [])

let deprecation_warning_entry d =
  {
    id = Warning_message d.summary;
    source = "Warning";
    details =
      d.summary
      ^ (match d.details with
         | Some details -> "\n\n" ^ details
         | None -> "");
  }

let info_event_lines ~message ~hint =
  [
    "• " ^ message
    ^ (match hint with Some h -> " " ^ h | None -> "");
  ]

let error_event_lines message =
  List.mapi
    (fun i l -> if i = 0 then "■ " ^ l else l)
    (String.split_on_char '\n' message)

type interruption_notice = string option

let interruption_lines _notice =
  [
    "■ Conversation interrupted - use /feedback if something went wrong";
  ]

type recap_cell = { recap : string; next_action : string option }

let recap_lines c =
  ("• " ^ recap_heading)
  :: List.map (fun l -> "  " ^ l) (String.split_on_char '\n' c.recap)
  @ (match c.next_action with
     | Some a -> [ "  Next: " ^ a ]
     | None -> [])

(* ---- patches.rs ---- *)
type file_change_kind = Add_file | Delete_file | Update_file

type file_change = {
  path : string;
  kind : file_change_kind;
  additions : int;
  deletions : int;
}

type patch_cell = {
  activity_id : string;
  changes : file_change list;
  cwd : string;
}

let patch_with_activity_id c id =
  { c with activity_id = "patch:" ^ id }

let change_kind_label = function
  | Add_file -> "Added"
  | Delete_file -> "Deleted"
  | Update_file -> "Edited"

let patch_tool_label c =
  match c.changes with
  | [ change ] ->
      Printf.sprintf "%s %s (+%d -%d)" (change_kind_label change.kind)
        change.path change.additions change.deletions
  | changes ->
      Printf.sprintf "Edited %d files" (List.length changes)

let patch_lines c =
  ("• " ^ patch_tool_label c)
  :: List.map
       (fun ch ->
         Printf.sprintf "  └ %s %s (+%d -%d)"
           (change_kind_label ch.kind) ch.path ch.additions
           ch.deletions)
       c.changes

(* ---- plans.rs ---- *)
type plan_step_status = Step_pending | Step_in_progress | Step_completed

type plan_step = { step : string; status : plan_step_status }

let plan_step_marker = function
  | Step_pending -> "□"
  | Step_in_progress -> "▶"
  | Step_completed -> "✔"

let plan_update_lines steps =
  "• Updated Plan"
  :: List.map
       (fun s ->
         Printf.sprintf "  %s %s" (plan_step_marker s.status) s.step)
       steps

type proposed_plan_cell = { plan_markdown : string; cwd : string }

let proposed_plan_lines c =
  let body =
    if
      Codex_markdown_table_render.trim_whitespace
        c.plan_markdown
      = ""
    then [ "(empty)" ]
    else String.split_on_char '\n' c.plan_markdown
  in
  "• Proposed Plan" :: List.map (fun l -> "  " ^ l) body

type streaming_plan_tail = {
  tail_lines : string list;
  is_stream_continuation : bool;
}

let plan_tail_display c =
  match c.tail_lines with
  | [] -> []
  | first :: rest ->
      ((if c.is_stream_continuation then "  " else "• ") ^ first)
      :: List.map (fun l -> "  " ^ l) rest

(* ---- request_user_input.rs ---- *)
type answered_question = {
  question : string;
  answers : string list;
  note : string option;
  secret : bool;
}

type request_user_input_cell = {
  questions : answered_question list;
  interrupted : bool;
}

(* Answer split (request_user_input.rs
   split_request_user_input_answer, lines 200-213): per
   entry, an exact "user_note: " prefix becomes the note
   (last such entry wins, note text untrimmed); every
   other entry is an option verbatim.  A marker occurring
   mid-entry does not split. *)
let split_answer answers =
  let marker = "user_note: " in
  let ml = String.length marker in
  List.fold_left
    (fun (options, note) entry ->
      if
        String.length entry >= ml
        && String.sub entry 0 ml = marker
      then
        ( options,
          Some
            (String.sub entry ml
               (String.length entry - ml)) )
      else (options @ [ entry ], note))
    ([], None) answers

let request_user_input_lines c =
  let total = List.length c.questions in
  let answered =
    List.length
      (List.filter (fun q -> q.answers <> []) c.questions)
  in
  let header =
    Printf.sprintf "• Questions %d/%d answered%s" answered total
      (if c.interrupted then
         Printf.sprintf " (interrupted with %d unanswered)"
           (total - answered)
       else "")
  in
  header
  :: List.concat_map
       (fun q ->
         ("  ↳ " ^ q.question)
         :: (match q.answers with
             | [] -> [ "      (unanswered)" ]
             | _answers when q.secret ->
                 (* upstream: one masked line, no
                    options/note (lines 83-89, 155-157) *)
                 [ "      answer: ******" ]
             | answers ->
                 let options, derived_note =
                   split_answer answers
                 in
                 List.map
                   (fun a -> "      answer: " ^ a)
                   options
                 @ (match
                      (match derived_note with
                       | Some _ -> derived_note
                       | None -> q.note)
                    with
                    | Some n -> [ "      note: " ^ n ]
                    | None -> [])))
       c.questions

(* ---- search.rs ---- *)
type web_search_action =
  | Search of { query : string option; queries : string list option }
  | Open_page of string option
  | Find_in_page of { url : string option; pattern : string option }
  | Other_action

let web_search_action_detail = function
  | Search { query; queries } -> (
      match query with
      | Some q when q <> "" -> q
      | _ -> String.concat ", " (Option.value queries ~default:[]))
  | Open_page url -> Option.value url ~default:""
  | Find_in_page { url; pattern } -> (
      let pattern =
        Option.bind pattern (fun p -> if p = "" then None else Some p)
      in
      let url = Option.bind url (fun u -> if u = "" then None else Some u) in
      match (pattern, url) with
      | Some p, Some u -> Printf.sprintf "'%s' in %s" p u
      | Some p, None -> Printf.sprintf "'%s'" p
      | None, Some u -> u
      | None, None -> "")
  | Other_action -> ""

let web_search_detail action query =
  let detail =
    match action with
    | Some a -> web_search_action_detail a
    | None -> ""
  in
  if detail = "" then query else detail

type web_search_cell = {
  search_call_id : string;
  query : string;
  action : web_search_action option;
  completed : bool;
  animations_enabled : bool;
}

let web_search_update c action query =
  { c with action = Some action; query }

let web_search_complete c = { c with completed = true }

let web_search_lines c =
  let verb = if c.completed then "Searched" else "Searching" in
  let detail = web_search_detail c.action c.query in
  if detail = "" then [ "• " ^ verb ^ " the web" ]
  else
    [ Printf.sprintf "• %s the web for %s" verb detail ]

(* ---- separators.rs ---- *)
type completion_boundary = Deferred | Untimed | Timed

type final_separator = {
  turn_id : string option;
  elapsed_seconds : int option;
  runtime_metrics : string option;
  completed_label : string option;
}

let format_elapsed_label secs =
  if secs < 1 then "<1s" else Codex_text.format_elapsed secs

let separator_label s =
  let parts =
    (match s.elapsed_seconds with
     | Some secs -> [ "Worked for " ^ format_elapsed_label secs ]
     | None -> [])
    @ (match s.runtime_metrics with Some m -> [ m ] | None -> [])
    @ (match s.completed_label with Some d -> [ d ] | None -> [])
  in
  match parts with
  | [] -> None
  | _ -> Some (String.concat "  •  " parts)

let separator_lines s width =
  match separator_label s with
  | None -> [ String.concat "" (List.init ((max 0 width)) (fun _ -> "─")) ]
  | Some label ->
      let label = " " ^ label ^ " " in
      let lw = Codex_text.display_width label in
      if lw >= width then [ Codex_text.truncate_to_width label width ]
      else
        let left = (width - lw) / 2 in
        let right = width - lw - left in
        [
          String.concat ""
            (List.init left (fun _ -> "─"))
          ^ label
          ^ String.concat "" (List.init right (fun _ -> "─"));
        ]

(* ---- session.rs ---- *)
let codex_title version =
  Printf.sprintf ">_ OpenAI Codex (v%s)" version

let border_lines lines inner_width =
  let top = "╭" ^ String.concat "" (List.init inner_width (fun _ -> "─")) ^ "╮" in
  let bottom =
    "╰" ^ String.concat "" (List.init inner_width (fun _ -> "─")) ^ "╯"
  in
  top
  :: List.map
       (fun l ->
         let pad =
           max 0 (inner_width - Codex_text.display_width l)
         in
         "│  " ^ l ^ String.concat "" (List.init (pad) (fun _ -> " ")) ^ "│")
       lines
  @ [ bottom ]

type session_header = {
  version : string;
  model : string;
  reasoning_effort : string option;
  directory : string;
  yolo_mode : bool;
}

let session_header_lines h =
  ignore (h.model, h.reasoning_effort);
  [ ""; "  " ^ codex_title h.version; "     " ^ h.directory ]
  @ if h.yolo_mode then [ "  permissions: YOLO mode" ] else []

(* has_yolo_permissions: approval never + unrestricted
   filesystem (session.rs). *)
let has_yolo_permissions ~approval_never ~unrestricted_fs =
  approval_never && unrestricted_fs

let getting_started_lines =
  [
    "  To get started, describe a task or try one of these commands:";
    "";
    "  /init - create an AGENTS.md file with instructions for Codex";
    "  /status - show current session configuration";
    "  /permissions - choose what Codex is allowed to do";
    "  /model - choose what model and reasoning effort to use";
  ]

let tooltip_lines tip = [ "  Tip: " ^ tip ]

let model_changed_lines ~requested ~used =
  [
    Printf.sprintf "model changed: requested: %s used: %s" requested
      used;
  ]

(* ---- spoken_artifacts.rs ---- *)
let max_artifact_candidates = 16

(* Candidate artifact paths mentioned in spoken text: tokens
   that look like relative paths with an extension. *)
let artifact_candidates text =
  String.split_on_char ' ' text
  |> List.filter (fun tok ->
         String.contains tok '/'
         && String.contains tok '.'
         && not (String.contains tok ':'))
  |> fun l ->
  List.filteri (fun i _ -> i < max_artifact_candidates) l
