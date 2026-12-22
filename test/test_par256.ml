(* par256: transcript scroll/search/find parity vs upstream
   v2.6.6. Sources (text only): cli-rs tui routes/session
   scroll.rs (page=height/2, half=height/4, line=1, first/last,
   submit_scroll, session.group.collapse), navigation.rs
   (find_boundary fallback, center_find), find.rs (find_parts),
   find_view.rs (per-part match location), grouping.rs Stuck +
   messages/list.rs update_stuck/unstick/compaction().

   Gaps fixed:
   - sticky group header was missing entirely: an open
     group/compaction whose header scrolled above the view now
     paints its header copy over the first transcript line
     (raised surface, rule after the label, hover step), a
     click or palette session.group.collapse closes it through
     unstick (view to the real header first), and the palette
     row is listed only while a header is stuck.
   - session.compaction.toggle only saw a divider row on
     screen; now the lowest foldable compaction intersecting
     the viewport (body included, sticky copy via unstick),
     and the palette row enables on the same condition.
   - session.submit_scroll="keep" was stored but ignored:
     submitting (incl. steer/queue admission) keeps the
     reader's place instead of jumping to the latest.
   - find_parts kept empty assistant text parts; original
     drops text parts that trim to nothing.  (A running
     compaction's partial summary was excluded here per
     cli-rs find.rs; par448 restored the TS find.ts behavior,
     which searches it -- see test_par448.)
   - centerFind counted the occurrence across the whole
     message, landing on an earlier part's match; it now
     counts inside the match's own part from its anchor.
   - message next/previous died when the pinned navigation
     message was no longer a boundary; original falls back to
     searching from the scroll top. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par256: " ^ name)

let contains haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec go i =
    i + n <= h && (String.sub haystack i n = needle || go (i + 1))
  in
  n = 0 || go 0

let model : Message.model_ref =
  { providerID = "p"; id = "m"; variant = None }

let compaction id status =
  Message.Compaction
    { base = Message.base ~id (); reason = "auto"; status }

let completed_compaction id summary =
  compaction id
    (Message.Compaction_completed
       {
         model = None;
         credentialID = None;
         native_messages = None;
         native_extra = [];
         summary;
         cost = None;
         tokens = None;
       })

let long_summary =
  List.init 60 (fun i -> Printf.sprintf "summary line %02d" i)
  |> String.concat "\n\n"

(* session: user, open compaction (high verbosity), tail *)
let make_state ?settings_stored () =
  let session = Session.create_new ~title:"par256" () in
  Session.add_user session "hello there";
  ignore
    (Session.add_message session
       (completed_compaction "msg_compact" long_summary));
  ignore
    (Session.add_message session
       (Message.assistant_text ~agent:"build" ~model "tail answer"));
  let tui =
    Tui.create ~model:"m" ~provider:"p" ~directory:"/tmp/proj"
      ~color_enabled:false ~compaction_fold:true
      ~session_verbosity:"high" session
  in
  Tui_app.create ~width:80 ~height:30 ?settings_stored tui

let compaction_span state =
  Tui_app.group_summary_spans_of state
  |> List.find (fun (span : Tui_message.summary_span) ->
         span.span_key = "compaction:msg_compact")

let scrolled_into_compaction state =
  let span = compaction_span state in
  check "compaction span expanded at high verbosity" span.span_expanded;
  check "compaction span tall" (span.span_height > 40);
  (* first visible history row five rows into the summary *)
  { state with
    Tui_app.transcript_offset = Some (span.span_offset + 1 + 5)
  }

let render state =
  Tui_app.render_lines ~color:false ~width:80 ~height:30 state

let () =
  (* --- sticky header paints over the first transcript line --- *)
  let state = scrolled_into_compaction (make_state ()) in
  let span = compaction_span state in
  (match Tui_app.stuck_header_of state with
   | Some stuck ->
       check "stuck is the compaction"
         (stuck.span_key = "compaction:msg_compact")
   | None -> check "stuck header present" false);
  let lines = render state in
  let first_body =
    List.find_opt (fun line -> contains line "summary line") lines
  in
  check "summary body visible" (first_body <> None);
  check "sticky divider copy on an early line"
    (List.exists
       (fun line -> contains line "Compaction")
       (List.filteri (fun i _ -> i < 3) lines));
  (* at the top there is no stuck header *)
  let state_top =
    { state with Tui_app.transcript_offset = Some (span.span_offset + 1) }
  in
  check "no stuck header when the real header shows"
    (Tui_app.stuck_header_of state_top = None);
  (* palette row only while stuck *)
  let palette has_stuck =
    (Tui_dialog.command_palette ~has_stuck_group:has_stuck ())
      .Tui_dialog.options
    |> List.exists (fun (item : Tui_dialog.item) ->
           item.value = "session.group.collapse")
  in
  check "palette lists Collapse group while stuck" (palette true);
  check "palette hides Collapse group otherwise" (not (palette false));
  (* session.group.collapse closes it and lands on the header *)
  let state, _ =
    Tui_app.dispatch_command state "session.group.collapse"
  in
  check "collapse folds the compaction"
    (not (compaction_span state).span_expanded);
  (* unstick scrolls to the header, clamping when too little
     follows it to fill the view (list.rs unstick) *)
  check "unstick lands on or before the header row"
    (match state.Tui_app.transcript_offset with
     | Some offset -> offset <= span.span_offset + 1
     | None -> true (* clamped to the bottom: re-stuck *));
  check "folded divider visible after collapse"
    (List.exists
       (fun line -> contains line "Compaction")
       (render state));
  check "no stuck header after collapse"
    (Tui_app.stuck_header_of state = None);
  (* click on the sticky line closes it too *)
  let state = scrolled_into_compaction (make_state ()) in
  let lines = render state in
  let strip =
    let rec go i = function
      | [] -> 0
      | line :: _ when contains line "Compaction" -> i
      | _ :: rest -> go (i + 1) rest
    in
    go 0 lines
  in
  let state, _ =
    Tui_app.step_term_event ~now:1000. state
      (`Mouse (`Press `Left, (10, strip), []))
  in
  let state, _ =
    Tui_app.step_term_event ~now:1000.01 state
      (`Mouse (`Release, (10, strip), []))
  in
  check "sticky click folds the compaction"
    (not (compaction_span state).span_expanded);
  (* --- compaction.toggle sees the body, not only the divider --- *)
  let state = scrolled_into_compaction (make_state ()) in
  let state, _ =
    Tui_app.dispatch_command state "session.compaction.toggle"
  in
  check "compaction.toggle folds from inside the summary"
    (not (compaction_span state).span_expanded);
  (* --- submit_scroll=keep keeps the reader's place --- *)
  let keep_stored (setting : Tui_dialogs.setting) =
    if setting.path = [ "session"; "submit_scroll" ] then
      Some (Tui_dialogs.SString "keep")
    else None
  in
  let state =
    scrolled_into_compaction (make_state ~settings_stored:keep_stored ())
  in
  let offset = state.Tui_app.transcript_offset in
  let state =
    { state with
      Tui_app.input =
        { state.Tui_app.input with
          Tui_input.text = "next question";
          cursor = 13
        }
    }
  in
  let state, action =
    Tui_app.step_term_event ~now:2000. state (`Key (`Enter, []))
  in
  check "submit still submits"
    (match action with Tui_app.Submit _ -> true | _ -> false);
  check "keep: offset unchanged on submit"
    (state.Tui_app.transcript_offset = offset);
  (* default bottom: submit re-sticks *)
  let state = scrolled_into_compaction (make_state ()) in
  let state =
    { state with
      Tui_app.input =
        { state.Tui_app.input with
          Tui_input.text = "next question";
          cursor = 13
        }
    }
  in
  let state, _ =
    Tui_app.step_term_event ~now:2000. state (`Key (`Enter, []))
  in
  check "bottom: submit sticks to latest"
    (state.Tui_app.transcript_offset = None);
  (* --- find_parts: running compaction searched, empty text excluded --- *)
  let messages =
    [
      compaction "c_run"
        (Message.Compaction_running { summary = "needle partial" });
      completed_compaction "c_done" "needle summary";
      Message.assistant ~agent:"build" ~model
        [
          Message.Text { text = "   "; native = None };
          Message.Text { text = "needle text"; native = None };
        ];
    ]
  in
  let parts = Tui_find.parts_of_messages messages in
  check "running compaction searchable (TS find.ts, par448)"
    (List.exists
       (fun (part : Tui_find.part) -> part.message_id = "c_run")
       parts);
  check "completed compaction searchable"
    (List.exists
       (fun (part : Tui_find.part) -> part.message_id = "c_done")
       parts);
  check "empty text part dropped, ordinal kept"
    (List.exists
       (fun (part : Tui_find.part) -> part.part_id = "text:1")
       parts
     && not
          (List.exists
             (fun (part : Tui_find.part) -> part.part_id = "text:0")
             parts));
  (* --- centerFind counts inside the match's own part --- *)
  let session = Session.create_new ~title:"par256 find" () in
  Session.add_user session "start";
  let filler tag =
    List.init 40 (fun i -> Printf.sprintf "%s filler %02d" tag i)
    |> String.concat "\n\n"
  in
  let assistant =
    Message.assistant ~agent:"build" ~model
      [
        Message.Text
          { text = "needle first\n" ^ filler "alpha"; native = None };
        Message.Text
          { text = filler "beta" ^ "\nneedle second"; native = None };
      ]
  in
  ignore (Session.add_message session assistant);
  let tui =
    Tui.create ~model:"m" ~provider:"p" ~directory:"/tmp/proj"
      ~color_enabled:false session
  in
  let state = Tui_app.create ~width:80 ~height:30 tui in
  let state =
    { state with Tui_app.find_open = true; find_query = "needle" }
  in
  let matches = Tui_app.find_matches_of state in
  check "two needle matches" (List.length matches = 2);
  let second = List.nth matches 1 in
  check "second match is in text:1" (second.part_id = "text:1");
  let centered = Tui_app.center_find_match state second in
  let lines = render centered in
  check "centered view shows the second needle"
    (List.exists (fun line -> contains line "needle second") lines);
  check "centered view is past the first needle"
    (not (List.exists (fun line -> contains line "needle first") lines));
  (* --- message navigation fallback from a non-boundary pin --- *)
  let state = make_state () in
  let state =
    { state with
      Tui_app.navigation_message = Some "msg_compact";
      transcript_offset = Some 0;
    }
  in
  let state, _ =
    Tui_app.dispatch_command state "session.message.next"
  in
  check "next from compaction pin reaches a boundary"
    (state.Tui_app.navigation_message <> Some "msg_compact"
     && state.Tui_app.navigation_message <> None);
  (* --- scroll steps: page = view/2, half = view/4, first/last --- *)
  let state = make_state () in
  let state, _ = Tui_app.dispatch_command state "session.first" in
  check "first goes to top" (state.Tui_app.transcript_offset = Some 0);
  let _, view, _, _ = Tui_app.transcript_geometry state in
  let state, _ = Tui_app.dispatch_command state "session.page.down" in
  check "page down moves view/2"
    (state.Tui_app.transcript_offset = Some (max 1 (view / 2)));
  let state, _ =
    Tui_app.dispatch_command state "session.half.page.down"
  in
  check "half page down moves view/4 more"
    (state.Tui_app.transcript_offset
     = Some (max 1 (view / 2) + max 1 (view / 4)));
  let state, _ = Tui_app.dispatch_command state "session.line.up" in
  check "line up moves one"
    (state.Tui_app.transcript_offset
     = Some (max 1 (view / 2) + max 1 (view / 4) - 1));
  let state, _ = Tui_app.dispatch_command state "session.last" in
  check "last sticks to bottom" (state.Tui_app.transcript_offset = None);
  print_endline "par256 ok"
