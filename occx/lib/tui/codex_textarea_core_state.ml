(* Textarea core state: buffer replacement, vim mode
   routing, edit targets, single-line filtering, the
   atomic-element register and pending-image anchors.
   Upstream: bottom_pane/textarea.rs lines 86-520 (26
   residual declarations), textarea/editing.rs (3),
   single_line.rs (3), register.rs (4), paste_anchor.rs
   (6) at 52baeae.  The kill buffer survives full-buffer
   replacement; revisions wrap.  ococ overlap:
   lib/tui_input.ml editor kernel shape. *)

let word_separators = "`~!@#$%^&*()-=+[{]}\\|;:'\",.<>/?"
let is_word_separator c = String.contains word_separators c

let split_word_pieces run =
  Codex_textarea_vim_objects.split_word_pieces run

(* Tabs render one column wide; byte ranges still index
   the original text because tab and space are one byte. *)
let text_for_display text =
  if String.contains text '\t' then
    String.map (fun c -> if c = '\t' then ' ' else c) text
  else text

type text_element_snapshot = {
  id : int;
  range : int * int;
  text : string;
}

type wrap_cache = {
  width : int;
  lines : (int * int) list;
  hyperlinks_ready : bool;
}

type textarea_state = {
  mutable scroll : int;
  mutable manual_cursor : int option;
}

let follow_cursor state = state.manual_cursor <- None

type kill_buffer_kind = Characterwise | Linewise

type kill_buffer_snapshot = {
  literal_slash : int option;
  text : string;
  kind : kill_buffer_kind;
  elements : text_element_snapshot list;
}

type vim_mode = Normal | Insert | Replace

type vim_pending =
  | Pending_none
  | Pending_operator
  | Pending_text_object
  | Pending_replace
  | Pending_find

type keymap_context =
  | Editor | VimNormal | VimOperator | VimTextObject

type edit_target = { range : int * int }

let edit_target_start target = fst target.range
let replaces_text target = fst target.range <> snd target.range

type paste_anchor = {
  cancel_id : int;
  mutable anchor_range : int * int;
  mutable cancelled : bool;
}

type register_event =
  | Copied of text_element_snapshot list
  | Pasted of text_element_snapshot list * (int * int) list

type register_elements = {
  mutable elements : text_element_snapshot list;
  mutable event : register_event option;
}

type t = {
  mutable paste_anchor : paste_anchor option;
  mutable literal_slash : int option;
  mutable prefix_insertion_revision : int;
  mutable text_revision : int;
  mutable text : string;
  mutable single_line : bool;
  mutable cursor_pos : int;
  mutable mouse_selection : (int * int) option;
  mutable wrap_cache : wrap_cache option;
  mutable preferred_col : int option;
  mutable elements : (int * (int * int)) list; (* id, range *)
  mutable next_element_id : int;
  mutable kill_buffer : string;
  mutable kill_buffer_kind : kill_buffer_kind;
  mutable kill_buffer_literal_slash : int option;
  register_elements : register_elements;
  mutable vim_enabled : bool;
  mutable vim_mode : vim_mode;
  mutable vim_pending : vim_pending;
  mutable vim_query_open : bool;
  mutable vim_count_active : bool;
  mutable vim_search_enabled : bool;
  mutable keep_vim_undo_step : bool;
  mutable keymap_id : int;
  mutable ambiguous_wide : bool;
}

let with_keymap ~keymap_id ~ambiguous_wide =
  { paste_anchor = None; literal_slash = None;
    prefix_insertion_revision = 0; text_revision = 0;
    text = ""; single_line = false; cursor_pos = 0;
    mouse_selection = None; wrap_cache = None;
    preferred_col = None; elements = []; next_element_id = 1;
    kill_buffer = ""; kill_buffer_kind = Characterwise;
    kill_buffer_literal_slash = None;
    register_elements = { elements = []; event = None };
    vim_enabled = false; vim_mode = Insert;
    vim_pending = Pending_none; vim_query_open = false;
    vim_count_active = false; vim_search_enabled = false;
    keep_vim_undo_step = false; keymap_id; ambiguous_wide }

let new_textarea () = with_keymap ~keymap_id:0 ~ambiguous_wide:false

let new_single_line () =
  let ta = new_textarea () in
  ta.single_line <- true;
  ta

(* Single-line editing strips CR and turns LF into space. *)
let filter_line_breaks ta text =
  if ta.single_line && (String.contains text '\r' || String.contains text '\n')
  then
    let buf = Buffer.create (String.length text) in
    String.iter
      (fun c ->
        if c = '\r' then ()
        else if c = '\n' then Buffer.add_char buf ' '
        else Buffer.add_char buf c)
      text;
    Buffer.contents buf
  else text

let is_continuation_byte c =
  let code = Char.code c in
  code >= 0x80 && code < 0xc0

let clamp_pos_to_char_boundary ta pos =
  let n = String.length ta.text in
  let pos = max 0 (min n pos) in
  let rec go i =
    if i > 0 && i < n && is_continuation_byte ta.text.[i] then go (i - 1)
    else i
  in
  go pos

let clamp_pos_to_nearest_boundary ta pos =
  let down = clamp_pos_to_char_boundary ta pos in
  let n = String.length ta.text in
  let rec up i =
    if i < n && is_continuation_byte ta.text.[i] then up (i + 1) else i
  in
  let up = up (max 0 (min n pos)) in
  if pos - down <= up - pos then down else up

let alloc_element_id ta =
  let id = ta.next_element_id in
  ta.next_element_id <- id + 1;
  id

let add_element_range ta (s, e) =
  if s >= e || e > String.length ta.text then None
  else if
    List.exists
      (fun (_, (es, ee)) -> s < ee && es < e)
      ta.elements
  then None
  else
    let id = alloc_element_id ta in
    ta.elements <-
      List.sort
        (fun (_, a) (_, b) -> compare (fst a) (fst b))
        ((id, (s, e)) :: ta.elements);
    Some id

let element_id_for_exact_range ta range =
  List.find_map
    (fun (id, r) -> if r = range then Some id else None)
    ta.elements

let expand_range_to_element_boundaries ta (s, e) =
  List.fold_left
    (fun (s, e) (_, (es, ee)) ->
      if es < e && s < ee then (min s es, max e ee) else (s, e))
    (s, e) ta.elements

let clamp_pos_for_insertion ta pos =
  let pos = clamp_pos_to_char_boundary ta pos in
  match
    List.find_opt (fun (_, (s, e)) -> s < pos && pos < e) ta.elements
  with
  | Some (_, (s, _)) -> s
  | None -> pos

(* Full-buffer replacement: kill buffer survives, derived
   state (wrap cache, preferred column, pending vim,
   search, paste anchor, literal slash) resets. *)
let set_text_inner ta text elements =
  ta.paste_anchor <- None;
  ta.literal_slash <- None;
  let text = filter_line_breaks ta text in
  ta.mouse_selection <- None;
  ta.text_revision <- ta.text_revision + 1;
  ta.text <- text;
  ta.cursor_pos <- max 0 (min (String.length text) ta.cursor_pos);
  ta.elements <- [];
  (match elements with
   | None -> ()
   | Some ranges ->
       List.iter
         (fun (s, e) ->
           let s =
             clamp_pos_to_char_boundary ta (min s (String.length text))
           in
           let e =
             clamp_pos_to_char_boundary ta (min e (String.length text))
           in
           if s < e then
             let id = alloc_element_id ta in
             ta.elements <- (id, (s, e)) :: ta.elements)
         ranges;
       ta.elements <-
         List.sort
           (fun (_, a) (_, b) -> compare (fst a) (fst b))
           ta.elements);
  ta.cursor_pos <- clamp_pos_to_nearest_boundary ta ta.cursor_pos;
  ta.wrap_cache <- None;
  ta.preferred_col <- None;
  ta.vim_pending <- Pending_none;
  ta.vim_query_open <- false;
  ta.vim_count_active <- false

let set_text_clearing_elements ta text = set_text_inner ta text None

let set_text_with_elements ta text elements =
  set_text_inner ta text (Some elements)

let set_keymap_bindings ta keymap_id = ta.keymap_id <- keymap_id

let set_vim_enabled ta enabled =
  ta.vim_enabled <- enabled;
  ta.vim_pending <- Pending_none;
  ta.vim_query_open <- false;
  ta.vim_count_active <- false;
  ta.vim_mode <- if enabled then Normal else Insert

let is_vim_enabled ta = ta.vim_enabled
let is_vim_normal_mode ta = ta.vim_enabled && ta.vim_mode = Normal
let is_vim_replace_mode ta = ta.vim_enabled && ta.vim_mode = Replace

let prev_atomic_boundary ta pos =
  match List.find_opt (fun (_, (s, e)) -> s < pos && pos <= e) ta.elements with
  | Some (_, (s, _)) -> s
  | None ->
      if pos <= 0 then 0
      else clamp_pos_to_char_boundary ta (pos - 1)

let next_atomic_boundary ta pos =
  match List.find_opt (fun (_, (s, e)) -> s <= pos && pos < e) ta.elements with
  | Some (_, (_, e)) -> e
  | None ->
      let n = String.length ta.text in
      if pos >= n then n
      else
        let rec go i =
          if i < n && is_continuation_byte ta.text.[i] then go (i + 1)
          else i
        in
        go (pos + 1)

let vim_normal_end_cursor ta =
  if ta.text = "" then 0
  else prev_atomic_boundary ta (String.length ta.text)

let is_vim_operator_pending ta =
  ta.vim_query_open || ta.vim_count_active
  || ta.vim_pending <> Pending_none

let keymap_context ta =
  if
    (not ta.vim_enabled)
    || ta.vim_mode = Insert || ta.vim_mode = Replace
    || ta.vim_query_open
  then Editor
  else
    match ta.vim_pending with
    | Pending_none -> VimNormal
    | Pending_replace | Pending_find -> Editor
    | Pending_operator -> VimOperator
    | Pending_text_object -> VimTextObject

let enter_vim_insert_mode ta =
  if ta.vim_enabled then begin
    ta.vim_count_active <- false;
    ta.vim_mode <- Insert;
    ta.vim_pending <- Pending_none;
    ta.vim_query_open <- false
  end

let enter_vim_normal_mode ta =
  if ta.vim_enabled then begin
    ta.vim_count_active <- false;
    ta.vim_mode <- Normal;
    ta.vim_pending <- Pending_none;
    ta.vim_query_open <- false;
    ta.preferred_col <- None
  end

let allows_paste_burst ta =
  (not ta.vim_enabled) || ta.vim_mode = Insert || ta.vim_mode = Replace

let uses_vim_insert_cursor ta = ta.vim_enabled && ta.vim_mode = Insert

let should_handle_vim_insert_escape ta ~is_esc ~modifiers_none ~press_or_repeat =
  ta.vim_enabled
  && (ta.vim_mode = Insert || ta.vim_mode = Replace
      || is_vim_operator_pending ta)
  && is_esc && modifiers_none && press_or_repeat

let vim_mode_label ta =
  if not ta.vim_enabled then None
  else
    Some
      (match ta.vim_mode with
       | Normal -> "Normal" | Insert -> "Insert" | Replace -> "Replace")

(* (label, colour name) as upstream: NORMAL magenta,
   INSERT green, REPLACE cyan. *)
let vim_mode_indicator_span ta =
  if not ta.vim_enabled then None
  else
    Some
      (match ta.vim_mode with
       | Normal -> ("NORMAL", "magenta")
       | Insert -> ("INSERT", "green")
       | Replace -> ("REPLACE", "cyan"))

let text_revision ta = ta.text_revision
let prefix_insertion_revision ta = ta.prefix_insertion_revision

(* Anchor shifting shared by paste anchors and the literal
   slash: an edit ending at or before the tracked start
   shifts it; an edit starting at/after the tracked end
   leaves it; overlap retires it (None). *)
let edit_offset (ts, te) (es, ee) inserted =
  if te <= es then Some 0
  else if ee <= ts then Some (inserted - (ee - es))
  else None

let edit_anchors ta range inserted =
  ta.literal_slash <-
    (match ta.literal_slash with
     | None -> None
     | Some slash ->
         Option.map
           (fun delta -> max 0 (slash + delta))
           (edit_offset (slash, slash + 1) range inserted));
  match ta.paste_anchor with
  | None -> ()
  | Some anchor -> (
      match edit_offset anchor.anchor_range range inserted with
      | Some delta ->
          anchor.anchor_range <-
            ( max 0 (fst anchor.anchor_range + delta),
              max 0 (snd anchor.anchor_range + delta) )
      | None -> ta.paste_anchor <- None)

let shift_elements_for_edit ta (es, ee) inserted =
  let delta = inserted - (ee - es) in
  ta.elements <-
    List.filter_map
      (fun (id, (s, e)) ->
        if e <= es then Some (id, (s, e))
        else if ee <= s then Some (id, (s + delta, e + delta))
        else None)
      ta.elements

let replace_range_raw ta (s, e) inserted_text =
  let inserted_text = filter_line_breaks ta inserted_text in
  let s = clamp_pos_to_char_boundary ta s in
  let e = clamp_pos_to_char_boundary ta (max s e) in
  edit_anchors ta (s, e) (String.length inserted_text);
  shift_elements_for_edit ta (s, e) (String.length inserted_text);
  ta.text <-
    String.sub ta.text 0 s ^ inserted_text
    ^ String.sub ta.text e (String.length ta.text - e);
  ta.text_revision <- ta.text_revision + 1;
  ta.wrap_cache <- None;
  ta.cursor_pos <- s + String.length inserted_text

let insert_str_at_with_prefix_policy ta pos text recognize_prefix =
  let text = filter_line_breaks ta text in
  ta.mouse_selection <- None;
  let pos = clamp_pos_for_insertion ta pos in
  if recognize_prefix && pos = 0 && text <> "" then
    ta.prefix_insertion_revision <- ta.prefix_insertion_revision + 1;
  if text <> "" then replace_range_raw ta (pos, pos) text
  else ta.cursor_pos <- pos

let insert_str_at ta pos text =
  insert_str_at_with_prefix_policy ta pos text true

let edit_target ta =
  let range =
    match ta.mouse_selection with
    | Some range -> expand_range_to_element_boundaries ta range
    | None ->
        let cursor = clamp_pos_for_insertion ta ta.cursor_pos in
        (cursor, cursor)
  in
  { range }

let insert_element_at_target ta target text =
  let text = filter_line_breaks ta text in
  let start = edit_target_start target in
  replace_range_raw ta target.range text;
  let end_ = start + String.length text in
  let id =
    match add_element_range ta (start, end_) with
    | Some id -> id
    | None -> alloc_element_id ta
  in
  ta.cursor_pos <- end_;
  id

(* Single-line viewport: keep the cursor grapheme visible,
   walk backwards while columns fit.  Widths are byte
   columns for ASCII; wide graphemes use [display_width]. *)
let single_line_viewport ta ~width ~display_width =
  let n = String.length ta.text in
  let cursor_width =
    if ta.cursor_pos >= n then 1
    else
      let next = next_atomic_boundary ta ta.cursor_pos in
      let w =
        display_width
          (String.sub ta.text ta.cursor_pos (next - ta.cursor_pos))
      in
      max 1 (min width w)
  in
  let budget = max 0 (width - cursor_width) in
  let rec go pos column start =
    if pos <= 0 then (start, column)
    else
      let prev = prev_atomic_boundary ta pos in
      let w = display_width (String.sub ta.text prev (pos - prev)) in
      if column + w > budget then (start, column)
      else go prev (column + w) prev
  in
  go ta.cursor_pos 0 ta.cursor_pos

(* ---- register.rs ---- *)

let text_element_snapshots ta =
  List.map
    (fun (id, (s, e)) ->
      ({ id; range = (s, e); text = String.sub ta.text s (e - s) } : text_element_snapshot))
    ta.elements

let register_copy ta (s, e) =
  let elements =
    text_element_snapshots ta
    |> List.filter (fun (el : text_element_snapshot) -> s <= fst el.range && snd el.range <= e)
    |> List.map (fun (el : text_element_snapshot) ->
           { el with range = (fst el.range - s, snd el.range - s) })
  in
  ta.register_elements.elements <- elements;
  ta.register_elements.event <- Some (Copied elements)

let paste_elements ta start (elements : text_element_snapshot list) =
  let ids =
    List.filter_map
      (fun (el : text_element_snapshot) ->
        let range = (start + fst el.range, start + snd el.range) in
        if
          snd range <= String.length ta.text
          && String.sub ta.text (fst range) (snd range - fst range)
             = el.text
        then
          Option.map (fun id -> (el.id, id)) (add_element_range ta range)
        else None)
      elements
  in
  if ids <> [] then
    ta.register_elements.event <- Some (Pasted (elements, ids));
  ids

let register_paste ta start =
  paste_elements ta start ta.register_elements.elements

(* ---- paste_anchor.rs ---- *)

let reserve_image_paste ta cancel_id =
  ta.paste_anchor <-
    Some
      { cancel_id; anchor_range = (edit_target ta).range;
        cancelled = false }

let pending_image_target ta =
  match ta.paste_anchor with
  | None -> None
  | Some anchor ->
      let range =
        expand_range_to_element_boundaries ta anchor.anchor_range
      in
      if (not anchor.cancelled) && range = anchor.anchor_range then
        Some { range }
      else None

(* Insert an image element at [target]; if the live edit
   target is disjoint, restore the newer caret/selection
   shifted by the insertion.  Returns the next target. *)
let insert_image_at ta target label =
  let end_ = edit_target_start target + String.length label in
  let current = edit_target ta in
  let delta =
    if current.range = target.range then None
    else edit_offset current.range target.range (String.length label)
  in
  let cursor = ta.cursor_pos in
  let selection = ta.mouse_selection in
  ignore (insert_element_at_target ta target label);
  (match delta with
   | Some delta ->
       ta.cursor_pos <- max 0 (cursor + delta);
       ta.mouse_selection <-
         Option.map
           (fun (s, e) ->
             ( (if s >= 0 then max 0 (s + delta) else s),
               max 0 (e + delta) ))
           selection
   | None -> ());
  { range = (end_, end_) }
