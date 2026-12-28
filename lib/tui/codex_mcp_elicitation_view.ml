(* MCP server elicitation form overlay (unit-test tui
   round four, fail-open first).
   Upstream: bottom_pane/mcp_server_elicitation.rs +
   mcp_server_elicitation_consent_tests.rs at 52baeae.
   Previously occx had only the declaration registry
   (codex_elicitation_form) and a question-form surface
   (codex_elicitation_surface): no executable parse of
   the requested schema, no approval-action fallback, no
   persist meta, no numeric bounds, no queue/dismiss
   semantics -- a malformed or untrusted form had no
   fail-closed surface to pin.  This module transcribes
   the state machine: schema parse (boolean/string/
   number/enum fields, required ids must exist, empty
   object schema -> approval actions, tool-approval and
   tool-suggestion meta), field validation (exact integer
   bounds, finite numbers), submit/decline/cancel
   resolution with persist meta, FIFO queue, resolved
   dismissal without emitting events, and consent
   bindings (ambiguous non-ASCII control bindings are
   rejected, never accept).
   ococ overlap registered only; no replacement. *)

type json =
  | Null
  | Bool of bool
  | Int of string (* exact integer literal *)
  | Float of float
  | String of string
  | Array of json list
  | Object of (string * json) list

let json_field obj name =
  match obj with Object pairs -> List.assoc_opt name pairs | _ -> None

let json_string obj name =
  match json_field obj name with Some (String s) -> Some s | _ -> None

(* ---- schema ---- *)

type number_kind = Integer | Number

type number_schema = {
  kind : number_kind;
  minimum : json option;
  maximum : json option;
  default : json option;
}

type primitive =
  | P_string of { title : string option; description : string option }
  | P_boolean of {
      title : string option;
      description : string option;
      default : bool option;
    }
  | P_number of {
      title : string option;
      description : string option;
      schema : number_schema;
    }
  | P_enum of {
      title : string option;
      description : string option;
      values : string list;
      names : string list;
      default : string option;
    }
  | P_multi_select (* unsupported upstream: parse fails *)

type schema = {
  properties : (string * primitive) list;
  required : string list;
}

(* ---- parsed request ---- *)

type option_ = {
  label : string;
  description : string option;
  value : json;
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

type tool_suggestion = {
  tool_type : string; (* connector | plugin *)
  suggest_type : string; (* install | enable *)
  suggest_reason : string;
  tool_id : string;
  tool_name : string;
  install_url : string option;
}

type display_param = {
  param_name : string;
  param_value : json;
  display_name : string;
}

type request = {
  server_name : string;
  environment_id : string option;
  request_id : string;
  message : string;
  approval_display_params : display_param list;
  response_mode : response_mode;
  is_tool_approval : bool;
  fields : field list;
  tool_suggestion : tool_suggestion option;
}

let approval_field_id = "__approval"
let decline_form_key = "F6"
let max_user_input_text_chars = 1 lsl 20

let parse_tool_suggestion meta =
  match meta with
  | None -> None
  | Some meta ->
      if json_string meta "codex_approval_kind" <> Some "tool_suggestion"
      then None
      else
        let tool_type = json_string meta "tool_type" in
        let suggest_type = json_string meta "suggest_type" in
        match (tool_type, suggest_type) with
        | (Some ("connector" | "plugin") as tool_type),
          (Some ("install" | "enable") as suggest_type) -> (
            match
              ( json_string meta "suggest_reason",
                json_string meta "tool_id",
                json_string meta "tool_name" )
            with
            | Some suggest_reason, Some tool_id, Some tool_name ->
                Some
                  { tool_type = Option.get tool_type;
                    suggest_type = Option.get suggest_type;
                    suggest_reason;
                    tool_id;
                    tool_name;
                    install_url = json_string meta "install_url" }
            | _ -> None)
        | _ -> None

let approval_supports_persist_mode meta expected =
  match Option.bind meta (fun m -> json_field m "persist") with
  | Some (String value) -> value = expected
  | Some (Array values) ->
      List.exists (function String v -> v = expected | _ -> false) values
  | _ -> false

let parse_display_param value =
  match value with
  | Object _ -> (
      match json_string value "name" with
      | None -> None
      | Some raw_name ->
          let name = String.trim raw_name in
          if name = "" then None
          else
            let display_name =
              String.trim
                (Option.value (json_string value "display_name")
                   ~default:name)
            in
            if display_name = "" then None
            else
              Option.map
                (fun param_value ->
                  { param_name = name; param_value; display_name })
                (json_field value "value"))
  | _ -> None

let parse_display_params meta =
  let explicit =
    match Option.bind meta (fun m -> json_field m "tool_params_display") with
    | Some (Array values) -> List.filter_map parse_display_param values
    | _ -> []
  in
  if explicit <> [] then explicit
  else
    let fallback =
      match Option.bind meta (fun m -> json_field m "tool_params") with
      | Some (Object pairs) ->
          List.map
            (fun (name, param_value) ->
              { param_name = name; param_value; display_name = name })
            pairs
      | _ -> []
    in
    List.sort
      (fun a b -> String.compare a.param_name b.param_name)
      fallback

let parse_field id primitive required =
  let label_prompt title description =
    let label = Option.value title ~default:id in
    let prompt = Option.value description ~default:label in
    (label, prompt)
  in
  match primitive with
  | P_string { title; description } ->
      let label, prompt = label_prompt title description in
      Some
        { id; label; prompt; required;
          input = Text_input { secret = false } }
  | P_boolean { title; description; default } ->
      let label, prompt = label_prompt title description in
      let options =
        List.map
          (fun value ->
            { label = (if value then "True" else "False");
              description = None;
              value = Bool value })
          [ true; false ]
      in
      Some
        { id; label; prompt; required;
          input =
            Select
              { options;
                default_idx =
                  Option.map (fun v -> if v then 0 else 1) default } }
  | P_enum { title; description; values; names; default } ->
      let label, prompt = label_prompt title description in
      let options =
        List.mapi
          (fun idx value ->
            { label =
                Option.value (List.nth_opt names idx) ~default:value;
              description = None;
              value = String value })
          values
      in
      let default_idx =
        Option.bind default (fun d ->
            let rec go idx = function
              | [] -> None
              | v :: rest -> if v = d then Some idx else go (idx + 1) rest
            in
            go 0 values)
      in
      Some
        { id; label; prompt; required;
          input = Select { options; default_idx } }
  | P_number { title; description; schema } ->
      let label, prompt = label_prompt title description in
      Some { id; label; prompt; required; input = Number_input schema }
  | P_multi_select -> None

(* from_app_server_request (form arm): required ids must
   exist in properties or the whole form is rejected. *)
let request_of_form ~server_name ?environment_id ~request_id ~message
    ~schema ~meta () =
  let tool_suggestion = parse_tool_suggestion meta in
  let is_tool_approval =
    Option.bind meta (fun m -> json_string m "codex_approval_kind")
    = Some "mcp_tool_call"
  in
  if
    List.exists
      (fun id -> not (List.mem_assoc id schema.properties))
      schema.required
  then None
  else
    let message_only = schema.properties = [] in
    let tool_approval_action = is_tool_approval && message_only in
    let approval_display_params =
      if tool_approval_action then parse_display_params meta else []
    in
    let mode_fields =
      if tool_suggestion <> None && message_only then
        Some (Form_content, [])
      else if message_only then
        let allow_description =
          if tool_approval_action then "Run the tool and continue"
          else "Allow this request and continue"
        in
        let options =
          [ { label = "Allow";
              description = Some allow_description;
              value = String "accept" } ]
        in
        let options =
          if approval_supports_persist_mode meta "session" then
            options
            @ [ { label = "Allow for this session";
                  description =
                    Some
                      (if tool_approval_action then
                         "Run the tool and remember this choice for \
                          this session"
                       else
                         "Allow this request and remember this \
                          choice for this session");
                  value = String "accept_session" } ]
          else options
        in
        let options =
          if approval_supports_persist_mode meta "always" then
            options
            @ [ { label = "Always allow";
                  description =
                    Some
                      (if tool_approval_action then
                         "Run the tool and remember this choice for \
                          future tool calls"
                       else
                         "Allow this request and remember this \
                          choice for future requests");
                  value = String "accept_always" } ]
          else options
        in
        let options =
          if tool_approval_action then
            options
            @ [ { label = "Cancel";
                  description = Some "Cancel this tool call";
                  value = String "cancel" } ]
          else
            options
            @ [ { label = "Deny";
                  description =
                    Some "Decline this request and continue";
                  value = String "decline" };
                { label = "Cancel";
                  description = Some "Cancel this request";
                  value = String "cancel" } ]
        in
        Some
          ( Approval_action,
            [ { id = approval_field_id;
                label = "";
                prompt = "";
                required = true;
                input = Select { options; default_idx = Some 0 } } ] )
      else
        let rec go acc = function
          | [] -> Some (List.rev acc)
          | (id, primitive) :: rest -> (
              match
                parse_field id primitive (List.mem id schema.required)
              with
              | Some field -> go (field :: acc) rest
              | None -> None)
        in
        (* requested_schema.properties is a BTreeMap:
           fields are in alphabetical id order *)
        Option.map (fun fields -> (Form_content, fields))
          (go []
             (List.sort
                (fun (a, _) (b, _) -> String.compare a b)
                schema.properties))
    in
    Option.map
      (fun (response_mode, fields) ->
        { server_name;
          environment_id;
          request_id;
          message;
          approval_display_params;
          response_mode;
          is_tool_approval;
          fields;
          tool_suggestion })
      mode_fields

(* ---- numeric answers: exact integer bounds ---- *)

let normalize_int s =
  let s = String.trim s in
  let neg, digits =
    if String.length s > 0 && s.[0] = '-' then
      (true, String.sub s 1 (String.length s - 1))
    else if String.length s > 0 && s.[0] = '+' then
      (false, String.sub s 1 (String.length s - 1))
    else (false, s)
  in
  let rec strip i =
    if i + 1 < String.length digits && digits.[i] = '0' then strip (i + 1)
    else String.sub digits i (String.length digits - i)
  in
  if digits = "" then None
  else if not (String.for_all (fun c -> c >= '0' && c <= '9') digits)
  then None
  else
    let digits = strip 0 in
    Some (if neg && digits <> "0" then "-" ^ digits else digits)

let compare_int a b =
  let sign s = if String.length s > 0 && s.[0] = '-' then -1 else 1 in
  let mag s =
    if sign s < 0 then String.sub s 1 (String.length s - 1) else s
  in
  match (sign a, sign b) with
  | -1, 1 -> -1
  | 1, -1 -> 1
  | sa, _ ->
      let ma, mb = (mag a, mag b) in
      let cmp =
        if String.length ma <> String.length mb then
          compare (String.length ma) (String.length mb)
        else String.compare ma mb
      in
      if sa < 0 then -cmp else cmp

let float_of_json = function
  | Int s -> float_of_string_opt s
  | Float f -> Some f
  | _ -> None

(* less_than: exact when both sides are integers; a float
   operand is rounded toward the integer side only
   (upstream less_than), so 0.50000000000000001 checked
   against 0.5 does not exceed it once parsed as f64. *)
let less_than left right =
  match (left, right) with
  | Int a, Int b -> (
      match (normalize_int a, normalize_int b) with
      | Some a, Some b -> Ok (compare_int a b < 0)
      | _ -> Error "Enter a finite number.")
  | _ -> (
      match (float_of_json left, float_of_json right) with
      | Some a, Some b ->
          if Float.is_finite a && Float.is_finite b then Ok (a < b)
          else Error "Enter a finite number."
      | _ -> Error "Enter a finite number.")

let format_schema_number = function
  | Int s -> Option.value (normalize_int s) ~default:s
  | Float f ->
      if Float.is_integer f then Printf.sprintf "%.0f" f
      else
        let s = Printf.sprintf "%g" f in
        s
  | _ -> ""

let numeric_answer schema text =
  let text = String.trim text in
  let parsed =
    match schema.kind with
    | Integer -> (
        match normalize_int text with
        | Some digits -> Ok (Int digits)
        | None -> Error "Enter a whole number.")
    | Number -> (
        match normalize_int text with
        | Some digits -> Ok (Int digits)
        | None -> (
            match float_of_string_opt text with
            | Some f when Float.is_finite f -> Ok (Float f)
            | _ -> Error "Enter a number."))
  in
  match parsed with
  | Error _ as e -> e
  | Ok number -> (
      let below_min =
        match schema.minimum with
        | None -> Ok false
        | Some min -> less_than number min
      in
      match below_min with
      | Error _ as e -> e
      | Ok true ->
          Error
            (Printf.sprintf "Enter a value of at least %s."
               (format_schema_number (Option.get schema.minimum)))
      | Ok false -> (
          let above_max =
            match schema.maximum with
            | None -> Ok false
            | Some max -> less_than max number
          in
          match above_max with
          | Error _ as e -> e
          | Ok true ->
              Error
                (Printf.sprintf "Enter a value of at most %s."
                   (format_schema_number (Option.get schema.maximum)))
          | Ok false -> Ok number))

(* ---- overlay ---- *)

type decision = Accept | Decline | Cancel

type resolution = {
  server_name : string;
  request_id : string;
  decision : decision;
  content : json option;
  meta : json option;
}

type answer_state = {
  mutable selected_idx : int option;
  mutable draft : string;
  mutable committed : bool;
}

type overlay = {
  mutable request : request;
  mutable queue : request list;
  mutable answers : answer_state list;
  mutable current_idx : int;
  mutable done_ : bool;
  mutable validation_error : string option;
  mutable validation_flash : bool;
  mutable events : resolution list;
  (* configured composer submit bindings, e.g. ["enter"],
     ["alt-y"], ["ctrl-x enter"] *)
  submit_keys : string list;
  accept_keymap_cleared : bool;
  submit_hint_cleared : bool;
}

let reset_answers request =
  List.map
    (fun field ->
      match field.input with
      | Select { default_idx; _ } ->
          { selected_idx =
              (match default_idx with
               | Some _ as d -> d
               | None -> Some 0);
            draft = "";
            committed = default_idx <> None }
      | Number_input schema ->
          { selected_idx = None;
            draft =
              Option.value
                (Option.map format_schema_number schema.default)
                ~default:"";
            committed = schema.default <> None }
      | Text_input _ ->
          { selected_idx = None; draft = ""; committed = false })
    request.fields

let create ?(submit_keys = [ "enter" ]) ?(accept_keymap_cleared = false)
    ?(submit_hint_cleared = false) request =
  { request;
    queue = [];
    answers = reset_answers request;
    current_idx = 0;
    done_ = false;
    validation_error = None;
    validation_flash = false;
    events = [];
    submit_keys;
    accept_keymap_cleared;
    submit_hint_cleared }

let is_complete overlay = overlay.done_
let field_count overlay = List.length overlay.request.fields
let current_field overlay = List.nth_opt overlay.request.fields overlay.current_idx
let current_answer overlay = List.nth_opt overlay.answers overlay.current_idx

let current_field_is_select overlay =
  match current_field overlay with
  | Some { input = Select _; _ } -> true
  | _ -> false

let keymap_contexts overlay =
  if current_field_is_select overlay then [ "list" ]
  else [ "composer"; "list" ]

let footer_tips overlay =
  let submit_tip =
    if current_field_is_select overlay then
      if overlay.accept_keymap_cleared then []
      else [ "enter to submit" ]
    else if overlay.submit_hint_cleared then []
    else [ "enter to submit" ]
  in
  submit_tip
  @ (if overlay.request.response_mode = Form_content then
       [ "F6 to decline" ]
     else [])
  @ [ "esc to cancel" ]

let next_frame_delay overlay =
  if overlay.validation_flash then Some 100 else None

let field_value overlay idx =
  match (List.nth_opt overlay.request.fields idx, List.nth_opt overlay.answers idx) with
  | Some field, Some answer when answer.committed -> (
      match field.input with
      | Number_input schema ->
          Result.map (fun v -> Some v)
            (numeric_answer schema (String.trim answer.draft))
      | Select { options; _ } ->
          Ok
            (Option.bind answer.selected_idx (fun i ->
                 Option.map (fun o -> o.value) (List.nth_opt options i)))
      | Text_input _ ->
          let text = String.trim answer.draft in
          Ok (if text = "" then None else Some (String text)))
  | _ -> Ok None

let required_unanswered_count overlay =
  overlay.request.fields
  |> List.mapi (fun idx field -> (idx, field))
  |> List.filter (fun (idx, field) ->
         field.required
         && (match field_value overlay idx with
             | Ok (Some _) -> false
             | _ -> true))
  |> List.length

let emit overlay decision content meta =
  overlay.events <-
    overlay.events
    @ [ { server_name = overlay.request.server_name;
          request_id = overlay.request.request_id;
          decision;
          content;
          meta } ]

let advance_queue_or_complete overlay =
  match overlay.queue with
  | next :: rest ->
      overlay.request <- next;
      overlay.queue <- rest;
      overlay.answers <- reset_answers next;
      overlay.current_idx <- 0;
      overlay.validation_error <- None;
      overlay.validation_flash <- false
  | [] -> overlay.done_ <- true

let dismiss overlay decision =
  let meta =
    if overlay.request.is_tool_approval && decision = Cancel then
      Some (Object [ ("codex_approval_cancellation_reason", String "user") ])
    else None
  in
  emit overlay decision None meta

let submit_answers overlay =
  (* save_current_draft, defined below move_field in
     upstream order; inlined here for number fields *)
  (match (current_field overlay, current_answer overlay) with
   | Some { input = Number_input _; _ }, Some answer ->
       answer.committed <- String.trim answer.draft <> ""
   | _ -> ());
  let rec go idx content = function
    | [] -> Ok (List.rev content)
    | field :: rest -> (
        match field_value overlay idx with
        | Ok (Some value) -> go (idx + 1) ((field.id, value) :: content) rest
        | Ok None when not field.required -> go (idx + 1) content rest
        | Ok None ->
            Error (idx, "Answer required fields before submitting.")
        | Error error -> Error (idx, error))
  in
  match go 0 [] overlay.request.fields with
  | Error (idx, error) ->
      overlay.current_idx <- idx;
      overlay.validation_error <- Some error
  | Ok content ->
      overlay.validation_error <- None;
      if overlay.request.response_mode = Approval_action then begin
        let decision, meta =
          match List.assoc_opt approval_field_id content with
          | Some (String "accept") -> (Accept, None)
          | Some (String "accept_session") ->
              (Accept, Some (Object [ ("persist", String "session") ]))
          | Some (String "accept_always") ->
              (Accept, Some (Object [ ("persist", String "always") ]))
          | Some (String "decline") -> (Decline, None)
          | Some (String "cancel") ->
              ( Cancel,
                if overlay.request.is_tool_approval then
                  Some
                    (Object
                       [ ("codex_approval_cancellation_reason",
                          String "user") ])
                else None )
          | _ -> (Cancel, None)
        in
        emit overlay decision None meta
      end
      else emit overlay Accept (Some (Object content)) None;
      advance_queue_or_complete overlay

(* save_current_draft: leaving a number field commits a
   non-empty draft (validation happens at submit). *)
let save_current_draft overlay =
  match (current_field overlay, current_answer overlay) with
  | Some { input = Number_input _; _ }, Some answer ->
      answer.committed <- String.trim answer.draft <> ""
  | _ -> ()

let move_field overlay next =
  let len = field_count overlay in
  if len = 0 then ()
  else begin
    save_current_draft overlay;
    let offset = if next then 1 else len - 1 in
    overlay.current_idx <- (overlay.current_idx + offset) mod len;
    overlay.validation_error <- None;
    overlay.validation_flash <- false
  end

let go_next_or_submit overlay =
  if overlay.current_idx + 1 >= field_count overlay then
    submit_answers overlay
  else move_field overlay true

let select_current_option overlay committed =
  match (current_field overlay, current_answer overlay) with
  | Some { input = Select { options; _ }; _ }, Some answer ->
      let len = List.length options in
      answer.selected_idx <-
        (match answer.selected_idx with
         | Some i when i < len -> Some i
         | Some _ -> if len = 0 then None else Some (len - 1)
         | None -> None);
      answer.committed <- committed
  | _ -> ()

let clear_current_draft overlay =
  if not (current_field_is_select overlay) then
    match current_answer overlay with
    | Some answer ->
        answer.draft <- "";
        answer.committed <- false
    | None -> ()

let handle_paste overlay pasted =
  if pasted = "" || current_field_is_select overlay then false
  else begin
    overlay.validation_error <- None;
    (match current_answer overlay with
     | Some answer ->
         answer.draft <- answer.draft ^ pasted;
         answer.committed <- false
     | None -> ());
    true
  end

let try_consume overlay request = overlay.queue <- overlay.queue @ [ request ]

let dismiss_resolved overlay ~server_name ~request_id =
  let before = List.length overlay.queue in
  overlay.queue <-
    List.filter
      (fun (queued : request) ->
        queued.server_name <> server_name
        || queued.request_id <> request_id)
      overlay.queue;
  if
    overlay.request.server_name = server_name
    && overlay.request.request_id = request_id
  then begin
    advance_queue_or_complete overlay;
    true
  end
  else List.length overlay.queue <> before

let on_ctrl_c overlay =
  match current_answer overlay with
  | Some answer
    when (not (current_field_is_select overlay)) && answer.draft <> "" ->
      clear_current_draft overlay;
      `Handled
  | _ ->
      dismiss overlay Cancel;
      overlay.done_ <- true;
      `Handled

(* Consent bindings: a binding whose key char is not
   ASCII (e.g. ctrl + Cyrillic es, visually identical to
   ctrl-c) is ambiguous and rejected at keymap parse;
   it can never accept a form. *)
let validate_submit_binding binding =
  let parts = String.split_on_char ' ' (String.trim binding) in
  let bad =
    List.exists
      (fun part ->
        let key =
          match String.rindex_opt part '-' with
          | Some i -> String.sub part (i + 1) (String.length part - i - 1)
          | None -> part
        in
        String.length key > 0
        && not (String.for_all (fun c -> Char.code c < 128) key))
      parts
  in
  if bad then Error "ambiguous non-ASCII key binding" else Ok binding

type key =
  | Enter
  | Repeat_enter
  | Esc
  | F6
  | Backspace
  | Ctrl_c
  | Ctrl_n
  | Ctrl_p
  | Ctrl_h
  | Ctrl_l
  | Alt_y
  | Ctrl_ambiguous (* ctrl + non-ASCII lookalike *)
  | Char_key of char
  | Up
  | Down

let key_name = function
  | Enter -> "enter"
  | Alt_y -> "alt-y"
  | _ -> ""

let submit_current_text_field overlay =
  match current_answer overlay with
  | None -> ()
  | Some answer ->
      if String.length answer.draft > max_user_input_text_chars then begin
        (* length validation flash; switching fields clears *)
        overlay.validation_flash <- true;
        overlay.validation_error <-
          Some "Answer is too long."
      end
      else begin
        answer.committed <- String.trim answer.draft <> "";
        match field_value overlay overlay.current_idx with
        | Error error -> overlay.validation_error <- Some error
        | Ok _ ->
            overlay.validation_error <- None;
            go_next_or_submit overlay
      end

let handle_key overlay key =
  if overlay.done_ then ()
  else
    match key with
    | F6 when overlay.request.response_mode = Form_content ->
        dismiss overlay Decline;
        advance_queue_or_complete overlay
    | Esc ->
        dismiss overlay Cancel;
        overlay.done_ <- true
    | Ctrl_c -> ignore (on_ctrl_c overlay)
    | Ctrl_n -> move_field overlay true
    | Ctrl_p -> move_field overlay false
    | Ctrl_l when current_field_is_select overlay ->
        move_field overlay true
    | Ctrl_h when current_field_is_select overlay ->
        move_field overlay false
    | Repeat_enter -> () (* repeat never submits *)
    | Enter | Alt_y ->
        let name = key_name key in
        if current_field_is_select overlay then begin
          if name = "enter" then begin
            overlay.validation_error <- None;
            (match current_answer overlay with
             | Some answer when answer.selected_idx <> None ->
                 select_current_option overlay true
             | _ -> ());
            go_next_or_submit overlay
          end
        end
        else if List.mem name overlay.submit_keys then
          submit_current_text_field overlay
    | Ctrl_ambiguous ->
        (* metadata-free ambiguous binding must not accept *)
        ()
    | Backspace -> (
        match (current_field overlay, current_answer overlay) with
        | Some { input = Select _; _ }, Some answer ->
            answer.selected_idx <- None;
            answer.committed <- false
        | _, Some answer ->
            let n = String.length answer.draft in
            if n > 0 then begin
              answer.draft <- String.sub answer.draft 0 (n - 1);
              answer.committed <- false;
              overlay.validation_error <- None
            end
        | _ -> ())
    | Up | Char_key 'k' when current_field_is_select overlay -> (
        match (current_field overlay, current_answer overlay) with
        | Some { input = Select { options; _ }; _ }, Some answer ->
            let len = List.length options in
            if len > 0 then begin
              answer.selected_idx <-
                Some
                  (match answer.selected_idx with
                   | None -> len - 1
                   | Some i -> (i - 1 + len) mod len);
              answer.committed <- false
            end
        | _ -> ())
    | Down | Char_key 'j' when current_field_is_select overlay -> (
        match (current_field overlay, current_answer overlay) with
        | Some { input = Select { options; _ }; _ }, Some answer ->
            let len = List.length options in
            if len > 0 then begin
              answer.selected_idx <-
                Some
                  (match answer.selected_idx with
                   | None -> 0
                   | Some i -> (i + 1) mod len);
              answer.committed <- false
            end
        | _ -> ())
    | Char_key c -> (
        match current_answer overlay with
        | Some answer when not (current_field_is_select overlay) ->
            answer.draft <- answer.draft ^ String.make 1 c;
            answer.committed <- false;
            overlay.validation_error <- None
        | Some answer when c >= '1' && c <= '9' -> (
            match current_field overlay with
            | Some { input = Select { options; _ }; _ } ->
                let idx = Char.code c - Char.code '1' in
                if idx < List.length options then begin
                  answer.selected_idx <- Some idx;
                  select_current_option overlay true;
                  go_next_or_submit overlay
                end
            | _ -> ())
        | _ -> ())
    | F6 | Ctrl_h | Ctrl_l | Up | Down -> ()
