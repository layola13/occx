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

let stamp_request_input_ids_entry input =
  List.map
    (fun item ->
      match item with
      | J.Object fields
        when J.opt_string item "type" = Some "message"
             && J.find "id" item = None ->
          (* upstream field order: type, id, role, content *)
          let rec insert = function
            | [] ->
                [ ("id", J.String ("msg_" ^ Codex_ids.new_uuid_v7 ())) ]
            | ("type", _) as field :: rest ->
                field
                :: ("id", J.String ("msg_" ^ Codex_ids.new_uuid_v7 ()))
                :: rest
            | field :: rest -> field :: insert rest
          in
          J.Object (insert fields)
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
