(* par347: dialogs/palette/select/connect rescan vs opencode
   v2.6.6 (packages/tui/src/ui/dialog-select.tsx +
   component/command-palette.tsx + component/dialog-integration.tsx,
   cli-rs ui/{select,palette}.rs + dialogs/integration/{mod,form}.rs,
   read as text only).

   Gaps fixed:
   - DialogSelect flat() is the grouped flatten of the fuzzy
     results: a non-flat filtered list regroups scored rows by
     category, so selected/render/section indexes address that
     order (the replica indexed raw score order while rendering
     grouped rows, highlighting one row and submitting another).
   - Details under a row cut to min(dialogWidth, terminal)-12,
     not panel width (terminal-2 capped) - 12: two more cells
     on a terminal narrower than the dialog.
   - Palette rows require an id and a reachable (enabled,
     layer-enabled, target-active) command.
   - Connect form selects are DialogSelects: page/home/end
     navigate (page wraps to the opposite end), disabled rows
     (multiselect maxItems / invalid Continue, external
     "I finished" before opening) are absent from stepping as
     they are from rendering, multiselect filter titles carry
     the [x]/[ ] checkbox, each multiselect/external round
     rebuilds the select (fresh filter, first row), a string
     field's default is current (marker + filter-clear
     reselect) while ctrl+c clearing without a current only
     clamps the index, and StringChoiceField (string+custom)
     has no search input: typing/page keys do nothing. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par347: " ^ name)

let values items = List.map (fun (i : Tui_dialog.item) -> i.value) items

(* --- grouped filtered order --- *)
let () =
  let item value title category =
    Tui_dialog.make_item ~value ~title ~category ()
  in
  let options =
    [ item "a1" "cat" "A"; item "b1" "cats" "B"; item "a2" "catty" "A" ]
  in
  let dialog =
    {
      (Tui_dialog.create ~kind:Tui_dialog.Commands ~title:"T"
         ~title_placeholder:"Search" options)
      with
      Tui_dialog.filter = "cat";
    }
  in
  check "non-flat filter regroups by category"
    (values (Tui_dialog.visible_options dialog) = [ "a1"; "a2"; "b1" ]);
  (* entries (render order) and selected_option agree per index *)
  let entry_values =
    Tui_dialog.entries dialog
    |> List.filter_map (function
         | Tui_dialog.Option_row (index, item) -> Some (index, item.value)
         | _ -> None)
  in
  check "entry indexes are grouped order"
    (entry_values = [ (0, "a1"); (1, "a2"); (2, "b1") ]);
  List.iter
    (fun selected ->
      let dialog = { dialog with Tui_dialog.selected } in
      check "selected matches rendered row"
        (match Tui_dialog.selected_option dialog with
         | Some item -> List.assoc selected entry_values = item.value
         | None -> false))
    [ 0; 1; 2 ];
  (* section jump lands on B's first row in grouped order *)
  let sectioned = { dialog with Tui_dialog.section_navigation = true } in
  let moved = Tui_dialog.move_section sectioned 1 in
  check "move_section grouped index" (moved.selected = 2);
  (* flat keeps raw score order *)
  let flat =
    {
      (Tui_dialog.create ~kind:Tui_dialog.Commands ~title:"T"
         ~title_placeholder:"Search" ~flat:true options)
      with
      Tui_dialog.filter = "cat";
    }
  in
  check "flat filter keeps score order"
    (values (Tui_dialog.visible_options flat) = [ "a1"; "b1"; "a2" ])

(* --- details width on a narrow terminal --- *)
let () =
  let dialog =
    Tui_dialog.create ~kind:Tui_dialog.Commands ~title:"T"
      ~title_placeholder:"Search" ~color_enabled:false
      [
        Tui_dialog.make_item ~value:"a" ~title:"Alpha"
          ~details:[ String.make 50 'd' ] ();
      ]
  in
  check "details width narrow" (Tui_dialog.details_width ~width:50 dialog = 38);
  check "details width at dialog width"
    (Tui_dialog.details_width ~width:61 dialog = 48);
  check "details width wide" (Tui_dialog.details_width ~width:80 dialog = 48);
  let rendered = Tui_dialog.render ~width:50 ~height:40 dialog in
  let expected = Tui_dialog.truncate_middle_chars 38 (String.make 50 'd') in
  let rec contains i =
    i + String.length expected <= String.length rendered
    && (String.sub rendered i (String.length expected) = expected
       || contains (i + 1))
  in
  check "rendered detail cut to 38" (contains 0)

(* --- palette reachable commands --- *)
let () =
  let cmd ?enabled ?layer_enabled ?layer_target_active id =
    Tui_dialog.make_command ?enabled ?layer_enabled ?layer_target_active
      ~id ~title:id ~group:"System" ()
  in
  let palette =
    Tui_dialog.command_palette
      ~commands:
        [
          cmd "ok.one";
          cmd "";
          cmd ~enabled:false "off.command";
          cmd ~layer_enabled:false "off.layer";
          cmd ~layer_target_active:false "off.target";
          cmd "ok.two";
        ]
      ()
  in
  check "palette drops empty/disabled commands"
    (values (Tui_dialog.visible_options palette) = [ "ok.one"; "ok.two" ])

(* --- connect form selects --- *)
let session = Session.create_new ~title:"t" ()

let tui =
  Tui.create ~model:"m" ~provider:"p" ~directory:"/tmp"
    ~color_enabled:false session

let state = Tui_app.create ~width:80 ~height:40 tui

let form_of ?(selected = 0) ?(filter = "") ?(multi = []) ?(opened = false)
    field : Tui_app.connect_form =
  {
    cf_integration = "anthropic";
    cf_method = "browser";
    cf_title = "Sign in";
    cf_fields = [ field ];
    cf_answers = [];
    cf_done = [];
    cf_selected = selected;
    cf_editing = false;
    cf_text = "";
    cf_cursor = 0;
    cf_error = None;
    cf_opened = opened;
    cf_opening = false;
    cf_multi = multi;
    cf_filter = filter;
    cf_scroll = None;
  }

let form_state form =
  { state with Tui_app.connect_view = Some (Tui_app.Connect_form form) }

let step_form form key =
  let state, _ = Tui_app.step_connect_form (form_state form) form key in
  match state.Tui_app.connect_view with
  | Some (Tui_app.Connect_form form) -> form
  | _ -> failwith "par347: expected connect form"

let string_field ?(custom = false) ?default () =
  Auth_login.form_field ~required:true ~title:"Deployment" ~custom ?default
    ~options:
      (List.init 15 (fun i ->
           (Printf.sprintf "v%02d" i, Printf.sprintf "Value %02d" i)))
    ~key:"deployment" "string"

let () =
  let field = string_field () in
  let form = form_of field in
  check "form page down" ((step_form form Tui_dialog.Page_down).cf_selected = 10);
  check "form page down wraps to top"
    ((step_form (form_of ~selected:10 field) Tui_dialog.Page_down).cf_selected
    = 0);
  check "form page up wraps to end"
    ((step_form form Tui_dialog.Page_up).cf_selected = 14);
  check "form end" ((step_form form Tui_dialog.End).cf_selected = 14);
  check "form home"
    ((step_form (form_of ~selected:7 field) Tui_dialog.Home).cf_selected = 0);
  (* string default is current; clearing the filter reselects it *)
  let field = string_field ~default:(Json.String "v12") () in
  (match Tui_app.connect_form_dialog state (form_of field) field with
   | Some dialog -> check "string default current" (dialog.current = Some "v12")
   | None -> failwith "par347: expected form dialog");
  let form = step_form (form_of ~filter:"value" field) Tui_dialog.Backspace in
  check "backspace still filtering selects first"
    (form.cf_filter = "valu" && form.cf_selected = 0);
  let form = step_form (form_of ~filter:"v" field) Tui_dialog.Backspace in
  check "clearing filter reselects default"
    (form.cf_filter = "" && form.cf_selected = 12);
  let form =
    step_form (form_of ~selected:1 ~filter:"value" field) Tui_dialog.Ctrl_c
  in
  check "ctrl+c clear reselects default"
    (form.cf_filter = "" && form.cf_selected = 12);
  (* boolean has no current: ctrl+c clear only clamps *)
  let field =
    Auth_login.form_field ~required:true ~title:"Sure" ~key:"sure" "boolean"
  in
  let form =
    step_form (form_of ~selected:1 ~filter:"n" field) Tui_dialog.Ctrl_c
  in
  check "boolean ctrl+c clear clamps"
    (form.cf_filter = "" && form.cf_selected = 1);
  (* StringChoiceField: no search input, no page keys *)
  let field = string_field ~custom:true () in
  let form = step_form (form_of ~selected:3 field) (Tui_dialog.Char "v") in
  check "custom choice typing does not filter"
    (form.cf_filter = "" && form.cf_selected = 3);
  let form = step_form (form_of ~selected:3 field) Tui_dialog.Page_down in
  check "custom choice page key inert" (form.cf_selected = 3);
  let form = step_form (form_of ~selected:3 field) Tui_dialog.Backspace in
  check "custom choice backspace inert"
    (form.cf_filter = "" && form.cf_selected = 3)

let () =
  let field =
    Auth_login.form_field ~required:true ~title:"Tags" ~max_items:1
      ~options:[ ("a", "Alpha"); ("b", "Beta"); ("c", "Gamma") ]
      ~key:"tags" "multiselect"
  in
  (* a checked at maxItems: b/c disabled and absent, Continue shows *)
  let form = form_of ~multi:[ "a" ] field in
  (match Tui_app.connect_form_dialog state form field with
   | Some dialog ->
       check "multiselect disabled rows absent"
         (values (Tui_dialog.visible_options dialog)
         = [ "a"; "\000continue" ])
   | None -> failwith "par347: expected form dialog");
  check "multiselect down skips disabled"
    ((step_form form Tui_dialog.Down).cf_selected = 1);
  check "multiselect down wraps over visible"
    ((step_form (form_of ~selected:1 ~multi:[ "a" ] field) Tui_dialog.Down)
       .cf_selected
    = 0);
  check "multiselect end is Continue"
    ((step_form form Tui_dialog.End).cf_selected = 1);
  (* filter titles carry the checkbox *)
  let form =
    step_form (step_form form (Tui_dialog.Char "[")) (Tui_dialog.Char "x")
  in
  check "multiselect filter kept" (form.cf_filter = "[x");
  (match Tui_app.connect_form_dialog state form field with
   | Some dialog ->
       check "checkbox filter matches checked only"
         (values (Tui_dialog.visible_options dialog) = [ "a" ])
   | None -> failwith "par347: expected form dialog");
  (* toggling rebuilds the select: fresh filter, first row *)
  let form = step_form form Tui_dialog.Enter in
  check "multiselect toggle resets select"
    (form.cf_multi = [] && form.cf_filter = "" && form.cf_selected = 0);
  (* invalid now: Continue disabled and absent *)
  (match Tui_app.connect_form_dialog state form field with
   | Some dialog ->
       check "invalid Continue absent"
         (values (Tui_dialog.visible_options dialog) = [ "a"; "b"; "c" ])
   | None -> failwith "par347: expected form dialog")

let () =
  let field =
    Auth_login.form_field ~title:"Link" ~url:"http://127.0.0.1/"
      ~key:"link" "external"
  in
  let form = form_of field in
  check "external down wraps over visible"
    ((step_form form Tui_dialog.Down).cf_selected = 0);
  check "external end before opened"
    ((step_form form Tui_dialog.End).cf_selected = 0);
  let form = form_of ~opened:true field in
  check "external down after opened"
    ((step_form form Tui_dialog.Down).cf_selected = 1);
  (* opening rebuilds the select *)
  let form = form_of ~selected:1 ~filter:"open" field in
  let state = Tui_app.set_connect_external_opened (form_state form) true in
  match state.Tui_app.connect_view with
  | Some (Tui_app.Connect_form form) ->
      check "external open resets select"
        (form.cf_opened && form.cf_filter = "" && form.cf_selected = 0)
  | _ -> failwith "par347: expected connect form"
