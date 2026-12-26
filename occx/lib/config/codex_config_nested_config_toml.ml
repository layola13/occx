(* Typed nested config-TOML structs
   (config/src/config_toml.rs ForcedChatgptWorkspaceIds /
   OrchestratorToml / CloudToml / FeatureToggleToml /
   RolloutTraceToml / AutoReviewToml / ProjectConfig /
   GoalsToml / GhostSnapshotToml / CodeModeToml /
   ResponsesToml, protocol/src/config_types.rs TrustLevel,
   round 79).

   These structs were only reached through the generic
   field-check table in Codex_config_toml_types plus two
   hand-rolled extractors, which mis-worded or dropped arms:
   decode_projects kept the first sighting of a duplicated
   trust_level, reported a non-string trust_level as "wanted
   string or table" instead of the TrustLevel derive wording
   (and a datetime spelling likewise), and kept the first
   sighting of a duplicated project path instead of the
   HashMap last-wins; the FWorkspaceIds check let a datetime
   spelling containing a comma through the custom
   comma-separated rejection; duplicated cluster fields at
   the ConfigToml root were checked twice and extracted
   first-wins instead of duplicate-field; and the loader-state
   forced_chatgpt_workspaces extraction rejected TOML
   datetimes that deserialize as their string spelling.
   Those sites are fixed in Codex_config_toml_types /
   Codex_config_loader_state_surface; this module carries the
   typed serde surface that had no exact bodies, reusing the
   Codex_config_toml_types trust_level / project_config types
   and the Codex_config_policy_realtime_enums_toml
   CircuitBreakAction / ResponseProcessMode bodies (round 76).

   Serde shape:
   - Every struct carries only #[schemars(deny_unknown_fields)]
     (AutoReviewToml not even that): unknown keys are ignored
     by serde even repeated or ill-typed, and their values
     never decode.  Known fields decode in document order; a
     duplicate known field errors before its second value
     decodes, and an ill-typed first sighting errors first.
     No field is required: every field is Option and the
     structs derive Default upstream (all None), except
     ProjectConfig / ForcedChatgptWorkspaceIds, which derive
     no Default and none is invented here.
   - GhostSnapshotToml ignore_large_untracked_files /
     ignore_large_untracked_dirs carry the serde aliases
     ignore_untracked_files_over_bytes /
     large_untracked_dir_warning_threshold: an alias decodes
     into the canonical field, alias + canonical (either
     order) or the alias twice is a duplicate-field error
     naming the canonical field.  Encode writes canonical
     keys only.  Both fields are i64 (negative accepted; the
     legacy no-op values are not range-checked).
   - TrustLevel is rename_all = "lowercase" (trusted /
     untrusted) with a strum Display of the same spelling:
     an unknown string (a datetime deserializes as its
     spelling) is the unknown-variant wording, a non-string
     is "invalid type: ..., expected enum TrustLevel".
     ProjectConfig::is_trusted / is_untrusted are the
     Codex_config_toml_types project_is_trusted /
     project_is_untrusted bodies.
   - Integer fields keep their Rust widths: u32 fields
     (AutoReviewToml.timeout_ms, CodeModeToml.
     heartbeat_interval_s) reject out-of-range integers as
     "invalid value: integer `N`, expected u32"; usize / u64
     fields (RolloutTraceToml) reject negatives likewise;
     NonZeroU64 / NonZeroUsize fields (GoalsToml.
     max_goal_token_budget, AutoReviewToml.
     conversation_history_max_output_tokens) reject zero and
     negatives as "invalid value: integer `N`, expected a
     nonzero u64/usize"; any other shape is the matching
     "invalid type: ..., expected ..." wording (a float is
     not coerced).  String fields accept a TOML datetime as
     its string spelling.
   - ForcedChatgptWorkspaceIds is untagged with a custom
     Deserialize: a single string (datetime spelling
     included) is Single unless it contains a comma, which
     is the custom guidance error; a list of strings is
     Multiple (comma-bearing elements are fine, the empty
     list is fine); anything else is "data did not match
     any variant of untagged enum Repr" (the inner Repr, not
     the outer name).  into_vec wraps Single / passes
     Multiple through.  Serialize is the untagged derive:
     Single encodes as the bare string, Multiple as the
     array.  Debug is derived: Single("..") /
     Multiple(["..", ..]).
   - Serialize (structs): Option fields skip when None (the
     toml serializer drops None table values), present
     fields encode in declaration order, unknown keys drop,
     encode does not re-validate.  Debug is derived.

   Reuse note: ococ has no nested config-TOML struct surface
   (registration only, no linking). *)

module Apps = Codex_config_apps_config_toml
module Policy = Codex_config_policy_realtime_enums_toml
module T = Codex_toml
module Ty = Codex_config_toml_types

(* ---------- TrustLevel / ProjectConfig ---------- *)

type trust_level = Ty.trust_level = Trusted | Untrusted

let trust_level_to_string = function
  | Trusted -> "trusted"
  | Untrusted -> "untrusted"

(* strum Display, serialize_all = "lowercase" *)
let trust_level_display = trust_level_to_string

let trust_level_of_string = Ty.trust_level_of_string

let trust_level_debug = function
  | Trusted -> "Trusted"
  | Untrusted -> "Untrusted"

let decode_trust_level =
  Apps.decode_derive_enum "TrustLevel" [ "trusted"; "untrusted" ]
    trust_level_of_string

let encode_trust_level level = T.String (trust_level_to_string level)

type project_config = Ty.project_config = {
  trust_level : trust_level option;
}

let project_is_trusted = Ty.project_is_trusted
let project_is_untrusted = Ty.project_is_untrusted

(* ---------- struct types ---------- *)

type feature_toggle = { ft_enabled : bool option }

type orchestrator = {
  orch_skills : feature_toggle option;
  orch_mcp : feature_toggle option;
}

type cloud = { cloud_skills : feature_toggle option }

type rollout_trace = {
  rt_max_payload_bytes : int64 option;
  rt_max_bytes : int64 option;
}

type auto_review = {
  ar_timeout_ms : int64 option;
  ar_circuit_break_action : Policy.circuit_break_action option;
  ar_policy : string option;
  ar_experimental_conversation_history_prompt : string option;
  ar_conversation_history_max_output_tokens : int64 option;
}

type goals = { goals_max_goal_token_budget : int64 option }

type ghost_snapshot = {
  gs_ignore_large_untracked_files : int64 option;
  gs_ignore_large_untracked_dirs : int64 option;
  gs_disable_warnings : bool option;
}

type code_mode = { cm_heartbeat_interval_s : int64 option }

type responses = {
  resp_process_mode : Policy.response_process_mode option;
}

type forced_chatgpt_workspace_ids =
  | Single_workspace of string
  | Multiple_workspaces of string list

(* Derived Default upstream: every field None.  ProjectConfig
   and ForcedChatgptWorkspaceIds derive no Default. *)
let default_feature_toggle = { ft_enabled = None }
let default_orchestrator = { orch_skills = None; orch_mcp = None }
let default_cloud = { cloud_skills = None }

let default_rollout_trace =
  { rt_max_payload_bytes = None; rt_max_bytes = None }

let default_auto_review =
  {
    ar_timeout_ms = None;
    ar_circuit_break_action = None;
    ar_policy = None;
    ar_experimental_conversation_history_prompt = None;
    ar_conversation_history_max_output_tokens = None;
  }

let default_goals = { goals_max_goal_token_budget = None }

let default_ghost_snapshot =
  {
    gs_ignore_large_untracked_files = None;
    gs_ignore_large_untracked_dirs = None;
    gs_disable_warnings = None;
  }

let default_code_mode = { cm_heartbeat_interval_s = None }
let default_responses = { resp_process_mode = None }

(* ---------- scalar decoders ---------- *)

let decode_string value =
  match Apps.string_of_value value with
  | Some s -> Ok s
  | None -> Apps.invalid_type value "a string"

let decode_int expected in_range value =
  match value with
  | T.Integer i ->
      if in_range i then Ok i
      else
        Error
          (Printf.sprintf "invalid value: integer `%Ld`, expected %s" i
             expected)
  | _ -> Apps.invalid_type value expected

let decode_u32 =
  decode_int "u32" (fun i -> i >= 0L && i <= 4294967295L)

let decode_usize = decode_int "usize" (fun i -> i >= 0L)
let decode_u64 = decode_int "u64" (fun i -> i >= 0L)
let decode_i64 = decode_int "i64" (fun _ -> true)

let decode_nonzero_u64 =
  decode_int "a nonzero u64" (fun i -> i > 0L)

let decode_nonzero_usize =
  decode_int "a nonzero usize" (fun i -> i > 0L)

(* ---------- struct decoders ---------- *)

let decode_feature_toggle value =
  match value with
  | T.Table entries ->
      Apps.decode_struct entries default_feature_toggle
        [
          ( "enabled",
            Apps.opt_field Apps.decode_bool (fun _acc b ->
                { ft_enabled = b }) );
        ]
  | _ -> Apps.invalid_type value "struct FeatureToggleToml"

let decode_orchestrator value =
  match value with
  | T.Table entries ->
      Apps.decode_struct entries default_orchestrator
        [
          ( "skills",
            Apps.opt_field decode_feature_toggle (fun acc v ->
                { acc with orch_skills = v }) );
          ( "mcp",
            Apps.opt_field decode_feature_toggle (fun acc v ->
                { acc with orch_mcp = v }) );
        ]
  | _ -> Apps.invalid_type value "struct OrchestratorToml"

let decode_cloud value =
  match value with
  | T.Table entries ->
      Apps.decode_struct entries default_cloud
        [
          ( "skills",
            Apps.opt_field decode_feature_toggle (fun _acc v ->
                { cloud_skills = v }) );
        ]
  | _ -> Apps.invalid_type value "struct CloudToml"

let decode_rollout_trace value =
  match value with
  | T.Table entries ->
      Apps.decode_struct entries default_rollout_trace
        [
          ( "max_payload_bytes",
            Apps.opt_field decode_usize (fun acc n ->
                { acc with rt_max_payload_bytes = n }) );
          ( "max_bytes",
            Apps.opt_field decode_u64 (fun acc n ->
                { acc with rt_max_bytes = n }) );
        ]
  | _ -> Apps.invalid_type value "struct RolloutTraceToml"

let decode_auto_review value =
  match value with
  | T.Table entries ->
      Apps.decode_struct entries default_auto_review
        [
          ( "timeout_ms",
            Apps.opt_field decode_u32 (fun acc n ->
                { acc with ar_timeout_ms = n }) );
          ( "circuit_break_action",
            Apps.opt_field Policy.decode_circuit_break_action
              (fun acc v -> { acc with ar_circuit_break_action = v }) );
          ( "policy",
            Apps.opt_field decode_string (fun acc s ->
                { acc with ar_policy = s }) );
          ( "experimental_conversation_history_prompt",
            Apps.opt_field decode_string (fun acc s ->
                {
                  acc with
                  ar_experimental_conversation_history_prompt = s;
                }) );
          ( "conversation_history_max_output_tokens",
            Apps.opt_field decode_nonzero_usize (fun acc n ->
                {
                  acc with
                  ar_conversation_history_max_output_tokens = n;
                }) );
        ]
  | _ -> Apps.invalid_type value "struct AutoReviewToml"

let decode_project_config value =
  match value with
  | T.Table entries ->
      Apps.decode_struct entries { trust_level = None }
        [
          ( "trust_level",
            Apps.opt_field decode_trust_level (fun _acc v ->
                { trust_level = v }) );
        ]
  | _ -> Apps.invalid_type value "struct ProjectConfig"

let decode_goals value =
  match value with
  | T.Table entries ->
      Apps.decode_struct entries default_goals
        [
          ( "max_goal_token_budget",
            Apps.opt_field decode_nonzero_u64 (fun _acc n ->
                { goals_max_goal_token_budget = n }) );
        ]
  | _ -> Apps.invalid_type value "struct GoalsToml"

(* Alias spellings resolve to the canonical handler, so
   duplicate detection (and its error) names the canonical
   field, as in the field-check table. *)
let decode_ghost_snapshot value =
  match value with
  | T.Table entries ->
      let handlers =
        [
          ( "ignore_large_untracked_files",
            Apps.opt_field decode_i64 (fun acc n ->
                { acc with gs_ignore_large_untracked_files = n }) );
          ( "ignore_large_untracked_dirs",
            Apps.opt_field decode_i64 (fun acc n ->
                { acc with gs_ignore_large_untracked_dirs = n }) );
          ( "disable_warnings",
            Apps.opt_field Apps.decode_bool (fun acc b ->
                { acc with gs_disable_warnings = b }) );
        ]
      in
      let canonical = function
        | "ignore_untracked_files_over_bytes" ->
            "ignore_large_untracked_files"
        | "large_untracked_dir_warning_threshold" ->
            "ignore_large_untracked_dirs"
        | key -> key
      in
      let rec go seen acc = function
        | [] -> Ok acc
        | (k, v) :: rest -> (
            let name = canonical k in
            match List.assoc_opt name handlers with
            | None -> go seen acc rest
            | Some handler ->
                if List.mem name seen then Apps.duplicate_field name
                else (
                  match handler acc v with
                  | Ok acc -> go (name :: seen) acc rest
                  | Error _ as e -> e))
      in
      go [] default_ghost_snapshot entries
  | _ -> Apps.invalid_type value "struct GhostSnapshotToml"

let decode_code_mode value =
  match value with
  | T.Table entries ->
      Apps.decode_struct entries default_code_mode
        [
          ( "heartbeat_interval_s",
            Apps.opt_field decode_u32 (fun _acc n ->
                { cm_heartbeat_interval_s = n }) );
        ]
  | _ -> Apps.invalid_type value "struct CodeModeToml"

let decode_responses value =
  match value with
  | T.Table entries ->
      Apps.decode_struct entries default_responses
        [
          ( "process_mode",
            Apps.opt_field Policy.decode_response_process_mode
              (fun _acc v -> { resp_process_mode = v }) );
        ]
  | _ -> Apps.invalid_type value "struct ResponsesToml"

(* ---------- ForcedChatgptWorkspaceIds ---------- *)

let comma_guidance =
  "forced_chatgpt_workspace_id must be a single workspace ID string \
   or a TOML list of strings; comma-separated strings are not \
   supported. Use `forced_chatgpt_workspace_id = \
   [\"123e4567-e89b-42d3-a456-426614174000\", \
   \"123e4567-e89b-42d3-a456-426614174001\"]` instead."

let decode_forced_chatgpt_workspace_ids value =
  match Apps.string_of_value value with
  | Some s ->
      if String.contains s ',' then Error comma_guidance
      else Ok (Single_workspace s)
  | None -> (
      match value with
      | T.Array items ->
          let rec go acc = function
            | [] -> Ok (Multiple_workspaces (List.rev acc))
            | item :: rest -> (
                match Apps.string_of_value item with
                | Some s -> go (s :: acc) rest
                | None ->
                    Error
                      "data did not match any variant of untagged \
                       enum Repr")
          in
          go [] items
      | _ ->
          Error "data did not match any variant of untagged enum Repr")

let forced_chatgpt_workspace_ids_into_vec = function
  | Single_workspace value -> [ value ]
  | Multiple_workspaces values -> values

(* ---------- encode (derived Serialize) ---------- *)

let encode_feature_toggle toggle =
  T.Table
    (Apps.opt_entry "enabled" (fun b -> T.Boolean b) toggle.ft_enabled)

let encode_orchestrator orchestrator =
  T.Table
    (Apps.opt_entry "skills" encode_feature_toggle
       orchestrator.orch_skills
    @ Apps.opt_entry "mcp" encode_feature_toggle orchestrator.orch_mcp)

let encode_cloud cloud =
  T.Table
    (Apps.opt_entry "skills" encode_feature_toggle cloud.cloud_skills)

let encode_rollout_trace trace =
  T.Table
    (Apps.opt_entry "max_payload_bytes" (fun n -> T.Integer n)
       trace.rt_max_payload_bytes
    @ Apps.opt_entry "max_bytes" (fun n -> T.Integer n) trace.rt_max_bytes)

let encode_auto_review review =
  T.Table
    (Apps.opt_entry "timeout_ms" (fun n -> T.Integer n)
       review.ar_timeout_ms
    @ Apps.opt_entry "circuit_break_action"
        Policy.encode_circuit_break_action
        review.ar_circuit_break_action
    @ Apps.opt_entry "policy" (fun s -> T.String s) review.ar_policy
    @ Apps.opt_entry "experimental_conversation_history_prompt"
        (fun s -> T.String s)
        review.ar_experimental_conversation_history_prompt
    @ Apps.opt_entry "conversation_history_max_output_tokens"
        (fun n -> T.Integer n)
        review.ar_conversation_history_max_output_tokens)

let encode_project_config project =
  T.Table
    (Apps.opt_entry "trust_level" encode_trust_level
       project.trust_level)

let encode_goals goals =
  T.Table
    (Apps.opt_entry "max_goal_token_budget" (fun n -> T.Integer n)
       goals.goals_max_goal_token_budget)

let encode_ghost_snapshot ghost =
  T.Table
    (Apps.opt_entry "ignore_large_untracked_files"
       (fun n -> T.Integer n) ghost.gs_ignore_large_untracked_files
    @ Apps.opt_entry "ignore_large_untracked_dirs"
        (fun n -> T.Integer n) ghost.gs_ignore_large_untracked_dirs
    @ Apps.opt_entry "disable_warnings" (fun b -> T.Boolean b)
        ghost.gs_disable_warnings)

let encode_code_mode code_mode =
  T.Table
    (Apps.opt_entry "heartbeat_interval_s" (fun n -> T.Integer n)
       code_mode.cm_heartbeat_interval_s)

let encode_responses responses =
  T.Table
    (Apps.opt_entry "process_mode" Policy.encode_response_process_mode
       responses.resp_process_mode)

let encode_forced_chatgpt_workspace_ids = function
  | Single_workspace value -> T.String value
  | Multiple_workspaces values ->
      T.Array (List.map (fun value -> T.String value) values)

(* ---------- Debug (derived) ---------- *)

let debug_opt = Apps.debug_opt
let debug_bool b = string_of_bool b
let debug_int n = Int64.to_string n

let feature_toggle_debug toggle =
  Printf.sprintf "FeatureToggleToml { enabled: %s }"
    (debug_opt debug_bool toggle.ft_enabled)

let orchestrator_debug orchestrator =
  Printf.sprintf "OrchestratorToml { skills: %s, mcp: %s }"
    (debug_opt feature_toggle_debug orchestrator.orch_skills)
    (debug_opt feature_toggle_debug orchestrator.orch_mcp)

let cloud_debug cloud =
  Printf.sprintf "CloudToml { skills: %s }"
    (debug_opt feature_toggle_debug cloud.cloud_skills)

let rollout_trace_debug trace =
  Printf.sprintf
    "RolloutTraceToml { max_payload_bytes: %s, max_bytes: %s }"
    (debug_opt debug_int trace.rt_max_payload_bytes)
    (debug_opt debug_int trace.rt_max_bytes)

let auto_review_debug review =
  Printf.sprintf
    "AutoReviewToml { timeout_ms: %s, circuit_break_action: %s, \
     policy: %s, experimental_conversation_history_prompt: %s, \
     conversation_history_max_output_tokens: %s }"
    (debug_opt debug_int review.ar_timeout_ms)
    (debug_opt Policy.circuit_break_action_debug
       review.ar_circuit_break_action)
    (debug_opt T.rust_debug_string review.ar_policy)
    (debug_opt T.rust_debug_string
       review.ar_experimental_conversation_history_prompt)
    (debug_opt debug_int
       review.ar_conversation_history_max_output_tokens)

let project_config_debug project =
  Printf.sprintf "ProjectConfig { trust_level: %s }"
    (debug_opt trust_level_debug project.trust_level)

let goals_debug goals =
  Printf.sprintf "GoalsToml { max_goal_token_budget: %s }"
    (debug_opt debug_int goals.goals_max_goal_token_budget)

let ghost_snapshot_debug ghost =
  Printf.sprintf
    "GhostSnapshotToml { ignore_large_untracked_files: %s, \
     ignore_large_untracked_dirs: %s, disable_warnings: %s }"
    (debug_opt debug_int ghost.gs_ignore_large_untracked_files)
    (debug_opt debug_int ghost.gs_ignore_large_untracked_dirs)
    (debug_opt debug_bool ghost.gs_disable_warnings)

let code_mode_debug code_mode =
  Printf.sprintf "CodeModeToml { heartbeat_interval_s: %s }"
    (debug_opt debug_int code_mode.cm_heartbeat_interval_s)

let responses_debug responses =
  Printf.sprintf "ResponsesToml { process_mode: %s }"
    (debug_opt Policy.response_process_mode_debug
       responses.resp_process_mode)

let forced_chatgpt_workspace_ids_debug = function
  | Single_workspace value ->
      Printf.sprintf "Single(%s)" (T.rust_debug_string value)
  | Multiple_workspaces values ->
      Printf.sprintf "Multiple([%s])"
        (String.concat ", " (List.map T.rust_debug_string values))
