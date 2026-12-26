(* Misc-area small modules depth (T7 stub-clearing round).
   Upstream (all codex-rs/tui/src/, 52baeae):
   analytics/{activity_chart/palette,chats,chrome,dashboard,
   data,hints,models,mouse,panels,plan,plan_panel,plot,
   plot/{annotations,layout,painting},render,styles,summary,
   tasks,tokens,tool_panel}, app_backtrack/{browsing,
   legacy_input,prompt_navigation}, app_server_session/
   {account,cloud_fork,daybreak_api_key_compat,events,
   external_agent_config,fs/{cloud_preview,windows_preview},
   launch_overrides,network_policy,provider_selection,
   read_state,realtime,statusline,thread_list,web_search},
   backend_banners/{actions,render}, bin/md-events,
   clipboard_copy/{primary,wsl}, clipboard_paste/{image_job,
   macos,text,windows,wsl_image}, config_panel/{input,toggle},
   custom_terminal/cursor, dot/{cell,mod,reactions,replies,
   session,session_chip,transport/{automation,catalog},
   typing}, empty_state_animation/{geometry,lighting,paths,
   policy,renderer,sequence}, external_agent_config_
   migration/{render,source}, image_decode/jpeg/entropy,
   inline_visualization/viewer, keymap_setup/{capture,debug},
   markdown_copy/block, markdown_render/{inline_directives,
   list_spacing,mermaid,preferences,question_preview,source_
   tables,streaming,task_lists,web_links}, pager_overlay/
   scrolling, pets/{asset_pack,catalog,frames,preview},
   reactive/{edits,task}, recap/{audio,film,history/compact,
   ocean,ocean/rays,score,tools}, resume_picker/{archive,
   catalog,layout,page_loading}, session_lock/{linux,macos,
   windows}, sidebar_chooser/file_list, sidebar_file/linux,
   status_indicator_widget/{header,timer}, statusline_
   provider/{descriptor,discovery,inventory}, system_sleep/
   {macos,windows}, terminal_capabilities/{ambiguous_width,
   images,primary,resize_reflow_cap,terminal_identity,
   terminal_probe/{startup_replay,windows_replay},tmux,tmux_
   clipboard}, terminal_hyperlinks/{paragraph,source},
   thread_transcript/{activity_pages,computer_groups,
   exploration_groups,other_items}, transcript_image/
   {background,composer,local}, transcript_view/{activity,
   bookmark,composer_gap,document,follow_control,history_
   scroll,image_requests,prompt_header,search_footer,search_
   presentation,select_mode/yank,snapshot,text_blocks,text_
   images,text_logical,turn_tip}, tui/{frame_rate_limiter,
   image_cells,input_boundary,link_pointer,notification_
   preview,palette_source,screen_size,scrollback,selection_
   clipboard,size_monitor,windows_key_sequence}, ui_tree/
   {decode,render/{allocate,cache,constraints,output,trace},
   typescript} (.rs each).
   ococ reuse: lib/tui_notty.ml paint/events, lib/mini.ml
   scrollback are engines at wiring; semantics below codex. *)

(* ================= analytics ================= *)
(* activity_chart/palette.rs *)
let empty_cell_glyph = "□"
let active_cell_glyph = "■"
let bar_cell_glyph = "█"

(* Intensity bucket 0..4 for activity chart cells. *)
let activity_bucket ~value ~peak =
  if value <= 0. || peak <= 0. then 0
  else
    min 4 (1 + int_of_float (value /. peak *. 3.99))

let activity_glyph bucket =
  if bucket = 0 then empty_cell_glyph else active_cell_glyph

(* models.rs *)
type account_kind = Account_consumer | Account_business
  | Account_enterprise | Account_unknown_kind

type analytics_report =
  | Report_usage
  | Report_credits
  | Report_messages
  | Report_plugins
  | Report_skills

type analytics_grouping =
  | Group_feature
  | Group_model
  | Group_surface
  | Group_task_start
  | Group_speed
  | Group_reasoning
  | Group_token_type

type analytics_unit =
  | Unit_relative_usage
  | Unit_credits
  | Unit_count
  | Unit_tokens

type analytics_value = {
  value_key : string;
  value_label : string;
  value_amount : float;
}

type analytics_day = {
  day_date : string;
  day_total : float;
  day_values : analytics_value list;
}

type analytics_history = {
  history_unit : analytics_unit;
  history_days : analytics_day list;
}

(* data.rs: grouping labels + Load state + value format *)
let grouping_labels =
  [
    "Surface"; "Feature"; "Model"; "Turn start"; "Speed";
    "Reasoning"; "Token type";
  ]

type 'a load_state =
  | Load_loading
  | Load_ready of 'a
  | Load_unavailable
  | Load_error of string

let load_error_messages =
  [
    "Request interrupted. Press R to retry.";
    "Request timed out. Press R to retry.";
    "Loading…";
  ]

let format_analytics_value v =
  if abs_float v < 0.000001 then "0"
  else if abs_float v < 0.01 then Printf.sprintf "%.4f" v
  else Printf.sprintf "%.2f" v

(* chrome.rs / hints.rs / mouse.rs / panels.rs / styles.rs /
   summary.rs *)
let analytics_tabs =
  [
    "Overview"; "Tokens"; "Usage"; "Credits"; "Messages";
    "Plugins"; "Skills"; "Chats"; "Plan";
  ]

let analytics_tab_hint count =
  Printf.sprintf "Tab / Shift-Tab · next / previous report · 1–%d · open a report directly"
    count

type analytics_panel = {
  panel_lines : string list;
  panel_selection : int * int;
  chart_bands : int;
}

(* chats.rs / tasks.rs *)
type analytics_chat = {
  chat_title : string;
  chat_usage : string option;
}

let chat_usage_unavailable = "Chat usage unavailable"
let chat_listing_timed_out = "Chat listing timed out. Press R to retry."
let untitled_chat = "Untitled chat"

let chat_listing_repeated_cursor =
  "Chat listing repeated a cursor. Press R to retry."

(* dashboard.rs / render.rs *)
let dashboard_notes =
  [
    "All models";
    "30d active · lifetime credits";
    "No recent local chats.";
    "Local chats · excludes subagents";
    "Some estimates unavailable";
  ]

let analytics_unavailable_account =
  "Analytics is not available for this account type."

(* plan.rs / plan_panel.rs *)
type plan_period = {
  period_id : string;
  period_complete : bool;
  period_used : float option;
}

let plan_errors =
  [
    "Invalid plan history timestamp.";
    "Plan history contains too many periods.";
    "Unsupported plan history window.";
    "Invalid plan history period.";
  ]

let plan_panel_titles = [ "5-hour limits"; "Weekly limits" ]

let plan_no_periods = "No limit periods in this date range"
let plan_not_available_yet = "Limit history isn't available yet"

(* plot.rs / plot/{annotations,layout,painting}.rs *)
type plot_band = Band_positive | Band_negative

type plot_layout = {
  plot_width : int;
  plot_height : int;
  axis_width : int;
  plot_count : int;
  plot_start : int;
  baseline : int;
  marker_row : int;
}

let plot_layout_new ~width ~height ~count =
  let axis_width = 6 in
  {
    plot_width = max 0 (width - axis_width);
    plot_height = height;
    axis_width;
    plot_count = count;
    plot_start = axis_width;
    baseline = max 0 (height - 2);
    marker_row = max 0 (height - 1);
  }

let plot_center layout index =
  if layout.plot_count <= 0 then layout.plot_start
  else
    layout.plot_start
    + (index * layout.plot_width / layout.plot_count)

(* Bar height scaled to peak. *)
let plot_bar_height ~value ~peak ~height =
  if peak <= 0. then 0
  else int_of_float (value /. peak *. float_of_int height)

(* tokens.rs *)
let token_errors =
  [
    "Invalid token report date.";
    "Token breakdown is not available in this report.";
    "Invalid token count.";
    "Token counts were not reported.";
  ]

(* tool_panel.rs: display-name casing *)
let tool_display_name = function
  | "pr" -> "PR"
  | "cli" -> "CLI"
  | "api" -> "API"
  | "ide" -> "IDE"
  | "mcp" -> "MCP"
  | "sdk" -> "SDK"
  | "ui" -> "UI"
  | "tui" -> "TUI"
  | "openai" -> "OpenAI"
  | other -> other

(* ================= app_backtrack ================= *)
type browsing_origin = Browse_owned | Browse_overlay | Browse_inline

type backtrack_state = {
  nth_user_message : int;
  browsing : bool;
}

let backtrack_reset = { nth_user_message = 0; browsing = false }

let prompt_navigation_hints =
  [ ("↑↓/jk", "scroll"); ("←→/hl", "prompts") ]

(* ================= app_server_session ================= *)
type session_account = {
  account_display : string option;
  account_plan : string option;
  requires_openai_auth : bool;
}

let account_provider_mismatch =
  "the server's account details do not match this chat's provider"

let cloud_fork_errors =
  [
    "Cloud connection unavailable";
    "Cloud fork failed";
    "Cloud returned an invalid fork ID. Check your chats before retrying.";
  ]

let daybreak_forwarding_id = "tui-daybreak-forwarding"

type app_server_session_event = {
  event_backend_id : string;
  event_name : string;
}

let external_agent_config_errors =
  [
    "externalAgentConfig/detect failed during external agent import";
    "externalAgentConfig/import failed during external agent import";
  ]

let cloud_preview_errors =
  [
    "Cloud computer is no longer available.";
    "This link does not identify a Cloud computer.";
    "Missing Cloud working directory.";
    "File is outside this Cloud workspace.";
  ]

type preview_error =
  | Preview_timeout
  | Preview_temporary
  | Preview_too_large
  | Preview_outside_workspace

let preview_error_message = function
  | Preview_timeout -> "Preview timed out"
  | Preview_temporary -> "Preview temporarily unavailable"
  | Preview_too_large -> "File exceeds the 8 MiB preview limit"
  | Preview_outside_workspace ->
      "File is outside the current workspace"

type launch_overrides = {
  override_service_tier : string option option;
  override_model : string option;
  override_effort : string option;
}

let launch_override_keys =
  [
    "allow_login_shell"; "default_permissions"; "features";
    "network"; "permissions"; "personality";
    "sandbox_workspace_write"; "shell_environment_policy";
  ]

let network_policy_unavailable =
  "App server application network policy unavailable"

let default_model_provider = "openai"

type read_state_conflict = { conflict_reason : string }

let realtime_errors =
  [
    "thread/realtime/start failed in TUI";
    "thread/realtime/stop failed in TUI";
    "thread/realtime/appendSpeech failed in TUI";
  ]

let statusline_managed_fallback =
  "Could not verify managed status line settings, using the built-in footer"

let cloud_originators = [ "codex_cloud"; "codex_work_cca" ]

type web_search_mode = Search_cached | Search_live | Search_indexed

let web_search_mode_name = function
  | Search_cached -> "cached"
  | Search_live -> "live"
  | Search_indexed -> "indexed"

(* ================= backend_banners ================= *)
let usage_url = "https://chatgpt.com/settings/usage"

let workspace_usage_url =
  "https://chatgpt.com/admin/usage-limits/workspace"

type banner_action =
  | Banner_open_url of string
  | Banner_notify_owner
  | Banner_reset_usage

let banner_action_name = function
  | Banner_open_url _ -> "view_usage"
  | Banner_notify_owner -> "notify_owner"
  | Banner_reset_usage -> "reset_usage"

let banner_action_ids =
  [
    "notify_owner"; "contact_owner"; "request_increase";
    "reset_usage"; "add_credits"; "buy_credits"; "buy_reset";
    "view_usage"; "request_increase_usage_settings";
    "view_workspace_usage";
  ]

(* ================= bin/md-events ================= *)
let md_events_read_error e = "failed to read stdin: " ^ e

(* ================= clipboard ================= *)
let primary_selection_unavailable =
  "X11 primary selection unavailable"

let wsl_clipboard_errors =
  [
    "could not start Windows clipboard writer";
    "PowerShell is unavailable in the system PATH";
    "Windows clipboard unavailable on this platform";
    "clipboard setup timed out";
  ]

let image_job_timeout_seconds = 5

type image_job_progress = Image_writing | Image_done

let image_job_errors =
  [
    "image read is still busy";
    "clipboard image paste cancelled";
    "image worker stopped";
  ]

let macos_image_types = [ "public.png"; "public.tiff"; "public.jpeg" ]

let clipboard_text_errors =
  [
    "Windows clipboard reader is unavailable";
    "could not start clipboard reader";
    "clipboard text is unavailable over SSH";
    "clipboard reader has no output";
    "could not read clipboard text";
    "clipboard text is not UTF-8";
  ]

let bmp_header_bytes = 14
let bmp_v5_header_bytes = 124

let bmp_errors =
  [
    "incomplete bitmap pixel data";
    "bitmap exceeds the BMP file size limit";
  ]

let wsl_image_missing_pipe = "missing clipboard pipe"

(* ================= config_panel ================= *)
type config_toggle =
  | Toggle_animations
  | Toggle_automatic_recaps
  | Toggle_auto_close_command_center
  | Toggle_collapse_turn_details
  | Toggle_composer_stars
  | Toggle_notifications
  | Toggle_paste_detection
  | Toggle_start_in_vim_mode

type copy_on_select = Copy_auto | Copy_always | Copy_never

let copy_on_select_name = function
  | Copy_auto -> "auto"
  | Copy_always -> "always"
  | Copy_never -> "never"

type config_preference =
  | Pref_toggle of config_toggle * bool
  | Pref_copy_on_select of copy_on_select
  | Pref_mouse_scroll_speed of float
  | Pref_notification_condition of string
  | Pref_right_click_paste of bool

(* ================= custom_terminal/cursor ================= *)
type cursor_style = Cursor_block | Cursor_bar | Cursor_underline
  | Cursor_hidden

let cursor_style_sequence = function
  | Cursor_block -> "\x1b[2 q"
  | Cursor_bar -> "\x1b[6 q"
  | Cursor_underline -> "\x1b[4 q"
  | Cursor_hidden -> "\x1b[?25l"

(* ================= dot ================= *)
type dot_header = {
  dot_name : string;
  dot_activity : string option;
}

let dot_header_line h =
  "● " ^ h.dot_name
  ^ (match h.dot_activity with
     | Some a -> " · " ^ a
     | None -> "")

type dot_open_origin =
  | Dot_from_command_center
  | Dot_from_conversation
  | Dot_from_side_conversation of string

type dot_message_action =
  | Dot_react
  | Dot_reply of string
  | Dot_exchange of string

type dot_reply_focus = Focus_messages | Focus_composer

let dot_reaction_picker_id = "dot-reaction"
let dot_latest_hint = "+ react to latest"

let dot_reaction_choices =
  [
    ("👍", "Thumbs up", "like yes approve");
    ("❤️", "Heart", "love");
    ("🎉", "Party", "celebrate congrats");
    ("👀", "Eyes", "looking seen");
    ("🙏", "Thanks", "please thanks");
  ]

let dot_reaction_title = "React to message"
let dot_message_unavailable = "Message unavailable"

let dot_reply_errors =
  [
    "You can only reply to messages from your Dot.";
    "This message is unavailable for replies.";
    "Original message unavailable";
    "Original message deleted";
  ]

let dot_reply_quote ~author =
  Printf.sprintf "↪ Replying to %s · Esc cancel" author

let dot_replies_label count =
  if count = 1 then "1 reply ›"
  else Printf.sprintf "View replies › (%d)" count

type dot_session_link = {
  link_thread_id : string;
  link_title : string;
  link_state : string;
}

let dot_session_states =
  [
    "Managed session"; "Status unavailable"; "Unavailable in TUI";
    "Waiting on you"; "Running"; "Failed"; "Done"; "Interrupted";
    "Idle";
  ]

type dot_catalog_entry = {
  entry_id : string;
  entry_display_name : string;
  entry_is_primary : bool;
}

let dot_catalog_page_limit = 25
let dot_catalog_repeated_cursor = "Dot catalog repeated a cursor"

type dot_typing_label = {
  typing_emoji : string option;
  typing_text : string option;
}

let dot_typing_line label =
  match (label.typing_emoji, label.typing_text) with
  | Some e, Some t -> e ^ " " ^ t
  | Some e, None -> e
  | None, Some t -> t
  | None, None -> "typing"

(* ================= empty_state_animation ================= *)
let animation_grid = 160
let animation_extent = 1.08
let animation_samples = 8
let animation_max_columns = 60
let animation_max_rows = 24
let animation_half_depth = 0.1642880353482906
let animation_wobble = 0.11242630996974184
let animation_grain_phase = 3.8990964158506114
let static_fade_ms = 400
let static_opacity = 0.18
let animation_loop_seconds = 7.2
let animation_spin_ms = 10_800

type animation_presentation =
  | Presentation_hidden
  | Presentation_animated
  | Presentation_faded

type lighting = {
  background : float * float * float;
  key_light : float * float * float;
  shadow : float * float * float;
  fill : float * float * float;
  rim : float * float * float;
  highlight : float * float * float;
}

(* Braille dot bits for 2x4 cell (renderer.rs DOT_BITS). *)
let braille_dot_bits =
  [| 0x01; 0x08; 0x02; 0x10; 0x04; 0x20; 0x40; 0x80 |]

let braille_char dots =
  (* U+2800 + dots, UTF-8 encoded *)
  let cp = 0x2800 + dots in
  let b = Bytes.create 3 in
  Bytes.set b 0 (Char.chr (0xE0 lor (cp lsr 12)));
  Bytes.set b 1 (Char.chr (0x80 lor ((cp lsr 6) land 0x3F)));
  Bytes.set b 2 (Char.chr (0x80 lor (cp land 0x3F)));
  Bytes.to_string b

(* ================= external_agent_config_migration ================= *)
type migration_source = Source_claude_code | Source_cursor

let migration_source_id = function
  | Source_claude_code -> "claude-code"
  | Source_cursor -> "cursor"

let migration_source_label = function
  | Source_claude_code -> "Claude Code"
  | Source_cursor -> "Cursor"

let migration_lines =
  [
    "Bring over supported setup from another coding agent.";
    "Codex may add files to your current project folder.";
    "Your existing setup will not be changed.";
    "Choose items to bring over.";
  ]

(* ================= image_decode/jpeg/entropy ================= *)
type jpeg_bits = { jpeg_bytes : string; jpeg_pos : int }

let jpeg_next_bit b =
  if b.jpeg_pos >= String.length b.jpeg_bytes * 8 then (b, 0)
  else
    let byte = Char.code b.jpeg_bytes.[b.jpeg_pos / 8] in
    let bit = (byte lsr (7 - (b.jpeg_pos mod 8))) land 1 in
    ({ b with jpeg_pos = b.jpeg_pos + 1 }, bit)

(* ================= inline_visualization/viewer ================= *)
let fragment_placeholder =
  "<!--__INLINE_VISUALIZATION_FRAGMENT__-->"

let viewer_directory_name = ".codex-viewers"

let escape_html s =
  let buf = Buffer.create (String.length s) in
  String.iter
    (fun c ->
      match c with
      | '&' -> Buffer.add_string buf "&amp;"
      | '<' -> Buffer.add_string buf "&lt;"
      | '>' -> Buffer.add_string buf "&gt;"
      | '"' -> Buffer.add_string buf "&quot;"
      | '\'' -> Buffer.add_string buf "&#39;"
      | c -> Buffer.add_char buf c)
    s;
  Buffer.contents buf

let render_fragment ~template ~fragment =
  let plen = String.length fragment_placeholder in
  let rec find i =
    if i + plen > String.length template then None
    else if String.sub template i plen = fragment_placeholder then
      Some i
    else find (i + 1)
  in
  match find 0 with
  | None -> template
  | Some i ->
      String.sub template 0 i ^ fragment
      ^ String.sub template (i + plen)
          (String.length template - i - plen)

(* ================= keymap_setup ================= *)
let keymap_capture_title = "Remap Shortcut"

let keymap_capture_lines ~action ~current ~chord =
  [
    keymap_capture_title;
    "Action: " ^ action;
    "Current: " ^ current;
    (if chord then
       "Press the first key, then the second. Esc cancels."
     else "Press the new key now. Esc cancels.");
  ]

let missing_key_hint_delay_seconds = 3

let short_missing_key_hint =
  "Tip: Codex can only inspect keys your terminal sends."

let keymap_debug_title = "Keypress Inspector"

let keymap_debug_prompt =
  "Press any key to see what Codex receives. Esc is inspected; Ctrl+C closes."

(* ================= markdown_copy/block ================= *)
type markdown_block_kind =
  | Block_paragraph
  | Block_heading of int
  | Block_code
  | Block_quote
  | Block_list
  | Block_item
  | Block_table

let markdown_block_label = function
  | Block_paragraph -> "paragraph"
  | Block_heading _ -> "heading"
  | Block_code -> "code block"
  | Block_quote -> "blockquote"
  | Block_list -> "list"
  | Block_item -> "list item"
  | Block_table -> "table"

(* ================= markdown_render ================= *)
let followup_directive = ":codex-followup"
let file_citation_directive = "codex-file-citation"

type list_spacing = Spacing_after_multiline | Spacing_compact
  | Spacing_uniform

let mermaid_errors =
  [
    "This Mermaid diagram uses features the terminal renderer doesn't support.";
    "This Mermaid diagram doesn't fit the current terminal width.";
    "This Mermaid diagram exceeds the terminal renderer's limits.";
  ]

type document_links = Links_disabled | Links_local | Links_cloud

let task_list_marker checked = if checked then "[x] " else "[ ] "

(* Web link destination hidden when label already shows it. *)
let hide_web_link_destination ~label ~destination =
  label = destination

type streaming_markdown = {
  stream_lines : string list;
  pending_math : bool;
  has_reference_link_definition : bool;
}

(* ================= pager_overlay/scrolling ================= *)
let pager_scroll_offset ~offset ~delta ~total ~height =
  max 0 (min (offset + delta) (max 0 (total - height)))

(* ================= pets ================= *)
let pet_pack_version = "v1"
let pet_pack_dir = "cache/tui-pets"
let pet_cdn_base_url = "https://persistent.oaistatic.com/codex/pets/v1"
let pet_download_timeout_seconds = 60
let pet_max_download_bytes = 4 * 1024 * 1024
let pet_frame_width = 192
let pet_frame_height = 208
let pet_frame_columns = 8
let pet_frame_rows = 9
let pet_spritesheet_width = pet_frame_width * pet_frame_columns
let pet_spritesheet_height = pet_frame_height * pet_frame_rows

type builtin_pet = {
  pet_id : string;
  pet_display_name : string;
  pet_description : string;
  spritesheet_file : string;
}

let builtin_pets =
  [
    {
      pet_id = "codex";
      pet_display_name = "Codex";
      pet_description = "The original Codex companion";
      spritesheet_file = "codex-spritesheet-v4.webp";
    };
    {
      pet_id = "dewey";
      pet_display_name = "Dewey";
      pet_description = "A tidy duck for calm workspace days";
      spritesheet_file = "dewey-spritesheet-v4.webp";
    };
    {
      pet_id = "fireball";
      pet_display_name = "Fireball";
      pet_description = "A spirited flame";
      spritesheet_file = "fireball-spritesheet-v4.webp";
    };
  ]

let pet_frame_filename index =
  Printf.sprintf "frame_%03d.png" index

let pet_frame_offset index =
  let col = index mod pet_frame_columns in
  let row = index / pet_frame_columns in
  (col * pet_frame_width, row * pet_frame_height)

type pet_preview_status =
  | Pet_hidden
  | Pet_loading
  | Pet_disabled
  | Pet_ready
  | Pet_error

let pet_preview_label = function
  | Pet_loading -> "Loading preview..."
  | Pet_disabled -> "Terminal pets disabled"
  | Pet_error -> "Preview unavailable"
  | Pet_hidden -> "No pet will be shown."
  | Pet_ready -> ""

(* ================= reactive ================= *)
type 'a reactive_edit = {
  edit_id : string;
  edit_value : 'a;
  acknowledged : bool;
}

type 'a reactive_edits = {
  confirmed : 'a option;
  pending_edits : 'a reactive_edit list;
}

let reactive_apply edits edit =
  {
    edits with
    pending_edits = edits.pending_edits @ [ edit ];
  }

let reactive_acknowledge edits edit_id =
  match
    List.find_opt (fun e -> e.edit_id = edit_id) edits.pending_edits
  with
  | None -> edits
  | Some edit ->
      {
        confirmed = Some edit.edit_value;
        pending_edits =
          List.filter (fun e -> e.edit_id <> edit_id)
            edits.pending_edits;
      }

(* ================= recap ================= *)
let recap_sample_rate = 48_000
let recap_ocean_width = 320
let recap_ocean_height = 144

type recap_scene =
  | Scene_opening
  | Scene_rays
  | Scene_bells
  | Scene_model
  | Scene_colony
  | Scene_curl
  | Scene_farewell

type recap_card = {
  card_scene : recap_scene;
  card_title : string;
  card_lines : string list;
  card_start : float;
  card_seconds : float;
}

let recap_weekdays =
  [
    "Monday"; "Tuesday"; "Wednesday"; "Thursday"; "Friday";
    "Saturday"; "Sunday";
  ]

type recap_voice = Voice_floor | Voice_wash | Voice_silk
  | Voice_mallet

let recap_arc =
  [ (0.0, 0.0); (2.9, 0.78); (11.5, 0.89); (17.1, 0.95) ]

type recap_tools = {
  tool_agents : string list;
  tool_calls : string list;
  unkeyed_searches : int;
  tool_images : string list;
}

let recap_tools_count t =
  List.length t.tool_calls + t.unkeyed_searches

(* ================= resume_picker ================= *)
type archive_state = Archive_idle | Archive_pending
  | Archive_restoring

let resume_archive_errors =
  [
    "Selected session does not have a thread ID.";
    "Use /archive to archive the current session and exit.";
  ]

let resume_min_list_rows = 6

type page_load_mode = Load_state_db_only | Load_store_default

type pagination_state = {
  next_cursor : string option;
  scanned_files : int;
  reached_scan_cap : bool;
  page_loading : bool;
}

let pagination_next_page s =
  if s.page_loading || s.reached_scan_cap then None
  else s.next_cursor

(* ================= session_lock / system_sleep ================= *)
let login1_service = "org.freedesktop.login1"
let login1_session_interface = "org.freedesktop.login1.Session"

let is_graphical_user_session ~kind ~class_ =
  kind = "x11" || kind = "wayland" || kind = "tty"
  && class_ <> "manager" && class_ <> "manager-early"

let macos_lock_keys =
  [ "CGSSessionScreenIsLocked"; "CGSSessionScreenLockedTime" ]

(* ================= sidebar_chooser / sidebar_file ================= *)
type chooser_directory = {
  chooser_entries : string list;
  chooser_choice : int;
  chooser_loading : bool;
}

let chooser_empty = "No entries to show"
let chooser_opening = "Opening…"
let chooser_timeout_seconds = 120
let desktop_portal_unavailable = "Desktop portal unavailable"
let file_monitoring_unavailable = "File monitoring unavailable"
let file_changed_reopen = "File changed. Reopen preview."
let portal_desktop = "org.freedesktop.portal.Desktop"
let portal_object = "/org/freedesktop/portal/desktop"
let portal_open_uri = "org.freedesktop.portal.OpenURI"

(* ================= status_indicator_widget ================= *)
(* Reasoning header: bold lead-in extracted from first line. *)
let status_header_of_reasoning line =
  let t =
    Codex_markdown_table_render.trim_whitespace line
  in
  if String.length t >= 4 && String.sub t 0 2 = "**" then
    match String.index_from_opt t 2 '*' with
    | Some i when i + 1 < String.length t && t.[i + 1] = '*' ->
        Some (String.sub t 2 (i - 2))
    | _ -> None
  else None

type status_timer = {
  elapsed_running_ms : int;
  last_resume_ms : int;
  timer_paused : bool;
}

let status_timer_elapsed t now_ms =
  if t.timer_paused then t.elapsed_running_ms
  else t.elapsed_running_ms + (now_ms - t.last_resume_ms)

let status_timer_pause t now_ms =
  {
    elapsed_running_ms = status_timer_elapsed t now_ms;
    last_resume_ms = now_ms;
    timer_paused = true;
  }

let status_timer_resume t now_ms =
  { t with last_resume_ms = now_ms; timer_paused = false }

(* ================= statusline_provider ================= *)
type statusline_descriptor = {
  provider_id : string;
  provider_title : string;
  provider_uri : string;
}

let statusline_inventory_head_start_seconds = 2
let statusline_max_concurrent_probes = 4

let statusline_inventory_errors =
  [
    "MCP inventory repeated a cursor";
    "targeted MCP inventory returned more than one server";
  ]

(* ================= terminal_capabilities ================= *)
let ambiguous_width_is_wide ~east_asian_wide = east_asian_wide

let iterm2_kitty_min_version = (3, 6, 0)

type fullscreen_graphics =
  | Graphics_inline
  | Graphics_kitty
  | Graphics_quadrants
  | Graphics_quadrants_dark_gaps

type image_protocol = Protocol_kitty | Protocol_kitty_local_file
  | Protocol_sixel

type pet_image_unsupported =
  | Unsupported_virtual_placement
  | Unsupported_unsafe_pane
  | Unsupported_upgrade_required
  | Unsupported_terminal

let vscode_reflow_max_rows = 1_000
let windows_terminal_reflow_max_rows = 9_001
let wezterm_reflow_max_rows = 3_500
let alacritty_reflow_max_rows = 10_000

let resize_reflow_max_rows terminal =
  match terminal with
  | "vscode" -> vscode_reflow_max_rows
  | "windows_terminal" -> windows_terminal_reflow_max_rows
  | "wezterm" -> wezterm_reflow_max_rows
  | "alacritty" -> alacritty_reflow_max_rows
  | _ -> 10_000

let max_replayed_osc_bytes = 1024
let paste_start_sequence = "\x1b[200~"
let paste_end_sequence = "\x1b[201~"
let max_terminal_color_response_bytes = 1_024

type tmux_mouse_capture = Mouse_enabled | Mouse_disabled

type tmux_options = {
  extended_keys_format : string option;
  mouse_capture : tmux_mouse_capture;
  kitty_image_base : int option;
}

let tmux_probe_timeout_seconds = 1

let tmux_clipboard_errors =
  [
    "tmux is unavailable in the system PATH";
    "tmux clipboard forwarding is unavailable: no current pane";
  ]

(* ================= terminal_hyperlinks ================= *)
let osc8_hyperlink ~destination ~text =
  "\x1b]8;;" ^ destination ^ "\x07" ^ text ^ "\x1b]8;;\x07"

type line_wrap_policy = Wrap_word | Wrap_url_aware | Wrap_hard

type logical_line_source = {
  source_text : string;
  source_is_message : bool;
  source_is_markdown_reply : bool;
}

(* ================= thread_transcript ================= *)
let patch_declined_line = "Patch application declined"
let patch_in_progress_line = "Patch application in progress"

let image_generation_line status =
  Printf.sprintf "Image generation · %s" status

let code_review_started_line review =
  Printf.sprintf ">> Code review started: %s <<" review

(* Grouping: adjacent exploration/computer items merge. *)
let should_group_adjacent ~previous_kind ~next_kind =
  previous_kind = next_kind

(* ================= transcript_image ================= *)
let composer_tile_width = 6
let composer_tile_height = 3

(* Visible thumbnails + hidden count for composer strip. *)
let visible_thumbnails ~width ~count =
  let per_tile = composer_tile_width + 1 in
  let visible = max 0 (width / per_tile) in
  let shown = min count visible in
  (shown, count - shown)

let hidden_thumbnails_label hidden =
  if hidden <= 0 then "" else Printf.sprintf "+%d" hidden

type image_file = {
  image_path : string;
  image_len : int;
  image_modified : int option;
}

(* ================= transcript_view ================= *)
type transcript_bookmark = {
  bookmark_position : int;
  saved_position : int option;
  bookmark_detailed : bool;
}

let copy_feedback_line ~characters ~host =
  if host then
    Printf.sprintf "Copied %d chars to host clipboard" characters
  else Printf.sprintf "Copied %d chars" characters

let copy_in_progress_line = "Copy already in progress"

type document_target = {
  first_line : int;
  last_line : int;
  target_offset : int;
}

let follow_control_label ~new_activity ~width =
  if width < 24 then "  ↓  "
  else if new_activity then " New activity · ↓ Back to bottom · esc "
  else " ↓ Back to bottom · esc "

let history_reveal_duration_ms = 240
let loading_earlier_messages = "Loading earlier messages…"

type history_scroll =
  | Scroll_idle
  | Scroll_prefetch
  | Scroll_waiting
  | Scroll_revealing

let transcript_image_cache_size = 32

let search_footer_line ~query ~matches =
  if matches = 0 then
    Printf.sprintf "Find: %s · No more matches" query
  else
    Printf.sprintf
      "Find: %s · enter accept · ctrl+p older · ctrl+n newer" query

type block_range = {
  block_parent : int option;
  block_start : int;
  block_end : int;
  block_heading : int option;
}

type logical_line = {
  logical_text : string;
  initial_indent : string;
  subsequent_indent : string;
  wrap_policy : line_wrap_policy;
  right_reserve : int;
}

(* ================= tui ================= *)
let min_frame_interval_ns = 8_333_334

type frame_rate_limiter = { last_emitted_ms : int option }

(* ~120fps cap: emit only after MIN_FRAME_INTERVAL. *)
let frame_limiter_allow limiter now_ms =
  match limiter.last_emitted_ms with
  | None -> true
  | Some last -> (now_ms - last) * 1_000_000 >= min_frame_interval_ns

let input_boundary_errors =
  [
    "timed out discarding buffered terminal input";
    "terminal input handle is unavailable";
  ]

type pointer_shape = Pointer_link | Pointer_resize | Pointer_text
  | Pointer_default

let pointer_shape_sequence = function
  | Pointer_link -> "\x1b]22;pointer\x1b\\"
  | Pointer_resize -> "\x1b]22;ew-resize\x1b\\"
  | Pointer_text -> "\x1b]22;text\x1b\\"
  | Pointer_default -> "\x1b]22;default\x1b\\"

let palette_status_query = "\x1b[?2031$p"
let palette_enable = "\x1b[?2031h"
let palette_disable = "\x1b[?2031l"

type palette_phase =
  | Palette_probe
  | Palette_await_reset
  | Palette_enable
  | Palette_listening
  | Palette_refresh
  | Palette_focus_only
  | Palette_idle

type screen_size_policy = {
  pending_size : (int * int) option;
  deferred_size : (int * int) option;
}

let scrollback_line_ending = "\r\n"

type selection_copy = {
  copy_clipboard : bool;
  copy_primary : bool;
  clear_selection : bool;
}

let selection_copy_explicit =
  { copy_clipboard = true; copy_primary = false;
    clear_selection = true }

let selection_copy_no_destination =
  "selection copy has no destination"

let size_check_interval_ms = 500
let mouse_check_interval_seconds = 2

let windows_key_sequence_timeout_ms = 50

(* ================= ui_tree ================= *)
let ui_tree_max_json_bytes = 64 * 1024
let ui_tree_max_depth = 16
let ui_tree_max_nodes = 256
let ui_tree_max_text_bytes = 16 * 1024

let ui_tree_limit_errors =
  [
    "UI tree JSON exceeds 64 KiB";
    "UI tree exceeds maximum depth 16";
    "UI tree exceeds 256 non-null nodes";
    "UI tree exceeds 16 KiB of text";
  ]

type allocate_item = {
  basis : int;
  minimum : int;
  grow : int;
  inset : int;
  proportional : bool;
}

(* Grow allocation: minimums first, remainder by grow weight. *)
let allocate_space items available =
  let minimum_total =
    List.fold_left (fun acc i -> acc + i.minimum) 0 items
  in
  let remaining = max 0 (available - minimum_total) in
  let grow_total =
    List.fold_left (fun acc i -> acc + i.grow) 0 items
  in
  List.map
    (fun i ->
      i.minimum
      + if grow_total = 0 then 0
        else remaining * i.grow / grow_total)
    items

type ui_height = Height_measure | Height_grow of int

type ui_content = Content_text of string | Content_fill of string

type positioned_run = {
  run_x : int;
  run_cells : int;
  run_content : ui_content;
}

let ui_tree_element_names =
  [
    "Text"; "Bold"; "Italic"; "Underline"; "Link"; "Row"; "Col";
    "Box"; "List"; "ListItem"; "Badge"; "Icon"; "Spacer"; "Code";
  ]
