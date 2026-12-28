(* par346: composer/home/session visibility parity vs opencode
   v2.6.6 (routes/session/index.tsx permissions()/forms() +
   composerVisible, routes/home.tsx global form overlay,
   session sidebar esc layer priority 10; read as text only).

   forms(): a child route lists only the "global" forms; a root
   route lists its own + descendants' + global. So a child's own
   (or grandchild's) form never replaces the child's subagents
   picker -- it is answered from the root -- while a global
   (MCP elicitation) form does. permissions(): descendant ids
   are empty for a child, so a child route prompts only for its
   own requests; a grandchild's request prompts at the root.
   Home: global forms overlay the home route (absolute, bottom
   1, padding 2) with the prompt disabled. The session sidebar
   esc/ctrl+c layer is priority 10, above the prompt interrupt
   bindings, so esc closes an open sidebar overlay before it
   arms the interrupt. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par346: " ^ name)

let contains text needle =
  let n = String.length needle and m = String.length text in
  let rec go i = i + n <= m && (String.sub text i n = needle || go (i + 1)) in
  n = 0 || go 0

let render state =
  String.concat "\n"
    (Tui_app.render_lines ~color:false ~width:(Tui_app.width state)
       ~height:(Tui_app.height state) state)

let entry id parent_id title =
  Tui_dialog.make_session_entry ~id ?parent_id ~title ()

let make_family () =
  let parent = Session.create ~title:"Parent" "ses_parent" in
  Session.add_user parent "parent prompt";
  let child = Session.create ~parentID:"ses_parent" ~title:"Child" "ses_child" in
  Session.add_user child "child prompt";
  let grand =
    Session.create ~parentID:"ses_child" ~title:"Grand" "ses_grand"
  in
  Session.add_user grand "grand prompt";
  let tui =
    Tui.create ~agent:"build" ~model:"zzmodel" ~provider:"p0"
      ~directory:"/tmp/proj" ~color_enabled:false parent
  in
  let state = Tui_app.create ~width:120 ~height:36 tui in
  let state =
    Tui_app.set_sessions state
      [
        entry "ses_parent" None "Parent";
        entry "ses_child" (Some "ses_parent") "Child task";
        entry "ses_grand" (Some "ses_child") "Grand task";
      ]
  in
  (parent, child, grand, state)

let with_form state owner =
  {
    state with
    Tui_app.form_owner = Some owner;
    form_prompt =
      Some (Form_present.create_view ~title:"FORMZZ" ~fields:[]);
  }

let permission_request session_id =
  Permission.make_request ~session_id ~action:"bash" ~resources:[ "ls" ]
    ~save:[ "ls *" ]
    ~tool_input:(Message.Object [ ("command", Message.String "ls") ])
    ()

let () =
  (* --- forms(): child route lists global forms only --- *)
  let parent, child, _grand, state = make_family () in
  let child_state = Tui_app.switch_session state child in
  (* the child's own form: picker stays, form hidden *)
  let text = render (with_form child_state "ses_child") in
  check "child own form hidden" (not (contains text "FORMZZ"));
  check "child own form keeps picker" (contains text "Subagents");
  (* a grandchild's form: same *)
  let text = render (with_form child_state "ses_grand") in
  check "grandchild form hidden in child" (not (contains text "FORMZZ"));
  check "grandchild form keeps picker" (contains text "Subagents");
  (* a global form replaces the picker *)
  let text = render (with_form child_state "global") in
  check "global form shows in child" (contains text "FORMZZ");
  (* root route: descendant form shows *)
  let text = render (with_form state "ses_child") in
  check "child form shows at root" (contains text "FORMZZ");
  let text = render (with_form state "ses_grand") in
  check "grandchild form shows at root" (contains text "FORMZZ");
  (* root route: an unrelated session's form stays hidden *)
  let text = render (with_form state "ses_other") in
  check "foreign form hidden at root" (not (contains text "FORMZZ"));
  ignore parent;

  (* --- permissions(): child route prompts only for its own --- *)
  let _parent, child, _grand, state = make_family () in
  let child_state = Tui_app.switch_session state child in
  let state =
    Tui_app.request_permission child_state
      (permission_request "ses_grand")
  in
  check "grandchild permission hidden in child"
    (Tui_app.visible_permission state = None);
  let text = render state in
  check "grandchild permission not rendered in child"
    (not (contains text "Permission required"));
  check "child picker stays under grandchild permission"
    (contains text "Subagents");
  let state =
    Tui_app.request_permission child_state (permission_request "ses_child")
  in
  check "own permission shows in child"
    (Tui_app.visible_permission state <> None);
  let _parent, _child, _grand, state = make_family () in
  let state =
    Tui_app.request_permission state (permission_request "ses_grand")
  in
  check "grandchild permission shows at root"
    (Tui_app.visible_permission state <> None);

  (* --- home: global form overlays, prompt disabled --- *)
  let session = Session.create_new () in
  let tui =
    Tui.create ~agent:"build" ~model:"zzmodel" ~provider:"p0"
      ~directory:"/tmp/proj" ~color_enabled:false session
  in
  let state = Tui_app.create ~width:120 ~height:36 tui in
  check "home route" (Tui_app.is_home state);
  let state = with_form state "global" in
  let lines =
    Tui_app.render_lines ~color:false ~width:120 ~height:36 state
  in
  let text = String.concat "\n" lines in
  check "home global form shows" (contains text "FORMZZ");
  check "home form keeps line count" (List.length lines = 36);
  (* overlay sits at the bottom: bottom=1 leaves one row under it *)
  let form_rows =
    List.filteri (fun _ line -> contains line "FORMZZ") lines
  in
  check "home form title once" (List.length form_rows = 1);
  let title_index =
    let rec go i = function
      | [] -> -1
      | line :: rest -> if contains line "FORMZZ" then i else go (i + 1) rest
    in
    go 0 lines
  in
  check "home form near bottom" (title_index >= 36 - 12);
  ignore state;
  (* a session form is not a home form *)
  let session = Session.create_new () in
  let tui =
    Tui.create ~agent:"build" ~model:"zzmodel" ~provider:"p0"
      ~directory:"/tmp/proj" ~color_enabled:false session
  in
  let state = Tui_app.create ~width:120 ~height:36 tui in
  let text = render (with_form state "ses_elsewhere") in
  check "session form hidden on home" (not (contains text "FORMZZ"));

  (* --- sidebar overlay esc beats interrupt arming (priority 10) --- *)
  let session = Session.create ~title:"Fix the parser" "ses_side" in
  Session.add_user session "hello";
  let tui =
    Tui.create ~agent:"build" ~model:"zzmodel" ~provider:"p0"
      ~directory:"/tmp/proj" ~color_enabled:false session
  in
  let state = Tui_app.create ~width:100 ~height:30 tui in
  let state, _ =
    Tui_app.step_term_event state (`Key (`ASCII 'X', [ `Ctrl ]))
  in
  let state, _ = Tui_app.step_term_event state (`Key (`ASCII 'b', [])) in
  check "sidebar overlay open" (Tui_app.layout state).sidebar_overlay;
  let state =
    { state with Tui_app.live = Tui_live.begin_turn state.Tui_app.live "go" }
  in
  let state, action = Tui_app.step_term_event state (`Key (`Escape, [])) in
  check "esc closes sidebar while running"
    (not (Tui_app.layout state).sidebar_overlay);
  check "esc persists sidebar hide"
    (action
    = Tui_app.Setting_changed
        ("session.sidebar", Tui_dialogs.SString "hide"));
  check "esc did not arm interrupt"
    (state.live.Tui_live.interrupt_armed_at = None);
  (* with the sidebar closed, esc arms the interrupt as before *)
  let state, _ = Tui_app.step_term_event state (`Key (`Escape, [])) in
  check "next esc arms interrupt"
    (state.live.Tui_live.interrupt_armed_at <> None);
  (* shell mode: the priority-10 sidebar layer also beats the
     priority-1 exit-shell-mode binding *)
  let session = Session.create ~title:"Fix the parser" "ses_side2" in
  Session.add_user session "hello";
  let tui =
    Tui.create ~agent:"build" ~model:"zzmodel" ~provider:"p0"
      ~directory:"/tmp/proj" ~color_enabled:false session
  in
  let state = Tui_app.create ~width:100 ~height:30 tui in
  let state, _ =
    Tui_app.step_term_event state (`Key (`ASCII 'X', [ `Ctrl ]))
  in
  let state, _ = Tui_app.step_term_event state (`Key (`ASCII 'b', [])) in
  check "sidebar overlay open (shell)" (Tui_app.layout state).sidebar_overlay;
  let state =
    {
      state with
      Tui_app.input =
        { state.Tui_app.input with Tui_input.mode = Tui_input.Shell };
    }
  in
  let state, _ = Tui_app.step_term_event state (`Key (`Escape, [])) in
  check "esc closes sidebar in shell mode"
    (not (Tui_app.layout state).sidebar_overlay);
  check "esc keeps shell mode"
    (state.Tui_app.input.Tui_input.mode = Tui_input.Shell);

  print_endline "par346 ok"
