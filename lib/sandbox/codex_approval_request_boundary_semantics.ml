(* Completeness deepening round 57 (sandbox line): approval
   request / sandbox-policy protocol boundary, semantic 1:1
   against upstream 52baeae.  Census: remaining plan-only 0
   (round 4, re-verified), absent-by-name 0 (round 53), guardian
   absent-by-name 0 (round 43); this round re-embodies the
   shallow production projections at the approval-request and
   legacy SandboxPolicy boundary under upstream names with the
   exact control flow, and fixes the production deviations
   listed in COVERAGE.md round 57.  54 bodies:
   - protocol/src/approvals.rs (22): ExecPolicyAmendment::new /
     command / From<Vec<String>> (serde-transparent), Network
     ApprovalProtocol serde names + Https aliases,
     NetworkPolicyRuleAction serde names, GuardianRiskLevel /
     GuardianUserAuthorization / GuardianAssessmentOutcome /
     GuardianAssessmentStatus / GuardianAssessmentDecisionSource /
     GuardianCommandSource / GuardianReviewReason serde tables
     (the last with #[serde(other)] Unknown), ExecApprovalKind
     default + serde names, SANDBOX_RETRY_APPROVAL_PREFIX,
     ExecApprovalRequestEvent::starts_command /
     effective_approval_id / effective_available_decisions /
     default_available_decisions, ElicitationRequest mode tags,
     ElicitationAction serde names, EscalationPermissions arm
     selection;
   - protocol/src/protocol.rs (18): AskForApproval serde/strum
     names + on-failure alias + granular-is-a-table, the five
     GranularApprovalConfig allows_* bodies, ReviewDecision
     Default / denied / to_opaque_string / serde variant names,
     NetworkAccess default / is_enabled / serde names,
     SandboxPolicy::new_read_only_policy /
     new_workspace_write_policy / has_full_disk_read_access /
     has_full_disk_write_access / has_full_network_access /
     get_writable_roots_with_cwd, WritableRoot::is_path_writable /
     path_contains_protected_metadata_name;
   - utils/absolute-path (14): maybe_expand_home_directory,
     absolutize / absolutize_from / normalize_path,
     from_absolute_path, from_absolute_path_checked,
     resolve_path_against_base, join, join_literal, parent,
     ancestors, home_directory, normalize_windows_device_path,
     is_windows_drive_absolute_path, Path::components /
     starts_with / equality component semantics.
   Upstream allowances kept exactly, never tightened:
   from_absolute_path does not require an absolute path, so a
   relative cwd or TMPDIR becomes a writable root under the
   process cwd and "~/..." expands through the home guard;
   ".." above the absolutize base is silently dropped;
   has_full_disk_read_access is unconditionally true even for
   read-only; an explicitly empty available_decisions list is
   honoured instead of falling back; a Deny-only network
   amendment proposal offers no amendment decision; and
   "/a/../b" starts with "/a" because ParentDir is a literal
   component.  platform_verified = false.
   ococ overlap registered only: no ococ approval-request or
   sandbox-policy protocol code. *)

let platform_verified = false
let deepened_count = 54

module A = Codex_approval
module S = Codex_sandbox_policy

(* ================= approvals.rs ================= *)

type exec_policy_amendment = A.exec_policy_amendment = {
  command : string list;
}

let exec_policy_amendment_new command = { command }
let exec_policy_amendment_command amendment = amendment.command
let exec_policy_amendment_from_vec = exec_policy_amendment_new

type network_approval_protocol = A.network_approval_protocol =
  | Http
  | Https
  | Socks5_tcp
  | Socks5_udp

let network_approval_protocol_serde_name =
  A.network_approval_protocol_to_string

let network_approval_protocol_of_serde_name =
  A.network_approval_protocol_of_string

type network_policy_rule_action = A.network_policy_rule_action =
  | Allow_action
  | Deny_action

let network_policy_rule_action_serde_name =
  A.network_policy_rule_action_to_string

let network_policy_rule_action_of_serde_name =
  A.network_policy_rule_action_of_string

(* Guardian enum serde tables (approvals.rs).  These are the wire
   spellings only; the assessment bodies live in the guardian
   modules. *)
type guardian_risk_level = Low_risk | Medium_risk | High_risk | Critical_risk

let guardian_risk_level_serde_name = function
  | Low_risk -> "low"
  | Medium_risk -> "medium"
  | High_risk -> "high"
  | Critical_risk -> "critical"

let guardian_risk_level_of_serde_name = function
  | "low" -> Some Low_risk
  | "medium" -> Some Medium_risk
  | "high" -> Some High_risk
  | "critical" -> Some Critical_risk
  | _ -> None

type guardian_user_authorization =
  | Unknown_authorization
  | Low_authorization
  | Medium_authorization
  | High_authorization

let guardian_user_authorization_serde_name = function
  | Unknown_authorization -> "unknown"
  | Low_authorization -> "low"
  | Medium_authorization -> "medium"
  | High_authorization -> "high"

let guardian_user_authorization_of_serde_name = function
  | "unknown" -> Some Unknown_authorization
  | "low" -> Some Low_authorization
  | "medium" -> Some Medium_authorization
  | "high" -> Some High_authorization
  | _ -> None

type guardian_assessment_outcome = Allow_outcome | Deny_outcome

let guardian_assessment_outcome_serde_name = function
  | Allow_outcome -> "allow"
  | Deny_outcome -> "deny"

let guardian_assessment_outcome_of_serde_name = function
  | "allow" -> Some Allow_outcome
  | "deny" -> Some Deny_outcome
  | _ -> None

type guardian_assessment_status =
  | In_progress_status
  | Approved_status
  | Denied_status
  | Timed_out_status
  | Aborted_status

let guardian_assessment_status_serde_name = function
  | In_progress_status -> "in_progress"
  | Approved_status -> "approved"
  | Denied_status -> "denied"
  | Timed_out_status -> "timed_out"
  | Aborted_status -> "aborted"

let guardian_assessment_status_of_serde_name = function
  | "in_progress" -> Some In_progress_status
  | "approved" -> Some Approved_status
  | "denied" -> Some Denied_status
  | "timed_out" -> Some Timed_out_status
  | "aborted" -> Some Aborted_status
  | _ -> None

(* The only decision source upstream admits; any other spelling is
   a deserialization error, not a fallback. *)
type guardian_assessment_decision_source = Agent_source

let guardian_assessment_decision_source_serde_name = function
  | Agent_source -> "agent"

let guardian_assessment_decision_source_of_serde_name = function
  | "agent" -> Some Agent_source
  | _ -> None

type guardian_command_source = Shell_source | Unified_exec_source

let guardian_command_source_serde_name = function
  | Shell_source -> "shell"
  | Unified_exec_source -> "unified_exec"

let guardian_command_source_of_serde_name = function
  | "shell" -> Some Shell_source
  | "unified_exec" -> Some Unified_exec_source
  | _ -> None

(* #[serde(other)] on Unknown: every unrecognized spelling,
   including a future upstream reason, deserializes to Unknown
   instead of failing; serialization of Unknown is "unknown". *)
type guardian_review_reason =
  | Policy_reason
  | Fresh_required_reason
  | Missing_score_reason
  | Stale_score_reason
  | Invalid_score_reason
  | Incompatible_compaction_reason
  | Elevated_risk_reason
  | Scoring_failure_reason
  | Authorization_changed_reason
  | Unknown_reason

let guardian_review_reason_serde_name = function
  | Policy_reason -> "policy"
  | Fresh_required_reason -> "fresh_required"
  | Missing_score_reason -> "missing_score"
  | Stale_score_reason -> "stale_score"
  | Invalid_score_reason -> "invalid_score"
  | Incompatible_compaction_reason -> "incompatible_compaction"
  | Elevated_risk_reason -> "elevated_risk"
  | Scoring_failure_reason -> "scoring_failure"
  | Authorization_changed_reason -> "authorization_changed"
  | Unknown_reason -> "unknown"

let guardian_review_reason_of_serde_name = function
  | "policy" -> Policy_reason
  | "fresh_required" -> Fresh_required_reason
  | "missing_score" -> Missing_score_reason
  | "stale_score" -> Stale_score_reason
  | "invalid_score" -> Invalid_score_reason
  | "incompatible_compaction" -> Incompatible_compaction_reason
  | "elevated_risk" -> Elevated_risk_reason
  | "scoring_failure" -> Scoring_failure_reason
  | "authorization_changed" -> Authorization_changed_reason
  | _ -> Unknown_reason

type exec_approval_kind = A.exec_approval_kind =
  | Command_kind
  | Human_command_kind
  | Write_stdin_kind

let exec_approval_kind_default = A.default_exec_approval_kind
let exec_approval_kind_serde_name = A.exec_approval_kind_to_string
let exec_approval_kind_of_serde_name = A.exec_approval_kind_of_string

let sandbox_retry_approval_prefix = A.sandbox_retry_approval_prefix

type exec_approval_request = A.exec_approval_request = {
  kind : exec_approval_kind;
  call_id : string;
  approval_id : string option;
  network_approval_context : A.network_approval_context option;
  proposed_execpolicy_amendment : exec_policy_amendment option;
  proposed_network_policy_amendments : A.network_policy_amendment list option;
  additional_permissions_present : bool;
  available_decisions : A.review_decision list option;
}

let starts_command = A.exec_approval_starts_command
let effective_approval_id = A.exec_approval_effective_approval_id

let default_available_decisions = A.default_available_decisions

let effective_available_decisions =
  A.exec_approval_effective_available_decisions

(* ElicitationRequest is tagged on "mode"; three spellings of the
   form mode are distinct variants upstream and round-trip
   distinctly. *)
type elicitation_request_mode =
  | User_verification_mode
  | Form_mode
  | Openai_form_mode
  | Openai_elicitation_form_mode
  | Url_mode

let elicitation_request_mode_tag = function
  | User_verification_mode -> "openai/userVerification"
  | Form_mode -> "form"
  | Openai_form_mode -> "openai/form"
  | Openai_elicitation_form_mode -> "openaiForm"
  | Url_mode -> "url"

let elicitation_request_mode_of_tag = function
  | "openai/userVerification" -> Some User_verification_mode
  | "form" -> Some Form_mode
  | "openai/form" -> Some Openai_form_mode
  | "openaiForm" -> Some Openai_elicitation_form_mode
  | "url" -> Some Url_mode
  | _ -> None

type elicitation_action = Accept_action | Decline_action | Cancel_action

let elicitation_action_serde_name = function
  | Accept_action -> "accept"
  | Decline_action -> "decline"
  | Cancel_action -> "cancel"

let elicitation_action_of_serde_name = function
  | "accept" -> Some Accept_action
  | "decline" -> Some Decline_action
  | "cancel" -> Some Cancel_action
  | _ -> None

(* EscalationPermissions: additional permissions merge with the
   active turn permissions; a resolved profile replaces them. *)
type 'profile escalation_permissions =
  | Additional_permission_profile of 'profile
  | Resolved_permission_profile of 'profile

let escalation_permissions_replaces_turn = function
  | Additional_permission_profile _ -> false
  | Resolved_permission_profile _ -> true

(* ================= protocol.rs ================= *)

type granular_approval_config = A.granular_approval_config = {
  sandbox_approval : bool;
  rules : bool;
  skill_approval : bool;
  request_permissions : bool;
  mcp_elicitations : bool;
}

type ask_for_approval = A.ask_for_approval =
  | Unless_trusted
  | On_request
  | Granular of granular_approval_config
  | Never

let ask_for_approval_default = A.default_ask_for_approval
let ask_for_approval_serde_name = A.ask_for_approval_to_string
let ask_for_approval_of_serde_name = A.ask_for_approval_of_string

let granular_allows_sandbox_approval = A.granular_allows_sandbox_approval
let granular_allows_rules_approval = A.granular_allows_rules_approval
let granular_allows_skill_approval = A.granular_allows_skill_approval

let granular_allows_request_permissions =
  A.granular_allows_request_permissions

let granular_allows_mcp_elicitations = A.granular_allows_mcp_elicitations

type review_decision = A.review_decision =
  | Approved
  | Approved_execpolicy_amendment of {
      proposed_execpolicy_amendment : exec_policy_amendment;
    }
  | Approved_for_session
  | Approved_mcp_policy_amendment
  | Network_policy_amendment of {
      network_policy_amendment : A.network_policy_amendment;
    }
  | Denied of { rejection : string }
  | Timed_out
  | Abort

let review_decision_default = A.default_review_decision
let review_decision_denied = A.denied
let review_decision_to_opaque_string = A.review_decision_to_opaque_string
let review_decision_serde_name = A.review_decision_serde_name

type network_access = S.network_access = Restricted | Enabled

let network_access_default = Restricted
let network_access_is_enabled = S.network_access_is_enabled
let network_access_serde_name = S.network_access_to_string
let network_access_of_serde_name = S.network_access_of_string

type sandbox_policy = S.sandbox_policy =
  | Danger_full_access
  | Read_only of { network_access : bool }
  | External_sandbox of { network_access : network_access }
  | Workspace_write of {
      writable_roots : string list;
      network_access : bool;
      exclude_tmpdir_env_var : bool;
      exclude_slash_tmp : bool;
    }

let sandbox_policy_serde_tag = S.sandbox_policy_to_string
let new_read_only_policy = S.new_read_only_policy
let new_workspace_write_policy = S.new_workspace_write_policy
let has_full_disk_read_access = S.has_full_disk_read_access
let has_full_disk_write_access = S.has_full_disk_write_access
let has_full_network_access = S.has_full_network_access
let get_writable_roots_with_cwd = S.get_writable_roots_with_cwd

type writable_root = S.writable_root = {
  root : string;
  read_only_subpaths : string list;
  protected_entries : string list;
  protected_metadata_names : string list;
}

let writable_root_is_path_writable = S.writable_root_is_path_writable

let writable_root_path_contains_protected_metadata_name =
  S.writable_root_path_contains_protected_metadata_name

(* ================= absolute-path ================= *)

let path_components = S.path_components
let path_starts_with = S.path_starts_with
let path_equal = S.path_equal
let home_directory = S.home_directory
let maybe_expand_home_directory = S.maybe_expand_home_directory
let normalize_path = S.absolutize_normalize
let absolutize_from = S.absolutize_from
let from_absolute_path = S.absolute_path_buf_from_absolute_path

let from_absolute_path_checked =
  S.absolute_path_buf_from_absolute_path_checked

let resolve_path_against_base = S.absolute_path_buf_resolve_against_base

(* AbsolutePathBuf::join goes through resolve_path_against_base,
   so a "~" suffix expands and an absolute suffix replaces;
   join_literal reattaches without home interpretation. *)
let absolute_path_buf_join ?home base suffix =
  resolve_path_against_base ?home suffix base

let absolute_path_buf_join_literal base suffix =
  absolutize_from suffix base

(* Path::parent of a normalized absolute path; "/" has none. *)
let absolute_path_buf_parent path =
  let _, parts = path_components path in
  match List.rev parts with
  | [] -> None
  | _ :: rest -> Some ("/" ^ String.concat "/" (List.rev rest))

let absolute_path_buf_ancestors path =
  let rec go current acc =
    match absolute_path_buf_parent current with
    | None -> List.rev (current :: acc)
    | Some parent -> go parent (current :: acc)
  in
  go path []

let is_windows_drive_absolute_path path =
  String.length path >= 3
  && (let c = path.[0] in
      (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z'))
  && path.[1] = ':'
  && (path.[2] = '\\' || path.[2] = '/')

(* normalize_windows_device_path: only the \\?\UNC\, \\.\UNC\,
   \\?\ and \\.\ prefixes, and the drive forms only when what
   follows is a drive-absolute path. *)
let normalize_windows_device_path path =
  let strip_prefix prefix =
    let lp = String.length prefix in
    if String.length path >= lp && String.sub path 0 lp = prefix then
      Some (String.sub path lp (String.length path - lp))
    else None
  in
  match strip_prefix "\\\\?\\UNC\\" with
  | Some unc -> Some ("\\\\" ^ unc)
  | None -> (
      match strip_prefix "\\\\.\\UNC\\" with
      | Some unc -> Some ("\\\\" ^ unc)
      | None -> (
          match strip_prefix "\\\\?\\" with
          | Some rest when is_windows_drive_absolute_path rest -> Some rest
          | _ -> (
              match strip_prefix "\\\\.\\" with
              | Some rest when is_windows_drive_absolute_path rest ->
                  Some rest
              | _ -> None)))

(* ================= negative / constraint probes ================= *)

type probe = { probe_name : string; probe_passed : bool }

let request ?(kind = Command_kind) ?approval_id ?network_approval_context
    ?proposed_execpolicy_amendment ?proposed_network_policy_amendments
    ?(additional_permissions_present = false) ?available_decisions () =
  { kind;
    call_id = "call-1";
    approval_id;
    network_approval_context;
    proposed_execpolicy_amendment;
    proposed_network_policy_amendments;
    additional_permissions_present;
    available_decisions }

let network_context =
  { A.host = "example.com"; protocol = Https }

let allow_amendment = { A.host = "example.com"; action = Allow_action }
let deny_amendment = { A.host = "example.com"; action = Deny_action }

let decision_names decisions = List.map review_decision_serde_name decisions

let workspace_write ?(writable_roots = []) ?(exclude_tmpdir_env_var = true)
    ?(exclude_slash_tmp = true) () =
  Workspace_write
    { writable_roots;
      network_access = false;
      exclude_tmpdir_env_var;
      exclude_slash_tmp }

let roots_of policy ~cwd =
  List.map
    (fun root -> root.root)
    (get_writable_roots_with_cwd ~tmpdir:None ~home:"/home/u"
       ~process_cwd:"/proc-cwd" policy ~cwd)

let negative_probes =
  [
    { probe_name = "starts-command-top-level-only";
      probe_passed =
        starts_command (request ())
        && not (starts_command (request ~kind:Human_command_kind ()))
        && not (starts_command (request ~kind:Write_stdin_kind ()))
        && not
             (starts_command
                (request ~approval_id:(sandbox_retry_approval_prefix ^ "x")
                   ()))
        && not
             (starts_command
                (request ~network_approval_context:network_context ())) };
    { probe_name = "effective-approval-id-fallback";
      probe_passed =
        effective_approval_id (request ()) = "call-1"
        && effective_approval_id (request ~approval_id:"a-2" ()) = "a-2" };
    { probe_name = "default-decisions-plain-and-amendment";
      probe_passed =
        decision_names (effective_available_decisions (request ()))
        = [ "approved"; "abort" ]
        && decision_names
             (effective_available_decisions
                (request
                   ~proposed_execpolicy_amendment:
                     (exec_policy_amendment_new [ "git"; "status" ])
                   ()))
           = [ "approved"; "approved_execpolicy_amendment"; "abort" ] };
    { probe_name = "default-decisions-network-first-allow-only";
      probe_passed =
        decision_names
          (effective_available_decisions
             (request ~network_approval_context:network_context
                ~proposed_network_policy_amendments:
                  [ deny_amendment; allow_amendment; allow_amendment ]
                ()))
        = [ "approved"; "approved_for_session";
            "network_policy_amendment"; "abort" ]
        && decision_names
             (effective_available_decisions
                (request ~network_approval_context:network_context
                   ~proposed_network_policy_amendments:[ deny_amendment ]
                   ()))
           = [ "approved"; "approved_for_session"; "abort" ] };
    { probe_name = "default-decisions-network-wins-over-others";
      probe_passed =
        decision_names
          (effective_available_decisions
             (request ~network_approval_context:network_context
                ~additional_permissions_present:true
                ~proposed_execpolicy_amendment:
                  (exec_policy_amendment_new [ "ls" ])
                ()))
        = [ "approved"; "approved_for_session"; "abort" ]
        && decision_names
             (effective_available_decisions
                (request ~additional_permissions_present:true
                   ~proposed_execpolicy_amendment:
                     (exec_policy_amendment_new [ "ls" ])
                   ()))
           = [ "approved"; "abort" ] };
    { probe_name = "explicit-empty-decisions-honoured";
      probe_passed =
        effective_available_decisions (request ~available_decisions:[] ())
        = []
        && decision_names
             (effective_available_decisions
                (request ~available_decisions:[ Timed_out ] ()))
           = [ "timed_out" ] };
    { probe_name = "network-protocol-aliases";
      probe_passed =
        network_approval_protocol_of_serde_name "https_connect" = Some Https
        && network_approval_protocol_of_serde_name "http-connect"
           = Some Https
        && network_approval_protocol_serde_name Https = "https"
        && network_approval_protocol_of_serde_name "socks5" = None
        && network_approval_protocol_of_serde_name "HTTPS" = None };
    { probe_name = "guardian-review-reason-other-unknown";
      probe_passed =
        guardian_review_reason_of_serde_name "some_future_reason"
        = Unknown_reason
        && guardian_review_reason_serde_name Unknown_reason = "unknown"
        && guardian_review_reason_of_serde_name "stale_score"
           = Stale_score_reason
        && guardian_assessment_decision_source_of_serde_name "human" = None };
    { probe_name = "elicitation-mode-tags-distinct";
      probe_passed =
        elicitation_request_mode_of_tag "openai/form" = Some Openai_form_mode
        && elicitation_request_mode_of_tag "openaiForm"
           = Some Openai_elicitation_form_mode
        && elicitation_request_mode_of_tag "form" = Some Form_mode
        && elicitation_request_mode_of_tag "openai/userVerification"
           = Some User_verification_mode
        && elicitation_request_mode_of_tag "elicitation" = None };
    { probe_name = "ask-for-approval-names-and-alias";
      probe_passed =
        ask_for_approval_of_serde_name "on-failure" = Some On_request
        && ask_for_approval_of_serde_name "untrusted" = Some Unless_trusted
        && ask_for_approval_of_serde_name "granular" = None
        && ask_for_approval_serde_name Unless_trusted = "untrusted"
        && ask_for_approval_default = On_request };
    { probe_name = "review-decision-default-and-opaque";
      probe_passed =
        review_decision_default = Denied { rejection = "denied" }
        && review_decision_to_opaque_string
             (Network_policy_amendment
                { network_policy_amendment = deny_amendment })
           = "denied_with_network_policy_deny"
        && review_decision_to_opaque_string (review_decision_denied "no")
           = "denied" };
    { probe_name = "full-access-matrix";
      probe_passed =
        has_full_disk_read_access (Read_only { network_access = false })
        && has_full_disk_write_access Danger_full_access
        && has_full_disk_write_access
             (External_sandbox { network_access = Restricted })
        && not (has_full_disk_write_access new_workspace_write_policy)
        && not
             (has_full_network_access
                (External_sandbox { network_access = Restricted }))
        && has_full_network_access
             (Read_only { network_access = true }) };
    { probe_name = "writable-roots-relative-cwd-resolves";
      probe_passed =
        roots_of (workspace_write ()) ~cwd:"sub/dir"
        = [ "/proc-cwd/sub/dir" ]
        && roots_of (workspace_write ()) ~cwd:"../up" = [ "/up" ]
        && roots_of (workspace_write ()) ~cwd:"/ws/../ws2/" = [ "/ws2" ] };
    { probe_name = "writable-roots-home-expansion";
      probe_passed =
        roots_of (workspace_write ()) ~cwd:"~/proj" = [ "/home/u/proj" ]
        && roots_of (workspace_write ()) ~cwd:"~" = [ "/home/u" ]
        && roots_of (workspace_write ()) ~cwd:"~other/proj"
           = [ "/proc-cwd/~other/proj" ] };
    { probe_name = "writable-roots-explicit-normalized-first";
      probe_passed =
        roots_of
          (workspace_write ~writable_roots:[ "/a/../b/"; "rel" ] ())
          ~cwd:"/ws"
        = [ "/b"; "/proc-cwd/rel"; "/ws" ]
        && roots_of Danger_full_access ~cwd:"/ws" = []
        && roots_of (Read_only { network_access = false }) ~cwd:"/ws" = [] };
    { probe_name = "writable-roots-relative-tmpdir-allowance";
      probe_passed =
        List.map
          (fun root -> root.root)
          (get_writable_roots_with_cwd ~tmpdir:(Some "rel-tmp")
             ~home:"/home/u" ~process_cwd:"/proc-cwd"
             (workspace_write ~exclude_tmpdir_env_var:false ())
             ~cwd:"/ws")
        = [ "/ws"; "/proc-cwd/rel-tmp" ]
        && List.map
             (fun root -> root.root)
             (get_writable_roots_with_cwd ~tmpdir:(Some "")
                ~home:"/home/u" ~process_cwd:"/proc-cwd"
                (workspace_write ~exclude_tmpdir_env_var:false ())
                ~cwd:"/ws")
           = [ "/ws" ] };
    { probe_name = "path-components-starts-with";
      probe_passed =
        path_starts_with "/a/b" "/a/"
        && path_starts_with "/a" "/a/./"
        && path_starts_with "/a//b" "/a"
        && path_starts_with "/a/../b" "/a"
        && not (path_starts_with "/ab" "/a")
        && not (path_starts_with "/a/b" "/a/../a")
        && path_starts_with "a/b" "a"
        && not (path_starts_with "a/b" "/a") };
    { probe_name = "path-component-equality";
      probe_passed =
        path_equal "/a/b/" "/a//b"
        && path_equal "/a/./b" "/a/b"
        && not (path_equal "/a/../a/b" "/a/b")
        && not (path_equal "/a/b" "a/b") };
    { probe_name = "writable-root-protected-entry-spellings";
      probe_passed =
        (let wr =
           { root = "/ws";
             read_only_subpaths = [ "/ws/.git" ];
             protected_entries = [ "/ws/keep.txt" ];
             protected_metadata_names = [ ".git"; ".codex" ] }
         in
         writable_root_is_path_writable wr "/ws/src/main.ml"
         && writable_root_is_path_writable wr "/ws"
         && not (writable_root_is_path_writable wr "/ws/keep.txt/")
         && not (writable_root_is_path_writable wr "/ws//keep.txt")
         && not (writable_root_is_path_writable wr "/ws/.git/config")
         && not (writable_root_is_path_writable wr "/ws/.codex")
         && writable_root_is_path_writable wr "/ws/sub/.codex"
         && not (writable_root_is_path_writable wr "/ws2/file")) };
    { probe_name = "absolutize-dotdot-above-base-dropped";
      probe_passed =
        absolutize_from "../../x" "/a" = "/x"
        && absolutize_from "../x" "a" = "x"
        && normalize_path "/.." = "/"
        && normalize_path "a/.." = "."
        && normalize_path "/a/./b//" = "/a/b" };
    { probe_name = "from-absolute-path-checked-wording";
      probe_passed =
        from_absolute_path_checked ~home:"/home/u" "rel/path"
        = Error "path is not absolute: rel/path"
        && from_absolute_path_checked ~home:"/home/u" "~/x"
           = Ok "/home/u/x"
        && from_absolute_path ~home:"/home/u"
             ~process_cwd:"/proc-cwd" "rel"
           = Some "/proc-cwd/rel" };
    { probe_name = "join-vs-join-literal-home";
      probe_passed =
        absolute_path_buf_join ~home:"/home/u" "/base" "~/x"
        = "/home/u/x"
        && absolute_path_buf_join_literal "/base" "~/x" = "/base/~/x"
        && absolute_path_buf_join ~home:"/home/u" "/base" "/abs"
           = "/abs" };
    { probe_name = "parent-and-ancestors";
      probe_passed =
        absolute_path_buf_parent "/" = None
        && absolute_path_buf_parent "/a" = Some "/"
        && absolute_path_buf_ancestors "/a/b"
           = [ "/a/b"; "/a"; "/" ] };
    { probe_name = "windows-device-path-normalization";
      probe_passed =
        normalize_windows_device_path "\\\\?\\C:\\ws" = Some "C:\\ws"
        && normalize_windows_device_path "\\\\?\\UNC\\srv\\share"
           = Some "\\\\srv\\share"
        && normalize_windows_device_path "\\\\.\\UNC\\srv\\share"
           = Some "\\\\srv\\share"
        && normalize_windows_device_path "\\\\?\\relative" = None
        && normalize_windows_device_path "C:\\ws" = None };
    { probe_name = "exec-approval-kind-default-and-names";
      probe_passed =
        exec_approval_kind_default = Command_kind
        && exec_approval_kind_serde_name Human_command_kind = "human_command"
        && exec_approval_kind_of_serde_name "write_stdin"
           = Some Write_stdin_kind
        && exec_approval_kind_of_serde_name "command " = None };
    { probe_name = "escalation-permissions-arms";
      probe_passed =
        escalation_permissions_replaces_turn
          (Resolved_permission_profile "p")
        && not
             (escalation_permissions_replaces_turn
                (Additional_permission_profile "p")) };
    { probe_name = "granular-allows-fields-independent";
      probe_passed =
        (let config =
           { sandbox_approval = true;
             rules = false;
             skill_approval = true;
             request_permissions = false;
             mcp_elicitations = true }
         in
         granular_allows_sandbox_approval config
         && not (granular_allows_rules_approval config)
         && granular_allows_skill_approval config
         && not (granular_allows_request_permissions config)
         && granular_allows_mcp_elicitations config
         && ask_for_approval_serde_name (Granular config) = "granular") };
    { probe_name = "guardian-enum-serde-tables";
      probe_passed =
        guardian_risk_level_of_serde_name "critical" = Some Critical_risk
        && guardian_risk_level_of_serde_name "severe" = None
        && guardian_user_authorization_serde_name Unknown_authorization
           = "unknown"
        && guardian_assessment_outcome_of_serde_name "deny"
           = Some Deny_outcome
        && guardian_assessment_status_of_serde_name "in_progress"
           = Some In_progress_status
        && guardian_assessment_status_of_serde_name "timed_out"
           = Some Timed_out_status
        && guardian_command_source_of_serde_name "unified_exec"
           = Some Unified_exec_source
        && guardian_command_source_of_serde_name "exec" = None };
    { probe_name = "elicitation-action-names";
      probe_passed =
        elicitation_action_of_serde_name "accept" = Some Accept_action
        && elicitation_action_of_serde_name "decline" = Some Decline_action
        && elicitation_action_of_serde_name "cancel" = Some Cancel_action
        && elicitation_action_of_serde_name "approve" = None };
    { probe_name = "network-access-default-and-names";
      probe_passed =
        network_access_default = Restricted
        && not (network_access_is_enabled Restricted)
        && network_access_is_enabled Enabled
        && network_access_of_serde_name "enabled" = Some Enabled
        && network_access_of_serde_name "restricted" = Some Restricted
        && network_access_of_serde_name "on" = None };
    { probe_name = "sandbox-policy-tags-and-constructors";
      probe_passed =
        sandbox_policy_serde_tag Danger_full_access = "danger-full-access"
        && sandbox_policy_serde_tag new_read_only_policy = "read-only"
        && sandbox_policy_serde_tag
             (External_sandbox { network_access = Enabled })
           = "external-sandbox"
        && sandbox_policy_serde_tag new_workspace_write_policy
           = "workspace-write"
        && new_read_only_policy = Read_only { network_access = false } };
    { probe_name = "exec-policy-amendment-transparent";
      probe_passed =
        exec_policy_amendment_command
          (exec_policy_amendment_from_vec [ "git"; "status" ])
        = [ "git"; "status" ]
        && exec_policy_amendment_new [] = { command = [] } };
    { probe_name = "network-amendment-opaque-allow";
      probe_passed =
        review_decision_to_opaque_string
          (Network_policy_amendment
             { network_policy_amendment = allow_amendment })
        = "approved_with_network_policy_allow"
        && network_policy_rule_action_of_serde_name "allow"
           = Some Allow_action
        && network_policy_rule_action_of_serde_name "prompt" = None };
    { probe_name = "home-expansion-edge-spellings";
      probe_passed =
        maybe_expand_home_directory ~home:"/home/u" "~//x"
        = "/home/u/x"
        && maybe_expand_home_directory ~home:"/home/u" "~root/x"
           = "~root/x"
        && maybe_expand_home_directory ~home:"/home/u" "/~"
           = "/~" };
    { probe_name = "resolve-against-base-absolute-wins";
      probe_passed =
        resolve_path_against_base ~home:"/home/u" "/abs/../b" "/base"
        = "/b"
        && resolve_path_against_base ~home:"/home/u" "a/../b" "/base"
           = "/base/b"
        && resolve_path_against_base ~home:"/home/u" "." "/base"
           = "/base" };
    { probe_name = "writable-roots-cwd-spelling-protects-codex";
      probe_passed =
        (let roots =
           get_writable_roots_with_cwd ~tmpdir:None
             ~home:"/home/u" ~process_cwd:"/proc-cwd"
             (workspace_write ~writable_roots:[ "/ws/" ] ())
             ~cwd:"/ws/./"
         in
         List.for_all
           (fun root ->
             root.root <> "/ws"
             || List.mem "/ws/.codex" root.read_only_subpaths)
           roots
         && List.length roots = 2) };
    { probe_name = "starts-with-relative-curdir";
      probe_passed =
        path_starts_with "./a/b" "./a"
        && not (path_starts_with "a/b" "./a")
        && path_equal "./a" "./a/"
        && not (path_equal "./a" "a") };
    { probe_name = "review-decision-serde-names";
      probe_passed =
        List.map review_decision_serde_name
          [ Approved; Approved_for_session; Approved_mcp_policy_amendment;
            Denied { rejection = "x" }; Timed_out; Abort ]
        = [ "approved"; "approved_for_session";
            "approved_mcp_policy_amendment"; "denied"; "timed_out";
            "abort" ] };
    { probe_name = "default-decisions-amendment-identity";
      probe_passed =
        (match
           effective_available_decisions
             (request ~network_approval_context:network_context
                ~proposed_network_policy_amendments:
                  [ deny_amendment; allow_amendment ]
                ())
         with
         | [ Approved; Approved_for_session;
             Network_policy_amendment { network_policy_amendment }; Abort ]
           -> network_policy_amendment = allow_amendment
         | _ -> false) };
    { probe_name = "full-network-external-enabled";
      probe_passed =
        has_full_network_access (External_sandbox { network_access = Enabled })
        && has_full_network_access Danger_full_access
        && not (has_full_network_access new_workspace_write_policy) };
    { probe_name = "absolutize-empty-and-root";
      probe_passed =
        normalize_path "" = "."
        && normalize_path "/" = "/"
        && absolutize_from "" "/base" = "/base"
        && from_absolute_path ~home:"/home/u"
             ~process_cwd:"/proc-cwd" ""
           = Some "/proc-cwd" };
    { probe_name = "windows-drive-absolute-shape";
      probe_passed =
        is_windows_drive_absolute_path "C:/ws"
        && is_windows_drive_absolute_path "z:\\ws"
        && not (is_windows_drive_absolute_path "C:ws")
        && not (is_windows_drive_absolute_path "1:\\ws")
        && normalize_windows_device_path "\\\\\\?\\C:\\ws" = None };
    { probe_name = "sandbox-retry-prefix-exact";
      probe_passed =
        sandbox_retry_approval_prefix = "sandbox-retry:"
        && not
             (starts_command
                (request
                   ~approval_id:(sandbox_retry_approval_prefix ^ "call-1")
                   ())) };
    { probe_name = "writable-root-root-slash-metadata";
      probe_passed =
        (let wr =
           { root = "/";
             read_only_subpaths = [];
             protected_entries = [];
             protected_metadata_names = [ ".git" ] }
         in
         not (writable_root_is_path_writable wr "/.git/config")
         && writable_root_is_path_writable wr "/ws/.git/config"
         && writable_root_is_path_writable wr "/") };
  ]

let negative_probes_pass =
  List.for_all (fun probe -> probe.probe_passed) negative_probes
