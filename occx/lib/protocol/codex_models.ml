(* Responses-API item model (OCCX-007).
   Upstream: codex-rs/protocol/src/models.rs (ContentItem, ResponseItem,
   FunctionCallOutputPayload, LocalShell*, WebSearchAction, Reasoning*,
   BaseInstructions, PermissionProfile tag shape),
   codex-rs/protocol/src/user_input.rs (UserInput, TextElement).
   Depth round: typed InternalChatMessageMetadataPassthrough
   (models.rs + models/{item_metadata,executed_tool_calls}.rs) with
   upstream skip_serializing / skip_deserializing replay rules,
   typed ManagedFileSystemPermissions + entries (permissions.rs),
   AdditionalPermissionProfile, ConfigurationReasoning
   (models/configuration_update.rs). Reuse: none from ococ (codex
   semantics); JSON via Codex_json. *)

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

(* Strict serde-form helpers (round 51 negative probes):
   required fields may not be absent, Option fields may be
   absent/null but a present wrong-typed value is an Error,
   never a silent None / dropped element / exception. *)
let ( >>= ) r f = match r with Ok v -> f v | Error e -> Error e

let map_result f xs =
  let rec go acc = function
    | [] -> Ok (List.rev acc)
    | x :: rest -> f x >>= fun v -> go (v :: acc) rest
  in
  go [] xs

let type_error key expected =
  Error ("invalid type for `" ^ key ^ "`, expected " ^ expected)

(* Sandbox full-logic scan (round 54): serde reports a
   duplicated known field instead of letting the first
   spelling win; duplicated unknown fields stay ignored.
   Legacy read/write roots are Vec<AbsolutePathBuf>, so a
   relative root is the verbatim no-guard deserialize
   error and an absolute root normalizes. *)
let duplicate_known_field j names =
  match j with
  | J.Object fields ->
      List.find_opt
        (fun name ->
          List.length (List.filter (fun (k, _) -> k = name) fields) > 1)
        names
  | _ -> None

let check_no_duplicate_fields j names =
  match duplicate_known_field j names with
  | Some name -> Error ("duplicate field `" ^ name ^ "`")
  | None -> Ok ()

let normalize_absolute_path path =
  let components =
    List.fold_left
      (fun acc component ->
        match component with
        | "" | "." -> acc
        | ".." -> ( match acc with _ :: rest -> rest | [] -> [])
        | _ -> component :: acc)
      [] (String.split_on_char '/' path)
  in
  "/" ^ String.concat "/" (List.rev components)

let absolute_path_of_string path =
  if String.length path > 0 && path.[0] = '/' then
    Ok (normalize_absolute_path path)
  else Error "AbsolutePathBuf deserialized without a base path"

let req_string_r j key =
  match J.find key j with
  | Some (J.String v) -> Ok v
  | None -> Error ("missing field `" ^ key ^ "`")
  | Some _ -> type_error key "a string"

let opt_string_r j key =
  match J.find key j with
  | None | Some J.Null -> Ok None
  | Some (J.String v) -> Ok (Some v)
  | Some _ -> type_error key "a string"

(* Round 63: an Option field without #[serde(default)] is a
   required key whose value may be null; absence is a missing
   field error, never a fabricated None. *)
let req_opt_string_r j key =
  match J.find key j with
  | None -> Error ("missing field `" ^ key ^ "`")
  | Some J.Null -> Ok None
  | Some (J.String v) -> Ok (Some v)
  | Some _ -> type_error key "a string"

let req_array_r j key =
  match J.find key j with
  | Some (J.Array xs) -> Ok xs
  | None -> Error ("missing field `" ^ key ^ "`")
  | Some _ -> type_error key "a sequence"

let opt_array_r j key =
  match J.find key j with
  | None | Some J.Null -> Ok None
  | Some (J.Array xs) -> Ok (Some xs)
  | Some _ -> type_error key "a sequence"

let string_element = function
  | J.String v -> Ok v
  | _ -> Error "invalid type: expected a string element"

let req_string_list_r j key = req_array_r j key >>= map_result string_element

let opt_string_list_r j key =
  opt_array_r j key >>= function
  | None -> Ok None
  | Some xs -> map_result string_element xs >>= fun ys -> Ok (Some ys)

let opt_detail_r j =
  match J.find "detail" j with
  | None | Some J.Null -> Ok None
  | Some (J.String v) -> (
      match image_detail_of_string v with
      | Some d -> Ok (Some d)
      | None -> Error ("unknown variant `" ^ v ^ "` for `detail`"))
  | Some _ -> type_error "detail" "a string"

let req_field_r j key =
  match J.find key j with
  | Some v -> Ok v
  | None -> Error ("missing field `" ^ key ^ "`")

(* ImageReference / AudioReference (models.rs, untagged, flattened) *)
type image_reference = Image_inline of string (* image_url *) | Image_file of string (* file_id *)
type audio_reference = Audio_inline of string (* audio_url *) | Audio_file of string

let image_reference_fields = function
  | Image_inline url -> [ ("image_url", J.some (J.String url)) ]
  | Image_file id -> [ ("file_id", J.some (J.String id)) ]

let audio_reference_fields = function
  | Audio_inline url -> [ ("audio_url", J.some (J.String url)) ]
  | Audio_file id -> [ ("file_id", J.some (J.String id)) ]

(* Untagged (round 63): the inline variant only matches a
   single string url field; a duplicated or wrong-typed url
   makes that variant fail and serde falls through to the
   file variant, which likewise needs a single string
   file_id. Unknown extra fields stay ignored. *)
let untagged_reference j url_key =
  let single_string key =
    match j with
    | J.Object fields -> (
        match List.filter (fun (k, _) -> k = key) fields with
        | [ (_, J.String v) ] -> Some v
        | _ -> None)
    | _ -> None
  in
  match single_string url_key with
  | Some url -> Ok (`Inline url)
  | None -> (
      match single_string "file_id" with
      | Some id -> Ok (`File id)
      | None -> Error "media reference: missing url/file_id")

let image_reference_of_json j =
  match untagged_reference j "image_url" with
  | Ok (`Inline url) -> Ok (Image_inline url)
  | Ok (`File id) -> Ok (Image_file id)
  | Error e -> Error e

let audio_reference_of_json j =
  match untagged_reference j "audio_url" with
  | Ok (`Inline url) -> Ok (Audio_inline url)
  | Ok (`File id) -> Ok (Audio_file id)
  | Error e -> Error e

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
  match
    check_no_duplicate_fields j
      [ "type"; "text"; "detail"; "annotations"; "logprobs" ]
  with
  | Error e -> Error e
  | Ok () -> (
  match J.opt_string j "type" with
  | Some "input_text" ->
      req_string_r j "text" >>= fun text -> Ok (Input_text { text })
  | Some "input_image" ->
      image_reference_of_json j >>= fun image ->
      opt_detail_r j >>= fun detail -> Ok (Input_image { image; detail })
  | Some "input_audio" ->
      audio_reference_of_json j >>= fun audio -> Ok (Input_audio { audio })
  | Some "output_text" ->
      req_string_r j "text" >>= fun text ->
      opt_array_r j "annotations" >>= fun annotations ->
      opt_array_r j "logprobs" >>= fun logprobs ->
      Ok (Output_text { text; annotations; logprobs })
  | Some other -> Error (Printf.sprintf "unknown content item type: %s" other)
  | None -> Error "content_item: missing type")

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
  match
    check_no_duplicate_fields j [ "type"; "text"; "encrypted_content" ]
  with
  | Error e -> Error e
  | Ok () -> (
  match J.opt_string j "type" with
  | Some "input_text" ->
      req_string_r j "text" >>= fun text -> Ok (Agent_input_text { text })
  | Some "encrypted_content" ->
      req_string_r j "encrypted_content" >>= fun encrypted_content ->
      Ok (Agent_encrypted_content { encrypted_content })
  | Some other -> Error (Printf.sprintf "unknown agent message content type: %s" other)
  | None -> Error "agent_content: missing type")

(* upstream plaintext_agent_message_content *)
let plaintext_agent_message_content parts =
  let rec go acc = function
    | [] ->
        let text = String.concat "\n" (List.rev acc) in
        if J.rust_trim text = "" then None else Some text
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
  match check_no_duplicate_fields j [ "type"; "text" ] with
  | Error e -> Error e
  | Ok () -> (
  match J.opt_string j "type" with
  | Some "summary_text" ->
      req_string_r j "text" >>= fun text -> Ok (Summary_text { text })
  | Some other -> Error (Printf.sprintf "unknown reasoning summary type: %s" other)
  | None -> Error "reasoning_summary: missing type")

let reasoning_content_item_to_json = function
  | Reasoning_text { text } ->
      J.obj [ ("type", J.some (J.String "reasoning_text")); ("text", J.some (J.String text)) ]
  | Reasoning_plain_text { text } ->
      J.obj [ ("type", J.some (J.String "text")); ("text", J.some (J.String text)) ]

let reasoning_content_item_of_json j =
  match check_no_duplicate_fields j [ "type"; "text" ] with
  | Error e -> Error e
  | Ok () -> (
  match J.opt_string j "type" with
  | Some "reasoning_text" ->
      req_string_r j "text" >>= fun text -> Ok (Reasoning_text { text })
  | Some "text" ->
      req_string_r j "text" >>= fun text -> Ok (Reasoning_plain_text { text })
  | Some other -> Error (Printf.sprintf "unknown reasoning content type: %s" other)
  | None -> Error "reasoning_content: missing type")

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
  match
    check_no_duplicate_fields j
      [ "type"; "command"; "timeout_ms"; "working_directory"; "env";
        "user" ]
  with
  | Error e -> Error e
  | Ok () -> (
  match J.opt_string j "type" with
  | Some "exec" ->
      req_string_list_r j "command" >>= fun command ->
      (* LocalShellExecAction options carry no serde default
         (round 63): each key is required, null allowed. *)
      (match J.find "timeout_ms" j with
       | None -> Error "missing field `timeout_ms`"
       | Some J.Null -> Ok None
       | Some (J.Number n)
         when n <> "" && String.for_all (fun c -> c >= '0' && c <= '9') n -> (
           try Ok (Some (Int64.of_string n))
           with _ -> type_error "timeout_ms" "an unsigned 64-bit integer")
       | Some _ -> type_error "timeout_ms" "an unsigned 64-bit integer")
      >>= fun timeout_ms ->
      req_opt_string_r j "working_directory"
      >>= fun working_directory ->
      (match J.find "env" j with
       | None -> Error "missing field `env`"
       | Some J.Null -> Ok None
       | Some (J.Object pairs) ->
           map_result
             (fun (k, v) -> string_element v >>= fun s -> Ok (k, s))
             pairs
           >>= fun pairs -> Ok (Some pairs)
       | Some _ -> type_error "env" "a map")
      >>= fun env ->
      req_opt_string_r j "user" >>= fun user ->
      Ok
        (Local_shell_exec
           { command; timeout_ms; working_directory; env; user })
  | Some other -> Error (Printf.sprintf "unknown local shell action type: %s" other)
  | None -> Error "local_shell_action: missing type")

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
  match
    check_no_duplicate_fields j
      [ "type"; "query"; "queries"; "url"; "pattern" ]
  with
  | Error e -> Error e
  | Ok () -> (
  match J.opt_string j "type" with
  | Some "search" ->
      opt_string_r j "query" >>= fun query ->
      opt_string_list_r j "queries" >>= fun queries ->
      Ok (Web_search { query; queries })
  | Some "open_page" ->
      opt_string_r j "url" >>= fun url -> Ok (Web_open_page { url })
  | Some "find_in_page" ->
      opt_string_r j "url" >>= fun url ->
      opt_string_r j "pattern" >>= fun pattern ->
      Ok (Web_find_in_page { url; pattern })
  | Some _unknown_future_tag -> Ok Web_other
  | None -> Error "web_search_action: missing field `type`")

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
  match
    check_no_duplicate_fields j
      [ "type"; "text"; "detail"; "encrypted_content" ]
  with
  | Error e -> Error e
  | Ok () -> (
  match J.opt_string j "type" with
  | Some "input_text" ->
      req_string_r j "text" >>= fun text -> Ok (Fco_input_text { text })
  | Some "input_image" ->
      image_reference_of_json j >>= fun image ->
      opt_detail_r j >>= fun detail -> Ok (Fco_input_image { image; detail })
  | Some "input_audio" ->
      audio_reference_of_json j >>= fun audio -> Ok (Fco_input_audio { audio })
  | Some "encrypted_content" ->
      req_string_r j "encrypted_content" >>= fun encrypted_content ->
      Ok (Fco_encrypted_content { encrypted_content })
  | Some other -> Error (Printf.sprintf "unknown function call output content type: %s" other)
  | None -> Error "fco_item: missing type")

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
        | Fco_input_text { text } when J.rust_trim text <> "" -> Some text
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
  check_no_duplicate_fields j [ "text"; "provenance" ] >>= fun () ->
  req_string_r j "text" >>= fun text ->
  (match J.find "provenance" j with
   | None | Some J.Null -> Ok None
   | Some (J.Object _ as p) -> (
       (* serde tagged-enum form: a duplicated tag or model
          field is a duplicate-field error, never first-wins *)
       match check_no_duplicate_fields p [ "type"; "model" ] with
       | Error e -> Error e
       | Ok () -> (
       match J.opt_string p "type" with
       | Some "custom" -> Ok (Some Provenance_custom)
       | Some "model" ->
           req_string_r p "model" >>= fun model ->
           Ok (Some (Provenance_model { model }))
       | Some other ->
           Error ("unknown variant `" ^ other ^ "` for `provenance`")
       | None -> Error "missing field `type` for `provenance`"))
   | Some _ -> type_error "provenance" "a struct")
  >>= fun provenance -> Ok { text; provenance }


(* ---- Depth: permissions entry types (protocol/src/permissions.rs) ---- *)
type file_system_access_mode = Access_read | Access_write | Access_deny

let file_system_access_mode_to_string = function
  | Access_read -> "read" | Access_write -> "write" | Access_deny -> "deny"

let file_system_access_mode_of_string = function
  | "read" -> Ok Access_read
  | "write" -> Ok Access_write
  | "deny" | "none" (* legacy alias *) -> Ok Access_deny
  | s -> Error ("unknown variant `" ^ s ^ "`, expected one of `read`, `write`, `deny`")

let access_can_read = function Access_deny -> false | _ -> true
let access_can_write = function Access_write -> true | _ -> false
(* conflict precedence: deny > write > read *)
let access_precedence = function Access_read -> 0 | Access_write -> 1 | Access_deny -> 2

type file_system_special_path =
  | Special_inherited_metadata of { source : string }
  | Special_root
  | Special_minimal
  | Special_project_roots of { subpath : string option }
  | Special_tmpdir
  | Special_slash_tmp
  | Special_unknown of { path : string; subpath : string option }

let special_path_to_json = function
  | Special_inherited_metadata { source } ->
      J.obj [ ("kind", J.some (J.String "inherited_metadata"));
              ("source", J.some (J.String source)) ]
  | Special_root -> J.obj [ ("kind", J.some (J.String "root")) ]
  | Special_minimal -> J.obj [ ("kind", J.some (J.String "minimal")) ]
  | Special_project_roots { subpath } ->
      J.obj [ ("kind", J.some (J.String "project_roots"));
              ("subpath", J.opt (fun s -> J.String s) subpath) ]
  | Special_tmpdir -> J.obj [ ("kind", J.some (J.String "tmpdir")) ]
  | Special_slash_tmp -> J.obj [ ("kind", J.some (J.String "slash_tmp")) ]
  | Special_unknown { path; subpath } ->
      J.obj [ ("kind", J.some (J.String "unknown"));
              ("path", J.some (J.String path));
              ("subpath", J.opt (fun s -> J.String s) subpath) ]

(* Strict serde form (round 49): source/path are required
   strings where the variant carries them and subpath is
   Option<String>; unknown kind tokens stay representable
   (forward-compat, permissions.rs) but a wrong-typed
   subpath is still an error. *)
let special_path_of_json j =
  match
    check_no_duplicate_fields j [ "kind"; "source"; "subpath"; "path" ]
  with
  | Error e -> Error e
  | Ok () ->
  let subpath =
    match J.find "subpath" j with
    | None | Some J.Null -> Ok None
    | Some (J.String v) -> Ok (Some v)
    | Some _ -> Error "invalid type for `subpath`, expected a string"
  in
  match J.opt_string j "kind" with
  | Some "inherited_metadata" -> (
      match J.find "source" j with
      | Some (J.String source) ->
          (* source is AbsolutePathBuf upstream *)
          Result.map
            (fun source -> Special_inherited_metadata { source })
            (absolute_path_of_string source)
      | None -> Error "missing field `source`"
      | Some _ -> Error "invalid type for `source`, expected a string")
  | Some "root" -> Ok Special_root
  | Some "minimal" -> Ok Special_minimal
  | Some ("project_roots" | "current_working_directory") ->
      Result.map (fun subpath -> Special_project_roots { subpath }) subpath
  | Some "tmpdir" -> Ok Special_tmpdir
  | Some "slash_tmp" -> Ok Special_slash_tmp
  | Some "unknown" -> (
      match (J.find "path" j, subpath) with
      | Some (J.String path), Ok subpath ->
          Ok (Special_unknown { path; subpath })
      | _, Error e -> Error e
      | None, _ -> Error "missing field `path`"
      | Some _, _ -> Error "invalid type for `path`, expected a string")
  | Some other ->
      (* forward-compat: unknown tokens stay representable (permissions.rs) *)
      Result.map
        (fun subpath -> Special_unknown { path = other; subpath })
        subpath
  | None -> Error "file_system_special_path: missing field `kind`"

(* FileSystemPath / RawFileSystemPath (tag="type", snake_case) *)
type file_system_path =
  | Fs_path of string (* PathUri / legacy absolute path string *)
  | Fs_glob_pattern of string
  | Fs_special of file_system_special_path

let file_system_path_to_json = function
  | Fs_path path ->
      J.obj [ ("type", J.some (J.String "path")); ("path", J.some (J.String path)) ]
  | Fs_glob_pattern pattern ->
      J.obj [ ("type", J.some (J.String "glob_pattern"));
              ("pattern", J.some (J.String pattern)) ]
  | Fs_special value ->
      J.obj [ ("type", J.some (J.String "special"));
              ("value", J.some (special_path_to_json value)) ]

let file_system_path_of_json j =
  match
    check_no_duplicate_fields j [ "type"; "path"; "pattern"; "value" ]
  with
  | Error e -> Error e
  | Ok () -> (
  match J.opt_string j "type" with
  | Some "path" ->
      (match J.find "path" j with
       | Some (J.String p) ->
           (* RawFileSystemPath::Path converts through
              path_uri_from_raw upstream: a native absolute
              path (POSIX or Windows spelling) or a file://
              URI; a plain relative spelling fails both
              arms and must not become a grant. *)
           if
             Codex_path_uri.legacy_app_path_string_infer_absolute_path_convention
               { Codex_path_uri.laps_value = p }
             <> None
             || (match Codex_path_uri.path_uri_parse p with
                 | Ok _ -> true
                 | Error _ -> false)
           then Ok (Fs_path p)
           else
             Error
               ("invalid permission path `" ^ p
              ^ "`: not an absolute path or file URI")
       | None -> Error "file_system_path: missing field `path`"
       | Some _ -> Error "invalid type for `path`, expected a string")
  | Some "glob_pattern" ->
      (match J.opt_string j "pattern" with
       | Some p -> Ok (Fs_glob_pattern p)
       | None -> Error "file_system_path: missing field `pattern`")
  | Some "special" ->
      (match J.find "value" j with
       | Some v -> (match special_path_of_json v with
                    | Ok sp -> Ok (Fs_special sp) | Error e -> Error e)
       | None -> Error "file_system_path: missing field `value`")
  | Some other -> Error ("unknown variant `" ^ other ^ "` for file_system_path")
  | None -> Error "file_system_path: missing field `type`")

type missing_path_behavior = Missing_skip

type file_system_sandbox_entry = {
  entry_path : file_system_path;
  entry_access : file_system_access_mode;
  missing_path_behavior : missing_path_behavior option;
}

let fs_entry path access =
  { entry_path = path; entry_access = access; missing_path_behavior = None }

let fs_entry_skip_missing path access =
  { entry_path = path; entry_access = access;
    missing_path_behavior = Some Missing_skip }

let fs_entry_skips_missing e = e.missing_path_behavior = Some Missing_skip

let fs_entry_inherited_metadata_source e =
  match e.entry_path with
  | Fs_special (Special_inherited_metadata { source }) -> Some source
  | _ -> None

let fs_entry_to_json e =
  J.obj
    [ ("path", J.some (file_system_path_to_json e.entry_path));
      ("access", J.some (J.String (file_system_access_mode_to_string e.entry_access)));
      ("missing_path_behavior",
       J.opt (fun Missing_skip -> J.String "skip") e.missing_path_behavior) ]

let fs_entry_of_json j =
  match
    check_no_duplicate_fields j
      [ "path"; "access"; "missing_path_behavior" ]
  with
  | Error e -> Error e
  | Ok () -> (
  match J.find "path" j with
  | None -> Error "file_system_sandbox_entry: missing field `path`"
  | Some pj ->
      (match file_system_path_of_json pj with
       | Error e -> Error e
       | Ok entry_path ->
           (match J.opt_string j "access" with
            | None -> Error "file_system_sandbox_entry: missing field `access`"
            | Some a ->
                (match file_system_access_mode_of_string a with
                 | Error e -> Error e
                 | Ok entry_access -> (
                     (* strict (round 49): only "skip" or
                        absent/null; an unknown spelling is an
                        error, not silently no-skip *)
                     match J.find "missing_path_behavior" j with
                     | None | Some J.Null ->
                         let missing_path_behavior = None in
                     (* InheritedMetadata validation (permissions.rs
                        TryFrom<RawFileSystemSandboxEntry>, round 27):
                        Linux/macOS only, access must be Deny, no skip,
                        and the source basename must be a protected
                        metadata name (.git/.agents/.codex/.aws). *)
                     (match entry_path with
                      | Fs_special (Special_inherited_metadata { source })
                        when entry_access <> Access_deny
                             || missing_path_behavior <> None
                             || not
                                  (List.mem (Filename.basename source)
                                     [ ".git"; ".agents"; ".codex"; ".aws" ]) ->
                          Error
                            "invalid or unsupported inherited metadata \
                             boundary"
                      | _ ->
                          Ok { entry_path; entry_access; missing_path_behavior })
                     | Some (J.String "skip") ->
                         let missing_path_behavior = Some Missing_skip in
                         (match entry_path with
                          | Fs_special (Special_inherited_metadata _)
                            ->
                              Error
                                "invalid or unsupported inherited                                  metadata boundary"
                          | _ ->
                              Ok
                                { entry_path;
                                  entry_access;
                                  missing_path_behavior })
                     | Some (J.String other) ->
                         Error
                           ("unknown variant `" ^ other
                          ^ "` for missing_path_behavior")
                     | Some _ ->
                         Error
                           "invalid type for `missing_path_behavior`, expected a string")))))

let fs_entries_of_json xs =
  let rec go acc = function
    | [] -> Ok (List.rev acc)
    | x :: rest ->
        (match fs_entry_of_json x with
         | Ok e -> go (e :: acc) rest | Error e -> Error e)
  in
  go [] xs

(* NetworkSandboxPolicy (permissions.rs, kebab-case) *)
type network_sandbox_policy = Network_restricted | Network_enabled

let network_sandbox_policy_to_string = function
  | Network_restricted -> "restricted" | Network_enabled -> "enabled"

let network_sandbox_policy_of_string = function
  | "restricted" -> Ok Network_restricted
  | "enabled" -> Ok Network_enabled
  | s -> Error ("unknown variant `" ^ s ^ "`, expected `restricted` or `enabled`")

let network_is_enabled = function Network_enabled -> true | _ -> false

(* FileSystemSandboxKind (kebab-case) + FileSystemSandboxPolicy *)
type file_system_sandbox_kind =
  | Fs_kind_restricted | Fs_kind_unrestricted | Fs_kind_external_sandbox

let fs_kind_to_string = function
  | Fs_kind_restricted -> "restricted"
  | Fs_kind_unrestricted -> "unrestricted"
  | Fs_kind_external_sandbox -> "external-sandbox"

let fs_kind_of_string = function
  | "restricted" -> Ok Fs_kind_restricted
  | "unrestricted" -> Ok Fs_kind_unrestricted
  | "external-sandbox" -> Ok Fs_kind_external_sandbox
  | s -> Error ("unknown file_system_sandbox_kind: " ^ s)

type file_system_sandbox_policy = {
  fs_kind : file_system_sandbox_kind;
  glob_scan_max_depth : int option;
  fs_entries : file_system_sandbox_entry list;
}

let fs_policy_restricted entries =
  { fs_kind = Fs_kind_restricted; glob_scan_max_depth = None; fs_entries = entries }

let fs_policy_unrestricted =
  { fs_kind = Fs_kind_unrestricted; glob_scan_max_depth = None; fs_entries = [] }

let fs_policy_external =
  { fs_kind = Fs_kind_external_sandbox; glob_scan_max_depth = None; fs_entries = [] }

let read_only_file_system_entries () =
  [ fs_entry (Fs_special Special_root) Access_read ]

let fs_policy_read_only () = fs_policy_restricted (read_only_file_system_entries ())

let fs_policy_to_json p =
  J.obj
    [ ("kind", J.some (J.String (fs_kind_to_string p.fs_kind)));
      ("glob_scan_max_depth", J.opt J.int p.glob_scan_max_depth);
      ("entries",
       if p.fs_entries = [] then None
       else J.some (J.Array (List.map fs_entry_to_json p.fs_entries))) ]

(* Strict serde form (round 49): entries may be absent
   (skip_serializing_if empty upstream) but a present
   non-array is an error, and glob_scan_max_depth is
   Option<usize> -- negative or wrong-typed is an error,
   never silently unbounded. *)
let fs_policy_of_json j =
  match
    check_no_duplicate_fields j
      [ "kind"; "entries"; "glob_scan_max_depth" ]
  with
  | Error e -> Error e
  | Ok () ->
  let entries =
    match J.find "entries" j with
    | None -> Ok []
    | Some (J.Array xs) -> fs_entries_of_json xs
    | Some _ -> Error "invalid type for `entries`, expected a sequence"
  in
  let depth =
    match J.find "glob_scan_max_depth" j with
    | None | Some J.Null -> Ok None
    | Some v -> (
        match J.as_int64 v with
        | Some n when n >= 0L -> Ok (Some (Int64.to_int n))
        | Some n ->
            Error
              (Printf.sprintf
                 "invalid value: integer `%Ld`, expected a usize" n)
        | None ->
            Error "invalid type for `glob_scan_max_depth`, expected a usize")
  in
  match J.opt_string j "kind" with
  | None -> Error "file_system_sandbox_policy: missing field `kind`"
  | Some k -> (
      match (fs_kind_of_string k, entries, depth) with
      | Ok fs_kind, Ok fs_entries, Ok glob_scan_max_depth ->
          Ok { fs_kind; glob_scan_max_depth; fs_entries }
      | Error e, _, _ | _, Error e, _ | _, _, Error e -> Error e)

(* ManagedFileSystemPermissions (models.rs, tag="type", snake_case) *)
type managed_file_system_permissions =
  | Managed_restricted of {
      entries : file_system_sandbox_entry list;
      glob_scan_max_depth : int option; (* NonZeroUsize *)
    }
  | Managed_unrestricted

let managed_fs_to_json = function
  | Managed_restricted { entries; glob_scan_max_depth } ->
      J.obj
        [ ("type", J.some (J.String "restricted"));
          ("entries", J.some (J.Array (List.map fs_entry_to_json entries)));
          ("glob_scan_max_depth", J.opt J.int glob_scan_max_depth) ]
  | Managed_unrestricted -> J.obj [ ("type", J.some (J.String "unrestricted")) ]

let managed_fs_of_json j =
  match
    check_no_duplicate_fields j
      [ "type"; "entries"; "glob_scan_max_depth" ]
  with
  | Error e -> Error e
  | Ok () -> (
  match J.opt_string j "type" with
  | Some "restricted" -> (
      (* strict (rounds 49-50): entries is a required
         Vec upstream (no serde default) and must be an
         array; depth is Option<NonZeroUsize> *)
      let entries =
        match J.find "entries" j with
        | None -> Error "missing field `entries`"
        | Some (J.Array xs) -> fs_entries_of_json xs
        | Some _ ->
            Error "invalid type for `entries`, expected a sequence"
      in
      let depth =
        match J.find "glob_scan_max_depth" j with
        | None | Some J.Null -> Ok None
        | Some v -> (
            match J.as_int64 v with
            | Some n when n > 0L -> Ok (Some (Int64.to_int n))
            | Some n ->
                Error
                  (Printf.sprintf
                     "invalid value: integer `%Ld`, expected a nonzero                       usize"
                     n)
            | None ->
                Error
                  "invalid type for `glob_scan_max_depth`, expected a                    nonzero usize")
      in
      match (entries, depth) with
      | Ok entries, Ok glob_scan_max_depth ->
          Ok (Managed_restricted { entries; glob_scan_max_depth })
      | Error e, _ | _, Error e -> Error e)
  | Some "unrestricted" -> Ok Managed_unrestricted
  | Some other -> Error ("unknown variant `" ^ other ^ "` for managed_file_system_permissions")
  | None -> Error "managed_file_system_permissions: missing field `type`")

let managed_fs_from_sandbox_policy (p : file_system_sandbox_policy) =
  match p.fs_kind with
  | Fs_kind_restricted ->
      Managed_restricted
        { entries = p.fs_entries;
          glob_scan_max_depth =
            (match p.glob_scan_max_depth with
             | Some n when n > 0 -> Some n | _ -> None) }
  | Fs_kind_unrestricted -> Managed_unrestricted
  | Fs_kind_external_sandbox ->
      invalid_arg
        "external filesystem policies are represented by PermissionProfile::External"

let managed_fs_to_sandbox_policy = function
  | Managed_restricted { entries; glob_scan_max_depth } ->
      { fs_kind = Fs_kind_restricted; glob_scan_max_depth; fs_entries = entries }
  | Managed_unrestricted -> fs_policy_unrestricted

(* FileSystemPermissions / NetworkPermissions / AdditionalPermissionProfile
   (models.rs; legacy {read,write} roots form on the wire) *)
type file_system_permissions = {
  fsp_entries : file_system_sandbox_entry list;
  fsp_glob_scan_max_depth : int option;
}

let fsp_empty = { fsp_entries = []; fsp_glob_scan_max_depth = None }
let fsp_is_empty p = p.fsp_entries = []

let fsp_from_read_write_roots read write =
  let entries =
    (match read with
     | None -> []
     | Some xs -> List.map (fun p -> fs_entry (Fs_path p) Access_read) xs)
    @ (match write with
       | None -> []
       | Some xs -> List.map (fun p -> fs_entry (Fs_path p) Access_write) xs)
  in
  { fsp_entries = entries; fsp_glob_scan_max_depth = None }

let fsp_legacy_read_write_roots p =
  if p.fsp_glob_scan_max_depth <> None then None
  else
    let rec go read write = function
      | [] ->
          Some ( (if read = [] then None else Some (List.rev read)),
                 (if write = [] then None else Some (List.rev write)) )
      | e :: rest ->
          (match e.entry_path, e.entry_access with
           | Fs_path path, Access_read -> go (path :: read) write rest
           | Fs_path path, Access_write -> go read (path :: write) rest
           | _ -> None)
    in
    go [] [] p.fsp_entries

let fsp_to_json p =
  match fsp_legacy_read_write_roots p with
  | Some (read, write) ->
      J.obj
        [ ("read", J.opt (fun xs -> J.Array (List.map (fun s -> J.String s) xs)) read);
          ("write", J.opt (fun xs -> J.Array (List.map (fun s -> J.String s) xs)) write) ]
  | None ->
      J.obj
        [ ("entries",
           if p.fsp_entries = [] then None
           else J.some (J.Array (List.map fs_entry_to_json p.fsp_entries)));
          ("glob_scan_max_depth", J.opt J.int p.fsp_glob_scan_max_depth) ]

let fsp_of_json j =
  match j with
  | J.Object _ -> (
      match
        check_no_duplicate_fields j
          [ "entries"; "glob_scan_max_depth"; "read"; "write" ]
      with
      | Error e -> Error e
      | Ok () ->
  let has k = J.find k j <> None in
  if has "entries" || has "glob_scan_max_depth" then
    (* CanonicalFileSystemPermissions is deny_unknown_fields; the
       untagged legacy arm rejects these keys too, so a mixed
       {entries, read} object fails both arms upstream. *)
    let unknown =
      match j with
      | J.Object fs ->
          List.find_opt
            (fun (k, _) -> k <> "entries" && k <> "glob_scan_max_depth")
            fs
      | _ -> None
    in
    (match unknown with
     | Some (k, _) ->
         Error
           ("unknown field `" ^ k
            ^ "`, expected `entries` or `glob_scan_max_depth`")
     | None -> (
         (* strict (round 49): depth Option<NonZeroUsize>,
            entries a sequence when present *)
         let depth_result =
           match J.find "glob_scan_max_depth" j with
           | None | Some J.Null -> Ok None
           | Some v -> (
               match J.as_int64 v with
               | Some n when n > 0L -> Ok (Some n)
               | Some n ->
                   Error
                     (Printf.sprintf
                        "invalid value: integer `%Ld`, expected a                          nonzero usize"
                        n)
               | None ->
                   Error
                     "invalid type for `glob_scan_max_depth`, expected                       a nonzero usize")
         in
         let entries_result =
           match J.find "entries" j with
           | None -> Ok []
           | Some (J.Array xs) -> fs_entries_of_json xs
           | Some _ ->
               Error "invalid type for `entries`, expected a sequence"
         in
         match depth_result with
         | Error e -> Error e
         | Ok depth -> (
             match entries_result with
             | Error e -> Error e
             | Ok fsp_entries ->
                 Ok
                   { fsp_entries;
                     fsp_glob_scan_max_depth =
                       Option.map Int64.to_int depth })))
  else
    (* LegacyReadWriteRoots, deny_unknown_fields *)
    let unknown =
      match j with
      | J.Object fs ->
          List.find_opt (fun (k, _) -> k <> "read" && k <> "write") fs
      | _ -> None
    in
    (match unknown with
     | Some (k, _) -> Error ("unknown field `" ^ k ^ "`, expected `read` or `write`")
     | None ->
         (* strict (round 49): roots are Option<Vec<String>> *)
         let roots k =
           match J.find k j with
           | None | Some J.Null -> Ok None
           | Some (J.Array xs)
             when List.for_all (fun x -> J.as_string x <> None) xs ->
               (* roots are Vec<AbsolutePathBuf> upstream *)
               (match
                  map_result absolute_path_of_string
                    (List.filter_map J.as_string xs)
                with
                | Ok roots -> Ok (Some roots)
                | Error e -> Error e)
           | Some _ ->
               Error
                 ("invalid type for `" ^ k
                ^ "`, expected a sequence of strings")
         in
         (match (roots "read", roots "write") with
          | Ok read, Ok write -> Ok (fsp_from_read_write_roots read write)
          | Error e, _ | _, Error e -> Error e)))
  | _ ->
      (* both untagged arms are structs upstream: a
         non-object is an error, never an empty policy *)
      Error "invalid type for `file_system`, expected a struct"

type network_permissions = { net_enabled : bool option }
let network_permissions_is_empty n = n.net_enabled = None

type additional_permission_profile = {
  add_network : network_permissions option;
  add_file_system : file_system_permissions option;
}

let additional_profile_empty = { add_network = None; add_file_system = None }

let additional_profile_is_empty p =
  p.add_network = None && p.add_file_system = None

let additional_profile_to_json p =
  J.obj
    [ ("network",
       J.opt
         (fun n ->
           J.obj [ ("enabled", J.opt J.bool n.net_enabled) ])
         p.add_network);
      ("file_system", J.opt fsp_to_json p.add_file_system) ]

(* Strict serde form (round 49): network/file_system are
   Option structs and enabled is Option<bool>; a present
   wrong-typed value is an error, never silently treated
   as no permission requested. *)
let additional_profile_of_json j =
  match j with
  | J.Object _ -> (
      match check_no_duplicate_fields j [ "network"; "file_system" ] with
      | Error e -> Error e
      | Ok () ->
  let add_network =
    match J.find "network" j with
    | None | Some J.Null -> Ok None
    | Some (J.Object _ as n) -> (
        match
          ( check_no_duplicate_fields n [ "enabled" ],
            J.find "enabled" n )
        with
        | Error e, _ -> Error e
        | Ok (), (None | Some J.Null) -> Ok (Some { net_enabled = None })
        | Ok (), Some (J.Bool b) -> Ok (Some { net_enabled = Some b })
        | Ok (), Some _ ->
            Error "invalid type for `enabled`, expected a boolean")
    | Some _ -> Error "invalid type for `network`, expected a struct"
  in
  let add_file_system =
    match J.find "file_system" j with
    | None | Some J.Null -> Ok None
    | Some (J.Object _ as fs) ->
        Result.map (fun f -> Some f) (fsp_of_json fs)
    | Some _ -> Error "invalid type for `file_system`, expected a struct"
  in
  match (add_network, add_file_system) with
  | Ok add_network, Ok add_file_system ->
      Ok { add_network; add_file_system }
  | Error e, _ | _, Error e -> Error e)
  | _ ->
      (* AdditionalPermissionProfile is a struct upstream:
         a non-object is an error, never an empty request *)
      Error "invalid type for `additional_permissions`, expected a struct"

(* SandboxEnforcement (models.rs, snake_case) *)
type sandbox_enforcement = Enforce_managed | Enforce_disabled | Enforce_external

let sandbox_enforcement_to_string = function
  | Enforce_managed -> "managed"
  | Enforce_disabled -> "disabled"
  | Enforce_external -> "external"

(* ---- InternalChatMessageMetadataPassthrough (models.rs) ---- *)
type content_item_namespace =
  | Ns_clock | Ns_functions | Ns_tool_search | Ns_collaboration
  | Ns_multi_agent_v1 | Ns_other of string

let content_item_namespace_of_string = function
  | "clock" -> Ns_clock
  | "functions" -> Ns_functions
  | "tool_search" -> Ns_tool_search
  | "collaboration" -> Ns_collaboration
  | "multi_agent_v1" -> Ns_multi_agent_v1
  | s -> Ns_other s

let content_item_namespace_to_string = function
  | Ns_clock -> "clock"
  | Ns_functions -> "functions"
  | Ns_tool_search -> "tool_search"
  | Ns_collaboration -> "collaboration"
  | Ns_multi_agent_v1 -> "multi_agent_v1"
  | Ns_other s -> s

type content_item_provenance =
  | Provenance_unknown (* alias user_configured *)
  | Provenance_developer_instructions of { from_additional_requirements : bool }
  | Provenance_skills
  | Provenance_agents_md
  | Provenance_harness of { hook : bool }
  | Provenance_tool of { namespace : content_item_namespace option }
  | Provenance_user

let provenance_to_json = function
  | Provenance_unknown -> J.obj [ ("type", J.some (J.String "unknown")) ]
  | Provenance_developer_instructions { from_additional_requirements } ->
      J.obj [ ("type", J.some (J.String "developer_instructions"));
              ("from_additional_requirements",
               J.some (J.Bool from_additional_requirements)) ]
  | Provenance_skills -> J.obj [ ("type", J.some (J.String "skills")) ]
  | Provenance_agents_md -> J.obj [ ("type", J.some (J.String "agents_md")) ]
  | Provenance_harness { hook } ->
      J.obj [ ("type", J.some (J.String "harness"));
              ("hook", J.some (J.Bool hook)) ]
  | Provenance_tool { namespace } ->
      J.obj [ ("type", J.some (J.String "tool"));
              ("namespace",
               J.opt (fun n -> J.String (content_item_namespace_to_string n)) namespace) ]
  | Provenance_user -> J.obj [ ("type", J.some (J.String "user")) ]

(* Strict provenance (round 63): upstream ContentItemProvenance
   is a tagged enum, so an unknown tag, a missing required
   from_additional_requirements, a wrong-typed hook/namespace
   or a duplicated known field is a decode error; the
   passthrough layer then degrades the whole
   content_item_metadata field to None (DefaultOnError)
   instead of retaining fabricated attribution. *)
let provenance_of_json_result j =
  match
    check_no_duplicate_fields j
      [ "type"; "from_additional_requirements"; "hook"; "namespace" ]
  with
  | Error e -> Error e
  | Ok () -> (
      match J.opt_string j "type" with
      | Some ("unknown" | "user_configured") -> Ok Provenance_unknown
      | Some "developer_instructions" -> (
          match J.find "from_additional_requirements" j with
          | Some (J.Bool b) ->
              Ok
                (Provenance_developer_instructions
                   { from_additional_requirements = b })
          | None ->
              Error "missing field `from_additional_requirements`"
          | Some _ ->
              type_error "from_additional_requirements" "a boolean")
      | Some "skills" -> Ok Provenance_skills
      | Some "agents_md" -> Ok Provenance_agents_md
      | Some "harness" -> (
          match J.find "hook" j with
          | None -> Ok (Provenance_harness { hook = false })
          | Some (J.Bool hook) -> Ok (Provenance_harness { hook })
          | Some _ -> type_error "hook" "a boolean")
      | Some "tool" ->
          opt_string_r j "namespace" >>= fun namespace ->
          Ok
            (Provenance_tool
               { namespace =
                   Option.map content_item_namespace_of_string namespace
               })
      | Some "user" -> Ok Provenance_user
      | Some other ->
          Error ("unknown variant `" ^ other ^ "` for `provenance`")
      | None -> Error "missing field `type` for `provenance`")

let provenance_of_json j =
  match J.opt_string j "type" with
  | Some ("unknown" | "user_configured") -> Provenance_unknown
  | Some "developer_instructions" ->
      Provenance_developer_instructions
        { from_additional_requirements =
            J.bool_or j "from_additional_requirements" false }
  | Some "skills" -> Provenance_skills
  | Some "agents_md" -> Provenance_agents_md
  | Some "harness" -> Provenance_harness { hook = J.bool_or j "hook" false }
  | Some "tool" ->
      Provenance_tool
        { namespace =
            Option.map content_item_namespace_of_string (J.opt_string j "namespace") }
  | Some "user" -> Provenance_user
  | _ -> Provenance_unknown

type content_item_metadata = { provenance : content_item_provenance }

let content_item_metadata_to_json m =
  J.obj [ ("provenance", J.some (provenance_to_json m.provenance)) ]

(* Strict StoredMetadata (round 63): the legacy fallback
   fields are typed Options, so a wrong-typed
   harness_injected / source_tool_namespace or a duplicated
   known field is a decode error, not a silent Unknown. *)
let content_item_metadata_of_json_result j =
  match j with
  | J.Object _ -> (
      match
        check_no_duplicate_fields j
          [ "provenance"; "harness_injected"; "source_tool_namespace" ]
      with
      | Error e -> Error e
      | Ok () -> (
          let legacy_r =
            (match J.find "harness_injected" j with
             | None | Some J.Null -> Ok None
             | Some (J.Bool b) -> Ok (Some b)
             | Some _ -> type_error "harness_injected" "a boolean")
            >>= fun harness_injected ->
            opt_string_r j "source_tool_namespace"
            >>= fun source_tool_namespace ->
            Ok (harness_injected, source_tool_namespace)
          in
          legacy_r >>= fun (harness_injected, source_tool_namespace) ->
          match J.find "provenance" j with
          | Some (J.Object _ as p) ->
              provenance_of_json_result p >>= fun provenance ->
              Ok { provenance }
          | Some J.Null | None ->
              Ok
                { provenance =
                    (match (source_tool_namespace, harness_injected) with
                     | Some ns, _ ->
                         Provenance_tool
                           { namespace =
                               Some
                                 (content_item_namespace_of_string ns) }
                     | None, Some true ->
                         Provenance_harness { hook = false }
                     | None, _ -> Provenance_unknown) }
          | Some _ -> type_error "provenance" "a struct"))
  | _ -> Error "invalid type for `content_item_metadata`, expected a struct"

(* legacy StoredMetadata fallback (item_metadata.rs Deserialize) *)
let content_item_metadata_of_json j =
  match J.find "provenance" j with
  | Some p -> { provenance = provenance_of_json p }
  | None ->
      (match J.opt_string j "source_tool_namespace", J.opt_bool j "harness_injected" with
       | Some ns, _ ->
           { provenance =
               Provenance_tool
                 { namespace = Some (content_item_namespace_of_string ns) } }
       | None, Some true -> { provenance = Provenance_harness { hook = false } }
       | None, _ -> { provenance = Provenance_unknown })

let metadata_harness = { provenance = Provenance_harness { hook = false } }
let metadata_command_hook = { provenance = Provenance_harness { hook = true } }

(* ExecutedToolCall (models/executed_tool_calls.rs): name + arguments are
   the serialized surface; sources/metadata are host-only
   (skip_deserializing, shed under byte budgets upstream). *)
let max_tool_result_sources = 32
let max_tool_result_source_field_bytes = 128
let max_tool_result_bytes = 1024 * 1024
let max_tool_result_depth = 64
let resource_access_metadata_key = "openai/resource_access"

type executed_tool_call_arguments =
  | Args_raw of J.t
  | Args_truncated of { truncation : J.t }

type executed_tool_call = {
  call_name : string;
  call_arguments : executed_tool_call_arguments;
  tool_result_sources : J.t list option; (* host-only *)
  tool_result_metadata : J.t option; (* host-only *)
}

let executed_tool_call_to_json c =
  let arguments =
    match c.call_arguments with
    | Args_raw v -> v
    | Args_truncated { truncation } ->
        J.obj [ ("_codex_executed_tool_call_truncated", J.some truncation) ]
  in
  J.obj
    [ ("name", J.some (J.String c.call_name));
      ("arguments", J.some arguments);
      ("tool_result_sources",
       J.opt (fun xs -> J.Array xs) c.tool_result_sources);
      ("tool_result_metadata", c.tool_result_metadata) ]

(* Strict serde form (unit-test round 8): name is a required
   string and arguments a required value; duplicate known
   fields error instead of first-wins, a non-object errors,
   and unknown plus skip_deserializing host-only fields are
   ignored however forged.  The total wrapper below keeps
   the legacy caller behaviour of degrading to an empty
   call on a malformed wire. *)
let executed_tool_call_of_json_result j =
  match j with
  | J.Object _ -> (
      match check_no_duplicate_fields j [ "name"; "arguments" ] with
      | Error e -> Error e
      | Ok () -> (
          match (J.find "name" j, J.find "arguments" j) with
          | Some (J.String call_name), Some arguments ->
              Ok
                { call_name;
                  call_arguments = Args_raw arguments;
                  (* skip_deserializing upstream: never trust
                     recorded host evidence *)
                  tool_result_sources = None;
                  tool_result_metadata = None }
          | None, _ -> Error "missing field `name`"
          | Some _, None -> Error "missing field `arguments`"
          | Some _, Some _ -> type_error "name" "a string"))
  | _ -> Error "invalid type for `ExecutedToolCall`, expected a struct"

let executed_tool_call_of_json j =
  match executed_tool_call_of_json_result j with
  | Ok call -> call
  | Error _ ->
      { call_name = "";
        call_arguments = Args_raw J.Null;
        tool_result_sources = None;
        tool_result_metadata = None }

(* has_complete_inventory: argument truncation alone keeps the
   inventory; omitted calls or a truncated name lose it. *)
let executed_call_has_complete_inventory c =
  match c.call_arguments with
  | Args_raw _ -> true
  | Args_truncated { truncation } ->
      Option.value (J.opt_int64 truncation "omitted_calls") ~default:0L = 0L
      && J.find "original_name_bytes" truncation = None

type internal_chat_message_metadata_passthrough = {
  pt_turn_id : string option;
  pt_create_time : string option; (* serde_json::Number source text *)
  pt_content_token_count : int64 option; (* skip_serializing *)
  pt_content_item_kinds : string list option;
  pt_content_item_metadata : content_item_metadata list option;
  pt_cell_id : string option; (* skip_deserializing *)
  pt_executed_tool_calls : executed_tool_call list option; (* skip_deserializing *)
  pt_tool_calls_complete : bool option; (* skip_deserializing *)
}

let passthrough_default =
  { pt_turn_id = None; pt_create_time = None; pt_content_token_count = None;
    pt_content_item_kinds = None; pt_content_item_metadata = None;
    pt_cell_id = None; pt_executed_tool_calls = None;
    pt_tool_calls_complete = None }

let passthrough_to_json p =
  J.obj
    [ ("turn_id", J.opt (fun s -> J.String s) p.pt_turn_id);
      ("create_time", J.opt (fun n -> J.Number n) p.pt_create_time);
      (* content_token_count: skip_serializing, never replayed *)
      ("content_item_kinds",
       J.opt (fun xs -> J.Array (List.map (fun s -> J.String s) xs))
         p.pt_content_item_kinds);
      ("content_item_metadata",
       J.opt
         (fun xs -> J.Array (List.map content_item_metadata_to_json xs))
         p.pt_content_item_metadata);
      ("cell_id", J.opt (fun s -> J.String s) p.pt_cell_id);
      ("executed_tool_calls",
       J.opt
         (fun xs -> J.Array (List.map executed_tool_call_to_json xs))
         p.pt_executed_tool_calls);
      ("tool_calls_complete", J.opt J.bool p.pt_tool_calls_complete) ]

(* turn_id / create_time carry no DefaultOnError upstream,
   so a wrong-typed value fails the whole item; the
   content_* fields degrade to None. The plain wrapper
   keeps the legacy event-caller behaviour of degrading
   the two strict fields to None instead of failing. *)
let passthrough_of_json_result j =
  (match
     check_no_duplicate_fields j
       [ "turn_id"; "create_time"; "content_token_count";
         "content_item_kinds"; "content_item_metadata" ]
   with
   | Error e -> Error e
   | Ok () -> Ok ())
  >>= fun () ->
  opt_string_r j "turn_id" >>= fun pt_turn_id ->
  (match J.find "create_time" j with
   | None | Some J.Null -> Ok None
   | Some (J.Number n) -> Ok (Some n)
   | Some _ -> type_error "create_time" "a number")
  >>= fun pt_create_time ->
  Ok
    { pt_turn_id;
      pt_create_time;
      (* Option<u64> with DefaultOnError: negative, fractional,
         non-number and overflowing values degrade to None rather
         than preventing the item from loading. *)
      pt_content_token_count =
        (match J.find "content_token_count" j with
         | Some (J.Number n)
           when n <> ""
                && String.for_all (fun c -> c >= '0' && c <= '9') n -> (
             try Some (Int64.of_string n) with _ -> None)
         | Some (J.Number "-0") -> Some 0L
         | _ -> None);
      pt_content_item_kinds =
        (match J.opt_array j "content_item_kinds" with
         | None -> None
         | Some xs ->
             let ss = List.filter_map J.as_string xs in
             if List.length ss = List.length xs then Some ss else None);
      pt_content_item_metadata =
        (match J.find "content_item_metadata" j with
         | None | Some J.Null -> None
         | Some (J.Array xs) -> (
             match map_result content_item_metadata_of_json_result xs with
             | Ok ys -> Some ys
             | Error _ -> None)
         | Some _ -> None);
      (* skip_deserializing: rollout reloads cannot fake host records *)
      pt_cell_id = None;
      pt_executed_tool_calls = None;
      pt_tool_calls_complete = None }

let passthrough_of_json j =
  match passthrough_of_json_result j with
  | Ok p -> p
  | Error _ -> (
      let stripped =
        J.Object
          (match j with
           | J.Object fs ->
               List.filter
                 (fun (k, _) -> k <> "turn_id" && k <> "create_time")
                 fs
           | _ -> [])
      in
      match passthrough_of_json_result stripped with
      | Ok p -> p
      | Error _ -> passthrough_default)

let passthrough_set_turn_id_if_missing p turn_id =
  if turn_id = "" then p
  else
    match p with
    | Some ({ pt_turn_id = Some existing; _ } as pt) when existing <> "" -> Some pt
    | Some pt -> Some { pt with pt_turn_id = Some turn_id }
    | None -> Some { passthrough_default with pt_turn_id = Some turn_id }

let passthrough_has_same_tool_calls p calls =
  match p.pt_executed_tool_calls with
  | None -> false
  | Some recorded ->
      List.length recorded = List.length calls
      && List.for_all2
           (fun r c -> r.call_name = c.call_name && r.call_arguments = c.call_arguments)
           recorded calls

(* ConfigurationReasoning (models/configuration_update.rs); effort is
   ReasoningEffort (openai_models.rs), kept as its wire string here to
   avoid a models->config_types cycle in module order. *)
type configuration_reasoning = { reasoning_effort : string }

let configuration_reasoning_to_json r =
  J.obj [ ("effort", J.some (J.String r.reasoning_effort)) ]

let configuration_reasoning_of_json j =
  check_no_duplicate_fields j [ "effort" ] >>= fun () ->
  req_string_r j "effort" >>= fun effort ->
  if effort = "" then Error "reasoning_effort must not be empty"
  else Ok { reasoning_effort = effort }

(* PermissionProfile (models.rs, tag="type", snake_case):
   managed { file_system, network } | disabled | external { network }.
   Depth: file_system/network fully typed (above). *)
type permission_profile =
  | Permission_managed of {
      file_system : managed_file_system_permissions;
      network : network_sandbox_policy;
    }
  | Permission_disabled
  | Permission_external of { network : network_sandbox_policy }

let built_in_permission_profile_read_only = ":read-only"
let built_in_permission_profile_workspace = ":workspace"
let built_in_permission_profile_danger_full_access = ":danger-full-access"

let permission_profile_to_json = function
  | Permission_managed { file_system; network } ->
      J.obj
        [
          ("type", J.some (J.String "managed"));
          ("file_system", J.some (managed_fs_to_json file_system));
          ("network",
           J.some (J.String (network_sandbox_policy_to_string network)));
        ]
  | Permission_disabled -> J.obj [ ("type", J.some (J.String "disabled")) ]
  | Permission_external { network } ->
      J.obj
        [ ("type", J.some (J.String "external"));
          ("network",
           J.some (J.String (network_sandbox_policy_to_string network))) ]

(* Strict serde form (round 50 negative probes): tagged
   Managed/External carry a required NetworkSandboxPolicy
   (models.rs, no default) -- a missing or wrong-typed
   network is an error, never silently restricted; the
   legacy untagged arm's network/file_system are Option
   structs, so a present wrong-typed value fails both
   arms upstream instead of defaulting to an empty
   restricted profile. *)
let permission_profile_of_json j =
  match
    check_no_duplicate_fields j [ "type"; "file_system"; "network" ]
  with
  | Error e -> Error e
  | Ok () ->
  let required_network =
    match J.find "network" j with
    | Some (J.String n) -> network_sandbox_policy_of_string n
    | None -> Error "permission_profile: missing field `network`"
    | Some _ ->
        Error "invalid type for `network`, expected a string"
  in
  match J.opt_string j "type" with
  | Some "managed" -> (
      match (J.find "file_system" j, required_network) with
      | Some fs, Ok network -> (
          match managed_fs_of_json fs with
          | Ok file_system ->
              Ok (Permission_managed { file_system; network })
          | Error e -> Error e)
      | _, Error e -> Error e
      | None, _ -> Error "permission_profile: missing field `file_system`")
  | Some "disabled" -> Ok Permission_disabled
  | Some "external" ->
      Result.map
        (fun network -> Permission_external { network })
        required_network
  | Some other ->
      Error (Printf.sprintf "unknown permission profile type: %s" other)
  | None ->
      (* LegacyPermissionProfile (pre-tagged rollout shape,
         deny_unknown_fields): {network: {enabled}, file_system:
         FileSystemPermissions}; missing file_system is an empty
         restricted policy, network enabled only on Some true. *)
      let unknown =
        match j with
        | J.Object fs ->
            List.find_opt
              (fun (k, _) -> k <> "network" && k <> "file_system")
              fs
        | _ -> None
      in
      (match (j, unknown) with
       | J.Object _, None ->
           let network =
             match J.find "network" j with
             | None | Some J.Null -> Ok Network_restricted
             | Some (J.Object _ as n) -> (
                 match
                   ( check_no_duplicate_fields n [ "enabled" ],
                     J.find "enabled" n )
                 with
                 | Error e, _ -> Error e
                 | Ok (), Some (J.Bool true) -> Ok Network_enabled
                 | Ok (), (None | Some J.Null | Some (J.Bool false)) ->
                     Ok Network_restricted
                 | Ok (), Some _ ->
                     Error
                       "invalid type for `enabled`, expected a boolean")
             | Some _ ->
                 Error "invalid type for `network`, expected a struct"
           in
           let file_system =
             match J.find "file_system" j with
             | None | Some J.Null ->
                 Ok
                   (Managed_restricted
                      { entries = []; glob_scan_max_depth = None })
             | Some (J.Object _ as fs) -> (
                 match fsp_of_json fs with
                 | Ok p ->
                     Ok
                       (Managed_restricted
                          { entries = p.fsp_entries;
                            glob_scan_max_depth =
                              p.fsp_glob_scan_max_depth })
                 | Error e -> Error e)
             | Some _ ->
                 Error
                   "invalid type for `file_system`, expected a struct"
           in
           (match (file_system, network) with
            | Ok file_system, Ok network ->
                Ok (Permission_managed { file_system; network })
            | Error e, _ | _, Error e -> Error e)
       | _, Some (k, _) ->
           Error
             ("unknown field `" ^ k
              ^ "`, expected `network` or `file_system`")
       | _ -> Error "permission_profile: expected a struct")

type active_permission_profile = { id : string; extends : string option }

let active_permission_profile_to_json a =
  J.obj
    [
      ("id", J.some (J.String a.id));
      ("extends", J.opt (fun s -> J.String s) a.extends);
    ]

(* Strict serde form (round 50): id is a required String
   and extends Option<String>; a missing or wrong-typed
   field is an Error, never an exception or silent None. *)
let active_permission_profile_of_json j =
  match check_no_duplicate_fields j [ "id"; "extends" ] with
  | Error e -> Error e
  | Ok () -> (
  match (J.find "id" j, J.find "extends" j) with
  | Some (J.String id), (None | Some J.Null) -> Ok { id; extends = None }
  | Some (J.String id), Some (J.String extends) ->
      Ok { id; extends = Some extends }
  | Some (J.String _), Some _ ->
      Error "invalid type for `extends`, expected a string"
  | None, _ -> Error "missing field `id`"
  | Some _, _ -> Error "invalid type for `id`, expected a string")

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
      passthrough : internal_chat_message_metadata_passthrough option;
    }
  | Agent_message of {
      id : string option;
      author : string;
      recipient : string;
      content : agent_message_input_content list;
      passthrough : internal_chat_message_metadata_passthrough option;
    }
  | Reasoning of {
      id : string option;
      summary : reasoning_summary_item list;
      content : reasoning_content_item list option;
      encrypted_content : string option;
      passthrough : internal_chat_message_metadata_passthrough option;
    }
  | Local_shell_call of {
      encrypted_content : string option;
      id : string option;
      call_id : string option;
      status : local_shell_status;
      action : local_shell_action;
      passthrough : internal_chat_message_metadata_passthrough option;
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
      passthrough : internal_chat_message_metadata_passthrough option;
    }
  | Tool_search_call of {
      encrypted_content : string option;
      id : string option;
      call_id : string option;
      status : string option;
      execution : string;
      arguments : J.t;
      passthrough : internal_chat_message_metadata_passthrough option;
    }
  | Function_call_output of {
      id : string option;
      call_id : string option;
      name : string option;
      namespace : string option;
      output : function_call_output_payload;
      passthrough : internal_chat_message_metadata_passthrough option;
    }
  | Custom_tool_call of {
      encrypted_content : string option;
      id : string option;
      status : string option;
      call_id : string;
      name : string;
      namespace : string option;
      input : string;
      passthrough : internal_chat_message_metadata_passthrough option;
    }
  | Custom_tool_call_output of {
      id : string option;
      call_id : string;
      name : string option;
      output : function_call_output_payload;
      passthrough : internal_chat_message_metadata_passthrough option;
    }
  | Tool_search_output of {
      id : string option;
      call_id : string option;
      status : string;
      execution : string;
      tools : J.t list;
      passthrough : internal_chat_message_metadata_passthrough option;
    }
  | Web_search_call of {
      encrypted_content : string option;
      id : string option;
      status : string option;
      action : web_search_action option;
      passthrough : internal_chat_message_metadata_passthrough option;
    }
  | Image_generation_call of {
      encrypted_content : string option;
      id : string option;
      status : string;
      revised_prompt : string option;
      result : string;
      passthrough : internal_chat_message_metadata_passthrough option;
    }
  | Compaction of {
      id : string option;
      encrypted_content : string;
      passthrough : internal_chat_message_metadata_passthrough option;
    }
  | Configuration_update of { reasoning : configuration_reasoning }
  | Compaction_trigger
  | Context_compaction of {
      id : string option;
      encrypted_content : string option;
      passthrough : internal_chat_message_metadata_passthrough option;
    }
  | Other_item of J.t
      (* serde(other) upstream drops the payload; we keep the raw object
         so rollout round-trip does not lose data. Deviation noted. *)

let passthrough_field p =
  ("internal_chat_message_metadata_passthrough", J.opt passthrough_to_json p)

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
          ("reasoning", J.some (configuration_reasoning_to_json reasoning));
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

let response_item_of_json j =
  (* OptionalWireItemId (response_item_id.rs): the raw wire
     id is a plain string or null/absent; the structured
     {id,id_allocation} object form is rejected on raw
     items (upstream unit test
     structured_ids_round_trip_but_raw_items_only_accept_strings). *)
  let wire_id_invalid =
    match (J.opt_string j "type", J.find "id" j) with
    | Some
        ("additional_tools" | "message" | "agent_message"
        | "reasoning" | "local_shell_call" | "function_call"
        | "tool_search_call" | "function_call_output"
        | "custom_tool_call" | "custom_tool_call_output"
        | "tool_search_output" | "web_search_call"
        | "image_generation_call" | "compaction"
        | "context_compaction"),
      Some (J.Object _) ->
        true
    | Some
        ("additional_tools" | "message" | "agent_message"
        | "reasoning" | "local_shell_call" | "function_call"
        | "tool_search_call" | "function_call_output"
        | "custom_tool_call" | "custom_tool_call_output"
        | "tool_search_output" | "web_search_call"
        | "image_generation_call" | "compaction"
        | "context_compaction"),
      Some (J.Array _ | J.Bool _ | J.Number _) ->
        true
    | _ -> false
  in
  if wire_id_invalid then
    Error "invalid type: map, expected a string for field `id`"
  else
  (* Round 63: duplicate known fields are serde errors on
     every arm (duplicated unknown fields stay ignored), and
     the passthrough field is only a known field on the arms
     that carry it; on additional_tools / configuration_update
     / compaction_trigger / unknown tags it is an unknown field
     and ignored like any other, however malformed. *)
  let pt_key = "internal_chat_message_metadata_passthrough" in
  let known_fields = function
    | Some "additional_tools" -> [ "type"; "id"; "role"; "tools" ]
    | Some "message" ->
        [ "type"; "encrypted_content"; "status"; "id"; "role";
          "content"; "phase"; pt_key ]
    | Some "agent_message" ->
        [ "type"; "id"; "author"; "recipient"; "content"; pt_key ]
    | Some "reasoning" ->
        [ "type"; "id"; "summary"; "content"; "encrypted_content";
          pt_key ]
    | Some "local_shell_call" ->
        [ "type"; "encrypted_content"; "id"; "call_id"; "status";
          "action"; pt_key ]
    | Some "function_call" ->
        [ "type"; "encrypted_content"; "status"; "id"; "name";
          "namespace"; "arguments"; "encrypted_function_args";
          "call_id"; pt_key ]
    | Some "tool_search_call" ->
        [ "type"; "encrypted_content"; "id"; "call_id"; "status";
          "execution"; "arguments"; pt_key ]
    | Some "function_call_output" ->
        [ "type"; "id"; "call_id"; "name"; "namespace"; "output";
          pt_key ]
    | Some "custom_tool_call" ->
        [ "type"; "encrypted_content"; "id"; "status"; "call_id";
          "name"; "namespace"; "input"; pt_key ]
    | Some "custom_tool_call_output" ->
        [ "type"; "id"; "call_id"; "name"; "output"; pt_key ]
    | Some "tool_search_output" ->
        [ "type"; "id"; "call_id"; "status"; "execution"; "tools";
          pt_key ]
    | Some "web_search_call" ->
        [ "type"; "encrypted_content"; "id"; "status"; "action";
          pt_key ]
    | Some "image_generation_call" ->
        [ "type"; "encrypted_content"; "id"; "status";
          "revised_prompt"; "result"; pt_key ]
    | Some ("compaction" | "compaction_summary") ->
        [ "type"; "id"; "encrypted_content"; pt_key ]
    | Some "configuration_update" -> [ "type"; "reasoning" ]
    | Some "compaction_trigger" -> [ "type" ]
    | Some "context_compaction" ->
        [ "type"; "id"; "encrypted_content"; pt_key ]
    | Some _ | None -> [ "type" ]
  in
  let carries_passthrough = function
    | Some
        ("message" | "agent_message" | "reasoning"
        | "local_shell_call" | "function_call" | "tool_search_call"
        | "function_call_output" | "custom_tool_call"
        | "custom_tool_call_output" | "tool_search_output"
        | "web_search_call" | "image_generation_call" | "compaction"
        | "compaction_summary" | "context_compaction") ->
        true
    | _ -> false
  in
  let tag = J.opt_string j "type" in
  match check_no_duplicate_fields j (known_fields tag) with
  | Error e -> Error e
  | Ok () ->
  let passthrough_r =
    if not (carries_passthrough tag) then Ok None
    else
      match J.find pt_key j with
      | None | Some J.Null -> Ok None
      | Some (J.Object _ as v) ->
          passthrough_of_json_result v >>= fun p -> Ok (Some p)
      | Some _ -> type_error pt_key "a struct"
  in
  match passthrough_r with
  | Error e -> Error e
  | Ok passthrough -> (
      match J.opt_string j "type" with
      | Some "additional_tools" ->
          req_string_r j "role" >>= fun role ->
          req_array_r j "tools" >>= fun tools ->
          Ok (Additional_tools { id = J.opt_string j "id"; role; tools })
      | Some "message" ->
          req_array_r j "content" >>= map_result content_item_of_json
          >>= fun content ->
          req_string_r j "role" >>= fun role ->
          opt_string_r j "encrypted_content" >>= fun encrypted_content ->
          opt_string_r j "status" >>= fun status ->
          opt_string_r j "phase" >>= fun phase_s ->
          (match phase_s with
           | None -> Ok None
           | Some v -> (
               match message_phase_of_string v with
               | Some ph -> Ok (Some ph)
               | None -> Error ("unknown variant `" ^ v ^ "` for `phase`")))
          >>= fun phase ->
          Ok
            (Message
               { encrypted_content; status; id = J.opt_string j "id";
                 role; content; phase; passthrough })
      | Some "agent_message" ->
          req_array_r j "content" >>= map_result agent_content_of_json
          >>= fun content ->
          req_string_r j "author" >>= fun author ->
          req_string_r j "recipient" >>= fun recipient ->
          Ok
            (Agent_message
               { id = J.opt_string j "id"; author; recipient; content;
                 passthrough })
      | Some "reasoning" ->
          req_array_r j "summary"
          >>= map_result reasoning_summary_item_of_json >>= fun summary ->
          opt_array_r j "content" >>= fun content_xs ->
          (match content_xs with
           | None -> Ok None
           | Some xs ->
               map_result reasoning_content_item_of_json xs >>= fun ys ->
               Ok (Some ys))
          >>= fun content ->
          req_opt_string_r j "encrypted_content"
          >>= fun encrypted_content ->
          Ok
            (Reasoning
               { id = J.opt_string j "id"; summary; content;
                 encrypted_content; passthrough })
      | Some "local_shell_call" ->
          req_string_r j "status" >>= local_shell_status_of_string
          >>= fun status ->
          req_field_r j "action" >>= local_shell_action_of_json
          >>= fun action ->
          opt_string_r j "encrypted_content" >>= fun encrypted_content ->
          req_opt_string_r j "call_id" >>= fun call_id ->
          Ok
            (Local_shell_call
               { encrypted_content; id = J.opt_string j "id"; call_id;
                 status; action; passthrough })
      | Some "function_call" ->
          req_string_r j "name" >>= fun name ->
          req_string_r j "arguments" >>= fun arguments ->
          req_string_r j "call_id" >>= fun call_id ->
          opt_string_r j "encrypted_content" >>= fun encrypted_content ->
          opt_string_r j "status" >>= fun status ->
          opt_string_r j "namespace" >>= fun namespace ->
          opt_string_list_r j "encrypted_function_args"
          >>= fun encrypted_function_args ->
          Ok
            (Function_call
               { encrypted_content; status; id = J.opt_string j "id";
                 name; namespace; arguments; encrypted_function_args;
                 call_id; passthrough })
      | Some "tool_search_call" ->
          req_string_r j "execution" >>= fun execution ->
          req_field_r j "arguments" >>= fun arguments ->
          opt_string_r j "encrypted_content" >>= fun encrypted_content ->
          req_opt_string_r j "call_id" >>= fun call_id ->
          opt_string_r j "status" >>= fun status ->
          Ok
            (Tool_search_call
               { encrypted_content; id = J.opt_string j "id"; call_id;
                 status; execution; arguments; passthrough })
      | Some "function_call_output" ->
          req_field_r j "output" >>= fco_payload_of_json >>= fun output ->
          opt_string_r j "call_id" >>= fun call_id ->
          opt_string_r j "name" >>= fun name ->
          opt_string_r j "namespace" >>= fun namespace ->
          Ok
            (Function_call_output
               { id = J.opt_string j "id"; call_id; name; namespace;
                 output; passthrough })
      | Some "custom_tool_call" ->
          req_string_r j "call_id" >>= fun call_id ->
          req_string_r j "name" >>= fun name ->
          req_string_r j "input" >>= fun input ->
          opt_string_r j "encrypted_content" >>= fun encrypted_content ->
          opt_string_r j "status" >>= fun status ->
          opt_string_r j "namespace" >>= fun namespace ->
          Ok
            (Custom_tool_call
               { encrypted_content; id = J.opt_string j "id"; status;
                 call_id; name; namespace; input; passthrough })
      | Some "custom_tool_call_output" ->
          req_string_r j "call_id" >>= fun call_id ->
          req_field_r j "output" >>= fco_payload_of_json >>= fun output ->
          opt_string_r j "name" >>= fun name ->
          Ok
            (Custom_tool_call_output
               { id = J.opt_string j "id"; call_id; name; output;
                 passthrough })
      | Some "tool_search_output" ->
          req_string_r j "status" >>= fun status ->
          req_string_r j "execution" >>= fun execution ->
          req_array_r j "tools" >>= fun tools ->
          req_opt_string_r j "call_id" >>= fun call_id ->
          Ok
            (Tool_search_output
               { id = J.opt_string j "id"; call_id; status; execution;
                 tools; passthrough })
      | Some "web_search_call" ->
          opt_string_r j "encrypted_content" >>= fun encrypted_content ->
          opt_string_r j "status" >>= fun status ->
          (match J.find "action" j with
           | None | Some J.Null -> Ok None
           | Some a ->
               web_search_action_of_json a >>= fun v -> Ok (Some v))
          >>= fun action ->
          Ok
            (Web_search_call
               { encrypted_content; id = J.opt_string j "id"; status;
                 action; passthrough })
      | Some "image_generation_call" ->
          req_string_r j "status" >>= fun status ->
          req_string_r j "result" >>= fun result ->
          opt_string_r j "encrypted_content" >>= fun encrypted_content ->
          opt_string_r j "revised_prompt" >>= fun revised_prompt ->
          Ok
            (Image_generation_call
               { encrypted_content; id = J.opt_string j "id"; status;
                 revised_prompt; result; passthrough })
      | Some ("compaction" | "compaction_summary") ->
          req_string_r j "encrypted_content" >>= fun encrypted_content ->
          Ok
            (Compaction
               { id = J.opt_string j "id"; encrypted_content; passthrough })
      | Some "configuration_update" ->
          req_field_r j "reasoning" >>= configuration_reasoning_of_json
          >>= fun reasoning -> Ok (Configuration_update { reasoning })
      | Some "compaction_trigger" -> Ok Compaction_trigger
      | Some "context_compaction" ->
          opt_string_r j "encrypted_content" >>= fun encrypted_content ->
          Ok
            (Context_compaction
               { id = J.opt_string j "id"; encrypted_content; passthrough })
      | Some _ -> Ok (Other_item j)
      | None -> Error "response_item: missing type")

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

(* Round 65 strict form: duplicated known fields are serde
   duplicate-field errors instead of first-spelling-wins, and
   a ByteRange above OCaml max_int is rejected fail-closed
   instead of wrapping negative through Int64.to_int
   (upstream usize; registered divergence). *)
let text_element_of_json_result j =
  check_no_duplicate_fields j [ "byte_range"; "placeholder" ] >>= fun () ->
  req_field_r j "byte_range" >>= fun range ->
  (match range with
   | J.Object _ -> Ok ()
   | _ -> type_error "byte_range" "a struct")
  >>= fun () ->
  check_no_duplicate_fields range [ "start"; "end" ] >>= fun () ->
  let usize key =
    match J.find key range with
    | Some (J.Number n)
      when n <> "" && String.for_all (fun c -> c >= '0' && c <= '9') n -> (
        try
          let v = Int64.of_string n in
          if v > Int64.of_int max_int then
            type_error key "an unsigned integer"
          else Ok (Int64.to_int v)
        with _ -> type_error key "an unsigned integer")
    | None -> Error ("missing field `" ^ key ^ "`")
    | Some _ -> type_error key "an unsigned integer"
  in
  usize "start" >>= fun start ->
  usize "end" >>= fun end_ ->
  opt_string_r j "placeholder" >>= fun placeholder ->
  Ok { start; end_; placeholder }

(* Legacy event-caller wrapper: degrades to a zero range
   instead of failing the enclosing event. *)
let text_element_of_json j =
  match text_element_of_json_result j with
  | Ok te -> te
  | Error _ -> { start = 0; end_ = 0; placeholder = J.opt_string j "placeholder" }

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

(* Round 65 strict form: per-arm duplicated known fields are
   serde duplicate-field errors instead of first-spelling-wins
   (a forged second type / path / name / detail must not be
   silently dropped). The flattened untagged image / audio
   references keep their round 63 fall-through: only the
   arm's own fields (type, detail) are duplicate-checked
   here, image_url / audio_url / file_id duplicates resolve
   through the untagged variants upstream. *)
let user_input_of_json j =
  match J.opt_string j "type" with
  | Some "text" ->
      check_no_duplicate_fields j [ "type"; "text"; "text_elements" ]
      >>= fun () ->
      req_string_r j "text" >>= fun text ->
      (match J.find "text_elements" j with
       | None -> Ok []
       | Some (J.Array xs) -> map_result text_element_of_json_result xs
       | Some _ -> type_error "text_elements" "a sequence")
      >>= fun text_elements -> Ok (User_text { text; text_elements })
  | Some "image" ->
      check_no_duplicate_fields j [ "type"; "detail" ] >>= fun () ->
      image_reference_of_json j >>= fun image ->
      opt_detail_r j >>= fun detail -> Ok (User_image { image; detail })
  | Some "local_image" ->
      check_no_duplicate_fields j [ "type"; "path"; "detail" ] >>= fun () ->
      req_string_r j "path" >>= fun path ->
      opt_detail_r j >>= fun detail -> Ok (User_local_image { path; detail })
  | Some "audio" ->
      check_no_duplicate_fields j [ "type" ] >>= fun () ->
      audio_reference_of_json j >>= fun audio -> Ok (User_audio { audio })
  | Some "local_audio" ->
      check_no_duplicate_fields j [ "type"; "path" ] >>= fun () ->
      req_string_r j "path" >>= fun path -> Ok (User_local_audio { path })
  | Some "skill" ->
      check_no_duplicate_fields j [ "type"; "name"; "path" ] >>= fun () ->
      req_string_r j "name" >>= fun name ->
      req_string_r j "path" >>= fun path -> Ok (User_skill { name; path })
  | Some "mention" ->
      check_no_duplicate_fields j [ "type"; "name"; "path" ] >>= fun () ->
      req_string_r j "name" >>= fun name ->
      req_string_r j "path" >>= fun path -> Ok (User_mention { name; path })
  | Some other -> Error (Printf.sprintf "unknown user input type: %s" other)
  | None -> Error "user_input: missing type"

(* PermissionProfile runtime helpers (models.rs) *)
let permission_profile_file_system_policy = function
  | Permission_managed { file_system; _ } -> managed_fs_to_sandbox_policy file_system
  | Permission_disabled -> fs_policy_unrestricted
  | Permission_external _ -> fs_policy_external

let permission_profile_network_policy = function
  | Permission_managed { network; _ } -> network
  | Permission_disabled -> Network_enabled
  | Permission_external { network } -> network

(* from_runtime_permissions_with_enforcement (models.rs): only an
   unrestricted policy under Disabled enforcement collapses to
   Permission_disabled; External kind is always External. *)
let permission_profile_from_runtime_permissions_with_enforcement enforcement
    policy network =
  match policy.fs_kind with
  | Fs_kind_external_sandbox -> Permission_external { network }
  | Fs_kind_unrestricted when enforcement = Enforce_disabled ->
      Permission_disabled
  | Fs_kind_restricted | Fs_kind_unrestricted ->
      Permission_managed
        { file_system = managed_fs_from_sandbox_policy policy; network }

let permission_profile_from_runtime_permissions policy network =
  let enforcement =
    match policy.fs_kind with
    | Fs_kind_restricted | Fs_kind_unrestricted -> Enforce_managed
    | Fs_kind_external_sandbox -> Enforce_external
  in
  permission_profile_from_runtime_permissions_with_enforcement enforcement
    policy network

let permission_profile_read_only () =
  Permission_managed
    { file_system =
        Managed_restricted
          { entries = read_only_file_system_entries ();
            glob_scan_max_depth = None };
      network = Network_restricted }

(* PermissionProfile::workspace_write() (models.rs +
   permissions.rs workspace_write_template with no writable roots,
   slash_tmp and tmpdir included): root read, project roots write,
   slash_tmp/tmpdir write, then default read-only project-root
   subpaths .git/.agents/.codex/.aws. Round 12: the constructor
   was missing; only read_only existed. *)
let permission_profile_workspace_write () =
  let special value access = fs_entry (Fs_special value) access in
  Permission_managed
    { file_system =
        Managed_restricted
          { entries =
              [ special Special_root Access_read;
                special (Special_project_roots { subpath = None })
                  Access_write;
                special Special_slash_tmp Access_write;
                special Special_tmpdir Access_write;
                special
                  (Special_project_roots { subpath = Some ".git" })
                  Access_read;
                special
                  (Special_project_roots { subpath = Some ".agents" })
                  Access_read;
                special
                  (Special_project_roots { subpath = Some ".codex" })
                  Access_read;
                special
                  (Special_project_roots { subpath = Some ".aws" })
                  Access_read ];
            glob_scan_max_depth = None };
      network = Network_restricted }

let sandbox_enforcement_of_profile = function
  | Permission_managed _ -> Enforce_managed
  | Permission_disabled -> Enforce_disabled
  | Permission_external _ -> Enforce_external
