(* External-agent config migration source prompt, footer
   hints, hook cell timing, IDE context shapes, JPEG
   entropy decoding, inline visualization viewer, streaming
   markdown render and multi-agent history cells.
   Upstream: external_agent_config_migration/source.rs (3
   residual declarations), footer_hint.rs (4),
   history_cell/hook_cell.rs (4), ide_context.rs (3),
   image_decode/jpeg/entropy.rs (3),
   inline_visualization/viewer.rs (4),
   markdown_render/streaming.rs (4) and
   multi_agents_history.rs (4) non-test bodies at 52baeae.
   Host effects are explicit plans; constants follow
   upstream.  ococ overlap: tui_message/mini shapes
   registered only; no replacement. *)

(* Upstream declarations transcribed:
   ExternalAgentConfigMigrationSource,
   run_external_agent_config_source_prompt,
   ExternalAgentConfigSourceScreen, scroll_keys, HintLine,
   first_fitting_line, wrap_hint_rows,
   HOOK_RUN_REVEAL_DELAY, QUIET_HOOK_MIN_VISIBLE,
   HOOK_OUTPUT_INDENT, HOOK_OUTPUT_BODY_INDENT, IdeContext,
   ActiveFile, FileDescriptor, Bits, Huffman, skip_ac,
   FRAGMENT_PLACEHOLDER, VIEWER_DIRECTORY_NAME,
   VIEWER_STYLESHEET, VIEWER_RUNTIME,
   StreamingMarkdownRender,
   render_streaming_markdown_lines_with_width_and_cwd,
   render_with_copy_sources, TopLevelBlockTracker,
   CollabHistoryCell, Unresolved, tool_call_history_cell,
   needs_names *)

(* ---- external_agent_config_migration/source.rs ---- *)

type external_agent_config_migration_source = Cla | Cur

(* A failed first draw warns and selects nothing; paste,
   focus-lost and mouse are ignored, draw/resume/resize/
   focus-gained redraw, stream end cancels. *)
let run_external_agent_config_source_prompt_plan ~draw_ok
    ~event =
  if not draw_ok then
    `Warn_none
      "failed to draw config migration source prompt"
  else
    match event with
    | "Key" -> `Handle_key
    | "Paste" | "FocusLost" | "Mouse" -> `Ignore
    | "Draw" | "Resume" | "Resize" | "FocusGained" -> `Redraw
    | _ -> `Cancel

type external_agent_config_source_screen = {
  eacss_sources : external_agent_config_migration_source list;
  eacss_highlighted_idx : int;
  eacss_selection :
    external_agent_config_migration_source option;
  eacss_done : bool;
}

(* ---- footer_hint.rs ---- *)

(* Up shows only above the top, down only below the max;
   both join with '/'. *)
let scroll_keys ~offset ~max_offset ~up ~down =
  let up = if offset > 0 then up else None in
  let down = if offset < max_offset then down else None in
  match (up, down) with
  | Some up, Some down -> Some (up ^ "/" ^ down)
  | Some up, None -> Some up
  | None, down -> down

type 'a hint_line = {
  hl_line : string;
  hl_targets : ((int * int) * 'a) list;
}

let first_fitting_line candidates width =
  match
    List.find_opt (fun (_, w) -> w <= width) candidates
  with
  | Some (line, _) -> line
  | None -> ""

(* Greedy rows: a hint wider than the row clamps to the
   width (minimum 1); separators count between hints; the
   final row is always pushed, even when empty. *)
let wrap_hint_rows hints ~width ~separator_width ~hint_width =
  let width = max 1 width in
  let rows, row, _used =
    List.fold_left
      (fun (rows, row, used) hint ->
        let w = min width (hint_width hint) in
        let extra =
          if row = [] then w else separator_width + w
        in
        let rows, row, used =
          if row <> [] && used + extra > width then
            (rows @ [ row ], [], 0)
          else (rows, row, used)
        in
        let used =
          if row = [] then w else used + separator_width + w
        in
        (rows, row @ [ hint ], used))
      ([], [], 0) hints
  in
  rows @ [ row ]

(* ---- history_cell/hook_cell.rs ---- *)

let hook_run_reveal_delay_ms = 300
let quiet_hook_min_visible_ms = 600
let hook_output_indent = "  "
let hook_output_body_indent = "    "

(* ---- ide_context.rs ---- *)

type file_descriptor = { fd_label : string; fd_path : string }

type active_file = {
  af_descriptor : file_descriptor;
  af_selection : int * int;
  af_active_selection_content : string;
  af_selections : (int * int) list;
}

type ide_context = {
  ic_active_file : active_file option;
  ic_open_tabs : file_descriptor list;
}

(* ---- image_decode/jpeg/entropy.rs ---- *)

type bits = { b_bytes : int list; b_pending : int;
              b_left : int }

type huffman = { h_counts : int list; h_symbols : int list }

(* Skipping 63 AC coefficients: symbol 0 ends the block,
   size must be <= 10 and size 0 only for the 0xf0 ZRL
   run; run+1 must not overrun the remaining count. *)
let skip_ac_symbol_plan ~remaining ~symbol =
  if symbol = 0 then `End_of_block
  else
    let size = symbol land 15 in
    if size > 10 || (size = 0 && symbol <> 0xf0) then `Invalid
    else
      let step = (symbol lsr 4) + 1 in
      if step > remaining then `Invalid
      else `Skip (remaining - step, size)

(* ---- inline_visualization/viewer.rs ---- *)

let fragment_placeholder =
  "<!--__INLINE_VISUALIZATION_FRAGMENT__-->"

let viewer_directory_name = ".codex-viewers"
let viewer_stylesheet_asset =
  "assets/inline_visualization/visualize.css"
let viewer_runtime_asset =
  "assets/inline_visualization/visualize.html"

(* ---- markdown_render/streaming.rs ---- *)

type streaming_markdown_render = {
  smr_lines : string list;
  smr_pending_math_start : int option;
  smr_last_top_level_block_start : int option;
  smr_has_reference_link_definition : bool;
  smr_first_top_level_block_is_html : bool;
  smr_mutable_fence_start : int option;
}

let render_streaming_markdown_plan =
  `Render_with_copy_sources []

(* Strikethrough and tables always on; task lists follow
   the lists preference.  The last block start counts only
   with an earlier block and not past pending math. *)
let render_with_copy_sources_plan ~lists_preference
    ~block_count ~last_start ~pending_math_start =
  ( [ "ENABLE_STRIKETHROUGH"; "ENABLE_TABLES" ]
    @ (if lists_preference then [ "ENABLE_TASKLISTS" ]
       else []),
    if block_count > 1
       && (match pending_math_start with
           | None -> true
           | Some pending -> last_start <= pending)
    then Some last_start
    else None )

type top_level_block_tracker = {
  tlbt_depth : int;
  tlbt_block_count : int;
  tlbt_last_start : int;
  tlbt_first_is_html : bool;
  tlbt_mutable_fence_start : int option;
}

(* ---- multi_agents_history.rs ---- *)

type unresolved_collab = {
  uc_item : string;
  uc_spawn_request : string option;
  uc_missing : string list;
}

type collab_history_cell = {
  chc_rendered : string;
  chc_unresolved : unresolved_collab option;
}

(* Only collab tool calls render; agents without a nickname
   and not NotFound are missing and keep the cell
   unresolved for a later name refresh. *)
let tool_call_history_cell_plan ~is_collab ~missing =
  if not is_collab then `None
  else `Cell (missing <> [])

let collab_needs_names cell = cell.chc_unresolved <> None
