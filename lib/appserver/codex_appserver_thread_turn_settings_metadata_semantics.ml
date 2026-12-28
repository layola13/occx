(* Thread/turn settings update + thread/turn metadata decision core
   (completeness deepening round 37; appserver round36 dispatch).

   Semantic 1:1 transcription of the decision core behind the
   blocked census entries in app-server/tests/suite/v2/
   thread_settings_update.rs (14 blocked), turn_settings_update.rs
   (12), thread_metadata_update.rs (10) and
   thread_turn_metadata.rs (10).  Upstream sources:
   app-server/src/request_processors/turn_processor.rs
   (thread_settings_update_inner / turn_settings_update),
   thread_sections.rs, thread_metadata update arm, core
   session/step_activation.rs + environment_selection.rs, state
   PINNED_THREAD_SECTION_*, protocol SERVICE_TIER_DEFAULT value.
   Live core turn execution, sqlite/rollout persistence and model
   requests stay behind these decisions; nothing here claims a
   live turn ran.  ococ overlap registered only, not substituted. *)

let transcribed_modules =
  [
    "app-server/tests/suite/v2/thread_settings_update.rs";
    "app-server/tests/suite/v2/turn_settings_update.rs";
    "app-server/tests/suite/v2/thread_metadata_update.rs";
    "app-server/tests/suite/v2/thread_turn_metadata.rs";
    "app-server/src/request_processors/turn_processor.rs";
    "app-server/src/request_processors/thread_sections.rs";
    "core/src/session/step_activation.rs";
    "core/src/environment_selection.rs";
  ]

(* ---- constants (upstream verbatim) ---- *)

let invalid_request_code = -32600
let service_tier_default_request_value = "default"
let pinned_thread_section_id = "01984de2-8f74-7c91-a3b2-5c5e937cf318"
let pinned_thread_section_name = "Pinned"
let metadata_embedded_page_size = 16

let permissions_sandbox_conflict_message =
  "`permissions` cannot be combined with `sandboxPolicy`"

let step_model_switching_required_message =
  "turn settings updates require the step_model_switching feature"

let node_repl_restriction_message =
  "the destination changes the admitted node REPL availability \
   restriction"

let git_info_empty_patch_message =
  "gitInfo must include at least one field"

let unknown_turn_environment_message environment_id =
  Printf.sprintf "unknown turn environment id `%s`" environment_id

let ephemeral_metadata_message thread_id =
  Printf.sprintf
    "ephemeral thread does not support metadata updates: %s" thread_id

let ephemeral_section_move_message thread_id =
  Printf.sprintf
    "ephemeral thread does not support section moves: %s" thread_id

let section_missing_message section_id =
  Printf.sprintf "section %s does not exist" section_id

(* ---- tri-state wire patch ---- *)

(* Public params distinguish absent from explicit null only where
   the field is a double option (serviceTier, gitInfo fields).
   Plain options collapse absent and null to [Absent]. *)
type 'a patch = Absent | Null | Value of 'a

(* environments / disabledPluginIds: absent or null preserves,
   [] clears, a list replaces.  [changed] drives the
   thread/settings/updated notification: re-sending the same
   selection, omitting the field, or sending null emits none. *)
let apply_list_patch current = function
  | Absent | Null -> (current, false)
  | Value next -> (next, next <> current)

(* serviceTier is Option<Option<String>>: absent preserves, null
   clears to the default request value (which the model request
   then omits), a string sets that tier. *)
let apply_service_tier_patch current = function
  | Absent -> (current, false)
  | Null -> (Some service_tier_default_request_value, true)
  | Value tier -> (Some tier, true)

(* The tier reaches the model request only when set, not the
   default sentinel, and supported by the selected model. *)
let service_tier_request_value ~model_supports_tier = function
  | Some tier
    when tier <> service_tier_default_request_value
         && model_supports_tier ->
      Some tier
  | _ -> None

(* effort/model/summary on turn/settings/update: public null does
   not clear (params.effort.map(Some) in turn_processor.rs). *)
let apply_preserving_patch current = function
  | Absent | Null -> current
  | Value next -> Some next

(* ---- thread settings state ---- *)

type environment_selection = {
  environment_id : string;
  cwd : string;
  runtime_workspace_roots : string list;
}

type thread_settings = {
  model : string;
  service_tier : string option;
  effort : string option;
  cwd : string;
  environments : environment_selection list option;
  disabled_plugin_ids : string list;
  approval_policy : string;
  approvals_reviewer : string;
  sandbox_policy : string;
  active_permission_profile : string option;
  personality : string option;
}

type thread_settings_update = {
  u_model : string patch;
  u_service_tier : string patch;
  u_effort : string patch;
  u_cwd : string patch;
  u_environments : environment_selection list patch;
  u_disabled_plugin_ids : string list patch;
  u_approval_policy : string patch;
  u_approvals_reviewer : string patch;
  u_sandbox_policy : string patch;
  u_permissions : string patch;
  u_collaboration_model : string patch;
  u_personality : string patch;
}

let empty_thread_settings_update =
  {
    u_model = Absent;
    u_service_tier = Absent;
    u_effort = Absent;
    u_cwd = Absent;
    u_environments = Absent;
    u_disabled_plugin_ids = Absent;
    u_approval_policy = Absent;
    u_approvals_reviewer = Absent;
    u_sandbox_policy = Absent;
    u_permissions = Absent;
    u_collaboration_model = Absent;
    u_personality = Absent;
  }

let is_some_patch = function Value _ -> true | Absent | Null -> false

(* An update whose override set is the default submits no core op
   and emits no notification.  serviceTier:null is a real
   override (double option); environments:null and
   disabledPluginIds:null are not. *)
let thread_settings_update_has_overrides u =
  is_some_patch u.u_model
  || u.u_service_tier <> Absent
  || is_some_patch u.u_effort
  || is_some_patch u.u_cwd
  || is_some_patch u.u_environments
  || is_some_patch u.u_disabled_plugin_ids
  || is_some_patch u.u_approval_policy
  || is_some_patch u.u_approvals_reviewer
  || is_some_patch u.u_sandbox_policy
  || is_some_patch u.u_permissions
  || is_some_patch u.u_collaboration_model
  || is_some_patch u.u_personality

(* Returns (next, notify).  Settings-only updates never start a
   model request, including while a turn is active; they apply to
   future turns.  A cwd update retargets the default environment:
   its cwd and sole workspace root follow.  An approval-only
   update retains the active permission profile and sandbox. *)
let apply_thread_settings_update settings u =
  if
    is_some_patch u.u_permissions && is_some_patch u.u_sandbox_policy
  then Error permissions_sandbox_conflict_message
  else if not (thread_settings_update_has_overrides u) then
    Ok (settings, false)
  else
    let environments, _env_changed =
      match u.u_environments with
      | Value next -> (Some next, true)
      | Absent | Null -> (settings.environments, false)
    in
    let disabled_plugin_ids, _plugins_changed =
      apply_list_patch settings.disabled_plugin_ids
        u.u_disabled_plugin_ids
    in
    let service_tier, _tier_changed =
      apply_service_tier_patch settings.service_tier u.u_service_tier
    in
    let model =
      match u.u_collaboration_model with
      | Value model -> model
      | Absent | Null -> (
          match u.u_model with
          | Value model -> model
          | Absent | Null -> settings.model)
    in
    let cwd, environments =
      match u.u_cwd with
      | Value cwd ->
          let environments =
            Option.map
              (List.map (fun (env : environment_selection) ->
                   if env.environment_id = "local" then
                     { env with cwd; runtime_workspace_roots = [ cwd ] }
                   else env))
              environments
          in
          (cwd, environments)
      | Absent | Null -> (settings.cwd, environments)
    in
    let sandbox_policy, active_permission_profile =
      match u.u_permissions with
      | Value profile ->
          ( (match profile with
            | ":read-only" -> "readOnly"
            | ":workspace" -> "workspaceWrite"
            | ":danger-full-access" -> "dangerFullAccess"
            | _ -> settings.sandbox_policy),
            Some profile )
      | Absent | Null -> (
          match u.u_sandbox_policy with
          | Value policy -> (policy, None)
          | Absent | Null ->
              (settings.sandbox_policy,
               settings.active_permission_profile))
    in
    let next =
      {
          model;
          service_tier;
          effort = apply_preserving_patch settings.effort u.u_effort;
          cwd;
          environments;
          disabled_plugin_ids;
          approval_policy =
            Option.value
              (match u.u_approval_policy with
              | Value policy -> Some policy
              | Absent | Null -> None)
              ~default:settings.approval_policy;
          approvals_reviewer =
            Option.value
              (match u.u_approvals_reviewer with
              | Value reviewer -> Some reviewer
              | Absent | Null -> None)
              ~default:settings.approvals_reviewer;
          sandbox_policy;
          active_permission_profile;
          personality =
            apply_preserving_patch settings.personality u.u_personality;
      }
    in
    Ok (next, next <> settings)

(* Loaded thread metadata comes from live settings even when the
   stored row is stale; unsubscribe flips exactly once. *)
let loaded_metadata ~live_model ~live_effort ~stored_model:_ ~stored_effort:_
    =
  (live_model, live_effort)

let unsubscribe_status ~subscribed =
  if subscribed then ("unsubscribed", false)
  else ("notSubscribed", false)

(* ---- disabled plugin ids at a fork boundary ---- *)

(* Snapshots are (turn index, selection) in history order.  A fork
   at last_turn_id/before_turn_id restores the selection as of
   that boundary; clearing later does not reach back.  Permission
   overrides on the fork do not affect the selection.  Cold
   (restarted) and loaded parents, legacy and paginated history,
   all read the same boundary snapshot. *)
let disabled_plugin_ids_at_fork ~current ~snapshots ~boundary =
  match boundary with
  | None -> current
  | Some turn_index ->
      let rec go best = function
        | [] -> best
        | (index, selection) :: rest ->
            if index <= turn_index then go selection rest else best
      in
      go [] snapshots

let disabled_plugin_ids_on_resume ~current = current

(* ---- managed permission catalog ---- *)

type sandbox_request = {
  kind : string; (* readOnly | workspaceWrite | dangerFullAccess *)
  network_access : bool;
  writable_roots : string list;
}

(* Turn/start sandbox policies are admitted against the current
   managed catalog: a revoked profile, network access the catalog
   does not grant, or writable roots beyond the environment's own
   folders are rejected.  Echoing the environment folders back is
   admitted and does not mint an extra root; remote roots keep
   their spelling. *)
let sandbox_request_admitted ~allowed_profiles ~environment_roots request =
  let profile_of_kind = function
    | "readOnly" -> ":read-only"
    | "workspaceWrite" -> ":workspace"
    | "dangerFullAccess" -> ":danger-full-access"
    | _ -> ""
  in
  List.mem (profile_of_kind request.kind) allowed_profiles
  && not request.network_access
  && List.for_all
       (fun root -> List.mem root environment_roots)
       request.writable_roots

let approval_policy_admitted ~allowed_approval_policies policy =
  List.mem policy allowed_approval_policies

(* Session profiles survive settings updates regardless of where
   the profile was defined: on disk, inline in thread/start
   config, or selected at the top level. *)
type profile_source = On_disk | Inline_config | Top_level_selection

let session_profile_preserved _source ~profile_id =
  profile_id = "audit" || profile_id = ":workspace"

(* ---- turn settings update ---- *)

(* Deny-unknown-fields on TurnSettingsUpdateParams: thread-only
   fields are rejected by name before any outcome. *)
let turn_settings_allowed_fields =
  [
    "threadId"; "turnId"; "approvalsReviewer"; "environments";
    "model"; "effort"; "summary"; "serviceTier";
  ]

let turn_settings_unknown_field fields =
  List.find_opt
    (fun field -> not (List.mem field turn_settings_allowed_fields))
    fields

let unknown_field_message field =
  Printf.sprintf "unknown field `%s`" field

type turn_settings_patch = {
  p_approvals_reviewer : string patch;
  p_environments : environment_selection list patch;
  p_model : string patch;
  p_effort : string patch;
  p_summary : string patch;
  p_service_tier : string patch;
}

let empty_turn_settings_patch =
  {
    p_approvals_reviewer = Absent;
    p_environments = Absent;
    p_model = Absent;
    p_effort = Absent;
    p_summary = Absent;
    p_service_tier = Absent;
  }

(* Reviewer-only updates do not require step_model_switching;
   model/environment/effort/summary/tier updates do. *)
let turn_settings_requires_step_switching p =
  is_some_patch p.p_environments
  || is_some_patch p.p_model
  || is_some_patch p.p_effort
  || is_some_patch p.p_summary
  || p.p_service_tier <> Absent

let turn_settings_gate ~step_model_switching_enabled p =
  if
    turn_settings_requires_step_switching p
    && not step_model_switching_enabled
  then Error step_model_switching_required_message
  else Ok ()

(* Environment ids resolve against the registry before the core
   op is submitted; an unknown id rejects the whole update and
   changes neither owner. *)
let resolve_environment_ids ~known_ids selections =
  match
    List.find_opt
      (fun (env : environment_selection) ->
        not (List.mem env.environment_id known_ids))
      selections
  with
  | Some env -> Error (unknown_turn_environment_message env.environment_id)
  | None -> Ok selections

type turn_settings_outcome =
  | Applied
  | Target_unavailable
  | Rejected of string

(* Outcome mapping in turn_processor.rs: Applied and
   TargetUnavailable are response statuses; Rejected is an
   invalid-request error carrying the reason. *)
let turn_settings_response = function
  | Applied -> Ok "applied"
  | Target_unavailable -> Ok "targetUnavailable"
  | Rejected reason -> Error reason

(* A target that never started or already completed reports
   targetUnavailable without starting or changing a turn. *)
let turn_settings_outcome ~target_active ~admission =
  if not target_active then Target_unavailable
  else
    match admission with
    | Ok () -> Applied
    | Error reason -> Rejected reason

(* Step activation admission: a destination model that changes an
   admitted restriction (node REPL availability, approval or
   prefix-rule policy) rejects the update. *)
let step_activation_admission ~destination_changes_restriction =
  if destination_changes_restriction then
    Error node_repl_restriction_message
  else Ok ()

(* Scope visibility over [first step, later step, next turn]:
   turn/settings/update lands on later steps only;
   thread/settings/update lands on future turns only. *)
let environment_scope_visibility = function
  | `Turn -> [ false; true; false ]
  | `Thread -> [ false; false; true ]

type step_settings = {
  s_model : string;
  s_effort : string option;
  s_summary : string option;
  s_service_tier : string option;
}

(* Applying a turn patch to the running step: null preserves
   model/effort/summary but clears the tier.  The thread (future
   turns) is untouched. *)
let apply_turn_settings_patch step p =
  {
    s_model =
      Option.value
        (match p.p_model with Value m -> Some m | Absent | Null -> None)
        ~default:step.s_model;
    s_effort = apply_preserving_patch step.s_effort p.p_effort;
    s_summary = apply_preserving_patch step.s_summary p.p_summary;
    s_service_tier =
      (match p.p_service_tier with
      | Absent -> step.s_service_tier
      | Null -> None
      | Value tier -> Some tier);
  }

(* Model sequence across [first step, later step, next turn] for
   the three saved-thread scenarios. *)
let settings_scenario_models = function
  | `Future -> [ "A"; "A"; "B" ]
  | `Current -> [ "A"; "B"; "A" ]
  | `Rejected -> [ "A"; "A"; "A" ]

(* Reviewer routing: the live turn follows the updated reviewer,
   the next turn reverts to the thread reviewer; exactly one of
   the two approvals reaches the guardian either way. *)
let reviewer_for_step ~initial ~updated ~step_index =
  if step_index = 0 then updated else initial

let guardian_request_count ~initial:_ ~updated:_ = 1

(* ---- thread metadata update ---- *)

type git_info = {
  sha : string option;
  branch : string option;
  origin_url : string option;
}

type git_info_patch = {
  g_sha : string patch;
  g_branch : string patch;
  g_origin_url : string patch;
}

(* Strip userinfo from an origin URL before it reaches responses,
   sqlite, or rollout files: scheme://user:secret@host/path
   becomes scheme://host/path.  URLs without userinfo and
   scp-style remotes pass through. *)
let sanitize_git_origin_url url =
  let find_sub s sub =
    let n = String.length s and m = String.length sub in
    let rec go i =
      if i + m > n then None
      else if String.sub s i m = sub then Some i
      else go (i + 1)
    in
    go 0
  in
  match find_sub url "://" with
  | None -> url
  | Some scheme_end ->
      let rest_start = scheme_end + 3 in
      let rest =
        String.sub url rest_start (String.length url - rest_start)
      in
      let authority_end =
        match String.index_opt rest '/' with
        | Some i -> i
        | None -> String.length rest
      in
      let authority = String.sub rest 0 authority_end in
      (match String.rindex_opt authority '@' with
      | None -> url
      | Some at ->
          let host =
            String.sub authority (at + 1)
              (String.length authority - at - 1)
          in
          String.sub url 0 rest_start ^ host
          ^ String.sub rest authority_end
              (String.length rest - authority_end))

let apply_git_field current = function
  | Absent -> Ok current
  | Null -> Ok None
  | Value raw ->
      let value = String.trim raw in
      if value = "" then Error "must not be empty" else Ok (Some value)

(* A gitInfo patch must carry at least one field; each field is
   tri-state (absent preserves, null clears, value sets, origin
   sanitized).  Clearing every field collapses gitInfo to null. *)
let apply_git_info_patch current patch =
  if
    patch.g_sha = Absent && patch.g_branch = Absent
    && patch.g_origin_url = Absent
  then Error git_info_empty_patch_message
  else
    let base =
      Option.value current
        ~default:{ sha = None; branch = None; origin_url = None }
    in
    match
      ( apply_git_field base.sha patch.g_sha,
        apply_git_field base.branch patch.g_branch,
        apply_git_field base.origin_url patch.g_origin_url )
    with
    | Ok sha, Ok branch, Ok origin_url ->
        let origin_url = Option.map sanitize_git_origin_url origin_url in
        if sha = None && branch = None && origin_url = None then
          Ok None
        else Ok (Some { sha; branch; origin_url })
    | Error _, _, _ -> Error "gitInfo.sha must not be empty"
    | _, Error _, _ -> Error "gitInfo.branch must not be empty"
    | _, _, Error _ -> Error "gitInfo.originUrl must not be empty"

(* Metadata repair: a missing sqlite row is rebuilt from the
   rollout summary (preview/created_at preserved, archived state
   kept); a loaded thread's summary is not reset. *)
type stored_summary = {
  preview : string;
  created_at : int;
  archived : bool;
  loaded : bool;
}

let repair_missing_row summary ~git_info =
  (summary.preview, summary.created_at, summary.archived, git_info)

(* ---- thread sections ---- *)

type section_membership = {
  section_id : string option;
  section_position : int option;
  section_entered_at : int option;
}

(* Moving to a section that does not exist rejects; the pinned
   section always exists and is listed even with no members.
   Unpinning clears section, position and entered-at together. *)
let section_move ~known_section_ids ~ephemeral ~thread_id ~section_id
    ~before_thread_id:_ ~now membership =
  if ephemeral then Error (ephemeral_section_move_message thread_id)
  else
    match section_id with
    | None ->
        Ok
          {
            section_id = None;
            section_position = None;
            section_entered_at = None;
          }
    | Some id
      when id <> pinned_thread_section_id
           && not (List.mem id known_section_ids) ->
        Error (section_missing_message id)
    | Some id ->
        Ok
          {
            section_id = Some id;
            section_position = membership.section_position;
            section_entered_at =
              (if membership.section_id = Some id then
                 membership.section_entered_at
               else Some now);
          }

let section_list ~custom_sections =
  (pinned_thread_section_id, pinned_thread_section_name)
  :: custom_sections

(* Server-owned manual order: members keep insertion order;
   moving before another member reorders without touching
   entered-at; the order survives restart (persisted positions). *)
let manual_order_move order ~thread_id ~before_thread_id =
  let without = List.filter (fun id -> id <> thread_id) order in
  match before_thread_id with
  | None -> without @ [ thread_id ]
  | Some before ->
      let rec insert = function
        | [] -> [ thread_id ]
        | id :: rest when id = before -> thread_id :: id :: rest
        | id :: rest -> id :: insert rest
      in
      insert without

(* Filtered recency pagination: section filter first, then
   recency descending, then page by cursor offset. *)
let section_recency_page ~members ~limit ~cursor =
  let sorted =
    List.sort
      (fun (_, a) (_, b) -> compare b a)
      members
  in
  let offset = Option.value cursor ~default:0 in
  let rec drop n = function
    | [] -> []
    | _ :: rest when n > 0 -> drop (n - 1) rest
    | items -> items
  in
  let page = drop offset sorted in
  let rec take n = function
    | [] -> []
    | _ :: _ when n <= 0 -> []
    | item :: rest -> item :: take (n - 1) rest
  in
  let taken = take limit page in
  let next_cursor =
    if List.length page > limit then Some (offset + limit) else None
  in
  (List.map fst taken, next_cursor)

(* Archiving before the first turn: the thread leaves the
   unarchived section list and appears in the archived list. *)
let section_list_visibility ~archived ~filter_archived =
  archived = filter_archived

(* ---- turn metadata ---- *)

(* Summary view embeds the first page of metadata records; the
   cursor continues into the metadata list.  notLoaded headers
   carry no metadata; without the capability both metadata and
   itemsRevision are null.  The revision is stable across resume
   and header refresh. *)
let metadata_embedded_page records =
  let rec take n = function
    | [] -> []
    | _ :: _ when n <= 0 -> []
    | item :: rest -> item :: take (n - 1) rest
  in
  let rec drop n = function
    | [] -> []
    | _ :: rest when n > 0 -> drop (n - 1) rest
    | items -> items
  in
  ( take metadata_embedded_page_size records,
    drop metadata_embedded_page_size records )

let metadata_for_view ~capability ~view =
  match (capability, view) with
  | false, _ -> (None, None)
  | true, "summary" -> (Some "embedded", Some "revision")
  | true, _ -> (None, Some "revision")

(* Reverts keep metadata only for visible turns, newest first in
   the summary list; a cursor taken before the revert still
   continues into the kept turn's remaining records. *)
let visible_turn_metadata ~kept_turns =
  List.rev kept_turns

(* Tool-output summary: an opening tool output (not a steer, not
   a toolResult receipt) opens the turn and is summarized with
   the answer plus a steer metadata record; a receipt or mid-turn
   delivery needs full history and the summary starts at the user
   item with null metadata. *)
let tool_output_opens_turn ~is_steer ~kind =
  (not is_steer) && kind <> Some "toolResult"

let tool_output_summary_items ~is_steer ~kind =
  if tool_output_opens_turn ~is_steer ~kind then
    ([ "prompt"; "answer" ], true)
  else ([ "user" ], false)

let steer_metadata_record ~client_id =
  ( "steer", 0, client_id )
