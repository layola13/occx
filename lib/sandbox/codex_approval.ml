(* Approval policy and decision types, unmatched-command heuristics.

   Upstream: codex-rs/protocol/src/protocol.rs (AskForApproval,
   GranularApprovalConfig, ReviewDecision),
   codex-rs/protocol/src/approvals.rs (ExecPolicyAmendment,
   NetworkPolicyAmendment, NetworkPolicyRuleAction,
   NetworkApprovalProtocol/Context),
   codex-rs/core/src/exec_policy.rs (prompt_is_rejected_by_policy,
   render_decision_for_unmatched_command_for_platform,
   derive_prompt_reason / derive_forbidden_reason /
   dangerous_command_rejection_reason, BANNED_PREFIX_SUGGESTIONS,
   rules-dir constants). Baseline: openai/codex HEAD 52baeae.

   ExecPolicyManager (config-layer loading, amendment
   persistence, approval-requirement decision) is transcribed in
   Codex_mount_projection_policy; guardian review stays core-line
   wiring. The pure decision logic is transcribed here. Windows sandbox level handling in the
   unmatched heuristics is Linux-first: treated as enabled. *)

open Codex_sandbox_policy
open Codex_execpolicy

(* ---- AskForApproval (protocol.rs) ---- *)

type granular_approval_config = {
  (* Whether to allow sandbox escalation approval requests, including
     inline with_additional_permissions and require_escalated
     requests. Dangerous commands can still request approval within
     existing permissions. *)
  sandbox_approval : bool;
  (* Whether to allow prompts triggered by execpolicy `prompt`
     rules. *)
  rules : bool;
  (* Whether to allow approval prompts triggered by skill script
     execution. *)
  skill_approval : bool;
  (* Whether to allow prompts triggered by the `request_permissions`
     tool. *)
  request_permissions : bool;
  (* Whether to allow MCP elicitation prompts. *)
  mcp_elicitations : bool;
}

(* Determines the conditions under which the user is consulted to
   approve running the command proposed by Codex. *)
type ask_for_approval =
  (* Internal policy for projects marked untrusted. Commands require
     approval unless an explicit exec policy rule allows them.
     serde/strum: "untrusted" *)
  | Unless_trusted
  (* The model decides when to ask the user for approval.
     Default. serde alias: "on-failure"; canonical "on-request". *)
  | On_request
  (* Fine-grained controls for individual approval flows. When a
     field is true, commands in that category are allowed. When it
     is false, those requests are automatically rejected instead of
     shown to the user. strum: "granular" *)
  | Granular of granular_approval_config
  (* Never ask the user to approve commands. Failures are
     immediately returned to the model, and never escalated to the
     user for approval. "never" *)
  | Never

let default_ask_for_approval = On_request

let ask_for_approval_to_string = function
  | Unless_trusted -> "untrusted"
  | On_request -> "on-request"
  | Granular _ -> "granular"
  | Never -> "never"

let ask_for_approval_of_string = function
  | "untrusted" -> Some Unless_trusted
  | "on-request" | "on-failure" -> Some On_request
  | "never" -> Some Never
  | _ -> None (* granular is a table, not a bare string *)

let granular_allows_sandbox_approval c = c.sandbox_approval
let granular_allows_rules_approval c = c.rules
let granular_allows_skill_approval c = c.skill_approval
let granular_allows_request_permissions c = c.request_permissions
let granular_allows_mcp_elicitations c = c.mcp_elicitations

(* ---- amendments (approvals.rs) ---- *)

(* Proposed execpolicy change to allow commands starting with this
   prefix. *)
type exec_policy_amendment = { command : string list }

type network_policy_rule_action = Allow_action | Deny_action

let network_policy_rule_action_to_string = function
  | Allow_action -> "allow"
  | Deny_action -> "deny"

let network_policy_rule_action_of_string = function
  | "allow" -> Some Allow_action
  | "deny" -> Some Deny_action
  | _ -> None

type network_approval_protocol =
  | Http
  | Https (* aliases https_connect / http-connect *)
  | Socks5_tcp
  | Socks5_udp

let network_approval_protocol_to_string = function
  | Http -> "http"
  | Https -> "https"
  | Socks5_tcp -> "socks5_tcp"
  | Socks5_udp -> "socks5_udp"

(* serde aliases on Https: "https_connect" and "http-connect" both
   deserialize to Https; serialization always emits "https". *)
let network_approval_protocol_of_string = function
  | "http" -> Some Http
  | "https" | "https_connect" | "http-connect" -> Some Https
  | "socks5_tcp" -> Some Socks5_tcp
  | "socks5_udp" -> Some Socks5_udp
  | _ -> None

type network_approval_context = {
  host : string;
  protocol : network_approval_protocol;
}

type network_policy_amendment = {
  host : string;
  action : network_policy_rule_action;
}

(* ---- ReviewDecision (protocol.rs) ---- *)

(* User's decision in response to an ExecApprovalRequest.
   serde rename_all snake_case. *)
type review_decision =
  (* User has approved this command and the agent should execute
     it. *)
  | Approved
  (* User has approved this command and wants to apply the proposed
     execpolicy amendment so future matching commands are
     permitted. *)
  | Approved_execpolicy_amendment of {
      proposed_execpolicy_amendment : exec_policy_amendment;
    }
  (* User has approved this request and wants future prompts in the
     same session-scoped approval cache to be automatically approved
     for the remainder of the session. *)
  | Approved_for_session
  (* User has approved this MCP tool call and wants to amend its
     policy so matching future calls are automatically approved
     across sessions. *)
  | Approved_mcp_policy_amendment
  (* User chose to persist a network policy rule (allow/deny) for
     future requests to the same host. *)
  | Network_policy_amendment of {
      network_policy_amendment : network_policy_amendment;
    }
  (* User has denied this command and the agent should not execute
     it, but it should continue the session and try something
     else. *)
  | Denied of { rejection : string }
  (* Automatic approval review timed out before reaching a
     decision. *)
  | Timed_out
  (* User has denied this command and the agent should not do
     anything until the user's next command. *)
  | Abort

let default_review_decision = Denied { rejection = "denied" }
let denied rejection = Denied { rejection }

(* Returns an opaque version of the decision without PII. *)
let review_decision_to_opaque_string = function
  | Approved -> "approved"
  | Approved_execpolicy_amendment _ -> "approved_with_amendment"
  | Approved_for_session -> "approved_for_session"
  | Approved_mcp_policy_amendment -> "approved_mcp_policy_amendment"
  | Network_policy_amendment { network_policy_amendment } -> (
      match network_policy_amendment.action with
      | Allow_action -> "approved_with_network_policy_allow"
      | Deny_action -> "denied_with_network_policy_deny")
  | Denied _ -> "denied"
  | Timed_out -> "timed_out"
  | Abort -> "abort"

(* ---- core/src/exec_policy.rs constants, verbatim ---- *)

let prompt_conflict_reason =
  "approval required by policy, but AskForApproval is set to Never"

let reject_sandbox_approval_reason =
  "approval required by policy, but AskForApproval::Granular.sandbox_approval \
   is false"

let reject_rules_approval_reason =
  "approval required by policy rule, but AskForApproval::Granular.rules is \
   false"

let rules_dir_name = "rules"
let rule_extension = "rules"
let default_policy_file = "default.rules"

let default_policy_path codex_home =
  join (join codex_home rules_dir_name) default_policy_file

let banned_prefix_suggestions =
  [ [ "/bin/bash" ]; [ "/bin/bash"; "-c" ]; [ "/bin/bash"; "-lc" ];
    [ "/bin/sh" ]; [ "/bin/sh"; "-c" ]; [ "/bin/sh"; "-lc" ];
    [ "/bin/zsh" ]; [ "/bin/zsh"; "-c" ]; [ "/bin/zsh"; "-lc" ];
    [ "Rscript" ]; [ "bash" ]; [ "bash"; "-c" ]; [ "bash"; "-lc" ];
    [ "bun" ]; [ "bun"; "-e" ]; [ "bun"; "run" ]; [ "cmd" ]; [ "cmd"; "/c" ];
    [ "cmd"; "/k" ]; [ "cmd.exe" ]; [ "cmd.exe"; "/c" ]; [ "cmd.exe"; "/k" ];
    [ "dash" ]; [ "dash"; "-c" ]; [ "deno" ]; [ "deno"; "eval" ]; [ "env" ];
    [ "fish" ]; [ "fish"; "-c" ]; [ "git" ]; [ "julia" ]; [ "julia"; "-e" ];
    [ "ksh" ]; [ "ksh"; "-c" ]; [ "lua" ]; [ "lua"; "-e" ]; [ "node" ];
    [ "node"; "-e" ]; [ "nodejs" ]; [ "nodejs"; "-e" ]; [ "npm"; "run" ];
    [ "osascript" ]; [ "perl" ]; [ "perl"; "-e" ]; [ "php" ];
    [ "php"; "-r" ]; [ "pnpm"; "run" ]; [ "powershell" ];
    [ "powershell"; "-Command" ]; [ "powershell"; "-EncodedCommand" ];
    [ "powershell"; "-File" ]; [ "powershell"; "-c" ]; [ "powershell.exe" ];
    [ "powershell.exe"; "-Command" ]; [ "powershell.exe"; "-EncodedCommand" ];
    [ "powershell.exe"; "-File" ]; [ "powershell.exe"; "-c" ]; [ "pwsh" ];
    [ "pwsh"; "-Command" ]; [ "pwsh"; "-EncodedCommand" ];
    [ "pwsh"; "-File" ]; [ "pwsh"; "-c" ]; [ "pwsh"; "-e" ]; [ "pwsh"; "-ec" ];
    [ "pwsh"; "-f" ]; [ "py" ]; [ "py"; "-3" ]; [ "pypy" ]; [ "pypy3" ];
    [ "python" ]; [ "python"; "-" ]; [ "python"; "-c" ]; [ "python3" ];
    [ "python3"; "-" ]; [ "python3"; "-c" ]; [ "pythonw" ]; [ "pyw" ];
    [ "rm" ]; [ "ruby" ]; [ "ruby"; "-e" ]; [ "sh" ]; [ "sh"; "-c" ];
    [ "sh"; "-lc" ]; [ "sudo" ]; [ "yarn"; "run" ]; [ "zsh" ];
    [ "zsh"; "-c" ]; [ "zsh"; "-lc" ] ]

let is_banned_prefix_suggestion prefix =
  List.mem prefix banned_prefix_suggestions

(* prompt_is_rejected_by_policy *)
let prompt_is_rejected_by_policy approval_policy ~prompt_is_rule =
  match approval_policy with
  | Never -> Some prompt_conflict_reason
  | On_request -> None
  | Unless_trusted -> None
  | Granular granular_config ->
      if prompt_is_rule then
        if not (granular_allows_rules_approval granular_config) then
          Some reject_rules_approval_reason
        else None
      else if not (granular_allows_sandbox_approval granular_config) then
        Some reject_sandbox_approval_reason
      else None

(* ---- unmatched-command heuristics ---- *)

type sandbox_permissions =
  | Use_default
  | Require_escalated
  | With_additional_permissions

let requests_sandbox_override = function
  | Use_default -> false
  | Require_escalated | With_additional_permissions -> true

(* render_decision_for_unmatched_command_for_platform (Posix).
   If a command is not matched by any execpolicy rule, derive a
   Decision. *)
let render_decision_for_unmatched_command ~command ~approval_policy
    ~sandbox_policy ~sandbox_permissions =
  let dangerous = Codex_dangerous_command.dangerous_command_match command in
  (* If the command is flagged as dangerous or we have no sandbox
     protection, we should never allow it to run without approval.
     We prefer to prompt the user rather than outright forbid the
     command, but if the user has explicitly disabled prompts, we
     must forbid the command. *)
  if dangerous <> None then
    match approval_policy with
    | Never -> Forbidden
    | On_request | Unless_trusted | Granular _ -> Prompt
  else
    match approval_policy with
    | Never ->
        (* We allow the command to run, relying on the sandbox for
           protection. *)
        Allow
    | Unless_trusted ->
        (* Projects marked untrusted require approval for every
           command that is not explicitly allowed by an exec policy
           rule. *)
        Prompt
    | On_request -> (
        match file_system_sandbox_kind sandbox_policy with
        | Unrestricted | External_sandbox_kind ->
            (* The user has indicated we should "just run" commands
               in their unrestricted environment, so we do so since
               the command has not been flagged as dangerous. *)
            Allow
        | Restricted ->
            (* In restricted sandboxes, do not prompt for
               non-escalated, non-dangerous commands; let the
               sandbox enforce restrictions without a user prompt. *)
            if requests_sandbox_override sandbox_permissions then Prompt
            else Allow)
    | Granular _ -> (
        match file_system_sandbox_kind sandbox_policy with
        | Unrestricted | External_sandbox_kind ->
            (* Mirror on-request behavior for unmatched commands;
               prompt-vs-reject is handled by
               prompt_is_rejected_by_policy. *)
            Allow
        | Restricted ->
            if requests_sandbox_override sandbox_permissions then Prompt
            else Allow)

(* ---- reason derivation ---- *)

let dangerous_command_rejection_reason = function
  | Codex_dangerous_command.Forced_rm ->
      "rm -f style commands are not permitted. Use a safer approach"
  | Codex_dangerous_command.Other -> "blocked by policy"

(* shlex::try_join fails on a NUL byte in any argument; upstream
   then falls back to the plain space join, unquoted. *)
let render_shlex_command args =
  if List.exists (fun arg -> String.contains arg '\000') args then
    String.concat " " args
  else shlex_join args

let derive_prompt_reason command_args evaluation =
  let command = render_shlex_command command_args in
  let candidates =
    List.filter_map
      (function
        | Prefix_rule_match { matched_prefix; decision; justification; _ }
          when decision = evaluation.decision ->
            Some (List.length matched_prefix, justification)
        | _ -> None)
      evaluation.matched_rules
  in
  let most_specific =
    List.fold_left
      (fun acc cand ->
        match acc with
        | None -> Some cand
        | Some (len, _) ->
            if fst cand >= len then Some cand else acc)
      None candidates
  in
  let approval =
    if evaluation.decision = Prompt_user then "human approval" else "approval"
  in
  match most_specific with
  | Some (_, Some justification) ->
      Some
        (Printf.sprintf "`%s` requires %s: %s" command approval justification)
  | Some (_, None) ->
      Some (Printf.sprintf "`%s` requires %s by policy" command approval)
  | None -> None

(* Derive a string explaining why the command was forbidden. *)
let derive_forbidden_reason command_args evaluation dangerous_command_match =
  let command = render_shlex_command command_args in
  let candidates =
    List.filter_map
      (function
        | Prefix_rule_match
            { matched_prefix; decision = Forbidden; justification; _ } ->
            Some (matched_prefix, justification)
        | _ -> None)
      evaluation.matched_rules
  in
  let most_specific =
    List.fold_left
      (fun acc cand ->
        match acc with
        | None -> Some cand
        | Some (prefix, _) ->
            if List.length (fst cand) >= List.length prefix then Some cand
            else acc)
      None candidates
  in
  match most_specific with
  | Some (_, Some justification) ->
      Printf.sprintf "`%s` rejected: %s" command justification
  | Some (matched_prefix, None) ->
      let prefix = render_shlex_command matched_prefix in
      Printf.sprintf
        "`%s` rejected: policy forbids commands starting with `%s`" command
        prefix
  | None -> (
      match dangerous_command_match with
      | Some m ->
          Printf.sprintf "`%s` rejected: %s" command
            (dangerous_command_rejection_reason m)
      | None -> Printf.sprintf "`%s` rejected: blocked by policy" command)

let derive_rejected_prompt_reason ~fallback_reason dangerous_command_match =
  match dangerous_command_match with
  | Some (Codex_dangerous_command.Forced_rm as m) ->
      dangerous_command_rejection_reason m
  | Some Codex_dangerous_command.Other | None -> fallback_reason

(* ---- ExecApprovalRequestEvent boundary (approvals.rs) ---- *)

(* A review with this prefix requests more access for an existing
   command. *)
let sandbox_retry_approval_prefix = "sandbox-retry:"

(* Distinguishes a command approval from input sent to an existing
   terminal.  HumanCommand requires a fresh human decision;
   automated and reusable approvals are invalid for it. *)
type exec_approval_kind =
  | Command_kind
  | Human_command_kind
  | Write_stdin_kind

let default_exec_approval_kind = Command_kind

let exec_approval_kind_to_string = function
  | Command_kind -> "command"
  | Human_command_kind -> "human_command"
  | Write_stdin_kind -> "write_stdin"

let exec_approval_kind_of_string = function
  | "command" -> Some Command_kind
  | "human_command" -> Some Human_command_kind
  | "write_stdin" -> Some Write_stdin_kind
  | _ -> None

(* The approval-relevant projection of ExecApprovalRequestEvent;
   model_context and the display fields do not enter these bodies.
   [additional_permissions] is presence-only here, as upstream only
   branches on is_some. *)
type exec_approval_request = {
  kind : exec_approval_kind;
  call_id : string;
  approval_id : string option;
  network_approval_context : network_approval_context option;
  proposed_execpolicy_amendment : exec_policy_amendment option;
  proposed_network_policy_amendments : network_policy_amendment list option;
  additional_permissions_present : bool;
  available_decisions : review_decision list option;
}

(* Only a top-level command prompt opens a new execution item: a
   sandbox retry (approval_id set), a stdin write, a human-command
   prompt, or a network prompt never starts a command item. *)
let exec_approval_starts_command request =
  request.kind = Command_kind
  && request.approval_id = None
  && request.network_approval_context = None

let exec_approval_effective_approval_id request =
  match request.approval_id with
  | Some approval_id -> approval_id
  | None -> request.call_id

(* Legacy default decision set, in upstream order.  A network
   context wins over additional permissions and over a proposed
   execpolicy amendment; only the first proposed Allow network
   amendment is offered (a Deny-only proposal offers none, so the
   prompt cannot persist a deny from this list); additional
   permissions alone offer no amendment or session approval. *)
let default_available_decisions ~network_approval_context
    ~proposed_execpolicy_amendment ~proposed_network_policy_amendments
    ~additional_permissions_present =
  if network_approval_context <> None then begin
    let decisions = ref [ Approved; Approved_for_session ] in
    (match proposed_network_policy_amendments with
     | Some amendments -> (
         match
           List.find_opt
             (fun amendment -> amendment.action = Allow_action)
             amendments
         with
         | Some amendment ->
             decisions :=
               !decisions
               @ [ Network_policy_amendment
                     { network_policy_amendment = amendment } ]
         | None -> ())
     | None -> ());
    !decisions @ [ Abort ]
  end
  else if additional_permissions_present then [ Approved; Abort ]
  else begin
    let decisions = ref [ Approved ] in
    (match proposed_execpolicy_amendment with
     | Some amendment ->
         decisions :=
           !decisions
           @ [ Approved_execpolicy_amendment
                 { proposed_execpolicy_amendment = amendment } ]
     | None -> ());
    !decisions @ [ Abort ]
  end

(* available_decisions is a newer field that older senders may not
   populate; an explicitly empty list is honoured as-is, only
   absence falls back to the legacy derivation. *)
let exec_approval_effective_available_decisions request =
  match request.available_decisions with
  | Some decisions -> decisions
  | None ->
      default_available_decisions
        ~network_approval_context:request.network_approval_context
        ~proposed_execpolicy_amendment:
          request.proposed_execpolicy_amendment
        ~proposed_network_policy_amendments:
          request.proposed_network_policy_amendments
        ~additional_permissions_present:
          request.additional_permissions_present

(* ReviewDecision serde variant names (snake_case); the struct
   variants serialize as a single-key object under this name. *)
let review_decision_serde_name = function
  | Approved -> "approved"
  | Approved_execpolicy_amendment _ -> "approved_execpolicy_amendment"
  | Approved_for_session -> "approved_for_session"
  | Approved_mcp_policy_amendment -> "approved_mcp_policy_amendment"
  | Network_policy_amendment _ -> "network_policy_amendment"
  | Denied _ -> "denied"
  | Timed_out -> "timed_out"
  | Abort -> "abort"
