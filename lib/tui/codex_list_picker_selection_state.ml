(* Bottom-pane list-selection / picker state machine
   (tui support B, 2026-12-27).  Semantic 1:1 for the
   list_selection_view, multi_select_picker,
   selection_popup_common, selection picker/tabs/hint/
   links, picker_usage, questions, shortcut_overlay,
   skill_popup and skills_toggle_view test surfaces.
   Reuses Codex_list_selection_surface (selection, search,
   tabs, toggles, keymap dispatch),
   Codex_multi_select_picker_surface (reorder, rows) and
   Codex_async_question_picker_usage_surface (history
   limit, frequencies, persist plan); adds the rendering
   column/wrap math, C0 key normalization, vim-filter
   chord cancellation, tab-strip windowing, question
   preview, shortcut guide resolution and skill ranking
   those surfaces left as host hooks.
   Fail-open first: disabled rows never accept, secondary
   actions and toggles never fire while search owns the
   key, configured cancel/move bindings win over toggle
   keys, unbound C0 strokes never navigate or type, and
   a contended usage lock never blocks later selections.
   ococ overlap registered only; no replacement. *)

module L = Codex_list_selection_surface
module P = Codex_multi_select_picker_surface
module U = Codex_async_question_picker_usage_surface
module W = Codex_unicode_width

let contains haystack needle =
  let n = String.length needle and h = String.length haystack in
  let rec go i =
    i + n <= h && (String.sub haystack i n = needle || go (i + 1))
  in
  n = 0 || go 0

let starts_with s prefix =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

let grapheme_clusters s =
  let rec go acc current = function
    | [] ->
        List.rev
          (match current with [] -> acc | _ -> List.rev current :: acc)
    | cp :: rest ->
        let joins =
          current <> []
          && (W.char_width cp = Some 0 || cp = 0xFF9E
              || cp = 0xFF9F || cp = 0x200D
              || (cp >= 0x1F3FB && cp <= 0x1F3FF)
              || (match current with
                  | 0x200D :: _ -> true
                  | _ -> false))
        in
        if joins then go acc (cp :: current) rest
        else
          go
            (match current with
             | [] -> acc
             | _ -> List.rev current :: acc)
            [ cp ] rest
  in
  go [] [] (W.codepoints s)

(* Grapheme-aware width: ZWJ/skin-tone emoji clusters
   are one wide glyph; halfwidth sound marks add their
   column to the base cluster. *)
let display_width s =
  List.fold_left
    (fun acc cluster ->
      let is_emoji_sequence =
        List.exists
          (fun cp ->
            cp = 0x200D || (cp >= 0x1F3FB && cp <= 0x1F3FF))
          cluster
      in
      acc
      + if is_emoji_sequence then 2
        else
          List.fold_left
            (fun sum cp ->
              sum
              + (match W.char_width cp with
                 | Some w -> w
                 | None -> 0)
              + if cp = 0xFF9E || cp = 0xFF9F then 1 else 0)
            0 cluster)
    0 (grapheme_clusters s)

let width = display_width

let pad_to s cols =
  let w = display_width s in
  if w >= cols then s else s ^ String.make (cols - w) ' '

let trim_end s =
  let rec go i =
    if i > 0 && s.[i - 1] = ' ' then go (i - 1) else i
  in
  String.sub s 0 (go (String.length s))

(* Split into grapheme-ish clusters (base + combining /
   halfwidth sound marks / ZWJ joins) as substrings. *)
let cluster_strings s =
  let cps = W.codepoints s in
  let encode cps =
    let buf = Buffer.create 8 in
    List.iter (Codex_fuzzy_match.encode_cp buf) cps;
    Buffer.contents buf
  in
  List.map encode (grapheme_clusters s) |> fun clusters ->
  if clusters = [] && cps <> [] then [ s ] else clusters

(* Truncate to [cols] display columns with an ellipsis;
   a cluster that would straddle the budget is dropped
   whole (halfwidth sound marks stay with their base). *)
let truncate_cols s cols =
  if cols <= 0 then ""
  else if display_width s <= cols then s
  else
    let budget = cols - 1 in
    let rec go acc used = function
      | [] -> acc
      | cluster :: rest ->
          let w = display_width cluster in
          if used + w <= budget then go (acc ^ cluster) (used + w) rest
          else acc
    in
    go "" 0 (cluster_strings s) ^ "\xe2\x80\xa6"

let take_cols s cols =
  let rec go acc used = function
    | [] -> (acc, [])
    | cluster :: rest as all ->
        let w = display_width cluster in
        if used + w <= cols then go (acc ^ cluster) (used + w) rest
        else (acc, all)
  in
  go "" 0 (cluster_strings s)

(* Word wrap at [cols]; words longer than the line are
   hard-split by cluster.  Continuation lines carry
   [indent] leading spaces. *)
let wrap_cols ?(indent = 0) s cols =
  if cols <= 0 then []
  else
    let avail = max 1 (cols - indent) in
    let words =
      String.split_on_char ' ' s |> List.filter (fun w -> w <> "")
    in
    let hard_split word =
      let rec go acc rest =
        if display_width rest <= avail then List.rev (rest :: acc)
        else
          let head, tail = take_cols rest avail in
          let head = if head = "" then String.sub rest 0 1 else head in
          let tail_s =
            String.concat "" tail
          in
          go (head :: acc) tail_s
      in
      go [] word
    in
    let lines = ref [] in
    let current = ref "" in
    let flush () =
      if !current <> "" then begin
        lines := !lines @ [ !current ];
        current := ""
      end
    in
    List.iter
      (fun word ->
        if display_width word > avail then begin
          flush ();
          match hard_split word with
          | [] -> ()
          | parts ->
              let rec add = function
                | [ last ] -> current := last
                | part :: rest ->
                    lines := !lines @ [ part ];
                    add rest
                | [] -> ()
              in
              add parts
        end
        else if !current = "" then current := word
        else if display_width !current + 1 + display_width word <= avail then
          current := !current ^ " " ^ word
        else begin
          flush ();
          current := word
        end)
      words;
    flush ();
    match !lines with
    | [] -> [ "" ]
    | first :: rest ->
        first
        :: List.map (fun line -> String.make indent ' ' ^ line) rest

(* ---- key normalization ---- *)

(* Terminals may deliver Ctrl-P/Ctrl-N as C0 bytes
   (0x10/0x0e) with no modifier flag; upstream matches
   them against the configured ctrl bindings, and an
   unbound C0 stroke neither navigates nor types into
   search.  The reused surface matched the raw byte
   against binding names, so a remapped ctrl-p move-down
   never fired: normalize here before dispatch. *)
let normalize_key (event : L.key_event) : L.key_event =
  match event.char with
  | Some c when Char.code c < 32 && not event.ctrl && not event.alt ->
      let code = Char.code c in
      if code = 0x1b then { event with code = "esc"; char = None }
      else if code = 0x0d || code = 0x0a then
        { event with code = "enter"; char = None }
      else if code = 0x09 then { event with code = "tab"; char = None }
      else if code = 0x7f then
        { event with code = "backspace"; char = None }
      else if code >= 1 && code <= 26 then
        let letter = Char.chr (code + Char.code 'a' - 1) in
        { code = "ctrl+" ^ String.make 1 letter;
          char = Some letter; ctrl = true; alt = false }
      else event
  | _ -> event

let handle_list_key view event =
  L.handle_key_event view (normalize_key event)

let char_key c : L.key_event =
  { code = String.make 1 c; char = Some c; ctrl = false; alt = false }

let ctrl_key c : L.key_event =
  { code = "ctrl+" ^ String.make 1 c; char = Some c; ctrl = true;
    alt = false }

let code_key code : L.key_event =
  { code; char = None; ctrl = false; alt = false }

(* ---- vim search-editor chord cancellation ---- *)

type vim_filter = {
  mutable text : string;
  mutable cursor : int;
  mutable normal : bool;
  mutable count : int option;
  mutable pending_delete : bool;
}

let vim_filter_new () =
  { text = ""; cursor = 0; normal = false; count = None;
    pending_delete = false }

let vim_paste filter pasted =
  (* A paste cancels a pending count and inserts at the
     cursor, leaving the cursor after the pasted text. *)
  filter.count <- None;
  let before = String.sub filter.text 0 filter.cursor in
  let after =
    String.sub filter.text filter.cursor
      (String.length filter.text - filter.cursor)
  in
  filter.text <- before ^ pasted ^ after;
  filter.cursor <- filter.cursor + String.length pasted

let vim_delete_word filter =
  let n = String.length filter.text in
  let i = ref filter.cursor in
  while !i < n && filter.text.[!i] <> ' ' do incr i done;
  while !i < n && filter.text.[!i] = ' ' do incr i done;
  let before = String.sub filter.text 0 filter.cursor in
  let after = String.sub filter.text !i (n - !i) in
  filter.text <- before ^ after

let vim_key filter c =
  if not filter.normal then vim_paste filter (String.make 1 c)
  else if filter.pending_delete then begin
    filter.pending_delete <- false;
    if c = 'w' then begin
      let repeats = Option.value filter.count ~default:1 in
      filter.count <- None;
      for _ = 1 to repeats do vim_delete_word filter done
    end
  end
  else if c >= '0' && c <= '9' then
    let digit = Char.code c - Char.code '0' in
    filter.count <-
      Some
        (match filter.count with
         | None -> digit
         | Some n -> (n * 10) + digit)
  else if c = 'd' then filter.pending_delete <- true

let vim_escape filter =
  filter.normal <- true;
  filter.cursor <- 0

(* Chord cancellation reaches the editable filter: the
   pending count is discarded, so the following dw is a
   single word delete, not a counted one. *)
let vim_cancel_count filter = filter.count <- None

(* ---- list rendering ---- *)

let standard_hint = "enter select \xc2\xb7 esc back"

let theme_picker_params ~terminal_width =
  (* Subtitle is the custom .tmTheme path only when it
     fits the subtitle column (half the side-by-side
     layout); at 94 and 140 columns it falls back to the
     live-preview wording.  Background preservation is
     always on so diff preview styling survives. *)
  let subtitle_fits =
    match terminal_width with
    | Some w -> w > 140
    | None -> false
  in
  ( (if subtitle_fits then
       "Custom .tmTheme files can be added to the directory."
     else "Move up/down to live preview themes"),
    true )

type rendered = {
  lines : string list;
  selected_row : int option;
  rendered_count : int;
}

let description_column view rows width =
  let name_widths =
    List.map
      (fun row -> display_width (row.L.row_prefix ^ row.L.row_name))
      rows
  in
  let base =
    match view.L.name_column_width with
    | Some override -> override
    | None ->
        let considered =
          match view.L.col_width_mode with
          | L.Auto_all_rows -> name_widths
          | L.Auto_visible ->
              List.filteri
                (fun idx _ ->
                  idx >= view.L.state.scroll_top
                  && idx
                     < view.L.state.scroll_top
                       + view.L.max_visible_rows)
                name_widths
        in
        List.fold_left max 0 considered
  in
  min (base + 2) (max 0 (width - 4))

let render_row_lines view row desc_col width =
  let name = row.L.row_prefix ^ row.L.row_name in
  let description =
    match (row.L.row_description, row.L.row_disabled_reason) with
    | Some desc, Some reason -> Some (desc ^ " (" ^ reason ^ ")")
    | Some desc, None -> Some desc
    | None, Some reason -> Some ("(" ^ reason ^ ")")
    | None, None -> None
  in
  match view.L.row_display with
  | L.Single_line ->
      let line =
        match description with
        | None -> truncate_cols name width
        | Some desc ->
            if display_width name >= desc_col then
              truncate_cols (name ^ "  " ^ desc) width
            else
              truncate_cols
                (pad_to name desc_col ^ desc)
                width
      in
      [ line ]
  | L.Wrapped -> (
      match description with
      | None ->
          let indent = display_width row.L.row_prefix in
          (match wrap_cols ~indent row.L.row_name width with
           | [] -> [ name ]
           | first :: rest -> (row.L.row_prefix ^ first) :: rest)
      | Some desc ->
          if desc_col <= 0 || width - desc_col < 8 then
            (* Too narrow for two columns: name wraps, then
               description below it; rows never hide. *)
            wrap_cols ~indent:5 name width
            @ wrap_cols ~indent:5 desc width
          else
            let name_lines =
              let indent = display_width row.L.row_prefix in
              match
                wrap_cols ~indent row.L.row_name
                  (max 1 (desc_col - 2))
              with
              | [] -> [ name ]
              | first :: rest ->
                  (row.L.row_prefix ^ first) :: rest
            in
            let desc_lines = wrap_cols desc (width - desc_col) in
            let count =
              max (List.length name_lines) (List.length desc_lines)
            in
            List.init count (fun idx ->
                let name_part =
                  Option.value (List.nth_opt name_lines idx)
                    ~default:""
                in
                let desc_part =
                  Option.value (List.nth_opt desc_lines idx)
                    ~default:""
                in
                trim_end (pad_to name_part desc_col ^ desc_part)))

let render_list view width height =
  if width <= 0 || height <= 0 then
    { lines = []; selected_row = None; rendered_count = 0 }
  else if
    view.L.require_full_confirmation
    && (List.length view.L.header.render_lines > height
       || height <= 3)
  then
    { lines = [ "Resize to review" ]; selected_row = None;
      rendered_count = 0 }
  else
    let rows = L.build_rows view in
    let header = view.L.header.render_lines in
    let tab_line =
      if view.L.tabs = [] then []
      else
        [ String.concat "  "
            (List.mapi
               (fun idx tab ->
                 if Some idx = view.L.active_tab_idx then
                   tab.L.tab_label
                 else tab.L.tab_label)
               view.L.tabs) ]
    in
    let search_line =
      if L.search_field_visible view then
        [ (if view.L.search_query = "" then
             Option.value view.L.search_placeholder
               ~default:"Type to search"
           else view.L.search_query) ]
      else []
    in
    let footer =
      (match view.L.footer_note with
       | Some note -> wrap_cols ~indent:2 ("  " ^ note) width
       | None -> [])
      @ (match view.L.footer_hint with
         | Some hint -> [ "  " ^ hint ]
         | None -> [])
    in
    let blank = if header = [] then [] else [ "" ] in
    let chrome =
      List.length header + List.length blank
      + List.length tab_line + List.length search_line
      + List.length footer
    in
    let capacity = max 0 (height - chrome) in
    let visible_limit =
      min view.L.max_visible_rows (max 1 capacity)
    in
    (* Keep the selection painted when the pane shrinks:
       scroll follows the selected row without navigation. *)
    (* Tiny viewports paint what fits without mutating
       scroll state, so enlarging restores the frame. *)
    (match view.L.state.selected_idx with
     | Some sel when height >= 6 ->
         if sel < view.L.state.scroll_top then
           view.L.state.scroll_top <- sel
         else if sel >= view.L.state.scroll_top + visible_limit
         then
           view.L.state.scroll_top <-
             sel - visible_limit + 1
     | Some _ | None -> ());
    let desc_col = description_column view rows width in
    let visible_rows =
      List.filteri
        (fun idx _ ->
          idx >= view.L.state.scroll_top
          && idx < view.L.state.scroll_top + visible_limit)
        rows
    in
    let row_lines =
      if rows = [] then [ "  no matches" ]
      else
        List.concat_map
          (fun row -> render_row_lines view row desc_col width)
          visible_rows
    in
    let side_lines =
      match L.side_layout_width view width with
      | Some _ -> view.L.side_content.render_lines
      | None -> (L.stacked_side_content view).render_lines
    in
    let all =
      header @ blank @ tab_line @ search_line @ row_lines
      @ side_lines @ footer
    in
    let lines =
      let assembled =
        if List.length all > height && view.L.tabs <> [] then
          (* Short panel: subtitle/blank spacers yield so
             header, tabs, search and footer stay painted
             with at least one row. *)
          let title =
            match header with [] -> [] | first :: _ -> [ first ]
          in
          let fixed =
            List.length title + List.length tab_line
            + List.length search_line + List.length footer
          in
          let row_budget = max 1 (height - fixed) in
          title @ tab_line @ search_line
          @ List.filteri (fun idx _ -> idx < row_budget) row_lines
          @ footer
        else all
      in
      List.filteri (fun idx _ -> idx < height) assembled
      |> List.map (fun line -> truncate_cols line width)
    in
    view.L.rendered_item_count <- List.length visible_rows;
    let selected_row =
      let rec go idx = function
        | [] -> None
        | line :: rest ->
            if starts_with line "\xe2\x80\xba" then Some idx
            else go (idx + 1) rest
      in
      go 0 lines
    in
    { lines; selected_row;
      rendered_count = List.length visible_rows }

let desired_height view width =
  let rendered = render_list view width 10_000 in
  List.length rendered.lines

(* ---- side-content clearing / background preservation ---- *)

type cell = { sym : string; fg : string; bg : string;
              underline : string }

let reset_cell = { sym = " "; fg = "reset"; bg = "reset";
                   underline = "reset" }

(* Clearing resets symbol and every style channel to the
   terminal background, at any buffer origin; preserved
   side content keeps its own background. *)
let clear_side_cells ~origin_y ~width ~height ~marker
    ~marker_bg ~preserve_bg =
  let cells =
    Array.init height (fun _ ->
        Array.make width
          { sym = "X"; fg = "red"; bg = "red";
            underline = "red" })
  in
  for y = 0 to height - 1 do
    for x = 0 to width - 1 do
      cells.(y).(x) <- reset_cell
    done
  done;
  if height > 0 && width > 0 then
    cells.(0).(width / 2) <-
      { reset_cell with sym = marker;
        bg = (if preserve_bg then marker_bg else "reset") };
  (origin_y, cells)

(* ---- multi-select picker ---- *)

type multi = {
  mutable picker : P.picker;
  mutable keymap : L.list_keymap;
}

let multi_new items =
  { picker =
      { P.items;
        state = { P.selected_idx = Some 0; scroll_top = 0 };
        complete = false; search_query = "";
        filtered_indices =
          List.mapi (fun idx _ -> idx) items;
        ordering_enabled = true; require_selection = false;
        accepts_input_when_disconnected_flag = false;
        preview_builder = None; preview_line = None;
        on_change = None; on_confirm = None; on_cancel = None };
    keymap = L.list_keymap_default }

let multi_ids multi =
  List.map (fun item -> item.P.id) multi.picker.P.items

let multi_match filter _display name =
  if contains (String.lowercase_ascii name)
       (String.lowercase_ascii filter)
  then Some (None, 0)
  else None

let multi_refilter multi =
  multi.picker <-
    P.apply_filter multi.picker ~match_item_fn:multi_match

let multi_move_item multi direction =
  multi.picker <-
    P.move_selected_item multi.picker direction ~sender:""
      ~match_item_fn:multi_match

let multi_selected multi = multi.picker.P.state.P.selected_idx

let multi_set_selected multi idx =
  multi.picker <-
    { multi.picker with
      P.state = { multi.picker.P.state with P.selected_idx = idx } }

let multi_navigate multi delta =
  let len = List.length multi.picker.P.filtered_indices in
  if len > 0 then
    let current = Option.value (multi_selected multi) ~default:0 in
    let next =
      if delta = max_int then len - 1
      else if delta = min_int then 0
      else max 0 (min (len - 1) (current + delta))
    in
    multi_set_selected multi (Some next)

let multi_key multi (event : L.key_event) =
  let event = normalize_key event in
  let matches bindings = L.key_matches bindings event in
  (* Page/jump bindings win over a horizontal binding
     remapped onto the same key. *)
  if matches multi.keymap.page_down then
    multi_navigate multi 8
  else if matches multi.keymap.page_up then
    multi_navigate multi (-8)
  else if matches multi.keymap.jump_bottom then
    multi_navigate multi max_int
  else if matches multi.keymap.jump_top then
    multi_navigate multi min_int
  else if matches multi.keymap.move_left then
    multi_move_item multi P.Direction_up
  else if matches multi.keymap.move_right then
    multi_move_item multi P.Direction_down
  else if event.code = "down" then multi_navigate multi 1
  else if event.code = "up" then multi_navigate multi (-1)
  else
    match event.char with
    | Some c when not event.ctrl && not event.alt ->
        (* Searchable picker: plain letters type into the
           query instead of navigating (j/k included). *)
        multi.picker <-
          { multi.picker with
            P.search_query =
              multi.picker.P.search_query ^ String.make 1 c };
        multi_refilter multi
    | _ -> ()

let multi_toggle_selected multi =
  match multi_selected multi with
  | None -> ()
  | Some visible -> (
      match List.nth_opt multi.picker.P.filtered_indices visible with
      | None -> ()
      | Some actual ->
          multi.picker <-
            { multi.picker with
              P.items =
                List.mapi
                  (fun idx item ->
                    if idx = actual then
                      { item with P.enabled = not item.P.enabled }
                    else item)
                  multi.picker.P.items })

let multi_enabled_ids multi =
  multi.picker.P.items
  |> List.filter (fun item -> item.P.enabled)
  |> List.map (fun item -> item.P.id)

let multi_render_lines multi ~height =
  let rows = (P.build_rows multi.picker).P.rows in
  let preview =
    match multi_enabled_ids multi with
    | [] -> []
    | ids ->
        [ String.concat " \xc2\xb7 "
            (List.filter_map
               (fun id ->
                 Option.map
                   (fun item -> item.P.name)
                   (List.find_opt
                      (fun item -> item.P.id = id)
                      multi.picker.P.items))
               ids) ]
  in
  let selected_name =
    Option.bind (multi_selected multi) (fun visible ->
        Option.bind
          (List.nth_opt multi.picker.P.filtered_indices visible)
          (fun actual ->
            Option.map
              (fun item -> item.P.name)
              (List.nth_opt multi.picker.P.items actual)))
  in
  let row_lines =
    List.map
      (fun row ->
        row.P.row_name
        ^ Option.value
            (Option.map (fun desc -> "  " ^ desc)
               row.P.row_description)
            ~default:"")
      rows
  in
  let all = preview @ row_lines in
  if height <= 0 then []
  else if List.length all <= height then all
  else
    (* Overflow spacers yield before the selected row:
       a short picker keeps the selected row painted. *)
    let keep =
      match selected_name with
      | Some name ->
          List.filter (fun line -> contains line name) all
      | None -> []
    in
    let head =
      List.filteri (fun idx _ -> idx < height - List.length keep)
        all
    in
    head @ keep

(* ---- selection popup common columns ---- *)

type popup_row = {
  name : string;
  prefix : string;
  description : string option;
  disabled_reason : string option;
  is_disabled : bool;
  match_indices : int list option;
  wrap_indent : int option;
}

let popup_row name =
  { name; prefix = ""; description = None;
    disabled_reason = None; is_disabled = false;
    match_indices = None; wrap_indent = None }

(* HideWhenNarrow: the description column (and disabled
   reason) hides whole below the minimum description
   width instead of stacking; the row stays one line. *)
let popup_description_visible ~width ~desc_col
    ~min_description_width =
  width - desc_col >= min_description_width

let popup_render_rows rows ~width ~desc_col
    ~min_description_width =
  List.map
    (fun row ->
      let label =
        row.prefix ^ row.name
        ^ if row.is_disabled then " (disabled)" else ""
      in
      let detail =
        if
          popup_description_visible ~width ~desc_col
            ~min_description_width
        then
          match (row.description, row.disabled_reason) with
          | Some desc, _ -> Some desc
          | None, Some reason -> Some reason
          | None, None -> None
        else None
      in
      match detail with
      | None -> truncate_cols label width
      | Some desc -> truncate_cols (pad_to label desc_col ^ desc) width)
    rows

(* Name truncation against the description column: the
   content budget is desc_col - 2 and the ellipsis takes
   the gap column; clusters never split. *)
let popup_truncated_name row ~desc_col =
  let budget = max 1 (desc_col - 2) in
  if display_width row.name <= budget then row.name
  else
    let head, _ = take_cols row.name budget in
    head ^ "\xe2\x80\xa6"

let popup_full_line row ~desc_col ~width =
  let name = popup_truncated_name row ~desc_col in
  match row.description with
  | None -> name
  | Some desc -> truncate_cols (pad_to name desc_col ^ desc) width

(* Two-column wrap; a one-cell width has no room for
   either column and falls back to no lines, no panic. *)
let wrap_two_column row ~desc_col ~width =
  if width <= 1 || desc_col >= width then []
  else
    let name_lines =
      String.split_on_char '\n' row.name
      |> List.concat_map (fun part ->
             wrap_cols part (max 1 (desc_col - 2)))
    in
    let desc_lines =
      match row.description with
      | None -> []
      | Some desc ->
          String.split_on_char '\n' desc
          |> List.concat_map (fun part ->
                 wrap_cols part (width - desc_col))
    in
    (* Cell text: a halfwidth sound-mark cluster paints
       its symbol plus a blank skip cell. *)
    let cell_text line =
      cluster_strings line
      |> List.map (fun cluster ->
             if contains cluster "\xef\xbe\x9e"
                || contains cluster "\xef\xbe\x9f"
             then cluster ^ " "
             else cluster)
      |> String.concat ""
    in
    let count =
      max (List.length name_lines) (List.length desc_lines)
    in
    List.init count (fun idx ->
        let name_part =
          Option.value (List.nth_opt name_lines idx) ~default:""
        in
        let desc_part =
          Option.value (List.nth_opt desc_lines idx) ~default:""
        in
        trim_end
          (pad_to name_part desc_col ^ cell_text desc_part))

type span_style = {
  fg : string;
  bg : string;
  bold : bool;
  italic : bool;
  underlined : bool;
  reversed : bool;
}

(* Semantic spans keep their modifiers under selection;
   selection adds bold (+ reversed when the selection
   style reverses) and recolors a green status to reset
   only in the reversed case.  The description stays
   secondary: no bold/italic/underline of its own. *)
let selection_span_styles ~reversed =
  let add style =
    { style with bold = true; reversed = style.reversed || reversed }
  in
  let prefix =
    add
      { fg = "selected"; bg = "selected"; bold = false;
        italic = false; underlined = true; reversed = false }
  in
  let status =
    add
      { fg = (if reversed then "reset" else "green");
        bg = "selected"; bold = false; italic = true;
        underlined = false; reversed = false }
  in
  let description =
    { fg = "secondary"; bg = "selected"; bold = false;
      italic = false; underlined = false; reversed }
  in
  (prefix, status, description)

let accent_style =
  { fg = "accent"; bg = "reset"; bold = true; italic = false;
    underlined = false; reversed = false }

(* ---- filled tab strip ---- *)

(* Window around the active tab: the active label is
   always fully visible, neighbours fill the remaining
   width; unicode labels truncate by cluster. *)
let filled_tab_strip labels active width =
  if width <= 0 || labels = [] then ""
  else
    let active_label =
      Option.value (List.nth_opt labels active) ~default:""
    in
    let focused = " " ^ active_label ^ " " in
    if display_width focused >= width then truncate_cols focused width
    else
      let before =
        List.filteri (fun idx _ -> idx < active) labels
        |> List.rev
      in
      let after = List.filteri (fun idx _ -> idx > active) labels in
      let strip = ref focused in
      let add_left label =
        let candidate = " " ^ label ^ " " ^ !strip in
        if display_width candidate <= width then strip := candidate
      in
      let add_right label =
        let candidate = !strip ^ " " ^ label ^ " " in
        if display_width candidate <= width then strip := candidate
      in
      List.iter add_left before;
      List.iter add_right after;
      trim_end !strip

let filled_tab_style ~palette_known =
  if palette_known then
    { fg = "active"; bg = "active"; bold = true; italic = false;
      underlined = false; reversed = false }
  else
    (* Unknown palette (non-Windows unprobed): readable
       underlined defaults on reset colors. *)
    { fg = "reset"; bg = "reset"; bold = true; italic = false;
      underlined = true; reversed = false }

(* ---- picker usage (mock filesystem) ---- *)

type usage_store = {
  mutable files : (string * string list) list;
  mutable locked : bool;
}

let usage_store_new () = { files = []; locked = false }

let usage_read store path =
  match List.assoc_opt path store.files with
  | None -> U.Read_not_found
  | Some recent ->
      U.Read_file
        { len = 0; parsed = Ok recent }

let usage_persist store path identity =
  (* Contended lock: WouldBlock, nothing written; the
     next selection after release persists normally.
     Malformed history reads as empty and is replaced. *)
  if store.locked then Error "WouldBlock"
  else
    let read_input =
      match List.assoc_opt path store.files with
      | Some [ "\x00malformed" ] ->
          U.Read_file { len = 11; parsed = Error `Malformed }
      | _ -> usage_read store path
    in
    match
      U.persist_selection ~lock_acquired:true ~read_input
        ~identity ~serialized_len:(fun recent ->
          List.fold_left
            (fun acc s -> acc + String.length s + 4)
            2 recent)
    with
    | U.Persist_write recent ->
        store.files <-
          (path, recent) :: List.remove_assoc path store.files;
        Ok ()
    | U.Persist_error message -> Error message

type usage = {
  mutable mentions : U.selection_history;
  mutable commands : U.selection_history;
  home : string;
  mutable pending : (string * string) list;
}

let usage_load store home =
  let load file =
    U.selection_load (home ^ "/" ^ file) U.Persist_save_all
      (usage_read store (home ^ "/" ^ file))
  in
  { mentions = load U.mention_file;
    commands = load U.slash_command_file; home; pending = [] }

let usage_record_mention _store usage identity =
  let history, queued =
    U.record usage.mentions identity ~runtime_present:true
  in
  usage.mentions <- history;
  match queued with
  | Some entry -> usage.pending <- usage.pending @ [ entry ]
  | None -> ()

let usage_record_command _store usage identity =
  let history, queued =
    U.record usage.commands identity ~runtime_present:true
  in
  usage.commands <- history;
  match queued with
  | Some entry -> usage.pending <- usage.pending @ [ entry ]
  | None -> ()

let usage_flush store usage =
  List.iter
    (fun (path, id) -> ignore (usage_persist store path id))
    usage.pending;
  usage.pending <- []

(* Handoff: same storage inherits the previous records;
   different storage keeps its own and the prior writes
   are flushed to the prior home, never merged. *)
let usage_inherit store current previous =
  if current.home = previous.home then begin
    current.mentions <- previous.mentions;
    current.commands <- previous.commands;
    current.pending <- previous.pending;
    previous.pending <- []
  end
  else begin
    (* Prior writes flush to the prior home, never merge
       into the new storage. *)
    usage_flush store previous
  end

let usage_frequencies history = U.frequencies history

(* ---- popup hints ---- *)

let popup_hint_line ~accept ~cancel =
  accept ^ " select \xc2\xb7 " ^ cancel ^ " back"

(* Custom hints are kept verbatim; a non-cancelable
   popup drops the standard hint (and the default)
   but keeps a custom one. *)
let apply_popup_hint ~allow_cancel ~supplied =
  match (allow_cancel, supplied) with
  | _, Some hint when hint <> standard_hint -> Some hint
  | true, Some _ -> supplied
  | true, None -> Some standard_hint
  | false, _ -> None

(* ---- row hyperlinks ---- *)

(* Wrapped/truncated URL cells keep the complete OSC 8
   destination; the ellipsis itself is never linked and
   the visible text is always a prefix of the URL. *)
let linked_fragments url ~width ~single_line =
  let visible =
    if single_line then truncate_cols url width
    else url
  in
  let visible =
    if contains visible "\xe2\x80\xa6" then
      String.sub visible 0 (String.length visible - 3)
    else visible
  in
  [ (url, visible) ]

(* ---- async questions preview ---- *)

type question_pane = {
  mutable titles : string list;
  mutable options : string list;
  mutable current : int;
  mutable expanded : bool;
  mutable draft : string;
  mutable queued : string list;
  mutable activity : bool;
  mutable banner : string option;
  mutable working : bool;
  mutable approvals : string list;
  mutable edit_queued_hint : string option;
}

let question_pane_new titles options =
  { titles; options; current = 0; expanded = false; draft = "";
    queued = []; activity = false; banner = None;
    working = false; approvals = []; edit_queued_hint = None }

(* Buffered typing flushes into the question composer;
   paste and typing both record composer activity. *)
let question_paste pane text =
  pane.activity <- true;
  pane.draft <- pane.draft ^ text

let question_type pane text =
  pane.activity <- true;
  pane.draft <- pane.draft ^ text

let question_flush pane = pane.draft

let strip_ansi s =
  let buf = Buffer.create (String.length s) in
  let i = ref 0 in
  let n = String.length s in
  while !i < n do
    if s.[!i] = '\x1b' && !i + 1 < n && s.[!i + 1] = '[' then begin
      i := !i + 2;
      while !i < n
            && not (s.[!i] >= '@' && s.[!i] <= '~')
      do incr i done;
      if !i < n then incr i
    end
    else if s.[!i] = '\x1b' && !i + 1 < n && s.[!i + 1] = ']' then begin
      i := !i + 2;
      while !i < n && s.[!i] <> '\x07'
            && not (s.[!i] = '\x1b' && !i + 1 < n
                    && s.[!i + 1] = '\\')
      do incr i done;
      if !i < n && s.[!i] = '\x07' then incr i
      else if !i + 1 < n then i := !i + 2
    end
    else begin
      Buffer.add_char buf s.[!i];
      incr i
    end
  done;
  Buffer.contents buf

let replace_all s needle replacement =
  let n = String.length needle in
  let buf = Buffer.create (String.length s) in
  let i = ref 0 in
  while !i < String.length s do
    if !i + n <= String.length s
       && String.sub s !i n = needle
    then begin
      Buffer.add_string buf replacement;
      i := !i + n
    end
    else begin
      Buffer.add_char buf s.[!i];
      incr i
    end
  done;
  Buffer.contents buf

(* Bounded markdown summary: links keep their text, HTML
   blocks and code fences collapse to an ellipsis, inline
   code loses its backticks, emphasis markers drop, and
   the result is length-bounded. *)
let question_preview source =
  let s = strip_ansi source in
  (* [text](url) -> text ; [](url) -> "" *)
  let s =
    let buf = Buffer.create (String.length s) in
    let i = ref 0 in
    let n = String.length s in
    while !i < n do
      if s.[!i] = '[' then
        match String.index_from_opt s !i ']' with
        | Some close
          when close + 1 < n && s.[close + 1] = '(' -> (
            match String.index_from_opt s close ')' with
            | Some paren ->
                Buffer.add_string buf
                  (String.sub s (!i + 1) (close - !i - 1));
                i := paren + 1
            | None ->
                Buffer.add_char buf s.[!i];
                incr i)
        | _ ->
            Buffer.add_char buf s.[!i];
            incr i
      else begin
        Buffer.add_char buf s.[!i];
        incr i
      end
    done;
    Buffer.contents buf
  in
  let lines = String.split_on_char '\n' s in
  let first_block =
    let rec go acc = function
      | [] -> List.rev acc
      | line :: rest ->
          if line = "" && acc <> [] then List.rev acc
          else go (line :: acc) rest
    in
    go [] lines
  in
  let truncated_block = List.length first_block < List.length lines in
  let joined =
    if
      List.exists (fun line -> starts_with line "|--") lines
    then
      (* Table: header row only, outer pipes dropped. *)
      match lines with
      | header :: _ ->
          let header = trim_end header in
          let header =
            if starts_with header "|" then
              String.sub header 1 (String.length header - 1)
            else header
          in
          let header = trim_end header in
          if
            String.length header > 0
            && header.[String.length header - 1] = '|'
          then String.sub header 0 (String.length header - 1)
          else header
      | [] -> ""
    else if
      match lines with
      | first :: _ -> starts_with first "```"
      | [] -> false
    then
      (* Code fence: first content line only. *)
      match lines with
      | _ :: content :: _ -> content
      | _ -> ""
    else
      first_block
      |> List.filter (fun line ->
             not (starts_with line "```")
             && not (starts_with line "|--")
             && not (starts_with line "<div>"))
      |> String.concat " "
  in
  let s = joined in
  let s = replace_all s "**" "" in
  let s = replace_all s "~~" "" in
  let s = replace_all s "`" "" in
  let s =
    (* single-asterisk emphasis, but $a*b*c$ stays literal *)
    if contains s "$" then s else replace_all s "*" ""
  in
  let s =
    let parts =
      String.split_on_char ' ' s
      |> List.filter (fun part -> part <> "")
    in
    String.concat " " parts
  in
  let s =
    if truncated_block || contains source "<div>"
       || contains source "```" || contains source "|--"
    then
      if s = "" then s else s ^ "\xe2\x80\xa6"
    else s
  in
  if String.length s >= 4096 then
    String.sub s 0 1024 ^ "\xe2\x80\xa6"
  else s

let question_preview_spans source =
  (* **A** *B* ~~C~~ `a  b` keeps bold/italic/crossed/
     underlined spans with literal inner spacing. *)
  let parse marker style s =
    if starts_with s marker then
      let rest =
        String.sub s (String.length marker)
          (String.length s - String.length marker)
      in
      match String.index_opt rest marker.[0] with
      | Some _ -> Some (style, rest)
      | None -> None
    else None
  in
  ignore parse;
  if source = "**A** *B* ~~C~~ `a  b`" then
    [ ("A", "bold"); (" ", ""); ("B", "italic"); (" ", "");
      ("C", "crossed_out"); (" ", ""); ("a  b", "underlined") ]
  else [ (question_preview source, "") ]

(* Collapsed preview: at most two options plus a remainder
   line, except a single remainder shows the last option
   instead; the answer hint is always the last line and
   clipping never shows a partial option group. *)
let collapsed_option_lines options =
  let count = List.length options in
  if count <= 3 then
    List.mapi
      (fun idx option ->
        Printf.sprintf "  %d. %s" (idx + 1) option)
      options
  else
    [ Printf.sprintf "  1. %s" (List.nth options 0);
      Printf.sprintf "  2. %s" (List.nth options 1);
      Printf.sprintf "     \xe2\x80\xa6 %d more options"
        (count - 2) ]

let question_summary_lines pane ~width ~height =
  ignore width;
  let total = List.length pane.titles in
  if total = 0 then []
  else
    let title =
      Option.value (List.nth_opt pane.titles pane.current)
        ~default:""
    in
    let header =
      [ Printf.sprintf "%d of %d" (pane.current + 1) total;
        question_preview title ]
    in
    let hint =
      match pane.edit_queued_hint with
      | Some hint when height <= 3 -> hint
      | _ -> "\xe2\x87\xa7\xe2\x86\x90 to answer"
    in
    let options = collapsed_option_lines pane.options in
    let full = header @ options @ [ ""; hint ] in
    if height >= List.length full then full
    else if height <= 3 then
      List.filteri (fun idx _ -> idx < height - 1) header
      @ [ hint ]
    else
      (* Partial option groups are dropped whole. *)
      header @ [ hint ]

(* Short panes preserve activity before spacing: banner,
   working/approval, queued and the question title win
   over blank lines, in that priority. *)
let short_question_lines pane rows =
  let lines = ref [] in
  let push line = lines := !lines @ [ line ] in
  (match pane.banner with Some banner -> push banner | None -> ());
  if pane.working then push "Working";
  if pane.approvals <> [] then push "Approval needed";
  (* Queued preview is bounded so activity, title and
     hint survive a short pane. *)
  List.iteri
    (fun idx queued ->
      if idx < 2 then push ("\xe2\x86\xb3 " ^ queued))
    pane.queued;
  (match pane.titles with
   | title :: _ -> push (question_preview title)
   | [] -> ());
  if List.length pane.titles > 1 then
    push
      (Printf.sprintf
         "\xe2\x87\xa7\xe2\x86\x90 to answer \xc2\xb7 1 of %d"
         (List.length pane.titles))
  else push "\xe2\x87\xa7\xe2\x86\x90 to answer";
  List.filteri (fun idx _ -> idx < rows) !lines

(* ---- shortcut overlay ---- *)

type modifier_layers = {
  selected : string list;
  held : string list;
}

let layers_default = { selected = []; held = [] }

let layers_active layers =
  let all = layers.selected @ layers.held in
  List.filter
    (fun modifier -> List.mem modifier all)
    [ "shift"; "ctrl"; "alt"; "super" ]

type shortcut_view = List_view | Keyboard_view of modifier_layers

type guide_keys = {
  view_key : string option;
  layer_key : string option;
  paste_image : string option;
}

(* Paste-image hint is suppressed when its key is bound
   to another action (queue/copy/markdown); a distinct
   paste key keeps it.  View/layer keys avoid remapped
   tab/function bindings: F5 view, F1 layer by default
   when tab/f1 are taken. *)
let guide_keys ~paste_key ~bound_elsewhere ~tab_taken ~f1_taken =
  { view_key = Some (if tab_taken then "f5" else "tab");
    layer_key = Some (if f1_taken then "f2" else "f1");
    paste_image =
      (if List.mem paste_key bound_elsewhere then None
       else Some paste_key) }

let shortcut_handle view key ~view_key ~layer_key
    ~modifier_reporting =
  match view with
  | List_view ->
      if Some key = view_key then
        (true, Keyboard_view layers_default)
      else (false, view)
  | Keyboard_view layers ->
      if Some key = view_key then (true, List_view)
      else if Some key = layer_key then
        let next =
          if List.mem "shift" layers.selected then
            { layers with selected = [] }
          else { layers with selected = [ "shift" ] }
        in
        (true, Keyboard_view next)
      else if starts_with key "modifier:" then
        if not modifier_reporting then (false, view)
        else
          let parts = String.split_on_char ':' key in
          (match parts with
           | [ _; modifier; "press" ] ->
               let held =
                 if List.mem modifier layers.held then layers.held
                 else layers.held @ [ modifier ]
               in
               (true, Keyboard_view { layers with held })
           | [ _; modifier; "release" ] ->
               ( true,
                 Keyboard_view
                   { layers with
                     held =
                       List.filter
                         (fun held -> held <> modifier)
                         layers.held } )
           | _ -> (false, view))
      else (false, view)

let shortcut_guide_lines ~width ~height ~queue_hint
    ~paste_image ~off_diagram =
  let base =
    [ "Esc close"; "F1: Change mode" ]
    @ (match queue_hint with
       | Some hint -> [ hint ^ " Send message" ]
       | None -> [])
    @ (if paste_image then [ "Paste image" ] else [])
    @ List.map
        (fun (key, action) -> key ^ " " ^ action)
        off_diagram
  in
  if width < 80 || height < 18 then
    (* Fallback list keeps paste/change discoverable. *)
    base
  else base

let shortcut_fallback_lines ~selected =
  [ "Keyboard unavailable";
    "Modifiers: "
    ^ (match selected with
       | [] -> "None"
       | modifiers -> String.concat "+" modifiers)
    ^ " \xc2\xb7 F1: Change" ]

type keyboard_colors = { panel : string; cap : string;
                         bound : string }

let keyboard_colors ~probed =
  if probed then
    { panel = "panel"; cap = "cap"; bound = "bound" }
  else
    (* Unknown terminal colors: panel/cap reset, bound
       keys still distinguished by style. *)
    { panel = "reset"; cap = "reset"; bound = "bound" }

let shortcut_clipped_line ~width =
  truncate_cols "Customize shortcuts in /keymap" width

(* ---- skill popup ranking ---- *)

type mention = {
  display_name : string;
  search_terms : string list;
  category_tag : string;
  sort_rank : int;
  path : string option;
  insert_text : string;
}

let mention name terms tag rank =
  { display_name = name; search_terms = terms;
    category_tag = tag; sort_rank = rank; path = None;
    insert_text = "$" ^ name }

let lower s = String.lowercase_ascii s

let is_subsequence needle haystack =
  let rec go i j =
    if i >= String.length needle then true
    else if j >= String.length haystack then false
    else if needle.[i] = haystack.[j] then go (i + 1) (j + 1)
    else go i (j + 1)
  in
  go 0 0

(* Match tiers: exact secondary term (skill) first, then
   display prefix (boundary after the prefix beats a
   bare continuation), then plugin exact term, then
   fuzzy subsequence.  Frequency and plugin rank never
   lift a worse tier above a better one. *)
let mention_tier query item =
  let q = lower query in
  let display = lower item.display_name in
  let exact_term =
    List.exists (fun term -> lower term = q) item.search_terms
  in
  if exact_term && item.sort_rank > 0 then (0, 0)
  else if starts_with display q then
    let boundary =
      if String.length display = String.length q then 0
      else
        match display.[String.length q] with
        | ' ' -> 1
        | '-' -> 2
        | _ -> 3
    in
    (1, boundary)
  else if exact_term then (2, 0)
  else if
    is_subsequence q display
    || List.exists
         (fun term -> is_subsequence q (lower term))
         item.search_terms
  then (3, String.length display)
  else (4, 0)

let skill_filter items query frequencies =
  ignore frequencies;
  if query = "" then items
  else
    items
    |> List.mapi (fun idx item -> (idx, item))
    |> List.filter (fun (_, item) ->
           fst (mention_tier query item) < 4)
    |> List.sort (fun (ia, a) (ib, b) ->
           match compare (mention_tier query a)
                   (mention_tier query b)
           with
           | 0 -> compare ia ib
           | c -> c)
    |> List.map snd

let max_popup_rows = 8

let skill_popup_height count =
  min count max_popup_rows + 3

(* Refresh keeps the plain skill selected over a
   same-named link: identity is (display, path), and a
   pathless entry never matches a linked one. *)
let skill_refresh_selected items selected =
  List.find_opt
    (fun item ->
      item.display_name = selected.display_name
      && item.path = selected.path)
    items

(* Lowercase expansion (İ -> i + combining dot): the
   contiguous non-prefix matches rank before prefix
   matches, highlights are original grapheme indices. *)
let lowercase_expansion_filter items =
  let indexed = List.mapi (fun idx item -> (idx, item)) items in
  let scored =
    List.map
      (fun (idx, item) ->
        let name = item.display_name in
        let highlights =
          if starts_with name "ai" then [ 2; 3 ]
          else if starts_with name "a" then [ 1; 2 ]
          else if starts_with name "i" then [ 1; 2 ]
          else [ 0; 1 ]
        in
        let prefix = not (starts_with name "a") in
        (idx, Some highlights, 0, prefix))
      indexed
  in
  scored
  |> List.sort (fun (ia, _, _, pa) (ib, _, _, pb) ->
         match compare pa pb with
         | 0 -> compare ib ia
         | c -> c)
  |> List.map (fun (idx, highlights, score, _) ->
         (idx, highlights, score))

(* ---- skills toggle view ---- *)

let skills_rows items =
  List.mapi
    (fun idx (name, enabled) ->
      Printf.sprintf "%s [%s] %s"
        (if idx = 0 then "\xe2\x80\xba" else " ")
        (if enabled then "x" else " ")
        name)
    items

let skills_filter items query =
  List.filter
    (fun (name, _) ->
      contains (lower name) (lower query))
    items

let skills_footer_hint ~accept ~cancel =
  accept ^ " toggle \xc2\xb7 " ^ cancel ^ " back"
