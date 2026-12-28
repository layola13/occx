(* Client approval channel for the app-server sandbox surface
   (bespoke_event_handling.rs ExecApprovalRequest /
   ApplyPatchApprovalRequest arms + protocol v2/item.rs).

   The integrator (bin/main) owns the permission gate; this module
   owns everything wire-shaped so the appserver selftest can pin
   it without linking the gate:

   - command approval params (CommandExecutionRequestApprovalParams):
     kind/threadId/turnId/itemId/startedAtMs, environmentId
     serialized as null (serde default without skip), command,
     cwd, proposedExecpolicyAmendment, and availableDecisions in
     the upstream default order (approvals.rs
     default_available_decisions for a plain command: Approved,
     ApprovedExecpolicyAmendment when a prefix is proposed,
     Abort).  On the wire that is accept /
     acceptWithExecpolicyAmendment / cancel; acceptForSession and
     decline are not offered by default upstream but are still
     honored when a client returns them (the response enum and
     the bespoke response mapping cover all five).
   - file-change approval params (FileChangeRequestApprovalParams)
     for apply_patch: threadId/turnId/itemId/startedAtMs with
     reason and grantRoot serialized as null (no serde skip).
     FileChangeApprovalDecision has no amendment variant.
   - decision parsing for both response shapes, including the
     externally-tagged amendment object; the amendment command
     the client returns is preserved (upstream submits it as
     ReviewDecision::ApprovedExecpolicyAmendment with the
     client-supplied amendment, not the proposed one).
     Decline (ReviewDecision::denied, turn continues) and Cancel
     (ReviewDecision::Abort, turn interrupted) stay distinct.
     Anything unparseable is Invalid: upstream fails the approval
     (fail_exec_approval) instead of approving.
   - per-thread approval session cache: ApprovedForSession is
     cached per thread/session upstream, so the same thread
     reuses one gate session across turns and different threads
     never share.  Polymorphic over the gate session type (the
     gate lives in occx_lib, above this leaf library).
   - thread sandbox/approval settings mapping: the resolved
     per-thread SandboxPolicy / AskForApproval JSON (thread/start
     sandbox/approvalPolicy, turn/start overrides, settings
     update) onto the mode/policy names the core runtime
     consumes, so thread parameters reach execution instead of
     only echoing in responses. *)

module J = Codex_json

(* ---------- decisions ---------- *)

type decision =
  | Accept
  | Accept_for_session
  | Accept_with_amendment of string list
  | Decline
  | Cancel
  | Invalid

let amendment_command fields =
  match List.assoc_opt "execpolicyAmendment" fields with
  | Some amendment -> (
      match J.find "command" amendment with
      | Some (J.Array words) ->
          (* Vec<String> decode upstream: a non-string word
             fails the whole response (approval fails), it is
             never dropped into a shorter approved amendment *)
          let rec collect acc = function
            | [] -> Some (List.rev acc)
            | J.String w :: rest -> collect (w :: acc) rest
            | _ :: _ -> None
          in
          (match collect [] words with
          | Some (_ :: _ as words) -> Accept_with_amendment words
          | _ -> Invalid)
      | _ -> Invalid)
  | None -> Invalid

(* CommandExecutionRequestApprovalResponse { decision } with the
   five CommandExecutionApprovalDecision variants (plus
   applyNetworkPolicyAmendment, which this surface never proposes
   and therefore treats as invalid rather than approving). *)
let parse_command_decision result =
  match J.find "decision" result with
  | Some (J.String "accept") -> Accept
  | Some (J.String "acceptForSession") -> Accept_for_session
  | Some (J.String "decline") -> Decline
  | Some (J.String "cancel") -> Cancel
  | Some (J.Object fields) -> (
      match List.assoc_opt "acceptWithExecpolicyAmendment" fields with
      | Some (J.Object amendment_fields) ->
          amendment_command amendment_fields
      | _ -> Invalid)
  | _ -> Invalid

(* FileChangeRequestApprovalResponse { decision }:
   accept/acceptForSession/decline/cancel only. *)
let parse_file_change_decision result =
  match J.find "decision" result with
  | Some (J.String "accept") -> Accept
  | Some (J.String "acceptForSession") -> Accept_for_session
  | Some (J.String "decline") -> Decline
  | Some (J.String "cancel") -> Cancel
  | _ -> Invalid

let decision_approves = function
  | Accept | Accept_for_session | Accept_with_amendment _ -> true
  | Decline | Cancel | Invalid -> false

(* ---------- request params ---------- *)

let amendment_json prefix =
  J.Object
    [
      ( "command",
        J.Array (List.map (fun w -> J.String w) prefix) );
    ]

(* default_available_decisions (plain command, no network context,
   no additional permissions): [Approved] + amendment when a
   prefix is proposed + [Abort]. *)
let available_decisions prefix =
  J.Array
    ([ J.String "accept" ]
    @ (match prefix with
       | [] -> []
       | _ ->
           [
             J.Object
               [
                 ( "acceptWithExecpolicyAmendment",
                   J.Object
                     [
                       ("execpolicyAmendment", amendment_json prefix);
                     ] );
               ];
           ])
    @ [ J.String "cancel" ])

let command_params ~thread_id ~turn_id ~item_id ~started_at_ms ~command
    ~cwd ~prefix =
  J.Object
    ([
       ("kind", J.String "command");
       ("threadId", J.String thread_id);
       ("turnId", J.String turn_id);
       ("itemId", J.String item_id);
       ("startedAtMs", J.Number (Int64.to_string started_at_ms));
       (* environment_id: serde default, no skip -> null *)
       ("environmentId", J.Null);
       ("command", J.String command);
       ("cwd", J.String cwd);
     ]
    @ (match prefix with
       | [] -> []
       | _ ->
           [
             ("proposedExecpolicyAmendment", amendment_json prefix);
           ])
    @ [ ("availableDecisions", available_decisions prefix) ])

let file_change_params ~thread_id ~turn_id ~item_id ~started_at_ms =
  J.Object
    [
      ("threadId", J.String thread_id);
      ("turnId", J.String turn_id);
      ("itemId", J.String item_id);
      ("startedAtMs", J.Number (Int64.to_string started_at_ms));
      (* reason/grant_root: no serde skip -> null *)
      ("reason", J.Null);
      ("grantRoot", J.Null);
    ]

(* ---------- per-thread session cache ---------- *)

type 'a thread_cache = (string, 'a) Hashtbl.t

let create_thread_cache () : 'a thread_cache = Hashtbl.create 8

(* Same thread -> same session object across turns (the
   ApprovedForSession cache lives in it); a different thread gets
   a fresh session, so approvals never leak across threads. *)
let for_thread (cache : 'a thread_cache) thread_id create =
  match Hashtbl.find_opt cache thread_id with
  | Some session -> session
  | None ->
      let session = create () in
      Hashtbl.replace cache thread_id session;
      session

(* ---------- thread settings -> core runtime names ---------- *)

(* SandboxPolicy wire tag -> SandboxMode name.  externalSandbox
   has no local mode (the sandbox is provided externally); None
   leaves the configured mode in place. *)
let sandbox_mode_of_policy policy =
  match J.string_field "type" policy with
  | Some "readOnly" -> Some "read-only"
  | Some "workspaceWrite" -> Some "workspace-write"
  | Some "dangerFullAccess" -> Some "danger-full-access"
  | _ -> None

type granular_flags = {
  sandbox_approval : bool;
  rules : bool;
  skill_approval : bool;
  request_permissions : bool;
  mcp_elicitations : bool;
}

(* AskForApproval wire shape: "untrusted" / "on-request" (alias
   "on-failure") / "never" / {"granular": {...snake_case...}}. *)
let approval_policy_of_json json =
  match json with
  | J.String "untrusted" -> Some (`Untrusted)
  | J.String ("on-request" | "on-failure") -> Some `On_request
  | J.String "never" -> Some `Never
  | J.Object [ ("granular", payload) ] ->
      let flag name default =
        Option.value (J.bool_field name payload) ~default
      in
      Some
        (`Granular
           {
             sandbox_approval = flag "sandbox_approval" false;
             rules = flag "rules" false;
             skill_approval = flag "skill_approval" false;
             request_permissions = flag "request_permissions" false;
             mcp_elicitations = flag "mcp_elicitations" false;
           })
  | _ -> None
