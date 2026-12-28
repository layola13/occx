(* par397: sidebar/diff/mini/form rescan vs opencode v2.6.6
   (read as text only: cli-rs frame/{layout,mod,resize}.rs,
   routes/session/sidebar.rs, mini footers/form.rs,
   routes/session/form.rs; tui mini/footer.form.tsx,
   routes/session/form.tsx). Sidebar toggle stays session-route
   only (home no-op).

   Gaps fixed:
   - sidebar handle drag (frame/mod.rs sidebar_rules): the
     docked sidebar resizes 36..72 leaving the session its
     preferred 64, docks while room - width > 78 (else an
     explicitly opened sidebar overlays at the clamped width),
     a drag past half the minimum hides it live and the
     release keeps what shows (width restored), a click on
     the shown handle hides and a click/drag on the hidden
     right edge shows. Home and overlay have no handle.
   - mini mono form ordinal folds the marker in (">1." /
     " 1."), with the description column and inline-fit width
     counting it.
   - session form custom-row typing interceptor rejects a
     single control / line-separator / paragraph-separator
     character instead of starting the edit with it. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par397: " ^ name)

let contains haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec go i =
    if i + n > h then false
    else if String.sub haystack i n = needle then true
    else go (i + 1)
  in
  n = 0 || go 0

let row_of lines needle =
  let rec go i = function
    | [] -> -1
    | line :: rest -> if contains line needle then i else go (i + 1) rest
  in
  go 0 lines

(* --- clamp / wide (frame/layout.rs, sidebar.rs) --- *)

let () =
  check "clamp default roomy"
    (Tui_sidebar.clamp_sidebar_width 42 200 = 42);
  check "clamp max 72" (Tui_sidebar.clamp_sidebar_width 200 300 = 72);
  check "clamp leaves preferred 64"
    (Tui_sidebar.clamp_sidebar_width 72 120 = 56);
  check "clamp min 36" (Tui_sidebar.clamp_sidebar_width 10 200 = 36);
  check "clamp min beats room"
    (Tui_sidebar.clamp_sidebar_width 42 80 = 36);
  check "wide default boundary"
    (Tui_sidebar.sidebar_wide ~room:121 ~width:42
    && not (Tui_sidebar.sidebar_wide ~room:120 ~width:42));
  check "wide narrow sidebar docks sooner"
    (Tui_sidebar.sidebar_wide ~room:115 ~width:36
    && not (Tui_sidebar.sidebar_wide ~room:114 ~width:36));
  check "wide wide sidebar needs room"
    (not (Tui_sidebar.sidebar_wide ~room:150 ~width:72)
    && Tui_sidebar.sidebar_wide ~room:151 ~width:72)

(* --- sidebar handle drag through the mouse path --- *)

let make_state ?(width = 160) ?(home = false) () =
  let session = Session.create_new ~title:"Fix the parser" () in
  if not home then Session.add_user session "hello";
  let tui =
    Tui.create ~model:"test-model" ~provider:"test"
      ~directory:"/tmp/proj" ~color_enabled:false session
  in
  let tabs =
    Tui_sidebar.create_tabs ~color_enabled:false
      [
        Tui_sidebar.make_tab ~draft:home
          ~title:(if home then "New session" else "Fix the parser")
          (Session.id session);
      ]
      (Session.id session)
  in
  Tui_app.create ~width ~height:30 ~tabs tui

let mouse state kind x y =
  Tui_app.step_term_event state (`Mouse (kind, (x, y), []))

let press state x = fst (mouse state (`Press `Left) x 5)
let drag state x = fst (mouse state `Drag x 5)
let release state x = mouse state `Release x 5

let () =
  (* docked at 42 in 160: handle columns 117..118; drag to
     x=100 wants 60 wide, release commits it, still shown *)
  let state = make_state () in
  check "docked default" ((Tui_app.layout state).sidebar_width = 42);
  let state = press state 117 in
  let state = drag state 100 in
  check "drag resizes live" ((Tui_app.layout state).sidebar_width = 60);
  let state, action = release state 100 in
  check "release commits width"
    ((Tui_app.layout state).sidebar_width = 60
    && action
       = Tui_app.Layout_changed
           [ ("sidebarWidth", Json.Number "60") ]);
  (* drag past the collapse threshold hides live; the release
     keeps it hidden, persists hide, and restores the width *)
  let state = press state 99 in
  let state = drag state 150 in
  check "drag past half minimum hides live"
    ((Tui_app.layout state).sidebar_width = 0
    && not (Tui_app.layout state).sidebar_overlay);
  let state, action = release state 150 in
  check "release hidden persists hide"
    ((Tui_app.layout state).sidebar_width = 0
    && action
       = Tui_app.Layout_changed [ ("sidebar", Json.String "hide") ]);
  (* a click on the hidden right edge shows it at the width it
     had, persisting auto *)
  let state = press state 159 in
  let state, action = release state 159 in
  check "edge click shows at restored width"
    ((Tui_app.layout state).sidebar_width = 60
    && action
       = Tui_app.Layout_changed [ ("sidebar", Json.String "auto") ]);
  (* a click on the shown handle hides it, as its key does *)
  let state = press state 99 in
  let state, action = release state 99 in
  check "handle click hides"
    ((Tui_app.layout state).sidebar_width = 0
    && action
       = Tui_app.Layout_changed [ ("sidebar", Json.String "hide") ]);
  (* dragging out from the hidden edge shows and resizes *)
  let state = press state 158 in
  let state = drag state 110 in
  check "edge drag shows live"
    ((Tui_app.layout state).sidebar_width = 50);
  let state, action = release state 110 in
  check "edge drag release keeps shown"
    ((Tui_app.layout state).sidebar_width = 50
    && action
       = Tui_app.Layout_changed
           [
             ("sidebarWidth", Json.Number "50");
             ("sidebar", Json.String "auto");
           ])

let () =
  (* home has no handle: the right edge is a no-op and the
     toggle stays a session-route command *)
  let state = make_state ~home:true () in
  let state = press state 159 in
  let state, action = release state 159 in
  check "home edge no-op"
    (action = Tui_app.Continue
    && (Tui_app.layout state).sidebar_width = 0
    && not (Tui_app.layout state).sidebar_overlay);
  (* narrow: auto hidden; dragging out from the edge opens the
     overlay at the clamped minimum width *)
  let state = make_state ~width:100 () in
  check "narrow auto hidden"
    ((Tui_app.layout state).sidebar_width = 0
    && not (Tui_app.layout state).sidebar_overlay);
  let state = press state 99 in
  let state = drag state 70 in
  check "narrow edge drag overlays live"
    ((Tui_app.layout state).sidebar_overlay);
  let state, action = release state 70 in
  check "narrow overlay kept, auto persisted"
    ((Tui_app.layout state).sidebar_overlay
    && action
       = Tui_app.Layout_changed
           [
             ("sidebarWidth", Json.Number "36");
             ("sidebar", Json.String "auto");
           ]);
  let lines = Tui_app.render_lines ~color:false ~width:100 ~height:30 state in
  (* the sidebar title sits two cells into the 36-wide overlay
     panel at the right edge: column 100 - 36 + 2 = 66 *)
  check "overlay panel is the clamped 36 wide"
    (List.exists
       (fun line ->
         (* byte offset 68 = cell 66 plus the 2 extra bytes of
            the content column's heavy border glyph *)
         String.length line >= 82
         && String.sub line 68 14 = "Fix the parser")
       lines)

(* --- mini mono ordinal (mini/footer.form.tsx) --- *)

let () =
  let field =
    Form_present.make_field ~key:"m" ~title:"Tags" ~custom:true
      ~options:
        [
          ("a", "Alpha", Some "first");
          ("b", "Beta", Some (String.make 60 'x'));
        ]
      "multiselect"
  in
  let view = Form_present.create_view ~title:"Tags" ~fields:[ field ] in
  let lines =
    Mini_live.form_view_lines ~width:56 ~height:24 ~mono:true view
  in
  check "mono active ordinal folds marker"
    (row_of lines ">1. [ ] Alpha first" >= 0);
  check "mono inactive ordinal and custom row"
    (row_of lines " 2. [ ] Beta" >= 0
    && row_of lines " 3. Type your own answer" >= 0);
  check "mono no spaced marker" (row_of lines "> 1." < 0);
  (* the long description wraps under the label column:
     left pad 2 + marker 1 + ordinal 2 + gap 1 = column 6 *)
  let desc_row = row_of lines (String.make 40 'x') in
  check "mono description under label"
    (desc_row >= 0
    && contains (List.nth lines desc_row)
         ("      " ^ String.make 40 'x'))

(* --- session form typing interceptor (routes/session/form.tsx) --- *)

let () =
  let field =
    Form_present.make_field ~key:"name" ~title:"Name" ~custom:true
      ~options:[ ("a", "A", None) ] "string"
  in
  let view = Form_present.create_view ~title:"Name" ~fields:[ field ] in
  let view = { view with selected = 1 } in
  let typed text =
    fst (Form_present.step_view view (Form_present.Char_key text))
  in
  check "line separator does not start edit"
    (not (typed "\u{2028}").editing);
  check "paragraph separator does not start edit"
    (not (typed "\u{2029}").editing);
  check "control char does not start edit"
    (not (typed "\u{0001}").editing);
  check "zero width space does not start edit"
    (not (typed "\u{200b}").editing);
  let view = typed "x" in
  check "plain char starts edit with it"
    (view.editing && view.text = "x");
  (* a multi-grapheme paste still jumps to the custom row *)
  let view = { view with editing = false; selected = 0; text = "" } in
  let view =
    fst (Form_present.step_view view (Form_present.Char_key "zz"))
  in
  check "paste chunk still edits" (view.editing && view.selected = 1)

let () = print_endline "par397 ok"
