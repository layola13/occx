(* Completeness deepening round 15 (2026-12-25, tools
   line): test-layer semantic 1:1 bodies for
   code-mode-runtime (158 occurrences).
   Round 14 left 1,978 absent; this round bodies the two smallest remaining crates (shell-command 205 + code-mode-runtime 158).
   Each upstream test/helper fn is a real binding
   returning its scenario: source, test/async/
   should_panic flags, subject calls in first-use
   order (capped at 20) and the ordered assertion
   steps with upstream argument text verbatim
   (whitespace outside string literals collapsed;
   assert_* helper calls are Assert steps).
   Host effects stay with the caller via [run]'s check
   callback. *)
type assertion_kind =
  | Assert | Assert_eq | Assert_ne | Assert_matches
  | Assert_snapshot | Expect | Panic
type scenario = {
  name : string; source : string; is_test : bool;
  is_async : bool; should_panic : bool;
  calls : string list;
  steps : (assertion_kind * string) list; }
let bodied_occurrences = 158
let run ~check scenario =
  List.for_all (fun (kind, expr) -> check kind expr)
    scenario.steps
let count_kind kind scenario =
  List.length
    (List.filter (fun (k, _) -> k = kind) scenario.steps)

module CodeModeRuntimeSrcCellActorCallbacksTests = struct
  let tool_callback_panic_rejects_the_js_promise_and_reports_failure () : scenario =
    { name = "tool_callback_panic_rejects_the_js_promise_and_reports_failure";
      source = "code-mode-runtime/src/cell_actor/callbacks_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new"; "channel"; "unbounded_channel"; "spawn_tool"; "to_string";
        "send"; "join_next"; "expect"; "recv_timeout"; "from_secs"; "recv" ];
      steps = [ (Expect, "tool callback task"); (Expect, "tool callback wrapper");
        (Expect, "tool error command");
        (Panic, "\"expected a tool error command\"");
        (Assert_eq, "id, \"tool-1\"");
        (Assert_eq, "error_text, \"code mode tool task panicked\"");
        (Assert_eq, "failure_rx.recv().await, Some(error_text)") ] }
  let notification_callback_panic_reports_failure () : scenario =
    { name = "notification_callback_panic_reports_failure";
      source = "code-mode-runtime/src/cell_actor/callbacks_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new"; "unbounded_channel"; "spawn_notification"; "to_string"; "send";
        "join_next"; "expect"; "recv" ];
      steps = [ (Expect, "notification callback task");
        (Expect, "notification callback wrapper");
        (Expect, "notification failure");
        (Assert_eq, "failure_reason, \"code mode notification task panicked\"") ] }
  let callback_wrapper_join_error_reports_failure () : scenario =
    { name = "callback_wrapper_join_error_reports_failure";
      source = "code-mode-runtime/src/cell_actor/callbacks_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "spawn"; "unbounded_channel"; "new"; "send"; "report_task_result";
        "recv"; "expect"; "contains" ];
      steps = [ (Panic, "\"callback wrapper panic probe\"");
        (Expect, "wrapper failure");
        (Assert, "failure_reason.contains(\"code mode tool task failed\")") ] }
end
module CodeModeRuntimeSrcCellActorTests = struct
  let spawn_cell_actor_harness () : scenario =
    { name = "spawn_cell_actor_harness";
      source = "code-mode-runtime/src/cell_actor/tests.rs";
      is_test = false; is_async = false;
      should_panic = false;
      calls = [ "spawn_cell_actor_harness_with_host"; "new"; "default" ];
      steps = [] }
  let spawn_cell_actor_harness_with_host () : scenario =
    { name = "spawn_cell_actor_harness_with_host";
      source = "code-mode-runtime/src/cell_actor/tests.rs";
      is_test = false; is_async = false;
      should_panic = false;
      calls = [ "spawn_cell_actor_harness_with_host_and_failure_handler" ];
      steps = [] }
  let spawn_cell_actor_harness_with_host_and_failure_handler () : scenario =
    { name = "spawn_cell_actor_harness_with_host_and_failure_handler";
      source = "code-mode-runtime/src/cell_actor/tests.rs";
      is_test = false; is_async = false;
      should_panic = false;
      calls = [ "runtime_event_channel"; "new"; "unbounded_channel"; "channel";
        "spawn_runtime"; "to_string"; "default"; "unwrap"; "clone"; "spawn";
        "run_cell"; "with_yield_signal" ];
      steps = [] }
  let termination_drains_a_send_already_blocked_by_backpressure () : scenario =
    { name = "termination_drains_a_send_already_blocked_by_backpressure";
      source = "code-mode-runtime/src/cell_actor/tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "spawn_cell_actor_harness_with_host_and_failure_handler"; "from_secs";
        "new"; "default"; "max_capacity"; "try_send"; "to_string"; "unwrap";
        "send"; "as_mut"; "is_pending"; "terminate"; "timeout"; "expect";
        "drop"; "push" ];
      steps = [ (Panic, "\"server runtime must use a bounded sender\"");
        (Assert, "futures::poll!(send.as_mut()).is_pending()");
        (Expect, "termination must release the registered sender");
        (Expect, "actor must drain the blocked item");
        (Expect, "termination must finish after draining");
        (Expect, "termination event");
        (Assert_eq, "event, CellEvent::Terminated { content_items: expected, }");
        (Assert_eq, "harness.initial_event_rx.await.unwrap(), Ok(event)");
        (Expect, "actor must close") ] }
  let unexpected_runtime_thread_exit_is_reported_to_the_session_owner () : scenario =
    { name = "unexpected_runtime_thread_exit_is_reported_to_the_session_owner";
      source = "code-mode-runtime/src/cell_actor/tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "unbounded_channel";
        "spawn_cell_actor_harness_with_host_and_failure_handler"; "from_secs";
        "new"; "default"; "send"; "drop"; "timeout"; "recv"; "expect"; "is_ok" ];
      steps = [ (Assert_eq, "tokio::time::timeout(Duration::from_secs(1), failure_rx.recv()) .await .expect(\"runtime failure timeout\") .expect(\"runtime failure\"), \"code-mode V8 runtime thread ended unexpectedly\"");
        (Expect, "runtime failure timeout"); (Expect, "runtime failure");
        (Assert, "harness .initial_event_rx .await .expect(\"initial event\") .is_ok()");
        (Expect, "initial event"); (Expect, "cell task") ] }
  let termination_during_completion_commit_preserves_output_and_discards_losing_error () : scenario =
    { name = "termination_during_completion_commit_preserves_output_and_discards_losing_error";
      source = "code-mode-runtime/src/cell_actor/tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new"; "clone"; "default";
        "spawn_cell_actor_harness_with_host_and_failure_handler"; "from_secs";
        "spawn_blocking"; "blocking_send"; "to_string"; "expect"; "repeat";
        "timeout"; "cancelled"; "terminate"; "cancel"; "push" ];
      steps = [ (Expect, "output"); (Expect, "completion");
        (Expect, "runtime producer"); (Expect, "commit reached");
        (Assert_eq, "termination.await, expected, \"{mode:?}\"");
        (Assert_eq, "harness.initial_event_rx.await.expect(\"observer\"), expected");
        (Expect, "observer"); (Expect, "cell task") ] }
  let runtime_thread_panic_remains_a_cell_error_without_owner_supervision () : scenario =
    { name = "runtime_thread_panic_remains_a_cell_error_without_owner_supervision";
      source = "code-mode-runtime/src/cell_actor/tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "spawn_cell_actor_harness"; "from_secs"; "blocking_send"; "expect";
        "drop"; "new"; "to_string" ];
      steps = [ (Expect, "runtime panic event");
        (Assert_eq, "harness.initial_event_rx.await.expect(\"initial event\"), Ok(CellEvent::Completed { content_items: OutputCollector::Client(Vec::new()), result_buffered_for: Duration::ZERO, error_text: Some(\"exec runtime ended unexpectedly\".to_string()), })");
        (Expect, "initial event"); (Expect, "cell task") ] }
  let wait_for_notification () : scenario =
    { name = "wait_for_notification";
      source = "code-mode-runtime/src/cell_actor/tests.rs";
      is_test = false; is_async = true;
      should_panic = false;
      calls = [ "timeout"; "from_secs"; "load"; "yield_now"; "expect" ];
      steps = [ (Expect, "notification barrier timed out") ] }
  let yield_timer_preempts_buffered_runtime_output () : scenario =
    { name = "yield_timer_preempts_buffered_runtime_output";
      source = "code-mode-runtime/src/cell_actor/tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "spawn_cell_actor_harness"; "blocking_send"; "unwrap"; "to_string";
        "new"; "terminate"; "drop" ];
      steps = [ (Assert_eq, "harness.initial_event_rx.await.unwrap(), Ok(CellEvent::Yielded { content_items: OutputCollector::Client(Vec::new()), })");
        (Assert_eq, "termination.await, Ok(CellEvent::Terminated { content_items: OutputCollector::Client(vec![OutputItem::InputText { text: \"queued output\".to_string(), }]), })") ] }
  let queued_termination_preempts_unobserved_runtime_completion () : scenario =
    { name = "queued_termination_preempts_unobserved_runtime_completion";
      source = "code-mode-runtime/src/cell_actor/tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "spawn_cell_actor_harness"; "blocking_send"; "unwrap"; "to_string";
        "new"; "cancel"; "terminate"; "clone" ];
      steps = [ (Assert_eq, "termination.await, terminated.clone()");
        (Assert_eq, "harness.initial_event_rx.await.unwrap(), terminated") ] }
  let observation_dropped_before_dequeue_does_not_consume_output () : scenario =
    { name = "observation_dropped_before_dequeue_does_not_consume_output";
      source = "code-mode-runtime/src/cell_actor/tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new"; "default"; "spawn_cell_actor_harness_with_host"; "from_secs";
        "clone"; "blocking_send"; "unwrap"; "is_ok"; "drop"; "observe";
        "to_string"; "wait_for_notification"; "terminate" ];
      steps = [ (Assert, "harness.initial_event_rx.await.unwrap().is_ok()");
        (Assert_eq, "harness .handle .observe(ObserveMode::YieldAfter(Duration::ZERO)) .await, Ok(CellEvent::Yielded { content_items: OutputCollector::Client(vec![OutputItem::InputText { text: \"survives pre-dequeue cancellation\".to_string(), }]), })");
        (Assert_eq, "termination.await, Ok(CellEvent::Terminated { content_items: OutputCollector::Client(Vec::new()), })") ] }
  let dropped_yield_observer_preserves_output_for_the_next_observation () : scenario =
    { name = "dropped_yield_observer_preserves_output_for_the_next_observation";
      source = "code-mode-runtime/src/cell_actor/tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new"; "default"; "spawn_cell_actor_harness_with_host"; "from_secs";
        "clone"; "blocking_send"; "unwrap"; "is_ok"; "observe"; "drop";
        "to_string"; "wait_for_notification"; "terminate" ];
      steps = [ (Assert, "harness.initial_event_rx.await.unwrap().is_ok()");
        (Assert_eq, "harness .handle .observe(ObserveMode::YieldAfter(Duration::ZERO)) .await, Err(CellError::Busy)");
        (Assert_eq, "harness .handle .observe(ObserveMode::YieldAfter(Duration::ZERO)) .await, Ok(CellEvent::Yielded { content_items: OutputCollector::Client(vec![OutputItem::InputText { text: \"survives active cancellation\".to_string(), }]), })");
        (Assert_eq, "termination.await, Ok(CellEvent::Terminated { content_items: OutputCollector::Client(Vec::new()), })") ] }
  let dropped_pending_observer_preserves_the_frontier_for_the_next_observation () : scenario =
    { name = "dropped_pending_observer_preserves_the_frontier_for_the_next_observation";
      source = "code-mode-runtime/src/cell_actor/tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new"; "default"; "spawn_cell_actor_harness_with_host"; "from_secs";
        "clone"; "blocking_send"; "unwrap"; "is_ok"; "observe"; "drop";
        "to_owned"; "to_string"; "wait_for_notification"; "try_recv";
        "terminate" ];
      steps = [ (Assert, "harness.initial_event_rx.await.unwrap().is_ok()");
        (Assert_eq, "harness.handle.observe(ObserveMode::PendingFrontier).await, Err(CellError::Busy)");
        (Assert_eq, "harness.handle.observe(ObserveMode::PendingFrontier).await, Ok(CellEvent::Pending { content_items: OutputCollector::Client(vec![item]), pending_tool_call_ids: vec![\"tool-1\".to_string()], })");
        (Assert, "matches!( harness.runtime_control_rx.try_recv(), Err(std_mpsc::TryRecvError::Empty) )");
        (Assert_eq, "termination.await, Ok(CellEvent::Terminated { content_items: OutputCollector::Client(Vec::new()), })") ] }
  let only_the_first_termination_claims_a_buffered_completion () : scenario =
    { name = "only_the_first_termination_claims_a_buffered_completion";
      source = "code-mode-runtime/src/cell_actor/tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new"; "commit_completion"; "clone"; "deliver_completion";
        "request_termination"; "finish_termination" ];
      steps = [ (Assert_eq, "cell_state.commit_completion(|| completion.clone(), || {}), CompletionCommit::Committed");
        (Assert, "matches!( cell_state.deliver_completion(/*response_tx*/ None), CompletionDelivery::Buffered )");
        (Assert_eq, "cell_state.request_termination().await, Err(CellError::AlreadyTerminating)");
        (Assert_eq, "first_termination.await, Ok(completion.clone())");
        (Assert_eq, "cell_state.finish_termination(CellEvent::Terminated { content_items: OutputCollector::Client(Vec::new()), }), Some(completion)") ] }
  let termination_claim_prevents_stored_value_commit () : scenario =
    { name = "termination_claim_prevents_stored_value_commit";
      source = "code-mode-runtime/src/cell_actor/tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new"; "request_termination"; "commit_completion";
        "finish_termination"; "clone" ];
      steps = [ (Assert_eq, "cell_state.commit_completion( || panic!(\"terminated cell must not construct completion output\"), || commit_ran = true ), CompletionCommit::Rejected");
        (Panic, "\"terminated cell must not construct completion output\"");
        (Assert, "!commit_ran");
        (Assert_eq, "cell_state.finish_termination(terminated.clone()), Some(terminated.clone())");
        (Assert_eq, "termination.await, Ok(terminated)") ] }
  let failed_completion_delivery_rebuffers_the_event () : scenario =
    { name = "failed_completion_delivery_rebuffers_the_event";
      source = "code-mode-runtime/src/cell_actor/tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new"; "to_string"; "commit_completion"; "completion"; "channel";
        "drop"; "deliver_completion"; "accepting_observations"; "from_secs";
        "advance"; "route_observation"; "try_recv" ];
      steps = [ (Assert_eq, "cell_state.commit_completion(|| completion(Duration::ZERO), || {}), CompletionCommit::Committed");
        (Assert, "matches!( cell_state.deliver_completion(Some(response_tx)), CompletionDelivery::Buffered )");
        (Assert, "cell_state.accepting_observations()");
        (Assert, "matches!( cell_state.route_observation(response_tx), ObservationDelivery::Buffered )");
        (Assert, "matches!( cell_state.route_observation(response_tx), ObservationDelivery::Delivered )");
        (Assert_eq, "response_rx.try_recv(), Ok(Ok(completion(2 * interval)))") ] }
  let a_failed_yield_restores_image_allocation_and_omission_order () : scenario =
    { name = "a_failed_yield_restores_image_allocation_and_omission_order";
      source = "code-mode-runtime/src/cell_actor/tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "new"; "repeat"; "as_ptr"; "push"; "to_string"; "channel"; "drop";
        "send_yield"; "try_recv"; "unwrap"; "render_output";
        "into_collected_output"; "as_slice"; "contains"; "take" ];
      steps = [ (Panic, "\"expected a yield\"");
        (Panic, "\"expected image, omission notice, and subsequent text\"");
        (Assert_eq, "image_url.as_ptr(), pointer");
        (Assert, "notice.contains(\"1 images\"), \"{notice}\"");
        (Assert_eq, "text, \"after\"");
        (Assert_eq, "output.take(), OutputCollector::new(CodeModeOutputTruncation::Server)") ] }
end
module CodeModeRuntimeSrcOutputOutputCollectionTests = struct
  let retained_capacity () : scenario =
    { name = "retained_capacity";
      source = "code-mode-runtime/src/output/output_collection_tests.rs";
      is_test = false; is_async = false;
      should_panic = false;
      calls = [ "capacity"; "iter"; "map"; "sum"; "chain" ];
      steps = [] }
  let all_32k_empty_writes_fit_before_the_item_limit_creates_a_gap () : scenario =
    { name = "all_32k_empty_writes_fit_before_the_item_limit_creates_a_gap";
      source = "code-mode-runtime/src/output/output_collection_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "collect"; "map"; "text"; "clone"; "into_collected_output"; "into";
        "push"; "len"; "last"; "as_slice" ];
      steps = [ (Assert, "output.clone().into_collected_output() == vec![text(\"\"); 32_768].into()");
        (Assert_eq, "snapshot.items.len(), 32_767");
        (Assert_eq, "snapshot.items.last(), Some(&text(\"last\"))");
        (Panic, "\"expected one item-limit gap\"");
        (Assert_eq, "gap.boundary.item_index, 16_384");
        (Assert_eq, "gap.omitted.text_items, 2") ] }
  let item_pressure_keeps_a_split_head_items_suffix () : scenario =
    { name = "item_pressure_keeps_a_split_head_items_suffix";
      source = "code-mode-runtime/src/output/output_collection_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "repeat"; "text"; "collect"; "push"; "clone"; "into_collected_output";
        "first"; "len" ];
      steps = [ (Assert, "output.clone().into_collected_output().items.first() == Some(&retained)");
        (Assert, "snapshot.items.first() == Some(&retained)");
        (Assert_eq, "snapshot.items.len(), MAX_OUTPUT_ITEMS - 1");
        (Assert_eq, "snapshot.gaps.len(), 2");
        (Assert_eq, "snapshot.gaps[1].boundary.item_index, 1");
        (Assert_eq, "snapshot.gaps[1].omitted.text_items, 2") ] }
  let fitting_items_release_spare_capacity () : scenario =
    { name = "fitting_items_release_spare_capacity";
      source = "code-mode-runtime/src/output/output_collection_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "text"; "image"; "into"; "audio"; "collect"; "iter"; "cloned"; "map";
        "reserve"; "retained_capacity"; "into_collected_output"; "to_vec" ];
      steps = [ (Assert, "retained_capacity(&output) <= MAX_OUTPUT_BYTES");
        (Assert_eq, "output.into_collected_output(), items.to_vec().into()") ] }
  let rolling_unicode_suffix_survives_tiny_writes_without_unbounded_backing () : scenario =
    { name = "rolling_unicode_suffix_survives_tiny_writes_without_unbounded_backing";
      source = "code-mode-runtime/src/output/output_collection_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "repeat"; "collect"; "text"; "push"; "front"; "back"; "unwrap";
        "as_ptr"; "get_or_insert"; "retained_capacity"; "floor_char_boundary";
        "ceil_char_boundary"; "len"; "into_collected_output"; "concat";
        "as_slice" ];
      steps = [ (Panic, "\"expected truncated output\"");
        (Panic, "\"expected a partial suffix\"");
        (Assert_eq, "*last_block.get_or_insert(ptr), ptr");
        (Assert, "retained_capacity(&output) < MAX_OUTPUT_BYTES + TEXT_BLOCK_BYTES");
        (Assert_eq, "snapshot.items.len(), 10_002");
        (Assert, "snapshot.items[0] == text(&[&original[..head], &original[tail..]].concat())");
        (Panic, "\"expected one split\"");
        (Assert_eq, "gap.boundary, OutputBoundary { item_index: 0, text_offset: head }");
        (Assert_eq, "gap.omitted.text_bytes, (tail - head) as u64") ] }
  let byte_pressure_reclaims_space_borrowed_by_the_first_item () : scenario =
    { name = "byte_pressure_reclaims_space_borrowed_by_the_first_item";
      source = "code-mode-runtime/src/output/output_collection_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "text"; "repeat"; "collect"; "clone"; "push"; "into_collected_output";
        "last"; "as_slice" ];
      steps = [ (Assert, "output.clone().into_collected_output().items[0] == first");
        (Assert_eq, "snapshot.items.last(), Some(&suffix)");
        (Panic, "\"expected one middle gap\"");
        (Assert, "snapshot.items[0] == text(&\"a\".repeat(half))");
        (Assert_eq, "gap.boundary.item_index, 1");
        (Assert_eq, "gap.omitted.text_bytes, 8") ] }
  let image_admission_uses_remaining_bytes_and_reclaims_them_on_eviction () : scenario =
    { name = "image_admission_uses_remaining_bytes_and_reclaims_them_on_eviction";
      source = "code-mode-runtime/src/output/output_collection_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "collect"; "map"; "text"; "image"; "repeat"; "into"; "clone"; "push";
        "into_collected_output"; "ends_with"; "as_slice"; "last" ];
      steps = [ (Assert, "snapshot.items.ends_with(&[first, last])");
        (Panic, "\"expected one rejected image\"");
        (Assert_eq, "gap.boundary.item_index, half + 1");
        (Assert_eq, "gap.omitted.image_items, 1");
        (Assert, "output.into_collected_output().items.last() == Some(&full)") ] }
  let image_admission_reuses_space_freed_by_the_same_write () : scenario =
    { name = "image_admission_reuses_space_freed_by_the_same_write";
      source = "code-mode-runtime/src/output/output_collection_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "collect"; "map"; "text"; "push"; "image"; "repeat"; "into"; "clone";
        "into_collected_output"; "last"; "len" ];
      steps = [ (Assert_eq, "snapshot.items.last(), Some(&replacement)");
        (Assert_eq, "snapshot.gaps.len(), 1");
        (Assert_eq, "snapshot.gaps[0].omitted.image_items, 1") ] }
  let one_extra_text_byte_keeps_a_large_image_in_either_order () : scenario =
    { name = "one_extra_text_byte_keeps_a_large_image_in_either_order";
      source = "code-mode-runtime/src/output/output_collection_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "repeat"; "text"; "concat"; "image"; "insert"; "clone"; "push";
        "collect"; "into_collected_output"; "as_slice" ];
      steps = [ (Assert, "snapshot.items == expected");
        (Panic, "\"expected one omitted byte\"");
        (Assert_eq, "gap.boundary, OutputBoundary { item_index: 1 - image_index, text_offset: MAX_OUTPUT_BYTES / 2 }");
        (Assert_eq, "gap.omitted.text_bytes, 1") ] }
  let output_item_types_have_independent_byte_allowances () : scenario =
    { name = "output_item_types_have_independent_byte_allowances";
      source = "code-mode-runtime/src/output/output_collection_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "text"; "repeat"; "image"; "audio"; "into"; "collect"; "clone";
        "into_collected_output" ];
      steps = [ (Assert_eq, "collect(items.clone()).into_collected_output(), items.into()") ] }
  let failed_delivery_keeps_the_observation_until_success () : scenario =
    { name = "failed_delivery_keeps_the_observation_until_success";
      source = "code-mode-runtime/src/output/output_collection_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "repeat"; "as_ptr"; "new"; "push"; "image"; "try_deliver";
        "into_collected_output"; "as_slice"; "clone"; "text"; "first"; "len";
        "default" ];
      steps = [ (Assert, "!output.try_deliver(Err)");
        (Assert, "output.try_deliver(|snapshot| { let snapshot = snapshot.into_collected_output(); let [OutputItem::InputImage { image_url, .. }] = snapshot.items.as_slice() else { panic!(\"expected the original image\") }; assert_eq!(image_url.as_ptr(), ptr); Ok(()) })");
        (Panic, "\"expected the original image\"");
        (Assert_eq, "image_url.as_ptr(), ptr");
        (Assert, "expected.items.first() == Some(&full)");
        (Assert_eq, "expected.gaps.len(), 1");
        (Assert, "!output.try_deliver(Err)");
        (Assert, "output.try_deliver(|snapshot| { assert!(snapshot.into_collected_output() == expected); Ok(()) })");
        (Assert, "snapshot.into_collected_output() == expected");
        (Assert_eq, "output.into_collected_output(), CollectedOutput::default()") ] }
  let repeated_eviction_keeps_recent_writes_and_gaps_on_each_side_of_an_image () : scenario =
    { name = "repeated_eviction_keeps_recent_writes_and_gaps_on_each_side_of_an_image";
      source = "code-mode-runtime/src/output/output_collection_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "repeat"; "image"; "collect"; "text"; "clone"; "push";
        "into_collected_output"; "len"; "starts_with"; "iter"; "all";
        "as_slice" ];
      steps = [ (Assert_eq, "snapshot.items.len(), 2 + recent");
        (Assert, "snapshot.items.starts_with(&[text(&half), image])");
        (Assert, "snapshot.items[2..] .iter() .all(|item| matches!(item, OutputItem::InputText { text } if text == &chunk))");
        (Panic, "\"expected gaps around the image\"");
        (Assert_eq, "(before.boundary.item_index, after.boundary.item_index), (1, 2)");
        (Assert_eq, "before.omitted.text_bytes, 1");
        (Assert_eq, "after.omitted.text_bytes, (writes * chunk.len()) as u64");
        (Assert_eq, "after.omitted.text_items, (1 + writes - recent) as u64") ] }
  let terminal_error_matches_ordinary_text_across_loss_boundaries () : scenario =
    { name = "terminal_error_matches_ordinary_text_across_loss_boundaries";
      source = "code-mode-runtime/src/output/output_collection_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "repeat"; "len"; "text"; "new"; "clone"; "image"; "into"; "default";
        "push"; "push_error"; "retained_capacity"; "into_collected_output" ];
      steps = [ (Assert, "retained_capacity(&terminal) < MAX_OUTPUT_BYTES + TEXT_BLOCK_BYTES");
        (Assert_eq, "actual.gaps.len(), gap_count");
        (Assert, "actual == ordinary.into_collected_output()") ] }
end
module CodeModeRuntimeSrcOutputOutputRenderTests = struct
  let missing_budget_uses_the_protocol_default () : scenario =
    { name = "missing_budget_uses_the_protocol_default";
      source = "code-mode-runtime/src/output/output_render_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "text"; "repeat"; "render_output"; "clone"; "into"; "len" ];
      steps = [ (Assert_eq, "rendered.len(), count");
        (Assert_eq, "rendered, render_output(items.into(), Some(limit))") ] }
  let typed_media_round_trips_with_the_audio_estimate () : scenario =
    { name = "typed_media_round_trips_with_the_audio_estimate";
      source = "code-mode-runtime/src/output/output_render_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "map"; "to_owned"; "into"; "clone"; "push"; "render_output"; "text" ];
      steps = [ (Assert_eq, "render_output(items.clone().into(), Some(1)), items");
        (Assert_eq, "render_output(items.into(), Some(0)), images") ] }
  let prior_image_or_audio_loss_forces_mixed_formatting_without_surviving_media () : scenario =
    { name = "prior_image_or_audio_loss_forces_mixed_formatting_without_surviving_media";
      source = "code-mode-runtime/src/output/output_render_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "text"; "render_output" ];
      steps = [ (Assert_eq, "render_output(collected, Some(1)), [text(\"1234\"), notice, text(\"[omitted 1 text items ...]\")]") ] }
  let alternating_lost_audio_and_empty_text_yield_one_notice_at_zero_budget () : scenario =
    { name = "alternating_lost_audio_and_empty_text_yield_one_notice_at_zero_budget";
      source = "code-mode-runtime/src/output/output_render_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "text"; "map"; "default"; "collect"; "render_output" ];
      steps = [ (Assert_eq, "render_output(collected, Some(0)), [text( \"[Code Mode session output limit reached: omitted 0 text bytes; discarded 0 text segments, 0 images, 16384 audio items]\" )]") ] }
  let scattered_loss_is_summarized_once_without_joining_text_across_a_gap () : scenario =
    { name = "scattered_loss_is_summarized_once_without_joining_text_across_a_gap";
      source = "code-mode-runtime/src/output/output_render_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "map"; "collect"; "len"; "clone"; "push"; "text"; "render_output";
        "default"; "extend" ];
      steps = [ (Assert_eq, "render_output(collected.clone(), Some(0)), expected");
        (Assert_eq, "render_output(collected, Some(16)), expected") ] }
  let text_only_split_keeps_the_loss_notice_inside_the_rendered_text () : scenario =
    { name = "text_only_split_keeps_the_loss_notice_inside_the_rendered_text";
      source = "code-mode-runtime/src/output/output_render_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "default"; "repeat"; "push"; "text"; "render_output";
        "into_collected_output"; "as_slice"; "starts_with"; "contains" ];
      steps = [ (Panic, "\"expected a split\"");
        (Assert, "prefix.starts_with(\"Warning: truncated output\") && prefix.contains('🦀') && !prefix.contains('🎻')");
        (Assert_eq, "*notice, text( \"[Code Mode session output limit reached: omitted 4 text bytes; discarded 0 text segments, 0 images, 0 audio items]\" )");
        (Assert_eq, "*suffix, text(\"🎻\")") ] }
  let loss_notices_remain_in_source_order_across_budgets_and_unrelated_text () : scenario =
    { name = "loss_notices_remain_in_source_order_across_budgets_and_unrelated_text";
      source = "code-mode-runtime/src/output/output_render_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "repeat"; "to_owned"; "text"; "default"; "push"; "clone";
        "into_collected_output"; "iter"; "map"; "collect"; "len";
        "render_output"; "as_slice"; "starts_with"; "contains"; "ends_with";
        "from" ];
      steps = [ (Assert_eq, "positions, [(0, 0), (0, before.len()), (1, 0)]");
        (Assert_eq, "&rendered[..2], &[ text(&format!( \"[Code Mode session output limit reached: omitted {lost} text bytes; discarded 0 text segments, 1 images, 1 audio items]\" )), image.clone() ]");
        (Assert_eq, "&rendered[0], &audio_notice");
        (Assert_eq, "&rendered[2..4], &[ text(&format!( \"[Code Mode session output limit reached: omitted {lost} text bytes; discarded 0 text segments, 1 images, 0 audio items]\" )), image.clone() ]");
        (Panic, "\"expected three notices around split text, neighbor={neighbor:?}, budget={budget}\"");
        (Assert_eq, "(first, between, last, preserved), (&audio_notice, &split_notice, &image_notice, &image)");
        (Assert, "left.starts_with('🦀') && !left.contains('🎻')");
        (Assert, "right.ends_with('🎻') && !right.contains('🦀')");
        (Assert_eq, "tail.len(), usize::from(neighbor == Some(\"x\"))") ] }
end
module CodeModeRuntimeSrcRuntimeCallbacksTests = struct
  let mark_exit_requested () : scenario =
    { name = "mark_exit_requested";
      source = "code-mode-runtime/src/runtime/callbacks_tests.rs";
      is_test = false; is_async = false;
      should_panic = false;
      calls = [ "expect"; "set"; "get" ];
      steps = [ (Expect, "runtime state") ] }
  let host_callbacks_admit_no_new_effects_after_exit_is_requested () : scenario =
    { name = "host_callbacks_admit_no_new_effects_after_exit_is_requested";
      source = "code-mode-runtime/src/runtime/callbacks_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "ensure_v8_initialized"; "expect"; "new"; "default";
        "unbounded_channel"; "channel"; "plain"; "install_globals";
        "set_slot"; "into"; "from"; "to_string"; "global"; "set"; "init";
        "compile"; "and_then"; "run"; "is_some"; "exception" ];
      steps = [ (Expect, "initialize V8"); (Expect, "install globals");
        (Expect, "exit marker"); (Expect, "marker name");
        (Expect, "test program");
        (Assert, "result.is_some(), \"{label}: {:?}\", tc.exception().map(|e| e.to_rust_string_lossy(&tc))");
        (Assert, "matches!(event_rx.try_recv(), Ok(RuntimeEvent::ContentItem( OutputItem::InputText { text } )) if text == \"before\"), \"{label}: pre-exit output\"");
        (Assert, "matches!(event_rx.try_recv(), Ok(RuntimeEvent::Notify { text, .. }) if text == \"before\"), \"{label}: pre-exit notification\"");
        (Assert, "matches!(event_rx.try_recv(), Ok(RuntimeEvent::ToolCall { id, input, .. }) if id == \"tool-1\" && input == Some(json!(\"before\"))), \"{label}: pre-exit tool\"");
        (Assert, "matches!(event_rx.try_recv(), Err(mpsc::error::TryRecvError::Empty)), \"{label}: emitted an effect after exit\"");
        (Expect, "runtime state");
        (Assert_eq, "state.stored_value_writes, HashMap::from([(\"phase\".to_string(), Arc::new(json!(\"before\")))]), \"{label}: stored writes\"");
        (Assert_eq, "state.stored_values, state.stored_value_writes, \"{label}: cell storage\"");
        (Assert_eq, "state.next_tool_call_id, 2, \"{label}: allocated tool ID\"");
        (Assert_eq, "state.next_timeout_id, 2, \"{label}: allocated timeout ID\"");
        (Assert, "state.pending_tool_calls.contains_key(\"tool-1\"), \"{label}: lost prior tool\"");
        (Assert, "state.pending_timeouts.contains_key(&1), \"{label}: lost prior timer\"") ] }
end
module CodeModeRuntimeSrcRuntimeEventChannelTests = struct
  let a_blocked_send_uses_the_released_slot_before_the_receiver_takes_the_item () : scenario =
    { name = "a_blocked_send_uses_the_released_slot_before_the_receiver_takes_the_item";
      source = "code-mode-runtime/src/runtime/event_channel_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "runtime_event_channel"; "clone"; "reserve_many"; "unwrap"; "channel";
        "repeat"; "spawn"; "blocking_send"; "send"; "timeout"; "from_secs";
        "next"; "reserve"; "as_mut"; "is_pending"; "drop"; "yield_now";
        "expect"; "recv"; "join" ];
      steps = [ (Panic, "\"expected bounded sender\"");
        (Assert, "futures::poll!(next.as_mut()).is_pending()");
        (Expect, "the producer must eventually acquire the released slot");
        (Assert_eq, "sent, Ok(())"); (Panic, "\"expected raw content\"");
        (Assert_eq, "item, OutputItem::InputText { text }") ] }
  let content_and_control_are_received_in_send_order () : scenario =
    { name = "content_and_control_are_received_in_send_order";
      source = "code-mode-runtime/src/runtime/event_channel_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "runtime_event_channel"; "spawn"; "blocking_send"; "to_owned";
        "unwrap"; "recv"; "join" ];
      steps = [ (Assert, "matches!( rx.recv().await, Some(RuntimeEvent::ContentItem(OutputItem::InputImage { .. })) )");
        (Assert, "matches!( rx.recv().await, Some(RuntimeEvent::YieldRequested) )");
        (Assert, "matches!( rx.recv().await, Some(RuntimeEvent::ContentItem(OutputItem::InputText { text })) if text == \"after yield\" )") ] }
  let full_channel_blocks_the_producer_and_receiver_drop_releases_it () : scenario =
    { name = "full_channel_blocks_the_producer_and_receiver_drop_releases_it";
      source = "code-mode-runtime/src/runtime/event_channel_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "runtime_event_channel"; "try_send"; "unwrap"; "channel"; "spawn";
        "send"; "as_mut"; "is_pending"; "drop"; "timeout"; "from_secs";
        "expect" ];
      steps = [ (Panic, "\"expected bounded sender\"");
        (Assert, "futures::poll!(send.as_mut()).is_pending()");
        (Expect, "receiver drop must wake the blocked producer");
        (Expect, "producer task");
        (Assert, "matches!( result, Err(mpsc::error::SendError(RuntimeEvent::YieldRequested)) )") ] }
  let sending_after_receiver_drop_rejects_content () : scenario =
    { name = "sending_after_receiver_drop_rejects_content";
      source = "code-mode-runtime/src/runtime/event_channel_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "runtime_event_channel"; "drop"; "spawn"; "blocking_send"; "repeat";
        "join"; "unwrap" ];
      steps = [ (Assert_eq, "std::thread::spawn(move || tx.blocking_send(RuntimeEvent::ContentItem( OutputItem::InputAudio { audio_url: \"large audio\".repeat(MAX_OUTPUT_BYTES) } ))) .join() .unwrap(), Err(())") ] }
end
module CodeModeRuntimeSrcRuntimeMcpResultTests = struct
  let preserves_the_serialized_fields_around_the_fallback () : scenario =
    { name = "preserves_the_serialized_fields_around_the_fallback";
      source = "code-mode-runtime/src/runtime/mcp_result_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "without_fallback"; "as_deref" ];
      steps = [ (Assert_eq, "without_fallback(raw).as_deref(), Some(r#\"{\"extra\":1e+27,\"structuredContent\":[\"a\",true],\"last\":42}\"#)") ] }
  let equivalent_decimal_spellings_keep_the_structured_numbers () : scenario =
    { name = "equivalent_decimal_spellings_keep_the_structured_numbers";
      source = "code-mode-runtime/src/runtime/mcp_result_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "without_fallback"; "as_deref" ];
      steps = [ (Assert_eq, "without_fallback(raw).as_deref(), Some(r#\"{\"structuredContent\":[1,1,-1230,12e-3,1e+21,0]}\"#)") ] }
  let distinct_or_invalid_fallbacks_are_preserved () : scenario =
    { name = "distinct_or_invalid_fallbacks_are_preserved";
      source = "code-mode-runtime/src/runtime/mcp_result_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "without_fallback"; "to_string" ];
      steps = [ (Assert_eq, "without_fallback(&raw.to_string()), None, \"{raw}\"");
        (Assert_eq, "without_fallback(raw), None") ] }
  let errors_and_richer_blocks_are_preserved () : scenario =
    { name = "errors_and_richer_blocks_are_preserved";
      source = "code-mode-runtime/src/runtime/mcp_result_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "without_fallback"; "to_string" ];
      steps = [ (Assert_eq, "without_fallback(&raw.to_string()), None, \"{raw}\"") ] }
end
module CodeModeRuntimeSrcRuntimeMod = struct
  let linked_v8_has_sandbox_enabled () : scenario =
    { name = "linked_v8_has_sandbox_enabled";
      source = "code-mode-runtime/src/runtime/mod.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [];
      steps = [ (Assert, "unsafe { v8__V8__IsSandboxEnabled() }, \"code mode must link against sandbox-enabled V8\"") ] }
  let runtime_thread_panic_before_initialization_is_reported_directly () : scenario =
    { name = "runtime_thread_panic_before_initialization_is_reported_directly";
      source = "code-mode-runtime/src/runtime/mod.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "unbounded_channel"; "drop"; "spawn_supervised_runtime_thread"; "new";
        "send"; "recv"; "expect" ];
      steps = [ (Panic, "\"runtime thread panic probe\"");
        (Assert_eq, "failure_rx.recv().await.expect(\"runtime failure\"), \"code-mode V8 runtime thread panicked\"");
        (Expect, "runtime failure") ] }
  let runtime_thread_panic_is_forwarded_without_owner_supervision () : scenario =
    { name = "runtime_thread_panic_is_forwarded_without_owner_supervision";
      source = "code-mode-runtime/src/runtime/mod.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "unbounded_channel"; "spawn_supervised_runtime_thread"; "recv" ];
      steps = [ (Panic, "\"runtime thread panic probe\"");
        (Assert, "matches!( event_rx.recv().await, Some(RuntimeEvent::ThreadPanicked) )") ] }
  let terminate_execution_stops_javascript () : scenario =
    { name = "terminate_execution_stops_javascript";
      source = "code-mode-runtime/src/runtime/mod.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "unbounded_channel"; "spawn_runtime"; "new"; "execute_request";
        "unwrap"; "timeout"; "from_secs"; "recv"; "terminate_execution";
        "is_some"; "is_none" ];
      steps = [ (Assert, "matches!(started_event, RuntimeEvent::Started)");
        (Assert, "matches!( tokio::time::timeout(Duration::from_secs(1), event_rx.recv()) .await .unwrap(), Some(RuntimeEvent::Notify { .. }) )");
        (Assert, "runtime_terminate_handle.terminate_execution()");
        (Panic, "\"expected runtime result after termination\"");
        (Assert, "error_text.is_some()");
        (Assert, "tokio::time::timeout(Duration::from_secs(1), event_rx.recv()) .await .unwrap() .is_none()") ] }
  let pending_mode_freezes_runtime_commands_until_resume () : scenario =
    { name = "pending_mode_freezes_runtime_commands_until_resume";
      source = "code-mode-runtime/src/runtime/mod.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "unbounded_channel"; "spawn_runtime"; "new"; "execute_request";
        "unwrap"; "timeout"; "from_secs"; "recv"; "send"; "is_err" ];
      steps = [ (Assert, "matches!( tokio::time::timeout(Duration::from_secs(1), event_rx.recv()) .await .unwrap() .unwrap(), RuntimeEvent::Started )");
        (Assert, "matches!( tokio::time::timeout(Duration::from_secs(1), event_rx.recv()) .await .unwrap() .unwrap(), RuntimeEvent::Pending )");
        (Assert, "tokio::time::timeout(Duration::from_secs(1), event_rx.recv()) .await .is_err()");
        (Panic, "\"expected resumed runtime output\"");
        (Assert_eq, "text, \"after\"");
        (Assert, "matches!( tokio::time::timeout(Duration::from_secs(1), event_rx.recv()) .await .unwrap() .unwrap(), RuntimeEvent::Pending )") ] }
  let timers_release_tasks_when_cleared_or_the_cell_finishes () : scenario =
    { name = "timers_release_tasks_when_cleared_or_the_cell_finishes";
      source = "code-mode-runtime/src/runtime/mod.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "unbounded_channel"; "spawn_runtime"; "new"; "execute_request";
        "unwrap"; "timeout"; "from_secs"; "recv"; "yield_now"; "current";
        "metrics"; "num_alive_tasks"; "pause"; "advance"; "resume"; "expect";
        "push"; "to_string" ];
      steps = [ (Panic, "\"runtime closed before the timer was pending\"");
        (Assert_eq, "tokio::runtime::Handle::current() .metrics() .num_alive_tasks(), 1");
        (Expect, "timer runtime should finish");
        (Assert_eq, "error_text, None");
        (Assert_eq, "output, vec![OutputItem::InputText { text: \"done\".to_string() }]");
        (Assert_eq, "tokio::runtime::Handle::current() .metrics() .num_alive_tasks(), 0") ] }
end
module CodeModeRuntimeSrcRuntimeModuleLoaderTests = struct
  let discarded_tool_response_is_collectible_before_cell_ends () : scenario =
    { name = "discarded_tool_response_is_collectible_before_cell_ends";
      source = "code-mode-runtime/src/runtime/module_loader_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "ensure_v8_initialized"; "expect"; "new"; "default";
        "unbounded_channel"; "channel"; "set_slot"; "into"; "to_string";
        "get_promise"; "insert"; "clone"; "resolve_tool_response";
        "perform_microtask_checkpoint"; "low_memory_notification"; "state";
        "result"; "can_omit_fallback"; "v8_value_to_json"; "drop" ];
      steps = [ (Expect, "initialize V8"); (Expect, "create tool promise");
        (Expect, "runtime state"); (Expect, "resolve tool promise");
        (Assert_eq, "promise.state(), v8::PromiseState::Fulfilled");
        (Assert, "super::super::mcp_result::can_omit_fallback(scope, result)");
        (Assert_eq, "v8_value_to_json(scope, result), Ok(Some(response))");
        (Assert, "weak_result.is_empty(), \"discarded response is still rooted\"") ] }
end
module CodeModeRuntimeSrcServiceAudioTests = struct
  let pcm16_wav () : scenario =
    { name = "pcm16_wav";
      source = "code-mode-runtime/src/service_audio_tests.rs";
      is_test = false; is_async = false;
      should_panic = false;
      calls = [ "try_from"; "unwrap"; "to_vec"; "extend_from_slice"; "to_le_bytes";
        "resize" ];
      steps = [] }
  let audio_helper_omits_short_wav_in_all_input_forms () : scenario =
    { name = "audio_helper_omits_short_wav_in_all_input_forms";
      source = "code-mode-runtime/src/service_audio_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "encode"; "pcm16_wav"; "new"; "execute"; "execute_request";
        "to_string"; "cell_id" ];
      steps = [ (Assert_eq, "response, RuntimeResponse::Result { code_mode_host_duration: None, cell_id: cell_id(\"1\"), content_items: vec![expected; 4], result_buffered_for: std::time::Duration::ZERO, error_text: None, }, \"sample rate {sample_rate}, frames {frames}\"") ] }
  let audio_helper_bounds_wav_data_and_preserves_outputs_after_yield () : scenario =
    { name = "audio_helper_bounds_wav_data_and_preserves_outputs_after_yield";
      source = "code-mode-runtime/src/service_audio_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "pcm16_wav"; "to_vec"; "extend_from_slice"; "to_le_bytes"; "resize";
        "drop"; "splice"; "iter"; "copied"; "try_from"; "len"; "unwrap";
        "copy_from_slice"; "fill"; "map"; "encode"; "to_string"; "new";
        "execute"; "execute_request" ];
      steps = [ (Assert_eq, "response, RuntimeResponse::Yielded { code_mode_host_duration: None, cell_id: cell_id(\"1\"), content_items: vec![FunctionCallOutputContentItem::InputText { text: \"before\".to_string(), }], }");
        (Assert_eq, "actual, WaitOutcome::LiveCell(RuntimeResponse::Result { code_mode_host_duration: None, cell_id: cell_id(\"1\"), content_items: expected, result_buffered_for: actual.result_buffered_for().unwrap(), error_text: None, })") ] }
  let server_omits_audio_above_the_text_allowance_at_zero_tokens () : scenario =
    { name = "server_omits_audio_above_the_text_allowance_at_zero_tokens";
      source = "code-mode-runtime/src/service_audio_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "with_options"; "default"; "pcm16_wav"; "encode"; "execute";
        "execute_request"; "to_owned" ];
      steps = [ (Panic, "\"expected completed cell\"");
        (Assert_eq, "error_text, None");
        (Assert_eq, "content_items, [FunctionCallOutputContentItem::InputText { text: \"[omitted 6 audio items ...]\".to_owned(), }]") ] }
end
module CodeModeRuntimeSrcServiceContractTests = struct
  let release_notification () : scenario =
    { name = "release_notification";
      source = "code-mode-runtime/src/service_contract_tests.rs";
      is_test = false; is_async = false;
      should_panic = false;
      calls = [ "notify_one" ];
      steps = [] }
  let release_tool () : scenario =
    { name = "release_tool";
      source = "code-mode-runtime/src/service_contract_tests.rs";
      is_test = false; is_async = false;
      should_panic = false;
      calls = [ "notify_one" ];
      steps = [] }
  let blocking_tool () : scenario =
    { name = "blocking_tool";
      source = "code-mode-runtime/src/service_contract_tests.rs";
      is_test = false; is_async = false;
      should_panic = false;
      calls = [ "to_string"; "plain"; "new" ];
      steps = [] }
  let yielded_cells_retain_their_own_delegate_until_closed () : scenario =
    { name = "yielded_cells_retain_their_own_delegate_until_closed";
      source = "code-mode-runtime/src/service_contract_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new"; "downgrade"; "blocking_tool"; "execute_request"; "execute";
        "clone"; "unwrap"; "next_event"; "initial_response"; "release_tool";
        "wait"; "cell_id"; "result_buffered_for"; "drop"; "timeout";
        "from_secs"; "recv"; "upgrade"; "is_none"; "terminate" ];
      steps = [ (Assert_eq, "next_event(&mut events_a).await, DelegateEvent::ToolStarted");
        (Assert, "matches!( a.initial_response().await.unwrap(), RuntimeResponse::Yielded { .. } )");
        (Assert_eq, "next_event(&mut events_b).await, DelegateEvent::ToolStarted");
        (Assert, "matches!( b.initial_response().await.unwrap(), RuntimeResponse::Yielded { .. } )");
        (Assert_eq, "next_event(&mut events_a).await, DelegateEvent::ToolStarted");
        (Assert_eq, "actual, WaitOutcome::LiveCell(RuntimeResponse::Result { code_mode_host_duration: None, cell_id: cell_id(\"1\"), content_items: Vec::new(), result_buffered_for: actual.result_buffered_for().unwrap(), error_text: None })");
        (Assert_eq, "next_event(&mut events_a).await, DelegateEvent::CellClosed(cell_id(\"1\"))");
        (Assert_eq, "tokio::time::timeout(Duration::from_secs(2), events_a.recv()) .await .unwrap(), None");
        (Assert, "weak_a.upgrade().is_none()");
        (Assert_eq, "next_event(&mut events_b).await, DelegateEvent::ToolCancelled");
        (Assert_eq, "next_event(&mut events_b).await, DelegateEvent::CellClosed(cell_id(\"2\"))") ] }
  let yields_and_resumes () : scenario =
    { name = "yields_and_resumes";
      source = "code-mode-runtime/src/service_contract_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new"; "execute"; "to_string"; "execute_request"; "unwrap";
        "initial_response"; "cell_id"; "wait"; "result_buffered_for" ];
      steps = [ (Assert_eq, "cell.initial_response().await.unwrap(), RuntimeResponse::Yielded { code_mode_host_duration: None, cell_id: cell_id(\"1\"), content_items: vec![FunctionCallOutputContentItem::InputText { text: \"before\".to_string(), }], }");
        (Assert_eq, "actual, WaitOutcome::LiveCell(RuntimeResponse::Result { code_mode_host_duration: None, cell_id: cell_id(\"1\"), content_items: vec![FunctionCallOutputContentItem::InputText { text: \"after\".to_string(), }], result_buffered_for: actual.result_buffered_for().unwrap(), error_text: None, })") ] }
  let returns_and_resumes_from_the_pending_frontier () : scenario =
    { name = "returns_and_resumes_from_the_pending_frontier";
      source = "code-mode-runtime/src/service_contract_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new"; "execute_to_pending"; "blocking_tool"; "to_string";
        "execute_request"; "clone"; "unwrap"; "cell_id"; "next_event";
        "release_tool"; "wait_to_pending" ];
      steps = [ (Assert_eq, "service .execute_to_pending( ExecuteRequest { enabled_tools: vec![blocking_tool()], source: r#\"\nawait tools.block({});\ntext(\"after\");\n\"# .to_string(), yield_time_ms: Some(60_000), ..execute_request(\"\") }, delegate.clone() ) .await .unwrap(), ExecuteToPendingOutcome::Pending { cell_id: cell_id(\"1\"), content_items: Vec::new(), pending_tool_call_ids: vec![\"tool-1\".to_string()], }");
        (Assert_eq, "next_event(&mut events_rx).await, DelegateEvent::ToolStarted");
        (Assert_eq, "service .wait_to_pending(WaitToPendingRequest { cell_id: cell_id(\"1\"), }) .await .unwrap(), WaitToPendingOutcome::LiveCell(ExecuteToPendingOutcome::Completed( RuntimeResponse::Result { code_mode_host_duration: None, cell_id: cell_id(\"1\"), content_items: vec![FunctionCallOutputContentItem::InputText { text: \"after\".to_string(), }], result_buffered_for: Duration::ZERO, error_text: None, } ))") ] }
  let observed_natural_completion_wins_over_termination () : scenario =
    { name = "observed_natural_completion_wins_over_termination";
      source = "code-mode-runtime/src/service_contract_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new"; "execute"; "execute_request"; "unwrap"; "initial_response";
        "cell_id"; "timeout"; "from_secs"; "to_string"; "yield_now";
        "terminate"; "into"; "result_buffered_for"; "is_zero" ];
      steps = [ (Assert_eq, "cell.initial_response().await.unwrap(), RuntimeResponse::Yielded { code_mode_host_duration: None, cell_id: cell_id(\"1\"), content_items: Vec::new(), }");
        (Panic, "\"expected stored-value probe to complete\"");
        (Assert, "!result_buffered_for.is_zero()");
        (Assert_eq, "actual, WaitOutcome::LiveCell(RuntimeResponse::Result { code_mode_host_duration: None, cell_id: cell_id(\"1\"), content_items: vec![FunctionCallOutputContentItem::InputText { text: \"done\".to_string(), }], result_buffered_for, error_text: None, })") ] }
  let termination_cancels_pending_callbacks_before_responding () : scenario =
    { name = "termination_cancels_pending_callbacks_before_responding";
      source = "code-mode-runtime/src/service_contract_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new"; "execute"; "execute_request"; "clone"; "unwrap"; "next_event";
        "initial_response"; "cell_id"; "terminate"; "into"; "load" ];
      steps = [ (Assert_eq, "next_event(&mut events_rx).await, DelegateEvent::NotificationStarted");
        (Assert_eq, "cell.initial_response().await.unwrap(), RuntimeResponse::Yielded { code_mode_host_duration: None, cell_id: cell_id(\"1\"), content_items: Vec::new(), }");
        (Assert_eq, "service.terminate(cell_id(\"1\").into()).await.unwrap(), WaitOutcome::LiveCell(RuntimeResponse::Terminated { code_mode_host_duration: None, cell_id: cell_id(\"1\"), content_items: Vec::new(), })");
        (Assert, "delegate.notification_finished.load(Ordering::Acquire)");
        (Assert_eq, "next_event(&mut events_rx).await, DelegateEvent::NotificationCancelled");
        (Assert_eq, "next_event(&mut events_rx).await, DelegateEvent::CellClosed(cell_id(\"1\"))") ] }
  let shutdown_cancels_notifications_while_natural_completion_is_draining () : scenario =
    { name = "shutdown_cancels_notifications_while_natural_completion_is_draining";
      source = "code-mode-runtime/src/service_contract_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new"; "execute"; "execute_request"; "clone"; "unwrap"; "next_event";
        "spawn"; "shutdown"; "release_notification"; "cell_id" ];
      steps = [ (Assert_eq, "next_event(&mut events_rx).await, DelegateEvent::NotificationStarted");
        (Assert_eq, "next_event(&mut events_rx).await, DelegateEvent::NotificationCancelled");
        (Assert_eq, "shutdown.await.unwrap(), Ok(())");
        (Assert_eq, "next_event(&mut events_rx).await, DelegateEvent::CellClosed(cell_id(\"1\"))") ] }
  let repeated_termination_is_rejected_while_callback_cleanup_is_pending () : scenario =
    { name = "repeated_termination_is_rejected_while_callback_cleanup_is_pending";
      source = "code-mode-runtime/src/service_contract_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new"; "execute"; "execute_request"; "clone"; "unwrap"; "next_event";
        "initial_response"; "cell_id"; "spawn"; "terminate"; "into";
        "release_notification"; "unwrap_err" ];
      steps = [ (Assert_eq, "next_event(&mut events_rx).await, DelegateEvent::NotificationStarted");
        (Assert_eq, "cell.initial_response().await.unwrap(), RuntimeResponse::Yielded { code_mode_host_duration: None, cell_id: cell_id(\"1\"), content_items: Vec::new(), }");
        (Assert_eq, "next_event(&mut events_rx).await, DelegateEvent::NotificationCancelled");
        (Assert_eq, "repeated_termination.unwrap_err(), \"exec cell 1 is already terminating\"");
        (Assert_eq, "first_termination.await.unwrap().unwrap(), WaitOutcome::LiveCell(RuntimeResponse::Terminated { code_mode_host_duration: None, cell_id: cell_id(\"1\"), content_items: Vec::new(), })");
        (Assert_eq, "next_event(&mut events_rx).await, DelegateEvent::CellClosed(cell_id(\"1\"))") ] }
  let second_observer_is_rejected_without_displacing_the_first () : scenario =
    { name = "second_observer_is_rejected_without_displacing_the_first";
      source = "code-mode-runtime/src/service_contract_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new"; "execute"; "execute_request"; "unwrap"; "initial_response";
        "cell_id"; "begin_wait"; "wait"; "unwrap_err"; "terminate"; "into";
        "clone" ];
      steps = [ (Assert_eq, "cell.initial_response().await.unwrap(), RuntimeResponse::Yielded { code_mode_host_duration: None, cell_id: cell_id(\"1\"), content_items: Vec::new(), }");
        (Assert_eq, "service .wait( WaitRequest { cell_id: cell_id(\"1\"), yield_time_ms: 60_000, max_output_tokens: None, }, /*preempt*/ None, ) .await .unwrap_err(), \"exec cell 1 already has an active observer\"");
        (Assert_eq, "service.terminate(cell_id(\"1\").into()).await.unwrap(), WaitOutcome::LiveCell(terminated.clone())");
        (Assert_eq, "first_observer.await.unwrap(), WaitOutcome::LiveCell(terminated)") ] }
  let natural_completion_cleans_up_callbacks_before_responding () : scenario =
    { name = "natural_completion_cleans_up_callbacks_before_responding";
      source = "code-mode-runtime/src/service_contract_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new"; "execute"; "blocking_tool"; "to_string"; "execute_request";
        "clone"; "unwrap"; "next_event"; "initial_response"; "cell_id"; "load" ];
      steps = [ (Assert_eq, "next_event(&mut events_rx).await, DelegateEvent::ToolStarted");
        (Assert_eq, "cell.initial_response().await.unwrap(), RuntimeResponse::Result { code_mode_host_duration: None, cell_id: cell_id(\"1\"), content_items: vec![FunctionCallOutputContentItem::InputText { text: \"done\".to_string(), }], result_buffered_for: Duration::ZERO, error_text: None, }");
        (Assert, "delegate.tool_finished.load(Ordering::Acquire)");
        (Assert_eq, "next_event(&mut events_rx).await, DelegateEvent::ToolCancelled");
        (Assert_eq, "next_event(&mut events_rx).await, DelegateEvent::CellClosed(cell_id(\"1\"))") ] }
end
module CodeModeRuntimeSrcServiceOutputCollectionTests = struct
  let server_session () : scenario =
    { name = "server_session";
      source = "code-mode-runtime/src/service_output_collection_tests.rs";
      is_test = false; is_async = false;
      should_panic = false;
      calls = [ "with_options"; "default" ];
      steps = [] }
  let bounded_output_keeps_head_tail_without_stopping_the_cell () : scenario =
    { name = "bounded_output_keeps_head_tail_without_stopping_the_cell";
      source = "code-mode-runtime/src/service_output_collection_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "server_session"; "start"; "len"; "first"; "to_owned"; "last";
        "starts_with" ];
      steps = [ (Panic, "\"expected completed cell\"");
        (Assert_eq, "error_text, None");
        (Assert_eq, "content_items.len(), MAX_OUTPUT_ITEMS");
        (Assert_eq, "content_items.first(), Some(&FunctionCallOutputContentItem::InputText { text: \"begin\".to_owned() })");
        (Assert_eq, "content_items.last(), Some(&FunctionCallOutputContentItem::InputText { text: \"end\".to_owned() })");
        (Assert, "matches!( &content_items[MAX_OUTPUT_ITEMS / 2], FunctionCallOutputContentItem::InputText { text } if text.starts_with(\"[Code Mode session output limit reached: omitted \") )") ] }
  let huge_output_is_bounded_and_yield_drain_starts_a_new_budget () : scenario =
    { name = "huge_output_is_bounded_and_yield_drain_starts_a_new_budget";
      source = "code-mode-runtime/src/service_output_collection_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "server_session"; "start"; "repeat"; "wait"; "unwrap"; "to_owned" ];
      steps = [ (Panic, "\"expected yielded cell\"");
        (Assert_eq, "content_items, vec![ FunctionCallOutputContentItem::InputText { text: \"😀\".repeat(MAX_OUTPUT_BYTES / 8) }, FunctionCallOutputContentItem::InputText { text: format!( \"[Code Mode session output limit reached: omitted {} text bytes; discarded 0 text segments, 0 images, 0 audio items]\", 4_000_000 - MAX_OUTPUT_BYTES ) }, FunctionCallOutputContentItem::InputText { text: \"😀\".repeat(MAX_OUTPUT_BYTES / 8) }, ]");
        (Panic, "\"expected completed cell\"");
        (Assert_eq, "(content_items, error_text), ( vec![FunctionCallOutputContentItem::InputText { text: \"after yield\".to_owned() }], None )") ] }
  let a_single_oversized_image_is_omitted_without_losing_surrounding_text () : scenario =
    { name = "a_single_oversized_image_is_omitted_without_losing_surrounding_text";
      source = "code-mode-runtime/src/service_output_collection_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "server_session"; "start"; "to_owned" ];
      steps = [ (Panic, "\"expected completed cell\"");
        (Assert_eq, "(content_items, error_text), ( vec![ FunctionCallOutputContentItem::InputText { text: \"before\".to_owned() }, FunctionCallOutputContentItem::InputText { text: \"[Code Mode session output limit reached: omitted 0 text bytes; discarded 0 text segments, 1 images, 0 audio items]\".to_owned() }, FunctionCallOutputContentItem::InputText { text: \"after\".to_owned() } ], None )") ] }
  let termination_releases_a_flooding_bounded_runtime () : scenario =
    { name = "termination_releases_a_flooding_bounded_runtime";
      source = "code-mode-runtime/src/service_output_collection_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "server_session"; "start"; "len"; "starts_with"; "timeout";
        "from_secs"; "terminate"; "into"; "expect"; "unwrap"; "shutdown" ];
      steps = [ (Panic, "\"expected yielded cell\"");
        (Assert_eq, "content_items.len(), MAX_OUTPUT_ITEMS");
        (Assert, "matches!( &content_items[MAX_OUTPUT_ITEMS / 2], FunctionCallOutputContentItem::InputText { text } if text.starts_with(\"[Code Mode session output limit reached: omitted \") )");
        (Expect, "termination must unblock output");
        (Assert, "matches!( response, WaitOutcome::LiveCell(RuntimeResponse::Terminated { .. }) )") ] }
  let terminal_error_shares_the_collector_limit_and_remains_a_failure () : scenario =
    { name = "terminal_error_shares_the_collector_limit_and_remains_a_failure";
      source = "code-mode-runtime/src/service_output_collection_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "server_session"; "start"; "expect"; "len"; "starts_with";
        "ends_with"; "iter"; "find_map"; "map"; "sum"; "last"; "shutdown";
        "unwrap" ];
      steps = [ (Panic, "\"expected failed cell\"");
        (Expect, "overflowed diagnostics still report failure");
        (Assert, "diagnostic.len() <= MAX_SERVER_DIAGNOSTIC_BYTES");
        (Assert, "diagnostic.starts_with(\"error-start:\")");
        (Assert, "diagnostic.ends_with(\":error-end\")");
        (Expect, "terminal overflow notice");
        (Assert, "total_text_bytes - notice.len() <= MAX_OUTPUT_BYTES");
        (Assert, "matches!(content_items.last(), Some(FunctionCallOutputContentItem::InputText { text }) if text.ends_with(\":error-end\") )") ] }
  let wait_preserves_diagnostics_across_output_budgets () : scenario =
    { name = "wait_preserves_diagnostics_across_output_budgets";
      source = "code-mode-runtime/src/service_output_collection_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "repeat"; "with_options"; "default"; "start"; "wait"; "unwrap";
        "expect"; "to_owned"; "first"; "starts_with"; "shutdown" ];
      steps = [ (Panic, "\"expected yield before error\"");
        (Panic, "\"expected completed cell\"");
        (Expect, "errors remain failures at all budgets");
        (Assert_eq, "diagnostic, raw_error");
        (Assert_eq, "content_items, vec![FunctionCallOutputContentItem::InputText { text: \"before\".to_owned() }]");
        (Assert, "matches!( content_items.first(), Some(FunctionCallOutputContentItem::InputText { text }) if text.starts_with(\"Warning: truncated output\") )") ] }
end
module CodeModeRuntimeSrcServiceTests = struct
  let resolve_yield_timeout_applies_grace_before_session_limits () : scenario =
    { name = "resolve_yield_timeout_applies_grace_before_session_limits";
      source = "code-mode-runtime/src/service_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "from_millis"; "from_secs"; "with_limits"; "resolve_yield_timeout" ];
      steps = [ (Assert_eq, "session.resolve_yield_timeout(requested_yield_time_ms), expected_timeout, \"requested {requested_yield_time_ms} ms with limit {max_yield_time_ms:?}\"") ] }
  let interrupt_yields_execute_and_wait_without_stopping_the_cell () : scenario =
    { name = "interrupt_yields_execute_and_wait_without_stopping_the_cell";
      source = "code-mode-runtime/src/service_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "hold_virtual_time"; "new"; "default"; "execute"; "echo_tool";
        "to_string"; "execute_request"; "clone"; "unwrap"; "spawn";
        "initial_response"; "wait_until_tool_started"; "cancel"; "cell_id";
        "wait"; "yield_now"; "is_finished"; "release_tool" ];
      steps = [ (Assert_eq, "response.await.unwrap().unwrap(), RuntimeResponse::Yielded { code_mode_host_duration: None, cell_id: cell_id(\"1\"), content_items: Vec::new(), }");
        (Assert, "!response.is_finished()");
        (Assert_eq, "response.await.unwrap().unwrap(), WaitOutcome::LiveCell(RuntimeResponse::Yielded { code_mode_host_duration: None, cell_id: cell_id(\"1\"), content_items: Vec::new(), })");
        (Assert_eq, "response.await.unwrap().unwrap(), WaitOutcome::LiveCell(RuntimeResponse::Result { code_mode_host_duration: None, cell_id: cell_id(\"1\"), content_items: vec![FunctionCallOutputContentItem::InputText { text: \"done\".to_string(), }], result_buffered_for: Duration::ZERO, error_text: None, })") ] }
  let execute_waits_for_nested_tool_during_yield_grace () : scenario =
    { name = "execute_waits_for_nested_tool_during_yield_grace";
      source = "code-mode-runtime/src/service_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "hold_virtual_time"; "new"; "default"; "echo_tool"; "to_string";
        "execute_request"; "execute"; "clone"; "unwrap"; "spawn";
        "initial_response"; "wait_until_tool_started"; "advance";
        "from_millis"; "release_tool"; "cell_id" ];
      steps = [ (Assert_eq, "response, RuntimeResponse::Result { code_mode_host_duration: None, cell_id: cell_id(\"1\"), content_items: vec![FunctionCallOutputContentItem::InputText { text: \"done\".to_string(), }], result_buffered_for: Duration::ZERO, error_text: None, }") ] }
  let execute_and_wait_clamp_yield_grace_without_stopping_the_cell () : scenario =
    { name = "execute_and_wait_clamp_yield_grace_without_stopping_the_cell";
      source = "code-mode-runtime/src/service_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "hold_virtual_time"; "new"; "default"; "with_limits"; "execute";
        "echo_tool"; "to_string"; "execute_request"; "clone"; "unwrap";
        "spawn"; "initial_response"; "wait_until_tool_started"; "advance";
        "from_millis"; "is_finished"; "cell_id"; "begin_wait"; "yield_now";
        "from_secs" ];
      steps = [ (Assert, "!initial_response.is_finished()");
        (Assert_eq, "initial_response.await.unwrap().unwrap(), RuntimeResponse::Yielded { code_mode_host_duration: None, cell_id: cell_id(\"1\"), content_items: Vec::new(), }");
        (Assert_eq, "wait_response.await.unwrap().unwrap(), WaitOutcome::LiveCell(RuntimeResponse::Yielded { code_mode_host_duration: None, cell_id: cell_id(\"1\"), content_items: Vec::new(), })");
        (Assert_eq, "completion.await.unwrap().unwrap(), WaitOutcome::LiveCell(RuntimeResponse::Result { code_mode_host_duration: None, cell_id: cell_id(\"1\"), content_items: vec![FunctionCallOutputContentItem::InputText { text: \"done\".to_string(), }], result_buffered_for: Duration::ZERO, error_text: None, })") ] }
  let wait_waits_for_nested_tool_during_yield_grace () : scenario =
    { name = "wait_waits_for_nested_tool_during_yield_grace";
      source = "code-mode-runtime/src/service_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "hold_virtual_time"; "new"; "default"; "execute_to_pending";
        "echo_tool"; "to_string"; "execute_request"; "clone"; "unwrap";
        "cell_id"; "begin_wait"; "spawn"; "yield_now"; "advance";
        "from_millis"; "release_tool" ];
      steps = [ (Assert_eq, "initial_response, ExecuteToPendingOutcome::Pending { cell_id: cell_id(\"1\"), content_items: Vec::new(), pending_tool_call_ids: vec![\"tool-1\".to_string()], }");
        (Assert_eq, "response.unwrap(), WaitOutcome::LiveCell(RuntimeResponse::Result { code_mode_host_duration: None, cell_id: cell_id(\"1\"), content_items: vec![FunctionCallOutputContentItem::InputText { text: \"done\".to_string(), }], result_buffered_for: Duration::ZERO, error_text: None, })") ] }
  let zero_yield_limit_is_immediate_and_scoped_to_its_session () : scenario =
    { name = "zero_yield_limit_is_immediate_and_scoped_to_its_session";
      source = "code-mode-runtime/src/service_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "hold_virtual_time"; "new"; "default"; "with_limits"; "echo_tool";
        "to_string"; "execute_request"; "execute"; "clone"; "unwrap"; "spawn";
        "initial_response"; "wait_until_tool_started"; "is_finished";
        "cell_id"; "begin_wait"; "advance"; "from_millis"; "shutdown" ];
      steps = [ (Assert, "!limited_response.is_finished()");
        (Assert_eq, "zero_response.await.unwrap().unwrap(), RuntimeResponse::Yielded { code_mode_host_duration: None, cell_id: cell_id(\"1\"), content_items: Vec::new(), }");
        (Assert_eq, "zero_wait.await.unwrap().unwrap(), WaitOutcome::LiveCell(RuntimeResponse::Yielded { code_mode_host_duration: None, cell_id: cell_id(\"1\"), content_items: Vec::new(), })");
        (Assert_eq, "limited_response.await.unwrap().unwrap(), RuntimeResponse::Yielded { code_mode_host_duration: None, cell_id: cell_id(\"1\"), content_items: Vec::new(), }") ] }
  let tool_start_acknowledgement_reports_error_before_invocation () : scenario =
    { name = "tool_start_acknowledgement_reports_error_before_invocation";
      source = "code-mode-runtime/src/service_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "hold_virtual_time"; "new"; "default"; "execute"; "execute_request";
        "clone"; "unwrap"; "wait_until_tool_started"; "initial_response";
        "cell_id"; "to_string" ];
      steps = [ (Assert_eq, "startup, Err(\"cell closed before nested tool started\")");
        (Assert_eq, "response.unwrap(), RuntimeResponse::Result { code_mode_host_duration: None, cell_id: cell_id(\"1\"), content_items: Vec::new(), result_buffered_for: Duration::ZERO, error_text: Some(\"startup failed\".to_string()), }") ] }
  let tool_start_acknowledgement_reports_termination_before_invocation () : scenario =
    { name = "tool_start_acknowledgement_reports_termination_before_invocation";
      source = "code-mode-runtime/src/service_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "hold_virtual_time"; "new"; "default"; "execute"; "execute_request";
        "clone"; "unwrap"; "wait_until_tool_started"; "terminate"; "cell_id";
        "into"; "initial_response" ];
      steps = [ (Assert_eq, "startup, Err(\"cell closed before nested tool started\")");
        (Assert_eq, "terminated.unwrap(), WaitOutcome::LiveCell(response.clone())");
        (Assert_eq, "started.initial_response().await.unwrap(), response") ] }
  let hold_virtual_time () : scenario =
    { name = "hold_virtual_time";
      source = "code-mode-runtime/src/service_tests.rs";
      is_test = false; is_async = false;
      should_panic = false;
      calls = [ "channel"; "spawn_blocking"; "blocking_recv" ];
      steps = [] }
  let wait_until_tool_started () : scenario =
    { name = "wait_until_tool_started";
      source = "code-mode-runtime/src/service_tests.rs";
      is_test = false; is_async = true;
      should_panic = false;
      calls = [ "notified"; "cancelled" ];
      steps = [] }
  let release_tool () : scenario =
    { name = "release_tool";
      source = "code-mode-runtime/src/service_tests.rs";
      is_test = false; is_async = false;
      should_panic = false;
      calls = [ "notify_one" ];
      steps = [] }
  let echo_tool () : scenario =
    { name = "echo_tool";
      source = "code-mode-runtime/src/service_tests.rs";
      is_test = false; is_async = false;
      should_panic = false;
      calls = [ "to_string"; "plain"; "new" ];
      steps = [] }
  let catalog_revisions_freeze_each_cells_tools_and_isolate_sessions () : scenario =
    { name = "catalog_revisions_freeze_each_cells_tools_and_isolate_sessions";
      source = "code-mode-runtime/src/service_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "new"; "execute_request"; "to_string"; "echo_tool"; "runtime_request";
        "register"; "unwrap"; "ptr_eq"; "is_err"; "downgrade"; "drop";
        "upgrade"; "is_some"; "is_none"; "is_empty" ];
      steps = [ (Assert, "Arc::ptr_eq(&first.enabled_tools, &hit.enabled_tools)");
        (Assert_eq, "late.enabled_tools[0].description, \"late\"");
        (Assert_eq, "first.enabled_tools[0].description, \"first\"");
        (Assert, "register(&service, 2, \"conflict\").is_err()");
        (Assert, "service .runtime_request(execute_request(\"\"), Some(1)) .is_err()");
        (Assert, "Arc::ptr_eq(&second.enabled_tools, &hit.enabled_tools)");
        (Assert, "other.runtime_request(execute_request(\"\"), Some(2)).is_err()");
        (Assert, "Arc::ptr_eq( &second.enabled_tools[0], &shared.enabled_tools[0] )");
        (Assert, "other.runtime_request(execute_request(\"\"), Some(2)).is_err()");
        (Assert, "!Arc::ptr_eq( &second.enabled_tools[0], &distinct.enabled_tools[0] )");
        (Assert, "weak.upgrade().is_some()");
        (Assert, "weak.upgrade().is_none()");
        (Assert, "service .runtime_request(execute_request(\"\"), /*revision*/ None) .unwrap() .enabled_tools .is_empty()") ] }
  let synchronous_exit_returns_successfully () : scenario =
    { name = "synchronous_exit_returns_successfully";
      source = "code-mode-runtime/src/service_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new"; "execute"; "to_string"; "execute_request"; "cell_id" ];
      steps = [ (Assert_eq, "response, RuntimeResponse::Result { code_mode_host_duration: None, cell_id: cell_id(\"1\"), content_items: vec![FunctionCallOutputContentItem::InputText { text: \"before\".to_string(), }], result_buffered_for: Duration::ZERO, error_text: None, }") ] }
  let exit_stops_the_whole_cell_and_preserves_only_prior_writes () : scenario =
    { name = "exit_stops_the_whole_cell_and_preserves_only_prior_writes";
      source = "code-mode-runtime/src/service_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new"; "timeout"; "from_secs"; "execute"; "execute_request";
        "unwrap_or_else"; "cell_id"; "to_string" ];
      steps = [ (Panic, "\"exit did not stop {label}\"");
        (Assert_eq, "response, RuntimeResponse::Result { code_mode_host_duration: None, cell_id: cell_id(\"1\"), content_items: vec![FunctionCallOutputContentItem::InputText { text: \"before\".to_string(), }], result_buffered_for: Duration::ZERO, error_text: None, }, \"{label}\"");
        (Assert_eq, "response, RuntimeResponse::Result { code_mode_host_duration: None, cell_id: cell_id(\"2\"), content_items: vec![FunctionCallOutputContentItem::InputText { text: \"before\".to_string(), }], result_buffered_for: Duration::ZERO, error_text: None, }, \"{label}: next cell\"") ] }
  let exit_after_yield_and_tool_response_finishes_successfully () : scenario =
    { name = "exit_after_yield_and_tool_response_finishes_successfully";
      source = "code-mode-runtime/src/service_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new"; "default"; "execute"; "echo_tool"; "to_string";
        "execute_request"; "clone"; "unwrap"; "spawn"; "initial_response";
        "wait_until_tool_started"; "cancel"; "cell_id"; "release_tool";
        "wait"; "result_buffered_for" ];
      steps = [ (Assert_eq, "response.await.unwrap().unwrap(), RuntimeResponse::Yielded { code_mode_host_duration: None, cell_id: cell_id(\"1\"), content_items: vec![FunctionCallOutputContentItem::InputText { text: \"before yield\".to_string(), }], }");
        (Assert_eq, "actual, WaitOutcome::LiveCell(RuntimeResponse::Result { code_mode_host_duration: None, cell_id: cell_id(\"1\"), content_items: vec![FunctionCallOutputContentItem::InputText { text: \"after tool\".to_string(), }], result_buffered_for: actual.result_buffered_for().unwrap(), error_text: None, })");
        (Assert_eq, "execute( &service, ExecuteRequest { yield_time_ms: None, ..execute_request(r#\"text(load(\"phase\"));\"#) }, ) .await, RuntimeResponse::Result { code_mode_host_duration: None, cell_id: cell_id(\"2\"), content_items: vec![FunctionCallOutputContentItem::InputText { text: \"after tool\".to_string(), }], result_buffered_for: Duration::ZERO, error_text: None, }") ] }
  let stored_values_are_shared_between_cells_but_not_sessions () : scenario =
    { name = "stored_values_are_shared_between_cells_but_not_sessions";
      source = "code-mode-runtime/src/service_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new"; "execute"; "to_string"; "execute_request"; "cell_id" ];
      steps = [ (Assert_eq, "write_response, RuntimeResponse::Result { code_mode_host_duration: None, cell_id: cell_id(\"1\"), content_items: Vec::new(), result_buffered_for: Duration::ZERO, error_text: None, }");
        (Assert_eq, "same_session, RuntimeResponse::Result { code_mode_host_duration: None, cell_id: cell_id(\"2\"), content_items: vec![FunctionCallOutputContentItem::InputText { text: \"visible\".to_string(), }], result_buffered_for: Duration::ZERO, error_text: None, }");
        (Assert_eq, "other_session, RuntimeResponse::Result { code_mode_host_duration: None, cell_id: cell_id(\"1\"), content_items: vec![FunctionCallOutputContentItem::InputText { text: \"undefined\".to_string(), }], result_buffered_for: Duration::ZERO, error_text: None, }") ] }
  let storing_undefined_preserves_the_previous_value () : scenario =
    { name = "storing_undefined_preserves_the_previous_value";
      source = "code-mode-runtime/src/service_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new"; "execute"; "to_string"; "execute_request"; "cell_id" ];
      steps = [ (Assert_eq, "response, RuntimeResponse::Result { code_mode_host_duration: None, cell_id: cell_id(\"1\"), content_items: vec![ FunctionCallOutputContentItem::InputText { text: \"Unable to store \\\"key\\\". Only plain serializable objects can be stored.\" .to_string(), }, FunctionCallOutputContentItem::InputText { text: \"null\".to_string(), }, ], result_buffered_for: Duration::ZERO, error_text: None, }") ] }
  let json_conversion_rejects_serde_markers_without_poisoning_sessions () : scenario =
    { name = "json_conversion_rejects_serde_markers_without_poisoning_sessions";
      source = "code-mode-runtime/src/service_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new"; "execute"; "execute_request"; "to_string"; "map" ];
      steps = [ (Panic, "\"unexpected response: {response:?}\"");
        (Assert_eq, "(content_items, error_text), ( vec![FunctionCallOutputContentItem::InputText { text: expected_text.to_string() }], expected_error.map(str::to_string), )") ] }
  let shutdown_interrupts_cpu_bound_cells () : scenario =
    { name = "shutdown_interrupts_cpu_bound_cells";
      source = "code-mode-runtime/src/service_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new"; "execute"; "to_string"; "execute_request"; "unwrap";
        "initial_response"; "cell_id"; "timeout"; "from_secs"; "shutdown" ];
      steps = [ (Assert_eq, "cell.initial_response().await.unwrap(), RuntimeResponse::Yielded { code_mode_host_duration: None, cell_id: cell_id(\"1\"), content_items: Vec::new(), }") ] }
  let start_cell_rejects_new_cell_after_shutdown_begins () : scenario =
    { name = "start_cell_rejects_new_cell_after_shutdown_begins";
      source = "code-mode-runtime/src/service_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new"; "shutdown"; "unwrap"; "execute"; "execute_request"; "err";
        "to_string" ];
      steps = [ (Assert_eq, "error, \"code mode session is shutting down\".to_string()") ] }
  let execute_to_pending_returns_completed_for_synchronous_results () : scenario =
    { name = "execute_to_pending_returns_completed_for_synchronous_results";
      source = "code-mode-runtime/src/service_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new"; "execute_to_pending"; "to_string"; "execute_request"; "unwrap";
        "cell_id" ];
      steps = [ (Assert_eq, "response, ExecuteToPendingOutcome::Completed(RuntimeResponse::Result { code_mode_host_duration: None, cell_id: cell_id(\"1\"), content_items: vec![FunctionCallOutputContentItem::InputText { text: \"done\".to_string(), }], result_buffered_for: Duration::ZERO, error_text: None, })") ] }
  let execute_to_pending_returns_once_the_runtime_is_quiescent () : scenario =
    { name = "execute_to_pending_returns_once_the_runtime_is_quiescent";
      source = "code-mode-runtime/src/service_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new"; "timeout"; "from_secs"; "execute_to_pending"; "to_string";
        "execute_request"; "unwrap"; "cell_id"; "terminate"; "into" ];
      steps = [ (Assert_eq, "response, ExecuteToPendingOutcome::Pending { cell_id: cell_id(\"1\"), content_items: vec![FunctionCallOutputContentItem::InputText { text: \"before\".to_string(), }], pending_tool_call_ids: Vec::new(), }");
        (Assert_eq, "termination, WaitOutcome::LiveCell(RuntimeResponse::Terminated { code_mode_host_duration: None, cell_id: cell_id(\"1\"), content_items: Vec::new(), })") ] }
  let execute_to_pending_identifies_tool_calls_in_paused_frontier () : scenario =
    { name = "execute_to_pending_identifies_tool_calls_in_paused_frontier";
      source = "code-mode-runtime/src/service_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new"; "execute_to_pending"; "echo_tool"; "to_string";
        "execute_request"; "unwrap"; "cell_id"; "terminate"; "into" ];
      steps = [ (Assert_eq, "response, ExecuteToPendingOutcome::Pending { cell_id: cell_id(\"1\"), content_items: Vec::new(), pending_tool_call_ids: vec![\"tool-1\".to_string(), \"tool-2\".to_string()], }");
        (Assert_eq, "termination, WaitOutcome::LiveCell(RuntimeResponse::Terminated { code_mode_host_duration: None, cell_id: cell_id(\"1\"), content_items: Vec::new(), })") ] }
  let execute_to_pending_excludes_delayed_timeout_tool_calls_until_wait () : scenario =
    { name = "execute_to_pending_excludes_delayed_timeout_tool_calls_until_wait";
      source = "code-mode-runtime/src/service_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new"; "execute_to_pending"; "echo_tool"; "to_string";
        "execute_request"; "unwrap"; "cell_id"; "sleep"; "from_secs";
        "timeout"; "wait_to_pending"; "terminate"; "into" ];
      steps = [ (Assert_eq, "initial_response, ExecuteToPendingOutcome::Pending { cell_id: cell_id(\"1\"), content_items: Vec::new(), pending_tool_call_ids: vec![\"tool-1\".to_string(), \"tool-2\".to_string()], }");
        (Assert_eq, "resumed_response, WaitToPendingOutcome::LiveCell(ExecuteToPendingOutcome::Pending { cell_id: cell_id(\"1\"), content_items: Vec::new(), pending_tool_call_ids: vec![\"tool-3\".to_string()], })");
        (Assert_eq, "termination, WaitOutcome::LiveCell(RuntimeResponse::Terminated { code_mode_host_duration: None, cell_id: cell_id(\"1\"), content_items: Vec::new(), })") ] }
  let wait_to_pending_returns_after_resumed_runtime_becomes_quiescent_again () : scenario =
    { name = "wait_to_pending_returns_after_resumed_runtime_becomes_quiescent_again";
      source = "code-mode-runtime/src/service_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new"; "default"; "execute_to_pending"; "echo_tool"; "to_string";
        "execute_request"; "clone"; "unwrap"; "cell_id"; "release_tool";
        "timeout"; "from_secs"; "wait_to_pending"; "terminate"; "into" ];
      steps = [ (Assert_eq, "initial_response, ExecuteToPendingOutcome::Pending { cell_id: cell_id(\"1\"), content_items: Vec::new(), pending_tool_call_ids: vec![\"tool-1\".to_string()], }");
        (Assert_eq, "resumed_response, WaitToPendingOutcome::LiveCell(ExecuteToPendingOutcome::Pending { cell_id: cell_id(\"1\"), content_items: vec![FunctionCallOutputContentItem::InputText { text: \"after\".to_string(), }], pending_tool_call_ids: Vec::new(), })");
        (Assert_eq, "termination, WaitOutcome::LiveCell(RuntimeResponse::Terminated { code_mode_host_duration: None, cell_id: cell_id(\"1\"), content_items: Vec::new(), })") ] }
  let wait_to_pending_returns_completed_after_resumed_runtime_finishes () : scenario =
    { name = "wait_to_pending_returns_completed_after_resumed_runtime_finishes";
      source = "code-mode-runtime/src/service_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new"; "default"; "execute_to_pending"; "echo_tool"; "to_string";
        "execute_request"; "clone"; "unwrap"; "cell_id"; "release_tool";
        "timeout"; "from_secs"; "wait_to_pending" ];
      steps = [ (Assert_eq, "initial_response, ExecuteToPendingOutcome::Pending { cell_id: cell_id(\"1\"), content_items: Vec::new(), pending_tool_call_ids: vec![\"tool-1\".to_string()], }");
        (Assert_eq, "resumed_response, WaitToPendingOutcome::LiveCell(ExecuteToPendingOutcome::Completed( RuntimeResponse::Result { code_mode_host_duration: None, cell_id: cell_id(\"1\"), content_items: vec![FunctionCallOutputContentItem::InputText { text: \"done\".to_string(), }], result_buffered_for: Duration::ZERO, error_text: None, } ))") ] }
  let catalog_globals_preserve_mutations_within_each_cell () : scenario =
    { name = "catalog_globals_preserve_mutations_within_each_cell";
      source = "code-mode-runtime/src/service_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new"; "execute"; "echo_tool"; "execute_request"; "into" ];
      steps = [ (Panic, "\"catalog lookup failed: {response:?}\"");
        (Assert_eq, "content_items, vec![FunctionCallOutputContentItem::InputText { text: r#\"[\"echo\",\"function\",\"local\",null]\"#.into(), }]") ] }
  let catalog_globals_ignore_inherited_setters () : scenario =
    { name = "catalog_globals_ignore_inherited_setters";
      source = "code-mode-runtime/src/service_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new"; "execute"; "echo_tool"; "execute_request"; "into" ];
      steps = [ (Panic, "\"catalog lookup failed: {response:?}\"");
        (Assert_eq, "content_items, vec![FunctionCallOutputContentItem::InputText { text: r#\"[\"echo\",\"\",\"function\",0]\"#.into(), }]") ] }
  let global_scope_contains_only_allowed_items () : scenario =
    { name = "global_scope_contains_only_allowed_items";
      source = "code-mode-runtime/src/service_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new"; "execute"; "echo_tool"; "to_string"; "execute_request";
        "as_slice"; "expect"; "contains"; "as_str" ];
      steps = [ (Panic, "\"global scope inspection failed unexpectedly: {response:?}\"");
        (Panic, "\"global scope inspection returned unexpected output: {content_items:?}\"");
        (Expect, "global scope inspection should return a JSON array");
        (Assert, "expected.contains(&global.as_str()), \"unexpected global {global} in {globals:?}\"") ] }
  let v8_console_is_not_exposed_on_global_this () : scenario =
    { name = "v8_console_is_not_exposed_on_global_this";
      source = "code-mode-runtime/src/service_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new"; "execute"; "to_string"; "execute_request"; "cell_id" ];
      steps = [ (Assert_eq, "response, RuntimeResponse::Result { code_mode_host_duration: None, cell_id: cell_id(\"1\"), content_items: vec![FunctionCallOutputContentItem::InputText { text: \"false\".to_string(), }], result_buffered_for: Duration::ZERO, error_text: None, }") ] }
  let date_locale_string_formats_with_icu_data () : scenario =
    { name = "date_locale_string_formats_with_icu_data";
      source = "code-mode-runtime/src/service_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new"; "execute"; "to_string"; "execute_request"; "cell_id" ];
      steps = [ (Assert_eq, "response, RuntimeResponse::Result { code_mode_host_duration: None, cell_id: cell_id(\"1\"), content_items: vec![FunctionCallOutputContentItem::InputText { text: \"jeudi 2 janvier \\u{e0} 03:04:05\".to_string(), }], result_buffered_for: Duration::ZERO, error_text: None, }") ] }
  let intl_date_time_format_formats_with_icu_data () : scenario =
    { name = "intl_date_time_format_formats_with_icu_data";
      source = "code-mode-runtime/src/service_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new"; "execute"; "to_string"; "execute_request"; "cell_id" ];
      steps = [ (Assert_eq, "response, RuntimeResponse::Result { code_mode_host_duration: None, cell_id: cell_id(\"1\"), content_items: vec![FunctionCallOutputContentItem::InputText { text: \"jeudi 2 janvier \\u{e0} 03:04:05\".to_string(), }], result_buffered_for: Duration::ZERO, error_text: None, }") ] }
  let output_helpers_return_undefined () : scenario =
    { name = "output_helpers_return_undefined";
      source = "code-mode-runtime/src/service_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new"; "execute"; "to_string"; "execute_request"; "cell_id" ];
      steps = [ (Assert_eq, "response, RuntimeResponse::Result { code_mode_host_duration: None, cell_id: cell_id(\"1\"), content_items: vec![ FunctionCallOutputContentItem::InputText { text: \"first\".to_string(), }, FunctionCallOutputContentItem::InputImage { image_url: \"data:image/png;base64,AAA\".to_string(), detail: Some(crate::DEFAULT_IMAGE_DETAIL), }, FunctionCallOutputContentItem::InputAudio { audio_url: \"data:audio/wav;base64,YXVkaW8=\".to_string(), }, FunctionCallOutputContentItem::InputText { text: \"[true,true,true,true]\".to_string(), }, ], result_buffered_for: Duration::ZERO, error_text: None, }") ] }
  let text_serializes_objects_and_content_forwards_mcp_text () : scenario =
    { name = "text_serializes_objects_and_content_forwards_mcp_text";
      source = "code-mode-runtime/src/service_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new"; "execute"; "to_string"; "execute_request"; "cell_id"; "map";
        "into" ];
      steps = [ (Assert_eq, "response, RuntimeResponse::Result { code_mode_host_duration: None, cell_id: cell_id(\"1\"), content_items: [ r#\"{\"type\":\"text\",\"text\":\"caption\",\"json\":true}\"#, \"caption\", \"caption\" ] .map(|text| FunctionCallOutputContentItem::InputText { text: text.into() }) .into(), result_buffered_for: Duration::ZERO, error_text: None, }") ] }
  let output_helpers_surface_input_errors () : scenario =
    { name = "output_helpers_surface_input_errors";
      source = "code-mode-runtime/src/service_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new"; "execute"; "execute_request"; "contains"; "clone"; "cell_id" ];
      steps = [ (Panic, "\"serialization unexpectedly succeeded: {response:?}\"");
        (Assert, "error_text.contains(expected_error), \"unexpected serialization error: {error_text}\"");
        (Assert_eq, "response, RuntimeResponse::Result { code_mode_host_duration: None, cell_id: cell_id(\"1\"), content_items: Vec::new(), result_buffered_for: Duration::ZERO, error_text: Some(error_text), }") ] }
  let audio_helper_accepts_audio_url_object_and_raw_mcp_audio_block () : scenario =
    { name = "audio_helper_accepts_audio_url_object_and_raw_mcp_audio_block";
      source = "code-mode-runtime/src/service_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new"; "execute"; "to_string"; "execute_request"; "cell_id" ];
      steps = [ (Assert_eq, "response, RuntimeResponse::Result { code_mode_host_duration: None, cell_id: cell_id(\"1\"), content_items: vec![ FunctionCallOutputContentItem::InputAudio { audio_url: \"data:audio/mpeg;base64,YXVkaW8=\".to_string(), }, FunctionCallOutputContentItem::InputAudio { audio_url: \"data:audio/wav;base64,YXVkaW8=\".to_string(), }, ], result_buffered_for: Duration::ZERO, error_text: None, }") ] }
  let audio_helper_rejects_non_data_urls () : scenario =
    { name = "audio_helper_rejects_non_data_urls";
      source = "code-mode-runtime/src/service_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new"; "execute"; "to_string"; "execute_request"; "cell_id" ];
      steps = [ (Assert_eq, "response, RuntimeResponse::Result { code_mode_host_duration: None, cell_id: cell_id(\"1\"), content_items: Vec::new(), result_buffered_for: Duration::ZERO, error_text: Some( \"Tool call failed: invalid audio output. Pass a base64 data URI instead\" .to_string(), ), }") ] }
  let image_and_content_forward_the_same_raw_mcp_image () : scenario =
    { name = "image_and_content_forward_the_same_raw_mcp_image";
      source = "code-mode-runtime/src/service_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new"; "execute"; "to_string"; "execute_request"; "cell_id" ];
      steps = [ (Assert_eq, "response, RuntimeResponse::Result { code_mode_host_duration: None, cell_id: cell_id(\"1\"), content_items: vec![FunctionCallOutputContentItem::InputImage { image_url: \"data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR4nGP4z8DwHwAFAAH/iZk9HQAAAABJRU5ErkJggg==\".to_string(), detail: Some(crate::ImageDetail::Original), }; 2], result_buffered_for: Duration::ZERO, error_text: None, }") ] }
  let media_helpers_preserve_legacy_mime_inputs_and_detail_overrides () : scenario =
    { name = "media_helpers_preserve_legacy_mime_inputs_and_detail_overrides";
      source = "code-mode-runtime/src/service_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "execute"; "new"; "execute_request"; "cell_id"; "into" ];
      steps = [ (Assert_eq, "response, RuntimeResponse::Result { code_mode_host_duration: None, cell_id: cell_id(\"1\"), content_items: vec![ FunctionCallOutputContentItem::InputImage { image_url: \"data:image/png;base64,YQ==\".into(), detail: Some(crate::DEFAULT_IMAGE_DETAIL), }, FunctionCallOutputContentItem::InputAudio { audio_url: \"data:application/octet-stream;base64,YQ==\".into(), }, FunctionCallOutputContentItem::InputImage { image_url: \"DaTa:image/png;base64,YQ==\".into(), detail: Some(crate::ImageDetail::Low), }, ], result_buffered_for: Duration::ZERO, error_text: None, }") ] }
  let content_helper_forwards_mixed_mcp_blocks_in_order () : scenario =
    { name = "content_helper_forwards_mixed_mcp_blocks_in_order";
      source = "code-mode-runtime/src/service_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "execute"; "new"; "execute_request"; "cell_id"; "into"; "to_string" ];
      steps = [ (Assert_eq, "response, RuntimeResponse::Result { code_mode_host_duration: None, cell_id: cell_id(\"1\"), content_items: vec![ FunctionCallOutputContentItem::InputText { text: \"caption\".into() }, FunctionCallOutputContentItem::InputImage { image_url: \"data:image/png;base64,aW1hZ2U=\".into(), detail: Some(crate::ImageDetail::Original), }, FunctionCallOutputContentItem::InputAudio { audio_url: \"data:audio/mpeg;base64,YXVkaW8=\".into(), }, FunctionCallOutputContentItem::InputText { text: link.to_string() }, FunctionCallOutputContentItem::InputText { text: resource.to_string() }, FunctionCallOutputContentItem::InputText { text: blob.to_string() }, ], result_buffered_for: Duration::ZERO, error_text: None, }") ] }
  let content_helper_consumes_iterables_in_order_and_closes_on_error () : scenario =
    { name = "content_helper_consumes_iterables_in_order_and_closes_on_error";
      source = "code-mode-runtime/src/service_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "execute"; "new"; "execute_request"; "cell_id"; "into_iter"; "map";
        "into"; "collect" ];
      steps = [ (Assert_eq, "response, RuntimeResponse::Result { code_mode_host_duration: None, cell_id: cell_id(\"1\"), content_items: expected .into_iter() .map(|text| FunctionCallOutputContentItem::InputText { text: text.into() }) .collect(), result_buffered_for: Duration::ZERO, error_text: None, }") ] }
  let content_helper_rejects_invalid_blocks_and_encrypted_text_without_emitting_them () : scenario =
    { name = "content_helper_rejects_invalid_blocks_and_encrypted_text_without_emitting_them";
      source = "code-mode-runtime/src/service_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "execute"; "new"; "execute_request"; "cell_id" ];
      steps = [ (Assert_eq, "response, RuntimeResponse::Result { code_mode_host_duration: None, cell_id: cell_id(\"1\"), content_items: Vec::new(), result_buffered_for: Duration::ZERO, error_text: None, }") ] }
  let generated_image_helper_appends_image_and_output_hint () : scenario =
    { name = "generated_image_helper_appends_image_and_output_hint";
      source = "code-mode-runtime/src/service_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new"; "execute"; "to_string"; "execute_request"; "cell_id" ];
      steps = [ (Assert_eq, "response, RuntimeResponse::Result { code_mode_host_duration: None, cell_id: cell_id(\"1\"), content_items: vec![ FunctionCallOutputContentItem::InputImage { image_url: \"data:image/png;base64,AAA\".to_string(), detail: Some(crate::DEFAULT_IMAGE_DETAIL), }, FunctionCallOutputContentItem::InputText { text: \"generated image save hint\".to_string(), }, ], result_buffered_for: Duration::ZERO, error_text: None, }") ] }
  let image_helper_second_arg_overrides_explicit_object_detail () : scenario =
    { name = "image_helper_second_arg_overrides_explicit_object_detail";
      source = "code-mode-runtime/src/service_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new"; "execute"; "to_string"; "execute_request"; "cell_id" ];
      steps = [ (Assert_eq, "response, RuntimeResponse::Result { code_mode_host_duration: None, cell_id: cell_id(\"1\"), content_items: vec![FunctionCallOutputContentItem::InputImage { image_url: \"data:image/png;base64,AAA\".to_string(), detail: Some(crate::ImageDetail::Original), }], result_buffered_for: Duration::ZERO, error_text: None, }") ] }
  let image_helper_second_arg_overrides_raw_mcp_image_detail () : scenario =
    { name = "image_helper_second_arg_overrides_raw_mcp_image_detail";
      source = "code-mode-runtime/src/service_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new"; "execute"; "to_string"; "execute_request"; "cell_id" ];
      steps = [ (Assert_eq, "response, RuntimeResponse::Result { code_mode_host_duration: None, cell_id: cell_id(\"1\"), content_items: vec![FunctionCallOutputContentItem::InputImage { image_url: \"data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR4nGP4z8DwHwAFAAH/iZk9HQAAAABJRU5ErkJggg==\".to_string(), detail: Some(crate::ImageDetail::High), }], result_buffered_for: Duration::ZERO, error_text: None, }") ] }
  let image_helper_accepts_low_detail () : scenario =
    { name = "image_helper_accepts_low_detail";
      source = "code-mode-runtime/src/service_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new"; "execute"; "to_string"; "execute_request"; "cell_id" ];
      steps = [ (Assert_eq, "response, RuntimeResponse::Result { code_mode_host_duration: None, cell_id: cell_id(\"1\"), content_items: vec![FunctionCallOutputContentItem::InputImage { image_url: \"data:image/png;base64,AAA\".to_string(), detail: Some(crate::ImageDetail::Low), }], result_buffered_for: Duration::ZERO, error_text: None, }") ] }
  let image_helpers_reject_remote_urls () : scenario =
    { name = "image_helpers_reject_remote_urls";
      source = "code-mode-runtime/src/service_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new"; "execute"; "execute_request"; "cell_id"; "to_string" ];
      steps = [ (Assert_eq, "response, RuntimeResponse::Result { code_mode_host_duration: None, cell_id: cell_id(\"1\"), content_items: Vec::new(), result_buffered_for: Duration::ZERO, error_text: Some( \"Tool call failed: remote image URLs are not supported in tool outputs. Pass a base64 data URI instead\".to_string(), ), }") ] }
  let image_helpers_reject_invalid_image_outputs () : scenario =
    { name = "image_helpers_reject_invalid_image_outputs";
      source = "code-mode-runtime/src/service_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new"; "execute"; "execute_request"; "cell_id"; "to_string" ];
      steps = [ (Assert_eq, "response, RuntimeResponse::Result { code_mode_host_duration: None, cell_id: cell_id(\"1\"), content_items: Vec::new(), result_buffered_for: Duration::ZERO, error_text: Some( \"Tool call failed: invalid image output. Pass a base64 data URI instead\" .to_string(), ), }") ] }
  let image_helper_rejects_unsupported_detail () : scenario =
    { name = "image_helper_rejects_unsupported_detail";
      source = "code-mode-runtime/src/service_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new"; "execute"; "to_string"; "execute_request"; "cell_id" ];
      steps = [ (Assert_eq, "response, RuntimeResponse::Result { code_mode_host_duration: None, cell_id: cell_id(\"1\"), content_items: Vec::new(), result_buffered_for: Duration::ZERO, error_text: Some(\"image detail must be one of: auto, low, high, original\".to_string()), }") ] }
  let image_helper_rejects_raw_mcp_result_container () : scenario =
    { name = "image_helper_rejects_raw_mcp_result_container";
      source = "code-mode-runtime/src/service_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new"; "execute"; "to_string"; "execute_request"; "cell_id" ];
      steps = [ (Assert_eq, "response, RuntimeResponse::Result { code_mode_host_duration: None, cell_id: cell_id(\"1\"), content_items: Vec::new(), result_buffered_for: Duration::ZERO, error_text: Some( \"image expects a non-empty image URL string, an object with image_url and optional detail, or a raw MCP image block\".to_string(), ), }") ] }
  let wait_reports_missing_cell_separately_from_runtime_results () : scenario =
    { name = "wait_reports_missing_cell_separately_from_runtime_results";
      source = "code-mode-runtime/src/service_tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new"; "wait"; "cell_id"; "unwrap"; "to_string" ];
      steps = [ (Assert_eq, "response, WaitOutcome::MissingCell(RuntimeResponse::Result { code_mode_host_duration: None, cell_id: cell_id(\"missing\"), content_items: Vec::new(), result_buffered_for: Duration::ZERO, error_text: Some(\"exec cell missing not found\".to_string()), })") ] }
end
module CodeModeRuntimeSrcSessionRuntimeTests = struct
  let reports_cell_actor_panics_to_the_owner () : scenario =
    { name = "reports_cell_actor_panics_to_the_owner";
      source = "code-mode-runtime/src/session_runtime/tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "unbounded_channel"; "new_with_task_failure_handler"; "new"; "send";
        "execute"; "execute_request"; "from_secs"; "expect"; "initial_event";
        "to_string"; "shutdown"; "try_recv"; "contains" ];
      steps = [ (Expect, "start cell");
        (Assert_eq, "started.initial_event().await, Ok(CellEvent::Completed { content_items: OutputCollector::Client(vec![OutputItem::InputText { text: \"done\".to_string(), }]), result_buffered_for: Duration::ZERO, error_text: None, })");
        (Expect, "shutdown runtime");
        (Expect, "shutdown should wait for the cell failure watcher");
        (Assert, "failure.contains(\"code-mode cell 1 task failed\")") ] }
  let termination_rejects_a_waiting_store_commit_before_the_next_cell_can_load_it () : scenario =
    { name = "termination_rejects_a_waiting_store_commit_before_the_next_cell_can_load_it";
      source = "code-mode-runtime/src/session_runtime/tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new"; "clone"; "lock"; "commit_completion"; "from"; "to_string";
        "noop"; "from_waker"; "as_mut"; "poll"; "request_termination"; "drop";
        "finish_termination"; "contains_key"; "execute"; "default";
        "from_secs"; "unwrap"; "initial_event"; "shutdown" ];
      steps = [ (Panic, "\"terminated cell must not construct completion output\"");
        (Assert, "matches!(commit.as_mut().poll(&mut context), Poll::Pending)");
        (Assert_eq, "commit.await, CompletionCommit::Rejected");
        (Assert_eq, "cell_state.finish_termination(terminated.clone()), Some(terminated.clone())");
        (Assert_eq, "termination.await, Ok(terminated)");
        (Assert, "!runtime .inner .stored_values .lock() .await .contains_key(\"candidate\")");
        (Assert_eq, "reader.initial_event().await, Ok(CellEvent::Completed { content_items: OutputCollector::Client(vec![OutputItem::InputText { text: \"undefined\".to_string(), }]), result_buffered_for: Duration::ZERO, error_text: None, })") ] }
  let cell_id_allocation_fails_before_wrapping () : scenario =
    { name = "cell_id_allocation_fails_before_wrapping";
      source = "code-mode-runtime/src/session_runtime/tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new"; "store"; "execute"; "execute_request"; "from_secs"; "err" ];
      steps = [ (Assert_eq, "runtime .execute( execute_request(r#\"text(\"unreachable\");\"#), ObserveMode::YieldAfter(Duration::from_secs(1)), Arc::new(RecordingDelegate) ) .await .err(), Some(Error::CellIdSpaceExhausted)") ] }
  let shutdown_rejects_cell_admission_queued_before_the_registry_lock () : scenario =
    { name = "shutdown_rejects_cell_admission_queued_before_the_registry_lock";
      source = "code-mode-runtime/src/session_runtime/tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new"; "lock"; "execute"; "execute_request"; "from_millis"; "poll_fn";
        "as_mut"; "poll"; "shutdown"; "drop" ];
      steps = [ (Panic, "\"execution completed before the registry lock was released\"");
        (Panic, "\"execution failed before the registry lock was released: {error}\"");
        (Panic, "\"shutdown completed before acquiring the registry lock\"");
        (Panic, "\"shutdown failed before acquiring the registry lock: {error}\"");
        (Assert, "matches!(execution.await, Err(Error::ShuttingDown))");
        (Assert_eq, "shutdown.await, Ok(())") ] }
  let drop_terminates_cells_when_the_registry_is_locked () : scenario =
    { name = "drop_terminates_cells_when_the_registry_is_locked";
      source = "code-mode-runtime/src/session_runtime/tests.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new"; "execute"; "execute_request"; "from_millis"; "unwrap";
        "initial_event"; "clone"; "lock"; "drop"; "timeout"; "from_secs";
        "wait"; "is_empty" ];
      steps = [ (Assert_eq, "started.cell_id, CellId::new(\"1\")");
        (Assert_eq, "started.initial_event().await, Ok(CellEvent::Yielded { content_items: OutputCollector::Client(Vec::new()), })");
        (Assert, "inner.cell_tasks.is_empty()") ] }
end
module CodeModeRuntimeSrcUiTransportTests = struct
  let a_full_instance_output_does_not_block_peers_or_the_executor () : scenario =
    { name = "a_full_instance_output_does_not_block_peers_or_the_executor";
      source = "code-mode-runtime/src/ui/transport_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "sync_channel"; "new"; "clone"; "unwrap"; "is_err"; "recv"; "store" ];
      steps = [ (Assert, "first.write(vec![RuntimeMessage::Initialized]).is_err()");
        (Assert_eq, "outgoing_rx.recv().unwrap().packets[0].instance, 1");
        (Assert, "first.write(vec![RuntimeMessage::Initialized]).is_err()") ] }
  let rejects_length_before_reading_payload () : scenario =
    { name = "rejects_length_before_reading_payload";
      source = "code-mode-runtime/src/ui/transport_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "to_le_bytes"; "block_on"; "blocking_reader"; "as_slice"; "next";
        "unwrap"; "unwrap_err"; "kind" ];
      steps = [ (Assert_eq, "block_on(blocking_reader(bytes.as_slice()).next()) .unwrap() .unwrap_err() .kind(), io::ErrorKind::InvalidData") ] }
  let rejects_truncated_payload () : scenario =
    { name = "rejects_truncated_payload";
      source = "code-mode-runtime/src/ui/transport_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "block_on"; "blocking_reader"; "as_slice"; "next"; "unwrap_or_else";
        "into"; "unwrap_err"; "kind" ];
      steps = [ (Assert_eq, "block_on(blocking_reader([1, 0, 0, 0].as_slice()).next()) .unwrap_or_else(|| Err(io::ErrorKind::UnexpectedEof.into())) .unwrap_err() .kind(), io::ErrorKind::UnexpectedEof") ] }
  let blocking_transport_preserves_wire_format_and_buffered_frames () : scenario =
    { name = "blocking_transport_preserves_wire_format_and_buffered_frames";
      source = "code-mode-runtime/src/ui/transport_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "as_slice"; "new"; "blocking_writer"; "block_on"; "send"; "to_vec";
        "into"; "blocking_reader"; "next"; "unwrap"; "as_ref" ];
      steps = [ (Assert_eq, "bytes, b\"\\x03\\0\\0\\0abc\\0\\0\\0\\0\\x03\\0\\0\\0hi\\0\"");
        (Assert_eq, "block_on(input.next()).unwrap()?.as_ref(), payload") ] }
end
module CodeModeRuntimeSrcUiWatchdogTests = struct
  let disarm_waits_for_an_interrupt_in_progress () : scenario =
    { name = "disarm_waits_for_an_interrupt_in_progress";
      source = "code-mode-runtime/src/ui/watchdog_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "ensure_v8_initialized"; "unwrap"; "new"; "default"; "arm";
        "thread_safe_handle"; "lock"; "scope"; "sync_channel"; "spawn";
        "disarm_with"; "try_lock"; "send"; "recv"; "as_mut"; "drop"; "join";
        "unwrap_err"; "kind" ];
      steps = [ (Assert, "matches!( lock.try_lock(), Err(std::sync::TryLockError::WouldBlock) )");
        (Assert_eq, "disarming.join().unwrap().unwrap_err().kind(), io::ErrorKind::TimedOut") ] }
end
module CodeModeRuntimeSrcUiWorkersTests = struct
  let missing_engine_fails_only_its_instance () : scenario =
    { name = "missing_engine_fails_only_its_instance";
      source = "code-mode-runtime/src/ui/workers_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "ensure_v8_initialized"; "unwrap"; "new"; "into"; "channel";
        "dispatch"; "send"; "clone"; "try_acquire_owned"; "drop";
        "sync_channel"; "execute"; "unwrap_err"; "to_string"; "load";
        "into_iter"; "flat_map"; "collect"; "to_value" ];
      steps = [ (Assert_eq, "error.to_string(), \"plugin input stopped\"");
        (Assert, "missing.closed.load(Ordering::Acquire)");
        (Assert_eq, "serde_json::to_value(packets).unwrap(), json!([ {\"instance\":1,\"message\":{\"type\":\"initialized\"}}, {\"instance\":1,\"message\":{\"type\":\"reply\",\"id\":0,\"value\":\"alive\"}}, {\"instance\":2,\"message\":{\"type\":\"error\",\"code\":\"execution_failed\",\"scriptError\":null}}, {\"instance\":2,\"message\":{\"type\":\"closed\"}} ])") ] }
  let close_waits_for_the_last_queued_turn () : scenario =
    { name = "close_waits_for_the_last_queued_turn";
      source = "code-mode-runtime/src/ui/workers_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "sync_channel"; "new"; "clone"; "send_close"; "unwrap"; "try_recv";
        "drop"; "to_value" ];
      steps = [ (Assert, "matches!( outgoing_rx.try_recv(), Err(mpsc::TryRecvError::Empty) )");
        (Assert_eq, "serde_json::to_value(output.packets).unwrap(), json!([{\"instance\":1,\"message\":{\"type\":\"closed\"}}])") ] }
  let input_overload_closes_only_the_busy_instance () : scenario =
    { name = "input_overload_closes_only_the_busy_instance";
      source = "code-mode-runtime/src/ui/workers_tests.rs";
      is_test = true; is_async = false;
      should_panic = false;
      calls = [ "new"; "unwrap"; "sync_channel"; "into"; "admit_turn"; "clone";
        "dispatch"; "try_recv" ];
      steps = [ (Assert, "matches!(command_rx.try_recv(), Ok(Command::Turn { instance, .. }) if instance.id == busy.id)");
        (Assert, "matches!(command_rx.try_recv(), Ok(Command::Close(instance)) if instance.id == busy.id)");
        (Assert, "matches!(command_rx.try_recv(), Ok(Command::Turn { instance, .. }) if instance.id == peer.id)") ] }
end
module CodeModeRuntimeTestsArraySort = struct
  let array_sort_preserves_element_kinds_after_comparator_mutation () : scenario =
    { name = "array_sort_preserves_element_kinds_after_comparator_mutation";
      source = "code-mode-runtime/tests/array_sort.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "set_flags_from_string"; "new"; "execute"; "to_string"; "expect";
        "clone"; "initial_response" ];
      steps = [ (Expect, "start code-mode cell"); (Expect, "execute code-mode cell");
        (Assert_eq, "response, RuntimeResponse::Result { code_mode_host_duration: None, cell_id, content_items: vec![FunctionCallOutputContentItem::InputText { text: \"[1,2,3]\".to_string(), }], result_buffered_for: std::time::Duration::ZERO, error_text: None, }") ] }
end
module CodeModeRuntimeTestsJit = struct
  let code_mode_runs_with_jit_disabled () : scenario =
    { name = "code_mode_runs_with_jit_disabled";
      source = "code-mode-runtime/tests/jit.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "initialize_v8"; "expect"; "new"; "execute"; "to_string"; "clone";
        "initial_response" ];
      steps = [ (Expect, "initialize V8 without JIT");
        (Expect, "start code-mode cell"); (Expect, "execute code-mode cell");
        (Assert_eq, "response, RuntimeResponse::Result { code_mode_host_duration: None, cell_id, content_items: Vec::new(), result_buffered_for: std::time::Duration::ZERO, error_text: None, }");
        (Assert_eq, "initialize_v8(V8JitMode::Enabled), Err(\"V8 was already initialized with JIT disabled\".to_string())") ] }
end
module CodeModeRuntimeTestsSettled = struct
  let assert_output () : scenario =
    { name = "assert_output";
      source = "code-mode-runtime/tests/settled.rs";
      is_test = false; is_async = true;
      should_panic = false;
      calls = [ "new"; "execute"; "to_string"; "expect"; "initial_response";
        "into_iter"; "map"; "from_str"; "collect" ];
      steps = [ (Expect, "start cell"); (Expect, "execute cell");
        (Panic, "\"unexpected cell response: {response:?}\"");
        (Panic, "\"unexpected output: {item:?}\""); (Expect, "JSON output");
        (Assert_eq, "actual, vec![expected]") ] }
  let preserves_settlement_order_before_and_during_iteration () : scenario =
    { name = "preserves_settlement_order_before_and_during_iteration";
      source = "code-mode-runtime/tests/settled.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "assert_output" ];
      steps = [ (Assert, "assert_output( r#\"\nconst resolve = [];\nconst results = as_settled(Array.from({length: 4}, (_, index) =>\n    new Promise(done => { resolve[index] = done; })));\nresolve[2](\"two\");\nawait Promise.resolve();\nresolve[0](\"zero\");\nawait Promise.resolve();\nconst seen = [];\nfor await (const result of results) {\n    seen.push(result);\n    if (seen.length === 1) {\n        resolve[3](\"three\");\n        resolve[1](\"one\");\n        await Promise.resolve();\n    }\n}\ntext(seen);\n\"#, json!([ {\"index\": 2, \"status\": \"fulfilled\", \"value\": \"two\"}, {\"index\": 0, \"status\": \"fulfilled\", \"value\": \"zero\"}, {\"index\": 3, \"status\": \"fulfilled\", \"value\": \"three\"}, {\"index\": 1, \"status\": \"fulfilled\", \"value\": \"one\"}, ]), )") ] }
  let accepts_iterables_values_thenables_and_duplicate_promises () : scenario =
    { name = "accepts_iterables_values_thenables_and_duplicate_promises";
      source = "code-mode-runtime/tests/settled.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "assert_output" ];
      steps = [ (Assert, "assert_output( r#\"\nconst shared = Promise.resolve(\"shared\");\nfunction* inputs() {\n    yield 42;\n    yield {then(resolve) { resolve(\"thenable\"); }};\n    yield shared;\n    yield shared;\n    yield Promise.reject({message: \"failed\"});\n    yield {get then() { throw \"getter failed\"; }};\n}\nconst seen = [];\nfor await (const result of as_settled(inputs())) seen.push(result);\ntext(seen.sort((a, b) => a.index - b.index));\n\"#, json!([ {\"index\": 0, \"status\": \"fulfilled\", \"value\": 42}, {\"index\": 1, \"status\": \"fulfilled\", \"value\": \"thenable\"}, {\"index\": 2, \"status\": \"fulfilled\", \"value\": \"shared\"}, {\"index\": 3, \"status\": \"fulfilled\", \"value\": \"shared\"}, {\"index\": 4, \"status\": \"rejected\", \"reason\": {\"message\": \"failed\"}}, {\"index\": 5, \"status\": \"rejected\", \"reason\": \"getter failed\"}, ]), )") ] }
  let preserves_map_keys_and_completes_empty_inputs () : scenario =
    { name = "preserves_map_keys_and_completes_empty_inputs";
      source = "code-mode-runtime/tests/settled.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "assert_output" ];
      steps = [ (Assert, "assert_output( r#\"\nconst seen = [];\nawait stream_settled([], result => seen.push(result));\nfor await (const result of as_settled(new Map())) seen.push(result);\nawait stream_settled(new Map([\n    [\"success\", 7],\n    [\"failure\", Promise.reject(\"failed\")],\n]), result => seen.push(result));\ntext(seen);\n\"#, json!([ {\"index\": \"success\", \"status\": \"fulfilled\", \"value\": 7}, {\"index\": \"failure\", \"status\": \"rejected\", \"reason\": \"failed\"}, ]), )") ] }
  let awaits_each_callback_including_rejected_inputs () : scenario =
    { name = "awaits_each_callback_including_rejected_inputs";
      source = "code-mode-runtime/tests/settled.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "assert_output" ];
      steps = [ (Assert, "assert_output( r#\"\nconst seen = [];\nawait stream_settled([Promise.reject(\"failed\"), 2], async result => {\n    seen.push(result);\n    await new Promise(resolve => setTimeout(resolve, 1));\n    seen.push([\"callback finished\", result.index]);\n});\nseen.push(\"stream finished\");\ntext(seen);\n\"#, json!([ {\"index\": 0, \"status\": \"rejected\", \"reason\": \"failed\"}, [\"callback finished\", 0], {\"index\": 1, \"status\": \"fulfilled\", \"value\": 2}, [\"callback finished\", 1], \"stream finished\", ]), )") ] }
  let propagates_callback_errors_and_closes_early_iterations () : scenario =
    { name = "propagates_callback_errors_and_closes_early_iterations";
      source = "code-mode-runtime/tests/settled.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "assert_output" ];
      steps = [ (Assert, "assert_output( r#\"\nconst seen = [];\nconst failure = new Error(\"callback failed\");\ntry {\n    await stream_settled([1, 2], async result => {\n        seen.push(result);\n        await new Promise(resolve => setTimeout(resolve, 1));\n        throw failure;\n    });\n} catch (error) {\n    seen.push(error === failure);\n}\nconst results = as_settled([3, new Promise(() => {}), Promise.reject(\"unconsumed\")]);\nfor await (const result of results) {\n    seen.push(result);\n    break;\n}\nseen.push(await results.next());\ntext(seen);\n\"#, json!([ {\"index\": 0, \"status\": \"fulfilled\", \"value\": 1}, true, {\"index\": 0, \"status\": \"fulfilled\", \"value\": 3}, {\"done\": true}, ]), )") ] }
  let preserves_identity_of_keys_values_and_rejections () : scenario =
    { name = "preserves_identity_of_keys_values_and_rejections";
      source = "code-mode-runtime/tests/settled.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "assert_output" ];
      steps = [ (Assert, "assert_output( r#\"\nconst key = {};\nconst value = {method() { return 7; }};\nvalue.self = value;\nconst failure = new Error(\"failed\");\nconst seen = [];\nawait stream_settled(new Map([\n    [key, Promise.resolve(value)],\n    [failure, Promise.reject(failure)],\n]), result => {\n    seen.push(result.status === \"fulfilled\"\n        ? result.index === key && result.value === value && result.value.self === value\n            && result.value.method() === 7\n        : result.index === failure && result.reason === failure);\n});\ntext(seen);\n\"#, json!([true, true]), )") ] }
  let terminates_helpers_waiting_for_unsettled_inputs () : scenario =
    { name = "terminates_helpers_waiting_for_unsettled_inputs";
      source = "code-mode-runtime/tests/settled.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new"; "execute_to_pending"; "to_string"; "expect"; "timeout";
        "from_secs"; "terminate"; "clone"; "into" ];
      steps = [ (Expect, "execute to pending");
        (Panic, "\"expected pending helper: {response:?}\"");
        (Assert_eq, "tokio::time::timeout( Duration::from_secs(/*secs*/ 5), session.terminate(cell_id.clone().into()) ) .await .expect(\"termination timed out\") .expect(\"terminate cell\"), WaitOutcome::LiveCell(RuntimeResponse::Terminated { cell_id, content_items: Vec::new(), code_mode_host_duration: None, }),");
        (Expect, "termination timed out"); (Expect, "terminate cell") ] }
end
module CodeModeRuntimeTestsToolPreloads = struct
  let preloads_follow_the_session_and_the_current_cells_tool_binding () : scenario =
    { name = "preloads_follow_the_session_and_the_current_cells_tool_binding";
      source = "code-mode-runtime/tests/tool_preloads.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "new"; "with_options_and_tool_preloads"; "default"; "execute";
        "to_string"; "plain"; "unwrap"; "clone"; "initial_response" ];
      steps = [ (Assert_eq, "started.initial_response().await.unwrap(), RuntimeResponse::Result { cell_id, content_items: vec![FunctionCallOutputContentItem::InputText { text: expected.to_string(), }], error_text: None, result_buffered_for: std::time::Duration::ZERO, code_mode_host_duration: None, }") ] }
  let preload_requires_one_binding_with_the_exact_dispatch_identity () : scenario =
    { name = "preload_requires_one_binding_with_the_exact_dispatch_identity";
      source = "code-mode-runtime/tests/tool_preloads.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "with_options_and_tool_preloads"; "default"; "plain"; "definition";
        "clone"; "namespaced"; "new"; "execute"; "unwrap"; "result"; "lock" ];
      steps = [ (Assert_eq, "response, result(cell_id, expected)");
        (Assert_eq, "*delegate.0.lock().unwrap(), Vec::<ToolName>::new()");
        (Assert_eq, "response, result(cell_id, Ok(\"function\"))");
        (Assert_eq, "*delegate.0.lock().unwrap(), vec![expected_name]");
        (Assert_eq, "response, result(cell_id, Ok(\"function\"))");
        (Assert_eq, "*delegate.0.lock().unwrap(), vec![ ToolName::plain(SEND_BINDING), ToolName::namespaced(SEND_NAMESPACE, \"user_message_send_message\") ]") ] }
  let preload_compile_and_execution_failures_are_bounded_cell_errors () : scenario =
    { name = "preload_compile_and_execution_failures_are_bounded_cell_errors";
      source = "code-mode-runtime/tests/tool_preloads.rs";
      is_test = true; is_async = true;
      should_panic = false;
      calls = [ "with_options_and_tool_preloads"; "default"; "execute"; "definition";
        "plain"; "new"; "unwrap"; "result" ];
      steps = [ (Assert_eq, "response, result(cell_id, Err(expected))") ] }
end
let all_scenarios : scenario list =
  [ CodeModeRuntimeSrcCellActorCallbacksTests.tool_callback_panic_rejects_the_js_promise_and_reports_failure ();
    CodeModeRuntimeSrcCellActorCallbacksTests.notification_callback_panic_reports_failure ();
    CodeModeRuntimeSrcCellActorCallbacksTests.callback_wrapper_join_error_reports_failure ();
    CodeModeRuntimeSrcCellActorTests.spawn_cell_actor_harness ();
    CodeModeRuntimeSrcCellActorTests.spawn_cell_actor_harness_with_host ();
    CodeModeRuntimeSrcCellActorTests.spawn_cell_actor_harness_with_host_and_failure_handler ();
    CodeModeRuntimeSrcCellActorTests.termination_drains_a_send_already_blocked_by_backpressure ();
    CodeModeRuntimeSrcCellActorTests.unexpected_runtime_thread_exit_is_reported_to_the_session_owner ();
    CodeModeRuntimeSrcCellActorTests.termination_during_completion_commit_preserves_output_and_discards_losing_error ();
    CodeModeRuntimeSrcCellActorTests.runtime_thread_panic_remains_a_cell_error_without_owner_supervision ();
    CodeModeRuntimeSrcCellActorTests.wait_for_notification ();
    CodeModeRuntimeSrcCellActorTests.yield_timer_preempts_buffered_runtime_output ();
    CodeModeRuntimeSrcCellActorTests.queued_termination_preempts_unobserved_runtime_completion ();
    CodeModeRuntimeSrcCellActorTests.observation_dropped_before_dequeue_does_not_consume_output ();
    CodeModeRuntimeSrcCellActorTests.dropped_yield_observer_preserves_output_for_the_next_observation ();
    CodeModeRuntimeSrcCellActorTests.dropped_pending_observer_preserves_the_frontier_for_the_next_observation ();
    CodeModeRuntimeSrcCellActorTests.only_the_first_termination_claims_a_buffered_completion ();
    CodeModeRuntimeSrcCellActorTests.termination_claim_prevents_stored_value_commit ();
    CodeModeRuntimeSrcCellActorTests.failed_completion_delivery_rebuffers_the_event ();
    CodeModeRuntimeSrcCellActorTests.a_failed_yield_restores_image_allocation_and_omission_order ();
    CodeModeRuntimeSrcOutputOutputCollectionTests.retained_capacity ();
    CodeModeRuntimeSrcOutputOutputCollectionTests.all_32k_empty_writes_fit_before_the_item_limit_creates_a_gap ();
    CodeModeRuntimeSrcOutputOutputCollectionTests.item_pressure_keeps_a_split_head_items_suffix ();
    CodeModeRuntimeSrcOutputOutputCollectionTests.fitting_items_release_spare_capacity ();
    CodeModeRuntimeSrcOutputOutputCollectionTests.rolling_unicode_suffix_survives_tiny_writes_without_unbounded_backing ();
    CodeModeRuntimeSrcOutputOutputCollectionTests.byte_pressure_reclaims_space_borrowed_by_the_first_item ();
    CodeModeRuntimeSrcOutputOutputCollectionTests.image_admission_uses_remaining_bytes_and_reclaims_them_on_eviction ();
    CodeModeRuntimeSrcOutputOutputCollectionTests.image_admission_reuses_space_freed_by_the_same_write ();
    CodeModeRuntimeSrcOutputOutputCollectionTests.one_extra_text_byte_keeps_a_large_image_in_either_order ();
    CodeModeRuntimeSrcOutputOutputCollectionTests.output_item_types_have_independent_byte_allowances ();
    CodeModeRuntimeSrcOutputOutputCollectionTests.failed_delivery_keeps_the_observation_until_success ();
    CodeModeRuntimeSrcOutputOutputCollectionTests.repeated_eviction_keeps_recent_writes_and_gaps_on_each_side_of_an_image ();
    CodeModeRuntimeSrcOutputOutputCollectionTests.terminal_error_matches_ordinary_text_across_loss_boundaries ();
    CodeModeRuntimeSrcOutputOutputRenderTests.missing_budget_uses_the_protocol_default ();
    CodeModeRuntimeSrcOutputOutputRenderTests.typed_media_round_trips_with_the_audio_estimate ();
    CodeModeRuntimeSrcOutputOutputRenderTests.prior_image_or_audio_loss_forces_mixed_formatting_without_surviving_media ();
    CodeModeRuntimeSrcOutputOutputRenderTests.alternating_lost_audio_and_empty_text_yield_one_notice_at_zero_budget ();
    CodeModeRuntimeSrcOutputOutputRenderTests.scattered_loss_is_summarized_once_without_joining_text_across_a_gap ();
    CodeModeRuntimeSrcOutputOutputRenderTests.text_only_split_keeps_the_loss_notice_inside_the_rendered_text ();
    CodeModeRuntimeSrcOutputOutputRenderTests.loss_notices_remain_in_source_order_across_budgets_and_unrelated_text ();
    CodeModeRuntimeSrcRuntimeCallbacksTests.mark_exit_requested ();
    CodeModeRuntimeSrcRuntimeCallbacksTests.host_callbacks_admit_no_new_effects_after_exit_is_requested ();
    CodeModeRuntimeSrcRuntimeEventChannelTests.a_blocked_send_uses_the_released_slot_before_the_receiver_takes_the_item ();
    CodeModeRuntimeSrcRuntimeEventChannelTests.content_and_control_are_received_in_send_order ();
    CodeModeRuntimeSrcRuntimeEventChannelTests.full_channel_blocks_the_producer_and_receiver_drop_releases_it ();
    CodeModeRuntimeSrcRuntimeEventChannelTests.sending_after_receiver_drop_rejects_content ();
    CodeModeRuntimeSrcRuntimeMcpResultTests.preserves_the_serialized_fields_around_the_fallback ();
    CodeModeRuntimeSrcRuntimeMcpResultTests.equivalent_decimal_spellings_keep_the_structured_numbers ();
    CodeModeRuntimeSrcRuntimeMcpResultTests.distinct_or_invalid_fallbacks_are_preserved ();
    CodeModeRuntimeSrcRuntimeMcpResultTests.errors_and_richer_blocks_are_preserved ();
    CodeModeRuntimeSrcRuntimeMod.linked_v8_has_sandbox_enabled ();
    CodeModeRuntimeSrcRuntimeMod.runtime_thread_panic_before_initialization_is_reported_directly ();
    CodeModeRuntimeSrcRuntimeMod.runtime_thread_panic_is_forwarded_without_owner_supervision ();
    CodeModeRuntimeSrcRuntimeMod.terminate_execution_stops_javascript ();
    CodeModeRuntimeSrcRuntimeMod.pending_mode_freezes_runtime_commands_until_resume ();
    CodeModeRuntimeSrcRuntimeMod.timers_release_tasks_when_cleared_or_the_cell_finishes ();
    CodeModeRuntimeSrcRuntimeModuleLoaderTests.discarded_tool_response_is_collectible_before_cell_ends ();
    CodeModeRuntimeSrcServiceAudioTests.pcm16_wav ();
    CodeModeRuntimeSrcServiceAudioTests.audio_helper_omits_short_wav_in_all_input_forms ();
    CodeModeRuntimeSrcServiceAudioTests.audio_helper_bounds_wav_data_and_preserves_outputs_after_yield ();
    CodeModeRuntimeSrcServiceAudioTests.server_omits_audio_above_the_text_allowance_at_zero_tokens ();
    CodeModeRuntimeSrcServiceContractTests.release_notification ();
    CodeModeRuntimeSrcServiceContractTests.release_tool ();
    CodeModeRuntimeSrcServiceContractTests.blocking_tool ();
    CodeModeRuntimeSrcServiceContractTests.yielded_cells_retain_their_own_delegate_until_closed ();
    CodeModeRuntimeSrcServiceContractTests.yields_and_resumes ();
    CodeModeRuntimeSrcServiceContractTests.returns_and_resumes_from_the_pending_frontier ();
    CodeModeRuntimeSrcServiceContractTests.observed_natural_completion_wins_over_termination ();
    CodeModeRuntimeSrcServiceContractTests.termination_cancels_pending_callbacks_before_responding ();
    CodeModeRuntimeSrcServiceContractTests.shutdown_cancels_notifications_while_natural_completion_is_draining ();
    CodeModeRuntimeSrcServiceContractTests.repeated_termination_is_rejected_while_callback_cleanup_is_pending ();
    CodeModeRuntimeSrcServiceContractTests.second_observer_is_rejected_without_displacing_the_first ();
    CodeModeRuntimeSrcServiceContractTests.natural_completion_cleans_up_callbacks_before_responding ();
    CodeModeRuntimeSrcServiceOutputCollectionTests.server_session ();
    CodeModeRuntimeSrcServiceOutputCollectionTests.bounded_output_keeps_head_tail_without_stopping_the_cell ();
    CodeModeRuntimeSrcServiceOutputCollectionTests.huge_output_is_bounded_and_yield_drain_starts_a_new_budget ();
    CodeModeRuntimeSrcServiceOutputCollectionTests.a_single_oversized_image_is_omitted_without_losing_surrounding_text ();
    CodeModeRuntimeSrcServiceOutputCollectionTests.termination_releases_a_flooding_bounded_runtime ();
    CodeModeRuntimeSrcServiceOutputCollectionTests.terminal_error_shares_the_collector_limit_and_remains_a_failure ();
    CodeModeRuntimeSrcServiceOutputCollectionTests.wait_preserves_diagnostics_across_output_budgets ();
    CodeModeRuntimeSrcServiceTests.resolve_yield_timeout_applies_grace_before_session_limits ();
    CodeModeRuntimeSrcServiceTests.interrupt_yields_execute_and_wait_without_stopping_the_cell ();
    CodeModeRuntimeSrcServiceTests.execute_waits_for_nested_tool_during_yield_grace ();
    CodeModeRuntimeSrcServiceTests.execute_and_wait_clamp_yield_grace_without_stopping_the_cell ();
    CodeModeRuntimeSrcServiceTests.wait_waits_for_nested_tool_during_yield_grace ();
    CodeModeRuntimeSrcServiceTests.zero_yield_limit_is_immediate_and_scoped_to_its_session ();
    CodeModeRuntimeSrcServiceTests.tool_start_acknowledgement_reports_error_before_invocation ();
    CodeModeRuntimeSrcServiceTests.tool_start_acknowledgement_reports_termination_before_invocation ();
    CodeModeRuntimeSrcServiceTests.hold_virtual_time ();
    CodeModeRuntimeSrcServiceTests.wait_until_tool_started ();
    CodeModeRuntimeSrcServiceTests.release_tool ();
    CodeModeRuntimeSrcServiceTests.echo_tool ();
    CodeModeRuntimeSrcServiceTests.catalog_revisions_freeze_each_cells_tools_and_isolate_sessions ();
    CodeModeRuntimeSrcServiceTests.synchronous_exit_returns_successfully ();
    CodeModeRuntimeSrcServiceTests.exit_stops_the_whole_cell_and_preserves_only_prior_writes ();
    CodeModeRuntimeSrcServiceTests.exit_after_yield_and_tool_response_finishes_successfully ();
    CodeModeRuntimeSrcServiceTests.stored_values_are_shared_between_cells_but_not_sessions ();
    CodeModeRuntimeSrcServiceTests.storing_undefined_preserves_the_previous_value ();
    CodeModeRuntimeSrcServiceTests.json_conversion_rejects_serde_markers_without_poisoning_sessions ();
    CodeModeRuntimeSrcServiceTests.shutdown_interrupts_cpu_bound_cells ();
    CodeModeRuntimeSrcServiceTests.start_cell_rejects_new_cell_after_shutdown_begins ();
    CodeModeRuntimeSrcServiceTests.execute_to_pending_returns_completed_for_synchronous_results ();
    CodeModeRuntimeSrcServiceTests.execute_to_pending_returns_once_the_runtime_is_quiescent ();
    CodeModeRuntimeSrcServiceTests.execute_to_pending_identifies_tool_calls_in_paused_frontier ();
    CodeModeRuntimeSrcServiceTests.execute_to_pending_excludes_delayed_timeout_tool_calls_until_wait ();
    CodeModeRuntimeSrcServiceTests.wait_to_pending_returns_after_resumed_runtime_becomes_quiescent_again ();
    CodeModeRuntimeSrcServiceTests.wait_to_pending_returns_completed_after_resumed_runtime_finishes ();
    CodeModeRuntimeSrcServiceTests.catalog_globals_preserve_mutations_within_each_cell ();
    CodeModeRuntimeSrcServiceTests.catalog_globals_ignore_inherited_setters ();
    CodeModeRuntimeSrcServiceTests.global_scope_contains_only_allowed_items ();
    CodeModeRuntimeSrcServiceTests.v8_console_is_not_exposed_on_global_this ();
    CodeModeRuntimeSrcServiceTests.date_locale_string_formats_with_icu_data ();
    CodeModeRuntimeSrcServiceTests.intl_date_time_format_formats_with_icu_data ();
    CodeModeRuntimeSrcServiceTests.output_helpers_return_undefined ();
    CodeModeRuntimeSrcServiceTests.text_serializes_objects_and_content_forwards_mcp_text ();
    CodeModeRuntimeSrcServiceTests.output_helpers_surface_input_errors ();
    CodeModeRuntimeSrcServiceTests.audio_helper_accepts_audio_url_object_and_raw_mcp_audio_block ();
    CodeModeRuntimeSrcServiceTests.audio_helper_rejects_non_data_urls ();
    CodeModeRuntimeSrcServiceTests.image_and_content_forward_the_same_raw_mcp_image ();
    CodeModeRuntimeSrcServiceTests.media_helpers_preserve_legacy_mime_inputs_and_detail_overrides ();
    CodeModeRuntimeSrcServiceTests.content_helper_forwards_mixed_mcp_blocks_in_order ();
    CodeModeRuntimeSrcServiceTests.content_helper_consumes_iterables_in_order_and_closes_on_error ();
    CodeModeRuntimeSrcServiceTests.content_helper_rejects_invalid_blocks_and_encrypted_text_without_emitting_them ();
    CodeModeRuntimeSrcServiceTests.generated_image_helper_appends_image_and_output_hint ();
    CodeModeRuntimeSrcServiceTests.image_helper_second_arg_overrides_explicit_object_detail ();
    CodeModeRuntimeSrcServiceTests.image_helper_second_arg_overrides_raw_mcp_image_detail ();
    CodeModeRuntimeSrcServiceTests.image_helper_accepts_low_detail ();
    CodeModeRuntimeSrcServiceTests.image_helpers_reject_remote_urls ();
    CodeModeRuntimeSrcServiceTests.image_helpers_reject_invalid_image_outputs ();
    CodeModeRuntimeSrcServiceTests.image_helper_rejects_unsupported_detail ();
    CodeModeRuntimeSrcServiceTests.image_helper_rejects_raw_mcp_result_container ();
    CodeModeRuntimeSrcServiceTests.wait_reports_missing_cell_separately_from_runtime_results ();
    CodeModeRuntimeSrcSessionRuntimeTests.reports_cell_actor_panics_to_the_owner ();
    CodeModeRuntimeSrcSessionRuntimeTests.termination_rejects_a_waiting_store_commit_before_the_next_cell_can_load_it ();
    CodeModeRuntimeSrcSessionRuntimeTests.cell_id_allocation_fails_before_wrapping ();
    CodeModeRuntimeSrcSessionRuntimeTests.shutdown_rejects_cell_admission_queued_before_the_registry_lock ();
    CodeModeRuntimeSrcSessionRuntimeTests.drop_terminates_cells_when_the_registry_is_locked ();
    CodeModeRuntimeSrcUiTransportTests.a_full_instance_output_does_not_block_peers_or_the_executor ();
    CodeModeRuntimeSrcUiTransportTests.rejects_length_before_reading_payload ();
    CodeModeRuntimeSrcUiTransportTests.rejects_truncated_payload ();
    CodeModeRuntimeSrcUiTransportTests.blocking_transport_preserves_wire_format_and_buffered_frames ();
    CodeModeRuntimeSrcUiWatchdogTests.disarm_waits_for_an_interrupt_in_progress ();
    CodeModeRuntimeSrcUiWorkersTests.missing_engine_fails_only_its_instance ();
    CodeModeRuntimeSrcUiWorkersTests.close_waits_for_the_last_queued_turn ();
    CodeModeRuntimeSrcUiWorkersTests.input_overload_closes_only_the_busy_instance ();
    CodeModeRuntimeTestsArraySort.array_sort_preserves_element_kinds_after_comparator_mutation ();
    CodeModeRuntimeTestsJit.code_mode_runs_with_jit_disabled ();
    CodeModeRuntimeTestsSettled.assert_output ();
    CodeModeRuntimeTestsSettled.preserves_settlement_order_before_and_during_iteration ();
    CodeModeRuntimeTestsSettled.accepts_iterables_values_thenables_and_duplicate_promises ();
    CodeModeRuntimeTestsSettled.preserves_map_keys_and_completes_empty_inputs ();
    CodeModeRuntimeTestsSettled.awaits_each_callback_including_rejected_inputs ();
    CodeModeRuntimeTestsSettled.propagates_callback_errors_and_closes_early_iterations ();
    CodeModeRuntimeTestsSettled.preserves_identity_of_keys_values_and_rejections ();
    CodeModeRuntimeTestsSettled.terminates_helpers_waiting_for_unsettled_inputs ();
    CodeModeRuntimeTestsToolPreloads.preloads_follow_the_session_and_the_current_cells_tool_binding ();
    CodeModeRuntimeTestsToolPreloads.preload_requires_one_binding_with_the_exact_dispatch_identity ();
    CodeModeRuntimeTestsToolPreloads.preload_compile_and_execution_failures_are_bounded_cell_errors () ]
let total_steps =
  List.fold_left
    (fun acc s -> acc + List.length s.steps) 0 all_scenarios
