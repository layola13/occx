(* Unit-test transcription round 2 (appserver line): ThreadId
   parse + normalize semantics, transcribed semantic-1:1 from
   upstream (not line-by-line test copies):
   - protocol/src/thread_id.rs ThreadId::from_string =
     uuid::Uuid::parse_str, Display = lowercase hyphenated.
     Accepted forms: hyphenated 8-4-4-4-12, simple 32 hex,
     urn:uuid: + hyphenated, braced {hyphenated}; hex is
     case-insensitive.  Equality/lookup is on the parsed
     value, so every accepted form names the same thread and
     not-found / notification wordings print the normalized
     form.
   - app-server/tests/suite/v2/thread_attachments.rs:
     attachment_removal_is_idempotent_and_allows_reattachment
     removes with an uppercase threadId and the deleted
     notification carries the lowercase id;
     thread_attachment_mutations_respond_before_broadcasting_
     updates_to_multiple_clients adds with an uppercase id
     and removes with a braced {id};
     thread_attachment_requests_reject_invalid_identities_
     and_cursors rejects a non-uuid threadId with -32602.
   - app-server/src/request_processors/thread_processor.rs
     load_thread: parse first ("invalid thread id: {err}"),
     then lookup, not-found prints the parsed id.
   Lion four-class split of the upstream surface touched:
   pure semantic = parse forms/normalize/error wording and
   attachment identity outcomes; mock IO = the suite tests
   (mock responses server + fake rollouts), transcribed here
   as in-process session probes; blocked = the websocket
   multi-client broadcast transport and the 14 native
   windows/macOS census arms (unchanged, not converted);
   implementation detail = uuid crate parser internals and
   the thread-store SQL behind attachment persistence.
   Fail-open / false-reject found by transcription: occx
   thread_id_parse_error rejected the braced form, accepted
   misplaced hyphens and urn:uuid:+simple (both rejected
   upstream), and the attachment arms looked the raw string
   up, so an uppercase/braced id for an existing thread read
   as not found.  Decisions below are wired in
   codex_processors.ml (parse error, attachment add/list/
   remove, generic thread load, mcp tool/call load);
   negative probes resident in codex_selftest.ml.  ococ
   overlap: none (no app-server ThreadId surface);
   registered only. *)

let blocked_count = 14
let blocked_windows_count = 13
let blocked_macos_count = 1
let blocked_converted_this_round = 0

let transcribed_modules =
  [
    ("protocol/src/thread_id.rs", 0);
    ("app-server/tests/suite/v2/thread_attachments.rs", 0);
    ( "app-server/src/request_processors/thread_attachments.rs",
      0 );
    ("app-server/src/request_processors/thread_processor.rs", 0);
  ]

let is_hex c =
  (c >= '0' && c <= '9')
  || (c >= 'a' && c <= 'f')
  || (c >= 'A' && c <= 'F')

let invalid_character c position =
  Printf.sprintf
    "invalid thread id: invalid character: expected an \
     optional prefix of `urn:uuid:` followed by [0-9a-fA-F-], \
     found `%c` at %d"
    c position

let invalid_length length =
  Printf.sprintf
    "invalid thread id: invalid length: expected length 36 \
     for hyphenated format, found %d"
    length

let hyphenated_hex body =
  (* body is 36 chars; hyphens only at 8/13/18/23, hex
     elsewhere.  Returns the 32 hex digits or the first
     offending character with its 1-based position. *)
  let rec go i acc =
    if i >= 36 then Ok (String.concat "" (List.rev acc))
    else if i = 8 || i = 13 || i = 18 || i = 23 then
      if body.[i] = '-' then go (i + 1) acc
      else Error (invalid_character body.[i] (i + 1))
    else if is_hex body.[i] then
      go (i + 1) (String.make 1 body.[i] :: acc)
    else Error (invalid_character body.[i] (i + 1))
  in
  go 0 []

let simple_hex body =
  let rec go i =
    if i >= String.length body then Ok body
    else if is_hex body.[i] then go (i + 1)
    else Error (invalid_character body.[i] (i + 1))
  in
  go 0

let normalize_hex hex =
  let hex = String.lowercase_ascii hex in
  Printf.sprintf "%s-%s-%s-%s-%s" (String.sub hex 0 8)
    (String.sub hex 8 4) (String.sub hex 12 4)
    (String.sub hex 16 4) (String.sub hex 20 12)

(* ThreadId::from_string: Ok normalized lowercase hyphenated
   form, or the uuid parse error wording prefixed as
   load_thread / parse_attachment_thread_id print it. *)
let parse_thread_id thread_id =
  let length = String.length thread_id in
  let urn_prefix = "urn:uuid:" in
  let result =
    if
      length >= 9 && String.sub thread_id 0 9 = urn_prefix
    then
      (* urn form carries the hyphenated body only *)
      let body = String.sub thread_id 9 (length - 9) in
      if String.length body = 36 then hyphenated_hex body
      else Error (invalid_length (String.length body))
    else if
      length = 38 && thread_id.[0] = '{' && thread_id.[37] = '}'
    then hyphenated_hex (String.sub thread_id 1 36)
    else if length = 36 then hyphenated_hex thread_id
    else if length = 32 then simple_hex thread_id
    else
      (* keep the historic wording: a non-hex/non-hyphen
         character is reported before the length check *)
      let rec scan i =
        if i >= length then Error (invalid_length length)
        else if is_hex thread_id.[i] || thread_id.[i] = '-' then
          scan (i + 1)
        else Error (invalid_character thread_id.[i] (i + 1))
      in
      scan 0
  in
  Result.map normalize_hex result

let parse_error thread_id =
  match parse_thread_id thread_id with
  | Ok _ -> None
  | Error message -> Some message

let normalized thread_id =
  match parse_thread_id thread_id with
  | Ok value -> Some value
  | Error _ -> None
