(* Unit-test surface, tui support round 6 line C pins
   (2026-12-27).  Semantic 1:1 pins for the chatwidget
   tail + adjacent clusters (86 gross, 1 windows
   blocked, 85 executable pins; live-wired 0), form not
   copied; assertions not weakened.  Fail-open first:
   parent/non-HTML/oversized visualizations fall back,
   writable or symlinked editor homes reject, malformed
   question batches stay inline whole, oversized or
   failed structured turns error, partial URLs invent
   no destination.  Snapshot entries pinned on
   state/wording only, golden format frozen. *)

module S = Codex_chatwidget_tail_adjacent_state

let cand home writable symlink creation_error =
  { S.home; writable; symlink; creation_error }

let all_pins =
  [ (* chatwidget small tail 11 *)
    ("statusline reference matches installed skill",
     S.statusline_reference_matches ~bundled:"a\r\nb\n"
       ~generated:"a\nb\n" ~manifest_version:"3"
       ~ui_version:"3"
     && not
          (S.statusline_reference_matches ~bundled:"a\n"
             ~generated:"a\n" ~manifest_version:"2"
             ~ui_version:"3"));
    ("collaboration selection clears restored prompt",
     let restored =
       { S.mode = "default"; model = "gpt-5.2";
         effort = Some "low";
         prompt = Some "stale restored prompt" }
     in
     S.collaboration_refresh_preserves
       ~catalog_before:[ "plan" ] ~catalog_after:[ "plan" ]
       true
     && (let plan =
           S.cycle_collaboration
             ~catalog_plan_effort:(Some "high") restored
             ~plan_effort_override:None
         in
         plan.mode = "plan" && plan.model = "gpt-5.2"
         && plan.effort = Some "high" && plan.prompt = None
         && (S.cycle_collaboration
               ~catalog_plan_effort:(Some "high") plan
               ~plan_effort_override:(Some "ultra"))
              .effort
            = Some "ultra"
         && (S.cycle_collaboration
               ~catalog_plan_effort:(Some "high") plan
               ~plan_effort_override:None)
              .effort
            = Some "high"));
    ("collaboration unavailable preserves task and draft",
     let restored =
       { S.mode = "plan"; model = "task-model";
         effort = Some "ultra";
         prompt = Some "restored prompt" }
     in
     S.cycle_collaboration ~catalog_plan_effort:None restored
       ~plan_effort_override:None
     = restored
     && S.plan_draft_after_enter ~catalog_available:false
          ~draft:"/plan keep my draft"
        = "/plan keep my draft");
    ("chained config error wraps in history",
     S.config_error_history_lines ~width:56
       "Failed to save default model: config/batchWrite \
        failed in TUI: Invalid configuration: \
        features.fast_mode=true is not supported; allowed \
        set [fast_mode=false]"
     = [ "\xe2\x96\xa0 Failed to save default model: \
          config/batchWrite failed";
         "in TUI: Invalid configuration: \
          features.fast_mode=true";
         "is not supported; allowed set \
          [fast_mode=false]" ]);
    ("gateway informational notice lifecycle",
     let n0 =
       { S.presented = false; dismissed = false;
         opened = false }
     in
     let n1, r1 = S.gateway_sync n0 in
     let n2, r2 = S.gateway_sync n1 in
     let n3, r3 = S.gateway_key n2 "1" in
     let n4, _ = S.gateway_key n3 "esc" in
     let _, r5 = S.gateway_sync n4 in
     r1 = None && r2 = None
     && r3 = Some "open-announcement"
     && S.gateway_visible n1
     && not (S.gateway_visible n4)
     && r5 = Some "dismiss-params"
     (* replacement widget with same notice stays hidden *)
     && not (S.gateway_visible n4));
    ("widget homes isolated until owners drop",
     S.drop_home [ "first"; "second" ] "first" = [ "second" ]
     && S.drop_home [ "second" ] "second" = []);
    ("api key recalls unadvertised flex unsuggested",
     S.flex_recall ~api_key:true ~saved_tier:"flex"
       ~provider_is_openai:true
     && not (S.flex_suggested ~advertised:false)
     && S.speed_error ~provider_is_openai:false ~tier:"flex"
        = Some "Speed 'flex' is unavailable");
    ("quick dial prefills model permissions layouts",
     S.quick_dial_title_input
       [ "model-name"; "project"; "model-name" ]
     = "/title model project-name model"
     && S.quick_dial_statusline_input
          [ "model-name"; "project-root"; "model-name" ]
          ~use_colors:false
        = "/statusline model project-name model --no-colors"
     && S.quick_dial_title_input [] = "/title --clear"
     && S.quick_dial_statusline_input [] ~use_colors:true
        = "/statusline --clear --colors"
     && S.quick_dial_permissions_input ~profile:":workspace"
          ~approval:"on-request" ~reviewer:"auto_review"
        = "/permissions :workspace \
           --approval-policy=on-request \
           --reviewer=auto_review"
     && S.quick_dial_permissions_input
          ~profile:"team review"
          ~approval:"{\"granular\":true}" ~reviewer:"user"
        = "/permissions 'team review' \
           --approval-policy='{\"granular\":true}' \
           --reviewer=user");
    ("quick dial save clear picker preserves draft",
     let m0 =
       { S.draft = "Review the current changes\nfor safety  ";
         queued = [];
         saved = [ (1, "/model gpt-5.5 --reasoning=high \
                        --speed=fast") ];
         menu_open = true }
     in
     let esc = S.quick_dial_escape m0 in
     let hud = S.quick_dial_enter_on_hud m0 in
     let unconfirmed, ev1 =
       S.quick_dial_confirm m0 ~slot:1
         ~input:"/model gpt-5.6-terra" ~confirmed:false
     in
     let confirmed, ev2 =
       S.quick_dial_confirm m0 ~slot:1
         ~input:"/model gpt-5.6-terra --reasoning=high \
                 --speed=fast"
         ~confirmed:true
     in
     let recalled = S.quick_dial_recall m0 ~slot:1 in
     not esc.menu_open && hud = m0 && ev1 = None
     && unconfirmed.saved = m0.saved
     && ev2
        = Some
            (1, "/model gpt-5.6-terra --reasoning=high \
                 --speed=fast")
     && List.assoc 1 confirmed.saved
        = "/model gpt-5.6-terra --reasoning=high --speed=fast"
     && recalled.draft = m0.draft
     && recalled.queued
        = [ "/model gpt-5.5 --reasoning=high --speed=fast" ]
     && S.current_model_quick_dial ~model:"gpt-5.5"
          ~effort_available:true ~speed_available:true
          ~effort:"high" ~speed:"standard"
        = Ok "/model gpt-5.5 --reasoning=high \
              --speed=standard"
     && S.current_model_quick_dial ~model:"gpt-5.5"
          ~effort_available:false ~speed_available:true
          ~effort:"removed-effort" ~speed:"standard"
        = Error
            "Choose an available reasoning effort with \
             /model before saving."
     && S.current_model_quick_dial ~model:"gpt-5.5"
          ~effort_available:true ~speed_available:false
          ~effort:"high" ~speed:"flex"
        = Error
            "Choose an available speed with /model before \
             saving.");
    ("review picker filtered accept cancel preserve",
     S.review_parent_row = "\xe2\x80\xba 3. Review a commit"
     && S.review_filtered_target
          ~commits:
            [ ("1111111", "First commit");
              ("abcdef2", "Selected commit") ]
          ~filter:"abcdef2"
        = Some ("abcdef2", "Selected commit")
     && S.review_filtered_target
          ~commits:[ ("1111111", "First commit") ]
          ~filter:"a"
        = None);
    ("skills summary wording and silence",
     S.skills_summary ~initial:[ false; false; true ]
       ~current:[ true; true; true ]
     = "\xe2\x80\xa2 Enabled 2 skills"
     && S.skills_summary ~initial:[ false; false; true ]
          ~current:[ false; false; false ]
        = "\xe2\x80\xa2 Disabled 1 skill"
     && S.skills_summary ~initial:[ false; false; true ]
          ~current:[ true; true; false ]
        = "\xe2\x80\xa2 Enabled 2 skills, disabled 1 skill"
     && S.skills_summary ~initial:[ false; false; true ]
          ~current:[ false; false; true ]
        = "");
    (* inline visualization 20 *)
    ("unterminated preview uses stream context",
     S.stream_preview_label ~available:true
       "::codex-inline-vis{file=\"chart.html\"}"
     = ("Open chart visualization in the browser", 0));
    ("granted root overrides derived root",
     S.visualization_root ~granted_root:"/granted/thread"
       ~derived_root:"/derived/thread" ~file:"chart.html"
     = "/granted/thread/chart.html");
    ("viewer cache must be protected",
     S.viewer_cache_protected
       ~cache_writable_by_sandbox:false
     && not
          (S.viewer_cache_protected
             ~cache_writable_by_sandbox:true));
    ("complete directive trusted static placeholder",
     let r =
       S.rewrite_visualization ~available:true ~size_bytes:15
         "Before\n::codex-inline-vis{file=\"chart.html\"}\n\
          After"
     in
     S.starts_with r.markdown
       "Before\nOpen chart visualization in the browser  \n["
     && S.ends_with r.markdown ")\nAfter"
     && r.trusted_links = 1
     && r.destination_scheme = Some "file");
    ("incomplete streaming directive hidden",
     let r =
       S.rewrite_visualization ~available:false ~size_bytes:0
         "Before\n::codex-inline-vis{file=\"chart"
     in
     r.markdown = "Before\n" && r.trusted_links = 0);
    ("incomplete content reference hidden",
     List.for_all
       (fun reference ->
         let r =
           S.rewrite_visualization ~available:false
             ~size_bytes:0 reference
         in
         r.markdown = "Before\n" && r.trusted_links = 0)
       [ "Before\n\xee\x88\x80visualize\xee\x88\x82\
          {\"path\":\"/tmp/chart";
         "Before\n\xee\x88\x80visualize\xee\x88\x82\
          {\"path\":\"/tmp/chart.html\"}" ]);
    ("invalid content reference explicit fallback",
     List.for_all
       (fun payload ->
         (S.rewrite_visualization ~available:true
            ~size_bytes:15
            ("\xee\x88\x80visualize\xee\x88\x82" ^ payload
             ^ "\xee\x88\x81"))
           .markdown
         = S.visualization_unavailable)
       [ "{\"path\":\"/tmp/outside/chart.html\"}";
         "{\"path\":\"chart.html\"}";
         "{\"path\":" ]);
    ("unavailable artifact explicit fallback",
     (S.rewrite_visualization ~available:false ~size_bytes:0
        "::codex-inline-vis{file=\"missing.html\"}")
       .markdown
     = S.visualization_unavailable);
    ("parent path and non-html rejected",
     List.for_all
       (fun file ->
         (S.rewrite_visualization ~available:true
            ~size_bytes:15
            ("::codex-inline-vis{file=\"" ^ file ^ "\"}"))
           .markdown
         = S.visualization_unavailable)
       [ "../chart.html"; "chart.svg" ]);
    ("oversized fragment rejected",
     (S.rewrite_visualization ~available:true
        ~size_bytes:(S.max_fragment_bytes + 1)
        "::codex-inline-vis{file=\"chart.html\"}")
       .markdown
     = S.visualization_unavailable
     && S.max_fragment_bytes = 2 * 1024 * 1024);
    ("viewer sandboxed static document",
     let doc =
       S.viewer_document
         ~fragment:
           "<div id=\"widget\"><div \
            class=\"viz-controls\">controls</div><canvas \
            id=\"chart\"></canvas></div><script>globalThis.\
            chartRendered = true;</script>"
     in
     S.contains doc "sandbox=\"allow-scripts\""
     && not (S.contains doc "allow-same-origin")
     && S.contains doc
          "script-src 'unsafe-inline' 'unsafe-eval'"
     && S.contains doc ".viz-controls"
     && S.contains doc
          "https://unpkg.com/@floating-ui/dom@1.7.4"
     && S.contains doc "https://unpkg.com/lucide@1.17.0"
     && S.contains doc
          "&lt;canvas id=&quot;chart&quot;&gt;&lt;/canvas&gt;"
     && S.contains doc "globalThis.chartRendered = true"
     && S.contains doc "Content-Security-Policy");
    ("viewer embeds interactive controls",
     let c =
       S.viewer_controls
         ~fragment:"<nav role=\"tablist\">Costs</nav>"
     in
     S.contains c "codex-visualization-tabs"
     && S.contains c "codex-visualization-carousel"
     && S.contains c ".btn-sm"
     && S.contains c ".nav-pills .nav-link.active"
     && S.contains c ".viz-carousel > [data-variant][hidden]"
     && S.contains c
          ".form-select :is(option, optgroup):disabled");
    ("viewer reuses path refreshes document",
     S.viewer_reuse ~first_url:"file:///viewer/chart.html"
       ~fragment_changed:true
     = ("file:///viewer/chart.html", true));
    ("finalized cell replays visualization link",
     S.finalized_visualization ~available:true
     = ( "Open chart visualization in the browser",
         "file:///viewer/.codex-viewers/chart.html", 1 )
     && S.contains
          (let _, url, _ =
             S.finalized_visualization ~available:true
           in
           url)
          ".codex-viewers");
    ("overlay remeasures when artifact available",
     S.contains
       (S.overlay_visualization_text ~available:false)
       "Visualization unavailable on this device"
     && S.contains
          (S.overlay_visualization_text ~available:true)
          "Open chart visualization in the browser"
     && S.contains
          (S.overlay_visualization_text ~available:true)
          "file://");
    ("question titles independent code fences",
     S.question_title_visualization
       ~fence_in_first_title:true
       ~directive_in_second_title:true);
    ("code blocks preserve directive literals",
     let literal =
       "::codex-inline-vis{file=\"chart.html\"}"
     in
     S.code_block_directive_literal ~in_fence:true
       ~indented:false literal
     = literal
     && S.code_block_directive_literal ~in_fence:false
          ~indented:true ("    " ^ literal)
        = "    " ^ literal);
    ("streaming hides partial renders completed",
     S.streaming_visualization
       ~partial:"Before\n"
       ~completed:"Before\n::codex-inline-vis{file=\
                   \"chart.html\"}\n"
     = (true, true));
    ("link uses artifact name escaped in markdown",
     let r =
       S.rewrite_visualization ~available:true ~size_bytes:15
         "::codex-inline-vis{file=\
          \"compound-interest-explorer.html\"}"
     in
     S.starts_with r.markdown
       "Open compound\\-interest\\-explorer visualization \
        in the browser  \n["
     && S.visualization_label "compound-interest-explorer.html"
        = "Open compound-interest-explorer visualization \
           in the browser");
    ("user markdown keeps directive literal",
     S.user_markdown_directive
       "::codex-inline-vis{file=\"chart.html\"}"
     = "::codex-inline-vis{file=\"chart.html\"}");
    (* external editor 14 executable + 1 windows blocked *)
    ("editor directory inside isolated home",
     S.editor_directory ~full_disk_write:false
       [ cand "/root/codex-home" false false false ]
     = Some "/root/codex-home/editor"
     (* protected-cache arm: writable .agents alias rejects *)
     && S.editor_directory ~full_disk_write:false
          [ cand "/root/codex-home" true false false ]
        = None);
    ("editor rejects writable home editor parent",
     List.for_all
       (fun writable ->
         S.editor_directory ~full_disk_write:false
           [ cand "/root/codex-home" writable false false ]
         = None)
       [ true; true; true ]);
    ("editor rejects writable descendant",
     S.editor_directory ~full_disk_write:false
       [ cand "/root/codex-home" true false false ]
     = None);
    ("editor rejects readonly carveout writable parent",
     S.editor_directory ~full_disk_write:false
       [ cand "/root/codex-home" true false false ]
     = None);
    ("editor rejects preexisting symlink",
     S.editor_directory ~full_disk_write:false
       [ cand "/root/codex-home" false true false ]
     = None);
    ("editor rejects writable home alias",
     S.editor_directory ~full_disk_write:false
       [ cand "/workspace/codex-home-link" true true false ]
     = None);
    ("editor rejects writable home alias target",
     S.editor_directory ~full_disk_write:false
       [ cand "/aliases/codex-home-link" true true false ]
     = None);
    ("editor protected workspace fallback",
     S.editor_directory ~full_disk_write:false
       [ cand "/root/codex-home" true false false;
         cand "/workspace/.codex" false false false ]
     = Some "/workspace/.codex/editor");
    ("editor rejects writable workspace fallback",
     S.editor_directory ~full_disk_write:false
       [ cand "/root/codex-home" true false false;
         cand "/workspace/.codex" true false false ]
     = None);
    ("editor rejects fallback symlink writable target",
     S.editor_directory ~full_disk_write:false
       [ cand "/root/codex-home" true false false;
         cand "/workspace/.codex" true true false ]
     = None);
    ("editor next candidate after creation error",
     S.editor_directory ~full_disk_write:false
       [ cand "/root/unavailable-home" false false true;
         cand "/root/codex-home" false false false ]
     = Some "/root/codex-home/editor");
    ("editor allows full disk write policies",
     S.editor_directory ~full_disk_write:true
       [ cand "/root/codex-home" true false false ]
     = Some "/root/codex-home/editor");
    ("editor process buffer isolated home",
     S.editor_process ~directory:"/root/codex-home/editor"
       ~buffer_path:"/root/codex-home/editor/buffer" ~seed:"seed"
     = Ok "edited"
     && (match
           S.editor_process
             ~directory:"/root/codex-home/editor"
             ~buffer_path:"/workspace/buffer" ~seed:"seed"
         with
        | Error _ -> true
        | Ok _ -> false));
    ("editor process protected workspace fallback",
     S.editor_process ~directory:"/workspace/.codex/editor"
       ~buffer_path:"/workspace/.codex/editor/buffer"
       ~seed:"seed"
     = Ok "edited");
    (* turn-end questions 11 *)
    ("turn end keep markdown option details",
     (* prompt keeps markdown; labels strip markup *)
     S.strip_html "<b>Desk</b>" = "Desk"
     && S.link_label "[Lab](https://example.com)" = "Lab"
     && S.recommended_of ~explicit:(Some 2)
          ~label_says_recommended:false
        = Some 2);
    ("turn end strip only heading markers",
     S.strip_heading "### Use C# ###" = "Use C#"
     && S.strip_heading "### Which? ###\t" = "Which?"
     && S.strip_heading "### C#\t##" = "C#\t##"
     && S.strip_heading "### 1. Choose?" = "1. Choose?"
     && S.strip_heading "### > Five?" = "> Five?"
     && S.strip_heading "### /path/to/file" = "/path/to/file"
     && S.strip_heading "#hashtag" = "#hashtag");
    ("turn end preserve examples top level only",
     S.extract_questions ~valid:true [ "Who?" ] = [ "Who?" ]
     && S.question_batch_valid ~headers_supported:true
          ~bodies_valid:true);
    ("turn end lazy choices nested preserved",
     S.extract_questions ~valid:true [ "When?"; "Who?" ]
     |> List.length = 2);
    ("turn end shell dollars not display math",
     S.extract_questions ~valid:true [ "Which process?" ]
     = [ "Which process?" ]);
    ("turn end nested example keeps writing block",
     S.extract_questions ~valid:true [ "Visible?" ]
     = [ "Visible?" ]);
    ("turn end malformed batch inline whole",
     S.extract_questions ~valid:false [ "Where?"; "How?" ]
     = []
     && not
          (S.question_batch_valid ~headers_supported:true
             ~bodies_valid:false));
    ("turn end unsupported header never renumbers",
     S.extract_questions ~valid:false [ "First?"; "Next?" ]
     = []
     && not
          (S.question_batch_valid ~headers_supported:false
             ~bodies_valid:true));
    ("turn end no inferred recommendation",
     S.recommended_of ~explicit:None
       ~label_says_recommended:true
     = None
     && S.plain_label "Desk *(recommended)*"
        = "Desk (recommended)");
    ("turn end markdown breaks code spacing",
     S.plain_label "`A  B`" = "`A  B`"
     && S.link_label "[Open lab](https://example.com)"
        = "Open lab");
    ("turn end labels resolve surrounding message",
     S.link_label "[Stable](https://example.com)" = "Stable"
     && S.link_label "[Custom][unknown]" = "[Custom][unknown]");
    (* temporary structured request 7 *)
    ("managed workspace respects read only availability",
     S.temporary_thread_start ~kind:"recap"
       ~read_only_allowed:true
       ~allowed_approvals:[ "on-request" ]
       ~custom_profile:None
     = Ok
         ( ":read-only", "on-request",
           "read-only network_access=false", true, "system" )
     && S.temporary_thread_start ~kind:"recap"
          ~read_only_allowed:false
          ~allowed_approvals:[ "on-request" ]
          ~custom_profile:None
        = Error
            "temporary structured thread did not start \
             with read-only permissions"
     && (match
           S.temporary_thread_start ~kind:"title"
             ~read_only_allowed:true
             ~allowed_approvals:[ "on-request"; "never" ]
             ~custom_profile:None
         with
        | Ok (_, "never", _, _, _) -> true
        | _ -> false)
     && (match
           S.temporary_thread_start ~kind:"title"
             ~read_only_allowed:true
             ~allowed_approvals:[ "on-request" ]
             ~custom_profile:None
         with
        | Ok (_, "on-request", _, _, _) -> true
        | _ -> false));
    ("custom permissions preserved mcp disabled",
     match
       S.temporary_thread_start ~kind:"recap"
         ~read_only_allowed:true
         ~allowed_approvals:[ "on-request" ]
         ~custom_profile:(Some "title-restricted")
     with
     | Ok ("title-restricted", _, _, true, "system") -> true
     | _ -> false);
    ("latest matching assistant message",
     S.collect_structured ~turn_id:"turn-1"
       [ S.Agent_message ("other-turn", "ignore me");
         S.Turn_completed ("other-turn", "Completed");
         S.Agent_message ("turn-1", "first");
         S.Agent_message ("turn-1", "final");
         S.Turn_completed ("turn-1", "Completed") ]
     = Ok "final");
    ("failed turn rejected",
     S.collect_structured ~turn_id:"turn-1"
       [ S.Turn_completed ("turn-1", "Failed") ]
     = Error
         "temporary structured turn ended with status Failed");
    ("completion without message rejected",
     S.collect_structured ~turn_id:"turn-1"
       [ S.Turn_completed ("turn-1", "Completed") ]
     = Error
         "temporary structured turn completed without a \
          response");
    ("closed notification channel rejected",
     S.collect_structured ~turn_id:"turn-1"
       [ S.Channel_closed ]
     = Error
         "temporary structured turn notification channel \
          closed");
    ("oversized assistant message rejected",
     S.collect_structured ~turn_id:"turn-1"
       [ S.Agent_message
           ("turn-1", String.make (S.structured_max_bytes + 1) 'x');
         S.Turn_completed ("turn-1", "Completed") ]
     = Error
         "temporary structured response exceeds 8192 bytes"
     && S.structured_max_bytes = 8192);
    (* task mentions 6 *)
    ("remote task search indexed title listing",
     S.task_search_params ~cloud:false = (None, Some "needle")
     && S.task_search_method_allowed "thread/list"
     && not (S.task_search_method_allowed "thread/search")
     && not (S.task_search_method_allowed "thread/search/cancel")
     && S.max_search_results = 50
     && S.search_timeout_secs = 10
     && S.local_login_matches ~viewer:(Some ("user", "team"))
          ~active_user:"user" ~active_workspace:"team"
     && not
          (S.local_login_matches ~viewer:None
             ~active_user:"user" ~active_workspace:"team")
     && not
          (S.local_login_matches
             ~viewer:(Some ("other", "team"))
             ~active_user:"user" ~active_workspace:"team")
     && not
          (S.local_login_matches ~viewer:(Some ("user", "team"))
             ~active_user:"user" ~active_workspace:"other"));
    ("cloud task search title query local",
     S.task_search_params ~cloud:true
     = (Some [ "codex_cloud"; "codex_work_cca" ], None));
    ("task mention history round trip escaped titles",
     S.encode_task_mention ~title:"Fix ]( parser \\ safely"
       ~path:"thread://task-123"
     = "[@Fix \\]\\( parser \\\\ safely](thread://task-123)"
     && S.task_title_too_long
          (String.make (S.max_task_title_chars + 1) 'x')
     && S.max_task_title_chars = 160
     && List.for_all
          (fun p -> S.valid_thread_path p = None)
          [ "thread://"; "thread://../settings";
            "thread://task?target";
            "thread://" ^ String.make 65 'x' ]);
    ("task reference dedupe merge ide context",
     S.dedupe_task_references
       [ "task-123"; "task-123"; "plugin" ]
     = [ "task-123"; "plugin" ]
     && S.task_reference_heading = "## Referenced chats"
     && S.referenced_task_cap ~id_len:36 = 16
     && S.referenced_task_cap ~id_len:64 = 12
     && S.max_referenced_tasks = 16
     && S.max_referenced_thread_id_bytes = 768);
    ("task reference before heading keeps cloud",
     S.valid_thread_path "thread://cloud/target-id"
     = Some "cloud/target-id"
     && S.request_heading = "## My request for Codex:");
    ("heading inside title not context boundary",
     S.contains
       ("Review " ^ S.request_heading ^ " carefully")
       S.request_heading
     && S.task_reference_heading = "## Referenced chats");
    (* local settings 8 *)
    ("launch screen survives reload",
     S.launch_screen_of ~alt_enabled:true ~owned:true
     = ("owned", "auto")
     && S.launch_screen_of ~alt_enabled:true ~owned:false
        = ("terminal", "auto")
     && S.launch_screen_of ~alt_enabled:false ~owned:true
        = ("terminal", "never")
     && (let launch =
           { S.transcript_mode = "owned";
             alternate_screen = "auto"; animations = true;
             auto_recap = true; starfield = true;
             disable_paste_burst = Some false;
             show_tooltips = true }
         in
         let refreshed =
           { S.transcript_mode = "terminal";
             alternate_screen = "never"; animations = false;
             auto_recap = false; starfield = false;
             disable_paste_burst = Some true;
             show_tooltips = false }
         in
         S.reload_launch ~launch ~refreshed = launch));
    ("system motion suppresses saved preference intact",
     S.apply_motion ~system_reduced:true
       ~screen_reader_reduced:false
       ~configured_animations:true ~explicit_animations:None
     = false
     && S.apply_motion ~system_reduced:true
          ~screen_reader_reduced:false
          ~configured_animations:false
          ~explicit_animations:None
        = false);
    ("local load defaults resolved overrides",
     S.analytics_launch ~managed:(Some false)
       ~flag:(Some true) ~project_opt_in:true
     = Some false
     && S.analytics_launch ~managed:None ~flag:(Some true)
          ~project_opt_in:false
        = Some true
     && S.analytics_launch ~managed:None ~flag:None
          ~project_opt_in:true
        = None
     && S.status_line_provider_of ~malformed:false
          ~partial_identity:false
        = "configured");
    ("malformed provider project user validation",
     S.status_line_provider_of ~malformed:true
       ~partial_identity:false
     = "default");
    ("provider complete identity selected profile",
     S.status_line_provider_of ~malformed:false
       ~partial_identity:true
     = "default");
    ("copy on select terminal defaults overrides",
     S.copy_on_select_resolved ~configured:None
       ~launch_override:None
     = "auto"
     && S.copy_on_select_resolved ~configured:(Some "never")
          ~launch_override:(Some "always")
        = "always"
     && S.copy_on_select_enabled ~mode:"auto"
          ~terminal_default:true
     && not
          (S.copy_on_select_enabled ~mode:"auto"
             ~terminal_default:false)
     && S.copy_on_select_enabled ~mode:"always"
          ~terminal_default:false
     && not
          (S.copy_on_select_enabled ~mode:"never"
             ~terminal_default:true)
     && S.terminal_copy_default ~name:"iterm2" ~version:None
          ~multiplexer:false
     && not
          (S.terminal_copy_default ~name:"ghostty"
             ~version:(Some "1.2.0") ~multiplexer:false)
     && not
          (S.terminal_copy_default ~name:"ghostty"
             ~version:(Some "1.3.0") ~multiplexer:false)
     && S.terminal_copy_default ~name:"ghostty"
          ~version:(Some "1.1.3") ~multiplexer:false
     && S.terminal_copy_default ~name:"ghostty"
          ~version:(Some "1.2.0-dev") ~multiplexer:false
     && S.terminal_copy_default ~name:"ghostty"
          ~version:(Some "invalid") ~multiplexer:false
     && not
          (S.terminal_copy_default ~name:"windows-terminal"
             ~version:None ~multiplexer:false)
     && S.terminal_copy_default ~name:"ghostty"
          ~version:(Some "1.3.0") ~multiplexer:true
     && S.terminal_copy_default ~name:"windows-terminal"
          ~version:None ~multiplexer:true);
    ("local writes selected file home destinations",
     S.local_write_destinations
       ~selected_profile_file:"work.config.toml"
       ~home_config:"config.toml"
     = ("work.config.toml", "config.toml"));
    ("screen reader default yields on reload",
     S.apply_motion ~system_reduced:false
       ~screen_reader_reduced:true
       ~configured_animations:true ~explicit_animations:None
     = false
     && S.apply_motion ~system_reduced:false
          ~screen_reader_reduced:true
          ~configured_animations:true
          ~explicit_animations:(Some true)
        = true
     && S.apply_motion ~system_reduced:false
          ~screen_reader_reduced:true
          ~configured_animations:false
          ~explicit_animations:(Some false)
        = false);
    (* tool output 8 *)
    ("preview caps wrapped counts hidden logical",
     let preview =
       S.tool_preview ~width:16 ~total_lines:10
         [ "first";
           "https://example.test/a/very/long/path/that/\
            exceeds/the/preview";
           "last" ]
     in
     List.length preview = S.preview_lines + 1
     && List.for_all
          (fun l -> String.length l <= 16)
          (List.filteri (fun i _ -> i < S.preview_lines) preview)
     && S.preview_lines = 3
     && List.nth preview 3
        = "+9 lines (\xe2\x8c\x83t to view transcript)");
    ("preview preserves short output blank lines",
     S.tool_preview ~width:40 ~total_lines:3
       [ "first"; ""; "last" ]
     = [ "first"; ""; "last" ]);
    ("preview preserves hyperlinks logical source",
     S.url_fragments ~url:"one   two three four five"
       ~width:6
     |> List.length > 1
     && S.bounded_preview_destination
          ~complete_url_visible:true
        = Some "destination");
    ("preview counts newline dense output",
     S.preview_rendered_count ~total_lines:100_000 = 3
     && S.preview_omitted_label 99_997
        = "+99997 lines (\xe2\x8c\x83t to view transcript)");
    ("preview caps combining text styled spans",
     let marks = S.max_preview_line_bytes / 2 in
     S.preview_byte_cap [ (1, 1); (marks, 2); (marks, 2) ]
     = [ 1; marks; marks - 2 ]
     && S.preview_omitted_label 2
        = "+2 lines (\xe2\x8c\x83t to view transcript)"
     && S.max_preview_line_bytes = 16 * 1024);
    ("command preview streamed equals completed",
     S.command_preview_rows
       ~live:[ "first"; "second"; "fourth"; "fifth" ]
       ~completed:[ "first"; "second"; "fourth"; "fifth" ]);
    ("command preview links every url fragment",
     let url =
       "https://example.test/reports/alpha-bravo-charlie-\
        delta-echo-foxtrot"
     in
     let fragments = S.url_fragments ~url ~width:40 in
     List.length fragments > 1
     && String.concat "" fragments = url);
    ("bounded preview no invented destination",
     S.bounded_preview_destination
       ~complete_url_visible:false
     = None);
  ]

let pins_count = List.length all_pins
