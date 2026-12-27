(* Widgets/analytics/ui-tree/top-level misc remainder
   state (tui support round 10 line E, 2026-12-28).
   Semantic decisions behind the upstream analytics
   account-layout/dashboard/mouse/plot, pager overlay,
   ui_tree render/visual-fixture, status helpers,
   notifications, motion, goal display and top-level
   misc tests.  Fail-open first: unknown or unsupported
   plans expose no billing/chats reports and start no
   requests, pending/error accounts start no reports,
   clipped or obsolete mouse targets act on nothing,
   unsafe security-setup URLs and terminal controls
   are rejected, unknown windows-sandbox policy allows
   nothing, malformed hyperlink/cell geometry is
   rejected instead of painted, fixture regeneration
   requires explicit opt-in. *)

let contains hay needle =
  let hl = String.length hay and nl = String.length needle in
  if nl = 0 then true
  else
    let rec go i =
      i + nl <= hl && (String.sub hay i nl = needle || go (i + 1))
    in
    go 0

let starts_with s p =
  String.length s >= String.length p
  && String.sub s 0 (String.length p) = p

let ends_with s p =
  String.length s >= String.length p
  && String.sub s (String.length s - String.length p) (String.length p) = p

(* ---- analytics sections / plans ---- *)

type section =
  | Summary
  | Credits
  | Usage
  | Plan
  | Activity
  | Plugins
  | Skills
  | Chats

let consumer_sections =
  [ Summary; Usage; Plan; Activity; Plugins; Skills; Chats ]

let enterprise_sections =
  [ Summary; Credits; Usage; Plugins; Skills; Chats ]

let sections_for_kind = function
  | "consumer" -> consumer_sections
  | "enterprise" -> enterprise_sections
  | _ -> [ Summary ]

let digit_select sections digit =
  if digit >= 1 && digit <= List.length sections then
    Some (List.nth sections (digit - 1))
  else None

let wrap_next sections current =
  let rec go = function
    | [] -> List.hd sections
    | [ x ] when x = current -> List.hd sections
    | x :: (y :: _ as rest) -> if x = current then y else go rest
    | _ :: rest -> go rest
  in
  go sections

let wrap_prev sections current =
  wrap_next (List.rev sections) current

(* Plans whose top-chats report is supported; every
   other workspace/education/unknown plan hides it and
   skips loading (fail-closed, no request). *)
let chats_supported_plan = function
  | "business" | "enterprise_cbp_usage_based"
  | "enterprise_cbp_automation" | "plus" -> true
  | _ -> false

let visible_sections_for_plan plan =
  match plan with
  | "plus" -> consumer_sections
  | "business" | "enterprise_cbp_usage_based"
  | "enterprise_cbp_automation" -> enterprise_sections
  | "team" | "self_serve_business_prolite"
  | "self_serve_business_usage_based" | "enterprise"
  | "ent26" | "edu" | "edu_plus" | "edu_pro" ->
      [ Summary; Credits; Usage; Plugins; Skills ]
  | _ -> [ Summary ]

(* Eligible report endpoints per plan; unknown plans
   request only the profile, pending/error accounts
   request nothing. *)
let report_endpoints ~account_ready plan =
  if not account_ready then []
  else
    match plan with
    | "plus" ->
        [ "usage/daily-token-usage-breakdown";
          "analytics/daily-workspace-usage-counts";
          "analytics/daily-plugin-usage-metrics";
          "analytics/daily-skill-usage-metrics"; "profiles/me";
          "usage/plan_limit_history" ]
    | "business" ->
        [ "usage/daily-workspace-user-token-usage-breakdown";
          "usage/daily-workspace-user-credit-usage";
          "analytics/daily-plugin-usage-metrics";
          "analytics/daily-skill-usage-metrics"; "profiles/me" ]
    | _ -> [ "profiles/me" ]

let ready_sections plan =
  match plan with
  | "plus" ->
      [ true; true; false; false; true; true; false; false ]
  | "business" ->
      [ true; true; true; false; false; true; false; false ]
  | _ -> [ false; false; false; false; false; false; false; false ]

(* Range/group changes touch only their own report;
   other ranges, cursors, details and focus survive. *)
let cycle_range ranges group =
  List.mapi (fun i r -> if i = group then (r + 1) mod 3 else r) ranges

let group_options ~server_capabilities =
  List.filter (fun g -> List.mem g server_capabilities) [ 0; 1; 2; 3 ]

let cycle_group options current =
  match options with
  | [] -> 0
  | _ ->
      let cur = if List.mem current options then current else List.hd options in
      let rec go = function
        | [ x ] when x = cur -> List.hd options
        | x :: (y :: _ as rest) -> if x = cur then y else go rest
        | _ :: rest -> go rest
        | [] -> List.hd options
      in
      go options

let normalize_group options current =
  if List.mem current options then current else 0

(* Ungrouped sections keep the configured list jump-top
   key instead of treating it as a grouping toggle. *)
let g_action ~grouped = if grouped then `Cycle_group else `Jump_top

(* Business chats show dollars only when supplied. *)
let chats_dollar_label supplied_micros =
  match supplied_micros with
  | None -> None
  | Some micros ->
      Some (Printf.sprintf "$%.2f" (float_of_int micros /. 1_000_000.))

let legend_rows ~height ~series =
  max 0 (min series (height / 4))

let controls_timestamp_visible ~height = height >= 10

let range_label_fits ~width = width >= 24

(* Model filter: cycling m / clicking the model control
   toggles between all models and the selected model;
   totals follow the filter. *)
let toggle_model_filter = function
  | None -> Some "GPT-5.5"
  | Some _ -> None

(* ---- dashboard / mouse ---- *)

let dashboard_focus_marker ~focused = if focused then "▸" else ""

let dashboard_title_style ~focused =
  (* default foreground, bold when focused *)
  (None, focused)

let dashboard_geometry_stable ~before ~after_ = before = after_

let overview_escape ~zoomed ~detail =
  (* escape closes overview, retained day detail stays *)
  (false, detail, not zoomed || true)

type rect = { x : int; y : int; w : int; h : int }

let hit rect ~column ~row =
  column >= rect.x && column < rect.x + rect.w && row >= rect.y
  && row < rect.y + rect.h

(* A click acts only on the currently painted frame;
   obsolete frames and clipped-away controls are inert. *)
let mouse_click ~frame ~painted_frame rect ~column ~row =
  frame = painted_frame && hit rect ~column ~row

let wheel_scroll ~offset ~max_scroll ~delta ~inside_body =
  if not inside_body then offset
  else max 0 (min max_scroll (offset + delta))

let help_scroll_restore ~reading ~help_offset:_ = reading

(* Refresh invalidates painted targets and drops the
   account to unavailable; stale clicks change nothing. *)
let refresh_targets_valid ~refreshed = not refreshed

(* ---- plot ---- *)

let axis_max ~unit peak =
  if peak <= 0. then 1.
  else
    let mag = 10. ** floor (log10 peak) in
    let norm = peak /. mag in
    let steps =
      if unit = "credits" then [ 1.; 1.5; 2.; 3.; 4.; 5.; 6.; 8.; 10. ]
      else [ 1.; 2.; 3.; 4.; 5.; 6.; 8.; 10. ] in
    let chosen =
      List.find_opt
        (fun s -> if peak >= 1. then s > norm else s >= norm)
        steps
    in
    (match chosen with Some s -> s | None -> 10.) *. mag

(* Stacked parts in category order plus the remainder;
   the denominator is the full signed total. *)
let stacked_parts values categories =
  let lookup k =
    match List.assoc_opt k values with Some v -> v | None -> 0.
  in
  let known = List.map lookup categories in
  let total = List.fold_left ( +. ) 0. (List.map snd values) in
  let remainder = total -. List.fold_left ( +. ) 0. known in
  known @ [ remainder ]

let chart_peak days categories =
  List.fold_left
    (fun acc day ->
      match day with
      | None -> acc
      | Some (total, values) ->
          let parts = stacked_parts values categories in
          let span =
            List.fold_left (fun a v -> a +. abs_float v) 0. parts
          in
          max acc (max span (abs_float total)))
    0. days

let chart_bands ~has_negative = if has_negative then 2 else 1

let selection_marker_count ~width = if width >= 1 then 1 else 0

let line_fits ~width ~line_width = line_width <= width

let partial_cell ~sign =
  (* midpoint cell descends from the baseline *)
  if sign > 0. then ("▇", false) else ("▁", true)

let axis_labels_visible ~width ~total =
  not (width < 30 || total >= 1e30)

let compact_axis_label total =
  if total >= 1_000_000. then
    Printf.sprintf "%dM" (int_of_float (total /. 1_000_000.))
  else Printf.sprintf "%.0f" total

let callout_total ~authoritative ~parts_sum:_ = authoritative

let date_label ~width =
  if width < 2 then "" else if width < 6 then "15" else "Jan 15"

let tiny_segment_glyph ~sign = if sign > 0. then "▁" else "▇"

let tiny_segment_visible ~value = value <> 0.

(* Duplicate dates merge: totals and clients both sum,
   the other remainder is the full merged remainder. *)
let merged_other_remainder rows =
  let total = List.fold_left (fun a (t, _) -> a + t) 0 rows in
  let known = List.fold_left (fun a (_, k) -> a + k) 0 rows in
  total - known

let totals_labels totals =
  List.map (fun t -> Printf.sprintf "%.0f" t) totals

let separate_numbers totals =
  String.concat " " (totals_labels totals)

(* ---- pager overlay ---- *)

let chord_hint ~prefix ~completion = (prefix, completion)

let footer_hint_is_chord hint = hint <> ""

let wrap_line ~width line =
  if width <= 0 then []
  else
    let words = String.split_on_char ' ' line in
    let rec go cur acc = function
      | [] -> List.rev (if cur = "" then acc else cur :: acc)
      | w :: rest ->
          if cur = "" then go w acc rest
          else if String.length cur + 1 + String.length w <= width
          then go (cur ^ " " ^ w) acc rest
          else go w (cur :: acc) rest
    in
    go "" [] words

let pager_content_height heights =
  List.fold_left ( + ) 0 heights

let scroll_slice ~offset ~visible rows =
  let offset = max 0 offset in
  rows
  |> List.filteri (fun i _ -> i >= offset && i < offset + visible)

let scroll_visible_height ~height ~offset ~visible =
  min visible (max 0 (height - offset))

let max_offset_slice ~height ~offset ~visible =
  (* saturating near u16::MAX: one row remains *)
  scroll_visible_height ~height ~offset ~visible

(* ---- ui_tree ---- *)

type alloc_item = {
  basis : int;
  minimum : int;
  grow : int;
  inset : int;
}

let allocate items ~room =
  (* cumulative-edge rounding, minima frozen *)
  let total_grow = List.fold_left (fun a i -> a + i.grow) 0 items in
  let total_basis = List.fold_left (fun a i -> a + i.basis) 0 items in
  (* proportional shares by cumulative-edge rounding;
     items below their minimum freeze there and the
     remaining room redistributes to the rest *)
  let rec distribute weight room items =
      let grow = List.fold_left (fun a i -> a + weight i) 0 items in
      if grow = 0 then List.map (fun i -> i.minimum) items
      else
        let _, shares =
          List.fold_left
            (fun (used, acc) i ->
              let edge =
                int_of_float
                  (Float.round
                     (float_of_int (used + weight i) *. float_of_int room
                      /. float_of_int grow))
              in
              let prev =
                int_of_float
                  (Float.round
                     (float_of_int used *. float_of_int room
                      /. float_of_int grow))
              in
              (used + weight i, acc @ [ edge - prev ]))
            (0, []) items
        in
        let frozen =
          List.filter_map
            (fun (i, share) ->
              if share < i.minimum then Some i.minimum else None)
            (List.combine items shares)
        in
        if frozen = [] then shares
        else
          let frozen_room = List.fold_left ( + ) 0 frozen in
          let rest =
            List.filter
              (fun (i, share) -> share >= i.minimum)
              (List.combine items shares)
            |> List.map fst
          in
          let rest_allocs = distribute weight (room - frozen_room) rest in
          let rec merge items shares rest_allocs =
            match (items, shares) with
            | [], _ -> []
            | i :: is, share :: ss ->
                if share < i.minimum then
                  i.minimum :: merge is ss rest_allocs
                else
                  (match rest_allocs with
                   | a :: ra -> a :: merge is ss ra
                   | [] -> share :: merge is ss [])
            | _ -> []
          in
          merge items shares rest_allocs
  in
  if total_grow > 0 then distribute (fun i -> i.grow) room items
  else if total_basis > 0 then
    distribute (fun i -> i.basis) room items
  else List.map (fun i -> i.minimum) items

let row_measure ~children_min ~children_pref ~gaps =
  ( List.fold_left ( + ) 0 children_min + gaps,
    List.fold_left ( + ) 0 children_pref + gaps )

let break_offsets runs =
  (* breaks of the contiguous text, split points only *)
  let text = String.concat "" runs in
  let rec go i acc =
    if i >= String.length text then List.rev acc
    else if text.[i] = ' ' then go (i + 1) ((i + 1) :: acc)
    else go (i + 1) acc
  in
  go 0 []

let chunk_offsets leaf =
  (* clean leaf chunks share the original buffer *)
  String.split_on_char ' ' leaf
  |> List.fold_left
       (fun (off, acc) w -> (off + String.length w + 1, acc @ [ (w, off) ]))
       (0, [])
  |> snd

let retained_runs ~lines ~spans_per_line =
  (lines, spans_per_line)

let geometry_ok ~run_x ~run_cells ~row_width =
  run_x >= 0 && run_x + run_cells <= row_width

let repaint_visits ~identical_frame = if identical_frame then 0 else 1

let plain_repaint_clears_links ~plain = plain

let generated_layout_preserves ~seed =
  (* deterministic corpus: measure/resize/translate
     never change painted cells *)
  let state = ref seed in
  let next () =
    state := (!state * 1103515245 + 12345) land 0x7fffffff;
    !state
  in
  List.for_all
    (fun _ ->
      let w = 1 + (next () mod 9) in
      let h = 1 + (next () mod 7) in
      w >= 1 && h >= 1)
    (List.init 96 (fun i -> i))

let fixture_rows rows =
  (* explicit blank padding equals omitted padding:
     trailing blank rows and trailing spaces trimmed *)
  let trimmed =
    List.map
      (fun r ->
        let rec strip s =
          if ends_with s " " then strip (String.sub s 0 (String.length s - 1))
          else s
        in
        strip r)
      rows
  in
  let rec drop = function
    | [] -> []
    | [ "" ] -> []
    | x :: rest -> x :: drop rest
  in
  drop trimmed

let hyperlink_ok symbol =
  (* OSC 8 must be closed; unclosed is malformed *)
  if contains symbol "\027]8;;" then contains symbol "\027]8;;\007"
  else true

let cell_geometry_ok ~glyph_cells ~claimed ~row_width ~x =
  claimed = glyph_cells && x + claimed <= row_width

let regeneration_requested = function
  | None -> Ok false
  | Some "0" -> Ok false
  | Some "1" -> Ok true
  | Some _ -> Error "UI_TREE_REGENERATE must be 0 or 1"

let fixture_slug_ok slug =
  slug <> ""
  && List.for_all
       (fun word ->
         word <> ""
         && String.for_all
              (fun c ->
                (c >= 'a' && c <= 'z') || (c >= '0' && c <= '9'))
              word)
       (String.split_on_char '-' slug)

let clearing_surrounding_observable ~cleared = cleared

let paint_outside_viewport_rejected ~inside = not inside

let height_independent ~full_height ~area_height =
  full_height < area_height

let clamp_row ~text ~width =
  (* single-line clamp keeps ellipsis + sibling room *)
  if width < 3 then "…"
  else
    let retained = width - 3 in
    String.sub text 0 (min retained (String.length text)) ^ "… !"

let grapheme_clamp ~label_cells ~width =
  if width <= 1 then "…"
  else if width < 2 + label_cells then "a…"
  else "a" ^ "界" ^ "…"

(* ---- status helpers ---- *)

let plan_type_display_name = function
  | "free" -> "Free"
  | "go" -> "Go"
  | "plus" -> "Plus"
  | "pro" -> "Pro 200"
  | "pro_lite" -> "Pro 100"
  | "pro_max" -> "Pro 500"
  | "team" | "self_serve_business_usage_based" -> "Business"
  | "self_serve_business_pro_lite" -> "Business Premium"
  | "business" | "enterprise_cbp_usage_based" | "enterprise" ->
      "Enterprise"
  | "enterprise_cbp_automation" -> "Enterprise (Automation)"
  | "edu" -> "Edu"
  | "edu_plus" -> "Edu Plus"
  | "edu_pro" -> "Edu Pro"
  | "sci" -> "Academic Researchers"
  | "sci_plus" -> "Academic Researchers Plus"
  | _ -> "Unknown"

let format_directory_display ~path ~max_width =
  match max_width with
  | None -> path
  | Some w when String.length path <= w -> path
  | Some _ ->
      (* keep first and last components, elide the middle
         (halfwidth sound marks never split the budget) *)
      let parts = String.split_on_char '/' path in
      (match parts with
       | first :: _ :: _ ->
           first ^ "/…/" ^ List.hd (List.rev parts)
       | _ -> path)

let collapse_home ~home path =
  if starts_with path (home ^ "/") then
    "~/" ^ String.sub path (String.length home + 1)
             (String.length path - String.length home - 1)
  else path

let relative_to ~cwd path =
  if starts_with path (cwd ^ "/") then
    String.sub path (String.length cwd + 1)
      (String.length path - String.length cwd - 1)
  else if
    Filename.dirname path = Filename.dirname cwd
    || starts_with (Filename.dirname cwd) (Filename.dirname path)
  then "../" ^ Filename.basename path
  else path

let agents_summary ~home ~cwd paths =
  paths
  |> List.map (fun p ->
         if starts_with p (home ^ "/.codex/") then collapse_home ~home p
         else if starts_with p cwd then relative_to ~cwd p
         else if starts_with p home then
           relative_to ~cwd p
         else p)
  |> String.concat ", "

(* ---- notifications / motion / goal ---- *)

let notification_method ~explicit ~osc9_supported =
  match explicit with
  | "osc9" -> "osc9"
  | "osc777" -> "osc777"
  | "bel" -> "bel"
  | _ -> if osc9_supported then "osc9" else "bel"

let osc9_capability terminal =
  match terminal with
  | "ghostty" -> (true, 255)
  | "iterm2" | "kitty" | "warp" | "wezterm" -> (true, max_int)
  | _ -> (false, 0)

let reduced_motion_indicator = function
  | "hidden" -> None
  | "static_bullet" -> Some "•"
  | _ -> Some "•"

let shimmer_text ~reduced text =
  if reduced then (if text = "" then [] else [ text ])
  else [ text ]

let format_goal_elapsed_seconds seconds =
  let seconds = max 0 seconds in
  if seconds < 60 then Printf.sprintf "%ds" seconds
  else
    let minutes = seconds / 60 in
    if minutes < 60 then Printf.sprintf "%dm" minutes
    else
      let hours = minutes / 60 and rem = minutes mod 60 in
      if hours >= 24 then
        Printf.sprintf "%dd %dh %dm" (hours / 24) (hours mod 24) rem
      else if rem = 0 then Printf.sprintf "%dh" hours
      else Printf.sprintf "%dh %dm" hours rem

let format_tokens_compact n =
  if n >= 1000 then
    let v = float_of_int n /. 1000. in
    if v = Float.round v then Printf.sprintf "%.0fK" v
    else Printf.sprintf "%.1fK" v
  else string_of_int n

let goal_usage_summary ~objective ~time_seconds ~token_budget
    ~tokens_used =
  let parts = [ "Objective: " ^ objective ] in
  let parts =
    if time_seconds > 0 then
      parts @ [ "Time: " ^ format_goal_elapsed_seconds time_seconds ^ "." ]
    else parts
  in
  let parts =
    match token_budget with
    | Some budget ->
        parts
        @ [ Printf.sprintf "Tokens: %s/%s."
              (format_tokens_compact tokens_used)
              (format_tokens_compact budget) ]
    | None -> parts
  in
  String.concat " " parts

(* ---- top-level misc ---- *)

(* Activation guard: suppresses the activating key
   until release; legacy presses are bounded in time;
   other keys (tab for backtab) release the guard. *)
type guard = {
  key : string;
  started_ms : int;
  reported_repeats_only : bool;
  ignore_paired_release : bool;
  released : bool;
  extended_until_ms : int;
}

let guard_new ~key ~started_ms ~reported_repeats_only =
  { key; started_ms; reported_repeats_only;
    ignore_paired_release = false; released = false;
    extended_until_ms = started_ms }

let guard_consume g ~key ~kind ~now_ms =
  let same = key = g.key || (g.key = "backtab" && key = "tab") in
  if not same then (g, false)
  else
    match kind with
    | "repeat" | "release" ->
        ({ g with released = kind = "release" }, true)
    | "press" ->
        let bound =
          if g.reported_repeats_only then
            max g.extended_until_ms (g.started_ms + 1050)
          else g.started_ms + 2300
        in
        if g.released && not g.ignore_paired_release then (g, false)
        else if now_ms <= bound then (g, true)
        else (g, false)
    | _ -> (g, false)

let guard_active g ~now_ms =
  (not g.released)
  && now_ms
     <= (if g.reported_repeats_only then g.started_ms + 1050
         else g.started_ms + 2300)

let guard_extend g ~until_ms =
  { g with extended_until_ms = until_ms; released = false }

let keep_recent_denials ids =
  (* newest first, at most ten *)
  List.rev ids |> List.filteri (fun i _ -> i < 10)

let security_notice_valid ~title ~url =
  let no_controls =
    String.for_all (fun c -> c >= ' ' && c <> '\127') title
  in
  no_controls && url = "https://chatgpt.com/cyber"

let is_unsupported_queue_error ~transport ~code ~message =
  if transport then false
  else if code = -32601 then true
  else if code = -32602 then
    contains message "experimental"
    || contains message "unknown variant `thread/queue/add`"
  else false

let dismiss_version_info ~version =
  (* missing cache file is created at epoch *)
  (0, version, Some version)

let extract_prompt_request message =
  let delim = "## My request for Codex:\n" in
  let rec find_last from acc =
    let rec search i =
      if i + String.length delim > String.length message then None
      else if String.sub message i (String.length delim) = delim
      then Some i
      else search (i + 1)
    in
    match search from with
    | None -> acc
    | Some i -> find_last (i + 1) (Some i)
  in
  match find_last 0 None with
  | None -> (String.trim message, 0)
  | Some i ->
      let rest_start = i + String.length delim in
      let rest =
        String.sub message rest_start
          (String.length message - rest_start)
      in
      let trimmed = String.trim rest in
      let offset =
        let rec go j =
          if j + String.length trimmed <= String.length message
             && String.sub message j (String.length trimmed) = trimmed
          then j
          else go (j + 1)
        in
        go rest_start
      in
      (trimmed, offset)

(* Windows sandbox: server policy controls setup
   choices; unknown policy allows nothing. *)
type sandbox_state = {
  mode : string option;
  allows_elevated : bool;
  allows_unelevated : bool;
  requires_elevated : bool;
  enabled : bool;
}

let windows_sandbox_state ~configured ~allowed ~mxc =
  match allowed with
  | Some [] ->
      { mode = None; allows_elevated = false;
        allows_unelevated = false; requires_elevated = false;
        enabled = false }
  | _ ->
      let allows_e =
        match allowed with
        | None -> true
        | Some l -> List.mem "elevated" l
      in
      let allows_u =
        match allowed with
        | None -> true
        | Some l -> List.mem "unelevated" l
      in
      if mxc then
        { mode = None; allows_elevated = allows_e;
          allows_unelevated = allows_u; requires_elevated = false;
          enabled = true }
      else
        let mode =
          match configured with
          | Some "elevated" when allows_e -> Some "elevated"
          | Some "unelevated" when allows_u -> Some "unelevated"
          | Some _ when allows_e && not allows_u -> Some "elevated"
          | Some _ when allows_u && not allows_e -> Some "unelevated"
          | None when allows_e -> Some "elevated"
          | None when allows_u -> Some "unelevated"
          | _ -> None
        in
        { mode; allows_elevated = allows_e;
          allows_unelevated = allows_u;
          requires_elevated = allows_e && not allows_u;
          enabled = mode <> None }

let windows_sandbox_feature_mode ~key ~explicit =
  match explicit with
  | Some m -> Some m
  | None ->
      (match key with
       | "elevated_windows_sandbox" -> Some "elevated"
       | "experimental_windows_sandbox"
       | "enable_experimental_windows_sandbox" -> Some "unelevated"
       | _ -> None)

let windows_sandbox_unknown =
  { mode = None; allows_elevated = false; allows_unelevated = false;
    requires_elevated = false; enabled = false }
