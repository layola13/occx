(* Selectable lists with shared picker controls and
   full-width focus rows.
   Upstream: bottom_pane/list_selection_view.rs lines
   1-2051 (65 residual declarations) at 52baeae.
   Selection/scrolling use filtered row indices; actions
   map back to source items and record ordered effects.
   Render produces a line plan (header, tabs, search,
   rows, side content, footer) with upstream geometry:
   menu inset 4, side gap 2, minimum list width 40.
   ococ overlap: tui_dialog picker shapes; numbering,
   toggle prefixes and search modes are codex. *)

let min_list_width_for_side = 40
let side_content_gap = 2
let menu_surface_horizontal_inset = 4
let max_popup_rows = 8

type side_content_width = Fixed of int | Half

let popup_content_width total_width =
  max 0 (total_width - menu_surface_horizontal_inset)

let side_by_side_layout_widths content_width side_content_width
    side_content_min_width =
  let side_width =
    match side_content_width with
    | Fixed 0 -> None
    | Fixed width -> Some width
    | Half -> Some (max 0 (content_width - side_content_gap) / 2)
  in
  match side_width with
  | None -> None
  | Some side_width ->
      if side_width < side_content_min_width then None
      else
        let list_width =
          max 0 (content_width - side_content_gap - side_width)
        in
        if list_width >= min_list_width_for_side then
          Some (list_width, side_width)
        else None

type selection_row_display = Wrapped | Single_line

type selection_action = unit -> string
type selection_key_action = string -> string

type selection_secondary_action = {
  secondary_key : string;
  secondary_action : selection_action;
  secondary_footer_hint : string;
}

type selection_action_kind = Primary | Secondary
type selection_toggle_action = bool -> string

type selection_toggle = {
  mutable toggle_is_on : bool;
  toggle_action : selection_toggle_action;
}

type selection_toggle_state = {
  state_is_on : bool;
  pending_actions : int;
}

type on_selection_changed_callback = (int -> string) option
type on_cancel_callback = (unit -> string) option

type selection_item = {
  name : string;
  child_label : char option;
  name_prefix_spans : string list;
  mutable toggle : selection_toggle option;
  checkbox_toggle : bool;
  mutable pending_toggle_actions : int;
  toggle_placeholder : string option;
  display_shortcut : string option;
  category_tag : string option;
  description : string option;
  selected_description : string option;
  is_current : bool;
  is_disabled : bool;
  actions : selection_action list;
  on_accept_key : selection_key_action option;
  secondary_action : selection_secondary_action option;
  footer_hint : string option;
  search_footer_hint : string option;
  dismiss_on_select : bool;
  require_explicit_confirmation : bool;
  dismiss_parent_on_child_accept : bool;
  search_value : string option;
  disabled_reason : string option;
  disabled_gutter_marker : string option;
}

let selection_item_default name =
  { name;
    child_label = None;
    name_prefix_spans = [];
    toggle = None;
    checkbox_toggle = false;
    pending_toggle_actions = 0;
    toggle_placeholder = None;
    display_shortcut = None;
    category_tag = None;
    description = None;
    selected_description = None;
    is_current = false;
    is_disabled = false;
    actions = [];
    on_accept_key = None;
    secondary_action = None;
    footer_hint = None;
    search_footer_hint = None;
    dismiss_on_select = false;
    require_explicit_confirmation = false;
    dismiss_parent_on_child_accept = false;
    search_value = None;
    disabled_reason = None;
    disabled_gutter_marker = None }

type selection_tab = {
  tab_id : string;
  tab_label : string;
  tab_items : selection_item list;
  tab_header : string list;
  tab_header_height : int -> int;
}

type search_mode = Immediate | On_demand of string
type column_width_mode = Auto_visible | Auto_all_rows
type description_layout = Columns | Below

type renderable = {
  render_lines : string list;
  desired_height : int -> int;
}

let empty_renderable =
  { render_lines = []; desired_height = (fun _ -> 0) }

let renderable_of_lines lines =
  { render_lines = lines;
    desired_height = (fun _ -> List.length lines) }

type selection_view_params = {
  presentation : string;
  picker_surface : string;
  max_visible_rows : int;
  reserve_result_rows : bool;
  allow_input_when_disconnected : bool;
  require_full_confirmation : bool;
  view_id : string option;
  title : string option;
  subtitle : string option;
  footer_note : string option;
  footer_hint : string option;
  tab_footer_hints : (string * string) list;
  items : selection_item list;
  search_items : selection_item list;
  tabs : selection_tab list;
  initial_tab_id : string option;
  is_searchable : bool;
  search_toggle_key : string option;
  search_mode : search_mode;
  has_search_editor : bool;
  auto_number_shortcuts : bool;
  search_placeholder : string option;
  col_width_mode : column_width_mode;
  row_display : selection_row_display;
  description_layout : description_layout;
  name_column_width : int option;
  header : renderable;
  header_view_all_hint : string option;
  header_gap : int;
  initial_selected_idx : int option;
  initial_search_query : string option;
  side_content : renderable;
  side_content_width : side_content_width;
  side_content_min_width : int;
  stacked_side_content : renderable option;
  preserve_side_content_bg : bool;
  on_selection_changed : on_selection_changed_callback;
  allow_cancel : bool;
  on_cancel : on_cancel_callback;
}

let selection_view_params_default =
  { presentation = "inline";
    picker_surface = "default";
    max_visible_rows = max_popup_rows;
    reserve_result_rows = false;
    allow_input_when_disconnected = false;
    require_full_confirmation = false;
    view_id = None;
    title = None;
    subtitle = None;
    footer_note = None;
    footer_hint = None;
    tab_footer_hints = [];
    items = [];
    search_items = [];
    tabs = [];
    initial_tab_id = None;
    is_searchable = false;
    search_toggle_key = None;
    search_mode = Immediate;
    has_search_editor = false;
    auto_number_shortcuts = true;
    search_placeholder = None;
    col_width_mode = Auto_visible;
    row_display = Wrapped;
    description_layout = Columns;
    name_column_width = None;
    header = empty_renderable;
    header_view_all_hint = None;
    header_gap = 1;
    initial_selected_idx = None;
    initial_search_query = None;
    side_content = empty_renderable;
    side_content_width = Fixed 0;
    side_content_min_width = 0;
    stacked_side_content = None;
    preserve_side_content_bg = false;
    on_selection_changed = None;
    allow_cancel = true;
    on_cancel = None }

type scroll_state = {
  mutable selected_idx : int option;
  mutable scroll_top : int;
}

let scroll_state_new () = { selected_idx = None; scroll_top = 0 }

let scroll_reset state =
  state.selected_idx <- None;
  state.scroll_top <- 0

let scroll_clear_if_empty state len =
  if len <> 0 then false
  else (
    state.selected_idx <- None;
    state.scroll_top <- 0;
    true)

let scroll_clamp_selection state len =
  if not (scroll_clear_if_empty state len) then
    state.selected_idx <-
      Some (min (Option.value state.selected_idx ~default:0) (len - 1))

let scroll_ensure_visible state len visible_rows =
  if len = 0 || visible_rows = 0 then state.scroll_top <- 0
  else
    match state.selected_idx with
    | Some sel ->
        if sel < state.scroll_top then state.scroll_top <- sel
        else
          let bottom = state.scroll_top + visible_rows - 1 in
          if sel > bottom then
            state.scroll_top <- sel + 1 - visible_rows
    | None -> state.scroll_top <- 0

let scroll_move_up_wrap state len =
  if not (scroll_clear_if_empty state len) then
    state.selected_idx <-
      Some
        (match state.selected_idx with
         | Some idx when idx > 0 -> idx - 1
         | Some _ -> len - 1
         | None -> 0)

let scroll_move_down_wrap state len =
  if not (scroll_clear_if_empty state len) then
    state.selected_idx <-
      Some
        (match state.selected_idx with
         | Some idx when idx + 1 < len -> idx + 1
         | _ -> 0)

let scroll_page_up_clamped state len visible_rows =
  if not (scroll_clear_if_empty state len) then
    let step = max 1 visible_rows in
    let current =
      min (Option.value state.selected_idx ~default:0) (len - 1)
    in
    state.selected_idx <- Some (max 0 (current - step));
    scroll_ensure_visible state len visible_rows

let scroll_page_down_clamped state len visible_rows =
  if not (scroll_clear_if_empty state len) then
    let step = max 1 visible_rows in
    let current =
      min (Option.value state.selected_idx ~default:0) (len - 1)
    in
    state.selected_idx <- Some (min (current + step) (len - 1));
    scroll_ensure_visible state len visible_rows

let scroll_jump_top state len visible_rows =
  if not (scroll_clear_if_empty state len) then (
    state.selected_idx <- Some 0;
    scroll_ensure_visible state len visible_rows)

let scroll_jump_bottom state len visible_rows =
  if not (scroll_clear_if_empty state len) then (
    state.selected_idx <- Some (len - 1);
    scroll_ensure_visible state len visible_rows)

type view_completion = Accepted | Cancelled
type cancellation_event = Handled | Not_handled

type list_keymap = {
  move_up : string list;
  move_down : string list;
  page_up : string list;
  page_down : string list;
  jump_top : string list;
  jump_bottom : string list;
  move_left : string list;
  move_right : string list;
  accept : string list;
  cancel : string list;
}

(* RuntimeKeymap list defaults (keymap.rs): horizontal
   movement is Left/Right + Ctrl-H/Ctrl-L (plain h/l type
   into search), jump is Home/End only, cancel is Esc
   only. *)
let list_keymap_default =
  { move_up = [ "up"; "ctrl+p"; "ctrl+k"; "k" ];
    move_down = [ "down"; "ctrl+n"; "ctrl+j"; "j" ];
    page_up = [ "pageup"; "ctrl+b" ];
    page_down = [ "pagedown"; "ctrl+f" ];
    jump_top = [ "home" ];
    jump_bottom = [ "end" ];
    move_left = [ "left"; "ctrl+h" ];
    move_right = [ "right"; "ctrl+l" ];
    accept = [ "enter" ];
    cancel = [ "esc" ] }

type list_selection_view = {
  presentation : string;
  picker_surface : string;
  max_visible_rows : int;
  reserve_result_rows : bool;
  allow_input_when_disconnected : bool;
  require_full_confirmation : bool;
  view_id : string option;
  footer_note : string option;
  footer_hint : string option;
  tab_footer_hints : (string * string) list;
  items : selection_item list;
  search_items : selection_item list;
  tabs : selection_tab list;
  mutable active_tab_idx : int option;
  state : scroll_state;
  mutable completion : view_completion option;
  mutable dismiss_after_child_accept : bool;
  is_searchable : bool;
  search_toggle_key : string option;
  search_mode : search_mode;
  has_search_editor : bool;
  mutable search_active : bool;
  auto_number_shortcuts : bool;
  mutable search_query : string;
  search_placeholder : string option;
  col_width_mode : column_width_mode;
  row_display : selection_row_display;
  description_layout : description_layout;
  name_column_width : int option;
  mutable filtered_indices : int list;
  mutable last_selected_actual_idx : int option;
  mutable rendered_item_count : int;
  mutable search_cursor : (int * int) option;
  header : renderable;
  header_view_all_hint : string option;
  header_gap : int;
  mutable initial_selected_idx : int option;
  side_content : renderable;
  side_content_width : side_content_width;
  side_content_min_width : int;
  stacked_side_content : renderable option;
  preserve_side_content_bg : bool;
  on_selection_changed : on_selection_changed_callback;
  allow_cancel : bool;
  on_cancel : on_cancel_callback;
  keymap : list_keymap;
  mutable effects : string list;
}

let selection_toggle_on_prefix = "[*] "
let selection_checkbox_on_prefix = "[x] "
let selection_toggle_off_prefix = "[ ] "
let selection_toggle_unavailable_prefix = "[-] "
let selection_toggle_blocked_prefix = "[!] "

let selection_toggle_prefix item toggle =
  if toggle.toggle_is_on then
    if item.checkbox_toggle then selection_checkbox_on_prefix
    else selection_toggle_on_prefix
  else selection_toggle_off_prefix

let selection_item_toggle_prefix item =
  match item.toggle_placeholder with
  | Some _ as placeholder -> placeholder
  | None ->
      Option.map
        (fun toggle -> selection_toggle_prefix item toggle)
        item.toggle

let item_is_enabled item =
  item.disabled_reason = None && not item.is_disabled

let tabs_enabled view = view.active_tab_idx <> None

let search_items_active view =
  view.search_query <> "" && view.search_items <> []

let active_items view =
  if search_items_active view then view.search_items
  else
    match view.active_tab_idx with
    | Some idx -> (
        match List.nth_opt view.tabs idx with
        | Some tab -> tab.tab_items
        | None -> view.items)
    | None -> view.items

let active_items_mut view = active_items view

let selected_actual_idx view =
  match view.state.selected_idx with
  | Some visible_idx -> List.nth_opt view.filtered_indices visible_idx
  | None -> None

let selected_item view =
  match selected_actual_idx view with
  | Some idx -> List.nth_opt (active_items view) idx
  | None -> None

let selected_item_has_toggle view =
  match selected_item view with
  | Some item -> item.toggle <> None && item_is_enabled item
  | None -> false

let selected_item_has_toggle_placeholder view =
  match selected_item view with
  | Some item ->
      item.toggle = None
      && item.toggle_placeholder <> None
      && item_is_enabled item
  | None -> false

let record_effect view effect = view.effects <- view.effects @ [ effect ]

let fire_selection_changed view =
  match (view.on_selection_changed, selected_actual_idx view) with
  | Some callback, Some actual ->
      record_effect view (callback actual)
  | _ -> ()

let visible_len view = List.length view.filtered_indices

let visible_rows view len =
  let rendered = view.rendered_item_count in
  let limit =
    if rendered > 0 then min view.max_visible_rows rendered
    else view.max_visible_rows
  in
  min limit (max 1 len)

let first_enabled_visible_idx view =
  let items = active_items view in
  let rec go idx = function
    | [] -> None
    | actual_idx :: rest -> (
        match List.nth_opt items actual_idx with
        | Some item when item_is_enabled item -> Some idx
        | _ -> go (idx + 1) rest)
  in
  go 0 view.filtered_indices

let enabled_actual_idx view actual_idx =
  match List.nth_opt (active_items view) actual_idx with
  | Some item when item_is_enabled item -> Some actual_idx
  | _ -> None

let select_first_enabled_row view =
  let selected =
    match first_enabled_visible_idx view with
    | Some _ as found -> found
    | None ->
        if view.filtered_indices <> [] then Some 0 else None
  in
  view.state.selected_idx <- selected;
  view.state.scroll_top <- 0

let apply_filter view =
  let previously_selected =
    let from_selected =
      match selected_actual_idx view with
      | Some actual_idx -> enabled_actual_idx view actual_idx
      | None -> None
    in
    let from_initial =
      match view.initial_selected_idx with
      | Some actual_idx ->
          view.initial_selected_idx <- None;
          enabled_actual_idx view actual_idx
      | None -> None
    in
    let from_current =
      if view.is_searchable then None
      else
        let rec go idx = function
          | [] -> None
          | item :: rest ->
              if item.is_current && item_is_enabled item then
                Some idx
              else go (idx + 1) rest
        in
        go 0 (active_items view)
    in
    match from_selected with
    | Some _ as found -> found
    | None -> (
        match from_initial with
        | Some _ as found -> found
        | None -> from_current)
  in
  if view.is_searchable && view.search_query <> "" then
    let query_lower = String.lowercase_ascii view.search_query in
    view.filtered_indices <-
      List.filter_map
        (fun (idx, item) ->
          match item.search_value with
          | Some value
            when
              let value_lower = String.lowercase_ascii value in
              let rec contains pos =
                pos + String.length query_lower
                <= String.length value_lower
                && (String.sub value_lower pos
                      (String.length query_lower)
                    = query_lower
                    || contains (pos + 1))
              in
              contains 0 ->
              Some idx
          | _ -> None)
        (List.mapi (fun idx item -> (idx, item)) (active_items view))
  else
    view.filtered_indices <-
      List.mapi (fun idx _ -> idx) (active_items view);
  let len = List.length view.filtered_indices in
  let position_of actual_idx =
    let rec go idx = function
      | [] -> None
      | cur :: rest ->
          if cur = actual_idx then Some idx else go (idx + 1) rest
    in
    go 0 view.filtered_indices
  in
  let selected_visible_idx =
    let from_state =
      match view.state.selected_idx with
      | Some visible_idx -> (
          match List.nth_opt view.filtered_indices visible_idx with
          | Some actual_idx -> position_of actual_idx
          | None -> None)
      | None -> None
    in
    match from_state with
    | Some _ as found -> found
    | None -> (
        match previously_selected with
        | Some actual_idx -> position_of actual_idx
        | None -> None)
  in
  view.state.selected_idx <-
    (let enabled_visible =
       match selected_visible_idx with
       | Some visible_idx -> (
           match List.nth_opt view.filtered_indices visible_idx with
           | Some actual_idx -> (
               match List.nth_opt (active_items view) actual_idx with
               | Some item when item_is_enabled item ->
                   Some visible_idx
               | _ -> None)
           | None -> None)
       | None -> None
     in
     match enabled_visible with
     | Some _ as found -> found
     | None -> (
         match first_enabled_visible_idx view with
         | Some _ as found -> found
         | None -> if len > 0 then Some 0 else None));
  let visible = visible_rows view len in
  scroll_clamp_selection view.state len;
  scroll_ensure_visible view.state len visible;
  if selected_actual_idx view <> previously_selected then
    fire_selection_changed view

let edit_search_query view edit =
  let search_items_were_active = search_items_active view in
  view.search_query <- edit view.search_query;
  if search_items_were_active <> search_items_active view then
    scroll_reset view.state;
  apply_filter view

let active_header view width =
  match view.active_tab_idx with
  | Some idx -> (
      match List.nth_opt view.tabs idx with
      | Some tab when tab.tab_header_height width > 0 ->
          { render_lines = tab.tab_header;
            desired_height = tab.tab_header_height }
      | _ -> view.header)
  | None -> view.header

let header_height view width =
  let active_height = (active_header view width).desired_height width in
  if view.reserve_result_rows then
    let tab_max =
      List.fold_left
        (fun acc tab -> max acc (tab.tab_header_height width))
        active_height view.tabs
    in
    max tab_max active_height
  else active_height

let active_tab_id view =
  match view.active_tab_idx with
  | Some idx ->
      Option.map (fun tab -> tab.tab_id) (List.nth_opt view.tabs idx)
  | None -> None

let on_demand_search_active view =
  view.search_active
  && (match view.search_mode with On_demand _ -> true | _ -> false)

let search_field_visible view =
  view.is_searchable && view.search_active

let active_footer_hint view =
  let from_item =
    match selected_item view with
    | Some item ->
        if on_demand_search_active view then
          match item.search_footer_hint with
          | Some _ as hint -> hint
          | None -> (
              match item.footer_hint with
              | Some _ as hint -> hint
              | None ->
                  Option.map
                    (fun action -> action.secondary_footer_hint)
                    item.secondary_action)
        else
          (match item.footer_hint with
           | Some _ as hint -> hint
           | None ->
               Option.map
                 (fun action -> action.secondary_footer_hint)
                 item.secondary_action)
    | None -> None
  in
  match from_item with
  | Some _ as hint -> hint
  | None -> (
      let from_tab =
        match active_tab_id view with
        | Some tab_id -> List.assoc_opt tab_id view.tab_footer_hints
        | None -> None
      in
      match from_tab with
      | Some _ as hint -> hint
      | None -> view.footer_hint)

type display_row = {
  row_name : string;
  row_prefix : string;
  row_description : string option;
  row_disabled : bool;
  row_disabled_reason : string option;
  row_category_tag : string option;
  row_wrap_indent : int option;
}

let build_rows view =
  let items = active_items view in
  let enabled_count =
    List.fold_left
      (fun acc actual_idx ->
        match List.nth_opt items actual_idx with
        | Some item
          when item_is_enabled item && item.child_label = None ->
            acc + 1
        | _ -> acc)
      0 view.filtered_indices
  in
  let enabled_row_number_width =
    String.length (string_of_int (max 1 enabled_count))
  in
  let enabled_row_number = ref 0 in
  List.filter_map
    (fun (visible_idx, actual_idx) ->
      match List.nth_opt items actual_idx with
      | None -> None
      | Some item ->
          let is_selected =
            view.state.selected_idx = Some visible_idx
          in
          let prefix = if is_selected then "\xe2\x80\xba" else " " in
          let marker = if item.is_current then " (current)" else "" in
          let is_disabled =
            item.is_disabled || item.disabled_reason <> None
          in
          let wrap_prefix =
            if view.is_searchable then prefix ^ " "
            else if not view.auto_number_shortcuts then
              match item.display_shortcut with
              | Some shortcut ->
                  Printf.sprintf "%s %s. " prefix shortcut
              | None -> prefix ^ " "
            else if is_disabled then
              match item.disabled_gutter_marker with
              | Some marker ->
                  let padding =
                    String.make
                      (max 0
                         (enabled_row_number_width
                          - String.length marker))
                      ' '
                  in
                  Printf.sprintf "%s %s%s  " prefix padding marker
              | None ->
                  prefix ^ " "
                  ^ String.make (enabled_row_number_width + 2) ' '
            else
              match item.child_label with
              | Some label ->
                  Printf.sprintf "%s    %c. " prefix label
              | None ->
                  incr enabled_row_number;
                  if !enabled_row_number <= 9 then
                    Printf.sprintf "%s %d. " prefix
                      !enabled_row_number
                  else
                    let number_width =
                      String.length
                        (string_of_int !enabled_row_number)
                    in
                    prefix ^ " "
                    ^ String.make (number_width + 2) ' '
          in
          let name_prefix =
            wrap_prefix
            ^ Option.value (selection_item_toggle_prefix item)
                ~default:""
            ^ String.concat "" item.name_prefix_spans
          in
          let description =
            if is_selected then
              match item.selected_description with
              | Some _ as desc -> desc
              | None -> item.description
            else item.description
          in
          Some
            { row_name = item.name ^ marker;
              row_prefix = name_prefix;
              row_description = description;
              row_disabled = is_disabled;
              row_disabled_reason = item.disabled_reason;
              row_category_tag = item.category_tag;
              row_wrap_indent =
                (if
                   description = None
                   && item.disabled_reason = None
                 then Some (String.length wrap_prefix)
                 else None) })
    (List.mapi (fun idx actual -> (idx, actual)) view.filtered_indices)

let switch_tab view step =
  match view.active_tab_idx with
  | None -> ()
  | Some active_idx ->
      let len = List.length view.tabs in
      if len = 0 then ()
      else
        let next_idx =
          if step < 0 then
            if active_idx = 0 then len - 1 else active_idx - 1
          else (active_idx + 1) mod len
        in
        view.active_tab_idx <- Some next_idx;
        if view.search_items = [] then view.search_query <- "";
        view.rendered_item_count <- 0;
        scroll_reset view.state;
        apply_filter view;
        if view.state.selected_idx = None then
          select_first_enabled_row view;
        fire_selection_changed view

let actual_idx_for_enabled_number view number =
  if number = 0 then None
  else
    let enabled =
      List.filter_map
        (fun (idx, item) ->
          if item_is_enabled item && item.child_label = None then
            Some idx
          else None)
        (List.mapi
           (fun idx item -> (idx, item))
           (active_items view))
    in
    List.nth_opt enabled (number - 1)

let visible_idx_is_disabled view idx =
  match List.nth_opt view.filtered_indices idx with
  | Some actual_idx -> (
      match List.nth_opt (active_items view) actual_idx with
      | Some item ->
          item.disabled_reason <> None || item.is_disabled
      | None -> false)
  | None -> false

let selected_visible_idx_is_disabled view =
  match view.state.selected_idx with
  | Some idx -> visible_idx_is_disabled view idx
  | None -> false

let skip_disabled_down view =
  let len = visible_len view in
  for _ = 1 to len do
    if selected_visible_idx_is_disabled view then
      scroll_move_down_wrap view.state len
  done

let skip_disabled_up view =
  let len = visible_len view in
  for _ = 1 to len do
    if selected_visible_idx_is_disabled view then
      scroll_move_up_wrap view.state len
  done

let skip_disabled_down_clamped view =
  match view.state.selected_idx with
  | None -> ()
  | Some start ->
      if visible_idx_is_disabled view start then
        let len = visible_len view in
        let rec find_down idx =
          if idx >= len then None
          else if not (visible_idx_is_disabled view idx) then
            Some idx
          else find_down (idx + 1)
        in
        let rec find_up idx =
          if idx < 0 then None
          else if not (visible_idx_is_disabled view idx) then
            Some idx
          else find_up (idx - 1)
        in
        view.state.selected_idx <-
          (match find_down (start + 1) with
           | Some _ as found -> found
           | None -> (
               match find_up (start - 1) with
               | Some _ as found -> found
               | None -> Some start))

let skip_disabled_up_clamped view =
  match view.state.selected_idx with
  | None -> ()
  | Some start ->
      if visible_idx_is_disabled view start then
        let len = visible_len view in
        let rec find_down idx =
          if idx >= len then None
          else if not (visible_idx_is_disabled view idx) then
            Some idx
          else find_down (idx + 1)
        in
        let rec find_up idx =
          if idx < 0 then None
          else if not (visible_idx_is_disabled view idx) then
            Some idx
          else find_up (idx - 1)
        in
        view.state.selected_idx <-
          (match find_up (start - 1) with
           | Some _ as found -> found
           | None -> (
               match find_down (start + 1) with
               | Some _ as found -> found
               | None -> Some start))

let navigate view move skip =
  let before = selected_actual_idx view in
  let len = visible_len view in
  let visible = visible_rows view len in
  move len visible;
  skip view;
  scroll_ensure_visible view.state len visible;
  if selected_actual_idx view <> before then
    fire_selection_changed view

let move_up view =
  navigate view
    (fun len _ -> scroll_move_up_wrap view.state len)
    skip_disabled_up

let move_down view =
  navigate view
    (fun len _ -> scroll_move_down_wrap view.state len)
    skip_disabled_down

let page_up view =
  navigate view
    (fun len visible ->
      scroll_page_up_clamped view.state len visible)
    skip_disabled_up_clamped

let page_down view =
  navigate view
    (fun len visible ->
      scroll_page_down_clamped view.state len visible)
    skip_disabled_down_clamped

let jump_top view =
  navigate view
    (fun len visible -> scroll_jump_top view.state len visible)
    skip_disabled_down_clamped

let jump_bottom view =
  navigate view
    (fun len visible -> scroll_jump_bottom view.state len visible)
    skip_disabled_up_clamped

let toggle_selected view =
  match selected_item view with
  | None -> ()
  | Some item ->
      if item_is_enabled item then
        match item.toggle with
        | None -> ()
        | Some toggle ->
            toggle.toggle_is_on <- not toggle.toggle_is_on;
            item.pending_toggle_actions <-
              item.pending_toggle_actions + 1;
            record_effect view
              (toggle.toggle_action toggle.toggle_is_on)

let accept view kind key =
  let selected = selected_actual_idx view in
  let checkbox =
    kind = Primary
    &&
    match selected_item view with
    | Some item -> item.checkbox_toggle
    | None -> false
  in
  if checkbox then (
    toggle_selected view;
    view.last_selected_actual_idx <- selected)
  else
    match selected_item view with
    | Some item ->
        if item.is_disabled || item.disabled_reason <> None then ()
        else
          let proceed =
            match kind with
            | Primary ->
                List.iter
                  (fun action -> record_effect view (action ()))
                  item.actions;
                (match item.on_accept_key with
                 | Some action ->
                     record_effect view (action key)
                 | None -> ());
                true
            | Secondary -> (
                match item.secondary_action with
                | None -> false
                | Some action ->
                    record_effect view (action.secondary_action ());
                    true)
          in
          if proceed then begin
            (if item.dismiss_on_select then
               view.completion <- Some Accepted
             else if item.dismiss_parent_on_child_accept then
               view.dismiss_after_child_accept <- true);
            view.last_selected_actual_idx <- selected
          end
    | None ->
        if selected = None then (
          (match view.on_cancel with
           | Some callback -> record_effect view (callback ())
           | None -> ());
          view.completion <- Some Cancelled)

let select_shortcut view actual_idx key =
  let previously_selected = selected_actual_idx view in
  view.state.selected_idx <- Some actual_idx;
  let requires_confirmation =
    match List.nth_opt (active_items view) actual_idx with
    | Some item -> item.require_explicit_confirmation
    | None -> false
  in
  if requires_confirmation then begin
    if selected_actual_idx view <> previously_selected then
      fire_selection_changed view
  end
  else accept view Primary key

let search_query view =
  if search_field_visible view then Some view.search_query else None

let stop_on_demand_search view =
  view.search_active <- false;
  edit_search_query view (fun _ -> "")

let set_search_query view query =
  let selected = selected_actual_idx view in
  let changes_item_source =
    search_items_active view
    <> (query <> "" && view.search_items <> [])
  in
  view.search_active <- true;
  view.search_query <- query;
  if changes_item_source then (
    scroll_reset view.state;
    view.initial_selected_idx <- None)
  else (
    view.state.selected_idx <- None;
    view.initial_selected_idx <- selected);
  apply_filter view

let take_last_selected_index view =
  let taken = view.last_selected_actual_idx in
  view.last_selected_actual_idx <- None;
  taken

let wrap_text_lines text width =
  if text = "" then []
  else
    let width = max 1 width in
    let words = String.split_on_char ' ' text in
    let lines = ref [] in
    let current = ref "" in
    List.iter
      (fun word ->
        if !current = "" then current := word
        else if String.length !current + 1 + String.length word
                <= width
        then current := !current ^ " " ^ word
        else (
          lines := !current :: !lines;
          current := word))
      words;
    if !current <> "" then lines := !current :: !lines;
    List.rev !lines

let all_items view =
  view.items @ view.search_items
  @ List.concat_map (fun tab -> tab.tab_items) view.tabs

let footer_hint_lines view width =
  match active_footer_hint view with
  | None -> []
  | Some hint ->
      let lines = wrap_text_lines hint width in
      if view.reserve_result_rows then
        let heights =
          List.map
            (fun (_, hint) ->
              List.length (wrap_text_lines hint width))
            view.tab_footer_hints
          @ (match view.footer_hint with
             | Some hint ->
                 [ List.length (wrap_text_lines hint width) ]
             | None -> [])
          @ List.concat_map
              (fun (item : selection_item) ->
                let primary =
                  match item.footer_hint with
                  | Some _ as hint -> hint
                  | None ->
                      Option.map
                        (fun action ->
                          action.secondary_footer_hint)
                        item.secondary_action
                in
                List.filter_map
                  (fun hint ->
                    Option.map
                      (fun hint ->
                        List.length (wrap_text_lines hint width))
                      hint)
                  [ primary; item.search_footer_hint ])
              (all_items view)
        in
        let height =
          List.fold_left max (List.length lines) heights
        in
        lines
        @ List.init (height - List.length lines) (fun _ -> "")
      else lines

let footer_note_lines view width show_selected_description =
  let note =
    let from_description =
      if show_selected_description then
        match selected_item view with
        | Some item -> item.description
        | None -> None
      else None
    in
    match from_description with
    | Some _ as note -> note
    | None -> view.footer_note
  in
  let lines =
    match note with
    | Some note -> wrap_text_lines note width
    | None -> []
  in
  if view.reserve_result_rows && show_selected_description then
    let heights =
      List.filter_map
        (fun item ->
          Option.map
            (fun description ->
              List.length (wrap_text_lines description width))
            item.description)
        (all_items view)
      @ (match view.footer_note with
         | Some note ->
             [ List.length (wrap_text_lines note width) ]
         | None -> [])
    in
    let height = List.fold_left max (List.length lines) heights in
    lines @ List.init (height - List.length lines) (fun _ -> "")
  else lines

let result_area_height view measured_height =
  if view.reserve_result_rows then
    max measured_height (min view.max_visible_rows 65535)
  else measured_height

type buffer = {
  buffer_width : int;
  buffer_height : int;
  cells : (string * string) array array;
}

type rect = { x : int; y : int; rect_width : int; rect_height : int }

let clipped_rect buf area =
  let min_x = max area.x 0 in
  let min_y = max area.y 0 in
  let max_x = min (area.x + area.rect_width) buf.buffer_width in
  let max_y = min (area.y + area.rect_height) buf.buffer_height in
  (min_x, min_y, max_x, max_y)

let clear_to_terminal_bg buf area =
  let min_x, min_y, max_x, max_y = clipped_rect buf area in
  for y = min_y to max_y - 1 do
    for x = min_x to max_x - 1 do
      buf.cells.(y).(x) <- (" ", "reset")
    done
  done

let force_bg_to_terminal_bg buf area =
  let min_x, min_y, max_x, max_y = clipped_rect buf area in
  for y = min_y to max_y - 1 do
    for x = min_x to max_x - 1 do
      let symbol, _ = buf.cells.(y).(x) in
      buf.cells.(y).(x) <- (symbol, "reset_bg")
    done
  done

let stacked_side_content view =
  match view.stacked_side_content with
  | Some content -> content
  | None -> view.side_content

let side_layout_width view content_width =
  Option.map snd
    (side_by_side_layout_widths content_width
       view.side_content_width view.side_content_min_width)

let list_selection_view_new params keymap =
  let header =
    if params.title <> None || params.subtitle <> None then
      let title_lines =
        (match params.title with
         | Some title -> [ title ]
         | None -> [])
        @ (match params.subtitle with
           | Some subtitle -> [ subtitle ]
           | None -> [])
      in
      { render_lines = params.header.render_lines @ title_lines;
        desired_height =
          (fun width ->
            params.header.desired_height width
            + List.length title_lines) }
    else params.header
  in
  let active_tab_idx =
    if params.tabs = [] then None
    else
      let found =
        match params.initial_tab_id with
        | Some initial_id ->
            let rec go idx = function
              | [] -> None
              | tab :: rest ->
                  if tab.tab_id = initial_id then Some idx
                  else go (idx + 1) rest
            in
            go 0 params.tabs
        | None -> None
      in
      Some (Option.value found ~default:0)
  in
  let has_initial_selected_idx =
    params.initial_selected_idx <> None
  in
  let search_active =
    params.search_mode = Immediate
    || params.initial_search_query <> None
  in
  let view =
    { presentation = params.presentation;
      picker_surface = params.picker_surface;
      max_visible_rows = max 1 params.max_visible_rows;
      reserve_result_rows = params.reserve_result_rows;
      allow_input_when_disconnected =
        params.allow_input_when_disconnected;
      require_full_confirmation = params.require_full_confirmation;
      view_id = params.view_id;
      footer_note = params.footer_note;
      footer_hint = params.footer_hint;
      tab_footer_hints = params.tab_footer_hints;
      items = params.items;
      search_items = params.search_items;
      tabs = params.tabs;
      active_tab_idx;
      state = scroll_state_new ();
      completion = None;
      dismiss_after_child_accept = false;
      is_searchable = params.is_searchable;
      search_toggle_key = params.search_toggle_key;
      search_mode = params.search_mode;
      has_search_editor = params.has_search_editor;
      search_active;
      auto_number_shortcuts = params.auto_number_shortcuts;
      search_query =
        Option.value params.initial_search_query ~default:"";
      search_placeholder =
        (if params.is_searchable then params.search_placeholder
         else None);
      col_width_mode = params.col_width_mode;
      row_display = params.row_display;
      description_layout = params.description_layout;
      name_column_width = params.name_column_width;
      filtered_indices = [];
      last_selected_actual_idx = None;
      rendered_item_count = 0;
      search_cursor = None;
      header;
      header_view_all_hint = params.header_view_all_hint;
      header_gap = params.header_gap;
      initial_selected_idx = params.initial_selected_idx;
      side_content = params.side_content;
      side_content_width = params.side_content_width;
      side_content_min_width = params.side_content_min_width;
      stacked_side_content = params.stacked_side_content;
      preserve_side_content_bg = params.preserve_side_content_bg;
      on_selection_changed = params.on_selection_changed;
      allow_cancel = params.allow_cancel;
      on_cancel = params.on_cancel;
      keymap;
      effects = [] }
  in
  apply_filter view;
  if
    tabs_enabled view && not has_initial_selected_idx
    && view.state.selected_idx = None
  then select_first_enabled_row view;
  view

(* -- Key handling -- *)

type key_event = {
  code : string;
  char : char option;
  ctrl : bool;
  alt : bool;
}

let key_event_of_code code =
  { code; char = None; ctrl = false; alt = false }

let is_plain_text_key_event event =
  match event.char with
  | Some _ -> not event.ctrl && not event.alt
  | None -> false

let key_matches bindings event =
  let name =
    match event.char with
    | Some c when not event.ctrl && not event.alt ->
        String.make 1 c
    | _ -> event.code
  in
  List.mem name bindings

let on_ctrl_c view =
  if on_demand_search_active view then (
    stop_on_demand_search view;
    Handled)
  else if not view.allow_cancel then Not_handled
  else (
    (match view.on_cancel with
     | Some callback -> record_effect view (callback ())
     | None -> ());
    view.completion <- Some Cancelled;
    Handled)

let handle_key_event_with_activation_key view event activation_key =
  if
    view.require_full_confirmation && view.rendered_item_count = 0
  then
    if view.allow_cancel && key_matches view.keymap.cancel event
    then ignore (on_ctrl_c view)
    else ()
  else
    let key =
      match activation_key with
      | Some key -> key
      | None -> event.code
    in
    let search_visible = search_field_visible view in
    let allow_plain_char_navigation =
      (not search_visible) || not (is_plain_text_key_event event)
    in
    let allow_plain_char_actions =
      (not (on_demand_search_active view))
      || not (is_plain_text_key_event event)
    in
    let action_known =
      key_matches view.keymap.move_up event
      || key_matches view.keymap.move_down event
      || key_matches view.keymap.page_up event
      || key_matches view.keymap.page_down event
      || key_matches view.keymap.jump_top event
      || key_matches view.keymap.jump_bottom event
      || key_matches view.keymap.move_left event
      || key_matches view.keymap.move_right event
      || key_matches view.keymap.accept event
      || key_matches view.keymap.cancel event
    in
    if
      (match view.search_toggle_key with
       | Some toggle_key -> event.code = toggle_key
       | None -> false)
      && not action_known && selected_item_has_toggle view
    then toggle_selected view
    else if
      allow_plain_char_navigation
      && key_matches view.keymap.move_up event
    then move_up view
    else if
      allow_plain_char_navigation
      && key_matches view.keymap.move_down event
    then move_down view
    else if
      allow_plain_char_navigation
      && key_matches view.keymap.page_up event
    then page_up view
    else if
      allow_plain_char_navigation
      && key_matches view.keymap.page_down event
    then page_down view
    else if
      allow_plain_char_navigation
      && key_matches view.keymap.jump_top event
    then jump_top view
    else if
      allow_plain_char_navigation
      && key_matches view.keymap.jump_bottom event
    then jump_bottom view
    else if
      allow_plain_char_navigation && tabs_enabled view
      && key_matches view.keymap.move_left event
    then switch_tab view (-1)
    else if
      allow_plain_char_navigation && tabs_enabled view
      && key_matches view.keymap.move_right event
    then switch_tab view 1
    else if event.code = "esc" && on_demand_search_active view then
      stop_on_demand_search view
    else if event.code = "enter" && on_demand_search_active view
    then accept view Primary key
    else if event.code = "backspace" && search_visible then
      edit_search_query view (fun query ->
          if query = "" then query
          else String.sub query 0 (String.length query - 1))
    else if
      event.char = Some ' ' && not event.ctrl && not event.alt
      && selected_item_has_toggle view && not action_known
      && ((not search_visible)
          || (view.search_mode = Immediate
              && view.search_query = ""))
    then toggle_selected view
    else if
      event.char = Some ' ' && search_visible
      && view.search_mode = Immediate && view.search_query = ""
      && selected_item_has_toggle_placeholder view
    then ()
    else if
      allow_plain_char_actions && view.allow_cancel
      && key_matches view.keymap.cancel event
    then ignore (on_ctrl_c view)
    else if
      allow_plain_char_actions
      && key_matches view.keymap.accept event
    then accept view Primary key
    else if
      allow_plain_char_navigation
      &&
      (match selected_item view with
       | Some item -> (
           match item.secondary_action with
           | Some action -> event.code = action.secondary_key
           | None -> false)
       | None -> false)
    then accept view Secondary key
    else if
      view.is_searchable && not view.search_active
      && (match view.search_mode with
          | On_demand binding -> event.code = binding
          | Immediate -> false)
    then view.search_active <- true
    else
      match event.char with
      | Some c when Char.code c < 32 -> ()
      | Some c
        when search_visible && not event.ctrl && not event.alt ->
          edit_search_query view (fun query ->
              query ^ String.make 1 c)
      | Some c
        when (not view.is_searchable) && not event.ctrl
             && not event.alt -> (
          let shortcut_idx =
            let rec go idx = function
              | [] -> None
              | item :: rest ->
                  if
                    ((match item.display_shortcut with
                      | Some shortcut ->
                          shortcut = String.make 1 c
                      | None -> false)
                     || item.child_label = Some c)
                    && item_is_enabled item
                  then Some idx
                  else go (idx + 1) rest
            in
            go 0 view.items
          in
          match shortcut_idx with
          | Some idx -> select_shortcut view idx key
          | None ->
              if view.auto_number_shortcuts && c >= '0' && c <= '9'
              then
                match
                  actual_idx_for_enabled_number view
                    (Char.code c - Char.code '0')
                with
                | Some idx -> select_shortcut view idx key
                | None -> ())
      | _ -> ()

let handle_key_event view event =
  handle_key_event_with_activation_key view event None

(* Upstream clipboard_paste.rs lines 371-374:
   pasted.split_whitespace().join(" "), empty is None;
   split_whitespace is Unicode White_Space, so tabs,
   repeated spaces and NBSP/ideographic-space runs all
   collapse, and a Unicode-whitespace-only paste is
   None. *)
let normalize_pasted_search_query pasted =
  match Codex_markdown_table_render.split_whitespace pasted with
  | [] -> None
  | parts -> Some (String.concat " " parts)

let handle_paste view pasted =
  if not (search_field_visible view) then false
  else
    match normalize_pasted_search_query pasted with
    | None -> false
    | Some pasted ->
        edit_search_query view (fun query -> query ^ pasted);
        true

let accepts_input_when_disconnected view =
  view.allow_input_when_disconnected

let is_complete view = view.completion <> None
let completion view = view.completion

let dismiss_after_child_accept view =
  view.dismiss_after_child_accept

let clear_dismiss_after_child_accept view =
  view.dismiss_after_child_accept <- false

let view_id view = view.view_id
let selected_index view = selected_actual_idx view

let selection_toggle_states view =
  List.map
    (fun item ->
      match item.toggle with
      | Some toggle when item.pending_toggle_actions > 0 ->
          Some
            { state_is_on = toggle.toggle_is_on;
              pending_actions = item.pending_toggle_actions }
      | _ -> None)
    (active_items view)

let complete_selection_toggle view index =
  match List.nth_opt (active_items_mut view) index with
  | Some item ->
      item.pending_toggle_actions <-
        max 0 (item.pending_toggle_actions - 1)
  | None -> ()

let rendered_item_count view = view.rendered_item_count

let tab_bar_height view _width =
  if view.tabs = [] then 0 else 1

let rows_height view width =
  let rows = build_rows view in
  let measured =
    match view.row_display with
    | Wrapped ->
        let visible =
          List.filteri
            (fun idx _ ->
              idx >= view.state.scroll_top
              && idx < view.state.scroll_top + view.max_visible_rows)
            rows
        in
        List.fold_left
          (fun acc row ->
            let text =
              row.row_prefix ^ row.row_name
              ^ Option.value row.row_description ~default:""
            in
            acc
            + max 1
                (List.length
                   (wrap_text_lines text (max 1 width))))
          0 visible
    | Single_line ->
        max 1 (min (List.length rows) view.max_visible_rows)
  in
  result_area_height view measured

let desired_height view width =
  let inner_width = popup_content_width width in
  let effective_rows_width =
    match side_layout_width view inner_width with
    | Some side_w ->
        max 0
          (width - (menu_surface_horizontal_inset / 2)
           - side_content_gap - side_w)
    | None -> width
  in
  let rows_h = rows_height view effective_rows_width in
  let tab_height = tab_bar_height view inner_width in
  let search_visible = search_field_visible view in
  let height = header_height view inner_width in
  let header_gap = if height = 0 then 0 else view.header_gap in
  let tab_gap =
    if tab_height > 0 && search_visible then 1 else 0
  in
  let height = height + tab_height + tab_gap in
  let height = height + rows_h + 2 + header_gap in
  let height =
    if view.picker_surface = "panel" then height + 1 else height
  in
  let height = if search_visible then height + 1 else height in
  let height =
    if side_layout_width view inner_width <> None then height
    else
      let side_h =
        (stacked_side_content view).desired_height inner_width
      in
      if side_h > 0 then height + 1 + side_h else height
  in
  let show_selected_description =
    view.description_layout = Below
  in
  height
  + List.length
      (footer_note_lines view (max 0 (width - 2))
         show_selected_description)
  + List.length (footer_hint_lines view (max 0 (width - 2)))

let render view width height =
  view.rendered_item_count <- 0;
  view.search_cursor <- None;
  if height = 0 || width = 0 then []
  else
    let inner_width = popup_content_width width in
    let side_w = side_layout_width view inner_width in
    let rows = build_rows view in
    let header = active_header view inner_width in
    let header_h = header_height view inner_width in
    let list_h = rows_height view width in
    if
      view.require_full_confirmation
      && (header_h > height || list_h > height)
    then [ "Resize to review" ]
    else
      let lines = ref [] in
      let push line = lines := !lines @ [ line ] in
      List.iter push header.render_lines;
      if view.tabs <> [] then
        push
          (String.concat "  "
             (List.mapi
                (fun idx tab ->
                  if Some idx = view.active_tab_idx then
                    "[" ^ tab.tab_label ^ "]"
                  else tab.tab_label)
                view.tabs));
      if search_field_visible view then
        if on_demand_search_active view then
          push ("Search \xe2\x80\xba " ^ view.search_query)
        else if view.search_query = "" then
          push
            (Option.value view.search_placeholder ~default:"")
        else push view.search_query;
      let visible_rows =
        List.filteri
          (fun idx _ ->
            idx >= view.state.scroll_top
            && idx < view.state.scroll_top + view.max_visible_rows)
          rows
      in
      if rows = [] then push "no matches"
      else
        List.iter
          (fun row ->
            push
              (row.row_prefix ^ row.row_name
               ^ (match row.row_description with
                  | Some description -> "  " ^ description
                  | None -> "")
               ^ (match row.row_disabled_reason with
                  | Some reason -> " (" ^ reason ^ ")"
                  | None -> "")))
          visible_rows;
      view.rendered_item_count <- List.length visible_rows;
      (match side_w with
       | Some _ ->
           List.iter push view.side_content.render_lines
       | None ->
           List.iter push (stacked_side_content view).render_lines);
      List.iter push
        (footer_note_lines view (max 0 (width - 2))
           (view.description_layout = Below));
      List.iter push
        (footer_hint_lines view (max 0 (width - 2)));
      List.filteri (fun idx _ -> idx < height) !lines
