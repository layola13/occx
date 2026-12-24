(* Executed-tool-call metadata bounding + MCP content
   projection (T2 protocol; transcription only, hard rule
   until 2026-12-24 07:36 CST: compile sanity only).

   Upstream (codex 52baeae): codex-rs/protocol/src/models/
   executed_tool_calls.rs (metadata byte accounting,
   has_same_tool_call_inventory, normalize completeness,
   bound_executed_tool_calls_for_message shedding order,
   ToolResultMetadata/Body/Sources/Source/Truncation,
   ExecutedToolCall constructors and ResponseItem mutators)
   and models/mcp_content.rs (McpToolOutput::from_content_
   block, from_mcp_content_block, is_json_fallback,
   convert_mcp_content_to_items).
   Codex_models already carries the serialized call shape
   and bounds constants; the bounding/mutator bodies above
   were still unnamed in this track.

   Reuse (iron rule): executed_tool_call / passthrough types
   and constants from Codex_models, Codex_json.t value shape
   (ococ lib/json.ml), JSON equality from
   Codex_output_truncation_utils. No dune dependency on the
   ococ library. Wording/constants verbatim (copy-first);
   ToolResultMetadata/Body Debug stays redacted. *)

module J = Codex_json
module Models = Codex_models

(* ============================================================
   1. Truncation / arguments *)

type executed_tool_call_truncation = {
  ect_original_bytes : int;
  ect_max_bytes : int;
  ect_omitted_calls : int option;
  ect_original_name_bytes : int option;
}

let truncation_to_json t =
  J.obj
    [ ("original_bytes", J.some (J.Number (string_of_int t.ect_original_bytes)));
      ("max_bytes", J.some (J.Number (string_of_int t.ect_max_bytes)));
      ( "omitted_calls",
        J.opt (fun n -> J.Number (string_of_int n)) t.ect_omitted_calls );
      ( "original_name_bytes",
        J.opt
          (fun n -> J.Number (string_of_int n))
          t.ect_original_name_bytes ) ]

let opt_int_field j key =
  Option.map Int64.to_int (J.opt_int64 j key)

let truncation_of_json j =
  { ect_original_bytes =
      Option.value (opt_int_field j "original_bytes") ~default:0;
    ect_max_bytes = Option.value (opt_int_field j "max_bytes") ~default:0;
    ect_omitted_calls = opt_int_field j "omitted_calls";
    ect_original_name_bytes = opt_int_field j "original_name_bytes" }

type executed_tool_call_arguments =
  | Arguments_raw of J.t
  | Arguments_truncated of executed_tool_call_truncation

let arguments_to_json = function
  | Arguments_raw v -> v
  | Arguments_truncated truncation ->
      J.obj
        [ ( "_codex_executed_tool_call_truncated",
            J.some (truncation_to_json truncation) ) ]

let serialized_json_bytes value = String.length (J.to_string value)

(* ============================================================
   2. ToolResultMetadata (host-only observation) *)

type result_observation =
  | Observation_plain of J.t option
  | Observation_bound of { id : string; value : J.t option }

type tool_result_metadata = result_observation

let tool_result_metadata_default = Observation_plain None

let tool_result_metadata_new metadata = Observation_plain (Some metadata)

let tool_result_metadata_set_result_id metadata id =
  match (metadata, id) with
  | Observation_plain value, Some id ->
      Observation_bound { id; value }
  | Observation_bound bound, Some id ->
      Observation_bound { bound with id }
  | Observation_bound bound, None -> Observation_plain bound.value
  | Observation_plain _, None -> metadata

let with_result_id metadata id =
  tool_result_metadata_set_result_id metadata id

let result_id = function
  | Observation_plain _ -> None
  | Observation_bound bound -> Some bound.id

let metadata_value = function
  | Observation_plain value -> value
  | Observation_bound bound -> bound.value

(* A body-only observation can be recorded even when the
   provider supplied no _meta. *)
let has_observation = function
  | Observation_plain None -> false
  | _ -> true

let metadata_is_none metadata = metadata_value metadata = None
let metadata_is_some metadata = metadata_value metadata <> None

let metadata_to_json metadata =
  Option.value (metadata_value metadata) ~default:J.Null

(* Debug redaction verbatim. *)
let tool_result_metadata_debug = "ToolResultMetadata([redacted])"
let tool_result_body_debug = "ToolResultBody([redacted])"

(* Shedding the provider _meta leaves the host binding intact. *)
let metadata_clear_value metadata =
  tool_result_metadata_set_result_id tool_result_metadata_default
    (result_id metadata)

(* Leaves generic metadata unchanged when it has no
   resource-access field; otherwise retains only that key. *)
let metadata_retain_resource_access metadata =
  match metadata_value metadata with
  | Some (J.Object fields)
    when List.mem_assoc Models.resource_access_metadata_key fields ->
      let kept =
        List.filter
          (fun (key, _) -> key = Models.resource_access_metadata_key)
          fields
      in
      let cleared =
        match metadata with
        | Observation_plain _ -> Observation_plain (Some (J.Object kept))
        | Observation_bound bound ->
            Observation_bound { bound with value = Some (J.Object kept) }
      in
      (cleared, true)
  | _ -> (metadata, false)

let omitted_due_to_size_limit overage_bytes =
  Observation_plain
    (Some
       (J.String
          (Printf.sprintf "omitted_due_to_size_limit (overage_bytes=%d)"
             overage_bytes)))

let is_omitted_due_to_size_limit metadata =
  match metadata_value metadata with
  | Some (J.String value) ->
      value = "omitted_due_to_size_limit"
      ||
      let prefix = "omitted_due_to_size_limit (overage_bytes=" in
      String.length value > String.length prefix
      && String.sub value 0 (String.length prefix) = prefix
      && value.[String.length value - 1] = ')'
      &&
      let inner =
        String.sub value (String.length prefix)
          (String.length value - String.length prefix - 1)
      in
      int_of_string_opt inner <> None
  | _ -> false

let metadata_omit_if_smaller metadata original_bytes overage_bytes =
  if metadata_is_none metadata || is_omitted_due_to_size_limit metadata
  then (metadata, original_bytes)
  else
    let omitted = omitted_due_to_size_limit overage_bytes in
    let omitted_bytes = serialized_json_bytes (metadata_to_json omitted) in
    if omitted_bytes < original_bytes then
      ( tool_result_metadata_set_result_id omitted (result_id metadata),
        omitted_bytes )
    else (metadata, original_bytes)

(* ============================================================
   3. ToolResultSources / Source *)

type tool_result_source = { trs_type : string; trs_id : string }

type tool_result_sources = tool_result_source list option

(* Deduplicates a captured snapshot, discarding all sources
   if it exceeds a limit (32 sources, 128 bytes per field). *)
let tool_result_sources_new sources =
  let rec go unique = function
    | [] -> Some (List.rev unique)
    | source :: rest ->
        if List.mem source unique then go unique rest
        else if
          List.length unique = Models.max_tool_result_sources
          || String.length source.trs_type
             > Models.max_tool_result_source_field_bytes
          || String.length source.trs_id
             > Models.max_tool_result_source_field_bytes
        then None
        else go (source :: unique) rest
  in
  go [] sources

(* parse_failed is a status marker, not a resource type; the
   required ID is empty. *)
let tool_result_sources_parse_failed =
  Some [ { trs_type = "parse_failed"; trs_id = "" } ]

let tool_result_source_to_json source =
  J.obj
    [ ("type", J.some (J.String source.trs_type));
      ("id", J.some (J.String source.trs_id)) ]

(* ============================================================
   4. ToolResultBody *)

type tool_result_body = {
  trb_json : string;
  trb_nested_call_id_json : string option;
}

let within_tool_result_depth value remaining =
  let rec go value remaining =
    if remaining <= 0 then false
    else
      match value with
      | J.Array items -> List.for_all (fun v -> go v (remaining - 1)) items
      | J.Object fields ->
          List.for_all (fun (_, v) -> go v (remaining - 1)) fields
      | _ -> true
  in
  go value remaining

(* Projects only plaintext and structured content that fits
   the receiver limits (1 MiB, depth 64, success only, no
   encrypted text blocks). *)
let tool_result_body_from_mcp_result ~success ~content ~structured_content =
  let empty_text_bytes =
    String.length "{\"type\":\"text\",\"text\":\"\"}"
  in
  if
    (not success)
    || List.length content > Models.max_tool_result_bytes / empty_text_bytes
  then None
  else
    let texts =
      List.fold_left
        (fun acc block ->
          match acc with
          | None -> None
          | Some texts ->
              let encrypted =
                match J.find "_meta" block with
                | Some meta ->
                    J.find "codex/encryptedContent" meta = Some (J.Bool true)
                | None -> false
              in
              if J.opt_string block "type" <> Some "text" || encrypted
              then None
              else
                match J.opt_string block "text" with
                | Some text
                  when String.length text <= Models.max_tool_result_bytes ->
                    Some (text :: texts)
                | _ -> None)
        (Some []) content
    in
    match texts with
    | None -> None
    | Some texts -> (
        let structured_ok =
          match structured_content with
          | None -> true
          | Some (J.Object _ as v) ->
              within_tool_result_depth v Models.max_tool_result_depth
          | Some _ -> false
        in
        if not structured_ok then None
        else
          let body =
            J.obj
              [ ( "content",
                  J.some
                    (J.Array
                       (List.rev texts
                        |> List.map (fun text ->
                               J.obj
                                 [ ("type", J.some (J.String "text"));
                                   ("text", J.some (J.String text)) ]))) );
                ("structuredContent", structured_content) ]
          in
          let json = J.to_string body in
          if String.length json > Models.max_tool_result_bytes then None
          else Some { trb_json = json; trb_nested_call_id_json = None })

let set_nested_call_id body call_id =
  { body with
    trb_nested_call_id_json = Some (J.to_string (J.String call_id)) }

let nested_call_id_json body = body.trb_nested_call_id_json

let compact_bytes body =
  String.length body.trb_json
  + Option.fold ~none:0 ~some:String.length body.trb_nested_call_id_json

let tool_result_body_as_json body = body.trb_json

(* ============================================================
   5. ExecutedToolCall constructors / accessors over the
   Codex_models serialized shape plus host metadata *)

type executed_tool_call = {
  etc_name : string;
  etc_arguments : executed_tool_call_arguments;
  etc_tool_result_sources : tool_result_sources;
  etc_tool_result_metadata : tool_result_metadata;
}

(* Raw arguments carrying the truncation key are wrapped so
   model-provided JSON is never trusted as host metadata. *)
let executed_tool_call_new name arguments =
  let arguments =
    match arguments with
    | J.Object fields
      when List.mem_assoc "_codex_executed_tool_call_truncated" fields ->
        J.obj
          [ ("_codex_executed_tool_call_raw", J.some arguments) ]
    | other -> other
  in
  { etc_name = name; etc_arguments = Arguments_raw arguments;
    etc_tool_result_sources = None;
    etc_tool_result_metadata = tool_result_metadata_default }

let set_truncation_with_name call original_bytes max_bytes omitted_calls
    original_name_bytes =
  { call with
    etc_arguments =
      Arguments_truncated
        { ect_original_bytes = original_bytes; ect_max_bytes = max_bytes;
          ect_omitted_calls = omitted_calls;
          ect_original_name_bytes = original_name_bytes } }

let executed_tool_call_truncated name original_bytes max_bytes =
  set_truncation_with_name
    (executed_tool_call_new name J.Null)
    original_bytes max_bytes None None

let tool_result_id call = result_id call.etc_tool_result_metadata

let clear_tool_result_id call =
  { call with
    etc_tool_result_metadata =
      tool_result_metadata_set_result_id call.etc_tool_result_metadata None }

let arguments call = call.etc_arguments

let has_tool_result_metadata call =
  has_observation call.etc_tool_result_metadata

(* Replaces this invocation's capture outcome, including
   clearing omitted evidence; returns whether sources kept. *)
let set_tool_result_sources call sources =
  ({ call with etc_tool_result_sources = sources }, sources <> None)

let set_tool_result_metadata call metadata =
  { call with etc_tool_result_metadata = metadata }

let call_truncation call =
  match call.etc_arguments with
  | Arguments_raw _ -> None
  | Arguments_truncated truncation -> Some truncation

(* Retains invocation and full tool name regardless of
   arguments: no omitted calls, name not truncated. *)
let has_complete_inventory call =
  match call_truncation call with
  | None -> true
  | Some truncation ->
      Option.value truncation.ect_omitted_calls ~default:0 = 0
      && truncation.ect_original_name_bytes = None

let executed_tool_call_to_json call =
  J.obj
    [ ("name", J.some (J.String call.etc_name));
      ("arguments", J.some (arguments_to_json call.etc_arguments));
      ( "tool_result_sources",
        J.opt
          (fun sources ->
            J.Array (List.map tool_result_source_to_json sources))
          call.etc_tool_result_sources );
      ( "tool_result_metadata",
        if metadata_is_none call.etc_tool_result_metadata then None
        else Some (metadata_to_json call.etc_tool_result_metadata) ) ]

(* ============================================================
   6. Passthrough inventory / completeness / byte accounting *)

type passthrough = {
  pt_cell_id : string option;
  pt_tool_calls_complete : bool option;
  pt_turn_id : string option;
  pt_create_time : string option;
  pt_content_item_kinds_present : bool;
  pt_content_item_metadata_present : bool;
  pt_executed_tool_calls : executed_tool_call list option;
}

let passthrough_default =
  { pt_cell_id = None; pt_tool_calls_complete = None; pt_turn_id = None;
    pt_create_time = None; pt_content_item_kinds_present = false;
    pt_content_item_metadata_present = false;
    pt_executed_tool_calls = None }

(* Compares call order, names and arguments, ignoring
   optional result metadata. *)
let has_same_tool_calls passthrough calls =
  match passthrough.pt_executed_tool_calls with
  | None -> false
  | Some recorded ->
      List.length recorded = List.length calls
      && List.for_all2
           (fun recorded call ->
             recorded.etc_name = call.etc_name
             && recorded.etc_arguments = call.etc_arguments)
           recorded calls

(* Compares the complete ordered call inventory,
   independently of recorded arguments. *)
let has_same_tool_call_inventory passthrough calls =
  match passthrough.pt_executed_tool_calls with
  | None -> false
  | Some recorded ->
      List.length recorded = List.length calls
      && List.for_all2
           (fun recorded call ->
             recorded.etc_name = call.etc_name
             && has_complete_inventory recorded
             && has_complete_inventory call)
           recorded calls

let executed_tool_call_metadata_field_bytes passthrough =
  let fields =
    J.obj
      [ ("cell_id", J.opt (fun s -> J.String s) passthrough.pt_cell_id);
        ( "tool_calls_complete",
          J.opt J.bool passthrough.pt_tool_calls_complete ) ]
  in
  let bytes = max 0 (serialized_json_bytes fields - 2) in
  let bytes =
    if passthrough.pt_executed_tool_calls <> None then
      bytes + (if bytes > 0 then 1 else 0)
      + String.length "\"executed_tool_calls\":"
    else bytes
  in
  if bytes = 0 then 0
  else if
    passthrough.pt_turn_id <> None
    || passthrough.pt_create_time <> None
    || passthrough.pt_content_item_kinds_present
    || passthrough.pt_content_item_metadata_present
  then bytes + 1
  else
    bytes
    + String.length "\"internal_chat_message_metadata_passthrough\":"
    + 3

(* Exact serialized wire size of attempted-tool metadata. *)
let executed_tool_call_metadata_bytes passthrough_opt =
  match passthrough_opt with
  | None -> 0
  | Some passthrough ->
      let calls_bytes =
        match passthrough.pt_executed_tool_calls with
        | None -> 0
        | Some calls ->
            serialized_json_bytes
              (J.Array (List.map executed_tool_call_to_json calls))
      in
      calls_bytes + executed_tool_call_metadata_field_bytes passthrough

let metadata_bytes items =
  List.fold_left
    (fun acc item -> acc + executed_tool_call_metadata_bytes item)
    0 items

(* Clears completion across a cell when recorded calls or
   tool names were lost. Argument truncation preserves
   inventory completeness. *)
let normalize_executed_tool_call_completeness items =
  let damaged_cells = ref [] in
  let items =
    List.map
      (fun item ->
        match item with
        | None -> None
        | Some passthrough ->
            let damaged =
              match passthrough.pt_executed_tool_calls with
              | None -> false
              | Some calls ->
                  List.exists
                    (fun call -> not (has_complete_inventory call))
                    calls
            in
            if damaged then begin
              (match passthrough.pt_cell_id with
               | Some cell -> damaged_cells := cell :: !damaged_cells
               | None -> ());
              Some { passthrough with pt_tool_calls_complete = None }
            end
            else item)
      items
  in
  List.map
    (fun item ->
      match item with
      | Some passthrough
        when (match passthrough.pt_cell_id with
              | Some cell -> List.mem cell !damaged_cells
              | None -> false) ->
          Some { passthrough with pt_tool_calls_complete = None }
      | other -> other)
    items

(* ResponseItem mutators over the passthrough carrier. *)
let set_tool_call_cell_id passthrough cell_id =
  { passthrough with pt_cell_id = Some cell_id }

let append_executed_tool_calls passthrough calls =
  let existing =
    Option.value passthrough.pt_executed_tool_calls ~default:[]
  in
  { passthrough with pt_executed_tool_calls = Some (existing @ calls) }

let mark_tool_calls_complete passthrough =
  { passthrough with pt_tool_calls_complete = Some true }

let clear_tool_calls_complete passthrough =
  { passthrough with pt_tool_calls_complete = None }

let clear_tool_result_ids passthrough =
  match passthrough.pt_executed_tool_calls with
  | None -> passthrough
  | Some calls ->
      { passthrough with
        pt_executed_tool_calls = Some (List.map clear_tool_result_id calls) }

let clear_tool_result_metadata passthrough =
  match passthrough.pt_executed_tool_calls with
  | None -> passthrough
  | Some calls ->
      { passthrough with
        pt_executed_tool_calls =
          Some
            (List.map
               (fun call ->
                 { call with
                   etc_tool_result_metadata =
                     metadata_clear_value call.etc_tool_result_metadata })
               calls) }

let clear_executed_tool_calls passthrough =
  { passthrough with pt_executed_tool_calls = None }

(* bound_executed_tool_calls_for_message shedding order:
   generic result metadata (largest first, resource evidence
   retained), then sources, then argument truncation, then
   remaining metadata, then omission markers, then per-item
   budget distribution. Ordinary output and unrelated item
   metadata are never changed. *)
let bound_executed_tool_calls_for_message items max_metadata_bytes =
  if metadata_bytes items <= max_metadata_bytes then items
  else
    let shed_sources items =
      let overage = ref (metadata_bytes items - max_metadata_bytes) in
      List.map
        (fun item ->
          match item with
          | Some passthrough when !overage > 0 -> (
              match passthrough.pt_executed_tool_calls with
              | None -> item
              | Some calls ->
                  let calls =
                    List.map
                      (fun call ->
                        if !overage <= 0 then call
                        else
                          match call.etc_tool_result_sources with
                          | None -> call
                          | Some sources ->
                              let bytes =
                                serialized_json_bytes
                                  (J.Array
                                     (List.map tool_result_source_to_json
                                        sources))
                                + String.length ",\"tool_result_sources\":"
                              in
                              overage := max 0 (!overage - bytes);
                              { call with etc_tool_result_sources = None })
                      calls
                  in
                  Some { passthrough with pt_executed_tool_calls = Some calls })
          | other -> other)
        items
    in
    let truncate_arguments items =
      let overage = ref (metadata_bytes items - max_metadata_bytes) in
      List.map
        (fun item ->
          match item with
          | Some passthrough when !overage > 0 -> (
              match passthrough.pt_executed_tool_calls with
              | None -> item
              | Some calls ->
                  let calls =
                    List.map
                      (fun call ->
                        if !overage <= 0 || call_truncation call <> None
                        then call
                        else
                          let original_bytes =
                            serialized_json_bytes
                              (arguments_to_json call.etc_arguments)
                          in
                          let truncated =
                            set_truncation_with_name call original_bytes
                              (max 0 (original_bytes - !overage))
                              None None
                          in
                          let truncated_bytes =
                            serialized_json_bytes
                              (arguments_to_json truncated.etc_arguments)
                          in
                          if truncated_bytes < original_bytes then begin
                            overage :=
                              max 0
                                (!overage
                                 - (original_bytes - truncated_bytes));
                            truncated
                          end
                          else call)
                      calls
                  in
                  Some { passthrough with pt_executed_tool_calls = Some calls })
          | other -> other)
        items
    in
    let items = shed_sources items in
    let items =
      if metadata_bytes items > max_metadata_bytes then
        truncate_arguments items
      else items
    in
    let items =
      if metadata_bytes items > max_metadata_bytes then
        List.map
          (Option.map clear_tool_result_metadata)
          items
      else items
    in
    if metadata_bytes items <= max_metadata_bytes then items
    else
      (* Distribute the remaining budget evenly across items
         carrying metadata; too-small shares clear completion. *)
      let remaining_items =
        List.length
          (List.filter
             (fun item -> executed_tool_call_metadata_bytes item > 0)
             items)
      in
      if remaining_items = 0 then items
      else
        let budget = max_metadata_bytes / remaining_items in
        List.map
          (fun item ->
            match item with
            | Some passthrough
              when executed_tool_call_metadata_bytes item > budget ->
                let passthrough = clear_executed_tool_calls passthrough in
                Some { passthrough with pt_tool_calls_complete = None }
            | other -> other)
          items

(* omit / retain resource-access variants (ResponseItem). *)
let omit_tool_result_metadata passthrough overage_bytes =
  match passthrough.pt_executed_tool_calls with
  | None -> passthrough
  | Some calls ->
      { passthrough with
        pt_executed_tool_calls =
          Some
            (List.map
               (fun call ->
                 let metadata, _ =
                   metadata_omit_if_smaller
                     call.etc_tool_result_metadata
                     (serialized_json_bytes
                        (metadata_to_json call.etc_tool_result_metadata))
                     overage_bytes
                 in
                 { call with etc_tool_result_metadata = metadata })
               calls) }

let retain_tool_resource_access passthrough =
  match passthrough.pt_executed_tool_calls with
  | None -> passthrough
  | Some calls ->
      { passthrough with
        pt_executed_tool_calls =
          Some
            (List.map
               (fun call ->
                 let metadata, _ =
                   metadata_retain_resource_access
                     call.etc_tool_result_metadata
                 in
                 { call with etc_tool_result_metadata = metadata })
               calls) }

let retain_tool_resource_access_or_omit_metadata passthrough overage_bytes =
  let retained = retain_tool_resource_access passthrough in
  if retained = passthrough then
    omit_tool_result_metadata passthrough overage_bytes
  else retained

(* ============================================================
   7. MCP content projection (mcp_content.rs) *)

type mcp_tool_output =
  | Mcp_text of string
  | Mcp_encrypted_text of string
  | Mcp_image of { image_url : string; detail : string }
  | Mcp_audio of string

(* DEFAULT_IMAGE_DETAIL = ImageDetail::High (models.rs) *)
let default_image_detail = "high"

let mcp_media_data_url data mime_type =
  let prefix = "data:" in
  if
    String.length data >= String.length prefix
    && String.lowercase_ascii (String.sub data 0 (String.length prefix))
       = prefix
  then data
  else
    Printf.sprintf "data:%s;base64,%s"
      (Option.value mime_type ~default:"application/octet-stream")
      data

(* Projects one MCP ContentBlock using its wire discriminator
   and Codex metadata. Resource/resource-link blocks become
   their compact JSON text. *)
let from_content_block block =
  let meta = J.find "_meta" block in
  let meta_bool key =
    match meta with
    | Some m -> J.find key m = Some (J.Bool true)
    | None -> false
  in
  match J.opt_string block "type" with
  | Some "text" -> (
      match J.opt_string block "text" with
      | Some text ->
          Ok
            (if meta_bool "codex/encryptedContent" then
               Mcp_encrypted_text text
             else Mcp_text text)
      | None -> Error "missing text")
  | Some "image" -> (
      match J.opt_string block "data" with
      | Some data ->
          let mime =
            match J.opt_string block "mimeType" with
            | Some _ as m -> m
            | None -> J.opt_string block "mime_type"
          in
          let detail =
            match meta with
            | Some m -> (
                match J.opt_string m "codex/imageDetail" with
                | Some d
                  when List.mem d [ "auto"; "low"; "high"; "original" ] ->
                    d
                | _ -> default_image_detail)
            | None -> default_image_detail
          in
          Ok
            (Mcp_image
               { image_url = mcp_media_data_url data mime; detail })
      | None -> Error "missing data")
  | Some "audio" -> (
      match J.opt_string block "data" with
      | Some data ->
          let mime =
            match J.opt_string block "mimeType" with
            | Some _ as m -> m
            | None -> J.opt_string block "mime_type"
          in
          Ok (Mcp_audio (mcp_media_data_url data mime))
      | None -> Error "missing data")
  | Some ("resource_link" | "resource") ->
      Ok (Mcp_text (J.to_string block))
  | _ -> Error "unknown MCP content type"

type function_call_output_content_item =
  | Fco_input_text of string
  | Fco_encrypted_content of string
  | Fco_input_image of { image_url : string; detail : string option }
  | Fco_input_audio of string

let from_mcp_content_block block =
  match from_content_block block with
  | Error e -> Error e
  | Ok (Mcp_text text) -> Ok (Fco_input_text text)
  | Ok (Mcp_encrypted_text encrypted) -> Ok (Fco_encrypted_content encrypted)
  | Ok (Mcp_image { image_url; detail }) ->
      Ok (Fco_input_image { image_url; detail = Some detail })
  | Ok (Mcp_audio audio_url) -> Ok (Fco_input_audio audio_url)

(* Only bare text blocks can be compatibility copies. *)
let is_json_fallback block structured_json =
  match block with
  | J.Object fields when List.length fields = 2 -> (
      if J.opt_string block "type" <> Some "text" then false
      else
        match J.opt_string block "text" with
        | None -> false
        | Some text -> (
            match J.of_string_result text with
            | Ok _ ->
                Codex_output_truncation_utils.json_equivalent
                  structured_json text
            | Error _ -> false))
  | _ -> false

let convert_mcp_content_to_items contents =
  List.map
    (fun block ->
      match from_mcp_content_block block with
      | Ok item -> item
      | Error _ ->
          Fco_input_text
            (try J.to_string block with _ -> "<content>"))
    contents
