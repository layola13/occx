(* par457: sidebar/diff/mini/form rescan vs opencode v2.6.6
   (read as text only: cli-rs tui routes/session/sidebar.rs +
   frame/mod.rs follow_sidebar_setting, plugins/sidebar_*.rs,
   diffs/{keys,help,sources,file_menu,base_branch,tree,view,
   viewer}.rs, mini footers/{menu,panel,permission,form,
   subagent,scroll}.rs + prompt/menu.rs, tui routes/session/
   form.rs review_view/footer). Layout persistence (par453)
   not repeated.

   Gaps fixed:
   - sidebar: an external config edit landing through a data
     refresh did not follow session.sidebar -- the toggle's
     layout override kept winning and the explicit open stayed.
     follow_sidebar_setting now clears both on a config change
     (persisting the layout clear), as the settings dialog
     already did; an unchanged config touches nothing.
   - form review: the scrollbox counted fields, not the
     wrapped lines form.rs estimates (chars of "label: value"
     over app width - 12, capped at height - 14 min 3), so a
     long answer sat on one overflowing row with no scroll
     hint. The estimate now sizes the box and gates the hint,
     and the rows wrap so scrolling reaches the tail.
   - mini panel: menu rows padded 2 in mono at wide widths;
     footers/panel.rs passes its pad (1 in mono) as the menu
     look's, so rows line up with the header/search indent.
     The completion menu keeps its own pad 2 in mono
     (prompt/menu.rs).

   Rescanned, already matching: sidebar context/limit/mcp/
   todo/footer sections, toggle title and child visibility;
   diff keys/help groups, source/base pickers, file menu,
   tree build/flatten/truncate, viewer modes/source detail/
   image gates; mini permission stages/choices, form
   pick/commit/ack/unsupported/action, grouped menu window.
   Still open: the form "1 of N" waiting count needs the
   pending-form list, mini submitting needs the async reply
   plumbing to clear on failure. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par457: " ^ name)

let contains haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec go i =
    i + n <= h && (String.sub haystack i n = needle || go (i + 1))
  in
  n = 0 || go 0

let make_state ?(width = 200) ?layout ?(config_sidebar = None) () =
  let session = Session.create_new ~title:"Fix the parser" () in
  Session.add_user session "hello";
  let tui =
    Tui.create ~model:"test-model" ~provider:"test"
      ~directory:"/tmp/proj" ~color_enabled:false session
  in
  let tabs =
    Tui_sidebar.create_tabs ~color_enabled:false
      [ Tui_sidebar.make_tab ~title:"Fix the parser" (Session.id session) ]
      (Session.id session)
  in
  Tui_app.create ~width ~height:40 ~tabs ?layout tui
  |> fun state ->
  Tui_app.set_settings_stored state (fun setting ->
      match setting.Tui_dialogs.path with
      | [ "session"; "sidebar" ] ->
          Option.map (fun value -> Tui_dialogs.SString value) config_sidebar
      | _ -> None)

let settings_sidebar value setting =
  match setting.Tui_dialogs.path with
  | [ "session"; "sidebar" ] ->
      Option.map (fun value -> Tui_dialogs.SString value) value
  | _ -> None

(* --- sidebar external config follow (frame/mod.rs) --- *)

let () =
  let layout =
    { Tui_sidebar.empty_layout with sidebar_layout = Some "auto" }
  in
  let state =
    make_state ~layout ~config_sidebar:(Some "auto") ()
  in
  let state =
    {
      state with
      Tui_app.sidebar = { state.Tui_app.sidebar with Tui_sidebar.open_ = true };
    }
  in
  check "layout auto shows before edit"
    ((Tui_app.layout state).sidebar_width = 42);
  (* unchanged config: override and open both stand *)
  let same, cleared =
    Tui_app.follow_sidebar_setting state (settings_sidebar (Some "auto"))
  in
  check "unchanged config clears nothing"
    ((not cleared) && same.Tui_app.layout_sidebar = Some "auto"
    && same.Tui_app.sidebar.Tui_sidebar.open_);
  (* external edit auto -> hide: override cleared, open closed,
     and the new config hides the sidebar *)
  let followed, cleared =
    Tui_app.follow_sidebar_setting state (settings_sidebar (Some "hide"))
  in
  check "config change clears override for persistence" cleared;
  check "config change drops layout and open"
    (followed.Tui_app.layout_sidebar = None
    && not followed.Tui_app.sidebar.Tui_sidebar.open_);
  let followed =
    Tui_app.set_settings_stored followed (settings_sidebar (Some "hide"))
  in
  check "new config hide applies"
    ((Tui_app.layout followed).sidebar_width = 0);
  (* no stored override: nothing to persist, open still closes *)
  let bare = make_state ~config_sidebar:(Some "auto") () in
  let bare =
    {
      bare with
      Tui_app.sidebar = { bare.Tui_app.sidebar with Tui_sidebar.open_ = true };
    }
  in
  let followed, cleared =
    Tui_app.follow_sidebar_setting bare (settings_sidebar None)
  in
  check "unset config is a change, no persist without override"
    ((not cleared) && not followed.Tui_app.sidebar.Tui_sidebar.open_);
  (* unset -> hide also counts *)
  let bare = make_state () in
  let _, cleared =
    Tui_app.follow_sidebar_setting bare (settings_sidebar (Some "hide"))
  in
  check "unset to hide follows" (not cleared)

(* --- form review estimate (routes/session/form.rs) --- *)

let review_view fields =
  let view = Form_present.create_view ~title:"Ask" ~fields in
  { view with Form_present.tab = List.length fields }

let string_field key title default =
  Form_present.make_field ~key ~title ~default:(Json.String default) "string"

let () =
  check "review max height floor"
    (Form_present.review_max_height 10 = 3
    && Form_present.review_max_height 14 = 3
    && Form_present.review_max_height 20 = 6);
  (* app width 32: available 20 chars a row *)
  let view =
    review_view
      [
        string_field "a" "A" (String.make 37 'x');
        string_field "b" "B" "y";
      ]
  in
  check "review lines wrap long answer"
    (Form_present.review_lines ~app_width:32 view = 3);
  check "review lines one row when wide"
    (Form_present.review_lines ~app_width:200 view = 2);
  (* chars, not display width: 20 CJK chars estimate as 20 *)
  let view =
    review_view
      [
        string_field "a" "A"
          (String.concat "" (List.init 20 (fun _ -> "\u{4e2d}")));
        string_field "b" "B" "y";
      ]
  in
  check "review lines count chars"
    (Form_present.review_lines ~app_width:32 view = 3);
  (* the label truncates to 40 chars before the colon *)
  let view =
    review_view
      [
        string_field "a" (String.make 50 'L') "y";
        string_field "b" "B" "y";
      ]
  in
  check "review lines truncated label"
    (Form_present.review_lines ~app_width:32 view = 4)

let () =
  let view =
    review_view
      [
        string_field "a" "A" (String.make 100 'x');
        string_field "b" "B" "y";
      ]
  in
  let state = make_state ~width:32 () in
  let lines =
    Tui_app.form_lines ~color:false ~height:17 ~width:32 state view
  in
  let text = String.concat "\n" lines in
  check "review scroll hint from estimate" (contains text "scroll");
  check "review first window hides tail" (not (contains text "B: y"));
  let scrolled =
    { view with Form_present.review_scroll = 2 }
  in
  let lines =
    Tui_app.form_lines ~color:false ~height:17 ~width:32 state scrolled
  in
  let text = String.concat "\n" lines in
  check "review scroll reaches tail" (contains text "B: y");
  (* a short review takes no scroll hint and no extra rows *)
  let view =
    review_view [ string_field "a" "A" "x"; string_field "b" "B" "y" ]
  in
  let lines =
    Tui_app.form_lines ~color:false ~height:40 ~width:32 state view
  in
  let text = String.concat "\n" lines in
  check "short review no scroll hint" (not (contains text "scroll"));
  check "short review rows" (contains text "A: x" && contains text "B: y")

(* --- mini panel mono pad (footers/panel.rs + menu.rs) --- *)

let () =
  let entries =
    [
      Mini_service.panel_entry ~display:"Switch model" ~value:"model"
        ~action:"" ();
      Mini_service.panel_entry ~display:"Exit" ~value:"exit" ~action:"" ();
    ]
  in
  let panel ~mono =
    let lines, _, _ =
      Mini_service.panel_lines ~width:60 ~height:24 ~mono
        ~title:"Select model" ~count_visible:true ~query:"" ~count:2
        ~total:2 ~placeholder:"Search" ~hint:None ~grouped:false
        ~empty:"none" ~selected:0 ~offset:0 ~limit:10 ~rows:10 entries
    in
    List.map snd lines
  in
  let mono = panel ~mono:true in
  check "mono panel menu pad 1"
    (List.exists (fun line -> contains line "\n Switch model" || String.length line > 13 && String.sub line 0 13 = " Switch model") mono
    && not (List.exists (fun line -> contains line "  Switch model") mono));
  let plain = panel ~mono:false in
  check "plain panel menu pad 2"
    (List.exists (fun line -> contains line "  Switch model") plain);
  (* the completion menu keeps pad 2 in mono (prompt/menu.rs) *)
  let items =
    [ Mini_service.menu_item ~display:"Switch model" ~value:"model" () ]
  in
  let lines =
    Mini_service.menu_lines ~width:60 ~mono:true ~grouped:false
      ~empty:"none" ~selected:0 ~offset:0 ~rows:1 items
  in
  check "completion menu mono pad 2"
    (match lines with
     | [ (_, line) ] -> contains line "  Switch model"
     | _ -> false)

(* --- diff file menu (diffs/file_menu.rs, rescanned) --- *)

let () =
  check "diff menu label"
    (Tui_feature.diff_menu_label ~reviewed:false = "Mark complete"
    && Tui_feature.diff_menu_label ~reviewed:true = "Mark incomplete");
  check "diff menu width"
    (Tui_feature.diff_menu_width ~terminal_width:80 = 19
    && Tui_feature.diff_menu_width ~terminal_width:10 = 10);
  print_endline "par457 ok"
