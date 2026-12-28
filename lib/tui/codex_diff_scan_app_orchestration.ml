(* Differential scan list, app orchestration:
   registration only, NO capture executed (hard rule
   until 2026-12-24 07:36 CST).  25 NEW entries
   (145-169 cumulative; entry 165 is the standing
   filename-norm scan, rechecked every round: no
   serial/index/non-semantic filename remains in
   occx/lib/tui).  Global deviations as registry:
   oracle alpha.9 vs source 52baeae drift first;
   hybrid permission gate; copy-style ococ reuse
   (mini/notty/input/dialog/permission/tui_util, no
   dune dep); registered approximations.  TUI entries
   name PTY size + keys. *)
module S17 = Codex_diff_scan_registry
module S18 = Codex_diff_scan_sleep_daemon
module S19 = Codex_diff_scan_blossom_clipboard
module S20 = Codex_diff_scan_braille_sidebar
module S21 = Codex_diff_scan_sidebar_document

type compare_method = S17.compare_method =
  | Pty_screen | Pty_narrow_resize | Pty_key_sequence
  | Byte_stream | Golden_snapshot | Platform_oracle

type scan_entry = S17.scan_entry = {
  surface : string; upstream : string;
  occx_module : string; methods : compare_method list;
  keys_or_input : string; known_deviation : string;
}

let entry = S17.entry

(* Standing check, every round: filenames in
   occx/lib/tui must be semantic class/module names;
   reject round/serial/index suffixes and non-semantic
   suffixes (longtail, misc, depth, corners, live,
   areas, body/bodies, wiring, steps, extra, tail). *)
let filename_norm_standing_check =
  "ls occx/lib/tui/*.ml each round; no digit, round,    index, longtail, misc, depth, corners, live, areas,    body, wiring or steps filename remains"

let new_entries =
  [
    entry "account email refresh stale"
      "app/account_status.rs"
      "codex_app_account_activity"
      [ Pty_screen; Pty_key_sequence ]
      "PTY 100x30 account update, reconnect mid-read, 30s timeout fixture"
      "app-server account read other track; no login";
    entry "activity group complete background"
      "app/activity_groups.rs complete_background_command"
      "codex_app_account_activity"
      [ Pty_screen; Pty_key_sequence ]
      "PTY 100x30 background command completes, cleared transcript, unprinted launch"
      "native scrollback engine mini_live";
    entry "activity group join older page"
      "app/activity_groups.rs join_older_activity_group"
      "codex_app_account_activity"
      [ Pty_screen; Pty_key_sequence ]
      "PTY 90x28 page older across reasoning-only boundary, computer vs exploration join"
      "join predicates injected from transcript";
    entry "archived thread freeze resume"
      "app/archived_thread.rs"
      "codex_app_account_activity"
      [ Pty_screen; Pty_key_sequence ]
      "PTY 100x30 archive displayed/background, unarchive resume, writer conflict"
      "app-server archive other track";
    entry "backend preference scope cloud env"
      "app/backend_preferences.rs"
      "codex_app_account_activity"
      [ Golden_snapshot ]
      "golden scope keys local/chatgpt/no-id; CLI env vs defaults catalog"
      "auth/config tracks injected; no credentials";
    entry "composer usage hint gate"
      "app/composer_hints.rs"
      "codex_app_account_activity"
      [ Pty_screen; Pty_narrow_resize; Pty_key_sequence ]
      "PTY 80x24 and width 2/3 modal/backtrack/following matrix"
      "usage notice wording chatwidget";
    entry "config toggle serialize queue"
      "app/config_toggles.rs set_enabled/finish"
      "codex_app_config_feedback"
      [ Pty_screen; Pty_key_sequence ]
      "PTY 100x30 toggle plugin/hook twice fast, focus switch, error retry"
      "config write appserver track";
    entry "config toggle overridden notify"
      "app/config_toggles.rs finish routing"
      "codex_app_config_feedback"
      [ Pty_screen; Pty_key_sequence ]
      "PTY 100x30 overridden write, owner selected/unselected, hook silent success"
      "picker cache chatwidget";
    entry "experimental feature enable notice"
      "app/experimental_features.rs enable_feature_for_new_threads"
      "codex_app_config_feedback"
      [ Pty_screen; Pty_key_sequence ]
      "PTY 100x30 Subagents/Memories ok/overridden/error notices"
      "server config other track";
    entry "experimental feature fetch save lock"
      "app/experimental_features.rs fetch/save"
      "codex_app_config_feedback"
      [ Pty_screen; Pty_key_sequence ]
      "PTY 90x28 reopen popup during save, contended save warning"
      "feature RPC other track";
    entry "feedback staging logs zip"
      "app/feedback_upload.rs deliver_feedback"
      "codex_app_config_feedback"
      [ Golden_snapshot ]
      "golden staging order, 1MiB tail, partial tui log LocalZip removal"
      "fs RPC appserver track; consented only";
    entry "feedback zip name unsupported"
      "app/feedback_upload.rs save_feedback_zip"
      "codex_app_config_feedback"
      [ Golden_snapshot ]
      "golden timestamp/suffix name; unsupported method wording"
      "uuid/clock injected";
    entry "file change approval recovery"
      "app/file_change_approvals.rs"
      "codex_app_config_feedback"
      [ Pty_screen; Pty_key_sequence ]
      "PTY 120x40 approval live/replayed, stale pending, startup boundary"
      "hybrid permission gate deviation";
    entry "footer rendered selection routing"
      "app/footer_selection.rs"
      "codex_app_config_feedback"
      [ Pty_screen; Pty_key_sequence ]
      "PTY 100x30 click vs drag select, warnings PageUp/Down, copy feedback, link open"
      "tui_notty mouse; clipboard platform";
    entry "history turn item grouping"
      "app/history_completion.rs group_turn_items"
      "codex_app_config_feedback"
      [ Golden_snapshot ]
      "golden turn boundaries, interrupted itemless, duplicate ids across turns"
      "pagination other track";
    entry "agent status feed preview"
      "app/agent_status_feed.rs"
      "codex_app_agent_status_message"
      [ Pty_screen; Pty_narrow_resize; Pty_key_sequence ]
      "PTY 80x24 /subagents empty/running, width 20 wrap last-3 lines"
      "style tags; textwrap approximation";
    entry "agent status activity summaries"
      "app/agent_status_feed.rs activity_summary"
      "codex_app_agent_status_message"
      [ Golden_snapshot ]
      "golden every item kind incl collab suppressed tools, 240 grapheme bound"
      "grapheme engine tui_util";
    entry "agent message consolidation fragments"
      "app/agent_message_consolidation.rs group/replace"
      "codex_app_agent_status_message"
      [ Pty_screen; Pty_narrow_resize; Pty_key_sequence ]
      "PTY 100x30 stream finalize with interleaved notice, resize after"
      "mini_live scrollback; bidi levels";
    entry "agent message table suffix append"
      "app/agent_message_consolidation.rs append_table"
      "codex_app_agent_status_message"
      [ Pty_screen; Pty_key_sequence ]
      "PTY 100x30 deferred table cell, printed prefix match/mismatch, bidi rows"
      "native history engine injected";
    entry "app orchestration rename aliases"
      "integrator alias registry"
      "codex_integrator_app_stage"
      [ Golden_snapshot ]
      "golden cumulative aliases unique, root grapheme alias target updated"
      "root file integrator-owned";
    entry "filename norm standing scan"
      "occx/lib/tui directory listing"
      "codex_diff_scan_app_orchestration"
      [ Golden_snapshot ]
      "each round: ls filenames, reject digits/round/index/longtail/misc/depth/corners/live/areas/body/wiring suffixes"
      "standing item; semantic class names only";
    entry "app account activity goldens"
      "goldens app orchestration"
      "codex_goldens_app_orchestration"
      [ Golden_snapshot ]
      "golden deciding cases account/activity/archive/preference/hint"
      "registration only, no capture";
    entry "app config feedback goldens"
      "goldens app orchestration"
      "codex_goldens_app_orchestration"
      [ Golden_snapshot ]
      "golden deciding cases toggle/feature/feedback/approval/selection/grouping"
      "registration only, no capture";
    entry "app agent status goldens"
      "goldens app orchestration"
      "codex_goldens_app_orchestration"
      [ Golden_snapshot ]
      "golden deciding cases status feed + consolidation"
      "registration only, no capture";
    entry "scan registry disjoint app entries"
      "diff scan registry cumulative"
      "codex_diff_scan_app_orchestration"
      [ Golden_snapshot ]
      "golden surfaces unique and disjoint from prior 144 entries"
      "validators in module";
  ]

let new_entry_count = List.length new_entries
let cumulative_entry_count =
  S21.cumulative_entry_count + new_entry_count

let scan_registry_valid =
  let surfaces = List.map (fun e -> e.surface) new_entries in
  let old =
    List.map (fun e -> e.surface) S17.scan_entries
    @ List.map (fun e -> e.surface) S18.new_entries
    @ List.map (fun e -> e.surface) S19.new_entries
    @ List.map (fun e -> e.surface) S20.new_entries
    @ List.map (fun e -> e.surface) S21.new_entries
  in
  List.length surfaces
  = List.length (List.sort_uniq compare surfaces)
  && List.for_all (fun s -> not (List.mem s old)) surfaces
  && List.for_all
       (fun e ->
         e.methods <> [] && e.upstream <> ""
         && e.occx_module <> "" && e.known_deviation <> ""
         && e.keys_or_input <> "")
       new_entries

let pty_new_entries =
  List.filter
    (fun e ->
      List.exists
        (function
          | Pty_screen | Pty_narrow_resize | Pty_key_sequence ->
              true
          | _ -> false)
        e.methods)
    new_entries

let narrow_resize_new_entries =
  List.filter
    (fun e -> List.mem Pty_narrow_resize e.methods)
    new_entries
