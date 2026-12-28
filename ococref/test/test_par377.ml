(* par377: sidebar/diff/mini/form rescan vs opencode v2.6.6
   (read as text only: tui ui/file-path.tsx, cli-rs mini
   footers/{menu,panel,form,mod}.rs, feature-plugins/sidebar sections).
   Sidebar sections/footer and the session form rescanned:
   already match (par349-373).

   Gaps fixed:
   - diff: Tui_feature carried a second truncateFilePath copy
     whose UNC handling diverged from file-path.tsx (lone
     "//host" treated as a UNC root, mixed-separator UNC split
     on one separator); it now delegates to the shared
     Tui_util implementation the sidebar footer already used.
   - mini panel: a compact (short-terminal) panel suppresses
     the grouped menu's category headers/spacers
     (footers/menu.rs grouped_rows compact, panel.rs passes
     layout.compact).
   - mini panel: the model panel has background=false, so its
     bottom row is blank, not the half-block border
     (footers/mod.rs open_route, panel.rs paint).
   - mini panel: the header hint filter reads the full title
     width, not the fitted title (panel.rs paint).
   - mini form: an empty-string metadata message still adds
     its line (footers/form.rs paint), unlike the session form. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par377: " ^ name)

let contains hay needle =
  let lh = String.length hay and ln = String.length needle in
  let rec go i =
    i + ln <= lh && (String.sub hay i ln = needle || go (i + 1))
  in
  go 0

let trim = String.trim

(* --- diff truncateFilePath UNC (ui/file-path.tsx:35-47) --- *)

let () =
  let trunc = Tui_feature.truncate_file_path in
  (* no share: not a UNC root, root is "/" *)
  check "lone //host" (trunc "//verylongservername" 10 = "/verylong…");
  (* single backslash: windows path, no root *)
  check "lone \\host" (trunc "\\verylongservername" 10 = "verylongs…");
  (* mixed separators between host/share and the rest *)
  check "unc //host/share\\file"
    (trunc "//host/share\\verylongfilename.txt" 20
     = "//host/share/ve….txt");
  check "unc \\\\host/share/file"
    (trunc "\\\\host/share/verylongfilename.txt" 20
     = "\\\\host\\share\\ve….txt");
  (* plain paths unchanged *)
  check "plain path fits" (trunc "/a/b/c.txt" 38 = "/a/b/c.txt");
  check "drive path"
    (trunc "C:\\very\\long\\path\\to\\file.txt" 20
     = Tui_util.truncate_file_path "C:\\very\\long\\path\\to\\file.txt" 20)

(* --- mini panel compact grouped menu + background + hint --- *)

let panel_entries =
  List.init 4 (fun i ->
      Mini_service.panel_entry
        ~category:(if i < 2 then "One" else "Two")
        ~display:("item" ^ string_of_int i) ~value:"" ~action:"" ())

let panel ?background ~height ~title ~hint () =
  Mini_service.panel_lines ?background ~width:60 ~height ~mono:false ~title
    ~count_visible:true ~query:"" ~count:4 ~total:4 ~placeholder:"Search"
    ~hint ~grouped:true ~empty:"none" ~selected:0 ~offset:0 ~limit:10
    ~rows:6 panel_entries
  |> fun (lines, _, _) -> List.map snd lines

let () =
  (* short terminal: compact, no category headers/spacers *)
  let lines = panel ~height:12 ~title:"Commands" ~hint:None () in
  let text = String.concat "\n" lines in
  check "compact shows items" (contains text "item0" && contains text "item3");
  check "compact hides group headers"
    (not (contains text "One") && not (contains text "Two"));
  (* tall terminal: headers return *)
  let lines = panel ~height:24 ~title:"Commands" ~hint:None () in
  let text = String.concat "\n" lines in
  check "full shows group headers"
    (contains text "One" && contains text "Two");
  (* group_follow in compact row space: 12 items, limit 10,
     stepping to the end leaves offset 2 (no header rows) *)
  let items =
    List.init 12 (fun i ->
        Mini_service.menu_item ~display:(string_of_int i) ~value:""
          ~category:(if i < 6 then "One" else "Two") ())
  in
  let state = ref Mini_service.empty_group_state in
  for selected = 0 to 11 do
    state :=
      Mini_service.group_follow ~compact:true ~limit:10 items selected
        !state
  done;
  check "compact group offset" (!state.group_offset = 2)

let () =
  (* model panel (background=false): blank bottom, no half-block *)
  let lines =
    panel ~background:false ~height:24 ~title:"Select model" ~hint:None ()
  in
  let text = String.concat "\n" lines in
  check "model panel no half-block" (not (contains text "▀"));
  check "model panel bottom blank"
    (trim (List.nth lines (List.length lines - 1)) = "");
  let lines = panel ~height:24 ~title:"Commands" ~hint:None () in
  check "background panel half-block"
    (contains (String.concat "\n" lines) "▀")

let () =
  (* a title wider than the room drops the hint even though the
     fitted title would leave space for it *)
  let long_title = String.make 80 'T' in
  let lines =
    panel ~height:24 ~title:long_title ~hint:(Some "left/right change") ()
  in
  check "wide title drops hint"
    (not (contains (String.concat "\n" lines) "left/right"));
  let lines =
    panel ~height:24 ~title:"Settings" ~hint:(Some "left/right change") ()
  in
  check "short title keeps hint"
    (contains (String.concat "\n" lines) "left/right change · esc")

(* --- mini form empty message (footers/form.rs paint) --- *)

let () =
  let field =
    Form_present.make_field ~key:"name" ~title:"Name" "string"
  in
  let view = Form_present.create_view ~title:"Ask" ~fields:[ field ] in
  let with_message message =
    Mini_live.form_view_lines ~width:60 ~height:24 ~mono:false
      { view with Form_present.view_message = message }
    |> List.map trim
  in
  let none = with_message None in
  let empty = with_message (Some "") in
  let some = with_message (Some "hello") in
  check "empty message adds a row" (List.length empty = List.length none + 2);
  check "message row shown"
    (List.length some = List.length empty && List.mem "hello" some)
