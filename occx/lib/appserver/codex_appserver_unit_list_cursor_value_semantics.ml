(* Unit-test transcription round 15 (appserver line): list
   pagination cursor value arms, semantic 1:1 from upstream
   request_processors/catalog_processor.rs (list_models,
   experimental_feature_list_response,
   permission_profile_list_response: cursor.parse::<usize>(),
   "invalid cursor: {cursor}", "cursor {start} exceeds total
   {noun} {total}", limit unwrap_or(total).max(1).min(total),
   next_cursor = end while end < total),
   thread_queue_processor.rs (list: cursor parse::<usize>()
   with "invalid queue pagination cursor: {error}" where
   {error} is the ParseIntError display, limit default 25
   clamped [1, 100]), apps_processor.rs paginate_apps and
   mcp_processor.rs status_page (same usize cursor algebra,
   already strict in the catalog/status wiring) and
   thread_processor.rs thread_loaded_list (UUID cursor, not
   an offset).  Suite pins: tests/suite/v2/model_list.rs,
   experimental_feature_list.rs, thread_queue.rs
   (queue_list_returns_ordered_pages_and_lightweight_
   notifications), app_list.rs, mcp_server_status.rs.

   Rust usize FromStr: an optional leading '+' then ASCII
   digits only; empty, a bare '+', '-' (including "-0"),
   whitespace, hex/octal/binary prefixes and '_' separators
   are InvalidDigit (empty input is Empty), and a value past
   u64::MAX is PosOverflow.  OCaml int_of_string accepts
   0x/0o/0b prefixes, '_' separators and "-0", so a handler
   parsing a cursor with it silently pages on a malformed
   cursor instead of rejecting -- the fail-open cluster this
   round closes on model/list, experimentalFeature/list and
   thread/queue/list.

   Lion four-class: pure semantic = the usize cursor parse,
   ParseIntError wording and pagination decision below;
   mock IO = in-process dispatch probes in
   codex_selftest.ml (malformed cursors reject on every
   offset-cursor arm, valid/'+'/leading-zero cursors page,
   over-total and u64-boundary cursors keep the exceeds
   wording); blocked = live catalog contents behind a
   passing page (bundled snapshot / feature registry /
   queue service) and the 14 native census arms (13 windows
   / 1 macOS, cfg re-audited this round, none
   fake-converted); implementation detail = usize is the
   64-bit host width, matching the native-host rescan note.
   ococ overlap: none (no app-server list pagination
   surface); registered only. *)

let blocked_count = 14
let blocked_windows_count = 13
let blocked_macos_count = 1
let blocked_converted_this_round = 0

let transcribed_modules =
  [
    "app-server/src/request_processors/catalog_processor.rs";
    "app-server/src/request_processors/thread_queue_processor.rs";
    "app-server/src/request_processors/apps_processor.rs";
    "app-server/src/request_processors/mcp_processor.rs";
    "app-server/src/request_processors/thread_processor.rs";
  ]

let invalid_request_error_code = -32600

(* Offset-cursor arms and their invalid-cursor wording:
   [Invalid_cursor] echoes the cursor, [Queue] echoes the
   ParseIntError display. *)
type cursor_wording = Invalid_cursor | Queue_pagination

let offset_cursor_arms =
  [
    ("model/list", Invalid_cursor, "models");
    ("experimentalFeature/list", Invalid_cursor, "feature flags");
    ( "permissionProfile/list",
      Invalid_cursor,
      "permission profiles" );
    ("app/list", Invalid_cursor, "apps");
    ("mcpServerStatus/list", Invalid_cursor, "MCP servers");
    ("thread/queue/list", Queue_pagination, "");
  ]

type parse_error = Empty | Invalid_digit | Overflow

let parse_error_display = function
  | Empty -> "cannot parse integer from empty string"
  | Invalid_digit -> "invalid digit found in string"
  | Overflow -> "number too large to fit in target type"

let usize_max_text = "18446744073709551615"

(* cursor.parse::<usize>() -> normalized decimal text (no
   sign, no leading zeros) or the ParseIntError kind. *)
let parse_usize_cursor cursor =
  if cursor = "" then Error Empty
  else
    let body =
      if cursor.[0] = '+' then
        String.sub cursor 1 (String.length cursor - 1)
      else cursor
    in
    if body = "" then Error Invalid_digit
    else if
      not
        (String.for_all (fun c -> c >= '0' && c <= '9') body)
    then Error Invalid_digit
    else
      let stripped =
        let rec strip i =
          if i < String.length body && body.[i] = '0' then
            strip (i + 1)
          else String.sub body i (String.length body - i)
        in
        strip 0
      in
      let normalized = if stripped = "" then "0" else stripped in
      if
        String.length normalized > String.length usize_max_text
        || (String.length normalized
            = String.length usize_max_text
           && normalized > usize_max_text)
      then Error Overflow
      else Ok normalized

let invalid_cursor_error ~wording ~cursor error =
  match wording with
  | Invalid_cursor -> Printf.sprintf "invalid cursor: %s" cursor
  | Queue_pagination ->
      Printf.sprintf "invalid queue pagination cursor: %s"
        (parse_error_display error)

(* Catalog pagination decision (list_models /
   experimental_feature_list_response /
   permission_profile_list_response): an empty catalog
   short-circuits before the cursor parse in list_models;
   the caller owns that arm.  Returns
   (start, end_exclusive, next_cursor). *)
let paginate ~noun ~total ~cursor ~limit =
  let start =
    match cursor with
    | None -> Ok "0"
    | Some cursor -> (
        match parse_usize_cursor cursor with
        | Ok normalized -> Ok normalized
        | Error error ->
            Error
              (invalid_cursor_error ~wording:Invalid_cursor
                 ~cursor error))
  in
  match start with
  | Error _ as error -> error
  | Ok start_text ->
      let start_value = int_of_string_opt start_text in
      let exceeds =
        match start_value with
        | Some start -> start > total
        | None -> true
      in
      if exceeds then
        Error
          (Printf.sprintf "cursor %s exceeds total %s %d"
             start_text noun total)
      else
        let start = Option.value start_value ~default:0 in
        let effective_limit =
          min total (max 1 (Option.value limit ~default:total))
        in
        let end_exclusive = min total (start + effective_limit) in
        Ok
          ( start,
            end_exclusive,
            if end_exclusive < total then
              Some (string_of_int end_exclusive)
            else None )

(* thread_queue_processor list offset: missing cursor is 0,
   a malformed one rejects with the ParseIntError display;
   the offset itself is only compared against the queue
   length, so an in-usize-range offset past the OCaml int
   range still answers an empty page upstream -- saturate
   instead of rejecting. *)
let queue_offset cursor =
  match cursor with
  | None -> Ok 0
  | Some cursor -> (
      match parse_usize_cursor cursor with
      | Ok normalized ->
          Ok
            (Option.value (int_of_string_opt normalized)
               ~default:max_int)
      | Error error ->
          Error
            (invalid_cursor_error ~wording:Queue_pagination
               ~cursor error))

let queue_limit limit =
  Option.value limit ~default:25 |> max 1 |> min 100
