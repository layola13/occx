(* Unit-test transcription round 7 (appserver line):
   turn/start + turn/steer input value arms, semantic 1:1
   from upstream app-server/src/request_processors/
   turn_processor.rs (turn_start_inner, turn_steer_inner,
   validate_v2_input_limit, input_too_large_error),
   request_processors/thread_input.rs
   (can_accept_direct_input, ensure_direct_input_allowed),
   app-server-protocol v2/turn.rs (UserInput::text_char_count,
   TurnToolOutput), protocol/src/user_input.rs
   (MAX_USER_INPUT_TEXT_CHARS), protocol/src/items.rs
   (FunctionCallOutputKind::is_prompt), protocol/src/models.rs
   (FunctionCallOutputBody / FunctionCallOutputContentItem),
   core/src/session/turn_input.rs (check_steer order:
   expected mismatch, non-steerable kind, empty input) and
   app-server/src/error_code.rs (INPUT_TOO_LARGE_ERROR_CODE).

   Lion four-class: pure semantic = text char counting
   (unicode scalars, text items only), the 1<<20 cap and its
   invalid_params + data shape, toolOutput value validation,
   expectedTurnId/empty-input/non-steerable steer decisions,
   can_accept_direct_input; mock IO = in-process session
   probes in codex_selftest.ml (oversized/conflicting input
   rejects fail-closed with no turn started, no sticky
   override landing, no steer item appended); blocked =
   live core supply (multi-agent v2 child attach, provider
   check check_thread_model_provider, output-schema steer
   mismatch, plan-mode/pending-trigger steer reasons) and
   the 14 native census arms (13 windows / 1 macOS, cfg
   re-audited this round, none fake-converted);
   implementation detail = serde error positions.

   Guard order transcribed: turn/start load_thread, then
   direct-input gate, then toolOutput validations
   (nonempty-input conflict, empty name, prompt-kind string
   output), then the input+toolOutput char cap, then
   additionalContext validation and settings overrides -- a
   rejected input executes nothing and lands no sticky
   cwd/approval/sandbox override.  turn/steer load_thread,
   direct-input gate, expectedTurnId non-empty, char cap,
   then the core check_steer order (expected mismatch,
   review/compact non-steerable, empty input).
   ococ overlap: none (no app-server turn surface);
   registered only. *)

module J = Codex_json

let blocked_count = 14
let blocked_windows_count = 13
let blocked_macos_count = 1
let blocked_converted_this_round = 0

let transcribed_modules =
  [
    ("app-server/src/request_processors/turn_processor.rs", 0);
    ("app-server/src/request_processors/thread_input.rs", 0);
    ("app-server-protocol/src/protocol/v2/turn.rs", 0);
    ("protocol/src/user_input.rs", 0);
    ("protocol/src/items.rs", 0);
    ("protocol/src/models.rs", 0);
    ("core/src/session/turn_input.rs", 0);
    ("app-server/src/error_code.rs", 0);
  ]

(* protocol/src/user_input.rs: MAX_USER_INPUT_TEXT_CHARS *)
let max_user_input_text_chars = 1 lsl 20

(* Rust chars().count(): unicode scalar values.  Counting
   UTF-8 lead bytes matches for valid UTF-8 input. *)
let char_count text =
  let count = ref 0 in
  String.iter
    (fun c -> if Char.code c land 0xC0 <> 0x80 then incr count)
    text;
  !count

(* UserInput::text_char_count: only text items count. *)
let input_text_chars params =
  match J.find "input" params with
  | Some (J.Array items) ->
      List.fold_left
        (fun total item ->
          match
            (J.string_field "type" item, J.string_field "text" item)
          with
          | Some "text", Some text -> total + char_count text
          | _ -> total)
        0 items
  | _ -> 0

let input_item_count params =
  match J.find "input" params with
  | Some (J.Array items) -> List.length items
  | _ -> 0

(* FunctionCallOutputBody text contribution to the cap:
   Text counts its chars; ContentItems counts input_text
   entries only (snake_case tag, responses-API shape). *)
let tool_output_text_chars tool_output =
  match J.find "output" tool_output with
  | Some (J.String text) -> char_count text
  | Some (J.Array items) ->
      List.fold_left
        (fun total item ->
          match
            (J.string_field "type" item, J.string_field "text" item)
          with
          | Some "input_text", Some text -> total + char_count text
          | _ -> total)
        0 items
  | _ -> 0

type value_error =
  | Invalid_request of string
  | Input_too_large of int

(* input_too_large_error: invalid_params (-32602) with
   data {input_error_code, max_chars, actual_chars}. *)
let input_too_large_message =
  Printf.sprintf
    "Input exceeds the maximum length of %d characters."
    max_user_input_text_chars

let input_too_large_data actual_chars =
  J.Object
    [
      ("input_error_code", J.String "input_too_large");
      ("max_chars", J.int max_user_input_text_chars);
      ("actual_chars", J.int actual_chars);
    ]

(* turn_start_inner value gate, in upstream order.  The
   direct-input and provider checks run before this in the
   handler (provider check stays behind the core supply). *)
let turn_start_value_error params =
  let tool_output =
    match J.find "toolOutput" params with
    | Some (J.Object _ as value) -> Some value
    | _ -> None
  in
  match tool_output with
  | Some _ when input_item_count params > 0 ->
      Some
        (Invalid_request
           "`toolOutput` cannot be combined with nonempty `input`")
  | Some tool_output
    when J.string_field "name" tool_output = Some "" ->
      Some (Invalid_request "`toolOutput.name` must not be empty")
  | Some tool_output
    when (match J.string_field "kind" tool_output with
          | Some ("delegation" | "automation") -> true
          | _ -> false)
         && (match J.find "output" tool_output with
             | Some (J.String _) -> false
             | _ -> true) ->
      Some
        (Invalid_request
           "`toolOutput.output` must be a string when \
            `toolOutput.kind` is `delegation` or `automation`")
  | _ ->
      let actual_chars =
        input_text_chars params
        + (match tool_output with
           | Some tool_output -> tool_output_text_chars tool_output
           | None -> 0)
      in
      if actual_chars > max_user_input_text_chars then
        Some (Input_too_large actual_chars)
      else None

(* turn_steer_inner processor-level value gate: expected
   turn id non-empty, then validate_v2_input_limit.  The
   core check_steer decisions (mismatch / non-steerable /
   empty) run after this in the handler. *)
let turn_steer_value_error ~expected_turn_id params =
  if expected_turn_id = "" then
    Some (Invalid_request "expectedTurnId must not be empty")
  else
    let actual_chars = input_text_chars params in
    if actual_chars > max_user_input_text_chars then
      Some (Input_too_large actual_chars)
    else None

(* core check_steer non-steerable arm: message + TurnError
   data (message, codexErrorInfo.activeTurnNotSteerable
   .turnKind, additionalDetails, misalignment). *)
let non_steerable_error turn_kind =
  match turn_kind with
  | "review" | "compact" ->
      let message =
        Printf.sprintf "cannot steer a %s turn" turn_kind
      in
      Some
        ( message,
          J.Object
            [
              ("message", J.String message);
              ( "codexErrorInfo",
                J.Object
                  [
                    ( "activeTurnNotSteerable",
                      J.Object
                        [ ("turnKind", J.String turn_kind) ] );
                  ] );
              ("additionalDetails", J.Null);
              ("misalignment", J.Null);
            ] )
  | _ -> None

let empty_steer_input_error params =
  if input_item_count params = 0 then
    Some "input must not be empty"
  else None

(* thread_input.rs can_accept_direct_input:
   MultiAgentVersion::uses_v2_runtime is V2 | V3; only a
   thread-spawn sub-agent on that runtime rejects direct
   app-server input. *)
let direct_input_blocked ~subagent_thread_spawn
    ~multi_agent_version =
  subagent_thread_spawn
  && (multi_agent_version = Some "v2"
     || multi_agent_version = Some "v3")

let direct_input_error =
  "direct app-server input is not allowed for multi-agent v2 \
   sub-agents"
