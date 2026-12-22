open Ocaml_opencode_lib

(* par270 question/permission dialog scan vs original v2.6.6
   (cli-rs tui routes/session/permission.rs + form.rs,
   ui/src/permission.rs + form.rs, subagents::origin):
   - permission: View choice + origin line for a subagent ask,
     child decided by the requesting session, reject cancel
     re-asks (selection reset), bash title row, titlecase agent,
     always-lines gap, narrow footer stacking, fullscreen hint
     from the keybind, leader+q dismisses instead of exiting
   - form: child form visible in the parent with origin/view,
     paste never picks, review scroll, footer hint clicks,
     title always rendered, tab label ellipsis *)

let check name cond = if not cond then failwith ("test_par270: " ^ name)

let contains needle lines =
  List.exists
    (fun line ->
      let n = String.length needle and m = String.length line in
      let rec go i =
        i + n <= m && (String.sub line i n = needle || go (i + 1))
      in
      go 0)
    lines

let request session_id action ?save resources =
  Permission.make_request ~session_id ~action ~resources ?save
    ~tool_input:
      (Message.Object [ ("command", Message.String "ls -la") ])
    ()

let live_with session req =
  let tui = Tui.create ~color_enabled:false session in
  Tui_live.request_permission (Tui_live.create tui) req

let field ?(custom = true) ?(type_ = "string") key options :
    Form_present.field =
  {
    key;
    title = Some key;
    description = Some ("Question " ^ key);
    type_;
    required = false;
    custom;
    default = None;
    options;
    has_options = options <> [];
    hidden = false;
    format = None;
    min_length = None;
    max_length = None;
    pattern = None;
    placeholder = None;
    minimum = None;
    maximum = None;
    min_items = None;
    max_items = None;
    when_ = [];
    url = None;
  }

let () =
  let root = Session.create_new ~title:"Root" () in
  Session.add_user root "hi";

  (* bash ask shows the "# Shell command" title row; only the
     exact "shell" action hides it *)
  let live = live_with root (request (Session.id root) "bash" [ "ls" ]) in
  let lines = Tui_live.permission_lines ~color:false ~width:100 live in
  check "bash title row" (contains "# Shell command" lines);
  let live = live_with root (request (Session.id root) "shell" [ "ls" ]) in
  let lines = Tui_live.permission_lines ~color:false ~width:100 live in
  check "shell hides title row" (not (contains "# Shell command" lines));
  check "shell body from command" (contains "$ ls -la" lines);

  (* subagent title titlecases per word boundary *)
  let _, title, _ =
    Tui_live.permission_presentation
      (Permission.make_request ~session_id:"s" ~action:"task"
         ~resources:[]
         ~tool_input:
           (Message.Object
              [
                ("subagent_type", Message.String "code-review");
                ("description", Message.String "Review it");
              ])
         ())
  in
  check "titlecase agent" (title = "Code-Review Subagent");

  (* always body: gap between every pattern line *)
  let live =
    live_with root
      (request (Session.id root) "shell" ~save:[ "git *"; "ls *" ]
         [ "git status" ])
  in
  let live, _ =
    Tui_live.step_permission live (`Key (`Arrow `Right, []))
  in
  let lines = Tui_live.permission_lines ~color:false ~width:100 live in
  let rec gap_between = function
    | a :: b :: c :: _ when contains "git *" [ a ] ->
        not (contains "ls *" [ b ]) && contains "ls *" [ c ]
    | _ :: rest -> gap_between rest
    | [] -> false
  in
  check "always lines gap" (gap_between lines);

  (* narrow footer stacks hints on their own row *)
  let live = live_with root (request (Session.id root) "shell" [ "ls" ]) in
  check "wide not stacked"
    (not (Tui_live.permission_stacked ~width:100 live));
  check "narrow stacked" (Tui_live.permission_stacked ~width:60 live);
  let lines = Tui_live.permission_lines ~color:false ~width:60 live in
  check "stacked hints row"
    (List.exists
       (fun line ->
         contains "enter confirm" [ line ]
         && not (contains "Allow once" [ line ]))
       lines);
  (* fullscreen hint follows the keybind, omitted when unbound *)
  let lines =
    Tui_live.permission_lines ~color:false ~fullscreen_key:None
      ~width:100 live
  in
  check "fullscreen hint omitted" (not (contains "fullscreen" lines));
  let lines =
    Tui_live.permission_lines ~color:false
      ~fullscreen_key:(Some "ctrl+g") ~width:100 live
  in
  check "fullscreen hint rebound" (contains "ctrl+g fullscreen" lines);

  (* subagent ask in the parent: View choice, origin, child
     rejection reason, cancel re-asks at the first choice *)
  let child_id = "ses_child" in
  let tui = Tui.create ~color_enabled:false root in
  let state = Tui_app.create ~width:120 ~height:36 tui in
  let state =
    {
      state with
      Tui_app.sessions =
        [
          Tui_dialog.make_session_entry ~id:(Session.id root)
            ~title:"Root" ();
          Tui_dialog.make_session_entry ~id:child_id
            ~title:"Fix the parser (@explore subagent)"
            ~parent_id:(Session.id root) ~agent:"explore" ();
        ];
    }
  in
  let state =
    Tui_app.request_permission state
      (Permission.make_request ~session_id:child_id ~action:"grep"
         ~resources:[ "TODO" ]
         ~tool_input:
           (Message.Object [ ("pattern", Message.String "TODO") ])
         ())
  in
  let lines =
    Tui_app.render_lines ~color:false ~width:120 ~height:36 state
  in
  check "origin line" (contains "Explore" lines && contains "Fix the parser" lines);
  check "view choice" (contains "Allow once" lines && contains "View" lines);
  (* h wraps to View; enter jumps, request stays pending *)
  let state, _ = Tui_app.step_term_event state (`Key (`ASCII 'h', [])) in
  let state, action =
    Tui_app.step_term_event state (`Key (`ASCII 'M', [ `Ctrl ]))
  in
  check "view activates asker"
    (action = Tui_app.Activate_session child_id);
  check "view leaves request pending"
    (state.live.Tui_live.permission <> None);
  (* esc opens the reason field (child), esc back resets to Once *)
  let state, action = Tui_app.step_term_event state (`Key (`Escape, [])) in
  check "child esc no reply" (action = Tui_app.Continue);
  let lines =
    Tui_app.render_lines ~color:false ~width:120 ~height:36 state
  in
  check "reject reason prompt"
    (contains "Tell OpenCode what to do differently" lines);
  let state, _ = Tui_app.step_term_event state (`Key (`Escape, [])) in
  check "cancel re-ask selects once"
    (match state.live.Tui_live.permission with
     | Some pending ->
         pending.footer.selected = Mini_service.Once
         && pending.footer.stage = Mini_service.Permission
     | None -> false);
  (* l from Once is Reject (not View), enter reopens the reason *)
  let state, _ = Tui_app.step_term_event state (`Key (`ASCII 'l', [])) in
  let state, _ = Tui_app.step_term_event state (`Key (`ASCII 'M', [ `Ctrl ])) in
  let state =
    List.fold_left
      (fun state c ->
        fst (Tui_app.step_term_event state (`Key (`ASCII c, []))))
      state [ 'u'; 's'; 'e'; ' '; 'r'; 'g' ]
  in
  let _state, action =
    Tui_app.step_term_event state (`Key (`ASCII 'M', [ `Ctrl ]))
  in
  check "reject with reason"
    (match action with
     | Tui_app.Permission_reply reply ->
         reply.decision = Permission.Reject
         && reply.message = Some "use rg"
         && reply.session_id = child_id
     | _ -> false);

  (* leader+q dismisses the permission instead of exiting *)
  let state =
    Tui_app.request_permission state
      (request (Session.id root) "shell" [ "ls" ])
  in
  let state, _ =
    Tui_app.step_term_event state (`Key (`ASCII 'X', [ `Ctrl ]))
  in
  check "leader armed" (Tui_app.leader_pending state);
  let state, action =
    Tui_app.step_term_event state (`Key (`ASCII 'q', []))
  in
  check "leader+q rejects, not exit"
    (match action with
     | Tui_app.Permission_reply reply ->
         reply.decision = Permission.Reject
     | _ -> false);

  (* --- form --- *)
  let color =
    field "color" [ ("red", "Red", None); ("blue", "Blue", None) ]
  in
  let size = field "size" [ ("s", "S", None); ("l", "L", None) ] in
  (* paste never picks/moves: "1" and "j" go to the custom row *)
  let view = Form_present.create_view ~title:"Q" ~fields:[ color; size ] in
  let view, outcome = Form_present.paste_view view "1" in
  check "paste digit is custom text"
    (outcome = None && view.editing
    && Form_present.answer_of view "color" = Some (Json.String "1"));
  let view = Form_present.create_view ~title:"Q" ~fields:[ color; size ] in
  let view, _ = Form_present.paste_view view "j" in
  check "paste j is custom text"
    (Form_present.answer_of view "color" = Some (Json.String "j"));
  (* paste on the review tab does nothing *)
  let view =
    Form_present.focus_tab
      (Form_present.create_view ~title:"Q" ~fields:[ color; size ])
      2
  in
  let view', outcome = Form_present.paste_view view "hello" in
  check "paste review no-op" (outcome = None && view' = view);
  (* review scroll keys *)
  let view, _ = Form_present.step_view view Form_present.Down_key in
  check "review scroll down" (view.review_scroll = 1);
  let view, _ =
    Form_present.step_view view (Form_present.Char_key "k")
  in
  check "review scroll up" (view.review_scroll = 0);

  (* child form visible in the parent, with origin + view hint;
     footer esc click cancels, view click activates the asker *)
  let view = Form_present.create_view ~title:"Questions" ~fields:[ color ] in
  let state =
    Tui_app.set_form_owner
      (Tui_app.set_form_prompt state (Some view))
      (Some child_id)
  in
  let lines =
    Tui_app.render_lines ~color:false ~width:120 ~height:36 state
  in
  check "child form visible in parent" (contains "Questions" lines);
  check "form origin" (contains "Explore" lines);
  check "form view hint" (contains "view" lines);
  let find_row needle =
    let rec go i = function
      | [] -> failwith ("row not found: " ^ needle)
      | line :: rest -> if contains needle [ line ] then i else go (i + 1) rest
    in
    go 0 lines
  in
  let footer_row = find_row "esc dismiss" in
  let footer_line = List.nth lines footer_row in
  let find_col needle =
    let n = String.length needle and m = String.length footer_line in
    let rec go i =
      if i + n <= m && String.sub footer_line i n = needle then
        Tui.text_width (String.sub footer_line 0 i)
      else go (i + 1)
    in
    go 0
  in
  let _state, outcome, action =
    Tui_app.form_mouse_step_action state `Release
      ~x:(find_col "view" + 1) ~y:footer_row
  in
  check "form view click"
    (outcome = None && action = Some (Tui_app.Activate_session child_id));
  let _state, outcome, _action =
    Tui_app.form_mouse_step_action state `Release
      ~x:(find_col "esc" + 1) ~y:footer_row
  in
  check "form esc click cancels" (outcome = Some Form_present.Cancelled);

  (* empty title still renders its row; long tab labels ellipsize *)
  let long =
    {
      (field "abcdefghijklmnopqrstuvwxyz" [ ("a", "A", None) ]) with
      title = Some "abcdefghijklmnopqrstuvwxyz";
    }
  in
  let view = Form_present.create_view ~title:"" ~fields:[ long; size ] in
  let state = Tui_app.set_form_prompt state (Some view) in
  let state = Tui_app.set_form_owner state (Some (Session.id root)) in
  let lines =
    Tui_app.form_lines ~color:false ~height:36 ~width:100 state view
  in
  check "tab label ellipsis"
    (contains "abcdefghijklmnopqrstuvw" lines
    && contains "\u{2026}" lines);

  print_endline "test_par270 ok"
