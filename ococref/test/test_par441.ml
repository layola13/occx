(* par441: sidebar/diff/mini/form rescan vs opencode v2.6.6
   (read as text only: cli-rs tui routes/session/sidebar.rs,
   frame/mod.rs sidebar_state, ui/src/diff.rs + form.rs,
   mini footers/form.rs, tui routes/session/form.rs).

   Gap fixed:
   - sidebar: a child (subagent) session never showed the
     sidebar, its drag handle, or the drag-collapsed state
     (old session-frame.tsx sidebarVisible). v2.6.6
     sidebar.rs wanted(): "A child view keeps the sidebar
     where the root would show it, with its own numbers";
     frame/mod.rs sidebar_state: the handle applies "in a
     session (a subagent's too, which shows its own
     sidebar)". Visibility is now child-independent: explicit
     open shows (narrow overlay), auto shows when wide,
     config hide hides unless opened -- for child and root
     alike. Home toggle no-op unchanged.

   Rescanned, already matching: diff hunk-header strictness /
   gutter last_line / later-hunk header rows (ui/diff.rs);
   form validate wording+order, tabbed threshold, label
   truncation 24/40 (ui/form.rs, routes/session/form.rs);
   mini form unsupported/single/action/placeholder wording
   (mini footers/form.rs). *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par441: " ^ name)

let () =
  let shown = Tui_sidebar.sidebar_shown in
  let closed = Tui_sidebar.create_sidebar () in
  let opened = Tui_sidebar.create_sidebar ~open_:true () in
  (* child keeps the sidebar where the root would show it *)
  check "child auto wide shown"
    (shown ~is_child:true ~config_hide:false ~wide:true closed);
  check "child auto narrow hidden"
    (not (shown ~is_child:true ~config_hide:false ~wide:false closed));
  check "child hide config hides wide"
    (not (shown ~is_child:true ~config_hide:true ~wide:true closed));
  check "child explicit open narrow shown (overlay)"
    (shown ~is_child:true ~config_hide:false ~wide:false opened);
  check "child explicit open beats hide"
    (shown ~is_child:true ~config_hide:true ~wide:true opened);
  (* root matrix unchanged *)
  check "root auto wide shown"
    (shown ~is_child:false ~config_hide:false ~wide:true closed);
  check "root auto narrow hidden"
    (not (shown ~is_child:false ~config_hide:false ~wide:false closed));
  check "root explicit open narrow shown"
    (shown ~is_child:false ~config_hide:true ~wide:false opened);
  print_endline "par441 ok"
