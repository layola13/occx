(* par283: dialogs/palette/pickers/question/permission rescan vs
   opencode v2.6.6 (cli-rs ui/{select,dialog,palette,permission,
   alert,confirm,prompt}.rs, tui dialogs/{palette,model,agent,
   variant,skill,fork,rename,timeline,message,stash,queued,
   pending_steer,theme_list,session_list}.rs,
   routes/session/{permission,form,tools/question}.rs).

   Gaps fixed in the select core (ui/select.rs):
   - look(): empty search description falls back, empty/grouped
     descriptions and empty footers (an empty search footer
     blocks the fallback) show nothing.
   - shown_title cuts the title to 61 characters with an
     ellipsis (truncate counts code points, astral included);
     details under a row are cut in the middle to the content
     width (dialog width - 12).
   - option_rows: a multi-line title/description/footer (queued
     prompts) takes that many laid-out rows in both renderers,
     scroll and mouse hit-testing, while the list height still
     counts one row per option/header/detail.
   - an option's own bg/fg (stash/delete confirm) apply only on
     the active row, in the line renderer too. *)

open Ocaml_opencode_lib

let check name cond =
  if not cond then failwith ("test_par283: " ^ name)

let contains haystack needle =
  let rec go i =
    i + String.length needle <= String.length haystack
    && (String.sub haystack i (String.length needle) = needle || go (i + 1))
  in
  needle = "" || go 0

let col_of line needle =
  let rec go i =
    if i + String.length needle > String.length line then -1
    else if String.sub line i (String.length needle) = needle then
      Tui.text_width (String.sub line 0 i)
    else go (i + 1)
  in
  go 0

let dialog ?(flat = false) items =
  Tui_dialog.create ~color_enabled:false ~kind:Tui_dialog.Commands
    ~title:"Pick" ~title_placeholder:"Search" ~search_in_title:true ~flat
    items

let item ?description ?search_description ?footer ?search_footer ?category
    ?details ?row_bg ?row_fg value title =
  Tui_dialog.make_item ?description ?search_description ?footer
    ?search_footer ?category ?details ?row_bg ?row_fg ~value ~title ()

let () =
  (* --- look(): empty description/footer semantics --- *)
  let flat_dialog = { (dialog ~flat:true []) with filter = "x" } in
  let grouped_dialog = dialog [] in
  let desc state it = Tui_dialog.option_description state it in
  let foot state it = Tui_dialog.option_footer state it in
  check "empty search description falls back"
    (desc flat_dialog
       (item ~description:"real" ~search_description:"" "a" "A")
     = Some "real");
  check "empty description shows nothing"
    (desc flat_dialog (item ~description:"" "a" "A") = None
    && desc grouped_dialog (item ~description:"" "a" "A") = None);
  check "grouped description equal to category suppressed"
    (desc grouped_dialog
       (item ~description:"Cat" ~category:"Cat" "a" "A")
     = None);
  check "empty search footer blocks fallback"
    (foot flat_dialog
       (item ~footer:"foot" ~search_footer:"" ~category:"Cat" "a" "A")
     = None);
  check "flattened footer falls back to category then footer"
    (foot flat_dialog (item ~footer:"foot" ~category:"Cat" "a" "A")
     = Some "Cat"
    && foot flat_dialog (item ~footer:"foot" "a" "A") = Some "foot");
  check "empty grouped footer shows nothing"
    (foot grouped_dialog (item ~footer:"" "a" "A") = None);

  (* --- truncate counts characters; shown_title is 61 --- *)
  check "shown_title 61 chars with ellipsis"
    (Tui_dialog.shown_title (item "a" (String.make 70 'a'))
     = String.make 60 'a' ^ "…");
  check "shown_title at 61 unchanged"
    (Tui_dialog.shown_title (item "a" (String.make 61 'a'))
     = String.make 61 'a');
  let emoji = String.concat "" (List.init 30 (fun _ -> "😀")) in
  check "astral characters count once"
    (Tui_dialog.truncate_chars 30 emoji = emoji
    && Tui_dialog.truncate_chars 30 (emoji ^ "😀")
       = String.concat "" (List.init 29 (fun _ -> "😀")) ^ "…");
  check "truncate_middle characters"
    (Tui_dialog.truncate_middle_chars 10 "0123456789abc" = "01234…9abc"
    && Tui_dialog.truncate_middle_chars 1 "abc" = "…"
    && Tui_dialog.truncate_middle_chars 0 "abc" = "");

  (* --- multi-line rows: height, list height, scroll, mouse --- *)
  let queued =
    dialog ~flat:true
      [
        item ~footer:"1 of 2" "0" "line1\nline2\nline3";
        item ~footer:"2 of 2" "1" "other";
      ]
  in
  check "option row height counts title lines"
    (Tui_dialog.option_row_height queued
       (List.hd (Tui_dialog.visible_options queued))
     = 3);
  let lay = Tui_dialog.layout ~width:80 ~height:40 queued in
  check "list height counts one row per option" (lay.list_height = 2);
  let lines = Tui_dialog.render_lines ~width:80 ~height:40 queued in
  check "second title line renders"
    (List.exists (fun line -> contains line "line2") lines);
  check "third title line below the counted list height"
    (not (List.exists (fun line -> contains line "line3") lines));
  let moved = { queued with selected = 1; navigated = true } in
  let lay = Tui_dialog.layout ~width:80 ~height:40 moved in
  check "reveal scrolls by laid-out rows" (lay.scroll_offset = 2);
  let lines = Tui_dialog.render_lines ~width:80 ~height:40 moved in
  check "moved window shows line3 and other"
    (List.exists (fun line -> contains line "line3") lines
    && List.exists (fun line -> contains line "other") lines);
  check "mouse hits the multi-line row's later lines"
    (match
       Tui_dialog.option_at ~width:80 ~height:40 moved ~x:20 ~y:lay.list_y
     with
     | Some (0, _) -> true
     | _ -> false);
  check "mouse hits the next row below it"
    (match
       Tui_dialog.option_at ~width:80 ~height:40 moved ~x:20
         ~y:(lay.list_y + 1)
     with
     | Some (1, _) -> true
     | _ -> false);
  let wheeled = Tui_dialog.wheel_step ~width:80 ~height:40 queued 10 in
  check "wheel clamps to laid-out total" (wheeled.scroll_offset = 2);

  (* description and footer lines share the row height *)
  let tall =
    dialog
      [
        item ~description:"d1\nd2" ~footer:"longfooter\nx" "a" "Title";
        item "b" "Next";
      ]
  in
  check "row height is max of text and footer lines"
    (Tui_dialog.option_row_height tall
       (List.hd (Tui_dialog.visible_options tall))
     = 2);
  let lines = Tui_dialog.render_lines ~width:80 ~height:40 tall in
  let footer_line =
    List.find (fun line -> contains line "longfooter") lines
  in
  let x_line =
    List.find
      (fun line -> contains line "d2" && not (contains line "longfooter"))
      lines
  in
  check "short footer line sits at the footer cell's left"
    (col_of x_line "x" = col_of footer_line "longfooter");

  (* category header lines *)
  let categorized =
    dialog [ item ~category:"A\nB" "a" "One"; item "b" "Two" ]
  in
  let lay = Tui_dialog.layout ~width:80 ~height:40 categorized in
  check "category breaks scroll but do not count for list height"
    (lay.list_height = 3);
  let lines = Tui_dialog.render_lines ~width:80 ~height:40 categorized in
  check "second category line renders"
    (List.exists (fun line -> contains line "B") lines);

  (* details cut in the middle to dialog width - 12 = 48 *)
  let detail = String.make 30 'a' ^ String.make 30 'b' in
  let with_detail = dialog [ item ~details:[ detail ] "a" "One" ] in
  let lines = Tui_dialog.render_lines ~width:80 ~height:40 with_detail in
  check "detail middle-truncated in line renderer"
    (List.exists
       (fun line ->
         contains line (String.make 24 'a' ^ "…" ^ String.make 23 'b'))
       lines);

  (* --- pixel renderer: same multi-line rows and details --- *)
  let theme = Tui_theme.default in
  let pixel_lines state =
    Tui_pixel.select_image ~theme ~width:80 ~height:40 state
    |> Tui_notty.render_to_string ~width:80 ~height:40
    |> String.split_on_char '\n'
  in
  let lines = pixel_lines moved in
  check "pixel moved window shows line3 and other"
    (List.exists (fun line -> contains line "line3") lines
    && List.exists (fun line -> contains line "other") lines);
  let lines = pixel_lines with_detail in
  check "detail middle-truncated in pixel renderer"
    (List.exists
       (fun line ->
         contains line (String.make 24 'a' ^ "…" ^ String.make 23 'b'))
       lines);
  let long_title =
    Tui_dialog.create ~kind:Tui_dialog.Commands ~title:"Pick"
      ~title_placeholder:"Search" ~search_in_title:true
      ~size:Tui_dialog.Large [ item "a" (String.make 70 'a') ]
  in
  let lines =
    Tui_pixel.select_image ~theme ~width:120 ~height:40 long_title
    |> Tui_notty.render_to_string ~width:120 ~height:40
    |> String.split_on_char '\n'
  in
  check "pixel title cut at 61 chars with ellipsis"
    (List.exists
       (fun line -> contains line (String.make 60 'a' ^ "…"))
       lines);

  (* --- option bg/fg only on the active row --- *)
  let marked =
    Tui_dialog.create ~kind:Tui_dialog.Commands ~title:"Stash"
      ~title_placeholder:"Search" ~search_in_title:true
      [
        item ~row_bg:(Tui_theme.rgb 1 2 3) ~row_fg:(Tui_theme.rgb 4 5 6)
          "a" "Press again";
        item "b" "Other";
      ]
  in
  let rendered state =
    String.concat "\n" (Tui_dialog.render_lines ~width:80 ~height:40 state)
  in
  check "active confirm row carries its bg"
    (contains (rendered marked) "48;2;1;2;3");
  check "inactive confirm row drops its bg"
    (not (contains (rendered { marked with selected = 1 }) "48;2;1;2;3"));
  print_endline "test_par283 ok"
