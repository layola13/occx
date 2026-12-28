(* Approval request/decision types (OCCX-007).
   Upstream: codex-rs/protocol/src/approvals.rs,
             codex-rs/protocol/src/protocol.rs (ReviewDecision, FileChange).
   Depth: additional_permissions typed as
   Codex_models.additional_permission_profile (models.rs), parsed_cmd
   typed as ParsedCommand (parse_command.rs) below. Reuse: none. *)

module J = Codex_json
module Models = Codex_models

(* Sandbox full-logic scan (round 54): serde reports a
   duplicated known field instead of first-spelling-wins. *)
let check_no_duplicate_fields j names =
  match j with
  | J.Object fields -> (
      match
        List.find_opt
          (fun name ->
            List.length (List.filter (fun (k, _) -> k = name) fields)
            > 1)
          names
      with
      | Some name -> Error ("duplicate field `" ^ name ^ "`")
      | None -> Ok ())
  | _ -> Ok ()

(* ExecPolicyAmendment: serde transparent over Vec<String> *)
type exec_policy_amendment = { command : string list }

let exec_policy_amendment_to_json a =
  J.Array (List.map (fun s -> J.String s) a.command)

(* serde Vec<String>: a non-string element is an error,
   never silently dropped (round 48 negative probe). *)
let exec_policy_amendment_of_json = function
  | J.Array xs ->
      if List.for_all (fun x -> J.as_string x <> None) xs then
        Ok { command = List.filter_map J.as_string xs }
      else Error "exec_policy_amendment: expected array of strings"
  | _ -> Error "exec_policy_amendment: expected array of strings"

(* NetworkApprovalProtocol / Context (approvals.rs, snake_case;
   https aliases https_connect, http-connect) *)
type network_approval_protocol = Proto_http | Proto_https | Proto_socks5_tcp | Proto_socks5_udp

let network_approval_protocol_to_string = function
  | Proto_http -> "http"
  | Proto_https -> "https"
  | Proto_socks5_tcp -> "socks5_tcp"
  | Proto_socks5_udp -> "socks5_udp"

let network_approval_protocol_of_string = function
  | "http" -> Ok Proto_http
  | "https" | "https_connect" | "http-connect" -> Ok Proto_https
  | "socks5_tcp" -> Ok Proto_socks5_tcp
  | "socks5_udp" -> Ok Proto_socks5_udp
  | s -> Error (Printf.sprintf "unknown network approval protocol: %s" s)

type network_approval_context = { host : string; protocol : network_approval_protocol }

let network_approval_context_to_json c =
  J.obj
    [
      ("host", J.some (J.String c.host));
      ( "protocol",
        J.some (J.String (network_approval_protocol_to_string c.protocol)) );
    ]

(* Strict serde form (round 49): host/protocol are required
   strings; a missing or wrong-typed field is an Error,
   not an exception escaping the codec. *)
let network_approval_context_of_json j =
  match check_no_duplicate_fields j [ "host"; "protocol" ] with
  | Error e -> Error e
  | Ok () -> (
  match (J.find "host" j, J.find "protocol" j) with
  | Some (J.String host), Some (J.String protocol) ->
      Result.map
        (fun protocol -> { host; protocol })
        (network_approval_protocol_of_string protocol)
  | None, _ -> Error "missing field `host`"
  | _, None -> Error "missing field `protocol`"
  | Some _, _ -> Error "invalid type for `host`, expected a string")

(* NetworkPolicyRuleAction / NetworkPolicyAmendment (approvals.rs).
   Amendment shape verified from ReviewDecision usage; fields host/action. *)
type network_policy_rule_action = Rule_allow | Rule_deny

let network_policy_rule_action_to_string = function
  | Rule_allow -> "allow"
  | Rule_deny -> "deny"

type network_policy_amendment = { host : string; action : network_policy_rule_action }

let network_policy_amendment_to_json a =
  J.obj
    [
      ("host", J.some (J.String a.host));
      ("action", J.some (J.String (network_policy_rule_action_to_string a.action)));
    ]

(* NetworkPolicyAmendment { host, action } (approvals.rs):
   both fields required, action is exactly allow|deny. An
   unknown action must never degrade to Rule_allow
   (round 48 negative probe: fail-open). *)
let network_policy_amendment_of_json j =
  match check_no_duplicate_fields j [ "host"; "action" ] with
  | Error e -> Error e
  | Ok () -> (
  match (J.opt_string j "host", J.opt_string j "action") with
  | Some host, Some "allow" -> Ok { host; action = Rule_allow }
  | Some host, Some "deny" -> Ok { host; action = Rule_deny }
  | None, _ -> Error "network_policy_amendment: missing field `host`"
  | _, Some other ->
      Error
        (Printf.sprintf
           "network_policy_amendment: unknown variant `%s` for action" other)
  | _, None -> Error "network_policy_amendment: missing field `action`")

(* ReviewDecision (protocol.rs, snake_case externally tagged) *)
type review_decision =
  | Approved
  | Approved_execpolicy_amendment of {
      proposed_execpolicy_amendment : exec_policy_amendment;
    }
  | Approved_for_session
  | Approved_mcp_policy_amendment
  | Network_policy_amendment of { network_policy_amendment : network_policy_amendment }
  | Denied of { rejection : string }
  | Timed_out
  | Abort

(* upstream Default: Denied { rejection: "denied" } *)
let review_decision_default = Denied { rejection = "denied" }
let review_decision_denied rejection = Denied { rejection }

let review_decision_to_json = function
  | Approved -> J.String "approved"
  | Approved_for_session -> J.String "approved_for_session"
  | Approved_mcp_policy_amendment -> J.String "approved_mcp_policy_amendment"
  | Timed_out -> J.String "timed_out"
  | Abort -> J.String "abort"
  | Approved_execpolicy_amendment { proposed_execpolicy_amendment } ->
      J.obj
        [
          ( "approved_execpolicy_amendment",
            J.some
              (J.obj
                 [
                   ( "proposed_execpolicy_amendment",
                     J.some (exec_policy_amendment_to_json proposed_execpolicy_amendment) );
                 ]) );
        ]
  | Network_policy_amendment { network_policy_amendment } ->
      J.obj
        [
          ( "network_policy_amendment",
            J.some
              (J.obj
                 [
                   ( "network_policy_amendment",
                     J.some (network_policy_amendment_to_json network_policy_amendment) );
                 ]) );
        ]
  | Denied { rejection } ->
      J.obj
        [
          ( "denied",
            J.some (J.obj [ ("rejection", J.some (J.String rejection)) ]) );
        ]

let review_decision_of_json = function
  | J.String "approved" -> Ok Approved
  | J.String "approved_for_session" -> Ok Approved_for_session
  | J.String "approved_mcp_policy_amendment" -> Ok Approved_mcp_policy_amendment
  | J.String "timed_out" -> Ok Timed_out
  | J.String "abort" -> Ok Abort
  | J.Object fields when List.length fields <> 1 ->
      (* externally tagged: exactly one variant key *)
      Error "review_decision: unknown object shape"
  | J.Object _ as j -> (
      match J.find "approved_execpolicy_amendment" j with
      | Some inner -> (
          match J.find "proposed_execpolicy_amendment" inner with
          | Some a -> (
              match exec_policy_amendment_of_json a with
              | Ok proposed_execpolicy_amendment ->
                  Ok (Approved_execpolicy_amendment { proposed_execpolicy_amendment })
              | Error e -> Error e)
          | None -> Error "review_decision: missing proposed_execpolicy_amendment")
      | None -> (
          match J.find "network_policy_amendment" j with
          | Some inner -> (
              match J.find "network_policy_amendment" inner with
              | Some a -> (
                  match network_policy_amendment_of_json a with
                  | Ok network_policy_amendment ->
                      Ok (Network_policy_amendment { network_policy_amendment })
                  | Error e -> Error e)
              | None -> Error "review_decision: missing network_policy_amendment")
          | None -> (
              match J.find "denied" j with
              | Some inner -> (
                  (* Denied { rejection: String } is required
                     upstream; no serde default. *)
                  match J.opt_string inner "rejection" with
                  | Some rejection -> Ok (Denied { rejection })
                  | None ->
                      Error "review_decision: missing field `rejection`")
              | None -> Error "review_decision: unknown object shape")))
  | _ -> Error "review_decision: expected string or object"

(* upstream ReviewDecision::to_opaque_string *)
let review_decision_to_opaque_string = function
  | Approved -> "approved"
  | Approved_execpolicy_amendment _ -> "approved_with_amendment"
  | Approved_for_session -> "approved_for_session"
  | Approved_mcp_policy_amendment -> "approved_mcp_policy_amendment"
  | Network_policy_amendment { network_policy_amendment } -> (
      match network_policy_amendment.action with
      | Rule_allow -> "approved_with_network_policy_allow"
      | Rule_deny -> "denied_with_network_policy_deny")
  | Denied _ -> "denied"
  | Timed_out -> "timed_out"
  | Abort -> "abort"

(* strum Display (protocol.rs): no serialize_all, so variant
   names verbatim (payloads ignored), unlike the snake_case
   serde wire and to_opaque_string above. *)
let review_decision_display = function
  | Approved -> "Approved"
  | Approved_execpolicy_amendment _ -> "ApprovedExecpolicyAmendment"
  | Approved_for_session -> "ApprovedForSession"
  | Approved_mcp_policy_amendment -> "ApprovedMcpPolicyAmendment"
  | Network_policy_amendment _ -> "NetworkPolicyAmendment"
  | Denied _ -> "Denied"
  | Timed_out -> "TimedOut"
  | Abort -> "Abort"

(* FileChange (protocol.rs, tag="type", snake_case) *)
type file_change =
  | File_add of { content : string }
  | File_delete of { content : string }
  | File_update of { unified_diff : string; move_path : string option }

let file_change_to_json = function
  | File_add { content } ->
      J.obj [ ("type", J.some (J.String "add")); ("content", J.some (J.String content)) ]
  | File_delete { content } ->
      J.obj
        [ ("type", J.some (J.String "delete")); ("content", J.some (J.String content)) ]
  | File_update { unified_diff; move_path } ->
      J.obj
        [
          ("type", J.some (J.String "update"));
          ("unified_diff", J.some (J.String unified_diff));
          ( "move_path",
            J.some (match move_path with None -> J.Null | Some s -> J.String s) );
        ]

(* Strict serde form (round 49): content/unified_diff are
   required strings, move_path is Option<PathBuf>. *)
let file_change_of_json j =
  let required name =
    match J.find name j with
    | Some (J.String v) -> Ok v
    | None -> Error ("missing field `" ^ name ^ "`")
    | Some _ ->
        Error ("invalid type for `" ^ name ^ "`, expected a string")
  in
  let dup names =
    match check_no_duplicate_fields j names with
    | Ok () -> None
    | Error e -> Some e
  in
  match J.opt_string j "type" with
  | Some "add" -> (
      match dup [ "type"; "content" ] with
      | Some e -> Error e
      | None ->
          Result.map (fun content -> File_add { content }) (required "content"))
  | Some "delete" -> (
      match dup [ "type"; "content" ] with
      | Some e -> Error e
      | None ->
          Result.map
            (fun content -> File_delete { content })
            (required "content"))
  | Some "update" -> (
      match dup [ "type"; "unified_diff"; "move_path" ] with
      | Some e -> Error e
      | None -> (
      match (required "unified_diff", J.find "move_path" j) with
      | Ok unified_diff, (None | Some J.Null) ->
          Ok (File_update { unified_diff; move_path = None })
      | Ok unified_diff, Some (J.String move_path) ->
          Ok (File_update { unified_diff; move_path = Some move_path })
      | Ok _, Some _ ->
          Error "invalid type for `move_path`, expected a string"
      | Error e, _ -> Error e))
  | Some other -> Error (Printf.sprintf "unknown file change type: %s" other)
  | None -> Error "file_change: missing type"


(* ParsedCommand (parse_command.rs, tag="type", snake_case) *)
type parsed_command =
  | Parsed_read of { cmd : string; name : string; path : string }
  | Parsed_list_files of { cmd : string; path : string option }
  | Parsed_search of { cmd : string; query : string option; path : string option }
  | Parsed_unknown of { cmd : string }

let parsed_command_cmd = function
  | Parsed_read { cmd; _ } | Parsed_list_files { cmd; _ }
  | Parsed_search { cmd; _ } | Parsed_unknown { cmd } -> cmd

let parsed_command_to_json = function
  | Parsed_read { cmd; name; path } ->
      J.obj [ ("type", J.some (J.String "read"));
              ("cmd", J.some (J.String cmd));
              ("name", J.some (J.String name));
              ("path", J.some (J.String path)) ]
  | Parsed_list_files { cmd; path } ->
      J.obj [ ("type", J.some (J.String "list_files"));
              ("cmd", J.some (J.String cmd));
              ("path", J.some (match path with None -> J.Null | Some p -> J.String p)) ]
  | Parsed_search { cmd; query; path } ->
      J.obj [ ("type", J.some (J.String "search"));
              ("cmd", J.some (J.String cmd));
              ("query", J.some (match query with None -> J.Null | Some q -> J.String q));
              ("path", J.some (match path with None -> J.Null | Some p -> J.String p)) ]
  | Parsed_unknown { cmd } ->
      J.obj [ ("type", J.some (J.String "unknown"));
              ("cmd", J.some (J.String cmd)) ]

(* Strict serde form (round 49, duplicate fields round 84):
   cmd/name/path are required
   strings where the variant carries them; optional fields
   may be absent or null but not wrong-typed. *)
let parsed_command_of_json j =
  let required name =
    match J.find name j with
    | Some (J.String v) -> Ok v
    | None -> Error ("missing field `" ^ name ^ "`")
    | Some _ ->
        Error ("invalid type for `" ^ name ^ "`, expected a string")
  in
  let optional name =
    match J.find name j with
    | None | Some J.Null -> Ok None
    | Some (J.String v) -> Ok (Some v)
    | Some _ ->
        Error ("invalid type for `" ^ name ^ "`, expected a string")
  in
  match
    check_no_duplicate_fields j [ "type"; "cmd"; "name"; "path"; "query" ]
  with
  | Error e -> Error e
  | Ok () -> (
  match J.opt_string j "type" with
  | Some "read" -> (
      match (required "cmd", required "name", required "path") with
      | Ok cmd, Ok name, Ok path -> Ok (Parsed_read { cmd; name; path })
      | Error e, _, _ | _, Error e, _ | _, _, Error e -> Error e)
  | Some "list_files" -> (
      match (required "cmd", optional "path") with
      | Ok cmd, Ok path -> Ok (Parsed_list_files { cmd; path })
      | Error e, _ | _, Error e -> Error e)
  | Some "search" -> (
      match (required "cmd", optional "query", optional "path") with
      | Ok cmd, Ok query, Ok path ->
          Ok (Parsed_search { cmd; query; path })
      | Error e, _, _ | _, Error e, _ | _, _, Error e -> Error e)
  | Some "unknown" ->
      Result.map (fun cmd -> Parsed_unknown { cmd }) (required "cmd")
  | Some other ->
      Error ("unknown variant `" ^ other
             ^ "`, expected one of `read`, `list_files`, `search`, `unknown`")
  | None -> Error "parsed_command: missing field `type`")

(* ExecApprovalKind (approvals.rs, snake_case, default command) *)
type exec_approval_kind = Approval_command | Approval_human_command | Approval_write_stdin

let exec_approval_kind_to_string = function
  | Approval_command -> "command"
  | Approval_human_command -> "human_command"
  | Approval_write_stdin -> "write_stdin"

let exec_approval_kind_of_string = function
  | "command" -> Approval_command
  | "human_command" -> Approval_human_command
  | "write_stdin" -> Approval_write_stdin
  | _ -> Approval_command

let sandbox_retry_approval_prefix = "sandbox-retry:"

(* ExecApprovalRequestEvent (approvals.rs). model_context is serde(skip)
   upstream, not represented. environment_id serializes as environmentId. *)
type exec_approval_request_event = {
  kind : exec_approval_kind;
  call_id : string;
  plugin_id : string option;
  script_path : string option;
  approval_id : string option;
  turn_id : string;
  environment_id : string option;
  started_at_ms : int64;
  command : string list;
  cwd : string;
  reason : string option;
  network_approval_context : network_approval_context option;
  proposed_execpolicy_amendment : exec_policy_amendment option;
  proposed_network_policy_amendments : network_policy_amendment list option;
  additional_permissions : Models.additional_permission_profile option;
  available_decisions : review_decision list option;
  parsed_cmd : parsed_command list;
}

let exec_approval_request_to_json e =
  J.obj
    [
      ("kind", J.some (J.String (exec_approval_kind_to_string e.kind)));
      ("call_id", J.some (J.String e.call_id));
      ("plugin_id", J.opt (fun s -> J.String s) e.plugin_id);
      ("script_path", J.opt (fun s -> J.String s) e.script_path);
      ("approval_id", J.opt (fun s -> J.String s) e.approval_id);
      ("turn_id", J.some (J.String e.turn_id));
      ("environmentId", J.opt (fun s -> J.String s) e.environment_id);
      ("started_at_ms", J.some (J.int64 e.started_at_ms));
      ("command", J.some (J.Array (List.map (fun s -> J.String s) e.command)));
      ("cwd", J.some (J.String e.cwd));
      ("reason", J.opt (fun s -> J.String s) e.reason);
      ( "network_approval_context",
        J.opt network_approval_context_to_json e.network_approval_context );
      ( "proposed_execpolicy_amendment",
        J.opt exec_policy_amendment_to_json e.proposed_execpolicy_amendment );
      ( "proposed_network_policy_amendments",
        J.opt
          (fun xs -> J.Array (List.map network_policy_amendment_to_json xs))
          e.proposed_network_policy_amendments );
      ("additional_permissions", J.opt Models.additional_profile_to_json e.additional_permissions);
      ( "available_decisions",
        J.opt
          (fun xs -> J.Array (List.map review_decision_to_json xs))
          e.available_decisions );
      ("parsed_cmd", J.some (J.Array (List.map parsed_command_to_json e.parsed_cmd)));
    ]

(* Strict serde form (round 49 negative probes): kind is
   #[serde(default)] only when absent -- an unknown spelling
   (e.g. a near-miss human_command, which upstream requires
   a fresh human decision for) is an error, never degraded
   to command. Required fields (call_id, started_at_ms,
   command, cwd, parsed_cmd) must be present and correctly
   typed; a present-but-invalid nested constraint object
   (amendment, decision, additional permissions) is an
   error, never silently dropped. *)
let exec_approval_request_of_json j =
  let ( let* ) = Result.bind in
  let required_string name =
    match J.find name j with
    | Some (J.String v) -> Ok v
    | None -> Error ("missing field `" ^ name ^ "`")
    | Some _ ->
        Error ("invalid type for `" ^ name ^ "`, expected a string")
  in
  let optional_string name =
    match J.find name j with
    | None | Some J.Null -> Ok None
    | Some (J.String v) -> Ok (Some v)
    | Some _ ->
        Error ("invalid type for `" ^ name ^ "`, expected a string")
  in
  let default_string name =
    match J.find name j with
    | None -> Ok ""
    | Some (J.String v) -> Ok v
    | Some _ ->
        Error ("invalid type for `" ^ name ^ "`, expected a string")
  in
  let optional_map name f =
    match J.find name j with
    | None | Some J.Null -> Ok None
    | Some v -> Result.map (fun x -> Some x) (f v)
  in
  let optional_list name f =
    match J.find name j with
    | None | Some J.Null -> Ok None
    | Some (J.Array xs) ->
        let rec go acc = function
          | [] -> Ok (Some (List.rev acc))
          | x :: rest -> (
              match f x with
              | Ok v -> go (v :: acc) rest
              | Error e -> Error e)
        in
        go [] xs
    | Some _ ->
        Error ("invalid type for `" ^ name ^ "`, expected a sequence")
  in
  (* rename environmentId, alias environment_id: serde reports
     a duplicate field when both spellings appear (round 34;
     previously the canonical name silently won) *)
  match
    check_no_duplicate_fields j
      [ "kind"; "call_id"; "plugin_id"; "script_path"; "approval_id";
        "turn_id"; "environmentId"; "environment_id"; "started_at_ms";
        "command"; "cwd"; "reason"; "network_approval_context";
        "proposed_execpolicy_amendment";
        "proposed_network_policy_amendments"; "additional_permissions";
        "available_decisions"; "parsed_cmd" ]
  with
  | Error e -> Error e
  | Ok ()
    when J.find "environmentId" j <> None
         && J.find "environment_id" j <> None ->
      Error "duplicate field `environmentId`"
  | Ok () ->
    let* kind =
      match J.find "kind" j with
      | None -> Ok Approval_command
      | Some (J.String "command") -> Ok Approval_command
      | Some (J.String "human_command") -> Ok Approval_human_command
      | Some (J.String "write_stdin") -> Ok Approval_write_stdin
      | Some (J.String other) ->
          Error ("unknown variant `" ^ other ^ "` for exec approval kind")
      | Some _ -> Error "invalid type for `kind`, expected a string"
    in
    let* call_id = required_string "call_id" in
    let* plugin_id = optional_string "plugin_id" in
    let* script_path = optional_string "script_path" in
    let* approval_id = optional_string "approval_id" in
    let* turn_id = default_string "turn_id" in
    let* environment_id =
      match J.find "environmentId" j with
      | Some _ -> optional_string "environmentId"
      | None -> optional_string "environment_id"
    in
    let* started_at_ms =
      match J.find "started_at_ms" j with
      | Some v -> (
          match J.as_int64 v with
          | Some n -> Ok n
          | None ->
              Error "invalid type for `started_at_ms`, expected i64")
      | None -> Error "missing field `started_at_ms`"
    in
    let* command =
      match J.find "command" j with
      | Some (J.Array xs)
        when List.for_all (fun x -> J.as_string x <> None) xs ->
          Ok (List.filter_map J.as_string xs)
      | None -> Error "missing field `command`"
      | Some _ ->
          Error "invalid type for `command`, expected a sequence of strings"
    in
    let* cwd = required_string "cwd" in
    let* reason = optional_string "reason" in
    let* network_approval_context =
      optional_map "network_approval_context"
        network_approval_context_of_json
    in
    let* proposed_execpolicy_amendment =
      optional_map "proposed_execpolicy_amendment"
        exec_policy_amendment_of_json
    in
    let* proposed_network_policy_amendments =
      optional_list "proposed_network_policy_amendments"
        network_policy_amendment_of_json
    in
    let* additional_permissions =
      optional_map "additional_permissions"
        Models.additional_profile_of_json
    in
    let* available_decisions =
      optional_list "available_decisions" review_decision_of_json
    in
    let* parsed_cmd =
      match J.find "parsed_cmd" j with
      | Some (J.Array xs) ->
          let rec go acc = function
            | [] -> Ok (List.rev acc)
            | x :: rest -> (
                match parsed_command_of_json x with
                | Ok v -> go (v :: acc) rest
                | Error e -> Error e)
          in
          go [] xs
      | None -> Error "missing field `parsed_cmd`"
      | Some _ ->
          Error "invalid type for `parsed_cmd`, expected a sequence"
    in
    Ok
      { kind;
        call_id;
        plugin_id;
        script_path;
        approval_id;
        turn_id;
        environment_id;
        started_at_ms;
        command;
        cwd;
        reason;
        network_approval_context;
        proposed_execpolicy_amendment;
        proposed_network_policy_amendments;
        additional_permissions;
        available_decisions;
        parsed_cmd }

(* upstream ExecApprovalRequestEvent::starts_command: only a
   top-level command prompt opens a new execution item; a
   human_command/write_stdin kind, a callback approval_id, or
   a network approval context never does. *)
let exec_approval_starts_command e =
  e.kind = Approval_command && e.approval_id = None
  && e.network_approval_context = None

(* upstream effective_approval_id / default_available_decisions *)
let exec_approval_effective_id e =
  match e.approval_id with Some id -> id | None -> e.call_id

let default_available_decisions e =
  match e.available_decisions with
  | Some ds -> ds
  | None ->
      if e.network_approval_context <> None then begin
        let base = [ Approved; Approved_for_session ] in
        let with_amendment =
          match e.proposed_network_policy_amendments with
          | Some amendments -> (
              match
                List.find_opt (fun a -> a.action = Rule_allow) amendments
              with
              | Some amendment ->
                  base @ [ Network_policy_amendment { network_policy_amendment = amendment } ]
              | None -> base)
          | None -> base
        in
        with_amendment @ [ Abort ]
      end
      else if e.additional_permissions <> None then [ Approved; Abort ]
      else
        let base = [ Approved ] in
        let base =
          match e.proposed_execpolicy_amendment with
          | Some prefix ->
              base
              @ [ Approved_execpolicy_amendment { proposed_execpolicy_amendment = prefix } ]
          | None -> base
        in
        base @ [ Abort ]

(* RegisteredPath { environment_id, path: PathUri } (utils/path-uri;
   canonical typed form in Codex_path_uri round 4, aliased here so
   approvals can type environment_cwd; Codex_event_payloads aliases
   this in turn) *)
module Path_uri = Codex_path_uri

type registered_path = Path_uri.registered_path = {
  rp_environment_id : string;
  rp_path : Path_uri.path_uri;
}

let registered_path_to_json r =
  J.obj
    [
      ("environment_id", J.some (J.String r.rp_environment_id));
      ("path", J.some (J.String (Path_uri.path_uri_to_string r.rp_path)));
    ]

(* Strict serde form (round 49): environment_id and path
   are both required strings. *)
let registered_path_of_json j =
  match check_no_duplicate_fields j [ "environment_id"; "path" ] with
  | Error e -> Error e
  | Ok () -> (
  match (J.find "environment_id" j, J.find "path" j) with
  | Some (J.String rp_environment_id), Some (J.String path) -> (
      match Path_uri.path_uri_parse path with
      | Ok rp_path -> Ok { rp_environment_id; rp_path }
      | Error e -> Error (Path_uri.parse_error_to_string e))
  | None, _ -> Error "registered_path: missing field `environment_id`"
  | _, None -> Error "registered_path: missing field `path`"
  | Some _, _ ->
      Error "invalid type for `environment_id`, expected a string")

(* ApplyPatchApprovalRequestEvent (approvals.rs) *)
type apply_patch_approval_request_event = {
  call_id : string;
  turn_id : string;
  started_at_ms : int64;
  changes : (string * file_change) list;
  environment_cwd : registered_path option;
  reason : string option;
  grant_root : string option;
}

let apply_patch_approval_request_to_json e =
  J.obj
    [
      ("call_id", J.some (J.String e.call_id));
      ("turn_id", J.some (J.String e.turn_id));
      ("started_at_ms", J.some (J.int64 e.started_at_ms));
      ( "changes",
        J.some
          (J.Object (List.map (fun (k, v) -> (k, file_change_to_json v)) e.changes)) );
      ("environment_cwd", J.opt registered_path_to_json e.environment_cwd);
      ("reason", J.opt (fun s -> J.String s) e.reason);
      ("grant_root", J.opt (fun s -> J.String s) e.grant_root);
    ]

(* Strict serde form (round 49): call_id/started_at_ms/
   changes are required, every change must decode, and a
   present environment_cwd/reason/grant_root must be
   correctly typed -- never dropped to None/[] . *)
let apply_patch_approval_request_of_json j =
  let ( let* ) = Result.bind in
  let* () =
    check_no_duplicate_fields j
      [ "call_id"; "turn_id"; "started_at_ms"; "changes";
        "environment_cwd"; "reason"; "grant_root" ]
  in
  let required_string name =
    match J.find name j with
    | Some (J.String v) -> Ok v
    | None -> Error ("missing field `" ^ name ^ "`")
    | Some _ ->
        Error ("invalid type for `" ^ name ^ "`, expected a string")
  in
  let optional_string name =
    match J.find name j with
    | None | Some J.Null -> Ok None
    | Some (J.String v) -> Ok (Some v)
    | Some _ ->
        Error ("invalid type for `" ^ name ^ "`, expected a string")
  in
  let* call_id = required_string "call_id" in
  let* turn_id =
    match J.find "turn_id" j with
    | None -> Ok ""
    | Some (J.String v) -> Ok v
    | Some _ -> Error "invalid type for `turn_id`, expected a string"
  in
  let* started_at_ms =
    match J.find "started_at_ms" j with
    | Some v -> (
        match J.as_int64 v with
        | Some n -> Ok n
        | None -> Error "invalid type for `started_at_ms`, expected i64")
    | None -> Error "missing field `started_at_ms`"
  in
  let* changes =
    match J.find "changes" j with
    | Some (J.Object pairs) ->
        let rec go acc = function
          | [] -> Ok (List.rev acc)
          | (k, v) :: rest -> (
              match file_change_of_json v with
              | Ok fc -> go ((k, fc) :: acc) rest
              | Error e -> Error e)
        in
        go [] pairs
    | None -> Error "missing field `changes`"
    | Some _ -> Error "invalid type for `changes`, expected a map"
  in
  let* environment_cwd =
    match J.find "environment_cwd" j with
    | None | Some J.Null -> Ok None
    | Some v -> Result.map (fun r -> Some r) (registered_path_of_json v)
  in
  let* reason = optional_string "reason" in
  let* grant_root = optional_string "grant_root" in
  Ok
    { call_id;
      turn_id;
      started_at_ms;
      changes;
      environment_cwd;
      reason;
      grant_root }
