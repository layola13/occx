(* App config persistence / permission selection.
   Upstream (52baeae): app/config_persistence.rs (2286;
   non-test to line 1479).
   Transcription only; no pty/differential this round.
   ococ reuse (header-named, no dune dep per CONTRACT
   section 6): mini/mini_live loop+footer, tui_notty
   paint, tui_input editor, tui_dialog picker,
   permission.ml hybrid Once/Always/Reject shape
   (unchanged; permission-profile selection is codex
   wording over that gate), tui_util width/grapheme.
   ococ has no config layer stack, permission profiles,
   guardian auto-review preset or effective-config
   override sync; new-written codex surface.
   0 lines moved.  Approximations: Config/profile/policy
   as tags, async build/write/RPC as decision plans,
   JSON values as strings. *)

(* ---- wording / keys copied 1:1 ---- *)
let wait_connect_permissions =
  "Wait for the task to connect before selecting permissions."
let permission_newer_server =
  "Permission selection requires a newer app server."
let wait_permissions_change =
  "Wait for permissions to update before changing permissions."
let wait_permissions_switch =
  "Wait for permissions to update before switching tasks."
let approve_for_me_label = "Approve for me"
let ask_for_approval_label = "Ask for approval"
let reset_memories_wording = "Reset local memories."
let resume_model_key = "model"
let resume_effort_key = "model_reasoning_effort"
let resume_provider_key = "model_provider"
let approvals_reviewer_key = "approvals_reviewer"
let approval_policy_key = "approval_policy"
let approval_policy_on_request = "on-request"
let sandbox_mode_key = "sandbox_mode"
let sandbox_workspace_write = "workspace-write"
let memories_use_key = "memories.use_memories"
let memories_generate_key = "memories.generate_memories"

let permissions_updated label = "Permissions updated to " ^ label
let permission_requested label =
  "Permission selection requested: " ^ label
let failed_select_permissions error =
  "Failed to select permissions: " ^ error
let failed_set_profile profile error =
  "Failed to set permission profile `" ^ profile ^ "`: " ^ error

(* ---- build on runtime worker ---- *)
(* Tokio task output inline: large Config boxed off caller
   stack; network policy applied inside; panic resumes
   unwind; join error wraps "{context} task failed";
   build error wraps context. *)
type build_plan = Build_ok | Build_error_context
  | Build_panic_resume | Build_task_failed

let build_config_plan ~panicked ~join_failed ~build_failed =
  if panicked then Build_panic_resume
  else if join_failed then Build_task_failed
  else if build_failed then Build_error_context else Build_ok

(* resume_model_settings_for_overrides: accepted launch
   migration wins; else launch-layer model/effort/provider
   or harness model/provider -> Launch; else
   RestoreFromThread.  Only explicit overrides preserved. *)
type resume_model_plan = Resume_launch | Resume_restore_thread

let resume_model_plan ~accepted_migration ~harness_model
    ~launch_model ~launch_effort ~harness_provider
    ~launch_provider =
  if accepted_migration || harness_model || launch_model
     || launch_effort || harness_provider || launch_provider
  then Resume_launch else Resume_restore_thread

(* rebuild for cwd: overrides.cwd set; remote workspace
   uses local codex_home (remote home may be another
   machine) and restores base model_providers after
   build; error "Failed to rebuild config for cwd {cwd}". *)
let rebuild_home_plan ~remote_workspace =
  if remote_workspace then `Local_home else `Base_home

let rebuild_restore_providers_plan ~remote_workspace =
  remote_workspace

(* rebuild for profile (test/local setup): sandbox_mode
   and permission_profile cleared, default_permissions=
   profile; error wording with profile id. *)
let rebuild_profile_overrides profile =
  [ "cwd=widget_cwd"; "sandbox_mode=None";
    "permission_profile=None";
    "default_permissions=" ^ profile ]

(* ---- apply permission profile selection ---- *)
(* Order: reject pending; rebuild; approval policy on
   staged config; profile snapshot on app config;
   reviewer+network; commit app config; runtime policy
   override + widget policy; widget profile; widget
   reviewer/network; selected profile per thread;
   reviewer override or-keep; profile override from
   config; sync cached session; override_turn_context
   op (cwd/model/effort/summary/tier/collab None);
   history notice Permissions updated to {label}. *)
let apply_profile_order =
  [ "reject_pending"; "rebuild_profile_config";
    "set_approval_policy_staged"; "set_profile_app_config";
    "reviewer_network_staged"; "commit_app_config";
    "runtime_policy_override_widget_policy";
    "widget_profile"; "widget_reviewer_network";
    "selected_profile_insert"; "runtime_overrides";
    "sync_cached_session"; "override_turn_context_op";
    "permissions_updated_notice" ]

let apply_profile_failure = function
  | `Resolve -> "failed to resolve selected permission profile"
  | `Approval_policy ->
      "failed to set selected permission profile approval policy on app config"
  | `App_config ->
      "failed to set selected permission profile on app config"
  | `Chat_config ->
      "failed to set selected permission profile on chat config"

(* ---- select permission profile (server) ---- *)
(* Reject pending / no thread: retain input, error.
   already_selected: no requested entry, active id match,
   policy/reviewer match-or-absent.  Builtin ':' already
   selected: insert selected, submit pending initial
   message, no RPC.  Custom profiles always go to server
   (edited definitions reload; unchanged may emit no
   notification). *)
let already_selected_plan ~has_requested ~active_matches
    ~policy_matches ~reviewer_matches =
  (not has_requested) && active_matches && policy_matches
  && reviewer_matches

let builtin_profile profile =
  String.length profile > 0 && profile.[0] = ':'

type select_plan = Select_reject_pending | Select_no_thread
  | Select_builtin_already | Select_rpc
  | Select_rpc_ok | Select_rpc_newer_server
  | Select_rpc_error

let select_gate_plan ~pending ~has_thread ~already ~profile =
  if pending then Select_reject_pending
  else if not has_thread then Select_no_thread
  else if already && builtin_profile profile then Select_builtin_already
  else Select_rpc

(* RPC Ok(true): retain effective intent: policy =
   selection or previous requested or current; reviewer
   likewise; selected insert; requested insert only if
   not already_selected; info requested label; submit
   pending initial.  Ok(false): retain input + newer
   server error.  Err: retain + failed wording. *)
let retain_intent ~selection ~previous ~current =
  match selection with
  | Some _ -> selection
  | None -> (match previous with Some _ -> previous | None -> current)

let requested_insert_plan ~already_selected = not already_selected

(* reject pending change: current thread in
   pending_server_profiles.  Root switch: any pending
   thread not unavailable. *)
let reject_pending_change_plan ~has_thread ~pending_contains =
  has_thread && pending_contains

let reject_root_switch_plan pending_unavailable_flags =
  List.exists (fun unavailable -> not unavailable)
    pending_unavailable_flags

(* selected_server_profile: only current thread, only
   still-pending requested selection sent explicitly;
   server handles confirmed parent settings. *)
let selected_server_profile_plan ~is_current ~has_requested =
  is_current && has_requested

let clear_runtime_overrides_order =
  [ "approval_policy=None"; "approvals_reviewer=None";
    "permission_profile=None" ]

(* adopt attached: widget permissions/reviewer to app;
   explicit selection kept only if confirmed active id
   matches selected, else selected removed. *)
let adopt_attached_plan ~confirmed_active ~selected =
  match confirmed_active, selected with
  | Some active, Some sel when active = sel -> `Keep_override
  | _ -> `Remove_selected

(* adopt server: network cleared, widget authoritative,
   policy override explicit current, reviewer override
   kept-set for builtin ':' profile else filtered to
   current reviewer, profile override from config. *)
let adopt_server_reviewer_plan ~builtin_active
    ~previous_reviewer ~current_reviewer =
  if builtin_active then Some current_reviewer
  else if previous_reviewer = Some current_reviewer
  then previous_reviewer else None

(* adopt inherited: insert active id for thread, widget
   permissions/reviewer, profile override, policy and
   reviewer overrides cleared. *)
let adopt_inherited_order =
  [ "selected_insert_active"; "widget_permissions_reviewer";
    "profile_override_from_config"; "policy_override=None";
    "reviewer_override=None" ]

(* ---- refresh in-memory config ---- *)
(* Rebuild widget cwd, apply runtime overrides All,
   reload local settings, commit, sync dot availability,
   plugin mentions config, live preferences.
   Best-effort: warn + continue current config. *)
let refresh_config_order =
  [ "rebuild_widget_cwd"; "apply_runtime_overrides_all";
    "reload_local_settings"; "commit_config";
    "sync_dot_availability"; "sync_plugin_mentions";
    "refresh_live_preferences" ]

let refresh_best_effort_warn =
  "failed to refresh config before thread transition; continuing with current in-memory config"

(* Live preferences copied: max_conversation_width (wrap
   change schedules immediate reflow + redraw),
   terminal_resize_reflow_max_rows, session_picker_view,
   resume_cwd, status_line_provider; version notice,
   document links, status line refresh. *)
let live_preference_keys =
  [ "max_conversation_width";
    "terminal_resize_reflow_max_rows"; "session_picker_view";
    "resume_cwd"; "status_line_provider" ]

let wrap_width_changed_plan ~previous ~next = previous <> next

(* Overridden write effective read: cwd string, Ok
   response; Err warn + "{setting} were saved, but Codex
   could not refresh the effective config: {err}". *)
let overridden_refresh_error setting error =
  setting
  ^ " were saved, but Codex could not refresh the effective config: "
  ^ error

(* Resume rebuild fallback: same-cwd error uses current
   in-memory config (warn); cwd differs propagates. *)
let resume_fallback_plan ~build_failed ~cwds_differ =
  if not build_failed then `Use_rebuilt
  else if cwds_differ then `Propagate_error
  else `Use_fallback_warn

(* ---- runtime policy overrides ---- *)
type override_scope = Scope_all | Scope_explicit_only

(* Approval policy carry: ExplicitOnly error propagates
   "Failed to carry forward approval policy override";
   All warns + error message, continues.  Reviewer from
   runtime or Preserve-profile; profile snapshot +
   network likewise scoped. *)
let carry_failure_plan scope =
  match scope with
  | Scope_explicit_only -> `Propagate | Scope_all -> `Warn_continue

let carry_policy_wording =
  "Failed to carry forward approval policy override"
let carry_reviewer_wording = "Failed to carry forward approvals reviewer"
let carry_profile_wording =
  "Failed to carry forward permission profile override"

(* try_set helpers: warn log_message, user
   "{prefix}: {err}", false/None.  Builtin profile
   unsupported: "{log}: unsupported active permission
   profile" / "{prefix}: unsupported active permission
   profile `{id}`". *)
let try_set_error prefix error = prefix ^ ": " ^ error

(* ---- feature flags ---- *)
(* Empty updates no-op.  Per feature staged clone:
   set_enabled error "Failed to update experimental
   feature `{key}`: {err}"; GuardianApproval enable:
   approvals_reviewer edit, label Approve for me if
   reviewer changed, approval_policy on-request +
   sandbox_mode workspace-write edits, auto-review
   preset overrides; disable: clear reviewer edit,
   label Ask for approval if was not User.
   Persist batch first (live must not diverge on edit
   failure); write error logs + Failed to update
   experimental features.  OkOverridden: warn, saved-
   but-not-applied message, read effective + sync
   feature/auto-review state, return. *)
let feature_update_empty_plan count = count = 0

let guardian_label_plan ~enabled ~previous_is_auto_review
    ~previous_is_user =
  if enabled && not previous_is_auto_review then Some approve_for_me_label
  else if (not enabled) && not previous_is_user
  then Some ask_for_approval_label else None

let guardian_enable_edits =
  [ approvals_reviewer_key; approval_policy_key ^ "="
    ^ approval_policy_on_request;
    sandbox_mode_key ^ "=" ^ sandbox_workspace_write ]

let feature_overridden_wording message =
  "Experimental feature changes were saved but not applied: "
  ^ message

(* After persist: memory-tool enable notice if newly
   enabled, dot availability, runtime overrides patched,
   widget profile (Failed to enable Approve for me),
   sync cached session + override_turn_context op +
   replay-state op if submitted, history label notice.
   Overridden disabled guardian does not apply auto-review
   companions (effective sync decides). *)
let feature_apply_order =
  [ "persist_batch_first"; "sync_dot_availability";
    "memory_enable_notice_if_new"; "runtime_overrides";
    "widget_profile"; "sync_cached_session";
    "override_turn_context_op"; "permissions_label_notice" ]

(* ---- memory settings ---- *)
(* Edits only for changed use/generate; empty -> false.
   Persist batch; error Failed to save memory settings;
   overridden -> saved-not-applied + effective sync
   result.  With app server: generation change + thread
   -> thread_memory_mode_set, error Saved memory
   settings, but failed to update current thread.
   Reset: memory_reset, Reset local memories. *)
let memory_edits_plan ~use_changed ~generate_changed =
  (if use_changed then [ memories_use_key ] else [])
  @ (if generate_changed then [ memories_generate_key ] else [])

let memory_overridden_wording message =
  "Memory setting changes were saved but not applied: " ^ message

let memory_thread_mode_plan ~generation_edited ~changed
    ~has_thread =
  generation_edited && changed && has_thread

(* ---- reasoning ---- *)
let reasoning_label = function
  | None -> "default" | Some "none" -> "default"
  | Some effort -> effort

(* Conversation effort update clears ephemeral plan Ultra
   when leaving Ultra and plan effort is not Ultra;
   plan update symmetric for default.  Advanced apply:
   model + default effort when preset default exists,
   widget effort + plan effort set.  Default for model:
   preset supported efforts lookup. *)
let clear_ephemeral_plan_plan ~new_is_ultra
    ~current_is_ultra ~plan_is_ultra =
  (not new_is_ultra) && current_is_ultra && not plan_is_ultra

let clear_ephemeral_default_plan ~new_is_ultra
    ~plan_is_ultra ~default_is_ultra =
  (not new_is_ultra) && plan_is_ultra && not default_is_ultra

(* ---- theme / pet sync ---- *)
(* Theme/pet selection updates local settings + widget
   copy; pet disabled uses DISABLED_PET_ID; restore
   runtime theme from config on replacement, preserving
   live local settings + server auth requirement. *)
let sync_theme_order = [ "local_settings.tui.theme";
  "widget.set_tui_theme" ]
let sync_pet_order = [ "local_settings.tui.pet";
  "widget.set_tui_pet" ]

(* ---- effective config sync ---- *)
(* feature_enabled / approvals_reviewer / approval_policy
   / sandbox_mode / memories / features_toml parsed from
   effective JSON; missing keys keep current.  Auto-review
   sync only when guardian effectively enabled.
   remember_selected_profile stores active id.
   Windows sandbox verify after setup mode check.
   overridden_write_message extracts server message. *)
let effective_sync_keys =
  [ "features"; approvals_reviewer_key; approval_policy_key;
    sandbox_mode_key; "memories" ]

let auto_review_sync_plan ~guardian_effective = guardian_effective

let app_config_persistence_permissions_pins_hold =
  resume_model_plan ~accepted_migration:false
    ~harness_model:false ~launch_model:false
    ~launch_effort:false ~harness_provider:false
    ~launch_provider:false = Resume_restore_thread
  && builtin_profile ":read-only"
  && select_gate_plan ~pending:false ~has_thread:true
       ~already:true ~profile:":read-only"
     = Select_builtin_already
  && retain_intent ~selection:None ~previous:(Some "prev")
       ~current:(Some "cur") = Some "prev"
  && adopt_attached_plan ~confirmed_active:(Some "a")
       ~selected:(Some "b") = `Remove_selected
  && guardian_label_plan ~enabled:true
       ~previous_is_auto_review:false ~previous_is_user:true
     = Some approve_for_me_label
  && memory_edits_plan ~use_changed:true ~generate_changed:false
     = [ memories_use_key ]
  && reasoning_label None = "default"
  && clear_ephemeral_plan_plan ~new_is_ultra:false
       ~current_is_ultra:true ~plan_is_ultra:false
