(* Completeness deepening round 68 (appserver line, dispatch
   round 67): blocked-arm re-audit plus the thread-attachment
   production-arm wiring layer.

   Blocked-arm audit (upstream 52baeae, cfg provenance
   re-checked per entry against the source tree):
   - app-server-daemon backend windows_tests (4):
     backend/mod.rs gates [cfg(windows)] pub(crate) mod
     windows; the tests live under it transitively.
   - app-server-daemon prepare_install_windows_tests (2):
     prepare_install.rs gates [cfg(windows)] mod windows
     (prepare_install_windows.rs), whose [cfg(test)] path
     module is the test file; one test also carries its own
     cfg(windows), the publish-retry test none.
   - process_exec_processor_tests
     windows_terminal_reports_exit_before_closing_the_console
     (1): [cfg(windows)] on the test fn.
   - config_manager_service_tests managed-preferences (1):
     [cfg(target_os = "macos")] on the test fn and on the
     loader layer behind it.
   - feedback_processor windows_sandbox_log_attachment (1):
     [cfg(target_os = "windows")] on test and helper.
   - suite/v2/windows_sandbox_setup
     setup_validates_permissions_before_provisioning (5 with
     test cases): [cfg(target_os = "windows")] on the test fn.
   All 14 are genuine native windows/macOS arms; none is
   convertible on this host and none is fake-converted.
   Rescan criteria stay registered per arm in the verdict
   registry (basis deepening66+67+68).

   Wiring layer: the thread/attachment/* production arms
   (request_processors/thread_attachments.rs over
   state/src/runtime/thread_attachments.rs) answered
   fail-open while their decision cores sat unwired:
   - add appended the raw [attachment] field (a field the
     params do not have) and answered {}; upstream validates
     identity (trim-empty / 256-byte caps, -32602), caps the
     serialized payload at 64KiB, parses the thread id,
     requires the thread to exist, returns the existing
     attachment unchanged on a repeated (type, identityKey)
     (payload ignored, outcome "existing", no notification),
     caps a thread at 100 attachments, and on creation
     answers {outcome:"created", attachment} before
     broadcasting thread/attachment/updated.
   - list returned the raw stored list with no id parse, no
     limit clamp (default 25, clamp 1..=100) and no cursor;
     upstream pages in (createdAt, id) keyset order with a
     "{threadId}|{createdAt}|{id}" cursor, rejects a
     malformed or foreign-thread cursor, and does not
     require the thread to exist.
   - attachmentOwner/list always answered an empty page;
     upstream validates identity, matches owners across
     threads with the archived tri-state filter, orders by
     threadId and pages with a JSON cursor binding
     attachment_type/identity_key/archived/thread_id.
   - remove cleared every attachment on the thread and
     never notified; upstream deletes only the exact
     (type, identityKey) row, stays idempotent for a missing
     row, requires the thread to exist, and broadcasts
     operation "deleted" after the response only when a row
     was removed.
   - skills/extraRoots/set accepted relative/tilde roots and
     silently dropped non-string entries; extraRoots is
     Vec<AbsolutePathBuf>, so a relative root is rejected
     -32600 at deserialization before the arm runs (same
     guard-base rule as fs/*, deepening67), leaving the
     previous roots and the skills/changed broadcast
     untouched.
   The fail-closed decisions are transcribed here and wired
   in codex_processors.ml; negative probes are resident in
   codex_selftest.ml.  Live SQLite persistence and fork-time
   attachment copying (thread-store copy_thread_attachments,
   no app-server caller) stay behind these decisions.
   ococ overlap: none (no app-server thread-attachment or
   skills extra-roots surface in ococ); registered only. *)

let transcribed_modules =
  [
    "app-server/src/request_processors/thread_attachments.rs";
    "app-server-protocol/src/protocol/v2/thread_attachment.rs";
    "state/src/runtime/thread_attachments.rs";
    "thread-store/src/local/thread_attachments.rs";
    "app-server/src/request_processors/catalog_processor.rs";
  ]

(* ---- blocked-arm re-audit (unchanged, native hosts only) ---- *)

let blocked_count = 14
let blocked_windows_count = 13
let blocked_macos_count = 1
let blocked_converted_this_round = 0

(* ---- constants (state/src/lib.rs) ---- *)

let max_payload_bytes = 64 * 1024
let max_type_bytes = 256
let max_identity_key_bytes = 256
let max_list_page_size = 100
let max_attachments_per_thread = 100

(* THREAD_LIST_DEFAULT_LIMIT (thread_processor.rs) *)
let default_list_limit = 25

(* ---- identity validation (processor wording, -32602) ---- *)

(* validate_attachment_identity runs before the thread-id
   parse on add/remove/owner-list.  Upstream trim is Rust
   str::trim (Unicode White_Space property), so an
   NBSP/ideographic-space-only identity is blank and
   rejects; a padded identity is stored verbatim.  Unit
   round 26 closes the ASCII-trim deviation. *)
let is_unicode_whitespace cp =
  (cp >= 0x09 && cp <= 0x0d)
  || cp = 0x20 || cp = 0x85 || cp = 0xa0 || cp = 0x1680
  || (cp >= 0x2000 && cp <= 0x200a)
  || cp = 0x2028 || cp = 0x2029 || cp = 0x202f || cp = 0x205f
  || cp = 0x3000

let is_blank text =
  let n = String.length text in
  let rec go i =
    if i >= n then true
    else
      let b = Char.code text.[i] in
      let cp, width =
        if b < 0x80 then (b, 1)
        else if b >= 0xc2 && b <= 0xdf && i + 1 < n then
          (((b land 0x1f) lsl 6)
           lor (Char.code text.[i + 1] land 0x3f), 2)
        else if b >= 0xe0 && b <= 0xef && i + 2 < n then
          (((b land 0x0f) lsl 12)
           lor ((Char.code text.[i + 1] land 0x3f) lsl 6)
           lor (Char.code text.[i + 2] land 0x3f), 3)
        else if b >= 0xf0 && b <= 0xf4 && i + 3 < n then
          (((b land 0x07) lsl 18)
           lor ((Char.code text.[i + 1] land 0x3f) lsl 12)
           lor ((Char.code text.[i + 2] land 0x3f) lsl 6)
           lor (Char.code text.[i + 3] land 0x3f), 4)
        else (-1, 1)
      in
      is_unicode_whitespace cp && go (i + width)
  in
  go 0

let validate_identity ~attachment_type ~identity_key =
  if is_blank attachment_type then
    Error "attachmentType must not be empty"
  else if String.length attachment_type > max_type_bytes then
    Error
      (Printf.sprintf "attachmentType must not exceed %d bytes"
         max_type_bytes)
  else if is_blank identity_key then
    Error "identityKey must not be empty"
  else if String.length identity_key > max_identity_key_bytes then
    Error
      (Printf.sprintf "identityKey must not exceed %d bytes"
         max_identity_key_bytes)
  else Ok ()

(* Serialized-payload cap, checked after identity and before
   the thread-id parse on add. *)
let validate_payload_bytes length =
  if length > max_payload_bytes then
    Error
      (Printf.sprintf
         "attachment payload must not exceed %d bytes"
         max_payload_bytes)
  else Ok ()

(* limit: Option<u32> defaulting to 25, clamped 1..=100;
   an explicit 0 clamps up to 1 rather than erroring. *)
let clamp_limit = function
  | None -> default_list_limit
  | Some limit -> max 1 (min max_list_page_size limit)

(* ---- add decision (state runtime add_thread_attachment) ---- *)

type add_decision = Create | Existing | Cap_exceeded

(* A repeated (type, identityKey) returns the stored row
   even at the cap; the cap only gates a new identity. *)
let add_decision ~already_present ~count =
  if already_present then Existing
  else if count >= max_attachments_per_thread then Cap_exceeded
  else Create

let cap_error =
  Printf.sprintf
    "thread attachment identity count exceeds %d"
    max_attachments_per_thread

let thread_not_found_error thread_id =
  Printf.sprintf "thread not found: %s" thread_id

(* ---- list cursor: "{threadId}|{createdAt}|{attachmentId}" ---- *)

let invalid_cursor_error = "invalid pagination cursor"

let list_cursor ~thread_id ~created_at ~attachment_id =
  Printf.sprintf "%s|%d|%s" thread_id created_at attachment_id

let is_uuid_shape text =
  let hex c =
    (c >= '0' && c <= '9')
    || (c >= 'a' && c <= 'f')
    || (c >= 'A' && c <= 'F')
  in
  String.length text = 36
  && text.[8] = '-' && text.[13] = '-' && text.[18] = '-'
  && text.[23] = '-'
  && String.for_all (fun c -> hex c || c = '-') text

(* parse_attachment_cursor + the foreign-thread check; the
   store strips the "invalid thread attachment request: "
   prefix, so the wire wording is invalid_cursor_error. *)
let parse_list_cursor ~thread_id cursor =
  match String.split_on_char '|' cursor with
  | [ cursor_thread; created_at; attachment_id ] -> (
      if
        (not (is_uuid_shape cursor_thread))
        || not (is_uuid_shape attachment_id)
      then Error invalid_cursor_error
      else
        match int_of_string_opt created_at with
        | None -> Error invalid_cursor_error
        | Some created_at ->
            if cursor_thread <> thread_id then
              Error invalid_cursor_error
            else Ok (created_at, attachment_id))
  | _ -> Error invalid_cursor_error

(* Keyset page over (created_at, id) ascending rows: rows
   strictly after the anchor, at most [limit], plus whether
   a further row exists (next_cursor is minted from the
   last returned row exactly then). *)
let page_after ~limit ~anchor rows =
  let after =
    match anchor with
    | None -> rows
    | Some (created_at, attachment_id) ->
        List.filter
          (fun (row_created, row_id, _) ->
            row_created > created_at
            || (row_created = created_at && row_id > attachment_id))
          rows
  in
  let rec take n = function
    | [] -> []
    | _ :: _ when n <= 0 -> []
    | row :: rest -> row :: take (n - 1) rest
  in
  (take limit after, List.length after > limit)

(* ---- owner-list cursor (AttachmentThreadsCursor JSON) ---- *)

(* archived tri-state: None = all, Some false = non-archived,
   Some true = archived; the cursor binds the filter. *)
let owner_matches ~archived_filter ~thread_archived =
  match archived_filter with
  | None -> true
  | Some archived -> archived = thread_archived

(* ---- skills/extraRoots/set AbsolutePathBuf roots ---- *)

let absolute_path_error =
  "Invalid request: AbsolutePathBuf deserialized without a base path"

let is_absolute_path path =
  String.length path > 0 && path.[0] = '/'

(* Every root must deserialize; one relative root rejects
   the whole set before any registration or broadcast. *)
let extra_roots_decision roots =
  if List.for_all is_absolute_path roots then Ok roots
  else Error absolute_path_error
