(* par277: home / session list / sidebar / footer / tabs rescan
   against v2.6.6 (packages/tui TS + cli-rs). Gaps fixed:
   - prompt footer (feature-plugins/prompt/footer.tsx +
     plugins/prompt_footer.rs view()): the running footer keeps
     the right cluster (pill / goal / indicator / commands)
     beside spinner + interrupt instead of agents + commands
     only; session hints fit the room budget (agents shed
     before commands), home hints show by width >= 44;
     showDetails hides indicator + hints; shortcut labels read
     the keymap (unbound hides); non-interactive hints dim.
   - session list (dialog-session-list.tsx /
     dialogs/session_list.rs): an unbound session.delete leaves
     the confirm title's key empty instead of ctrl+d. *)

open Ocaml_opencode_lib

let check name condition =
  if not condition then failwith ("par277: " ^ name)

let contains hay needle =
  let lh = String.length hay and ln = String.length needle in
  let rec go i =
    i + ln <= lh && (String.sub hay i ln = needle || go (i + 1))
  in
  ln = 0 || go 0

let model : Message.model_ref =
  { id = "m1"; providerID = "prov"; variant = None }

let tokens input output : Message.tokens =
  {
    input;
    output;
    reasoning = 0.;
    cache_read = 0.;
    cache_write = 0.;
  }

let session_with_usage () =
  let session = Session.create_new () in
  ignore
    (Session.add_message session
       (Message.assistant ~id:"msg_1" ~agent:"build" ~model
          ~tokens:(tokens 100000. 1000.) []));
  session

let () =
  (* --- session footer hint fitting (prompt_footer.rs view) --- *)
  let empty = Session.create_new () in
  let tui =
    Tui.create ~directory:"/tmp/proj" ~color_enabled:false empty
  in
  (* width 50 session: room budget 21 fits commands (15) but not
     agents + commands (33); the agents hint sheds first *)
  let line = Tui.footer_line ~color:false ~width:50 tui in
  check "session narrow keeps commands" (contains line "ctrl+p commands");
  check "session narrow sheds agents" (not (contains line "agents"));
  (* home at the same width: hints show by width >= 44 alone *)
  let line = Tui.footer_line ~color:false ~home:true ~width:50 tui in
  check "home narrow keeps agents" (contains line "shift+tab agents");
  check "home narrow keeps commands" (contains line "ctrl+p commands");
  (* home under 44: no hints; session under 44 still fits commands
     in its budget (room(40) = 16 >= 15) *)
  let line = Tui.footer_line ~color:false ~home:true ~width:40 tui in
  check "home under 44 no hints"
    (not (contains line "agents") && not (contains line "commands"));
  let line = Tui.footer_line ~color:false ~width:40 tui in
  check "session under 44 commands fits budget"
    (contains line "ctrl+p commands" && not (contains line "agents"));
  (* wide session: both hints *)
  let line = Tui.footer_line ~color:false ~width:120 tui in
  check "session wide both hints"
    (contains line "shift+tab agents" && contains line "ctrl+p commands");

  (* --- keymap labels / unbound --- *)
  let line =
    Tui.footer_line ~color:false ~width:120
      ~agents_key:(Some "ctrl+a") ~commands_key:(Some "ctrl+k") tui
  in
  check "hint labels follow keymap"
    (contains line "ctrl+a agents" && contains line "ctrl+k commands"
     && not (contains line "shift+tab"));
  let line =
    Tui.footer_line ~color:false ~width:120 ~agents_key:None
      ~commands_key:None tui
  in
  check "unbound hints hidden"
    (not (contains line "agents") && not (contains line "commands"));
  (* unbound commands frees its budget for the indicator *)
  let busy_tui =
    Tui.create ~directory:"/tmp/proj" ~color_enabled:false
      ~context_limits:[ ("prov/m1", 200000) ] (session_with_usage ())
  in
  let line =
    Tui.footer_line ~color:false ~width:50 ~commands_key:None busy_tui
  in
  check "unbound commands frees indicator room"
    (contains line "101k" && not (contains line "commands"));

  (* --- busy cluster: pill + indicator + commands, no agents --- *)
  let line =
    Tui.footer_line ~color:false ~width:120
      ~prefix:[ ("⠋ 2 working", "⠋ 2 working") ] busy_tui
  in
  check "busy pill shown" (contains line "2 working");
  check "busy indicator shown" (contains line "101k");
  check "busy commands shown" (contains line "ctrl+p commands");
  check "busy agents hidden" (not (contains line "agents"));

  (* showDetails off (interrupt armed, narrow): pill stays,
     indicator and commands hide *)
  let line =
    Tui.footer_line ~color:false ~width:120 ~show_details:false
      ~prefix:[ ("⠋ 2 working", "⠋ 2 working") ] busy_tui
  in
  check "showDetails off keeps pill" (contains line "2 working");
  check "showDetails off hides indicator" (not (contains line "101k"));
  check "showDetails off hides commands"
    (not (contains line "commands"));

  (* running left status replaces the location label *)
  let line =
    Tui.footer_line ~color:false ~width:120
      ~left:("         esc interrupt", "         esc interrupt")
      busy_tui
  in
  check "running left interrupt" (contains line "esc interrupt");
  check "running no location" (not (contains line "/tmp/proj"));
  check "running indicator right" (contains line "101k");

  (* non-interactive hints dim (color on: escape present, and the
     plain text still reads the same) *)
  let colored =
    Tui.create ~directory:"/tmp/proj" ~color_enabled:true empty
  in
  let interactive_line = Tui.footer_line ~width:120 colored in
  let dim_line =
    Tui.footer_line ~width:120 ~interactive:false colored
  in
  check "non-interactive hints differ" (interactive_line <> dim_line);
  check "non-interactive hints still read"
    (contains dim_line "agents" && contains dim_line "commands");

  (* hints off: indicator stays, hints go *)
  let line =
    Tui.footer_line ~color:false ~width:120 ~hints:false busy_tui
  in
  check "hints off keeps indicator" (contains line "101k");
  check "hints off hides commands" (not (contains line "commands"));

  (* --- session list delete confirm key --- *)
  let now = Message.now_ms () in
  let entry =
    Tui_dialog.make_session_entry ~id:"ses_a" ~title:"Alpha"
      ~directory:"/tmp/proj" ~project_id:"proj1" ~created_ms:now
      ~updated_ms:now ()
  in
  let dialog_with bindings =
    Tui_dialog.session_dialog ~color_enabled:false
      ~to_delete:"ses_a" ?keybinds:bindings ~directory:"/tmp/proj"
      ~project_id:"proj1" [ entry ]
  in
  let titles dialog =
    List.map
      (fun (item : Tui_dialog.item) -> item.title)
      dialog.Tui_dialog.options
  in
  check "delete confirm default key"
    (titles (dialog_with None) = [ "Press ctrl+d again to confirm" ]);
  let unbound =
    Tui_keybind.resolve
      (Json.Object
         [
           ( "keybinds",
             Json.Object [ ("session.delete", Json.String "none") ] );
         ])
  in
  check "delete confirm unbound key empty"
    (titles (dialog_with (Some unbound))
     = [ "Press  again to confirm" ]);
  let rebound =
    Tui_keybind.resolve
      (Json.Object
         [
           ( "keybinds",
             Json.Object
               [ ("session.delete", Json.String "ctrl+shift+d") ] );
         ])
  in
  check "delete confirm rebound key"
    (titles (dialog_with (Some rebound))
     = [ "Press ctrl+shift+d again to confirm" ]);

  (* --- pinned behaviour already matching upstream --- *)
  (* home footer visibility thresholds (home/footer.tsx) *)
  check "logo forms"
    (Tui.logo_width ~width:80 ~height:24 = 39
     && Tui.logo_width ~width:30 ~height:24 = 19
     && Tui.logo_width ~width:20 ~height:24 = 4
     && Tui.logo_width ~width:80 ~height:11 = 0);
  (* sidebar MCP collapsed suffix shows even at <= 2 servers
     (mcp.tsx: suffix on !open, rows still shown), Todo suffix
     only when foldable (todo.tsx: list > 2 && !open) *)
  let sidebar =
    Tui_sidebar.create_sidebar ~color_enabled:false ~mcp_open:false
      ~mcp:
        [
          { Tui_sidebar.name = "a"; status = Tui_sidebar.Connected };
          { Tui_sidebar.name = "b"; status = Tui_sidebar.Failed };
        ]
      ~todo_open:false
      ~todos:
        [
          { Tui_sidebar.content = "one"; status = Tui_sidebar.Pending };
          { Tui_sidebar.content = "two"; status = Tui_sidebar.Pending };
        ]
      ()
  in
  let lines =
    Tui_sidebar.render_sidebar ~color:false ~width:42 ~height:30
      sidebar
    |> String.concat "\n"
  in
  check "mcp collapsed suffix at 2" (contains lines "(1 active, 1 error)");
  check "mcp rows still shown at 2" (contains lines "Connected");
  check "todo no suffix at 2" (not (contains lines "remaining"));
  check "todo rows shown at 2" (contains lines "one");
  (* tab detail / overflow widths (session-tabs-model.ts) *)
  check "tab overflow width"
    (Tui_sidebar.session_tab_overflow_width 9 = 3
     && Tui_sidebar.session_tab_overflow_width 10 = 4);
  print_endline "par277 ok"
