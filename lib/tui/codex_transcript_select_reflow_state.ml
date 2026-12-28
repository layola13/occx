(* Transcript select-mode / reflow / copy-reconstruction
   decision state (tui support round 8 line C).
   Upstream surfaces: transcript_view/select_mode_tests.rs,
   transcript_reflow.rs, transcript_view/
   markdown_element_copy_tests.rs, source_cell_tests.rs,
   turn_details_tests.rs.  Semantic 1:1 decision model:
   a grapheme document of entry rows, caret/mark motions,
   yank operator, find, table and markdown block marks,
   resize-reflow scheduling and copy payload rebuilding.
   Registered unwired gap: the live transcript loop does
   not yet delegate to this module (live-wired 0).
   Fail-open first: secret answers are masked, hidden
   task prompts never copy, unconfirmed copies keep the
   caret, passive mouse events never re-anchor. *)

(* ---- graphemes (UTF-8 codepoints, combining/ZWJ attach) ---- *)
let codepoints s =
  let n = String.length s in
  let rec go i acc =
    if i >= n then List.rev acc
    else
      let b = Char.code s.[i] in
      let len =
        if b < 0x80 then 1
        else if b < 0xE0 then 2
        else if b < 0xF0 then 3
        else 4
      in
      let len = min len (n - i) in
      let cp =
        if len = 1 then b
        else if len = 2 then ((b land 0x1F) lsl 6) lor (Char.code s.[i + 1] land 0x3F)
        else if len = 3 then
          ((b land 0x0F) lsl 12)
          lor ((Char.code s.[i + 1] land 0x3F) lsl 6)
          lor (Char.code s.[i + 2] land 0x3F)
        else
          ((b land 0x07) lsl 18)
          lor ((Char.code s.[i + 1] land 0x3F) lsl 12)
          lor ((Char.code s.[i + 2] land 0x3F) lsl 6)
          lor (Char.code s.[i + 3] land 0x3F)
      in
      go (i + len) ((cp, String.sub s i len) :: acc)
  in
  go 0 []
let is_combining cp =
  (cp >= 0x300 && cp <= 0x36F)
  || (cp >= 0xFE00 && cp <= 0xFE0F)
  || cp = 0x200D
let graphemes s =
  let rec go prev_zwj acc = function
    | [] -> List.rev acc
    | (cp, g) :: rest ->
        if (is_combining cp || prev_zwj) && acc <> [] then
          go (cp = 0x200D) ((List.hd acc ^ g) :: List.tl acc) rest
        else go (cp = 0x200D) (g :: acc) rest
  in
  go false [] (codepoints s)
let glen s = List.length (graphemes s)
let gsub s start len =
  graphemes s
  |> List.filteri (fun i _ -> i >= start && i < start + len)
  |> String.concat ""
let starts_with s prefix =
  let n = String.length prefix in
  String.length s >= n && String.sub s 0 n = prefix
let contains_sub s sub =
  let n = String.length s and m = String.length sub in
  let rec go i =
    i + m <= n && (String.sub s i m = sub || go (i + 1))
  in
  m = 0 || go 0
let split_lines s = String.split_on_char '\n' s
let trim_end s =
  let rec go i =
    if i > 0 && (s.[i - 1] = ' ' || s.[i - 1] = '\t') then go (i - 1)
    else i
  in
  String.sub s 0 (go (String.length s))

(* ---- document: entry rows flattened with separators ---- *)
type row = { entry : int; text : string }
type doc = {
  rows : row array;
  flat : string array; (* graphemes, "\n" separators between rows *)
  row_start : int array;
  row_of_pos : int array;
}
let doc_of_entries entries =
  let rows =
    List.concat
      (List.mapi
         (fun entry lines ->
           List.map (fun text -> { entry; text }) lines)
         entries)
    |> Array.of_list
  in
  let flat = ref [] in
  let row_start = Array.make (Array.length rows) 0 in
  Array.iteri
    (fun i r ->
      if i > 0 then flat := "\n" :: !flat;
      row_start.(i) <- List.length !flat;
      List.iter (fun g -> flat := g :: !flat) (graphemes r.text))
    rows;
  let flat = Array.of_list (List.rev !flat) in
  let row_of_pos = Array.make (Array.length flat) 0 in
  Array.iteri
    (fun i r ->
      let start = row_start.(i) in
      let stop =
        if i + 1 < Array.length rows then row_start.(i + 1)
        else Array.length flat
      in
      for p = start to stop - 1 do
        row_of_pos.(p) <- i
      done;
      ignore r)
    rows;
  { rows; flat; row_start; row_of_pos }
let row_count d = Array.length d.rows
let row_text d i = d.rows.(i).text
let row_len d i = glen d.rows.(i).text
let is_sep d p = p >= 0 && p < Array.length d.flat && d.flat.(p) = "\n"
let selectable d p =
  p >= 0 && p < Array.length d.flat && d.flat.(p) <> "\n"
let pos_row d p =
  if Array.length d.flat = 0 then 0
  else d.row_of_pos.(max 0 (min p (Array.length d.flat - 1)))
let pos_col d p = p - d.row_start.(pos_row d p)
let last_row_of_entry d i =
  i + 1 >= row_count d || d.rows.(i + 1).entry <> d.rows.(i).entry

(* Inclusive grapheme range text; a range of only a
   separator selects nothing. *)
let text_range d lo hi =
  if lo > hi || Array.length d.flat = 0 then None
  else
    let lo = max 0 lo and hi = min hi (Array.length d.flat - 1) in
    let buf = Buffer.create 32 in
    let any = ref false in
    for p = lo to hi do
      Buffer.add_string buf d.flat.(p);
      if d.flat.(p) <> "\n" then any := true
    done;
    if !any then Some (Buffer.contents buf) else None

(* Half-open range [lo, hi). *)
let text_range_excl d lo hi =
  if lo >= hi then Some "" else text_range d lo (hi - 1)

(* Logical line range: trailing separator included only
   when the last row is not the last row of its entry. *)
let line_range_text d lo hi =
  let lo = max 0 lo and hi = min hi (row_count d - 1) in
  if lo > hi then ""
  else
    let parts =
      List.init (hi - lo + 1) (fun k -> d.rows.(lo + k).text)
    in
    let body = String.concat "\n" parts in
    if hi + 1 < row_count d && not (last_row_of_entry d hi) then
      body ^ "\n"
    else body
let first_selectable d =
  let rec go p =
    if p >= Array.length d.flat then None
    else if selectable d p then Some p
    else go (p + 1)
  in
  go 0
let last_selectable d =
  let rec go p =
    if p < 0 then None
    else if selectable d p then Some p
    else go (p - 1)
  in
  go (Array.length d.flat - 1)
let next_selectable d p =
  let rec go q =
    if q >= Array.length d.flat then None
    else if selectable d q then Some q
    else go (q + 1)
  in
  go (p + 1)
let prev_selectable d p =
  let rec go q =
    if q < 0 then None
    else if selectable d q then Some q
    else go (q - 1)
  in
  go (p - 1)

(* ---- word motions ---- *)
let char_class g =
  if g = "\n" || g = " " || g = "\t" then `Space
  else
    let c = g.[0] in
    if
      (c >= 'a' && c <= 'z')
      || (c >= 'A' && c <= 'Z')
      || (c >= '0' && c <= '9')
      || c = '_'
      || Char.code c >= 0x80
    then `Word
    else `Punct
let word_forward d p =
  (* start of next word, or one past the last grapheme *)
  let n = Array.length d.flat in
  let cls = if p < n then char_class d.flat.(p) else `Space in
  let rec skip_same q =
    if q < n && char_class d.flat.(q) = cls && cls <> `Space then
      skip_same (q + 1)
    else q
  in
  let rec skip_space q =
    if q < n && char_class d.flat.(q) = `Space then skip_space (q + 1)
    else q
  in
  skip_space (skip_same p)
let word_end d p =
  let n = Array.length d.flat in
  let rec skip_space q =
    if q < n && char_class d.flat.(q) = `Space then skip_space (q + 1)
    else q
  in
  let start = skip_space (p + 1) in
  if start >= n then max p (n - 1)
  else
    let cls = char_class d.flat.(start) in
    let rec go q =
      if q + 1 < n && char_class d.flat.(q + 1) = cls then go (q + 1)
      else q
    in
    go start
let word_back d p =
  let rec skip_space q =
    if q >= 0 && char_class d.flat.(q) = `Space then skip_space (q - 1)
    else q
  in
  let start = skip_space (p - 1) in
  if start < 0 then 0
  else
    let cls = char_class d.flat.(start) in
    let rec go q =
      if q - 1 >= 0 && char_class d.flat.(q - 1) = cls then go (q - 1)
      else q
    in
    go start

(* ---- select-mode view ---- *)
type mark_kind = Char_mark | Line_mark
type action =
  | Changed
  | Noop
  | Copy of string
  | Copy_and_follow of string
  | Exit_select
  | Open_link of string
type history_state = Complete | Partial | Loading_beginning
type key =
  | Char_key of char
  | Enter_key
  | Esc_key
  | Left_key
  | Right_key
  | Up_key
  | Down_key
  | Home_key
  | End_key
  | Page_up_key
  | Page_down_key
  | Tab_key
  | Backtab_key
type key_kind = Press | Repeat | Release
type view = {
  mutable doc : doc;
  mutable in_select : bool;
  mutable caret : int option;
  mutable mark : (int * int * mark_kind) option; (* fixed, active *)
  mutable count : int option;
  mutable pending_yank : int option; (* operator count *)
  mutable preferred_col : int option;
  mutable height : int;
  mutable scroll : int; (* first visible row *)
  mutable links : (int * int * int * string) list;
  (* row, start col, end col, url *)
  mutable history : history_state;
  mutable find_query : string;
  mutable last_find : string;
  mutable find_saved : (int option * (int * int * mark_kind) option * int) option;
  mutable pinned_expanded : string option;
  mutable copy_pending_id : int option;
  mutable mark_markdown_key : char;
  mutable page_down_key : char option;
  mutable page_up_key : char option;
  mutable absorbed_keys : char list; (* configured pager keys *)
  mutable yank_to_beginning : bool;
  mutable reading : bool;
}
let make_view ?(height = 6) entries =
  let doc = doc_of_entries entries in
  {
    doc;
    in_select = false;
    caret = None;
    mark = None;
    count = None;
    pending_yank = None;
    preferred_col = None;
    height;
    scroll = max 0 (row_count doc - height);
    links = [];
    history = Complete;
    find_query = "";
    last_find = "";
    find_saved = None;
    pinned_expanded = None;
    copy_pending_id = None;
    mark_markdown_key = 'm';
    page_down_key = None;
    page_up_key = None;
    absorbed_keys = [];
    yank_to_beginning = false;
    reading = false;
  }
let visible_rows v =
  let total = row_count v.doc in
  let first = max 0 (min v.scroll (max 0 (total - v.height))) in
  (first, min total (first + v.height))
let begin_select v =
  match last_selectable v.doc with
  | None -> false
  | Some _ ->
      let first, stop = visible_rows v in
      let rec last_text_row i =
        if i < first then None
        else if row_len v.doc i > 0 then Some i
        else last_text_row (i - 1)
      in
      (match last_text_row (stop - 1) with
       | None ->
           (* no selectable row visible: boundary fallback,
              position stays reading *)
           v.in_select <- true;
           v.reading <- true;
           v.caret <- last_selectable v.doc;
           true
       | Some r ->
           v.in_select <- true;
           v.reading <- false;
           v.caret <- Some v.doc.row_start.(r);
           true)
let is_select v = v.in_select
let has_mark v = v.mark <> None
let active_pos v =
  match v.mark with
  | Some (_, active, _) -> Some active
  | None -> v.caret
let selected_text v =
  match v.mark with
  | None -> None
  | Some (fixed, active, Char_mark) ->
      let lo = min fixed active and hi = max fixed active in
      (* a fixed separator anchor is an exclusive bound *)
      let hi = if is_sep v.doc hi && hi = fixed && lo <> fixed then hi - 1 else hi in
      text_range v.doc lo hi
  | Some (fixed, active, Line_mark) ->
      let r1 = pos_row v.doc fixed and r2 = pos_row v.doc active in
      Some (line_range_text v.doc (min r1 r2) (max r1 r2))
let ensure_visible v =
  match active_pos v with
  | None -> ()
  | Some p ->
      let r = pos_row v.doc p in
      if r < v.scroll then v.scroll <- r
      else if r >= v.scroll + v.height then
        v.scroll <- r - v.height + 1
let set_active v p =
  (match v.mark with
   | Some (fixed, _, kind) -> v.mark <- Some (fixed, p, kind)
   | None -> v.caret <- Some p);
  ensure_visible v
let take_count v =
  let c = match v.count with Some c -> c | None -> 1 in
  v.count <- None;
  c

(* one motion step applied [count] times from [p] *)
let motion_target v p motion count =
  let d = v.doc in
  let step q =
    match motion with
    | `Left -> (match prev_selectable d q with Some x -> x | None -> q)
    | `Right -> (match next_selectable d q with Some x -> x | None -> q)
    | `Word_fwd -> min (word_forward d q) (Array.length d.flat - 1)
    | `Word_end -> word_end d q
    | `Word_back -> word_back d q
    | `Up | `Down ->
        let r = pos_row d q in
        let col =
          match v.preferred_col with
          | Some c -> c
          | None -> pos_col d q
        in
        (* crossing an entry boundary stops on the
           separator position first *)
        if motion = `Down && last_row_of_entry d r
           && r + 1 < row_count d
           && q < d.row_start.(r) + row_len d r
        then d.row_start.(r) + row_len d r
        else if motion = `Up && r > 0
                && d.rows.(r).entry <> d.rows.(r - 1).entry
                && q > d.row_start.(r) - 1
                && not (is_sep d q && pos_col d q = row_len d r)
        then d.row_start.(r) - 1
        else if motion = `Up && is_sep d q
                && pos_col d q = row_len d r
                && r + 1 < row_count d
                && d.rows.(r + 1).entry <> d.rows.(r).entry
        then
          d.row_start.(r)
          + min col (max 0 (row_len d r - 1))
        else
          let r' =
            if motion = `Up then max 0 (r - 1)
            else min (row_count d - 1) (r + 1)
          in
          let len = row_len d r' in
          if len = 0 then d.row_start.(r')
          else d.row_start.(r') + min col (len - 1)
  in
  let rec go q n = if n <= 0 then q else go (step q) (n - 1) in
  go p count

let apply_motion v motion count =
  match active_pos v with
  | None -> ()
  | Some p ->
      (match motion with
       | `Left | `Right | `Word_fwd | `Word_end | `Word_back ->
           v.preferred_col <- None
       | `Up | `Down ->
           if v.preferred_col = None then
             v.preferred_col <- Some (pos_col v.doc p));
      let target = motion_target v p motion count in
      (* word-forward landing past the end clamps to last grapheme *)
      let target =
        if motion = `Word_fwd && not (selectable v.doc target) then
          match last_selectable v.doc with Some x -> x | None -> target
        else target
      in
      set_active v target;
      (match motion with
       | `Left | `Right | `Word_fwd | `Word_end | `Word_back ->
           v.preferred_col <- Some (pos_col v.doc target)
       | `Up | `Down -> ())

let line_start_pos v p = v.doc.row_start.(pos_row v.doc p)

let line_end_pos v p =
  let r = pos_row v.doc p in
  let len = row_len v.doc r in
  if len = 0 then v.doc.row_start.(r)
  else v.doc.row_start.(r) + len - 1

let goto_first v =
  if v.history = Partial then begin
    v.history <- Loading_beginning;
    Changed
  end
  else begin
    (match first_selectable v.doc with
     | Some p -> set_active v p
     | None -> ());
    Changed
  end

let goto_last v =
  (match last_selectable v.doc with
   | Some p -> set_active v p
   | None -> ());
  Changed

(* yank operator resolution; returns copied text *)
let yank_motion v op_count motion count =
  let d = v.doc in
  match v.caret with
  | None -> None
  | Some p ->
      let total = op_count * count in
      let r = pos_row d p in
      (match motion with
       | `Yank_line ->
           Some (line_range_text d r (r + total - 1))
       | `Down ->
           Some (line_range_text d r (r + total))
       | `Up -> Some (line_range_text d (r - total) r)
       | `First ->
           if v.history = Partial then begin
             v.history <- Loading_beginning;
             v.yank_to_beginning <- true;
             None
           end
           else Some (line_range_text d 0 r)
       | `Last -> Some (line_range_text d r (row_count d - 1))
       | `Word_fwd ->
           let rec go q n =
             if n <= 0 then q else go (word_forward d q) (n - 1)
           in
           let target = go p total in
           let hi =
             if
               target < Array.length d.flat
               && pos_col d target = 0
               && target > p
               && is_sep d (target - 1)
             then target - 1
             else target
           in
           text_range_excl d p hi
       | `Word_end ->
           let target = motion_target v p `Word_end total in
           text_range d p target
       | `Word_back ->
           let target = motion_target v p `Word_back total in
           text_range_excl d target p
       | `Right ->
           let hi = min (line_end_pos v p + 1) (p + total) in
           text_range_excl d p hi
       | `Left ->
           let lo = max (line_start_pos v p) (p - total) in
           text_range_excl d lo p
       | `Line_end ->
           let r' = min (row_count d - 1) (r + total - 1) in
           let endp =
             d.row_start.(r') + row_len d r' - 1
           in
           if row_len d r' = 0 then Some ""
           else text_range d p (max p endp)
       | `Line_start -> text_range_excl d (line_start_pos v p) p)

let link_at v p =
  let r = pos_row v.doc p and c = pos_col v.doc p in
  List.find_opt
    (fun (lr, s, e, _) -> lr = r && c >= s && c < e)
    v.links
  |> Option.map (fun (_, _, _, url) -> url)

let rec handle_key ?(kind = Press) v key =
  if kind = Release then Noop
  else if v.pending_yank <> None && kind = Repeat then Noop
  else
    match key with
    | Esc_key ->
        if v.pending_yank <> None then begin
          v.pending_yank <- None;
          v.count <- None;
          Changed
        end
        else if v.mark <> None then begin
          (* caret stays on the active grapheme *)
          (match v.mark with
           | Some (_, active, _) ->
               if selectable v.doc active then v.caret <- Some active
           | None -> ());
          v.mark <- None;
          Changed
        end
        else Changed
    | Enter_key -> (
        match v.mark with
        | Some _ -> (
            match selected_text v with
            | Some text -> Copy_and_follow text
            | None -> Exit_select)
        | None -> (
            match v.caret with
            | Some p -> (
                match link_at v p with
                | Some url -> Open_link url
                | None -> Exit_select)
            | None -> Exit_select))
    | Left_key -> motion_key v `Left
    | Right_key -> motion_key v `Right
    | Up_key -> motion_key v `Up
    | Down_key -> motion_key v `Down
    | Home_key ->
        (match active_pos v with
         | Some p -> set_active v (line_start_pos v p)
         | None -> ());
        v.count <- None;
        Changed
    | End_key ->
        (match active_pos v with
         | Some p -> set_active v (line_end_pos v p)
         | None -> ());
        v.count <- None;
        Changed
    | Page_down_key -> page_motion v 1
    | Page_up_key -> page_motion v (-1)
    | Tab_key | Backtab_key -> Changed
    | Char_key c -> char_key v c

and page_motion v dir =
  let count = take_count v in
  (match active_pos v with
   | Some p ->
       let r = pos_row v.doc p in
       let step = max 1 (v.height - 1) in
       let r' =
         max 0 (min (row_count v.doc - 1) (r + (dir * step * count)))
       in
       let len = row_len v.doc r' in
       let col = min (pos_col v.doc p) (max 0 (len - 1)) in
       set_active v (v.doc.row_start.(r') + col)
   | None -> ());
  Changed

and motion_key v motion =
  match v.pending_yank with
  | Some op ->
      v.pending_yank <- None;
      let count = take_count v in
      (match yank_motion v op motion count with
       | Some text -> Copy text
       | None -> Changed)
  | None ->
      let count = take_count v in
      apply_motion v motion count;
      Changed

and char_key v c =
  if Some c = v.page_down_key then page_motion v 1
  else if Some c = v.page_up_key then page_motion v (-1)
  else if List.mem c v.absorbed_keys then Changed
  else if c >= '0' && c <= '9' && not (c = '0' && v.count = None) then begin
    let digit = Char.code c - Char.code '0' in
    v.count <-
      Some
        (match v.count with
         | None -> digit
         | Some n -> min 99999 ((n * 10) + digit));
    Changed
  end
  else
    match v.pending_yank with
    | Some op -> yank_char v op c
    | None -> normal_char v c

and yank_char v op c =
  let finish motion =
    v.pending_yank <- None;
    let count = take_count v in
    match yank_motion v op motion count with
    | Some text -> Copy text
    | None -> Changed
  in
  match c with
  | 'y' | 'Y' -> finish `Yank_line
  | 'j' -> finish `Down
  | 'k' -> finish `Up
  | 'g' -> finish `First
  | 'G' -> finish `Last
  | 'w' -> finish `Word_fwd
  | 'e' -> finish `Word_end
  | 'b' -> finish `Word_back
  | 'l' -> finish `Right
  | 'h' -> finish `Left
  | '$' -> finish `Line_end
  | '0' -> finish `Line_start
  | _ ->
      v.pending_yank <- None;
      v.count <- None;
      Changed

and normal_char v c =
  match c with
  | 'h' -> motion_key v `Left
  | 'l' -> motion_key v `Right
  | 'j' -> motion_key v `Down
  | 'k' -> motion_key v `Up
  | 'w' -> motion_key v `Word_fwd
  | 'e' -> motion_key v `Word_end
  | 'b' -> motion_key v `Word_back
  | '0' ->
      (match active_pos v with
       | Some p -> set_active v (line_start_pos v p)
       | None -> ());
      v.count <- None;
      Changed
  | '$' ->
      let count = take_count v in
      (match active_pos v with
       | Some p ->
           let r =
             min (row_count v.doc - 1) (pos_row v.doc p + count - 1)
           in
           let len = row_len v.doc r in
           set_active v
             (v.doc.row_start.(r) + max 0 (len - 1))
       | None -> ());
      Changed
  | 'g' ->
      v.count <- None;
      goto_first v
  | 'G' ->
      v.count <- None;
      goto_last v
  | 'v' | 'V' ->
      v.count <- None;
      let kind = if c = 'v' then Char_mark else Line_mark in
      (match v.mark with
       | Some (fixed, active, _) -> v.mark <- Some (fixed, active, kind)
       | None -> (
           match v.caret with
           | Some p -> v.mark <- Some (p, p, kind)
           | None -> ()));
      Changed
  | 'o' ->
      v.count <- None;
      (match v.mark with
       | Some (fixed, active, kind) ->
           v.mark <- Some (active, fixed, kind)
       | None -> ());
      Changed
  | 'y' -> (
      match v.mark with
      | Some _ -> (
          v.count <- None;
          match selected_text v with
          | Some text -> Copy text
          | None -> Changed)
      | None ->
          v.pending_yank <- Some (take_count v);
          Changed)
  | 'Y' -> (
      match v.mark with
      | Some (_, _, Line_mark) -> (
          match selected_text v with
          | Some text -> Copy text
          | None -> Changed)
      | Some (fixed, active, Char_mark) ->
          (* visual Y expands to whole displayed lines *)
          let r1 = pos_row v.doc fixed and r2 = pos_row v.doc active in
          Copy (line_range_text v.doc (min r1 r2) (max r1 r2))
      | None ->
          let op = take_count v in
          (match yank_motion v op `Yank_line 1 with
           | Some text -> Copy text
           | None -> Changed))
  | 'q' -> Exit_select
  | _ -> Changed

let press v c = handle_key v (Char_key c)

let press_all v s =
  let last = ref Changed in
  String.iter (fun c -> last := press v c) s;
  !last

(* copy completion: confirmed clears the mark, caret stays
   on the active grapheme; a delayed confirmation never
   cancels the next motion count *)
let copy_confirmed v =
  (match v.mark with
   | Some (_, active, _) ->
       if selectable v.doc active then v.caret <- Some active
   | None -> ());
  v.mark <- None;
  v.copy_pending_id <- None

let copy_pending v id = v.copy_pending_id <- Some id

let finish_copy v id confirmed =
  if v.copy_pending_id = Some id then begin
    if confirmed then copy_confirmed v
    else v.copy_pending_id <- None;
    Some confirmed
  end
  else None

(* ---- find ---- *)

let find_matches v query =
  if query = "" then []
  else
    (* byte search over the flattened text so a combining
       mark query lands inside its grapheme *)
    let flat = String.concat "" (Array.to_list v.doc.flat) in
    let starts = Array.make (String.length flat + 1) 0 in
    let byte = ref 0 in
    Array.iteri
      (fun gi g ->
        for k = 0 to String.length g - 1 do
          starts.(!byte + k) <- gi
        done;
        byte := !byte + String.length g)
      v.doc.flat;
    starts.(String.length flat) <- Array.length v.doc.flat;
    let n = String.length flat and m = String.length query in
    let rec go i acc =
      if i + m > n then List.rev acc
      else if String.sub flat i m = query then
        go (i + 1) (starts.(i) :: acc)
      else go (i + 1) acc
    in
    go 0 []

let begin_find v =
  v.count <- None;
  v.find_saved <- Some (v.caret, v.mark, v.scroll);
  v.find_query <- ""

let paste_find v query =
  v.find_query <- query;
  find_matches v query <> []

let accept_find v =
  if v.find_query = "" && v.last_find <> "" then begin
    v.find_saved <- None;
    Changed
  end
  else
  let query = v.find_query in
  if query <> "" then v.last_find <- query;
  let matches = find_matches v query in
  let current = match active_pos v with Some p -> p | None -> 0 in
  let target =
    match List.find_opt (fun m -> m > current) matches with
    | Some m -> Some m
    | None -> (match matches with m :: _ -> Some m | [] -> None)
  in
  (match target with
   | Some m ->
       (* caret lands on the first selectable grapheme *)
       let p =
         if selectable v.doc m then m
         else match next_selectable v.doc m with Some x -> x | None -> m
       in
       set_active v p;
       if v.mark = None then v.caret <- Some p
   | None -> ());
  v.find_saved <- None;
  Changed

let cancel_find v =
  (match v.find_saved with
   | Some (caret, mark, scroll) ->
       v.caret <- caret;
       v.mark <- mark;
       v.scroll <- scroll
   | None -> ());
  v.find_saved <- None;
  Changed

let repeat_find v dir =
  let matches = find_matches v v.last_find in
  let current = match active_pos v with Some p -> p | None -> 0 in
  let target =
    if dir > 0 then
      match List.find_opt (fun m -> m > current) matches with
      | Some m -> Some m
      | None -> (match matches with m :: _ -> Some m | [] -> None)
    else
      match List.filter (fun m -> m < current) matches with
      | [] -> (match List.rev matches with m :: _ -> Some m | [] -> None)
      | ms -> Some (List.hd (List.rev ms))
  in
  (match target with
   | Some m ->
       set_active v m;
       if v.mark = None then v.caret <- Some m
   | None -> ());
  Changed

(* select at first match of [query] (test harness surface) *)
let select_at_match entries query =
  let v = make_view ~height:32 entries in
  ignore (begin_select v);
  begin_find v;
  ignore (paste_find v query);
  ignore (accept_find v);
  v

(* ---- history paging ---- *)

let history_loaded v older_entries =
  let caret_row_text =
    match v.caret with
    | Some p -> Some (pos_row v.doc p, pos_col v.doc p)
    | None -> None
  in
  let old_entries =
    let rec group i acc =
      if i >= row_count v.doc then List.rev acc
      else
        let e = v.doc.rows.(i).entry in
        let rec collect j lines =
          if j < row_count v.doc && v.doc.rows.(j).entry = e then
            collect (j + 1) (v.doc.rows.(j).text :: lines)
          else (j, List.rev lines)
        in
        let j, lines = collect i [] in
        group j (lines :: acc)
    in
    group 0 []
  in
  let added_rows =
    List.fold_left (fun a lines -> a + List.length lines) 0 older_entries
  in
  v.doc <- doc_of_entries (older_entries @ old_entries);
  (match caret_row_text with
   | Some (r, c) ->
       let r' = r + added_rows in
       v.caret <- Some (v.doc.row_start.(r') + c)
   | None -> ());
  v.mark <- None

let finish_jump_to_beginning v =
  v.history <- Complete;
  if v.yank_to_beginning then begin
    v.yank_to_beginning <- false;
    match v.caret with
    | Some p ->
        Copy (line_range_text v.doc 0 (pos_row v.doc p))
    | None -> Changed
  end
  else begin
    (match first_selectable v.doc with
     | Some p -> set_active v p
     | None -> ());
    Changed
  end

(* ---- mouse ---- *)

type mouse_event = Passive | Down_at of int * int | Shift_down_at of int * int
(* row, col in document coordinates *)

let handle_mouse v = function
  | Passive -> Noop
  | Down_at (r, c) ->
      if r < 0 || r >= row_count v.doc then Noop
      else begin
        let len = row_len v.doc r in
        let p = v.doc.row_start.(r) + min c (max 0 (len - 1)) in
        v.caret <- Some p;
        v.mark <- None;
        Changed
      end
  | Shift_down_at (r, c) ->
      if r < 0 || r >= row_count v.doc then Noop
      else begin
        let len = row_len v.doc r in
        let p = v.doc.row_start.(r) + min c (max 0 (len - 1)) in
        (match v.mark with
         | Some (fixed, _, kind) -> v.mark <- Some (fixed, p, kind)
         | None -> (
             match v.caret with
             | Some anchor -> v.mark <- Some (anchor, p, Char_mark)
             | None -> v.caret <- Some p));
        Changed
      end

(* double/triple click units survive entering select mode *)
let begin_mouse_unit v r c clicks =
  let len = row_len v.doc r in
  let p = v.doc.row_start.(r) + min c (max 0 (len - 1)) in
  if clicks >= 3 then
    v.mark <-
      Some (v.doc.row_start.(r), v.doc.row_start.(r) + max 0 (len - 1), Line_mark)
  else if clicks = 2 then begin
    let start = word_back v.doc (p + 1) in
    let stop = word_end v.doc (start - 1) in
    v.mark <- Some (start, stop, Char_mark)
  end
  else v.caret <- Some p;
  v.in_select <- true

(* ---- footer hints ---- *)

let footer_hint v ~width ~marked ~link ~table_cell ~mark_key =
  if v.pending_yank <> None then
    "y copy line · h/l/w/b/e/0/$ copy text · j/k/g/G copy lines · esc cancel"
  else if v.history = Loading_beginning then
    "Loading older lines to copy · esc cancel"
  else if table_cell && link then
    if width >= 100 then
      Printf.sprintf
        "arrows/hjkl move · v mark text · V mark lines · %c mark cell · / find · enter open link · q close"
        mark_key
    else if width >= 32 then
      Printf.sprintf "%c mark cell · enter open link" mark_key
    else "enter open link"
  else if marked then
    "arrows/hjkl move · y copy · esc clear · q close"
  else
    "arrows/hjkl move · v mark text · V mark lines · / find · q close"

(* ---- transcript reflow scheduling (exact port) ---- *)

type reflow = {
  mutable last_observed_width : int option;
  mutable last_reflow_width : int option;
  mutable pending_reflow_width : int option;
  mutable pending_until_ms : int option;
  mutable visible_rows : int option;
  mutable ran_during_stream : bool;
  mutable resize_requested_during_stream : bool;
}

let reflow_debounce_ms = 75

let make_reflow () =
  {
    last_observed_width = None;
    last_reflow_width = None;
    pending_reflow_width = None;
    pending_until_ms = None;
    visible_rows = None;
    ran_during_stream = false;
    resize_requested_during_stream = false;
  }

let reflow_clear r =
  r.last_observed_width <- None;
  r.last_reflow_width <- None;
  r.pending_reflow_width <- None;
  r.pending_until_ms <- None;
  r.visible_rows <- None;
  r.ran_during_stream <- false;
  r.resize_requested_during_stream <- false

let set_visible_history_rows r rows = r.visible_rows <- Some (max 1 rows)
let visible_history_rows r = r.visible_rows

let note_width r width =
  let previous = r.last_observed_width in
  r.last_observed_width <- Some width;
  if previous = None then r.last_reflow_width <- Some width;
  ( (match previous with Some p -> p <> width | None -> false),
    previous = None )

let reflow_needed_for_width r width =
  r.last_reflow_width <> Some width
  && r.pending_reflow_width <> Some width

let schedule_debounced r ~now_ms target_width =
  (match target_width with
   | Some w -> r.pending_reflow_width <- Some w
   | None -> ());
  r.pending_until_ms <- Some (now_ms + reflow_debounce_ms);
  false

let clear_pending_reflow r =
  r.pending_until_ms <- None;
  r.pending_reflow_width <- None

let mark_reflowed_width r width =
  let changed = r.last_reflow_width <> Some width in
  r.last_reflow_width <- Some width;
  changed

let mark_ran_during_stream r = r.ran_during_stream <- true

let mark_resize_requested_during_stream r =
  r.resize_requested_during_stream <- true

let take_stream_finish_reflow_needed r =
  let needed = r.ran_during_stream || r.resize_requested_during_stream in
  r.ran_during_stream <- false;
  r.resize_requested_during_stream <- false;
  needed

(* ---- markdown table mark ---- *)

type table = {
  header : string list;
  body : string list list;
}

let split_table_row line =
  let line = trim_end line in
  let line =
    if starts_with line "|" then String.sub line 1 (String.length line - 1)
    else line
  in
  let line =
    if String.length line > 0 && line.[String.length line - 1] = '|' then
      String.sub line 0 (String.length line - 1)
    else line
  in
  (* split on unescaped pipes *)
  let cells = ref [] and buf = Buffer.create 16 in
  let i = ref 0 in
  while !i < String.length line do
    if line.[!i] = '\\' && !i + 1 < String.length line && line.[!i + 1] = '|' then begin
      Buffer.add_string buf "\\|";
      i := !i + 2
    end
    else if line.[!i] = '|' then begin
      cells := Buffer.contents buf :: !cells;
      Buffer.clear buf;
      incr i
    end
    else begin
      Buffer.add_char buf line.[!i];
      incr i
    end
  done;
  cells := Buffer.contents buf :: !cells;
  List.rev_map
    (fun s ->
      let s = trim_end s in
      let rec drop i =
        if i < String.length s && s.[i] = ' ' then drop (i + 1) else i
      in
      let i = drop 0 in
      String.sub s i (String.length s - i))
    !cells

let parse_table source =
  match split_lines source with
  | header :: sep :: body
    when contains_sub sep "---" ->
      Some
        {
          header = split_table_row header;
          body = List.map split_table_row body;
        }
  | _ -> None

let table_source t =
  let row cells = "| " ^ String.concat " | " cells ^ " |" in
  let sep =
    "|" ^ String.concat "|" (List.map (fun _ -> "---") t.header) ^ "|"
  in
  String.concat "\n" (row t.header :: sep :: List.map row t.body)

(* plain display text of a cell: emphasis/code markers off,
   escaped pipes become literal pipes *)
let cell_plain s =
  let buf = Buffer.create (String.length s) in
  let i = ref 0 in
  while !i < String.length s do
    if s.[!i] = '\\' && !i + 1 < String.length s && s.[!i + 1] = '|' then begin
      Buffer.add_char buf '|';
      i := !i + 2
    end
    else if s.[!i] = '*' || s.[!i] = '`' then incr i
    else begin
      Buffer.add_char buf s.[!i];
      incr i
    end
  done;
  Buffer.contents buf

type table_mark = {
  table : table;
  mutable anchor : int * int; (* row (-1 header), col *)
  mutable active : int * int;
  mutable cell_text : (int * int * int) option;
  (* in-cell text mark: fixed grapheme, active grapheme, row *)
  mutable cell_col : int;
}

let table_cell t r c =
  if r < 0 then List.nth_opt t.header c
  else
    match List.nth_opt t.body r with
    | Some row -> List.nth_opt row c
    | None -> None

let table_mark_at t query =
  let find_in r cells =
    List.find_map
      (fun (c, cell) ->
        if contains_sub (cell_plain cell) query then Some (r, c) else None)
      (List.mapi (fun c cell -> (c, cell)) cells)
  in
  match find_in (-1) t.header with
  | Some (r, c) ->
      Some { table = t; anchor = (r, c); active = (r, c); cell_text = None; cell_col = c }
  | None ->
      List.find_map
        (fun (r, row) ->
          match find_in r row with
          | Some (r, c) ->
              Some
                {
                  table = t;
                  anchor = (r, c);
                  active = (r, c);
                  cell_text = None;
                  cell_col = c;
                }
          | None -> None)
        (List.mapi (fun r row -> (r, row)) t.body)

let table_selected m =
  let (r1, c1) = m.anchor and (r2, c2) = m.active in
  if r1 = r2 && c1 = c2 then
    match table_cell m.table r1 c1 with
    | Some cell ->
        let plain = cell_plain cell in
        if plain = "" then None else Some plain
    | None -> None
  else
    let rlo = min r1 r2 and rhi = max r1 r2 in
    let clo = min c1 c2 and chi = max c1 c2 in
    let ncols = List.length m.table.header in
    let render_row r =
      let cells =
        List.init ncols (fun c ->
            if c >= clo && c <= chi && r >= rlo && r <= rhi then
              match table_cell m.table r c with
              | Some cell -> cell_plain cell
              | None -> ""
            else "")
      in
      "| " ^ String.concat " | " cells ^ " |"
    in
    let sep =
      "|" ^ String.concat "|" (List.map (fun _ -> "---") m.table.header) ^ "|"
    in
    if rhi < 0 then Some (render_row (-1) ^ "\n" ^ sep)
    else
      let rows =
        List.init (rhi + 1) (fun r -> render_row r)
      in
      Some (String.concat "\n" (render_row (-1) :: sep :: rows))

let table_move m dr dc =
  let (r, c) = m.active in
  let max_r = List.length m.table.body - 1 in
  let max_c = List.length m.table.header - 1 in
  m.active <-
    (max (-1) (min max_r (r + dr)), max 0 (min max_c (c + dc)))

let table_swap m =
  let a = m.anchor in
  m.anchor <- m.active;
  m.active <- a

(* in-cell text selection over the plain cell text *)
let cell_text_doc m =
  let (r, c) = m.active in
  match table_cell m.table r c with
  | Some cell -> doc_of_entries [ [ cell_plain cell ] ]
  | None -> doc_of_entries [ [ "" ] ]

let cell_word_select m query motion =
  let d = cell_text_doc m in
  let flat = String.concat "" (Array.to_list d.flat) in
  let rec find i =
    if i + String.length query > String.length flat then 0
    else if String.sub flat i (String.length query) = query then i
    else find (i + 1)
  in
  let byte = find 0 in
  let start = glen (String.sub flat 0 byte) in
  let fixed =
    if motion = `Word_back then start + glen query - 1 else start
  in
  let active =
    match motion with
    | `Word_end -> word_end d (start - 1)
    | `Word_back -> word_back d fixed
    | `Word_fwd -> word_forward d start
    | _ -> start
  in
  let lo = min fixed active and hi = max fixed active in
  let hi =
    if motion = `Word_fwd then hi - 1 else hi
  in
  text_range d lo hi

(* ---- markdown block mark ---- *)

type block_kind =
  | Heading of int
  | Paragraph
  | List_item of int (* indent *)
  | Code_fence of string
  | Quote
  | Table_block
  | Thematic_break

type block = {
  kind : block_kind;
  source : string; (* normalized copy source *)
  visible : string;
}

let heading_level line =
  let rec go i =
    if i < String.length line && line.[i] = '#' then go (i + 1) else i
  in
  let n = go 0 in
  if n >= 1 && n <= 6 && n < String.length line && line.[n] = ' ' then
    Some n
  else None

let list_item_indent line =
  let rec spaces i =
    if i < String.length line && line.[i] = ' ' then spaces (i + 1) else i
  in
  let i = spaces 0 in
  if
    i + 1 < String.length line
    && (line.[i] = '-' || line.[i] = '*')
    && line.[i + 1] = ' '
  then Some i
  else if
    i + 2 < String.length line
    && line.[i] >= '0' && line.[i] <= '9'
    && line.[i + 1] = '.' && line.[i + 2] = ' '
  then Some i
  else None

let strip_quote_line line =
  if starts_with line "> " then String.sub line 2 (String.length line - 2)
  else if line = ">" then ""
  else line

let quote_depth line =
  let rec go s n =
    if starts_with s "> " then
      go (String.sub s 2 (String.length s - 2)) (n + 1)
    else if starts_with s ">" then
      go (String.sub s 1 (String.length s - 1)) (n + 1)
    else n
  in
  go line 0

(* visible task label: hidden prompt payload never copies *)
let visible_task_label s =
  let marker = ":codex-followup[" in
  if contains_sub s marker then
    let start =
      let rec find i =
        if String.sub s i (String.length marker) = marker then
          i + String.length marker
        else find (i + 1)
      in
      find 0
    in
    let rec close i depth =
      if i >= String.length s then i
      else if s.[i] = '[' then close (i + 1) (depth + 1)
      else if s.[i] = ']' then
        if depth = 0 then i else close (i + 1) (depth - 1)
      else close (i + 1) depth
    in
    String.sub s start (close start 0 - start)
  else s

let parse_blocks source =
  let lines = Array.of_list (split_lines source) in
  let n = Array.length lines in
  let blocks = ref [] in
  let i = ref 0 in
  while !i < n do
    let line = lines.(!i) in
    if trim_end line = "" then incr i
    else if starts_with line "```" then begin
      let lang = String.sub line 3 (String.length line - 3) in
      let body = ref [] in
      incr i;
      while !i < n && not (starts_with lines.(!i) "```") do
        body := lines.(!i) :: !body;
        incr i
      done;
      incr i;
      let body = List.rev !body in
      blocks :=
        {
          kind = Code_fence lang;
          source =
            "```" ^ lang ^ "\n" ^ String.concat "\n" body ^ "\n```";
          visible = String.concat "\n" body;
        }
        :: !blocks
    end
    else if heading_level line <> None then begin
      let level = Option.get (heading_level line) in
      blocks :=
        { kind = Heading level; source = line; visible = line }
        :: !blocks;
      incr i
    end
    else if line = "***" || line = "---" then begin
      blocks :=
        { kind = Thematic_break; source = line; visible = line }
        :: !blocks;
      incr i
    end
    else if starts_with line "|" then begin
      let rows = ref [] in
      while !i < n && starts_with lines.(!i) "|" do
        rows := lines.(!i) :: !rows;
        incr i
      done;
      let src = String.concat "\n" (List.rev !rows) in
      blocks :=
        { kind = Table_block; source = src; visible = src } :: !blocks
    end
    else if quote_depth line > 0 then begin
      let rows = ref [] in
      while !i < n && quote_depth lines.(!i) > 0 do
        rows := lines.(!i) :: !rows;
        incr i
      done;
      let src = String.concat "\n" (List.rev !rows) in
      blocks :=
        { kind = Quote; source = src; visible = src } :: !blocks
    end
    else if list_item_indent line <> None then begin
      let indent = Option.get (list_item_indent line) in
      let rows = ref [ line ] in
      incr i;
      (* continuation lines indented past the marker *)
      while
        !i < n
        && lines.(!i) <> ""
        && list_item_indent lines.(!i) = None
        && starts_with lines.(!i) "  "
      do
        rows := lines.(!i) :: !rows;
        incr i
      done;
      let src = String.concat "\n" (List.rev !rows) in
      let normalized =
        if indent > 0 then
          String.concat "\n"
            (List.map
               (fun l ->
                 if String.length l > indent then
                   String.sub l indent (String.length l - indent)
                 else l)
               (split_lines src))
        else src
      in
      blocks :=
        {
          kind = List_item indent;
          source = normalized;
          visible = visible_task_label normalized;
        }
        :: !blocks
    end
    else begin
      let rows = ref [ line ] in
      incr i;
      while
        !i < n
        && trim_end lines.(!i) <> ""
        && heading_level lines.(!i) = None
        && list_item_indent lines.(!i) = None
        && not (starts_with lines.(!i) "```")
        && not (starts_with lines.(!i) "|")
        && quote_depth lines.(!i) = 0
      do
        rows := lines.(!i) :: !rows;
        incr i
      done;
      let src = String.concat "\n" (List.rev !rows) in
      blocks :=
        { kind = Paragraph; source = src; visible = src } :: !blocks
    end
  done;
  Array.of_list (List.rev !blocks)

type block_mark = {
  blocks : block array;
  mutable lo : int;
  mutable hi : int;
  mutable active_hi : bool;
  mutable stack : (int * int) list;
  mutable quote_level : int;
}

let block_mark_at source query =
  let blocks = parse_blocks source in
  let idx =
    let rec go i =
      if i >= Array.length blocks then max 0 (Array.length blocks - 1)
      else if contains_sub blocks.(i).visible query then i
      else go (i + 1)
    in
    go 0
  in
  {
    blocks;
    lo = idx;
    hi = idx;
    active_hi = true;
    stack = [];
    quote_level = 0;
  }

let block_selected m =
  let parts =
    List.init (m.hi - m.lo + 1) (fun k ->
        let b = m.blocks.(m.lo + k) in
        if contains_sub b.source ":codex-followup[" then
          if m.lo = m.hi then visible_task_label b.source
          else
            (* container copy keeps marker, drops hidden prompt *)
            let marker = ":codex-followup[" in
            let rec find i =
              if String.sub b.source i (String.length marker) = marker
              then i
              else find (i + 1)
            in
            String.sub b.source 0 (find 0)
            ^ visible_task_label b.source
        else b.source)
  in
  let body =
    if
      List.for_all
        (fun k ->
          match m.blocks.(m.lo + k).kind with
          | List_item _ -> true
          | _ -> false)
        (List.init (m.hi - m.lo + 1) (fun k -> k))
    then String.concat "\n" parts
    else String.concat "\n\n" parts
  in
  if m.quote_level > 0 then
    String.concat "\n"
      (List.map
         (fun l -> if l = "" then "> " else "> " ^ l)
         (split_lines body))
  else body

(* parent range of the current mark *)
let block_parent_range m =
  let n = Array.length m.blocks in
  if m.lo = m.hi then
    match m.blocks.(m.lo).kind with
    | List_item indent ->
        (* expand to sibling items, then to parent item *)
        let rec expand_lo i =
          if i > 0 then
            match m.blocks.(i - 1).kind with
            | List_item ind when ind = indent -> expand_lo (i - 1)
            | _ -> i
          else i
        in
        let rec expand_hi i =
          if i + 1 < n then
            match m.blocks.(i + 1).kind with
            | List_item ind when ind = indent -> expand_hi (i + 1)
            | _ -> i
          else i
        in
        let lo = expand_lo m.lo and hi = expand_hi m.hi in
        if lo = m.lo && hi = m.hi && m.hi + 1 < n
           && m.blocks.(m.hi + 1).kind = Paragraph
           && contains_sub m.blocks.(m.lo).source ":codex-followup["
        then (m.lo, m.hi + 1)
        else if lo = m.lo && hi = m.hi then
          (* lone item: parent item above, else whole list *)
          let rec parent i =
            if i < 0 then None
            else
              match m.blocks.(i).kind with
              | List_item ind when ind < indent -> Some i
              | _ -> parent (i - 1)
          in
          (match parent (m.lo - 1) with
           | Some p -> (p, hi)
           | None -> (lo, hi))
        else (lo, hi)
    | Heading level ->
        let rec expand_hi i =
          if i + 1 < n then
            match m.blocks.(i + 1).kind with
            | Heading l when l <= level -> i
            | _ -> expand_hi (i + 1)
          else i
        in
        (m.lo, expand_hi m.hi)
    | _ ->
        (* paragraph/code/table: enclosing section or list *)
        let rec find_heading i =
          if i < 0 then None
          else
            match m.blocks.(i).kind with
            | Heading _ -> Some i
            | _ -> find_heading (i - 1)
        in
        (match find_heading (m.lo - 1) with
         | Some h ->
             let level =
               match m.blocks.(h).kind with Heading l -> l | _ -> 6
             in
             let rec expand_hi i =
               if i + 1 < n then
                 match m.blocks.(i + 1).kind with
                 | Heading l when l <= level -> i
                 | _ -> expand_hi (i + 1)
               else i
             in
             (h, expand_hi m.hi)
         | None -> (m.lo, m.hi))
  else
    (* multi-block: expand to enclosing section/list *)
    let first = m.blocks.(m.lo) in
    match first.kind with
    | List_item indent ->
        let rec expand_lo i =
          if i > 0 then
            match m.blocks.(i - 1).kind with
            | List_item ind when ind = indent -> expand_lo (i - 1)
            | _ -> i
          else i
        in
        let rec expand_hi i =
          if i + 1 < n then
            match m.blocks.(i + 1).kind with
            | List_item ind when ind = indent -> expand_hi (i + 1)
            | _ -> i
          else i
        in
        let lo = expand_lo m.lo and hi = expand_hi m.hi in
        if lo <> m.lo || hi <> m.hi then (lo, hi)
        else
          let rec parent i =
            if i < 0 then None
            else
              match m.blocks.(i).kind with
              | List_item ind when ind < indent -> Some i
              | _ -> parent (i - 1)
          in
          (match parent (m.lo - 1) with
           | Some p -> (p, m.hi)
           | None -> (m.lo, m.hi))
    | Heading level ->
        (* first fill out this section, then parent section *)
        let rec section_hi i =
          if i + 1 < n then
            match m.blocks.(i + 1).kind with
            | Heading l when l <= level -> i
            | _ -> section_hi (i + 1)
          else i
        in
        if section_hi m.hi > m.hi then (m.lo, section_hi m.hi)
        else
        let rec find_parent i =
          if i < 0 then None
          else
            match m.blocks.(i).kind with
            | Heading l when l < level -> Some (i, l)
            | _ -> find_parent (i - 1)
        in
        (match find_parent (m.lo - 1) with
         | Some (h, l) ->
             let rec expand_hi i =
               if i + 1 < n then
                 match m.blocks.(i + 1).kind with
                 | Heading hl when hl <= l -> i
                 | _ -> expand_hi (i + 1)
               else i
             in
             (h, expand_hi m.hi)
         | None -> (m.lo, m.hi))
    | _ -> (m.lo, m.hi)

let block_expand m =
  let lo, hi = block_parent_range m in
  if lo <> m.lo || hi <> m.hi then begin
    m.stack <- (m.lo, m.hi) :: m.stack;
    m.lo <- lo;
    m.hi <- hi
  end

let block_shrink m =
  match m.stack with
  | (lo, hi) :: rest ->
      m.stack <- rest;
      m.lo <- lo;
      m.hi <- hi
  | [] -> ()

let block_move m dir =
  (* move/extend the active end to the adjacent sibling *)
  if m.active_hi then begin
    if dir > 0 && m.hi + 1 < Array.length m.blocks then
      m.hi <- m.hi + 1
    else if dir < 0 && m.hi > m.lo then m.hi <- m.hi - 1
    else if dir < 0 && m.lo > 0 then begin
      m.lo <- m.lo - 1;
      m.hi <- m.lo
    end
  end
  else if dir < 0 && m.lo > 0 then m.lo <- m.lo - 1
  else if dir > 0 && m.lo < m.hi then m.lo <- m.lo + 1
  else if dir > 0 && m.hi + 1 < Array.length m.blocks then begin
    m.hi <- m.hi + 1;
    m.lo <- m.hi
  end

let block_swap m = m.active_hi <- not m.active_hi

(* horizontal motion moves the whole mark to the adjacent
   sibling (same-level section for headings) *)
let block_move_h m dir =
  let n = Array.length m.blocks in
  match m.blocks.(m.lo).kind with
  | Heading level when m.hi > m.lo ->
      let rec find i =
        if i < 0 || i >= n then None
        else
          match m.blocks.(i).kind with
          | Heading l when l = level -> Some i
          | _ -> find (i + dir)
      in
      (match find (if dir > 0 then m.hi + 1 else m.lo - 1) with
       | Some h ->
           let rec section_hi i =
             if i + 1 < n then
               match m.blocks.(i + 1).kind with
               | Heading l when l <= level -> i
               | _ -> section_hi (i + 1)
             else i
           in
           m.lo <- h;
           m.hi <- section_hi h
       | None -> ())
  | _ ->
      if dir > 0 && m.hi + 1 < n then begin
        m.lo <- m.hi + 1;
        m.hi <- m.lo
      end
      else if dir < 0 && m.lo > 0 then begin
        m.hi <- m.lo - 1;
        m.lo <- m.hi
      end

(* mermaid renders as plain code with node labels only *)
let mermaid_plain_copy source =
  let labels =
    split_lines source
    |> List.concat_map (fun line ->
           let rec go i acc =
             if i >= String.length line then List.rev acc
             else if line.[i] = '[' then
               match String.index_from_opt line i ']' with
               | Some e ->
                   go (e + 1)
                     (String.sub line (i + 1) (e - i - 1) :: acc)
               | None -> List.rev acc
             else go (i + 1) acc
           in
           go 0 [])
  in
  "```\n" ^ String.concat " --> " labels ^ "\n```"

(* ---- copy payload reconstruction ---- *)

type copy_format = Plain_text | Markdown | Markdown_selection of string

let strip_all_quote_prefixes line =
  let rec go s =
    if starts_with s "> " then go (String.sub s 2 (String.length s - 2))
    else if s = ">" then ""
    else s
  in
  go line

(* full-source copy: quote markers drop, structure kept *)
let copy_source source =
  let lines = split_lines source in
  let stripped = List.map strip_all_quote_prefixes lines in
  let body = String.concat "\n" stripped in
  let is_table =
    match stripped with
    | first :: second :: _ ->
        starts_with first "|" && contains_sub second "---"
    | _ -> false
  in
  let is_task_list =
    List.exists (fun l -> contains_sub l "- [") stripped
  in
  if is_table || is_task_list then
    (* task items lose trailing space after empty checkbox *)
    let body =
      String.concat "\n" (List.map trim_end stripped)
    in
    (body, Markdown)
  else (body, Markdown)

(* visible-text transforms: links keep destination text,
   images keep alt only, active HTML never survives *)
let copy_visible source =
  let s = source in
  let replace_all s from repl =
    let rec go acc i =
      if i + String.length from > String.length s then
        acc ^ String.sub s i (String.length s - i)
      else if String.sub s i (String.length from) = from then
        go (acc ^ repl) (i + String.length from)
      else go (acc ^ String.make 1 s.[i]) (i + 1)
    in
    go "" 0
  in
  ignore replace_all;
  (* [label](url) and ![alt](url) handling *)
  let buf = Buffer.create (String.length s) in
  let i = ref 0 in
  let n = String.length s in
  while !i < n do
    if
      s.[!i] = '!'
      && !i + 1 < n
      && s.[!i + 1] = '['
      && contains_sub (String.sub s !i (n - !i)) "]("
    then begin
      let close = String.index_from s !i ']' in
      let alt = String.sub s (!i + 2) (close - !i - 2) in
      let paren = String.index_from s close ')' in
      Buffer.add_string buf alt;
      i := paren + 1
    end
    else if
      s.[!i] = '['
      && contains_sub (String.sub s !i (n - !i)) "]("
    then begin
      let close = String.index_from s !i ']' in
      let label = String.sub s (!i + 1) (close - !i - 1) in
      let paren = String.index_from s close ')' in
      let url = String.sub s (close + 2) (paren - close - 2) in
      let shown =
        if starts_with url "/" then
          String.sub url 1 (String.length url - 1)
        else url
      in
      if starts_with url "/" then
        Buffer.add_string buf (label ^ " (" ^ shown ^ ")")
      else
        Buffer.add_string
          buf
          ("[" ^ label ^ " (" ^ shown ^ ")](" ^ url ^ ")");
      i := paren + 1
    end
    else if s.[!i] = '<' && contains_sub (String.sub s !i (n - !i)) ">" then begin
      let close = String.index_from s !i '>' in
      let inner = String.sub s (!i + 1) (close - !i - 1) in
      if starts_with inner "http" then
        Buffer.add_string
          buf
          ("[" ^ inner ^ " (" ^ inner ^ ")](" ^ inner ^ ")")
      else Buffer.add_string buf (String.sub s !i (close - !i + 1));
      i := close + 1
    end
    else begin
      Buffer.add_char buf s.[!i];
      incr i
    end
  done;
  Buffer.contents buf

let math_visible_copy source =
  if contains_sub source "mermaid" then
    (mermaid_plain_copy source, Plain_text)
  else
    (* math copies its visible rendering as plain text *)
    let body =
      source
      |> String.split_on_char '$'
      |> String.concat ""
    in
    (body, Plain_text)

(* blockquote partial selection copies plain selected text *)
let quote_selection_copy selected = (selected, Plain_text)

(* ---- source cells ---- *)

let reasoning_copy_text ~transcript_only content =
  (content, if transcript_only then "" else content)

let plan_copy_text ~note ~steps =
  let lines =
    "• Updated Plan" :: note
    :: List.map
         (fun (step, done_) -> (if done_ then "✔ " else "□ ") ^ step)
         steps
  in
  String.concat "\n" lines

type question = {
  header : string;
  text : string;
  secret : bool;
  answer : string option;
}

let question_copy_text ~interrupted questions =
  let answered =
    List.length (List.filter (fun q -> q.answer <> None) questions)
  in
  let total = List.length questions in
  let header =
    Printf.sprintf "• Questions %d/%d answered%s" answered total
      (if interrupted then " (interrupted)" else "")
  in
  let body =
    List.concat_map
      (fun q ->
        match q.answer with
        | Some a ->
            [
              "• " ^ q.text;
              "answer: " ^ (if q.secret then "••••••" else a);
            ]
        | None -> [ "• " ^ q.text ^ " (unanswered)" ])
      questions
  in
  let unanswered = total - answered in
  let footer =
    if interrupted && unanswered > 0 then
      [ Printf.sprintf "↳ interrupted with %d unanswered" unanswered ]
    else []
  in
  String.concat "\n" (header :: body @ footer)

let recap_copy_text ~recap ~next_action =
  match next_action with
  | Some next -> recap ^ "\nNext: " ^ next
  | None -> recap

(* tab-led recap rows at narrow width: gutter label row,
   then the URL wrapped under the gutter *)
let recap_tab_rows ~width recap =
  if starts_with recap "\t" && width <= 32 then
    let url = String.sub recap 1 (String.length recap - 1) in
    [ "  ↳ Recap:      "; "           " ^ url ]
  else split_lines recap

(* whitespace span styles survive a wrap/rewrap round trip *)
type styled_span = { text : string; style : string }

let rewrap_spans spans _width =
  (* logical text and per-span styles are retained *)
  spans

let spans_text spans = String.concat "" (List.map (fun s -> s.text) spans)

(* ---- turn details ---- *)

let tool_group_label ~count ~last_label =
  let first_line =
    match split_lines last_label with
    | first :: _ :: _ -> first ^ " …"
    | first :: [] -> first
    | [] -> ""
  in
  Printf.sprintf "%d tool calls · %s" count first_line
