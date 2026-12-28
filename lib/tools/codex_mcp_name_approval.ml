(* MCP tool naming / approval edges, round 5 (tools side).
   Upstream: codex-mcp/src/{tools,tool_request_meta,
   trusted_access}.rs, tools/src/mcp_tool.rs,
   core/src/tools/approvals.rs (ApprovalResolution,
   request_approval ordering), core/src/mcp_tool_call.rs
   (request_mcp_tool_user_approval, approval application).
   Naming normalization itself lives in codex_mcp_tools.ml
   and dispatch in codex_mcp_dispatch.ml; this module pins
   the approval-resolution and naming edge semantics around
   them. Transport/UI are host injection. *)

module Json = Codex_json
module Mcp = Codex_mcp_tools

(* ---- naming edges ---- *)

let legacy_prefix = "mcp__"
let delimiter = "__"
let max_tool_name_length = 128
let callable_name_hash_len = 12
let max_mcp_tool_description_bytes = 1_000

(* Sanitization replaces every character outside
   [A-Za-z0-9_-] with '_'; it never deletes, so length is
   preserved before truncation/hash fitting. *)
let sanitize_char c =
  if
    (c >= 'a' && c <= 'z')
    || (c >= 'A' && c <= 'Z')
    || (c >= '0' && c <= '9')
    || c = '_' || c = '-'
  then c
  else '_'

let sanitize name = String.map sanitize_char name

let is_sanitized name = sanitize name = name

(* Callable name budget: namespace + "__" + tool <= 128
   bytes. On overflow or collision a 12-hex-char SHA1
   suffix of the raw identity is appended (with '_'
   separator) and the base truncated to fit; the suffix is
   never truncated. *)
let hash_suffix_len = 1 + callable_name_hash_len

let fits_budget namespace tool_name =
  String.length namespace + String.length delimiter + String.length tool_name
  <= max_tool_name_length

let truncate_to_budget ~reserved value =
  let max_len = max 0 (max_tool_name_length - reserved) in
  if String.length value <= max_len then value
  else String.sub value 0 max_len

(* Hook name: mcp__ prefix ensured exactly once; leading/
   trailing underscores of namespace/tool parts are trimmed
   before joining (codex_mcp_dispatch.ml hook_tool_name). *)
let ensure_mcp_prefix name =
  if
    String.length name >= String.length legacy_prefix
    && String.sub name 0 (String.length legacy_prefix) = legacy_prefix
  then name
  else legacy_prefix ^ name

let trim_underscores text =
  let len = String.length text in
  let start = ref 0 in
  while !start < len && text.[!start] = '_' do
    incr start
  done;
  let stop = ref len in
  while !stop > !start && text.[!stop - 1] = '_' do
    decr stop
  done;
  String.sub text !start (!stop - !start)

(* Description caps: agent-plugin tools truncate the
   description to 1000 bytes at a char boundary; ordinary
   MCP tools keep the full description. Missing description
   becomes "". *)
let take_bytes_at_char_boundary text max_bytes =
  if String.length text <= max_bytes then text
  else begin
    let rec go i =
      if i <= 0 then 0
      else if Char.code text.[i] land 0xC0 = 0x80 then go (i - 1)
      else i
    in
    String.sub text 0 (go max_bytes)
  end

let mcp_description ~agent_plugin description =
  match description with
  | None -> ""
  | Some description ->
      if agent_plugin then
        take_bytes_at_char_boundary description max_mcp_tool_description_bytes
      else description

(* Input schema: missing or null "properties" is replaced
   with {} (Agents SDK parity); other fields untouched and
   order preserved. *)
let ensure_properties schema =
  match schema with
  | Json.Object fields -> (
      match List.assoc_opt "properties" fields with
      | Some (Json.Object _) -> schema
      | Some Json.Null ->
          Json.Object
            (List.map
               (fun (key, value) ->
                 if key = "properties" then (key, Json.Object [])
                 else (key, value))
               fields)
      | Some _ -> schema
      | None -> Json.Object (fields @ [ ("properties", Json.Object []) ]))
  | _ -> schema

(* Output schema wrapper property order is fixed:
   content, structuredContent, isError, _meta; required
   ["content"], additionalProperties false. *)
let call_tool_result_output_schema structured =
  Json.Object
    [
      ("type", Json.String "object");
      ( "properties",
        Json.Object
          [
            ( "content",
              Json.Object
                [
                  ("type", Json.String "array");
                  ("items", Json.Object [ ("type", Json.String "object") ]);
                ] );
            ("structuredContent", structured);
            ("isError", Json.Object [ ("type", Json.String "boolean") ]);
            ("_meta", Json.Object [ ("type", Json.String "object") ]);
          ] );
      ("required", Json.Array [ Json.String "content" ]);
      ("additionalProperties", Json.Bool false);
    ]

(* ---- request-meta hook (tool_request_meta.rs) ---- *)

(* The hook applies only on an exact registration match:
   server name, tool name, default environment, local
   environment, source, and full transport (incl. routing
   headers). On match, the meta object must exist and must
   not already contain the key; provider errors fail the
   call before dispatch. On mismatch it is a silent no-op
   and the provider is never called. *)
type meta_hook_match = {
  server_name_matches : bool;
  tool_name_matches : bool;
  default_environment : bool;
  local_environment : bool;
  source_matches : bool;
  transport_matches : bool;
}

let meta_hook_applies m =
  m.server_name_matches && m.tool_name_matches && m.default_environment
  && m.local_environment && m.source_matches && m.transport_matches

let meta_missing_object_error = "missing MCP request metadata object"

let meta_duplicate_key_error key =
  Printf.sprintf "MCP request metadata already contains %s" key

let apply_meta_hook ~matches ~meta ~key value =
  if not (meta_hook_applies matches) then Ok meta
  else
    match meta with
    | Some (Json.Object fields) ->
        if List.mem_assoc key fields then Error (meta_duplicate_key_error key)
        else Ok (Some (Json.Object (fields @ [ (key, value) ])))
    | _ -> Error meta_missing_object_error

(* ---- approval resolution (approvals.rs) ---- *)

type resolution_source = Source_hook | Source_guardian | Source_user

type review_decision =
  | Decision_approved
  | Decision_approved_for_session
  | Decision_approved_mcp_policy_amendment
  | Decision_network_policy_deny
  | Decision_network_policy_allow
  | Decision_denied of string
  | Decision_timed_out
  | Decision_abort

type tool_result =
  | Result_decision of review_decision
  | Result_rejected of string
  | Result_turn_aborted

let approval_request_error = "Error while requesting approval"
let guardian_cancelled_error = "automatic approval review was cancelled"
let guardian_incomplete_error = "automatic approval review could not complete"

(* into_tool_result: ApprovedMcpPolicyAmendment reaching the
   generic path is an internal error (MCP actions intercept
   it earlier); network deny wording depends on source;
   Denied carries its rejection; TimedOut uses the model's
   auto-review timeout instructions; Abort is TurnAborted,
   not a rejection. *)
let into_tool_result ~source ~timeout_instructions decision =
  match decision with
  | Decision_approved_mcp_policy_amendment ->
      Result_rejected approval_request_error
  | Decision_network_policy_deny ->
      Result_rejected
        (match source with
         | Source_hook -> "rejected by configuration"
         | Source_guardian -> "automatic approval review denied the action"
         | Source_user -> "rejected by user")
  | Decision_denied rejection -> Result_rejected rejection
  | Decision_timed_out -> Result_rejected timeout_instructions
  | Decision_abort -> Result_turn_aborted
  | decision -> Result_decision decision

(* request_approval ordering:
   1. check_approval_requirement (human-approval vs
      strict-auto-review conflict) before anything.
   2. WriteStdin sandbox-override policy gate.
   3. Permission-request hooks: Deny always wins; Allow
      short-circuits only when no verdict is needed
      (not requires_human_approval and not strict-auto-
      review with encrypted MCP call).
   4. Reviewer: human prompt if requires_human_approval,
      else guardian, else human prompt fallback.
   5. Post-approval re-check: an Approved decision is
      downgraded to Denied if the requirement check now
      fails, or to Abort if human approval was required
      and cancellation fired meanwhile.
   6. MCP ApprovedMcpPolicyAmendment and network deny
      return Ok(decision) (caller applies amendment);
      guardian-aborted network approval is a rejection. *)
type hook_decision = Hook_allow | Hook_deny of string | Hook_none

type approval_route =
  | Route_hook_approved
  | Route_hook_denied of string
  | Route_reviewer

let approval_route ~needs_verdict hook =
  match hook with
  | Hook_deny message -> Route_hook_denied message
  | Hook_allow when not needs_verdict -> Route_hook_approved
  | Hook_allow | Hook_none -> Route_reviewer

let needs_verdict ~requires_human_approval ~strict_auto_review
    ~encrypted_mcp_call =
  requires_human_approval || (strict_auto_review && encrypted_mcp_call)

type reviewer_route = Reviewer_human | Reviewer_guardian | Reviewer_human_fallback

let reviewer_route ~requires_human_approval ~guardian_available =
  if requires_human_approval then Reviewer_human
  else if guardian_available then Reviewer_guardian
  else Reviewer_human_fallback

let post_approval_downgrade decision ~requirement_error
    ~requires_human_approval ~cancelled =
  match decision with
  | Decision_approved -> (
      match requirement_error with
      | Some reason -> Decision_denied reason
      | None ->
          if requires_human_approval && cancelled then Decision_abort
          else decision)
  | _ -> decision

(* Guardian abort carries cancellation_reason=Interrupted
   for MCP; other guardian decisions carry none. The source
   identifies the reviewer, not the cancelling actor. *)
type cancellation_reason = Cancel_interrupted | Cancel_other of string

let guardian_cancellation_reason decision =
  if decision = Decision_abort then Some Cancel_interrupted else None

(* Permission-request run id: network approvals use their
   hook_run_id; retries suffix ":retry" to the call id. *)
let permission_request_run_id ~is_network ~hook_run_id ~is_retry ~call_id =
  if is_network then hook_run_id
  else if is_retry then call_id ^ ":retry"
  else call_id

let managed_policy_human_error =
  "Managed command policy requires human approval, but this session \
   requires automatic review."

(* Guardian context overrides: MCP actions replace approval
   policy and reviewer in the review context with the
   action's own; encrypted MCP calls require synchronous
   review; strict_auto_review requires guardian. *)
let guardian_require_synchronous ~encrypted_mcp_call = encrypted_mcp_call
let guardian_require_guardian ~strict_auto_review = strict_auto_review

(* ---- request_mcp_tool_user_approval ---- *)

let mcp_approval_never_error =
  "MCP tool call requires approval, but approval policy is never"

let mcp_approval_root_thread_error =
  "MCP tool approval via request_user_input requires the root thread. Ask \
   the parent agent to handle this request. Do not retry the blocked \
   action until the parent confirms the blocker is resolved."

let mcp_approval_question_id_prefix = "mcp_tool_call_approval"

(* Question id: conversation-grant prompts get a fresh
   uuid id; ordinary prompts derive from the action id. *)
let approval_question_id ~allow_conversation_grant ~action_id ~uuid =
  if allow_conversation_grant then
    Printf.sprintf "codex-mcp-conversation-grant-%s" uuid
  else Printf.sprintf "%s_%s" mcp_approval_question_id_prefix action_id

(* Route: elicitation feature on -> MCP elicitation request
   (missing reply = Interrupted; Cancel provenance comes
   from response meta, not RPC success); off -> blocking
   request_user_input, denied outright for restricted root
   capabilities. Never policy short-circuits before both. *)
type mcp_approval_route =
  | Mcp_route_never_denied
  | Mcp_route_elicitation
  | Mcp_route_user_input
  | Mcp_route_root_denied

let mcp_approval_route ~policy_never ~elicitation_enabled
    ~root_capabilities_restricted =
  if policy_never then Mcp_route_never_denied
  else if elicitation_enabled then Mcp_route_elicitation
  else if root_capabilities_restricted then Mcp_route_root_denied
  else Mcp_route_user_input

(* Environment suffix is appended to the question only when
   multi-environment MCP is on, the server is environment-
   scoped, and approval metadata exists. *)
let environment_suffix ~feature_enabled ~scoped_environment ~has_metadata
    environment_id =
  if feature_enabled && scoped_environment && has_metadata then
    Printf.sprintf " Environment: %s." environment_id
  else ""

(* Prompt options derive from session-remember / persistent
   approval allowances and elicitation enablement;
   conversation grant is OR-ed in by the caller. *)
type prompt_options = {
  allow_session_remember : bool;
  allow_persistent_approval : bool;
  allow_conversation_grant : bool;
}

let prompt_options ~allow_session_remember ~allow_persistent_approval
    ~allow_conversation_grant =
  { allow_session_remember; allow_persistent_approval; allow_conversation_grant }
