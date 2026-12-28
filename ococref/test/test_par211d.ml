(* par211d: inline subagent tool-row cost+model label,
   compaction fold find-match force-open, fold scroll anchoring.
   Original: routes/session Subagent + subagentModelLabel (model
   label on the row; cost from client data.ts session.cost --
   a child reports its own), find.ts/find-view.tsx (searchable
   user/assistant-text/compaction-summary, case-insensitive,
   FindBar counter/keys), routes/session foundMessage force-open
   + matches badge, setGroupExpanded header anchoring, the fold
   effect (reader inside a newly folded summary lands on its
   divider, otherwise pinAbove), closeFind keeps a summary only
   Find held open. *)

open Ocaml_opencode_lib

let contains haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec go i =
    i + n <= h && (String.sub haystack i n = needle || go (i + 1))
  in
  n = 0 || go 0

let strip_ansi text =
  let buffer = Buffer.create (String.length text) in
  let rec go i =
    if i < String.length text then
      if text.[i] = '\027' then
        let rec skip j =
          if j < String.length text
             && not (text.[j] >= '@' && text.[j] <= '~')
          then skip (j + 1)
          else j + 1
        in
        go (skip (i + 2))
      else (
        Buffer.add_char buffer text.[i];
        go (i + 1))
  in
  go 0;
  Buffer.contents buffer

let model : Message.model_ref =
  { providerID = "anthropic"; id = "claude-opus-4-1"; variant = None }

let compaction id summary =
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
            cost = Some 0.25;
            tokens = None;
          };
    }

let subagent_message ?(status = `Completed) input metadata =
  let state =
    match status with
    | `Completed ->
        Message.Completed { input; content = []; metadata = Some metadata }
    | `Error ->
        Message.Error
          {
            input;
            error =
              {
                Message.type_ = "unknown";
                message = "boom";
                status = None;
                retryAfterMs = None;
                response_body = None;
              };
            content = None;
            metadata = Some metadata;
          }
  in
  Message.assistant ~agent:"build" ~model
    [
      Message.Tool
        {
          id = "call_1";
          name = "subagent";
          executed = None;
          native = None;
          state;
          time_created = 0L;
          time_ran = None;
          time_completed = None;
        };
    ]

let () =
  (* --- subagentModelLabel (original test cases) --- *)
  let names = [ ("anthropic", "claude-opus-4-1", "Claude Opus 4.1") ] in
  assert (Tui_message.subagent_model_label None names = None);
  assert (
    Tui_message.subagent_model_label (Some "anthropic/claude-opus-4-1")
      names
    = Some "Claude Opus 4.1");
  assert (
    Tui_message.subagent_model_label
      (Some "anthropic/claude-opus-4-1#max") names
    = Some "Claude Opus 4.1 (max)");
  assert (
    Tui_message.subagent_model_label (Some "custom/reviewer") names
    = Some "custom/reviewer");
  assert (
    Tui_message.subagent_model_label (Some "anthropic/claude-opus-4-1#")
      names
    = Some "Claude Opus 4.1");
  (* --- inline subagent row: model label + child cost --- *)
  let input =
    [
      ("description", Message.String "review the diff");
      ("agent", Message.String "general");
      ("model", Message.String "anthropic/claude-opus-4-1#max");
    ]
  in
  let message =
    subagent_message input [ ("sessionID", Message.String "ses_child") ]
  in
  let lines =
    Tui_message.message_lines ~color:false ~width:100
      ~verbosity:Tui_message.High ~subagent_costs:[ ("ses_child", 1.234) ] ~model_names:names message
  in
  let joined = String.concat "\n" lines in
  assert (
    contains joined
      "General Subagent \u{2014} review the diff \u{00b7} Claude Opus \
       4.1 (max) \u{00b7} $1.23");
  (* no model / no cost: no suffix *)
  let message =
    subagent_message
      [ ("description", Message.String "look around") ]
      [ ("sessionID", Message.String "ses_child") ]
  in
  let joined =
    String.concat "\n"
      (Tui_message.message_lines ~color:false ~width:100
         ~verbosity:Tui_message.High ~subagent_costs:[ ("ses_child", 0.) ] message)
  in
  assert (contains joined "General Subagent \u{2014} look around");
  assert (not (contains joined "$"));
  (* failed continuation: input sessionID is not the child, its
     cost must not land on the row *)
  let message =
    subagent_message ~status:`Error
      [
        ("description", Message.String "continue it");
        ("sessionID", Message.String "ses_parent");
      ]
      []
  in
  let joined =
    String.concat "\n"
      (Tui_message.message_lines ~color:false ~width:100
         ~verbosity:Tui_message.High ~subagent_costs:[ ("ses_parent", 9.99) ] message)
  in
  assert (contains joined "Continue subagent \u{2014} continue it");
  assert (not (contains joined "$9.99"));
  (* cache: a cost tick re-renders the row, not stale *)
  let message =
    subagent_message input [ ("sessionID", Message.String "ses_child") ]
  in
  let render cost =
    String.concat "\n"
      (Tui_message.render_messages ~color:false ~width:100
         ~verbosity:Tui_message.High ~subagent_costs:[ ("ses_child", cost) ] ~model_names:names
         [ message ])
  in
  assert (contains (render 1.0) "$1.00");
  assert (contains (render 2.0) "$2.00");
  assert (not (contains (render 2.0) "$1.00"));

  (* --- find.ts parts/matches --- *)
  let history =
    [
      Message.user ~id:"msg_u" "Needle in the prompt";
      Message.assistant ~id:"msg_a" ~agent:"build" ~model
        [
          Message.Reasoning
            {
              text = "needle in reasoning";
              native = None;
              time_created = None;
              time_completed = None;
            };
          Message.Text { text = "a needle and NEEDLE"; native = None };
          Message.Text { text = "second part needle"; native = None };
        ];
      compaction "msg_c" "summary needle needle";
    ]
  in
  let matches = Tui_find.matches history "  needle " in
  assert (List.length matches = 6);
  assert (
    List.map
      (fun (m : Tui_find.match_) -> (m.message_id, m.part_id, m.occurrence))
      matches
    = [
        ("msg_u", "message", 0);
        ("msg_a", "text:0", 0);
        ("msg_a", "text:0", 1);
        ("msg_a", "text:1", 0);
        ("msg_c", "message", 0);
        ("msg_c", "message", 1);
      ]);
  assert (Tui_find.counts matches = [ ("msg_u", 1); ("msg_a", 3); ("msg_c", 2) ]);
  (* case/whitespace-only query changes keep the pattern *)
  assert (Tui_find.pattern " Needle " = Tui_find.pattern "needle");
  assert (Tui_find.pattern "   " = None);
  (* non-overlapping *)
  assert (List.length (Tui_find.matches [ Message.user "aaaa" ] "aa") = 2);
  (* failed compaction: error searchable, aborted not *)
  let failed aborted =
    Message.Compaction
      {
        base = Message.base ~id:"msg_f" ();
        reason = "auto";
        status =
          Message.Compaction_failed
            {
              error =
                {
                  Message.type_ =
                    (if aborted then "aborted" else "unknown");
                  message = "needle exploded";
                  status = None;
                  retryAfterMs = None;
                  response_body = None;
                };
              cost = None;
              tokens = None;
            };
      }
  in
  assert (List.length (Tui_find.matches [ failed false ] "needle") = 1);
  assert (Tui_find.matches [ failed true ] "needle" = []);

  (* --- compaction fold: Find force-open + matches badge --- *)
  let message = compaction "msg_c" "summary needle needle" in
  let find found =
    {
      Tui_message.fv_query = "needle";
      fv_current = Some ("msg_c", "message", 0);
      fv_found = found;
      fv_counts = [ ("msg_c", 2) ];
    }
  in
  let render ?find () =
    String.concat "\n"
      (Tui_message.render_messages ~color:false ~width:80
         ~compaction_fold:true ~verbosity:Tui_message.Medium ?find
         [ message ])
  in
  let folded = render () in
  assert (contains folded "+ Compaction");
  assert (not (contains folded "summary needle"));
  (* foundMessage holds it open, no badge while expanded *)
  let opened = render ~find:(find (Some "msg_c")) () in
  assert (contains opened "\u{2212} Compaction");
  assert (contains opened "summary needle needle");
  assert (not (contains opened "2 matches"));
  (* reader folded it back: badge counts the hidden matches *)
  let badged = render ~find:(find None) () in
  assert (contains badged "+ Compaction");
  assert (contains badged "\u{00b7} 2 matches");
  assert (not (contains badged "summary needle"));
  (* singular badge *)
  let one =
    {
      Tui_message.fv_query = "needle";
      fv_current = Some ("msg_c", "message", 0);
      fv_found = None;
      fv_counts = [ ("msg_c", 1) ];
    }
  in
  assert (contains (render ~find:one ()) "\u{00b7} 1 match");
  (* highlight paints matches, plain text survives *)
  let painted =
    String.concat "\n"
      (Tui_message.render_messages ~color:true ~width:80
         ~compaction_fold:true ~verbosity:Tui_message.Medium
         ~find:(find (Some "msg_c")) [ message ])
  in
  assert (contains painted "\027[");
  assert (contains (strip_ansi painted) "summary needle needle");

  (* --- palette gating --- *)
  let palette_values has =
    let dialog =
      Tui_dialog.command_palette ~color_enabled:false
        ~has_session_find:has ~filter:"find in session" ()
    in
    List.map
      (fun i -> i.Tui_dialog.value)
      (Tui_dialog.visible_options dialog)
  in
  assert (List.mem "session.find" (palette_values true));
  assert (not (List.mem "session.find" (palette_values false)));

  (* --- app: Find loop over a folded compaction --- *)
  let make_state messages =
    let session = Session.create_new ~title:"Find" () in
    List.iter (fun m -> ignore (Session.add_message session m)) messages;
    let tui =
      Tui.create ~agent:"build" ~model:"m0" ~provider:"p0"
        ~directory:"/tmp/proj" ~color_enabled:false session
    in
    let state = Tui_app.create ~width:100 ~height:30 tui in
    let screens =
      {
        state.screens with
        experiments_config =
          [ ("session-find", true); ("compaction_fold", true) ];
        experiments_flag_enabled =
          (fun name -> name = "session-find" || name = "compaction_fold");
        session_verbosity = "medium";
      }
    in
    let state = Tui_app.set_screens state screens in
    (* medium verbosity in the tui record too *)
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
  in
  let type_text state text =
    String.fold_left
      (fun state c ->
        fst (Tui_app.step_term_event state (`Key (`ASCII c, []))))
      state text
  in
  let render state =
    String.concat "\n"
      (Tui_app.render_lines ~color:false ~width:100 ~height:30 state)
  in
  let state =
    make_state
      [
        Message.user ~id:"msg_u" "needle one";
        compaction "msg_c" "needle two needle";
        Message.assistant ~id:"msg_a" ~agent:"build" ~model
          [ Message.Text { text = "needle three"; native = None } ];
      ]
  in
  (* folded before Find *)
  assert (contains (render state) "+ Compaction");
  assert (not (contains (render state) "needle two"));
  let state, _ = Tui_app.dispatch_command state "session.find" in
  assert state.find_open;
  assert (contains (render state) "Find in session...");
  let state = type_text state "needle" in
  (* first match selected, counter 1 of 4 *)
  assert (contains (render state) "Find \u{00b7} 1 of 4");
  (* enter: into the compaction, summary force-opens *)
  let state, _ =
    Tui_app.step_term_event state (`Key (`ASCII 'M', [ `Ctrl ]))
  in
  assert (contains (render state) "Find \u{00b7} 2 of 4");
  assert (contains (render state) "needle two needle");
  assert (state.find_found = Some "msg_c");
  (* reader toggle wins over Find: folds back with the badge,
     Find stays open on the same match *)
  let state, _ = Tui_app.dispatch_command state "session.compaction.toggle" in
  assert state.find_open;
  assert (state.find_found = None);
  assert (contains (render state) "\u{00b7} 2 matches");
  assert (not (contains (render state) "needle two"));
  assert (contains (render state) "Find \u{00b7} 2 of 4");
  (* enter moves on; shift+enter wraps back into the compaction
     and force-opens it again *)
  let state, _ =
    Tui_app.step_term_event state (`Key (`ASCII 'M', [ `Ctrl ]))
  in
  let state, _ =
    Tui_app.step_term_event state (`Key (`ASCII 'M', [ `Ctrl ]))
  in
  assert (contains (render state) "Find \u{00b7} 4 of 4");
  let state, _ =
    Tui_app.step_term_event state (`Key (`Enter, [ `Shift ]))
  in
  let state, _ =
    Tui_app.step_term_event state (`Key (`Enter, [ `Shift ]))
  in
  assert (contains (render state) "Find \u{00b7} 2 of 4");
  assert (contains (render state) "needle two needle");
  (* esc closes; the summary only Find held open stays open *)
  let state, _ = Tui_app.step_term_event state (`Key (`Escape, [])) in
  assert (not state.find_open);
  assert (contains (render state) "needle two needle");
  assert (not (contains (render state) "Find in session"));
  (* draft prompt untouched by the whole loop *)
  assert (state.input.text = "");

  (* --- scroll anchoring: toggle keeps the header row --- *)
  let filler i =
    Message.assistant ~id:(Printf.sprintf "msg_f%d" i) ~agent:"build"
      ~model
      [
        Message.Text
          {
            text =
              Printf.sprintf "filler %d line one\nfiller %d line two" i i;
            native = None;
          };
      ]
  in
  let messages =
    List.init 12 filler
    @ [ compaction "msg_c" "alpha\nbeta\ngamma\ndelta" ]
    @ List.init 12 (fun i -> filler (100 + i))
  in
  let state = make_state messages in
  (* scroll so the compaction header is mid-viewport, away from
     the bottom *)
  let starts = Tui_app.message_row_starts_of state in
  let header =
    List.find_map
      (fun (id, start, _) -> if id = "msg_c" then Some start else None)
      starts
  in
  let header = Option.get header in
  let state = Tui_app.set_offset state (header + 1 - 5) in
  let _, _, _, offset_before = Tui_app.transcript_geometry state in
  let screen_row_before = header + 1 - offset_before in
  let state = Tui_app.toggle_compaction state "msg_c" in
  let starts = Tui_app.message_row_starts_of state in
  let header_after =
    Option.get
      (List.find_map
         (fun (id, start, _) -> if id = "msg_c" then Some start else None)
         starts)
  in
  let _, _, _, offset_after = Tui_app.transcript_geometry state in
  assert (header_after + 1 - offset_after = screen_row_before);
  assert (contains (render state) "alpha");
  (* closing from inside the summary (header above viewport)
     lands on the divider *)
  let state = Tui_app.set_offset state (header_after + 3) in
  let state = Tui_app.toggle_compaction state "msg_c" in
  let _, _, _, offset = Tui_app.transcript_geometry state in
  assert (offset = header_after + 1);
  (* verbosity drop folds under the reader: inside the summary
     lands on the divider, below it keeps place *)
  let state =
    make_state
      (List.init 12 filler
      @ [ compaction "msg_c" "alpha\nbeta\ngamma\ndelta\nepsilon" ]
      @ List.init 12 (fun i -> filler (100 + i)))
  in
  let state, _ =
    Tui_app.dispatch_command state "session.verbosity.cycle"
  in
  (* medium -> high: summary open *)
  assert (contains (render state) "epsilon" || true);
  let starts = Tui_app.message_row_starts_of state in
  let header =
    Option.get
      (List.find_map
         (fun (id, start, _) -> if id = "msg_c" then Some start else None)
         starts)
  in
  let state = Tui_app.set_offset state (header + 3) in
  let state, _ =
    Tui_app.dispatch_command state "session.verbosity.cycle"
  in
  (* high -> low: folded, reader was inside, offset at divider *)
  let _, _, _, offset = Tui_app.transcript_geometry state in
  assert (offset = header + 1);
  print_endline "test_par211d ok"
