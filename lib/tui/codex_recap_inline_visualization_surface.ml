(* Seasonal year-recap invitation/display and inline
   visualization fallback surface.  Upstream: recap/mod.rs
   (10 residual declarations), recap/display.rs (9) and
   inline_visualization.rs (10 non-test; its cfg(test)
   counters stay registered) non-test bodies at 52baeae.
   Host widget/filesystem/graphics effects are explicit
   plans; season gates, wording, quadrant math and directive
   policy follow upstream.  ococ overlap: tui_message
   markdown shapes registered only; recap and visualization
   policy are codex surface. *)

(* ---- recap/mod.rs ---- *)

let year = 2026

(* in_season: December of YEAR or January of YEAR+1. *)
let in_season ~day_year ~day_month =
  (day_year = year && day_month = 12)
  || (day_year = year + 1 && day_month = 1)

type recap_state = Checking | Offered

type recap_action =
  | Ready of bool
  | Watch
  | Dismiss
  | Replay

type can_watch_facts = {
  has_chatgpt_account : bool;
  alternate_screen_never : bool;
  has_codex_backend_auth : bool;
  session_configured : bool;
  read_only_view : bool;
  provider_error : bool;
  remote_is_local_daemon : bool option;
  local_worktree_operations : bool;
  default_cwd_server_local : bool option;
  active_side_conversation : bool;
  user_turn_pending_or_running : bool;
}

(* can_watch_year_recap: local-only; the invitation belongs
   to the launching widget, never a resumed/remote thread. *)
let can_watch_year_recap facts =
  facts.has_chatgpt_account
  && not facts.alternate_screen_never
  && facts.has_codex_backend_auth
  && facts.session_configured
  && not facts.read_only_view
  && not facts.provider_error
  && (match facts.remote_is_local_daemon with
      | None -> true
      | Some is_local -> is_local)
  && facts.local_worktree_operations
  && (match facts.default_cwd_server_local with
      | None -> true
      | Some is_local -> is_local)
  && not facts.active_side_conversation
  && not facts.user_turn_pending_or_running

type usage_item = {
  item_name : string;
  item_description : string option;
  dismiss_on_select : bool;
}

(* year_recap_usage_item *)
let year_recap_usage_item ~day_year ~day_month ~can_watch =
  if not (in_season ~day_year ~day_month) || not can_watch then None
  else
    Some
      { item_name = Printf.sprintf "Watch %d recap" year;
        item_description = Some "Your year in Codex";
        dismiss_on_select = true }

type idle_facts = {
  recap_seen : bool;
  can_watch : bool;
  security_setup_presented : bool;
  applicable_backend_banner : bool;
  pending_submission : bool;
  pending_protected_request : bool;
  no_modal_or_popup : bool;
  composer_empty : bool;
  composer_input_enabled : bool;
}

let year_recap_idle facts =
  not facts.recap_seen && facts.can_watch
  && not facts.security_setup_presented
  && not facts.applicable_backend_banner
  && not facts.pending_submission
  && not facts.pending_protected_request
  && facts.no_modal_or_popup && facts.composer_empty
  && facts.composer_input_enabled

let check_initial_delay_ms = 300
let check_timeout_seconds = 3
let footer_flash_seconds = 5

(* check_year_recap: season + idle + openai provider gate;
   the spawned check sleeps first so immediate input can
   cancel before touching the filesystem, then walks the
   archive under a 3s timeout with cancellation. *)
let check_year_recap ~available ~idle ~model_provider_id =
  if not available || not idle || model_provider_id <> "openai" then
    `Skip
  else `Spawn_check

let check_offer ~timed_out ~check_result =
  (not timed_out) && check_result = Some true

(* cancel_year_recap_check / retire_year_recap *)
let cancel_year_recap_check state =
  match state with Some Checking -> (None, [ `Abort_task ])
  | other -> (other, [])

let retire_year_recap state =
  match state with
  | Some Offered -> (None, [ `Clear_inline_banner ])
  | other -> (other, [])

type banner = {
  banner_title : string;
  arrow_navigation : bool;
  banner_actions : string list;
}

(* offer_year_recap *)
let offer_year_recap =
  ( Offered,
    { banner_title = Printf.sprintf "Your %d Codex Recap" year;
      arrow_navigation = true;
      banner_actions =
        [ "Watch now";
          Printf.sprintf "Don\226\128\153t ask again for %d" year ] } )

let save_preference_error =
  "Couldn\226\128\153t save your recap preference."

let recap_seen_config_path = [ "tui"; "recap_2026_seen" ]

(* record_year_recap_seen *)
let record_year_recap_seen ~already_seen ~apply_ok =
  if already_seen then `Already_seen
  else if apply_ok then `Saved
  else `Error save_preference_error

let alt_screen_required_error =
  "Year recap requires an alternate screen during December or January."

let recap_unavailable_info =
  "Recap unavailable right now. Try again from /usage."

let playback_failed_error =
  "Couldn\226\128\153t play your recap. Try again from /usage."

type player_outcome =
  | Finished
  | Cancelled
  | Unavailable of string
  | Playback_error

let player_hint = function
  | Finished -> Some "Replay from /usage"
  | Cancelled -> Some "Watch later from /usage"
  | Unavailable _ | Playback_error -> None

(* ---- recap/display.rs ---- *)

(* Keep this placement separate from pets (0xC0DE/0xC0DF) and
   transcript images (0xC100+) when returning to Codex. *)
let animation_image_id = 0xC0E0
let abyss = (3, 10, 24)

let quadrants =
  [| " "; "\226\150\152"; "\226\150\157"; "\226\150\128";
     "\226\150\150"; "\226\150\140"; "\226\150\158"; "\226\150\155";
     "\226\150\151"; "\226\150\154"; "\226\150\144"; "\226\150\156";
     "\226\150\132"; "\226\150\153"; "\226\150\159"; "\226\150\136" |]

let ocean_width = 320
let ocean_height = 144

type viewport = {
  left : int;
  top : int;
  view_width : int;
  view_height : int;
}

(* viewport: one source sample is 3px across and 4px down. *)
let recap_viewport ~columns ~rows ~cell_ratio =
  let aspect =
    float_of_int (ocean_width * 3) /. float_of_int (ocean_height * 4)
  in
  let rows_per_column = cell_ratio /. aspect in
  let width =
    min columns
      (int_of_float (Float.round (float_of_int rows /. rows_per_column)))
  in
  let height =
    min rows
      (max 1
         (int_of_float
            (Float.round (float_of_int width *. rows_per_column))))
  in
  { left = (columns - width) / 2; top = (rows - height) / 2;
    view_width = width; view_height = height }

(* Overlay::line bytes: one-based cursor move, reset+color
   on the abyss background. *)
let overlay_line ~x ~y ~color ~text =
  Printf.sprintf "\x1b[%d;%dH\x1b[0;%s;48;2;3;10;24m%s" y x color text

(* Blossom::prepare fade: smoothstep over (seconds-0.72)/2. *)
let blossom_opacity seconds =
  let t = max 0. (min 1. ((seconds -. 0.72) /. 2.)) in
  if t = 0. then None else Some (t *. t *. (3. -. (2. *. t)))

let blossom_paint_pixel ~opacity ~coverage (r, g, b) =
  let alpha = opacity *. coverage in
  let blend dest src =
    int_of_float
      (float_of_int dest
       +. ((float_of_int src -. float_of_int dest) *. alpha))
  in
  (blend r 247, blend g 238, blend b 211)

(* composite: keep the original 3x4 ocean pixels and give
   the logo square pixels; frame is WIDTH*HEIGHT RGB. *)
let composite frame ~paint =
  let width = ocean_width * 3 in
  let height = ocean_height * 4 in
  Array.init (width * height) (fun i ->
      let x = i mod width in
      let y = i / width in
      let source = ((y / 4) * ocean_width) + (x / 3) in
      paint ~x ~y frame.(source))

type fullscreen_graphics =
  | Inline_graphics
  | Kitty_graphics
  | Quadrants_graphics
  | Quadrants_with_dark_gaps

let uses_cells = function
  | Quadrants_graphics | Quadrants_with_dark_gaps -> true
  | Inline_graphics | Kitty_graphics -> false

(* cell_ratio: measured ratio clamped to [0.25, 1.0], else
   7/17 for inline and 0.5 otherwise. *)
let cell_ratio graphics measured =
  match measured with
  | Some ratio when ratio >= 0.25 && ratio <= 1.0 -> ratio
  | _ -> if graphics = Inline_graphics then 7. /. 17. else 0.5

let fullscreen_clear graphics =
  if graphics = Kitty_graphics then Some animation_image_id else None

(* Inline draw payload framing (OSC 1337) and the Kitty
   z=-1 under-text placement rewrite. *)
let inline_image_ansi ~columns ~rows ~payload =
  Printf.sprintf
    "\x1b]1337;File=inline=1;width=%d;height=%d;preserveAspectRatio=0:%s\x07"
    columns rows payload

let kitty_under_text command =
  let needle = "a=T," in
  let rec find i =
    if i + String.length needle > String.length command then None
    else if String.sub command i (String.length needle) = needle
    then Some i
    else find (i + 1)
  in
  match find 0 with
  | None -> command
  | Some i ->
      String.sub command 0 i ^ "a=T,z=-1,"
      ^ String.sub command (i + String.length needle)
          (String.length command - i - String.length needle)

type rgb = int * int * int

let lightness (r, g, b) = (2 * r) + (5 * g) + b

type quadrant_cell = { mask : int; ink : rgb; paper : rgb }

(* quadrant: try each two-ink partition keeping the bottom
   right in the background; weighted squared error
   2/3/1 per channel; uniform cells stay paper-only. *)
let quadrant colors =
  let first = colors.(0) in
  if Array.for_all (fun pixel -> pixel = first) colors then
    { mask = 0; ink = abyss; paper = first }
  else begin
    let best = ref { mask = 0; ink = abyss; paper = first } in
    let best_error = ref max_int in
    for mask = 1 to 7 do
      let group index = (mask lsr index) land 1 in
      let counts = [| 0; 0 |] in
      let sums = [| [| 0; 0; 0 |]; [| 0; 0; 0 |] |] in
      Array.iteri
        (fun index (r, g, b) ->
          let grp = group index in
          counts.(grp) <- counts.(grp) + 1;
          sums.(grp).(0) <- sums.(grp).(0) + r;
          sums.(grp).(1) <- sums.(grp).(1) + g;
          sums.(grp).(2) <- sums.(grp).(2) + b)
        colors;
      let inks =
        Array.init 2 (fun grp ->
            let avg channel =
              (sums.(grp).(channel) + (counts.(grp) / 2)) / counts.(grp)
            in
            (avg 0, avg 1, avg 2))
      in
      let distance = ref 0 in
      Array.iteri
        (fun index (cr, cg, cb) ->
          let r, g, b = inks.(group index) in
          distance :=
            !distance
            + (2 * (r - cr) * (r - cr))
            + (3 * (g - cg) * (g - cg))
            + ((b - cb) * (b - cb)))
        colors;
      if !distance < !best_error then begin
        best_error := !distance;
        best := { mask; ink = inks.(1); paper = inks.(0) }
      end
    done;
    !best
  end

(* draw_quadrants inversion: dark-gaps mode flips toward the
   lighter paper; otherwise a lighter lower edge uses the
   background so line spacing leaves no dark seam. *)
let quadrant_invert ~dark_gaps cell =
  if dark_gaps then
    cell.mask <> 0 && lightness cell.paper > lightness cell.ink
  else
    cell.mask land 0b0100 <> 0 && lightness cell.ink > lightness cell.paper

let quadrant_apply_invert cell =
  { mask = cell.mask lxor 0b1111; ink = cell.paper; paper = cell.ink }

let quadrant_glyph mask = quadrants.(mask land 15)

(* ---- inline_visualization.rs ---- *)

let directive_prefix = "::codex-inline-vis{"
let content_reference_prefix = "\238\128\128visualize\238\128\130"
let content_reference_suffix = "\238\128\129"
let max_fragment_bytes = 2 * 1024 * 1024
let link_placeholder_prefix =
  "https://codex.invalid/inline-visualization/"

let unavailable_markdown = "_Visualization unavailable on this device._"

type inline_visualization_context = {
  visualizations_dir : string;
  thread_dir : string;
  viewer_dir : string;
}

let starts_with text prefix =
  String.length text >= String.length prefix
  && String.sub text 0 (String.length prefix) = prefix

let ends_with text suffix =
  String.length text >= String.length suffix
  && String.sub text (String.length text - String.length suffix)
       (String.length suffix)
     = suffix

let contains_inline_visualization markdown =
  let contains needle =
    let rec go i =
      i + String.length needle <= String.length markdown
      && (String.sub markdown i (String.length needle) = needle
          || go (i + 1))
    in
    go 0
  in
  contains directive_prefix || contains content_reference_prefix

(* resolve guard order: full-disk write access, writable
   roots resolution, then viewer caches must not be writable
   through policy or granted roots. *)
let resolve_context ~full_disk_write ~roots_resolved ~viewer_cache_writable
    context =
  if full_disk_write then None
  else if not roots_resolved then None
  else if viewer_cache_writable then None
  else context

(* new_with_writable_roots: exactly one granted visualization
   thread dir wins; otherwise the default dated thread dir. *)
let choose_thread_dir ~visualizations_dir ~default_dir ~granted =
  match granted with
  | [ thread_dir ] -> thread_dir
  | _ -> visualizations_dir ^ "/" ^ default_dir

(* is_visualization_thread_dir: YYYY/MM/DD/<uuid> shape under
   visualizations/. *)
let is_visualization_thread_dir ~visualizations_dir ~path ~is_uuid =
  let prefix = visualizations_dir ^ "/" in
  if not (starts_with path prefix) then false
  else
    let relative =
      String.sub path (String.length prefix)
        (String.length path - String.length prefix)
    in
    match String.split_on_char '/' relative with
    | [ _; _; _; thread_id ] -> is_uuid thread_id
    | _ -> false

type trusted_file_link = {
  destination : string;
  markdown_label : string;
  display_label : string;
  markdown_destination_label : string;
}

type inline_visualization_rewrite = {
  markdown : string;
  trusted_file_links : (string * trusted_file_link) list;
}

let escape_markdown_label label =
  let buf = Buffer.create (String.length label) in
  String.iter
    (fun character ->
      let code = Char.code character in
      let punctuation =
        (code >= 33 && code <= 47) || (code >= 58 && code <= 64)
        || (code >= 91 && code <= 96) || (code >= 123 && code <= 126)
      in
      if punctuation then Buffer.add_char buf '\\';
      Buffer.add_char buf character)
    label;
  Buffer.contents buf

let visualization_link_labels ~file_stem =
  let name = match file_stem with Some name when name <> "" -> name
    | _ -> "generated" in
  ( "Open " ^ escape_markdown_label name
    ^ " visualization in the browser",
    "Open " ^ name ^ " visualization in the browser" )

(* parse_directive_file for the ::codex-inline-vis form;
   content references carry a JSON payload with an absolute
   path (host JSON hook supplies [json_path]). *)
let parse_directive_file directive ~json_path =
  if starts_with directive directive_prefix then
    let rest =
      String.sub directive (String.length directive_prefix)
        (String.length directive - String.length directive_prefix)
    in
    if not (ends_with rest "}") then None
    else
      let attributes =
        String.trim (String.sub rest 0 (String.length rest - 1))
      in
      let prefix = "file=\"" in
      if starts_with attributes prefix && ends_with attributes "\""
         && String.length attributes > String.length prefix
      then
        let value =
          String.sub attributes (String.length prefix)
            (String.length attributes - String.length prefix - 1)
        in
        if value <> "" && not (String.contains value '"') then Some value
        else None
      else None
  else if starts_with directive content_reference_prefix
          && ends_with directive content_reference_suffix
  then
    match json_path with
    | Some path when starts_with path "/" -> Some path
    | _ -> None
  else None

(* link_for guards: single normal component, .html extension,
   canonical thread dir inside visualizations, canonical
   fragment inside the thread dir. *)
let link_for_allowed ~extension ~single_component ~thread_inside
    ~fragment_inside =
  extension = Some "html" && single_component && thread_inside
  && fragment_inside

(* for_message: share one permission check within a batch,
   only if a message needs a viewer; a timestamp-less thread
   skips even the Markdown scan. *)
let for_message ~has_thread ~markdown ~has_default_dir ~needs_viewer =
  has_thread && contains_inline_visualization markdown && has_default_dir
  && needs_viewer

(* needs_viewer: question titles/bodies render separately, so
   fences cannot span them; any question needs a viewer. *)
let needs_viewer ~question_count ~directive_outside_code =
  question_count > 0 || directive_outside_code

(* rewrite line decision: code lines and non-directive lines
   pass through; resolvable directives become trusted links;
   unresolvable or malformed directives become the
   unavailable notice; other directive-ish lines drop. *)
type rewrite_decision =
  | Keep_line
  | Trusted_link
  | Unavailable_notice
  | Drop_line

let rewrite_decision ~is_code ~trimmed ~parsed_file ~destination =
  if is_code
     || (not (starts_with trimmed directive_prefix)
         && not (starts_with trimmed content_reference_prefix))
  then Keep_line
  else
    match parsed_file with
    | Some _ ->
        if destination then Trusted_link else Unavailable_notice
    | None ->
        if ends_with trimmed content_reference_suffix
           || (starts_with trimmed directive_prefix
               && ends_with trimmed "}")
        then Unavailable_notice
        else Drop_line

let trusted_link_markdown ~markdown_label ~destination_label ~placeholder =
  markdown_label ^ "  \n[" ^ destination_label ^ "](" ^ placeholder ^ ")"

(* from_config: relative thread dir from the thread id's
   UUID timestamp, then resolve. *)
let from_config ~has_relative_dir ~resolved =
  if has_relative_dir then resolved else None
