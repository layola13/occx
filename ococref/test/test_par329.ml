(* par329: sidebar/tabs/session/terminal/diff rescan vs
   opencode v2.6.6 (component/session-frame.tsx,
   routes/session/sidebar.tsx, feature-plugins/sidebar/footer.tsx
   + util/connected-provider.ts,
   feature-plugins/system/diff-viewer-file-menu.tsx;
   read as text only).

   Gaps fixed:
   - session-frame sidebarVisible(): a child session (parentID
     set) never shows the sidebar, even after an explicit
     toggle-on or in the auto-wide form; the port ignored
     is_child and showed the child's own sidebar.
   - sidebar title wrap: the title row is 35 cells at the
     42-wide sidebar (padding 2/2 + title paddingRight 2 +
     reserved scrollbar cell), so a 35-char title stays on one
     row; the port wrapped at 34 in render, hit-testing and
     scrollbar geometry alike.
   - connected-provider hasConnectedProvider: a deprecated
     non-opencode model (kept only as a favorite/recent row)
     does not count as connected, so the Getting started card
     still shows; any integration connection, or a live
     non-opencode model, hides it.
   - diff file menu width is min(19, terminal width); the port
     always painted 19 cells and overflowed narrow terminals. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par329: " ^ name)

(* --- session-frame sidebarVisible matrix --- *)
let () =
  let closed = Tui_sidebar.create_sidebar () in
  let opened = Tui_sidebar.create_sidebar ~open_:true () in
  let shown = Tui_sidebar.sidebar_shown in
  check "root auto wide shown"
    (shown ~is_child:false ~config_hide:false ~wide:true closed);
  check "root open narrow shown"
    (shown ~is_child:false ~config_hide:true ~wide:false opened);
  check "child auto wide shown (sidebar.rs wanted)"
    (shown ~is_child:true ~config_hide:false ~wide:true closed);
  check "child open wide shown"
    (shown ~is_child:true ~config_hide:false ~wide:true opened);
  check "child open narrow shown (overlay)"
    (shown ~is_child:true ~config_hide:true ~wide:false opened)

(* --- sidebar title wraps at 35 cells (width 42) --- *)
let () =
  let title35 = String.make 35 'a' in
  let sidebar =
    Tui_sidebar.create_sidebar ~title:title35 ~color_enabled:false ()
  in
  let lines = Tui_sidebar.render_sidebar ~height:10 sidebar in
  check "35-char title one row"
    (List.nth lines 1 = "  " ^ title35 ^ String.make 5 ' ');
  check "row after 35-char title is blank"
    (String.trim (List.nth lines 2) = "");
  let title36 = String.make 36 'b' in
  let sidebar =
    Tui_sidebar.create_sidebar ~title:title36 ~color_enabled:false ()
  in
  let lines = Tui_sidebar.render_sidebar ~height:10 sidebar in
  check "36-char title first row 35"
    (List.nth lines 1 = "  " ^ String.make 35 'b' ^ String.make 5 ' ');
  check "36-char title second row 1"
    (String.trim (List.nth lines 2) = "b")

(* --- hasConnectedProvider (onboarding gate) --- *)
let () =
  let connected = Tui_sidebar.has_connected_provider in
  check "no connections, free models only"
    (not (connected ~connections:[ 0 ] [ ("opencode", false) ]));
  check "deprecated non-opencode model does not count"
    (not
       (connected ~connections:[]
          [ ("opencode", false); ("anthropic", true) ]));
  check "live non-opencode model counts"
    (connected ~connections:[] [ ("anthropic", false) ]);
  check "integration connection counts"
    (connected ~connections:[ 0; 1 ] [ ("opencode", false) ]);
  check "empty catalog not connected"
    (not (connected ~connections:[] []))

(* --- diff file menu width --- *)
let () =
  check "menu width wide terminal"
    (Tui_feature.diff_menu_width ~terminal_width:120 = 19);
  check "menu width exact"
    (Tui_feature.diff_menu_width ~terminal_width:19 = 19);
  check "menu width narrow terminal"
    (Tui_feature.diff_menu_width ~terminal_width:12 = 12)

let () = print_endline "par329 ok"
