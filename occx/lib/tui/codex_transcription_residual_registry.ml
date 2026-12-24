(* Transcription residual registry: completeness summary.
   Upstream codex-rs/tui at 52baeae (1,529 .rs files,
   codex_inventory; 1,789 non-.rs files).  Completeness
   pass (user redirect: completeness before correctness):
   declaration scan over every upstream .rs file --
   fn/struct/enum/trait/type/const/static/mod at line
   start, pub/async/unsafe/const prefixes allowed.
   A declaration counted transcribed when its name already
   occurred in occx/lib/tui text before this pass; every
   other declaration is registered verbatim-by-semantics
   (kind, source file:line, signature / const-type body /
   struct fields / enum variants / trait members) in the
   codex_transcription_residual_* modules below, and every
   non-.rs file (snapshots, themes, fixtures, docs,
   scripts) in the snapshots/assets module.  Registry
   transcription only: presence here does not claim the
   body is implemented or correct.  Name-presence is the
   stated metric; a present name is not proof of a 1:1
   body, and impl-block methods are counted as fn
   declarations like free functions.
   Body round (2026-12-24): 189 registered declarations
   moved to body implementations (mention_codec 49,
   chat_composer_history + search_batch/tests 68,
   streaming/chunking 25, table_detect tests 30,
   activation_key_guard/tests 9, additional_dirs 8) in
   codex_mention_history_codec,
   codex_composer_history_recall,
   codex_streaming_chunking_policy,
   codex_markdown_table_fence_checks,
   codex_activation_key_guard,
   codex_additional_dirs_warning; their registry entries
   are removed, residual is 13,461.
   ococ overlap: registry only, no replacement. *)

let upstream_rs_files = 1529
let upstream_non_rs_files = 1789
let upstream_declarations = 25710
let declarations_name_present_before = 12060
let declarations_body_implemented_after_registry = 189
let declarations_registered_residual = 13461
let declarations_unregistered = 0

(* Residual by kind after body round (189 implemented:
   fn 162, const 11, struct 10, enum 6): fn 11796,
   const 662, struct 608, enum 245, mod 55, type 45,
   static 43, trait 7. *)
let residual_kinds =
  [ ("fn", 11796); ("const", 662); ("struct", 608);
    ("enum", 245); ("mod", 55); ("type", 45);
    ("static", 43); ("trait", 7) ]

let residual_modules =
  [ ("codex_transcription_residual_root_activation_key_guard_to_keymap", 914);
    ("codex_transcription_residual_root_keymap_setup_to_resume_picker", 931);
    ("codex_transcription_residual_root_resume_picker_color_tests_to_update_prompt", 827);
    ("codex_transcription_residual_root_update_versions_to_wrapping_reuse_tests", 167);
    ("codex_transcription_residual_bottom_pane_action_required_to_chat_composer", 853);
    ("codex_transcription_residual_bottom_pane_chat_composer_to_mod", 802);
    ("codex_transcription_residual_bottom_pane_multi_select_picker_to_title_setup", 857);
    ("codex_transcription_residual_bottom_pane_unified_exec_footer_to_warnings_view_tests", 49);
    ("codex_transcription_residual_app_account_status_to_rate_limit_refresh", 851);
    ("codex_transcription_residual_app_realtime_delivery_to_navigation_reconnect_tests", 850);
    ("codex_transcription_residual_app_new_session_tests_to_warnings_tests", 697);
    ("codex_transcription_residual_chatwidget_clipboard_to_composer_submission", 895);
    ("codex_transcription_residual_chatwidget_computer_activity_tests_to_slash_commands", 902);
    ("codex_transcription_residual_chatwidget_sparkle_submission_tests_to_worktree_picker", 499);
    ("codex_transcription_residual_transcript_history", 725);
    ("codex_transcription_residual_analytics_status", 636);
    ("codex_transcription_residual_terminal_render", 609);
    ("codex_transcription_residual_onboarding_keymap", 463);
    ("codex_transcription_residual_streaming_markdown", 464);
    ("codex_transcription_residual_session_backend", 470) ]

let registered_residual_total =
  List.fold_left (fun acc (_, n) -> acc + n) 0 residual_modules

let live_residual_total =
  Codex_transcription_residual_root_activation_key_guard_to_keymap.entry_count
  + Codex_transcription_residual_root_keymap_setup_to_resume_picker.entry_count
  + Codex_transcription_residual_root_resume_picker_color_tests_to_update_prompt.entry_count
  + Codex_transcription_residual_root_update_versions_to_wrapping_reuse_tests.entry_count
  + Codex_transcription_residual_bottom_pane_action_required_to_chat_composer.entry_count
  + Codex_transcription_residual_bottom_pane_chat_composer_to_mod.entry_count
  + Codex_transcription_residual_bottom_pane_multi_select_picker_to_title_setup.entry_count
  + Codex_transcription_residual_bottom_pane_unified_exec_footer_to_warnings_view_tests.entry_count
  + Codex_transcription_residual_app_account_status_to_rate_limit_refresh.entry_count
  + Codex_transcription_residual_app_realtime_delivery_to_navigation_reconnect_tests.entry_count
  + Codex_transcription_residual_app_new_session_tests_to_warnings_tests.entry_count
  + Codex_transcription_residual_chatwidget_clipboard_to_composer_submission.entry_count
  + Codex_transcription_residual_chatwidget_computer_activity_tests_to_slash_commands.entry_count
  + Codex_transcription_residual_chatwidget_sparkle_submission_tests_to_worktree_picker.entry_count
  + Codex_transcription_residual_transcript_history.entry_count
  + Codex_transcription_residual_analytics_status.entry_count
  + Codex_transcription_residual_terminal_render.entry_count
  + Codex_transcription_residual_onboarding_keymap.entry_count
  + Codex_transcription_residual_streaming_markdown.entry_count
  + Codex_transcription_residual_session_backend.entry_count

let snapshots_assets_total =
  Codex_transcription_residual_snapshots_assets.asset_count

let registry_pins_hold =
  declarations_name_present_before
  + declarations_body_implemented_after_registry
  + declarations_registered_residual
  = upstream_declarations
  && registered_residual_total
     = declarations_registered_residual
  && live_residual_total = declarations_registered_residual
  && snapshots_assets_total = upstream_non_rs_files
  && declarations_unregistered = 0
  && List.fold_left (fun acc (_, n) -> acc + n) 0
       residual_kinds
     = declarations_registered_residual
