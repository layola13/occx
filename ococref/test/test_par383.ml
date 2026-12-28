(* par383: dialogs/palette/connect/model rescan vs opencode
   v2.6.6 (cli-rs ui/select.rs, ui/form.rs,
   dialogs/integration/form.rs, read as text only; palette and
   model picker rescanned against par371/375/379).

   Gaps fixed:
   - Select current marker: ui/select.rs option_line marks every
     copy of the current value in the first copy's category, not
     only the first copy (index_of == index_in(category) never
     names the row itself); copies in another category (the
     provider group under Favorites/Recent) stay unmarked.
   - Connect form order: dialogs/integration/form.rs Run::next
     walks fields in order against the answers so far, so a field
     whose `when` names a later field is skipped for good (it
     does not resurrect when the later answer lands), a hidden
     field before its `when` source contributes no default, a
     hidden field can activate a later field, and duplicate keys
     are each asked with the last value winning at the first
     position.
   - Connect string-choice (string + custom): Choice::select
     submits an option or Skip through validate, Choice::back
     clears the error, and rows answer mouse Up only -- a release
     while editing submits an option/Skip, the custom row does
     not submit, the header esc backs out, and a backdrop release
     cancels the form.
   - Connect multiselect: ui/form.rs toggle_multiselect removes
     the first occurrence only, so a duplicated default stays
     checked after one toggle. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par383: " ^ name)

let count_occurrences needle lines =
  let n = String.length needle in
  List.fold_left
    (fun total line ->
      let m = String.length line in
      let rec go i acc =
        if i + n > m then acc
        else if String.sub line i n = needle then go (i + n) (acc + 1)
        else go (i + 1) acc
      in
      total + go 0 0)
    0 lines

(* --- select current marker: duplicates in the first category --- *)

let () =
  let item ?category value title =
    Tui_dialog.make_item ?category ~value ~title ()
  in
  let dialog =
    Tui_dialog.create ~kind:Tui_dialog.Model ~title:"Models"
      ~title_placeholder:"Search" ~current:"m1"
      [
        item ~category:"Favorites" "m1" "Model One fav";
        item ~category:"Favorites" "m1" "Model One again";
        item ~category:"Provider" "m1" "Model One provider";
        item ~category:"Provider" "m2" "Model Two";
      ]
  in
  let lines =
    Tui_dialog.render_lines ~color:false ~width:80 ~height:40 dialog
  in
  check "both same-category copies marked, other category not"
    (count_occurrences "▪" lines = 2)

(* --- connect form scaffolding --- *)

let session = Session.create_new ~title:"t" ()

let tui =
  Tui.create ~model:"m" ~provider:"p" ~directory:"/tmp" ~color_enabled:false
    session

let state = Tui_app.create ~width:80 ~height:40 tui

let form_of ?(selected = 0) ?(multi = []) ?(editing = false) ?(text = "")
    ?error fields : Tui_app.connect_form =
  {
    cf_integration = "anthropic";
    cf_method = "browser";
    cf_title = "Sign in";
    cf_fields = fields;
    cf_answers = [];
    cf_done = [];
    cf_selected = selected;
    cf_editing = editing;
    cf_text = text;
    cf_cursor = String.length text;
    cf_error = error;
    cf_opened = false;
    cf_opening = false;
    cf_multi = multi;
    cf_filter = "";
    cf_scroll = None;
  }

let step_form form key =
  let state =
    { state with Tui_app.connect_view = Some (Tui_app.Connect_form form) }
  in
  let state, action = Tui_app.step_connect_form state form key in
  (state, action)

let form_after form key =
  let state, _ = step_form form key in
  match state.Tui_app.connect_view with
  | Some (Tui_app.Connect_form form) -> form
  | _ -> failwith "par383: expected connect form"

(* Open an OAuth method carrying [fields] on a state whose
   integration list knows the method, then answer each asked
   field by selecting the option at the given index. *)
let run_form fields picks =
  let method_ =
    Auth_login.OAuth_method
      { id = "browser"; label = "Sign in"; form = Some fields }
  in
  let integration =
    Connect.integration ~id:"anthropic" ~name:"Anthropic"
      ~methods:[ method_ ] ~connections:[] ()
  in
  let state = Tui_app.set_integrations state [ integration ] in
  let choice : Connect.choice = { integration; method_ } in
  let state, action = Tui_app.open_connect_method state choice in
  let rec go state action = function
    | [] -> (state, action)
    | pick :: rest -> (
        match state.Tui_app.connect_view with
        | Some (Tui_app.Connect_form form) ->
            let form = { form with cf_selected = pick } in
            let state =
              {
                state with
                Tui_app.connect_view = Some (Tui_app.Connect_form form);
              }
            in
            let state, action =
              Tui_app.step_connect_form state form Tui_dialog.Enter
            in
            go state action rest
        | _ -> (state, action))
  in
  go state action picks

let answers_of action =
  match action with
  | Tui_app.Connect_form_answer (_, _, answers) -> answers
  | _ -> failwith "par383: expected form answer"

let string_options key values =
  Auth_login.form_field ~required:true ~title:key
    ~options:(List.map (fun value -> (value, value)) values)
    ~key "string"

(* --- form order: `when` naming a later field never resurrects --- *)

let () =
  let early =
    {
      (string_options "early" [ "yes"; "no" ]) with
      when_ = [ ("late", "eq", Json.String "x") ];
    }
  in
  let late = string_options "late" [ "x"; "y" ] in
  let _state, action = run_form [ early; late ] [ 0 ] in
  check "later-when field skipped for good"
    (answers_of action = [ ("late", Json.String "x") ]);
  (* hidden before its `when` source contributes no default *)
  let hidden =
    Auth_login.form_field ~hidden:true ~default:(Json.String "srv")
      ~when_:[ ("late", "eq", Json.String "x") ]
      ~key:"server" "string"
  in
  let _state, action = run_form [ hidden; late ] [ 0 ] in
  check "hidden before when source inserts nothing"
    (answers_of action = [ ("late", Json.String "x") ]);
  (* hidden default activates a later field *)
  let hidden =
    Auth_login.form_field ~hidden:true ~default:(Json.String "x")
      ~key:"mode" "string"
  in
  let gated =
    {
      (string_options "gated" [ "yes"; "no" ]) with
      when_ = [ ("mode", "eq", Json.String "x") ];
    }
  in
  let _state, action = run_form [ hidden; gated ] [ 0 ] in
  check "hidden default activates later field"
    (answers_of action
    = [ ("mode", Json.String "x"); ("gated", Json.String "yes") ]);
  (* duplicate keys: both asked, last value at first position *)
  let first = string_options "dup" [ "a"; "b" ] in
  let other = string_options "other" [ "o" ] in
  let second = string_options "dup" [ "c"; "d" ] in
  let _state, action = run_form [ first; other; second ] [ 0; 0; 1 ] in
  check "duplicate keys asked twice, last wins first position"
    (answers_of action
    = [ ("dup", Json.String "d"); ("other", Json.String "o") ])

(* --- string-choice: option/Skip validate, back clears error --- *)

let choice_field =
  Auth_login.form_field ~title:"Deployment" ~custom:true ~min_length:3
    ~options:[ ("ab", "Short"); ("abcd", "Long enough") ]
    ~key:"deployment" "string"

let () =
  let form = form_after (form_of [ choice_field ]) Tui_dialog.Enter in
  check "invalid listed option stays with error"
    (form.cf_error <> None && form.cf_selected = 0);
  let state, _ =
    step_form (form_of ~selected:1 [ choice_field ]) Tui_dialog.Enter
  in
  check "valid listed option leaves the field"
    (match state.Tui_app.connect_view with
     | Some (Tui_app.Connect_form _) -> false
     | _ -> true);
  (* required empty option value is an answer-required error *)
  let field =
    Auth_login.form_field ~required:true ~title:"Deployment" ~custom:true
      ~options:[ ("", "Empty"); ("abcd", "Long enough") ]
      ~key:"deployment" "string"
  in
  let form = form_after (form_of [ field ]) Tui_dialog.Enter in
  check "required empty option stays with error" (form.cf_error <> None);
  (* esc back from editing clears the error *)
  let form =
    form_after
      (form_of ~editing:true ~text:"ab" ~error:"too short" [ choice_field ])
      Tui_dialog.Escape
  in
  check "back from editing clears error"
    ((not form.cf_editing) && form.cf_error = None)

(* --- string-choice mouse: Up only --- *)

let mouse_form form kind ~x ~y =
  let state =
    { state with Tui_app.connect_view = Some (Tui_app.Connect_form form) }
  in
  Tui_app.step_connect_mouse state (Tui_app.Connect_form form) kind ~x ~y

let () =
  let form = form_of ~selected:2 [ choice_field ] in
  (* step_connect_mouse geometry at 80x40: box_y = ceil(40/4),
     first option row at box_y + 3, custom after the last option *)
  let short_y = 13 in
  let custom_y = 16 in
  (* press does not move the selection *)
  let state, _ = mouse_form form (`Press `Left) ~x:40 ~y:short_y in
  check "press leaves selection"
    (match state.Tui_app.connect_view with
     | Some (Tui_app.Connect_form form) -> form.cf_selected = 2
     | _ -> false);
  (* release on an invalid option while editing submits it
     through validate and stays with the error *)
  let form = form_of ~selected:2 ~editing:true ~text:"typed" [ choice_field ] in
  let state, _ = mouse_form form `Release ~x:40 ~y:short_y in
  check "release while editing submits option through validate"
    (match state.Tui_app.connect_view with
     | Some (Tui_app.Connect_form form) ->
         (not form.cf_editing) && form.cf_error <> None
         && form.cf_selected = 0
     | _ -> false);
  (* release on the custom row while editing does not submit *)
  let state, _ = mouse_form form `Release ~x:40 ~y:custom_y in
  check "release on custom row while editing keeps editing"
    (match state.Tui_app.connect_view with
     | Some (Tui_app.Connect_form form) ->
         form.cf_editing && form.cf_text = "typed"
     | _ -> false);
  (* backdrop release while editing cancels the whole form *)
  let state, _ = mouse_form form `Release ~x:0 ~y:0 in
  check "backdrop release while editing cancels"
    (state.Tui_app.connect_view = None)

(* --- multiselect toggle removes the first duplicate only --- *)

let () =
  let field =
    Auth_login.form_field ~title:"Tags"
      ~options:[ ("a", "Alpha"); ("b", "Beta") ]
      ~key:"tags" "multiselect"
  in
  let form =
    form_after (form_of ~multi:[ "a"; "a" ] [ field ]) Tui_dialog.Enter
  in
  check "toggle removes one duplicate" (form.cf_multi = [ "a" ])

let () = print_endline "par383 ok"
