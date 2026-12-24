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
