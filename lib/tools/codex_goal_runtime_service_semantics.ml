(* Completeness deepening round 2 (2026-12-24, tools line):
   ext/goal runtime/service/extension host surface, split from
   codex_dispatch_goal_agent_host_semantics.ml for the
   2000-line file cap.  Host effects are parameters; decision
   sequence and wording are upstream-verbatim (52baeae). *)

module Goals = Codex_goals
module Goal_accounting =
  Codex_dispatch_goal_agent_host_semantics.Goal_accounting
module Goal_analytics =
  Codex_dispatch_goal_agent_host_semantics.Goal_analytics
module Goal_steering =
  Codex_dispatch_goal_agent_host_semantics.Goal_steering
module Goal_tool = Codex_dispatch_goal_agent_host_semantics.Goal_tool

(* ============ ext/goal: runtime.rs ============ *)

module Goal_runtime = struct
  module A = Goal_accounting

  type previous_snapshot = {
    prev_goal_id : string;
    prev_status : Goals.goal_status;
    prev_objective : string;
  }

  let previous_of_goal (goal : Goals.thread_goal) =
    { prev_goal_id = goal.goal_id; prev_status = goal.status;
      prev_objective = goal.objective }

  type stop_reason =
    | Turn_error
    | Usage_limit
    | Execution_unavailable of string
    | Empty_response

  (* Host surface: state DB, analytics, metrics, event sink,
     live thread.  Every callback is one upstream effect;
     ordering below is runtime.rs verbatim. *)
  type host = {
    get_goal : unit -> (Goals.thread_goal option, string) result;
    update_goal_status :
      Goals.goal_status -> string -> (Goals.thread_goal option, string) result;
    account_usage :
      time_delta:int -> token_delta:int -> mode:string ->
      expected_goal_id:string ->
      ([ `Updated of Goals.thread_goal | `Unchanged ], string) result;
    has_continuation_deferral : unit -> (bool, string) result;
    live_thread_available : unit -> bool;
    update_plan_enabled : unit -> bool;
    start_goal_turn_if_idle :
      Goal_steering.steering_item ->
      [ `Started of string | `Not_submitted | `Failed ];
    inject_if_running : Goal_steering.steering_item -> bool;
    clear_pending_turn_start_options : unit -> unit;
    analytics_created : Goals.thread_goal -> unit;
    analytics_cleared : Goals.thread_goal -> unit;
    analytics_usage_accounted :
      Goals.thread_goal -> Goal_analytics.attribution -> unit;
    analytics_status_changed :
      Goals.thread_goal -> Goals.goal_status option ->
      Goal_analytics.attribution -> unit;
    metrics_external_created : unit -> unit;
    metrics_resumed : unit -> unit;
    metrics_resumed_if_status_changed :
      Goals.goal_status option -> Goals.goal_status -> unit;
    metrics_terminal_if_status_changed :
      Goals.goal_status option -> Goals.thread_goal -> unit;
    emit_goal_updated :
      event_id:string -> turn_id:string option ->
      Goals.thread_goal -> unit;
  }

  type handle = {
    thread_id : string;
    host : host;
    accounting : A.state;
    root_accounting : A.state option;
    mutable enabled : bool;
    tools_available_for_thread : bool;
    tools_visible_for_thread : bool;
    goal_state_lock : A.semaphore;
  }

  let create ~thread_id ~host ~accounting ~root_accounting ~enabled
      ~tools_available_for_thread ~tools_visible_for_thread =
    { thread_id; host; accounting; root_accounting; enabled;
      tools_available_for_thread; tools_visible_for_thread;
      goal_state_lock = { A.taken = false; closed = false } }

  (* set_enabled (runtime.rs:117) *)
  let set_enabled handle enabled = handle.enabled <- enabled
  let is_enabled handle = handle.enabled

  (* tools_visible (runtime.rs:125) *)
  let tools_visible handle =
    is_enabled handle && handle.tools_visible_for_thread

  (* tools_available (runtime.rs:129) *)
  let tools_available handle =
    is_enabled handle && handle.tools_available_for_thread

  (* accounting_state (runtime.rs:137) *)
  let accounting_state handle = handle.accounting

  (* root_accounting_state (runtime.rs:141) *)
  let root_accounting_state handle = handle.root_accounting

  (* clear_pending_turn_start_options (runtime.rs:154) *)
  let clear_pending_turn_start_options handle =
    if handle.host.live_thread_available () then
      handle.host.clear_pending_turn_start_options ()

  (* goal_state_permit (runtime.rs:160): acquire error is
     rendered as its Display string. *)
  let goal_state_permit handle = A.acquire handle.goal_state_lock

  let with_goal_state_permit handle f =
    match goal_state_permit handle with
    | Error _ as error -> error
    | Ok permit ->
        let result = f () in
        A.release permit;
        result

  let current_goal_status_for_metrics handle expected_goal_id =
    match handle.host.get_goal () with
    | Error _ as error -> error
    | Ok goal ->
        Ok
          (match goal with
           | Some goal
             when (match expected_goal_id with
                   | None -> true
                   | Some id -> goal.Goals.goal_id = id) ->
               Some goal.Goals.status
           | _ -> None)

  (* account_active_goal_progress (runtime.rs:552) *)
  let account_active_goal_progress handle ~turn_id ~event_id ~mode
      ~disposition =
    match A.progress_accounting_permit handle.accounting with
    | Error _ as error -> error
    | Ok permit ->
        let finish result =
          A.release permit;
          result
        in
        (match A.progress_snapshot handle.accounting turn_id with
         | None -> finish (Ok None)
         | Some snapshot -> (
             match
               current_goal_status_for_metrics handle
                 (Some snapshot.A.expected_goal_id)
             with
             | Error _ as error -> finish error
             | Ok previous_status -> (
                 match
                   handle.host.account_usage
                     ~time_delta:snapshot.A.time_delta_seconds
                     ~token_delta:snapshot.A.token_delta ~mode
                     ~expected_goal_id:snapshot.A.expected_goal_id
                 with
                 | Error _ as error -> finish error
                 | Ok `Unchanged -> finish (Ok None)
                 | Ok (`Updated goal) ->
                     handle.host.metrics_terminal_if_status_changed
                       previous_status goal;
                     handle.host.analytics_usage_accounted goal
                       (Goal_analytics.Turn turn_id);
                     handle.host.analytics_status_changed goal
                       previous_status (Goal_analytics.Turn turn_id);
                     A.mark_progress_accounted_for_status
                       handle.accounting turn_id snapshot goal.status
                       disposition;
                     handle.host.emit_goal_updated ~event_id
                       ~turn_id:(Some turn_id) goal;
                     finish (Ok (Some (goal, goal.Goals.goal_id))))))

  let account_idle_goal_progress handle ~event_id ~mode ~disposition =
    match A.progress_accounting_permit handle.accounting with
    | Error _ as error -> error
    | Ok permit ->
        let finish result =
          A.release permit;
          result
        in
        (match A.idle_progress_snapshot handle.accounting with
         | None -> finish (Ok None)
         | Some snapshot -> (
             match
               current_goal_status_for_metrics handle
                 (Some snapshot.A.idle_expected_goal_id)
             with
             | Error _ as error -> finish error
             | Ok previous_status -> (
                 match
                   handle.host.account_usage
                     ~time_delta:snapshot.A.idle_time_delta_seconds
                     ~token_delta:snapshot.A.idle_token_delta ~mode
                     ~expected_goal_id:snapshot.A.idle_expected_goal_id
                 with
                 | Error _ as error -> finish error
                 | Ok `Unchanged ->
                     A.reset_idle_progress_baseline_and_clear_active_goal
                       handle.accounting;
                     finish (Ok None)
                 | Ok (`Updated goal) ->
                     handle.host.metrics_terminal_if_status_changed
                       previous_status goal;
                     handle.host.analytics_usage_accounted goal
                       Goal_analytics.No_turn;
                     handle.host.analytics_status_changed goal
                       previous_status Goal_analytics.No_turn;
                     A.mark_idle_progress_accounted_for_status
                       handle.accounting snapshot goal.status
                       disposition;
                     handle.host.emit_goal_updated ~event_id
                       ~turn_id:None goal;
                     finish (Ok (Some (goal, goal.Goals.goal_id))))))

  (* prepare_external_goal_mutation (runtime.rs:168) *)
  let prepare_external_goal_mutation handle =
    if not (is_enabled handle) then Ok ()
    else (
      A.reset_empty_responses handle.accounting;
      match A.current_turn_id handle.accounting with
      | Some turn_id ->
          Result.map ignore
            (account_active_goal_progress handle ~turn_id
               ~event_id:(turn_id ^ ":external-goal-mutation")
               ~mode:"active_only" ~disposition:A.Clear_active)
      | None ->
          Result.map ignore
            (account_idle_goal_progress handle
               ~event_id:(handle.thread_id ^ ":external-goal-mutation")
               ~mode:"active_only" ~disposition:A.Clear_active))

  (* inject_active_turn_steering (runtime.rs:538): every
     failure mode is a debug-logged skip. *)
  let inject_active_turn_steering handle item =
    if handle.host.live_thread_available () then
      ignore (handle.host.inject_if_running item)

  (* continue_if_idle (runtime.rs:443) *)
  let continue_if_idle handle =
    if not (tools_available handle) then (
      A.clear_active_goal handle.accounting;
      Ok ())
    else
      with_goal_state_permit handle (fun () ->
          match handle.host.has_continuation_deferral () with
          | Error _ as error -> error
          | Ok true -> Ok ()
          | Ok false ->
              if not (handle.host.live_thread_available ()) then
                Ok ()
              else
                let result =
                  match handle.host.get_goal () with
                  | Error _ as error -> error
                  | Ok None ->
                      A.clear_active_goal handle.accounting;
                      Ok ()
                  | Ok (Some goal) ->
                      if goal.Goals.status <> Goals.Active then (
                        A.clear_active_goal handle.accounting;
                        Ok ())
                      else
                        let item, _context =
                          Goal_steering.continuation_request goal
                            ~update_plan_enabled:
                              (handle.host.update_plan_enabled ())
                        in
                        (match
                           handle.host.start_goal_turn_if_idle item
                         with
                         | `Started turn_id ->
                             A.mark_goal_continuation
                               handle.accounting turn_id
                         | `Not_submitted | `Failed -> ());
                        Ok ()
                in
                (match result with
                 | Error _ -> ()
                 | Ok () ->
                     let current =
                       match A.current_turn_id handle.accounting with
                       | Some _ as id -> id
                       | None -> A.interrupted_turn_id handle.accounting
                     in
                     let goal_active =
                       match current with
                       | Some turn_id ->
                           A.current_active_goal_id_for_turn
                             handle.accounting turn_id
                           <> None
                       | None -> false
                     in
                     if not goal_active then
                       A.reset_idle_progress_baseline_and_clear_active_goal
                         handle.accounting);
                result)

  (* apply_external_goal_set (runtime.rs:195) *)
  let apply_external_goal_set handle (goal : Goals.thread_goal)
      previous_goal =
    if not (is_enabled handle) then Ok ()
    else (
      A.reset_empty_responses handle.accounting;
      let replaced =
        match previous_goal with
        | Some previous -> previous.prev_goal_id <> goal.goal_id
        | None -> false
      in
      if previous_goal = None || replaced then (
        handle.host.metrics_external_created ();
        handle.host.analytics_created goal);
      let previous_status =
        match previous_goal with
        | Some previous when not replaced -> Some previous.prev_status
        | _ -> None
      in
      handle.host.metrics_resumed_if_status_changed previous_status
        goal.status;
      handle.host.metrics_terminal_if_status_changed previous_status
        goal;
      handle.host.analytics_status_changed goal previous_status
        Goal_analytics.No_turn;
      let objective_changed =
        match previous_goal with
        | Some previous ->
            (not replaced) && previous.prev_objective <> goal.objective
        | None -> false
      in
      match goal.status with
      | Goals.Active ->
          if A.current_turn_id handle.accounting <> None then
            ignore
              (A.mark_current_turn_goal_active handle.accounting
                 goal.goal_id)
          else A.mark_idle_goal_active handle.accounting goal.goal_id;
          if objective_changed then
            inject_active_turn_steering handle
              (Goal_steering.objective_updated_steering_item goal);
          continue_if_idle handle
      | Goals.Budget_limited ->
          if A.current_turn_id handle.accounting = None then
            A.clear_active_goal handle.accounting;
          Ok ()
      | Goals.Paused | Goals.Blocked | Goals.Usage_limited
      | Goals.Complete ->
          A.clear_active_goal handle.accounting;
          Ok ())

  (* apply_external_goal_clear (runtime.rs:265) *)
  let apply_external_goal_clear handle goal =
    if not (is_enabled handle) then Ok ()
    else (
      handle.host.analytics_cleared goal;
      A.clear_active_goal handle.accounting;
      Ok ())

  (* stop_active_goal_for_turn (runtime.rs:284) *)
  let stop_active_goal_for_turn handle turn_id reason =
    if not (is_enabled handle) then Ok ()
    else
      with_goal_state_permit handle (fun () ->
          let turn_start_permit =
            if
              reason = Empty_response
              && A.interrupted_turn_id handle.accounting
                 = Some turn_id
            then Some (A.turn_start_permit handle.accounting)
            else None
          in
          let finish result =
            (match turn_start_permit with
             | Some (Ok permit) -> A.release permit
             | _ -> ());
            result
          in
          match turn_start_permit with
          | Some (Error _ as error) -> finish error
          | _ -> (
              match
                A.current_active_goal_id_for_turn handle.accounting
                  turn_id
              with
              | None -> finish (Ok ())
              | Some accounting_goal_id -> (
                  let mismatch =
                    match reason with
                    | Execution_unavailable expected ->
                        accounting_goal_id <> expected
                    | _ -> false
                  in
                  if mismatch then finish (Ok ())
                  else
                    let classified =
                      match reason with
                      | Turn_error ->
                          Some ("turn-error", Goals.Blocked, None)
                      | Usage_limit ->
                          Some
                            ("usage-limit", Goals.Usage_limited, None)
                      | Empty_response -> (
                          match
                            A.empty_response_goal handle.accounting
                              turn_id
                          with
                          | Some expected
                            when accounting_goal_id = expected ->
                              Some
                                ( "empty-response", Goals.Blocked,
                                  Some expected )
                          | _ -> None)
                      | Execution_unavailable expected ->
                          Some
                            ( "execution-unavailable", Goals.Blocked,
                              Some expected )
                    in
                    match classified with
                    | None -> finish (Ok ())
                    | Some (event_name, status, expected_goal_id) -> (
                        match
                          account_active_goal_progress handle ~turn_id
                            ~event_id:
                              (turn_id ^ ":" ^ event_name ^ "-progress")
                            ~mode:"active_only"
                            ~disposition:A.Clear_active
                        with
                        | Error _ as error -> finish error
                        | Ok _ -> (
                            match handle.host.get_goal () with
                            | Error _ as error -> finish error
                            | Ok None ->
                                A.clear_active_goal handle.accounting;
                                finish (Ok ())
                            | Ok (Some active_goal) ->
                                if
                                  (match expected_goal_id with
                                   | Some expected ->
                                       active_goal.Goals.goal_id
                                       <> expected
                                   | None -> false)
                                then finish (Ok ())
                                else
                                  let can_stop =
                                    active_goal.Goals.status
                                    = Goals.Active
                                    || (active_goal.Goals.status
                                        = Goals.Budget_limited
                                        && status = Goals.Usage_limited)
                                  in
                                  if not can_stop then (
                                    A.clear_active_goal
                                      handle.accounting;
                                    finish (Ok ()))
                                  else
                                    let previous_status =
                                      Some active_goal.Goals.status
                                    in
                                    (match
                                       handle.host.update_goal_status
                                         status
                                         active_goal.Goals.goal_id
                                     with
                                     | Error _ as error ->
                                         finish error
                                     | Ok None -> finish (Ok ())
                                     | Ok (Some goal) ->
                                         handle.host
                                           .metrics_terminal_if_status_changed
                                           previous_status goal;
                                         handle.host
                                           .analytics_status_changed
                                           goal previous_status
                                           (Goal_analytics.Turn
                                              turn_id);
                                         A.clear_active_goal
                                           handle.accounting;
                                         handle.host.emit_goal_updated
                                           ~event_id:
                                             (turn_id ^ ":"
                                              ^ event_name)
                                           ~turn_id:(Some turn_id)
                                           goal;
                                         finish (Ok ())))))))

  (* usage_limit_active_goal_for_turn (runtime.rs:278) *)
  let usage_limit_active_goal_for_turn handle turn_id =
    stop_active_goal_for_turn handle turn_id Usage_limit

  (* restore_after_resume (runtime.rs:419) *)
  let restore_after_resume handle =
    if not (is_enabled handle) then Ok ()
    else
      match handle.host.get_goal () with
      | Error _ as error -> error
      | Ok (Some goal) when goal.Goals.status = Goals.Active ->
          A.mark_idle_goal_active handle.accounting goal.Goals.goal_id;
          handle.host.metrics_resumed ();
          Ok ()
      | Ok _ ->
          A.clear_active_goal handle.accounting;
          Ok ()
end

(* ================= ext/goal: api.rs ================= *)

module Goal_service = struct
  type error = Invalid_request of string | Internal of string

  let error_to_string = function
    | Invalid_request message | Internal message -> message

  type objective_update = Keep_objective | Set_objective of string
  type budget_update = Keep_budget | Set_budget of int option

  type set_request = {
    thread_id : string;
    objective : objective_update;
    status : Goals.goal_status option;
    token_budget : budget_update;
    max_goal_token_budget : int option;
  }

  type set_outcome = {
    goal : Goal_tool.protocol_goal;
    state_goal : Goals.thread_goal;
    previous_goal : Goal_runtime.previous_snapshot option;
  }

  (* thread_goal_updated_item (api.rs:68) *)
  let thread_goal_updated_item outcome =
    (outcome.goal.Goal_tool.thread_id, None, outcome.goal)

  (* apply_runtime_effects (api.rs:76): failure is a warning. *)
  let apply_runtime_effects outcome ~runtime_for_thread ~warn =
    match runtime_for_thread outcome.goal.Goal_tool.thread_id with
    | None -> ()
    | Some runtime -> (
        match
          Goal_runtime.apply_external_goal_set runtime
            outcome.state_goal outcome.previous_goal
        with
        | Ok () -> ()
        | Error err ->
            warn
              (Printf.sprintf
                 "failed to apply external goal status runtime \
                  effects: %s"
                 err))

  (* Weak runtime registry keyed by thread id; a dead weak ref
     is pruned on lookup, unregister only removes a
     pointer-equal registration. *)
  type service = {
    mutable runtimes : (string * Goal_runtime.handle option) list;
  }

  let create () = { runtimes = [] }

  let register_runtime service runtime =
    service.runtimes <-
      (runtime.Goal_runtime.thread_id, Some runtime)
      :: List.filter
           (fun (id, _) -> id <> runtime.Goal_runtime.thread_id)
           service.runtimes

  (* unregister_runtime (api.rs:352) *)
  let unregister_runtime service runtime =
    let key = runtime.Goal_runtime.thread_id in
    match List.assoc_opt key service.runtimes with
    | Some (Some registered) when registered == runtime ->
        service.runtimes <-
          List.filter (fun (id, _) -> id <> key) service.runtimes
    | _ -> ()

  (* runtime_for_thread (api.rs:364) *)
  let runtime_for_thread service thread_id =
    match List.assoc_opt thread_id service.runtimes with
    | Some (Some runtime) -> Some runtime
    | _ ->
        service.runtimes <-
          List.filter (fun (id, _) -> id <> thread_id)
            service.runtimes;
        None

  (* restore_thread_runtime_after_resume (api.rs:98) *)
  let restore_thread_runtime_after_resume service thread_id =
    match runtime_for_thread service thread_id with
    | None ->
        Error
          (Internal
             (Printf.sprintf
                "goal runtime is unavailable for thread %s" thread_id))
    | Some runtime ->
        Result.map_error
          (fun err -> Internal err)
          (Goal_runtime.restore_after_resume runtime)

  (* flush_thread_goal_progress_for_fork (api.rs:114) *)
  let flush_thread_goal_progress_for_fork service thread_id =
    match runtime_for_thread service thread_id with
    | None -> Ok ()
    | Some runtime -> (
        match Goal_runtime.goal_state_permit runtime with
        | Error err -> Error (Internal err)
        | Ok permit ->
            let result =
              Result.map_error
                (fun err -> Internal err)
                (Goal_runtime.prepare_external_goal_mutation runtime)
            in
            Goal_accounting.release permit;
            result)

  let validate_objective value =
    if value = "" then Error "goal objective must not be empty"
    else
      let rec count i n =
        if i >= String.length value then n
        else
          count (i + 1)
            (if Char.code value.[i] land 0xC0 = 0x80 then n
             else n + 1)
      in
      if count 0 0 > 4000 then
        Error "goal objective must be at most 4000 characters"
      else Ok ()

  (* set_thread_goal (api.rs:147): validate, permit, prepare
     (warning on failure), read existing, record the user
     instruction, update-or-replace, clear pending options,
     fill the empty preview.  State-DB effects are parameters;
     error wording and ordering are upstream-verbatim. *)
  let set_thread_goal service request ~get_existing ~update_existing
      ~replace_new ~record_user_instruction ~fill_preview ~warn =
    let objective =
      match request.objective with
      | Keep_objective -> None
      | Set_objective text -> Some (String.trim text)
    in
    let token_budget =
      match request.token_budget with
      | Keep_budget -> None
      | Set_budget budget ->
          Some
            (match budget with
             | Some _ as b -> b
             | None -> request.max_goal_token_budget)
    in
    let validation =
      match objective with
      | Some text -> validate_objective text
      | None -> Ok ()
    in
    match validation with
    | Error message -> Error (Invalid_request message)
    | Ok () -> (
        let budget_validation =
          if objective <> None || token_budget <> None then
            Goals.validate_goal_budget
              ?max_goal_token_budget:request.max_goal_token_budget
              (match token_budget with
               | Some budget -> budget
               | None -> None)
          else Ok ()
        in
        match budget_validation with
        | Error message -> Error (Invalid_request message)
        | Ok () -> (
            let runtime =
              runtime_for_thread service request.thread_id
            in
            let permit =
              match runtime with
              | None -> Ok None
              | Some runtime ->
                  Result.map
                    (fun permit -> Some permit)
                    (Goal_runtime.goal_state_permit runtime)
            in
            match permit with
            | Error err -> Error (Internal err)
            | Ok permit ->
                let finish result =
                  (match permit with
                   | Some permit -> Goal_accounting.release permit
                   | None -> ());
                  result
                in
                (match runtime with
                 | Some runtime -> (
                     match
                       Goal_runtime.prepare_external_goal_mutation
                         runtime
                     with
                     | Ok () -> ()
                     | Error err ->
                         warn
                           (Printf.sprintf
                              "failed to prepare external goal \
                               mutation: %s"
                              err))
                 | None -> ());
                match get_existing () with
                | Error err ->
                    finish
                      (Error
                         (Internal
                            (Printf.sprintf
                               "failed to read thread goal: %s" err)))
                | Ok existing ->
                    if objective = None && existing = None then
                      finish
                        (Error
                           (Invalid_request
                              (Printf.sprintf
                                 "cannot update goal for thread %s: \
                                  no goal exists"
                                 request.thread_id)))
                    else
                      match record_user_instruction () with
                      | Error _ as error -> finish error
                      | Ok () ->
                          let no_goal =
                            Error
                              (Invalid_request
                                 (Printf.sprintf
                                    "cannot update goal for thread \
                                     %s: no goal exists"
                                    request.thread_id))
                          in
                          let update existing_goal objective =
                            let previous =
                              Goal_runtime.previous_of_goal
                                existing_goal
                            in
                            match
                              update_existing ~objective
                                ~status:request.status ~token_budget
                                ~expected_goal_id:
                                  existing_goal.Goals.goal_id
                            with
                            | Error err ->
                                Error
                                  (Internal
                                     (Printf.sprintf
                                        "failed to update thread \
                                         goal: %s"
                                        err))
                            | Ok None -> no_goal
                            | Ok (Some goal) ->
                                Ok (goal, Some previous)
                          in
                          let written =
                            match (objective, existing) with
                            | Some text, Some existing_goal ->
                                update existing_goal (Some text)
                            | Some text, None ->
                                let status =
                                  match request.status with
                                  | Some status -> status
                                  | None -> Goals.Active
                                in
                                let budget =
                                  match token_budget with
                                  | Some (Some _ as b) -> b
                                  | _ ->
                                      request.max_goal_token_budget
                                in
                                (match
                                   replace_new ~objective:text
                                     ~status ~token_budget:budget
                                 with
                                 | Error err ->
                                     Error
                                       (Internal
                                          (Printf.sprintf
                                             "failed to replace \
                                              thread goal: %s"
                                             err))
                                 | Ok goal -> Ok (goal, None))
                            | None, Some existing_goal ->
                                update existing_goal None
                            | None, None -> no_goal
                          in
                          (match written with
                           | Error _ as error -> finish error
                           | Ok (goal, previous_goal) ->
                               (match runtime with
                                | Some runtime ->
                                    Goal_runtime
                                    .clear_pending_turn_start_options
                                      runtime
                                | None -> ());
                               if objective <> None then
                                 fill_preview goal;
                               finish
                                 (Ok
                                    { goal =
                                        Goal_tool
                                        .protocol_goal_from_state goal;
                                      state_goal = goal;
                                      previous_goal }))))
end

(* ================= ext/goal: extension.rs ================= *)

module Goal_extension = struct
  type config = {
    enabled : bool;
    deferred : bool;
    max_goal_token_budget : int option;
  }

  (* Host capabilities bundle (extension.rs:83): analytics
     client, event sink and metrics client are wrapped into
     the goal analytics/emitter/metrics holders; the thread
     manager stays weak (None = dropped). *)
  type ('analytics, 'sink, 'metrics, 'manager) extension = {
    state_dbs : string;
    analytics : 'analytics;
    event_emitter : 'sink;
    metrics : 'metrics option;
    thread_manager : 'manager option;
    goal_service : Goal_service.service;
    goal_config : config;
  }

  let new_with_host_capabilities ~state_dbs ~analytics_events_client
      ~event_sink ~metrics_client ~thread_manager ~goal_service
      ~goal_config =
    { state_dbs; analytics = analytics_events_client;
      event_emitter = event_sink; metrics = metrics_client;
      thread_manager; goal_service; goal_config }

  (* install_with_backend (extension.rs:637): registers the
     extension as thread-lifecycle, config, turn-lifecycle,
     token-usage, tool-lifecycle and tool contributor, in
     that order, sharing one extension instance. *)
  let install_with_backend ~registry_event_sink ~register
      ~state_dbs ~analytics_events_client ~metrics_client
      ~thread_manager ~goal_service ~goal_config =
    let extension =
      new_with_host_capabilities ~state_dbs
        ~analytics_events_client ~event_sink:(registry_event_sink ())
        ~metrics_client ~thread_manager ~goal_service ~goal_config
    in
    List.iter
      (fun contributor -> register contributor extension)
      [ "thread_lifecycle"; "config"; "turn_lifecycle";
        "token_usage"; "tool_lifecycle"; "tool" ];
    extension
end

let deepened_occurrences = 25
