(* Footer ◎ goal click (goal.tsx GoalStatus onMouseUp ->
   showGoal) and duplicate /goal notice suppression: re-typing
   the current objective keeps one notice row, a changed
   objective gets a fresh one. *)

open Ocaml_opencode_lib

let contains haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec go i =
    i + n <= h && (String.sub haystack i n = needle || go (i + 1))
  in
  n = 0 || go 0

let make_state () =
  let session = Session.create_new ~title:"Goal click" () in
  let tui =
    Tui.create ~model:"test-model" ~provider:"test"
      ~directory:"/tmp/proj" ~color_enabled:false session
  in
  Tui_app.create ~width:120 ~height:40 tui

let image_text state =
  Tui_notty.render_to_string ~width:(Tui_app.width state)
    ~height:(Tui_app.height state)
    (Tui_app.image_of_state state)

let goal_state ?(status = Goal.Active) objective : Goal.state =
  {
    id = "g1";
    objective;
    status;
    reason = None;
    rounds = 3;
    max_rounds = Goal.max_rounds;
    stalls = None;
    boot = "boot1";
    updated_at = 1000.;
  }

let () =
  (* ---- duplicate notice suppression (Goal.command) ---- *)
  let cmd ?attached text goal =
    Goal.command ~goal ~text ~id:"new-id" ~boot:"boot2" ~now:2000.
      ?attached ()
  in
  (* same objective, active: no Create (no second kickoff
     notice), the existing goal is kept as-is *)
  (match cmd "ship it" (Some (goal_state "ship it")) with
   | Goal.Write (Some s) ->
       assert (s.id = "g1" && s.objective = "ship it" && s.rounds = 3)
   | _ -> assert false);
  (* same objective, paused: resume under the same id; the
     resume continuation has no description, so no new notice *)
  (match
     cmd "ship it" (Some (goal_state ~status:Goal.Paused "ship it"))
   with
   | Goal.Resume s ->
       assert (s.id = "g1" && s.status = Goal.Active && s.rounds = 1)
   | _ -> assert false);
  (* changed objective: fresh goal + fresh notice *)
  (match cmd "ship it v2" (Some (goal_state "ship it")) with
   | Goal.Create s ->
       assert (s.id = "new-id" && s.objective = "ship it v2")
   | _ -> assert false);
  (* same objective after met: a new goal, with its notice *)
  (match
     cmd "ship it" (Some (goal_state ~status:Goal.Complete "ship it"))
   with
   | Goal.Create s -> assert (s.id = "new-id")
   | _ -> assert false);
  (* attachments always go through as a prompt kickoff *)
  (match
     cmd ~attached:true "ship it" (Some (goal_state "ship it"))
   with
   | Goal.Create s -> assert (s.id = "new-id")
   | _ -> assert false);
  (* no goal yet: create *)
  (match cmd "ship it" None with
   | Goal.Create s -> assert (s.objective = "ship it")
   | _ -> assert false);

  (* ---- footer click hit-testing in cells, not bytes ---- *)
  (* live-counts prefix is multibyte: the ◎ cell is left of its
     byte offset, and the old byte window missed it *)
  let line = "\u{2193} 1 shell \u{00b7} \u{25ce} goal \u{00b7} /tmp" in
  let prefix = "\u{2193} 1 shell \u{00b7} " in
  let cell = Tui.text_width prefix in
  assert (cell < String.length prefix);
  assert (Tui_app.label_at [ line ] "\u{25ce} goal" ~x:cell ~y:0);
  assert (
    Tui_app.label_at [ line ] "\u{25ce} goal" ~x:(cell + 3) ~y:0);
  assert (
    not (Tui_app.label_at [ line ] "\u{25ce} goal" ~x:(cell - 1) ~y:0));

  (* ---- click on the rendered footer opens the dialog ---- *)
  let state = make_state () in
  let state =
    Tui_app.set_goal state
      (Some
         {
           Tui_screens.goal_objective = "ship it";
           goal_status = Tui_screens.Goal_active;
           goal_reason = None;
         })
  in
  let lines =
    Tui_app.render_lines ~color:false ~width:120 ~height:40 state
  in
  let rec find_footer y = function
    | [] -> assert false
    | line :: rest ->
        if contains line "\u{25ce} goal" then (y, line)
        else find_footer (y + 1) rest
  in
  let y, line = find_footer 0 lines in
  let byte =
    let rec go i =
      if String.sub line i 8 = "\u{25ce} goal" then i else go (i + 1)
    in
    go 0
  in
  let x = Tui.text_width (String.sub line 0 byte) in
  let step state event = Tui_app.step_term_event state event in
  let state, _ = step state (`Mouse (`Press `Left, (x + 1, y), [])) in
  let state, _ = step state (`Mouse (`Release, (x + 1, y), [])) in
  let text = image_text state in
  assert (contains text "ship it");
  assert (contains text "\u{25ce} Active");
  print_endline "test_goalclick ok"
