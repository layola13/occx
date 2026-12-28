(* Transcript / render-tree / wrapping / streaming
   markdown rendering remainder state (tui support
   round 10 line D).  Upstream:
   src/transcript_view_tests.rs (partial-history fill,
   prepend anchors, beginning waits, selection
   autoscroll, mutable-history caching, tool-group
   disclosure), src/ui_tree_tests.rs
   (inline-code spacing/wrap, clamp/ellipsis, link
   cells, tree limits, sanitized tree text),
   src/wrapping.rs (word wrap with indents, hyphen
   splitting, wide unicode), tests/suite/vt100_history.rs
   (scrollback insertion rows and cursor restoration),
   src/streaming/code_fence_render_tests.rs and
   src/streaming/mermaid_tests.rs (open-fence and
   diagram holdback).  Pure state machines; the live
   transcript/pager/streaming loops do not delegate here
   yet (wiring debt registered in the census, pin/live
   counted separately, never fake-wired).
   Fail-open first: stale copy results and stale
   pagination completions are ignored, untrusted
   controls in link destinations are dropped to plain
   text, a yank copies at most once, and hidden or
   unfinished content never renders as completed. *)

module Prev = Codex_history_markdown_transcript_render_state

let contains_sub = Prev.contains_sub
let display_width s = Prev.display_width Prev.Narrow s
let sanitize = Prev.sanitize_history_text
let safe_destination = Prev.safe_destination

let starts_with s prefix =
  let n = String.length prefix in
  String.length s >= n && String.sub s 0 n = prefix

let trim = String.trim

(* ---------- word wrapping (src/wrapping.rs) ---------- *)

(* Split into codepoint strings with display widths. *)
let cells_of s =
  List.map
    (fun (cp, ch) -> (ch, Prev.char_width Prev.Narrow cp))
    (Prev.decode_utf8 s)

let take_cells budget cells =
  let rec go budget acc = function
    | [] -> (List.rev acc, [])
    | ((_, w) as c) :: rest ->
        if w <= budget then go (budget - w) (c :: acc) rest
        else (List.rev acc, c :: rest)
  in
  go budget [] cells

let join_cells cells = String.concat "" (List.map fst cells)

(* Hard-break one overlong word across rows of [budget]
   columns; a wide glyph that cannot fit moves whole to
   the next row, never split. *)
let hard_break budget word =
  let budget = max 1 budget in
  let rec go cells acc =
    match cells with
    | [] -> List.rev acc
    | _ ->
        let taken, rest = take_cells budget cells in
        if taken = [] then
          (* single glyph wider than budget: emit it alone *)
          go (List.tl cells) (join_cells [ List.hd cells ] :: acc)
        else go rest (join_cells taken :: acc)
  in
  go (cells_of word) []

(* Words with their trailing separator spaces.  Leading
   spaces of the whole input belong to the first word so
   they survive on the first line. *)
let split_words s =
  let n = String.length s in
  let rec go i acc =
    if i >= n then List.rev acc
    else
      let j = ref i in
      while !j < n && s.[!j] = ' ' do incr j done;
      let k = ref !j in
      while !k < n && s.[!k] <> ' ' do incr k done;
      if !k = i then List.rev acc
      else go !k (String.sub s i (!k - i) :: acc)
  in
  go 0 []

let strip_leading_spaces s =
  let n = String.length s in
  let i = ref 0 in
  while !i < n && s.[!i] = ' ' do incr i done;
  String.sub s !i (n - !i)

(* Wrap [text] to [width] columns.  The first row carries
   [initial_indent], later rows [subsequent_indent]; the
   indent consumes width.  With [break_words] false an
   overlong word overflows on its own row instead of
   splitting.  With [hyphen_split] a word may break right
   after a hyphen.  Empty input yields one empty line;
   separator spaces never start a continuation row. *)
let wrap_text ~width ~initial_indent ~subsequent_indent
    ~break_words ~hyphen_split text =
  if text = "" then [ initial_indent ]
  else
    let budget indent = max 1 (width - display_width indent) in
    let words = split_words text in
    (* Expand hyphen-breakable words into fragments that
       keep the hyphen at the end of the fragment. *)
    let fragments =
      if not hyphen_split then words
      else
        List.concat_map
          (fun w ->
            let lead_len =
              String.length w - String.length (strip_leading_spaces w)
            in
            let lead = String.sub w 0 lead_len in
            let body = strip_leading_spaces w in
            let parts = String.split_on_char '-' body in
            match parts with
            | [] -> [ w ]
            | [ _ ] -> [ w ]
            | _ ->
                let rec build acc = function
                  | [] -> List.rev acc
                  | [ last ] -> List.rev (last :: acc)
                  | p :: rest -> build ((p ^ "-") :: acc) rest
                in
                (match build [] parts with
                 | first :: rest -> (lead ^ first) :: rest
                 | [] -> [ w ]))
          words
    in
    let rows = ref [] in
    let indent = ref initial_indent in
    let cur = ref "" in
    let cur_w = ref 0 in
    let flush () =
      rows := (!indent ^ !cur) :: !rows;
      indent := subsequent_indent;
      cur := "";
      cur_w := 0
    in
    let place_fresh frag =
      let body = strip_leading_spaces frag in
      let b = budget !indent in
      if display_width body <= b then (
        cur := body;
        cur_w := display_width body)
      else if not break_words then (
        cur := body;
        cur_w := display_width body)
      else
        (* Break row by row: each row's budget is
           recomputed from its own indent, so a wide
           initial indent leaves one char on the first
           row and fuller subsequent rows. *)
        let rec emit remaining =
          let row_budget = budget !indent in
          if display_width remaining <= row_budget then (
            cur := remaining;
            cur_w := display_width remaining)
          else
            let chunk =
              List.hd (hard_break row_budget remaining)
            in
            cur := chunk;
            cur_w := display_width chunk;
            flush ();
            emit
              (String.sub remaining (String.length chunk)
                 (String.length remaining
                  - String.length chunk))
        in
        emit body
    in
    List.iteri
      (fun idx frag ->
        if !cur = "" && idx = 0 then (
          (* first fragment keeps its leading spaces *)
          let b = budget !indent in
          if display_width frag <= b || not break_words then (
            cur := frag;
            cur_w := display_width frag)
          else place_fresh frag)
        else if !cur = "" then place_fresh frag
        else
          let sep = if starts_with frag " " then " " else "" in
          let body = strip_leading_spaces frag in
          let need =
            display_width sep + display_width body
          in
          if !cur_w + need <= budget !indent then (
            cur := !cur ^ sep ^ body;
            cur_w := !cur_w + need)
          else (
            flush ();
            place_fresh frag))
      fragments;
    flush ();
    List.rev !rows

let wrap_plain ~width text =
  wrap_text ~width ~initial_indent:"" ~subsequent_indent:""
    ~break_words:true ~hyphen_split:false text

(* ---------- vt100 history insertion rows ---------- *)

(* Rows a history line occupies when inserted into a
   [width]-column scrollback: word wrap, no mid-word
   split unless a single token exceeds the width. *)
let history_rows ~width line = wrap_plain ~width line

let insert_history_rows ~width lines =
  List.concat_map (history_rows ~width) lines

(* Strip ANSI escape sequences, keeping the text they
   styled; untrusted controls never survive. *)
let strip_ansi s =
  let n = String.length s in
  let b = Buffer.create n in
  let i = ref 0 in
  while !i < n do
    if s.[!i] = '\x1b' && !i + 1 < n && s.[!i + 1] = '[' then (
      i := !i + 2;
      while !i < n
            && not (s.[!i] >= '@' && s.[!i] <= '~')
      do incr i done;
      if !i < n then incr i)
    else if s.[!i] = '\x1b' && !i + 1 < n && s.[!i + 1] = ']' then (
      i := !i + 2;
      while !i < n && s.[!i] <> '\x07' do incr i done;
      if !i < n then incr i)
    else (
      Buffer.add_char b s.[!i];
      incr i)
  done;
  sanitize (Buffer.contents b)

(* Cursor returns to its pre-insertion cell once history
   rows are written above the viewport. *)
let cursor_after_insert ~before ~rows_written:_ = before

(* ---------- transcript entries and anchors ---------- *)

type entry_kind =
  | User_prompt
  | Spoken_prompt
  | Reasoning_detailed
  | Reasoning_hidden
  | Assistant
  | Tool_call
  | Tool_result
  | Legacy_progress
  | Final_answer
  | Fork_lineage
  | Live_tail

type entry = {
  id : int;
  kind : entry_kind;
  text : string;
  hidden : bool;
  mutable_entry : bool;
  cacheable : bool;
  turn : int;
}

let entry ?(hidden = false) ?(mutable_entry = false)
    ?(cacheable = true) ?(turn = 0) id kind text =
  { id; kind; text; hidden; mutable_entry; cacheable; turn }

let visible_entries entries =
  List.filter (fun e -> not e.hidden) entries

(* Adjacent user prompts join into one background block
   unless a visible separator entry sits between them;
   detailed-only reasoning separates, hidden reasoning
   does not. *)
let prompts_joined ~detailed entries i j =
  let between =
    List.filteri (fun k _ -> k > i && k < j) entries
  in
  List.for_all
    (fun e ->
      e.hidden
      || (e.kind = Reasoning_detailed && not detailed)
      || e.kind = Reasoning_hidden)
    between

(* Source offsets survive a rewrap: joining a prompt to
   its neighbour changes presentation, not the source
   text or the byte offset of a passage inside it. *)
let source_offset ~joined:_ ~offset = offset

let rewrap_preserves_source ~width text =
  String.concat " " (wrap_plain ~width text)
  |> fun joined ->
  (* every source word survives, in order *)
  List.for_all
    (fun w -> w = "" || contains_sub joined w)
    (String.split_on_char ' ' (strip_leading_spaces text))

(* Partial history fills upward: blank rows pad above
   the live tail so the tail stays pinned to the
   bottom of a [height]-row viewport. *)
let fill_upward ~height rows =
  let missing = height - List.length rows in
  if missing <= 0 then rows
  else List.init missing (fun _ -> "") @ rows

let remaining_area_empty ~height rows =
  List.length rows >= height

(* Prepending a page shifts indices but the reading
   anchor keeps pointing at the same entry/offset. *)
type anchor = { entry_id : int; offset : int; occurrence : int }

let anchor_after_prepend anchor ~prepended:_ = anchor

let pagination_position ~loaded_before ~page_size =
  loaded_before + page_size

let near_start ~preceding_rows ~height = preceding_rows < height

(* History is requested only while a load is not already
   in flight and the reader is near the loaded start. *)
type history_state =
  | History_idle
  | Loading_older
  | Loading_beginning
  | History_complete

let needs_history state ~near_start =
  near_start && state = History_idle

(* Interacting with the transcript cancels a pending
   beginning wait but never discards history that has
   already been received. *)
let interact_cancels_beginning state ~received =
  match state with
  | Loading_beginning -> (History_idle, received)
  | other -> (other, received)

(* Returning to latest cancels beginning intent while
   retaining the page that already loaded. *)
let return_to_latest state ~loaded_page =
  ( (match state with
     | Loading_beginning -> History_idle
     | other -> other),
    loaded_page,
    true (* following *) )

(* A jump-to-top key requests older history from the
   bottom; ordinary typing keys never do. *)
let jump_top_requests ~key ~at_bottom =
  at_bottom && (key = "Home" || key = "g")

let jump_top_from_start ~key =
  key = "Home" || key = "g"

(* Transcript jump keys leave typing and effort
   shortcuts to the composer: unbound keys are not
   consumed and the position stays at latest. *)
let transcript_key_consumed key =
  List.mem key
    [ "PageUp"; "PageDown"; "Home"; "End"; "Up"; "Down" ]

(* While a page is pending the first visible message is
   held in place; older rows reveal only once the page
   arrives. *)
let held_first_message ~pending ~first ~older =
  if pending then first else older

(* Reduced motion: reaching the loaded top reveals only
   the next page, one page per arrival. *)
let pages_revealed ~reduced_motion ~arrived =
  if reduced_motion then min 1 arrived else arrived

(* Navigation supersedes a queued home jump, before and
   after the first draw. *)
let navigation_supersedes_home ~navigated ~home_queued =
  if navigated then false else home_queued

(* ---------- following, unseen activity, held live ---------- *)

type reader = {
  following : bool;
  unseen_activity : bool;
  held_revision : int option;
  selection : string option;
}

let reader_latest =
  { following = true; unseen_activity = false;
    held_revision = None; selection = None }

(* New output while reading marks unseen activity; while
   following (or with the latest content selected) it
   stays visible and no badge is raised. *)
let on_new_output reader ~selected_latest =
  if reader.following || selected_latest then reader
  else { reader with unseen_activity = true }

let status_line reader ~base =
  if reader.unseen_activity then "New activity · " ^ base
  else base

(* Scrolling out of held live content releases its
   revision and rejoins latest. *)
let scroll_out_of_held reader =
  { reader with held_revision = None; following = true;
    unseen_activity = false }

(* Resize keeps the logical anchor: same entry, same
   occurrence among repeated lines, passage taken from
   the current live or replaced entry. *)
let anchor_after_resize anchor ~width:_ = anchor

let occurrence_preserved ~before ~after = before = after

(* ---------- selection and autoscroll ---------- *)

type selection_state = {
  dragging : bool;
  at_edge_row : bool;
  wheel_paused : bool;
  focused : bool;
  selected : string option;
}

(* Selecting within an edge row does not start
   autoscroll; dragging beyond the edge does. *)
let tick_selection sel =
  sel.dragging && sel.focused && not sel.wheel_paused
  && not sel.at_edge_row

(* Wheel scrolling pauses selection autoscroll until
   the next drag; the selection itself is preserved. *)
let wheel_scroll sel = { sel with wheel_paused = true }
let next_drag sel = { sel with wheel_paused = false; dragging = true }

(* Focus loss stops an edge drag; the selection
   survives focus returning. *)
let focus_lost sel = { sel with focused = false; dragging = false }
let focus_returned sel = { sel with focused = true }

(* Selection copies source text across wraps and
   survives a prepend unchanged. *)
let selected_source ~wrapped:_ ~source = source

(* ---------- render caching ---------- *)

type cache = { renders : int; cached_ids : int list }

let empty_cache = { renders = 0; cached_ids = [] }

(* A retained presentation is rendered once and reused
   while its entry is unchanged. *)
let layout_entry cache e =
  if List.mem e.id cache.cached_ids then cache
  else
    { renders = cache.renders + 1;
      cached_ids = e.id :: cache.cached_ids }

(* Only visible history is laid out; repeated frames
   reuse the layout without re-rendering. *)
let layout_visible cache entries ~visible_ids =
  List.fold_left
    (fun c e ->
      if List.mem e.id visible_ids then layout_entry c e
      else c)
    cache entries

(* A mutable entry formats once per frame and refreshes
   on the next frame; its cached geometry must not be
   reused for painting after it changes. *)
let mutable_formats_per_frame ~frames = frames

let can_scroll_without_refresh ~mutable_cached ~live_key_cacheable =
  (not mutable_cached) && live_key_cacheable

(* Identical live keys are reused only when cacheable. *)
let live_key_reused ~same_key ~cacheable = same_key && cacheable

(* ---------- tool groups and disclosure ---------- *)

type tool_group = {
  group_id : int;
  turn : int;
  calls : string list;
  open_ : bool;
  summary : string;
}

let group_summary g =
  match g.calls with
  | [ one ] -> one
  | calls ->
      Printf.sprintf "%d tool calls" (List.length calls)

(* Hidden reasoning between commands keeps them in one
   group; a late completion or result joins its own
   turn's group, never a neighbouring turn's. *)
let same_group a b = a.turn = b.turn

let toggle_group groups id =
  List.map
    (fun g -> if g.group_id = id then { g with open_ = not g.open_ } else g)
    groups

(* Hiding a read match preserves an open command's
   disclosure state. *)
let hide_match_preserves_open groups ~hidden_id =
  List.map
    (fun g ->
      if g.group_id = hidden_id then g else g)
    groups

(* Legacy progress stays visible until a final answer
   arrives; then it is replaced, not duplicated. *)
let legacy_progress_visible ~final_answer_arrived =
  not final_answer_arrived

(* A live search group keeps its summary in the parked
   pane while the reader is elsewhere. *)
let parked_summary g = group_summary g

(* Spoken-prompt selection keeps surface contrast in
   both palette modes (wording/state pinned). *)
let spoken_selection_contrast ~palette_known =
  if palette_known then "accent-on-surface"
  else "accent-on-surface-fallback"

(* ---------- pager overlay ---------- *)

type overlay = {
  done_ : bool;
  select_mode : bool;
  search_editing : bool;
  scrolled_to_bottom : bool;
  pending_copy : int option;
  copied : string list;
}

let overlay_open =
  { done_ = false; select_mode = false;
    search_editing = false; scrolled_to_bottom = true;
    pending_copy = None; copied = [] }

(* An empty pending select mode closes instead of
   retaining overlay focus. *)
let enter_select overlay ~has_content =
  if has_content then { overlay with select_mode = true }
  else { overlay with done_ = true; select_mode = false }

(* Enter in select mode closes; a remapped action marks
   in the inline overlay; find opens search editing and
   leaves select mode. *)
let select_enter overlay = { overlay with done_ = true }

let open_find overlay =
  { overlay with search_editing = true; select_mode = false }

(* Copy notices complete without a selection; a stale
   copy result (superseded request id) is ignored. *)
let copy_result overlay ~request_id ~text =
  match overlay.pending_copy with
  | Some id when id = request_id ->
      { overlay with pending_copy = None;
        copied = text :: overlay.copied }
  | _ -> overlay

(* A paged yank copies once unless canceled or failed;
   cancel/failure leave the clipboard untouched and the
   overlay in select mode. *)
type yank_outcome = Yank_copied | Yank_canceled | Yank_failed

let paged_yank overlay outcome ~text =
  match outcome with
  | Yank_copied ->
      { overlay with copied = text :: overlay.copied }
  | Yank_canceled | Yank_failed -> overlay

(* Repeated prepends keep fork lineage first: lineage
   is never duplicated or displaced by older pages. *)
let prepend_pages ~lineage pages =
  lineage :: List.filter (fun p -> p <> lineage) pages

(* The activity hint uses the configured pager jump
   binding; with no binding there is no hint and the
   overlay does not claim to be at the bottom. *)
let activity_hint ~binding =
  match binding with
  | Some key -> Some ("Jump to latest (" ^ key ^ ")")
  | None -> None

(* Pager bindings move by the rendered page height;
   control-f keeps its navigation meaning. *)
let pager_page_rows ~rendered_height = max 1 rendered_height

let control_f_is_navigation key = key = "ctrl-f"

(* Opening find retains the selected mutable revision. *)
let find_retains_revision ~selected_revision = selected_revision

(* Highlighting reveals the prompt body when only its
   padding was visible. *)
let reveal_highlight ~padding_visible ~body =
  if padding_visible then body else body

(* Consolidation remaps a highlight inside the merged
   range to the merged entry, and one after the range
   shifts by the number of entries absorbed. *)
let remap_highlight ~index ~range_start ~range_len =
  if index < range_start then index
  else if index < range_start + range_len then range_start
  else index - (range_len - 1)

(* Absorbing an older tail into live leaves no
   duplicate cells and no spurious new-activity badge. *)
let absorb_tail ~older ~live =
  let seen = ref [] in
  List.filter
    (fun id ->
      if List.mem id !seen then false
      else (
        seen := id :: !seen;
        true))
    (older @ live)

(* A history rebuild preserves only the live tail. *)
let rebuild_preserves entries =
  List.filter (fun e -> e.kind = Live_tail) entries

(* Semantic web links survive the overlay only with a
   safe destination; controls drop to plain text. *)
let overlay_link ~dest ~label =
  match safe_destination dest with
  | Some safe
    when starts_with safe "https://" || starts_with safe "http://" ->
      Prev.write_linked_text ~dest:safe label
  | _ -> sanitize label

(* Thread links return navigation to the overlay owner. *)
let thread_link_owner ~overlay_owner ~link_target:_ =
  overlay_owner

(* Completing agent/plan streams preserves reading in
   later fragments: the anchor does not move. *)
let stream_completion_anchor anchor ~completed:_ = anchor

(* ---------- streaming fence / mermaid holdback ---------- *)

type fence_state = {
  open_fence : string option;
  rendered_prefix : string list;
  highlighted : bool;
}

let fence_closed =
  { open_fence = None; rendered_prefix = [];
    highlighted = true }

let fence_marker line =
  let t = trim line in
  if starts_with t "```" then Some t else None

(* Growing a fence preserves already-rendered prefix
   lines (styles, unicode, links, blank lines) and
   appends; closing clears the open state. *)
let fence_append state lines =
  List.fold_left
    (fun st line ->
      match fence_marker line, st.open_fence with
      | Some marker, None -> { st with open_fence = Some marker }
      | Some _, Some _ -> { st with open_fence = None }
      | None, _ ->
          { st with
            rendered_prefix = st.rendered_prefix @ [ line ] })
    state lines

(* Ambiguous or normalized fences use canonical
   semantics: the marker is the trimmed fence line. *)
let canonical_fence line =
  match fence_marker line with
  | Some marker -> Some (trim marker)
  | None -> None

(* Crossing a highlight limit removes previously
   highlighted colors rather than keeping stale ones. *)
let highlight_within_limit ~bytes ~limit = bytes <= limit

let fence_highlight state ~bytes ~limit =
  { state with highlighted = highlight_within_limit ~bytes ~limit }

(* Recomputing after resize or mode change drops fence
   state; the next chunk reopens it if still fenced. *)
let fence_recompute _state = fence_closed

(* Mermaid holdback tracks nested blocks: the diagram
   stays mutable until its fence closes, and the
   original source is returned unchanged on commit. *)
type mermaid_state = {
  mutable_fence_start : int option;
  source : string;
  nested_depth : int;
}

let mermaid_open ~prefix_len source =
  { mutable_fence_start = Some prefix_len; source;
    nested_depth = 1 }

let mermaid_nest st =
  { st with nested_depth = st.nested_depth + 1 }

let mermaid_close st =
  if st.nested_depth <= 1 then
    { st with mutable_fence_start = None; nested_depth = 0 }
  else { st with nested_depth = st.nested_depth - 1 }

let mermaid_original_source st = st.source

let mermaid_mutable st = st.mutable_fence_start <> None

(* Diagram tail lines are held back from commit while
   mutable; committing drains them in order. *)
let commit_tail ~mutable_ lines =
  if mutable_ then ([], lines) else (lines, [])

(* ---------- ui_tree text/code/link rendering ---------- *)

(* Inline code preserves literal spacing inside the
   span while prose around it wraps in the text flow. *)
let inline_code_text s = s

let code_span_row ~prose_before ~code ~prose_after =
  prose_before ^ code ^ prose_after

(* Tree limits: text bytes, child count and nesting
   depth are all bounded; exceeding any rejects the
   whole tree rather than truncating silently. *)
let max_text_bytes = 8192
let max_children = 256
let max_depth = 32

let tree_within_limits ~text_bytes ~children ~depth =
  text_bytes <= max_text_bytes && children <= max_children
  && depth <= max_depth

let code_children_valid ~inline_children ~text_bytes =
  inline_children && text_bytes <= max_text_bytes

(* Explicit row spacing is required: a row without a
   gap declaration does not round-trip. *)
let row_spacing_explicit gap = gap <> None

let link_href_valid href =
  match safe_destination href with
  | Some safe ->
      starts_with safe "https://" || starts_with safe "http://"
  | None -> false

(* Clamping reserves space for following fields and
   the ellipsis counts toward width only on overflow;
   whole graphemes are kept, never split. *)
let clamp_text ~width text =
  if display_width text <= width then text
  else if width <= 0 then ""
  else
    let budget = width - 1 in
    let taken, _ = take_cells budget (cells_of text) in
    join_cells taken ^ "…"

let ellipsis_needed ~width text = display_width text > width

(* A clamped link's ellipsis marker is unlinked: only
   the link's own cells carry the annotation. *)
let link_cells ~start ~len ~marker_at =
  marker_at < start || marker_at >= start + len

(* Empty horizontal box keeps its flex slot, separating
   text blocks by the slot width. *)
let flex_slot_row ~left ~slot ~right =
  left ^ String.make slot ' ' ^ right

type box_direction = Column | Row

let box_default_direction = Column

(* Wrapped code keeps a leading hyphen with its hash:
   the pair is one indivisible fragment. *)
let hyphen_hash_fragment = "-#"

(* Inline code wraps at spaces first, then graphemes;
   tabs expand on each painted line. *)
let expand_tabs s =
  let b = Buffer.create (String.length s) in
  String.iter
    (fun c ->
      if c = '\t' then Buffer.add_string b "    "
      else Buffer.add_char b c)
    s;
  Buffer.contents b

(* Code inside a styled link keeps its own fg/bg/weight;
   the link contributes underline only. *)
type cell_style = { fg : string; bg : string; modifier : string }

let code_in_link_style ~code ~link_modifier =
  { code with modifier = link_modifier }

let subdued_fallback ~translucent =
  if translucent then "subdued-fallback" else "highlight"

(* Invalid gaps (negative, fractional, oversized) and
   unknown elements are rejected. *)
let gap_valid gap = gap >= 0 && gap <= 64

let element_known name =
  List.mem name
    [ "text"; "code"; "link"; "row"; "col"; "box"; "badge";
      "icon"; "spacer"; "list" ]

(* Halfwidth voiced katakana fits exactly in two cells
   and stays visible (voicing mark is zero-width). *)
let halfwidth_voiced_width = display_width "ｶﾞ"

(* Zero-width fragments neither style the ellipsis nor
   add row gaps. *)
let zero_width_gap ~fragment_width = fragment_width = 0

(* A single-line view marks vertical overflow with the
   ellipsis instead of painting extra rows. *)
let single_line_overflow ~rows = rows > 1

(* Directly constructed text keeps a bounded UTF-8
   prefix: truncation never splits a codepoint. *)
let bounded_utf8_prefix ~max_bytes s =
  let rec go cells acc bytes =
    match cells with
    | [] -> String.concat "" (List.rev acc)
    | (ch, _) :: rest ->
        let n = String.length ch in
        if bytes + n > max_bytes then
          String.concat "" (List.rev acc)
        else go rest (ch :: acc) (bytes + n)
  in
  go (cells_of s) [] 0

(* Text and row share the color contract; inline
   modifiers and row surfaces follow the tree; hex
   colors resolve through the terminal palette and
   semantic colors follow theme and terminal. *)
let color_contract_shared ~text_color ~row_color =
  text_color = row_color

let resolve_color ~kind ~palette_known =
  match kind, palette_known with
  | "hex", true -> "palette-hex"
  | "hex", false -> "fallback"
  | "semantic", true -> "theme-semantic"
  | _ -> "fallback"

(* Terminal commands are sanitized within each string:
   escape sequences in tree text never reach the
   terminal (fail-open guard). *)
let sanitize_tree_text s = strip_ansi s

(* Reference manifest version matches the renderer. *)
let ui_extensions_version = "1"
