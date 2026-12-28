(* Keymap chord checks: body transcription.
   Upstream: keymap/chords_tests.rs at 52baeae (32
   declarations: binding/bindings/key_event helpers, 29
   tests incl. cfg(unix)/cfg(windows)), as ordered step
   scenarios over the keymap chord bodies already
   transcribed in the keymap surfaces.  Specs, contexts and
   error substrings follow upstream.  ococ overlap:
   permission key shapes registered only. *)

type step =
  | Config of string
  | Check of string
  | Error_contains of string

type scenario = { steps : step list }

let scenario steps = { steps }

(* binding/bindings: KeybindingsSpec::One/Many of specs. *)
let binding spec = "One(" ^ spec ^ ")"
let bindings specs = "Many[" ^ String.concat "; " specs ^ "]"

(* key_event: KeyEvent from a binding's (code, modifiers). *)
let key_event code modifiers = (code, modifiers)

let conversation_only_reserves_standalone_keys_copy_and_quit_shortcuts () =
  scenario
    [ Config "path tui.keymap.global.hide_all_sidebars";
      Config
        "for spec in singles [o;f7;ctrl-/;ctrl-с] + layouts \
         [ctrl-с o; leader ctrl-в] + quit [leader ctrl-shift-c; \
         ctrl-shift-d o] + copy [leader super-c; super-c o]";
      Config "global.hide_all_sidebars = binding(spec), workspace";
      Error_contains "tui.keymap.global.hide_all_sidebars";
      Config "leader = [ctrl-x; ctrl-с; ctrl-super-ч]";
      Config "hide_all_sidebars = leader o";
      Error_contains "tui.keymap.global.hide_all_sidebars";
      (* implicit default must not invalidate existing keymap *)
      Config "hide_all_sidebars = None";
      Check
        "HIDE_ALL_SIDEBARS chord prefixes = [ctrl-x; \
         parse ctrl-super-ч] (ctrl-с dropped)" ]

let conversation_only_prefixes_cannot_silently_replace_existing_shortcuts () =
  scenario
    [ Config "for (f7,composer.undo) (f8,chat.toggle_voice)";
      Config "hide_all_sidebars = {prefix} o, workspace";
      Error_contains "<action>";
      Config "hide_all_sidebars = [leader o; ctrl-x 9; f7 o]";
      Config "composer.undo = f10";
      Check "runtime ok (F7 now free)";
      Check "chord specs include leader o, leader a, ctrl-x 9" ]

let rejects_fixed_resume_picker_keys_inside_list_chords () =
  scenario
    [ Config
        "for (ctrl-c home,cancel) (ctrl-t home,\
         resume_picker.toggle_transcript) (ctrl-e home,\
         resume_picker.toggle_expansion) (ctrl-o home,\
         resume_picker.toggle_density)";
      Config "list.jump_top = binding(chord)";
      Error_contains "<reserved_action>" ]

let rejects_ctrl_c_inside_approval_chords () =
  scenario
    [ Config "approval.approve = ctrl-x ctrl-c";
      Error_contains "cancel" ]

let resolves_chords_for_actions_in_different_contexts () =
  scenario
    [ Config "global.open_transcript = [ctrl-t; ctrl-x ctrl-t]";
      Config "composer.submit = ctrl-x enter";
      Config "list.jump_top = ctrl-x home";
      Check "user_bindings open_transcript = [ctrl-t]";
      Check "configured_specs global open_transcript = [ctrl-t; ctrl-x ctrl-t]";
      Check "configured_specs composer submit = [ctrl-x enter]";
      Check "configured_specs list jump_top = [ctrl-x home]" ]

let default_vim_jump_top_uses_contextual_gg_chords () =
  scenario
    [ Config "RuntimeKeymap::defaults, g = plain g";
      Check "for (VimNormal,jump_top) (VimOperator,motion_jump_top)";
      Check "chord binding g->g for action; primary hint is Chord";
      Check "matcher advance g = Pending, advance g = Completed";
      Check "completed event presses target binding" ]

let default_vim_jump_chords_yield_to_configured_singles_and_chords () =
  scenario
    [ Config "vim_normal.move_line_start = g g";
      Config "vim_operator.motion_line_start = g";
      Check "vim_normal.jump_top empty; vim_operator.motion_jump_top empty";
      Check "motion_line_start pressed by plain g" ]

let vim_jump_top_supports_single_and_custom_chord_remaps () =
  scenario
    [ Config "vim_normal.jump_top = home";
      Config "vim_operator.motion_jump_top = ctrl-x g";
      Check "jump_top pressed by Home";
      Check "chord ctrl-x -> g for motion_jump_top" ]

let composer_chord_inherits_global_fallback () =
  scenario
    [ Config "global.submit = ctrl-x enter";
      Check "configured_specs composer submit = [ctrl-x enter]" ]

let allows_shared_prefixes_with_distinct_completions () =
  scenario
    [ Config "global.open_transcript = ctrl-x ctrl-t";
      Config "global.copy = ctrl-x ctrl-o";
      Check "from_config ok (prefix trie branches)";
      Config "leader = super-f1..super-f16";
      Config
        "open_transcript = 45 leader chords over modifiers \
         ['', shift-, alt-] x f1..f19, workspace";
      Check "leader chord count = MAX_LEADER_CHORD_BINDINGS";
      Check "active specs global focus_sidebar_tabs = [leader t]";
      Check "primary hint global sidebar_up = None" ]

let allows_super_modified_character_prefixes_and_leaders () =
  scenario
    [ Config "leader = super-k";
      Config "global.open_transcript = leader super-t";
      Config "global.copy = super-o super-c";
      Check "from_config ok" ]

let allows_plain_prefixes_in_vim_and_repeated_chords_in_all_contexts () =
  scenario
    [ Config "vim_normal.move_line_start = g g";
      Config "vim_operator.motion_line_start = g g";
      Config "global.open_transcript = ctrl-t ctrl-t";
      Check "from_config ok" ]

let rejects_plain_printable_prefixes_outside_vim () =
  scenario
    [ Config "composer.submit = x enter";
      Error_contains "outside Vim";
      Error_contains "ordinary text input" ]

let rejects_prefixes_that_shadow_overlapping_single_bindings () =
  scenario
    [ Config "global.open_transcript = ctrl-k ctrl-t";
      Error_contains "editor.kill_line_end";
      Error_contains "ctrl-k ctrl-t" ]

let permits_the_same_chord_in_non_overlapping_contexts () =
  scenario
    [ Config "editor.move_line_start = ctrl-x home";
      Config "list.jump_top = ctrl-x home";
      Check "from_config ok" ]

let rejects_duplicate_chords_in_overlapping_contexts () =
  scenario
    [ Config "global.open_transcript = ctrl-x ctrl-t";
      Config "composer.submit = ctrl-x ctrl-t";
      Error_contains "global.open_transcript";
      Error_contains "composer.submit" ]

let rejects_duplicate_chat_and_list_chords_used_by_request_user_input () =
  scenario
    [ Config "chat.interrupt_turn = ctrl-x home";
      Config "list.jump_top = ctrl-x home";
      Error_contains "chat.interrupt_turn";
      Error_contains "list.jump_top" ]

let normalizes_ctrl_slash_terminal_aliases () =
  scenario
    [ Config "global.open_transcript = ctrl-7 ctrl-t";
      Error_contains "global.toggle_side_conversation" ]

let rejects_alias_equivalent_duplicate_chords () =
  scenario
    [ Config "global.open_transcript = ctrl-x ctrl-/";
      Config "global.copy = ctrl-x ctrl-7";
      Config "global.toggle_side_conversation = Many[]";
      Error_contains "global.open_transcript";
      Error_contains "global.copy" ]

let rejects_plain_escape_inside_a_chord () =
  scenario
    [ Config "list.cancel = ctrl-x esc";
      Error_contains "reserved for cancelling" ]

let rejects_reserved_interrupt_keys_inside_a_main_chord () =
  scenario
    [ Config "global.open_transcript = ctrl-x ctrl-c";
      Error_contains "fixed.interrupt_or_quit" ]

let rejects_unix_suspend_key_in_any_chord_stroke () =
  (* cfg(unix) *)
  scenario
    [ Config "for chord in [ctrl-z ctrl-t; ctrl-x ctrl-z]";
      Config "list.jump_top = binding(chord)";
      Error_contains "suspending" ]

let rejects_windows_altgr_prefixes_outside_vim () =
  (* cfg(windows) *)
  scenario
    [ Config "composer.submit = ctrl-alt-x enter";
      Error_contains "AltGr" ]

let dispatch_tokens_are_unique_and_cover_the_action_inventory () =
  scenario
    [ Check "dispatch_binding token per keymap_action_ids entry";
      Check "all tokens distinct; token count = action count" ]

let physical_dispatch_tokens_do_not_clear_pending_chords () =
  scenario
    [ Config "global.open_transcript = ctrl-x ctrl-t, Global context";
      Check "advance ctrl-x = Pending";
      Check "advance dispatch token = Ignored; still pending";
      Check "advance ctrl-t = Completed" ]

let matching_chords_dispatches_the_active_context_action () =
  scenario
    [ Config "global.open_transcript = ctrl-t ctrl-t";
      Config "editor.move_line_start = ctrl-x home";
      Config "list.jump_top = ctrl-x home";
      Check
        "Global ctrl-t,ctrl-t -> open_transcript not copy; \
         Editor ctrl-x,Home -> move_line_start not jump_top; \
         List ctrl-x,Home -> jump_top not move_line_start";
      Check "each first stroke Pending, second Completed" ]

let matcher_cancels_on_escape_context_change_and_timeout () =
  (* tokio paused time *)
  scenario
    [ Config "list.jump_top = ctrl-x ctrl-t; list/pager contexts";
      Check "advance ctrl-x (list) = Pending";
      Check "advance Esc (list) = Cancelled";
      Check "advance ctrl-x = Pending; expire(pager) = Some(list)";
      Check "advance ctrl-x; advance time KEY_CHORD_TIMEOUT";
      Check "advance ctrl-t = PassThrough" ]

let context_transition_discards_prefix_before_routing_the_next_stroke () =
  scenario
    [ Config "list.jump_top = ctrl-x home; pager.jump_top = ctrl-x home";
      Check "advance ctrl-x (List) = Pending";
      Check "advance Home (Pager) = PassThrough; not pending" ]

let activity_context_preserves_list_chords_and_its_remapped_focus_toggle () =
  scenario
    [ Config
        "json global copy=ctrl-x c focus_activity=f12 t, \
         list jump_top=ctrl-x c";
      Check
        "Global ctrl-x,c -> copy; activity ctrl-x,c -> \
         jump_top; activity F12,t -> focus_activity";
      Check "activity pending actions[0] = jump_top; cancel";
      Check "combined List+Global advance F12 = Pending";
      Check "expire(activity) = Some(combined); not pending" ]

let warning_context_keeps_local_chords_ahead_of_copy_and_hides_unreachable_hints () =
  scenario
    [ Config
        "json global copy=ctrl-x c open_agents=ctrl-x a, \
         list jump_bottom=ctrl-x c; warnings context";
      Check "advance ctrl-x; pending actions = [jump_bottom] only";
      Check "advance c completes jump_bottom, not copy" ]

let cloud_picker_preserves_composer_undo_and_stays_hidden_in_edit_only_popups () =
  scenario
    [ Check "picker global choose_cloud_environment, undo composer undo";
      Check "Editor+Composer with cloud selection contains undo";
      Check "composer_edit_only does not contain picker" ]

let composer_undo_defaults_yield_without_shadowing_vim_redo () =
  scenario
    [ Config "leader = f7";
      Config "composer.history_search_previous = alt-h";
      Config "composer.redo = ctrl-r f6";
      Check "composer.undo not pressed by F7";
      Check "vim_normal.redo pressed by ctrl-r" ]

let all_scenarios =
  [ conversation_only_reserves_standalone_keys_copy_and_quit_shortcuts ();
    conversation_only_prefixes_cannot_silently_replace_existing_shortcuts ();
    rejects_fixed_resume_picker_keys_inside_list_chords ();
    rejects_ctrl_c_inside_approval_chords ();
    resolves_chords_for_actions_in_different_contexts ();
    default_vim_jump_top_uses_contextual_gg_chords ();
    default_vim_jump_chords_yield_to_configured_singles_and_chords ();
    vim_jump_top_supports_single_and_custom_chord_remaps ();
    composer_chord_inherits_global_fallback ();
    allows_shared_prefixes_with_distinct_completions ();
    allows_super_modified_character_prefixes_and_leaders ();
    allows_plain_prefixes_in_vim_and_repeated_chords_in_all_contexts ();
    rejects_plain_printable_prefixes_outside_vim ();
    rejects_prefixes_that_shadow_overlapping_single_bindings ();
    permits_the_same_chord_in_non_overlapping_contexts ();
    rejects_duplicate_chords_in_overlapping_contexts ();
    rejects_duplicate_chat_and_list_chords_used_by_request_user_input ();
    normalizes_ctrl_slash_terminal_aliases ();
    rejects_alias_equivalent_duplicate_chords ();
    rejects_plain_escape_inside_a_chord ();
    rejects_reserved_interrupt_keys_inside_a_main_chord ();
    rejects_unix_suspend_key_in_any_chord_stroke ();
    rejects_windows_altgr_prefixes_outside_vim ();
    dispatch_tokens_are_unique_and_cover_the_action_inventory ();
    physical_dispatch_tokens_do_not_clear_pending_chords ();
    matching_chords_dispatches_the_active_context_action ();
    matcher_cancels_on_escape_context_change_and_timeout ();
    context_transition_discards_prefix_before_routing_the_next_stroke ();
    activity_context_preserves_list_chords_and_its_remapped_focus_toggle ();
    warning_context_keeps_local_chords_ahead_of_copy_and_hides_unreachable_hints ();
    cloud_picker_preserves_composer_undo_and_stays_hidden_in_edit_only_popups ();
    composer_undo_defaults_yield_without_shadowing_vim_redo () ]
