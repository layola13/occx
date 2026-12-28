(* par401: sidebar/diff/mini/form rescan vs opencode v2.6.6
   (read as text only: cli-rs tui routes/session/{sidebar,form}.rs,
   plugins/diffs/{keys,viewer}.rs, mini footers/{form,mod}.rs;
   tui routes/session/form.tsx, config/keybind.ts). Sidebar
   toggle stays session-route only (home no-op).

   Gaps fixed:
   - session form custom-row typing interceptor (form.tsx
     keymap.intercept / form.rs install): while the custom row
     is selected and the edit is not open, a typed character is
     consumed as custom input before the plain layer -- "h"/"l"
     do not switch tabs, "j"/"k" do not move the selection and
     a digit does not pick that row; each starts the custom
     answer with itself. Arrows still navigate, and mini keeps
     its h/l tab navigation even on the custom row
     (footers/mod.rs form_key), delegating them as arrows.
   - diff viewer arrows (diffs/keys.rs): there is no left/right
     action -- the file tree is mouse-controlled and
     diff.expand/diff.collapse are deprecated "none". An
     unbound Left/Right used to toggle the selected file's
     parent directory in the tree.
   - sidebar palette title (sidebar.rs toggle_title): "Show /
     Hide sidebar" follows where the sidebar actually is, not
     the legacy visible flag -- narrow auto (and config hide /
     child / a right pane) read "Show sidebar" while the flag
     was still true. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par401: " ^ name)

(* --- form custom-row interceptor --- *)

let choice_field () =
  Form_present.make_field ~key:"pick" ~title:"Pick" ~custom:true
    ~options:[ ("a", "A", None); ("b", "B", None) ]
    "string"

let bool_field () =
  Form_present.make_field ~key:"ok" ~title:"OK" "boolean"

let form_view () =
  Form_present.create_view ~title:"Pick"
    ~fields:[ choice_field (); bool_field () ]

let on_custom view = { view with Form_present.selected = 2 }

let () =
  List.iter
    (fun text ->
      let view, outcome =
        Form_present.step_view (on_custom (form_view ()))
          (Form_present.Char_key text)
      in
      check
        ("custom row typing " ^ text ^ " starts the answer")
        (outcome = None && view.editing && view.tab = 0
        && view.selected = 2 && view.text = text
        && Form_present.answer_of view "pick" = Some (Json.String text)))
    [ "h"; "l"; "j"; "k"; "1"; "x" ];
  (* off the custom row the plain layer still owns those keys *)
  let view, _ =
    Form_present.step_view (form_view ()) (Form_present.Char_key "j")
  in
  check "j moves off custom row" (view.selected = 1 && not view.editing);
  let view, _ =
    Form_present.step_view (form_view ()) (Form_present.Char_key "l")
  in
  check "l switches tab off custom row" (view.tab = 1);
  let view, _ =
    Form_present.step_view (form_view ()) (Form_present.Char_key "1")
  in
  check "digit picks off custom row"
    (view.tab = 1
    && Form_present.answer_of view "pick" = Some (Json.String "a"));
  (* arrows still navigate from the custom row *)
  let view, _ =
    Form_present.step_view (on_custom (form_view ()))
      Form_present.Right_key
  in
  check "right arrow switches tab from custom row"
    (view.tab = 1 && not view.editing);
  let view, _ =
    Form_present.step_view (on_custom (form_view ())) Form_present.Down_key
  in
  check "down wraps from custom row" (view.selected = 0 && not view.editing)

(* --- mini keeps h/l navigation on the custom row --- *)

let mini_state () =
  let session = Session.create "ses_par401" in
  let state = Mini_live.create session in
  {
    state with
    Mini_live.form_view =
      Some
        (on_custom
           (Form_present.create_view ~title:"Pick"
              ~fields:[ choice_field (); bool_field () ]));
  }

let mini_view state =
  match state.Mini_live.form_view with
  | Some view -> view
  | None -> failwith "par401: mini form closed"

let () =
  let state, _ = Mini_live.step_form_view (mini_state ()) (Mini.Char "l") in
  check "mini l switches tab from custom row"
    ((mini_view state).tab = 1 && not (mini_view state).editing);
  let state, _ = Mini_live.step_form_view state (Mini.Char "h") in
  check "mini h switches back" ((mini_view state).tab = 0);
  let state, _ = Mini_live.step_form_view (mini_state ()) (Mini.Char "j") in
  check "mini j wraps from custom row"
    ((mini_view state).selected = 0 && not (mini_view state).editing);
  let state, _ = Mini_live.step_form_view (mini_state ()) (Mini.Char "1") in
  check "mini digit picks from custom row"
    ((mini_view state).tab = 1
    && Form_present.answer_of (mini_view state) "pick"
       = Some (Json.String "a"))

(* --- diff arrows do not fold the tree --- *)

let make_state ?(width = 160) () =
  let session = Session.create_new ~title:"Fix the parser" () in
  Session.add_user session "hello";
  let tui =
    Tui.create ~model:"test-model" ~provider:"test"
      ~directory:"/tmp/proj" ~color_enabled:false session
  in
  Tui_app.create ~width ~height:30 tui

let diff_file file : Tui_feature.diff_file =
  {
    file;
    patch = "@@ -1 +1 @@\n-old\n+new\n";
    additions = 1;
    deletions = 1;
    status = "modified";
  }

let () =
  let files = [ diff_file "src/a.ml"; diff_file "src/b.ml" ] in
  let state =
    Tui_app.set_screens (make_state ())
      { Tui_screens.default_data with diff_files = files }
  in
  let state = fst (Tui_app.dispatch_command state "diff.open") in
  let expanded = state.Tui_app.diff_expanded in
  check "diff tree starts expanded" (expanded <> []);
  let state = { state with Tui_app.diff_selected = Some 0 } in
  let state, _ =
    Tui_app.step_term_event state (`Key (`Arrow `Left, []))
  in
  check "diff left does not fold" (state.Tui_app.diff_expanded = expanded);
  let state, _ =
    Tui_app.step_term_event state (`Key (`Arrow `Right, []))
  in
  check "diff right does not fold" (state.Tui_app.diff_expanded = expanded)

(* --- sidebar palette title follows the actual place --- *)

let sidebar_title state =
  Tui_app.palette_dialog_of state ()
  |> Tui_dialog.visible_options
  |> List.find_opt (fun (item : Tui_dialog.item) ->
         item.value = "session.sidebar.toggle")
  |> Option.map (fun (item : Tui_dialog.item) -> item.title)

let () =
  (* narrow auto: hidden, legacy visible flag still true *)
  let narrow = make_state ~width:100 () in
  check "narrow sidebar hidden"
    ((Tui_app.layout narrow).sidebar_width = 0
    && not (Tui_app.layout narrow).sidebar_overlay);
  check "narrow palette says show"
    (sidebar_title narrow = Some "Show sidebar");
  (* wide auto: docked *)
  let wide = make_state ~width:160 () in
  check "wide palette says hide" (sidebar_title wide = Some "Hide sidebar");
  (* narrow explicitly opened: overlay *)
  let opened = fst (Tui_app.dispatch_command narrow "session.sidebar.toggle") in
  check "narrow opened overlay" (Tui_app.layout opened).sidebar_overlay;
  check "overlay palette says hide"
    (sidebar_title opened = Some "Hide sidebar")
