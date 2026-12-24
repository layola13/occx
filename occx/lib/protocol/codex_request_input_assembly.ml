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
