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

let set_truncation call original_bytes max_bytes omitted_calls =
  set_truncation_with_name call original_bytes max_bytes omitted_calls None

(* Host-only decode (skip_deserializing upstream): recorded
   sources, metadata, result id and result body in input JSON
   are never trusted; arguments decode as Raw even when they
   carry the truncation key (the Truncated variant is
   skip_deserializing, and only ExecutedToolCall::new wraps
   model arguments). *)
(* Strict serde form (unit-test round 8): name is a required
   string and arguments a required value; duplicate known
   fields error instead of first-wins, a non-object errors,
   and unknown plus skip_deserializing host-only fields are
   ignored however forged.  The total wrapper below keeps
   the legacy caller behaviour of degrading to an empty
   call on a malformed wire. *)
let executed_tool_call_of_json_result j =
  let duplicate key =
    match j with
    | J.Object fields ->
        List.length (List.filter (fun (k, _) -> k = key) fields) > 1
    | _ -> false
  in
  match j with
  | J.Object _ when duplicate "name" ->
      Error "duplicate field `name`"
  | J.Object _ when duplicate "arguments" ->
      Error "duplicate field `arguments`"
  | J.Object _ -> (
      match (J.find "name" j, J.find "arguments" j) with
      | Some (J.String etc_name), Some arguments ->
          Ok
            { etc_name;
              etc_arguments = Arguments_raw arguments;
              etc_tool_result_sources = None;
              etc_tool_result_metadata = tool_result_metadata_default }
      | None, _ -> Error "missing field `name`"
      | Some _, None -> Error "missing field `arguments`"
      | Some _, Some _ ->
          Error "invalid type for `name`, expected a string")
  | _ -> Error "invalid type for `ExecutedToolCall`, expected a struct"

let executed_tool_call_of_json j =
  match executed_tool_call_of_json_result j with
  | Ok call -> call
  | Error _ ->
      { etc_name = "";
        etc_arguments = Arguments_raw J.Null;
        etc_tool_result_sources = None;
        etc_tool_result_metadata = tool_result_metadata_default }

(* Derived Debug shape with the redacted metadata/body
   renderings verbatim; raw metadata never reaches logs. *)
let executed_tool_call_debug call =
  Printf.sprintf
    "ExecutedToolCall { name: %S, arguments: %s, tool_result_sources: %s, \
     tool_result_metadata: %s }"
    call.etc_name
    (match call.etc_arguments with
     | Arguments_raw v -> "Raw(" ^ J.to_string v ^ ")"
     | Arguments_truncated truncation ->
         "Truncated { truncation: "
         ^ J.to_string (truncation_to_json truncation)
         ^ " }")
    (match call.etc_tool_result_sources with
     | None -> "None"
     | Some sources ->
         "Some("
         ^ J.to_string
             (J.Array (List.map tool_result_source_to_json sources))
         ^ ")")
    tool_result_metadata_debug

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

let passthrough_is_default passthrough =
  passthrough.pt_cell_id = None
  && passthrough.pt_tool_calls_complete = None
  && passthrough.pt_turn_id = None
  && passthrough.pt_create_time = None
  && (not passthrough.pt_content_item_kinds_present)
  && (not passthrough.pt_content_item_metadata_present)
  && passthrough.pt_executed_tool_calls = None

let set_tool_call_cell_id passthrough cell_id =
  { passthrough with pt_cell_id = Some cell_id }

(* Attaches calls without replacing existing metadata; an
   empty append is a no-op and does not create the call list. *)
let append_executed_tool_calls passthrough calls =
  if calls = [] then passthrough
  else
    let existing =
      Option.value passthrough.pt_executed_tool_calls ~default:[]
    in
    { passthrough with pt_executed_tool_calls = Some (existing @ calls) }

(* Always includes the call list, which can be an empty delta
   for a terminal wait. *)
let mark_tool_calls_complete passthrough =
  { passthrough with
    pt_executed_tool_calls =
      Some (Option.value passthrough.pt_executed_tool_calls ~default:[]);
    pt_tool_calls_complete = Some true }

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

(* Removes untrusted warehouse-only records without changing
   the turn id; a passthrough left at its default disappears. *)
let clear_executed_tool_calls passthrough =
  let passthrough =
    { passthrough with
      pt_cell_id = None; pt_executed_tool_calls = None;
      pt_tool_calls_complete = None }
  in
  if passthrough_is_default passthrough then None else Some passthrough

(* Compares raw result metadata and its call bindings,
   ignoring other internal metadata: (index, name, arguments,
   metadata) for calls carrying an observation, in order.
   JSON values compare as serde_json::Value equality. *)
(* serde_json::Value equality: object key order is not a
   difference, but number spellings are (1 and 1.0 are
   distinct Values), so compare canonically with exact
   number text. *)
let rec json_value_equal left right =
  match (left, right) with
  | J.Object a, J.Object b ->
      let sort fields =
        List.sort (fun (x, _) (y, _) -> String.compare x y) fields
      in
      let a = sort a and b = sort b in
      List.length a = List.length b
      && List.for_all2
           (fun (ka, va) (kb, vb) -> ka = kb && json_value_equal va vb)
           a b
  | J.Array a, J.Array b ->
      List.length a = List.length b && List.for_all2 json_value_equal a b
  | _ -> left = right

let arguments_equal left right =
  match (left, right) with
  | Arguments_raw a, Arguments_raw b -> json_value_equal a b
  | Arguments_truncated a, Arguments_truncated b -> a = b
  | _ -> false

let metadata_equal left right =
  result_id left = result_id right
  &&
  match (metadata_value left, metadata_value right) with
  | None, None -> true
  | Some a, Some b -> json_value_equal a b
  | _ -> false

let has_same_tool_result_metadata left right =
  let result_metadata item =
    match item with
    | None -> []
    | Some passthrough -> (
        match passthrough.pt_executed_tool_calls with
        | None -> []
        | Some calls ->
            calls
            |> List.mapi (fun index call -> (index, call))
            |> List.filter (fun (_, call) ->
                   has_observation call.etc_tool_result_metadata))
  in
  let left = result_metadata left and right = result_metadata right in
  List.length left = List.length right
  && List.for_all2
       (fun (left_index, left_call) (right_index, right_call) ->
         left_index = right_index
         && left_call.etc_name = right_call.etc_name
         && arguments_equal left_call.etc_arguments right_call.etc_arguments
         && metadata_equal left_call.etc_tool_result_metadata
              right_call.etc_tool_result_metadata)
       left right

(* Whether an output carries raw result metadata or a harness
   omission marker (value presence, not mere observation). *)
let passthrough_has_tool_result_metadata item =
  match item with
  | None -> false
  | Some passthrough -> (
      match passthrough.pt_executed_tool_calls with
      | None -> false
      | Some calls ->
          List.exists
            (fun call -> metadata_is_some call.etc_tool_result_metadata)
            calls)

(* Marks larger raw results with the full request's overage,
   preserving existing markers. *)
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

(* Reduces optional results to resource evidence: calls
   without a resource-access field have their value cleared
   (the host binding survives). *)
let retain_tool_resource_access passthrough =
  match passthrough.pt_executed_tool_calls with
  | None -> passthrough
  | Some calls ->
      { passthrough with
        pt_executed_tool_calls =
          Some
            (List.map
               (fun call ->
                 let metadata, retained =
                   metadata_retain_resource_access
                     call.etc_tool_result_metadata
                 in
                 let metadata =
                   if retained then metadata
                   else metadata_clear_value call.etc_tool_result_metadata
                 in
                 { call with etc_tool_result_metadata = metadata })
               calls) }

(* Preserves complete resource evidence per call, marking
   other large results with the request overage. *)
let retain_tool_resource_access_or_omit_metadata passthrough overage_bytes =
  match passthrough.pt_executed_tool_calls with
  | None -> passthrough
  | Some calls ->
      { passthrough with
        pt_executed_tool_calls =
          Some
            (List.map
               (fun call ->
                 let metadata, retained =
                   metadata_retain_resource_access
                     call.etc_tool_result_metadata
                 in
                 let metadata =
                   if retained then metadata
                   else
                     fst
                       (metadata_omit_if_smaller
                          call.etc_tool_result_metadata
                          (serialized_json_bytes
                             (metadata_to_json
                                call.etc_tool_result_metadata))
                          overage_bytes)
                 in
                 { call with etc_tool_result_metadata = metadata })
               calls) }

(* bound_executed_tool_calls_for_message (executed_tool_calls.rs
   verbatim order): shed generic result metadata largest-first
   (resource evidence retained, then tiny values/markers
   removed whole), then sources, then argument truncation,
   then remaining metadata (markers first), then omission
   markers, then distribute the remaining budget across items
   with per-item omission markers. Ordinary output and
   unrelated item metadata are never changed. *)
let bound_executed_tool_calls_for_message items max_metadata_bytes =
  let items = Array.of_list items in
  let total_bytes () = metadata_bytes (Array.to_list items) in
  let update_call item_index call_index f =
    match items.(item_index) with
    | Some passthrough -> (
        match passthrough.pt_executed_tool_calls with
        | Some calls ->
            items.(item_index) <-
              Some
                { passthrough with
                  pt_executed_tool_calls =
                    Some
                      (List.mapi
                         (fun index call ->
                           if index = call_index then f call else call)
                         calls) }
        | None -> ())
    | None -> ()
  in
  let call_at item_index call_index =
    match items.(item_index) with
    | Some passthrough -> (
        match passthrough.pt_executed_tool_calls with
        | Some calls -> List.nth_opt calls call_index
        | None -> None)
    | None -> None
  in
  (* (bytes, item, call) for metadata carrying a value,
     largest first, ties by item then call order. *)
  let result_metadata_by_size () =
    let entries = ref [] in
    Array.iteri
      (fun item_index item ->
        match item with
        | Some passthrough -> (
            match passthrough.pt_executed_tool_calls with
            | Some calls ->
                List.iteri
                  (fun call_index call ->
                    if metadata_is_some call.etc_tool_result_metadata then
                      entries :=
                        ( serialized_json_bytes
                            (metadata_to_json
                               call.etc_tool_result_metadata),
                          item_index, call_index )
                        :: !entries)
                  calls
            | None -> ())
        | None -> ())
      items;
    List.sort
      (fun (bytes_a, item_a, call_a) (bytes_b, item_b, call_b) ->
        compare (-bytes_a, item_a, call_a) (-bytes_b, item_b, call_b))
      !entries
  in
  let shed_generic_result_metadata total_metadata_bytes =
    let total = ref total_metadata_bytes in
    let entries =
      List.map
        (fun (bytes, item_index, call_index) ->
          (ref bytes, item_index, call_index))
        (result_metadata_by_size ())
    in
    List.iter
      (fun (bytes, item_index, call_index) ->
        if !total > max_metadata_bytes then
          match call_at item_index call_index with
          | None -> ()
          | Some call ->
              let metadata, retained =
                metadata_retain_resource_access
                  call.etc_tool_result_metadata
              in
              if retained then begin
                update_call item_index call_index (fun call ->
                    { call with etc_tool_result_metadata = metadata });
                let retained_bytes =
                  serialized_json_bytes (metadata_to_json metadata)
                in
                total := max 0 (!total - max 0 (!bytes - retained_bytes));
                bytes := retained_bytes
              end
              else begin
                let metadata, retained_bytes =
                  metadata_omit_if_smaller call.etc_tool_result_metadata
                    !bytes (!total - max_metadata_bytes)
                in
                update_call item_index call_index (fun call ->
                    { call with etc_tool_result_metadata = metadata });
                total := max 0 (!total - (!bytes - retained_bytes));
                bytes := retained_bytes
              end)
      entries;
    (* Tiny generic values and markers can be cheaper than a
       new marker; remove their complete fields before
       sacrificing resource evidence. *)
    List.iter
      (fun (bytes, item_index, call_index) ->
        if !total > max_metadata_bytes then
          match call_at item_index call_index with
          | None -> ()
          | Some call ->
              let _, retained =
                metadata_retain_resource_access
                  call.etc_tool_result_metadata
              in
              if not retained then begin
                update_call item_index call_index (fun call ->
                    { call with
                      etc_tool_result_metadata =
                        metadata_clear_value call.etc_tool_result_metadata });
                total :=
                  max 0
                    (!total
                    - (!bytes + String.length ",\"tool_result_metadata\":"));
                bytes := 0
              end)
      entries;
    !total
  in
  let shed_remaining_result_metadata total_metadata_bytes =
    let total = ref total_metadata_bytes in
    let entries =
      List.map
        (fun (bytes, item_index, call_index) ->
          (ref bytes, item_index, call_index))
        (result_metadata_by_size ())
    in
    List.iter
      (fun (bytes, item_index, call_index) ->
        if !total > max_metadata_bytes then
          match call_at item_index call_index with
          | None -> ()
          | Some call ->
              let metadata, retained_bytes =
                metadata_omit_if_smaller call.etc_tool_result_metadata
                  !bytes (!total - max_metadata_bytes)
              in
              update_call item_index call_index (fun call ->
                  { call with etc_tool_result_metadata = metadata });
              total := max 0 (!total - (!bytes - retained_bytes));
              bytes := retained_bytes)
      entries;
    (* Markers are removed before smaller provider metadata. *)
    let entries =
      List.sort
        (fun (bytes_a, item_a, call_a) (bytes_b, item_b, call_b) ->
          let marker item_index call_index =
            match call_at item_index call_index with
            | Some call ->
                is_omitted_due_to_size_limit call.etc_tool_result_metadata
            | None -> false
          in
          compare
            (not (marker item_a call_a), - !bytes_a, item_a, call_a)
            (not (marker item_b call_b), - !bytes_b, item_b, call_b))
        entries
    in
    List.iter
      (fun (bytes, item_index, call_index) ->
        if !total > max_metadata_bytes then
          match call_at item_index call_index with
          | Some call
            when metadata_is_some call.etc_tool_result_metadata ->
              update_call item_index call_index (fun call ->
                  { call with
                    etc_tool_result_metadata =
                      metadata_clear_value call.etc_tool_result_metadata });
              total :=
                max 0
                  (!total
                  - (!bytes + String.length ",\"tool_result_metadata\":"))
          | _ -> ())
      entries
  in
  let shed_result_sources () =
    let overage = ref (max 0 (total_bytes () - max_metadata_bytes)) in
    Array.iteri
      (fun item_index item ->
        match item with
        | Some passthrough -> (
            match passthrough.pt_executed_tool_calls with
            | Some calls ->
                List.iteri
                  (fun call_index call ->
                    if !overage > 0 then
                      match call.etc_tool_result_sources with
                      | Some sources ->
                          let bytes =
                            serialized_json_bytes
                              (J.Array
                                 (List.map tool_result_source_to_json
                                    sources))
                          in
                          overage :=
                            max 0
                              (!overage
                              - (bytes
                                + String.length
                                    ",\"tool_result_sources\":"));
                          update_call item_index call_index (fun call ->
                              { call with etc_tool_result_sources = None })
                      | None -> ())
                  calls
            | None -> ())
        | None -> ())
      items;
    !overage
  in
  let truncate_call_arguments_to_fit overage_bytes =
    let overage = ref overage_bytes in
    Array.iteri
      (fun item_index item ->
        match item with
        | Some passthrough -> (
            match passthrough.pt_executed_tool_calls with
            | Some calls ->
                List.iteri
                  (fun call_index call ->
                    if !overage > 0 && call_truncation call = None then begin
                      let original_bytes =
                        serialized_json_bytes
                          (arguments_to_json call.etc_arguments)
                      in
                      let truncated =
                        set_truncation call original_bytes
                          (max 0 (original_bytes - !overage))
                          None
                      in
                      let truncated_bytes =
                        serialized_json_bytes
                          (arguments_to_json truncated.etc_arguments)
                      in
                      if truncated_bytes < original_bytes then begin
                        update_call item_index call_index (fun _ ->
                            truncated);
                        overage :=
                          max 0
                            (!overage - (original_bytes - truncated_bytes))
                      end
                    end)
                  calls
            | None -> ())
        | None -> ())
      items
  in
  (* Replaces an over-budget output's calls with its own
     omission marker, truncating the retained name on a UTF-8
     boundary when the marker alone cannot fit. *)
  let bound_with_budget item_index budget =
    match items.(item_index) with
    | None -> ()
    | Some passthrough -> (
        let max_call_bytes =
          max 0
            (budget - executed_tool_call_metadata_field_bytes passthrough)
        in
        match passthrough.pt_executed_tool_calls with
        | None | Some [] ->
            items.(item_index) <- clear_executed_tool_calls passthrough
        | Some (first :: _ as calls) ->
            let represented_calls =
              List.fold_left
                (fun count call ->
                  count + 1
                  + Option.value
                      (Option.bind (call_truncation call) (fun truncation ->
                           truncation.ect_omitted_calls))
                      ~default:0)
                0 calls
            in
            let original_bytes =
              match call_truncation first with
              | Some truncation -> truncation.ect_original_bytes
              | None ->
                  serialized_json_bytes (arguments_to_json first.etc_arguments)
            in
            let original_name_bytes =
              Option.bind (call_truncation first) (fun truncation ->
                  truncation.ect_original_name_bytes)
            in
            let omitted_calls =
              if represented_calls > 1 then Some (represented_calls - 1)
              else None
            in
            let call =
              set_truncation_with_name first original_bytes max_call_bytes
                omitted_calls original_name_bytes
            in
            let serialized_calls call =
              serialized_json_bytes (J.Array [ executed_tool_call_to_json call ])
            in
            let call =
              if serialized_calls call > max_call_bytes then begin
                let call =
                  set_truncation_with_name call original_bytes max_call_bytes
                    omitted_calls
                    (Some
                       (Option.value original_name_bytes
                          ~default:(String.length call.etc_name)))
                in
                let excess = max 0 (serialized_calls call - max_call_bytes) in
                let keep = max 0 (String.length call.etc_name - excess) in
                let rec floor_boundary index =
                  if index <= 0 then 0
                  else if
                    index < String.length call.etc_name
                    && Char.code call.etc_name.[index] >= 0x80
                    && Char.code call.etc_name.[index] < 0xc0
                  then floor_boundary (index - 1)
                  else index
                in
                { call with
                  etc_name =
                    String.sub call.etc_name 0 (floor_boundary keep) }
              end
              else call
            in
            if serialized_calls call > max_call_bytes then
              items.(item_index) <- clear_executed_tool_calls passthrough
            else
              items.(item_index) <-
                Some { passthrough with pt_executed_tool_calls = Some [ call ] })
  in
  let clear_damaged_cell_completeness damaged_cells =
    Array.iteri
      (fun item_index item ->
        match item with
        | Some passthrough
          when (match passthrough.pt_cell_id with
                | Some cell -> List.mem cell damaged_cells
                | None -> false) ->
            items.(item_index) <-
              Some (clear_tool_calls_complete passthrough)
        | _ -> ())
      items
  in
  let distribute_remaining_budget () =
    let damaged_cells = ref [] in
    let remaining_items =
      ref
        (Array.fold_left
           (fun count item ->
             if executed_tool_call_metadata_bytes item > 0 then count + 1
             else count)
           0 items)
    in
    let remaining_bytes = ref max_metadata_bytes in
    Array.iteri
      (fun item_index item ->
        let item_bytes = executed_tool_call_metadata_bytes item in
        if item_bytes > 0 then begin
          let item_budget = !remaining_bytes / !remaining_items in
          if item_bytes > item_budget then begin
            let cell_id =
              match item with
              | Some passthrough -> passthrough.pt_cell_id
              | None -> None
            in
            bound_with_budget item_index item_budget;
            let inventory_lost =
              match items.(item_index) with
              | None -> true
              | Some passthrough -> (
                  match passthrough.pt_executed_tool_calls with
                  | None -> true
                  | Some calls ->
                      not (List.for_all has_complete_inventory calls))
            in
            if inventory_lost then begin
              (match items.(item_index) with
               | Some passthrough ->
                   items.(item_index) <-
                     Some (clear_tool_calls_complete passthrough)
               | None -> ());
              match cell_id with
              | Some cell -> damaged_cells := cell :: !damaged_cells
              | None -> ()
            end
          end;
          remaining_bytes :=
            max 0
              (!remaining_bytes
              - executed_tool_call_metadata_bytes items.(item_index));
          remaining_items := !remaining_items - 1
        end)
      items;
    clear_damaged_cell_completeness !damaged_cells
  in
  let total_metadata_bytes = total_bytes () in
  if total_metadata_bytes > max_metadata_bytes then begin
    let remaining_bytes = shed_generic_result_metadata total_metadata_bytes in
    let remaining_bytes =
      if total_bytes () > max_metadata_bytes then begin
        let overage_bytes = shed_result_sources () in
        if overage_bytes > 0 then truncate_call_arguments_to_fit overage_bytes;
        total_bytes ()
      end
      else remaining_bytes
    in
    shed_remaining_result_metadata remaining_bytes;
    if total_bytes () > max_metadata_bytes then begin
      (* Omission markers are optional too; keep the original
         call budget if they cannot fit. *)
      Array.iteri
        (fun item_index item ->
          match item with
          | Some passthrough ->
              items.(item_index) <-
                Some (clear_tool_result_metadata passthrough)
          | None -> ())
        items;
      if total_bytes () > max_metadata_bytes then distribute_remaining_budget ()
    end
  end;
  Array.to_list items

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
(* Strict serde form (unit-test round 4): McpContent is a
   tagged derive enum and McpMedia a derive struct, so a
   duplicated known field, both mime spellings at once
   (alias of one field), or a present wrong-typed mime
   fails the block decode and convert_mcp_content_to_items
   degrades it to inert JSON text, never a media item. *)
let mcp_block_duplicate block names =
  match block with
  | J.Object fields ->
      List.exists
        (fun name ->
          List.length (List.filter (fun (k, _) -> k = name) fields) > 1)
        names
  | _ -> false

let mcp_media_mime block =
  match (J.find "mimeType" block, J.find "mime_type" block) with
  | Some _, Some _ -> Error "duplicate field `mime_type`"
  | (None | Some J.Null), (None | Some J.Null) -> Ok None
  | Some (J.String mime), _ | _, Some (J.String mime) -> Ok (Some mime)
  | Some _, _ | _, Some _ ->
      Error "invalid type for `mimeType`, expected a string"

(* ResourceLink flattens mcp::Resource and Resource carries
   an untagged ResourceContent (unit-test round 10): both
   arms validate their interiors instead of projecting any
   forged block as a valid resource.  Resource: name/uri
   required Strings, description/mimeType/title Option
   String, size Option<i64>, icons Option<Vec<Value>>,
   annotations/_meta opaque Values, duplicated known fields
   error.  ResourceContent: Text{uri, mimeType?, text,
   _meta?} tried before Blob{uri, mimeType?, blob, _meta?},
   so a block carrying both text and blob is Text. *)
let mcp_opt_string_ok block name =
  match J.find name block with
  | None | Some J.Null | Some (J.String _) -> true
  | Some _ -> false

let mcp_resource_link_valid block =
  let known =
    [ "annotations"; "description"; "mimeType"; "name"; "size"; "title";
      "uri"; "icons"; "_meta" ]
  in
  (not (mcp_block_duplicate block known))
  && (match J.find "name" block with Some (J.String _) -> true | _ -> false)
  && (match J.find "uri" block with Some (J.String _) -> true | _ -> false)
  && mcp_opt_string_ok block "description"
  && mcp_opt_string_ok block "mimeType"
  && mcp_opt_string_ok block "title"
  && (match J.find "size" block with
      | None | Some J.Null -> true
      | Some v -> (
          match J.as_int64 v with
          | Some _ -> (
              match v with
              | J.Number text ->
                  not
                    (String.contains text '.' || String.contains text 'e'
                    || String.contains text 'E')
              | _ -> false)
          | None -> false))
  && (match J.find "icons" block with
      | None | Some J.Null | Some (J.Array _) -> true
      | Some _ -> false)

let mcp_resource_content_valid block =
  match J.find "resource" block with
  | Some (J.Object _ as resource) ->
      let arm payload =
        (match J.find "uri" resource with
         | Some (J.String _) -> true
         | _ -> false)
        && mcp_opt_string_ok resource "mimeType"
        && (match J.find payload resource with
            | Some (J.String _) -> true
            | _ -> false)
      in
      arm "text" || arm "blob"
  | _ -> false

let from_content_block block =
  let meta = J.find "_meta" block in
  let meta_bool key =
    match meta with
    | Some m -> J.find key m = Some (J.Bool true)
    | None -> false
  in
  if mcp_block_duplicate block [ "type" ] then
    Error "duplicate field `type`"
  else
  match J.opt_string block "type" with
  | Some "text" -> (
      if mcp_block_duplicate block [ "text" ] then
        Error "duplicate field `text`"
      else
      match J.opt_string block "text" with
      | Some text ->
          Ok
            (if meta_bool "codex/encryptedContent" then
               Mcp_encrypted_text text
             else Mcp_text text)
      | None -> Error "missing text")
  | Some "image" -> (
      if mcp_block_duplicate block [ "data"; "mimeType"; "mime_type" ]
      then Error "duplicate field in image block"
      else
      match (J.opt_string block "data", mcp_media_mime block) with
      | _, Error e -> Error e
      | Some data, Ok mime ->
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
      | None, Ok _ -> Error "missing data")
  | Some "audio" -> (
      if mcp_block_duplicate block [ "data"; "mimeType"; "mime_type" ]
      then Error "duplicate field in audio block"
      else
      match (J.opt_string block "data", mcp_media_mime block) with
      | _, Error e -> Error e
      | Some data, Ok mime ->
          Ok (Mcp_audio (mcp_media_data_url data mime))
      | None, Ok _ -> Error "missing data")
  | Some "resource_link" ->
      if mcp_resource_link_valid block then Ok (Mcp_text (J.to_string block))
      else Error "invalid resource_link block"
  | Some "resource" ->
      if mcp_resource_content_valid block then
        Ok (Mcp_text (J.to_string block))
      else Error "invalid resource block"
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
