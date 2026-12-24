(* Protocol round 21, part 1: app-server item_builders.rs
   live bodies (T2 protocol, 2026-12-23; transcription
   only, hard rule until 2026-12-24 07:36 CST).

   Upstream: codex-rs/app-server-protocol/src/protocol/
   item_builders.rs (471 lines) -- CommandExecution-
   Presentation::from_raw, review_output_text, build_
   file_change_{approval_request,begin,end}_item,
   build_command_execution_{begin,end}_item,
   command_actions_for_path_uri, build_item_from_
   guardian_event, guardian_auto_approval_review_
   notification, convert_patch_changes, FileUpdate-
   Change::{move_path,move_path_uri,display_paths,
   display_label,diff_body}, format_file_change_diff,
   MOVE_PREFIX, plus the v2/item.rs conversions they
   inline (CommandExecutionStatus/Source, PatchApply-
   Status, GuardianApprovalReviewStatus, AutoReview-
   DecisionSource, CollabAgentState is in part 2).
   Round-20 census named this cluster unnamed in the
   protocol track (appserver track has a partial
   typed transcription; this is the wire-JSON body).

   Representation: core EventMsg payload JSON (snake_
   case, as in Codex_protocol_types) in, ThreadItem-
   Payload / ServerNotification JSON (camelCase,
   type-tagged, as in v2/item.rs) out. Fix round 9:
   PathUri / RegisteredPath qualification runs the
   transcribed Codex_path_uri join/resolve_uri (cwd a
   file:// PathUri string, environment_cwd the core
   {environment_id,path} object, qualified forms env://
   strings); guardian execve parse_command remains the
   modelled delta (caller-supplied parsed_cmd).

   Reuse (iron rule): Codex_json (ococ lib/json.ml
   shape), Codex_protocol_error_state_decisions.redact_secrets,
   Codex_event_payloads review fallback/render +
   duration + guardian action shapes, Codex_approvals
   parsed_command/file_change JSON. ococ has no
   app-server item builders; no dune dependency on
   the ococ library. Constants verbatim (copy-first). *)

module J = Codex_json
module P = Codex_event_payloads
module Sem = Codex_protocol_error_state_decisions

let sandbox_retry_approval_prefix = "sandbox-retry:"
let move_prefix = "\n\nMoved to: "

(* ---------- JSON helpers ---------- *)

let str_field j key = Option.value (J.opt_string j key) ~default:""
let opt_field j key = J.opt_string j key
let i64_field j key = J.int64_or j key 0L

let opt_json = function None -> J.Null | Some v -> v
let opt_str_json = function None -> J.Null | Some s -> J.String s

let set_field j key value =
  match j with
  | J.Object fields ->
      if List.mem_assoc key fields then
        J.Object
          (List.map
             (fun (k, v) -> if k = key then (k, value) else (k, v))
             fields)
      else J.Object (fields @ [ (key, value) ])
  | other -> other

let starts_with prefix s =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

(* ---------- shlex_join (shell-command parse_command.rs) ----------
   shlex::try_join (crate 1.3, bytes::Quoter::quote): NUL
   anywhere fails the whole join and the caller substitutes
   the placeholder verbatim.  Quoting runs the crate's
   chunked strategy search: a chunk stays unquoted while
   every byte is unquoted_ok (alphanumerics plus
   '+' '-' '.' '/' ':' '@' ']' '_'; notably '=' '%' ','
   are NOT unquoted_ok, so http.extraHeader=X-Trace:example
   single-quotes), else single-quoted while no byte is
   '\'' '^' or '\\', else double-quoted while no byte is
   '`' '$' '!' or '^'; a leading '^' forces single-quoted
   for its chunk; when no strategy covers the next byte
   the chunk ends and quoting restarts on the rest.
   Double-quoted chunks backslash-escape '"' and '\\'
   ('$'/'`' never reach them).  Empty renders two single
   quotes.  Fix round 9: the previous '\'' escape spelling
   was not the crate's.  Fix round 17: the safe set was
   Python shlex's (_@%+=:,./-), not the crate's. *)

let shlex_unquoted_ok c =
  (c >= 'a' && c <= 'z')
  || (c >= 'A' && c <= 'Z')
  || (c >= '0' && c <= '9')
  || String.contains "+-./:@]_" c

let shlex_single_quoted_ok c = c <> '\'' && c <> '^' && c <> '\\'

let shlex_double_quoted_ok c =
  c <> '`' && c <> '$' && c <> '!' && c <> '^'

(* (chunk length, strategy) for a prefix of [s] starting at
   [start]; strategy: 0 unquoted, 1 single, 2 double. *)
let shlex_quoting_strategy s start =
  let len = String.length s in
  let prev_ok = ref 0b111 in
  let i = ref start in
  if s.[start] = '^' then begin
    prev_ok := 0b010;
    incr i
  end;
  let stopped = ref false in
  while (not !stopped) && !i < len do
    let c = s.[!i] in
    let cur_ok = ref !prev_ok in
    if Char.code c >= 0x80 then cur_ok := !cur_ok land lnot 0b001
    else begin
      if not (shlex_unquoted_ok c) then
        cur_ok := !cur_ok land lnot 0b001;
      if not (shlex_single_quoted_ok c) then
        cur_ok := !cur_ok land lnot 0b010;
      if not (shlex_double_quoted_ok c) then
        cur_ok := !cur_ok land lnot 0b100
    end;
    if !cur_ok = 0 then stopped := true
    else begin
      prev_ok := !cur_ok;
      incr i
    end
  done;
  let strategy =
    if !prev_ok land 0b001 <> 0 then 0
    else if !prev_ok land 0b010 <> 0 then 1
    else 2
  in
  (!i - start, strategy)

let shlex_quote token =
  if token = "" then "''"
  else
    let buf = Buffer.create (String.length token + 2) in
    let start = ref 0 in
    while !start < String.length token do
      let chunk_len, strategy =
        shlex_quoting_strategy token !start
      in
      let chunk = String.sub token !start chunk_len in
      (match strategy with
       | 0 -> Buffer.add_string buf chunk
       | 1 ->
           Buffer.add_char buf '\'';
           Buffer.add_string buf chunk;
           Buffer.add_char buf '\''
       | _ ->
           Buffer.add_char buf '"';
           String.iter
             (fun c ->
               if c = '"' || c = '\\' then Buffer.add_char buf '\\';
               Buffer.add_char buf c)
             chunk;
           Buffer.add_char buf '"');
      start := !start + chunk_len
    done;
    Buffer.contents buf

let shlex_join tokens =
  if List.exists (fun t -> String.contains t '\000') tokens then
    "<command included NUL byte>"
  else String.concat " " (List.map shlex_quote tokens)

(* ---------- path qualification (PathUri::join) ----------
   Fix round 9: qualification now runs the transcribed
   Codex_path_uri join / RegisteredPath::resolve_uri
   instead of a lexical POSIX approximation, so opaque
   cwd, percent-encoding, Windows conventions, directory
   spellings and unsafe link targets behave as upstream
   (item_builders.rs command_actions_for_path_uri /
   convert_patch_changes). *)

module Path_uri = Codex_path_uri

let is_absolute_path p = starts_with "/" p

(* ExecCommandBeginEvent.cwd is a PathUri (file:///...);
   root-supplied plain absolute paths are accepted as the
   native spelling of the same URI. *)
let path_uri_of_cwd cwd =
  if starts_with "file:" cwd then
    match Path_uri.path_uri_parse cwd with
    | Ok uri -> Some uri
    | Error _ -> None
  else if is_absolute_path cwd then Some (Path_uri.from_abs_path cwd)
  else None

(* cwd.join(path) rendered as LegacyAppPathString, the
   CommandAction::Read path wire form; join failure drops
   the Read action upstream. *)
let path_uri_join cwd path =
  match path_uri_of_cwd cwd with
  | None -> None
  | Some uri -> (
      match Path_uri.join uri path with
      | Ok joined ->
          Some
            (Path_uri.legacy_app_path_string_into_string
               (Path_uri.legacy_app_path_string_of_path_uri joined))
      | Error _ -> None)

(* AbsolutePathBuf::join (guardian from_core_with_cwd):
   an absolute path replaces, a relative path is appended
   without normalization. *)
let absolute_path_buf_join cwd path =
  if is_absolute_path path then path
  else if cwd = "" then path
  else if cwd.[String.length cwd - 1] = '/' then cwd ^ path
  else cwd ^ "/" ^ path

(* RegisteredPath::resolve_uri: environment_cwd is the
   core {environment_id, path} object (path a PathUri
   string); the qualified form is the env:// string.
   Directory spellings, unsupported owners and unsafe
   link targets resolve to None upstream. *)
let qualify_path environment_cwd path =
  match environment_cwd with
  | Some (J.Object _ as obj) -> (
      let environment_id =
        match J.opt_string obj "environment_id" with
        | Some id -> Some id
        | None -> J.opt_string obj "environmentId"
      in
      match (environment_id, J.opt_string obj "path") with
      | Some environment_id, Some root -> (
          match Path_uri.path_uri_parse root with
          | Error _ -> None
          | Ok uri ->
              let registered =
                Path_uri.registered_path_new environment_id uri
              in
              Option.map Path_uri.environment_path_uri_to_string
                (Path_uri.registered_path_resolve_uri registered
                   path))
      | _ -> None)
  | _ -> None

(* ---------- CommandAction projection ---------- *)

(* command_actions_for_path_uri: Read resolves against the
   executor cwd and is dropped on join failure; every command
   string (and Search query) is secret-redacted. *)
let command_actions_for_path_uri parsed_cmd cwd =
  List.filter_map
    (fun parsed ->
      match J.opt_string parsed "type" with
      | Some "read" -> (
          match path_uri_join cwd (str_field parsed "path") with
          | None -> None
          | Some path ->
              Some
                (J.obj
                   [ ("type", J.some (J.String "read"));
                     ( "command",
                       J.some
                         (J.String
                            (Sem.redact_secrets
                               (str_field parsed "cmd"))) );
                     ("name", J.some (J.String (str_field parsed "name")));
                     ("path", J.some (J.String path)) ]))
      | Some "list_files" ->
          Some
            (J.obj
               [ ("type", J.some (J.String "listFiles"));
                 ( "command",
                   J.some
                     (J.String
                        (Sem.redact_secrets (str_field parsed "cmd"))) );
                 ("path", J.some (opt_json (J.find "path" parsed))) ])
      | Some "search" ->
          Some
            (J.obj
               [ ("type", J.some (J.String "search"));
                 ( "command",
                   J.some
                     (J.String
                        (Sem.redact_secrets (str_field parsed "cmd"))) );
                 ( "query",
                   J.some
                     (opt_str_json
                        (Option.map Sem.redact_secrets
                           (J.opt_string parsed "query"))) );
                 ("path", J.some (opt_json (J.find "path" parsed))) ])
      | _ ->
          Some
            (J.obj
               [ ("type", J.some (J.String "unknown"));
                 ( "command",
                   J.some
                     (J.String
                        (Sem.redact_secrets (str_field parsed "cmd"))) )
               ]))
    parsed_cmd

(* CommandAction::from_core_with_cwd (guardian execve path):
   same projection; upstream does not redact here. *)
let command_action_from_core_with_cwd parsed cwd =
  match J.opt_string parsed "type" with
  | Some "read" ->
      let path = absolute_path_buf_join cwd (str_field parsed "path") in
      J.obj
        [ ("type", J.some (J.String "read"));
          ("command", J.some (J.String (str_field parsed "cmd")));
          ("name", J.some (J.String (str_field parsed "name")));
          ("path", J.some (J.String path)) ]
  | Some "list_files" ->
      J.obj
        [ ("type", J.some (J.String "listFiles"));
          ("command", J.some (J.String (str_field parsed "cmd")));
          ("path", J.some (opt_json (J.find "path" parsed))) ]
  | Some "search" ->
      J.obj
        [ ("type", J.some (J.String "search"));
          ("command", J.some (J.String (str_field parsed "cmd")));
          ("query", J.some (opt_json (J.find "query" parsed)));
          ("path", J.some (opt_json (J.find "path" parsed))) ]
  | _ ->
      J.obj
        [ ("type", J.some (J.String "unknown"));
          ("command", J.some (J.String (str_field parsed "cmd"))) ]

(* CommandExecutionPresentation::from_raw *)
type command_execution_presentation = {
  cep_command : string;
  cep_command_actions : J.t list;
}

let command_execution_presentation_from_raw command parsed_cmd cwd =
  { cep_command = Sem.redact_secrets (shlex_join command);
    cep_command_actions = command_actions_for_path_uri parsed_cmd cwd }

(* review_output_text: render, else the fallback verbatim. *)
let review_output_text output =
  match output with
  | None -> P.review_fallback_message
  | Some o -> P.render_review_output_text o

(* ---------- convert_patch_changes / FileUpdateChange ---------- *)

let format_file_change_diff change =
  match J.opt_string change "type" with
  | Some ("add" | "delete") -> str_field change "content"
  | Some "update" -> (
      let diff = str_field change "unified_diff" in
      match J.opt_string change "move_path" with
      | Some path -> diff ^ move_prefix ^ path
      | None -> diff)
  | _ -> ""

(* changes: HashMap<Path,FileChange> JSON object; converted
   list is sorted by path string. pathUri/movePathUri are
   qualified through environment_cwd when present. *)
let convert_patch_changes changes environment_cwd =
  let pairs =
    match changes with J.Object pairs -> pairs | _ -> []
  in
  let converted =
    List.map
      (fun (path, change) ->
        let kind =
          match J.opt_string change "type" with
          | Some "add" ->
              J.obj [ ("type", J.some (J.String "add")) ]
          | Some "delete" ->
              J.obj [ ("type", J.some (J.String "delete")) ]
          | _ ->
              let move_path = J.opt_string change "move_path" in
              J.obj
                [ ("type", J.some (J.String "update"));
                  ("movePath", J.some (opt_str_json move_path));
                  ( "movePathUri",
                    J.some
                      (opt_str_json
                         (Option.bind move_path
                            (qualify_path environment_cwd))) ) ]
        in
        J.obj
          [ ("path", J.some (J.String path));
            ( "pathUri",
              J.some
                (opt_str_json (qualify_path environment_cwd path)) );
            ("kind", J.some kind);
            ( "diff",
              J.some (J.String (format_file_change_diff change)) ) ])
      pairs
  in
  (* upstream sort_by Path::cmp: component-wise, not
     string order (a/b sorts before a-b) *)
  let path_components p =
    String.split_on_char '/' p |> List.filter (fun s -> s <> "")
  in
  List.sort
    (fun a b ->
      List.compare String.compare
        (path_components (str_field a "path"))
        (path_components (str_field b "path")))
    converted

let file_update_change_move_path change =
  match J.find "kind" change with
  | Some kind when J.opt_string kind "type" = Some "update" ->
      J.opt_string kind "movePath"
  | _ -> None

let file_update_change_move_path_uri change =
  match J.find "kind" change with
  | Some kind when J.opt_string kind "type" = Some "update" ->
      J.find "movePathUri" kind
  | _ -> None

(* Path::strip_prefix: component-wise; stripping the
   whole path yields the empty path (displayed empty),
   stripping "/" yields the relative remainder. *)
let strip_prefix_of cwd path =
  let components p =
    String.split_on_char '/' p |> List.filter (fun s -> s <> "")
  in
  let cwd_parts = components cwd and path_parts = components path in
  let rec prefix = function
    | [], rest -> Some rest
    | x :: xs, y :: ys when x = y -> prefix (xs, ys)
    | _ -> None
  in
  if not (is_absolute_path cwd && is_absolute_path path) then None
  else
    match prefix (cwd_parts, path_parts) with
    | Some rest -> Some (String.concat "/" rest)
    | None -> None

let contains_control s =
  let rec go i =
    i < String.length s
    && (Char.code s.[i] < 0x20 || Char.code s.[i] = 0x7f || go (i + 1))
  in
  go 0

(* Rust {:?} for a string (char::escape_debug): quoted,
   escapes for quote, backslash, \n \r \t \0, other Cc /
   DEL and format characters as \u{...}. Fix round 9:
   \0 and DEL were emitted raw / as \u{0} before. *)
let debug_quote s =
  let buf = Buffer.create (String.length s + 2) in
  Buffer.add_char buf '"';
  let n = String.length s in
  let rec go i =
    if i < n then
      match s.[i] with
      | '"' ->
          Buffer.add_string buf "\\\"";
          go (i + 1)
      | '\\' ->
          Buffer.add_string buf "\\\\";
          go (i + 1)
      | '\n' ->
          Buffer.add_string buf "\\n";
          go (i + 1)
      | '\r' ->
          Buffer.add_string buf "\\r";
          go (i + 1)
      | '\t' ->
          Buffer.add_string buf "\\t";
          go (i + 1)
      | '\000' ->
          Buffer.add_string buf "\\0";
          go (i + 1)
      | c when Char.code c < 0x20 || Char.code c = 0x7f ->
          Buffer.add_string buf
            (Printf.sprintf "\\u{%x}" (Char.code c));
          go (i + 1)
      | _ ->
          (* copy one UTF-8 codepoint; escape format chars *)
          let b0 = Char.code s.[i] in
          let len =
            if b0 < 0x80 then 1
            else if b0 < 0xE0 then 2
            else if b0 < 0xF0 then 3
            else 4
          in
          let len = min len (n - i) in
          let cp =
            let acc = ref (b0 land (0x7F lsr len)) in
            for k = 1 to len - 1 do
              acc :=
                (!acc lsl 6) lor (Char.code s.[i + k] land 0x3F)
            done;
            !acc
          in
          if
            (cp >= 0x200B && cp <= 0x200F)
            || (cp >= 0x202A && cp <= 0x202E)
            || cp = 0x2060 || cp = 0xFEFF || cp = 0x00AD
          then
            Buffer.add_string buf (Printf.sprintf "\\u{%x}" cp)
          else Buffer.add_substring buf s i len;
          go (i + len)
  in
  go 0;
  Buffer.add_char buf '"';
  Buffer.contents buf

(* display_paths (item_builders.rs): a rename inherits
   the other end's owner when only one URI is available;
   local URIs shorten against a native-convention cwd;
   arrow/quote/control paths are debug-quoted. pathUri /
   movePathUri are env:// strings on the wire. Fix
   round 9: the previous form expected {environmentId,
   path} objects and invented an env:// rendering. *)
let file_update_change_display_paths change cwd =
  let parse_uri = function
    | Some (J.String s) -> (
        match Path_uri.environment_path_uri_of_string s with
        | Ok uri -> Some uri
        | Error _ -> None)
    | _ -> None
  in
  let path_uri = parse_uri (J.find "pathUri" change) in
  let move_uri =
    parse_uri (file_update_change_move_path_uri change)
  in
  let owner =
    match path_uri with Some _ as some -> some | None -> move_uri
  in
  let display path =
    match cwd with
    | Some dir -> (
        match strip_prefix_of dir path with
        | Some short -> short
        | None -> path)
    | None -> path
  in
  let label path uri =
    match uri with
    | None -> (
        match owner with
        | Some owner ->
            Printf.sprintf "[%s] %s"
              (Path_uri.environment_path_uri_environment_id owner)
              path
        | None -> display path)
    | Some file ->
        let uri = Path_uri.environment_path_uri_path file in
        if
          Path_uri.environment_path_uri_environment_id file
          = "local"
        then
          match
            Path_uri.legacy_app_path_string_from_inferred_path_uri_exact
              uri
          with
          | Some name ->
              let name =
                Path_uri.legacy_app_path_string_into_string name
              in
              if Path_uri.host_str uri = None then display name
              else name
          | None -> Path_uri.environment_path_uri_to_string file
        else Path_uri.environment_path_uri_to_string file
  in
  let paths =
    label (str_field change "path") path_uri
    ::
    (match file_update_change_move_path change with
     | Some p -> [ label p move_uri ]
     | None -> [])
  in
  List.map
    (fun p ->
      (* PathBuf display is lossy: invalid UTF-8 becomes U+FFFD. *)
      let p = J.utf8_lossy p in
      if
        String.contains p '"'
        || contains_control p
        || (let arrow = "\xe2\x86\x92" in
            let rec find i =
              i + 3 <= String.length p
              && (String.sub p i 3 = arrow || find (i + 1))
            in
            find 0)
      then debug_quote p
      else p)
    paths

let file_update_change_display_label change cwd =
  String.concat " \xe2\x86\x92 "
    (file_update_change_display_paths change cwd)

(* diff_body: strip the legacy "\n\nMoved to: <path>" suffix. *)
let file_update_change_diff_body change =
  let diff = str_field change "diff" in
  match file_update_change_move_path change with
  | None -> diff
  | Some path ->
      let suffix = move_prefix ^ path in
      if
        String.length diff >= String.length suffix
        && String.sub diff
             (String.length diff - String.length suffix)
             (String.length suffix)
           = suffix
      then
        String.sub diff 0 (String.length diff - String.length suffix)
      else diff

(* ---------- status/source conversions (v2/item.rs) ---------- *)

let command_execution_status_of_core = function
  | "completed" -> "completed"
  | "failed" -> "failed"
  | "declined" -> "declined"
  | other -> other

let command_execution_source_of_core = function
  | "agent" -> "agent"
  | "user_shell" -> "userShell"
  | "unified_exec_startup" -> "unifiedExecStartup"
  | "unified_exec_interaction" -> "unifiedExecInteraction"
  | other -> other

let patch_apply_status_of_core = function
  | "completed" -> "completed"
  | "failed" -> "failed"
  | "declined" -> "declined"
  | other -> other

(* ---------- ThreadItemPayload builders ---------- *)

let file_change_item payload status =
  J.obj
    [ ("type", J.some (J.String "fileChange"));
      ("id", J.some (J.String (str_field payload "call_id")));
      ( "changes",
        J.some
          (J.Array
             (convert_patch_changes
                (Option.value (J.find "changes" payload)
                   ~default:(J.Object []))
                (J.find "environment_cwd" payload))) );
      ("status", J.some (J.String status)) ]

let build_file_change_approval_request_item payload =
  file_change_item payload "inProgress"

let build_file_change_begin_item payload =
  file_change_item payload "inProgress"

let build_file_change_end_item payload =
  file_change_item payload
    (patch_apply_status_of_core (str_field payload "status"))

let command_execution_item payload status aggregated_output exit_code
    duration_ms presentation =
  J.obj
    [ ("type", J.some (J.String "commandExecution"));
      ("id", J.some (J.String (str_field payload "call_id")));
      ("pluginId", J.some (opt_json (J.find "plugin_id" payload)));
      ("scriptPath", J.some (opt_json (J.find "script_path" payload)));
      ("command", J.some (J.String presentation.cep_command));
      ( "cwd",
        J.some
          (J.String
             (match path_uri_of_cwd (str_field payload "cwd") with
              | Some uri ->
                  Path_uri.legacy_app_path_string_into_string
                    (Path_uri.legacy_app_path_string_of_path_uri uri)
              | None -> str_field payload "cwd")) );
      ("processId", J.some (opt_json (J.find "process_id" payload)));
      ( "source",
        J.some
          (J.String
             (command_execution_source_of_core
                (Option.value (J.opt_string payload "source")
                   ~default:"agent"))) );
      ("status", J.some (J.String status));
      ( "commandActions",
        J.some (J.Array presentation.cep_command_actions) );
      ("aggregatedOutput", J.some (opt_str_json aggregated_output));
      ( "exitCode",
        J.some
          (match exit_code with
           | None -> J.Null
           | Some i -> J.int64 i) );
      ( "durationMs",
        J.some
          (match duration_ms with
           | None -> J.Null
           | Some i -> J.int64 i) ) ]

let presentation_of_payload payload =
  command_execution_presentation_from_raw
    (J.string_list payload "command")
    (J.array_or payload "parsed_cmd")
    (str_field payload "cwd")

let build_command_execution_begin_item payload =
  command_execution_item payload "inProgress" None None None
    (presentation_of_payload payload)

let build_command_execution_end_item payload =
  let aggregated = str_field payload "aggregated_output" in
  let aggregated_output =
    if aggregated = "" then None else Some aggregated
  in
  (* i64::try_from(duration.as_millis()).unwrap_or(i64::MAX) *)
  let duration_ms =
    match J.find "duration" payload with
    | Some d ->
        let secs = J.int64_or d "secs" 0L in
        let nanos = J.int64_or d "nanos" 0L in
        if secs > Int64.div Int64.max_int 1000L then Int64.max_int
        else
          Int64.add (Int64.mul secs 1000L) (Int64.div nanos 1_000_000L)
    | None -> 0L
  in
  command_execution_item payload
    (command_execution_status_of_core (str_field payload "status"))
    aggregated_output
    (Some (i64_field payload "exit_code"))
    (Some duration_ms)
    (presentation_of_payload payload)

(* ---------- guardian builders ---------- *)

(* parse_command(argv) is shell-command's classifier; the
   protocol track has no argv classifier yet, so execve
   actions fall back to the Unknown arm unless the caller
   supplies parsed_cmd in the action JSON (modelled delta,
   registered in the scan registry). *)
let build_item_from_guardian_event assessment status =
  let action =
    Option.value (J.find "action" assessment) ~default:(J.Object [])
  in
  match J.opt_string action "type" with
  | Some "command" ->
      if starts_with sandbox_retry_approval_prefix (str_field assessment "id")
      then None
      else
        Option.map
          (fun id ->
            let command = str_field action "command" in
            J.obj
              [ ("type", J.some (J.String "commandExecution"));
                ("id", J.some (J.String id));
                ( "pluginId",
                  J.some (opt_json (J.find "plugin_id" assessment)) );
                ( "scriptPath",
                  J.some (opt_json (J.find "script_path" assessment)) );
                ("command", J.some (J.String command));
                ("cwd", J.some (J.String (str_field action "cwd")));
                ("processId", J.some J.Null);
                ("source", J.some (J.String "agent"));
                ("status", J.some (J.String status));
                ( "commandActions",
                  J.some
                    (J.Array
                       [ J.obj
                           [ ("type", J.some (J.String "unknown"));
                             ("command", J.some (J.String command)) ]
                       ]) );
                ("aggregatedOutput", J.some J.Null);
                ("exitCode", J.some J.Null);
                ("durationMs", J.some J.Null) ])
          (J.opt_string assessment "target_item_id")
  | Some "execve" ->
      Option.map
        (fun id ->
          let program = str_field action "program" in
          let argv = J.string_list action "argv" in
          let argv =
            if argv = [] then [ program ]
            else program :: List.tl argv
          in
          let command = shlex_join argv in
          let cwd = str_field action "cwd" in
          let parsed = J.array_or action "parsed_cmd" in
          let command_actions =
            if parsed = [] then
              [ J.obj
                  [ ("type", J.some (J.String "unknown"));
                    ("command", J.some (J.String command)) ] ]
            else
              List.map
                (fun p -> command_action_from_core_with_cwd p cwd)
                parsed
          in
          J.obj
            [ ("type", J.some (J.String "commandExecution"));
              ("id", J.some (J.String id));
              ( "pluginId",
                J.some (opt_json (J.find "plugin_id" assessment)) );
              ( "scriptPath",
                J.some (opt_json (J.find "script_path" assessment)) );
              ("command", J.some (J.String command));
              ("cwd", J.some (J.String cwd));
              ("processId", J.some J.Null);
              ("source", J.some (J.String "agent"));
              ("status", J.some (J.String status));
              ("commandActions", J.some (J.Array command_actions));
              ("aggregatedOutput", J.some J.Null);
              ("exitCode", J.some J.Null);
              ("durationMs", J.some J.Null) ])
        (J.opt_string assessment "target_item_id")
  | Some
      ( "write_stdin" | "apply_patch" | "network_access"
      | "mcp_tool_call" | "request_permissions" ) ->
      None
  | _ -> None

let guardian_review_status_of_core = function
  | "in_progress" -> "inProgress"
  | "approved" -> "approved"
  | "denied" -> "denied"
  | "timed_out" -> "timedOut"
  | "aborted" -> "aborted"
  | other -> other

(* guardian_auto_approval_review_notification: InProgress ->
   started, terminal statuses -> completed (completed_at_ms
   falls back to started_at_ms, decision_source to agent);
   empty assessment turn_id falls back to the event turn. *)
let guardian_auto_approval_review_notification conversation_id
    event_turn_id assessment =
  let turn_id =
    let t = str_field assessment "turn_id" in
    if t = "" then event_turn_id else t
  in
  let status = str_field assessment "status" in
  let review =
    J.obj
      [ ( "status",
          J.some (J.String (guardian_review_status_of_core status)) );
        ("riskLevel", J.some (opt_json (J.find "risk_level" assessment)));
        ( "userAuthorization",
          J.some (opt_json (J.find "user_authorization" assessment)) );
        ("rationale", J.some (opt_json (J.find "rationale" assessment)))
      ]
  in
  let base =
    [ ("threadId", J.some (J.String conversation_id));
      ("turnId", J.some (J.String turn_id));
      ("reviewId", J.some (J.String (str_field assessment "id")));
      ( "startedAtMs",
        J.some (J.int64 (i64_field assessment "started_at_ms")) );
      ( "targetItemId",
        J.some (opt_json (J.find "target_item_id" assessment)) );
      ("review", J.some review);
      ("action", J.some (opt_json (J.find "action" assessment))) ]
  in
  if status = "in_progress" then
    ( "item/guardianApprovalReview/started",
      J.obj base )
  else
    let completed_at_ms =
      match J.opt_int64 assessment "completed_at_ms" with
      | Some v -> v
      | None -> i64_field assessment "started_at_ms"
    in
    ( "item/guardianApprovalReview/completed",
      J.obj
        (base
        @ [ ("completedAtMs", J.some (J.int64 completed_at_ms));
            ( "decisionSource",
              J.some
                (J.String
                   (Option.value
                      (J.opt_string assessment "decision_source")
                      ~default:"agent")) ) ]) )
