(* Completeness deepening round 12 (2026-12-24), protocol line:
   rollout/src/model_context.rs transcribed 1:1. Completion events
   may omit command output, MCP arguments and MCP results for
   model reconstruction; the large-record fast path
   (project_mcp_completion) skips schema validation of the omitted
   fields, exactly as upstream, including the escaped-key guard.
   ococ overlap registered only: ococ has no codex rollout model
   context; nothing reused. *)

module J = Codex_json
module Proto = Codex_protocol_types
module Items = Codex_items
module Rollout = Codex_rollout

(* ModelContextScan: bounded suffix selection. *)
type model_context_scan_progress = Continue | Complete

type model_context_scan = {
  mutable items_newest_first : Rollout.rollout_item list;
  mutable requires_full_replay : bool;
}

let model_context_scan_new () =
  { items_newest_first = []; requires_full_replay = false }

let model_context_scan_push scan item =
  let progress =
    if scan.requires_full_replay then Continue
    else
      match item with
      | Rollout.Item_compacted compacted
        when compacted.replacement_history <> None
             && compacted.window_number <> None ->
          Complete
      | Rollout.Item_compacted _ ->
          (* This compaction cannot be reconstructed from a bounded
             suffix; do not stop at an older compaction. *)
          scan.requires_full_replay <- true;
          Continue
      | _ -> Continue
  in
  scan.items_newest_first <- item :: scan.items_newest_first;
  progress

let model_context_scan_finish scan = List.rev scan.items_newest_first

let contains haystack needle =
  let n = String.length haystack and m = String.length needle in
  let rec go i =
    i + m <= n && (String.sub haystack i m = needle || go (i + 1))
  in
  m = 0 || go 0

let set_field json key value =
  match json with
  | J.Object fields ->
      J.Object
        ((key, value) :: List.filter (fun (k, _) -> k <> key) fields)
  | _ -> J.Object [ (key, value) ]

let remove_field json key =
  match json with
  | J.Object fields ->
      J.Object (List.filter (fun (k, _) -> k <> key) fields)
  | _ -> json

(* project_mcp_completion: only large non-widget MCP completions.
   The typed Record/Event/Call decode requires payload.item with a
   present arguments field (IgnoredAny) and tolerates a missing
   result; any decode failure declines the fast path. *)
let project_mcp_completion json =
  if
    String.length json < 4096
    || not (contains json "\"McpToolCall\"")
    || contains json "\"mcpAppResourceUri\""
  then None
  else
    match J.of_string_result json with
    | Error _ -> None
    | Ok record -> (
        match J.find "payload" record with
        | Some (J.Object _ as event) -> (
            match J.find "item" event with
            | Some (J.Object _ as call)
              when J.find "arguments" call <> None ->
                if
                  J.opt_string record "type" <> Some "event_msg"
                  || J.opt_string event "type" <> Some "item_completed"
                  || J.opt_string call "type" <> Some "McpToolCall"
                  (* Escaped JSON keys can bypass the literal check. *)
                  || J.find "mcpAppResourceUri" call <> None
                then None
                else
                  let call =
                    call |> fun c -> set_field c "arguments" J.Null
                    |> fun c -> remove_field c "result"
                  in
                  let event = set_field event "item" call in
                  Some (set_field record "payload" event)
            | _ -> None)
        | _ -> None)

(* project_for_model_context on the typed item. *)
let project_for_model_context item =
  match item with
  | Rollout.Item_event_msg ({ event = Proto.ItemCompleted_event e; _ } as msg)
    -> (
      let projected_item =
        match e.item with
        | Items.Item_command_execution cmd ->
            Items.Item_command_execution
              { cmd with cei_aggregated_output = None }
        | Items.Item_mcp_tool_call call ->
            (* Resource origins compare the requested account with
               the resolved link_id. *)
            let arguments =
              match
                ( call.mtci_mcp_app_resource_uri,
                  J.opt_string call.mtci_arguments "link_id" )
              with
              | Some _, Some requested ->
                  J.obj [ ("link_id", J.some (J.String requested)) ]
              | _ -> J.Null
            in
            Items.Item_mcp_tool_call
              { call with mtci_result = None; mtci_arguments = arguments }
        | other -> other
      in
      Rollout.Item_event_msg
        {
          msg with
          event =
            Proto.ItemCompleted_event { e with item = projected_item };
        })
  | other -> other

(* The typed McpToolCallItem decode requires arguments; the lenient
   wire decoder defaults it to Null, so the strictness upstream
   serde enforces is checked here on the record shape. *)
let validate_mcp_completion_arguments record =
  match J.find "payload" record with
  | Some event
    when J.opt_string record "type" = Some "event_msg"
         && J.opt_string event "type" = Some "item_completed" -> (
      match J.find "item" event with
      | Some call
        when J.opt_string call "type" = Some "McpToolCall"
             && J.find "arguments" call = None ->
          Error "missing field `arguments`"
      | _ -> Ok ())
  | _ -> Ok ()

let parse_model_context_item json =
  let decoded =
    match project_mcp_completion json with
    | Some value -> Rollout.rollout_item_of_json value
    | None -> (
        match J.of_string_result json with
        | Ok record -> (
            match validate_mcp_completion_arguments record with
            | Error e -> Error e
            | Ok () -> Rollout.rollout_item_of_json record)
        | Error e -> Error e)
  in
  Result.map project_for_model_context decoded

let is_valid_utf8 s =
  (* Codex_json.utf8_lossy is the identity exactly on valid UTF-8
     without a literal U+FFFD ambiguity: a valid string containing
     U+FFFD also round-trips, an invalid one gains replacements
     and cannot reproduce the original bytes. *)
  J.utf8_lossy s = s

(* parse_model_context_line: decode the persisted envelope,
   including image references, even when projecting a tool call. *)
let parse_model_context_line bytes =
  let projected =
    if is_valid_utf8 bytes then project_mcp_completion bytes else None
  in
  let decoded =
    match projected with
    | Some value -> Rollout.decode_rollout_line value
    | None -> (
        match J.of_string_result bytes with
        | Ok record -> (
            match validate_mcp_completion_arguments record with
            | Error e -> Error e
            | Ok () -> Rollout.decode_rollout_line record)
        | Error e -> Error e)
  in
  Result.map
    (fun (line : Rollout.rollout_line) ->
      project_for_model_context line.item)
    decoded
