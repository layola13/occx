(* par226: TUI tab/unread/anchor fidelity -- the par216 gaps.
   Original: context/session-tabs.tsx (focused signal starts
   undefined, ack requires focused === true, status.unread reads
   the event-fed data.session store, ScrollAnchor target+slack),
   routes/session/anchors.ts + anchor-view.tsx (only mounted
   parts and actual group headers register), routes/session/
   index.tsx saveScrollAnchor/restoreScrollPosition/alignMessage
   and message-navigation.ts (navigation slack, boundaries). *)

open Ocaml_opencode_lib

let model : Message.model_ref =
  { providerID = "anthropic"; id = "claude-opus-4-1"; variant = None }

let text_part text = Message.Text { text; native = None }

let reasoning_part text =
  Message.Reasoning
    { text; native = None; time_created = None; time_completed = Some 1L }

let tool_part id name =
  Message.Tool
    {
      id;
      name;
      executed = None;
      native = None;
      state =
        Message.Completed
          { input = []; content = []; metadata = None };
      time_created = 0L;
      time_ran = None;
      time_completed = Some 1L;
    }

let filler i =
  Message.assistant ~id:(Printf.sprintf "msg_f%d" i) ~agent:"build" ~model
    [
      text_part
        (Printf.sprintf "filler %d line one\nfiller %d line two" i i);
    ]

let compaction_completed id summary =
  Message.Compaction
    {
      base = Message.base ~id ();
      reason = "auto";
      status =
        Message.Compaction_completed
          {
            model = None;
            credentialID = None;
            native_messages = None;
            native_extra = [];
            summary;
            cost = None;
            tokens = None;
          };
    }

let make_state ?(width = 100) ?(height = 30) messages =
  let session = Session.create_new ~title:"Par226" () in
  List.iter (fun m -> ignore (Session.add_message session m)) messages;
  let tui =
    Tui.create ~agent:"build" ~model:"m0" ~provider:"p0"
      ~directory:"/tmp/proj" ~color_enabled:false session
  in
  let state = Tui_app.create ~width ~height tui in
  let screens =
    {
      state.screens with
      experiments_config = [ ("compaction_fold", true) ];
      experiments_flag_enabled = (fun name -> name = "compaction_fold");
      session_verbosity = "medium";
    }
  in
  let state = Tui_app.set_screens state screens in
  let app = state.live.app in
  {
    state with
    live =
      {
        state.live with
        app =
          {
            app with
            tui = { app.tui with Tui.session_verbosity = "medium" };
          };
      };
  }

let offset_of state =
  let _, _, _, offset = Tui_app.transcript_geometry state in
  offset

let attention idle viewed outcome : Session_view.attention =
  { idle; viewed; outcome; updated = 0L }

let () =
  (* --- terminal focus === true (session-tabs.tsx) --- *)
  (* the signal starts undefined: no ack, and the viewed
     session's done/error badge stays suppressed (focused !==
     false) until a focus report or a key arrives *)
  assert (Tui_notty.terminal_focused_value () = None);
  let _, post =
    Session_view.ack_due Session_view.ack_empty ~now:0.
      ~focused:(Tui_notty.terminal_focused_value () = Some true)
      ~session_id:"ses_1" ~idle:(Some 10L) ~viewed:None
  in
  assert (post = None);
  let status : Tui_program_status.session_status =
    {
      status_id = "ses_1";
      status_title = None;
      attention = None;
      busy = false;
      unread = true;
      outcome = Some "succeeded";
      has_jobs = false;
    }
  in
  let pending focused =
    Tui_program_status.pending_of ~terminal_results:true ~focused
      ~viewed:(Some "ses_1") [ status ]
  in
  assert (pending None = []);
  assert (pending (Some true) = []);
  assert (List.length (pending (Some false)) = 1);
  (* focus in/out reports (mode 1004) drive the signal *)
  let decoder = Tui_notty.create_input_decoder () in
  Tui_notty.decoder_feed decoder "\027[O";
  assert (Tui_notty.terminal_focused_value () = Some false);
  Tui_notty.decoder_feed decoder "\027[I";
  assert (Tui_notty.terminal_focused_value () = Some true);
  let _, post =
    Session_view.ack_due Session_view.ack_empty ~now:0.
      ~focused:(Tui_notty.terminal_focused_value () = Some true)
      ~session_id:"ses_1" ~idle:(Some 10L) ~viewed:None
  in
  assert (post = Some 10L);

  (* --- reactive other-tab unread merge --- *)
  (* foreign completion: fresh idle lights the badge *)
  let merged =
    Session_view.merge_attention
      (attention (Some 100L) (Some 100L) (Some "succeeded"))
      (attention (Some 200L) (Some 100L) (Some "failed"))
  in
  assert (merged.idle = Some 200L && merged.outcome = Some "failed");
  assert (Session_view.unread merged);
  (* foreign acknowledgement: fresh viewed clears it *)
  let merged =
    Session_view.merge_attention merged
      (attention (Some 200L) (Some 200L) (Some "failed"))
  in
  assert (not (Session_view.unread merged));
  (* local terminal state ahead of the row write is kept *)
  let merged =
    Session_view.merge_attention
      (attention (Some 300L) None (Some "succeeded"))
      (attention (Some 200L) (Some 200L) (Some "failed"))
  in
  assert (merged.idle = Some 300L && merged.outcome = Some "succeeded");
  assert (merged.viewed = Some 200L);

  (* the badge follows the feed without a sessions refresh, and
     cycleUnread reaches it *)
  let state = make_state [ Message.user ~id:"msg_u" "hello" ] in
  let current = (Tui_app.tui state).Tui.session in
  let state =
    {
      state with
      tabs =
        Tui_sidebar.create_tabs
          [
            Tui_sidebar.make_tab current.id;
            Tui_sidebar.make_tab "ses_bg";
          ]
          current.id;
    }
  in
  let unread_of state id =
    (List.find
       (fun (t : Tui_sidebar.tab) -> t.session_id = id)
       (Tui_app.tabs_with_status state state.tabs).tabs)
      .unread
  in
  assert (unread_of state "ses_bg" = None);
  let state =
    Tui_app.apply_tab_attention state
      [ ("ses_bg", attention (Some 200L) None (Some "failed")) ]
  in
  assert (unread_of state "ses_bg" = Some Tui_sidebar.Error_unread);
  (* unchanged poll is identity (idle frames skip) *)
  assert (
    Tui_app.apply_tab_attention state
      [ ("ses_bg", attention (Some 200L) None (Some "failed")) ]
    == state);
  let _, action = Tui_app.step_tabs_key state Tui_sidebar.Alt_shift_down in
  assert (action = Tui_app.Activate_session "ses_bg");
  (* foreign ack clears the badge again *)
  let state =
    Tui_app.apply_tab_attention state
      [ ("ses_bg", attention (Some 200L) (Some 200L) (Some "failed")) ]
  in
  assert (unread_of state "ses_bg" = None);

  (* --- part/group anchor registry (anchors.ts) --- *)
  let messages =
    [
      Message.user ~id:"msg_u" "question";
      Message.assistant ~id:"msg_a" ~agent:"build" ~model
        [
          reasoning_part "thinking aloud";
          tool_part "call_read" "read";
          text_part "first answer";
          text_part "second answer";
        ];
    ]
  in
  let state = make_state messages in
  let anchors = Tui_app.timeline_anchors_of state in
  let targets =
    List.map
      (fun (a : Tui_message.timeline_anchor) ->
        Tui_message.anchor_key a.anchor_target)
      anchors
  in
  (* whole user message body part, reasoning group header,
     exploration group header, both text parts; the collapsed
     groups' children and the footer register nothing *)
  assert (List.mem "[\"part\",\"msg_u\",\"message\"]" targets);
  assert (
    List.mem
      "[\"group\",\"[\\\"msg_a\\\",\\\"reasoning:0\\\",\\\"reasoning\\\",0]\"]"
      targets);
  assert (
    List.mem
      "[\"group\",\"[\\\"msg_a\\\",\\\"call_read\\\",\\\"exploration\\\",0]\"]"
      targets);
  assert (List.mem "[\"part\",\"msg_a\",\"text:0\"]" targets);
  assert (List.mem "[\"part\",\"msg_a\",\"text:1\"]" targets);
  assert (not (List.mem "[\"part\",\"msg_a\",\"call_read\"]" targets));
  assert (not (List.mem "[\"part\",\"msg_a\",\"reasoning:0\"]" targets));
  (* sorted by row, positive heights *)
  let rows =
    List.map (fun (a : Tui_message.timeline_anchor) -> a.anchor_row) anchors
  in
  assert (rows = List.sort compare rows);
  assert (
    List.for_all
      (fun (a : Tui_message.timeline_anchor) -> a.anchor_height > 0)
      anchors);
  (* expanding the exploration group mounts its tool part *)
  let state =
    {
      state with
      live =
        {
          state.live with
          expanded_reasoning_groups =
            "exploration:msg_a:1" :: state.live.expanded_reasoning_groups;
        };
    }
  in
  let targets =
    Tui_app.timeline_anchors_of state
    |> List.map (fun (a : Tui_message.timeline_anchor) ->
           Tui_message.anchor_key a.anchor_target)
  in
  assert (List.mem "[\"part\",\"msg_a\",\"call_read\"]" targets);

  (* --- save picks the part/group at the viewport top --- *)
  let long_text i =
    String.concat "\n\n"
      (List.init 6 (fun j -> Printf.sprintf "part %d line %d" i j))
  in
  let messages =
    List.init 20 filler
    @ [
        Message.assistant ~id:"msg_parts" ~agent:"build" ~model
          [ text_part (long_text 0); text_part (long_text 1) ];
      ]
    @ List.init 20 (fun i -> filler (100 + i))
  in
  let state = make_state messages in
  let part_row part_id =
    (List.find
       (fun (a : Tui_message.timeline_anchor) ->
         a.anchor_target
         = Tui_message.Anchor_part
             { message_id = "msg_parts"; part_id })
       (Tui_app.timeline_anchors_of state))
      .anchor_row
  in
  (* reader two rows into the second text part: the anchor is
     that part, not the whole message *)
  let state = Tui_app.set_offset state (part_row "text:1" + 1 + 2) in
  let anchor = Option.get (Tui_app.save_scroll_anchor state) in
  assert (
    anchor.anchor_target
    = Tui_message.Anchor_part
        { message_id = "msg_parts"; part_id = "text:1" });
  assert (anchor.anchor_screen_y = -2);
  assert (not anchor.anchor_slack);
  (* restore lands the part back on its screen row *)
  let restored = Tui_app.restore_scroll_anchor state (Some anchor) in
  assert (part_row "text:1" + 1 - offset_of restored = -2);
  (* a target folded inside a collapsed group is not mounted:
     restore follows the bottom *)
  let gone =
    Tui_app.restore_scroll_anchor state
      (Some
         {
           Tui_app.anchor_target =
             Tui_message.Anchor_part
               { message_id = "msg_parts"; part_id = "text:9" };
           anchor_screen_y = 0;
           anchor_slack = false;
         })
  in
  assert (gone.transcript_offset = None && gone.navigation_slack = 0);

  (* --- navigation slack on restore --- *)
  let messages =
    List.init 30 filler
    @ [ Message.user ~id:"msg_tail" "tail question" ]
    @ [ filler 500 ]
  in
  let state = make_state messages in
  let tail_row =
    (List.find
       (fun (a : Tui_message.timeline_anchor) ->
         a.anchor_message_id = "msg_tail")
       (Tui_app.timeline_anchors_of state))
      .anchor_row
  in
  (* the tail message cannot reach the viewport top without
     slack: restore adds blank rows and lands it there *)
  let restored =
    Tui_app.restore_scroll_anchor state
      (Some
         {
           Tui_app.anchor_target =
             Tui_message.Anchor_part
               { message_id = "msg_tail"; part_id = "message" };
           anchor_screen_y = 0;
           anchor_slack = false;
         })
  in
  assert (restored.navigation_slack > 0);
  assert (offset_of restored = tail_row + 1);
  assert (Tui_app.away_from_bottom restored);
  (* saving from there records the slack *)
  let anchor = Option.get (Tui_app.save_scroll_anchor restored) in
  assert anchor.anchor_slack;
  (* manual move and toBottom clear navigation *)
  let moved = Tui_app.move_transcript restored (-1) in
  assert (moved.navigation_slack = 0 && moved.navigation_message = None);
  let bottom = Tui_app.transcript_last restored in
  assert (bottom.navigation_slack = 0 && bottom.transcript_offset = None);

  (* blank rows must not stand in for a folded summary: with a
     folded compaction from the anchor onward and no saved
     slack, restore clamps instead of adding slack; a saved
     slack flag still restores the slack *)
  let messages =
    List.init 30 filler
    @ [ Message.user ~id:"msg_tail" "tail question" ]
    @ [ compaction_completed "msg_c" "alpha\nbeta\ngamma" ]
    @ [ filler 500 ]
  in
  let state = make_state messages in
  let tail_anchor slack : Tui_app.scroll_anchor =
    {
      anchor_target =
        Tui_message.Anchor_part
          { message_id = "msg_tail"; part_id = "message" };
      anchor_screen_y = 0;
      anchor_slack = slack;
    }
  in
  let clamped = Tui_app.restore_scroll_anchor state (Some (tail_anchor false)) in
  assert (clamped.navigation_slack = 0);
  let _, _, maximum, _ = Tui_app.transcript_geometry clamped in
  assert (offset_of clamped = maximum);
  let slacky = Tui_app.restore_scroll_anchor state (Some (tail_anchor true)) in
  assert (slacky.navigation_slack > 0);

  (* --- message jump + boundary walk with slack --- *)
  let messages =
    List.init 30 filler
    @ [
        Message.user ~id:"msg_q1" "first question";
        filler 600;
        Message.user ~id:"msg_q2" "second question";
        filler 601;
      ]
  in
  let state = make_state messages in
  (* jump to the last user message: slack aligns it at the top *)
  let jumped = Tui_app.jump_to_message state "msg_q2" in
  assert (jumped.navigation_message = Some "msg_q2");
  assert (jumped.navigation_slack > 0);
  assert (Tui_app.away_from_bottom jumped);
  (* previous walks from the pinned navigation message *)
  let previous, _ =
    Tui_app.dispatch_command jumped "session.message.user.previous"
  in
  assert (previous.navigation_message = Some "msg_q1");
  let next, _ =
    Tui_app.dispatch_command previous "session.message.user.next"
  in
  assert (next.navigation_message = Some "msg_q2");
  (* next past the last boundary leaves the view *)
  let same, _ = Tui_app.dispatch_command next "session.message.user.next" in
  assert (same.navigation_message = Some "msg_q2");

  print_endline "test_par226 ok"
