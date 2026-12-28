open Ocaml_opencode_lib

(* par248 session/home/timeline/share/export scan vs original
   2.6.6 (routes/home.tsx, component/dialog-session-list.tsx,
   routes/session/dialog-{timeline,fork,message}.tsx,
   ui/dialog-export-{options,result}.tsx, routes/session
   commands, app.tsx session.new/clear/quick_switch,
   config/new-session-location.ts, config/keybind.ts):
   - fork settle/failure clears the dialog (dialog.clear()),
     it does not reopen the fork list over the new session
   - session.quick_switch.1-9 registers only with tabs disabled
     and navigates to the pinned slot (roots, unarchived, 9 max);
     leader+digit is tab-select only with tabs enabled
   - session list footer: action labels + delete-arm title read
     the resolved keybinds (unbound actions hide), deleting row
     uses destructive.focused, legacy grouping puts actions and
     the switch hint left / scope right, new designs scope left
     / actions right with no switch hint
   - /new and /clear honor session.new_location (launch default,
     inherit keeps the active location)
   - share/unshare stay removed: no slash, deprecated keybinds *)

let check name cond = if not cond then failwith ("test_par248: " ^ name)

let contains haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec go i =
    i + n <= h && (String.sub haystack i n = needle || go (i + 1))
  in
  n = 0 || go 0

let now = Message.now_ms ()

let entry ?parent_id ?(archived = false) id title =
  {
    (Tui_dialog.make_session_entry ~id ~title ~directory:"/tmp"
       ~project_id:"proj1" ?parent_id
       ~created_ms:(Int64.sub now 1000L) ~updated_ms:now ())
    with
    Tui_dialog.archived
  }

let sessions =
  [
    entry "ses_a" "Alpha";
    entry "ses_b" "Beta";
    entry ~parent_id:"ses_a" "ses_kid" "Kid";
    entry ~archived:true "ses_old" "Old";
  ]

let current =
  Session.create_new ~title:"Current"
    ~location:{ Session.directory = "/usr"; workspaceID = None }
    ()

let () = Session.add_user current "hi"

let tui = Tui.create ~agent:"build" ~directory:"/usr" current

let screens =
  {
    Tui_screens.default_data with
    workspace_project_id = "proj1";
    launch_directory = "/tmp";
  }

let make_state ?(tabs = false) ?(pinned = [ "ses_b"; "ses_kid"; "ses_old"; "ses_a" ])
    ?(screens = screens) () =
  Tui_app.create ~width:120 ~height:40 ~sessions ~session_pinned:pinned
    ~session_tabs_enabled:tabs ~screens tui

let render state =
  Tui_app.render_lines ~color:false ~width:120 ~height:40 state
  |> String.concat "\n"

let () =
  (* --- fork settle/failure clears the dialog --- *)
  let state = make_state () in
  let state, _ = Tui_app.dispatch_command state "session.fork" in
  check "fork dialog open" (contains (render state) "Full session");
  let forked =
    Session.create_new ~title:"Forked"
      ~location:{ Session.directory = "/usr"; workspaceID = None }
      ()
  in
  let settled =
    Tui_app.fork_settled state forked ~restored_prompt:(Some "hi")
  in
  check "fork settled closes dialog" (settled.Tui_app.dialog = None);
  check "fork settled toast" (contains (render settled) "Forked session");
  check "fork settled prompt restored"
    (settled.Tui_app.input.Tui_input.text = "hi");
  let failed = Tui_app.fork_failed state "boom" in
  check "fork failed closes dialog" (failed.Tui_app.dialog = None);
  check "fork failed toast" (contains (render failed) "boom");

  (* --- quick switch slots: pinned roots, unarchived --- *)
  let state = make_state () in
  check "slots skip child/archived"
    (Tui_app.quick_switch_slots state = [ "ses_b"; "ses_a" ]);
  let _, action = Tui_app.dispatch_command state "session.quick_switch.1" in
  check "quick switch 1 activates first slot"
    (action = Tui_app.Activate_session "ses_b");
  let _, action = Tui_app.dispatch_command state "session.quick_switch.2" in
  check "quick switch 2 activates second slot"
    (action = Tui_app.Activate_session "ses_a");
  let _, action = Tui_app.dispatch_command state "session.quick_switch.3" in
  check "quick switch empty slot is a no-op"
    (action = Tui_app.Continue);
  let tabs_state = make_state ~tabs:true () in
  let _, action =
    Tui_app.dispatch_command tabs_state "session.quick_switch.1"
  in
  check "quick switch disabled with tabs" (action = Tui_app.Continue);

  (* leader+digit: quick switch without tabs, tab select with *)
  let leader_digit state digit =
    let state, _ =
      Tui_app.step_term_event state (`Key (`ASCII 'x', [ `Ctrl ]))
    in
    Tui_app.step_term_event state (`Key (`ASCII digit, []))
  in
  let _, action = leader_digit state '2' in
  check "leader+2 quick switches without tabs"
    (action = Tui_app.Activate_session "ses_a");
  let _, action = leader_digit state '0' in
  check "leader+0 is not a quick slot" (action = Tui_app.Continue);

  (* --- session list footer grouping / labels --- *)
  let dialog ?keybinds ?(new_designs = true) ?(tabs = false) () =
    Tui_dialog.session_dialog ?keybinds ~new_designs
      ~tabs_enabled:tabs ~pinned:[ "ses_b"; "ses_a" ]
      ~directory:"/tmp" ~project_id:"proj1" ~project_name:"proj"
      sessions
  in
  let d = dialog () in
  check "new designs footer: scope left, actions right"
    (d.Tui_dialog.footer_actions
     = [
         ("all projects", "ctrl+a");
         ("pin/unpin", "ctrl+f");
         ("delete", "ctrl+d");
         ("rename", "ctrl+r");
       ]
    && d.footer_secondary = 1);
  let d = dialog ~new_designs:false () in
  check "legacy footer: actions + switch left, scope right"
    (d.Tui_dialog.footer_actions
     = [
         ("pin/unpin", "ctrl+f");
         ("delete", "ctrl+d");
         ("rename", "ctrl+r");
         ("switch", "ctrl+x 1-9");
         ("all projects", "ctrl+a");
       ]
    && d.footer_secondary = 4);
  let d = dialog ~new_designs:false ~tabs:true () in
  check "legacy tabs footer: no pin, no switch hint"
    (d.Tui_dialog.footer_actions
     = [
         ("delete", "ctrl+d");
         ("rename", "ctrl+r");
         ("all projects", "ctrl+a");
       ]
    && d.footer_secondary = 2);
  (* remapped / unbound keybinds drive labels and visibility *)
  let bindings =
    Tui_keybind.resolve
      (Json.Object
         [
           ( "keybinds",
             Json.Object
               [
                 ("session.delete", Json.String "ctrl+shift+d");
                 ("session.rename", Json.String "none");
               ] );
         ])
  in
  let d = dialog ~keybinds:bindings () in
  check "footer labels follow keybinds, unbound hides"
    (d.Tui_dialog.footer_actions
     = [
         ("all projects", "ctrl+a");
         ("pin/unpin", "ctrl+f");
         ("delete", "ctrl+shift+d");
       ]);
  let options =
    Tui_dialog.session_options ~now_ms:now ~to_delete:"ses_a"
      ~delete_label:"ctrl+shift+d" ~directory:"/tmp"
      ~project_id:"proj1" ~filter:"" sessions
  in
  check "delete arm title uses the bound key"
    ((List.find
        (fun (i : Tui_dialog.item) -> i.value = "ses_a")
        options)
       .Tui_dialog.title
     = "Press ctrl+shift+d again to confirm");
  (* deleting row colors: destructive.focused *)
  let theme = Tui_theme.default in
  let options =
    Tui_dialog.session_options ~theme ~now_ms:now ~to_delete:"ses_a"
      ~directory:"/tmp" ~project_id:"proj1" ~filter:"" sessions
  in
  let deleting =
    List.find (fun (i : Tui_dialog.item) -> i.value = "ses_a") options
  in
  check "deleting row bg focused"
    (deleting.Tui_dialog.row_bg
     = Some theme.Tui_theme.background_action_destructive.focused);
  check "deleting row fg focused"
    (deleting.Tui_dialog.row_fg
     = Some theme.Tui_theme.text_action_destructive.focused);
  check "shortcut label expands leader"
    (Tui_dialog.shortcut_label bindings "session.quick_switch.1"
     = Some "ctrl+x 1");
  check "quick switch range wording"
    (Tui_dialog.quick_switch_range "ctrl+x 1" "ctrl+x 9" = "ctrl+x 1-9"
    && Tui_dialog.quick_switch_range "alt+1" "ctrl+9"
       = "alt+1 through ctrl+9");

  (* --- /new and /clear location --- *)
  let state = make_state () in
  let state, _ = Tui_app.dispatch_command state "session.new" in
  let fresh = (Tui_app.tui state).Tui.session in
  check "launch default: home in launch directory"
    (fresh.Session.location.directory = "/tmp");
  let inherit_screens =
    { screens with Tui_screens.session_new_location = "inherit" }
  in
  let state = make_state ~screens:inherit_screens () in
  let state, _ = Tui_app.dispatch_command state "session.clear" in
  let fresh = (Tui_app.tui state).Tui.session in
  check "inherit: home keeps active location"
    (fresh.Session.location.directory = "/usr");

  (* --- share/unshare removed upstream --- *)
  check "no /share slash" (Tui_slash.resolve "share" = None);
  check "no /unshare slash" (Tui_slash.resolve "unshare" = None);
  let deprecated name =
    List.exists
      (fun (d : Tui_keybind.definition) ->
        d.name = name && d.default = "none"
        && d.description = "Deprecated: session sharing was removed")
      Tui_keybind.definitions
  in
  check "session.share keybind deprecated" (deprecated "session.share");
  check "session.unshare keybind deprecated"
    (deprecated "session.unshare");

  (* --- export dialog defaults (DialogExportOptions.show true) --- *)
  let state = make_state () in
  let state, _ = Tui_app.dispatch_command state "session.export" in
  check "export dialog opens" (contains (render state) "Export session");
  check "export defaults markdown/thinking/tools"
    (state.Tui_app.export_options.Tui_screens.export_format
     = Tui_screens.Export_markdown
    && state.export_options.export_thinking
    && state.export_options.export_tools
    && not state.export_options.export_sanitize
    && state.export_options.export_location
       = Tui_screens.Export_project);
  (* compact entry: no confirm panel, queued row + command *)
  let state = make_state () in
  let state, action = Tui_app.dispatch_command state "session.compact" in
  check "compact dispatches directly"
    (action = Tui_app.Command "session.compact"
    && state.Tui_app.dialog = None && state.panel = None);
  check "compaction queued row" (contains (render state) "Compaction queued");
  print_endline "test_par248 ok"
