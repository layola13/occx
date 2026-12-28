(* Empty-state blossom animation state, external-agent
   migration grouping, key hint normalization, motion
   primitives and collaboration mode selection surface.
   Upstream: empty_state_animation.rs (7 residual
   declarations), external_agent_config_migration/model.rs
   (7), key_hint.rs (7), motion.rs (7) and
   collaboration_modes.rs (6) non-test bodies at 52baeae.
   Host rendering effects are explicit plans; constants
   and guard order follow upstream.  ococ overlap: mini/
   tui_input shapes registered only; no replacement. *)

(* Upstream declarations transcribed: SETTLED_BLOSSOM,
   EmptyStateAnimation, is_eligible, visible_stage,
   STAGE_ROWS, MIN_STAGE_ROWS, COLORS,
   external_agent_config_migration_groups,
   external_agent_config_migration_item_label,
   external_agent_config_migration_type_label,
   external_agent_config_migration_count_summary,
   external_agent_config_migration_item_count,
   external_agent_config_migration_item_detail,
   format_counted_details, is_same_physical_key,
   normalize_non_ascii_key_parts,
   c0_control_char_to_ctrl_char, KeyBindingListExt,
   key_hint_style, key_label_spans, has_ctrl_or_alt,
   from_animations_enabled, ReducedMotionIndicator,
   LOADING_FRAME_INTERVAL, loading_glyph_with_delay, FRAMES,
   shimmer_text, animated_activity_indicator,
   filtered_presets, default_mask, mask_for_kind, next_mask,
   default_mode_mask, plan_mask *)

(* ---- empty_state_animation.rs ---- *)

let frame_interval_ms = 50

(* The preview's first visible pose (10.8s / 7.2s), also
   the start of an idle-screen replay. *)
let settled_blossom = 0.5

type empty_state_animation = {
  esa_eligible : bool;
  esa_spin_elapsed_ms : int;
  esa_has_last_frame : bool;
  esa_fade_elapsed_ms : int;
  esa_static_mark : bool option;
  esa_opacity : float;
  esa_fade_from : float;
  esa_stage : (int * int * int * int) option;
  esa_drafting : bool;
  esa_replaying : bool;
}

let empty_state_default =
  { esa_eligible = false;
    esa_spin_elapsed_ms = 0;
    esa_has_last_frame = false;
    esa_fade_elapsed_ms = 0;
    esa_static_mark = None;
    esa_opacity = 0.0;
    esa_fade_from = 0.0;
    esa_stage = None;
    esa_drafting = false;
    esa_replaying = false }

let is_eligible animation = animation.esa_eligible
let visible_stage animation = animation.esa_stage

(* start_fresh: cancel replay, invalidate the measured
   window, reset clocks and opacity.  Fresh conversations
   start settled and can replay on a click. *)
let start_fresh animation =
  { animation with
    esa_eligible = true;
    esa_spin_elapsed_ms = 0;
    esa_has_last_frame = false;
    esa_fade_elapsed_ms = 0;
    esa_static_mark = None;
    esa_opacity = 1.0;
    esa_stage = None;
    esa_replaying = false }

(* Replay only on the drawn blossom: left press inside the
   stage, not drafting, no modifiers; it restarts at the
   settled pose with static opacity. *)
let blossom_replay_starts ~inside_stage ~drafting ~modifiers_empty
    ~is_left_down =
  inside_stage && not drafting && modifiers_empty && is_left_down

(* Visible time pauses while hidden: render gates pause the
   clock and return no frame delay. *)
let blossom_render_gate ~eligible ~hidden ~area_empty
    ~too_wide ~too_tall ~outside_buffer =
  eligible && not hidden && not area_empty && not too_wide
  && not too_tall && not outside_buffer

(* First-screen stage geometry: width reserves 4 columns
   and caps at MAX_COLUMNS; height scales by
   STAGE_ROWS/MAX_COLUMNS and must reach MIN_STAGE_ROWS. *)
let stage_rows = 21
let min_stage_rows = 14

let first_screen_stage ~screen_width ~screen_height
    ~max_columns ~reduced_motion ~has_composer =
  let width = min (max 0 (screen_width - 4)) max_columns in
  let height =
    if max_columns = 0 then 0
    else width * stage_rows / max_columns
  in
  if reduced_motion || not has_composer
     || height < min_stage_rows || height > screen_height
  then None
  else Some (width, height)

(* Ansi256 color cache: four bits per channel bound the
   4096-entry cache; the probe color centers each nibble. *)
let colors_cache_entries = 4096

let ansi256_cache_index (r, g, b) =
  (r lsr 4) * 256 + (g lsr 4) * 16 + (b lsr 4)

let ansi256_probe_color (r, g, b) =
  ((r lsr 4) * 16 + 8, (g lsr 4) * 16 + 8, (b lsr 4) * 16 + 8)

(* Default-color terminals step between normal and dim
   intensity below half opacity. *)
let blossom_dimmed ~opacity ~color_level =
  opacity < 0.5
  && (color_level = "Ansi16" || color_level = "Unknown")

let blossom_fallback_background = (15, 20, 37)
let blossom_fallback_foreground = (210, 221, 235)

(* ---- external_agent_config_migration/model.rs ---- *)

type migration_item = {
  mi_type : string;
  mi_cwd : string option;
  mi_detail_count : int option;
  mi_plugin_names : int;
  mi_names : string list;
  mi_session_count : int;
}

type migration_group = {
  mg_label : string;
  mg_description : string;
  mg_item_indices : int list;
}

(* Groups in order: tools & setup (no cwd), projects (cwd),
   chat sessions (any cwd); empty groups are omitted; the
   project label counts distinct cwds, sessions sum their
   detail counts. *)
let external_agent_config_migration_groups items =
  let indexed = List.mapi (fun i item -> (i, item)) items in
  let indices predicate =
    List.filter_map
      (fun (i, item) -> if predicate item then Some i else None)
      indexed
  in
  let tools =
    indices (fun item ->
        item.mi_cwd = None && item.mi_type <> "Sessions")
  in
  let projects =
    indices (fun item ->
        item.mi_cwd <> None && item.mi_type <> "Sessions")
  in
  let sessions =
    indices (fun item -> item.mi_type = "Sessions")
  in
  (if tools = [] then []
   else
     [ { mg_label = "Tools & setup";
         mg_description =
           "Settings, instructions, integrations, agents, \
            commands, and skills";
         mg_item_indices = tools } ])
  @ (if projects = [] then []
     else
       let cwds =
         List.sort_uniq String.compare
           (List.filter_map
              (fun i -> (List.nth items i).mi_cwd)
              projects)
       in
       [ { mg_label =
             (if List.length cwds = 1 then "Current project"
              else
                Printf.sprintf "Projects (%d)"
                  (List.length cwds));
           mg_description =
             "Add Codex files alongside your existing project \
              files";
           mg_item_indices = projects } ])
  @ (if sessions = [] then []
     else
       let count =
         List.fold_left
           (fun acc i -> acc + (List.nth items i).mi_session_count)
           0 sessions
       in
       [ { mg_label = Printf.sprintf "Chat sessions (%d)" count;
           mg_description = "Last 30 days of chats";
           mg_item_indices = sessions } ])

let external_agent_config_migration_item_label item_type =
  match item_type with
  | "AgentsMd" -> "Instructions"
  | "Config" -> "Settings"
  | "Skills" -> "Skills"
  | "Plugins" -> "Plugins"
  | "McpServerConfig" -> "MCP servers"
  | "Subagents" -> "Agents"
  | "Hooks" -> "Hooks"
  | "Commands" -> "Slash commands"
  | "Memory" -> "Memory"
  | "Sessions" -> "Recent chat sessions"
  | other -> other

(* The type label differs only for Sessions. *)
let external_agent_config_migration_type_label item_type =
  if item_type = "Sessions" then "Chat sessions"
  else external_agent_config_migration_item_label item_type

(* Item counts: detail lengths, plugins sum their groups,
   memory without details is zero, other detail-less types
   are one importable source, AgentsMd/Config always one. *)
let external_agent_config_migration_item_count item =
  match item.mi_type with
  | "Plugins" -> (
      match item.mi_detail_count with
      | None -> 1
      | Some _ -> item.mi_plugin_names)
  | "Memory" -> Option.value item.mi_detail_count ~default:0
  | "AgentsMd" | "Config" -> 1
  | _ -> Option.value item.mi_detail_count ~default:1

(* Count summary keeps first-seen type order. *)
let external_agent_config_migration_count_summary items =
  let counts =
    List.fold_left
      (fun acc item ->
        let count =
          external_agent_config_migration_item_count item
        in
        if List.mem_assoc item.mi_type acc then
          List.map
            (fun (t, n) ->
              if t = item.mi_type then (t, n + count) else (t, n))
            acc
        else acc @ [ (item.mi_type, count) ])
      [] items
  in
  String.concat ", "
    (List.map
       (fun (t, n) ->
         Printf.sprintf "%s %d"
           (external_agent_config_migration_type_label t)
           n)
       counts)

(* Counted details show at most four names. *)
let format_counted_details ~noun ~count ~names =
  let suffix = if count = 1 then "" else "s" in
  let shown = List.filteri (fun i _ -> i < 4) names in
  if shown = [] then Printf.sprintf "%d %s%s" count noun suffix
  else
    Printf.sprintf "%d %s%s: %s" count noun suffix
      (String.concat ", " shown)

(* Item detail: plugins and AgentsMd/Config have none;
   memory pluralizes irregularly; sessions list titles. *)
let external_agent_config_migration_item_detail item =
  match item.mi_detail_count with
  | None -> None
  | Some count -> (
      match item.mi_type with
      | "Plugins" | "AgentsMd" | "Config" -> None
      | "Memory" ->
          let noun = if count = 1 then "memory" else "memories" in
          let shown =
            List.filteri (fun i _ -> i < 4) item.mi_names
          in
          Some
            (if shown = [] then
               Printf.sprintf "%d %s" count noun
             else
               Printf.sprintf "%d %s: %s" count noun
                 (String.concat ", " shown))
      | type_ ->
          let noun =
            match type_ with
            | "Skills" -> "skill"
            | "McpServerConfig" -> "MCP server"
            | "Subagents" -> "agent"
            | "Hooks" -> "hook"
            | "Commands" -> "slash command"
            | "Sessions" -> "chat session"
            | other -> other
          in
          Some
            (format_counted_details ~noun ~count
               ~names:item.mi_names))

(* ---- key_hint.rs ---- *)

type key_binding = {
  kb_code : string;
  kb_modifiers : string list;
  kb_base_key : char option;
}

(* Legacy Ctrl+] is reported as Ctrl+5. *)
let normalized_parts binding =
  if binding.kb_code = "5"
     && binding.kb_modifiers = [ "CONTROL" ]
  then { binding with kb_code = "]" }
  else binding

(* is_same_physical_key: reported base keys win on both
   events (releasing Shift can change '%' into '5');
   otherwise normalized codes, Tab and BackTab alike. *)
let is_same_physical_key left right =
  match (left.kb_base_key, right.kb_base_key) with
  | Some a, Some b -> a = b
  | _ ->
      let physical binding =
        let code = (normalized_parts binding).kb_code in
        if code = "BackTab" then "Tab" else code
      in
      physical left = physical right

(* C0 controls map to their Ctrl letters: NUL is Ctrl+Space,
   0x01..0x1a are Ctrl+A..Z, 0x1c..0x1f are Ctrl+4..7;
   0x1b (Esc) and 0x7f stay unmapped. *)
let c0_control_char_to_ctrl_char ch =
  let code = Char.code ch in
  if code = 0x00 then Some ' '
  else if code >= 0x01 && code <= 0x1a then
    Some (Char.chr (code - 0x01 + Char.code 'a'))
  else if code >= 0x1c && code <= 0x1f then
    Some (Char.chr (code - 0x1c + Char.code '4'))
  else None

(* normalize_non_ascii_key_parts: a single-scalar lowercase
   fold adds Shift; never fold a Unicode key into an ASCII
   consent key.  The caller supplies the fold result. *)
let normalize_non_ascii_key_parts ~code ~modifiers ~is_ascii
    ~is_uppercase ~lowercase =
  match lowercase with
  | Some lower
    when (not is_ascii) && is_uppercase && lower <> code
         && String.length lower > 0
         && Char.code lower.[0] >= 0x80 ->
      (lower, "SHIFT" :: modifiers)
  | _ -> (code, modifiers)

(* KeyBindingListExt: the slice is alternatives for one
   action; order is hint selection, not dispatch priority. *)
let key_binding_list_is_pressed bindings ~is_press =
  List.exists is_press bindings

(* key_hint_style: on a light background the foreground
   blends 85% toward it; otherwise Reset; always readable,
   bold, not dim. *)
let key_hint_style ~has_fg ~has_bg ~bg_is_light =
  let preferred =
    if has_fg && has_bg && bg_is_light then
      "blend(fg,bg,0.85)"
    else "Reset"
  in
  (preferred, [ "readable_color_on"; "bold"; "not_dim" ])

(* key_label_spans emphasizes the complete label, chords,
   alternatives and literal punctuation included. *)
let key_label_spans label = [ (label, "key_hint_style") ]

(* has_ctrl_or_alt excludes AltGr (Ctrl+Alt on Windows). *)
let has_ctrl_or_alt ~modifiers ~is_windows =
  let has name = List.mem name modifiers in
  (has "CONTROL" || has "ALT")
  && not (is_windows && has "ALT" && has "CONTROL")

(* ---- motion.rs ---- *)

type motion_mode = Animated | Reduced

let from_animations_enabled enabled =
  if enabled then Animated else Reduced

type reduced_motion_indicator = Hidden | Static_bullet

let loading_frame_interval_ms = 100

let loading_frames =
  [ "\xe2\xa0\x8b"; "\xe2\xa0\x99"; "\xe2\xa0\xb9";
    "\xe2\xa0\xb8"; "\xe2\xa0\xbc"; "\xe2\xa0\xb4";
    "\xe2\xa0\xa6"; "\xe2\xa0\xa7"; "\xe2\xa0\x87";
    "\xe2\xa0\x8f" ]

(* loading_glyph_with_delay: reduced motion is a static
   glyph with no scheduling; during the delay nothing shows
   and the wake frame is scheduled; then frames advance
   every 100ms. *)
let loading_glyph_with_delay ~mode ~elapsed_ms ~delay_ms =
  match mode with
  | Reduced -> ("\xe2\x97\x8c", None)
  | Animated ->
      if elapsed_ms < delay_ms then
        ("", Some (delay_ms - elapsed_ms))
      else
        let frame =
          elapsed_ms / loading_frame_interval_ms
          mod List.length loading_frames
        in
        (List.nth loading_frames frame,
         Some loading_frame_interval_ms)

(* shimmer_text: RTL/Arabic-number text stays dim under
   animation; reduced motion is plain, empty stays empty. *)
let shimmer_text ~text ~mode ~contains_rtl_or_arabic_number =
  match mode with
  | Animated when contains_rtl_or_arabic_number ->
      [ (text, "dim") ]
  | Animated -> [ (text, "shimmer") ]
  | Reduced -> if text = "" then [] else [ (text, "plain") ]

(* animated_activity_indicator: truecolor shimmers the
   bullet; otherwise it blinks on a 600ms half-period. *)
let animated_activity_indicator ~true_color ~elapsed_ms =
  if true_color then ("\xe2\x80\xa2", "shimmer")
  else if elapsed_ms / 600 mod 2 = 0 then
    ("\xe2\x80\xa2", "plain")
  else ("\xe2\x97\xa6", "dim")

let activity_indicator ~mode ~reduced_indicator ~elapsed_ms
    ~true_color =
  match mode with
  | Animated ->
      Some
        (animated_activity_indicator ~true_color ~elapsed_ms)
  | Reduced -> (
      match reduced_indicator with
      | Hidden -> None
      | Static_bullet -> Some ("\xe2\x80\xa2", "dim"))

(* ---- collaboration_modes.rs ---- *)

type collaboration_mask = {
  cm_name : string;
  cm_mode : string option;
  cm_tui_visible : bool;
}

(* Missing discovery adds no presets; only TUI-visible
   modes are selectable. *)
let filtered_presets masks =
  List.filter
    (fun mask -> mask.cm_mode <> None && mask.cm_tui_visible)
    masks

(* default_mask prefers the Default kind, else the first
   visible preset. *)
let default_mask masks =
  let presets = filtered_presets masks in
  match
    List.find_opt (fun m -> m.cm_mode = Some "Default") presets
  with
  | Some mask -> Some mask
  | None -> (
      match presets with mask :: _ -> Some mask | [] -> None)

let mask_for_kind masks ~kind ~kind_tui_visible =
  if not kind_tui_visible then None
  else
    List.find_opt
      (fun m -> m.cm_mode = Some kind)
      (filtered_presets masks)

(* next_mask cycles in list order; an unknown current kind
   starts at the first preset. *)
let next_mask masks ~current_kind =
  let presets = filtered_presets masks in
  match presets with
  | [] -> None
  | _ ->
      let rec position index = function
        | [] -> None
        | mask :: rest ->
            if mask.cm_mode = current_kind then Some index
            else position (index + 1) rest
      in
      let next_index =
        match position 0 presets with
        | Some index -> (index + 1) mod List.length presets
        | None -> 0
      in
      Some (List.nth presets next_index)

let default_mode_mask masks =
  mask_for_kind masks ~kind:"Default" ~kind_tui_visible:true

let plan_mask masks =
  mask_for_kind masks ~kind:"Plan" ~kind_tui_visible:true

(* Discovery is optional: 2s timeout, developer
   instructions cleared so the server supplies current
   ones, failure warns and yields no presets. *)
let collaboration_discovery_timeout_secs = 2
let collaboration_discovery_request_prefix =
  "collaboration-mode-list-"
