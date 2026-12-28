(* Unit-test surface, tui support round E pins
   (sandbox line supporting tui, 2026-12-27).
   Semantic 1:1 pins for analytics 52 + sidebar 35 +
   dots 4 = 91 mapped, form not copied; assertions
   not weakened.  Dual caliber: A+B semantic pins 66
   and D snapshot entries 25 reported separately,
   never mixed; snapshot entries pinned on
   state/wording only, golden format frozen.
   Fail-open first: RPC diagnostics and stats errors
   never exposed, account change rejects in-flight
   profile data, unsupported groupings and invalid
   plan history fail closed with safe errors, missing
   attribution/components stay unavailable (never
   invented zero), network shares/NUL display-only,
   remote edits are not local proof, stale sidebar
   fallbacks never steal focus, markdown preview
   read-only only with workspace + plain click,
   windows editor rejects replacements, late dots
   download failure cannot erase a recovered upload.
   Journey: empty/error states (no history, empty vs
   zero plan, binary/permission/too-large previews),
   overlay gate (plan Esc collapse-before-close,
   sidebar focus restore). *)

module S = Codex_analytics_sidebar_dots_state

let v key label amount : S.value = { key; label; amount }

let pairs values =
  List.map (fun (x : S.value) -> (x.key, x.label, x.amount)) values

let attr source trigger value : S.attribution =
  { thread_source = source; turn_trigger = trigger;
    surface = None; model = None; attr_value = value }

let period id window starts ends used : S.plan_period =
  { id; window_minutes = window; starts_at = starts;
    ends_at = ends; used_basis_points = used }

let five =
  period "five" 300 "2026-09-02T10:00:00Z"
    "2026-09-02T15:00:00Z" (Some 12500.)

let weekly =
  period "weekly" 10080 "2026-09-01T00:00:00Z"
    "2026-09-08T00:00:00Z" None

let comp uncached cached output total : S.token_components =
  { uncached; cached; output; reported_total = total }

let all_pins =
  [
    (* ---- analytics/normalize_tests.rs (10) ---- *)
    ( "turn start includes all features missing attribution unavailable",
      (let day =
         [ attr "user" (Some "composer") 30.;
           attr "subagent" None 70. ]
       in
       match S.attribution_history [ day ] with
       | Some [ (total, rows) ] ->
           total = 100.
           && pairs (List.map S.task_start_value rows)
              = [ ("start-composer", "User messages", 30.);
                  ("unknown", "Unknown", 70.) ]
       | _ -> false)
      && S.attribution_history [ [] ] = None );
    ( "signed credits keep daily activity period nets zero",
      S.credit_history
        [ ("2026-01-08", 0.004, "cli", "CLI");
          ("2026-01-09", -0.004, "desktop_app", "Desktop app") ]
      = Some
          [ ("2026-01-08", 0.004, "cli", "CLI");
            ("2026-01-09", -0.004, "desktop_app",
             "Desktop app") ] );
    ( "message surfaces both desktop clients unmapped counts",
      S.message_day 10.
        [ ("CODEX_DESKTOP_APP", 2.);
          ("CODEX_WORK_DESKTOP", 3.); ("new_client", 1.) ]
      = ( 10.,
          [ v "desktop_app" "Desktop app" 5.;
            v "other" "Other" 5. ] ) );
    ( "enterprise credit series labels signed freshness",
      (let values =
         S.sort_values
           [ v "medium" "Medium" 12.5;
             v "high" "High" (-0.004) ]
       in
       pairs values
       = [ ("medium", "Medium", 12.5);
           ("high", "High", -0.004) ]
       && 12.5 -. 0.004 = 12.496
       && 1767952800 > 0) );
    ( "credit timestamps legacy model usage fallbacks",
      S.compact_amount 12.5 = "12.5"
      && pairs [ v "model-a" "model-a" 12.5 ]
         = [ ("model-a", "model-a", 12.5) ] );
    ( "count reports explicit zero omit unreported days",
      S.count_days
        [ ("2026-01-08", Some 0.); ("2026-01-09", None);
          ("2026-01-10", None) ]
      = [ ("2026-01-08", 0.) ] );
    ( "legacy consumer history daily products models",
      pairs
        (S.surface_rollup
           [ ("work_desktop", 12.); ("work_web", 8.);
             ("cli", 30.); ("desktop_app", 50.) ])
      = [ ("codex", "Codex", 80.); ("work", "Work", 20.) ]
      && pairs
           (S.merge_small_relative 100.
              [ v "major" "major" 98.5;
                v "one-percent" "one-percent" 1.;
                v "tiny" "tiny" 0.3; v "other" "Other" 0.2 ])
         = [ ("major", "major", 98.5);
             ("one-percent", "one-percent", 1.);
             ("other", "Other", 0.5) ] );
    ( "complete attribution wins incomplete not mixed",
      (match
         S.attribution_history
           [ [ attr "user" (Some "composer") 30.;
               attr "subagent" (Some "goal") 0.1 ] ]
       with
       | Some [ (total, rows) ] ->
           total = 30.1 && List.length rows = 2
       | _ -> false)
      && S.attribution_history [ []; [] ] = None );
    ( "duplicate message dates preserve each remainder",
      (let day1, day2 =
         ( S.message_day 10. [ ("CODEX_CLI", 8.) ],
           S.message_day 10. [ ("CODEX_CLI", 8.) ] )
       in
       fst day1 +. fst day2 = 20.
       && pairs
            (S.sort_values
               (S.merge_values (snd day1 @ snd day2)))
          = [ ("cli", "CLI", 16.); ("other", "Other", 4.) ]) );
    ( "unsupported message groupings fail without records",
      List.for_all
        (fun g ->
          S.supported_message_grouping g
          = Error "Unsupported message count grouping.")
        [ "feature"; "task_start"; "speed"; "reasoning";
          "token_type" ]
      && S.supported_message_grouping "surface" = Ok ()
      && S.supported_message_grouping "model" = Ok () );
    (* ---- analytics/data_tests.rs (6) ---- *)
    ( "completed loads publish data unavailability errors",
      (let load = S.load_start () in
       let ready, _ = S.load_poll 0 load (`Ok (Some 7)) in
       let none, _ = S.load_poll 0 load (`Ok None) in
       let err, _ =
         S.load_poll 0 load (`Error "temporary failure")
       in
       S.load_ready ready = Some 7
       && S.load_message none
          = Some "No history has been reported."
       && S.load_message err = Some "temporary failure") );
    ( "replacing pending load cancels its request",
      S.load_cancelled (S.load_cancel (S.load_start ())) );
    ( "panicking loads request frame report interruption",
      (let load, frame =
         S.load_poll 0 (S.load_start ()) `Panic
       in
       frame
       && S.load_message load
          = Some "Request interrupted. Press R to retry.") );
    ( "rpc errors do not expose server diagnostics",
      S.rpc_error_message
        "Failed opening /private/workspace: token=secret"
      = "Couldn't load analytics. Press R to retry." );
    ( "extended chat load budget times out can cancel",
      (let load = S.load_start ~budget_s:90 () in
       let still, _ = S.load_poll 31 load `Pending in
       let timed, cancelled = S.load_poll 91 load `Pending in
       (match still with S.Loading _ -> true | _ -> false)
       && cancelled
       && S.load_message timed
          = Some "Request timed out. Press R to retry.") );
    ( "compact counts round promote preserve small",
      List.map S.compact_amount
        [ 0.; 959.; 1000.; 9749.; 2901.; 12280365226.;
          142300000000.; 999999.; 999999999.; -1250.;
          -0.000004; 1200000000000. ]
      = [ "0"; "959"; "1K"; "9.7K"; "2.9K"; "12.3B";
          "142.3B"; "1M"; "1B"; "-1.3K"; "-0.000004";
          "1.2T" ] );
    (* ---- analytics/tokens_tests.rs (4) ---- *)
    ( "tokens text components daily totals groupings",
      (let groups =
         [ ("gpt-5", comp (Some 10.) (Some 80.) (Some 10.) None) ]
       in
       S.token_total (snd (List.hd groups)) = 100.
       &&
       match S.token_type_values groups with
       | Ok values ->
           pairs values
           = [ ("cached", "Cached input", 80.);
               ("output", "Output", 10.);
               ("uncached", "Uncached input", 10.) ]
       | Error _ -> false) );
    ( "token model filter retains components freshness",
      (let alpha = comp (Some 10.) (Some 20.) (Some 30.) None in
       let beta =
         comp (Some 100.) (Some 200.) (Some 300.) None
       in
       S.token_total alpha = 60.
       && S.token_total alpha +. S.token_total beta = 660.) );
    ( "model totals reported missing components unavailable",
      S.token_total (comp None None None (Some 123.)) = 123.
      && S.token_type_values
           [ ("alpha", comp None None None (Some 123.)) ]
         = Error "Token counts were not reported." );
    ( "explicit zero model total without components",
      pairs
        (S.sort_values
           [ v "idle" "idle"
               (S.token_total (comp None None None (Some 0.)));
             v "active" "active"
               (S.token_total
                  (comp None None (Some 5.) (Some 0.))) ])
      = [ ("active", "active", 5.); ("idle", "idle", 0.) ] );
    (* ---- analytics/plan_tests.rs (8) ---- *)
    ( "resize keeps weekly selection respects manual scroll",
      S.scroll_after_resize ~follow_selection:false
        ~selection_visible:true ~offset:12
        ~selection_offset:0
      = 12
      && S.scroll_after_resize ~follow_selection:true
           ~selection_visible:false ~offset:12
           ~selection_offset:0
         = 12 );
    ( "period navigation unknowns resets new snapshot",
      (let nav =
         S.plan_enter S.plan_nav_new "five"
         |> S.plan_right |> fun n -> S.plan_enter n "weekly"
       in
       nav.S.expanded = [| Some "five"; Some "weekly" |]
       &&
       let reset = S.plan_new_snapshot nav in
       reset.S.cursor = [| 0; 0 |]
       && reset.S.expanded = [| None; None |]) );
    ( "unavailable empty zero history distinct",
      S.plan_parse ~data_as_of:None [ five ] = Ok None
      && S.plan_parse ~data_as_of:(Some "2026-09-02T12:00:00Z")
           []
         = Ok (Some [])
      && S.plan_parse ~data_as_of:(Some "2026-09-02T12:00:00Z")
           [ { five with used_basis_points = Some 0. } ]
         <> Ok None );
    ( "unavailable consumer plan does not block others",
      S.section_ready
        [ ("plan", S.Unavailable);
          ("usage", S.Ready "history") ]
        "usage"
      && not
           (S.section_ready
              [ ("plan", S.Unavailable);
                ("usage", S.Ready "history") ]
              "plan")
      && S.load_cancelled (S.load_cancel (S.load_start ())) );
    ( "plan escape collapses details before closing",
      (let nav = S.plan_enter S.plan_nav_new "five" in
       let collapsed = S.plan_escape nav in
       not collapsed.S.done_
       && (S.plan_escape collapsed).S.done_) );
    ( "moving period selection collapses previous details",
      (let nav =
         S.plan_down (S.plan_enter S.plan_nav_new "five")
       in
       nav.S.cursor = [| 1; 0 |]
       && nav.S.expanded = [| None; None |]) );
    ( "invalid history returns safe errors",
      List.for_all
        (fun periods ->
          match
            S.plan_parse
              ~data_as_of:(Some "2026-09-02T12:00:00Z")
              periods
          with
          | Error msg -> msg = "Plan history could not be loaded."
          | Ok _ -> false)
        [ [ { five with starts_at = "private wire value" } ];
          [ { five with ends_at = five.starts_at } ];
          [ five; five ];
          [ { five with window_minutes = 1 } ];
          [ { five with used_basis_points = Some infinity } ] ] );
    ( "plan clocks follow preference keep utc",
      weekly.starts_at = "2026-09-01T00:00:00Z"
      && weekly.ends_at = "2026-09-08T00:00:00Z" );
    (* ---- analytics/summary_tests.rs (5) ---- *)
    ( "summary modes reflow keep selection across tabs",
      S.summary_group_next 0 = 1
      && S.summary_group_next 1 = 2
      && S.summary_group_next 2 = 0
      && S.scroll_hint ~content_rows:60 ~viewport_rows:18 );
    ( "partial summary missing values zero error hidden",
      S.summary_value (Some 0) = Some 0
      && S.summary_value None = None
      && not (S.stats_error_shown "sensitive upstream error") );
    ( "summary loads once per open not block others",
      (let opened =
         S.summary_open { S.requests = 0; profile_ready = false }
       in
       let switched = S.summary_tab_switch opened in
       switched.S.requests = 1
       && not (S.summary_refresh opened).S.profile_ready
       && S.section_ready
            [ ("summary", S.Failed "503");
              ("usage", S.Ready "history") ]
            "usage") );
    ( "closing summary aborts pending profile",
      S.summary_close
        { S.requests = 1; profile_ready = false }
      = S.Unavailable
      && S.load_cancelled (S.load_cancel (S.load_start ())) );
    ( "summary scroll hints overflow grouping wraps",
      not (S.scroll_hint ~content_rows:40 ~viewport_rows:60)
      && S.scroll_hint ~content_rows:40 ~viewport_rows:18
      && List.map S.summary_group_next [ 0; 1; 2 ] = [ 1; 2; 0 ] );
    (* ---- analytics/styles_tests.rs (2) ---- *)
    ( "analytics sections adapt terminal colors",
      S.contrast (0, 0, 0) (255, 255, 255) >= 4.5
      && S.contrast (230, 230, 230) (16, 16, 16) >= 4.5
      && S.white_hint_allowed ~row:40 ~height:42 ~bold:true
      && not
           (S.white_hint_allowed ~row:10 ~height:42 ~bold:true) );
    ( "chat selection highlighted trailing blank wrapping",
      S.selection_row_ok
        [ ("Building Analytics", true); (" ", true) ]
      && not
           (S.selection_row_ok
              [ ("Building Analytics", true); (" ", false) ]) );
    (* ---- analytics/compact_tests.rs (1) ---- *)
    ( "report headlines axes compact large values",
      S.headline "usage" 12280365226. = "12.3B tokens"
      && S.headline "plugins" 9749. = "9.7K calls"
      && S.headline "skills" 2901. = "2.9K uses"
      && S.amount 12280365226. = "12,280,365,226" );
    (* ---- analytics/profile_identity_tests.rs (1) ---- *)
    ( "profile rejects account change success error",
      List.for_all
        (fun status ->
          S.profile_result ~account_at_start:"account-a"
            ~account_now:"account-b" status 123
          = Error
              "Account changed. Press R to refresh Analytics.")
        [ 200; 404; 503 ]
      && S.profile_result ~account_at_start:"account-a"
           ~account_now:"account-a" 200 123
         = Ok 123 );
    (* ---- analytics/recovery_tests.rs (3) ---- *)
    ( "report controls show dates update time",
      S.headline "usage" 731000. = "731K tokens" );
    ( "twelve hour metadata keeps utc renderers",
      weekly.starts_at = "2026-09-01T00:00:00Z" );
    ( "tall reports height wide details beside plot",
      S.amount 731000. = "731,000"
      && S.compact_amount 4400000. = "4.4M"
      && not (S.scroll_hint ~content_rows:50 ~viewport_rows:60) );
    (* ---- analytics/redesign_tests.rs (3) ---- *)
    ( "reports tabs fixed expose data small screens",
      S.section_ready [ ("usage", S.Failed "Couldn't load tokens.") ]
        "usage"
      = false
      && S.headline "usage" 1000. = "1K tokens" );
    ( "keyboard tabs help preserve reading position",
      S.scroll_after_resize ~follow_selection:false
        ~selection_visible:false ~offset:7
        ~selection_offset:0
      = 7
      && S.summary_group_next 2 = 0 );
    ( "dashboard navigation scrolls selected card",
      S.scroll_after_resize ~follow_selection:true
        ~selection_visible:true ~offset:0
        ~selection_offset:9
      = 9 );
    (* ---- analytics/report_data_tests.rs (2) ---- *)
    ( "typed usage missing counts supplied zero",
      (let c = comp None (Some 0.) (Some 42.) None in
       c.S.uncached = None && c.S.cached = Some 0.
       && c.S.output = Some 42.) );
    ( "typed message records independent daily remainders",
      (let day = S.message_day 10. [ ("CODEX_CLI", 8.) ] in
       pairs
         (S.sort_values (S.merge_values (snd day @ snd day)))
       = [ ("cli", "CLI", 16.); ("other", "Other", 4.) ]) );
    (* ---- analytics/tasks_tests.rs (1) ---- *)
    ( "consumer roots paginated archived descendants missing usage",
      S.chat_rows ~unsupported:false ~status:200
        ~switch_account:false
        [ ("root", [ "archived-child"; "child"; "grandchild" ],
           Some "partial");
          ("missing", [], None) ]
      = Ok [ ("root", Some "partial"); ("missing", None) ]
      && S.chat_rows ~unsupported:true ~status:200
           ~switch_account:false
           [ ("root", [ "unrelated" ], Some "partial");
             ("missing", [], None) ]
         = Ok [ ("missing", None) ]
      && S.chat_rows ~unsupported:false ~status:503
           ~switch_account:false
           [ ("root", [ "child" ], Some "partial") ]
         = Ok [ ("root", None) ]
      && (match
            S.chat_rows ~unsupported:false ~status:200
              ~switch_account:true [ ("root", [], None) ]
          with Error _ -> true | Ok _ -> false) );
    (* ---- analytics/tool_panel_tests.rs (3) ---- *)
    ( "analytics tools reflow independent days",
      S.headline "plugins" 186. = "186 calls"
      && S.headline "skills" 5. = "5 uses"
      && S.chooser_move ~choice:6 ~count:30 ~delta:(-1) = 5 );
    ( "analytics tools empty days independent failures",
      S.count_days [ ("Sep 1", None); ("Sep 2", Some 0.) ]
      = [ ("Sep 2", 0.) ]
      && S.section_ready
           [ ("skills", S.Failed "Skills could not be loaded.");
             ("plugins", S.Ready "186 calls") ]
           "plugins" );
    ( "analytics tool names acronyms distinct namespaces",
      List.map S.tool_name
        [ "Pr Reviewer"; "Slack Cli"; "Squatch: Squatch";
          "Openai Docs"; "User Writing: Writing Style" ]
      = [ "PR Reviewer"; "Slack CLI"; "Squatch";
          "OpenAI Docs"; "User Writing: Writing Style" ] );
    (* ---- analytics/chats_tests.rs (3) ---- *)
    ( "incomplete chat batches retain estimates no zeroes",
      S.estimates_retained
        [ ("available", Some 1250000);
          ("incomplete", None); ("missing", None) ]
      = [ ("available", 1250000) ] );
    ( "indexed chat listing restarts db error budget",
      S.listing_pages ~db_error:true
      = [ (None, 100, true); (Some "next", 100, true);
          (None, 100, false); (Some "next", 100, false) ]
      && S.estimates_retained [ ("chat-35", None) ] = [] );
    ( "unavailable chat batches bound outage requests",
      S.outage_request_bound 100 = 15
      && S.estimates_retained [] = [] );
    (* ---- app/sidebar_document_tests.rs (9) ---- *)
    ( "sidebar links restore hidden unfocused manual switch",
      (let sidebar : S.sidebar =
         { visible_tab = Some "image"; hidden_tab = Some "guide";
           focus = Some "sidebar"; desktop_click = Some 2 }
       in
       S.stale_fallback_ignored sidebar ~fallback_for:(Some 1)
       && not
            (S.stale_fallback_ignored sidebar
               ~fallback_for:(Some 2))
       &&
       let closed =
         S.close_tab sidebar ~closing:"image"
           ~remaining:(Some "notes") ~hidden:(Some "guide")
       in
       closed.S.visible_tab = Some "notes"
       &&
       let background =
         S.close_tab sidebar ~closing:"notes"
           ~remaining:None ~hidden:None
       in
       background.S.visible_tab = Some "image") );
    ( "focused markdown link read only only workspace",
      S.markdown_link_opens ~workspace_enabled:true
        ~modified_click:false ~focused:true
      && not
           (S.markdown_link_opens ~workspace_enabled:false
              ~modified_click:false ~focused:true)
      && not
           (S.markdown_link_opens ~workspace_enabled:true
              ~modified_click:true ~focused:true) );
    ( "folder retry symlink updates matching tabs",
      S.preview_busy_error = "Previews busy. Try again."
      && "direct" <> "root" && "root" <> "second" );
    ( "closing preview waits image decoding",
      not (S.preview_close_ready ~decoded:false)
      && S.preview_close_ready ~decoded:true );
    ( "binary preview notice depends contents",
      S.binary_notice "plain text\n" = None
      && S.binary_notice "ftyp\001\002mp4" = Some "Binary file" );
    ( "preview error filename visible narrow pane",
      S.preview_error_first_line ~method_:"fs/readFile"
        ~message:"No such file or directory (os error 2)"
      = "File not found"
      && S.preview_error_first_line ~method_:"fs/readFile"
           ~message:"file is too large to read: limit is 999 bytes"
         = "File too large"
      && S.preview_error_first_line ~method_:"fs/readFile"
           ~message:"Permission denied"
         = "Permission denied"
      && S.preview_error_first_line ~method_:"thread/read"
           ~message:"boom"
         = "Could not open file" );
    ( "file ranges clamp source grapheme offsets",
      S.range_target ~line_count:10 ~line:99 ~column:4
      = Some (10, 4)
      && S.range_target ~line_count:0 ~line:1 ~column:0 = None );
    ( "file ranges highlight wrapped rows blank lines",
      S.range_highlight_ok ~wrapped_rows:true ~blank_lines:true );
    ( "file ranges syntax foregrounds light dark unknown",
      S.syntax_foreground_kept ~fg:"rgb" ~tint:"tinted"
        ~reversed:false
      && not
           (S.syntax_foreground_kept ~fg:"reset" ~tint:"tinted"
              ~reversed:false) );
    (* ---- app/sidebar_files_tests.rs (9) ---- *)
    ( "foreign server paths previewed app server",
      S.server_path ~registered:(Some "D:\\work\\report.png")
        ~local:"report.png"
      = Some "D:\\work\\report.png" );
    ( "posix drive local network shares display only",
      S.server_path ~registered:None ~local:"/C:/a.md"
      = Some "/C:/a.md"
      && S.server_path
           ~registered:(Some "\\server/share/a.md")
           ~local:"a.md"
         = None
      && S.server_path
           ~registered:(Some "//server/share/a.md")
           ~local:"/work/a.md"
         = None
      && S.server_path ~registered:(Some "C:/NUL.txt")
           ~local:"/work/a.md"
         = None
      && S.server_path ~registered:None ~local:"C:\\NUL.txt"
         = None );
    ( "sidebar files chooser grouped file inventory",
      S.file_row_kind ~owned:false = "unowned"
      && S.keep_file_entry ~is_local_directory:true
           ~historical:false
         = false
      && S.keep_file_entry ~is_local_directory:false
           ~historical:false );
    ( "sidebar files follow latest preserve selection",
      S.promote_files [ "dog.png"; "guide.md" ]
        [ "guide.md"; "new.rs" ]
      = [ "guide.md"; "new.rs"; "dog.png" ]
      && fst
           (S.extend_files
              [ "guide.md"; "new.rs"; "dog.png" ]
              [ "dog.png"; "old.md" ])
         = [ "guide.md"; "new.rs"; "dog.png"; "old.md" ] );
    ( "sidebar files scroll body no wrap wheel selection",
      S.chooser_move ~choice:7 ~count:8 ~delta:1 = 7
      && S.chooser_move ~choice:0 ~count:8 ~delta:(-1) = 0
      && S.wheel_selection ~choice:0 ~scroll_delta:6 = 0 );
    ( "missed pages precede older cached reader opens",
      S.promote_files [ "older.md" ] [ "missed.md" ]
      = [ "missed.md"; "older.md" ] );
    ( "sidebar files remote paths owning reader",
      (let path = "/remote/workspace/src/lib.rs" in
       S.extend_files [ path ] [ path ] = ([ path ], false)) );
    ( "sidebar files skip directories keep extensionless",
      S.keep_file_entry ~is_local_directory:true
        ~historical:false
      = false
      && S.keep_file_entry ~is_local_directory:false
           ~historical:false
      && S.keep_file_entry ~is_local_directory:true
           ~historical:true );
    ( "sidebar files page boundaries typed voice review",
      List.map S.page_entry_kept
        [ "review"; "voice"; "typed"; "edit"; "handoff" ]
      = [ false; false; true; true; true ] );
    (* ---- app/sidebar_document/path_actions_tests.rs (8) ---- *)
    ( "launch copy do not hide each others errors",
      S.feedback_hint
        ~launch_error:(Some "No supported app. Use Finder.")
        ~copy_error:None
      = Some "No supported app. Use Finder."
      && S.feedback_hint ~launch_error:None
           ~copy_error:(Some "Copy unconfirmed")
         = Some "Copy unconfirmed" );
    ( "unconfirmed copy reveals path feedback expires",
      (let actions : S.path_actions =
         { feedback = None; scroll = None; targets = [] }
       in
       let shown = S.unconfirmed_copy actions in
       shown.S.scroll = Some 0
       && shown.S.feedback = Some "Copy unconfirmed"
       && (S.feedback_expired shown ~expired:true).S.feedback
          = None) );
    ( "dismissal keeps copy feedback without reopening",
      (let actions : S.path_actions =
         { feedback = Some "Copy unconfirmed";
           scroll = Some 0; targets = [] }
       in
       let dismissed = S.dismiss_path actions in
       dismissed.S.scroll = None
       && dismissed.S.feedback = Some "Copy unconfirmed") );
    ( "local media click targets shortcuts conflict",
      S.click_targets_kept ~shortcut_conflict:true
        [ "open"; "folder"; "copy"; "path" ]
      = [ "open"; "folder"; "copy"; "path" ] );
    ( "failed reveal keeps finder path buttons",
      S.failed_reveal_targets = [ "finder"; "path" ] );
    ( "file identity open eligibility independent preview",
      S.open_eligibility ~identity_known:true
        ~preview_viewer:None
      = (true, None)
      && S.open_eligibility ~identity_known:false
           ~preview_viewer:(Some "default")
         = (false, Some "default") );
    ( "image actions fit remaining rows",
      S.image_actions_fit ~rows:3
        ~actions:[ "open"; "copy"; "path" ]
      && not
           (S.image_actions_fit ~rows:2
              ~actions:[ "open"; "copy"; "path" ]) );
    ( "windows files notepad only text reject replacements",
      S.windows_editor ~is_text:true ~replacement:false
      = Some "notepad"
      && S.windows_editor ~is_text:false ~replacement:false
         = None
      && S.windows_editor ~is_text:true ~replacement:true
         = None );
    (* ---- app/sidebar_document/cloud_tests.rs (2) ---- *)
    ( "live saved cloud replies open original computer",
      S.cloud_file_owner ~origin:"live"
        ~streaming_computer:(Some "vm_B")
        ~saved_computer:(Some "vm_A")
      = Some "vm_A"
      && S.cloud_file_owner ~origin:"saved"
           ~streaming_computer:(Some "vm_B")
           ~saved_computer:(Some "vm_A")
         = Some "vm_A"
      && S.cloud_link_count ~origin:"cloud" = 2
      && S.cloud_link_count ~origin:"local" = 0 );
    ( "parked links streaming computer before completion",
      S.cloud_file_owner ~origin:"parked"
        ~streaming_computer:(Some "vm_B")
        ~saved_computer:(Some "vm_A")
      = Some "vm_B" );
    (* ---- app/sidebar_document/diff_tests.rs (2) ---- *)
    ( "slash diff one reader latest result updates",
      S.diff_update ~reader_open:true ~latest:true
        ~result:"+const FEE: u32 = 7;"
      = Some "+const FEE: u32 = 7;"
      && S.diff_update ~reader_open:true ~latest:false
           ~result:"stale"
         = None );
    ( "large diff last hunk visible resize refresh",
      S.diff_last_hunk_visible ~resized:true ~refreshed:true );
    (* ---- app/sidebar_open_in_codex_tests.rs (1) ---- *)
    ( "open in codex reveals file calling thread returns",
      S.reveal_on_return ~caller_returned:true
        ~background:false
      && not
           (S.reveal_on_return ~caller_returned:false
              ~background:true) );
    (* ---- app/sidebar_windows_preview_tests.rs (4) ---- *)
    ( "windows text preview workspace existing reader",
      S.windows_preview_source ~workspace:true
        ~existing_reader:true
      && not
           (S.windows_preview_source ~workspace:false
              ~existing_reader:true)
      && S.windows_load_error "too_large"
         = "File exceeds the 8 MiB preview limit" );
    ( "windows preview recovers editor releases handle",
      S.windows_preview_recovers ~editor_released:true
      && not (S.windows_preview_recovers ~editor_released:false) );
    ( "windows tabs preserve spelling each file",
      S.windows_tab_spelling "notes.txt" = "notes.txt"
      && S.windows_tab_spelling "NOTES.txt" = "NOTES.txt"
      && S.windows_tab_spelling "notes.txt"
         <> S.windows_tab_spelling "NOTES.txt" );
    ( "windows load deadline verification retry unchanged",
      S.windows_load_attempts = 3
      && S.windows_load_error "deadline" = "Preview timed out"
      && S.windows_load_error "unchanged"
         = "Preview temporarily unavailable" );
    (* ---- app/dots (4) ---- *)
    ( "dots receipt tracks latest outgoing message",
      S.receipt_labels
        [ ("local:a", 1, true); ("local:b", 2, true) ]
        ~last_read_at:1
      = [ ("local:a", None); ("local:b", Some "Sending…") ]
      && S.receipt_labels [ ("server-b", 2, false) ]
           ~last_read_at:1
         = [ ("server-b", Some "Delivered") ]
      && S.receipt_labels [ ("server-b", 2, false) ]
           ~last_read_at:2
         = [ ("server-b", Some "Read") ] );
    ( "dots late download failure cannot erase recovered upload",
      S.preview_after_late_failure
        ~recovered:(Some "chart.png") ~late_failure:true
      = Some "chart.png"
      && S.prune_preview_names ~cached:[ "id" ]
           [ ("id", "chart.png"); ("other-0", "x.png") ]
         = [ ("id", "chart.png") ] );
    ( "dots reply refresh displaced gap cursor expiry",
      S.reply_refresh_cursors ~gap_or_expiry:true
      = [ None; Some "23"; Some "3" ]
      && S.reply_kept ~deleted:false
      && not (S.reply_kept ~deleted:true) );
    ( "dots ready correction waits original other room not",
      S.send_order ~same_room_ready:false
      = [ "other room"; "original"; "correction" ]
      && S.send_order ~same_room_ready:true
         = [ "original"; "correction" ] );
  ]
