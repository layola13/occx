(* par349: sidebar/tabs/diff/form/mini rescan vs opencode
   v2.6.6 (mini footer.menu.tsx groupOffset + cli-rs mini
   footers/menu.rs Groups, feature-plugins/system/
   diff-viewer.tsx + cli-rs diffs/view.rs, routes/session/
   form.tsx + cli-rs routes/session/form.rs truncate/tabbed;
   read as text only). Sidebar/tabs rescanned (sidebar
   context/limit/mcp/todo/footer, session-tabs-model/rail):
   already match, no change there.

   Gaps fixed:
   - mini grouped menu window steps with the margin in
     grouped-row space on one-row moves (headers/spacers
     included), instead of only revealing the selection;
     jumps still reveal.
   - diff body-state message (loading/error/unavailable/
     empty) keeps paddingTop compact 1 / full 2, and the
     source header is replaced by the file tree when shown.
   - diff help affordances (? header cell, compact footer
     "see all", and their clicks) only exist while diff.help
     is bound.
   - diff file heading: inset + padding, path left, reviewed
     check then Image/+additions -deletions right-aligned.
   - session form tab labels truncate/count chars
     (codepoints), not graphemes/display width, for both the
     label text and the tabbed threshold. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par349: " ^ name)

let contains haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec go i = i + n <= h && (String.sub haystack i n = needle || go (i + 1)) in
  n = 0 || go 0

let starts_with text prefix =
  String.length text >= String.length prefix
  && String.sub text 0 (String.length prefix) = prefix

let ends_with text suffix =
  String.length text >= String.length suffix
  && String.sub text
       (String.length text - String.length suffix)
       (String.length suffix)
     = suffix

(* --- mini grouped menu window --- *)

let () =
  let items =
    List.init 12 (fun i ->
        Mini_service.menu_item ~display:(string_of_int i) ~value:""
          ~category:(if i < 6 then "One" else "Two") ())
  in
  let state = ref Mini_service.empty_group_state in
  let offsets = ref [] in
  for selected = 0 to 11 do
    state := Mini_service.group_follow ~limit:10 items selected !state;
    offsets := !state.group_offset :: !offsets
  done;
  let offsets = List.rev !offsets in
  (* item 6 is grouped row 9 (header, 6 items, spacer, header);
     stepping onto it scrolls with the two-row margin *)
  check "group step margin at group boundary"
    (List.nth offsets 6 = 2);
  check "group window ends at last rows" (List.nth offsets 11 = 5);
  (* a jump back reveals only: header above item 0 stays hidden *)
  let state = Mini_service.group_follow ~limit:10 items 0 !state in
  check "group jump reveals" (state.group_offset = 1);
  (* rendering from the stepped start shows the selection with
     margin rows below it *)
  let lines =
    Mini_service.menu_lines ~group_start:2 ~width:40 ~mono:false
      ~grouped:true ~empty:"none" ~selected:6 ~offset:0 ~rows:10 items
    |> List.map snd
  in
  let text = String.concat "\n" lines in
  check "group window shows second header" (contains text "Two");
  check "group window shows selected" (contains text "6");
  check "group window scrolled past first header"
    (not (contains text "One"))

(* --- diff heading --- *)

let diff_file ?(status = "modified") ?(additions = 1) ?(deletions = 1)
    file : Tui_feature.diff_file =
  {
    file;
    patch = "@@ -1 +1 @@\n-old\n+new\n";
    additions;
    deletions;
    status;
  }

let () =
  let line =
    Tui_feature.diff_heading_line ~width:120 ~compact:false
      ~reviewed:true
      (diff_file ~additions:12 ~deletions:3 "src/a.ml")
  in
  check "heading full left inset+pad" (starts_with line "   src/a.ml");
  check "heading reviewed check before counts"
    (ends_with line "✓ +12 -3   ");
  check "heading full width" (Tui.text_width line = 120);
  let line =
    Tui_feature.diff_heading_line ~width:80 ~compact:true
      ~reviewed:false (diff_file "img.png")
  in
  check "heading compact left pad" (starts_with line "  img.png");
  check "heading image right" (ends_with line "Image ");
  check "heading compact width" (Tui.text_width line = 80);
  let long =
    Tui_feature.diff_heading_line ~width:40 ~compact:false
      ~reviewed:false
      (diff_file "packages/opencode/src/cli/very/long/path/to/file.ml")
  in
  check "heading long path truncated to pane"
    (Tui.text_width long = 40 && contains long "file.ml"
   && ends_with long "+1 -1   ")

(* --- diff panel message / help affordances --- *)

let make_state ?(width = 160) ?(height = 20) () =
  let session = Session.create_new () in
  let tui =
    Tui.create ~agent:"build" ~model:"big-pickle" ~provider:"opencode"
      ~directory:"/tmp/proj" ~color_enabled:false session
  in
  Tui_app.create ~width ~height tui

let with_diff ?width ?height ?(diff_files = []) ?(loading = false) () =
  let state = make_state ?width ?height () in
  let state =
    Tui_app.set_screens state
      {
        Tui_screens.default_data with
        diff_files;
        diff_source = "working";
        diff_loading = loading;
      }
  in
  fst (Tui_app.dispatch_command state "diff.open")

let lines state =
  Tui_app.render_lines ~color:false ~width:(Tui_app.width state)
    ~height:(Tui_app.height state) state

let unbind_help state =
  let keybinds =
    Tui_keybind.resolve
      (Json.Object
         [
           ( "keybinds",
             Json.Object [ ("diff.help", Json.String "none") ] );
         ])
  in
  {
    state with
    Tui_app.screens = { state.Tui_app.screens with keybinds };
  }

let click x y state =
  let state, _ =
    Tui_app.step_term_event state (`Mouse (`Press `Left, (x, y), []))
  in
  fst (Tui_app.step_term_event state (`Mouse (`Release, (x, y), [])))

let () =
  let files = [ diff_file "src/a.ml"; diff_file "src/b.ml" ] in
  (* loading with files at full width: tree replaces the source
     header, message under two blank padding rows *)
  let state = with_diff ~diff_files:files ~loading:true () in
  let rows = lines state in
  check "loading message top padding"
    (contains (List.nth rows 2) "Loading diff");
  check "loading no source header with tree"
    (not (contains (String.concat "\n" rows) "Uncommitted"));
  (* empty at full width: header, two padding rows, message *)
  let state = with_diff () in
  let rows = lines state in
  check "empty header row" (contains (List.nth rows 0) "Uncommitted");
  check "empty message after full padding"
    (contains (List.nth rows 3) "No changes to show");
  check "header help cell bound" (ends_with (List.nth rows 0) "?");
  let clicked = click 159 0 state in
  check "header help click opens" clicked.Tui_app.diff_help;
  let clicked = click 158 0 state in
  check "header gap click is not help"
    (not clicked.Tui_app.diff_help);
  (* unbound: no ? cell, no click, count keeps right padding *)
  let state = unbind_help (with_diff ()) in
  let rows = lines state in
  check "header help cell unbound"
    (not (contains (List.nth rows 0) "?")
    && ends_with (String.trim (List.nth rows 0)) "0/0");
  let clicked = click 159 0 state in
  check "header help click unbound" (not clicked.Tui_app.diff_help);
  (* compact empty: one padding row, footer see-all only bound *)
  let state = with_diff ~width:80 () in
  let rows = lines state in
  check "compact message after one padding row"
    (contains (List.nth rows 2) "No changes to show");
  check "compact footer see all bound"
    (contains (List.nth rows 19) "see all");
  let state = unbind_help (with_diff ~width:80 ()) in
  let rows = lines state in
  check "compact footer see all unbound"
    (not (contains (List.nth rows 19) "see all"));
  let clicked = click 75 19 state in
  check "compact footer help click unbound"
    (not clicked.Tui_app.diff_help)

(* --- session form tab label chars --- *)

let () =
  let wide = String.concat "" (List.init 25 (fun _ -> "界")) in
  check "label char count wide" (Form_present.label_char_count wide = 25);
  let truncated = Form_present.truncate_label 24 wide in
  check "label truncate keeps 23 wide chars"
    (Form_present.label_char_count truncated = 24
    && ends_with truncated "…");
  (* combining marks count as chars, not graphemes *)
  let combining =
    String.concat "" (List.init 25 (fun _ -> "e\u{301}"))
  in
  check "label char count combining"
    (Form_present.label_char_count combining = 50);
  check "label truncate combining by chars"
    (Form_present.label_char_count
       (Form_present.truncate_label 24 combining)
     = 24);
  check "label truncate trims trailing space"
    (Form_present.truncate_label 6 "abcde   f" = "abcde…");
  (* tabbed threshold by char count: two 10-wide-char labels
     tab at width 50 even though they paint 20 cells each *)
  let session = Session.create_new ~title:"Root" () in
  let tui = Tui.create ~color_enabled:false session in
  let state = Tui_app.create ~width:80 ~height:24 tui in
  let title = String.concat "" (List.init 10 (fun _ -> "界")) in
  let fields =
    [
      Form_present.make_field ~key:"a" ~title "string";
      Form_present.make_field ~key:"b" ~title "string";
    ]
  in
  let view = Form_present.create_view ~title:"Ask" ~fields in
  let text =
    Tui_app.form_lines ~color:false ~height:24 ~width:50 state view
    |> String.concat "\n"
  in
  check "form tabs by char count" (contains text "Submit");
  check "form not field counter" (not (contains text "Field 1 of 2"))

let () = print_endline "test_par349 ok"
