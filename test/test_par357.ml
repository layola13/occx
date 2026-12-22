(* par357: sidebar/tabs/diff/form/mini rescan vs opencode
   v2.6.6 (cli-rs mini footers/form.rs commit, mini/
   footer.menu.tsx + footer.command.tsx footerTone,
   feature-plugins/system/diff-viewer-file-menu.tsx hover;
   read as text only). Sidebar sections, session-tabs-model
   and util/diff split helpers rescanned: already match.

   Gaps fixed:
   - mini form commit: a number parse failure is NaN, validated
     to "Expected a number" with the edit kept open, instead of
     clearing an optional answer (or "Answer required"); the
     grammar is Rust f64 (no 1_000 / hex floats) and the trim
     is Rust str::trim (unicode, FEFF kept).
   - mini menu footer: the footer only claims the shortened
     (primary) title width when it carries a footerTone and is
     not the current row's selection tone; toneless footers
     ("/compact", "Free", provider name) need the full title.
   - diff file menu: hovering the row fills
     background.action.primary.hovered instead of raised.high. *)

open Ocaml_opencode_lib

module S = Mini_service

let check name cond = if not cond then failwith ("par357: " ^ name)

let contains haystack needle =
  let h = String.length haystack and n = String.length needle in
  let rec go i = i + n <= h && (String.sub haystack i n = needle || go (i + 1)) in
  n = 0 || go 0

(* --- mini form number commit --- *)

let number_form ?(required = false) ?default () : S.form =
  {
    S.id = "frm_num";
    session_id = "ses_a";
    fields = [ S.form_field ~key:"n" ~required ?default S.F_number ];
  }

let () =
  let form = number_form ~default:(S.Num 3.) () in
  let state = S.form_create form in
  check "textual field starts editing" state.editing;
  let bad = S.form_commit_input state form "abc" in
  check "optional bad number errors" (bad.error = "Expected a number");
  check "optional bad number keeps answer"
    (List.assoc_opt "n" bad.answers = Some (S.Num 3.));
  check "optional bad number keeps editing" bad.editing;
  check "optional bad number not submitting" (not bad.submitting);
  let form = number_form ~required:true () in
  let bad = S.form_commit_input (S.form_create form) form "12a" in
  check "required bad number wording" (bad.error = "Expected a number");
  (* Rust f64 grammar: underscores and hex floats do not parse *)
  let form = number_form () in
  let state = S.form_create form in
  check "underscore number rejected"
    ((S.form_commit_input state form "1_000").error
     = "Expected a number");
  check "hex float rejected"
    ((S.form_commit_input state form "0x1p4").error
     = "Expected a number");
  check "binary rejected"
    ((S.form_commit_input state form "0b101").error
     = "Expected a number");
  check "infinity not finite"
    ((S.form_commit_input state form "inf").error = "Expected a number");
  let ok = S.form_commit_input state form " 2.5e2 " in
  check "decimal exponent commits"
    (List.assoc_opt "n" ok.answers = Some (S.Num 250.) && ok.error = ""
   && not ok.editing);
  (* Rust trim: NBSP is whitespace, FEFF is not *)
  let ok = S.form_commit_input state form "\u{a0}7\u{a0}" in
  check "nbsp trimmed" (List.assoc_opt "n" ok.answers = Some (S.Num 7.));
  check "feff not trimmed"
    ((S.form_commit_input state form "\u{feff}7").error
     = "Expected a number");
  (* empty still clears an optional answer *)
  let form = number_form ~default:(S.Num 3.) () in
  let cleared = S.form_commit_input (S.form_create form) form "  " in
  check "empty clears optional"
    (List.assoc_opt "n" cleared.answers = None && cleared.error = "")

(* --- mini menu footerTone primary width --- *)

let menu_text ~width item =
  S.menu_lines ~width ~mono:false ~grouped:false ~empty:"" ~selected:0
    ~offset:0 ~rows:1 [ item ]
  |> List.hd |> snd

let () =
  (* toneless "/compact" footer: full title (15) + 1 + 8 = 24
     must fit the available width (25 - 2 pad = 23): hidden *)
  let entries =
    S.command_panel_entries ~subagents:None ~queued_count:0
      ~queued_keywords:"" ~variants:[] ~variant_cycle:"" ~clear_shortcut:None
  in
  let compact =
    (List.find
       (fun (entry : S.panel_entry) -> entry.item.display = "Compact session")
       entries)
      .item
  in
  check "command footer toneless" (compact.footer_tone = None);
  check "toneless footer hidden when title does not fit"
    (not (contains (menu_text ~width:25 compact) "/compact"));
  check "toneless footer shown when title fits"
    (contains (menu_text ~width:26 compact) "/compact");
  (* settings footer carries the selection tone and is not the
     current row: shortened title width (8) + 1 + 4 = 13 fits
     available 15 even though the full title needs 17 *)
  let settings = S.settings_panel_entries Mini.default_options in
  let turn =
    (List.find
       (fun (entry : S.panel_entry) -> entry.item.display = "Turn summary")
       settings)
      .item
  in
  check "settings footer selection tone"
    (turn.footer_tone = Some S.Tone_selection);
  check "selection footer uses primary width"
    (contains (menu_text ~width:17 turn) (Option.get turn.footer));
  (* the current row's selection tone is not primary *)
  let current =
    S.menu_item ~display:"a-very-long-agent" ~value:"a" ~footer:"current"
      ~footer_tone:S.Tone_selection ~current:true ()
  in
  check "current selection footer needs full title"
    (not (contains (menu_text ~width:24 current) "current"));
  check "current selection footer shown wide"
    (contains (menu_text ~width:27 current) "current");
  (* a running tone stays primary even on the current row *)
  let saving =
    S.menu_item ~display:"a-very-long-agent" ~value:"a" ~footer:"saving"
      ~footer_tone:S.Tone_running ~current:true ()
  in
  check "running footer primary on current row"
    (contains (menu_text ~width:24 saving) "saving");
  (* model menu: Free footer toneless, current footer selection *)
  let providers : S.catalog_provider list =
    [
      {
        S.id = "opencode";
        name = "OpenCode";
        models =
          [
            {
              S.id = "free-model";
              name = "A Very Long Model Name";
              cost_input = Some 0.;
              status = "active";
              variants = [];
            };
          ];
      };
    ]
  in
  let items = S.model_menu ~current:None providers in
  let free = List.hd items in
  check "free footer toneless"
    (free.footer = Some "Free" && free.footer_tone = None);
  check "free footer hidden when title does not fit"
    (not (contains (menu_text ~width:25 free) "Free"))

(* --- diff file menu hover --- *)

let () =
  let session = Session.create_new () in
  let tui =
    Tui.create ~agent:"build" ~model:"big-pickle" ~provider:"opencode"
      ~directory:"/tmp/proj" ~color_enabled:true session
  in
  let state = Tui_app.create ~width:160 ~height:20 tui in
  let state =
    Tui_app.set_screens state
      {
        Tui_screens.default_data with
        diff_files =
          [
            {
              Tui_feature.file = "src/a.ml";
              patch = "@@ -1 +1 @@\n-old\n+new\n";
              additions = 1;
              deletions = 1;
              status = "modified";
            };
          ];
        diff_source = "working";
      }
  in
  let state = fst (Tui_app.dispatch_command state "diff.open") in
  let step state event = fst (Tui_app.step_term_event state event) in
  (* right-click the tree file row: menu opens one row below *)
  let menued = step state (`Mouse (`Press `Right, (5, 4), [])) in
  check "menu opens" (menued.Tui_app.diff_menu <> None);
  let render state =
    Tui_app.render_lines ~color:true ~width:160 ~height:20 state
  in
  let menu_row state = List.nth (render state) 5 in
  check "menu label painted" (contains (menu_row menued) "Mark complete");
  let unhovered = menu_row menued in
  let hovered = step menued (`Hover (6, 5)) in
  check "hover keeps menu" (hovered.Tui_app.diff_menu <> None);
  check "hover repaints menu row" (menu_row hovered <> unhovered);
  check "hover keeps label" (contains (menu_row hovered) "Mark complete");
  let away = step hovered (`Hover (60, 5)) in
  check "leaving restores menu row" (menu_row away = unhovered)

let () = print_endline "par357 ok"
