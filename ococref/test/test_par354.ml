(* par354: composer/home/session parity vs opencode v2.6.6
   (routes/session/composer/{subagents,shell,jobs,terminals}-tab.tsx
   + index.tsx, routes/session/location-missing.tsx over
   routes/session/permission.tsx SessionQuestion,
   routes/session/index.tsx QueuedPromptDock; read as text only).

   - composer rows pad 1/1: row text ends one cell before the
     row's right edge; the subagents status (cost / Running) and
     the jobs progress+elapsed sit at that right edge, not
     appended after the title; jobs/terminals titles truncate
     with an ellipsis, subagents/shell hard-clip
   - location-missing is a SessionQuestion: content padding
     1/3/1/1 with body indent under the triangle and word wrap,
     actions footer padding 1/3/1/2 with the padded focused
     option and right hints, stacking under terminal width 80
   - queued dock row truncates with an ellipsis and survives a
     width narrower than its label *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par354: " ^ name)

let contains haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec go i =
    i + n <= h && (String.sub haystack i n = needle || go (i + 1))
  in
  n = 0 || go 0

let ends_with s suffix =
  let n = String.length suffix and m = String.length s in
  m >= n && String.sub s (m - n) n = suffix

let make_state () =
  let session = Session.create_new ~title:"Par354" () in
  Session.add_user session "first question";
  let tui =
    Tui.create ~agent:"build" ~model:"m0" ~provider:"p0"
      ~directory:"/tmp/proj" ~color_enabled:false session
  in
  (session, Tui_app.create ~width:120 ~height:36 tui)

let () =
  (* --- composer subagents row: status at the right edge --- *)
  let composer =
    Tui_sidebar.create_composer ~open_:true ~color_enabled:false
      ~subagent_all:
        [ ("ses_a", "Explore: scan the tree", "$1.50 \u{00b7} Running", true) ]
      ()
  in
  let lines = Tui_sidebar.render_composer ~width:60 composer in
  let row = List.nth lines 3 in
  check "subagent row width" (Tui.text_width row = 60);
  check "subagent status right edge"
    (ends_with row "$1.50 \u{00b7} Running   ");
  check "subagent title left" (contains row "Explore: scan the tree");
  check "subagent status not appended"
    (not (contains row "tree  $1.50"));
  (* long subagent title hard-clips before the status, no ellipsis *)
  let composer =
    Tui_sidebar.create_composer ~open_:true ~color_enabled:false
      ~subagent_all:
        [
          ( "ses_a",
            "Explore: " ^ String.make 80 'x',
            "Running",
            true );
        ]
      ()
  in
  let row =
    List.nth (Tui_sidebar.render_composer ~width:40 composer) 3
  in
  check "subagent long title no ellipsis" (not (contains row "\u{2026}"));
  check "subagent long status kept" (ends_with row "Running   ");
  (* --- jobs row: ellipsis title, progress+elapsed right --- *)
  let composer =
    Tui_sidebar.create_composer ~open_:true ~color_enabled:false
      ~registered:[ Tui_sidebar.Subagents; Tui_sidebar.Shell; Tui_sidebar.Jobs ]
      ~default_tab:Tui_sidebar.Jobs
      ~entries:
        [ (Tui_sidebar.Jobs, [ String.make 80 'y' ]) ]
      ~entry_suffixes:[ (Tui_sidebar.Jobs, [ "50% 3s" ]) ]
      ()
  in
  let row =
    List.nth (Tui_sidebar.render_composer ~width:40 composer) 3
  in
  check "jobs title ellipsis" (contains row "\u{2026}");
  check "jobs suffix right edge" (ends_with row "50% 3s   ");
  check "jobs gap before suffix" (contains row "\u{2026} 50% 3s");
  (* --- shell row: hard clip, right padding --- *)
  let composer =
    Tui_sidebar.create_composer ~open_:true ~color_enabled:false
      ~default_tab:Tui_sidebar.Shell
      ~entries:[ (Tui_sidebar.Shell, [ String.make 80 'z' ]) ]
      ()
  in
  let row =
    List.nth (Tui_sidebar.render_composer ~width:40 composer) 3
  in
  check "shell hard clip no ellipsis" (not (contains row "\u{2026}"));
  check "shell row right padding" (ends_with row "z   ");
  (* --- terminals row: ellipsis --- *)
  let composer =
    Tui_sidebar.create_composer ~open_:true ~color_enabled:false
      ~registered:
        [ Tui_sidebar.Subagents; Tui_sidebar.Shell; Tui_sidebar.Terminals ]
      ~default_tab:Tui_sidebar.Terminals
      ~entries:[ (Tui_sidebar.Terminals, [ String.make 80 't' ]) ]
      ()
  in
  let row =
    List.nth (Tui_sidebar.render_composer ~width:40 composer) 3
  in
  check "terminals ellipsis" (contains row "\u{2026}   ");

  (* --- location missing: SessionQuestion geometry --- *)
  let _session, state = make_state () in
  let lines =
    Tui_app.location_missing_lines ~color:false ~terminal_width:100
      ~width:100 state "/tmp/par354-gone"
  in
  check "location wide rows" (List.length lines = 10);
  check "location title indent"
    (contains (List.nth lines 1) "\u{2503}  \u{25b3} Session location");
  check "location directory indent"
    (contains (List.nth lines 3) "\u{2503}  /tmp/par354-gone");
  check "location choose indent"
    (contains (List.nth lines 5)
       "\u{2503}  Choose another directory");
  let actions = List.nth lines 8 in
  check "location option padded"
    (contains actions "\u{2503}   Choose directory ");
  check "location hint right padding"
    (ends_with actions "enter confirm   ");
  check "location footer bottom pad"
    (Tui.text_width (List.nth lines 9) = 100
    && not (contains (List.nth lines 9) "Choose"));
  (* narrow terminal: footer stacks, body wraps *)
  let lines =
    Tui_app.location_missing_lines ~color:false ~terminal_width:40
      ~width:40 state "/tmp/par354-gone"
  in
  check "location narrow rows" (List.length lines = 13);
  check "location narrow option row"
    (contains (List.nth lines 9) "Choose directory"
    && not (contains (List.nth lines 9) "enter confirm"));
  check "location narrow hint row"
    (contains (List.nth lines 11) "enter confirm");
  check "location narrow body wraps"
    (contains (List.nth lines 5) "Choose another"
    && contains (List.nth lines 6) "session.");

  (* --- queued dock: ellipsis + narrow safety --- *)
  let session, state = make_state () in
  let state =
    {
      state with
      queued =
        [
          {
            Tui_app.pending_session_id = Session.id session;
            pending_id = "msg_q1";
            pending_text = String.make 80 'q';
            pending_files = [];
            pending_mentions = [];
            pending_delivery = Tui_app.Queue;
            pending_admitted_at = Message.now_ms ();
          };
        ];
    }
  in
  let dock = Tui_app.queued_dock_lines ~color:false ~width:30 state in
  check "dock rows" (List.length dock = 4);
  check "dock ellipsis" (contains (List.nth dock 1) "\u{2026}");
  check "dock label kept" (contains (List.nth dock 1) "1 queued");
  let dock = Tui_app.queued_dock_lines ~color:false ~width:8 state in
  check "dock narrow no crash" (List.length dock = 4);
  print_endline "par354 ok"
