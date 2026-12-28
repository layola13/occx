(* par323: dialogs/palette rescan vs opencode v2.6.6
   (packages/cli-rs/crates/tui/src/dialogs/*.rs and
   crates/ui/src/{select,palette,dialog}.rs; read as text
   only). Avoids the par315/par319 items.

   Gaps fixed:
   - select filter clear: options_changed keeps the remembered
     row whenever preserveSelection is on OR a
     focusTarget/current exists to reselect; only with neither
     does the index merely clamp. A value shown in several
     categories keeps its remembered category's copy
     (ui/select.rs options_changed/index_in). The session list,
     manage-accounts and timeline dialogs carry
     preserveSelection upstream and now say so.
   - update dialog: Enter runs the button by position, not by
     its localized label (dialogs/update.rs buttons) -- in a
     non-English locale the Update button never matched.
   - format_dollars is dialogs/usage.rs, not Intl money: -0
     reads $0, NaN/infinity read $NaN/$inf, and the fraction
     rounds half-even on the exact double.
   - worktree slugify lowercases Unicode first
     (dialogs/worktree_name.rs): a Kelvin sign becomes k.
   - debug/message copy failure toasts the clipboard error and
     the debug copied mark reverts instead of sticking
     (dialogs/{debug,message}.rs copy). *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par323: " ^ name)

let item ?category value title =
  Tui_dialog.make_item ~value ~title ?category ()

let () =
  (* --- select filter clear (ui/select.rs) --- *)
  let options = [ item "a" "a"; item "b" "b"; item "c" "c" ] in
  (* current gone, preserveSelection off: the remembered row
     still stands where it lands in the cleared list *)
  let dialog =
    Tui_dialog.create ~kind:Tui_dialog.Commands ~title:"T"
      ~title_placeholder:"Search" ~current:"gone" options
  in
  let filtering = { dialog with Tui_dialog.filter = "b"; selected = 0 } in
  check "filtering selects b"
    (Option.map
       (fun (i : Tui_dialog.item) -> i.value)
       (Tui_dialog.selected_option filtering)
    = Some "b");
  let cleared = Tui_dialog.with_filter filtering "" in
  check "gone current keeps remembered row" (cleared.selected = 1);
  (* neither preserveSelection nor a current: clamp only *)
  let dialog =
    Tui_dialog.create ~kind:Tui_dialog.Commands ~title:"T"
      ~title_placeholder:"Search" ~focus_current:false options
  in
  let filtering = { dialog with Tui_dialog.filter = "b"; selected = 0 } in
  let cleared = Tui_dialog.with_filter filtering "" in
  check "no preserve no current clamps" (cleared.selected = 0);
  (* a duplicated value keeps its remembered category's copy *)
  let options =
    [
      item ~category:"A" "x" "alpha";
      item ~category:"B" "y" "beta";
      item ~category:"B" "x" "alphabet";
    ]
  in
  let dialog =
    Tui_dialog.create ~kind:Tui_dialog.Commands ~title:"T"
      ~title_placeholder:"Search" ~preserve_selection:true options
  in
  let filtering =
    { dialog with Tui_dialog.filter = "alpha"; selected = 1 }
  in
  check "filtering selects the B copy"
    (Option.map
       (fun (i : Tui_dialog.item) -> i.title)
       (Tui_dialog.selected_option filtering)
    = Some "alphabet");
  let cleared = Tui_dialog.with_filter filtering "" in
  check "clear keeps the B copy" (cleared.selected = 2);

  (* --- update dialog buttons (dialogs/update.rs) --- *)
  check "set zh" (I18n.set_locale "zh");
  check "update button localized"
    (Tui_screens.update_buttons Tui_screens.Update_available
    = [ "Skip"; "更新" ]);
  check "enter on localized update installs"
    (Tui_screens.update_confirm Tui_screens.Update_available 1
    = Tui_screens.Update_install);
  check "enter on restart"
    (Tui_screens.update_confirm Tui_screens.Update_installed 1
    = Tui_screens.Update_restart);
  check "enter on skip"
    (Tui_screens.update_confirm Tui_screens.Update_checking 0
    = Tui_screens.Update_skip);
  check "installing has no buttons"
    (Tui_screens.update_confirm (Tui_screens.Update_installing "1") 0
    = Tui_screens.Update_none);
  check "past the buttons does nothing"
    (Tui_screens.update_confirm Tui_screens.Update_available 2
    = Tui_screens.Update_none
    && Tui_screens.update_confirm Tui_screens.Update_available (-1)
       = Tui_screens.Update_none);
  ignore (I18n.set_locale "en");

  (* --- format_dollars (dialogs/usage.rs) --- *)
  let dollars = Tui_util.format_dollars in
  check "dollars -0" (dollars (-0.) = "$0");
  check "dollars half-even down" (dollars 0.125 = "$0.12");
  check "dollars half-even up" (dollars 0.375 = "$0.38");
  check "dollars exact double" (dollars 2.675 = "$2.67");
  check "dollars nan" (dollars Float.nan = "$NaN");
  check "dollars inf" (dollars Float.infinity = "$inf");
  check "dollars -inf" (dollars Float.neg_infinity = "-$inf");
  check "dollars grouped negative" (dollars (-1234.5) = "-$1,234.50");
  check "dollars grouped whole" (dollars 1000000. = "$1,000,000");
  check "dollars sub-cent" (dollars 0.005 = "<$0.01");

  (* --- slugify (dialogs/worktree_name.rs) --- *)
  check "slugify upstream cases"
    (Worktree.slugify "  My Feature!  " = "my-feature"
    && Worktree.slugify "--a__b--" = "a-b"
    && Worktree.slugify "Ünïcode 42" = "n-code-42"
    && Worktree.slugify "!!!" = "");
  check "slugify kelvin sign" (Worktree.slugify "Kelvin" = "kelvin");
  check "slugify dotted capital I"
    (Worktree.slugify "İstanbul" = "i-stanbul");

  (* --- debug copy (dialogs/debug.rs) --- *)
  check "copy failed toast"
    (Tui_dialogs.copy_failed_toast = "Failed to copy to clipboard");
  check "debug copied mark sticks"
    (Tui_dialogs.debug_step ~new_designs:true true (Tui_dialog.Char "c")
    = `Copy true);
  print_endline "par323 ok"
