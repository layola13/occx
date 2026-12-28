(* Exec thread start/resume resolution (2026-12-23,
   no-network/no-debug; hard rule to 2026-12-24 07:36 CST).

   Census: the function-name sweep over cli/exec/arg0 and
   the adjacent flag crates found exec/src/lib.rs helper
   bodies with no same-name counterpart in occx/lib/cli:
   thread_start_params_from_config,
   thread_resume_params_from_config,
   inherited_thread_permissions, is_launch_source,
   launch_value, thread_config_overrides_from_config,
   permissions_selection_from_config,
   sandbox_mode_from_permission_profile, review_target_
   to_api, all_thread_source_kinds, latest_thread_cwd /
   parse_latest_turn_context_cwd, cwds_match,
   resolve_resume_thread_id, maybe_backfill_turn_
   completed_items, server_request_method_name,
   exec_stderr_env_filter, unused_checkout_error and the
   session-configured response projections.  The run loop
   around them is already transcribed in
   codex_exec_run_logic.ml; this module transcribes the
   parameter-construction and resolution decisions 1:1,
   with config/app-server/state-db effects entering as
   classified inputs.

   Upstream: codex-rs/exec/src/lib.rs (52baeae).
   Reuse: ococ lib/cli.ml, lib/json.ml checked --
   opencode session shapes, no codex thread-param
   wording, nothing carried verbatim per lion criterion;
   no link to ocaml_opencode_lib.  In-library reuse:
   Codex_exec_run_logic run-loop vocabulary.
   New-write share: 100%. *)

(* ---- constants / small types ---- *)

let default_analytics_enabled = true

let exec_default_log_filter =
  "error,codex_mcp_startup=warn,opentelemetry_sdk=off,\
   opentelemetry_otlp=off"

type sandbox_mode =
  | Read_only
  | Workspace_write
  | Danger_full_access

let sandbox_mode_name = function
  | Read_only -> "read-only"
  | Workspace_write -> "workspace-write"
  | Danger_full_access -> "danger-full-access"

(* RequestIdSequencer: integers from 1. *)
type request_id_sequencer = { mutable next_id : int }

let request_id_sequencer_new () = { next_id = 1 }

let request_id_next sequencer =
  let id = sequencer.next_id in
  sequencer.next_id <- id + 1;
  id

(* InitialOperation / StdinPromptBehavior shapes. *)
type review_request = { review_prompt : string }

type initial_operation =
  | Fork_only
  | User_turn of { items : string list; output_schema : string option }
  | Review of review_request

type stdin_prompt_behavior =
  | Required_if_piped
  | Forced
  | Optional_append

(* ManagedExecWorktree::unused_checkout_error. *)
let unused_checkout_error checkout message =
  Printf.sprintf
    "%s; unused checkout at %s remains. Remove it manually with \
     `git worktree remove` when safe"
    message checkout

(* exec_stderr_env_filter: RUST_LOG (EnvFilter::try_from_
   default_env) wins and disables the MCP worker filter;
   otherwise the exec default filter, falling back to
   plain "error" if it ever fails to parse. *)
type stderr_env_filter = {
  filter : string;
  mcp_worker_filter : bool;
}

let exec_stderr_env_filter ~rust_log ~default_filter_parses =
  match rust_log with
  | Some filter -> { filter; mcp_worker_filter = false }
  | None ->
      {
        filter =
          (if default_filter_parses then exec_default_log_filter
           else "error");
        mcp_worker_filter = true;
      }

(* ---- config layers / launch values ---- *)

type config_layer_source =
  | Session_flags
  | User_profile of string option
  | Other_source of string

(* is_launch_source: session flags, or a user layer with
   a named profile. *)
let is_launch_source = function
  | Session_flags -> true
  | User_profile (Some _) -> true
  | User_profile None | Other_source _ -> false

type config_layer = {
  source : config_layer_source;
  entries : (string * string) list;
}

let layer_get layer key = List.assoc_opt key layer.entries

(* launch_value: the highest layer defining [key] wins,
   and the value counts only when that layer is a launch
   source (a lower launch layer cannot resurrect a key
   shadowed by a non-launch layer).  Layers are passed
   high-to-low, as layers_high_to_low yields them. *)
let launch_value layers key =
  match
    List.find_opt (fun layer -> layer_get layer key <> None) layers
  with
  | None -> None
  | Some layer ->
      if is_launch_source layer.source then layer_get layer key
      else None

(* thread_config_overrides_from_config: bypass_hook_trust
   and a launch-sourced model_reasoning_effort; empty map
   collapses to None.  Values render as JSON scalars. *)
let thread_config_overrides_from_config ~bypass_hook_trust ~layers =
  let overrides = ref [] in
  if bypass_hook_trust then
    overrides := ("bypass_hook_trust", "true") :: !overrides;
  (match launch_value layers "model_reasoning_effort" with
   | Some effort ->
       overrides :=
         ("model_reasoning_effort", Printf.sprintf "%S" effort)
         :: !overrides
   | None -> ());
  match List.rev !overrides with [] -> None | entries -> Some entries

(* ---- permission profile -> sandbox mode ---- *)

type permission_profile =
  | Profile_disabled
  | Profile_external
  | Profile_managed of {
      has_full_disk_write_access : bool;
      network_enabled : bool;
      can_write_cwd : bool;
    }

(* sandbox_mode_from_permission_profile. *)
let sandbox_mode_from_permission_profile profile =
  match profile with
  | Profile_disabled -> Some Danger_full_access
  | Profile_external -> None
  | Profile_managed managed ->
      if managed.has_full_disk_write_access then
        if managed.network_enabled then Some Danger_full_access
        else None
      else if managed.can_write_cwd then Some Workspace_write
      else Some Read_only

(* permissions_selection_from_config /
   permission_profile_id_from_active_profile. *)
let permission_profile_id_from_active_profile active_id = active_id

let permissions_selection_from_config active_profile_id =
  Option.map permission_profile_id_from_active_profile
    active_profile_id

(* ---- thread start params ---- *)

type thread_history_mode = Paginated | Legacy_history

type thread_start_params = {
  runtime_workspace_roots : string list option;
  approval_policy : string option;
  approvals_reviewer : string option;
  sandbox : sandbox_mode option;
  permissions : string option;
  config_overrides : (string * string) list option;
  ephemeral : bool option;
  daybreak_enabled : bool option;
  history_mode : thread_history_mode option;
  thread_source : string option;
}

(* thread_start_params_from_config: a named permissions
   selection suppresses the legacy sandbox field;
   daybreak and paginated history both require a
   non-ephemeral thread. *)
let thread_start_params_from_config ~workspace_roots ~approval_policy
    ~approvals_reviewer ~active_profile_id ~effective_profile
    ~bypass_hook_trust ~layers ~ephemeral ~daybreak_enabled
    ~thread_source =
  let permissions =
    permissions_selection_from_config active_profile_id
  in
  let sandbox =
    match permissions with
    | Some _ -> None
    | None -> sandbox_mode_from_permission_profile effective_profile
  in
  {
    runtime_workspace_roots = Some workspace_roots;
    approval_policy = Some approval_policy;
    approvals_reviewer = Some approvals_reviewer;
    sandbox;
    permissions;
    config_overrides =
      thread_config_overrides_from_config ~bypass_hook_trust ~layers;
    ephemeral = Some ephemeral;
    daybreak_enabled =
      (if daybreak_enabled && not ephemeral then Some true else None);
    history_mode =
      (if not ephemeral then Some Paginated else None);
    thread_source = Some thread_source;
  }

(* ---- inherited permissions / resume params ---- *)

type permission_config_resolution =
  | Resolution_legacy of sandbox_mode
  | Resolution_named of string
  | Resolution_none

type inherited_thread_permissions = {
  inherited_approval_policy : string option;
  inherited_approvals_reviewer : string option;
  inherited_sandbox : sandbox_mode option;
  inherited_permissions : string option;
  explicit_permissions : bool;
  runtime_workspace_roots : string list option;
}

(* inherited_thread_permissions.  Only explicit approval
   choices override the source thread; explicitness is
   gathered from CLI overrides plus launch-source layers
   (approval_policy / approvals_reviewer / sandbox_mode /
   default_permissions / legacy sandbox_workspace_write
   while the effective sandbox is workspace-write, whose
   writable_roots also pins runtime workspace roots).
   A requirements downgrade to read-only re-resolves the
   original selector so the server validates it. *)
let inherited_thread_permissions ~active_profile_id
    ~effective_profile ~approval_policy_value ~approvals_reviewer
    ~requested_approvals_reviewer ~override_approval_policy
    ~override_approvals_reviewer ~override_sandbox_mode ~layers
    ~workspace_roots ~resolve_permission_config =
  let permissions =
    permissions_selection_from_config active_profile_id
  in
  let sandbox =
    match permissions with
    | Some _ -> None
    | None -> sandbox_mode_from_permission_profile effective_profile
  in
  let explicit_approval_policy = ref override_approval_policy in
  let explicit_reviewer = ref override_approvals_reviewer in
  let explicit_permissions = ref override_sandbox_mode in
  let runtime_workspace_roots = ref None in
  List.iter
    (fun layer ->
      if is_launch_source layer.source then begin
        if layer_get layer "approval_policy" <> None then
          explicit_approval_policy := true;
        if layer_get layer "approvals_reviewer" <> None then
          explicit_reviewer := true;
        let legacy_workspace =
          match layer_get layer "sandbox_workspace_write" with
          | Some _ when sandbox = Some Workspace_write -> true
          | _ -> false
        in
        if
          layer_get layer "sandbox_mode" <> None
          || layer_get layer "default_permissions" <> None
          || legacy_workspace
        then explicit_permissions := true;
        if
          legacy_workspace
          && layer_get layer "sandbox_workspace_write.writable_roots"
             <> None
        then runtime_workspace_roots := Some workspace_roots
      end)
    layers;
  let permissions = ref permissions in
  let sandbox = ref sandbox in
  if !explicit_permissions && !sandbox = Some Read_only then begin
    match resolve_permission_config () with
    | Resolution_legacy mode -> sandbox := Some mode
    | Resolution_named id ->
        permissions := Some id;
        sandbox := None
    | Resolution_none -> ()
  end;
  {
    inherited_approval_policy =
      (if !explicit_approval_policy then Some approval_policy_value
       else None);
    inherited_approvals_reviewer =
      (if !explicit_reviewer then
         Some
           (Option.value requested_approvals_reviewer
              ~default:approvals_reviewer)
       else None);
    inherited_sandbox = !sandbox;
    inherited_permissions = !permissions;
    explicit_permissions = !explicit_permissions;
    runtime_workspace_roots = !runtime_workspace_roots;
  }

type thread_resume_params = {
  thread_id : string;
  model : string option;
  model_provider : string option;
  cwd : string option;
  resume_runtime_workspace_roots : string list option;
  resume_approval_policy : string option;
  resume_approvals_reviewer : string option;
  resume_sandbox : sandbox_mode option;
  resume_permissions : string option;
  resume_config_overrides : (string * string) list option;
  exclude_turns : bool;
}

(* thread_resume_params_from_config: cwd is sent only
   when overridden or pinned by legacy writable roots;
   sandbox/permissions only when explicit. *)
let thread_resume_params_from_config ~thread_id ~model
    ~model_provider ~override_cwd ~config_cwd ~inherited
    ~bypass_hook_trust ~layers =
  let filter_explicit value =
    if inherited.explicit_permissions then value else None
  in
  {
    thread_id;
    model;
    model_provider;
    cwd =
      (if
         override_cwd
         || inherited.runtime_workspace_roots <> None
       then Some config_cwd
       else None);
    resume_runtime_workspace_roots =
      inherited.runtime_workspace_roots;
    resume_approval_policy = inherited.inherited_approval_policy;
    resume_approvals_reviewer =
      inherited.inherited_approvals_reviewer;
    resume_sandbox = filter_explicit inherited.inherited_sandbox;
    resume_permissions =
      filter_explicit inherited.inherited_permissions;
    resume_config_overrides =
      thread_config_overrides_from_config ~bypass_hook_trust ~layers;
    exclude_turns = true;
  }

(* ---- session-configured projections ---- *)

type thread_response = {
  session_id : string;
  thread_id : string;
  forked_from_id : string option;
  parent_thread_id : string option;
  response_thread_source : string option;
  thread_name : string option;
  thread_path : string option;
  response_model : string;
  response_model_provider : string;
  service_tier : string option;
  response_approval_policy : string;
  response_approvals_reviewer : string;
  active_permission_profile : string option;
  response_cwd : string;
  reasoning_effort : string option;
}

type session_configured = {
  configured_session_id : string;
  configured_thread_id : string;
  configured_forked_from_id : string option;
  configured_parent_thread_id : string option;
  configured_thread_source : string option;
  configured_thread_name : string option;
  configured_thread_path : string option;
  configured_model : string;
  configured_model_provider : string;
  configured_service_tier : string option;
  configured_approval_policy : string;
  configured_approvals_reviewer : string;
  configured_permission_profile : permission_profile;
  configured_active_permission_profile : string option;
  configured_cwd : string;
  configured_reasoning_effort : string option;
}

(* session_configured_from_thread_{start,resume}_response
   share one projection; the local permission profile is
   the caller's, everything else is the response's. *)
let session_configured_from_thread_response response
    permission_profile =
  {
    configured_session_id = response.session_id;
    configured_thread_id = response.thread_id;
    configured_forked_from_id = response.forked_from_id;
    configured_parent_thread_id = response.parent_thread_id;
    configured_thread_source = response.response_thread_source;
    configured_thread_name = response.thread_name;
    configured_thread_path = response.thread_path;
    configured_model = response.response_model;
    configured_model_provider = response.response_model_provider;
    configured_service_tier = response.service_tier;
    configured_approval_policy = response.response_approval_policy;
    configured_approvals_reviewer =
      response.response_approvals_reviewer;
    configured_permission_profile = permission_profile;
    configured_active_permission_profile =
      response.active_permission_profile;
    configured_cwd = response.response_cwd;
    configured_reasoning_effort = response.reasoning_effort;
  }

let session_configured_from_thread_start_response =
  session_configured_from_thread_response

let session_configured_from_thread_resume_response =
  session_configured_from_thread_response

(* ---- review target ---- *)

type review_target =
  | Uncommitted_changes
  | Base_branch of string
  | Commit of { sha : string; title : string option }
  | Custom of string

(* review_target_to_api is the identity mapping onto the
   app-server protocol enum, field for field. *)
let review_target_to_api target = target

let review_target_name = function
  | Uncommitted_changes -> "uncommittedChanges"
  | Base_branch _ -> "baseBranch"
  | Commit _ -> "commit"
  | Custom _ -> "custom"

(* ---- turn-completed backfill ---- *)

type turn_items_view = Items_full | Items_partial | Items_not_loaded

(* should_backfill_turn_completed_items: only a
   turn/completed notification on a non-ephemeral thread
   whose items view is not Full. *)
let should_backfill_turn_completed_items ~thread_ephemeral
    ~is_turn_completed ~items_view =
  is_turn_completed && (not thread_ephemeral)
  && items_view <> Items_full

type thread_item = { item_id : string; item_body : string }

(* Paginated arm merge: completion items replace same-id
   listed items in place, unseen ones append in order. *)
let merge_completion_items listed completion_items =
  let items = ref listed in
  List.iter
    (fun completion_item ->
      if
        List.exists
          (fun item -> item.item_id = completion_item.item_id)
          !items
      then
        items :=
          List.map
            (fun item ->
              if item.item_id = completion_item.item_id then
                completion_item
              else item)
            !items
      else items := !items @ [ completion_item ])
    completion_items;
  !items

(* Paginated arm pagination: repeated cursor is a hard
   error; page/entry errors carry upstream wording. *)
type items_page = {
  page_items : (thread_item, string) result list;
  next_cursor : string option;
}

let collect_paginated_items fetch_page =
  let rec go cursor seen acc =
    match fetch_page cursor with
    | Error err ->
        Error
          (Printf.sprintf
             "thread/items/list failed during turn completion: %s"
             err)
    | Ok page -> (
        let rec add_items acc = function
          | [] -> Ok acc
          | Ok item :: rest -> add_items (acc @ [ item ]) rest
          | Error err :: _ ->
              Error
                (Printf.sprintf
                   "thread/items/list returned an incomplete item \
                    during turn completion: %s"
                   err)
        in
        match add_items acc page.page_items with
        | Error _ as err -> err
        | Ok acc -> (
            match page.next_cursor with
            | None -> Ok acc
            | Some next ->
                if List.mem next seen then
                  Error
                    "thread/items/list returned a repeated cursor \
                     during turn completion"
                else go (Some next) (next :: seen) acc))
  in
  go None [] []

(* Legacy arm: thread/read failure only warns; a missing
   turn leaves the notification items untouched. *)
let backfill_legacy_outcome = function
  | Error err ->
      `Warn
        (Printf.sprintf
           "thread/read failed while backfilling turn items for \
            turn completion: %s"
           err)
  | Ok None -> `Keep
  | Ok (Some items) -> `Replace items

(* turn_items_for_thread. *)
let turn_items_for_thread turns turn_id =
  List.find_map
    (fun (id, items) -> if id = turn_id then Some items else None)
    turns

(* ---- resume thread resolution ---- *)

let all_thread_source_kinds =
  [
    "cli";
    "vsCode";
    "exec";
    "appServer";
    "subAgent";
    "subAgentReview";
    "subAgentCompact";
    "subAgentThreadSpawn";
    "subAgentOther";
    "unknown";
  ]

(* resume_lookup_model_providers: --last pins the active
   provider, named lookup searches all providers. *)
let resume_lookup_model_providers ~last ~model_provider_id =
  if last then Some [ model_provider_id ] else None

(* cwds_match delegates to paths_match_after_normalization
   (core-owned); the normalization result enters here. *)
let cwds_match ~normalized_current ~normalized_session =
  normalized_current = normalized_session

(* parse_latest_turn_context_cwd: reverse-scan rollout
   lines for the newest turn_context cwd; any open/scan
   failure collapses to None.  Lines enter newest-first
   as (item_type, cwd) projections. *)
let parse_latest_turn_context_cwd lines_newest_first =
  List.find_map
    (fun (item_type, cwd) ->
      if item_type = "turn_context" then cwd else None)
    lines_newest_first

(* latest_thread_cwd: rollout turn_context wins over the
   thread row cwd. *)
let latest_thread_cwd ~thread_path ~rollout_lines ~thread_cwd =
  match thread_path with
  | Some _ -> (
      match parse_latest_turn_context_cwd rollout_lines with
      | Some cwd -> cwd
      | None -> thread_cwd)
  | None -> thread_cwd

type resume_candidate = {
  candidate_id : string;
  candidate_name : string option;
  candidate_latest_cwd : string;
  (* State-db arm: session-meta id read from the rollout
     path; None means unreadable/absent. *)
  candidate_session_meta_id : string option;
  candidate_has_path : bool;
}

type thread_list_page = {
  page_candidates : resume_candidate list;
  page_next_cursor : string option;
}

(* ThreadListParams shared shape for both resume arms:
   limit 100, updated-at sort, unarchived, all source
   kinds; the arms differ in current_account_only,
   use_state_db_only and search_term. *)
type thread_list_params = {
  include_attached_threads : bool;
  current_account_only : bool;
  limit : int;
  sort_key : string;
  model_providers : string list option;
  source_kinds : string list option;
  archived : bool option;
  use_state_db_only : bool;
  search_term : string option;
}

let resume_last_list_params ~model_providers ~use_state_db_only =
  {
    include_attached_threads = false;
    current_account_only = true;
    limit = 100;
    sort_key = "updatedAt";
    model_providers;
    source_kinds = Some all_thread_source_kinds;
    archived = Some false;
    use_state_db_only;
    search_term = None;
  }

let resume_named_list_params ~model_providers ~session_id =
  {
    include_attached_threads = false;
    current_account_only = false;
    limit = 100;
    sort_key = "updatedAt";
    model_providers;
    source_kinds = Some all_thread_source_kinds;
    archived = Some false;
    use_state_db_only = false;
    search_term = Some session_id;
  }

(* --last arm: page through candidates; in state-db-only
   mode a candidate whose rollout session-meta id is
   unreadable or mismatched is skipped; first cwd match
   (or any, with --all) wins; a complete state-db miss
   retries once with rollout scanning before giving up. *)
let resolve_resume_last ~all ~config_cwd ~state_db_present fetch_page =
  let rec scan use_state_db_only cursor =
    match fetch_page ~use_state_db_only ~cursor with
    | Error err -> Error err
    | Ok page -> (
        let rec pick = function
          | [] -> None
          | candidate :: rest ->
              let meta_ok =
                if use_state_db_only && candidate.candidate_has_path
                then
                  candidate.candidate_session_meta_id
                  = Some candidate.candidate_id
                else true
              in
              if not meta_ok then pick rest
              else if
                all
                || cwds_match ~normalized_current:config_cwd
                     ~normalized_session:candidate.candidate_latest_cwd
              then Some candidate.candidate_id
              else pick rest
        in
        match pick page.page_candidates with
        | Some id -> Ok (Some id)
        | None -> (
            match page.page_next_cursor with
            | Some next -> scan use_state_db_only (Some next)
            | None ->
                if use_state_db_only then scan false None
                else Ok None))
  in
  scan state_db_present None

(* Named arm order: UUID passes through; state-db exact
   title; rollout name scan (cwd-gated); then thread/list
   search_term paging with exact name + cwd match. *)
let resolve_resume_named ~all ~config_cwd ~session_id ~is_uuid
    ~state_db_title_id ~rollout_name_match fetch_page =
  if is_uuid then Ok (Some session_id)
  else
    match state_db_title_id with
    | Some id -> Ok (Some id)
    | None -> (
        match rollout_name_match with
        | Some (id, cwd)
          when all
               || cwds_match ~normalized_current:config_cwd
                    ~normalized_session:cwd ->
            Ok (Some id)
        | _ ->
            let rec scan cursor =
              match fetch_page ~cursor with
              | Error err -> Error err
              | Ok page -> (
                  let rec pick = function
                    | [] -> None
                    | candidate :: rest ->
                        if
                          candidate.candidate_name = Some session_id
                          && (all
                             || cwds_match
                                  ~normalized_current:config_cwd
                                  ~normalized_session:
                                    candidate.candidate_latest_cwd)
                        then Some candidate.candidate_id
                        else pick rest
                  in
                  match pick page.page_candidates with
                  | Some id -> Ok (Some id)
                  | None -> (
                      match page.page_next_cursor with
                      | Some next -> scan (Some next)
                      | None -> Ok None))
            in
            scan None)

(* No --last and no session id resolves to None before
   any lookup. *)
let resolve_resume_thread_id ~last ~session_id =
  if last then `Last
  else
    match session_id with
    | None -> `None
    | Some id -> `Named id

(* server_request_method_name: the serialized "method"
   field, else "unknown". *)
let server_request_method_name serialized_method =
  Option.value serialized_method ~default:"unknown"


(* ---- managed permission re-resolution (config permission_config
   + core managed-downgrade validation, classified inputs) ---- *)

(* resolve_permission_config: an explicit sandbox override wins;
   an explicit session-flags default_permissions retains the
   named selection; otherwise the highest layer (low-to-high
   scan) that selects sandbox_mode / default_permissions decides,
   falling back to named, then legacy.  Layers enter low-to-high
   as (has_sandbox_mode, has_default_permissions). *)
let resolve_permission_config ~sandbox_mode_override
    ~session_flags_default_permissions ~effective_default_permissions
    ~effective_sandbox_mode ~layers_low_to_high =
  match sandbox_mode_override with
  | Some mode -> Resolution_legacy mode
  | None ->
      let named =
        Option.map
          (fun id -> Resolution_named id)
          effective_default_permissions
      in
      if session_flags_default_permissions then
        Option.value named ~default:Resolution_none
      else
        let selection =
          List.fold_left
            (fun selection (has_sandbox_mode, has_default_permissions) ->
              let selection =
                if has_sandbox_mode then
                  Option.map
                    (fun mode -> Resolution_legacy mode)
                    effective_sandbox_mode
                else selection
              in
              if has_default_permissions then named else selection)
            None layers_low_to_high
        in
        (match selection with
        | Some resolution -> resolution
        | None -> (
            match named with
            | Some resolution -> resolution
            | None -> (
                match effective_sandbox_mode with
                | Some mode -> Resolution_legacy mode
                | None -> Resolution_none)))

(* SandboxModeRequirement for a selector: the danger selectors
   (legacy danger-full-access, :danger-full-access) require the
   danger mode; a named profile with full-disk write requires
   workspace-write; anything else read-only. *)
let sandbox_mode_requirement_of_selector = function
  | Resolution_legacy Danger_full_access
  | Resolution_named ":danger-full-access" ->
      Danger_full_access
  | Resolution_legacy mode -> mode
  | Resolution_named ":workspace" -> Workspace_write
  | Resolution_named _ -> Workspace_write
  | Resolution_none -> Read_only

(* Managed constrain + Never validation: when requirements
   downgrade a danger request to the read-only profile, pairing
   it with approval_policy=never is a hard error (approvals
   disabled on a silent fallback is the fail-open arm); with
   approvals on, the downgrade proceeds and the original
   selector is what resume/fork must transmit for validation. *)
let managed_downgrade_validation ~original_requirement
    ~constrained_is_read_only ~approval_policy =
  if
    original_requirement = Danger_full_access
    && constrained_is_read_only
    && approval_policy = "never"
  then
    Error
      "`approval_policy = \"never\"` cannot be used because requirements \
       do not allow `sandbox_mode = \"danger-full-access\"`; Codex would \
       fall back to read-only permissions with approvals disabled. Choose \
       an `approval_policy` based on what you need, such as \
       `on-request`, or choose an allowed sandbox mode."
  else Ok ()

(* Named profile effective filesystem entries, sorted: the
   reload-equality surface for a transmitted selector. *)
let named_profile_effective_entries profiles profile_id =
  match List.assoc_opt profile_id profiles with
  | None -> []
  | Some entries -> List.sort compare entries
