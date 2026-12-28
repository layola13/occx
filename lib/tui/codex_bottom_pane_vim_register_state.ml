(* Bottom-pane Vim register state machine (tui
   support round five B, 2026-12-27): counted Vim
   motions and multiplied operators, replace-char
   and replace mode with backspace recovery,
   semantic dot repeat (recorded as resolved
   actions, never raw keys, so remapping and
   unbinding cannot retarget a replay), rich
   register capture/paste with fresh element
   identities, linewise register preservation of
   final empty lines, and character find / search
   motions that never split graphemes or atomic
   elements.  Fail-open first: a counted dot never
   bypasses rich-register reconciliation, empty
   delete/change captures never replace a live
   register, an empty insert/replace yank never
   replays a later register, selection yank is
   never recorded as a pointer edit, and register
   contents are redacted from debug output.
   Wrapping lives in Codex_bottom_pane_wrap_state.
   Registered unwired gap: the live composer /
   textarea loops do not yet delegate to this state
   machine; pins cover the decision surfaces, not
   PTY frames.  ococ overlap registered only; no
   replacement. *)

include Codex_bottom_pane_wrap_state

(* ---- Vim composer / textarea state ---- *)

type element_kind =
  | Mention of string * string option (* mention, path *)
  | Image of string (* staged path *)
  | Paste of string (* pending content *)
  | Atomic

type element = {
  id : int;
  mutable estart : int;
  mutable eend : int;
  mutable ekind : element_kind;
}

type register = {
  rtext : string;
  rlinewise : bool;
  relements : (int * int * element_kind) list;
  rgen : int;
}

let empty_register =
  { rtext = ""; rlinewise = false; relements = []; rgen = 0 }

type motion =
  | MWordForward
  | MWordEnd
  | MWordBack
  | MLineEnd
  | MLineStart
  | MFirstNonBlank
  | MLeft
  | MRight
  | MDown
  | MUp
  | MBufferEnd
  | MBufferStart
  | MLinewiseSelf
  | MFind of string * string (* kind, target grapheme *)
  | MSearch of string * string (* direction, pattern *)
  | MSearchNext of bool (* reverse *)

type insert_action =
  | IText of string
  | ICtrlY of register
  | IBackspace
  | IDeleteForward
  | IDeleteWordBackward
  | IDeleteWordForward
  | IKillLineStart
  | IKillLineEnd
  | IKillLine
  | ILeft
  | IRight
  | IHome

type replace_action =
  | RText of string
  | RCtrlY of register
  | RBackspace

type insert_entry =
  | EInsert
  | EAppend
  | ELineEnd
  | EFirstNonBlank
  | EOpenBelow
  | EOpenAbove

type action =
  | AOperator of string * motion * int
  | ADeleteChar of int
  | ADeleteCharBackward of int
  | AToggleCase of int
  | AReplaceChar of string
  | APaste of bool (* before *)
  | AInsertSession of insert_entry * insert_action list
  | AReplaceSession of replace_action list
  | AChangeSession of string * motion * int * insert_action list

type mode = Normal | Insert | Replace

type key =
  | Char of string
  | ShiftChar of string
  | Ctrl of string
  | Esc
  | Enter
  | Backspace
  | Delete
  | Left
  | Right
  | Home
  | Tab
  | FKey of int

type snapshot = {
  stext : string;
  scursor : int;
  selements : element list;
}

type t = {
  mutable text : string;
  mutable cursor : int;
  mutable elements : element list;
  mutable next_id : int;
  mutable mode : mode;
  mutable vim_enabled : bool;
  mutable register : register;
  mutable next_gen : int;
  mutable undo_stack : snapshot list;
  mutable redo_stack : snapshot list;
  mutable last_change : action list option;
  mutable count : (int * int) option; (* value, last digit ms *)
  mutable operator : (string * int) option;
  mutable pending_find : (string * string option * int) option;
  mutable pending_g : bool;
  mutable pending_replace : bool;
  mutable search_prompt : (string * string * string option * int) option;
  mutable last_search : (string * string) option;
  mutable bindings : (string * string option) list;
  mutable now_ms : int;
  mutable selection : (int * int) option;
  mutable insert_recording :
    (insert_entry * insert_action list * (string * motion * int) option)
    option;
  mutable replace_recording : replace_action list option;
  mutable replace_stack : (int * string * int) list;
  (* start, overwritten text, inserted length *)
  mutable transaction_open : bool;
}

let default_bindings =
  [ ("enter_replace_mode", Some "R");
    ("repeat_last_change", Some ".");
    ("replace_char", Some "r");
    ("find_forward", Some "f");
    ("find_backward", Some "F");
    ("till_forward", Some "t");
    ("till_backward", Some "T");
    ("motion_word_forward", Some "w");
    ("motion_find_forward", Some "f");
    ("motion_till_forward", Some "t");
    ("paste_before", Some "P");
    ("delete_char_backward", Some "X");
    ("substitute_line", Some "S");
    ("editor_move_left", Some "Left");
    ("editor_insert_newline", Some "Enter") ]

let create () =
  { text = ""; cursor = 0; elements = []; next_id = 1;
    mode = Normal; vim_enabled = false;
    register = empty_register; next_gen = 1;
    undo_stack = []; redo_stack = []; last_change = None;
    count = None; operator = None; pending_find = None;
    pending_g = false; pending_replace = false;
    search_prompt = None; last_search = None;
    bindings = default_bindings; now_ms = 0;
    selection = None; insert_recording = None;
    replace_recording = None; replace_stack = [];
    transaction_open = false }

let binding t action =
  match List.assoc_opt action t.bindings with
  | Some b -> b
  | None -> None

let set_binding t action key =
  t.bindings <-
    (action, key)
    :: List.filter (fun (a, _) -> a <> action) t.bindings

let key_name = function
  | Char c -> Some c
  | ShiftChar c -> Some (String.uppercase_ascii c)
  | FKey n -> Some ("F" ^ string_of_int n)
  | Left -> Some "Left"
  | Right -> Some "Right"
  | Enter -> Some "Enter"
  | Esc -> Some "Esc"
  | Backspace -> Some "Backspace"
  | Delete -> Some "Delete"
  | Home -> Some "Home"
  | Tab -> Some "Tab"
  | Ctrl _ -> None

let bound_to t action key =
  match binding t action, key_name key with
  | Some b, Some k -> b = k
  | _ -> false

(* ---- text / element primitives ---- *)

let line_start text pos =
  let rec go i =
    if i <= 0 then 0
    else if text.[i - 1] = '\n' then i
    else go (i - 1)
  in
  go (min pos (String.length text))

let line_end text pos =
  let n = String.length text in
  let rec go i =
    if i >= n || text.[i] = '\n' then i else go (i + 1)
  in
  go pos

let lines_of text =
  let rec go start acc =
    let e = line_end text start in
    if e >= String.length text then
      List.rev ((start, e) :: acc)
    else go (e + 1) ((start, e) :: acc)
  in
  go 0 []

let line_index_of text pos =
  let rec go idx = function
    | [] -> idx
    | (s, e) :: rest ->
        if pos <= e then idx else go (idx + 1) rest
        |> fun r -> ignore s; r
  in
  go 0 (lines_of text)

let element_at t pos =
  List.find_opt (fun e -> e.estart <= pos && pos < e.eend)
    t.elements

let element_starting_at t pos =
  List.find_opt (fun e -> e.estart = pos) t.elements

let sort_elements t =
  t.elements <-
    List.sort (fun a b -> compare a.estart b.estart) t.elements

let fresh_id t =
  let id = t.next_id in
  t.next_id <- id + 1;
  id

let insert_text_at t pos s =
  if s <> "" then begin
    List.iter
      (fun e ->
        if e.estart >= pos then begin
          e.estart <- e.estart + String.length s;
          e.eend <- e.eend + String.length s
        end)
      t.elements;
    t.text <-
      String.sub t.text 0 pos ^ s
      ^ String.sub t.text pos (String.length t.text - pos)
  end

let delete_range_raw t a b =
  if b > a then begin
    let len = b - a in
    t.elements <-
      List.filter_map
        (fun e ->
          if e.eend <= a then Some e
          else if e.estart >= b then begin
            e.estart <- e.estart - len;
            e.eend <- e.eend - len;
            Some e
          end
          else None)
        t.elements;
    t.text <-
      String.sub t.text 0 a
      ^ String.sub t.text b (String.length t.text - b)
  end

let copy_elements elements =
  List.map
    (fun e ->
      { id = e.id; estart = e.estart; eend = e.eend;
        ekind = e.ekind })
    elements

let take_snapshot t =
  { stext = t.text; scursor = t.cursor;
    selements = copy_elements t.elements }

let restore_snapshot t s =
  t.text <- s.stext;
  t.cursor <- s.scursor;
  t.elements <- copy_elements s.selements;
  t.selection <- None

let begin_transaction t =
  if not t.transaction_open then begin
    t.undo_stack <- take_snapshot t :: t.undo_stack;
    t.redo_stack <- [];
    t.transaction_open <- true
  end

let end_transaction t = t.transaction_open <- false

let clamp_normal_cursor t =
  let n = String.length t.text in
  if n = 0 then t.cursor <- 0
  else if t.cursor >= n then begin
    let ls = line_start t.text n in
    if ls = n then t.cursor <- n (* final empty line *)
    else
      match element_at t (n - 1) with
      | Some e -> t.cursor <- e.estart
      | None -> t.cursor <- grapheme_prev t.text n
  end
  else
    match element_at t t.cursor with
    | Some e when t.cursor > e.estart -> t.cursor <- e.estart
    | _ -> ()

let first_nonblank text ls le =
  let rec go i =
    if i >= le then le
    else if text.[i] = ' ' || text.[i] = '\t' then go (i + 1)
    else i
  in
  go ls

(* Unit at [pos]: (start, stop, class) where class is
   0 space, 1 word, 2 punctuation; elements are word
   units. *)
let unit_at t pos =
  match element_at t pos with
  | Some e -> (e.estart, e.eend, 1)
  | None ->
      let j = grapheme_next t.text pos in
      let cp = first_cp t.text pos in
      let cls =
        if cp = 0x20 || cp = 0x09 || cp = 0x0a || cp = 0x0d
           || is_breakable_cp cp
        then 0
        else if
          (cp >= 0x30 && cp <= 0x39)
          || (cp >= 0x41 && cp <= 0x5a)
          || (cp >= 0x61 && cp <= 0x7a)
          || cp = 0x5f
          || (cp >= 0xc0 && cp < 0x2000)
          || (cp >= 0x3040 && cp < 0xd800)
        then 1
        else 2
      in
      (pos, j, cls)

let unit_before t pos =
  if pos <= 0 then None
  else
    let p = grapheme_prev t.text pos in
    match element_at t p with
    | Some e -> Some (e.estart, e.eend, 1)
    | None -> Some (unit_at t p)

let word_forward_target t pos count =
  let n = String.length t.text in
  let once p =
    if p >= n then n
    else
      let _, stop, cls = unit_at t p in
      let rec skip q cls =
        if q >= n then q
        else
          let s, e, c = unit_at t q in
          if c = cls then skip e cls else s
      in
      let after = if cls = 0 then p else skip stop cls in
      skip after 0
  in
  let rec go p k = if k <= 0 then p else go (once p) (k - 1) in
  go pos count

let word_end_target t pos count =
  let n = String.length t.text in
  let once p =
    if p >= n then max 0 (grapheme_prev t.text n)
    else
      let _, stop, _ = unit_at t p in
      let rec skip_space q =
        if q >= n then q
        else
          let s, e, c = unit_at t q in
          if c = 0 then skip_space e else s
      in
      let start = skip_space stop in
      if start >= n then max 0 (grapheme_prev t.text n)
      else
        let _, _, cls = unit_at t start in
        let rec skip q =
          if q >= n then q
          else
            let s, e, c = unit_at t q in
            if c = cls then skip e else s
        in
        let stop = skip start in
        match unit_before t stop with
        | Some (s, _, _) -> s
        | None -> start
  in
  let rec go p k = if k <= 0 then p else go (once p) (k - 1) in
  go pos count

(* Byte end of the count-th word run at/after [pos]
   (change-word range end). *)
let word_run_end t pos count =
  let n = String.length t.text in
  let rec skip_space q =
    if q >= n then q
    else
      let s, e, c = unit_at t q in
      ignore s;
      if c = 0 then skip_space e else s
  in
  let rec go p k =
    let start = skip_space p in
    if start >= n || t.text.[start] = '\n' then p
    else
      let _, _, cls = unit_at t start in
      let rec skip q =
        if q >= n then q
        else
          let s, e, c = unit_at t q in
          if c = cls then skip e else s
      in
      let stop = skip start in
      if k <= 1 then stop else go stop (k - 1)
  in
  go pos count

let word_back_target t pos count =
  let once p =
    match unit_before t p with
    | None -> 0
    | Some (s, _, cls) ->
        let rec skip_space q =
          match unit_before t q with
          | Some (s, _, 0) -> skip_space s
          | _ -> q
        in
        let stop = skip_space (if cls = 0 then s else p) in
        match unit_before t stop with
        | None -> 0
        | Some (_, _, cls) ->
            let rec skip q =
              match unit_before t q with
              | Some (s, _, c) when c = cls -> skip s
              | _ -> q
            in
            skip stop
  in
  let rec go p k = if k <= 0 then p else go (once p) (k - 1) in
  go pos count

let forward_graphemes t pos count =
  let le = line_end t.text pos in
  let rec go p k =
    if k <= 0 || p >= le then p
    else
      let _, stop, _ = unit_at t p in
      go (min stop le) (k - 1)
  in
  go pos count

let backward_graphemes t pos count =
  let ls = line_start t.text pos in
  let rec go p k =
    if k <= 0 || p <= ls then p
    else
      match unit_before t p with
      | Some (s, _, _) -> go (max s ls) (k - 1)
      | None -> p
  in
  go pos count

(* ---- register capture / paste ---- *)

let capture_range t a b linewise =
  let text =
    if b > a then String.sub t.text a (b - a) else ""
  in
  let elements =
    List.filter_map
      (fun e ->
        if e.eend > a && e.estart < b then
          Some (max 0 (e.estart - a), e.eend - e.estart, e.ekind)
        else None)
      t.elements
  in
  let gen = t.next_gen in
  t.next_gen <- gen + 1;
  { rtext = text; rlinewise = linewise;
    relements = elements; rgen = gen }

let capture_lines _t selected =
  (* selected: line contents, padded with empties *)
  String.concat "" (List.map (fun l -> l ^ "\n") selected)


let set_register t reg = t.register <- reg

let image_number label =
  (* "[Image #12]" -> 12 *)
  let n = String.length label in
  if n > 9 && String.sub label 0 8 = "[Image #" then
    int_of_string_opt (String.sub label 8 (n - 9))
  else None

let fresh_label t chosen kind old_label =
  match kind with
  | Image _ ->
      let max_n =
        List.fold_left
          (fun acc e ->
            match e.ekind with
            | Image _ ->
                let label =
                  String.sub t.text e.estart (e.eend - e.estart)
                in
                (match image_number label with
                 | Some n -> max acc n
                 | None -> acc)
            | _ -> acc)
          0 t.elements
      in
      let max_n =
        List.fold_left
          (fun acc label ->
            match image_number label with
            | Some n -> max acc n
            | None -> acc)
          max_n chosen
      in
      "[Image #" ^ string_of_int (max_n + 1) ^ "]"
  | Paste _ ->
      let exists label =
        List.mem label chosen
        || List.exists
             (fun e ->
               String.sub t.text e.estart (e.eend - e.estart)
               = label)
             t.elements
      in
      if not (exists old_label) then old_label
      else
        let rec go k =
          let label = old_label ^ " #" ^ string_of_int k in
          if exists label then go (k + 1) else label
        in
        go 2
  | Mention _ | Atomic -> old_label

(* Insert register [reg] at [pos] as fresh rich
   objects; returns the inserted length. *)
let insert_register_at t pos reg =
  let sorted =
    List.sort (fun (a, _, _) (b, _, _) -> compare a b)
      reg.relements
  in
  let buf = Buffer.create (String.length reg.rtext + 16) in
  let new_elements = ref [] in
  let chosen = ref [] in
  let rec go offset = function
    | [] ->
        Buffer.add_string buf
          (String.sub reg.rtext offset
             (String.length reg.rtext - offset))
    | (off, len, kind) :: rest ->
        if off > offset then
          Buffer.add_string buf
            (String.sub reg.rtext offset (off - offset));
        let old_label = String.sub reg.rtext off len in
        let label = fresh_label t !chosen kind old_label in
        chosen := label :: !chosen;
        let start = pos + Buffer.length buf in
        Buffer.add_string buf label;
        new_elements :=
          { id = fresh_id t; estart = start;
            eend = start + String.length label; ekind = kind }
          :: !new_elements;
        go (off + len) rest
  in
  go 0 sorted;
  let inserted = Buffer.contents buf in
  insert_text_at t pos inserted;
  t.elements <- t.elements @ List.rev !new_elements;
  sort_elements t;
  String.length inserted

let register_content reg =
  if reg.rlinewise && String.length reg.rtext > 0
     && reg.rtext.[String.length reg.rtext - 1] = '\n'
  then String.sub reg.rtext 0 (String.length reg.rtext - 1)
  else reg.rtext

let first_nonblank_offset s =
  let le = line_end s 0 in
  let fnb = first_nonblank s 0 le in
  if fnb >= le && le > 0 then grapheme_prev s le else fnb

(* Paste the live register; [before] is P.  Returns
   true when something was inserted. *)
let paste_register t before =
  let reg = t.register in
  if reg.rtext = "" && not reg.rlinewise then false
  else if reg.rlinewise then begin
    let content = register_content reg in
    let content_reg = { reg with rtext = content } in
    if t.text = "" then begin
      let _ = insert_register_at t 0 content_reg in
      t.cursor <- first_nonblank_offset content
    end
    else if before then begin
      let ls = line_start t.text t.cursor in
      let len = insert_register_at t ls content_reg in
      insert_text_at t ls
        "" ;
      (* insert the separating newline after content *)
      let _ = len in
      insert_text_at t (ls + len) "\n";
      t.cursor <- ls + first_nonblank_offset content
    end
    else begin
      let le = line_end t.text t.cursor in
      insert_text_at t le "\n";
      let _ = insert_register_at t (le + 1) content_reg in
      t.cursor <- le + 1 + first_nonblank_offset content
    end;
    true
  end
  else begin
    let pos =
      if before then t.cursor
      else if t.text = "" then 0
      else
        let _, stop, _ = unit_at t t.cursor in
        min stop (line_end t.text t.cursor)
        |> fun p ->
        if t.cursor < line_end t.text t.cursor then p
        else t.cursor
    in
    let len = insert_register_at t pos reg in
    if before then
      t.cursor <-
        (if len = 0 || String.contains reg.rtext '\n' then pos
         else
           match element_at t (pos + len - 1) with
           | Some e when e.estart >= pos -> e.estart
           | _ -> grapheme_prev t.text (pos + len))
    else begin
      t.cursor <- pos + len;
      clamp_normal_cursor t;
      (* cursor stays after a trailing-space insertion
         when more text follows on the line *)
      if
        pos + len < String.length t.text
        && len > 0
        && reg.rtext.[String.length reg.rtext - 1] = ' '
      then t.cursor <- pos + len
    end;
    len > 0
  end

(* ---- operator ranges ---- *)

type op_range = {
  oa : int;
  ob : int;
  olinewise : bool;
  oselected : string list;
  ovalid : bool;
}

let invalid_range =
  { oa = 0; ob = 0; olinewise = false; oselected = [];
    ovalid = false }

let charwise_range a b =
  { oa = a; ob = b; olinewise = false; oselected = [];
    ovalid = true }

let linewise_range t first_idx last_idx =
  let lines = lines_of t.text in
  let total = List.length lines in
  let first_idx = max 0 first_idx in
  let selected =
    let rec go idx acc =
      if idx > last_idx then List.rev acc
      else
        let content =
          if idx < total then
            let s, e = List.nth lines idx in
            String.sub t.text s (e - s)
          else ""
        in
        go (idx + 1) (content :: acc)
    in
    go first_idx []
  in
  let oa =
    if first_idx < total then fst (List.nth lines first_idx)
    else String.length t.text
  in
  let ob =
    if last_idx < total then
      let _, e = List.nth lines last_idx in
      if e < String.length t.text then e + 1 else e
    else String.length t.text
  in
  { oa; ob; olinewise = true; oselected = selected;
    ovalid = true }

let find_target t kind target count =
  let ls = line_start t.text t.cursor in
  let le = line_end t.text t.cursor in
  let target_cp = first_cp target 0 in
  let matches pos =
    element_at t pos = None && first_cp t.text pos = target_cp
  in
  let rec forward pos k =
    let rec scan p =
      if p >= le then None
      else
        let _, stop, _ = unit_at t p in
        if p > t.cursor && matches p then Some p
        else scan stop
    in
    match scan pos with
    | None -> None
    | Some p ->
        if k <= 1 then Some p
        else
          let saved = t.cursor in
          t.cursor <- p;
          let r = forward p (k - 1) in
          t.cursor <- saved;
          r
  in
  let rec backward pos k =
    let rec scan p =
      if p <= ls then None
      else
        match unit_before t p with
        | Some (s, _, _) ->
            if s < t.cursor && matches s then Some s
            else scan s
        | None -> None
    in
    match scan pos with
    | None -> None
    | Some p ->
        if k <= 1 then Some p
        else
          let saved = t.cursor in
          t.cursor <- p;
          let r = backward p (k - 1) in
          t.cursor <- saved;
          r
  in
  match kind with
  | "f" -> forward t.cursor count
  | "F" -> backward t.cursor count
  | "t" ->
      (match forward t.cursor count with
       | Some p ->
           (match unit_before t p with
            | Some (s, _, _) -> Some (max s t.cursor)
            | None -> Some t.cursor)
       | None -> None)
  | "T" ->
      (match backward t.cursor count with
       | Some p ->
           let _, stop, _ = unit_at t p in
           Some (min stop t.cursor)
       | None -> None)
  | _ -> None

let search_occurrences t pattern =
  if pattern = "" then []
  else
    let n = String.length t.text in
    let m = String.length pattern in
    let rec go i acc =
      if i + m > n then List.rev acc
      else if String.sub t.text i m = pattern then
        (* start must be a grapheme boundary or inside
           an element; end a grapheme boundary or
           inside an element *)
        let start_ok =
          i = 0 || element_at t i <> None
          || grapheme_next t.text (grapheme_prev t.text i) = i
        in
        let end_ok =
          i + m >= n || element_at t (i + m - 1) <> None
          || grapheme_next t.text (grapheme_prev t.text (i + m))
             = i + m
        in
        if start_ok && end_ok then go (i + 1) (i :: acc)
        else go (i + 1) acc
      else go (i + 1) acc
    in
    go 0 []

let search_target t dir pattern =
  let occ = search_occurrences t pattern in
  let adjust pos =
    match element_at t pos with
    | Some e -> e.eend
    | None -> pos
  in
  if dir = "/" then
    match List.find_opt (fun p -> adjust p > t.cursor) occ with
    | Some p -> Some (adjust p, false)
    | None ->
        (match occ with
         | p :: _ -> Some (adjust p, true)
         | [] -> None)
  else
    match
      List.find_opt (fun p -> p < t.cursor) (List.rev occ)
    with
    | Some p -> Some (adjust p, false)
    | None ->
        (match List.rev occ with
         | p :: _ -> Some (adjust p, true)
         | [] -> None)

let rec motion_range t op motion count =
  let cur = t.cursor in
  let ls = line_start t.text cur in
  let le = line_end t.text cur in
  match motion with
  | MWordForward ->
      if op = "c" then begin
        let stop = word_run_end t cur count in
        if cur >= le && t.text <> "" then
          charwise_range cur cur
        else charwise_range cur stop
      end
      else begin
        let target = word_forward_target t cur count in
        let run_end = word_run_end t cur count in
        let cap = line_end t.text run_end in
        ignore le;
        charwise_range cur
          (if count > 1 then min target cap else target)
      end
  | MWordEnd ->
      let target = word_end_target t cur count in
      let _, stop, _ = unit_at t target in
      charwise_range cur stop
  | MWordBack ->
      charwise_range (word_back_target t cur count) cur
  | MLineEnd ->
      let lines = lines_of t.text in
      let idx = line_index_of t.text cur in
      let target_idx = min (idx + count - 1) (List.length lines - 1) in
      let _, e = List.nth lines target_idx in
      charwise_range cur e
  | MLineStart -> charwise_range ls cur
  | MFirstNonBlank ->
      charwise_range (first_nonblank t.text ls le) cur
  | MLeft ->
      if op = "c" then invalid_range
      else if cur <= ls then invalid_range
      else charwise_range (backward_graphemes t cur count) cur
  | MRight ->
      charwise_range cur (forward_graphemes t cur count)
  | MDown ->
      let idx = line_index_of t.text cur in
      if idx + count >= List.length (lines_of t.text)
         && count >= 1
         && idx = List.length (lines_of t.text) - 1
      then invalid_range
      else linewise_range t idx (idx + count)
  | MUp ->
      let idx = line_index_of t.text cur in
      if idx = 0 then invalid_range
      else linewise_range t (max 0 (idx - count)) idx
  | MBufferEnd ->
      let idx = line_index_of t.text cur in
      linewise_range t idx (List.length (lines_of t.text) - 1)
  | MBufferStart ->
      let idx = line_index_of t.text cur in
      linewise_range t 0 idx
  | MLinewiseSelf ->
      let idx = line_index_of t.text cur in
      linewise_range t idx (idx + count - 1)
  | MFind (kind, target) ->
      (match find_target t kind target count with
       | None -> invalid_range
       | Some p ->
           (match kind with
            | "f" ->
                let _, stop, _ = unit_at t p in
                charwise_range cur stop
            | "F" -> charwise_range p cur
            | "t" ->
                let stop =
                  match unit_before t p with
                  | _ -> p
                in
                (* till: range ends at the grapheme
                   before the target, inclusive *)
                let target_pos =
                  match find_target t "f" target count with
                  | Some q -> q
                  | None -> p
                in
                ignore stop;
                charwise_range cur target_pos
            | "T" ->
                let target_pos =
                  match find_target t "F" target count with
                  | Some q -> q
                  | None -> p
                in
                let _, stop, _ = unit_at t target_pos in
                charwise_range stop cur
            | _ -> invalid_range))
  | MSearch (dir, pattern) ->
      (match search_target t dir pattern with
       | None -> invalid_range
       | Some (p, wrapped) ->
           if wrapped && p < cur then begin
             let a =
               let _, stop, _ = unit_at t p in
               stop
             in
             let b =
               let _, stop, _ = unit_at t cur in
               stop
             in
             { (charwise_range a b) with oa = a }
           end
           else if p >= cur then
             if
               p > cur && line_start t.text cur = cur
               && line_start t.text p = p
             then
               linewise_range t
                 (line_index_of t.text cur)
                 (line_index_of t.text p - 1)
             else if p > cur && line_start t.text p = p then
               charwise_range cur (p - 1)
             else charwise_range cur p
           else charwise_range p cur)
  | MSearchNext reverse ->
      (match t.last_search with
       | None -> invalid_range
       | Some (dir, pattern) ->
           let dir =
             if reverse then (if dir = "/" then "?" else "/")
             else dir
           in
           motion_range t op (MSearch (dir, pattern)) count)

let all_empty_lines selected =
  List.for_all (fun l -> l = "") selected


let linewise_register_text t r =
  let text = capture_lines t r.oselected in
  if
    r.ob >= String.length t.text && t.text <> ""
    && t.text.[String.length t.text - 1] <> '\n'
    && String.length text > 0
  then String.sub text 0 (String.length text - 1)
  else text

(* Apply an operator over its motion range.
   Returns (valid, changed).  For change, the caller
   enters insert mode afterwards. *)
let apply_operator t op motion count =
  let r = motion_range t op motion count in
  if not r.ovalid then (false, false)
  else if op = "y" then begin
    if
      r.olinewise && all_empty_lines r.oselected
      && motion <> MLinewiseSelf && t.register.rgen > 0
    then ()
    else if r.olinewise then begin
      let reg =
        { rtext = linewise_register_text t r;
          rlinewise = true;
          relements =
            (capture_range t r.oa r.ob true).relements;
          rgen = t.next_gen }
      in
      t.next_gen <- t.next_gen + 1;
      set_register t reg
    end
    else set_register t (capture_range t r.oa r.ob false);
    if not r.olinewise then t.cursor <- r.oa;
    (true, false)
  end
  else begin
    (* delete / change *)
    let is_cc_single =
      op = "c" && motion = MLinewiseSelf && count = 1
    in
    let suppress_capture =
      r.olinewise && all_empty_lines r.oselected
      && t.register.rgen > 0
    in
    if t.text = "" && r.olinewise then
      (* deleting an empty draft never replaces the
         register; change still enters insert *)
      (true, false)
    else begin
      begin_transaction t;
      if not suppress_capture then begin
        if r.olinewise then begin
          let reg =
            { rtext =
                (if is_cc_single then
                   match r.oselected with
                   | l :: _ -> l
                   | [] -> ""
                 else linewise_register_text t r);
              rlinewise = true;
              relements =
                (capture_range t r.oa r.ob true).relements;
              rgen = t.next_gen }
          in
          t.next_gen <- t.next_gen + 1;
          set_register t reg
        end
        else if r.ob > r.oa then
          set_register t (capture_range t r.oa r.ob false)
      end;
      let changed =
        if is_cc_single then begin
          let ls = line_start t.text t.cursor in
          let le = line_end t.text t.cursor in
          delete_range_raw t ls le;
          t.cursor <- ls;
          le > ls
        end
        else if r.olinewise then begin
          let lines = lines_of t.text in
          let total = List.length lines in
          let first_idx =
            line_index_of t.text (min r.oa (String.length t.text))
          in
          let last_selected = first_idx + List.length r.oselected - 1 in
          let has_following = last_selected < total - 1 in
          if op = "c" then begin
            delete_range_raw t r.oa r.ob;
            if has_following then insert_text_at t r.oa "\n";
            t.cursor <- r.oa;
            true
          end
          else begin
            (* dd: when the selection reaches the last
               line, take the preceding newline too *)
            if
              motion = MLinewiseSelf && (not has_following)
              && r.oa > 0 && r.ob >= String.length t.text
            then begin
              delete_range_raw t (r.oa - 1) r.ob;
              t.cursor <- max 0 (r.oa - 1)
            end
            else begin
              delete_range_raw t r.oa r.ob;
              t.cursor <- r.oa
            end;
            clamp_normal_cursor t;
            (* cursor to first non-blank of the line
               that took the deleted lines' place *)
            let ls = line_start t.text t.cursor in
            let le = line_end t.text t.cursor in
            if t.text <> "" then
              t.cursor <- first_nonblank t.text ls le;
            clamp_normal_cursor t;
            true
          end
        end
        else begin
          let changed = r.ob > r.oa in
          delete_range_raw t r.oa r.ob;
          t.cursor <- r.oa;
          if op = "d" then clamp_normal_cursor t;
          changed
        end
      in
      (true, changed)
    end
  end

