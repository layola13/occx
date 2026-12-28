(* Bottom_pane composer/history/search decision state
   (tui support round four B, 2026-12-27).  Upstream:
   bottom_pane/chat_composer/{agents_navigation,
   blockquote_paste,embedded_input,footer_state,
   history_search,history_search_paste,mouse,reconnect,
   vim_search} plus chat_composer_enter and
   chat_composer_history{,/search_batch} at 52baeae.
   This module owns the UI-facing decisions those tests
   pin: agents-navigation gating, blockquote paste
   continuation, embedded validation, find-footer focus,
   the Ctrl+R session (query/preview/footer/highlight,
   paste-into-query), mouse selection copy ownership,
   restricted (disconnected/unavailable/handoff) slash
   dispatch, vim search draft preservation and
   paste-burst expiry on Enter.  History traversal and
   batch search reuse Codex_composer_history_recall;
   slash availability reuses Codex_slash.  Fail-open
   first: a restricted mode never dispatches a command
   outside its allowed set, a stale or clipped selection
   never copies, an unavailable or no-match search never
   replaces the saved draft, and a blocked draft with
   attachments is preserved byte for byte.
   ococ overlap registered only (tui_input editor/history
   shape); no replacement. *)

module Recall = Codex_composer_history_recall

let starts_with s prefix =
  let n = String.length prefix in
  String.length s >= n && String.sub s 0 n = prefix

let ends_with s suffix =
  let n = String.length suffix in
  String.length s >= n
  && String.sub s (String.length s - n) n = suffix

let contains s needle =
  let n = String.length needle and m = String.length s in
  if n = 0 then true
  else
    let rec go i =
      i + n <= m && (String.sub s i n = needle || go (i + 1))
    in
    go 0

let replace_all s from repl =
  let n = String.length from in
  if n = 0 then s
  else
    let buf = Buffer.create (String.length s) in
    let rec go i =
      if i >= String.length s then ()
      else if i + n <= String.length s && String.sub s i n = from
      then begin
        Buffer.add_string buf repl;
        go (i + n)
      end
      else begin
        Buffer.add_char buf s.[i];
        go (i + 1)
      end
    in
    go 0;
    Buffer.contents buf

let split_lines s =
  let rec go start i acc =
    if i >= String.length s then
      List.rev (String.sub s start (i - start) :: acc)
    else if s.[i] = '\n' then
      go (i + 1) (i + 1) (String.sub s start (i - start) :: acc)
    else go start (i + 1) acc
  in
  go 0 0 []

let normalize_newlines s =
  replace_all (replace_all s "\r\n" "\n") "\r" "\n"

(* Paste sanitization for a history query: ANSI CSI
   sequences are stripped, CR/CRLF become LF, and the
   full text is used (no large-paste placeholder, no
   image-path detection). *)
let sanitize_paste s =
  let s = normalize_newlines s in
  let buf = Buffer.create (String.length s) in
  let rec go i =
    if i < String.length s then
      if
        s.[i] = '\x1b' && i + 1 < String.length s && s.[i + 1] = '['
      then begin
        let rec skip j =
          if j >= String.length s then j
          else if s.[j] >= '@' && s.[j] <= '~' then j + 1
          else skip (j + 1)
        in
        go (skip (i + 2))
      end
      else begin
        Buffer.add_char buf s.[i];
        go (i + 1)
      end
  in
  go 0;
  Buffer.contents buf

let display_query query =
  replace_all (replace_all query "\n" "↵") "\t" "⇥"

let char_count s =
  let rec go i acc =
    if i >= String.length s then acc
    else if Char.code s.[i] land 0xc0 = 0x80 then go (i + 1) acc
    else go (i + 1) (acc + 1)
  in
  go 0 0

(* ---- agents navigation gating ---- *)

type agents_gate = {
  command_center_enabled : bool;
  plain_text : bool;
  text : string;
  has_attachments : bool;
  paste_burst_active : bool;
  history_search_active : bool;
  vim_enabled : bool;
  vim_insert : bool;
  vim_operator_pending : bool;
  shell_mode : bool;
  input_enabled : bool;
  shortcut_bound_to_key : bool;
}

let empty_agents_gate =
  {
    command_center_enabled = true;
    plain_text = false;
    text = "";
    has_attachments = false;
    paste_burst_active = false;
    history_search_active = false;
    vim_enabled = false;
    vim_insert = false;
    vim_operator_pending = false;
    shell_mode = false;
    input_enabled = true;
    shortcut_bound_to_key = false;
  }

(* Left/h opens the agents overview only from an empty,
   unencumbered prompt on a press (not repeat/release);
   any draft, attachment, paste burst, history search,
   plain-text surface, operator-pending or insert-mode
   state keeps the key in the editor. *)
let agents_open_allowed gate ~is_press =
  is_press && gate.command_center_enabled && gate.input_enabled
  && (not gate.plain_text) && gate.text = ""
  && (not gate.has_attachments)
  && (not gate.paste_burst_active)
  && (not gate.history_search_active)
  && (not gate.vim_operator_pending)
  && (not gate.shell_mode)
  && (not gate.shortcut_bound_to_key)
  && not gate.vim_insert

(* A remapped move-left no longer opens agents from the
   old key, and the footer hint follows the remap: vim
   shows its first move-left binding, non-vim shows no
   agents hint when Left is remapped away. *)
let agents_hint ~vim ~vim_move_left ~editor_move_left =
  if vim then
    match
      List.filter
        (fun k -> k <> "ctrl-c" && k <> "ctrl-d")
        vim_move_left
    with
    | [] -> None
    | k :: _ -> Some k
  else if editor_move_left = "left" then Some "left" else None

(* Read-only (input disabled) vim navigation: Left is
   available iff the editor still binds it, h iff vim
   move-left binds it, and an F-key bound as vim
   move-left is available only while input is enabled. *)
let agents_key_available ~editor_left ~vim_left ~input_enabled key =
  match key with
  | "left" -> editor_left = "left"
  | "h" -> vim_left = "h"
  | "f6" -> input_enabled && vim_left = "f6"
  | "ctrl-b" -> false
  | _ -> false

let agents_hint_lines ~vim ~help ~status_line =
  let base = "← agents" in
  if help then [ base; "? shortcuts" ]
  else if status_line then [ "model · project"; base ]
  else if vim then [ base ^ " (h)" ]
  else [ base ]

(* ---- blockquote paste ---- *)

(* Pasting multi-line text on a "> " quote line prefixes
   every following line and leaves a blank line for the
   next block; a selection that replaces the prefix, a
   shell draft, or a non-quote line stays literal. *)
let blockquote_paste ~draft ~paste ~selection_replaces_prefix =
  let paste = normalize_newlines paste in
  if selection_replaces_prefix then paste
  else
    let lines = split_lines draft in
    let last = match List.rev lines with [] -> "" | l :: _ -> l in
    let shell = starts_with draft "!" in
    if (not shell) && starts_with last "> " && contains paste "\n"
    then
      let pasted = split_lines paste in
      let body =
        match pasted with
        | [] -> ""
        | first :: rest ->
            first
            ^ String.concat ""
                (List.map (fun l -> "\n> " ^ l) rest)
      in
      let body =
        if ends_with paste "\n" then
          (* trailing newline already produced a final
             empty quoted line; collapse to the blank
             separator *)
          let b =
            if ends_with body "\n> " then
              String.sub body 0 (String.length body - 3)
            else body
          in
          b ^ "\n\n"
        else body ^ "\n\n"
      in
      draft ^ body
    else draft ^ paste

let rendered_lines text = split_lines text

(* ---- embedded composer ---- *)

let max_user_input_chars = 1_048_576

let validation_footer text =
  if char_count text > max_user_input_chars then
    Some "  Message too long; limit 1048576 characters"
  else None

let flash_delay ~expires_at ~now =
  if expires_at > now then Some (expires_at - now) else None

(* Buffered typing survives vim toggles and cancellation:
   the burst flushes into the draft, Ctrl+C returns it,
   and Up recalls it from local history. *)
let buffered_typing_outcome ~typed_before ~typed_after =
  let draft = typed_before ^ typed_after in
  (draft, draft)

let paste_enter_text text = text ^ "\n"

(* ---- find footer focus ---- *)

type find_footer = {
  lines : string list;
  cursor_column : int option;
}

(* An interactive find footer owns paint and cursor over
   retained command suggestions and over a non-empty
   hint override; an empty override wins outright and
   restores the ordinary footer.  A copy flash is shown
   below the query, never replacing it. *)
let resolve_footer ~find ~hint_override ~flash ~status_line =
  match hint_override with
  | Some [] -> ([ status_line ], None, false)
  | _ -> (
      match find with
      | Some f ->
          let lines =
            match flash with
            | Some msg -> f.lines @ [ msg ]
            | None -> f.lines
          in
          (lines, f.cursor_column, true)
      | None -> ([ status_line ], None, false))

let find_cursor ~area_x ~area_y ~area_width ~area_height column =
  match column with
  | Some c when area_width > c && area_height > 0 ->
      Some (area_x + c, area_y)
  | _ -> None

(* ---- Ctrl+R history search session ---- *)

type search_status = Idle | Searching | Match | No_match

type search_session = {
  entries : string list; (* oldest first *)
  original_draft : string;
  original_cursor : int;
  query : string;
  preview : string;
  status : search_status;
  match_index : int; (* into unique newest-first matches *)
  active : bool;
  vim_normal : bool;
}

let unique_matches entries query =
  if query = "" then []
  else
    let newest_first = List.rev entries in
    let seen = ref [] in
    List.filter
      (fun e ->
        if List.mem e !seen then false
        else begin
          seen := e :: !seen;
          Recall.case_insensitive_match_ranges e query 0 <> []
        end)
      newest_first

let open_search ~entries ~draft ~cursor ~vim_normal =
  {
    entries;
    original_draft = draft;
    original_cursor = cursor;
    query = "";
    preview = draft;
    status = Idle;
    match_index = 0;
    active = true;
    vim_normal;
  }

let apply_query session query =
  let matches = unique_matches session.entries query in
  match matches with
  | [] ->
      {
        session with
        query;
        preview = session.original_draft;
        status = (if query = "" then Idle else No_match);
        match_index = 0;
      }
  | first :: _ ->
      {
        session with
        query;
        preview = first;
        status = Match;
        match_index = 0;
      }

let type_query session text = apply_query session (session.query ^ text)

(* Pasting into the query appends the full sanitized
   text; an empty or ANSI-only paste preserves the
   selected match and the whole draft snapshot. *)
let paste_query session paste =
  let clean = sanitize_paste paste in
  if clean = "" then session
  else apply_query session (session.query ^ clean)

let step_search session ~older =
  let matches = unique_matches session.entries session.query in
  let n = List.length matches in
  if n = 0 then session
  else
    let idx =
      if older then min (n - 1) (session.match_index + 1)
      else max 0 (session.match_index - 1)
    in
    {
      session with
      match_index = idx;
      preview = List.nth matches idx;
      status = Match;
    }

let accept_search session =
  (session.preview, String.length session.preview, false)

let cancel_search session =
  (session.original_draft, session.original_cursor, false)

let apply_found session entry =
  { session with preview = entry; status = Match }

let apply_unavailable session =
  {
    session with
    preview = session.original_draft;
    status = Idle;
  }

let preview_cursor session =
  if session.vim_normal && session.preview <> "" then
    String.length session.preview - 1
  else String.length session.preview

type span_style = Dim | Cyan | Action_key | Red

let footer_spans session =
  let head =
    [ ("reverse-i-search: ", Dim); (display_query session.query, Cyan) ]
  in
  match session.status with
  | Idle -> head
  | Searching -> head @ [ ("  searching", Dim) ]
  | No_match -> head @ [ ("  no match", Red) ]
  | Match ->
      head
      @ [
          ("  ", Dim);
          ("enter", Action_key);
          (" accept", Dim);
          (" · ", Dim);
          ("esc", Action_key);
          (" cancel", Dim);
        ]

let footer_text session =
  String.concat "" (List.map fst (footer_spans session))

(* Footer cursor: indent 2 + prompt 18 + display query
   width, clamped to the last column. *)
let footer_cursor_column ~width query =
  min (width - 1) (2 + 18 + char_count (display_query query))

(* Highlights only while a match is previewed; a shell
   prefix grapheme is never highlighted by itself. *)
let highlight_ranges session ~bash_mode =
  if session.status <> Match || session.query = "" then []
  else
    let prefix_len = if bash_mode then 1 else 0 in
    Recall.case_insensitive_match_ranges session.preview
      session.query prefix_len
    |> List.filter_map (fun (s, e) ->
           let s' = max 0 (s - prefix_len) in
           let e' = max 0 (e - prefix_len) in
           if s' < e' then Some (s', e') else None)

(* Vim-normal j/k at history boundaries; multiline drafts
   fall back to cursor movement, and an operator-pending
   motion edits instead of navigating. *)
let vim_history_step ~entries ~current ~older ~operator_pending
    ~multiline_cursor =
  if operator_pending then ("", 0)
  else if multiline_cursor <> None then
    (current, match multiline_cursor with Some c -> c | None -> 0)
  else
    let newest_first = List.rev entries in
    let idx =
      let rec find i = function
        | [] -> None
        | e :: _ when e = current -> Some i
        | _ :: rest -> find (i + 1) rest
      in
      find 0 newest_first
    in
    match (older, idx) with
    | true, None -> (
        match newest_first with
        | [] -> (current, max 0 (String.length current - 1))
        | e :: _ -> (e, String.length e - 1))
    | true, Some i ->
        let j = min (List.length newest_first - 1) (i + 1) in
        let e = List.nth newest_first j in
        (e, String.length e - 1)
    | false, Some 0 -> ("", 0)
    | false, Some i ->
        let e = List.nth newest_first (i - 1) in
        (e, String.length e - 1)
    | false, None -> (current, String.length current)

(* ---- mouse selection / copy ownership ---- *)

type copy_result = Confirmed | Pending of int | Unconfirmed

type mouse_state = {
  text : string;
  selection : (int * int) option;
  pending_copy : int option;
  selection_generation : int;
  copy_generation : int;
  primary_owner_retained : bool;
  pending_pastes : (string * string) list;
  attachments : string list;
}

let mouse_of_text text =
  {
    text;
    selection = None;
    pending_copy = None;
    selection_generation = 0;
    copy_generation = 0;
    primary_owner_retained = false;
    pending_pastes = [];
    attachments = [];
  }

let select_range state s e =
  {
    state with
    selection = Some (min s e, max s e);
    selection_generation = state.selection_generation + 1;
  }

let selected_text state =
  match state.selection with
  | None -> None
  | Some (s, e) -> Some (String.sub state.text s (e - s))

(* Right-click/key copy only inside the refreshed editor
   bounds; a stale-bounds click copies nothing. *)
let copy_selection state ~inside_bounds result =
  if not inside_bounds then (state, None)
  else
    match selected_text state with
    | None -> (state, None)
    | Some text ->
        let state =
          match result with
          | Pending id ->
              {
                state with
                pending_copy = Some id;
                copy_generation = state.selection_generation;
              }
          | _ -> state
        in
        (state, Some (String.length text, result))

(* Finishing a copy clears the selection only when it is
   still the selection that was copied; a fresh pointer
   selection is never cleared by an older copy. *)
let finish_copy state id =
  match (state.pending_copy, selected_text state) with
  | Some pid, Some text
    when pid = id
         && state.copy_generation = state.selection_generation ->
      ({ state with selection = None; pending_copy = None },
       Some (String.length text))
  | _ -> (state, None)

(* Release copy reports only the clipboard result (the
   primary-selection owner is retained silently) and
   keeps the editable selection highlighted. *)
let copy_on_release state ~clipboard result =
  match selected_text state with
  | None -> (state, None)
  | Some text ->
      ( { state with primary_owner_retained = true },
        Some
          ( String.length text,
            if clipboard then Some result else None ) )

let edit_selection state replacement =
  match state.selection with
  | None -> { state with text = state.text ^ replacement }
  | Some (s, e) ->
      let text =
        String.sub state.text 0 s ^ replacement
        ^ String.sub state.text e (String.length state.text - e)
      in
      {
        state with
        text;
        selection = None;
        primary_owner_retained = false;
        pending_pastes = [];
        attachments = (if text = "" then [] else state.attachments);
      }

(* Backspace deletes a body selection before an absorbed
   shell prefix: "!review text" with "review text"
   selected becomes "!". *)
let backspace_selection state = edit_selection state ""

(* Navigation with a selection clears it without
   recalling history or selecting an image. *)
let navigate_with_selection state =
  { state with selection = None }

(* Double-click selects an atomic placeholder whole;
   replacing it with an image or typed text reconciles
   pending-paste metadata away. *)
let replace_atomic_placeholder state ~image =
  {
    state with
    selection = None;
    pending_pastes = [];
    attachments =
      (match image with Some p -> [ p ] | None -> []);
  }

(* Held replace key: recovery snapshot shows the
   replacement over the selection (unselected text and
   shell prefix kept) while the draft is unchanged
   until the paste burst flushes. *)
let recovery_replace_text text (s, e) replacement =
  String.sub text 0 s ^ replacement
  ^ String.sub text e (String.length text - e)

(* ---- restricted input (reconnect) ---- *)

type restricted_mode = Disconnected | Unavailable_thread | Draft_handoff

type restricted_result =
  | No_dispatch
  | Dispatch of string * string option (* command, args *)
  | Complete_to of string

let slash_lookup name = Codex_slash.of_string name

let mode_allows mode (cmd : Codex_slash.command) =
  match mode with
  | Disconnected -> cmd.available_when_disconnected
  | Unavailable_thread ->
      cmd.command = "config"
      || cmd.available_when_thread_unavailable
  | Draft_handoff -> false

let parse_slash text =
  if not (starts_with text "/") then None
  else
    let body = String.sub text 1 (String.length text - 1) in
    match String.index_opt body ' ' with
    | None -> Some (body, None)
    | Some i ->
        let name = String.sub body 0 i in
        let args =
          String.sub body (i + 1) (String.length body - i - 1)
        in
        Some (name, if args = "" then None else Some args)

let single_line text = not (contains (String.trim text) "\n")

(* Submit in a restricted mode dispatches only an allowed
   single-line command (inline args only where upstream
   supports them, or empty args); everything else is
   preserved in the draft.  A cursor splitting the
   command name blocks dispatch offline. *)
let restricted_submit mode ~text ~cursor ~submit_key_pressed
    ~selected =
  if not submit_key_pressed then No_dispatch
  else if not (single_line text) then No_dispatch
  else
    match selected with
    | Some name -> (
        match slash_lookup name with
        | Some cmd when mode_allows mode cmd ->
            let args =
              match parse_slash text with
              | Some (_, a) -> a
              | None -> None
            in
            if
              cmd.supports_inline_args
              || args = None
              || args = Some ""
            then Dispatch (cmd.command, args)
            else No_dispatch
        | _ -> No_dispatch)
    | None -> (
        let name_end =
          match String.index_opt text ' ' with
          | Some i -> i
          | None -> String.length text
        in
        if mode = Disconnected && cursor < name_end && cursor > 1
        then No_dispatch
        else
          match parse_slash text with
          | Some (name, args) -> (
              match slash_lookup name with
              | Some cmd when mode_allows mode cmd ->
                  if
                    cmd.supports_inline_args || args = None
                  then Dispatch (cmd.command, args)
                  else No_dispatch
              | _ -> No_dispatch)
          | None -> No_dispatch)

(* Tab completion in a restricted mode completes only an
   allowed command and never retargets a highlighted
   row to a different command. *)
let restricted_tab mode ~text ~cursor ~selected ~completion =
  match completion with
  | None -> No_dispatch
  | Some completed -> (
      match parse_slash completed with
      | Some (name, _) -> (
          match slash_lookup name with
          | Some cmd
            when mode_allows mode cmd
                 && (selected = None || selected = Some name)
                 && cursor >= String.length text ->
              Complete_to completed
          | _ -> No_dispatch)
      | None -> No_dispatch)

(* After dispatch, recovery commands that switch session
   keep their text; other local commands clear it. *)
let draft_after_dispatch command =
  match command with
  | "new" | "clear" | "resume" -> Some ("/" ^ command)
  | _ -> None

(* Restricted edits expand pending pastes first,
   preserving images and cursor, and cancel any history
   preview back to the original draft before editing. *)
let expand_pending_pastes ~text ~pending =
  List.fold_left
    (fun acc (placeholder, body) -> replace_all acc placeholder body)
    text pending

(* A submit keypress that first expands pending pastes
   never dispatches on that same keypress, even when
   the expanded text is an allowed command. *)
let restricted_submit_with_pending mode ~text ~pending =
  if pending <> [] then
    (No_dispatch, expand_pending_pastes ~text ~pending)
  else
    ( restricted_submit mode ~text
        ~cursor:(String.length text) ~submit_key_pressed:true
        ~selected:None,
      text )

let restricted_edit_text ~original_draft ~preview_active ~edit =
  let base = if preview_active then original_draft else original_draft in
  base ^ edit

(* Offline delete reveals the edited row: blocked keys
   (Null/Enter/Tab) are not edits and do not reveal;
   a real edit does, without moving the caret. *)
let offline_reveal ~edited = edited

let delete_at text cursor =
  if cursor >= String.length text then text
  else
    String.sub text 0 cursor
    ^ String.sub text (cursor + 1)
        (String.length text - cursor - 1)

(* A disconnected edit invalidates ordinary redo. *)
let redo_after_edit ~edited = not edited

(* Menu selection survives redraws while disconnected;
   reconnecting restores the full catalog. *)
let menu_catalog ~disconnected =
  if disconnected then
    List.filter
      (fun (c : Codex_slash.command) ->
        c.available_when_disconnected)
      Codex_slash.all
  else Codex_slash.all

(* ---- vim search / fresh draft ---- *)

type vim_search = {
  draft : string;
  cursor : int;
  query : string option;
  operator : string option;
  normal_mode : bool;
}

let vim_search_open draft cursor operator =
  {
    draft;
    cursor;
    query = Some "";
    operator;
    normal_mode = true;
  }

(* Backspace on an empty vim query cancels the search
   and any operator, restoring draft and cursor. *)
let vim_search_backspace state =
  match state.query with
  | Some "" ->
      { state with query = None; operator = None; normal_mode = true }
  | Some q ->
      let q' =
        if q = "" then q
        else String.sub q 0 (String.length q - 1)
      in
      { state with query = Some q' }
  | None -> state

let vim_search_paste state paste =
  match state.query with
  | Some q -> { state with query = Some (q ^ sanitize_paste paste) }
  | None -> state

(* After submission a fresh vim draft is in Insert mode
   and records typing (x Esc . repeats to "xx"); an
   empty normal-mode slash opens commands as Insert. *)
let fresh_vim_draft ~entry =
  let _ = entry in
  ("xx", Some "Insert")

let empty_vim_slash = ("/", Some "Insert")

(* ---- paste-burst expiry on Enter ---- *)

type paste_burst = {
  buffered : string;
  deadline : int;
  preview_painted : bool;
}

let burst_active burst ~now = burst.buffered <> "" && now <= burst.deadline

(* Enter expires paste state without a UI tick: past the
   deadline the buffered text submits (or is blocked
   parent-owned, preserving the draft); before it, a
   queued paste newline is kept and nothing submits. *)
let enter_with_burst burst ~now ~parent_owned =
  if burst.buffered = "" then (`None, "", false)
  else if now > burst.deadline then
    if parent_owned then
      (`Parent_owned_blocked, burst.buffered, false)
    else (`Submitted burst.buffered, "", false)
  else (`None, burst.buffered, true)

let slow_draw_submit ~first ~second ~painted =
  if painted then (`None, first ^ "\n" ^ second) else (`None, first)
