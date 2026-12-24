(* Composer history recall: body transcription.
   Upstream: codex-rs/tui/src/bottom_pane/
   chat_composer_history.rs (whole file) +
   chat_composer_history/search_batch.rs at 52baeae:
   HistoryEntry (for_action goal-prompt leading-space
   escape, new/new_with_at_mentions via mention codec,
   with_pending/with_pending_and_remote), ChatComposerHistory
   combined persistent+local offset space, metadata/reset
   semantics, Up/Down navigation with async persistent
   lookup, Ctrl+R incremental search (unique-match cache,
   seen-text dedup, boundary/exhaustion, pending entry and
   batch lookups, bounded batch retry, stale log rejection,
   late batch data cache-only), plus the 12 inline tests
   and 5 search_batch tests as executable bool functions.
   AppEventSender is the send callback; LookupMessageHistory
   Entry/Batch events carry thread_id/offset-or-cursor/log_id
   exactly as upstream.  HistoryBatchCursor is end_offset +
   optional byte anchor (anchor opaque here: equality and
   end_offset are the observable contract in this module).
   ococ overlap: tui_input history shape only; no persistent
   batch search counterpart, no replacement. *)

module Codec = Codex_mention_history_codec

let max_batch_read_retries = 2

type queued_input_action =
  | Plain
  | Literal
  | Parse_slash
  | Persistent_command
  | Run_shell

type history_entry = {
  text : string;
  text_elements : Codec.text_element list;
  local_image_paths : string list;
  remote_image_urls : string list;
  mention_bindings : Codec.mention_binding list;
  pending_pastes : (string * string) list;
}

(* slash_commands::is_goal_prompt + prompt_args::
   parse_slash_name + builtin_command_name goal/persistent
   (incl. g<o+>al repeated-o alias), ASCII-lowercased. *)
let parse_slash_name line =
  match Codec.strip_prefix line "/" with
  | None -> None
  | Some stripped ->
      let n = String.length stripped in
      let rec name_end i =
        if i >= n then n
        else
          match Codec.utf8_decode stripped i with
          | Some (cp, len) ->
              if Codec.is_whitespace_cp cp then i else name_end (i + len)
          | None -> n
      in
      let name_end = name_end 0 in
      let name = String.sub stripped 0 name_end in
      if name = "" then None
      else
        let rest_untrimmed =
          String.sub stripped name_end (n - name_end)
        in
        let rec trim_start i =
          if i >= String.length rest_untrimmed then i
          else
            match Codec.utf8_decode rest_untrimmed i with
            | Some (cp, len) ->
                if Codec.is_whitespace_cp cp then trim_start (i + len)
                else i
            | None -> i
        in
        let skipped = trim_start 0 in
        let rest =
          String.sub rest_untrimmed skipped
            (String.length rest_untrimmed - skipped)
        in
        Some (name, rest, name_end + skipped + 1)

let is_goal_prompt text =
  match parse_slash_name text with
  | None -> false
  | Some (name, _, _) ->
      let lower = Codec.ascii_lowercase name in
      lower = "goal" || lower = "persistent"
      ||
      (match Codec.strip_prefix lower "g" with
       | Some rest -> (
           let len = String.length rest in
           len > 2
           && String.sub rest (len - 2) 2 = "al"
           &&
           let repeated = String.sub rest 0 (len - 2) in
           repeated <> "" && String.for_all (fun c -> c = 'o') repeated)
       | None -> false)

let for_action entry action =
  if
    (action = Literal || action = Plain) && is_goal_prompt entry.text
  then
    { entry with
      text = " " ^ entry.text;
      text_elements =
        List.map
          (fun e ->
            { Codec.byte_range_start = e.Codec.byte_range_start + 1;
              byte_range_end = e.Codec.byte_range_end + 1;
              placeholder = e.Codec.placeholder })
          entry.text_elements }
  else entry

let history_entry_new_with_at_mentions text at_mentions_enabled =
  let decoded =
    Codec.decode_history_mentions_with_at_mentions text
      at_mentions_enabled
  in
  { text = decoded.Codec.decoded_text;
    text_elements =
      List.map
        (fun (a, b) ->
          { Codec.byte_range_start = a; byte_range_end = b;
            placeholder = None })
        decoded.Codec.linked_mention_ranges;
    local_image_paths = [];
    remote_image_urls = [];
    mention_bindings =
      List.map
        (fun m ->
          { Codec.sigil = m.Codec.linked_sigil;
            mention = m.Codec.linked_mention;
            path = m.Codec.linked_path })
        decoded.Codec.decoded_mentions;
    pending_pastes = [] }

let history_entry_new text = history_entry_new_with_at_mentions text true

let with_pending text text_elements local_image_paths pending_pastes =
  { text; text_elements; local_image_paths; remote_image_urls = [];
    mention_bindings = []; pending_pastes }

let with_pending_and_remote text text_elements local_image_paths
    pending_pastes remote_image_urls =
  { text; text_elements; local_image_paths; remote_image_urls;
    mention_bindings = []; pending_pastes }

type history_search_direction = Older | Newer

type history_search_result =
  | Found of history_entry
  | Pending
  | At_boundary
  | Not_found
  | Unavailable

type history_entry_response =
  | Response_found of history_entry
  | Response_search of history_search_result
  | Ignored

type history_batch_cursor = {
  end_offset : int;
  byte_anchor : (int64 * string) option;
}

let history_batch_cursor_new end_offset =
  { end_offset; byte_anchor = None }

let history_batch_cursor_end_offset cursor = cursor.end_offset

type pending_history_search =
  | Pending_entry of {
      offset : int;
      direction : history_search_direction;
      boundary_if_exhausted : bool;
    }
  | Pending_batch of {
      cursor : history_batch_cursor;
      boundary_if_exhausted : bool;
      read_failures : int;
    }

type unique_history_match = { match_offset : int; match_entry : history_entry }

type history_search_state = {
  query : string;
  query_lower : string;
  mutable selected_offset : int option;
  mutable unique_matches : unique_history_match list;
  mutable selected_match_index : int option;
  mutable seen_texts : string list;
  mutable awaiting : pending_history_search option;
  mutable next_older_cursor : history_batch_cursor option;
  mutable exhausted_older : bool;
  mutable exhausted_newer : bool;
}

type chat_composer_history = {
  mutable thread_id : string option;
  mutable persistent_log_id : int64 option;
  mutable persistent_entry_count : int;
  mutable local_history : history_entry list;
  mutable replay_seeded_history : history_entry list;
  mutable fetched_history : (int * history_entry option) list;
  mutable history_cursor : int option;
  mutable pending_navigation_direction : history_search_direction option;
  mutable last_history_text : string option;
  mutable search_state : history_search_state option;
  mutable at_mention_restore_enabled : bool;
}

type history_lookup_event =
  | Lookup_message_history_entry of {
      thread_id : string;
      offset : int;
      log_id : int64;
    }
  | Lookup_message_history_batch of {
      thread_id : string;
      cursor : history_batch_cursor;
      log_id : int64;
    }

type app_event_sender = history_lookup_event -> unit

type history_batch_entry_response = {
  batch_offset : int;
  batch_entry : string option;
}

let chat_composer_history_new () =
  { thread_id = None; persistent_log_id = None;
    persistent_entry_count = 0; local_history = [];
    replay_seeded_history = []; fetched_history = [];
    history_cursor = None; pending_navigation_direction = None;
    last_history_text = None; search_state = None;
    at_mention_restore_enabled = false }

let set_at_mention_restore_enabled history enabled =
  if history.at_mention_restore_enabled <> enabled then (
    history.at_mention_restore_enabled <- enabled;
    history.fetched_history <- [];
    history.history_cursor <- None;
    history.last_history_text <- None;
    history.search_state <- None)

let set_metadata history thread_id log_id entry_count =
  let had_configured_thread = history.thread_id <> None in
  history.thread_id <- Some thread_id;
  history.persistent_log_id <- Some log_id;
  history.persistent_entry_count <- entry_count;
  history.fetched_history <- [];
  if had_configured_thread then history.local_history <- [];
  history.replay_seeded_history <- [];
  history.history_cursor <- None;
  history.pending_navigation_direction <- None;
  history.last_history_text <- None;
  history.search_state <- None

let startup_local_history history =
  if history.thread_id = None then history.local_history else []

let record_local_submission_inner history entry =
  if
    entry.text = "" && entry.text_elements = []
    && entry.local_image_paths = [] && entry.remote_image_urls = []
    && entry.mention_bindings = [] && entry.pending_pastes = []
  then false
  else (
    history.history_cursor <- None;
    history.pending_navigation_direction <- None;
    history.last_history_text <- None;
    history.search_state <- None;
    match List.rev history.local_history with
    | prev :: _ when prev = entry -> false
    | _ ->
        history.local_history <- history.local_history @ [ entry ];
        true)

let record_local_submission history entry =
  ignore (record_local_submission_inner history entry)

let record_replayed_submission history entry =
  let entry = for_action entry Literal in
  if record_local_submission_inner history entry then
    history.replay_seeded_history <-
      history.replay_seeded_history @ [ entry ]

let record_recalled_text history text =
  history.last_history_text <- Some text

let is_navigating history = history.history_cursor <> None

let reset_navigation history =
  history.history_cursor <- None;
  history.pending_navigation_direction <- None;
  history.last_history_text <- None;
  history.search_state <- None

let reset_search history = history.search_state <- None

let should_handle_navigation history text cursor =
  if history.persistent_entry_count = 0 && history.local_history = []
  then false
  else if text = "" then true
  else if cursor <> 0 && cursor <> String.length text then false
  else
    match history.last_history_text with
    | Some prev -> prev = text
    | None -> false

let total_entries history =
  history.persistent_entry_count + List.length history.local_history

let entry_at_cached_offset history offset =
  if offset >= history.persistent_entry_count then
    List.nth_opt history.local_history
      (offset - history.persistent_entry_count)
  else
    match List.assoc_opt offset history.fetched_history with
    | Some entry -> entry
    | None -> None

let next_history_offset history offset direction =
  match direction with
  | Older -> if offset = 0 then None else Some (offset - 1)
  | Newer ->
      if offset + 1 < total_entries history then Some (offset + 1)
      else None

let persistent_entry_duplicates_local history entry =
  List.exists
    (fun local ->
      local.text = entry.text
      && local.mention_bindings = entry.mention_bindings)
    history.replay_seeded_history

let rec populate_history_at_index history global_idx direction send =
  match entry_at_cached_offset history global_idx with
  | Some entry ->
      if
        global_idx < history.persistent_entry_count
        && persistent_entry_duplicates_local history entry
      then
        match next_history_offset history global_idx direction with
        | None ->
            history.pending_navigation_direction <- None;
            None
        | Some next_idx ->
            history.history_cursor <- Some next_idx;
            populate_history_at_index history next_idx direction send
      else (
        history.pending_navigation_direction <- None;
        record_recalled_text history entry.text;
        Some entry)
  | None ->
      if global_idx >= history.persistent_entry_count then None
      else (
        (match (history.thread_id, history.persistent_log_id) with
         | Some thread_id, Some log_id ->
             history.pending_navigation_direction <- Some direction;
             send
               (Lookup_message_history_entry
                  { thread_id; offset = global_idx; log_id })
         | _ -> ());
        None)

let navigate_up history send =
  history.search_state <- None;
  let total = total_entries history in
  if total = 0 then None
  else
    let next_idx =
      match history.history_cursor with
      | None -> Some (total - 1)
      | Some 0 -> None
      | Some idx -> Some (idx - 1)
    in
    match next_idx with
    | None -> None
    | Some next_idx ->
        history.history_cursor <- Some next_idx;
        populate_history_at_index history next_idx Older send

let navigate_down history send =
  history.search_state <- None;
  let total = total_entries history in
  if total = 0 then None
  else
    let next_idx =
      match history.history_cursor with
      | None -> None
      | Some idx when idx + 1 >= total -> None
      | Some idx -> Some (idx + 1)
    in
    match (history.history_cursor, next_idx) with
    | None, _ -> None
    | Some _, Some idx ->
        history.history_cursor <- Some idx;
        populate_history_at_index history idx Newer send
    | Some _, None ->
        history.history_cursor <- None;
        history.pending_navigation_direction <- None;
        history.last_history_text <- None;
        Some (history_entry_new "")

(* ---- search state helpers ---- *)

let lowercase = Codec.ascii_lowercase

(* char::to_lowercase for the ranges history search
   observes: ASCII, Latin-1, Greek (Sigma -> sigma,
   final sigma unchanged), Cyrillic, Kelvin/Angstrom,
   and the U+0130 expansion to i + combining dot. *)
let lowercase_cp cp =
  if cp >= 0x41 && cp <= 0x5A then [ cp + 32 ]
  else if cp = 0x130 then [ 0x69; 0x307 ]
  else if cp >= 0xC0 && cp <= 0xDE && cp <> 0xD7 then [ cp + 32 ]
  else if cp >= 0x391 && cp <= 0x3AB && cp <> 0x3A2 then
    [ cp + 32 ]
  else if cp >= 0x410 && cp <= 0x42F then [ cp + 32 ]
  else if cp = 0x212A then [ 0x6B ]
  else if cp = 0x212B then [ 0xE5 ]
  else [ cp ]

(* history_search.rs case_insensitive_match_ranges:
   fold text and query per grapheme (prefix_len splits
   grapheme segmentation so the shell prompt cannot
   share a grapheme with the textarea), find
   non-overlapping folded matches, map each back to
   the original grapheme byte range, dedup adjacent
   equal ranges.  Empty query matches nothing. *)
let case_insensitive_match_ranges text query prefix_len =
  if query = "" then []
  else begin
    let encode cps =
      let buf = Buffer.create 16 in
      List.iter (Codex_fuzzy_match.encode_cp buf) cps;
      Buffer.contents buf
    in
    let query_lower =
      encode
        (List.concat_map lowercase_cp
           (Codex_fuzzy_match.codepoints query))
    in
    if query_lower = "" then []
    else begin
      let prefix_len =
        max 0 (min prefix_len (String.length text))
      in
      let graphemes =
        let before =
          Codex_buffer_grapheme_diff.graphemes
            (String.sub text 0 prefix_len)
        in
        let after =
          Codex_buffer_grapheme_diff.graphemes
            (String.sub text prefix_len
               (String.length text - prefix_len))
        in
        before @ after
      in
      let folded = Buffer.create (String.length text) in
      let spans = ref [] in
      let orig = ref 0 in
      List.iter
        (fun grapheme ->
          let orig_start = !orig in
          orig := orig_start + String.length grapheme;
          List.iter
            (fun cp ->
              List.iter
                (fun lower ->
                  let folded_start = Buffer.length folded in
                  Codex_fuzzy_match.encode_cp folded lower;
                  spans :=
                    ( (folded_start, Buffer.length folded),
                      (orig_start, !orig) )
                    :: !spans)
                (lowercase_cp cp))
            (Codex_fuzzy_match.codepoints grapheme))
        graphemes;
      let folded = Buffer.contents folded in
      let spans = Array.of_list (List.rev !spans) in
      let qlen = String.length query_lower in
      let find_from from =
        let rec go i =
          if i + qlen > String.length folded then None
          else if String.sub folded i qlen = query_lower then
            Some i
          else go (i + 1)
        in
        go from
      in
      let ranges = ref [] in
      let search_from = ref 0 in
      let start_span = ref 0 in
      let end_span = ref 0 in
      let continue = ref true in
      while !continue && !search_from <= String.length folded do
        match find_from !search_from with
        | None -> continue := false
        | Some folded_start ->
            let folded_end = folded_start + qlen in
            while snd (fst spans.(!start_span)) <= folded_start do
              incr start_span
            done;
            while snd (fst spans.(!end_span)) < folded_end do
              incr end_span
            done;
            let range =
              ( fst (snd spans.(!start_span)),
                snd (snd spans.(!end_span)) )
            in
            (match !ranges with
             | last :: _ when last = range -> ()
             | _ -> ranges := range :: !ranges);
            search_from := folded_end
      done;
      List.rev !ranges
    end
  end

let history_search_state_new query =
  { query; query_lower = lowercase query; selected_offset = None;
    unique_matches = []; selected_match_index = None; seen_texts = [];
    awaiting = None; next_older_cursor = None;
    exhausted_older = false; exhausted_newer = false }

let is_exhausted state direction =
  match direction with
  | Older -> state.exhausted_older
  | Newer -> state.exhausted_newer

let mark_exhausted state direction =
  match direction with
  | Older -> state.exhausted_older <- true
  | Newer -> state.exhausted_newer <- true

let select_match state index =
  match List.nth_opt state.unique_matches index with
  | None -> ()
  | Some history_match ->
      state.selected_offset <- Some history_match.match_offset;
      state.selected_match_index <- Some index;
      state.awaiting <- None;
      state.exhausted_older <- false;
      state.exhausted_newer <- false

let record_match state offset entry =
  let rec position i = function
    | [] -> None
    | m :: _ when m.match_offset = offset -> Some i
    | _ :: rest -> position (i + 1) rest
  in
  match position 0 state.unique_matches with
  | Some index -> select_match state index
  | None ->
      if not (List.mem entry.text state.seen_texts) then
        state.seen_texts <- entry.text :: state.seen_texts;
      let rec insert_index i = function
        | m :: rest when m.match_offset > offset ->
            insert_index (i + 1) rest
        | _ -> i
      in
      let insert_at = insert_index 0 state.unique_matches in
      let rec insert i = function
        | [] -> [ { match_offset = offset; match_entry = entry } ]
        | list when i = 0 ->
            { match_offset = offset; match_entry = entry } :: list
        | head :: rest -> head :: insert (i - 1) rest
      in
      state.unique_matches <- insert insert_at state.unique_matches;
      select_match state insert_at

let search_matches history entry =
  match history.search_state with
  | None -> false
  | Some state ->
      state.query = ""
      || Codec.contains_sub (lowercase entry.text) state.query_lower

let search_result_is_unique history entry =
  match history.search_state with
  | None -> true
  | Some state -> not (List.mem entry.text state.seen_texts)

let search_match history offset entry =
  history.history_cursor <- Some offset;
  record_recalled_text history entry.text;
  (match history.search_state with
   | Some state ->
       state.selected_offset <- Some offset;
       record_match state offset entry;
       state.awaiting <- None;
       state.exhausted_older <- false;
       state.exhausted_newer <- false
   | None -> ());
  Found entry

let select_cached_unique_match history direction =
  match history.search_state with
  | None -> None
  | Some state -> (
      match state.selected_match_index with
      | None -> None
      | Some selected_index ->
          let next_index =
            match direction with
            | Older ->
                if selected_index + 1 < List.length state.unique_matches
                then Some (selected_index + 1)
                else None
            | Newer ->
                if selected_index = 0 then None
                else Some (selected_index - 1)
          in
          (match next_index with
           | None -> None
           | Some next_index ->
               let history_match =
                 List.nth state.unique_matches next_index
               in
               history.history_cursor <- Some history_match.match_offset;
               record_recalled_text history history_match.match_entry.text;
               select_match state next_index;
               Some (Found history_match.match_entry)))

let exhausted_search_result history direction boundary_if_exhausted =
  (match history.search_state with
   | Some state ->
       state.awaiting <- None;
       if boundary_if_exhausted then mark_exhausted state direction
   | None -> ());
  if boundary_if_exhausted then At_boundary else Not_found

let search_start_offset history total direction restart =
  let selected =
    match history.search_state with
    | Some state -> state.selected_offset
    | None -> None
  in
  match direction with
  | Older ->
      if restart then
        if total = 0 then None else Some (total - 1)
      else
        (match selected with
         | Some offset when offset > 0 -> Some (offset - 1)
         | _ -> None)
  | Newer ->
      if restart then Some 0
      else
        (match selected with
         | Some offset when offset + 1 < total -> Some (offset + 1)
         | _ -> None)

let request_older_search_batch history cursor boundary_if_exhausted send =
  match (history.thread_id, history.persistent_log_id) with
  | Some thread_id, Some log_id ->
      (match history.search_state with
       | Some state ->
           state.awaiting <-
             Some
               (Pending_batch
                  { cursor; boundary_if_exhausted; read_failures = 0 })
       | None -> ());
      send (Lookup_message_history_batch { thread_id; cursor; log_id });
      Pending
  | _ -> exhausted_search_result history Older boundary_if_exhausted

let advance_older_search_with_batches_from history cursor
    boundary_if_exhausted send =
  let offset = cursor.end_offset in
  let rec loop offset cursor =
    match entry_at_cached_offset history offset with
    | Some entry
      when search_matches history entry
           && search_result_is_unique history entry ->
        search_match history offset entry
    | _ ->
        if
          (not (List.mem_assoc offset history.fetched_history))
          && offset < history.persistent_entry_count
        then request_older_search_batch history cursor
               boundary_if_exhausted send
        else if offset = 0 then
          exhausted_search_result history Older boundary_if_exhausted
        else
          let next_offset = offset - 1 in
          loop next_offset (history_batch_cursor_new next_offset)
  in
  loop offset cursor

let advance_older_search_after_entry_miss history offset
    boundary_if_exhausted send =
  if offset = 0 then
    exhausted_search_result history Older boundary_if_exhausted
  else
    advance_older_search_with_batches_from history
      (history_batch_cursor_new (offset - 1))
      boundary_if_exhausted send

let advance_search_from history offset direction boundary_if_exhausted
    send =
  let total = total_entries history in
  let rec loop offset =
    if offset >= total then Not_found
    else
      match entry_at_cached_offset history offset with
      | Some entry
        when search_matches history entry
             && search_result_is_unique history entry ->
          search_match history offset entry
      | _ ->
          if
            (not (List.mem_assoc offset history.fetched_history))
            && offset < history.persistent_entry_count
          then
            let batch_cursor =
              match (direction, history.search_state) with
              | Older, Some state -> (
                  match state.next_older_cursor with
                  | Some cursor when cursor.end_offset = offset ->
                      Some cursor
                  | _ -> None)
              | _ -> None
            in
            match batch_cursor with
            | Some cursor ->
                request_older_search_batch history cursor
                  boundary_if_exhausted send
            | None -> (
                match (history.thread_id, history.persistent_log_id) with
                | Some thread_id, Some log_id ->
                    (match history.search_state with
                     | Some state ->
                         state.awaiting <-
                           Some
                             (Pending_entry
                                { offset; direction;
                                  boundary_if_exhausted })
                     | None -> ());
                    send
                      (Lookup_message_history_entry
                         { thread_id; offset; log_id });
                    Pending
                | _ -> step offset)
          else step offset
  and step offset =
    let next_offset =
      match direction with
      | Older -> if offset = 0 then None else Some (offset - 1)
      | Newer ->
          if offset + 1 < total then Some (offset + 1) else None
    in
    match next_offset with
    | None -> Not_found
    | Some next_offset -> loop next_offset
  in
  loop offset

let advance_search_after history offset direction boundary_if_exhausted
    send =
  let next_offset =
    match direction with
    | Older -> if offset = 0 then None else Some (offset - 1)
    | Newer ->
        if offset + 1 < total_entries history then Some (offset + 1)
        else None
  in
  match next_offset with
  | None -> exhausted_search_result history direction boundary_if_exhausted
  | Some next_offset ->
      let result =
        advance_search_from history next_offset direction
          boundary_if_exhausted send
      in
      if result = Not_found then
        exhausted_search_result history direction boundary_if_exhausted
      else result

let search history query direction restart send =
  let total = total_entries history in
  if total = 0 then (
    history.search_state <- Some (history_search_state_new query);
    Not_found)
  else
    let query_changed =
      match history.search_state with
      | None -> true
      | Some state -> state.query <> query
    in
    let awaiting =
      match history.search_state with
      | Some state -> state.awaiting
      | None -> None
    in
    if (not query_changed) && (not restart) && awaiting <> None then
      Pending
    else (
      if query_changed || restart || history.search_state = None then
        history.search_state <- Some (history_search_state_new query)
      else
        (match history.search_state with
         | Some state -> state.awaiting <- None
         | None -> ());
      let boundary_if_exhausted =
        (not restart)
        &&
        match history.search_state with
        | Some state -> state.selected_offset <> None
        | None -> false
      in
      let cached =
        if (not restart) && not query_changed then
          select_cached_unique_match history direction
        else None
      in
      match cached with
      | Some result -> result
      | None ->
          if
            boundary_if_exhausted
            &&
            match history.search_state with
            | Some state -> is_exhausted state direction
            | None -> false
          then At_boundary
          else
            match
              search_start_offset history total direction
                (query_changed || restart)
            with
            | None ->
                exhausted_search_result history direction
                  boundary_if_exhausted
            | Some start_offset ->
                let result =
                  advance_search_from history start_offset direction
                    boundary_if_exhausted send
                in
                if result = Not_found then
                  exhausted_search_result history direction
                    boundary_if_exhausted
                else result)

let on_entry_response history log_id offset entry send =
  if history.persistent_log_id <> Some log_id then Ignored
  else
    let entry =
      Option.map
        (fun text ->
          history_entry_new_with_at_mentions text
            history.at_mention_restore_enabled)
        entry
    in
    (match entry with
     | Some entry ->
         history.fetched_history <-
           (offset, Some entry)
           :: List.remove_assoc offset history.fetched_history
     | None -> ());
    let awaiting_entry =
      match history.search_state with
      | Some state -> (
          match state.awaiting with
          | Some (Pending_entry { offset = awaited; direction;
                                  boundary_if_exhausted })
            when awaited = offset ->
              Some (direction, boundary_if_exhausted)
          | _ -> None)
      | None -> None
    in
    match awaiting_entry with
    | Some (direction, boundary_if_exhausted) -> (
        match entry with
        | Some entry
          when search_matches history entry
               && search_result_is_unique history entry ->
            Response_search (search_match history offset entry)
        | _ ->
            let result =
              match direction with
              | Older ->
                  advance_older_search_after_entry_miss history offset
                    boundary_if_exhausted send
              | Newer ->
                  advance_search_after history offset direction
                    boundary_if_exhausted send
            in
            Response_search result)
    | None ->
        if history.history_cursor = Some offset then
          let direction = history.pending_navigation_direction in
          history.pending_navigation_direction <- None;
          match entry with
          | None -> Ignored
          | Some entry ->
              if
                persistent_entry_duplicates_local history entry
                && direction <> None
              then
                let direction = Option.get direction in
                match next_history_offset history offset direction with
                | None -> Ignored
                | Some offset ->
                    history.history_cursor <- Some offset;
                    (match
                       populate_history_at_index history offset direction
                         send
                     with
                     | Some entry -> Response_found entry
                     | None -> Ignored)
              else (
                record_recalled_text history entry.text;
                Response_found entry)
        else Ignored

(* ---- search_batch.rs ---- *)

let pending_batch history cursor =
  match history.search_state with
  | Some state -> (
      match state.awaiting with
      | Some
          (Pending_batch
             { cursor = awaited_cursor; boundary_if_exhausted;
               read_failures })
        when awaited_cursor = cursor ->
          Some (boundary_if_exhausted, read_failures)
      | _ -> None)
  | None -> None

let on_batch_response history log_id cursor entries next_older_cursor send =
  if history.persistent_log_id <> Some log_id then None
  else
    let entries =
      List.map
        (fun response ->
          let entry =
            Option.map
              (fun text ->
                history_entry_new_with_at_mentions text
                  history.at_mention_restore_enabled)
              response.batch_entry
          in
          (match entry with
           | Some _ ->
               history.fetched_history <-
                 (response.batch_offset, entry)
                 :: List.remove_assoc response.batch_offset
                      history.fetched_history
           | None ->
               if not (List.mem_assoc response.batch_offset
                         history.fetched_history)
               then
                 history.fetched_history <-
                   (response.batch_offset, None)
                   :: history.fetched_history);
          (response.batch_offset, entry))
        entries
    in
    match pending_batch history cursor with
    | None -> None
    | Some (boundary_if_exhausted, _) ->
        (match history.search_state with
         | Some state -> state.next_older_cursor <- next_older_cursor
         | None -> ());
        let rec find_match = function
          | [] -> None
          | (offset, Some entry) :: _
            when search_matches history entry
                 && search_result_is_unique history entry ->
              Some (search_match history offset entry)
          | _ :: rest -> find_match rest
        in
        (match find_match entries with
         | Some result -> Some result
         | None ->
             let result =
               match next_older_cursor with
               | Some next_cursor ->
                   advance_older_search_with_batches_from history
                     next_cursor boundary_if_exhausted send
               | None ->
                   exhausted_search_result history Older
                     boundary_if_exhausted
             in
             Some result)

let on_batch_error history log_id cursor send =
  if history.persistent_log_id <> Some log_id then None
  else
    match pending_batch history cursor with
    | None -> None
    | Some (boundary_if_exhausted, read_failures) ->
        if read_failures < max_batch_read_retries
           && history.thread_id <> None
        then (
          (match history.search_state with
           | Some state ->
               state.awaiting <-
                 Some
                   (Pending_batch
                      { cursor; boundary_if_exhausted;
                        read_failures = read_failures + 1 })
           | None -> ());
          send
            (Lookup_message_history_batch
               { thread_id = Option.get history.thread_id; cursor;
                 log_id });
          Some Pending)
        else if boundary_if_exhausted then (
          (match history.search_state with
           | Some state -> state.awaiting <- None
           | None -> ());
          Some At_boundary)
        else (
          history.search_state <- None;
          Some Unavailable)

(* ---- upstream tests as executable checks ---- *)

let test_thread_id = "67e55044-10b1-426f-9247-bb680e5fe0c8"

let batch_entry offset entry =
  { batch_offset = offset; batch_entry = Some entry }

let make_sender () =
  let events = ref [] in
  ((fun event -> events := !events @ [ event ]), events)

let duplicate_submissions_are_not_recorded () =
  let history = chat_composer_history_new () in
  record_local_submission history (history_entry_new "");
  let a = history.local_history = [] in
  record_local_submission history (history_entry_new "hello");
  let b =
    List.length history.local_history = 1
    && List.hd (List.rev history.local_history) = history_entry_new "hello"
  in
  record_local_submission history (history_entry_new "hello");
  let c = List.length history.local_history = 1 in
  record_local_submission history (history_entry_new "world");
  a && b && c && List.length history.local_history = 2
  && List.hd (List.rev history.local_history) = history_entry_new "world"

let initial_metadata_preserves_startup_history_but_session_changes_clear_it
    () =
  let send, _events = make_sender () in
  let history = chat_composer_history_new () in
  let startup_entry = history_entry_new "cleared during startup" in
  record_local_submission history startup_entry;
  let a = startup_local_history history = [ startup_entry ] in
  set_metadata history test_thread_id 1L 0;
  let b =
    startup_local_history history = []
    && navigate_up history send = Some startup_entry
  in
  record_local_submission history (history_entry_new "thread-owned draft");
  set_metadata history "00000000-0000-0000-0000-000000000002" 2L 0;
  a && b && navigate_up history send = None

let persistent_restore_gates_at_mentions () =
  let send, _events = make_sender () in
  let history = chat_composer_history_new () in
  set_metadata history test_thread_id 42L 1;
  let a = navigate_up history send = None in
  let disabled =
    on_entry_response history 42L 0
      (Some "[@sample](plugin://sample@test) and [$figma](app://figma)")
      send
  in
  let expected sigil text =
    Response_found
      { text;
        text_elements =
          [ { Codec.byte_range_start = 0; byte_range_end = 7;
              placeholder = None };
            { Codec.byte_range_start = 12; byte_range_end = 18;
              placeholder = None } ];
        local_image_paths = []; remote_image_urls = [];
        mention_bindings =
          [ { Codec.sigil; mention = "sample";
              path = "plugin://sample@test" };
            { Codec.sigil = '$'; mention = "figma";
              path = "app://figma" } ];
        pending_pastes = [] }
  in
  let b = disabled = expected '$' "$sample and $figma" in
  set_at_mention_restore_enabled history true;
  let c = navigate_up history send = None in
  let enabled =
    on_entry_response history 42L 0
      (Some "[@sample](plugin://sample@test) and [$figma](app://figma)")
      send
  in
  a && b && c && enabled = expected '@' "@sample and $figma"

let navigation_with_async_fetch () =
  let send, events = make_sender () in
  let history = chat_composer_history_new () in
  set_metadata history test_thread_id 1L 3;
  record_local_submission history (history_entry_new "latest");
  let a =
    should_handle_navigation history "" 0
    && navigate_up history send = Some (history_entry_new "latest")
    && navigate_up history send = None
    && !events
       = [ Lookup_message_history_entry
             { thread_id = test_thread_id; offset = 2; log_id = 1L } ]
  in
  let b =
    on_entry_response history 1L 2 (Some "latest") send
    = Response_found (history_entry_new "latest")
    && navigate_up history send = None
    && List.rev !events |> List.hd
       = Lookup_message_history_entry
           { thread_id = test_thread_id; offset = 1; log_id = 1L }
  in
  a && b
  && on_entry_response history 1L 1 (Some "older") send
     = Response_found (history_entry_new "older")

let local_history_search_skips_duplicates_and_stops_at_boundaries () =
  let send, _events = make_sender () in
  let history = chat_composer_history_new () in
  List.iter
    (fun text -> record_local_submission history (history_entry_new text))
    [ "git status"; "cargo test -p codex-tui"; "git status";
      "cargo fmt"; "git diff" ];
  let found text = Found (history_entry_new text) in
  search history "git" Older true send = found "git diff"
  && search history "git" Older false send = found "git status"
  && search history "git" Older false send = At_boundary
  && search history "git" Older false send = At_boundary
  && search history "git" Newer false send = found "git diff"
  && search history "git" Newer false send = At_boundary
  && search history "git" Older false send = found "git status"

let repeated_boundary_search_does_not_refetch_persistent_history () =
  let send, events = make_sender () in
  let history = chat_composer_history_new () in
  set_metadata history test_thread_id 1L 3;
  let a = search history "needle" Older true send = Pending in
  events := [];
  let b =
    on_entry_response history 1L 2 (Some "needle latest") send
    = Response_search (Found (history_entry_new "needle latest"))
    && search history "needle" Older false send = Pending
  in
  events := [];
  let c =
    on_entry_response history 1L 1 (Some "not a match") send
    = Response_search Pending
    &&
    match !events with
    | [ Lookup_message_history_batch { cursor; _ } ] ->
        cursor.end_offset = 0
        && on_batch_response history 1L cursor
             [ batch_entry 0 "also not a match" ] None send
           = Some At_boundary
    | _ -> false
  in
  events := [];
  a && b && c
  && search history "needle" Older false send = At_boundary
  && !events = []

let search_fetches_persistent_history_until_match () =
  let send, events = make_sender () in
  let history = chat_composer_history_new () in
  set_metadata history test_thread_id 1L 3;
  let a =
    search history "older" Older true send = Pending
    && !events
       = [ Lookup_message_history_entry
             { thread_id = test_thread_id; offset = 2; log_id = 1L } ]
  in
  events := [];
  let b =
    on_entry_response history 1L 2 (Some "latest") send
    = Response_search Pending
    &&
    match !events with
    | [ Lookup_message_history_batch { thread_id; cursor; log_id } ] ->
        thread_id = test_thread_id && cursor.end_offset = 1
        && log_id = 1L
        && on_batch_response history 1L cursor
             [ batch_entry 1 "OLDER command" ]
             (Some (history_batch_cursor_new 0)) send
           = Some (Found (history_entry_new "OLDER command"))
    | _ -> false
  in
  a && b

let search_skips_duplicate_persistent_matches () =
  let send, events = make_sender () in
  let history = chat_composer_history_new () in
  set_metadata history test_thread_id 1L 4;
  let a = search history "needle" Older true send = Pending in
  events := [];
  let b =
    on_entry_response history 1L 3 (Some "needle same") send
    = Response_search (Found (history_entry_new "needle same"))
    && search history "needle" Older false send = Pending
  in
  events := [];
  let c =
    on_entry_response history 1L 2 (Some "needle same") send
    = Response_search Pending
    &&
    match !events with
    | [ Lookup_message_history_batch { cursor; _ } ] ->
        cursor.end_offset = 1
        && on_batch_response history 1L cursor
             [ batch_entry 1 "not a match";
               batch_entry 0 "needle older" ]
             None send
           = Some (Found (history_entry_new "needle older"))
    | _ -> false
  in
  a && b && c
  && search history "needle" Older false send = At_boundary
  && search history "needle" Newer false send
     = Found (history_entry_new "needle same")

let search_is_case_insensitive_and_empty_query_finds_latest () =
  let send, _events = make_sender () in
  let history = chat_composer_history_new () in
  record_local_submission history (history_entry_new "Build Release");
  search history "release" Older true send
  = Found (history_entry_new "Build Release")
  && search history "" Older true send
     = Found (history_entry_new "Build Release")

let reset_navigation_resets_cursor () =
  let send, _events = make_sender () in
  let history = chat_composer_history_new () in
  set_metadata history test_thread_id 1L 3;
  history.fetched_history <-
    [ (1, Some (history_entry_new "command2"));
      (2, Some (history_entry_new "command3")) ];
  let a =
    navigate_up history send = Some (history_entry_new "command3")
    && navigate_up history send = Some (history_entry_new "command2")
  in
  reset_navigation history;
  a && not (is_navigating history) && history.last_history_text = None
  && navigate_up history send = Some (history_entry_new "command3")

let should_handle_navigation_when_cursor_is_at_line_boundaries () =
  let history = chat_composer_history_new () in
  record_local_submission history (history_entry_new "hello");
  history.last_history_text <- Some "hello";
  should_handle_navigation history "hello" 0
  && should_handle_navigation history "hello" 5
  && not (should_handle_navigation history "hello" 1)
  && not (should_handle_navigation history "other" 0)

(* search_batch_tests helpers + tests *)
let batch_thread_id value =
  Printf.sprintf "00000000-0000-0000-0000-%012d" value

let batch_history entry_count =
  let send, events = make_sender () in
  let history = chat_composer_history_new () in
  set_metadata history (batch_thread_id 1) 42L entry_count;
  (history, send, events)

let recv_batch_request events =
  match !events with
  | Lookup_message_history_batch { cursor; log_id; _ } :: rest ->
      events := rest;
      Some (cursor, log_id)
  | _ -> None

let recv_entry_request events =
  match !events with
  | Lookup_message_history_entry { offset; log_id; _ } :: rest ->
      events := rest;
      Some (offset, log_id)
  | _ -> None

let start_older_search history send events query newest_offset =
  if search history query Older true send <> Pending then None
  else
    match recv_entry_request events with
    | Some (offset, log_id)
      when offset = newest_offset && log_id = 42L
           && on_entry_response history log_id offset
                (Some "unrelated entry") send
              = Response_search Pending -> (
        match recv_batch_request events with
        | Some (cursor, _) when cursor.end_offset = newest_offset - 1 ->
            Some cursor
        | _ -> None)
    | _ -> None

let found_result entry = Found (history_entry_new entry)

let search_batch_late_data_is_cache_only_after_cancel_or_query_edit () =
  let cancelled, send, events = batch_history 5 in
  let a =
    start_older_search cancelled send events "cached" 4 <> None
  in
  reset_search cancelled;
  let b =
    on_batch_response cancelled 42L (history_batch_cursor_new 3)
      [ batch_entry 3 "cached match" ]
      (Some (history_batch_cursor_new 2)) send
    = None
    && search cancelled "cached" Older true send
       = found_result "cached match"
    && !events = []
  in
  let edited, send, events = batch_history 5 in
  let c = start_older_search edited send events "old" 4 <> None in
  let d =
    search edited "new" Older true send = Pending
    && recv_entry_request events = Some (3, 42L)
    && on_batch_response edited 42L (history_batch_cursor_new 3)
         [ batch_entry 3 "old data" ]
         (Some (history_batch_cursor_new 2)) send
       = None
    && on_entry_response edited 42L 3 (Some "new current match") send
       = Response_search (found_result "new current match")
  in
  a && b && c && d

let search_batch_rejects_stale_thread_and_log_metadata () =
  let history, send, events = batch_history 5 in
  let a = start_older_search history send events "stale" 4 <> None in
  set_metadata history (batch_thread_id 2) 43L 5;
  a
  && on_batch_response history 42L (history_batch_cursor_new 3)
       [ batch_entry 3 "stale match" ]
       (Some (history_batch_cursor_new 2)) send
     = None
  && history.fetched_history = []

let search_batch_read_failure_stops_after_bounded_retries () =
  let history, send, events = batch_history 5 in
  match start_older_search history send events "retry" 4 with
  | None -> false
  | Some cursor ->
      let rec retries remaining =
        if remaining = 0 then true
        else
          on_batch_error history 42L cursor send = Some Pending
          && recv_batch_request events = Some (cursor, 42L)
          && retries (remaining - 1)
      in
      retries max_batch_read_retries
      && on_batch_error history 42L cursor send = Some Unavailable
      && !events = [] && history.search_state = None
      && search history "retry" Older false send = Pending
      && recv_entry_request events = Some (3, 42L)

let search_batch_match_preserves_cursor_for_next_older_search () =
  let history, send, events = batch_history 7 in
  match start_older_search history send events "needle" 6 with
  | None -> false
  | Some cursor ->
      let continuation = history_batch_cursor_new 2 in
      on_batch_response history 42L cursor
        [ batch_entry 5 "unrelated newer";
          batch_entry 4 "needle first";
          batch_entry 3 "unrelated older" ]
        (Some continuation) send
      = Some (found_result "needle first")
      && search history "needle" Older false send = Pending
      && recv_batch_request events = Some (continuation, 42L)
      && !events = []
      && on_batch_response history 42L continuation
           [ batch_entry 2 "needle second" ] None send
         = Some (found_result "needle second")

let search_batch_absent_1024_uses_one_single_and_eight_batches () =
  let history, send, events = batch_history 1024 in
  match start_older_search history send events "absent" 1023 with
  | None -> false
  | Some cursor ->
      let rec loop cursor batches =
        let end_offset = cursor.end_offset in
        let start_offset = max 0 (end_offset - 127) in
        let entries =
          List.init (end_offset - start_offset + 1) (fun i ->
              batch_entry (end_offset - i) "unrelated entry")
        in
        let next_older_cursor =
          if start_offset = 0 then None
          else Some (history_batch_cursor_new (start_offset - 1))
        in
        let expected =
          if next_older_cursor <> None then Pending else Not_found
        in
        if
          on_batch_response history 42L cursor entries next_older_cursor
            send
          <> Some expected
        then None
        else
          match next_older_cursor with
          | None -> Some (batches + 1)
          | Some expected_cursor -> (
              match recv_batch_request events with
              | Some (next, _) when next = expected_cursor ->
                  loop next (batches + 1)
              | _ -> None)
      in
      (match loop cursor 0 with
       | Some batches -> 1 + batches = 9 && batches = 8 && !events = []
       | None -> false)

let upstream_tests =
  [ ("duplicate_submissions_are_not_recorded",
     duplicate_submissions_are_not_recorded);
    ( "initial_metadata_preserves_startup_history_but_session_changes_clear_it",
      initial_metadata_preserves_startup_history_but_session_changes_clear_it
    );
    ("persistent_restore_gates_at_mentions",
     persistent_restore_gates_at_mentions);
    ("navigation_with_async_fetch", navigation_with_async_fetch);
    ( "local_history_search_skips_duplicates_and_stops_at_boundaries",
      local_history_search_skips_duplicates_and_stops_at_boundaries );
    ( "repeated_boundary_search_does_not_refetch_persistent_history",
      repeated_boundary_search_does_not_refetch_persistent_history );
    ("search_fetches_persistent_history_until_match",
     search_fetches_persistent_history_until_match);
    ("search_skips_duplicate_persistent_matches",
     search_skips_duplicate_persistent_matches);
    ("search_is_case_insensitive_and_empty_query_finds_latest",
     search_is_case_insensitive_and_empty_query_finds_latest);
    ("reset_navigation_resets_cursor", reset_navigation_resets_cursor);
    ( "should_handle_navigation_when_cursor_is_at_line_boundaries",
      should_handle_navigation_when_cursor_is_at_line_boundaries );
    ( "search_batch_late_data_is_cache_only_after_cancel_or_query_edit",
      search_batch_late_data_is_cache_only_after_cancel_or_query_edit );
    ("search_batch_rejects_stale_thread_and_log_metadata",
     search_batch_rejects_stale_thread_and_log_metadata);
    ("search_batch_read_failure_stops_after_bounded_retries",
     search_batch_read_failure_stops_after_bounded_retries);
    ("search_batch_match_preserves_cursor_for_next_older_search",
     search_batch_match_preserves_cursor_for_next_older_search);
    ("search_batch_absent_1024_uses_one_single_and_eight_batches",
     search_batch_absent_1024_uses_one_single_and_eight_batches) ]
