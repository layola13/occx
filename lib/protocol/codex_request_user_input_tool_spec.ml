(* request_user_input tool spec supply (fix round 9,
   #39): core/src/tools/handlers/request_user_input_
   spec.rs create_request_user_input_tool, transcribed
   1:1 as the Responses API wire JSON. Source wraps the
   function in the message_user namespace ("Ask the
   user questions."); oracle 0.164 still sends the flat
   function, which is version drift, not a defect.
   Provider/tools consumption pending: the request
   tools list still lacks this tool (pass 9: 6 vs 9).
   Description text is model-message owned upstream
   (request_user_input_tool_description over the
   available modes); the builder below mirrors it. *)

module J = Codex_json

let message_user_namespace = "message_user"
let request_user_input_tool_name = "request_user_input"

let string_schema description =
  J.obj
    [ ("type", J.some (J.String "string"));
      ("description", J.some (J.String description)) ]

let object_schema properties required =
  J.obj
    [ ("type", J.some (J.String "object"));
      ("properties", J.some (J.Object properties));
      ( "required",
        J.some (J.Array (List.map (fun s -> J.String s) required)) );
      ("additionalProperties", J.some (J.Bool false)) ]

let array_schema items description =
  J.obj
    [ ("type", J.some (J.String "array"));
      ("description", J.some (J.String description));
      ("items", J.some items) ]

(* BTreeMap property order: alphabetical. *)
let request_user_input_tool_spec_entry ~description =
  let option_schema =
    object_schema
      [ ( "description",
          string_schema
            "One short sentence explaining impact/tradeoff if \
             selected." );
        ("label", string_schema "User-facing label (1-5 words).") ]
      [ "label"; "description" ]
  in
  let options_schema =
    array_schema option_schema
      "Provide 2-3 mutually exclusive choices. Put the \
       recommended option first and suffix its label with \
       \"(Recommended)\". Do not include an \"Other\" option \
       in this list; the client will add a free-form \
       \"Other\" option automatically."
  in
  let question_schema =
    object_schema
      [ ( "header",
          string_schema
            "Short header label shown in the UI (12 or fewer \
             chars)." );
        ( "id",
          string_schema
            "Stable identifier for mapping answers \
             (snake_case)." );
        ("options", options_schema);
        ( "question",
          string_schema "Single-sentence prompt shown to the user." )
      ]
      [ "id"; "header"; "question"; "options" ]
  in
  let questions_schema =
    array_schema question_schema
      "Questions to show the user. Prefer 1 and do not exceed 3"
  in
  let function_tool =
    J.obj
      [ ("type", J.some (J.String "function"));
        ("name", J.some (J.String request_user_input_tool_name));
        ("description", J.some (J.String description));
        ("strict", J.some (J.Bool false));
        ( "parameters",
          J.some
            (object_schema
               [ ("questions", questions_schema) ]
               [ "questions" ]) ) ]
  in
  J.obj
    [ ("type", J.some (J.String "namespace"));
      ("name", J.some (J.String message_user_namespace));
      ("description", J.some (J.String "Ask the user questions."));
      ("tools", J.some (J.Array [ function_tool ])) ]

let format_allowed_modes mode_names =
  match mode_names with
  | [] -> "no modes"
  | [ mode ] -> mode ^ " mode"
  | [ first; second ] -> first ^ " or " ^ second ^ " mode"
  | modes -> "modes: " ^ String.concat "," modes

let request_user_input_tool_description_entry mode_names =
  Printf.sprintf
    "Request user input for one to three short questions and \
     wait for the response. This tool is only available in %s."
    (format_allowed_modes mode_names)

let request_user_input_unavailable_message_entry ~mode_name
    ~available_mode_names =
  if List.mem mode_name available_mode_names then None
  else
    Some
      (Printf.sprintf
         "request_user_input is unavailable in %s mode" mode_name)
