(* par325: sidebar/tabs/session rescan vs opencode v2.6.6
   (component/dialog-session-list.tsx, context/session-tabs.tsx +
   session-tabs-model.ts, context/local.tsx pins/slots,
   app.tsx session.deleted, routes/session/sidebar.tsx;
   read as text only).

   Gaps fixed:
   - closeSessionTab with an empty strip / negative lastIndex
     picks no neighbour (tabs[min(last, length-1)] is undefined);
     the port raised on List.nth_opt with a negative index.
   - session.deleted removes the tab and its closed-stack entry
     (recently-closed must not offer a deleted session) and drops
     its prompt draft; an empty raw title reads the generic
     "The current session was deleted" (title is falsy).
   - an empty parentID is falsy everywhere the session family is
     read: quick-switch slots, tab status / session-list gutter
     root walks, session.parent, and the tab opened on entering
     a session -- which is the root tab, walking the whole parent
     chain, so a grandchild never spawns its own tab. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par325: " ^ name)

let now = Message.now_ms ()

let entry ?parent_id ?gutter id title =
  Tui_dialog.make_session_entry ~id ~title ~directory:"/tmp/proj"
    ~project_id:"proj1" ?parent_id ?gutter
    ~created_ms:(Int64.sub now 1000L) ~updated_ms:now ()

let tab id = Tui_sidebar.make_tab ~title:id id

let tab_ids state =
  List.map
    (fun (t : Tui_sidebar.tab) -> t.session_id)
    state.Tui_app.tabs.Tui_sidebar.tabs

(* --- closeSessionTab neighbour edge cases --- *)
let () =
  let tabs, next =
    Tui_sidebar.close_tab ~last_index:0 [] "ses_gone"
  in
  check "close in empty strip" (tabs = [] && next = None);
  let _, next =
    Tui_sidebar.close_tab ~last_index:(-1) [ tab "a"; tab "b" ] "gone"
  in
  check "negative last index picks none" (next = None);
  let _, next =
    Tui_sidebar.close_tab ~last_index:5 [ tab "a"; tab "b" ] "gone"
  in
  check "last index clamps to tail" (next = Some "b")

(* --- remove_tab: deleted session leaves strip + closed stack --- *)
let () =
  let state = Tui_sidebar.create_tabs [ tab "a"; tab "b" ] "b" in
  let state =
    {
      state with
      Tui_sidebar.closed =
        [
          { Tui_sidebar.tab = tab "b"; index = 1 };
          { Tui_sidebar.tab = tab "c"; index = 0 };
        ];
    }
  in
  let state = Tui_sidebar.remove_tab state "b" in
  check "deleted tab removed"
    (List.map (fun (t : Tui_sidebar.tab) -> t.session_id) state.tabs
     = [ "a" ]);
  check "deleted closed entry pruned"
    (List.map
       (fun (e : Tui_sidebar.closed_tab) -> e.tab.session_id)
       state.closed
     = [ "c" ]);
  check "active cleared" (state.active = "");
  let state = Tui_sidebar.remove_tab state "zzz" in
  check "removing unknown tab is a no-op"
    (List.length state.tabs = 1 && List.length state.closed = 1)

let screens =
  { Tui_screens.default_data with workspace_project_id = "proj1" }

(* --- empty parentID: quick-switch slot + gutter family --- *)
let () =
  let sessions =
    [
      entry ~parent_id:"" "ses_root" "Root";
      entry ~parent_id:"ses_root" ~gutter:"!" "ses_kid" "Kid";
      entry ~parent_id:"" ~gutter:"\u{25d0}" "ses_other" "Other";
    ]
  in
  let current = Session.create_new ~title:"Current" () in
  Session.add_user current "hi";
  let tui = Tui.create ~agent:"build" ~directory:"/tmp/proj" current in
  let state =
    Tui_app.create ~width:120 ~height:40 ~sessions
      ~session_pinned:[ "ses_root"; "ses_kid" ]
      ~session_tabs_enabled:false ~screens tui
  in
  check "empty-parent pin is a quick slot"
    (Tui_app.quick_switch_slots state = [ "ses_root" ]);
  let gutters = Tui_app.sessions_with_gutters state in
  let gutter id =
    (List.find (fun (e : Tui_dialog.session_entry) -> e.id = id) gutters)
      .gutter
  in
  check "child permission marks empty-parent root"
    (gutter "ses_root" = Some "!");
  (* the other empty-parent root is its own family: its running
     gutter does not leak into ses_root, and vice versa *)
  check "empty-parent roots are separate families"
    (gutter "ses_other" = Some "\u{25d0}")

(* --- entering a grandchild opens/keeps the root tab --- *)
let () =
  let sessions =
    [
      entry "ses_root" "Root title";
      entry ~parent_id:"ses_root" "ses_child" "Child";
    ]
  in
  let current = Session.create_new ~title:"Current" () in
  Session.add_user current "hi";
  let tui = Tui.create ~agent:"build" ~directory:"/tmp/proj" current in
  let state =
    Tui_app.create ~width:120 ~height:40 ~sessions ~screens tui
  in
  let grandchild =
    Session.create_new ~parentID:"ses_child" ~title:"Grandchild" ()
  in
  Session.add_user grandchild "hi";
  let state = Tui_app.switch_session state grandchild in
  check "grandchild opens root tab, not its own"
    (List.mem "ses_root" (tab_ids state)
     && not (List.mem (Session.id grandchild) (tab_ids state))
     && not (List.mem "ses_child" (tab_ids state)));
  check "root tab is active"
    (state.Tui_app.tabs.Tui_sidebar.active = "ses_root");
  let root_tab =
    List.find
      (fun (t : Tui_sidebar.tab) -> t.session_id = "ses_root")
      state.Tui_app.tabs.Tui_sidebar.tabs
  in
  check "root tab carries root title" (root_tab.title = Some "Root title");
  (* empty parentID entering: its own tab, not a tab for "" *)
  let orphan =
    Session.create_new ~parentID:"" ~title:"Orphan" ()
  in
  Session.add_user orphan "hi";
  let state = Tui_app.switch_session state orphan in
  check "empty-parent session opens its own tab"
    (List.mem (Session.id orphan) (tab_ids state)
     && not (List.mem "" (tab_ids state)))

(* --- deleting from the session list prunes tab + closed stack;
       empty title toast is the generic message --- *)
let () =
  let current =
    Session.create_new ~title:""
      ~location:{ Session.directory = "/tmp/proj"; workspaceID = None }
      ()
  in
  Session.add_user current "hi";
  let sessions = [ entry (Session.id current) "Current" ] in
  let tui = Tui.create ~agent:"build" ~directory:"/tmp/proj" current in
  let state =
    Tui_app.create ~width:120 ~height:40 ~sessions ~screens tui
  in
  check "current tab present before delete"
    (List.mem (Session.id current) (tab_ids state));
  let state =
    {
      state with
      Tui_app.tabs =
        {
          state.Tui_app.tabs with
          Tui_sidebar.closed =
            [
              {
                Tui_sidebar.tab = tab (Session.id current);
                index = 0;
              };
            ];
        };
      tab_drafts = [ (Session.id current, state.Tui_app.input) ];
    }
  in
  let state, _ = Tui_app.dispatch_command state "session.list" in
  let state, _ =
    Tui_app.step_term_event state (`Key (`ASCII 'd', [ `Ctrl ]))
  in
  let state, action =
    Tui_app.step_term_event state (`Key (`ASCII 'd', [ `Ctrl ]))
  in
  check "delete action" (action = Tui_app.Session_delete (Session.id current));
  check "deleted tab gone from strip"
    (not (List.mem (Session.id current) (tab_ids state)));
  check "deleted session gone from closed stack"
    (state.Tui_app.tabs.Tui_sidebar.closed = []);
  check "deleted draft dropped" (state.Tui_app.tab_drafts = []);
  check "empty title generic toast"
    (state.Tui_app.toast = Some "The current session was deleted")

let () = print_endline "test_par325 ok"
