(* Turn record absent-field defaults (T2 protocol,
   differential fix round 12). Pass 12 mock exec rollout
   (oracle 14 lines vs occx 10) plus a fresh pass 13 probe
   at ae71e179: occx turn_context lacks summary (oracle
   "none"), token_count info.model_context_window is null
   and rate_limits is null while task_started carries the
   same context window value upstream derives both from
   (core session/mod.rs: task_started and TokenUsageInfo
   both take turn_context.model_context_window()).

   Protocol owns only defaults upstream fixes in the
   persisted shape, never live values:
   - turn_context summary is the legacy placeholder
     Some(ReasoningSummaryConfig::None) written by
     context_item_with_mode for older readers
     (turn_context.rs), so an absent summary fills
     Summary_none; a supplied summary wins.
   - approvals_reviewer / disabled_plugin_ids /
     collaboration_mode defaults and the legacy
     sandbox_policy -> permission_profile normalization
     (fix round 8, moved here verbatim).
   - token_count info.model_context_window cross-fills
     from task_started.model_context_window (and the
     caller cross-fills the reverse) when exactly one
     side supplied it; neither side invents a window.
   - a supplied rate-limit snapshot without limit_id
     gains the default "codex" bucket
     (state/session.rs merge_rate_limit_fields); an
     absent snapshot stays absent, protocol does not
     invent quota state.

   Reuse: Codex_protocol_types / Codex_config_types shapes
   already in this library; ococ has no rollout turn
   record surface (overlap registry only). *)

module Proto = Codex_protocol_types
module Cfg = Codex_config_types

let fill_turn_context_defaults (context : Proto.turn_context_item) =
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
  { context with
    Proto.approvals_reviewer =
      (match context.Proto.approvals_reviewer with
       | Some _ as supplied -> supplied
       | None -> Some Cfg.Reviewer_user);
    disabled_plugin_ids =
      (match context.Proto.disabled_plugin_ids with
       | Some _ as supplied -> supplied
       | None -> Some []);
    collaboration_mode =
      (match context.Proto.collaboration_mode with
       | Some _ as supplied -> supplied
       | None ->
           Some
             { Cfg.mode = Cfg.Mode_default;
               settings =
                 { Cfg.model = context.Proto.model;
                   reasoning_effort = context.Proto.effort;
                   developer_instructions = None } });
    summary =
      (match context.Proto.summary with
       | Some _ as supplied -> supplied
       | None -> Some Cfg.Summary_none);
    permission_profile }

(* Default rate-limit bucket entry: the snapshot shape
   upstream persists when the backend reported no quota
   fields (limit_id "codex", every other field null, as
   in the pass 13 oracle token_count). Root/provider
   supplies this explicitly when it knows no snapshot
   was reported; the recorder never invents it. *)
let default_rate_limit_snapshot_entry : Proto.rate_limit_snapshot =
  { Proto.limit_id = Some "codex";
    limit_name = None;
    normal_model_slug = None;
    primary = None;
    secondary = None;
    credits = None;
    individual_limit = None;
    spend_control_reached = None;
    plan_type = None;
    rate_limit_reached_type = None }

let fill_rate_limit_snapshot_defaults
    (snapshot : Proto.rate_limit_snapshot) =
  match snapshot.Proto.limit_id with
  | Some _ -> snapshot
  | None -> { snapshot with Proto.limit_id = Some "codex" }

(* token_count cross-fill: [model_context_window] is the
   task_started value when root supplied one there. *)
let fill_token_count_defaults ~model_context_window token_count =
  Option.map
    (fun (info, rate_limits) ->
      let info =
        Option.map
          (fun (info : Proto.token_usage_info) ->
            match info.Proto.model_context_window with
            | Some _ -> info
            | None ->
                { info with
                  Proto.model_context_window = model_context_window })
          info
      in
      let rate_limits =
        Option.map fill_rate_limit_snapshot_defaults rate_limits
      in
      (info, rate_limits))
    token_count

(* token_count one-call supply (fix round 13, #355): the
   post-sampling token_count root records always carries a
   rate-limit snapshot upstream, because parse_default_rate_
   limit always yields Some (limit_id "codex" when no quota
   headers were reported, pass 13 oracle shape). When root
   supplies usage info but no snapshot, fill the default
   snapshot; a supplied snapshot only gains the limit_id
   default. No info and no snapshot stays absent (pre-
   sampling token counts invent nothing). *)
let token_count_entry ~model_context_window ~info ~rate_limits =
  match (info, rate_limits) with
  | None, None -> None
  | _ ->
      let rate_limits =
        match rate_limits with
        | Some _ as supplied -> supplied
        | None -> Some default_rate_limit_snapshot_entry
      in
      fill_token_count_defaults ~model_context_window
        (Some (info, rate_limits))

(* task_complete time_to_first_token_ms supply (fix round
   13, #359): turn_timing.rs measures first-token instant
   minus turn start, saturating, capped at i64::MAX
   (duration.as_millis try_from). Root/provider supplies
   the two millisecond instants it already tracks; a
   supplied value wins, missing instants stay absent. *)
let fill_turn_complete_ttft_entry ~started_at_ms ~first_token_at_ms
    (event : Proto.turn_complete_event) =
  match event.Proto.time_to_first_token_ms with
  | Some _ -> event
  | None -> (
      match (started_at_ms, first_token_at_ms) with
      | Some started, Some first ->
          let delta = Int64.sub first started in
          let delta = if delta < 0L then 0L else delta in
          { event with Proto.time_to_first_token_ms = Some delta }
      | _ -> event)

(* Reverse cross-fill for task_started: the window root
   supplied on token_count info, when task_started lacks
   it. Returns the filled event unchanged otherwise. *)
let fill_task_started_context_window ~model_context_window
    (event : Proto.turn_started_event) =
  match event.Proto.model_context_window with
  | Some _ -> event
  | None ->
      { event with Proto.model_context_window = model_context_window }
