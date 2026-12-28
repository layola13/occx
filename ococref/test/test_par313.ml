(* par313: home/sidebar/session tabs/footer/terminal-diff rescan
   vs opencode v2.6.6 TS TUI (routes/home.tsx,
   feature-plugins/{home,prompt}/footer.tsx,
   feature-plugins/sidebar/{context,limit,mcp,todo,footer}.tsx,
   component/session-tabs.tsx, context/session-tabs.tsx,
   routes/session/composer/*-tab.tsx, component/terminal-pane.tsx,
   feature-plugins/system/diff-viewer*.tsx,
   util/{marquee,project,todo,session,diff}.ts; read as text only).

   Gaps fixed:
   - marquee_text (session tab titles): the offset landing inside
     a wide grapheme skips it whole (marqueeTextParts), instead of
     dropping columns byte-wise into invalid UTF-8.
   - home footer: a deactivated opencode.home.footer mounts no
     MCP/plugin segments, so its row clicks nothing either.
   - recently-closed menu: the live title wins via ?? and the
     menu renders title || "Untitled session", so a live empty
     title reads Untitled, not the stored closed title.
   - projectName: canonical "/" reads the fallback directory's
     basename even when a project name is stored.
   - diff source Base row: a reported empty base name ("vs ")
     describes as "", not "Choose…".
   - sessionTodos: an empty revert boundary id is falsy and
     slices nothing. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par313: " ^ name)

let contains hay needle =
  let lh = String.length hay and ln = String.length needle in
  let rec go i = i + ln <= lh && (String.sub hay i ln = needle || go (i + 1)) in
  ln = 0 || go 0

(* --- util/marquee.ts wide graphemes --- *)
let () =
  let title = "\u{4f60}\u{597d}\u{4e16}\u{754c}\u{4f60}\u{597d}" in
  (* offset 1 falls inside the first wide grapheme: it is skipped
     whole, the frame starts at the second grapheme *)
  check "marquee offset inside wide grapheme"
    (Tui_sidebar.marquee_text title 5 1
     = "\u{597d}\u{4e16}");
  check "marquee offset at wide grapheme edge"
    (Tui_sidebar.marquee_text title 5 2
     = "\u{597d}\u{4e16}");
  check "marquee ascii unchanged"
    (Tui_sidebar.marquee_text "abcdefghij" 5 3 = "defgh");
  check "marquee fitting title static"
    (Tui_sidebar.marquee_text "abc" 5 3 = "abc")

(* --- util/project.ts projectName canonical "/" --- *)
let () =
  let lookup _ = Some (Some "Stored name", "/") in
  let name, _ =
    Tui_data.project_name_of ~project_info:lookup ~project_id:"p"
      ~directory:"/tmp/proj" ()
  in
  check "canonical root reads fallback basename" (name = Some "proj");
  let lookup _ = Some (Some "", "/") in
  let name, _ =
    Tui_data.project_name_of ~project_info:lookup ~project_id:"p"
      ~directory:"/tmp/proj" ()
  in
  check "empty name canonical root reads fallback" (name = Some "proj");
  let lookup _ = Some (Some "Stored name", "/tmp/canonical") in
  let name, _ =
    Tui_data.project_name_of ~project_info:lookup ~project_id:"p"
      ~directory:"/tmp/proj" ()
  in
  check "stored name still wins off root" (name = Some "Stored name")

(* --- app state fixtures --- *)
let home_session =
  Session.create_new
    ~location:{ Session.directory = "/tmp/proj"; workspaceID = None }
    ()

let home_tui =
  Tui.create ~agent:"build" ~directory:"/tmp/proj" ~color_enabled:false
    home_session

let mcp : Tui_dialogs.mcp_server =
  { name = "srv"; status = "connected"; error = None; integration_id = None }

let home_state () =
  Tui_app.create ~width:100 ~height:40 ~mcp_servers:[ mcp ]
    ~plugin_failed:1 home_tui

let step state event = fst (Tui_app.step_term_event state event)

let click state x y =
  let state = step state (`Mouse (`Press `Left, (x, y), [])) in
  step state (`Mouse (`Release, (x, y), []))

let render state =
  Tui_app.render_lines ~color:false ~width:100 ~height:40 state
  |> String.concat "\n"

(* --- home footer click gated on the builtin --- *)
let () =
  let state = home_state () in
  check "home footer rendered" (contains (render state) "1 MCP /mcps");
  (* footer row is the last row; MCP segment starts at paddingLeft 2 *)
  let clicked = click state 4 39 in
  check "home footer MCP click opens mcps"
    (contains (render clicked) "srv");
  let disabled =
    { (home_state ()) with Tui_app.plugin_disabled = [ "opencode.home.footer" ] }
  in
  check "disabled home footer not rendered"
    (not (contains (render disabled) "1 MCP"));
  let clicked = click disabled 4 39 in
  check "disabled home footer click inert"
    (clicked.Tui_app.dialog = None && clicked.Tui_app.panel = None);
  (* legacy id form disables it too *)
  let disabled =
    { (home_state ()) with Tui_app.plugin_disabled = [ "opencode.home" ] }
  in
  let clicked = click disabled 4 39 in
  check "legacy-disabled home footer click inert"
    (clicked.Tui_app.dialog = None && clicked.Tui_app.panel = None)

(* --- recently-closed menu live empty title --- *)
let () =
  let closed =
    Tui_sidebar.record_closed []
      (Tui_sidebar.make_tab ~title:"Old title" "ses_closed")
      0
  in
  let app =
    {
      (home_state ()) with
      Tui_app.tabs =
        { (home_state ()).Tui_app.tabs with closed };
      tab_menu = Some (0, 0, None, None, None);
      sessions =
        [ Tui_dialog.make_session_entry ~id:"ses_closed" ~title:"" () ];
    }
  in
  let titles =
    List.map
      (fun (action : Tui_app.tab_menu_action) -> action.menu_title)
      (Tui_app.tab_menu_actions app)
  in
  check "live empty title reads Untitled"
    (List.mem "Untitled session" titles
     && not (List.mem "Old title" titles));
  (* no live session: the stored title still shows *)
  let app = { app with Tui_app.sessions = [] } in
  let titles =
    List.map
      (fun (action : Tui_app.tab_menu_action) -> action.menu_title)
      (Tui_app.tab_menu_actions app)
  in
  check "stored title without live session" (List.mem "Old title" titles)

(* --- diff source Base row empty reported name --- *)
let () =
  let state = home_state () in
  let state =
    {
      state with
      Tui_app.screens =
        {
          state.Tui_app.screens with
          Tui_screens.diff_source_detail = Some "vs ";
          diff_base = None;
        };
    }
  in
  let state = Tui_app.open_dialog state Tui_app.Diff_source in
  let text = render state in
  check "diff source dialog opens" (contains text "Diff source");
  check "empty base name not Choose" (not (contains text "Choose"))

(* --- util/todo.ts empty revert boundary --- *)
let () =
  let model : Message.model_ref =
    { providerID = "test"; id = "m"; variant = None }
  in
  let todowrite =
    Message.Tool
      {
        id = "tool_a";
        name = "todowrite";
        executed = None;
        native = None;
        state =
          Message.Completed
            {
              input =
                [
                  ( "todos",
                    Message.Array
                      [
                        Message.Object
                          [
                            ("content", Message.String "kept");
                            ("status", Message.String "pending");
                          ];
                      ] );
                ];
              content = [];
              metadata = None;
            };
        time_created = 2L;
        time_ran = Some 2L;
        time_completed = Some 3L;
      }
  in
  let session = Session.create "ses_par313_todo" in
  (* a message whose id is the empty boundary id itself *)
  ignore (Session.add_message session (Message.user ~id:"" "redo"));
  ignore
    (Session.add_message session
       (Message.assistant ~id:"msg_a" ~agent:"build" ~model [ todowrite ]));
  session.revert <-
    Some
      {
        Session.messageID = "";
        partID = None;
        snapshot = None;
        files = None;
      };
  check "empty boundary slices nothing"
    (List.map
       (fun (t : Tui_sidebar.todo) -> t.content)
       (Tui_wiring.todos_of_session session)
     = [ "kept" ]);
  print_endline "test_par313 ok"
