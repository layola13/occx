(* Textarea editing surface: replace/cursor geometry, key
   and vim-operator routing, kill/yank register, cursor
   motion, atomic elements, word boundaries, scroll and
   masked/styled render plans.
   Upstream: bottom_pane/textarea.rs lines 538-2629
   (79 residual declarations) at 52baeae.  State is
   Codex_textarea_core_state.t; keymaps arrive as
   predicates in upstream lookup order, wrapped lines and
   display widths as host-supplied plans, painting as
   ordered cell-write plans.  ococ overlap:
   lib/tui_input.ml editor kernel shape; guard order,
   kill kinds and element atomicity are codex. *)

module Core = Codex_textarea_core_state
module Vim = Codex_textarea_vim_objects

type range = int * int
type rect = { x : int; y : int; width : int; height : int }

let clamp lo hi v = max lo (min hi v)
let text_len ta = String.length ta.Core.text
let sub ta (s, e) = String.sub ta.Core.text s (e - s)
let is_ws c = c = ' ' || c = '\t' || c = '\n' || c = '\r' || c = '\012'

(* ---- element-aware boundaries (538-737 helpers) ---- *)

let find_element_containing ta pos =
  List.find_opt
    (fun (_, (s, e)) -> s < pos && pos < e)
    ta.Core.elements

let clamp_pos_to_char_boundary ta pos =
  Core.clamp_pos_to_char_boundary ta pos

(* Nearest of char boundary / element edges; ties go to
   the start edge, as upstream. *)
let clamp_pos_to_nearest_boundary ta pos =
  let pos = clamp_pos_to_char_boundary ta pos in
  match find_element_containing ta pos with
  | None -> pos
  | Some (_, (s, e)) ->
      if pos - s <= e - pos then clamp_pos_to_char_boundary ta s
      else clamp_pos_to_char_boundary ta e

let clamp_pos_for_insertion ta pos =
  let pos = clamp_pos_to_char_boundary ta pos in
  match find_element_containing ta pos with
  | None -> pos
  | Some (_, (s, e)) ->
      if pos - s <= e - pos then clamp_pos_to_char_boundary ta s
      else clamp_pos_to_char_boundary ta e

let expand_range_to_element_boundaries ta range =
  let rec go (s, e) =
    let s', e' =
      List.fold_left
        (fun (s, e) (_, (es, ee)) ->
          if es < e && s < ee then (min s es, max e ee) else (s, e))
        (s, e) ta.Core.elements
    in
    if (s', e') = (s, e) then (s, e) else go (s', e')
  in
  go range

let prev_atomic_boundary ta pos = Core.prev_atomic_boundary ta pos
let next_atomic_boundary ta pos = Core.next_atomic_boundary ta pos

let adjust_pos_out_of_elements ta pos prefer_start =
  match find_element_containing ta pos with
  | Some (_, (s, e)) -> if prefer_start then s else e
  | None -> pos

(* Element shifting after a replace: fully contained
   elements drop, later elements shift, partial overlaps
   snap to the new bounds (degraded, upstream). *)
let update_elements_after_replace ta start end_ inserted_len =
  let diff = inserted_len - (end_ - start) in
  ta.Core.elements <-
    List.filter_map
      (fun (id, (s, e)) ->
        if s >= start && e <= end_ then None
        else if e <= start then Some (id, (s, e))
        else if s >= end_ then Some (id, (s + diff, e + diff))
        else
          Some
            ( id,
              ( min start s,
                start + max inserted_len (max 0 (e - end_)) ) ))
      ta.Core.elements

(* ---- replace_range family ---- *)

(* Raw replace: filter line breaks, no-op on empty edit,
   revision bumps (prefix revision only for a non-empty
   insert at 0), anchors/elements shift, cursor rules:
   before range unchanged, inside -> end of new text,
   after -> shifted; finally element-clamped. *)
let replace_range_raw ta (s0, e0) inserted =
  let inserted = Core.filter_line_breaks ta inserted in
  ta.Core.mouse_selection <- None;
  let s = clamp 0 (text_len ta) s0 in
  let e = clamp 0 (text_len ta) e0 in
  let removed = e - s and added = String.length inserted in
  if removed = 0 && added = 0 then ()
  else begin
    if s = 0 && inserted <> "" then
      ta.Core.prefix_insertion_revision <-
        ta.Core.prefix_insertion_revision + 1;
    ta.Core.text_revision <- ta.Core.text_revision + 1;
    Core.edit_anchors ta (s, e) added;
    let old_cursor = ta.Core.cursor_pos in
    ta.Core.text <-
      String.sub ta.Core.text 0 s ^ inserted
      ^ String.sub ta.Core.text e (text_len ta - e);
    ta.Core.wrap_cache <- None;
    ta.Core.preferred_col <- None;
    update_elements_after_replace ta s e added;
    ta.Core.cursor_pos <-
      min (text_len ta)
        (if old_cursor < s then old_cursor
         else if old_cursor <= e then s + added
         else old_cursor + (added - removed));
    ta.Core.cursor_pos <-
      clamp_pos_to_nearest_boundary ta ta.Core.cursor_pos
  end

let replace_range_preserving_recovery ta range text =
  replace_range_raw ta
    (expand_range_to_element_boundaries ta range) text

(* ---- cursor geometry ---- *)

let set_cursor ta pos =
  ta.Core.mouse_selection <- None;
  ta.Core.cursor_pos <-
    clamp_pos_to_nearest_boundary ta (clamp 0 (text_len ta) pos);
  ta.Core.preferred_col <- None

let beginning_of_line ta pos =
  let rec go i =
    if i > 0 && ta.Core.text.[i - 1] <> '\n' then go (i - 1) else i
  in
  go (clamp 0 (text_len ta) pos)

let beginning_of_current_line ta =
  beginning_of_line ta ta.Core.cursor_pos

let end_of_line ta pos =
  let n = text_len ta in
  let rec go i =
    if i < n && ta.Core.text.[i] <> '\n' then go (i + 1) else i
  in
  go (clamp 0 n pos)

let end_of_current_line ta = end_of_line ta ta.Core.cursor_pos

let first_non_blank_of_current_line ta =
  let bol = beginning_of_current_line ta in
  let eol = end_of_current_line ta in
  let rec go i =
    if i >= eol then eol
    else if is_ws ta.Core.text.[i] then go (i + 1)
    else i
  in
  go bol

(* Display column: host width measure over bol..cursor. *)
let current_display_col ta ~measure =
  measure (sub ta (beginning_of_current_line ta, ta.Core.cursor_pos))

let position_at_display_col_on_line ta line_start line_end target_col
    ~measure =
  let rec go i width =
    if i >= line_end then line_end
    else
      let next = next_atomic_boundary ta i in
      let next = min next line_end in
      let width = width + measure (sub ta (i, next)) in
      if width > target_col then i else go next width
  in
  go line_start 0

let move_to_display_col_on_line ta line_start line_end target_col
    ~measure =
  ta.Core.cursor_pos <-
    clamp_pos_to_nearest_boundary ta
      (position_at_display_col_on_line ta line_start line_end
         target_col ~measure)

(* Wrapped-line plan: ranges include the sentinel byte,
   as upstream (end = last byte + 1). *)
let cursor_row_col lines cursor =
  let rec go i = function
    | [] -> None
    | (s, e) :: rest ->
        if cursor < e || rest = [] then Some (i, cursor - s, (s, e))
        else go (i + 1) rest
  in
  go 0 lines

let effective_scroll ta area lines (state : Core.textarea_state) =
  let height = area.height in
  if height >= List.length lines then 0
  else
    let cursor_line =
      match cursor_row_col lines ta.Core.cursor_pos with
      | Some (row, _, _) -> row
      | None -> 0
    in
    let max_scroll = List.length lines - height in
    let scroll = min state.Core.scroll max_scroll in
    if state.Core.manual_cursor = Some ta.Core.cursor_pos then scroll
    else if cursor_line < scroll then cursor_line
    else if cursor_line >= scroll + height then
      cursor_line + 1 - height
    else scroll

let cursor_pos_with_state ta area lines state ~measure =
  if area.width <= 0 || area.height <= 0 then None
  else if ta.Core.single_line then
    let _, col =
      Core.single_line_viewport ta ~width:area.width
        ~display_width:measure
    in
    Some (area.x + col, area.y)
  else
    let scroll = effective_scroll ta area lines state in
    match cursor_row_col lines ta.Core.cursor_pos with
    | None -> None
    | Some (row, _, (s, _)) ->
        let screen_row = row - scroll in
        if screen_row < 0 || screen_row >= area.height then None
        else
          let col = measure (sub ta (s, ta.Core.cursor_pos)) in
          Some (area.x + col, area.y + screen_row)

(* Preview insertion suffix: one spare cell on the caret
   row; refused at the right edge, on a whitespace-only
   soft continuation, for non-ASCII-graphic drafts, and
   when the suffix touches a hyperlink. *)
let preview_suffix_width ta area x lines ~touches_link =
  let cursor = ta.Core.cursor_pos in
  if x >= area.x + area.width - 1 then None
  else
    match cursor_row_col lines cursor with
    | None -> None
    | Some (row, _, (start, _)) ->
        let text = ta.Core.text in
        let trim_empty s =
          let rec go i =
            i >= String.length s || (is_ws s.[i] && go (i + 1))
          in
          go 0
        in
        if
          start > 0 && text.[start - 1] <> '\n'
          && trim_empty (String.sub text start (cursor - start))
        then None
        else
          let suffix =
            String.sub text cursor (String.length text - cursor)
          in
          let suffix_width =
            if suffix = "" || suffix.[0] = '\n' then Some 0
            else if
              String.length text + 1 < area.width
              && String.length suffix + 1 < area.x + area.width - x
              &&
              let rec ascii i =
                i >= String.length text
                || ((text.[i] >= '!' && text.[i] <= '~')
                    || text.[i] = ' ')
                   && ascii (i + 1)
              in
              ascii 0
            then Some (String.length suffix)
            else None
          in
          (match suffix_width with
           | None -> None
           | Some w ->
               if touches_link row start cursor then None else Some w)

(* ---- word boundaries ---- *)

let beginning_of_previous_word ta =
  let cursor = ta.Core.cursor_pos in
  let rec find_non_ws i =
    if i < 0 then None
    else if is_ws ta.Core.text.[i] then find_non_ws (i - 1)
    else Some i
  in
  match find_non_ws (cursor - 1) with
  | None -> 0
  | Some last ->
      let rec run_start i =
        if i > 0 && not (is_ws ta.Core.text.[i - 1]) then
          run_start (i - 1)
        else i
      in
      let rs = run_start (last + 1) in
      let run = String.sub ta.Core.text rs (last + 1 - rs) in
      (match List.rev (Vim.split_word_pieces run) with
       | [] -> rs
       | (piece_start, piece) :: rest ->
           let start = ref (rs + piece_start) in
           if
             String.length piece > 0
             && (let rec all i =
                   i >= String.length piece
                   || (Core.is_word_separator piece.[i] && all (i + 1))
                 in
                 all 0)
           then begin
             let rec absorb = function
               | (idx, p) :: tl
                 when String.length p > 0
                      && (let rec all i =
                            i >= String.length p
                            || (Core.is_word_separator p.[i]
                                && all (i + 1))
                          in
                          all 0) ->
                   start := rs + idx;
                   absorb tl
               | _ -> ()
             in
             absorb rest
           end;
           adjust_pos_out_of_elements ta !start true)

let end_of_next_word_from ta cursor =
  let n = text_len ta in
  let rec find_non_ws i =
    if i >= n then None
    else if is_ws ta.Core.text.[i] then find_non_ws (i + 1)
    else Some i
  in
  match find_non_ws cursor with
  | None -> n
  | Some first ->
      let rec run_end i =
        if i < n && not (is_ws ta.Core.text.[i]) then run_end (i + 1)
        else i
      in
      let re = run_end first in
      let run = String.sub ta.Core.text first (re - first) in
      (match Vim.split_word_pieces run with
       | [] -> first
       | (start, piece) :: rest ->
           let end_ = ref (first + start + String.length piece) in
           let all_sep p =
             String.length p > 0
             && (let rec all i =
                   i >= String.length p
                   || (Core.is_word_separator p.[i] && all (i + 1))
                 in
                 all 0)
           in
           if all_sep piece then begin
             let rec absorb = function
               | (idx, p) :: tl when all_sep p ->
                   end_ := first + idx + String.length p;
                   absorb tl
               | _ -> ()
             in
             absorb rest
           end;
           adjust_pos_out_of_elements ta !end_ false)

let end_of_next_word ta = end_of_next_word_from ta ta.Core.cursor_pos

let beginning_of_next_word ta =
  let n = text_len ta in
  let cursor = ta.Core.cursor_pos in
  let rec find_non_ws i =
    if i >= n then None
    else if is_ws ta.Core.text.[i] then find_non_ws (i + 1)
    else Some i
  in
  match find_non_ws cursor with
  | None -> n
  | Some word_start when word_start <> cursor ->
      adjust_pos_out_of_elements ta word_start true
  | Some _ ->
      let end_ = end_of_next_word ta in
      if end_ >= n then n
      else
        (match find_non_ws end_ with
         | None -> n
         | Some next -> adjust_pos_out_of_elements ta next true)

let vim_word_end_exclusive ta =
  let end_ = end_of_next_word ta in
  let target =
    if end_ > ta.Core.cursor_pos then prev_atomic_boundary ta end_
    else end_
  in
  if target = ta.Core.cursor_pos && end_ < text_len ta then
    end_of_next_word_from ta end_
  else end_

let vim_word_end_cursor ta =
  let end_ = vim_word_end_exclusive ta in
  if end_ > ta.Core.cursor_pos then prev_atomic_boundary ta end_
  else end_

let vim_line_end_cursor ta =
  let bol = beginning_of_current_line ta in
  let eol = end_of_current_line ta in
  if eol > bol then max bol (prev_atomic_boundary ta eol) else eol

(* ---- kill / yank register ---- *)

let store_kill_buffer ta (s, e) kind =
  Core.register_copy ta (s, e);
  ta.Core.kill_buffer_literal_slash <-
    (match ta.Core.literal_slash with
     | Some slash when s <= slash && slash < e -> Some (slash - s)
     | _ -> None);
  ta.Core.kill_buffer <- sub ta (s, e);
  ta.Core.kill_buffer_kind <- kind

let kill_range_with_kind ta range kind =
  let ((s, e) as range) = expand_range_to_element_boundaries ta range in
  if s < e then begin
    store_kill_buffer ta range kind;
    replace_range_raw ta range ""
  end

let kill_range ta range =
  kill_range_with_kind ta range Core.Characterwise

let kill_line_range ta range =
  kill_range_with_kind ta range Core.Linewise

let yank_range_with_kind ta range kind =
  let ((s, e) as range) = expand_range_to_element_boundaries ta range in
  if s < e then store_kill_buffer ta range kind

let yank_range ta range =
  yank_range_with_kind ta range Core.Characterwise

let yank_line_range ta ((s, e) as range) =
  (* An explicit yank can select a real line with no bytes. *)
  if s = e && Core.is_vim_normal_mode ta then begin
    store_kill_buffer ta range Core.Linewise;
    ta.Core.kill_buffer <- ta.Core.kill_buffer ^ "\n"
  end
  else yank_range_with_kind ta range Core.Linewise

let take_register_event ta =
  let event = ta.Core.register_elements.Core.event in
  ta.Core.register_elements.Core.event <- None;
  event

type register_snapshot = {
  text : string;
  elements : Core.text_element_snapshot list;
}

let yank_snapshot ta snapshot ~replaying =
  if snapshot.text = "" then replaying
  else begin
    let start = Core.edit_target_start (Core.edit_target ta) in
    (match ta.Core.mouse_selection with
     | Some range when snapshot.elements <> [] ->
         replace_range_raw ta
           (expand_range_to_element_boundaries ta range) snapshot.text
     | _ ->
         if snapshot.elements = [] then
           Core.insert_str_at ta start snapshot.text
         else replace_range_raw ta (start, start) snapshot.text);
    ignore (Core.paste_elements ta start snapshot.elements);
    replaying
  end

let delete_forward_kill ta n =
  if n > 0 && ta.Core.cursor_pos < text_len ta then begin
    let target = ref ta.Core.cursor_pos in
    for _ = 1 to n do
      if !target < text_len ta then
        target := next_atomic_boundary ta !target
    done;
    kill_range ta (ta.Core.cursor_pos, !target)
  end

let kill_to_end_of_line ta =
  let eol = end_of_current_line ta in
  if ta.Core.cursor_pos = eol then begin
    if eol < text_len ta then
      kill_range ta (ta.Core.cursor_pos, eol + 1)
  end
  else kill_range ta (ta.Core.cursor_pos, eol)

let vim_kill_to_end_of_line ta =
  let eol = end_of_current_line ta in
  if ta.Core.cursor_pos < eol then
    kill_range ta (ta.Core.cursor_pos, eol)

let kill_to_beginning_of_line ta =
  let bol = beginning_of_current_line ta in
  if ta.Core.cursor_pos = bol then begin
    if bol > 0 then kill_range ta (bol - 1, bol)
  end
  else kill_range ta (bol, ta.Core.cursor_pos)

let current_line_range_with_newline ta =
  let bol = beginning_of_current_line ta in
  let eol = end_of_current_line ta in
  (bol, if eol < text_len ta then eol + 1 else eol)

let kill_current_line ta =
  kill_line_range ta (current_line_range_with_newline ta)

let paste_line_after_current_line ta =
  let eol = end_of_current_line ta in
  let n = text_len ta in
  let insert_at = if eol < n then eol + 1 else eol in
  let cursor =
    if ta.Core.text = "" || eol < n then insert_at else insert_at + 1
  in
  let strip_nl s =
    if String.length s > 0 && s.[String.length s - 1] = '\n' then
      String.sub s 0 (String.length s - 1)
    else s
  in
  let text =
    if ta.Core.text = "" then strip_nl ta.Core.kill_buffer
    else if eol < n then
      if
        String.length ta.Core.kill_buffer > 0
        && ta.Core.kill_buffer.[String.length ta.Core.kill_buffer - 1]
           = '\n'
      then ta.Core.kill_buffer
      else ta.Core.kill_buffer ^ "\n"
    else "\n" ^ strip_nl ta.Core.kill_buffer
  in
  let empty = ta.Core.text = "" in
  Core.insert_str_at_with_prefix_policy ta insert_at text false;
  if empty then ta.Core.literal_slash <- ta.Core.kill_buffer_literal_slash;
  ignore (Core.register_paste ta cursor);
  set_cursor ta (min cursor (text_len ta))

let paste_after_cursor ta =
  if ta.Core.kill_buffer <> "" then
    if ta.Core.kill_buffer_kind = Core.Linewise && not ta.Core.single_line
    then paste_line_after_current_line ta
    else begin
      set_cursor ta (next_atomic_boundary ta ta.Core.cursor_pos);
      let start = ta.Core.cursor_pos in
      Core.insert_str_at ta start ta.Core.kill_buffer;
      ignore (Core.register_paste ta start)
    end

(* ---- cursor motion ---- *)

let move_cursor_left ta =
  ta.Core.cursor_pos <- prev_atomic_boundary ta ta.Core.cursor_pos;
  ta.Core.preferred_col <- None

let move_cursor_right ta =
  ta.Core.cursor_pos <- next_atomic_boundary ta ta.Core.cursor_pos;
  ta.Core.preferred_col <- None

(* Visual-line motion when a wrap plan is supplied, else
   logical-line fallback; first/last line clamps to
   buffer start/end and clears the preferred column. *)
let move_cursor_up ta lines ~measure =
  let visual =
    match lines with
    | None -> None
    | Some lines -> (
        match cursor_row_col lines ta.Core.cursor_pos with
        | None -> None
        | Some (idx, _, (cur_start, _)) ->
            let col =
              measure (sub ta (cur_start, ta.Core.cursor_pos))
            in
            Some (idx, col, lines))
  in
  match visual with
  | Some (idx, col, lines) ->
      let width =
        match lines with (s, e) :: _ -> e - s | [] -> 0
      in
      let target_col =
        min
          (Option.value ta.Core.preferred_col ~default:col)
          (max 0 (width - 1))
      in
      if idx > 0 then begin
        let prev_start, prev_end = List.nth lines (idx - 1) in
        let line_end = max prev_start (prev_end - 1) in
        let line_end =
          if line_end = fst (List.nth lines idx) then
            max prev_start (prev_atomic_boundary ta line_end)
          else line_end
        in
        if ta.Core.preferred_col = None then
          ta.Core.preferred_col <- Some target_col;
        move_to_display_col_on_line ta prev_start line_end target_col
          ~measure
      end
      else begin
        ta.Core.cursor_pos <- 0;
        ta.Core.preferred_col <- None
      end
  | None ->
      let bol = beginning_of_current_line ta in
      if bol > 0 then begin
        let target_col =
          match ta.Core.preferred_col with
          | Some c -> c
          | None ->
              let c = current_display_col ta ~measure in
              ta.Core.preferred_col <- Some c;
              c
        in
        let prev_end = bol - 1 in
        let prev_start = beginning_of_line ta prev_end in
        move_to_display_col_on_line ta prev_start prev_end target_col
          ~measure
      end
      else begin
        ta.Core.cursor_pos <- 0;
        ta.Core.preferred_col <- None
      end

let move_cursor_down ta lines ~measure =
  let visual =
    match lines with
    | None -> None
    | Some lines -> (
        match cursor_row_col lines ta.Core.cursor_pos with
        | None -> None
        | Some (idx, _, (cur_start, _)) ->
            let col =
              measure (sub ta (cur_start, ta.Core.cursor_pos))
            in
            Some (idx, col, lines))
  in
  match visual with
  | Some (idx, col, lines) ->
      let width =
        match lines with (s, e) :: _ -> e - s | [] -> 0
      in
      let target_col =
        min
          (Option.value ta.Core.preferred_col ~default:col)
          (max 0 (width - 1))
      in
      if idx + 1 < List.length lines then begin
        let next_start, next_end = List.nth lines (idx + 1) in
        let line_end = max next_start (next_end - 1) in
        let line_end =
          match List.nth_opt lines (idx + 2) with
          | Some (following_start, _) when following_start = line_end ->
              max next_start (prev_atomic_boundary ta line_end)
          | _ -> line_end
        in
        if ta.Core.preferred_col = None then
          ta.Core.preferred_col <- Some target_col;
        move_to_display_col_on_line ta next_start line_end target_col
          ~measure
      end
      else begin
        ta.Core.cursor_pos <- text_len ta;
        ta.Core.preferred_col <- None
      end
  | None ->
      let target_col =
        match ta.Core.preferred_col with
        | Some c -> c
        | None ->
            let c = current_display_col ta ~measure in
            ta.Core.preferred_col <- Some c;
            c
      in
      let eol = end_of_current_line ta in
      if eol < text_len ta then begin
        let next_start = eol + 1 in
        let next_end = end_of_line ta next_start in
        move_to_display_col_on_line ta next_start next_end target_col
          ~measure
      end
      else begin
        ta.Core.cursor_pos <- text_len ta;
        ta.Core.preferred_col <- None
      end

let move_cursor_to_beginning_of_line ta move_up_at_bol =
  let bol = beginning_of_current_line ta in
  if move_up_at_bol && ta.Core.cursor_pos = bol then
    set_cursor ta (beginning_of_line ta (max 0 (ta.Core.cursor_pos - 1)))
  else set_cursor ta bol;
  ta.Core.preferred_col <- None

let move_cursor_to_end_of_line ta move_down_at_eol =
  let eol = end_of_current_line ta in
  if move_down_at_eol && ta.Core.cursor_pos = eol then
    set_cursor ta
      (end_of_line ta (min (text_len ta) (ta.Core.cursor_pos + 1)))
  else set_cursor ta eol

(* ---- atomic elements ---- *)

let element_payloads ta =
  List.filter_map
    (fun (_, (s, e)) ->
      if 0 <= s && s <= e && e <= text_len ta then Some (sub ta (s, e))
      else None)
    ta.Core.elements

let text_element_snapshots ta = Core.text_element_snapshots ta
let text_element_ranges ta = List.map snd ta.Core.elements

let text_element_ranges_overlapping ta (rs, re) =
  let rec take = function
    | (_, (s, e)) :: rest when s < re -> (s, e) :: take rest
    | _ -> []
  in
  take
    (List.filter (fun (_, (_, e)) -> e > rs) ta.Core.elements)

let next_element_id ta =
  let id = ta.Core.next_element_id in
  ta.Core.next_element_id <- id + 1;
  id

let add_element ta range =
  let id = next_element_id ta in
  ta.Core.elements <-
    List.sort
      (fun (_, a) (_, b) -> compare (fst a) (fst b))
      ((id, range) :: ta.Core.elements);
  id

let add_element_range ta (s0, e0) =
  let s = clamp_pos_to_char_boundary ta (min s0 (text_len ta)) in
  let e = clamp_pos_to_char_boundary ta (min e0 (text_len ta)) in
  if s >= e then None
  else if
    List.exists
      (fun (_, (es, ee)) -> (es = s && ee = e) || (s < ee && e > es))
      ta.Core.elements
  then None
  else Some (add_element ta (s, e))

let remove_element_range ta (s0, e0) =
  let s = clamp_pos_to_char_boundary ta (min s0 (text_len ta)) in
  let e = clamp_pos_to_char_boundary ta (min e0 (text_len ta)) in
  if s >= e then false
  else
    let before = List.length ta.Core.elements in
    ta.Core.elements <-
      List.filter
        (fun (_, (es, ee)) -> not (es = s && ee = e))
        ta.Core.elements;
    before <> List.length ta.Core.elements

(* Rename an element in place, keeping it atomic; cursor
   on the leading boundary stays, inside moves to the new
   end, after shifts; overlaps snap to new bounds. *)
let replace_element_payload_by_id ta id new_text =
  match List.find_opt (fun (eid, _) -> eid = id) ta.Core.elements with
  | None -> false
  | Some (_, (start, end_)) ->
      if start > end_ || end_ > text_len ta then false
      else begin
        let removed = end_ - start in
        let added = String.length new_text in
        let diff = added - removed in
        ta.Core.text_revision <- ta.Core.text_revision + 1;
        Core.edit_anchors ta (start, end_) added;
        let old_cursor = ta.Core.cursor_pos in
        ta.Core.text <-
          String.sub ta.Core.text 0 start ^ new_text
          ^ String.sub ta.Core.text end_ (text_len ta - end_);
        ta.Core.wrap_cache <- None;
        ta.Core.preferred_col <- None;
        ta.Core.elements <-
          List.map
            (fun (eid, (s, e)) ->
              if eid = id then (eid, (start, start + added))
              else if diff = 0 || e <= start then (eid, (s, e))
              else if s >= end_ then (eid, (s + diff, e + diff))
              else
                ( eid,
                  ( min start s,
                    max (start + added) (max 0 (e + diff)) ) ))
            ta.Core.elements;
        ta.Core.cursor_pos <-
          (if old_cursor <= start then old_cursor
           else if old_cursor <= end_ then start + added
           else old_cursor + diff);
        ta.Core.cursor_pos <-
          clamp_pos_to_nearest_boundary ta ta.Core.cursor_pos;
        ta.Core.elements <-
          List.sort
            (fun (_, a) (_, b) -> compare (fst a) (fst b))
            ta.Core.elements;
        true
      end

let replace_element_payload ta old new_text =
  let new_text = Core.filter_line_breaks ta new_text in
  match
    List.find_opt
      (fun (_, (s, e)) -> sub ta (s, e) = old)
      ta.Core.elements
  with
  | None -> false
  | Some (id, _) -> replace_element_payload_by_id ta id new_text

(* ---- vim operator machinery ---- *)

type vim_operator = Delete | Yank | Change

type vim_edit_target =
  | Character
  | Line
  | Line_end
  | Motion of Vim.vim_motion
  | Text_object of Vim.vim_text_object_scope * Vim.vim_text_object
  | Search
  | Find
  | Buffer_jump

let vim_counted_lines ta count =
  let buf =
    { Vim.text = ta.Core.text; cursor_pos = ta.Core.cursor_pos;
      elements = List.map snd ta.Core.elements }
  in
  Vim.vim_counted_lines buf count

let linewise_range_for_vertical_motion ta motion count =
  let current = current_line_range_with_newline ta in
  let range =
    match motion with
    | Vim.Up ->
        let start = ref (fst current) in
        for _ = 1 to min count (text_len ta) do
          if !start > 0 then
            start := beginning_of_line ta (!start - 1)
        done;
        Some (!start, snd current)
    | Vim.Down -> Some (vim_counted_lines ta (count + 1))
    | _ -> None
  in
  match range with
  | Some (s, e) when s < e -> Some (s, e)
  | _ -> None

(* One counted motion step on the live cursor; the caller
   restores cursor/preferred column (target_for_motion). *)
let step_motion ta motion lines ~measure =
  match motion with
  | Vim.Left ->
      set_cursor ta
        (max (beginning_of_current_line ta)
           (prev_atomic_boundary ta ta.Core.cursor_pos))
  | Vim.Right -> move_cursor_right ta
  | Vim.Up -> move_cursor_up ta lines ~measure
  | Vim.Down -> move_cursor_down ta lines ~measure
  | Vim.WordForward -> set_cursor ta (beginning_of_next_word ta)
  | Vim.WordBackward -> set_cursor ta (beginning_of_previous_word ta)
  | Vim.WordEnd -> set_cursor ta (vim_word_end_exclusive ta)
  | Vim.LineStart -> set_cursor ta (beginning_of_current_line ta)
  | Vim.LineEnd -> set_cursor ta (end_of_current_line ta)

let move_vim_counted ta motion count lines ~measure =
  if motion = Vim.LineEnd then begin
    if count > 1 then
      ta.Core.cursor_pos <- snd (vim_counted_lines ta (count - 1));
    ta.Core.cursor_pos <- vim_line_end_cursor ta
  end
  else
    let limit = min count (text_len ta + 1) in
    let rec go remaining =
      if remaining > 0 then begin
        let before = ta.Core.cursor_pos in
        step_motion ta motion lines ~measure;
        (* Horizontal motions stay on the logical line. *)
        (match motion with
         | Vim.Left ->
             ta.Core.cursor_pos <-
               max (beginning_of_line ta before) ta.Core.cursor_pos
         | Vim.Right ->
             ta.Core.cursor_pos <-
               min (vim_line_end_cursor ta) ta.Core.cursor_pos
         | _ -> ());
        if ta.Core.cursor_pos <> before then go (remaining - 1)
      end
    in
    go limit

let target_for_motion ta motion count lines ~measure =
  let original_cursor = ta.Core.cursor_pos in
  let original_preferred = ta.Core.preferred_col in
  let target =
    if count > 1 then
      if motion = Vim.Right then begin
        let line_end = end_of_current_line ta in
        for _ = 1 to min count (text_len ta) do
          set_cursor ta
            (min line_end
               (next_atomic_boundary ta ta.Core.cursor_pos))
        done;
        ta.Core.cursor_pos
      end
      else if motion = Vim.WordForward then begin
        move_vim_counted ta motion (count - 1) lines ~measure;
        min (beginning_of_next_word ta) (end_of_current_line ta)
      end
      else begin
        move_vim_counted ta motion count lines ~measure;
        if motion = Vim.LineEnd then end_of_current_line ta
        else if motion = Vim.WordEnd then
          min (text_len ta) (next_atomic_boundary ta ta.Core.cursor_pos)
        else ta.Core.cursor_pos
      end
    else begin
      step_motion ta motion lines ~measure;
      ta.Core.cursor_pos
    end
  in
  ta.Core.cursor_pos <- original_cursor;
  ta.Core.preferred_col <- original_preferred;
  target

let range_for_motion ta target count lines ~measure =
  match target with
  | Line -> Some (vim_counted_lines ta count)
  | Motion (Vim.Up | Vim.Down as motion) ->
      linewise_range_for_vertical_motion ta motion count
  | Motion motion ->
      let start = ta.Core.cursor_pos in
      let target = target_for_motion ta motion count lines ~measure in
      if start = target then None
      else Some (min start target, max start target)
  | Character | Line_end | Search | Text_object _ | Find
  | Buffer_jump ->
      None

let apply_vim_operator_to_range ta op range =
  match op with
  | Delete -> kill_range ta range
  | Yank -> yank_range ta range
  | Change ->
      kill_range ta range;
      ta.Core.vim_mode <- Core.Insert

let apply_vim_operator ta op target count lines ~measure =
  if count = 1 && target = Line then begin
    (match op with
     | Delete -> kill_current_line ta
     | Yank -> yank_line_range ta (current_line_range_with_newline ta)
     | Change ->
         kill_line_range ta
           (beginning_of_current_line ta, end_of_current_line ta);
         ta.Core.vim_mode <- Core.Insert);
    true
  end
  else if op = Change && target = Motion Vim.WordForward then begin
    let destination =
      if
        ta.Core.cursor_pos < text_len ta
        && not (is_ws ta.Core.text.[ta.Core.cursor_pos])
      then begin
        let end_ = ref ta.Core.cursor_pos in
        for _ = 1 to min count (text_len ta + 1) do
          let next = end_of_next_word_from ta !end_ in
          if next <> !end_ then end_ := next
        done;
        !end_
      end
      else if count = 1 then
        min (beginning_of_next_word ta) (end_of_current_line ta)
      else target_for_motion ta Vim.WordForward count lines ~measure
    in
    if destination > ta.Core.cursor_pos then
      apply_vim_operator_to_range ta op (ta.Core.cursor_pos, destination)
    else ta.Core.vim_mode <- Core.Insert;
    true
  end
  else
    let vertical =
      match target with
      | Motion (Vim.Up | Vim.Down) -> true
      | _ -> false
    in
    if
      op = Change && vertical
      && ((target = Motion Vim.Up && beginning_of_current_line ta = 0)
          || (target = Motion Vim.Down
              && end_of_current_line ta = text_len ta))
    then false
    else
      match range_for_motion ta target count lines ~measure with
      | None ->
          if op = Change && target = Motion Vim.LineEnd then
            ta.Core.vim_mode <- Core.Insert;
          true
      | Some ((s, e) as range) ->
          if vertical || target = Line then begin
            let selected_final_empty =
              e = text_len ta
              && (if target = Motion Vim.Up then
                    ta.Core.cursor_pos = text_len ta
                  else
                    count
                    + (if target = Motion Vim.Down then 1 else 0)
                    > (let rec count_nl i acc =
                         if i >= e then acc
                         else
                           count_nl (i + 1)
                             (acc
                              + if ta.Core.text.[i] = '\n' then 1
                                else 0)
                       in
                       count_nl s 0))
            in
            let append_final_empty =
              selected_final_empty && s < e
              && ta.Core.text.[e - 1] = '\n'
            in
            (match op with
             | Yank -> yank_line_range ta range
             | Delete -> kill_line_range ta range
             | Change ->
                 yank_range_with_kind ta range Core.Linewise;
                 let e' =
                   if
                     e > s && ta.Core.text.[e - 1] = '\n'
                     && not selected_final_empty
                   then e - 1
                   else e
                 in
                 replace_range_raw ta
                   (expand_range_to_element_boundaries ta (s, e')) "";
                 Core.enter_vim_insert_mode ta);
            if append_final_empty then
              ta.Core.kill_buffer <- ta.Core.kill_buffer ^ "\n"
          end
          else apply_vim_operator_to_range ta op range;
          true

let yank_vim_lines ta count lines ~measure =
  ignore (apply_vim_operator ta Yank Line count lines ~measure)

(* ---- key routing ---- *)

type key_event = {
  code : string; (* "char:a", "esc", "backspace", ... *)
  modifiers : string list;
  kind : [ `Press | `Repeat | `Release ];
}

let is_altgr modifiers =
  List.mem "alt" modifiers && List.mem "control" modifiers

type editor_keymap = {
  insert_newline : key_event -> bool;
  delete_backward_word : key_event -> bool;
  delete_backward : key_event -> bool;
  delete_forward_word : key_event -> bool;
  delete_forward : key_event -> bool;
  kill_line_start : key_event -> bool;
  kill_whole_line : key_event -> bool;
  kill_line_end : key_event -> bool;
  yank : key_event -> bool;
  move_word_left : key_event -> bool;
  move_word_right : key_event -> bool;
  move_left : key_event -> bool;
  move_right : key_event -> bool;
  move_up : key_event -> bool;
  move_down : key_event -> bool;
  move_line_start : key_event -> bool;
  move_line_end : key_event -> bool;
}

type vim_action =
  | Delete_backward_word
  | Delete_backward
  | Delete_forward_word
  | Delete_forward
  | Kill_line_start
  | Kill_line
  | Kill_line_end
  | Yank_snapshot of register_snapshot
  | Restore_replaced_character
  | Move_word_left
  | Move_word_right
  | Move_left
  | Move_right
  | Move_up
  | Move_down
  | Move_line_start of bool
  | Move_line_end of bool

(* Host applies the classified action (undo recording,
   replace recovery live there); returns whether it did. *)
let input_with_keymap ta event keymap ~apply_action ~lines ~measure
    ~end_mouse_drag =
  end_mouse_drag ();
  let char_of_event =
    if String.length event.code > 5
       && String.sub event.code 0 5 = "char:"
    then Some (String.sub event.code 5 (String.length event.code - 5))
    else None
  in
  if keymap.insert_newline event then begin
    if not ta.Core.single_line then
      Core.insert_str_at ta ta.Core.cursor_pos "\n"
  end
  else if keymap.delete_backward_word event then
    ignore (apply_action Delete_backward_word)
  else if
    (match char_of_event with
     | Some _ -> is_altgr event.modifiers
     | None -> false)
  then
    (* Windows AltGr: preserve the typed character. *)
    Core.insert_str_at ta ta.Core.cursor_pos
      (Option.get char_of_event)
  else if keymap.delete_backward event then
    ignore (apply_action Delete_backward)
  else if keymap.delete_forward_word event then
    ignore (apply_action Delete_forward_word)
  else if keymap.delete_forward event then
    ignore (apply_action Delete_forward)
  else if keymap.kill_line_start event then
    ignore (apply_action Kill_line_start)
  else if keymap.kill_whole_line event then
    ignore (apply_action Kill_line)
  else if keymap.kill_line_end event then
    ignore (apply_action Kill_line_end)
  else if keymap.yank event then
    ignore
      (apply_action
         (Yank_snapshot
            { text = ta.Core.kill_buffer;
              elements = ta.Core.register_elements.Core.elements }))
  else if keymap.move_word_left event then
    ignore (apply_action Move_word_left)
  else if keymap.move_word_right event then
    ignore (apply_action Move_word_right)
  else if keymap.move_left event then ignore (apply_action Move_left)
  else if keymap.move_right event then
    ignore (apply_action Move_right)
  else if keymap.move_up event then ignore (apply_action Move_up)
  else if keymap.move_down event then ignore (apply_action Move_down)
  else if keymap.move_line_start event then
    ignore
      (apply_action
         (Move_line_start
            (event.code = "char:a"
             && event.modifiers = [ "control" ])))
  else if keymap.move_line_end event then
    ignore
      (apply_action
         (Move_line_end
            (event.code = "char:e"
             && event.modifiers = [ "control" ])))
  else begin
    (match char_of_event with
     | Some text
       when event.modifiers = [] || event.modifiers = [ "shift" ] ->
         if
           not
             (String.length text = 1
              && Char.code text.[0] < 0x20)
         then Core.insert_str_at ta ta.Core.cursor_pos text
     | _ -> ());
    ignore lines;
    ignore measure
  end;
  ta.Core.mouse_selection <- None

type vim_pending =
  | Pending_none
  | Pending_operator of vim_operator
  | Pending_text_object of vim_operator * Vim.vim_text_object_scope
  | Pending_replace
  | Pending_find

type vim_session = {
  mutable pending : vim_pending;
  counts : Vim.vim_counts;
  mutable last_click : (int * int) option;
  mutable replaying : bool;
}

let vim_session_default () =
  { pending = Pending_none; counts = Vim.vim_counts_default ();
    last_click = None; replaying = false }

let is_delete_backward_key keymap event = keymap.delete_backward event

let leave_vim_insert_mode ta =
  ta.Core.mouse_selection <- None;
  let bol = beginning_of_current_line ta in
  if ta.Core.cursor_pos > bol then
    ta.Core.cursor_pos <-
      max bol (prev_atomic_boundary ta ta.Core.cursor_pos);
  Core.enter_vim_normal_mode ta

type vim_normal_keymap = {
  enter_insert : key_event -> bool;
  append_after_cursor : key_event -> bool;
  append_line_end : key_event -> bool;
  insert_line_start : key_event -> bool;
  open_line_below : key_event -> bool;
  open_line_above : key_event -> bool;
  delete_char : key_event -> bool;
  substitute_char : key_event -> bool;
  delete_to_line_end : key_event -> bool;
  change_to_line_end : key_event -> bool;
  yank_line : key_event -> bool;
  delete_char_backward : key_event -> bool;
  substitute_line : key_event -> bool;
  paste_before : key_event -> bool;
  paste_after : key_event -> bool;
  start_delete_operator : key_event -> bool;
  start_yank_operator : key_event -> bool;
  start_change_operator : key_event -> bool;
  cancel_operator : key_event -> bool;
}

type vim_insert_position =
  | At_cursor | After_cursor | Line_end_pos | Line_start_pos
  | Open_below | Open_above

type vim_edit =
  | Insert_at of vim_insert_position
  | Delete_target of vim_edit_target
  | Change_target of vim_edit_target
  | Paste_before
  | Paste_after

(* Normal-mode routing in upstream order; motions and
   extra commands are host-classified. *)
let handle_vim_normal ta session event keymap ~motion_of_event
    ~start_edit ~extra_command ~cancel_search ~now_ms ~lines ~measure =
  match session.pending with
  | Pending_operator _ | Pending_text_object _ | Pending_replace
  | Pending_find ->
      (* Dispatched by handle_vim_input before this point. *)
      ()
  | Pending_none ->
      let count = Vim.counts_value session.counts ~now_ms in
      if keymap.enter_insert event then
        start_edit (Insert_at At_cursor)
      else if keymap.append_after_cursor event then
        start_edit (Insert_at After_cursor)
      else if keymap.append_line_end event then
        start_edit (Insert_at Line_end_pos)
      else if keymap.insert_line_start event then
        start_edit (Insert_at Line_start_pos)
      else if keymap.open_line_below event then begin
        if not ta.Core.single_line then
          start_edit (Insert_at Open_below)
      end
      else if keymap.open_line_above event then begin
        if not ta.Core.single_line then
          start_edit (Insert_at Open_above)
      end
      else
        (match motion_of_event event with
         | Some motion -> move_vim_counted ta motion count lines ~measure
         | None ->
             if keymap.delete_char event then
               start_edit (Delete_target Character)
             else if keymap.substitute_char event then
               start_edit (Change_target Character)
             else if keymap.delete_to_line_end event then
               start_edit (Delete_target Line_end)
             else if keymap.change_to_line_end event then
               start_edit (Change_target Line_end)
             else if keymap.yank_line event then
               yank_vim_lines ta count lines ~measure
             else if keymap.delete_char_backward event then
               start_edit (Delete_target (Motion Vim.Left))
             else if keymap.substitute_line event then
               start_edit (Change_target Line)
             else if keymap.paste_before event then
               start_edit Paste_before
             else if keymap.paste_after event then
               start_edit Paste_after
             else if keymap.start_delete_operator event then
               session.pending <- Pending_operator Delete
             else if keymap.start_yank_operator event then
               session.pending <- Pending_operator Yank
             else if keymap.start_change_operator event then
               session.pending <- Pending_operator Change
             else if keymap.cancel_operator event then begin
               session.pending <- Pending_none;
               cancel_search ()
             end
             else extra_command event)

type vim_operator_keymap = {
  delete_line : key_event -> bool;
  yank_line_op : key_event -> bool;
  cancel : key_event -> bool;
  motion_left : key_event -> bool;
  motion_right : key_event -> bool;
  motion_down : key_event -> bool;
  motion_up : key_event -> bool;
  motion_word_forward : key_event -> bool;
  motion_word_backward : key_event -> bool;
  motion_word_end : key_event -> bool;
  motion_line_start : key_event -> bool;
  motion_line_end : key_event -> bool;
}

let vim_motion_for_event keymap event =
  if keymap.motion_left event then Some Vim.Left
  else if keymap.motion_right event then Some Vim.Right
  else if keymap.motion_down event then Some Vim.Down
  else if keymap.motion_up event then Some Vim.Up
  else if keymap.motion_word_forward event then Some Vim.WordForward
  else if keymap.motion_word_backward event then
    Some Vim.WordBackward
  else if keymap.motion_word_end event then Some Vim.WordEnd
  else if keymap.motion_line_start event then Some Vim.LineStart
  else if keymap.motion_line_end event then Some Vim.LineEnd
  else None

let handle_vim_operator ta session op event ~operator_keymap
    ~normal_keymap ~scope_of_event ~start_edit ~operator_command
    ~now_ms ~lines ~measure =
  let count = Vim.counts_value session.counts ~now_ms in
  if op = Delete && operator_keymap.delete_line event then begin
    start_edit (Delete_target Line);
    true
  end
  else if op = Yank && operator_keymap.yank_line_op event then begin
    yank_vim_lines ta count lines ~measure;
    true
  end
  else if operator_keymap.cancel event then true
  else
    match scope_of_event event with
    | Some scope ->
        session.pending <- Pending_text_object (op, scope);
        true
    | None -> (
        match vim_motion_for_event operator_keymap event with
        | Some motion ->
            (match op with
             | Delete -> start_edit (Delete_target (Motion motion))
             | Change -> start_edit (Change_target (Motion motion))
             | Yank ->
                 ignore
                   (apply_vim_operator ta op (Motion motion) count
                      lines ~measure));
            true
        | None ->
            if
              op = Change
              && normal_keymap.start_change_operator event
            then begin
              start_edit (Change_target Line);
              true
            end
            else operator_command op event)

let handle_vim_text_object ta session op scope event ~cancel
    ~object_of_event ~start_edit ~lines:_ ~measure:_ =
  if cancel event then true
  else
    match object_of_event event with
    | None -> false
    | Some object_ ->
        (match op with
         | Delete -> start_edit (Delete_target (Text_object (scope, object_)))
         | Change -> start_edit (Change_target (Text_object (scope, object_)))
         | Yank ->
             let buf =
               { Vim.text = ta.Core.text;
                 cursor_pos = ta.Core.cursor_pos;
                 elements = List.map snd ta.Core.elements }
             in
             (match Vim.text_object_range buf object_ scope with
              | Some range -> apply_vim_operator_to_range ta op range
              | None -> ()));
        ignore session;
        true

let handle_vim_insert ta event keymap ~apply_action ~lines ~measure
    ~end_mouse_drag ~mouse_selection_range =
  if event.code = "esc" then leave_vim_insert_mode ta
  else if
    Core.is_vim_replace_mode ta
    && mouse_selection_range = None
    && is_delete_backward_key keymap event
    && apply_action Restore_replaced_character
  then ()
  else
    input_with_keymap ta event keymap ~apply_action ~lines ~measure
      ~end_mouse_drag

(* Top vim routing: count consumption, search keys, then
   mode dispatch; operator-pending transitions start /
   reset counts, insert->normal finishes the change. *)
let handle_vim_input ta session event ~consume_count ~handle_search
    ~query_open ~dispatch_insert ~dispatch_normal
    ~dispatch_operator ~dispatch_text_object ~dispatch_pending
    ~finish_pending_change ~now_ms =
  if consume_count event then ()
  else if handle_search event then begin
    if not (query_open ()) then
      session.counts.Vim.digits <- 0;
    session.counts.Vim.operator <- 0
  end
  else begin
    let was_pending = session.pending <> Pending_none in
    let prior_mode = ta.Core.vim_mode in
    (match session.pending with
     | Pending_operator op ->
         session.pending <- Pending_none;
         dispatch_operator op event
     | Pending_text_object (op, scope) ->
         session.pending <- Pending_none;
         dispatch_text_object op scope event
     | (Pending_replace | Pending_find) as pending ->
         session.pending <- Pending_none;
         dispatch_pending pending event
     | Pending_none ->
         (match ta.Core.vim_mode with
          | Core.Insert | Core.Replace -> dispatch_insert event
          | Core.Normal -> dispatch_normal event));
    (match session.pending with
     | Pending_operator _ when not was_pending ->
         Vim.start_operator session.counts ~now_ms
     | Pending_none ->
         session.counts.Vim.digits <- 0;
         session.counts.Vim.operator <- 0;
         session.counts.Vim.expires <- None
     | _ -> ());
    if
      (prior_mode = Core.Insert || prior_mode = Core.Replace)
      && ta.Core.vim_mode = Core.Normal
    then finish_pending_change ()
  end

(* ---- render plans ---- *)

type cell_write = {
  row : int;
  x : int;
  text : string;
  style : string; (* base | element | highlight | selection | mask *)
}

(* Visible rows for a state, updating its scroll. *)
let visible_rows ta area lines (state : Core.textarea_state) =
  state.Core.scroll <- effective_scroll ta area lines state;
  ( state.Core.scroll,
    min (List.length lines) (state.Core.scroll + area.height) )

let render_lines_plan ta area lines (first, last) ~measure
    ~visible_prefix ~highlights ~selection =
  let writes = ref [] in
  for idx = first to last - 1 do
    let row = idx - first in
    let s, e = List.nth lines idx in
    let visible =
      visible_prefix (String.sub ta.Core.text s (max 0 (e - 1 - s)))
        area.width
    in
    let line_end = s + String.length visible in
    writes :=
      { row; x = area.x; text = Core.text_for_display visible;
        style = "base" }
      :: !writes;
    (* Selection takes precedence: overlays paint in
       element, highlight, selection order. *)
    let overlays =
      List.map (fun (_, r) -> (r, "element")) ta.Core.elements
      @ List.map (fun (r, _) -> (r, "highlight")) highlights
      @ (match selection with
         | Some r -> [ (r, "selection") ]
         | None -> [])
    in
    List.iter
      (fun ((os, oe), style) ->
        let overlap_start = max os s in
        let overlap_end = min oe line_end in
        if overlap_start < overlap_end then begin
          let x_off =
            measure (String.sub ta.Core.text s (overlap_start - s))
          in
          if x_off < area.width then
            writes :=
              { row; x = area.x + x_off;
                text =
                  Core.text_for_display
                    (String.sub ta.Core.text overlap_start
                       (overlap_end - overlap_start));
                style }
              :: !writes
        end)
      overlays
  done;
  List.rev !writes

let render_ref_styled_with_highlights ta area lines state ~measure
    ~visible_prefix ~highlights ~selection =
  let visible = visible_rows ta area lines state in
  render_lines_plan ta area lines visible ~measure ~visible_prefix
    ~highlights ~selection

let render_lines_masked ta area lines (first, last) ~visible_prefix
    ~measure mask_char =
  let writes = ref [] in
  for idx = first to last - 1 do
    let row = idx - first in
    let s, e = List.nth lines idx in
    let visible =
      visible_prefix (String.sub ta.Core.text s (max 0 (e - 1 - s)))
        area.width
    in
    (* Width-preserving mask: one mask glyph per column. *)
    let masked = String.make (measure visible) mask_char in
    writes :=
      { row; x = area.x; text = masked; style = "mask" } :: !writes
  done;
  List.rev !writes

let render_ref_masked ta area lines state ~visible_prefix ~measure
    mask_char =
  let visible = visible_rows ta area lines state in
  render_lines_masked ta area lines visible ~visible_prefix ~measure
    mask_char
