(* Guardian transcript TUI presentation semantics,
   round 6. Upstream: chatwidget/tool_requests.rs
   on_guardian_assessment, chatwidget/status_state.rs
   PendingGuardianReviewStatus, chatwidget/
   protocol_requests.rs on_guardian_review_notification,
   chatwidget/turn_runtime.rs clear_guardian_review_
   status, chatwidget/streaming.rs guardian gates,
   history_cell/approvals.rs (decision cells, guardian
   denied/timed-out cells, review status line),
   auto_review_denials.rs (recent denials ring, action
   summary). Supersedes the approximate guardian lines
   in codex_history_cell_variants.ml (wording there predates
   this transcription; this module is exact).
   ococ reuse: transcript cells ride mini/mini_live
   scrollback + tui_message cell shape; the approval
   gate interaction is permission.ml hybrid
   Once/Always/Reject (header-named, no dune dep per
   CONTRACT section 6); grapheme truncation via
   Codex_buffer_grapheme_diff (ococ tui_util UAX #29 engine);
   shlex via Codex_slash_prompt_args. *)

(* ---- assessment types (codex-protocol approvals,
   as consumed by the TUI) ---- *)

type assessment_status =
  | In_progress
  | Approved
  | Denied
  | Timed_out
  | Aborted

type risk_level = Low | Medium | High | Critical

type action =
  | Command of string
  | Execve of { program : string; argv : string list }
  | Write_stdin of { process_id : string; stdin : string }
  | Apply_patch of string list (* files, render_for_ui *)
  | Network_access of string (* target *)
  | Mcp_tool_call of {
      server : string;
      tool_name : string;
      connector_name : string option;
    }
  | Request_permissions of string option (* reason *)

(* ---- auto_review_denials.rs ---- *)

let max_recent_denials = 10

(* Debug-format stdin, truncated to 80 graphemes.
   Rust {:?} of a string: quoted, escapes for quote,
   backslash, \n \r \t, other control as \u{..}. *)
let debug_string s =
  let b = Buffer.create (String.length s + 2) in
  Buffer.add_char b '"';
  String.iter
    (fun c ->
      match c with
      | '"' -> Buffer.add_string b "\\\""
      | '\\' -> Buffer.add_string b "\\\\"
      | '\n' -> Buffer.add_string b "\\n"
      | '\r' -> Buffer.add_string b "\\r"
      | '\t' -> Buffer.add_string b "\\t"
      | c when Char.code c < 0x20 ->
          Buffer.add_string b (Printf.sprintf "\\u{%x}" (Char.code c))
      | c -> Buffer.add_char b c)
    s;
  Buffer.add_char b '"';
  Buffer.contents b

(* text_formatting::truncate_text: over the limit,
   keep max-3 graphemes + "..." (max >= 3). *)
let truncate_graphemes s max_graphemes =
  let gs = Codex_buffer_grapheme_diff.graphemes s in
  if List.length gs <= max_graphemes then s
  else
    let rec take n = function
      | [] -> []
      | _ when n <= 0 -> []
      | g :: rest -> g :: take (n - 1) rest
    in
    String.concat "" (take (max 0 (max_graphemes - 3)) gs) ^ "..."

(* shlex::try_join fallback: plain space join. Quote
   each word only when needed (Codex_slash_prompt_args
   try_quote); NUL anywhere fails the whole join. *)
let shlex_try_join words =
  let rec go acc = function
    | [] -> Some (String.concat " " (List.rev acc))
    | w :: rest -> (
        match Codex_slash_prompt_args.shlex_try_quote w with
        | Ok q -> go (q :: acc) rest
        | Error _ -> None)
  in
  go [] words

let execve_command program argv = if argv = [] then [ program ] else argv

(* action_summary: used for WriteStdin footer detail
   and denied/timed-out action cells. Note the
   RequestPermissions reason is NOT trimmed here. *)
let action_summary = function
  | Command command -> command
  | Execve { program; argv } ->
      let command = execve_command program argv in
      (match shlex_try_join command with
      | Some joined -> joined
      | None -> String.concat " " command)
  | Write_stdin { process_id; stdin } ->
      Printf.sprintf "send input to terminal %s: %s" process_id
        (truncate_graphemes (debug_string stdin) 80)
  | Apply_patch files ->
      if List.length files = 1 then
        "apply_patch touching " ^ List.hd files
      else Printf.sprintf "apply_patch touching %d files" (List.length files)
  | Network_access target -> "network access to " ^ target
  | Mcp_tool_call { server; tool_name; connector_name } ->
      let label = match connector_name with Some n -> n | None -> server in
      Printf.sprintf "MCP %s on %s" tool_name label
  | Request_permissions reason -> (
      match reason with
      | Some r -> "permission request: " ^ r
      | None -> "permission request")

(* Recent denials ring: only Denied events kept,
   same-id replaced, newest first, capped at 10.
   take removes by id (approve-denied popup flow). *)
type denial_entry = { denial_id : string; denial_action : action }

let denials_push entries entry =
  let entries =
    List.filter (fun e -> e.denial_id <> entry.denial_id) entries
  in
  let entries = entry :: entries in
  let rec cap n = function
    | [] -> []
    | _ when n <= 0 -> []
    | e :: rest -> e :: cap (n - 1) rest
  in
  cap max_recent_denials entries

let denials_take entries id =
  let rec go acc = function
    | [] -> (None, entries)
    | e :: rest ->
        if e.denial_id = id then (Some e, List.rev acc @ rest)
        else go (e :: acc) rest
  in
  go [] entries

(* ---- status_state.rs PendingGuardianReviewStatus ---- *)

type pending_entry = { pending_id : string; detail : string }

type status_indicator = {
  header : string;
  details : string option;
  details_max_lines : int;
}

let status_details_default_max_lines = 3

let working_status =
  {
    header = "Working";
    details = None;
    details_max_lines = status_details_default_max_lines;
  }

(* is_guardian_review is a header-text test, not a
   flag: exact single header or "Reviewing " prefix
   (aggregate). *)
let is_guardian_review_header header =
  header = "Reviewing approval request"
  || (String.length header >= 10 && String.sub header 0 10 = "Reviewing ")

let pending_start_or_update entries id detail =
  if List.exists (fun e -> e.pending_id = id) entries then
    List.map
      (fun e -> if e.pending_id = id then { e with detail } else e)
      entries
  else entries @ [ { pending_id = id; detail } ]

let pending_finish entries id =
  let kept = List.filter (fun e -> e.pending_id <> id) entries in
  (kept, List.length kept <> List.length entries)

(* Aggregation: 1 entry -> its detail, max 1 line;
   many -> first 3 as "• detail" lines plus
   "+N more", max 4 lines; header counts requests. *)
let pending_status_indicator entries =
  match entries with
  | [] -> None
  | [ single ] ->
      Some
        {
          header = "Reviewing approval request";
          details = Some single.detail;
          details_max_lines = 1;
        }
  | _ ->
      let shown =
        let rec take n = function
          | [] -> []
          | _ when n <= 0 -> []
          | e :: rest -> e :: take (n - 1) rest
        in
        take 3 entries
      in
      let lines =
        List.map (fun e -> "\xe2\x80\xa2 " ^ e.detail) shown
      in
      let remaining = List.length entries - 3 in
      let lines =
        if remaining > 0 then
          lines @ [ Printf.sprintf "+%d more" remaining ]
        else lines
      in
      Some
        {
          header =
            Printf.sprintf "Reviewing %d approval requests"
              (List.length entries);
          details = Some (String.concat "\n" lines);
          details_max_lines = 4;
        }

(* ---- tool_requests.rs on_guardian_assessment ---- *)

(* permission_request_summary: reason trimmed, empty
   dropped, "subject: reason" otherwise.  Upstream
   reason.map(str::trim) (tool_requests.rs line 41) is
   Unicode White_Space trim, not OCaml String.trim. *)
let permission_request_summary subject reason =
  match reason with
  | Some r ->
      let r = Codex_markdown_table_render.trim_whitespace r in
      if r = "" then subject else subject ^ ": " ^ r
  | None -> subject

(* guardian_action_summary: footer detail. Same as
   action_summary except RequestPermissions trims. *)
let guardian_action_summary = function
  | Request_permissions reason ->
      permission_request_summary "permission request" reason
  | action -> action_summary action

(* guardian_command: argv for the decision cell.
   Command splits via shlex (empty split falls back
   to the raw string as one word); Execve argv or
   [program], empty filtered out; others None. *)
let guardian_command = function
  | Command command -> (
      match Codex_slash_prompt_args.shlex_split command with
      | Some (_ :: _ as words) -> Some words
      | _ -> Some [ command ])
  | Execve { program; argv } ->
      let command = execve_command program argv in
      if command = [] then None else Some command
  | Write_stdin _ | Apply_patch _ | Network_access _ | Mcp_tool_call _
  | Request_permissions _ ->
      None

(* ---- history_cell/approvals.rs cells ---- *)

type actor = User | Guardian

let actor_subject = function User -> "You " | Guardian -> "Auto-reviewer "

type review_decision =
  | Decision_approved
  | Decision_approved_execpolicy_amendment of string list
  | Decision_approved_for_session
  | Decision_network_policy_amendment of {
      host : string;
      allow : bool;
    }
  | Decision_denied
  | Decision_timed_out
  | Decision_abort

type decision_subject =
  | Subject_command of string list
  | Subject_network_access of string

(* Span model: (text, style) with style in
   plain/bold/dim/green/red; symbol span first,
   continuation indent "  " (PrefixedWrappedHistory
   Cell). *)
type span_style = Plain | Bold | Dim | Green | Red
type span = string * span_style

let truncate_exec_snippet full_cmd =
  let snippet =
    match String.index_opt full_cmd '\n' with
    | Some i -> String.sub full_cmd 0 i ^ " ..."
    | None -> full_cmd
  in
  truncate_graphemes snippet 80

let exec_snippet command =
  truncate_exec_snippet (Codex_app_info_backend_cli.strip_bash_lc command)

let non_empty_exec_snippet command =
  let snippet = exec_snippet command in
  if snippet = "" then None else Some snippet

let check_symbol : span = ("\xe2\x9c\x94 ", Green) (* "✔ " *)
let cross_symbol : span = ("\xe2\x9c\x97 ", Red) (* "✗ " *)
let cell_continuation_indent = "  "

let approval_decision_cell ~actor ~subject ~decision : span list =
  let subj = actor_subject actor in
  let symbol, summary =
    match (decision, subject) with
    | Decision_approved, Subject_command command -> (
        match non_empty_exec_snippet command with
        | Some snippet ->
            ( check_symbol,
              [
                (subj, Plain);
                ("approved", Bold);
                (" codex to run ", Plain);
                (snippet, Dim);
                (" this time", Bold);
              ] )
        | None ->
            ( check_symbol,
              [
                (subj, Plain);
                ("approved", Bold);
                (" this request", Plain);
                (" this time", Bold);
              ] ))
    | Decision_approved, Subject_network_access target ->
        ( check_symbol,
          [
            (subj, Plain);
            ("approved", Bold);
            (" codex network access to ", Plain);
            (target, Dim);
            (" this time", Bold);
          ] )
    | Decision_approved_execpolicy_amendment command, _ ->
        ( check_symbol,
          [
            (subj, Plain);
            ("approved", Bold);
            (" codex to always run commands that start with ", Plain);
            (exec_snippet command, Dim);
          ] )
    | Decision_approved_for_session, Subject_command command -> (
        match non_empty_exec_snippet command with
        | Some snippet ->
            ( check_symbol,
              [
                (subj, Plain);
                ("approved", Bold);
                (" codex to run ", Plain);
                (snippet, Dim);
                (" every time this session", Bold);
              ] )
        | None ->
            ( check_symbol,
              [
                (subj, Plain);
                ("approved", Bold);
                (" this request", Plain);
                (" every time this session", Bold);
              ] ))
    | Decision_approved_for_session, Subject_network_access target ->
        ( check_symbol,
          [
            (subj, Plain);
            ("approved", Bold);
            (" codex network access to ", Plain);
            (target, Dim);
            (" every time this session", Bold);
          ] )
    | Decision_network_policy_amendment { host; allow }, subject ->
        let target =
          match subject with
          | Subject_network_access target -> target
          | Subject_command _ -> host
        in
        if allow then
          ( check_symbol,
            [
              (subj, Plain);
              ("persisted", Bold);
              (" Codex network access to ", Plain);
              (target, Dim);
            ] )
        else
          ( cross_symbol,
            [
              (subj, Plain);
              ("denied", Bold);
              (" codex network access to ", Plain);
              (target, Dim);
              (" and saved that rule", Plain);
            ] )
    | Decision_denied, Subject_command command -> (
        match non_empty_exec_snippet command with
        | Some snippet -> (
            match actor with
            | User ->
                ( cross_symbol,
                  [
                    (subj, Plain);
                    ("did not approve", Bold);
                    (" codex to run ", Plain);
                    (snippet, Dim);
                  ] )
            | Guardian ->
                ( cross_symbol,
                  [
                    ("Request ", Plain);
                    ("denied", Bold);
                    (" for codex to run ", Plain);
                    (snippet, Dim);
                  ] ))
        | None -> (
            match actor with
            | User ->
                ( cross_symbol,
                  [
                    (subj, Plain);
                    ("did not approve", Bold);
                    (" this request", Plain);
                  ] )
            | Guardian ->
                (cross_symbol, [ ("Request ", Plain); ("denied", Bold) ])))
    | Decision_denied, Subject_network_access target ->
        ( cross_symbol,
          [
            (subj, Plain);
            ("did not approve", Bold);
            (" codex network access to ", Plain);
            (target, Dim);
          ] )
    | Decision_timed_out, Subject_command command -> (
        match non_empty_exec_snippet command with
        | Some snippet ->
            ( cross_symbol,
              [
                ("Review ", Plain);
                ("timed out", Bold);
                (" before codex could run ", Plain);
                (snippet, Dim);
              ] )
        | None ->
            ( cross_symbol,
              [
                ("Review ", Plain);
                ("timed out", Bold);
                (" before this request could be approved", Plain);
              ] ))
    | Decision_timed_out, Subject_network_access target ->
        ( cross_symbol,
          [
            ("Review ", Plain);
            ("timed out", Bold);
            (" before codex could access ", Plain);
            (target, Dim);
          ] )
    | Decision_abort, Subject_command command -> (
        match non_empty_exec_snippet command with
        | Some snippet ->
            ( cross_symbol,
              [
                (subj, Plain);
                ("canceled", Bold);
                (" the request to run ", Plain);
                (snippet, Dim);
              ] )
        | None ->
            ( cross_symbol,
              [
                (subj, Plain);
                ("canceled", Bold);
                (" this request", Plain);
              ] ))
    | Decision_abort, Subject_network_access target ->
        ( cross_symbol,
          [
            (subj, Plain);
            ("canceled", Bold);
            (" the request for codex network access to ", Plain);
            (target, Dim);
          ] )
  in
  symbol :: summary

let patch_touching_spans files =
  if List.length files = 1 then
    [ ("a patch touching ", Plain); (List.hd files, Dim) ]
  else
    [
      ("a patch touching ", Plain);
      (string_of_int (List.length files), Dim);
      (" files", Plain);
    ]

let guardian_denied_patch_cell files : span list =
  cross_symbol
  :: (("Request ", Plain) :: ("denied", Bold) :: (" for codex to apply ", Plain)
     :: patch_touching_spans files)

let guardian_denied_action_cell summary : span list =
  [
    cross_symbol;
    ("Request ", Plain);
    ("denied", Bold);
    (" for ", Plain);
    (summary, Dim);
  ]

let guardian_timed_out_patch_cell files : span list =
  cross_symbol
  :: (("Review ", Plain)
     :: ("timed out", Bold)
     :: (" before codex could apply ", Plain)
     :: patch_touching_spans files)

let guardian_timed_out_action_cell summary : span list =
  [
    cross_symbol;
    ("Review ", Plain);
    ("timed out", Bold);
    (" before ", Plain);
    (summary, Dim);
  ]

(* new_review_status_line: single accent-colored line,
   no bullet (PlainHistoryCell). *)
let review_status_line message : span list = [ (message, Plain) ]
let review_status_line_is_accent = true

let spans_to_string spans = String.concat "" (List.map fst spans)

(* ---- assessment -> effects decision ---- *)

type assessment_effect =
  | Own_footer of status_indicator
    (* ensure indicator, interrupt hint visible,
       set_status Preserve capitalization, redraw *)
  | Update_footer of status_indicator
  | Restore_reasoning_header
  | Add_history_cell of span list
  | Record_denial
  | Request_redraw
  | No_effect

(* Full on_guardian_assessment decision order:
   InProgress+summary owns footer and returns (summary
   is always Some upstream; the guard is kept).
   Terminal: finish pending entry first; footer
   updates to remaining aggregate, else restore
   reasoning header if current header is guardian.
   Approved: redraw only, no history. TimedOut /
   Denied: history cell (command subject when
   guardian_command, else per-action cell; denied
   also records into recent denials BEFORE the cell).
   Aborted/other: footer cleanup only, no cell. *)
let assessment_effects ~pending ~current_header ~id ~status ~action =
  if status = In_progress then
    let detail = guardian_action_summary action in
    let pending = pending_start_or_update pending id detail in
    match pending_status_indicator pending with
    | Some indicator -> (pending, [ Own_footer indicator; Request_redraw ])
    | None -> (pending, [ Request_redraw ])
  else
    let pending, finished = pending_finish pending id in
    let footer_effects =
      if finished then
        match pending_status_indicator pending with
        | Some indicator -> [ Update_footer indicator ]
        | None ->
            if is_guardian_review_header current_header then
              [ Restore_reasoning_header ]
            else []
      else if pending = [] && is_guardian_review_header current_header then
        [ Restore_reasoning_header ]
      else []
    in
    let cell_effects =
      match status with
      | Approved -> [ Request_redraw ]
      | Timed_out ->
          let cell =
            match guardian_command action with
            | Some command ->
                approval_decision_cell ~actor:Guardian
                  ~subject:(Subject_command command)
                  ~decision:Decision_timed_out
            | None -> (
                match action with
                | Write_stdin _ ->
                    guardian_timed_out_action_cell
                      ("codex could " ^ action_summary action)
                | Apply_patch files -> guardian_timed_out_patch_cell files
                | Mcp_tool_call { server; tool_name; _ } ->
                    guardian_timed_out_action_cell
                      (Printf.sprintf "codex could call MCP tool %s.%s" server
                         tool_name)
                | Network_access target ->
                    guardian_timed_out_action_cell
                      ("codex could access " ^ target)
                | Request_permissions reason ->
                    guardian_timed_out_action_cell
                      (permission_request_summary
                         "codex could request permissions" reason)
                | Command _ | Execve _ -> assert false)
          in
          [ Add_history_cell cell; Request_redraw ]
      | Denied ->
          let cell =
            match guardian_command action with
            | Some command ->
                approval_decision_cell ~actor:Guardian
                  ~subject:(Subject_command command) ~decision:Decision_denied
            | None -> (
                match action with
                | Write_stdin _ ->
                    guardian_denied_action_cell
                      ("codex to " ^ action_summary action)
                | Apply_patch files -> guardian_denied_patch_cell files
                | Mcp_tool_call { server; tool_name; _ } ->
                    guardian_denied_action_cell
                      (Printf.sprintf "codex to call MCP tool %s.%s" server
                         tool_name)
                | Network_access target ->
                    guardian_denied_action_cell ("codex to access " ^ target)
                | Request_permissions reason ->
                    guardian_denied_action_cell
                      (permission_request_summary
                         "codex to request permissions" reason)
                | Command _ | Execve _ -> assert false)
          in
          [ Record_denial; Add_history_cell cell; Request_redraw ]
      | In_progress | Aborted -> []
    in
    (pending, footer_effects @ cell_effects)

(* ---- protocol_requests notification mapping ---- *)

(* Localization failure: error message, event dropped.
   Completion (completed_at_ms, decision_source) is
   Some together or both None. review_reason /
   model_context / target_item_id / plugin_id /
   script_path are None on this path. *)
let guardian_localize_error err =
  "failed to localize guardian filesystem paths: " ^ err

let guardian_status_of_review = function
  | "inProgress" -> Some In_progress
  | "approved" -> Some Approved
  | "denied" -> Some Denied
  | "timedOut" -> Some Timed_out
  | "aborted" -> Some Aborted
  | _ -> None

(* ---- turn_runtime / streaming gates ---- *)

(* clear_guardian_review_status: drop all pending;
   restore reasoning header only if current header
   is guardian. Called on turn completion paths. *)
let clear_guardian_effects ~current_header =
  if is_guardian_review_header current_header then
    [ Restore_reasoning_header ]
  else []

(* streaming.rs: guardian pending or guardian header
   keeps the status surface alive / blocks the
   reasoning-header takeover. *)
let guardian_keeps_status_alive ~pending ~current_header =
  pending <> [] || is_guardian_review_header current_header
