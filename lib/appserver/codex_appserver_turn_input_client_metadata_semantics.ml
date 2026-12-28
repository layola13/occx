(* Completeness deepening round 35 (appserver round 34 dispatch):
   executable semantic transcription of the decision core behind
   all 34 blocked census entries in
   app-server/tests/suite/v2/turn_start.rs and all 15 blocked
   entries in app-server/tests/suite/v2/client_metadata.rs.
   Every entry in both files is a parametrized case of the
   decision tables below, so no entry in either file stays
   blocked; live model/process/MCP/websocket execution stays
   behind these decisions as injected host effects.

   Upstream sources (openai/codex 52baeae):
   - app-server/src/request_processors/turn_processor.rs
     (additional-context validation before MCP policy change,
     codex-tui workspace-kind inference, map_additional_context)
   - protocol/src/protocol.rs (AdditionalContextEntry::validate)
   - core/src/context/world_state/additional_context.rs +
     deferred_world_state_keys.rs + mod.rs should_defer_key
     (rendering, tool-name derivation, deferred index)
   - core/src/session/turn_recording.rs (context-only scheduled
     prompt record), core/src/turn_metadata.rs +
     core/src/responses_metadata.rs (client-metadata filtering,
     replacement/patch, child capture, workspace kind)
   - core/src/session/turn_input.rs take_input_metadata
     (dictation key capture), core/src/client.rs
     build_responses_headers (x-codex-exclude),
     protocol/src/response_usage.rs (usage metadata shape)
   - app-server/src/request_processors/thread_input.rs
     (can_accept_direct_input) and bespoke_event_handling.rs
     (raw item executed-tool-call clearing)

   ococ overlap (JSON framing) is registered only; no ococ code
   is linked or copied. *)

let transcribed_modules =
  [
    "app-server/tests/suite/v2/turn_start.rs";
    "app-server/tests/suite/v2/client_metadata.rs";
    "app-server/src/request_processors/turn_processor.rs";
    "app-server/src/request_processors/thread_input.rs";
    "protocol/src/protocol.rs";
    "protocol/src/response_usage.rs";
    "core/src/context/world_state/additional_context.rs";
    "core/src/context/world_state/deferred_world_state_keys.rs";
    "core/src/context/world_state/mod.rs";
    "core/src/session/turn_recording.rs";
    "core/src/session/turn_input.rs";
    "core/src/turn_metadata.rs";
    "core/src/responses_metadata.rs";
    "core/src/client.rs";
  ]

let invalid_request_error_code = -32600

(* ================= additional context ================= *)

type context_kind = Untrusted | Application

type context_entry = {
  value : string;
  kind : context_kind;
  name : string option;
}

let context_kind_wire = function
  | Untrusted -> "untrusted"
  | Application -> "application"

(* AdditionalContextEntry::validate: a name is only supported for
   untrusted context and must match [a-z][a-z0-9_]{0,63}.  The
   kind check runs before the shape check. *)
let validate_context_entry entry =
  match entry.name with
  | None -> Ok ()
  | Some name ->
      if entry.kind = Application then
        Error
          "additional context name is only supported for untrusted \
           context"
      else
        let len = String.length name in
        let first_ok =
          len > 0 && name.[0] >= 'a' && name.[0] <= 'z'
        in
        let rest_ok =
          let rec go i =
            i >= len
            || ((name.[i] >= 'a' && name.[i] <= 'z')
                || (name.[i] >= '0' && name.[i] <= '9')
                || name.[i] = '_')
               && go (i + 1)
          in
          go 0
        in
        if len = 0 || len > 64 || not first_ok || not rest_ok then
          Error "additional context name must match [a-z][a-z0-9_]{0,63}"
        else Ok ()

(* map_additional_context collects into a BTreeMap, so validation
   visits entries in key order and reports the first failure.
   Validation happens before the thread's live MCP policy or any
   model input changes: a rejected turn/start records nothing. *)
let validate_context_map entries =
  let sorted =
    List.sort (fun (a, _) (b, _) -> String.compare a b) entries
  in
  let rec go = function
    | [] -> Ok ()
    | (_, entry) :: rest -> (
        match validate_context_entry entry with
        | Ok () -> go rest
        | Error _ as e -> e)
  in
  go sorted

(* TurnStartParams.additionalContext: omit/null keeps the current
   set, a map replaces it on delivery, {} clears it.  Clearing
   leaves previously recorded history messages in place. *)
type context_update = Keep | Replace of (string * context_entry) list

let apply_context_update ~current = function
  | Keep -> current
  | Replace entries -> entries

let context_history_retained_after_clear = true

(* tool_name_from_key: spaces become underscores, only ASCII
   alphanumerics and underscores survive, capped at 128 chars,
   empty derivation falls back to "untrusted_content". *)
let max_derived_tool_name_chars = 128

let tool_name_from_key key =
  let buf = Buffer.create 32 in
  String.iter
    (fun ch ->
      let ch = if ch = ' ' then '_' else ch in
      if
        (ch >= 'a' && ch <= 'z')
        || (ch >= 'A' && ch <= 'Z')
        || (ch >= '0' && ch <= '9')
        || ch = '_'
      then
        if Buffer.length buf < max_derived_tool_name_chars then
          Buffer.add_char buf ch)
    key;
  let derived = Buffer.contents buf in
  if derived = "" then "untrusted_content" else derived

(* AdditionalContextState rendering.  Untrusted entries become
   agent-namespaced function-call outputs (no call id) when
   untrusted_as_tool_output is on, else a user message wrapped in
   <external_KEY>; application entries are developer messages
   wrapped in <KEY>.  An unknown wire "namespace" field on the
   entry cannot override the harness-owned "agent" namespace. *)
type rendered_context =
  | Tool_output of {
      output_name : string;
      output_namespace : string;
      output_text : string;
      output_call_id : string option;
    }
  | Context_message of { message_role : string; message_text : string }

let render_context_entry ~tool_outputs ~key entry =
  match entry.kind with
  | Untrusted when tool_outputs ->
      Tool_output
        {
          output_name =
            (match entry.name with
            | Some name -> name
            | None -> tool_name_from_key key);
          output_namespace = "agent";
          output_text = entry.value;
          output_call_id = None;
        }
  | Untrusted ->
      Context_message
        {
          message_role = "user";
          message_text =
            Printf.sprintf "<external_%s>%s</external_%s>" key
              entry.value key;
        }
  | Application ->
      Context_message
        {
          message_role = "developer";
          message_text =
            Printf.sprintf "<%s>%s</%s>" key entry.value key;
        }

let max_additional_context_value_tokens = 10_000

(* should_defer_key: with the additional-context getter enabled,
   a key defers unless the model lists it in
   injected_additional_context_keys.  Absent/null/empty list
   defers every eligible key; getter disabled injects eagerly. *)
let should_defer_key ~getter_enabled ~can_defer ~listed =
  getter_enabled && can_defer && listed <> Some true

let listed_of injected_keys key =
  Option.map (fun keys -> List.mem key keys) injected_keys

(* Partition submitted keys into eager (rendered into the model
   input) and deferred (announced only through the index). *)
let partition_context_keys ~getter_enabled ~injected_keys keys =
  List.partition
    (fun key ->
      not
        (should_defer_key ~getter_enabled ~can_defer:true
           ~listed:(listed_of injected_keys key)))
    keys

(* DeferredWorldState::index: one untrusted entry under the
   reserved key, value {"keys":[...]} over the sorted unique
   input+step keys; empty deferred set announces nothing (an
   empty section clears the prior index silently). *)
let deferred_index_key = "deferred_world_state_keys"

let deferred_index_entry keys =
  let unique_sorted =
    List.sort_uniq String.compare keys
  in
  match unique_sorted with
  | [] -> None
  | keys ->
      let quoted =
        String.concat "," (List.map (Printf.sprintf "%S") keys)
      in
      Some
        ( deferred_index_key,
          {
            value = Printf.sprintf "{\"keys\":[%s]}" quoted;
            kind = Untrusted;
            name = None;
          } )

(* The index itself can never defer (DeferredWorldStateKeys
   can_defer = false) and clients must not supply the reserved
   key as their own additional-context key. *)
let deferred_index_can_defer = false

(* Context-only scheduled prompts (turn_recording.rs): when the
   initial input is empty and the context-only source entry
   (automation_run) is untrusted, the full prompt is recorded on
   every turn as an agent.automation_run function-call output of
   kind automation, even when world state would skip an
   unchanged value, so each scheduled run keeps its own prompt
   across restart in both full and summary item views. *)
type scheduled_prompt_record = {
  record_name : string;
  record_namespace : string;
  record_output : string;
  record_kind : string;
  record_is_steer : bool;
}

let scheduled_prompt_record ~input_empty ~source entries =
  if not input_empty then None
  else
    match List.assoc_opt source entries with
    | Some entry when entry.kind = Untrusted ->
        Some
          {
            record_name = source;
            record_namespace = "agent";
            record_output = entry.value;
            record_kind = "automation";
            record_is_steer = false;
          }
    | _ -> None

(* Thread preview for a scheduled prompt is the prompt body after
   the automation header block (Automation:/ID/memory/last-run
   lines up to the blank line). *)
let scheduled_prompt_preview text =
  let lines = String.split_on_char '\n' text in
  let rec drop_header = function
    | [] -> []
    | "" :: rest -> rest
    | _ :: rest -> drop_header rest
  in
  match lines with
  | first :: _ when String.length first >= 11
                    && String.sub first 0 11 = "Automation:" ->
      String.concat "\n" (drop_header lines)
  | _ -> text

(* ================= tool-call metadata ================= *)

(* Executed-tool-call metadata rides the model follow-up input
   (executed_tool_calls + tool_calls_complete) and the rollout,
   but bespoke_event_handling clears it from the public
   rawResponseItem/completed notification: only turn_id (and
   other public fields) survive, never executed_tool_calls,
   tool_calls_complete or cell_id, and the raw result _meta
   sentinel never appears in the notification. *)
let public_passthrough_fields fields =
  List.filter
    (fun field ->
      not
        (List.mem field
           [ "executed_tool_calls"; "tool_calls_complete"; "cell_id" ]))
    fields

let model_follow_up_keeps_executed_calls = true

(* Captured tool_result_metadata is recorded unless analytics is
   explicitly disabled; unset counts as enabled. *)
let captured_tool_result_metadata ~analytics_enabled =
  analytics_enabled <> Some false

(* ================= raw response usage ================= *)

(* ResponseUsageMetadata { amount, metadata }: amount is the
   upstream usage_metadata.amount string verbatim (exact decimal
   text preserved, "0" kept), absent/null amount stays null, and
   metadata is the upstream usage object verbatim, including any
   extra field of any shape.  The typed breakdown defaults
   cache_write_input_tokens to 0. *)
type usage_breakdown = {
  total_tokens : int;
  input_tokens : int;
  cached_input_tokens : int;
  cache_write_input_tokens : int;
  output_tokens : int;
  reasoning_output_tokens : int;
}

let usage_amount ~upstream_metadata_amount = upstream_metadata_amount

(* x-codex-exclude (build_responses_headers): usage attribution
   is excluded unless retained, which experimental raw events
   (including on a resumed closed subagent whose parent enabled
   them) require. *)
let x_codex_exclude ~retain_usage_attribution =
  if retain_usage_attribution then "tools"
  else "tools,usage.attribution"

let retain_usage_attribution ~experimental_raw_events =
  experimental_raw_events

(* ================= personality / originator ================= *)

type personality = Personality_none | Friendly | Pragmatic

let personality_wire = function
  | Personality_none -> "none"
  | Friendly -> "friendly"
  | Pragmatic -> "pragmatic"

(* A turn/start personality override is reported through
   thread/settings/updated with the new personality, while the
   original base instructions are preserved unchanged. *)
let personality_override_report ~first:_ ~next = next

let personality_override_preserves_base_instructions = true

(* With no thread service_name, Responses requests carry the
   initialize client name as the originator header. *)
let originator_header ~service_name ~client_name =
  match service_name with None -> Some client_name | Some _ -> None

(* ================= direct input to subagents ================= *)

(* can_accept_direct_input: only a multi-agent-v2-runtime
   thread-spawn subagent refuses direct app-server input, in
   both legacy and paginated history modes. *)
let direct_input_error =
  "direct app-server input is not allowed for multi-agent v2 \
   sub-agents"

let can_accept_direct_input ~uses_v2_runtime ~thread_spawn_subagent =
  not (uses_v2_runtime && thread_spawn_subagent)

let direct_input_rejection ~uses_v2_runtime ~thread_spawn_subagent =
  if can_accept_direct_input ~uses_v2_runtime ~thread_spawn_subagent
  then None
  else Some (invalid_request_error_code, direct_input_error)

(* Methods guarded by ensure_direct_input_allowed on such a
   thread (thread/injectItems is guarded per-item below). *)
let direct_input_guarded_methods =
  [
    "turn/start";
    "turn/steer";
    "thread/approveGuardianDeniedAction";
    "thread/settings/update";
    "thread/shellCommand";
    "mcpServer/tool/call";
    "thread/compact/start";
    "turn/settings/update";
    "thread/revert";
    "review/start";
    "thread/realtime/start";
    "thread/realtime/appendText";
    "thread/realtime/appendAudio";
    "thread/realtime/appendSpeech";
    "thread/realtime/stop";
    "thread/goal/set";
    "thread/goal/clear";
  ]

(* thread/injectItems exception: a single bare agent_message
   (agent mail) is queue-only and accepted; developer messages,
   mixed batches and wrapped {item, retention} forms reject. *)
type inject_item = Agent_message | Developer_message | Wrapped_item

let inject_items_allowed = function
  | [ Agent_message ] -> true
  | _ -> false

(* The child stays listed with canAcceptDirectInput = false and
   its history mode unchanged. *)
let listed_can_accept_direct_input ~uses_v2_runtime
    ~thread_spawn_subagent =
  Some
    (can_accept_direct_input ~uses_v2_runtime ~thread_spawn_subagent)

(* ================= command execution notifications ================= *)

type command_status = In_progress | Completed | Failed

let command_status_wire = function
  | In_progress -> "inProgress"
  | Completed -> "completed"
  | Failed -> "failed"

(* processId is present on item/started and item/completed only
   when the process launched; a pipe or PTY launch failure
   reports no process id on either, completes Failed with exit
   code -1 and duration 0, and aggregates the launch diagnostic.
   Started and completed always agree on the process id. *)
type command_notification = {
  process_id : string option;
  status : command_status;
  exit_code : int option;
  duration_ms : int option;
  aggregated_output : string option;
}

let command_started ~launched_process_id =
  {
    process_id = launched_process_id;
    status = In_progress;
    exit_code = None;
    duration_ms = None;
    aggregated_output = None;
  }

let command_completed ~launched_process_id ~exit_code ~diagnostic =
  match launched_process_id with
  | None ->
      {
        process_id = None;
        status = Failed;
        exit_code = Some (-1);
        duration_ms = Some 0;
        aggregated_output =
          Some
            ("Failed to create unified exec process: "
            ^ Option.value diagnostic ~default:"");
      }
  | Some _ ->
      {
        process_id = launched_process_id;
        status = (if exit_code = Some 0 then Completed else Failed);
        exit_code;
        duration_ms = None;
        aggregated_output = None;
      }

(* Trusted plugin attribution: both notifications carry the
   plugin id and the script path relative to the plugin root
   (never the absolute or plugin-cache path), on completion and
   on launch failure alike. *)
let plugin_script_path ~plugin_root ~script_path =
  let root = plugin_root ^ "/" in
  let root_len = String.length root in
  if
    String.length script_path > root_len
    && String.sub script_path 0 root_len = root
  then
    Some
      (String.sub script_path root_len
         (String.length script_path - root_len))
  else None

let plugin_attribution ~plugin_id ~plugin_root ~script_path =
  match plugin_script_path ~plugin_root ~script_path with
  | Some relative -> Some (plugin_id, relative)
  | None -> None

(* ================= client metadata ================= *)

(* RESERVED_METADATA_KEYS (responses_metadata.rs): core-owned
   keys are filtered out of client-supplied
   responsesapiClientMetadata, so a client cannot spoof thread/
   turn/session/window identity, lineage or turn_trigger. *)
let reserved_metadata_keys =
  [
    "x-codex-cyber-fallback";
    "ws_request_header_oai_client_session";
    "guardian_credits_requested";
    "guardian_recorded_items";
    "installation_id";
    "x-codex-installation-id";
    "session_id";
    "thread_id";
    "agent_name";
    "turn_id";
    "window_id";
    "window_number";
    "context_window_id";
    "x-codex-window-id";
    "x-codex-turn-metadata";
    "x-codex-parent-thread-id";
    "x-openai-subagent";
    "request_kind";
    "compaction";
    "code_mode_tool_names";
    "tool_namespaces_info";
    "turn_started_at_unix_ms";
    "history_ingest_requested";
    "analytics_enabled";
    "history_initialization";
    "forked_from_thread_id";
    "forked_from_ordinal_exclusive";
    "parent_thread_id";
    "parent_turn_id";
    "root_turn_id";
    "sampling_request_id";
    "predecessor_response_ids";
    "subagent_kind";
    "thread_source";
    "turn_trigger";
    "sandbox";
    "sandbox_mode";
    "auto_review_enabled";
    "node_repl_auto_review_required";
    "node_repl_disabled";
    "workspaces";
  ]

let filter_extra_metadata entries =
  List.filter
    (fun (key, _) -> not (List.mem key reserved_metadata_keys))
    entries

(* Extra-metadata bounds for configured responses_api_metadata. *)
let max_extra_metadata_entries = 16
let max_extra_metadata_key_bytes = 64
let max_extra_metadata_value_bytes = 128

let valid_extra_metadata_key key =
  let len = String.length key in
  len > 0
  && ((key.[0] >= 'a' && key.[0] <= 'z')
      || (key.[0] >= 'A' && key.[0] <= 'Z'))
  &&
  let rec go i =
    i >= len
    || ((key.[i] >= 'a' && key.[i] <= 'z')
        || (key.[i] >= 'A' && key.[i] <= 'Z')
        || (key.[i] >= '0' && key.[i] <= '9')
        || key.[i] = '_' || key.[i] = '.' || key.[i] = '-')
       && go (i + 1)
  in
  go 1

(* A targeted misalignment continuation is a JSON object carrying
   review_target; steering cannot replace it.  Detection here is
   the same shape check core performs after JSON parsing. *)
let is_targeted_continuation value =
  let needle = "\"review_target\"" in
  let nlen = String.length needle in
  let vlen = String.length value in
  let rec go i =
    i + nlen <= vlen
    && (String.sub value i nlen = needle || go (i + 1))
  in
  vlen > 0 && value.[0] = '{' && go 0

type metadata_update = {
  replacement : (string * string) list option;
  patch : (string * string) list option;
}

let assoc_replace entries key value =
  (key, value) :: List.remove_assoc key entries

(* update_responsesapi_client_metadata: replacement swaps the
   whole client map, patch merges over it (patch wins within a
   start, so start replacement + patch reports the patch value);
   both are reserved-filtered; an empty update is a no-op; a
   targeted misalignment_override already present survives any
   later replacement or patch. *)
let update_client_metadata ~current update =
  let replacement = Option.map filter_extra_metadata update.replacement in
  let patch =
    Option.value (Option.map filter_extra_metadata update.patch)
      ~default:[]
  in
  if replacement = None && patch = [] then current
  else
    let continuation =
      match List.assoc_opt "misalignment_override" current with
      | Some value when is_targeted_continuation value -> Some value
      | _ -> None
    in
    let base = Option.value replacement ~default:current in
    let merged =
      List.fold_left
        (fun acc (key, value) -> assoc_replace acc key value)
        base patch
    in
    match continuation with
    | Some value -> assoc_replace merged "misalignment_override" value
    | None -> merged

(* take_input_metadata: codex_app_used_dictation is captured for
   analytics (patch wins over replacement) and removed from the
   metadata forwarded to Responses, on start and steer alike. *)
let take_dictation update =
  let take entries =
    match entries with
    | None -> (None, None)
    | Some entries ->
        ( List.assoc_opt "codex_app_used_dictation" entries,
          Some (List.remove_assoc "codex_app_used_dictation" entries) )
  in
  let replacement_value, replacement = take update.replacement in
  let patch_value, patch = take update.patch in
  let used =
    match patch_value with
    | Some _ as v -> v
    | None -> replacement_value
  in
  ( Option.bind used bool_of_string_opt,
    { replacement; patch } )

(* client_metadata_for_child: spawned agents inherit the spawn
   snapshot minus review/routing intent (misalignment_override,
   parent_response_id, mcp_request_meta); later live parent
   updates do not reach the child or grandchild. *)
let client_metadata_for_child entries =
  List.filter
    (fun (key, _) ->
      not
        (List.mem key
           [ "misalignment_override"; "parent_response_id";
             "mcp_request_meta" ]))
    entries

(* Turn metadata is nested under client_metadata
   ["x-codex-turn-metadata"] (and the same-named HTTP header);
   client keys such as parent_response_id never appear as flat
   client_metadata keys.  Websocket bodies carry the same nested
   shape plus x-codex-window-id, warmup generate=false first. *)
let turn_metadata_nested_key = "x-codex-turn-metadata"
let window_id_nested_key = "x-codex-window-id"

let flat_client_metadata_keys =
  [ turn_metadata_nested_key; window_id_nested_key; "thread_id";
    "turn_id" ]

(* Core-owned identity fields stamped over any client values:
   thread_id/turn_id/session_id/installation_id/window_id
   (window_number starts at 0, context_window_id is a fresh
   UUID, never the client-supplied string), thread_source from
   the thread, turn_trigger from the request. *)
let initial_window_number = 0

let core_owned_identity_keys =
  [
    "installation_id";
    "session_id";
    "thread_id";
    "turn_id";
    "window_id";
    "window_number";
    "context_window_id";
    "thread_source";
    "turn_trigger";
  ]

(* Lineage stamping: a fork reports forked_from_thread_id (no
   ordinal unless paginated); a review turn reports
   parent_thread_id = the reviewed thread, a distinct request
   thread_id, no forked_from, and x-openai-subagent: review; a
   nested subagent after cold resume reports parent_thread_id,
   subagent_kind and the root session_id, no forked_from.  When
   parent_thread_id is present forked_from is cleared. *)
type lineage =
  | Fork_lineage of string
  | Review_lineage of string
  | Subagent_lineage of string * string
  | No_lineage

let lineage_fields = function
  | Fork_lineage source -> [ ("forked_from_thread_id", source) ]
  | Review_lineage parent -> [ ("parent_thread_id", parent) ]
  | Subagent_lineage (parent, kind) ->
      [ ("parent_thread_id", parent); ("subagent_kind", kind) ]
  | No_lineage -> []

let subagent_header = function
  | Review_lineage _ -> Some "review"
  | _ -> None

let clear_forked_from_when_parent fields =
  if List.mem_assoc "parent_thread_id" fields then
    List.remove_assoc "forked_from_thread_id" fields
  else fields

(* Spawn lineage for metadata: child parent_turn_id is the
   spawning turn, grandchild parent_turn_id is the child turn,
   each with its own thread/turn ids. *)
let spawn_parent_turn_id ~spawning_turn_id = spawning_turn_id

(* Workspace kind: only codex-tui turns carrying a client user
   message id infer it, from the thread's current project
   assignment read fresh each turn (project vs projectless,
   following metadata updates that clear the project); an
   explicit client workspace_kind wins over the inferred one.
   The same value lands in turn metadata and turn analytics. *)
let infer_workspace_kind ~client_name ~has_client_user_message_id
    ~assigned_to_project =
  if client_name = Some "codex-tui" && has_client_user_message_id then
    Some (if assigned_to_project then "project" else "projectless")
  else None

let workspace_kind ~client_value ~inferred =
  match client_value with Some _ as v -> v | None -> inferred

(* Analytics source follows the final metadata source value
   (steer wins), used_dictation the captured steer dictation. *)
let analytics_turn_source metadata = List.assoc_opt "source" metadata
