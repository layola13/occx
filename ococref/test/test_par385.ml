(* par385: sidebar/diff/mini/form rescan vs opencode v2.6.6
   (read as text only: tui feature-plugins/system/
   diff-viewer-image.tsx, cli-rs mini footers/{panel,menu,mod}.rs
   + prompt/menu.rs, feature-plugins/sidebar sections,
   routes/session/{sidebar,form}.tsx, util/{form,todo,session}.ts).
   Sidebar sections/footer/toggle, session form and mini form
   rescanned: already match (par349-381; sidebar session-route
   only, home no-op).

   Gaps fixed:
   - diff: isDiffImageFile's /\.(png|jpe?g|webp|gif)$/i has no
     m flag, so the JS $ matches only at the very end of input;
     par321 wrongly stripped one final line terminator, making
     "a.png\n" (a legal Unix filename) an image file. cli-rs
     viewer.rs ends_with agrees with the TS original.
   - mini panel: paint rows ignored the layout limit a short
     terminal shrinks (footers/panel.rs: fixed panels take
     layout.limit rows, non-fixed Selection::rows(len,
     layout.limit)), so an 8-row terminal got a 12-row panel
     footer; and key step/page/reveal used the full panel limit
     instead of layout(height).limit, so PageDown jumped 9 in a
     5-row window and the selection could sit below it. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par385: " ^ name)

let contains hay needle =
  let lh = String.length hay and ln = String.length needle in
  let rec go i =
    i + ln <= lh && (String.sub hay i ln = needle || go (i + 1))
  in
  go 0

(* --- diff isDiffImageFile $ (diff-viewer-image.tsx) --- *)

let () =
  let image = Tui_feature.is_diff_image_file in
  check "image plain" (image "assets/preview.PNG");
  check "image jpeg" (image "x.jpeg" && image "x.JPG");
  check "image trailing newline is not" (not (image "a.png\n"));
  check "image trailing crlf is not" (not (image "a.JPG\r\n"));
  check "image trailing cr is not" (not (image "a.gif\r"));
  check "image trailing line separator is not"
    (not (image "a.webp\u{2028}"));
  check "image trailing paragraph separator is not"
    (not (image "a.png\u{2029}"));
  check "image ext then path is not" (not (image "image.png/file"))

(* --- mini panel rows vs layout limit (footers/panel.rs) --- *)

let entries =
  List.init 20 (fun i ->
      Mini_service.panel_entry
        ~display:("item" ^ string_of_int i)
        ~value:"" ~action:"" ())

let panel_lines ~height ~selected ~offset =
  Mini_service.panel_lines ~width:60 ~height ~mono:false
    ~title:"Select agent" ~count_visible:true ~query:"" ~count:20
    ~total:20 ~placeholder:"Search" ~hint:None ~grouped:false
    ~empty:"none" ~selected ~offset ~limit:10 ~rows:10 entries
  |> fun (lines, _, _) -> List.map snd lines

let () =
  (* height 8: layout compact, limit 5, frame 2 -> 7 rows total,
     not header/search + the full 10 menu rows *)
  let lines = panel_lines ~height:8 ~selected:0 ~offset:0 in
  check "short panel row count" (List.length lines = 7);
  let text = String.concat "\n" lines in
  check "short panel shows first window"
    (contains text "item0" && contains text "item4"
    && not (contains text "item5"));
  (* tall terminal unchanged: frame 6 + 10 rows *)
  let lines = panel_lines ~height:24 ~selected:0 ~offset:0 in
  check "tall panel row count" (List.length lines = 16);
  (* a selection stepped against the full limit stays visible
     in the shrunken window (offset 0, selected 7, rows 5) *)
  let lines = panel_lines ~height:8 ~selected:7 ~offset:0 in
  let text = String.concat "\n" lines in
  check "short panel reveals selection" (contains text "item7")

(* --- mini panel keys vs layout limit (footers/panel.rs key) --- *)

let () =
  let session = Session.create "ses_par385" in
  let state = Mini_live.create session in
  let state, _ = Mini_live.step_key state Mini.Ctrl_p in
  check "palette open" (state.Mini_live.panel <> None);
  let selected state =
    match state.Mini_live.panel with
    | Some panel -> panel.Mini_live.panel_menu.Mini_service.selected
    | None -> -1
  in
  (* height 8 -> layout limit 5 -> page step 4, not 9 *)
  let state, _ =
    Mini_live.step_key ~height:8 state Mini.Page_down
  in
  check "short panel pagedown step" (selected state = 4);
  let state, _ =
    Mini_live.step_key ~height:8 state Mini.Page_down
  in
  check "short panel pagedown step again" (selected state = 8);
  let state, _ = Mini_live.step_key ~height:8 state Mini.Page_up in
  check "short panel pageup step" (selected state = 4);
  (* tall terminal keeps the full-limit page step *)
  let state = Mini_live.create session in
  let state, _ = Mini_live.step_key state Mini.Ctrl_p in
  let state, _ =
    Mini_live.step_key ~height:24 state Mini.Page_down
  in
  check "tall panel pagedown step" (selected state = 9)
