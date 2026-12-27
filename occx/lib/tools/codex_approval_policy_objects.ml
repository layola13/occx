(* Live approval policy objects (tools side, round 9).
   Upstream: core/src/tools/approvals.rs (ApprovalContext,
   ApprovalAction, ApprovalCacheKey, ApprovalResolution(Source),
   request_approval / request_approval_with_user_prompt /
   request_reviewer_approval / request_guardian_approval /
   request_user_approval, record_resolution),
   core/src/tools/network_approval.rs (NetworkApprovalSpec,
   NetworkApprovalRegistration, Deferred/ActiveNetworkApproval,
   HostApprovalKey, PendingApprovalDecision, PendingHostApproval,
   NetworkApprovalService, begin/finish_deferred_network_approval,
   execution_network_proxy, remote_network_proxy_launch),
   core/src/tools/sandboxing.rs (ApprovalStore,
   with_cached_approval, ApprovalRequestReasons,
   PermissionRequestPayload, ExecApprovalRequirement,
   default_exec_approval_requirement, ensure_native_sandbox,
   sandbox_override_for_first_attempt, Approvable/ToolRuntime,
   SandboxAttempt), core/src/tools/orchestrator.rs
   (ToolOrchestrator::run approval -> attempt -> sandbox-retry
   order, OrchestratorRunResult deferred network approval).
   The live objects are transcribed as explicit state machines
   over injected effects (hook run, guardian review, user prompt,
   proxy decider): no prompt is shown and no proxy is started
   here. Decision/ordering/error semantics are the upstream ones.
   ococ reuse: the user-prompt surface is the stage-1 hybrid gate
   (CONTRACT.md section 9) over ococ lib/permission.ml
   Once/Always/Reject, mapped in codex_request_permissions.ml;
   this module reuses that review_decision type unchanged. *)

module Json = Codex_json
module Perms = Codex_request_permissions
module Registry = Codex_registry

type review_decision = Perms.review_decision

let decision_is_approved = function
  | Perms.Approved | Perms.Approved_for_session
  | Perms.Approved_execpolicy_amendment
  | Perms.Approved_mcp_policy_amendment
  | Perms.Network_policy_amendment_allow ->
      true
  | Perms.Network_policy_amendment_deny | Perms.Denied _ | Perms.Abort
  | Perms.Timed_out ->
      false

let decision_opaque_string = function
  | Perms.Approved -> "approved"
  | Perms.Approved_for_session -> "approved_for_session"
  | Perms.Approved_execpolicy_amendment -> "approved_execpolicy_amendment"
  | Perms.Approved_mcp_policy_amendment -> "approved_mcp_policy_amendment"
  | Perms.Network_policy_amendment_allow -> "network_policy_amendment_allow"
  | Perms.Network_policy_amendment_deny -> "network_policy_amendment_deny"
  | Perms.Denied _ -> "denied"
  | Perms.Abort -> "abort"
  | Perms.Timed_out -> "timed_out"

(* ---------- sandboxing.rs: ExecApprovalRequirement ---------- *)

type exec_approval_requirement =
  | Skip of {
      bypass_sandbox : bool;
      proposed_execpolicy_amendment : string list option;
    }
  | Needs_approval of {
      reason : string option;
      proposed_execpolicy_amendment : string list option;
    }
  | Needs_human_approval of { reason : string option }
  | Forbidden of { reason : string }

let proposed_execpolicy_amendment = function
  | Needs_approval { proposed_execpolicy_amendment = Some p; _ }
  | Skip { proposed_execpolicy_amendment = Some p; _ } ->
      Some p
  | _ -> None

let requirement_reason = function
  | Needs_approval { reason; _ } | Needs_human_approval { reason } -> reason
  | Forbidden { reason } -> Some reason
  | Skip _ -> None

type ask_for_approval =
  | Ask_never
  | Ask_on_request
  | Ask_unless_trusted
  | Ask_granular of { allows_sandbox_approval : bool }

type fs_sandbox_kind = Fs_restricted | Fs_unrestricted | Fs_external

(* default_exec_approval_requirement: Never never prompts;
   OnRequest/Granular prompt only under a restricted FS sandbox;
   UnlessTrusted always prompts. A granular policy that disallows
   sandbox approval turns a would-be prompt into Forbidden. *)
let default_exec_approval_requirement policy fs_kind =
  let needs_approval =
    match policy with
    | Ask_never -> false
    | Ask_on_request | Ask_granular _ -> fs_kind = Fs_restricted
    | Ask_unless_trusted -> true
  in
  match policy with
  | Ask_granular { allows_sandbox_approval = false } when needs_approval ->
      Forbidden
        { reason = "approval policy disallowed sandbox approval prompt" }
  | _ when needs_approval ->
      Needs_approval { reason = None; proposed_execpolicy_amendment = None }
  | _ -> Skip { bypass_sandbox = false; proposed_execpolicy_amendment = None }

(* ensure_native_sandbox / sandbox_override_for_first_attempt
   (sandboxing.rs): only actual approval of an explicit
   escalation may widen the filesystem under denied reads, and
   then only inside a retained sandbox; a command allow rule
   (Skip + bypass_sandbox) never drops denied-read
   restrictions, but without denied reads it bypasses the
   first attempt even for with_additional_permissions.  An
   explicit escalation without denied reads likewise bypasses
   the first attempt. *)
type sandbox_permissions =
  | Use_default
  | Require_escalated
  | With_additional_permissions

let sandbox_permissions_requires_escalated = function
  | Require_escalated -> true
  | Use_default | With_additional_permissions -> false

let sandbox_permissions_requests_override = function
  | Use_default -> false
  | Require_escalated | With_additional_permissions -> true

type sandbox_override =
  | No_override
  | Bypass_sandbox_first_attempt
  | Escalated_sandbox_with_restrictions

let sandbox_override_for_first_attempt ~permissions ~requirement
    ~has_denied_reads ~already_approved =
  if has_denied_reads then
    if
      sandbox_permissions_requires_escalated permissions
      && already_approved
    then Escalated_sandbox_with_restrictions
    else No_override
  else
    match requirement with
    | Skip { bypass_sandbox = true; _ } ->
        Bypass_sandbox_first_attempt
    | _ ->
        if sandbox_permissions_requires_escalated permissions then
          Bypass_sandbox_first_attempt
        else No_override

(* The error string is the ToolError::Rejected reason. *)
let ensure_native_sandbox sandbox_override ~sandbox_is_none =
  if
    sandbox_override = Escalated_sandbox_with_restrictions
    && sandbox_is_none
  then
    Error
      "command escalation with denied reads requires an available \
       filesystem sandbox"
  else Ok ()

(* ---------- sandboxing.rs: ApprovalStore / cached approval ---------- *)

(* Keys are the serde_json serialization of the cache key; only
   ApprovedForSession is ever stored, and a hit requires every
   key to be present with that value. *)
type approval_store = { mutable map : (string * review_decision) list }

let create_approval_store () = { map = [] }
let approval_store_is_empty store = store.map = []
let approval_store_get store key = List.assoc_opt key store.map

let approval_store_put store key value =
  store.map <- (key, value) :: List.remove_assoc key store.map

type cached_approval_outcome = {
  decision : review_decision;
  fetched : bool; (* false when served entirely from the store *)
  counter_tags : (string * string) list;
}

(* with_cached_approval: empty keys fetch directly; all-keys
   ApprovedForSession short-circuits without fetching (and
   without the telemetry counter); otherwise fetch, count, and
   store only an ApprovedForSession decision under every key. *)
let with_cached_approval store ~tool_name ~keys ~fetch =
  if keys = [] then
    { decision = fetch (); fetched = true; counter_tags = [] }
  else
    let already_approved =
      List.for_all
        (fun key ->
          approval_store_get store key = Some Perms.Approved_for_session)
        keys
    in
    if already_approved then
      {
        decision = Perms.Approved_for_session;
        fetched = false;
        counter_tags = [];
      }
    else
      let decision = fetch () in
      if decision = Perms.Approved_for_session then
        List.iter
          (fun key -> approval_store_put store key Perms.Approved_for_session)
          keys;
      {
        decision;
        fetched = true;
        counter_tags =
          [ ("tool", tool_name); ("approved", decision_opaque_string decision) ];
      }

(* ---------- approvals.rs: ApprovalAction ---------- *)

type approval_action =
  | Exec_command of {
      id : string;
      environment_id : string;
      command : string list;
      hook_command : string;
      cwd : string;
      sandbox_permissions : sandbox_permissions;
      has_additional_permissions : bool;
      justification : string option;
      tty : bool;
      proposed_execpolicy_amendment : string list option;
    }
  | Write_stdin of {
      id : string;
      approval_id : string;
      environment_id : string;
      process_id : int;
      original_command : string;
      input : string;
      cwd : string;
      tty : bool;
      sandbox_permissions : sandbox_permissions;
      has_additional_permissions : bool;
      additional_permissions_preapproved : bool;
    }
  | Apply_patch of {
      id : string;
      environment_id : string;
      cwd : string;
      files : string list;
      patch : string;
      (* protocol FileChange map (serde-skipped upstream, but
         part of action equality); keys sorted for determinism *)
      changes : (string * Json.t) list;
      permissions_preapproved : bool;
    }
  | Mcp_tool_call of {
      id : string;
      environment_id : string;
      server : string;
      tool_name : string;
      arguments : Json.t option;
      connector_id : string option;
      connector_name : string option;
      approval_policy : ask_for_approval;
      reviewer_is_guardian : bool;
      allow_session_remember : bool;
      allow_persistent_approval : bool;
      hook_tool_name : string;
    }
  | Network_access of {
      id : string;
      turn_id : string;
      environment_id : string;
      target : string;
      host : string;
      protocol : string;
      port : int;
      hook_command : string;
      hook_run_id : string;
      command : string list;
      cwd : string;
      trigger_cwd : string option;
    }
  | Request_permissions of {
      id : string;
      environment_id : string;
      turn_id : string;
      reason : string option;
      permissions_json : Json.t;
    }

let action_tag = function
  | Exec_command _ -> "exec_command"
  | Write_stdin _ -> "write_stdin"
  | Apply_patch _ -> "apply_patch"
  | Mcp_tool_call _ -> "mcp_tool_call"
  | Network_access _ -> "network_access"
  | Request_permissions _ -> "request_permissions"

let action_environment_id = function
  | Exec_command { environment_id; _ }
  | Write_stdin { environment_id; _ }
  | Apply_patch { environment_id; _ }
  | Mcp_tool_call { environment_id; _ }
  | Network_access { environment_id; _ }
  | Request_permissions { environment_id; _ } ->
      environment_id

let local_environment_id = "local"

(* PermissionRequestPayload (sandboxing.rs) as built by
   ApprovalAction::permission_request_payload. tool_name is the
   structured HookToolName (hook_names.rs): canonical name
   serialized into hook stdin plus internal matcher aliases
   (apply_patch carries Write/Edit; bash is HookToolName::bash,
   canonical "Bash"). Non-local exec/write-stdin/network
   actions drop tool_cwd. *)
type permission_request_payload = {
  tool_name : Registry.hook_tool_name;
  tool_input : Json.t;
  tool_cwd : string option;
}

let bash_payload ~command ~description ~cwd =
  let fields =
    [ ("command", Json.String command) ]
    @ (match description with
      | Some d -> [ ("description", Json.String d) ]
      | None -> [])
  in
  { tool_name = Registry.hook_tool_name_bash; tool_input = Json.Object fields; tool_cwd = Some cwd }

let permission_request_payload action =
  let payload =
    match action with
    | Exec_command { hook_command; justification; cwd; sandbox_permissions; _ }
      ->
        let base =
          bash_payload ~command:hook_command ~description:justification ~cwd
        in
        if sandbox_permissions_requires_escalated sandbox_permissions then
          match base.tool_input with
          | Json.Object fields ->
              {
                base with
                tool_input =
                  Json.Object
                    (fields
                    @ [ ("sandbox_permissions", Json.String "require_escalated") ]);
              }
          | _ -> base
        else base
    | Write_stdin
        {
          id;
          approval_id;
          environment_id;
          process_id;
          input;
          cwd;
          tty;
          sandbox_permissions;
          has_additional_permissions;
          _;
        } ->
        {
          tool_name = Registry.hook_tool_name_new "write_stdin";
          tool_cwd = Some cwd;
          tool_input =
            Json.Object
              [
                ("session_id", Json.Int process_id);
                ("chars", Json.String input);
                ("parent_call_id", Json.String id);
                ("approval_id", Json.String approval_id);
                ("environment_id", Json.String environment_id);
                ("cwd", Json.String cwd);
                ("tty", Json.Bool tty);
                ( "sandbox_permissions",
                  Json.String
                    (match sandbox_permissions with
                    | Use_default -> "use_default"
                    | Require_escalated -> "require_escalated"
                    | With_additional_permissions ->
                        "with_additional_permissions") );
                ( "additional_permissions",
                  if has_additional_permissions then Json.Object [] else Json.Null
                );
              ];
        }
    | Apply_patch { patch; _ } ->
        {
          tool_name = Registry.hook_tool_name_apply_patch;
          tool_cwd = None;
          tool_input = Json.Object [ ("command", Json.String patch) ];
        }
    | Mcp_tool_call { hook_tool_name; arguments; _ } ->
        {
          tool_name = Registry.hook_tool_name_new hook_tool_name;
          tool_cwd = None;
          tool_input =
            (match arguments with Some v -> v | None -> Json.Object []);
        }
    | Network_access { hook_command; target; cwd; trigger_cwd; _ } ->
        bash_payload ~command:hook_command
          ~description:(Some ("network-access " ^ target))
          ~cwd:(Option.value trigger_cwd ~default:cwd)
    | Request_permissions { reason; permissions_json; _ } ->
        {
          tool_name = Registry.hook_tool_name_new "request_permissions";
          tool_cwd = None;
          tool_input =
            Json.Object
              [
                ( "reason",
                  match reason with
                  | Some r -> Json.String r
                  | None -> Json.Null );
                ("permissions", permissions_json);
              ];
        }
  in
  let drop_cwd =
    match action with
    | Exec_command { environment_id; _ }
    | Write_stdin { environment_id; _ }
    | Network_access { environment_id; _ } ->
        environment_id <> local_environment_id
    | _ -> false
  in
  if drop_cwd then { payload with tool_cwd = None } else payload

(* ApprovalCacheKey: only exec-command (canonicalized command +
   executable + cwd + tty + permissions) and apply-patch (one key
   per file) are cacheable; everything else yields no keys. *)
type approval_cache_key =
  | Exec_key of {
      environment_id : string;
      executable : string option;
      canonical_command : string list;
      cwd : string;
      tty : bool;
      sandbox_permissions : sandbox_permissions;
      has_additional_permissions : bool;
    }
  | Apply_patch_key of { environment_id : string; path : string }

let cache_keys ~canonicalize action =
  match action with
  | Exec_command
      {
        environment_id;
        command;
        cwd;
        tty;
        sandbox_permissions;
        has_additional_permissions;
        _;
      } ->
      [
        Exec_key
          {
            environment_id;
            executable =
              (match command with [] -> None | head :: _ -> Some head);
            canonical_command = canonicalize command;
            cwd;
            tty;
            sandbox_permissions;
            has_additional_permissions;
          };
      ]
  | Apply_patch { environment_id; files; _ } ->
      List.map
        (fun path -> Apply_patch_key { environment_id; path })
        files
  | Write_stdin _ | Mcp_tool_call _ | Network_access _
  | Request_permissions _ ->
      []

let cache_key_to_json = function
  | Exec_key k ->
      Json.Object
        [
          ("environment_id", Json.String k.environment_id);
          ( "executable",
            match k.executable with
            | Some e -> Json.String e
            | None -> Json.Null );
          ( "command",
            Json.Array (List.map (fun c -> Json.String c) k.canonical_command) );
          ("cwd", Json.String k.cwd);
          ("tty", Json.Bool k.tty);
        ]
  | Apply_patch_key k ->
      Json.Object
        [
          ("environment_id", Json.String k.environment_id);
          ("path", Json.String k.path);
        ]

let cache_key_string key = Json.to_string (cache_key_to_json key)

(* ---------- approvals.rs: context, resolution, routing ---------- *)

type approval_context = {
  exec_requirement : exec_approval_requirement option;
  call_id : string;
  tool_name : string;
  strict_auto_review : bool;
  approval_reason : string option;
  retry_reason : string option;
  has_network_approval_context : bool;
  cancelled : bool;
}

let requires_human_approval ctx =
  match ctx.exec_requirement with
  | Some (Needs_human_approval _) -> true
  | _ -> false

let sandbox_retry_approval_prefix = "sandbox-retry-"

(* A retry reviews the same item but a late reply to the first
   prompt must never authorize it: retries and managed human
   checkpoints get a fresh approval id. *)
let new_command_approval_id ctx ~fresh_id =
  if ctx.retry_reason <> None then
    Some (sandbox_retry_approval_prefix ^ fresh_id ())
  else if requires_human_approval ctx then Some (fresh_id ())
  else None

type resolution_source = Hook | Guardian | User

let resolution_source_to_string = function
  | Hook -> "hook"
  | Guardian -> "guardian"
  | User -> "user"

(* record_resolution: telemetry decision source mapping. *)
let decision_source_tag = function
  | Hook -> "config"
  | Guardian -> "automated_reviewer"
  | User -> "user"

type approval_resolution = {
  decision : review_decision;
  source : resolution_source;
}

type tool_error =
  | Rejected of string
  | Turn_aborted
  | Other_error of string

(* ApprovalResolution::into_tool_result (approvals.rs): an
   ApprovedMcpPolicyAmendment reaching the generic path is an
   internal error, never an approval; a network-policy deny
   amendment is a rejection whose wording depends on the
   source; TimedOut carries the acting model's auto-review
   timeout instructions verbatim (empty stays empty); Abort
   is TurnAborted, not a rejection. *)
let into_tool_result ~timeout_instructions resolution =
  match resolution.decision with
  | Perms.Approved_mcp_policy_amendment ->
      Error (Rejected "Error while requesting approval")
  | Perms.Network_policy_amendment_deny ->
      let rejection =
        match resolution.source with
        | Hook -> "rejected by configuration"
        | Guardian -> "automatic approval review denied the action"
        | User -> "rejected by user"
      in
      Error (Rejected rejection)
  | Perms.Denied rejection ->
      Error (Rejected (Option.value rejection ~default:"rejected by user"))
  | Perms.Timed_out -> Error (Rejected timeout_instructions)
  | Perms.Abort -> Error Turn_aborted
  | decision -> Ok decision

(* check_approval_requirement: managed human checkpoints cannot
   be satisfied by hooks, automated review, or reusable
   approvals; a policy-rejected prompt and strict-auto-review
   sessions fail before any reviewer is consulted. *)
let check_approval_requirement ctx ~prompt_rejected_by_policy =
  if not (requires_human_approval ctx) then Ok ()
  else
    match prompt_rejected_by_policy with
    | Some reason -> Error (Rejected reason)
    | None ->
        if ctx.strict_auto_review then
          Error
            (Rejected
               "Managed command policy requires human approval, but this \
                session requires automatic review.")
        else Ok ()

type hook_decision = Hook_allow | Hook_deny of string option | Hook_none

type approval_effects = {
  run_hooks : approval_action -> hook_decision;
  guardian_review : approval_action -> review_decision option;
  user_prompt : approval_action -> review_decision;
  prompt_rejected_by_policy : string option;
}

type approval_result = {
  resolution : approval_resolution;
  permission_request_run_id : string;
  early_return : bool;
}

(* Session::request_approval_with_user_prompt, in upstream order:
   1. managed-checkpoint gate;
   2. preapproved write-stdin sandbox override short-circuits;
   3. permission-request hooks (Allow satisfies only when no
      verdict is still needed; Deny is final from the hook);
   4. reviewer routing (guardian unless human approval is
      required, else the user prompt);
   5. an Approved outcome is re-checked against the managed
      gate, and a human-required approval that was not actually
      given by the user aborts. *)
let request_approval effects ctx action =
  let run_id =
    match action with
    | Network_access { hook_run_id; _ } -> hook_run_id
    | _ when ctx.retry_reason <> None -> ctx.call_id ^ ":retry"
    | _ -> ctx.call_id
  in
  let finish ?(early_return = false) resolution =
    { resolution; permission_request_run_id = run_id; early_return }
  in
  match
    check_approval_requirement ctx
      ~prompt_rejected_by_policy:effects.prompt_rejected_by_policy
  with
  | Error (Rejected reason) ->
      finish ~early_return:true
        { decision = Perms.Denied (Some reason); source = Hook }
  | Error _ ->
      finish ~early_return:true { decision = Perms.Abort; source = Hook }
  | Ok () -> (
      let preapproved_write_stdin =
        match action with
        | Write_stdin
            { sandbox_permissions; additional_permissions_preapproved; _ } ->
            sandbox_permissions_requests_override sandbox_permissions
            && additional_permissions_preapproved
        | _ -> false
      in
      if preapproved_write_stdin then
        finish ~early_return:true { decision = Perms.Approved; source = User }
      else
        let needs_verdict = requires_human_approval ctx in
        let resolution =
          match effects.run_hooks action with
          | Hook_allow when not needs_verdict ->
              { decision = Perms.Approved; source = Hook }
          | Hook_deny message ->
              { decision = Perms.Denied message; source = Hook }
          | Hook_allow | Hook_none ->
              if needs_verdict then
                { decision = effects.user_prompt action; source = User }
              else
                match effects.guardian_review action with
                | Some decision -> { decision; source = Guardian }
                | None ->
                    { decision = effects.user_prompt action; source = User }
        in
        let resolution =
          if resolution.decision = Perms.Approved then
            match
              check_approval_requirement ctx
                ~prompt_rejected_by_policy:effects.prompt_rejected_by_policy
            with
            | Error (Rejected reason) ->
                { resolution with decision = Perms.Denied (Some reason) }
            | _ ->
                if requires_human_approval ctx && resolution.source <> User then
                  { resolution with decision = Perms.Abort }
                else resolution
          else resolution
        in
        finish resolution)

(* request_guardian_approval cancellation wording: a cancelled
   context denies before the guardian model is consulted, with
   network approvals carrying their own message. *)
let guardian_cancellation_decision ctx action =
  if not ctx.cancelled then None
  else
    match action with
    | Network_access _ ->
        Some (Perms.Denied (Some "network approval cancelled"))
    | _ -> Some (Perms.Denied (Some "approval cancelled"))

(* request_user_approval available-decision sets: a managed
   human checkpoint (human_once) and network approvals offer
   only approve/abort; apply-patch prompts only when there are
   changes and permissions were not preapproved. *)
let user_available_decisions ctx action =
  let human_once = requires_human_approval ctx in
  match action with
  | Network_access _ -> [ Perms.Approved; Perms.Abort ]
  | _ when human_once -> [ Perms.Approved; Perms.Abort ]
  | Apply_patch { files = []; _ } -> []
  | Apply_patch { permissions_preapproved = true; _ } -> []
  | _ ->
      [ Perms.Approved; Perms.Approved_for_session; Perms.Abort ]

let user_prompt_needed ctx action = user_available_decisions ctx action <> []

(* ---------- network_approval.rs: service objects ---------- *)

let reason_not_allowed = "not_allowed"

let abandoned_network_approval_message =
  "network approval was cancelled before a decision was returned"

type network_protocol = Http | Https | Socks5_tcp | Socks5_udp

let protocol_key_label = function
  | Http -> "http"
  | Https -> "https"
  | Socks5_tcp -> "socks5-tcp"
  | Socks5_udp -> "socks5-udp"

type host_approval_key = {
  environment_id : string;
  host : string; (* lower-cased at construction *)
  protocol_label : string;
  port : int;
}

let host_key ~environment_id ~host ~protocol ~port =
  {
    environment_id;
    host = String.lowercase_ascii host;
    protocol_label = protocol_key_label protocol;
    port;
  }

(* HostApprovalKey::from_request *)
let host_key_from_request ~environment_id ~host ~protocol ~port =
  host_key ~environment_id ~host ~protocol ~port

let host_key_string k =
  Printf.sprintf "%s|%s|%s|%d" k.environment_id k.host k.protocol_label k.port

let approval_id_for_key k =
  Printf.sprintf "network#%s#%s#%s#%d" k.environment_id k.protocol_label
    k.host k.port

let format_network_target ~protocol ~host ~port =
  Printf.sprintf "%s://%s:%d" protocol host port

type pending_approval_decision = Allow_once | Allow_for_session | Deny

type network_decision = Net_allow | Net_deny of string

let pending_decision_to_network = function
  | Allow_once | Allow_for_session -> Net_allow
  | Deny -> Net_deny reason_not_allowed

let allows_network_approval_flow = function Ask_never -> false | _ -> true

let permission_profile_allows_network_approval_flow = function
  | `Managed -> true
  | `Disabled | `External -> false

(* events.rs truncate_rejection_message: 900-token middle
   truncation (utils/string truncate_middle_with_token_budget),
   marker included; not a bare byte cap. *)
let rejection_message_max_tokens = 900

let truncate_rejection_message message =
  fst
    (Codex_truncation.truncate_middle_with_token_budget message
       rejection_message_max_tokens)

let network_approval_outcome_to_result = function
  | Some rejection -> Error (Rejected (truncate_rejection_message rejection))
  | None -> Ok ()

(* CancellationToken: shared, one-way. *)
type cancellation_token = { mutable cancelled : bool }

let create_cancellation_token () = { cancelled = false }
let cancel_token token = token.cancelled <- true
let token_is_cancelled token = token.cancelled

let abandoned_network_approval_outcome token =
  if token.cancelled then Some abandoned_network_approval_message else None

(* ToolName (protocol/src/tool_name.rs): namespace split is
   preserved; Display concatenates a non-default namespace. *)
type tool_name = { tool_namespace : string option; tool_name : string }

let plain_tool_name name = { tool_namespace = None; tool_name = name }

let namespaced_tool_name namespace name =
  { tool_namespace = Some namespace; tool_name = name }

let tool_name_is_default_namespace = function
  | { tool_namespace = None; _ }
  | { tool_namespace = Some ("" | "functions"); _ } ->
      true
  | _ -> false

let tool_name_to_string name =
  match name.tool_namespace with
  | Some namespace when not (tool_name_is_default_namespace name) ->
      namespace ^ name.tool_name
  | _ -> name.tool_name

(* GuardianNetworkAccessTrigger, preserved verbatim per call. *)
type guardian_network_access_trigger = {
  trigger_call_id : string;
  trigger_tool_name : string;
  trigger_command : string list;
  trigger_cwd : string;
  trigger_sandbox_permissions : string;
  trigger_additional_permissions : string option;
  trigger_justification : string option;
  trigger_tty : bool option;
}

type active_network_approval_call = {
  registration_id : string;
  turn_id : string;
  root_turn_id : string option;
  trigger : guardian_network_access_trigger;
  call_tool_name : tool_name;
  command : string;
  call_environment_id : string;
  call_cancellation_token : cancellation_token;
}

(* PendingHostApproval: OnceLock decision; the first publish
   wins, later publishes are dropped. *)
type pending_host_approval = {
  mutable decided : pending_approval_decision option;
  mutable waiters : int;
}

let create_pending_host_approval () = { decided = None; waiters = 0 }

let pending_set_decision pending decision =
  match pending.decided with
  | Some _ -> false
  | None ->
      pending.decided <- Some decision;
      true

(* NetworkApprovalService.  session_policy_commit is the
   one-permit semaphore serializing policy writes against
   readers: while a commit permit is held, readers wait (here:
   they observe [Commit_pending] and must retry after release)
   and the policy cannot be discarded. *)
type network_approval_service = {
  mutable session_approved_hosts : string list;
  mutable session_denied_hosts : string list;
  mutable manual_prompt_hosts : string list;
  mutable pending : (string * pending_host_approval) list;
  mutable active_calls : (string * active_network_approval_call) list;
  mutable call_outcomes : (string * string) list;
  mutable manual_prompt_permit_taken : bool;
  mutable session_policy_commit_taken : bool;
  mutable shared_ingress_registered : bool;
}

let create_network_approval_service () =
  {
    session_approved_hosts = [];
    session_denied_hosts = [];
    manual_prompt_hosts = [];
    pending = [];
    active_calls = [];
    call_outcomes = [];
    manual_prompt_permit_taken = false;
    session_policy_commit_taken = false;
    shared_ingress_registered = false;
  }

let pending_key_string ~host ~turn_id ~execution_id =
  host_key_string host ^ "|" ^ turn_id ^ "|"
  ^ Option.value execution_id ~default:""

(* get_or_create_pending_approval: concurrent requests for the
   same (host, turn, execution) share one pending approval;
   only the creator is the owner. *)
let get_or_create_pending_approval service ~host ~turn_id ~execution_id =
  let key = pending_key_string ~host ~turn_id ~execution_id in
  match List.assoc_opt key service.pending with
  | Some existing ->
      existing.waiters <- existing.waiters + 1;
      (existing, false)
  | None ->
      let created = create_pending_host_approval () in
      created.waiters <- 1;
      service.pending <- (key, created) :: service.pending;
      (created, true)

(* PendingHostApprovalOwner: removes and resolves the exact
   pending generation it created.  Dropping an unfinished
   owner publishes decision_on_drop (Deny by default), so
   coalesced waiters fail closed, and never deletes a newer
   same-key replacement. *)
type pending_host_approval_owner = {
  owner_service : network_approval_service;
  owner_host : host_approval_key;
  owner_turn_id : string;
  owner_execution_id : string option;
  owner_pending : pending_host_approval;
  owner_execution_cancellation : cancellation_token option;
  mutable decision_on_drop : pending_approval_decision;
  mutable owner_completed : bool;
  mutable owner_prompt_permit_held : bool;
}

let create_pending_owner service ~host ~turn_id ~execution_id ~pending
    ~execution_cancellation =
  {
    owner_service = service;
    owner_host = host;
    owner_turn_id = turn_id;
    owner_execution_id = execution_id;
    owner_pending = pending;
    owner_execution_cancellation = execution_cancellation;
    decision_on_drop = Deny;
    owner_completed = false;
    owner_prompt_permit_held = false;
  }

let set_decision_on_drop owner decision = owner.decision_on_drop <- decision

let owner_cancel_execution_if_denied owner decision =
  if decision = Deny then
    Option.iter cancel_token owner.owner_execution_cancellation

let owner_publish_and_remove owner decision =
  let service = owner.owner_service in
  let hk = host_key_string owner.owner_host in
  (* A session grant closes the endpoint prompt queue; other
     decisions return the permit to the next waiter. *)
  if owner.owner_prompt_permit_held then begin
    owner.owner_prompt_permit_held <- false;
    service.manual_prompt_permit_taken <- false;
    if decision = Allow_for_session then
      service.manual_prompt_hosts <-
        List.filter (fun h -> h <> hk) service.manual_prompt_hosts
  end;
  (* Remove only this generation: a stale owner must not
     delete a replacement registered under the same key. *)
  let key =
    pending_key_string ~host:owner.owner_host ~turn_id:owner.owner_turn_id
      ~execution_id:owner.owner_execution_id
  in
  (match List.assoc_opt key service.pending with
  | Some current when current == owner.owner_pending ->
      service.pending <- List.remove_assoc key service.pending
  | _ -> ());
  ignore (pending_set_decision owner.owner_pending decision)

let complete_pending_owner owner decision =
  owner_cancel_execution_if_denied owner decision;
  owner_publish_and_remove owner decision;
  owner.owner_completed <- true

let drop_pending_owner_record owner =
  if not owner.owner_completed then begin
    owner_cancel_execution_if_denied owner owner.decision_on_drop;
    owner_publish_and_remove owner owner.decision_on_drop;
    owner.owner_completed <- true
  end

(* Legacy key-addressed publish, kept for existing callers:
   resolves whatever generation is current for the key.
   Session approved/denied sets are NOT written here; upstream
   writes them in the inline-policy commit path below. *)
let publish_pending_decision service ~host ~turn_id ~execution_id decision =
  let key = pending_key_string ~host ~turn_id ~execution_id in
  (match List.assoc_opt key service.pending with
  | Some pending ->
      ignore (pending_set_decision pending decision);
      service.pending <- List.remove_assoc key service.pending
  | None -> ());
  pending_decision_to_network decision

let drop_pending_owner service ~host ~turn_id ~execution_id ~decision_on_drop =
  publish_pending_decision service ~host ~turn_id ~execution_id
    decision_on_drop

(* session_policy_commit permit (one permit). *)
let try_acquire_session_policy_commit service =
  if service.session_policy_commit_taken then false
  else begin
    service.session_policy_commit_taken <- true;
    true
  end

let release_session_policy_commit service =
  service.session_policy_commit_taken <- false

(* session_host_decision: readers wait for an in-flight
   commit; a session denial wins over a session approval. *)
type session_host_decision_result =
  | Commit_pending
  | Session_decision of network_decision option

let session_host_decision_result service host =
  if service.session_policy_commit_taken then Commit_pending
  else
    let hk = host_key_string host in
    if List.mem hk service.session_denied_hosts then
      Session_decision (Some (Net_deny reason_not_allowed))
    else if List.mem hk service.session_approved_hosts then
      Session_decision (Some Net_allow)
    else Session_decision None

let session_host_decision service host =
  match session_host_decision_result service host with
  | Session_decision decision -> decision
  | Commit_pending -> Some (Net_deny reason_not_allowed)

(* can_discard_session_policy: idle eviction must preserve
   host decisions, including a policy being committed. *)
let can_discard_session_policy service =
  (not service.session_policy_commit_taken)
  && service.session_approved_hosts = []
  && service.session_denied_hosts = []

(* sync_session_approved_hosts_to: replace the target
   session's approval cache with the source session's
   currently approved hosts, after any in-flight source
   commit lands.  Stale grants in the target that the source
   no longer holds must not survive the sync; a union would
   keep approving hosts the source session never granted.
   Returns false while the source commit is pending (the
   caller retries after release); the target is untouched
   until then. *)
let sync_session_approved_hosts_to_result ~from ~into =
  if from.session_policy_commit_taken then false
  else begin
    into.session_approved_hosts <-
      List.map (fun hk -> hk) from.session_approved_hosts;
    true
  end

let sync_session_approved_hosts_to ~from ~into =
  ignore (sync_session_approved_hosts_to_result ~from ~into)

(* Inline-policy commit for an approved review decision
   (network_approval.rs handle_inline_policy_request): a
   session denial already recorded for the host overrides a
   fresh approval, including ApprovedForSession. *)
type approved_review = Approved_once | Approved_for_session

let commit_approved_decision service host review =
  let hk = host_key_string host in
  if List.mem hk service.session_denied_hosts then Deny
  else
    match review with
    | Approved_for_session ->
        if not (List.mem hk service.session_approved_hosts) then
          service.session_approved_hosts <- hk :: service.session_approved_hosts;
        Allow_for_session
    | Approved_once -> Allow_once

(* Network-policy amendment commit: Allow clears any session
   denial and records the grant; Deny clears any grant and
   records the denial. *)
let commit_network_policy_amendment service host ~allow =
  let hk = host_key_string host in
  if allow then begin
    service.session_denied_hosts <-
      List.filter (fun h -> h <> hk) service.session_denied_hosts;
    if not (List.mem hk service.session_approved_hosts) then
      service.session_approved_hosts <- hk :: service.session_approved_hosts;
    Allow_for_session
  end
  else begin
    service.session_approved_hosts <-
      List.filter (fun h -> h <> hk) service.session_approved_hosts;
    if not (List.mem hk service.session_denied_hosts) then
      service.session_denied_hosts <- hk :: service.session_denied_hosts;
    Deny
  end

(* Manual prompts serialize on a single permit. *)
let try_take_manual_prompt_permit service =
  if service.manual_prompt_permit_taken then false
  else begin
    service.manual_prompt_permit_taken <- true;
    true
  end

let release_manual_prompt_permit service =
  service.manual_prompt_permit_taken <- false

(* Active call registry + attribution: exactly one active
   call attributes an untagged proxy request; zero or many is
   unattributed / ambiguous and never guesses. *)
type call_attribution =
  | Attribution_none
  | Attribution_single of active_network_approval_call
  | Attribution_ambiguous

let register_active_call service call =
  service.active_calls <-
    (call.registration_id, call)
    :: List.remove_assoc call.registration_id service.active_calls;
  call

let register_call service ~registration_id ~execution_id =
  let call =
    {
      registration_id;
      turn_id = "";
      root_turn_id = None;
      trigger =
        {
          trigger_call_id = registration_id;
          trigger_tool_name = "exec_command";
          trigger_command = [];
          trigger_cwd = "";
          trigger_sandbox_permissions = "UseDefault";
          trigger_additional_permissions = None;
          trigger_justification = None;
          trigger_tty = None;
        };
      call_tool_name = plain_tool_name "exec_command";
      command = "";
      call_environment_id = Option.value execution_id ~default:"";
      call_cancellation_token = create_cancellation_token ();
    }
  in
  ignore (register_active_call service call)

let resolve_active_call_attribution service =
  match service.active_calls with
  | [] -> Attribution_none
  | [ (_, call) ] -> Attribution_single call
  | _ -> Attribution_ambiguous

let resolve_single_active_call service =
  match resolve_active_call_attribution service with
  | Attribution_single call -> Some call
  | Attribution_none | Attribution_ambiguous -> None

let resolve_active_call_by_execution_id service execution_id =
  List.assoc_opt execution_id service.active_calls

(* resolve_request_attribution: a verified execution tag
   establishes the owner and its root turn, but only when the
   request environment matches the call environment; an
   untagged request may use the single active call without
   inheriting its root. *)
type network_request_attribution = {
  owner_call : active_network_approval_call option;
  attribution_environment_id : string option;
  reviewed_action_root_turn_id : string option;
}

let resolve_request_attribution service ~execution_id ~environment_id =
  match execution_id with
  | Some execution_id -> (
      match resolve_active_call_by_execution_id service execution_id with
      | None -> None
      | Some call ->
          let environment_id =
            Option.value environment_id ~default:call.call_environment_id
          in
          if call.call_environment_id = environment_id then
            Some
              {
                owner_call = Some call;
                attribution_environment_id = Some environment_id;
                reviewed_action_root_turn_id = call.root_turn_id;
              }
          else None)
  | None -> (
      match environment_id with
      | Some environment_id ->
          let owner_call =
            match resolve_active_call_attribution service with
            | Attribution_single call
              when call.call_environment_id = environment_id ->
                Some call
            | _ -> None
          in
          Some
            {
              owner_call;
              attribution_environment_id = Some environment_id;
              reviewed_action_root_turn_id = None;
            }
      | None -> (
          match resolve_active_call_attribution service with
          | Attribution_none ->
              Some
                {
                  owner_call = None;
                  attribution_environment_id = None;
                  reviewed_action_root_turn_id = None;
                }
          | Attribution_single call ->
              Some
                {
                  owner_call = Some call;
                  attribution_environment_id = Some call.call_environment_id;
                  reviewed_action_root_turn_id = None;
                }
          | Attribution_ambiguous -> None))

(* Call outcomes.  Explicit network-review outcomes replace
   generic blocked-request fallbacks; fallbacks never replace
   an outcome already recorded.  Recording an outcome for an
   inactive call is a no-op and cancels nothing. *)
let store_call_outcome service ~registration_id ~outcome =
  match List.assoc_opt registration_id service.active_calls with
  | None -> None
  | Some call ->
      service.call_outcomes <-
        (registration_id, outcome)
        :: List.remove_assoc registration_id service.call_outcomes;
      Some call.call_cancellation_token

let record_call_outcome service ~registration_id ~outcome =
  Option.iter cancel_token
    (store_call_outcome service ~registration_id ~outcome)

let record_call_outcome_if_absent service ~registration_id ~outcome =
  match List.assoc_opt registration_id service.active_calls with
  | None -> ()
  | Some call ->
      if not (List.mem_assoc registration_id service.call_outcomes) then
        service.call_outcomes <-
          (registration_id, outcome) :: service.call_outcomes;
      cancel_token call.call_cancellation_token

let take_call_outcome service registration_id =
  let outcome = List.assoc_opt registration_id service.call_outcomes in
  service.call_outcomes <- List.remove_assoc registration_id service.call_outcomes;
  outcome

(* network_policy_decision.rs denied_network_policy_message *)
type blocked_request = {
  blocked_host : string;
  blocked_reason : string;
  blocked_client : string option;
  blocked_method : string option;
  blocked_mode : string option;
  blocked_protocol : string;
  blocked_decision : string option;
  blocked_source : string option;
  blocked_port : int option;
  blocked_execution_id : string option;
}

let trim_ascii s =
  let n = String.length s in
  let is_space c = c = ' ' || c = '\t' || c = '\n' || c = '\r' in
  let rec lo i = if i < n && is_space s.[i] then lo (i + 1) else i in
  let rec hi i = if i > 0 && is_space s.[i - 1] then hi (i - 1) else i in
  let a = lo 0 and b = hi n in
  if b <= a then "" else String.sub s a (b - a)

let denied_network_policy_message blocked =
  match blocked.blocked_decision with
  | Some "deny" ->
      let host = trim_ascii blocked.blocked_host in
      if host = "" then Some "Network access was blocked by policy."
      else
        let detail =
          match blocked.blocked_reason with
          | "denied" ->
              "domain is explicitly denied by policy and cannot be approved \
               from this prompt"
          | "not_allowed" ->
              "domain is not on the allowlist for the current sandbox mode"
          | "not_allowed_local" ->
              "local/private network addresses are blocked by the sandbox \
               policy"
          | "method_not_allowed" ->
              "request method is blocked by the current network mode"
          | "proxy_disabled" -> "network proxy is disabled"
          | _ -> "request is blocked by network policy"
        in
        Some
          (Printf.sprintf "Network access to %S was blocked: %s." host detail)
  | _ -> None

(* record_blocked_request: an execution-tagged denial targets
   that call; an untagged denial targets the single active
   call only, never a guessed one among many. *)
let record_blocked_request service blocked =
  match denied_network_policy_message blocked with
  | None -> ()
  | Some message ->
      let owner_call =
        match blocked.blocked_execution_id with
        | Some execution_id ->
            resolve_active_call_by_execution_id service execution_id
        | None -> resolve_single_active_call service
      in
      Option.iter
        (fun call ->
          record_call_outcome_if_absent service
            ~registration_id:call.registration_id ~outcome:message)
        owner_call

(* sandboxing violation.rs record_network_sandbox_violation *)
let debug_string_option = function
  | None -> "None"
  | Some value -> Printf.sprintf "Some(%S)" value

let network_sandbox_violation_log blocked =
  let port =
    match blocked.blocked_port with
    | None -> "None"
    | Some port -> Printf.sprintf "Some(%d)" port
  in
  let mode =
    match blocked.blocked_mode with
    | None -> "None"
    | Some mode -> Printf.sprintf "Some(%s)" mode
  in
  Printf.sprintf
    "recorded sandbox violation: resource=network \
     backend=managed_network_proxy protocol=%s host=%s port=%s reason=%s \
     method=%s mode=%s client=%s decision=%s source=%s"
    blocked.blocked_protocol blocked.blocked_host port blocked.blocked_reason
    (debug_string_option blocked.blocked_method)
    mode
    (debug_string_option blocked.blocked_client)
    (debug_string_option blocked.blocked_decision)
    (debug_string_option blocked.blocked_source)

(* build_blocked_request_observer: marks shared ingress and
   logs the violation before recording the outcome.  The log
   sink is injected (mock IO seam). *)
let build_blocked_request_observer service ~log =
  service.shared_ingress_registered <- true;
  fun blocked ->
    log (network_sandbox_violation_log blocked);
    record_blocked_request service blocked

(* NetworkApprovalRegistration::finish is idempotent
   (OnceLock): the first finish removes the call and takes
   its outcome; later finishes return the same outcome.
   Dropping the registration finishes it. *)
type network_registration = {
  registration_id : string;
  mutable finish_outcome : string option option;
  mutable registration_refcount : int;
}

let create_network_registration registration_id =
  { registration_id; finish_outcome = None; registration_refcount = 1 }

let finish_registration service registration =
  match registration.finish_outcome with
  | Some outcome -> outcome
  | None ->
      service.active_calls <-
        List.remove_assoc registration.registration_id service.active_calls;
      let outcome = take_call_outcome service registration.registration_id in
      registration.finish_outcome <- Some outcome;
      outcome

(* Arc<NetworkApprovalRegistration> clone/drop: the call
   stays attributed until the last owner drops. *)
let clone_network_registration registration =
  registration.registration_refcount <-
    registration.registration_refcount + 1;
  registration

let drop_network_registration service registration =
  registration.registration_refcount <-
    registration.registration_refcount - 1;
  if registration.registration_refcount <= 0 then
    ignore (finish_registration service registration)

type deferred_network_approval = {
  registration : network_registration;
  deferred_cancellation_token : cancellation_token;
  mutable cancelled : bool;
  has_execution_proxy : bool;
  shared_ingress_for_remote : bool;
}

let create_deferred_network_approval ~registration ~cancellation_token =
  {
    registration;
    deferred_cancellation_token = cancellation_token;
    cancelled = false;
    has_execution_proxy = false;
    shared_ingress_for_remote = false;
  }

let clone_deferred_network_approval deferred =
  ignore (clone_network_registration deferred.registration);
  deferred

let drop_deferred_network_approval service deferred =
  drop_network_registration service deferred.registration

let finish_deferred_network_approval_record service deferred =
  let outcome =
    match finish_registration service deferred.registration with
    | Some _ as outcome -> outcome
    | None ->
        if deferred.cancelled || deferred.deferred_cancellation_token.cancelled
        then Some abandoned_network_approval_message
        else None
  in
  network_approval_outcome_to_result outcome

let finish_deferred_network_approval service deferred =
  finish_deferred_network_approval_record service deferred

(* begin_network_approval gate: no proxy, a Never policy, or
   a non-managed permission profile means no approval flow
   at all (the sandbox/proxy default decides). *)
type begin_network_approval =
  | No_network_approval_flow
  | Active_flow of deferred_network_approval

let begin_network_approval service ~has_proxy ~policy ~profile
    ~registration_id ~execution_id =
  if
    (not has_proxy)
    || (not (allows_network_approval_flow policy))
    || not (permission_profile_allows_network_approval_flow profile)
  then No_network_approval_flow
  else begin
    register_call service ~registration_id ~execution_id;
    Active_flow
      {
        registration = create_network_registration registration_id;
        deferred_cancellation_token = create_cancellation_token ();
        cancelled = false;
        has_execution_proxy = true;
        shared_ingress_for_remote = false;
      }
  end

(* ---------- orchestrator.rs: run order ---------- *)

type attempt_outcome =
  | Attempt_succeeded
  | Attempt_sandbox_denied of string
  | Attempt_failed of string

type orchestrator_plan = {
  approval_required : bool;
  first_attempt_bypass_sandbox : bool;
  retry_without_sandbox_allowed : bool;
  retry_reason : string option;
}

(* ToolOrchestrator::run: Forbidden short-circuits before any
   approval; Skip (without strict auto review) runs unapproved;
   otherwise approval first, then the sandboxed attempt. A
   sandbox-denied attempt may retry without the sandbox only
   when policy allows prompting again (never under Never or
   OnRequest without a fresh approval) and denied reads are not
   in play; the retry re-approves with a retry reason. *)
let orchestrator_plan ~requirement ~policy ~strict_auto_review
    ~has_denied_reads =
  match requirement with
  | Forbidden _ ->
      {
        approval_required = false;
        first_attempt_bypass_sandbox = false;
        retry_without_sandbox_allowed = false;
        retry_reason = None;
      }
  | Skip { bypass_sandbox; _ } when not strict_auto_review ->
      {
        approval_required = false;
        first_attempt_bypass_sandbox = bypass_sandbox;
        retry_without_sandbox_allowed = false;
        retry_reason = None;
      }
  | Skip _ | Needs_approval _ | Needs_human_approval _ ->
      let retry_allowed =
        (not has_denied_reads)
        &&
        match policy with
        | Ask_never | Ask_on_request -> false
        | Ask_unless_trusted | Ask_granular _ -> true
      in
      {
        approval_required = true;
        first_attempt_bypass_sandbox = false;
        retry_without_sandbox_allowed = retry_allowed;
        retry_reason =
          (if retry_allowed then
             Some "command failed; retry without sandbox?"
           else None);
      }

let sandbox_retry_reason = "command failed; retry without sandbox?"
