(* Unit-test transcription round 11 (appserver line):
   review/start target value arms + direct-input gate,
   semantic 1:1 from upstream app-server/src/
   request_processors/turn_processor.rs (review_start:
   load_thread, ensure_direct_input_allowed,
   check_thread_model_provider, then
   review_request_from_target trims branch / sha / title /
   instructions and rejects an empty-after-trim branch,
   sha or instructions with invalid_request wording;
   a whitespace-only commit title filters to None),
   app-server-protocol/src/protocol/v2/review.rs
   (ReviewStartParams / ReviewTarget internally tagged on
   type: uncommittedChanges | baseBranch{branch} |
   commit{sha,title} | custom{instructions};
   ReviewDelivery has the single variant inline),
   request_processors/thread_input.rs
   (ensure_direct_input_allowed guards review/start) and
   app-server/tests/suite/v2/review.rs
   (review_start_rejects_empty_base_branch /
   _empty_commit_sha / _empty_custom_instructions pin
   -32600 with the verbatim wording on a loaded thread).

   Lion four-class: pure semantic = target shape decode,
   unicode trim, empty-after-trim rejection, title
   filtering and guard order below; mock IO = in-process
   session probes plus direct processor dispatch in
   codex_selftest.ml (empty targets reject with no review
   turn landing, unknown thread beats empty-target
   validation, malformed target shape and detached
   delivery reject at decode before the load, a v2
   sub-agent thread rejects direct review input, a valid
   padded target starts exactly one review turn);
   blocked = live review turn execution behind a valid
   target (core Op::Review, model provider check supply,
   user-facing hint display item) and the 14 native census
   arms (13 windows / 1 macOS, cfg re-audited this round,
   none fake-converted); implementation detail = serde
   error positions and the exact expected-type noun for a
   non-object target.

   Guard order transcribed: strict params decode (target
   shape, delivery variant), thread-id parse, thread load,
   direct-input gate, provider check (blocked supply),
   target trim/empty validation, review turn start.
   ococ overlap: none (no review/start surface);
   registered only. *)

module J = Codex_json

let blocked_count = 14
let blocked_windows_count = 13
let blocked_macos_count = 1
let blocked_converted_this_round = 0

let transcribed_modules =
  [
    ("app-server/src/request_processors/turn_processor.rs", 0);
    ("app-server-protocol/src/protocol/v2/review.rs", 0);
    ("app-server/src/request_processors/thread_input.rs", 0);
    ("app-server/tests/suite/v2/review.rs", 0);
  ]

let invalid_request_error_code = -32600

let branch_empty_error = "branch must not be empty"
let sha_empty_error = "sha must not be empty"
let instructions_empty_error = "instructions must not be empty"

let direct_input_error =
  "direct app-server input is not allowed for multi-agent v2 \
   sub-agents"

let guard_order =
  [
    "decode";
    "thread_id_parse";
    "load";
    "direct_input";
    "provider_check";
    "target_validation";
    "turn_start";
  ]

(* Rust str::trim removes Unicode White_Space at both ends.
   Decode UTF-8 code points so a branch of only NBSP or
   ideographic spaces is empty-after-trim exactly as
   upstream, not only ASCII whitespace.  Invalid UTF-8
   bytes are kept verbatim (serde_json strings are always
   valid UTF-8 on the wire path). *)
let is_white_space cp =
  cp = 0x09 || cp = 0x0A || cp = 0x0B || cp = 0x0C || cp = 0x0D
  || cp = 0x20 || cp = 0x85 || cp = 0xA0 || cp = 0x1680
  || (cp >= 0x2000 && cp <= 0x200A)
  || cp = 0x2028 || cp = 0x2029 || cp = 0x202F || cp = 0x205F
  || cp = 0x3000

let utf8_code_point text i =
  let byte j = Char.code text.[j] in
  let cont j = j < String.length text && byte j land 0xC0 = 0x80 in
  let b0 = byte i in
  if b0 < 0x80 then (b0, 1)
  else if b0 land 0xE0 = 0xC0 && cont (i + 1) then
    (((b0 land 0x1F) lsl 6) lor (byte (i + 1) land 0x3F), 2)
  else if b0 land 0xF0 = 0xE0 && cont (i + 1) && cont (i + 2) then
    ( ((b0 land 0x0F) lsl 12)
      lor ((byte (i + 1) land 0x3F) lsl 6)
      lor (byte (i + 2) land 0x3F),
      3 )
  else if
    b0 land 0xF8 = 0xF0 && cont (i + 1) && cont (i + 2) && cont (i + 3)
  then
    ( ((b0 land 0x07) lsl 18)
      lor ((byte (i + 1) land 0x3F) lsl 12)
      lor ((byte (i + 2) land 0x3F) lsl 6)
      lor (byte (i + 3) land 0x3F),
      4 )
  else (-1, 1)

let trim text =
  let length = String.length text in
  let rec first i =
    if i >= length then length
    else
      let cp, width = utf8_code_point text i in
      if cp >= 0 && is_white_space cp then first (i + width) else i
  in
  let start = first 0 in
  (* walk code points from [start], remembering the end of
     the last non-whitespace one *)
  let rec last i kept_end =
    if i >= length then kept_end
    else
      let cp, width = utf8_code_point text i in
      if cp >= 0 && is_white_space cp then last (i + width) kept_end
      else last (i + width) (i + width)
  in
  let stop = last start start in
  if stop <= start then "" else String.sub text start (stop - start)

type target =
  | Uncommitted_changes
  | Base_branch of string
  | Commit of { sha : string; title : string option }
  | Custom of string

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

let required_string json key =
  match J.find key json with
  | None -> Error (Printf.sprintf "missing field `%s`" key)
  | Some (J.String value) -> Ok value
  | Some other -> Error (invalid_type other "a string")

(* Serde shape decode of ReviewTarget, before any thread
   load or side effect: internally tagged on [type],
   required string fields per variant, commit title
   optional-nullable, unknown fields ignored (no
   deny_unknown_fields upstream).  Empty-after-trim is a
   value validation and deliberately not decided here;
   upstream runs it after load + direct-input. *)
let shape_of_json json =
  match json with
  | J.Object _ -> (
      match required_string json "type" with
      | Error _ as error -> error
      | Ok "uncommittedChanges" -> Ok Uncommitted_changes
      | Ok "baseBranch" -> (
          match required_string json "branch" with
          | Ok branch -> Ok (Base_branch branch)
          | Error _ as error -> error)
      | Ok "commit" -> (
          match required_string json "sha" with
          | Error _ as error -> error
          | Ok sha -> (
              match J.find "title" json with
              | None | Some J.Null -> Ok (Commit { sha; title = None })
              | Some (J.String title) ->
                  Ok (Commit { sha; title = Some title })
              | Some other -> Error (invalid_type other "a string")))
      | Ok "custom" -> (
          match required_string json "instructions" with
          | Ok instructions -> Ok (Custom instructions)
          | Error _ as error -> error)
      | Ok other ->
          Error
            (Printf.sprintf
               "unknown variant `%s`, expected one of \
                `uncommittedChanges`, `baseBranch`, `commit`, \
                `custom`"
               other))
  | other -> Error (invalid_type other "enum ReviewTarget")

(* review_request_from_target: trim, reject
   empty-after-trim, filter a whitespace-only title to
   None.  Returns the normalized target JSON the review
   turn carries, so padding never reaches execution. *)
let resolve = function
  | Uncommitted_changes ->
      Ok (J.Object [ ("type", J.String "uncommittedChanges") ])
  | Base_branch branch ->
      let branch = trim branch in
      if branch = "" then Error branch_empty_error
      else
        Ok
          (J.Object
             [
               ("type", J.String "baseBranch");
               ("branch", J.String branch);
             ])
  | Commit { sha; title } ->
      let sha = trim sha in
      if sha = "" then Error sha_empty_error
      else
        let title =
          match title with
          | None -> None
          | Some title ->
              let title = trim title in
              if title = "" then None else Some title
        in
        Ok
          (J.Object
             [
               ("type", J.String "commit");
               ("sha", J.String sha);
               ( "title",
                 match title with
                 | Some title -> J.String title
                 | None -> J.Null );
             ])
  | Custom instructions ->
      let instructions = trim instructions in
      if instructions = "" then Error instructions_empty_error
      else
        Ok
          (J.Object
             [
               ("type", J.String "custom");
               ("instructions", J.String instructions);
             ])
