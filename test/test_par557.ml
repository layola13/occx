(* par557: sidebar/diff/mini/form rescan vs opencode v2.6.6
   (source read as text only, never compiled or run:
   feature-plugins/sidebar/{context,limit,mcp,todo,footer}.tsx,
   routes/session/{sidebar,form}.tsx,
   feature-plugins/system/diff-viewer{,-file-tree,-file-menu,
   -image}.tsx + diff-viewer-file-tree-utils.ts,
   component/patch-diff.tsx, util/{diff,form,todo,session,
   usage-limits,connected-provider}.ts, ui/{layout,file-path}.tsx,
   mini/{form.shared,footer.width,mono,verbosity,turn-summary}.ts).

   No provable 1:1 gap found in this lane: the areas above were
   rechecked item by item and matched (TS/cli-rs divergences
   settled by earlier lanes -- mini formUnsupported check order,
   clampSessionTabsWidth preferred-vs-minimum, empty form
   placeholder, monoTruncate UTF-16 vs chars -- left as they
   stand).  This test pins edge semantics probed in this lane
   that earlier lines did not pin; zero library change. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par557: " ^ name)

let contains haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec go i =
    i + n <= h && (String.sub haystack i n = needle || go (i + 1))
  in
  n = 0 || go 0

let any_line needle lines = List.exists (fun line -> contains line needle) lines

(* --- sidebar context (context.tsx): cost alone shows the
       section with only the spent row; percent is nested under
       usage, so percent without tokens never paints; zero or
       negative cost alone hides the section (cost() > 0) --- *)

let () =
  let sidebar =
    Tui_sidebar.create_sidebar ~color_enabled:false ~percent:42 ~cost:2.5 ()
  in
  let context = Tui_sidebar.context_section ~width:42 sidebar in
  check "context cost only"
    (any_line "Context" context && any_line "$2.50 spent" context
     && not (any_line "tokens" context)
     && not (any_line "% used" context));
  let sidebar =
    Tui_sidebar.create_sidebar ~color_enabled:false ~cost:(-1.) ()
  in
  check "context negative cost hidden"
    (Tui_sidebar.context_section ~width:42 sidebar = []);
  (* limit.tsx: shown whenever a limit applies, even $0 left *)
  let sidebar =
    Tui_sidebar.create_sidebar ~color_enabled:false ~limit_left:0. ()
  in
  check "limit zero remaining"
    (any_line "$0 remaining"
       (Tui_sidebar.limit_section ~width:42 sidebar));
  let sidebar =
    Tui_sidebar.create_sidebar ~color_enabled:false ~limit_left:0.004 ()
  in
  check "limit sub-cent remaining"
    (any_line "<$0.01 remaining"
       (Tui_sidebar.limit_section ~width:42 sidebar));
  (* footer.tsx onboarding: height >= 22 gate is inclusive *)
  let sidebar =
    Tui_sidebar.create_sidebar ~color_enabled:false ~onboarding:true ()
  in
  check "onboarding height 21 hidden"
    (Tui_sidebar.onboarding_lines ~width:42 ~height:21 sidebar = []);
  check "onboarding height 22 shown"
    (any_line "Getting started"
       (Tui_sidebar.onboarding_lines ~width:42 ~height:22 sidebar))

(* --- diff heading/menu/image (diff-viewer.tsx heading,
       diff-viewer-file-menu.tsx, diff-viewer-image.tsx):
       image counts read "Image" not +a -d, reviewed check
       prefixes it; menu width clamps to the terminal;
       isDiffImageFile is case-insensitive and anchored --- *)

let () =
  let file : Tui_feature.diff_file =
    {
      file = "a/b.PNG";
      patch = "";
      additions = 3;
      deletions = 1;
      status = "modified";
    }
  in
  check "image file case-insensitive" (Tui_feature.is_diff_image_file file.file);
  check "image file anchored"
    (not (Tui_feature.is_diff_image_file "a.png.bak")
     && not (Tui_feature.is_diff_image_file "apng")
     && Tui_feature.is_diff_image_file "a.jpeg"
     && Tui_feature.is_diff_image_file "a.jpg");
  let heading =
    Tui_feature.diff_heading_line ~width:80 ~compact:false ~reviewed:true file
  in
  check "heading image reviewed"
    (contains heading "✓ Image" && not (contains heading "+3"));
  let file = { file with file = "a/b.ml" } in
  let heading =
    Tui_feature.diff_heading_line ~width:80 ~compact:false ~reviewed:false file
  in
  check "heading counts" (contains heading "+3 -1");
  check "menu width clamps"
    (Tui_feature.diff_menu_width ~terminal_width:10 = 10
     && Tui_feature.diff_menu_width ~terminal_width:80 = 19);
  check "menu label"
    (Tui_feature.diff_menu_label ~reviewed:false = "Mark complete"
     && Tui_feature.diff_menu_label ~reviewed:true = "Mark incomplete");
  (* layout: full-layout threshold 30+4+54=88, tree width
     clamp(width/4,30,40), split needs 100 of patch pane *)
  check "diff compact threshold"
    (Tui_feature.diff_compact 87 && not (Tui_feature.diff_compact 88));
  check "diff tree width clamp"
    (Tui_feature.diff_file_tree_width 80 = 30
     && Tui_feature.diff_file_tree_width 200 = 40
     && Tui_feature.diff_file_tree_width 144 = 36);
  check "diff split available"
    (not (Tui_feature.diff_split_available ~width:130 ~tree:true)
     && Tui_feature.diff_split_available ~width:200 ~tree:true)

(* --- mini footer statusline (footer.width.ts): model identity
       truncates only past cells+ellipsis; empty variant adds
       no brackets; mono separator/ellipsis; a stage that does
       not fit stops admission (no backfill) --- *)

let () =
  let text groups = Mini.statusline_text ~mono:false groups in
  (* name width 9 = 8 cells + 1 ellipsis: kept whole *)
  let groups =
    Mini.footer_statusline_policy ~width:80 ~mono:false
      ~model:("123456789", Some "") ()
  in
  check "identity exact fit no truncate" (text groups = "123456789");
  (* name width 10 > 8+1: first stage truncates to 8 + ellipsis,
     but the later identity(24) stage fits at width 80 and
     replaces it with the whole name *)
  let groups =
    Mini.footer_statusline_policy ~width:80 ~mono:false
      ~model:("1234567890", Some "high") ()
  in
  check "identity widens with room" (text groups = "1234567890 [high]");
  (* narrow: only the truncated identity fits *)
  let groups =
    Mini.footer_statusline_policy ~width:9 ~mono:false
      ~model:("1234567890", None) ()
  in
  check "identity truncated narrow"
    (text groups = "12345678\u{2026}");
  (* mono: "..." ellipsis, " - " separator *)
  let groups =
    Mini.footer_statusline_policy ~width:80 ~mono:true
      ~status:("busy", None) ~model:("m", None) ()
  in
  check "mono separator"
    (Mini.statusline_text ~mono:true groups = "busy - m");
  (* no backfill: cost stage too wide stops provider/menu *)
  let groups =
    Mini.footer_statusline_policy ~width:12 ~mono:false
      ~model:("m", None) ~cost:"$123456789" ~provider:"p" ()
  in
  check "statusline no backfill" (text groups = "m")

(* --- mini verbosity (verbosity.ts): presets, custom nearest
       with ties to the earlier level, clamp at both ends,
       change is None when the cycle lands back --- *)

let () =
  let options = Mini.default_options in
  check "verbosity default preset"
    (Mini_service.match_verbosity options = Mini_service.Default_verbosity);
  let quiet = Mini_service.apply_verbosity options Mini_service.Quiet in
  check "verbosity quiet knobs"
    (not quiet.thinking_show && not quiet.tools_show
     && not quiet.shell_output_show && not quiet.turn_summary_show
     && not quiet.footer_show);
  check "verbosity clamp low"
    (Mini_service.cycle_verbosity quiet (-1) = Mini_service.Quiet
     && Mini_service.verbosity_change quiet (-1) = None);
  let everything =
    Mini_service.apply_verbosity options Mini_service.Everything
  in
  check "verbosity clamp high"
    (Mini_service.cycle_verbosity everything 1 = Mini_service.Everything
     && Mini_service.verbosity_change everything 1 = None);
  (* custom one knob off default: nearest is default, cycle up
     lands everything, cycle down lands quiet *)
  let custom = { options with tools_show = true } in
  check "verbosity custom nearest"
    (Mini_service.match_verbosity custom = Mini_service.Custom_verbosity
     && Mini_service.cycle_verbosity custom 1 = Mini_service.Everything
     && Mini_service.cycle_verbosity custom (-1) = Mini_service.Quiet)

(* --- form initial/selected/move (util/form.ts
       formInitialValues/formSelected, mini/form.shared.ts
       formMove): a custom default outside the options seeds
       the custom text and selects the custom row; a default
       inside the options does not; boolean false selects No;
       move wraps both ways --- *)

let () =
  let option value : Mini_service.form_option =
    { value; label = value; description = None }
  in
  let field default =
    Mini_service.form_field ~key:"k" ~options:[ option "a"; option "b" ]
      ~custom:true ~default:(Mini_service.Str default) Mini_service.F_string
  in
  let form field : Mini_service.form =
    { id = "f"; session_id = "s"; fields = [ field ] }
  in
  let state = Mini_service.form_create (form (field "zzz")) in
  check "custom default seeds custom text"
    (List.assoc_opt "k" state.custom_text = Some "zzz"
     && state.selected = 2);
  let state = Mini_service.form_create (form (field "b")) in
  check "option default no custom text"
    (state.custom_text = [] && state.selected = 1);
  let bool_field =
    Mini_service.form_field ~key:"k"
      ~default:(Mini_service.Bool false) Mini_service.F_boolean
  in
  let state = Mini_service.form_create (form bool_field) in
  check "boolean false selects No" (state.selected = 1);
  (* formMove wraps: selected 2 of 3 rows, +1 -> 0, -1 -> 1 *)
  let state = Mini_service.form_create (form (field "zzz")) in
  check "form move wraps"
    ((Mini_service.form_move state (form (field "zzz")) 1).selected = 0
     && (Mini_service.form_move state (form (field "zzz")) (-1)).selected = 1);
  (* formAnswer drops undefined answers, keeps false/empty *)
  let fields =
    [
      Mini_service.form_field ~key:"a" Mini_service.F_string;
      Mini_service.form_field ~key:"b"
        ~default:(Mini_service.Bool false) Mini_service.F_boolean;
    ]
  in
  let form : Mini_service.form = { id = "f"; session_id = "s"; fields } in
  let state = Mini_service.form_create form in
  check "form answer drops undefined"
    (Mini_service.form_answer form state
     = Some [ ("b", Mini_service.Bool false) ])

let () = print_endline "test_par557 ok"
