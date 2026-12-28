(* Unit-test transcription round 9 (appserver line):
   feature-disabled fail-closed gates, semantic 1:1 from
   upstream app-server/src/request_processors/
   thread_goal_processor.rs (thread_goal_set_inner /
   thread_goal_get_inner / thread_goal_clear_inner check
   Feature::Goals before parse_thread_id_for_request),
   request_processors/plugins.rs
   (load_plugin_share_config_and_auth gates every
   plugin/share/* arm on Feature::Plugins with the
   "is not enabled" wording; plugin_share_save_response /
   plugin_share_update_targets_response /
   plugin_share_checkout_response then gate on
   Feature::PluginSharing with the "is disabled" wording,
   before the remote-id shape check; list and delete do not
   check PluginSharing), external_agent_migration/
   processor.rs (import rejects a MEMORY item when
   Feature::ExternalAgentMemoryImport is off, before the
   empty-selection check; a config load failure resolves
   include_memory to false), features/src/lib.rs (goals /
   plugins / plugin_sharing / external_agent_memory_import
   are Stable, default_enabled true) and error_code.rs
   (invalid_request = -32600 for every gate here).

   Lion four-class: pure semantic = gate tables, wording and
   guard order below plus feature resolution precedence
   (managed requirement, else explicit config, else runtime
   enablement, else spec default -- the same precedence the
   experimentalFeature/list and thread/memory/read arms
   already use); mock IO = in-process session probes in
   codex_selftest.ml (config.toml [features] disables each
   gate, requirements.toml re-enables, malformed config
   disables memory import, enabled arms not over-blocked);
   blocked = live remote plugin share service / goal runtime
   effects / migration execution behind an enabled gate and
   the 14 native census arms (13 windows / 1 macOS, cfg
   re-audited this round, none fake-converted);
   implementation detail = config load error wording on the
   plugin-share and goal arms (upstream load_latest_config /
   startup config supply).

   Guard order transcribed: typed params decode first
   (serde precedes the processor), then the feature gate,
   then thread-id parse / remote-id shape / memory
   selection.  ococ overlap: none (no app-server feature
   gate surface); registered only. *)

let blocked_count = 14
let blocked_windows_count = 13
let blocked_macos_count = 1
let blocked_converted_this_round = 0

let transcribed_modules =
  [
    ( "app-server/src/request_processors/\
       thread_goal_processor.rs",
      0 );
    ("app-server/src/request_processors/plugins.rs", 0);
    ("app-server/src/external_agent_migration/processor.rs", 0);
    ("features/src/lib.rs", 0);
    ("app-server/src/error_code.rs", 0);
  ]

let invalid_request_error_code = -32600

(* features/src/lib.rs FeatureSpec rows: all Stable,
   default_enabled true, so an explicit disable is the only
   way any gate below fires. *)
let feature_defaults =
  [
    ("goals", true);
    ("plugins", true);
    ("plugin_sharing", true);
    ("external_agent_memory_import", true);
  ]

let feature_default_enabled key =
  Option.value (List.assoc_opt key feature_defaults) ~default:false

(* Resolution precedence shared with experimentalFeature/list:
   managed requirement wins, then explicit config, then
   runtime enablement (experimentalFeature/enablement/set),
   then the spec default. *)
let effective_feature_enabled ~requirement ~explicit_config
    ~runtime_enablement ~default_enabled =
  match requirement with
  | Some value -> value
  | None -> (
      match explicit_config with
      | Some value -> value
      | None -> (
          match runtime_enablement with
          | Some value -> value
          | None -> default_enabled))

(* ---- thread/goal/* (Feature::Goals) ---- *)

let goals_disabled_error = "goals feature is disabled"

let goal_methods =
  [ "thread/goal/set"; "thread/goal/get"; "thread/goal/clear" ]

let goal_gate_error ~goals_enabled method_ =
  if List.mem method_ goal_methods && not goals_enabled then
    Some goals_disabled_error
  else None

(* ---- plugin/share/* (Feature::Plugins, then PluginSharing) ---- *)

let plugin_sharing_not_enabled_error = "plugin sharing is not enabled"
let plugin_sharing_disabled_error = "plugin sharing is disabled"

let share_methods =
  [
    "plugin/share/save";
    "plugin/share/updateTargets";
    "plugin/share/list";
    "plugin/share/checkout";
    "plugin/share/delete";
  ]

(* save/updateTargets/checkout re-check PluginSharing after
   load_plugin_share_config_and_auth; list/delete stop at the
   Plugins gate. *)
let share_sharing_gated_methods =
  [
    "plugin/share/save";
    "plugin/share/updateTargets";
    "plugin/share/checkout";
  ]

let share_gate_error ~plugins_enabled ~plugin_sharing_enabled method_ =
  if not (List.mem method_ share_methods) then None
  else if not plugins_enabled then
    Some plugin_sharing_not_enabled_error
  else if
    List.mem method_ share_sharing_gated_methods
    && not plugin_sharing_enabled
  then Some plugin_sharing_disabled_error
  else None

(* ---- externalAgentConfig/import MEMORY item ---- *)

let memory_import_disabled_error =
  "external agent memory import is disabled"

let memory_import_selection_error =
  "memory import requires at least one selected memory"

(* Disabled beats empty-selection; a non-memory import is
   never gated by the memory feature. *)
let memory_import_gate_error ~memory_import_enabled ~has_memory_item
    ~has_unselected_memory =
  if has_memory_item && not memory_import_enabled then
    Some memory_import_disabled_error
  else if has_unselected_memory then
    Some memory_import_selection_error
  else None
