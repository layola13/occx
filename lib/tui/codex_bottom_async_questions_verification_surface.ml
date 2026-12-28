(* Async-question input/layout, user-verification prompt and
   status-surface preview surface.  Upstream:
   bottom_pane/async_questions/input.rs (10 residual
   declarations) and layout.rs (2), bottom_pane/
   user_verification.rs (10) and status_surface_preview.rs
   (10) non-test bodies at 52baeae.  Host composer/view
   effects are explicit plans; routing order, layout
   arithmetic and wording follow upstream.  ococ overlap:
   tui_dialog/tui_input shapes registered only; question,
   verification and preview policy are codex surface. *)

(* ---- async_questions/input.rs ---- *)

let handles_key_as_editing ~focus_is_notes ~composer_handles =
  focus_is_notes && composer_handles

(* other_selected: Other is the index past the named options. *)
let other_selected ~has_options ~selected ~options_len =
  has_options && selected = Some options_len

(* other_label: a saved draft (trimmed, 512-byte floor
   boundary, 128 graphemes) labels Other until it is
   selected; otherwise the placeholder. *)
let other_label ~other_selected ~draft_text ~placeholder
    ~truncate_graphemes =
  if other_selected then placeholder
  else
    match draft_text with
    | None -> placeholder
    | Some text ->
        (* Rust str::trim is Unicode White_Space, not
           OCaml String.trim (ASCII only). *)
        let text =
          Codex_markdown_table_render.trim_whitespace text
        in
        if text = "" then placeholder
        else
          let text =
            if String.length text > 512 then String.sub text 0 512
            else text
          in
          truncate_graphemes text 128

let focus_other ~options_len = options_len

type select_option_effect =
  | Save_current_draft
  | Clear_viewport_selection
  | Mark_unread_choice
  | Sync_composer_placeholder

(* select_option: changing selection resets the viewport
   anchor and marks the answer an unread choice. *)
let select_option ~current ~index =
  [ Save_current_draft ]
  @ (if current <> Some index then
       [ Clear_viewport_selection; Mark_unread_choice ]
     else [])
  @ [ Sync_composer_placeholder ]

type edit_effect =
  | Flush_pending_input
  | Snapshot_draft
  | Handle_composer_key
  | Restore_draft
  | Confirm_answer of bool

(* edit(): repeat-queue is swallowed; submit flushes pending
   input outside a paste burst; a submitted/queued result
   restores the pre-edit draft before confirming, preserving
   drafts until delivery accepts them. *)
let question_edit ~repeat_queue ~submit_pressed ~in_paste_burst
    ~result =
  if repeat_queue then []
  else
    (if submit_pressed && not in_paste_burst then [ Flush_pending_input ]
     else [])
    @ [ Snapshot_draft; Handle_composer_key ]
    @ (match result with
       | `Submitted -> [ Restore_draft; Confirm_answer false ]
       | `Queued -> [ Restore_draft; Confirm_answer true ]
       | `Other -> [])

(* other_prefix_width: full "› N. " prefix when it fits with
   two columns to spare, else a clamped 2. *)
let other_prefix_width ~options_len ~width =
  (* "›" is one column; the format is ›, space, digits, dot, space *)
  let full = String.length (string_of_int options_len) + 4 in
  if full + 2 <= width then full else min 2 (max 0 (width - 2))

type rect = { x : int; y : int; width : int; height : int }

let rect_bottom rect = rect.y + rect.height

(* other_input_area: inline input height clamped 1..8 and to
   the options area, anchored at its bottom. *)
let other_input_area ~options_area ~options_len ~inline_height =
  let prefix_width =
    other_prefix_width ~options_len ~width:options_area.width
  in
  let width = max 0 (options_area.width - prefix_width) in
  let height =
    min options_area.height (max 1 (min 8 (inline_height width)))
  in
  { x = options_area.x + prefix_width;
    y = rect_bottom options_area - height; width; height }

(* render_inline_options prefix: full numbered prefix or the
   bare marker when the margin is too narrow. *)
let inline_other_prefix ~options_len ~margin_width =
  let prefix = "› " ^ string_of_int options_len ^ ". " in
  let display_width = 2 + String.length (string_of_int options_len) + 2 in
  if margin_width < display_width then "› " else prefix

(* set_keymap / set_vim_enabled forward to the shared
   composer. *)
let set_keymap_effects = [ `Clone_keymap; `Set_composer_bindings ]
let set_vim_enabled_effect enabled = `Set_composer_vim enabled

(* Inline Other reserves Up/Down for choices; j/k retain
   their Vim behavior.  Default j/k start Other; explicit
   printable list remaps keep their meaning. *)
let list_key_routed ~printable ~remapped ~focus_is_notes ~is_up_down =
  ((not printable) || remapped)
  && ((not focus_is_notes) || is_up_down)

(* ---- async_questions/layout.rs ---- *)

let desired_spacers_between_sections = 2

type layout_sections = {
  progress_area : rect;
  question_area : rect;
  options_area : rect;
  show_option_tip : bool;
  notes_area : rect;
  footer_lines : int;
  spacer_after_input : int;
}

type layout_input = {
  area : rect;
  has_options : bool;
  question_line_count : int;
  full_options_height : int;
  footer_pref : int;
  footer_pref_with_tip : int;
  unanswered_count : int;
  other_selected : bool;
  preferred_notes_height : int;
}

(* layout_sections: tight layouts reserve freeform editing
   space; named choices require the complete prompt.  The
   footer gains the option tip only when everything cannot
   fit; spacers drop before content. *)
let layout_sections input =
  let area = input.area in
  let footer_pref =
    if
      input.has_options
      && input.question_line_count + input.full_options_height
         + input.footer_pref
         + (if input.unanswered_count > 1 then 1 else 0)
         + desired_spacers_between_sections
         > area.height
    then input.footer_pref_with_tip
    else input.footer_pref
  in
  let progress_pref = if input.unanswered_count > 1 then 1 else 0 in
  let min_notes = min (if input.has_options then 0 else 1) area.height in
  let available = max 0 (area.height - min_notes) in
  let question_height =
    min input.question_line_count
      (max 0 (available - if input.other_selected then 1 else 0))
  in
  let remaining = ref (max 0 (available - question_height)) in
  let options_height = ref 0 in
  let spacer_after_question = ref 0 in
  let spacer_after_options = ref 0 in
  let spacer_after_input = ref 0 in
  let progress_height = ref 0 in
  let footer_lines = ref 0 in
  let notes_height = ref 0 in
  if input.has_options then begin
    let min_options_height = min !remaining 1 in
    let reserved =
      footer_pref + progress_pref + desired_spacers_between_sections
    in
    options_height :=
      min input.full_options_height
        (max min_options_height (!remaining - reserved));
    remaining := !remaining - !options_height;
    progress_height := min progress_pref !remaining;
    remaining := !remaining - !progress_height;
    spacer_after_options := if !remaining > footer_pref then 1 else 0;
    remaining := !remaining - !spacer_after_options;
    footer_lines := min footer_pref !remaining;
    remaining := !remaining - !footer_lines;
    spacer_after_question := if !remaining > 0 then 1 else 0;
    remaining := !remaining - !spacer_after_question;
    options_height :=
      !options_height
      + min !remaining
          (max 0 (input.full_options_height - !options_height))
  end
  else begin
    let preferred_notes =
      min !remaining
        (max 0
           (max 1 (min 8 input.preferred_notes_height) - min_notes))
    in
    remaining := !remaining - preferred_notes;
    footer_lines := min footer_pref !remaining;
    remaining := !remaining - !footer_lines;
    progress_height := min progress_pref !remaining;
    remaining := !remaining - !progress_height;
    spacer_after_input := if !remaining > 0 then 1 else 0;
    remaining := !remaining - !spacer_after_input;
    spacer_after_question := if !remaining >= 1 then 1 else 0;
    notes_height :=
      min_notes + preferred_notes + !remaining - !spacer_after_question
  end;
  let y = ref area.y in
  let take_rows height =
    let rows = { x = area.x; y = !y; width = area.width; height } in
    y := !y + height;
    rows
  in
  let progress_area = take_rows !progress_height in
  let question_area = take_rows question_height in
  ignore (take_rows !spacer_after_question);
  let options_area = take_rows !options_height in
  ignore (take_rows !spacer_after_options);
  let notes_area = take_rows !notes_height in
  { progress_area; question_area; options_area;
    show_option_tip =
      !options_height > 0
      && !options_height < input.full_options_height;
    notes_area; footer_lines = !footer_lines;
    spacer_after_input = !spacer_after_input }

(* ---- user_verification.rs ---- *)

type user_verification_decision = Verify | Cancel

type user_verification_option = {
  label : string;
  decision : user_verification_decision;
  shortcuts : string list;
}

type view_completion = Accepted | Cancelled

type user_verification_state =
  | Prompt
  | Waiting
  | Complete of view_completion

type user_verification_request = {
  title : string;
  description : string;
  thread_label : string option;
  server_name : string;
  environment_id : string option;
  request_id : string;
}

(* user_verification_options: explicit approval always;
   this view does not share the approval overlay machine. *)
let user_verification_options ~approve_shortcuts ~cancel_shortcuts =
  [ { label = "Verify and approve"; decision = Verify;
      shortcuts = approve_shortcuts };
    { label = "Cancel this request"; decision = Cancel;
      shortcuts = cancel_shortcuts } ]

(* start_verification / cancel *)
let start_verification = (Waiting, Verify)

let verification_cancel state =
  match state with
  | Complete _ -> (state, None)
  | Prompt | Waiting -> (Complete Cancelled, Some Cancel)

(* apply_selection only acts in Prompt. *)
let apply_selection state options index =
  if state <> Prompt then (state, None)
  else
    match List.nth_opt options index with
    | Some { decision = Verify; _ } ->
        let state, decision = start_verification in
        (state, Some decision)
    | Some { decision = Cancel; _ } -> verification_cancel state
    | None -> (state, None)

type shortcut_decision =
  | Open_fullscreen
  | Cancel_shortcut
  | Swallowed_not_prompt
  | Apply_option of int
  | Not_handled

(* try_handle_shortcut order: fullscreen, cancel (any
   state), non-prompt swallow, option shortcuts. *)
let try_handle_shortcut ~state ~fullscreen_pressed ~cancel_pressed
    ~option_index =
  if fullscreen_pressed then Open_fullscreen
  else if cancel_pressed then Cancel_shortcut
  else if state <> Prompt then Swallowed_not_prompt
  else
    match option_index with
    | Some index -> Apply_option index
    | None -> Not_handled

(* matches_app_server_request: MCP elicitation for the same
   server and request id. *)
let matches_app_server_request request ~kind ~server_name ~request_id =
  kind = "McpElicitation" && server_name = request.server_name
  && request_id = request.request_id

let dismiss_app_server_request state ~matches =
  if matches then (Complete Accepted, true) else (state, false)

let verification_is_complete = function Complete _ -> true | _ -> false

(* program_status_blocked_kind: Auth while incomplete. *)
let verification_blocked_kind state =
  if verification_is_complete state then None else Some "auth"

(* request_details lines *)
let request_details request ~server_label =
  (match request.thread_label with
   | Some label -> [ "Thread: " ^ label; "" ]
   | None -> [])
  @ [ "Server: " ^ server_label; ""; request.description ]

(* waiting_view *)
let waiting_title = "Waiting for verification\226\128\166"
let waiting_cancel_hint = "to cancel this request"
let prompt_confirm_hint = "to confirm"
let prompt_cancel_hint = "to cancel"

(* ---- status_surface_preview.rs ---- *)

type preview_value = { text : string; is_placeholder : bool }

type status_surface_preview_data = {
  thread_id : string option;
  pull_request_url : string option;
  values : (string * preview_value) list;
}

let preview_placeholders =
  [ ("app_name", "codex"); ("project_name", "my-project");
    ("project_root", "my-project");
    ("current_dir", "~/my-project/subdir"); ("hostname", "my-host");
    ("status", "Working"); ("thread_name", "thread name");
    ("thread_title", "thread title");
    ("git_branch", "feat/awesome-feature");
    ("pull_request_number", "PR #123"); ("branch_changes", "+12 -3");
    ("permissions", "Workspace"); ("approval_mode", "on-request");
    ("context_remaining", "Context 0% left");
    ("context_used", "Context 0% used"); ("five_hour_limit", "primary 0%");
    ("weekly_limit", "secondary 0%"); ("codex_version", "0.0.0");
    ("context_window_size", "0 window"); ("used_tokens", "0 used");
    ("total_input_tokens", "0 in"); ("total_output_tokens", "0 out");
    ("thread_credits", "5.2 credits");
    ("estimated_thread_cost", "~$1.82");
    ("session_id", "550e8400-e29b-41d4"); ("fast_mode", "Fast");
    ("daybreak", "Daybreak off"); ("raw_output", "raw output");
    ("workspace_headline", "Workspace headline");
    ("model", "gpt-5.2-codex");
    ("model_with_reasoning", "gpt-5.2-codex medium");
    ("reasoning", "medium"); ("profile", "profile: <name>");
    ("provider", "provider: <id>"); ("task_progress", "Tasks 0/0") ]

let preview_data_default =
  { thread_id = None; pull_request_url = None;
    values =
      List.map
        (fun (item, text) -> (item, { text; is_placeholder = true }))
        preview_placeholders }

let preview_replace values item value =
  (item, value) :: List.remove_assoc item values

let set_live data item text =
  { data with
    values = preview_replace data.values item
               { text; is_placeholder = false } }

(* set_placeholder never overwrites a live value. *)
let set_placeholder data item text =
  match List.assoc_opt item data.values with
  | Some { is_placeholder = false; _ } -> data
  | _ ->
      { data with
        values = preview_replace data.values item
                   { text; is_placeholder = true } }

(* suppress_placeholder removes only placeholder values. *)
let suppress_placeholder data item =
  match List.assoc_opt item data.values with
  | Some { is_placeholder = true; _ } ->
      { data with values = List.remove_assoc item data.values }
  | _ -> data

let value_for data item =
  match List.assoc_opt item data.values with
  | Some value -> Some value.text
  | None -> None

let live_value_for data item =
  match List.assoc_opt item data.values with
  | Some { text; is_placeholder = false } -> Some text
  | _ -> None

type rate_limit_preview_copy = {
  copy_name : string;
  copy_description : string;
}

(* rate_limit_preview_copy prefix table, longest first. *)
let rate_limit_preview_copy value =
  let value =
    let rec strip i =
      if i < String.length value
         && (value.[i] = ' ' || value.[i] = '\t')
      then strip (i + 1)
      else String.sub value i (String.length value - i)
    in
    strip 0
  in
  let starts prefix =
    String.length value >= String.length prefix
    && String.sub value 0 (String.length prefix) = prefix
  in
  let copy name scope =
    Some
      { copy_name = name;
        copy_description =
          "Remaining usage on the " ^ scope
          ^ " usage limit (omitted when unavailable)" }
  in
  if starts "secondary usage " then copy "secondary-usage-limit" "secondary"
  else if starts "usage " then copy "usage-limit" "primary"
  else if starts "5h " then
    Some
      { copy_name = "five-hour-limit";
        copy_description =
          "Remaining usage on the 5-hour usage limit (omitted when unavailable)" }
  else if starts "daily " then copy "daily-limit" "daily"
  else if starts "weekly " then copy "weekly-limit" "weekly"
  else if starts "monthly " then copy "monthly-limit" "monthly"
  else if starts "annual " then copy "annual-limit" "annual"
  else None

let rate_limit_item_name data item fallback =
  match live_value_for data item with
  | Some value ->
      (match rate_limit_preview_copy value with
       | Some copy -> copy.copy_name
       | None -> fallback)
  | None -> fallback

(* picker_items: canonical, configured-first rows, deduped
   by id; rate-limit copy only for the two limit items. *)
let picker_items ~configured ~all_items =
  let seen = ref [] in
  let rows = ref [] in
  let add item enabled =
    if not (List.mem item !seen) then begin
      seen := item :: !seen;
      rows := (item, enabled) :: !rows
    end
  in
  List.iter (fun item -> add item true) configured;
  List.iter (fun item -> add item false) all_items;
  List.rev !rows

(* status_line_for_items segment collection; the PR link
   only rides along with a live PR number and URL. *)
let status_line_segments data items =
  List.filter_map
    (fun item ->
      match value_for data item with
      | Some value -> Some (item, value)
      | None -> None)
    items

let status_line_pr_url data =
  match live_value_for data "pull_request_number" with
  | Some _ -> data.pull_request_url
  | None -> None
