(* Vim rich-register composer checks: body transcription.
   Upstream: bottom_pane/chat_composer/vim_register_tests.rs
   at 52baeae (23 registered declarations: rich_composer
   plus 22 tests; key/commands/select helpers included), as
   ordered step scenarios over the composer/vim bodies
   already transcribed in the composer surfaces.  Rich
   payloads are the $skill mention (/original/skill/SKILL.md),
   the /original/photo.png image and a large paste of
   LARGE_PASTE_CHAR_THRESHOLD+1 'z' chars.  Guard order,
   key sequences and asserted counts/text follow upstream.
   ococ overlap: tui_input editor shapes registered only. *)

type step =
  | Commands of string (* vim/normal/insert key chars *)
  | Key of string (* named key, no modifiers *)
  | Ctrl of char
  | Set_text of string
  | Paste of string
  | Attach_image of string
  | Check of string
  | Snapshot of string * int (* name, width *)

type scenario = { steps : step list }

let scenario steps = { steps }

let skill_path = "/original/skill/SKILL.md"
let photo_path = "/original/photo.png"

(* key/commands: handle_key_event with no modifiers, one
   KeyCode::Char per char. *)
let key code = Key code
let commands text = Commands text

(* rich_composer: paste burst off, vim on, $skill mention at
   0..0, photo attached, large paste, popup closed, Esc, 0. *)
let rich_composer () =
  scenario
    [ Check "disable_paste_burst=true vim_enabled=true";
      Check "insert_selected_mention 0..0 $skill /original/skill/SKILL.md";
      Attach_image photo_path;
      Paste "z * (LARGE_PASTE_CHAR_THRESHOLD+1)";
      Check "popups.active=None";
      Key "Esc"; Commands "0" ]

let rich = Check "rich_composer"

(* select: render textarea into 100x4 buffer, mouse Down at
   start, Drag/Up at end on row 0; selection = start..end. *)
let select start_col end_col =
  scenario
    [ Check
        (Printf.sprintf
           "mouse select %d..%d in 100x4, range=Some(%d..%d)"
           start_col end_col start_col end_col) ]

let yank_and_repeated_paste_create_fresh_rich_objects () =
  scenario
    [ rich; Check "original=current_text_with_pending";
      Commands "y$p.";
      Check "text_elements=9";
      Check "local_image_paths=[photo;3]";
      Check "pending_pastes=3 mention_bindings=3";
      Check "all mention paths=/original/skill/SKILL.md";
      Check "z count = original z count * 3";
      Check "distinct text element ids=9" ]

let deleted_rich_register_survives_clear_and_linewise_paste () =
  scenario
    [ rich; Commands "dd";
      Check "local_image_paths=[] pending_pastes=[]";
      Set_text "new"; Commands "p";
      Check "text_with_pending = new\\n{original}";
      Check "local_image_paths=[photo]";
      Check "mention_bindings[0].path=/original/skill/SKILL.md" ]

let composer_handoff_preserves_only_the_live_rich_register () =
  scenario
    [ rich; Commands "y$A"; Ctrl 'y'; Key "Esc"; Commands "yy";
      (* captured Ctrl-Y owns the old generation *)
      Check "previous vim_register.payloads=2";
      Check "new composer: paste burst off, vim on";
      Set_text "new";
      Check "restore_kill_buffer_snapshot(take from previous)";
      Check "vim_register.payloads=1";
      Key "Esc"; Commands "u.";
      Check "current_text=new";
      Commands "p";
      Check "text_with_pending = new\\n{original}";
      Check "text_elements=6 local_image_paths=[photo;2]";
      Check "pending_pastes=2 mention_bindings=2, paths=skill" ]

let insert_yank_and_dot_preserve_rich_payloads () =
  (* for mode in [i; R] *)
  scenario
    [ Check "for mode in [i;R]";
      rich; Commands "d$"; Commands "<mode>"; Ctrl 'y';
      Commands " foo"; Ctrl 'w'; Ctrl 'y'; Key "Esc";
      Check "edited=current_text_with_pending";
      Commands "u"; Ctrl 'r';
      Check "text_with_pending=edited";
      Commands "0.";
      Check "local_image_paths=[photo;2] pending_pastes=2";
      Check "mention_bindings=2, paths=skill";
      Check "foo count = 2 if mode=i else 1" ]

let insert_yank_repeat_keeps_original_text_after_word_deletion () =
  scenario
    [ Check "paste burst off, vim on"; Set_text "foo bar";
      Commands "0y$"; Set_text "_"; Commands "0i";
      Ctrl 'y'; Ctrl 'w'; Key "Esc";
      Check "current_text=foo _";
      Commands "0.";
      Check "current_text=foo foo _";
      Commands "p";
      Check "current_text contains bar" ]

let plain_delete_replaces_rich_register () =
  scenario
    [ rich; Commands "y$"; Set_text "abc"; Commands "0xp";
      Check "current_text=bac";
      Check "text_elements=[] local_image_paths=[] mention_bindings=[]" ]

let rich_paste_renders_unique_image_and_paste_labels () =
  scenario
    [ Check "previous=rich_composer, commands y$";
      rich;
      Check "restore_kill_buffer_snapshot(take from previous)";
      Commands "p";
      Snapshot ("vim_rich_register", 100) ]

let replace_yank_inserts_rich_objects_without_stale_character_recovery () =
  (* for existing_element in [false; true] *)
  scenario
    [ Check "for existing_element in [false;true]";
      rich; Commands "y$"; Set_text "abcdefghij";
      Check "if existing: cursor=0, attach /original/other.png";
      Commands "0R"; Ctrl 'y';
      Check "mention_bindings[0].path=skill";
      Check "local_image_paths = 1 + existing_element";
      Key "Backspace";
      Check "pending_pastes=[]";
      Check "current_text ends with abcdefghij";
      Check "mention_bindings=1" ]

let equal_length_plain_replace_yank_records_dot () =
  scenario
    [ Check "paste burst off, vim on"; Set_text "xyz";
      Commands "0y$"; Set_text "abcdefghi";
      Commands "0R"; Ctrl 'y'; Key "Esc"; Commands "l.";
      Check "current_text=xyzxyzghi" ]

let empty_insert_and_replace_yanks_do_not_replay_a_later_register () =
  (* for mode in [i; R] *)
  scenario
    [ Check "for mode in [i;R]: paste burst off, vim on";
      Commands "<mode>"; Ctrl 'y'; Commands "x"; Key "Esc";
      Commands "0yl.";
      Check "current_text = xx if mode=i else x" ]

let linewise_rich_paste_preserves_the_cursor_on_the_leading_element () =
  (* for image in [false; true]: paste or attach, Esc, 0yyp,
     mark cursor with '|' *)
  scenario
    [ Check "for image in [false;true]: vim on";
      Check "attach photo, else paste z*(threshold+1)";
      Key "Esc"; Commands "0yyp";
      Check "marked = text with | inserted at cursor";
      Snapshot
        ( "[Pasted Content 1001 chars]\n\
           |[Pasted Content 1001 chars] #2\n\n\
           [Image #1]\n|[Image #2]",
          0 ) ]

let yank_replaces_selection_without_recording_pointer_edits () =
  (* for rich in [false;true], mode in [nonvim;i;R] *)
  scenario
    [ Check "for rich in [false;true], mode in [nonvim;i;R]";
      rich;
      Check "if not rich: set_text xyz";
      Commands "0y$";
      Check "copied=current_text_with_pending";
      Set_text "abcdef";
      Check "nonvim: vim off; else commands mode";
      Check "select 1..3"; Ctrl 'y';
      Check "text_with_pending = a{copied}def";
      Check "mention_bindings = rich, local_image_paths = rich";
      Check "if mode<>nonvim: Esc, vim_repeat_actions=None" ]

let normal_dot_clears_pointer_selection_before_each_replay () =
  scenario
    [ rich; Set_text "abcdef"; Commands "0iX"; Key "Esc";
      Check "select 1..3"; Commands ".";
      Check "current_text=XabXcdef";
      Commands ".";
      Check "current_text=XabXXcdef" ]

let plain_replace_yank_preserves_previous_backspace_recovery () =
  scenario
    [ rich; Set_text "xyz"; Commands "0y$";
      Set_text "abcdefghi"; Commands "0RQ"; Ctrl 'y';
      Check "current_text=Qxyzefghi";
      Key "Backspace"; Key "Backspace";
      Key "Backspace"; Key "Backspace";
      Check "current_text=abcdefghi" ]

let linewise_rich_put_fills_empty_composer_and_supports_undo_repeat () =
  scenario
    [ rich;
      Check "original/images/mentions captured";
      (* second delete on empty draft leaves register intact *)
      Commands "ddddp";
      Check "text_with_pending=original, images/mentions restored";
      Check "text_elements=3 cursor=0";
      Commands "u"; Check "current_text empty";
      Commands ".";
      Check "text_with_pending=original, images/mentions restored";
      Snapshot ("vim_linewise_rich_put_into_empty_composer", 80) ]

let counted_rich_delete_is_one_undo_and_repeat_transaction () =
  scenario
    [ rich; Commands "A"; Paste "\nsecond\nthird"; Key "Esc";
      Check "cursor=0; original/images/mentions captured";
      Commands "2dd";
      Check "current_text=third, local_image_paths empty";
      Commands "u";
      Check "text_with_pending=original, images/mentions restored";
      Commands ".";
      Check "current_text=third";
      Snapshot ("vim_counted_line_delete", 80) ]

let count_prefix_does_not_bypass_rich_repeat_reconciliation () =
  (* tokio paused time *)
  scenario
    [ rich; Commands "c$"; Ctrl 'y'; Key "Esc"; Commands "0";
      Check "original/mentions captured, mentions non-empty";
      Commands "2.";
      Check "cursor=0, text_with_pending=original, mentions same";
      Commands "2";
      Check "advance paused time 10s";
      Commands ".";
      Check "text_with_pending=original, mentions same, cursor>0";
      Commands "0.";
      Check "text_with_pending=original, mentions same" ]

let empty_counted_change_enters_insert_and_records_replacement () =
  scenario
    [ Check "paste burst off, vim on"; Key "Esc";
      Commands "2c$X"; Key "Esc";
      Check "current_text=X";
      Commands "u"; Check "current_text empty";
      Commands "."; Check "current_text=X";
      Commands "u2cw";
      Snapshot ("vim_empty_counted_change_insert", 80) ]

let counted_change_preserves_rich_lines_and_trailing_blank_line () =
  scenario
    [ rich;
      Check "rich/images/mentions/pastes captured";
      Commands "A"; Paste "\n\nb"; Key "Esc"; Check "cursor=0";
      Commands "2ccX"; Key "Esc";
      Check "current_text=X\\nb";
      Commands "u";
      Check "text_with_pending = {rich}\\n\\nb";
      Commands ".p";
      Check "text_with_pending = X\\n{rich}\\n\\nb";
      Check "images/mentions/pastes restored" ]

let paste_before_preserves_rich_register_payloads_through_undo_and_repeat () =
  (* for yank in [y$; yy] *)
  scenario
    [ Check "for yank in [y$;yy]";
      rich; Commands "<yank>"; Set_text "destination";
      Commands "0P";
      Check "expected = original\\ndestination if yy else originaldestination";
      Check "text_with_pending=expected";
      Check "local_image_paths=[photo], mention path=skill, pastes=1";
      Commands "u";
      Check "current_text=destination, images empty";
      Commands ".";
      Check "text_with_pending=expected, text_elements=3";
      Check "images/mentions/pastes restored";
      Snapshot ("vim_rich_paste_before", 80) ]

let uppercase_delete_and_substitute_preserve_rich_undo_and_repeat () =
  (* for command in [$X; Snew] *)
  scenario
    [ Check "for command in [$X;Snew]";
      rich;
      Check "original/images/mentions captured";
      Commands "<command>"; Key "Esc";
      Check "edited state captured";
      Commands "u";
      Check "original state restored";
      Commands ".";
      Check "edited state replayed exactly" ]

let internal_snapshot_restores_exact_mention_identity () =
  scenario
    [ Check "vim on";
      Check
        "insert @plugin elements with bindings None, \
         plugin://first, plugin://second (sigil @)";
      Key "Esc"; Commands "0lyl";
      Check "original=snapshot_draft";
      Commands "p";
      Check
        "pasted.mention_bindings = [original[0]; original[0]; \
         original[1]]";
      Commands "u"; Ctrl 'r';
      Check "snapshot_draft=pasted";
      Commands "ui"; Key "Delete"; Key "Home"; Ctrl 'y';
      Key "Esc"; Commands "u";
      Check "snapshot_draft=original" ]

let all_scenarios =
  [ yank_and_repeated_paste_create_fresh_rich_objects ();
    deleted_rich_register_survives_clear_and_linewise_paste ();
    composer_handoff_preserves_only_the_live_rich_register ();
    insert_yank_and_dot_preserve_rich_payloads ();
    insert_yank_repeat_keeps_original_text_after_word_deletion ();
    plain_delete_replaces_rich_register ();
    rich_paste_renders_unique_image_and_paste_labels ();
    replace_yank_inserts_rich_objects_without_stale_character_recovery ();
    equal_length_plain_replace_yank_records_dot ();
    empty_insert_and_replace_yanks_do_not_replay_a_later_register ();
    linewise_rich_paste_preserves_the_cursor_on_the_leading_element ();
    yank_replaces_selection_without_recording_pointer_edits ();
    normal_dot_clears_pointer_selection_before_each_replay ();
    plain_replace_yank_preserves_previous_backspace_recovery ();
    linewise_rich_put_fills_empty_composer_and_supports_undo_repeat ();
    counted_rich_delete_is_one_undo_and_repeat_transaction ();
    count_prefix_does_not_bypass_rich_repeat_reconciliation ();
    empty_counted_change_enters_insert_and_records_replacement ();
    counted_change_preserves_rich_lines_and_trailing_blank_line ();
    paste_before_preserves_rich_register_payloads_through_undo_and_repeat ();
    uppercase_delete_and_substitute_preserve_rich_undo_and_repeat ();
    internal_snapshot_restores_exact_mention_identity () ]
