(* Safety recourse, status panel view, transcript export,
   usage quota notices and live compaction surface.
   Upstream: chatwidget/safety_recourse.rs (7 residual
   declarations), chatwidget/status_view.rs (7),
   chatwidget/transcript_export.rs (7), chatwidget/
   usage_notice.rs (7) and chatwidget/compaction.rs (6)
   non-test bodies at 52baeae.  Host widget effects are
   explicit plans; guard order, wording and constants
   follow upstream.  ococ overlap: tui_dialog/tui_message
   shapes registered only; no replacement. *)

(* Upstream declarations transcribed: SWITCH_MODEL_TITLE,
   PendingRecourse, on_metadata, matches_turn, matches_error,
   defer_error, render_failure, HEADING_ROWS, REPORT_GAPS,
   StatusView, tab_reports, copy_all_key, render_header,
   accepts_input_when_disconnected, LOADED_ONLY_WARNING,
   live_export_snapshot, show_transcript_export_popup,
   show_transcript_export_conflict,
   show_transcript_export_file_prompt,
   show_transcript_checkpoint_prompt,
   prompt_for_export_filename,
   SPEND_LIMIT_WARNING_THRESHOLDS, warnings_hidden,
   SpendWarning, inherit_provider_spend_warning,
   update_provider_spend_warning, start_usage_notice_read,
   apply_usage_notice_read, COMPACTION_HEADER,
   COMPACTION_DETAILS, ActiveCompaction,
   on_context_compaction_started, clear_context_compaction,
   on_context_compaction_completed *)

(* ---- chatwidget/safety_recourse.rs ---- *)

let safety_recourse_view_id = "safety-recourse"
let switch_model_title = "Turn on Daybreak for this chat?"

type recourse_domain = Bio | Cyber

type pending_recourse = {
  pr_domain : recourse_domain;
  pr_result : (string * (string * string) list) option;
  pr_deferred_error : string option;
}

let matches_turn ~last_turn_id ~thread_id ~note_thread
    ~note_turn =
  last_turn_id = Some note_turn
  && thread_id = Some note_thread

let matches_error domain ~message_is_bio_policy
    ~error_info_is_cyber_policy =
  match domain with
  | Bio -> message_is_bio_policy
  | Cyber -> error_info_is_cyber_policy

(* on_metadata guard order: running turn, matching turn,
   no side conversation, not ephemeral, direct input open,
   and no queued follow-ups behind an existing recourse;
   unparseable metadata drops.  The first result for the
   same domain wins and swaps the status header. *)
let on_metadata ~turn_running ~turn_matches ~side_active
    ~ephemeral ~blocks_direct_input ~has_pending
    ~has_queued_follow_ups ~parsed ~pending =
  if (not turn_running) || not turn_matches || side_active
     || ephemeral || blocks_direct_input
     || (has_pending && has_queued_follow_ups)
  then (pending, [])
  else
    match parsed with
    | None -> (pending, [])
    | Some (domain, result) ->
        let pending =
          match pending with
          | Some existing -> existing
          | None ->
              { pr_domain = domain;
                pr_result = None;
                pr_deferred_error = None }
        in
        if pending.pr_domain = domain && pending.pr_result = None
        then
          ( Some { pending with pr_result = result },
            [ "clear_safety_buffering"; "ensure_status_indicator";
              "set_status_header:I can\xe2\x80\x99t help with this \
               request. Preparing alternative suggestions\
               \xe2\x80\xa6" ] )
        else (Some pending, [])

(* defer_error holds the terminal policy error only for the
   matching turn/domain. *)
let defer_error pending ~turn_matches ~error_matches ~error =
  match pending with
  | Some pending when turn_matches && error_matches ->
      (Some { pending with pr_deferred_error = Some error }, true)
  | other -> (other, false)

(* render_failure: needs a pending result, no queued
   follow-ups, a matching error and live thread/turn ids.
   Suggestions become ContinueSafetyRecourse rows; cyber
   may retitle for the switch-model notice; feedback is
   appended when enabled; the cell carries the explanation;
   steer autosend is suppressed before finalize. *)
let render_failure pending ~has_queued_follow_ups
    ~error_matches ~has_ids ~cyber_switch_model
    ~feedback_enabled =
  match pending with
  | None -> (false, "", [])
  | Some { pr_result = None; _ } -> (false, "", [])
  | Some pending ->
      if has_queued_follow_ups || not error_matches
         || not has_ids
      then (false, "", [])
      else
        let _, suggestions =
          Option.get pending.pr_result
        in
        let title =
          match pending.pr_domain with
          | Bio ->
              "You can choose a rewrite to start a new chat \
               with your earlier context:"
          | Cyber ->
              if cyber_switch_model then
                if suggestions = [] then switch_model_title
                else
                  "Start a new chat with a rewrite or switch \
                   models in this chat."
              else
                "You can choose a rewrite to start a new chat \
                 with your earlier context:"
        in
        let items =
          List.map
            (fun (label, prompt) ->
              "ContinueSafetyRecourse:" ^ label ^ ":" ^ prompt)
            suggestions
          @ (if pending.pr_domain = Cyber then
               [ "daybreak_refusal_action" ]
             else [])
          @ (if feedback_enabled then
               [ "Give feedback:OpenFeedbackConsent(SafetyCheck)" ]
             else [])
        in
        ( true,
          title,
          [ "submit_pending_steers_after_interrupt=false";
            "finalize_turn"; "add_to_history(cell+explanation)" ]
          @ (if items <> [] then
               [ "show_selection_view:" ^ safety_recourse_view_id;
                 "defer_input_until_settings_applied" ]
             else [])
          @ [ "request_redraw" ] )

(* ---- chatwidget/status_view.rs ---- *)

(* Title, spacer, tabs. *)
let heading_rows = 3
let report_gaps = 2

type status_view = {
  sv_tab : int;
  sv_width : int;
  sv_done : bool;
}

let status_view_new =
  { sv_tab = 0; sv_width = 65535; sv_done = false }

(* content_height: tallest tab (at least one row) plus
   heading and one footer row, saturating at u16::MAX. *)
let status_content_height tab_line_counts =
  let report_rows =
    List.fold_left max 0 tab_line_counts
  in
  min 65535 (max 1 report_rows + heading_rows + 1)

(* tab_reports renders at popup content width, falling back
   to the raw width when the popup width is zero. *)
let tab_reports_width ~width ~popup_content_width =
  if popup_content_width = 0 then width else popup_content_width

(* A plain shortcut exists only when the key is unbound and
   not a chord prefix; copy-all prefers c then a. *)
let status_shortcut ~bound ~chord_prefix =
  not bound && not chord_prefix

let copy_all_key ~c_available ~a_available =
  if c_available then Some 'c'
  else if a_available then Some 'a'
  else None

(* render_header: accent prompt + bold title left, unexpired
   copy notice or dim version right when both fit with two
   columns to spare; a message alone wins narrow widths,
   otherwise the title; the tab bar sits on the last
   heading row. *)
let render_header ~width ~title_width ~info_width ~has_message =
  if width = 0 then `Empty
  else if title_width + 2 + info_width <= width then
    `Title_and_info
  else if has_message then `Info_only
  else `Title_only

let status_header_title = ">_ Session status"

let tab_bar_row ~area_height =
  if area_height > 1 then
    Some (min area_height heading_rows - 1)
  else None

(* The status panel accepts input while disconnected. *)
let accepts_input_when_disconnected = true

(* Hint compaction ladder, widest first. *)
let status_hint_ladder =
  [ (false, " \xc2\xb7 ", "usage settings");
    (false, " \xc2\xb7 ", "usage");
    (false, "  ", "usage"); (true, "  ", "usage");
    (true, " ", "usage"); (true, " ", "") ]

(* ---- chatwidget/transcript_export.rs ---- *)

let loaded_only_warning =
  "Save loaded messages only. Older pages may be missing."

(* live_export_snapshot: the last answers+plans streamed
   fragments are replaced in place by one parsed snapshot
   cell per live controller; non-fragment rows between them
   keep their order after; a non-tail active cell appends
   as plain lines.  No stream flush, no history wait. *)
let live_export_snapshot ~cells ~answers ~plans
    ~has_answer_controller ~has_plan_controller
    ~active_is_stream_tail ~has_active_cell =
  let is_fragment kind =
    (answers > 0 && kind = "AgentMessageCell")
    || (plans > 0 && kind = "ProposedPlanStreamCell")
  in
  let total = answers + plans in
  let rec take_fragments rev_cells remaining first_index index =
    match rev_cells with
    | [] -> first_index
    | kind :: rest ->
        if remaining > 0 && is_fragment kind then
          take_fragments rest (remaining - 1) index (index - 1)
        else take_fragments rest remaining first_index (index - 1)
  in
  let len = List.length cells in
  let first =
    if total = 0 then len
    else
      take_fragments (List.rev cells) total len (len - 1)
  in
  let prior = List.filteri (fun i _ -> i < first) cells in
  let streamed = List.filteri (fun i _ -> i >= first) cells in
  prior
  @ (if has_answer_controller then [ "AgentMarkdownCell(snapshot)" ]
     else [])
  @ (if has_plan_controller then [ "ProposedPlanCell(buffer)" ]
     else [])
  @ List.filter (fun kind -> not (is_fragment kind)) streamed
  @ (if (not active_is_stream_tail) && has_active_cell then
       [ "PlainHistoryCell(active.raw_lines)" ]
     else [])

(* show_transcript_export_popup: a pending/running turn
   limits the export to loaded messages and says so;
   clipboard is disabled on Android. *)
let transcript_export_popup ~loaded_only ~is_android =
  let description, copy =
    if loaded_only then
      ( loaded_only_warning,
        "Copy the loaded Markdown transcript" )
    else
      ( "Save the complete conversation as Markdown",
        "Copy the complete Markdown transcript" )
  in
  ( "Export conversation",
    description,
    [ ("Copy to clipboard", copy, is_android,
       "ExportTranscript(Clipboard)");
      ( "Save to file",
        "Choose a Markdown filename",
        false,
        "OpenTranscriptExportFilePrompt" ) ],
    [ "defer_input_until_settings_applied"; "request_redraw" ] )

(* show_transcript_export_conflict: another name, replace
   (disabled when not replaceable, warning when loaded
   only), or cancel. *)
let transcript_export_conflict ~path ~loaded_only ~can_replace =
  ( "File already exists",
    path,
    [ ("Choose another name", None, false);
      ( "Replace",
        (if loaded_only then Some loaded_only_warning else None),
        not can_replace );
      ("Cancel", None, false) ] )

let export_filename thread_id =
  match thread_id with
  | None -> "codex-session.md"
  | Some id -> "codex-session-" ^ id ^ ".md"

(* show_transcript_checkpoint_prompt picks stem-2, stem-3,
   ... keeping the extension, first non-existing candidate
   (symlink metadata error counts as free). *)
let checkpoint_filename ~stem ~extension ~exists =
  let rec go suffix =
    let name =
      stem ^ "-" ^ string_of_int suffix
      ^ (match extension with
         | Some ext -> "." ^ ext
         | None -> "")
    in
    if exists name then go (suffix + 1) else name
  in
  go 2

(* prompt_for_export_filename: the shared custom prompt;
   submit exports to the typed file path. *)
let prompt_for_export_filename_plan ~filename ~loaded_only =
  ( "Save conversation",
    "Type a filename and press Enter",
    filename,
    loaded_only,
    [ "show_text_prompt"; "request_redraw" ] )

(* ---- chatwidget/usage_notice.rs ---- *)

let spend_limit_warning_thresholds = [ 70; 85 ]

let hide_usage_limit_warnings_gate =
  "codex-app-hide-usage-limit-warnings"

(* warnings_hidden: the Statsig gate (test override aside). *)
let warnings_hidden ~gate_enabled = gate_enabled

(* Keep the highest warning across chats for the same
   provider, limit and billing period. *)
type spend_warning = {
  sw_provider_id : string;
  sw_resets_at : int;
  sw_limit : string;
  sw_threshold : int;
}

(* inherit_provider_spend_warning: only the announced
   threshold history follows focus between chats. *)
let inherit_provider_spend_warning ~previous =
  (None, previous)

(* update_provider_spend_warning: only a live USD limit
   with a nonzero digit counts; anything else clears the
   warning and notice.  Identity change resets the
   announced threshold; used is clamped; the highest met
   threshold (70/85) announces once per identity unless
   spend control already reached or warnings are hidden;
   100% renders as >99%. *)
let spend_limit_applicable ~unit_is_usd ~limit ~resets_at ~now =
  unit_is_usd && limit <> "unlimited"
  && String.exists (fun c -> c >= '1' && c <= '9') limit
  && resets_at > now

let spend_used_percent ~remaining_percent =
  100 - max 0 (min 100 remaining_percent)

let spend_threshold ~used ~spend_control_reached =
  if spend_control_reached then None
  else
    List.fold_left
      (fun acc threshold ->
        if used >= threshold then Some threshold else acc)
      None spend_limit_warning_thresholds

let spend_warning_announcement ~used ~details =
  let percentage =
    if used = 100 then ">99%"
    else string_of_int used ^ "%"
  in
  Printf.sprintf
    "Monthly spend is at %s (%s). Run /status for details."
    percentage details

let spend_warning_identity_matches warning ~provider_id
    ~resets_at ~limit =
  warning.sw_provider_id = provider_id
  && warning.sw_resets_at = resets_at
  && warning.sw_limit = limit

(* Notice line math: monthly spend wins ties against the
   rolling window; 100% used leaves <1%; emphasis at 95%,
   bold at 90%; details target half the composer gap but
   the compact form may use full width. *)
let usage_notice_summary ~label ~used_percent =
  let remaining =
    if used_percent >= 100 then "<1%"
    else string_of_int (100 - used_percent) ^ "%"
  in
  let emphasis = if used_percent >= 95 then "only " else "" in
  ( Printf.sprintf "\xe2\x9a\xa0 %s limit: %s%s left" label
      emphasis remaining,
    Printf.sprintf "\xe2\x9a\xa0 %s %s left" label remaining,
    used_percent >= 90 )

let usage_notice_width ~width ~compact_width =
  min width (max (width / 2) compact_width)

(* start/apply usage notice read: a newer failed read does
   not invalidate an older successful one; only rolling
   updates since the read began make it stale. *)
let start_usage_notice_read request_id = request_id

let apply_usage_notice_read ~stale_through ~request_id =
  match stale_through with
  | Some id -> request_id <= id
  | None -> false

(* ---- chatwidget/compaction.rs ---- *)

let compaction_header = "Compacting context"
let compaction_details = "Making room to continue."

type active_compaction = {
  ac_id : string;
  ac_started_at : int;
}

(* on_context_compaction_started: a duplicate id is a
   no-op; otherwise flush the answer stream, backdate the
   start by elapsed (clamped to now), own the status timer
   and header.  Its wall clock is separate from turn time. *)
let on_context_compaction_started ~active ~id ~now ~elapsed =
  match active with
  | Some active when active.ac_id = id -> (Some active, [])
  | _ ->
      let started_at = if elapsed <= now then now - elapsed else now in
      ( Some { ac_id = id; ac_started_at = started_at },
        [ "flush_answer_stream_with_separator";
          "set_status_timer_origin(started_at)";
          "ensure_status_indicator";
          "set_status_header:" ^ compaction_header ] )

(* clear_context_compaction restores timer and Working
   header only when one was active. *)
let clear_context_compaction active =
  match active with
  | Some _ ->
      (None, [ "set_status_timer_origin(None)";
               "set_status_header:Working" ])
  | None -> (None, [])

(* on_context_compaction_completed: only a matching live
   (non-replay) completion contributes its duration; the
   info message always posts. *)
let on_context_compaction_completed ~active ~id ~from_replay
    ~elapsed_label =
  let message, cleared =
    match active with
    | Some active when active.ac_id = id ->
        ( (if from_replay then "Context compacted"
           else "Context compacted \xc2\xb7 " ^ elapsed_label),
          true )
    | _ -> ("Context compacted", false)
  in
  (message, cleared)
