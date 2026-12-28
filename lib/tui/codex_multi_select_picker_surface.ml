(* Multi-select picker surface: item/builder records, callback
   types, reorder, preview refresh, disconnected-input gate
   and fuzzy item matching.
   Upstream: bottom_pane/multi_select_picker.rs non-test
   residual body (21 declarations) at 52baeae.  Callbacks are
   plain functions over item lists; the app-event sender is an
   opaque token, fuzzy scoring is a host hook.
   ococ overlap: tui_dialog picker shape; semantics are codex. *)

let item_name_truncate_len = 21
let section_break_row = "  ───────────────────────"
let search_placeholder = "Type to search"

type sender = string (* AppEventSender token *)

type multi_select_item = {
  id : string;
  name : string;
  description : string option;
  enabled : bool;
  orderable : bool;
  section_break_after : bool;
  on_activate : (sender -> string -> unit) option;
}

let multi_select_item_default =
  { id = ""; name = ""; description = None; enabled = false;
    orderable = true; section_break_after = false; on_activate = None }

type change_callback = multi_select_item list -> sender -> unit
type confirm_callback = string list -> sender -> unit
type cancel_callback = sender -> unit
type action_callback = sender -> string -> unit
type preview_callback = multi_select_item list -> string option

type scroll_state = { selected_idx : int option; scroll_top : int }

type display_row = {
  row_name : string;
  row_description : string option;
  row_is_disabled : bool;
}

type built_rows = { rows : display_row list; state : scroll_state }

type direction = Direction_up | Direction_down

type picker = {
  items : multi_select_item list;
  state : scroll_state;
  complete : bool;
  search_query : string;
  filtered_indices : int list;
  ordering_enabled : bool;
  require_selection : bool;
  accepts_input_when_disconnected_flag : bool;
  preview_builder : preview_callback option;
  preview_line : string option;
  on_change : change_callback option;
  on_confirm : confirm_callback option;
  on_cancel : cancel_callback option;
}

let accepts_input_when_disconnected picker =
  picker.accepts_input_when_disconnected_flag

let update_preview_line picker =
  { picker with
    preview_line =
      Option.bind picker.preview_builder (fun builder ->
          builder picker.items) }

let trim s =
  let n = String.length s in
  let i = ref 0 and j = ref n in
  while !i < n && (s.[!i] = ' ' || s.[!i] = '\t') do incr i done;
  while !j > !i && (s.[!j - 1] = ' ' || s.[!j - 1] = '\t') do decr j done;
  String.sub s !i (!j - !i)

(* apply_filter shape needed by move: empty filter keeps all
   indices; selection preserved when still visible.  Fuzzy
   ranking itself is the host [match_item] hook. *)
let apply_filter picker ~match_item_fn =
  let previously_selected =
    Option.bind (picker : picker).state.selected_idx (fun visible_idx ->
        List.nth_opt picker.filtered_indices visible_idx)
  in
  let filter = trim picker.search_query in
  let filtered_indices =
    if filter = "" then List.init (List.length picker.items) (fun i -> i)
    else
      picker.items
      |> List.mapi (fun idx item -> (idx, item))
      |> List.filter_map (fun (idx, item) ->
             Option.map
               (fun (_, score) -> (idx, score))
               (match_item_fn filter item.name item.name))
      (* upstream: ascending score (lower is better),
         ties broken by item name *)
      |> List.sort (fun (ia, a) (ib, b) ->
             match compare a b with
             | 0 ->
                 compare
                   (List.nth picker.items ia).name
                   (List.nth picker.items ib).name
             | c -> c)
      |> List.map fst
  in
  let selected_idx =
    match previously_selected with
    | Some actual -> (
        let rec pos i = function
          | [] -> None
          | x :: _ when x = actual -> Some i
          | _ :: rest -> pos (i + 1) rest
        in
        match pos 0 filtered_indices with
        | Some _ as p -> p
        | None ->
            if filtered_indices = [] then None else Some 0)
    | None -> if filtered_indices = [] then None else Some 0
  in
  { picker with filtered_indices;
                state = { picker.state with selected_idx } }

let swap_items items a b =
  let arr = Array.of_list items in
  let tmp = arr.(a) in
  arr.(a) <- arr.(b);
  arr.(b) <- tmp;
  Array.to_list arr

let move_selected_item picker direction ~sender ~match_item_fn =
  if picker.search_query <> "" then picker
  else
    match picker.state.selected_idx with
    | None -> picker
    | Some visible_idx -> (
        match List.nth_opt picker.filtered_indices visible_idx with
        | None -> picker
        | Some actual_idx ->
            let len = List.length picker.items in
            if len = 0 then picker
            else
              match List.nth_opt picker.items actual_idx with
              | Some item when item.orderable -> (
                  let new_idx =
                    match direction with
                    | Direction_up when actual_idx > 0 ->
                        Some (actual_idx - 1)
                    | Direction_down when actual_idx + 1 < len ->
                        Some (actual_idx + 1)
                    | _ -> None
                  in
                  match new_idx with
                  | None -> picker
                  | Some new_idx -> (
                      match List.nth_opt picker.items new_idx with
                      | Some target when target.orderable ->
                          let picker =
                            { picker with
                              items =
                                swap_items picker.items actual_idx new_idx }
                          in
                          let picker = update_preview_line picker in
                          (match picker.on_change with
                           | Some on_change ->
                               on_change picker.items sender
                           | None -> ());
                          let picker =
                            apply_filter picker ~match_item_fn
                          in
                          let rec pos i = function
                            | [] -> None
                            | x :: _ when x = new_idx -> Some i
                            | _ :: rest -> pos (i + 1) rest
                          in
                          (match pos 0 picker.filtered_indices with
                           | Some new_visible_idx ->
                               { picker with
                                 state =
                                   { picker.state with
                                     selected_idx = Some new_visible_idx } }
                           | None -> picker)
                      | _ -> picker))
              | _ -> picker)

type builder = {
  title : string;
  subtitle : string option;
  instructions : string list;
  builder_items : multi_select_item list;
  builder_ordering_enabled : bool;
  builder_require_selection : bool;
  builder_accepts_input_when_disconnected : bool;
  builder_preview_builder : preview_callback option;
  builder_on_change : change_callback option;
  builder_on_confirm : confirm_callback option;
  builder_on_cancel : cancel_callback option;
}

let builder_new title subtitle =
  { title; subtitle; instructions = []; builder_items = [];
    builder_ordering_enabled = false; builder_require_selection = false;
    builder_accepts_input_when_disconnected = false;
    builder_preview_builder = None; builder_on_change = None;
    builder_on_confirm = None; builder_on_cancel = None }

let enable_ordering builder =
  { builder with builder_ordering_enabled = true }

let on_preview_content builder callback =
  { builder with builder_preview_builder = Some callback }

let on_preview builder callback =
  on_preview_content builder (fun items ->
      Option.map (fun line -> line) (callback items))

let on_change builder callback =
  { builder with builder_on_change = Some callback }

let require_selection builder =
  { builder with builder_require_selection = true }

let on_confirm builder callback =
  { builder with builder_on_confirm = Some callback }

let on_cancel builder callback =
  { builder with builder_on_cancel = Some callback }

(* Display name first (highlight indices), then canonical name
   when different (no highlights). *)
let match_item ~fuzzy_match filter display_name name =
  match fuzzy_match display_name filter with
  | Some (indices, score) -> Some (Some indices, score)
  | None ->
      if display_name <> name then
        match fuzzy_match name filter with
        | Some (_, score) -> Some (None, score)
        | None -> None
      else None

(* build_rows: selected prefix, [x]/[ ] marker (or no
   marker for on_activate rows), name truncated to
   item_name_truncate_len graphemes, section-break row
   after flagged items except after the last visible
   one; built state maps visible indices to row indices
   (section rows shift later selections). *)
let build_rows picker =
  let rows = ref [] in
  let visible_to_row = ref [] in
  let total = List.length picker.filtered_indices in
  List.iteri
    (fun visible_idx actual_idx ->
      match List.nth_opt picker.items actual_idx with
      | None -> ()
      | Some item ->
          visible_to_row := !visible_to_row @ [ List.length !rows ];
          let prefix =
            if picker.state.selected_idx = Some visible_idx
            then "›"
            else " "
          in
          let row_name =
            if item.on_activate <> None then
              prefix ^ " " ^ item.name
            else
              let marker = if item.enabled then "x" else " " in
              prefix ^ " [" ^ marker ^ "] "
              ^ Codex_precision_table_text.truncate_text
                  item.name item_name_truncate_len
          in
          rows :=
            !rows
            @ [ { row_name;
                  row_description = item.description;
                  row_is_disabled = false } ];
          if item.section_break_after && visible_idx + 1 < total
          then
            rows :=
              !rows
              @ [ { row_name = section_break_row;
                    row_description = None;
                    row_is_disabled = true } ])
    picker.filtered_indices;
  let selected_idx =
    Option.bind (picker : picker).state.selected_idx (fun visible_idx ->
        List.nth_opt !visible_to_row visible_idx)
  in
  let scroll_top =
    Option.value
      (List.nth_opt !visible_to_row picker.state.scroll_top)
      ~default:0
  in
  { rows = !rows; state = { selected_idx; scroll_top } }
