(* par389: sidebar/diff/mini/form rescan vs opencode v2.6.6
   (read as text only: cli-rs tui routes/session/sidebar.rs,
   plugins/{sidebar_context,sidebar_footer,sidebar_limit,
   sidebar_mcp,sidebar_todo}.rs, plugins/diffs/{tree,view,
   viewer,load}.rs, mini footers/{form,mod}.rs +
   prompt/status.rs, ui/form.rs; tui session-frame.tsx,
   feature-plugins/system/diff-viewer*.tsx, mini/footer.width.ts,
   util/form.ts). Sidebar toggle stays session-route only (home
   no-op, par233/329 child rule kept); sidebar width stays the
   fixed 42 (drag resize not half-done).

   Gaps fixed:
   - diff load reset: viewer.rs load()/loaded() run reset() --
     tree rebuilt fully expanded, selection/reviewed/exhausted/
     menu/previews cleared, scroll forgotten. The source/base
     pick only cleared selected/scroll/reviewed/hunk, and the
     wiring then replaced the files and called open_panel's
     already-open arm (previews refresh only), so a collapsed
     tree, an exhausted single-patch mark, a stale menu and
     stale previews survived a source/base switch.
   - sidebar scroll geometry: the clamp counted content rows
     at the fixed 42 width even for a narrow overlay (todo rows
     wrap taller there), and the wheel used a fixed
     body_height-5 over the whole panel. sidebar.tsx's
     scrollbox sits between the wrapped title and the pinned
     footer (onboarding card included); the wheel reaches only
     those rows and the clamp counts rows at the painted width.
   - mini multiselect custom commit: footers/form.rs commit
     validates the resulting selections (required/min/max
     items) and a failure stays in the edit with the error.
     Mini delegated to the session form's commit_input, which
     deliberately does not validate a multiselect, so an
     under-minimum custom commit was accepted silently. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par389: " ^ name)

(* --- diff load reset (diffs/viewer.rs reset, load.rs) --- *)

let make_state () =
  let session = Session.create_new ~title:"Fix the parser" () in
  Session.add_user session "first question";
  let tui =
    Tui.create ~agent:"build" ~model:"big-pickle" ~provider:"opencode"
      ~directory:"/tmp/proj" ~color_enabled:false session
  in
  Tui_app.create ~width:160 ~height:40 tui

let diff_file file : Tui_feature.diff_file =
  {
    file;
    patch = "@@ -1 +1 @@\n-old\n+new\n";
    additions = 1;
    deletions = 1;
    status = "modified";
  }

let with_diff ~source files =
  let state = make_state () in
  let state =
    Tui_app.set_screens state
      {
        Tui_screens.default_data with
        diff_files = files;
        diff_source = source;
      }
  in
  fst (Tui_app.dispatch_command state "diff.open")

let () =
  let files = [ diff_file "src/a.ml"; diff_file "src/b.ml" ] in
  let state = with_diff ~source:"working" files in
  (* collapse the tree, review, exhaust, open the menu *)
  let state =
    {
      state with
      Tui_app.diff_expanded = [];
      diff_reviewed = [ "src/a.ml" ];
      diff_selected = Some 1;
      diff_scroll = 7;
      diff_tree_scroll = 3;
      diff_exhausted = Some 1;
      diff_menu = Some (1, 90, 4);
      diff_previews = [ ("src/a.ml", Tui_feature.Diff_preview_loading) ];
      diff_g_pending = true;
    }
  in
  (* the pick itself clears the load state it can *)
  let picked, action =
    Tui_app.select_dialog state Tui_app.Diff_source "branch"
  in
  check "source switch loads" (action = Tui_app.Command "diff.source:branch");
  check "pick clears exhausted/menu/previews"
    (picked.Tui_app.diff_exhausted = None
    && picked.diff_menu = None && picked.diff_previews = []
    && picked.diff_tree_scroll = 0 && not picked.diff_g_pending);
  (* wiring replaces the files, then loaded() resets: the new
     tree is fully expanded even though the old one collapsed *)
  let loaded =
    Tui_app.diff_reset_loaded
      {
        picked with
        screens =
          {
            picked.screens with
            diff_files = [ diff_file "lib/x.ml"; diff_file "lib/y.ml" ];
          };
        diff_expanded = [];
        diff_reviewed = [ "lib/x.ml" ];
        diff_selected = Some 0;
        diff_scroll = 5;
      }
  in
  let tree =
    Tui_feature.build_file_tree
      [ diff_file "lib/x.ml"; diff_file "lib/y.ml" ]
  in
  check "loaded tree fully expanded"
    (List.sort compare loaded.Tui_app.diff_expanded
    = List.sort compare (Tui_feature.all_expanded_directories tree));
  check "loaded clears reviewed/selected/scroll"
    (loaded.diff_reviewed = [] && loaded.diff_selected = None
    && loaded.diff_scroll = 0 && loaded.diff_exhausted = None
    && loaded.diff_menu = None && loaded.diff_previews = []);
  (* a base change that loads resets the same way *)
  let state = with_diff ~source:"branch" files in
  let state =
    {
      state with
      screens = { state.screens with diff_base = Some "main" };
      Tui_app.diff_exhausted = Some 0;
      diff_menu = Some (0, 90, 4);
    }
  in
  let picked, action =
    Tui_app.select_dialog state Tui_app.Diff_base "dev"
  in
  check "base switch loads" (action = Tui_app.Command "diff.base:dev");
  check "base pick clears exhausted/menu"
    (picked.Tui_app.diff_exhausted = None && picked.diff_menu = None)

(* --- sidebar scroll area / clamp width (sidebar.tsx) --- *)

let () =
  let sidebar =
    Tui_sidebar.create_sidebar ~visible:true ~title:"Fix the parser"
      ~directory:"~/proj" ()
  in
  (* head: blank + 1 title row + blank; tail: blank + directory
     + blank *)
  let head, body =
    Tui_sidebar.sidebar_scroll_area ~width:42 ~height:24 sidebar
  in
  check "scroll area plain" (head = 3 && body = 24 - 3 - 3);
  (* a title wrapping to 3 rows at width 42 (35 cells) shrinks
     the scrollbox by the extra rows *)
  let sidebar =
    Tui_sidebar.create_sidebar ~visible:true
      ~title:(String.make 100 'a') ~directory:"~/proj" ()
  in
  let head, body =
    Tui_sidebar.sidebar_scroll_area ~width:42 ~height:24 sidebar
  in
  check "scroll area wrapped title" (head = 5 && body = 24 - 5 - 3);
  (* the onboarding card (terminal height >= 22) is footer rows,
     not scrollbox rows *)
  let sidebar =
    Tui_sidebar.create_sidebar ~visible:true ~title:"Fix the parser"
      ~onboarding:true ~directory:"~/proj" ()
  in
  let _, body_card =
    Tui_sidebar.sidebar_scroll_area ~terminal_height:24 ~width:42
      ~height:24 sidebar
  in
  let _, body_short =
    Tui_sidebar.sidebar_scroll_area ~terminal_height:21 ~width:42
      ~height:24 sidebar
  in
  check "scroll area onboarding shrinks body" (body_card < body_short);
  (* clamp counts rows at the painted width: one long todo wraps
     to more rows in a 20-wide overlay than at 42, so the max
     offset grows *)
  let sidebar =
    Tui_sidebar.create_sidebar ~visible:true ~scroll:100
      ~todos:
        [
          {
            Tui_sidebar.content = String.make 120 'x';
            status = Tui_sidebar.Pending;
          };
        ]
      ()
  in
  let at42 =
    Tui_sidebar.clamp_sidebar_scroll ~width:42 ~body_height:2 sidebar
  in
  let at20 =
    Tui_sidebar.clamp_sidebar_scroll ~width:20 ~body_height:2 sidebar
  in
  check "clamp counts narrow rows" (at20 > at42);
  let scrolled =
    Tui_sidebar.scroll_sidebar ~width:20 ~body_height:2 ~delta:100
      { sidebar with scroll = 0 }
  in
  check "scroll_sidebar narrow width" (scrolled.scroll = at20)

(* --- mini multiselect custom commit (footers/form.rs) --- *)

let mini_state fields =
  let session = Session.create "ses_par389" in
  let state = Mini_live.create session in
  {
    state with
    Mini_live.form_view =
      Some (Form_present.create_view ~title:"Tags" ~fields);
  }

let multi_field ?(required = false) ?min_items ?max_items () =
  Form_present.make_field ~key:"m" ~title:"Tags" ~custom:true ~required
    ?min_items ?max_items
    ~options:[ ("a", "A", None); ("b", "B", None) ]
    "multiselect"

let edit_custom state text =
  match state.Mini_live.form_view with
  | Some view ->
      let field = Option.get (Form_present.current_field view) in
      let view =
        Form_present.update_custom
          { view with editing = true; selected = 2 }
          field text
      in
      { state with Mini_live.form_view = Some view }
  | None -> failwith "par389: no form view"

let view_of state =
  match state.Mini_live.form_view with
  | Some view -> view
  | None -> failwith "par389: form closed"

let () =
  (* min_items 2: one custom pick does not commit *)
  let state = mini_state [ multi_field ~min_items:2 () ] in
  let state = edit_custom state "mine" in
  let state, action = Mini_live.step_form_view state Mini.Enter in
  let view = view_of state in
  check "mini multi under-min stays" (action = Mini_live.Continue);
  check "mini multi under-min error" (view.error = "Select at least 2");
  check "mini multi under-min still editing" view.editing;
  (* required: clearing the custom text does not commit empty *)
  let state = mini_state [ multi_field ~required:true () ] in
  let state = edit_custom state "mine" in
  let state = edit_custom state "" in
  let state, _ = Mini_live.step_form_view state Mini.Enter in
  let view = view_of state in
  check "mini multi required empty error"
    (view.error = "Select at least one option" && view.editing);
  (* optional min_items: empty is validated as [], not dropped *)
  let state = mini_state [ multi_field ~min_items:1 () ] in
  let state = edit_custom state "" in
  let state, _ = Mini_live.step_form_view state Mini.Enter in
  let view = view_of state in
  check "mini multi optional min empty error"
    (view.error = "Select at least 1" && view.editing);
  (* a valid custom commit still leaves the edit *)
  let state = mini_state [ multi_field ~min_items:1 () ] in
  let state = edit_custom state "mine" in
  let state, _ = Mini_live.step_form_view state Mini.Enter in
  let view = view_of state in
  check "mini multi valid commits"
    (view.error = "" && not view.editing
    && Form_present.answer_of view "m"
       = Some (Json.Array [ Json.String "mine" ]))
