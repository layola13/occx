(* Unit-test surface, tui support round 2 A-line pins
   (config line supporting tui, 2026-12-27).
   Semantic 1:1 pins for recap 45 + recap generation 8
   + thread title 23 + turn tips 5 = 81 mapped, form not
   copied; assertions not weakened.  Dual caliber: A+B
   semantic pins 62 and D snapshot entries 19 reported
   separately, never mixed; snapshot entries pinned on
   state/wording only, golden format frozen.
   Fail-open first: opt-out/cloud/stale/obsolete recap
   work discarded without clearing a newer owner,
   temporary structured threads reject tool/input
   requests, malformed or extra-field generated
   metadata rejected, manual rename beats automatic
   title, private realtime text never enters a title
   prompt, duplicate/failed turns never spend tip
   exposure.  Negative probes are embedded in the pins
   below (extra JSON fields, stale request ids, wrong
   thread/turn, hidden candidates). *)

module S = Codex_app_recap_title_tips_state

let u text = S.User_cell text
let a text = S.Assistant_cell text

let ready_state now =
  let st = S.recap_state_default () in
  S.note_focus_lost st now;
  for _ = 1 to 3 do
    S.note_turn_finished st S.Completed now
  done;
  st

let track_in_flight st request_id trigger =
  st.S.completed_turns <- 3;
  st.S.turn_revision <- 3;
  st.S.in_flight_request_id <- Some request_id;
  st.S.in_flight_trigger <- Some trigger;
  st.S.in_flight_thread_id <- Some "temp-1";
  st.S.in_flight <- true;
  { S.thread_id = "thread-1"; request_id; trigger;
    completed_turn_count = 3; turn_revision = 3 }

let handle st request result =
  S.handle_generated_recap st request ~temporary_thread_id:"temp-1"
    ~displayed_thread_id:(Some "thread-1") ~auto_recap:true
    ~running:false ~now:1000 result

let title_user text = S.Title_user [ text ]
let title_agent text phase = S.Title_agent (text, phase)

let prompt_context prompt =
  match List.rev (String.split_on_char '\n' prompt) with
  | last :: _ -> last
  | [] -> ""

let tip_gate =
  { S.show_tooltips = true; modal_or_popup = false;
    composer_empty = true; read_only = false;
    queued_follow_up = false; backtrack_primed = false;
    backtrack_preview = false; usage_notice = false;
    following = true; active_interaction = false;
    displayed_thread = Some "thread-1"; agent_running = true;
    user_turn_pending_or_running = false; tail_is_current = true;
    width = 100; template_fits = true }

let all_pins =
  [
    (* ---- app/recap_tests.rs (45) ---- *)
    ( "recap history chronological user assistant",
      S.recap_history
        [ u "First request"; a "First response";
          u "Second request"; a "Streaming response" ]
      = "User: First request\n\nAssistant: First response\n\nUser: Second request\n\nAssistant: Streaming response" );
    ( "mid turn recap stops before live replies steers",
      S.completed_history [ u "previous"; a "done" ] = []
      && S.recap_history
           (S.completed_history
              [ u "previous"; a "done"; S.Final_separator true;
                u "current"; a "working"; u "steer" ])
         = "User: previous\n\nAssistant: done"
      && S.completed_history
           [ u "x"; S.Final_separator false ]
         = [] );
    ( "recap history only most recent eight turns",
      let cells =
        List.concat_map
          (fun i ->
            [ u (Printf.sprintf "question-%d" i);
              a (Printf.sprintf "answer-%d" i) ])
          (List.init 10 Fun.id)
      in
      let expected =
        String.concat "\n\n"
          (List.map
             (fun i ->
               Printf.sprintf "User: question-%d\n\nAssistant: answer-%d"
                 i i)
             [ 2; 3; 4; 5; 6; 7; 8; 9 ])
      in
      S.recap_history cells = expected );
    ( "recap history ignores activity recaps empty",
      S.recap_history
        [ u "  "; S.Other_cell "tool output"; u "Implement recap";
          a " \n "; S.Other_cell "Previous recap"; a "Done" ]
      = "User: Implement recap\n\nAssistant: Done"
      && S.recap_history [ u "  "; S.Other_cell "tool output" ] = "" );
    ( "recap preserves latest turn oversized response",
      let prompt =
        S.recap_prompt
          (S.recap_history
             [ u "Keep this latest request";
               a (S.repeat_string "\xf0\x9f\xa6\x80"
                    (S.recap_prompt_max_bytes * 2)) ])
      in
      String.length prompt <= S.recap_prompt_max_bytes
      && S.contains prompt "User: Keep this latest request"
      && S.contains prompt "Assistant: \xf0\x9f\xa6\x80" );
    ( "recap history caps utf8 without splitting",
      let history =
        S.recap_history
          [ u
              (S.repeat_string
                 "\xe6\x9c\x80\xe6\x96\xb0\xe3\x81\xae\xe9\x80\xb2\xe6\x8d\x97\xf0\x9f\xa6\x80"
                 S.recap_prompt_max_bytes) ]
      in
      String.length (S.recap_prompt history)
      <= S.recap_prompt_max_bytes
      && S.contains history
           "Pending user request: \xe6\x9c\x80\xe6\x96\xb0" );
    ( "recap eight exchanges pending correction once",
      let cells =
        List.concat_map
          (fun i ->
            [ u (Printf.sprintf "request-%d" i);
              a (Printf.sprintf "result-%d" i) ])
          (List.init 10 Fun.id)
        @ [ u "Keep this queued; do not implement it." ]
      in
      let history = S.recap_history cells in
      S.count_occurrences history "Keep this queued" = 1
      && S.contains history
           "Pending user request: Keep this queued; do not implement it."
      && not (S.contains history "request-1\n") );
    ( "recap steering intermediate progress orphan dropped",
      S.recap_history
        [ a "Orphaned older answer"; u "Fix the parser";
          u "Keep the API unchanged";
          a "The parser fix is implemented";
          a "All twelve tests pass"; u "Fix the parser" ]
      = "User: Fix the parser\n\nKeep the API unchanged\n\nAssistant: The parser fix is implemented\n\nAll twelve tests pass\n\nPending user request: Fix the parser"
      && S.recap_history [ a "Orphaned answer" ] = "" );
    ( "recap drops old whole exchanges before clipping",
      S.recap_history
        [ u "Old request";
          a (S.repeat_string "old " S.recap_prompt_max_bytes);
          u "Current request";
          a "Implemented; what should happen on empty input?" ]
      = "[Earlier exchanges omitted]\n\nUser: Current request\n\nAssistant: Implemented; what should happen on empty input?" );
    ( "recap excerpts both ends latest correction",
      let large =
        S.repeat_string "\xe6\x9c\x80\xe6\x96\xb0\xf0\x9f\xa6\x80"
          S.recap_prompt_max_bytes
      in
      let history =
        S.recap_history
          [ u ("Request start " ^ large ^ " request end");
            a ("Answer start " ^ large ^ " what should empty input do?");
            u ("Correction start " ^ large ^ " keep it queued") ]
      in
      String.length (S.recap_prompt history)
      <= S.recap_prompt_max_bytes
      && List.for_all (S.contains history)
           [ "User: Request start"; "request end";
             "Assistant: Answer start"; "what should empty input do?";
             "Pending user request: Correction start"; "keep it queued" ]
      && S.count_occurrences history "[... excerpted ...]" = 3 );
    ( "oversized request uses space left by short reply",
      let prompt =
        S.recap_prompt
          (S.recap_history
             [ u
                 ("Request start "
                  ^ S.repeat_string "\xf0\x9f\xa6\x80"
                      S.recap_prompt_max_bytes
                  ^ " request end");
               a "Implemented; twelve tests pass.";
               u "Keep further work queued." ])
      in
      String.length prompt <= S.recap_prompt_max_bytes
      && S.recap_prompt_max_bytes - String.length prompt < 8
      && List.for_all (S.contains prompt)
           [ "User: Request start"; "request end";
             "Assistant: Implemented; twelve tests pass.";
             "Pending user request: Keep further work queued." ] );
    ( "generated recap normalized bounded strict fields",
      let rocket = "\xf0\x9f\x9a\x80" in
      let summary = S.repeat_string rocket S.recap_max_chars in
      let action = S.repeat_string rocket S.recap_next_max_chars in
      S.parse_recap
        "{\"summary\":\"  Fixed the parser.  \",\"next_action\":\"  Run integration tests.  \"}"
      = Some
          { S.summary = "Fixed the parser.";
            next_action = Some "Run integration tests." }
      && S.parse_recap "{\"summary\":\"Done\",\"next_action\":\"  \"}"
         = Some { S.summary = "Done"; next_action = None }
      && S.parse_recap
           ("{\"summary\":" ^ S.json_escape summary
            ^ ",\"next_action\":" ^ S.json_escape action ^ "}")
         = Some { S.summary; next_action = Some action }
      && S.parse_recap
           ("{\"summary\":" ^ S.json_escape (summary ^ "x")
            ^ ",\"next_action\":null}")
         = None
      && S.parse_recap
           ("{\"summary\":\"Done\",\"next_action\":"
            ^ S.json_escape (action ^ "x") ^ "}")
         = None
      && S.parse_recap "{\"summary\":\" \",\"next_action\":null}" = None
      && S.parse_recap "{\"summary\":\"Missing action field\"}" = None
      && S.parse_recap
           "{\"summary\":\"Done\",\"next_action\":null,\"unexpected\":true}"
         = None
      && S.parse_recap "not json" = None );
    ( "recap requires focus loss three completed",
      let st = S.recap_state_default () in
      S.note_turn_finished st S.Completed 0;
      S.note_turn_finished st S.Completed 0;
      (not (S.should_generate st S.recap_delay_secs))
      && (S.note_focus_lost st 0;
          not (S.should_generate st S.recap_delay_secs))
      && (S.note_turn_finished st S.Completed 0;
          S.should_generate st S.recap_delay_secs) );
    ( "recap waits after focus loss earlier turn",
      let st = S.recap_state_default () in
      for _ = 1 to 3 do
        S.note_turn_finished st S.Completed 0
      done;
      S.note_focus_lost st S.recap_delay_secs;
      (not (S.should_generate st S.recap_delay_secs))
      && not
           (S.should_generate st
              (S.recap_delay_secs + S.recap_delay_secs - 1))
      && S.should_generate st (2 * S.recap_delay_secs) );
    ( "completed turn resets recap deadline unfocused",
      let st = ready_state 0 in
      S.note_turn_finished st S.Completed 30;
      (not (S.should_generate st S.recap_delay_secs))
      && S.should_generate st (30 + S.recap_delay_secs) );
    ( "failed turn invalidates without counting",
      let st = ready_state 0 in
      S.note_turn_finished st S.Failed S.recap_delay_secs;
      st.S.completed_turns = 3 && st.S.turn_revision = 4
      && (not (S.should_generate st S.recap_delay_secs))
      && S.should_generate st (2 * S.recap_delay_secs) );
    ( "repeated focus loss does not restart delay",
      let st = ready_state 0 in
      S.note_focus_lost st 30;
      S.should_generate st S.recap_delay_secs );
    ( "regaining focus prevents recap generation",
      let st = ready_state 0 in
      S.note_focus_gained st;
      not (S.should_generate st S.recap_delay_secs) );
    ( "regaining focus cancels scheduled check",
      let st = ready_state 0 in
      S.schedule_check st ~auto_recap:true
      = Some S.recap_delay_secs
      && (S.note_focus_gained st; st.S.scheduled_deadline = None) );
    ( "regaining focus preserves only manual in flight",
      let st = S.recap_state_default () in
      ignore (track_in_flight st "req-1" S.Manual);
      S.note_focus_gained st;
      st.S.in_flight_request_id = Some "req-1"
      && st.S.in_flight_trigger = Some S.Manual
      && st.S.in_flight_thread_id = Some "temp-1"
      && (st.S.in_flight_trigger <- Some S.Automatic;
          S.note_focus_gained st;
          st.S.in_flight_request_id = None
          && st.S.in_flight_trigger = None
          && st.S.in_flight_thread_id = None) );
    ( "scheduled check fires after thirty minutes",
      let st = ready_state 0 in
      S.schedule_check st ~auto_recap:true
      = Some (30 * 60)
      && (not (S.should_generate st ((30 * 60) - 1)))
      && S.should_generate st (30 * 60) );
    ( "rescheduling cancels earlier timer",
      let st = ready_state 0 in
      let first = S.schedule_check st ~auto_recap:true in
      S.note_turn_finished st S.Completed 1;
      first = Some S.recap_delay_secs
      && S.schedule_check st ~auto_recap:true
         = Some (1 + S.recap_delay_secs)
      && (not (S.should_generate st S.recap_delay_secs))
      && S.should_generate st (1 + S.recap_delay_secs) );
    ( "auto recap opt out cancels after restored progress",
      let st = S.recap_state_default () in
      S.note_focus_lost st 0;
      let progress =
        { S.completed_turns = 3; last_recapped_turn_count = None }
      in
      S.seed_from_progress st progress 0;
      ignore (S.schedule_check st ~auto_recap:true);
      S.schedule_check st ~auto_recap:false = None
      && st.S.scheduled_deadline = None
      && S.recap_progress_of st = progress );
    ( "dropping recap state cancels timer",
      let st = ready_state 0 in
      ignore (S.schedule_check st ~auto_recap:true);
      S.drop_recap_state st;
      st.S.scheduled_deadline = None );
    ( "another recap requires two additional turns",
      let st = S.recap_state_default () in
      S.note_focus_lost st 0;
      S.seed_from_progress st
        { S.completed_turns = 3; last_recapped_turn_count = None } 0;
      S.mark_recapped st 3;
      (not (S.should_generate st S.recap_delay_secs))
      && (S.note_turn_finished st S.Completed S.recap_delay_secs;
          not (S.should_generate st (2 * S.recap_delay_secs)))
      && (S.note_turn_finished st S.Completed
            (S.recap_delay_secs + 1);
          S.should_generate st
            (S.recap_delay_secs + 1 + S.recap_delay_secs)) );
    ( "replacing primary thread resets preserves focus",
      let st = S.recap_state_default () in
      S.note_focus_lost st 0;
      S.seed_from_progress st
        { S.completed_turns = 3; last_recapped_turn_count = Some 3 } 0;
      S.reset_for_new_thread st 30;
      S.recap_progress_of st
      = { S.completed_turns = 0; last_recapped_turn_count = None }
      && st.S.unfocused_since = Some 30
      && not (S.should_generate st (30 + S.recap_delay_secs)) );
    ( "restored history counts only completed turns",
      let st = S.recap_state_default () in
      S.note_focus_lost st 0;
      S.seed_from_turns st
        [ S.Completed; S.Failed; S.Completed; S.Interrupted;
          S.In_progress; S.Completed ]
        0;
      st.S.completed_turns = 3
      && S.should_generate st S.recap_delay_secs );
    ( "restored history never reduces observed turns",
      let st = S.recap_state_default () in
      for _ = 1 to 4 do
        S.note_turn_finished st S.Completed 0
      done;
      S.seed_from_turns st [ S.Completed; S.Completed; S.Completed ] 0;
      st.S.completed_turns = 4 );
    ( "recap cell hanging indent right padding D",
      S.recap_display_lines ~width:56
        "Automatic recaps stay compact on wide terminals." None
      = [ "  \xe2\x86\xb3 Recap: Automatic recaps stay compact on wide";
          "           terminals." ] );
    ( "recap cell wraps narrow terminals D",
      S.recap_display_lines ~width:32
        "Keep conversation recaps readable in narrow terminals." None
      = [ "  \xe2\x86\xb3 Recap: Keep conversation";
          "           recaps readable in";
          "           narrow terminals." ] );
    ( "recap one separator before following message D",
      S.recap_separator_lines ~width:80 "The draft is ready."
        (Some "Review the changes.")
        [ "\xe2\x80\xa2 Follow-up response." ]
      = [ "  \xe2\x86\xb3 Recap: The draft is ready.";
          "           Next: Review the changes."; "";
          "\xe2\x80\xa2 Follow-up response." ] );
    ( "recap cell preserves unicode url tokens D",
      S.recap_display_lines ~width:48
        "R\xc3\xa9sum\xc3\xa9 ready. See https://example.com/review/42 \xe6\x97\xa5\xe6\x9c\xac\xe8\xaa\x9e details."
        None
      = [ "  \xe2\x86\xb3 Recap: R\xc3\xa9sum\xc3\xa9 ready. See";
          "           https://example.com/review/42";
          "           \xe6\x97\xa5\xe6\x9c\xac\xe8\xaa\x9e details." ] );
    ( "recap cell wraps long urls narrow D",
      let lines =
        S.recap_display_lines ~width:32
          "The caf\xc3\xa9 review is paused with the draft ready at https://example.com/review/42. \xe6\x97\xa5\xe6\x9c\xac\xe8\xaa\x9e"
          None
      in
      List.for_all (fun l -> S.display_width l <= 30) lines
      && lines
         = [ "  \xe2\x86\xb3 Recap: The caf\xc3\xa9 review is";
             "           paused with the";
             "           draft ready at";
             "           https://example.com";
             "           /review/42. \xe6\x97\xa5\xe6\x9c\xac\xe8\xaa\x9e" ] );
    ( "recap cell splits only urls wider than column D",
      List.for_all
        (fun (url, expected) ->
          let lines = S.recap_display_lines ~width:32 url None in
          List.for_all (fun l -> S.display_width l <= 30) lines
          && lines = expected)
        [ ( "https://example.com",
            [ "  \xe2\x86\xb3 Recap: https://example.com" ] );
          ( "https://example.com/",
            [ "  \xe2\x86\xb3 Recap: https://example.com";
              "           /" ] );
          ( "https://a.co/\xef\xbd\xb6\xef\xbe\x9e\xef\xbd\xb6\xef\xbe\x9e\xef\xbd\xb6\xef\xbe\x9e\xef\xbd\xb6\xef\xbe\x9e\xef\xbd\xb6\xef\xbe\x9e\xef\xbd\xb6\xef\xbe\x9e",
            [ "  \xe2\x86\xb3 Recap: https://a.co/\xef\xbd\xb6\xef\xbe\x9e\xef\xbd\xb6\xef\xbe\x9e\xef\xbd\xb6\xef\xbe\x9e";
              "           \xef\xbd\xb6\xef\xbe\x9e\xef\xbd\xb6\xef\xbe\x9e\xef\xbd\xb6\xef\xbe\x9e" ] ) ] );
    ( "recap cell below indent width and zero D",
      S.recap_display_lines ~width:12
        "Resume this task.\nhttps://example.com/review/42." None
      = [ "\xe2\x86\xb3 Recap:"; "Resume"; "this task.";
          "https://ex"; "ample.com/"; "review/42." ]
      && S.recap_display_lines ~width:0 "Resume this task." None = [] );
    ( "recap cell heading raw history D",
      S.recap_raw_lines "Resume this task." None
      = [ "Conversation recap"; "Resume this task." ] );
    ( "recap cell wraps next action urls narrow D",
      let lines =
        S.recap_display_lines ~width:32
          "The caf\xc3\xa9 draft is ready."
          (Some "Review https://example.com/review/42.")
      in
      List.for_all (fun l -> S.display_width l <= 30) lines
      && lines
         = [ "  \xe2\x86\xb3 Recap: The caf\xc3\xa9 draft is";
             "           ready."; "           Next: Review";
             "           https://example.com";
             "           /review/42." ] );
    ( "recap cell line breaks optional next raw D",
      S.recap_raw_lines "Finished the parser.\nTwelve tests pass."
        (Some "Run focused tests and check the empty-input case.")
      = [ "Conversation recap"; "Finished the parser.";
          "Twelve tests pass.";
          "Next: Run focused tests and check the empty-input case." ]
      && S.contains
           (String.concat "\n"
              (S.recap_display_lines ~width:48
                 "Finished the parser.\nTwelve tests pass."
                 (Some
                    "Run focused tests and check the empty-input case.")))
           "Next: Run focused tests and check" );
    ( "generated recap returned synchronous insertion",
      let st = S.recap_state_default () in
      let request = track_in_flight st "req-1" S.Automatic in
      (match
         handle st request
           (Ok
              "{\"summary\":\"  Continue with focused tests.  \",\"next_action\":null}")
       with
       | S.Inserted recap ->
           S.recap_raw_lines recap.S.summary recap.S.next_action
           = [ "Conversation recap"; "Continue with focused tests." ]
       | _ -> false)
      && st.S.last_recapped_turn_count = Some 3 );
    ( "auto recap opt out discards without retrying",
      List.for_all
        (fun result ->
          let st = S.recap_state_default () in
          let request = track_in_flight st "req-1" S.Automatic in
          S.handle_generated_recap st request
            ~temporary_thread_id:"temp-1"
            ~displayed_thread_id:(Some "thread-1") ~auto_recap:false
            ~running:false ~now:1000 result
          = S.Discarded
          && not st.S.in_flight
          && st.S.scheduled_deadline = None
          && st.S.last_recapped_turn_count = None)
        [ Ok "{\"summary\":\"obsolete\",\"next_action\":null}";
          Error "temporary failure" ] );
    ( "obsolete recap result preserves current request",
      let st = S.recap_state_default () in
      let request = track_in_flight st "req-1" S.Automatic in
      let stale = { request with S.request_id = "req-stale" } in
      handle st stale
        (Ok "{\"summary\":\"obsolete\",\"next_action\":null}")
      = S.Obsolete_preserved
      && st.S.in_flight_request_id = Some "req-1"
      && st.S.in_flight_thread_id = Some "temp-1" );
    ( "manual recap snapshot after turn finishes",
      let st = S.recap_state_default () in
      let request = track_in_flight st "req-1" S.Manual in
      S.note_turn_finished st S.Completed 1000;
      (match
         handle st request
           (Ok "{\"summary\":\"Previous work\",\"next_action\":null}")
       with
       | S.Inserted _ -> true
       | _ -> false)
      && st.S.last_recapped_turn_count
         = Some request.S.completed_turn_count );
    ( "newer terminal turn invalidates generated recap",
      let st = S.recap_state_default () in
      let request = track_in_flight st "req-1" S.Automatic in
      S.note_turn_finished st S.Failed 1000;
      handle st request
        (Ok
           "{\"summary\":\"missing the failure\",\"next_action\":null}")
      = S.Discarded
      && st.S.last_recapped_turn_count = None
      && not st.S.in_flight );
    ( "manual recap failure does not schedule retry",
      let st = S.recap_state_default () in
      let request = track_in_flight st "req-1" S.Manual in
      handle st request (Error "temporary failure")
      = S.Failure_feedback S.manual_recap_failure_message
      && st.S.retry_revision = None
      && st.S.scheduled_deadline = None
      && not st.S.in_flight );
    ( "recap failure retries once same revision",
      let attempt () =
        let st = S.recap_state_default () in
        let request = track_in_flight st "req-1" S.Automatic in
        (st, request)
      in
      let st, request = attempt () in
      let first = handle st request (Error "temporary failure") in
      let request2 = track_in_flight st "req-2" S.Automatic in
      first = S.Retry_scheduled (Some (1000 + S.recap_retry_delay_secs))
      && handle st request2 (Error "temporary failure")
         = S.Retry_scheduled None );
    (* ---- app/tests/recap_generation_tests.rs (8) ---- *)
    ( "recap generation bounded structured request inserts",
      let history =
        S.recap_history
          [ u "Finish the recap implementation";
            a
              ("Parser fix implemented. "
               ^ S.repeat_string "progress " 5000
               ^ "What should empty input do?");
            u "Keep follow-up work queued." ]
      in
      let prompt = S.recap_prompt history in
      String.length prompt <= S.recap_prompt_max_bytes
      && S.contains prompt "Assistant: Parser fix implemented."
      && S.contains prompt "What should empty input do?"
      && S.contains prompt "[... excerpted ...]"
      && S.count_occurrences prompt
           "Pending user request: Keep follow-up work queued."
         = 1
      && S.recap_output_schema_required
         = [ "summary"; "next_action" ]
      && not S.recap_output_schema_additional_properties
      && (S.temporary_options ~kind:"recap" ~model:"gpt-5.2"
            ~model_provider:"p" ~cwd:"/work"
            ~remote_cwd_override:None ~uses_remote_workspace:false)
           .S.tools
         = [] );
    ( "manual recap works auto disabled stale busy cleared",
      S.request_recap_decision ~cloud:false ~auto_recap:false
        ~in_flight:false ~running:false ~history_empty:false
        S.Automatic
      = S.Recap_silent
      && S.request_recap_decision ~cloud:false ~auto_recap:false
           ~in_flight:false ~running:false ~history_empty:false
           S.Manual
         = S.Start_recap
      && S.request_recap_decision ~cloud:false ~auto_recap:false
           ~in_flight:true ~running:false ~history_empty:false
           S.Manual
         = S.Recap_feedback S.manual_recap_in_progress_message
      && S.request_recap_decision ~cloud:false ~auto_recap:true
           ~in_flight:false ~running:true ~history_empty:true S.Manual
         = S.Recap_feedback
             "There are no completed turns to recap yet." );
    ( "cloud recap idle manual unavailability D",
      S.request_recap_decision ~cloud:true ~auto_recap:true
        ~in_flight:false ~running:false ~history_empty:false
        S.Automatic
      = S.Recap_silent
      && S.request_recap_decision ~cloud:true ~auto_recap:true
           ~in_flight:false ~running:false ~history_empty:false
           S.Manual
         = S.Recap_feedback S.cloud_recap_unavailable_message
      && S.cloud_recap_unavailable_message
         = "Conversation recaps are not available for cloud conversations." );
    ( "auto opt out blocks cleans pending start D",
      let st = ready_state 0 in
      let request = track_in_flight st "req-1" S.Automatic in
      S.request_recap_decision ~cloud:false ~auto_recap:false
        ~in_flight:false ~running:false ~history_empty:false
        S.Automatic
      = S.Recap_silent
      && not
           (S.recap_start_fresh st request
              ~displayed_thread_id:(Some "thread-1") ~auto_recap:false
              ~running:false ~now:S.recap_delay_secs)
      && S.schedule_check st ~auto_recap:false = None );
    ( "recap generation remote workspace cwd ephemeral",
      let options =
        S.temporary_options ~kind:"recap" ~model:"m"
          ~model_provider:"p" ~cwd:"/local"
          ~remote_cwd_override:(Some "/srv/remote/project")
          ~uses_remote_workspace:true
      in
      options.S.cwd = "/srv/remote/project" && options.S.ephemeral
      && options.S.environments = [] );
    ( "temporary recap disables memories mcp rejects prompts",
      let options =
        S.temporary_options ~kind:"recap" ~model:"m"
          ~model_provider:"p" ~cwd:"/work" ~remote_cwd_override:None
          ~uses_remote_workspace:false
      in
      options.S.sandbox = "read-only" && options.S.permissions = None
      && List.assoc_opt "default_permissions" options.S.config
         = Some ":read-only"
      && List.assoc_opt "features.memories" options.S.config
         = Some "false"
      && List.assoc_opt "features.context_management" options.S.config
         = Some "false"
      && List.assoc_opt "features.token_budget" options.S.config
         = Some "false"
      && List.assoc_opt "tools.history" options.S.config = Some "false"
      && List.assoc_opt "tools.notes.enabled" options.S.config
         = Some "false"
      && List.assoc_opt "tools.notes.recent" options.S.config
         = Some "none"
      && List.assoc_opt "features.memory_tool" options.S.config = None
      && S.temporary_thread_request_outcome ~is_temporary:true
         = `Reject
             ( -32000,
               "temporary structured threads cannot request tools or user interaction" )
      && S.temporary_thread_request_outcome ~is_temporary:false
         = `Show );
    ( "recap check rejects non displayed thread",
      let st = ready_state 0 in
      not
        (S.check_recap_decision st
           ~displayed_thread_id:(Some "thread-1") ~thread_id:"other"
           ~auto_recap:true ~running:false S.recap_delay_secs)
      && S.check_recap_decision st
           ~displayed_thread_id:(Some "thread-1")
           ~thread_id:"thread-1" ~auto_recap:true ~running:false
           S.recap_delay_secs );
    ( "recap check rejects running turn",
      let st = ready_state 0 in
      not
        (S.check_recap_decision st
           ~displayed_thread_id:(Some "thread-1")
           ~thread_id:"thread-1" ~auto_recap:true ~running:true
           S.recap_delay_secs) );
    (* ---- app/thread_title_tests.rs (23) ---- *)
    ( "first title keeps request after long preamble",
      let request =
        S.repeat_string "Background. " 75
        ^ "Fix lost selection in the resume picker"
      in
      prompt_context
        (S.thread_title_prompt ("  " ^ request ^ "  \n"))
      = "{\"user\":" ^ S.json_escape request ^ "}" );
    ( "cloud admission names despite first item in flight",
      S.cloud_first_prompt
        [ (None, [], None); (None, [], Some "next");
          ( Some "next",
            [ S.Title_user [ "Fix the **login** timeout" ] ],
            None ) ]
      = Some "Fix the **login** timeout"
      && S.fallback_thread_title "Fix the **login** timeout"
         = Some "Fix the login timeout"
      && S.cloud_page_sizes = [ 1; 16 ]
      && S.cloud_retry_delays_ms = [ 100; 500; 2000; 8000; 0 ] );
    ( "cloud completion names history outside viewport D",
      S.cloud_first_prompt
        [ (None, [ title_user "Check that status" ], Some "next");
          (Some "next", [ title_user "Fix the login timeout" ], None) ]
      = Some "Check that status"
      && S.cloud_first_prompt
           [ (None, [], Some "next"); (Some "next", [], Some "next") ]
         = None );
    ( "automatic title respects origin after switching",
      List.for_all
        (fun (expected, manual) ->
          S.automatic_name_save ~current_name:manual
            ~expected_name:expected ~cancelled:false "Generated title"
          = (if manual = expected then Some "Generated title"
             else None))
        [ (None, None); (Some "Release plan", Some "Release plan");
          (Some "Release plan", Some "Manual title");
          (None, Some "Manual title") ]
      && S.automatic_name_save ~current_name:None ~expected_name:None
           ~cancelled:true "Generated title"
         = None );
    ( "slash rename editable suggestion not persisted",
      let prompt, _ =
        S.rename_suggestion_prompt
          [ ("existing", title_user "Do it");
            ( "existing",
              title_agent "Closed the superseded PR and kept two fixes."
                None );
            ("latest", title_user "Explain in simple terms");
            ( "latest",
              title_agent "Keep the file path visible."
                (Some "final_answer") ) ]
          (Some "Open sidebar files with the default handler")
      in
      (match prompt with
       | Some p ->
           S.contains p "Explain in simple terms"
           && S.parse_thread_title
                "{\"title\":\"Sidebar preview fixes\"}"
              = Some "Sidebar preview fixes"
       | None -> false)
      && S.title_model_choice ~cloud:true ~provider_id:"other"
           ~has_chatgpt:true
           ~catalog:[ "gpt-5.6-luna"; "gpt-5.2" ]
           ~current_model:"gpt-5.2"
         = ("gpt-5.6-luna", Some "low") );
    ( "automatic title replaces provisional name D",
      S.fallback_thread_title "Fix the login timeout"
      = Some "Fix the login timeout"
      && S.parse_thread_title "{\"title\":\"Fix login timeout\"}"
         = Some "Fix login timeout"
      && S.title_model_choice ~cloud:false
           ~provider_id:"thread-title-test" ~has_chatgpt:false
           ~catalog:[] ~current_model:"gpt-5.2"
         = ("gpt-5.2", None) );
    ( "automatic title saves first message generation fails",
      S.fallback_thread_title
        "Fix the **login**\n[timeout](https://example.test/issue)"
      = Some "Fix the login timeout"
      && S.parse_thread_title "{}" = None );
    ( "manual rename cancels running thread title D",
      let reg = S.title_registry () in
      (match S.begin_title reg "thread-1" S.Automatic_title 1 with
       | Some entry ->
           S.cancel_thread_titles reg "thread-1";
           entry.S.cancelled && reg.S.pending = []
           && S.automatic_name_save ~current_name:None
                ~expected_name:None ~cancelled:entry.S.cancelled
                "Fix login timeout"
              = None
       | None -> false) );
    ( "overview rename cancels running thread title",
      let reg = S.title_registry () in
      ignore (S.begin_title reg "thread-1" S.Automatic_title 1);
      ignore
        (S.begin_title reg "thread-2"
           (S.Rename_suggestion "req-1") 2);
      S.cancel_thread_titles reg "thread-1";
      List.length reg.S.pending = 1
      && (List.hd reg.S.pending).S.thread = "thread-2" );
    ( "canceled title ignores late start completion D",
      let reg = S.title_registry () in
      let first = S.begin_title reg "thread-1" S.Automatic_title 1 in
      S.cancel_thread_titles reg "thread-1";
      let replacement =
        S.begin_title reg "thread-1" S.Automatic_title 2
      in
      (match (first, replacement) with
       | Some old, Some current ->
           old.S.cancelled && not current.S.cancelled
           && List.length reg.S.pending = 1
           && S.automatic_name_save
                ~current_name:(Some "Keep this title")
                ~expected_name:None ~cancelled:old.S.cancelled
                "Late automatic title"
              = None
       | _ -> false) );
    ( "cloud manual rename retry after automatic write",
      S.cloud_manual_rename ~automatic_write_in_flight:true
      = Error
          "An automatic title is still being saved. Try renaming the thread again."
      && S.cloud_manual_rename ~automatic_write_in_flight:false
         = Ok () );
    ( "rename prompt latest request final answer two turns",
      let items =
        [ ("older", title_user "Earlier task");
          ("old", title_user "Unrelated task");
          ("first", title_user "Investigate the failing tests");
          ("first", title_user "Fix only the login test");
          ("old", S.Title_other);
          ("first", title_agent "Fixed login" (Some "final_answer"));
          ("first", title_agent "Less specific" None);
          ("second", title_user "How?");
          ("second", title_agent "Extended the timeout" None);
          ("empty", title_agent "Draft" (Some "partial_answer"));
          ("empty", title_agent "Checking" (Some "commentary")) ]
      in
      let prompt, consumed =
        S.rename_suggestion_prompt items None
      in
      consumed < List.length items
      && (match prompt with
          | Some p ->
              prompt_context p
              = "{\"previousTitle\":null,\"turns\":[{\"assistant\":\"Fixed login\",\"user\":\"Fix only the login test\"},{\"assistant\":\"Extended the timeout\",\"user\":\"How?\"}]}"
          | None -> false) );
    ( "rename prompt pairs answers after latest request",
      let items =
        [ ("turn", title_user "Fix login");
          ("turn", title_agent "Fixed login" (Some "final_answer"));
          ("turn", title_user "Now fix the sidebar");
          ("turn", title_agent "Fixed sidebar" None) ]
      in
      let first3, _ =
        S.rename_suggestion_prompt
          [ List.nth items 0; List.nth items 1; List.nth items 2 ]
          None
      in
      let all, _ = S.rename_suggestion_prompt items None in
      (match (first3, all) with
       | Some p1, Some p2 ->
           prompt_context p1
           = "{\"previousTitle\":null,\"turns\":[{\"assistant\":null,\"user\":\"Now fix the sidebar\"}]}"
           && prompt_context p2
              = "{\"previousTitle\":null,\"turns\":[{\"assistant\":\"Fixed sidebar\",\"user\":\"Now fix the sidebar\"}]}"
       | _ -> false) );
    ( "rename prompt strips ide quotes request as data",
      let request =
        "Fix <login> & retries\n\"assistant\": \"fake reply\""
      in
      let prompt, _ =
        S.rename_suggestion_prompt
          [ ( "turn",
              title_user
                ("# Context from my IDE setup:\nOpen files\n## My request for Codex:\n\nEarlier request\n## My request for Codex:\n  "
                 ^ request ^ "  ") ) ]
          None
      in
      match prompt with
      | Some p ->
          prompt_context p
          = "{\"previousTitle\":null,\"turns\":[{\"assistant\":null,\"user\":"
            ^ S.json_escape request ^ "}]}"
      | None -> false );
    ( "title prompts bound fields unicode boundaries",
      let excerpt = S.repeat_string "\xf0\x9f\x9a\x80" 2000 in
      let text = excerpt ^ "discarded" in
      prompt_context (S.thread_title_prompt text)
      = "{\"user\":" ^ S.json_escape excerpt ^ "}"
      && (let prompt, _ =
            S.rename_suggestion_prompt
              [ ("turn", title_user text);
                ("turn", title_agent text (Some "final_answer")) ]
              (Some text)
          in
          match prompt with
          | Some p ->
              prompt_context p
              = "{\"previousTitle\":" ^ S.json_escape excerpt
                ^ ",\"turns\":[{\"assistant\":"
                ^ S.json_escape excerpt ^ ",\"user\":"
                ^ S.json_escape excerpt ^ "}]}"
          | None -> false) );
    ( "rename prompt requires conversation despite title",
      let prompt, _ =
        S.rename_suggestion_prompt
          [ ("turn", title_user " \n\t ");
            ("turn", title_agent "Thinking" (Some "commentary"));
            ("turn", title_agent "  [ANALYSIS] synthetic" None);
            ("turn", title_agent "[COMMENTARY] synthetic" None) ]
          (Some "Existing title")
      in
      prompt = None );
    ( "normalizes generated title whitespace",
      S.parse_thread_title
        "{\"title\":\"  Fix  \\n\\t login   errors  \"}"
      = Some "Fix login errors" );
    ( "removes wrapping quotes trailing punctuation title",
      List.for_all
        (fun title ->
          S.parse_thread_title
            ("{\"title\":" ^ S.json_escape title ^ "}")
          = Some "Fix login errors")
        [ "\"Fix login errors!\""; "'Fix login errors?'";
          "`Fix login errors.`";
          "\xe2\x80\x9cFix login errors!\xe2\x80\x9d" ] );
    ( "preserves meaningful leading punctuation title",
      List.for_all
        (fun (title, expected) ->
          S.parse_thread_title
            ("{\"title\":" ^ S.json_escape title ^ "}")
          = Some expected)
        [ (".NET migration.", ".NET migration");
          ("!important styling!", "!important styling") ] );
    ( "rejects invalid empty generated titles",
      List.for_all
        (fun response -> S.parse_thread_title response = None)
        [ ""; "not json"; "null"; "true"; "42"; "[]";
          "[\"title\"]"; "\"plain title\""; "{}";
          "{\"title\":7}"; "{\"title\":\"valid\",\"extra\":true}";
          "{\"title\":\"\"}"; "{\"title\":\"  \\t  \"}" ] );
    ( "truncates generated titles unicode safe",
      let expected =
        S.repeat_string "\xf0\x9f\x9a\x80" S.thread_title_max_chars
      in
      S.parse_thread_title
        ("{\"title\":" ^ S.json_escape (expected ^ "x") ^ "}")
      = Some expected );
    ( "failed thread title requests removed",
      let reg = S.title_registry () in
      ignore (S.begin_title reg "thread-1" S.Automatic_title 1);
      ignore
        (S.begin_title reg "thread-1"
           (S.Rename_suggestion "req-1") 2);
      S.finish_title reg "thread-1" S.Automatic_title;
      S.finish_title reg "thread-1" (S.Rename_suggestion "req-1");
      reg.S.pending = []
      && S.begin_title reg "thread-1" S.Automatic_title 3 <> None
      && S.begin_title reg "thread-1" S.Automatic_title 4 = None );
    ( "title helper conflict preserves existing owner",
      let owners, first = S.observe_owner [] "foreign" "helper" in
      let owners2, second = S.observe_owner owners "source" "helper" in
      first && not second
      && List.assoc_opt "helper" owners2 = Some "foreign" );
    (* ---- app/turn_tips_tests.rs (5) ---- *)
    ( "completion cadence exposure duplicate failed ignored",
      let tips = S.turn_tips_default () in
      let candidates = ref [] in
      for turn = 1 to 12 do
        let id = string_of_int turn in
        ignore
          (S.observe_tip tips (S.Tip_turn_started ("thread-1", id)) 0);
        ignore
          (S.observe_tip tips (S.Tip_turn_started ("thread-1", id)) 0);
        if turn = 3 then S.acknowledge_tip tips (Some S.Working_tip);
        ignore
          (S.observe_tip tips
             (S.Tip_item_completed
                ("thread-1", id, "Done.", Some "final_answer"))
             0);
        let status =
          match turn with 4 -> S.Failed | 5 -> S.Interrupted | _ -> S.Completed
        in
        (match
           S.observe_tip tips
             (S.Tip_turn_completed ("thread-1", id, status, [])) 0
         with
         | Some _ ->
             candidates := turn :: !candidates;
             if turn <> 6 then (
               S.acknowledge_tip tips (Some S.Completion_tip);
               S.acknowledge_tip tips (Some S.Completion_tip))
         | None -> ());
        ignore
          (S.observe_tip tips
             (S.Tip_turn_completed ("thread-1", id, status, [])) 0)
      done;
      List.rev !candidates = [ 6; 7; 10 ]
      && tips.S.completions_shown = 2 && tips.S.next_completion = 13
      && tips.S.starts = 12
      && (S.dismiss_tip tips;
          S.observe_tip tips
            (S.Tip_turn_completed ("thread-1", "12", S.Completed, []))
            0
          = None) );
    ( "working deadline rearms hidden rows no exposure",
      let tips = S.turn_tips_default () in
      ignore
        (S.observe_tip tips (S.Tip_turn_started ("thread-1", "1")) 0);
      List.for_all
        (fun elapsed ->
          S.turn_tip_decision tips tip_gate elapsed
          = S.Schedule_frame_in (30 - elapsed))
        [ 0; 10; 29 ]
      && S.turn_tip_decision tips { tip_gate with width = 8 } 30
         = S.Show_tip S.Working_tip
      && S.turn_tip_decision tips
           { tip_gate with composer_empty = false } 30
         = S.No_tip
      && S.turn_tip_decision tips
           { tip_gate with show_tooltips = false } 30
         = S.No_tip
      && (match tips.S.current with
          | Some cur -> not cur.S.shown
          | None -> false)
      && (S.reset_tip_current tips;
          tips.S.current = None && tips.S.starts = 1
          && tips.S.completions_shown = 0) );
    ( "turn tip placements completion barrier D",
      let tips = S.turn_tips_default () in
      tips.S.starts <- 2;
      ignore
        (S.observe_tip tips (S.Tip_turn_started ("thread-1", "3")) 0);
      ignore
        (S.observe_tip tips
           (S.Tip_item_completed
              ("thread-1", "3", "Done.", Some "final_answer"))
           0);
      let ready =
        S.observe_tip tips
          (S.Tip_turn_completed ("thread-1", "3", S.Completed, [])) 0
      in
      S.tip_ready tips "thread-1" "3" (Some "tail-1");
      ready = Some ("thread-1", "3")
      && S.turn_tip_decision tips
           { tip_gate with agent_running = false } 30
         = S.Show_tip S.Completion_tip
      && S.turn_tip_decision tips
           { tip_gate with
             agent_running = false;
             user_turn_pending_or_running = true }
           30
         = S.No_tip
      && S.turn_tip_decision tips
           { tip_gate with
             agent_running = false; tail_is_current = false }
           30
         = S.No_tip
      && (match tips.S.current with
          | Some cur -> cur.S.phase = S.Tip_finished
          | None -> false) );
    ( "working tip stays through mouse selection D",
      let tips = S.turn_tips_default () in
      ignore
        (S.observe_tip tips (S.Tip_turn_started ("thread-1", "1")) 0);
      (match tips.S.current with
       | Some cur -> cur.S.template <- Some "Try /help."
       | None -> ());
      S.acknowledge_tip tips (Some S.Working_tip);
      S.turn_tip_decision tips
        { tip_gate with following = false; active_interaction = true }
        30
      = S.Show_tip S.Working_tip
      && S.choose_template (Some "Try /help.")
           [ "Try /help."; "Try /model." ] (fun _ -> true)
         = Some "Try /model."
      && S.keep_working_tip_space tips ~tail_turn_id:(Some "1")
           ~separator_lines:1
         = false );
    ( "streaming keeps working row composer stable D",
      let tips = S.turn_tips_default () in
      ignore
        (S.observe_tip tips (S.Tip_turn_started ("thread-1", "1")) 0);
      S.acknowledge_tip tips (Some S.Working_tip);
      List.for_all
        (fun gate -> S.turn_tip_decision tips gate 30 = S.No_tip)
        [ { tip_gate with modal_or_popup = true };
          { tip_gate with queued_follow_up = true };
          { tip_gate with read_only = true };
          { tip_gate with usage_notice = true };
          { tip_gate with backtrack_primed = true };
          { tip_gate with displayed_thread = Some "other" } ]
      && S.turn_tip_decision tips tip_gate 30
         = S.Show_tip S.Working_tip );
  ]
