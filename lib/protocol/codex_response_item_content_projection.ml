(* ResponseItem content projection (T2 protocol; transcription
   only, hard rule until 2026-12-24 07:36 CST).

   Upstream: codex-rs/protocol/src/models.rs -- the ResponseItem
   methods earlier rounds named but did not give bodies under
   their upstream names (audio_parts, audio_references,
   file_audio_ids, clear_encrypted_content, item_type,
   is_user_message, id/set_id/id_prefix, turn_id,
   set_turn_id_if_missing, set_create_time_if_missing,
   clear_internal_chat_message_metadata_passthrough,
   clear_content_item_kinds, clear_content_item_metadata,
   internal_chat_message_metadata_passthrough accessor pair),
   the media label/tag helpers (image/audio open/close tags,
   local label text and open-tag-with-path, is_local_* /
   is_*_tag_text, is_opening/closing_media_label,
   local_image_content_items and its label-number/error
   placeholder arms), FunctionCallOutputContentItem::inline_audio
   and the ContentItem conversion, FunctionCallOutputPayload
   contains_audio/text_content/content_items, CallToolResult
   (from_result, from_error_text, success, without_auth_challenge,
   as/into_function_call_output_payload with both McpOutputMode
   arms), the payload Display form, and the ResponseInputItem ->
   ResponseItem conversion. InternalChatMessageMetadataPassthrough
   field clearing follows models.rs: clearing the last non-default
   field collapses the whole passthrough to None.

   Reuse (iron rule): response_item / content_item / payload /
   passthrough types and their JSON shapes are Codex_models
   unchanged; MCP content conversion and the JSON-fallback test
   are Codex_executed_tool_calls_metadata unchanged; JSON values
   are Codex_json (ococ lib/json.ml shape). ococ has no codex
   ResponseItem surface, so nothing else is copied from it and
   there is no dune dependency on the ococ library. Mutating
   upstream methods are transcribed as pure record rebuilds
   (the established representation); image decoding is injected
   as a result so the placeholder decision order stays verbatim
   without an image codec on this host. *)

module J = Codex_json
module Models = Codex_models
module Mcp = Codex_executed_tool_calls_metadata

type response_item = Models.response_item
type passthrough = Models.internal_chat_message_metadata_passthrough

(* ---- passthrough accessors over every variant ---- *)

let internal_chat_message_metadata_passthrough (item : response_item) =
  match item with
  | Models.Message { passthrough; _ }
  | Models.Agent_message { passthrough; _ }
  | Models.Reasoning { passthrough; _ }
  | Models.Local_shell_call { passthrough; _ }
  | Models.Function_call { passthrough; _ }
  | Models.Tool_search_call { passthrough; _ }
  | Models.Function_call_output { passthrough; _ }
  | Models.Custom_tool_call { passthrough; _ }
  | Models.Custom_tool_call_output { passthrough; _ }
  | Models.Tool_search_output { passthrough; _ }
  | Models.Web_search_call { passthrough; _ }
  | Models.Image_generation_call { passthrough; _ }
  | Models.Compaction { passthrough; _ }
  | Models.Context_compaction { passthrough; _ } ->
      passthrough
  | Models.Additional_tools _ | Models.Configuration_update _
  | Models.Compaction_trigger | Models.Other_item _ ->
      None

let has_passthrough_slot (item : response_item) =
  match item with
  | Models.Additional_tools _ | Models.Configuration_update _
  | Models.Compaction_trigger | Models.Other_item _ ->
      false
  | _ -> true

let map_passthrough (item : response_item)
    (f : passthrough option -> passthrough option) : response_item =
  match item with
  | Models.Message r -> Models.Message { r with passthrough = f r.passthrough }
  | Models.Agent_message r ->
      Models.Agent_message { r with passthrough = f r.passthrough }
  | Models.Reasoning r ->
      Models.Reasoning { r with passthrough = f r.passthrough }
  | Models.Local_shell_call r ->
      Models.Local_shell_call { r with passthrough = f r.passthrough }
  | Models.Function_call r ->
      Models.Function_call { r with passthrough = f r.passthrough }
  | Models.Tool_search_call r ->
      Models.Tool_search_call { r with passthrough = f r.passthrough }
  | Models.Function_call_output r ->
      Models.Function_call_output { r with passthrough = f r.passthrough }
  | Models.Custom_tool_call r ->
      Models.Custom_tool_call { r with passthrough = f r.passthrough }
  | Models.Custom_tool_call_output r ->
      Models.Custom_tool_call_output { r with passthrough = f r.passthrough }
  | Models.Tool_search_output r ->
      Models.Tool_search_output { r with passthrough = f r.passthrough }
  | Models.Web_search_call r ->
      Models.Web_search_call { r with passthrough = f r.passthrough }
  | Models.Image_generation_call r ->
      Models.Image_generation_call { r with passthrough = f r.passthrough }
  | Models.Compaction r ->
      Models.Compaction { r with passthrough = f r.passthrough }
  | Models.Context_compaction r ->
      Models.Context_compaction { r with passthrough = f r.passthrough }
  | Models.Additional_tools _ | Models.Configuration_update _
  | Models.Compaction_trigger | Models.Other_item _ ->
      item

let turn_id (item : response_item) =
  match internal_chat_message_metadata_passthrough item with
  | Some p -> (
      match p.Models.pt_turn_id with
      | Some id when id <> "" -> Some id
      | _ -> None)
  | None -> None

let set_turn_id_if_missing (item : response_item) turn_id =
  if not (has_passthrough_slot item) then item
  else
    map_passthrough item (fun p ->
        Models.passthrough_set_turn_id_if_missing p turn_id)

(* set_create_time_if_missing: only user/developer messages,
   agent messages and tool outputs are harness-stamped; an
   existing create_time is never replaced. *)
let set_create_time_if_missing (item : response_item) create_time =
  let stamp p =
    let base = Option.value p ~default:Models.passthrough_default in
    Some
      { base with
        Models.pt_create_time =
          (match base.Models.pt_create_time with
           | Some _ as existing -> existing
           | None -> Some create_time) }
  in
  match item with
  | Models.Message { role; _ } when role = "user" || role = "developer" ->
      map_passthrough item stamp
  | Models.Agent_message _ | Models.Function_call_output _
  | Models.Custom_tool_call_output _ | Models.Tool_search_output _ ->
      map_passthrough item stamp
  | _ -> item

let clear_internal_chat_message_metadata_passthrough (item : response_item) =
  map_passthrough item (fun _ -> None)

let collapse_default_passthrough (p : passthrough) =
  if p = Models.passthrough_default then None else Some p

let clear_content_item_kinds (item : response_item) =
  map_passthrough item (function
    | None -> None
    | Some p ->
        collapse_default_passthrough
          { p with
            Models.pt_content_item_kinds = None;
            pt_content_item_metadata = None })

let clear_content_item_metadata (item : response_item) =
  map_passthrough item (function
    | None -> None
    | Some p ->
        collapse_default_passthrough
          { p with Models.pt_content_item_metadata = None })

(* ---- identity: item_type / id / set_id / id_prefix ---- *)

let item_type (item : response_item) =
  match item with
  | Models.Additional_tools _ -> "additional_tools"
  | Models.Message _ -> "message"
  | Models.Agent_message _ -> "agent_message"
  | Models.Reasoning _ -> "reasoning"
  | Models.Local_shell_call _ -> "local_shell_call"
  | Models.Function_call _ -> "function_call"
  | Models.Tool_search_call _ -> "tool_search_call"
  | Models.Function_call_output _ -> "function_call_output"
  | Models.Custom_tool_call _ -> "custom_tool_call"
  | Models.Custom_tool_call_output _ -> "custom_tool_call_output"
  | Models.Tool_search_output _ -> "tool_search_output"
  | Models.Web_search_call _ -> "web_search_call"
  | Models.Image_generation_call _ -> "image_generation_call"
  | Models.Compaction _ -> "compaction"
  | Models.Configuration_update _ -> "configuration_update"
  | Models.Compaction_trigger -> "compaction_trigger"
  | Models.Context_compaction _ -> "context_compaction"
  | Models.Other_item _ -> "other"

let is_user_message (item : response_item) =
  match item with Models.Message { role; _ } -> role = "user" | _ -> false

let id (item : response_item) =
  match item with
  | Models.Additional_tools { id; _ }
  | Models.Message { id; _ }
  | Models.Agent_message { id; _ }
  | Models.Local_shell_call { id; _ }
  | Models.Function_call { id; _ }
  | Models.Tool_search_call { id; _ }
  | Models.Function_call_output { id; _ }
  | Models.Custom_tool_call { id; _ }
  | Models.Custom_tool_call_output { id; _ }
  | Models.Tool_search_output { id; _ }
  | Models.Web_search_call { id; _ }
  | Models.Reasoning { id; _ }
  | Models.Image_generation_call { id; _ }
  | Models.Compaction { id; _ }
  | Models.Context_compaction { id; _ } ->
      id
  | Models.Configuration_update _ | Models.Compaction_trigger
  | Models.Other_item _ ->
      None

let set_id (item : response_item) new_id : response_item =
  match item with
  | Models.Additional_tools r -> Models.Additional_tools { r with id = new_id }
  | Models.Message r -> Models.Message { r with id = new_id }
  | Models.Agent_message r -> Models.Agent_message { r with id = new_id }
  | Models.Local_shell_call r -> Models.Local_shell_call { r with id = new_id }
  | Models.Function_call r -> Models.Function_call { r with id = new_id }
  | Models.Tool_search_call r -> Models.Tool_search_call { r with id = new_id }
  | Models.Function_call_output r ->
      Models.Function_call_output { r with id = new_id }
  | Models.Custom_tool_call r -> Models.Custom_tool_call { r with id = new_id }
  | Models.Custom_tool_call_output r ->
      Models.Custom_tool_call_output { r with id = new_id }
  | Models.Tool_search_output r ->
      Models.Tool_search_output { r with id = new_id }
  | Models.Web_search_call r -> Models.Web_search_call { r with id = new_id }
  | Models.Reasoning r -> Models.Reasoning { r with id = new_id }
  | Models.Image_generation_call r ->
      Models.Image_generation_call { r with id = new_id }
  | Models.Compaction r -> Models.Compaction { r with id = new_id }
  | Models.Context_compaction r ->
      Models.Context_compaction { r with id = new_id }
  | Models.Configuration_update _ | Models.Compaction_trigger
  | Models.Other_item _ ->
      item

let id_prefix (item : response_item) =
  match item with
  | Models.Additional_tools _ -> Some "at"
  | Models.Message _ -> Some "msg"
  | Models.Agent_message _ -> Some "amsg"
  | Models.Reasoning _ -> Some "rs"
  | Models.Local_shell_call _ -> Some "lsh"
  | Models.Function_call _ -> Some "fc"
  | Models.Tool_search_call _ -> Some "tsc"
  | Models.Function_call_output _ -> Some "fco"
  | Models.Custom_tool_call _ -> Some "ctc"
  | Models.Custom_tool_call_output _ -> Some "ctco"
  | Models.Tool_search_output _ -> Some "tso"
  | Models.Web_search_call _ -> Some "ws"
  | Models.Image_generation_call _ -> Some "ig"
  | Models.Compaction _ | Models.Context_compaction _ -> Some "cmp"
  | Models.Configuration_update _ | Models.Compaction_trigger
  | Models.Other_item _ ->
      None

(* ---- audio projection ---- *)

let audio_parts (item : response_item) =
  let message_parts =
    match item with
    | Models.Message { content; _ } ->
        List.filter_map
          (fun (index, part) ->
            match part with
            | Models.Input_audio { audio } -> Some (index, audio)
            | _ -> None)
          (List.mapi (fun i part -> (i, part)) content)
    | _ -> []
  in
  let tool_parts =
    let output =
      match item with
      | Models.Function_call_output { output; _ }
      | Models.Custom_tool_call_output { output; _ } ->
          Some output
      | _ -> None
    in
    match output with
    | Some { Models.body = Models.Fco_content_items items; _ } ->
        List.filter_map
          (fun (index, part) ->
            match part with
            | Models.Fco_input_audio { audio } -> Some (index, audio)
            | _ -> None)
          (List.mapi (fun i part -> (i, part)) items)
    | _ -> []
  in
  message_parts @ tool_parts

let audio_references item = List.map snd (audio_parts item)

let file_audio_ids item =
  List.filter_map
    (function
      | Models.Audio_file file_id -> Some file_id
      | Models.Audio_inline _ -> None)
    (audio_references item)

(* ---- clear_encrypted_content ---- *)

let clear_encrypted_content (item : response_item) : response_item =
  match item with
  | Models.Message r -> Models.Message { r with encrypted_content = None }
  | Models.Reasoning r -> Models.Reasoning { r with encrypted_content = None }
  | Models.Local_shell_call r ->
      Models.Local_shell_call { r with encrypted_content = None }
  | Models.Function_call r ->
      Models.Function_call { r with encrypted_content = None }
  | Models.Tool_search_call r ->
      Models.Tool_search_call { r with encrypted_content = None }
  | Models.Custom_tool_call r ->
      Models.Custom_tool_call { r with encrypted_content = None }
  | Models.Web_search_call r ->
      Models.Web_search_call { r with encrypted_content = None }
  | Models.Image_generation_call r ->
      Models.Image_generation_call { r with encrypted_content = None }
  | Models.Context_compaction r ->
      Models.Context_compaction { r with encrypted_content = None }
  | Models.Compaction r -> Models.Compaction { r with encrypted_content = "" }
  | Models.Additional_tools _ | Models.Agent_message _
  | Models.Function_call_output _ | Models.Custom_tool_call_output _
  | Models.Tool_search_output _ | Models.Configuration_update _
  | Models.Compaction_trigger | Models.Other_item _ ->
      item

(* ---- media label / tag helpers (models.rs constants verbatim) ---- *)

let max_prompt_audio_input_bytes = 50 * 1024 * 1024
let view_image_tool_name = "view_image"

let image_open_tag = "<image>"
let image_close_tag = "</image>"
let local_image_open_tag_prefix = "<image name="
let local_image_open_tag_suffix = ">"
let local_image_close_tag = image_close_tag
let audio_open_tag = "<audio>"
let audio_close_tag = "</audio>"
let local_audio_open_tag_prefix = "<audio name="
let local_audio_open_tag_suffix = ">"

let image_open_tag_text () = image_open_tag
let image_close_tag_text () = image_close_tag
let local_image_label_text label_number =
  Printf.sprintf "[Image #%d]" label_number

let local_image_open_tag_text_with_path label_number path =
  Printf.sprintf "%s%s path=\"%s\"%s" local_image_open_tag_prefix
    (local_image_label_text label_number)
    path local_image_open_tag_suffix

let has_prefix prefix text =
  String.length text >= String.length prefix
  && String.sub text 0 (String.length prefix) = prefix

let has_suffix suffix text =
  String.length text >= String.length suffix
  && String.sub text
       (String.length text - String.length suffix)
       (String.length suffix)
     = suffix

let is_local_image_open_tag_text text =
  has_prefix local_image_open_tag_prefix text
  && has_suffix local_image_open_tag_suffix
       (String.sub text
          (String.length local_image_open_tag_prefix)
          (String.length text - String.length local_image_open_tag_prefix))

let is_image_open_tag_text text = text = image_open_tag
let is_image_close_tag_text text = text = image_close_tag
let is_local_image_close_tag_text text = is_image_close_tag_text text

let audio_open_tag_text () = audio_open_tag
let audio_close_tag_text () = audio_close_tag
let local_audio_label_text label_number =
  Printf.sprintf "[Audio #%d]" label_number

let local_audio_open_tag_text_with_path label_number path =
  Printf.sprintf "%s%s path=\"%s\"%s" local_audio_open_tag_prefix
    (local_audio_label_text label_number)
    path local_audio_open_tag_suffix

let is_local_audio_open_tag_text text =
  has_prefix local_audio_open_tag_prefix text
  && has_suffix local_audio_open_tag_suffix
       (String.sub text
          (String.length local_audio_open_tag_prefix)
          (String.length text - String.length local_audio_open_tag_prefix))

let is_audio_open_tag_text text = text = audio_open_tag
let is_audio_close_tag_text text = text = audio_close_tag
let is_local_audio_close_tag_text text = is_audio_close_tag_text text

let is_opening_media_label text (media : Models.content_item) =
  match media with
  | Models.Input_image _ ->
      is_local_image_open_tag_text text || is_image_open_tag_text text
  | Models.Input_audio _ ->
      is_local_audio_open_tag_text text || is_audio_open_tag_text text
  | Models.Input_text _ | Models.Output_text _ -> false

let is_closing_media_label text (media : Models.content_item) =
  match media with
  | Models.Input_image _ -> is_image_close_tag_text text
  | Models.Input_audio _ -> is_audio_close_tag_text text
  | Models.Input_text _ | Models.Output_text _ -> false

(* local image placeholders, wording verbatim *)
let local_image_error_placeholder path error =
  Models.Input_text
    { text =
        Printf.sprintf "Codex could not read the local image at `%s`: %s" path
          error }

let invalid_image_error_placeholder path error =
  Models.Input_text
    { text = Printf.sprintf "Image located at `%s` is invalid: %s" path error }

let unsupported_image_error_placeholder path mime =
  Models.Input_text
    { text =
        Printf.sprintf
          "Codex cannot attach image at `%s`: unsupported image `%s`." path
          mime }

type prompt_image_mode = Prompt_original | Prompt_resize_to_fit

let prompt_image_mode_of_detail = function
  | Models.Detail_original -> Prompt_original
  | Models.Detail_auto | Models.Detail_low | Models.Detail_high ->
      Prompt_resize_to_fit

type image_processing_error =
  | Image_read of string
  | Image_encode of string
  | Image_invalid_data_url of string
  | Image_too_large of string
  | Image_too_many_pixels of string
  | Image_decode of { message : string; invalid_image : bool }
  | Image_unsupported_format of { mime : string }

let image_processing_error_to_string = function
  | Image_read m | Image_encode m | Image_invalid_data_url m
  | Image_too_large m | Image_too_many_pixels m ->
      m
  | Image_decode { message; _ } -> message
  | Image_unsupported_format { mime } -> mime

let local_image_content_items path image_url label_number detail =
  let items = ref [] in
  (match label_number with
   | Some n ->
       items :=
         Models.Input_text
           { text = local_image_open_tag_text_with_path n path }
         :: !items
   | None -> ());
  items :=
    Models.Input_image
      { image = Models.Image_inline image_url; detail = Some detail }
    :: !items;
  (match label_number with
   | Some _ ->
       items := Models.Input_text { text = local_image_close_tag } :: !items
   | None -> ());
  List.rev !items

(* load_for_prompt_bytes is injected: Ok carries the data URL. *)
let local_image_content_items_with_label_number load_for_prompt_bytes path
    file_bytes label_number detail =
  let mode = prompt_image_mode_of_detail detail in
  match load_for_prompt_bytes path file_bytes mode with
  | Ok data_url -> local_image_content_items path data_url label_number detail
  | Error err -> (
      match err with
      | Image_read _ | Image_encode _ | Image_invalid_data_url _
      | Image_too_large _ | Image_too_many_pixels _ ->
          [ local_image_error_placeholder path
              (image_processing_error_to_string err) ]
      | Image_decode { invalid_image = true; _ } ->
          [ invalid_image_error_placeholder path
              (image_processing_error_to_string err) ]
      | Image_decode _ ->
          [ local_image_error_placeholder path
              (image_processing_error_to_string err) ]
      | Image_unsupported_format { mime } ->
          [ unsupported_image_error_placeholder path mime ])

(* ---- FunctionCallOutput content/payload helpers ---- *)

let fco_inline_audio audio_url =
  Models.Fco_input_audio { audio = Models.Audio_inline audio_url }

let fco_of_content_item (item : Models.content_item) =
  match item with
  | Models.Input_text { text } -> Models.Fco_input_text { text }
  | Models.Input_image { image; detail } ->
      Models.Fco_input_image { image; detail }
  | Models.Input_audio { audio } -> Models.Fco_input_audio { audio }
  | Models.Output_text { text; _ } -> Models.Fco_input_text { text }

let fco_payload_contains_audio (payload : Models.function_call_output_payload) =
  match payload.Models.body with
  | Models.Fco_text _ -> false
  | Models.Fco_content_items items ->
      List.exists
        (function Models.Fco_input_audio _ -> true | _ -> false)
        items

let fco_payload_text_content (payload : Models.function_call_output_payload) =
  match payload.Models.body with
  | Models.Fco_text text -> Some text
  | Models.Fco_content_items _ -> None

let fco_payload_content_items (payload : Models.function_call_output_payload) =
  match payload.Models.body with
  | Models.Fco_text _ -> None
  | Models.Fco_content_items items -> Some items

(* Display: text verbatim, content items as their JSON array. *)
let fco_payload_display (payload : Models.function_call_output_payload) =
  match payload.Models.body with
  | Models.Fco_text text -> text
  | Models.Fco_content_items items ->
      J.to_string (J.Array (List.map Models.fco_item_to_json items))

(* ---- CallToolResult (models.rs) ---- *)

type mcp_output_mode = Prefer_structured | Preserve_both

let mcp_output_mode_default = Prefer_structured

type call_tool_result = {
  ctr_content : J.t list;
  ctr_structured_content : J.t option;
  ctr_is_error : bool option;
  ctr_meta : J.t option;
}

let call_tool_result_from_error_text text =
  { ctr_content =
      [ J.obj
          [ ("type", J.some (J.String "text"));
            ("text", J.some (J.String text)) ] ];
    ctr_structured_content = None;
    ctr_is_error = Some true;
    ctr_meta = None }

let call_tool_result_from_result = function
  | Ok result -> result
  | Error error -> call_tool_result_from_error_text error

let call_tool_result_success result = result.ctr_is_error <> Some true

let mcp_www_authenticate_meta_key = "mcp/www_authenticate"

let call_tool_result_without_auth_challenge result =
  match result.ctr_meta with
  | Some (J.Object fields)
    when List.mem_assoc mcp_www_authenticate_meta_key fields ->
      { result with
        ctr_meta =
          Some
            (J.Object
               (List.filter
                  (fun (k, _) -> k <> mcp_www_authenticate_meta_key)
                  fields)) }
  | _ -> result

let as_function_call_output_payload result mode :
    Models.function_call_output_payload =
  let content_items =
    List.map
      (function
        | Mcp.Fco_input_text text -> Models.Fco_input_text { text }
        | Mcp.Fco_encrypted_content encrypted_content ->
            Models.Fco_encrypted_content { encrypted_content }
        | Mcp.Fco_input_image { image_url; detail } ->
            Models.Fco_input_image
              { image = Models.Image_inline image_url;
                detail =
                  (match detail with
                   | Some d -> Models.image_detail_of_string d
                   | None -> None) }
        | Mcp.Fco_input_audio audio_url ->
            Models.Fco_input_audio { audio = Models.Audio_inline audio_url })
      (Mcp.convert_mcp_content_to_items result.ctr_content)
  in
  let success = Some (call_tool_result_success result) in
  if
    List.exists
      (function Models.Fco_encrypted_content _ -> true | _ -> false)
      content_items
  then
    { Models.body = Models.Fco_content_items content_items; success }
  else
    match result.ctr_structured_content with
    | Some structured when structured <> J.Null -> (
        let text = J.to_string structured in
        match mode with
        | Preserve_both when content_items <> [] ->
            let items =
              List.filter_map
                (fun (block, item) ->
                  if
                    call_tool_result_success result
                    && Mcp.is_json_fallback block text
                  then None
                  else Some item)
                (List.combine result.ctr_content content_items)
            in
            let body =
              if items = [] then Models.Fco_text text
              else
                Models.Fco_content_items
                  (Models.Fco_input_text { text } :: items)
            in
            { Models.body; success }
        | Prefer_structured | Preserve_both ->
            { Models.body = Models.Fco_text text; success })
    | _ -> { Models.body = Models.Fco_content_items content_items; success }

let into_function_call_output_payload result =
  as_function_call_output_payload result Prefer_structured

(* ---- ResponseInputItem -> ResponseItem ---- *)

type response_input_item =
  | Input_message of {
      role : string;
      content : Models.content_item list;
      phase : Models.message_phase option;
    }
  | Input_function_call_output of {
      call_id : string;
      output : Models.function_call_output_payload;
    }
  | Input_mcp_tool_call_output of {
      call_id : string;
      output : call_tool_result;
    }
  | Input_custom_tool_call_output of {
      call_id : string;
      name : string option;
      output : Models.function_call_output_payload;
    }
  | Input_tool_search_output of {
      call_id : string;
      status : string;
      execution : string;
      tools : J.t list;
    }

let response_item_of_response_input_item = function
  | Input_message { role; content; phase } ->
      Models.Message
        { encrypted_content = None;
          status = None;
          id = None;
          role;
          content;
          phase;
          passthrough = None }
  | Input_function_call_output { call_id; output } ->
      Models.Function_call_output
        { id = None;
          call_id = Some call_id;
          name = None;
          namespace = None;
          output;
          passthrough = None }
  | Input_mcp_tool_call_output { call_id; output } ->
      Models.Function_call_output
        { id = None;
          call_id = Some call_id;
          name = None;
          namespace = None;
          output = into_function_call_output_payload output;
          passthrough = None }
  | Input_custom_tool_call_output { call_id; name; output } ->
      Models.Custom_tool_call_output
        { id = None; call_id; name; output; passthrough = None }
  | Input_tool_search_output { call_id; status; execution; tools } ->
      Models.Tool_search_output
        { id = None;
          call_id = Some call_id;
          status;
          execution;
          tools;
          passthrough = None }

(* ResponseInputItem wire codec (models.rs, tag="type", snake_case;
   phase/name skip_serializing_if none, payload body is the plain
   string-or-array FunctionCallOutputBody shape). *)
let response_input_item_to_json = function
  | Input_message { role; content; phase } ->
      J.obj
        [ ("type", J.some (J.String "message"));
          ("role", J.some (J.String role));
          ( "content",
            J.some (J.Array (List.map Models.content_item_to_json content)) );
          ( "phase",
            J.opt (fun p -> J.String (Models.message_phase_to_string p)) phase )
        ]
  | Input_function_call_output { call_id; output } ->
      J.obj
        [ ("type", J.some (J.String "function_call_output"));
          ("call_id", J.some (J.String call_id));
          ("output", J.some (Models.fco_payload_to_json output)) ]
  | Input_mcp_tool_call_output { call_id; output } ->
      J.obj
        [ ("type", J.some (J.String "mcp_tool_call_output"));
          ("call_id", J.some (J.String call_id));
          ( "output",
            J.some
              (J.obj
                 [ ( "content",
                     J.some (J.Array output.ctr_content) );
                   ( "structuredContent",
                     J.opt (fun v -> v) output.ctr_structured_content );
                   ("isError", J.opt J.bool output.ctr_is_error);
                   ("_meta", J.opt (fun v -> v) output.ctr_meta) ]) ) ]
  | Input_custom_tool_call_output { call_id; name; output } ->
      J.obj
        [ ("type", J.some (J.String "custom_tool_call_output"));
          ("call_id", J.some (J.String call_id));
          ("name", J.opt (fun s -> J.String s) name);
          ("output", J.some (Models.fco_payload_to_json output)) ]
  | Input_tool_search_output { call_id; status; execution; tools } ->
      J.obj
        [ ("type", J.some (J.String "tool_search_output"));
          ("call_id", J.some (J.String call_id));
          ("status", J.some (J.String status));
          ("execution", J.some (J.String execution));
          ("tools", J.some (J.Array tools)) ]

let response_input_item_of_json j =
  match J.opt_string j "type" with
  | Some "message" ->
      let rec go acc = function
        | [] -> Ok (List.rev acc)
        | x :: rest -> (
            match Models.content_item_of_json x with
            | Ok c -> go (c :: acc) rest
            | Error e -> Error e)
      in
      (match go [] (J.array_or j "content") with
       | Error e -> Error e
       | Ok content ->
           Ok
             (Input_message
                { role = J.req_string "response_input_item" j "role";
                  content;
                  phase =
                    (match J.opt_string j "phase" with
                     | Some s -> Models.message_phase_of_string s
                     | None -> None) }))
  | Some "function_call_output" -> (
      match Models.fco_payload_of_json (J.field "response_input_item" j "output") with
      | Ok output ->
          Ok
            (Input_function_call_output
               { call_id = J.req_string "response_input_item" j "call_id";
                 output })
      | Error e -> Error e)
  | Some "custom_tool_call_output" -> (
      match Models.fco_payload_of_json (J.field "response_input_item" j "output") with
      | Ok output ->
          Ok
            (Input_custom_tool_call_output
               { call_id = J.req_string "response_input_item" j "call_id";
                 name = J.opt_string j "name";
                 output })
      | Error e -> Error e)
  | Some "tool_search_output" ->
      Ok
        (Input_tool_search_output
           { call_id = J.req_string "response_input_item" j "call_id";
             status = J.req_string "response_input_item" j "status";
             execution = J.req_string "response_input_item" j "execution";
             tools = J.array_or j "tools" })
  | Some other ->
      Error (Printf.sprintf "unknown response input item type: %s" other)
  | None -> Error "response_input_item: missing type"
