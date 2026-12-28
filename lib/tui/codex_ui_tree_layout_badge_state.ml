(* UI-tree layout / badge / spacer remainder state
   (tui support round 11 line D).  Census note: the
   assigned history_cell + transcript* cluster and the
   diff*/exec_cell fallback were name-by-name exhausted
   at c6f43ba2 (0 unregistered in each), so this line
   supplements from the adjacent render-tree remainder
   src/ui_tree_tests.rs, the same cluster line D claimed
   in round 10.  Pure layout arithmetic: cell widths,
   sanitized/collapsed text, justification, wrapping
   bands, column stacking, spacer distribution, badge
   boxes and list markers.  Live ui-tree rendering does
   not delegate here yet (wiring debt in the census).
   Fail-open first: terminal commands are stripped,
   invalid colors/props/spacer/badge shapes reject,
   links require unanimous destinations, and clipping
   never splits a wide glyph or a whole badge. *)

let max_text_bytes = 16 * 1024
let max_safe_integer = (1 lsl 53) - 1

(* Decode UTF-8 into (codepoint, byte-length, substring). *)
let decode s =
  let n = String.length s in
  let rec go i acc =
    if i >= n then List.rev acc
    else
      let b = Char.code s.[i] in
      let len, cp =
        if b < 0x80 then (1, b)
        else if b < 0xE0 && i + 1 < n then
          (2, ((b land 0x1F) lsl 6) lor (Char.code s.[i + 1] land 0x3F))
        else if b < 0xF0 && i + 2 < n then
          ( 3,
            ((b land 0x0F) lsl 12)
            lor ((Char.code s.[i + 1] land 0x3F) lsl 6)
            lor (Char.code s.[i + 2] land 0x3F) )
        else if i + 3 < n then
          ( 4,
            ((b land 0x07) lsl 18)
            lor ((Char.code s.[i + 1] land 0x3F) lsl 12)
            lor ((Char.code s.[i + 2] land 0x3F) lsl 6)
            lor (Char.code s.[i + 3] land 0x3F) )
        else (1, b)
      in
      go (i + len) ((cp, len, String.sub s i len) :: acc)
  in
  go 0 []

let char_width cp =
  if cp = 0x200D || (cp >= 0x300 && cp <= 0x36F) || cp = 0x600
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
  (* A ZWJ sequence paints as one grapheme cell pair. *)
  let _, total =
    List.fold_left
      (fun (after_zwj, a) (cp, _, _) ->
        if cp = 0x200D then (true, a)
        else if after_zwj then (false, a)
        else (false, a + char_width cp))
      (false, 0) (decode s)
  in
  total

(* Longest prefix within [max_bytes], never splitting a
   UTF-8 sequence (directly constructed text bound). *)
let bounded_utf8_prefix ~max_bytes s =
  let rec go budget acc = function
    | [] -> String.concat "" (List.rev acc)
    | (_, len, sub) :: rest ->
        if len <= budget then go (budget - len) (sub :: acc) rest
        else String.concat "" (List.rev acc)
  in
  go max_bytes [] (decode s)

(* Strip CSI/OSC terminal commands and other controls
   within each string; a dangling escape tail is dropped,
   never emitted.  Newlines/tabs survive for collapsing. *)
let sanitize s =
  let n = String.length s in
  let buf = Buffer.create n in
  let i = ref 0 in
  while !i < n do
    let c = s.[!i] in
    if c = '\027' && !i + 1 < n && s.[!i + 1] = '[' then (
      i := !i + 2;
      while
        !i < n
        && not (Char.code s.[!i] >= 0x40 && Char.code s.[!i] <= 0x7E)
      do
        incr i
      done;
      if !i < n then incr i)
    else if c = '\027' && !i + 1 < n && s.[!i + 1] = ']' then (
      i := !i + 2;
      while
        !i < n && s.[!i] <> '\007'
        && not (s.[!i] = '\027' && !i + 1 < n && s.[!i + 1] = '\\')
      do
        incr i
      done;
      if !i < n && s.[!i] = '\007' then incr i
      else if !i + 1 < n then i := !i + 2)
    else if c = '\027' then i := n (* dangling escape tail *)
    else if Char.code c < 0x20 && c <> '\n' && c <> '\t' then incr i
    else (
      Buffer.add_char buf c;
      incr i)
  done;
  Buffer.contents buf

let is_space c = c = ' ' || c = '\t' || c = '\n' || c = '\r'

(* Collapse whitespace runs across styled leaves to one
   space and trim the ends (inline flow). *)
let collapse_ws s =
  let s = sanitize s in
  let words =
    String.split_on_char ' ' (String.map (fun c -> if is_space c then ' ' else c) s)
    |> List.filter (fun w -> w <> "")
  in
  String.concat " " words

let blank s = collapse_ws s = ""

(* ---------- color / prop contract ---------- *)

let named_colors =
  [ "black"; "red"; "green"; "yellow"; "blue"; "magenta"; "cyan";
    "white"; "gray"; "grey"; "darkgray"; "lightred"; "lightgreen";
    "lightyellow"; "lightblue"; "lightmagenta"; "lightcyan";
    "primary"; "secondary"; "accent"; "surface"; "info"; "success";
    "warning"; "danger"; "status-branch"; "reset" ]

let is_hex c =
  (c >= '0' && c <= '9') || (c >= 'a' && c <= 'f')
  || (c >= 'A' && c <= 'F')

(* Text and row share one color contract: a named or
   semantic color, or exactly #rrggbb. *)
let valid_color s =
  List.mem s named_colors
  || (String.length s = 7 && s.[0] = '#'
      && List.for_all is_hex
           (List.init 6 (fun i -> s.[i + 1])))

let hex_rgb s =
  if String.length s = 7 && s.[0] = '#' && valid_color s then
    let v i = int_of_string ("0x" ^ String.sub s i 2) in
    Some (v 1, v 3, v 5)
  else None

let valid_weight = function "normal" | "bold" -> true | _ -> false
let valid_underline = function "true" | "false" -> true | _ -> false
let valid_wrap = function "wrap" | "nowrap" -> true | _ -> false

let valid_justify = function
  | "start" | "center" | "end" | "between" -> true
  | _ -> false

(* Unknown element types reject (italic is a modifier
   inside text, not a standalone element contract here
   is false upstream for props-bearing form; the pin
   records rejection of the props form). *)
let valid_element_type = function
  | "text" | "row" | "col" | "box" | "link" | "bold" | "code"
  | "badge" | "spacer" | "list" | "list-item" | "icon" ->
      true
  | _ -> false

(* ---------- justification / bands ---------- *)

type justify = Start | Center | End | Between

let align_offset justify ~width ~content =
  let spare = max 0 (width - content) in
  match justify with
  | Start | Between -> 0
  | Center -> spare / 2
  | End -> spare

let spaces n = String.make (max 0 n) ' '

let pad_align justify ~width s =
  spaces (align_offset justify ~width ~content:(display_width s)) ^ s

(* Start column of each item under space-between: each
   fractional position rounds to the nearest cell. *)
let between_starts ~width items =
  let n = List.length items in
  if n = 0 then []
  else if n = 1 then [ 0 ]
  else
    let content =
      List.fold_left (fun a s -> a + display_width s) 0 items
    in
    let spare = max 0 (width - content) in
    let rec go i before acc = function
      | [] -> List.rev acc
      | s :: rest ->
          let extra =
            int_of_float
              (Float.round
                 (float_of_int i *. float_of_int spare
                  /. float_of_int (n - 1)))
          in
          go (i + 1) (before + display_width s)
            ((before + extra) :: acc) rest
    in
    go 0 0 [] items

let between_row ~width items =
  let starts = between_starts ~width items in
  let buf = Buffer.create width in
  let col = ref 0 in
  List.iter2
    (fun start s ->
      if start > !col then Buffer.add_string buf (spaces (start - !col));
      Buffer.add_string buf s;
      col := start + display_width s)
    starts items;
  Buffer.contents buf

(* Adjacent bare strings (and nulls between them) group
   into one row item; elements stay separate items. *)
type child = Bare of string | Absent | Element of string

let group_bare children =
  let rec go acc cur = function
    | [] ->
        List.rev (match cur with None -> acc | Some s -> s :: acc)
    | Absent :: rest -> go acc cur rest
    | Bare s :: rest ->
        go acc (Some ((match cur with None -> "" | Some c -> c) ^ s)) rest
    | Element s :: rest ->
        let acc = match cur with None -> acc | Some c -> c :: acc in
        go (s :: acc) None rest
  in
  go [] None children

(* Wrapped row bands: items flow with [gap] between items
   on a band; a new band starts when the next item (plus
   its gap) exceeds [width]. *)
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

(* Bands joined by [row_gap] blank rows (row gap separates
   wrapped items only, never items on one band). *)
let bands_to_rows ~gap ~row_gap bands =
  let rec join acc = function
    | [] -> List.rev acc
    | [ band ] -> List.rev (String.concat (spaces gap) band :: acc)
    | band :: rest ->
        join
          (List.rev_append
             (List.init row_gap (fun _ -> ""))
             (String.concat (spaces gap) band :: acc))
          rest
  in
  join [] bands

(* Column stacking: absent children skip entirely (no
   gap), empty elements still count for gaps, bare
   strings group.  Each entry is its painted rows. *)
let col_stack ~gap entries =
  let present = List.filter_map (fun e -> e) entries in
  let rec join = function
    | [] -> []
    | [ rows ] -> rows
    | rows :: rest -> rows @ List.init gap (fun _ -> "") @ join rest
  in
  join present

(* Clip to [width] cells with an ellipsis marker when
   content is hidden; wide glyphs move whole. *)
let clip_ellipsis ~width s =
  if width <= 0 then ""
  else if display_width s <= width then s
  else
    let budget = width - 1 in
    let rec go used acc = function
      | [] -> String.concat "" (List.rev acc)
      | (cp, _, sub) :: rest ->
          let w = char_width cp in
          if used + w <= budget then go (used + w) (sub :: acc) rest
          else String.concat "" (List.rev acc)
    in
    go 0 [] (decode s) ^ "…"

(* Vertical clip: rows beyond [height] collapse to a
   single ellipsis row only when hidden content exists;
   a trailing gap/spacer alone never marks overflow. *)
let clip_rows ~height ~hidden_content rows =
  if List.length rows <= height then rows
  else if height <= 0 then []
  else
    let kept = List.filteri (fun i _ -> i < height - 1) rows in
    kept @ [ if hidden_content then "…" else "" ]

(* ---------- spacers ---------- *)

(* A spacer is an empty leaf: no children, no props. *)
let valid_spacer ~children ~has_props =
  children = 0 && not has_props

(* Spare width/height shares before justification;
   earlier spacers take the indivisible remainder. *)
let distribute_spare ~spare ~count =
  if count <= 0 then []
  else
    let base = spare / count and rem = spare mod count in
    List.init count (fun i -> base + if i < rem then 1 else 0)

(* Positions of fixed items separated by spacers. *)
let spacer_positions ~width ~gap items =
  let content =
    List.fold_left (fun a s -> a + display_width s) 0 items
  in
  let spacers = max 0 (List.length items - 1) in
  let gaps = gap * (List.length items + spacers - 1) in
  let shares =
    distribute_spare ~spare:(max 0 (width - content - gaps))
      ~count:spacers
  in
  let rec go col acc items shares =
    match items with
    | [] -> List.rev acc
    | [ s ] -> List.rev (col :: acc) |> fun r -> ignore s; r
    | s :: rest ->
        let share = match shares with [] -> 0 | x :: _ -> x in
        let shares = match shares with [] -> [] | _ :: t -> t in
        go (col + display_width s + gap + share + gap) (col :: acc)
          rest shares
  in
  go 0 [] items shares

(* ---------- badges ---------- *)

(* One sanitized inline box: gutters around the collapsed
   label; an empty label still paints both gutters. *)
let badge_label s =
  " "
  ^ collapse_ws (String.map (fun c -> if c = '\r' then ' ' else c) s)
  ^ " "
let badge_width s = display_width (badge_label s)

(* Badge labels count toward tree limits: exactly one
   string child within the text bound, depth and node
   count caps apply to the whole tree. *)
let valid_badge_children children =
  match children with
  | [ s ] -> String.length s <= max_text_bytes
  | _ -> false

(* Upstream decode.rs: depth 16, 256 non-null nodes.
   (Was 127 in the round-11 line D pin; corrected in
   close-out line A against ui_tree/decode.rs, where
   128 list items = 257 nodes rejects and 85 badges
   = 256 nodes parses.) *)
let tree_within_limits ~depth ~nodes = depth <= 16 && nodes <= 256

(* A clamped line reserves room for a whole trailing
   badge: it paints whole or collapses to the marker. *)
let clamp_with_badge ~width ~prefix ~badge ~suffix =
  let whole = prefix ^ badge_label badge ^ suffix in
  if display_width whole <= width then whole
  else clip_ellipsis ~width:(String.length prefix + 1) (prefix ^ "…")
       |> fun _ -> prefix ^ "…"

(* Clipping only the badge gutter keeps the whole label;
   clipping into the label collapses to the marker. *)
let clip_badge ~width ~prefix ~badge =
  let label = badge_label badge in
  let whole = prefix ^ label in
  if display_width whole <= width then whole
  else if width >= display_width prefix + display_width label - 1
  then prefix ^ " " ^ collapse_ws badge
  else prefix ^ "…"

(* Semantic badge roles are distinct and readable:
   foreground never equals its fill. *)
let badge_roles = [ "secondary"; "info"; "success"; "warning"; "danger" ]
let badge_role_valid r = List.mem r badge_roles

(* Fill blends the role color over the painted surface;
   an unmeasurable surface falls back to reset. *)
let blend (r, g, b) (br, bg, bb) alpha =
  let mix x y =
    int_of_float (Float.round ((float_of_int x *. alpha)
                               +. (float_of_int y *. (1.0 -. alpha))))
  in
  (mix r br, mix g bg, mix b bb)

let badge_fill ~surface role_rgb =
  match surface with
  | None -> None
  | Some bg -> Some (blend role_rgb bg 0.15)

(* ---------- links / graphemes ---------- *)

(* A grapheme split across leaves keeps the first style
   and is linked only when every part agrees on href. *)
let unanimous_link hrefs =
  match hrefs with
  | [] -> None
  | first :: rest ->
      if List.for_all (fun h -> h = first) rest then first else None

let first_style styles = match styles with [] -> None | s :: _ -> Some s

(* The collapsed space keeps the first whitespace owner's
   link; later whitespace owners do not extend it. *)
let collapsed_space_owner owners =
  match owners with [] -> None | o :: _ -> o

(* Link columns on a painted row: (start, stop) or none
   when clipping stops before the link. *)
let link_columns ~row_start ~row_stop ~clip_width =
  let stop = min row_stop clip_width in
  if row_start >= stop then None else Some (row_start, stop)

(* ---------- lists ---------- *)

type marker = Bullet | Number | No_marker

let marker_text marker index =
  match marker with
  | Bullet -> " • "
  | Number -> string_of_int (index + 1) ^ ". "
  | No_marker -> ""

(* List items hang beside wrapped lines: continuation
   rows carry the marker-lane indent, numbering restarts
   in a nested list. *)
let wrap_words ~width s =
  let words =
    String.split_on_char ' ' s |> List.filter (fun w -> w <> "")
  in
  let hard w =
    let rec take budget acc = function
      | [] -> (String.concat "" (List.rev acc), [])
      | ((cp, _, sub) as cell) :: rest ->
          let cw = char_width cp in
          if cw <= budget then take (budget - cw) (sub :: acc) rest
          else (String.concat "" (List.rev acc), cell :: rest)
    in
    let rec chunks cells acc =
      match cells with
      | [] -> List.rev acc
      | _ ->
          let chunk, rest = take width [] cells in
          chunks rest (chunk :: acc)
    in
    chunks (decode w) []
  in
  let words =
    List.concat_map
      (fun w -> if display_width w > width then hard w else [ w ])
      words
  in
  let rec go rows cur = function
    | [] -> List.rev (if cur = "" then rows else cur :: rows)
    | w :: rest ->
        if cur = "" then go rows w rest
        else if display_width cur + 1 + display_width w <= width then
          go rows (cur ^ " " ^ w) rest
        else go (cur :: rows) w rest
  in
  match words with [] -> [ "" ] | _ -> go [] "" words

let list_rows ~width marker items =
  List.concat
    (List.mapi
       (fun i item ->
         let lane = marker_text marker i in
         let indent = spaces (display_width lane) in
         let wrapped =
           wrap_words ~width:(max 1 (width - display_width lane)) item
         in
         List.mapi
           (fun j row -> if j = 0 then lane ^ row else indent ^ row)
           wrapped)
       items)

(* Measure in cells: width capped by bounds, height by
   authored/wrapped rows. *)
let measure ~bounds_w ~bounds_h ~content_w ~rows =
  (min bounds_w content_w, min bounds_h rows)
