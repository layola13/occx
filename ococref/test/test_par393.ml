(* par393: sidebar/diff/mini/form rescan vs opencode v2.6.6
   (read as text only: cli-rs tui plugins/diffs/tree.rs,
   plugins/sidebar_footer.rs, mini footers/{form,mod}.rs,
   ui/form.rs, routes/session/form.rs; tui
   feature-plugins/sidebar/footer.tsx, mini/form.shared.ts).
   Sidebar toggle stays session-route only (home no-op).

   Gaps fixed:
   - mini form rows are the configured options only: the session
     form grows extra rows for multiselect answers outside the
     options, mini never shows or selects them (paint, move
     cycle, digit pick, compact select hint). Moving/picking
     clears the error, the custom row always opens the edit (a
     picked custom value is not toggled off), a pick answers
     without validating (tab-forward/submit validates,
     label-prefixed), space/typing/paste pick nothing, and
     up/down/j/k on the review step over no rows instead of
     scrolling it. An empty optional multiselect result is
     stored as [] (pick and custom commit), and a committed
     multiselect custom answer advances to the next field.
   - diff tree row status: tree.rs looks the file up first, so
     an out-of-range row shows no status; the reviewed check
     only replaces a real file's M/A/D/?.
   - sidebar onboarding hits: the dismiss is the ✕ cell alone
     and the connect row is the card body box; clicks on the
     surrounding card/sidebar padding hit neither. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par393: " ^ name)

let contains haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec go i =
    if i + n > h then false
    else if String.sub haystack i n = needle then true
    else go (i + 1)
  in
  n = 0 || go 0

let index_of haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec go i =
    if i + n > h then -1
    else if String.sub haystack i n = needle then i
    else go (i + 1)
  in
  go 0

let row_of lines needle =
  let rec go i = function
    | [] -> -1
    | line :: rest -> if contains line needle then i else go (i + 1) rest
  in
  go 0 lines

(* --- diff tree row status (diffs/tree.rs pane) --- *)

let () =
  let file status : Tui_feature.diff_file =
    { file = "src/a.ml"; patch = ""; additions = 1; deletions = 1; status }
  in
  let row index : Tui_feature.tree_row =
    {
      row_id = 0;
      row_depth = 0;
      row_kind = `File;
      row_name = "a.ml";
      row_file_index = index;
    }
  in
  check "out of range reviewed has no status"
    (Tui_feature.tree_row_status [ file "modified" ] (row (Some 3))
       ~reviewed:true
    = "");
  check "out of range unreviewed has no status"
    (Tui_feature.tree_row_status [] (row (Some 0)) ~reviewed:false = "");
  check "directory row has no status"
    (Tui_feature.tree_row_status [ file "added" ] (row None) ~reviewed:true
    = "");
  check "reviewed real file checks"
    (Tui_feature.tree_row_status [ file "modified" ] (row (Some 0))
       ~reviewed:true
    = "✓");
  check "unknown status question"
    (Tui_feature.tree_row_status [ file "renamed" ] (row (Some 0))
       ~reviewed:false
    = "?")

(* --- mini form configured rows (mini footers/form.rs) --- *)

let multi_field ?default () =
  Form_present.make_field ~key:"m" ~title:"Tags" ~custom:true ?default
    ~options:[ ("a", "A", None); ("b", "B", None) ]
    "multiselect"

let mini_state fields =
  let session = Session.create "ses_par393" in
  let state = Mini_live.create session in
  {
    state with
    Mini_live.form_view =
      Some (Form_present.create_view ~title:"Tags" ~fields);
  }

let view_of state =
  match state.Mini_live.form_view with
  | Some view -> view
  | None -> failwith "par393: form closed"

let with_view state view = { state with Mini_live.form_view = Some view }

let () =
  (* an answer outside the options grows no mini row *)
  let state =
    mini_state
      [
        multi_field
          ~default:(Json.Array [ Json.String "a"; Json.String "mine" ])
          ();
      ]
  in
  let lines =
    Mini_live.form_view_lines ~width:80 ~height:24 ~mono:false (view_of state)
  in
  check "mini rows configured only"
    (row_of lines "1. [x] A" >= 0
    && row_of lines "2. [ ] B" >= 0
    && row_of lines "3. Type your own answer" >= 0
    && row_of lines "mine" < 0
    && row_of lines "4." < 0);
  (* move cycles configured + custom, clearing the error *)
  let state = with_view state { (view_of state) with error = "stale" } in
  let state, _ = Mini_live.step_form_view state Mini.Down in
  check "mini down clears error"
    ((view_of state).selected = 1 && (view_of state).error = "");
  let state, _ = Mini_live.step_form_view state Mini.Down in
  check "mini down to custom" ((view_of state).selected = 2);
  let state, _ = Mini_live.step_form_view state Mini.Down in
  check "mini down wraps past custom, no extra row"
    ((view_of state).selected = 0);
  let state, _ = Mini_live.step_form_view state (Mini.Char "k") in
  check "mini k wraps to custom" ((view_of state).selected = 2);
  (* digit past configured + custom picks nothing; digit 3 edits *)
  let state = with_view state { (view_of state) with selected = 0 } in
  let state, _ = Mini_live.step_form_view state (Mini.Char "4") in
  check "mini digit past rows is a no-op"
    ((view_of state).selected = 0 && not (view_of state).editing);
  let state, _ = Mini_live.step_form_view state (Mini.Char "3") in
  check "mini digit custom edits"
    ((view_of state).selected = 2 && (view_of state).editing)

let () =
  (* the custom row always opens the edit, even when picked *)
  let state = mini_state [ multi_field () ] in
  let view = view_of state in
  let field = Option.get (Form_present.current_field view) in
  let view =
    Form_present.update_custom { view with selected = 2 } field "mine"
  in
  let state = with_view state { view with editing = false } in
  let state, _ = Mini_live.step_form_view state Mini.Enter in
  let view = view_of state in
  check "mini custom row reopens edit"
    (view.editing
    && Form_present.answer_of view "m"
       = Some (Json.Array [ Json.String "mine" ]));
  (* space, typing and paste pick nothing on a choice field *)
  let state = mini_state [ multi_field () ] in
  let state, _ = Mini_live.step_form_view state (Mini.Char " ") in
  check "mini space picks nothing"
    (Form_present.answer_of (view_of state) "m" = None
    && (view_of state).selected = 0);
  let state =
    with_view state { (view_of state) with selected = 2 }
  in
  let state, _ = Mini_live.step_form_view state (Mini.Char "x") in
  check "mini typing on custom row does not edit"
    (not (view_of state).editing
    && Form_present.answer_of (view_of state) "m" = None);
  let state, _ = Mini_live.step_form_view state (Mini.Paste "zz") in
  check "mini paste on choice field is a no-op"
    (not (view_of state).editing
    && Form_present.answer_of (view_of state) "m" = None);
  (* up/down/j/k on the review step over no rows *)
  let bool_field =
    Form_present.make_field ~key:"ok" ~title:"OK" "boolean"
  in
  let state = mini_state [ multi_field (); bool_field ] in
  let state = with_view state { (view_of state) with tab = 2 } in
  let state, _ = Mini_live.step_form_view state Mini.Down in
  let state, _ = Mini_live.step_form_view state (Mini.Char "j") in
  check "mini review does not scroll on j/down"
    ((view_of state).tab = 2 && (view_of state).review_scroll = 0)

let () =
  (* a pick answers without validating; submit validates with
     the field label prefixed *)
  let field =
    Form_present.make_field ~key:"name" ~title:"Name" ~required:true
      ~min_length:3 ~options:[ ("a", "A", None) ] "string"
  in
  let state = mini_state [ field ] in
  let state, action = Mini_live.step_form_view state Mini.Enter in
  let view = view_of state in
  check "mini invalid pick stays with label error"
    (action = Mini_live.Continue
    && Form_present.answer_of view "name" = Some (Json.String "a")
    && view.error = "Name: Must be at least 3 characters");
  (* a valid lone pick submits at once *)
  let field =
    Form_present.make_field ~key:"name" ~title:"Name" ~required:true
      ~options:[ ("abc", "ABC", None) ] "string"
  in
  let state = mini_state [ field ] in
  let state, action = Mini_live.step_form_view state Mini.Enter in
  check "mini valid lone pick submits"
    (state.Mini_live.form_view = None
    && action
       = Mini_live.Form_outcome
           (Form_present.Answered [ ("name", Json.String "abc") ]));
  (* toggling off the last optional selection stores [] *)
  let state =
    mini_state
      [ multi_field ~default:(Json.Array [ Json.String "a" ]) () ]
  in
  let state, _ = Mini_live.step_form_view state Mini.Enter in
  check "mini toggle off stores empty array"
    (Form_present.answer_of (view_of state) "m" = Some (Json.Array []))

let () =
  (* a committed multiselect custom answer advances, and an
     empty optional result is stored as [] *)
  let bool_field =
    Form_present.make_field ~key:"ok" ~title:"OK" "boolean"
  in
  let edit state text =
    let view = view_of state in
    let field = Option.get (Form_present.current_field view) in
    let view =
      Form_present.update_custom
        { view with editing = true; selected = 2 }
        field text
    in
    with_view state view
  in
  let state = edit (mini_state [ multi_field (); bool_field ]) "mine" in
  let state, _ = Mini_live.step_form_view state Mini.Enter in
  check "mini multi commit advances"
    ((view_of state).tab = 1
    && Form_present.answer_of (view_of state) "m"
       = Some (Json.Array [ Json.String "mine" ]));
  let state = edit (mini_state [ multi_field (); bool_field ]) "mine" in
  let state = edit state "" in
  let state, _ = Mini_live.step_form_view state Mini.Enter in
  check "mini multi empty commit advances with []"
    ((view_of state).tab = 1
    && Form_present.answer_of (view_of state) "m" = Some (Json.Array []))

(* --- sidebar onboarding hit areas (sidebar/footer.tsx) --- *)

let () =
  let card_state () =
    let session = Session.create_new () in
    Session.add_user session "earlier";
    let tui =
      Tui.create ~model:"big-pickle" ~provider:"opencode"
        ~directory:"/tmp/proj" ~color_enabled:false session
    in
    let tabs =
      Tui_sidebar.create_tabs ~color_enabled:false
        [
          Tui_sidebar.make_tab ~title:"Stored" "ses_stored";
          Tui_sidebar.make_tab ~title:"Current" (Session.id session);
        ]
        (Session.id session)
    in
    let state = Tui_app.create ~width:200 ~height:50 ~tabs tui in
    {
      state with
      Tui_app.sidebar =
        { state.Tui_app.sidebar with Tui_sidebar.onboarding = true };
    }
  in
  let click state (x, y) =
    let state, _ =
      Tui_app.step_term_event state (`Mouse (`Press `Left, (x, y), []))
    in
    Tui_app.step_term_event state (`Mouse (`Release, (x, y), []))
  in
  let x_of lines row needle =
    Tui.text_width
      (String.sub (List.nth lines row) 0
         (index_of (List.nth lines row) needle))
  in
  let state = card_state () in
  let lines = Tui_app.render_lines ~color:false ~width:200 ~height:50 state in
  let title_row = row_of lines "Getting started" in
  let connect_row = row_of lines "Connect provider" in
  check "onboarding card renders" (title_row > 0 && connect_row > 0);
  let dismiss_x = x_of lines title_row "✕" in
  let connect_x = x_of lines connect_row "Connect provider" in
  (* padding right of the ✕ does not dismiss *)
  let state, action = click state (dismiss_x + 2, title_row) in
  check "onboarding padding click does not dismiss"
    (action <> Tui_app.Onboarding_dismiss
    && state.Tui_app.sidebar.Tui_sidebar.onboarding);
  (* the ✕ cell itself dismisses *)
  let state, action = click (card_state ()) (dismiss_x, title_row) in
  check "onboarding x dismisses"
    (action = Tui_app.Onboarding_dismiss
    && not state.Tui_app.sidebar.Tui_sidebar.onboarding);
  (* card padding left of the connect row does not connect *)
  let state, _ = click (card_state ()) (connect_x - 3, connect_row) in
  check "onboarding connect padding does not connect"
    (state.Tui_app.dialog = None && state.Tui_app.connect_view = None);
  (* the connect row body connects *)
  let state, _ = click (card_state ()) (connect_x + 2, connect_row) in
  check "onboarding connect row connects"
    (state.Tui_app.dialog <> None || state.Tui_app.connect_view <> None)

let () = print_endline "par393 ok"
