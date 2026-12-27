(* History-cell tail / transcript adjacent decision surfaces
   (tui support round 4 line D, 2026-12-27).  Semantic 1:1
   for the unclaimed neighbours of the round-3 history-cell
   main render cluster: user/plan/reasoning/agent-markdown
   cells, transcript image fitting, thread-transcript
   computer/tool projection, and transcript-view follow /
   footer / layout / prompt-header / turn-details /
   right-click-copy state.  Fail-open first: hidden
   reasoning never joins across a visible boundary, failed
   tools never read as success, unconfirmed copies never
   clear the selection, foreign-workspace images never
   load, and a hidden follow control never eats clicks. *)

let contains hay needle =
  let lh = String.length hay and ln = String.length needle in
  if ln = 0 then true
  else
    let rec go i =
      i + ln <= lh && (String.sub hay i ln = needle || go (i + 1))
    in
    go 0

let starts_with s p =
  String.length s >= String.length p
  && String.sub s 0 (String.length p) = p

let ends_with s p =
  String.length s >= String.length p
  && String.sub s (String.length s - String.length p)
       (String.length p)
     = p

let trim = String.trim

let split_lines s =
  let rec go i acc =
    match String.index_from_opt s i '\n' with
    | None -> List.rev (String.sub s i (String.length s - i) :: acc)
    | Some j -> go (j + 1) (String.sub s i (j - i) :: acc)
  in
  if s = "" then [] else go 0 []

let words s =
  String.split_on_char ' ' s |> List.filter (fun w -> w <> "")

(* Strip terminal control sequences (ESC [ ... final byte)
   and other C0 controls except tab/newline. *)
let strip_controls s =
  let buf = Buffer.create (String.length s) in
  let n = String.length s in
  let rec go i =
    if i < n then
      let c = s.[i] in
      if c = '\x1b' && i + 1 < n && s.[i + 1] = '[' then (
        let j = ref (i + 2) in
        while
          !j < n
          && not
               ((s.[!j] >= '@' && s.[!j] <= '~'))
        do
          incr j
        done;
        go (min n (!j + 1)))
      else if c < ' ' && c <> '\n' && c <> '\t' then go (i + 1)
      else (
        Buffer.add_char buf c;
        go (i + 1))
  in
  go 0;
  Buffer.contents buf

(* Word wrap one logical line to [width] columns of body
   text.  Long tokens chunk unless [preserve_token], in
   which case a url-like token stays whole on its own row
   (plan note/step behaviour). *)
let wrap_body ~width ~preserve_token line =
  let width = max 1 width in
  let chunk w =
    let rec go i acc =
      if i >= String.length w then List.rev acc
      else
        let len = min width (String.length w - i) in
        go (i + len) (String.sub w i len :: acc)
    in
    if w = "" then [ "" ] else go 0 []
  in
  match words line with
  | [] -> [ "" ]
  | ws ->
      let rows = ref [] and cur = ref "" in
      let flush () =
        if !cur <> "" then (
          rows := !cur :: !rows;
          cur := "")
      in
      List.iter
        (fun w ->
          if String.length w > width && preserve_token then (
            flush ();
            rows := w :: !rows)
          else if String.length w > width then (
            flush ();
            match chunk w with
            | [] -> ()
            | parts ->
                let rec take = function
                  | [ last ] -> cur := last
                  | p :: rest ->
                      rows := p :: !rows;
                      take rest
                  | [] -> ()
                in
                take parts)
          else if !cur = "" then cur := w
          else if String.length !cur + 1 + String.length w <= width
          then cur := !cur ^ " " ^ w
          else (
            flush ();
            cur := w))
        ws;
      flush ();
      (match List.rev !rows with [] -> [ "" ] | r -> r)

let prefixed_lines ~width ~first ~cont ~preserve_token text =
  if width <= String.length first then [ first ]
  else
    let body = max 1 (width - String.length first) in
    let rows =
      split_lines text
      |> List.concat_map (wrap_body ~width:body ~preserve_token)
    in
    List.mapi
      (fun i r -> (if i = 0 then first else cont) ^ r)
      (match rows with [] -> [ "" ] | r -> r)

(* ---- user history cell ---- *)

let image_label i = Printf.sprintf "[Image #%d]" (i + 1)

let user_raw_lines message = split_lines (strip_controls message)

let user_lines ~width ~message ~images =
  let message = strip_controls message in
  (* trailing blank message lines trim to a single blank *)
  let lines = split_lines message in
  let rec drop_blank = function
    | [] -> []
    | l :: rest ->
        if trim l = "" && List.for_all (fun x -> trim x = "") rest
        then []
        else l :: drop_blank rest
  in
  let core = drop_blank lines in
  let labels =
    List.mapi (fun i _ -> image_label i) images
    |> List.filter (fun l -> not (contains message l))
  in
  let text =
    String.concat "\n" core
    ^ (if labels = [] then ""
       else
         (if core = [] then "" else "\n")
         ^ String.concat " " labels)
  in
  let rendered =
    prefixed_lines ~width ~first:"\xe2\x80\xba " ~cont:"  "
      ~preserve_token:false text
  in
  if images = [] then rendered else rendered @ [ "" ]

let user_height ~width ~message ~images =
  List.length (user_lines ~width ~message ~images)

(* wrapped url fragments: every fragment row keeps the
   gutter and the complete destination *)
let user_url_rows ~width url =
  wrap_body ~width:(max 1 (width - 2)) ~preserve_token:false url
  |> List.map (fun frag -> ("  " ^ frag, url))

(* label style follows the painted surface: light surface
   gets dark label text and vice versa *)
let image_label_tone ~bg_luminance =
  if bg_luminance > 128 then `Dark_on_light
  else if bg_luminance < 64 then `Light_on_dark
  else `Muted

(* ---- plan update cell ---- *)

type step_status = Completed | In_progress | Pending

let step_marker = function
  | Completed -> "\xe2\x9c\x94"
  | In_progress -> "\xe2\x96\xb6"
  | Pending -> "\xe2\x97\x8b"

let plan_lines ~width ~note steps =
  let note_rows =
    match note with
    | None -> []
    | Some n ->
        prefixed_lines ~width ~first:"\xe2\x80\xa2 " ~cont:"  "
          ~preserve_token:true n
  in
  let step_rows =
    List.concat_map
      (fun (status, step) ->
        prefixed_lines ~width
          ~first:("  " ^ step_marker status ^ " ")
          ~cont:"    " ~preserve_token:true step)
      steps
  in
  note_rows @ step_rows

(* ---- reasoning summary cell ---- *)

let strip_bold s =
  let buf = Buffer.create (String.length s) in
  let n = String.length s in
  let rec go i =
    if i < n then
      if i + 1 < n && s.[i] = '*' && s.[i + 1] = '*' then go (i + 2)
      else if s.[i] = '`' then go (i + 1)
      else (
        Buffer.add_char buf s.[i];
        go (i + 1))
  in
  go 0;
  Buffer.contents buf

let is_empty_comment s = trim s = "<!-- -->"

(* One part: **header**\n\nbody -> body; title-only ->
   title; unclosed header -> literal; empty comment body
   -> nothing. *)
let reasoning_part part =
  let part = trim part in
  if part = "" || is_empty_comment part then None
  else
    match split_lines part with
    | first :: rest
      when starts_with (trim first) "**"
           && ends_with (trim first) "**"
           && String.length (trim first) > 4 ->
        let body = trim (String.concat "\n" rest) in
        if body = "" then
          Some (strip_bold (trim first))
        else if is_empty_comment body then None
        else Some (strip_bold body)
    | first :: _
      when starts_with (trim first) "**"
           && not (ends_with (trim first) "**") ->
        Some part
    | _ -> Some (strip_bold part)

let reasoning_transcript_lines parts =
  List.filter_map reasoning_part parts
  |> List.map (fun l -> "\xe2\x80\xa2 " ^ l)

(* reasoning is transcript-only: display stays empty *)
let reasoning_display_lines _parts = []

let reasoning_direct_lines ~width ~header:_ ~summary =
  prefixed_lines ~width ~first:"\xe2\x80\xa2 " ~cont:"  "
    ~preserve_token:false summary

(* ---- notices ---- *)

let deprecation_lines ~summary ~details =
  ("\xe2\x9a\xa0 " ^ summary)
  :: (match details with None -> [] | Some d -> [ d ])

let legacy_zsh_notice ~recorded =
  if recorded then
    Some
      (deprecation_lines
         ~summary:"Legacy feature `shell_zsh_fork` is deprecated"
         ~details:(Some "Use the `shell_zsh_fork` feature flag instead."))
  else None

(* ---- agent markdown / message cells ---- *)

let strip_markdown s =
  let s = strip_bold s in
  (* [text](url) -> text ; ~~x~~ -> x ; *x* -> x *)
  let buf = Buffer.create (String.length s) in
  let n = String.length s in
  let rec go i =
    if i < n then
      if s.[i] = '[' then
        match String.index_from_opt s i ']' with
        | Some j when j + 1 < n && s.[j + 1] = '(' -> (
            match String.index_from_opt s j ')' with
            | Some k ->
                Buffer.add_string buf
                  (String.sub s (i + 1) (j - i - 1));
                go (k + 1)
            | None ->
                Buffer.add_char buf s.[i];
                go (i + 1))
        | _ ->
            Buffer.add_char buf s.[i];
            go (i + 1)
      else if s.[i] = '~' || s.[i] = '*' then go (i + 1)
      else (
        Buffer.add_char buf s.[i];
        go (i + 1))
  in
  go 0;
  Buffer.contents buf

let agent_markdown_lines ~width source =
  if width <= 2 then [ "\xe2\x80\xa2 " ]
  else
    prefixed_lines ~width ~first:"\xe2\x80\xa2 " ~cont:"  "
      ~preserve_token:false (strip_markdown (trim source))

(* streamed list paragraph rows keep gutter + list indent *)
let streamed_list_lines ~width lines =
  List.concat_map
    (fun line ->
      let indent =
        let i = ref 0 in
        while !i < String.length line && line.[!i] = ' ' do
          incr i
        done;
        !i
      in
      let cont = String.make (2 + indent) ' ' in
      prefixed_lines ~width ~first:"\xe2\x80\xa2 " ~cont
        ~preserve_token:false line
      |> List.mapi (fun i r ->
             if indent > 0 then
               cont ^ trim r
             else if i = 0 then r
             else "  " ^ trim r))
    lines

let tiny_width_lines ~width text =
  if width <= 2 then [ "\xe2\x80\xa2 " ]
  else
    prefixed_lines ~width ~first:"\xe2\x80\xa2 " ~cont:"  "
      ~preserve_token:false text

(* rendering a shorter cell clears stale rows *)
let render_shrink ~height lines =
  let taken =
    List.filteri (fun i _ -> i < height) lines
  in
  taken
  @ List.init (max 0 (height - List.length taken)) (fun _ -> "")

(* rewrap of already-fitting lines is identity *)
let rewrap_lines ~width lines =
  List.concat_map
    (fun l ->
      if String.length l <= width then [ l ]
      else wrap_body ~width ~preserve_token:false l)
    lines

type cell_kind = User_cell | Agent_message | Agent_markdown

(* consolidation walker: trailing stream continuations plus
   their head collapse into one markdown cell *)
let consolidate cells =
  let arr = Array.of_list cells in
  let n = Array.length arr in
  let start = ref n in
  while
    !start > 0
    && snd arr.(!start - 1)
    && fst arr.(!start - 1) = Agent_message
  do
    decr start
  done;
  if
    !start > 0
    && fst arr.(!start - 1) = Agent_message
    && not (snd arr.(!start - 1))
  then decr start;
  if !start = n then List.map fst cells
  else
    List.filteri (fun i _ -> i < !start) cells
    |> List.map fst
    |> fun head -> head @ [ Agent_markdown ]

(* ---- transcript image fitting ---- *)

let ceil_div a b = (a + b - 1) / b

let pad_to_cells ~w ~h ~cell_w ~cell_h =
  (ceil_div w cell_w * cell_w, ceil_div h cell_h * cell_h)

(* sixel fit: scale to the column budget, then cap the
   encoding budget (160x80 pixels, 160x14 sixel rows) *)
let sixel_fit ~w ~h ~columns ~cell_w ~cell_h =
  let target_w = columns * cell_w in
  let w1, h1 =
    if w <= target_w then (w, h)
    else (target_w, max 1 (ceil_div (h * target_w) w))
  in
  let rec cap w h =
    if w * h <= 160 * 80 && w * ceil_div h 6 <= 160 * 14 then (w, h)
    else cap (max 1 (w * 9 / 10)) (max 1 (h * 9 / 10))
  in
  let pw, ph = cap w1 h1 in
  (columns, ceil_div ph cell_h, pw, ph)

(* ---- thread-transcript projection ---- *)

type intervening = Hidden_reasoning | Sleep_item | Visible_item

(* computer groups join only within one turn and across
   hidden/sleep items; ids dedupe, order preserved *)
let join_computer_groups ~same_turn ~intervening older newer =
  if not same_turn then None
  else
    match intervening with
    | Visible_item -> None
    | Hidden_reasoning | Sleep_item ->
        Some
          (older
          @ List.filter (fun id -> not (List.mem id older)) newer)

type tool_status =
  | Tool_completed
  | Tool_failed
  | Tool_in_progress
  | Tool_declined
  | Tool_pending

(* failed stays failed even with a missing/zero exit code;
   the recorded exit becomes 1, duration zero *)
let command_outcome ~status ~exit_code =
  match status with
  | Tool_failed -> (Tool_failed, 1, 0)
  | Tool_completed -> (Tool_completed, Option.value exit_code ~default:0, 0)
  | s -> (s, Option.value exit_code ~default:0, 0)

let tool_presentations ~status ~label ~output =
  let compact =
    match status with
    | Tool_declined -> "Declined \xc2\xb7 " ^ label
    | Tool_failed -> "Failed \xc2\xb7 " ^ label
    | Tool_in_progress | Tool_pending -> "Running \xc2\xb7 " ^ label
    | Tool_completed -> label
  in
  (compact, compact ^ if output = "" then "" else "\n" ^ output)

(* historical fallback keeps status/output and group
   boundaries; agent fallback hides pending duplicates of
   v2 activity *)
let historical_cells ~status ~label ~output =
  let compact, detailed = tool_presentations ~status ~label ~output in
  [ compact; detailed; compact ]

let agent_tool_visible ~status ~duplicates_v2 =
  match status with
  | Tool_pending -> not duplicates_v2
  | _ -> true

(* ---- transcript view state ---- *)

type view = {
  following : bool;
  explicit_pause : bool;
  tail_visible : bool;
  height : int;
  selection : string option;
  searching : bool;
  loading : bool;
  failed : bool;
  unseen : bool;
  activity_focused : bool;
  hover : bool;
  revision : int;
  displayed_revision : int;
  position : int;
}

let default_view =
  { following = true; explicit_pause = false; tail_visible = true;
    height = 10; selection = None; searching = false;
    loading = false; failed = false; unseen = false;
    activity_focused = false; hover = false; revision = 0;
    displayed_revision = 0; position = 0 }

let follow_control_visible v =
  (not v.following) && (not v.tail_visible) && v.height > 0

let empty_click v =
  if v.explicit_pause then v
  else { v with following = true; tail_visible = true }

let scroll v ~rows =
  if rows = 0 then v
  else if rows < 0 then
    { v with following = false; explicit_pause = true;
             tail_visible = false; position = v.position + rows }
  else
    { v with position = v.position + rows;
             tail_visible = v.position + rows >= 0;
             following = v.position + rows >= 0 }

let resize v ~height ~tail_fits =
  { v with height;
           tail_visible = v.tail_visible || tail_fits;
           following = v.following || (tail_fits && not v.explicit_pause) }

let copy_at_bottom v =
  { v with selection = None; following = false; tail_visible = true }

let close_find v =
  { v with searching = false; following = false; tail_visible = true }

let live_update v ~text_changed =
  if v.selection <> None && not v.following then
    (* copying a live selection retains the displayed revision *)
    { v with revision = v.revision + if text_changed then 1 else 0 }
  else
    { v with revision = v.revision + 1;
             displayed_revision = v.revision + 1 }

let control_click v ~inside ~drag_out =
  if (not (follow_control_visible v)) || not inside || drag_out
  then (v, false)
  else
    ( { v with following = true; explicit_pause = false;
               tail_visible = true },
      true )

let height_change v ~height ~pause =
  (* backfill after an empty click; a deliberate pause and
     the selection survive, the last row stays anchored *)
  { v with height; following = pause = `None;
           explicit_pause = pause <> `None }

(* ---- footer ---- *)

let footer_text ~width v =
  let fit s =
    if String.length s <= width then s
    else
      (* narrow footers keep the complete exit hint *)
      if contains s "esc" then
        let esc = "esc clear" in
        if width >= String.length esc then esc else s
      else String.sub s 0 (max 0 width)
  in
  if v.selection <> None && v.loading then
    Some
      (fit
         "\xe2\x86\x91 Loading earlier messages\xe2\x80\xa6 \xc2\xb7 \xe2\x8c\x83c copy \xc2\xb7 enter copy & follow \xc2\xb7 esc clear")
  else if v.selection <> None then
    Some (fit "\xe2\x8c\x83c copy \xc2\xb7 enter copy & follow \xc2\xb7 esc clear")
  else if v.loading && v.unseen then
    Some
      (fit
         "\xe2\x86\x91 Loading earlier messages\xe2\x80\xa6 \xc2\xb7 New activity \xc2\xb7 esc latest")
  else if v.loading then
    Some (fit "\xe2\x86\x91 Loading earlier messages\xe2\x80\xa6 \xc2\xb7 esc latest")
  else if v.failed then
    Some
      (fit
         "New activity \xc2\xb7 Retry history: \xe2\x8c\xa5</\xe2\x8c\x83home.  esc latest")
  else if v.unseen && not v.following then
    Some (fit "New activity \xc2\xb7 esc latest")
  else if v.activity_focused then
    Some (fit "enter expand \xc2\xb7 esc latest")
  else if (not v.following) && not v.tail_visible then
    Some (fit "\xe2\x86\x93 latest \xc2\xb7 esc latest")
  else None

let selection_hint ~selected_text ~mouse_down:_ =
  (* hints follow the selected text, not the mouse press *)
  if selected_text = "" then None
  else Some "\xe2\x8c\x83c copy \xc2\xb7 esc clear"

let search_footer ~query ~caret ~loading:_ ~failed:_ =
  (query, caret, "esc close \xc2\xb7 enter next")

let footer_key_action ~searching key =
  match (searching, key) with
  | true, "esc" -> `Close_search
  | true, _ -> `Query_text
  | false, "esc" -> `Latest
  | false, "q" -> `Prose
  | false, _ -> `Prose

(* ---- layout cache / images ---- *)

type layout_key = {
  lwidth : int;
  tick : int;
  geometry : int * int;
  mutable_frame : bool;
}

let layout_cache_step cache key =
  if List.mem key cache then (cache, false)
  else
    let cache = key :: cache in
    (* recent entries reused, old entries evicted (cap 4) *)
    (List.filteri (fun i _ -> i < 4) cache, true)

let markdown_image_regions ~compact ~labelled =
  if compact && labelled then 1 else 0

(* an inspected photo needs its own local workspace; a
   cached namesake from elsewhere never loads *)
let image_loadable ~own_workspace ~cached_namesake:_ = own_workspace

let refit_image ~cell_w ~cell_h ~columns ~rows =
  (columns * cell_w, rows * cell_h)

let fullscreen_preview ~in_text_surface:_ = false

(* ---- prompt header ---- *)

let header_reserved ~reading ~prompt_visible ~height =
  reading && (not prompt_visible) && height >= 6

let sanitize_header ~width s =
  let s = strip_controls s |> trim in
  if String.length s <= width then s
  else String.sub s 0 (max 0 (width - 3)) ^ "\xe2\x80\xa6"

let header_style_matches ~pinned ~original = pinned = original

(* ---- turn details ---- *)

let tool_group_label ~count ~last_call =
  let first_line =
    match split_lines last_call with
    | [] -> ""
    | l :: _ -> l
  in
  let suffix =
    if contains last_call "\n" then " \xe2\x80\xa6" else ""
  in
  Printf.sprintf "%d tool calls \xc2\xb7 %s%s" count first_line suffix

(* ---- right-click copy ---- *)

type copy_result = Copy_error | Copy_unconfirmed | Copy_confirmed

(* selection clears only on a confirmed copy; the reading
   position never moves *)
let right_click_copy v ~result =
  match result with
  | Copy_confirmed -> { v with selection = None }
  | Copy_error | Copy_unconfirmed -> v

let right_click_action _v ~inside ~press ~selection =
  if inside && press && selection <> None && selection <> Some ""
  then selection
  else None
