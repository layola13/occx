(* par433: sidebar/diff/mini/form rescan vs opencode v2.6.6
   (read as text only: cli-rs frame/layout.rs clamp_tabs_width,
   ui/diff.rs split_added, ui/form.rs rows/initial_values,
   routes/session/form.rs placeholder; sidebar context/limit/
   mcp/todo/footer, diffs tree/help/sources/base_branch/
   file_menu and mini footers/form rescanned without a further
   change. Sidebar handle drag already resizes in-session
   (36..72, collapse below 18); its width is still not persisted
   across restarts, and mini submitting still needs the async
   reply plumbing).

   Gaps fixed:
   - clamp_tabs_width leaves the session its preferred 64
     columns, not its minimum 44: a 42 rail in 100 columns
     clamps to 36, not 42.
   - split_added: the first "@@ -0,0 +1," line decides. A
     malformed count ("+1,x @@", "+1,2  @@", a missing closing
     @@) yields None even when a later header splits cleanly;
     ococ skipped it and split on the later header. The count
     parses as a Rust usize, so a leading '+' is accepted.
   - form rows: only boolean/multiselect/string-with-options
     carry choice rows; a number/external/unknown field (or a
     string without options) carrying options showed rows.
   - session form placeholder: a present-but-empty placeholder
     stays empty; it does not fall through to the format or
     "Type your answer" (the TS falsy rule par317 followed).
   - mini form_create: an unknown field's default seeds no
     initial answer (initial_values gives external and unknown
     none; par429 fixed the session view, mini still seeded). *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par433: " ^ name)

(* --- clamp_tabs_width (frame/layout.rs) --- *)

let () =
  let clamp = Tui_sidebar.clamp_tabs_width in
  check "rail leaves preferred 64" (clamp 42 100 = 36);
  check "rail exact fit" (clamp 42 106 = 42);
  check "rail one short" (clamp 42 105 = 41);
  check "rail max 72" (clamp 100 200 = 72);
  check "rail compact floor 5" (clamp 1 200 = 5);
  check "rail floor beats room" (clamp 42 60 = 5);
  check "rail saved inside bounds kept" (clamp 30 120 = 30);
  (* the sidebar clamp already used the preferred width *)
  check "sidebar clamp unchanged"
    (Tui_sidebar.clamp_sidebar_width 42 100 = 36)

(* --- split_added first regex match decides (util/diff.ts;
   supersedes this line's cli-rs ui/diff.rs reading, par452) --- *)

let () =
  let split = Tui_util.split_added_patch in
  let later = "@@ -0,0 +1,1 @@\n+x\n" in
  check "malformed count skipped for later"
    (match split ("@@ -0,0 +1,x @@\n" ^ later) 10 with
     | Some [ chunk ] -> chunk.Tui_util.rows = 1
     | _ -> false);
  check "empty count skipped for later"
    (split ("@@ -0,0 +1, @@\n" ^ later) 10 <> None);
  check "double space count skipped for later"
    (split ("@@ -0,0 +1,2  @@\n+x\n+y\n" ^ later) 10 <> None);
  check "missing closing skipped for later"
    (split ("@@ -0,0 +1,2\n+x\n+y\n" ^ later) 10 <> None);
  check "trailing junk count skipped for later"
    (split ("@@ -0,0 +1,1x @@\n" ^ later) 10 <> None);
  (* the TS regex count is \d+ only: a leading '+' never matches *)
  check "plus count does not split"
    (split "@@ -0,0 +1,+2 @@\n+x\n+y\n" 10 = None);
  check "plus alone skipped for later"
    (split ("@@ -0,0 +1,+ @@\n" ^ later) 10 <> None);
  (* the clean header still splits, prefix kept *)
  check "clean still splits"
    (match split "diff --git a/f b/f\n@@ -0,0 +1,2 @@\n+x\n+y\n" 1 with
     | Some chunks -> List.length chunks = 2
     | None -> false);
  check "header on final line never splits"
    (split "diff --git a/f b/f\n@@ -0,0 +1,1 @@" 10 = None)

(* --- form rows only for choice kinds (ui/form.rs rows) --- *)

let () =
  let options = [ ("a", "A", None); ("b", "B", None) ] in
  let rows_of type_ =
    Form_present.rows
      (Form_present.make_field ~key:"k" ~options ~has_options:true type_)
    |> List.length
  in
  check "string options rows" (rows_of "string" = 2);
  check "multiselect rows" (rows_of "multiselect" = 2);
  check "boolean rows" (rows_of "boolean" = 2);
  check "number options no rows" (rows_of "number" = 0);
  check "integer options no rows" (rows_of "integer" = 0);
  check "external options no rows" (rows_of "external" = 0);
  check "unknown options no rows" (rows_of "color" = 0);
  let bare =
    Form_present.make_field ~key:"k" ~options ~has_options:false "string"
  in
  check "string without options no rows" (Form_present.rows bare = []);
  (* selected_for on a number field no longer lands on a row *)
  let field =
    Form_present.make_field ~key:"n" ~options ~has_options:true
      ~default:(Json.String "b") "number"
  in
  let view = Form_present.create_view ~title:"T" ~fields:[ field ] in
  check "number selected stays 0" (Form_present.selected_for view field = 0)

(* --- empty placeholder stays empty (routes/session/form.rs) --- *)

let () =
  let email =
    Form_present.make_field ~key:"e" ~format:"email" ~placeholder:""
      "string"
  in
  check "empty placeholder over format"
    (Form_present.placeholder email = "");
  let plain =
    Form_present.make_field ~key:"p" ~placeholder:"" "string"
  in
  check "empty placeholder over default"
    (Form_present.placeholder plain = "");
  let no_placeholder =
    Form_present.make_field ~key:"e" ~format:"email" "string"
  in
  check "absent placeholder uses format"
    (Form_present.placeholder no_placeholder = "name@example.com");
  let given =
    Form_present.make_field ~key:"g" ~placeholder:"e.g. hi" "string"
  in
  check "placeholder kept" (Form_present.placeholder given = "e.g. hi")

(* --- mini unknown default seeds nothing (ui/form.rs) --- *)

let () =
  let field key type_ default =
    Mini_service.form_field ~key ?default type_
  in
  let form =
    {
      Mini_service.id = "frm_1";
      session_id = "ses_1";
      fields =
        [
          field "u" (Mini_service.F_unknown "color")
            (Some (Mini_service.Str "red"));
          field "e" Mini_service.F_external
            (Some (Mini_service.Bool true));
          field "s" Mini_service.F_string
            (Some (Mini_service.Str "preset"));
        ];
    }
  in
  let state = Mini_service.form_create form in
  check "mini unknown default unseeded"
    (List.assoc_opt "u" state.Mini_service.answers = None);
  check "mini external default unseeded"
    (List.assoc_opt "e" state.Mini_service.answers = None);
  check "mini string default seeded"
    (List.assoc_opt "s" state.Mini_service.answers
    = Some (Mini_service.Str "preset"))

let () = print_endline "test_par433 ok"
