(* Unit-test transcription round 26 (appserver line,
   tui-support fourth round): thread/attachment/* strict
   params decode, semantic 1:1 from upstream
   app-server-protocol/src/protocol/v2/thread_attachment.rs
   (ThreadAttachmentAddParams {threadId, attachmentType,
   identityKey, payload: JsonValue} all required;
   ThreadAttachmentListParams {threadId required,
   cursor/limit Option, limit u32};
   ThreadAttachmentRemoveParams {threadId, attachmentType,
   identityKey} required; ThreadAttachmentOwnerListParams
   {attachmentType, identityKey required, archived
   Option<bool>, cursor Option<String>, limit Option<u32>})
   and app-server/src/message_processor.rs
   (deserialize_client_request: any serde decode failure
   rejects invalid_request -32600 "Invalid request: {err}"
   before the handler runs, so no attachment state moves).

   What the probes found: the generic typed-params
   decoder (codex_params.ml) already rejects malformed
   attachment params on the wire with upstream serde
   wording, so those arms are pinned end-to-end here
   rather than re-fixed; the production attachment arms
   behind it still read params laxly (str_field default
   "", payload default null, int_field default None,
   archived/cursor wrong-typed values ignored, params_obj
   collapsing non-objects), so this decode now also runs
   in the processors as the handler-level guard.  The
   one live deviation the probes caught is identity
   blankness: validate_attachment_identity trims with
   Rust Unicode White_Space upstream, but the wiring
   used ASCII String.trim, so an NBSP/ideographic-space
   -only attachmentType/identityKey was accepted and
   stored where upstream rejects -32602 must-not-be-
   empty (fixed in the wiring validate_identity; padded
   identities stay stored verbatim).

   Lion four-class: pure semantic = the decode decisions
   below (required/optional/u32/non-object; duplicated
   params keys stay last-wins Value inserts, round 17/20);
   mock IO = in-process dispatch probes in
   codex_selftest.ml (rejections carry -32600 "Invalid
   request: ..." and leave attachment state untouched;
   valid spellings still create/list/remove); blocked =
   the 14 native census arms (13 windows / 1 macOS,
   re-audited per arm this round, none fake-converted);
   implementation detail = exact serde error text beyond
   the missing/type wording pinned here (same
   convention as the fs decode round).  Unknown fields
   stay ignored, matching serde without
   deny_unknown_fields.  ococ overlap: none (no
   app-server thread/attachment surface); registered
   only. *)

module J = Codex_json

let blocked_count = 14
let blocked_windows_count = 13
let blocked_macos_count = 1
let blocked_converted_this_round = 0

let transcribed_modules =
  [
    "app-server-protocol/src/protocol/v2/thread_attachment.rs";
    "app-server/src/message_processor.rs";
  ]

let invalid_request_code = -32600

let type_error name expected =
  Printf.sprintf "invalid type for `%s`: expected %s" name expected

let missing name = Printf.sprintf "missing field `%s`" name

let ( let* ) = Result.bind

(* Params must be a JSON object (serde struct from map).
   Duplicated keys inside params were already folded
   last-wins by the Value parse (round 17/20), matching
   upstream, so no duplicate-field arm exists here. *)
let fields_of params =
  match params with
  | J.Object fields -> Ok fields
  | _ -> Error "invalid type: expected struct params object"

let find fields name = List.assoc_opt name fields

let required_string fields name =
  match find fields name with
  | None -> Error (missing name)
  | Some (J.String value) -> Ok value
  | Some _ -> Error (type_error name "a string")

(* payload: JsonValue is required but may be any JSON
   value, explicit null included; only absence rejects. *)
let required_payload fields =
  match find fields "payload" with
  | None -> Error (missing "payload")
  | Some value -> Ok value

let optional_string fields name =
  match find fields name with
  | None | Some J.Null -> Ok None
  | Some (J.String value) -> Ok (Some value)
  | Some _ -> Error (type_error name "a string")

let optional_bool fields name =
  match find fields name with
  | None | Some J.Null -> Ok None
  | Some (J.Bool value) -> Ok (Some value)
  | Some _ -> Error (type_error name "a boolean")

(* Option<u32>: absent/null is None; a present value must
   be a JSON integer in 0..=4294967295 -- negative, float,
   exponent, string and overflow spellings reject instead
   of clamping or defaulting. *)
let optional_u32 fields name =
  match find fields name with
  | None | Some J.Null -> Ok None
  | Some (J.Number raw) ->
      let digits =
        raw <> ""
        && String.for_all (fun c -> c >= '0' && c <= '9') raw
      in
      if not digits then Error (type_error name "u32")
      else
        (match Int64.of_string_opt raw with
        | Some value when value <= 4294967295L ->
            Ok (Some (Int64.to_int value))
        | _ -> Error (type_error name "u32"))
  | Some _ -> Error (type_error name "u32")

type add_params = {
  add_thread_id : string;
  add_attachment_type : string;
  add_identity_key : string;
  add_payload : J.t;
}

type list_params = {
  list_thread_id : string;
  list_cursor : string option;
  list_limit : int option;
}

type remove_params = {
  remove_thread_id : string;
  remove_attachment_type : string;
  remove_identity_key : string;
}

type owner_list_params = {
  owner_attachment_type : string;
  owner_identity_key : string;
  owner_archived : bool option;
  owner_cursor : string option;
  owner_limit : int option;
}

(* Field order follows the upstream struct declarations,
   so the first malformed field is the one named. *)
let add_of_params params =
  let* fields = fields_of params in
  let* add_thread_id = required_string fields "threadId" in
  let* add_attachment_type =
    required_string fields "attachmentType"
  in
  let* add_identity_key = required_string fields "identityKey" in
  let* add_payload = required_payload fields in
  Ok { add_thread_id; add_attachment_type; add_identity_key; add_payload }

let list_of_params params =
  let* fields = fields_of params in
  let* list_thread_id = required_string fields "threadId" in
  let* list_cursor = optional_string fields "cursor" in
  let* list_limit = optional_u32 fields "limit" in
  Ok { list_thread_id; list_cursor; list_limit }

let remove_of_params params =
  let* fields = fields_of params in
  let* remove_thread_id = required_string fields "threadId" in
  let* remove_attachment_type =
    required_string fields "attachmentType"
  in
  let* remove_identity_key = required_string fields "identityKey" in
  Ok { remove_thread_id; remove_attachment_type; remove_identity_key }

let owner_list_of_params params =
  let* fields = fields_of params in
  let* owner_attachment_type =
    required_string fields "attachmentType"
  in
  let* owner_identity_key = required_string fields "identityKey" in
  let* owner_archived = optional_bool fields "archived" in
  let* owner_cursor = optional_string fields "cursor" in
  let* owner_limit = optional_u32 fields "limit" in
  Ok
    {
      owner_attachment_type;
      owner_identity_key;
      owner_archived;
      owner_cursor;
      owner_limit;
    }
