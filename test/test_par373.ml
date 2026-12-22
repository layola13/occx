(* par373: sidebar/diff/mini/form rescan vs opencode v2.6.6
   (tui routes/session/form.tsx + cli-rs routes/session/form.rs
   external body, feature-plugins/sidebar/footer.tsx onboarding
   gate, mini footer.form.tsx + cli-rs mini footers/form.rs
   error rows; read as text only). The diff viewer/tree/sources,
   sidebar sections/tabs and form validate/commit paths
   rescanned: already match (par349/par357/par361/par365/par369).

   Gaps fixed:
   - form: the external body is a gap=1 column, so a blank row
     sits between title, description, URL and the state line.
   - sidebar: scrollbar geometry and hit-testing mirror the
     render: the footer mounts only while its plugin is
     enabled, and the getting-started card gate reads the
     terminal height, not the body rows under the tab strip.
   - mini form: a long error shows wrapped in the content and
     truncated on the hint row (compact: its own error row);
     it is not content-only. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par373: " ^ name)

let contains hay needle =
  let lh = String.length hay and ln = String.length needle in
  let rec go i =
    i + ln <= lh && (String.sub hay i ln = needle || go (i + 1))
  in
  go 0

let trim line =
  let line = String.trim line in
  (* drop the form's left border cell *)
  if String.length line >= 3 && String.sub line 0 3 = "\u{2503}" then
    String.trim (String.sub line 3 (String.length line - 3))
  else line

(* --- session form external gap (form.tsx / form.rs) --- *)

let () =
  let session = Session.create_new ~title:"Root" () in
  let tui = Tui.create ~color_enabled:false session in
  let state = Tui_app.create ~width:80 ~height:24 tui in
  let field =
    Form_present.make_field ~key:"link" ~title:"Link title"
      ~description:"Link description" ~url:"https://example.com/go"
      "external"
  in
  let view = Form_present.create_view ~title:"Ask" ~fields:[ field ] in
  let lines =
    Tui_app.form_lines ~color:false ~height:24 ~width:60 state view
    |> List.map trim
  in
  let rec adjacent_blank = function
    | a :: "" :: b :: _ when a = "Link title" && b = "Link description" ->
        true
    | _ :: rest -> adjacent_blank rest
    | [] -> false
  in
  check "external title/description gap" (adjacent_blank lines);
  let rec url_gap = function
    | a :: "" :: b :: _
      when a = "https://example.com/go"
           && contains b "Open or copy the URL" ->
        true
    | _ :: rest -> url_gap rest
    | [] -> false
  in
  check "external url/state gap" (url_gap lines);
  (* no title/description: URL and state still gap-separated *)
  let bare =
    Form_present.make_field ~key:"link" ~url:"https://example.com/go"
      "external"
  in
  let view = Form_present.create_view ~title:"Ask" ~fields:[ bare ] in
  let lines =
    Tui_app.form_lines ~color:false ~height:24 ~width:60 state view
    |> List.map trim
  in
  check "external bare url/state gap" (url_gap lines)

(* --- sidebar geometry/hit footer gate (sidebar/footer.tsx) --- *)

let () =
  let todos =
    List.init 40 (fun i ->
        {
          Tui_sidebar.content = "todo " ^ string_of_int i;
          status = Tui_sidebar.Pending;
        })
  in
  let sidebar =
    Tui_sidebar.create_sidebar ~title:"T" ~tokens:1 ~todos
      ~onboarding:true ~directory:"/tmp" ~color_enabled:false ()
  in
  let body_height geometry =
    match geometry with
    | Some (_, body_height, _, _, _, _) -> body_height
    | None -> failwith "par373: sidebar geometry missing"
  in
  (* terminal 22 shows the card even though the body under the
     tab strip is 21 rows; without the terminal height the
     gate reads 21 and hides it, widening the scroll body *)
  let with_card =
    body_height
      (Tui_sidebar.scrollbar_geometry ~terminal_height:22 ~width:42
         ~height:21 sidebar)
  in
  let without_card =
    body_height
      (Tui_sidebar.scrollbar_geometry ~width:42 ~height:21 sidebar)
  in
  check "geometry card gate terminal height" (with_card < without_card);
  (* a disabled footer plugin mounts neither card nor directory *)
  let disabled =
    { sidebar with disabled_sections = [ "opencode.sidebar.footer" ] }
  in
  let disabled_body =
    body_height
      (Tui_sidebar.scrollbar_geometry ~terminal_height:22 ~width:42
         ~height:21 disabled)
  in
  check "geometry disabled footer" (disabled_body > without_card);
  check "hit location enabled"
    (Tui_sidebar.sidebar_hit ~terminal_height:22 ~width:42 ~height:21
       sidebar ~x:2 ~y:19
     = Tui_sidebar.Hit_location);
  check "hit location disabled footer"
    (Tui_sidebar.sidebar_hit ~terminal_height:22 ~width:42 ~height:21
       disabled ~x:2 ~y:19
     = Tui_sidebar.Hit_none)

(* --- mini form long error rows (footer.form.tsx) --- *)

let () =
  let field =
    Form_present.make_field ~key:"a" ~title:"A"
      ~options:[ ("x", "X", None) ] "string"
  in
  let view = Form_present.create_view ~title:"Ask" ~fields:[ field ] in
  let error = String.make 100 'e' in
  let view = { view with error } in
  let count_error_lines lines =
    List.length (List.filter (fun line -> contains line "eeee") lines)
  in
  let lines =
    Mini_live.form_view_lines ~width:80 ~height:24 ~mono:false view
  in
  check "mini long error content + hint row" (count_error_lines lines = 2);
  check "mini long error hint label"
    (List.exists
       (fun line -> contains line "enter" && contains line "eeee")
       lines);
  let lines =
    Mini_live.form_view_lines ~width:40 ~height:24 ~mono:false view
  in
  check "mini compact long error content + error row"
    (count_error_lines lines = 2);
  (* a short error stays hint-row only, no content copy *)
  let view = { view with error = "short error" } in
  let lines =
    Mini_live.form_view_lines ~width:80 ~height:24 ~mono:false view
  in
  check "mini short error once"
    (List.length
       (List.filter (fun line -> contains line "short error") lines)
     = 1)

let () = print_endline "test_par373 ok"
