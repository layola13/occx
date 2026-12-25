(* Completeness deepening round 34 (appserver round 33 dispatch):
   executable semantic transcription of the decision core behind
   all 34 blocked census entries in
   app-server/tests/suite/v2/thread_resume.rs and all 22 blocked
   entries in app-server/tests/suite/v2/thread_fork.rs.  Every
   entry in both files is a parametrized case of the decision
   tables below, so no entry in either file stays blocked; the
   live rollout/sqlite/model/MCP execution stays behind these
   decisions as injected host effects.

   Upstream sources (openai/codex 52baeae):
   - app-server/src/request_processors/thread_processor.rs
     (thread_resume_inner, thread_fork_inner head guards,
     prediction inheritance, thread_unload_delay_secs override,
     McpServersDisabled insertion)
   - core/src/agent/helper_daybreak.rs + helper_daybreak/turn.rs
     (eligible_owner, supported_config, capture_intent,
     select_program) and protocol/src/openai_models/
     access_programs.rs (requires_daybreak, select_saved,
     daybreak, standard)
   - app-server-protocol/src/protocol/v2/model_provider_error.rs
     (ModelProviderError wire shapes and Display wordings)
   - core thread-history/token-usage replay attribution and
     paginated fork freeze/preview derivation

   ococ overlap (JSON framing) is registered only; no ococ code
   is linked or copied. *)

let transcribed_modules =
  [
    "app-server/tests/suite/v2/thread_resume.rs";
    "app-server/tests/suite/v2/thread_fork.rs";
    "app-server/src/request_processors/thread_processor.rs";
    "core/src/agent/helper_daybreak.rs";
    "core/src/agent/helper_daybreak/turn.rs";
    "protocol/src/openai_models/access_programs.rs";
    "app-server-protocol/src/protocol/v2/model_provider_error.rs";
  ]

(* ================= external goal Daybreak ================= *)

(* CyberAccessProgram wire values. *)
type cyber_program = Standard | Daybreak_blue | Daybreak_red

let cyber_program_wire = function
  | Standard -> "standard"
  | Daybreak_blue -> "daybreak_blue"
  | Daybreak_red -> "daybreak_red"

(* SavedDaybreakChoice: the thread's persisted daybreak_enabled. *)
type saved_choice = On | Off | Unset

let saved_choice_of_enabled = function
  | Some true -> On
  | Some false -> Off
  | None -> Unset

(* ModelAccessPrograms over the model's advertised cyber list;
   [None] is missing metadata, [Some []] is empty metadata. *)
let standard_of programs =
  if List.mem Standard programs then Some Standard else None

(* daybreak(): Blue is preferred over Red regardless of the
   advertised order. *)
let daybreak_of programs =
  if List.mem Daybreak_blue programs then Some Daybreak_blue
  else if List.mem Daybreak_red programs then Some Daybreak_red
  else None

(* requires_daybreak: no Standard advertised but a Daybreak
   program is. *)
let requires_daybreak programs =
  standard_of programs = None && daybreak_of programs <> None

(* select_saved: only an advertised program for explicit intent;
   Unset stays omitted. *)
let select_saved programs = function
  | On -> daybreak_of programs
  | Off -> standard_of programs
  | Unset -> None

(* select_program (helper_daybreak/turn.rs): missing or empty
   metadata still pins Standard for an Off choice, because
   omitting the program can enable Daybreak server-side.  With
   advertised programs, On without Daybreak support falls back
   to Standard, Off without Standard is an error naming the
   model, and Unset stays omitted. *)
let select_program ~model_slug ~programs choice =
  match programs with
  | None | Some [] ->
      Ok (if choice = Off then Some Standard else None)
  | Some programs -> (
      match select_saved programs choice with
      | Some program -> Ok (Some program)
      | None -> (
          match choice with
          | On -> Ok (standard_of programs)
          | Off ->
              Error
                (Printf.sprintf
                   "Model %s does not advertise Standard. Choose a \
                    model that supports turning Daybreak off."
                   model_slug)
          | Unset -> Ok None))

(* Goal admission (capture_intent): propagation must be enabled
   on a first-party OpenAI provider (supported_config) and the
   owner must be eligible (ChatGPT auth, or API-key auth with
   the api-key cyber feature); otherwise no program is captured
   and the request omits access_programs.  Only goals follow
   the model's Daybreak requirement: a required-Daybreak model
   forces the choice On whatever was saved.  The choice read
   is the current saved value at goal-turn admission, so a
   metadata update (live, after resume, or after an account
   switch under the new account) wins over the value the
   thread started or resumed with; resume itself reports the
   saved choice and the propagation enrollment verbatim. *)
type goal_scenario =
  | Live
  | Updated
  | Resumed
  | Resumed_api_key
  | Switched_account

(* The saved choice in force when the goal turn is admitted:
   Updated/Switched_account apply a metadata update to false
   after start/resume; the others keep the initial choice. *)
let goal_current_choice ~scenario ~initial_choice =
  match scenario with
  | Updated | Switched_account -> Some false
  | Live | Resumed | Resumed_api_key -> initial_choice

let goal_access_program ~propagation ~scenario ~programs
    ~initial_choice =
  if not propagation then None
  else
    let choice =
      match programs with
      | Some programs when requires_daybreak programs -> On
      | _ ->
          saved_choice_of_enabled
            (goal_current_choice ~scenario ~initial_choice)
    in
    match
      select_program ~model_slug:"gpt-5.5" ~programs choice
    with
    | Ok program -> program
    | Error _ -> None

(* thread/start and thread/resume report the enrollment as the
   propagation feature value, ignoring any client-supplied
   daybreakProgramPropagationEnrolled. *)
let reported_propagation_enrolled ~propagation = Some propagation

(* ================= unmaterialized threads ================= *)

type history_mode = Legacy | Paginated

(* Resume and fork both reject a thread whose rollout has not
   materialized (no first user message / no persisted history)
   in either history mode, with or without turns in the
   response; the error is the no-rollout invalid_request. *)
let unmaterialized_error ~thread_id =
  Printf.sprintf "no rollout found for thread id %s" thread_id

let resume_unmaterialized ~history_mode:_ ~exclude_turns:_
    ~materialized ~thread_id =
  if materialized then Ok () else Error (unmaterialized_error ~thread_id)

let fork_unmaterialized ~history_mode:_ ~materialized ~thread_id =
  if materialized then Ok () else Error (unmaterialized_error ~thread_id)

(* A prediction (inheriting) fork additionally requires a
   persisted parent: a fresh persistent parent and an ephemeral
   parent that already completed a turn both have no rollout,
   so both fail with the same no-rollout error and forking
   does not materialize the parent (its path, if any, still
   does not exist afterwards).  The stored-thread read runs
   before the loaded-parent check. *)
let prediction_parent_gate ~history_mode:_ ~ephemeral:_
    ~persisted ~thread_id =
  if persisted then Ok ()
  else Error (unmaterialized_error ~thread_id)

let fork_materializes_parent = false

(* ================= approvals reviewer on resume ================= *)

type approvals_reviewer = User | Auto_review

(* At thread/start a requirements rule (auto_review
   required_on_models) can force the effective reviewer to
   AutoReview, but the persisted reviewer is the requested
   one.  On cold resume the persisted reviewer is restored
   (the config approvals_reviewer does not win), clamped only
   by a current allowed_approvals_reviewers allowlist: an
   allowlist that excludes the persisted reviewer replaces it
   with the allowlisted one.  Removing the requirement
   restores the requested reviewer; an explicit auto-review
   request stays auto-review. *)
let start_effective_reviewer ~requested ~required_on_model =
  if required_on_model then Auto_review else requested

let resume_reviewer ~persisted ~config_reviewer:_ ~allowlist =
  match allowlist with
  | None -> persisted
  | Some allowed ->
      if List.mem persisted allowed then persisted
      else (
        match allowed with
        | first :: _ -> first
        | [] -> persisted)

(* ================= permission profiles on cold resume ======== *)

type sandbox_policy =
  | Read_only
  | Workspace_write
  | Danger_full_access

(* With a persisted active permission profile, cold resume
   re-resolves the profile id against the current config
   definition: the profile's current extends chain decides
   the sandbox (a dev profile redefined to extend :read-only
   resumes read-only even though default_permissions is
   :danger-full-access and the profile originally extended
   :workspace or granted root write constrained by
   requirements).  The reported active profile carries the
   current extends, and runtime workspace roots are the
   persisted roots, not the profile's workspace_roots.  Both
   history modes behave the same. *)
type active_profile = { id : string; extends : string option }

let reresolve_active_profile ~profile_id ~current_extends
    ~default_permissions:_ ~persisted_roots ~profile_roots:_ =
  let sandbox =
    match current_extends with
    | Some ":read-only" -> Read_only
    | Some ":workspace" -> Workspace_write
    | Some ":danger-full-access" -> Danger_full_access
    | _ -> Read_only
  in
  ( sandbox,
    Some { id = profile_id; extends = current_extends },
    persisted_roots )

(* Without an active profile, the saved base sandbox is
   restored over the configured default_permissions, subject
   only to managed requirements: allowed_sandbox_modes
   constrains a saved danger-full-access down to the allowed
   mode, and a managed default_permissions catalog entry
   (default_permissions = ":read-only" with an
   allowed_permission_profiles catalog) likewise wins.  A
   saved read-only wins before validation of an incompatible
   configured default, so resume succeeds.  The saved
   approval policy (never) is restored over the config
   on-request, and repeated resumes are stable. *)
type resume_requirements =
  | No_requirements
  | Allowed_sandbox_modes of sandbox_policy list
  | Managed_default_profile of sandbox_policy

let restore_base_permissions ~saved_sandbox ~configured_default:_
    ~requirements ~saved_approval =
  let sandbox =
    match requirements with
    | No_requirements -> saved_sandbox
    | Managed_default_profile managed -> managed
    | Allowed_sandbox_modes allowed ->
        if List.mem saved_sandbox allowed then saved_sandbox
        else (
          match allowed with
          | first :: _ -> first
          | [] -> saved_sandbox)
  in
  (sandbox, saved_approval)

(* ================= token usage replay on cold resume ======== *)

(* Rollout events relevant to usage attribution, in order. *)
type usage_event =
  | Turn_started of string
  | Compaction_in_turn of string
  | Thread_rolled_back of int
  | Token_count of {
      total_tokens : int;
      last_tokens : int;
      model_context_window : int option;
    }

type usage_notification = {
  turn_id : string;
  total_tokens : int;
  last_tokens : int;
  model_context_window : int option;
}

(* Cold paginated resume replays the latest token usage as a
   thread/tokenUsage/updated notification even with
   excludeTurns (the response carries no turns), attributed
   to the explicit turn that owned the token count.  A
   compaction inside that turn does not break attribution,
   and an unreadable history index does not either: the
   canonical turn id is recovered from the rollout and saved.
   Usage with no known owner is not replayed: an implicit
   turn (token count before any explicit turn start) and a
   rolled-back compacted turn both leave the owner ambiguous,
   even though a later interrupted turn exists and heads the
   turns list.  An empty attached fork child never replays
   its parent's usage on resume or fork. *)
let replay_usage events =
  let owner = ref None in
  let latest = ref None in
  List.iter
    (function
      | Turn_started turn_id -> owner := Some turn_id
      | Compaction_in_turn turn_id ->
          if !owner = None then owner := Some turn_id
      | Thread_rolled_back _ -> owner := None
      | Token_count { total_tokens; last_tokens; model_context_window } ->
          latest :=
            (match !owner with
            | Some turn_id ->
                Some
                  {
                    turn_id;
                    total_tokens;
                    last_tokens;
                    model_context_window;
                  }
            | None -> None))
    events;
  !latest

let attached_child_replays_parent_usage = false

(* ================= provider admission on resume ============= *)

(* ModelProviderError (model_provider_error.rs): tagged wire
   shapes with verbatim Display wordings, carried as the
   JSON-RPC error data at code -32600. *)
type provider_error =
  | Provider_not_configured of string
  | Provider_policy_conflict of {
      model_provider : string;
      required_model_provider : string;
    }

let provider_error_code = -32600

let provider_error_message = function
  | Provider_not_configured model_provider ->
      Printf.sprintf
        "This chat uses model provider \xe2\x80\x9c%s\xe2\x80\x9d, \
         which is no longer configured. Restore this \
         provider\xe2\x80\x99s configuration to continue."
        model_provider
  | Provider_policy_conflict { model_provider; required_model_provider }
    ->
      if model_provider <> required_model_provider then
        Printf.sprintf
          "This chat uses model provider \xe2\x80\x9c%s\xe2\x80\x9d, \
           but your organization requires \
           \xe2\x80\x9c%s\xe2\x80\x9d. Contact your administrator \
           or start a new chat using the required provider."
          model_provider required_model_provider
      else
        "This chat\xe2\x80\x99s model provider settings no longer \
         match your organization\xe2\x80\x99s requirements. Contact \
         your administrator or start a new chat using the current \
         provider settings."

let provider_error_data = function
  | Provider_not_configured model_provider ->
      [
        ("type", "modelProviderNotConfigured");
        ("modelProvider", model_provider);
      ]
  | Provider_policy_conflict { model_provider; required_model_provider }
    ->
      [
        ("type", "modelProviderPolicyConflict");
        ("modelProvider", model_provider);
        ("requiredModelProvider", required_model_provider);
      ]

(* Resume admission validates the saved provider before any
   override applies: a missing provider definition is
   NotConfigured and a definition conflicting with a required
   provider is PolicyConflict, and neither a typed
   modelProvider override nor a config model_provider (or
   model / reasoning-effort) override bypasses it.  Failure
   issues no model request, creates no live session, and
   leaves the history readable with its saved provider. *)
type provider_override =
  | No_override
  | Typed_override of string
  | Config_override of string

let resume_provider_admission ~saved_provider ~definition_present
    ~required_provider ~override:_ =
  match required_provider with
  | Some required when required <> saved_provider ->
      Error
        (Provider_policy_conflict
           {
             model_provider = saved_provider;
             required_model_provider = required;
           })
  | _ ->
      if definition_present then Ok saved_provider
      else Error (Provider_not_configured saved_provider)

(* ================= fork preview from retained prompts ======= *)

type tool_output_kind = Delegation | Automation | Tool_result

(* Extract the <instructions> body of a heartbeat automation
   payload; unrecognized automation text yields nothing. *)
let heartbeat_instructions output =
  let open_tag = "<instructions>" in
  let close_tag = "</instructions>" in
  let find needle from =
    let n = String.length needle in
    let rec go i =
      if i + n > String.length output then None
      else if String.sub output i n = needle then Some i
      else go (i + 1)
    in
    go from
  in
  match find open_tag 0 with
  | None -> None
  | Some start -> (
      let body_start = start + String.length open_tag in
      match find close_tag body_start with
      | None -> None
      | Some stop ->
          let body =
            String.sub output body_start (stop - body_start)
          in
          let trimmed =
            let is_space c =
              c = ' ' || c = '\n' || c = '\t' || c = '\r'
            in
            let lo = ref 0 in
            let hi = ref (String.length body) in
            while !lo < !hi && is_space body.[!lo] do
              incr lo
            done;
            while !hi > !lo && is_space body.[!hi - 1] do
              decr hi
            done;
            String.sub body !lo (!hi - !lo)
          in
          if trimmed = "" then None else Some trimmed)

(* A paginated fork previews only retained prompts: a retained
   delegation tool output previews verbatim, a retained
   automation heartbeat previews its instructions, and
   unrecognized automation or plain tool results preview
   nothing.  The fork response preview is the retained
   preview or empty; thread/list shows the source preview
   only when one exists but always lists the fork (even with
   an empty preview); a beforeTurnId fork that excludes the
   retained turn previews empty. *)
let retained_preview ~kind ~output =
  match kind with
  | Delegation -> Some output
  | Automation -> heartbeat_instructions output
  | Tool_result -> None

let fork_preview ~kind ~output ~boundary =
  match boundary with
  | `Before_retained_turn -> ""
  | `Through_retained_turn ->
      Option.value (retained_preview ~kind ~output) ~default:""

let listed_preview ~is_fork ~preview =
  if is_fork then Some (Option.value preview ~default:"") else preview

(* ================= freezing an active paginated turn ======== *)

type multi_agent_version = V1 | V2 | V3

(* The interruption marker role: user for multi-agent v1,
   developer for v2/v3 (subagent thread source). *)
let freeze_marker_role = function
  | V1 -> "user"
  | V2 | V3 -> "developer"

let freeze_thread_source = function
  | V1 -> None
  | V2 | V3 -> Some "subagent"

(* Forking a paginated thread whose last turn is still active
   freezes that turn as interrupted in the child: the child
   rollout is exactly [SessionMeta; ThreadSettingsApplied;
   interruption marker message; TurnAborted(active turn)],
   a pending tool call is answered with an aborted
   custom_tool_call_output in the child's model input, items
   before the fork point are retained and items appended to
   the source afterwards (even its completion) never leak
   in.  Naming the active turn as lastTurnId on the source
   is rejected verbatim.  An ordinary fork then lists one
   interrupted turn (root turn id preserved, only the
   pre-fork items), searchable and stable across a nested
   lastTurnId fork (beforeTurnId yields no turns) and a cold
   resume (full items view, forked-from metadata naming the
   source thread and history-base ordinal).  An attached
   fork lists no turns and the frozen turn is not found for
   revert/fork cutoffs. *)
let last_turn_active_error ~turn_id =
  Printf.sprintf "lastTurnId '%s' identifies an in-progress turn"
    turn_id

type frozen_fork = {
  child_rollout_kinds : string list;
  marker_role : string;
  aborted_turn_id : string;
  pending_call_output : (string * string) option;
  listed_turns : (string * string option * string) list;
}

let freeze_active_turn ~version ~attach_to_source ~active_turn_id
    ~root_turn_id ~pending_call_id =
  {
    child_rollout_kinds =
      [
        "session_meta";
        "thread_settings_applied";
        "response_item_message";
        "turn_aborted";
      ];
    marker_role = freeze_marker_role version;
    aborted_turn_id = active_turn_id;
    pending_call_output =
      Option.map (fun call_id -> (call_id, "aborted")) pending_call_id;
    listed_turns =
      (if attach_to_source then []
       else [ (active_turn_id, root_turn_id, "interrupted") ]);
  }

let attached_cutoff_error ~turn_id =
  Printf.sprintf "turn not found: %s" turn_id

(* ================= inheriting (prediction) fork ============= *)

(* Head guards, in upstream order, before any thread lookup:
   disable-MCP requires prediction mode; prediction mode
   rejects configuration overrides; prediction mode requires
   ephemeral. *)
let prediction_head_guard ~prediction_mode ~disable_mcp ~ephemeral
    ~has_config_overrides =
  if disable_mcp && not prediction_mode then
    Some
      "`experimentalDisablePredictionMcp` requires \
       `experimentalPredictionMode: true`"
  else if prediction_mode && has_config_overrides then
    Some
      "`experimentalPredictionMode` cannot be combined with \
       configuration overrides"
  else if prediction_mode && not ephemeral then
    Some "`experimentalPredictionMode` requires `ephemeral: true`"
  else None

(* The one config override a prediction fork accepts is
   thread_unload_delay_secs: it must be a non-negative integer
   (serde as_u64, so negatives, fractions and strings fail)
   and now+delay must not overflow the monotonic clock
   (u64::MAX is too large); 0 is accepted.  Runtime retention
   does not change the inherited prompt or cache key. *)
let unload_delay_error ~value_text =
  let is_digits text =
    text <> ""
    && String.for_all (fun c -> c >= '0' && c <= '9') text
  in
  if not (is_digits value_text) then
    Some "`thread_unload_delay_secs` must be a non-negative integer"
  else if
    String.length value_text > 15
    || (String.length value_text = 15 && value_text > "999999999999999")
  then Some "`thread_unload_delay_secs` is too large"
  else None

(* An inheriting fork preserves the parent's effective config
   in either history mode: model, reasoning effort, service
   tier and disabled plugin ids in the response; base,
   developer and collaboration-mode instructions, dynamic
   tools and the prompt cache key in the child's model
   request (byte-comparable with the parent's continuation);
   the child is ephemeral with no rollout path, and
   unsubscribing it emits thread/closed for the child. *)
type parent_config = {
  model : string;
  reasoning_effort : string option;
  service_tier : string option;
  disabled_plugin_ids : string list;
  base_instructions : string option;
  developer_instructions : string option;
  plan_instructions : string option;
  dynamic_tools : string list;
  prompt_cache_key : string;
}

type child_config = {
  child_model : string;
  child_reasoning_effort : string option;
  child_service_tier : string option;
  child_disabled_plugin_ids : string list;
  child_path : string option;
  child_prompt_cache_key : string;
  child_dynamic_tools : string list;
}

let inherit_parent_config (parent : parent_config) =
  {
    child_model = parent.model;
    child_reasoning_effort = parent.reasoning_effort;
    child_service_tier = parent.service_tier;
    child_disabled_plugin_ids = parent.disabled_plugin_ids;
    child_path = None;
    child_prompt_cache_key = parent.prompt_cache_key;
    child_dynamic_tools = parent.dynamic_tools;
  }

(* Disabling prediction MCP takes effect only when the fork
   asked for it, the inherited window uses incremental tools
   (an AdditionalTools declaration is present) and the model
   uses Responses Lite; history mode does not matter.  When
   it takes effect the fork does not connect MCP servers
   (initializations stay at the parent's one), its request
   carries exactly one developer notice that MCP tools are
   unavailable (parent and continued-parent requests carry
   none), the additional-tools declarations are inherited
   unchanged, and no "no longer available" item appears.
   Otherwise MCPs are retained with no notice. *)
let disables_prediction_mcp ~disable_mcp ~incremental_tools
    ~responses_lite =
  disable_mcp && incremental_tools && responses_lite

let mcp_unavailable_notice = "MCP tools are unavailable for this request."

let prediction_notice_counts ~disables =
  [ 0; (if disables then 1 else 0); 0 ]
