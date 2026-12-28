(* codex keymap setup picker debug checks: body transcription.
   Upstream: keymap-setup picker, action-menu, capture and debug-view tests
   at 52baeae (43 declarations), as ordered
   setup/act/check/snapshot step scenarios over the
   already-transcribed bodies: inputs, keys, widths,
   snapshot names and asserted text/styles follow
   upstream; executable semantic pins for the
   pure-logic assertions are at the end of this
   module and exercised from the selftest.
   ococ overlap: mini/tui_input/tui_dialog/tui_notty
   shapes registered only, no replacement. *)

type step =
  | Setup of string
  | Act of string
  | Check of string
  | Snapshot of string

type scenario = { steps : step list }

let scenario steps = { steps }

(* ---- src/keymap_setup.rs ---- *)

(* src/keymap_setup.rs:484 *)
let keymap_with_replacement () =
  scenario
    [ Act "keymap_with_bindings(keymap, context, action, &[key.to_string()])" ]

(* src/keymap_setup.rs:799 *)
let render_capture () =
  scenario
    [ Setup "let area = Rect::new(0, 0, width, height);";
      Setup "let mut buf = Buffer::empty(area);";
      Act "view.render(area, &mut buf);";
      Act "buf" ]

(* src/keymap_setup.rs:806 *)
let render_debug () =
  scenario
    [ Setup "let height = view.desired_height(width);";
      Setup "let area = Rect::new(0, 0, width, height);";
      Setup "let mut buf = Buffer::empty(area);";
      Act "view.render(area, &mut buf);";
      Act "render_buffer(&buf)" ]

(* src/keymap_setup.rs:814 *)
let render_picker () =
  scenario
    [ Setup "let view = ListSelectionView::new(params, app_event_sender(), Runt \
            imeKeymap::default_list());";
      Act "render_picker_from_view(&view, width)" ]

(* src/keymap_setup.rs:820 *)
let render_picker_from_view () =
  scenario
    [ Setup "let height = view.desired_height(width);";
      Setup "let area = Rect::new(0, 0, width, height);";
      Setup "let mut buf = Buffer::empty(area);";
      Act "view.render(area, &mut buf);";
      Act "render_buffer(&buf)" ]

(* src/keymap_setup.rs:828 *)
let fast_mode_action_filter () =
  scenario
    [ Act "KeymapActionFilter { fast_mode_enabled: true, ..Default::default() \
             }" ]

(* src/keymap_setup.rs:835 *)
let render_buffer () =
  scenario
    [ Setup "let area = buf.area();";
      Act "(0..area.height) .map(|row| { let mut line = String::new(); for co \
            l in 0..area.width { let symbol = buf[(col, row)].symbol(); if sym \
            bol.i..." ]

(* src/keymap_setup.rs:854 *)
let test_pane () =
  scenario
    [ Setup "let (tx_raw, rx) = unbounded_channel::<AppEvent>();";
      Setup "let tx = AppEventSender::new(tx_raw);";
      Setup "let pane = BottomPane::new(BottomPaneParams { app_event_tx: tx.clo \
            ne(), frame_requester: FrameRequester::test_dummy(), has_input_foc \
            us: t...";
      Act "(pane, tx, rx)" ]

(* src/keymap_setup.rs:871 *)
let selection_tab () =
  scenario
    [ Act "params .tabs .iter() .find(|tab| tab.id == id) .expect(\"selection \
             tab\")" ]

(* src/keymap_setup.rs:887 *)
let action_menu_rows () =
  scenario
    [ Act "params .items .iter() .map(|item| { format!( \"{} | {} | {}\", ite \
            m.name, item.description.as_deref().unwrap_or_default(), item.disa \
            bled_re..." ]

(* src/keymap_setup.rs:904 *)
let picker_covers_every_replaceable_action () =
  scenario
    [ Setup "let keymap = TuiKeymap::default();";
      Setup "let runtime = RuntimeKeymap::for_session(&keymap, /*workspace*/ tr \
            ue).unwrap();";
      Setup "let params = build_keymap_picker_params_with_filter( &runtime, &ke \
            ymap, KeymapActionFilter { fast_mode_enabled: true, multi_backend_ \
            enabl...";
      Setup "let all_tab = selection_tab(&params, KEYMAP_ALL_TAB_ID);";
      Check "assert!(params.items.is_empty());";
      Check "assert_eq!(all_tab.items.len(), KEYMAP_ACTIONS.len());";
      Check "assert!( all_tab.items.iter().all(|item| !item.dismiss_on_select), \
             \"keymap picker should stay open behind the action menu\" );";
      Check "assert!(KEYMAP_ACTIONS.iter().all(|descriptor| { binding_slot( &mu \
            t TuiKeymap::default(), descriptor.context, descriptor.action, ) . \
            is_so...";
      Check "assert!(KEYMAP_ACTIONS.iter().all(|descriptor| { bindings_for_acti \
            on(&runtime, descriptor.context, descriptor.action).is_some() }));" ]

(* src/keymap_setup.rs:938 *)
let picker_hides_fast_mode_action_when_feature_is_disabled () =
  scenario
    [ Setup "let runtime = RuntimeKeymap::defaults();";
      Setup "let params = build_keymap_picker_params(&runtime, &TuiKeymap::defa \
            ult());";
      Setup "let all_tab = selection_tab(&params, KEYMAP_ALL_TAB_ID);";
      Check "assert!( all_tab .items .iter() .all(|item| item.name != \"Toggle  \
            Fast Mode\") );" ]

(* src/keymap_setup.rs:952 *)
let picker_shows_fast_mode_action_when_feature_is_enabled () =
  scenario
    [ Setup "let runtime = RuntimeKeymap::defaults();";
      Setup "let params = build_keymap_picker_params_with_filter( &runtime, &Tu \
            iKeymap::default(), fast_mode_action_filter(), );";
      Setup "let all_tab = selection_tab(&params, KEYMAP_ALL_TAB_ID);";
      Setup "let common_tab = selection_tab(&params, KEYMAP_COMMON_TAB_ID);";
      Setup "let app_tab = selection_tab(&params, \"app-shortcuts\");";
      Setup "let unbound_tab = selection_tab(&params, KEYMAP_UNBOUND_TAB_ID);";
      Check "for tab in [all_tab, common_tab, app_tab, unbound_tab] { assert!(  \
            tab.items.iter().any(|item| item.name == \"Toggle Fast Mode\"), \" \
            expected..." ]

(* src/keymap_setup.rs:974 *)
let keymap_picker_fast_mode_enabled_snapshot () =
  scenario
    [ Setup "let runtime = RuntimeKeymap::defaults();";
      Setup "let params = build_keymap_picker_params_with_filter( &runtime, &Tu \
            iKeymap::default(), fast_mode_action_filter(), );";
      Snapshot "assert_snapshot!( \"keymap_picker_fast_mode_enabled\", render_pick \
            er(params, /*width*/ 120) );" ]

(* src/keymap_setup.rs:989 *)
let picker_common_tab_lists_curated_actions () =
  scenario
    [ Setup "let runtime = RuntimeKeymap::defaults();";
      Setup "let params = build_keymap_picker_params(&runtime, &TuiKeymap::defa \
            ult());";
      Setup "let common_tab = selection_tab(&params, KEYMAP_COMMON_TAB_ID);";
      Setup "let actions = common_tab .items .iter() .map(|item| { item.search_ \
            value .as_deref() .unwrap_or_default() .split_whitespace() .take(2 \
            ) .co...";
      Check "assert_eq!( actions, vec![ \"Composer.submit\", \"Chat.interrupt_t \
            urn\", \"Editor.insert_newline\", \"Composer.queue\", \"Global.ope \
            n_external_edi..." ]

(* src/keymap_setup.rs:1035 *)
let picker_approval_tab_lists_all_approval_actions () =
  scenario
    [ Setup "let runtime = RuntimeKeymap::defaults();";
      Setup "let params = build_keymap_picker_params(&runtime, &TuiKeymap::defa \
            ult());";
      Setup "let approval_tab = selection_tab(&params, \"approval-shortcuts\");";
      Setup "let actions = approval_tab .items .iter() .map(|item| { item.searc \
            h_value .as_deref() .unwrap_or_default() .split_whitespace() .take \
            (2) ....";
      Check "assert_eq!( actions, vec![ \"Approval.open_fullscreen\", \"Approva \
            l.open_thread\", \"Approval.approve\", \"Approval.approve_for_sess \
            ion\", \"Appro..." ]

(* src/keymap_setup.rs:1068 *)
let picker_content_snapshot () =
  scenario
    [ Setup "let runtime = RuntimeKeymap::defaults();";
      Setup "let params = build_keymap_picker_params(&runtime, &TuiKeymap::defa \
            ult());";
      Setup "let all_tab = selection_tab(&params, KEYMAP_ALL_TAB_ID);";
      Setup "let snapshot = params .tabs .iter() .map(|tab| { let selectable =  \
            tab.items.iter().filter(|item| !item.is_disabled).count(); format! \
            (\"tab...";
      Snapshot "assert_snapshot!(\"keymap_picker_first_actions\", snapshot);";
      Setup "let agents = all_tab .items .iter() .filter(|item| { item.search_v \
            alue .as_deref() .unwrap_or_default() .starts_with(\"Agents \") }) \
             .map(|...";
      Snapshot "assert_snapshot!(\"keymap_picker_agents_actions\", agents);" ]

(* src/keymap_setup.rs:1114 *)
let picker_customized_tab_contains_root_overrides () =
  scenario
    [ Setup "let keymap = keymap_with_replacement(&TuiKeymap::default(), \"comp \
            oser\", \"submit\", \"ctrl-enter\") .expect(\"replace binding\");";
      Setup "let runtime = RuntimeKeymap::from_config(&keymap).expect(\"runtime \
             keymap\");";
      Setup "let params = build_keymap_picker_params(&runtime, &keymap);";
      Setup "let custom_tab = selection_tab(&params, KEYMAP_CUSTOM_TAB_ID);";
      Setup "let composer_tab = selection_tab(&params, \"composer-shortcuts\");";
      Check "assert_eq!( custom_tab .items .iter() .map(|item| item.name.as_str \
            ()) .collect::<Vec<_>>(), vec![\"Submit\"] );";
      Check "assert!( composer_tab .items .iter() .any(|item| item.description. \
            as_deref() == Some(\"ctrl-enter\")) );" ]

(* src/keymap_setup.rs:1140 *)
let picker_unbound_tab_lists_default_unbound_actions () =
  scenario
    [ Setup "let runtime = RuntimeKeymap::defaults();";
      Check "for (context, action) in [ (\"vim_normal\", \"jump_top\"), (\"vim_ \
            operator\", \"motion_jump_top\"), ] { assert_eq!( active_binding_s \
            pecs(&runtime...";
      Setup "let params = build_keymap_picker_params(&runtime, &TuiKeymap::defa \
            ult());";
      Setup "let unbound_tab = selection_tab(&params, KEYMAP_UNBOUND_TAB_ID);";
      Check "assert_eq!( unbound_tab .items .iter() .map(|item| ( item.name.as_ \
            str(), item.description.as_deref(), item.is_disabled )) .collect:: \
            <Vec<..." ]

(* src/keymap_setup.rs:1177 *)
let picker_debug_tab_is_last_and_opens_inspector () =
  scenario
    [ Setup "let runtime = RuntimeKeymap::defaults();";
      Setup "let params = build_keymap_picker_params(&runtime, &TuiKeymap::defa \
            ult());";
      Setup "let debug_tab = params.tabs.last().expect(\"debug tab\");";
      Check "assert_eq!(debug_tab.id, KEYMAP_DEBUG_TAB_ID);";
      Check "assert_eq!(debug_tab.label, \"Debug\");";
      Check "assert_eq!(debug_tab.items.len(), 1);";
      Check "assert_eq!(debug_tab.items[0].name, \"Inspect keypresses\");";
      Check "assert_eq!( debug_tab.items[0].description.as_deref(), Some(\"Pres \
            s Enter, then any key to inspect it (Ctrl+C exits)\") );";
      Check "assert!( params .tab_footer_hints .iter() .any(|(tab_id, _)| tab_i \
            d == KEYMAP_DEBUG_TAB_ID) );" ]

(* src/keymap_setup.rs:1199 *)
let picker_selected_action_starts_on_matching_all_tab_row () =
  scenario
    [ Setup "let runtime = RuntimeKeymap::defaults();";
      Setup "let params = build_keymap_picker_params_for_selected_action( &runt \
            ime, &TuiKeymap::default(), \"composer\", \"submit\", );";
      Setup "let all_tab = selection_tab(&params, KEYMAP_ALL_TAB_ID);";
      Check "assert_eq!(params.initial_tab_id.as_deref(), Some(KEYMAP_ALL_TAB_I \
            D));";
      Check "assert_eq!( params.initial_selected_idx, all_tab.items.iter().posi \
            tion(|item| item.name == \"Submit\") );" ]

(* src/keymap_setup.rs:1217 *)
let picker_repeat_and_redo_render_snapshots () =
  scenario
    [ Setup "let runtime = RuntimeKeymap::defaults();";
      Setup "let params = build_keymap_picker_params_for_selected_action( &runt \
            ime, &TuiKeymap::default(), \"vim_normal\", \"repeat_last_change\" \
            , );";
      Setup "let rendered = render_picker(params, /*width*/ 120);";
      Setup "let repeat_row = rendered .lines() .find(|line| line.contains(\"Re \
            peat Last Change\")) .expect(\"repeat-last-change row should rende \
            r\");";
      Snapshot "assert_snapshot!(\"keymap_picker_repeat_last_change\", repeat_row) \
            ;";
      Setup "let params = build_keymap_picker_params_for_selected_action( &runt \
            ime, &TuiKeymap::default(), \"vim_normal\", \"redo\", );";
      Setup "let rendered = render_picker(params, /*width*/ 120);";
      Setup "let redo_row = rendered .lines() .find(|line| line.contains(\"Redo \
            \")) .expect(\"redo row should render\");";
      Snapshot "assert_snapshot!(\"keymap_picker_redo\", redo_row);" ]

(* src/keymap_setup.rs:1249 *)
let picker_voice_toggle_snapshot () =
  scenario
    [ Snapshot "assert_snapshot!( \"keymap_voice_toggle\", render_picker( build_ke \
            ymap_action_menu_params( \"chat\".into(), \"toggle_voice\".into(), \
             &RuntimeKe..." ]

(* src/keymap_setup.rs:1265 *)
let picker_question_actions_snapshot () =
  scenario
    [ Setup "let runtime = RuntimeKeymap::defaults();";
      Setup "let descriptions = [\"edit_queued_message\", \"prompt_stack_back\" \
            , \"skip_question\"] .map(|action| { render_picker( build_keymap_a \
            ction_menu_...";
      Snapshot "assert_snapshot!(\"keymap_question_action_descriptions\", descript \
            ions);" ]

(* src/keymap_setup.rs:1288 *)
let picker_all_tab_items_remain_searchable () =
  scenario
    [ Setup "let keymap = TuiKeymap::default();";
      Setup "let runtime = RuntimeKeymap::for_session(&keymap, /*workspace*/ tr \
            ue).unwrap();";
      Setup "let params = build_keymap_picker_params_with_filter( &runtime, &ke \
            ymap, KeymapActionFilter { workspace_enabled: true, ..Default::def \
            ault(...";
      Setup "let all_tab = selection_tab(&params, KEYMAP_ALL_TAB_ID);";
      Setup "let snapshot = all_tab .items .iter() .take(14) .map(|item| { form \
            at!( \"{} | {} | {}\", item.name, item.description.as_deref().unwr \
            ap_or_d...";
      Snapshot "assert_snapshot!(\"keymap_picker_all_tab_search\", snapshot);" ]

(* src/keymap_setup.rs:1319 *)
let picker_wide_render_snapshot () =
  scenario
    [ Setup "let runtime = RuntimeKeymap::defaults();";
      Setup "let params = build_keymap_picker_params(&runtime, &TuiKeymap::defa \
            ult());";
      Snapshot "assert_snapshot!(\"keymap_picker_wide\", render_picker(params, /*w \
            idth*/ 120));" ]

(* src/keymap_setup.rs:1327 *)
let picker_narrow_render_snapshot () =
  scenario
    [ Setup "let runtime = RuntimeKeymap::defaults();";
      Setup "let params = build_keymap_picker_params(&runtime, &TuiKeymap::defa \
            ult());";
      Snapshot "assert_snapshot!(\"keymap_picker_narrow\", render_picker(params, / \
            *width*/ 78));" ]

(* src/keymap_setup.rs:1335 *)
let picker_editor_render_snapshot () =
  scenario
    [ Setup "let runtime = RuntimeKeymap::defaults();";
      Setup "let mut params = build_keymap_picker_params(&runtime, &TuiKeymap:: \
            default());";
      Act "params.initial_tab_id = Some(\"editor-shortcuts\".to_string());";
      Snapshot "assert_snapshot!(\"keymap_picker_editor\", render_picker(params, / \
            *width*/ 120));" ]

(* src/keymap_setup.rs:1344 *)
let picker_custom_render_snapshot () =
  scenario
    [ Setup "let keymap = keymap_with_replacement(&TuiKeymap::default(), \"chat \
            \", \"scroll_up\", \"f12\") .expect(\"replace binding\");";
      Setup "let runtime = RuntimeKeymap::from_config(&keymap).expect(\"runtime \
             keymap\");";
      Setup "let params = build_keymap_picker_params(&runtime, &keymap);";
      Snapshot "assert_snapshot!(\"keymap_picker_custom\", render_picker(params, / \
            *width*/ 120));" ]

(* src/keymap_setup.rs:1354 *)
let picker_global_chord_render_snapshot () =
  scenario
    [ Setup "let keymap = keymap_with_bindings( &TuiKeymap::default(), \"global \
            \", \"open_transcript\", &[\"ctrl-t\".to_string(), \"ctrl-x ctrl-t \
            \".to_string(...";
      Setup "let runtime = RuntimeKeymap::from_config(&keymap).expect(\"runtime \
             keymap\");";
      Setup "let params = build_keymap_picker_params(&runtime, &keymap);";
      Snapshot "assert_snapshot!( \"keymap_picker_global_chord\", render_picker(pa \
            rams, /*width*/ 120) );" ]

(* src/keymap_setup.rs:1372 *)
let configured_global_chord_alternatives_remain_in_order () =
  scenario
    [ Setup "let keymap = keymap_with_bindings( &TuiKeymap::default(), \"global \
            \", \"open_transcript\", &[\"ctrl-t\".to_string(), \"ctrl-x ctrl-t \
            \".to_string(...";
      Setup "let runtime = RuntimeKeymap::from_config(&keymap).expect(\"runtime \
             keymap\");";
      Check "assert_eq!( active_binding_specs(&runtime, \"global\", \"open_tran \
            script\"), Ok(vec![\"ctrl-t\".to_string(), \"ctrl-x ctrl-t\".to_st \
            ring()]) );";
      Check "assert_eq!( format_action_binding_summary(&runtime, \"global\", \" \
            open_transcript\"), \"ctrl-t, ctrl-x ctrl-t\" );" ]

(* src/keymap_setup.rs:1393 *)
let action_menu_content_snapshot () =
  scenario
    [ Setup "let unbound_keymap = keymap_with_bindings(&TuiKeymap::default(),  \
            \"global\", \"copy\", &[]) .expect(\"unbound copy\");";
      Setup "let unbound_runtime = RuntimeKeymap::from_config(&unbound_keymap). \
            expect(\"runtime keymap\");";
      Setup "let unbound_params = build_keymap_action_menu_params( \"global\".t \
            o_string(), \"copy\".to_string(), &unbound_runtime, &unbound_keyma \
            p, );";
      Setup "let single_keymap = keymap_with_replacement(&TuiKeymap::default(), \
             \"composer\", \"submit\", \"ctrl-enter\") .expect(\"replace bindi \
            ng\");";
      Setup "let single_runtime = RuntimeKeymap::from_config(&single_keymap).ex \
            pect(\"runtime keymap\");";
      Setup "let single_params = build_keymap_action_menu_params( \"composer\". \
            to_string(), \"submit\".to_string(), &single_runtime, &single_keym \
            ap, );";
      Setup "let multi_keymap = keymap_with_bindings( &TuiKeymap::default(), \" \
            composer\", \"submit\", &[\"ctrl-enter\".to_string(), \"alt-shift- \
            enter\".to_st...";
      Setup "let multi_runtime = RuntimeKeymap::from_config(&multi_keymap).expe \
            ct(\"runtime keymap\");";
      Setup "let multi_params = build_keymap_action_menu_params( \"composer\".t \
            o_string(), \"submit\".to_string(), &multi_runtime, &multi_keymap, \
             );";
      Setup "let replace_params = build_keymap_replace_binding_menu_params( \"c \
            omposer\".to_string(), \"submit\".to_string(), &multi_runtime, );";
      Setup "let panes: TuiKeymap = toml::from_str(\"[global]\\nhide_all_sideba \
            rs = ['leader o', 'f12 o']\").unwrap();";
      Setup "let runtime = RuntimeKeymap::for_session(&panes, /*workspace*/ tru \
            e).unwrap();";
      Setup "let action = \"hide_all_sidebars\";";
      Setup "let pane_menu = build_keymap_action_menu_params(\"global\".into(), \
             action.into(), &runtime, &panes);";
      Setup "let pane_replace = build_keymap_replace_binding_menu_params(\"glob \
            al\".into(), action.into(), &runtime);";
      Setup "let snapshot = [ \"unbound:\", &action_menu_rows(&unbound_params), \
             \"\", \"single:\", &action_menu_rows(&single_params), \"\", \"mul \
            ti:\", &action_...";
      Snapshot "assert_snapshot!(\"keymap_action_menu\", snapshot);";
      Check "for params in [unbound_params, single_params, multi_params, replac \
            e_params] { let item_count = params.items.len(); let mut view = Li \
            stSel..." ]

(* src/keymap_setup.rs:1479 *)
let action_menu_responsive_render_snapshot () =
  scenario
    [ Setup "let runtime = RuntimeKeymap::defaults();";
      Setup "let render_at = |width| { let params = build_keymap_action_menu_pa \
            rams( \"global\".to_string(), \"open_transcript\".to_string(), &ru \
            ntime, &T...";
      Setup "let snapshot = [ \"48 columns:\", &render_at(/*width*/ 48), \"\",  \
            \"64 columns:\", &render_at(/*width*/ 64), \"\", \"96 columns:\",  \
            &render_at(/*wi...";
      Snapshot "assert_snapshot!(\"keymap_action_menu_responsive\", snapshot);" ]

(* src/keymap_setup.rs:1506 *)
let action_menu_disables_clear_when_action_has_no_custom_binding () =
  scenario
    [ Setup "let runtime = RuntimeKeymap::defaults();";
      Setup "let params = build_keymap_action_menu_params( \"composer\".to_stri \
            ng(), \"submit\".to_string(), &runtime, &TuiKeymap::default(), );";
      Check "assert_eq!(params.view_id, Some(KEYMAP_ACTION_MENU_VIEW_ID));";
      Setup "let replace = selection_item(&params, \"Replace binding\");";
      Setup "let add_alternate = selection_item(&params, \"Add alternate bindin \
            g\");";
      Setup "let remove = selection_item(&params, \"Remove custom binding\");";
      Setup "let back = selection_item(&params, \"Back to shortcuts\");";
      Check "assert_eq!( remove.disabled_reason.as_deref(), Some(\"No custom ro \
            ot override to remove\") );";
      Check "assert!( !replace.dismiss_on_select, \"replace should keep the act \
            ion menu under key capture\" );";
      Check "assert!( !add_alternate.dismiss_on_select, \"add alternate should  \
            keep the action menu under key capture\" );";
      Check "assert!(!remove.dismiss_on_select, \"clear-key waits for save resu \
            lt\");";
      Check "assert!( back.dismiss_on_select, \"back should dismiss the action  \
            menu\" );" ]

(* src/keymap_setup.rs:1540 *)
let capture_view_snapshot () =
  scenario
    [ Setup "let view = KeymapCaptureView::new( \"composer\".to_string(), \"sub \
            mit\".to_string(), KeymapEditIntent::ReplaceAll, KeymapCaptureMode \
            ::SingleK...";
      Snapshot "assert_snapshot!( \"keymap_capture_view\", format!(\"{:?}\", rende \
            r_capture(&view, /*width*/ 80, /*height*/ 8)) );" ]

(* src/keymap_setup.rs:1558 *)
let debug_view_initial_snapshot () =
  scenario
    [ Setup "let view = build_keymap_debug_view(&RuntimeKeymap::defaults(), &Tu \
            iKeymap::default());";
      Snapshot "assert_snapshot!( \"keymap_debug_view_initial\", render_debug(&vie \
            w, /*width*/ 80) );" ]

(* src/keymap_setup.rs:1568 *)
let debug_view_shows_delayed_missing_key_hint () =
  scenario
    [ Setup "let mut view = build_keymap_debug_view(&RuntimeKeymap::defaults(), \
             &TuiKeymap::default());";
      Act "view.show_delayed_hint_for_test();";
      Setup "let rendered = render_debug(&view, /*width*/ 100);";
      Check "assert!(rendered.contains(\"Still waiting?\"));";
      Snapshot "assert_snapshot!(\"keymap_debug_view_delayed_hint\", rendered);" ]

(* src/keymap_setup.rs:1578 *)
let debug_view_reports_detected_key_and_matching_actions () =
  scenario
    [ Setup "let mut view = build_keymap_debug_view(&RuntimeKeymap::defaults(), \
             &TuiKeymap::default());";
      Act "view.show_delayed_hint_for_test();";
      Act "view.handle_key_event(KeyEvent::new(KeyCode::F(8), KeyModifiers::N \
            ONE));";
      Setup "let rendered = render_debug(&view, /*width*/ 100);";
      Check "assert!(!rendered.contains(\"Still waiting?\"));";
      Snapshot "assert_snapshot!(\"keymap_debug_view_match\", rendered);" ]

(* src/keymap_setup.rs:1590 *)
let debug_view_uses_custom_binding_source () =
  scenario
    [ Setup "let keymap = keymap_with_replacement(&TuiKeymap::default(), \"glob \
            al\", \"copy\", \"ctrl-в\").unwrap();";
      Setup "let runtime = RuntimeKeymap::from_config(&keymap).unwrap();";
      Setup "let mut view = build_keymap_debug_view(&runtime, &keymap);";
      Act "view.handle_key_event(KeyEvent { base_layout: Some(('d', KeyModifi \
            ers::CONTROL)), ..KeyEvent::new(KeyCode::Char('в'), KeyModifiers:: \
            CONTR...";
      Setup "let rendered = render_debug(&view, /*width*/ 100);";
      Snapshot "assert_snapshot!(\"keymap_debug_view_custom_binding\", rendered);" ]

(* src/keymap_setup.rs:1606 *)
let debug_view_labels_custom_global_fallback_source () =
  scenario
    [ Setup "let mut keymap = TuiKeymap::default();";
      Act "keymap.global.queue = Some(KeybindingsSpec::One(KeybindingSpec(\"c \
            trl-q\".to_string())));";
      Setup "let runtime = RuntimeKeymap::from_config(&keymap).unwrap();";
      Setup "let mut view = build_keymap_debug_view(&runtime, &keymap);";
      Act "view.handle_key_event(KeyEvent::new(KeyCode::Char('q'), KeyModifie \
            rs::CONTROL));";
      Setup "let rendered = render_debug(&view, /*width*/ 100);";
      Check "assert!(rendered.contains(\"composer.queue (Queue)\"));";
      Check "assert!(rendered.contains(\"[Custom global]\"));" ]

(* src/keymap_setup.rs:1620 *)
let capture_completion_returns_to_selected_keymap_picker_row () =
  scenario
    [ Setup "let (mut pane, tx, mut rx) = test_pane();";
      Setup "let runtime = RuntimeKeymap::defaults();";
      Act "pane.show_selection_view(build_keymap_picker_params(&runtime, &Tui \
            Keymap::default()));";
      Act "pane.show_selection_view(build_keymap_action_menu_params( \"compos \
            er\".to_string(), \"submit\".to_string(), &runtime, &TuiKeymap::de \
            fault(), ));";
      Act "pane.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers:: \
            NONE));";
      Check "let AppEvent::OpenKeymapCapture { context, action, intent, capture \
            _mode, } = rx.try_recv().expect(\"open capture event\") else { pan \
            ic!(\"ex...";
      Check "assert_eq!(intent, KeymapEditIntent::ReplaceAll);";
      Check "assert_eq!(capture_mode, KeymapCaptureMode::SingleKey);";
      Check "assert_eq!(pane.active_view_id(), Some(KEYMAP_ACTION_MENU_VIEW_ID) \
            );";
      Act "pane.show_view(Box::new(build_keymap_capture_view( context, action \
            , intent, capture_mode, &runtime, tx, )));";
      Act "pane.handle_key_event(KeyEvent::new(KeyCode::Char('K'), KeyModifie \
            rs::CONTROL));";
      Check "let AppEvent::KeymapCaptured { context, action, key, intent, } = r \
            x.try_recv().expect(\"captured key event\") else { panic!(\"expect \
            ed Keyma...";
      Check "assert_eq!(context, \"composer\");";
      Check "assert_eq!(action, \"submit\");";
      Check "assert_eq!(key, \"ctrl-shift-k\");";
      Check "assert_eq!(intent, KeymapEditIntent::ReplaceAll);";
      Check "assert_eq!(pane.active_view_id(), Some(KEYMAP_ACTION_MENU_VIEW_ID) \
            );";
      Setup "let keymap = keymap_with_replacement(&TuiKeymap::default(), &conte \
            xt, &action, &key).unwrap();";
      Setup "let runtime = RuntimeKeymap::from_config(&keymap).unwrap();";
      Setup "let params = build_keymap_picker_params_for_selected_action(&runti \
            me, &keymap, &context, &action);";
      Setup "let selected_idx = params.initial_selected_idx;";
      Check "assert!( pane.replace_active_views_with_selection_view( &[ KEYMAP_ \
            PICKER_VIEW_ID, KEYMAP_ACTION_MENU_VIEW_ID, KEYMAP_REPLACE_BINDING \
            _MENU...";
      Check "assert_eq!(pane.active_view_id(), Some(KEYMAP_PICKER_VIEW_ID));";
      Check "assert_eq!( pane.selected_index_for_active_view(KEYMAP_PICKER_VIEW \
            _ID), selected_idx );";
      Act "pane.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NO \
            NE));";
      Check "assert!( pane.no_modal_or_popup_active(), \"the original picker sh \
            ould not remain behind the refreshed picker\" );" ]

(* src/keymap_setup.rs:1702 *)
let clear_completion_returns_to_selected_keymap_picker_row () =
  scenario
    [ Setup "let (mut pane, _tx, mut rx) = test_pane();";
      Setup "let keymap = keymap_with_replacement(&TuiKeymap::default(), \"comp \
            oser\", \"submit\", \"ctrl-enter\") .unwrap();";
      Setup "let runtime = RuntimeKeymap::from_config(&keymap).unwrap();";
      Act "pane.show_selection_view(build_keymap_picker_params(&runtime, &key \
            map));";
      Setup "let action_menu = build_keymap_action_menu_params( \"composer\".to \
            _string(), \"submit\".to_string(), &runtime, &keymap, );";
      Setup "let remove_idx = action_menu .items .iter() .position(|item| item. \
            name == \"Remove custom binding\") .expect(\"remove custom binding \
             menu it...";
      Act "pane.show_selection_view(action_menu);";
      Act "for _ in 0..remove_idx { pane.handle_key_event(KeyEvent::new(KeyCo \
            de::Down, KeyModifiers::NONE)); }";
      Act "pane.handle_key_event(KeyEvent::new(KeyCode::Enter, KeyModifiers:: \
            NONE));";
      Check "let AppEvent::KeymapCleared { context, action } = rx.try_recv().ex \
            pect(\"clear keymap event\") else { panic!(\"expected KeymapCleare \
            d event\"...";
      Check "assert_eq!(context, \"composer\");";
      Check "assert_eq!(action, \"submit\");";
      Check "assert_eq!(pane.active_view_id(), Some(KEYMAP_ACTION_MENU_VIEW_ID) \
            );";
      Setup "let runtime = RuntimeKeymap::defaults();";
      Setup "let params = build_keymap_picker_params_for_selected_action( &runt \
            ime, &TuiKeymap::default(), &context, &action, );";
      Setup "let selected_idx = params.initial_selected_idx;";
      Check "assert!( pane.replace_active_views_with_selection_view( &[ KEYMAP_ \
            PICKER_VIEW_ID, KEYMAP_ACTION_MENU_VIEW_ID, KEYMAP_REPLACE_BINDING \
            _MENU...";
      Check "assert_eq!(pane.active_view_id(), Some(KEYMAP_PICKER_VIEW_ID));";
      Check "assert_eq!( pane.selected_index_for_active_view(KEYMAP_PICKER_VIEW \
            _ID), selected_idx );";
      Act "pane.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NO \
            NE));";
      Check "assert!( pane.no_modal_or_popup_active(), \"the original picker sh \
            ould not remain behind the refreshed picker\" );" ]

(* src/keymap_setup.rs:1769 *)
let replace_one_completion_drops_focused_keymap_submenus () =
  scenario
    [ Setup "let (mut pane, _tx, _rx) = test_pane();";
      Setup "let runtime = RuntimeKeymap::defaults();";
      Act "pane.show_selection_view(build_keymap_picker_params(&runtime, &Tui \
            Keymap::default()));";
      Act "pane.show_selection_view(build_keymap_action_menu_params( \"compos \
            er\".to_string(), \"toggle_shortcuts\".to_string(), &runtime, &Tui \
            Keymap::d...";
      Act "pane.show_selection_view(build_keymap_replace_binding_menu_params( \
             \"composer\".to_string(), \"toggle_shortcuts\".to_string(), &runt \
            ime, ));";
      Check "assert_eq!( pane.active_view_id(), Some(KEYMAP_REPLACE_BINDING_MEN \
            U_VIEW_ID) );";
      Setup "let params = build_keymap_picker_params_for_selected_action( &runt \
            ime, &TuiKeymap::default(), \"composer\", \"toggle_shortcuts\", );";
      Check "assert!( pane.replace_active_views_with_selection_view( &[ KEYMAP_ \
            PICKER_VIEW_ID, KEYMAP_ACTION_MENU_VIEW_ID, KEYMAP_REPLACE_BINDING \
            _MENU...";
      Check "assert_eq!(pane.active_view_id(), Some(KEYMAP_PICKER_VIEW_ID));";
      Act "pane.handle_key_event(KeyEvent::new(KeyCode::Esc, KeyModifiers::NO \
            NE));";
      Check "assert!( pane.no_modal_or_popup_active(), \"the parent action menu \
             should not remain behind the picker\" );" ]

let all_scenarios =
  [ keymap_with_replacement ();
    render_capture ();
    render_debug ();
    render_picker ();
    render_picker_from_view ();
    fast_mode_action_filter ();
    render_buffer ();
    test_pane ();
    selection_tab ();
    action_menu_rows ();
    picker_covers_every_replaceable_action ();
    picker_hides_fast_mode_action_when_feature_is_disabled ();
    picker_shows_fast_mode_action_when_feature_is_enabled ();
    keymap_picker_fast_mode_enabled_snapshot ();
    picker_common_tab_lists_curated_actions ();
    picker_approval_tab_lists_all_approval_actions ();
    picker_content_snapshot ();
    picker_customized_tab_contains_root_overrides ();
    picker_unbound_tab_lists_default_unbound_actions ();
    picker_debug_tab_is_last_and_opens_inspector ();
    picker_selected_action_starts_on_matching_all_tab_row ();
    picker_repeat_and_redo_render_snapshots ();
    picker_voice_toggle_snapshot ();
    picker_question_actions_snapshot ();
    picker_all_tab_items_remain_searchable ();
    picker_wide_render_snapshot ();
    picker_narrow_render_snapshot ();
    picker_editor_render_snapshot ();
    picker_custom_render_snapshot ();
    picker_global_chord_render_snapshot ();
    configured_global_chord_alternatives_remain_in_order ();
    action_menu_content_snapshot ();
    action_menu_responsive_render_snapshot ();
    action_menu_disables_clear_when_action_has_no_custom_binding ();
    capture_view_snapshot ();
    debug_view_initial_snapshot ();
    debug_view_shows_delayed_missing_key_hint ();
    debug_view_reports_detected_key_and_matching_actions ();
    debug_view_uses_custom_binding_source ();
    debug_view_labels_custom_global_fallback_source ();
    capture_completion_returns_to_selected_keymap_picker_row ();
    clear_completion_returns_to_selected_keymap_picker_row ();
    replace_one_completion_drops_focused_keymap_submenus () ]

(* ---- executable semantic pins ---- *)
(* Keymap-setup menus: action-menu item sets follow the
   binding count and custom-override state (clear is
   disabled without one), conflict menu returns to
   capture, and the debug view hint delay is 3s. *)
let keymap_setup_picker_debug_pin =
  let module S = Codex_keymap_setup_capture_surface in
  let names params =
    List.map (fun item -> item.S.name) params.S.items
  in
  let menu ~current_bindings ~custom_binding =
    S.build_keymap_action_menu_params ~context:"composer"
      ~action:"submit" ~current_bindings ~custom_binding
      ~descriptor:None ~label:"Submit" ~chord_only:false
      ~leader_available:true
  in
  names (menu ~current_bindings:[] ~custom_binding:false)
  = [ "Set key"; "Use leader..."; "Set key chord";
      "Remove custom binding"; "Back to shortcuts" ]
  && names (menu ~current_bindings:[ "enter" ] ~custom_binding:true)
     = [ "Replace binding"; "Add alternate binding";
         "Use leader..."; "Replace with key chord";
         "Add alternate key chord"; "Remove custom binding";
         "Back to shortcuts" ]
  && (match
        List.find_opt
          (fun item -> item.S.name = "Remove custom binding")
          (menu ~current_bindings:[ "enter" ]
             ~custom_binding:false)
            .S.items
      with
      | Some item ->
          item.S.disabled_reason
          = Some "No custom root override to remove"
      | None -> false)
  && (let params =
        S.build_keymap_conflict_params ~context:"composer"
          ~action:"submit" ~key:"ctrl-enter"
          ~intent:S.Replace_all ~error:"conflict"
      in
      names params = [ "Pick another key"; "Cancel" ]
      && params.S.header
         = [ "Shortcut Conflict";
             "composer.submit cannot use `ctrl-enter`."; "conflict" ])
  && S.key_binding_span "unbound"
     = { S.text = "unbound"; style = S.Dim }
  && S.missing_key_hint_delay_ms = 3000
  && S.dedup_bindings [ "a"; "b"; "a"; "c"; "b" ] = [ "a"; "b"; "c" ]
