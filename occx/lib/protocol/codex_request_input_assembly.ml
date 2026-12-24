(* Request input assembly supply (T2 protocol, differential
   fix round 10). Pass 10 mock exec: request input is 4 =
   oracle 4, but every occx message item lacks the [id]
   oracle carries (msg_<uuidv7> on developer/user items);
   the rollout items gained ids in fix round 7, the
   provider request path did not. Protocol owns the
   ResponseItem message shape, so the id stamping lives
   here as a one-call entry over the assembled input JSON:
   message items without an id gain msg_<uuidv7> (the
   models.rs message id form), supplied ids and non-message
   items pass through unchanged, order is preserved.
   Provider/root supplies only the assembled input list.

   Reuse: Codex_json value shape (ococ lib/json.ml shape,
   copy-style) and Codex_ids uuidv7 minting, both already
   in this library; no ococ library dependency. *)

module J = Codex_json

(* models.rs ResponseItem::id_prefix (fix round 12):
   every id-carrying variant, not only messages, so a
   replayed function_call / reasoning / output item in
   the request input gains its fc_/rs_/fco_ id exactly
   as upstream allocation does; configuration_update,
   compaction_trigger and unknown types carry no id. *)
let request_item_id_prefix = function
  | "additional_tools" -> Some "at"
  | "message" -> Some "msg"
  | "agent_message" -> Some "amsg"
  | "reasoning" -> Some "rs"
  | "local_shell_call" -> Some "lsh"
  | "function_call" -> Some "fc"
  | "tool_search_call" -> Some "tsc"
  | "function_call_output" -> Some "fco"
  | "custom_tool_call" -> Some "ctc"
  | "custom_tool_call_output" -> Some "ctco"
  | "tool_search_output" -> Some "tso"
  | "web_search_call" -> Some "ws"
  | "image_generation_call" -> Some "ig"
  | "compaction" | "context_compaction" -> Some "cmp"
  | _ -> None

(* assign_missing_item_id (core session/mod.rs): an id that
   is absent, null or empty is (re)allocated; a non-empty
   supplied id is preserved (fix round 15: null/empty ids
   from root JSON previously passed through unstamped). *)
let stamp_request_input_ids_entry input =
  List.map
    (fun item ->
      match item with
      | J.Object fields
        when (match J.find "id" item with
              | None | Some J.Null | Some (J.String "") -> true
              | Some _ -> false) -> (
          match
            Option.bind (J.opt_string item "type")
              request_item_id_prefix
          with
          | None -> item
          | Some prefix ->
              (* upstream field order: type, id, ... *)
              let id =
                ( "id",
                  J.String (prefix ^ "_" ^ Codex_ids.new_uuid_v7 ()) )
              in
              if List.mem_assoc "id" fields then
                J.Object
                  (List.map
                     (fun (key, value) ->
                       if key = "id" then id else (key, value))
                     fields)
              else
                let rec insert = function
                  | [] -> [ id ]
                  | ("type", _) as field :: rest ->
                      field :: id :: rest
                  | field :: rest -> field :: insert rest
                in
                J.Object (insert fields))
      | other -> other)
    input

(* Request tools assembly supply (fix round 11, #39/#42/
   #58): pass 11 request tools are 6 vs oracle 9 flattened,
   request_user_input absent although the exact spec was
   supplied in fix round 9. Provider/root now makes one
   call over its assembled tools list: when the
   experimental request-user-input tool is enabled and no
   flat function or message_user namespace entry already
   carries it, the source-shaped namespace spec (drift
   #353 vs oracle's flat form) is appended in core-utility
   registration position (spec_plan.rs add_core_utility_
   tools, after plan/wait tools); an existing entry is
   never duplicated or rewritten, and disabled mode leaves
   the list untouched. Description/mode text stays
   provider-owned via Codex_request_user_input_tool_spec. *)
let tool_carries_request_user_input tool =
  match J.opt_string tool "type" with
  | Some "function" ->
      J.opt_string tool "name"
      = Some Codex_request_user_input_tool_spec.request_user_input_tool_name
  | Some "namespace" ->
      J.opt_string tool "name"
      = Some Codex_request_user_input_tool_spec.message_user_namespace
      && List.exists
           (fun inner ->
             J.opt_string inner "name"
             = Some
                 Codex_request_user_input_tool_spec
                 .request_user_input_tool_name)
           (J.array_or tool "tools")
  | _ -> false

let assemble_request_tools_entry ~enabled ~description tools =
  if
    (not enabled)
    || List.exists tool_carries_request_user_input tools
  then tools
  else
    tools
    @ [ Codex_request_user_input_tool_spec
        .request_user_input_tool_spec_entry ~description ]

(* Flattened tool names in request order (namespace tools
   as namespace.name), the shape pass probes compare
   against oracle's flattened count. *)
let request_tool_names_entry tools =
  List.concat_map
    (fun tool ->
      match J.opt_string tool "type" with
      | Some "namespace" ->
          let namespace =
            Option.value (J.opt_string tool "name") ~default:""
          in
          List.filter_map
            (fun inner ->
              Option.map
                (fun name -> namespace ^ "." ^ name)
                (J.opt_string inner "name"))
            (J.array_or tool "tools")
      | _ -> (
          match J.opt_string tool "name" with
          | Some name -> [ name ]
          | None -> (
              match J.opt_string tool "type" with
              | Some kind -> [ kind ]
              | None -> [])))
    tools

(* One-call request assembly: stamped input + assembled
   tools, so provider/root cannot wire one half and miss
   the other (the pass 9-11 pattern). *)
let assemble_request_entry ~input ~tools ~request_user_input_enabled
    ~request_user_input_description =
  ( stamp_request_input_ids_entry input,
    assemble_request_tools_entry
      ~enabled:request_user_input_enabled
      ~description:request_user_input_description tools )
