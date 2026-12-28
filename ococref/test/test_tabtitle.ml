open Ocaml_opencode_lib

let assert_ cond msg = if not cond then failwith msg

let () =
  (* selection navigates only: stored order never changes *)
  let tabs =
    List.map
      (fun id -> Tui_sidebar.make_tab ~title:id id)
      [ "ses_a"; "ses_b"; "ses_c" ]
  in
  let state0 = Tui_sidebar.create_tabs ~color_enabled:false tabs "ses_a" in
  let state0, _ = Tui_sidebar.activate state0 "ses_c" in
  assert_
    (List.map
       (fun (t : Tui_sidebar.tab) -> t.session_id)
       state0.Tui_sidebar.tabs
     = [ "ses_a"; "ses_b"; "ses_c" ])
    "activate keeps order";
  let state =
    Tui_sidebar.create_tabs ~color_enabled:false tabs
      "ses_a"
  in
  let state, _ = Tui_sidebar.activate state "ses_b" in
  assert_
    (List.map
       (fun (t : Tui_sidebar.tab) -> t.session_id)
       state.Tui_sidebar.tabs
     = [ "ses_a"; "ses_b"; "ses_c" ])
    "activate keeps stored order";
  (* tick folds generated title into the tab snapshot *)
  let session = Session.create_new () in
  Session.add_user session "hello penguins";
  let tui =
    Tui.create ~model:"m" ~provider:"test" ~directory:"/tmp/proj"
      ~color_enabled:false session
  in
  let app = Tui_app.create ~width:160 ~height:40 tui in
  session.title <- Some "Penguin facts";
  let app = Tui_app.tick app in
  let tab = List.hd app.Tui_app.tabs.Tui_sidebar.tabs in
  assert_ (tab.title = Some "Penguin facts") "tab renamed by tick";
  assert_ (not tab.draft) "tab no longer draft";
  (* idle tick identity once settled *)
  assert_ (Tui_app.tick app == app) "idle tick identity";
  print_endline "test_tabtitle ok"
