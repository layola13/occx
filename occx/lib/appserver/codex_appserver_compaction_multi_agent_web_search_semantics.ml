(* Completeness deepening round 46 (appserver line, dispatch
   round 45): executable decision core for the compaction /
   multi-agent developer-instruction / web-search census entries:
   compaction.rs (prediction forks and context failures, analytics
   error windows, auto/manual compaction items, compact-start id
   rejection), multi_agent_v2_developer_instructions.rs (spawn
   precedence matrix, compacted full-history fork prefix, cold
   resume authority) and web_search.rs (search-MCP selection and
   direct-call policy, standalone/literature round trip, permission
   changes applying on the next turn) (openai/codex 52baeae).  Pure
   decisions, gates, counts and wire shapes are transcribed; live
   model turns, compaction execution, subagent sessions, search
   endpoints and rollout persistence stay behind these decisions.
   Overlap registered only: ococ has no app-server compaction,
   multi-agent developer-instruction or standalone web-search
   dispatch; no ococ code linked.  Production deviation fixed this
   round: thread/compact/start looked the raw threadId up in the
   store, so a malformed id reported "thread not found"; upstream
   load_thread parses first and reports invalid_request
   "invalid thread id: ..." (-32600) before any lookup. *)

let transcribed_modules =
  [
    ("app-server/tests/suite/v2/compaction.rs", 757);
    ( "app-server/tests/suite/v2/multi_agent_v2_developer_instructions.rs",
      1035 );
    ("app-server/tests/suite/v2/web_search.rs", 871);
  ]

(* ---------- compaction: prediction forks ---------- *)

type history_mode = Legacy | Paginated

let history_mode_wire = function Legacy -> "legacy" | Paginated -> "paginated"

let compact_prompt = "Summarize the conversation."
let prediction_auto_compact_limit = 200_000
let prediction_seed_tokens = 70_000
let prediction_over_limit_tokens = 330_000
let prediction_summary_tokens = 200
let prediction_after_tokens = 120

(* Prediction fork params: experimental_prediction_mode + ephemeral
   + exclude_turns, in both history modes. *)
let prediction_fork_ephemeral = true
let prediction_fork_exclude_turns = true

(* Request counts after each Continue turn: child, child, parent,
   parent.  The parent compacts pre-turn at 0% post-turn threshold
   (5 requests by its first Continue) and post-turn at 95% (6);
   either way the parent's second Continue is request 7.  The child
   never compacts at either threshold in either history mode. *)
let prediction_request_counts ~post_turn_percent =
  [ 3; 4; (if post_turn_percent > 0 then 6 else 5); 7 ]

let prediction_child_auto_compacts ~post_turn_percent:_ = false
let prediction_parent_auto_compacts = true

(* The child's first request and the parent's post-compaction
   request agree on input/instructions/tools once ids and metadata
   are stripped: same skill and tool inputs survive the fork. *)
let prediction_comparable_requests = (1, 4)
let prediction_skill_line_prefix = "- cache-test: (file: "
let prediction_retained_context = "Remember the original context."
let prediction_compact_request_index = 5
let prediction_after_request_text = "Compacted parent context."
let prediction_turn_status = "completed"

(* ---------- compaction: prediction context failure ---------- *)

type prediction_failure = Context_limit | Context_reset

(* Context limit: the prediction turn fails with
   ContextWindowExceeded after exactly the seed + prediction
   requests, history preserved (last user text is the prediction
   prompt).  Context reset: the model-requested new_context call is
   rejected in-band, a third request carries the refusal plus the
   original seed, and the turn completes.  Neither compacts. *)
let prediction_failure_compacts = function
  | Context_limit | Context_reset -> false

let prediction_failure_turn_status = function
  | Context_limit -> "failed"
  | Context_reset -> "completed"

let prediction_failure_requests = function
  | Context_limit -> 2
  | Context_reset -> 3

let prediction_failure_error_info = function
  | Context_limit -> Some "contextWindowExceeded"
  | Context_reset -> None

let prediction_reset_refusal = "Context resets are disabled for this thread."
let prediction_reset_preserves_seed = true
let prediction_limit_last_user_text = "Predict"
let prediction_limit_error_code = "context_length_exceeded"
let prediction_limit_error_message = "Context limit exceeded"
let prediction_reset_tool = "new_context"

(* ---------- compaction: analytics error window ---------- *)

type compaction_route = Local | Remote

let compaction_implementation = function
  | Local -> "responses"
  | Remote -> "responses_compaction_v2"

(* A failed standalone compaction reports phase standalone_turn /
   status failed; the usage-limit window reaches analytics only on
   a 429 (usage_limit_reached), never on another error kind, and a
   missing window stays missing. *)
let compaction_analytics ~route ~window ~status =
  let error_kind =
    if status = 429 then "usage_limit_reached" else "invalid_request"
  in
  let reported_window = if status = 429 then window else None in
  ( compaction_implementation route,
    "standalone_turn",
    "failed",
    error_kind,
    reported_window )

let compaction_analytics_event_type = "codex_compaction_event"
let compaction_error_message = "request failed"

(* ---------- compaction: auto compaction items ---------- *)

(* Three turns over a 200k limit: started and completed
   contextCompaction items share one id on the thread, four model
   requests total, the compaction request (index 2) posts to
   /v1/responses.  Local carries the compact prompt and no
   compaction_trigger input; streamed remote carries exactly one
   trigger and the next request replays the encrypted summary. *)
let auto_compaction_requests = 4
let auto_compaction_request_index = 2
let auto_compaction_request_path = "/v1/responses"
let auto_compaction_started_completed_same_id = true
let auto_compaction_item_type = "contextCompaction"

let auto_compaction_trigger_inputs = function Local -> 0 | Remote -> 1

let auto_compaction_local_prompt = compact_prompt
let auto_compaction_remote_encrypted = "ENCRYPTED_COMPACTION_SUMMARY"
let auto_compaction_token_sequence = [ 70_000; 330_000; 200; 120 ]

(* ---------- compaction: manual compact start ---------- *)

(* thread/compact/start returns the empty response, then started /
   rawResponse/completed / completed / turn-completed for one
   compaction turn.  Raw usage metadata round-trips verbatim
   (amount plus the full usage object as metadata). *)
let manual_compact_response_empty = true
let manual_compact_summary = "MANUAL_COMPACT_SUMMARY"
let manual_compact_raw_response_id = "r1"
let manual_compact_usage_amount = "0.125"
let manual_compact_total_tokens = 200
let manual_compact_started_completed_same_id = true

(* The compaction checkpoint restores the updated cwd and runtime
   workspace roots on resume even though neither the follow-up turn
   nor resume resends settings and startup metadata lacks the extra
   root. *)
let manual_compact_resume_restores_cwd = true
let manual_compact_resume_restores_roots = true
let manual_compact_root_count = 2

(* Id rejection: parse before lookup, both invalid_request -32600;
   malformed says "invalid thread id", a well-formed unknown uuid
   says "thread not found". *)
let compact_start_error_code = -32600

let compact_start_id_error ~well_formed ~known =
  if not well_formed then Some "invalid thread id"
  else if not known then Some "thread not found"
  else None

let compact_start_unknown_id = "67e55044-10b1-426f-9247-bb680e5fe0c8"
let compact_start_malformed_id = "not-a-thread-id"

(* ---------- multi-agent developer instructions: spawn ---------- *)

let parent_instructions = "parent-only developer instructions"
let child_instructions = "child-only developer instructions"
let role_instructions = "configured role developer instructions"
let spawn_namespace = "collaboration"
let spawn_tool = "spawn_agent"

type spawn_case =
  | No_history
  | Full_history
  | Configured_role_without_instructions
  | Unset_override
  | Blank_override
  | Parent_has_no_instructions
  | Explicit_configured_role
  | Full_history_configured_role
  | Implicit_configured_default
  | Full_fork_skips_default_role

let spawn_cases =
  [
    No_history;
    Full_history;
    Configured_role_without_instructions;
    Unset_override;
    Blank_override;
    Parent_has_no_instructions;
    Explicit_configured_role;
    Full_history_configured_role;
    Implicit_configured_default;
    Full_fork_skips_default_role;
  ]

let spawn_fork_turns = function
  | No_history | Explicit_configured_role | Implicit_configured_default ->
      Some "none"
  | Full_history | Configured_role_without_instructions | Unset_override
  | Blank_override | Parent_has_no_instructions
  | Full_history_configured_role | Full_fork_skips_default_role ->
      None

let spawn_agent_type = function
  | Configured_role_without_instructions | Explicit_configured_role
  | Full_history_configured_role ->
      Some "custom"
  | No_history | Full_history | Unset_override | Blank_override
  | Parent_has_no_instructions | Implicit_configured_default
  | Full_fork_skips_default_role ->
      None

(* The configured subagent_developer_instructions override as
   written; the full-history value is padded and trims to the child
   instructions, the blank value suppresses instructions entirely. *)
let spawn_configured_override = function
  | Unset_override | Full_history_configured_role
  | Configured_role_without_instructions ->
      None
  | Blank_override -> Some "   "
  | Full_history -> Some "  child-only developer instructions  "
  | No_history | Parent_has_no_instructions | Explicit_configured_role
  | Implicit_configured_default | Full_fork_skips_default_role ->
      Some child_instructions

let spawn_parent_instructions = function
  | Parent_has_no_instructions -> None
  | _ -> Some parent_instructions

let spawn_configured_roles = function
  | Configured_role_without_instructions | Explicit_configured_role
  | Full_history_configured_role | Implicit_configured_default
  | Full_fork_skips_default_role ->
      true
  | No_history | Full_history | Unset_override | Blank_override
  | Parent_has_no_instructions ->
      false

let spawn_role_has_instructions = function
  | Explicit_configured_role | Full_history_configured_role
  | Implicit_configured_default | Full_fork_skips_default_role ->
      true
  | No_history | Full_history | Configured_role_without_instructions
  | Unset_override | Blank_override | Parent_has_no_instructions ->
      false

(* Effective appended instructions: role beats override, unset
   override and instruction-less role fall back to the parent,
   blank override yields none, a full fork skips the default role
   and keeps the override. *)
let spawn_expected = function
  | Unset_override | Configured_role_without_instructions ->
      Some parent_instructions
  | Blank_override -> None
  | Explicit_configured_role | Full_history_configured_role
  | Implicit_configured_default ->
      Some role_instructions
  | No_history | Full_history | Parent_has_no_instructions
  | Full_fork_skips_default_role ->
      Some child_instructions

(* Developer instruction texts the child model sees, in order:
   full forks retain the parent's instructions first, then the
   appended effective instructions (except unset override, which
   appends nothing beyond the retained parent text).  No empty
   developer fragment ever reaches the model, and the parent's own
   instructions never change. *)
let spawn_child_instruction_texts case =
  let retained =
    match (spawn_fork_turns case, spawn_parent_instructions case) with
    | None, Some parent -> [ parent ]
    | _ -> []
  in
  let appended =
    match (case, spawn_expected case) with
    | Unset_override, _ -> []
    | _, Some instructions -> [ instructions ]
    | _, None -> []
  in
  retained @ appended

let spawn_empty_fragment_reaches_model = false
let spawn_parent_instructions_unchanged = true

(* Only the full-history configured-role child switches model
   (gpt-5.5), inherits the parent prompt, and keeps a model_switch
   developer fragment; every other child stays on gpt-5.4. *)
let spawn_child_model = function
  | Full_history_configured_role -> "gpt-5.5"
  | _ -> "gpt-5.4"

let spawn_child_inherits_parent_prompt = function
  | Full_history_configured_role -> true
  | _ -> false

let spawn_child_model_switch_fragment = function
  | Full_history_configured_role -> true
  | _ -> false

(* ---------- multi-agent: compacted full-history fork ---------- *)

type compacted_fork_case = Preserved | Filtered

(* Mid-turn compaction (3 requests) retains the parent instructions
   in replacement history; the parent keeps them after compaction
   and the full-history child inherits the compacted summary.
   preserve_fork_prefix defaults on: child sees parent then child
   instructions; explicitly off (filtered): child only. *)
let compacted_fork_requests = 3
let compacted_fork_summary = "preserved compacted parent summary"
let compacted_fork_compact_prompt = "summarize the compacted parent"
let compacted_fork_parent_retained_after = true
let compacted_fork_child_inherits_summary = true

let compacted_fork_preserve_prefix = function
  | Preserved -> true
  | Filtered -> false

let compacted_fork_child_instructions = function
  | Preserved -> [ parent_instructions; child_instructions ]
  | Filtered -> [ child_instructions ]

(* ---------- multi-agent: cold resume ---------- *)

type cold_resume_case =
  | Inherits_parent
  | Reapplies_configured
  | Reapplies_updated_role_paginated
  | Reapplies_implicit_default

let cold_resume_cases =
  [
    Inherits_parent;
    Reapplies_configured;
    Reapplies_updated_role_paginated;
    Reapplies_implicit_default;
  ]

let cold_resume_configured_override = function
  | Inherits_parent -> None
  | Reapplies_configured | Reapplies_updated_role_paginated
  | Reapplies_implicit_default ->
      Some child_instructions

let cold_resume_agent_type = function
  | Inherits_parent | Reapplies_configured -> None
  | Reapplies_updated_role_paginated -> Some "custom"
  | Reapplies_implicit_default -> Some "default"

let cold_resume_expected_instructions = function
  | Inherits_parent -> parent_instructions
  | Reapplies_configured -> child_instructions
  | Reapplies_updated_role_paginated | Reapplies_implicit_default ->
      role_instructions

let cold_resume_history_mode = function
  | Reapplies_updated_role_paginated -> Paginated
  | Inherits_parent | Reapplies_configured | Reapplies_implicit_default ->
      Legacy

(* Initial worker: exactly the expected instructions, low reasoning
   effort, no shell tool when a role disables it (parent keeps
   shell), baseline resume idle / cannot accept direct input /
   agent role as spawned / mock_provider / read-only / low. *)
let cold_resume_initial_effort = "low"
let cold_resume_baseline_status = "idle"
let cold_resume_baseline_can_accept_direct_input = Some false
let cold_resume_baseline_provider = "mock_provider"
let cold_resume_baseline_sandbox = "readOnly"
let cold_resume_baseline_effort = "low"

let cold_resume_worker_has_shell case =
  cold_resume_agent_type case = None

let cold_resume_parent_has_shell = true

(* Warm reattach ignores caller-supplied provider/sandbox/config/
   developer_instructions entirely: the response equals the
   baseline.  Unsubscribe reports unsubscribed yet the child stays
   loaded. *)
let cold_resume_direct_instructions =
  "direct resume must not replace worker instructions"

let cold_resume_reattached_equals_baseline = true
let cold_resume_unsubscribe_status = "unsubscribed"
let cold_resume_child_stays_loaded_after_unsubscribe = true

(* Cold direct resume (by id or by path) before the parent loads is
   rejected -32600 with the owner-mediated wording; thread/read
   still inspects the stored child (notLoaded, role, turns kept).
   Resuming the parent (high effort) loads the parent only. *)
let cold_resume_error_code = -32600

let cold_resume_error =
  "cannot resume an unloaded multi-agent v2 sub-agent through its \
   parent; resume the parent first, or use thread/read to inspect it"

let cold_resume_stored_status = "notLoaded"
let cold_resume_stored_turns_kept = true
let cold_resume_parent_effort = "high"
let cold_resume_parent_loaded_child_not = true

(* Owner-mediated resume restores authority exactly (id, parent,
   source, status, direct-input, provider, sandbox, approval
   policy/reviewer, permission profile) even after the role file is
   rewritten to high effort / danger-full-access / a redirect
   provider: effort follows the updated role (high) only when a
   role exists, shell stays off, instructions are reapplied, and
   no request reaches the redirect server.  Stale display metadata
   naming another parent does not choose the controlling parent;
   the checkpoint's canonical source does. *)
let cold_resume_authority_equals_baseline = true

let cold_resume_resumed_effort case =
  if cold_resume_agent_type case <> None then "high" else "low"

let cold_resume_redirect_requests = 0
let cold_resume_stale_parent_metadata_ignored = true

(* Paginated only: resume returns empty turns, child token usage
   replays after the response (saved turn id, 150 total), and a
   warm metadata-only resume replays nothing. *)
let cold_resume_usage_replay_tokens = 150

let cold_resume_usage_replays case =
  cold_resume_history_mode case = Paginated

let cold_resume_warm_replays_usage = false
let cold_resume_usage_after_response = true

(* ---------- web search: search-MCP selection ---------- *)

let web_run_tool = "search_service.web_run"
let web_run_server = "codex_apps"

(* Custom provider + standalone feature off: use_search_mcp falls
   back to hosted search; the direct web_run call is denied as
   "selected native" and the model request carries the hosted
   web_search tool. *)
let search_mcp_custom_fallback = "hosted"
let search_mcp_custom_denial = "selected native"
let search_mcp_custom_hosted_tool_present = true

(* Selection applies at runtime launch: a started thread and a
   cold-resumed thread select MCP ("executing model step" denial),
   a warm resume cannot switch back to native, and a fork with
   search context_size high reports "selected native". *)
type search_selection_surface = Start | Cold_resume | Warm_resume | Fork

let search_selection_denial = function
  | Start | Cold_resume | Warm_resume -> "executing model step"
  | Fork -> "selected native"

let search_warm_resume_can_switch_to_native = false
let search_fork_context_size = "high"

(* ---------- web search: direct-call policy ---------- *)

type direct_search_policy = Native_choice | Managed_disabled

(* Direct search_service.web_run calls obey ordinary policy however
   routed (renamed tool or _codex_apps resource_uri metadata):
   native choice denies "selected native", managed
   allowed_web_search_modes=["disabled"] denies "disabled by
   admin"; zero apps calls are recorded.  A legal_search call
   routed by its own resource_uri succeeds once and preserves
   caller metadata. *)
let direct_search_denial = function
  | Native_choice -> "selected native"
  | Managed_disabled -> "disabled by admin"

let direct_search_routed_names =
  [ "search_service__service2.web_run"; "search_service.legal_search" ]

let direct_search_connector = "connector_openai_search_service"
let direct_search_recorded_calls_after_denials = 0
let direct_search_legal_calls = 1
let direct_search_legal_marker = "preserved"

(* ---------- web search: standalone round trip ---------- *)

type search_provider = Chatgpt | Custom_responses

let search_path = function
  | Chatgpt -> "/api/codex/alpha/search"
  | Custom_responses -> "/v1/alpha/search"

(* Literature search is an opted-in turn model capability: the
   paper model sends literature_search_query (recency/domains) and
   the web.run schema exposes that property only then. *)
let search_model ~literature = if literature then "paper-model" else "mock-model"

let search_query ~literature =
  if literature then "plasma biomarkers" else "standalone web search"

let search_command_key ~literature =
  if literature then "literature_search_query" else "search_query"

let search_literature_recency = 30
let search_literature_domain = "pubmed.ncbi.nlm.nih.gov"
let search_click_description = "Open links from previously opened pages."
let search_call_id = "web-run-1"
let search_model_requests = 2
let search_hosted_tool_present = false

(* Search request: provider authorization (redacted in fixtures),
   no actor authorization for custom responses, originator is the
   thread service name, no result_fields projection, allowed
   callers ["direct"], external access indexed only when the
   indexed default is on (ChatGPT) else false, last input is the
   user message, and turn metadata carries the search-context
   model id. *)
let search_authorization = "Bearer <redacted>"

let search_actor_authorization = function
  | Chatgpt -> Some "present"
  | Custom_responses -> None

let search_originator = "chatgpt_cca"
let search_result_fields_present = false
let search_allowed_callers = [ "direct" ]

let search_indexed_by_default = function
  | Chatgpt -> true
  | Custom_responses -> false

let search_external_web_access provider =
  if search_indexed_by_default provider then "indexed" else "false"

let search_last_input_text = "Search the web"
let search_context_model_id = "model-id-from-search-context"
let search_output_text = "Search result"

(* Items: started webSearch has empty query and no action/results;
   completed carries the query, a search action, and results with
   future fields preserved; exactly that completed item persists
   across reload. *)
let search_started_query = ""
let search_started_action = None
let search_started_results = None
let search_completed_action_type = "search"
let search_result_ref_id = "turn0search0"
let search_result_url = "https://example.com/search-result"
let search_result_title = "Search Result"
let search_result_snippet = "A result snippet"
let search_result_future_field_preserved = true
let search_persisted_items = 1

(* ---------- web search: permissions next turn ---------- *)

type search_permission_case =
  | Explicit_cached
  | Implicit_indexed
  | Explicit_indexed
  | Implicit_indexed_without_live

let search_permission_cases =
  [
    Explicit_cached;
    Implicit_indexed;
    Explicit_indexed;
    Implicit_indexed_without_live;
  ]

(* external_web_access across before-update / after-update (same
   turn, settings already dangerFullAccess) / next turn: the new
   permissions apply only on the next turn, and managed modes
   without live cap the next turn at indexed. *)
let search_permission_access = function
  | Explicit_cached -> [ "false"; "false"; "true" ]
  | Implicit_indexed -> [ "indexed"; "indexed"; "true" ]
  | Explicit_indexed -> [ "indexed"; "indexed"; "indexed" ]
  | Implicit_indexed_without_live -> [ "indexed"; "indexed"; "indexed" ]

let search_permission_calls = 3
let search_permission_mid_turn_sandbox = "dangerFullAccess"
let search_permission_applies_mid_turn = false
let search_permission_query = "weather"
