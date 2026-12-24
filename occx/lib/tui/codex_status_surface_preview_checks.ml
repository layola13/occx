(* Status-surface preview checks: body transcription.
   Upstream: chatwidget/tests/status_surface_previews.rs at
   52baeae (29 registered declarations), as
   ordered step scenarios over the statusline/title preview
   bodies already transcribed in the status surfaces.  Item
   lists, cached values, snapshot names and asserted lines
   follow upstream.  ococ overlap: mini footer shapes
   registered only; no replacement. *)

type step =
  | Setup of string
  | Check of string
  | Snapshot of string

type scenario = { steps : step list }

let scenario steps = { steps }
let chat = Setup "make_chatwidget_manual model_override=None"

(* ---- helpers ---- *)

(* status_preview_line_option: preview data status line for
   items with theme colors, as plain text option. *)
let status_preview_line_option items =
  scenario [ Check ("status_line_for_items [" ^ items ^ "] colors=true") ]

(* status_preview_line: the option, expected present. *)
let status_preview_line items =
  scenario [ Check ("expect status preview line [" ^ items ^ "]") ]

(* title_preview_line: preview_line_for_title_items over the
   terminal-title preview data, expected present. *)
let title_preview_line items =
  scenario [ Check ("expect terminal title preview line [" ^ items ^ "]") ]

(* combined_preview_snapshot: normalized
   "status line: ..\nterminal title: ..". *)
let combined_preview_snapshot status_items title_items =
  scenario
    [ Check
        ("status line: <" ^ status_items ^ ">\\nterminal title: <"
         ^ title_items ^ ">") ]

(* status_line_popup_snapshot: open setup, render bottom
   popup at width 100, strip OSC8, normalize paths. *)
let status_line_popup_snapshot () =
  scenario [ Setup "open_status_line_setup"; Snapshot "popup width 100" ]

let terminal_title_popup_snapshot () =
  scenario [ Setup "open_terminal_title_setup"; Snapshot "popup width 100" ]

(* cache_project_root: CachedProjectRootName for config cwd. *)
let cache_project_root root_name =
  scenario [ Setup ("project root cache = " ^ root_name) ]

(* cache_rate_limit_snapshot: primary 35% over 30 days,
   secondary 50% over 7 days, no credits/plan/reached type. *)
let cache_rate_limit_snapshot () =
  scenario
    [ Setup
        "rate limits primary 35% 43200min, secondary 50% \
         10080min, resets None" ]

(* ---- tests ---- *)

let thread_color_preview_matches_footer () =
  scenario
    [ chat;
      Setup "default colors fg (220,220,220) bg (20,20,20)";
      Setup "thread_id=42 thread_name=Named task";
      Check "items [ThreadName; ThreadTitle]";
      Check "for use_colors in [true;false]";
      Check "preview status_line_for_items = footer status_line_from_segments";
      Check "footer segments from status_line_value_for_item, id, no PR url";
      Snapshot "colors=true/false lines" ]

let status_surface_hostname_preview_uses_current_machine_hostname () =
  scenario
    [ chat;
      Check "status preview [Hostname] = os_host_name (present)" ]

let status_surface_preview_lines_live_only_snapshot () =
  scenario
    [ chat;
      Setup "cache root preview-live-root";
      Setup "branch feature/live-preview-branch";
      Setup "thread Live preview thread, plan progress (2,5)";
      Check
        "combined status [ProjectRoot;GitBranch;ThreadTitle] \
         title [Project;Thread;GitBranch;TaskProgress]";
      Snapshot "status_surface_previews_live_only" ]

let status_line_setup_popup_live_only_snapshot () =
  scenario
    [ chat;
      Setup "statusline feature enabled, root preview-live-root";
      Setup "branch feature/live-preview-branch, thread Live preview thread";
      Setup "status_line [project-name; git-branch; thread-title]";
      Snapshot "status_line_setup_popup_live_only" ]

let status_line_setup_popup_cloud_shows_only_builtin_settings () =
  scenario
    [ chat;
      Setup "statusline feature enabled, ThreadParamsMode::Cloud";
      Snapshot "status_line_setup_popup_native_cloud" ]

let status_surface_preview_lines_hardcoded_only_snapshot () =
  scenario
    [ chat;
      Check
        "combined status [ProjectRoot;GitBranch;ThreadTitle;\
         Permissions;ApprovalMode] title [Thread;GitBranch;\
         TaskProgress]";
      Snapshot "status_surface_previews_hardcoded_only" ]

let thread_title_falls_back_to_thread_id_when_unnamed () =
  scenario
    [ chat; Setup "thread_id=new, unnamed";
      Check "status [ThreadTitle] = thread_id";
      Check "title [Thread] = thread_id" ]

let status_line_setup_popup_hardcoded_only_snapshot () =
  scenario
    [ chat;
      Setup
        "status_line [project-name; git-branch; thread-title; \
         profile; provider]";
      Snapshot "status_line_setup_popup_hardcoded_only" ]

let status_line_setup_popup_workspace_headline_snapshot () =
  scenario
    [ chat;
      Setup "headline Workspace maintenance starts at 5pm";
      Setup "status_line [workspace-headline]";
      Snapshot "status_line_setup_popup_workspace_headline" ]

let status_surface_preview_lines_mixed_snapshot () =
  scenario
    [ chat;
      Setup "branch feature/mixed-preview, thread Mixed preview thread";
      Check
        "combined status [ProjectRoot;GitBranch;ThreadTitle] \
         title [Project;Thread;TaskProgress]";
      Snapshot "status_surface_previews_mixed" ]

let status_surface_preview_lines_rate_limits_snapshot () =
  scenario
    [ chat; Setup "cache_rate_limit_snapshot";
      Check
        "combined status/title [FiveHourLimit; WeeklyLimit]";
      Snapshot "status_surface_previews_rate_limits" ]

let thread_usage_setup usd_micros =
  [ chat;
    Setup "thread_id=new, backend auth, PlanType::Business";
    Setup "status_line and terminal_title [thread-credits; estimated-thread-cost]";
    Setup "refresh_status_surfaces";
    Check "rx yields AppEvent::RefreshThreadUsage request_id";
    Check
      ("finish_thread_usage_refresh Available credits 5200000 \
        micros, usd " ^ usd_micros ^ ", native None, groups []") ]

let status_surface_preview_lines_thread_usage_snapshot () =
  scenario
    (thread_usage_setup "Some 210000"
     @ [ Check "combined [ThreadCredits; EstimatedThreadCost] both surfaces";
         Snapshot "status_surface_previews_thread_usage" ])

let status_surface_thread_usage_previews_omit_unavailable_usd_estimates () =
  scenario
    (thread_usage_setup "None"
     @ [ Check "status [ThreadCredits;EstimatedThreadCost] = 5.2 credits";
         Check "title [ThreadCredits;EstimatedThreadCost] = 5.2 credits" ])

let status_surface_preview_omits_unavailable_rate_limit_items () =
  scenario
    [ chat;
      Setup "rate limit primary 9% weekly window, secondary None";
      Check "status option [FiveHourLimit] = None";
      Check "status [FiveHourLimit;WeeklyLimit] = weekly 91% left";
      Check "title [FiveHourLimit;WeeklyLimit] = weekly 91% left" ]

let status_line_setup_popup_rate_limits_snapshot () =
  scenario
    [ chat; Setup "cache_rate_limit_snapshot";
      Setup "status_line [five-hour-limit; weekly-limit]";
      Snapshot "status_line_setup_popup_rate_limits" ]

let status_line_setup_popup_mixed_snapshot () =
  scenario
    [ chat;
      Setup "ChatGPT account, Feature::CliDaybreak on, daybreak on";
      Setup "branch feature/mixed-preview, thread Mixed preview thread";
      Setup "status_line [project-name; git-branch; thread-title; daybreak]";
      Snapshot "status_line_setup_popup_mixed" ]

let terminal_title_setup_popup_live_only_snapshot () =
  scenario
    [ chat;
      Setup "root preview-live-root, branch feature/live-preview-branch";
      Setup "thread Live preview thread, plan progress (2,5)";
      Setup
        "terminal_title [project-name; thread-title; git-branch; \
         task-progress]";
      Snapshot "terminal_title_setup_popup_live_only" ]

let terminal_title_setup_popup_hardcoded_only_snapshot () =
  scenario
    [ chat;
      Setup "terminal_title [thread-title; git-branch; task-progress]";
      Snapshot "terminal_title_setup_popup_hardcoded_only" ]

let terminal_title_setup_popup_mixed_snapshot () =
  scenario
    [ chat;
      Setup "ChatGPT account, CliDaybreak on, daybreak on";
      Setup "thread Mixed preview thread";
      Setup
        "terminal_title [project-name; thread-title; task-progress; \
         daybreak]";
      Snapshot "terminal_title_setup_popup_mixed" ]

let terminal_title_setup_popup_rate_limits_snapshot () =
  scenario
    [ chat; Setup "cache_rate_limit_snapshot";
      Setup "terminal_title [five-hour-limit; weekly-limit]";
      Snapshot "terminal_title_setup_popup_rate_limits" ]

let terminal_title_setup_popup_thread_usage_snapshot () =
  scenario
    [ chat;
      Setup "terminal_title [thread-credits; estimated-thread-cost]";
      Snapshot "terminal_title_setup_popup_thread_usage" ]

let missing_project_root_uses_different_status_and_title_preview_sources () =
  scenario
    [ chat;
      Check "status [ProjectRoot] = my-project";
      Check "title [Project] = project";
      Setup "remote connection Cloud, cwd D:\\workspace\\remote";
      Snapshot "remote" ]

let terminal_title_preview_uses_title_truncation_for_live_values () =
  scenario
    [ chat;
      Setup
        "thread This thread title is intentionally much longer \
         than forty-eight characters";
      Setup
        "branch feature/this-branch-name-is-intentionally-longer-\
         than-thirty-two";
      Check "title [Thread;GitBranch] preview";
      Check "thread truncated to 48 chars, branch to 32";
      Check "preview = truncated_thread | truncated_branch" ]

let all_scenarios =
  [ thread_color_preview_matches_footer ();
    status_surface_hostname_preview_uses_current_machine_hostname ();
    status_surface_preview_lines_live_only_snapshot ();
    status_line_setup_popup_live_only_snapshot ();
    status_line_setup_popup_cloud_shows_only_builtin_settings ();
    status_surface_preview_lines_hardcoded_only_snapshot ();
    thread_title_falls_back_to_thread_id_when_unnamed ();
    status_line_setup_popup_hardcoded_only_snapshot ();
    status_line_setup_popup_workspace_headline_snapshot ();
    status_surface_preview_lines_mixed_snapshot ();
    status_surface_preview_lines_rate_limits_snapshot ();
    status_surface_preview_lines_thread_usage_snapshot ();
    status_surface_thread_usage_previews_omit_unavailable_usd_estimates ();
    status_surface_preview_omits_unavailable_rate_limit_items ();
    status_line_setup_popup_rate_limits_snapshot ();
    status_line_setup_popup_mixed_snapshot ();
    terminal_title_setup_popup_live_only_snapshot ();
    terminal_title_setup_popup_hardcoded_only_snapshot ();
    terminal_title_setup_popup_mixed_snapshot ();
    terminal_title_setup_popup_rate_limits_snapshot ();
    terminal_title_setup_popup_thread_usage_snapshot ();
    missing_project_root_uses_different_status_and_title_preview_sources ();
    terminal_title_preview_uses_title_truncation_for_live_values () ]
