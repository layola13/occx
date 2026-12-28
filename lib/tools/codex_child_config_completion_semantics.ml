(* Child-config composition, completion notification, cascade
   close/resume, foreign-environment grant reuse and MCP
   code-mode definition caching (tools side, unit-test round 3).

   Upstream: core/src/agent/child_config.rs
   (prepare_agent_spawn_config / build_agent_spawn_config /
   build_agent_resume_config / build_agent_shared_config /
   apply_spawn_agent_runtime_overrides /
   apply_spawn_agent_service_tier), core/src/agent/host/
   service_tier.rs (controller root preference vs host
   provider), core/src/agent/control/completion.rs +
   core/src/session_prefix.rs (format_inter_agent_completion_
   message), core/src/agent/control/{resume,legacy}.rs
   cascade close/resume, ext/goal/src/extension.rs
   on_thread_start tool visibility, core/src/session/
   turn_context.rs granted-permission store keyed by
   environment id, core/src/tools/handlers/mcp.rs
   McpHandler::cached_code_mode_definitions (OnceLock per
   catalog format).

   Config/thread/session objects are host injection: the
   record below carries exactly the fields these functions
   read or write, role-file application and model-catalog
   lookups are callbacks (mock IO), and every precedence,
   clearing and fail-closed decision is transcribed.
   ococ overlap: opencode has no child-config service-tier,
   agent mailbox completion or environment-grant surface;
   registered only, no reuse. *)

(* ================= goal tool visibility ================= *)

type session_source =
  | Review_subagent
  | Thread_spawn_subagent
  | Other_subagent
  | Root_session

(* extension.rs on_thread_start: tools are visible unless the
   session is a review subagent, and available only with
   persistent thread state.  A hidden thread installs no goal
   tools at all, never a reduced set. *)
let goal_tools_available_for_thread ~persistent_thread_state_available
    source =
  persistent_thread_state_available && source <> Review_subagent

let installed_goal_tool_names ~enabled
    ~persistent_thread_state_available source =
  if
    enabled
    && goal_tools_available_for_thread
         ~persistent_thread_state_available source
  then [ "create_goal"; "get_goal"; "update_goal" ]
  else []

(* ================= child config ================= *)

type child_config = {
  model : string option;
  model_provider_id : string;
  approval_policy : string;
  approvals_reviewer : string;
  permission_profile : string;
  service_tier : string option;
  base_instructions : string option;
  base_instructions_provenance : string option;
  model_reasoning_effort : string option;
  model_reasoning_summary : string option;
  developer_instructions : string option;
  cwd : string;
  request_country : string;
  compact_prompt : string option;
  shell_environment_use_profile : bool;
  codex_linux_sandbox_exe : string option;
  token_budget : string option;
  direct_only_tool_namespaces : string list;
  model_context_window : int option;
  model_auto_compact_token_limit : int option;
  spawn_environment_ids : string list;
  agent_role : string option;
}

(* TurnContext values build_agent_shared_config reads. *)
type turn_context = {
  config : child_config;
  model_slug : string;
  provider_id : string;
  reasoning_effort : string option;
  default_reasoning_level : string option;
  reasoning_summary : string;
  developer_instructions : string option;
  multi_agent_v2 : bool;
  subagent_developer_instructions : string option;
  cwd : string;
  approval_policy : string;
  approval_policy_valid : bool;
  approvals_reviewer : string;
  spawn_environment_ids : string list;
  (* permission_profile_state().snapshot() of the live turn,
     including an owner-environment profile that differs from
     the thread config profile *)
  permission_profile_snapshot : string;
  permission_profile_valid : bool;
  configured_token_budget : string option;
  overridden_direct_only_tool_namespaces : string list option;
  subagent_default_context_limits : bool;
  (* initial_settings.spawn_service_tier_override():
     None = no override, Some tier = inherited tier *)
  spawn_service_tier_override : string option option;
  expose_spawn_agent_service_tier : bool;
}

(* StepContext captured settings: the invoking step, not the
   (possibly stale) turn settings. *)
type step_context = {
  turn : turn_context;
  captured_model_slug : string;
  captured_reasoning_effort : string option;
  captured_reasoning_summary : string;
  captured_request_country : string;
}

let inherited_developer_instructions turn =
  if turn.multi_agent_v2 then
    match turn.subagent_developer_instructions with
    | Some _ as instructions -> instructions
    | None -> turn.developer_instructions
  else turn.developer_instructions

(* apply_spawn_agent_runtime_overrides: live-turn approval
   policy, reviewer, spawn environments, cwd and permission
   profile overwrite whatever role/config layering produced.
   An invalid approval policy or profile is an error, never
   a silently kept stale value. *)
let apply_runtime_overrides config turn =
  if not turn.approval_policy_valid then
    Error
      (Printf.sprintf "approval_policy is invalid: %s"
         turn.approval_policy)
  else if not turn.permission_profile_valid then
    Error
      (Printf.sprintf "permission_profile is invalid: %s"
         turn.permission_profile_snapshot)
  else
    Ok
      {
        config with
        approval_policy = turn.approval_policy;
        approvals_reviewer = turn.approvals_reviewer;
        spawn_environment_ids = turn.spawn_environment_ids;
        cwd = turn.cwd;
        permission_profile = turn.permission_profile_snapshot;
      }

let build_agent_shared_config turn =
  let config = turn.config in
  let config =
    match turn.spawn_service_tier_override with
    | Some inherited -> { config with service_tier = inherited }
    | None -> config
  in
  let config =
    if turn.subagent_default_context_limits then
      {
        config with
        model_context_window = None;
        model_auto_compact_token_limit = None;
      }
    else config
  in
  (* Leave out the parent's resolved prompts; child startup
     restores configured preferences. *)
  let config =
    { config with token_budget = turn.configured_token_budget }
  in
  let config =
    match turn.overridden_direct_only_tool_namespaces with
    | Some namespaces ->
        { config with direct_only_tool_namespaces = namespaces }
    | None -> config
  in
  let config =
    {
      config with
      model = Some turn.model_slug;
      model_provider_id = turn.provider_id;
      model_reasoning_effort =
        (match turn.reasoning_effort with
        | Some _ as effort -> effort
        | None -> turn.default_reasoning_level);
      model_reasoning_summary = Some turn.reasoning_summary;
      developer_instructions = inherited_developer_instructions turn;
    }
  in
  apply_runtime_overrides config turn

(* build_agent_spawn_config: shared config refreshed from the
   captured step settings, plus the session base
   instructions and their provenance. *)
let build_agent_spawn_config ~base_instructions
    ~base_instructions_provenance step =
  match build_agent_shared_config step.turn with
  | Error _ as err -> err
  | Ok config ->
      Ok
        {
          config with
          model = Some step.captured_model_slug;
          model_reasoning_effort = step.captured_reasoning_effort;
          model_reasoning_summary =
            Some step.captured_reasoning_summary;
          request_country = step.captured_request_country;
          base_instructions = Some base_instructions;
          base_instructions_provenance;
        }

(* build_agent_resume_config: base instructions stay sourced
   from rollout/session metadata, so both fields clear. *)
let build_agent_resume_config turn =
  match build_agent_shared_config turn with
  | Error _ as err -> err
  | Ok config ->
      Ok
        {
          config with
          base_instructions = None;
          base_instructions_provenance = None;
        }

(* ================= service tier ================= *)

let service_tier_default_request_value = "default"

(* host/service_tier.rs service_tier(): a controller runtime
   reads the root preference, a host provider reads its
   current value, and a host without a provider retains the
   configured tier. *)
type service_tier_source =
  | Controller_root_preference of string option
  | Host_provider of string option
  | Host_without_provider

let shares_service_tier = function
  | Controller_root_preference _ | Host_provider _ -> true
  | Host_without_provider -> false

let resolve_shared_service_tier source ~configured =
  match source with
  | Controller_root_preference preference -> preference
  | Host_provider current -> current
  | Host_without_provider -> configured

(* apply_spawn_agent_service_tier: with no explicit request
   the shared/root preference replaces whatever a role file
   or stale config carried (a role tier can never override
   the root); an inherited tier the child model does not
   support clears to None; an explicitly requested tier that
   is unsupported, feature-disabled or provider-disallowed
   is an error.  The default request value passes through. *)
let apply_spawn_agent_service_tier ~source ~requested
    ~supports_service_tier ~feature_enabled ~provider_allows config =
  let config =
    match requested with
    | Some _ -> config
    | None ->
        {
          config with
          service_tier =
            resolve_shared_service_tier source
              ~configured:config.service_tier;
        }
  in
  match
    (match requested with
    | Some _ as tier -> tier
    | None -> config.service_tier)
  with
  | None -> Ok config
  | Some tier when tier = service_tier_default_request_value ->
      Ok config
  | Some tier -> (
      match config.model with
      | None ->
          Error
            "spawn_agent could not resolve the child model for \
             service tier validation"
      | Some model ->
          let supported = supports_service_tier ~model ~tier in
          if
            Option.is_some requested
            && ((not supported)
               || (not (feature_enabled tier))
               || not (provider_allows ~model ~tier))
          then
            Error
              (Printf.sprintf
                 "Service tier `%s` is unavailable for model `%s`. \
                  Omit service_tier to inherit the usual tier."
                 tier model)
          else if not supported then
            Ok { config with service_tier = None }
          else Ok { config with service_tier = Some tier })

(* ================= prepare spawn config ================= *)

type spawn_version = Spawn_v1 | Spawn_v2

type prepared_spawn_config = {
  config : child_config;
  role_name : string option;
  (* the explicit choice for this child; config retains the
     tier it would otherwise inherit *)
  requested_service_tier : string option;
}

let reject_full_fork_agent_type_override = function
  | Some _ ->
      Error
        "Full-history forked agents inherit the parent agent type; \
         omit agent_type, or spawn without a full-history fork."
  | None -> Ok ()

(* prepare_agent_spawn_config precedence, in order: captured
   step config; v1 full-history fork rejects agent_type;
   explicit model/effort override; parent thread preference
   when the tier is not shared; role layering (skipped for a
   v1 full-history fork, applied for v2 even on full fork,
   with developer instructions restored if the role cleared
   them); service-tier resolution against the child model;
   runtime overrides reapplied last, so a role file can
   never widen the sandbox or approval policy. *)
let prepare_agent_spawn_config ~version ~full_history_fork ~role_name
    ~model_override ~requested_service_tier ~service_tier_source
    ~parent_thread_service_tier ~apply_role ~supports_service_tier
    ~feature_enabled ~provider_allows ~default_role_configured
    ~base_instructions ~base_instructions_provenance step =
  let turn = step.turn in
  let ( let* ) = Result.bind in
  let* config =
    build_agent_spawn_config ~base_instructions
      ~base_instructions_provenance step
  in
  let* () =
    if version = Spawn_v1 && full_history_fork then
      reject_full_fork_agent_type_override role_name
    else Ok ()
  in
  let config =
    match model_override with
    | Some (model, effort) ->
        {
          config with
          model = Some model;
          model_reasoning_effort = effort;
        }
    | None -> config
  in
  let config =
    if
      (not (shares_service_tier service_tier_source))
      && turn.spawn_service_tier_override = None
    then { config with service_tier = parent_thread_service_tier }
    else config
  in
  let* config =
    if
      (not full_history_fork)
      || (version = Spawn_v2 && Option.is_some role_name)
    then
      let* (config : child_config) = apply_role config role_name in
      Ok
        (if
           version = Spawn_v2 && full_history_fork
           && config.developer_instructions = None
         then
           {
             config with
             developer_instructions = turn.developer_instructions;
           }
         else config)
    else Ok config
  in
  let requested_tier =
    if turn.expose_spawn_agent_service_tier then requested_service_tier
    else None
  in
  let* config =
    if shares_service_tier service_tier_source || Option.is_some requested_tier
    then
      apply_spawn_agent_service_tier ~source:service_tier_source
        ~requested:requested_tier ~supports_service_tier
        ~feature_enabled ~provider_allows config
    else Ok config
  in
  let* config = apply_runtime_overrides config turn in
  let role_name =
    match role_name with
    | Some _ as name -> name
    | None ->
        if
          version = Spawn_v2 && (not full_history_fork)
          && default_role_configured
        then Some "default"
        else None
  in
  Ok
    {
      config = { config with agent_role = role_name };
      role_name;
      requested_service_tier = requested_tier;
    }

(* ================= completion notification ================= *)

type agent_status =
  | Pending_init
  | Running
  | Interrupted
  | Completed of string option
  | Errored of string
  | Shutdown
  | Not_found

(* session_prefix.rs format_inter_agent_completion_message:
   pending/running/interrupted render nothing -- an
   interrupted turn never notifies the parent. *)
let format_inter_agent_completion_message ~task_name ~sender status =
  let payload =
    match status with
    | Completed (Some message) -> Some message
    | Completed None -> Some ""
    | Errored error ->
        Some
          (Printf.sprintf
             "Agent errored: %s\n\nThis agent's turn failed. If you \
              still need this agent, use the available collaboration \
              tools to give it another task."
             error)
    | Shutdown -> Some "Agent shut down."
    | Not_found -> Some "Agent was not found."
    | Pending_init | Running | Interrupted -> None
  in
  Option.map
    (fun payload ->
      Printf.sprintf
        "Message Type: FINAL_ANSWER\nTask name: %s\nSender: %s\n\
         Payload:\n%s"
        task_name sender payload)
    payload

type inter_agent_communication = {
  author : string;
  recipient : string;
  other_recipients : string list;
  content : string;
  encrypted_content : string option;
  trigger_turn : bool;
}

type mailbox = {
  mutable delivered : (string * inter_agent_communication) list;
}

let create_mailbox () = { delivered = [] }

let deliver mailbox ~thread_id communication =
  mailbox.delivered <- mailbox.delivered @ [ (thread_id, communication) ]

let mailbox_for mailbox thread_id =
  List.filter_map
    (fun (id, communication) ->
      if id = thread_id then Some communication else None)
    mailbox.delivered

(* control/completion.rs notify_parent_of_terminal_turn: only
   a thread-spawn child with an agent path notifies, the
   message goes to the parent path queue-only (trigger_turn
   false), and every completed turn notifies again -- there
   is no once-only latch across follow-up turns. *)
let parent_agent_path child_path =
  match String.rindex_opt child_path '/' with
  | Some 0 -> None
  | Some index -> Some (String.sub child_path 0 index)
  | None -> None

let notify_parent_of_terminal_turn mailbox ~parent_thread_id
    ~child_agent_path status =
  match parent_agent_path child_agent_path with
  | None -> false
  | Some parent_path -> (
      match
        format_inter_agent_completion_message ~task_name:parent_path
          ~sender:child_agent_path status
      with
      | None -> false
      | Some content ->
          deliver mailbox ~thread_id:parent_thread_id
            {
              author = child_agent_path;
              recipient = parent_path;
              other_recipients = [];
              content;
              encrypted_content = None;
              trigger_turn = false;
            };
          true)

(* followup_task delivery: encrypted content, trigger_turn. *)
let deliver_followup mailbox ~thread_id ~author ~recipient ~message =
  deliver mailbox ~thread_id
    {
      author;
      recipient;
      other_recipients = [];
      content = "";
      encrypted_content = Some message;
      trigger_turn = true;
    }

(* ================= cascade close / resume ================= *)

type agent_node = {
  thread_id : string;
  parent_thread_id : string option;
  permission_profile : string;
  mutable live : bool;
  mutable explicitly_closed : bool;
  mutable status : agent_status;
}

type agent_tree = { mutable nodes : agent_node list }

let create_agent_tree () = { nodes = [] }

let add_agent tree ~thread_id ~parent_thread_id ~permission_profile =
  let node =
    {
      thread_id;
      parent_thread_id;
      permission_profile;
      live = true;
      explicitly_closed = false;
      status = Running;
    }
  in
  tree.nodes <- tree.nodes @ [ node ];
  node

let find_agent tree thread_id =
  List.find_opt (fun node -> node.thread_id = thread_id) tree.nodes

let agent_status tree thread_id =
  match find_agent tree thread_id with
  | Some node when node.live -> node.status
  | _ -> Not_found

let rec descendants tree thread_id =
  let children =
    List.filter
      (fun node -> node.parent_thread_id = Some thread_id)
      tree.nodes
  in
  children
  @ List.concat_map (fun child -> descendants tree child.thread_id) children

(* close_agent cascades over the subtree.  Only the target is
   explicitly closed; descendants close by cascade, so a
   later resume of the target reopens them, while resuming
   an ancestor never reopens an explicitly closed subtree. *)
let close_agent tree thread_id =
  match find_agent tree thread_id with
  | None -> Not_found
  | Some node ->
      let previous = agent_status tree thread_id in
      node.explicitly_closed <- true;
      node.live <- false;
      List.iter
        (fun descendant -> descendant.live <- false)
        (descendants tree thread_id);
      previous

(* resume_agent reopens the target and every cascade-closed
   descendant; an explicitly closed descendant subtree stays
   closed.  The resumed node keeps its owner permission
   profile. *)
let resume_agent tree thread_id =
  match find_agent tree thread_id with
  | None -> Not_found
  | Some node ->
      node.explicitly_closed <- false;
      node.live <- true;
      if node.status = Not_found || node.status = Shutdown then
        node.status <- Running;
      let rec reopen parent_id =
        List.iter
          (fun child ->
            if child.parent_thread_id = Some parent_id then
              if child.explicitly_closed then ()
              else begin
                child.live <- true;
                if child.status = Not_found || child.status = Shutdown
                then child.status <- Running;
                reopen child.thread_id
              end)
          tree.nodes
      in
      reopen thread_id;
      agent_status tree thread_id

(* shutdown of a live agent (parent shutdown in the cascade
   case) is not an explicit close: resuming it does not
   resurrect explicitly closed children. *)
let shutdown_live_agent tree thread_id =
  match find_agent tree thread_id with
  | None -> Not_found
  | Some node ->
      let previous = agent_status tree thread_id in
      node.live <- false;
      previous

(* ================= foreign environment grants ================= *)

type permission_profile_grant = {
  read_paths : string list;
  write_paths : string list;
  network_enabled : bool;
}

let empty_grant =
  { read_paths = []; write_paths = []; network_enabled = false }

let merge_grants a b =
  let union xs ys =
    xs @ List.filter (fun y -> not (List.mem y xs)) ys
  in
  {
    read_paths = union a.read_paths b.read_paths;
    write_paths = union a.write_paths b.write_paths;
    network_enabled = a.network_enabled || b.network_enabled;
  }

(* turn_context.rs grant store: keyed by environment id, so
   a grant recorded for a foreign (remote Windows)
   environment is found under that id and under no other. *)
type grant_store = {
  mutable by_environment : (string * permission_profile_grant) list;
  mutable strict_auto_review_enabled : bool;
}

let create_grant_store () =
  { by_environment = []; strict_auto_review_enabled = false }

let record_granted_permissions store ~environment_id grant
    ~strict_auto_review =
  let merged =
    match List.assoc_opt environment_id store.by_environment with
    | Some existing -> merge_grants existing grant
    | None -> grant
  in
  store.by_environment <-
    (environment_id, merged)
    :: List.filter
         (fun (id, _) -> id <> environment_id)
         store.by_environment;
  store.strict_auto_review_enabled <-
    store.strict_auto_review_enabled || strict_auto_review

let granted_permissions store ~environment_id =
  List.assoc_opt environment_id store.by_environment

(* A requested additional-permission profile reuses a grant
   only when every requested path is inside a granted path
   of the same access kind; anything wider fails closed. *)
let path_within ~root path =
  path = root
  || (String.length path > String.length root
      && String.sub path 0 (String.length root) = root
      && path.[String.length root] = '/')

let grant_covers ~granted ~requested =
  List.for_all
    (fun path ->
      List.exists (fun root -> path_within ~root path) granted.read_paths)
    requested.read_paths
  && List.for_all
       (fun path ->
         List.exists
           (fun root -> path_within ~root path)
           granted.write_paths)
       requested.write_paths
  && ((not requested.network_enabled) || granted.network_enabled)

type exec_patch_outcome =
  | Failed_before_execution of string
  | Approval_required of string

(* exec_command with a raw apply_patch payload and
   with_additional_permissions: a matching grant for the
   selected environment lets the command reach patch
   interception, where verification failure stops it before
   any remote execution; a missing or narrower grant never
   reaches interception and never executes. *)
let exec_raw_patch_with_additional_permissions store ~environment_id
    ~requested ~verify_patch =
  match granted_permissions store ~environment_id with
  | Some granted when grant_covers ~granted ~requested -> (
      match verify_patch () with
      | Ok () ->
          Failed_before_execution
            "apply_patch verification failed: patch was not applied"
      | Error err ->
          Failed_before_execution
            (Printf.sprintf "apply_patch verification failed: %s" err))
  | _ ->
      Approval_required
        "additional permissions were not granted for this environment"

(* ================= MCP code-mode definition cache ================= *)

type code_mode_definition = {
  name : string;
  signature : string option;
  input_schema : string option;
  output_schema : string option;
}

type catalog_format = Legacy | Structured

type schema_options = { input_schema_max_bytes : int option }

(* McpHandler: one OnceLock per catalog format, filled
   lazily on first code-mode use; immutable_spec never
   fills it.  Definitions are cached with schemas stripped,
   a later call with different schema options gets None
   (the first options win), and repeat calls return the
   physically same list. *)
type mcp_handler = {
  spec_name : string;
  legacy_cache :
    (schema_options * code_mode_definition list) option ref;
  structured_cache :
    (schema_options * code_mode_definition list) option ref;
}

let make_mcp_handler ~spec_name =
  {
    spec_name;
    legacy_cache = ref None;
    structured_cache = ref None;
  }

let immutable_spec handler = handler.spec_name

let code_mode_definitions_cached handler = !(handler.legacy_cache) <> None

let cached_code_mode_definitions handler ~options ~format ~collect =
  let cache =
    match format with
    | Legacy -> handler.legacy_cache
    | Structured -> handler.structured_cache
  in
  let cached_options, definitions =
    match !cache with
    | Some entry -> entry
    | None ->
        let definitions =
          List.map
            (fun definition ->
              {
                definition with
                input_schema = None;
                output_schema = None;
              })
            (collect ~options ~format)
        in
        let entry = (options, definitions) in
        cache := Some entry;
        entry
  in
  if cached_options = options then Some definitions else None
