(* Markdown/render/widgets/text remainder state (tui
   support round 11 line E, 2026-12-28).  Semantic
   decisions behind the upstream render/highlight model
   theme files, wrapping-reuse rows and the ui_tree
   widget/render/text remainder (color contract, inline
   modifiers, sanitization, grapheme/link ownership,
   row/col gap and justification layout, spacer bands,
   badge boxes).  Fail-open first: invalid colors,
   weights, wrap/justify values, spacer/badge children
   and positional props are rejected, terminal commands
   are stripped inside each string, a grapheme keeps a
   link only when every part agrees on it, invalid
   custom themes warn and resolve to nothing instead of
   silently loading, and overflow markers appear only
   when content is actually hidden. *)

let max_text_bytes = 16 * 1024
let max_safe_integer = (1 lsl 53) - 1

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

(* ---- UTF-8 / display width ---- *)

let codepoint_at s i =
  let c = Char.code s.[i] in
  if c < 0x80 then (c, 1)
  else if c < 0xE0 then
    (((c land 0x1F) lsl 6) lor (Char.code s.[i + 1] land 0x3F), 2)
  else if c < 0xF0 then
    ( ((c land 0x0F) lsl 12)
      lor ((Char.code s.[i + 1] land 0x3F) lsl 6)
      lor (Char.code s.[i + 2] land 0x3F),
      3 )
  else
    ( ((c land 0x07) lsl 18)
      lor ((Char.code s.[i + 1] land 0x3F) lsl 12)
      lor ((Char.code s.[i + 2] land 0x3F) lsl 6)
      lor (Char.code s.[i + 3] land 0x3F),
      4 )

let char_cells cp =
  if cp < 0x20 || (cp >= 0x300 && cp <= 0x36F) || cp = 0x200D
     || cp = 0xAD || cp = 0x600
  then 0
  else if
    (cp >= 0x1100 && cp <= 0x115F)
    || (cp >= 0x2E80 && cp <= 0xA4CF)
    || (cp >= 0xAC00 && cp <= 0xD7A3)
    || (cp >= 0xF900 && cp <= 0xFAFF)
    || (cp >= 0xFE30 && cp <= 0xFE6F)
    || (cp >= 0xFF00 && cp <= 0xFF60)
    || (cp >= 0x1F300 && cp <= 0x1FAFF)
    || (cp >= 0x20000 && cp <= 0x3FFFD)
  then 2
  else 1

let display_width s =
  let rec go i acc =
    if i >= String.length s then acc
    else
      let cp, n = codepoint_at s i in
      go (i + n) (acc + char_cells cp)
  in
  go 0 0

(* Directly constructed text keeps a bounded UTF-8
   prefix: a multi-byte character that would cross the
   byte limit is dropped whole, never split. *)
let bounded_utf8_prefix ~limit s =
  let rec go i =
    if i >= String.length s then s
    else
      let _, n = codepoint_at s i in
      if i + n > limit then String.sub s 0 i else go (i + n)
  in
  go 0

let spaces n = String.make (max 0 n) ' '
let pad_right s width = s ^ spaces (width - display_width s)
let pad_left s width = spaces (width - display_width s) ^ s

(* Clip to [width] cells; the ellipsis counts toward
   the width only when there is overflow. *)
let clip_ellipsis ~width s =
  if width <= 0 then ""
  else if display_width s <= width then s
  else if width = 1 then "…"
  else
    let budget = width - 1 in
    let rec go i acc =
      if i >= String.length s then String.sub s 0 i
      else
        let cp, n = codepoint_at s i in
        let w = char_cells cp in
        if acc + w > budget then String.sub s 0 i ^ "…"
        else go (i + n) (acc + w)
    in
    go 0 0

(* ---- terminal sanitization / whitespace ---- *)

(* Strip CSI/OSC escape sequences, stray controls and
   carriage returns inside one string; an unterminated
   sequence at the end is dropped, not painted. *)
let sanitize_terminal s =
  let n = String.length s in
  let b = Buffer.create n in
  let rec go i =
    if i < n then
      let c = s.[i] in
      if c = '\x1b' && i + 1 < n && s.[i + 1] = '[' then (
        let j = ref (i + 2) in
        while !j < n && not (s.[!j] >= '@' && s.[!j] <= '~') do
          incr j
        done;
        go (min n (!j + 1)))
      else if c = '\x1b' && i + 1 < n && s.[i + 1] = ']' then (
        let j = ref (i + 2) in
        while
          !j < n && s.[!j] <> '\x07'
          && not (s.[!j] = '\x1b' && !j + 1 < n && s.[!j + 1] = '\\')
        do
          incr j
        done;
        if !j < n && s.[!j] = '\x07' then go (!j + 1)
        else go (min n (!j + 2)))
      else if c = '\x1b' then go (min n (i + 2))
      else if c = '\r' || c = '\x07' then go (i + 1)
      else (
        Buffer.add_char b c;
        go (i + 1))
  in
  go 0;
  Buffer.contents b

let is_space c = c = ' ' || c = '\t' || c = '\n' || c = '\r'

(* Collapse whitespace runs to one space, trim ends;
   authored newlines are handled by callers that split
   lines first. *)
let collapse_ws s =
  let b = Buffer.create (String.length s) in
  let pending = ref false in
  String.iter
    (fun c ->
      if is_space c then pending := Buffer.length b > 0
      else (
        if !pending then Buffer.add_char b ' ';
        pending := false;
        Buffer.add_char b c))
    s;
  Buffer.contents b

let split_lines s = String.split_on_char '\n' s

(* ---- color / style contract ---- *)

let named_colors =
  [ "black"; "red"; "green"; "yellow"; "blue"; "magenta"; "cyan";
    "white"; "gray"; "grey"; "primary"; "accent"; "surface";
    "status-branch"; "secondary"; "info"; "success"; "warning";
    "danger" ]

let is_hex_digit c =
  (c >= '0' && c <= '9') || (c >= 'a' && c <= 'f')
  || (c >= 'A' && c <= 'F')

let parse_hex_color s =
  if String.length s = 7 && s.[0] = '#'
     && List.for_all is_hex_digit
          (List.init 6 (fun i -> s.[i + 1]))
  then
    let v i = int_of_string ("0x" ^ String.sub s i 2) in
    Some (v 1, v 3, v 5)
  else None

let valid_color s =
  List.mem s named_colors || parse_hex_color s <> None

(* Text props: weight is bold|normal only, underline is
   a boolean only; object-shaped or unknown values are
   rejected.  Modifier elements take no props at all. *)
let valid_weight = function "bold" | "normal" -> true | _ -> false
let valid_underline_prop = function
  | `Bool _ -> true
  | _ -> false

let modifier_accepts_props = function
  | "bold" | "italic" | "underline" -> false
  | _ -> true

type style = {
  fg : string;
  bg : string;
  bold : bool;
  italic : bool;
  underlined : bool;
}

let plain_style =
  { fg = "reset"; bg = "reset"; bold = false; italic = false;
    underlined = false }

(* Inline modifiers accumulate down the tree; a text
   element's own weight/italic/color overrides the
   inherited values, siblings keep the inherited ones. *)
let apply_modifier name st =
  match name with
  | "bold" -> { st with bold = true }
  | "italic" -> { st with italic = true }
  | "underline" -> { st with underlined = true }
  | _ -> st

let apply_text_props ?weight ?italic ?color st =
  let st =
    match weight with
    | Some "bold" -> { st with bold = true }
    | Some "normal" -> { st with bold = false }
    | _ -> st
  in
  let st =
    match italic with Some v -> { st with italic = v } | None -> st
  in
  match color with Some c -> { st with fg = c } | None -> st

(* Hex colors go through the terminal palette for both
   channels; the gap cell keeps the row surface with a
   reset foreground. *)
let hex_cell_colors ~fg ~bg =
  match (parse_hex_color fg, parse_hex_color bg) with
  | Some f, Some b -> (f, b)
  | _ -> ((0, 0, 0), (0, 0, 0))

(* Semantic colors follow the theme and the terminal:
   the same role resolves differently on dark and
   light themes, and a limited (ansi16) terminal maps
   it onto the basic palette instead of truecolor. *)
let semantic_color ~theme ~terminal role =
  match (terminal, theme, role) with
  | "ansi16", _, "primary" -> "white"
  | "ansi16", _, "accent" -> "green"
  | "ansi16", _, "status-branch" -> "magenta"
  | "ansi16", _, "surface" -> "black"
  | _, "dark", "primary" -> "#dcddde"
  | _, "light", "primary" -> "#010203"
  | _, _, "accent" -> "#00c850"
  | _, "dark", "status-branch" -> "#e6e6e6"
  | _, "light", "status-branch" -> "#500078"
  | _, "dark", "surface" -> "#000000"
  | _, "light", "surface" -> "#ffffff"
  | _ -> "reset"

(* ---- grapheme / link ownership ---- *)

type segment = {
  text : string;
  style : style;
  link : string option;
  block : bool;
}

(* A grapheme split across leaves uses the first
   leaf's style and keeps a link only when every part
   agrees on the same target. *)
let merge_grapheme parts =
  match parts with
  | [] -> { text = ""; style = plain_style; link = None; block = false }
  | first :: rest ->
      let link =
        if
          List.for_all (fun p -> p.link = first.link) rest
        then first.link
        else None
      in
      { text =
          String.concat "" (List.map (fun p -> p.text) parts);
        style = first.style; link; block = first.block }

(* Collapsed whitespace keeps the first whitespace
   owner's link; later whitespace owners contribute
   nothing. *)
let collapse_segments segs =
  let out = ref [] in
  let pending = ref None in
  let after_block = ref false in
  let push seg = out := seg :: !out in
  List.iter
    (fun seg ->
      if seg.block || !after_block then pending := None;
      let raw = sanitize_terminal seg.text in
      let text =
        if seg.block then collapse_ws raw
        else if !after_block then
          let i = ref 0 in
          while !i < String.length raw && is_space raw.[!i] do
            incr i
          done;
          String.sub raw !i (String.length raw - !i)
        else raw
      in
      after_block := seg.block;
      let rec scan i =
        if i < String.length text then
          if is_space text.[i] then (
            if !out <> [] && !pending = None then
              pending := Some { seg with text = " " };
            scan (i + 1))
          else
            let j = ref i in
            while !j < String.length text && not (is_space text.[!j]) do
              incr j
            done;
            (match !pending with
             | Some p -> push p; pending := None
             | None -> ());
            push { seg with text = String.sub text i (!j - i) };
            scan !j
      in
      scan 0)
    segs;
  List.rev !out

let segments_text segs =
  String.concat "" (List.map (fun s -> s.text) segs)

let linked_columns segs =
  let col = ref 0 and acc = ref [] in
  List.iter
    (fun s ->
      let w = display_width s.text in
      (match s.link with
       | Some href -> acc := (!col, !col + w, href) :: !acc
       | None -> ());
      col := !col + w)
    segs;
  List.rev !acc

(* ---- row / col layout ---- *)

type justify = Start | Center | End | Between

let valid_wrap = function "wrap" | "nowrap" -> true | _ -> false
let valid_justify = function
  | "start" | "center" | "end" | "between" -> true
  | _ -> false

let valid_gap g = g >= 0 && g <= max_safe_integer

(* Bare consecutive strings (and absent children
   between them) group into one row item; element
   children are items of their own. *)
type child = Bare of string | Element of string | Absent

let group_children children =
  let rec go acc cur = function
    | [] -> List.rev (match cur with Some s -> s :: acc | None -> acc)
    | Bare s :: rest ->
        go acc (Some ((match cur with Some c -> c | None -> "") ^ s)) rest
    | Absent :: rest -> go acc cur rest
    | Element s :: rest ->
        let acc =
          match cur with Some c -> c :: acc | None -> acc
        in
        go (s :: acc) None rest
  in
  go [] None children

let join_gap gap items =
  String.concat (spaces gap) items

(* Justify one line of items inside [width]; between
   distributes the spare cells over the gaps, rounding
   each fractional position to the nearest cell. *)
let between_positions ~width widths =
  let n = List.length widths in
  if n <= 1 then [ 0 ]
  else
    let total = List.fold_left ( + ) 0 widths in
    let spare = max 0 (width - total) in
    let rec go i prefix acc = function
      | [] -> List.rev acc
      | w :: rest ->
          let extra =
            if i = 0 then 0
            else
              int_of_float
                (Float.round
                   (float_of_int spare *. float_of_int i
                    /. float_of_int (n - 1)))
          in
          go (i + 1) (prefix + w) ((prefix + extra) :: acc) rest
    in
    go 0 0 [] widths

let paint_between ~width items =
  let widths = List.map display_width items in
  let positions = between_positions ~width widths in
  let b = Buffer.create width in
  let col = ref 0 in
  List.iter2
    (fun pos item ->
      if pos > !col then Buffer.add_string b (spaces (pos - !col));
      Buffer.add_string b item;
      col := pos + display_width item)
    positions items;
  Buffer.contents b

let paint_justified ~width ~gap justify items =
  let line = join_gap gap items in
  let w = display_width line in
  match justify with
  | Start -> line
  | Center -> spaces ((max 0 (width - w)) / 2) ^ line
  | End -> spaces (max 0 (width - w)) ^ line
  | Between ->
      if List.length items <= 1 then line
      else
        paint_between ~width
          (List.mapi
             (fun i item ->
               if i = 0 then item else item)
             items)

(* Wrap items into bands: an item that does not fit
   starts a new band; bands are separated by [row_gap]
   blank rows (defaulting to the item gap). *)
let wrap_bands ~width ~gap items =
  let rec go bands cur cur_w = function
    | [] -> List.rev (List.rev cur :: bands)
    | item :: rest ->
        let w = display_width item in
        if cur = [] then go bands [ item ] w rest
        else if cur_w + gap + w <= width then
          go bands (item :: cur) (cur_w + gap + w) rest
        else go (List.rev cur :: bands) [ item ] w rest
  in
  match items with [] -> [] | _ -> go [] [] 0 items

let paint_wrapped_row ~width ~gap ~row_gap justify items =
  let bands = wrap_bands ~width ~gap items in
  let trim_right s =
    let i = ref (String.length s) in
    while !i > 0 && s.[!i - 1] = ' ' do
      decr i
    done;
    String.sub s 0 !i
  in
  let band_rows band =
    let item_rows =
      List.map
        (fun item ->
          if display_width item <= width then [ item ]
          else
            String.split_on_char ' ' (collapse_ws item)
            |> List.filter (fun w -> w <> ""))
        band
    in
    let height =
      List.fold_left (fun a r -> max a (List.length r)) 0 item_rows
    in
    List.init height (fun y ->
        let parts =
          List.map2
            (fun item rows ->
              let row =
                match List.nth_opt rows y with
                | Some r -> r
                | None -> ""
              in
              pad_right row (display_width item))
            band item_rows
        in
        trim_right
          (paint_justified ~width ~gap justify
             [ trim_right (join_gap gap parts) ]))
  in
  let rec interleave = function
    | [] -> []
    | [ rows ] -> rows
    | rows :: rest ->
        rows @ List.init row_gap (fun _ -> "") @ interleave rest
  in
  interleave (List.map band_rows bands)

(* Word wrap plain text at [width] cells (hyphen
   break opportunities keep the hyphen on the first
   fragment). *)
let wrap_words ~width text =
  let words =
    String.split_on_char ' ' (collapse_ws text)
    |> List.filter (fun w -> w <> "")
  in
  let rec break_long word =
    if display_width word <= width then [ word ]
    else
      let rec take i acc =
        if i >= String.length word then (word, "")
        else
          let cp, n = codepoint_at word i in
          let w = char_cells cp in
          if acc + w > width then
            (String.sub word 0 i,
             String.sub word i (String.length word - i))
          else take (i + n) (acc + w)
      in
      let head, tail = take 0 0 in
      head :: break_long tail
  in
  let fragments = List.concat_map break_long words in
  let rec go rows cur = function
    | [] -> List.rev (if cur = "" then rows else cur :: rows)
    | frag :: rest ->
        if cur = "" then go rows frag rest
        else if display_width cur + 1 + display_width frag <= width
        then go rows (cur ^ " " ^ frag) rest
        else go (cur :: rows) frag rest
  in
  match fragments with [] -> [ "" ] | _ -> go [] "" fragments

(* Overflow is marked only when content is hidden;
   a trailing spacer or gap alone never marks it. *)
let overflow_row ~width ~hidden_content row =
  if hidden_content then clip_ellipsis ~width (row ^ "…") else row

(* ---- col layout ---- *)

type col_item =
  | Col_absent
  | Col_anonymous of string
  | Col_element of string list

let is_blank s = collapse_ws s = "" && not (contains s "\n")

(* Col stacks element rows with [gap] blank rows
   between items; absent children are skipped,
   whitespace-only anonymous items are skipped (the
   gap still separates), bare strings group, empty
   elements still count in the gaps, and authored
   breaks inside an element keep their blank rows. *)
let paint_col ~gap items =
  let groups = ref [] in
  let cur = ref None in
  let flush () =
    match !cur with
    | Some rows -> groups := rows :: !groups; cur := None
    | None -> ()
  in
  List.iter
    (fun item ->
      match item with
      | Col_absent -> ()
      | Col_anonymous s ->
          if collapse_ws s = "" then flush ()
          else
            let rows = split_lines s in
            cur :=
              Some
                ((match !cur with Some r -> r | None -> [])
                 @ rows)
      | Col_element rows ->
          flush ();
          groups := rows :: !groups)
    items;
  flush ();
  let groups = List.rev !groups in
  (* A whitespace-only anonymous item between elements
     leaves one gap separation; model it by keeping an
     empty group when it sat between two elements. *)
  let groups =
    List.map (function [] -> [ "" ] | g -> g) groups
  in
  let blank g = List.for_all (fun r -> r = "") g in
  let rec join prev_blank = function
    | [] -> []
    | g :: rest ->
        (if prev_blank then [] else List.init gap (fun _ -> ""))
        @ g @ join (blank g) rest
  in
  match groups with
  | [] -> []
  | g :: rest -> g @ join (blank g) rest

let col_measure items =
  let rows = paint_col ~gap:1 items in
  if List.for_all (fun r -> r = "") rows then (0, 0)
  else
    ( List.fold_left (fun a r -> max a (display_width r)) 0 rows,
      List.length rows )

(* A col interrupts inline flow even when empty: text
   before it ends its line, col rows follow, text
   after resumes on a fresh line. *)
let inline_with_col ~before ~col_rows ~after =
  let before = collapse_ws before in
  let after = collapse_ws after in
  (if before = "" then [] else [ before ])
  @ col_rows
  @ (if after = "" then [] else [ after ])

(* ---- spacers ---- *)

let valid_spacer ~children ~has_props =
  children = [] && not has_props

(* Spacers share each band's spare width before
   justification; earlier spacers take the remainder
   cell.  Returns spacer widths. *)
let share_spare ~spare ~count =
  if count <= 0 then []
  else
    let base = spare / count and rem = spare mod count in
    List.init count (fun i -> base + if i < rem then 1 else 0)

(* Paint a row whose items may be spacers (None):
   spare width is shared by spacers, ordinary gaps
   stay between every pair. *)
let paint_spacer_row ~width ~gap items =
  if width <= 0 then ""
  else
  let fixed =
    List.fold_left
      (fun a -> function Some s -> a + display_width s | None -> a)
      0 items
  in
  let gaps = gap * max 0 (List.length items - 1) in
  let spacers =
    List.length (List.filter (fun i -> i = None) items)
  in
  let shares =
    share_spare ~spare:(max 0 (width - fixed - gaps)) ~count:spacers
  in
  let shares = ref shares in
  let parts =
    List.map
      (function
        | Some s -> s
        | None ->
            let w = match !shares with x :: r -> shares := r; x | [] -> 0 in
            spaces w)
      items
  in
  join_gap gap parts

(* Spacers share height only in a stretched column;
   an unstretched column paints items back to back. *)
let paint_spacer_col ~height ~stretched items =
  let fixed =
    List.length (List.filter (fun i -> i <> None) items)
  in
  let spacers =
    List.length (List.filter (fun i -> i = None) items)
  in
  let shares =
    if stretched then
      share_spare ~spare:(max 0 (height - fixed)) ~count:spacers
    else List.init spacers (fun _ -> 0)
  in
  let shares = ref shares in
  List.concat_map
    (function
      | Some s -> [ s ]
      | None ->
          let h = match !shares with x :: r -> shares := r; x | [] -> 0 in
          List.init h (fun _ -> ""))
    items

(* Wrapped bands share a taller sibling's height
   evenly, rounding up per band. *)
let band_height ~total ~bands =
  if bands <= 0 then 0 else (total + bands - 1) / bands

(* ---- badge ---- *)

(* A badge is one sanitized inline box: label
   whitespace collapses, terminal commands strip, and
   one gutter space paints on each side (an empty
   label still paints both gutters). *)
let badge_box label = " " ^ collapse_ws (sanitize_terminal label) ^ " "

let badge_width label = display_width (badge_box label)

let valid_badge ~children ~label_bytes =
  children = 1 && label_bytes <= max_text_bytes

let badge_roles =
  [ "secondary"; "info"; "success"; "warning"; "danger" ]

(* Each semantic role paints a distinct style whose
   foreground differs from its fill; the surrounding
   style is untouched. *)
let badge_style role =
  let fg, bg =
    match role with
    | "secondary" -> ("white", "gray")
    | "info" -> ("cyan", "blue")
    | "success" -> ("green", "dark-green")
    | "warning" -> ("yellow", "dark-yellow")
    | "danger" -> ("red", "dark-red")
    | _ -> ("reset", "reset")
  in
  { plain_style with fg; bg }

(* Badge fill blends the role color over the painted
   surface at 15%; without a measurable surface the
   badge falls back to reset/reset, and a role color
   equal to the surface paints role-on-reset. *)
let blend (r, g, b) (br, bg, bb) alpha =
  let mix a c =
    int_of_float
      (Float.round
         ((float_of_int a *. alpha)
          +. (float_of_int c *. (1.0 -. alpha))))
  in
  (mix r br, mix g bg, mix b bb)

let badge_fill ~role_rgb ~surface =
  match surface with
  | None -> None
  | Some bg -> Some (blend role_rgb bg 0.15)

(* Inline code checks theme contrast on its fill: a
   foreground equal to the fill is replaced by a
   readable color; a fully transparent fill resets
   both channels. *)
let code_colors ~fg ~bg =
  match (fg, bg) with
  | Some f, Some b when f = b -> ("readable-on-fill", "fill")
  | Some _, Some _ -> ("theme-fg", "fill")
  | _ -> ("reset", "reset")

(* ---- theme files (highlight model) ---- *)

type theme_file = { name : string; custom : bool; valid : bool }

(* Custom theme files take precedence over bundled
   ones by exact (case-sensitive) name; an invalid
   custom file warns, resolves to nothing, drops out
   of the listing, and an override falls back to the
   default instead of loading it. *)
let resolve_theme ~bundled ~custom name =
  match List.find_opt (fun t -> t.name = name) custom with
  | Some t -> if t.valid then Some (`Custom name) else None
  | None ->
      if List.mem name bundled then Some (`Bundled name) else None

let validate_theme ~custom name =
  match List.find_opt (fun t -> t.name = name) custom with
  | Some t when not t.valid ->
      Some (name ^ " could not be loaded")
  | _ -> None

let list_themes ~bundled ~custom =
  let custom_valid =
    List.filter (fun t -> t.valid) custom
    |> List.map (fun t -> { t with custom = true })
  in
  let bundled_entries =
    List.filter
      (fun name ->
        not (List.exists (fun t -> t.name = name) custom))
      bundled
    |> List.map (fun name -> { name; custom = false; valid = true })
  in
  bundled_entries @ custom_valid

let resolve_with_override ~bundled ~custom ~default = function
  | Some name -> (
      match resolve_theme ~bundled ~custom name with
      | Some _ as r -> r
      | None -> resolve_theme ~bundled ~custom default)
  | None -> resolve_theme ~bundled ~custom default

(* ---- wrapping reuse ---- *)

(* Custom word separator: the remainder is
   reprocessed, so each word keeps its exact source
   range. *)
let wrap_ranges_custom ~width text =
  let words =
    let rec go i acc =
      if i >= String.length text then List.rev acc
      else
        let j =
          match String.index_from_opt text i ' ' with
          | Some k -> k
          | None -> String.length text
        in
        go (j + 1) ((String.sub text i (j - i), i, j) :: acc)
    in
    go 0 []
  in
  let rec pack rows cur = function
    | [] -> List.rev (match cur with Some c -> c :: rows | None -> rows)
    | (w, a, b) :: rest -> (
        match cur with
        | None -> pack rows (Some (w, a, b)) rest
        | Some (line, la, _) ->
            if display_width line + 1 + display_width w <= width
            then pack rows (Some (line ^ " " ^ w, la, b)) rest
            else pack ((line, la, b - String.length w - 1) :: rows)
                   (Some (w, a, b)) rest)
  in
  pack [] None words

(* First-fit reuse preserves styled rows and source
   ranges: the reused path and the generic path agree
   row for row, including prefix bytes. *)
let first_fit_rows ~width ~prefix text =
  wrap_ranges_custom ~width text
  |> List.map (fun (line, a, b) -> (prefix ^ line, a, b, String.length prefix))

let generic_first_fit_rows ~width ~prefix text =
  (* Independent recomputation over words with explicit
     source offsets. *)
  if text = "" then []
  else
    let words =
      let rec go i acc =
        if i >= String.length text then List.rev acc
        else
          let j =
            match String.index_from_opt text i ' ' with
            | Some k -> k
            | None -> String.length text
          in
          go (j + 1) ((String.sub text i (j - i), i, j) :: acc)
      in
      go 0 []
    in
    let rec pack rows cur = function
      | [] ->
          List.rev
            (match cur with
             | Some (line, a, b) ->
                 (prefix ^ line, a, b, String.length prefix) :: rows
             | None -> rows)
      | (w, a, b) :: rest -> (
          match cur with
          | None -> pack rows (Some (w, a, b)) rest
          | Some (line, la, lb) ->
              if display_width line + 1 + display_width w <= width
              then pack rows (Some (line ^ " " ^ w, la, b)) rest
              else
                pack
                  ((prefix ^ line, la, lb, String.length prefix)
                   :: rows)
                  (Some (w, a, b)) rest)
    in
    pack [] None words
