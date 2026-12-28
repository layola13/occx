(* Bottom-pane popup / preview / status small-view decision
   surface (tui support round three B, cli line supporting
   tui, 2026-12-27).  Semantic 1:1 state for the upstream
   pending-input preview, async-question editor, mentions
   and file-search popups, actionable banner, status-line
   styling/rendering, effort transition, footer, unified
   exec footer and voice strip.  Fail-open first: an
   unpainted or clipped banner/question choice can never
   submit, stale search results never replace the current
   query, handled questions never reopen, and hyperlink
   destinations stay complete while visible text clips.
   Registered unwired gap: the live bottom pane does not
   yet delegate painting to this module; pins cover the
   decision surface, not PTY frames.  ococ overlap
   registered only; no replacement. *)

let contains haystack needle =
  let n = String.length needle and h = String.length haystack in
  let rec go i =
    i + n <= h && (String.sub haystack i n = needle || go (i + 1))
  in
  n = 0 || go 0

let starts_with s prefix =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

let ends_with s suffix =
  String.length s >= String.length suffix
  && String.sub s (String.length s - String.length suffix)
       (String.length suffix)
     = suffix

let width_of = Codex_width_line_truncation.display_width
(* Hard clip, no ellipsis: preview/status rows clip oversized
   tokens while hyperlink destinations stay complete.
   Grapheme-based so joined emoji never split. *)
let clip s w =
  if w <= 0 then ""
  else
    let rec go acc used = function
      | [] -> String.concat "" (List.rev acc)
      | g :: rest ->
          let gw = width_of g in
          if used + gw > w then String.concat "" (List.rev acc)
          else go (g :: acc) (used + gw) rest
    in
    go [] 0 (Codex_buffer_grapheme_diff.graphemes s)

let trim_right s =
  let rec go i =
    if i > 0 && s.[i - 1] = ' ' then go (i - 1) else String.sub s 0 i
  in
  go (String.length s)

let split_lines s =
  let s =
    let b = Buffer.create (String.length s) in
    let rec go i =
      if i < String.length s then
        if s.[i] = '\r' && i + 1 < String.length s && s.[i + 1] = '\n'
        then (
          Buffer.add_char b '\n';
          go (i + 2))
        else (
          Buffer.add_char b s.[i];
          go (i + 1))
    in
    go 0;
    Buffer.contents b
  in
  String.split_on_char '\n' s

let take n xs =
  let rec go n = function
    | [] -> []
    | _ when n <= 0 -> []
    | x :: rest -> x :: go (n - 1) rest
  in
  go n xs

let drop n xs =
  let rec go n = function
    | [] -> []
    | _ :: rest when n > 0 -> go (n - 1) rest
    | xs -> xs
  in
  go n xs

(* Word wrap that clips an oversized token to one row instead
   of expanding it into wrapped ellipsis rows. *)
let wrap_words ~width text =
  if width <= 0 then []
  else if text = "" then [ "" ]
  else
    let words =
      String.split_on_char ' ' text |> List.filter (fun w -> w <> "")
    in
    match words with
    | [] -> [ "" ]
    | _ ->
        let lines = ref [] and cur = ref "" in
        List.iter
          (fun word ->
            let word = clip word width in
            if !cur = "" then cur := word
            else if width_of !cur + 1 + width_of word <= width then
              cur := !cur ^ " " ^ word
            else (
              lines := !cur :: !lines;
              cur := word))
          words;
        if !cur <> "" then lines := !cur :: !lines;
        List.rev !lines

let extract_url text =
  let rec find_from i =
    if i + 8 > String.length text then None
    else if String.sub text i 8 = "https://" then Some i
    else if i + 7 <= String.length text && String.sub text i 7 = "http://"
    then Some i
    else find_from (i + 1)
  in
  match find_from 0 with
  | None -> None
  | Some start ->
      let rec stop i =
        if i >= String.length text then i
        else
          match text.[i] with
          | ' ' | '\n' | '\t' | ')' | ']' | '"' -> i
          | _ -> stop (i + 1)
      in
      let stop = stop start in
      (* A sentence-final period is not part of the destination. *)
      let stop =
        if stop > start && text.[stop - 1] = '.' then stop - 1 else stop
      in
      Some (String.sub text start (stop - start))

(* (visible linked text, complete destination) after clipping
   the rendered row to [width]; the destination never clips. *)
let clipped_link ~width text =
  match extract_url text with
  | None -> ("", "")
  | Some url ->
      let visible = clip text width in
      let linked =
        if contains visible url then url
        else
          (* longest prefix of the url still visible *)
          let rec go n =
            if n <= 0 then ""
            else if contains visible (String.sub url 0 n) then
              String.sub url 0 n
            else go (n - 1)
          in
          go (min (String.length url) (String.length visible))
      in
      (linked, url)

(* ---- pending input preview ---- *)

type preview = {
  pending_steers : string list;
  rejected_steers : string list;
  queued_messages : string list;
  edit_binding : string option;
  interrupt_binding : string option;
  questions_present : bool;
}

let empty_preview =
  {
    pending_steers = [];
    rejected_steers = [];
    queued_messages = [];
    edit_binding = Some "shift+left";
    interrupt_binding = Some "esc";
    questions_present = false;
  }

let preview_line_limit = 3

let preview_message_rows ~width message =
  let avail = max 1 (width - 4) in
  let source = take (preview_line_limit + 1) (split_lines message) in
  let wrapped =
    List.concat_map (fun line -> wrap_words ~width:avail line) source
  in
  let rows = take preview_line_limit wrapped in
  let rows =
    List.mapi
      (fun i row -> (if i = 0 then "  ↳ " else "    ") ^ row)
      rows
  in
  if List.length wrapped > preview_line_limit then rows @ [ "    …" ]
  else rows

let preview_header_rows ~width header =
  match wrap_words ~width:(max 1 (width - 2)) header with
  | [] -> []
  | first :: rest -> ("• " ^ first) :: List.map (fun r -> "  " ^ r) rest

let preview_lines ~width p =
  if
    width < 4
    || (p.pending_steers = [] && p.rejected_steers = []
       && p.queued_messages = [])
  then []
  else
    let section header messages lines =
      let lines =
        if lines = [] then lines else lines @ [ "" ]
      in
      lines @ preview_header_rows ~width header
      @ List.concat_map (preview_message_rows ~width) messages
    in
    let lines =
      if p.pending_steers = [] then []
      else
        let header =
          "Messages to be submitted after next tool call"
          ^
          match p.interrupt_binding with
          | None -> ""
          | Some binding ->
              " (press " ^ binding ^ " to interrupt and send immediately)"
        in
        section header p.pending_steers []
    in
    let lines =
      if p.rejected_steers = [] then lines
      else
        section "Messages to be submitted at end of turn" p.rejected_steers
          lines
    in
    let lines =
      if p.queued_messages = [] then lines
      else section "Queued follow-up inputs" p.queued_messages lines
    in
    let lines =
      match (p.queued_messages, p.questions_present, p.edit_binding) with
      | [], _, _ | _, true, _ | _, _, None -> lines
      | _, false, Some binding ->
          lines @ [ "    " ^ binding ^ " edit last queued message" ]
    in
    List.map (fun line -> trim_right (clip line width)) lines

let preview_desired_height ~width p = List.length (preview_lines ~width p)

(* Only a complete steer header painted in this frame may take
   over the interrupt shortcut. *)
let preview_painted_steer_hint ~width ~height p =
  if p.pending_steers = [] || p.interrupt_binding = None then false
  else
    let header =
      "Messages to be submitted after next tool call (press "
      ^ Option.value p.interrupt_binding ~default:""
      ^ " to interrupt and send immediately)"
    in
    List.length (preview_header_rows ~width header) <= height

(* ---- async questions ---- *)

type question = {
  qid : string;
  source : string;
  title : string;
  options : string list;
  draft : string;
  choice : string option;
  other_draft : string;
  selected : int option;
}

type question_editor = {
  pending : question list;
  handled : string list;
  current : int;
  expanded : bool;
  submission : (string list * string * bool) option;
  history : string list;
  history_recall : int option;
}

let empty_editor =
  {
    pending = [];
    handled = [];
    current = 0;
    expanded = false;
    submission = None;
    history = [];
    history_recall = None;
  }

let max_question_options = 32

let append_questions editor ~source questions =
  let fresh =
    questions
    |> List.mapi (fun i (title, options) ->
           let qid =
             "[\"request_user_input_async\",\"" ^ source ^ "\","
             ^ string_of_int i ^ "]"
           in
           (qid, title, options))
    |> List.filter (fun (qid, _, _) ->
           (not (List.mem qid editor.handled))
           && not
                (List.exists (fun q -> q.qid = qid) editor.pending))
    |> List.map (fun (qid, title, options) ->
           {
             qid;
             source;
             title;
             options = take max_question_options options;
             draft = "";
             choice = None;
             other_draft = "";
             selected = (if options = [] then None else Some 0);
           })
  in
  { editor with pending = editor.pending @ fresh }

let unanswered_count editor = List.length editor.pending

let current_question editor =
  if editor.current < List.length editor.pending then
    Some (List.nth editor.pending editor.current)
  else None

let update_current editor f =
  {
    editor with
    pending =
      List.mapi
        (fun i q -> if i = editor.current then f q else q)
        editor.pending;
  }

let remove_questions editor ids =
  {
    editor with
    pending =
      List.filter (fun q -> not (List.mem q.qid ids)) editor.pending;
    handled = editor.handled @ ids;
    current = 0;
  }

(* Unknown ids are inert; a legacy bare source id resolves the
   whole source message. *)
let resolve_answers editor ids =
  let known q =
    List.mem q.qid ids || List.mem q.source ids
  in
  let removed = List.filter known editor.pending in
  let editor =
    {
      editor with
      pending = List.filter (fun q -> not (known q)) editor.pending;
      handled =
        editor.handled @ ids
        @ List.map (fun q -> q.qid) removed;
      current = 0;
    }
  in
  (editor, removed <> [])

let capture editor = (editor.pending, editor.handled, editor.current)

let restore editor (pending, handled, current) =
  (* Handled questions in the snapshot stay handled even if a
     replay re-appends them afterwards. *)
  {
    editor with
    pending =
      List.filter (fun q -> not (List.mem q.qid handled)) pending;
    handled;
    current = min current (max 0 (List.length pending - 1));
  }

let question_touched q =
  q.draft <> "" || q.choice <> None || q.other_draft <> ""

(* Turn completion keeps confirmed/large drafts, drops
   untouched requests, and never fabricates a submission. *)
let turn_completed editor =
  {
    editor with
    pending = List.filter question_touched editor.pending;
    submission = None;
    current = 0;
  }

let expire_before_turn editor =
  { editor with pending = []; expanded = false; current = 0 }

let navigate editor ~forward =
  let n = List.length editor.pending in
  if n = 0 then (editor, false)
  else
    let next =
      if forward then min (n - 1) (editor.current + 1)
      else max 0 (editor.current - 1)
    in
    ( { editor with current = next; history_recall = None },
      next <> editor.current )

let select_option editor index =
  update_current editor (fun q ->
      {
        q with
        selected = Some index;
        choice =
          (if index < List.length q.options then
             Some (List.nth q.options index)
           else q.choice);
      })

let other_index q = List.length q.options

let other_label q =
  let label =
    if String.trim q.other_draft = "" then "Other" else q.other_draft
  in
  (* Bounded even for combining-mark floods. *)
  if String.length label <= 128 then label
  else String.sub label 0 128

let strip_markdown_emphasis s =
  let b = Buffer.create (String.length s) in
  String.iter (fun c -> if c <> '*' then Buffer.add_char b c) s;
  Buffer.contents b

(* Named choices plus the Other row; five-column prefix. *)
let answer_height ~width options =
  if width <= 0 then 0
  else
    List.fold_left
      (fun acc option ->
        let text = strip_markdown_emphasis option in
        acc + max 1 ((5 + width_of text + width - 1) / width))
      1 options

let question_desired_height ~width ~title_rows options =
  let total = title_rows + answer_height ~width options + 2 in
  min 65535 total

(* A choice may submit only when fully painted and every line
   has been read; paging before a paint authorizes nothing. *)
type read_state = {
  painted : bool;
  read_lines : int;
  total_lines : int;
  selection : int;
}

let can_submit_choice rs =
  rs.painted && rs.read_lines >= rs.total_lines

let page_choice rs ~rendered =
  if not rendered then rs
  else
    {
      rs with
      read_lines = min rs.total_lines (rs.read_lines + 4);
      painted = true;
    }

let leave_choice rs = { rs with painted = false; read_lines = 0 }

let submit_question editor ~fully_painted =
  match current_question editor with
  | None -> editor
  | Some _ when not fully_painted -> editor
  | Some q ->
      let answer =
        match q.choice with
        | Some choice -> choice
        | None ->
            if String.trim q.other_draft <> "" then q.other_draft
            else q.draft
      in
      if String.trim answer = "" && q.options <> [] then editor
      else
        {
          editor with
          submission =
            Some ([ q.qid ], "> " ^ q.title ^ "\n\n" ^ answer, false);
        }

let skip_question editor ~fully_painted =
  if not fully_painted then editor
  else
    match editor.submission with
    | Some (ids, text, queued) ->
        let ids =
          match current_question editor with
          | Some q when not (List.mem q.qid ids) -> ids @ [ q.qid ]
          | _ -> ids
        in
        { editor with submission = Some (ids, text, queued) }
    | None -> submit_question editor ~fully_painted:true

(* Whitespace-only paste never queues another answer. *)
let paste_answer editor text =
  if String.trim text = "" then editor
  else
    update_current editor (fun q ->
        if q.options = [] then { q with draft = q.draft ^ text }
        else { q with other_draft = q.other_draft ^ text })

let history_recall_up editor =
  match editor.history with
  | [] -> (editor, "")
  | _ ->
      let idx =
        match editor.history_recall with
        | None -> List.length editor.history - 1
        | Some i -> max 0 (i - 1)
      in
      ({ editor with history_recall = Some idx }, List.nth editor.history idx)

(* Cross-context accept bindings must not advertise a submit
   hint the question editor will not honor. *)
let question_footer ~accept_binding ~cross_context =
  if cross_context then "⌃] skip   ⇧→ prev question"
  else accept_binding ^ " submit   ⌃] skip   ⇧→ prev question"

let markdown_bold_text title =
  let rec find i =
    if i + 1 >= String.length title then None
    else if title.[i] = '*' && title.[i + 1] = '*' then Some i
    else find (i + 1)
  in
  match find 0 with
  | None -> ""
  | Some start -> (
      let rest = String.sub title (start + 2) (String.length title - start - 2) in
      match find 0 with
      | _ -> (
          let rec find2 i =
            if i + 1 >= String.length rest then String.length rest
            else if rest.[i] = '*' && rest.[i + 1] = '*' then i
            else find2 (i + 1)
          in
          String.sub rest 0 (find2 0)))

let normalize_question_title title =
  split_lines title |> String.concat "\n"

(* Long prompts keep the active input row inside the viewport. *)
let question_viewport_rows ~height ~title_rows =
  let title_visible = max 0 (min title_rows (height - 2)) in
  (title_visible, height - title_visible >= 1)

(* Digit selection: a key-repeat of the selecting digit does
   not type into Other; later deliberate digits do. *)
let digit_press ~selected_other ~repeat ~draft digit =
  if selected_other && repeat then draft else draft ^ digit

(* ---- mentions / file-search popups ---- *)

let max_popup_rows = 8

type mention_row = {
  display_name : string;
  description : string option;
  kind : string;
  insert_text : string;
  match_indices : int list;
}

(* Visible window always contains the selection. *)
let popup_visible_window ~total ~height ~selected =
  if total = 0 || height <= 0 then (0, 0)
  else
    let height = min height total in
    let start =
      if selected < height then 0
      else min (total - height) (selected - height + 1)
    in
    (start, start + height)

let mention_render_rows ~width ~height rows ~selected ~empty_message =
  if rows = [] then [ clip empty_message width ]
  else
    let start, stop =
      popup_visible_window ~total:(List.length rows) ~height ~selected
    in
    rows
    |> List.mapi (fun i r -> (i, r))
    |> List.filter (fun (i, _) -> i >= start && i < stop)
    |> List.map (fun (i, r) ->
           let prefix = if i = selected then "› " else "  " in
           let suffix =
             match r.description with
             | Some d -> "  " ^ d
             | None -> "  " ^ r.kind
           in
           trim_right (clip (prefix ^ r.display_name ^ suffix) width))

(* Filesystem rows align the parent path by terminal cells,
   not bytes: column = widest basename + 4. *)
let filesystem_parent_column names =
  let basename name =
    match String.rindex_opt name '/' with
    | Some i -> String.sub name (i + 1) (String.length name - i - 1)
    | None -> name
  in
  List.fold_left (fun acc n -> max acc (width_of (basename n))) 0 names + 4

let parent_path_of name =
  match String.rindex_opt name '/' with
  | Some i -> String.sub name 0 (i + 1)
  | None -> ""

(* Truncation keeps whole graphemes (joined emoji stay intact)
   and reserves room for the distinguishing parent path. *)
let center_truncate ~width text =
  if width_of text <= width then text
  else if width <= 1 then clip text width
  else
    let head = (width - 1) / 2 in
    let tail = width - 1 - head in
    let graphemes = Codex_buffer_grapheme_diff.graphemes text in
    let take_width budget xs =
      let rec go acc used = function
        | [] -> String.concat "" (List.rev acc)
        | g :: rest ->
            let gw = width_of g in
            if used + gw > budget then String.concat "" (List.rev acc)
            else go (g :: acc) (used + gw) rest
      in
      go [] 0 xs
    in
    let tail_text =
      take_width tail (List.rev graphemes)
      |> Codex_buffer_grapheme_diff.graphemes |> List.rev
      |> String.concat ""
    in
    take_width head graphemes ^ "…" ^ tail_text

let mention_display_name ~width name =
  if width_of name <= width then name
  else
    let parent = parent_path_of name in
    let base =
      String.sub name (String.length parent)
        (String.length name - String.length parent)
    in
    if parent = "" then center_truncate ~width name
    else if width_of base + 2 <= width then
      clip parent (width - width_of base - 1) ^ base
    else
      (* Keep distinguishing parent room and the filename
         extension; center-truncate the filename itself. *)
      let parent_display =
        if width_of parent <= width / 3 then parent
        else clip parent (max 1 (width / 3))
      in
      parent_display
      ^ center_truncate
          ~width:(max 1 (width - width_of parent_display))
          base

type file_popup = {
  display_query : string;
  pending_query : string;
  waiting : bool;
  matches : string list;
  selected : int option;
}

let empty_file_popup =
  {
    display_query = "";
    pending_query = "";
    waiting = true;
    matches = [];
    selected = None;
  }

let file_popup_set_query p query =
  if query = p.pending_query then p
  else { p with pending_query = query; waiting = true }

let file_popup_set_empty_prompt _ =
  { empty_file_popup with waiting = false }

(* Stale results for an old query are ignored entirely. *)
let file_popup_set_matches p ~query matches =
  if query <> p.pending_query then p
  else
    let matches = take max_popup_rows matches in
    {
      display_query = query;
      pending_query = query;
      waiting = false;
      matches;
      selected =
        (match (p.selected, matches) with
        | _, [] -> None
        | None, _ -> Some 0
        | Some i, _ -> Some (min i (List.length matches - 1)));
    }

let file_popup_move_down p =
  match (p.selected, p.matches) with
  | None, _ | _, [] -> p
  | Some i, _ ->
      { p with selected = Some ((i + 1) mod List.length p.matches) }

let file_popup_selected p =
  match p.selected with
  | Some i when i < List.length p.matches -> Some (List.nth p.matches i)
  | _ -> None

let file_popup_height p =
  max 1 (min max_popup_rows (List.length p.matches)) + 2

let file_popup_empty_message p =
  if p.waiting then "  loading..." else "  no matches"

(* Narrow rows keep the filename; the inserted path is the
   original, never the truncated display. *)
let file_display_name ~width path =
  mention_display_name ~width:(max 0 (width - 2)) path

let fuzzy_highlighted ~query display =
  if contains display query then query else ""

(* ---- actionable banner ---- *)

type banner_dismissal = Persistent | Dismissible

type banner = {
  title : string;
  description : string;
  actions : (string * string option) list;
  dismissal : banner_dismissal;
  painted : bool;
  clipped_actions : int;
  task_running : bool;
  promoted : bool;
  accept_hint : string;
  cancel_hint : string;
  draft : string;
}

let banner_visible b = b.painted && not b.task_running

let banner_lines b =
  if not (banner_visible b) then []
  else
    let lines = [ b.title ] in
    let lines =
      if b.description = "" then lines else lines @ [ b.description ]
    in
    let visible_actions = take (List.length b.actions - b.clipped_actions) b.actions in
    let lines =
      lines @ List.map (fun (name, _) -> "› " ^ name) visible_actions
    in
    let lines =
      if b.promoted && b.actions <> [] then
        lines @ [ b.accept_hint ^ " select · " ^ b.cancel_hint ^ " back" ]
      else if b.actions = [] && b.dismissal = Dismissible then
        lines @ [ "esc to dismiss" ]
      else lines
    in
    lines

type banner_key_result =
  | Banner_composer_input of string
  | Banner_open_url of string
  | Banner_dismissed
  | Banner_ignored

(* Keys reach banner actions only after a frame painted them
   fully; hidden/clipped/task-hidden banners leave input to
   the composer and preserve hidden shortcuts. *)
let banner_handle_key b ~key =
  if not (banner_visible b) then Banner_composer_input key
  else if b.clipped_actions > 0 then Banner_composer_input key
  else if key = b.accept_hint || key = "1" then
    match b.actions with
    | (_, Some url) :: _ -> Banner_open_url url
    | _ :: _ -> Banner_dismissed
    | [] -> Banner_composer_input key
  else if key = b.cancel_hint then
    if b.promoted then Banner_dismissed else Banner_composer_input key
  else if key = "esc" then
    match b.dismissal with
    | Dismissible -> Banner_dismissed
    | Persistent -> Banner_ignored
  else Banner_composer_input key

(* ---- status-line styling ---- *)

type color =
  | Reset
  | Cyan
  | Green
  | Magenta
  | Red
  | Gray
  | Dark_gray
  | Indexed of int
  | Rgb of int * int * int

type segment_style = {
  fg : color;
  dim : bool;
  underlined : bool;
  link : string option;
}

let secondary_style =
  { fg = Reset; dim = true; underlined = false; link = None }

let accent_of_item = function
  | "model" | "provider" | "reasoning" -> "model"
  | "current-dir" | "project-root" -> "path"
  | "git-branch" | "pull-request" | "branch-changes" -> "branch"
  | "status" -> "state"
  | "context" | "tokens" | "credits" | "cost" -> "usage"
  | "limit" -> "limit"
  | "version" | "hostname" | "session" | "profile" -> "metadata"
  | "thread" -> "thread"
  | "progress" -> "progress"
  | _ -> "mode"

let accent_fallback = function
  | "path" | "usage" | "progress" -> Green
  | "branch" | "limit" | "thread" -> Magenta
  | _ -> Cyan

let soften_color = function
  | Rgb (r, g, b) ->
      let luma = (77 * r + 150 * g + 29 * b) / 256 in
      let soften c = (c * 85 + luma * 15 + 50) / 100 in
      Rgb (soften r, soften g, soften b)
  | c -> c

let luminance = function
  | Rgb (r, g, b) -> (77 * r + 150 * g + 29 * b) / 256
  | _ -> 128

(* Pale theme colors are darkened until readable on a light
   background; saturated colors pass through. *)
let readable_on_light = function
  | Rgb (r, g, b) as c ->
      if luminance c <= 160 then c
      else Rgb (r * 55 / 100, g * 55 / 100, b * 55 / 100)
  | c -> c

type color_level = No_color | Ansi16 | Full_color

let status_segments ~use_theme ~level ~light_background ~theme_color
    ~pr_url segments =
  match segments with
  | [] -> None
  | _ ->
      let render (item, text) =
        let text =
          let b = Buffer.create (String.length text) in
          String.iter
            (fun c -> if Char.code c >= 32 then Buffer.add_char b c)
            text;
          Buffer.contents b
        in
        let accent = accent_of_item item in
        let fg =
          if not use_theme then Reset
          else
            match theme_color accent with
            | Some c -> soften_color c
            | None -> accent_fallback accent
        in
        let fg =
          match level with
          | No_color -> Reset
          | Ansi16 -> (
              match fg with
              | Rgb _ | Indexed _ -> accent_fallback accent
              | c -> c)
          | Full_color ->
              if light_background then readable_on_light fg else fg
        in
        ( text,
          {
            fg;
            dim = not use_theme;
            underlined = item = "pull-request";
            link = (if item = "pull-request" then pr_url else None);
          } )
      in
      let rec join = function
        | [] -> []
        | [ s ] -> [ render s ]
        | s :: rest -> render s :: (" · ", secondary_style) :: join rest
      in
      Some (join segments)

let segments_text segments =
  String.concat "" (List.map fst segments)

(* ---- status-line rendering / clipping ---- *)

(* Cells of a one-row status line: (symbol, link) per column,
   ellipsis in the last column on overflow, links stay on
   their painted cells across wide/halfwidth graphemes. *)
let status_line_cells ~width spans =
  if width <= 0 then []
  else
    let cells = ref [] and col = ref 0 in
    List.iter
      (fun (text, link) ->
        List.iter
          (fun (cp, symbol) ->
            let w = max 1 (Codex_text.codepoint_width cp) in
            if !col < width then (
              cells := (symbol, link) :: !cells;
              col := !col + w;
              for _ = 2 to w do
                if !col <= width then cells := ("", link) :: !cells
              done))
          (Codex_text.codepoints text))
      spans;
    let cells = List.rev !cells in
    let total_width =
      List.fold_left (fun acc (t, _) -> acc + width_of t) 0 spans
    in
    if total_width <= width then cells
    else take (width - 1) cells @ [ ("…", None) ]

let status_tree_rows ~width ~height lines =
  let rows = take height lines in
  let rows = List.map (fun line -> clip line width) rows in
  if List.length lines > height && rows <> [] then
    let rec mark_last = function
      | [] -> []
      | [ last ] -> [ clip last (max 0 (width - 1)) ^ "…" ]
      | x :: rest -> x :: mark_last rest
    in
    mark_last rows
  else rows

(* Bundled provider fields wrap as whole fields with a gap. *)
let bundled_status_rows ~width fields =
  let rec go rows cur = function
    | [] -> List.rev (if cur = "" then rows else cur :: rows)
    | field :: rest ->
        if cur = "" then go rows field rest
        else if width_of cur + 1 + width_of field <= width then
          go rows (cur ^ " " ^ field) rest
        else go (cur :: rows) field rest
  in
  go [] "" fields

type geometry_cache = { cached_size : (int * int) option; visits : int }

let measure_geometry cache ~width ~height =
  match cache.cached_size with
  | Some (w, h) when w = width && h = height -> (cache, 0)
  | _ -> ({ cached_size = Some (width, height); visits = cache.visits + 1 }, 1)

(* ---- effort status-line transition ---- *)

type transition_phase = Pending | Running | Finished

let transition_frame ~tier ~previous ~current ~elapsed_ms ~width =
  if width <= 0 then None
  else if elapsed_ms < 700 then
    (* outgoing line slides right and clips at the edge *)
    let offset = elapsed_ms / 300 in
    Some (clip (String.make offset ' ' ^ previous) width)
  else if elapsed_ms < 2020 then
    let label =
      tier |> String.uppercase_ascii
      |> fun s ->
      List.init (String.length s) (fun i -> String.make 1 s.[i])
      |> String.concat " "
    in
    let pad = max 0 ((width - width_of label) / 2) in
    Some (clip (String.make pad ' ' ^ label) width)
  else Some (clip current width)

let transition_links ~elapsed_ms ~old_url ~new_url =
  if elapsed_ms < 700 then Some old_url
  else if elapsed_ms < 2020 then None
  else Some new_url

(* Palette colors survive the fade; only dimming is added. *)
let fade_style style =
  { style with dim = true }

(* Ultra letters start scattered at the edges and converge. *)
let tier_label_positions ~width ~assemble tier =
  let n = String.length tier in
  if n = 0 then []
  else
    let gap_count = n - 1 in
    let compact_width = n + gap_count in
    let max_extra = max 0 (width - compact_width) in
    let assemble = max 0.0 (min 1.0 assemble) in
    let spread =
      int_of_float (Float.round (float_of_int max_extra *. (1.0 -. assemble)))
    in
    let weights =
      List.init gap_count (fun index ->
          abs ((index * 2 + 1) - gap_count) + 1)
    in
    let weight_total = max 1 (List.fold_left ( + ) 0 weights) in
    let gaps =
      List.map (fun w -> 1 + (spread * w / weight_total)) weights
    in
    let label_width = n + List.fold_left ( + ) 0 gaps in
    let left = max 0 (width - label_width) / 2 in
    let rec go pos = function
      | [] -> [ pos ]
      | gap :: rest -> pos :: go (pos + 1 + gap) rest
    in
    go left gaps

(* ---- footer / unified exec / voice ---- *)

let footer_hint_items items =
  List.map
    (fun (key, label) ->
      let fg = if key = "voice" then Red else Reset in
      (key ^ " " ^ label, fg))
    items

(* Status text truncates before the mode indicator is lost. *)
let footer_status_with_mode ~width ~status ~mode =
  let mode_label = mode ^ " mode" in
  let avail = width - width_of mode_label - 3 in
  if width_of status <= avail then status ^ " · " ^ mode_label
  else clip status (max 0 (avail - 1)) ^ "… · " ^ mode_label

type unified_exec = { processes : string list }

let unified_summary u =
  match u.processes with
  | [] -> None
  | processes ->
      let count = List.length processes in
      Some
        (string_of_int count ^ " background terminal"
        ^ (if count = 1 then "" else "s")
        ^ " running · /ps to view · /stop to close")

let unified_height ~width u =
  if width < 4 || u.processes = [] then 0 else 1

let unified_line ~width u =
  match unified_summary u with
  | None -> ""
  | Some summary -> trim_right (clip ("  " ^ summary) width)

type voice_state = {
  phase : [ `Connecting | `Active ];
  mic_live : bool;
  mic_muted : bool;
  mic_history : int list;
  speaker_history : int list;
  activity : string;
  mute_hint : string option;
}

let waveform_glyph sample =
  let blocks = [| "▁"; "▂"; "▃"; "▄"; "▅"; "▆"; "▇"; "█" |] in
  let level =
    if sample < 1 then 0
    else if sample < 30 then 1
    else if sample < 60 then 2
    else if sample < 95 then 3
    else if sample < 130 then 4
    else if sample < 170 then 5
    else if sample < 210 then 6
    else 7
  in
  blocks.(level)

let waveform ~muted ~count history =
  let samples =
    let tail = drop (max 0 (List.length history - count)) history in
    if List.length tail < count then
      List.init (count - List.length tail) (fun _ -> 0) @ tail
    else tail
  in
  String.concat ""
    (List.map (fun s -> waveform_glyph (if muted then 0 else s)) samples)

let voice_indicator v =
  if v.mic_muted || v.phase = `Connecting && not v.mic_live then
    ("◌", Dark_gray)
  else if v.mic_live then
    ((if v.phase = `Connecting then "◌" else "●"), Red)
  else ("◌", Dark_gray)

let voice_rows ~width v =
  let indicator, _ = voice_indicator v in
  let mute =
    match (v.phase, v.mute_hint) with
    | `Connecting, _ -> ""
    | `Active, Some hint -> hint ^ " mute     "
    | `Active, None -> "/voice mute     "
  in
  let header =
    " voice " ^ indicator ^ " " ^ v.activity ^ "     " ^ mute
    ^ "/voice stop"
  in
  let header =
    if width_of header <= width then header
    else
      (* narrow rows keep the stop control *)
      let keep = "/voice stop" in
      clip header (max 0 (width - width_of keep - 1)) ^ " " ^ keep
  in
  let mic = waveform ~muted:v.mic_muted ~count:6 v.mic_history in
  let speaker = waveform ~muted:false ~count:6 v.speaker_history in
  let body = "   mic " ^ mic ^ "  codex " ^ speaker in
  let body =
    if width_of body <= width then body
    else
      let mic = waveform ~muted:v.mic_muted ~count:3 v.mic_history in
      let speaker = waveform ~muted:false ~count:3 v.speaker_history in
      "   mic " ^ mic ^ "  codex " ^ speaker
  in
  (trim_right (clip header width), trim_right (clip body width))

let voice_mic_color v =
  if v.mic_muted || List.for_all (fun s -> s = 0) v.mic_history then
    Dark_gray
  else Cyan

let voice_speaker_color = Magenta
