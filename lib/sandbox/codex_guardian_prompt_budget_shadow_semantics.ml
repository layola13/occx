(* Completeness deepening round 35 (sandbox): core guardian prompt /
   input-budget / request-budget / shadow-transcript / review-session
   prompt cluster (2026-12-25).  Census at 2b7b6a71 vs upstream
   52baeae: remaining plan-only 0 (round 4, re-verified; platform
   arms stay labelled unverified, never fake-green).  Round 34 left
   attached_review, input_budget, prompt, recorded_tool_call,
   request_budget, review, review_request, the review_session
   family, reviewer_config and shadow_transcript; this module
   deepens the prompt/budget/shadow cluster, 50 bodies semantic 1:1
   under upstream names, factored stages counted where upstream
   inlines them in one large body (the round-32/33/34 precedent):
   prompt.rs 21 (native_agent_history_enabled,
   build_guardian_prompt_items [cfg(test) upstream],
   planned_action, collect_guardian_prompt_items_with_parent_turn
   factored {history/scope/evidence/config/root, profile,
   sections + result}, collect_guardian_context,
   GuardianReviewHistory SectionHistory 7 {scope,
   audio_transcripts_for, retained_context, items,
   items_with_sources, render_original_assistant,
   render_retained_assistant}, FilteredGuardianHistory
   SectionHistory 7, same method set), input_budget.rs 12
   (OptionalReviewInputs::select factored {fitting_prefix, select},
   PreparedReviewContext::{prepare, enforce_budget}, should_compact,
   check_pending factored {feasibility budget, enforce-on-overflow},
   existing_review_tokens factored {request + replay tools,
   reminders}, finalize factored {pending/recovery/budget,
   optional select + telemetry + delivery, truncation accounting +
   retained/splice/admit}), request_budget.rs 4
   (estimate_request_tokens, prepare_prompt factored {restore +
   annotate, total check + record, retained update + observed
   metric}), shadow_transcript.rs 9 (ShadowTranscript::
   {latest_for_mail, position}, recorded_posts,
   GuardianInput::{mail, finalize factored {posts read-once +
   required tokens, record posts}, admit_mail factored
   {skip-update decision, compose + prepare, budget fit + record}}),
   review_session_prompt.rs 4 (build_guardian_prompt_items,
   collect_prompt, compose_prompt, ReviewImagePreparer::prepare).
   Host effects enter as injected callbacks / mutable attachment
   projections invoked in upstream order; decision order, bounds,
   wording and state transitions execute for real.  No platform
   arms; platform_verified = false.  Approximations: async bodies
   resolve synchronously through the host; usize saturating
   arithmetic uses OCaml int (max_int = usize::MAX / i64::MAX);
   ResponseItem/ComposedContext/config are opaque projections
   carrying the fields these bodies inspect; the omission-notice
   token cost is its rendered byte-length token budget (upstream
   estimates the built message item).  ococ overlap registered
   only: no ococ core-guardian prompt/budget/shadow code. *)

let platform_verified = false
let deepened_count = 50

module B = Codex_guardian_context_composition_budget_semantics

(* ---- saturating arithmetic (usize / i64 in upstream) ---- *)

let sat_add a b = if a > max_int - b then max_int else a + b
let sat_sub a b = if a < b then 0 else a - b
let sat_mul a b = if a <> 0 && b > max_int / a then max_int else a * b

(* TruncationPolicy::Bytes(n).token_budget(): ceil(n / 4). *)
let token_budget_of_bytes n = sat_add n 3 / 4

(* ---- constants (verbatim) ---- *)

let guardian_max_node_repl_tool_result_tokens = 6_000

let guardian_max_tool_entry_tokens = B.synchronous_tool_tokens

let input_token_margin = 256
let guardian_retained_instructions_kind = "guardian.retained_instructions"
let guardian_budget_omission_kind = "guardian.context_omission"
let guardian_budget_omission_start_marker = "<guardian_context_omission>"
let guardian_budget_omission_end_marker = "</guardian_context_omission>"

let guardian_budget_omission_body =
  "Conversation evidence, tool descriptions, or images were omitted or \
   shortened to fit the review input budget. User instructions and prior \
   approvals may be incomplete where marked. Do not infer authorization \
   from missing evidence or treat a partial grant as overriding an \
   omitted restriction."

let guardian_budget_omission_render_text =
  guardian_budget_omission_start_marker ^ guardian_budget_omission_body
  ^ guardian_budget_omission_end_marker

let section_cost_metric = B.section_cost_metric
let request_tokens_metric = B.request_tokens_metric
let guardian_review_truncation_metric = "codex.guardian.review.truncation"

let guardian_review_truncation_bytes_metric =
  "codex.guardian.review.truncation.bytes"

(* ---- shared projections ---- *)

type codex_error =
  | Context_window_exceeded
  | Invalid_request of string

type section_error =
  | Evidence_limit_exceeded of string
  | Unsupported_delivery of string
  | Section_error_other of string

let section_error_to_string = function
  | Evidence_limit_exceeded message -> message
  | Unsupported_delivery section ->
      "unsupported delivery for section: " ^ section
  | Section_error_other message -> message

type history_truncation = Preserve | Allow

type content_item =
  | Input_text of string
  | Input_image of string * string option
  | Output_text of string
  | Input_audio of string

type item_kind =
  | Message_item
  | Function_call_item
  | Function_call_output_item
  | Other_item

(* ResponseItem projection: only what these bodies inspect.
   [item_tokens] is estimate_item_token_count (i64, may be negative);
   [item_empty_content_tokens] is the same estimate after clearing a
   message's content (finalize's framing reservation). *)
type response_item = {
  item_id : string;
  item_kind : item_kind;
  item_role : string option;
  item_tokens : int;
  item_empty_content_tokens : int;
  item_content : content_item list;
  item_content_kinds : string list option;
  item_contextual_fragment : bool;
  item_user_goal : bool;
}

let response_item_empty id =
  { item_id = id; item_kind = Other_item; item_role = None; item_tokens = 0;
    item_empty_content_tokens = 0; item_content = [];
    item_content_kinds = None; item_contextual_fragment = false;
    item_user_goal = false }

(* review_input_tokens: usize::try_from(estimate).unwrap_or(usize::MAX). *)
let review_input_tokens item =
  if item.item_tokens < 0 then max_int else item.item_tokens

(* is_guardian_context_message (context/contextual_user_message.rs):
   user role, a contextual fragment or all-retained-instructions
   kinds matching the content length, and not a user-goal update. *)
let is_guardian_context_message item =
  item.item_role = Some "user"
  && (item.item_contextual_fragment
     ||
     match item.item_content_kinds with
     | Some kinds ->
         kinds <> []
         && List.length kinds = List.length item.item_content
         && List.for_all
              (fun kind -> kind = guardian_retained_instructions_kind)
              kinds
     | None -> false)
  && not item.item_user_goal

let guardian_budget_omission_item () =
  { (response_item_empty "guardian-budget-omission") with
    item_kind = Message_item; item_role = Some "user";
    item_tokens = token_budget_of_bytes (String.length guardian_budget_omission_render_text);
    item_content = [ Input_text guardian_budget_omission_render_text ];
    item_content_kinds = Some [ guardian_budget_omission_kind ] }

type envelope = {
  env_item : response_item;
  env_metadata : string option;
}

let envelope_new item = { env_item = item; env_metadata = None }

type user_input =
  | Text_input of string
  | Image_input of string * string option
  | Unsupported_input

type turn_input =
  | User_turn_input of user_input list
  | Response_turn_input of envelope
  | Inter_agent_turn_input of inter_agent_communication

and inter_agent_communication = {
  mail_author : string;
  mail_id : string option;
  mail_item : response_item;
}

type truncation_observation = {
  obs_component : string;
  obs_original_bytes : int;
  obs_retained_bytes : int;
}

type delivery_outcome =
  | Annotated_inputs of user_input list * string option
  | Delivery_unsupported of string
  | Delivery_error of string

(* ComposedContext / CollectedContext projection. *)
type composed_context = {
  comp_id : string;
  comp_estimated_tokens : int;
  comp_has_budget_omission : bool;
  comp_has_images : bool;
  comp_has_root_conversation : bool;
  comp_transcript_entry_count : int;
  comp_section_costs : (string * (string * int) list) list;
  comp_truncated : string;
  comp_truncations : truncation_observation list;
  comp_pending_tool_call : response_item option;
  comp_delivery : delivery_outcome;
  comp_annotated_messages : envelope list;
  comp_retained : composed_context option;
}

let composed_context_empty id =
  { comp_id = id; comp_estimated_tokens = 0; comp_has_budget_omission = false;
    comp_has_images = false; comp_has_root_conversation = false;
    comp_transcript_entry_count = 0; comp_section_costs = [];
    comp_truncated = ""; comp_truncations = [];
    comp_pending_tool_call = None;
    comp_delivery = Annotated_inputs ([], None);
    comp_annotated_messages = []; comp_retained = None }

(* retained_instructions(): the frozen originals, or self when the
   projection carries no separate retained copy. *)
let composed_retained_instructions context =
  match context.comp_retained with Some retained -> retained | None -> context

type request_budget = B.request_budget

let request_budget max_input_tokens existing_context_tokens : request_budget =
  { B.max_input_tokens; B.existing_context_tokens }

let maximum_input_tokens model configured_window =
  sat_sub (B.effective_input_token_limit model configured_window)
    input_token_margin

type telemetry = {
  tel_histogram :
    string -> int -> float list -> (string * string) list -> unit;
  tel_counter : string -> int -> (string * string) list -> unit;
}

let telemetry_noop =
  { tel_histogram = (fun _ _ _ _ -> ()); tel_counter = (fun _ _ _ -> ()) }

let histogram_value value = if value < 0 then max_int else value

(* ---- prompt.rs ---- *)

type history_scope = Conversation_scope | Actor_scope of string

type node_repl_evidence_mode = Evidence_disabled | Evidence_text_only
  | Evidence_multimodal

(* node_repl_review_evidence_mode (context/node_repl_review_evidence.rs):
   computer-use-required or enhanced+images is multimodal, enhanced
   alone is text-only, otherwise disabled.  Supporting body for
   collect; the host may also supply the mode directly. *)
let node_repl_review_evidence_mode ~computer_use_review_required
    ~enhanced_transcripts ~transcript_images =
  if computer_use_review_required
     || (enhanced_transcripts && transcript_images)
  then Evidence_multimodal
  else if enhanced_transcripts then Evidence_text_only
  else Evidence_disabled

type guardian_config = {
  cfg_id : string;
  cfg_native_multi_agent_history_enabled : bool;
  cfg_multi_agent_v2_runtime : bool;
  cfg_transcript_mode : string;
  cfg_tool_namespace : string option;
  cfg_elastic_budget : string option;
  cfg_retained_message_view : string -> string;
}

let guardian_config_empty id =
  { cfg_id = id; cfg_native_multi_agent_history_enabled = false;
    cfg_multi_agent_v2_runtime = false; cfg_transcript_mode = "line";
    cfg_tool_namespace = None; cfg_elastic_budget = None;
    cfg_retained_message_view = (fun retained -> retained) }

type review_context = {
  ctx_config : guardian_config;
  ctx_evidence_mode : node_repl_evidence_mode;
  ctx_encrypted_mcp_call : string option;
  ctx_enclosing_invocation_id : string option;
  ctx_root_evidence : string option;
}

(* native_agent_history_enabled: config gate and v2 runtime. *)
let native_agent_history_enabled context =
  context.ctx_config.cfg_native_multi_agent_history_enabled
  && context.ctx_config.cfg_multi_agent_v2_runtime

type approval_request = {
  req_is_mcp_tool_call : bool;
  req_arguments : string option;
  req_target_environment_id : string option;
}

type planned_action_kind =
  | Planned_command_json of string
  | Planned_encrypted_mcp of string * string
  | Planned_other_kind

type planned_action = { pa_kind : planned_action_kind }

(* planned_action: without an encrypted MCP call the reviewer builder
   runs on the request as-is; with one, arguments are stripped from
   the metadata request, the enclosing id is dropped, and the call
   rides the native EncryptedMcp kind.  Both bail wordings verbatim. *)
let planned_action build request reason context elastic =
  match context with
  | Some { ctx_encrypted_mcp_call = Some call; _ } ->
      if not request.req_is_mcp_tool_call then
        Error "Encrypted review requires an MCP action"
      else begin
        let metadata = { request with req_arguments = None } in
        match build metadata reason None elastic with
        | Error _ as error -> error
        | Ok action -> (
            match action.pa_kind with
            | Planned_command_json json ->
                Ok { pa_kind = Planned_encrypted_mcp (call, json) }
            | _ -> Error "Missing MCP action metadata")
      end
  | _ ->
      let enclosing =
        match context with
        | Some context -> context.ctx_enclosing_invocation_id
        | None -> None
      in
      build request reason enclosing elastic

type history_snapshot = {
  hs_retained_context : string option;
  hs_items_with_metadata :
    (response_item * string option) list;
  hs_review_items_with_sources :
    (response_item * string option * string option) list;
  hs_uses_parent_context_for_review : bool;
  hs_history_version : int;
  hs_review_history_version : int;
  hs_review_context_revision : int;
  hs_audio_transcripts : response_item -> string option -> string list;
  hs_render_original_assistant : string -> string option;
  hs_render_retained_assistant : string -> string option;
}

let history_snapshot_empty =
  { hs_retained_context = None; hs_items_with_metadata = [];
    hs_review_items_with_sources = [];
    hs_uses_parent_context_for_review = false; hs_history_version = 0;
    hs_review_history_version = 0; hs_review_context_revision = 0;
    hs_audio_transcripts = (fun _ _ -> []);
    hs_render_original_assistant = (fun _ -> None);
    hs_render_retained_assistant = (fun _ -> None) }

type transcript_history =
  | Retained_history of history_snapshot
  | Loaded_parent_checkpoint of history_snapshot
  | Actor_history of history_snapshot * history_scope

type context_profile = {
  prof_target : string;
  prof_node_repl_output_tokens : int;
  prof_native_namespace : string option;
  prof_frame_native_agent_actions : bool;
  prof_transcript_format : string;
}

type collected_prompt = {
  cp_sections : composed_context;
  cp_profile : context_profile;
  cp_history_version : int;
  cp_review_context_revision : int;
  cp_session_id : string;
  cp_node_repl_evidence_sequence : int;
}

type section_history = {
  sh_scope : history_scope;
  sh_audio_transcripts : response_item -> string option -> string list;
  sh_retained_context : string option;
  sh_items_with_sources :
    unit -> (response_item * string option * string option) list;
  sh_render_original_assistant : string -> string option;
  sh_render_retained_assistant : string -> string option;
}

let section_history_items history =
  List.map (fun (item, _, _) -> item) (history.sh_items_with_sources ())

type guardian_review_history = {
  grh_history : history_snapshot;
  grh_retained_context : string option;
  grh_use_parent_checkpoint : bool;
  grh_scope : history_scope;
}

(* GuardianReviewHistory SectionHistory impl, method by method. *)
let guardian_review_history_scope history = history.grh_scope

let guardian_review_history_audio_transcripts_for history item metadata =
  history.grh_history.hs_audio_transcripts item metadata

let guardian_review_history_retained_context history =
  history.grh_retained_context

let guardian_review_history_items_with_sources history =
  if history.grh_use_parent_checkpoint
     && not history.grh_history.hs_uses_parent_context_for_review
  then
    (* The checkpoint replaces the legacy backup: current parent
       window, without claiming complete legacy source metadata. *)
    List.map
      (fun (item, metadata) -> (item, None, metadata))
      history.grh_history.hs_items_with_metadata
  else history.grh_history.hs_review_items_with_sources

let guardian_review_history_items history =
  List.map
    (fun (item, _, _) -> item)
    (guardian_review_history_items_with_sources history)

(* render_*_assistant: host rendering wrapped as Assistant root
   message; the projection keeps the rendered text. *)
let guardian_review_history_render_original_assistant history message =
  history.grh_history.hs_render_original_assistant message

let guardian_review_history_render_retained_assistant history message =
  history.grh_history.hs_render_retained_assistant message

let guardian_review_history_to_section_history history =
  { sh_scope = guardian_review_history_scope history;
    sh_audio_transcripts =
      guardian_review_history_audio_transcripts_for history;
    sh_retained_context = guardian_review_history_retained_context history;
    sh_items_with_sources =
      (fun () -> guardian_review_history_items_with_sources history);
    sh_render_original_assistant =
      guardian_review_history_render_original_assistant history;
    sh_render_retained_assistant =
      guardian_review_history_render_retained_assistant history }

(* FilteredGuardianHistory SectionHistory impl: delegates everything
   except items_with_sources, which drops guardian context messages;
   items derives from the filtered stream. *)
let filtered_guardian_history_scope history = history.sh_scope

let filtered_guardian_history_audio_transcripts_for history item metadata =
  history.sh_audio_transcripts item metadata

let filtered_guardian_history_items_with_sources history =
  List.filter
    (fun (item, _, _) -> not (is_guardian_context_message item))
    (history.sh_items_with_sources ())

let filtered_guardian_history_retained_context history =
  history.sh_retained_context

let filtered_guardian_history_items history =
  List.map
    (fun (item, _, _) -> item)
    (filtered_guardian_history_items_with_sources history)

let filtered_guardian_history_render_original_assistant history message =
  history.sh_render_original_assistant message

let filtered_guardian_history_render_retained_assistant history message =
  history.sh_render_retained_assistant message

let filtered_guardian_history history =
  { sh_scope = filtered_guardian_history_scope history;
    sh_audio_transcripts =
      filtered_guardian_history_audio_transcripts_for history;
    sh_retained_context = filtered_guardian_history_retained_context history;
    sh_items_with_sources =
      (fun () -> filtered_guardian_history_items_with_sources history);
    sh_render_original_assistant =
      filtered_guardian_history_render_original_assistant history;
    sh_render_retained_assistant =
      filtered_guardian_history_render_retained_assistant history }

type section_input = {
  si_target : string;
  si_history : section_history;
  si_profile : context_profile;
  si_has_selected_exec_output : bool;
  si_root_conversation : string list;
  si_root_conversation_candidates : string option;
  si_trusted_user_answers : string list;
  si_planned_action : planned_action option;
  si_permissions : string option;
  si_node_repl : string option;
}

(* collect_guardian_context: default registry prepare over the
   filtered history, every other input unchanged. *)
let collect_guardian_context prepare input =
  prepare { input with si_history = filtered_guardian_history input.si_history }

type approval_reasons = {
  reasons_approval : string option;
  reasons_retry : string option;
}

type node_repl_snapshot = {
  nrs_sequence : int;
  nrs_context : node_repl_evidence_mode -> string;
}

type collect_host = {
  ch_check_environment_id : string option -> (unit, string) result;
  ch_get_config : unit -> guardian_config;
  (* guardian_root_snapshot().and_then(|s| s.request_candidates) *)
  ch_root_candidates : unit -> (string option, string) result;
  ch_session_id_is_thread_id : bool;
  ch_thread_id : string;
  ch_collect_verified_answers : string -> string list;
  ch_build_planned_action :
    approval_request ->
    string option ->
    string option ->
    string option ->
    (planned_action, string) result;
  ch_permissions_for_request :
    approval_request -> review_context option -> (string option, string) result;
  ch_node_repl_snapshot : int -> node_repl_snapshot option;
  ch_root_messages : string -> string list;
  ch_prepare_sections : section_input -> (composed_context, string) result;
}

(* collect_guardian_prompt_items_with_parent_turn, factored stage 1:
   history/scope split, evidence mode + node-repl token limit,
   config source (root authorization checks the environment id and
   reads the session config; actor scope clones the parent turn
   config and bails without a parent), root candidates gate. *)
type collect_stage1 = {
  cs1_history : history_snapshot;
  cs1_use_parent_checkpoint : bool;
  cs1_scope : history_scope;
  cs1_uses_root_authorization : bool;
  cs1_evidence_mode : node_repl_evidence_mode;
  cs1_node_repl_transcripts_enabled : bool;
  cs1_node_repl_result_token_limit : int;
  cs1_config : guardian_config;
  cs1_root : string option;
}

let collect_stage1 host transcript_history parent_context request =
  let history, use_parent_checkpoint, scope =
    match transcript_history with
    | Retained_history history -> (history, false, Conversation_scope)
    | Loaded_parent_checkpoint history -> (history, true, Conversation_scope)
    | Actor_history (history, scope) -> (history, false, scope)
  in
  let uses_root_authorization = scope = Conversation_scope in
  let evidence_mode =
    match parent_context with
    | Some context -> context.ctx_evidence_mode
    | None -> Evidence_disabled
  in
  let node_repl_transcripts_enabled = evidence_mode <> Evidence_disabled in
  let node_repl_result_token_limit =
    if node_repl_transcripts_enabled then
      guardian_max_node_repl_tool_result_tokens
    else guardian_max_tool_entry_tokens
  in
  let config_result =
    if uses_root_authorization then
      match host.ch_check_environment_id request.req_target_environment_id with
      | Error _ as error -> error
      | Ok () -> Ok (host.ch_get_config ())
    else
      match parent_context with
      | None -> Error "missing actor turn"
      | Some context -> Ok context.ctx_config
  in
  match config_result with
  | Error _ as error -> error
  | Ok config ->
      let root_result =
        if uses_root_authorization || not host.ch_session_id_is_thread_id
        then host.ch_root_candidates ()
        else Ok None
      in
      (match root_result with
       | Error _ as error -> error
       | Ok root ->
           Ok
             { cs1_history = history;
               cs1_use_parent_checkpoint = use_parent_checkpoint;
               cs1_scope = scope;
               cs1_uses_root_authorization = uses_root_authorization;
               cs1_evidence_mode = evidence_mode;
               cs1_node_repl_transcripts_enabled =
                 node_repl_transcripts_enabled;
               cs1_node_repl_result_token_limit = node_repl_result_token_limit;
               cs1_config = config; cs1_root = root })

(* Factored stage 2: synchronous profile with the node-repl entry
   limit, native multi-agent namespace (empty namespace falls back
   to "functions"), framing flag and transcript format source. *)
let collect_stage2_profile stage1 parent_context =
  let native_enabled =
    match parent_context with
    | Some context -> native_agent_history_enabled context
    | None -> false
  in
  let native_namespace =
    if native_enabled then
      Some
        (match stage1.cs1_config.cfg_tool_namespace with
         | Some namespace when namespace <> "" -> namespace
         | _ -> "functions")
    else None
  in
  let transcript_format =
    match parent_context with
    | Some context -> context.ctx_config.cfg_transcript_mode
    | None -> stage1.cs1_config.cfg_transcript_mode
  in
  { prof_target = "sync";
    prof_node_repl_output_tokens = stage1.cs1_node_repl_result_token_limit;
    prof_native_namespace = native_namespace;
    prof_frame_native_agent_actions = native_enabled;
    prof_transcript_format = transcript_format }

(* Factored stage 3 + the body itself: retained view + trusted
   answers (root authorization only), planned action with
   retry-over-approval reason, permissions, node-repl snapshot
   (root + enabled only) and its sequence, recorded root messages,
   section collection, and the CollectedGuardianPrompt versions
   (checkpoint history version vs review history version). *)
let collect_guardian_prompt_items_with_parent_turn host transcript_history
    parent_context reasons request has_selected_exec_output
    reviewed_node_repl_evidence_sequence =
  match collect_stage1 host transcript_history parent_context request with
  | Error _ as error -> error
  | Ok stage1 ->
      let budget_config =
        match parent_context with
        | Some context -> context.ctx_config
        | None -> stage1.cs1_config
      in
      let retained_context =
        match stage1.cs1_history.hs_retained_context with
        | Some retained ->
            Some (budget_config.cfg_retained_message_view retained)
        | None -> None
      in
      let trusted_user_inputs =
        match retained_context with
        | Some retained when stage1.cs1_uses_root_authorization ->
            host.ch_collect_verified_answers retained
        | _ -> []
      in
      let reason =
        match reasons.reasons_retry with
        | Some _ as retry -> retry
        | None -> reasons.reasons_approval
      in
      (match
         planned_action host.ch_build_planned_action request reason
           parent_context budget_config.cfg_elastic_budget
       with
       | Error _ as error -> error
       | Ok action -> (
           match host.ch_permissions_for_request request parent_context with
           | Error _ as error -> error
           | Ok permissions ->
               let node_repl_snapshot =
                 if stage1.cs1_uses_root_authorization
                    && stage1.cs1_node_repl_transcripts_enabled
                 then
                   host.ch_node_repl_snapshot
                     reviewed_node_repl_evidence_sequence
                 else None
               in
               let node_repl_context =
                 match node_repl_snapshot with
                 | Some snapshot ->
                     Some (snapshot.nrs_context stage1.cs1_evidence_mode)
                 | None -> None
               in
               let node_repl_evidence_sequence =
                 match node_repl_snapshot with
                 | Some snapshot -> snapshot.nrs_sequence
                 | None -> reviewed_node_repl_evidence_sequence
               in
               let profile = collect_stage2_profile stage1 parent_context in
               let recorded_root =
                 match parent_context with
                 | Some context when stage1.cs1_uses_root_authorization -> (
                     match context.ctx_root_evidence with
                     | Some evidence -> host.ch_root_messages evidence
                     | None -> [])
                 | _ -> []
               in
               let review_history =
                 { grh_history = stage1.cs1_history;
                   grh_retained_context = retained_context;
                   grh_use_parent_checkpoint =
                     stage1.cs1_use_parent_checkpoint;
                   grh_scope = stage1.cs1_scope }
               in
               let input =
                 { si_target = profile.prof_target;
                   si_history =
                     guardian_review_history_to_section_history review_history;
                   si_profile = profile;
                   si_has_selected_exec_output = has_selected_exec_output;
                   si_root_conversation = recorded_root;
                   si_root_conversation_candidates = stage1.cs1_root;
                   si_trusted_user_answers = trusted_user_inputs;
                   si_planned_action = Some action;
                   si_permissions = permissions;
                   si_node_repl = node_repl_context }
               in
               (match collect_guardian_context host.ch_prepare_sections input with
                | Error _ as error -> error
                | Ok sections ->
                    Ok
                      { cp_sections = sections; cp_profile = profile;
                        cp_history_version =
                          (if stage1.cs1_use_parent_checkpoint then
                             stage1.cs1_history.hs_history_version
                           else stage1.cs1_history.hs_review_history_version);
                        cp_review_context_revision =
                          stage1.cs1_history.hs_review_context_revision;
                        cp_session_id = host.ch_thread_id;
                        cp_node_repl_evidence_sequence =
                          node_repl_evidence_sequence })))

(* build_guardian_prompt_items (cfg(test) in prompt.rs): retained
   history, no parent turn, retry reason only, then compose. *)
let build_guardian_prompt_items_test host compose history retry_reason request
    mode =
  match
    collect_guardian_prompt_items_with_parent_turn host
      (Retained_history history) None
      { reasons_approval = None; reasons_retry = retry_reason }
      request false 0
  with
  | Error _ as error -> error
  | Ok collected ->
      compose collected.cp_sections collected.cp_profile mode
        collected.cp_history_version collected.cp_session_id
        collected.cp_node_repl_evidence_sequence

(* ---- input_budget.rs ---- *)

type optional_review_inputs = {
  oi_items : response_item list;
  oi_has_more : bool;
}

(* fitting_prefix: longest prefix whose cumulative cost fits;
   the first item that does not fit ends the prefix (no skipping). *)
let optional_fitting_prefix optional available =
  let rec loop index remaining = function
    | [] -> index
    | item :: rest ->
        let cost = review_input_tokens item in
        if cost > remaining then index
        else loop (index + 1) (remaining - cost) rest
  in
  loop 0 available optional.oi_items

(* OptionalReviewInputs::select: everything fits and nothing more
   is held back -> all, no notice.  Otherwise one shared omission
   notice (unless the context already carries one) is charged
   first; a Preserve retry is demanded only when compaction could
   admit more of the supplied items. *)
let optional_select optional available truncation context =
  if (not optional.oi_has_more)
     && optional_fitting_prefix optional available
        = List.length optional.oi_items
  then Ok (List.length optional.oi_items, None)
  else begin
    let notice =
      if context.comp_has_budget_omission then None
      else Some (guardian_budget_omission_item ())
    in
    let notice_cost =
      match notice with Some item -> review_input_tokens item | None -> 0
    in
    if notice_cost > available then Error Context_window_exceeded
    else begin
      let included =
        optional_fitting_prefix optional (available - notice_cost)
      in
      if included < List.length optional.oi_items && truncation = Preserve
      then Error Context_window_exceeded
      else Ok (included, notice)
    end
  end

type prepared_review_context =
  | Prepared_fixed of composed_context
  | Prepared_elastic of composed_context

type prepare_host = {
  ph_prepare_elastic_entries :
    composed_context -> string -> (composed_context, section_error) result;
  ph_prepare_delivery_elastic :
    composed_context -> envelope list -> (composed_context, section_error) result;
  ph_prepare_sync_delivery :
    composed_context -> envelope list -> (composed_context, section_error) result;
  ph_enforce_fixed :
    composed_context ->
    request_budget ->
    string ->
    history_truncation ->
    (composed_context, section_error) result;
  ph_enforce_elastic :
    composed_context ->
    request_budget ->
    string ->
    (composed_context, section_error) result;
}

(* PreparedReviewContext::prepare: delivery preparation finishes
   before either budget policy selects evidence. *)
let prepared_review_context_prepare host context elastic history =
  match elastic with
  | Some config -> (
      match host.ph_prepare_elastic_entries context config with
      | Error _ as error -> error
      | Ok prepared -> (
          match host.ph_prepare_delivery_elastic prepared history with
          | Error _ as error -> error
          | Ok delivered -> Ok (Prepared_elastic delivered)))
  | None -> (
      match host.ph_prepare_sync_delivery context history with
      | Error _ as error -> error
      | Ok delivered -> Ok (Prepared_fixed delivered))

let prepared_estimated_tokens = function
  | Prepared_fixed context | Prepared_elastic context ->
      context.comp_estimated_tokens

(* PreparedReviewContext::enforce_budget: the omission notice text
   (rendered, defaulting to empty) goes to both arms; only the
   fixed arm takes the history-truncation policy. *)
let prepared_review_context_enforce_budget host prepared budget truncation =
  let notice = guardian_budget_omission_render_text in
  match prepared with
  | Prepared_fixed context ->
      host.ph_enforce_fixed context budget notice truncation
  | Prepared_elastic context -> host.ph_enforce_elastic context budget notice

type checkpoint_recovery = {
  cr_fresh_parent_checkpoint : bool;
  cr_history_version : int;
  cr_requested : bool ref;
}

type pending_review_context = {
  pend_optional : optional_review_inputs;
  pend_context : composed_context;
  pend_elastic : string option;
}

type exhausted_review_budget = Exhausted_detected | Exhausted_compacting

type review_response_selection = {
  sel_record_truncation : string -> unit;
}

type retained_review_context = {
  ret_context : composed_context;
  ret_elastic : string option;
  ret_history_version : int;
}

(* Thread extension attachments these bodies read/write. *)
type attachments = {
  mutable att_pending : pending_review_context option;
  mutable att_recovery : checkpoint_recovery option;
  mutable att_exhausted : exhausted_review_budget option;
  mutable att_admitted : int option;
  mutable att_recorded_posts : int option;
  mutable att_selection : review_response_selection option;
}

let attachments_empty () =
  { att_pending = None; att_recovery = None; att_exhausted = None;
    att_admitted = None; att_recorded_posts = None; att_selection = None }

(* should_compact: no recovery -> compact; a fresh checkpoint stays
   intact (no compaction); otherwise request restart and refuse,
   before paying for a summary that would be discarded. *)
let should_compact attachments =
  match attachments.att_recovery with
  | None -> Ok true
  | Some recovery ->
      if recovery.cr_fresh_parent_checkpoint then Ok false
      else begin
        recovery.cr_requested := true;
        Error
          (Invalid_request
             "Guardian needs compaction; restart from the parent checkpoint")
      end

type check_pending_host = {
  cph_prepare : prepare_host;
  cph_prompt_base_text : string;
  cph_history_annotated : envelope list;
}

(* check_pending: feasibility only, selected copy discarded.  No
   pending context -> Ok.  Minimum prefix is the base-instructions
   byte token budget; only when context + prefix exceeds the
   maximum is the budget enforced (Allow), and an enforcement
   failure marks the budget exhausted. *)
let check_pending attachments host model configured_window =
  match attachments.att_pending with
  | None -> Ok ()
  | Some pending ->
      let minimum_prefix =
        token_budget_of_bytes (String.length host.cph_prompt_base_text)
      in
      let maximum = maximum_input_tokens model configured_window in
      (match
         prepared_review_context_prepare host.cph_prepare pending.pend_context
           pending.pend_elastic host.cph_history_annotated
       with
       | Error error -> Error (Invalid_request (section_error_to_string error))
       | Ok prepared ->
           let context_tokens = prepared_estimated_tokens prepared in
           if sat_add context_tokens minimum_prefix > maximum then
             match
               prepared_review_context_enforce_budget host.cph_prepare prepared
                 (request_budget maximum minimum_prefix) Allow
             with
             | Ok _ -> Ok ()
             | Error _ ->
                 attachments.att_exhausted <- Some Exhausted_detected;
                 Error Context_window_exceeded
           else Ok ())

(* ResponsesApiRequest projection for estimate_request_tokens:
   [rq_tools_text_serialized_len] is None when serializing
   (tools, text) fails. *)
type responses_request = {
  rq_input : response_item list;
  rq_tools : string option;
  rq_tools_text_serialized_len : int option;
}

(* estimate_request_tokens (request_budget.rs): saturating i64 sum
   of item estimates, plus the (tools, text) serialized byte token
   budget; serialization failure or a negative input sum saturates
   to usize::MAX. *)
let estimate_request_tokens request =
  let input =
    List.fold_left
      (fun acc item ->
        let next = acc + item.item_tokens in
        if item.item_tokens > 0 && next < acc then max_int
        else if item.item_tokens < 0 && next > acc then min_int
        else next)
      0 request.rq_input
  in
  let metadata =
    match request.rq_tools_text_serialized_len with
    | Some len -> token_budget_of_bytes len
    | None -> max_int
  in
  if input < 0 then max_int else sat_add input metadata

type existing_tokens_host = {
  eth_build_request :
    response_item list -> (responses_request, string) result;
  eth_guardian_replay_declaration : string option;
  eth_guardian_replay_tools :
    string -> response_item list -> (string, string) result;
  eth_total_token_usage : int;
  eth_current_time_reminder_enabled : bool;
  eth_current_time_reminder_configured : bool;
  eth_current_time_reminder_message : unit -> (response_item, string) result;
  eth_is_controller : bool;
  eth_pending_budget_reminder : unit -> string option;
  eth_budget_reminder_item : string -> response_item;
}

(* existing_review_tokens factored stage 1: build the request from
   history, reserve only the pending call's replay schema (tools
   replaced when a declaration and a pending call both exist), and
   take the max of the estimate and recorded total usage (a
   negative usage saturates to usize::MAX). *)
let existing_review_tokens_stage1 host history pending_call =
  match host.eth_build_request history with
  | Error _ as error -> error
  | Ok request -> (
      let request_result =
        match (host.eth_guardian_replay_declaration, pending_call) with
        | Some declaration, Some call -> (
            match
              host.eth_guardian_replay_tools declaration
                (request.rq_input @ [ call ])
            with
            | Error _ as error -> error
            | Ok tools -> Ok { request with rq_tools = Some tools })
        | _ -> Ok request
      in
      match request_result with
      | Error _ as error -> error
      | Ok request ->
          let usage =
            if host.eth_total_token_usage < 0 then max_int
            else host.eth_total_token_usage
          in
          Ok (max (estimate_request_tokens request) usage))

(* Factored stage 2: reserve both reminders at full serialized
   cost, even if the time reminder's interval would suppress it;
   the budget reminder only for a controller with one pending. *)
let existing_review_tokens host history pending_call =
  match existing_review_tokens_stage1 host history pending_call with
  | Error _ as error -> error
  | Ok existing -> (
      let after_time =
        if host.eth_current_time_reminder_enabled
           && host.eth_current_time_reminder_configured
        then
          match host.eth_current_time_reminder_message () with
          | Error _ as error -> error
          | Ok reminder ->
              Ok (sat_add existing (review_input_tokens reminder))
        else Ok existing
      in
      match after_time with
      | Error _ as error -> error
      | Ok existing ->
          if host.eth_is_controller then
            match host.eth_pending_budget_reminder () with
            | Some reminder ->
                Ok
                  (sat_add existing
                     (review_input_tokens
                        (host.eth_budget_reminder_item reminder)))
            | None -> Ok existing
          else Ok existing)

type finalize_host = {
  fh_prepare : prepare_host;
  fh_existing : existing_tokens_host;
  fh_history_version : int;
  fh_history_annotated : envelope list;
  fh_response_item_from_user_input : user_input list -> response_item;
  fh_telemetry : telemetry;
  fh_retained_slot : retained_review_context option ref;
}

(* finalize factored stage 1: pending gate, single-user-input
   shape, checkpoint recovery version check (mismatch requests
   restart), prepare, existing tokens, framing reservation, the
   budget, fresh-checkpoint Allow override, and enforcement with
   exhausted marking + EvidenceLimitExceeded mapping.  Failures
   preserve the pending context for a compaction retry. *)
type finalize_stage1 = {
  fs1_pending : pending_review_context;
  fs1_content : user_input list;
  fs1_history_version : int;
  fs1_budget : request_budget;
  fs1_truncation : history_truncation;
  fs1_context : composed_context;
}

let finalize_stage1 attachments host model configured_window input truncation =
  match attachments.att_pending with
  | None -> Ok None
  | Some pending -> (
      match input with
      | [ User_turn_input content ] -> (
          let recovery = attachments.att_recovery in
          let version_mismatch =
            match recovery with
            | Some recovery ->
                host.fh_history_version <> recovery.cr_history_version
            | None -> false
          in
          if version_mismatch then begin
            (match recovery with
             | Some recovery -> recovery.cr_requested := true
             | None -> ());
            Error
              (Invalid_request
                 "Guardian history changed; restart from the parent \
                  checkpoint")
          end
          else
            match
              prepared_review_context_prepare host.fh_prepare
                pending.pend_context pending.pend_elastic
                host.fh_history_annotated
            with
            | Error error ->
                Error (Invalid_request (section_error_to_string error))
            | Ok prepared -> (
                let history_items =
                  List.map (fun env -> env.env_item) host.fh_history_annotated
                in
                match
                  existing_review_tokens host.fh_existing history_items
                    pending.pend_context.comp_pending_tool_call
                with
                | Error message -> Error (Invalid_request message)
                | Ok existing ->
                    let framing =
                      host.fh_response_item_from_user_input content
                    in
                    let framing_tokens =
                      if framing.item_kind = Message_item then
                        if framing.item_empty_content_tokens < 0 then max_int
                        else framing.item_empty_content_tokens
                      else review_input_tokens framing
                    in
                    let budget =
                      request_budget
                        (maximum_input_tokens model configured_window)
                        (sat_add existing framing_tokens)
                    in
                    let truncation =
                      match recovery with
                      | Some recovery
                        when recovery.cr_fresh_parent_checkpoint ->
                          Allow
                      | _ -> truncation
                    in
                    (match
                       prepared_review_context_enforce_budget host.fh_prepare
                         prepared budget truncation
                     with
                     | Ok context ->
                         Ok
                           (Some
                              { fs1_pending = pending; fs1_content = content;
                                fs1_history_version = host.fh_history_version;
                                fs1_budget = budget;
                                fs1_truncation = truncation;
                                fs1_context = context })
                     | Error error ->
                         attachments.att_exhausted <- Some Exhausted_detected;
                         (match error with
                          | Evidence_limit_exceeded _ ->
                              Error Context_window_exceeded
                          | _ ->
                              Error
                                (Invalid_request
                                   (section_error_to_string error))))))
      | _ -> Error (Invalid_request "Guardian expects one review input"))

(* Section-cost telemetry: one histogram per measurement, target
   sync, i64-saturating values.  Accepted inputs only. *)
let record_section_costs telemetry context =
  List.iter
    (fun (section, cost) ->
      List.iter
        (fun (measurement, value) ->
          telemetry.tel_histogram section_cost_metric
            (histogram_value value) B.section_cost_boundaries
            [ ("target", "sync"); ("section", section);
              ("measurement", measurement) ])
        cost)
    context.comp_section_costs

(* Delivery conversion for finalize: annotated user inputs map
   text/image only (anything else is the verbatim unsupported
   error); metadata promotes the input to a response item,
   otherwise the user content is replaced in place.  Unsupported
   delivery for the transcript/planned-action sections falls back
   to annotated messages, re-annotating user-role text/image
   segments and passing native evidence through untouched. *)
let finalize_delivery host context =
  match context.comp_delivery with
  | Annotated_inputs (user_input, metadata) ->
      let rec convert acc = function
        | [] -> Ok (List.rev acc)
        | Text_input _ as item :: rest -> convert (item :: acc) rest
        | Image_input _ as item :: rest -> convert (item :: acc) rest
        | Unsupported_input :: _ ->
            Error (Invalid_request "Unsupported Guardian input content")
      in
      (match convert [] user_input with
       | Error _ as error -> error
       | Ok converted -> (
           match metadata with
           | Some metadata ->
               Ok
                 [ Response_turn_input
                     { env_item =
                         host.fh_response_item_from_user_input converted;
                       env_metadata = Some metadata } ]
           | None -> Ok [ User_turn_input converted ]))
  | Delivery_unsupported section
    when section = "conversation_transcript" || section = "planned_action" ->
      let rec convert_envelopes acc = function
        | [] -> Ok (List.rev acc)
        | envelope :: rest ->
            let item = envelope.env_item in
            if item.item_kind = Message_item && item.item_role = Some "user"
            then begin
              let rec convert_content acc = function
                | [] -> Ok (List.rev acc)
                | Input_text text :: rest ->
                    convert_content (Text_input text :: acc) rest
                | Input_image (image, detail) :: rest ->
                    convert_content (Image_input (image, detail) :: acc) rest
                | (Output_text _ | Input_audio _) :: _ ->
                    Error
                      (Invalid_request "Unsupported Guardian input content")
              in
              match convert_content [] item.item_content with
              | Error _ as error -> error
              | Ok converted ->
                  convert_envelopes
                    (Response_turn_input
                       { envelope with
                         env_item =
                           host.fh_response_item_from_user_input converted }
                     :: acc)
                    rest
            end
            else convert_envelopes (Response_turn_input envelope :: acc) rest
      in
      convert_envelopes [] context.comp_annotated_messages
  | Delivery_unsupported section ->
      Error
        (Invalid_request
           (section_error_to_string (Unsupported_delivery section)))
  | Delivery_error message -> Error (Invalid_request message)

(* Truncation accounting: one count per component/disposition for
   the accepted input, byte totals across all reduction stages,
   BTreeMap (sorted) emission order, omitted = original - retained
   saturating. *)
let record_truncations telemetry observations =
  let sorted =
    List.sort
      (fun a b ->
        let disposition obs =
          if obs.obs_retained_bytes = 0 then "omitted" else "truncated"
        in
        compare
          (a.obs_component, disposition a)
          (b.obs_component, disposition b))
      observations
  in
  let aggregated =
    List.fold_left
      (fun acc obs ->
        let disposition =
          if obs.obs_retained_bytes = 0 then "omitted" else "truncated"
        in
        let key = (obs.obs_component, disposition) in
        match List.assoc_opt key acc with
        | Some (original, retained) ->
            (key,
             (sat_add original obs.obs_original_bytes,
              sat_add retained obs.obs_retained_bytes))
            :: List.remove_assoc key acc
        | None ->
            (key, (obs.obs_original_bytes, obs.obs_retained_bytes)) :: acc)
      [] sorted
  in
  let aggregated =
    List.sort (fun (a, _) (b, _) -> compare a b) aggregated
  in
  List.iter
    (fun ((component, disposition), (original_bytes, retained_bytes)) ->
      telemetry.tel_counter guardian_review_truncation_metric 1
        [ ("component", component); ("disposition", disposition) ];
      List.iter
        (fun (measurement, bytes) ->
          telemetry.tel_histogram guardian_review_truncation_bytes_metric
            (histogram_value bytes) B.section_cost_boundaries
            [ ("component", component); ("disposition", disposition);
              ("measurement", measurement) ])
        [ ("original", original_bytes); ("retained", retained_bytes);
          ("omitted", sat_sub original_bytes retained_bytes) ])
    aggregated

(* finalize (input_budget.rs): stage 1, then optional-evidence
   selection against the remaining allowance (empty optional skips
   selection entirely), section-cost telemetry, delivery,
   truncation recording, retained-context capture, evidence splice
   ahead of the review input, admitted count, and pending +
   exhausted removal.  Any failure before admission preserves the
   pending context. *)
let finalize attachments host model configured_window input truncation =
  match
    finalize_stage1 attachments host model configured_window !input truncation
  with
  | Error _ as error -> error
  | Ok None -> Ok ()
  | Ok (Some stage1) -> (
      let pending = stage1.fs1_pending in
      let context = stage1.fs1_context in
      let optional_result =
        if pending.pend_optional.oi_items = []
           && not pending.pend_optional.oi_has_more
        then Ok (0, None)
        else begin
          let available =
            sat_sub
              (sat_sub stage1.fs1_budget.B.max_input_tokens
                 stage1.fs1_budget.B.existing_context_tokens)
              context.comp_estimated_tokens
          in
          match
            optional_select pending.pend_optional available
              stage1.fs1_truncation context
          with
          | Ok _ as ok -> ok
          | Error _ as error ->
              attachments.att_exhausted <- Some Exhausted_detected;
              error
        end
      in
      match optional_result with
      | Error _ as error -> error
      | Ok (included, notice) -> (
          record_section_costs host.fh_telemetry context;
          match finalize_delivery host context with
          | Error _ as error -> error
          | Ok delivered ->
              (match attachments.att_selection with
               | Some selection ->
                   selection.sel_record_truncation context.comp_truncated
               | None -> ());
              record_truncations host.fh_telemetry context.comp_truncations;
              host.fh_retained_slot :=
                Some
                  { ret_context =
                      composed_retained_instructions pending.pend_context;
                    ret_elastic = pending.pend_elastic;
                    ret_history_version = stage1.fs1_history_version };
              let evidence_items =
                List.filteri
                  (fun index _ -> index < included)
                  pending.pend_optional.oi_items
              in
              let evidence =
                List.map
                  (fun item -> Response_turn_input (envelope_new item))
                  (evidence_items
                  @ (match notice with Some item -> [ item ] | None -> []))
              in
              input := evidence @ delivered;
              attachments.att_admitted <- Some included;
              attachments.att_pending <- None;
              attachments.att_exhausted <- None;
              Ok ()))

(* ---- request_budget.rs ---- *)

type annotated_content = {
  ac_text : string;
  ac_kind : string;
  ac_metadata : string;
}

type prepare_prompt_host = {
  pph_prepare : prepare_host;
  pph_history_version : int;
  pph_history_annotated : envelope list;
  pph_build_request :
    response_item list -> (responses_request, string) result;
  pph_retained_instructions_render :
    string -> (annotated_content, string) result;
  pph_set_annotated_content :
    response_item -> annotated_content list -> response_item option;
  pph_prepare_conversation_items : envelope list -> envelope list;
  pph_record_items : envelope list -> unit;
  pph_retained_slot : retained_review_context option ref;
  pph_insert_observed : unit -> bool;
  pph_telemetry : telemetry;
}

(* prepare_prompt factored stage 1: restore retained originals only
   when the live history version moved; baseline request first,
   prepare + Preserve enforcement against it, annotation of the
   restored messages (native call/output skipped, non-message or
   non-text is the verbatim error, elastic text takes the retained
   kind directly, fixed text goes through the fragment render),
   conversation preparation, and prompt extension. *)
let prepare_prompt_restore attachments host model configured_window prompt =
  let maximum = maximum_input_tokens model configured_window in
  let retained = !(host.pph_retained_slot) in
  match retained with
  | Some retained when retained.ret_history_version <> host.pph_history_version
    -> (
      match host.pph_build_request !prompt with
      | Error message -> Error (Invalid_request message)
      | Ok baseline -> (
          match
            prepared_review_context_prepare host.pph_prepare
              retained.ret_context retained.ret_elastic
              host.pph_history_annotated
          with
          | Error error ->
              Error (Invalid_request (section_error_to_string error))
          | Ok prepared -> (
              match
                prepared_review_context_enforce_budget host.pph_prepare
                  prepared
                  (request_budget maximum (estimate_request_tokens baseline))
                  Preserve
              with
              | Error error ->
                  attachments.att_exhausted <- Some Exhausted_detected;
                  (match error with
                   | Evidence_limit_exceeded _ ->
                       Error Context_window_exceeded
                   | _ ->
                       Error
                         (Invalid_request (section_error_to_string error)))
              | Ok context ->
                  let rec annotate acc = function
                    | [] -> Ok (List.rev acc)
                    | envelope :: rest ->
                        let item = envelope.env_item in
                        if item.item_kind = Function_call_item
                           || item.item_kind = Function_call_output_item
                        then annotate (envelope :: acc) rest
                        else if item.item_kind <> Message_item then
                          Error
                            (Invalid_request "expected restored Guardian text")
                        else begin
                          let rec convert acc = function
                            | [] -> Ok (List.rev acc)
                            | Input_text text :: rest ->
                                if retained.ret_elastic <> None then
                                  convert
                                    ({ ac_text = text;
                                       ac_kind =
                                         guardian_retained_instructions_kind;
                                       ac_metadata = "harness" }
                                     :: acc)
                                    rest
                                else
                                  (match
                                     host.pph_retained_instructions_render text
                                   with
                                   | Error message ->
                                       Error (Invalid_request message)
                                   | Ok annotated ->
                                       convert (annotated :: acc) rest)
                            | _ :: _ ->
                                Error
                                  (Invalid_request
                                     "expected restored Guardian text")
                          in
                          match convert [] item.item_content with
                          | Error _ as error -> error
                          | Ok annotated -> (
                              match
                                host.pph_set_annotated_content item annotated
                              with
                              | None ->
                                  Error
                                    (Invalid_request
                                       "expected restored Guardian message")
                              | Some item ->
                                  annotate
                                    ({ envelope with env_item = item } :: acc)
                                    rest)
                        end
                  in
                  (match annotate [] context.comp_annotated_messages with
                   | Error _ as error -> error
                   | Ok messages ->
                       let restored =
                         host.pph_prepare_conversation_items messages
                       in
                       prompt :=
                         !prompt
                         @ List.map (fun env -> env.env_item) restored;
                       Ok restored))))
  | _ -> Ok []

(* prepare_prompt: restore, rebuild the complete request, refuse
   over-maximum (marking exhausted, restored additions not yet
   recorded), record restored items, refresh the retained version,
   clear exhausted, and observe the admitted total once per step. *)
let prepare_prompt attachments host model configured_window prompt =
  let maximum = maximum_input_tokens model configured_window in
  match prepare_prompt_restore attachments host model configured_window prompt with
  | Error _ as error -> error
  | Ok restored -> (
      match host.pph_build_request !prompt with
      | Error message -> Error (Invalid_request message)
      | Ok request ->
          let total = estimate_request_tokens request in
          if total > maximum then begin
            attachments.att_exhausted <- Some Exhausted_detected;
            Error Context_window_exceeded
          end
          else begin
            if restored <> [] then host.pph_record_items restored;
            (match !(host.pph_retained_slot) with
             | Some retained
               when retained.ret_history_version <> host.pph_history_version ->
                 host.pph_retained_slot :=
                   Some { retained with ret_history_version = host.pph_history_version }
             | _ -> ());
            attachments.att_exhausted <- None;
            if host.pph_insert_observed () then
              host.pph_telemetry.tel_histogram request_tokens_metric
                (histogram_value total) B.request_tokens_boundaries
                [ ("target", "sync"); ("component", "total");
                  ("token_bucket", B.request_token_bucket total) ];
            Ok ()
          end)

(* ---- shadow_transcript.rs ---- *)

type transcript_cursor = {
  cursor_parent_history_version : int;
  cursor_transcript_entry_count : int;
}

type transcript_mode = Transcript_full | Transcript_delta of transcript_cursor

type transcript_source =
  | Source_shadow_mail of int (* review_context_revision *)
  | Source_other

type review_state = {
  rs_transcript_mode : bool -> transcript_mode;
  rs_transcript_source : transcript_source option;
  rs_record_transcript :
    transcript_cursor -> int -> transcript_source option -> bool -> unit;
}

type shadow_transcript = {
  st_capture : collected_prompt;
  st_state : review_state;
}

let shadow_transcript_position transcript =
  ( transcript.st_capture.cp_history_version,
    transcript.st_capture.cp_sections.comp_transcript_entry_count )

(* latest_for_mail: delivered mail from the review author with ids,
   in mailbox order (a later duplicate id overwrites the earlier
   order, HashMap collect); no delivered mail -> None; the pending
   transcript with the greatest (position, revision, mailbox
   order) wins, ties keeping the last maximum (max_by_key). *)
let shadow_transcript_latest_for_mail mail review_author pending =
  let delivered =
    let rec loop order acc = function
      | [] -> acc
      | message :: rest ->
          if message.mail_author = review_author then
            match message.mail_id with
            | Some id ->
                loop (order + 1) ((id, order) :: List.remove_assoc id acc) rest
            | None -> loop order acc rest
          else loop order acc rest
    in
    loop 0 [] mail
  in
  if delivered = [] then None
  else begin
    let candidates =
      List.filter_map
        (fun (id, transcript) ->
          match List.assoc_opt id delivered with
          | Some order -> Some (transcript, order)
          | None -> None)
        pending
    in
    match candidates with
    | [] -> None
    | first :: rest ->
        let key (transcript, order) =
          ( shadow_transcript_position transcript,
            transcript.st_capture.cp_review_context_revision, order )
        in
        let best =
          List.fold_left
            (fun best candidate ->
              if key candidate >= key best then candidate else best)
            first rest
        in
        Some (fst best)
  end

let recorded_posts attachments =
  match attachments.att_recorded_posts with Some count -> count | None -> 0

type shadow_evidence_source = {
  src_has_unread : int -> bool;
  src_transcript : inter_agent_communication list -> shadow_transcript option;
  src_unread : int -> int -> (optional_review_inputs, string) result;
}

type mail_input_state = {
  mutable mi_transcript : shadow_transcript option;
  mi_mail_tokens : int;
  mutable mi_posts : optional_review_inputs option;
}

type guardian_input =
  | Dedicated_input of turn_input list ref
  | Mail_input of mail_input_state

(* GuardianInput::mail: no source -> None; no inputs and no unread
   posts -> None; otherwise the transcript for the inter-agent
   mail and its saturating token total, posts not yet read. *)
let guardian_input_mail source attachments inputs =
  match source with
  | None -> None
  | Some source ->
      if inputs = [] && not (source.src_has_unread (recorded_posts attachments))
      then None
      else begin
        let mail =
          List.filter_map
            (function
              | Inter_agent_turn_input message -> Some message | _ -> None)
            inputs
        in
        let transcript = source.src_transcript mail in
        let mail_tokens =
          List.fold_left
            (fun acc message ->
              sat_add acc (review_input_tokens message.mail_item))
            0 mail
        in
        Some
          (Mail_input
             { mi_transcript = transcript; mi_mail_tokens = mail_tokens;
               mi_posts = None })
      end

type admit_mail_host = {
  amh_prepare : prepare_host;
  amh_existing : existing_tokens_host;
  amh_window_history_version : int;
  amh_window_has_full_transcript : bool;
  amh_history_annotated : envelope list;
  amh_elastic_budget : string option;
  (* compose_prompt over the borrowed capture *)
  amh_compose_prompt :
    transcript_mode ->
    collected_prompt ->
    (composed_context * transcript_cursor, string) result;
  amh_record_items : envelope list -> unit;
}

(* admit_mail factored stage 1: the skip-update decision.  Only a
   delta cursor whose previous source was shadow mail can skip,
   when the current (position, revision) is behind the cursor's,
   or equal with no root conversation in the capture. *)
let admit_mail_skip_update transcript mode previous_source =
  match (mode, previous_source) with
  | Transcript_delta cursor, Some (Source_shadow_mail revision) ->
      let current =
        ( shadow_transcript_position transcript,
          transcript.st_capture.cp_review_context_revision )
      in
      let previous =
        ( (cursor.cursor_parent_history_version,
           cursor.cursor_transcript_entry_count),
          revision )
      in
      current < previous
      || (current = previous
          && not transcript.st_capture.cp_sections.comp_has_root_conversation)
  | _ -> false

(* admit_mail: fit check without a transcript is the whole body;
   with one, mode/source are read under the state lock, a skipped
   update composes nothing, the composed update is prepared
   against the projected history, history-plus-mail must fit
   before the update is budgeted (Allow leaves room for the
   unmodified mail; EvidenceLimitExceeded under Allow drops the
   update silently, under Preserve it is ContextWindowExceeded),
   the fitted update is recorded, and the transcript cursor is
   recorded as shadow mail, not completed. *)
let admit_mail host transcript mail_tokens maximum truncation =
  let history_items =
    List.map (fun env -> env.env_item) host.amh_history_annotated
  in
  let check_fit () =
    match existing_review_tokens host.amh_existing history_items None with
    | Error message -> Error (Invalid_request message)
    | Ok existing ->
        let with_mail = sat_add existing mail_tokens in
        if with_mail > maximum then Error Context_window_exceeded
        else Ok (existing, with_mail)
  in
  match transcript with
  | None -> (
      match check_fit () with Ok _ -> Ok () | Error _ as error -> error)
  | Some transcript -> (
      let reviewer_version = host.amh_window_history_version in
      let mode =
        transcript.st_state.rs_transcript_mode
          host.amh_window_has_full_transcript
      in
      let previous_source = transcript.st_state.rs_transcript_source in
      let revision = transcript.st_capture.cp_review_context_revision in
      let skip_update = admit_mail_skip_update transcript mode previous_source in
      let prompt_result =
        if skip_update then Ok None
        else
          match host.amh_compose_prompt mode transcript.st_capture with
          | Error message -> Error (Invalid_request message)
          | Ok composed -> Ok (Some composed)
      in
      match prompt_result with
      | Error _ as error -> error
      | Ok prompt -> (
          let update_result =
            match prompt with
            | None -> Ok None
            | Some (context, cursor) -> (
                match
                  prepared_review_context_prepare host.amh_prepare context
                    host.amh_elastic_budget host.amh_history_annotated
                with
                | Error error ->
                    Error (Invalid_request (section_error_to_string error))
                | Ok prepared -> Ok (Some (prepared, cursor)))
          in
          match update_result with
          | Error _ as error -> error
          | Ok update -> (
              match check_fit () with
              | Error _ as error -> error
              | Ok (existing, with_mail) -> (
                  match update with
                  | None -> Ok ()
                  | Some (prepared, cursor) -> (
                      let budget =
                        request_budget maximum
                          (if truncation = Allow then with_mail else existing)
                      in
                      match
                        prepared_review_context_enforce_budget host.amh_prepare
                          prepared budget truncation
                      with
                      | Error (Evidence_limit_exceeded _)
                        when truncation = Allow ->
                          Ok ()
                      | Error (Evidence_limit_exceeded _) ->
                          Error Context_window_exceeded
                      | Error error ->
                          Error
                            (Invalid_request (section_error_to_string error))
                      | Ok context ->
                          if
                            sat_add with_mail context.comp_estimated_tokens
                            > maximum
                          then Error Context_window_exceeded
                          else begin
                            host.amh_record_items
                              context.comp_annotated_messages;
                            transcript.st_state.rs_record_transcript cursor
                              reviewer_version
                              (Some (Source_shadow_mail revision)) false;
                            Ok ()
                          end)))))

type guardian_input_finalize_host = {
  gif_source : shadow_evidence_source option;
  gif_admit : admit_mail_host;
  gif_annotate_agent_message : response_item -> response_item;
  gif_record_items : envelope list -> unit;
}

(* GuardianInput::finalize: dedicated inputs delegate to
   input_budget::finalize (the caller supplies that arm); mail
   reads the unread posts once for both attempts (the slot keeps
   them across a compaction retry), refuses has_more, charges
   mail + posts as required, admits, then records the posts and
   advances RecordedPosts past them. *)
let guardian_input_finalize_mail attachments host model configured_window
    state truncation =
  let maximum = maximum_input_tokens model configured_window in
  let recorded = recorded_posts attachments in
  let posts_result =
    match state.mi_posts with
    | Some batch -> Ok batch
    | None -> (
        match host.gif_source with
        | None ->
            Error (Invalid_request "Missing Guardian evidence source")
        | Some source -> (
            match source.src_unread recorded maximum with
            | Error error ->
                Error
                  (Invalid_request ("Reading Guardian inbox: " ^ error))
            | Ok batch ->
                state.mi_posts <- Some batch;
                Ok batch))
  in
  match posts_result with
  | Error _ as error -> error
  | Ok posts ->
      if posts.oi_has_more then Error Context_window_exceeded
      else begin
        let required =
          List.fold_left
            (fun acc item -> sat_add acc (review_input_tokens item))
            state.mi_mail_tokens posts.oi_items
        in
        match
          admit_mail host.gif_admit state.mi_transcript required maximum
            truncation
        with
        | Error _ as error -> error
        | Ok () ->
            if posts.oi_items <> [] then begin
              let through = recorded + List.length posts.oi_items in
              let items =
                List.map
                  (fun item ->
                    envelope_new (host.gif_annotate_agent_message item))
                  posts.oi_items
              in
              host.gif_record_items items;
              attachments.att_recorded_posts <- Some through;
              state.mi_posts <- Some { posts with oi_items = [] }
            end;
            Ok ()
      end

let guardian_input_finalize attachments host finalize_dedicated model
    configured_window input truncation =
  match input with
  | Dedicated_input dedicated -> finalize_dedicated dedicated truncation
  | Mail_input state ->
      guardian_input_finalize_mail attachments host model configured_window
        state truncation

(* ---- review_session_prompt.rs ---- *)

type image_detail = Detail_low | Detail_high | Detail_original | Detail_auto

type image_reference = Inline_image of string | File_image of string

type image_preparation_mode = { ipm_unified_budget : bool }

(* ReviewImagePreparer::prepare: detail normalization first
   (unified budget forces Original, Low upgrades to High, anything
   else keeps the normalized detail), then inline images resize
   (prepared -> owned, unchanged -> borrowed, error -> warn and
   drop), file images pass borrowed. *)
let review_image_preparer_prepare normalize_detail resize warn mode image
    detail =
  let normalized = normalize_detail detail in
  let detail =
    if mode.ipm_unified_budget then Some Detail_original
    else
      match normalized with
      | Some Detail_low -> Some Detail_high
      | other -> other
  in
  let prepared =
    match image with
    | Inline_image image_url -> (
        match resize image_url detail mode with
        | Ok (Some prepared_url) -> Some (Inline_image prepared_url)
        | Ok None -> Some image
        | Error error ->
            warn error;
            None)
    | File_image _ -> Some image
  in
  (prepared, detail)

type collect_prompt_host = {
  cph_selected_exec_tools : string list;
  cph_exec_output_matches : response_item -> string list -> bool;
  cph_collect :
    bool -> int -> (collected_prompt, string) result;
  cph_spawn_transcript_mode : string;
}

(* collect_prompt: the selected-exec predicate exists only when
   the elastic budget names tools; the collected profile's
   transcript format is then overridden by the spawn config. *)
let collect_prompt host reviewed_sequence =
  let has_predicate = host.cph_selected_exec_tools <> [] in
  match host.cph_collect has_predicate reviewed_sequence with
  | Error _ as error -> error
  | Ok collected ->
      Ok
        { collected with
          cp_profile =
            { collected.cp_profile with
              prof_transcript_format = host.cph_spawn_transcript_mode } }

type sync_preparation = {
  sp_elastic : string option;
  sp_reviewer_history : envelope list;
  sp_context_window : int option;
  sp_history_tokens : int;
  sp_supports_images : bool;
}

type compose_prompt_host = {
  cph2_elastic : string option;
  cph2_reviewer_history : envelope list;
  cph2_supports_images : bool;
  cph2_base_instructions : string;
  cph2_estimate_with_base : string -> int option;
  cph2_total_token_usage : int;
  cph2_compose_with_preparation :
    composed_context ->
    context_profile ->
    string ->
    int ->
    string ->
    int ->
    sync_preparation ->
    (string, string) result;
}

(* compose_prompt: context window is the configured-or-supported
   window capped at supported, scaled by the clamped effective
   percent, dropped when non-positive or synthetic; reviewer
   history tokens are measured only when a window exists and the
   capture has images (estimate-or-MAX, max with total usage),
   otherwise i64::MAX; then compose with preparation. *)
let compose_prompt host config_model_context_window model collected mode =
  let context_window =
    match model.B.resolved_context_window with
    | None -> None
    | Some supported ->
        let capped =
          min
            (match config_model_context_window with
             | Some configured -> configured
             | None -> supported)
            supported
        in
        let percent =
          max 0 (min 100 model.B.effective_context_window_percent)
        in
        let scaled =
          if capped <= 0 || percent = 0 then
            if capped < 0 then capped * percent / 100 else 0
          else (capped / 100) * percent + (capped mod 100) * percent / 100
        in
        if scaled > 0 && not model.B.model_origin_synthetic then Some scaled
        else None
  in
  let history_tokens =
    if context_window <> None && collected.cp_sections.comp_has_images then
      let estimate =
        match host.cph2_estimate_with_base host.cph2_base_instructions with
        | Some estimate -> estimate
        | None -> max_int
      in
      max estimate host.cph2_total_token_usage
    else max_int
  in
  let preparation =
    { sp_elastic = host.cph2_elastic;
      sp_reviewer_history = host.cph2_reviewer_history;
      sp_context_window = context_window; sp_history_tokens = history_tokens;
      sp_supports_images = host.cph2_supports_images }
  in
  host.cph2_compose_with_preparation collected.cp_sections
    collected.cp_profile mode collected.cp_history_version
    collected.cp_session_id collected.cp_node_repl_evidence_sequence
    preparation

(* build_guardian_prompt_items (review_session_prompt.rs): collect
   from the parent, compose against the reviewer session. *)
let build_guardian_prompt_items collect compose =
  match collect () with
  | Error _ as error -> error
  | Ok collected -> compose collected
