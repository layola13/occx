(* par375: dialogs/palette/connect/model picker rescan vs
   opencode v2.6.6 (dialogs/skill.rs, dialogs/mcp.rs,
   dialogs/working_directory.rs, ui/select.rs row_mouse /
   move_index / filter_changed; palette, connect/integration,
   model picker and the remaining dialogs rescanned against
   par371 and earlier, read as text only).

   Gaps fixed:
   - Skill dialog: dialogs/skill.rs sets no option detail and
     ui/select.rs has no clipped-description detail area, so a
     long description clips on the row instead of reserving a
     detail area below the list.
   - Mouse press: ui/select.rs row_mouse leaves the rows alone
     on press; only hover (Moved, to a different row) and
     release (Up) move the selection.
   - MCP dialog: dialogs/mcp.rs has no focusTarget/current;
     the initial server is move_to'd after the select is built,
     so clearing a filter preserves the filtered row instead of
     reselecting the initial server.
   - Working directory menu: dialogs/working_directory.rs
     show() always passes folder=Some(directory), so Reveal
     folder lists even when the directory no longer exists.
   - on_move: ui/select.rs move_index fires on_move even when
     the row does not change (single-row wrap, home at the top,
     filter to the same first row), so a delete confirm in
     Sessions/Workspaces/Stash/Automations disarms there too. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par375: " ^ name)

let item value title = Tui_dialog.make_item ~value ~title ()

let dialog items =
  Tui_dialog.create ~kind:Tui_dialog.Commands ~title:"T"
    ~title_placeholder:"Search" items

(* --- skill: no clipped-description detail area --- *)

let () =
  let long =
    "Review pull requests for subtle regressions, missing edge \
     cases, and style issues across every affected package in \
     this repository."
  in
  let d =
    Tui_dialogs.skill_dialog
      (Tui_dialogs.Loaded
         [
           {
             Tui_dialogs.id = "review";
             skill_name = "review";
             description = Some long;
           };
         ])
  in
  check "skill no clipped flag" (not d.clipped_description_detail);
  let lay = Tui_dialog.layout ~width:120 ~height:40 d in
  check "skill no detail height" (lay.detail_height = 0);
  check "skill no detail text"
    (Tui_dialog.detail_text ~width:120 ~height:40
       ~list_height:lay.list_height d
     = None)

(* --- mouse: press leaves rows alone, hover/release move --- *)

let () =
  let d = dialog [ item "a" "Alpha"; item "b" "Beta"; item "c" "Gamma" ] in
  let lay = Tui_dialog.layout ~width:80 ~height:40 d in
  let d1, action =
    Tui_dialog.mouse_step ~width:80 ~height:40 d Tui_dialog.Mouse_down ~x:40
      ~y:(lay.list_y + 2)
  in
  check "press continues" (action = Tui_dialog.Mouse_continue);
  check "press keeps selection" (d1.selected = 0);
  check "press no move" (not d1.move_fired);
  let d2, action =
    Tui_dialog.mouse_step ~width:80 ~height:40 d Tui_dialog.Mouse_move ~x:40
      ~y:(lay.list_y + 2)
  in
  check "hover continues" (action = Tui_dialog.Mouse_continue);
  check "hover selects" (d2.selected = 2 && d2.move_fired);
  let d3, _ =
    Tui_dialog.mouse_step ~width:80 ~height:40 d2 Tui_dialog.Mouse_move ~x:40
      ~y:(lay.list_y + 2)
  in
  check "hover same row no move" (d3.selected = 2 && not d3.move_fired);
  let d4, action =
    Tui_dialog.mouse_step ~width:80 ~height:40 d Tui_dialog.Mouse_up ~x:40
      ~y:(lay.list_y + 1)
  in
  check "release selects" (action = Tui_dialog.Mouse_select "b");
  check "release moves first" (d4.selected = 1 && d4.move_fired)

(* --- on_move fires when the row stands --- *)

let () =
  let single = dialog [ item "a" "Alpha" ] in
  let d, _ = Tui_dialog.step single Tui_dialog.Down in
  check "single-row wrap fires move" (d.selected = 0 && d.move_fired);
  let d = dialog [ item "a" "Alpha"; item "b" "Beta" ] in
  let d, _ = Tui_dialog.step d Tui_dialog.Home in
  check "home at top fires move" (d.selected = 0 && d.move_fired);
  let d = Tui_dialog.with_filter d "alp" in
  check "filter to same first fires move" (d.selected = 0 && d.move_fired);
  let d = Tui_dialog.with_filter d "zzz" in
  check "filter no match no move" (not d.move_fired);
  let d = Tui_dialog.with_filter d "" in
  check "clear filter no current no move" (not d.move_fired);
  let d, _ = Tui_dialog.step d Tui_dialog.Other in
  check "unrelated key no move" (not d.move_fired)

(* --- MCP: initial is move_to, not focusTarget --- *)

let () =
  let servers =
    List.init 40 (fun i ->
        {
          Tui_dialogs.name = Printf.sprintf "s%02d" i;
          status = "connected";
          error = None;
          integration_id = None;
        })
  in
  let mcp = Tui_dialogs.mcp_dialog ~initial:"s20" servers in
  check "mcp no focus target" (mcp.focus_target = None);
  check "mcp initial selected" (mcp.selected = 20);
  check "mcp initial centered"
    ((Tui_dialog.layout ~width:80 ~height:40 mcp).scroll_offset = 13);
  let filtered = Tui_dialog.with_filter mcp "s01" in
  check "mcp filter selects match"
    ((Tui_dialog.selected_option filtered
      |> Option.map (fun (i : Tui_dialog.item) -> i.value))
     = Some "s01");
  let cleared = Tui_dialog.with_filter filtered "" in
  check "mcp clear preserves filtered row" (cleared.selected = 1)

(* --- working directory: Reveal folder always lists --- *)

let () =
  let menu =
    Tui_automations.working_directory_dialog ~theme:Tui_theme.default
      ~color_enabled:false ~directory:"/nope" ~exists:false ()
  in
  check "working-dir reveal when missing"
    (List.map
       (fun (i : Tui_dialog.item) -> i.value)
       menu.options
     = [ "location.copy"; "location.open"; "session.move" ])

let () = print_endline "test_par375 ok"
