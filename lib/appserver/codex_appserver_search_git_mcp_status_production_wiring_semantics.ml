(* Completeness deepening round 74 (appserver line, dispatch
   round 73): blocked-arm re-audit plus the search / git /
   MCP-status / config-write production-arm wiring layer.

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
   registry (basis deepening66+...+74): re-scan each arm on
   a native windows/macOS host and only then convert.

   Wiring layer: these production arms answered fail-open
   (empty success, fabricated shape, silently dropped input
   or a side effect surviving a rejected write) while
   their decision cores sat unwired:
   - fuzzyFileSearch treated a missing query/roots as
     ""/[cwd] and an empty query matched every file;
     upstream decodes required query + roots (Vec<String>,
     cancellationToken optional) and an empty query answers
     no files.  sessionStart registered an empty/missing
     sessionId; upstream rejects "sessionId must not be
     empty" before starting the session.  sessionUpdate on
     an unknown session fabricated a cwd search and a
     sessionUpdated notification; upstream rejects "fuzzy
     file search session not found: {session_id}" and
     notifies nothing.  sessionStop stays idempotent for
     unknown ids upstream, but sessionId is required.
   - gitDiffToRemote defaulted cwd and answered
     {sha: "", diff: ""} outside a repo; upstream requires
     cwd, computes the closest remote sha (current/default/
     containing branch ancestry, origin first) plus the diff
     against it including untracked files, and any failure
     rejects invalid_request "failed to compute git diff to
     remote for cwd: {cwd:?}".
   - mcpServerStatus/list ignored threadId, accepted
     environmentId alone, mapped an invalid cursor to 0,
     paged past the total and let limit 0 empty the page;
     upstream loads the named thread first (ThreadId parse,
     "thread not found: {id}"), rejects environmentId
     without serverName+threadId ("environmentId requires
     serverName and threadId"), parses the cursor as usize
     ("invalid cursor: {cursor}", "cursor {start} exceeds
     total MCP servers {total}"), clamps limit to at least
     1 and pages over sorted, deduped server keys.
   - config/value/write and config/batchWrite silently
     dropped malformed edits (missing keyPath/value,
     non-array edits, unknown mergeStrategy defaulted to
     replace) and recorded the runtime config override
     before apply_edits ran, so a rejected write (version
     conflict, readonly layer, typed validation) still
     mutated live config; upstream decodes required
     keyPath/value/mergeStrategy (replace|upsert) per edit
     and a failed write changes nothing.
   - mcpServer/event/stream/stop answered empty success
     with no subscriptionId; the field is required
     (stopping an unknown id stays a no-op upstream).
   Live file-search indexing, git timeouts/fsmonitor
   handling, MCP discovery and config reload fan-out stay
   behind these decisions.  Overlap registered only: ococ
   has no app-server search/git/mcp-status surface; no
   ococ code linked. *)

module J = Codex_json

let blocked_count = 14
let blocked_windows_count = 13
let blocked_macos_count = 1
let blocked_converted_this_round = 0

let transcribed_modules =
  [
    ("app-server/src/request_processors/search.rs", 136);
    ("app-server/src/fuzzy_file_search.rs", 286);
    ("app-server/src/request_processors/git_processor.rs", 36);
    ("git-utils/src/info.rs", 1167);
    ("app-server/src/request_processors/mcp_processor.rs", 957);
    ("app-server/src/request_processors/mcp_event_stream.rs", 335);
    ("app-server/src/request_processors/config_processor.rs", 1660);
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

(* Vec<String> roots: required, every entry a string; a
   non-string entry is a decode error upstream, never a
   silently dropped root. *)
let required_string_list params name =
  match J.find name params with
  | None -> Error (Printf.sprintf "missing field `%s`" name)
  | Some (J.Array items) ->
      let rec go acc = function
        | [] -> Ok (List.rev acc)
        | J.String value :: rest -> go (value :: acc) rest
        | _ :: _ -> Error (type_error name "a sequence of strings")
      in
      go [] items
  | Some _ -> Error (type_error name "a sequence")

(* search.rs session_start: empty sessionId rejects before
   the session is started or registered. *)
let fuzzy_session_start_error session_id =
  if session_id = "" then Some "sessionId must not be empty" else None

let fuzzy_session_not_found_error session_id =
  Printf.sprintf "fuzzy file search session not found: %s" session_id

(* git_processor.rs: PathBuf Debug formatting (quoted). *)
let git_diff_error cwd =
  Printf.sprintf "failed to compute git diff to remote for cwd: %S" cwd

(* mcp_processor.rs status_page: cursor is a usize decimal
   (Rust parse: optional leading '+', digits only, overflow
   rejects), start past the total rejects, limit clamps to
   at least 1, nextCursor only while a further key remains.
   Returns (start, end_exclusive, next_cursor). *)
let parse_usize_cursor cursor =
  let digits =
    if String.length cursor > 0 && cursor.[0] = '+' then
      String.sub cursor 1 (String.length cursor - 1)
    else cursor
  in
  if
    digits = ""
    || not
         (String.for_all (fun c -> c >= '0' && c <= '9') digits)
  then None
  else int_of_string_opt digits

let status_page ~total ~cursor ~limit =
  let start =
    match cursor with
    | None -> Ok 0
    | Some cursor -> (
        match parse_usize_cursor cursor with
        | Some start -> Ok start
        | None -> Error (Printf.sprintf "invalid cursor: %s" cursor))
  in
  match start with
  | Error _ as error -> error
  | Ok start when start > total ->
      Error
        (Printf.sprintf "cursor %d exceeds total MCP servers %d" start
           total)
  | Ok start ->
      let effective_limit =
        match limit with None -> total | Some limit -> max 1 limit
      in
      let end_exclusive = min total (start + effective_limit) in
      let next_cursor =
        if end_exclusive < total then Some (string_of_int end_exclusive)
        else None
      in
      Ok (start, end_exclusive, next_cursor)

let environment_id_gate_error ~environment_id ~server_name ~thread_id =
  match (environment_id, server_name, thread_id) with
  | Some _, None, _ | Some _, _, None ->
      Some "environmentId requires serverName and threadId"
  | _ -> None

(* ConfigEdit decode (v2/config.rs): keyPath, value and
   mergeStrategy (replace|upsert) are all required; an
   unknown strategy is a decode error, never a silent
   replace.  Returns (key_path, value, merge_strategy). *)
let config_edit_of_json edit =
  match required_string edit "keyPath" with
  | Error _ as error -> error
  | Ok key_path -> (
      match J.find "value" edit with
      | None -> Error "missing field `value`"
      | Some value -> (
          match required_string edit "mergeStrategy" with
          | Error _ as error -> error
          | Ok ("replace" | "upsert" as strategy) ->
              Ok (key_path, value, strategy)
          | Ok other ->
              Error
                (Printf.sprintf
                   "unknown variant `%s`, expected `replace` or \
                    `upsert`"
                   other)))
