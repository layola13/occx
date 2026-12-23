(* Responses-API item model (OCCX-007).
   Upstream: codex-rs/protocol/src/models.rs (ContentItem, ResponseItem,
   FunctionCallOutputPayload, LocalShell*, WebSearchAction, Reasoning*,
   BaseInstructions, PermissionProfile tag shape),
   codex-rs/protocol/src/user_input.rs (UserInput, TextElement).
   internal_chat_message_metadata_passthrough is kept as raw JSON:
   upstream InternalChatMessageMetadataPassthrough has skip_serializing
   fields (content_token_count, cell_id, executed_tool_calls, ...) whose
   exact replay rules belong to the provider track; raw preservation
   keeps rollout round-trip byte-stable. STUB: typed passthrough struct
   (models.rs InternalChatMessageMetadataPassthrough) - provider track. *)

module J = Codex_json

(* ImageDetail (models.rs, lowercase); DEFAULT_IMAGE_DETAIL = High *)
type image_detail = Detail_auto | Detail_low | Detail_high | Detail_original

let default_image_detail = Detail_high

let image_detail_to_string = function
  | Detail_auto -> "auto"
  | Detail_low -> "low"
  | Detail_high -> "high"
  | Detail_original -> "original"

let image_detail_of_string = function
  | "auto" -> Some Detail_auto
  | "low" -> Some Detail_low
  | "high" -> Some Detail_high
  | "original" -> Some Detail_original
  | _ -> None

let opt_image_detail j key =
  match J.opt_string j key with Some s -> image_detail_of_string s | None -> None

(* ImageReference / AudioReference (models.rs, untagged, flattened) *)
type image_reference = Image_inline of string (* image_url *) | Image_file of string (* file_id *)
type audio_reference = Audio_inline of string (* audio_url *) | Audio_file of string

let image_reference_fields = function
  | Image_inline url -> [ ("image_url", J.some (J.String url)) ]
  | Image_file id -> [ ("file_id", J.some (J.String id)) ]

let audio_reference_fields = function
  | Audio_inline url -> [ ("audio_url", J.some (J.String url)) ]
  | Audio_file id -> [ ("file_id", J.some (J.String id)) ]

let image_reference_of_json j =
  match (J.opt_string j "image_url", J.opt_string j "file_id") with
  | Some url, _ -> Ok (Image_inline url)
  | None, Some id -> Ok (Image_file id)
  | None, None -> Error "image reference: missing image_url/file_id"

let audio_reference_of_json j =
  match (J.opt_string j "audio_url", J.opt_string j "file_id") with
  | Some url, _ -> Ok (Audio_inline url)
  | None, Some id -> Ok (Audio_file id)
  | None, None -> Error "audio reference: missing audio_url/file_id"

(* MessagePhase (models.rs, snake_case) *)
type message_phase = Phase_commentary | Phase_partial_answer | Phase_final_answer

let message_phase_to_string = function
  | Phase_commentary -> "commentary"
  | Phase_partial_answer -> "partial_answer"
  | Phase_final_answer -> "final_answer"

let message_phase_of_string = function
  | "commentary" -> Some Phase_commentary
  | "partial_answer" -> Some Phase_partial_answer
  | "final_answer" -> Some Phase_final_answer
  | _ -> None

(* ContentItem (models.rs, tag="type", snake_case) *)
type content_item =
  | Input_text of { text : string }
  | Input_image of { image : image_reference; detail : image_detail option }
  | Input_audio of { audio : audio_reference }
  | Output_text of {
      text : string;
      annotations : J.t list option;
      logprobs : J.t list option;
    }

let input_text text = Input_text { text }

let content_item_into_text = function
  | Input_text { text } | Output_text { text; _ } -> Some text
  | Input_image _ | Input_audio _ -> None

let content_item_to_json = function
  | Input_text { text } ->
      J.obj [ ("type", J.some (J.String "input_text")); ("text", J.some (J.String text)) ]
  | Input_image { image; detail } ->
      J.obj
        (("type", J.some (J.String "input_image"))
         :: image_reference_fields image
         @ [
             ( "detail",
               J.opt (fun d -> J.String (image_detail_to_string d)) detail );
           ])
  | Input_audio { audio } ->
      J.obj (("type", J.some (J.String "input_audio")) :: audio_reference_fields audio)
  | Output_text { text; annotations; logprobs } ->
      J.obj
        [
          ("type", J.some (J.String "output_text"));
          ("text", J.some (J.String text));
          ("annotations", J.opt (fun xs -> J.Array xs) annotations);
          ("logprobs", J.opt (fun xs -> J.Array xs) logprobs);
        ]

let content_item_of_json j =
  match J.opt_string j "type" with
  | Some "input_text" -> Ok (Input_text { text = J.req_string "content_item" j "text" })
  | Some "input_image" -> (
      match image_reference_of_json j with
      | Ok image -> Ok (Input_image { image; detail = opt_image_detail j "detail" })
      | Error e -> Error e)
  | Some "input_audio" -> (
      match audio_reference_of_json j with
      | Ok audio -> Ok (Input_audio { audio })
      | Error e -> Error e)
  | Some "output_text" ->
      Ok
        (Output_text
           {
             text = J.req_string "content_item" j "text";
             annotations = J.opt_array j "annotations";
             logprobs = J.opt_array j "logprobs";
           })
  | Some other -> Error (Printf.sprintf "unknown content item type: %s" other)
  | None -> Error "content_item: missing type"

(* AgentMessageInputContent (models.rs) *)
type agent_message_input_content =
  | Agent_input_text of { text : string }
  | Agent_encrypted_content of { encrypted_content : string }

let agent_content_to_json = function
  | Agent_input_text { text } ->
      J.obj [ ("type", J.some (J.String "input_text")); ("text", J.some (J.String text)) ]
  | Agent_encrypted_content { encrypted_content } ->
      J.obj
        [
          ("type", J.some (J.String "encrypted_content"));
          ("encrypted_content", J.some (J.String encrypted_content));
        ]

let agent_content_of_json j =
  match J.opt_string j "type" with
  | Some "input_text" -> Ok (Agent_input_text { text = J.req_string "agent_content" j "text" })
  | Some "encrypted_content" ->
      Ok
        (Agent_encrypted_content
           { encrypted_content = J.req_string "agent_content" j "encrypted_content" })
  | Some other -> Error (Printf.sprintf "unknown agent message content type: %s" other)
  | None -> Error "agent_content: missing type"

(* upstream plaintext_agent_message_content *)
let plaintext_agent_message_content parts =
  let rec go acc = function
    | [] ->
        let text = String.concat "\n" (List.rev acc) in
        if String.trim text = "" then None else Some text
    | Agent_input_text { text } :: rest -> go (text :: acc) rest
    | Agent_encrypted_content _ :: _ -> None
  in
  go [] parts

(* ReasoningItemReasoningSummary / ReasoningItemContent (models.rs) *)
type reasoning_summary_item = Summary_text of { text : string }

type reasoning_content_item =
  | Reasoning_text of { text : string }
  | Reasoning_plain_text of { text : string } (* serde tag "text" *)

let reasoning_summary_item_to_json (Summary_text { text }) =
  J.obj [ ("type", J.some (J.String "summary_text")); ("text", J.some (J.String text)) ]

let reasoning_summary_item_of_json j =
  match J.opt_string j "type" with
  | Some "summary_text" -> Ok (Summary_text { text = J.req_string "reasoning_summary" j "text" })
  | Some other -> Error (Printf.sprintf "unknown reasoning summary type: %s" other)
  | None -> Error "reasoning_summary: missing type"

let reasoning_content_item_to_json = function
  | Reasoning_text { text } ->
      J.obj [ ("type", J.some (J.String "reasoning_text")); ("text", J.some (J.String text)) ]
  | Reasoning_plain_text { text } ->
      J.obj [ ("type", J.some (J.String "text")); ("text", J.some (J.String text)) ]

let reasoning_content_item_of_json j =
  match J.opt_string j "type" with
  | Some "reasoning_text" ->
      Ok (Reasoning_text { text = J.req_string "reasoning_content" j "text" })
  | Some "text" -> Ok (Reasoning_plain_text { text = J.req_string "reasoning_content" j "text" })
  | Some other -> Error (Printf.sprintf "unknown reasoning content type: %s" other)
  | None -> Error "reasoning_content: missing type"

(* LocalShellStatus / LocalShellAction (models.rs) *)
type local_shell_status = Local_completed | Local_in_progress | Local_incomplete

let local_shell_status_to_string = function
  | Local_completed -> "completed"
  | Local_in_progress -> "in_progress"
  | Local_incomplete -> "incomplete"

let local_shell_status_of_string = function
  | "completed" -> Ok Local_completed
  | "in_progress" -> Ok Local_in_progress
  | "incomplete" -> Ok Local_incomplete
  | s -> Error (Printf.sprintf "unknown local shell status: %s" s)

type local_shell_exec_action = {
  command : string list;
  timeout_ms : int64 option;
  working_directory : string option;
  env : (string * string) list option;
  user : string option;
}

type local_shell_action = Local_shell_exec of local_shell_exec_action

let local_shell_action_to_json (Local_shell_exec a) =
  (* serde internally-tagged newtype: fields flatten next to "type" *)
  J.obj
    [
      ("type", J.some (J.String "exec"));
      ("command", J.some (J.Array (List.map (fun s -> J.String s) a.command)));
      ( "timeout_ms",
        J.some (match a.timeout_ms with None -> J.Null | Some i -> J.int64 i) );
      ( "working_directory",
        J.some (match a.working_directory with None -> J.Null | Some s -> J.String s) );
      ( "env",
        J.some
          (match a.env with
           | None -> J.Null
           | Some pairs -> J.Object (List.map (fun (k, v) -> (k, J.String v)) pairs)) );
      ("user", J.some (match a.user with None -> J.Null | Some s -> J.String s));
    ]

let local_shell_action_of_json j =
  match J.opt_string j "type" with
  | Some "exec" ->
      let env =
        match J.find "env" j with
        | Some (J.Object pairs) ->
            Some (List.filter_map (fun (k, v) -> J.opt (fun s -> (k, s)) (J.as_string v)) pairs)
        | _ -> None
      in
      Ok
        (Local_shell_exec
           {
             command = J.string_list j "command";
             timeout_ms = J.opt_int64 j "timeout_ms";
             working_directory = J.opt_string j "working_directory";
             env;
             user = J.opt_string j "user";
           })
  | Some other -> Error (Printf.sprintf "unknown local shell action type: %s" other)
  | None -> Error "local_shell_action: missing type"

(* WebSearchAction (models.rs; serde(other) -> Other, payload dropped
   upstream too) *)
type web_search_action =
  | Web_search of { query : string option; queries : string list option }
  | Web_open_page of { url : string option }
  | Web_find_in_page of { url : string option; pattern : string option }
  | Web_other

let web_search_action_to_json = function
  | Web_search { query; queries } ->
      J.obj
        [
          ("type", J.some (J.String "search"));
          ("query", J.opt (fun s -> J.String s) query);
          ( "queries",
            J.opt (fun xs -> J.Array (List.map (fun s -> J.String s) xs)) queries );
        ]
  | Web_open_page { url } ->
      J.obj [ ("type", J.some (J.String "open_page")); ("url", J.opt (fun s -> J.String s) url) ]
  | Web_find_in_page { url; pattern } ->
      J.obj
        [
          ("type", J.some (J.String "find_in_page"));
          ("url", J.opt (fun s -> J.String s) url);
          ("pattern", J.opt (fun s -> J.String s) pattern);
        ]
  | Web_other -> J.obj [ ("type", J.some (J.String "other")) ]

let web_search_action_of_json j =
  match J.opt_string j "type" with
  | Some "search" ->
      Ok
        (Web_search
           {
             query = J.opt_string j "query";
             queries =
               (match J.opt_array j "queries" with
                | None -> None
                | Some xs -> Some (List.filter_map J.as_string xs));
           })
  | Some "open_page" -> Ok (Web_open_page { url = J.opt_string j "url" })
  | Some "find_in_page" ->
      Ok (Web_find_in_page { url = J.opt_string j "url"; pattern = J.opt_string j "pattern" })
  | _ -> Ok Web_other

(* FunctionCallOutputContentItem + FunctionCallOutputPayload (models.rs).
   Wire: output is a plain string or an array of content items;
   [success] is internal metadata, never serialized. *)
type function_call_output_content_item =
  | Fco_input_text of { text : string }
  | Fco_input_image of { image : image_reference; detail : image_detail option }
  | Fco_input_audio of { audio : audio_reference }
  | Fco_encrypted_content of { encrypted_content : string }

let fco_item_to_json = function
  | Fco_input_text { text } ->
      J.obj [ ("type", J.some (J.String "input_text")); ("text", J.some (J.String text)) ]
  | Fco_input_image { image; detail } ->
      J.obj
        (("type", J.some (J.String "input_image"))
         :: image_reference_fields image
         @ [ ("detail", J.opt (fun d -> J.String (image_detail_to_string d)) detail) ])
  | Fco_input_audio { audio } ->
      J.obj (("type", J.some (J.String "input_audio")) :: audio_reference_fields audio)
  | Fco_encrypted_content { encrypted_content } ->
      J.obj
        [
          ("type", J.some (J.String "encrypted_content"));
          ("encrypted_content", J.some (J.String encrypted_content));
        ]

let fco_item_of_json j =
  match J.opt_string j "type" with
  | Some "input_text" -> Ok (Fco_input_text { text = J.req_string "fco_item" j "text" })
  | Some "input_image" -> (
      match image_reference_of_json j with
      | Ok image -> Ok (Fco_input_image { image; detail = opt_image_detail j "detail" })
      | Error e -> Error e)
  | Some "input_audio" -> (
      match audio_reference_of_json j with
      | Ok audio -> Ok (Fco_input_audio { audio })
      | Error e -> Error e)
  | Some "encrypted_content" ->
      Ok
        (Fco_encrypted_content
           { encrypted_content = J.req_string "fco_item" j "encrypted_content" })
  | Some other -> Error (Printf.sprintf "unknown function call output content type: %s" other)
  | None -> Error "fco_item: missing type"

type function_call_output_body =
  | Fco_text of string
  | Fco_content_items of function_call_output_content_item list

type function_call_output_payload = {
  body : function_call_output_body;
  success : bool option;
}

let fco_from_text content = { body = Fco_text content; success = None }
let fco_from_content_items items = { body = Fco_content_items items; success = None }

let fco_payload_to_json p =
  match p.body with
  | Fco_text s -> J.String s
  | Fco_content_items items -> J.Array (List.map fco_item_to_json items)

let fco_payload_of_json = function
  | J.String s -> Ok (fco_from_text s)
  | J.Array xs ->
      let rec go acc = function
        | [] -> Ok (fco_from_content_items (List.rev acc))
        | x :: rest -> (
            match fco_item_of_json x with Ok i -> go (i :: acc) rest | Error e -> Error e)
      in
      go [] xs
  | _ -> Error "function_call_output.output: expected string or array"

(* upstream function_call_output_content_items_to_text *)
let fco_content_items_to_text items =
  let segments =
    List.filter_map
      (function
        | Fco_input_text { text } when String.trim text <> "" -> Some text
        | _ -> None)
      items
  in
  match segments with [] -> None | _ -> Some (String.concat "\n" segments)

let fco_body_to_text = function
  | Fco_text s -> Some s
  | Fco_content_items items -> fco_content_items_to_text items

(* BaseInstructions (models.rs) *)
type base_instructions_provenance =
  | Provenance_custom
  | Provenance_model of { model : string }

type base_instructions = {
  text : string;
  provenance : base_instructions_provenance option;
}

let base_instructions_to_json bi =
  J.obj
    [
      ("text", J.some (J.String bi.text));
      ( "provenance",
        J.opt
          (function
            | Provenance_custom ->
                J.obj [ ("type", J.some (J.String "custom")) ]
            | Provenance_model { model } ->
                J.obj
                  [
                    ("type", J.some (J.String "model"));
                    ("model", J.some (J.String model));
                  ])
          bi.provenance );
    ]

let base_instructions_of_json j =
  let provenance =
    match J.find "provenance" j with
    | Some p -> (
        match J.opt_string p "type" with
        | Some "custom" -> Some Provenance_custom
        | Some "model" ->
            Some (Provenance_model { model = Option.value (J.opt_string p "model") ~default:"" })
        | _ -> None)
    | None -> None
  in
  Ok { text = J.req_string "base_instructions" j "text"; provenance }

(* PermissionProfile (models.rs, tag="type", snake_case):
   managed { file_system, network } | disabled | external { network }.
   file_system (ManagedFileSystemPermissions, permissions.rs) is kept raw
   first pass. STUB: typed ManagedFileSystemPermissions + entries
   (protocol/src/permissions.rs) - sandbox track (OCCX-017). *)
type permission_profile =
  | Permission_managed of { file_system : J.t; network : string }
  | Permission_disabled
  | Permission_external of { network : string }

let built_in_permission_profile_read_only = ":read-only"
let built_in_permission_profile_workspace = ":workspace"
let built_in_permission_profile_danger_full_access = ":danger-full-access"

let permission_profile_to_json = function
  | Permission_managed { file_system; network } ->
      J.obj
        [
          ("type", J.some (J.String "managed"));
          ("file_system", J.some file_system);
          ("network", J.some (J.String network));
        ]
  | Permission_disabled -> J.obj [ ("type", J.some (J.String "disabled")) ]
  | Permission_external { network } ->
      J.obj
        [ ("type", J.some (J.String "external")); ("network", J.some (J.String network)) ]

let permission_profile_of_json j =
  match J.opt_string j "type" with
  | Some "managed" ->
      Ok
        (Permission_managed
           {
             file_system = Option.value (J.find "file_system" j) ~default:J.Null;
             network = Option.value (J.opt_string j "network") ~default:"restricted";
           })
  | Some "disabled" -> Ok Permission_disabled
  | Some "external" ->
      Ok
        (Permission_external
           { network = Option.value (J.opt_string j "network") ~default:"restricted" })
  | Some other -> Error (Printf.sprintf "unknown permission profile type: %s" other)
  | None -> Error "permission_profile: missing type"

type active_permission_profile = { id : string; extends : string option }

let active_permission_profile_to_json a =
  J.obj
    [
      ("id", J.some (J.String a.id));
      ("extends", J.opt (fun s -> J.String s) a.extends);
    ]

let active_permission_profile_of_json j =
  Ok
    {
      id = J.req_string "active_permission_profile" j "id";
      extends = J.opt_string j "extends";
    }

(* ResponseItem (models.rs, tag="type", snake_case; alias
   compaction_summary for compaction; serde(other) -> Other).
   Field order below follows upstream declaration order, which is the
   serde serialization order. [passthrough] =
   internal_chat_message_metadata_passthrough (raw, see header). *)
type response_item =
  | Additional_tools of {
      id : string option;
      role : string;
      tools : J.t list;
    }
  | Message of {
      encrypted_content : string option;
      status : string option;
      id : string option;
      role : string;
      content : content_item list;
      phase : message_phase option;
      passthrough : J.t option;
    }
  | Agent_message of {
      id : string option;
      author : string;
      recipient : string;
      content : agent_message_input_content list;
      passthrough : J.t option;
    }
  | Reasoning of {
      id : string option;
      summary : reasoning_summary_item list;
      content : reasoning_content_item list option;
      encrypted_content : string option;
      passthrough : J.t option;
    }
  | Local_shell_call of {
      encrypted_content : string option;
      id : string option;
      call_id : string option;
      status : local_shell_status;
      action : local_shell_action;
      passthrough : J.t option;
    }
  | Function_call of {
      encrypted_content : string option;
      status : string option;
      id : string option;
      name : string;
      namespace : string option;
      arguments : string;
      encrypted_function_args : string list option;
      call_id : string;
      passthrough : J.t option;
    }
  | Tool_search_call of {
      encrypted_content : string option;
      id : string option;
      call_id : string option;
      status : string option;
      execution : string;
      arguments : J.t;
      passthrough : J.t option;
    }
  | Function_call_output of {
      id : string option;
      call_id : string option;
      name : string option;
      namespace : string option;
      output : function_call_output_payload;
      passthrough : J.t option;
    }
  | Custom_tool_call of {
      encrypted_content : string option;
      id : string option;
      status : string option;
      call_id : string;
      name : string;
      namespace : string option;
      input : string;
      passthrough : J.t option;
    }
  | Custom_tool_call_output of {
      id : string option;
      call_id : string;
      name : string option;
      output : function_call_output_payload;
      passthrough : J.t option;
    }
  | Tool_search_output of {
      id : string option;
      call_id : string option;
      status : string;
      execution : string;
      tools : J.t list;
      passthrough : J.t option;
    }
  | Web_search_call of {
      encrypted_content : string option;
      id : string option;
      status : string option;
      action : web_search_action option;
      passthrough : J.t option;
    }
  | Image_generation_call of {
      encrypted_content : string option;
      id : string option;
      status : string;
      revised_prompt : string option;
      result : string;
      passthrough : J.t option;
    }
  | Compaction of {
      id : string option;
      encrypted_content : string;
      passthrough : J.t option;
    }
  | Configuration_update of { reasoning : J.t }
      (* upstream ConfigurationReasoning kept raw; STUB typed form *)
  | Compaction_trigger
  | Context_compaction of {
      id : string option;
      encrypted_content : string option;
      passthrough : J.t option;
    }
  | Other_item of J.t
      (* serde(other) upstream drops the payload; we keep the raw object
         so rollout round-trip does not lose data. Deviation noted. *)

let passthrough_field p =
  ("internal_chat_message_metadata_passthrough", p)

let opt_str_field key v = (key, J.opt (fun s -> J.String s) v)

let response_item_to_json = function
  | Additional_tools { id; role; tools } ->
      J.obj
        [
          ("type", J.some (J.String "additional_tools"));
          opt_str_field "id" id;
          ("role", J.some (J.String role));
          ("tools", J.some (J.Array tools));
        ]
  | Message { encrypted_content; status; id; role; content; phase; passthrough } ->
      J.obj
        [
          ("type", J.some (J.String "message"));
          opt_str_field "encrypted_content" encrypted_content;
          opt_str_field "status" status;
          opt_str_field "id" id;
          ("role", J.some (J.String role));
          ("content", J.some (J.Array (List.map content_item_to_json content)));
          ( "phase",
            J.opt (fun p -> J.String (message_phase_to_string p)) phase );
          passthrough_field passthrough;
        ]
  | Agent_message { id; author; recipient; content; passthrough } ->
      J.obj
        [
          ("type", J.some (J.String "agent_message"));
          opt_str_field "id" id;
          ("author", J.some (J.String author));
          ("recipient", J.some (J.String recipient));
          ("content", J.some (J.Array (List.map agent_content_to_json content)));
          passthrough_field passthrough;
        ]
  | Reasoning { id; summary; content; encrypted_content; passthrough } ->
      J.obj
        [
          ("type", J.some (J.String "reasoning"));
          opt_str_field "id" id;
          ( "summary",
            J.some (J.Array (List.map reasoning_summary_item_to_json summary)) );
          ( "content",
            (* should_serialize_reasoning_content: skip None/empty *)
            match content with
            | None | Some [] -> None
            | Some xs -> J.some (J.Array (List.map reasoning_content_item_to_json xs)) );
          ( "encrypted_content",
            J.some
              (match encrypted_content with None -> J.Null | Some s -> J.String s) );
          passthrough_field passthrough;
        ]
  | Local_shell_call { encrypted_content; id; call_id; status; action; passthrough } ->
      J.obj
        [
          ("type", J.some (J.String "local_shell_call"));
          opt_str_field "encrypted_content" encrypted_content;
          opt_str_field "id" id;
          ( "call_id",
            J.some (match call_id with None -> J.Null | Some s -> J.String s) );
          ("status", J.some (J.String (local_shell_status_to_string status)));
          ("action", J.some (local_shell_action_to_json action));
          passthrough_field passthrough;
        ]
  | Function_call
      { encrypted_content; status; id; name; namespace; arguments;
        encrypted_function_args; call_id; passthrough } ->
      J.obj
        [
          ("type", J.some (J.String "function_call"));
          opt_str_field "encrypted_content" encrypted_content;
          opt_str_field "status" status;
          opt_str_field "id" id;
          ("name", J.some (J.String name));
          opt_str_field "namespace" namespace;
          ("arguments", J.some (J.String arguments));
          ( "encrypted_function_args",
            J.opt
              (fun xs -> J.Array (List.map (fun s -> J.String s) xs))
              encrypted_function_args );
          ("call_id", J.some (J.String call_id));
          passthrough_field passthrough;
        ]
  | Tool_search_call { encrypted_content; id; call_id; status; execution; arguments; passthrough } ->
      J.obj
        [
          ("type", J.some (J.String "tool_search_call"));
          opt_str_field "encrypted_content" encrypted_content;
          opt_str_field "id" id;
          ( "call_id",
            J.some (match call_id with None -> J.Null | Some s -> J.String s) );
          opt_str_field "status" status;
          ("execution", J.some (J.String execution));
          ("arguments", J.some arguments);
          passthrough_field passthrough;
        ]
  | Function_call_output { id; call_id; name; namespace; output; passthrough } ->
      J.obj
        [
          ("type", J.some (J.String "function_call_output"));
          opt_str_field "id" id;
          opt_str_field "call_id" call_id;
          opt_str_field "name" name;
          opt_str_field "namespace" namespace;
          ("output", J.some (fco_payload_to_json output));
          passthrough_field passthrough;
        ]
  | Custom_tool_call
      { encrypted_content; id; status; call_id; name; namespace; input; passthrough } ->
      J.obj
        [
          ("type", J.some (J.String "custom_tool_call"));
          opt_str_field "encrypted_content" encrypted_content;
          opt_str_field "id" id;
          opt_str_field "status" status;
          ("call_id", J.some (J.String call_id));
          ("name", J.some (J.String name));
          opt_str_field "namespace" namespace;
          ("input", J.some (J.String input));
          passthrough_field passthrough;
        ]
  | Custom_tool_call_output { id; call_id; name; output; passthrough } ->
      J.obj
        [
          ("type", J.some (J.String "custom_tool_call_output"));
          opt_str_field "id" id;
          ("call_id", J.some (J.String call_id));
          opt_str_field "name" name;
          ("output", J.some (fco_payload_to_json output));
          passthrough_field passthrough;
        ]
  | Tool_search_output { id; call_id; status; execution; tools; passthrough } ->
      J.obj
        [
          ("type", J.some (J.String "tool_search_output"));
          opt_str_field "id" id;
          ( "call_id",
            J.some (match call_id with None -> J.Null | Some s -> J.String s) );
          ("status", J.some (J.String status));
          ("execution", J.some (J.String execution));
          ("tools", J.some (J.Array tools));
          passthrough_field passthrough;
        ]
  | Web_search_call { encrypted_content; id; status; action; passthrough } ->
      J.obj
        [
          ("type", J.some (J.String "web_search_call"));
          opt_str_field "encrypted_content" encrypted_content;
          opt_str_field "id" id;
          opt_str_field "status" status;
          ("action", J.opt web_search_action_to_json action);
          passthrough_field passthrough;
        ]
  | Image_generation_call
      { encrypted_content; id; status; revised_prompt; result; passthrough } ->
      J.obj
        [
          ("type", J.some (J.String "image_generation_call"));
          opt_str_field "encrypted_content" encrypted_content;
          opt_str_field "id" id;
          ("status", J.some (J.String status));
          opt_str_field "revised_prompt" revised_prompt;
          ("result", J.some (J.String result));
          passthrough_field passthrough;
        ]
  | Compaction { id; encrypted_content; passthrough } ->
      J.obj
        [
          ("type", J.some (J.String "compaction"));
          opt_str_field "id" id;
          ("encrypted_content", J.some (J.String encrypted_content));
          passthrough_field passthrough;
        ]
  | Configuration_update { reasoning } ->
      J.obj
        [
          ("type", J.some (J.String "configuration_update"));
          ("reasoning", J.some reasoning);
        ]
  | Compaction_trigger -> J.obj [ ("type", J.some (J.String "compaction_trigger")) ]
  | Context_compaction { id; encrypted_content; passthrough } ->
      J.obj
        [
          ("type", J.some (J.String "context_compaction"));
          opt_str_field "id" id;
          opt_str_field "encrypted_content" encrypted_content;
          passthrough_field passthrough;
        ]
  | Other_item raw -> raw

let ( >>= ) r f = match r with Ok v -> f v | Error e -> Error e

let map_result f xs =
  let rec go acc = function
    | [] -> Ok (List.rev acc)
    | x :: rest -> f x >>= fun v -> go (v :: acc) rest
  in
  go [] xs

let response_item_of_json j =
  let passthrough = J.find "internal_chat_message_metadata_passthrough" j in
  let passthrough =
    match passthrough with Some J.Null -> None | other -> other
  in
  match J.opt_string j "type" with
  | Some "additional_tools" ->
      Ok
        (Additional_tools
           {
             id = J.opt_string j "id";
             role = J.req_string "response_item" j "role";
             tools = J.array_or j "tools";
           })
  | Some "message" ->
      map_result content_item_of_json (J.array_or j "content") >>= fun content ->
      Ok
        (Message
           {
             encrypted_content = J.opt_string j "encrypted_content";
             status = J.opt_string j "status";
             id = J.opt_string j "id";
             role = J.req_string "response_item" j "role";
             content;
             phase =
               (match J.opt_string j "phase" with
                | Some s -> message_phase_of_string s
                | None -> None);
             passthrough;
           })
  | Some "agent_message" ->
      map_result agent_content_of_json (J.array_or j "content") >>= fun content ->
      Ok
        (Agent_message
           {
             id = J.opt_string j "id";
             author = J.req_string "response_item" j "author";
             recipient = J.req_string "response_item" j "recipient";
             content;
             passthrough;
           })
  | Some "reasoning" ->
      map_result reasoning_summary_item_of_json (J.array_or j "summary")
      >>= fun summary ->
      (match J.opt_array j "content" with
       | None -> Ok None
       | Some xs -> map_result reasoning_content_item_of_json xs >>= fun ys -> Ok (Some ys))
      >>= fun content ->
      Ok
        (Reasoning
           {
             id = J.opt_string j "id";
             summary;
             content;
             encrypted_content = J.opt_string j "encrypted_content";
             passthrough;
           })
  | Some "local_shell_call" ->
      local_shell_status_of_string (J.req_string "response_item" j "status")
      >>= fun status ->
      local_shell_action_of_json (J.field "response_item" j "action") >>= fun action ->
      Ok
        (Local_shell_call
           {
             encrypted_content = J.opt_string j "encrypted_content";
             id = J.opt_string j "id";
             call_id = J.opt_string j "call_id";
             status;
             action;
             passthrough;
           })
  | Some "function_call" ->
      Ok
        (Function_call
           {
             encrypted_content = J.opt_string j "encrypted_content";
             status = J.opt_string j "status";
             id = J.opt_string j "id";
             name = J.req_string "response_item" j "name";
             namespace = J.opt_string j "namespace";
             arguments = J.req_string "response_item" j "arguments";
             encrypted_function_args =
               (match J.opt_array j "encrypted_function_args" with
                | None -> None
                | Some xs -> Some (List.filter_map J.as_string xs));
             call_id = J.req_string "response_item" j "call_id";
             passthrough;
           })
  | Some "tool_search_call" ->
      Ok
        (Tool_search_call
           {
             encrypted_content = J.opt_string j "encrypted_content";
             id = J.opt_string j "id";
             call_id = J.opt_string j "call_id";
             status = J.opt_string j "status";
             execution = J.req_string "response_item" j "execution";
             arguments = Option.value (J.find "arguments" j) ~default:J.Null;
             passthrough;
           })
  | Some "function_call_output" ->
      fco_payload_of_json (J.field "response_item" j "output") >>= fun output ->
      Ok
        (Function_call_output
           {
             id = J.opt_string j "id";
             call_id = J.opt_string j "call_id";
             name = J.opt_string j "name";
             namespace = J.opt_string j "namespace";
             output;
             passthrough;
           })
  | Some "custom_tool_call" ->
      Ok
        (Custom_tool_call
           {
             encrypted_content = J.opt_string j "encrypted_content";
             id = J.opt_string j "id";
             status = J.opt_string j "status";
             call_id = J.req_string "response_item" j "call_id";
             name = J.req_string "response_item" j "name";
             namespace = J.opt_string j "namespace";
             input = J.req_string "response_item" j "input";
             passthrough;
           })
  | Some "custom_tool_call_output" ->
      fco_payload_of_json (J.field "response_item" j "output") >>= fun output ->
      Ok
        (Custom_tool_call_output
           {
             id = J.opt_string j "id";
             call_id = J.req_string "response_item" j "call_id";
             name = J.opt_string j "name";
             output;
             passthrough;
           })
  | Some "tool_search_output" ->
      Ok
        (Tool_search_output
           {
             id = J.opt_string j "id";
             call_id = J.opt_string j "call_id";
             status = J.req_string "response_item" j "status";
             execution = J.req_string "response_item" j "execution";
             tools = J.array_or j "tools";
             passthrough;
           })
  | Some "web_search_call" ->
      Ok
        (Web_search_call
           {
             encrypted_content = J.opt_string j "encrypted_content";
             id = J.opt_string j "id";
             status = J.opt_string j "status";
             action =
               (match J.find "action" j with
                | None | Some J.Null -> None
                | Some a -> (
                    match web_search_action_of_json a with Ok v -> Some v | Error _ -> None));
             passthrough;
           })
  | Some "image_generation_call" ->
      Ok
        (Image_generation_call
           {
             encrypted_content = J.opt_string j "encrypted_content";
             id = J.opt_string j "id";
             status = J.req_string "response_item" j "status";
             revised_prompt = J.opt_string j "revised_prompt";
             result = J.req_string "response_item" j "result";
             passthrough;
           })
  | Some ("compaction" | "compaction_summary") ->
      Ok
        (Compaction
           {
             id = J.opt_string j "id";
             encrypted_content = J.req_string "response_item" j "encrypted_content";
             passthrough;
           })
  | Some "configuration_update" ->
      Ok
        (Configuration_update
           { reasoning = Option.value (J.find "reasoning" j) ~default:J.Null })
  | Some "compaction_trigger" -> Ok Compaction_trigger
  | Some "context_compaction" ->
      Ok
        (Context_compaction
           {
             id = J.opt_string j "id";
             encrypted_content = J.opt_string j "encrypted_content";
             passthrough;
           })
  | Some _ -> Ok (Other_item j)
  | None -> Error "response_item: missing type"

(* UserInput (user_input.rs, tag="type", snake_case) *)
let max_user_input_text_chars = 1 lsl 20
let question_quote_prefix = "> Re: "

type text_element = { start : int; end_ : int; placeholder : string option }

type user_input =
  | User_text of { text : string; text_elements : text_element list }
  | User_image of { image : image_reference; detail : image_detail option }
  | User_local_image of { path : string; detail : image_detail option }
  | User_audio of { audio : audio_reference }
  | User_local_audio of { path : string }
  | User_skill of { name : string; path : string }
  | User_mention of { name : string; path : string }

let text_element_to_json te =
  J.obj
    [
      ( "byte_range",
        J.some
          (J.obj
             [ ("start", J.some (J.int te.start)); ("end", J.some (J.int te.end_)) ]) );
      ( "placeholder",
        J.some (match te.placeholder with None -> J.Null | Some s -> J.String s) );
    ]

let text_element_of_json j =
  let range = Option.value (J.find "byte_range" j) ~default:(J.Object []) in
  {
    start = Int64.to_int (J.int64_or range "start" 0L);
    end_ = Int64.to_int (J.int64_or range "end" 0L);
    placeholder = J.opt_string j "placeholder";
  }

let user_input_to_json = function
  | User_text { text; text_elements } ->
      J.obj
        [
          ("type", J.some (J.String "text"));
          ("text", J.some (J.String text));
          ( "text_elements",
            J.some (J.Array (List.map text_element_to_json text_elements)) );
        ]
  | User_image { image; detail } ->
      J.obj
        (("type", J.some (J.String "image"))
         :: image_reference_fields image
         @ [ ("detail", J.opt (fun d -> J.String (image_detail_to_string d)) detail) ])
  | User_local_image { path; detail } ->
      J.obj
        [
          ("type", J.some (J.String "local_image"));
          ("path", J.some (J.String path));
          ("detail", J.opt (fun d -> J.String (image_detail_to_string d)) detail);
        ]
  | User_audio { audio } ->
      J.obj (("type", J.some (J.String "audio")) :: audio_reference_fields audio)
  | User_local_audio { path } ->
      J.obj [ ("type", J.some (J.String "local_audio")); ("path", J.some (J.String path)) ]
  | User_skill { name; path } ->
      J.obj
        [
          ("type", J.some (J.String "skill"));
          ("name", J.some (J.String name));
          ("path", J.some (J.String path));
        ]
  | User_mention { name; path } ->
      J.obj
        [
          ("type", J.some (J.String "mention"));
          ("name", J.some (J.String name));
          ("path", J.some (J.String path));
        ]

let user_input_of_json j =
  match J.opt_string j "type" with
  | Some "text" ->
      Ok
        (User_text
           {
             text = J.req_string "user_input" j "text";
             text_elements = List.map text_element_of_json (J.array_or j "text_elements");
           })
  | Some "image" -> (
      match image_reference_of_json j with
      | Ok image -> Ok (User_image { image; detail = opt_image_detail j "detail" })
      | Error e -> Error e)
  | Some "local_image" ->
      Ok
        (User_local_image
           {
             path = J.req_string "user_input" j "path";
             detail = opt_image_detail j "detail";
           })
  | Some "audio" -> (
      match audio_reference_of_json j with
      | Ok audio -> Ok (User_audio { audio })
      | Error e -> Error e)
  | Some "local_audio" -> Ok (User_local_audio { path = J.req_string "user_input" j "path" })
  | Some "skill" ->
      Ok
        (User_skill
           {
             name = J.req_string "user_input" j "name";
             path = J.req_string "user_input" j "path";
           })
  | Some "mention" ->
      Ok
        (User_mention
           {
             name = J.req_string "user_input" j "name";
             path = J.req_string "user_input" j "path";
           })
  | Some other -> Error (Printf.sprintf "unknown user input type: %s" other)
  | None -> Error "user_input: missing type"
