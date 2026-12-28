(* Async questions editor state, request-user-input layout,
   selection-row description layout and turn-end question
   container parsing surface.  Upstream:
   bottom_pane/async_questions/mod.rs (8 residual
   declarations), bottom_pane/request_user_input/layout.rs
   (8), bottom_pane/selection_row_layout.rs (8) and
   turn_end_questions.rs (8) non-test bodies at 52baeae.
   Host composer/Markdown effects are explicit inputs;
   layout arithmetic and validation follow upstream.
   ococ overlap: tui_dialog picker and tui_input editor
   shapes registered only; question policy is codex
   surface. *)

(* Upstream declarations transcribed: DraftAnswer, PendingQuestion, QuestionSubmission, AsyncQuestions,
   wrapped_question_lines, answer_height, save_visible_choice,
   other_placeholder, LayoutSections, spacer_rows, layout_sections,
   layout_with_options, layout_without_options, build_layout_areas,
   LayoutPlan, OptionsLayoutArgs, SelectionDescriptionLayout,
   is_narrow, should_hide_column, should_show_selected_below,
   combined_description, build_name_spans, append_shortcut,
   build_full_line, MARKER, TurnEndQuestion, TurnEndOption,
   container_name, container_markers, parse_body, content_indent,
   check_indent *)

(* ---- bottom_pane/async_questions/mod.rs ---- *)

let other_option_label = "Other"
let tip_separator = "   "
let desired_spacers_between_sections = 2

(* Focus alone leaves a question unanswered; explicit
   movement can select an off-viewport choice, ineligible
   until fully displayed (UnreadChoice). *)
type draft_answer =
  | Draft_empty
  | Draft_freeform
  | Draft_choice of string
  | Draft_unread_choice

type pending_question = {
  pq_message_id : string;
  pq_question_id : string;
  pq_title : string;
  pq_options : string list;
  pq_selected_idx : int option;
  pq_answer : draft_answer;
  pq_queue_answer : bool;
  pq_draft_text : string;
}

type question_submission = {
  qs_text : string;
  qs_question_ids : string list;
  qs_queued : bool;
}

type async_questions = {
  aq_pending : pending_question list;
  aq_current_idx : int;
  aq_expanded : bool;
  aq_seen_ids : string list;
  aq_answered_ids : string list;
  aq_has_queued_messages : bool;
  aq_delivery_enabled : bool;
  aq_submission : question_submission option;
  aq_queue_on_submit : bool;
  aq_choice_key : string option;
}

let async_questions_placeholder = "Type your answer"

let current_question questions =
  List.nth_opt questions.aq_pending questions.aq_current_idx

let progress_prefix_text questions =
  Printf.sprintf "%d of %d" (questions.aq_current_idx + 1)
    (List.length questions.aq_pending)

(* progress drops the "Questions · " prefix when narrow *)
let progress_text questions ~width =
  let count = progress_prefix_text questions in
  if width < String.length "Questions \xc2\xb7 " + String.length count
  then count
  else "Questions \xc2\xb7 " ^ count

let options_len question =
  List.length question.pq_options
  + if question.pq_options = [] then 0 else 1

let option_index_for_digit question ch =
  if ch < '1' || ch > '9' then None
  else
    let idx = Char.code ch - Char.code '1' in
    if idx < options_len question then Some idx else None

(* wrapped_question_lines renders the title Markdown at
   the viewport width; no current question, no lines. *)
let wrapped_question_lines questions ~render =
  match current_question questions with
  | None -> []
  | Some question -> render question.pq_title

let focus_is_notes question ~other_selected =
  question.pq_options = [] || other_selected

(* answer_height: named option rows plus a 1..8-row inline
   input (full width without options, prefix-narrowed for
   Other, absent otherwise). *)
let answer_height ~named_rows ~has_options ~other_selected
    ~input_height ~other_input_height =
  let clamp h = max 1 (min 8 h) in
  let input =
    if not has_options then clamp input_height
    else if other_selected then clamp other_input_height
    else 0
  in
  named_rows + input

(* save_visible_choice: only a fully-seen, non-blank
   selected option becomes the draft choice. *)
let save_visible_choice question ~fully_seen =
  match question.pq_selected_idx with
  | None -> (question, false)
  | Some index ->
      if not (fully_seen index) then (question, false)
      else
        (match List.nth_opt question.pq_options index with
         | Some label
           when Codex_markdown_table_render.trim_whitespace
                  label
                <> "" ->
             ({ question with pq_answer = Draft_choice label }, true)
         | _ -> (question, false))

(* Draft classification happens on page save, never per
   footer render: blank notes are Empty, else Freeform;
   an UnreadChoice page saves its visible choice. *)
let classify_saved_draft ~focus_notes ~draft_text ~answer =
  if focus_notes then
    if
      Codex_markdown_table_render.trim_whitespace draft_text
      = ""
    then Draft_empty
    else Draft_freeform
  else answer

(* other_placeholder disambiguates a real "Other" option *)
let other_placeholder options =
  if
    List.exists
      (fun label -> String.lowercase_ascii label = "other")
      options
  then "Other (write an answer)"
  else other_option_label

let composer_placeholder ~other_selected ~options =
  if other_selected then other_placeholder options
  else async_questions_placeholder

(* ---- bottom_pane/request_user_input/layout.rs ---- *)

type layout_plan = {
  lp_progress_height : int;
  lp_question_height : int;
  lp_spacer_after_question : int;
  lp_options_height : int;
  lp_spacer_after_options : int;
  lp_notes_height : int;
  lp_footer_lines : int;
}

type options_layout_args = {
  ola_available_height : int;
  ola_question_height : int;
  ola_options_height : int;
  ola_required_extra : int;
  ola_footer_pref : int;
  ola_notes_visible : bool;
}

type layout_sections = {
  ls_progress_height : int;
  ls_question_height : int;
  ls_options_height : int;
  ls_options_hidden : bool;
  ls_notes_height : int;
  ls_footer_lines : int;
  ls_paging_hint_in_footer : bool;
}

(* spacer_rows: the notes editor already separates choices
   from the footer. *)
let spacer_rows ~has_options ~notes_visible =
  if not has_options then 0
  else if notes_visible then 1
  else desired_spacers_between_sections

let min_composer_height = 3

(* layout_with_options: footer+progress reserved first;
   options shrink (to at least one row) to cover the
   required extra; notes take the remainder after footer
   and an optional question spacer. *)
let layout_with_options args =
  let max_options =
    max 0 (args.ola_available_height - args.ola_question_height)
  in
  let min_options = min max_options 1 in
  let options_height =
    max min_options (min args.ola_options_height max_options)
  in
  let remaining =
    max 0
      (args.ola_available_height - args.ola_question_height
       - options_height)
  in
  let options_height, remaining =
    if remaining < args.ola_required_extra then
      let deficit = args.ola_required_extra - remaining in
      let reduce_by =
        min deficit (max 0 (options_height - min_options))
      in
      (options_height - reduce_by, remaining + reduce_by)
    else (options_height, remaining)
  in
  let progress_height, remaining =
    if remaining > 0 then (1, remaining - 1) else (0, remaining)
  in
  if not args.ola_notes_visible then
    let spacer_after_options, remaining =
      if remaining > args.ola_footer_pref then (1, remaining - 1)
      else (0, remaining)
    in
    let footer_lines = min args.ola_footer_pref remaining in
    let remaining = remaining - footer_lines in
    { lp_progress_height = progress_height;
      lp_question_height = args.ola_question_height;
      lp_spacer_after_question = (if remaining > 0 then 1 else 0);
      lp_options_height = options_height;
      lp_spacer_after_options = spacer_after_options;
      lp_notes_height = 0; lp_footer_lines = footer_lines }
  else
    let footer_lines = min args.ola_footer_pref remaining in
    let remaining = remaining - footer_lines in
    let spacer_after_question, remaining =
      if remaining > min_composer_height then (1, remaining - 1)
      else (0, remaining)
    in
    { lp_progress_height = progress_height;
      lp_question_height = args.ola_question_height;
      lp_spacer_after_question = spacer_after_question;
      lp_options_height = options_height;
      lp_spacer_after_options = 0;
      lp_notes_height = remaining;
      lp_footer_lines = footer_lines }

(* layout_without_options: notes, footer, progress, then
   spare rows grow the notes editor. *)
let layout_without_options ~available_height ~question_height
    ~notes_pref_height ~footer_pref =
  let remaining = max 0 (available_height - question_height) in
  let notes_height = min notes_pref_height remaining in
  let remaining = remaining - notes_height in
  let footer_lines = min footer_pref remaining in
  let remaining = remaining - footer_lines in
  let progress_height, remaining =
    if remaining > 0 then (1, remaining - 1) else (0, remaining)
  in
  { lp_progress_height = progress_height;
    lp_question_height = question_height;
    lp_spacer_after_question = 0; lp_options_height = 0;
    lp_spacer_after_options = 0;
    lp_notes_height = notes_height + remaining;
    lp_footer_lines = footer_lines }

(* layout_sections prompt budget: reply controls and at
   least one prompt row stay visible; the paging hint is
   charged only once the question actually overflows. *)
let layout_sections ~area_height ~has_options ~notes_visible
    ~footer_pref ~notes_pref_height ~question_lines
    ~options_height ~paging_hint =
  let spacers = spacer_rows ~has_options ~notes_visible in
  let reserved =
    footer_pref + 1 + spacers
    + if notes_visible then notes_pref_height else 0
  in
  let prompt_budget =
    max 1
      (min
         (max 0
            (area_height - reserved
             - min options_height (area_height / 2)))
         (max 0 (area_height - 1)))
  in
  let extra_row = if paging_hint then 1 else 0 in
  let footer_pref = footer_pref + extra_row in
  let rows =
    if prompt_budget > 1 then prompt_budget - extra_row
    else prompt_budget
  in
  let question_height = min rows question_lines in
  let plan =
    if has_options then
      layout_with_options
        { ola_available_height = area_height;
          ola_question_height = question_height;
          ola_options_height = options_height;
          ola_required_extra = reserved + extra_row;
          ola_footer_pref = footer_pref;
          ola_notes_visible = notes_visible }
    else
      layout_without_options ~available_height:area_height
        ~question_height ~notes_pref_height ~footer_pref
  in
  { ls_progress_height = plan.lp_progress_height;
    ls_question_height = plan.lp_question_height;
    ls_options_height = plan.lp_options_height;
    ls_options_hidden =
      plan.lp_options_height > 0
      && plan.lp_options_height < options_height;
    ls_notes_height = plan.lp_notes_height;
    ls_footer_lines = plan.lp_footer_lines;
    ls_paging_hint_in_footer = paging_hint }

(* build_layout_areas stacks progress, question, spacer,
   options, spacer, notes from the top. *)
let build_layout_areas plan =
  let progress_y = 0 in
  let question_y = progress_y + plan.lp_progress_height in
  let options_y =
    question_y + plan.lp_question_height
    + plan.lp_spacer_after_question
  in
  let notes_y =
    options_y + plan.lp_options_height
    + plan.lp_spacer_after_options
  in
  (progress_y, question_y, options_y, notes_y)

(* ---- bottom_pane/selection_row_layout.rs ---- *)

type selection_description_layout =
  | Layout_columns
  | Hide_when_narrow of int
  | Selected_below_when_narrow of int

(* is_narrow *)
let is_narrow layout ~width ~desc_col =
  match layout with
  | Layout_columns -> false
  | Hide_when_narrow min_width
  | Selected_below_when_narrow min_width ->
      width - min desc_col width < min_width

let should_hide_column layout ~width ~desc_col =
  (match layout with Hide_when_narrow _ -> true | _ -> false)
  && is_narrow layout ~width ~desc_col

let should_show_selected_below layout ~width ~desc_col =
  (match layout with
   | Selected_below_when_narrow _ -> true
   | _ -> false)
  && is_narrow layout ~width ~desc_col

type selection_row = {
  sr_name : string;
  sr_description : string option;
  sr_disabled_reason : string option;
  sr_category_tag : string option;
  sr_display_shortcut : string option;
  sr_match_indices : int list;
}

(* combined_description *)
let combined_description row layout =
  match (row.sr_description, row.sr_disabled_reason) with
  | Some desc, Some reason ->
      Some (desc ^ " (disabled: " ^ reason ^ ")")
  | Some desc, None -> Some desc
  | None, Some reason ->
      (match layout with
       | Hide_when_narrow _ | Selected_below_when_narrow _ ->
           Some reason
       | Layout_columns -> Some ("disabled: " ^ reason))
  | None, None -> None

(* build_name_spans: grapheme-wise truncation with an
   ellipsis, matched chars bold, disabled suffix dim.
   (Byte-wise here; widths are host display widths.) *)
let build_name_spans row ~name_limit =
  let name = row.sr_name in
  let truncated = String.length name > name_limit in
  let shown =
    if truncated then String.sub name 0 (max 0 name_limit) else name
  in
  let spans =
    List.init (String.length shown) (fun i ->
        (String.make 1 shown.[i], List.mem i row.sr_match_indices))
  in
  spans
  @ (if truncated then [ ("\xe2\x80\xa6", false) ] else [])
  @ if row.sr_disabled_reason <> None then [ (" (disabled)", false) ]
    else []

(* append_shortcut wraps the shortcut in parentheses *)
let append_shortcut row spans =
  match row.sr_display_shortcut with
  | None -> spans
  | Some shortcut -> spans @ [ " ("; shortcut; ")" ]

(* build_full_line: category tags reserve their cells
   before name truncation; description pads to desc_col
   unless shown below; a tag at/before the prefix hides
   the name entirely. *)
let build_full_line row ~desc_col ~width ~layout ~prefix_width =
  let description =
    if desc_col > 0
       && not (should_show_selected_below layout ~width ~desc_col)
    then combined_description row layout
    else None
  in
  let metadata_col =
    match row.sr_category_tag with
    | Some tag ->
        let desired =
          if desc_col > 0 then desc_col
          else prefix_width + String.length row.sr_name + 2
        in
        Some (min desired (max 0 (width - String.length tag)))
    | None ->
        (match description with Some _ -> Some desc_col | None -> None)
  in
  let name_limit =
    match metadata_col with
    | Some column -> max 0 (column - 2 - prefix_width)
    | None -> max_int
  in
  let name_limit =
    if row.sr_category_tag <> None
       && String.length row.sr_name > name_limit
    then max 0 (name_limit - 1)
    else name_limit
  in
  let name_text =
    if row.sr_category_tag <> None
       && (match metadata_col with
           | Some column -> column <= prefix_width
           | None -> false)
    then ""
    else
      build_name_spans row ~name_limit
      |> List.map fst |> String.concat ""
  in
  let name_width = prefix_width + String.length name_text in
  let gap =
    match metadata_col with
    | Some column -> max 0 (column - name_width)
    | None -> 0
  in
  name_text
  ^ (match row.sr_display_shortcut with
     | Some shortcut -> " (" ^ shortcut ^ ")"
     | None -> "")
  ^ String.make gap ' '
  ^ (match row.sr_category_tag with
     | Some tag -> tag ^ if description <> None then " " else ""
     | None -> "")
  ^ Option.value description ~default:""

(* ---- turn_end_questions.rs ---- *)

let marker = ":::question_for_user"

type turn_end_option = {
  teo_label : string;
  teo_body : string option;
}

type turn_end_question = {
  teq_visible_range : int * int;
  teq_prompt : string;
  teq_description : string option;
  teq_options : turn_end_option list;
  teq_recommended_option_number : int option;
}

let is_name_byte c =
  (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
  || (c >= '0' && c <= '9') || c = '_' || c = '-'

(* Rust str::trim_start: Unicode White_Space, via the
   markdown table render bounds (lo is the first
   non-whitespace byte). *)
let trim_start_whitespace text =
  let lo, _ =
    Codex_markdown_table_render.trim_whitespace_bounds text
  in
  String.sub text lo (String.length text - lo)

(* container_name: unsupported labels and malformed
   attributes are recognized too (skipping them would
   renumber later questions); file citations are leaf
   directives, never containers. *)
let container_name line =
  let prefix = ":::" in
  if String.length line < 3 || String.sub line 0 3 <> prefix then
    None
  else
    let header = String.sub line 3 (String.length line - 3) in
    if header = ""
       || not
            ((header.[0] >= 'a' && header.[0] <= 'z')
             || (header.[0] >= 'A' && header.[0] <= 'Z'))
    then None
    else
      let rec take i =
        if i < String.length header && is_name_byte header.[i] then
          take (i + 1)
        else i
      in
      let length = take 0 in
      let name = String.sub header 0 length in
      if name = "codex-file-citation" then None
      else
        (* suffix.trim_start() only: trailing padding
           stays, so "{x} " does not end with '}'. *)
        let suffix =
          trim_start_whitespace
            (String.sub header length
               (String.length header - length))
        in
        let suffix_ok =
          suffix = ""
          || (String.length suffix >= 2
              && (suffix.[0] = '{' || suffix.[0] = '[')
              && (suffix.[String.length suffix - 1] = '}'
                  || suffix.[String.length suffix - 1] = ']'))
        in
        if name = "question_for_user" || suffix_ok then Some name
        else None

(* container_markers state machine over top-level lines:
   indent over 3, literal/protected ranges and nested
   list/quote content suppress markers; only an outdented
   closer ends a lazy continuation; a trailing partial
   marker counts as a question opener. *)
let container_marker_decision ~marker_text ~indent ~in_literal
    ~nested ~depth ~in_question ~partial =
  if indent > 3 || in_literal then `Suppress
  else if nested && (marker_text <> ":::" || indent >= 1) then
    `Suppress
  else if marker_text = ":::" then
    if depth > 0 then `Close_nested
    else if not in_question then `Suppress
    else `Close_question
  else
    let question =
      partial || container_name marker_text = Some "question_for_user"
    in
    if depth > 0 || ((not in_question) && not question) then
      `Open_nested
    else `Open_question

(* columns: chars (Unicode scalar values, not bytes);
   tabs advance to the next multiple of 4 *)
let indent_columns indent =
  List.fold_left
    (fun n cp -> if cp = 9 then n + 4 - n mod 4 else n + 1)
    0
    (Codex_fuzzy_match.codepoints indent)

(* content_indent (turn_end_questions.rs): first.trim_start()
   (Unicode White_Space), split_once([' ', '\t']), then
   content.trim_start(); empty content is None, otherwise
   columns of everything before the content. *)
let content_indent first =
  let trimmed = trim_start_whitespace first in
  let rec find_split i =
    if i >= String.length trimmed then None
    else if trimmed.[i] = ' ' || trimmed.[i] = '\t' then
      Some i
    else find_split (i + 1)
  in
  match find_split 0 with
  | None -> None
  | Some split ->
      let content =
        trim_start_whitespace
          (String.sub trimmed (split + 1)
             (String.length trimmed - split - 1))
      in
      if content = "" then None
      else
        Some
          (indent_columns
             (String.sub first 0
                (String.length first - String.length content)))

(* check_indent (turn_end_questions.rs):
   item.trim_end().lines(); continuation lines after
   skipping blank (Unicode-trim-empty) lines must have
   non-empty trim_start text aligned at or beyond the
   content indent, columns counting chars. *)
let check_indent item =
  let trimmed_end =
    Codex_markdown_table_render.trim_end_whitespace item
  in
  let raw_lines = String.split_on_char '\n' trimmed_end in
  let lines =
    List.mapi
      (fun i line ->
        if
          i < List.length raw_lines - 1
          && String.length line > 0
          && line.[String.length line - 1] = '\r'
        then String.sub line 0 (String.length line - 1)
        else line)
      raw_lines
  in
  match lines with
  | [] -> false
  | first :: rest ->
      (match content_indent first with
       | None -> false
       | Some indent ->
           let rec skip_blank = function
             | line :: xs
               when Codex_markdown_table_render.trim_whitespace
                      line
                    = "" ->
                 skip_blank xs
             | xs -> xs
           in
           List.for_all
             (fun line ->
               let text = trim_start_whitespace line in
               text <> ""
               && indent_columns
                    (String.sub line 0
                       (String.length line
                        - String.length text))
                  >= indent)
             (skip_blank rest))

(* parse_body validation: recommend attribute must parse
   and land in 1..=options; prompt non-empty after Rust
   Unicode trim; option labels unique and non-empty after
   the same trim; no reference definitions or unsupported
   blocks inside the body. *)
let parse_body_valid ~prompt ~labels ~recommended
    ~has_reference_definitions ~has_unsupported_block =
  Codex_markdown_table_render.trim_whitespace prompt <> ""
  && (not has_reference_definitions)
  && (not has_unsupported_block)
  && List.for_all
       (fun label ->
         Codex_markdown_table_render.trim_whitespace label
         <> "")
       labels
  && List.length labels
     = List.length (List.sort_uniq compare labels)
  && (match recommended with
      | None -> true
      | Some number -> number >= 1 && number <= List.length labels)

(* Option label/detail split (turn_end_questions.rs
   parse_body): text.trim_end().split_once('\n'),
   label.trim(), detail.lines().map(str::trim).join(" ")
   -- Rust Unicode White_Space trim throughout, and empty
   detail lines survive the join as extra spaces. *)
let split_option_text text =
  let trimmed_end =
    Codex_markdown_table_render.trim_end_whitespace text
  in
  match String.index_opt trimmed_end '\n' with
  | None ->
      ( Codex_markdown_table_render.trim_whitespace text,
        None )
  | Some split ->
      let label =
        Codex_markdown_table_render.trim_whitespace
          (String.sub trimmed_end 0 split)
      in
      let detail =
        String.sub trimmed_end (split + 1)
          (String.length trimmed_end - split - 1)
        |> String.split_on_char '\n'
        |> List.map
             Codex_markdown_table_render.trim_whitespace
        |> String.concat " "
      in
      (label, if detail = "" then None else Some detail)
