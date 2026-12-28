(* Unit-test round 33 (appserver line, tui-support
   eleventh round): thread/shellCommand strict-decode +
   unicode-trim + timeoutMs value arms, semantic 1:1
   from upstream app-server-protocol/src/protocol/v2/
   thread.rs (ThreadShellCommandParams { threadId:
   String, command: String, timeoutMs: Option<i64> },
   no deny_unknown_fields) and app-server/src/
   request_processors/thread_processor.rs
   thread_shell_command_inner: command.trim() (Rust
   Unicode White_Space), empty rejects invalid_request
   "command must not be empty" before the timeout
   conversion, a negative timeoutMs rejects
   invalid_params "thread/shellCommand timeoutMs must
   be non-negative, got {n}", then the thread load and
   the direct-input gate, and the trimmed command runs
   unsandboxed on the local host.  Zero timeoutMs is
   accepted (immediate timeout, not unlimited); absent
   or null defaults.  The same ASCII-only trim fed
   thread/searchOccurrences' blank-searchTerm gate
   (thread_id parse first, then trim-blank rejects
   "thread/searchOccurrences requires a non-empty
   searchTerm"), so the shared production trim moves
   with this round.

   Serde derive arms: unknown fields ignored, absent /
   null timeoutMs is None, present-field type errors
   surface during the scan before missing-field errors,
   duplicate object keys keep the last value (params
   buffer as a JSON Value first, round 17), and the
   struct also
   decodes from the seq form [threadId, command,
   timeoutMs] positionally (too few elements is
   "invalid length N, expected struct
   ThreadShellCommandParams with 3 elements", defaults
   do not fill a short seq, extra trailing elements are
   ignored).  timeoutMs is i64: floats, strings, bools
   and out-of-range integers reject at decode.

   What the probes found: the generic typed-params
   decoder (codex_params) already rejects wrong-typed
   object-form arms with the serde wording and accepts
   the full-length seq form, but the handler re-read
   the buffered raw params object-only, so a seq-form
   shellCommand that upstream runs was rejected
   missing-field (fail-closed); and the production
   trim was ASCII space/tab/newline/carriage-return
   only, so a Unicode-blank command (NBSP, ideographic
   space, VT/FF, NEL, ...) was passed to the shell
   instead of rejecting empty (fail-open on the
   unsandboxed escape hatch), a Unicode-padded command
   ran untrimmed, and a Unicode-blank searchTerm
   searched instead of rejecting.  U+200B zero-width
   space is not White_Space and stays a real command /
   term.  This module is the shared decision surface
   the shellCommand handler now calls; the Unicode
   trim itself is round 27's verified trim.

   Lion four-class: pure semantic = decode + admission
   decisions below; mock IO = in-process dispatch
   probes in codex_selftest.ml (marker-file execution
   proves trimmed seq/padded commands run and rejected
   arms execute nothing, guard order against an
   unknown thread); blocked = the 14 native census
   arms (13 windows / 1 macOS, re-audited per arm this
   round, none fake-converted); implementation detail
   = none beyond the pinned wording.  ococ overlap:
   none (no app-server shellCommand surface);
   registered only. *)

module J = Codex_json
module Name_trim =
  Codex_appserver_unit_name_trim_value_semantics

let blocked_count = 14
let blocked_windows_count = 13
let blocked_macos_count = 1
let blocked_converted_this_round = 0

let transcribed_modules =
  [
    "app-server-protocol/src/protocol/v2/thread.rs";
    "app-server/src/request_processors/thread_processor.rs";
  ]

type decoded = {
  thread_id : string;
  command : string;
  timeout_ms : int64 option;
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

let is_integer_text text =
  not
    (String.contains text '.' || String.contains text 'e'
    || String.contains text 'E')

(* Option<i64>: null is None; an integer token outside
   i64 range is serde's invalid-value wording. *)
let timeout_value = function
  | J.Null -> Ok None
  | J.Number text when is_integer_text text -> (
      match Int64.of_string_opt text with
      | Some value -> Ok (Some value)
      | None ->
          Error
            (Printf.sprintf "invalid value: integer `%s`, expected i64"
               text))
  | json -> Error (invalid_type json "i64")

(* Map form: present-field type errors in declaration
   order, missing required fields only after every type
   check, as serde does (the generic typed decode ahead
   of the handler scans in input order and reports the
   same wordings). *)
let decode_map params =
  let field name decode =
    match J.find name params with
    | None -> Ok None
    | Some json -> (
        match decode json with
        | Ok value -> Ok (Some value)
        | Error _ as error -> error)
  in
  let* thread_id = field "threadId" string_value in
  let* command = field "command" string_value in
  let* timeout_ms =
    match J.find "timeoutMs" params with
    | None -> Ok None
    | Some json -> timeout_value json
  in
  match (thread_id, command) with
  | None, _ -> Error "missing field `threadId`"
  | _, None -> Error "missing field `command`"
  | Some thread_id, Some command ->
      Ok { thread_id; command; timeout_ms }

let decode params =
  match params with
  | None -> Error "missing field `params`"
  | Some (J.Object _ as params) -> decode_map params
  | Some (J.Array items) -> (
      match items with
      | thread_id :: command :: timeout_ms :: _ ->
          let* thread_id = string_value thread_id in
          let* command = string_value command in
          let* timeout_ms = timeout_value timeout_ms in
          Ok { thread_id; command; timeout_ms }
      | _ ->
          Error
            (Printf.sprintf
               "invalid length %d, expected struct \
                ThreadShellCommandParams with 3 elements"
               (List.length items)))
  | Some json ->
      Error (invalid_type json "struct ThreadShellCommandParams")

(* Rust str::trim (Unicode White_Space), round 27. *)
let trim = Name_trim.trim

let invalid_request_code = -32600
let invalid_params_code = -32602

(* thread_shell_command_inner admission, in upstream
   order after decode: trim, empty rejects
   invalid_request, negative timeoutMs rejects
   invalid_params; the thread load and direct-input
   gate stay in the handler after this.  On acceptance
   the trimmed command is what runs. *)
let admit decoded =
  let command = trim decoded.command in
  if command = "" then
    Error (invalid_request_code, "command must not be empty")
  else
    match decoded.timeout_ms with
    | Some timeout_ms when timeout_ms < 0L ->
        Error
          ( invalid_params_code,
            Printf.sprintf
              "thread/shellCommand timeoutMs must be non-negative, \
               got %Ld"
              timeout_ms )
    | _ -> Ok command
