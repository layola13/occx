(* Unit-test surface scan verdicts (tui line).
   Upstream: ~/workspace/codex codex-rs/tui at 52baeae
   (7,407 #[test]/#[tokio::test] in 717 files).  This pass
   selected the main-path pure-logic clusters plus the
   recent true-diff clusters (elicitation, exec cell,
   markdown table, picker/fuzzy) and mapped upstream
   assertion semantics onto occx selftest checks in
   codex_tui_selftest.ml ("unit ..." checks; assertion
   semantics 1:1, form not copied).  Snapshot (.snap),
   suite/vt100 PTY, daemon/cloud/login tests stay with
   the differential scan routes registered in
   codex_selftest_semantics_registry.ml.
   ococ overlap: registered only, no replacement
   (tui_input editor/history, tui_dialog picker,
   tui_message markdown kernel, mini tool rendering). *)

type verdict =
  | Consistent (* upstream assertion holds as-is *)
  | True_diff_fixed (* failed, root fixed in this line *)
  | Not_mapped (* no occx surface yet / other route *)

type cluster = {
  upstream_file : string;
  upstream_tests : int; (* tests mapped this pass *)
  verdict : verdict;
  occx_check : string;
  note : string;
}

let clusters =
  [ { upstream_file = "src/wrapping.rs"; upstream_tests = 10;
      verdict = True_diff_fixed;
      occx_check = "unit wrap * (5 checks)";
      note =
        "leading spaces dropped; long-word chunks did not \
         re-wrap at subsequent-indent width" };
    { upstream_file = "src/table_detect.rs";
      upstream_tests = 12; verdict = True_diff_fixed;
      occx_check = "unit table_detect segments and delimiter";
      note =
        "escaped pipe split; '--' accepted as delimiter \
         (upstream needs >= 3 dashes); no-pipe/empty -> None \
         has no occx option-returning surface" };
    { upstream_file = "src/slash_command.rs";
      upstream_tests = 5; verdict = Consistent;
      occx_check = "unit slash_command upstream five";
      note = "stop/clean/pet/approve + during-task set" };
    { upstream_file = "src/bottom_pane/paste_burst.rs";
      upstream_tests = 5; verdict = True_diff_fixed;
      occx_check = "unit paste_burst upstream five";
      note =
        "active idle timeout inverted (60 vs upstream 8ms \
         non-Windows); suppression window extended at \
         flush instead of set by last burst char; \
         flush_before_modified_input / decide_begin_buffer \
         missing" };
    { upstream_file = "src/streaming/chunking.rs";
      upstream_tests = 9; verdict = True_diff_fixed;
      occx_check = "unit streaming chunking upstream nine";
      note =
        "empty queue did not reset CatchUp to Smooth \
         immediately (exit hold applied instead)" };
    { upstream_file = "src/bottom_pane/chat_composer_history.rs";
      upstream_tests = 3; verdict = True_diff_fixed;
      occx_check = "unit composer history dup search case";
      note =
        "history search was case-sensitive; empty-query \
         store semantics not exposed (Ctrl+R idle shows \
         draft, consistent at UI layer); persistent/async \
         fetch tests not mapped" };
    { upstream_file = "src/bottom_pane/textarea.rs";
      upstream_tests = 6; verdict = True_diff_fixed;
      occx_check = "unit textarea * (2 checks)";
      note =
        "replace_range always moved cursor to insertion \
         end and could split UTF-8; set_text cursor-end \
         differs from set_text_clearing_elements clamp \
         (registered, callers rely on end)" };
    { upstream_file = "src/keymap.rs"; upstream_tests = 6;
      verdict = True_diff_fixed;
      occx_check = "unit keymap parse upstream";
      note =
        "f13-f24, page-up/page-down, minus, alt-- rejected; \
         conflict-validation cluster stays with \
         codex_keymap_conflict_validation goldens" };
    { upstream_file =
        "src/bottom_pane/request_user_input/mod.rs";
      upstream_tests = 3; verdict = True_diff_fixed;
      occx_check =
        "unit elicitation notes and other answers + \
         elicitation notes editor";
      note =
        "OTHER row submitted [] / note-only; upstream \
         keeps 'None of the above' label plus user_note" };
    { upstream_file = "src/exec_cell/render.rs";
      upstream_tests = 2; verdict = Consistent;
      occx_check = "unit exec truncate preview parsed labels";
      note =
        "omitted-count ellipsis + last-3 preview; upstream \
         line_limit is per-side, occx max_lines is total \
         budget (oracle user-shell 50 rows) -- different \
         surface, arithmetic pinned at 7 lines" };
    { upstream_file = "src/mention_codec.rs";
      upstream_tests = 0; verdict = Not_mapped;
      occx_check = "";
      note =
        "21 history encode/decode tests; occx has mention \
         trigger + completion_target fragments only, no \
         encode_history/decode_history surface" };
    { upstream_file = "src/diff_render.rs";
      upstream_tests = 0; verdict = Not_mapped;
      occx_check = "";
      note =
        "45 tests mostly snapshot/theme; detect_lang_for_path \
         has no occx surface (highlight lang from fence \
         info only)" };
    { upstream_file = "src/chatwidget + src/app + tests/suite";
      upstream_tests = 0; verdict = Not_mapped;
      occx_check = "";
      note =
        "snapshot/vt100/live route; differential scan + \
         PTY harness own these, not unit selftest" } ]

let mapped_tests =
  List.fold_left (fun acc c -> acc + c.upstream_tests) 0 clusters

let count verdict =
  List.length (List.filter (fun c -> c.verdict = verdict) clusters)

(* ---- expansion round (tui line, 2026-12-26) ----
   Denominator: 7,407 tests in 717 files (#[test] 4,225 +
   #[tokio::test...] 3,182, attribute regex over .rs under
   codex-rs/tui at 52baeae).  Registered before this round:
   61.  A parallel tui cluster then registered 11 more
   (clock/line-truncation/user-prompt/footer-hint/
   thread-links/key-hint-label, commit 78ce0a9c).  This
   round maps 63 across 13 clusters (pins in
   codex_unit_test_expansion_checks), of which the 4
   clock_format tests overlap that parallel cluster, so
   net new registration is 59; registered total 131,
   residual 7,276.  No cross-track sums; journey pins are
   occx criteria outside this denominator.
   Exclusions / long-tail truncation registration (the
   residual is registered by category, not enumerated):
   tests/suite vt100/PTY 64 tests stay with the PTY +
   differential routes; 1,890 assert_snapshot! call sites
   stay with the golden/snapshot census; tokio async
   app/chatwidget integration tests stay with their
   feature surfaces until a pure cluster is selected;
   platform-native arms (windows/macos cfg) are not
   fake-mapped on this Linux host.  Completeness
   occurrence censuses (attribute/key-code/AppEvent/
   render-style/widget-layout/buffer-text/time/path) are
   closed sequences and are not re-counted here. *)

let expansion_clusters =
  [ { upstream_file = "src/clock_format_tests.rs";
      upstream_tests = 4; verdict = Consistent;
      occx_check = "unit expansion clock format";
      note =
        "locale precedence, C/POSIX 24h, strftime and \
         native pattern parsers; glibc nl_langinfo arm \
         platform-excluded" };
    { upstream_file = "src/motion.rs"; upstream_tests = 2;
      verdict = Consistent;
      occx_check = "unit expansion motion reduced";
      note = "reduced-motion indicator fallback + plain shimmer" };
    { upstream_file = "src/bottom_pane/scroll_state.rs";
      upstream_tests = 2; verdict = Consistent;
      occx_check = "unit expansion scroll state";
      note = "wrap navigation, page/jump clamping, visibility" };
    { upstream_file = "src/goal_display.rs";
      upstream_tests = 2; verdict = Consistent;
      occx_check = "unit expansion goal display";
      note = "compact elapsed + usage summary" };
    { upstream_file = "src/chatwidget/status_state.rs";
      upstream_tests = 2; verdict = True_diff_fixed;
      occx_check = "unit expansion status state";
      note =
        "no executable guardian-aggregate / retry-header \
         surface; added to codex_status_indicator_surface" };
    { upstream_file = "src/width.rs"; upstream_tests = 5;
      verdict = True_diff_fixed;
      occx_check = "unit expansion width";
      note =
        "usable_content_width missing and physical rows \
         lacked ambiguous promotion / cluster straddle; \
         added physical_row_count_mode" };
    { upstream_file = "src/terminal_title.rs";
      upstream_tests = 6; verdict = Consistent;
      occx_check = "unit expansion terminal title";
      note =
        "sanitize, invisible-format strip, 240-char \
         truncation, OSC0 BEL, ASCII screen title" };
    { upstream_file = "src/notifications/osc.rs";
      upstream_tests = 5; verdict = True_diff_fixed;
      occx_check = "unit expansion osc notifications";
      note =
        "OSC777 ended BEL not ST, control chars and ';' \
         unsanitized, no max-body ellipsis truncation" };
    { upstream_file = "src/status/helpers.rs";
      upstream_tests = 7; verdict = True_diff_fixed;
      occx_check = "unit expansion status helpers";
      note =
        "compose_agents_summary lacked cwd/home/foreign \
         relativization; format_directory_display lacked \
         max_width=0 empty" };
    { upstream_file = "src/key_hint.rs";
      upstream_tests = 12; verdict = True_diff_fixed;
      occx_check = "unit expansion key hint";
      note =
        "is_press/bindings_is_pressed/ctrl_alt had no \
         executable surface in codex_key_hint" };
    { upstream_file = "src/live_wrap.rs";
      upstream_tests = 6; verdict = Consistent;
      occx_check = "unit expansion live wrap";
      note =
        "hard wrap, emoji/CJK, sound-mark grapheme, \
         fragmentation invariance, newline, rewrap" };
    { upstream_file = "src/additional_dirs.rs";
      upstream_tests = 6; verdict = Consistent;
      occx_check = "unit expansion additional dirs";
      note = "add-dir warning gate per permission profile" };
    { upstream_file = "src/exec_command.rs";
      upstream_tests = 4; verdict = Consistent;
      occx_check = "unit expansion exec command";
      note =
        "escape, bash/zsh -lc strip, split round-trip, \
         windows path preserved" } ]

let upstream_denominator = 7_407
let upstream_files = 717
let registered_before_expansion = 61
let expansion_mapped_tests =
  List.fold_left (fun acc c -> acc + c.upstream_tests) 0
    expansion_clusters

let parallel_registered = 11
let overlap_with_parallel = 4

let registered_total =
  registered_before_expansion + parallel_registered
  + expansion_mapped_tests - overlap_with_parallel

let residual_tests = upstream_denominator - registered_total

let expansion_registry_pin =
  mapped_tests = registered_before_expansion
  && expansion_mapped_tests = 63
  && registered_total = 131
  && residual_tests = 7_276
  && List.length expansion_clusters = 13

(* ---- consent/version expansion (tui line, second round) ----
   Registered before this round: 131 of 7,407.  This round
   pins 40 further upstream tests across 15 clusters in
   codex_unit_test_consent_version_surface_checks
   (fail-open first): keymap consent 2 + unicode consent
   boundary 1, security_setup 1, safety_buffering 2,
   backend_banners 2, workspace_messages 2,
   session_queue_commands 1, assistant_directives 6,
   terminal_hyperlinks 2, notifications 3,
   clipboard_html 2, app_command 2,
   app_server_approval_conversions 2, network_policy 1,
   update_versions 11.  Registered total 171, residual
   7,236; no cross-track sums.
   Lion four-way classification: pure semantic 40 pinned
   above; mock IO frozen (network_policy shared-client
   revocation 1, MCP elicitation consent overlay 1,
   resume_permissions config build 1); blocked/platform
   (windows/macos cfg arms in selected files, not
   fake-mapped on Linux); implementation detail / golden
   frozen (clipboard_html snapshots 2 + table-fence
   preference 1, terminal_hyperlinks 50k-token perf 2,
   decorated-emoji buffer marking 1, cursor-sentinel
   remap 1).  PTY frame-sequence criteria remain the
   journey pins of the first expansion; none counted here.
   True differences fixed this round: consent non-ASCII
   validation had no executable surface
   (codex_keymap_runtime_surface.validate_consent_bindings);
   safety_retry_fork_point did not reject an in-progress
   previous turn; backend banner blank checks were
   ASCII-trim where upstream is Unicode trim;
   security_notice_valid, workspace headline selection,
   granted permission profile conversion, network
   destinations and app-command debug redaction had types
   or plans but no executable semantics. *)

let consent_version_clusters =
  [ { upstream_file = "src/keymap/consent_tests.rs";
      upstream_tests = 2; verdict = True_diff_fixed;
      occx_check = "unit consent version consent keymap";
      note = "no consent validation surface existed" };
    { upstream_file = "src/keymap/unicode_tests.rs";
      upstream_tests = 1; verdict = True_diff_fixed;
      occx_check = "unit consent version consent keymap";
      note = "consent boundary case only; other 7 stay frozen" };
    { upstream_file = "src/security_setup_tests.rs";
      upstream_tests = 1; verdict = True_diff_fixed;
      occx_check = "unit consent version security setup";
      note = "Notice type existed without valid()" };
    { upstream_file = "src/app/safety_buffering_tests.rs";
      upstream_tests = 2; verdict = True_diff_fixed;
      occx_check = "unit consent version safety buffering";
      note = "in-progress previous turn was accepted" };
    { upstream_file = "src/backend_banners_tests.rs";
      upstream_tests = 2; verdict = True_diff_fixed;
      occx_check = "unit consent version backend banners";
      note = "ASCII trim accepted Unicode-blank title/slug" };
    { upstream_file = "src/workspace_messages_tests.rs";
      upstream_tests = 2; verdict = True_diff_fixed;
      occx_check = "unit consent version workspace messages";
      note = "headline selection had no executable surface" };
    { upstream_file = "src/session_queue_commands_tests.rs";
      upstream_tests = 1; verdict = True_diff_fixed;
      occx_check = "unit consent version session queue";
      note =
        "unknown-variant prefix compared at 46 bytes, never \
         matching the 51-byte upstream prefix" };
    { upstream_file = "src/assistant_directives_tests.rs";
      upstream_tests = 6; verdict = Consistent;
      occx_check = "unit consent version assistant directives";
      note = "grammar, rejection and scan-budget semantics" };
    { upstream_file = "src/terminal_hyperlinks_tests.rs";
      upstream_tests = 2; verdict = Consistent;
      occx_check = "unit consent version terminal hyperlinks";
      note = "oversized destination plain; delimiter trim" };
    { upstream_file = "src/notifications/mod.rs";
      upstream_tests = 3; verdict = Consistent;
      occx_check = "unit consent version notifications";
      note = "explicit method wins; OSC9 terminal table" };
    { upstream_file = "src/clipboard_html_tests.rs";
      upstream_tests = 2; verdict = Consistent;
      occx_check = "unit consent version clipboard html";
      note = "event semantics; snapshots frozen as golden" };
    { upstream_file = "src/app_command_tests.rs";
      upstream_tests = 2; verdict = True_diff_fixed;
      occx_check = "unit consent version app command redaction";
      note = "no command debug rendering surface" };
    { upstream_file = "src/app_server_approval_conversions.rs";
      upstream_tests = 2; verdict = True_diff_fixed;
      occx_check = "unit consent version approval conversions";
      note = "conversion was a plan tuple, not executable" };
    { upstream_file =
        "src/app_server_session/network_policy_tests.rs";
      upstream_tests = 1; verdict = True_diff_fixed;
      occx_check = "unit consent version network policy";
      note =
        "missing-field case pinned; shared-client revocation \
         frozen as mock IO" };
    { upstream_file = "src/update_versions.rs";
      upstream_tests = 11; verdict = Consistent;
      occx_check = "unit consent version update versions";
      note = "semver, daemon compat and notice kinds" } ]

let consent_version_mapped_tests =
  List.fold_left (fun acc c -> acc + c.upstream_tests) 0
    consent_version_clusters

let registered_total_after_consent_version =
  registered_total + consent_version_mapped_tests

let residual_after_consent_version =
  upstream_denominator - registered_total_after_consent_version

let consent_version_registry_pin =
  consent_version_mapped_tests = 40
  && List.length consent_version_clusters = 15
  && registered_total_after_consent_version = 171
  && residual_after_consent_version = 7_236

(* ---- bottom_pane expansion (tui line, third round) ----
   Largest remaining pure cluster src/bottom_pane (1,293
   of 7,407).  Census chunk = first 720 tests in path
   order (app_link_view.rs .. hooks_browser_view.rs, 43
   files with tests), classified per test in
   codex_unit_test_bottom_pane_census: pure semantic 445,
   snapshot golden 182, mock IO 50, render frame 42,
   platform blocked 1.  Census classification alone does
   not reduce the residual; only executable semantic pins
   count.  This round pins 136 of the 720 in
   codex_unit_test_bottom_pane_checks (124 pure semantic
   + 8 mock-IO and 4 snapshot tests whose assertion
   semantics are state-machine, pinned without their IO /
   golden parts), fail-open first: approval overlay 16,
   app-link trust rejection 12, hooks browser trust 10,
   parent-owned input gate 2, slash shutdown completion
   10, command popup 12, history search 8, composer plain
   semantics 38 + agents navigation 2 + blockquote paste
   4 + embedded 1 + popup dismissed-token identity 3,
   history dedupe/search 2, custom prompt prefill 7,
   feedback view/note 7, effort ignition 4.
   Registered 171 -> 307, residual 7,236 -> 7,100; no
   cross-track sums.  The 700 target was the census
   chunk size, not a pin count: 584 of the chunk stay
   frozen by census category (snapshot golden / mock IO
   / render frame / platform) or as unpinned pure
   semantic (321), registered here, not fake-cleared.
   True differences fixed (assertions not weakened):
   shutdown commands had an implicit popup selection and
   Enter dispatched from a prefix; slash completion
   tail/cursor rules; Esc/Tab/Enter composer dispatch
   (empty shell Esc, exact-shutdown Tab submit, queue
   respect, draft retention); unknown slash with path or
   leading space was a command error instead of literal;
   history search lost draft/cursor on Esc/Ctrl+C and on
   no-match; blockquote paste unimplemented; quit/btw
   shown in empty slash filter; parent-owned threads had
   no input gate; DuringTask::Disable commands dispatched
   while running; large-paste numbering reused suffixes
   and pending-paste cleanup matched substrings (deleted
   first paste stayed alive via the surviving #2 label);
   Tab submitted bang shell commands while idle and
   refused to queue them while running; slash-led queue
   validated unknown commands; leading-space bang queued
   as shell instead of Literal; bash mode was recomputed
   from text so deleting a prefix exposed a bang as shell
   mode; image numbering did not reuse freed numbers;
   cursor inside an atomic element edited its interior;
   app-link, hooks-browser, feedback and custom-prompt
   views had no executable state machines (trust
   fail-closed now: untrusted/modified hooks never
   active or toggleable, app-link https/host/credential
   rejection, background prefill never overwrites typing).
   ococ overlap registered only; no replacement. *)

let bottom_pane_clusters =
  [ { upstream_file = "src/bottom_pane/chat_composer.rs";
      upstream_tests = 38; verdict = True_diff_fixed;
      occx_check = "unit bottom pane";
      note = "plain subset; vim/mention-target stay frozen" };
    { upstream_file = "src/bottom_pane/approval_overlay.rs";
      upstream_tests = 16; verdict = True_diff_fixed;
      occx_check = "unit bottom pane";
      note = "decision semantics fail-closed" };
    { upstream_file = "src/bottom_pane/app_link_view.rs";
      upstream_tests = 12; verdict = True_diff_fixed;
      occx_check = "unit bottom pane";
      note = "new state machine; untrusted URLs rejected" };
    { upstream_file = "src/bottom_pane/command_popup.rs";
      upstream_tests = 12; verdict = True_diff_fixed;
      occx_check = "unit bottom pane";
      note = "shutdown implicit selection removed" };
    { upstream_file =
        "src/bottom_pane/chat_composer/slash_input.rs";
      upstream_tests = 10; verdict = True_diff_fixed;
      occx_check = "unit bottom pane";
      note = "shutdown completion and tail rules" };
    { upstream_file = "src/bottom_pane/hooks_browser_view.rs";
      upstream_tests = 10; verdict = True_diff_fixed;
      occx_check = "unit bottom pane";
      note = "new state machine; trust fail-closed" };
    { upstream_file =
        "src/bottom_pane/chat_composer/history_search.rs";
      upstream_tests = 8; verdict = True_diff_fixed;
      occx_check = "unit bottom pane";
      note = "draft/cursor restore; vim arms frozen" };
    { upstream_file =
        "src/bottom_pane/custom_prompt_view_tests.rs";
      upstream_tests = 7; verdict = True_diff_fixed;
      occx_check = "unit bottom pane";
      note = "background prefill preserves typing" };
    { upstream_file = "src/bottom_pane/feedback_view.rs";
      upstream_tests = 5; verdict = True_diff_fixed;
      occx_check = "unit bottom pane";
      note = "issue URL routing and success copy" };
    { upstream_file =
        "src/bottom_pane/chat_composer/blockquote_paste_tests.rs";
      upstream_tests = 4; verdict = True_diff_fixed;
      occx_check = "unit bottom pane";
      note = "blockquote paste was unimplemented" };
    { upstream_file =
        "src/bottom_pane/effort_ignition_tests.rs";
      upstream_tests = 4; verdict = Consistent;
      occx_check = "unit bottom pane";
      note = "state semantics; render arms frozen" };
    { upstream_file =
        "src/bottom_pane/chat_composer/popup_state_tests.rs";
      upstream_tests = 3; verdict = True_diff_fixed;
      occx_check = "unit bottom pane";
      note = "dismissed-token occurrence identity" };
    { upstream_file =
        "src/bottom_pane/chat_composer/agents_navigation_tests.rs";
      upstream_tests = 2; verdict = True_diff_fixed;
      occx_check = "unit bottom pane";
      note = "parent-owned gate; navigation frozen" };
    { upstream_file = "src/bottom_pane/chat_composer_history.rs";
      upstream_tests = 2; verdict = Consistent;
      occx_check = "unit bottom pane";
      note = "dedupe and search boundaries" };
    { upstream_file =
        "src/bottom_pane/feedback_note_view_tests.rs";
      upstream_tests = 2; verdict = True_diff_fixed;
      occx_check = "unit bottom pane";
      note = "empty note omitted; cancel submits nothing" };
    { upstream_file =
        "src/bottom_pane/chat_composer/embedded_input_tests.rs";
      upstream_tests = 1; verdict = Consistent;
      occx_check = "unit bottom pane";
      note = "plain-text composer literal prefixes" } ]

let bottom_pane_mapped_tests =
  List.fold_left (fun acc c -> acc + c.upstream_tests) 0
    bottom_pane_clusters

let registered_total_after_bottom_pane =
  registered_total_after_consent_version
  + bottom_pane_mapped_tests

let residual_after_bottom_pane =
  upstream_denominator - registered_total_after_bottom_pane

let bottom_pane_registry_pin =
  bottom_pane_mapped_tests = 136
  && List.length bottom_pane_clusters = 16
  && registered_total_after_bottom_pane = 307
  && residual_after_bottom_pane = 7_100

(* ---- fourth expansion: bottom_pane tail (tui line,
   2026-12-26) ----
   Census chunk = remaining 573 bottom_pane tests
   (list_selection_view .. warnings_view_tests, 43 files)
   classified in codex_unit_test_bottom_pane_tail_census:
   pure semantic 371, snapshot golden 148, render frame
   47, mock IO 7, platform blocked 0; with round three
   the bottom_pane census closes at 1,293.  Census
   classification alone does not reduce the residual.
   Executable pins this round: 123 in
   codex_unit_test_bottom_pane_tail_checks, fail-open
   first: MCP elicitation 17 (consent ambiguous binding,
   persist meta, exact numeric bounds, FIFO/dismiss),
   request_user_input 34 (uncommitted/highlighted/draft
   answers submit empty, queue/dismiss/interrupt,
   auto-resolution expiry empty map), slash_commands
   gating 16 (disabled commands do not resolve),
   user_verification 3, warnings 3 (unvisited pages not
   dismissed), status_line_setup 11, title_setup 11,
   list_selection_view 11, textarea 10,
   multi_select_picker 3, mentions search_catalog 3,
   pending_thread_approvals 1.  Already registered
   inside this chunk from earlier rounds (paste_burst 5,
   scroll_state 2, request_user_input 3, textarea 6) are
   not re-counted.  Registered 307 -> 430, residual
   7,100 -> 6,977; no cross-track sums.  The rest of the
   chunk stays frozen by census category or as unpinned
   pure semantic, not fake-cleared.
   True differences fixed (assertions not weakened):
   slash feature gating had no executable surface
   (disabled worktree/dot/voice/goal resolved for
   dispatch); MCP elicitation had only a declaration
   registry (no schema parse, approval fallback, persist
   meta, numeric bounds, queue/dismiss, consent binding
   validation); request-user-input overlay had no
   queue/committed/auto-resolution layer (highlighted or
   draft answers could be submitted as answers);
   option_rows always appended "None of the above" even
   when is_other was false; status-line item ids had no
   parse surface (legacy aliases, task-progress);
   textarea set_text_clearing_elements / home-end
   variants missing; user-verification and warnings
   views had no executable surfaces.
   ococ overlap registered only; no replacement. *)

let bottom_pane_tail_clusters =
  [ { upstream_file = "src/bottom_pane/request_user_input/mod.rs";
      upstream_tests = 34; verdict = True_diff_fixed;
      occx_check = "unit bottom pane tail";
      note = "queue/committed/auto-resolution; uncommitted submits empty" };
    { upstream_file = "src/bottom_pane/mcp_server_elicitation.rs";
      upstream_tests = 16; verdict = True_diff_fixed;
      occx_check = "unit bottom pane tail";
      note = "new state machine; persist/numeric fail-closed" };
    { upstream_file = "src/bottom_pane/slash_commands.rs";
      upstream_tests = 16; verdict = True_diff_fixed;
      occx_check = "unit bottom pane tail";
      note = "feature gating was missing; disabled resolves no more" };
    { upstream_file = "src/bottom_pane/status_line_setup.rs";
      upstream_tests = 11; verdict = True_diff_fixed;
      occx_check = "unit bottom pane tail";
      note = "status item parse surface added" };
    { upstream_file = "src/bottom_pane/title_setup.rs";
      upstream_tests = 11; verdict = Consistent;
      occx_check = "unit bottom pane tail";
      note = "canonical/legacy ids and kebab parse" };
    { upstream_file = "src/bottom_pane/list_selection_view.rs";
      upstream_tests = 11; verdict = Consistent;
      occx_check = "unit bottom pane tail";
      note = "search/tabs/disabled/shortcut/page/side-layout" };
    { upstream_file = "src/bottom_pane/textarea.rs";
      upstream_tests = 10; verdict = True_diff_fixed;
      occx_check = "unit bottom pane tail";
      note = "set_text_clearing_elements and home/end variants added" };
    { upstream_file = "src/bottom_pane/multi_select_picker.rs";
      upstream_tests = 3; verdict = Consistent;
      occx_check = "unit bottom pane tail";
      note = "non-orderable cannot move or be crossed" };
    { upstream_file = "src/bottom_pane/mentions_v2/search_catalog.rs";
      upstream_tests = 3; verdict = Consistent;
      occx_check = "unit bottom pane tail";
      note = "plugin mention naming bounds" };
    { upstream_file = "src/bottom_pane/user_verification_tests.rs";
      upstream_tests = 3; verdict = True_diff_fixed;
      occx_check = "unit bottom pane tail";
      note = "new view; cancel available in both states" };
    { upstream_file = "src/bottom_pane/warnings_view_tests.rs";
      upstream_tests = 3; verdict = True_diff_fixed;
      occx_check = "unit bottom pane tail";
      note = "new view; unvisited pages never dismissed" };
    { upstream_file =
        "src/bottom_pane/mcp_server_elicitation_consent_tests.rs";
      upstream_tests = 1; verdict = True_diff_fixed;
      occx_check = "unit bottom pane tail";
      note = "ambiguous control binding cannot accept" };
    { upstream_file = "src/bottom_pane/pending_thread_approvals.rs";
      upstream_tests = 1; verdict = Consistent;
      occx_check = "unit bottom pane tail";
      note = "empty height zero" } ]

let bottom_pane_tail_mapped_tests =
  List.fold_left (fun acc c -> acc + c.upstream_tests) 0
    bottom_pane_tail_clusters

let registered_total_after_bottom_pane_tail =
  registered_total_after_bottom_pane + bottom_pane_tail_mapped_tests

let residual_after_bottom_pane_tail =
  upstream_denominator - registered_total_after_bottom_pane_tail

let bottom_pane_tail_registry_pin =
  bottom_pane_tail_mapped_tests = 123
  && List.length bottom_pane_tail_clusters = 13
  && registered_total_after_bottom_pane_tail = 430
  && residual_after_bottom_pane_tail = 6_977

(* ---- fifth expansion: chatwidget main path (tui line,
   2026-12-26) ----
   Census chunk = composer_submission 88 + approval
   requests 10 + input_queue 2 + interrupts 3 + slash
   command args 2 = 105, classified in
   codex_unit_test_chatwidget_main_path_census: pure
   semantic 73, mock IO 19, render frame 8, snapshot
   golden 5, platform blocked 0.  Census alone does not
   reduce the residual.  Executable pins this round: 58
   in codex_unit_test_chatwidget_main_path_checks,
   fail-open first: parent-owned blocks direct input /
   slash / shell / settings shortcuts and preserves
   queued input, archived view preserves steer + initial
   prompt, hidden-shell paste stays literal through
   history / queue / queue-edit / interrupt / rejection
   restores, approval write-stdin subject never leaks
   terminal input, queue drain pauses (compact pending,
   recovered, picker, suppression).  Snapshot/render
   entries pinned on wording/state assertion only.
   Registered 430 -> 488, residual 6,977 -> 6,919; no
   cross-track sums.  Rest of chunk stays frozen by
   census category (cloud/dot/reconnect mock IO, frame
   goldens) or as unpinned pure semantic, not
   fake-cleared.
   True differences fixed (assertions not weakened):
   history-cell approval decision line used a plain
   space-join snippet (leaked bash -lc wrapper and
   embedded newlines, no 80-grapheme truncation),
   network one-time approval said "this request" where
   upstream says "this time", denied wording and
   empty-command "this request" fallback were missing,
   network-policy amendment wording was invented; all
   aligned to approvals.rs.  ChatWidget submission /
   input-queue had no executable reducer surface
   (queue categories, drain gate, enter gate, edit-most-
   recent, interrupt restore, placeholder remap, mention
   selection, display flattening, approval subject /
   network target now transcribed in
   codex_chatwidget_submission_queue_state).
   ococ overlap registered only; no replacement. *)

let chatwidget_main_path_clusters =
  [ { upstream_file = "src/chatwidget/tests/composer_submission.rs";
      upstream_tests = 41; verdict = True_diff_fixed;
      occx_check = "unit chatwidget main path";
      note = "parent-owned/archived fail-closed; hidden shell literal" };
    { upstream_file = "src/chatwidget/tests/approval_requests.rs";
      upstream_tests = 10; verdict = True_diff_fixed;
      occx_check = "unit chatwidget main path";
      note = "decision snippet/wording fixed; stdin subject sealed" };
    { upstream_file = "src/chatwidget/input_queue.rs";
      upstream_tests = 2; verdict = True_diff_fixed;
      occx_check = "unit chatwidget main path";
      note = "preview categories separate; clear resets queues" };
    { upstream_file = "src/chatwidget/interrupts.rs";
      upstream_tests = 3; verdict = Consistent;
      occx_check = "unit chatwidget main path";
      note = "resolved prompt matching by approval id" };
    { upstream_file = "src/chatwidget/slash_command_args_tests.rs";
      upstream_tests = 2; verdict = Consistent;
      occx_check = "unit chatwidget main path";
      note = "positional/switch/boolean parse and errors" } ]

let chatwidget_main_path_mapped_tests =
  List.fold_left (fun acc c -> acc + c.upstream_tests) 0
    chatwidget_main_path_clusters

let registered_total_after_chatwidget_main_path =
  registered_total_after_bottom_pane_tail
  + chatwidget_main_path_mapped_tests

let residual_after_chatwidget_main_path =
  upstream_denominator - registered_total_after_chatwidget_main_path

let chatwidget_main_path_registry_pin =
  chatwidget_main_path_mapped_tests = 58
  && List.length chatwidget_main_path_clusters = 5
  && registered_total_after_chatwidget_main_path = 488
  && residual_after_chatwidget_main_path = 6_919

(* ---- sixth expansion: chatwidget slash + permissions
   (tui line, 2026-12-26) ----
   Census chunk = slash_commands 160 + permissions 54
   = 214, classified in
   codex_unit_test_chatwidget_slash_permission_census:
   pure semantic 116, mock IO 10, render frame 26,
   snapshot golden 48, platform blocked 14 (windows
   sandbox arms, not fake-mapped on Linux).  Census alone
   does not reduce the residual.  Executable pins this
   round: 72 in
   codex_unit_test_chatwidget_slash_permission_checks,
   fail-open first: disabled pets silent, side/review/
   task-blocked dispatch rejected, session-switch and
   live-queue blocking, parent-owned compact, unknown/
   disabled/auto-review permission rejection, full-access
   always confirms, diff-profile only for a matching
   local-daemon workspace, PR lookup skip under managed
   network.  Snapshot/render entries pinned on wording/
   state assertion only.  Registered 488 -> 560, residual
   6,919 -> 6,847; no cross-track sums.  Rest of chunk
   stays frozen by census category (copy-picker/clipboard
   and terminal-capability mock IO, frame/golden format,
   windows platform) or as unpinned pure semantic
   (persistent-mode catalog, copy-picker navigation,
   rename suggestion race), not fake-cleared.
   True differences fixed (assertions not weakened):
   dispatch had no executable gate (disabled-pets, side,
   review and task-blocked commands resolved to actions),
   queued slash had no drain table, goal/usage/raw/mcp/
   keymap/pets inline arms had no verbatim usage-error
   surface, and permission selection had no unknown/
   disabled/auto-review rejection or popup ordering;
   now transcribed in
   codex_chatwidget_slash_permission_state.
   ococ overlap registered only; no replacement. *)

let chatwidget_slash_permission_clusters =
  [ { upstream_file = "src/chatwidget/tests/slash_commands.rs";
      upstream_tests = 52; verdict = True_diff_fixed;
      occx_check = "unit chatwidget slash permission";
      note = "dispatch gates/queued drain/goal/usage fail-closed" };
    { upstream_file = "src/chatwidget/tests/permissions.rs";
      upstream_tests = 20; verdict = True_diff_fixed;
      occx_check = "unit chatwidget slash permission";
      note = "unknown/disabled/auto-review rejected; full-access confirms" } ]

let chatwidget_slash_permission_mapped_tests =
  List.fold_left (fun acc c -> acc + c.upstream_tests) 0
    chatwidget_slash_permission_clusters

let registered_total_after_chatwidget_slash_permission =
  registered_total_after_chatwidget_main_path
  + chatwidget_slash_permission_mapped_tests

let residual_after_chatwidget_slash_permission =
  upstream_denominator
  - registered_total_after_chatwidget_slash_permission

let chatwidget_slash_permission_registry_pin =
  chatwidget_slash_permission_mapped_tests = 72
  && List.length chatwidget_slash_permission_clusters = 2
  && registered_total_after_chatwidget_slash_permission = 560
  && residual_after_chatwidget_slash_permission = 6_847

(* ---- seventh expansion: chatwidget plan + exec + review
   (tui line, 2026-12-26) ----
   Census chunk = plan_mode 65 + exec_flow 54 +
   review_mode 44 = 163, classified in
   codex_unit_test_chatwidget_plan_exec_review_census:
   pure semantic 106, mock IO 0, render frame 14,
   snapshot golden 43, platform blocked 0 (no windows
   arm in this chunk).  Census alone does not reduce the
   residual.  Executable pins this round: 81 in
   codex_unit_test_chatwidget_plan_exec_review_checks,
   fail-open first: plan popup gating (replay, queued,
   no proposed plan, steer after plan, rate-limit
   pending, duplicate), clear-context disabled without
   default mode or approved (non-blank) plan, mode
   switch blocked mid-turn, unavailable model blocks
   submit, reasoning scope prompt rules, orphan exec
   end never flushes a running exploring cell and is
   not misclassified on overlap, multiline prefix hides
   the execpolicy option, untrusted patch shows the
   approval modal, review prompt item never rendered,
   esc in review warns without interrupting, empty
   custom review prompt never sends, budget-limited
   completion restores queued input without submitting.
   Snapshot/render entries pinned on wording/state
   assertion only.  Registered 560 -> 641, residual
   6,847 -> 6,766; no cross-track sums.  Rest of chunk
   stays frozen by census category (frame/golden
   format) or as unpinned pure semantic (plugin link
   catalog, copy/export adjacency, replay rendering),
   not fake-cleared.  True differences fixed (assertions
   not weakened): plan popup had no executable gate,
   clear-context had no disabled-reason surface, mode
   switch had no mid-turn block, orphan exec end had no
   exploring-cell protection, review steer routing and
   interrupt restore ordering had no executable state;
   now transcribed in
   codex_chatwidget_plan_exec_review_state.
   ococ overlap registered only; no replacement. *)

let chatwidget_plan_exec_review_clusters =
  [ { upstream_file = "src/chatwidget/tests/plan_mode.rs";
      upstream_tests = 35; verdict = True_diff_fixed;
      occx_check = "unit chatwidget plan exec review";
      note = "popup gate/clear-context/mode-switch fail-closed" };
    { upstream_file = "src/chatwidget/tests/exec_flow.rs";
      upstream_tests = 23; verdict = True_diff_fixed;
      occx_check = "unit chatwidget plan exec review";
      note = "orphan end/exploring/wait-status/approval modal" };
    { upstream_file = "src/chatwidget/tests/review_mode.rs";
      upstream_tests = 23; verdict = True_diff_fixed;
      occx_check = "unit chatwidget plan exec review";
      note = "steer routing/interrupt restore/ctrl-c fail-closed" } ]

let chatwidget_plan_exec_review_mapped_tests =
  List.fold_left (fun acc c -> acc + c.upstream_tests) 0
    chatwidget_plan_exec_review_clusters

let registered_total_after_chatwidget_plan_exec_review =
  registered_total_after_chatwidget_slash_permission
  + chatwidget_plan_exec_review_mapped_tests

let residual_after_chatwidget_plan_exec_review =
  upstream_denominator
  - registered_total_after_chatwidget_plan_exec_review

let chatwidget_plan_exec_review_registry_pin =
  chatwidget_plan_exec_review_mapped_tests = 81
  && List.length chatwidget_plan_exec_review_clusters = 3
  && registered_total_after_chatwidget_plan_exec_review = 641
  && residual_after_chatwidget_plan_exec_review = 6_766

(* ---- eighth expansion: chatwidget questions + guardian
   + MCP startup (tui line, 2026-12-26) ----
   Census chunk = questions 45 + question turn-end 10 +
   question notifications 4 + guardian 15 + MCP startup
   32 = 106, classified in
   codex_unit_test_chatwidget_question_guardian_mcp_census:
   pure semantic 83, mock IO 4 (reconnect/desktop/mention
   lookup/snapshot replay harness), render frame 8,
   snapshot golden 11, platform blocked 0 (no windows/
   macOS arm in this chunk).  Census alone does not
   reduce the residual.  Executable pins this round: 91
   in codex_unit_test_chatwidget_question_guardian_mcp_checks
   (questions 41, turn-end 8, notifications 4, guardian
   12, MCP startup 26), fail-open first: unavailable/
   blocked/disconnected send keeps the answer with skip
   only under an enabled delivery lock, blank never
   submits, oversized JSON-escaped reply rejected whole,
   titles never attach skills, empty-title recall never
   queues a command, blocked/archived views never recall
   over a draft, guardian approval silent vs denial/
   timeout surfacing with recent-denial recording, and
   pending MCP startup neither blocks queued input nor
   unblocks foreground review/shell/compaction.  Snapshot/
   render entries pinned on state/wording only.
   Registered 641 -> 732, residual 6,766 -> 6,675; no
   cross-track sums.  Rest of chunk stays frozen by
   census category (frame/golden format, vim/history
   editor rendering) or as unpinned pure semantic
   (markdown transcript equality, spacing layout), not
   fake-cleared.  True difference fixed (assertions not
   weakened): Codex_async_question_state.truncate_text
   kept a bare 30-grapheme prefix for notification
   titles where upstream text_formatting::truncate_text
   keeps max-3 + "..." (27 + "..." at limit 30, "he..."
   at limit 5); now delegates to
   Codex_precision_table_text.truncate_text and the prior
   wrong pin was corrected to the upstream value.  New
   production state machine
   codex_chatwidget_question_guardian_mcp_state.
   ococ overlap registered only; no replacement. *)

let chatwidget_question_guardian_mcp_clusters =
  [ { upstream_file = "src/chatwidget/tests/questions_tests.rs";
      upstream_tests = 41; verdict = True_diff_fixed;
      occx_check = "unit chatwidget question guardian mcp";
      note = "delivery/skip/blank/oversized/blocked fail-closed" };
    { upstream_file =
        "src/chatwidget/tests/question_turn_end_tests.rs";
      upstream_tests = 8; verdict = Consistent;
      occx_check = "unit chatwidget question guardian mcp";
      note = "no merge into main draft; only own-turn error retires" };
    { upstream_file =
        "src/chatwidget/tests/question_notifications_tests.rs";
      upstream_tests = 4; verdict = True_diff_fixed;
      occx_check = "unit chatwidget question guardian mcp";
      note = "notify once, settings, 27+ellipsis title bound" };
    { upstream_file = "src/chatwidget/tests/guardian.rs";
      upstream_tests = 12; verdict = Consistent;
      occx_check = "unit chatwidget question guardian mcp";
      note = "approval silent; denial/timeout surface; ring cap" };
    { upstream_file = "src/chatwidget/tests/mcp_startup.rs";
      upstream_tests = 26; verdict = Consistent;
      occx_check = "unit chatwidget question guardian mcp";
      note = "pending neither blocks queue nor unblocks foreground" } ]

let chatwidget_question_guardian_mcp_mapped_tests =
  List.fold_left (fun acc c -> acc + c.upstream_tests) 0
    chatwidget_question_guardian_mcp_clusters

let registered_total_after_chatwidget_question_guardian_mcp =
  registered_total_after_chatwidget_plan_exec_review
  + chatwidget_question_guardian_mcp_mapped_tests

let residual_after_chatwidget_question_guardian_mcp =
  upstream_denominator
  - registered_total_after_chatwidget_question_guardian_mcp

let chatwidget_question_guardian_mcp_registry_pin =
  chatwidget_question_guardian_mcp_mapped_tests = 91
  && List.length chatwidget_question_guardian_mcp_clusters = 5
  && registered_total_after_chatwidget_question_guardian_mcp = 732
  && residual_after_chatwidget_question_guardian_mcp = 6_675

(* ---- ninth expansion: chatwidget app_server + usage +
   startup_submission (tui line, 2026-12-26) ----
   Census chunk = app_server 53 + usage 35 +
   startup_submission 13 = 101, classified in
   codex_unit_test_chatwidget_appserver_usage_startup_census:
   pure semantic 85, mock IO 5 (image-prep/voice/cloud/
   connecting/hidden-member harness), snapshot golden 10,
   platform blocked 1 (windows path arm in thread
   settings).  Census alone does not reduce the residual.
   Executable pins this round: 101 in
   codex_unit_test_chatwidget_appserver_usage_startup_checks
   (app_server 53, usage 35, startup 13), fail-open
   first: invalid install/elicitation URLs declined
   (file/http/custom/credentialed), safety retry never
   enables Daybreak, never in side conversation, closes
   on completion/response/hidden update, reset
   redemption idempotent (AlreadyRedeemed success,
   retry reuses key, wrong key never starts),
   undismissable in flight yet Ctrl-C quits, account
   change invalidates pending reset/menu refresh, and
   confirmed startup draft submits exactly once only
   when session/model/destination/protected-view gates
   clear, with edit/disconnect/parent-owned/merged
   cancelling without losing the draft.  Snapshot
   entries pinned on state/wording only; golden format
   and the windows path arm stay frozen, not
   fake-cleared.  Registered 732 -> 833, residual
   6,675 -> 6,574; no cross-track sums.  New production
   state machine
   codex_chatwidget_appserver_usage_startup_state,
   reusing Codex_safety_buffering_state wording/URL and
   Codex_app_link_view.validate_external_url.
   ococ overlap registered only; no replacement. *)

let chatwidget_appserver_usage_startup_clusters =
  [ { upstream_file = "src/chatwidget/tests/app_server.rs";
      upstream_tests = 53; verdict = Consistent;
      occx_check = "unit chatwidget appserver usage startup";
      note = "url decline; safety retry gates; error notices" };
    { upstream_file = "src/chatwidget/tests/usage.rs";
      upstream_tests = 35; verdict = Consistent;
      occx_check = "unit chatwidget appserver usage startup";
      note = "reset idempotent; account change invalidates" };
    { upstream_file =
        "src/chatwidget/tests/startup_submission_tests.rs";
      upstream_tests = 13; verdict = Consistent;
      occx_check = "unit chatwidget appserver usage startup";
      note = "exactly once; cancel keeps draft; recall order" } ]

let chatwidget_appserver_usage_startup_mapped_tests =
  List.fold_left (fun acc c -> acc + c.upstream_tests) 0
    chatwidget_appserver_usage_startup_clusters

let registered_total_after_chatwidget_appserver_usage_startup =
  registered_total_after_chatwidget_question_guardian_mcp
  + chatwidget_appserver_usage_startup_mapped_tests

let residual_after_chatwidget_appserver_usage_startup =
  upstream_denominator
  - registered_total_after_chatwidget_appserver_usage_startup

let chatwidget_appserver_usage_startup_registry_pin =
  chatwidget_appserver_usage_startup_mapped_tests = 101
  && List.length chatwidget_appserver_usage_startup_clusters = 3
  && registered_total_after_chatwidget_appserver_usage_startup
     = 833
  && residual_after_chatwidget_appserver_usage_startup = 6_574

(* ---- tenth expansion: chatwidget popups + settings
   (tui line, 2026-12-26) ----
   Census chunk = popups_and_settings 99, classified in
   codex_unit_test_chatwidget_popups_settings_census:
   pure semantic 47, mock IO 2 (tempdir config harness),
   snapshot golden 50, platform blocked 0 (no
   windows/macOS arm in this chunk).  Census alone does
   not reduce the residual.  Executable pins this round:
   99 in codex_unit_test_chatwidget_popups_settings_checks,
   fail-open first: disabled plugins never open,
   admin-disabled plugins never install or toggle,
   remote plugins without an uninstall identity never
   uninstall, local share context read-only, inaccessible
   or disabled apps never callable mentions with stale
   account replies rejected whole, model refresh rejects
   obsolete/account-boundary/error/empty/identical
   replies, reasoning shortcuts never silently enter
   Ultra and are ignored with the model popup open,
   advanced-only reasoning requires explicit selection,
   and feedback never shares before every disclosure
   page renders or when no destination exists.  Snapshot
   entries pinned on state/wording only; golden format
   stays frozen, not fake-cleared.  Registered 833 ->
   932, residual 6,574 -> 6,475; no cross-track sums.
   New production state machine
   codex_chatwidget_popups_settings_state.  No true
   difference found in reused production code this round
   (assertions not weakened); the missing executable
   surface was the popups/settings decision layer itself,
   now transcribed.  ococ overlap registered only; no
   replacement. *)

let chatwidget_popups_settings_clusters =
  [ { upstream_file =
        "src/chatwidget/tests/popups_and_settings.rs";
      upstream_tests = 99; verdict = Consistent;
      occx_check = "unit chatwidget popups settings";
      note = "admin/remote gates; stale replies; ultra/feedback fail-closed" } ]

let chatwidget_popups_settings_mapped_tests =
  List.fold_left (fun acc c -> acc + c.upstream_tests) 0
    chatwidget_popups_settings_clusters

let registered_total_after_chatwidget_popups_settings =
  registered_total_after_chatwidget_appserver_usage_startup
  + chatwidget_popups_settings_mapped_tests

let residual_after_chatwidget_popups_settings =
  upstream_denominator
  - registered_total_after_chatwidget_popups_settings

let chatwidget_popups_settings_registry_pin =
  chatwidget_popups_settings_mapped_tests = 99
  && List.length chatwidget_popups_settings_clusters = 1
  && registered_total_after_chatwidget_popups_settings = 932
  && residual_after_chatwidget_popups_settings = 6_475

(* ---- eleventh expansion: chatwidget composer submission
   + side (tui line, 2026-12-27) ----
   Census chunk = composer_submission 88 + side 13 = 101,
   classified in
   codex_unit_test_chatwidget_composer_side_census:
   pure semantic 79, mock IO 5 (clipboard/tempdir/image
   preparation harness), snapshot golden 17, platform
   blocked 0 (no windows/macOS arm in this chunk).
   Census alone does not reduce the residual.
   Executable pins this round: 101 in
   codex_unit_test_chatwidget_composer_side_checks,
   fail-open first: hidden-shell paste stays literal on
   direct/history/queue/edit/interrupt/image-rejection/
   unavailable-model/pre-session/handoff paths and a
   rejected paste preserves a colliding draft paste,
   parent-owned threads block every direct input and
   settings entry point without submitting, modal/
   disabled/shift-enter never submit remote-only drafts,
   inaccessible app mentions never bind, image
   preparation failure restores the full input without
   submitting, unconfirmed reconnect submissions are
   never resent (verbatim notice), and side threads
   reject rename/non-side slash/review-mode aliases/
   pre-session btw with verbatim wording and no op.
   Snapshot entries pinned on state/wording only; golden
   format stays frozen, not fake-cleared.  Registered
   932 -> 1,033, residual 6,475 -> 6,374; no
   cross-track sums.  New production state machine
   codex_chatwidget_composer_side_state.  No true
   difference found in reused production code this
   round (assertions not weakened); the missing
   executable surface was the composer-submission/side
   decision layer itself, now transcribed.  ococ
   overlap registered only; no replacement. *)

let chatwidget_composer_side_clusters =
  [ { upstream_file =
        "src/chatwidget/tests/composer_submission.rs";
      upstream_tests = 88; verdict = Consistent;
      occx_check = "unit chatwidget composer side";
      note = "hidden-shell literal; parent-owned; reconnect no-resend" };
    { upstream_file = "src/chatwidget/tests/side.rs";
      upstream_tests = 13; verdict = Consistent;
      occx_check = "unit chatwidget composer side";
      note = "side slash rejection verbatim; plain turn no shell" } ]

let chatwidget_composer_side_mapped_tests =
  List.fold_left (fun acc c -> acc + c.upstream_tests) 0
    chatwidget_composer_side_clusters

let registered_total_after_chatwidget_composer_side =
  registered_total_after_chatwidget_popups_settings
  + chatwidget_composer_side_mapped_tests

let residual_after_chatwidget_composer_side =
  upstream_denominator
  - registered_total_after_chatwidget_composer_side

let chatwidget_composer_side_registry_pin =
  chatwidget_composer_side_mapped_tests = 101
  && List.length chatwidget_composer_side_clusters = 2
  && registered_total_after_chatwidget_composer_side = 1_033
  && residual_after_chatwidget_composer_side = 6_374

(* ---- twelfth expansion: chatwidget history replay +
   status previews + thread usage + status command
   (tui line, 2026-12-27) ----
   Census chunk = history_replay 37 +
   status_surface_previews 23 + thread_usage 21 +
   status_command 20 = 101, classified in
   codex_unit_test_chatwidget_history_status_census:
   pure semantic 71, mock IO 6 (hostname / billing-refresh
   / remote-auth harness), snapshot golden 24, platform
   blocked 0 (no windows/macOS cfg arm in this chunk).
   Census alone does not reduce the residual.
   Executable pins this round: 101 in
   codex_unit_test_chatwidget_history_status_checks,
   fail-open first: replayed review/delegated/explicit/
   nested prompts never seed composer history, retryable
   replay keeps Working, thread-closed replay never
   exits, stale billing/status replies rejected whole,
   transient zero usage never erases fresh credits,
   settlement waits for every selected surface, and
   account/thread change dismisses status and rejects
   its in-flight refresh.  Snapshot entries pinned on
   state/wording only; golden format stays frozen, not
   fake-cleared.  Registered 1,033 -> 1,134, residual
   6,374 -> 6,273; no cross-track sums.  New production
   state machine codex_chatwidget_history_status_state,
   reusing Codex_status_card cost/credit formatting
   (verified identical to upstream).  No true difference
   found in reused production code this round
   (assertions not weakened); the missing executable
   surface was the history-replay/status decision layer
   itself, now transcribed.  ococ overlap registered
   only; no replacement. *)

let chatwidget_history_status_clusters =
  [ { upstream_file = "src/chatwidget/tests/history_replay.rs";
      upstream_tests = 37; verdict = Consistent;
      occx_check = "unit chatwidget history status";
      note = "non-user replay no seed; retryable keeps Working" };
    { upstream_file =
        "src/chatwidget/tests/status_surface_previews.rs";
      upstream_tests = 23; verdict = Consistent;
      occx_check = "unit chatwidget history status";
      note = "live wins hardcoded; unavailable items omitted" };
    { upstream_file = "src/chatwidget/thread_usage_tests.rs";
      upstream_tests = 21; verdict = Consistent;
      occx_check = "unit chatwidget history status";
      note = "stale reply rejected; transient zero preserved" };
    { upstream_file = "src/chatwidget/tests/status_command_tests.rs";
      upstream_tests = 20; verdict = Consistent;
      occx_check = "unit chatwidget history status";
      note = "immediate render; change dismisses modal" } ]

let chatwidget_history_status_mapped_tests =
  List.fold_left (fun acc c -> acc + c.upstream_tests) 0
    chatwidget_history_status_clusters

let registered_total_after_chatwidget_history_status =
  registered_total_after_chatwidget_composer_side
  + chatwidget_history_status_mapped_tests

let residual_after_chatwidget_history_status =
  upstream_denominator
  - registered_total_after_chatwidget_history_status

let chatwidget_history_status_registry_pin =
  chatwidget_history_status_mapped_tests = 101
  && List.length chatwidget_history_status_clusters = 4
  && registered_total_after_chatwidget_history_status = 1_134
  && residual_after_chatwidget_history_status = 6_273

(* ---- thirteenth expansion: chatwidget realtime voice
   handoff privacy + handoffs + lifecycle + transcripts
   + speech recovery + caption replay (tui line,
   2026-12-27) ----
   Census chunk = handoff_privacy 12 + handoffs 9 +
   lifecycle 32 + transcripts 29 + speech_recovery 15 +
   caption_replay 8 = 105, classified in
   codex_unit_test_chatwidget_realtime_voice_census:
   pure semantic 59, mock IO 24 (lifecycle peer/offer/
   audio/session-lock harness), snapshot golden 22,
   platform blocked 0 (no windows/macOS cfg arm).
   Census alone does not reduce the residual.
   Executable pins this round: 105 in
   codex_unit_test_chatwidget_realtime_voice_checks,
   fail-open first: private voice commentary/reasoning/
   analysis never renders or speaks, stale handoffs
   never revive via late/duplicate transcripts,
   delegated work speaks only its completed final once,
   voice cannot start side/parent-owned/locked, retry
   at most once for pre-peer transport close only, and
   queued speech is bounded (16 / 64 KiB / 512-byte turn
   id) and invalidated by newer input.  Snapshot entries
   pinned on state/wording only; golden format stays
   frozen, not fake-cleared.  Registered 1,134 -> 1,239,
   residual 6,273 -> 6,168; no cross-track sums.  New
   production state machine
   codex_chatwidget_realtime_voice_state.  No true
   difference found in reused production code this round
   (assertions not weakened; existing realtime files are
   constant inventories with no decision layer to
   diverge); the missing executable surface was the
   realtime voice decision layer itself, now
   transcribed.  ococ overlap registered only. *)

let chatwidget_realtime_voice_clusters =
  [ { upstream_file =
        "src/chatwidget/realtime_tests/handoff_privacy.rs";
      upstream_tests = 12; verdict = Consistent;
      occx_check = "unit chatwidget realtime voice";
      note = "private voice hidden; stale never revives" };
    { upstream_file = "src/chatwidget/realtime_tests/handoffs.rs";
      upstream_tests = 9; verdict = Consistent;
      occx_check = "unit chatwidget realtime voice";
      note = "delegated final spoken once only" };
    { upstream_file = "src/chatwidget/realtime_tests/lifecycle.rs";
      upstream_tests = 32; verdict = Consistent;
      occx_check = "unit chatwidget realtime voice";
      note = "start fail-closed; retry at most once" };
    { upstream_file = "src/chatwidget/realtime_tests/transcripts.rs";
      upstream_tests = 29; verdict = Consistent;
      occx_check = "unit chatwidget realtime voice";
      note = "partials preserved once; bounded suffix" };
    { upstream_file =
        "src/chatwidget/realtime_tests/speech_recovery.rs";
      upstream_tests = 15; verdict = Consistent;
      occx_check = "unit chatwidget realtime voice";
      note = "recovery current-only once; queue bounded" };
    { upstream_file =
        "src/chatwidget/realtime_tests/caption_replay.rs";
      upstream_tests = 8; verdict = Consistent;
      occx_check = "unit chatwidget realtime voice";
      note = "old/done-only caption cannot retire newer" } ]

let chatwidget_realtime_voice_mapped_tests =
  List.fold_left (fun acc c -> acc + c.upstream_tests) 0
    chatwidget_realtime_voice_clusters

let registered_total_after_chatwidget_realtime_voice =
  registered_total_after_chatwidget_history_status
  + chatwidget_realtime_voice_mapped_tests

let residual_after_chatwidget_realtime_voice =
  upstream_denominator
  - registered_total_after_chatwidget_realtime_voice

let chatwidget_realtime_voice_registry_pin =
  chatwidget_realtime_voice_mapped_tests = 105
  && List.length chatwidget_realtime_voice_clusters = 6
  && registered_total_after_chatwidget_realtime_voice = 1_239
  && residual_after_chatwidget_realtime_voice = 6_168

(* ---- fourteenth expansion: app session lifecycle +
   safety buffering + side policy + permission
   selection + patch approval (tui line, 2026-12-27) ----
   Census chunk = session_lifecycle_requests 66 +
   safety_buffering 14 + side_chat_policy 13 +
   permission_selection 6 + patch_approval 5 = 104,
   classified in
   codex_unit_test_app_lifecycle_safety_census:
   pure semantic 1, mock IO 73 (app-server/cloud/daemon
   harness), snapshot golden 30, platform blocked 0
   (no windows/macOS cfg arm in this chunk).  Census
   alone does not reduce the residual.  Executable
   pins this round: 104 in
   codex_unit_test_app_lifecycle_safety_checks,
   fail-open first: approve-for-me and permission
   selections apply only to their confirmed thread,
   dynamic/MCP tools dispatch only own namespace with
   approval gating and verified caller (401/forged
   rejected), safety retry rejects unsupported
   permissions before interrupting, patch approval
   accepts once for its turn+item, settled replay
   never reopens, admitted input never resent, and
   delete/archive/directory change never apply on
   failure.  Snapshot entries pinned on state/wording
   only; golden format stays frozen, not fake-cleared.
   Registered 1,239 -> 1,343, residual 6,168 -> 6,064;
   no cross-track sums.  New production state machine
   codex_app_lifecycle_safety_state.  No true
   difference found in reused production code this
   round (assertions not weakened); the missing
   executable surface was the app lifecycle/safety
   decision layer itself, now transcribed.  ococ
   overlap registered only; no replacement. *)

let app_lifecycle_safety_clusters =
  [ { upstream_file =
        "src/app/tests/session_lifecycle_requests.rs";
      upstream_tests = 66; verdict = Consistent;
      occx_check = "unit app lifecycle safety";
      note = "identity gated; admitted never resent" };
    { upstream_file = "src/app/tests/safety_buffering.rs";
      upstream_tests = 14; verdict = Consistent;
      occx_check = "unit app lifecycle safety";
      note = "unsupported permissions rejected pre-interrupt" };
    { upstream_file = "src/app/tests/side_chat_policy_tests.rs";
      upstream_tests = 13; verdict = Consistent;
      occx_check = "unit app lifecycle safety";
      note = "policy first request; delete verified only" };
    { upstream_file =
        "src/app/tests/permission_selection_tests.rs";
      upstream_tests = 6; verdict = Consistent;
      occx_check = "unit app lifecycle safety";
      note = "adopt only on confirmation; rejection preserves" };
    { upstream_file = "src/app/tests/patch_approval_tests.rs";
      upstream_tests = 5; verdict = Consistent;
      occx_check = "unit app lifecycle safety";
      note = "accept once; turn+item identity" } ]

let app_lifecycle_safety_mapped_tests =
  List.fold_left (fun acc c -> acc + c.upstream_tests) 0
    app_lifecycle_safety_clusters

let registered_total_after_app_lifecycle_safety =
  registered_total_after_chatwidget_realtime_voice
  + app_lifecycle_safety_mapped_tests

let residual_after_app_lifecycle_safety =
  upstream_denominator
  - registered_total_after_app_lifecycle_safety

let app_lifecycle_safety_registry_pin =
  app_lifecycle_safety_mapped_tests = 104
  && List.length app_lifecycle_safety_clusters = 5
  && registered_total_after_app_lifecycle_safety = 1_343
  && residual_after_app_lifecycle_safety = 6_064

(* ---- fifteenth expansion: app key chords + startup
   gates + view routing (tui line, 2026-12-27) ----
   Census chunk = key_chords 47 + startup 39 +
   view_routing 29 = 115, classified in
   codex_unit_test_app_key_startup_routing_census:
   pure semantic 38, mock IO 63 (app-server/cloud/
   daemon/clipboard harness), snapshot golden 13,
   platform blocked 1 (macOS-only arm, frozen and
   skip-counted, not cleared).  Census alone does not
   reduce the residual.  Executable pins this round:
   114 + 1 visible skip pin in
   codex_unit_test_app_key_startup_routing_checks,
   fail-open first: physical Ctrl-C never confirms
   full access or guardian approval via a list
   binding, startup protected requests hold draft and
   terminal input until drained/resolved, approvals
   present only while ledger-pending, and parked
   views never leak callbacks/account/queue across
   backends.  Snapshot entries pinned on state/wording
   only; golden format stays frozen.  Registered
   1,343 -> 1,457 executable (1 blocked frozen,
   counted in mapped 115 but not in registered),
   residual 6,064 -> 5,950; no cross-track sums.
   New production state machine
   codex_app_key_startup_routing_state.  No true
   difference found in reused production code this
   round (assertions not weakened); the missing
   executable surface was the app key/startup/routing
   decision layer itself, now transcribed.  ococ
   overlap registered only; no replacement. *)

let app_key_startup_routing_clusters =
  [ { upstream_file = "src/app/tests/key_chords.rs";
      upstream_tests = 47; verdict = Consistent;
      occx_check = "unit app key startup routing";
      note = "ctrl-c never confirms; 1 macos blocked" };
    { upstream_file = "src/app/tests/startup.rs";
      upstream_tests = 39; verdict = Consistent;
      occx_check = "unit app key startup routing";
      note = "protected startup holds draft/input" };
    { upstream_file = "src/app/tests/view_routing_tests.rs";
      upstream_tests = 29; verdict = Consistent;
      occx_check = "unit app key startup routing";
      note = "parked views never leak across backends" } ]

let app_key_startup_routing_mapped_tests =
  List.fold_left (fun acc c -> acc + c.upstream_tests) 0
    app_key_startup_routing_clusters

let app_key_startup_routing_blocked_tests = 1

let registered_total_after_app_key_startup_routing =
  registered_total_after_app_lifecycle_safety
  + app_key_startup_routing_mapped_tests
  - app_key_startup_routing_blocked_tests

let residual_after_app_key_startup_routing =
  upstream_denominator
  - registered_total_after_app_key_startup_routing

let app_key_startup_routing_registry_pin =
  app_key_startup_routing_mapped_tests = 115
  && List.length app_key_startup_routing_clusters = 3
  && app_key_startup_routing_blocked_tests = 1
  && registered_total_after_app_key_startup_routing = 1_457
  && residual_after_app_key_startup_routing = 5_950

(* ---- sixteenth expansion: agents overview +
   discovery (tui line, 2026-12-27) ----
   Census chunk = agents_overview 63 +
   agents_overview_discovery 23 = 86, classified in
   codex_unit_test_app_agents_overview_discovery_census:
   pure semantic 2, mock IO 51 (app-server/cloud
   harness), snapshot golden 33, platform blocked 0
   (the one cfg(unix) symlink arm runs on Linux).
   Census alone does not reduce the residual.
   Executable pins this round: 86 in
   codex_unit_test_app_agents_overview_discovery_checks,
   fail-open first: actions route to the row owner,
   stale reads never overwrite replayed changes,
   archived rows stay out of browse/delayed pages
   until explicit restore, resume never reapplies
   launch permissions, attach conflict is read-only
   until explicit retry, failed root switch keeps
   background requests on the active session.
   Snapshot entries pinned on state/wording only;
   golden format stays frozen.  Registered
   1,457 -> 1,543, residual 5,950 -> 5,864; no
   cross-track sums.  New production state machine
   codex_app_agents_overview_discovery_state, reusing
   rows-grouping has_more/grouping/directory-key and
   actions-discovery root/title-rank/page-size rules.
   One true difference caught against the upstream
   model-grouping navigation order (legacy no-model
   rows group last, order 3/1/2/4) and fixed in the
   new state machine before first run; assertions not
   weakened.  First run froze 1 failure (delayed-page
   archive inclusion after unarchive inverted; root
   fixed in production, pin unchanged), then green.
   ococ overlap registered only. *)

let app_agents_overview_discovery_clusters =
  [ { upstream_file = "src/app/agents_overview_tests.rs";
      upstream_tests = 63; verdict = Consistent;
      occx_check = "unit app agents overview discovery";
      note = "owner routing; stale/archived never leak" };
    { upstream_file =
        "src/app/agents_overview_discovery_tests.rs";
      upstream_tests = 23; verdict = Consistent;
      occx_check = "unit app agents overview discovery";
      note = "cloud pages filtered; canceled page ignored" } ]

let app_agents_overview_discovery_mapped_tests =
  List.fold_left (fun acc c -> acc + c.upstream_tests) 0
    app_agents_overview_discovery_clusters

let app_agents_overview_discovery_blocked_tests = 0

let registered_total_after_app_agents_overview_discovery =
  registered_total_after_app_key_startup_routing
  + app_agents_overview_discovery_mapped_tests
  - app_agents_overview_discovery_blocked_tests

let residual_after_app_agents_overview_discovery =
  upstream_denominator
  - registered_total_after_app_agents_overview_discovery

let app_agents_overview_discovery_registry_pin =
  app_agents_overview_discovery_mapped_tests = 86
  && List.length app_agents_overview_discovery_clusters = 2
  && app_agents_overview_discovery_blocked_tests = 0
  && registered_total_after_app_agents_overview_discovery
     = 1_543
  && residual_after_app_agents_overview_discovery = 5_864

(* ---- seventeenth expansion: agent center +
   overview actions/pins/preload/usage/progress +
   activity groups + status feed + agent navigation +
   sidebar agent status (tui line, 2026-12-27) ----
   Census chunk = agent_center 29 +
   agents_overview_actions 20 + pins 3 + preload 1 +
   usage 2 + action_progress 1 + activity_groups 4 +
   agent_status_feed 2 + agent_navigation 6 +
   sidebar_agent_status 4 = 72, classified in
   codex_unit_test_app_agent_center_actions_census:
   pure semantic 8, mock IO 35 (app-server/cloud
   harness), snapshot golden 29, platform blocked 0
   (no cfg platform arms in this chunk).  Census
   alone does not reduce the residual.  Executable
   pins this round: 72 in
   codex_unit_test_app_agent_center_actions_checks,
   fail-open first: modal delete consumes dashboard
   input while archive progress accepts more, cloud
   archive requires its connected login, metadata
   editing swallows lifecycle shortcuts, backspace
   never deletes, fixed shortcuts yield to configured
   actions, rename draft never transfers to a
   neighbour, hidden tasks stay hidden until explicit
   resume, preview is owner/thread scoped, usage is
   discarded on account change, raw reasoning never
   renders.  Pure navigation pins run against the
   existing codex_app_agent_navigation_workspace
   module as-is.  Snapshot entries pinned on
   state/wording only; golden format stays frozen.
   Registered 1,543 -> 1,615, residual 5,864 ->
   5,792; no cross-track sums.  New production state
   machine codex_app_agent_center_actions_state,
   reusing rows-grouping group ranks, actions-
   discovery pin/usage rules and the navigation
   module rather than duplicating them.  ococ overlap
   registered only. *)

let app_agent_center_actions_clusters =
  [ { upstream_file = "src/app/agent_center_tests.rs";
      upstream_tests = 29; verdict = Consistent;
      occx_check = "unit app agent center actions";
      note = "status order; selection by id; modal guards" };
    { upstream_file =
        "src/app/agents_overview_actions_tests.rs";
      upstream_tests = 20; verdict = Consistent;
      occx_check = "unit app agent center actions";
      note = "archive login gate; adjacent selection" };
    { upstream_file = "src/app/agents_overview_pins_tests.rs";
      upstream_tests = 3; verdict = Consistent;
      occx_check = "unit app agent center actions";
      note = "pin order/scope; cleanup retry only" };
    { upstream_file =
        "src/app/agents_overview_preload_tests.rs";
      upstream_tests = 1; verdict = Consistent;
      occx_check = "unit app agent center actions";
      note = "preview owner/thread scoped" };
    { upstream_file = "src/app/agents_overview_usage_tests.rs";
      upstream_tests = 2; verdict = Consistent;
      occx_check = "unit app agent center actions";
      note = "usage cache; incomplete billing no partial" };
    { upstream_file =
        "src/app/agents_overview_action_progress_tests.rs";
      upstream_tests = 1; verdict = Consistent;
      occx_check = "unit app agent center actions";
      note = "archive progress open; delete modal" };
    { upstream_file = "src/app/activity_groups_tests.rs";
      upstream_tests = 4; verdict = Consistent;
      occx_check = "unit app agent center actions";
      note = "reasoning identity by turn; page splits" };
    { upstream_file = "src/app/agent_status_feed_tests.rs";
      upstream_tests = 2; verdict = Consistent;
      occx_check = "unit app agent center actions";
      note = "bounded feed; summaries only" };
    { upstream_file = "src/app/agent_navigation.rs";
      upstream_tests = 6; verdict = Consistent;
      occx_check = "unit app agent center actions";
      note = "pure pins on existing navigation module" };
    { upstream_file = "src/app/sidebar_agent_status_tests.rs";
      upstream_tests = 4; verdict = Consistent;
      occx_check = "unit app agent center actions";
      note = "idle preserves outcome; docked transcript" } ]

let app_agent_center_actions_mapped_tests =
  List.fold_left (fun acc c -> acc + c.upstream_tests) 0
    app_agent_center_actions_clusters

let app_agent_center_actions_blocked_tests = 0

let registered_total_after_app_agent_center_actions =
  registered_total_after_app_agents_overview_discovery
  + app_agent_center_actions_mapped_tests
  - app_agent_center_actions_blocked_tests

let residual_after_app_agent_center_actions =
  upstream_denominator
  - registered_total_after_app_agent_center_actions

let app_agent_center_actions_registry_pin =
  app_agent_center_actions_mapped_tests = 72
  && List.length app_agent_center_actions_clusters = 10
  && app_agent_center_actions_blocked_tests = 0
  && registered_total_after_app_agent_center_actions
     = 1_615
  && residual_after_app_agent_center_actions = 5_792

(* ---- eighteenth expansion: resume picker +
   startup draft (tui line, 2026-12-27) ----
   Census chunk = resume_picker 95 + startup_draft 24
   = 119, classified in
   codex_unit_test_resume_picker_startup_draft_census:
   pure semantic 45, mock IO 49 (app-server/cloud/
   tempdir harness), snapshot golden 24, platform
   blocked 1 (windows AltGr cfg arm, frozen and
   skip-counted).  Census alone does not reduce the
   residual.  Executable pins this round: 118 + 1
   visible skip pin in
   codex_unit_test_resume_picker_startup_draft_checks,
   fail-open first: transcript loading consumes picker
   input except Esc/Ctrl-C, Enter/Ctrl-T without a
   resolvable thread id never resumes/opens (verbatim
   inline errors), raw reasoning hidden unless
   enabled, remote rows never locally cwd-filtered,
   empty later db page ends listing without restart,
   and the startup draft never submits, pops up,
   attaches images or accepts input before onboarding
   / the session picker while cancellation always
   works.  Snapshot entries pinned on state/wording
   only; golden format stays frozen.  Registered
   executable 1,615 -> 1,733 (mapped 119 incl. 1
   blocked frozen), residual 5,792 -> 5,674; no
   cross-track sums.  New production state machine
   codex_resume_picker_startup_draft_state, reusing
   run-state row display/search rather than
   duplicating them.  ococ overlap registered only. *)

let resume_picker_startup_draft_clusters =
  [ { upstream_file = "src/resume_picker.rs";
      upstream_tests = 95; verdict = Consistent;
      occx_check = "unit resume picker startup draft";
      note = "input gate; id resolution; reasoning hidden" };
    { upstream_file = "src/startup_draft_tests.rs";
      upstream_tests = 24; verdict = Consistent;
      occx_check = "unit resume picker startup draft";
      note = "never submits; protected-screen gate" } ]

let resume_picker_startup_draft_mapped_tests =
  List.fold_left (fun acc c -> acc + c.upstream_tests) 0
    resume_picker_startup_draft_clusters

let resume_picker_startup_draft_blocked_tests = 1

let registered_total_after_resume_picker_startup_draft =
  registered_total_after_app_agent_center_actions
  + resume_picker_startup_draft_mapped_tests
  - resume_picker_startup_draft_blocked_tests

let residual_after_resume_picker_startup_draft =
  upstream_denominator
  - registered_total_after_resume_picker_startup_draft

let resume_picker_startup_draft_registry_pin =
  resume_picker_startup_draft_mapped_tests = 119
  && List.length resume_picker_startup_draft_clusters = 2
  && resume_picker_startup_draft_blocked_tests = 1
  && registered_total_after_resume_picker_startup_draft
     = 1_733
  && residual_after_resume_picker_startup_draft = 5_674

(* ---- nineteenth expansion: keymap setup + chords
   (tui line, 2026-12-27) ----
   Census chunk = keymap_setup 49 + keymap/chords 32
   = 81, classified in
   codex_unit_test_keymap_setup_chords_census: pure
   semantic 58, mock IO 4 (bottom-pane stack /
   paused-clock harness), snapshot golden 18, platform
   blocked 1 (windows AltGr cfg arm, frozen and
   skip-counted; unix Ctrl-Z arm runs here).  Census
   alone does not reduce the residual.  Executable
   pins this round: 80 + 1 visible skip pin in
   codex_unit_test_keymap_setup_chords_checks,
   fail-open first: Ctrl-C/Esc/Ctrl-Z/copy/quit
   strokes never enter a chord, plain printable
   prefixes outside Vim never intercept text,
   duplicate/shadowing chords name the conflict,
   dispatch tokens never clear a pending chord, and
   context change/timeout discards the prefix before
   routing.  Snapshot entries pinned on state/wording
   only; golden format stays frozen.  Registered
   executable 1,733 -> 1,813 (mapped 81 incl. 1
   blocked frozen), residual 5,674 -> 5,594; no
   cross-track sums.  New production state machine
   codex_keymap_setup_chords_state, reusing capture
   surface menu/edit/serialization/debug lines,
   catalog summaries and chords-leader contexts/
   defaults/inventory.  True differences caught
   against reused production code and fixed in the
   new state machine: catalog held 165 of 183 actions
   (18 feature-gated rows missing), composer
   undo/redo defaults stale, chord matcher ignored
   contexts/timeout/persistence and swallowed
   non-matching completions, list reserved bindings
   held 2 of 4, action overlap missed composer
   undo/redo-vs-Vim and side-pane exceptions;
   assertions not weakened.  ococ overlap registered
   only. *)

let keymap_setup_chords_clusters =
  [ { upstream_file = "src/keymap_setup.rs";
      upstream_tests = 49; verdict = Consistent;
      occx_check = "unit keymap setup chords";
      note = "picker gates; edit stale guard; capture specs" };
    { upstream_file = "src/keymap/chords_tests.rs";
      upstream_tests = 32; verdict = Consistent;
      occx_check = "unit keymap setup chords";
      note = "reserved strokes; duplicate/shadow; matcher" } ]

let keymap_setup_chords_mapped_tests =
  List.fold_left (fun acc c -> acc + c.upstream_tests) 0
    keymap_setup_chords_clusters

let keymap_setup_chords_blocked_tests = 1

let registered_total_after_keymap_setup_chords =
  registered_total_after_resume_picker_startup_draft
  + keymap_setup_chords_mapped_tests
  - keymap_setup_chords_blocked_tests

let residual_after_keymap_setup_chords =
  upstream_denominator
  - registered_total_after_keymap_setup_chords

let keymap_setup_chords_registry_pin =
  keymap_setup_chords_mapped_tests = 81
  && List.length keymap_setup_chords_clusters = 2
  && keymap_setup_chords_blocked_tests = 1
  && registered_total_after_keymap_setup_chords = 1_813
  && residual_after_keymap_setup_chords = 5_594

(* ---- twentieth expansion: onboarding trust/auth +
   config persistence/panel (tui line, 2026-12-27) ----
   Census chunk = onboarding 49 (auth 16, trust 10,
   screen 8, welcome 3, bedrock 4, gateway 3, gcp 1,
   activation 1, headless 3) + config 45
   (config_persistence 21, config_panel tests 16,
   app config_panel tests 8) = 94, classified in
   codex_unit_test_onboarding_config_census: pure
   semantic 28, mock IO 46 (app-server/tempdir/
   config-file/paused-clock harness), snapshot
   golden 20, platform blocked 0 (no windows/macOS
   cfg test arm in this chunk, nothing skip-counted).
   Census alone does not reduce the residual.
   Executable pins: 94 in
   codex_unit_test_onboarding_config_checks,
   fail-open first: trust never granted by release/
   repeat/fragmented response/buffered Enter,
   restricted acceptance never persists trust,
   forced ChatGPT disables API-key entry and save,
   stale device-code attempts inert, AWS secrets
   masked (focused reveals last char only), cloud
   requirements and live network policy survive
   reloads, overridden guardian applies no
   companions, editor handoff blocks panel input.
   Snapshot entries pinned on state/wording only.
   Registered executable 1,813 -> 1,907 (mapped 94,
   blocked 0), residual 5,594 -> 5,500; no
   cross-track sums.  New production state machine
   codex_onboarding_trust_config_state, reusing auth
   surface options/cancel/suppress rules and
   onboarding auth/trust keys/welcome constants.
   True difference caught and fixed in reused
   production code: has_chatgpt_account omitted
   PersonalAccessToken (existing non-OAuth login
   counted as not signed in); assertions not
   weakened.  ococ overlap registered only. *)

let onboarding_config_clusters =
  [ { upstream_file = "src/onboarding/auth.rs";
      upstream_tests = 16; verdict = True_diff_fixed;
      occx_check = "unit onboarding config";
      note = "forced-login gate; PAT signed-in fix" };
    { upstream_file = "src/onboarding/trust_directory.rs";
      upstream_tests = 10; verdict = Consistent;
      occx_check = "unit onboarding config";
      note = "fragment/release never grant trust" };
    { upstream_file = "src/onboarding/onboarding_screen.rs";
      upstream_tests = 8; verdict = Consistent;
      occx_check = "unit onboarding config";
      note = "buffered enter drained; restricted no persist" };
    { upstream_file = "src/onboarding/welcome.rs";
      upstream_tests = 3; verdict = Consistent;
      occx_check = "unit onboarding config";
      note = "fixed animation stage row" };
    { upstream_file = "src/onboarding/bedrock_tests.rs";
      upstream_tests = 4; verdict = Consistent;
      occx_check = "unit onboarding config";
      note = "govcloud ack; secret masking" };
    { upstream_file = "src/onboarding/gateway_tests.rs";
      upstream_tests = 3; verdict = Consistent;
      occx_check = "unit onboarding config";
      note = "create highlights, select is explicit" };
    { upstream_file = "src/onboarding/gcp_tests.rs";
      upstream_tests = 1; verdict = Consistent;
      occx_check = "unit onboarding config";
      note = "gating; relative credential path rejected" };
    { upstream_file =
        "src/onboarding/auth/activation_key_tests.rs";
      upstream_tests = 1; verdict = Consistent;
      occx_check = "unit onboarding config";
      note = "held enter needs fresh confirmation" };
    { upstream_file =
        "src/onboarding/auth/headless_chatgpt_login.rs";
      upstream_tests = 3; verdict = Consistent;
      occx_check = "unit onboarding config";
      note = "stale device-code attempt inert" };
    { upstream_file = "src/app/config_persistence.rs";
      upstream_tests = 21; verdict = Consistent;
      occx_check = "unit onboarding config";
      note = "reload preserves requirements/policy/live" };
    { upstream_file =
        "src/config_panel/config_panel_tests.rs";
      upstream_tests = 16; verdict = Consistent;
      occx_check = "unit onboarding config";
      note = "search/handoff/dependency gates" };
    { upstream_file = "src/app/config_panel_tests.rs";
      upstream_tests = 8; verdict = Consistent;
      occx_check = "unit onboarding config";
      note = "offline live save; timer generations" } ]

let onboarding_config_mapped_tests =
  List.fold_left (fun acc c -> acc + c.upstream_tests) 0
    onboarding_config_clusters

let onboarding_config_blocked_tests = 0

let registered_total_after_onboarding_config =
  registered_total_after_keymap_setup_chords
  + onboarding_config_mapped_tests
  - onboarding_config_blocked_tests

let residual_after_onboarding_config =
  upstream_denominator
  - registered_total_after_onboarding_config

let onboarding_config_registry_pin =
  onboarding_config_mapped_tests = 94
  && List.length onboarding_config_clusters = 12
  && onboarding_config_blocked_tests = 0
  && registered_total_after_onboarding_config = 1_907
  && residual_after_onboarding_config = 5_500

(* ---- twenty-first expansion: app-server session +
   launch (tui line, 2026-12-27) ----
   Census chunk = app_server_session 47 + lib_tests
   42 = 89, classified in
   codex_unit_test_app_server_session_launch_census:
   pure semantic 30, mock IO 52 (app-server/cloud
   channel, tempdir, socket, rollout harness),
   snapshot golden 6, platform blocked 1 (windows
   elevated-listener daemon probe arm, frozen and
   skip-counted).  Dual caliber: A+B semantic pins
   82 and D snapshot entries 6 reported separately,
   never mixed; snapshot golden format stays frozen.
   Census alone does not reduce the residual.
   Executable pins: 88 + 1 visible skip in
   codex_unit_test_app_server_session_launch_checks,
   fail-open first: legacy projection rejects
   non-cwd write roots and discarded restrictions,
   remote/cloud params carry no local paths or
   settings, cloud turns leave approval/permissions/
   model server-owned, workload identity requires
   embedded, Guardian resume rejected, remote
   current-cwd requires explicit override, provider
   wizards gated by target/provider/forced login.
   Registered executable 1,907 -> 1,995 (mapped 89,
   blocked 1), residual 5,500 -> 5,412; no
   cross-track sums.  New production state machine
   codex_app_server_session_launch_state.  No true
   difference found in reused production code this
   round (no prior executable surface for these
   decisions; assertions not weakened).  ococ
   overlap registered only. *)

let app_server_session_launch_clusters =
  [ { upstream_file = "src/app_server_session.rs";
      upstream_tests = 47; verdict = Consistent;
      occx_check = "unit app server session launch";
      note = "legacy projection rejects widening; cloud server-owned" };
    { upstream_file = "src/lib_tests.rs";
      upstream_tests = 42; verdict = Consistent;
      occx_check = "unit app server session launch";
      note = "launch target, cwd and wizard gates" } ]

let app_server_session_launch_mapped_tests =
  List.fold_left (fun acc c -> acc + c.upstream_tests) 0
    app_server_session_launch_clusters

let app_server_session_launch_blocked_tests = 1

let registered_total_after_app_server_session_launch =
  registered_total_after_onboarding_config
  + app_server_session_launch_mapped_tests
  - app_server_session_launch_blocked_tests

let residual_after_app_server_session_launch =
  upstream_denominator
  - registered_total_after_app_server_session_launch

let app_server_session_launch_registry_pin =
  app_server_session_launch_mapped_tests = 89
  && List.length app_server_session_launch_clusters = 2
  && app_server_session_launch_blocked_tests = 1
  && registered_total_after_app_server_session_launch = 1_995
  && residual_after_app_server_session_launch = 5_412

(* ---- twenty-second expansion: approval gate
   (tui line, 2026-12-27) ----
   Census chunk = approval_overlay 37 +
   mcp_server_elicitation 23 + app_link_view 23 = 83,
   classified in
   codex_unit_test_approval_elicitation_link_census:
   pure semantic 26, mock IO 35 (overlay key/channel
   harness), snapshot golden 22, platform blocked 0
   (windows foreign-path arm is a data branch, Linux
   arm runs).  Dual caliber: A+B semantic pins 61 and
   D snapshot entries 22 reported separately, never
   mixed; snapshot golden format stays frozen.
   Census alone does not reduce the residual.
   Executable pins: 83 in
   codex_unit_test_approval_elicitation_link_checks,
   fail-open first: list-cancel/Esc/Ctrl-C never
   approve, hidden network-deny shortcut unbound,
   non-ASCII key never approves, untrusted auth and
   generic URLs rejected, resolved-elsewhere
   dismissals emit nothing.  Registered executable
   1,995 -> 2,078 (mapped 83, blocked 0), residual
   5,412 -> 5,329; no cross-track sums.  New
   production state machine
   codex_approval_elicitation_link_state.  True
   difference caught and fixed in reused production
   code: elicitation numeric_answer compared bounds
   as float, losing precision above 2^53 (accepted
   9007199254740992 against a 9007199254740993
   minimum) and accepting integer text beyond u64;
   now exact i128 less_than 1:1 with i64/u64 parse
   range and JSON number grammar; assertions not
   weakened.  ococ overlap registered only. *)

let approval_elicitation_link_clusters =
  [ { upstream_file = "src/bottom_pane/approval_overlay.rs";
      upstream_tests = 37; verdict = Consistent;
      occx_check = "unit approval elicitation link";
      note = "cancel never approves; deny shortcut unbound" };
    { upstream_file =
        "src/bottom_pane/mcp_server_elicitation.rs";
      upstream_tests = 23; verdict = True_diff_fixed;
      occx_check = "unit approval elicitation link";
      note = "numeric bounds exact i128, not float" };
    { upstream_file = "src/bottom_pane/app_link_view.rs";
      upstream_tests = 23; verdict = Consistent;
      occx_check = "unit approval elicitation link";
      note = "untrusted urls rejected; refresh gated" } ]

let approval_elicitation_link_mapped_tests =
  List.fold_left (fun acc c -> acc + c.upstream_tests) 0
    approval_elicitation_link_clusters

let approval_elicitation_link_blocked_tests = 0

let registered_total_after_approval_elicitation_link =
  registered_total_after_app_server_session_launch
  + approval_elicitation_link_mapped_tests
  - approval_elicitation_link_blocked_tests

let residual_after_approval_elicitation_link =
  upstream_denominator
  - registered_total_after_approval_elicitation_link

let approval_elicitation_link_registry_pin =
  approval_elicitation_link_mapped_tests = 83
  && List.length approval_elicitation_link_clusters = 3
  && approval_elicitation_link_blocked_tests = 0
  && registered_total_after_approval_elicitation_link = 2_078
  && residual_after_approval_elicitation_link = 5_329

(* ---- tui support A-line: app backend reconnect /
   ownership / banner / disconnect / background exit
   (2026-12-27) ----
   Census chunk = app/tests active_reconnect 9 +
   backend_banner_fallback 6 + backend_banner_
   recovery 9 + backend_banner_startup 1 +
   backend_event 3 + backend_ownership 10 +
   backend_sessions 4 + disconnect 7 +
   background_reconnect 1 + navigation_reconnect 1 +
   background_exit 19 + background_task_defaults 9 +
   archived_thread 3 = 82, classified in
   codex_unit_test_app_backend_reconnect_exit_census:
   pure semantic 5, mock IO 46, snapshot golden 30,
   platform blocked 1 (cfg(windows) editor arm,
   frozen skip-counted).  Dual caliber: A+B semantic
   pins 51 and D snapshot entries 30 reported
   separately, never mixed; snapshot golden format
   stays frozen.  Census alone does not reduce the
   residual.  Executable pins: 81 + 1 visible skip
   in codex_unit_test_app_backend_reconnect_exit_
   checks, fail-open first: foreign backend never
   resumes/unarchives, lost replies never resubmit,
   stale banner recovery rejected, detach never
   interrupts, exit menu never shows over draft/
   paste/MCP/queued work, defaults never widen.
   Registered executable 2,078 -> 2,159 (mapped 82,
   blocked 1), residual 5,329 -> 5,248; no
   cross-track sums.  New production state machine
   codex_app_backend_reconnect_exit_state, reusing
   registry first-owner-wins observe/owner_of.  No
   true difference found in reused production code
   this round (assertions not weakened); the missing
   executable surface was the backend reconnect/
   ownership/exit decision layer itself, now
   transcribed.  ococ overlap registered only. *)

let app_backend_reconnect_exit_clusters =
  [ { upstream_file = "src/app/tests/active_reconnect_tests.rs";
      upstream_tests = 9; verdict = Consistent;
      occx_check = "unit app backend reconnect exit";
      note = "server-owned resume; 120s bound; dedupe" };
    { upstream_file =
        "src/app/tests/backend_banner_fallback_tests.rs";
      upstream_tests = 6; verdict = Consistent;
      occx_check = "unit app backend reconnect exit";
      note = "generation-gated fallback; notice kept" };
    { upstream_file =
        "src/app/tests/backend_banner_recovery_tests.rs";
      upstream_tests = 9; verdict = Consistent;
      occx_check = "unit app backend reconnect exit";
      note = "epoch invalidation; coalesced reads" };
    { upstream_file =
        "src/app/tests/backend_banner_startup_tests.rs";
      upstream_tests = 1; verdict = Consistent;
      occx_check = "unit app backend reconnect exit";
      note = "fallback before startup prompts" };
    { upstream_file = "src/app/tests/backend_event_tests.rs";
      upstream_tests = 3; verdict = Consistent;
      occx_check = "unit app backend reconnect exit";
      note = "owned rows only; foreign ignored" };
    { upstream_file =
        "src/app/tests/backend_ownership_tests.rs";
      upstream_tests = 10; verdict = Consistent;
      occx_check = "unit app backend reconnect exit";
      note = "foreign never resumes; unclaimed release" };
    { upstream_file =
        "src/app/tests/backend_sessions_tests.rs";
      upstream_tests = 4; verdict = Consistent;
      occx_check = "unit app backend reconnect exit";
      note = "fair poll; parked never hides disconnect" };
    { upstream_file = "src/app/tests/disconnect_tests.rs";
      upstream_tests = 7; verdict = Consistent;
      occx_check = "unit app backend reconnect exit";
      note = "no resubmit; voice retired first" };
    { upstream_file =
        "src/app/tests/background_reconnect_tests.rs";
      upstream_tests = 1; verdict = Consistent;
      occx_check = "unit app backend reconnect exit";
      note = "cloud draft kept during daemon reconnect" };
    { upstream_file =
        "src/app/tests/navigation_reconnect_tests.rs";
      upstream_tests = 1; verdict = Consistent;
      occx_check = "unit app backend reconnect exit";
      note = "socket replacement; no overrides carried" };
    { upstream_file = "src/app/tests/background_exit_tests.rs";
      upstream_tests = 19; verdict = Consistent;
      occx_check = "unit app backend reconnect exit";
      note = "menu gating; detach never interrupts" };
    { upstream_file =
        "src/app/tests/background_task_defaults_tests.rs";
      upstream_tests = 9; verdict = Consistent;
      occx_check = "unit app backend reconnect exit";
      note = "destination defaults; never widen" };
    { upstream_file = "src/app/tests/archived_thread_tests.rs";
      upstream_tests = 3; verdict = Consistent;
      occx_check = "unit app backend reconnect exit";
      note = "archived blocks input; draft retained" } ]

let app_backend_reconnect_exit_mapped_tests =
  List.fold_left (fun acc c -> acc + c.upstream_tests) 0
    app_backend_reconnect_exit_clusters

let app_backend_reconnect_exit_blocked_tests = 1

let registered_total_after_app_backend_reconnect_exit =
  registered_total_after_approval_elicitation_link
  + app_backend_reconnect_exit_mapped_tests
  - app_backend_reconnect_exit_blocked_tests

let residual_after_app_backend_reconnect_exit =
  upstream_denominator
  - registered_total_after_app_backend_reconnect_exit

let app_backend_reconnect_exit_registry_pin =
  app_backend_reconnect_exit_mapped_tests = 82
  && List.length app_backend_reconnect_exit_clusters = 13
  && app_backend_reconnect_exit_blocked_tests = 1
  && registered_total_after_app_backend_reconnect_exit = 2_159
  && residual_after_app_backend_reconnect_exit = 5_248

(* ---- tui support B expansion: bottom-pane list
   selection / picker (config line supporting tui,
   2026-12-27) ----
   Census chunk = list_selection_view 43 +
   multi_select_picker 7 + selection_popup_common 9 +
   selection_picker_tests 6 + selection_tabs_tests 3 +
   picker_usage_tests 5 + picker_hint_tests 2 +
   selection_row_links_tests 1 + questions_tests 6 +
   shortcut_overlay_tests 7 + skill_popup 7 +
   skills_toggle_view 6 = 102, classified in
   codex_unit_test_list_picker_selection_census:
   pure semantic 56, mock IO 5 (tempdir/lock/channel
   harness), snapshot golden 33, render frame 8,
   platform blocked 0 (cfg(not(windows)) palette and
   WSL paste arms are data branches; Linux arms run).
   Dual caliber: A+B semantic pins 61, D snapshot
   entries 33 and render-frame entries 8 reported
   separately, never mixed; golden/frame format stays
   frozen.  Census alone does not reduce the residual.
   Executable pins: 102 in
   codex_unit_test_list_picker_selection_checks,
   fail-open first: disabled rows never accept or take
   number shortcuts, secondary/toggle never fire while
   search owns the key, configured cancel/move win
   over toggle keys, unbound C0 never navigates or
   types, no-matches enter cancels, contended usage
   lock never blocks later selections.  Of the 102,
   14 were already registered in the fourth expansion
   (list_selection_view 11 + multi_select_picker 3)
   and are not re-counted: net new mapped 88.
   Registered executable 2,078 -> 2,166 (mapped 102,
   prior 14, blocked 0), residual 5,329 -> 5,241; no
   cross-track sums.  New production state machine
   codex_list_picker_selection_state, reusing list
   selection, multi-select reorder/rows and picker
   usage history surfaces.  True difference caught and
   fixed in the new state machine: C0 Ctrl-P/Ctrl-N
   bytes were matched raw against binding names, so a
   remapped ctrl-p move-down never fired; now
   normalized to ctrl bindings before dispatch,
   assertions not weakened.  ococ overlap registered
   only. *)

let list_picker_selection_clusters =
  [ { upstream_file = "src/bottom_pane/list_selection_view.rs";
      upstream_tests = 43; verdict = True_diff_fixed;
      occx_check = "unit list picker selection";
      note = "c0 ctrl normalized; disabled never accept" };
    { upstream_file = "src/bottom_pane/multi_select_picker.rs";
      upstream_tests = 7; verdict = Consistent;
      occx_check = "unit list picker selection";
      note = "non-orderable never crossed" };
    { upstream_file = "src/bottom_pane/selection_popup_common.rs";
      upstream_tests = 9; verdict = Consistent;
      occx_check = "unit list picker selection";
      note = "narrow desc hides; clusters never split" };
    { upstream_file = "src/bottom_pane/selection_picker_tests.rs";
      upstream_tests = 6; verdict = Consistent;
      occx_check = "unit list picker selection";
      note = "tiny/shrinking keeps query and selection" };
    { upstream_file = "src/bottom_pane/selection_tabs_tests.rs";
      upstream_tests = 3; verdict = Consistent;
      occx_check = "unit list picker selection";
      note = "active tab always visible" };
    { upstream_file = "src/bottom_pane/picker_usage_tests.rs";
      upstream_tests = 5; verdict = Consistent;
      occx_check = "unit list picker selection";
      note = "lock contention never blocks later" };
    { upstream_file = "src/bottom_pane/tests/picker_hint_tests.rs";
      upstream_tests = 2; verdict = Consistent;
      occx_check = "unit list picker selection";
      note = "noncancelable drops standard hint" };
    { upstream_file =
        "src/bottom_pane/selection_row_links_tests.rs";
      upstream_tests = 1; verdict = Consistent;
      occx_check = "unit list picker selection";
      note = "complete url destinations kept" };
    { upstream_file = "src/bottom_pane/questions_tests.rs";
      upstream_tests = 6; verdict = Consistent;
      occx_check = "unit list picker selection";
      note = "draft kept; activity before spacing" };
    { upstream_file = "src/bottom_pane/shortcut_overlay_tests.rs";
      upstream_tests = 7; verdict = Consistent;
      occx_check = "unit list picker selection";
      note = "paste hint suppressed when rebound" };
    { upstream_file = "src/bottom_pane/skill_popup.rs";
      upstream_tests = 7; verdict = Consistent;
      occx_check = "unit list picker selection";
      note = "match tier before frequency/plugin rank" };
    { upstream_file = "src/bottom_pane/skills_toggle_view.rs";
      upstream_tests = 6; verdict = Consistent;
      occx_check = "unit list picker selection";
      note = "full names kept; filter preserves row" } ]

let list_picker_selection_mapped_tests =
  List.fold_left (fun acc c -> acc + c.upstream_tests) 0
    list_picker_selection_clusters

let list_picker_selection_prior_tests = 14

let list_picker_selection_blocked_tests = 0

let registered_total_after_list_picker_selection =
  registered_total_after_approval_elicitation_link
  + list_picker_selection_mapped_tests
  - list_picker_selection_prior_tests
  - list_picker_selection_blocked_tests

let residual_after_list_picker_selection =
  upstream_denominator
  - registered_total_after_list_picker_selection

let list_picker_selection_registry_pin =
  list_picker_selection_mapped_tests = 102
  && List.length list_picker_selection_clusters = 12
  && list_picker_selection_prior_tests = 14
  && list_picker_selection_blocked_tests = 0
  && registered_total_after_list_picker_selection = 2_166
  && residual_after_list_picker_selection = 5_241

(* ---- tui support round F: top-level text
   (protocol line supporting tui, 2026-12-27) ----
   Census chunk = wrapping remaining 37 (47 minus 10
   counted in the first unit-test pass) + mention_codec
   21 + table_detect remaining 18 (30 minus 12 counted
   in the first pass) + text_formatting 18 = 94,
   classified in
   codex_unit_test_top_level_text_census: pure semantic
   94, mock IO 0, snapshot golden 0, platform blocked 0
   (windows-path case is a data branch, Linux arm runs).
   Dual caliber: A+B semantic pins 94 and D snapshot
   entries 0 reported separately, never mixed.
   Census alone does not reduce the residual.
   Executable pins: 94 in
   codex_unit_test_top_level_text_checks, fail-open
   first: malformed mention links rejected, saved links
   in code stay literal, @-tokens never steal a later
   tool binding, invalid URL ports rejected, borrowed
   slices from another allocation rejected,
   mismatched/nested fence markers never close a fence,
   invalid JSON -> None.  Registered executable
   2,078 -> 2,172 (mapped 94, blocked 0), residual
   5,329 -> 5,235; no cross-track sums.  New production
   state codex_top_level_text_state (borrowed-slice
   identity, custom word splitter) over reused wrapping,
   mention codec, table fence and precision text bodies.
   True differences caught in reused production code:
   Codex_wrapping_url_surface.borrowed_slice_range
   searched by content and would accept a verbatim copy
   from another allocation where upstream pointer
   identity rejects it; compound graphemes (ZWJ chains,
   skin tones, halfwidth sound marks) were split; CRLF
   line-ending mode was ignored; and adaptive mixed
   URL/non-URL packing did not terminate when a non-URL
   word needed splitting or leading spaces were
   present.  The identity model and grapheme-correct
   packing in the new state file restore upstream
   semantics, assertions not weakened.  ococ overlap
   registered only. *)

let top_level_text_clusters =
  [ { upstream_file = "src/wrapping.rs"; upstream_tests = 37;
      verdict = True_diff_fixed;
      occx_check = "unit top level text";
      note = "borrowed slice identity; custom splitter" };
    { upstream_file = "src/mention_codec.rs";
      upstream_tests = 21; verdict = Consistent;
      occx_check = "unit top level text";
      note = "malformed/code-literal links never bind" };
    { upstream_file = "src/table_detect.rs";
      upstream_tests = 18; verdict = Consistent;
      occx_check = "unit top level text";
      note = "mismatched fence never closes" };
    { upstream_file = "src/text_formatting.rs";
      upstream_tests = 18; verdict = Consistent;
      occx_check = "unit top level text";
      note = "invalid json none; grapheme truncate" } ]

let top_level_text_mapped_tests =
  List.fold_left (fun acc c -> acc + c.upstream_tests) 0
    top_level_text_clusters

let top_level_text_blocked_tests = 0

let registered_total_after_top_level_text =
  registered_total_after_approval_elicitation_link
  + top_level_text_mapped_tests
  - top_level_text_blocked_tests

let residual_after_top_level_text =
  upstream_denominator - registered_total_after_top_level_text

let top_level_text_registry_pin =
  top_level_text_mapped_tests = 94
  && List.length top_level_text_clusters = 4
  && top_level_text_blocked_tests = 0
  && registered_total_after_top_level_text = 2_172
  && residual_after_top_level_text = 5_235

(* ---- tui support round C: chatwidget goal/model/
   permission/usage (tools line supporting tui,
   2026-12-27) ----
   Census chunk = goal_menu 10 + goal_status 8 +
   goal_validation 6 + model_picker 10 +
   session_model_selection 8 + reasoning_shortcuts 6 +
   model_display_name 3 + luna_reserve_usage 4 +
   permission_shortcuts 4 + permission_picker 2 +
   rate_limit_recovery 2 + usage_notice 12 +
   backend_banners 12 = 87, classified in
   codex_unit_test_chatwidget_goal_model_usage_census:
   pure semantic 21, mock IO 40 (channel/key/catalog
   harness), snapshot golden 26, platform blocked 0
   (windows arms are data branches; Linux arm runs).
   Dual caliber: A+B semantic pins 61 and D snapshot
   entries 26 reported separately, never mixed;
   snapshot golden format stays frozen.  Census
   alone does not reduce the residual.  Executable
   pins: 87 in
   codex_unit_test_chatwidget_goal_model_usage_checks,
   fail-open first: permission cancellation and
   ambiguous control bindings never select a mode,
   managed requirements submit nothing, full-access
   cancel applies nothing, unconfirmed provider
   switch blocks cached choices, rate-limit recovery
   holds submissions, banner CTA never implies
   recovery, stale catalog replies ignored.
   Registered executable 2,078 -> 2,165 (mapped 87,
   blocked 0), residual 5,329 -> 5,242; no
   cross-track sums.  New production state machine
   codex_chatwidget_goal_model_permission_usage_state,
   reusing goal token/elapsed formatting and
   usage-notice sparse-update state.  Difference
   caught against the older usage line builder: it
   always rendered 12-hour reset times and accepted
   overflowing reset timestamps; the new state
   omits invalid/past/present resets and pins the
   24-hour wording, assertions not weakened.
   ococ overlap registered only. *)

let chatwidget_goal_model_usage_clusters =
  [ { upstream_file = "src/chatwidget/tests/goal_menu.rs";
      upstream_tests = 10; verdict = Consistent;
      occx_check = "unit chatwidget goal model usage";
      note = "terminal edit restarts; leave-paused emits none" };
    { upstream_file = "src/chatwidget/goal_status.rs";
      upstream_tests = 8; verdict = Consistent;
      occx_check = "unit chatwidget goal model usage";
      note = "idle time before turn never counts" };
    { upstream_file =
        "src/chatwidget/tests/goal_validation.rs";
      upstream_tests = 6; verdict = Consistent;
      occx_check = "unit chatwidget goal model usage";
      note = "oversized objective emitted whole" };
    { upstream_file =
        "src/chatwidget/tests/model_picker_tests.rs";
      upstream_tests = 10; verdict = Consistent;
      occx_check = "unit chatwidget goal model usage";
      note = "stale catalog replies ignored" };
    { upstream_file =
        "src/chatwidget/tests/session_model_selection_tests.rs";
      upstream_tests = 8; verdict = Consistent;
      occx_check = "unit chatwidget goal model usage";
      note = "unconfirmed switch blocks cached choices" };
    { upstream_file =
        "src/chatwidget/reasoning_shortcuts.rs";
      upstream_tests = 6; verdict = Consistent;
      occx_check = "unit chatwidget goal model usage";
      note = "advertised order; unsupported no infer" };
    { upstream_file =
        "src/chatwidget/tests/model_display_name_tests.rs";
      upstream_tests = 3; verdict = Consistent;
      occx_check = "unit chatwidget goal model usage";
      note = "display name only; slug persists" };
    { upstream_file =
        "src/chatwidget/tests/luna_reserve_usage_tests.rs";
      upstream_tests = 4; verdict = Consistent;
      occx_check = "unit chatwidget goal model usage";
      note = "esc opens nothing; draft preserved" };
    { upstream_file =
        "src/chatwidget/tests/permission_shortcuts_tests.rs";
      upstream_tests = 4; verdict = Consistent;
      occx_check = "unit chatwidget goal model usage";
      note = "cancellation never selects a mode" };
    { upstream_file =
        "src/chatwidget/tests/permission_picker_tests.rs";
      upstream_tests = 2; verdict = Consistent;
      occx_check = "unit chatwidget goal model usage";
      note = "clipped warning disclosed; cancel applies none" };
    { upstream_file =
        "src/chatwidget/tests/rate_limit_recovery_tests.rs";
      upstream_tests = 2; verdict = Consistent;
      occx_check = "unit chatwidget goal model usage";
      note = "submissions held until model change" };
    { upstream_file = "src/chatwidget/usage_notice_tests.rs";
      upstream_tests = 12; verdict = True_diff_fixed;
      occx_check = "unit chatwidget goal model usage";
      note = "invalid reset omitted; 24h wording" };
    { upstream_file =
        "src/chatwidget/tests/backend_banners_tests.rs";
      upstream_tests = 12; verdict = Consistent;
      occx_check = "unit chatwidget goal model usage";
      note = "CTA never implies recovery" } ]

let chatwidget_goal_model_usage_mapped_tests =
  List.fold_left (fun acc c -> acc + c.upstream_tests) 0
    chatwidget_goal_model_usage_clusters

let chatwidget_goal_model_usage_blocked_tests = 0

let registered_total_after_chatwidget_goal_model_usage =
  registered_total_after_approval_elicitation_link
  + chatwidget_goal_model_usage_mapped_tests
  - chatwidget_goal_model_usage_blocked_tests

let residual_after_chatwidget_goal_model_usage =
  upstream_denominator
  - registered_total_after_chatwidget_goal_model_usage

let chatwidget_goal_model_usage_registry_pin =
  chatwidget_goal_model_usage_mapped_tests = 87
  && List.length chatwidget_goal_model_usage_clusters = 13
  && chatwidget_goal_model_usage_blocked_tests = 0
  && registered_total_after_chatwidget_goal_model_usage
     = 2_165
  && residual_after_chatwidget_goal_model_usage = 5_242

(* ---- tui support round D: history/transcript aux
   (cli line supporting tui, 2026-12-27) ----
   History-cell auxiliary 69 + transcript-view
   auxiliary 17 = 86 of 7,407, classified in
   codex_unit_test_history_transcript_aux_census:
   pure semantic 32, mock IO 19, snapshot golden 35,
   platform blocked 0 (cfg windows/unix arms are data
   branches, Linux arm runs).  Dual caliber: A+B
   semantic pins 51 and D snapshot entries 35 reported
   separately, never mixed; snapshot entries pinned on
   state/wording only, golden format frozen.
   Executable pins: 86 in
   codex_unit_test_history_transcript_aux_checks,
   fail-open first: hook context hidden on every
   surface, foreign-machine images never linked, copy
   feedback never claims host delivery when
   unconfirmed, stale copy completions ignored,
   Escape innermost-first.  Registered executable
   2,078 -> 2,164 (mapped 86, blocked 0), residual
   5,329 -> 5,243; no cross-track sums.  New
   production state codex_history_transcript_aux_state.
   No true difference found in reused production code
   this round (no prior executable surface for these
   decisions; assertions not weakened).  ococ overlap
   registered only. *)

let history_transcript_aux_clusters =
  [ { upstream_file = "src/history_cell/base_tests.rs";
      upstream_tests = 2; verdict = Consistent;
      occx_check = "unit history transcript aux";
      note = "context hidden; foreign image unlinked" };
    { upstream_file = "src/history_cell/computer_activity_tests.rs";
      upstream_tests = 5; verdict = Consistent;
      occx_check = "unit history transcript aux";
      note = "context hidden; foreign image unlinked" };
    { upstream_file = "src/history_cell/dynamic_tests.rs";
      upstream_tests = 2; verdict = Consistent;
      occx_check = "unit history transcript aux";
      note = "context hidden; foreign image unlinked" };
    { upstream_file = "src/history_cell/hook_cell.rs";
      upstream_tests = 7; verdict = Consistent;
      occx_check = "unit history transcript aux";
      note = "context hidden; foreign image unlinked" };
    { upstream_file = "src/history_cell/mcp_tests.rs";
      upstream_tests = 12; verdict = Consistent;
      occx_check = "unit history transcript aux";
      note = "context hidden; foreign image unlinked" };
    { upstream_file = "src/history_cell/messages_tests.rs";
      upstream_tests = 15; verdict = Consistent;
      occx_check = "unit history transcript aux";
      note = "context hidden; foreign image unlinked" };
    { upstream_file = "src/history_cell/patches_tests.rs";
      upstream_tests = 6; verdict = Consistent;
      occx_check = "unit history transcript aux";
      note = "context hidden; foreign image unlinked" };
    { upstream_file = "src/history_cell/plans_tests.rs";
      upstream_tests = 2; verdict = Consistent;
      occx_check = "unit history transcript aux";
      note = "context hidden; foreign image unlinked" };
    { upstream_file = "src/history_cell/request_user_input_tests.rs";
      upstream_tests = 1; verdict = Consistent;
      occx_check = "unit history transcript aux";
      note = "context hidden; foreign image unlinked" };
    { upstream_file = "src/history_cell/search_tests.rs";
      upstream_tests = 4; verdict = Consistent;
      occx_check = "unit history transcript aux";
      note = "context hidden; foreign image unlinked" };
    { upstream_file = "src/history_cell/separators_tests.rs";
      upstream_tests = 9; verdict = Consistent;
      occx_check = "unit history transcript aux";
      note = "context hidden; foreign image unlinked" };
    { upstream_file = "src/history_cell/session_transcript_tests.rs";
      upstream_tests = 2; verdict = Consistent;
      occx_check = "unit history transcript aux";
      note = "context hidden; foreign image unlinked" };
    { upstream_file = "src/history_cell/warnings_tests.rs";
      upstream_tests = 2; verdict = Consistent;
      occx_check = "unit history transcript aux";
      note = "context hidden; foreign image unlinked" };
    { upstream_file = "src/transcript_view/activity_tests.rs";
      upstream_tests = 3; verdict = Consistent;
      occx_check = "unit history transcript aux";
      note = "context hidden; foreign image unlinked" };
    { upstream_file = "src/transcript_view/bookmark_tests.rs";
      upstream_tests = 3; verdict = Consistent;
      occx_check = "unit history transcript aux";
      note = "context hidden; foreign image unlinked" };
    { upstream_file = "src/transcript_view/composer_gap_tests.rs";
      upstream_tests = 4; verdict = Consistent;
      occx_check = "unit history transcript aux";
      note = "context hidden; foreign image unlinked" };
    { upstream_file = "src/transcript_view/copy_on_select_tests.rs";
      upstream_tests = 4; verdict = Consistent;
      occx_check = "unit history transcript aux";
      note = "context hidden; foreign image unlinked" };
    { upstream_file = "src/transcript_view/diff_source_tests.rs";
      upstream_tests = 3; verdict = Consistent;
      occx_check = "unit history transcript aux";
      note = "context hidden; foreign image unlinked" } ]

let history_transcript_aux_mapped_tests =
  List.fold_left (fun acc c -> acc + c.upstream_tests) 0
    history_transcript_aux_clusters

let history_transcript_aux_blocked_tests = 0

let registered_total_after_history_transcript_aux =
  registered_total_after_approval_elicitation_link
  + history_transcript_aux_mapped_tests
  - history_transcript_aux_blocked_tests

let residual_after_history_transcript_aux =
  upstream_denominator
  - registered_total_after_history_transcript_aux

let history_transcript_aux_registry_pin =
  history_transcript_aux_mapped_tests = 86
  && List.length history_transcript_aux_clusters = 18
  && history_transcript_aux_blocked_tests = 0
  && registered_total_after_history_transcript_aux = 2_164
  && residual_after_history_transcript_aux = 5_243
(* ---- tui support round E: analytics/sidebar/dots
   (sandbox line supporting tui, 2026-12-27) ----
   Census chunk = analytics 52 + sidebar 35 + dots 4
   = 91, classified in
   codex_unit_test_analytics_sidebar_dots_census:
   pure semantic 32, mock IO 34 (load/channel/HTTP
   harness), snapshot golden 25, platform blocked 0
   (windows arms simulate paths as data on Linux).
   Dual caliber: A+B semantic pins 66 and D snapshot
   entries 25 reported separately, never mixed;
   snapshot golden format stays frozen.  Census alone
   does not reduce the residual.  Executable pins: 91
   in codex_unit_test_analytics_sidebar_dots_checks,
   fail-open first: RPC diagnostics/stats errors never
   exposed, account change rejects in-flight profile,
   unsupported groupings/invalid plan fail closed,
   missing attribution/components never invented zero,
   network shares/NUL display-only, remote edits not
   local proof, stale fallbacks never steal focus.
   Registered executable 2,078 -> 2,169 (mapped 91,
   blocked 0), residual 5,329 -> 5,238; no
   cross-track sums.  New production state machine
   codex_analytics_sidebar_dots_state.  No true
   difference found in reused production code this
   round (no prior executable surface for these
   decisions; assertions not weakened).  ococ overlap
   registered only. *)

let analytics_sidebar_dots_clusters =
  [ { upstream_file = "src/analytics/*_tests.rs";
      upstream_tests = 52; verdict = Consistent;
      occx_check = "unit analytics sidebar dots";
      note = "missing vs zero; diagnostics hidden" };
    { upstream_file = "src/app/sidebar*_tests.rs";
      upstream_tests = 35; verdict = Consistent;
      occx_check = "unit analytics sidebar dots";
      note = "shares/NUL display-only; stale ignored" };
    { upstream_file = "src/app/dots/*_tests.rs";
      upstream_tests = 4; verdict = Consistent;
      occx_check = "unit analytics sidebar dots";
      note = "receipt latest only; per-room FIFO" } ]

let analytics_sidebar_dots_mapped_tests =
  List.fold_left (fun acc c -> acc + c.upstream_tests) 0
    analytics_sidebar_dots_clusters

let analytics_sidebar_dots_blocked_tests = 0

let registered_total_after_analytics_sidebar_dots =
  registered_total_after_approval_elicitation_link
  + analytics_sidebar_dots_mapped_tests
  - analytics_sidebar_dots_blocked_tests

let residual_after_analytics_sidebar_dots =
  upstream_denominator
  - registered_total_after_analytics_sidebar_dots

let analytics_sidebar_dots_registry_pin =
  analytics_sidebar_dots_mapped_tests = 91
  && List.length analytics_sidebar_dots_clusters = 3
  && analytics_sidebar_dots_blocked_tests = 0
  && registered_total_after_analytics_sidebar_dots = 2_169
  && residual_after_analytics_sidebar_dots = 5_238


(* ---- tui support round integration (2026-12-27) ----
   Six parallel support lines A-F integrated on the
   round-22 base (registered 2,078 / residual 5,329 of
   7,407).  Gross mapped 82 + 102 + 87 + 86 + 91 + 94
   = 542; deductions: B prior-registered 14 and A
   platform-blocked 1 (cfg(windows) disconnect arm,
   skip-counted, never fake-cleared), so net new
   registered = 527, registered total 2,605, residual
   4,802.  No upstream file is claimed by two support
   lines; B/F overlaps with earlier passes are already
   netted in their mapped counts.  Dual caliber, never
   mixed: A+B semantic pins 384 (A 51 + B 61 + C 61 +
   D 51 + E 66 + F 94) reported separately from D
   snapshot-golden entries 149 plus B render-frame 8
   (frozen format, state/wording pinned); C blocked
   count = 1.  384 + 149 + 8 + 1 = 542 gross. *)

let support_integration_gross_mapped =
  app_backend_reconnect_exit_mapped_tests
  + list_picker_selection_mapped_tests
  + chatwidget_goal_model_usage_mapped_tests
  + history_transcript_aux_mapped_tests
  + analytics_sidebar_dots_mapped_tests
  + top_level_text_mapped_tests

let support_integration_net_registered =
  support_integration_gross_mapped
  - list_picker_selection_prior_tests
  - app_backend_reconnect_exit_blocked_tests
  - list_picker_selection_blocked_tests
  - chatwidget_goal_model_usage_blocked_tests
  - history_transcript_aux_blocked_tests
  - analytics_sidebar_dots_blocked_tests
  - top_level_text_blocked_tests

let registered_total_after_support_integration =
  registered_total_after_approval_elicitation_link
  + support_integration_net_registered

let residual_after_support_integration =
  upstream_denominator
  - registered_total_after_support_integration

let support_integration_registry_pin =
  support_integration_gross_mapped = 542
  && support_integration_net_registered = 527
  && registered_total_after_support_integration = 2_605
  && residual_after_support_integration = 4_802

(* ---- tui support round 2 A-line: app recap/title/tips
   (config line supporting tui, 2026-12-27) ----
   Census chunk = recap_tests 45 + recap_generation 8 +
   thread_title_tests 23 + turn_tips_tests 5 = 81,
   classified in
   codex_unit_test_app_recap_title_tips_census: pure
   semantic 35, mock IO 27 (timer/channel/app-server
   harness), snapshot golden 19, platform blocked 0
   (windows cwd arm is a data branch on this host).
   Name-by-name check against all prior censuses and
   this registry: none of the 81 was already mapped, so
   gross = net new = 81.  Dual caliber: A+B semantic
   pins 62 and D snapshot entries 19 reported
   separately, never mixed; snapshot golden format
   stays frozen, state/wording pinned.  Census alone
   does not reduce the residual.  Executable pins: 81
   in codex_unit_test_app_recap_title_tips_checks,
   fail-open first: opt-out/cloud/stale/obsolete recap
   work discarded without clearing a newer owner,
   temporary structured threads reject tool/input
   requests with -32000, malformed/extra-field/oversized
   generated metadata rejected, manual rename beats
   automatic title, private realtime text never enters
   a title prompt, duplicate/failed turns never spend
   tip exposure.  Registered executable 2,605 -> 2,686
   (mapped 81, blocked 0), residual 4,802 -> 4,721; no
   cross-track sums.  New production state machine
   codex_app_recap_title_tips_state.  Registered
   unwired gap: the live app loop does not yet call
   this state machine for recap scheduling/generation,
   automatic/manual thread-title generation, or turn
   tips (no prior executable surface for these
   decisions was found in occx/lib/tui, so no true
   difference in reused production code this round;
   assertions not weakened).  ococ overlap registered
   only. *)

let app_recap_title_tips_clusters =
  [ { upstream_file = "src/app/recap_tests.rs";
      upstream_tests = 45; verdict = Consistent;
      occx_check = "unit app recap title tips";
      note = "bounded history; stale discarded" };
    { upstream_file = "src/app/tests/recap_generation_tests.rs";
      upstream_tests = 8; verdict = Consistent;
      occx_check = "unit app recap title tips";
      note = "cloud/opt-out idle; temp thread rejects" };
    { upstream_file = "src/app/thread_title_tests.rs";
      upstream_tests = 23; verdict = Consistent;
      occx_check = "unit app recap title tips";
      note = "manual wins; private text excluded" };
    { upstream_file = "src/app/turn_tips_tests.rs";
      upstream_tests = 5; verdict = Consistent;
      occx_check = "unit app recap title tips";
      note = "exposure cadence; hidden spends nothing" } ]

let app_recap_title_tips_mapped_tests =
  List.fold_left (fun acc c -> acc + c.upstream_tests) 0
    app_recap_title_tips_clusters

let app_recap_title_tips_blocked_tests = 0

let registered_total_after_app_recap_title_tips =
  registered_total_after_support_integration
  + app_recap_title_tips_mapped_tests
  - app_recap_title_tips_blocked_tests

let residual_after_app_recap_title_tips =
  upstream_denominator
  - registered_total_after_app_recap_title_tips

let app_recap_title_tips_registry_pin =
  app_recap_title_tips_mapped_tests = 81
  && List.length app_recap_title_tips_clusters = 4
  && app_recap_title_tips_blocked_tests = 0
  && registered_total_after_app_recap_title_tips = 2_686
  && residual_after_app_recap_title_tips = 4_721
(* ---- tui support round two B: composer edit
   completion (cli line supporting tui, 2026-12-27) ----
   Bottom-pane composer cluster: completion_target
   13 + edit_history 45 + paste 12 + slash_argument
   17 = 87 gross.  The four files were classified in
   the bottom_pane census (720) but left unpinned and
   carry no earlier verdict cluster; none of the 87
   names appears in any other census and the
   list_picker_selection files are disjoint, so prior
   registered = 0.  One cfg(windows) AltGr
   delete-word arm is platform-blocked, skip-counted,
   never fake-cleared; net new registered 86.
   Registered 2,605 -> 2,691, residual 4,802 ->
   4,716 of 7,407; no cross-track sums.  Dual
   caliber, never mixed: A+B semantic pins 69
   (A 56 + B 13) reported separately from D snapshot
   entries 17 (golden format frozen, state/wording
   pinned); C blocked 1.  69 + 17 + 1 = 87 gross.
   Executable pins in
   codex_unit_test_composer_edit_completion_checks
   over the new production surfaces
   codex_composer_edit_completion_state and
   codex_composer_vim_key_state, reusing
   completion-target arbitration, named/MCP target
   walks, paste-burst timing and the image size cap.
   True differences fixed (assertions not weakened):
   the composer had no executable transaction layer
   for grouped typing/backspace undo, complete Vim
   edit grouping with repeat/search/replace recovery,
   history-search preview isolation, recovered-draft
   append, paste-burst tab/enter capture, image-path
   paste classification with shell unquoting, or the
   slash argument popup with async MCP names,
   revalidating acceptance and restricted/parent
   policy; bound mentions, shell parameters, invalid
   or oversized image paths, stale MCP results and
   exposed bang/slash prefixes are fail-closed.
   Registered wiring gap: Codex_composer does not yet
   delegate its Vim edit-history transactions, slash
   argument popup or paste-burst tab handling to the
   new state modules.  ococ overlap registered only;
   no replacement. *)

let composer_edit_completion_clusters =
  [ { upstream_file =
        "src/bottom_pane/chat_composer/completion_target_tests.rs";
      upstream_tests = 13; verdict = Consistent;
      occx_check = "unit composer edit completion";
      note = "bound mention arbitration; shell params never complete" };
    { upstream_file =
        "src/bottom_pane/chat_composer/edit_history_tests.rs";
      upstream_tests = 45; verdict = True_diff_fixed;
      occx_check = "unit composer edit completion";
      note = "vim transactions/repeat/search/recovery; 1 windows blocked" };
    { upstream_file =
        "src/bottom_pane/chat_composer/paste_tests.rs";
      upstream_tests = 12; verdict = True_diff_fixed;
      occx_check = "unit composer edit completion";
      note = "burst tab/enter; image path shell unquoting fail-closed" };
    { upstream_file =
        "src/bottom_pane/chat_composer/slash_argument_tests.rs";
      upstream_tests = 17; verdict = True_diff_fixed;
      occx_check = "unit composer edit completion";
      note = "argument popup revalidates; stale MCP never reopens" } ]

let composer_edit_completion_mapped_tests =
  List.fold_left (fun acc c -> acc + c.upstream_tests) 0
    composer_edit_completion_clusters

let composer_edit_completion_prior_tests = 0

let composer_edit_completion_blocked_tests = 1

let registered_total_after_composer_edit_completion =
  registered_total_after_support_integration
  + composer_edit_completion_mapped_tests
  - composer_edit_completion_prior_tests
  - composer_edit_completion_blocked_tests

let residual_after_composer_edit_completion =
  upstream_denominator
  - registered_total_after_composer_edit_completion

let composer_edit_completion_registry_pin =
  composer_edit_completion_mapped_tests = 87
  && List.length composer_edit_completion_clusters = 4
  && composer_edit_completion_prior_tests = 0
  && composer_edit_completion_blocked_tests = 1
  && registered_total_after_composer_edit_completion = 2_691
  && residual_after_composer_edit_completion = 4_716

(* ---- tui support round 2 line C: chatwidget
   activity/rendering aux (protocol line supporting
   tui, 2026-12-27) ----
   Census chunk = tool_activity 8 + computer_activity
   5 + dynamic_activity 3 + subagent_activity 3 +
   rendering 14 + completion_styling 6 +
   history_projection 7 + replay_render 3 +
   terminal_title 7 + program_status 2 +
   terminal_program_status 2 + list_spacing 1 +
   sparkle_submission 1 + compaction 6 + pets 6 +
   copy_export_picker 5 + worktree_picker 5 = 84 gross,
   all net new (逐名核对全部 census 与 verdicts, none
   previously mapped), classified in
   codex_unit_test_chatwidget_activity_rendering_aux_census:
   pure semantic 39, mock IO 8, snapshot golden 37,
   platform blocked 0.  Dual caliber, never mixed:
   A+B semantic pins 47 versus D snapshot entries 37,
   frozen format with state/wording pinned.  Census
   alone does not reduce the residual.  Executable
   pins: 84 in
   codex_unit_test_chatwidget_activity_rendering_aux_checks,
   fail-open first: progress/completion/recovery only
   touch the owning call and turn, interruption stops
   progress, stale pet/worktree completions never
   replace the current surface, replay starts no live
   side effects, failed/interrupted turns never report
   success, terminal drain never opens a queued
   question, current checkout protected from removal.
   Registered executable 2,605 -> 2,689 (mapped 84,
   blocked 0), residual 4,802 -> 4,718; no cross-track
   sums.  New production state machine
   codex_chatwidget_activity_rendering_aux_state.
   Registered unwired gap: this decision layer is not
   yet called from the live chatwidget render/activity
   path (no caller outside selftest); wiring is a
   follow-up, not fake-claimed.  No true difference
   found in reused production code this round (no
   prior executable surface for these decisions;
   assertions not weakened).  ococ overlap registered
   only. *)

let chatwidget_activity_rendering_aux_clusters =
  [ { upstream_file = "src/chatwidget/tests/tool_activity_tests.rs";
      upstream_tests = 8; verdict = Consistent;
      occx_check = "unit chatwidget activity rendering aux";
      note = "owning call/turn only; interruption stops progress" };
    { upstream_file = "src/chatwidget/tests/computer_activity_tests.rs";
      upstream_tests = 5; verdict = Consistent;
      occx_check = "unit chatwidget activity rendering aux";
      note = "grouping boundaries; reasoning order" };
    { upstream_file = "src/chatwidget/tests/dynamic_activity_tests.rs";
      upstream_tests = 3; verdict = Consistent;
      occx_check = "unit chatwidget activity rendering aux";
      note = "retained across fallbacks; drain before interrupt" };
    { upstream_file = "src/chatwidget/tests/subagent_activity_tests.rs";
      upstream_tests = 3; verdict = Consistent;
      occx_check = "unit chatwidget activity rendering aux";
      note = "stream/answer preserved; no queued question" };
    { upstream_file = "src/chatwidget/rendering_tests.rs";
      upstream_tests = 14; verdict = Consistent;
      occx_check = "unit chatwidget activity rendering aux";
      note = "layout cache key; external writer notice" };
    { upstream_file = "src/chatwidget/tests/completion_styling_tests.rs";
      upstream_tests = 6; verdict = Consistent;
      occx_check = "unit chatwidget activity rendering aux";
      note = "failed/interrupted never success; replay inert" };
    { upstream_file = "src/chatwidget/tests/history_projection.rs";
      upstream_tests = 7; verdict = Consistent;
      occx_check = "unit chatwidget activity rendering aux";
      note = "visualization gating; patch renders once" };
    { upstream_file = "src/chatwidget/tests/replay_render_tests.rs";
      upstream_tests = 3; verdict = Consistent;
      occx_check = "unit chatwidget activity rendering aux";
      note = "hidden cloud reply; reply separation" };
    { upstream_file = "src/chatwidget/tests/terminal_title.rs";
      upstream_tests = 7; verdict = Consistent;
      occx_check = "unit chatwidget activity rendering aux";
      note = "action required gating; identity fallback" };
    { upstream_file = "src/chatwidget/tests/program_status.rs";
      upstream_tests = 2; verdict = Consistent;
      occx_check = "unit chatwidget activity rendering aux";
      note = "replayed results not new" };
    { upstream_file =
        "src/chatwidget/tests/terminal_program_status.rs";
      upstream_tests = 2; verdict = Consistent;
      occx_check = "unit chatwidget activity rendering aux";
      note = "foreground detail only" };
    { upstream_file = "src/chatwidget/tests/list_spacing_tests.rs";
      upstream_tests = 1; verdict = Consistent;
      occx_check = "unit chatwidget activity rendering aux";
      note = "compact streaming, reflow on finish" };
    { upstream_file =
        "src/chatwidget/tests/sparkle_submission_tests.rs";
      upstream_tests = 1; verdict = Consistent;
      occx_check = "unit chatwidget activity rendering aux";
      note = "sparkle consumed before rendering" };
    { upstream_file = "src/chatwidget/tests/compaction_tests.rs";
      upstream_tests = 6; verdict = Consistent;
      occx_check = "unit chatwidget activity rendering aux";
      note = "turn time preserved; history starts no timer" };
    { upstream_file = "src/chatwidget/pets_tests.rs";
      upstream_tests = 6; verdict = Consistent;
      occx_check = "unit chatwidget activity rendering aux";
      note = "stale completions rejected; policy reload hides" };
    { upstream_file =
        "src/chatwidget/tests/copy_export_picker_tests.rs";
      upstream_tests = 5; verdict = Consistent;
      occx_check = "unit chatwidget activity rendering aux";
      note = "payload/draft preserved; no overwrite" };
    { upstream_file = "src/chatwidget/tests/worktree_picker_tests.rs";
      upstream_tests = 5; verdict = Consistent;
      occx_check = "unit chatwidget activity rendering aux";
      note = "stale results ignored; current checkout protected" } ]

let chatwidget_activity_rendering_aux_mapped_tests =
  List.fold_left (fun acc c -> acc + c.upstream_tests) 0
    chatwidget_activity_rendering_aux_clusters

let chatwidget_activity_rendering_aux_blocked_tests = 0

let registered_total_after_chatwidget_activity_rendering_aux =
  registered_total_after_support_integration
  + chatwidget_activity_rendering_aux_mapped_tests
  - chatwidget_activity_rendering_aux_blocked_tests

let residual_after_chatwidget_activity_rendering_aux =
  upstream_denominator
  - registered_total_after_chatwidget_activity_rendering_aux

let chatwidget_activity_rendering_aux_registry_pin =
  chatwidget_activity_rendering_aux_mapped_tests = 84
  && List.length chatwidget_activity_rendering_aux_clusters = 17
  && chatwidget_activity_rendering_aux_blocked_tests = 0
  && registered_total_after_chatwidget_activity_rendering_aux = 2_689
  && residual_after_chatwidget_activity_rendering_aux = 4_718
(* ---- tui support round 2 line D: diff/exec/git-diff
   render (tools line supporting tui, 2026-12-27) ----
   diff_render 45 + exec_cell live_output 8 + render
   14 + transcript 1 + get_git_diff 12 = 80, classified
   in codex_unit_test_diff_exec_render_census: pure
   semantic 48, mock IO 12 (fake git runner / tempdir
   harness), snapshot golden 20, platform blocked 0
   (cfg(windows) arms simulated as data on Linux).
   Checked by name against every prior census and this
   file: gross = net new 80.  Dual caliber: A+B
   semantic pins 60 and D snapshot entries 20 reported
   separately, never mixed; snapshot golden format
   stays frozen.  Executable pins: 80 in
   codex_unit_test_diff_exec_render_checks, fail-open
   first: /diff helpers never execute, missing blobs
   never fetch, profiled discovery errors preserved,
   unknown extensions unhighlighted, ansi16 paints no
   background, truncated ANSI never hides the tail.
   Registered executable 2,605 -> 2,685 (mapped 80,
   blocked 0), residual 4,802 -> 4,722; no cross-track
   sums.  True differences fixed in reused production
   codex_exec_cell_render (live-output bounded storage
   and progress-row resolution, output_lines per-side
   limits with transcript hint, middle/start truncation
   ellipsis semantics, interaction summary escaping);
   new state codex_diff_exec_render_state.  ococ
   overlap registered only. *)

let diff_exec_render_clusters =
  [ { upstream_file = "src/diff_render.rs";
      upstream_tests = 45; verdict = True_diff_fixed;
      occx_check = "unit diff exec render";
      note = "ansi16 fg only; unknown ext plain" };
    { upstream_file = "src/exec_cell/live_output_tests.rs";
      upstream_tests = 8; verdict = True_diff_fixed;
      occx_check = "unit diff exec render";
      note = "bounded storage; tail never hidden" };
    { upstream_file = "src/exec_cell/render.rs";
      upstream_tests = 14; verdict = True_diff_fixed;
      occx_check = "unit diff exec render";
      note = "per-side limits; hint wording" };
    { upstream_file = "src/exec_cell/transcript_tests.rs";
      upstream_tests = 1; verdict = Consistent;
      occx_check = "unit diff exec render";
      note = "reasoning omitted; input retained" };
    { upstream_file = "src/get_git_diff.rs";
      upstream_tests = 12; verdict = Consistent;
      occx_check = "unit diff exec render";
      note = "helpers never execute; no fetch" } ]

let diff_exec_render_mapped_tests =
  List.fold_left (fun acc c -> acc + c.upstream_tests) 0
    diff_exec_render_clusters

let diff_exec_render_blocked_tests = 0

let registered_total_after_diff_exec_render =
  registered_total_after_support_integration
  + diff_exec_render_mapped_tests
  - diff_exec_render_blocked_tests

let residual_after_diff_exec_render =
  upstream_denominator
  - registered_total_after_diff_exec_render

let diff_exec_render_registry_pin =
  diff_exec_render_mapped_tests = 80
  && List.length diff_exec_render_clusters = 5
  && diff_exec_render_blocked_tests = 0
  && registered_total_after_diff_exec_render = 2_685
  && residual_after_diff_exec_render = 4_722
(* ---- tui support round 2 E: top-level misc
   (sandbox line supporting tui, 2026-12-27) ----
   Census chunk = clipboard_copy 18 + clipboard_html
   5 + clipboard_paste 11 + clipboard_paste_tests 2
   + config_update 5 + cwd_prompt 11 +
   dynamic_tools_response 2 + dynamic_tools 15 +
   experimental_features 2 + daemon_recovery 1 +
   daemon_startup 8 + device_login 6 +
   backend_banners 2 = 88 gross, 0 already mapped
   (checked by name against all prior censuses and
   verdicts), classified in
   codex_unit_test_top_level_misc_census: pure
   semantic 35, mock IO 39, snapshot golden 12,
   platform blocked 2 (cfg(windows) WSL image helper
   and unprotected-socket arm, skip-counted, never
   fake-cleared).  Dual caliber: A+B semantic pins 74
   and D snapshot entries 12 reported separately,
   never mixed; snapshot golden format stays frozen.
   Census alone does not reduce the residual.
   Executable pins: 86 in
   codex_unit_test_top_level_misc_checks, fail-open
   first: empty copy touches no backend, terminal-only
   copy unconfirmed, unsafe destinations/images inert,
   untrusted repository not overridden by subdir,
   self/duplicate wait and self-archive rejected,
   daemon fallback implicit-only, restart defaults to
   cancel, banner bounds enforced.  Registered
   executable 2,605 -> 2,691 (gross 88, blocked 2,
   net 86), residual 4,802 -> 4,716; no cross-track
   sums.  New production state machine
   codex_top_level_misc_state.  No true difference
   found in reused production code this round (no
   prior executable surface for these decisions;
   assertions not weakened).  Unwired gap registered:
   the new state decisions are not yet wired into the
   live clipboard/daemon/dynamic-tool execution paths,
   which keep their existing surfaces.  ococ overlap
   registered only. *)

let top_level_misc_clusters =
  [ { upstream_file = "src/clipboard_copy.rs";
      upstream_tests = 18; verdict = Consistent;
      occx_check = "unit top level misc";
      note = "routing; terminal-only unconfirmed" };
    { upstream_file = "src/clipboard_html_tests.rs";
      upstream_tests = 5; verdict = Consistent;
      occx_check = "unit top level misc";
      note = "images inert; unsafe dest visible" };
    { upstream_file = "src/clipboard_paste.rs";
      upstream_tests = 11; verdict = Consistent;
      occx_check = "unit top level misc";
      note = "single path only; mount-gated WSL" };
    { upstream_file = "src/clipboard_paste_tests.rs";
      upstream_tests = 2; verdict = Consistent;
      occx_check = "unit top level misc";
      note = "files in order; 1 windows blocked" };
    { upstream_file = "src/config_update_tests.rs";
      upstream_tests = 5; verdict = Consistent;
      occx_check = "unit top level misc";
      note = "trust preserved; canonical wins" };
    { upstream_file = "src/cwd_prompt.rs";
      upstream_tests = 11; verdict = Consistent;
      occx_check = "unit top level misc";
      note = "session default; esc session" };
    { upstream_file = "src/dynamic_tools_response_tests.rs";
      upstream_tests = 2; verdict = Consistent;
      occx_check = "unit top level misc";
      note = "targets preserved; text shortened" };
    { upstream_file = "src/dynamic_tools_tests.rs";
      upstream_tests = 15; verdict = Consistent;
      occx_check = "unit top level misc";
      note = "self/duplicate rejected; selectors stripped" };
    { upstream_file = "src/experimental_features_tests.rs";
      upstream_tests = 2; verdict = Consistent;
      occx_check = "unit top level misc";
      note = "pagination bounded; defaults write null" };
    { upstream_file = "src/daemon_recovery_tests.rs";
      upstream_tests = 1; verdict = Consistent;
      occx_check = "unit top level misc";
      note = "explicit restart; default cancel" };
    { upstream_file = "src/daemon_startup_tests.rs";
      upstream_tests = 8; verdict = Consistent;
      occx_check = "unit top level misc";
      note = "implicit fallback only; 1 windows blocked" };
    { upstream_file = "src/device_login_tests.rs";
      upstream_tests = 6; verdict = Consistent;
      occx_check = "unit top level misc";
      note = "success not lost; legacy skips" };
    { upstream_file = "src/backend_banners_tests.rs";
      upstream_tests = 2; verdict = Consistent;
      occx_check = "unit top level misc";
      note = "bounded banner content rejected" } ]

let top_level_misc_mapped_tests =
  List.fold_left (fun acc c -> acc + c.upstream_tests) 0
    top_level_misc_clusters

let top_level_misc_blocked_tests = 2

let registered_total_after_top_level_misc =
  registered_total_after_support_integration
  + top_level_misc_mapped_tests
  - top_level_misc_blocked_tests

let residual_after_top_level_misc =
  upstream_denominator - registered_total_after_top_level_misc

let top_level_misc_registry_pin =
  top_level_misc_mapped_tests = 88
  && List.length top_level_misc_clusters = 13
  && top_level_misc_blocked_tests = 2
  && registered_total_after_top_level_misc = 2_691
  && residual_after_top_level_misc = 4_716
(* ---- tui support round 2 F-line: terminal/theme/
   statusline render foundations (2026-12-27) ----
   Census chunk = custom_terminal 15 + cursor 8 +
   shading 4 + terminal_capabilities 7 + identity 4 +
   tmux 6 + tmux_clipboard 4 + hyperlinks 5 + title 6 +
   palette 2 + theme_picker 9 + model themes 1 +
   statusline_reader 16 + width 5 + clock_format 4
   = 96 gross, classified in
   codex_unit_test_terminal_theme_statusline_census:
   pure semantic 44, mock IO 34, snapshot golden 17,
   platform blocked 1 (cfg macos pty size, skip-counted).
   Dual caliber: A+B semantic pins 78 and D snapshot
   entries 17 reported separately, never mixed; golden
   format frozen.  Census alone does not reduce the
   residual.  Executable pins: 96 in
   codex_unit_test_terminal_theme_statusline_checks,
   fail-open first: oversized hyperlink destinations
   plain text, title controls/bidi stripped, unknown
   tmux mouse never disables capture, clipboard fails
   closed without Ms, stale statusline replies discarded,
   private provider errors hidden.  Registered
   executable 2,605 -> 2,700 (gross mapped 96, blocked
   1, net new 95), residual 4,802 -> 4,707; no
   cross-track sums.  New production state machine
   codex_terminal_theme_statusline_render_state, reusing
   terminal_title/width/palette production surfaces.
   ococ overlap registered only. *)

let terminal_theme_statusline_clusters =
  [ { upstream_file = "src/custom_terminal.rs + tests";
      upstream_tests = 27; verdict = Consistent;
      occx_check = "unit terminal theme statusline";
      note = "diff/cursor/shading; macos pty blocked" };
    { upstream_file = "src/terminal_capabilities* + tmux*";
      upstream_tests = 21; verdict = Consistent;
      occx_check = "unit terminal theme statusline";
      note = "identity/pane/clipboard fail closed" };
    { upstream_file = "src/terminal_hyperlinks/title/palette";
      upstream_tests = 13; verdict = Consistent;
      occx_check = "unit terminal theme statusline";
      note = "oversized plain; title sanitized" };
    { upstream_file = "src/theme_picker*";
      upstream_tests = 10; verdict = Consistent;
      occx_check = "unit terminal theme statusline";
      note = "preview/subtitle/model restore" };
    { upstream_file = "src/chatwidget/statusline_reader_tests.rs";
      upstream_tests = 16; verdict = Consistent;
      occx_check = "unit terminal theme statusline";
      note = "stale discarded; errors hidden" };
    { upstream_file = "src/width.rs + clock_format_tests.rs";
      upstream_tests = 9; verdict = Consistent;
      occx_check = "unit terminal theme statusline";
      note = "width guards; clock patterns" } ]

let terminal_theme_statusline_mapped_tests =
  List.fold_left (fun acc c -> acc + c.upstream_tests) 0
    terminal_theme_statusline_clusters

let terminal_theme_statusline_blocked_tests = 1

let registered_total_after_terminal_theme_statusline =
  registered_total_after_support_integration
  + terminal_theme_statusline_mapped_tests
  - terminal_theme_statusline_blocked_tests

let residual_after_terminal_theme_statusline =
  upstream_denominator
  - registered_total_after_terminal_theme_statusline

let terminal_theme_statusline_registry_pin =
  terminal_theme_statusline_mapped_tests = 96
  && List.length terminal_theme_statusline_clusters = 6
  && terminal_theme_statusline_blocked_tests = 1
  && registered_total_after_terminal_theme_statusline = 2_700
  && residual_after_terminal_theme_statusline = 4_707

(* ---- tui support round 2 integration summary
   (2026-12-27) ---- Six parallel support lines on the
   round-1 integrated base (registered 2,605, residual
   4,802, denominator 7,407): A app recap/title/tips
   81, B composer edit/completion 87 gross (86 net,
   1 windows blocked), C chatwidget activity/rendering
   aux 84, D diff/exec render 80, E top-level misc 88
   gross (86 net, 2 windows blocked), F terminal/
   theme/statusline 96 gross (95 net, 1 macOS
   blocked).  Gross mapped 516; net new registered
   512 after the 4 platform-blocked arms (skip-counted,
   not fake-cleared).  Registered total 3,117,
   residual 4,290.  Each line standalone figure is
   computed from the shared 2,605 base and must not be
   summed; the integrated total is pinned by
   support_round_two_integration_registry_pin.
   Dual caliber, never mixed: A+B semantic pins 390
   (A 62, B 69, C 47, D 60, E 74, F 78) versus D
   snapshot-golden entries 122 (frozen format,
   state/wording pinned), blocked 4.
   390 + 122 + 4 = 516 gross. *)

let support_round_two_gross_mapped =
  app_recap_title_tips_mapped_tests
  + composer_edit_completion_mapped_tests
  + chatwidget_activity_rendering_aux_mapped_tests
  + diff_exec_render_mapped_tests
  + top_level_misc_mapped_tests
  + terminal_theme_statusline_mapped_tests

let support_round_two_net_registered =
  support_round_two_gross_mapped
  - app_recap_title_tips_blocked_tests
  - composer_edit_completion_blocked_tests
  - chatwidget_activity_rendering_aux_blocked_tests
  - diff_exec_render_blocked_tests
  - top_level_misc_blocked_tests
  - terminal_theme_statusline_blocked_tests

let registered_total_after_support_round_two =
  registered_total_after_support_integration
  + support_round_two_net_registered

let residual_after_support_round_two =
  upstream_denominator
  - registered_total_after_support_round_two

let support_round_two_integration_registry_pin =
  support_round_two_gross_mapped = 516
  && support_round_two_net_registered = 512
  && registered_total_after_support_round_two = 3_117
  && residual_after_support_round_two = 4_290

(* ---- tui support round 3 line C: history-cell main
   render (protocol line supporting tui, 2026-12-27) ----
   Census chunk = history_cell/tests.rs first 87 of 123
   (notices through ran-cell stderr; remaining 36
   user/plan/reasoning/agent-markdown tests stay
   residual), classified in
   codex_unit_test_history_cell_main_render_census: pure
   semantic 24, mock IO 5, snapshot golden 58, platform
   blocked 0.  Checked by name against all prior censuses
   and verdicts: none mapped before (exec_cell claimed
   round 2 D, history aux round 1 D), gross = net 87.
   Dual caliber: A+B semantic pins 29 and D snapshot 58
   reported separately, never mixed; golden frozen.
   Executable pins: 87 in
   codex_unit_test_history_cell_main_render_checks,
   fail-open first: external sandbox never yolo, first
   session event header only, disabled tooltips hidden,
   raw unprefixed/unstyled, failure details retained.
   Registered executable 3,117 -> 3,204 (mapped 87,
   blocked 0), residual 4,290 -> 4,203; no cross-track
   sums.  True differences fixed in reused
   codex_history_cell_variants (assertions not weakened):
   interaction header/wait wording and full stdin
   retention, /ps header/empty wording and 16-process
   cap (was 5), web-search empty detail drops the for
   tail, update cell drops daemon lines for release
   notes, safety block body is the biological-research
   text (was cyber/Daybreak), session header format.
   New production state
   codex_history_cell_main_render_state.  Registered
   unwired gap: live paint path does not yet delegate
   to the new state module.  ococ overlap registered
   only. *)

let history_cell_main_render_clusters =
  [ { upstream_file = "src/history_cell/tests.rs (first 87)";
      upstream_tests = 87; verdict = Consistent;
      occx_check = "unit history cell main render";
      note = "raw unprefixed; external never yolo" } ]

let history_cell_main_render_mapped_tests =
  List.fold_left (fun acc c -> acc + c.upstream_tests) 0
    history_cell_main_render_clusters

let history_cell_main_render_blocked_tests = 0

let registered_total_after_history_cell_main_render =
  registered_total_after_support_round_two
  + history_cell_main_render_mapped_tests
  - history_cell_main_render_blocked_tests

let residual_after_history_cell_main_render =
  upstream_denominator
  - registered_total_after_history_cell_main_render

let history_cell_main_render_registry_pin =
  history_cell_main_render_mapped_tests = 87
  && List.length history_cell_main_render_clusters = 1
  && history_cell_main_render_blocked_tests = 0
  && registered_total_after_history_cell_main_render = 3_204
  && residual_after_history_cell_main_render = 4_203

(* ---- tui support round 3 line D: app thread/session/
   routing (tools line supporting tui, 2026-12-27) ----
   event targets 7 + app-server requests 10 + background
   requests 9 + loaded threads 1 + pending interactive
   replay 13 + session lifecycle 3 + side 4 + thread event
   buffer 1 + thread events 13 + thread goal actions 6 +
   thread routing 3 + thread session state 4 + thread
   usage 3 + resume shutdown 2 + saved chat loading 6 =
   85, classified in
   codex_unit_test_app_thread_session_routing_census:
   pure semantic 63, mock IO 18 (app/server/channel
   harness mocked), snapshot golden 4, platform blocked 0
   (cfg(windows) cwd arms simulated as data on Linux).
   Checked by name against every prior census and this
   file: none was census-registered before, gross = net
   new 85.  Dual caliber: A+B semantic pins 81 and D
   snapshot entries 4 reported separately, never mixed;
   snapshot golden format stays frozen, state/wording
   pinned.  Executable pins: 85 in
   codex_unit_test_app_thread_session_routing_checks,
   fail-open first: approvals resolve only on their own
   thread, unlocalizable permissions rejected, resolved
   prompts never replay, oversized/irrelevant deltas
   never evict approvals, private voice reasoning never
   surfaces, stale closes never exit.  Registered
   executable 3,117 -> 3,202 (mapped 85, blocked 0),
   residual 4,290 -> 4,205; no cross-track sums.  New
   production state machine
   codex_app_thread_session_routing_state; registered
   unwired gap: live app loop does not yet call it.
   ococ overlap registered only. *)

let app_thread_session_routing_clusters =
  [ { upstream_file = "src/app/app_server_event_targets.rs";
      upstream_tests = 7; verdict = Consistent;
      occx_check = "unit app thread session routing";
      note = "warning global; mcp app-scoped" };
    { upstream_file = "src/app/app_server_requests.rs";
      upstream_tests = 10; verdict = Consistent;
      occx_check = "unit app thread session routing";
      note = "own-thread only; unlocalizable rejected" };
    { upstream_file = "src/app/background_requests.rs";
      upstream_tests = 9; verdict = Consistent;
      occx_check = "unit app thread session routing";
      note = "server auth snapshot; closed omitted" };
    { upstream_file = "src/app/loaded_threads.rs";
      upstream_tests = 1; verdict = Consistent;
      occx_check = "unit app thread session routing";
      note = "subagent tree; unrelated excluded" };
    { upstream_file = "src/app/pending_interactive_replay.rs";
      upstream_tests = 13; verdict = Consistent;
      occx_check = "unit app thread session routing";
      note = "resolved never replays" };
    { upstream_file = "src/app/session_lifecycle.rs + side.rs";
      upstream_tests = 7; verdict = Consistent;
      occx_check = "unit app thread session routing";
      note = "transient live; side reference-only" };
    { upstream_file = "src/app/thread_event_buffer_tests.rs";
      upstream_tests = 1; verdict = Consistent;
      occx_check = "unit app thread session routing";
      note = "adjacent coalesce; budgets bounded" };
    { upstream_file = "src/app/thread_events.rs";
      upstream_tests = 13; verdict = Consistent;
      occx_check = "unit app thread session routing";
      note = "rebase preserves; voice private dropped" };
    { upstream_file = "src/app/thread_goal_actions.rs";
      upstream_tests = 6; verdict = Consistent;
      occx_check = "unit app thread session routing";
      note = "ephemeral wording; replace confirm" };
    { upstream_file = "src/app/thread_routing.rs";
      upstream_tests = 3; verdict = Consistent;
      occx_check = "unit app thread session routing";
      note = "active profile; preserve; legacy" };
    { upstream_file = "src/app/thread_session_state.rs";
      upstream_tests = 4; verdict = Consistent;
      occx_check = "unit app thread session routing";
      note = "active only; side untouched" };
    { upstream_file = "src/app/tests/thread_usage.rs";
      upstream_tests = 3; verdict = Consistent;
      occx_check = "unit app thread session routing";
      note = "backend auth; open modal only" };
    { upstream_file = "src/app/tests/resume_shutdown_tests.rs";
      upstream_tests = 2; verdict = Consistent;
      occx_check = "unit app thread session routing";
      note = "stale close never exits" };
    { upstream_file = "src/app/tests/saved_chat_loading_tests.rs";
      upstream_tests = 6; verdict = Consistent;
      occx_check = "unit app thread session routing";
      note = "docked replay; supersession revokes" } ]

let app_thread_session_routing_mapped_tests =
  List.fold_left (fun acc c -> acc + c.upstream_tests) 0
    app_thread_session_routing_clusters

let app_thread_session_routing_blocked_tests = 0

let registered_total_after_app_thread_session_routing =
  registered_total_after_support_round_two
  + app_thread_session_routing_mapped_tests
  - app_thread_session_routing_blocked_tests

let residual_after_app_thread_session_routing =
  upstream_denominator
  - registered_total_after_app_thread_session_routing

let app_thread_session_routing_registry_pin =
  app_thread_session_routing_mapped_tests = 85
  && List.length app_thread_session_routing_clusters = 14
  && app_thread_session_routing_blocked_tests = 0
  && registered_total_after_app_thread_session_routing = 3_202
  && residual_after_app_thread_session_routing = 4_205

(* ---- tui support round three B: bottom_pane popup/
   preview/status small views (cli line supporting tui,
   2026-12-27) ---- The assigned list/selection/popup
   cluster was already claimed in support round one B
   (list_picker_selection 102), so this is the adjacent
   unclaimed cluster: pending_input_preview 13 +
   async_questions/state_tests 25 + mentions_v2/render 6 +
   file_search_popup 2 + actionable_banner_tests 6 +
   status_line_style 9 + status_line_tests 6 +
   effort_status_line_tests 8 + footer 4 +
   unified_exec_footer 3 + voice_strip_tests 4 = 86 gross,
   checked name by name against every prior census, checks
   module and this file (names only in the bottom_pane
   census/tail classification), net new 86, blocked 0.
   Dual caliber, never mixed: A+B semantic pins 45
   (A 39 + B 6) versus D snapshot entries 41 (golden format
   frozen, state/wording pinned).  Executable pins: 86 in
   codex_unit_test_bottom_pane_popup_preview_status_checks
   over new production state
   codex_bottom_pane_popup_preview_status_state, fail-open
   first: unpainted/clipped/task-hidden banner actions and
   clipped/unread question choices never submit, stale
   file-search results never replace the query, handled
   questions never reopen, whitespace paste queues nothing,
   hyperlink destinations stay complete while text clips.
   Registered executable 3,117 -> 3,203 (mapped 86,
   blocked 0), residual 4,290 -> 4,204; no cross-track
   sums.  No true difference found in reused production
   code (no prior executable surface for these decisions;
   assertions not weakened).  Registered unwired gap: the
   live bottom pane does not yet delegate painting to the
   new state module.  ococ overlap registered only. *)

let bottom_pane_popup_preview_status_clusters =
  [ { upstream_file = "src/bottom_pane/pending_input_preview.rs";
      upstream_tests = 13; verdict = Consistent;
      occx_check = "unit bottom pane popup preview status";
      note = "steers above queued; url dest complete" };
    { upstream_file = "src/bottom_pane/async_questions/state_tests.rs";
      upstream_tests = 25; verdict = Consistent;
      occx_check = "unit bottom pane popup preview status";
      note = "clipped/unread never submits; no reopen" };
    { upstream_file = "src/bottom_pane/mentions_v2/render_tests.rs";
      upstream_tests = 6; verdict = Consistent;
      occx_check = "unit bottom pane popup preview status";
      note = "selection window; parent path room" };
    { upstream_file = "src/bottom_pane/file_search_popup.rs";
      upstream_tests = 2; verdict = Consistent;
      occx_check = "unit bottom pane popup preview status";
      note = "first page only; stale ignored" };
    { upstream_file = "src/bottom_pane/tests/actionable_banner_tests.rs";
      upstream_tests = 6; verdict = Consistent;
      occx_check = "unit bottom pane popup preview status";
      note = "hidden/clipped keys stay composer" };
    { upstream_file = "src/bottom_pane/status_line_style.rs";
      upstream_tests = 9; verdict = Consistent;
      occx_check = "unit bottom pane popup preview status";
      note = "accent fallback; soften; limited depth" };
    { upstream_file = "src/bottom_pane/status_line_tests.rs";
      upstream_tests = 6; verdict = Consistent;
      occx_check = "unit bottom pane popup preview status";
      note = "link cells clip; reflow; geometry cache" };
    { upstream_file = "src/bottom_pane/effort_status_line_tests.rs";
      upstream_tests = 8; verdict = Consistent;
      occx_check = "unit bottom pane popup preview status";
      note = "outgoing/label/refreshed order" };
    { upstream_file = "src/bottom_pane/footer.rs";
      upstream_tests = 4; verdict = Consistent;
      occx_check = "unit bottom pane popup preview status";
      note = "voice red; mode indicator kept" };
    { upstream_file = "src/bottom_pane/unified_exec_footer.rs";
      upstream_tests = 3; verdict = Consistent;
      occx_check = "unit bottom pane popup preview status";
      note = "summary grammar; empty height zero" };
    { upstream_file = "src/bottom_pane/voice_strip_tests.rs";
      upstream_tests = 4; verdict = Consistent;
      occx_check = "unit bottom pane popup preview status";
      note = "capture indicators; waveform order" } ]

let bottom_pane_popup_preview_status_mapped_tests =
  List.fold_left (fun acc c -> acc + c.upstream_tests) 0
    bottom_pane_popup_preview_status_clusters

let bottom_pane_popup_preview_status_blocked_tests = 0

let registered_total_after_bottom_pane_popup_preview_status =
  registered_total_after_support_round_two
  + bottom_pane_popup_preview_status_mapped_tests
  - bottom_pane_popup_preview_status_blocked_tests

let residual_after_bottom_pane_popup_preview_status =
  upstream_denominator
  - registered_total_after_bottom_pane_popup_preview_status

let bottom_pane_popup_preview_status_registry_pin =
  bottom_pane_popup_preview_status_mapped_tests = 86
  && List.length bottom_pane_popup_preview_status_clusters = 11
  && bottom_pane_popup_preview_status_blocked_tests = 0
  && registered_total_after_bottom_pane_popup_preview_status = 3_203
  && residual_after_bottom_pane_popup_preview_status = 4_204

(* ---- tui support round 3 F-line (2026-12-27):
   top-level keymap.rs cluster = 83 gross, 0 blocked,
   net new 83 (onboarding and keymap_setup/chords
   already claimed; every name checked against prior
   censuses/verdicts, 0 already mapped).  Dual
   caliber: A+B semantic 83 (A 76 + B 7 config/session
   harness) versus D snapshot 0, never mixed;
   cfg(windows) sub-arms skip-counted, cfg(unix)
   suspend arms run on Linux.  Standalone figure from
   the round-2 integrated base 3,117: registered
   3,200, residual 4,207; parallel round-3 lines must
   not sum standalone figures.  Fail-open first:
   ambiguous keys error naming both actions, printable
   permission keys and Vim count digits reserved,
   fixed interrupt/paste/backtrack keys unshadowable.
   True differences fixed in codex_keymap defaults:
   chat.skip_question was unbound (upstream ctrl-]),
   vim_normal.toggle_case and the vim_search context
   were missing entirely. *)

let keymap_config_resolution_clusters =
  [ { upstream_file = "src/keymap.rs";
      upstream_tests = 83; verdict = Consistent;
      occx_check = "unit keymap config resolution";
      note =
        "shadowing errors name both actions; legacy \
         bindings prune new defaults, explicit new \
         bindings conflict; reserved keys fail closed" } ]

let keymap_config_resolution_mapped_tests =
  List.fold_left (fun acc c -> acc + c.upstream_tests) 0
    keymap_config_resolution_clusters

let keymap_config_resolution_blocked_tests = 0

let registered_total_after_keymap_config_resolution =
  registered_total_after_support_round_two
  + keymap_config_resolution_mapped_tests
  - keymap_config_resolution_blocked_tests

let residual_after_keymap_config_resolution =
  upstream_denominator
  - registered_total_after_keymap_config_resolution

let keymap_config_resolution_registry_pin =
  keymap_config_resolution_mapped_tests = 83
  && List.length keymap_config_resolution_clusters = 1
  && keymap_config_resolution_blocked_tests = 0
  && registered_total_after_keymap_config_resolution = 3_200
  && residual_after_keymap_config_resolution = 4_207

(* ---- tui support round 3 E-line: widgets/markdown/
   text (2026-12-27) ----
   Census chunk = markdown 18 + markdown_stream 24 +
   status_indicator_widget 12 + effects 2 + timer 2 +
   transcript text 23 + text_tabs 5 = 86 gross,
   classified in
   codex_unit_test_widgets_markdown_text_census:
   pure semantic 63, mock IO 9, snapshot golden 14,
   platform blocked 0.  Checked by name against every
   prior census, verdicts and COVERAGE: none of the
   86 was registered before.  Dual caliber: A+B
   semantic pins 72 and D snapshot entries 14
   reported separately, never mixed; golden format
   frozen, state/wording pinned.  Census alone does
   not reduce the residual.  Executable pins: 86 in
   codex_unit_test_widgets_markdown_text_checks,
   fail-open first: directive-only quotes yield no
   copy target, non-markdown/non-table fences never
   unwrap, incomplete stream lines never commit, file
   targets interactive only in the workspace, bidi
   paint never reorders shell boundaries, padding and
   gutters are not source text, partial fragments
   never copy unseen source.  Registered executable
   3,117 -> 3,203 (gross 86, blocked 0, net new 86),
   residual 4,290 -> 4,204; no cross-track sums.
   New production state machine
   codex_widgets_markdown_text_state, reusing the
   markdown fence surface.  Pin-freeze failures
   root-fixed in production, assertions not weakened:
   table column pitch, ordered renumbering per indent
   level, trailing blank suppression, forced details
   ellipsis, visible-plaintext trailing space, link
   hit on a grapheme crossing the link boundary.
   Registered unwired gap: the new decision surfaces
   are not yet called from the live TUI paint path.
   ococ overlap registered only. *)

let widgets_markdown_text_clusters =
  [ { upstream_file = "src/markdown.rs";
      upstream_tests = 18; verdict = Consistent;
      occx_check = "unit widgets markdown text";
      note = "copy targets; fence unwrap fail closed" };
    { upstream_file = "src/markdown_stream.rs";
      upstream_tests = 24; verdict = Consistent;
      occx_check = "unit widgets markdown text";
      note = "newline-gated commit; streamed equals full" };
    { upstream_file = "src/status_indicator_widget.rs + effects/timer";
      upstream_tests = 16; verdict = Consistent;
      occx_check = "unit widgets markdown text";
      note = "timer/shimmer/hook reflow; details ellipsis" };
    { upstream_file = "src/transcript_view/text_tests.rs + text_tabs_tests.rs";
      upstream_tests = 28; verdict = Consistent;
      occx_check = "unit widgets markdown text";
      note = "source-backed copy; tabs; rtl boundaries" } ]

let widgets_markdown_text_mapped_tests =
  List.fold_left (fun acc c -> acc + c.upstream_tests) 0
    widgets_markdown_text_clusters

let widgets_markdown_text_blocked_tests = 0

let registered_total_after_widgets_markdown_text =
  registered_total_after_support_round_two
  + widgets_markdown_text_mapped_tests
  - widgets_markdown_text_blocked_tests

let residual_after_widgets_markdown_text =
  upstream_denominator
  - registered_total_after_widgets_markdown_text

let widgets_markdown_text_registry_pin =
  widgets_markdown_text_mapped_tests = 86
  && List.length widgets_markdown_text_clusters = 4
  && widgets_markdown_text_blocked_tests = 0
  && registered_total_after_widgets_markdown_text = 3_203
  && residual_after_widgets_markdown_text = 4_204
(* ---- tui support round 3 line A (2026-12-27, config
   line supporting tui): chatwidget turn/session
   main-path segment of status_and_layout.rs
   (lines 2829-6058) = 87 gross, 0 blocked, net new 87.
   Dual caliber: A+B semantic 61 (A 29 + B 32) versus
   D snapshot 26, never mixed.  Standalone figure from
   the round-2 integrated base 3,117: registered 3,204,
   residual 4,203; parallel round-3 lines must not sum
   standalone figures. *)

let chatwidget_turn_session_clusters =
  [ { upstream_file =
        "src/chatwidget/tests/status_and_layout.rs (turn/session segment)";
      upstream_tests = 87; verdict = Consistent;
      occx_check = "unit chatwidget turn session";
      note =
        "final answer never ends turn; interrupt pauses          goal once; stale usage/headline rejected;          session clears goal footer" } ]

let chatwidget_turn_session_mapped_tests =
  List.fold_left (fun acc c -> acc + c.upstream_tests) 0
    chatwidget_turn_session_clusters

let chatwidget_turn_session_blocked_tests = 0

let registered_total_after_chatwidget_turn_session =
  registered_total_after_support_round_two
  + chatwidget_turn_session_mapped_tests
  - chatwidget_turn_session_blocked_tests

let residual_after_chatwidget_turn_session =
  upstream_denominator
  - registered_total_after_chatwidget_turn_session

let chatwidget_turn_session_registry_pin =
  chatwidget_turn_session_mapped_tests = 87
  && chatwidget_turn_session_blocked_tests = 0
  && registered_total_after_chatwidget_turn_session = 3_204
  && residual_after_chatwidget_turn_session = 4_203

(* ---- tui support round 4 line A (2026-12-27):
   app/tests.rs thread/event/lifecycle segment
   (lines 291-8306) = 85 gross, 0 blocked, net new 85.
   Dual caliber: A+B semantic 71 (A 40 + B 31) versus
   D snapshot 14, never mixed; C 0.  Standalone figure
   from the round-3 integrated base 3,631: registered
   3,716, residual 3,691; parallel round-4 lines must
   not sum standalone figures. *)

let support_round_three_integrated_registered = 3_631

let app_thread_event_lifecycle_clusters =
  [ { upstream_file =
        "src/app/tests.rs (thread/event/lifecycle segment)";
      upstream_tests = 85; verdict = Consistent;
      occx_check = "unit app thread event lifecycle";
      note =
        "resolved/foreign approvals never actionable;          invalid elicitation declined; replay never          submits before catch-up; side guardrails" } ]

let app_thread_event_lifecycle_mapped_tests =
  List.fold_left (fun acc c -> acc + c.upstream_tests) 0
    app_thread_event_lifecycle_clusters

let app_thread_event_lifecycle_blocked_tests = 0

let registered_total_after_app_thread_event_lifecycle =
  support_round_three_integrated_registered
  + app_thread_event_lifecycle_mapped_tests
  - app_thread_event_lifecycle_blocked_tests

let residual_after_app_thread_event_lifecycle =
  upstream_denominator
  - registered_total_after_app_thread_event_lifecycle

let app_thread_event_lifecycle_registry_pin =
  app_thread_event_lifecycle_mapped_tests = 85
  && app_thread_event_lifecycle_blocked_tests = 0
  && registered_total_after_app_thread_event_lifecycle
     = 3_716
  && residual_after_app_thread_event_lifecycle = 3_691
(* ---- tui support round 4 line B (2026-12-27):
   bottom_pane composer/history/search adjacent cluster
   = 86 gross, 0 blocked, net new 86.  The 17 names in
   these files already registered by the bottom_pane
   round are excluded; every remaining name was checked
   against every prior census, this verdicts registry
   and codex_unit_test_bottom_pane_checks.  Dual
   caliber, never mixed: A+B semantic 56 (A 44 + B 12)
   versus D snapshot/render 30 (golden format frozen,
   state/wording pinned).  Standalone figure from the
   round-3 integrated base 3,631: registered 3,717,
   residual 3,690 of 7,407; parallel round-4 lines must
   not sum standalone figures.  Fail-open first:
   restricted modes never dispatch outside their allowed
   set or retarget a highlighted row, blocked
   drafts/attachments preserved, unavailable/no-match
   search never replaces the saved draft, stale copies
   never clear a fresh selection.  True difference found
   and fixed in codex_composer history_search_footer:
   match hints (enter accept / esc cancel), separator
   display query and "  no match" wording were missing
   or wrong.  Registered unwired gap: the live composer
   does not yet delegate agents/history-search/mouse/
   restricted decisions to the new state module; pins
   cover decision surfaces, not PTY frames.  ococ
   overlap registered only. *)

let composer_history_search_clusters =
  [
    {
      upstream_file =
        "src/bottom_pane/chat_composer/agents_navigation_tests.rs";
      upstream_tests = 10;
      verdict = Consistent;
      occx_check = "unit composer history search";
      note = "empty-prompt gate; remaps; read-only keys";
    };
    {
      upstream_file =
        "src/bottom_pane/chat_composer/blockquote_paste_tests.rs + embedded_input_tests.rs + footer_state_tests.rs";
      upstream_tests = 9;
      verdict = Consistent;
      occx_check = "unit composer history search";
      note = "quote continuation; validation; find focus";
    };
    {
      upstream_file =
        "src/bottom_pane/chat_composer/history_search.rs + history_search_paste_tests.rs";
      upstream_tests = 17;
      verdict = True_diff_fixed;
      occx_check = "unit composer history search";
      note = "footer hints/display query/no-match fixed";
    };
    {
      upstream_file =
        "src/bottom_pane/chat_composer/mouse_tests.rs + reconnect_tests.rs";
      upstream_tests = 29;
      verdict = Consistent;
      occx_check = "unit composer history search";
      note = "copy ownership; restricted dispatch fail-closed";
    };
    {
      upstream_file =
        "src/bottom_pane/chat_composer/vim_search_tests.rs + chat_composer_enter_tests.rs";
      upstream_tests = 7;
      verdict = Consistent;
      occx_check = "unit composer history search";
      note = "vim query preserves draft; enter expires burst";
    };
    {
      upstream_file =
        "src/bottom_pane/chat_composer_history.rs + search_batch_tests.rs";
      upstream_tests = 14;
      verdict = Consistent;
      occx_check = "unit composer history search";
      note = "recall/batch upstream bodies run directly";
    };
  ]

let composer_history_search_mapped_tests =
  List.fold_left (fun acc c -> acc + c.upstream_tests) 0
    composer_history_search_clusters

let composer_history_search_blocked_tests = 0

let registered_total_after_composer_history_search =
  3_631 + composer_history_search_mapped_tests
  - composer_history_search_blocked_tests

let residual_after_composer_history_search =
  upstream_denominator
  - registered_total_after_composer_history_search

let composer_history_search_registry_pin =
  composer_history_search_mapped_tests = 86
  && List.length composer_history_search_clusters = 6
  && composer_history_search_blocked_tests = 0
  && registered_total_after_composer_history_search = 3_717
  && residual_after_composer_history_search = 3_690
(* ---- tui support round 4 line C (2026-12-27):
   chatwidget adjacent unclaimed status/rate-limit/hook
   segments of status_and_layout.rs (lines 17-2759 plus
   6098-6704) = 85 gross, 0 blocked, net new 85, checked
   by name against every prior census and verdicts.
   Dual caliber: A+B semantic 60 (A 39 + B 21) versus
   D snapshot 25, never mixed.  Standalone from the
   round-3 integrated base 3,631: registered 3,716,
   residual 3,776 -> 3,691 of 7,407; parallel round-4
   lines must not sum standalone figures. *)

let registered_total_after_support_round_three = 3_631

let chatwidget_status_rate_hook_clusters =
  [ { upstream_file =
        "src/chatwidget/tests/status_and_layout.rs (status/rate/hook segments)";
      upstream_tests = 85; verdict = Consistent;
      occx_check = "unit chatwidget status rate hook";
      note =
        "stale git/credit state rejected; workspace hard stop preserved; missing reached-type never prompts; blocked hook feedback retained" } ]

let chatwidget_status_rate_hook_mapped_tests =
  List.fold_left (fun acc c -> acc + c.upstream_tests) 0
    chatwidget_status_rate_hook_clusters

let chatwidget_status_rate_hook_blocked_tests = 0

let registered_total_after_chatwidget_status_rate_hook =
  registered_total_after_support_round_three
  + chatwidget_status_rate_hook_mapped_tests
  - chatwidget_status_rate_hook_blocked_tests

let residual_after_chatwidget_status_rate_hook =
  upstream_denominator
  - registered_total_after_chatwidget_status_rate_hook

let chatwidget_status_rate_hook_registry_pin =
  chatwidget_status_rate_hook_mapped_tests = 85
  && chatwidget_status_rate_hook_blocked_tests = 0
  && registered_total_after_chatwidget_status_rate_hook
     = 3_716
  && residual_after_chatwidget_status_rate_hook = 3_691
(* ---- tui support round 4 line D: history/transcript
   adjacent (2026-12-27) ----
   History-cell tail 36 + transcript image 2 +
   thread-transcript computer/tools 8 + transcript-view
   follow/footer/layout/prompt-header/turn-details/
   right-click 39 = 85 gross, all net new (checked by
   name against every census and the verdicts registry;
   main render and diff/exec/git-diff render avoided),
   blocked 0.  Dual caliber, never mixed: A+B semantic
   82 (A 68 + B 14) versus D snapshot 3, golden frozen.
   Standalone from the round-3 integrated base 3,631:
   registered 3,716, residual 3,691 of 7,407; parallel
   round-4 lines must not sum standalone figures.
   Fail-open first: visible boundaries block computer
   joins, failed tools stay failed, unconfirmed copies
   keep selection, foreign images never load.  New
   production state codex_history_transcript_adjacent_state.
   Registered unwired gap: live paint/view loops do not
   yet delegate to the new state module.  ococ overlap
   registered only. *)

let history_transcript_adjacent_clusters =
  [ { upstream_file = "src/history_cell/tests.rs (tail 36)";
      upstream_tests = 36; verdict = Consistent;
      occx_check = "unit history transcript adjacent";
      note = "reasoning transcript-only; urls gutter-wrapped" };
    { upstream_file = "src/transcript_image_tests.rs";
      upstream_tests = 2; verdict = Consistent;
      occx_check = "unit history transcript adjacent";
      note = "pad scale; sixel budget" };
    { upstream_file = "src/thread_transcript computer/tools";
      upstream_tests = 8; verdict = Consistent;
      occx_check = "unit history transcript adjacent";
      note = "visible boundary blocks join; failed stays failed" };
    { upstream_file = "src/transcript_view follow/footer/layout/header";
      upstream_tests = 39; verdict = Consistent;
      occx_check = "unit history transcript adjacent";
      note = "hidden control eats no clicks; copy confirmed only" } ]

let history_transcript_adjacent_mapped_tests =
  List.fold_left (fun acc c -> acc + c.upstream_tests) 0
    history_transcript_adjacent_clusters

let history_transcript_adjacent_blocked_tests = 0

let registered_total_after_history_transcript_adjacent =
  3_631 + history_transcript_adjacent_mapped_tests
  - history_transcript_adjacent_blocked_tests

let residual_after_history_transcript_adjacent =
  upstream_denominator
  - registered_total_after_history_transcript_adjacent

let history_transcript_adjacent_registry_pin =
  history_transcript_adjacent_mapped_tests = 85
  && List.length history_transcript_adjacent_clusters = 4
  && history_transcript_adjacent_blocked_tests = 0
  && registered_total_after_history_transcript_adjacent = 3_716
  && residual_after_history_transcript_adjacent = 3_691

(* ---- tui support round 4 integration (2026-12-27) ----
   Lines A-D integrated on round-3 base 3,631: A 85,
   B 86, C 85, D 85 = 341 gross/net, blocked 0.
   Dual caliber: A+B semantic 269 versus D snapshot
   frozen 72; 269 + 72 = 341.  Lines E and F were
   stopped before any code change by an execution-risk
   check on their worktree checkouts and need explicit
   user approval to continue; not fake-cleared.
   Registered 3,972, residual 3,435 of 7,407. *)

let support_round_four_gross_mapped = 85 + 86 + 85 + 85
let support_round_four_semantic_pins = 71 + 56 + 60 + 82
let support_round_four_snapshot_frozen = 14 + 30 + 25 + 3
let registered_total_after_support_round_four =
  3_631 + support_round_four_gross_mapped
let residual_after_support_round_four =
  upstream_denominator - registered_total_after_support_round_four
let support_round_four_integration_registry_pin =
  support_round_four_gross_mapped = 341
  && support_round_four_semantic_pins = 269
  && support_round_four_snapshot_frozen = 72
  && support_round_four_semantic_pins
     + support_round_four_snapshot_frozen
     = support_round_four_gross_mapped
  && registered_total_after_support_round_four = 3_972
  && residual_after_support_round_four = 3_435

(* ---- tui support round 5 line A (2026-12-27):
   app/tests.rs tail 70 (lines 8349-13385) +
   app/tests/buffered_replay.rs 14 +
   app/tests/new_session_tests.rs first unclaimed 1
   = 85 gross, 0 blocked, net new 85, checked by name
   against every prior census and this registry.
   Dual caliber: A+B semantic 66 (A 25 + B 41) versus
   D snapshot 19, never mixed; C 0.  Standalone from
   the round-4 integrated base 3,972: registered
   4,057, residual 3,435 -> 3,350 of 7,407; parallel
   round-5 lines must not sum standalone figures.
   Fail-open first: child notifications never render in
   primary, failed side close keeps local state,
   abandoned-side approvals never actionable, private
   voice reasoning suppressed after marker eviction,
   local feedback never uploads, server-only cwd never
   enters local config, cyber falls back to user
   reviewer, evicted misalignment turn start blocks.
   New production state codex_app_tail_replay_state.
   Registered unwired gap: live app loop does not yet
   delegate to the new state module.  ococ overlap
   registered only. *)

let app_tail_replay_clusters =
  [ { upstream_file = "src/app/tests.rs (tail segment)";
      upstream_tests = 70; verdict = Consistent;
      occx_check = "unit app tail replay";
      note =
        "side discard fail-closed; cyber user fallback; \
         remote cwd rejected; clear preserves session" };
    { upstream_file = "src/app/tests/buffered_replay.rs";
      upstream_tests = 14; verdict = Consistent;
      occx_check = "unit app tail replay";
      note =
        "private voice reasoning suppressed; misalignment \
         eviction blocks; foreground order preserved" };
    { upstream_file = "src/app/tests/new_session_tests.rs";
      upstream_tests = 1; verdict = Consistent;
      occx_check = "unit app tail replay";
      note = "missing versus unreadable rollout distinguished" } ]

let app_tail_replay_mapped_tests =
  List.fold_left (fun acc c -> acc + c.upstream_tests) 0
    app_tail_replay_clusters

let app_tail_replay_blocked_tests = 0

let registered_total_after_app_tail_replay =
  registered_total_after_support_round_four
  + app_tail_replay_mapped_tests
  - app_tail_replay_blocked_tests

let residual_after_app_tail_replay =
  upstream_denominator - registered_total_after_app_tail_replay

let app_tail_replay_registry_pin =
  app_tail_replay_mapped_tests = 85
  && List.length app_tail_replay_clusters = 3
  && app_tail_replay_blocked_tests = 0
  && registered_total_after_app_tail_replay = 4_057
  && residual_after_app_tail_replay = 3_350
(* ---- tui support round 5 line B (2026-12-27) ----
   Bottom_pane vim/register/wrapping adjacent
   unclaimed cluster: textarea/vim_commands 47 +
   chat_composer/vim_register 22 + textarea/wrapping
   18 = 87 gross, all net new (checked by name
   against every prior registered census, the
   verdicts registry and unit-test check pin names;
   E/F widgets/keymap clusters avoided), blocked 0
   whole tests (one cfg(windows) AltGr sub-arm
   skip-counted).  Lion four-way: A pure semantic
   66, B mock IO 1, D snapshot/render 20, C platform
   0.  Dual caliber, never mixed: A+B semantic 67
   versus D snapshot frozen 20; 67 + 20 = 87.
   Standalone from the round-4 integrated base
   3,972: registered 4,059, residual 3,435 -> 3,348
   of 7,407; parallel round-5 lines must not sum
   standalone figures.  Fail-open first: counted dot
   never bypasses rich-register reconciliation,
   empty captures never replace a live register,
   empty yanks never replay a later register,
   selection yank is never recorded, register debug
   is redacted, find/search never split graphemes
   or elements.  New production state
   codex_bottom_pane_vim_wrap_state (register and
   wrapping split into sibling modules).
   Registered unwired gap: live composer/textarea
   loops do not yet delegate to the new state
   machine.  ococ overlap registered only. *)

let bottom_pane_vim_wrap_clusters =
  [ { upstream_file =
        "src/bottom_pane/textarea/vim_commands_tests.rs";
      upstream_tests = 47; verdict = Consistent;
      occx_check = "unit bottom pane vim wrap";
      note = "counted operators; semantic dot; linewise final-empty register" };
    { upstream_file =
        "src/bottom_pane/chat_composer/vim_register_tests.rs";
      upstream_tests = 22; verdict = Consistent;
      occx_check = "unit bottom pane vim wrap";
      note = "rich register fresh identities; reconciliation; handoff live-only" };
    { upstream_file =
        "src/bottom_pane/textarea/wrapping_tests.rs";
      upstream_tests = 18; verdict = Consistent;
      occx_check = "unit bottom pane vim wrap";
      note = "hanging spaces; textwrap boundaries; ambiguous width" } ]

let bottom_pane_vim_wrap_mapped_tests =
  List.fold_left (fun acc c -> acc + c.upstream_tests) 0
    bottom_pane_vim_wrap_clusters

let bottom_pane_vim_wrap_blocked_tests = 0

let registered_total_after_bottom_pane_vim_wrap =
  3_972 + bottom_pane_vim_wrap_mapped_tests
  - bottom_pane_vim_wrap_blocked_tests

let residual_after_bottom_pane_vim_wrap =
  upstream_denominator
  - registered_total_after_bottom_pane_vim_wrap

let bottom_pane_vim_wrap_registry_pin =
  bottom_pane_vim_wrap_mapped_tests = 87
  && List.length bottom_pane_vim_wrap_clusters = 3
  && bottom_pane_vim_wrap_blocked_tests = 0
  && registered_total_after_bottom_pane_vim_wrap = 4_059
  && residual_after_bottom_pane_vim_wrap = 3_348
(* ---- tui support round 5 line C (2026-12-27) ----
   Chatwidget remainder: recording controls 13,
   split-flap 11, reasoning status 9, plugin catalog 9,
   status_and_layout tail 12, realtime settings 5,
   session metrics 5, security setup 5, cloud skill 4,
   misalignment 4, skills mentions 4, bedrock 3,
   clipboard image job 1 = 85 gross, all net new
   (checked by name against every census and this
   registry; statusline F and widgets/markdown E
   avoided), blocked 0.  Dual caliber, never mixed:
   A+B semantic 62 (A 32 + B 30) versus D snapshot 23,
   golden frozen.  Standalone from the round-4
   integrated base 3,972: registered 4,057, residual
   3,350 of 7,407; parallel round-5 lines must not sum
   standalone figures.  Fail-open first: ambiguous
   devices never persist, stale image completions
   discarded, misalignment blocks all but voice stop,
   invalid findings withdraw authorization.  New
   production state codex_chatwidget_remainder_state.
   Registered unwired gap: live chatwidget loop does
   not yet delegate to the new state module.  ococ
   overlap registered only. *)

let chatwidget_remainder_clusters =
  [ { upstream_file =
        "src/chatwidget/realtime/recording_controls_tests.rs";
      upstream_tests = 13; verdict = Consistent;
      occx_check = "unit chatwidget remainder";
      note = "meter floor 512 full 8192; early redraw rearms" };
    { upstream_file = "src/chatwidget/realtime_split_flap_tests.rs";
      upstream_tests = 11; verdict = Consistent;
      occx_check = "unit chatwidget remainder";
      note = "retained glyphs; replaced window starts fresh" };
    { upstream_file = "src/chatwidget/tests/reasoning_status_tests.rs";
      upstream_tests = 9; verdict = Consistent;
      occx_check = "unit chatwidget remainder";
      note = "split bold waits; stale items never head" };
    { upstream_file = "src/chatwidget/tests/plugin_catalog_tests.rs";
      upstream_tests = 9; verdict = Consistent;
      occx_check = "unit chatwidget remainder";
      note = "installed remote dedupe; not-installable disabled" };
    { upstream_file = "src/chatwidget/tests/status_and_layout.rs (tail)";
      upstream_tests = 12; verdict = Consistent;
      occx_check = "unit chatwidget remainder";
      note = "pet 9x5 wrap 69/80; stopped hook hides context" };
    { upstream_file = "src/chatwidget/realtime_settings_tests.rs";
      upstream_tests = 5; verdict = Consistent;
      occx_check = "unit chatwidget remainder";
      note = "settings never start audio; ambiguous no persist" };
    { upstream_file =
        "src/chatwidget/realtime/session_metrics_tests.rs";
      upstream_tests = 5; verdict = Consistent;
      occx_check = "unit chatwidget remainder";
      note = "one failure; queued terminal precedes sleep" };
    { upstream_file = "src/chatwidget/tests/security_setup_tests.rs";
      upstream_tests = 5; verdict = Consistent;
      occx_check = "unit chatwidget remainder";
      note = "dismissal keyed by account across widgets" };
    { upstream_file = "src/chatwidget/tests/cloud_skill_tests.rs";
      upstream_tests = 4; verdict = Consistent;
      occx_check = "unit chatwidget remainder";
      note = "origin labels; embedded send blocked" };
    { upstream_file =
        "src/chatwidget/tests/misalignment_policy_tests.rs";
      upstream_tests = 4; verdict = Consistent;
      occx_check = "unit chatwidget remainder";
      note = "blocks all but voice stop; invalid withdraws" };
    { upstream_file = "src/chatwidget/skills.rs";
      upstream_tests = 4; verdict = Consistent;
      occx_check = "unit chatwidget remainder";
      note = "quotes inert; accessible enabled apps only" };
    { upstream_file = "src/chatwidget/tests/bedrock_catalog_tests.rs";
      upstream_tests = 3; verdict = Consistent;
      occx_check = "unit chatwidget remainder";
      note = "astra defaults; ultrafast tier toggle" };
    { upstream_file = "src/chatwidget/clipboard_tests.rs";
      upstream_tests = 1; verdict = Consistent;
      occx_check = "unit chatwidget remainder";
      note = "stale completion discarded; timeout once" } ]

let chatwidget_remainder_mapped_tests =
  List.fold_left (fun acc c -> acc + c.upstream_tests) 0
    chatwidget_remainder_clusters

let chatwidget_remainder_blocked_tests = 0

let registered_total_after_chatwidget_remainder =
  registered_total_after_support_round_four
  + chatwidget_remainder_mapped_tests
  - chatwidget_remainder_blocked_tests

let residual_after_chatwidget_remainder =
  upstream_denominator
  - registered_total_after_chatwidget_remainder

let chatwidget_remainder_registry_pin =
  chatwidget_remainder_mapped_tests = 85
  && List.length chatwidget_remainder_clusters = 13
  && chatwidget_remainder_blocked_tests = 0
  && registered_total_after_chatwidget_remainder = 4_057
  && residual_after_chatwidget_remainder = 3_350
(* ---- tui support round 5 line E: widgets/markdown/
   text-render adjacent (2026-12-27) ----
   Markdown render subclusters 74 (file citations 11,
   followups 6, list spacing 2, local links 5, math
   display 16, math 8, mermaid 9, preferences 4, task
   list 2, web links 11) + markdown copy 5 +
   renderable flex 3 + highlight streaming 4 = 86
   gross, all net new against every prior census and
   this registry on the round-4 integrated base
   (registered 3,972, residual 3,435), blocked 0.
   Dual caliber, never mixed: A+B semantic 52
   (A 30 + B 22) versus D snapshot 34, golden frozen,
   state/wording pinned, never auto-accepted.
   Fail-open first: malformed/nested/escaped/code/HTML
   directives stay literal, sandbox links are documents
   only in the cloud reader, unknown math and
   unsupported mermaid stay source, destinations hide
   only behind a visible label on a supporting direct
   terminal, malformed file ranges reject.  New
   production state
   codex_markdown_text_render_adjacent_state, reusing
   the exact local_links body.  Registered unwired gap:
   live paint loop does not yet delegate to the new
   state module.  ococ overlap registered only. *)

let markdown_text_render_adjacent_clusters =
  [ { upstream_file = "src/markdown_render/*_tests.rs";
      upstream_tests = 74; verdict = Consistent;
      occx_check = "unit markdown text render adjacent";
      note = "directives literal when malformed/nested; sandbox cloud only" };
    { upstream_file = "src/markdown_copy_tests.rs + table";
      upstream_tests = 5; verdict = Consistent;
      occx_check = "unit markdown text render adjacent";
      note = "copy depth bounded 64; cell fragments kept" };
    { upstream_file = "src/render/renderable_tests.rs";
      upstream_tests = 3; verdict = Consistent;
      occx_check = "unit markdown text render adjacent";
      note = "flex redistributes; height cached per width" };
    { upstream_file = "src/render/highlight_streaming_tests.rs";
      upstream_tests = 4; verdict = Consistent;
      occx_check = "unit markdown text render adjacent";
      note = "limits/theme/incomplete line discard state" } ]

let markdown_text_render_adjacent_mapped_tests =
  List.fold_left (fun acc c -> acc + c.upstream_tests) 0
    markdown_text_render_adjacent_clusters

let markdown_text_render_adjacent_blocked_tests = 0

let registered_total_after_markdown_text_render_adjacent =
  3_972 + markdown_text_render_adjacent_mapped_tests
  - markdown_text_render_adjacent_blocked_tests

let residual_after_markdown_text_render_adjacent =
  upstream_denominator
  - registered_total_after_markdown_text_render_adjacent

let markdown_text_render_adjacent_registry_pin =
  markdown_text_render_adjacent_mapped_tests = 86
  && List.length markdown_text_render_adjacent_clusters = 4
  && markdown_text_render_adjacent_blocked_tests = 0
  && registered_total_after_markdown_text_render_adjacent
     = 4_058
  && residual_after_markdown_text_render_adjacent = 3_349
(* ---- tui support round 5 line F (2026-12-27) ----
   Keymap/terminal/theme/statusline cluster on the round-4
   integrated base 3,972: key_hint 14, keymap conflict/
   consent/find/navigation/select/unicode/voice 34,
   keymap_setup capture/menu/picker 11, terminal keyboard
   modes 15, style/theme 6, statusline metrics/settings 5
   = 85 gross/net, blocked 0 whole tests (cfg(windows)
   AltGr arms skip-counted inside two tests).  Dual
   caliber, never mixed: A+B semantic 79 versus D snapshot
   frozen 6.  Registered 4,057, residual 3,350 of 7,407.
   New production state
   codex_keymap_terminal_theme_statusline_state; registered
   unwired gap: live TUI loops do not yet delegate to it.
   ococ overlap registered only. *)

let keymap_terminal_theme_statusline_clusters =
  [ { upstream_file = "src/key_hint.rs + key_hint_label_tests.rs";
      upstream_tests = 14; verdict = Consistent;
      occx_check = "unit keymap terminal theme statusline";
      note = "release never presses; C0 ctrl aliases; hint readable" };
    { upstream_file = "src/keymap conflict/consent/find/nav/select/unicode/voice";
      upstream_tests = 34; verdict = Consistent;
      occx_check = "unit keymap terminal theme statusline";
      note = "consent rejects unicode; defaults yield, explicit fails" };
    { upstream_file = "src/keymap_setup capture/menu/picker";
      upstream_tests = 11; verdict = Consistent;
      occx_check = "unit keymap terminal theme statusline";
      note = "cancel/repeat/formatting emit nothing; geometry anchored" };
    { upstream_file = "src/terminal_capabilities/keyboard_modes.rs";
      upstream_tests = 15; verdict = Consistent;
      occx_check = "unit keymap terminal theme statusline";
      note = "unknown tmux/WSL conservative; env overrides detection" };
    { upstream_file = "src/style.rs";
      upstream_tests = 6; verdict = Consistent;
      occx_check = "unit keymap terminal theme statusline";
      note = "attention reset on light; accent by colour depth" };
    { upstream_file = "src/statusline_metrics + app/status_line_settings";
      upstream_tests = 5; verdict = Consistent;
      occx_check = "unit keymap terminal theme statusline";
      note = "custom OTEL suppresses; failed write preserves live" } ]

let keymap_terminal_theme_statusline_mapped_tests =
  List.fold_left (fun acc c -> acc + c.upstream_tests) 0
    keymap_terminal_theme_statusline_clusters

let keymap_terminal_theme_statusline_blocked_tests = 0

let registered_total_after_keymap_terminal_theme_statusline =
  registered_total_after_support_round_four
  + keymap_terminal_theme_statusline_mapped_tests
  - keymap_terminal_theme_statusline_blocked_tests

let residual_after_keymap_terminal_theme_statusline =
  upstream_denominator
  - registered_total_after_keymap_terminal_theme_statusline

let keymap_terminal_theme_statusline_registry_pin =
  keymap_terminal_theme_statusline_mapped_tests = 85
  && List.length keymap_terminal_theme_statusline_clusters = 6
  && keymap_terminal_theme_statusline_blocked_tests = 0
  && registered_total_after_keymap_terminal_theme_statusline = 4_057
  && residual_after_keymap_terminal_theme_statusline = 3_350

(* ---- tui support round 5 integration (2026-12-27):
   A 85 + B 87 + C 85 + E 86 + F 85 = 428 gross/net,
   D/provider lines blocked by execution-risk check,
   not counted, not fake-cleared.  Dual caliber:
   A+B semantic 326 vs D snapshot frozen 102.
   Registered 3,972 -> 4,400, residual 3,435 -> 3,007
   of 7,407. *)
let support_round_five_gross_mapped = 85 + 87 + 85 + 86 + 85
let support_round_five_semantic_pins = 66 + 67 + 62 + 52 + 79
let support_round_five_snapshot_frozen = 19 + 20 + 23 + 34 + 6
let registered_total_after_support_round_five =
  registered_total_after_support_round_four
  + support_round_five_gross_mapped
let residual_after_support_round_five =
  upstream_denominator - registered_total_after_support_round_five
let support_round_five_integration_registry_pin =
  support_round_five_gross_mapped = 428
  && support_round_five_semantic_pins = 326
  && support_round_five_snapshot_frozen = 102
  && support_round_five_semantic_pins
     + support_round_five_snapshot_frozen
     = support_round_five_gross_mapped
  && registered_total_after_support_round_five = 4_400
  && residual_after_support_round_five = 3_007

(* ---- tui support round 6 line E: streaming text
   adjacent (2026-12-27) ----
   Controller 45 + render 17 + chunking 9 + controller
   preview 16 = 87 gross, all net new against every
   prior census and this registry on the round-5
   integrated base (registered 4,400, residual 3,007),
   blocked 0.  Dual caliber, never mixed: A+B semantic
   78 (A 25 + B 53) versus D snapshot 9, golden frozen,
   state/wording pinned, never auto-accepted.
   Standalone: registered 4,487, residual 2,920 of
   7,407; parallel round-6 lines must not sum
   standalone figures.  Fail-open first: uncommitted
   table cells and partial structures stay newline-
   gated, unfinished followup prompts and link
   destinations never expand the preview, pipe prose
   without a delimiter is never held back, emitted
   lines never re-queue on resize, zero batch drains
   nothing, severe backlog bypasses re-entry hold.
   New production state
   codex_streaming_text_adjacent_state, reusing the
   exact chunking policy and table holdback bodies.
   Registered unwired gap: live stream controller does
   not yet delegate to the new state module.  ococ
   overlap registered only. *)

let streaming_text_adjacent_clusters =
  [ { upstream_file = "src/streaming/controller.rs";
      upstream_tests = 45; verdict = Consistent;
      occx_check = "unit streaming text adjacent";
      note = "resize never requeues emitted; table tail gated; pipe prose released" };
    { upstream_file = "src/streaming/render_tests.rs";
      upstream_tests = 17; verdict = Consistent;
      occx_check = "unit streaming text adjacent";
      note = "final block mutable; directives force canonical render" };
    { upstream_file = "src/streaming/chunking.rs";
      upstream_tests = 9; verdict = Consistent;
      occx_check = "unit streaming text adjacent";
      note = "hysteresis holds; severe bypasses reentry hold" };
    { upstream_file = "src/streaming/controller_preview_tests.rs";
      upstream_tests = 16; verdict = Consistent;
      occx_check = "unit streaming text adjacent";
      note = "prompts/destinations hidden until complete; partial gated" } ]

let streaming_text_adjacent_mapped_tests =
  List.fold_left (fun acc c -> acc + c.upstream_tests) 0
    streaming_text_adjacent_clusters

let streaming_text_adjacent_blocked_tests = 0

let registered_total_after_streaming_text_adjacent =
  registered_total_after_support_round_five
  + streaming_text_adjacent_mapped_tests
  - streaming_text_adjacent_blocked_tests

let residual_after_streaming_text_adjacent =
  upstream_denominator
  - registered_total_after_streaming_text_adjacent

let streaming_text_adjacent_registry_pin =
  streaming_text_adjacent_mapped_tests = 87
  && List.length streaming_text_adjacent_clusters = 4
  && streaming_text_adjacent_blocked_tests = 0
  && registered_total_after_streaming_text_adjacent = 4_487
  && residual_after_streaming_text_adjacent = 2_920

(* ---- tui support round 6 line A (2026-12-27):
   App session/catalog cluster on the round-5 integrated
   base (registered 4,400, residual 3,007 of 7,407):
   new_session_tests remaining 38 + realtime_requests
   25 + model_catalog 15 + rate_limits 11 = 89 gross,
   all net new, blocked 0 whole tests (windows voice
   path is a data branch on Linux).  Dual caliber,
   never mixed: A+B semantic 71 (A18 B53) versus D
   snapshot frozen 18.  Standalone registered 4,489,
   residual 2,918; parallel round-6 lines must not sum
   standalone figures.  New production state
   codex_app_session_catalog_state; registered unwired
   gap: live app loop does not yet delegate to it.
   ococ overlap registered only. *)

let app_session_catalog_clusters =
  [ { upstream_file = "src/app/tests/new_session_tests.rs";
      upstream_tests = 38; verdict = Consistent;
      occx_check = "unit app session catalog";
      note = "replacement failure keeps current; quota scoped" };
    { upstream_file = "src/app/tests/realtime_requests.rs";
      upstream_tests = 25; verdict = Consistent;
      occx_check = "unit app session catalog";
      note = "captions/speech once to owner; stale rejected" };
    { upstream_file = "src/app/tests/model_catalog.rs";
      upstream_tests = 15; verdict = Consistent;
      occx_check = "unit app session catalog";
      note = "migration/NUX eligible only; replies expire" };
    { upstream_file = "src/app/tests/rate_limits.rs";
      upstream_tests = 11; verdict = Consistent;
      occx_check = "unit app session catalog";
      note = "stale reads never dismiss hard stop/advisory" } ]

let app_session_catalog_mapped_tests =
  List.fold_left (fun acc c -> acc + c.upstream_tests) 0
    app_session_catalog_clusters

let app_session_catalog_blocked_tests = 0

let registered_total_after_app_session_catalog =
  registered_total_after_support_round_five
  + app_session_catalog_mapped_tests
  - app_session_catalog_blocked_tests

let residual_after_app_session_catalog =
  upstream_denominator
  - registered_total_after_app_session_catalog

let app_session_catalog_registry_pin =
  app_session_catalog_mapped_tests = 89
  && List.length app_session_catalog_clusters = 4
  && app_session_catalog_blocked_tests = 0
  && registered_total_after_app_session_catalog = 4_489
  && residual_after_app_session_catalog = 2_918

(* ---- tui support round 6 line C (2026-12-27) ----
   Chatwidget tail + adjacent unclaimed A/B clusters on
   the round-5 integrated base (registered 4,400,
   residual 3,007 of 7,407): chatwidget small tail 11,
   inline visualization 20, external editor 15,
   turn-end questions 11, temporary structured 7, task
   mentions 6, local settings 8, tool output 8 = 86
   gross, all net new (checked by name against every
   prior census, this registry and COVERAGE.md), 1
   cfg(windows) external-editor test platform blocked,
   never fake-cleared, net 85.  Dual caliber, never
   mixed: A+B semantic 74 (A 30 + B 44) versus D
   snapshot frozen 11, plus C blocked 1.  Pin/live
   dual count: executable pins 85, live-wired 0.
   Standalone registered 4,485, residual 2,922;
   parallel round-6 lines must not sum standalone
   figures.  Fail-open first: parent/non-HTML/oversized
   visualizations fall back, writable/symlinked editor
   homes reject, malformed question batches stay inline
   whole, oversized/failed structured turns error,
   partial URLs invent no destination.  New production
   state codex_chatwidget_tail_adjacent_state;
   registered unwired gap: live TUI loops do not yet
   delegate to it.  ococ overlap registered only. *)

let chatwidget_tail_adjacent_clusters =
  [ { upstream_file = "src/chatwidget small tail";
      upstream_tests = 11; verdict = Consistent;
      occx_check = "unit chatwidget tail adjacent";
      note = "collaboration clears prompt; flex recall only; draft preserved" };
    { upstream_file = "src/inline_visualization_tests.rs";
      upstream_tests = 20; verdict = Consistent;
      occx_check = "unit chatwidget tail adjacent";
      note = "sandbox allow-scripts only; fallback explicit" };
    { upstream_file = "src/external_editor_tests.rs";
      upstream_tests = 15; verdict = Consistent;
      occx_check = "unit chatwidget tail adjacent";
      note = "writable/symlink homes reject; windows blocked" };
    { upstream_file = "src/turn_end_questions_tests.rs";
      upstream_tests = 11; verdict = Consistent;
      occx_check = "unit chatwidget tail adjacent";
      note = "malformed batch inline whole; no inferred recommend" };
    { upstream_file =
        "src/temporary_structured_request_tests.rs";
      upstream_tests = 7; verdict = Consistent;
      occx_check = "unit chatwidget tail adjacent";
      note = "read-only enforced; 8192 byte cap" };
    { upstream_file = "src/task_mentions_tests.rs";
      upstream_tests = 6; verdict = Consistent;
      occx_check = "unit chatwidget tail adjacent";
      note = "title listing only; cloud query stays local" };
    { upstream_file = "src/local_settings_tests.rs";
      upstream_tests = 8; verdict = Consistent;
      occx_check = "unit chatwidget tail adjacent";
      note = "launch screen survives reload; managed consent wins" };
    { upstream_file = "src/tool_output_tests.rs";
      upstream_tests = 8; verdict = Consistent;
      occx_check = "unit chatwidget tail adjacent";
      note = "3 preview rows; partial logical counts hidden" } ]

let chatwidget_tail_adjacent_mapped_tests =
  List.fold_left (fun acc c -> acc + c.upstream_tests) 0
    chatwidget_tail_adjacent_clusters

let chatwidget_tail_adjacent_blocked_tests = 1
let chatwidget_tail_adjacent_semantic_pins = 74
let chatwidget_tail_adjacent_snapshot_frozen = 11
let chatwidget_tail_adjacent_live_wired = 0

let registered_total_after_chatwidget_tail_adjacent =
  registered_total_after_support_round_five
  + chatwidget_tail_adjacent_mapped_tests
  - chatwidget_tail_adjacent_blocked_tests

let residual_after_chatwidget_tail_adjacent =
  upstream_denominator
  - registered_total_after_chatwidget_tail_adjacent

let chatwidget_tail_adjacent_registry_pin =
  chatwidget_tail_adjacent_mapped_tests = 86
  && List.length chatwidget_tail_adjacent_clusters = 8
  && chatwidget_tail_adjacent_blocked_tests = 1
  && chatwidget_tail_adjacent_semantic_pins
     + chatwidget_tail_adjacent_snapshot_frozen
     + chatwidget_tail_adjacent_blocked_tests
     = chatwidget_tail_adjacent_mapped_tests
  && chatwidget_tail_adjacent_live_wired = 0
  && registered_total_after_chatwidget_tail_adjacent = 4_485
  && residual_after_chatwidget_tail_adjacent = 2_922

(* ---- tui support round 6 line F terminal/event/frame
   (2026-12-27): 87 gross, all net new on the round-5
   integrated base (registered 4,400, residual 3,007).
   Dual caliber: A42 + B41 = 83 semantic pins versus D4
   snapshot frozen, C0.  Standalone: registered 4,487,
   residual 2,920 of 7,407; parallel round-6 lines must
   not sum standalone figures. *)
let terminal_event_frame_gross_mapped = 87
let terminal_event_frame_semantic_pins = 42 + 41
let terminal_event_frame_snapshot_frozen = 4
let terminal_event_frame_blocked_tests = 0
let registered_total_after_terminal_event_frame =
  registered_total_after_support_round_five
  + terminal_event_frame_gross_mapped
let residual_after_terminal_event_frame =
  upstream_denominator - registered_total_after_terminal_event_frame
let terminal_event_frame_registry_pin =
  terminal_event_frame_gross_mapped = 87
  && terminal_event_frame_semantic_pins = 83
  && terminal_event_frame_snapshot_frozen = 4
  && terminal_event_frame_semantic_pins
     + terminal_event_frame_snapshot_frozen
     = terminal_event_frame_gross_mapped
  && terminal_event_frame_blocked_tests = 0
  && registered_total_after_terminal_event_frame = 4_487
  && residual_after_terminal_event_frame = 2_920
(* ---- tui support round 6 line B (2026-12-27) ----
   Transcript-view input/selection/copy cluster on the
   round-5 integrated base 4,400: input 24, selection
   16, copy_mode 21, follow_control 10, copy_on_select
   4, right_click_copy 2, mutations 12 = 89 gross/net,
   blocked 0.  Dual caliber, never mixed: A+B semantic
   61 (A 53 + B 8) versus D snapshot frozen 28.
   Pin/live dual count: 89 pins, live delegation 0
   (registered unwired gap).  Registered 4,489,
   residual 2,918 of 7,407 standalone; parallel
   round-6 lines must not sum standalone figures.
   Fail-open first: dragged/scrolled/selection-mouse
   gestures never open links, unconfirmed/changed
   copies never clear selections, empty selections
   never copy, hidden follow control never consumes
   clicks, installers/archives never become terminal
   file links, regrouping/hydration never fabricate
   unseen activity.  New production state
   codex_transcript_input_selection_copy_state.
   ococ overlap registered only. *)

let transcript_input_selection_copy_clusters =
  [ { upstream_file = "src/transcript_view/input_tests.rs";
      upstream_tests = 24; verdict = Consistent;
      occx_check = "unit transcript input selection copy";
      note = "fractional scroll; drag/scroll never opens link" };
    { upstream_file = "src/transcript_view/selection_tests.rs";
      upstream_tests = 16; verdict = Consistent;
      occx_check = "unit transcript input selection copy";
      note = "confirmed-only clear; grapheme keyboard; RTL logical" };
    { upstream_file = "src/transcript_view/copy_mode_tests.rs";
      upstream_tests = 21; verdict = Consistent;
      occx_check = "unit transcript input selection copy";
      note = "source payload verbatim; guard released all exits" };
    { upstream_file = "src/transcript_view/follow_control_tests.rs";
      upstream_tests = 10; verdict = Consistent;
      occx_check = "unit transcript input selection copy";
      note = "tail-visible hides control; deliberate pause kept" };
    { upstream_file = "src/transcript_view/copy_on_select_tests.rs";
      upstream_tests = 4; verdict = Consistent;
      occx_check = "unit transcript input selection copy";
      note = "release+confirmed; primary not published" };
    { upstream_file = "src/transcript_view/right_click_copy_tests.rs";
      upstream_tests = 2; verdict = Consistent;
      occx_check = "unit transcript input selection copy";
      note = "nonempty+inside required; retained until confirmed" };
    { upstream_file = "src/transcript_view/mutations_tests.rs";
      upstream_tests = 12; verdict = Consistent;
      occx_check = "unit transcript input selection copy";
      note = "hold only inside replaced group; no fake activity" } ]

let transcript_input_selection_copy_mapped_tests =
  List.fold_left (fun acc c -> acc + c.upstream_tests) 0
    transcript_input_selection_copy_clusters

let transcript_input_selection_copy_blocked_tests = 0

let registered_total_after_transcript_input_selection_copy =
  registered_total_after_support_round_five
  + transcript_input_selection_copy_mapped_tests
  - transcript_input_selection_copy_blocked_tests

let residual_after_transcript_input_selection_copy =
  upstream_denominator
  - registered_total_after_transcript_input_selection_copy

let transcript_input_selection_copy_registry_pin =
  transcript_input_selection_copy_mapped_tests = 89
  && List.length transcript_input_selection_copy_clusters = 7
  && transcript_input_selection_copy_blocked_tests = 0
  && registered_total_after_transcript_input_selection_copy
     = 4_489
  && residual_after_transcript_input_selection_copy = 2_918
(* ---- tui support round 6 line D (2026-12-27):
   app/history owned-transcript cluster on the round-5
   integrated base (registered 4,400, residual 3,007 of
   7,407): owned_transcript 37 + owned_input 15 +
   owned_browsing 8 + history_pagination 8 +
   history_completion 3 + native_history 3 +
   history_ui 4 + history_hydration 4 + follow 1 +
   transcript_selection 2 = 85 gross, all net new,
   blocked 0.  Lion four-way: A pure semantic 5, B mock
   IO 48, D snapshot golden 32, C platform blocked 0.
   Dual caliber, never mixed: A+B semantic 53 versus D
   snapshot frozen 32.  Pin/live double count: 85
   executable pins, live-wired 0 (registered unwired
   gap: live app loop does not yet delegate to
   codex_app_history_owned_state).  Standalone
   registered 4,485, residual 2,922; parallel round-6
   lines must not sum standalone figures.
   ococ overlap registered only. *)

let app_history_owned_clusters =
  [ { upstream_file = "src/app/owned_transcript_tests.rs";
      upstream_tests = 37; verdict = Consistent;
      occx_check = "unit app history owned";
      note = "links gated; escape innermost; draft preserved" };
    { upstream_file =
        "src/app/owned_transcript_input_tests.rs + browsing";
      upstream_tests = 23; verdict = Consistent;
      occx_check = "unit app history owned";
      note = "submit chord wins; paste defers; fresh esc only" };
    { upstream_file =
        "src/app/history_pagination + completion tests";
      upstream_tests = 11; verdict = Consistent;
      occx_check = "unit app history owned";
      note = "overlap keeps live; split completes on last page" };
    { upstream_file = "src/app/native_history + history_ui";
      upstream_tests = 7; verdict = Consistent;
      occx_check = "unit app history owned";
      note = "quota once; settled before queued; locality links" };
    { upstream_file =
        "src/app/tests/history_hydration + follow + selection";
      upstream_tests = 7; verdict = Consistent;
      occx_check = "unit app history owned";
      note = "stale hydration ignored; incomplete blocks export" } ]

let app_history_owned_mapped_tests =
  List.fold_left (fun acc c -> acc + c.upstream_tests) 0
    app_history_owned_clusters

let app_history_owned_blocked_tests = 0
let app_history_owned_semantic_pins = 5 + 48
let app_history_owned_snapshot_frozen = 32
let app_history_owned_live_wired = 0

let registered_total_after_app_history_owned =
  registered_total_after_support_round_five
  + app_history_owned_mapped_tests
  - app_history_owned_blocked_tests

let residual_after_app_history_owned =
  upstream_denominator - registered_total_after_app_history_owned

let app_history_owned_registry_pin =
  app_history_owned_mapped_tests = 85
  && List.length app_history_owned_clusters = 5
  && app_history_owned_blocked_tests = 0
  && app_history_owned_semantic_pins = 53
  && app_history_owned_snapshot_frozen = 32
  && app_history_owned_semantic_pins
     + app_history_owned_snapshot_frozen
     = app_history_owned_mapped_tests
  && app_history_owned_live_wired = 0
  && registered_total_after_app_history_owned = 4_485
  && residual_after_app_history_owned = 2_922

(* ---- tui support round 6 integration (2026-12-27):
   A 89 + B 89 + C 85 net (86 gross, 1 blocked) + D 85
   + E 87 + F 87 = 522 net new.  Dual caliber, never
   mixed: A+B semantic pins 420 (71+61+74+53+78+83)
   versus D snapshot frozen 102 (18+28+11+32+9+4);
   420 + 102 = 522.  Pin/live dual count: executable
   pins 522, live-loop delegation 0 (registered unwired
   gap: live loops do not yet delegate to the new state
   modules; pins cover decision surfaces, not PTY
   frames).  Registered 4,400 -> 4,922, residual
   3,007 -> 2,485 of 7,407. *)
let support_round_six_net_mapped = 89 + 89 + 85 + 85 + 87 + 87
let support_round_six_semantic_pins = 71 + 61 + 74 + 53 + 78 + 83
let support_round_six_snapshot_frozen = 18 + 28 + 11 + 32 + 9 + 4
let support_round_six_live_wired = 0
let registered_total_after_support_round_six =
  registered_total_after_support_round_five
  + support_round_six_net_mapped
let residual_after_support_round_six =
  upstream_denominator - registered_total_after_support_round_six
let support_round_six_integration_registry_pin =
  support_round_six_net_mapped = 522
  && support_round_six_semantic_pins = 420
  && support_round_six_snapshot_frozen = 102
  && support_round_six_semantic_pins
     + support_round_six_snapshot_frozen
     = support_round_six_net_mapped
  && support_round_six_live_wired = 0
  && registered_total_after_support_round_six = 4_922
  && residual_after_support_round_six = 2_485

(* ---- tui support round 7 line E (2026-12-27):
   Widgets/markdown/text remaining cluster on the
   round-6 integrated base (registered 4,922,
   residual 2,485 of 7,407): markdown_render core 35
   + render highlight 44 + live_wrap 6 = 85 gross,
   all net new, blocked 0.  Dual caliber, never
   mixed: A+B semantic 83 (A66 B17) versus D snapshot
   frozen 2.  Pin/live dual count: 85 executable
   pins, live-wired 0.  Standalone registered 5,007,
   residual 2,400; parallel round-7 lines must not
   sum standalone figures.  New production state
   codex_markdown_highlight_live_wrap_state;
   registered unwired gap: live render/highlight/
   live-wrap loops do not yet delegate to it.  ococ
   overlap registered only. *)

let markdown_highlight_live_wrap_clusters =
  [ { upstream_file = "src/markdown_render.rs";
      upstream_tests = 35; verdict = Consistent;
      occx_check = "unit markdown highlight live wrap";
      note = "code/url never split; spillover and shrink priority pinned" };
    { upstream_file = "src/render/highlight.rs";
      upstream_tests = 44; verdict = Consistent;
      occx_check = "unit markdown highlight live wrap";
      note = "oversized/unknown falls back plain; invalid themes excluded" };
    { upstream_file = "src/live_wrap.rs";
      upstream_tests = 6; verdict = Consistent;
      occx_check = "unit markdown highlight live wrap";
      note = "rows bounded; sound marks stay with grapheme" } ]

let markdown_highlight_live_wrap_mapped_tests =
  List.fold_left (fun acc c -> acc + c.upstream_tests) 0
    markdown_highlight_live_wrap_clusters

let markdown_highlight_live_wrap_blocked_tests = 0
let markdown_highlight_live_wrap_semantic_pins = 66 + 17
let markdown_highlight_live_wrap_snapshot_frozen = 2
let markdown_highlight_live_wrap_live_wired = 0

let registered_total_after_markdown_highlight_live_wrap =
  registered_total_after_support_round_six
  + markdown_highlight_live_wrap_mapped_tests
  - markdown_highlight_live_wrap_blocked_tests

let residual_after_markdown_highlight_live_wrap =
  upstream_denominator
  - registered_total_after_markdown_highlight_live_wrap

let markdown_highlight_live_wrap_registry_pin =
  markdown_highlight_live_wrap_mapped_tests = 85
  && List.length markdown_highlight_live_wrap_clusters = 3
  && markdown_highlight_live_wrap_blocked_tests = 0
  && markdown_highlight_live_wrap_semantic_pins = 83
  && markdown_highlight_live_wrap_snapshot_frozen = 2
  && markdown_highlight_live_wrap_semantic_pins
     + markdown_highlight_live_wrap_snapshot_frozen
     = markdown_highlight_live_wrap_mapped_tests
  && markdown_highlight_live_wrap_live_wired = 0
  && registered_total_after_markdown_highlight_live_wrap = 5_007
  && residual_after_markdown_highlight_live_wrap = 2_400

(* ---- tui support round 7 line D (2026-12-27):
   transcript search/copy cluster on the round-6
   integrated base (registered 4,922, residual 2,485 of
   7,407): transcript_view search_tests 46 +
   markdown_copy_tests 29 + table_copy_tests 13 = 88
   gross, all net new (history_cell already fully
   census-registered; checked by name against every
   prior census and this registry), blocked 0.  Lion
   four-way: A pure semantic 35, B mock IO 35, D
   snapshot golden 18, C platform blocked 0.  Dual
   caliber, never mixed: A+B semantic 70 versus D
   snapshot frozen 18.  Pin/live double count: 88
   executable pins, live-wired 0 (registered unwired
   gap: live transcript loop does not yet delegate to
   codex_transcript_search_copy_state).  Standalone
   registered 5,010, residual 2,397; parallel round-7
   lines must not sum standalone figures.
   ococ overlap registered only. *)

let transcript_search_copy_clusters =
  [ { upstream_file = "src/transcript_view/search_tests.rs";
      upstream_tests = 46; verdict = Consistent;
      occx_check = "unit transcript search copy";
      note = "literal no-wrap; history continuation; restore" };
    { upstream_file =
        "src/transcript_view/markdown_copy_tests.rs";
      upstream_tests = 29; verdict = Consistent;
      occx_check = "unit transcript search copy";
      note = "balanced partial markup; breaks; entities once" };
    { upstream_file = "src/transcript_view/table_copy_tests.rs";
      upstream_tests = 13; verdict = Consistent;
      occx_check = "unit transcript search copy";
      note = "rectangular pipes escaped; partial never adds" } ]

let transcript_search_copy_mapped_tests =
  List.fold_left (fun acc c -> acc + c.upstream_tests) 0
    transcript_search_copy_clusters

let transcript_search_copy_blocked_tests = 0
let transcript_search_copy_semantic_pins = 35 + 35
let transcript_search_copy_snapshot_frozen = 18
let transcript_search_copy_live_wired = 0

let registered_total_after_transcript_search_copy =
  registered_total_after_support_round_six
  + transcript_search_copy_mapped_tests
  - transcript_search_copy_blocked_tests

let residual_after_transcript_search_copy =
  upstream_denominator
  - registered_total_after_transcript_search_copy

let transcript_search_copy_registry_pin =
  transcript_search_copy_mapped_tests = 88
  && List.length transcript_search_copy_clusters = 3
  && transcript_search_copy_blocked_tests = 0
  && transcript_search_copy_semantic_pins = 70
  && transcript_search_copy_snapshot_frozen = 18
  && transcript_search_copy_semantic_pins
     + transcript_search_copy_snapshot_frozen
     = transcript_search_copy_mapped_tests
  && transcript_search_copy_live_wired = 0
  && registered_total_after_transcript_search_copy = 5_010
  && residual_after_transcript_search_copy = 2_397

(* ---- tui support round 7 line B (2026-12-27):
   bottom_pane request-user-input cluster on the round-6
   integrated base (registered 4,922, residual 2,485 of
   7,407): request_user_input/mod.rs 77 + render_tests 2
   + long_question_tests 10 = 89 gross, all net new,
   checked name by name against COVERAGE, every prior
   census/checks module and this registry (names only in
   bottom_pane census/tail classification).  Lion
   four-way: A pure semantic 50, B mock IO 18
   (channel/timer/pane/paste harness), D snapshot golden
   21 (format frozen, state/wording pinned, never
   auto-accepted), C platform blocked 0.  Dual caliber,
   never mixed: A+B semantic pins 68 versus D snapshot
   frozen 21; 68 + 21 = 89.  Pin/live dual count:
   executable pins 89, live-loop delegation 0 (registered
   unwired gap: live bottom pane does not yet delegate
   to the new state module).  Registered 5,011, residual
   2,396 standalone; parallel round-7 lines must not sum
   standalone figures.  Fail-open first: highlighted or
   skipped options and uncommitted freeform drafts submit
   empty, esc/interrupt drops committed answers and
   queued requests, auto-resolution expiry emits only an
   empty answer, stale resolved requests emit nothing,
   number keys never steal composer text while typing or
   while a chord is pending.  New production state
   codex_bottom_pane_request_input_state.  ococ overlap
   registered only. *)

let bottom_pane_request_input_clusters =
  [ { upstream_file =
        "src/bottom_pane/request_user_input/mod.rs";
      upstream_tests = 77; verdict = Consistent;
      occx_check = "unit bottom pane request input";
      note = "fifo queue; interrupt drops queue; commit rules" };
    { upstream_file =
        "src/bottom_pane/request_user_input/render_tests.rs";
      upstream_tests = 2; verdict = Consistent;
      occx_check = "unit bottom pane request input";
      note = "halfwidth sound mark grapheme truncation" };
    { upstream_file =
        "src/bottom_pane/request_user_input/tests/long_question_tests.rs";
      upstream_tests = 10; verdict = Consistent;
      occx_check = "unit bottom pane request input";
      note = "paging keeps first line; custom submit wins" } ]

let bottom_pane_request_input_mapped_tests =
  List.fold_left (fun acc c -> acc + c.upstream_tests) 0
    bottom_pane_request_input_clusters

let bottom_pane_request_input_blocked_tests = 0
let bottom_pane_request_input_semantic_pins = 50 + 18
let bottom_pane_request_input_snapshot_frozen = 21
let bottom_pane_request_input_live_wired = 0

let registered_total_after_bottom_pane_request_input =
  registered_total_after_support_round_six
  + bottom_pane_request_input_mapped_tests
  - bottom_pane_request_input_blocked_tests

let residual_after_bottom_pane_request_input =
  upstream_denominator
  - registered_total_after_bottom_pane_request_input

let bottom_pane_request_input_registry_pin =
  bottom_pane_request_input_mapped_tests = 89
  && List.length bottom_pane_request_input_clusters = 3
  && bottom_pane_request_input_blocked_tests = 0
  && bottom_pane_request_input_semantic_pins = 68
  && bottom_pane_request_input_snapshot_frozen = 21
  && bottom_pane_request_input_semantic_pins
     + bottom_pane_request_input_snapshot_frozen
     = bottom_pane_request_input_mapped_tests
  && bottom_pane_request_input_live_wired = 0
  && registered_total_after_bottom_pane_request_input = 5_011
  && residual_after_bottom_pane_request_input = 2_396

(* ---- tui support round 7 line C chatwidget status
   surface + adjacent (2026-12-27): 84 gross, all net
   new on the round-6 integrated base (registered
   4,922, residual 2,485 of 7,407), blocked 0.  The
   chatwidget remainder is only 9 (status surface 3 +
   statusline state 3 + transcript 1 + turn lifecycle
   2; the two status_state tests were already counted
   in the expansion round, not re-claimed), so the
   adjacent status/statusline clusters complete the
   line.  Dual caliber, never mixed: A+B semantic 63
   (A 37 + B 26) versus D snapshot frozen 21, C 0.
   Pin/live dual count: executable pins 84, live-wired
   0 (registered unwired gap: live loops do not yet
   delegate to codex_chatwidget_status_surface_state).
   Standalone registered 5,006, residual 2,401;
   parallel round-7 lines must not sum standalone
   figures.  Fail-open first: ambiguous/conflicting
   inline commands atomic no-ops, cache-over-input
   hides totals, stale monthly marks snapshot stale,
   cached limits hide credits, project registration
   blocks provider, targeted inventory rejects other
   server, repeated cursor fails, full-disk labels
   unsoftened, websocket credentials stripped.
   ococ overlap registered only. *)

let chatwidget_status_surface_clusters =
  [ { upstream_file = "src/chatwidget status surface/state";
      upstream_tests = 9; verdict = Consistent;
      occx_check = "unit chatwidget status surface";
      note = "inline atomic; totals hidden on cache excess" };
    { upstream_file = "src/status/tests.rs";
      upstream_tests = 39; verdict = Consistent;
      occx_check = "unit chatwidget status surface";
      note = "permission labels; stale/refreshing limits" };
    { upstream_file = "src/status rate/remote/usage";
      upstream_tests = 9; verdict = Consistent;
      occx_check = "unit chatwidget status surface";
      note = "group rows; version notice; credit grouping" };
    { upstream_file = "src/statusline_provider discovery/inventory";
      upstream_tests = 14; verdict = Consistent;
      occx_check = "unit chatwidget status surface";
      note = "one valid entry; project block; cursor fail" };
    { upstream_file = "src/branch_summary.rs";
      upstream_tests = 6; verdict = Consistent;
      occx_check = "unit chatwidget status surface";
      note = "remote default ref; open PR only; parent first" };
    { upstream_file = "src/summary_shimmer + thread_color";
      upstream_tests = 7; verdict = Consistent;
      occx_check = "unit chatwidget status surface";
      note = "RTL stable; clusters kept; 14 accents" } ]

let chatwidget_status_surface_mapped_tests =
  List.fold_left (fun acc c -> acc + c.upstream_tests) 0
    chatwidget_status_surface_clusters

let chatwidget_status_surface_blocked_tests = 0
let chatwidget_status_surface_semantic_pins = 37 + 26
let chatwidget_status_surface_snapshot_frozen = 21
let chatwidget_status_surface_live_wired = 0

let registered_total_after_chatwidget_status_surface =
  registered_total_after_support_round_six
  + chatwidget_status_surface_mapped_tests
  - chatwidget_status_surface_blocked_tests

let residual_after_chatwidget_status_surface =
  upstream_denominator
  - registered_total_after_chatwidget_status_surface

let chatwidget_status_surface_registry_pin =
  chatwidget_status_surface_mapped_tests = 84
  && List.length chatwidget_status_surface_clusters = 6
  && chatwidget_status_surface_blocked_tests = 0
  && chatwidget_status_surface_semantic_pins = 63
  && chatwidget_status_surface_semantic_pins
     + chatwidget_status_surface_snapshot_frozen
     + chatwidget_status_surface_blocked_tests
     = chatwidget_status_surface_mapped_tests
  && chatwidget_status_surface_live_wired = 0
  && registered_total_after_chatwidget_status_surface = 5_006
  && residual_after_chatwidget_status_surface = 2_401
(* ---- tui support round 7 line F (2026-12-27):
   top-level misc / terminal hyperlink / tooltip
   cluster, 85 gross, 1 cfg(windows) arm blocked, 84
   net.  Dual caliber, never mixed: A+B semantic pins
   75 (A56 B19) versus D snapshot frozen 9; 75 + 9 =
   84.  Pin/live dual count: executable pins 84,
   live-loop delegation 0 (registered unwired gap).
   Standalone registered 4,922 -> 5,006, residual
   2,485 -> 2,401; parallel round-7 lines must not sum
   standalone figures. *)
let top_misc_terminal_theme_gross_mapped = 85
let top_misc_terminal_theme_blocked_tests = 1
let top_misc_terminal_theme_semantic_pins = 56 + 19
let top_misc_terminal_theme_snapshot_frozen = 9
let top_misc_terminal_theme_live_wired = 0
let registered_total_after_top_misc_terminal_theme =
  registered_total_after_support_round_six
  + top_misc_terminal_theme_gross_mapped
  - top_misc_terminal_theme_blocked_tests
let residual_after_top_misc_terminal_theme =
  upstream_denominator - registered_total_after_top_misc_terminal_theme
let top_misc_terminal_theme_registry_pin =
  top_misc_terminal_theme_gross_mapped = 85
  && top_misc_terminal_theme_blocked_tests = 1
  && top_misc_terminal_theme_semantic_pins = 75
  && top_misc_terminal_theme_snapshot_frozen = 9
  && top_misc_terminal_theme_semantic_pins
     + top_misc_terminal_theme_snapshot_frozen
     = top_misc_terminal_theme_gross_mapped
       - top_misc_terminal_theme_blocked_tests
  && top_misc_terminal_theme_live_wired = 0
  && registered_total_after_top_misc_terminal_theme = 5_006
  && residual_after_top_misc_terminal_theme = 2_401
(* ---- tui support round 7 line A (2026-12-27):
   app remaining cluster on the round-6 integrated base
   (registered 4,922, residual 2,485 of 7,407): dots
   reader 25 + dots directory 13 + dots reply 13 +
   provider 14 + startup_defaults 12 + model_defaults 10
   = 87 gross, all net new, blocked 0.  Lion four-way:
   A pure semantic 6, B mock IO 59, D snapshot golden 22
   (format frozen, state/wording pinned, never
   auto-accepted), C platform blocked 0.  Dual caliber,
   never mixed: A+B = 65 versus D = 22.  Pin/live double
   count: 87 executable pins, live-wired 0 (registered
   unwired gap).  Standalone registered 5,009, residual
   2,398; parallel round-7 lines must not sum standalone
   figures. *)
let app_dots_provider_defaults_clusters =
  [ { upstream_file = "src/app/dots/reader_tests.rs";
      upstream_tests = 25; verdict = Consistent;
      occx_check = "unit app dots provider defaults";
      note = "login forgets rooms; queued send rechecks" };
    { upstream_file =
        "src/app/dots/directory + reply tests";
      upstream_tests = 26; verdict = Consistent;
      occx_check = "unit app dots provider defaults";
      note = "rotation survives; escape innermost first" };
    { upstream_file = "src/app/provider_tests.rs";
      upstream_tests = 14; verdict = Consistent;
      occx_check = "unit app dots provider defaults";
      note = "fallback gate; ambiguous writes invalidate" };
    { upstream_file =
        "src/app/tests/startup_defaults_tests.rs";
      upstream_tests = 12; verdict = Consistent;
      occx_check = "unit app dots provider defaults";
      note = "managed>explicit>server; fail before start" };
    { upstream_file =
        "src/app/tests/model_defaults_tests.rs";
      upstream_tests = 10; verdict = Consistent;
      occx_check = "unit app dots provider defaults";
      note = "session-only no write; speed fallback" } ]

let app_dots_provider_defaults_mapped_tests =
  List.fold_left (fun acc c -> acc + c.upstream_tests) 0
    app_dots_provider_defaults_clusters

let app_dots_provider_defaults_blocked_tests = 0
let app_dots_provider_defaults_semantic_pins = 6 + 59
let app_dots_provider_defaults_snapshot_frozen = 22
let app_dots_provider_defaults_live_wired = 0

let registered_total_after_app_dots_provider_defaults =
  registered_total_after_support_round_six
  + app_dots_provider_defaults_mapped_tests
  - app_dots_provider_defaults_blocked_tests

let residual_after_app_dots_provider_defaults =
  upstream_denominator
  - registered_total_after_app_dots_provider_defaults

let app_dots_provider_defaults_registry_pin =
  app_dots_provider_defaults_mapped_tests = 87
  && List.length app_dots_provider_defaults_clusters = 5
  && app_dots_provider_defaults_blocked_tests = 0
  && app_dots_provider_defaults_semantic_pins = 65
  && app_dots_provider_defaults_snapshot_frozen = 22
  && app_dots_provider_defaults_semantic_pins
     + app_dots_provider_defaults_snapshot_frozen
     = app_dots_provider_defaults_mapped_tests
  && app_dots_provider_defaults_live_wired = 0
  && registered_total_after_app_dots_provider_defaults
     = 5_009
  && residual_after_app_dots_provider_defaults = 2_398

let support_round_seven_net_new = 87 + 89 + 84 + 88 + 85 + 84
let support_round_seven_semantic_pins = 65 + 68 + 63 + 70 + 83 + 75
let support_round_seven_snapshot_frozen = 22 + 21 + 21 + 18 + 2 + 9
let support_round_seven_live_wired = 0

let registered_total_after_support_round_seven =
  registered_total_after_support_round_six + support_round_seven_net_new

let residual_after_support_round_seven =
  upstream_denominator - registered_total_after_support_round_seven

let support_round_seven_integration_registry_pin =
  support_round_seven_net_new = 517
  && support_round_seven_semantic_pins = 424
  && support_round_seven_snapshot_frozen = 93
  && support_round_seven_semantic_pins
     + support_round_seven_snapshot_frozen
     = support_round_seven_net_new
  && support_round_seven_live_wired = 0
  && registered_total_after_support_round_seven = 5_439
  && residual_after_support_round_seven = 1_968

(* ---- tui support round 8 line B (2026-12-27):
   bottom_pane shell/status/slash cluster on the
   round-7 integrated base (registered 5,439, residual
   1,968 of 7,407): bottom_pane/mod.rs 44 +
   chat_composer/status_surface_tests.rs 29 +
   slash_commands.rs 16 = 89 gross, all net new,
   checked name by name against COVERAGE, every prior
   census/checks module and this registry (names only
   in bottom_pane census/tail classification).  Lion
   four-way: A pure semantic 40, B mock IO 25
   (channel/timer/paste/view harness), D snapshot
   golden 24 (format frozen, state/wording pinned,
   never auto-accepted), C platform blocked 0.  Dual
   caliber, never mixed: A+B semantic pins 65 versus D
   snapshot frozen 24; 65 + 24 = 89.  Pin/live dual
   count: executable pins 89, live-loop delegation 0
   (registered unwired gap: live bottom pane does not
   yet delegate to the new state module).  Registered
   5,528, residual 1,879 standalone; parallel round-8
   lines must not sum standalone figures.  Fail-open
   first: typed approval shortcuts during the 1s
   typing-idle delay stay composer text and never
   submit, continued typing pushes the deadline, a
   dismissed delayed approval never resurfaces, esc
   dismisses skill/slash popups and agent-command
   editing instead of interrupting, esc release after
   picker dismissal is ignored, feature-gated slash
   commands (worktree/dot/voice/goal/service tiers)
   never resolve while dispatch-enforced gates
   (usage/side) still resolve for a specific error.
   New production state
   codex_bottom_pane_shell_status_state.  ococ overlap
   registered only. *)

let bottom_pane_shell_status_clusters =
  [ { upstream_file = "src/bottom_pane/mod.rs";
      upstream_tests = 44; verdict = Consistent;
      occx_check = "unit bottom pane shell status";
      note = "approval delay; esc routing; view stack" };
    { upstream_file =
        "src/bottom_pane/chat_composer/status_surface_tests.rs";
      upstream_tests = 29; verdict = Consistent;
      occx_check = "unit bottom pane shell status";
      note = "row budget yields to draft; whole hints" };
    { upstream_file = "src/bottom_pane/slash_commands.rs";
      upstream_tests = 16; verdict = Consistent;
      occx_check = "unit bottom pane shell status";
      note = "feature gates hide; dispatch gates resolve" } ]

let bottom_pane_shell_status_mapped_tests =
  List.fold_left (fun acc c -> acc + c.upstream_tests) 0
    bottom_pane_shell_status_clusters

let bottom_pane_shell_status_blocked_tests = 0
let bottom_pane_shell_status_semantic_pins = 40 + 25
let bottom_pane_shell_status_snapshot_frozen = 24
let bottom_pane_shell_status_live_wired = 0

let registered_total_after_bottom_pane_shell_status =
  registered_total_after_support_round_seven
  + bottom_pane_shell_status_mapped_tests
  - bottom_pane_shell_status_blocked_tests

let residual_after_bottom_pane_shell_status =
  upstream_denominator
  - registered_total_after_bottom_pane_shell_status

let bottom_pane_shell_status_registry_pin =
  bottom_pane_shell_status_mapped_tests = 89
  && List.length bottom_pane_shell_status_clusters = 3
  && bottom_pane_shell_status_blocked_tests = 0
  && bottom_pane_shell_status_semantic_pins = 65
  && bottom_pane_shell_status_snapshot_frozen = 24
  && bottom_pane_shell_status_semantic_pins
     + bottom_pane_shell_status_snapshot_frozen
     = bottom_pane_shell_status_mapped_tests
  && bottom_pane_shell_status_live_wired = 0
  && registered_total_after_bottom_pane_shell_status
     = 5_528
  && residual_after_bottom_pane_shell_status = 1_879

(* Support round 8 line D: markdown_render_tests core
   cluster on the round-7 integrated base (registered
   5,439, residual 1,968): 86 gross, all net new,
   blocked 0.  Lion four-way A 68, B 6 (reply-color
   palette/stream harness), D 12 snapshot frozen,
   C 0.  Dual caliber A+B 74 versus D 12; pin/live
   86/0, wiring debt registered (live markdown/reply
   loops do not yet delegate to the new state module).
   Standalone registered 5,525, residual 1,882;
   parallel round-8 lines must not sum standalone
   figures.  Fail-open first: complete tilde/entity
   destinations, file destinations visible beside
   unrelated labels, invalid percent escapes literal,
   unknown-language code plain, unreadable code colors
   fall back with a non-color cue. *)

let markdown_render_text_clusters =
  [ { upstream_file = "src/markdown_render_tests.rs";
      upstream_tests = 86; verdict = Consistent;
      occx_check = "unit markdown render text";
      note = "links quote list inline colors file code hr" } ]

let markdown_render_text_mapped_tests =
  List.fold_left (fun acc c -> acc + c.upstream_tests) 0
    markdown_render_text_clusters

let markdown_render_text_blocked_tests = 0
let markdown_render_text_semantic_pins = 68 + 6
let markdown_render_text_snapshot_frozen = 12
let markdown_render_text_live_wired = 0

let registered_total_after_markdown_render_text =
  registered_total_after_support_round_seven
  + markdown_render_text_mapped_tests
  - markdown_render_text_blocked_tests

let residual_after_markdown_render_text =
  upstream_denominator - registered_total_after_markdown_render_text

let markdown_render_text_registry_pin =
  markdown_render_text_mapped_tests = 86
  && List.length markdown_render_text_clusters = 1
  && markdown_render_text_blocked_tests = 0
  && markdown_render_text_semantic_pins = 74
  && markdown_render_text_snapshot_frozen = 12
  && markdown_render_text_semantic_pins
     + markdown_render_text_snapshot_frozen
     = markdown_render_text_mapped_tests
  && markdown_render_text_live_wired = 0
  && registered_total_after_markdown_render_text = 5_525
  && residual_after_markdown_render_text = 1_882

(* ---- tui support round 8 line E (2026-12-27):
   keymap/terminal/theme/statusline remainder cluster
   on the round-7 integrated base (registered 5,439,
   residual 1,968 of 7,407): contrast 7 + resume-picker
   colour 5 + statusline picker 6 + terminal resume 5 +
   prompt style 3 + windows term-program 4 + windows
   colour-reply replay 8 + startup colour replay 4 +
   statusline provider 1 + tooltip keybinding 4 + OSC
   notifications 5 + alternate screen 11 + scrollback 8
   + size monitor 7 + analytics palette 6 + composer
   hints 4 = 88 gross, 1 cfg(not(unix)) arm blocked, 87
   net new, checked by name against every prior census,
   checks module, this registry and COVERAGE.  Lion
   four-way: A pure semantic 33, B mock IO 40, D
   snapshot golden 14, C platform blocked 1.  Dual
   caliber, never mixed: A+B semantic pins 73 versus D
   snapshot frozen 14; 73 + 14 = 87.  Pin/live dual
   count: executable pins 87, live-wired 0 (registered
   unwired gap).  Standalone registered 5,439 -> 5,526,
   residual 1,968 -> 1,881; parallel round-8 lines must
   not sum standalone figures. *)
let terminal_theme_statusline_remainder_clusters =
  [ { upstream_file = "src/style/contrast_tests.rs";
      upstream_tests = 7; verdict = Consistent;
      occx_check = "unit terminal theme statusline remainder";
      note = "4.5:1 after palette conversion; unknown palette defaults" };
    { upstream_file = "src/resume_picker_color_tests.rs";
      upstream_tests = 5; verdict = Consistent;
      occx_check = "unit terminal theme statusline remainder";
      note = "thread colour readable; reversed overrides" };
    { upstream_file = "src/app/statusline_picker_tests.rs";
      upstream_tests = 6; verdict = Consistent;
      occx_check = "unit terminal theme statusline remainder";
      note = "stale/dismissed actions never contact server" };
    { upstream_file = "src/app/terminal_resume_tests.rs";
      upstream_tests = 5; verdict = Consistent;
      occx_check = "unit terminal theme statusline remainder";
      note = "token validated/redacted; grants withdraw record" };
    { upstream_file = "src/transcript_view/prompt_style_tests.rs";
      upstream_tests = 3; verdict = Consistent;
      occx_check = "unit terminal theme statusline remainder";
      note = "viewport-only painting; reserved margin alignment" };
    { upstream_file =
        "src/terminal_capabilities/windows_term_program_tests.rs";
      upstream_tests = 4; verdict = Consistent;
      occx_check = "unit terminal theme statusline remainder";
      note = "only successful probe reads TERM_PROGRAM; timeout reaps" };
    { upstream_file =
        "src/terminal_capabilities/terminal_probe/windows_replay_tests.rs";
      upstream_tests = 8; verdict = Consistent;
      occx_check = "unit terminal theme statusline remainder";
      note = "paste/malformed/oversized OSC preserved verbatim" };
    { upstream_file = "tests/suite/startup_color_replay_tests.rs";
      upstream_tests = 4; verdict = Consistent;
      occx_check = "unit terminal theme statusline remainder";
      note = "split replies consumed once; input preserved" };
    { upstream_file = "tests/suite/statusline_provider.rs";
      upstream_tests = 1; verdict = Consistent;
      occx_check = "unit terminal theme statusline remainder";
      note = "selected resource on displayed thread only" };
    { upstream_file = "src/tooltips/keybinding_tests.rs";
      upstream_tests = 4; verdict = Consistent;
      occx_check = "unit terminal theme statusline remainder";
      note = "unbound/invalid placeholder suppresses tip" };
    { upstream_file = "src/notifications/osc.rs";
      upstream_tests = 5; verdict = Consistent;
      occx_check = "unit terminal theme statusline remainder";
      note = "controls cannot inject; bounded body with ellipsis" };
    { upstream_file = "src/tui/alternate_screen_tests.rs";
      upstream_tests = 11; verdict = Consistent;
      occx_check = "unit terminal theme statusline remainder";
      note = "mouse/keyboard stacks balanced; cleanup retryable" };
    { upstream_file = "src/tui/scrollback_tests.rs";
      upstream_tests = 8; verdict = Consistent;
      occx_check = "unit terminal theme statusline remainder";
      note = "strategy by terminal/multiplexer; scrollback preserved" };
    { upstream_file = "src/tui/size_monitor_tests.rs";
      upstream_tests = 7; verdict = Consistent;
      occx_check = "unit terminal theme statusline remainder";
      note = "stale/invalid samples never redraw; tmux only" };
    { upstream_file =
        "src/analytics/activity_chart/palette_tests.rs";
      upstream_tests = 6; verdict = Consistent;
      occx_check = "unit terminal theme statusline remainder";
      note = "exact blend alphas; non-RGB accent fallback" };
    { upstream_file = "src/app/composer_hints_tests.rs";
      upstream_tests = 4; verdict = Consistent;
      occx_check = "unit terminal theme statusline remainder";
      note = "usage notice yields; escape ownership order" } ]

let terminal_theme_statusline_remainder_mapped_tests =
  List.fold_left (fun acc c -> acc + c.upstream_tests) 0
    terminal_theme_statusline_remainder_clusters

let terminal_theme_statusline_remainder_blocked_tests = 1
let terminal_theme_statusline_remainder_semantic_pins = 33 + 40
let terminal_theme_statusline_remainder_snapshot_frozen = 14
let terminal_theme_statusline_remainder_live_wired = 0

let registered_total_after_terminal_theme_statusline_remainder =
  registered_total_after_support_round_seven
  + terminal_theme_statusline_remainder_mapped_tests
  - terminal_theme_statusline_remainder_blocked_tests

let residual_after_terminal_theme_statusline_remainder =
  upstream_denominator
  - registered_total_after_terminal_theme_statusline_remainder

let terminal_theme_statusline_remainder_registry_pin =
  terminal_theme_statusline_remainder_mapped_tests = 88
  && List.length terminal_theme_statusline_remainder_clusters = 16
  && terminal_theme_statusline_remainder_blocked_tests = 1
  && terminal_theme_statusline_remainder_semantic_pins = 73
  && terminal_theme_statusline_remainder_snapshot_frozen = 14
  && terminal_theme_statusline_remainder_semantic_pins
     + terminal_theme_statusline_remainder_snapshot_frozen
     = terminal_theme_statusline_remainder_mapped_tests
       - terminal_theme_statusline_remainder_blocked_tests
  && terminal_theme_statusline_remainder_live_wired = 0
  && registered_total_after_terminal_theme_statusline_remainder
     = 5_526
  && residual_after_terminal_theme_statusline_remainder = 1_881

(* ---- tui support round 8 line C: history/transcript
   remaining (2026-12-27) ----
   On the round-7 integrated base (registered 5,439,
   residual 1,968 of 7,407): history_cell/* already
   fully registered; claimed select_mode 48 +
   transcript_reflow 13 + markdown_element_copy 7 +
   source_cell 7 + turn_details 1 = 76 gross, all net
   new, blocked 0; transcript_view_tests.rs 47 remains
   unclaimed for a later line.  Lion four-way: A pure
   semantic 49, B mock IO 15 (link open, configured
   bindings, find/history paging, mouse, stream
   revision, debounce clock), D snapshot golden 12
   (format frozen, state/wording pinned, never
   auto-accepted), C platform blocked 0.  Dual caliber,
   never mixed: A+B semantic pins 64 versus D snapshot
   entries 12; 64 + 12 = 76 net.  Pin/live dual count:
   76 executable pins, live-wired 0 (registered unwired
   gap: live transcript loop does not yet delegate to
   codex_transcript_select_reflow_state).  Standalone
   registered 5,515, residual 1,892; parallel round-8
   lines must not sum standalone figures.  Fail-open
   first: secret answers mask, hidden task prompts
   never copy, empty yank preserves the caret, passive
   mouse never re-anchors, delayed copy confirmation
   never cancels a count, stale reflow width never
   reads as repaired.  Assertions not weakened.  ococ
   overlap registered only; no replacement. *)

let transcript_select_reflow_clusters =
  [ { upstream_file = "src/transcript_view/select_mode_tests.rs";
      upstream_tests = 48; verdict = Consistent;
      occx_check = "unit transcript select reflow";
      note = "caret/mark/yank/find/table/markdown marks" };
    { upstream_file = "src/transcript_reflow.rs";
      upstream_tests = 13; verdict = Consistent;
      occx_check = "unit transcript select reflow";
      note = "debounce width pending stream flags" };
    { upstream_file =
        "src/transcript_view/markdown_element_copy_tests.rs";
      upstream_tests = 7; verdict = Consistent;
      occx_check = "unit transcript select reflow";
      note = "quote/table/task copy reconstruction" };
    { upstream_file = "src/transcript_view/source_cell_tests.rs";
      upstream_tests = 7; verdict = Consistent;
      occx_check = "unit transcript select reflow";
      note = "reasoning/plan/question secret mask/recap" };
    { upstream_file = "src/transcript_view/turn_details_tests.rs";
      upstream_tests = 1; verdict = Consistent;
      occx_check = "unit transcript select reflow";
      note = "tool group last label only" } ]

let transcript_select_reflow_mapped_tests =
  List.fold_left (fun acc c -> acc + c.upstream_tests) 0
    transcript_select_reflow_clusters

let transcript_select_reflow_blocked_tests = 0
let transcript_select_reflow_semantic_pins = 49 + 15
let transcript_select_reflow_snapshot_frozen = 12
let transcript_select_reflow_live_wired = 0

let registered_total_after_transcript_select_reflow =
  registered_total_after_support_round_seven
  + transcript_select_reflow_mapped_tests
  - transcript_select_reflow_blocked_tests

let residual_after_transcript_select_reflow =
  upstream_denominator
  - registered_total_after_transcript_select_reflow

let transcript_select_reflow_registry_pin =
  transcript_select_reflow_mapped_tests = 76
  && List.length transcript_select_reflow_clusters = 5
  && transcript_select_reflow_blocked_tests = 0
  && transcript_select_reflow_semantic_pins = 64
  && transcript_select_reflow_snapshot_frozen = 12
  && transcript_select_reflow_semantic_pins
     + transcript_select_reflow_snapshot_frozen
     = transcript_select_reflow_mapped_tests
  && transcript_select_reflow_live_wired = 0
  && registered_total_after_transcript_select_reflow = 5_515
  && residual_after_transcript_select_reflow = 1_892

(* Support round 8 line A: app startup-frame/transcript
   cluster on the round-7 integrated base (registered
   5,439, residual 1,968 of 7,407), standalone figures;
   parallel round-8 lines must not sum standalone
   figures. *)
let app_startup_frame_transcript_clusters =
  [ { upstream_file =
        "src/app/tests/fresh_sparkle_tests.rs";
      upstream_tests = 11; verdict = Consistent;
      occx_check = "unit app startup frame transcript";
      note = "only confirmed empty untouched; input consumes" };
    { upstream_file =
        "src/app/tests/startup_frame_tests.rs + startup_prompts.rs + startup_warnings_tests.rs";
      upstream_tests = 17; verdict = Consistent;
      occx_check = "unit app startup frame transcript";
      note = "getting-started gate; warnings dedup, recurrence kept" };
    { upstream_file =
        "src/app/model_welcome_tests.rs + empty_state_animation_tests.rs";
      upstream_tests = 12; verdict = Consistent;
      occx_check = "unit app startup frame transcript";
      note = "offer family/effort gate; logo ordinary composer only" };
    { upstream_file =
        "src/app/tests/conversation_width_tests.rs + local_command_scroll_tests.rs";
      upstream_tests = 17; verdict = Consistent;
      occx_check = "unit app startup frame transcript";
      note = "cap without move; keymap validates before save" };
    { upstream_file =
        "src/app/resize_reflow_tests.rs + transcript_export_tests.rs + tests/transcript_composer.rs";
      upstream_tests = 23; verdict = Consistent;
      occx_check = "unit app startup frame transcript";
      note = "scrollback cap; export excludes hidden, replacement explicit" };
    { upstream_file = "src/app/statusline_picker_tests.rs";
      upstream_tests = 6; verdict = Consistent;
      occx_check = "unit app startup frame transcript";
      note = "reader only on explicit selection; warning bounded" } ]

let app_startup_frame_transcript_mapped_tests =
  List.fold_left (fun acc c -> acc + c.upstream_tests) 0
    app_startup_frame_transcript_clusters

let app_startup_frame_transcript_blocked_tests = 0
let app_startup_frame_transcript_semantic_pins = 16 + 51
let app_startup_frame_transcript_snapshot_frozen = 19
let app_startup_frame_transcript_live_wired = 0

let registered_total_after_app_startup_frame_transcript =
  registered_total_after_support_round_seven
  + app_startup_frame_transcript_mapped_tests
  - app_startup_frame_transcript_blocked_tests

let residual_after_app_startup_frame_transcript =
  upstream_denominator
  - registered_total_after_app_startup_frame_transcript

let app_startup_frame_transcript_registry_pin =
  app_startup_frame_transcript_mapped_tests = 86
  && List.length app_startup_frame_transcript_clusters = 6
  && app_startup_frame_transcript_blocked_tests = 0
  && app_startup_frame_transcript_semantic_pins = 67
  && app_startup_frame_transcript_snapshot_frozen = 19
  && app_startup_frame_transcript_semantic_pins
     + app_startup_frame_transcript_snapshot_frozen
     = app_startup_frame_transcript_mapped_tests
  && app_startup_frame_transcript_live_wired = 0
  && registered_total_after_app_startup_frame_transcript
     = 5_525
  && residual_after_app_startup_frame_transcript = 1_882
(* ---- tui support round 8 line F (2026-12-27):
   top-level startup/session/misc remainder cluster on
   the round-7 integrated base (registered 5,439,
   residual 1,968 of 7,407): hooks review 8 + recovery
   6 + preflight 5 + presentation 3 + orchestration 2
   + archive commands 7 + unarchive prompt 7 + named
   lookup 5 + managed defaults 6 + worktree startup 4
   + session start 2 + draft submission 5 + draft
   layout 3 + pagination error 1 + session logs 1 +
   sidebar image 3 + reactive 4 + realtime call 2 +
   thread links 2 + image decode 2 + line truncation 1
   + footer selection 3 = 82 gross, all net new,
   blocked 0.  Lion four-way: A pure semantic 18,
   B mock IO 51, D snapshot golden 13 (format frozen,
   state/wording pinned, never auto-accepted),
   C platform blocked 0.  Dual caliber, never mixed:
   A+B = 69 versus D = 13.  Pin/live double count:
   82 executable pins, live-wired 0 (registered
   unwired gap).  Standalone registered 5,521,
   residual 1,886; parallel round-8 lines must not
   sum standalone figures. *)
let top_startup_session_misc_clusters =
  [ { upstream_file =
        "src/startup_hooks_review.rs + layout tests";
      upstream_tests = 8; verdict = Consistent;
      occx_check = "unit top startup session misc";
      note = "fragmented input/layout never grants trust" };
    { upstream_file =
        "src/startup_recovery/preflight/presentation/orchestration tests";
      upstream_tests = 16; verdict = Consistent;
      occx_check = "unit top startup session misc";
      note = "composer delay gate; ws secrets unlogged" };
    { upstream_file =
        "src/session_archive/unarchive/named/start/logs tests";
      upstream_tests = 22; verdict = Consistent;
      occx_check = "unit top startup session misc";
      note = "unique names; stale refuse; accept key only" };
    { upstream_file =
        "src/managed defaults + worktree + draft tests";
      upstream_tests = 18; verdict = Consistent;
      occx_check = "unit top startup session misc";
      note = "explicit skips managed; untrusted rechecked" };
    { upstream_file =
        "src/pagination/sidebar/reactive/realtime/links/decode/truncation/footer tests";
      upstream_tests = 18; verdict = Consistent;
      occx_check = "unit top startup session misc";
      note = "chatgpt auth required; exact thread links" } ]

let top_startup_session_misc_mapped_tests =
  List.fold_left (fun acc c -> acc + c.upstream_tests) 0
    top_startup_session_misc_clusters

let top_startup_session_misc_blocked_tests = 0
let top_startup_session_misc_semantic_pins = 18 + 51
let top_startup_session_misc_snapshot_frozen = 13
let top_startup_session_misc_live_wired = 0

let registered_total_after_top_startup_session_misc =
  registered_total_after_support_round_seven
  + top_startup_session_misc_mapped_tests
  - top_startup_session_misc_blocked_tests

let residual_after_top_startup_session_misc =
  upstream_denominator
  - registered_total_after_top_startup_session_misc

let top_startup_session_misc_registry_pin =
  top_startup_session_misc_mapped_tests = 82
  && List.length top_startup_session_misc_clusters = 5
  && top_startup_session_misc_blocked_tests = 0
  && top_startup_session_misc_semantic_pins = 69
  && top_startup_session_misc_snapshot_frozen = 13
  && top_startup_session_misc_semantic_pins
     + top_startup_session_misc_snapshot_frozen
     = top_startup_session_misc_mapped_tests
  && top_startup_session_misc_live_wired = 0
  && registered_total_after_top_startup_session_misc = 5_521
  && residual_after_top_startup_session_misc = 1_886

let support_round_eight_net_new = 86 + 89 + 76 + 86 + 87 + 82
let support_round_eight_semantic_pins = 67 + 65 + 64 + 74 + 73 + 69
let support_round_eight_snapshot_frozen = 19 + 24 + 12 + 12 + 14 + 13
let support_round_eight_live_wired = 0
let registered_total_after_support_round_eight =
  registered_total_after_support_round_seven
  + support_round_eight_net_new
let residual_after_support_round_eight =
  upstream_denominator - registered_total_after_support_round_eight
let support_round_eight_integration_registry_pin =
  support_round_eight_net_new = 506
  && support_round_eight_semantic_pins = 412
  && support_round_eight_snapshot_frozen = 94
  && support_round_eight_semantic_pins
     + support_round_eight_snapshot_frozen
     = support_round_eight_net_new
  && support_round_eight_live_wired = 0
  && registered_total_after_support_round_eight = 5_945
  && residual_after_support_round_eight = 1_462

(* ---- tui support round 9 line F (2026-12-27):
   resume-picker sources/archive/preview, MCP
   startup/login, session resume, agents navigation,
   keymap gate and first-screen animation remainder on
   the round-8 integrated base (registered 5,945,
   residual 1,462 of 7,407): sources 11 + catalog 3 +
   page loading 1 + archive 9 + transcript preview 9 +
   mcp startup 6 + mcp login 5 + startup typeahead 1 +
   session resume 3 + resume permissions 1 + reasoning
   resume 2 + cloud rows 3 + rollout history 5 +
   startup models 2 + saved gateway 1 + keymap gate 2 +
   startup warning/flag 2 + empty-state animation 8 +
   agents navigation 12 = 86 net new, checked name by
   name against every prior census, COVERAGE.md and
   this registry; gross 92 with 6 blocked (5 windows
   startup-handoff arms + 1 ignored PTY child, C,
   skip-counted, not fake-cleared).  Lion four-way:
   A pure semantic 16, B mock IO 52, D snapshot golden
   18 (format frozen, state/wording pinned, never
   auto-accepted), C platform blocked 6.  Dual
   caliber, never mixed: A+B = 68 versus D = 18.
   Pin/live double count: 86 executable pins,
   live-wired 0 (registered unwired gap: live loops do
   not yet delegate to the new state module; wiring
   debt 86).  Standalone registered 6,031, residual
   1,376; parallel round-9 lines must not sum
   standalone figures. *)
let resume_startup_agents_remainder_clusters =
  [ { upstream_file =
        "src/resume_picker sources/catalog/page/archive tests";
      upstream_tests = 24; verdict = Consistent;
      occx_check = "unit resume startup agents remainder";
      note = "owner-only directory filter; stale rejected" };
    { upstream_file =
        "src/resume_picker_transcript_preview_tests.rs";
      upstream_tests = 9; verdict = Consistent;
      occx_check = "unit resume startup agents remainder";
      note = "rollback/oversized/budget fall back" };
    { upstream_file = "src/app/tests mcp startup/login tests";
      upstream_tests = 11; verdict = Consistent;
      occx_check = "unit resume startup agents remainder";
      note = "terminal-only warnings; login generations" };
    { upstream_file =
        "src session/cloud/rollout/models/gateway resume tests";
      upstream_tests = 18; verdict = Consistent;
      occx_check = "unit resume startup agents remainder";
      note = "missing metadata rejects; login rechecked" };
    { upstream_file =
        "src keymap gate/startup flags/empty-state tests";
      upstream_tests = 12; verdict = Consistent;
      occx_check = "unit resume startup agents remainder";
      note = "keymap view disables app shortcuts" };
    { upstream_file = "src/app/tests/agents_navigation_tests.rs";
      upstream_tests = 12; verdict = Consistent;
      occx_check = "unit resume startup agents remainder";
      note = "sandbox setup blocks replacement" } ]

let resume_startup_agents_remainder_mapped_tests =
  List.fold_left (fun acc c -> acc + c.upstream_tests) 0
    resume_startup_agents_remainder_clusters

let resume_startup_agents_remainder_blocked_tests = 6
let resume_startup_agents_remainder_semantic_pins = 16 + 52
let resume_startup_agents_remainder_snapshot_frozen = 18
let resume_startup_agents_remainder_live_wired = 0

let registered_total_after_resume_startup_agents_remainder =
  registered_total_after_support_round_eight
  + resume_startup_agents_remainder_mapped_tests

let residual_after_resume_startup_agents_remainder =
  upstream_denominator
  - registered_total_after_resume_startup_agents_remainder

let resume_startup_agents_remainder_registry_pin =
  resume_startup_agents_remainder_mapped_tests = 86
  && List.length resume_startup_agents_remainder_clusters = 6
  && resume_startup_agents_remainder_blocked_tests = 6
  && resume_startup_agents_remainder_semantic_pins = 68
  && resume_startup_agents_remainder_snapshot_frozen = 18
  && resume_startup_agents_remainder_semantic_pins
     + resume_startup_agents_remainder_snapshot_frozen
     = resume_startup_agents_remainder_mapped_tests
  && resume_startup_agents_remainder_live_wired = 0
  && registered_total_after_resume_startup_agents_remainder
     = 6_031
  && residual_after_resume_startup_agents_remainder = 1_376

(* ---- tui support round 9 line E: widgets/top misc
   clipboard/analytics/sidebar remainder
   (2026-12-27) ----
   Gross 85, net new 84 executable pins + 1 platform
   blocked (ignored X11 native copy, skip visible).
   Lion four-way: A pure semantic 11, B mock IO 64,
   D snapshot golden 9 (format frozen, state/wording
   pinned, never auto-accepted), C platform blocked 1.
   Dual caliber, never mixed: A+B = 75 versus D = 9.
   Pin/live double count: 84 executable pins,
   live-wired 0 (registered unwired gap: live loops do
   not yet delegate to
   codex_widgets_clipboard_analytics_sidebar_state;
   wiring debt balance 84).  Standalone registered
   6,029, residual 1,378; parallel round-9 lines must
   not sum standalone figures. *)
let widgets_clipboard_analytics_sidebar_clusters =
  [ { upstream_file =
        "src/analytics/activity_chart/chat_panel/client/navigation tests";
      upstream_tests = 41; verdict = Consistent;
      occx_check = "unit widgets clipboard analytics sidebar";
      note = "account change rejects pre/post response" };
    { upstream_file =
        "src/clipboard_copy routing/worker/wsl tests";
      upstream_tests = 25; verdict = Consistent;
      occx_check = "unit widgets clipboard analytics sidebar";
      note = "expired work never copied; 1 X11 blocked" };
    { upstream_file =
        "src/clipboard_paste text/macos/windows/wsl_image tests";
      upstream_tests = 7; verdict = Consistent;
      occx_check = "unit widgets clipboard analytics sidebar";
      note = "first image item wins; limits reject" };
    { upstream_file =
        "src/sidebar_file linux/macos/windows + terminal_stderr tests";
      upstream_tests = 12; verdict = Consistent;
      occx_check = "unit widgets clipboard analytics sidebar";
      note = "changed files refuse; stderr owned-only" } ]

let widgets_clipboard_analytics_sidebar_mapped_tests =
  List.fold_left (fun acc c -> acc + c.upstream_tests) 0
    widgets_clipboard_analytics_sidebar_clusters

let widgets_clipboard_analytics_sidebar_blocked_tests = 1
let widgets_clipboard_analytics_sidebar_semantic_pins = 11 + 64
let widgets_clipboard_analytics_sidebar_snapshot_frozen = 9
let widgets_clipboard_analytics_sidebar_live_wired = 0

let registered_total_after_widgets_clipboard_analytics_sidebar =
  registered_total_after_support_round_eight
  + widgets_clipboard_analytics_sidebar_mapped_tests
  - widgets_clipboard_analytics_sidebar_blocked_tests

let residual_after_widgets_clipboard_analytics_sidebar =
  upstream_denominator
  - registered_total_after_widgets_clipboard_analytics_sidebar

let widgets_clipboard_analytics_sidebar_registry_pin =
  widgets_clipboard_analytics_sidebar_mapped_tests = 85
  && List.length widgets_clipboard_analytics_sidebar_clusters = 4
  && widgets_clipboard_analytics_sidebar_blocked_tests = 1
  && widgets_clipboard_analytics_sidebar_semantic_pins = 75
  && widgets_clipboard_analytics_sidebar_snapshot_frozen = 9
  && widgets_clipboard_analytics_sidebar_semantic_pins
     + widgets_clipboard_analytics_sidebar_snapshot_frozen
     + widgets_clipboard_analytics_sidebar_blocked_tests
     = widgets_clipboard_analytics_sidebar_mapped_tests
  && widgets_clipboard_analytics_sidebar_live_wired = 0
  && registered_total_after_widgets_clipboard_analytics_sidebar
     = 6_029
  && residual_after_widgets_clipboard_analytics_sidebar = 1_378

(* Unit-test surface, tui support round 9 line B
   (2026-12-27): picker/popup/list remainder on the
   round-8 integrated base (registered 5,945, residual
   1,462 of 7,407).  bottom_pane proper verified
   census- and pin-complete; this line claims the
   remaining census-unregistered picker/popup/list
   surfaces.  Lion four-way: A pure semantic 33, B mock
   IO 41, D snapshot golden 10, C platform blocked 0.
   Dual caliber, never mixed: A+B 74 versus D 10;
   74 + 10 = 84 net.  Pin/live dual count: 84
   executable pins, live-wired 0 (registered unwired
   gap: live loops do not yet delegate to
   codex_picker_popup_backtrack_pets_state; wiring
   debt balance 84).  Standalone registered 6,029,
   residual 1,378; parallel round-9 lines must not sum
   standalone figures. *)
let picker_popup_backtrack_pets_clusters =
  [ { upstream_file = "src/app_backtrack.rs";
      upstream_tests = 13; verdict = Consistent;
      occx_check = "unit picker popup backtrack pets";
      note = "steer/in-progress/hidden prompts never editable" };
    { upstream_file =
        "src/external_agent_config_migration mod/flow/source tests";
      upstream_tests = 22; verdict = Consistent;
      occx_check = "unit picker popup backtrack pets";
      note = "empty selection never proceeds; escape skips" };
    { upstream_file =
        "src/pets picker/model/ambient/asset/mod/preview tests";
      upstream_tests = 37; verdict = Consistent;
      occx_check = "unit picker popup backtrack pets";
      note = "manifest escape and frame bounds rejected" };
    { upstream_file = "src/slash_command.rs";
      upstream_tests = 5; verdict = Consistent;
      occx_check = "unit picker popup backtrack pets";
      note = "canonical names and aliases" };
    { upstream_file = "src/update_prompt.rs";
      upstream_tests = 7; verdict = Consistent;
      occx_check = "unit picker popup backtrack pets";
      note = "ctrl-c/esc skip, navigation wraps" } ]

let picker_popup_backtrack_pets_mapped_tests =
  List.fold_left (fun acc c -> acc + c.upstream_tests) 0
    picker_popup_backtrack_pets_clusters

let picker_popup_backtrack_pets_blocked_tests = 0
let picker_popup_backtrack_pets_semantic_pins = 33 + 41
let picker_popup_backtrack_pets_snapshot_frozen = 10
let picker_popup_backtrack_pets_live_wired = 0

let registered_total_after_picker_popup_backtrack_pets =
  registered_total_after_support_round_eight
  + picker_popup_backtrack_pets_mapped_tests
  - picker_popup_backtrack_pets_blocked_tests

let residual_after_picker_popup_backtrack_pets =
  upstream_denominator
  - registered_total_after_picker_popup_backtrack_pets

let picker_popup_backtrack_pets_registry_pin =
  picker_popup_backtrack_pets_mapped_tests = 84
  && List.length picker_popup_backtrack_pets_clusters = 5
  && picker_popup_backtrack_pets_blocked_tests = 0
  && picker_popup_backtrack_pets_semantic_pins = 74
  && picker_popup_backtrack_pets_snapshot_frozen = 10
  && picker_popup_backtrack_pets_semantic_pins
     + picker_popup_backtrack_pets_snapshot_frozen
     + picker_popup_backtrack_pets_blocked_tests
     = picker_popup_backtrack_pets_mapped_tests
  && picker_popup_backtrack_pets_live_wired = 0
  && registered_total_after_picker_popup_backtrack_pets
     = 6_029
  && residual_after_picker_popup_backtrack_pets = 1_378


(* ---- tui support round 9 line C (2026-12-27):
   chatwidget status/usage/permission/goal/model/
   activity remaining cluster on the round-8 integrated
   base (registered 5,945, residual 1,462 of 7,407):
   multi_agents 7 + model_migration 6 + model catalog 6
   + permission_discovery 2 + footer_hint 3 +
   oss_selection 5 + update_action 3 + local_chatgpt_auth
   5 + recap 8 + provider_selection 3 + reasoning_defaults
   2 + analytics account/connection/consumer 6 + dot live
   3 + stream_animation 2 + warning_notice 2 + tui_mode
   picker 3 + user_verification_requests 5 + analytics 14
   = 85 gross, all net new, checked name by name against
   COVERAGE.md, DIFFERENTIAL_SCAN_VERDICTS.md, every prior
   census, checks module and this registry (update_prompt
   7 excluded as already unit-pinned), blocked 0.  Lion
   four-way: A pure semantic 27, B mock IO 38, D snapshot
   golden 20 (format frozen, state/wording pinned, never
   auto-accepted), C platform blocked 0.  Dual caliber,
   never mixed: A+B = 65 versus D = 20.  Pin/live dual
   count: 85 executable pins, live-wired 0, wiring debt
   85 (live loops do not yet delegate to
   codex_chatwidget_status_usage_model_activity_state).
   Standalone registered 6,030, residual 1,377; parallel
   round-9 lines must not sum standalone figures.
   Fail-open first: interacted activity never changes
   liveness, cloud permission discovery sends nothing,
   background discovery never falls back to the default
   provider, api-key/missing local auth rejected,
   cancelled/discarded/reconnected verification never
   accepts a proof, failed tui-mode save preserves the
   preference, hidden analytics rows never leak.
   Assertions not weakened.  ococ overlap registered
   only; no replacement.  Only occx/lib/tui/ files
   changed; not pushed. *)
let chatwidget_status_usage_clusters =
  [ { upstream_file = "src/multi_agents.rs + src/model_migration.rs";
      upstream_tests = 13; verdict = Consistent;
      occx_check = "unit chatwidget status usage";
      note = "interacted no liveness; escape/existing reject" };
    { upstream_file =
        "src/app_server_session/models_tests.rs + provider/reasoning";
      upstream_tests = 11; verdict = Consistent;
      occx_check = "unit chatwidget status usage";
      note = "no default fallback; scoped discovery gate" };
    { upstream_file =
        "src/permission_discovery_tests.rs + footer/oss/update";
      upstream_tests = 13; verdict = Consistent;
      occx_check = "unit chatwidget status usage";
      note = "cloud sends nothing; bounded discovery" };
    { upstream_file = "src/local_chatgpt_auth.rs + src/recap/recap_tests.rs";
      upstream_tests = 13; verdict = Consistent;
      occx_check = "unit chatwidget status usage";
      note = "api-key rejected; recap window and counts" };
    { upstream_file =
        "src/analytics account/connection/consumer + dot/stream/warning";
      upstream_tests = 13; verdict = Consistent;
      occx_check = "unit chatwidget status usage";
      note = "server plan wins; hidden rows never leak" };
    { upstream_file =
        "src/app/tui_mode_picker_tests.rs + user_verification_requests";
      upstream_tests = 8; verdict = Consistent;
      occx_check = "unit chatwidget status usage";
      note = "failed save preserves; cancelled proof rejected" };
    { upstream_file = "src/analytics_tests.rs";
      upstream_tests = 14; verdict = Consistent;
      occx_check = "unit chatwidget status usage";
      note = "signed credits exact; empty disables details" } ]

let chatwidget_status_usage_mapped_tests =
  List.fold_left (fun acc c -> acc + c.upstream_tests) 0
    chatwidget_status_usage_clusters

let chatwidget_status_usage_blocked_tests = 0
let chatwidget_status_usage_semantic_pins = 27 + 38
let chatwidget_status_usage_snapshot_frozen = 20
let chatwidget_status_usage_live_wired = 0
let chatwidget_status_usage_wiring_debt = 85

let registered_total_after_chatwidget_status_usage =
  registered_total_after_support_round_eight
  + chatwidget_status_usage_mapped_tests
  - chatwidget_status_usage_blocked_tests

let residual_after_chatwidget_status_usage =
  upstream_denominator
  - registered_total_after_chatwidget_status_usage

let chatwidget_status_usage_registry_pin =
  chatwidget_status_usage_mapped_tests = 85
  && List.length chatwidget_status_usage_clusters = 7
  && chatwidget_status_usage_blocked_tests = 0
  && chatwidget_status_usage_semantic_pins = 65
  && chatwidget_status_usage_snapshot_frozen = 20
  && chatwidget_status_usage_semantic_pins
     + chatwidget_status_usage_snapshot_frozen
     = chatwidget_status_usage_mapped_tests
  && chatwidget_status_usage_live_wired = 0
  && chatwidget_status_usage_wiring_debt = 85
  && registered_total_after_chatwidget_status_usage = 6_030
  && residual_after_chatwidget_status_usage = 1_377

(* ---- tui support round 9 line A: app thread/session/
   event/lifecycle remainder (2026-12-27).  Standalone
   on the round-8 integrated base (registered 5,945,
   residual 1,462 of 7,407); parallel round-9 lines must
   not sum standalone figures.  Lion four-way: A 12 +
   B 49 + D 24 + C 0; dual caliber A+B 61 versus D 24.
   Pin/live: 85 pins, live-wired 0, wiring debt
   registered. ---- *)

let app_thread_session_lifecycle_clusters =
  [ { upstream_file =
        "src/app/tests/turn_submission.rs + pagination_completion_tests.rs + browsing_pagination_tests.rs";
      upstream_tests = 17; verdict = Consistent;
      occx_check = "unit app thread session lifecycle";
      note =
        "untrusted/running worktree rejects pre-allocation; \
         misalignment stops queued/goal/fork/side; stale \
         pages preserve current request" };
    { upstream_file =
        "src/app/tests/external_writer_fork_tests.rs + fork_workspace_roots_tests.rs + reasoning_resume_tests.rs + projectless_tests.rs + home_cleanup_tests.rs + transcript_selection.rs";
      upstream_tests = 14; verdict = Consistent;
      occx_check = "unit app thread session lifecycle";
      note =
        "fork never takes source lease; roots preserved; \
         projectless without trust; selection restores \
         backtrack" };
    { upstream_file =
        "src/app/tests/cloud_rows_tests.rs + cloud_feedback_tests.rs + realtime_start.rs + realtime_handoff_e2e.rs";
      upstream_tests = 20; verdict = Consistent;
      occx_check = "unit app thread session lifecycle";
      note =
        "cloud history only after login recheck; archived \
         read-only; rejected voice leaves no capture; \
         private delegated output hidden" };
    { upstream_file =
        "src/app/tests/luna_reserve_recovery_tests.rs + advanced_reasoning_tests.rs + config_toggles_tests.rs + connector_policy.rs";
      upstream_tests = 14; verdict = Consistent;
      occx_check = "unit app thread session lifecycle";
      note =
        "luna needs permission and no blocker, never \
         overrides manual/account; stale connector and \
         toggle completions dropped" };
    { upstream_file =
        "src/app/tests/unavailable_commands_tests.rs + user_verification_routes_tests.rs + command_auth_daybreak_tests.rs + approvals_reviewer_error_tests.rs + mcp_login_tests.rs + quick_dials_tests.rs";
      upstream_tests = 20; verdict = Consistent;
      occx_check = "unit app thread session lifecycle";
      note =
        "cloud shell unavailable without request; \
         discarded-side proof ignored; overlapping login \
         keeps first; failed dial write changes nothing" } ]

let app_thread_session_lifecycle_mapped_tests =
  List.fold_left (fun acc c -> acc + c.upstream_tests) 0
    app_thread_session_lifecycle_clusters

let app_thread_session_lifecycle_blocked_tests = 0
let app_thread_session_lifecycle_semantic_pins = 12 + 49
let app_thread_session_lifecycle_snapshot_frozen = 24
let app_thread_session_lifecycle_live_wired = 0

let registered_total_after_app_thread_session_lifecycle =
  registered_total_after_support_round_eight
  + app_thread_session_lifecycle_mapped_tests
  - app_thread_session_lifecycle_blocked_tests

let residual_after_app_thread_session_lifecycle =
  upstream_denominator
  - registered_total_after_app_thread_session_lifecycle

let app_thread_session_lifecycle_registry_pin =
  app_thread_session_lifecycle_mapped_tests = 85
  && List.length app_thread_session_lifecycle_clusters = 5
  && app_thread_session_lifecycle_blocked_tests = 0
  && app_thread_session_lifecycle_semantic_pins = 61
  && app_thread_session_lifecycle_snapshot_frozen = 24
  && app_thread_session_lifecycle_semantic_pins
     + app_thread_session_lifecycle_snapshot_frozen
     = app_thread_session_lifecycle_mapped_tests
  && app_thread_session_lifecycle_live_wired = 0
  && registered_total_after_app_thread_session_lifecycle
     = 6_030
  && residual_after_app_thread_session_lifecycle = 1_377
(* Round 9 line D: history/transcript/markdown/diff
   rendering remainder, 85 gross = 85 net new on the
   round-8 integrated base (registered 5,945, residual
   1,462): markdown_render_tests 37 + insert_history 33
   + thread_transcript/other_items 3 + transcript_view
   12.  Lion four-way: A39 B30 D16 C0; dual caliber
   A+B 69 versus D 16, never mixed.  Pin/live dual
   count: 85 pins, live-wired 0, wiring debt 85.
   Standalone registered 6,030, residual 1,377;
   parallel round-9 lines must not sum standalone. *)
let history_markdown_transcript_render_clusters =
  [ { upstream_file = "src/markdown_render_tests.rs";
      upstream_tests = 37; verdict = Consistent;
      occx_check = "unit history markdown transcript render";
      note = "list/code/html/table layout; links retained" };
    { upstream_file = "src/insert_history.rs";
      upstream_tests = 33; verdict = Consistent;
      occx_check = "unit history markdown transcript render";
      note = "wrap policies; untrusted controls never emitted" };
    { upstream_file = "src/thread_transcript/other_items_tests.rs";
      upstream_tests = 3; verdict = Consistent;
      occx_check = "unit history markdown transcript render";
      note = "patch outcome and notice projection wording" };
    { upstream_file = "src/transcript_view_tests.rs";
      upstream_tests = 12; verdict = Consistent;
      occx_check = "unit history markdown transcript render";
      note = "separators, paging, disclosure, indicators" } ]

let history_markdown_transcript_render_mapped_tests =
  List.fold_left (fun acc c -> acc + c.upstream_tests) 0
    history_markdown_transcript_render_clusters

let history_markdown_transcript_render_blocked_tests = 0
let history_markdown_transcript_render_semantic_pins = 39 + 30
let history_markdown_transcript_render_snapshot_frozen = 16
let history_markdown_transcript_render_live_wired = 0
let history_markdown_transcript_render_wiring_debt = 85

let registered_total_after_history_markdown_transcript_render =
  registered_total_after_support_round_eight
  + history_markdown_transcript_render_mapped_tests
  - history_markdown_transcript_render_blocked_tests

let residual_after_history_markdown_transcript_render =
  upstream_denominator
  - registered_total_after_history_markdown_transcript_render

let history_markdown_transcript_render_registry_pin =
  history_markdown_transcript_render_mapped_tests = 85
  && List.length history_markdown_transcript_render_clusters = 4
  && history_markdown_transcript_render_blocked_tests = 0
  && history_markdown_transcript_render_semantic_pins = 69
  && history_markdown_transcript_render_snapshot_frozen = 16
  && history_markdown_transcript_render_semantic_pins
     + history_markdown_transcript_render_snapshot_frozen
     = history_markdown_transcript_render_mapped_tests
  && history_markdown_transcript_render_live_wired = 0
  && history_markdown_transcript_render_wiring_debt = 85
  && registered_total_after_history_markdown_transcript_render
     = 6_030
  && residual_after_history_markdown_transcript_render = 1_377

(* ---- tui support round 9 integration (2026-12-27):
   six lines A-F on the round-8 integrated base
   (registered 5,945, residual 1,462 of 7,407):
   A app thread/session/lifecycle 85 + B picker/popup/
   backtrack/pets 84 + C chatwidget status/usage/model/
   activity 85 + D history/markdown/transcript render
   85 + E widgets/clipboard/analytics/sidebar 84 +
   F resume/startup/agents remainder 86 = 509 net new,
   each line checked name by name against every prior
   census, COVERAGE.md and this registry, no overlap
   between lines.  Lion four-way totals: A 138, B 274,
   D snapshot golden 97 (format frozen, state/wording
   pinned, never auto-accepted), C platform blocked 7
   (skip-counted, not fake-cleared).  Dual caliber,
   never mixed: A+B semantic pins 412 versus D 97.
   Pin/live double count: 509 executable pins,
   live-wired 0, wiring debt 509 registered (live
   loops do not yet delegate to the new state
   modules).  Registered 5,945 -> 6,454, residual
   1,462 -> 953. *)
let support_round_nine_net_new = 85 + 84 + 85 + 85 + 84 + 86
let support_round_nine_semantic_pins = 61 + 74 + 65 + 69 + 75 + 68
let support_round_nine_snapshot_frozen = 24 + 10 + 20 + 16 + 9 + 18
let support_round_nine_blocked = 0 + 0 + 0 + 0 + 1 + 6
let support_round_nine_live_wired = 0
let support_round_nine_wiring_debt = support_round_nine_net_new
let registered_total_after_support_round_nine =
  registered_total_after_support_round_eight
  + support_round_nine_net_new
let residual_after_support_round_nine =
  upstream_denominator - registered_total_after_support_round_nine
let support_round_nine_integration_registry_pin =
  support_round_nine_net_new = 509
  && support_round_nine_semantic_pins = 412
  && support_round_nine_snapshot_frozen = 97
  && support_round_nine_semantic_pins
     + support_round_nine_snapshot_frozen
     = support_round_nine_net_new
  && support_round_nine_blocked = 7
  && support_round_nine_live_wired = 0
  && support_round_nine_wiring_debt = 509
  && registered_total_after_support_round_nine = 6_454
  && residual_after_support_round_nine = 953

(* Unit-test surface tui support round 10 line A
   (2026-12-28): app-domain remainder, every
   still-unregistered upstream app test, 76 net new on
   the round-9 base (registered 6,454, residual 953);
   app domain exhausted.  Lion: A 17, B 46, D 13
   snapshot frozen, C 0 blocked (skip count visible).
   Dual caliber: A+B 63 versus D 13.  Pin/live: 76
   pins, live-wired 0, wiring debt 76.  Standalone
   registered 6,530, residual 877; parallel round-10
   lines must not sum standalone figures. *)
let app_remainder_net_new = 76
let app_remainder_semantic_pins = 17 + 46
let app_remainder_snapshot_frozen = 13
let app_remainder_blocked = 0
let app_remainder_live_wired = 0
let app_remainder_wiring_debt = app_remainder_net_new
let registered_total_after_app_remainder =
  registered_total_after_support_round_nine
  + app_remainder_net_new
let residual_after_app_remainder =
  upstream_denominator - registered_total_after_app_remainder
let app_remainder_registry_pin =
  app_remainder_net_new = 76
  && app_remainder_semantic_pins = 63
  && app_remainder_snapshot_frozen = 13
  && app_remainder_semantic_pins
     + app_remainder_snapshot_frozen
     = app_remainder_net_new
  && app_remainder_blocked = 0
  && app_remainder_live_wired = 0
  && app_remainder_wiring_debt = 76
  && registered_total_after_app_remainder = 6_530
  && residual_after_app_remainder = 877

(* Round 10 line D: transcript/render-tree/wrapping/streaming
   rendering remainder, 85 gross = 85 net new on the
   round-9 integrated base (registered 6,454, residual
   953): transcript_view_tests 34 +
   ui_tree_tests 26 + wrapping 10 +
   vt100_history 7 + streaming/code_fence_render 5 +
   streaming/mermaid 3.  Lion four-way: A52 B18 D15 C0;
   dual caliber A+B 70 versus D 15, never mixed.
   Pin/live dual count: 85 pins, live-wired 0, wiring
   debt 85.  Standalone registered 6,539, residual 868;
   parallel round-10 lines must not sum standalone. *)
let transcript_render_tree_streaming_clusters =
  [ { upstream_file = "src/transcript_view_tests.rs";
      upstream_tests = 34; verdict = Consistent;
      occx_check = "unit transcript render tree streaming";
      note = "prepend anchors, beginning waits, groups" };
    { upstream_file = "src/ui_tree_tests.rs";
      upstream_tests = 26; verdict = Consistent;
      occx_check = "unit transcript render tree streaming";
      note = "inline code wrap, clamp, link cells, limits" };
    { upstream_file = "src/wrapping.rs";
      upstream_tests = 10; verdict = Consistent;
      occx_check = "unit transcript render tree streaming";
      note = "indents, hyphen split, wide unicode wrap" };
    { upstream_file = "tests/suite/vt100_history.rs";
      upstream_tests = 7; verdict = Consistent;
      occx_check = "unit transcript render tree streaming";
      note = "scrollback rows, ansi strip, cursor restore" };
    { upstream_file = "src/streaming/code_fence_render_tests.rs";
      upstream_tests = 5; verdict = Consistent;
      occx_check = "unit transcript render tree streaming";
      note = "open fence prefix, highlight limit" };
    { upstream_file = "src/streaming/mermaid_tests.rs";
      upstream_tests = 3; verdict = Consistent;
      occx_check = "unit transcript render tree streaming";
      note = "diagram holdback, raw source preserved" } ]

let transcript_render_tree_streaming_mapped_tests =
  List.fold_left (fun acc c -> acc + c.upstream_tests) 0
    transcript_render_tree_streaming_clusters

let transcript_render_tree_streaming_blocked_tests = 0
let transcript_render_tree_streaming_semantic_pins = 52 + 18
let transcript_render_tree_streaming_snapshot_frozen = 15
let transcript_render_tree_streaming_live_wired = 0
let transcript_render_tree_streaming_wiring_debt = 85

let registered_total_after_transcript_render_tree_streaming =
  registered_total_after_support_round_nine
  + transcript_render_tree_streaming_mapped_tests
  - transcript_render_tree_streaming_blocked_tests

let residual_after_transcript_render_tree_streaming =
  upstream_denominator
  - registered_total_after_transcript_render_tree_streaming

let transcript_render_tree_streaming_registry_pin =
  transcript_render_tree_streaming_mapped_tests = 85
  && List.length transcript_render_tree_streaming_clusters = 6
  && transcript_render_tree_streaming_blocked_tests = 0
  && transcript_render_tree_streaming_semantic_pins = 70
  && transcript_render_tree_streaming_snapshot_frozen = 15
  && transcript_render_tree_streaming_semantic_pins
     + transcript_render_tree_streaming_snapshot_frozen
     = transcript_render_tree_streaming_mapped_tests
  && transcript_render_tree_streaming_live_wired = 0
  && transcript_render_tree_streaming_wiring_debt = 85
  && registered_total_after_transcript_render_tree_streaming
     = 6_539
  && residual_after_transcript_render_tree_streaming = 868

(* ---- tui support round 10 line F (2026-12-28):
   keymap/terminal/theme/statusline/resume/startup
   remainder cluster on the round-9 integrated base
   (registered 6,454, residual 953 of 7,407):
   windows_input_session 12 + focus_palette 12 +
   live_palette 11 + terminal_probe windows 9 +
   windows_key_sequence 9 + tui.rs 6 +
   inline_image_history 5 + owned_screen 5 +
   windows_console 4 + resize_reflow 4 + tui_panic 2 +
   live/startup idle-escape 4 + activation guard 1 +
   updates cache 1 + image cells 1 + notification
   preview 1 + oss startup 1 = 88 gross, all net new,
   checked name by name against COVERAGE.md,
   DIFFERENTIAL_SCAN_VERDICTS.md, every prior census,
   checks module and this registry; blocked 3 PTY-child
   arms skip-counted.  Lion four-way: A pure semantic
   16, B mock IO 60, D snapshot golden 9 (format
   frozen, state/wording pinned, never auto-accepted),
   C platform blocked 3.  Dual caliber, never mixed:
   A+B = 76 versus D = 9.  Pin/live double count: 85
   executable pins, live-wired 0, wiring debt 85
   (live loops do not yet delegate to
   codex_keymap_terminal_startup_remainder_state).
   Standalone registered 6,539, residual 868; parallel
   round-10 lines must not sum standalone figures.
   Fail-open first: unprobed reporting never changed,
   stale palette markers never close newer queries,
   interleaved handoff Enter never submits, ctrl-c at
   trust writes no config, oversized image cells never
   allocate.  Registered deviation: the pre-existing
   activation guard surface in codex_app_info_backend_cli
   models only a 1000ms block window without the
   repeat/release/legacy-bound distinctions pinned
   here; not edited (another line's file), wiring debt
   registered.  Assertions not weakened.  ococ overlap
   registered only; no replacement.  Only occx/lib/tui/
   files changed; not pushed. *)
let keymap_terminal_startup_remainder_clusters =
  [ { upstream_file =
        "src/tui windows input session/console/key sequence";
      upstream_tests = 25; verdict = Consistent;
      occx_check = "unit keymap terminal startup remainder";
      note = "first settings held; rollback retried" };
    { upstream_file =
        "tests/suite focus/live palette + idle escape";
      upstream_tests = 27; verdict = Consistent;
      occx_check = "unit keymap terminal startup remainder";
      note = "stale markers rejected; draft preserved" };
    { upstream_file =
        "src/terminal_capabilities probe windows + tui.rs";
      upstream_tests = 15; verdict = Consistent;
      occx_check = "unit keymap terminal startup remainder";
      note = "records preserved; color decode exact" };
    { upstream_file =
        "src/tui inline image/owned screen + resize reflow";
      upstream_tests = 12; verdict = Consistent;
      occx_check = "unit keymap terminal startup remainder";
      note = "erase before history; composer anchored" };
    { upstream_file =
        "src panic/activation/updates/image/notification/oss";
      upstream_tests = 6; verdict = Consistent;
      occx_check = "unit keymap terminal startup remainder";
      note = "cursor order; guard bounds; cells bounded" } ]

let keymap_terminal_startup_remainder_mapped_tests =
  List.fold_left (fun acc c -> acc + c.upstream_tests) 0
    keymap_terminal_startup_remainder_clusters

let keymap_terminal_startup_remainder_blocked_tests = 3
let keymap_terminal_startup_remainder_semantic_pins = 16 + 60
let keymap_terminal_startup_remainder_snapshot_frozen = 9
let keymap_terminal_startup_remainder_live_wired = 0
let keymap_terminal_startup_remainder_wiring_debt = 85

let registered_total_after_keymap_terminal_startup_remainder =
  registered_total_after_support_round_nine
  + keymap_terminal_startup_remainder_mapped_tests

let residual_after_keymap_terminal_startup_remainder =
  upstream_denominator
  - registered_total_after_keymap_terminal_startup_remainder

let keymap_terminal_startup_remainder_registry_pin =
  keymap_terminal_startup_remainder_mapped_tests = 85
  && List.length keymap_terminal_startup_remainder_clusters
     = 5
  && keymap_terminal_startup_remainder_blocked_tests = 3
  && keymap_terminal_startup_remainder_semantic_pins = 76
  && keymap_terminal_startup_remainder_snapshot_frozen = 9
  && keymap_terminal_startup_remainder_semantic_pins
     + keymap_terminal_startup_remainder_snapshot_frozen
     = keymap_terminal_startup_remainder_mapped_tests
  && keymap_terminal_startup_remainder_live_wired = 0
  && keymap_terminal_startup_remainder_wiring_debt = 85
  && registered_total_after_keymap_terminal_startup_remainder
     = 6_539
  && residual_after_keymap_terminal_startup_remainder = 868

(* Unit-test surface tui support round 10 line E
   (2026-12-28): widgets/analytics/ui-tree/top-level
   misc remainder, 85 gross = 84 net new + 1 C blocked
   on the round-9 base (registered 6,454, residual
   953).  Lion: A 22, B 40, D 22 snapshot frozen,
   C 1 blocked (ignored react-input export, skip
   counted visible).  Dual caliber: A+B 62 versus
   D 22.  Pin/live: 84 pins, live-wired 0, wiring
   debt 84.  Standalone registered 6,538, residual
   869; parallel round-10 lines must not sum
   standalone figures. *)
let widgets_analytics_ui_tree_misc_net_new = 84
let widgets_analytics_ui_tree_misc_semantic_pins = 22 + 40
let widgets_analytics_ui_tree_misc_snapshot_frozen = 22
let widgets_analytics_ui_tree_misc_blocked = 1
let widgets_analytics_ui_tree_misc_live_wired = 0
let widgets_analytics_ui_tree_misc_wiring_debt =
  widgets_analytics_ui_tree_misc_net_new
let registered_total_after_widgets_analytics_ui_tree_misc =
  registered_total_after_support_round_nine
  + widgets_analytics_ui_tree_misc_net_new
let residual_after_widgets_analytics_ui_tree_misc =
  upstream_denominator
  - registered_total_after_widgets_analytics_ui_tree_misc
let widgets_analytics_ui_tree_misc_registry_pin =
  widgets_analytics_ui_tree_misc_net_new = 84
  && widgets_analytics_ui_tree_misc_semantic_pins = 62
  && widgets_analytics_ui_tree_misc_snapshot_frozen = 22
  && widgets_analytics_ui_tree_misc_semantic_pins
     + widgets_analytics_ui_tree_misc_snapshot_frozen
     = widgets_analytics_ui_tree_misc_net_new
  && widgets_analytics_ui_tree_misc_blocked = 1
  && widgets_analytics_ui_tree_misc_live_wired = 0
  && widgets_analytics_ui_tree_misc_wiring_debt = 84
  && registered_total_after_widgets_analytics_ui_tree_misc = 6_538
  && residual_after_widgets_analytics_ui_tree_misc = 869

(* ---- tui support round 10 line B (2026-12-28):
   overlay/menu/mention popup-adjacent remainder on the
   round-9 integrated base (registered 6,454, residual
   953 of 7,407).  bottom_pane proper verified census-
   and pin-complete in round 9 line B; this line claims
   the adjacent unregistered overlay/menu/mention/
   question popup surfaces: pager overlay 32 + daemon
   menu 4 + chooser hover 1 + plugin catalog 1 +
   tui-mode picker 1 + IDE-context prompt 7 + connector/
   plugin mentions 4 + experimental features 3 +
   notifications 4 + async question replies 5 +
   assistant directives 6 + app command 2 + goal
   display 2 + motion 2 + permission shortcuts 2 + copy
   mode 1 + right-click paste 1 + marketplace upgrade 1
   + security setup 2 + warnings overlay 4 = 85 gross,
   all net new, checked name by name against COVERAGE.md,
   DIFFERENTIAL_SCAN_VERDICTS.md and every prior census/
   checks module.  Lion four-way: A pure semantic 51,
   B mock IO 18, D snapshot golden 16 (format frozen,
   state/wording pinned, never auto-accepted), C
   platform blocked 0.  Dual caliber, never mixed:
   A+B 69 versus D 16; 69 + 16 = 85 net.  Pin/live dual
   count: 85 executable pins, live-wired 0 (registered
   unwired gap: live loops do not yet delegate to
   codex_overlay_menu_mention_popup_state; wiring debt
   balance 85).  Standalone registered 6,539, residual
   868; parallel round-10 lines must not sum standalone
   figures. *)
let overlay_menu_mention_popup_clusters =
  [ { upstream_file = "src/pager_overlay transcript/mod/scrolling tests";
      upstream_tests = 32; verdict = Consistent;
      occx_check = "unit overlay menu mention popup";
      note = "stale copy results ignored; live tail kept" };
    { upstream_file = "src/app daemon_menu/chooser/plugin_catalog/tui_mode_picker";
      upstream_tests = 7; verdict = Consistent;
      occx_check = "unit overlay menu mention popup";
      note = "managed policy removes update actions" };
    { upstream_file = "src/ide_context/prompt.rs";
      upstream_tests = 7; verdict = Consistent;
      occx_check = "unit overlay menu mention popup";
      note = "selection/tab caps; delimiter shifts elements" };
    { upstream_file = "src/app connector/plugin mentions + experimental features";
      upstream_tests = 7; verdict = Consistent;
      occx_check = "unit overlay menu mention popup";
      note = "disabled/uninstalled never mentionable" };
    { upstream_file = "src/notifications + async question replies";
      upstream_tests = 9; verdict = Consistent;
      occx_check = "unit overlay menu mention popup";
      note = "malformed envelopes stay ordinary text" };
    { upstream_file = "src/assistant_directives + app_command + goal + motion";
      upstream_tests = 12; verdict = Consistent;
      occx_check = "unit overlay menu mention popup";
      note = "budget fails closed; diagnostics redacted" };
    { upstream_file = "src/app permission/copy/paste/marketplace/security/warnings";
      upstream_tests = 11; verdict = Consistent;
      occx_check = "unit overlay menu mention popup";
      note = "rejections and stale notices leave state" } ]

let overlay_menu_mention_popup_mapped_tests =
  List.fold_left (fun acc c -> acc + c.upstream_tests) 0
    overlay_menu_mention_popup_clusters

let overlay_menu_mention_popup_blocked_tests = 0
let overlay_menu_mention_popup_semantic_pins = 51 + 18
let overlay_menu_mention_popup_snapshot_frozen = 16
let overlay_menu_mention_popup_live_wired = 0
let overlay_menu_mention_popup_wiring_debt = 85

let registered_total_after_overlay_menu_mention_popup =
  registered_total_after_support_round_nine
  + overlay_menu_mention_popup_mapped_tests
  - overlay_menu_mention_popup_blocked_tests

let residual_after_overlay_menu_mention_popup =
  upstream_denominator
  - registered_total_after_overlay_menu_mention_popup

let overlay_menu_mention_popup_registry_pin =
  overlay_menu_mention_popup_mapped_tests = 85
  && List.length overlay_menu_mention_popup_clusters = 7
  && overlay_menu_mention_popup_blocked_tests = 0
  && overlay_menu_mention_popup_semantic_pins = 69
  && overlay_menu_mention_popup_snapshot_frozen = 16
  && overlay_menu_mention_popup_semantic_pins
     + overlay_menu_mention_popup_snapshot_frozen
     + overlay_menu_mention_popup_blocked_tests
     = overlay_menu_mention_popup_mapped_tests
  && overlay_menu_mention_popup_live_wired = 0
  && overlay_menu_mention_popup_wiring_debt = 85
  && registered_total_after_overlay_menu_mention_popup
     = 6_539
  && residual_after_overlay_menu_mention_popup = 868

(* ---- tui support round 10 line C: chatwidget
   remainder (2026-12-28).  Chatwidget directory
   exhausted except status_state 2; adjacent remainder
   daybreak 4 + dot 20 + ide_context 10 +
   managed_worktree 1 + session_lock 1 + streaming 14 +
   system_sleep 7 + workspace_messages 2 +
   app_server_session 26 = 87 gross, 85 net new, 2
   platform-blocked (windows pipe, macOS session lock),
   checked name by name against COVERAGE.md,
   DIFFERENTIAL_SCAN_VERDICTS.md, every prior census,
   checks module and this registry, including parallel
   round-10 lines in the shared tree (26 first-selected
   names dropped on B/D overlap, replaced by
   app_server_session).  Lion four-way: A 23, B 41,
   D 21 (format frozen, state/wording pinned, never
   auto-accepted), C 2 skip-counted.  Dual caliber,
   never mixed: A+B 64 versus D 21.  Pin/live: 85 pins,
   live-wired 0, wiring debt 85.  Standalone registered
   6,539, residual 868; parallel round-10 lines must
   not sum standalone figures.  Fail-open first:
   different login/viewer never reuses a room, download
   credentials scoped to backend content, unsafe socket
   parent rejected, missing network rules grant nothing,
   stale sleep/cursor results rejected, side chats
   never request daybreak.  Assertions not weakened.
   ococ overlap registered only; no replacement.  Only
   occx/lib/tui/ files changed; not pushed. *)
let chatwidget_dot_ide_streaming_clusters =
  [ { upstream_file =
        "src/chatwidget/status_state.rs + src/daybreak_tests.rs";
      upstream_tests = 6; verdict = Consistent;
      occx_check = "unit chatwidget dot ide streaming";
      note = "guardian aggregate; side chat never daybreak" };
    { upstream_file = "src/dot dot/irc/transport/upload tests";
      upstream_tests = 20; verdict = Consistent;
      occx_check = "unit chatwidget dot ide streaming";
      note = "login/viewer room binding; scoped downloads" };
    { upstream_file =
        "src/ide_context ipc/windows_pipe + src/ide_context.rs";
      upstream_tests = 9; verdict = Consistent;
      occx_check = "unit chatwidget dot ide streaming";
      note = "primary socket first; unsafe parent rejected" };
    { upstream_file =
        "src/managed_worktree + session_lock + workspace_messages";
      upstream_tests = 3; verdict = Consistent;
      occx_check = "unit chatwidget dot ide streaming";
      note = "namespace conflict; first non-empty headline" };
    { upstream_file = "src/streaming fence/math/mod/preferences";
      upstream_tests = 14; verdict = Consistent;
      occx_check = "unit chatwidget dot ide streaming";
      note = "possible closer canonical; drain clamps" };
    { upstream_file = "src/system_sleep linux/macos tests";
      upstream_tests = 7; verdict = Consistent;
      occx_check = "unit chatwidget dot ide streaming";
      note = "voice-only subscribe; stale result rejected" };
    { upstream_file = "src/app_server_session remainder tests";
      upstream_tests = 26; verdict = Consistent;
      occx_check = "unit chatwidget dot ide streaming";
      note = "missing rules grant nothing; cursor rejects repeat" } ]

let chatwidget_dot_ide_streaming_mapped_tests =
  List.fold_left (fun acc c -> acc + c.upstream_tests) 0
    chatwidget_dot_ide_streaming_clusters

let chatwidget_dot_ide_streaming_blocked_tests = 2
let chatwidget_dot_ide_streaming_semantic_pins = 23 + 41
let chatwidget_dot_ide_streaming_snapshot_frozen = 21
let chatwidget_dot_ide_streaming_live_wired = 0
let chatwidget_dot_ide_streaming_wiring_debt = 85

let registered_total_after_chatwidget_dot_ide_streaming =
  registered_total_after_support_round_nine
  + chatwidget_dot_ide_streaming_mapped_tests

let residual_after_chatwidget_dot_ide_streaming =
  upstream_denominator
  - registered_total_after_chatwidget_dot_ide_streaming

let chatwidget_dot_ide_streaming_registry_pin =
  chatwidget_dot_ide_streaming_mapped_tests = 85
  && List.length chatwidget_dot_ide_streaming_clusters = 7
  && chatwidget_dot_ide_streaming_blocked_tests = 2
  && chatwidget_dot_ide_streaming_semantic_pins = 64
  && chatwidget_dot_ide_streaming_snapshot_frozen = 21
  && chatwidget_dot_ide_streaming_semantic_pins
     + chatwidget_dot_ide_streaming_snapshot_frozen
     = chatwidget_dot_ide_streaming_mapped_tests
  && chatwidget_dot_ide_streaming_live_wired = 0
  && chatwidget_dot_ide_streaming_wiring_debt = 85
  && registered_total_after_chatwidget_dot_ide_streaming = 6_539
  && residual_after_chatwidget_dot_ide_streaming = 868

(* Support round 10 integration: lines A-F gross net claims
   76+85+85+85+84+85=500, but name-level union across the six
   censuses found 42 duplicate names claimed by two lines
   (A/B 26, B/E 13, B/F 1, E/F 2), so unified net new is
   458, never the summed standalone figures. *)
let support_round_ten_claimed_net_new = 76 + 85 + 85 + 85 + 84 + 85
let support_round_ten_duplicate_names = 42
let support_round_ten_net_new =
  support_round_ten_claimed_net_new
  - support_round_ten_duplicate_names
let support_round_ten_semantic_pins = 372
let support_round_ten_snapshot_frozen = 86
let support_round_ten_blocked = 6
let support_round_ten_live_wired = 0
let registered_total_after_support_round_ten =
  registered_total_after_support_round_nine
  + support_round_ten_net_new
let residual_after_support_round_ten =
  upstream_denominator - registered_total_after_support_round_ten
let support_round_ten_integration_registry_pin =
  support_round_ten_claimed_net_new = 500
  && support_round_ten_net_new = 458
  && support_round_ten_semantic_pins
     + support_round_ten_snapshot_frozen
     = support_round_ten_net_new
  && support_round_ten_blocked = 6
  && support_round_ten_live_wired = 0
  && registered_total_after_support_round_ten = 6_912
  && residual_after_support_round_ten = 495

(* Support round 11 line A: app/agents/onboarding census
   found 0 unregistered names (app/** 1,409, src/app*.rs
   64, multi_agents* 7, onboarding/** 49, all registered;
   no duplicate-name instances in cluster).  Net new 0,
   A+B 0 versus D 0, C 0 skip-counted, pin/live 0/0,
   wiring debt added 0.  Registered total and residual
   unchanged standalone: 6,912 / 495.  Name-level
   unregistered src-wide is 122 + 19 in tests/, which
   does not reconcile with accounting residual 495;
   flagged for integration, not filled by re-claims. *)
let support_round_eleven_a_net_new = 0
let support_round_eleven_a_semantic_pins = 0
let support_round_eleven_a_snapshot_frozen = 0
let support_round_eleven_a_blocked = 0
let support_round_eleven_a_live_wired = 0
let support_round_eleven_a_wiring_debt = 0
let support_round_eleven_a_registry_pin =
  support_round_eleven_a_net_new = 0
  && support_round_eleven_a_semantic_pins
     + support_round_eleven_a_snapshot_frozen
     = support_round_eleven_a_net_new
  && support_round_eleven_a_blocked = 0
  && support_round_eleven_a_live_wired = 0
  && support_round_eleven_a_wiring_debt = 0
  && registered_total_after_support_round_ten = 6_912
  && residual_after_support_round_ten = 495
(* Support round 11 line C: chatwidget census audit.
   Name-by-name comparison of all 1,473 upstream
   src/chatwidget tests (plus 73 src/status* supplement
   tests; no src/usage* files exist upstream) against
   every prior unit-test census and every quoted name
   under occx/lib/tui found 0 unregistered names: the
   assigned cluster is exhausted, so this line claims
   net new 0 rather than repeating round 10 duplicate
   claims.  A+B semantic 0 versus D snapshot 0, C
   blocked 0, pin/live 0/0, wiring debt 0.  See
   codex_unit_test_chatwidget_exhaustion_census. *)
let support_round_eleven_c_net_new = 0
let support_round_eleven_c_semantic_pins = 0
let support_round_eleven_c_snapshot_frozen = 0
let support_round_eleven_c_blocked = 0
let support_round_eleven_c_live_wired = 0
let support_round_eleven_c_wiring_debt = 0
let registered_total_after_support_round_eleven_c =
  registered_total_after_support_round_ten
  + support_round_eleven_c_net_new
let residual_after_support_round_eleven_c =
  upstream_denominator
  - registered_total_after_support_round_eleven_c
let support_round_eleven_c_registry_pin =
  support_round_eleven_c_net_new = 0
  && support_round_eleven_c_semantic_pins
     + support_round_eleven_c_snapshot_frozen
     = support_round_eleven_c_net_new
  && support_round_eleven_c_blocked = 0
  && support_round_eleven_c_live_wired = 0
  && support_round_eleven_c_wiring_debt = 0
  && registered_total_after_support_round_eleven_c
     = 6_912
  && residual_after_support_round_eleven_c = 495
(* Support round 11 line F exhaustion census
   (2026-12-28): assigned src/keymap* (209 tests),
   src/terminal* (127), src/theme* (10) and
   src/statusline* (16) = 362 upstream tests, plus the
   authorised adjacent fallback src/clipboard* (68)
   and src/analytics* (153) = 221, total surveyed 583.
   Every name was checked against this registry, the
   tui selftest, every prior census and checks module,
   COVERAGE.md and DIFFERENTIAL_SCAN_VERDICTS.md: all
   583 are already name-registered by earlier rounds,
   so net new is 0 and no name is re-claimed (round-10
   duplicate-claim lesson).  Lion four-way: A 0, B 0,
   D 0, C 0.  Dual caliber: A+B 0 versus D 0.
   Pin/live 0/0, wiring debt 0 for this line.
   Standalone registered/residual unchanged at
   6,912 / 495; the residual lies outside this
   mutually exclusive cluster and its authorised
   fallback.  Detail in
   codex_unit_test_keymap_terminal_theme_statusline_exhaustion_census. *)
let support_round_eleven_f_surveyed = 362 + 68 + 153
let support_round_eleven_f_already_registered = 583
let support_round_eleven_f_net_new = 0
let support_round_eleven_f_semantic_pins = 0
let support_round_eleven_f_snapshot_frozen = 0
let support_round_eleven_f_blocked = 0
let support_round_eleven_f_live_wired = 0
let support_round_eleven_f_wiring_debt = 0
let support_round_eleven_f_exhaustion_registry_pin =
  support_round_eleven_f_surveyed = 583
  && support_round_eleven_f_already_registered
     = support_round_eleven_f_surveyed
  && support_round_eleven_f_net_new = 0
  && support_round_eleven_f_semantic_pins
     + support_round_eleven_f_snapshot_frozen
     = support_round_eleven_f_net_new
  && support_round_eleven_f_blocked = 0
  && support_round_eleven_f_live_wired = 0
  && support_round_eleven_f_wiring_debt = 0
  && registered_total_after_support_round_ten = 6_912
  && residual_after_support_round_ten = 495
(* ---- tui support round 11 line B: bottom_pane pin
   gap + adjacent unregistered (2026-12-28).  Census:
   bottom_pane 1,293/1,293 and pager* 32/32 already
   name-registered somewhere in occx/lib/tui, no
   src/popups* upstream, so strictly unregistered in
   cluster = 0.  Claimed instead, documented: 41
   bottom_pane names with no executable pin in any
   *_checks module (elicitation form 23, composer
   history 16, large paste 1, request-input resolved
   1; resolved name occurs twice upstream) plus 29
   truly unregistered adjacent names (reactive 2,
   highlight 1, session logs 4, wrapping reuse 2,
   manager dependency 1, suite 18, pets frames 1)
   = 70.  Lion: A pure semantic 30, B mock IO 33,
   D snapshot frozen 7 (state/wording pinned, never
   auto-accepted), C platform blocked 0.  Dual
   caliber A+B 63 versus D 7, never mixed.  Pin/live
   70/0, wiring debt 70 (live loops do not yet
   delegate to codex_bottom_pane_gap_state).
   Standalone registered 6,982, residual 425;
   parallel round-11 lines must not sum standalone
   figures. *)
let bottom_pane_gap_clusters =
  [ { upstream_file = "src/bottom_pane/mcp_server_elicitation.rs";
      upstream_tests = 23; verdict = Consistent;
      occx_check = "unit bottom pane gap";
      note = "stale batch and out-of-bounds fail closed" };
    { upstream_file =
        "src/bottom_pane/chat_composer_history + search_batch";
      upstream_tests = 16; verdict = Consistent;
      occx_check = "unit bottom pane gap";
      note = "dedup, mention gate, bounded retries" };
    { upstream_file =
        "src/bottom_pane/chat_composer + request_user_input";
      upstream_tests = 2; verdict = Consistent;
      occx_check = "unit bottom pane gap";
      note = "paste numbering reuse; resolved dismiss" };
    { upstream_file =
        "src/reactive + render + session_logs + wrapping_reuse";
      upstream_tests = 9; verdict = Consistent;
      occx_check = "unit bottom pane gap";
      note = "superseded errors hidden; links not followed" };
    { upstream_file = "tests suite adjacent + manager + pets frames";
      upstream_tests = 20; verdict = Consistent;
      occx_check = "unit bottom pane gap";
      note = "daemon fallback embedded; trust gates task" } ]

let bottom_pane_gap_mapped_tests =
  List.fold_left (fun acc c -> acc + c.upstream_tests) 0
    bottom_pane_gap_clusters

let bottom_pane_gap_blocked_tests = 0
let bottom_pane_gap_semantic_pins = 30 + 33
let bottom_pane_gap_snapshot_frozen = 7
let bottom_pane_gap_live_wired = 0
let bottom_pane_gap_wiring_debt = 70

let registered_total_after_bottom_pane_gap =
  registered_total_after_support_round_ten
  + bottom_pane_gap_mapped_tests

let residual_after_bottom_pane_gap =
  upstream_denominator - registered_total_after_bottom_pane_gap

let bottom_pane_gap_registry_pin =
  bottom_pane_gap_mapped_tests = 70
  && List.length bottom_pane_gap_clusters = 5
  && bottom_pane_gap_blocked_tests = 0
  && bottom_pane_gap_semantic_pins = 63
  && bottom_pane_gap_snapshot_frozen = 7
  && bottom_pane_gap_semantic_pins
     + bottom_pane_gap_snapshot_frozen
     = bottom_pane_gap_mapped_tests
  && bottom_pane_gap_live_wired = 0
  && bottom_pane_gap_wiring_debt = 70
  && registered_total_after_bottom_pane_gap = 6_982
  && residual_after_bottom_pane_gap = 425
(* ---- tui support round 11 line D: ui-tree layout/badge
   remainder (2026-12-28).  Assigned history_cell +
   transcript* cluster and diff*/exec_cell fallback were
   name-by-name exhausted at c6f43ba2 (0 unregistered in
   each against this registry, the selftest and every
   prior census/checks module), so this line supplements
   from the adjacent render-tree remainder
   src/ui_tree_tests.rs (89 unregistered of 115, same
   cluster as round-10 line D), first 72 in file order,
   17 left.  Lion four-way: A 35, B 23, D 14 (format
   frozen, state/wording pinned, never auto-accepted),
   C 0 skip-counted.  Dual caliber, never mixed: A+B 58
   versus D 14.  Pin/live: 72 pins, live-wired 0, wiring
   debt 72.  Standalone registered 6,912 -> 6,984,
   residual 495 -> 423; parallel round-11 lines must not
   sum standalone figures, and integration should
   re-derive name by name (only 126 upstream names appear
   in no tui module, so the arithmetic residual overstates
   the name-level pool).  Fail-open first: terminal
   commands stripped, invalid colors/props/spacer/badge
   shapes reject, links require unanimous destinations,
   clipping never splits a wide glyph or a whole badge.
   Assertions not weakened.  ococ overlap registered
   only; no replacement.  Only occx/lib/tui/ files
   changed; not pushed. *)
let ui_tree_layout_badge_clusters =
  [ { upstream_file = "src/ui_tree_tests.rs layout/justify/wrap";
      upstream_tests = 40; verdict = Consistent;
      occx_check = "unit ui tree layout badge";
      note = "between rounds to nearest cell; gaps only between bands" };
    { upstream_file = "src/ui_tree_tests.rs spacer/badge/list";
      upstream_tests = 32; verdict = Consistent;
      occx_check = "unit ui tree layout badge";
      note = "spacer empty leaf; badge whole or marker; list hang indent" } ]

let ui_tree_layout_badge_mapped_tests =
  List.fold_left (fun acc c -> acc + c.upstream_tests) 0
    ui_tree_layout_badge_clusters

let ui_tree_layout_badge_blocked_tests = 0
let ui_tree_layout_badge_semantic_pins = 35 + 23
let ui_tree_layout_badge_snapshot_frozen = 14
let ui_tree_layout_badge_live_wired = 0
let ui_tree_layout_badge_wiring_debt = 72

let registered_total_after_ui_tree_layout_badge =
  registered_total_after_support_round_ten
  + ui_tree_layout_badge_mapped_tests

let residual_after_ui_tree_layout_badge =
  upstream_denominator
  - registered_total_after_ui_tree_layout_badge

let ui_tree_layout_badge_registry_pin =
  ui_tree_layout_badge_mapped_tests = 72
  && List.length ui_tree_layout_badge_clusters = 2
  && ui_tree_layout_badge_blocked_tests = 0
  && ui_tree_layout_badge_semantic_pins = 58
  && ui_tree_layout_badge_snapshot_frozen = 14
  && ui_tree_layout_badge_semantic_pins
     + ui_tree_layout_badge_snapshot_frozen
     = ui_tree_layout_badge_mapped_tests
  && ui_tree_layout_badge_live_wired = 0
  && ui_tree_layout_badge_wiring_debt = 72
  && registered_total_after_ui_tree_layout_badge = 6_984
  && residual_after_ui_tree_layout_badge = 423
(* Support round 11 line E: markdown/render/widgets/
   text remainder (2026-12-28).  Assigned cluster
   (markdown files, render/, widgets/ absent upstream,
   text files) plus streaming/highlight adjacent census:
   458 names, 457 already registered, only
   highlight_model 1 unregistered; expanded to the
   nearest unregistered render/widget/text remainder
   ui_tree_tests 67 + wrapping_reuse 2 = 70 gross =
   70 net new, checked name by name against every
   prior census, checks module and this registry.
   Lion four-way: A 50, B 6, D 14 (format frozen,
   state/wording pinned, never auto-accepted), C 0.
   Dual caliber, never mixed: A+B 56 versus D 14.
   Pin/live: 70 pins, live-wired 0, wiring debt 70.
   Standalone registered 6,982, residual 425;
   parallel round-11 lines must not sum standalone
   figures.  Fail-open first: invalid colors,
   weights, wrap/justify and spacer/badge children
   rejected, terminal commands stripped, grapheme
   links require unanimity, invalid custom themes
   warn and resolve to nothing.  Assertions not
   weakened.  ococ overlap registered only; no
   replacement.  Only occx/lib/tui/ files changed;
   not pushed. *)
let markdown_render_widgets_text_clusters =
  [ { upstream_file = "src/render/highlight_model_tests.rs";
      upstream_tests = 1; verdict = Consistent;
      occx_check = "unit markdown render widgets text";
      note = "custom precedence; invalid file warns" };
    { upstream_file = "src/wrapping_reuse_tests.rs";
      upstream_tests = 2; verdict = Consistent;
      occx_check = "unit markdown render widgets text";
      note = "separator reprocesses; reuse ranges" };
    { upstream_file = "src/ui_tree_tests.rs";
      upstream_tests = 67; verdict = Consistent;
      occx_check = "unit markdown render widgets text";
      note = "color/gap/justify/spacer/badge remainder" } ]

let markdown_render_widgets_text_mapped_tests =
  List.fold_left (fun acc c -> acc + c.upstream_tests) 0
    markdown_render_widgets_text_clusters

let markdown_render_widgets_text_blocked_tests = 0
let markdown_render_widgets_text_semantic_pins = 50 + 6
let markdown_render_widgets_text_snapshot_frozen = 14
let markdown_render_widgets_text_live_wired = 0
let markdown_render_widgets_text_wiring_debt = 70

let registered_total_after_markdown_render_widgets_text =
  registered_total_after_support_round_ten
  + markdown_render_widgets_text_mapped_tests

let residual_after_markdown_render_widgets_text =
  upstream_denominator
  - registered_total_after_markdown_render_widgets_text

let markdown_render_widgets_text_registry_pin =
  markdown_render_widgets_text_mapped_tests = 70
  && List.length markdown_render_widgets_text_clusters = 3
  && markdown_render_widgets_text_blocked_tests = 0
  && markdown_render_widgets_text_semantic_pins = 56
  && markdown_render_widgets_text_snapshot_frozen = 14
  && markdown_render_widgets_text_semantic_pins
     + markdown_render_widgets_text_snapshot_frozen
     = markdown_render_widgets_text_mapped_tests
  && markdown_render_widgets_text_live_wired = 0
  && markdown_render_widgets_text_wiring_debt = 70
  && registered_total_after_markdown_render_widgets_text = 6_982
  && residual_after_markdown_render_widgets_text = 425
(* Support round 11 line G (provider supporting tui):
   top-level misc remainder, 70 net new name-checked
   against all prior censuses/checks/verdicts (table_detect
   12 already counted, not re-claimed; ui_tree remaining
   39 left for later lines).  A+B 29 vs D 41 dual caliber,
   C 0, live-wired 0 wiring debt 70.  No true diff found:
   sixel pins run the existing pager surface and hold;
   other pins encode upstream semantics in the new state
   module without a live caller, registered as debt. *)
let top_misc_pets_ui_tree_clusters =
  [ { upstream_file = "src/pets (frames/image_protocol/sixel)";
      upstream_tests = 13; verdict = Consistent;
      occx_check = "unit top misc pets ui tree prepare_png*";
      note = "kitty chunking/tmux wrap/protocol parse; auto-in-tmux unsupported; sixel exact bytes via pager surface" };
    { upstream_file = "src/reactive/edits_tests.rs";
      upstream_tests = 2; verdict = Consistent;
      occx_check = "unit top misc pets ui tree superseded*";
      note = "superseded errors hidden; latest error rolls back to server-updated confirmed" };
    { upstream_file = "src/session_logs/files_tests.rs";
      upstream_tests = 4; verdict = Consistent;
      occx_check = "unit top misc pets ui tree cleanup*";
      note = "last-activity expiry both files; failed rotation keeps pair; 0o700 new root; feedback no links" };
    { upstream_file = "src/wrapping_reuse_tests.rs";
      upstream_tests = 2; verdict = Consistent;
      occx_check = "unit top misc pets ui tree custom_word*";
      note = "separator reprocesses remainder with source ranges; first-fit equals generic" };
    { upstream_file = "src/ui_tree_tests.rs (596-1669)";
      upstream_tests = 49; verdict = Consistent;
      occx_check = "unit top misc pets ui tree directly*";
      note = "color contract, sanitize, grapheme links, col/row gaps, justify/clamp painted rows D-frozen" } ]

let top_misc_pets_ui_tree_mapped_tests =
  List.fold_left (fun acc c -> acc + c.upstream_tests) 0
    top_misc_pets_ui_tree_clusters

let top_misc_pets_ui_tree_blocked_tests = 0
let top_misc_pets_ui_tree_semantic_pins = 17 + 12
let top_misc_pets_ui_tree_snapshot_frozen = 41
let top_misc_pets_ui_tree_live_wired = 0
let top_misc_pets_ui_tree_wiring_debt = 70

let registered_total_after_top_misc_pets_ui_tree =
  registered_total_after_support_round_ten
  + top_misc_pets_ui_tree_mapped_tests

let residual_after_top_misc_pets_ui_tree =
  upstream_denominator
  - registered_total_after_top_misc_pets_ui_tree

let top_misc_pets_ui_tree_registry_pin =
  top_misc_pets_ui_tree_mapped_tests = 70
  && List.length top_misc_pets_ui_tree_clusters = 5
  && top_misc_pets_ui_tree_blocked_tests = 0
  && top_misc_pets_ui_tree_semantic_pins = 29
  && top_misc_pets_ui_tree_snapshot_frozen = 41
  && top_misc_pets_ui_tree_semantic_pins
     + top_misc_pets_ui_tree_snapshot_frozen
     = top_misc_pets_ui_tree_mapped_tests
  && top_misc_pets_ui_tree_live_wired = 0
  && top_misc_pets_ui_tree_wiring_debt = 70
  && registered_total_after_top_misc_pets_ui_tree = 6_982
  && residual_after_top_misc_pets_ui_tree = 425

(* Support round 11 integration: A/C/F clusters exhausted (0 net
   new, census-pinned). B/D/E/G claimed 70+72+70+70=282 gross,
   but name-level union across the four censuses is 153 unique
   names, of which 41 were already registered before the round
   (B bottom_pane pin-gap names), so unified truly-new names
   are 112, never the summed standalone figures. Arithmetic
   registry 6912+112=7024, residual 495-112=383. Name-level
   caliber separately: upstream tui test names absent from the
   census/checks/verdicts/selftest corpus fell 137 -> 29
   (ui_tree_tests 17 + table_detect 12; table_detect names were
   counted in earlier verdicts arithmetic, hence the caliber
   gap). The arithmetic residual is inflated by early
   count-only rounds; do not fill it by re-claiming. *)
let support_round_eleven_claimed_net_new = 70 + 72 + 70 + 70
let support_round_eleven_unique_claimed_names = 153
let support_round_eleven_already_registered_names = 41
let support_round_eleven_net_new_names =
  support_round_eleven_unique_claimed_names
  - support_round_eleven_already_registered_names
let support_round_eleven_gross_semantic_pins = 63 + 58 + 56 + 29
let support_round_eleven_gross_snapshot_frozen = 7 + 14 + 14 + 41
let support_round_eleven_blocked = 0
let support_round_eleven_live_wired = 0
let support_round_eleven_wiring_debt = 282
let registered_total_after_support_round_eleven =
  registered_total_after_support_round_ten
  + support_round_eleven_net_new_names
let residual_after_support_round_eleven =
  upstream_denominator - registered_total_after_support_round_eleven
let support_round_eleven_name_level_unregistered_before = 137
let support_round_eleven_name_level_unregistered_after = 29
let support_round_eleven_integration_registry_pin =
  support_round_eleven_claimed_net_new = 282
  && support_round_eleven_net_new_names = 112
  && support_round_eleven_gross_semantic_pins
     + support_round_eleven_gross_snapshot_frozen
     = support_round_eleven_claimed_net_new
  && support_round_eleven_blocked = 0
  && support_round_eleven_live_wired = 0
  && registered_total_after_support_round_eleven = 7_024
  && residual_after_support_round_eleven = 383
  && support_round_eleven_name_level_unregistered_after = 29
(* ---- occx close-out line A: tui name-level 29 -> 0
   (2026-12-28).  The last name-unregistered pool was
   ui_tree_tests tail 17 + table_detect 12.  The halves
   differ arithmetically and are kept distinct: the
   table_detect 12 were already counted in earlier
   verdicts arithmetic (executable body-transcription
   pins existed, names never unit-registered), so they
   add 0 to the arithmetic ledger; the ui_tree 17 were
   in neither ledger.  Per lion dual-ledger rule the
   old arithmetic sequence freezes unrevised at
   registered 7,024 / residual 383: this round does
   not revise it, the 17 count only in the new
   name-level sequence.
   Lion four-way: A 21 (ui_tree 9 + table 12), B 0,
   D 8 (painted list/icon rows frozen, state/wording
   pinned, never auto-accepted), C 0.  Dual caliber
   A+B 21 versus D 8, never mixed.  Pin/live 29/0;
   new wiring debt 17 (ui-tree state module has no
   live caller); table wiring debt pre-dates this
   round and is not re-counted.  Fail-open first:
   unknown markers, unsupported icon names, non-empty
   icon children, positional props/element arrays and
   duplicate fields truly reject, node cap rejects at
   257.  True deviation caught and fixed: the round-11
   line D pin capped ui-tree nodes at 127; upstream
   decode.rs caps at 256 (128 items = 257 rejects,
   85 badges = 256 parses) -- state and its pin
   corrected to 256/257, assertion not weakened.
   DUAL-LEDGER BRIDGE (lion): the old arithmetic
   sequence is sealed here.  The bridge line
   383 = 29 + 354 is kept as one sealed bucket: 383
   was the arithmetic residual, 29 the name-level
   unregistered count, and 354 the arithmetic-only
   inflation from early count-only rounds.  The 354
   is neither true residual nor cleared work, and no
   "cleared 354" may be reported by differencing 29
   against 383.  The arithmetic sequence seals
   frozen at residual 383, unrevised by this round.
   The new sequence is name-level only: 29 -> 0.
   The two sequences' trends are not connected: no
   line joins 383 to 29/0, and the sealed bucket
   is not carried into the name-level ledger. *)
let close_out_line_a_ui_tree_new_names = 17
let close_out_line_a_table_already_counted_names = 12
let close_out_line_a_name_registered =
  close_out_line_a_ui_tree_new_names
  + close_out_line_a_table_already_counted_names
let close_out_line_a_semantic_pins = 9 + 12
let close_out_line_a_snapshot_frozen = 8
let close_out_line_a_blocked = 0
let close_out_line_a_live_wired = 0
let close_out_line_a_new_wiring_debt = 17
(* Old arithmetic sequence frozen unrevised. *)
let registered_total_after_close_out_line_a =
  registered_total_after_support_round_eleven
let arithmetic_residual_after_close_out_line_a =
  residual_after_support_round_eleven
(* Sealed bridge bucket: arithmetic 383 = name-level
   29 + arithmetic-only inflation 354. *)
let sealed_bridge_arithmetic_residual = 383
let sealed_bridge_name_level_unregistered = 29
let sealed_bridge_arithmetic_only_inflation = 354
let sealed_arithmetic_sequence_final_residual =
  arithmetic_residual_after_close_out_line_a
let name_level_unregistered_before_close_out_line_a = 29
let name_level_unregistered_after_close_out_line_a =
  name_level_unregistered_before_close_out_line_a
  - close_out_line_a_name_registered
let close_out_line_a_clusters =
  [ { upstream_file = "src/ui_tree_tests.rs (2133-2429)";
      upstream_tests = 17; verdict = Consistent;
      occx_check = "unit ui tree list icon table list_rejects*";
      note = "unknown marker/icon/positional/duplicate reject; 256 node cap; painted rows D-frozen" };
    { upstream_file = "src/table_detect.rs segments/delimiter/header";
      upstream_tests = 12; verdict = Consistent;
      occx_check = "unit ui tree list icon table parse_table*";
      note = "already in arithmetic ledger; name-registered now, adds 0 arithmetically" } ]
let close_out_line_a_bridge_registry_pin =
  close_out_line_a_name_registered = 29
  && close_out_line_a_ui_tree_new_names = 17
  && close_out_line_a_table_already_counted_names = 12
  && close_out_line_a_semantic_pins = 21
  && close_out_line_a_snapshot_frozen = 8
  && close_out_line_a_semantic_pins
     + close_out_line_a_snapshot_frozen
     = close_out_line_a_name_registered
  && close_out_line_a_blocked = 0
  && close_out_line_a_live_wired = 0
  && close_out_line_a_new_wiring_debt = 17
  && List.length close_out_line_a_clusters = 2
  && registered_total_after_support_round_eleven = 7_024
  && registered_total_after_close_out_line_a = 7_024
  && residual_after_support_round_eleven = 383
  && arithmetic_residual_after_close_out_line_a = 383
  && sealed_bridge_arithmetic_residual
     = sealed_bridge_name_level_unregistered
       + sealed_bridge_arithmetic_only_inflation
  && sealed_bridge_arithmetic_residual = 383
  && sealed_bridge_name_level_unregistered = 29
  && sealed_bridge_arithmetic_only_inflation = 354
  && sealed_arithmetic_sequence_final_residual = 383
  && name_level_unregistered_before_close_out_line_a = 29
  && name_level_unregistered_after_close_out_line_a = 0
