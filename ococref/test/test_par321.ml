(* par321: sidebar/session-tabs/diff/terminal/permission/
   question/form rescan vs opencode v2.6.6 (component/
   session-tabs.tsx fadeTitleColor + detailColor,
   component/patch-diff.tsx gutter, feature-plugins/system/
   diff-viewer-image.tsx isDiffImageFile, routes/session/
   form.tsx initial selected, util/path-format.ts win32
   semantics; read as text only). Avoids par313 (marquee wide
   grapheme, projectName root, diff Base empty name, todos
   boundary) and par317 (form message/textual/empty options).

   Gaps fixed:
   - an overflowing tab title/detail fades over its last cells
     (fadeTitleColor) in both rails, the marquee separator
     tints toward the background, and the vertical detail base
     is text.muted tinted 0.35 toward the pulse background.
   - patch-diff gutter digits read hunk header ends only; body
     rows past the declared counts do not widen the gutter.
   - isDiffImageFile's JS $ (no m flag) matches only at the very
     end of input, so "a.png\n" is not an image (corrected in
     par385; cli-rs viewer.rs ends_with agrees).
   - form initial selected is formSelected(first configured
     answer field, its default), even when an external or
     when-hidden field precedes the field tab 0 shows.
   - path-format win32: relative/abbreviate compare drive and
     segments case-insensitively, UNC roots round-trip,
     root-relative and same-drive drive-relative inputs
     resolve against the base, and a cross-drive target stays
     absolute instead of collapsing to a relative tail. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par321: " ^ name)

let contains hay needle =
  let lh = String.length hay and ln = String.length needle in
  let rec go i = i + ln <= lh && (String.sub hay i ln = needle || go (i + 1)) in
  ln = 0 || go 0

let ansi_fg (c : Tui_theme.color) =
  Printf.sprintf "38;2;%d;%d;%d" c.r c.g c.b

(* --- session-tabs.tsx fadeTitleColor --- *)
let () =
  let white = Tui_theme.rgb 255 255 255 in
  let black = Tui_theme.rgb 0 0 0 in
  let fade index length leading =
    Tui_sidebar.fade_title_color white black index length leading
  in
  check "middle cell opaque" (fade 5 10 0. = white);
  check "last cell fades 0.92" ((fade 9 10 0.).r = 20);
  check "fade ramp first step" ((fade 6 10 0.).r = 204);
  check "leading zero keeps head opaque" (fade 0 10 0. = white);
  check "leading one fades head" ((fade 0 10 1.).r = 20);
  (* narrow titles: both fades shorten, middle stays opaque *)
  check "narrow middle opaque" (fade 2 5 1. = white);
  check "narrow last cell fades" ((fade 4 5 0.).r = 20);
  check "narrow head fades while scrolling" ((fade 0 5 1.).r = 20)

(* --- vertical + horizontal tab title/detail fade wiring --- *)
let () =
  let theme = Tui_theme.default in
  let long_title = String.make 60 'a' in
  let long_detail = String.make 60 'b' in
  let tab =
    Tui_sidebar.make_tab ~title:long_title ~detail:long_detail "ses_a"
  in
  let state = Tui_sidebar.create_tabs [ tab ] "ses_a" in
  let lines = Tui_sidebar.render_tabs ~width:42 ~height:10 state in
  (* title row: prefix 3 + 38 visible graphemes, last fades
     toward pulseBackground (raised base under selected bg) *)
  let pulse =
    Tui_theme.tint theme.background_raised_base
      theme.background_action_primary.selected
      (float_of_int theme.background_action_primary.selected.a /. 255.)
  in
  let faded_title =
    Tui_sidebar.fade_title_color theme.text_base pulse 37 38 0.
  in
  check "vertical title last cell faded"
    (contains (List.nth lines 1) (ansi_fg faded_title));
  (* detail row: base is muted tinted 0.35 toward pulse, then
     the same end fade *)
  let detail_base = Tui_theme.tint theme.text_muted pulse 0.35 in
  let faded_detail =
    Tui_sidebar.fade_title_color detail_base pulse 37 38 0.
  in
  check "vertical detail tinted and faded"
    (contains (List.nth lines 2) (ansi_fg faded_detail));
  check "vertical detail not plain muted"
    (not (contains (List.nth lines 2) (ansi_fg theme.text_muted)));
  (* a fitting title/detail stay single plain segments *)
  let short =
    Tui_sidebar.create_tabs
      [ Tui_sidebar.make_tab ~title:"Alpha" ~detail:"proj" "ses_a" ]
      "ses_a"
  in
  let lines = Tui_sidebar.render_tabs ~width:42 ~height:10 short in
  check "fitting title unfaded" (contains (List.nth lines 1) "Alpha");
  (* horizontal strip: cell 32, title width 29, last cell fades
     toward the cell background *)
  let line =
    Tui_sidebar.render_tabs_horizontal ~width:80 state
  in
  let faded_h =
    Tui_sidebar.fade_title_color theme.text_base
      theme.background_raised_base 28 29 0.
  in
  check "horizontal title last cell faded"
    (contains line (ansi_fg faded_h))

(* --- patch-diff.tsx gutter: header ends only --- *)
let () =
  let patch =
    "@@ -1,1 +1,1 @@\n"
    ^ String.concat ""
        (List.init 150 (fun i -> Printf.sprintf "+line%d\n" i))
  in
  let rendered =
    Tui_message.diff_lines ~color:false ~view:Tui_message.Unified
      ~width:40 patch
  in
  check "gutter stays one digit past declared counts"
    (contains (List.hd rendered) " 1 +line0"
    && not (contains (List.hd rendered) "   1 +line0"))

(* --- diff-viewer-image.tsx isDiffImageFile $ --- *)
let () =
  check "image trailing newline is not"
    (not (Tui_feature.is_diff_image_file "a.png\n"));
  check "image trailing crlf is not"
    (not (Tui_feature.is_diff_image_file "a.JPG\r\n"));
  check "image trailing line separator is not"
    (not (Tui_feature.is_diff_image_file "a.webp\u{2028}"));
  check "image double newline is not"
    (not (Tui_feature.is_diff_image_file "a.png\n\n"));
  check "image separator then newline is not"
    (not (Tui_feature.is_diff_image_file "a.png\u{2028}\n"))

(* --- form.tsx initial selected: first configured field --- *)
let () =
  let link_field =
    Form_present.make_field ~key:"link" ~url:"https://example.com"
      "external"
  in
  let agree =
    Form_present.make_field ~key:"agree"
      ~default:(Json.Bool false) "boolean"
  in
  let view =
    Form_present.create_view ~title:"T" ~fields:[ link_field; agree ]
  in
  check "external first keeps boolean selection"
    (view.tab = 0 && view.selected = 1);
  let hidden =
    Form_present.make_field ~key:"pick"
      ~options:[ ("a", "A", None); ("b", "B", None); ("c", "C", None) ]
      ~default:(Json.String "c")
      ~when_:
        [
          {
            Form_present.when_key = "missing";
            when_op = "eq";
            when_value = Json.String "x";
          };
        ]
      "string"
  in
  let view =
    Form_present.create_view ~title:"T" ~fields:[ hidden; agree ]
  in
  check "when-hidden first field dictates initial selection"
    (view.tab = 0 && view.selected = 2);
  let view = Form_present.create_view ~title:"T" ~fields:[ agree ] in
  check "plain boolean default selection" (view.selected = 1)

(* --- util/path-format.ts win32 semantics --- *)
let () =
  let fmt ?home ~base input =
    Tui_util.format_path ?home ~base (Some input)
  in
  check "win32 relative case-insensitive"
    (fmt ~base:"C:\\Proj" "c:\\proj\\src\\File.ts" = "src\\File.ts");
  check "win32 cross-drive stays absolute"
    (fmt ~base:"C:\\proj" "D:\\other\\file.ts" = "D:\\other\\file.ts");
  check "win32 unc root round-trips"
    (fmt ~base:"\\\\server\\share\\proj" "\\\\server\\share\\other\\file.ts"
     = "\\\\server\\share\\other\\file.ts");
  check "win32 unc relative"
    (fmt ~base:"\\\\server\\share\\proj"
       "\\\\SERVER\\SHARE\\proj\\src\\file.ts"
     = "src\\file.ts");
  check "win32 root-relative takes base drive"
    (fmt ~base:"C:\\proj" "\\src\\file.ts" = "C:\\src\\file.ts");
  check "win32 drive-relative same drive"
    (fmt ~base:"C:\\proj" "c:src\\file.ts" = "src\\file.ts");
  check "abbreviate home case-insensitive"
    (Tui_util.abbreviate_home ~home:"C:\\Users\\Me"
       "c:\\users\\me\\proj"
     = "~/proj");
  check "abbreviate home unc"
    (Tui_util.abbreviate_home ~home:"\\\\server\\share\\me"
       "\\\\SERVER\\SHARE\\me\\proj"
     = "~/proj");
  check "posix paths unchanged"
    (fmt ~base:"/tmp/Proj" "/tmp/proj/src/file.ts"
     = "/tmp/proj/src/file.ts")
