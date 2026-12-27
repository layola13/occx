(* Unit-test round 34 (appserver line, closing round H):
   thread/delete savedSideChatIds strict-decode + verified
   side-chat guard value arms, semantic 1:1 from upstream
   app-server-protocol/src/protocol/v2/thread.rs
   (ThreadDeleteParams { threadId: String,
   savedSideChatIds: Option<Vec<String>> } with
   #[experimental("thread/delete.savedSideChatIds")], no
   deny_unknown_fields) and app-server/src/
   request_processors/thread_delete.rs
   thread_delete_response: parse the root ThreadId first
   ("invalid thread id: {err}"), then for each saved side
   chat id in order parse it ("invalid saved side chat
   id: {err}"), read it including archived
   (ThreadNotFound maps to "thread not found: {id}"), and
   verify attached_to_thread_id = root AND forked_from_id
   = root AND thread_source = Feature("tui_side_chat"),
   else reject "Thread {child} is an attachment outside
   the TUI sidebar for {root}. Remove it before deleting
   the conversation."  Only after every child verifies
   does root validation run (ephemeral root rejects
   "thread is not persisted and cannot be deleted: {id}";
   a missing root with verified descendants still
   deletes, the failed-batch retry arm), then children
   delete before the root and thread/deleted
   notifications follow the response in that order.
   Duplicate child ids verify twice but enter the delete
   set once (contains check).  Absent/null/empty
   savedSideChatIds is the plain root delete; the
   experimental gate fires on any present non-null value
   (including []) without experimentalApi.

   Serde derive arms: unknown fields ignored, absent /
   null savedSideChatIds is None, present-field type
   errors surface before missing-field errors, duplicate
   object keys keep the last value (params buffer as a
   JSON Value first, round 17), and the struct also
   decodes from the seq form [threadId,
   savedSideChatIds] positionally (too few elements is
   "invalid length N, expected struct ThreadDeleteParams
   with 2 elements", the Option does not fill a short
   seq, extra trailing elements are ignored).

   What the probes found (fail-open on a destructive
   arm): production validated only the *type* of
   savedSideChatIds and then ignored its value, so an
   invalid, nonexistent or unrelated saved side chat id
   still deleted the root (upstream rejects before any
   deletion), a verified side chat was never deleted
   with its root (and the fork-reference guard blocked
   the root instead), seq-form params were rejected by
   the object-only lifecycle decode, and the store kept
   no attached/thread-source provenance for a fork to
   verify against (thread_json echoed both as null).
   This module is the shared decode + verification
   decision surface the delete handler now calls; the
   store records attached_to_thread_id / thread_source
   from thread/fork attachToSource + threadSource and
   persists them as session_meta attached_thread /
   thread_source.

   Lion four-class: pure semantic = decode + verify
   decisions below; mock IO = in-process dispatch probes
   in codex_selftest.ml (rejected arms delete nothing,
   verified/archived/duplicate children delete with the
   root, guard order, experimental gate); blocked = the
   14 native census arms (13 windows / 1 macOS,
   re-audited per arm this round, none fake-converted);
   implementation detail = none beyond pinned wording.
   ococ overlap: none (no app-server thread/delete
   surface); registered only.  Spawn-subtree expansion
   of the delete set and the missing-root retry with a
   surviving verified child stay registered behind
   these decisions (the handler admits the retry shape;
   no in-process fixture can remove only the root). *)

module J = Codex_json
module Thread_id =
  Codex_appserver_unit_thread_id_parse_normalize_semantics

let blocked_count = 14
let blocked_windows_count = 13
let blocked_macos_count = 1
let blocked_converted_this_round = 0

let transcribed_modules =
  [
    "app-server-protocol/src/protocol/v2/thread.rs";
    "app-server/src/request_processors/thread_delete.rs";
  ]

let side_chat_source = "tui_side_chat"

type decoded = {
  thread_id : string;
  saved_side_chat_ids : string list option;
}

(* serde::de::Unexpected wording, as in codex_params. *)
let unexpected = function
  | J.Null -> "unit value"
  | J.Bool b -> Printf.sprintf "boolean `%b`" b
  | J.Number text ->
      if
        String.contains text '.' || String.contains text 'e'
        || String.contains text 'E'
      then Printf.sprintf "floating point `%s`" text
      else Printf.sprintf "integer `%s`" text
  | J.String s -> Printf.sprintf "string \"%s\"" s
  | J.Array _ -> "sequence"
  | J.Object _ -> "map"

let invalid_type json expected =
  Printf.sprintf "invalid type: %s, expected %s" (unexpected json)
    expected

let ( let* ) result f =
  match result with Ok value -> f value | Error _ as error -> error

let string_value = function
  | J.String value -> Ok value
  | json -> Error (invalid_type json "a string")

(* Option<Vec<String>>: null is None; a non-sequence or a
   non-string element rejects at decode. *)
let saved_ids_value = function
  | J.Null -> Ok None
  | J.Array items ->
      let rec go acc = function
        | [] -> Ok (Some (List.rev acc))
        | item :: rest ->
            let* value = string_value item in
            go (value :: acc) rest
      in
      go [] items
  | json -> Error (invalid_type json "a sequence")

(* Duplicate object keys keep the last value through the
   Value buffer (round 17); J.find is first-wins, so scan
   from the tail. *)
let find_last name = function
  | J.Object fields ->
      List.find_map
        (fun (key, value) ->
          if String.equal key name then Some value else None)
        (List.rev fields)
  | _ -> None

(* Map form: present-field type errors in declaration
   order, missing required fields only after every type
   check, as serde does. *)
let decode_map params =
  let thread_id =
    match find_last "threadId" params with
    | None -> Ok None
    | Some json ->
        let* value = string_value json in
        Ok (Some value)
  in
  let* thread_id = thread_id in
  let* saved_side_chat_ids =
    match find_last "savedSideChatIds" params with
    | None -> Ok None
    | Some json -> saved_ids_value json
  in
  match thread_id with
  | None -> Error "missing field `threadId`"
  | Some thread_id -> Ok { thread_id; saved_side_chat_ids }

let decode = function
  | None ->
      Error
        "invalid type: unit value, expected struct \
         ThreadDeleteParams"
  | Some (J.Object _ as params) -> decode_map params
  | Some (J.Array items) -> (
      match items with
      | thread_id :: saved :: _extra ->
          let* thread_id = string_value thread_id in
          let* saved_side_chat_ids = saved_ids_value saved in
          Ok { thread_id; saved_side_chat_ids }
      | short ->
          Error
            (Printf.sprintf
               "invalid length %d, expected struct \
                ThreadDeleteParams with 2 elements"
               (List.length short)))
  | Some json ->
      Error (invalid_type json "struct ThreadDeleteParams")

(* Root parse: upstream prints "invalid thread id: {err}";
   the shared parser already carries that prefix.  Child
   parse prints "invalid saved side chat id: {err}" with
   the bare uuid error, so strip the shared prefix. *)
let root_id_of decoded = Thread_id.parse_thread_id decoded.thread_id

let child_id_of raw =
  match Thread_id.parse_thread_id raw with
  | Ok _ as ok -> ok
  | Error message ->
      let prefix = "invalid thread id: " in
      let bare =
        if
          String.length message > String.length prefix
          && String.sub message 0 (String.length prefix) = prefix
        then
          String.sub message (String.length prefix)
            (String.length message - String.length prefix)
        else message
      in
      Error ("invalid saved side chat id: " ^ bare)

(* Verification decision for one read child record:
   attached AND forked from the root AND the TUI
   side-chat thread source; anything else is the sidebar
   rejection, printed with the parsed child/root ids. *)
let verify_child ~root_id ~child_id ~attached_to_thread_id
    ~forked_from_id ~thread_source =
  if
    attached_to_thread_id = Some root_id
    && forked_from_id = Some root_id
    && thread_source = Some side_chat_source
  then Ok ()
  else
    Error
      (Printf.sprintf
         "Thread %s is an attachment outside the TUI sidebar \
          for %s. Remove it before deleting the conversation."
         child_id root_id)

let child_not_found child_id =
  Printf.sprintf "thread not found: %s" child_id
