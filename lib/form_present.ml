(* Form presentation seam (form.ts Form.ask + tui FormPrompt):
   the core form service blocks the asking tool until the attached
   surface answers. The TUI installs a presenter that renders the
   form as a dialog over the session; without one (serve, run,
   mini) the caller falls back to its own surface handling.
   Before this seam the TUI fell through to a cooked-terminal
   prompt while notty owned stdin in raw mode, so provider
   selection (websearch) and question forms hung invisibly. *)

type field = {
  key : string;
  title : string option;
  description : string option;
  type_ : string;
  required : bool;
  custom : bool;
  default : string option;
  options : (string * string * string option) list;
}

type outcome =
  | Answered of (string * Json.t) list
  | Cancelled

type presenter =
  session_id:string option ->
  title:string ->
  fields:field list ->
  timeout_ms:int option ->
  outcome option

let presenter : presenter option ref = ref None

let present ~session_id ~title ~fields ~timeout_ms =
  match !presenter with
  | None -> None
  | Some present -> present ~session_id ~title ~fields ~timeout_ms

(* routes/session/form.tsx FormPrompt view state: the form
   replaces the prompt in the session route (not a dialog).
   Single boolean/options field submits directly; multi-field
   forms get field tabs plus a Submit review tab. [custom] is
   form.tsx store.custom: the per-field custom-answer text,
   kept across tab switches and option picks; [text] is the
   current field's textarea buffer (textual or custom edit). *)
type view = {
  view_title : string;
  view_fields : field list;
  tab : int; (* fields index, or List.length fields = review *)
  answers : (string * Json.t) list;
  custom : (string * string) list;
  selected : int;
  editing : bool; (* custom-answer textarea focused *)
  text : string; (* textual / custom input *)
  error : string;
  review_scroll : int; (* Submit review scrollbox offset, rows *)
}

type view_key =
  | Tab_key
  | Shift_tab_key
  | Left_key
  | Right_key
  | Up_key
  | Down_key
  | Enter_key
  | Space_key
  | Escape_key
  | Ctrl_c_key
  | Ctrl_d_key
  | Backspace_key
  | Char_key of string

let textual (field : field) =
  field.type_ = "number" || field.type_ = "integer"
  || (field.type_ = "string" && field.options = [])

let rows (field : field) =
  if field.type_ = "boolean" then
    [ (Json.Bool true, "Yes", None); (Json.Bool false, "No", None) ]
  else
    List.map
      (fun (value, label, description) ->
        (Json.String value, label, description))
      field.options

let has_custom (field : field) =
  field.custom
  && (field.type_ = "multiselect"
     || (field.type_ = "string" && field.options <> []))

(* form.tsx single memo: only a lone boolean or string-with-options
   field submits directly. A lone multiselect/textual field (e.g. a
   question with multiple=true) still gets field tabs plus the
   Submit review tab, so the user confirms once more at the end. *)
let single view =
  match view.view_fields with
  | [ field ] ->
      field.type_ = "boolean"
      || (field.type_ = "string" && field.options <> [])
  | _ -> false

let confirm view = view.tab >= List.length view.view_fields

let current_field view = List.nth_opt view.view_fields view.tab

let answer_of view key = List.assoc_opt key view.answers

let custom_input view (field : field) =
  Option.value (List.assoc_opt field.key view.custom) ~default:""

let set_custom view key value =
  {
    view with
    custom =
      (key, value) :: List.filter (fun (k, _) -> k <> key) view.custom;
  }

(* form.tsx rows memo: a multiselect answer carrying values
   outside the configured options (defaults, earlier custom
   picks) grows extra rows for them, except the value currently
   held in the custom input, which the custom row represents. *)
let rows_of view (field : field) =
  let configured = rows field in
  if field.type_ <> "multiselect" then configured
  else
    match answer_of view field.key with
    | Some (Json.Array values) ->
        let known =
          List.map (fun (value, _, _) -> value) configured
        in
        (* ui/form.rs rows(): the extra row is dropped only for
           the value the custom map actually holds -- an unset
           custom does not hide an empty-string answer row *)
        let custom = List.assoc_opt field.key view.custom in
        let extra =
          List.filter_map
            (fun value ->
              match value with
              | Json.String item
                when (not (List.mem value known))
                     && custom <> Some item ->
                  Some (value, item, None)
              | _ -> None)
            values
        in
        configured @ extra
    | _ -> configured

let field_of view key =
  List.find_opt (fun (field : field) -> field.key = key) view.view_fields

(* form.tsx answer(): an empty multiselect answer on an optional
   field is stored as undefined (omitted from the reply), not []. *)
let set_answer view key value =
  let drop =
    match (field_of view key, value) with
    | Some field, Json.Array [] ->
        field.type_ = "multiselect" && not field.required
    | _ -> false
  in
  {
    view with
    answers =
      (if drop then [] else [ (key, value) ])
      @ List.filter (fun (k, _) -> k <> key) view.answers;
    error = "";
  }

let remove_answer view key =
  {
    view with
    answers = List.filter (fun (k, _) -> k <> key) view.answers;
    error = "";
  }

let field_label (field : field) =
  Option.value field.title ~default:field.key

(* util/form.ts formSelected: array answers select row 0; an
   unmatched string answer on a custom field selects the custom
   row; anything else unmatched selects row 0. *)
let selected_for view (field : field) =
  match answer_of view field.key with
  | None | Some (Json.Array _) -> 0
  | Some value ->
      let rec find i = function
        | [] ->
            (* formSelected: only a custom *string* answer lands
               on the custom row; any other unmatched value
               selects the first row *)
            if has_custom field
               && (match value with Json.String _ -> true | _ -> false)
            then List.length (rows_of view field)
            else 0
        | (row_value, _, _) :: rest ->
            if row_value = value then i else find (i + 1) rest
      in
      find 0 (rows_of view field)

let text_for view (field : field) =
  if textual field then
    match List.assoc_opt field.key view.custom with
    | Some text -> text
    | None -> (
        match answer_of view field.key with
        | Some (Json.String value) -> value
        | Some (Json.Number value) -> value
        | _ -> Option.value field.default ~default:"")
  else custom_input view field

let focus_tab view tab =
  let count = List.length view.view_fields in
  (* form.tsx tabs(): a single field has one tab, so tab/left/
     right navigation stays on it instead of reaching review *)
  let tab =
    if single view then 0
    else ((tab mod (count + 1)) + count + 1) mod (count + 1)
  in
  let view = { view with tab; editing = false; error = ""; review_scroll = 0 } in
  match current_field view with
  | None -> view
  | Some field ->
      {
        view with
        selected = selected_for view field;
        text = text_for view field;
      }

let create_view ~title ~fields =
  let answers =
    List.filter_map
      (fun (field : field) ->
        match field.default with
        | None -> None
        | Some default ->
            if field.type_ = "boolean" then
              Some (field.key, Json.Bool (default = "true"))
            else if textual field && field.type_ <> "string" then
              Some (field.key, Json.Number default)
            else Some (field.key, Json.String default))
      fields
  in
  (* util/form.ts formInitialValues custom: a string-options
     custom field whose default is not a configured option
     starts with that default in the custom input. *)
  let custom =
    List.filter_map
      (fun (field : field) ->
        match field.default with
        | Some default
          when field.type_ = "string" && field.options <> []
               && field.custom
               && not
                    (List.exists
                       (fun (value, _, _) -> value = default)
                       field.options) ->
            Some (field.key, default)
        | _ -> None)
      fields
  in
  focus_tab
    {
      view_title = title;
      view_fields = fields;
      tab = 0;
      answers;
      custom;
      selected = 0;
      editing = false;
      text = "";
      error = "";
      review_scroll = 0;
    }
    0

(* util/form.ts formValidateValue, over the field data this
   presenter carries (length/pattern/format/range constraints
   are not part of [field]; see form_elicitation). *)
let validate_field view (field : field) =
  match answer_of view field.key with
  | None -> if field.required then Some "Answer required" else None
  | Some value ->
      if
        field.required
        && (value = Json.String "" || value = Json.Array [])
      then
        Some
          (if field.type_ = "multiselect" then
             "Select at least one option"
           else "Answer required")
      else if field.type_ = "string" then
        match value with
        | Json.String text ->
            if
              field.options <> [] && not field.custom
              && not
                   (List.exists
                      (fun (option, _, _) -> option = text)
                      field.options)
            then Some "Select an available option"
            else None
        | _ -> Some "Expected text"
      else if field.type_ = "number" || field.type_ = "integer" then
        match value with
        | Json.Number text -> (
            match float_of_string_opt text with
            | None -> Some "Expected a number"
            | Some number when not (Float.is_finite number) ->
                (* ui/form.rs validate: non-finite is not a number *)
                Some "Expected a number"
            | Some number ->
                if field.type_ = "integer" && not (Float.is_integer number)
                then Some "Expected an integer"
                else None)
        | _ -> Some "Expected a number"
      else if field.type_ = "boolean" then
        match value with
        | Json.Bool _ -> None
        | _ -> Some "Expected yes or no"
      else
        match value with
        | Json.Array values ->
            if
              (not field.custom)
              && List.exists
                   (fun item ->
                     not
                       (List.exists
                          (fun (option, _, _) ->
                            Json.String option = item)
                          field.options))
                   values
            then Some "Select only available options"
            else None
        | _ -> Some "Expected selections"

let validate view =
  List.find_map
    (fun (field : field) -> validate_field view field)
    view.view_fields

(* form.tsx answered/completed: a field counts only when its
   current answer validates. *)
let answered_count view =
  List.length
    (List.filter
       (fun (field : field) ->
         answer_of view field.key <> None
         && validate_field view field = None)
       view.view_fields)

let advance view =
  if single view then
    match validate view with
    | Some error -> ({ view with error }, None)
    | None -> (view, Some (Answered view.answers))
  else (focus_tab view (view.tab + 1), None)

let drop_last text =
  match List.rev (Tui_util.graphemes text) with
  | [] -> text
  | last :: _ ->
      String.sub text 0 (String.length text - String.length last)

let toggle_multi view (field : field) value =
  let values =
    match answer_of view field.key with
    | Some (Json.Array values) -> values
    | _ -> []
  in
  (* ui/form.rs toggle_multiselect removes the first occurrence
     only: a duplicated default keeps its other copy *)
  let rec remove_first = function
    | [] -> []
    | v :: rest -> if v = value then rest else v :: remove_first rest
  in
  let values =
    if List.mem value values then remove_first values
    else values @ [ value ]
  in
  set_answer view field.key (Json.Array values)

(* util/form.ts formSetMultiselectCustom: replace the previous
   custom value in the selection with [next] (empty removes it),
   never duplicate. *)
let set_multiselect_custom view (field : field) next =
  let previous = custom_input view field in
  let values =
    match answer_of view field.key with
    | Some (Json.Array values) -> values
    | _ -> []
  in
  (* ui/form.rs set_multiselect_custom likewise removes the
     first occurrence of the previous custom value only *)
  let rec remove_first = function
    | [] -> []
    | v :: rest ->
        if v = Json.String previous then rest else v :: remove_first rest
  in
  let values = if previous = "" then values else remove_first values in
  let values =
    if next <> "" && not (List.mem (Json.String next) values) then
      values @ [ Json.String next ]
    else values
  in
  set_answer view field.key (Json.Array values)

(* form.tsx updateCustom: typing in the custom textarea updates
   the answer live, so closing the edit (esc/up) keeps the typed
   answer instead of discarding it. *)
let update_custom view (field : field) text =
  if custom_input view field = text && view.text = text then view
  else
    let view =
      if field.type_ = "multiselect" then
        set_multiselect_custom view field text
      else if text = "" then remove_answer view field.key
      else set_answer view field.key (Json.String text)
    in
    { (set_custom view field.key text) with text }

let custom_picked view (field : field) =
  let input = custom_input view field in
  if input = "" then false
  else
    match answer_of view field.key with
    | Some (Json.Array values) -> List.mem (Json.String input) values
    | Some value -> value = Json.String input
    | None -> false

(* routes/session/form.rs trims with Rust str::trim (Unicode
   Pattern_White_Space: includes U+0085, excludes U+FEFF), not
   ASCII-only String.trim and not the JS trim set. *)
let rust_trim text =
  let whitespace cp =
    (cp >= 0x09 && cp <= 0x0d)
    || cp = 0x20 || cp = 0x85 || cp = 0xa0 || cp = 0x1680
    || (cp >= 0x2000 && cp <= 0x200a)
    || cp = 0x2028 || cp = 0x2029 || cp = 0x202f || cp = 0x205f
    || cp = 0x3000
  in
  let cps = Array.of_list (Fuzzy.codepoints text) in
  let first = ref 0 in
  while !first < Array.length cps && whitespace cps.(!first) do
    incr first
  done;
  let last = ref (Array.length cps) in
  while !last > !first && whitespace cps.(!last - 1) do
    decr last
  done;
  let buf = Buffer.create (String.length text) in
  for i = !first to !last - 1 do
    Fuzzy.encode_cp buf cps.(i)
  done;
  Buffer.contents buf

(* Rust f64 FromStr grammar (form.rs commit_input parse): an
   optional sign, then inf/infinity/nan (any case) or a decimal
   with optional fraction/exponent. OCaml float_of_string also
   takes hex floats and digit underscores, which Rust rejects
   (parse failure -> NaN -> "Expected a number"). *)
let parse_rust_float text =
  let len = String.length text in
  let digit i = i < len && text.[i] >= '0' && text.[i] <= '9' in
  let rec digits i = if digit i then digits (i + 1) else i in
  let start = if len > 0 && (text.[0] = '+' || text.[0] = '-') then 1 else 0 in
  let rest =
    String.lowercase_ascii (String.sub text start (len - start))
  in
  if rest = "inf" || rest = "infinity" || rest = "nan" then
    float_of_string_opt text
  else
    let i = digits start in
    let i, int_digits = (i, i > start) in
    let i, frac_digits =
      if i < len && text.[i] = '.' then
        let j = digits (i + 1) in
        (j, j > i + 1)
      else (i, false)
    in
    if not (int_digits || frac_digits) then None
    else
      let i =
        if i < len && (text.[i] = 'e' || text.[i] = 'E') then
          let j =
            if i + 1 < len && (text.[i + 1] = '+' || text.[i + 1] = '-')
            then i + 2
            else i + 1
          in
          let k = digits j in
          if k > j then k else -1
        else i
      in
      if i <> len then None else float_of_string_opt text

(* form.tsx commitInput: commit the trimmed textarea text.
   Returns (view, ok); on a validation error the view carries
   the error and the caller stays (tab) or still leaves
   backwards (shift-tab). *)
let commit_input view =
  match current_field view with
  | None -> (view, false)
  | Some field ->
      let text = rust_trim view.text in
      let is_textual = textual field in
      let is_multi = field.type_ = "multiselect" in
      if text = "" then
        if is_multi && not is_textual then
          let view = set_multiselect_custom view field "" in
          ({ (set_custom view field.key "") with editing = false }, true)
        else if field.required then
          ({ view with error = "Answer required" }, false)
        else
          let view = remove_answer view field.key in
          ({ (set_custom view field.key "") with editing = false }, true)
      else
        let committed =
          if is_textual && (field.type_ = "number" || field.type_ = "integer")
          then
            match parse_rust_float text with
            | None -> Error "Expected a number"
            | Some number when not (Float.is_finite number) ->
                Error "Expected a number"
            | Some number ->
                if
                  field.type_ = "integer"
                  && not (Float.is_integer number)
                then Error "Expected an integer"
                else
                  (* the answer is the f64 itself; JS printing
                     keeps 1e20 / 1e-7 exact where int_of_float
                     overflowed and string_of_float padded *)
                  Ok
                    (set_answer view field.key
                       (Json.Number (Json.js_number_text number)))
          else if is_multi && not is_textual then
            Ok (set_multiselect_custom view field text)
          else Ok (set_answer view field.key (Json.String text))
        in
        (match committed with
         | Error error -> ({ view with error }, false)
         | Ok view ->
             (* a committed value that is a configured string
                option is not a custom answer *)
             let configured =
               field.type_ = "string"
               && List.exists
                    (fun (option, _, _) -> option = text)
                    field.options
             in
             let view =
               set_custom view field.key (if configured then "" else text)
             in
             ({ view with editing = false; text }, true))

(* form.tsx submitInput: tab/shift-tab/return on a textarea.
   A failed commit blocks forward motion only. *)
let submit_input view direction =
  let view, ok = commit_input view in
  if not ok then
    if direction < 0 then focus_tab view (view.tab - 1) else view
  else if single view then view
  else focus_tab view (view.tab + direction)

(* form.tsx pick: validate, answer, then reply (single) or
   advance to the next tab. *)
let pick view (field : field) value =
  let candidate = set_answer view field.key value in
  match validate_field candidate field with
  | Some error -> ({ view with error }, None)
  | None -> advance candidate

(* form.tsx selectOption: enter/space/digit/mouse-up on a row. *)
let select_option_at view (field : field) =
  let field_rows = rows_of view field in
  if has_custom field && view.selected = List.length field_rows then
    if field.type_ <> "multiselect" then
      ({ view with editing = true; text = custom_input view field }, None)
    else if custom_picked view field then
      (toggle_multi view field (Json.String (custom_input view field)), None)
    else
      ({ view with editing = true; text = custom_input view field }, None)
  else
    match List.nth_opt field_rows view.selected with
    | None -> (view, None)
    | Some (value, _, _) ->
        if field.type_ = "multiselect" then
          (toggle_multi view field value, None)
        else pick view field value

let step_view view key =
  let field = current_field view in
  let is_textual =
    match field with Some field -> textual field | None -> false
  in
  (* form.tsx keymap layers: the editing/textual layer
     (priority 1) owns escape/tab/shift-tab/up/return and
     prompt.clear (ctrl+c); the plain layer owns app.exit
     (ctrl+c/ctrl+d), left/h, right/l, tab/shift-tab and, per
     stage, digits/up/down/j/k/return/space/escape. *)
  match key with
  | Escape_key ->
      if view.editing && not is_textual then
        ({ view with editing = false }, None)
      else (view, Some Cancelled)
  | Ctrl_c_key ->
      if view.editing || is_textual then
        if view.text <> "" then
          (* prompt.clear: clear the textarea; a custom edit
             live-updates the answer to empty, a textual field
             keeps its committed answer until the next commit *)
          let view =
            match field with
            | Some field when view.editing && not is_textual ->
                update_custom view field ""
            | _ -> { view with text = "" }
          in
          (view, None)
        else if is_textual then (view, Some Cancelled)
        else ({ view with editing = false }, None)
      else (view, Some Cancelled)
  | Ctrl_d_key ->
      if view.editing || is_textual then (view, None)
      else (view, Some Cancelled)
  | Tab_key ->
      if view.editing || is_textual then (submit_input view 1, None)
      else (focus_tab view (view.tab + 1), None)
  | Shift_tab_key ->
      if view.editing || is_textual then (submit_input view (-1), None)
      else (focus_tab view (view.tab - 1), None)
  | Left_key | Char_key "h" when not view.editing && not is_textual ->
      (focus_tab view (view.tab - 1), None)
  | Right_key | Char_key "l" when not view.editing && not is_textual ->
      (focus_tab view (view.tab + 1), None)
  | _ -> (
      match field with
      | None -> (
          (* review / Submit tab: enter submits, up/k down/j
             scroll the review (form.rs confirm layer) *)
          match key with
          | Enter_key -> (
              match validate view with
              | Some error -> ({ view with error }, None)
              | None -> (view, Some (Answered view.answers)))
          | Up_key | Char_key "k" ->
              ( { view with
                  review_scroll = max 0 (view.review_scroll - 1)
                },
                None )
          | Down_key | Char_key "j" ->
              ({ view with review_scroll = view.review_scroll + 1 }, None)
          | _ -> (view, None))
      | Some field ->
          let field_rows = rows_of view field in
          let row_count =
            List.length field_rows + if has_custom field then 1 else 0
          in
          let move delta =
            if row_count = 0 then view
            else
              {
                view with
                selected =
                  ((view.selected + delta) mod row_count + row_count)
                  mod row_count;
              }
          in
          let edit_text text =
            if view.editing && not is_textual then
              update_custom view field text
            else { view with text }
          in
          (match key with
          | Up_key ->
              if view.editing && not is_textual then
                (* leave the custom edit upwards (single-line
                   buffer: the cursor is always on the top row);
                   on the first row there is nowhere to leave to *)
                if view.selected = 0 then (view, None)
                else
                  ( { view with
                      editing = false;
                      selected = view.selected - 1;
                    },
                    None )
              else if is_textual then (view, None)
              else (move (-1), None)
          | Down_key ->
              if view.editing || is_textual then (view, None)
              else (move 1, None)
          | Char_key "k" when not is_textual && not view.editing ->
              (move (-1), None)
          | Char_key "j" when not is_textual && not view.editing ->
              (move 1, None)
          | Char_key digit
            when (not is_textual) && not view.editing
                 && String.length digit = 1
                 && digit.[0] >= '1' && digit.[0] <= '9' ->
              let index = Char.code digit.[0] - Char.code '1' in
              if index < row_count then
                select_option_at { view with selected = index } field
              else (view, None)
          | Backspace_key when is_textual || view.editing ->
              (edit_text (drop_last view.text), None)
          | Space_key when is_textual || view.editing ->
              (edit_text (view.text ^ " "), None)
          | Char_key text when is_textual || view.editing ->
              (edit_text (view.text ^ text), None)
          | Space_key when field.type_ = "multiselect" ->
              select_option_at view field
          | Char_key text
            when has_custom field
                 && (view.selected = List.length field_rows
                     (* paste: a multi-grapheme chunk jumps to the
                        custom row from anywhere (pasteCustom) *)
                     || List.length (Tui_util.graphemes text) > 1) ->
              (* typing on the custom row starts the edit with
                 that character (keymap interceptor) *)
              let view =
                {
                  view with
                  selected = List.length field_rows;
                  editing = true;
                  text = custom_input view field;
                }
              in
              (update_custom view field (view.text ^ text), None)
          | Enter_key ->
              if is_textual then (submit_input view 1, None)
              else if view.editing then
                let text = rust_trim view.text in
                let view, ok = commit_input view in
                if (not ok) || field.type_ = "multiselect" || text = ""
                then (view, None)
                else advance view
              else select_option_at view field
          | _ -> (view, None)))

let action_label view =
  if confirm view then "submit"
  else
    match current_field view with
    | None -> "submit"
    | Some field ->
        if field.type_ = "multiselect" then
          let other =
            has_custom field
            && view.selected = List.length (rows_of view field)
          in
          if other && view.editing then "done"
          else if other && custom_input view field = "" then "edit"
          else "toggle"
        else if single view then "submit"
        else "confirm"

(* form.tsx review row: the validation error replaces the
   value; an unanswered optional field is "(not answered)". *)
let display_value view (field : field) =
  match validate_field view field with
  | Some error -> error
  | None -> (
      match answer_of view field.key with
      | None -> "(not answered)"
      | Some (Json.Array values) ->
          if values = [] then "(none)"
          else
            String.concat ", "
              (List.map
                 (fun value ->
                   match
                     List.find_opt
                       (fun (row_value, _, _) -> row_value = value)
                       (rows field)
                   with
                   | Some (_, label, _) -> label
                   | None -> (
                       match value with
                       | Json.String s -> s
                       | Json.Bool b -> string_of_bool b
                       | Json.Number n -> n
                       | _ -> ""))
                 values)
      | Some value -> (
          match
            List.find_opt
              (fun (row_value, _, _) -> row_value = value)
              (rows field)
          with
          | Some (_, label, _) -> label
          | None -> (
              match value with
              | Json.String s -> s
              | Json.Bool b -> string_of_bool b
              | Json.Number n -> n
              | _ -> "")))

(* form.tsx mouse layer: option onMouseMove/onMouseDown selects,
   onMouseUp selectOption (the Enter semantics); tab onMouseUp
   selectTabFromMouse commits a textual/custom edit first and
   only moves backwards when that commit fails validation. *)
let select_option view index = { view with selected = index }

let select_tab view tab =
  let is_textual =
    match current_field view with
    | Some field -> textual field
    | None -> false
  in
  if (not is_textual) && not view.editing then focus_tab view tab
  else
    let view, ok = commit_input view in
    if ok || tab < view.tab then focus_tab view tab else view

let confirm_option view = step_view view Enter_key

(* form.rs paste (bracketed paste and prompt.paste alike): a
   textual field or an open custom edit takes the text into its
   textarea (newlines kept); otherwise the paste jumps to the
   custom row, appends to the custom answer and opens the edit.
   A confirm tab, or a choice field without custom, takes
   nothing -- a pasted "1" or "j" must never pick/move. *)
let paste_view view text =
  (* form.rs on_paste / paste_clipboard: strip ANSI sequences
     and fold CRLF/CR to LF before the text lands anywhere *)
  let text =
    let text = Tui_util.strip_ansi text in
    let buf = Buffer.create (String.length text) in
    let rec go i =
      if i < String.length text then
        if text.[i] = '\r' then (
          Buffer.add_char buf '\n';
          go
            (if i + 1 < String.length text && text.[i + 1] = '\n'
             then i + 2
             else i + 1))
        else (
          Buffer.add_char buf text.[i];
          go (i + 1))
    in
    go 0;
    Buffer.contents buf
  in
  match current_field view with
  | None -> (view, None)
  | Some field ->
      if textual field then ({ view with text = view.text ^ text }, None)
      else if view.editing then
        (update_custom view field (view.text ^ text), None)
      else if has_custom field then
        let view =
          {
            view with
            selected = List.length (rows_of view field);
            editing = true;
            text = custom_input view field;
          }
        in
        (update_custom view field (view.text ^ text), None)
      else (view, None)
