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
  selected : int option;
    (* None after backspace clears the selection
       (oracle ask14b: marker + tab hint disappear) *)
  answers : (string * string list) list;
  notes : string;
  notes_active : bool;
  free_text : string;
  drafts : (string * (int option * string * string)) list;
    (* per-question draft restore on h/l/left/right
       navigation (move_question save/restore draft) *)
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
    selected = Some 0;
    answers = [];
    notes = "";
    notes_active = false;
    free_text = "";
    drafts = [] }

let current state = List.nth_opt state.questions state.index

(* Upstream appends the OTHER row only when is_other
   (request_user_input/mod.rs option_rows); always
   appending invented a "None of the above" answer the
   model never offered. *)
let option_rows question =
  if question.question_is_other && question.question_options <> []
  then
    question.question_options
    @ [ { option_label = none_label;
          option_description = none_description } ]
  else question.question_options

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
                if state.selected = Some i then "  \xe2\x80\xba "
                else "    "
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
      (* Notes editor (alpha oracle PTY fix round twelve):
         Enter on "None of the above" or Tab opens it:
         blank, "  › Add notes" placeholder (typed text
         replaces it), blank, clear/submit hint; no esc
         line while editing. *)
      if state.notes_active then
        [ header; "  " ^ question.question_text; "" ]
        @ body
        @ [ "";
            "  \xe2\x80\xba "
            ^ (if state.notes = "" then "Add notes"
               else state.notes);
            "";
            "  tab or esc to clear notes | " ^ submit_hint ]
        |> List.map (fun line ->
               Codex_text.truncate_to_width line width)
      else if state.selected = None
              && question.question_options <> []
      then
        [ header; "  " ^ question.question_text; "" ]
        @ body
        @ [ "";
            "  " ^ submit_hint
            ^ " | \xe2\x86\x90/\xe2\x86\x92 to navigate questions | esc to interrupt" ]
        |> List.map (fun line -> Codex_text.truncate_to_width line width)
      else
        [ header; "  " ^ question.question_text; "" ]
        @ body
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
        free_text = "" }

let save_draft state =
  match current state with
  | None -> state
  | Some question ->
      { state with
        drafts =
          ( question.question_id,
            (state.selected, state.notes, state.free_text) )
          :: List.remove_assoc question.question_id state.drafts }

let restore_draft state =
  match current state with
  | None -> state
  | Some question -> (
      match List.assoc_opt question.question_id state.drafts with
      | Some (selected, notes, free_text) ->
          { state with
            selected; notes; free_text; notes_active = false }
      | None ->
          { state with
            selected = Some 0; notes = ""; free_text = "";
            notes_active = false })

let move_question state next =
  let total = List.length state.questions in
  if total = 0 then state
  else
    let state = save_draft state in
    let index =
      if next then (state.index + 1) mod total
      else (state.index - 1 + total) mod total
    in
    restore_draft { state with index }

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
  let state = record_answer (save_draft state) values in
  if state.index + 1 >= List.length state.questions then
    submit_all state
  else
    Continue
      (restore_draft { state with index = state.index + 1 })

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
      let values_for row =
        (* notes encode as "user_note: <text>" entries
           (request_user_input/mod.rs answer_list) *)
        if row.option_label = none_label then
          (* upstream answer_list keeps the OTHER label
             itself, note appended (oracle askother17:
             answer: None of the above + note line) *)
          if state.notes = "" then [ none_label ]
          else [ none_label; "user_note: " ^ state.notes ]
        else if state.notes = "" then [ row.option_label ]
        else [ row.option_label; "user_note: " ^ state.notes ]
      in
      let submit_selected () =
        match state.selected with
        | None -> Continue state
        | Some selected ->
            let row = List.nth rows selected in
            if row.option_label = none_label
               && not state.notes_active
            then Continue { state with notes_active = true }
            else advance state (values_for row)
      in
      (* Notes editor keys (alpha oracle): esc/tab clear
         notes instead of interrupting; Enter on the
         "None of the above" row opens the editor rather
         than submitting; printable keys (incl. j/k) type
         into notes / free text. Option navigation wraps
         (move_up/down_wrap), h/l + left/right +
         ctrl-p/n + page keys move between questions
         with wrap (move_question), space commits the
         answer in place, backspace clears selection +
         answer, digits select and advance (ask14b). *)
      if ev.code = Esc then
        if state.notes_active then
          Continue { state with notes = ""; notes_active = false }
        else Cancel
      else if ev.code = Tab then
        if state.notes_active then
          Continue { state with notes = ""; notes_active = false }
        else Continue { state with notes_active = true }
      else if ev.code = Enter then
        if question.question_options = [] then
          let values =
            if state.free_text = "" then [] else [ state.free_text ]
          in
          advance state values
        else submit_selected ()
      else if
        (ev.code = Down
         || (ev = plain (Char 'j') && not state.notes_active))
        && question.question_options <> []
      then
        Continue
          { state with
            selected =
              Some
                (match state.selected with
                 | None -> 0
                 | Some selected -> (selected + 1) mod count) }
      else if
        (ev.code = Up
         || (ev = plain (Char 'k') && not state.notes_active))
        && question.question_options <> []
      then
        Continue
          { state with
            selected =
              Some
                (match state.selected with
                 | None -> count - 1
                 | Some selected ->
                     (selected - 1 + count) mod count) }
      else if
        (ev.code = Right || ev.code = Page_down
         || ev = with_ctrl (Char 'n')
         || (ev = plain (Char 'l') && not state.notes_active
             && question.question_options <> []))
        && not state.notes_active
      then Continue (move_question state true)
      else if
        (ev.code = Left || ev.code = Page_up
         || ev = with_ctrl (Char 'p')
         || (ev = plain (Char 'h') && not state.notes_active
             && question.question_options <> []))
        && not state.notes_active
      then Continue (move_question state false)
      else if
        ev = plain (Char ' ') && not state.notes_active
        && question.question_options <> []
      then
        (match state.selected with
         | None -> Continue state
         | Some selected ->
             let row = List.nth rows selected in
             Continue (record_answer state (values_for row)))
      else if ev.code = Backspace || ev.code = Delete then
        if state.notes_active then
          Continue { state with notes = backspace state.notes }
        else if question.question_options <> [] then
          Continue
            { state with
              selected = None;
              answers =
                List.remove_assoc question.question_id
                  state.answers }
        else
          Continue
            { state with free_text = backspace state.free_text }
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
              if i < count then
                let row = List.nth rows i in
                if row.option_label = none_label then
                  Continue
                    { state with
                      selected = Some i; notes_active = true }
                else
                  advance { state with selected = Some i }
                    (values_for row)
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
        (* split_request_user_input_answer: options each
           get an answer line, the user_note entry a note
           line (answer line when no options); missing
           answers mark the question "(unanswered)" *)
        if values = [] then
          [ "  \xe2\x80\xa2 " ^ question.question_text
            ^ " (unanswered)" ]
        else if question.question_is_secret then
          [ "  \xe2\x80\xa2 " ^ question.question_text;
            "    answer: \xe2\x80\xa2\xe2\x80\xa2\xe2\x80\xa2\xe2\x80\xa2\xe2\x80\xa2\xe2\x80\xa2" ]
        else
          let options, note =
            List.fold_left
              (fun (options, note) entry ->
                if String.length entry >= 11
                   && String.sub entry 0 11 = "user_note: "
                then
                  ( options,
                    Some
                      (String.sub entry 11
                         (String.length entry - 11)) )
                else (options @ [ entry ], note))
              ([], None) values
          in
          ("  \xe2\x80\xa2 " ^ question.question_text)
          :: List.map (fun option -> "    answer: " ^ option)
               options
          @ (match note with
             | None -> []
             | Some note ->
                 [ (if question.question_options = [] then
                      "    answer: "
                    else "    note: ")
                   ^ note ]))
      request.request_questions
  in
  String.concat "\n"
    (Printf.sprintf "\xe2\x80\xa2 Questions %d/%d answered" answered
       total
     :: rows)

(* ---- integrator supply helpers (entry 7) ----
   The tools runtime receives request_user_input
   arguments as JSON and must return the answers as
   JSON function_call_output; these converters keep
   that wiring one call on the root side. *)

type json =
  | JNull
  | JBool of bool
  | JNum of float
  | JStr of string
  | JArr of json list
  | JObj of (string * json) list

let parse_json text =
  let n = String.length text in
  let pos = ref 0 in
  let skip () =
    while
      !pos < n
      && (text.[!pos] = ' ' || text.[!pos] = '\n'
          || text.[!pos] = '\t' || text.[!pos] = '\r')
    do
      incr pos
    done
  in
  let rec value () =
    skip ();
    if !pos >= n then None
    else
      match text.[!pos] with
      | '{' ->
          incr pos;
          let rec fields acc =
            skip ();
            if !pos < n && text.[!pos] = '}' then (
              incr pos;
              Some (JObj (List.rev acc)))
            else
              match value () with
              | Some (JStr key) ->
                  skip ();
                  if !pos < n && text.[!pos] = ':' then (
                    incr pos;
                    match value () with
                    | Some v ->
                        skip ();
                        if !pos < n && text.[!pos] = ',' then
                          incr pos;
                        fields ((key, v) :: acc)
                    | None -> None)
                  else None
              | _ -> None
          in
          fields []
      | '[' ->
          incr pos;
          let rec items acc =
            skip ();
            if !pos < n && text.[!pos] = ']' then (
              incr pos;
              Some (JArr (List.rev acc)))
            else
              match value () with
              | Some v ->
                  skip ();
                  if !pos < n && text.[!pos] = ',' then incr pos;
                  items (v :: acc)
              | None -> None
          in
          items []
      | '"' -> (
          incr pos;
          let buf = Buffer.create 32 in
          let rec chars () =
            if !pos >= n then None
            else
              match text.[!pos] with
              | '"' ->
                  incr pos;
                  Some (JStr (Buffer.contents buf))
              | '\\' when !pos + 1 < n ->
                  let esc = text.[!pos + 1] in
                  pos := !pos + 2;
                  (match esc with
                   | 'n' -> Buffer.add_char buf '\n'
                   | 't' -> Buffer.add_char buf '\t'
                   | 'r' -> Buffer.add_char buf '\r'
                   | 'b' -> Buffer.add_char buf '\b'
                   | 'f' -> Buffer.add_char buf '\012'
                   | 'u' when !pos + 4 <= n ->
                       let hex =
                         String.sub text !pos 4
                       in
                       pos := !pos + 4;
                       (match int_of_string_opt ("0x" ^ hex) with
                        | Some cp when cp < 0x80 ->
                            Buffer.add_char buf (Char.chr cp)
                        | Some cp ->
                            (* UTF-8 encode (BMP; surrogate
                               pairs pass through as two
                               codepoints, registered) *)
                            if cp < 0x800 then (
                              Buffer.add_char buf
                                (Char.chr (0xc0 lor (cp lsr 6)));
                              Buffer.add_char buf
                                (Char.chr
                                   (0x80 lor (cp land 0x3f))))
                            else (
                              Buffer.add_char buf
                                (Char.chr (0xe0 lor (cp lsr 12)));
                              Buffer.add_char buf
                                (Char.chr
                                   (0x80
                                    lor ((cp lsr 6) land 0x3f)));
                              Buffer.add_char buf
                                (Char.chr
                                   (0x80 lor (cp land 0x3f))))
                        | None -> ())
                   | c -> Buffer.add_char buf c);
                  chars ()
              | c ->
                  Buffer.add_char buf c;
                  incr pos;
                  chars ()
          in
          chars ())
      | 't' when !pos + 4 <= n && String.sub text !pos 4 = "true" ->
          pos := !pos + 4;
          Some (JBool true)
      | 'f'
        when !pos + 5 <= n && String.sub text !pos 5 = "false" ->
          pos := !pos + 5;
          Some (JBool false)
      | 'n' when !pos + 4 <= n && String.sub text !pos 4 = "null" ->
          pos := !pos + 4;
          Some JNull
      | _ ->
          let start = !pos in
          while
            !pos < n
            && (let c = text.[!pos] in
                (c >= '0' && c <= '9') || c = '-' || c = '+'
                || c = '.' || c = 'e' || c = 'E')
          do
            incr pos
          done;
          if !pos = start then None
          else
            Option.map
              (fun f -> JNum f)
              (float_of_string_opt
                 (String.sub text start (!pos - start)))
  in
  value ()

let json_field obj name =
  match obj with
  | JObj fields -> List.assoc_opt name fields
  | _ -> None

let json_string obj name =
  match json_field obj name with
  | Some (JStr s) -> s
  | _ -> ""

let json_bool obj name =
  match json_field obj name with
  | Some (JBool b) -> b
  | _ -> false

(* request_user_input tool arguments:
   {"questions":[{id,header,question,isOther,options:
   [{label,description}]}],"isBlocking":bool} *)
let request_of_args_json text =
  match parse_json text with
  | Some ((JObj _) as obj) -> (
      match json_field obj "questions" with
      | Some (JArr questions) ->
          Some
            { request_questions =
                List.map
                  (fun q ->
                    { question_id = json_string q "id";
                      question_header = json_string q "header";
                      question_text = json_string q "question";
                      question_is_other = json_bool q "isOther";
                      question_is_secret =
                        json_bool q "isSecret";
                      question_options =
                        (match json_field q "options" with
                         | Some (JArr options) ->
                             List.map
                               (fun o ->
                                 { option_label =
                                     json_string o "label";
                                   option_description =
                                     json_string o "description" })
                               options
                         | _ -> []) })
                  questions;
              (* legacy missing isBlocking defaults to
                 true (request_user_input.rs Wire
                 deserialize unwrap_or(true)) *)
              request_is_blocking =
                (match json_field obj "isBlocking" with
                 | Some (JBool blocking) -> blocking
                 | _ -> true) }
      | _ -> None)
  | _ -> None

let json_escape text =
  let buf = Buffer.create (String.length text + 8) in
  String.iter
    (fun c ->
      match c with
      | '"' -> Buffer.add_string buf "\\\""
      | '\\' -> Buffer.add_string buf "\\\\"
      | '\n' -> Buffer.add_string buf "\\n"
      | '\r' -> Buffer.add_string buf "\\r"
      | '\t' -> Buffer.add_string buf "\\t"
      | c when Char.code c < 0x20 ->
          Buffer.add_string buf
            (Printf.sprintf "\\u%04x" (Char.code c))
      | c -> Buffer.add_char buf c)
    text;
  Buffer.contents buf

(* RequestUserInputResponse function_call_output:
   {"answers":{"<id>":{"answers":[...]}}} *)
let answers_to_json answers =
  let entries =
    List.map
      (fun answer ->
        Printf.sprintf "\"%s\":{\"answers\":[%s]}"
          (json_escape answer.answer_id)
          (String.concat ","
             (List.map
                (fun v -> "\"" ^ json_escape v ^ "\"")
                answer.answer_values)))
      answers
  in
  "{\"answers\":{" ^ String.concat "," entries ^ "}}"

(* MCP elicitation outcome JSON:
   {"action":"accept","content":{...}} /
   {"action":"decline"} / {"action":"cancel"} *)
let outcome_to_json = function
  | Elicitation_accept answers ->
      let entries =
        List.map
          (fun answer ->
            Printf.sprintf "\"%s\":\"%s\""
              (json_escape answer.answer_id)
              (json_escape
                 (String.concat ", " answer.answer_values)))
          answers
      in
      "{\"action\":\"accept\",\"content\":{"
      ^ String.concat "," entries ^ "}}"
  | Elicitation_decline -> "{\"action\":\"decline\"}"
  | Elicitation_cancel -> "{\"action\":\"cancel\"}"
