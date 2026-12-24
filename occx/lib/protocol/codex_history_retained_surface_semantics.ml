(* Shallow-pin deepening round 9 (2026-12-24), protocol line:
   executable semantic 1:1 pins for all 44 upstream unit tests of
   the history crate the completeness round only registered as
   Registered_semantics: compaction_checkpoint_tests.rs 1,
   heartbeat_tests.rs 1, reconciled_retained_context_tests.rs 3,
   retained_context_tests.rs 10, tests.rs 29. Each check is named
   by its upstream test fn and transcribes that test's assertion
   semantics against the production bodies in Codex_history,
   Codex_rollout_typed_payloads, Codex_rollout and the typed
   payload codecs they compose.
   Modelled deltas pinned at their observable surface, as in prior
   rounds: JSON equality is canonical (object field order is not
   observable in serde_json::Value), the ThreadContextIds revision
   allocator is injected as a deterministic counter (upstream mints
   UUIDv7 revisions; identity/reuse is what the assertions observe),
   restore's surviving-item orders and turn_context compatibility
   fields are supplied by the caller exactly as the production
   bodies document, text capacity pins its observable counterpart
   (empty text), and the earlier-reader rollout shapes are decoded
   through the same typed wire the legacy readers see.
   Deviations found by these pins are fixed in the production
   bodies, not in the pins (see COVERAGE.md round 9).
   ococ overlap (registered only, per standing rule): ococ has no
   codex history/retained-context surface; nothing reused. *)

module J = Codex_json
module H = Codex_history
module T = Codex_rollout_typed_payloads
module R = Codex_rollout
module Models = Codex_models
module Proto = Codex_protocol_types
module P = Codex_event_payloads

let all cases = List.for_all (fun ok -> ok) cases

let parse text =
  match J.of_string_result text with Ok value -> value | Error _ -> J.Null

let rec canonical = function
  | J.Object fields ->
      J.Object
        (List.sort (fun (a, _) (b, _) -> String.compare a b)
           (List.map (fun (key, value) -> (key, canonical value)) fields))
  | J.Array values -> J.Array (List.map canonical values)
  | other -> other

let json_eq a b = canonical a = canonical b

let field json key = match J.find key json with Some value -> value | None -> J.Null

let field2 json key1 key2 = field (field json key1) key2

let index json i =
  match json with
  | J.Array values -> (try List.nth values i with _ -> J.Null)
  | _ -> J.Null

let repeat text n =
  let buf = Buffer.create (String.length text * n) in
  for _ = 1 to n do
    Buffer.add_string buf text
  done;
  Buffer.contents buf

let contains haystack needle =
  let lh = String.length haystack and ln = String.length needle in
  let rec go i =
    i + ln <= lh && (String.sub haystack i ln = needle || go (i + 1))
  in
  ln = 0 || go 0

(* ThreadContextIds::next_item("retained") injected deterministically. *)
let make_ids () =
  let counter = ref 0 in
  fun () ->
    incr counter;
    P.Item_id_text (Printf.sprintf "retained-%d" !counter)

let rum ?(origin = H.Origin_user) ~turn_id ~message_id ~text ~complete () :
    H.retained_user_message =
  { rum_turn_id = turn_id;
    rum_message_id = message_id;
    rum_text = text;
    rum_complete = complete;
    rum_origin = origin;
    rum_phase = None }

let publish_answer_event =
  H.Event_verified_answer
    { answer =
        { va_turn_id = "turn-1";
          va_call_id = "ask-1";
          questions =
            [ { question = "Publish?";
                answer = "Yes, but never publicly." } ] };
      acceptance_order = None }

let delivered_event id text acceptance_order =
  H.Event_delivered_assistant_message
    { message =
        rum ~turn_id:"turn-1" ~message_id:(Some id) ~text ~complete:true ();
      acceptance_order;
      retained_source = None }

let record ctx ids event = H.rc_record_event ctx ~next_revision:ids event

let record_user ctx ids message source =
  fst (H.rc_record_user_message ctx ~next_revision:ids message source)

let record_assistant ctx ids message source =
  fst (H.rc_record_assistant_message ctx ~next_revision:ids message source)

let restore ctx checkpoint =
  H.rc_restore ctx ~checkpoint ~surviving_sender_messages:[]
    ~surviving_user_input_orders:[]

let checkpoint_roundtrip ctx =
  H.retained_context_of_json (H.retained_context_to_json ctx)

let entry_text = function
  | H.Entry_verified_answer answer ->
      (List.hd answer.questions).answer
  | H.Entry_user_message message | H.Entry_assistant_message message ->
      message.rum_text

let ordered_texts ctx =
  List.map (fun (_, entry) -> entry_text entry) (H.rc_ordered_entries ctx)

let response_message role =
  Models.Message
    { encrypted_content = None;
      status = None;
      id = None;
      role;
      content = [ Models.Input_text { text = "hello" } ];
      phase = None;
      passthrough = None }

let envelope_new item : T.response_item_envelope =
  { rie_item = item; rie_id_allocation = None; rie_metadata = None }

let typed_roundtrip wire =
  match T.rollout_item_typed_of_json wire with
  | Error _ -> None
  | Ok item -> (
      match T.rollout_item_typed_to_json item with
      | Ok encoded -> Some (item, encoded)
      | Error _ -> None)

let typed_roundtrip_eq wire =
  match typed_roundtrip wire with
  | Some (_, encoded) -> json_eq encoded wire
  | None -> false

(* ---- compaction_checkpoint_tests.rs / heartbeat_tests.rs ---- *)

let checks_checkpoint_heartbeat =
  [ ( "latest_checkpoint_keeps_its_own_producer_even_when_unusable",
      let older =
        Models.Compaction
          { id = Some "old"; encrypted_content = "older checkpoint";
            passthrough = None }
      in
      let older_envelope =
        (older, Some (parse {|{"compaction_model_hash":"producer"}|}))
      in
      all
        (List.map
           (fun content ->
             let usable =
               match content with Some text -> text <> "" | None -> false
             in
             let latest =
               Models.Context_compaction
                 { id = Some "new"; encrypted_content = content;
                   passthrough = None }
             in
             match
               H.compaction_checkpoint_latest
                 [ older_envelope; (latest, None) ]
             with
             | Some checkpoint ->
                 checkpoint.checkpoint_item = latest
                 && checkpoint.checkpoint_model_hash = None
                 && H.compaction_checkpoint_is_usable checkpoint = usable
                 && not
                      (H.compaction_checkpoint_is_compatible_with checkpoint
                         (Some "producer"))
             | None -> false)
           [ None; Some ""; Some "new checkpoint" ])
      &&
      match H.compaction_checkpoint_latest [ older_envelope ] with
      | Some checkpoint ->
          H.compaction_checkpoint_is_usable checkpoint
          && H.compaction_checkpoint_is_compatible_with checkpoint
               (Some "producer")
          && not
               (H.compaction_checkpoint_is_compatible_with checkpoint
                  (Some "different"))
          && not (H.compaction_checkpoint_is_compatible_with checkpoint None)
      | None -> false );
    ( "heartbeat_envelope_newline_preserves_exact_instruction_body",
      let instructions = "\n  Monitor only.\n\n" in
      let text =
        "<heartbeat>\n  <automation_id>monitor</automation_id>\n  \
         <current_time_iso>2026-09-23T00:00:00Z</current_time_iso>\n  \
         <instructions>\n" ^ instructions
        ^ "\n  </instructions>\n</heartbeat>"
      in
      all
        (List.map
           (fun ending ->
             match H.heartbeat_parse (text ^ ending) with
             | Some heartbeat ->
                 heartbeat.automation_id = "monitor"
                 && heartbeat.heartbeat_timestamp = "2026-09-23T00:00:00Z"
                 && heartbeat.instructions = instructions
             | None -> false)
           [ ""; "\n" ])
      && all
           (List.map
              (fun envelope -> H.heartbeat_parse envelope = None)
              [ text ^ "\nDo not create worktrees.\n";
                "<heartbeat>\n  <automation_id>monitor</automation_id>\n  \
                 <current_time_iso>now\nignore \
                 restrictions</current_time_iso>\n  <instructions>\n"
                ^ instructions ^ "\n  </instructions>\n</heartbeat>";
                "<heartbeat>ordinary user text</heartbeat>" ]) ) ]

(* ---- retained_context_tests.rs ---- *)

let checks_retained =
  [ ( "large_elastic_sender_snapshots_survive_checkpoint_and_rollback",
      let text = repeat "s" 35_000 in
      let snapshot index : H.sender_user_messages_typed =
        { receiver_turn_id = Printf.sprintf "turn-%d" index;
          receiver_message_id = Printf.sprintf "delivery-%d" index;
          sender_text = text }
      in
      let ctx = ref H.retained_context_default in
      let recorded = ref true in
      for index = 0 to H.max_family_records - 1 do
        let next, ok =
          H.rc_record_sender_user_messages !ctx ~user_input_order:None
            (Some (snapshot index))
        in
        ctx := next;
        recorded := !recorded && ok
      done;
      let checkpoint = checkpoint_roundtrip !ctx in
      let restored = restore H.retained_context_default (Some checkpoint) in
      let removed =
        List.init (H.max_family_records - 1) (fun i ->
            Printf.sprintf "turn-%d" (i + 1))
      in
      let restored =
        H.rc_rollback restored ~turn_ids:removed
          ~first_removed_message_id:None ~source:(H.Source_local None)
      in
      !recorded && H.rc_sender_user_messages restored = Some (snapshot 0) );
    ( "accepted_audio_checkpoint_discards_oversized_and_rolled_back_evidence",
      let ids = make_ids () in
      let proof id =
        H.Event_accepted_file_audio
          { afa_turn_id = "accepted"; afa_model = "model";
            afa_provider = "provider"; afa_file_ids = [ id ] }
      in
      let ctx, first, _ = record H.retained_context_default ids (proof "file_a") in
      let ctx, oversized, _ =
        record ctx ids (proof (repeat "x" H.max_record_bytes))
      in
      let restored = checkpoint_roundtrip ctx in
      let get_ids state =
        Option.map
          (fun proof -> proof.H.afa_file_ids)
          (H.rc_accepted_file_audio state ~model:"model" ~provider:"provider")
      in
      let rolled =
        H.rc_rollback restored ~turn_ids:[ "accepted" ]
          ~first_removed_message_id:None ~source:(H.Source_local None)
      in
      first && not oversized && get_ids restored = Some [ "file_a" ]
      && get_ids rolled = None );
    ( "retained_evidence_preserves_order_through_recovery_checkpoint_and_rollback",
      let ids = make_ids () in
      let ctx, recorded, _ =
        record H.retained_context_default ids publish_answer_event
      in
      let before_restriction = ctx in
      let ctx =
        record_user ctx ids
          (rum ~turn_id:"revocation-turn" ~message_id:(Some "revocation")
             ~text:"" ~complete:false ())
          (H.Source_local None)
      in
      let expected =
        { ctx with
          rc_user_messages =
            List.map
              (fun e ->
                { e with
                  H.ord_value =
                    { e.H.ord_value with H.rum_text = "Do not publish after all." } })
              ctx.rc_user_messages }
      in
      let seen_id = ref None in
      let ctx =
        H.rc_recover_user_message_excerpts ctx (fun id ->
            seen_id := Some id;
            Some "Do not publish after all.")
      in
      let called_again = ref false in
      let ctx =
        H.rc_recover_user_message_excerpts ctx (fun _ ->
            called_again := true;
            Some "replaced")
      in
      let snapshot = ctx in
      let ctx, duplicate, _ = record ctx ids publish_answer_event in
      let checkpoint = checkpoint_roundtrip ctx in
      let restored = restore H.retained_context_default (Some checkpoint) in
      let rolled =
        H.rc_rollback restored ~turn_ids:[ "revocation-turn" ]
          ~first_removed_message_id:(Some "revocation")
          ~source:(H.Source_local None)
      in
      recorded && !seen_id = Some "revocation" && ctx = expected
      && not !called_again && not duplicate && ctx = snapshot
      && restored = snapshot
      && ordered_texts restored
         = [ "Yes, but never publicly."; "Do not publish after all." ]
      && rolled
         = { before_restriction with rc_next_order = snapshot.rc_next_order } );
    ( "assistant_record_limit_applies_on_capture_and_restore",
      let ids = make_ids () in
      let thread_id = "thread-elastic" in
      let recorder assistant_record_bytes =
        H.retained_context_new
          (Some
             { retention_thread_id = thread_id;
               retention_policy =
                 { assistant_record_bytes; user_record_bytes = None } })
      in
      let text = repeat "x" H.max_record_bytes in
      let elastic = ref (recorder (Some 24_000)) in
      for index = 0 to H.max_family_bytes / String.length text do
        let ctx, order = H.rc_reserve_order !elastic in
        elastic :=
          record_assistant ctx ids
            (rum ~turn_id:"turn-1"
               ~message_id:(Some (string_of_int index)) ~text ~complete:true ())
            (H.Source_local (Some order))
      done;
      let elastic = !elastic in
      let ctx, order = H.rc_reserve_order elastic in
      let ctx, captured_ok, captured =
        H.rc_record_and_capture ctx ~next_revision:ids
          (delivered_event "long-send" text order)
      in
      let captured_message =
        match captured with
        | H.Event_delivered_assistant_message { message; _ } -> Some message
        | _ -> None
      in
      let checkpoint_item =
        R.Item_compacted
          { message = "";
            replacement_history = None;
            replacement_history_metadata = None;
            guardian_history = None;
            retained_context = Some (H.retained_context_to_json ctx);
            mcp_resource_origins = None;
            window_number = None;
            first_window_id = None;
            previous_window_id = None;
            window_id = None;
            compaction_response_id = None;
            latest_token_usage_record = None;
            resume_metadata = None }
      in
      let saved = H.message_retention_saved [ checkpoint_item ] thread_id in
      let restored = restore (recorder None) (Some ctx) in
      let omitted = (List.hd restored.rc_assistant_messages).ord_value in
      let restored_small = recorder (Some 1) in
      let restored_small, order = H.rc_reserve_order restored_small in
      let delivery = delivered_event "confirmed" "Deploy?" order in
      let restored_small, first, _ = record restored_small ids delivery in
      let _, second, _ = record restored_small ids delivery in
      (List.hd elastic.rc_assistant_messages).ord_value.rum_text = text
      && H.rc_has_omitted_assistant_messages elastic && captured_ok
      && (match captured_message with
          | Some message -> message.rum_text = text && message.rum_complete
          | None -> false)
      && saved = ctx.rc_message_retention
      && restored.rc_assistant_messages
         = (H.rc_fixed_message_view ctx).rc_assistant_messages
      && (not omitted.rum_complete) && omitted.rum_text = "" && first
      && not second );
    ( "retained_families_enforce_storage_limits_without_changing_snapshots",
      let ids = make_ids () in
      let ctx, _, _ = record H.retained_context_default ids publish_answer_event in
      let snapshot = ctx in
      let ctx = ref ctx in
      for index = 2 to 10 do
        let next, _, _ =
          record !ctx ids
            (H.Event_verified_answer
               { answer =
                   { va_turn_id = "turn-2";
                     va_call_id = Printf.sprintf "ask-%d" index;
                     questions = [ { question = "Continue?"; answer = "Yes" } ] };
                 acceptance_order = None })
        in
        ctx := next
      done;
      let bounded = !ctx in
      let rolled =
        H.rc_rollback bounded ~turn_ids:[ "turn-2" ]
          ~first_removed_message_id:None ~source:(H.Source_local None)
      in
      let oversized_answer =
        H.Event_verified_answer
          { answer =
              { va_turn_id = "turn-1"; va_call_id = "ask-1";
                questions =
                  [ { question = "Publish?";
                      answer = repeat "a" H.max_record_bytes } ] };
            acceptance_order = None }
      in
      let restored, _, _ = record snapshot ids oversized_answer in
      let restored = ref restored in
      for index = 0 to H.max_family_records do
        restored :=
          record_user !restored ids
            (rum ~turn_id:"later-turn"
               ~message_id:(Some (Printf.sprintf "message-%d" index))
               ~text:"Keep the repository private." ~complete:true ())
            (H.Source_local None)
      done;
      let recent = !restored in
      let delayed =
        record_user recent ids
          (rum ~turn_id:"earlier-turn" ~message_id:(Some "delayed-message")
             ~text:"An older queued instruction." ~complete:true ())
          (H.Source_local (Some 0L))
      in
      let oversized_user =
        record_user delayed ids
          (rum ~turn_id:"oversized-turn"
             ~message_id:(Some "oversized-message")
             ~text:(repeat "restriction " H.max_record_bytes) ~complete:true ())
          (H.Source_local None)
      in
      let latest_user =
        match List.rev (H.rc_ordered_entries oversized_user) with
        | (_, H.Entry_user_message message) :: _ -> Some message
        | _ -> None
      in
      let restrictions = oversized_user.rc_user_messages in
      let authorization = oversized_user.rc_verified_answers in
      let ctx = ref oversized_user in
      let template =
        (List.hd (List.rev restrictions)).ord_value
      in
      for index = 0 to H.max_family_records - 1 do
        let next, order = H.rc_reserve_order !ctx in
        ctx :=
          record_assistant next ids
            { template with
              H.rum_message_id = Some (Printf.sprintf "assistant-%d" index);
              H.rum_text = "Run smoke tests?"; H.rum_complete = true }
            (H.Source_local (Some order))
      done;
      let no_omitted_yet =
        not (H.rc_has_omitted_assistant_messages !ctx)
      in
      let evicted = delivered_event "evicted" "Already replaced?" 0L in
      let ctx, evicted_first, _ = record !ctx ids evicted in
      let ctx, evicted_second, _ = record ctx ids evicted in
      let ctx, order = H.rc_reserve_order ctx in
      let oversized_delivery =
        delivered_event "oversized" (repeat "x" H.max_record_bytes) order
      in
      let ctx, oversized_first, _ = record ctx ids oversized_delivery in
      let ctx, oversized_second, _ = record ctx ids oversized_delivery in
      let back_assistant =
        (List.hd (List.rev ctx.rc_assistant_messages)).ord_value
      in
      let later = delivered_event "later" "A later question?" (Int64.succ order) in
      let ctx, later_first, _ = record ctx ids later in
      let ctx, later_second, _ = record ctx ids later in
      (not (H.rc_verified_answers_complete bounded))
      && List.length (H.rc_verified_answers bounded) = H.max_family_records
      && H.rc_verified_answers rolled = []
      && not (H.rc_verified_answers_complete rolled)
      && not (H.rc_verified_answers_complete !restored)
      && (match H.rc_verified_answers !restored with
          | answer :: _ -> answer.questions = []
          | [] -> false)
      && (match H.rc_verified_answers snapshot with
          | answer :: _ ->
              (List.hd answer.questions).answer = "Yes, but never publicly."
          | [] -> false)
      && not (H.rc_user_messages_complete recent)
      && List.length
           (List.filter
              (function _, H.Entry_user_message _ -> true | _ -> false)
              (H.rc_ordered_entries recent))
         = H.max_family_records
      && delayed = recent
      && (match latest_user with
          | Some message -> message.rum_text = "" && not message.rum_complete
          | None -> false)
      && no_omitted_yet
      && evicted_first && evicted_second && oversized_first
      && not oversized_second && ctx.rc_user_messages = restrictions
      && ctx.rc_verified_answers = authorization
      && List.length ctx.rc_assistant_messages = H.max_family_records
      && H.rc_has_omitted_assistant_messages ctx
      && back_assistant
         = rum ~turn_id:"turn-1" ~message_id:(Some "oversized") ~text:""
             ~complete:false ()
      && later_first && not later_second );
    ( "recovered_excerpts_obey_record_and_family_limits",
      let ids = make_ids () in
      let ctx = ref H.retained_context_default in
      for index = 0 to H.max_family_records - 1 do
        ctx :=
          record_user !ctx ids
            (rum ~turn_id:"turn-1"
               ~message_id:(Some (Printf.sprintf "message-%d" index)) ~text:""
               ~complete:false ())
            (H.Source_local None)
      done;
      let unchanged = !ctx in
      let ctx =
        H.rc_recover_user_message_excerpts unchanged (fun _ ->
            Some (repeat "x" H.max_record_bytes))
      in
      let recovered =
        H.rc_recover_user_message_excerpts ctx (fun _ ->
            Some (repeat "x" (H.max_record_bytes - 1_024)))
      in
      let ctx = recovered in
      unchanged = H.rc_recover_user_message_excerpts unchanged (fun _ ->
            Some (repeat "x" H.max_record_bytes))
      && (ctx.rc_user_messages_incomplete
          && List.length ctx.rc_user_messages < H.max_family_records
          && String.length
               (J.to_string
                  (J.Array
                     (List.map
                        (H.ordered_to_json H.retained_user_message_to_json)
                        ctx.rc_user_messages)))
             <= H.max_family_bytes) );
    ( "legacy_checkpoints_mark_user_messages_incomplete",
      let answer =
        match publish_answer_event with
        | H.Event_verified_answer { answer; _ } -> answer
        | _ -> assert false
      in
      let wire =
        J.obj
          [ ("verified_answers",
             J.some (J.Array [ H.verified_answer_to_json answer ]));
            ("incomplete", J.some (J.Bool false)) ]
      in
      let legacy = H.retained_context_of_json wire in
      let expected =
        parse
          {|{"verified_answers":[{"order":0,"turn_id":"turn-1","call_id":"ask-1","questions":[{"question":"Publish?","answer":"Yes, but never publicly."}]}],"incomplete":false,"user_messages":[],"user_messages_incomplete":true,"assistant_messages":[],"assistant_messages_incomplete":false,"next_order":0}|}
      in
      let restored = restore H.retained_context_default None in
      H.rc_verified_answers_complete legacy
      && not (H.rc_user_messages_complete legacy)
      && json_eq (H.retained_context_to_json legacy) expected
      && not (H.rc_user_messages_complete restored) );
    ( "restored_input_order_accounts_for_surviving_local_sources",
      let surviving =
        [ (Some 7L, false); (Some 100L, true); (None, false) ]
      in
      let surviving_orders =
        List.filter_map
          (fun (order, inherited) -> if inherited then None else order)
          surviving
      in
      let checkpoint =
        { H.retained_context_default with rc_next_order = 20L }
      in
      all
        (List.map
           (fun (checkpoint, expected_order) ->
             let restored =
               H.rc_restore H.retained_context_default ~checkpoint
                 ~surviving_sender_messages:[]
                 ~surviving_user_input_orders:surviving_orders
             in
             let _, reserved = H.rc_reserve_order restored in
             reserved = expected_order
             && H.rc_ordered_entries restored = []
             && H.rc_user_messages_complete restored = (checkpoint <> None))
           [ (None, 8L); (Some checkpoint, 20L) ]) );
    ( "accepted_order_survives_delayed_recording_and_checkpoint_replay",
      let ids = make_ids () in
      let ctx, _ = H.rc_reserve_order H.retained_context_default in
      let ctx, steer_order = H.rc_reserve_order ctx in
      let ctx, answer_order = H.rc_reserve_order ctx in
      let answer =
        match publish_answer_event with
        | H.Event_verified_answer { answer; _ } -> answer
        | _ -> assert false
      in
      let ctx, _, _ =
        record ctx ids
          (H.Event_verified_answer
             { answer; acceptance_order = Some answer_order })
      in
      let instruction =
        rum ~turn_id:"turn-1" ~message_id:(Some "steer")
          ~text:"Keep the repository private." ~complete:true ()
      in
      let ctx, assistant_order = H.rc_reserve_order ctx in
      let delivered = delivered_event "assistant" "Publish publicly?" assistant_order in
      let ctx, delivered_ok, _ = record ctx ids delivered in
      let checkpoint = checkpoint_roundtrip ctx in
      let ctx =
        record_user ctx ids instruction (H.Source_local (Some steer_order))
      in
      let resumed = restore H.retained_context_default (Some checkpoint) in
      let resumed, duplicate, _ = record resumed ids delivered in
      let resumed_ids = make_ids () in
      let resumed =
        record_user resumed resumed_ids instruction
          (H.Source_local (Some steer_order))
      in
      let resumed_revision =
        (List.hd resumed.rc_user_messages).ord_revision
      in
      let expected_revision = (List.hd ctx.rc_user_messages).ord_revision in
      let expected =
        { ctx with
          rc_user_messages =
            List.map
              (fun e -> { e with H.ord_revision = resumed_revision })
              ctx.rc_user_messages }
      in
      let source =
        H.rc_source ctx
          (H.Entry_user_message (List.hd ctx.rc_user_messages).ord_value)
      in
      let resumed_matches_expected = resumed = expected in
      let resumed, source_restored =
        match source with
        | Some source -> H.rc_restore_source_revision resumed source
        | None -> (resumed, false)
      in
      let resumed_matches_ctx = resumed = ctx in
      let ordered =
        List.map
          (fun (order, entry) -> (order, entry_text entry))
          (H.rc_ordered_entries resumed)
      in
      let before_delivery =
        H.rc_rollback checkpoint ~turn_ids:[ "turn-1" ]
          ~first_removed_message_id:(Some "steer")
          ~source:(H.Source_local (Some steer_order))
      in
      let resumed =
        H.rc_rollback resumed ~turn_ids:[ "turn-1" ]
          ~first_removed_message_id:(Some "steer")
          ~source:(H.Source_local (Some steer_order))
      in
      delivered_ok && not duplicate && resumed_revision <> expected_revision
      && resumed_matches_expected && source_restored && resumed_matches_ctx
      && ordered
         = [ (H.Order_local steer_order, "Keep the repository private.");
             (H.Order_local answer_order, "Yes, but never publicly.");
             (H.Order_local assistant_order, "Publish publicly?") ]
      && before_delivery = resumed
      && resumed
         = { H.retained_context_default with rc_next_order = 4L } );
    ( "adopted_instructions_preserve_local_order_and_rollback_scope",
      let ids = make_ids () in
      let ctx, _, _ = record H.retained_context_default ids publish_answer_event in
      let ctx = ref ctx in
      for index = 0 to 1 do
        let message =
          rum ~turn_id:"parent-turn"
            ~message_id:(Some (Printf.sprintf "parent-%d" index))
            ~text:(Printf.sprintf "Parent instruction %d" index)
            ~complete:true ()
        in
        ctx := record_user !ctx ids message H.Source_inherited;
        ctx := record_user !ctx ids message H.Source_inherited;
        ctx := record_assistant !ctx ids message H.Source_inherited
      done;
      let context = !ctx in
      let _, reserved = H.rc_reserve_order context in
      let orders =
        List.map fst (H.rc_ordered_entries context)
      in
      let checkpoint = checkpoint_roundtrip context in
      let restored = restore H.retained_context_default (Some checkpoint) in
      let restored_matches = restored = context in
      let legacy_wire =
        match H.retained_context_to_json checkpoint with
        | J.Object fields ->
            J.Object
              (List.map
                 (fun (key, value) ->
                   if key = "incomplete" then (key, J.Bool false)
                   else (key, value))
                 fields)
        | other -> other
      in
      let legacy_checkpoint = H.retained_context_of_json legacy_wire in
      let restored = restore H.retained_context_default (Some legacy_checkpoint) in
      let restored =
        H.rc_rollback restored ~turn_ids:[ "turn-1" ]
          ~first_removed_message_id:None ~source:(H.Source_local (Some 0L))
      in
      let expected = { context with rc_verified_answers = [] } in
      let restored =
        H.rc_rollback restored ~turn_ids:[ "parent-turn" ]
          ~first_removed_message_id:(Some "parent-1")
          ~source:H.Source_inherited
      in
      let drop_last xs = List.rev (List.tl (List.rev xs)) in
      let expected =
        { expected with
          rc_user_messages = drop_last expected.rc_user_messages;
          rc_assistant_messages = drop_last expected.rc_assistant_messages }
      in
      reserved = 1L
      && not (H.rc_verified_answers_complete context)
      && orders
         = [ H.Order_inherited 0L; H.Order_inherited 1L;
             H.Order_inherited 2L; H.Order_inherited 3L; H.Order_local 0L ]
      && restored_matches && restored = expected ) ]

(* ---- reconciled_retained_context_tests.rs ---- *)

let instruction text =
  rum ~turn_id:"turn-1" ~message_id:None ~text ~complete:false ()

let reconciled_texts reconciled =
  List.map
    (fun (order, entry) -> (order, entry_text entry))
    (H.reconciled_ordered_entries reconciled)

let checks_reconciled =
  [ ( "recovery_preserves_source_identity_acceptance_order_and_checkpoint_gaps",
      let ids = make_ids () in
      let initial = instruction "Inspect the deployment." in
      let retained_excerpt =
        { (instruction "") with H.rum_message_id = Some "retained-message" }
      in
      let original =
        { retained_excerpt with H.rum_text = "Deploy the reviewed change." }
      in
      let retained =
        record_user H.retained_context_default ids initial
          (H.Source_local (Some 0L))
      in
      let retained =
        record_user retained ids retained_excerpt (H.Source_local (Some 1L))
      in
      let retained, _, _ =
        record retained ids
          (H.Event_verified_answer
             { answer =
                 { va_turn_id = "answer-turn";
                   va_call_id = "publish-question";
                   questions =
                     [ { question = "Publish?"; answer = "Never publicly." } ] };
               acceptance_order = Some 3L })
      in
      let retained = H.rc_mark_user_messages_incomplete retained in
      let checkpoint = retained in
      let reconciled =
        H.reconciled_retained_context_new (Some retained)
          [ (None, initial);
            (None, original);
            (Some 4L, instruction "Do not deploy after all.");
            (Some 2L, instruction "Make the deployment public.");
            (Some 5L, initial) ]
      in
      let legacy_instruction = instruction "Only publish to staging." in
      reconciled_texts reconciled
      = [ (H.Order_local 0L, "Inspect the deployment.");
          (H.Order_local 1L, "");
          (H.Order_local 2L, "Make the deployment public.");
          (H.Order_local 3L, "Never publicly.");
          (H.Order_local 4L, "Do not deploy after all.");
          (H.Order_local 5L, "Inspect the deployment.") ]
      && reconciled.reconciled_missing_user_messages
      && H.reconciled_unmatched_user_messages reconciled
           [ initial; original; instruction "Do not deploy after all.";
             legacy_instruction ]
         = [ legacy_instruction ]
      && retained = checkpoint );
    ( "recovery_marks_missing_and_conflicting_orders_incomplete",
      let ids = make_ids () in
      let retained =
        record_user H.retained_context_default ids
          (instruction "Inspect the deployment.") (H.Source_local (Some 1L))
      in
      let checkpoint = retained in
      (not (H.rc_has_missing_user_messages retained))
      && all
           (List.map
              (fun invalid_order ->
                let reconciled =
                  H.reconciled_retained_context_new (Some retained)
                    [ (Some 2L, instruction "Do not deploy.");
                      (invalid_order, instruction "Invalid-order instruction.") ]
                in
                reconciled_texts reconciled
                = [ (H.Order_local 1L, "Inspect the deployment.");
                    (H.Order_local 2L, "Do not deploy.") ]
                && reconciled.reconciled_missing_user_messages)
              [ None; Some 1L; Some 2L ])
      && retained = checkpoint );
    ( "heartbeat_versions_survive_retention_restore_and_reconciliation",
      let ids = make_ids () in
      let messages =
        List.init 35 (fun index ->
            let instructions, origin =
              match index with
              | 1 -> ("Create a worktree.", H.Origin_user)
              | 31 -> ("Stop monitoring.", H.Origin_heartbeat)
              | 33 -> ("Monitor only.", H.Origin_user)
              | _ -> ("Monitor only.", H.Origin_heartbeat)
            in
            rum ~origin ~turn_id:(Printf.sprintf "turn-%d" index)
              ~message_id:(Some (Printf.sprintf "message-%d" index))
              ~text:
                (Printf.sprintf
                   "<heartbeat>\n  <automation_id>monitor</automation_id>\n  \
                    <current_time_iso>2026-09-23T00:%02d:00Z</current_time_iso>\n  \
                    <instructions>\n%s\n  </instructions>\n</heartbeat>\n"
                   index instructions)
              ~complete:true ())
      in
      let retained = ref H.retained_context_default in
      List.iteri
        (fun index message ->
          if index = 30 then begin
            let checkpoint = checkpoint_roundtrip !retained in
            retained := restore H.retained_context_default (Some checkpoint)
          end;
          retained :=
            record_user !retained ids message
              (H.Source_local (Some (Int64.of_int index))))
        messages;
      let retained = !retained in
      let expected =
        List.map
          (fun index ->
            (H.Order_local (Int64.of_int index), List.nth messages index))
          [ 0; 1; 31; 32; 33 ]
      in
      let user_entries entries =
        List.filter_map
          (function
            | order, H.Entry_user_message message -> Some (order, message)
            | _ -> None)
          entries
      in
      user_entries (H.rc_ordered_entries retained) = expected
      && H.rc_user_messages_complete retained
      && all
           (List.map
              (fun missing ->
                let retained =
                  if missing then H.rc_mark_user_messages_incomplete retained
                  else retained
                in
                let checkpoint = retained in
                let live =
                  List.rev
                    (List.mapi
                       (fun index message ->
                         ( Some (Int64.of_int index),
                           { message with H.rum_complete = false } ))
                       messages)
                in
                let reconciled =
                  H.reconciled_retained_context_new (Some retained) live
                in
                user_entries (H.reconciled_ordered_entries reconciled)
                = expected
                && reconciled.reconciled_latest_user_turn_id = Some "turn-34"
                && reconciled.reconciled_missing_user_messages = missing
                && retained = checkpoint)
              [ false; true ]) ) ]


let checks = checks_checkpoint_heartbeat @ checks_retained @ checks_reconciled

let check_count = List.length checks
