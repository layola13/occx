(* request_user_input / elicitation form surface (fix
   round seven): bottom-pane question form the turn
   worker blocks on, supplied to the integrator as
   turn_context.request_user_input. Upstream:
   bottom_pane/request_user_input/{mod,render}.rs and
   bottom_pane/mcp_server_elicitation.rs at 52baeae;
   frame verified against oracle 0.164.0-alpha.9 PTY
   (plan-mode mock turn, 80x24): "Question 1/2 (2
   unanswered)", numbered options with a description
   column, appended "None of the above" row, tab notes,
   left/right question navigation, esc interrupt, and
   the committed "Questions n/n answered" cell.
   ococ reuse (copy-style): tui_dialog picker shape. *)

type option_ = { option_label : string; option_description : string }

type question = {
  question_id : string;
  question_header : string;
  question_text : string;
  question_is_other : bool;
  question_is_secret : bool;
  question_options : option_ list;
}

type request = {
  request_questions : question list;
  request_is_blocking : bool;
}

type answer = { answer_id : string; answer_values : string list }

(* MCP server elicitation (mcp_server_elicitation.rs):
   form fields become questions; the integrator wires
   the MCP elicitation handler to
   turn_context.request_elicitation. *)
type elicitation_field = {
  field_name : string;
  field_title : string;
  field_description : string;
  field_required : bool;
  field_is_secret : bool;
  field_options : option_ list;
}

type elicitation_request = {
  elicitation_server : string;
  elicitation_message : string;
  elicitation_fields : elicitation_field list;
}

type elicitation_outcome =
  | Elicitation_accept of answer list
  | Elicitation_decline
  | Elicitation_cancel

let request_of_elicitation req =
  { request_questions =
      List.map
        (fun field ->
          { question_id = field.field_name;
            question_header =
              (if field.field_title = "" then field.field_name
               else field.field_title);
            question_text =
              (if field.field_description = "" then
                 req.elicitation_message
               else field.field_description);
            question_is_other = field.field_options = [];
            question_is_secret = field.field_is_secret;
            question_options = field.field_options })
        req.elicitation_fields;
    request_is_blocking = true }

type state = {
  questions : question list;
  index : int;
  selected : int;
  answers : (string * string list) list;
  notes : string;
  notes_active : bool;
  free_text : string;
}

type outcome =
  | Continue of state
  | Submit of answer list
  | Cancel

let none_label = "None of the above"
let none_description = "Optionally, add details in notes (tab)"

let create request =
  { questions = request.request_questions;
    index = 0;
    selected = 0;
    answers = [];
    notes = "";
    notes_active = false;
    free_text = "" }

let current state = List.nth_opt state.questions state.index

let option_rows question =
  question.question_options
  @ [ { option_label = none_label;
        option_description = none_description } ]

let unanswered state =
  List.length state.questions - List.length state.answers

let lines ~width state =
  match current state with
  | None -> []
  | Some question ->
      let total = List.length state.questions in
      let header =
        Printf.sprintf "  Question %d/%d (%d unanswered)"
          (state.index + 1) total (unanswered state)
      in
      let submit_hint =
        if state.index + 1 >= total then "enter to submit all"
        else "enter to submit answer"
      in
      let hint =
        "  tab to add notes | " ^ submit_hint
        ^ " | \xe2\x86\x90/\xe2\x86\x92 to navigate questions"
      in
      let body =
        if question.question_options = [] then
          let shown =
            if question.question_is_secret then
              String.make (String.length state.free_text) '*'
            else state.free_text
          in
          [ "  \xe2\x80\xba "
            ^ (if shown = "" then "Type your answer" else shown) ]
        else
          let rows = option_rows question in
          let label_width =
            List.fold_left
              (fun acc row ->
                max acc (Codex_text.display_width row.option_label))
              0 rows
            + 2
          in
          List.mapi
            (fun i row ->
              let marker =
                if i = state.selected then "  \xe2\x80\xba " else "    "
              in
              let numbered =
                Printf.sprintf "%d. %s" (i + 1) row.option_label
              in
              if row.option_description = "" then marker ^ numbered
              else
                marker
                ^ Codex_text.pad_to_width numbered (label_width + 3)
                ^ row.option_description)
            rows
      in
      let notes_lines =
        if state.notes_active || state.notes <> "" then
          [ ""; "  Notes: " ^ state.notes ]
        else []
      in
      [ header; "  " ^ question.question_text; "" ]
      @ body @ notes_lines
      @ [ ""; hint; "  esc to interrupt" ]
      |> List.map (fun line -> Codex_text.truncate_to_width line width)

let record_answer state values =
  match current state with
  | None -> state
  | Some question ->
      { state with
        answers =
          (question.question_id, values)
          :: List.remove_assoc question.question_id state.answers;
        notes = "";
        notes_active = false;
        free_text = "";
        selected = 0 }

let submit_all state =
  Submit
    (List.map
       (fun question ->
         { answer_id = question.question_id;
           answer_values =
             Option.value
               (List.assoc_opt question.question_id state.answers)
               ~default:[] })
       state.questions)

let advance state values =
  let state = record_answer state values in
  if state.index + 1 >= List.length state.questions then
    submit_all state
  else Continue { state with index = state.index + 1 }

let backspace text =
  if text = "" then text
  else String.sub text 0 (String.length text - 1)

let handle_key state (ev : Codex_key.event) : outcome =
  let open Codex_key in
  match current state with
  | None -> Cancel
  | Some question ->
      let rows = option_rows question in
      let count =
        if question.question_options = [] then 1 else List.length rows
      in
      if ev.code = Esc then Cancel
      else if ev.code = Tab then
        Continue { state with notes_active = not state.notes_active }
      else if ev.code = Enter then
        if question.question_options = [] then
          let values =
            if state.free_text = "" then [] else [ state.free_text ]
          in
          advance state values
        else
          let row = List.nth rows state.selected in
          let values =
            if row.option_label = none_label then
              if state.notes = "" then [] else [ state.notes ]
            else if state.notes = "" then [ row.option_label ]
            else [ row.option_label; state.notes ]
          in
          advance state values
      else if ev.code = Down || ev = plain (Char 'j') then
        Continue
          { state with selected = min (state.selected + 1) (count - 1) }
      else if ev.code = Up || ev = plain (Char 'k') then
        Continue { state with selected = max 0 (state.selected - 1) }
      else if ev.code = Right then
        Continue
          { state with
            index =
              min (state.index + 1)
                (List.length state.questions - 1);
            selected = 0 }
      else if ev.code = Left then
        Continue
          { state with index = max 0 (state.index - 1); selected = 0 }
      else if ev.code = Backspace then
        if state.notes_active then
          Continue { state with notes = backspace state.notes }
        else Continue { state with free_text = backspace state.free_text }
      else
        match ev.code with
        | Char c
          when ev.modifiers = no_mods || ev.modifiers = shift ->
            if state.notes_active then
              Continue { state with notes = state.notes ^ String.make 1 c }
            else if question.question_options = [] then
              Continue
                { state with free_text = state.free_text ^ String.make 1 c }
            else if c >= '1' && c <= '9' then
              let i = Char.code c - Char.code '1' in
              if i < count then Continue { state with selected = i }
              else Continue state
            else Continue state
        | Text text when ev.modifiers = no_mods ->
            if state.notes_active then
              Continue { state with notes = state.notes ^ text }
            else if question.question_options = [] then
              Continue { state with free_text = state.free_text ^ text }
            else Continue state
        | _ -> Continue state

(* Committed transcript cell after submission. *)
let answered_cell_text request answers =
  let total = List.length request.request_questions in
  let answered =
    List.length
      (List.filter (fun a -> a.answer_values <> []) answers)
  in
  let rows =
    List.concat_map
      (fun question ->
        let values =
          match
            List.find_opt
              (fun a -> a.answer_id = question.question_id)
              answers
          with
          | Some answer -> answer.answer_values
          | None -> []
        in
        [ "  \xe2\x80\xa2 " ^ question.question_text;
          "    answer: "
          ^ (if values = [] then "(none)"
             else String.concat ", " values) ])
      request.request_questions
  in
  String.concat "\n"
    (Printf.sprintf "\xe2\x80\xa2 Questions %d/%d answered" answered
       total
     :: rows)
