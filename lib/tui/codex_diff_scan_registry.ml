(* Differential-loop scan list, round 17: registration
   only, NO capture executed (hard rule until
   2026-12-24 07:36 CST; post-hard-rule loop consumes
   this list).  Each entry: difference surface name,
   upstream source file(s), occx corresponding module,
   comparison method (PTY screen capture incl. narrow
   width / resize, key sequences, byte-stream capture,
   golden/snapshot diff, platform oracle), and known
   version / transcription deviation to expect before
   calling a diff a bug.

   Global known deviations applying to every entry:
   - Oracle binary on this machine reports codex-cli
     0.164.0-alpha.9 (image layer) while the transcribed
     source tree is 52baeae with workspace version
     0.0.0; surface captures live in ~/workspace/
     occx-oracle/.  Any diff must first be classified
     oracle-version vs transcription.
   - Permission gate is the user-decided hybrid:
     opencode-style Once/Always/Reject popup interaction
     (ococ permission.ml) with codex wording/keybindings;
     approval surfaces differ by design.
   - Copy-style ococ reuse (no ocaml_opencode_lib link):
     mini/notty/input/dialog engines under codex-shaped
     state machines; frame timing / paint batching may
     differ while final frames must match.
   - Registered approximations: UAX #29 grapheme/word
     segmentation, unicode-bidi class ranges, Unicode
     trim/whitespace/case tables, emoji shortcode table
     completeness (see codex_goldens_title_table).

   ococ reuse (header-named, no dune dep per CONTRACT
   section 6): mini/mini_live, tui_notty, tui_input,
   tui_dialog, permission.ml, tui_util width engine.
   This module is data + validators only. *)

type compare_method =
  | Pty_screen (* final frame + scrollback at fixed size *)
  | Pty_narrow_resize (* widths 20/40/80/120, resize mid-stream *)
  | Pty_key_sequence (* scripted keys, frame after each *)
  | Byte_stream (* raw escape bytes off the pty master *)
  | Golden_snapshot (* upstream .snap / fixture diff *)
  | Platform_oracle (* OS/terminal-specific probe *)

type scan_entry = {
  surface : string;
  upstream : string;
  occx_module : string;
  methods : compare_method list;
  keys_or_input : string;
  known_deviation : string;
}

let entry surface upstream occx_module methods keys_or_input
    known_deviation =
  { surface; upstream; occx_module; methods; keys_or_input;
    known_deviation }

let scan_entries =
  [ entry "startup first frame / onboarding"
      "tui/src/lib.rs, onboarding/, app/startup.rs"
      "codex_onboarding_auth_trust, codex_app_state"
      [ Pty_screen; Pty_narrow_resize; Pty_key_sequence ]
      "launch in empty dir; Enter/Esc through trust+login prompts (post-hard-rule only)"
      "login flow deferred by instruction; oracle alpha may differ in banner copy";
    entry "composer editing basics"
      "bottom_pane/chat_composer.rs, bottom_pane/textarea.rs"
      "codex_composer, codex_textarea, codex_composer_completion_paste"
      [ Pty_key_sequence; Pty_narrow_resize ]
      "type/wrap/backspace/Ctrl-A/E/K/U/W, Alt-B/F, multiline paste"
      "ococ tui_input engine under codex state machine; grapheme approximation";
    entry "paste burst / bracketed paste folding"
      "bottom_pane/paste_burst.rs, clipboard_paste.rs"
      "codex_paste_burst, codex_clipboard_paste_image"
      [ Pty_key_sequence; Byte_stream ]
      "bracketed paste 1k/100k chars, image paste, file-list paste"
      "platform clipboard oracles (Wayland/X11/WSL/macOS/Windows) not on this host";
    entry "slash command popup + dispatch"
      "chatwidget/slash_dispatch.rs, slash_command.rs"
      "codex_slash, codex_slash_dispatch, codex_slash_prompt_args"
      [ Pty_key_sequence; Pty_narrow_resize ]
      "/, /mo, Tab, Enter, Esc; unknown command; args with spaces"
      "command set may drift with oracle alpha version";
    entry "file mention popup + fuzzy ranking"
      "bottom_pane/file_search_popup.rs, file_search.rs"
      "codex_mentions, codex_fuzzy_match, codex_nucleo_fold"
      [ Pty_key_sequence ]
      "@query variants, case/diacritic queries, Enter/Esc"
      "nucleo fold table approximated; ranking ties are deciding cases";
    entry "approval overlay (exec/patch/mcp)"
      "bottom_pane/approval_overlay.rs, approval_events.rs"
      "codex_approval, codex_approval_render"
      [ Pty_key_sequence; Pty_narrow_resize ]
      "y/a/n, arrows, Esc; long command wrap at width 40"
      "HYBRID by user decision: opencode Once/Always/Reject interaction, codex wording/keys";
    entry "request_user_input / elicitation form"
      "bottom_pane/request_user_input/, mcp_server_elicitation.rs"
      "codex_elicitation_form, codex_elicitation_exec"
      [ Pty_key_sequence; Pty_narrow_resize ]
      "Tab/Shift-Tab, typing, Enter, Esc, multi-question paging"
      "none known beyond grapheme approximation";
    entry "history cells: user/assistant/reasoning"
      "history_cell/, chatwidget.rs"
      "codex_history_cell_variants, codex_history_display, codex_history_paint"
      [ Pty_screen; Pty_narrow_resize; Golden_snapshot ]
      "seeded transcript fixture; widths 20/40/80/120"
      "markdown render width corners; bidi range approximation";
    entry "exec cell rendering + truncation"
      "exec_cell/, history_cell/exec.rs"
      "codex_exec_cell, codex_exec_cell_render, codex_paint_exec"
      [ Pty_screen; Pty_narrow_resize ]
      "short/long/ANSI-coloured output, exit codes, running spinner"
      "spinner frame timing is wall-clock; compare settled frames";
    entry "diff rendering"
      "diff_render.rs, get_git_diff.rs"
      "codex_diff, codex_git_diff_command, codex_markdown_table_diff_render"
      [ Pty_screen; Pty_narrow_resize; Golden_snapshot ]
      "/diff in repo with staged/untracked/binary files"
      "git version on host vs oracle environment";
    entry "markdown streaming + table holdback"
      "markdown_stream.rs, streaming/, table_detect.rs"
      "codex_streaming_chunking_holdback, codex_precision_table_text"
      [ Pty_screen; Pty_narrow_resize ]
      "streamed table/fence/list tokens at chunk boundaries"
      "pulldown-cmark event splitting; text-merge ranges transcribed";
    entry "status line / status card / token usage"
      "statusline*.rs, token_usage.rs, goal_display.rs"
      "codex_statusline, codex_status_card, codex_precision_clock_color_goal"
      [ Pty_screen; Pty_narrow_resize ]
      "model/context/goal states; narrow widths drop items in order"
      "Statsig eligibility gates copied 1:1; consent state differs per home";
    entry "terminal title sanitization"
      "terminal_title.rs, terminal_capabilities.rs"
      "codex_terminal_title_status"
      [ Byte_stream; Platform_oracle ]
      "thread rename with control/bidi/emoji text; GNU Screen TERM"
      "Screen ASCII mapping transcribed; needs screen/tmux pty harness";
    entry "program status OSC 7501/21337"
      "terminal_program_status.rs"
      "codex_terminal_title_status"
      [ Byte_stream; Platform_oracle ]
      "idle->working->blocked(permission)->done; dialog open/close; handoff invalidate"
      "iTerm2/VTE version gates; oracle alpha may add states";
    entry "insert history / scrollback + reflow"
      "insert_history.rs, transcript_reflow.rs, tui.rs"
      "codex_transcript_reflow_motion, codex_tui_event_loop"
      [ Pty_screen; Pty_narrow_resize; Byte_stream ]
      "long transcript, resize 120->40->120 during stream, alt-screen toggle"
      "75ms debounce timing; compare after settle, not per-frame";
    entry "rendered/text selection + copy"
      "rendered_selection.rs, text_selection.rs, clipboard_copy/"
      "codex_transcript_reflow_motion, codex_clipboard_backend"
      [ Pty_key_sequence; Byte_stream ]
      "mouse drag, double/triple click, copy key, OSC52 under tmux/screen/ssh"
      "clipboard backend platform oracles; 400ms multi-click window";
    entry "external editor handoff"
      "external_editor.rs, tui.rs (with_restored)"
      "codex_clipboard_editor, codex_tui_event_loop"
      [ Pty_key_sequence; Byte_stream ]
      "Ctrl-G with VISUAL/EDITOR set/unset/failing; KeepScreen repaint"
      "editor is host program; use scripted fake editor";
    entry "keymap setup + conflict detection"
      "keymap.rs, keymap_setup/"
      "codex_keymap, codex_keymap_chords_leader, codex_keymap_conflict_validation"
      [ Pty_key_sequence; Golden_snapshot ]
      "rebind flows, chord conflicts, vim mode toggles"
      "none known";
    entry "vim composer mode"
      "bottom_pane/textarea.rs (vim), vim_search.rs"
      "codex_vim"
      [ Pty_key_sequence ]
      "Esc/i/a, motions, operators, /search, undo"
      "word-motion UAX #29 approximation";
    entry "picker: resume/model/theme/skills"
      "resume_picker.rs, bottom_pane/list_selection_view.rs, theme_picker.rs"
      "codex_picker, codex_picker_scroll_theme_status, codex_theme"
      [ Pty_key_sequence; Pty_narrow_resize ]
      "type-to-filter, PgUp/PgDn, preview pane, Enter/Esc"
      "resume data depends on seeded sessions fixture";
    entry "emoji picker + shortcodes"
      "bottom_pane/emoji_picker.rs (emojis crate)"
      "codex_emoji_data, codex_emoji_rgi, codex_emoji_registry"
      [ Pty_key_sequence; Golden_snapshot ]
      "search by name/shortcode, skin-tone variants, common list"
      "emojis 0.9.1 table completeness is a crate-data deciding case";
    entry "notifications OSC9 / bell"
      "notifications/, terminal_capabilities.rs"
      "codex_notifications, codex_terminal_title_status"
      [ Byte_stream; Platform_oracle ]
      "turn complete focused/unfocused under Ghostty/tmux/plain"
      "Ghostty 255-byte cap + focused suppression; terminal oracle";
    entry "motion: shimmer/spinner/reduced"
      "motion.rs, shimmer.rs, summary_shimmer.rs, screen_reader.rs"
      "codex_transcript_reflow_motion"
      [ Pty_screen; Platform_oracle ]
      "working state frames; animations off; screen-reader seeding"
      "frame timing wall-clock; AT-SPI/Orca/VoiceOver platform oracles";
    entry "terminal palette / colour quantisation"
      "terminal_palette.rs, color.rs"
      "codex_precision_palette_motion, codex_precision_clock_color_goal"
      [ Byte_stream; Golden_snapshot ]
      "OSC 10/11 replies, 256/16-colour TERM, theme switch"
      "f32 Lab distance recomputed; terminal reply fixtures needed";
    entry "hyperlinks OSC8 + web link display"
      "terminal_hyperlinks.rs, terminal_capabilities.rs"
      "codex_terminal_title_status (display verdict), codex_url_whatwg"
      [ Byte_stream; Pty_screen ]
      "markdown links, file links, bare URLs per terminal name"
      "direct vs multiplexer detection; WHATWG URL corners";
    entry "image rendering / transcript images"
      "transcript_image.rs, image_decode/, pets/"
      "codex_history_display, codex_tui_event_loop"
      [ Pty_screen; Byte_stream; Platform_oracle ]
      "kitty/sixel/iTerm image protocols, resize retention, pet draw"
      "graphics protocol support is terminal oracle; sixel forget on alt-screen";
    entry "pager overlay / transcript view"
      "pager_overlay/, transcript_view.rs, app_backtrack/"
      "codex_onboarding_resume_pager, codex_analytics_backtrack_panels"
      [ Pty_key_sequence; Pty_narrow_resize ]
      "Ctrl-T transcript, scroll/search, Esc restore"
      "owned vs terminal transcript mode (transcript_mode.rs)";
    entry "session lifecycle: new/resume/fork/archive"
      "app/session_lifecycle.rs, session_*.rs"
      "codex_app_state, codex_app_event_dispatch"
      [ Pty_key_sequence; Golden_snapshot ]
      "/new /resume /fork /archive with seeded sessions"
      "app-server session bodies are other tracks' surfaces";
    entry "thread routing / multi-agent overview"
      "app/thread_routing.rs, multi_agents*.rs"
      "codex_app_event_thread_session, codex_chatwidget_realtime_plugins"
      [ Pty_screen; Pty_key_sequence ]
      "agent switch keys, overview list, thread colour assignment"
      "FNV-1a thread colour transcribed; seed data fixture";
    entry "realtime voice surface"
      "realtime_call.rs, live_call.rs, system_sleep.rs"
      "codex_realtime_voice, codex_realtime_transport, codex_terminal_title_status"
      [ Pty_screen; Platform_oracle ]
      "call start/stop UI states; system sleep during call"
      "audio/transport not exercised; sleep monitor platform oracle";
    entry "update prompt / version notice"
      "updates.rs, update_versions.rs, updates_cache.rs"
      "codex_terminal_title_status"
      [ Pty_screen; Golden_snapshot ]
      "seeded version.json: newer/dismissed/source-build; daemon version mismatch"
      "network check deferred; cache-file fixtures only";
    entry "workspace headline / backend banners"
      "workspace_messages.rs, backend_banners/"
      "codex_terminal_title_status, codex_backend_banner"
      [ Pty_screen; Pty_narrow_resize ]
      "headline present/archived/disabled; banner rotation"
      "5min refresh timer; compare settled frame";
    entry "subscription / account labels"
      "subscription.rs, status card account row"
      "codex_terminal_title_status, codex_status_card"
      [ Golden_snapshot; Pty_screen ]
      "each PlanType x status/analytics surface"
      "KnownPlan display names from protocol crate";
    entry "goal display + elapsed"
      "goal_display.rs, goal_files.rs"
      "codex_precision_clock_color_goal, codex_app_info_backend_cli"
      [ Pty_screen; Golden_snapshot ]
      "goal active/paused/complete, elapsed boundaries"
      "clock injection needed for boundary frames";
    entry "clock format locale"
      "clock_format.rs"
      "codex_precision_clock_color_goal"
      [ Golden_snapshot; Platform_oracle ]
      "LC_ALL/LC_TIME/LANG matrix, C locale, %X patterns"
      "glibc vs musl locale data is host-library oracle";
    entry "width: CJK/emoji/combining/ambiguous"
      "width.rs, wrapping.rs, line_truncation.rs"
      "codex_unicode_width, codex_width_line_truncation, codex_precision_table_text"
      [ Pty_narrow_resize; Golden_snapshot ]
      "mixed-width transcript at widths 20/21/40; ambiguous-width probe"
      "unicode-width crate table; per-grapheme cell width";
    entry "bidi / RTL layout"
      "render/ (bidi), text_formatting.rs"
      "codex_bidi_paragraph, codex_bidi_masking, codex_precision_table_text"
      [ Pty_screen; Golden_snapshot ]
      "Hebrew/Arabic mixed lines, lam-alef, RTL shimmer"
      "unicode-bidi class ranges approximated";
    entry "centre-truncate path / document labels"
      "text_formatting.rs, line_truncation.rs"
      "codex_precision_table_text"
      [ Golden_snapshot; Pty_narrow_resize ]
      "long paths in header/tabs at widths 10..40"
      "combo-order search transcribed; grapheme approximation";
    entry "JSON compact formatting in cells"
      "text_formatting.rs (format_json_compact)"
      "codex_precision_table_text"
      [ Golden_snapshot ]
      "nested/empty/primitive JSON tool args"
      "serde_json Value sorts keys (BTreeMap) unless preserve_order; number formatting";
    entry "feedback / diagnostics surfaces"
      "feedback_archive.rs, debug_config.rs"
      "codex_feedback_archive, codex_analytics_backtrack_panels"
      [ Pty_key_sequence; Golden_snapshot ]
      "/feedback flow, debug config dump"
      "archive contents include host paths; normalize before diff";
    entry "daemon present / remote control banners"
      "daemon_*.rs, remote_control.rs"
      "codex_daemon_menu_presentation, codex_remote_control"
      [ Pty_screen ]
      "daemon connected/stale/version-mismatch states"
      "daemon lifecycle is another track; tui presentation only";
    entry "guardian / auto-review transcript"
      "guardian transcript surfaces, auto_review_denials.rs"
      "codex_guardian_transcript"
      [ Pty_screen; Golden_snapshot ]
      "denial rows, expanded reasoning"
      "none known";
    entry "empty-state animation / turn tip / tooltips"
      "empty_state_animation/, turn_tip.rs, tooltips.rs"
      "codex_terminal_title_status, codex_analytics_agent_panels"
      [ Pty_screen; Pty_narrow_resize ]
      "empty composer frames, tip row fits/clips at narrow width"
      "animation timing wall-clock; tip exposure recorded on draw only";
    entry "shortcut help overlay"
      "shortcut_help.rs, footer_hint.rs"
      "codex_app_info_backend_cli, codex_bottom_pane_small_views"
      [ Pty_key_sequence; Pty_narrow_resize ]
      "? overlay, footer hint rotation, modifier latch"
      "none known";
    entry "terminal size telemetry buckets"
      "terminal_size_telemetry.rs"
      "codex_terminal_title_status"
      [ Golden_snapshot ]
      "width/height boundary matrix 0/39/40/79/80/239/240/479/480"
      "counter emission itself is metrics-track surface";
    entry "panic / restore paths"
      "tui.rs, tui_panic_tests.rs"
      "codex_tui_event_loop, codex_frame_sync"
      [ Byte_stream; Pty_screen ]
      "panic during draw, Ctrl-C, suspend/resume (SIGTSTP)"
      "restore order transcribed; signal timing races";
    entry "mouse capture / scroll / click replay"
      "tui.rs, rendered_selection.rs, app event dispatch"
      "codex_transcript_reflow_motion, codex_app_event_payload"
      [ Pty_key_sequence; Byte_stream ]
      "wheel scroll, click focus, drag select, capture toggle"
      "mouse protocol is terminal oracle";
    entry "config panel / settings popups"
      "config_panel/, chatwidget popups"
      "codex_chatwidget_realtime_plugins, codex_bottom_pane_request_input"
      [ Pty_key_sequence; Pty_narrow_resize ]
      "open each settings popup, change value, Esc/Enter"
      "config persistence is config-track surface";
  ]

let scan_entry_count = List.length scan_entries

let method_name = function
  | Pty_screen -> "pty-screen"
  | Pty_narrow_resize -> "pty-narrow/resize"
  | Pty_key_sequence -> "pty-key-sequence"
  | Byte_stream -> "byte-stream"
  | Golden_snapshot -> "golden/snapshot"
  | Platform_oracle -> "platform-oracle"

(* Registry validators: unique surfaces, every entry
   carries at least one method and a deviation note. *)
let scan_registry_valid =
  let surfaces = List.map (fun e -> e.surface) scan_entries in
  List.length surfaces
  = List.length (List.sort_uniq compare surfaces)
  && List.for_all
       (fun e ->
         e.methods <> [] && e.upstream <> ""
         && e.occx_module <> "" && e.known_deviation <> ""
         && e.keys_or_input <> "")
       scan_entries

let entries_with_method method_ =
  List.filter (fun e -> List.mem method_ e.methods) scan_entries

let pty_entries =
  List.filter
    (fun e ->
      List.exists
        (function
          | Pty_screen | Pty_narrow_resize | Pty_key_sequence ->
              true
          | _ -> false)
        e.methods)
    scan_entries
