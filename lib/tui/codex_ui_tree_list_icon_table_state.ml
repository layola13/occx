(* Ui-tree list/icon/table remainder decision core
   (occx close-out line A, 2026-12-28): the last 17
   name-unregistered upstream tests in
   codex-rs/tui/src/ui_tree_tests.rs (lines 2133-2429)
   plus the 12 table_detect.rs segment/delimiter/header
   tests, whose names were already counted in the
   verdicts arithmetic but never name-registered.
   Semantics transcribed from ui_tree.rs / ui_tree/
   decode.rs / ui_tree/render/text.rs at the reference
   clone: marker tokens bullet/number/none (bullet is
   the default), 256 non-null node cap, depth 16,
   icon name table with glyphs, object-only element
   and props decoding (positional arrays rejected at
   every depth, duplicate fields preserved as errors).
   Table pins run the existing transcribed body in
   Codex_markdown_table_diff_render directly.  No live
   caller delegates to this module yet; wiring debt is
   registered in codex_unit_test_verdicts. *)

module L = Codex_ui_tree_layout_badge_state

(* ---------- tree limits (decode.rs) ---------- *)

let max_nodes = 256
let max_depth = 16

let nodes_ok nodes = nodes <= max_nodes
let depth_ok depth = depth <= max_depth

(* A list of [n] items each holding one string child:
   1 list node + n item nodes + n string nodes.  128
   items is 257 nodes and must reject. *)
let list_items_ok n = nodes_ok (1 + (2 * n))

(* A text root holding [n] badges of (icon, label):
   1 + n * (1 badge + 2 badge children).  85 badges is
   exactly 256 and parses; 86 exceeds the cap. *)
let badge_text_ok n = nodes_ok (1 + (3 * n))

(* ---------- list markers ---------- *)

type marker = L.marker = Bullet | Number | No_marker

(* Unknown marker tokens reject; never fall back to a
   default silently (fail-open guard). *)
let parse_marker = function
  | "bullet" -> Ok Bullet
  | "number" -> Ok Number
  | "none" -> Ok No_marker
  | other -> Error ("unknown list marker: " ^ other)

let default_marker = Bullet
let marker_lane marker index = L.marker_text marker index
let lane_width marker index = L.display_width (marker_lane marker index)

(* Descendant list-items use the nearest enclosing
   list's marker lane and counter; a nested list
   restarts its own counter and its rows hang under
   the outer lane indent.  Bare string children of a
   list count as items too. *)
type content =
  | Text of string
  | Item of content list
  | Styled of content list
  | Nested_list of marker * content list

let rec descendant_rows marker children =
  let counter = ref 0 in
  let item_row label =
    let lane = marker_lane marker !counter in
    incr counter;
    lane ^ label
  in
  let rec process = function
    | Text s -> [ item_row s ]
    | Item (Text s :: rest) ->
        let row = item_row s in
        row :: List.concat_map process rest
    | Item cs -> List.concat_map process cs
    | Styled cs -> List.concat_map process cs
    | Nested_list (m, cs) ->
        let indent = L.spaces (lane_width marker 0) in
        List.map (fun row -> indent ^ row) (descendant_rows m cs)
  in
  List.concat_map process children

(* A nested item's marker is painted into the free
   space before its label: the full lane when it fits,
   otherwise the lane without its leading spaces
   (bullet " • " in a 2-cell gap paints "• "). *)
let marker_in_free_space marker index ~free =
  let lane = marker_lane marker index in
  if L.display_width lane <= free then lane
  else
    let rec strip s =
      if String.length s > 0 && s.[0] = ' '
         && L.display_width s > free
      then strip (String.sub s 1 (String.length s - 1))
      else s
    in
    strip lane

(* Row of descendant items separated by [gap] free
   cells: the first item takes its full lane, later
   markers occupy the gap before each label.  The
   counter continues from [start] (the outer list's
   next index). *)
let nested_item_row ~marker ~gap ~start labels =
  match labels with
  | [] -> ""
  | first :: rest ->
      marker_lane marker start ^ first
      ^ String.concat ""
          (List.mapi
             (fun i label ->
               marker_in_free_space marker (start + 1 + i)
                 ~free:gap
               ^ label)
             rest)

(* A spacer before a descendant item gives the marker
   its free space: indent, preceding label, then the
   marker lane and the item label with no extra gap. *)
let spacer_item_row ~indent ~before ~marker ~index ~label =
  L.spaces indent ^ before ^ marker_lane marker index ^ label

(* One list item filling the remaining width: the
   marker lane is taken once, every authored line of
   the item body gets exactly one lane indent, and a
   between row inside the item spreads over the
   remaining width. *)
let list_item_between_rows ~width marker left right =
  let lane = marker_lane marker 0 in
  let inner = width - L.display_width lane in
  let indent = L.spaces (L.display_width lane) in
  List.mapi
    (fun i (a, b) ->
      (if i = 0 then lane else indent)
      ^ L.between_row ~width:inner [ a; b ])
    (List.combine left right)

(* An indivisible label (list lane + whole badge) is
   reserved beside wrapping text: the first word and
   the whole label share the first band, remaining
   words wrap below; the badge is never split. *)
let rtrim s =
  let rec go i =
    if i > 0 && s.[i - 1] = ' ' then go (i - 1) else i
  in
  String.sub s 0 (go (String.length s))

let reserve_indivisible_rows ~width ~text ~indivisible =
  match String.split_on_char ' ' text with
  | [] -> [ rtrim indivisible ]
  | first :: rest ->
      let band = rtrim (first ^ indivisible) in
      if L.display_width band > width then
        band :: L.wrap_words ~width (String.concat " " rest)
      else if rest = [] then [ band ]
      else band :: L.wrap_words ~width (String.concat " " rest)

(* A list beside a fixed sibling: the lane follows the
   sibling, the item wraps in what remains, and
   continuation rows hang under sibling + lane. *)
let list_beside_fixed_rows ~width ~fixed marker item =
  let lane = marker_lane marker 0 in
  let head = fixed ^ lane in
  let inner = max 1 (width - L.display_width head) in
  let indent = L.spaces (L.display_width head) in
  List.mapi
    (fun i row -> if i = 0 then head ^ row else indent ^ row)
    (L.wrap_words ~width:inner item)

(* ---------- list color / surface ---------- *)

type color = Reset | Red | Primary

(* Entering a list resets prose color: the marker and
   item text paint Reset regardless of the ambient
   color; a local override inside the item wins for
   that span only. *)
let list_marker_fg = Reset
let list_item_fg ~local = match local with Some c -> c | None -> Reset

(* A list inside code uses prose on the surrounding
   surface: marker and label take the surrounding
   (fg, bg) pair unchanged. *)
type style = { fg : color; bg : color }

let code_list_style ~surrounding = surrounding

(* Clipping a list keeps a lone badge whole after its
   marker and marks the hidden remainder with one
   ellipsis; the badge label is never split. *)
let clipped_list_badge_row ~width marker ~index ~badge ~hidden =
  let lane = marker_lane marker index in
  let whole = lane ^ L.badge_label badge in
  if hidden then
    (* the ellipsis takes the badge's trailing gutter
       cell when content is hidden below *)
    let marked = lane ^ " " ^ badge ^ "…" in
    if L.display_width marked <= width then marked
    else lane ^ "…"
  else if L.display_width whole <= width then whole
  else lane ^ " " ^ badge

(* Marker cells preserve the surface under each cell:
   cells before the painted row surface stay Reset,
   cells on the surface keep its background. *)
let marker_surface_cells ~width ~surface_start ~surface =
  List.init width (fun x -> if x < surface_start then Reset else surface)

(* ---------- icons ---------- *)

(* IconName table (ui_tree.rs) with glyphs
   (render/text.rs).  Names outside the table
   (terminal, spinner, x-circle, ...) reject. *)
let icon_glyphs =
  [
    ("check", "✓");
    ("x", "✗");
    ("error", "!");
    ("warning", "⚠");
    ("info", "ⓘ");
    ("clock", "◷");
    ("circle", "●");
    ("empty-circle", "○");
    ("circle-dashed", "◌");
    ("arrow-up", "↑");
    ("arrow-down", "↓");
    ("arrow-left", "←");
    ("arrow-right", "→");
    ("timer", "⏱");
    ("branch", "⑂");
    ("code", "</>");
  ]

let icon_glyph name = List.assoc_opt name icon_glyphs
let supported_icon name = icon_glyph name <> None

(* An icon requires an object props with a supported
   string name and exactly empty children; a
   positional props array, a non-string name, or any
   child rejects, at the top level and inside a badge
   alike. *)
type props_shape = Object_props | Array_props

let valid_icon ~props ~name ~children =
  props = Object_props
  && (match name with Some n -> supported_icon n | None -> false)
  && children = 0

(* Icon and badge compositions wrap as indivisible
   units: a unit that does not fit the remaining
   cells moves whole to the next row. *)
let wrap_units ~width units =
  let rec go rows cur cur_w = function
    | [] -> List.rev (if cur = "" then rows else cur :: rows)
    | unit :: rest ->
        let w = L.display_width unit in
        if cur_w + w <= width then
          go rows (cur ^ unit) (cur_w + w) rest
        else go (cur :: rows) unit w rest
  in
  go [] "" 0 units

type badge_part = Glyph of string | Label of string

(* Badge composition: one leading gutter, parts joined
   by single spaces, label whitespace collapsed. *)
let badge_composition parts =
  let text = function
    | Glyph g -> g
    | Label s -> L.collapse_ws s
  in
  " " ^ String.concat " " (List.map text parts)

(* Ellipsis clamping never splits a multi-cell icon:
   units are kept whole while they fit the budget
   (width - 1 for the ellipsis), then one ellipsis
   marks the remainder. *)
let clamp_units ~width units =
  let total =
    List.fold_left (fun a u -> a + L.display_width u) 0 units
  in
  if total <= width then String.concat "" units
  else
    let budget = width - 1 in
    let rec go used acc = function
      | [] -> String.concat "" (List.rev acc)
      | unit :: rest ->
          let w = L.display_width unit in
          if used + w <= budget then
            go (used + w) (unit :: acc) rest
          else String.concat "" (List.rev acc)
    in
    go 0 [] units ^ "…"

(* A badge clamped as a unit keeps its leading gutter
   and clamps the composition inside. *)
let clamp_badge_units ~width units =
  " " ^ clamp_units ~width:(width - 1) units

(* ---------- object-only decoding ---------- *)

(* Element props must be objects: a positional array
   rejects for every element kind that takes props. *)
let props_kinds =
  [ "text"; "link"; "row"; "col"; "box"; "list"; "badge"; "icon" ]

let valid_element_props ~kind ~props =
  List.mem kind props_kinds && props = Object_props

(* Elements themselves must be objects (or bare
   strings) at every depth: a positional array node
   anywhere in the tree rejects the whole tree. *)
type node =
  | Bare_string of string
  | Object_node of string * node list
  | Array_node of node list

let rec valid_node = function
  | Bare_string _ -> true
  | Object_node (_, children) -> List.for_all valid_node children
  | Array_node _ -> false

(* Duplicate fields in an object are preserved as
   decoding errors, at the top level and inside
   nested props alike: scan raw JSON, tracking the
   key set of each open object scope. *)
let has_duplicate_field raw =
  let n = String.length raw in
  let skip_string i =
    (* i just past the opening quote; returns index
       just past the closing quote and the contents *)
    let buf = Buffer.create 16 in
    let rec go j =
      if j >= n then (j, Buffer.contents buf)
      else
        match raw.[j] with
        | '"' -> (j + 1, Buffer.contents buf)
        | '\\' when j + 1 < n ->
            Buffer.add_char buf raw.[j + 1];
            go (j + 2)
        | c ->
            Buffer.add_char buf c;
            go (j + 1)
    in
    go i
  in
  let rec scan i scopes =
    if i >= n then false
    else
      match raw.[i] with
      | '{' -> scan (i + 1) ([] :: scopes)
      | '}' -> (
          match scopes with
          | _ :: rest -> scan (i + 1) rest
          | [] -> scan (i + 1) scopes)
      | '"' ->
          let j, text = skip_string (i + 1) in
          (* a string followed by ':' is an object key *)
          let rec peek k =
            if k < n && (raw.[k] = ' ' || raw.[k] = '\t') then
              peek (k + 1)
            else k
          in
          let k = peek j in
          if k < n && raw.[k] = ':' then
            match scopes with
            | keys :: rest ->
                if List.mem text keys then true
                else scan (k + 1) ((text :: keys) :: rest)
            | [] -> scan (k + 1) scopes
          else scan j scopes
      | _ -> scan (i + 1) scopes
  in
  scan 0 []

let object_decoding_ok raw = not (has_duplicate_field raw)

(* ---------- bounded layout work ---------- *)

(* Nested spacer rows share intrinsic height
   measurements: with memoised probes each level costs
   a constant number of visits, so total work is
   linear in depth, not quadratic.  Returns
   (height, visits) for a two-line leaf. *)
let spacer_layout depth =
  let visits = ref 0 in
  let memo = Hashtbl.create 32 in
  let rec height d =
    incr visits;
    match Hashtbl.find_opt memo d with
    | Some h -> h
    | None ->
        let h =
          if d = 0 then 2
          else
            (* the row probes its child, then the spacer
               probes again: the second probe is shared *)
            let first = height (d - 1) in
            let _second = height (d - 1) in
            max first 0
        in
        Hashtbl.add memo d h;
        h
  in
  let h = height depth in
  (h, !visits)

(* Cold layout of nested clamps (maxLines 1) has
   bounded work at every supported depth: each clamp
   level measures its child once, height stays 1. *)
let clamp_layout depth =
  let visits = ref 0 in
  let memo = Hashtbl.create 32 in
  let rec height d =
    incr visits;
    match Hashtbl.find_opt memo d with
    | Some h -> h
    | None ->
        let h =
          if d = 0 then 1
          else
            let child = height (d - 1) in
            min 1 child
        in
        Hashtbl.add memo d h;
        h
  in
  let h = height depth in
  (h, !visits)
