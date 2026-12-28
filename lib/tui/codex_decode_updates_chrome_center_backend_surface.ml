(* UI tree decoding limits, update checks, analytics chrome,
   agent center layout and backend registry cloud skills
   surface.  Upstream: ui_tree/decode.rs (7 residual
   declarations), updates.rs (7), analytics/chrome.rs (6),
   app/agent_center/render.rs (6) and app/
   backend_registry.rs (6) non-test bodies at 52baeae.
   Host network/render effects are explicit plans;
   constants, wording and guard order follow upstream.
   ococ overlap: mini/tui_dialog shapes registered only;
   no replacement. *)

(* Upstream declarations transcribed: expecting, visit_map,
   visit_str, visit_string, optional_token, present_token,
   row_gap, get_upgrade_version, HOMEBREW_CASK_API_URL,
   LATEST_RELEASE_URL, ReleaseInfo, HomebrewCaskInfo,
   check_for_update, fetch_latest_github_release_version,
   scroll_offset_mut, toggle_dashboard, select_section,
   chat_has_details, help_shortcut_available, help_lines,
   visible_suffix, CenterLayout, dock_loading_glyph,
   center_layout, layout_center_help, DIRECTORY,
   CloudAccountSkills, revalidate_cloud_account_skills,
   discard_revoked_cloud_skills, bind_cloud_account_skills,
   invalidate_cloud_account_skills,
   publish_cloud_account_skills *)

(* ---- ui_tree/decode.rs ---- *)

let ui_tree_max_json_bytes = 64 * 1024
let ui_tree_max_depth = 16
let ui_tree_max_nodes = 256
let ui_tree_max_text_bytes = 16 * 1024

type ui_node =
  | Node_spacer
  | Node_icon
  | Node_string of string
  | Node_badge of string * int (* label, child count *)
  | Node_list of ui_node list
  | Node_children of ui_node option list

(* Limits enforce in order: input bytes before parsing,
   then depth (badge children add a level) and node count
   during the walk, text bytes after.  List children are
   non-null; other containers flatten nulls. *)
let ui_tree_validate ~json_bytes root =
  if json_bytes > ui_tree_max_json_bytes then
    Error "UI tree JSON exceeds 64 KiB"
  else
    let rec walk pending nodes text_bytes =
      match pending with
      | [] ->
          if text_bytes > ui_tree_max_text_bytes then
            Error "UI tree exceeds 16 KiB of text"
          else Ok nodes
      | (node, depth) :: rest ->
          let badge_children =
            match node with
            | Node_badge (_, count) -> count
            | _ -> 0
          in
          if depth + (if badge_children > 0 then 1 else 0)
             > ui_tree_max_depth
          then Error "UI tree exceeds maximum depth 16"
          else
            let nodes = nodes + 1 + badge_children in
            if nodes > ui_tree_max_nodes then
              Error "UI tree exceeds 256 non-null nodes"
            else
              let text_bytes, children =
                match node with
                | Node_spacer | Node_icon -> (text_bytes, [])
                | Node_string text ->
                    (text_bytes + String.length text, [])
                | Node_badge (label, _) ->
                    (text_bytes + String.length label, [])
                | Node_list children ->
                    ( text_bytes,
                      List.map
                        (fun child -> (child, depth + 1))
                        children )
                | Node_children children ->
                    ( text_bytes,
                      List.filter_map
                        (fun child ->
                          Option.map
                            (fun child -> (child, depth + 1))
                            child)
                        children )
              in
              walk (children @ rest) nodes text_bytes
    in
    match root with
    | None -> Ok 0
    | Some root -> walk [ (root, 0) ] 0 0

(* Object serde: only maps reach the derived decoder, so
   duplicate keys and field validation still apply; UiNode
   also accepts literal strings. *)
let expecting name = "a " ^ name ^ " object"
let visit_map_plan = "derived_decoder(MapAccessDeserializer)"
let visit_str value = `String_node value
let visit_string value = `String_node value

(* optional_token: null stays None, a string parses as the
   token type.  present_token: a present token must be a
   string; omission defaults to None upstream. *)
let optional_token value ~parse =
  match value with None -> Ok None | Some s -> parse s

let present_token value ~parse =
  match parse value with
  | Ok token -> Ok (Some token)
  | Error error -> Error error

(* row_gap/gap and max_lines bound by the maximum safe
   integer; max_lines must also be positive. *)
let max_safe_integer = 9007199254740991

let gap_value gap =
  if gap > max_safe_integer then
    Error "gap exceeds the maximum safe integer"
  else Ok gap

let row_gap gap =
  match gap_value gap with
  | Ok gap -> Ok (Some gap)
  | Error error -> Error error

let max_lines lines =
  if lines < 1 || lines > max_safe_integer then
    Error "maxLines must be a positive safe integer"
  else Ok (Some lines)

(* ---- updates.rs ---- *)

let homebrew_cask_api_url =
  "https://formulae.brew.sh/api/cask/codex.json"

let latest_release_url =
  "https://api.github.com/repos/openai/codex/releases/latest"

type release_info = { ri_tag_name : string }
type homebrew_cask_info = { hci_version : string }

let update_check_interval_hours = 20

(* get_upgrade_version: disabled or source builds never
   check; a missing or 20h-stale cache refreshes in the
   background while this run reads the previous value. *)
let get_upgrade_version_plan ~check_on_startup
    ~is_source_build ~cache_age_hours ~cached_latest
    ~cached_is_newer =
  if not check_on_startup || is_source_build then (None, false)
  else
    let refresh =
      match cache_age_hours with
      | None -> true
      | Some age -> age > update_check_interval_hours
    in
    ( (if cached_is_newer then cached_latest else None),
      refresh )

(* check_for_update source by action: daemon skips, brew
   reads the cask (it lags the release), package managers
   verify the GitHub version is ready in npm, standalone
   and unknown read GitHub.  The dismissed version is
   preserved across the cache rewrite. *)
let check_for_update_plan action =
  match action with
  | "Daemon" -> []
  | "BrewUpgrade" -> [ "GET " ^ homebrew_cask_api_url ]
  | "NpmGlobalLatest" | "BunGlobalLatest"
  | "VitePlusGlobalLatest" | "PnpmGlobalLatest" ->
      [ "fetch_latest_github_release_version";
        "GET npm PACKAGE_URL"; "ensure_version_ready" ]
  | _ -> [ "fetch_latest_github_release_version" ]

let fetch_latest_github_release_version_plan =
  [ "GET " ^ latest_release_url;
    "extract_version_from_latest_tag(tag_name)" ]

let update_cache_write_plan =
  [ "preserve dismissed_version"; "create parent dirs";
    "write JSON line" ]

(* The popup respects dismissal of the exact version. *)
let upgrade_version_for_popup ~latest ~dismissed =
  match latest with
  | Some version when dismissed = Some version -> None
  | other -> other

(* ---- analytics/chrome.rs ---- *)

(* Each surface owns its reading position; switching never
   copies it.  Help wins, then zoomed section, else
   dashboard. *)
let scroll_offset_mut_target ~show_help ~zoomed =
  if show_help then "help_scroll"
  else if zoomed then "section.scroll_offset"
  else "dashboard_scroll"

(* toggle_dashboard flips zoom and follow-selection
   together. *)
let toggle_dashboard ~zoomed = (not zoomed, zoomed)

(* select_section: same section is a no-op; a switch
   refollows unless zoomed and closes help. *)
let select_section ~current ~section ~zoomed =
  if section = current then (current, None, None)
  else (section, Some (not zoomed), Some false)

(* chat_has_details: business rows need usage, personal
   rows need an available task panel. *)
let chat_has_details ~business ~row_usage ~task_available =
  if business then row_usage else task_available

(* The ? shortcut exists only when neither plain nor
   shifted ? is bound. *)
let help_shortcut_available ~plain_bound ~shifted_bound =
  not plain_bound && not shifted_bound

(* help_lines: fixed controls, availability-gated letters,
   refresh/dashboard/back/close, ? inserted before the
   last line when free, updated stamp appended, all
   wrapped to width. *)
let help_lines ~visible_sections ~move_left ~move_right
    ~move_up ~move_down ~accept ~page_up ~page_down ~cancel
    ~range ~group ~model ~task_metric ~zero_credit_groups
    ~help_available ~updated =
  let controls =
    [ "Tab / Shift+Tab \xc2\xb7 next / previous report";
      Printf.sprintf "1\xe2\x80\x93%d \xc2\xb7 open a report \
                      directly"
        visible_sections;
      Printf.sprintf "%s / %s \xc2\xb7 select chart day or \
                      plan window"
        move_left move_right;
      Printf.sprintf
        "%s / %s \xc2\xb7 select chat or plan period; scroll \
         Overview"
        move_up move_down;
      Printf.sprintf "%s \xc2\xb7 expand or collapse details"
        accept;
      Printf.sprintf "%s / %s \xc2\xb7 scroll report" page_up
        page_down;
      "In alternate screen: mouse wheel \xc2\xb7 scroll; \
       click tabs or report controls" ]
    @ (if range then [ "r \xc2\xb7 switch between 7 and 30 days" ]
       else [])
    @ (if group then
         [ "g \xc2\xb7 change grouping / Overview aggregation" ]
       else [])
    @ (if model then [ "m \xc2\xb7 cycle model filter" ] else [])
    @ (if task_metric then
         [ "s \xc2\xb7 change chat sort metric" ]
       else [])
    @ (if zero_credit_groups then
         [ "a \xc2\xb7 show zero-credit groups in expanded \
            details" ]
       else [])
    @ [ "R \xc2\xb7 refresh all reports";
        Printf.sprintf
          "z \xc2\xb7 dashboard / focused report; %s \xc2\xb7 \
           focus dashboard card"
          accept;
        Printf.sprintf "%s \xc2\xb7 back; q / Ctrl+C \xc2\xb7 \
                        close usage"
          cancel ]
  in
  let controls =
    if help_available then
      let rec insert_before_last = function
        | [] -> [ "? \xc2\xb7 toggle this help" ]
        | [ last ] -> [ "? \xc2\xb7 toggle this help"; last ]
        | head :: rest -> head :: insert_before_last rest
      in
      insert_before_last controls
    else controls
  in
  controls
  @ (match updated with
     | Some stamp -> [ "Report updated " ^ stamp ^ " UTC" ]
     | None -> [])

let analytics_tab_label ~section ~business =
  match section with
  | "Summary" -> "Overview"
  | "Usage" -> if business then "Tokens" else "Usage"
  | "Credits" -> "Credits"
  | "Activity" -> "Messages"
  | "Plugins" -> "Plugins"
  | "Skills" -> "Skills"
  | "Chats" -> "Chats"
  | _ -> "Plan"

(* ---- app/agent_center/render.rs ---- *)

(* visible_suffix keeps the widest grapheme suffix fitting
   the available width (widths supplied per grapheme). *)
let visible_suffix graphemes ~available =
  let rec go width kept = function
    | [] -> kept
    | (text, grapheme_width) :: rest ->
        if width + grapheme_width > available then kept
        else go (width + grapheme_width) (text :: kept) rest
  in
  String.concat "" (go 0 [] (List.rev graphemes))

type rect = { rx : int; ry : int; rw : int; rh : int }

type center_layout = {
  cl_header : rect;
  cl_body : rect;
  cl_list : rect;
  cl_gap : rect;
  cl_details : rect;
  cl_search : rect;
  cl_footer : rect;
}

let row_of area ~offset ~height =
  let offset = min offset area.rh in
  { rx = area.rx;
    ry = area.ry + offset;
    rw = area.rw;
    rh = min height (area.rh - offset) }

(* center_layout: footer needs height >= 2, header height
   3 needs >= 6; body insets 2 columns; details split at
   body width >= 90 into list/gap/details 46+/3/38; the
   search row exists only while editing metadata. *)
let center_layout area ~editing_metadata =
  let footer_height = if area.rh >= 2 then 1 else 0 in
  let header_height = if area.rh >= 6 then 3 else 0 in
  let footer =
    row_of area ~offset:(area.rh - footer_height)
      ~height:footer_height
  in
  let header = row_of area ~offset:0 ~height:header_height in
  let body =
    let raw =
      row_of area ~offset:header_height
        ~height:(footer.ry - (header.ry + header.rh))
    in
    { raw with
      rx = raw.rx + 2;
      rw = max 0 (raw.rw - 4) }
  in
  let list, gap, details =
    if body.rw >= 90 then
      let details_width = 38 and gap_width = 3 in
      let list_width = body.rw - gap_width - details_width in
      ( { body with rw = list_width },
        { body with rx = body.rx + list_width; rw = gap_width },
        { body with
          rx = body.rx + list_width + gap_width;
          rw = details_width } )
    else (body, { rx = 0; ry = 0; rw = 0; rh = 0 },
          { rx = 0; ry = 0; rw = 0; rh = 0 })
  in
  let search =
    row_of list ~offset:0
      ~height:(if editing_metadata then 1 else 0)
  in
  let list =
    row_of list ~offset:search.rh
      ~height:(max 0 (list.rh - search.rh))
  in
  { cl_header = header; cl_body = body; cl_list = list;
    cl_gap = gap; cl_details = details; cl_search = search;
    cl_footer = footer }

(* dock_loading_glyph delays one frame interval; no motion
   state is empty. *)
let dock_loading_glyph ~has_motion ~glyph =
  if has_motion then glyph else ""

let dock_loading_delay_ms = 100

(* layout_center_help clamps the scroll top to the limit
   and records it. *)
let layout_center_help ~line_count ~area_height ~top =
  let limit = max 0 (line_count - area_height) in
  min top limit

(* Header label ladder reserves the longest group name and
   hint so cycling never moves the title. *)
let directory_group_label = "Directory"

let center_header_label ~width ~key_width ~grouping =
  let candidates =
    [ ("Agent command center", "  Group: ");
      ("Command Center", "  by "); ("Command Center", "  ");
      ("Group:", " ") ]
  in
  let fits key_width (title, prefix) =
    String.length title + String.length prefix
    + String.length directory_group_label + key_width
    <= width
  in
  match
    List.find_opt (fits key_width) candidates
  with
  | Some (title, prefix) -> (title, prefix ^ grouping)
  | None -> (
      match List.find_opt (fits 0) candidates with
      | Some (title, prefix) -> (title, prefix ^ grouping)
      | None -> (grouping, ""))

(* ---- app/backend_registry.rs ---- *)

(* Lives until the connection loses access; a refresh may
   overlap a usable list, including a loaded empty one. *)
type cloud_account_skills = {
  cas_complete : bool;
  cas_pending : string option;
  cas_checking : string option;
  cas_rows : string list;
}

let cloud_account_skills_default =
  { cas_complete = false; cas_pending = None;
    cas_checking = None; cas_rows = [] }

(* Disconnecting drops the handle, not the identity used to
   label threads; conflicting ownership is ignored. *)
let observe_owner ~existing ~owner =
  match existing with
  | None -> (Some owner, true)
  | Some current -> (Some current, current = owner)

(* revalidate_cloud_account_skills: starts and manual
   resumes can succeed with a stale login, so cloud
   handles recheck; a fast answer applies inline, a slow
   credential read hides suggestions (checking) without
   retiring the catalog, bounded at 15s in background. *)
let revalidate_plan ~is_cloud ~already_checking
    ~fast_result =
  if not is_cloud || already_checking then []
  else
    match fast_result with
    | Some true -> []
    | Some false -> [ "cloud_account_access_lost" ]
    | None ->
        [ "checking=Some(id)"; "publish_cloud_account_skills";
          "spawn check (15s timeout, default false)" ]

(* discard_revoked_cloud_skills retires only when access is
   no longer current. *)
let discard_revoked_cloud_skills ~has_state ~access_current =
  has_state && not access_current

(* bind_cloud_account_skills discards revoked state, then
   binds visible rows (hidden while checking). *)
let visible_cloud_skills state =
  match state with
  | Some state when state.cas_checking = None -> state.cas_rows
  | _ -> []

(* invalidate_cloud_account_skills resets the catalog but
   keeps an in-flight login check. *)
let invalidate_cloud_account_skills state =
  { cloud_account_skills_default with
    cas_checking = state.cas_checking }

(* publish_cloud_account_skills: only editors on the
   owning connection see its rows, whenever the reply
   lands. *)
let publish_cloud_account_skills ~editors ~owner ~selected =
  List.filter
    (fun editor_backend ->
      Option.value editor_backend ~default:selected = owner)
    editors

(* Retiring cloud state replaces preview connections
   before editors update, resets the task epoch only with
   a connected cloud owner, and republishes after removal. *)
let retire_cloud_state_plan ~has_connected_cloud_owner
    ~had_skills =
  [ "connection_replaced(cloud previews)" ]
  @ (if has_connected_cloud_owner then
       [ "cloud_task_epoch=reset"; "clear cloud task search" ]
     else [])
  @ (if had_skills then [ "publish_cloud_account_skills" ]
     else [])
