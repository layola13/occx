(* Root engine wiring semantics (integrator-owned, semantic
   round 5).  Pure state-machine transcription of the upstream
   core session/turn/tool lifecycle (codex-rs/core session,
   turn, tools router, guardian/approval flow at baseline
   52baeae), connecting the transcribed track semantics:
   protocol Op/EventMsg ordering (T2), provider streaming
   rounds (T4), tool registry dispatch (T5), sandbox/approval
   decisions (T6), hybrid permission popup replies
   (Codex_permission), rollout persistence points (T2/T4).
   No execution here: transport, spawn and rendering wiring is
   post-transcription integration under the 12h hard rule
   (no network testing, no login/dialogue testing, no
   debugging).  Reuse: ococ permission reply semantics via
   Codex_permission; event ordering mirrors CONTRACT.md. *)

(* ---- Session lifecycle (upstream Session / SessionState) ---- *)

type session_phase =
  | Session_created (* session_meta not yet persisted *)
  | Session_active (* accepting Ops *)
  | Session_compacting (* remote/local compaction in flight *)
  | Session_shutdown (* Op::Shutdown received, draining *)

type session_state = {
  phase : session_phase;
  thread_id : string;
  turn_count : int;
  ephemeral : bool; (* no rollout persistence *)
}

let session_create ~thread_id ~ephemeral =
  { phase = Session_created; thread_id; turn_count = 0; ephemeral }

(* Upstream: first user turn persists session_meta before any
   response item; ephemeral sessions never touch rollout. *)
let session_persist_point state =
  match state.phase with
  | Session_created when not state.ephemeral -> Some "session_meta"
  | _ -> None

let session_transition state event =
  match (state.phase, event) with
  | Session_created, `First_turn ->
      Ok { state with phase = Session_active; turn_count = 1 }
  | Session_active, `Turn_started ->
      Ok { state with turn_count = state.turn_count + 1 }
  | Session_active, `Compaction_started ->
      Ok { state with phase = Session_compacting }
  | Session_compacting, `Compaction_finished ->
      Ok { state with phase = Session_active }
  | (Session_created | Session_active | Session_compacting), `Shutdown ->
      Ok { state with phase = Session_shutdown }
  | Session_shutdown, _ -> Error "session is shut down"
  | Session_compacting, `Turn_started ->
      Error "turn cannot start while compacting"
  | Session_created, `Turn_started -> Error "first turn not started"
  | Session_created, `Compaction_started ->
      Error "compaction before first turn"
  | Session_created, `Compaction_finished
  | Session_active, `Compaction_finished ->
      Error "compaction finished without start"
  | Session_active, `First_turn -> Error "first turn already started"
  | Session_compacting, `First_turn -> Error "first turn already started"
  | Session_compacting, `Compaction_started ->
      Error "compaction already in flight"

(* ---- Turn lifecycle (upstream TurnState / EventMsg order) ---- *)

type turn_phase =
  | Turn_pending (* Op::UserInput queued *)
  | Turn_streaming (* provider SSE round in flight *)
  | Turn_awaiting_approval (* approval overlay / guardian *)
  | Turn_running_tools (* tool calls dispatched *)
  | Turn_completed
  | Turn_aborted (* interrupt / error terminal *)

type turn_state = {
  phase : turn_phase;
  round : int; (* provider round, 0-based *)
  tool_calls_seen : int;
  last_agent_message : string option;
}

let turn_create () =
  {
    phase = Turn_pending;
    round = 0;
    tool_calls_seen = 0;
    last_agent_message = None;
  }

(* Event ordering contract (CONTRACT.md): task_started precedes
   agent_message deltas; exec_approval_request precedes the
   tool output it gates; turn_complete/turn_aborted are
   terminal and exactly one is emitted per turn. *)
let turn_transition state event =
  match (state.phase, event) with
  | Turn_pending, `Task_started -> Ok { state with phase = Turn_streaming }
  | Turn_streaming, `Tool_calls n ->
      Ok
        {
          state with
          phase = Turn_running_tools;
          tool_calls_seen = state.tool_calls_seen + n;
        }
  | Turn_streaming, `Approval_requested ->
      Ok { state with phase = Turn_awaiting_approval }
  | Turn_awaiting_approval, `Approval_resolved ->
      Ok { state with phase = Turn_running_tools }
  | Turn_running_tools, `Tools_finished ->
      Ok
        {
          state with
          phase = Turn_streaming;
          round = state.round + 1;
        }
  | Turn_streaming, `Agent_message text ->
      Ok { state with last_agent_message = Some text }
  | (Turn_streaming | Turn_running_tools), `Complete ->
      Ok { state with phase = Turn_completed }
  | ( Turn_pending | Turn_streaming | Turn_awaiting_approval
    | Turn_running_tools ),
    `Abort ->
      Ok { state with phase = Turn_aborted }
  | (Turn_completed | Turn_aborted), _ -> Error "turn already terminal"
  | Turn_pending, _ -> Error "turn not started"
  | Turn_awaiting_approval, `Complete ->
      Error "cannot complete while awaiting approval"
  | Turn_awaiting_approval, _ -> Error "awaiting approval resolution"
  | Turn_running_tools, `Approval_requested ->
      Error "approval requested outside streaming round"
  | Turn_running_tools, `Tool_calls _ ->
      Error "tool calls arrive per streaming round"
  | Turn_running_tools, `Agent_message _ ->
      Error "agent message outside streaming round"
  | Turn_running_tools, `Approval_resolved ->
      Error "approval resolved without request"
  | Turn_running_tools, `Task_started -> Error "turn already started"
  | Turn_streaming, `Task_started -> Error "turn already started"
  | Turn_streaming, `Tools_finished -> Error "no tools running"
  | Turn_streaming, `Approval_resolved ->
      Error "approval resolved without request"

let turn_is_terminal = function
  | Turn_completed | Turn_aborted -> true
  | Turn_pending | Turn_streaming | Turn_awaiting_approval
  | Turn_running_tools ->
      false

(* Rollout persistence points per turn (upstream rollout
   writer): user message and response items append as they
   arrive; turn_context precedes the first item of a turn;
   event_msg mirrors terminal events. *)
let turn_rollout_points ~ephemeral event =
  if ephemeral then []
  else
    match event with
    | `Task_started -> [ "turn_context" ]
    | `User_message -> [ "response_item:user" ]
    | `Agent_message _ -> [ "response_item:assistant"; "event_msg" ]
    | `Tool_output -> [ "response_item:function_call_output" ]
    | `Complete -> [ "event_msg:turn_complete" ]
    | `Abort -> [ "event_msg:turn_aborted" ]
    | `Tool_calls _ | `Approval_requested | `Approval_resolved
    | `Tools_finished ->
        []

(* ---- Tool dispatch semantics (upstream tools router) ---- *)

type tool_route =
  | Route_parallel (* supports_parallel_tool_calls *)
  | Route_sequential (* stateful: write_stdin, apply_patch *)
  | Route_approval_gated (* exec escalated / MCP writes *)
  | Route_unknown_tool (* upstream error item, turn continues *)

(* Upstream: unknown tool names produce a function_call_output
   error item rather than aborting the turn; parallel calls in
   one round execute concurrently, sequential tools preserve
   call order relative to each other. *)
let tool_route ~known ~supports_parallel ~needs_approval =
  if not known then Route_unknown_tool
  else if needs_approval then Route_approval_gated
  else if supports_parallel then Route_parallel
  else Route_sequential

let unknown_tool_output ~name =
  Printf.sprintf "unsupported call: %s" name

(* ---- Approval decision mapping (hybrid gate + guardian) ---- *)

type approval_outcome =
  | Approved_once
  | Approved_for_session (* exact-key session cache *)
  | Approved_amendment (* persisted prefix_rule amendment *)
  | Approved_by_guardian (* auto-review, no popup *)
  | Denied_by_user
  | Aborted_by_user (* cancel: turn interrupted, not retryable *)
  | Denied_by_guardian (* auto-review denial, /approve retry *)
  | Denied_by_policy (* execpolicy forbidden / granular off *)

(* Codex_permission.reply -> outcome; guardian denial is
   retryable via /approve, policy denial is not. *)
let outcome_of_reply = function
  | Codex_permission.Once -> Approved_once
  | Codex_permission.For_session -> Approved_for_session
  | Codex_permission.Amendment _ -> Approved_amendment
  | Codex_permission.Reject -> Denied_by_user
  | Codex_permission.Abort -> Aborted_by_user

let outcome_retryable = function
  | Denied_by_guardian -> true
  | Approved_once | Approved_for_session | Approved_amendment
  | Approved_by_guardian | Denied_by_user | Aborted_by_user
  | Denied_by_policy ->
      false

let outcome_allows_execution = function
  | Approved_once | Approved_for_session | Approved_amendment
  | Approved_by_guardian -> true
  | Denied_by_user | Aborted_by_user | Denied_by_guardian
  | Denied_by_policy -> false

(* ---- Compaction trigger semantics (upstream auto-compact) ---- *)

(* Remote compaction v2: exactly one compaction item retained,
   retained messages truncated to budget; speculative attempt
   runs before the hard limit.  Thresholds are config-driven;
   this is the decision shape only. *)
type compaction_decision =
  | No_compaction
  | Speculative_compaction
  | Required_compaction

let compaction_decision ~used_tokens ~context_window ~speculative_ratio
    ~hard_ratio =
  if context_window <= 0 then No_compaction
  else
    let ratio = float_of_int used_tokens /. float_of_int context_window in
    if ratio >= hard_ratio then Required_compaction
    else if ratio >= speculative_ratio then Speculative_compaction
    else No_compaction

(* ---- Round 6 wiring order semantics (integrator-owned) ----

   Pure ordering transcription connecting the round-6 track
   semantics into the root engine.  No execution: each stage is
   a decision value the post-transcription wiring consumes in
   exactly this order (upstream core/app-server dispatch order
   at baseline 52baeae). *)

(* App-server request pipeline (T8 typed params): removed
   permission-profile rejection precedes typed deserialization;
   malformed params are -32600 before initialize/experimental
   gates; the experimentalApi method gate beats params
   inspection; field-level inspect_params runs on the
   normalized typed value, in declaration order. *)
type appserver_stage =
  | Reject_removed_permission_profile
  | Typed_params_deserialize
  | Initialize_gate
  | Experimental_method_gate
  | Inspect_params_fields
  | Dispatch_handler

let appserver_pipeline =
  [ Reject_removed_permission_profile; Typed_params_deserialize;
    Initialize_gate; Experimental_method_gate; Inspect_params_fields;
    Dispatch_handler ]

(* Provider selection pipeline (T1/T4 gateway discovery):
   requirements enrollment expansion, then discovery resolution
   reuse only for the identical registered server, explicit
   OAuth wins with zero discovery traffic, IDNA UTS46 host
   validation on the ASCII result, then model_providers merge
   (validate first, custom insert-only). *)
type provider_stage =
  | Gateway_enrollment_expand
  | Discovery_resolution_reuse
  | Explicit_oauth_wins
  | Idna_host_validate
  | Model_providers_validate
  | Model_providers_merge

let provider_pipeline =
  [ Gateway_enrollment_expand; Discovery_resolution_reuse;
    Explicit_oauth_wins; Idna_host_validate;
    Model_providers_validate; Model_providers_merge ]

(* Tool execution pipeline (T5/T6): tree-sitter lowering and
   dangerous-command classification precede the hybrid
   permission popup; approval precedes sandbox spawn; guardian
   transcript recording brackets the review; plugin bundle
   materialization completes before plugin tools register. *)
type tool_stage =
  | Tree_sitter_lower
  | Dangerous_command_classify
  | Permission_popup
  | Guardian_transcript_record
  | Sandbox_spawn
  | Plugin_bundle_materialize
  | Plugin_tools_register

let tool_pipeline =
  [ Tree_sitter_lower; Dangerous_command_classify; Permission_popup;
    Guardian_transcript_record; Sandbox_spawn ]

let plugin_pipeline =
  [ Plugin_bundle_materialize; Plugin_tools_register ]

(* Feedback archive pipeline (T3/T7/T8): consent disclosure
   precedes staging; staging (1 MiB log tail, omission note)
   precedes archive write (report.json, attachments, manifest);
   rollout tar.gz with zstd-typed payloads (T2) is an
   attachment, never the archive itself. *)
type feedback_stage =
  | Consent_disclosure
  | Delivery_staging
  | Archive_write
  | Receipt_cell

let feedback_pipeline =
  [ Consent_disclosure; Delivery_staging; Archive_write; Receipt_cell ]

(* Rollout persistence points gain the typed layer (T2):
   envelope stays lenient for future unknown items; the strict
   typed codec validates at resume/checkpoint boundaries;
   zstd entropy tables back dictionary-compressed segments. *)
type rollout_stage =
  | Envelope_append_lenient
  | Typed_validate_at_boundary
  | Zstd_dictionary_segment

let rollout_pipeline =
  [ Envelope_append_lenient; Typed_validate_at_boundary;
    Zstd_dictionary_segment ]

(* ---- Round 7 pipeline wiring order (integrator) ---- *)

(* Bundle install pipeline (T1/T3/T5): download guard order
   (auth same-origin, scheme whitelist, final-URL scheme
   before status, size caps) precedes signature verification
   (digest compare before key lookup); verification precedes
   tar/gzip unpack planning (T2 checked paths, budget);
   materialization completes before plugin tools register;
   CLI presentation: signature failure is an anyhow chain
   with no partial output. *)
type bundle_stage =
  | Bundle_download_guard
  | Bundle_signature_verify
  | Bundle_archive_unpack_plan
  | Bundle_materialize
  | Bundle_tools_register
  | Bundle_cli_present

let bundle_pipeline =
  [ Bundle_download_guard; Bundle_signature_verify;
    Bundle_archive_unpack_plan; Bundle_materialize;
    Bundle_tools_register; Bundle_cli_present ]

(* Transport wiring pipeline (T4): policy permit and cookie
   injection precede route resolution; proxy TLS/CONNECT
   precedes target TLS; upgrade response cookies are stored
   on accept and reject alike; sqrequest subprocess framing
   (one-shot vs host mode) is chosen before request bytes;
   OAuth POST has no internal retry. *)
type transport_stage =
  | Policy_permit
  | Cookie_inject
  | Route_resolve
  | Proxy_connect
  | Target_tls
  | Upgrade_exchange
  | Cookie_store_response
  | Sqrequest_frame

let transport_pipeline =
  [ Policy_permit; Cookie_inject; Route_resolve; Proxy_connect;
    Target_tls; Upgrade_exchange; Cookie_store_response;
    Sqrequest_frame ]

(* Sandbox spawn pipeline deepening (T6): helper stage
   selection (inner > full-write-direct > outer > legacy);
   bwrap mounts precede seccomp; proxy activation precedes
   seccomp in inner stage, relay prepare follows it, fork
   last; domain decision deny > review-downgrade > allow,
   dial-time gate after approval. *)
type spawn_stage =
  | Helper_stage_select
  | Bwrap_mounts
  | Proxy_activate
  | Seccomp_install
  | Relay_prepare
  | Fork_command
  | Domain_decision
  | Dial_gate

let spawn_pipeline =
  [ Helper_stage_select; Bwrap_mounts; Proxy_activate;
    Seccomp_install; Relay_prepare; Fork_command;
    Domain_decision; Dial_gate ]

(* App-server response pipeline (T8): handler result is
   encoded through the typed response codec (declaration
   order, skip predicates, flatten merge); serialization
   failure replaces the reply with internal_error; client
   decode fills defaults, double-option stays absent;
   error classification: retryable only on overload. *)
type response_stage =
  | Handler_result
  | Typed_response_encode
  | Envelope_wrap
  | Client_decode_defaults
  | Error_classify

let response_pipeline =
  [ Handler_result; Typed_response_encode; Envelope_wrap;
    Client_decode_defaults; Error_classify ]

(* TUI text pipeline (T7): grapheme segmentation (GB1-GB13)
   precedes joining/bidi evaluation; CONTEXTJ never splits
   from its base; visual projection mirrors RTL first
   codepoint keeping cluster tail; cursor walk maps logical
   index to visual column through the same tables. *)
type text_stage =
  | Grapheme_segment
  | Joining_evaluate
  | Bidi_evaluate
  | Width_measure
  | Visual_project
  | Cursor_walk

let text_pipeline =
  [ Grapheme_segment; Joining_evaluate; Bidi_evaluate;
    Width_measure; Visual_project; Cursor_walk ]

(* ---- Round 8 pipeline wiring order (integrator) ---- *)

(* Cloud backend pipeline (T1/T4): delivered bundle fragments
   convert through openapi models (double-option absent/null/
   value preserved, managed_layers dropped) before config
   layering; backend-client URL/header assembly precedes the
   injected transport; accounts/check inventory decides
   workspace routing before settings/messages fetch. *)
type cloud_stage =
  | Cloud_bundle_deliver
  | Cloud_fragment_convert
  | Cloud_config_layer
  | Backend_url_header_assemble
  | Backend_transport_inject
  | Accounts_inventory_route

let cloud_pipeline =
  [ Cloud_bundle_deliver; Cloud_fragment_convert;
    Cloud_config_layer; Backend_url_header_assemble;
    Backend_transport_inject; Accounts_inventory_route ]

(* Live execution pipeline (T3/T4/T6): arg0 helper dispatch
   scrub and role resolution precede dotenv and PATH aliases;
   installer fetch guard checks precede subprocess spawn and
   stderr drain; sqrequest host acquire precedes submit, head
   failure replays once one-shot, post-head never; sandbox
   transform precedes wrapped spawn, helper re-entry last. *)
type live_stage =
  | Arg0_scrub_resolve
  | Dotenv_path_alias
  | Installer_fetch_guard
  | Subprocess_spawn_drain
  | Host_acquire_submit
  | Head_replay_decision
  | Sandbox_transform_spawn
  | Helper_reentry

let live_pipeline =
  [ Arg0_scrub_resolve; Dotenv_path_alias;
    Installer_fetch_guard; Subprocess_spawn_drain;
    Host_acquire_submit; Head_replay_decision;
    Sandbox_transform_spawn; Helper_reentry ]

(* Generated schema pipeline (T2/T8): TS schema types are the
   single transcription, Python synthetic classes and SDK
   aliases reference them; optional (absent) stays distinct
   from nullable (null) through field/variant mapping tables;
   test-client harness plans consume typed wrappers, never
   re-derive wire shapes. *)
type schema_stage =
  | Ts_schema_transcribe
  | Python_synthetic_reference
  | Sdk_alias_reference
  | Mapping_table_emit
  | Test_client_consume

let schema_pipeline =
  [ Ts_schema_transcribe; Python_synthetic_reference;
    Sdk_alias_reference; Mapping_table_emit;
    Test_client_consume ]

(* Text pipeline deepening (T5/T7): tree-sitter LR stepping
   (shift/reduce/fork) precedes node-types projection; UAX #9
   paragraph resolution (P/X/W/N/I/L) precedes visual reorder;
   emoji RGI longest-prefix scan precedes width fallback to
   component sum for non-RGI ZWJ. *)
type text8_stage =
  | Lr_step
  | Node_types_project
  | Bidi_paragraph_resolve
  | Bidi_visual_reorder
  | Emoji_rgi_scan
  | Width_fallback

let text8_pipeline =
  [ Lr_step; Node_types_project; Bidi_paragraph_resolve;
    Bidi_visual_reorder; Emoji_rgi_scan; Width_fallback ]

(* ---- Round 10 pipeline wiring order (integrator) ---- *)
(* Body-stage reachability: each track's round-10 body module is
   consumed behind its injected-effect boundary in upstream order:
   config transport/schema body -> protocol precomputed/record
   codec/pydantic wording -> cli live primitives -> provider
   longtail/compress/ct -> tools host wiring -> sandbox platform
   exec -> tui url/frame/emoji/bidi conventions -> appserver exec
   body.  No execution this round (hard rule). *)
type body10_stage =
  | Config_body
  | Protocol_payload_codec
  | Cli_live_primitives
  | Provider_longtail
  | Tools_host_wiring
  | Sandbox_platform_exec
  | Tui_surface_conventions
  | Appserver_exec_body

let body10_pipeline =
  [ Config_body; Protocol_payload_codec; Cli_live_primitives;
    Provider_longtail; Tools_host_wiring; Sandbox_platform_exec;
    Tui_surface_conventions; Appserver_exec_body ]
