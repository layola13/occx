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
   type-tagged, as in v2/item.rs) out. PathUri /
   RegisteredPath qualification is modelled: cwd is
   carried as its string form; qualify resolves a
   relative path against it lexically (POSIX join +
   dot-segment normalization) and returns None for
   opaque/non-UTF8 shapes, mirroring join() failure
   dropping Read actions. EnvironmentPathUri values
   are {environmentId,path} objects when present in
   input, plain strings otherwise (modelled delta).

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
   shlex::try_join: NUL anywhere fails the whole join and the
   caller substitutes the placeholder verbatim. Quoting follows
   the shlex crate: bare when every byte is in the safe set,
   otherwise single-quoted with '\'' escapes; empty -> ''. *)

let shlex_safe_byte c =
  (c >= 'a' && c <= 'z')
  || (c >= 'A' && c <= 'Z')
  || (c >= '0' && c <= '9')
  || String.contains "_@%+=:,./-" c

let shlex_quote token =
  if token <> "" && String.for_all shlex_safe_byte token then token
  else
    let buf = Buffer.create (String.length token + 2) in
    Buffer.add_char buf '\'';
    String.iter
      (fun c ->
        if c = '\'' then Buffer.add_string buf "'\\''"
        else Buffer.add_char buf c)
      token;
    Buffer.add_char buf '\'';
    Buffer.contents buf

let shlex_join tokens =
  if List.exists (fun t -> String.contains t '\000') tokens then
    "<command included NUL byte>"
  else String.concat " " (List.map shlex_quote tokens)

(* ---------- path qualification (modelled PathUri::join) ---------- *)

let is_absolute_path p = starts_with "/" p

let normalize_posix p =
  let absolute = is_absolute_path p in
  let parts = String.split_on_char '/' p in
  let rec go acc = function
    | [] -> List.rev acc
    | "" :: rest | "." :: rest -> go acc rest
    | ".." :: rest -> (
        match acc with
        | [] -> if absolute then go [] rest else go [ ".." ] rest
        | ".." :: _ -> go (".." :: acc) rest
        | _ :: tl -> go tl rest)
    | part :: rest -> go (part :: acc) rest
  in
  let joined = String.concat "/" (go [] parts) in
  if absolute then "/" ^ joined
  else if joined = "" then "."
  else joined

(* cwd.join(path): absolute path replaces; opaque cwd (env://
   or non-path scheme) fails, dropping the Read action upstream. *)
let path_uri_join cwd path =
  if String.contains cwd '\000' || String.contains path '\000' then
    None
  else if is_absolute_path path then Some (normalize_posix path)
  else if cwd = "" || String.contains cwd ':' && not (starts_with "/" cwd)
  then None
  else Some (normalize_posix (cwd ^ "/" ^ path))

(* RegisteredPath::resolve_uri, modelled: environment_cwd is
   {environmentId,path} or a plain path string in input JSON;
   result is the qualified path string (see header delta). *)
let qualify_path environment_cwd path =
  match environment_cwd with
  | None -> None
  | Some (J.String root) -> path_uri_join root path
  | Some obj -> (
      match J.opt_string obj "path" with
      | Some root -> path_uri_join root path
      | None -> None)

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
      let path =
        Option.value
          (path_uri_join cwd (str_field parsed "path"))
          ~default:(str_field parsed "path")
      in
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
  List.sort
    (fun a b -> String.compare (str_field a "path") (str_field b "path"))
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

let strip_prefix_of cwd path =
  let cwd =
    if cwd <> "" && cwd.[String.length cwd - 1] = '/' then
      String.sub cwd 0 (String.length cwd - 1)
    else cwd
  in
  if path = cwd then Some "."
  else if starts_with (cwd ^ "/") path then
    Some
      (String.sub path (String.length cwd + 1)
         (String.length path - String.length cwd - 1))
  else None

let contains_control s =
  let rec go i =
    i < String.length s
    && (Char.code s.[i] < 0x20 || Char.code s.[i] = 0x7f || go (i + 1))
  in
  go 0

(* Rust {:?} for a path string: quoted, escapes for quote,
   backslash and control chars (modelled). *)
let debug_quote s =
  let buf = Buffer.create (String.length s + 2) in
  Buffer.add_char buf '"';
  String.iter
    (fun c ->
      match c with
      | '"' -> Buffer.add_string buf "\\\""
      | '\\' -> Buffer.add_string buf "\\\\"
      | '\n' -> Buffer.add_string buf "\\n"
      | '\r' -> Buffer.add_string buf "\\r"
      | '\t' -> Buffer.add_string buf "\\t"
      | c when Char.code c < 0x20 ->
          Buffer.add_string buf (Printf.sprintf "\\u{%x}" (Char.code c))
      | c -> Buffer.add_char buf c)
    s;
  Buffer.add_char buf '"';
  Buffer.contents buf

(* display_paths: rename inherits the other end's owner when
   only one URI is available; local URIs shorten against a
   native-convention cwd; arrow/quote/control paths are
   debug-quoted. URI values modelled as strings or
   {environmentId,path} objects (see header). *)
let file_update_change_display_paths change cwd =
  let uri_env = function
    | Some (J.Object _ as o) -> J.opt_string o "environmentId"
    | _ -> None
  in
  let uri_path = function
    | Some (J.String s) -> Some s
    | Some (J.Object _ as o) -> J.opt_string o "path"
    | _ -> None
  in
  let path_uri = J.find "pathUri" change in
  let move_uri = file_update_change_move_path_uri change in
  let owner = match path_uri with Some (J.Null) | None -> move_uri | some -> some in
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
    | None | Some J.Null -> (
        match uri_env owner with
        | Some env -> Printf.sprintf "[%s] %s" env path
        | None -> display path)
    | some -> (
        match (uri_env some, uri_path some) with
        | Some "local", Some p -> display p
        | Some _, Some p ->
            (* foreign environment: full env:// rendering *)
            Printf.sprintf "env://%s%s"
              (Option.value (uri_env some) ~default:"")
              (if starts_with "/" p then p else "/" ^ p)
        | _, Some p -> display p
        | _, None -> display path)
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
      ("cwd", J.some (J.String (str_field payload "cwd")));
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
