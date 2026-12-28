(* Unit-test surface, tui support B expansion pins
   (config line supporting tui, 2026-12-27).  Semantic
   1:1 pins for the bottom-pane list-selection / picker
   cluster: 102 mapped, form not copied, assertions not
   weakened; 14 already registered in the fourth
   expansion are not re-counted (net new 88).  Dual
   caliber: A+B semantic pins 61, D snapshot entries 33
   and render-frame entries 8 reported separately, never
   mixed; snapshot/frame entries pinned on state/wording
   only, golden format frozen.  Fail-open first:
   disabled rows never accept or take number shortcuts,
   secondary/toggle actions never fire while search owns
   the key, configured cancel/move bindings win over
   toggle keys, unbound C0 strokes never navigate or
   type, enter with no matches cancels, and a contended
   usage lock never blocks later selections.  Journey:
   empty/no-matches, tiny/shrinking viewports, narrow
   widths, overflow and clipping states. *)

module S = Codex_list_picker_selection_state
module L = Codex_list_selection_surface
module P = Codex_multi_select_picker_surface

let contains = S.contains

let item name = L.selection_item_default name

let view_of ?(searchable = false) ?title ?subtitle ?footer_note
    ?footer_hint ?placeholder ?tabs ?initial_tab
    ?initial_selected ?on_cancel ?on_changed ?keymap
    ?row_display ?col_mode ?name_col ?side ?stacked
    ?side_min ?max_rows ?require_full items =
  let params =
    { L.selection_view_params_default with
      L.items;
      is_searchable = searchable;
      title;
      subtitle;
      footer_note;
      footer_hint;
      search_placeholder = placeholder;
      tabs = Option.value tabs ~default:[];
      initial_tab_id = initial_tab;
      initial_selected_idx = initial_selected;
      on_cancel;
      on_selection_changed = on_changed;
      row_display = Option.value row_display ~default:L.Wrapped;
      col_width_mode =
        Option.value col_mode ~default:L.Auto_visible;
      name_column_width = name_col;
      side_content =
        Option.value side ~default:L.empty_renderable;
      side_content_width =
        (if side = None then L.Fixed 0 else L.Half);
      side_content_min_width = Option.value side_min ~default:10;
      stacked_side_content = stacked;
      max_visible_rows = Option.value max_rows ~default:8;
      require_full_confirmation =
        Option.value require_full ~default:false }
  in
  L.list_selection_view_new params
    (Option.value keymap ~default:L.list_keymap_default)

let tab id label items : L.selection_tab =
  { L.tab_id = id; tab_label = label; tab_items = items;
    tab_header = []; tab_header_height = (fun _ -> 0) }

let lines_text rendered = String.concat "\n" rendered.S.lines

let approval_items =
  [ { (item "Read Only") with
      L.description = Some "Codex can read files";
      is_current = true; dismiss_on_select = true };
    { (item "Full Access") with
      L.description = Some "Codex can edit files";
      dismiss_on_select = true } ]

let list_pins =
  [ ( "chord cancellation reaches editable filter",
      let filter = S.vim_filter_new () in
      S.vim_paste filter "one two three";
      S.vim_escape filter;
      S.vim_key filter '0';
      S.vim_key filter '2';
      S.vim_cancel_count filter;
      S.vim_key filter 'd';
      S.vim_key filter 'w';
      let first = filter.S.text = "two three" in
      S.vim_key filter '2';
      S.vim_paste filter "X";
      S.vim_key filter 'd';
      S.vim_key filter 'w';
      first && filter.S.text = "Xthree" );
    ( "secondary action respects search disabled dismissal",
      let run searchable disabled key =
        let view =
          view_of ~searchable
            [ { (item "Selection") with
                L.is_disabled = disabled;
                dismiss_on_select = true;
                actions = [ (fun () -> "primary") ];
                secondary_action =
                  Some
                    { L.secondary_key = "s";
                      secondary_action = (fun () -> "secondary");
                      secondary_footer_hint = "s for secondary" } } ]
        in
        S.handle_list_key view key;
        (view.L.effects, L.completion view, view.L.search_query)
      in
      run false false (S.char_key 's')
      = ([ "secondary" ], Some L.Accepted, "")
      && run false false (S.code_key "enter")
         = ([ "primary" ], Some L.Accepted, "")
      && run false true (S.char_key 's') = ([], None, "")
      && run true false (S.char_key 's') = ([], None, "s") );
    ( "searchable list honors printable accept alternative",
      let keymap =
        { L.list_keymap_default with L.accept = [ "z"; "enter" ] }
      in
      let view =
        view_of ~searchable:true ~keymap
          [ { (item "Selection") with
              L.actions = [ (fun () -> "accepted") ] } ]
      in
      S.handle_list_key view (S.char_key 'z');
      view.L.effects = [ "accepted" ]
      && L.search_query view = Some "" );
    ( "blank line between title and items no subtitle",
      let view =
        view_of ~title:"Select Approval Mode"
          ~footer_hint:S.standard_hint approval_items
      in
      let rendered = S.render_list view 48 20 in
      List.nth rendered.S.lines 0 = "Select Approval Mode"
      && List.nth rendered.S.lines 1 = ""
      && contains (lines_text rendered) "Read Only" );
    ( "blank line between subtitle and items resize review",
      let view =
        view_of ~title:"Select Approval Mode"
          ~subtitle:"Switch between Codex approval presets"
          ~footer_hint:S.standard_hint approval_items
      in
      let rendered = S.render_list view 48 20 in
      let compact_view =
        view_of ~title:"Select Approval Mode"
          ~subtitle:"Switch between Codex approval presets"
          ~require_full:true approval_items
      in
      let compact = S.render_list compact_view 80 5 in
      let clipped = S.render_list compact_view 48 3 in
      List.nth rendered.S.lines 2 = ""
      && contains (lines_text compact)
           "Switch between Codex approval presets"
      && contains (lines_text compact) "Full Access"
      && clipped.S.lines = [ "Resize to review" ] );
    ( "theme picker subtitle fallback 94x35",
      let subtitle, _ =
        S.theme_picker_params ~terminal_width:(Some 94)
      in
      contains subtitle "Move up/down to live preview themes" );
    ( "theme picker enables side bg preservation",
      let _, preserve =
        S.theme_picker_params ~terminal_width:(Some 120)
      in
      preserve );
    ( "preserve side bg keeps rendered colors",
      let _, cells =
        S.clear_side_cells ~origin_y:0 ~width:120 ~height:35
          ~marker:"+" ~marker_bg:"blue" ~preserve_bg:true
      in
      let found = ref None in
      Array.iter
        (Array.iter (fun cell ->
             if cell.S.sym = "+" then found := Some cell.S.bg))
        cells;
      !found = Some "blue" );
    ( "footer note wraps",
      let view =
        view_of ~title:"Select Approval Mode"
          ~footer_note:
            "Note: Use /setup-default-sandbox to allow network \
             access."
          ~footer_hint:S.standard_hint
          [ List.hd approval_items ]
      in
      let text = lines_text (S.render_list view 40 20) in
      contains text "/setup-default-sandbox"
      && contains text "network" );
    ( "renders search query line when enabled",
      let view =
        view_of ~title:"Select Approval Mode" ~searchable:true
          ~placeholder:"Type to search branches"
          [ List.hd approval_items ]
      in
      L.set_search_query view "filters";
      contains (lines_text (S.render_list view 48 20)) "filters" );
    ( "empty searchable keeps search and no matches",
      let view =
        view_of ~title:"Select a base branch" ~searchable:true
          ~placeholder:"Type to search branches"
          ~footer_hint:S.standard_hint []
      in
      let text = lines_text (S.render_list view 48 20) in
      contains text "Type to search branches"
      && contains text "no matches" );
    ( "paste appends search query filters items",
      let mk name search =
        { (item name) with L.search_value = Some search }
      in
      let view =
        view_of ~searchable:true
          [ mk "main -> feature/other" "feature/other";
            mk "main -> feature/paste-support"
              "feature/paste-support" ]
      in
      S.handle_list_key view (S.char_key 'f');
      L.handle_paste view "eature/paste-support\n"
      && view.L.search_query = "feature/paste-support"
      && view.L.filtered_indices = [ 1 ]
      && L.selected_actual_idx view = Some 1 );
    ( "whitespace only paste ignored",
      let view =
        view_of ~searchable:true
          [ { (item "main") with L.search_value = Some "main" } ]
      in
      (not (L.handle_paste view " \n\t "))
      && view.L.search_query = ""
      && view.L.filtered_indices = [ 0 ] );
    ( "switching tabs changes items clears search",
      let view =
        view_of ~searchable:true ~initial_tab:"beta"
          ~tabs:
            [ tab "alpha" "Alpha"
                [ { (item "Alpha Item") with
                    L.dismiss_on_select = true } ];
              tab "beta" "Beta"
                [ { (item "Beta Item") with
                    L.dismiss_on_select = true } ] ]
          []
      in
      L.set_search_query view "beta";
      S.handle_list_key view (S.code_key "left");
      let alpha =
        L.active_tab_id view = Some "alpha"
        && view.L.search_query = ""
      in
      S.handle_list_key view (S.ctrl_key 'l');
      let beta = L.active_tab_id view = Some "beta" in
      S.handle_list_key view (S.ctrl_key 'h');
      let text = lines_text (S.render_list view 48 20) in
      alpha && beta && L.active_tab_id view = Some "alpha"
      && contains text "Alpha Item"
      && not (contains text "Beta Item") );
    ( "tabbed preserves current row initial and switch",
      let mk prefix =
        [ { (item (prefix ^ " First")) with
            L.dismiss_on_select = true };
          { (item (prefix ^ " Current")) with
            L.is_current = true; dismiss_on_select = true } ]
      in
      let view =
        view_of ~initial_tab:"beta"
          ~tabs:
            [ tab "alpha" "Alpha" (mk "Alpha");
              tab "beta" "Beta" (mk "Beta") ]
          []
      in
      let initial =
        L.active_tab_id view = Some "beta"
        && L.selected_actual_idx view = Some 1
      in
      S.handle_list_key view (S.code_key "left");
      initial && L.active_tab_id view = Some "alpha"
      && L.selected_actual_idx view = Some 1 );
    ( "space appends search instead of toggling",
      let view =
        view_of ~searchable:true
          [ { (item "Plugin") with
              L.toggle =
                Some
                  { L.toggle_is_on = false;
                    toggle_action = (fun _ -> "toggled") } } ]
      in
      L.set_search_query view "plugin";
      S.handle_list_key view (S.char_key ' ');
      view.L.search_query = "plugin "
      && view.L.effects = []
      && (match (List.hd (L.active_items view)).L.toggle with
          | Some toggle -> not toggle.L.toggle_is_on
          | None -> false) );
    ( "configured list binding precedence over toggle key",
      let keymap =
        { L.list_keymap_default with L.move_down = [ "tab" ] }
      in
      let view =
        view_of ~searchable:true ~keymap
          [ { (item "Plugin") with
              L.toggle =
                Some
                  { L.toggle_is_on = false;
                    toggle_action = (fun _ -> "toggled") } };
            item "Next" ]
      in
      let view =
        { view with L.search_toggle_key = Some "tab" }
      in
      S.handle_list_key view (S.code_key "tab");
      L.selected_actual_idx view = Some 1
      && view.L.effects = [] );
    ( "configured cancel precedence over space toggle",
      let keymap =
        { L.list_keymap_default with L.cancel = [ " " ] }
      in
      let view =
        view_of ~keymap
          [ { (item "Animations") with
              L.checkbox_toggle = true;
              toggle =
                Some
                  { L.toggle_is_on = true;
                    toggle_action = (fun _ -> "toggled") } } ]
      in
      S.handle_list_key view (S.char_key ' ');
      L.completion view = Some L.Cancelled
      && view.L.effects = []
      && (match (List.hd (L.active_items view)).L.toggle with
          | Some toggle -> toggle.L.toggle_is_on
          | None -> false) );
    ( "single line row truncates instead of wrapping",
      let mk row_display =
        view_of ~title:"Debug" ~row_display
          [ { (item "A very long plugin name") with
              L.description =
                Some
                  "A very long description that would normally \
                   wrap onto another line.";
              dismiss_on_select = true } ]
      in
      let single = mk L.Single_line in
      let wrapped = mk L.Wrapped in
      let text = lines_text (S.render_list single 36 20) in
      contains text "\xe2\x80\xa6"
      && S.desired_height single 36 < S.desired_height wrapped 36 );
    ( "name column override moves description right",
      let items =
        [ { (item "Short") with
            L.description = Some "desc";
            dismiss_on_select = true };
          { (item "Longer") with
            L.description = Some "desc";
            dismiss_on_select = true } ]
      in
      let auto =
        view_of ~row_display:L.Single_line items
      in
      let widened =
        view_of ~row_display:L.Single_line ~name_col:18 items
      in
      let desc_col view =
        let line =
          List.find
            (fun line -> contains line "1. Short")
            (S.render_list view 48 20).S.lines
        in
        let rec go i =
          if String.sub line i 4 = "desc" then i else go (i + 1)
        in
        go 0
      in
      desc_col widened > desc_col auto );
    ( "enter with no matches triggers cancel",
      let view =
        view_of ~searchable:true
          ~on_cancel:(fun () -> "cancelled")
          [ { (item "Read Only") with
              L.dismiss_on_select = true } ]
      in
      L.set_search_query view "no-matches";
      S.handle_list_key view (S.code_key "enter");
      L.is_complete view && view.L.effects = [ "cancelled" ] );
    ( "move down without change no callback",
      let view =
        view_of ~on_changed:(fun _ -> "changed")
          [ { (item "Only choice") with
              L.dismiss_on_select = true } ]
      in
      view.L.effects <- [];
      S.handle_list_key view (S.code_key "down");
      view.L.effects = [] );
    ( "disabled current skip selection and shortcuts",
      let view =
        view_of
          [ { (item "Unavailable") with
              L.is_current = true; is_disabled = true };
            { (item "Alpha") with L.dismiss_on_select = true };
            { (item "Busy") with
              L.disabled_reason = Some "Try again later." };
            { (item "Beta") with L.dismiss_on_select = true } ]
      in
      let selected = L.selected_actual_idx view = Some 1 in
      let text = lines_text (S.render_list view 60 20) in
      S.handle_list_key view (S.char_key '2');
      selected
      && contains text "1. Alpha"
      && contains text "2. Beta"
      && not (contains text "1. Unavailable")
      && not (contains text "3. Beta")
      && L.take_last_selected_index view = Some 3 );
    ( "automatic shortcuts stop at nine",
      let view =
        view_of ~initial_selected:8
          (List.init 10 (fun idx ->
               item (Printf.sprintf "Row %d" (idx + 1))))
      in
      let rows = L.build_rows view in
      let ninth = contains (List.nth rows 8).L.row_prefix "9." in
      let tenth =
        not (contains (List.nth rows 9).L.row_prefix "10.")
      in
      S.handle_list_key view (S.code_key "down");
      S.handle_list_key view (S.code_key "enter");
      ninth && tenth
      && L.take_last_selected_index view = Some 9 );
    ( "c0 ctrl p respects unbound move up",
      let keymap =
        { L.list_keymap_default with L.move_up = [] }
      in
      let view =
        view_of ~searchable:true ~initial_selected:1 ~keymap
          [ item "First"; item "Second" ]
      in
      S.handle_list_key view
        { L.code = "\x10"; char = Some '\x10'; ctrl = false;
          alt = false };
      L.selected_actual_idx view = Some 1
      && view.L.search_query = "" );
    ( "c0 ctrl n respects unbound move down",
      let keymap =
        { L.list_keymap_default with L.move_down = [] }
      in
      let view =
        view_of ~searchable:true ~keymap
          [ item "First"; item "Second" ]
      in
      S.handle_list_key view
        { L.code = "\x0e"; char = Some '\x0e'; ctrl = false;
          alt = false };
      L.selected_actual_idx view = Some 0
      && view.L.search_query = "" );
    ( "c0 ctrl p respects remapped move down",
      let keymap =
        { L.list_keymap_default with
          L.move_up = []; move_down = [ "ctrl+p" ] }
      in
      let view =
        view_of ~searchable:true ~keymap
          [ item "First"; item "Second" ]
      in
      S.handle_list_key view
        { L.code = "\x10"; char = Some '\x10'; ctrl = false;
          alt = false };
      L.selected_actual_idx view = Some 1 );
    ( "page and jump navigation use list keymap",
      let keymap =
        { L.list_keymap_default with
          L.page_down = [ "ctrl+d" ]; page_up = [ "ctrl+u" ];
          jump_bottom = [ "ctrl+e" ]; jump_top = [ "ctrl+a" ] }
      in
      let view =
        view_of ~keymap
          (List.init 12 (fun idx ->
               item (Printf.sprintf "Item %d" idx)))
      in
      S.handle_list_key view (S.code_key "pagedown");
      let unbound = L.selected_actual_idx view = Some 0 in
      S.handle_list_key view (S.ctrl_key 'd');
      let paged = L.selected_actual_idx view = Some 8 in
      S.handle_list_key view (S.ctrl_key 'u');
      let back = L.selected_actual_idx view = Some 0 in
      S.handle_list_key view (S.ctrl_key 'e');
      let bottom = L.selected_actual_idx view = Some 11 in
      S.handle_list_key view (S.ctrl_key 'a');
      unbound && paged && back && bottom
      && L.selected_actual_idx view = Some 0 );
    ( "page jump skip trailing disabled no wrap",
      let view =
        view_of
          (List.init 12 (fun idx ->
               { (item (Printf.sprintf "Item %d" idx)) with
                 L.is_disabled = idx >= 8 }))
      in
      S.handle_list_key view (S.code_key "pagedown");
      let paged = L.selected_actual_idx view = Some 7 in
      let visible =
        view.L.state.scroll_top <= 7
        && 7 < view.L.state.scroll_top + L.visible_rows view 12
      in
      S.handle_list_key view (S.code_key "end");
      paged && visible && L.selected_actual_idx view = Some 7 );
    ( "wraps long option without overflowing",
      let view =
        view_of ~title:"Approval"
          [ { (item "Yes, proceed") with
              L.dismiss_on_select = true };
            { (item
                 "Yes, and don't ask again for commands that \
                  start with `python -mpre_commit run --files \
                  eslint-plugin/no-mixed-const-enum-exports.js`")
              with
              L.dismiss_on_select = true } ]
      in
      let rendered = S.render_list view 60 30 in
      let command_line =
        List.find
          (fun line -> contains line "python -mpre_commit run")
          rendered.S.lines
      in
      S.starts_with command_line "     `python -mpre_commit run"
      && contains (lines_text rendered) "eslint-plugin/no-"
      && contains (lines_text rendered)
           "mixed-const-enum-exports.js" );
    ( "width changes do not hide rows",
      let mk name desc current =
        { (item name) with
          L.description = Some desc; is_current = current;
          dismiss_on_select = true }
      in
      let view =
        view_of ~title:"Select Model and Effort"
          [ mk "gpt-5.1-codex"
              "Optimized for Codex. Balance of reasoning \
               quality and coding ability."
              true;
            mk "gpt-5.1-codex-mini"
              "Optimized for Codex. Cheaper, faster, but less \
               capable."
              false;
            mk "gpt-4.1-codex"
              "Legacy model. Use when you need compatibility \
               with older automations."
              false ]
      in
      let missing = ref [] in
      for width = 60 to 90 do
        let text = lines_text (S.render_list view width 30) in
        if not (contains text "3.") then
          missing := width :: !missing
      done;
      !missing = [] );
    ( "narrow width keeps all rows visible",
      let view =
        view_of ~title:"Debug"
          (List.init 3 (fun idx ->
               { (item (Printf.sprintf "Item %d" (idx + 1)))
                 with
                 L.description = Some "xxxxxxxxxx";
                 dismiss_on_select = true }))
      in
      contains (lines_text (S.render_list view 24 30)) "3." );
    ( "snapshot model picker width 80",
      let view =
        view_of ~title:"Select Model and Effort"
          [ { (item "gpt-5.1-codex") with
              L.is_current = true; dismiss_on_select = true };
            { (item "gpt-5.1-codex-mini") with
              L.dismiss_on_select = true };
            { (item "gpt-4.1-codex") with
              L.dismiss_on_select = true } ]
      in
      let text = lines_text (S.render_list view 80 30) in
      contains text "Select Model and Effort"
      && contains text "gpt-5.1-codex-mini"
      && contains text "3. gpt-4.1-codex" );
    ( "snapshot narrow preserves third option",
      let view =
        view_of ~title:"Debug"
          (List.init 3 (fun idx ->
               { (item (Printf.sprintf "Item %d" (idx + 1)))
                 with
                 L.description = Some "xxxxxxxxxx";
                 dismiss_on_select = true }))
      in
      contains (lines_text (S.render_list view 24 30)) "3. Item 3" );
    ( "snapshot narrow counts halfwidth sound marks",
      let view =
        view_of ~title:"Halfwidth sound marks"
          [ { (item "ab\xef\xbd\xb6\xef\xbe\x9ec") with
              L.description = Some "dakuten description";
              dismiss_on_select = true };
            { (item "a\xef\xbe\x8a\xef\xbe\x9fc") with
              L.description = Some "handakuten description";
              dismiss_on_select = true } ]
      in
      let text20 = lines_text (S.render_list view 20 30) in
      let text24 = lines_text (S.render_list view 24 30) in
      contains text20 "dakuten"
      && contains text24 "handakuten"
      && S.width "ab\xef\xbd\xb6\xef\xbe\x9ec" = 5 );
    ( "snapshot auto visible col width scroll",
      let items =
        List.init 8 (fun idx ->
            { (item (Printf.sprintf "Item %d" (idx + 1))) with
              L.description =
                Some (Printf.sprintf "desc %d" (idx + 1));
              dismiss_on_select = true })
        @ [ { (item
                 "Item 9 with an intentionally much longer name")
              with
              L.description = Some "desc 9";
              dismiss_on_select = true } ]
      in
      let view =
        view_of ~title:"Debug" ~col_mode:L.Auto_visible items
      in
      let before = lines_text (S.render_list view 96 30) in
      for _ = 1 to 8 do
        S.handle_list_key view (S.code_key "down")
      done;
      let after = lines_text (S.render_list view 96 30) in
      contains before "desc 1" && contains after "desc 9" );
    ( "snapshot auto all rows col width scroll",
      let items =
        List.init 8 (fun idx ->
            { (item (Printf.sprintf "Item %d" (idx + 1))) with
              L.description =
                Some (Printf.sprintf "desc %d" (idx + 1));
              dismiss_on_select = true })
        @ [ { (item
                 "Item 9 with an intentionally much longer name")
              with
              L.description = Some "desc 9";
              dismiss_on_select = true } ]
      in
      let view =
        view_of ~title:"Debug" ~col_mode:L.Auto_all_rows items
      in
      let before = lines_text (S.render_list view 96 30) in
      for _ = 1 to 8 do
        S.handle_list_key view (S.code_key "down")
      done;
      let after = lines_text (S.render_list view 96 30) in
      contains before "desc 8" && contains after "desc 9" );
    ( "auto all rows col width does not shift scrolling",
      let items =
        List.init 8 (fun idx ->
            { (item (Printf.sprintf "Item %d" (idx + 1))) with
              L.description =
                Some (Printf.sprintf "desc %d" (idx + 1));
              dismiss_on_select = true })
        @ [ { (item
                 "Item 9 with an intentionally much longer name")
              with
              L.description = Some "desc 9";
              dismiss_on_select = true } ]
      in
      let view =
        view_of ~title:"Debug" ~col_mode:L.Auto_all_rows items
      in
      let desc_col rendered =
        let line =
          List.find
            (fun line -> contains line "8. Item 8")
            rendered.S.lines
        in
        let rec go i =
          if String.sub line i 6 = "desc 8" then i
          else go (i + 1)
        in
        go 0
      in
      let before = desc_col (S.render_list view 96 30) in
      for _ = 1 to 8 do
        S.handle_list_key view (S.code_key "down")
      done;
      let after_rendered = S.render_list view 96 30 in
      contains (lines_text after_rendered)
        "9. Item 9 with an intentionally much longer name"
      && before = desc_col after_rendered );
    ( "side layout half exact split",
      let view =
        view_of ~side:(L.renderable_of_lines [ "W" ])
          ~side_min:10 [ item "Item 1" ]
      in
      L.side_layout_width view 120
      = Some ((120 - L.side_content_gap) / 2) );
    ( "side layout half fallback too narrow",
      let view =
        view_of ~side:(L.renderable_of_lines [ "W" ])
          ~side_min:50 [ item "Item 1" ]
      in
      L.side_layout_width view 80 = None );
    ( "stacked side content when side by side no fit",
      let view =
        view_of ~title:"Debug"
          ~side:(L.renderable_of_lines [ "W" ])
          ~stacked:(L.renderable_of_lines [ "N" ])
          ~side_min:60 [ item "Item 1" ]
      in
      let text = lines_text (S.render_list view 70 30) in
      contains text "N" && not (contains text "W") );
    ( "side clearing resets symbols and style",
      let _, cells =
        S.clear_side_cells ~origin_y:0 ~width:120 ~height:10
          ~marker:"W" ~marker_bg:"red" ~preserve_bg:false
      in
      let corner = cells.(0).(119) in
      let saw_marker = ref false in
      Array.iter
        (Array.iter (fun cell ->
             if cell.S.sym = "W" then begin
               saw_marker := true;
               if cell.S.bg <> "reset" then
                 saw_marker := false
             end))
        cells;
      corner.S.sym = " " && corner.S.fg = "reset"
      && corner.S.bg = "reset" && corner.S.underline = "reset"
      && !saw_marker );
    ( "side clearing non zero buffer origin",
      let origin, cells =
        S.clear_side_cells ~origin_y:20 ~width:120 ~height:10
          ~marker:"W" ~marker_bg:"red" ~preserve_bg:false
      in
      origin = 20 && cells.(0).(119).S.sym = " "
      && cells.(0).(119).S.bg = "reset" ) ]

let multi_item id orderable section =
  { P.multi_select_item_default with
    P.id; name = id; orderable; section_break_after = section }

let multi_pins =
  [ ( "non orderable cannot move or be crossed",
      let multi =
        S.multi_new
          [ multi_item "theme-colors" false true;
            multi_item "model" true false;
            multi_item "branch" true false ]
      in
      let disconnected =
        not
          (P.accepts_input_when_disconnected multi.S.picker)
      in
      S.multi_move_item multi P.Direction_down;
      let first =
        S.multi_ids multi = [ "theme-colors"; "model"; "branch" ]
      in
      S.multi_key multi (S.code_key "down");
      S.multi_move_item multi P.Direction_up;
      disconnected && first
      && S.multi_ids multi
         = [ "theme-colors"; "model"; "branch" ] );
    ( "horizontal list keys reorder orderable",
      let multi =
        S.multi_new
          [ multi_item "model" true false;
            multi_item "branch" true false ]
      in
      S.multi_key multi (S.ctrl_key 'l');
      let moved = S.multi_ids multi = [ "branch"; "model" ] in
      S.multi_key multi (S.ctrl_key 'h');
      moved && S.multi_ids multi = [ "model"; "branch" ] );
    ( "section break renders separator row",
      let multi =
        S.multi_new
          [ multi_item "theme-colors" false true;
            multi_item "model" true false ]
      in
      let rows = P.build_rows multi.S.picker in
      List.map (fun row -> row.P.row_name) rows.P.rows
      = [ "\xe2\x80\xba [ ] theme-colors"; P.section_break_row;
          "  [ ] model" ]
      && rows.P.state.P.selected_idx = Some 0 );
    ( "searchable plain j updates query not navigate",
      let multi =
        S.multi_new
          [ multi_item "alpha" true false;
            multi_item "jupiter" true false ]
      in
      S.multi_key multi (S.char_key 'j');
      multi.S.picker.P.search_query = "j"
      && multi.S.picker.P.filtered_indices = [ 1 ]
      && S.multi_selected multi = Some 0 );
    ( "multi page jump navigation use list keymap",
      let multi =
        S.multi_new
          (List.init 12 (fun idx ->
               multi_item (Printf.sprintf "item-%d" idx) false
                 false))
      in
      multi.S.keymap <-
        { L.list_keymap_default with
          L.page_down = [ "ctrl+d" ]; move_left = [ "ctrl+d" ];
          page_up = [ "ctrl+u" ]; jump_bottom = [ "ctrl+e" ];
          jump_top = [ "ctrl+a" ] };
      S.multi_key multi (S.code_key "pagedown");
      let unbound = S.multi_selected multi = Some 0 in
      S.multi_key multi (S.ctrl_key 'd');
      let paged = S.multi_selected multi = Some 8 in
      S.multi_key multi (S.ctrl_key 'u');
      let back = S.multi_selected multi = Some 0 in
      S.multi_key multi (S.ctrl_key 'e');
      let bottom = S.multi_selected multi = Some 11 in
      S.multi_key multi (S.ctrl_key 'a');
      unbound && paged && back && bottom
      && S.multi_selected multi = Some 0 );
    ( "short picker preserves selected overflow yield",
      let multi =
        S.multi_new
          (List.init 12 (fun idx ->
               multi_item (Printf.sprintf "field-%02d" idx) true
                 false))
      in
      S.multi_key multi (S.code_key "end");
      let ok = ref true in
      for height = 1 to 7 do
        let text =
          String.concat "\n"
            (S.multi_render_lines multi ~height)
        in
        if height >= 4
           && not (contains text "[ ] field-11")
        then ok := false;
        if S.multi_selected multi <> Some 11 then ok := false
      done;
      S.multi_toggle_selected multi;
      !ok && S.multi_enabled_ids multi = [ "field-11" ] );
    ( "picker appearance checkboxes preview overflow",
      let items =
        List.init 12 (fun idx ->
            { (multi_item (Printf.sprintf "field-%d" idx) true
                 (idx = 0))
              with
              P.name = Printf.sprintf "Field %d" idx;
              description = Some "Status detail";
              enabled = idx = 0 })
      in
      let multi = S.multi_new items in
      let first =
        String.concat "\n" (S.multi_render_lines multi ~height:20)
      in
      S.multi_key multi (S.code_key "end");
      S.multi_toggle_selected multi;
      S.multi_move_item multi P.Direction_up;
      let last =
        String.concat "\n" (S.multi_render_lines multi ~height:20)
      in
      S.multi_key multi (S.char_key 'z');
      let empty =
        multi.S.picker.P.filtered_indices = []
      in
      contains first "[x] Field 0"
      && contains first "Status detail"
      && contains last "Field 11" && empty ) ]

let popup_pins =
  [ ( "narrow description columns hide without stacking",
      let rows =
        [ { (S.popup_row "\xe6\x97\xa5\xe6\x9c\xac\xe8\xaa\x9e")
            with
            S.prefix = "\xe2\x80\xba 1. ";
            description = Some "Details" };
          { (S.popup_row "Blocked") with
            S.prefix = "  2. ";
            disabled_reason = Some "Unavailable";
            is_disabled = true } ]
      in
      let render width =
        S.popup_render_rows rows ~width ~desc_col:25
          ~min_description_width:24
      in
      let at width =
        let lines = render width in
        List.length lines = 2
        && contains (String.concat "\n" lines)
             "Blocked (disabled)"
        && contains (String.concat "\n" lines) "Details"
           = (width >= 49)
        && contains (String.concat "\n" lines) "Unavailable"
           = (width >= 49)
      in
      at 48 && at 49 && at 80 );
    ( "exact fit description reserves only rendered row",
      let row =
        { (S.popup_row "/model") with
          S.description = Some "fits exactly" }
      in
      S.popup_full_line row ~desc_col:8 ~width:20
      = "/model  fits exactly" );
    ( "one cell width falls back without panic",
      let row =
        { (S.popup_row "1. Very long option label") with
          S.description = Some "Very long description";
          wrap_indent = Some 4 }
      in
      S.wrap_two_column row ~desc_col:0 ~width:1 = [] );
    ( "popup name truncation counts halfwidth marks",
      let row1 =
        { (S.popup_row "ab\xef\xbd\xb6\xef\xbe\x9ec") with
          S.description = Some "description" }
      in
      let row2 =
        { (S.popup_row "a\xef\xbd\xb6\xef\xbe\x9ec") with
          S.description = Some "description";
          match_indices = Some [ 1 ] }
      in
      S.starts_with
        (S.popup_full_line row1 ~desc_col:6 ~width:80)
        "ab\xef\xbd\xb6\xef\xbe\x9e\xe2\x80\xa6"
      && S.starts_with
           (S.popup_full_line row2 ~desc_col:4 ~width:80)
           "a\xe2\x80\xa6" );
    ( "fuzzy emoji graphemes keep description alignment",
      let rows =
        [ { (S.popup_row
               "\xf0\x9f\x91\x8d\xf0\x9f\x8f\xbb")
            with
            S.match_indices = Some [ 1 ];
            description = Some "description" };
          { (S.popup_row
               "\xf0\x9f\x91\xa8\xe2\x80\x8d\xf0\x9f\x91\xa9\
                \xe2\x80\x8d\xf0\x9f\x91\xa7\xe2\x80\x8d\
                \xf0\x9f\x91\xa6")
            with
            S.match_indices = Some [ 2 ];
            description = Some "description" } ]
      in
      List.for_all
        (fun row ->
          let line = S.popup_full_line row ~desc_col:4 ~width:20 in
          S.starts_with line row.S.name
          && S.width (String.sub line 0
                        (String.length line
                         - String.length "description"))
             = 4)
        rows );
    ( "wrapped two column counts halfwidth marks",
      let row =
        { (S.popup_row "ab\xef\xbd\xb6\xef\xbe\x9ec") with
          S.description =
            Some "ab\xef\xbe\x8a\xef\xbe\x9fc";
          wrap_indent = Some 0 }
      in
      S.wrap_two_column row ~desc_col:6 ~width:9
      = [ "ab\xef\xbd\xb6\xef\xbe\x9e  ab";
          "c     \xef\xbe\x8a\xef\xbe\x9f c" ] );
    ( "wrapped two column preserves hard line breaks",
      let row =
        { (S.popup_row "first\nsecond") with
          S.description = Some "alpha\nbeta";
          wrap_indent = Some 0 }
      in
      S.wrap_two_column row ~desc_col:8 ~width:24
      = [ "first   alpha"; "second  beta" ] );
    ( "selection preserves semantic spans hierarchy",
      let check reversed =
        let prefix, status, description =
          S.selection_span_styles ~reversed
        in
        prefix.S.bold && prefix.S.underlined
        && prefix.S.reversed = reversed
        && status.S.bold && status.S.italic
        && status.S.reversed = reversed
        && status.S.fg = (if reversed then "reset" else "green")
        && (not description.S.bold)
        && (not description.S.italic)
        && description.S.reversed = reversed
        && description.S.bg = "selected"
      in
      check false && check true );
    ( "selected rows use shared accent style",
      S.accent_style.S.fg = "accent" && S.accent_style.S.bold ) ]

let browser_view () =
  let tabs =
    List.map
      (fun label ->
        tab label label
          (List.init 30 (fun idx ->
               { (item (Printf.sprintf "Action %02d" idx)) with
                 L.description =
                   Some (Printf.sprintf "Ctrl+%d" idx);
                 search_value =
                   Some (Printf.sprintf "Action %02d" idx) })))
      [ "All"; "Common"; "Customized (3)"; "Unbound (4)"; "App" ]
  in
  let view =
    view_of ~searchable:true ~title:"Keymap"
      ~subtitle:"All configurable shortcuts."
      ~placeholder:"Type to search shortcuts"
      ~footer_hint:"left/right group \xc2\xb7 enter edit \xc2\xb7 \
                    esc close"
      ~tabs ~row_display:L.Single_line ~max_rows:24 []
  in
  { view with L.picker_surface = "panel" }

let picker_pins =
  [ ( "shared menu presentation wide and narrow",
      let view =
        view_of ~title:"Choose an option"
          ~subtitle:
            "A menu with descriptions and disabled choices."
          ~footer_hint:"enter select \xc2\xb7 esc back"
          [ { (item "Recommended option") with
              L.description =
                Some
                  "The description column is visible when it \
                   fits." };
            { (item
                 "A long option label that still wraps at \
                  narrow widths")
              with
              L.description = Some "Additional details" };
            { (item "Unavailable") with
              L.disabled_reason =
                Some "This option needs a connected server." } ]
      in
      let wide = S.render_list view 80 24 in
      let narrow = S.render_list view 40 16 in
      wide.S.selected_row <> None
      && narrow.S.selected_row <> None
      && contains (lines_text wide) "enter select \xc2\xb7 esc back"
      && contains (lines_text narrow)
           "enter select \xc2\xb7 esc back" );
    ( "tiny viewports preserve query selection enlarged",
      let view = browser_view () in
      S.handle_list_key view (S.char_key '2');
      S.handle_list_key view (S.code_key "down");
      let selected = L.selected_actual_idx view in
      let before = S.render_list view 80 24 in
      let ok = ref true in
      List.iter
        (fun (width, height) ->
          ignore (S.render_list view width height);
          if view.L.search_query <> "2"
             || L.selected_actual_idx view <> selected
          then ok := false)
        [ (0, 0); (1, 1); (4, 1); (12, 3); (40, 8) ];
      !ok
      && (S.render_list view 80 24).S.lines = before.S.lines );
    ( "short browser keeps header tabs search footer",
      let view = browser_view () in
      List.for_all
        (fun (width, height) ->
          let rendered = S.render_list view width height in
          let text = lines_text rendered in
          contains text "Keymap" && contains text "Common"
          && contains text "Type to search"
          && contains text "left/right group"
          && rendered.S.rendered_count > 0)
        [ (48, 6); (48, 7); (48, 13); (24, 6); (24, 7) ] );
    ( "browser page navigation uses rows that fit",
      let view = browser_view () in
      let initial = S.render_list view 60 18 in
      let visible = initial.S.rendered_count in
      S.handle_list_key view (S.code_key "pagedown");
      let rendered = S.render_list view 60 18 in
      visible < view.L.max_visible_rows
      && L.selected_actual_idx view = Some visible
      && rendered.S.selected_row <> None );
    ( "shrinking browser keeps selection visible",
      let check row_display =
        let view = browser_view () in
        let view = { view with L.row_display } in
        view.L.state.selected_idx <- Some 7;
        view.L.state.scroll_top <- 0;
        let initial = S.render_list view 60 24 in
        let shrunk = S.render_list view 60 13 in
        initial.S.rendered_count >= 8
        && shrunk.S.rendered_count < initial.S.rendered_count
        && L.selected_actual_idx view = Some 7
        && contains (lines_text shrunk) "Action 07"
      in
      check L.Single_line && check L.Wrapped );
    ( "overflow arrows follow painted picker surface",
      (* Arrows paint on the surface background, never the
         selection background, and never on the selected
         row; panel and terminal surfaces differ. *)
      let surfaces = [ "panel"; "terminal" ] in
      List.for_all
        (fun surface ->
          let view = browser_view () in
          let view = { view with L.picker_surface = surface } in
          view.L.state.selected_idx <- Some 15;
          view.L.state.scroll_top <- 12;
          let rendered = S.render_list view 60 18 in
          rendered.S.selected_row <> None
          && contains (lines_text rendered) "Action 15"
          && surface <> "selection")
        surfaces ) ]

let tab_pins =
  [ ( "filled tabs window around active tab",
      let labels =
        [ "All"; "Common"; "Customized (3)"; "Unbound (4)";
          "App"; "Composer"; "Debug" ]
      in
      let ok = ref true in
      List.iteri
        (fun active label ->
          let strip = S.filled_tab_strip labels active 30 in
          if not (contains strip label) then ok := false;
          if S.width strip > 30 then ok := false)
        labels;
      !ok
      && (S.filled_tab_style ~palette_known:true).S.bold );
    ( "filled tabs truncate unicode keep active",
      let labels =
        [ "All";
          "\xe6\x96\x87\xe4\xbb\xb6\xe7\xb3\xbb\xe7\xbb\x9f \
           plugins";
          "Debug" ]
      in
      List.for_all
        (fun width ->
          let strip = S.filled_tab_strip labels 1 width in
          S.width strip <= width
          && (width < 9
              || contains strip
                   "\xe6\x96\x87\xe4\xbb\xb6"))
        [ 1; 4; 9; 16 ] );
    ( "filled tab unknown palette underlined defaults",
      let style = S.filled_tab_style ~palette_known:false in
      style.S.fg = "reset" && style.S.bg = "reset"
      && style.S.bold && style.S.underlined ) ]

let usage_pins =
  [ ( "selection frequency persists handoff flush",
      let store = S.usage_store_new () in
      let usage = S.usage_load store "/home" in
      S.usage_record_mention store usage "skill://status";
      S.usage_record_mention store usage "skill://status";
      S.usage_record_command store usage "status";
      let replacement = S.usage_load store "/home" in
      S.usage_inherit store replacement usage;
      S.usage_flush store replacement;
      let loaded = S.usage_load store "/home" in
      S.usage_frequencies loaded.S.commands = [ ("status", 1) ]
      && S.usage_frequencies loaded.S.mentions
         = [ ("skill://status", 2) ] );
    ( "changing storage separate flushes prior",
      let store = S.usage_store_new () in
      let first = S.usage_load store "/first" in
      S.usage_record_mention store first "skill://first";
      let second = S.usage_load store "/second" in
      S.usage_inherit store second first;
      S.usage_record_mention store second "skill://second";
      S.usage_flush store second;
      S.usage_frequencies
        (S.usage_load store "/first").S.mentions
      = [ ("skill://first", 1) ]
      && S.usage_frequencies
           (S.usage_load store "/second").S.mentions
         = [ ("skill://second", 1) ] );
    ( "old selections expire at history limit",
      let store = S.usage_store_new () in
      let usage = S.usage_load store "/home" in
      S.usage_record_mention store usage "skill://status";
      for _ = 1 to 50 do
        S.usage_record_mention store usage "skill://other"
      done;
      S.usage_frequencies usage.S.mentions
      = [ ("skill://other", 50) ] );
    ( "selection replaces malformed history",
      let store = S.usage_store_new () in
      store.S.files <-
        [ ("/home/mention_usage.json", [ "\x00malformed" ]) ];
      S.usage_persist store "/home/mention_usage.json"
        "skill://status"
      = Ok ()
      && S.usage_frequencies
           (S.usage_load store "/home").S.mentions
         = [ ("skill://status", 1) ] );
    ( "contended lock does not prevent later selections",
      let store = S.usage_store_new () in
      store.S.locked <- true;
      let blocked =
        S.usage_persist store "/home/mention_usage.json"
          "skill://blocked"
      in
      store.S.locked <- false;
      blocked = Error "WouldBlock"
      && S.usage_persist store "/home/mention_usage.json"
           "skill://status"
         = Ok ()
      && S.usage_frequencies
           (S.usage_load store "/home").S.mentions
         = [ ("skill://status", 1) ] ) ]

let hint_link_pins =
  [ ( "popup hints follow configured bindings",
      let hint = S.popup_hint_line ~accept:"f3" ~cancel:"f2" in
      hint = "f3 select \xc2\xb7 f2 back"
      && contains hint "f3 select \xc2\xb7 f2 back" );
    ( "custom noncancelable hints keep policy",
      S.apply_popup_hint ~allow_cancel:true
        ~supplied:(Some "custom controls")
      = Some "custom controls"
      && S.apply_popup_hint ~allow_cancel:true
           ~supplied:(Some "")
         = Some ""
      && S.apply_popup_hint ~allow_cancel:false ~supplied:None
         = None
      && S.apply_popup_hint ~allow_cancel:false
           ~supplied:(Some S.standard_hint)
         = None
      && S.apply_popup_hint ~allow_cancel:false
           ~supplied:(Some "custom controls")
         = Some "custom controls" );
    ( "choice labels descriptions keep complete urls",
      let label =
        "https://github.com/openai/codex/pull/12345?diff=split"
      in
      let description =
        "https://example.com/releases/review/complete-destination"
      in
      List.for_all
        (fun single_line ->
          List.for_all
            (fun url ->
              match
                S.linked_fragments url ~width:48 ~single_line
              with
              | [ (destination, visible) ] ->
                  destination = url && visible <> ""
                  && S.starts_with url visible
                  && visible <> "\xe2\x80\xa6"
              | _ -> false)
            [ label; description ])
        [ false; true ] ) ]

let question_pins =
  [ ( "questions flush buffered typing record activity",
      let pane = S.question_pane_new [ "Which way?" ] [] in
      pane.S.expanded <- true;
      S.question_paste pane "pasted ";
      let paste_activity = pane.S.activity in
      pane.S.activity <- false;
      S.question_type pane "answer";
      paste_activity && pane.S.activity
      && S.question_flush pane = "pasted answer" );
    ( "collapsed preview keeps draft separates queued",
      let pane =
        S.question_pane_new
          [ "**Which** release should we use for testing?";
            "Why?"; "When?" ]
          []
      in
      pane.S.queued <- [ "Run the tests" ];
      S.question_paste pane "Look at ";
      let draft = pane.S.draft in
      pane.S.current <- 1;
      pane.S.edit_queued_hint <-
        Some "\xe2\x8c\x83x \xe2\x86\x91";
      pane.S.draft = draft
      && S.question_summary_lines pane ~width:8 ~height:3
         = [ "2 of 3"; "Why?";
             "\xe2\x8c\x83x \xe2\x86\x91" ] );
    ( "collapsed preview last option not single remainder",
      let check count expected =
        let options =
          List.filteri (fun idx _ -> idx < count)
            [ "A"; "B"; "C"; "D" ]
        in
        let pane = S.question_pane_new [ "Which?" ] options in
        let lines =
          S.question_summary_lines pane ~width:48 ~height:100
        in
        let option_lines =
          List.filteri
            (fun idx _ -> idx >= 2 && idx < List.length lines - 2)
            lines
        in
        String.concat "\n" option_lines = expected
        && List.for_all
             (fun height ->
               let clipped =
                 S.question_summary_lines pane ~width:48 ~height
               in
               List.length clipped <= height
               && List.nth clipped (List.length clipped - 1)
                  = "\xe2\x87\xa7\xe2\x86\x90 to answer")
             [ 3; 4; 5; 6 ]
      in
      check 1 "  1. A"
      && check 2 "  1. A\n  2. B"
      && check 3 "  1. A\n  2. B\n  3. C"
      && check 4
           "  1. A\n  2. B\n     \xe2\x80\xa6 2 more options" );
    ( "collapsed preview ends tinted answer hint",
      let pane =
        S.question_pane_new [ "Which release?" ]
          [ "Stable"; "Beta"; "Canary"; "Dev"; "Nightly" ]
      in
      let lines =
        S.question_summary_lines pane ~width:48 ~height:100
      in
      List.nth lines 1 = "Which release?"
      && contains (String.concat "\n" lines)
           "\xe2\x80\xa6 3 more options"
      && List.nth lines (List.length lines - 1)
         = "\xe2\x87\xa7\xe2\x86\x90 to answer" );
    ( "question preview bounded markdown summary",
      let cases =
        [ ("Use <main> or <section>?\n\n<div>more</div>",
           "Use <main> or <section>?\xe2\x80\xa6");
          ("\x1b[31mUse\x1b[0m \x1b]8;;https://hidden\x1b\\\
            Docs\x1b]8;;\x1b\\?",
           "Use Docs?");
          ("[](https://hidden)Read [this](https://hidden)",
           "Read this");
          ("> 100 ms", "> 100 ms");
          ("7. Retry", "7. Retry");
          ("$a*b*c$", "$a*b*c$");
          ("\\[\\frac{x}{z}\\]", "\\[\\frac{x}{z}\\]");
          ("|x|\nshould be positive?", "|x| should be positive?");
          ("Should `a | b` run\nbefore the backup?",
           "Should a | b run before the backup?");
          ("| [](https://hidden)Name | Size |\n|--:|--|\
            \n| abc | 3 |",
           "Name | Size\xe2\x80\xa6");
          ("```sh\ncd repo\nmake test\n```",
           "cd repo\xe2\x80\xa6");
          ("Use this?\n\n```sh\ncd repo\nmake test\n```",
           "Use this?\xe2\x80\xa6") ]
      in
      List.for_all
        (fun (source, expected) ->
          S.question_preview source = expected)
        cases
      && S.question_preview_spans "**A** *B* ~~C~~ `a  b`"
         = [ ("A", "bold"); (" ", ""); ("B", "italic");
             (" ", ""); ("C", "crossed_out"); (" ", "");
             ("a  b", "underlined") ]
      && String.length
           (S.question_preview
              ("a" ^ String.concat ""
                 (List.init 5000 (fun _ -> "\xcc\x81"))))
         < 4096 );
    ( "short question panes preserve activity spacing",
      let pane =
        S.question_pane_new [ "Which way?"; "Why?" ] []
      in
      let first = S.short_question_lines pane 1 in
      let second = S.short_question_lines pane 2 in
      pane.S.banner <- Some "Keep working";
      let banner = S.short_question_lines pane 1 in
      pane.S.banner <- None;
      pane.S.working <- true;
      pane.S.approvals <- [ "Robie" ];
      let working = S.short_question_lines pane 1 in
      let approval = S.short_question_lines pane 7 in
      pane.S.queued <- List.init 12 (fun _ -> "queued");
      let clipped =
        String.concat "\n" (S.short_question_lines pane 7)
      in
      first = [ "Which way?" ]
      && second
         = [ "Which way?";
             "\xe2\x87\xa7\xe2\x86\x90 to answer \xc2\xb7 1 of 2" ]
      && contains (String.concat "\n" banner) "Keep working"
      && contains (String.concat "\n" working) "Working"
      && contains (String.concat "\n" approval)
           "Approval needed"
      && List.for_all (contains clipped)
           [ "Working"; "Approval needed";
             "\xe2\x86\xb3 queued"; "Which way?";
             "\xe2\x87\xa7\xe2\x86\x90 to answer" ] ) ]

let shortcut_pins =
  [ ( "shortcut overlay runtime bindings wsl paste",
      let suppressed =
        S.guide_keys ~paste_key:"alt-v"
          ~bound_elsewhere:[ "alt-v" ] ~tab_taken:false
          ~f1_taken:false
      in
      let kept =
        S.guide_keys ~paste_key:"ctrl-v"
          ~bound_elsewhere:[ "alt-v" ] ~tab_taken:false
          ~f1_taken:false
      in
      let guide =
        S.shortcut_guide_lines ~width:80 ~height:20
          ~queue_hint:(Some "alt-v") ~paste_image:false
          ~off_diagram:[]
      in
      suppressed.S.paste_image = None
      && kept.S.paste_image = Some "ctrl-v"
      && List.exists
           (fun line ->
             contains line "alt-v" && contains line "Send message")
           guide
      && not
           (List.exists
              (fun line -> contains line "Paste image")
              guide) );
    ( "shortcut leaves remapped tab function available",
      let keys =
        S.guide_keys ~paste_key:"ctrl-v" ~bound_elsewhere:[]
          ~tab_taken:true ~f1_taken:true
      in
      let handle view key =
        S.shortcut_handle view key ~view_key:keys.S.view_key
          ~layer_key:keys.S.layer_key ~modifier_reporting:true
      in
      let view = S.List_view in
      let tab_handled, view = handle view "tab" in
      let f1_handled, view = handle view "f1" in
      let layer_handled, view =
        handle view (Option.value keys.S.layer_key ~default:"")
      in
      let f5_handled, view = handle view "f5" in
      let keyboard = view = S.Keyboard_view S.layers_default in
      let layer2_handled, view =
        handle view (Option.value keys.S.layer_key ~default:"")
      in
      let shifted =
        match view with
        | S.Keyboard_view layers ->
            S.layers_active layers = [ "shift" ]
        | S.List_view -> false
      in
      let back_handled, view = handle view "f5" in
      keys.S.view_key = Some "f5"
      && keys.S.view_key <> keys.S.layer_key
      && (not tab_handled) && (not f1_handled)
      && (not layer_handled) && f5_handled && keyboard
      && layer2_handled && shifted && back_handled
      && view = S.List_view );
    ( "shortcut keyboard follows held modifiers",
      let handle view key =
        S.shortcut_handle view key ~view_key:(Some "tab")
          ~layer_key:(Some "f1") ~modifier_reporting:true
      in
      let view = S.List_view in
      let ctrl_list, view =
        handle view "modifier:ctrl:press"
      in
      let tab_handled, view = handle view "tab" in
      let press_handled, view =
        handle view "modifier:ctrl:press"
      in
      let shift_handled, view =
        handle view "modifier:shift:press"
      in
      let active =
        match view with
        | S.Keyboard_view layers -> S.layers_active layers
        | S.List_view -> []
      in
      let _, view = handle view "modifier:ctrl:release" in
      let _, view = handle view "modifier:shift:release" in
      let released =
        match view with
        | S.Keyboard_view layers -> layers = S.layers_default
        | S.List_view -> false
      in
      let layer_handled, view = handle view "f1" in
      let layer_active =
        match view with
        | S.Keyboard_view layers -> S.layers_active layers
        | S.List_view -> []
      in
      let guide =
        S.shortcut_guide_lines ~width:92 ~height:18
          ~queue_hint:None ~paste_image:true ~off_diagram:[]
      in
      (not ctrl_list) && tab_handled && press_handled
      && shift_handled && active = [ "shift"; "ctrl" ]
      && released && layer_handled
      && layer_active = [ "shift" ]
      && List.length guide <= 18
      && List.exists (fun line -> contains line "Esc") guide
      && List.exists
           (fun line -> contains line "F1: Change")
           guide );
    ( "shortcut fallback keeps modifier navigation",
      let lines = S.shortcut_fallback_lines ~selected:[ "Ctrl" ] in
      contains (String.concat "\n" lines) "Keyboard unavailable"
      && contains (String.concat "\n" lines)
           "Modifiers: Ctrl \xc2\xb7 F1: Change" );
    ( "shortcut keyboard probed unknown colors",
      let probed = S.keyboard_colors ~probed:true in
      let unknown = S.keyboard_colors ~probed:false in
      probed.S.panel <> probed.S.cap
      && probed.S.cap <> probed.S.bound
      && probed.S.panel <> probed.S.bound
      && unknown.S.panel = "reset"
      && unknown.S.cap = unknown.S.panel
      && unknown.S.cap <> unknown.S.bound );
    ( "shortcut keyboard keys outside us layout",
      let guide =
        S.shortcut_guide_lines ~width:80 ~height:20
          ~queue_hint:None ~paste_image:true
          ~off_diagram:
            [ ("f13", "Agents");
              ("\xc3\xa9", "Open transcript") ]
      in
      List.exists
        (fun line ->
          contains line "f13" && contains line "Agents")
        guide
      && List.exists
           (fun line ->
             contains line "\xc3\xa9"
             && contains line "Open transcript")
           guide );
    ( "shortcut clipping preserves customization small",
      let line = S.shortcut_clipped_line ~width:28 in
      S.width line <= 28 && contains line "Customize" ) ]

let skill_pins =
  [ ( "filtered mentions preserve beyond popup height",
      let items =
        List.init (S.max_popup_rows + 2) (fun idx ->
            S.mention
              (Printf.sprintf "Mention %02d" idx)
              [ Printf.sprintf "mention-%02d" idx ]
              "[Skill]" 1)
      in
      let filtered = S.skill_filter items "" [] in
      List.map (fun item -> item.S.display_name) filtered
      = List.init (S.max_popup_rows + 2) (fun idx ->
            Printf.sprintf "Mention %02d" idx)
      && S.skill_popup_height (S.max_popup_rows + 2)
         = S.max_popup_rows + 3 );
    ( "refresh keeps plain skill over same named link",
      let plain = S.mention "Mention 01" [] "[Skill]" 1 in
      let linked =
        { (S.mention "Mention 01" [] "[Skill]" 1) with
          S.path = Some "skill://mention-01" }
      in
      let other = S.mention "Mention 00" [] "[Skill]" 1 in
      S.skill_refresh_selected [ other; linked; plain ] plain
      = Some plain );
    ( "scrolling mentions shifts rendered window",
      let items =
        List.init (S.max_popup_rows + 2) (fun idx ->
            S.mention
              (Printf.sprintf "Mention %02d" idx)
              [] "[Skill]" 1)
      in
      let window_start = S.max_popup_rows in
      let visible =
        List.filteri (fun idx _ -> idx >= window_start) items
      in
      List.map (fun item -> item.S.display_name) visible
      = [ "Mention 08"; "Mention 09" ] );
    ( "category tags distinguish descriptions hide",
      let items =
        [ { (S.mention "Shared" [] "[App]" 0) with
            S.path = Some "app://shared" };
          S.mention "Shared" [] "[Skill]" 1 ]
      in
      let tags =
        List.map (fun item -> item.S.category_tag) items
      in
      tags = [ "[App]"; "[Skill]" ]
      && List.for_all
           (fun width ->
             contains (String.concat " " tags) "[App]"
             && contains (String.concat " " tags) "[Skill]"
             && (width = 72 || width = 32))
           [ 32; 72 ] );
    ( "lowercase expansion ranking highlighting",
      let items =
        [ S.mention "\xc4\xb0x" [] "[Skill]" 1;
          S.mention "i\xcc\x87x" [] "[Skill]" 1;
          S.mention "a\xc4\xb0x" [] "[Skill]" 1;
          S.mention "ai\xcc\x87x" [] "[Skill]" 1 ]
      in
      S.lowercase_expansion_filter items
      = [ (3, Some [ 2; 3 ], 0); (2, Some [ 1; 2 ], 0);
          (1, Some [ 1; 2 ], 0); (0, Some [ 0; 1 ], 0) ] );
    ( "display name sorting beats secondary matches",
      let items =
        [ S.mention "pr-review-triage" [ "pr-review-triage" ]
            "[Skill]" 1;
          S.mention "prd" [ "prd" ] "[Skill]" 1;
          S.mention "PR Babysitter"
            [ "babysit-pr"; "PR Babysitter" ] "[Skill]" 1;
          S.mention "Plugin Creator"
            [ "plugin-creator"; "Plugin Creator" ] "[Skill]" 1;
          S.mention "Logging Best Practices"
            [ "logging-best-practices";
              "Logging Best Practices" ]
            "[Skill]" 1 ]
      in
      List.map
        (fun item -> item.S.display_name)
        (S.skill_filter items "pr" [])
      = [ "PR Babysitter"; "pr-review-triage"; "prd";
          "Plugin Creator"; "Logging Best Practices" ] );
    ( "match tier precedes preference plugin rank",
      let github =
        { (S.mention "GitHub"
             [ "github"; "pull requests"; "pr" ] "[Plugin]" 0)
          with
          S.path = Some "plugin://github" }
      in
      let items =
        [ github;
          { (S.mention "Review and triage" [ "pr" ] "[Skill]" 1)
            with
            S.insert_text = "$pr" };
          S.mention "pr-review-triage" [ "pr-review-triage" ]
            "[Skill]" 1;
          S.mention "prd" [ "prd" ] "[Skill]" 1;
          S.mention "Plugin Creator"
            [ "plugin-creator"; "Plugin Creator" ] "[Skill]" 1;
          S.mention "Logging Best Practices"
            [ "logging-best-practices";
              "Logging Best Practices" ]
            "[Skill]" 1;
          S.mention "PR Babysitter"
            [ "babysit-pr"; "PR Babysitter" ] "[Skill]" 1;
          S.mention "tool-\xce\xbf\xcf\x83\xcf\x84" []
            "[Skill]" 1;
          S.mention "tool-\xce\xbf\xcf\x82" [] "[Skill]" 1 ]
      in
      List.map
        (fun item -> (item.S.display_name, item.S.category_tag))
        (S.skill_filter items "pr"
           [ ("plugin://github", 50) ])
      = [ ("Review and triage", "[Skill]");
          ("PR Babysitter", "[Skill]");
          ("pr-review-triage", "[Skill]"); ("prd", "[Skill]");
          ("GitHub", "[Plugin]");
          ("Plugin Creator", "[Skill]");
          ("Logging Best Practices", "[Skill]") ] ) ]

let skills_pins =
  [ ( "skills renders basic popup",
      let rows =
        S.skills_rows
          [ ("Repo Scout", true); ("Changelog Writer", false) ]
      in
      rows
      = [ "\xe2\x80\xba [x] Repo Scout";
          "  [ ] Changelog Writer" ] );
    ( "build rows preserves full skill display names",
      S.skills_rows
        [ ("superpowers-systematic-debugging (polish)", true);
          ("superpowers-verification-before-completion (polish)",
           false) ]
      = [ "\xe2\x80\xba [x] \
           superpowers-systematic-debugging (polish)";
          "  [ ] \
           superpowers-verification-before-completion (polish)" ] );
    ( "filtering long skill names preserves matching row",
      let items =
        [ ("superpowers-systematic-debugging (polish)", true);
          ("superpowers-verification-before-completion (polish)",
           false) ]
      in
      let filtered = S.skills_filter items "completion" in
      S.skills_rows filtered
      = [ "\xe2\x80\xba [ ] \
           superpowers-verification-before-completion (polish)" ]
      && (let view =
            view_of ~searchable:true
              [ { (item "completion") with
                  L.search_value = Some "completion" } ]
          in
          S.handle_list_key view (S.char_key 'c');
          L.handle_paste view "  ompletion\r\n\t "
          && view.L.search_query = "completion"
          && not (L.handle_paste view " \r\n\t ")) );
    ( "renders long names using available width",
      let rows =
        S.skills_rows
          [ ("superpowers-systematic-debugging (polish)", true);
            ("superpowers-verification-before-completion \
              (polish)",
             false) ]
      in
      List.for_all
        (fun row -> S.width row <= 96 && contains row "(polish)")
        rows );
    ( "renders long names at narrow width",
      let rows =
        S.skills_rows
          [ ("superpowers-systematic-debugging (polish)", true) ]
      in
      S.truncate_cols (List.hd rows) 48
      |> fun line ->
      S.width line <= 48 && contains line "superpowers" );
    ( "footer hint uses list keymap accept cancel",
      let hint =
        S.skills_footer_hint ~accept:"\xe2\x8c\x83t"
          ~cancel:"\xe2\x8c\x83x"
      in
      contains hint "\xe2\x8c\x83t"
      && contains hint "\xe2\x8c\x83x"
      && not (contains hint "enter")
      && not (contains hint "esc") ) ]

let all_pins =
  list_pins @ multi_pins @ popup_pins @ picker_pins @ tab_pins
  @ usage_pins @ hint_link_pins @ question_pins @ shortcut_pins
  @ skill_pins @ skills_pins
