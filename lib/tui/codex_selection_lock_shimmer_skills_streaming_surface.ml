(* Rendered selection, macOS session lock, shimmer,
   skills helpers, statusline provider discovery and
   streaming queue/preview/render.  Upstream:
   rendered_selection.rs (4 residual declarations),
   session_lock/macos.rs (3), shimmer.rs (3),
   skills_helpers.rs (3),
   statusline_provider/discovery.rs (3), streaming/mod.rs
   (4), streaming/prose_preview.rs (4) and
   streaming/render.rs (4) non-test bodies at 52baeae.
   Host effects are explicit plans; constants follow
   upstream.  ococ overlap: tui_message/mini shapes
   registered only; no replacement. *)

(* Upstream declarations transcribed: RenderedSelection,
   RegionAction, register_layout, needs_refresh,
   CGSessionCopyCurrentDictionary, is_locked,
   requires_authentication, PROCESS_START,
   elapsed_since_start, color_for_level, skill_display_name,
   skill_description, match_skill, INVENTORY_HEAD_START,
   MAX_CONCURRENT_PROBES, refresh_statusline_providers,
   clear_queue, is_idle, queued_len, oldest_queued_age,
   PreviewMode, ProsePreview, LinkPreview, AttributeState,
   StreamingRender, retain_link_sources, render_source,
   render_source_with_list_spacing *)

(* ---- rendered_selection.rs ---- *)

type rendered_selection = {
  rs_view : string;
  rs_cells : string list;
  rs_areas : (int * int * int * int) list;
  rs_source_layout : string option;
  rs_snapshot : string option;
  rs_pressed : string option;
}

type region_action =
  | Selection of string
  | Click of string

(* Registering a layout also registers its area without
   invalidation; clearing only drops the layout. *)
let register_layout_plan = function
  | Some area -> `Register_area_no_invalidate area
  | None -> `Clear_layout

let selection_needs_refresh ~kind ~inside =
  kind <> "Moved" && inside

(* ---- session_lock/macos.rs ---- *)

let cg_session_copy_current_dictionary = "CGSessionCopyCurrentDictionary"
let macos_session_unavailable_message =
  "macOS login session unavailable"

let is_locked_plan ~session_null =
  if session_null then `Error macos_session_unavailable_message
  else `Requires_authentication

(* Authentication is required only when the lock screen is
   active and its locked-at timestamp is in 1..=now. *)
let requires_authentication ~lock_active ~locked_at ~now =
  lock_active
  && (match locked_at with
      | Some time -> time >= 1 && time <= now
      | None -> false)

let session_lock_keys =
  ("CGSSessionScreenIsLocked", "CGSSessionScreenLockedTime")

(* ---- shimmer.rs ---- *)

let process_start = ref None

let elapsed_since_start_plan ~now =
  match !process_start with
  | None ->
      process_start := Some now;
      0
  | Some start -> now - start

let shimmer_color_for_level intensity =
  if intensity < 0.2 then "DIM"
  else if intensity < 0.6 then "plain"
  else "BOLD"

(* ---- skills_helpers.rs ---- *)

(* Interface display name wins; "plugin:skill" renders
   "skill (plugin)" when both sides are non-empty. *)
let skill_display_name_plan ~interface_name ~name =
  match interface_name with
  | Some display -> display
  | None ->
      (match String.index_opt name ':' with
       | Some i when i > 0 && i + 1 < String.length name ->
           String.sub name (i + 1) (String.length name - i - 1)
           ^ " (" ^ String.sub name 0 i ^ ")"
       | _ -> name)

let skill_description_plan ~interface_short ~short ~description =
  match interface_short with
  | Some text -> text
  | None -> (match short with Some text -> text | None -> description)

(* Display-name fuzzy keeps indices; the raw skill name is
   tried only when it differs, without indices. *)
let match_skill_plan ~display_match ~names_differ ~skill_match =
  match display_match with
  | Some (indices, score) -> Some (Some indices, score)
  | None ->
      if names_differ then
        match skill_match with
        | Some score -> Some (None, score)
        | None -> None
      else None

(* ---- statusline_provider/discovery.rs ---- *)

let inventory_head_start_secs = 2
let max_concurrent_probes = 4

(* Discovery races receiver closure (biased); a discovery
   error is reported as InventoryFailed. *)
let refresh_statusline_providers_plan ~closed ~result =
  if closed then `Stop
  else
    match result with
    | `Ok -> `Done
    | `Error error -> `Inventory_failed error

(* ---- streaming/mod.rs ---- *)

let clear_queue_plan = []
let streaming_is_idle queue = queue = []
let queued_len queue = List.length queue

let oldest_queued_age queue now =
  match queue with
  | [] -> None
  | enqueued_at :: _ -> Some (max 0 (now - enqueued_at))

(* ---- streaming/prose_preview.rs ---- *)

type preview_mode = Prose of string | Math

type attribute_state =
  | Key
  | Value_start
  | Unquoted
  | Quoted of int

type link_preview = {
  lp_brackets : int;
  lp_closed_label : bool;
  lp_destination : (int * int) option;
  lp_delimiter : int option;
  lp_whitespace : bool;
  lp_escaped : bool;
  lp_code_ticks : int;
  lp_pending_ticks : int;
  lp_code_followup_start : int option;
  lp_followup_start : int option;
  lp_followup_brackets : int;
  lp_followups : (int * int) list;
  lp_followup_attributes : attribute_state option;
}

type prose_preview = {
  pp_lines : string list;
  pp_scanned_len : int;
  pp_safe_len : int;
  pp_rich_safe_len : int;
  pp_has_pipe : bool;
  pp_link : link_preview;
}

(* ---- streaming/render.rs ---- *)

type streaming_render = {
  sr_list_spacing : string;
  sr_lines : string list;
  sr_pending_math_start : int option;
  sr_mutable_fence_start : int option;
  sr_completed_source_len : int;
  sr_stable_source_len : int;
  sr_normalized_prefix_len : int;
  sr_link_sources : ((int * int) * string) list;
  sr_stable_rendered_len : int;
  sr_has_reference_link_definition : bool;
  sr_has_inline_visualization_directive : bool;
  sr_open_code_fence : string option;
}

(* Plain links keep their source; Markdown/Bare links key
   by prefix+offset, and a changed identity at the same
   offset bumps the retained index. *)
let retain_link_sources_plan ~origin ~prefix_len ~offset
    ~identity_changed ~index =
  match origin with
  | "Plain" -> `Keep
  | _ ->
      `Retain
        (prefix_len + offset,
         if identity_changed then index + 1 else index)

let render_source_plan = `After_multiline

let render_source_with_list_spacing_plan = function
  | "Rich" -> `Render_markdown_agent
  | _ -> `Plain_raw_lines
