(* par343: dialogs/palette/model/connect/usage rescan vs opencode
   v2.6.6 (packages/tui/src/ui/dialog-select.tsx +
   packages/cli-rs/crates/ui/src/select.rs, read as text only).

   Gap fixed: DialogSelect scroll semantics. The original's
   move/moveSection and filter effect call
   scrollToSelection(center=true) -- the selected row stays
   mid-list, clamped at both ends -- while home/end and options
   refreshes reveal minimally (center=false) and mouse hover /
   wheel move the view alone. The replica revealed minimally on
   every keyboard move, and worse, wheel/hover before any
   keyboard move in a dialog with a current/focusTarget row
   (model, agent, theme, connect accounts) was overridden by
   the initial current-centering in layout: the wheel did
   nothing and hovering a row recentered the list under the
   mouse. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par343: " ^ name)

let options =
  List.init 40 (fun i ->
      Tui_dialog.make_item ~value:(Printf.sprintf "v%02d" i)
        ~title:(Printf.sprintf "item %d" i) ())

let dialog ?current () =
  Tui_dialog.create ~kind:Tui_dialog.Commands ~title:"T"
    ~title_placeholder:"Search" ?current options

let offset state =
  (Tui_dialog.layout ~width:80 ~height:40 state).scroll_offset

let step state key =
  Tui_dialog.sync_scroll ~width:80 ~height:40 (fst (Tui_dialog.step state key))

let rec down n state =
  if n = 0 then state else down (n - 1) (step state Tui_dialog.Down)

let () =
  let height =
    (Tui_dialog.layout ~width:80 ~height:40 (dialog ())).list_height
  in
  check "list height" (height = 14);
  (* move centers: 14 downs land mid-list, not at the bottom edge *)
  let d = down height (dialog ()) in
  check "down selected" (d.selected = height);
  check "down centers" (offset d = height - (height / 2));
  check "sync consumes center" (not d.scroll_center);
  let d = step d Tui_dialog.Up in
  check "up centers" (d.selected = height - 1 && offset d = height - 1 - (height / 2));
  (* page down centers too *)
  let d = step (dialog ()) Tui_dialog.Page_down in
  check "page down centers" (d.selected = 10 && offset d = 10 - (height / 2));
  (* home/end reveal minimally, no centering *)
  let d = step (dialog ()) Tui_dialog.End in
  check "end reveals last" (d.selected = 39 && offset d = 40 - height);
  let d = step d Tui_dialog.Up in
  check "up from end clamps center" (d.selected = 38 && offset d = 40 - height);
  let d = step d Tui_dialog.Home in
  check "home scrolls to top" (d.selected = 0 && offset d = 0);
  (* wrap up from first: center clamps at the end *)
  let d = step d Tui_dialog.Up in
  check "wrap up" (d.selected = 39 && offset d = 40 - height);
  (* section navigation centers on the section's first row *)
  let sectioned =
    Tui_dialog.create ~kind:Tui_dialog.Commands ~title:"T"
      ~title_placeholder:"Search" ~section_navigation:true
      (List.init 40 (fun i ->
           Tui_dialog.make_item ~value:(Printf.sprintf "v%02d" i)
             ~title:(Printf.sprintf "item %d" i)
             ~category:(if i < 20 then "A" else "B") ()))
  in
  let d, _ =
    Tui_dialog.step_bound [] (Some "alt+down") sectioned Tui_dialog.Down
  in
  let d = Tui_dialog.sync_scroll ~width:80 ~height:40 d in
  (* row of B's first item: A header 1 + 20 items + B header 2 *)
  check "section selected" (d.selected = 20);
  check "section centers" (offset d = 23 - (height / 2));
  (* wheel before any keyboard move, current row centered on open:
     the view moves, the selection stays *)
  let d = dialog ~current:"v20" () in
  check "current centered on open" (d.selected = 20 && offset d = 13);
  let d = Tui_dialog.wheel_step ~width:80 ~height:40 d 3 in
  check "wheel moves view with current" (offset d = 16 && d.selected = 20);
  let d = Tui_dialog.wheel_step ~width:80 ~height:40 d (-3) in
  check "wheel back" (offset d = 13);
  (* hover before any keyboard move: selects the row under the
     mouse without recentering the list under it *)
  let d = dialog ~current:"v20" () in
  let lay = Tui_dialog.layout ~width:80 ~height:40 d in
  let d, action =
    Tui_dialog.mouse_step ~width:80 ~height:40 d Tui_dialog.Mouse_move ~x:40
      ~y:lay.list_y
  in
  check "hover continues" (action = Tui_dialog.Mouse_continue);
  check "hover selects first visible" (d.selected = 13);
  check "hover keeps offset" (offset d = 13);
  (* ui/select.rs row_mouse: a press leaves the rows alone;
     only hover (Moved) and release (Up) move the selection *)
  let d = dialog ~current:"v20" () in
  let lay = Tui_dialog.layout ~width:80 ~height:40 d in
  let d, action =
    Tui_dialog.mouse_step ~width:80 ~height:40 d Tui_dialog.Mouse_down ~x:40
      ~y:(lay.list_y + 2)
  in
  check "down continues" (action = Tui_dialog.Mouse_continue);
  check "down keeps selection" (d.selected = 20 && offset d = 13);
  (* keyboard after wheel centers again *)
  let d = dialog () in
  let d = Tui_dialog.wheel_step ~width:80 ~height:40 d 10 in
  check "wheel offset" (offset d = 10);
  let d = step d Tui_dialog.Down in
  check "keyboard after wheel centers" (d.selected = 1 && offset d = 0);
  (* filter selects first at the top; clearing reselects and
     centers the current row *)
  let d = dialog ~current:"v20" () in
  let d = Tui_dialog.with_filter d "item 3" in
  check "filter first at top" (d.selected = 0 && offset d = 0);
  let d = Tui_dialog.with_filter d "" in
  check "clear reselects current centered" (d.selected = 20 && offset d = 13);
  print_endline "test_par343 ok"
