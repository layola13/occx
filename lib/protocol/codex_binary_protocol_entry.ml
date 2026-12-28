(* Binary protocol entry points (T2 protocol, fix round
   2+): direct-call surface root wires to; every function
   executes transcribed semantics end to end (file IO,
   sqlite plans, event ordering, serialization) so root
   supplies only configuration values. Ordering follows
   the oracle exec rollout (session_meta, task_started,
   initial items, world_state, turn_context,
   thread_settings_applied, turn items, token usage,
   token_count, task_complete) and upstream 52baeae.
   Reuse: sibling protocol modules copy-style; ococ has
   no codex binary-entry surface. *)

module J = Codex_json
module Proto = Codex_protocol_types
module Models = Codex_models
module Rollout = Codex_rollout
module Rollout_fs = Codex_rollout_filesystem
module Db = Codex_state_db
module Stores = Codex_state_runtime_record_stores
module Thread_list = Codex_rollout_thread_list
module Fs_facts = Codex_permissions_filesystem_facts
module Items = Codex_items
module Policy = Codex_rollout_persistence_policy
module Cfg = Codex_config_types
module Payloads = Codex_event_payloads
module Event_mapping = Codex_app_server_event_mapping
module Live = Codex_live_thread_projection
module Projection = Codex_response_item_content_projection

(* ================= rollout recorder ================= *)

(* One writer per rollout path: sidecar .lock held with
   lockf for the recorder lifetime (writer_lock.rs), ordinal
   state advanced per record (ordinal.rs). Ephemeral
   recorders write nothing and take no lock, matching
   upstream ephemeral threads. *)
type recorder = {
  recorder_path : string;
  recorder_ephemeral : bool;
  mutable recorder_ordinal : Rollout.ordinal_state;
  recorder_lock_fd : Unix.file_descr option;
  (* State projection target (fix round 3): upstream the
     recorder's writes are folded into the state sqlite
     threads row (rollout/state_db.rs apply_rollout_items,
     warn-and-continue on failure). Root wiring drove the
     recorder + init_all but nothing projected, so
     threads stayed empty and thread/list returned no
     data after a completed exec turn (pass 4 probe).
     The recorder now reconciles its rollout file into
     the state db after create / each turn / close;
     reconcile_rollout is the same metadata fold
     (metadata_from_items + upsert with steal guard),
     so the observable row matches the incremental
     upstream projection. *)
  recorder_codex_home : string option;
  recorder_default_provider : string;
  (* Fix round 6: the recorder owns the persistence policy
     (rollout/src/policy.rs persisted_rollout_item) and the
     item_completed synthesis, both keyed on the thread's
     history mode; thread_id stamps synthesized
     ItemCompletedEvents. Root supplies neither. *)
  recorder_history_mode : Proto.thread_history_mode;
  recorder_thread_id : string;
}

let project_recorder recorder =
  if not recorder.recorder_ephemeral then
    match recorder.recorder_codex_home with
    | None -> ()
    | Some codex_home ->
        (* upstream warns and continues on projection
           failure; the rollout line is already durable *)
        ignore
          (Db.reconcile_rollout ~codex_home
             ~default_provider:recorder.recorder_default_provider
             recorder.recorder_path);
        (* fix round 4: the same durable lines also project
           into thread_history (thread_turns/thread_items/
           checkpoint); pass 4 found those tables empty after
           a completed turn because only the state-db fold ran *)
        ignore
          (Codex_thread_history_projection.project_rollout_file ~codex_home
             recorder.recorder_path)

(* Resume/fork only hands us the rollout path; recover
   CODEX_HOME from the canonical sessions/YYYY/MM/DD or
   archived_sessions layout. *)
let codex_home_of_rollout_path path =
  let dir = Filename.dirname path in
  let parent = Filename.dirname dir in
  let grandparent = Filename.dirname parent in
  let great = Filename.dirname grandparent in
  if Filename.basename great = "sessions" then
    Some (Filename.dirname great)
  else if Filename.basename dir = "archived_sessions" then
    Some (Filename.dirname dir)
  else if Filename.basename parent = "archived_sessions" then
    Some (Filename.dirname parent)
  else None

let acquire_writer_lock path =
  Rollout.mkdir_p (Filename.dirname path);
  let lock_path = Rollout_fs.writer_lock_path path in
  let fd = Unix.openfile lock_path [ Unix.O_CREAT; Unix.O_RDWR ] 0o644 in
  try
    Unix.lockf fd Unix.F_TLOCK 0;
    Ok fd
  with Unix.Unix_error _ ->
    Unix.close fd;
    Error
      (Printf.sprintf "rollout at %s is already open by another writer"
         path)

(* Append one already-projected envelope ({type,payload}
   plus optional metadata) as a rollout line: timestamp,
   ordinal, then the envelope fields in order, exactly the
   RolloutLine serialization. *)
let append_envelope ~path ~ordinal envelope =
  Rollout.mkdir_p (Filename.dirname path);
  Rollout.ensure_newline_terminated path;
  let line =
    match envelope with
    | J.Object fields ->
        J.Object
          (( "timestamp", J.String (Rollout.now_timestamp ()) )
           :: (match ordinal with
               | Some o -> [ ("ordinal", J.int64 o) ]
               | None -> [])
           @ fields)
    | other -> other
  in
  let oc =
    open_out_gen [ Open_append; Open_creat; Open_binary ] 0o644 path
  in
  output_string oc (J.to_string line);
  output_char oc '\n';
  flush oc;
  close_out oc

(* Fix round 6: every record passes the upstream
   persistence policy (policy.rs persisted_rollout_item)
   before it is durable. Pass 7 probe: the paginated
   rollout carried a legacy agent_message event_msg the
   oracle never persists (legacy events are Legacy-mode
   only; paginated threads persist ItemCompleted), and
   transient events / compaction_trigger response items
   were likewise written raw. Dropped items consume no
   ordinal; projected items (MCP/command truncation) are
   written in their projected form. *)
let recorder_record recorder item =
  if recorder.recorder_ephemeral then Ok ()
  else
    let history_mode =
      match recorder.recorder_history_mode with
      | Proto.History_paginated -> Policy.Paginated
      | Proto.History_legacy -> Policy.Legacy
    in
    match
      Policy.persisted_rollout_item
        (Rollout.rollout_item_to_json item)
        history_mode
    with
    | None -> Ok ()
    | Some envelope -> (
        match Rollout.ordinal_current recorder.recorder_ordinal with
        | Error e -> Error e
        | Ok ordinal ->
            append_envelope ~path:recorder.recorder_path ~ordinal
              envelope;
            recorder.recorder_ordinal <-
              Rollout.ordinal_advance recorder.recorder_ordinal;
            Ok ())

let recorder_record_event recorder event =
  recorder_record recorder
    (Rollout.Item_event_msg { event; rejected_audio_file_ids = [] })

let recorder_record_response_item recorder ?metadata item =
  recorder_record recorder (Rollout.Item_response_item { item; metadata })

let recorder_close recorder =
  project_recorder recorder;
  match recorder.recorder_lock_fd with
  | Some fd -> Rollout_fs.release_lock fd
  | None -> ()

(* New thread: session_meta is record 0. Core requests
   paginated history for new sessions (core session mod:
   requested_history_mode Paginated), so callers that pass
   the default session_meta (legacy) get paginated unless
   they explicitly keep legacy via [keep_history_mode]. *)
let recorder_create ~codex_home ~thread_id ~meta_line ~ephemeral
    ?(keep_history_mode = false) ?base_instructions_text () =
  (* Fix round 9 supply (finding #350): session_meta
     base_instructions carries the session base-instruction
     text (oracle meta {text: ...}, occx null because root
     never supplies it). The text stays provider/model-
     owned; root passes it here and the recorder persists
     the {text} shape, filling only an absent value. *)
  let meta_line =
    match (meta_line.Proto.meta.Proto.base_instructions, base_instructions_text) with
    | Some _, _ | _, None -> meta_line
    | None, Some text ->
        { meta_line with
          Proto.meta =
            { meta_line.Proto.meta with
              Proto.base_instructions =
                Some { Models.text; provenance = None } } }
  in
  let meta_line =
    if keep_history_mode || ephemeral then meta_line
    else
      { meta_line with
        Proto.meta =
          { meta_line.Proto.meta with
            Proto.history_mode = Proto.History_paginated } }
  in
  (* Fix round 7: upstream session_meta always carries
     runtime_workspace_roots (config default is [cwd]);
     root supplies cwd only, so the recorder fills the
     default instead of persisting an absent field
     (pass 7 oracle meta has the roots, occx did not). *)
  let meta_line =
    match meta_line.Proto.meta.Proto.runtime_workspace_roots with
    | Some _ -> meta_line
    | None ->
        if meta_line.Proto.meta.Proto.cwd = "" then meta_line
        else
          { meta_line with
            Proto.meta =
              { meta_line.Proto.meta with
                Proto.runtime_workspace_roots =
                  Some [ meta_line.Proto.meta.Proto.cwd ] } }
  in
  (* Fix round 8: session_meta thread_source + context_window
     defaults (pass 8 finding #349: oracle meta carries
     thread_source "user" and context_window {window_id
     uuidv7}, occx carried neither, so the state fold left
     threads.thread_source null). Core sets thread_source
     from the thread origin: sub-agent threads are
     "subagent", memory-consolidation internal threads are
     "memory_consolidation", guardian internal threads are
     "guardian_review", everything else a user thread is
     "user". The recorder derives it from the source /
     parent fields root already supplies, filling only an
     absent value; an explicitly supplied thread_source is
     never overwritten. context_window is the initial
     model-facing window identity (ContextWindowId::
     new_uuid_v7) minted at thread creation. *)
  let meta_line =
    let meta = meta_line.Proto.meta in
    let thread_source =
      match meta.Proto.thread_source with
      | Some _ as supplied -> supplied
      | None -> (
          match meta.Proto.source with
          | Proto.Source_sub_agent _ -> Some Proto.Thread_subagent
          | Proto.Source_internal Proto.Internal_memory_consolidation ->
              Some Proto.Thread_memory_consolidation
          | Proto.Source_internal Proto.Internal_guardian ->
              Some Proto.Thread_guardian_review
          | _ ->
              if meta.Proto.parent_thread_id <> None then
                Some Proto.Thread_subagent
              else Some Proto.Thread_user)
    in
    let context_window =
      match meta.Proto.context_window with
      | Some _ as supplied -> supplied
      | None ->
          Some
            { Payloads.scw_window_id =
                Payloads.Window_text (Codex_ids.new_uuid_v7 ()) }
    in
    { meta_line with
      Proto.meta = { meta with Proto.thread_source; context_window } }
  in
  let path =
    Rollout.rollout_path_for codex_home (Unix.gettimeofday ()) thread_id
  in
  let default_provider =
    Option.value meta_line.Proto.meta.Proto.model_provider
      ~default:"openai"
  in
  if ephemeral then
    Ok
      { recorder_path = path;
        recorder_ephemeral = true;
        recorder_ordinal = Rollout.Legacy;
        recorder_lock_fd = None;
        recorder_codex_home = None;
        recorder_default_provider = default_provider;
        recorder_history_mode = meta_line.Proto.meta.Proto.history_mode;
        recorder_thread_id = thread_id }
  else
    match acquire_writer_lock path with
    | Error e -> Error e
    | Ok fd ->
        let recorder =
          { recorder_path = path;
            recorder_ephemeral = false;
            recorder_ordinal =
              Rollout.ordinal_state_for_new_rollout
                meta_line.Proto.meta.Proto.history_mode None;
            recorder_lock_fd = Some fd;
            recorder_codex_home = Some codex_home;
            recorder_default_provider = default_provider;
            recorder_history_mode =
              meta_line.Proto.meta.Proto.history_mode;
            recorder_thread_id = thread_id }
        in
        (match
           recorder_record recorder (Rollout.Item_session_meta meta_line)
         with
         | Ok () ->
             project_recorder recorder;
             Ok recorder
         | Error e ->
             recorder_close recorder;
             Error e)

(* Resume/fork append: ordinal continues after the final
   record; a paginated file whose last record lost its
   ordinal is the upstream hard error, surfaced verbatim. *)
let recorder_resume ~path ~ephemeral =
  (* History mode / thread id / provider come from the
     file's session_meta, as upstream resume derives them;
     a missing or unreadable head falls back to legacy. *)
  let history_mode, thread_id, default_provider =
    match Rollout.read_rollout_lines path with
    | { Rollout.item = Rollout.Item_session_meta line; _ } :: _, _ ->
        ( line.Proto.meta.Proto.history_mode,
          line.Proto.meta.Proto.id,
          Option.value line.Proto.meta.Proto.model_provider
            ~default:"openai" )
    | _ -> (Proto.History_legacy, "", "openai")
  in
  if ephemeral then
    Ok
      { recorder_path = path;
        recorder_ephemeral = true;
        recorder_ordinal = Rollout.Legacy;
        recorder_lock_fd = None;
        recorder_codex_home = None;
        recorder_default_provider = default_provider;
        recorder_history_mode = history_mode;
        recorder_thread_id = thread_id }
  else
    match Rollout.ordinal_state_for_rollout path with
    | Error e -> Error e
    | Ok ordinal -> (
        match acquire_writer_lock path with
        | Error e -> Error e
        | Ok fd ->
            Ok
              { recorder_path = path;
                recorder_ephemeral = false;
                recorder_ordinal = ordinal;
                recorder_lock_fd = Some fd;
                recorder_codex_home = codex_home_of_rollout_path path;
                recorder_default_provider = default_provider;
                recorder_history_mode = history_mode;
                recorder_thread_id = thread_id })

let recorder_path recorder = recorder.recorder_path

let recorder_thread_id recorder = recorder.recorder_thread_id

let recorder_next_ordinal recorder =
  Rollout.ordinal_current recorder.recorder_ordinal

(* ================= turn event sequence ================= *)

(* Inputs root supplies per turn; absent pieces are skipped,
   present pieces are emitted in upstream persistence order.
   [turn_items] are already-paired (response item, optional
   item_completed event) in completion order. *)
type turn_record_inputs = {
  turn_started : Proto.turn_started_event option;
  initial_response_items : (Models.response_item * J.t option) list;
  world_state : Proto.world_state_item option;
  turn_context : Proto.turn_context_item option;
  thread_settings_applied : Proto.thread_settings_applied_event option;
  turn_items :
    (Models.response_item * J.t option * Proto.event_msg option) list;
  token_usage_record : Proto.token_usage_record option;
  token_count :
    (Proto.token_usage_info option * Proto.rate_limit_snapshot option)
    option;
  turn_complete : Proto.turn_complete_event option;
}

let turn_record_inputs_empty =
  { turn_started = None;
    initial_response_items = [];
    world_state = None;
    turn_context = None;
    thread_settings_applied = None;
    turn_items = [];
    token_usage_record = None;
    token_count = None;
    turn_complete = None }

let event_item event =
  Rollout.Item_event_msg { event; rejected_audio_file_ids = [] }

let turn_rollout_sequence inputs =
  let started =
    match inputs.turn_started with
    | Some e -> [ event_item (Proto.Turn_started_event e) ]
    | None -> []
  in
  let initial =
    List.map
      (fun (item, metadata) -> Rollout.Item_response_item { item; metadata })
      inputs.initial_response_items
  in
  let world =
    match inputs.world_state with
    | Some w -> [ Rollout.Item_world_state w ]
    | None -> []
  in
  let context =
    match inputs.turn_context with
    | Some t -> [ Rollout.Item_turn_context t ]
    | None -> []
  in
  let settings =
    match inputs.thread_settings_applied with
    | Some e -> [ event_item (Proto.ThreadSettingsApplied_event e) ]
    | None -> []
  in
  let items =
    List.concat_map
      (fun (item, metadata, completed) ->
        let response = Rollout.Item_response_item { item; metadata } in
        match completed with
        | None -> [ response ]
        | Some
            (Proto.ItemCompleted_event
               { Proto.item = Items.Item_agent_message _; _ } as e) ->
            (* upstream persists the agent completion ahead
               of its response item (pass 7 oracle ordinals
               9 then 10); the user completion follows its
               response item (7 then 8) *)
            [ event_item e; response ]
        | Some e -> [ response; event_item e ])
      inputs.turn_items
  in
  let usage_record =
    match inputs.token_usage_record with
    | Some r -> [ Rollout.Item_token_usage_record r ]
    | None -> []
  in
  let token_count =
    match inputs.token_count with
    | Some (info, rate_limits) ->
        [ event_item (Proto.Token_count_event { info; rate_limits }) ]
    | None -> []
  in
  let complete =
    match inputs.turn_complete with
    | Some e -> [ event_item (Proto.Turn_complete_event e) ]
    | None -> []
  in
  started @ initial @ world @ context @ settings @ items @ usage_record
  @ token_count @ complete

(* Fix round 6 item_completed synthesis. Upstream core
   emits ItemCompleted events for the user prompt and each
   agent message and the paginated recorder persists them
   (policy.rs); root supplies only response items plus a
   legacy agent_message event, so pass 7 rollouts had no
   item_completed at all -- thread_history items stayed 0
   and the state fold never saw a UserMessage completion,
   leaving title/preview/first_user_message empty (extract
   .rs sets them from item_completed, never from a bare
   user response item). The entry now derives the missing
   completions from the response items root already
   supplies, in oracle order: prompt response item,
   item_completed UserMessage, item_completed
   AgentMessage, assistant response item. Only paginated
   recorders synthesize; legacy threads keep the legacy
   events the policy retains. Explicitly supplied
   item_completed events are never duplicated. *)
let turn_id_of_inputs inputs =
  match inputs.turn_started with
  | Some e -> e.Proto.turn_id
  | None -> (
      match inputs.turn_complete with
      | Some e -> e.Proto.turn_id
      | None -> (
          match inputs.turn_context with
          | Some t -> Option.value t.Proto.turn_id ~default:""
          | None -> ""))

let now_ms () =
  Int64.of_float (Unix.gettimeofday () *. 1000.0)

let item_completed_event recorder inputs item started_ms completed_ms =
  Proto.ItemCompleted_event
    { Proto.thread_id = recorder.recorder_thread_id;
      turn_id = turn_id_of_inputs inputs;
      item;
      content_token_count = None;
      started_at_ms = Some started_ms;
      completed_at_ms = completed_ms;
      extra = [] }

let user_input_of_content = function
  | Models.Input_text { text } ->
      Some (Models.User_text { text; text_elements = [] })
  | Models.Input_image { image; detail } ->
      Some (Models.User_image { image; detail })
  | Models.Input_audio { audio } -> Some (Models.User_audio { audio })
  | Models.Output_text _ -> None

(* A prompt is a user-role message whose content kinds are
   absent or user-authored; harness context messages
   (environment_context and friends) stay initial items. *)
let is_prompt_item = function
  | Models.Message { role = "user"; passthrough; _ } -> (
      match passthrough with
      | None -> true
      | Some pt -> (
          match pt.Models.pt_content_item_kinds with
          | None -> true
          | Some kinds ->
              List.exists
                (fun kind ->
                  String.length kind >= 5
                  && String.sub kind 0 5 = "user.")
                kinds))
  | _ -> false

(* assign_missing_item_id (core session/mod.rs, fix round
   16): every id-carrying variant, absent or empty id
   reallocated with its models.rs id_prefix; configuration
   update / compaction trigger / other carry no id. The
   message-only form left replayed function_call_output
   prompt items and function_call turn items id-less (and
   an assistant empty id persisted verbatim), while the
   request JSON stamp minted a different id than the
   rollout for the same initial item. *)
let assign_missing_item_id item =
  match Projection.id item with
  | Some id when id <> "" -> item
  | _ -> (
      match Projection.id_prefix item with
      | None -> item
      | Some prefix ->
          Projection.set_id item
            (Some (prefix ^ "_" ^ Codex_ids.new_uuid_v7 ())))

let with_message_id = assign_missing_item_id

(* stamp_response_item_for_history (core session/mod.rs):
   turn_id on every passthrough slot (empty existing value
   replaced, models.rs set_turn_id_if_missing), create_time
   only on the set_create_time_if_missing eligible arms
   (user/developer messages, agent messages, tool outputs).
   Create time is serde_json::Number::from_f64(now), the
   Ryu shortest form, never %.6f padding. *)
let create_time_now_string () =
  match J.float (Unix.gettimeofday ()) with
  | J.Number text -> Some text
  | _ -> None

let stamp_item_for_history ~turn_id ~create_time item =
  let item = Projection.set_turn_id_if_missing item turn_id in
  match create_time with
  | None -> item
  | Some text -> Projection.set_create_time_if_missing item text

(* Fix round 7 passthrough stamping: oracle rollout
   response items carry internal_chat_message_metadata_
   passthrough (turn_id, create_time, content_item_kinds,
   content_item_metadata provenance) and msg_ ids on every
   message; root-supplied items carry none of it, so the
   persisted prompt/assistant items differed in shape
   from both oracle and source (models.rs passthrough).
   The recorder fills only absent fields: prompt kinds
   are user.text/user.image/user.audio with user
   provenance, assistant kinds are unknown (oracle
   capture), initial harness items keep their supplied
   kinds and gain turn_id/create_time/id only. *)
let user_content_kind = function
  | Models.Input_text _ -> "user.text"
  | Models.Input_image _ -> "user.image"
  | Models.Input_audio _ -> "user.audio"
  | Models.Output_text _ -> "unknown"

let stamp_message_passthrough ~turn_id ~create_time ~kinds ~metadata
    item =
  match item with
  | Models.Message m ->
      let pt =
        Option.value m.passthrough
          ~default:Models.passthrough_default
      in
      let pt =
        { pt with
          Models.pt_turn_id =
            (match pt.Models.pt_turn_id with
             | Some existing when existing <> "" -> Some existing
             | _ -> if turn_id = "" then None else Some turn_id);
          pt_create_time =
            (match pt.Models.pt_create_time with
             | Some _ as v -> v
             | None ->
                 if m.role = "user" || m.role = "developer" then
                   create_time
                 else None);
          pt_content_item_kinds =
            (match pt.Models.pt_content_item_kinds with
             | Some _ as v -> v
             | None -> kinds);
          pt_content_item_metadata =
            (match pt.Models.pt_content_item_metadata with
             | Some _ as v -> v
             | None -> metadata) }
      in
      Models.Message { m with passthrough = Some pt }
  | other -> stamp_item_for_history ~turn_id ~create_time other

(* thread_settings_applied synthesis (fix round 7): when
   root supplies a turn_context carrying the effective
   permission profile but no settings event, derive the
   snapshot exactly as protocol.rs ThreadSettingsSnapshot
   (model/provider/approval/reviewer/profile/cwd/roots/
   effort/summary/collaboration/disabled plugins) instead
   of persisting a sequence with the event missing
   (pass 7 rollout 9 vs oracle 14). Without a permission
   profile the effective settings are unknown to
   protocol, so nothing is invented. *)
let thread_settings_applied_entry ~thread_id ~model_provider
    (context : Proto.turn_context_item) =
  (* Fix round 8: a legacy sandbox_policy-only context
     normalizes to a permission profile exactly as the
     TurnContextItem decoder does
     (from_legacy_sandbox_policy_for_cwd), so the settings
     snapshot can still be derived instead of dropping the
     event. *)
  let permission_profile =
    match
      (context.Proto.permission_profile, context.Proto.legacy_sandbox_policy)
    with
    | Some _ as profile, _ -> profile
    | None, Some legacy ->
        Some
          (Proto.permission_profile_of_legacy_sandbox_policy
             ~cwd:context.Proto.cwd legacy)
    | None, None -> None
  in
  match permission_profile with
  | None -> None
  | Some permission_profile ->
      let collaboration_mode =
        match context.Proto.collaboration_mode with
        | Some mode -> mode
        | None ->
            { Cfg.mode = Cfg.Mode_default;
              settings =
                { Cfg.model = context.Proto.model;
                  reasoning_effort = context.Proto.effort;
                  developer_instructions = None } }
      in
      Some
        { Proto.thread_id =
               (if thread_id = "" then None else Some thread_id);
             thread_settings =
               { Payloads.tss_spawn_environment_ids = None;
                 tss_spawn_service_tier_override = None;
                 tss_model = context.Proto.model;
                 tss_model_provider_id =
                   model_provider;
                 tss_service_tier = None;
                 tss_approval_policy = context.Proto.approval_policy;
                 tss_approvals_reviewer =
                   Option.value context.Proto.approvals_reviewer
                     ~default:Cfg.Reviewer_user;
                 tss_requested_approvals_reviewer = None;
                 tss_permission_profile = permission_profile;
                 tss_active_permission_profile =
                   context.Proto.active_permission_profile;
                 tss_cwd = context.Proto.cwd;
                 tss_runtime_workspace_roots =
                   Some [ context.Proto.cwd ];
                 tss_reasoning_effort = context.Proto.effort;
                 tss_reasoning_summary = context.Proto.summary;
                 tss_personality = None;
                 tss_collaboration_mode = collaboration_mode;
                 tss_disabled_plugin_ids =
                   Option.value context.Proto.disabled_plugin_ids
                     ~default:[];
                 tss_guardian_retention = None;
                 tss_extra = [] };
          extra = [] }

let synthesize_turn_inputs ?turn_id_override recorder inputs =
  if recorder.recorder_history_mode <> Proto.History_paginated then
    inputs
  else
    let started_ms =
      match inputs.turn_started with
      | Some { Proto.started_at = Some secs; _ } ->
          Int64.mul secs 1000L
      | _ -> now_ms ()
    in
    let completed_ms =
      match inputs.turn_complete with
      | Some { Proto.completed_at = Some secs; _ } ->
          Int64.mul secs 1000L
      | _ -> now_ms ()
    in
    let turn_id =
      match turn_id_override with
      | Some id -> id
      | None -> turn_id_of_inputs inputs
    in
    let create_time = create_time_now_string () in
    (* Prompt items move out of the initial block (oracle
       persists them after thread_settings_applied) and
       gain their UserMessage completion. *)
    let initial, prompts =
      List.partition
        (fun (item, _) -> not (is_prompt_item item))
        inputs.initial_response_items
    in
    let initial =
      List.map
        (fun (item, metadata) ->
          ( stamp_message_passthrough ~turn_id ~create_time
              ~kinds:None ~metadata:None (with_message_id item),
            metadata ))
        initial
    in
    let prompt_items =
      List.map
        (fun (item, metadata) ->
          let item =
            let item = with_message_id item in
            let kinds, provenance =
              match item with
              | Models.Message { content; _ } ->
                  ( Some (List.map user_content_kind content),
                    Some
                      (List.map
                         (fun _ ->
                           { Models.provenance =
                               Models.Provenance_user })
                         content) )
              | _ -> (None, None)
            in
            stamp_message_passthrough ~turn_id ~create_time ~kinds
              ~metadata:provenance item
          in
          let content =
            match item with
            | Models.Message { content; _ } ->
                List.filter_map user_input_of_content content
            | _ -> []
          in
          let completed =
            item_completed_event recorder inputs
              (Items.Item_user_message
                 { Items.umi_id = Codex_ids.new_uuid_v7 ();
                   umi_client_id = None;
                   umi_content = content })
              started_ms started_ms
          in
          (item, metadata, Some completed))
        prompts
    in
    (* Assistant messages: a paired legacy agent_message
       event (or none) becomes the AgentMessage completion,
       emitted before the response item as upstream does;
       other paired events keep their position. *)
    let turn_items =
      List.concat_map
        (fun (item, metadata, completed) ->
          (* Fix round 16: assign_missing_item_id +
             stamp_response_item_for_history for every turn
             item, not only assistant messages. *)
          let item =
            stamp_item_for_history ~turn_id ~create_time
              (assign_missing_item_id item)
          in
          match (item, completed) with
          | Models.Message { role = "assistant"; id; content; phase; _ },
            (None | Some (Proto.Agent_message_event _)) ->
              let item_id =
                match id with
                | Some id when id <> "" -> id
                | _ -> "msg_" ^ Codex_ids.new_uuid_v7 ()
              in
              let item =
                let item =
                  match item with
                  | Models.Message m ->
                      Models.Message { m with id = Some item_id }
                  | other -> other
                in
                stamp_message_passthrough ~turn_id
                  ~create_time:None
                  ~kinds:
                    (Some
                       (List.map (fun _ -> "unknown") content))
                  ~metadata:None item
              in
              let text_content =
                List.filter_map
                  (function
                    | Models.Output_text { text; _ }
                    | Models.Input_text { text } ->
                        Some (Items.Agent_content_text { text })
                    | _ -> None)
                  content
              in
              let phase =
                match completed with
                | Some (Proto.Agent_message_event e) ->
                    (match e.Proto.phase with
                     | Some _ as p -> p
                     | None -> phase)
                | _ -> phase
              in
              let memory_citation =
                match completed with
                | Some (Proto.Agent_message_event e) ->
                    e.Proto.memory_citation
                | _ -> None
              in
              let completion =
                item_completed_event recorder inputs
                  (Items.Item_agent_message
                     { Items.ami_moderation = None;
                       ami_id = item_id;
                       ami_content = text_content;
                       ami_phase = phase;
                       ami_memory_citation = memory_citation;
                       ami_delivery = None;
                       ami_questions = None;
                       ami_file_environment = None;
                       ami_content_format = None;
                       ami_rendering = None })
                  completed_ms completed_ms
              in
              [ (item, metadata, Some completion) ]
          | _ -> [ (item, metadata, completed) ])
        inputs.turn_items
    in
    (* Turn_context absent-field defaults (fix round 8,
       summary placeholder + token_count cross-fill fix
       round 12): Codex_turn_record_defaults owns the
       persisted-shape defaults; live fields (permission
       profile, multi_agent_version, realtime_active,
       effort, comp_hash) are never invented. *)
    let turn_context =
      Option.map
        Codex_turn_record_defaults.fill_turn_context_defaults
        inputs.turn_context
    in
    let thread_settings_applied =
      match inputs.thread_settings_applied with
      | Some _ as supplied -> supplied
      | None -> (
          match turn_context with
          | Some context ->
              thread_settings_applied_entry
                ~thread_id:recorder.recorder_thread_id
                ~model_provider:recorder.recorder_default_provider
                context
          | None -> None)
    in
    (* Fix round 9 turn_attribution: a regular turn always
       persists attribution (session/mod.rs); root supplies
       none, so task_started lacked the field oracle/source
       carry. Fill only the lineage protocol knows
       (turn/client/root ids); turn_trigger and parentage
       stay absent values (null) until root supplies them. *)
    let turn_started =
      Option.map
        (fun (event : Proto.turn_started_event) ->
          match event.Proto.turn_attribution with
          | Some _ -> event
          | None ->
              { event with
                Proto.turn_attribution =
                  Some
                    { Proto.attribution_turn_id = event.Proto.turn_id;
                      attribution_client_turn_id =
                        event.Proto.client_turn_id;
                      turn_trigger = None;
                      parent_turn_id = None;
                      initiating_agent_path = None;
                      attribution_root_turn_id =
                        (match event.Proto.root_turn_id with
                         | Some _ as root -> root
                         | None -> Some event.Proto.turn_id) } })
        inputs.turn_started
    in
    let context_window_of_started =
      Option.bind turn_started (fun e -> e.Proto.model_context_window)
    in
    let context_window_of_token_count =
      match inputs.token_count with
      | Some (Some info, _) -> info.Proto.model_context_window
      | _ -> None
    in
    let turn_started =
      Option.map
        (Codex_turn_record_defaults.fill_task_started_context_window
           ~model_context_window:context_window_of_token_count)
        turn_started
    in
    (* Fix round 13 (#355): post-sampling token_count with
       usage info but no snapshot gains the default
       limit_id-codex snapshot upstream always persists
       (parse_default_rate_limit is always Some); window
       cross-fill as before. *)
    let token_count =
      match inputs.token_count with
      | Some (info, rate_limits) ->
          Codex_turn_record_defaults.token_count_entry
            ~model_context_window:context_window_of_started ~info
            ~rate_limits
      | None -> None
    in
    { inputs with
      turn_started;
      initial_response_items = initial;
      turn_context;
      thread_settings_applied;
      token_count;
      turn_items = prompt_items @ turn_items }

let record_inputs ?turn_id_override recorder inputs =
  let inputs =
    synthesize_turn_inputs ?turn_id_override recorder inputs
  in
  match
    List.fold_left
      (fun acc item ->
        match acc with
        | Error _ -> acc
        | Ok () -> recorder_record recorder item)
      (Ok ()) (turn_rollout_sequence inputs)
  with
  | Ok () ->
      project_recorder recorder;
      Ok ()
  | Error _ as e -> e

let record_turn recorder inputs = record_inputs recorder inputs

(* Incremental persistence (upstream record_conversation_items):
   completed response items are appended + flushed as they
   occur during a turn, not batched at turn end, so closing
   the window mid-turn loses at most the in-flight item.
   Each append opens, flushes and closes the rollout file
   (append_envelope), so a killed process cannot strand
   completed items in a userspace buffer. *)
let record_turn_items recorder ~turn_id items =
  record_inputs ~turn_id_override:turn_id recorder
    { turn_record_inputs_empty with
      turn_items =
        List.map (fun item -> (item, None, None)) items }

(* Serialization entry: one JSONL line exactly as persisted
   (timestamp, ordinal, type, payload, metadata order). *)
let rollout_line_string ~timestamp ~ordinal item =
  Rollout.rollout_line_to_string
    { Rollout.timestamp; ordinal; images = None; item }

(* ================= state databases ================= *)

(* Startup entry: create/migrate the six runtime databases
   upstream opens (state, logs, goals, memories, queue,
   thread_history). Returns their paths in init order.
   Root calls this once per process before thread/list,
   exec, or app-server dispatch. *)
let state_databases_entry ~codex_home = Db.init_all ~codex_home

let state_database_paths ~codex_home =
  List.map (Db.db_path ~codex_home)
    [ Db.Db_state; Db.Db_logs; Db.Db_goals; Db.Db_memories; Db.Db_queue;
      Db.Db_thread_history ]

(* Execute a record-stores plan against the state database
   through the transcribed sqlite engine (hex-literal
   rendering, numbered placeholders included). *)
let execute_state_plan ~codex_home plan =
  Db.exec_sql
    (Db.db_path ~codex_home Db.Db_state)
    (Stores.render_plan plan)

(* thread/list readStates: run the chunked read-state plans
   and shape the wire map {threadId: {firstUnread,
   revision}}; receipt-less threads carry the initial
   revision bound to their id (thread_read_state.rs). *)
let thread_read_states_entry ~codex_home thread_ids =
  let db = Db.db_path ~codex_home Db.Db_state in
  let rec query_chunks acc = function
    | [] -> Ok (List.rev acc)
    | ids ->
        let chunk, rest =
          let rec take n acc = function
            | [] -> (List.rev acc, [])
            | x :: xs ->
                if n = 0 then (List.rev acc, x :: xs)
                else take (n - 1) (x :: acc) xs
          in
          take Stores.read_states_chunk_size [] ids
        in
        let placeholders =
          String.concat ", "
            (List.map (fun id -> Db.sql_text id) chunk)
        in
        (match
           Db.query db
             [ "t.id"; "r.first_unread_turn"; "r.revision" ]
             (Printf.sprintf
                "FROM threads t LEFT JOIN thread_read_receipts r \
                 ON r.thread_id = t.id WHERE t.id IN (%s)"
                placeholders)
         with
         | Error e -> Error e
         | Ok rows ->
             let entries =
               List.filter_map
                 (function
                   | [ Some id; first_unread; revision ] ->
                       let state =
                         Stores.read_state_of_row id first_unread revision
                       in
                       Some
                         ( id,
                           (* ThreadReadState wire shape
                              (v2/thread.rs + thread_read_
                              state.rs to_api): firstUnread
                              is null when read,
                              {type:"threadStart"} for the
                              empty-string whole-thread mark,
                              {type:"turn",turnId} otherwise.
                              Fix round 6: this entry emitted
                              a firstUnreadTurn string field
                              no upstream client accepts. *)
                           J.obj
                             [ ( "firstUnread",
                                 J.some
                                   (match
                                      state.Stores.first_unread_turn
                                    with
                                    | None -> J.Null
                                    | Some "" ->
                                        J.obj
                                          [ ( "type",
                                              J.some
                                                (J.String
                                                   "threadStart") ) ]
                                    | Some turn_id ->
                                        J.obj
                                          [ ( "type",
                                              J.some
                                                (J.String "turn") );
                                            ( "turnId",
                                              J.some
                                                (J.String turn_id) )
                                          ]) );
                               ( "revision",
                                 J.some (J.String state.Stores.read_revision)
                               ) ] )
                   | _ -> None)
                 rows
             in
             query_chunks (List.rev_append entries acc) rest)
  in
  match query_chunks [] thread_ids with
  | Error e -> Error e
  | Ok entries -> Ok (J.Object entries)

(* ThreadListResponse wire shape: data + readStates +
   nextCursor + backwardsCursor (experimental readStates
   field included unconditionally, as the oracle emits
   it). [data] rows are shaped by the app-server track;
   this entry owns the envelope and the readStates map. *)
let thread_list_response_entry ~codex_home ~data ~thread_ids ~next_cursor
    ~backwards_cursor =
  match thread_read_states_entry ~codex_home thread_ids with
  | Error e -> Error e
  | Ok read_states ->
      Ok
        (J.obj
           [ ("data", J.some (J.Array data));
             ("readStates", J.some read_states);
             ( "nextCursor",
               J.some
                 (match next_cursor with
                  | Some c -> J.String c
                  | None -> J.Null) );
             ( "backwardsCursor",
               J.some
                 (match backwards_cursor with
                  | Some c -> J.String c
                  | None -> J.Null) ) ])

(* ================= schema generation ================= *)

(* generate-ts / generate-json-schema entry shape: write a
   (path, contents) tree under [out_dir], creating parent
   directories, refusing paths that escape the tree.
   Returns the file count. The tree itself comes from the
   transcribed export generator / precomputed registry;
   root passes it in, this entry owns the filesystem
   contract (upstream export.rs write behaviour). *)
let write_export_tree_entry ~out_dir files =
  let escapes path =
    String.length path = 0 || path.[0] = '/'
    || List.mem ".." (String.split_on_char '/' path)
  in
  match List.find_opt (fun (path, _) -> escapes path) files with
  | Some (path, _) ->
      Error (Printf.sprintf "export path escapes output directory: %s" path)
  | None ->
      Rollout.mkdir_p out_dir;
      List.iter
        (fun (path, contents) ->
          let full = Filename.concat out_dir path in
          Rollout.mkdir_p (Filename.dirname full);
          let oc = open_out_bin full in
          output_string oc contents;
          close_out oc)
        files;
      Ok (List.length files)

(* Stable generate trees (fix round 5): protocol embeds the
   source-baseline stable JSON schema documents verbatim
   (Codex_json_schema.documents, 335 docs) and the stable TS
   type registry (Codex_generated_schema.type_mappings, 849
   types + the two index.ts barrels = 851 files). Root /
   appserver write these instead of their experimental-
   inclusive generator tree for the default (non-
   --experimental) generate-ts / generate-json-schema runs;
   --experimental keeps the generator tree. JSON contents
   are serde_json pretty form (2-space indent, no trailing
   newline), byte-identical to the source schema tree. *)
let json_pretty value =
  let buf = Buffer.create 4096 in
  let indent depth =
    Buffer.add_string buf (String.make (depth * 2) ' ')
  in
  let rec go depth = function
    | J.Object [] -> Buffer.add_string buf "{}"
    | J.Array [] -> Buffer.add_string buf "[]"
    | J.Object fields ->
        Buffer.add_string buf "{\n";
        List.iteri
          (fun i (key, field_value) ->
            if i > 0 then Buffer.add_string buf ",\n";
            indent (depth + 1);
            Buffer.add_string buf (J.to_string (J.String key));
            Buffer.add_string buf ": ";
            go (depth + 1) field_value)
          fields;
        Buffer.add_char buf '\n';
        indent depth;
        Buffer.add_char buf '}'
    | J.Array items ->
        Buffer.add_string buf "[\n";
        List.iteri
          (fun i item ->
            if i > 0 then Buffer.add_string buf ",\n";
            indent (depth + 1);
            go (depth + 1) item)
          items;
        Buffer.add_char buf '\n';
        indent depth;
        Buffer.add_char buf ']'
    | scalar -> Buffer.add_string buf (J.to_string scalar)
  in
  go 0 value;
  Buffer.contents buf

let strip_prefix prefix path =
  let n = String.length prefix in
  if String.length path > n && String.sub path 0 n = prefix then
    String.sub path n (String.length path - n)
  else path

let stable_json_schema_tree_entry () =
  List.map
    (fun doc ->
      ( strip_prefix "schema/json/"
          doc.Codex_json_schema.doc_path,
        json_pretty (J.of_string doc.Codex_json_schema.doc_json) ))
    Codex_json_schema.documents

let stable_typescript_paths_entry () =
  let prefix = "codex-rs/app-server-protocol/schema/typescript/" in
  List.map
    (fun mapping ->
      strip_prefix prefix mapping.Codex_generated_schema.ts_path)
    Codex_generated_schema.type_mappings
  @ [ "index.ts"; "v2/index.ts" ]

(* Precomputed export trees (fix round 6): the embedded
   stable/experimental archives (precomputed_exports.rs
   include_bytes!) decoded exactly as load_exports does --
   zstd decode, then PrecomputedExports {typescript,
   json_schema, internal_json_schema} BTreeMaps (sorted
   path order). Pass 7 probe: generate-ts still emitted
   994 files for both default and --experimental and
   generate-json-schema 333/498, because protocol supplied
   only stable paths + the stable JSON tree; the full
   contents for both sets (stable TS 851 / JSON 335 /
   internal 1, experimental TS 1041 / JSON 501) are now
   supplied here for root/appserver to write verbatim
   instead of their generator tree. Error contexts are
   upstream's verbatim. *)
let base64_decode text =
  let value = function
    | 'A' .. 'Z' as c -> Char.code c - Char.code 'A'
    | 'a' .. 'z' as c -> Char.code c - Char.code 'a' + 26
    | '0' .. '9' as c -> Char.code c - Char.code '0' + 52
    | '+' -> 62
    | '/' -> 63
    | _ -> -1
  in
  let n = String.length text in
  let buf = Buffer.create (n / 4 * 3) in
  let rec go i =
    if i + 4 <= n then begin
      let a = value text.[i] in
      let b = value text.[i + 1] in
      let c = if text.[i + 2] = '=' then 0 else value text.[i + 2] in
      let d = if text.[i + 3] = '=' then 0 else value text.[i + 3] in
      Buffer.add_char buf (Char.chr ((a lsl 2) lor (b lsr 4)));
      if text.[i + 2] <> '=' then
        Buffer.add_char buf
          (Char.chr (((b land 15) lsl 4) lor (c lsr 2)));
      if text.[i + 3] <> '=' then
        Buffer.add_char buf
          (Char.chr (((c land 3) lsl 6) lor d));
      go (i + 4)
    end
  in
  go 0;
  Buffer.contents buf

type precomputed_exports = {
  exports_typescript : (string * string) list;
  exports_json_schema : (string * string) list;
  exports_internal_json_schema : (string * string) list;
}

let string_map_of_json = function
  | J.Object fields ->
      List.filter_map
        (function
          | path, J.String contents -> Some (path, contents)
          | _ -> None)
        fields
      |> List.sort (fun (a, _) (b, _) -> String.compare a b)
  | _ -> []

let load_precomputed_exports archive_base64 =
  match
    Rollout_fs.zstd_decompress (base64_decode archive_base64)
  with
  | Error _ ->
      Error "decompress precomputed app-server protocol exports"
  | Ok bytes -> (
      match J.of_string_result bytes with
      | Error _ ->
          Error "decode precomputed app-server protocol exports"
      | Ok json ->
          let map key =
            string_map_of_json
              (Option.value (J.find key json) ~default:(J.Object []))
          in
          Ok
            { exports_typescript = map "typescript";
              exports_json_schema = map "json_schema";
              exports_internal_json_schema =
                map "internal_json_schema" })

let stable_exports_cache = ref None
let experimental_exports_cache = ref None

let precomputed_exports_entry ~experimental =
  let cache =
    if experimental then experimental_exports_cache
    else stable_exports_cache
  in
  match !cache with
  | Some exports -> Ok exports
  | None -> (
      let archive =
        if experimental then
          Codex_precomputed_experimental_archive.archive_base64 ()
        else Codex_precomputed_stable_archive.archive_base64 ()
      in
      match load_precomputed_exports archive with
      | Ok exports ->
          cache := Some exports;
          Ok exports
      | Error _ as e -> e)

let stable_typescript_tree_entry () =
  Result.map
    (fun exports -> exports.exports_typescript)
    (precomputed_exports_entry ~experimental:false)

let experimental_typescript_tree_entry () =
  Result.map
    (fun exports -> exports.exports_typescript)
    (precomputed_exports_entry ~experimental:true)

let experimental_json_schema_tree_entry () =
  Result.map
    (fun exports -> exports.exports_json_schema)
    (precomputed_exports_entry ~experimental:true)

let internal_json_schema_tree_entry () =
  Result.map
    (fun exports -> exports.exports_internal_json_schema)
    (precomputed_exports_entry ~experimental:false)

(* generate-ts / generate-json-schema /
   generate-internal-json-schema write contract
   (precomputed_exports.rs): validated relative paths
   (empty or any non-Normal component is the verbatim
   error), parent creation, index/header rules for TS,
   optional prettier, trailing-whitespace trim. Returns
   the written file count. *)
let generated_ts_header = "// GENERATED CODE! DO NOT MODIFY BY HAND!\n\n"

(* Rust Path::components (fix round 12): repeated
   separators and inner "." components are normalized
   away, a leading "./" yields a CurDir component and
   ".." a ParentDir component, both non-Normal and
   rejected upstream; absolute paths likewise. *)
let validated_export_path path =
  let components = String.split_on_char '/' path in
  let leading_curdir =
    match components with "." :: _ -> true | _ -> false
  in
  let normals =
    List.filter (fun c -> c <> "" && c <> ".") components
  in
  if
    path = "" || path.[0] = '/' || leading_curdir
    || normals = [] || List.mem ".." normals
  then Error ("invalid precomputed export path: " ^ path)
  else Ok (String.concat "/" normals)

let write_precomputed_export ~out_dir (path, contents) =
  match validated_export_path path with
  | Error _ as e -> e
  | Ok relative ->
      let full = Filename.concat out_dir relative in
      let parent = Filename.dirname full in
      (match Codex_generate_export_io.create_dir_all parent with
       | Error err ->
           Error
             (Printf.sprintf "Failed to create %s: %s" parent
                (Codex_generate_export_io.io_error_display err))
       | Ok () -> (
           (* fs::write errno verbatim (fix round 16: the
              Sys_error stat-probe recovery misclassified
              ENOSPC-on-write as EACCES). *)
           match
             Codex_generate_export_io.write_file_entry full contents
           with
           | Ok () -> Ok full
           | Error err ->
               Error
                 (Printf.sprintf "Failed to write %s: %s" full
                    (Codex_generate_export_io.io_error_display err))))

let write_precomputed_tree ~out_dir files =
  let rec go written = function
    | [] -> Ok (List.rev written)
    | file :: rest -> (
        match write_precomputed_export ~out_dir file with
        | Ok full -> go (full :: written) rest
        | Error _ as e -> e)
  in
  go [] files

let trim_trailing_line_whitespace content =
  let buf = Buffer.create (String.length content) in
  let rec go start =
    if start < String.length content then begin
      let stop =
        match String.index_from_opt content start '\n' with
        | Some i -> i
        | None -> String.length content
      in
      let line_end = ref stop in
      while
        !line_end > start
        && (content.[!line_end - 1] = ' '
            || content.[!line_end - 1] = '\t')
      do
        decr line_end
      done;
      Buffer.add_substring buf content start (!line_end - start);
      if stop < String.length content then begin
        Buffer.add_char buf '\n';
        go (stop + 1)
      end
    end
  in
  go 0;
  Buffer.contents buf

let generate_ts_entry ~out_dir ~experimental ~generate_indices
    ~ensure_headers ~prettier =
  match precomputed_exports_entry ~experimental with
  | Error _ as e -> e
  | Ok exports ->
      let files =
        List.filter_map
          (fun (path, contents) ->
            let is_index = Filename.basename path = "index.ts" in
            if is_index && not generate_indices then None
            else
              let contents =
                if ensure_headers || is_index then contents
                else if
                  String.length contents
                  >= String.length generated_ts_header
                  && String.sub contents 0
                       (String.length generated_ts_header)
                     = generated_ts_header
                then
                  String.sub contents
                    (String.length generated_ts_header)
                    (String.length contents
                     - String.length generated_ts_header)
                else contents
              in
              Some (path, contents))
          exports.exports_typescript
      in
      (match write_precomputed_tree ~out_dir files with
       | Error _ as e -> e
       | Ok written ->
           let prettier_result =
             match prettier with
             | Some prettier_bin when written <> [] ->
                 Codex_generate_export_io.run_prettier_entry
                   ~prettier_bin written
             | _ -> Ok ()
           in
           (match prettier_result with
            | Error _ as e -> e
            | Ok () ->
                (* trim_trailing_whitespace_in_ts_files
                   contexts verbatim (fix round 16: read/write
                   failures escaped as Sys_error). *)
                let rec trim_all = function
                  | [] -> Ok (List.length written)
                  | full :: rest -> (
                      match
                        Codex_generate_export_io.read_file_entry full
                      with
                      | Error err ->
                          Error
                            (Printf.sprintf "Failed to read %s: %s"
                               full
                               (Codex_generate_export_io
                                .io_error_display err))
                      | Ok contents ->
                          let trimmed =
                            trim_trailing_line_whitespace contents
                          in
                          if trimmed = contents then trim_all rest
                          else
                            match
                              Codex_generate_export_io
                              .write_file_entry full trimmed
                            with
                            | Ok () -> trim_all rest
                            | Error err ->
                                Error
                                  (Printf.sprintf
                                     "Failed to write %s: %s" full
                                     (Codex_generate_export_io
                                      .io_error_display err)))
                in
                trim_all written))

let generate_json_entry ~out_dir ~experimental =
  match precomputed_exports_entry ~experimental with
  | Error _ as e -> e
  | Ok exports -> (
      match
        write_precomputed_tree ~out_dir exports.exports_json_schema
      with
      | Ok written -> Ok (List.length written)
      | Error _ as e -> e)

let generate_internal_json_entry ~out_dir =
  match precomputed_exports_entry ~experimental:false with
  | Error _ as e -> e
  | Ok exports -> (
      match
        write_precomputed_tree ~out_dir
          exports.exports_internal_json_schema
      with
      | Ok written -> Ok (List.length written)
      | Error _ as e -> e)

(* ================= login status ================= *)

(* `codex login status` decision (cli login.rs): no stored
   auth prints "Not logged in" and exits 1; stored auth
   prints the mode line and exits 0. Root supplies the
   stored mode (provider track owns auth.json); protocol
   owns the wording/exit contract. *)
type login_status = {
  login_lines : string list; (* stderr, in order *)
  login_exit_code : int;
}

(* [masked_api_key] is root/provider's safe_format_key
   output; the raw key never enters protocol. Headers auth
   cannot be loaded from storage upstream (unreachable). *)
let login_status_entry ?masked_api_key ?api_key_notice stored_mode =
  let ok lines = { login_lines = lines; login_exit_code = 0 } in
  match stored_mode with
  | None -> { login_lines = [ "Not logged in" ]; login_exit_code = 1 }
  | Some Codex_auth_account_plan_types.Auth_api_key ->
      ok
        (("API key configured - "
          ^ Option.value masked_api_key ~default:"")
         ::
         (match api_key_notice with Some n -> [ n ] | None -> []))
  | Some
      ( Codex_auth_account_plan_types.Auth_chatgpt
      | Codex_auth_account_plan_types.Auth_chatgpt_auth_tokens ) ->
      ok [ "Logged in using ChatGPT" ]
  | Some Codex_auth_account_plan_types.Auth_agent_identity ->
      ok [ "Logged in using access token" ]
  | Some Codex_auth_account_plan_types.Auth_personal_access_token ->
      ok [ "Logged in using personal access token" ]
  | Some Codex_auth_account_plan_types.Auth_bedrock_api_key ->
      ok [ "Logged in using Amazon Bedrock API key" ]
  | Some Codex_auth_account_plan_types.Auth_bedrock_access_keys ->
      ok [ "Logged in using Amazon Bedrock AWS access keys" ]
  | Some Codex_auth_account_plan_types.Auth_headers ->
      { login_lines =
          [ "Error checking login status: header auth cannot be loaded \
             from auth storage" ];
        login_exit_code = 1 }

(* ================= host probes ================= *)

(* Default host wiring for the injected-probe permission
   modules: root/sandbox call these instead of test
   doubles (filesystem facts transcribed 1:1 from
   protocol/src/permissions.rs std::fs calls). *)
let host_fs_probe = Fs_facts.host_fs_probe
let host_metadata_probe = Fs_facts.host_metadata_probe

(* Composed host facts (fix round 6 supply): sandbox/root
   call these instead of re-deriving the permission fact
   gathering -- tmpdir/slash-tmp special paths, the
   PrepareLinuxMounts/ELOOP prepared-entry filter,
   default read-only subpaths (gitdir pointer included),
   and ambient nested-project retention. All execute the
   real filesystem facts transcribed in
   Codex_permissions_filesystem_facts. *)
let resolve_tmpdir_entry = Fs_facts.resolve_tmpdir_special_path
let resolve_slash_tmp_entry = Fs_facts.resolve_slash_tmp_special_path

let prepared_entry_kept_entry = Fs_facts.prepared_entry_kept

let default_read_only_subpaths_entry =
  Fs_facts.default_read_only_subpaths_for_writable_root

let ambient_nested_projects_entry = Fs_facts.ambient_nested_projects

let ambient_read_only_subpath_kept_entry =
  Fs_facts.ambient_read_only_subpath_kept

let gitdir_effective_path_entry = Fs_facts.gitdir_effective_path

(* ================= model catalog ================= *)

(* model/list entry (fix round 4): root/provider supply the
   catalog snapshot + auth mode; protocol owns priority
   order, auth filter, default marking, v2 Model wire shape
   and catalog_processor pagination. Pass 4 model/list was
   empty data for lack of this surface. *)
let model_presets_entry = Codex_model_catalog_entry.presets_of_catalog
let model_list_response_entry =
  Codex_model_catalog_entry.model_list_response_entry

(* ================= thread history ================= *)

(* Read-path catch-up / delete for the thread_history db;
   the recorder already projects on create/turn/close. *)
let project_thread_history_entry =
  Codex_thread_history_projection.project_rollout_file

let delete_thread_history_entry =
  Codex_thread_history_projection.delete_thread_history

(* ================= live notifications ================= *)

(* Live notification supply (fix round 7): app-server/root
   feed core event_msg JSON through here instead of
   re-deriving the item/started|completed|delta mapping
   and the live projection observe/retention/cap rules
   (event_mapping.rs + thread_history live projection).
   Pass 7: live notifications were root-unwired, so the
   projection semantics were not observable in the
   binary (#135/#149-151). Unsupported event types are
   the upstream unreachable arm, surfaced as Error. *)
type live_projection = Live.live_thread_projection

let live_projection_entry () = Live.live_projection_all_items ()

let live_projection_in_progress_entry () =
  Live.live_projection_in_progress_items_only ()

let live_notification_entry ~thread_id ~turn_id event =
  try
    Ok
      (Event_mapping.item_event_to_server_notification event
         thread_id turn_id)
  with Event_mapping.Unsupported_item_event ty ->
    Error ("unsupported item event: " ^ ty)

let live_observe_entry projection notification =
  Live.observe projection notification

let live_keep_latest_text_entry projection =
  Live.set_completed_agent_message_retention projection
    Live.Keep_latest_text

let live_current_turn_snapshot_entry projection =
  Live.current_turn_snapshot projection Live.Full

let live_in_progress_items_entry projection =
  Live.in_progress_items projection

let live_evicted_agent_message_ids_entry projection =
  Live.evicted_agent_message_ids projection

(* ================= initial request input ================= *)

(* Initial input assembly supply (fix round 7): the
   request/rollout initial block is developer sections
   (skills + permissions instructions), then the user
   environment_context, then the prompt -- each a
   message with msg_ id and passthrough turn_id /
   create_time / content_item_kinds / provenance
   (pass 7 oracle input 4 vs occx 1; the texts stay
   core/provider-owned, protocol owns the item shape).
   [developer_sections] are (kind, provenance, text) in
   order; empty sections are dropped, and no developer
   message is emitted when none remain. *)
let initial_input_items_entry ~turn_id ~developer_sections
    ~environment_context ~prompt_items =
  let create_time = create_time_now_string () in
  let developer =
    match
      List.filter (fun (_, _, text) -> text <> "")
        developer_sections
    with
    | [] -> []
    | sections ->
        [ stamp_message_passthrough ~turn_id ~create_time
            ~kinds:(Some (List.map (fun (k, _, _) -> k) sections))
            ~metadata:
              (Some
                 (List.map
                    (fun (_, provenance, _) ->
                      { Models.provenance })
                    sections))
            (with_message_id
               (Models.Message
                  { encrypted_content = None; status = None;
                    id = None; role = "developer";
                    content =
                      List.map
                        (fun (_, _, text) ->
                          Models.Input_text { text })
                        sections;
                    phase = None; passthrough = None })) ]
  in
  let environment =
    match environment_context with
    | None | Some "" -> []
    | Some text ->
        [ stamp_message_passthrough ~turn_id ~create_time
            ~kinds:(Some [ "environments.environment_context" ])
            ~metadata:
              (Some
                 [ { Models.provenance =
                       Models.Provenance_harness
                         { hook = false } } ])
            (with_message_id
               (Models.Message
                  { encrypted_content = None; status = None;
                    id = None; role = "user";
                    content = [ Models.Input_text { text } ];
                    phase = None; passthrough = None })) ]
  in
  let prompts =
    List.map
      (fun item ->
        let item = with_message_id item in
        let kinds, provenance =
          match item with
          | Models.Message { content; _ } ->
              ( Some (List.map user_content_kind content),
                Some
                  (List.map
                     (fun _ ->
                       { Models.provenance =
                           Models.Provenance_user })
                     content) )
          | _ -> (None, None)
        in
        stamp_message_passthrough ~turn_id ~create_time ~kinds
          ~metadata:provenance item)
      prompt_items
  in
  developer @ environment @ prompts

(* ================= rollout list filesystem ================= *)

(* Rollout list/find filesystem supply (fix round 7):
   the traverse/find decision cores were injected-plan
   only (#146/#147); these entries execute them against
   the real sessions/YYYY/MM/DD (nested) or
   archived_sessions (flat) trees, head summaries and
   filters included, for app-server thread/list fallback
   and resume lookup. Candidates scan newest-first;
   updated/recency order by mtime. *)
let collect_rollout_files root =
  let rec walk dir depth acc =
    if depth > 4 || not (Sys.file_exists dir) then acc
    else
      match Sys.readdir dir with
      | exception Sys_error _ -> acc
      | names ->
          Array.fold_left
            (fun acc name ->
              let path = Filename.concat dir name in
              (* DirEntry::file_type does not follow symlinks
                 (list_files unit test: a symlinked rollout
                 is not a candidate, plain sibling wins). *)
              let is_symlink =
                match Unix.lstat path with
                | stats -> stats.Unix.st_kind = Unix.S_LNK
                | exception Unix.Unix_error _ -> false
              in
              if is_symlink then acc
              else if Sys.is_directory path then
                walk path (depth + 1) acc
              else if
                String.length name > 8
                && String.sub name 0 8 = "rollout-"
                && Filename.check_suffix name ".jsonl"
              then path :: acc
              else acc)
            acc names
  in
  walk root 0 []

let rollout_candidates_of_files files =
  List.filter_map
    (fun path ->
      match
        Thread_list.parse_timestamp_uuid_from_filename
          (Filename.basename path)
      with
      | None -> None
      | Some (ts, id) ->
          let updated_at =
            match Unix.stat path with
            | stat ->
                Some
                  { Thread_list.ts_secs =
                      Int64.of_float stat.Unix.st_mtime;
                    ts_nanos = 0 }
            | exception Unix.Unix_error _ -> None
          in
          Some
            { Thread_list.cand_ts = ts; cand_id = id;
              cand_path = path; cand_updated_at = updated_at })
    files

let thread_list_filesystem_entry ~codex_home ~archived ~page_size
    ~cursor ~sort_key ~allowed_sources ~model_providers
    ~cwd_filters ~default_provider ~include_empty =
  let root =
    Filename.concat codex_home
      (if archived then Rollout.archived_sessions_subdir
       else Rollout.sessions_subdir)
  in
  let files = collect_rollout_files root in
  let candidates = rollout_candidates_of_files files in
  let candidates =
    match sort_key with
    | Thread_list.Created_at ->
        List.sort
          (fun a b ->
            match
              Thread_list.compare_timestamp b.Thread_list.cand_ts
                a.Thread_list.cand_ts
            with
            | 0 ->
                String.compare b.Thread_list.cand_id
                  a.Thread_list.cand_id
            | c -> c)
          candidates
    | Thread_list.Updated_at | Thread_list.Recency_at ->
        Thread_list.sort_candidates_by_updated candidates
  in
  let anchor =
    Option.bind cursor Thread_list.parse_cursor
  in
  let filters =
    Thread_list.summary_filters_of_config
      { Thread_list.tlc_allowed_sources = allowed_sources;
        tlc_model_providers = model_providers;
        tlc_cwd_filters = cwd_filters;
        tlc_default_provider = default_provider;
        tlc_layout =
          (if archived then Thread_list.Flat
           else Thread_list.Nested_by_date);
        tlc_include_attached_threads = false }
  in
  let build candidate =
    let path = candidate.Thread_list.cand_path in
    let lines =
      match Rollout_fs.read_file_bytes path with
      | exception Sys_error _ -> []
      | contents -> String.split_on_char '\n' contents
    in
    match Thread_list.read_head_summary lines filters with
    | Error _ | Ok None -> None
    | Ok summary ->
        let updated_at =
          Option.map
            (fun ts -> Thread_list.format_rfc3339 ts)
            candidate.Thread_list.cand_updated_at
        in
        Thread_list.build_thread_item path summary updated_at
          (if include_empty then Thread_list.Include_empty
           else Thread_list.Require_preview)
  in
  Thread_list.traverse_page ~page_size ~anchor ~sort_key
    ~scanned_files:(List.length candidates)
    ~created_visitor:(sort_key = Thread_list.Created_at)
    candidates build

(* find_thread_path supply: filename scan over active
   then archived trees (newest match wins per tree,
   active first), the decision flow the DB lookup
   composes with. *)
let find_thread_path_filesystem_entry ~codex_home ~thread_id =
  let scan subdir =
    Thread_list.newest_thread_path
      (collect_rollout_files (Filename.concat codex_home subdir))
      thread_id
  in
  match scan Rollout.sessions_subdir with
  | Some _ as found -> found
  | None -> scan Rollout.archived_sessions_subdir

(* ================= generate defaults ================= *)

(* Generate default-options supply (fix round 7):
   upstream CLI defaults are generate_indices +
   ensure_headers + run_prettier, experimental off
   (precomputed_exports.rs GenerateTsOptions::default);
   root/appserver call these with only out_dir /
   experimental / prettier instead of re-deriving the
   option bundle (#12-14/#335/#341/#346). *)
let generate_ts_default_entry ~out_dir ~experimental ~prettier =
  generate_ts_entry ~out_dir ~experimental
    ~generate_indices:true ~ensure_headers:true ~prettier

let generate_json_default_entry ~out_dir ~experimental =
  generate_json_entry ~out_dir ~experimental

let generate_internal_json_default_entry ~out_dir =
  generate_internal_json_entry ~out_dir

(* ================= prompt image loading ================= *)

(* Image load supply (fix round 8, #241/#157): the
   executable loader core (format guess, header
   dimensions, structural validation, preserve-source
   byte-identical data URL, upstream error shapes) behind
   one entry root/tools call with only path + bytes +
   detail; label/error placeholder composition stays in
   Codex_response_item_content_projection. Resize and
   re-encode remain the modelled pixel-codec residual. *)
module Image_loader = Codex_image_prompt_loader

let load_image_for_prompt_entry ~path ~file_bytes ~detail =
  match
    Image_loader.load_for_prompt_bytes path file_bytes
      (Projection.prompt_image_mode_of_detail detail)
  with
  | Ok encoded ->
      Ok
        (Image_loader.data_url_from_bytes encoded.Image_loader.mime
           encoded.Image_loader.bytes)
  | Error _ as e -> e

let local_image_items_entry ~path ~file_bytes ~label_number ~detail =
  Projection.local_image_content_items_with_label_number
    (fun path file_bytes _mode ->
      load_image_for_prompt_entry ~path ~file_bytes ~detail)
    path file_bytes label_number detail

let image_dimensions_entry bytes = Image_loader.image_dimensions bytes

let encoded_image_dimensions_entry encoded =
  Image_loader.encoded_dimensions encoded

(* ================= initial context sections ================= *)

(* Developer-section kind/provenance supply (fix round 8,
   #4/#39): the initial developer message sections carry
   fixed content_item_kinds + provenance (pass 8 oracle
   rollout: host_skills.instructions/skills,
   permissions.instructions/harness); provider/root
   supplies only the section texts, protocol owns the
   kind/provenance pairing so request and rollout shapes
   cannot drift apart. *)
let skills_instructions_section text =
  ("host_skills.instructions", Models.Provenance_skills, text)

let permissions_instructions_section text =
  ( "permissions.instructions",
    Models.Provenance_harness { hook = false },
    text )

let developer_instructions_section text =
  ( "developer.instructions",
    Models.Provenance_harness { hook = false },
    text )

(* environment_context text renderer (fix round 8, #4):
   exact upstream shape (core context/environment_context
   + pass 8 oracle capture): cwd/shell/current_date/
   timezone lines, then the filesystem block when
   supplied. Root supplies the host facts (cwd, shell,
   date, timezone, filesystem text from the permissions
   composition); protocol owns the rendering so the
   request input and the persisted initial item match. *)
let environment_context_text_entry ~cwd ~shell ~current_date ~timezone
    ~filesystem_text =
  let lines =
    [ "<environment_context>";
      Printf.sprintf "  <cwd>%s</cwd>" cwd;
      Printf.sprintf "  <shell>%s</shell>" shell;
      Printf.sprintf "  <current_date>%s</current_date>" current_date;
      Printf.sprintf "  <timezone>%s</timezone>" timezone ]
    @ (match filesystem_text with
       | None | Some "" -> []
       | Some text -> [ "  " ^ text ])
    @ [ "</environment_context>" ]
  in
  String.concat "\n" lines

(* ================= request metadata + world state ================= *)

(* client_metadata assembly supply (fix round 9, #4):
   responses_metadata.rs client_metadata() map, in
   upstream insertion order. Provider/root supplies the
   identity values and the turn-metadata JSON string;
   protocol owns the key set and optionality so the
   request shape cannot drift (originator is the
   source-newer key, drift #343 vs oracle). *)
let client_metadata_entry ~installation_id ~originator ~session_id
    ~thread_id ~window_id ~turn_id ~subagent_header
    ~parent_thread_id ~parent_turn_id ~root_turn_id
    ~turn_metadata_json =
  let base =
    [ ("x-codex-installation-id", installation_id);
      ("originator", originator);
      ("session_id", session_id);
      ("thread_id", thread_id);
      ("x-codex-window-id", window_id) ]
  in
  let optional key = function
    | Some value -> [ (key, value) ]
    | None -> []
  in
  base
  @ optional "turn_id" turn_id
  @ optional "x-openai-subagent" subagent_header
  @ optional "x-codex-parent-thread-id" parent_thread_id
  @ optional "parent_turn_id" parent_turn_id
  @ optional "root_turn_id" root_turn_id
  @ optional "x-codex-turn-metadata" turn_metadata_json

(* world_state item supply (fix round 9, #7): the
   persisted state is a BTreeMap of section snapshots;
   sections whose feature is off still serialize their
   empty/false snapshot (pass 9 oracle world_state).
   Root/core supplies the live sections (model,
   collaboration_mode, environments, host_skills,
   permissions, skills, model_catalog, ...); protocol
   fills only the absent empty-section defaults and
   sorts keys, never inventing live values. *)
let world_state_item_entry ~full sections =
  let defaults =
    [ ("agents_md", J.Object []);
      ("apps_instructions", J.Bool false);
      ("context_window_guidance", J.String "");
      ("environments_instructions", J.Bool false);
      ("git_attribution", J.Bool false);
      ("managed_developer_instructions", J.Object []);
      ("multi_agent_mode", J.Object []);
      ("persistent_mode", J.Object []);
      ("plugins_instructions", J.Bool false);
      ("realtime", J.obj [ ("active", J.some (J.Bool false)) ]) ]
  in
  (* BTreeMap state (fix round 15): duplicate section keys
     collapse last-wins to one entry, defaults included. *)
  let merged =
    List.fold_left
      (fun acc (key, value) ->
        (key, value) :: List.remove_assoc key acc)
      [] (defaults @ sections)
    |> List.sort (fun (a, _) (b, _) -> String.compare a b)
  in
  { Proto.full; state = merged }

(* One-call generate dispatch (fix round 11, #12-14/#335/#341/#346/#348):
   CLI kind verbatim; unknown kinds error, never silent. *)
let generate_dispatch_entry ~kind ~out_dir ~experimental ~prettier =
  match kind with
  | "generate-ts" -> generate_ts_default_entry ~out_dir ~experimental ~prettier
  | "generate-json-schema" -> generate_json_default_entry ~out_dir ~experimental
  | "generate-internal-json-schema" -> generate_internal_json_default_entry ~out_dir
  | other -> Error ("unknown generate kind: " ^ other)

(* task_complete ttft supply (fix round 13, #359): root
   passes its turn-start / first-token millisecond instants. *)
let fill_turn_complete_ttft_entry =
  Codex_turn_record_defaults.fill_turn_complete_ttft_entry

(* One-call turn recording with initial block (fix round 11, #5/#7/#350/#351):
   section texts + prompt + world sections assembled here; explicit inputs win. *)
let record_turn_with_initial_entry recorder ~turn_id ~developer_sections
    ~environment_context ~prompt_items ~world_sections inputs =
  let initial =
    if inputs.initial_response_items <> [] then inputs.initial_response_items
    else
      List.map (fun item -> (item, None))
        (initial_input_items_entry ~turn_id ~developer_sections
           ~environment_context ~prompt_items)
  in
  let world_state =
    match (inputs.world_state, world_sections) with
    | Some _ as supplied, _ -> supplied
    | None, Some sections -> Some (world_state_item_entry ~full:true sections)
    | None, None -> None
  in
  record_turn recorder { inputs with initial_response_items = initial; world_state }

(* Managed-policy constraint gate (round 48 wiring): the
   Enforcement constraint surface (validate_managed_deny_read,
   for_approved_command, get_unreadable_roots_with_context,
   with_materialized_project_roots) had no production caller
   in this tree; it is reachable from the protocol entry
   through these compositions. *)
let managed_policy_gate_entry =
  Codex_constraint_negative_probes.managed_policy_gate

let approved_command_gate_entry =
  Codex_constraint_negative_probes.approved_command_gate

let review_decision_gate_entry =
  Codex_constraint_negative_probes.review_decision_gate

(* Hook-run constraint gate (round 52 wiring). *)
let hook_run_gate_entry = Codex_constraint_negative_probes.hook_run_gate

(* Approval-event constraint gate (round 53 wiring). *)
let approval_event_gate_entry =
  Codex_approval_event_negative_probes.approval_event_gate

(* Tool-call event constraint gate (round 54 wiring). *)
let tool_call_event_gate_entry =
  Codex_tool_call_event_negative_probes.tool_call_event_gate

(* Turn-lifecycle event constraint gate (round 55 wiring). *)
let turn_lifecycle_event_gate_entry =
  Codex_turn_lifecycle_event_negative_probes.turn_lifecycle_event_gate

(* Message event constraint gate (round 56 wiring). *)
let message_event_gate_entry =
  Codex_message_event_negative_probes.message_event_gate

(* Item / hook event constraint gate (round 57 wiring). *)
let item_hook_event_gate_entry =
  Codex_item_hook_event_negative_probes.item_hook_event_gate

(* Realtime / model auxiliary event constraint gate (round 58 wiring). *)
let realtime_model_event_gate_entry =
  Codex_realtime_model_event_negative_probes.realtime_model_event_gate

(* Thread-state / notice / review event constraint gate (round 59 wiring). *)
let thread_state_event_gate_entry =
  Codex_thread_state_event_negative_probes.thread_state_event_gate

(* Session / collab-begin / raw-response event constraint
   gate (round 60 wiring). *)
let session_collab_event_gate_entry =
  Codex_session_collab_event_negative_probes.session_collab_event_gate

(* Collab end / waiting event constraint gate (round 61
   wiring). *)
let collab_end_event_gate_entry =
  Codex_collab_end_event_negative_probes.collab_end_event_gate

(* Rollout item constraint gate (round 62 wiring). *)
let rollout_item_gate_entry =
  Codex_rollout_item_negative_probes.rollout_item_gate

(* Response item constraint gate (round 63 wiring). *)
let response_item_gate_entry =
  Codex_response_item_negative_probes.response_item_gate

(* Session meta / turn context constraint gates (round 64
   wiring). *)
let session_meta_gate_entry =
  Codex_session_turn_context_negative_probes.session_meta_gate

let turn_context_gate_entry =
  Codex_session_turn_context_negative_probes.turn_context_gate

(* User input constraint gate (round 65 wiring). *)
let user_input_gate_entry = Codex_user_input_negative_probes.user_input_gate

(* Model catalog constraint gate (round 66 wiring). *)
let model_catalog_gate_entry =
  Codex_model_catalog_negative_probes.model_catalog_gate

(* Turn-input constraint gate (round 67 wiring). *)
let turn_input_gate_entry = Codex_turn_input_negative_probes.turn_input_gate

(* Dynamic-tool constraint gate (round 68 wiring). *)
let dynamic_tool_gate_entry =
  Codex_dynamic_tool_negative_probes.dynamic_tool_gate

(* Request-permissions constraint gate (round 69 wiring). *)
let request_permissions_gate_entry =
  Codex_request_permissions_negative_probes.request_permissions_gate

(* Plan-tool constraint gate (round 70 wiring). *)
let update_plan_gate_entry =
  Codex_plan_tool_negative_probes.update_plan_gate

(* Request-user-input constraint gate (round 71 wiring). *)
let request_user_input_gate_entry =
  Codex_request_user_input_negative_probes.request_user_input_gate

(* Extension-item constraint gate (round 72 wiring). *)
let extension_item_gate_entry =
  Codex_extension_item_negative_probes.extension_item_gate

(* Message-item constraint gate (round 73 wiring). *)
let message_item_gate_entry =
  Codex_message_item_negative_probes.message_item_gate

(* Retained-context evidence constraint gate (round 74 wiring). *)
let retained_context_gate_entry =
  Codex_retained_context_negative_probes.retained_context_gate

(* App-server envelope constraint gate (round 75 wiring). *)
let app_server_envelope_gate_entry =
  Codex_app_server_envelope_negative_probes.app_server_envelope_gate

(* App-server v2 wire constraint gate (round 76 wiring). *)
let app_server_v2_wire_gate_entry =
  Codex_app_server_v2_wire_negative_probes.app_server_v2_wire_gate

(* App-server wire constraint gate (round 77 wiring). *)
let app_server_wire_gate_entry =
  Codex_app_server_wire_negative_probes.app_server_wire_gate

(* App-server exec/policy/MCP wire constraint gate (round 78 wiring). *)
let exec_policy_mcp_gate_entry =
  Codex_app_server_exec_policy_mcp_negative_probes.exec_policy_mcp_gate

(* App-server item/plugin wire constraint gate (round 79 wiring). *)
let item_plugin_gate_entry =
  Codex_app_server_item_plugin_negative_probes.item_plugin_gate

(* App-server thread/turn wire constraint gate (round 80 wiring). *)
let thread_turn_gate_entry =
  Codex_app_server_thread_turn_negative_probes.thread_turn_gate

(* App-server absent-wire constraint gate (round 81 wiring). *)
let absent_wire_gate_entry =
  Codex_app_server_absent_wire_negative_probes.absent_wire_gate

(* App-server thread-data/realtime wire constraint gate
   (round 82 wiring). *)
let thread_data_gate_entry =
  Codex_thread_data_realtime_negative_probes.thread_data_gate

(* Guardian/elicitation/patch-apply event wire constraint gate
   (round 83 wiring). *)
let guardian_elicitation_patch_gate_entry =
  Codex_guardian_elicitation_patch_negative_probes
  .guardian_elicitation_patch_gate

(* Internal TurnItem wire constraint gate (round 84 wiring). *)
let turn_item_gate_entry = Codex_turn_item_negative_probes.turn_item_gate

(* Compaction resume-metadata constraint gate (round 85 wiring). *)
let compaction_resume_gate_entry =
  Codex_compaction_resume_negative_probes.compaction_resume_gate

(* Managed MCP policy constraint gate (round 86 wiring). *)
let mcp_policy_gate_entry =
  Codex_mcp_policy_negative_probes.mcp_policy_gate

(* Network-policy absent-wire constraint gate
   (unit-test-surface expansion wiring). *)
let network_policy_absent_wire_gate_entry =
  Codex_network_policy_absent_wire_negative_probes
  .network_policy_absent_wire_gate

(* Protocol-event unit-depth gate (unit-test round 3 wiring). *)
let protocol_event_depth_gate_entry =
  Codex_protocol_event_unit_depth_probes.protocol_event_depth_gate

(* Model unit-depth gate (unit-test round 4 wiring). *)
let model_depth_gate_entry =
  Codex_model_unit_depth_probes.model_depth_gate

(* Permissions unit-depth gate (unit-test round 5 wiring). *)
let permissions_depth_gate_entry =
  Codex_permissions_unit_depth_probes.permissions_depth_gate

(* OpenAI-model unit-depth gate (unit-test round 6 wiring). *)
let openai_model_depth_gate_entry =
  Codex_openai_model_unit_depth_probes.openai_model_depth_gate

(* Credential/config unit-depth gate (unit-test round 7 wiring). *)
let credential_config_depth_gate_entry =
  Codex_credential_config_unit_depth_probes.credential_config_depth_gate

(* Executed/target unit-depth gate (unit-test round 8 wiring). *)
let executed_target_depth_gate_entry =
  Codex_executed_target_unit_depth_probes.executed_target_depth_gate

(* Remaining-tail unit-depth gate (unit-test round 9 wiring). *)
let remaining_tail_depth_gate_entry =
  Codex_remaining_tail_unit_depth_probes.remaining_tail_depth_gate

(* Zero-test-wire unit-depth gate (unit-test round 10 wiring). *)
let zero_test_wire_depth_gate_entry =
  Codex_zero_test_wire_unit_depth_probes.zero_test_wire_depth_gate

(* Environment/hooks unit-depth gate (unit-test round 11 wiring). *)
let environment_hooks_depth_gate_entry =
  Codex_environment_hooks_unit_depth_probes.environment_hooks_depth_gate

(* Legacy/permissions unit-depth gate (unit-test round 12 wiring). *)
let legacy_permissions_depth_gate_entry =
  Codex_legacy_permissions_unit_depth_probes.legacy_permissions_depth_gate

(* Residual wire-strict unit-depth gate (unit-test round 13 wiring). *)
let residual_wire_strict_depth_gate_entry =
  Codex_residual_wire_strict_unit_depth_probes.residual_wire_strict_depth_gate

(* MCP wire-strict unit-depth gate (unit-test round 14 wiring). *)
let mcp_wire_strict_depth_gate_entry =
  Codex_mcp_wire_strict_unit_depth_probes.mcp_wire_strict_depth_gate

(* Permission-approval wire-strict unit-depth gate (unit-test
   round 15 wiring). *)
let permission_approval_wire_strict_depth_gate_entry =
  Codex_permission_approval_wire_strict_unit_depth_probes
  .permission_approval_wire_strict_depth_gate

(* Server-request approval wire-strict unit-depth gate
   (unit-test round 16 wiring). *)
let server_request_approval_wire_strict_depth_gate_entry =
  Codex_server_request_approval_wire_strict_unit_depth_probes
  .server_request_approval_wire_strict_depth_gate

(* Client-request Pass_object wire-strict unit-depth gate
   (unit-test round 17 wiring). *)
let client_request_pass_object_wire_strict_depth_gate_entry =
  Codex_client_request_pass_object_wire_strict_unit_depth_probes
  .client_request_pass_object_wire_strict_depth_gate

(* Client-request Object_specs wire-strict unit-depth gate
   (unit-test round 18 wiring). *)
let client_request_object_specs_wire_strict_depth_gate_entry =
  Codex_client_request_object_specs_wire_strict_unit_depth_probes
  .client_request_object_specs_wire_strict_depth_gate

(* Client-request read/list wire-strict unit-depth gate
   (unit-test round 19 wiring). *)
let client_request_read_list_wire_strict_depth_gate_entry =
  Codex_client_request_read_list_wire_strict_unit_depth_probes
  .client_request_read_list_wire_strict_depth_gate

(* Client-request account wire-strict unit-depth gate
   (unit-test round 20 wiring). *)
let client_request_account_wire_strict_depth_gate_entry =
  Codex_client_request_account_wire_strict_unit_depth_probes
  .client_request_account_wire_strict_depth_gate

(* Server-notification wire-strict unit-depth gate
   (unit-test round 21 wiring). *)
let server_notification_wire_strict_depth_gate_entry =
  Codex_server_notification_wire_strict_unit_depth_probes
  .server_notification_wire_strict_depth_gate

(* Account-response wire-strict unit-depth gate
   (unit-test round 22 wiring). *)
let account_response_wire_strict_depth_gate_entry =
  Codex_account_response_wire_strict_unit_depth_probes
  .account_response_wire_strict_depth_gate
