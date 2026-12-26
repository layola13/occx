(* Unit-test transcription round 8 (appserver line):
   remote image URL gate, semantic 1:1 from upstream
   app-server/src/image_url.rs (is_remote_image_url,
   REMOTE_IMAGE_URL_ERROR), app-server/src/request_processors/
   turn_processor.rs (validate_user_input_image_urls at the
   turn/start and turn/steer entry points, before load_thread;
   validate_response_item_image_urls for the turn/start
   toolOutput item and parse_injected_items),
   app-server/src/request_processors/thread_queue_processor.rs
   (queue add/update entry points, already wired in the
   queue production-wiring module), app-server-protocol
   v2/turn.rs (UserInput::Image flattened ImageReference
   Inline{url} | File{fileId}; Audio/LocalImage arms are not
   gated) and protocol/src/models.rs (ContentItem::InputImage
   and FunctionCallOutputContentItem::InputImage flattened
   ImageReference Inline{image_url} | File{file_id};
   FunctionCallOutputBody Text | ContentItems).
   Upstream suite pin: request_validation.rs
   request_handlers_reject_remote_image_urls (turn/start,
   turn/steer, thread/inject_items all -32600 verbatim).

   Lion four-class: pure semantic = scheme predicate
   (split_once ':' then eq_ignore_ascii_case http/https;
   data:/file:/blob:/no-colon/httpfoo: pass) and which arms
   are gated; mock IO = in-process session probes in
   codex_selftest.ml (remote image rejects before thread
   load / sticky overrides / queue mutation / item append,
   data URL and fileId arms not over-blocked); blocked =
   live model execution behind a valid turn and the 14
   native census arms (13 windows / 1 macOS, cfg re-audited
   this round, none fake-converted); implementation detail
   = serde error positions inside injected-item decode.

   Guard order transcribed: turn/start and turn/steer
   validate input image URLs after params decode and before
   load_thread (a remote image on an unknown thread reports
   the image error, not thread-not-found); turn/start
   toolOutput image validation runs after the toolOutput
   trio, the char cap, additionalContext and environment
   resolution, before cwd/settings overrides land;
   thread/inject_items decodes every item first
   (parse_injected_items collect), then validates image
   URLs, so a malformed later item beats a remote image in
   an earlier one.  ococ overlap: none (no app-server turn
   surface); registered only. *)

module J = Codex_json

let blocked_count = 14
let blocked_windows_count = 13
let blocked_macos_count = 1
let blocked_converted_this_round = 0

let transcribed_modules =
  [
    ("app-server/src/image_url.rs", 0);
    ("app-server/src/request_processors/turn_processor.rs", 0);
    ( "app-server/src/request_processors/\
       thread_queue_processor.rs",
      0 );
    ("app-server-protocol/src/protocol/v2/turn.rs", 0);
    ("protocol/src/models.rs", 0);
    ("app-server/tests/suite/v2/request_validation.rs", 0);
  ]

let remote_image_url_error =
  "remote image URLs are not supported; use an inline data URL \
   instead"

(* image_url.rs: split_once(':') scheme eq_ignore_ascii_case
   "http" | "https".  No colon, an empty scheme, or any other
   scheme (data, file, blob, httpfoo) is not remote. *)
let is_remote_image_url url =
  match String.index_opt url ':' with
  | None -> false
  | Some colon ->
      let scheme =
        String.lowercase_ascii (String.sub url 0 colon)
      in
      scheme = "http" || scheme = "https"

(* validate_user_input_image_urls: only UserInput::Image with
   the Inline{url} reference arm is gated.  File{fileId},
   Audio{url}, LocalImage{path}, Skill/Mention paths and text
   mentioning a URL all pass. *)
let user_input_remote_image_error params =
  match J.find "input" params with
  | Some (J.Array items) ->
      if
        List.exists
          (fun item ->
            J.string_field "type" item = Some "image"
            &&
            match J.string_field "url" item with
            | Some url -> is_remote_image_url url
            | None -> false)
          items
      then Some remote_image_url_error
      else None
  | _ -> None

(* FunctionCallOutputContentItem::InputImage arms inside a
   content-items array (toolOutput.output or a response
   item's output/content): only Inline{image_url} is gated;
   File{file_id} and InputAudio{audio_url} pass. *)
let content_items_have_remote_image items =
  List.exists
    (fun item ->
      J.string_field "type" item = Some "input_image"
      &&
      (* wire shape is the flattened Inline{image_url}; the
         normalized params decoder may nest the flattened
         ImageReference under "image" *)
      match
        ( J.string_field "image_url" item,
          match J.find "image" item with
          | Some image -> J.string_field "image_url" image
          | None -> None )
      with
      | Some url, _ | _, Some url -> is_remote_image_url url
      | None, None -> false)
    items

(* turn/start toolOutput: the synthesized FunctionCallOutput
   response item is image-validated; a Text body has no
   content items and passes. *)
let tool_output_remote_image_error params =
  match J.find "toolOutput" params with
  | Some tool_output -> (
      match J.find "output" tool_output with
      | Some (J.Array items)
        when content_items_have_remote_image items ->
          Some remote_image_url_error
      | _ -> None)
  | None -> None

(* validate_response_item_image_urls arms: Message content,
   FunctionCallOutput and CustomToolCallOutput output
   content items.  Every other response-item variant
   (reasoning, agent_message, calls, Other catch-all) is
   not gated even if it carries a URL-shaped field. *)
let response_item_has_remote_image item =
  match J.string_field "type" item with
  | Some "message" -> (
      match J.find "content" item with
      | Some (J.Array content) ->
          content_items_have_remote_image content
      | _ -> false)
  | Some ("function_call_output" | "custom_tool_call_output") -> (
      match J.find "output" item with
      | Some (J.Array items) ->
          content_items_have_remote_image items
      | _ -> false)
  | _ -> false

(* parse_injected_items decode shape (the arms the existing
   production wiring already pinned, plus the output arms):
   a non-object, a missing/non-string type tag, a message
   without role/content-array, or a function/custom tool
   output without a string-or-array output rejects as
   items[i] is not a valid response item; unknown tags land
   in the Other catch-all and pass decode. *)
let injected_item_decode_error index item =
  let invalid detail =
    Some
      (Printf.sprintf
         "items[%d] is not a valid response item: %s" index
         detail)
  in
  match item with
  | J.Object _ -> (
      match J.string_field "type" item with
      | None -> invalid "missing field `type`"
      | Some "message" -> (
          match
            (J.string_field "role" item, J.find "content" item)
          with
          | None, _ -> invalid "missing field `role`"
          | _, Some (J.Array _) -> None
          | _, _ -> invalid "missing field `content`")
      | Some ("function_call_output" | "custom_tool_call_output")
        -> (
          match J.find "output" item with
          | Some (J.String _ | J.Array _) -> None
          | Some _ -> invalid "output is not a string or a list"
          | None -> invalid "missing field `output`")
      | Some _ -> None)
  | _ -> invalid "expected an object"

(* parse_injected_items: decode every item first (collect),
   then validate image URLs in order. *)
let injected_items_error items =
  let rec decode index = function
    | [] -> None
    | item :: rest -> (
        match injected_item_decode_error index item with
        | Some _ as error -> error
        | None -> decode (index + 1) rest)
  in
  match decode 0 items with
  | Some _ as error -> error
  | None ->
      if List.exists response_item_has_remote_image items then
        Some remote_image_url_error
      else None
