(* par337: sidebar/tabs/form/question/mini + execute rescan vs
   opencode v2.6.6 (cli-rs tui routes/session/{sidebar,form}.rs,
   tabs/model.rs, dialogs/execute.rs, mini footers/{form,mod}.rs;
   read as text only).

   Sidebar/tabs already match (par325/par329). Gaps fixed:
   - mini production form (Form_present presenter) now gates on
     mini semantics: unsupported forms (empty/unknown/when/
     pattern) only dismiss on esc, a lone textual/external field
     submits on its commit/acknowledge enter (no review tab),
     tab/right/l validates before moving forward (and wraps a
     single field to review), esc cancels even while editing a
     custom answer, external has no c-copy key, and a failed
     external open still marks ready with mini's wording.
   - execute footer: a given body renames "copy code" to its
     label ("copy prompt"), and the "✓ copied" action keeps its
     trigger, re-copying its own kind when clicked. *)

open Ocaml_opencode_lib
module L = Mini_live

let check name cond = if not cond then failwith ("par337: " ^ name)

let contains haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec go i =
    i + n <= h && (String.sub haystack i n = needle || go (i + 1))
  in
  n = 0 || go 0

let options =
  { Mini.default_options with directory = "/work"; version = "2.6.6" }

let state_with fields =
  let session = Session.create "ses_par337" in
  let state = L.create ~options session in
  {
    state with
    L.form_view =
      Some (Form_present.create_view ~title:"Q" ~fields);
  }

let render state =
  String.concat "\n" (L.render_lines ~width:80 ~height:24 state)

let step state key = L.step_key state key

let type_text state text =
  String.fold_left
    (fun state c -> fst (step state (Mini.Char (String.make 1 c))))
    state text

(* --- mini unsupported forms: reason shown, only esc dismisses --- *)
let () =
  let cases =
    [
      ([], "This form has no supported fields.");
      ( [ Form_present.make_field ~key:"a" "color" ],
        "Field type color is not supported in Mini yet." );
      ( [
          Form_present.make_field ~key:"a" ~pattern:"x" "string";
        ],
        "Pattern-constrained forms are not supported in Mini yet." );
      ( [
          Form_present.make_field ~key:"a"
            ~when_:
              [
                {
                  Form_present.when_key = "b";
                  when_op = "eq";
                  when_value = Json.String "y";
                };
              ]
            "string";
        ],
        "Conditional forms are not supported in Mini yet." );
    ]
  in
  List.iter
    (fun (fields, reason) ->
      let state = state_with fields in
      let frame = render state in
      check ("unsupported reason: " ^ reason) (contains frame reason);
      check "unsupported pending line"
        (contains frame
           "This request remains pending until you dismiss it.");
      let state, action = step state Mini.Enter in
      check "unsupported enter inert"
        (action = L.Continue && state.L.form_view <> None);
      let state, action = step state (Mini.Char "x") in
      check "unsupported typing inert"
        (action = L.Continue && state.L.form_view <> None);
      let state, action = step state Mini.Escape in
      check "unsupported esc dismisses"
        (action = L.Form_outcome Form_present.Cancelled
        && state.L.form_view = None))
    cases;
  (* Mini_service order: unknown beats conditional on one field *)
  let form : Mini_service.form =
    {
      id = "f";
      session_id = "s";
      fields =
        [
          Mini_service.form_field ~key:"a" ~conditional:true
            (Mini_service.F_unknown "color");
        ];
    }
  in
  check "unsupported order unknown first"
    (Mini_service.form_unsupported form
    = Some "Field type color is not supported in Mini yet.")

(* --- mini single textual/external submits without review --- *)
let () =
  let state =
    state_with
      [ Form_present.make_field ~key:"name" ~required:true "string" ]
  in
  check "single textual no tabs"
    (not (contains (render state) "Submit"));
  let state = type_text state "ada" in
  let state, action = step state Mini.Enter in
  check "single textual enter submits"
    (action
     = L.Form_outcome
         (Form_present.Answered [ ("name", Json.String "ada") ])
    && state.L.form_view = None);
  (* single multiselect still reviews *)
  let state =
    state_with
      [
        Form_present.make_field ~key:"m"
          ~options:[ ("a", "A", None); ("b", "B", None) ]
          "multiselect";
      ]
  in
  let state, action = step state Mini.Enter in
  check "single multiselect toggle does not submit"
    (action = L.Continue && state.L.form_view <> None);
  let state, _ = step state Mini.Tab in
  let _state, action = step state Mini.Enter in
  check "single multiselect review submits"
    (action
     = L.Form_outcome
         (Form_present.Answered
            [ ("m", Json.Array [ Json.String "a" ]) ]))

(* --- mini tab/right validates forward, back does not --- *)
let () =
  let fields =
    [
      Form_present.make_field ~key:"a" ~required:true
        ~options:[ ("x", "X", None) ] "string";
      Form_present.make_field ~key:"b" "string";
    ]
  in
  (* default answer present via pick, then tab moves *)
  let state = state_with fields in
  let state, action = step state Mini.Tab in
  check "tab blocked by required"
    (action = L.Continue
    &&
    match state.L.form_view with
    | Some view -> view.tab = 0 && view.error = "Answer required"
    | None -> false);
  let state, _ = step state Mini.Shift_tab in
  check "shift-tab back unvalidated to review"
    (match state.L.form_view with
     | Some view -> view.tab = 2
     | None -> false);
  (* single choice tab wraps to review, enter submits there *)
  let state =
    state_with
      [
        Form_present.make_field ~key:"a"
          ~default:(Json.String "x")
          ~options:[ ("x", "X", None); ("y", "Y", None) ]
          "string";
      ]
  in
  let state, _ = step state Mini.Tab in
  check "single choice tab to review"
    (match state.L.form_view with
     | Some view -> view.tab = 1
     | None -> false);
  let _state, action = step state Mini.Enter in
  check "single choice review enter submits"
    (action
     = L.Form_outcome
         (Form_present.Answered [ ("a", Json.String "x") ]))

(* --- mini esc cancels while editing custom; external no c --- *)
let () =
  let state =
    state_with
      [
        Form_present.make_field ~key:"a" ~custom:true
          ~options:[ ("x", "X", None) ] "string";
        Form_present.make_field ~key:"b" "string";
      ]
  in
  let state, _ = step state Mini.Down in
  let state, _ = step state Mini.Enter in
  check "custom editing"
    (match state.L.form_view with
     | Some view -> view.editing
     | None -> false);
  let _state, action = step state Mini.Escape in
  check "esc cancels editing form"
    (action = L.Form_outcome Form_present.Cancelled);
  let state =
    state_with
      [
        Form_present.make_field ~key:"ext" ~url:"https://example.com"
          "external";
      ]
  in
  let state, action = step state (Mini.Char "c") in
  check "external c inert in mini"
    (action = L.Continue
    &&
    match state.L.form_view with
    | Some view -> view.effect = None && view.external_ready = []
    | None -> false)

(* --- execute copied click distinction + given label --- *)
let make_tui_state () =
  let session = Session.create_new ~title:"Fix" () in
  let tui =
    Tui.create ~model:"test-model" ~provider:"test"
      ~directory:"/tmp/proj" ~color_enabled:false session
  in
  let screens =
    {
      Tui_screens.default_data with
      experiments_config = [ ("new-designs", true) ];
    }
  in
  Tui_app.create ~width:100 ~height:30 ~screens tui

let image_text state =
  Tui_notty.render_to_string ~width:(Tui_app.width state)
    ~height:(Tui_app.height state)
    (Tui_app.image_of_state state)

let click_label state label =
  let lines = String.split_on_char '\n' (image_text state) in
  let rec find y = function
    | [] -> failwith ("par337: label not found: " ^ label)
    | line :: rest ->
        if contains line label then
          let rec go i =
            if String.sub line i (String.length label) = label then i
            else go (i + 1)
          in
          (go 0, y)
        else find (y + 1) rest
  in
  let x, y = find 0 lines in
  let state, _ =
    Tui_app.step_term_event state (`Mouse (`Press `Left, (x + 1, y), []))
  in
  Tui_app.step_term_event state (`Mouse (`Release, (x + 1, y), []))

let () =
  check "copy action label"
    (Tui_screens.execute_copy_action ~label:"Prompt" ~copied:None
       Tui_screens.Execute_copy_code
     = ("copy prompt", "c"));
  check "copy action copied"
    (Tui_screens.execute_copy_action ~label:"Prompt"
       ~copied:(Some Tui_screens.Execute_copy_code)
       Tui_screens.Execute_copy_code
     = ("✓ copied", ""));
  let view : Tui_screens.execute_view =
    {
      execute_code = Some "do it";
      execute_output = Some "done";
      execute_status = "Completed";
      execute_failed = false;
      execute_completed = true;
    }
  in
  (* given (automation prompt): footer says copy prompt, click copies *)
  let state = Tui_app.open_execute (make_tui_state ()) view in
  let state = { state with Tui_app.execute_given = Some ("auto", "Prompt") } in
  check "given footer copy prompt"
    (contains (image_text state) "copy prompt c");
  let state, action = click_label state "copy prompt" in
  check "click copy prompt"
    (action
     = Tui_app.Execute_copy (Tui_screens.Execute_copy_code, "do it"));
  (* copied label re-copies its own kind, not output *)
  check "copied shown" (contains (image_text state) "✓ copied");
  let state, action = click_label state "✓ copied" in
  check "click copied re-copies code"
    (action
     = Tui_app.Execute_copy (Tui_screens.Execute_copy_code, "do it"));
  (* copy output, then copied re-copies output *)
  let state, action = click_label state "copy output" in
  check "click copy output"
    (action
     = Tui_app.Execute_copy (Tui_screens.Execute_copy_output, "done"));
  let _state, action = click_label state "✓ copied" in
  check "click copied re-copies output"
    (action
     = Tui_app.Execute_copy (Tui_screens.Execute_copy_output, "done"));
  print_endline "test_par337 ok"
