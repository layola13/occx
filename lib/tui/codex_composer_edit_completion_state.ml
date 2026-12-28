(* Bottom-pane composer edit-history / completion /
   paste / slash-argument state machine (tui support
   round two B, 2026-12-27).  Semantic 1:1 for the
   chat_composer completion_target, edit_history,
   paste and slash_argument test surfaces.  Reuses
   Codex_composer_completion_paste (prefixed-token
   arbitration, dollar-query classification, large
   paste placeholder), Codex_slash_argument_walk
   (named-setting and MCP-login target walks),
   Codex_slash (command catalog), Codex_paste_burst
   timing constants and Codex_clipboard_paste_image
   size cap; adds the composer transaction layer those
   surfaces left as host hooks: grouped typing and
   backspace undo, complete Vim edit transactions
   (operator/search/replace/repeat/register), history
   search preview isolation, recovered-draft append,
   paste-burst tab/enter capture, image-path paste
   classification with shell unquoting, and the slash
   argument popup with async MCP server names.
   Fail-open first: bound mentions are never
   re-completed, shell parameters are never skill
   completions, untrusted image paths stay exact
   text, oversized images copy nothing, stale MCP
   results never reopen a dismissed picker, argument
   acceptance revalidates the draft, parent-owned and
   restricted modes never accept by accident, and an
   exposed bang or slash stays literal.
   Wiring gap registered: Codex_composer does not yet
   delegate its Vim edit-history transactions, slash
   argument popup or paste-burst tab handling to this
   module.  ococ overlap registered only. *)

module CP = Codex_composer_completion_paste
module AW = Codex_slash_argument_walk

let large_paste_char_threshold = 1000
let max_undo_steps = Codex_composer_edit_history.max_undo_steps
let max_undo_bytes = Codex_composer_edit_history.max_undo_bytes
let paste_flush_delay_ms =
  Codex_paste_burst.paste_burst_active_idle_timeout_ms + 1

(* ---- utf8 helpers; offsets are bytes, as upstream ---- *)

let char_len_at s i =
  let c = Char.code s.[i] in
  if c < 0x80 then 1
  else if c < 0xE0 then 2
  else if c < 0xF0 then 3
  else 4

let chars_of s =
  let n = String.length s in
  let rec go i acc =
    if i >= n then List.rev acc
    else
      let len = min (char_len_at s i) (n - i) in
      go (i + len) ((i, String.sub s i len) :: acc)
  in
  go 0 []

let char_count s = List.length (chars_of s)

let next_boundary s i =
  if i >= String.length s then String.length s
  else i + min (char_len_at s i) (String.length s - i)

let prev_boundary s i =
  let rec go j =
    if j >= i then j
    else
      let nxt = next_boundary s j in
      if nxt >= i then j else go nxt
  in
  if i <= 0 then 0 else go 0

let starts_with s p =
  String.length s >= String.length p
  && String.sub s 0 (String.length p) = p

let contains haystack needle =
  let n = String.length needle and h = String.length haystack in
  let rec go i =
    i + n <= h && (String.sub haystack i n = needle || go (i + 1))
  in
  n = 0 || go 0

let lower = String.lowercase_ascii

let trim s =
  let is_ws c = c = ' ' || c = '\t' || c = '\n' || c = '\r' in
  let n = String.length s in
  let rec lo i = if i < n && is_ws s.[i] then lo (i + 1) else i in
  let rec hi i = if i > 0 && is_ws s.[i - 1] then hi (i - 1) else i in
  let a = lo 0 and b = hi n in
  if b <= a then "" else String.sub s a (b - a)

(* ---- public types ---- *)

type key_code =
  | Char of string
  | Enter
  | Tab
  | Esc
  | Backspace
  | Delete
  | Up
  | Down
  | Left
  | Right
  | Home
  | End
  | Null
  | F7

type event = { code : key_code; ctrl : bool; alt : bool; shift : bool }

let ev code = { code; ctrl = false; alt = false; shift = false }
let char_ev c = ev (Char c)
let ctrl_char c = { (char_ev c) with ctrl = true }

type queued_action = Plain | Literal

type input_result =
  | No_result
  | Submitted of string
  | Queued of string * queued_action
  | Command of string
  | Command_with_args of string * string

type vim_mode = Normal | Insert | Replace

type element_kind =
  | Atomic
  | Image_element of string (* staged path *)
  | Large_paste_element of string (* label *)
  | Slash_element

type element = {
  mutable estart : int;
  mutable eend : int;
  payload : string option;
  kind : element_kind;
}

type snapshot = {
  stext : string;
  scursor : int;
  selements : (int * int * string option * element_kind) list;
  spending : (string * string) list;
  slocal : string list;
  sremote : string list;
  sselected_remote : int option;
  sbash : bool;
  sliteral : bool;
  svim_normal : bool;
}

type arg_popup = {
  ap_command : string;
  ap_range : int * int;
  ap_prefix : string;
  ap_candidates : string list;
  ap_selected : int;
  ap_identity : string;
  ap_loading : bool;
}

type popup =
  | No_popup
  | Command_popup of string list * int (* candidates, selected *)
  | Argument_popup of arg_popup

type history_search = {
  hs_query : string;
  hs_saved : snapshot;
  hs_saved_mode : vim_mode;
  hs_saved_pending : snapshot option;
  hs_saved_repeat : event list option;
  hs_saved_search : (string * string) option;
  hs_saved_replace_stack : (int * string * int) list;
  hs_stored : snapshot ref;
  hs_stored_dirty : bool ref;
}

type t = {
  mutable text : string;
  mutable cursor : int;
  mutable elements : element list;
  mutable pending_pastes : (string * string) list;
  mutable local_images : string list;
  mutable remote_images : string list;
  mutable selected_remote : int option;
  mutable bash_mode : bool;
  mutable literal_slash : bool;
  mutable literal_slash_at : int option;
  mutable vim_enabled : bool;
  mutable mode : vim_mode;
  mutable undo_stack : snapshot list;
  mutable redo_stack : snapshot list;
  mutable pending : snapshot option;
  mutable keep_step : bool;
  mutable typing_group : (int * int * int) option;
  mutable backspace_group : (int * int) option;
  mutable operator : string option;
  mutable count : int option;
  mutable count_ms : int;
  mutable pending_find : string option;
  mutable pending_replace : bool;
  mutable pending_g : bool;
  mutable search_query : (string * string) option;
  mutable search_pattern : (string * string) option;
  mutable register : string * bool * bool;
  mutable last_change : event list option;
  mutable recording : event list option;
  mutable replace_stack : (int * string * int) list;
  mutable vim_undo_explicit : bool;
  mutable vim_redo_explicit : bool;
  mutable history_search_explicit : bool;
  mutable kill_ring : string;
  mutable history : string list;
  mutable history_search : history_search option;
  mutable popup : popup;
  mutable dismissed : string option;
  mutable task_running : bool;
  mutable disable_paste_burst : bool;
  mutable burst_buffer : string option;
  mutable burst_last_ms : int;
  mutable burst_window_until : int;
  mutable held_char : string option;
  mutable held_ms : int;
  mutable recent_plain_ms : int option;
  mutable consecutive_plain : int;
  mutable last_plain_non_ascii : bool;
  mutable selection : (int * int) option;
  mutable side_conversation : bool;
  mutable parent_owned : bool;
  mutable undo_enabled : bool;
  mutable model_speeds : (string option * string list) list;
  mutable mcp_request_counter : int;
  mutable mcp_pending : (int * string option) option;
  mutable mcp_names : (string option * string list) option;
  mutable mcp_fetch_key : string option;
  mutable fetch_events : (int * string option) list;
  mutable error_events : string list;
  mutable implicit_paste_cancelled : bool;
  mutable implicit_paste_reserved : bool;
  mutable staged_images : string list;
  (* configurable bindings, as event lists *)
  mutable bind_vim_undo : event list;
  mutable bind_vim_redo : event list;
  mutable bind_word_forward : event list;
  mutable bind_line_start : event list;
  mutable bind_repeat : event list;
  mutable bind_submit : event list;
  mutable bind_queue : event list;
  mutable bind_history_search : event list;
  mutable bind_composer_undo : event list;
  mutable bind_composer_redo : event list;
}

(* Restricted-mode recovery is per-composer upstream;
   this module keeps it in two cells reset by [create]
   because the record shape is shared with hosts. *)
let restricted_recovery = ref false
let restricted_suppressed : string option ref = ref None

let create () =
  restricted_recovery := false;
  restricted_suppressed := None;
  {
    text = "";
    cursor = 0;
    elements = [];
    pending_pastes = [];
    local_images = [];
    remote_images = [];
    selected_remote = None;
    bash_mode = false;
    literal_slash = false;
    literal_slash_at = None;
    vim_enabled = false;
    mode = Normal;
    undo_stack = [];
    redo_stack = [];
    pending = None;
    keep_step = false;
    typing_group = None;
    backspace_group = None;
    operator = None;
    count = None;
    count_ms = 0;
    pending_find = None;
    pending_replace = false;
    pending_g = false;
    search_query = None;
    search_pattern = None;
    register = ("", false, false);
    last_change = None;
    recording = None;
    replace_stack = [];
    vim_undo_explicit = false;
    vim_redo_explicit = false;
    history_search_explicit = false;
    kill_ring = "";
    history = [];
    history_search = None;
    popup = No_popup;
    dismissed = None;
    task_running = false;
    disable_paste_burst = false;
    burst_buffer = None;
    burst_last_ms = 0;
    burst_window_until = 0;
    held_char = None;
    held_ms = 0;
    recent_plain_ms = None;
    consecutive_plain = 0;
    last_plain_non_ascii = false;
    selection = None;
    side_conversation = false;
    parent_owned = false;
    undo_enabled = true;
    model_speeds = [];
    mcp_request_counter = 0;
    mcp_pending = None;
    mcp_names = None;
    mcp_fetch_key = None;
    fetch_events = [];
    error_events = [];
    implicit_paste_cancelled = false;
    implicit_paste_reserved = false;
    staged_images = [];
    bind_vim_undo = [ char_ev "u" ];
    bind_vim_redo = [ ctrl_char "r" ];
    bind_word_forward = [ char_ev "w" ];
    bind_line_start = [ char_ev "0" ];
    bind_repeat = [ char_ev "." ];
    bind_submit = [ ev Enter ];
    bind_queue = [ ev Tab ];
    bind_history_search = [ ctrl_char "r" ];
    bind_composer_undo = [ ev F7 ];
    bind_composer_redo = [ { (ev F7) with shift = true } ];
  }

let snapshot t =
  {
    stext = t.text;
    scursor = t.cursor;
    selements =
      List.map
        (fun e -> (e.estart, e.eend, e.payload, e.kind))
        t.elements;
    spending = t.pending_pastes;
    slocal = t.local_images;
    sremote = t.remote_images;
    sselected_remote = t.selected_remote;
    sbash = t.bash_mode;
    sliteral = t.literal_slash;
    svim_normal = t.vim_enabled && t.mode = Normal;
  }

let restore t s =
  t.text <- s.stext;
  t.cursor <- s.scursor;
  t.elements <-
    List.map
      (fun (a, b, payload, kind) ->
        { estart = a; eend = b; payload; kind })
      s.selements;
  t.pending_pastes <- s.spending;
  t.local_images <- s.slocal;
  t.remote_images <- s.sremote;
  t.selected_remote <- s.sselected_remote;
  t.bash_mode <- s.sbash;
  t.literal_slash <- s.sliteral;
  t.selection <- None

let current_text t = t.text

let expand_pending t s =
  List.fold_left
    (fun acc (label, payload) ->
      (* replace first occurrence of label *)
      let n = String.length label and h = String.length acc in
      let rec find i =
        if i + n > h then None
        else if String.sub acc i n = label then Some i
        else find (i + 1)
      in
      match find 0 with
      | None -> acc
      | Some i ->
          String.sub acc 0 i ^ payload
          ^ String.sub acc (i + n) (h - i - n))
    s t.pending_pastes

let current_text_with_pending t = expand_pending t t.text
let is_empty t = t.text = ""
let popup_active t = t.popup <> No_popup
let history_search_active t = t.history_search <> None
let is_in_paste_burst t = t.burst_buffer <> None || t.held_char <> None

let vim_mode_label t =
  if not t.vim_enabled then None
  else
    Some
      (match t.mode with
       | Normal -> "Normal"
       | Insert -> "Insert"
       | Replace -> "Replace")

let slash_commands_enabled t =
  (not t.literal_slash) && starts_with t.text "/"

(* ---- text mutation with element tracking ---- *)

let element_at t pos =
  List.find_opt (fun e -> e.estart <= pos && pos < e.eend) t.elements

let sync_bash_literal t =
  if t.bash_mode && not (starts_with t.text "!") then
    t.bash_mode <- false;
  if t.literal_slash && not (starts_with t.text "/") then
    t.literal_slash <- false

(* Insert [s] at [pos]; elements at/after shift, an
   element strictly containing [pos] expands (typing
   inside a slash element).  Returns new cursor. *)
let insert_at t pos s =
  let len = String.length s in
  List.iter
    (fun e ->
      if pos <= e.estart then begin
        e.estart <- e.estart + len;
        e.eend <- e.eend + len
      end
      else if pos < e.eend then e.eend <- e.eend + len)
    t.elements;
  (match t.literal_slash_at with
   | Some at when pos <= at ->
       t.literal_slash_at <- Some (at + len)
   | _ -> ());
  t.text <-
    String.sub t.text 0 pos ^ s
    ^ String.sub t.text pos (String.length t.text - pos);
  pos + len

let cleanup_deleted_element t e =
  match e.kind with
  | Image_element path ->
      t.local_images <-
        List.filter (fun p -> p <> path) t.local_images
  | Large_paste_element label ->
      t.pending_pastes <-
        List.filter (fun (l, _) -> l <> label) t.pending_pastes
  | Atomic | Slash_element -> ()

(* Delete [a,b); elements fully inside are removed with
   their payloads, partial overlaps shrink, later
   elements shift. *)
let delete_range t a b =
  if b <= a then ()
  else begin
    let len = b - a in
    let kept = ref [] in
    List.iter
      (fun e ->
        if e.eend <= a then kept := e :: !kept
        else if e.estart >= b then begin
          e.estart <- e.estart - len;
          e.eend <- e.eend - len;
          kept := e :: !kept
        end
        else if e.estart >= a && e.eend <= b then
          cleanup_deleted_element t e
        else begin
          (* partial overlap: shrink to surviving part *)
          let ns = if e.estart < a then e.estart else a in
          let ne =
            if e.eend > b then e.eend - len else a
          in
          if ne > ns then begin
            e.estart <- ns;
            e.eend <- ne;
            kept := e :: !kept
          end
          else cleanup_deleted_element t e
        end)
      t.elements;
    t.elements <- List.rev !kept;
    t.text <-
      String.sub t.text 0 a
      ^ String.sub t.text b (String.length t.text - b);
    (match t.literal_slash_at with
     | Some at when at >= b ->
         let at = at - len in
         t.literal_slash_at <- Some at;
         if at = 0 then t.literal_slash <- true
     | Some at when at >= a -> t.literal_slash_at <- None
     | _ -> ());
    sync_bash_literal t
  end

let replace_range t a b s =
  if b - a = String.length s then begin
    (* same-length replacement preserves atomic element
       ranges covering the replaced text *)
    t.text <-
      String.sub t.text 0 a ^ s
      ^ String.sub t.text b (String.length t.text - b);
    sync_bash_literal t;
    a + String.length s
  end
  else begin
    delete_range t a b;
    insert_at t a s
  end

(* ---- undo transactions ---- *)

let snapshot_bytes s =
  String.length s.stext
  + List.fold_left
      (fun acc (_, payload) -> acc + String.length payload)
      0 s.spending

let trim_undo t =
  while
    List.length t.undo_stack > max_undo_steps
    || List.fold_left
         (fun acc s -> acc + snapshot_bytes s)
         0 (t.undo_stack @ t.redo_stack)
       > max_undo_bytes
  do
    match t.undo_stack with
    | _ :: rest -> t.undo_stack <- rest
    | [] -> (
        match t.redo_stack with
        | _ :: rest -> t.redo_stack <- rest
        | [] -> ())
  done

let begin_transaction t =
  if t.pending = None then begin
    let snap = snapshot t in
    if snapshot_bytes snap <= max_undo_bytes then
      t.pending <- Some snap
    else begin
      t.undo_stack <- [];
      t.redo_stack <- []
    end
  end

let finish_transaction t =
  if
    t.vim_enabled
    && (t.mode <> Normal || t.operator <> None
       || t.search_query <> None)
  then ()
  else
    match t.pending with
    | None -> ()
    | Some snap ->
        t.pending <- None;
        let cur = snapshot t in
        let unchanged =
          (not t.keep_step)
          && { snap with svim_normal = cur.svim_normal } = cur
        in
        t.keep_step <- false;
        if unchanged then ()
        else begin
          t.redo_stack <- [];
          t.undo_stack <- t.undo_stack @ [ snap ];
          trim_undo t
        end

let finish_typing_groups t =
  t.typing_group <- None;
  t.backspace_group <- None;
  finish_transaction t

(* A standalone direct edit: own undo step, clears redo,
   does not split an active Vim insert transaction. *)
let direct_edit t f =
  let joined = t.pending <> None in
  if not joined then begin_transaction t;
  let result = f () in
  if not joined then finish_transaction t;
  result

let step_undo t direction =
  finish_typing_groups t;
  let from, push =
    match direction with
    | `Undo -> (t.undo_stack, fun s -> t.redo_stack <- t.redo_stack @ [ s ])
    | `Redo -> (t.redo_stack, fun s -> t.undo_stack <- t.undo_stack @ [ s ])
  in
  match List.rev from with
  | [] -> false
  | snap :: rest_rev ->
      let rest = List.rev rest_rev in
      (match direction with
       | `Undo -> t.undo_stack <- rest
       | `Redo -> t.redo_stack <- rest);
      let cur = snapshot t in
      if snapshot_bytes cur <= max_undo_bytes then push cur
      else
        (match direction with
         | `Undo -> t.redo_stack <- []
         | `Redo -> t.undo_stack <- []);
      restore t snap;
      trim_undo t;
      true

(* ---- shell prefix / literal exposure ---- *)

(* Inserting a bang at the start through an editor
   action prepares the shell prefix and cancels a
   reserved implicit image paste.  Deleting text that
   merely exposes a bang never does this. *)
let prepare_shell_prefix t =
  if t.implicit_paste_reserved then begin
    t.implicit_paste_reserved <- false;
    t.implicit_paste_cancelled <- true
  end;
  t.bash_mode <- true

let reserve_image_paste t ~implicit:_ =
  t.implicit_paste_reserved <- true;
  t.implicit_paste_cancelled <- false

let note_inserted_text t pos s =
  if pos = 0 && starts_with s "!" then prepare_shell_prefix t;
  if pos = 0 && starts_with s "/" then t.literal_slash <- false

(* ---- draft setters used by hosts/tests ---- *)

let set_text_content t text =
  t.text <- text;
  t.cursor <- String.length text;
  t.elements <- [];
  t.pending_pastes <- [];
  t.bash_mode <- false;
  t.literal_slash <- false;
  t.selection <- None;
  t.popup <- No_popup

let set_text_clearing_elements t text =
  (* a replaced draft is a new MCP lookup scope *)
  t.mcp_fetch_key <- None;
  t.text <- text;
  t.elements <- [];
  t.pending_pastes <- [];
  t.bash_mode <- false;
  t.literal_slash <- false

let set_cursor t pos =
  t.cursor <- max 0 (min pos (String.length t.text))

let set_vim_enabled t enabled =
  let was = t.vim_enabled in
  t.vim_enabled <- enabled;
  if enabled && not was then t.mode <- Normal;
  if (not enabled) && was then begin
    t.mode <- Normal;
    t.operator <- None;
    t.search_query <- None
  end

let enable_vim_in_insert_mode t =
  t.vim_enabled <- true;
  t.mode <- Insert;
  begin_transaction t

let enter_vim_normal_mode t =
  t.vim_enabled <- true;
  t.mode <- Normal

let set_task_running t running = t.task_running <- running
let set_disable_paste_burst t d = t.disable_paste_burst <- d
let set_side_conversation_active t a = t.side_conversation <- a
let set_parent_owned_thread t = t.parent_owned <- true

let set_remote_image_urls t urls =
  t.remote_images <- urls;
  t.selected_remote <- None

let record_history t entry = t.history <- t.history @ [ entry ]

let clear_for_ctrl_c t =
  t.text <- "";
  t.cursor <- 0;
  t.elements <- [];
  t.pending_pastes <- [];
  t.bash_mode <- false;
  t.literal_slash <- false;
  t.popup <- No_popup;
  t.pending <- None;
  t.typing_group <- None;
  t.backspace_group <- None

(* ---- slash parsing and argument popup ---- *)

let is_sep_at s i =
  i < String.length s
  && (s.[i] = ' ' || s.[i] = '\t' || s.[i] = '\n' || s.[i] = '\r'
     || (i + 1 < String.length s && s.[i] = '\xc2' && s.[i + 1] = '\xa0'))

let sep_len_at s i =
  if i + 1 < String.length s && s.[i] = '\xc2' && s.[i + 1] = '\xa0'
  then 2
  else 1

(* (command, command_start, command_end, args_start,
   has_separator) when a line of the draft starts with
   a slash command at or before the cursor;
   args_start skips separators. *)
let parse_slash_draft t =
  if t.literal_slash then None
  else begin
    let n = String.length t.text in
    let line_starts =
      let rec go i acc =
        if i >= n then List.rev acc
        else if t.text.[i] = '\n' then go (i + 1) ((i + 1) :: acc)
        else go (i + 1) acc
      in
      go 0 [ 0 ]
    in
    let candidates =
      List.filter
        (fun start ->
          start < n && t.text.[start] = '/' && start <= t.cursor)
        line_starts
    in
    match List.rev candidates with
    | [] -> None
    | start :: _ ->
        let rec cmd_end i =
          if i >= n || is_sep_at t.text i then i
          else cmd_end (i + 1)
        in
        let ce = cmd_end (start + 1) in
        if ce = start + 1 then None
        else begin
          let rec args_start i =
            if i < n && is_sep_at t.text i then
              args_start (i + sep_len_at t.text i)
            else i
          in
          Some
            ( String.sub t.text (start + 1) (ce - start - 1),
              start,
              ce,
              args_start ce,
              ce < n )
        end
  end

let command_variant name =
  match Codex_slash.of_string name with
  | Some c -> Some c.Codex_slash.variant
  | None -> None

let command_available_unavailable name =
  match Codex_slash.of_string name with
  | Some c -> c.Codex_slash.available_when_thread_unavailable
  | None -> false

let command_available_side name =
  match Codex_slash.of_string name with
  | Some c -> c.Codex_slash.available_in_side_conversation
  | None -> false

let filter_candidates prefix candidates =
  let p = lower prefix in
  List.filter
    (fun c ->
      String.length c >= String.length p
      && lower (String.sub c 0 (String.length p)) = p)
    candidates

let shell_quote_if_needed s =
  if contains s " " || contains s "'" then
    "'" ^ String.concat "'\\''" (String.split_on_char '\'' s) ^ "'"
  else s

let popup_identity command (a, b) prefix text =
  Printf.sprintf "%s|%d|%d|%s|%s" command a b prefix text

let make_arg_popup t command range prefix candidates loading =
  {
    ap_command = command;
    ap_range = range;
    ap_prefix = prefix;
    ap_candidates = candidates;
    ap_selected = 0;
    ap_identity = popup_identity command range prefix t.text;
    ap_loading = loading;
  }

let named_command = function
  | "model" -> Some AW.Model
  | "permissions" -> Some AW.Permissions
  | "title" -> Some AW.Title
  | "statusline" -> Some AW.Statusline
  | "mcp" -> Some AW.Mcp
  | _ -> None

let issue_mcp_fetch t env =
  let key = match env with Some e -> "env:" ^ e | None -> "env:" in
  if t.mcp_fetch_key <> Some key then begin
    t.mcp_fetch_key <- Some key;
    t.mcp_request_counter <- t.mcp_request_counter + 1;
    let id = t.mcp_request_counter in
    t.mcp_pending <- Some (id, env);
    t.fetch_events <- t.fetch_events @ [ (id, env) ]
  end

let drain_fetch_events t =
  let events = t.fetch_events in
  t.fetch_events <- [];
  events

let invalidate_mcp_server_names t =
  t.mcp_pending <- None;
  t.mcp_names <- None;
  t.mcp_fetch_key <- None

let on_mcp_server_names t request_id names =
  match t.mcp_pending with
  | Some (id, env) when id = request_id ->
      t.mcp_pending <- None;
      t.mcp_names <- Some (env, Option.value names ~default:[])
  | _ -> ()

(* Compute the argument popup for the current draft, if
   any.  Pure except for issuing an MCP fetch. *)
let compute_arg_popup t =
  match parse_slash_draft t with
  | None -> None
  | Some (command, _cmd_start, cmd_end, args_start, has_sep) ->
      if t.side_conversation && not (command_available_side command)
      then None
      else if not has_sep then None
      else begin
        let named =
          match named_command command with
          | None -> None
          | Some cmd ->
              AW.named_target ~line:t.text
                ~cursor:t.cursor ~args_start ~command:cmd
                ~model_speeds:t.model_speeds
        in
        match named with
        | Some ((a, b), choices) ->
            let prefix =
              String.sub t.text a (max 0 (min t.cursor b - a))
            in
            let candidates = filter_candidates prefix choices in
            if candidates = [] then None
            else
              Some
                (make_arg_popup t command (a, b) prefix candidates
                   false)
        | None -> (
            match command with
            | "raw" ->
                (* first argument token on the command line *)
                let n = String.length t.text in
                let rec tok_end i =
                  if i >= n || is_sep_at t.text i then i
                  else tok_end (i + 1)
                in
                let e = tok_end args_start in
                if
                  t.cursor < args_start || t.cursor > e
                  || contains
                       (String.sub t.text cmd_end
                          (args_start - cmd_end))
                       "\n"
                then None
                else begin
                  let prefix =
                    String.sub t.text args_start (t.cursor - args_start)
                  in
                  let candidates =
                    filter_candidates prefix [ "on"; "off" ]
                  in
                  if candidates = [] then None
                  else
                    Some
                      (make_arg_popup t command (args_start, e)
                         prefix candidates false)
                end
            | "mcp" -> (
                (* subcommand token, then login server names *)
                let n = String.length t.text in
                let rec tok_end i =
                  if i >= n || is_sep_at t.text i then i
                  else tok_end (i + 1)
                in
                let e = tok_end args_start in
                let sub =
                  String.sub t.text args_start (e - args_start)
                in
                if t.cursor <= e then begin
                  let prefix =
                    String.sub t.text args_start
                      (max 0 (t.cursor - args_start))
                  in
                  let candidates =
                    filter_candidates prefix [ "login"; "verbose" ]
                  in
                  if candidates = [] then None
                  else
                    Some
                      (make_arg_popup t command (args_start, e)
                         prefix candidates false)
                end
                else if lower sub <> "login" then None
                else
                  match
                    AW.mcp_server_target ~text:t.text
                      ~start:args_start ~cursor:t.cursor
                      ~pending_pastes:t.pending_pastes
                      ~atomic_ranges:
                        (List.map
                           (fun el -> (el.estart, el.eend))
                           t.elements)
                  with
                  | None -> None
                  | Some target -> (
                      match target.AW.source with
                      | AW.Blocked _ ->
                          Some
                            (make_arg_popup t command target.AW.range
                               target.AW.prefix [] false)
                      | AW.Mcp_servers env ->
                          let names =
                            match t.mcp_names with
                            | Some (stored_env, names)
                              when stored_env = env ->
                                Some names
                            | _ -> None
                          in
                          issue_mcp_fetch t env;
                          let candidates =
                            match names with
                            | None -> []
                            | Some names ->
                                filter_candidates target.AW.prefix
                                  names
                          in
                          Some
                            (make_arg_popup t command target.AW.range
                               target.AW.prefix candidates
                               (names = None))))
            | _ -> None)
      end

let sync_popups t =
  if t.history_search <> None || t.search_query <> None then
    t.popup <- No_popup
  else if t.parent_owned && not !restricted_recovery then
    t.popup <- No_popup
  else
    match parse_slash_draft t with
    | None ->
        if
          starts_with t.text "/" && not t.literal_slash
          && t.cursor <= 1
        then
          t.popup <-
            Command_popup
              ( List.map
                  (fun c -> c.Codex_slash.command)
                  (Codex_slash.filter_prefix ""),
                0 )
        else t.popup <- No_popup
    | Some (_command, cmd_start, cmd_end, _args_start, has_sep) ->
        if t.cursor <= cmd_end && not has_sep then begin
          (* command popup over the command token *)
          let query = String.sub t.text (cmd_start + 1) (cmd_end - cmd_start - 1) in
          let candidates =
            List.map
              (fun c -> c.Codex_slash.command)
              (Codex_slash.filter_prefix query)
          in
          if candidates = [] then t.popup <- No_popup
          else
            let selected =
              match t.popup with
              | Command_popup (old, sel) when old = candidates -> sel
              | _ -> 0
            in
            t.popup <- Command_popup (candidates, selected)
        end
        else
          match compute_arg_popup t with
          | None -> t.popup <- No_popup
          | Some ap ->
              if
                t.dismissed = Some ap.ap_identity
                || !restricted_suppressed = Some ap.ap_identity
              then t.popup <- No_popup
              else begin
                let ap =
                  match t.popup with
                  | Argument_popup old
                    when old.ap_identity = ap.ap_identity ->
                      { ap with ap_selected = old.ap_selected }
                  | _ -> ap
                in
                t.popup <- Argument_popup ap
              end

let popup_lines t =
  match t.popup with
  | No_popup -> []
  | Command_popup (candidates, selected) ->
      List.mapi
        (fun i c -> (if i = selected then "› " else "  ") ^ c)
        candidates
  | Argument_popup ap ->
      if ap.ap_loading then [ "Loading MCP servers…" ]
      else
        List.mapi
          (fun i c -> (if i = ap.ap_selected then "› " else "  ") ^ c)
          ap.ap_candidates

let dismiss_popup t =
  (match t.popup with
   | Argument_popup ap -> t.dismissed <- Some ap.ap_identity
   | _ -> ());
  t.popup <- No_popup

(* Accept the selected argument candidate after
   revalidating that the draft still computes the same
   target.  Returns true when text changed. *)
let accept_argument t =
  match t.popup with
  | Argument_popup ap -> (
      match compute_arg_popup t with
      | Some fresh
        when fresh.ap_command = ap.ap_command
             && fresh.ap_range = ap.ap_range
             && fresh.ap_prefix = ap.ap_prefix -> (
          match List.nth_opt ap.ap_candidates ap.ap_selected with
          | None -> false
          | Some candidate ->
              let a, b = ap.ap_range in
              let inserted = shell_quote_if_needed candidate in
              let new_cursor =
                direct_edit t (fun () -> replace_range t a b inserted)
              in
              t.cursor <- new_cursor;
              t.popup <- No_popup;
              (* suppress immediate reopening on the
                 completed token until the text changes *)
              (match compute_arg_popup t with
               | Some next -> t.dismissed <- Some next.ap_identity
               | None -> ());
              true)
      | _ ->
          t.popup <- No_popup;
          false)
  | _ -> false

let accept_command_completion t =
  match t.popup with
  | Command_popup (candidates, selected) -> (
      match List.nth_opt candidates selected with
      | None -> false
      | Some name ->
          let replacement = "/" ^ name ^ " " in
          let cmd_start, cmd_end =
            match parse_slash_draft t with
            | Some (_, cs, ce, _, _) -> (cs, ce)
            | None -> (0, String.length t.text)
          in
          let new_cursor =
            direct_edit t (fun () ->
                replace_range t cmd_start cmd_end replacement)
          in
          t.cursor <- new_cursor;
          sync_popups t;
          true)
  | _ -> false

(* ---- submission ---- *)

let clear_draft_after_submit t =
  (* submission resets Vim to insert for the next draft *)
  if t.vim_enabled then t.mode <- Insert;
  t.text <- "";
  t.cursor <- 0;
  t.elements <- [];
  t.pending_pastes <- [];
  t.bash_mode <- false;
  t.literal_slash <- false;
  t.popup <- No_popup;
  t.selection <- None

let submit t ~queue =
  let expanded = expand_pending t t.text in
  let trimmed = trim expanded in
  if trimmed = "" && t.local_images = [] then No_result
  else if queue then begin
    (* queueing never dispatches a slash command *)
    let action =
      if
        t.literal_slash
        || (starts_with trimmed "!" && not t.bash_mode)
      then Literal
      else Plain
    in
    clear_draft_after_submit t;
    Queued (trimmed, action)
  end
  else if
    t.literal_slash
    || (starts_with trimmed "!" && not t.bash_mode)
  then begin
    clear_draft_after_submit t;
    Queued (trimmed, Literal)
  end
  else
    match parse_slash_draft t with
    | Some (command, _cs, _ce, args_start, _has_sep)
      when command_variant command <> None ->
        let variant = Option.get (command_variant command) in
        let args =
          if args_start >= String.length t.text then ""
          else
            trim
              (expand_pending t
                 (String.sub t.text args_start
                    (String.length t.text - args_start)))
        in
        clear_draft_after_submit t;
        if args = "" then Command variant
        else Command_with_args (variant, args)
    | _ ->
        let body =
          if t.bash_mode && starts_with trimmed "!" then
            trim (String.sub trimmed 1 (String.length trimmed - 1))
          else trimmed
        in
        clear_draft_after_submit t;
        if queue || t.task_running then Queued (body, Plain)
        else Submitted body

(* ---- image-path paste classification ---- *)

let staged_registry : string list ref = ref []

let read_file_bytes path =
  let ic = open_in_bin path in
  let len = in_channel_length ic in
  let buf = Bytes.create len in
  really_input ic buf 0 len;
  close_in ic;
  Bytes.to_string buf

let write_file_bytes path contents =
  let oc = open_out_bin path in
  output_string oc contents;
  close_out oc

let is_image_file path =
  try
    let st = Unix.stat path in
    if st.Unix.st_kind <> Unix.S_REG then false
    else begin
      let ic = open_in_bin path in
      let buf = Bytes.create 16 in
      let got = input ic buf 0 16 in
      close_in ic;
      let head = Bytes.sub_string buf 0 got in
      starts_with head "\x89PNG\r\n\x1a\n"
      || starts_with head "\xff\xd8\xff"
      || starts_with head "GIF8"
      || (String.length head >= 12
         && String.sub head 0 4 = "RIFF"
         && String.sub head 8 4 = "WEBP")
    end
  with _ -> false

let file_size path =
  try (Unix.stat path).Unix.st_size with _ -> -1

let is_regular_file path =
  try (Unix.stat path).Unix.st_kind = Unix.S_REG with _ -> false

(* One shell word, or the raw string when shell parsing
   fails (unquoted apostrophes in real filenames).
   Multiple shell words are never one path. *)
let single_path_candidate pasted =
  match Codex_slash_prompt_args.shlex_split pasted with
  | Some [ word ] -> Some word
  | Some _ -> None
  | None -> Some pasted

let next_image_number t =
  let used =
    List.filter_map
      (fun e ->
        let label =
          String.sub t.text e.estart (e.eend - e.estart)
        in
        if starts_with label "[Image #" then
          let rest =
            String.sub label 8 (String.length label - 8)
          in
          match String.index_opt rest ']' with
          | Some i -> int_of_string_opt (String.sub rest 0 i)
          | None -> None
        else None)
      t.elements
  in
  let rec go n = if List.mem n used then go (n + 1) else n in
  go 1

let attach_image_at_cursor t staged_path =
  let label =
    Printf.sprintf "[Image #%d] " (next_image_number t)
  in
  let start = t.cursor in
  let new_cursor = insert_at t start label in
  t.elements <-
    t.elements
    @ [
        {
          estart = start;
          eend = start + String.length label;
          payload = Some staged_path;
          kind = Image_element staged_path;
        };
      ];
  if not (List.mem staged_path t.local_images) then
    t.local_images <- t.local_images @ [ staged_path ];
  t.cursor <- new_cursor

let attach_image t path =
  direct_edit t (fun () -> attach_image_at_cursor t path)

let take_recent_submission_images t =
  let images = t.staged_images in
  t.staged_images <- [];
  images

let clear_pasted_image_scope _t =
  List.iter
    (fun path -> try Sys.remove path with _ -> ())
    !staged_registry;
  staged_registry := []

let stage_image_copy path =
  let staged =
    Filename.temp_file "codex-clipboard-" ".png"
  in
  write_file_bytes staged (read_file_bytes path);
  staged_registry := staged :: !staged_registry;
  staged

(* ---- explicit paste ---- *)

let insert_pasted_text t pasted =
  let pasted = CP.normalize_paste_newlines pasted in
  (match t.selection with
   | Some (a, b) ->
       delete_range t a b;
       t.cursor <- a;
       t.selection <- None
   | None -> ());
  if char_count pasted > large_paste_char_threshold then begin
    let label =
      CP.next_large_paste_placeholder
        ~pending_labels:(List.map fst t.pending_pastes)
        (char_count pasted)
    in
    let start = t.cursor in
    let new_cursor = insert_at t start label in
    t.elements <-
      t.elements
      @ [
          {
            estart = start;
            eend = start + String.length label;
            payload = Some pasted;
            kind = Large_paste_element label;
          };
        ];
    t.pending_pastes <- t.pending_pastes @ [ (label, pasted) ];
    t.cursor <- new_cursor
  end
  else if t.vim_enabled && t.mode = Replace && pasted <> "" then begin
    (* small paste overwrites in Replace mode *)
    let overwrite =
      (* overwrite one existing char per pasted char,
         not one byte per pasted byte *)
      let remaining =
        String.sub t.text t.cursor
          (String.length t.text - t.cursor)
      in
      let rec take chars pos =
        if chars <= 0 || pos >= String.length remaining then pos
        else take (chars - 1) (next_boundary remaining pos)
      in
      take (char_count pasted) 0
    in
    let overwritten =
      String.sub t.text t.cursor overwrite
    in
    List.iter
      (fun (i, ch) ->
        t.replace_stack <- t.replace_stack @ [ (t.cursor + i, ch, String.length ch) ])
      (chars_of overwritten);
    let new_cursor =
      replace_range t t.cursor (t.cursor + overwrite) pasted
    in
    t.cursor <- new_cursor
  end
  else begin
    let pos = t.cursor in
    let new_cursor = insert_at t pos pasted in
    note_inserted_text t pos pasted;
    t.cursor <- new_cursor
  end;
  sync_popups t

let handle_paste t pasted =
  t.count <- None;
  match t.search_query with
  | Some (dir, query) ->
      t.search_query <- Some (dir, query ^ pasted);
      true
  | None -> (
      match single_path_candidate pasted with
      | Some path
        when is_regular_file path
             && file_size path
                > Codex_clipboard_paste_image.max_pasted_image_bytes
             && is_image_file path ->
          t.error_events <-
            t.error_events
            @ [
                "■ Failed to paste image: image exceeds the 1 \
                 GiB input limit";
              ];
          false
      | Some path when is_image_file path ->
          let staged = stage_image_copy path in
          t.staged_images <- t.staged_images @ [ staged ];
          direct_edit t (fun () -> attach_image_at_cursor t staged);
          sync_popups t;
          true
      | _ ->
          direct_edit t (fun () -> insert_pasted_text t pasted);
          true)

let drain_error_events t =
  let events = t.error_events in
  t.error_events <- [];
  events

let insert_str t s =
  direct_edit t (fun () ->
      let pos = t.cursor in
      t.cursor <- insert_at t pos s;
      note_inserted_text t pos s);
  sync_popups t

let insert_selected_file_path t (a, b) path =
  direct_edit t (fun () ->
      let inserted =
        if b < String.length t.text && t.text.[b] = ' ' then
          path ^ " "
        else path ^ "  "
      in
      let _ = replace_range t a b inserted in
      t.elements <-
        t.elements
        @ [
            {
              estart = a;
              eend = a + String.length path;
              payload = Some path;
              kind = Atomic;
            };
          ];
      t.replace_stack <- [];
      t.cursor <- a + String.length path + 1);
  sync_popups t

let apply_external_edit t text =
  direct_edit t (fun () ->
      t.text <- text;
      t.cursor <- String.length text;
      t.elements <- [];
      t.pending_pastes <- [];
      t.replace_stack <- []);
  sync_popups t

(* Recovered answers append as one edit, cancel any Vim
   search/operator, preserve mode and repeat, and
   escape an exposed shell/slash prefix. *)
let append_recovered_drafts t answer =
  let saved_repeat = t.last_change in
  t.search_query <- None;
  t.operator <- None;
  t.count <- None;
  (* join an active insert/replace session; a pending
     normal-mode operator transaction is finished by
     the append itself *)
  let joined = t.pending <> None && t.mode <> Normal in
  if t.pending = None then begin_transaction t;
  if
    t.bash_mode || starts_with t.text "!"
    || (starts_with t.text "/" && not t.literal_slash)
  then begin
    let escape =
      if t.bash_mode && not (starts_with t.text "!") then "\\!"
      else "\\"
    in
    let _ = insert_at t 0 escape in
    t.bash_mode <- false;
    t.literal_slash <- true
  end;
  let separator = if t.text = "" then "" else "\n\n" in
  t.cursor <- insert_at t (String.length t.text) separator;
  if char_count answer > large_paste_char_threshold then begin
    let label =
      CP.next_large_paste_placeholder
        ~pending_labels:(List.map fst t.pending_pastes)
        (char_count answer)
    in
    let start = String.length t.text in
    t.cursor <- insert_at t start label;
    t.elements <-
      t.elements
      @ [
          {
            estart = start;
            eend = start + String.length label;
            payload = Some answer;
            kind = Large_paste_element label;
          };
        ];
    t.pending_pastes <- t.pending_pastes @ [ (label, answer) ]
  end
  else
    t.cursor <- insert_at t (String.length t.text) answer;
  if not joined then finish_transaction t;
  t.last_change <- saved_repeat;
  sync_popups t

(* ---- history search ---- *)

let history_match t query =
  List.fold_left
    (fun acc entry ->
      if query = "" || contains entry query then Some entry
      else acc)
    None t.history

let begin_history_search t =
  if t.history_search = None then begin
    let saved = snapshot t in
    t.history_search <-
      Some
        {
          hs_query = "";
          hs_saved = saved;
          hs_saved_mode = t.mode;
          hs_saved_pending = t.pending;
          hs_saved_repeat = t.last_change;
          hs_saved_search = t.search_pattern;
          hs_saved_replace_stack = t.replace_stack;
          hs_stored = ref saved;
          hs_stored_dirty = ref false;
        };
    t.popup <- No_popup
  end

let history_search_set_query t query =
  match t.history_search with
  | None -> ()
  | Some hs ->
      let hs = { hs with hs_query = query } in
      t.history_search <- Some hs;
      (match history_match t query with
       | Some entry ->
           t.text <- entry;
           t.cursor <- String.length entry;
           t.elements <- [];
           t.pending_pastes <- [];
           t.bash_mode <- false;
           t.literal_slash <- false
       | None -> restore t hs.hs_saved)

let cancel_history_search t =
  match t.history_search with
  | None -> ()
  | Some hs ->
      t.history_search <- None;
      if !(hs.hs_stored_dirty) then begin
        restore t !(hs.hs_stored);
        t.pending <- None;
        t.operator <- None
      end
      else begin
        restore t hs.hs_saved;
        t.pending <- hs.hs_saved_pending
      end;
      t.mode <- hs.hs_saved_mode;
      t.last_change <- hs.hs_saved_repeat;
      t.search_pattern <- hs.hs_saved_search;
      t.replace_stack <- hs.hs_saved_replace_stack;
      sync_popups t

let accept_history_search t =
  match t.history_search with
  | None -> ()
  | Some _ ->
      t.history_search <- None;
      t.undo_stack <- [];
      t.redo_stack <- [];
      t.pending <- None;
      t.last_change <- None;
      t.typing_group <- None;
      t.backspace_group <- None;
      sync_popups t

let edit_stored_draft t f =
  match t.history_search with
  | None -> f t
  | Some hs ->
      let preview = snapshot t in
      restore t !(hs.hs_stored);
      f t;
      hs.hs_stored := snapshot t;
      hs.hs_stored_dirty := true;
      restore t preview

(* ---- paste burst ---- *)

let begin_with_retro_grabbed t grabbed now_ms =
  t.burst_buffer <- Some grabbed;
  t.burst_last_ms <- now_ms;
  t.burst_window_until <- now_ms + 120

let on_plain_char_no_hold t now_ms =
  t.recent_plain_ms <- Some now_ms;
  t.burst_window_until <- now_ms + 120

let flush_burst_buffer t =
  match t.burst_buffer with
  | None -> false
  | Some buffered ->
      t.burst_buffer <- None;
      (* detected paste is separate from preceding typing *)
      finish_typing_groups t;
      let _ = handle_paste t buffered in
      true

let flush_held_char t =
  match t.held_char with
  | None -> false
  | Some ch ->
      t.held_char <- None;
      let pos = t.cursor in
      t.cursor <- insert_at t pos ch;
      note_inserted_text t pos ch;
      (match t.typing_group with
       | Some (start, last, _) ->
           t.typing_group <- Some (start, last, t.cursor)
       | None -> ());
      sync_popups t;
      true

let flush_paste_burst_if_due t now_ms =
  match t.burst_buffer with
  | Some _ when now_ms - t.burst_last_ms > 8 ->
      let window = t.burst_window_until in
      let flushed = flush_burst_buffer t in
      (* an image-path flush closes the enter window;
         a text flush preserves it *)
      if t.error_events = [] then
        t.burst_window_until <- window
      else t.burst_window_until <- 0;
      flushed
  | Some _ -> false
  | None -> (
      match t.held_char with
      | Some _ when now_ms - t.held_ms > 8 -> flush_held_char t
      | _ -> false)

let handle_paste_burst_flush t now_ms =
  flush_paste_burst_if_due t now_ms

let flush_before_modified_input t =
  match (t.burst_buffer, t.held_char) with
  | None, None -> None
  | buffer, held ->
      t.burst_buffer <- None;
      t.held_char <- None;
      Some
        (Option.value buffer ~default:""
        ^ Option.value held ~default:"")

let burst_capture_control t now_ms ch =
  match t.burst_buffer with
  | Some buffer ->
      t.burst_buffer <- Some (buffer ^ ch);
      t.burst_last_ms <- now_ms;
      t.burst_window_until <- now_ms + 120;
      true
  | None -> (
      match t.held_char with
      | Some held ->
          t.held_char <- None;
          t.burst_buffer <- Some (held ^ ch);
          t.burst_last_ms <- now_ms;
          t.burst_window_until <- now_ms + 120;
          true
      | None ->
          if now_ms <= t.burst_window_until then begin
            t.burst_buffer <- Some ch;
            t.burst_last_ms <- now_ms;
            t.burst_window_until <- now_ms + 120;
            true
          end
          else false)

let handle_paste_tab t now_ms =
  if t.disable_paste_burst then false
  else
    match t.burst_buffer with
    | Some _ when now_ms - t.burst_last_ms <= 120 ->
        burst_capture_control t now_ms "\t"
    | Some _ -> false
    | None -> (
        match t.held_char with
        | Some _ when now_ms - t.held_ms <= 120 ->
            burst_capture_control t now_ms "\t"
        | Some _ -> false
        | None -> (
            match t.recent_plain_ms with
            | Some prev when now_ms - prev <= 8 ->
                burst_capture_control t now_ms "\t"
            | _ -> false))

let handle_paste_enter t now_ms =
  if t.disable_paste_burst then false
  else burst_capture_control t now_ms "\n"

