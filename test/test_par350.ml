(* par350: composer/home/session narrow geometry parity vs
   opencode v2.6.6 (component/prompt/index.tsx paddingLeft/
   paddingRight + textarea, routes/session/index.tsx column
   padding, routes/session/find-view.tsx FindBar padding,
   feature-plugins/home/footer.tsx View padding; read as text
   only).

   The narrow (<44) padding threshold reads the terminal width
   (dimensions().width), not the content/prompt width left
   after tabs/sidebar, and the textarea inner width subtracts
   paddingRight as well as paddingLeft and the left border.
   The home footer pads below as well as above from height 16,
   so its version row is second-to-last, not last. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par350: " ^ name)

let contains text needle =
  let n = String.length needle and m = String.length text in
  let rec go i = i + n <= m && (String.sub text i n = needle || go (i + 1)) in
  n = 0 || go 0

let trim_end s =
  let rec go i =
    if i > 0 && s.[i - 1] = ' ' then go (i - 1) else String.sub s 0 i
  in
  go (String.length s)

let () =
  (* narrow pad keys off terminal width *)
  check "pad narrow terminal" (Tui_app.narrow_pad 43 = 1);
  check "pad wide terminal" (Tui_app.narrow_pad 44 = 2);
  (* textarea inner: border + both paddings *)
  check "inner wide" (Tui_app.input_width_of ~terminal_width:80 80 = 75);
  check "inner narrow terminal"
    (Tui_app.input_width_of ~terminal_width:43 80 = 77);
  check "inner small box wide terminal"
    (Tui_app.input_width_of ~terminal_width:120 40 = 35);
  (* Tui.prompt_lines wraps at the inner width: 76 chars wrap in
     an 80 box on a wide terminal, fit on a narrow one *)
  let session = Session.create_new () in
  let tui =
    Tui.create ~agent:"build" ~model:"zzmodel" ~provider:"p0"
      ~directory:"/tmp/proj" ~color_enabled:false session
  in
  let tui = { tui with Tui.input = String.make 76 'x' } in
  let wide = Tui.prompt_lines ~color:false ~terminal_width:80 ~width:80 tui in
  let narrow =
    Tui.prompt_lines ~color:false ~terminal_width:43 ~width:80 tui
  in
  check "wide wraps" (List.length wide = List.length narrow + 1);
  check "wide first row keeps right padding"
    (contains (List.nth wide 1) (String.make 75 'x')
    && not (contains (List.nth wide 1) (String.make 76 'x')));
  check "narrow fits one row"
    (contains (List.nth narrow 1) (String.make 76 'x'));
  (* home footer: paddingBottom row under the version row *)
  let session = Session.create_new () in
  let tui =
    Tui.create ~agent:"build" ~model:"zzmodel" ~provider:"p0"
      ~directory:"/tmp/proj" ~color_enabled:false session
  in
  let state = Tui_app.create ~width:120 ~height:36 tui in
  check "home route" (Tui_app.is_home state);
  let lines =
    Tui_app.render_lines ~color:false ~width:120 ~height:36 state
  in
  check "home line count" (List.length lines = 36);
  let last = List.nth lines 35 in
  let prev = List.nth lines 34 in
  check "home footer bottom padding blank" (trim_end last = "");
  check "home version above bottom padding" (contains prev "2.6.6");
  (* height 14-15: no vertical padding, version is last *)
  let state = Tui_app.create ~width:120 ~height:15 tui in
  let lines =
    Tui_app.render_lines ~color:false ~width:120 ~height:15 state
  in
  check "home short line count" (List.length lines = 15);
  check "home short version last" (contains (List.nth lines 14) "2.6.6");
  print_endline "par350 ok"
