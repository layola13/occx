(* Approval request/decision types (OCCX-007).
   Upstream: codex-rs/protocol/src/approvals.rs,
             codex-rs/protocol/src/protocol.rs (ReviewDecision, FileChange).
   Depth: additional_permissions typed as
   Codex_models.additional_permission_profile (models.rs), parsed_cmd
   typed as ParsedCommand (parse_command.rs) below. Reuse: none. *)

module J = Codex_json
module Models = Codex_models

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

let network_approval_context_of_json j =
  match network_approval_protocol_of_string (J.req_string "network_approval_context" j "protocol") with
  | Ok protocol -> Ok { host = J.req_string "network_approval_context" j "host"; protocol }
  | Error e -> Error e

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
  match (J.opt_string j "host", J.opt_string j "action") with
  | Some host, Some "allow" -> Ok { host; action = Rule_allow }
  | Some host, Some "deny" -> Ok { host; action = Rule_deny }
  | None, _ -> Error "network_policy_amendment: missing field `host`"
  | _, Some other ->
      Error
        (Printf.sprintf
           "network_policy_amendment: unknown variant `%s` for action" other)
  | _, None -> Error "network_policy_amendment: missing field `action`"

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

let file_change_of_json j =
  match J.opt_string j "type" with
  | Some "add" -> Ok (File_add { content = J.req_string "file_change" j "content" })
  | Some "delete" -> Ok (File_delete { content = J.req_string "file_change" j "content" })
  | Some "update" ->
      Ok
        (File_update
           {
             unified_diff = J.req_string "file_change" j "unified_diff";
             move_path = J.opt_string j "move_path";
           })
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

let parsed_command_of_json j =
  let cmd = Option.value (J.opt_string j "cmd") ~default:"" in
  match J.opt_string j "type" with
  | Some "read" ->
      Ok (Parsed_read
            { cmd;
              name = Option.value (J.opt_string j "name") ~default:"";
              path = Option.value (J.opt_string j "path") ~default:"" })
  | Some "list_files" ->
      Ok (Parsed_list_files { cmd; path = J.opt_string j "path" })
  | Some "search" ->
      Ok (Parsed_search
            { cmd; query = J.opt_string j "query"; path = J.opt_string j "path" })
  | Some "unknown" -> Ok (Parsed_unknown { cmd })
  | Some other ->
      Error ("unknown variant `" ^ other
             ^ "`, expected one of `read`, `list_files`, `search`, `unknown`")
  | None -> Error "parsed_command: missing field `type`"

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

let exec_approval_request_of_json j =
  let opt_map f key =
    match J.find key j with
    | None | Some J.Null -> None
    | Some v -> ( match f v with Ok x -> Some x | Error _ -> None)
  in
  (* rename environmentId, alias environment_id: serde reports
     a duplicate field when both spellings appear (round 34;
     previously the canonical name silently won) *)
  if J.find "environmentId" j <> None && J.find "environment_id" j <> None
  then Error "duplicate field `environmentId`"
  else
  Ok
    {
      kind =
        exec_approval_kind_of_string
          (Option.value (J.opt_string j "kind") ~default:"command");
      call_id = J.req_string "exec_approval_request" j "call_id";
      plugin_id = J.opt_string j "plugin_id";
      script_path = J.opt_string j "script_path";
      approval_id = J.opt_string j "approval_id";
      turn_id = Option.value (J.opt_string j "turn_id") ~default:"";
      environment_id =
        (match J.opt_string j "environmentId" with
         | Some _ as v -> v
         | None -> J.opt_string j "environment_id");
      started_at_ms = J.int64_or j "started_at_ms" 0L;
      command = J.string_list j "command";
      cwd = Option.value (J.opt_string j "cwd") ~default:"";
      reason = J.opt_string j "reason";
      network_approval_context = opt_map network_approval_context_of_json "network_approval_context";
      proposed_execpolicy_amendment =
        opt_map exec_policy_amendment_of_json "proposed_execpolicy_amendment";
      proposed_network_policy_amendments =
        (match J.opt_array j "proposed_network_policy_amendments" with
         | None -> None
         | Some xs ->
             Some
               (List.filter_map
                  (fun x ->
                    match network_policy_amendment_of_json x with Ok v -> Some v | Error _ -> None)
                  xs));
      additional_permissions =
        opt_map Models.additional_profile_of_json "additional_permissions";
      available_decisions =
        (match J.opt_array j "available_decisions" with
         | None -> None
         | Some xs ->
             Some
               (List.filter_map
                  (fun x ->
                    match review_decision_of_json x with Ok v -> Some v | Error _ -> None)
                  xs));
      parsed_cmd =
        List.filter_map
          (fun x -> match parsed_command_of_json x with Ok v -> Some v | Error _ -> None)
          (J.array_or j "parsed_cmd");
    }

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

let registered_path_of_json j =
  match J.opt_string j "path" with
  | None -> Error "registered_path: missing field `path`"
  | Some path -> (
      match Path_uri.path_uri_parse path with
      | Ok rp_path ->
          Ok
            {
              rp_environment_id =
                Option.value (J.opt_string j "environment_id") ~default:"";
              rp_path;
            }
      | Error e -> Error (Path_uri.parse_error_to_string e))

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

let apply_patch_approval_request_of_json j =
  let changes =
    match J.find "changes" j with
    | Some (J.Object pairs) ->
        List.filter_map
          (fun (k, v) ->
            match file_change_of_json v with Ok fc -> Some (k, fc) | Error _ -> None)
          pairs
    | _ -> []
  in
  Ok
    {
      call_id = J.req_string "apply_patch_approval_request" j "call_id";
      turn_id = Option.value (J.opt_string j "turn_id") ~default:"";
      started_at_ms = J.int64_or j "started_at_ms" 0L;
      changes;
      environment_cwd =
        (match J.find "environment_cwd" j with
         | Some J.Null | None -> None
         | Some v -> (
             match registered_path_of_json v with Ok r -> Some r | Error _ -> None));
      reason = J.opt_string j "reason";
      grant_root = J.opt_string j "grant_root";
    }
