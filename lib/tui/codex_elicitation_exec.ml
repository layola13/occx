(* MCP elicitation form execution / validation bodies.
   Upstream: bottom_pane/mcp_server_elicitation.rs at 52baeae
   (3,039 lines): from_app_server_request field construction,
   parse_field / parse_single_select_field, numeric_answer +
   less_than + format_schema_number, answer state reset /
   save-draft committed rules, field_value, required_
   unanswered_count, submit_answers decision mapping,
   dismiss / queue advance, placeholders and footer wording
   -- transcribed 1:1 below as pure state transitions.
   Surface/consts: codex_elicitation_form.
   ococ reuse: permission.ml hybrid Once/Always/Reject
   interaction is the gate these approval values map onto
   (approval_choice_of_value in codex_elicitation_form,
   wired in occx/lib/codex_permission.ml); tui_dialog picker
   + tui_input editor at wiring. Form semantics/wording are
   codex surface, new-written per lion criterion.
   JSON values reduced to a local variant (protocol track
   owns serde shapes). *)

type value =
  | VString of string
  | VBool of bool
  | VNumber of string (* verbatim JSON number text *)
  | VObject of (string * value) list

type option_ = { label : string; description : string option; value : value }

type number_type = Integer | Number

type number_schema = {
  ntype : number_type;
  minimum : string option; (* JSON number text *)
  maximum : string option;
  default : string option;
}

type field_input =
  | Select of { options : option_ list; default_idx : int option }
  | Number_input of number_schema
  | Text_input of { secret : bool }

type field = {
  id : string;
  label : string;
  prompt : string;
  required : bool;
  input : field_input;
}

type response_mode = Form_content | Approval_action

(* consts verbatim *)
let approval_field_id = "__approval"
let accept_once_value = "accept"
let accept_session_value = "accept_session"
let accept_always_value = "accept_always"
let decline_value = "decline"
let cancel_value = "cancel"
let answer_placeholder = "Type your answer"
let optional_answer_placeholder = "Type your answer (optional)"
let approval_tool_param_display_limit = 3
let approval_tool_param_value_truncate_graphemes = 60

let trim s =
  let n = String.length s in
  let rec lo i =
    if i < n && (s.[i] = ' ' || s.[i] = '\t' || s.[i] = '\n' || s.[i] = '\r')
    then lo (i + 1)
    else i
  in
  let rec hi i =
    if i > 0
       && (s.[i - 1] = ' ' || s.[i - 1] = '\t' || s.[i - 1] = '\n'
           || s.[i - 1] = '\r')
    then hi (i - 1)
    else i
  in
  let a = lo 0 and b = hi n in
  if b <= a then "" else String.sub s a (b - a)

(* approval_supports_persist_mode: meta persist is a string
   equal to the mode, or an array containing it *)
let supports_persist persist expected =
  match persist with
  | Some (VString v) -> v = expected
  | Some (VObject _) -> false
  | _ -> false

let supports_persist_list values expected = List.mem expected values

(* Message-only schema -> approval action field. Option
   labels/descriptions verbatim, in upstream order: Allow,
   [Allow for this session], [Always allow], then tool
   approval: Cancel only; otherwise Deny + Cancel. *)
let approval_options ~is_tool_approval ~persist_session ~persist_always =
  let allow_desc =
    if is_tool_approval then "Run the tool and continue"
    else "Allow this request and continue"
  in
  let opts =
    [ { label = "Allow"; description = Some allow_desc;
        value = VString accept_once_value } ]
  in
  let opts =
    if persist_session then
      opts
      @ [ { label = "Allow for this session";
            description =
              Some
                (if is_tool_approval then
                   "Run the tool and remember this choice for this session"
                 else
                   "Allow this request and remember this choice for this session");
            value = VString accept_session_value } ]
    else opts
  in
  let opts =
    if persist_always then
      opts
      @ [ { label = "Always allow";
            description =
              Some
                (if is_tool_approval then
                   "Run the tool and remember this choice for future tool calls"
                 else
                   "Allow this request and remember this choice for future requests");
            value = VString accept_always_value } ]
    else opts
  in
  if is_tool_approval then
    opts
    @ [ { label = "Cancel"; description = Some "Cancel this tool call";
          value = VString cancel_value } ]
  else
    opts
    @ [ { label = "Deny";
          description = Some "Decline this request and continue";
          value = VString decline_value };
        { label = "Cancel"; description = Some "Cancel this request";
          value = VString cancel_value } ]

let approval_field ~is_tool_approval ~persist_session ~persist_always =
  { id = approval_field_id; label = ""; prompt = ""; required = true;
    input =
      Select
        { options =
            approval_options ~is_tool_approval ~persist_session
              ~persist_always;
          default_idx = Some 0 } }

(* parse_field arms: label = title or id, prompt =
   description or label. Boolean: True/False options,
   default true->0 false->1. Legacy enum: enum_names label
   fallback value, default by position. Single-select
   untitled/titled same shape. MultiSelect -> None (whole
   form rejected upstream via collect::<Option<Vec>>). *)
let label_prompt id title description =
  let label = match title with Some t -> t | None -> id in
  let prompt = match description with Some d -> d | None -> label in
  (label, prompt)

let boolean_field id title description required default =
  let label, prompt = label_prompt id title description in
  { id; label; prompt; required;
    input =
      Select
        { options =
            [ { label = "True"; description = None; value = VBool true };
              { label = "False"; description = None; value = VBool false } ];
          default_idx =
            (match default with
             | Some true -> Some 0
             | Some false -> Some 1
             | None -> None) } }

let enum_field id title description required values names default =
  let label, prompt = label_prompt id title description in
  let rec position i = function
    | [] -> None
    | v :: rest ->
        if Some v = default then Some i else position (i + 1) rest
  in
  { id; label; prompt; required;
    input =
      Select
        { options =
            List.mapi
              (fun idx v ->
                { label =
                    (match List.nth_opt names idx with
                     | Some n -> n
                     | None -> v);
                  description = None; value = VString v })
              values;
          default_idx = position 0 values } }

let text_field id title description required =
  let label, prompt = label_prompt id title description in
  { id; label; prompt; required; input = Text_input { secret = false } }

let number_field id title description required schema =
  let label, prompt = label_prompt id title description in
  { id; label; prompt; required; input = Number_input schema }

(* format_schema_number: f64 with zero fraction prints as
   integer (shortest float formatting can change digits of
   an exact integer); else verbatim number text. *)
let format_schema_number text =
  match float_of_string_opt text with
  | Some f when f = floor f && abs_float f < 9.007199254740992e15 ->
      Printf.sprintf "%.0f" f
  | _ -> text

(* numeric_answer: Integer parses i64 then u64, error
   "Enter a whole number."; Number parses JSON number,
   error "Enter a number."; then minimum/maximum with
   verbatim bound wording; non-finite -> "Enter a finite
   number." (less_than float path). *)
let is_integer_text s =
  let n = String.length s in
  if n = 0 then false
  else begin
    let start = if s.[0] = '-' || s.[0] = '+' then 1 else 0 in
    if start >= n then false
    else begin
      let rec go i =
        i >= n || (s.[i] >= '0' && s.[i] <= '9' && go (i + 1))
      in
      go start
    end
  end

(* Exact integer comparison on decimal text (i128 range):
   upstream less_than compares as_i128 exactly; a float
   comparison loses precision above 2^53 and would accept
   e.g. 9007199254740992 against a minimum of
   9007199254740993. *)
let normalize_int_text s =
  let neg, digits =
    if String.length s > 0 && s.[0] = '-' then
      (true, String.sub s 1 (String.length s - 1))
    else if String.length s > 0 && s.[0] = '+' then
      (false, String.sub s 1 (String.length s - 1))
    else (false, s)
  in
  let rec strip i =
    if i < String.length digits - 1 && digits.[i] = '0' then
      strip (i + 1)
    else String.sub digits i (String.length digits - i)
  in
  let digits = if digits = "" then "0" else strip 0 in
  if digits = "0" then (false, "0") else (neg, digits)

let compare_int_text a b =
  let an, ad = normalize_int_text a in
  let bn, bd = normalize_int_text b in
  if an <> bn then if an then -1 else 1
  else
    let c =
      if String.length ad <> String.length bd then
        compare (String.length ad) (String.length bd)
      else compare ad bd
    in
    if an then -c else c

let int_text_in_range s lo hi =
  is_integer_text s
  && compare_int_text s lo >= 0
  && compare_int_text s hi <= 0

let as_i128_text s =
  if
    int_text_in_range s "-170141183460469231731687303715884105728"
      "170141183460469231731687303715884105727"
  then Some s
  else None

(* JSON number grammar (serde Number parse): no leading
   plus, no bare fraction, no leading zeros. *)
let is_json_number_text s =
  let n = String.length s in
  let digit i = i < n && s.[i] >= '0' && s.[i] <= '9' in
  let rec digits i = if digit i then digits (i + 1) else i in
  let i = if n > 0 && s.[0] = '-' then 1 else 0 in
  if not (digit i) then false
  else
    let i = if s.[i] = '0' then i + 1 else digits i in
    let i =
      if i < n && s.[i] = '.' then
        if digit (i + 1) then digits (i + 1) else -1
      else i
    in
    if i < 0 then false
    else if i < n && (s.[i] = 'e' || s.[i] = 'E') then
      let j =
        if i + 1 < n && (s.[i + 1] = '-' || s.[i + 1] = '+') then
          i + 2
        else i + 1
      in
      digit j && digits j = n
    else i = n

let is_number_text s = is_json_number_text s

(* less_than 1:1: both i128 exact; mixed arms use the
   saturating float cast (2^127 exclusive upper bound);
   both non-i128 compare as f64; non-finite is an error. *)
let less_than_text left right =
  let float_of s =
    match float_of_string_opt s with
    | Some f when f = f && abs_float f <> infinity -> Ok f
    | _ -> Error "Enter a finite number."
  in
  match (as_i128_text left, as_i128_text right) with
  | Some a, Some b -> Ok (compare_int_text a b < 0)
  | Some a, None -> (
      match float_of right with
      | Error e -> Error e
      | Ok b ->
          if b >= 1.7014118346046923e38 then Ok true
          else
            Ok
              (compare_int_text a
                 (Printf.sprintf "%.0f" (ceil b))
               < 0))
  | None, Some b -> (
      match float_of left with
      | Error e -> Error e
      | Ok a ->
          if a < -1.7014118346046923e38 then Ok true
          else
            Ok
              (compare_int_text
                 (Printf.sprintf "%.0f" (floor a))
                 b
               < 0))
  | None, None -> (
      match (float_of left, float_of right) with
      | Ok a, Ok b -> Ok (a < b)
      | Error e, _ -> Error e
      | _, Error e -> Error e)

let numeric_answer schema text =
  let parsed =
    match schema.ntype with
    | Integer ->
        (* i64 parse, then u64 parse *)
        if
          int_text_in_range text "-9223372036854775808"
            "18446744073709551615"
        then
          let neg, digits = normalize_int_text text in
          Ok ((if neg then "-" else "") ^ digits)
        else Error "Enter a whole number."
    | Number ->
        if is_number_text text then Ok text
        else Error "Enter a number."
  in
  match parsed with
  | Error e -> Error e
  | Ok num -> begin
      let bound_error is_min bound =
        Error
          (Printf.sprintf "Enter a value of %s %s."
             (if is_min then "at least" else "at most")
             (format_schema_number bound))
      in
      let check_min =
        match schema.minimum with
        | None -> Ok ()
        | Some min -> (
            match less_than_text num min with
            | Ok true -> bound_error true min
            | Ok false -> Ok ()
            | Error e -> Error e)
      in
      match check_min with
      | Error e -> Error e
      | Ok () -> begin
          let check_max =
            match schema.maximum with
            | None -> Ok ()
            | Some max -> (
                match less_than_text max num with
                | Ok true -> bound_error false max
                | Ok false -> Ok ()
                | Error e -> Error e)
          in
          match check_max with
          | Error e -> Error e
          | Ok () ->
              (* Send the same value checked; non-i128
                 values go through f64. *)
              if as_i128_text num <> None then Ok (VNumber num)
              else
                match float_of_string_opt num with
                | Some f when f = f && abs_float f <> infinity ->
                    Ok (VNumber (string_of_float f))
                | _ -> Error "Enter a finite number."
        end
    end

(* answer state: selection index, draft text, committed *)
type answer = {
  mutable selected_idx : int option;
  mutable draft : string;
  mutable committed : bool;
}

type overlay = {
  fields : field list;
  answers : answer array;
  mutable current_idx : int;
  mutable validation_error : string option;
  mutable done_ : bool;
  mode : response_mode;
  is_tool_approval : bool;
}

(* reset_for_request: Select selection = default or 0,
   committed iff default present; Number draft = formatted
   default or "", committed iff default; Text empty,
   uncommitted. current_idx=0, validation_error=None. *)
let reset_answers fields =
  Array.of_list
    (List.map
       (fun f ->
         match f.input with
         | Select { default_idx; _ } ->
             { selected_idx =
                 (match default_idx with Some i -> Some i | None -> Some 0);
               draft = ""; committed = default_idx <> None }
         | Number_input schema ->
             { selected_idx = None;
               draft =
                 (match schema.default with
                  | Some d -> format_schema_number d
                  | None -> "");
               committed = schema.default <> None }
         | Text_input _ ->
             { selected_idx = None; draft = ""; committed = false })
       fields)

let make_overlay fields mode is_tool_approval =
  { fields; answers = reset_answers fields; current_idx = 0;
    validation_error = None; done_ = false; mode; is_tool_approval }

let field_count o = List.length o.fields
let current_field o = List.nth_opt o.fields o.current_idx

let current_is_select o =
  match current_field o with
  | Some { input = Select _; _ } -> true
  | _ -> false

let current_is_secret o =
  match current_field o with
  | Some { input = Text_input { secret = true }; _ } -> true
  | _ -> false

(* answer_placeholder verbatim *)
let answer_placeholder_of o =
  match current_field o with
  | None -> answer_placeholder
  | Some f -> begin
      match f.input with
      | Number_input schema -> begin
          match (schema.ntype, f.required) with
          | Integer, true -> "Enter a whole number"
          | Integer, false -> "Enter a whole number (optional)"
          | Number, true -> "Enter a number"
          | Number, false -> "Enter a number (optional)"
        end
      | _ -> if f.required then answer_placeholder
             else optional_answer_placeholder
    end

(* save_current_draft committed rules: Select no-op; Number
   committed = draft non-blank; Text committed cleared when
   draft changed. *)
let save_draft o text =
  if not (current_is_select o) then begin
    match List.nth_opt o.fields o.current_idx with
    | Some f when o.current_idx < Array.length o.answers ->
        let a = o.answers.(o.current_idx) in
        (match f.input with
         | Number_input _ -> a.committed <- trim text <> ""
         | _ -> if a.draft <> text then a.committed <- false);
        a.draft <- text
    | _ -> ()
  end

(* field_value: uncommitted -> Ok None; Number ->
   numeric_answer(trimmed draft); Select -> selected option
   value; Text -> trimmed non-empty string. *)
let field_value o idx =
  match List.nth_opt o.fields idx with
  | None -> Ok None
  | Some f ->
      if idx >= Array.length o.answers then Ok None
      else begin
        let a = o.answers.(idx) in
        if not a.committed then Ok None
        else begin
          match f.input with
          | Number_input schema ->
              (match numeric_answer schema (trim a.draft) with
               | Ok v -> Ok (Some v)
               | Error e -> Error e)
          | Select { options; _ } ->
              Ok
                (match a.selected_idx with
                 | Some i ->
                     (match List.nth_opt options i with
                      | Some opt -> Some opt.value
                      | None -> None)
                 | None -> None)
          | Text_input _ ->
              let t = trim a.draft in
              Ok (if t = "" then None else Some (VString t))
        end
      end

let required_unanswered_count o =
  List.fold_left
    (fun acc (idx, f) ->
      if f.required then
        match field_value o idx with
        | Ok (Some _) -> acc
        | _ -> acc + 1
      else acc)
    0
    (List.mapi (fun i f -> (i, f)) o.fields)

let is_current_answered o =
  match field_value o o.current_idx with Ok (Some _) -> true | _ -> false

(* move_field wraps modulo len, clears validation_error;
   jump_to_field bounds-checked, keeps error *)
let move_field o next =
  let len = field_count o in
  if len > 0 then begin
    let offset = if next then 1 else len - 1 in
    o.current_idx <- (o.current_idx + offset) mod len;
    o.validation_error <- None
  end

let jump_to_field o idx =
  if idx < field_count o then o.current_idx <- idx

(* option_index_for_digit: '1'..'9' -> idx, 0/out-of-range
   None *)
let option_index_for_digit o ch =
  if ch < '0' || ch > '9' then None
  else begin
    let digit = Char.code ch - Char.code '0' in
    if digit = 0 then None
    else begin
      let idx = digit - 1 in
      match current_field o with
      | Some { input = Select { options; _ }; _ } ->
          if idx < List.length options then Some idx else None
      | _ -> None
    end
  end

type decision = Accept | Decline | Cancel

type submission =
  | Submit_content of (string * value) list
  | Submit_approval of decision * string option (* persist meta value *)
  | Submit_blocked of int * string (* jump idx, validation error *)

(* submit_answers: fields in order; first required-empty ->
   "Answer required fields before submitting." or numeric
   error, jump to that field, set validation_error, abort.
   ApprovalAction maps approval value to decision + persist
   meta (session/always), unknown -> Cancel. FormContent ->
   Accept with content object (optional empty omitted). *)
let submit_answers o =
  let rec go idx acc =
    match List.nth_opt o.fields idx with
    | None -> Ok (List.rev acc)
    | Some f -> begin
        match field_value o idx with
        | Ok (Some v) -> go (idx + 1) ((f.id, v) :: acc)
        | Ok None when not f.required -> go (idx + 1) acc
        | Ok None -> Error (idx, "Answer required fields before submitting.")
        | Error e -> Error (idx, e)
      end
  in
  match go 0 [] with
  | Error (idx, e) ->
      jump_to_field o idx;
      o.validation_error <- Some e;
      Submit_blocked (idx, e)
  | Ok content ->
      o.validation_error <- None;
      (match o.mode with
       | Approval_action ->
           let v =
             match List.assoc_opt approval_field_id content with
             | Some (VString s) -> Some s
             | _ -> None
           in
           (match v with
            | Some s when s = accept_once_value ->
                Submit_approval (Accept, None)
            | Some s when s = accept_session_value ->
                Submit_approval (Accept, Some "session")
            | Some s when s = accept_always_value ->
                Submit_approval (Accept, Some "always")
            | Some s when s = decline_value ->
                Submit_approval (Decline, None)
            | _ -> Submit_approval (Cancel, None))
       | Form_content -> Submit_content content)

(* dismiss: cancel_tool meta only when tool approval +
   Cancel decision *)
let dismiss_cancels_tool o decision =
  o.is_tool_approval && decision = Cancel

(* go_next_or_submit *)
let go_next_or_submit o =
  if o.current_idx + 1 >= field_count o then `Submit
  else begin
    move_field o true;
    `Moved
  end

(* footer_tips wording/order: submit hint label by field
   count/position, navigate hint (select: ←/→ fields; text:
   ctrl-p / ctrl-n change field), F6 decline only in
   FormContent, esc cancel last. *)
let footer_tips o submit_hint decline_hint =
  let is_last = o.current_idx + 1 >= field_count o in
  let tips = ref [] in
  (match submit_hint with
   | Some h ->
       let what =
         if field_count o = 1 then "to submit"
         else if is_last then "to submit all"
         else "to submit answer"
       in
       tips := (h, what) :: !tips
   | None -> ());
  if field_count o > 1 then begin
    if current_is_select o then
      tips := ("←/→", "to navigate fields") :: !tips
    else tips := ("ctrl-p / ctrl-n", "change field") :: !tips
  end;
  if o.mode = Form_content then
    tips := (decline_hint, "to decline") :: !tips;
  tips := ("esc", "to cancel") :: !tips;
  List.rev !tips

(* option_rows prefix: selected '›' else ' ', "{prefix}
   {n}. {label}" *)
let option_row selected idx label =
  let prefix = if selected = Some idx then "›" else " " in
  Printf.sprintf "%s %d. %s" prefix (idx + 1) label

(* current_prompt_text field section: label/prompt dedup *)
let field_prompt_text f =
  if trim f.label = "" || trim f.prompt = "" || f.label = f.prompt then
    if trim f.prompt = "" then f.label else f.prompt
  else f.label ^ "\n" ^ f.prompt

(* format_tool_approval_display_message: trim message, take
   3 params "name: value", sections joined blank line,
   trailing newline; value whitespace-collapsed / compact
   JSON, truncated to 60 graphemes *)
let truncate_graphemes s limit =
  let gs = Codex_buffer_grapheme_diff.graphemes s in
  if List.length gs <= limit then s
  else begin
    let rec take n = function
      | [] -> []
      | _ when n <= 0 -> []
      | g :: rest -> g :: take (n - 1) rest
    in
    String.concat "" (take limit gs)
  end

let collapse_whitespace s =
  let parts =
    String.split_on_char ' ' s
    |> List.concat_map (String.split_on_char '\t')
    |> List.concat_map (String.split_on_char '\n')
    |> List.filter (fun p -> p <> "")
  in
  String.concat " " parts

let format_display_message message params =
  let message = trim message in
  if params = [] then message
  else begin
    let sections = if message = "" then [] else [ message ] in
    let rec take n = function
      | [] -> []
      | _ when n <= 0 -> []
      | x :: rest -> x :: take (n - 1) rest
    in
    let lines =
      List.map
        (fun (name, v) ->
          name ^ ": "
          ^ truncate_graphemes (collapse_whitespace v)
              approval_tool_param_value_truncate_graphemes)
        (take approval_tool_param_display_limit params)
    in
    let sections = if lines = [] then sections else sections @ [ String.concat "\n" lines ] in
    String.concat "\n\n" sections ^ "\n"
  end
