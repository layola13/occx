(* Approval request events, async-question option
   viewport, mention candidates, numbered picker rows,
   selection-row hyperlink wrapping and terminal-title
   setup.  Upstream: approval_events.rs (5 residual
   declarations), bottom_pane/async_questions/options.rs
   (5), bottom_pane/mentions_v2/candidate.rs (5),
   bottom_pane/picker_option.rs (5),
   bottom_pane/selection_row_links.rs (5) and
   bottom_pane/title_setup.rs (5) non-test bodies at
   52baeae.  Host render effects are explicit plans;
   constants and wording follow upstream.  ococ overlap:
   tui_dialog/tui_message shapes registered only; no
   replacement. *)

(* Upstream declarations transcribed:
   ExecApprovalRequestEvent, effective_approval_id,
   effective_available_decisions,
   default_available_decisions,
   ApplyPatchApprovalRequestEvent, OptionViewport,
   selected_page, page_content, option_fully_seen,
   render_scrollable_options, TAG_WIDTH, MentionType,
   is_filesystem, SearchResult, to_result,
   picker_option_row, picker_option_list, numbered_row,
   PickerOptionRow, PickerOptionList, full_hyperlink_row,
   wrap_column, wrap_two_column_row, wrap_standard_row,
   wrap_row_lines, preview_item, separator_from_previous,
   preview_line_for_title_items,
   parse_terminal_title_items, terminal_title_setup *)

(* ---- approval_events.rs ---- *)

type exec_approval_request_event = {
  ear_kind : string;
  ear_call_id : string;
  ear_approval_id : string option;
  ear_turn_id : string;
  ear_environment_id : string option;
  ear_command : string list;
  ear_cwd : string;
  ear_reason : string option;
  ear_proposed_execpolicy_amendment : string option;
  ear_proposed_network_policy_amendments :
    (string * string) list option;
  ear_available_decisions : string list option;
  ear_network_approval_context : string option;
  ear_additional_permissions : string option;
}

let effective_approval_id event =
  Option.value event.ear_approval_id ~default:event.ear_call_id

(* Network context: Accept, AcceptForSession, first Allow
   network amendment if any, Cancel.  Additional
   permissions: Accept/Cancel only.  Otherwise Accept,
   optional execpolicy amendment, Cancel. *)
let default_available_decisions ~network_context
    ~execpolicy_amendment ~network_amendments
    ~additional_permissions =
  if network_context <> None then
    [ "Accept"; "AcceptForSession" ]
    @ (match network_amendments with
       | Some amendments -> (
           match
             List.find_opt
               (fun (action, _) -> action = "Allow")
               amendments
           with
           | Some (_, amendment) ->
               [ "ApplyNetworkPolicyAmendment:" ^ amendment ]
           | None -> [])
       | None -> [])
    @ [ "Cancel" ]
  else if additional_permissions <> None then
    [ "Accept"; "Cancel" ]
  else
    [ "Accept" ]
    @ (match execpolicy_amendment with
       | Some prefix ->
           [ "AcceptWithExecpolicyAmendment:" ^ prefix ]
       | None -> [])
    @ [ "Cancel" ]

let effective_available_decisions event =
  match event.ear_available_decisions with
  | Some decisions -> decisions
  | None ->
      default_available_decisions
        ~network_context:event.ear_network_approval_context
        ~execpolicy_amendment:
          event.ear_proposed_execpolicy_amendment
        ~network_amendments:
          event.ear_proposed_network_policy_amendments
        ~additional_permissions:event.ear_additional_permissions

type apply_patch_approval_request_event = {
  apar_call_id : string;
  apar_turn_id : string;
  apar_changes : string list;
  apar_reason : string option;
  apar_grant_root : string option;
}

(* ---- bottom_pane/async_questions/options.rs ---- *)

type option_viewport = {
  ov_area_height : int;
  ov_offset : int;
  ov_total : int;
  ov_visible : int * int;
  ov_selected : int option;
  ov_selected_start : int;
  ov_seen_end : int;
  ov_selected_height : int;
  ov_horizontally_clipped : int list;
}

(* Paging inside a taller-than-viewport selection moves
   by one page, clamped going up to the selection start. *)
let selected_page viewport ~down =
  let step = viewport.ov_area_height in
  if viewport.ov_selected_height <= step || step = 0 then None
  else if
    down
    && viewport.ov_offset + step
       < viewport.ov_selected_start + viewport.ov_selected_height
  then Some step
  else if
    (not down) && viewport.ov_offset > viewport.ov_selected_start
  then
    Some
      (-(min step
           (viewport.ov_offset - viewport.ov_selected_start)))
  else None

let option_viewport_scroll viewport delta =
  let max_offset =
    max 0 (viewport.ov_total - viewport.ov_area_height)
  in
  { viewport with
    ov_offset =
      min max_offset (max 0 (viewport.ov_offset + delta)) }

(* page_content: notes focus and non-page keys fall
   through; a stale selection measurement consumes the
   key while waiting for current paint measurements. *)
let page_content_plan ~focus_notes ~list_action ~has_options
    ~viewport_selected ~selected_index ~page_rows =
  if focus_notes then `Unhandled
  else
    match list_action with
    | Some ("PageUp" | "PageDown") ->
        if has_options && viewport_selected <> selected_index
        then `Consumed_waiting
        else (
          match page_rows with
          | Some rows -> `Scroll rows
          | None -> `Unhandled)
    | _ -> `Unhandled

(* Fully seen: visible and not horizontally clipped, or
   an over-tall selected option whose every row has been
   seen (seen_end reached its height) with the offset
   inside it. *)
let option_fully_seen viewport index =
  let visible_start, visible_end = viewport.ov_visible in
  (index >= visible_start && index < visible_end
   && not (List.mem index viewport.ov_horizontally_clipped))
  || (viewport.ov_selected = Some index
      && viewport.ov_offset >= viewport.ov_selected_start
      && viewport.ov_offset
         < viewport.ov_selected_start
           + viewport.ov_selected_height
      && viewport.ov_selected_height > viewport.ov_area_height
      && viewport.ov_seen_end = viewport.ov_selected_height)

(* Empty area resets the viewport; selection defaults to
   0; totals/starts are line-count sums over options. *)
let render_scrollable_options_plan ~area_empty ~selected
    line_counts =
  if area_empty then `Reset_viewport
  else
    let selected = Option.value selected ~default:0 in
    let total = List.fold_left ( + ) 0 line_counts in
    let start =
      List.filteri (fun i _ -> i < selected) line_counts
      |> List.fold_left ( + ) 0
    in
    let height =
      Option.value (List.nth_opt line_counts selected)
        ~default:0
    in
    `Render (selected, total, start, height)

(* ---- bottom_pane/mentions_v2/candidate.rs ---- *)

let tag_width = String.length "Plugin"

type mention_type =
  | Mention_plugin
  | Mention_skill
  | Mention_task
  | Mention_file
  | Mention_directory

let mention_is_filesystem = function
  | Mention_file | Mention_directory -> true
  | Mention_plugin | Mention_skill | Mention_task -> false

let mention_label = function
  | Mention_plugin -> "Plugin"
  | Mention_skill -> "Skill"
  | Mention_task -> "Task"
  | Mention_file -> "File"
  | Mention_directory -> "Dir"

let mention_tag_style = function
  | Mention_plugin -> "accent"
  | Mention_skill -> "dim"
  | Mention_task -> "cyan"
  | Mention_file -> "cyan"
  | Mention_directory -> "base"

(* Tag label left-padded to TAG_WIDTH with its style. *)
let mention_span mention =
  let label = mention_label mention in
  ( label ^ String.make (max 0 (tag_width - String.length label)) ' ',
    mention_tag_style mention )

type mention_search_result = {
  msr_display_name : string;
  msr_description : string option;
  msr_mention_type : mention_type;
  msr_label_style : string;
  msr_selection : string;
  msr_match_indices : int list option;
  msr_score : int;
}

(* to_result clones candidate fields, attaching the
   search match indices and score. *)
let candidate_to_result ~display_name ~description
    ~mention_type ~label_style ~selection ~match_indices
    ~score =
  { msr_display_name = display_name;
    msr_description = description;
    msr_mention_type = mention_type;
    msr_label_style = label_style; msr_selection = selection;
    msr_match_indices = match_indices; msr_score = score }

(* ---- bottom_pane/picker_option.rs ---- *)

(* Numbered row: selected marker, 1-based number, label
   spans patched with the label style, selection style,
   wrap indent at prefix width.  Styled labels carry
   semantic status colors and accelerator underlines. *)
let numbered_row ~index ~label ~is_selected =
  let marker = if is_selected then "\xe2\x80\xba" else " " in
  let prefix = Printf.sprintf "%s %d. " marker (index + 1) in
  (prefix, label, String.length prefix, "selection_style")

type picker_option_row = {
  por_rows : (string * string * int * string) array;
  por_selected_idx : int option;
}

let picker_option_row ~index ~label ~is_selected =
  { por_rows =
      [| numbered_row ~index ~label ~is_selected |];
    por_selected_idx = (if is_selected then Some 0 else None) }

type picker_option_list = {
  pol_rows : (string * string * int * string) list;
  pol_selected_idx : int option;
}

(* A bounded list of numbered choices; the caller retains
   keyboard and confirmation policy. *)
let picker_option_list ~labels ~selected_index =
  { pol_rows =
      List.mapi
        (fun index label ->
          numbered_row ~index ~label
            ~is_selected:(index = selected_index))
        labels;
    pol_selected_idx = Some selected_index }

(* Both render/measure through render_rows /
   measure_rows_height with empty footer text. *)
let picker_render_plan row_count =
  ("render_rows", row_count, "")

(* ---- bottom_pane/selection_row_links.rs ---- *)

(* The hyperlink span covers the common prefix of the row
   name and the visible name after the prefix spans. *)
let full_hyperlink_row_span ~prefix ~name ~visible_name =
  let rec common i =
    if
      i < String.length name && i < String.length visible_name
      && name.[i] = visible_name.[i]
    then common (i + 1)
    else i
  in
  let start = String.length prefix in
  (start, start + common 0)

(* wrap_column: later source lines take the subsequent
   indent as initial indent; web URLs annotate before
   wrapping and remap after. *)
let wrap_column_plan line_count =
  List.init line_count (fun index ->
      ( index,
        (if index = 0 then "initial_indent"
         else "subsequent_as_initial"),
        [ "annotate_web_urls"; "word_wrap_with_source";
          "remap_source_wrapped" ] ))

(* Two-column wrap needs a description and a valid
   description column; otherwise empty so callers fall
   back to single-line wrapping. *)
let wrap_two_column_row_plan ~description ~width =
  match description with
  | None -> `Empty
  | Some _ ->
      let width = max 1 width in
      if width - 1 = 0 then `Empty else `Wrap_two_column width

(* Standard wrap: full hyperlink line at width>=1, empty
   initial indent, continuation indent spaces. *)
let wrap_standard_row_plan ~width ~continuation_indent =
  ( max 1 width, "", String.make continuation_indent ' ',
    [ "full_hyperlink_row"; "word_wrap_with_source";
      "remap_source_wrapped" ] )

(* Pre-wrapped names win; column name wrap is tried when
   desc_col > 0 and falls back when it yields nothing. *)
let wrap_row_lines_plan ~wrapped_name_empty ~desc_col
    ~should_wrap_column ~two_column_empty =
  if not wrapped_name_empty then `Wrapped_name
  else if desc_col > 0 && should_wrap_column
          && not two_column_empty
  then `Two_column
  else `Standard

(* ---- bottom_pane/title_setup.rs ---- *)

(* Spinner has no preview item; Project/Thread rename to
   ProjectName/ThreadTitle, the rest map by name. *)
let preview_item = function
  | "Spinner" -> None
  | "Project" -> Some "ProjectName"
  | "Thread" -> Some "ThreadTitle"
  | ( "AppName" | "CurrentDir" | "Status" | "ThreadName"
    | "GitBranch" | "ContextRemaining" | "ContextUsed"
    | "FiveHourLimit" | "WeeklyLimit" | "CodexVersion"
    | "UsedTokens" | "TotalInputTokens" | "TotalOutputTokens"
    | "ThreadCredits" | "EstimatedThreadCost" | "SessionId"
    | "FastMode" | "Daybreak" | "Model" | "ModelWithReasoning"
    | "Reasoning" | "TaskProgress" ) as item -> Some item
  | _ -> None

(* The activity indicator gets a plain space on either
   side (`my-project <activity> Working`); all other
   adjacent items join with " | ". *)
let separator_from_previous item previous =
  match previous with
  | None -> ""
  | Some prev when prev = "Spinner" || item = "Spinner" -> " "
  | Some _ -> " | "

(* With a spinner, preview is the action-required title
   text; otherwise values join with separators, skipping
   valueless items without advancing previous; empty
   preview is None. *)
let preview_line_for_title_items ~has_spinner items values =
  if has_spinner then Some "action_required_title_text"
  else
    let preview, _previous =
      List.fold_left
        (fun (preview, previous) item ->
          match List.assoc_opt item values with
          | None -> (preview, previous)
          | Some value ->
              ( preview ^ separator_from_previous item previous
                ^ value,
                Some item ))
        ("", None) items
    in
    if preview = "" then None else Some preview

(* Parsing is all-or-nothing so preview/confirm never
   emit a partially interpreted ordering. *)
let parse_terminal_title_items ~parse ids =
  let rec loop acc = function
    | [] -> Some (List.rev acc)
    | id :: rest -> (
        match parse id with
        | Some item -> loop (item :: acc) rest
        | None -> None)
  in
  loop [] ids

(* Title picker skips unknown IDs, preserves configured
   order, fixed title/subtitle. *)
let terminal_title_setup_plan =
  ( "Configure Terminal Title",
    "Select which items to display in the terminal title.",
    [ "picker_items_skip_unknown_preserve_order";
      "list_keymap" ] )
