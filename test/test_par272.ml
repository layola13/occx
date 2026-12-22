(* par272: session tabs / list / home interface scan vs
   opencode v2.6.6 (component/session-tabs.tsx,
   component/session-tabs-rail.tsx,
   component/dialog-session-list.tsx, routes/home.tsx,
   component/logo.tsx, component/spinner.tsx):
   - compact rail hover tooltip (geometry, truncate/takeWidth)
   - compact idle label is the first grapheme of the
     trimStart title, wide graphemes included, "U" fallback;
     selected compact indicator reads text.base
   - add slot / rail search hover fills, horizontal plus hover
   - promoted new-session slot keeps " + " prefix at 100+ tabs
   - tab detail resolves project (and worktree branch) instead
     of staying blank in production
   - session-list running gutter is the spinner (frames /
     animations-off ⋯), attention/slot gutter colors
   - home update notification centers under the actual logo
     width, lead command colored, hover box, click box only
   - deleting the current untitled session toasts the generic
     message, not the timestamped fallback title *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par272: " ^ name)

let contains haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec go i =
    i + n <= h && (String.sub haystack i n = needle || go (i + 1))
  in
  n = 0 || go 0

let plain lines = String.concat "\n" lines

let () =
  (* --- compact tooltip geometry --- *)
  let tab =
    Tui_sidebar.make_tab ~title:"A very long session title here"
      ~detail:"project ⎇ feature-branch" "ses_a"
  in
  (match
     Tui_sidebar.compact_tab_tooltip ~terminal_width:120
       ~terminal_height:40 ~rail_width:5 ~hover_y:10 tab
   with
   | Some (left, top, width, title, detail) ->
       check "tooltip left" (left = 5);
       check "tooltip top" (top = 9);
       check "tooltip width cap" (width = 54);
       check "tooltip title fits" (title = "A very long session title here");
       check "tooltip detail" (detail = "project ⎇ feature-branch")
   | None -> check "tooltip present" false);
  (match
     Tui_sidebar.compact_tab_tooltip ~terminal_width:30
       ~terminal_height:10 ~rail_width:5 ~hover_y:99 tab
   with
   | Some (_, top, width, title, detail) ->
       check "tooltip top clamp" (top = 6);
       check "tooltip width terminal" (width = 25);
       check "tooltip title ellipsis"
         (title = "A very long session ti…");
       check "tooltip detail takeWidth"
         (detail = "project ⎇ feature-branc")
   | None -> check "tooltip narrow present" false);
  check "tooltip too narrow"
    (Tui_sidebar.compact_tab_tooltip ~terminal_width:7
       ~terminal_height:40 ~rail_width:5 ~hover_y:3 tab
     = None);

  (* --- compact idle grapheme --- *)
  let compact_rows title =
    let tabs =
      Tui_sidebar.create_tabs ~color_enabled:false
        [ Tui_sidebar.make_tab ~title "ses_a" ]
        "ses_other"
    in
    Tui_sidebar.render_tabs ~width:5 ~height:10 tabs
  in
  check "compact wide grapheme"
    (contains (plain (compact_rows "  中文标题")) "中");
  check "compact trimStart grapheme"
    (contains (plain (compact_rows "\t  Alpha")) "A");
  check "compact blank title U"
    (contains (plain (compact_rows "   ")) "U");

  (* --- add / search hover fills change color, not layout --- *)
  let rail_tabs =
    Tui_sidebar.create_tabs
      [ Tui_sidebar.make_tab ~title:"Alpha" ~detail:"proj" "ses_a" ]
      "ses_a"
  in
  let rail_plain =
    Tui_sidebar.render_tabs ~width:5 ~height:12 rail_tabs
  in
  let rail_add =
    Tui_sidebar.render_tabs ~width:5 ~height:12 ~add_hovered:true
      rail_tabs
  in
  let rail_search =
    Tui_sidebar.render_tabs ~width:5 ~height:12 ~search_hovered:true
      rail_tabs
  in
  check "add hover recolors" (rail_plain <> rail_add);
  check "search hover recolors" (rail_plain <> rail_search);
  check "search hover half row"
    (contains (plain rail_search) "▀");
  let strip_plain =
    Tui_sidebar.render_tabs_horizontal ~width:80 rail_tabs
  in
  let strip_add =
    Tui_sidebar.render_tabs_horizontal ~width:80 ~add_hovered:true
      rail_tabs
  in
  check "horizontal plus hover recolors" (strip_plain <> strip_add);
  check "horizontal plus present" (contains strip_add " + ");

  (* --- promoted slot prefix at 100+ tabs --- *)
  let many =
    List.init 100 (fun i ->
        Tui_sidebar.make_tab
          ~title:("Session " ^ string_of_int i)
          ("ses_" ^ string_of_int i))
    @ [
        Tui_sidebar.make_tab ~title:Tui_sidebar.new_session_tab_title
          ~draft:true "ses_draft";
      ]
  in
  let rows =
    Tui_sidebar.render_tabs ~width:42 ~height:400
      (Tui_sidebar.create_tabs ~color_enabled:false many "ses_draft")
  in
  let draft_row =
    List.find_opt (fun row -> contains row "New session") rows
  in
  (match draft_row with
   | Some row ->
       check "draft prefix" (String.sub row 0 3 = " + ")
   | None -> check "draft row present" false);

  (* --- spinner gutter --- *)
  check "spinner frame 0"
    (Tui_dialog.spinner_glyph ~frame:0 ~animations:true = "⠋");
  check "spinner frame wrap"
    (Tui_dialog.spinner_glyph ~frame:11 ~animations:true = "⠙");
  check "spinner negative frame"
    (Tui_dialog.spinner_glyph ~frame:(-1) ~animations:true = "⠏");
  check "spinner animations off"
    (Tui_dialog.spinner_glyph ~frame:3 ~animations:false = "⋯");
  let now = Message.now_ms () in
  let entry id title gutter =
    Tui_dialog.make_session_entry ~id ~title ~directory:"/tmp/proj"
      ~project_id:"proj1" ~created_ms:now ~updated_ms:now ?gutter ()
  in
  let dialog =
    Tui_dialog.session_dialog ~color_enabled:false ~current:"ses_a"
      ~directory:"/tmp/proj" ~project_id:"proj1"
      [
        entry "ses_a" "Alpha" (Some "◐");
        entry "ses_b" "Beta" (Some "!");
      ]
  in
  let lines =
    Tui_dialog.render_lines ~color:false ~frame:1 ~width:100
      ~height:30 dialog
    |> plain
  in
  check "running gutter spinner glyph" (contains lines "⠙");
  check "running gutter no sentinel" (not (contains lines "◐"));
  check "attention gutter" (contains lines "!");
  let lines_off =
    Tui_dialog.render_lines ~color:false ~frame:1 ~animations:false
      ~width:100 ~height:30 dialog
    |> plain
  in
  check "running gutter animations off" (contains lines_off "⋯");

  (* --- logo width forms --- *)
  check "logo full" (Tui.logo_width ~width:80 ~height:24 = 39);
  check "logo stacked" (Tui.logo_width ~width:30 ~height:24 = 19);
  check "logo go" (Tui.logo_width ~width:20 ~height:24 = 4);
  check "logo hidden" (Tui.logo_width ~width:80 ~height:11 = 0);

  (* --- home update notification + tab detail --- *)
  let session =
    Session.create_new
      ~location:
        { Session.directory = "/tmp/proj"; workspaceID = None }
      ()
  in
  let tui =
    Tui.create ~directory:"/tmp/proj" ~color_enabled:false session
  in
  let screens =
    {
      Tui_screens.default_data with
      update_state = Tui_screens.Update_available_version "2.7.0";
      workspace_project_id = "proj1";
    }
  in
  let sessions =
    [
      Tui_dialog.make_session_entry ~id:"ses_x" ~title:"Xray"
        ~directory:"/tmp/proj" ~project_id:"proj1" ~created_ms:now
        ~updated_ms:now ();
    ]
  in
  let state =
    Tui_app.create ~width:80 ~height:30 ~sessions ~screens tui
  in
  (match
     Tui_app.update_notification_geometry state ~width:80 ~height:30
   with
   | Some (left, box_width, text, _) ->
       check "update text" (text = "/update to install v2.7.0");
       check "update box logo width" (box_width = 39);
       check "update box left" (left = 21)
   | None -> check "update geometry present" false);
  (match
     Tui_app.update_notification_geometry state ~width:30 ~height:30
   with
   | Some (_, box_width, text, _) ->
       check "update narrow box text width"
         (box_width = Tui.text_width text)
   | None -> check "update narrow present" false);
  let home_text =
    Tui_app.render_lines ~color:false ~width:80 ~height:30 state
    |> plain
  in
  check "home update rendered"
    (contains home_text "/update to install v2.7.0");
  check "tab detail project"
    (Tui_app.tab_detail_of state
       (Tui_sidebar.make_tab ~title:"Xray" "ses_x")
     = "proj");

  (* hover over the update box sets update_hovered, off-box not *)
  let lines =
    Tui_app.render_lines ~color:false ~width:80 ~height:30 state
  in
  let update_row =
    let rec go i = function
      | [] -> -1
      | line :: rest ->
          if contains line "/update" then i else go (i + 1) rest
    in
    go 0 lines
  in
  check "update row found" (update_row >= 0);
  let hovered, _ =
    Tui_app.step_term_event state
      (`Hover (40, update_row))
  in
  check "update hovered" hovered.Tui_app.update_hovered;
  let unhovered, _ =
    Tui_app.step_term_event state (`Hover (0, update_row))
  in
  check "update not hovered off box"
    (not unhovered.Tui_app.update_hovered);

  (* --- delete current untitled session toast --- *)
  let current =
    Session.create_new
      ~location:
        { Session.directory = "/tmp/proj"; workspaceID = None }
      ()
  in
  Session.add_user current "hi";
  let tui2 =
    Tui.create ~directory:"/tmp/proj" ~color_enabled:false current
  in
  let entry_current =
    Tui_dialog.make_session_entry ~id:(Session.id current)
      ~title:"New session - 2026-12-22T00:00:00.000Z"
      ~directory:"/tmp/proj" ~project_id:"proj1" ~created_ms:now
      ~updated_ms:now ()
  in
  let state2 =
    Tui_app.create ~width:100 ~height:40 ~sessions:[ entry_current ]
      ~screens:
        {
          Tui_screens.default_data with
          workspace_project_id = "proj1";
        }
      tui2
  in
  let step state event = fst (Tui_app.step_term_event state event) in
  let state2, _ = Tui_app.dispatch_command state2 "session.list" in
  let state2 = step state2 (`Key (`ASCII 'd', [ `Ctrl ])) in
  let state2 = step state2 (`Key (`ASCII 'd', [ `Ctrl ])) in
  let toast_message =
    match state2.Tui_app.toast_queue.Tui_screens.current with
    | Some toast -> toast.Tui_screens.message
    | None -> ""
  in
  check "delete toast generic"
    (toast_message = "The current session was deleted")
