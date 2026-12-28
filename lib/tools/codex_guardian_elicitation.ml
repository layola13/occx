(* Guardian review + elicitation transport semantics.
   Upstream: codex-mcp/src/elicitation.rs (ElicitationPolicy,
   ElicitationRequestRouter, ElicitationRequestManager::
   make_sender decision order, strict-auto-review gate,
   can_auto_accept_elicitation, elicitation_is_rejected_by_
   policy), core/src/guardian/{decision,review_request,
   runtime,recorded_tool_call}.rs (ReviewDecision mapping,
   preparation errors, cancellation), protocol/src/protocol.rs
   (ReviewDecision, AskForApproval), protocol approvals
   (ElicitationRequest/Event/AbandonedEvent).
   The guardian model call and UI transport are host
   injection; every gate, ordering and wording decision is
   transcribed.
   ococ reuse: stage-1 hybrid permission popup mapping already
   transcribed in codex_request_permissions.ml (from ococ
   lib/permission.ml Once/Always/Reject); ococ
   lib/form_elicitation.ml is opencode-shaped, not reused. *)

module Json = Codex_json
module Rmcp = Codex_mcp_rmcp

let strict_auto_review_decline_message =
  "Automated review of this operation failed. Do not proceed without \
   asking the user for explicit approval."

let approval_kind_key = "codex/approval_kind"
let approval_kind_mcp_tool_call = "mcp_tool_call"
let approval_kind_tool_suggestion = "tool_suggestion"
let approvals_reviewer_key = "codex/approvals_reviewer"
let strict_auto_review_key = "codex/strict_auto_review"
let preserve_on_steer_key = "openai/preserveOnSteer"
let elicitation_abandoned_event_id = "mcp_elicitation_abandoned"

(* AskForApproval (protocol) *)
type ask_for_approval =
  | Unless_trusted
  | On_request
  | Granular of { allows_mcp_elicitations : bool }
  | Never

let elicitation_is_rejected_by_policy = function
  | Never -> true
  | On_request -> false
  | Unless_trusted -> false
  | Granular config -> not config.allows_mcp_elicitations

(* ElicitationAction / response *)
type elicitation_action = Accept | Decline | Cancel

let elicitation_action_to_string = function
  | Accept -> "accept"
  | Decline -> "decline"
  | Cancel -> "cancel"

type elicitation_response = {
  action : elicitation_action;
  content : Json.t option;
  meta : Json.t option;
}

let decline_response =
  { action = Decline; content = None; meta = None }

let cancel_response = { action = Cancel; content = None; meta = None }

(* make_sender's user-verification gate (elicitation.rs):
   when the trusted host activation did not enable the
   route, the cancel carries the bounded diagnostic
   reason meta UserVerificationReason::ApprovalUnavailable
   .into_meta() -- {"openai/userVerificationReason":
   "approvalUnavailable"} -- not a bare cancel. *)
let approval_unavailable_cancel_response =
  { action = Cancel;
    content = None;
    meta =
      Some
        (Json.Object
           [ ( "openai/userVerificationReason",
               Json.String "approvalUnavailable" ) ]) }

let accept_empty_response =
  { action = Accept; content = Some (Json.Object []); meta = None }

let strict_auto_review_decline () =
  { action = Decline; content = None;
    meta =
      Some
        (Json.Object
           [ ("message", Json.String strict_auto_review_decline_message) ])
  }

(* Elicitation kinds entering make_sender. *)
type elicitation_kind =
  | Mcp_form of { schema_properties : string list }
  | Mcp_url
  | Mcp_other
  | Openai_form of { schema_properties : string list }
  | Openai_elicitation_form of { schema_properties : string list }
  | User_verification

(* can_auto_accept_elicitation: only schema-less MCP form
   confirm/approval elicitations. *)
let can_auto_accept_elicitation = function
  | Mcp_form { schema_properties = [] } -> true
  | _ -> false

(* ElicitationPolicy::for_interaction: only the host-owned
   Apps server can opt a form/device check into preservation;
   tool permissions always block. *)
type elicitation_policy = Block_tool_results | Keep_turn_open_on_steer

let policy_for_interaction ~meta ~server_is_host_owned_apps
    ~server_scoped_environment =
  let meta = match meta with Some fields -> fields | None -> [] in
  let preserve =
    List.assoc_opt preserve_on_steer_key meta = Some (Json.Bool true)
  in
  let approval_kind = List.assoc_opt approval_kind_key meta in
  if preserve
     && approval_kind <> Some (Json.String approval_kind_mcp_tool_call)
     && not server_scoped_environment
     && server_is_host_owned_apps
  then Keep_turn_open_on_steer
  else Block_tool_results

(* ---- router ---- *)

(* RouterPhase + PendingResponders: removal elects a winner,
   shutdown waits for outside-lock terminal deliveries. *)
type router_phase = Router_open | Router_closing | Router_closed

type router = {
  mutable phase : router_phase;
  mutable pending : (string * Rmcp.request_id * bool) list;
  mutable terminal_actions : int;
  mutable full_access_form_input : bool;
  mutable next_token : int;
  mutable abandoned : (string * Rmcp.request_id) list;
}

let create_router () =
  { phase = Router_open; pending = []; terminal_actions = 0;
    full_access_form_input = false; next_token = 0; abandoned = [] }

let enable_full_access_form_input router =
  router.full_access_form_input <- true

(* The public response token is generated by Codex, not copied
   from the MCP connection, so runtimes may reuse server
   request ids without colliding. *)
let register_pending router ~server_name ~request_id
    ~has_abandonment_events =
  if router.phase <> Router_open then
    (* Upstream ensure!(phase == Open, "... router
       closed"); "router unavailable" is the separate
       lock-poison anyhow! above it. *)
    Error "elicitation request router closed"
  else begin
    router.next_token <- router.next_token + 1;
    router.pending <-
      router.pending @ [ (server_name, request_id, has_abandonment_events) ];
    Ok router.next_token
  end

let take_responder router ~server_name ~request_id =
  let found =
    List.find_opt
      (fun (name, id, _) -> name = server_name && id = request_id)
      router.pending
  in
  match found with
  | None -> None
  | Some entry ->
      router.pending <-
        List.filter (fun e -> e <> entry) router.pending;
      router.terminal_actions <- router.terminal_actions + 1;
      Some entry

let delivery_finished router =
  router.terminal_actions <- max 0 (router.terminal_actions - 1);
  if router.phase = Router_closing && router.terminal_actions = 0 then
    router.phase <- Router_closed

let resolve router ~server_name ~request_id response =
  match take_responder router ~server_name ~request_id with
  | None -> Error "elicitation request not found"
  | Some _ ->
      delivery_finished router;
      Ok response

(* Guard drop: removes and abandons a published request when
   its native waiter is dropped. *)
let abandon router ~server_name ~request_id =
  match take_responder router ~server_name ~request_id with
  | None -> false
  | Some (_, _, has_events) ->
      if has_events then
        router.abandoned <- router.abandoned @ [ (server_name, request_id) ];
      delivery_finished router;
      true

(* close(): fence publication, abandon unbounded-source
   pendings synchronously, then wait for terminal deliveries.
   Bounded sources retain request-only behavior. *)
let close_router router =
  if router.phase = Router_closed then []
  else begin
    if router.phase = Router_open then router.phase <- Router_closing;
    let to_abandon =
      List.filter (fun (_, _, has_events) -> has_events) router.pending
    in
    router.pending <-
      List.filter (fun (_, _, has_events) -> not has_events) router.pending;
    router.terminal_actions <- router.terminal_actions + 1;
    List.iter
      (fun (server_name, request_id, _) ->
        router.abandoned <- router.abandoned @ [ (server_name, request_id) ])
      to_abandon;
    delivery_finished router;
    to_abandon
  end

let abandoned_event ~server_name ~request_id =
  Json.Object
    [ ("id", Json.String elicitation_abandoned_event_id);
      ("server_name", Json.String server_name);
      ("request_id", Rmcp.request_id_to_json request_id) ]

(* ---- make_sender decision order ---- *)

type sender_input = {
  kind : elicitation_kind;
  meta : (string * Json.t) list option;
  user_verification_enabled : bool;
  has_authority : bool;
  has_permission_profile : bool;
  approval_policy : ask_for_approval;
  has_reviewer : bool;
  permission_prompt_auto_approved : bool;
  full_access_form_input_enabled : bool;
}

type sender_decision =
  | Respond of elicitation_response
  | Route_user_verification
  | Strict_auto_review of { block_tool_results : bool }
  | Reviewer_then_surface
  | Surface_to_user

let meta_string meta key =
  match meta with
  | Some fields -> (
      match List.assoc_opt key fields with
      | Some (Json.String value) -> Some value
      | _ -> None)
  | None -> None

let meta_value meta key =
  match meta with
  | Some fields -> List.assoc_opt key fields
  | None -> None

(* Order transcribed from make_sender:
   user-verification gate, tool-suggestion decline, authority
   and permission-profile declines, strict-auto-review gate,
   auto-accept, full-access form surfacing, policy rejection,
   reviewer, surface. *)
let sender_decision input =
  match input.kind with
  | User_verification ->
      if not input.user_verification_enabled then
        Respond approval_unavailable_cancel_response
      else Route_user_verification
  | _ ->
      if meta_string input.meta approval_kind_key
         = Some approval_kind_tool_suggestion
      then Respond decline_response
      else if not input.has_authority then Respond decline_response
      else if not input.has_permission_profile then
        Respond decline_response
      else
        match meta_value input.meta strict_auto_review_key with
        | Some (Json.Bool true) ->
            let granular_blocks =
              match input.approval_policy with
              | Granular config -> not config.allows_mcp_elicitations
              | _ -> false
            in
            if granular_blocks || not input.has_reviewer then
              Respond (strict_auto_review_decline ())
            else Strict_auto_review { block_tool_results = true }
        | None | Some (Json.Bool false) -> (
            if input.permission_prompt_auto_approved
               && can_auto_accept_elicitation input.kind
            then Respond accept_empty_response
            else
              let should_surface_form =
                input.full_access_form_input_enabled
                && input.permission_prompt_auto_approved
                && meta_value input.meta approval_kind_key = None
                &&
                match input.kind with
                | Mcp_form { schema_properties }
                | Openai_elicitation_form { schema_properties } ->
                    schema_properties <> []
                | _ -> false
              in
              if should_surface_form then Surface_to_user
              else if elicitation_is_rejected_by_policy
                        input.approval_policy
              then Respond decline_response
              else if input.has_reviewer then Reviewer_then_surface
              else
                match input.kind with
                | Mcp_other -> Respond decline_response
                | _ -> Surface_to_user)
        | Some _ -> Respond (strict_auto_review_decline ())

(* Strict-auto-review response validation: only an accept with
   empty-object content, or decline/cancel with no content,
   stamped auto_review, passes; anything else declines. *)
let strict_auto_review_validate response =
  let shape_ok =
    (response.action = Accept
     && response.content = Some (Json.Object []))
    || ((response.action = Decline || response.action = Cancel)
        && response.content = None)
  in
  let stamped =
    match response.meta with
    | Some (Json.Object fields) ->
        List.assoc_opt approvals_reviewer_key fields
        = Some (Json.String "auto_review")
    | _ -> false
  in
  if shape_ok && stamped then response else strict_auto_review_decline ()

(* ---- guardian review decisions ---- *)

(* ReviewDecision (protocol, eight states) *)
type review_decision =
  | Approved
  | Approved_execpolicy_amendment of string
  | Approved_for_session
  | Approved_mcp_policy_amendment
  | Network_policy_amendment of string
  | Denied of string
  | Timed_out
  | Abort

let review_decision_is_approval = function
  | Approved | Approved_execpolicy_amendment _ | Approved_for_session
  | Approved_mcp_policy_amendment | Network_policy_amendment _ ->
      true
  | Denied _ | Timed_out | Abort -> false

(* Preparation errors: cancellation aborts, everything else
   denies with the error wording. *)
type preparation_error = Preparation_cancelled | Preparation_failed of string

let decision_of_preparation_error = function
  | Preparation_cancelled -> Abort
  | Preparation_failed message -> Denied message

let could_not_prepare_action =
  Denied "automatic approval review could not prepare the action"

(* Recorded tool call mapping: Abort is a turn abort, Denied
   is fatal with the rejection, TimedOut denies by timeout. *)
type guardian_outcome =
  | Proceed
  | Turn_aborted
  | Fatal_rejection of string

let guardian_outcome = function
  | Approved | Approved_execpolicy_amendment _ | Approved_for_session
  | Approved_mcp_policy_amendment | Network_policy_amendment _ ->
      Proceed
  | Abort -> Turn_aborted
  | Denied rejection -> Fatal_rejection rejection
  | Timed_out -> Fatal_rejection "automatic approval review timed out"

(* Review session reuse: keyed by reviewer config + policy;
   a changed key starts a fresh session, identical keys reuse.
   Shadow review never blocks the real decision. *)
type review_session_key = {
  reviewer_model : string;
  policy_digest : string;
  strict_auto_review : bool;
}

let review_session_reusable a b = a = b

type shadow_outcome = Shadow_completed of review_decision
  | Shadow_preparation_failed of review_decision

let shadow_blocks_decision _ = false

(* Guardian input budget: transcript is truncated to budget,
   omission is marked, never silent. *)
let guardian_budget_omission_marker = "[guardian context omitted]"

let apply_guardian_budget ~budget_bytes transcript =
  if String.length transcript <= budget_bytes then transcript
  else
    String.sub transcript 0 budget_bytes ^ "\n"
    ^ guardian_budget_omission_marker

(* Stage-1 hybrid mapping (CONTRACT section 9): popup
   Once/Always/Reject onto ReviewDecision. *)
type popup_reply = Once | Always | Reject

let decision_of_popup_reply = function
  | Once -> Approved
  | Always -> Approved_for_session
  | Reject -> Denied "rejected by user"
