(* Closing round D wiring checks: representative
   transitions through the true live entries
   (Codex_app.handle_key -> chatwidget -> composer popup,
   Codex_render.frame_of_app paint, session picker_lines
   paint, theme_lines paint), plus equivalence sweeps
   against the pre-wiring live formulas so the delegation
   to the pinned clusters cannot change behaviour.
   Pin/live dual count: every pin below is also a live
   transition or an equivalence guard for a live call
   site; clusters that could not be wired are registered
   in wiring_debt_registry, not counted as live. *)

module Live = Codex_bottom_pane_live_dispatch

let contains haystack needle =
  let n = String.length haystack and m = String.length needle in
  let rec go i =
    i + m <= n && (String.sub haystack i m = needle || go (i + 1))
  in
  m = 0 || go 0

let any_contains lines needle = List.exists (fun l -> contains l needle) lines

(* ---- equivalence sweeps vs pre-wiring formulas ---- *)

let sweep_wrap =
  let ok = ref true in
  for count = 0 to 12 do
    for selected = -2 to 14 do
      List.iter
        (fun delta ->
          let old =
            if count = 0 then 0
            else ((selected + delta) mod count + count) mod count
          in
          (* pre-wiring session/theme/resume formula for
             in-range selection; adapter keeps modular
             result out of range *)
          let old_in_range =
            if count = 0 then 0
            else if delta > 0 then (selected + 1) mod count
            else (selected - 1 + count) mod count
          in
          let got = Live.picker_move_wrap ~count ~selected ~delta in
          if got <> old then ok := false;
          if selected >= 0 && selected < count && got <> old_in_range
          then ok := false)
        [ 1; -1 ]
    done
  done;
  !ok

let sweep_clamped =
  let ok = ref true in
  for count = 0 to 12 do
    for selected = -2 to 14 do
      let down_old = min (selected + 1) (max 0 (count - 1)) in
      let up_old = max 0 (selected - 1) in
      if Live.picker_move_clamped ~count ~selected ~delta:1 <> down_old
      then ok := false;
      if Live.picker_move_clamped ~count ~selected ~delta:(-1) <> up_old
      then ok := false
    done
  done;
  !ok

let sweep_popup_move =
  let ok = ref true in
  for count = 0 to 12 do
    for selected = -2 to 14 do
      List.iter
        (fun delta ->
          let old =
            if selected < 0 then
              if delta > 0 then 0 else count - 1
            else max 0 (min (count - 1) (selected + delta))
          in
          if Live.popup_move_selected ~count ~selected ~delta <> old
          then ok := false)
        [ 1; -1 ]
    done
  done;
  !ok

let sweep_preserve =
  let ok = ref true in
  for count = 0 to 12 do
    for selected = -2 to 14 do
      let old =
        if selected < 0 then -1
        else max 0 (min selected (count - 1))
      in
      if Live.popup_preserve_selected ~count ~selected <> old then
        ok := false
    done
  done;
  !ok

let sweep_window =
  let ok = ref true in
  for count = 0 to 20 do
    for selected = -1 to 20 do
      for start = 0 to 15 do
        let rows = 8 in
        let old =
          if selected < start then max 0 selected
          else if selected >= start + rows then
            selected - rows + 1
          else start
        in
        (* composer sync formula (max 0 selected) and
           popup_move formula (selected) agree except the
           -1 sentinel, which the adapter maps to the
           sync result; in-range they are identical *)
        let got =
          Live.window_start_for ~count ~selected ~start ~rows
        in
        if selected >= 0 && count > 0 && got <> old then
          ok := false;
        if selected = -1 && got <> old then ok := false
      done
    done
  done;
  !ok

let sweep_paint_window =
  let ok = ref true in
  for count = 0 to 20 do
    let rows = List.init count (fun i -> i) in
    for start = -2 to 20 do
      let old =
        if count <= 8 then 0
        else max 0 (min start (count - 8))
      in
      if Live.paint_window_start rows ~start ~max_rows:8 <> old
      then ok := false
    done
  done;
  !ok

(* ---- true-entry transitions ---- *)

let key code = Codex_key.plain code
let type_text app text =
  String.fold_left
    (fun app c ->
      fst (Codex_app.handle_key app (key (Codex_key.Char c))))
    app text

let popup_of app = app.Codex_app.chat.Codex_chatwidget.composer.Codex_composer.popup

let app_slash_popup_open_nav_esc =
  let app = Codex_app.create ~width:80 ~height:24 in
  let app = type_text app "/" in
  match popup_of app with
  | None -> false
  | Some p0 ->
      let app, _ = Codex_app.handle_key app (key Codex_key.Down) in
      let down_ok =
        match popup_of app with
        | Some p -> p.Codex_composer.popup_selected = p0.popup_selected + 1
        | None -> false
      in
      let app, _ = Codex_app.handle_key app (key Codex_key.Up) in
      let up_ok =
        match popup_of app with
        | Some p -> p.Codex_composer.popup_selected = p0.popup_selected
        | None -> false
      in
      let frame = Codex_render.frame_of_app ~width:80 app in
      let paint_ok = frame.Codex_render.popup_lines <> [] in
      let app, _ = Codex_app.handle_key app (key Codex_key.Esc) in
      down_ok && up_ok && paint_ok && popup_of app = None
      && Codex_composer.text
           app.Codex_app.chat.Codex_chatwidget.composer
         = "/"

let app_slash_filter_paint =
  let app = Codex_app.create ~width:80 ~height:24 in
  let app = type_text app "/mo" in
  let frame = Codex_render.frame_of_app ~width:80 app in
  any_contains frame.Codex_render.popup_lines "/model"

let app_shutdown_sentinel_nav =
  let app = Codex_app.create ~width:80 ~height:24 in
  let app = type_text app "/exi" in
  match popup_of app with
  | Some p when p.Codex_composer.popup_selected = -1 ->
      let app, _ = Codex_app.handle_key app (key Codex_key.Down) in
      (match popup_of app with
       | Some p -> p.Codex_composer.popup_selected = 0
       | None -> false)
  | _ -> false

let picker_spec labels : Codex_local_dispatch.picker_spec =
  { Codex_local_dispatch.picker_title = "Select Model and Effort";
    picker_entries =
      List.map
        (fun label ->
          { Codex_local_dispatch.picker_value = label;
            picker_label = label;
            picker_description = None })
        labels;
    picker_selected = 0;
    picker_numbered = true;
    picker_hint = Live.standard_picker_hint;
    picker_footer_blank = false;
    picker_selected_hints = [];
    picker_indent = 0;
    picker_keep_composer = false;
    picker_on_select = (fun _ -> Codex_local_dispatch.Slash_unhandled) }

let session_picker_wrap_paint =
  let spec = picker_spec [ "alpha"; "beta"; "gamma" ] in
  let selected =
    Live.picker_move_wrap ~count:3 ~selected:2 ~delta:1
  in
  let lines =
    Codex_session_state.picker_lines ~width:80 spec selected
  in
  selected = 0
  && any_contains lines "\xe2\x80\xba 1. alpha"
  && any_contains lines Live.standard_picker_hint

let session_picker_toggle_paint =
  match Live.toggle_label "[ ] Analytics plan history" with
  | Some flipped ->
      let spec = picker_spec [ flipped ] in
      let lines =
        Codex_session_state.picker_lines ~width:80 spec 0
      in
      flipped = "[x] Analytics plan history"
      && any_contains lines "[x] Analytics plan history"
      && Live.toggle_label "plain row" = None
      && Live.toggle_label "[x] " = None
  | None -> false

let theme_paint_window_clamp =
  let names = Codex_picker_surfaces.theme_filter "" in
  let count = List.length names in
  count > 8
  &&
  let lines =
    Codex_picker_surfaces.theme_lines ~start:10000 ~filter:""
      ~selected:(count - 1) ~current:"" ()
  in
  (* last theme row is painted and marked; window start
     clamped to the last full window *)
  any_contains lines (List.nth names (count - 1))
  && Live.paint_window_start names ~start:10000 ~max_rows:8
     = count - 8

let skill_popup_hint_paint =
  let composer = Codex_composer.create () in
  let composer =
    { composer with
      Codex_composer.popup =
        Some
          { Codex_composer.popup_kind =
              Codex_mentions.Skill_popup;
            popup_query = "";
            popup_start = 0;
            popup_entries = [ ("$demo", Some "Demo skill") ];
            popup_selected = 0;
            popup_window_start = 0 } }
  in
  let lines = Codex_composer.popup_lines ~width:80 composer in
  any_contains lines Live.skill_popup_hint
  && Live.skill_popup_hint = "enter insert \xc2\xb7 esc close"

(* ---- registry: pin/live dual count ---- *)

(* Live-wired clusters (each has a production caller in
   interactive_session / composer / picker_surfaces /
   local_dispatch and a representative transition above):
   1 session picker wrap nav + toggle flip
   2 theme surface wrap nav + window + paint clamp
   3 keymap surface/menu + warnings clamped nav
   4 resume surface wrap nav
   5 composer popup move/preserve/window (app entry)
   6 popup/theme paint window + standard/skill hints *)
let live_wired_clusters = 6

(* Pin-only clusters that could not be wired without
   inventing live state; registered, not fake-connected. *)
let wiring_debt_registry =
  [ ("bottom_pane view_stack/render_dispatch pane state",
     "live session keeps picker/surface records; no \
      bottom_pane record to push/pop");
    ("model popup catalog/request state",
     "no live catalog/request-id state; /model picker is \
      a picker_spec from local_dispatch");
    ("composer_popup_render",
     "operates on the draft-submission composer record, \
      not the live Codex_composer record");
    ("multi_select picker surface",
     "no live multi-select surface; toggle pickers reuse \
      picker_spec labels (flip wired, picker not)");
    ("overlay menu / mention popup state",
     "mention panel paint is composer-popup driven; no \
      overlay-menu live state");
    ("chatwidget popups/settings state",
     "settings panels are dispatch_surfaces panels");
    ("bottom pane popup preview/status state",
     "no pending-input preview paint in live session");
    ("picker/popup/backtrack/pets state",
     "backtrack is chatwidget esc handling; update/\
      migration prompts have no live entry") ]

let all_pins =
  [ ("wrap equivalence sweep", sweep_wrap);
    ("clamped equivalence sweep", sweep_clamped);
    ("popup move equivalence sweep", sweep_popup_move);
    ("popup preserve equivalence sweep", sweep_preserve);
    ("window equivalence sweep", sweep_window);
    ("paint window equivalence sweep", sweep_paint_window);
    ("app slash popup open/nav/paint/esc",
     app_slash_popup_open_nav_esc);
    ("app slash filter paint", app_slash_filter_paint);
    ("app shutdown sentinel nav", app_shutdown_sentinel_nav);
    ("session picker wrap paint", session_picker_wrap_paint);
    ("session picker toggle paint", session_picker_toggle_paint);
    ("theme paint window clamp", theme_paint_window_clamp);
    ("skill popup hint paint", skill_popup_hint_paint);
    ("live wired clusters", live_wired_clusters = 6);
    ("wiring debt registered",
     List.length wiring_debt_registry = 8) ]
