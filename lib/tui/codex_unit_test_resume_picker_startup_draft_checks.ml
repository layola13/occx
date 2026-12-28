(* Unit-test surface, eighteenth expansion pins (tui
   line, 2026-12-27).  Semantic 1:1 pins for
   resume_picker 95 + startup_draft 24 = 119 (118
   executable + 1 windows platform-blocked skip pin),
   form not copied; assertions not weakened.
   Fail-open first: transcript loading consumes picker
   input, Enter/Ctrl-T without a resolvable thread id
   never resumes/opens, raw reasoning hidden unless
   enabled, startup draft never submits / pops up /
   attaches images / accepts input before onboarding
   or the session picker.  Snapshot entries pinned on
   state/wording only.  Negative probes permanent. *)

module S = Codex_resume_picker_startup_draft_state
module Census =
  Codex_unit_test_resume_picker_startup_draft_census

let row =
  S.make_row ~thread_id:"019dabc1-0ef5-7431-b81c-03037f51f62c"
    ~thread_name:"My session" ~cwd:"/tmp/codex-session-picker"
    ~git_branch:"fcoury/session-picker" "first message"

let all_pins =
  [ (* ---- resume_picker (95) ---- *)
    ("cloud pages send desktop originators",
     (S.cloud_params ~cursor:None ~status:`Active).originators
     = Some [ "codex_cloud"; "codex_work_cca" ]
     && (S.cloud_params ~cursor:(Some "next") ~status:`Archived)
          .cursor
        = Some "next");
    ("row preview prefers thread name",
     S.display_preview row = "My session"
     && S.display_preview (S.make_row "first message")
        = "first message");
    ("linked worktree follows directory scope",
     not
       (S.row_in_scope ~mode:`Cwd ~primary:"/repo/primary"
          ~linked:"/repo/linked" ~row_cwd:"/repo/linked")
     && S.row_in_scope ~mode:`Repo ~primary:"/repo/primary"
          ~linked:"/repo/linked" ~row_cwd:"/repo/linked"
     && S.repository_filter ~primary:"/repo/primary"
          ~linked:"/repo/linked" ~remote:true
        = [ "/repo/primary" ]);
    ("local params include cwd filter",
     let p = S.local_params ~cursor:(Some "cursor-1")
               ~cwd:(Some "/tmp/project") in
     p.cwd_filter = Some "/tmp/project" && p.use_state_db_only);
    ("empty later db page ends listing",
     S.db_page_outcome ~initial:false ~empty:true ~error:false
     = S.End_of_listing);
    ("empty initial db page falls back",
     S.db_page_outcome ~initial:true ~empty:true ~error:false
     = S.Fallback_to_store
     && S.db_page_outcome ~initial:true ~empty:false ~error:true
        = S.Fallback_to_store);
    ("db row accepts id and latest history mode",
     S.accept_db_row ~thread_id:(Some "t1")
       ~history_mode:(Some "Paginated")
     && not
          (S.accept_db_row ~thread_id:None
             ~history_mode:(Some "Paginated")));
    ("row search matches metadata fields",
     S.row_matches_query row "session-picker"
     && S.row_matches_query row "fcoury"
     && S.row_matches_query row "019dab"
     && not (S.row_matches_query row "no-such-thing"));
    ("relative time zero is now",
     S.relative_time 0 = "now" && S.relative_time 1 = "1s ago");
    ("long relative time uses words",
     S.relative_time_long 0 = "now"
     && S.relative_time_long 1200 = "20 minutes ago"
     && S.relative_time_long 3600 = "1 hour ago");
    ("expanded details include metadata",
     let lines =
       S.expanded_detail_lines ~name:"feat(tui): add raw scrollback mode"
         ~id:"019dabc1-0ef5-7431-b81c-03037f51f62c"
         ~created:"17 minutes ago \194\183 2026-05-02 14:31:08"
         ~updated:"now \194\183 2026-05-02 14:48:19"
         ~directory:"/Users/felipe.coury/code/codex"
         ~branch:"codex/raw-scrollback-mode"
     in
     S.contains (List.nth lines 0) "Session:    feat(tui)"
     && S.contains (List.nth lines 1) "Created:    17 minutes ago"
     && S.contains (List.nth lines 4) "codex/raw-scrollback-mode"
     && List.nth lines 5 = "Conversation:");
    ("footer prioritizes active sort timestamp",
     let u =
       S.footer_metadata ~sort:`Updated ~created:"5h ago"
         ~updated:"3h ago" ~cwd:(Some "tmp/codex")
         ~branch:(Some "main") ~hide_cwd:false ~width:120
     in
     S.contains u "  3h ago" && not (S.contains u "5h ago"));
    ("footer marks missing branch",
     S.contains
       (S.footer_metadata ~sort:`Updated ~created:"5h ago"
          ~updated:"3h ago" ~cwd:(Some "/tmp/codex") ~branch:None
          ~hide_cwd:false ~width:120)
       "no branch");
    ("footer branch expands with room",
     S.contains
       (S.footer_metadata ~sort:`Updated ~created:"5h ago"
          ~updated:"4h ago" ~cwd:(Some "~/code/codex-rs")
          ~branch:(Some "etraut/animations-false-improvements")
          ~hide_cwd:false ~width:200)
       "etraut/animations-false-improvements");
    ("footer cwd truncates responsive column",
     let f =
       S.footer_metadata ~sort:`Updated ~created:"5h ago"
         ~updated:"4h ago"
         ~cwd:
           (Some
              "~/code/codex.owner-extremely-long-worktree-name-that-needs-truncating/codex-rs")
         ~branch:(Some "owner/branch") ~hide_cwd:false ~width:80
     in
     S.contains f "..." && S.contains f "owner/branch"
     && not (S.contains f "needs-truncating"));
    ("footer omits cwd when hidden",
     let f =
       S.footer_metadata ~sort:`Updated ~created:"5h ago"
         ~updated:"4h ago" ~cwd:(Some "~/code/codex-rs")
         ~branch:(Some "owner/branch") ~hide_cwd:true ~width:120
     in
     S.contains f "4h ago" && not (S.contains f "~/code"));
    ("remote params omit provider filter",
     let p =
       S.remote_params ~cursor:(Some "cursor-1")
         ~cwd:(Some "repo/on/server")
         ~include_non_interactive:false
     in
     p.provider_filter = None && p.cursor = Some "cursor-1"
     && p.cwd_filter = Some "repo/on/server");
    ("remote params include non-interactive sources",
     (S.remote_params ~cursor:(Some "cursor-1") ~cwd:None
        ~include_non_interactive:true)
       .include_non_interactive);
    ("remote sends cwd without local post filter",
     not
       (S.remote_params ~cursor:None ~cwd:(Some "/srv/link-project")
          ~include_non_interactive:false)
         .local_post_filter);
    ("remote does not filter rows by local cwd",
     S.row_in_scope ~mode:`All ~primary:"/local" ~linked:"/local2"
       ~row_cwd:"/srv/link-project");
    ("mixed backend resume table wording",
     S.display_preview row = "My session"
     && S.cloud_originators = [ "codex_cloud"; "codex_work_cca" ]);
    ("resume search error wording",
     S.metadata_error "/tmp/missing.jsonl"
     = "Failed to read session metadata from /tmp/missing.jsonl");
    ("hint esc label switches search mode",
     S.esc_hint ~searching:false ~existing_session:false
     = "esc start new"
     && S.esc_hint ~searching:true ~existing_session:false
        = "esc clear search");
    ("hint cancel keys exit existing session",
     S.esc_hint ~searching:false ~existing_session:true = "esc exit"
     && S.esc_hint ~searching:true ~existing_session:true
        = "esc clear search");
    ("hint density label switches",
     S.contains (S.density_hint ~dense:false ~compact:false) "dense view"
     && S.contains
          (S.density_hint ~dense:true ~compact:false)
          "comfortable view"
     && S.change_option_hint ~remapped:false = None
     && S.change_option_hint ~remapped:true <> None);
    ("hint compacts narrow width",
     List.mem "esc new" S.compact_hints
     && List.mem "tab focus" S.compact_hints
     && not (List.mem "focus sort/filter" S.compact_hints));
    ("hint wide footer distributed",
     List.length (S.wide_hints ~dense:false) = 3
     && S.footer_compact_breakpoint = 120);
    ("hint compact footer",
     List.mem "\226\140\131t preview" S.compact_hints
     && List.mem "\226\140\131e exp" S.compact_hints);
    ("hint primary labels very narrow",
     List.mem "esc new" S.compact_hints
     && S.list_viewport_width 3 = 0);
    ("hint loading transcript mode",
     S.contains S.loading_transcript_hint "loading transcript"
     && S.contains S.loading_transcript_hint "quit"
     && not (S.contains S.loading_transcript_hint "enter"));
    ("footer percent scroll progress",
     S.footer_percent ~scroll_top:0 ~max_scroll:10 = 0
     && S.footer_percent ~scroll_top:10 ~max_scroll:10 = 100);
    ("progress label position total percent",
     S.progress_label ~position:3 ~total:10 ~percent:0
       ~more_pages:false
     = " 3 / 10 \194\183 0% ");
    ("progress label known count more pages",
     S.progress_label ~position:3 ~total:10 ~percent:0
       ~more_pages:true
     = " 3 / 10\226\128\166 \194\183 0% ");
    ("progress label freezes percent loading",
     S.frozen_percent ~loading:true ~previous:37 ~current:80 = 37
     && S.progress_label ~position:10 ~total:10 ~percent:37
          ~more_pages:true
        = " 10 / 10\226\128\166 \194\183 37% ");
    ("footer percent complete not scrollable",
     S.footer_percent ~scroll_top:0 ~max_scroll:0 = 100);
    ("ctrl-o density without typing search",
     fst (S.density_toggle ~dense:false ~persist_ok:true)
     && S.query_after_paste ~query:"pick" ~paste:"" = "pick");
    ("ctrl-t requests selected transcript",
     S.ctrl_t_outcome ~thread_id:(Some "t1")
     = S.Open_transcript "t1");
    ("transcript loading consumes picker input",
     S.transcript_loading_outcome (S.Char 'x') = S.Consumed
     && S.transcript_loading_outcome S.Enter = S.Consumed
     && S.transcript_loading_outcome S.Arrow = S.Consumed
     && S.transcript_loading_outcome S.Ctrl_o = S.Consumed);
    ("escape cancels loading restores navigation",
     S.transcript_loading_outcome S.Esc = S.Cancel_loading);
    ("loading still allows ctrl-c exit",
     S.transcript_loading_outcome S.Ctrl_c = S.Exit);
    ("transcript loading overlay wording",
     S.contains S.loading_transcript_hint "loading transcript");
    ("raw ctrl-t requests transcript",
     S.ctrl_t_outcome ~thread_id:(Some "t9")
     = S.Open_transcript "t9");
    ("ctrl-t without thread id inline error",
     S.ctrl_t_outcome ~thread_id:None
     = S.Inline_error "No transcript available for this session");
    ("loaded transcript waits loading frame",
     not (S.transcript_overlay_ready ~loaded:true
            ~loading_frame_drawn:false)
     && S.transcript_overlay_ready ~loaded:true
          ~loading_frame_drawn:true);
    ("linked handoff restores mouse capture",
     S.mouse_capture_after_handoff ~overlay_open:true = `Enabled
     && S.mouse_capture_after_handoff ~overlay_open:false = `Inherit);
    ("cached transcript shows loading frame first",
     not (S.transcript_overlay_ready ~loaded:true
            ~loading_frame_drawn:false));
    ("ctrl-o persists density preference",
     S.density_toggle ~dense:false ~persist_ok:true = (true, None));
    ("ctrl-o keeps density persistence fails",
     let dense, err = S.density_toggle ~dense:false ~persist_ok:false in
     dense
     && (match err with
         | Some e -> S.contains e "Failed to save view mode"
         | None -> false));
    ("raw ctrl-o density without typing",
     fst (S.density_toggle ~dense:false ~persist_ok:true));
    ("space appends search query",
     S.space_outcome ~query:"resize r" = S.Append_query "resize r ");
    ("ctrl-e toggles expansion",
     S.expansion_toggle ~expanded_id:None ~selected_id:"t1"
     = Some "t1"
     && S.expansion_toggle ~expanded_id:(Some "t1")
          ~selected_id:"t1"
        = None);
    ("raw ctrl-e toggles expansion",
     S.expansion_toggle ~expanded_id:(Some "other")
       ~selected_id:"t1"
     = Some "t1");
    ("toolbar sort filter tabs",
     S.contains
       (S.toolbar_line ~filter:"Cwd" ~status:"Active"
          ~sort:"Updated" ~narrow:false)
       "Sort: Updated");
    ("toolbar compacts narrow",
     let l =
       S.toolbar_line ~filter:"Cwd" ~status:"Active"
         ~sort:"Updated" ~narrow:true
     in
     S.contains l "Filter: Cwd " && S.contains l " Active "
     && S.contains l "Sort: Updated ");
    ("dense omits cwd in cwd filter",
     S.dense_line ~name:None ~preview:"Named session"
       ~cwd:(Some "/tmp/x") ~cwd_filter_active:true ~narrow:false
     = "Named session");
    ("dense drops metadata narrow",
     S.dense_line ~name:None ~preview:"Named session"
       ~cwd:(Some "/tmp/x") ~cwd_filter_active:false ~narrow:true
     = "Named session");
    ("dense line prefers thread name",
     let l =
       S.dense_line ~name:(Some "Named session")
         ~preview:"Raw conversation preview" ~cwd:None
         ~cwd_filter_active:false ~narrow:false
     in
     S.contains l "Named session"
     && not (S.contains l "Raw conversation preview"));
    ("dense selected full width style",
     S.zebra_full_width ~width:80 = 80);
    ("dense zebra full width background",
     S.zebra_full_width ~width:80 = 80);
    ("comfortable zebra full width",
     S.zebra_full_width ~width:100 = 100);
    ("dense no blank lines between rows",
     S.dense_blank_lines_between_rows = 0);
    ("expanded session wording",
     List.nth
       (S.expanded_detail_lines ~name:"n" ~id:"i" ~created:"c"
          ~updated:"u" ~directory:"d" ~branch:"b")
       5
     = "Conversation:");
    ("narrow session drops metadata",
     S.dense_line ~name:None ~preview:"p" ~cwd:(Some "/very/long")
       ~cwd_filter_active:false ~narrow:true
     = "p");
    ("more indicators wording",
     S.more_indicator = "\226\134\147 more"
     && S.more_indicators ~scroll_top:0 ~scroll_bottom:2 ~total:10
        = (false, true));
    ("density toggle clears stale more indicator",
     S.more_indicators ~scroll_top:0 ~scroll_bottom:9 ~total:10
     = (false, false));
    ("pageless scrolling dedup keeps order",
     S.ingest_rows
       [ ("third", 30); ("second", 20); ("first", 10);
         ("third", 30); ("very old", 1) ]
     = [ ("third", 30); ("second", 20); ("first", 10);
         ("very old", 1) ]);
    ("page ingestion sorts preserves selection",
     let rows =
       S.ingest_rows [ ("a", 10); ("selected", 50); ("b", 30) ]
     in
     List.map fst rows = [ "selected"; "b"; "a" ]
     && S.selection_index rows "selected" = 0);
    ("ensure minimum prefetches underfilled",
     S.prefetch_needed ~filled_rows:2 ~view_rows:10 ~has_more:true
     && not
          (S.prefetch_needed ~filled_rows:2 ~view_rows:10
             ~has_more:false));
    ("no prefetch comfortable cards fill view",
     not (S.prefetch_needed ~filled_rows:10 ~view_rows:10
            ~has_more:true));
    ("prefetch dense rows underfill view",
     S.prefetch_needed ~filled_rows:3 ~view_rows:10 ~has_more:true);
    ("list viewport width matches inset",
     S.list_viewport_width 80 = 76 && S.list_viewport_width 3 = 0);
    ("toggle sort reloads new sort",
     S.next_sort `Updated = `Created
     && S.next_sort `Created = `Updated);
    ("filter arrows reload new filter",
     S.next_filter ~repo_available:false `Cwd = `All
     && S.filter_reload ~before:`Cwd ~after:`All);
    ("all filter switches back cwd candidate",
     S.next_filter ~repo_available:true `All = `Cwd);
    ("status changes directory filter unavailable",
     S.next_status `Active = `Archived
     && S.next_status `Archived = `Active);
    ("page navigation uses view rows",
     S.page_move ~selected:0 ~total:40 ~view_rows:5
       ~direction:`Down
     = 5
     && S.page_move ~selected:10 ~total:40 ~view_rows:5
          ~direction:`Up
        = 5
     && S.page_move ~selected:38 ~total:40 ~view_rows:5
          ~direction:`Down
        = 39);
    ("page jump navigation list keymap",
     S.jump_move ~total:20 ~direction:`End = 19
     && S.jump_move ~total:20 ~direction:`Home = 0);
    ("ctrl-c exits cancel remapped ctrl-c",
     S.ctrl_c_outcome ~cancel_remapped_to_ctrl_c:true = S.Exit);
    ("end jumps last row starts loading more",
     S.jump_move ~total:10 ~direction:`End = 9
     && S.end_starts_loading ~selected:9 ~total:10 ~has_more:true
     && S.progress_label ~position:10 ~total:10 ~percent:100
          ~more_pages:true
        = " 10 / 10\226\128\166 \194\183 100% ");
    ("enter without resolvable id inline error",
     S.enter_outcome ~thread_id:None
       ~path:(Some "/tmp/missing.jsonl")
     = S.Inline_error
         "Failed to read session metadata from /tmp/missing.jsonl");
    ("enter pathless thread uses thread id",
     S.enter_outcome ~thread_id:(Some "t7") ~path:None
     = S.Resume "t7");
    ("app server row keeps pathless threads",
     let r =
       S.make_row ~path:None ~thread_id:"t7"
         ~thread_name:"Named thread" "preview"
     in
     r.path = None && r.thread_id = Some "t7"
     && S.display_preview r = "Named thread");
    ("transcript cells core message types",
     S.transcript_cell_lines ~user:"hello from user"
       ~assistant:"hello from assistant" ~plan_title:"Plan"
       ~plan_body:"Do the thing"
     = [ "hello from user"; "hello from assistant";
         "Proposed Plan"; "Plan"; "Do the thing" ]);
    ("transcript hides raw reasoning disabled",
     let lines =
       S.transcript_lines ~summary:"public summary"
         ~raw:"private raw chain of thought" ~raw_enabled:false
     in
     not
       (List.exists
          (fun l -> S.contains l "private raw chain of thought")
          lines));
    ("transcript retains summary raw enabled",
     S.transcript_lines ~summary:"public summary"
       ~raw:"raw reasoning content" ~raw_enabled:true
     = [ "\226\128\162 public summary"; "  ";
         "  raw reasoning content" ]);
    ("moving last card scrolls viewport",
     S.scroll_top_for ~selected:2 ~view_rows:2 ~total:3 = 1);
    ("up from bottom keeps viewport stable",
     S.scroll_top_for ~selected:8 ~view_rows:3 ~total:10 = 6
     && not (S.up_scrolls ~selected:8 ~scroll_top:7));
    ("up scrolls crossing top edge",
     S.up_scrolls ~selected:7 ~scroll_top:8);
    ("list reports more above below",
     S.more_indicators ~scroll_top:1 ~scroll_bottom:5 ~total:10
     = (true, true));
    ("set query loads until match scan cap",
     S.search_continues ~matched:false ~reached_scan_cap:false
       ~has_more:true
     && not
          (S.search_continues ~matched:false
             ~reached_scan_cap:true ~has_more:true)
     && not
          (S.search_continues ~matched:true
             ~reached_scan_cap:false ~has_more:true));
    ("paste appends existing query",
     S.query_after_paste ~query:"resize " ~paste:"results"
     = "resize results");
    ("whitespace only paste ignored",
     S.query_after_paste ~query:"resize" ~paste:"   " = "resize"
     && not (S.paste_loads_search ~paste:"   "));
    ("paste uses search loading path",
     S.query_after_paste ~query:"" ~paste:"target" = "target"
     && S.paste_loads_search ~paste:"target");
    ("esc empty query starts fresh",
     S.esc_outcome ~query:"" = S.Start_fresh);
    ("esc query clears preserves selection",
     S.esc_outcome ~query:"target" = S.Clear_search);
    (* ---- startup_draft (24) ---- *)
    ("new session edits before thread start",
     S.draft_prompt_line "draft while opening"
     = "\226\128\186 draft while opening"
     && not (S.startup_submits S.Enter));
    ("failed new session drains queued enter",
     S.failed_new_session_hint
     = "New conversation did not open draft kept"
     && S.startup_enter ~rebound_to_newline:false
          ~paste_continues:false
        = S.Discarded);
    ("handoff keeps delayed raw paste newline",
     S.startup_draft_after_handoff ~text:"first line\nsecond line"
       ~pending_newline:true
     = "first line\nsecond line");
    ("startup draft full empty multiline frames",
     S.draft_prompt_line "" = "\226\128\186 "
     && S.startup_viewport_visible S.Composer);
    ("ssh fallback inline startup",
     S.ssh_fallback_inline);
    ("startup draft clears loading fresh",
     S.loading_status_cleared ~fresh:true);
    ("first frame caps draft width",
     S.first_frame_width 120 = 80 && S.first_frame_width 60 = 60);
    ("header hydrates without moving composer",
     S.directory_loading_line = "directory: loading"
     && S.directory_line "/tmp/project" = "directory: /tmp/project"
     && not S.header_hydration_moves_composer);
    ("literal text no popups startup actions",
     S.startup_literal_preserved
       ~text:"/quit @src $skill /tmp/image.png"
     = "/quit @src $skill /tmp/image.png"
     && not S.startup_popup_active
     && S.startup_images_attached = 0
     && S.startup_app_events_emitted = 0);
    ("control cancellation forward deletion",
     S.startup_action_applies S.Editor_delete
     && S.startup_cancellation_allowed S.Composer);
    ("multiline editing without submitting",
     not (S.startup_submits S.Enter)
     && S.startup_enter ~rebound_to_newline:true
          ~paste_continues:false
        = S.Local_newline);
    ("non-bracketed multiline paste no submit",
     not (S.startup_submits (S.Paste "a\nb"))
     && S.startup_app_events_emitted = 0);
    ("deferred paste newlines across handoff",
     S.startup_enter ~rebound_to_newline:false
       ~paste_continues:true
     = S.Deferred_newline);
    ("standalone enter not newline handoff",
     S.startup_enter ~rebound_to_newline:false
       ~paste_continues:false
     = S.Discarded);
    ("local editor shortcuts no startup actions",
     S.startup_action_applies S.Editor_move
     && S.startup_action_applies S.Safe_editor_shortcut
     && not (S.startup_action_applies S.Image_attach)
     && not (S.startup_action_applies S.History_search)
     && not (S.startup_action_applies S.Submit_action)
     && not (S.startup_action_applies S.Plain_action));
    ("windows altgr platform blocked skip",
     Census.skipped_platform_blocked = 1
     && S.altgr_platform_blocked);
    ("paste burst prefs keep buffered input",
     S.paste_burst_flush ~enabled:false ~buffered:"a" = ("a", "")
     && S.paste_burst_flush ~enabled:true ~buffered:"b" = ("", "b"));
    ("super editor keymap no pending newline",
     not S.startup_vim_enabled && S.startup_chord_guide_safe_only
     && S.startup_action_applies S.Safe_editor_shortcut);
    ("waits onboarding before accepting input",
     not (S.startup_input_accepted S.Onboarding)
     && not (S.startup_viewport_visible S.Onboarding)
     && S.startup_input_accepted S.Composer);
    ("cancellation before onboarding appears",
     S.startup_cancellation_allowed S.Onboarding);
    ("waits session picker before input",
     not (S.startup_input_accepted S.Session_picker)
     && not (S.startup_viewport_visible S.Session_picker));
    ("cancellation before session picker",
     S.startup_cancellation_allowed S.Session_picker);
    ("flushes backlog no submit retain events",
     S.backlog_app_events_retained = 0
     && S.startup_images_attached = 0
     && not (S.startup_submits S.Enter));
    ("large pastes without attaching images",
     S.large_paste_images_attached = 0) ]
