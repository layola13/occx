open Ocaml_opencode_lib

(* par238 question/permission dialog scan vs original 2.6.6
   (routes/session/form.tsx + util/form.ts, permission.tsx +
   util/permission.ts):
   - form: left/h right/l field navigation, type-to-edit and
     paste-to-custom, live custom answers (esc keeps them),
     multiselect custom replace/toggle-off, empty/trimmed
     commits, invalid number tab vs shift-tab, ctrl+c clear /
     ctrl+d dismiss, empty multiselect omitted, review errors
   - permission: no tab cycling in the main prompt, reject
     message untrimmed, ctrl+d cancels the reject stage, lsp
     position, edit metadata.diff fallback, formatPath titles *)

let check name cond = if not cond then failwith ("test_par238: " ^ name)

let field ?(custom = true) ?(type_ = "string") ?(required = false)
    ?default key options : Form_present.field =
  {
    key;
    title = Some key;
    description = Some ("Question " ^ key);
    type_;
    required;
    custom;
    default;
    options;
  }

let step view key = Form_present.step_view view key
let chars view text =
  List.fold_left
    (fun view c -> fst (step view (Form_present.Char_key (String.make 1 c))))
    view
    (List.init (String.length text) (String.get text))

let answer view key = Form_present.answer_of view key

let () =
  let color =
    field "color" [ ("red", "Red", None); ("blue", "Blue", None) ]
  in
  let size = field "size" [ ("s", "S", None); ("l", "L", None) ] in

  (* left/h right/l move between fields, wrapping through review *)
  let view = Form_present.create_view ~title:"Q" ~fields:[ color; size ] in
  let view, _ = step view Form_present.Right_key in
  check "right next field" (view.tab = 1);
  let view, _ = step view (Form_present.Char_key "l") in
  check "l to review" (view.tab = 2 && Form_present.confirm view);
  let view, _ = step view (Form_present.Char_key "l") in
  check "l wraps to first" (view.tab = 0);
  let view, _ = step view Form_present.Left_key in
  check "left wraps to review" (view.tab = 2);
  let view, _ = step view (Form_present.Char_key "h") in
  check "h previous field" (view.tab = 1);

  (* single field: navigation stays, never reaches review *)
  let view = Form_present.create_view ~title:"Q" ~fields:[ color ] in
  let view, outcome = step view Form_present.Tab_key in
  check "single tab stays" (view.tab = 0 && outcome = None);
  let view, _ = step view Form_present.Right_key in
  check "single right stays" (view.tab = 0);

  (* typing on the custom row starts the edit live; esc keeps it *)
  let view = Form_present.create_view ~title:"Q" ~fields:[ color; size ] in
  let view, _ = step view Form_present.Down_key in
  let view, _ = step view Form_present.Down_key in
  check "custom row selected" (view.selected = 2);
  let view = chars view "pink" in
  check "type-to-edit" (view.editing && view.text = "pink");
  check "custom answer live"
    (answer view "color" = Some (Json.String "pink"));
  let view, outcome = step view Form_present.Escape_key in
  check "esc closes edit only" (not view.editing && outcome = None);
  check "esc keeps typed answer"
    (answer view "color" = Some (Json.String "pink"));
  (* up leaves the edit to the row above *)
  let view, _ = step view Form_present.Enter_key in
  check "enter reopens edit" view.editing;
  let view, _ = step view Form_present.Up_key in
  check "up leaves edit" (not view.editing && view.selected = 1);
  let view, _ = step view Form_present.Down_key in
  check "custom text survives" (view.text = "pink");

  (* paste jumps to the custom row from anywhere *)
  let view = Form_present.create_view ~title:"Q" ~fields:[ color; size ] in
  let view, _ = step view (Form_present.Char_key "teal") in
  check "paste to custom"
    (view.editing && view.selected = 2 && view.text = "teal"
    && answer view "color" = Some (Json.String "teal"));

  (* empty custom commit does not submit a single question *)
  let view = Form_present.create_view ~title:"Q" ~fields:[ color ] in
  let view, _ = step view (Form_present.Char_key "3") in
  check "digit opens custom edit" view.editing;
  let view, outcome = step view Form_present.Enter_key in
  check "empty custom no submit" (outcome = None && not view.editing);
  check "empty custom no answer" (answer view "color" = None);
  (* trimmed commit submits the trimmed value *)
  let view, _ = step view Form_present.Enter_key in
  let view = chars view "  mint  " in
  let _, outcome = step view Form_present.Enter_key in
  check "trimmed custom submits"
    (outcome = Some (Form_present.Answered [ ("color", Json.String "mint") ]));

  (* multiselect: custom replace, toggle-off, empty omitted *)
  let multi =
    field ~type_:"multiselect" "tags"
      [ ("a", "A", None); ("b", "B", None) ]
  in
  let view = Form_present.create_view ~title:"Q" ~fields:[ multi ] in
  let view, _ = step view Form_present.Space_key in
  check "space toggles row"
    (answer view "tags" = Some (Json.Array [ Json.String "a" ]));
  let view, _ = step view Form_present.Down_key in
  let view, _ = step view Form_present.Down_key in
  let view = chars view "custom1" in
  check "multi custom live"
    (answer view "tags"
    = Some (Json.Array [ Json.String "a"; Json.String "custom1" ]));
  let view, _ = step view Form_present.Enter_key in
  check "multi enter done stays" (not view.editing && view.tab = 0);
  (* re-edit and change the custom value: replaced, not added *)
  let view, _ = step view Form_present.Enter_key in
  check "picked custom enter toggles off"
    (answer view "tags" = Some (Json.Array [ Json.String "a" ]));
  let view, _ = step view Form_present.Space_key in
  check "space on custom row opens edit" view.editing;
  let view, _ = step view Form_present.Enter_key in
  check "recommit custom re-adds"
    (answer view "tags"
    = Some (Json.Array [ Json.String "a"; Json.String "custom1" ]));
  (* untoggle everything: answer omitted, not [] *)
  let view, _ = step view Form_present.Up_key in
  let view, _ = step view Form_present.Up_key in
  let view, _ = step view Form_present.Space_key in
  check "row untoggled"
    (answer view "tags" = Some (Json.Array [ Json.String "custom1" ]));
  let view, _ = step view Form_present.Down_key in
  let view, _ = step view Form_present.Down_key in
  let view, _ = step view Form_present.Space_key in
  check "empty multi omitted" (answer view "tags" = None);
  check "answered_count excludes empty" (Form_present.answered_count view = 0);

  (* unknown multiselect values grow rows (defaults) *)
  let view = Form_present.create_view ~title:"Q" ~fields:[ multi ] in
  let view =
    { view with answers = [ ("tags", Json.Array [ Json.String "zzz" ]) ] }
  in
  check "unknown value row"
    (List.length (Form_present.rows_of view multi) = 3);

  (* textual: empty optional advances with no answer; required errors *)
  let name = field ~custom:false "name" [] in
  let view = Form_present.create_view ~title:"Q" ~fields:[ name; color ] in
  let view, _ = step view Form_present.Enter_key in
  check "empty textual advances" (view.tab = 1);
  check "empty textual no answer" (answer view "name" = None);
  let req = field ~custom:false ~required:true "name" [] in
  let view = Form_present.create_view ~title:"Q" ~fields:[ req; color ] in
  let view, _ = step view Form_present.Enter_key in
  check "required textual errors"
    (view.tab = 0 && view.error = "Answer required");

  (* invalid number: tab stays with error, shift-tab still leaves *)
  let count = field ~custom:false ~type_:"integer" "count" [] in
  let view =
    Form_present.create_view ~title:"Q" ~fields:[ color; count; size ]
  in
  let view, _ = step view Form_present.Right_key in
  let view = chars view "1.5" in
  let view, _ = step view Form_present.Tab_key in
  check "invalid integer tab stays"
    (view.tab = 1 && view.error = "Expected an integer");
  let view, _ = step view Form_present.Shift_tab_key in
  check "invalid integer shift-tab leaves" (view.tab = 0);

  (* ctrl+c clears the edit first, then closes/cancels *)
  let view = Form_present.create_view ~title:"Q" ~fields:[ name; color ] in
  let view = chars view "abc" in
  let view, outcome = step view Form_present.Ctrl_c_key in
  check "ctrl+c clears textual" (view.text = "" && outcome = None);
  let _, outcome = step view Form_present.Ctrl_c_key in
  check "ctrl+c empty textual cancels"
    (outcome = Some Form_present.Cancelled);
  let view = Form_present.create_view ~title:"Q" ~fields:[ color; size ] in
  let _, outcome = step view Form_present.Ctrl_d_key in
  check "ctrl+d dismisses" (outcome = Some Form_present.Cancelled);
  let view, _ = step view (Form_present.Char_key "3") in
  let view = chars view "pink" in
  let view, outcome = step view Form_present.Ctrl_c_key in
  check "ctrl+c clears custom answer"
    (outcome = None && view.text = "" && answer view "color" = None);
  let view, outcome = step view Form_present.Ctrl_c_key in
  check "ctrl+c empty edit closes" (outcome = None && not view.editing);

  (* review display: validation error replaces the value *)
  let view = Form_present.create_view ~title:"Q" ~fields:[ req ] in
  check "review required error"
    (Form_present.display_value view req = "Answer required");
  let view = Form_present.create_view ~title:"Q" ~fields:[ name ] in
  check "review not answered"
    (Form_present.display_value view name = "(not answered)");

  (* mouse tab switch commits textual input *)
  let view = Form_present.create_view ~title:"Q" ~fields:[ name; color ] in
  let view = chars view "bob" in
  let view = Form_present.select_tab view 1 in
  check "mouse tab commits"
    (view.tab = 1 && answer view "name" = Some (Json.String "bob"));

  (* --- permission --- *)
  let request action ?save ?metadata ?metadata_json ?tool_input resources =
    Permission.make_request ~session_id:"ses_1" ~action ~resources ?save
      ?metadata ?metadata_json ?tool_input ()
  in
  (* lsp position in title and lines *)
  let _, title, lines =
    Tui_live.permission_presentation
      (request "lsp" []
         ~tool_input:
           (Message.Object
              [
                ("operation", Message.String "hover");
                ("path", Message.String "/tmp/a.ml");
                ("line", Message.Int 3);
                ("character", Message.Int 7);
              ]))
  in
  check "lsp title position" (title = "LSP hover /tmp/a.ml:3:7");
  check "lsp position line" (List.mem "Position: 3:7" lines);
  (* formatPath relative to the session directory *)
  let _, title, lines =
    Tui_live.permission_presentation ~base:"/home/u/proj"
      ~home:"/home/u"
      (request "read" [ "/home/u/proj/src/a.ml" ]
         ~tool_input:
           (Message.Object
              [ ("path", Message.String "/home/u/proj/src/a.ml") ]))
  in
  check "read title relative" (title = "Read src/a.ml");
  check "read path relative" (lines = [ "Path: src/a.ml" ]);
  let _, title, _ =
    Tui_live.permission_presentation ~base:"/home/u/proj"
      ~home:"/home/u"
      (request "edit" [ "/home/u/other/a.ml" ]
         ~tool_input:
           (Message.Object
              [ ("path", Message.String "/home/u/other/a.ml") ]))
  in
  check "edit title home abbrev" (title = "Edit ~/other/a.ml");
  (* external directory root prefix keeps its slash *)
  let _, title, _ =
    Tui_live.permission_presentation (request "external_directory" [ "/*" ])
  in
  check "external root" (title = "Access external directory /");
  (* edit diff: metadata.diff fallback *)
  check "metadata diff fallback"
    (Tui_live.permission_edit_diff
       (request "edit" [ "/tmp/a.ml" ]
          ~metadata:[ ("diff", "@@ -1 +1 @@") ])
    = Some "@@ -1 +1 @@");

  (* main permission prompt: tab does not cycle options *)
  let session = Session.create_new () in
  let tui = Tui.create ~color_enabled:false session in
  let live =
    Tui_live.request_permission (Tui_live.create tui)
      (request "shell" ~save:[ "ls" ] [ "ls" ]
         ~tool_input:
           (Message.Object [ ("command", Message.String "ls") ]))
  in
  let live', action = Tui_live.step_permission live (`Key (`Tab, [])) in
  check "permission tab no-op"
    (action = Tui_live.Continue
    &&
    match live'.permission with
    | Some pending -> pending.footer.selected = Mini_service.Once
    | None -> false);

  (* child session reject stage: message untrimmed, ctrl+d cancels *)
  let child = Session.create_new ~parentID:"ses_parent" () in
  let tui = Tui.create ~color_enabled:false child in
  let live =
    Tui_live.request_permission (Tui_live.create tui)
      (request "shell" [ "ls" ]
         ~tool_input:
           (Message.Object [ ("command", Message.String "ls") ]))
  in
  let live, _ = Tui_live.step_permission live (`Key (`Escape, [])) in
  check "child esc opens reject stage"
    (match live.permission with
     | Some pending -> pending.footer.stage = Mini_service.Reject_stage
     | None -> false);
  let live = Tui_live.permission_paste live "  do it differently  " in
  let live', action =
    Tui_live.step_permission live (`Key (`ASCII 'd', [ `Ctrl ]))
  in
  check "ctrl+d cancels reject stage with text"
    (action = Tui_live.Continue
    &&
    match live'.permission with
    | Some pending -> pending.footer.stage = Mini_service.Permission
    | None -> false);
  let _, action =
    let live =
      Tui_live.request_permission (Tui_live.create tui)
        (request "shell" [ "ls" ]
           ~tool_input:
             (Message.Object [ ("command", Message.String "ls") ]))
    in
    let live, _ = Tui_live.step_permission live (`Key (`Escape, [])) in
    let live = Tui_live.permission_paste live "  spaced  " in
    Tui_live.step_permission live (`Key (`ASCII 'M', [ `Ctrl ]))
  in
  (match action with
   | Tui_live.Permission_reply reply ->
       check "reject decision" (reply.decision = Permission.Reject);
       check "reject message untrimmed" (reply.message = Some "  spaced  ")
   | _ -> check "reject reply" false);

  print_endline "test_par238 ok"
