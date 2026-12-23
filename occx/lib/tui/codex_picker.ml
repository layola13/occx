(* List-selection picker (the shared picker surface).
   Upstream: codex-rs/tui/src/bottom_pane/
   list_selection_view.rs (SelectionItem, SelectionViewParams,
   SearchMode, SideContentWidth, SELECTION_TOGGLE_* prefixes),
   popup_consts.rs (MAX_POPUP_ROWS=8, standard_popup_hint_line
   "Press enter to confirm or esc to go back" via key_hint
   labels), selection_popup_common.rs, picker_rows.rs,
   picker_style.rs, multi_select_picker.rs, scroll_state.rs.
   Model/permissions/theme/resume pickers are params over
   this view upstream; same here.
   ococ reuse: lib/tui_dialog.ml (4,380 lines) is the
   opencode select mechanism — wiring target for painting;
   new here because codex item/search/toggle semantics and
   hint wording differ (opencode surface, lion criterion). *)

let max_popup_rows = 8
let selection_toggle_unavailable_prefix = "[-] "
let selection_toggle_blocked_prefix = "[!] "

type toggle_state = Toggle_on | Toggle_off | Toggle_unavailable | Toggle_blocked

type item = {
  name : string;
  description : string option;
  search_value : string; (* defaults to name upstream *)
  disabled : bool;
  toggle : toggle_state option;
  is_current : bool; (* marked with ●/current upstream *)
}

let item ?description ?search_value ?(disabled = false) ?toggle
    ?(is_current = false) name =
  { name; description;
    search_value = Option.value search_value ~default:name;
    disabled; toggle; is_current }

type search_mode = Search_enabled | Search_disabled

type t = {
  title : string option;
  subtitle : string option;
  items : item list;
  selected : int; (* index into filtered *)
  query : string;
  search_mode : search_mode;
  max_rows : int;
}

let create ?title ?subtitle ?(search_mode = Search_enabled)
    ?(max_rows = max_popup_rows) items =
  { title; subtitle; items; selected = 0; query = ""; search_mode; max_rows }

(* Fuzzy subsequence score: exact prefix > word-boundary >
   subsequence; None = no match. Case-insensitive. This is
   the command/file popup ranking shape (command_popup.rs);
   upstream scoring weights are in fuzzy-matcher (STUB exact
   weights — bottom_pane/command_popup.rs). *)
let fuzzy_score query candidate =
  let q = String.lowercase_ascii query in
  let c = String.lowercase_ascii candidate in
  if q = "" then Some 0
  else
    let n = String.length c and m = String.length q in
    let rec go qi ci score last_matched =
      if qi = m then Some score
      else if ci >= n then None
      else if q.[qi] = c.[ci] then
        let bonus =
          if ci = 0 then 10
          else if last_matched then 5
          else if c.[ci - 1] = '-' || c.[ci - 1] = '_' || c.[ci - 1] = ' '
                  || c.[ci - 1] = '/'
          then 8
          else 1
        in
        go (qi + 1) (ci + 1) (score + bonus) true
      else go qi (ci + 1) (score - 1) false
    in
    go 0 0 0 false

let filtered t =
  if t.query = "" then List.mapi (fun i it -> (i, it)) t.items
  else
    List.mapi (fun i it -> (i, it)) t.items
    |> List.filter_map (fun (i, it) ->
           match fuzzy_score t.query it.search_value with
           | Some s -> Some (s, i, it)
           | None -> None)
    |> List.sort (fun (s1, i1, _) (s2, i2, _) ->
           if s1 <> s2 then compare s2 s1 else compare i1 i2)
    |> List.map (fun (_, i, it) -> (i, it))

let clamp_selected t =
  let n = List.length (filtered t) in
  { t with selected = if n = 0 then 0 else max 0 (min t.selected (n - 1)) }

let set_query t query = clamp_selected { t with query; selected = 0 }

let move_down t =
  let n = List.length (filtered t) in
  if n = 0 then t else { t with selected = min (t.selected + 1) (n - 1) }

let move_up t = { t with selected = max 0 (t.selected - 1) }

(* List keymap page/home/end *)
let page_down t =
  let n = List.length (filtered t) in
  if n = 0 then t
  else { t with selected = min (t.selected + t.max_rows) (n - 1) }

let page_up t = { t with selected = max 0 (t.selected - t.max_rows) }
let jump_first t = { t with selected = 0 }

let jump_last t =
  let n = List.length (filtered t) in
  { t with selected = max 0 (n - 1) }

let selected_item t =
  match List.nth_opt (filtered t) t.selected with
  | Some (_, it) -> Some it
  | None -> None

let selected_actual_idx t =
  match List.nth_opt (filtered t) t.selected with
  | Some (i, _) -> Some i
  | None -> None

(* Visible window of max_rows keeping selection in view
   (scroll_state.rs). *)
let visible_window t =
  let items = filtered t in
  let n = List.length items in
  if n <= t.max_rows then items
  else
    let start =
      max 0 (min (t.selected - t.max_rows / 2) (n - t.max_rows))
    in
    items |> List.filteri (fun i _ -> i >= start && i < start + t.max_rows)

let toggle_prefix = function
  | Some Toggle_on -> "[x] "
  | Some Toggle_off -> "[ ] "
  | Some Toggle_unavailable -> selection_toggle_unavailable_prefix
  | Some Toggle_blocked -> selection_toggle_blocked_prefix
  | None -> ""

(* Plain render: title, subtitle, rows "› name  description",
   hint line. Selected row marker upstream is "› ". *)
let render_lines t =
  let header =
    (match t.title with Some s -> [ s ] | None -> [])
    @ (match t.subtitle with Some s -> [ s ] | None -> [])
  in
  let rows =
    visible_window t
    |> List.mapi (fun vi (_, it) ->
           let abs_idx =
             let all = filtered t in
             let start =
               if List.length all <= t.max_rows then 0
               else
                 max 0
                   (min (t.selected - t.max_rows / 2)
                      (List.length all - t.max_rows))
             in
             start + vi
           in
           let marker = if abs_idx = t.selected then "\xe2\x80\xba " else "  " in
           let current = if it.is_current then " (current)" else "" in
           let desc =
             match it.description with
             | Some d -> "  " ^ d
             | None -> ""
           in
           marker ^ toggle_prefix it.toggle ^ it.name ^ current ^ desc)
  in
  header @ rows

(* popup_consts.rs hint lines, key_hint labels on Linux:
   enter/esc plain; picker hint "enter select · esc back"
   shape (picker_hint_line_for_keymap). *)
let standard_popup_hint_line = "Press enter to confirm or esc to go back"
let picker_hint_line = "enter select \xc2\xb7 esc back"

(* Key handling over list keymap actions. *)
type outcome = Accepted of item | Cancelled | Moved of t | Ignored of t

let handle_key t (ev : Codex_key.event) =
  let open Codex_key in
  if action_pressed "list" "move_down" ev then Moved (move_down t)
  else if action_pressed "list" "move_up" ev then Moved (move_up t)
  else if action_pressed "list" "page_down" ev then Moved (page_down t)
  else if action_pressed "list" "page_up" ev then Moved (page_up t)
  else if action_pressed "list" "jump_top" ev then Moved (jump_first t)
  else if action_pressed "list" "jump_bottom" ev then Moved (jump_last t)
  else if action_pressed "list" "accept" ev then
    match selected_item t with
    | Some it when not it.disabled -> Accepted it
    | _ -> Ignored t
  else if action_pressed "list" "cancel" ev then Cancelled
  else Ignored t
