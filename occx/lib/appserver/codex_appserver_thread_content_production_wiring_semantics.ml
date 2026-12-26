(* Completeness deepening round 73 (appserver line, dispatch
   round 72): blocked-arm re-audit plus the thread content /
   command production-arm wiring layer.

   Blocked-arm audit (upstream 52baeae, cfg provenance
   re-checked per entry against the source tree):
   - app-server-daemon backend windows_tests (4):
     backend/mod.rs:3 gates [cfg(windows)] pub(crate) mod
     windows; the tests live under it transitively.
   - app-server-daemon prepare_install_windows_tests (2):
     prepare_install.rs gates [cfg(windows)] mod windows
     (line 629); the junction test also carries its own
     cfg(windows), the publish-retry test none.
   - process_exec_processor_tests
     windows_terminal_reports_exit_before_closing_the_console
     (1): [cfg(windows)] on the test fn (line 158).
   - config_manager_service_tests managed-preferences (1):
     [cfg(target_os = "macos")] on the test fn (line 1134)
     and the loader layer.
   - feedback_processor windows_sandbox_log_attachment (1):
     [cfg(target_os = "windows")] on test and helper
     (line 1093).
   - suite/v2/windows_sandbox_setup
     setup_validates_permissions_before_provisioning (5 with
     test cases): [cfg(target_os = "windows")] on the test
     fn (line 115).
   All 14 are genuine native windows/macOS arms; none is
   convertible on this host and none is fake-converted.
   Rescan criteria stay registered per arm in the verdict
   registry (basis deepening66+...+73).

   Wiring layer: the thread content/command arms
   (thread_processor.rs, turn_processor.rs,
   message_processor.rs over protocol v2/thread.rs and
   v2/turn_metadata.rs) answered fail-open while their
   decision cores sat unwired:
   - thread/searchOccurrences ignored every param and
     always answered an empty page.  Upstream decodes
     required threadId/searchTerm, parses the ThreadId,
     rejects a blank term ("thread/searchOccurrences
     requires a non-empty searchTerm"), clamps limit to
     1..=250 (default 50, Option<u32> at decode) and a
     missing thread rejects "no rollout found for thread
     id {id}".
   - thread/items/read answered {items: []} (wrong shape)
     for any params; upstream checks itemIds holds 1..=100
     ids ("itemIds must contain 1 to 100 IDs") before the
     ThreadId parse, then answers {data: [ThreadItemEntry]}
     in canonical stored order.  thread/images/read
     answered {images: []}; upstream requires
     threadId/turnId/itemId/index (u32) and answers
     {url} / {result}, or "image is unavailable".
   - thread/inject_items silently dropped non-array items
     and appended only to an active turn; upstream loads
     the thread, parses each item as a response item
     ("items[{i}] is not a valid response item: ..."),
     rejects remote image URLs, and applies the
     direct-input gate outside the agent-mail exception.
   - thread/shellCommand ran an untrimmed command and
     answered empty success with no command at all;
     upstream trims, rejects empty ("command must not be
     empty") before the thread load, rejects a negative
     timeoutMs as invalid_params (-32602), then loads and
     applies the direct-input gate.
   - thread/search/cancel and thread/search/stream/cancel
     answered empty success with no requestId; the field
     is a required RequestId (string or i64).
   - thread/backgroundTerminals/list ignored cursor/limit;
     upstream loads first, then parses the cursor as i32
     ("invalid cursor: {err}") and paginates with limit
     clamped at least 1.  thread/loaded/list dropped
     wrong-typed cursor/limit and accepted a non-UUID
     cursor; upstream rejects "invalid cursor: {cursor}"
     (empty loaded set short-circuits before the parse)
     and limit is Option<u32> clamped at least 1.
   - thread/metadata/list ignored params and answered a
     fabricated per-thread metadata page; upstream
     requires threadId (turnId/cursor optional strings,
     limit Option<u32> defaulting/capped at 128) and
     answers {data, nextCursor, unavailableTurnIds}.
   Live SQLite item/metadata stores, image hydration and
   the core shell/inject execution stay behind these
   decisions.  Overlap registered only: ococ has no
   app-server thread content surface; no ococ code linked. *)

module J = Codex_json

let blocked_count = 14
let blocked_windows_count = 13
let blocked_macos_count = 1
let blocked_converted_this_round = 0

let transcribed_modules =
  [
    ("app-server/src/request_processors/thread_processor.rs", 7333);
    ("app-server/src/request_processors/turn_processor.rs", 1910);
    ("app-server/src/message_processor.rs", 2238);
    ("app-server-protocol/src/protocol/v2/thread.rs", 2598);
    ("app-server-protocol/src/protocol/v2/turn_metadata.rs", 559);
  ]

let type_error name expected =
  Printf.sprintf "invalid type for `%s`: expected %s" name expected

let required_string params name =
  match J.find name params with
  | None -> Error (Printf.sprintf "missing field `%s`" name)
  | Some (J.String value) -> Ok value
  | Some _ -> Error (type_error name "a string")

let optional_string params name =
  match J.find name params with
  | None | Some J.Null -> Ok None
  | Some (J.String value) -> Ok (Some value)
  | Some _ -> Error (type_error name "a string")

let bool_default params name =
  match J.find name params with
  | None -> Ok false
  | Some (J.Bool value) -> Ok value
  | Some _ -> Error (type_error name "a boolean")

(* Option<u32> / u32 decode, same convention as deepening72. *)
let u32_of_token name token =
  let digits =
    token <> ""
    && String.for_all (fun c -> c >= '0' && c <= '9') token
  in
  let stripped =
    let rec strip i =
      if i < String.length token && token.[i] = '0' then
        strip (i + 1)
      else String.sub token i (String.length token - i)
    in
    if digits then strip 0 else token
  in
  if
    digits
    && (String.length stripped < 10
       || (String.length stripped = 10
          && stripped <= "4294967295"))
  then Ok (if stripped = "" then 0 else int_of_string stripped)
  else Error (type_error name "u32")

let optional_u32 params name =
  match J.find name params with
  | None | Some J.Null -> Ok None
  | Some (J.Number token) -> (
      match u32_of_token name token with
      | Ok value -> Ok (Some value)
      | Error _ as error -> error)
  | Some _ -> Error (type_error name "u32")

let required_u32 params name =
  match J.find name params with
  | None -> Error (Printf.sprintf "missing field `%s`" name)
  | Some (J.Number token) -> u32_of_token name token
  | Some _ -> Error (type_error name "u32")

let required_strings params name =
  match J.find name params with
  | None -> Error (Printf.sprintf "missing field `%s`" name)
  | Some (J.Array items) ->
      let rec go acc = function
        | [] -> Ok (List.rev acc)
        | J.String value :: rest -> go (value :: acc) rest
        | _ :: _ -> Error (type_error name "a sequence of strings")
      in
      go [] items
  | Some _ -> Error (type_error name "a sequence of strings")

let trim text =
  let len = String.length text in
  let start = ref 0 in
  while
    !start < len
    && (text.[!start] = ' ' || text.[!start] = '\t'
       || text.[!start] = '\n' || text.[!start] = '\r')
  do
    incr start
  done;
  let stop = ref len in
  while
    !stop > !start
    && (text.[!stop - 1] = ' ' || text.[!stop - 1] = '\t'
       || text.[!stop - 1] = '\n' || text.[!stop - 1] = '\r')
  do
    decr stop
  done;
  String.sub text !start (!stop - !start)

(* ---- thread/searchOccurrences ---- *)

let occurrences_page_size = function
  | None -> 50
  | Some limit -> max 1 (min 250 limit)

let occurrences_term_error search_term =
  if trim search_term = "" then
    Some "thread/searchOccurrences requires a non-empty searchTerm"
  else None

(* Visible message text of a stored ThreadItem: userMessage
   text content joined, agentMessage text.  Other item kinds
   carry no visible message occurrence upstream. *)
let visible_text item =
  match J.string_field "type" item with
  | Some "agentMessage" -> J.string_field "text" item
  | Some "userMessage" -> (
      match J.find "content" item with
      | Some (J.Array parts) ->
          let texts =
            List.filter_map
              (fun part ->
                if J.string_field "type" part = Some "text" then
                  J.string_field "text" part
                else None)
              parts
          in
          if texts = [] then None
          else Some (String.concat "\n" texts)
      | _ -> None)
  | _ -> None

let lowercase = String.lowercase_ascii

(* First case-insensitive literal match: (byte offset, byte
   length).  The needle is matched untrimmed upstream (only
   the blank check trims). *)
let find_match ~haystack ~needle =
  let hay = lowercase haystack and ndl = lowercase needle in
  let lh = String.length hay and ln = String.length ndl in
  let rec go i =
    if i + ln > lh then None
    else if String.sub hay i ln = ndl then Some i
    else go (i + 1)
  in
  if ln = 0 then None else go 0

(* UTF-16 code units in text[0..byte_offset): snippet match
   ranges are UTF-16 offsets upstream. *)
let utf16_units text byte_offset =
  let units = ref 0 and i = ref 0 in
  while !i < byte_offset && !i < String.length text do
    let byte = Char.code text.[!i] in
    let width, extra =
      if byte < 0x80 then (1, 0)
      else if byte < 0xE0 then (2, 0)
      else if byte < 0xF0 then (3, 0)
      else (4, 1)
    in
    units := !units + 1 + extra;
    i := !i + width
  done;
  !units

type occurrence = {
  turn_id : string;
  item_id : string;
  snippet : string;
  match_start : int;
  match_end : int;
}

(* Chronological occurrences over (turn_id, item) rows,
   one per visible message item (first match), paged by an
   opaque offset cursor minted here.  A cursor that does
   not parse as an offset rejects like the store's invalid
   cursor. *)
let occurrences_page rows ~search_term ~cursor ~limit =
  let all =
    List.filter_map
      (fun (turn_id, item) ->
        match visible_text item with
        | None -> None
        | Some text -> (
            match find_match ~haystack:text ~needle:search_term with
            | None -> None
            | Some offset ->
                Some
                  {
                    turn_id;
                    item_id =
                      Option.value (J.string_field "id" item)
                        ~default:"";
                    snippet = text;
                    match_start = utf16_units text offset;
                    match_end =
                      utf16_units text
                        (offset + String.length search_term);
                  }))
      rows
  in
  let start =
    match cursor with
    | None -> Ok 0
    | Some cursor -> (
        match int_of_string_opt cursor with
        | Some value when value >= 0 -> Ok value
        | _ -> Error (Printf.sprintf "invalid cursor: %s" cursor))
  in
  match start with
  | Error _ as error -> error
  | Ok start ->
      let page_size = occurrences_page_size limit in
      let total = List.length all in
      let page =
        all
        |> List.filteri (fun i _ -> i >= start && i < start + page_size)
      in
      let next_cursor =
        if start + page_size < total then
          Some (string_of_int (start + page_size))
        else None
      in
      Ok (page, next_cursor)

(* ---- thread/items/read, thread/images/read ---- *)

let item_ids_error item_ids =
  let count = List.length item_ids in
  if count < 1 || count > 100 then
    Some "itemIds must contain 1 to 100 IDs"
  else None

(* deferOutput: Option<ThreadItemOutputDeferral> object with
   bool-default commandExecution / mcpToolCall fields. *)
let defer_output params =
  match J.find "deferOutput" params with
  | None | Some J.Null -> Ok None
  | Some (J.Object _ as value) -> (
      match
        ( bool_default value "commandExecution",
          bool_default value "mcpToolCall" )
      with
      | Ok command_execution, Ok mcp_tool_call ->
          Ok (Some (command_execution, mcp_tool_call))
      | Error message, _ | _, Error message -> Error message)
  | Some _ -> Error (type_error "deferOutput" "an object")

(* Image payload of a stored item at [index]: userMessage
   image content urls in order ({url}), imageGeneration
   result at index 0 ({result}).  sourceKey, when present,
   must match the url/result it identifies. *)
let image_payload item ~index ~source_key =
  let matches_key value =
    match source_key with None -> true | Some key -> key = value
  in
  match J.string_field "type" item with
  | Some "imageGeneration" ->
      if index <> 0 then None
      else (
        match J.string_field "result" item with
        | Some result when matches_key result -> Some (`Result result)
        | _ -> None)
  | Some "userMessage" -> (
      match J.find "content" item with
      | Some (J.Array parts) ->
          let urls =
            List.filter_map
              (fun part ->
                if J.string_field "type" part = Some "image" then
                  J.string_field "url" part
                else None)
              parts
          in
          (match List.nth_opt urls index with
          | Some url when matches_key url -> Some (`Url url)
          | _ -> None)
      | _ -> None)
  | _ -> None

(* ---- thread/inject_items ---- *)

let remote_image_url_error =
  "remote image URLs are not supported; use an inline data URL \
   instead"

let is_remote_image_url url =
  match String.index_opt url ':' with
  | None -> false
  | Some colon ->
      let scheme =
        lowercase (String.sub url 0 colon)
      in
      scheme = "http" || scheme = "https"

(* parse_injected_items: every value must decode as a
   response item (internally tagged on "type"; unknown tags
   land in the Other catch-all, a missing/non-string tag or
   a non-object rejects), then remote image URLs reject.
   Message items additionally need role + content array. *)
let injected_items_error items =
  let rec check index = function
    | [] -> None
    | item :: rest -> (
        let invalid detail =
          Some
            (Printf.sprintf
               "items[%d] is not a valid response item: %s" index
               detail)
        in
        match item with
        | J.Object _ -> (
            match J.string_field "type" item with
            | None -> invalid "missing field `type`"
            | Some "message" -> (
                match
                  ( J.string_field "role" item,
                    J.find "content" item )
                with
                | None, _ -> invalid "missing field `role`"
                | _, Some (J.Array content) ->
                    if
                      List.exists
                        (fun part ->
                          J.string_field "type" part
                          = Some "input_image"
                          &&
                          match J.string_field "image_url" part with
                          | Some url -> is_remote_image_url url
                          | None -> false)
                        content
                    then Some remote_image_url_error
                    else check (index + 1) rest
                | _, _ -> invalid "missing field `content`")
            | Some _ -> check (index + 1) rest)
        | _ -> invalid "expected an object")
  in
  check 0 items

(* ---- thread/shellCommand ---- *)

(* timeoutMs Option<i64>: a non-integer token rejects at
   decode; a negative value is invalid_params upstream. *)
let shell_timeout params =
  match J.find "timeoutMs" params with
  | None | Some J.Null -> Ok None
  | Some (J.Number token) -> (
      match Int64.of_string_opt token with
      | Some value when value >= 0L -> Ok (Some value)
      | Some value ->
          Error
            ( `Invalid_params,
              Printf.sprintf
                "thread/shellCommand timeoutMs must be \
                 non-negative, got %Ld"
                value )
      | None ->
          Error (`Decode, type_error "timeoutMs" "i64"))
  | Some _ -> Error (`Decode, type_error "timeoutMs" "i64")

(* ---- thread/search/cancel ---- *)

(* requestId: required RequestId (string or i64 integer). *)
let search_cancel_request_id params =
  match J.find "requestId" params with
  | None -> Error "missing field `requestId`"
  | Some (J.String _) -> Ok ()
  | Some (J.Number token) ->
      if Option.is_some (Int64.of_string_opt token) then Ok ()
      else Error (type_error "requestId" "a string or integer")
  | Some _ -> Error (type_error "requestId" "a string or integer")

(* ---- thread/backgroundTerminals/list ---- *)

(* paginate_background_terminals cursor: i32 parse with the
   Rust parse-int error wording. *)
let background_cursor params =
  match optional_string params "cursor" with
  | Error _ as error -> error
  | Ok None -> Ok None
  | Ok (Some cursor) ->
      let digits =
        if
          String.length cursor > 0
          && (cursor.[0] = '-' || cursor.[0] = '+')
        then String.sub cursor 1 (String.length cursor - 1)
        else cursor
      in
      if digits = "" then
        Error "invalid cursor: cannot parse integer from empty string"
      else if
        not
          (String.for_all (fun c -> c >= '0' && c <= '9') digits)
      then Error "invalid cursor: invalid digit found in string"
      else
        match Int64.of_string_opt cursor with
        | Some value
          when value >= -2147483648L && value <= 2147483647L ->
            Ok (Some value)
        | _ ->
            Error
              "invalid cursor: number too large to fit in target \
               type"

(* ---- thread/metadata/list ---- *)

let metadata_limit = function
  | None -> 128
  | Some limit -> max 1 (min 128 limit)
