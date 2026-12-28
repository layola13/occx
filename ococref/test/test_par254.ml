(* par254: toast system + confirm/alert/generic dialog + dialog
   stack parity vs upstream v2.6.6.
   Sources (text only): packages/tui/src/ui/toast.tsx,
   ui/dialog.tsx, ui/dialog-confirm.tsx, ui/dialog-alert.tsx,
   plugin/api.tsx createDialogApi, util/locale.ts titlecase.

   Gaps fixed:
   - DialogButtons had no mouse hit-testing: hover never set the
     active button and clicking Cancel/Confirm/ok/Submit did
     nothing (mouse_step only knew option rows, footer actions,
     the esc label and the backdrop).
   - confirm/alert/show message rode the header description:
     dropped entirely without new-designs, truncated to one line
     instead of word-wrapped, adjacent to the title (no blank
     row), and inset 4 (list gutter) instead of DialogLayout's 3.
   - layout footer_y/box_height were one row too tall for
     buttons/footer-text/legacy footers (only the new-designs
     band has the extra padding row).
   - line renderer dropped the DialogHeader esc label and the
     new-designs footer band padding row.
   - plugin dialogs always laid out as new-designs; confirm
     escape chose cancel even in legacy (original: generic close
     settling undefined), button labels titlecased only the first
     letter, and alert always rendered a DialogButtons "ok"
     instead of the new-designs ok/enter footer band / legacy
     padding-3 ok.
   - app Alert ok/enter footer was not clickable under new
     designs (only the legacy padded ok label was searched).
   - text toast overlay spanned the full maxWidth with no blank
     rows around title/pending and a base-colored affordance;
     now shrink-to-content like ToastSurface/Tui_pixel, and an
     empty title renders the no-title form (<Show> falsy). *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par254: " ^ name)

let contains haystack needle =
  let n = String.length needle and h = String.length haystack in
  let rec go i =
    i + n <= h && (String.sub haystack i n = needle || go (i + 1))
  in
  needle = "" || go 0

let col_of line needle =
  let rec go i =
    if i + String.length needle > String.length line then -1
    else if String.sub line i (String.length needle) = needle then
      Tui.text_width (String.sub line 0 i)
    else go (i + 1)
  in
  go 0

let find_row lines needle =
  let rec go i = function
    | [] -> None
    | line :: rest -> if contains line needle then Some i else go (i + 1) rest
  in
  go 0 lines

let pixel_lines ~width ~height img =
  Tui_notty.render_to_string ~width ~height img |> String.split_on_char '\n'

let toast ?title ?duration_ms ?action_label variant message =
  Tui_screens.toast_make ?title ?duration_ms ?action_label ~variant message

let current_message queue =
  Option.map (fun t -> t.Tui_screens.message) queue.Tui_screens.current

let () =
  (* --- toast queue: replace / queue / pause / resume / activate --- *)
  let q =
    Tui_screens.toast_show ~now_ms:0.0 Tui_screens.toast_empty
      (toast Tui_screens.Toast_info "a")
  in
  check "default duration 5000"
    ((Option.get q.current).duration_ms = 5000);
  (* not paused, nothing queued: show replaces current *)
  let q =
    Tui_screens.toast_show ~now_ms:100.0 q
      (toast Tui_screens.Toast_success "b")
  in
  check "replace current" (current_message q = Some "b");
  check "replace pending 0" (Tui_screens.toast_pending q = 0);
  (* hover pause freezes the remaining time *)
  let q = Tui_screens.toast_pause ~now_ms:1100.0 q in
  check "pause remaining" (q.remaining_ms = 4000);
  check "paused never expires"
    (not (Tui_screens.toast_expired ~now_ms:999999.0 q));
  (* while paused, show queues instead of replacing *)
  let q =
    Tui_screens.toast_show ~now_ms:1200.0 q
      (toast ~duration_ms:5 Tui_screens.Toast_error "c")
  in
  check "paused queues" (Tui_screens.toast_pending q = 1);
  check "paused keeps current" (current_message q = Some "b");
  (* a formed queue keeps queueing even after resume *)
  let q = Tui_screens.toast_resume ~now_ms:2000.0 q in
  let q =
    Tui_screens.toast_show ~now_ms:2100.0 q
      (toast Tui_screens.Toast_warning "d")
  in
  check "queue formed queues" (Tui_screens.toast_pending q = 2);
  check "resume expiry at remaining"
    (not (Tui_screens.toast_expired ~now_ms:5999.0 q)
    && Tui_screens.toast_expired ~now_ms:6000.0 q);
  (* dismiss advances FIFO; the next toast gets its own duration *)
  let q = Tui_screens.toast_dismiss ~now_ms:6000.0 q in
  check "dismiss advances" (current_message q = Some "c");
  check "next duration" (q.remaining_ms = 5);
  let q = Tui_screens.toast_dismiss ~now_ms:6010.0 q in
  check "dismiss advances 2" (current_message q = Some "d");
  let q = Tui_screens.toast_dismiss ~now_ms:6020.0 q in
  check "dismiss empties" (q.current = None && not q.paused);
  (* activate dismisses first and reports the action; a queued
     toast stays paused (upstream toast.test.tsx) *)
  let q =
    Tui_screens.toast_show ~now_ms:0.0 Tui_screens.toast_empty
      (toast ~action_label:"Open plugins" Tui_screens.Toast_error
         "Plugin failed")
  in
  let q = Tui_screens.toast_pause ~now_ms:10.0 q in
  let q =
    Tui_screens.toast_show ~now_ms:20.0 q
      (toast ~duration_ms:5 Tui_screens.Toast_success "Copied")
  in
  let q, action, _session = Tui_screens.toast_activate ~now_ms:30.0 q in
  check "activate action" (action = Some "Open plugins");
  check "activate advances" (current_message q = Some "Copied");
  check "queued stays paused"
    (q.paused && not (Tui_screens.toast_expired ~now_ms:10000.0 q));
  let q = Tui_screens.toast_resume ~now_ms:10000.0 q in
  check "resume queued expires"
    (Tui_screens.toast_expired ~now_ms:10005.0 q);
  (* variants map to distinct feedback colors *)
  let colors =
    List.map
      (Tui_screens.toast_variant_color Tui_theme.default)
      [
        Tui_screens.Toast_info;
        Tui_screens.Toast_success;
        Tui_screens.Toast_warning;
        Tui_screens.Toast_error;
      ]
  in
  check "variant colors distinct"
    (List.length (List.sort_uniq compare colors) = 4);

  (* --- toast text overlay geometry --- *)
  let q =
    Tui_screens.toast_show ~now_ms:0.0 Tui_screens.toast_empty
      (toast Tui_screens.Toast_success "saved")
  in
  let row, col, lines =
    Option.get
      (Tui_screens.toast_overlay ~color_enabled:false ~width:80 q)
  in
  check "toast top=1" (row = 1);
  (* shrink-to-content: right=2, short message is a narrow box *)
  let content = List.nth lines 1 in
  check "toast shrink" (col > 40);
  check "toast right=2"
    (col + Tui.text_width content = 78);
  check "toast affordance x" (contains content "x");
  check "toast padding rows" (List.length lines = 3);
  (* title + action + pending: blank rows around both *)
  let q =
    Tui_screens.toast_show ~now_ms:0.0 Tui_screens.toast_empty
      (toast ~title:"Heads up" ~action_label:"open"
         Tui_screens.Toast_warning "check this")
  in
  let q = Tui_screens.toast_pause ~now_ms:0.0 q in
  let q =
    Tui_screens.toast_show ~now_ms:0.0 q
      (Tui_screens.toast_error "later")
  in
  let _, _, lines =
    Option.get
      (Tui_screens.toast_overlay ~color_enabled:false ~width:80 q)
  in
  check "toast title row" (contains (List.nth lines 1) "Heads up");
  check "toast action affordance" (contains (List.nth lines 1) "› open");
  check "toast title blank row"
    (not (contains (List.nth lines 2) "check this"));
  check "toast message row" (contains (List.nth lines 3) "check this");
  check "toast pending blank row"
    (not (contains (List.nth lines 4) "more"));
  check "toast pending row" (contains (List.nth lines 5) "+1 more");
  (* empty title is falsy: no title row, affordance on message row *)
  let q =
    Tui_screens.toast_show ~now_ms:0.0 Tui_screens.toast_empty
      (toast ~title:"" Tui_screens.Toast_info "hello")
  in
  let _, _, lines =
    Option.get
      (Tui_screens.toast_overlay ~color_enabled:false ~width:80 q)
  in
  check "empty title no title row" (List.length lines = 3);
  check "empty title message+affordance"
    (contains (List.nth lines 1) "hello"
    && contains (List.nth lines 1) "x");
  let img =
    Option.get (Tui_pixel.toast_image ~theme:Tui_theme.default ~width:80 q)
  in
  check "empty title pixel height" (Notty.I.height img = 3);

  (* --- generic confirm dialog geometry + buttons mouse --- *)
  let message =
    "This will delete the session and all of its messages forever"
  in
  let confirm ~new_designs =
    {
      (Tui_dialog.create ~color_enabled:false ~new_designs
         ~kind:Tui_dialog.Commands ~title:"Delete session"
         ~title_placeholder:"" ~description:message
         ~render_filter:false ~hide_list:true
         ~buttons:[ "Cancel"; "Confirm" ] [])
      with
      Tui_dialog.selected = 1;
    }
  in
  List.iter
    (fun new_designs ->
      let dialog = confirm ~new_designs in
      let lay = Tui_dialog.layout ~width:100 ~height:40 dialog in
      (* medium 60 centered in 100, top gap height/4 *)
      check "confirm box" (lay.box_x = 20 && lay.box_width = 60);
      check "confirm top gap" (lay.box_y = 10);
      (* message wraps at inner 54: two rows in the list area *)
      check "confirm message rows" (lay.list_height = 2);
      check "confirm header" (lay.header_height = 1);
      (* pad+header+gap+message2+blank+buttons+pad *)
      check "confirm box height" (lay.box_height = 8);
      let fy = Option.get lay.footer_y in
      check "confirm buttons row" (fy = lay.box_y + 6);
      (* line renderer: title/message/buttons at inset 3, esc right *)
      let lines =
        Tui_dialog.render_lines ~color:false ~width:100 ~height:40 dialog
      in
      let title_row = Option.get (find_row lines "Delete session") in
      check "confirm title inset"
        (col_of (List.nth lines title_row) "Delete session" = 23);
      check "confirm esc label"
        (col_of (List.nth lines title_row) "esc" = 20 + 60 - 6);
      check "confirm message blank row"
        (find_row lines "This will delete" = Some (title_row + 2));
      check "confirm message wrapped"
        (contains (List.nth lines (title_row + 3)) "forever");
      check "confirm buttons line row"
        (find_row lines "Confirm" = Some fy);
      check "confirm buttons right inset"
        (col_of (List.nth lines fy) "Confirm" + String.length "Confirm"
         + 1 = 20 + 60 - 3);
      (* pixel renderer agrees *)
      let img =
        Tui_pixel.select_image ~new_designs ~theme:Tui_theme.default
          ~width:100 ~height:40 dialog
      in
      let plines = pixel_lines ~width:100 ~height:40 img in
      check "confirm pixel title inset"
        (col_of (List.nth plines title_row) "Delete session" = 23);
      check "confirm pixel message"
        (contains (List.nth plines (title_row + 2)) "This will delete");
      check "confirm pixel buttons row"
        (find_row plines "Confirm" = Some fy);
      (* button hit-testing: hover sets active, click runs *)
      let cancel_x = col_of (List.nth lines fy) "Cancel" in
      let confirm_x = col_of (List.nth lines fy) "Confirm" in
      check "button_at cancel"
        (Tui_dialog.button_at ~width:100 ~height:40 dialog ~x:cancel_x
           ~y:fy
        = Some 0);
      check "button_at confirm"
        (Tui_dialog.button_at ~width:100 ~height:40 dialog ~x:confirm_x
           ~y:fy
        = Some 1);
      check "button_at padding cell"
        (Tui_dialog.button_at ~width:100 ~height:40 dialog
           ~x:(confirm_x - 1) ~y:fy
        = Some 1);
      check "button_at miss"
        (Tui_dialog.button_at ~width:100 ~height:40 dialog ~x:30 ~y:fy
        = None);
      let dialog', action =
        Tui_dialog.mouse_step ~width:100 ~height:40 dialog
          Tui_dialog.Mouse_move ~x:cancel_x ~y:fy
      in
      check "button hover activates"
        (dialog'.selected = 0 && action = Tui_dialog.Mouse_continue);
      let dialog', action =
        Tui_dialog.mouse_step ~width:100 ~height:40 dialog
          Tui_dialog.Mouse_up ~x:cancel_x ~y:fy
      in
      check "button click runs"
        (dialog'.selected = 0 && action = Tui_dialog.Mouse_button 0);
      (* backdrop and esc label close; inside click does not *)
      let _, action =
        Tui_dialog.mouse_step ~width:100 ~height:40 dialog
          Tui_dialog.Mouse_up ~x:2 ~y:2
      in
      check "backdrop closes" (action = Tui_dialog.Mouse_close);
      let _, action =
        Tui_dialog.mouse_step ~width:100 ~height:40 dialog
          Tui_dialog.Mouse_up ~x:(20 + 60 - 5) ~y:title_row
      in
      check "esc label closes" (action = Tui_dialog.Mouse_close);
      let _, action =
        Tui_dialog.mouse_step ~width:100 ~height:40 dialog
          Tui_dialog.Mouse_up ~x:30 ~y:(title_row + 2)
      in
      check "inside click continues" (action = Tui_dialog.Mouse_continue))
    [ true; false ];

  (* --- alert forms: new footer band vs legacy padded ok --- *)
  let alert_new =
    Tui_dialog.create ~color_enabled:false ~new_designs:true
      ~kind:Tui_dialog.Commands ~title:"Heads up" ~title_placeholder:""
      ~description:"Something happened" ~render_filter:false
      ~hide_list:true ~footer_actions:[ ("ok", "enter") ] []
  in
  let lay = Tui_dialog.layout ~width:100 ~height:40 alert_new in
  (* pad+header+gap+message+blank+bandpad+ok+bandpad *)
  check "alert new box height" (lay.box_height = 8);
  let fy = Option.get lay.footer_y in
  check "alert new footer row" (fy = lay.box_y + 6);
  let lines =
    Tui_dialog.render_lines ~color:false ~width:100 ~height:40 alert_new
  in
  check "alert new ok enter row" (find_row lines "ok enter" = Some fy);
  check "alert new footer hit"
    (Tui_dialog.footer_action_at ~width:100 ~height:40 alert_new
       ~x:(col_of (List.nth lines fy) "ok") ~y:fy
    = Some 0);
  let alert_legacy =
    Tui_dialog.create ~color_enabled:false ~new_designs:false
      ~kind:Tui_dialog.Commands ~title:"Heads up" ~title_placeholder:""
      ~description:"Something happened" ~render_filter:false
      ~hide_list:true ~buttons:[ "  ok  " ] []
  in
  let lay = Tui_dialog.layout ~width:100 ~height:40 alert_legacy in
  check "alert legacy box height" (lay.box_height = 7);
  let fy = Option.get lay.footer_y in
  let lines =
    Tui_dialog.render_lines ~color:false ~width:100 ~height:40
      alert_legacy
  in
  check "alert legacy message shown"
    (find_row lines "Something happened" <> None);
  check "alert legacy ok row" (find_row lines "ok" = Some fy);
  check "alert legacy ok padding"
    (contains (List.nth lines fy) "   ok   ");
  let _, action =
    Tui_dialog.mouse_step ~width:100 ~height:40 alert_legacy
      Tui_dialog.Mouse_up
      ~x:(col_of (List.nth lines fy) "ok")
      ~y:fy
  in
  check "alert legacy ok click" (action = Tui_dialog.Mouse_button 0);

  (* --- select footer geometry: band padding only new designs --- *)
  let select ~new_designs =
    Tui_dialog.create ~color_enabled:false ~new_designs
      ~kind:Tui_dialog.Commands ~title:"Pick" ~title_placeholder:"Search"
      ~footer_actions:[ ("select", "enter") ]
      [ Tui_dialog.make_item ~value:"a" ~title:"Alpha" () ]
  in
  let lay_new = Tui_dialog.layout ~width:100 ~height:40 (select ~new_designs:true) in
  let lay_old =
    Tui_dialog.layout ~width:100 ~height:40 (select ~new_designs:false)
  in
  check "select new footer one lower"
    (Option.get lay_new.footer_y = Option.get lay_old.footer_y + 1);
  check "select new box one taller"
    (lay_new.box_height = lay_old.box_height + 1);

  (* --- titlecase: every word boundary (locale.ts) --- *)
  check "titlecase multiword" (Tui.titlecase "delete now" = "Delete Now");
  check "titlecase defaults"
    (Tui.titlecase "cancel" = "Cancel" && Tui.titlecase "confirm" = "Confirm");

  (* --- app dialog stack: replace is single-entry, esc/enter --- *)
  let session = Session.create_new ~title:"par254" () in
  let tui =
    Tui.create ~model:"m" ~provider:"test" ~directory:"/tmp/proj"
      ~color_enabled:false session
  in
  let st = Tui_app.create ~width:100 ~height:40 tui in
  let st = Tui_app.open_dialog st Tui_app.Palette in
  check "palette open" (st.dialog <> None);
  let st = Tui_app.open_dialog st Tui_app.Models in
  check "replace keeps one dialog"
    (match st.dialog with Some (Tui_app.Models, _) -> true | _ -> false);
  let st, _ = Tui_app.step_term_event st (`Key (`Escape, [])) in
  check "escape closes replaced dialog" (st.dialog = None && st.panel = None);
  (* alert panel: enter confirms, escape just closes *)
  let st = Tui_app.open_alert st ~title:"Heads up" ~message:"Careful" in
  let st, action = Tui_app.step_term_event st (`Key (`ASCII 'M', [ `Ctrl ])) in
  check "alert enter confirms"
    (action = Tui_app.Alert_confirm && st.panel = None);
  let st = Tui_app.open_alert st ~title:"Heads up" ~message:"Careful" in
  let st, action = Tui_app.step_term_event st (`Key (`Escape, [])) in
  check "alert escape closes"
    (action = Tui_app.Continue && st.panel = None);
  (* alert ok click, both designs *)
  List.iter
    (fun (new_designs, label) ->
      let st =
        {
          st with
          Tui_app.screens =
            {
              st.screens with
              Tui_screens.experiments_config =
                [ ("new-designs", new_designs) ];
            };
        }
      in
      let st = Tui_app.open_alert st ~title:"Heads up" ~message:"Careful" in
      let lines = Tui_app.feature_panel_lines st Tui_app.Alert in
      let y =
        match find_row lines label with
        | Some y -> y
        | None ->
            List.iter print_endline lines;
            failwith ("par254: alert label not rendered " ^ label)
      in
      let x = col_of (List.nth lines y) label + 1 in
      let st, _ =
        Tui_app.step_term_event st (`Mouse (`Press `Left, (x, y), []))
      in
      let st, action =
        Tui_app.step_term_event st (`Mouse (`Release, (x, y), []))
      in
      check
        ("alert ok click " ^ label)
        (action = Tui_app.Alert_confirm && st.panel = None))
    [ (true, "ok enter"); (false, "   ok   ") ];
  print_endline "test_par254 ok"
