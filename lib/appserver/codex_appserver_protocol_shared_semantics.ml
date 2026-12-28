(* Completeness deepening round 2: behavioral 1:1 transcription of
   app-server-protocol/src/protocol/v2/shared.rs (openai/codex
   52baeae), the schema-shared v2 enums that previously carried
   only the generic inventory note: CodexErrorInfo core->wire
   translation (including the untagged Other arm), AskForApproval,
   ApprovalsReviewer (with the guardian_subagent legacy alias and
   its hand-written JSON schema), SandboxMode, NonSteerableTurnKind
   and the v2_enum_from_core camelCase rule. *)

module J = Codex_json

let default_enabled = true

(* v2_enum_from_core: variant names serialize camelCase and the
   core<->wire mapping is the identity on variant identity. *)
let camel_case_variant variant =
  if variant = "" then variant
  else
    String.make 1 (Char.lowercase_ascii variant.[0])
    ^ String.sub variant 1 (String.length variant - 1)

(* ---------- NonSteerableTurnKind ---------- *)

let non_steerable_turn_kinds = [ "review"; "compact" ]

let non_steerable_turn_kind_of_core = function
  | "Review" -> Some "review"
  | "Compact" -> Some "compact"
  | _ -> None

(* ---------- CodexErrorInfo ---------- *)
(* Unit variants serialize as the camelCase string; the four
   http-status variants and activeTurnNotSteerable serialize as a
   single-key object; core InvalidPrompt and Other both collapse
   to the untagged "other". *)

let codex_error_info_unit_variants =
  [
    "contextWindowExceeded";
    "sessionBudgetExceeded";
    "usageLimitExceeded";
    "apiKeySpendLimitExceeded";
    "projectSpendLimitExceeded";
    "organizationSpendLimitExceeded";
    "gatewaySpendLimitExceeded";
    "rateLimitExceeded";
    "flexUnavailable";
    "serverOverloaded";
    "modelNotFound";
    "policyCapacityUnavailable";
    "inferenceHookDenied";
    "cyberPolicy";
    "bioPolicy";
    "misalignmentPolicyViolation";
    "tooManyDenials";
    "internalServerError";
    "unauthorized";
    "badRequest";
    "threadRollbackFailed";
    "sandboxError";
  ]

let codex_error_info_http_variants =
  [
    "httpConnectionFailed";
    "responseStreamConnectionFailed";
    "responseStreamDisconnected";
    "responseTooManyFailedAttempts";
  ]

(* Core variant name -> wire JSON.  http_status_code is carried
   only by the four http variants; turn_kind only by
   ActiveTurnNotSteerable. *)
let codex_error_info_of_core ~variant ~http_status_code ~turn_kind =
  let wire = camel_case_variant variant in
  if List.mem wire codex_error_info_unit_variants then
    Some (J.String wire)
  else if List.mem wire codex_error_info_http_variants then
    Some
      (J.Object
         [
           ( wire,
             J.Object
               [
                 ( "httpStatusCode",
                   match http_status_code with
                   | Some code -> J.int code
                   | None -> J.Null );
               ] );
         ])
  else if variant = "ActiveTurnNotSteerable" then
    match turn_kind with
    | Some kind ->
        Option.map
          (fun wire_kind ->
            J.Object
              [
                ( "activeTurnNotSteerable",
                  J.Object [ ("turnKind", J.String wire_kind) ] );
              ])
          (non_steerable_turn_kind_of_core kind)
    | None -> None
  else if variant = "InvalidPrompt" || variant = "Other" then
    Some (J.String "other")
  else None

(* Other deserialization is untagged: any string or object is
   accepted as Other, anything else is the custom error. *)
let codex_error_info_other_of_json = function
  | J.String _ | J.Object _ -> Ok "other"
  | _ -> Error "expected an error string or object"

let codex_error_info_other_to_json = J.String "other"

(* ---------- AskForApproval ---------- *)
(* Kebab-case wire: untrusted | on-request | never, plus the
   granular object whose skill_approval and request_permissions
   fields default to false; field names stay snake_case. *)

let ask_for_approval_to_wire = function
  | "UnlessTrusted" -> Some (J.String "untrusted")
  | "OnRequest" -> Some (J.String "on-request")
  | "Never" -> Some (J.String "never")
  | _ -> None

let ask_for_approval_granular_to_wire ~sandbox_approval ~rules
    ~skill_approval ~request_permissions ~mcp_elicitations =
  J.Object
    [
      ( "granular",
        J.Object
          [
            ("sandbox_approval", J.Bool sandbox_approval);
            ("rules", J.Bool rules);
            ( "skill_approval",
              J.Bool (Option.value skill_approval ~default:false) );
            ( "request_permissions",
              J.Bool (Option.value request_permissions ~default:false) );
            ("mcp_elicitations", J.Bool mcp_elicitations);
          ] );
    ]

let ask_for_approval_of_wire = function
  | J.String "untrusted" -> Some "UnlessTrusted"
  | J.String "on-request" -> Some "OnRequest"
  | J.String "never" -> Some "Never"
  | J.Object [ ("granular", J.Object fields) ] ->
      let bool_field key default =
        match J.find key (J.Object fields) with
        | Some (J.Bool b) -> Some b
        | None -> default
        | Some _ -> None
      in
      (match
         ( bool_field "sandbox_approval" None,
           bool_field "rules" None,
           bool_field "skill_approval" (Some false),
           bool_field "request_permissions" (Some false),
           bool_field "mcp_elicitations" None )
       with
       | Some _, Some _, Some _, Some _, Some _ -> Some "Granular"
       | _ -> None)
  | _ -> None

(* ---------- ApprovalsReviewer ---------- *)
(* Wire user | auto_review; guardian_subagent is a deserialize
   alias for auto_review and appears in the hand-written schema
   enum even though it never serializes. *)

let approvals_reviewer_description =
  "Configures who approval requests are routed to for review. Examples \
   include sandbox escapes, blocked network access, MCP approval \
   prompts, and ARC escalations. Eligible OpenAI sessions default to \
   `auto_review`. `user` requests manual review. `auto_review` uses a \
   carefully prompted subagent to gather relevant context and apply a \
   risk-based decision framework before approving or denying the \
   request."

let approvals_reviewer_schema_description =
  approvals_reviewer_description
  ^ " The legacy value `guardian_subagent` is accepted for compatibility."

let approvals_reviewer_schema_enum =
  [ "user"; "auto_review"; "guardian_subagent" ]

let approvals_reviewer_of_wire = function
  | "user" -> Some "User"
  | "auto_review" | "guardian_subagent" -> Some "AutoReview"
  | _ -> None

let approvals_reviewer_to_wire = function
  | "User" -> Some "user"
  | "AutoReview" -> Some "auto_review"
  | _ -> None

(* ---------- SandboxMode ---------- *)

let sandbox_mode_to_wire = function
  | "ReadOnly" -> Some "read-only"
  | "WorkspaceWrite" -> Some "workspace-write"
  | "DangerFullAccess" -> Some "danger-full-access"
  | _ -> None

let sandbox_mode_of_wire = function
  | "read-only" -> Some "ReadOnly"
  | "workspace-write" -> Some "WorkspaceWrite"
  | "danger-full-access" -> Some "DangerFullAccess"
  | _ -> None

let transcribed_modules =
  [ ("app-server-protocol/src/protocol/v2/shared.rs", 387) ]
