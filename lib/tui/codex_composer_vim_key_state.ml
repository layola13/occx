(* Composer Vim / insert key dispatch for the
   edit-history and completion state machine (tui
   support round two B, 2026-12-27): grouped typing,
   complete Vim edit transactions, operator/search/
   replace/repeat handling, paste-burst capture and
   restricted-mode argument recovery.  State and
   popup/paste semantics live in
   Codex_composer_edit_completion_state. *)

open Codex_composer_edit_completion_state

(* ---- Vim motions and operators ---- *)

let line_start s pos =
  let rec go i =
    if i <= 0 then 0 else if s.[i - 1] = '\n' then i else go (i - 1)
  in
  go pos

let line_end s pos =
  let n = String.length s in
  let rec go i =
    if i >= n || s.[i] = '\n' then i else go (i + 1)
  in
  go pos

let is_word_char ch =
  String.length ch = 1
  && ((ch.[0] >= 'a' && ch.[0] <= 'z')
     || (ch.[0] >= 'A' && ch.[0] <= 'Z')
     || (ch.[0] >= '0' && ch.[0] <= '9')
     || ch.[0] = '_')

let char_at s pos =
  if pos >= String.length s then None
  else Some (String.sub s pos (next_boundary s pos - pos))

let word_forward_target s pos count =
  let n = String.length s in
  let once p =
    if p >= n then n
    else begin
      let cls ch =
        if ch = " " || ch = "\t" || ch = "\n" then 0
        else if is_word_char ch then 1
        else 2
      in
      let start_cls = cls (Option.get (char_at s p)) in
      let rec skip q =
        if q >= n then q
        else
          match char_at s q with
          | Some ch when cls ch = start_cls && start_cls <> 0 ->
              skip (next_boundary s q)
          | _ -> q
      in
      let rec skip_ws q =
        if q >= n then q
        else
          match char_at s q with
          | Some ch when cls ch = 0 -> skip_ws (next_boundary s q)
          | _ -> q
      in
      skip_ws (skip p)
    end
  in
  let rec go p k = if k <= 0 then p else go (once p) (k - 1) in
  go pos count

let word_end_target s pos count =
  (* end of word, exclusive *)
  let n = String.length s in
  let once p =
    let rec skip_ws q =
      if q >= n then q
      else
        match char_at s q with
        | Some (" " | "\t" | "\n") -> skip_ws (next_boundary s q)
        | _ -> q
    in
    let start = skip_ws (next_boundary s p) in
    if start >= n then n
    else begin
      let word = is_word_char (Option.get (char_at s start)) in
      let rec go q =
        if q >= n then q
        else
          match char_at s q with
          | Some ch
            when is_word_char ch = word
                 && ch <> " " && ch <> "\t" && ch <> "\n" ->
              go (next_boundary s q)
          | _ -> q
      in
      go start
    end
  in
  let rec go p k = if k <= 0 then p else go (once p) (k - 1) in
  go pos count

let word_back_target s pos count =
  let once p =
    let rec skip_ws q =
      if q <= 0 then 0
      else
        let prev = prev_boundary s q in
        match char_at s prev with
        | Some (" " | "\t" | "\n") -> skip_ws prev
        | _ -> q
    in
    let e = skip_ws p in
    if e <= 0 then 0
    else begin
      let word =
        is_word_char (Option.get (char_at s (prev_boundary s e)))
      in
      let rec go q =
        if q <= 0 then 0
        else
          let prev = prev_boundary s q in
          match char_at s prev with
          | Some ch when is_word_char ch = word -> go prev
          | _ -> q
      in
      go e
    end
  in
  let rec go p k = if k <= 0 then p else go (once p) (k - 1) in
  go pos count

let find_char_target s pos dir target count =
  let rec go p k =
    if k <= 0 then Some p
    else if dir = "f" then begin
      let rec scan q =
        if q >= String.length s || s.[q] = '\n' then None
        else
          match char_at s q with
          | Some ch when ch = target -> Some q
          | _ -> scan (next_boundary s q)
      in
      match scan (next_boundary s p) with
      | None -> None
      | Some q -> go q (k - 1)
    end
    else begin
      let rec scan q =
        if q <= 0 then None
        else
          let prev = prev_boundary s q in
          if s.[prev] = '\n' then None
          else
            match char_at s prev with
            | Some ch when ch = target -> Some prev
            | _ -> scan prev
      in
      match scan p with
      | None -> None
      | Some q -> go q (k - 1)
    end
  in
  go pos count

let search_target s pos dir pattern =
  if pattern = "" then None
  else begin
    let n = String.length s and m = String.length pattern in
    let matches =
      let rec go i acc =
        if i + m > n then List.rev acc
        else if String.sub s i m = pattern then go (i + 1) (i :: acc)
        else go (i + 1) acc
      in
      go 0 []
    in
    match matches with
    | [] -> None
    | _ ->
        if dir = "/" then
          match List.find_opt (fun i -> i > pos) matches with
          | Some i -> Some i
          | None -> Some (List.hd matches)
        else
          match
            List.find_opt (fun i -> i < pos) (List.rev matches)
          with
          | Some i -> Some i
          | None -> Some (List.hd (List.rev matches))
  end

let clamp_normal_cursor t =
  let n = String.length t.text in
  if n = 0 then t.cursor <- 0
  else if t.cursor >= n then
    t.cursor <- prev_boundary t.text n;
  (* cursor on a newline stays; on last char of line ok *)
  ()

let yank_range t a b linewise =
  let text =
    if b > a then String.sub t.text a (b - a) else ""
  in
  let literal = a = 0 && t.literal_slash in
  t.register <- (text, linewise, literal)

let delete_operator_range t a b =
  yank_range t a b false;
  delete_range t a b;
  t.cursor <- a;
  clamp_normal_cursor t

let linewise_range t count =
  let start = line_start t.text t.cursor in
  let rec end_of_lines pos k =
    let e = line_end t.text pos in
    if k <= 1 then e
    else if e < String.length t.text then
      end_of_lines (e + 1) (k - 1)
    else e
  in
  let e = end_of_lines start count in
  (* include trailing newline, or preceding when last line *)
  if e < String.length t.text then (start, e + 1, true)
  else if start > 0 then (start - 1, e, false)
  else (start, e, false)

let put_register t ~before =
  let text, linewise, literal = t.register in
  if text = "" && not linewise then ()
  else if linewise then begin
    if t.text = "" then begin
      t.cursor <- insert_at t 0 text;
      t.cursor <- 0;
      if literal then t.literal_slash <- true
    end
    else if before then begin
      let start = line_start t.text t.cursor in
      let _ = insert_at t start (text ^ "\n") in
      t.cursor <- start;
      if literal then begin
        t.literal_slash_at <- Some start;
        if start = 0 then t.literal_slash <- true
      end
    end
    else begin
      let e = line_end t.text t.cursor in
      let _ = insert_at t e ("\n" ^ text) in
      t.cursor <- e + 1;
      if literal && e + 1 = 0 then t.literal_slash <- true
    end
  end
  else begin
    let pos =
      if before then t.cursor
      else if t.text = "" then 0
      else next_boundary t.text t.cursor
    in
    let _ = insert_at t pos text in
    if literal && pos = 0 then t.literal_slash <- true;
    t.cursor <- pos + String.length text - 1;
    clamp_normal_cursor t
  end

(* ---- key handling ---- *)

let bound ev bindings = List.mem ev bindings

let replaying = ref false

let start_recording t =
  if (not !replaying) && t.recording = None then
    t.recording <- Some []

let discard_recording t = t.recording <- None

let maybe_finish_recording t =
  match t.recording with
  | Some events
    when t.mode = Normal && t.operator = None
         && t.count = None
         && t.search_query = None && t.pending = None
         && t.pending_find = None && not t.pending_replace ->
      t.last_change <- Some events;
      t.recording <- None
  | _ -> ()

let set_vim_undo_binding t bindings ~explicit =
  t.bind_vim_undo <- bindings;
  t.vim_undo_explicit <- explicit

let set_vim_redo_binding t bindings ~explicit =
  t.bind_vim_redo <- bindings;
  t.vim_redo_explicit <- explicit

let set_history_search_binding t bindings ~explicit =
  t.bind_history_search <- bindings;
  t.history_search_explicit <- explicit

let maybe_create_slash_element t =
  if starts_with t.text "/" && not t.literal_slash then begin
    let token_end =
      let rec go i =
        if i >= String.length t.text || is_sep_at t.text i then i
        else go (i + 1)
      in
      go 1
    in
    let name = String.sub t.text 1 (token_end - 1) in
    if
      command_variant name <> None && t.cursor = token_end
      && not
           (List.exists
              (fun e -> e.estart = 0 && e.eend = token_end)
              t.elements)
    then
      t.elements <-
        {
          estart = 0;
          eend = token_end;
          payload = Some ("/" ^ name);
          kind = Slash_element;
        }
        :: t.elements
  end

let insert_char_now t ch =
  (match t.selection with
   | Some (a, b) ->
       delete_range t a b;
       t.cursor <- a;
       t.selection <- None
   | None -> ());
  if t.vim_enabled && t.mode = Replace then begin
    let pos = t.cursor in
    if pos < String.length t.text && t.text.[pos] <> '\n' then begin
      let overwritten =
        String.sub t.text pos (next_boundary t.text pos - pos)
      in
      t.replace_stack <- t.replace_stack @ [ (pos, overwritten, String.length ch) ];
      t.cursor <-
        replace_range t pos (next_boundary t.text pos) ch
    end
    else t.cursor <- insert_at t pos ch;
    note_inserted_text t pos ch
  end
  else begin
    let pos = t.cursor in
    t.cursor <- insert_at t pos ch;
    note_inserted_text t pos ch
  end;
  maybe_create_slash_element t;
  sync_popups t

let begin_typing t now_ms =
  if t.vim_enabled then begin
    if t.pending = None then begin_transaction t
  end
  else if not t.undo_enabled then t.redo_stack <- []
  else
    match t.typing_group with
    | Some (start, last, cursor)
      when now_ms - start < 1000 && now_ms - last < 500
           && cursor = t.cursor ->
        t.typing_group <- Some (start, now_ms, cursor)
    | _ ->
        finish_transaction t;
        t.backspace_group <- None;
        begin_transaction t;
        t.typing_group <- Some (now_ms, now_ms, t.cursor)

let note_typing_cursor t now_ms =
  match t.typing_group with
  | Some (start, _, _) ->
      t.typing_group <- Some (start, now_ms, t.cursor)
  | None -> ()

let delete_backward_now t =
  match t.selected_remote with
  | Some index ->
      direct_edit t (fun () ->
          t.remote_images <-
            List.filteri (fun i _ -> i <> index) t.remote_images;
          t.selected_remote <- None)
  | None ->
      if t.cursor > 0 then begin
        let prev = prev_boundary t.text t.cursor in
        (* atomic element ending at cursor deletes whole *)
        let a =
          match
            List.find_opt
              (fun e ->
                e.estart < t.cursor && t.cursor <= e.eend
                && e.estart < prev)
              t.elements
          with
          | Some e -> e.estart
          | None -> prev
        in
        delete_range t a t.cursor;
        t.cursor <- a
      end

let delete_forward_now t =
  match t.selected_remote with
  | Some index ->
      direct_edit t (fun () ->
          t.remote_images <-
            List.filteri (fun i _ -> i <> index) t.remote_images;
          t.selected_remote <- None)
  | None ->
      if t.cursor < String.length t.text then begin
        let nxt = next_boundary t.text t.cursor in
        let b =
          match
            List.find_opt
              (fun e ->
                e.estart <= t.cursor && t.cursor < e.eend)
              t.elements
          with
          | Some e ->
              (* deleting from inside an atomic element
                 removes the whole element *)
              t.cursor <- e.estart;
              e.eend
          | None -> nxt
        in
        let was_literal = t.literal_slash && t.cursor = 0 in
        delete_range t t.cursor b;
        if was_literal then t.literal_slash <- false
      end

let cancel_vim_search t =
  if t.search_query <> None then begin
    t.search_query <- None;
    t.operator <- None;
    discard_recording t;
    finish_transaction t;
    true
  end
  else false

let apply_operator t op a b =
  let a, b = if a <= b then (a, b) else (b, a) in
  match op with
  | "y" ->
      yank_range t a b false;
      t.cursor <- a;
      t.operator <- None;
      discard_recording t;
      finish_transaction t
  | "d" ->
      delete_operator_range t a b;
      t.operator <- None;
      finish_transaction t
  | "c" ->
      delete_operator_range t a b;
      t.cursor <- a;
      t.operator <- None;
      t.mode <- Insert
  | _ -> t.operator <- None

let confirm_search t =
  match t.search_query with
  | None -> ()
  | Some (dir, query) ->
      t.search_query <- None;
      t.search_pattern <- Some (dir, query);
      (match search_target t.text t.cursor dir query with
       | None ->
           if t.operator <> None then begin
             t.operator <- None;
             discard_recording t;
             finish_transaction t
           end
       | Some target -> (
           match t.operator with
           | Some op -> apply_operator t op t.cursor target
           | None ->
               t.cursor <- target;
               discard_recording t));
      sync_popups t

let rec handle_key t ~now_ms ev =
  let result = handle_key_internal t ~now_ms ev in
  (match t.recording with
   | Some events when not !replaying ->
       t.recording <- Some (events @ [ ev ])
   | _ -> ());
  maybe_finish_recording t;
  result

and handle_key_internal t ~now_ms ev =
  (* bare count expiry: ten seconds from last digit *)
  (match t.count with
   | Some _ when now_ms - t.count_ms >= 10_000 -> t.count <- None
   | _ -> ());
  if t.history_search <> None then begin
    match ev.code with
    | Esc ->
        cancel_history_search t;
        No_result
    | Enter ->
        accept_history_search t;
        No_result
    | Backspace -> (
        match t.history_search with
        | Some hs ->
            let q = hs.hs_query in
            if q <> "" then
              history_search_set_query t
                (String.sub q 0 (prev_boundary q (String.length q)));
            No_result
        | None -> No_result)
    | Char ch when not ev.ctrl && not ev.alt -> (
        match t.history_search with
        | Some hs ->
            history_search_set_query t (hs.hs_query ^ ch);
            No_result
        | None -> No_result)
    | _ -> No_result
  end
  else if t.search_query <> None then begin
    match ev.code with
    | Enter ->
        confirm_search t;
        No_result
    | Esc ->
        let _ = cancel_vim_search t in
        No_result
    | Backspace -> (
        match t.search_query with
        | Some (dir, q) when q <> "" ->
            t.search_query <-
              Some
                (dir, String.sub q 0 (prev_boundary q (String.length q)));
            No_result
        | _ -> No_result)
    | Char ch when not ev.ctrl && not ev.alt -> (
        match t.search_query with
        | Some (dir, q) ->
            t.search_query <- Some (dir, q ^ ch);
            No_result
        | None -> No_result)
    | _ -> No_result
  end
  else if
    (* configured submit binding wins over popup/vim *)
    bound ev t.bind_submit && ev <> Codex_composer_edit_completion_state.ev Enter
  then begin
    let _ = flush_held_char t in
    finish_typing_groups t;
    submit t ~queue:false
  end
  else if
    (* modified queue binding dispatches despite burst *)
    bound ev t.bind_queue && ev <> Codex_composer_edit_completion_state.ev Tab
  then begin
    let _ = flush_held_char t in
    let _ = flush_burst_buffer t in
    finish_typing_groups t;
    submit t ~queue:true
  end
  else if t.vim_enabled && t.mode = Normal then
    handle_vim_normal t ~now_ms ev
  else
    handle_insert_key t ~now_ms ev

and handle_insert_key t ~now_ms ev =
  let in_vim_insert = t.vim_enabled in
  match ev.code with
  | Esc when in_vim_insert ->
      if t.popup <> No_popup then begin
        dismiss_popup t;
        No_result
      end
      else begin
        t.mode <- Normal;
        if t.cursor > line_start t.text t.cursor then
          t.cursor <- prev_boundary t.text t.cursor;
        clamp_normal_cursor t;
        finish_transaction t;
        sync_popups t;
        No_result
      end
  | Char "r" when ev.ctrl && bound ev t.bind_history_search ->
      begin_history_search t;
      No_result
  | Char "k" when ev.ctrl ->
      (* kill to end of line into the kill ring *)
      begin_typing t now_ms;
      let e = line_end t.text t.cursor in
      t.kill_ring <-
        String.sub t.text t.cursor (e - t.cursor);
      delete_range t t.cursor e;
      finish_typing_groups t;
      sync_popups t;
      No_result
  | Char "y" when ev.ctrl ->
      begin_typing t now_ms;
      if t.vim_enabled && t.mode = Replace then begin
        let pos = t.cursor in
        let overwrite =
          min (String.length t.kill_ring)
            (String.length t.text - pos)
        in
        let overwritten = String.sub t.text pos overwrite in
        t.replace_stack <-
          t.replace_stack
          @ [ (pos, overwritten, String.length t.kill_ring) ];
        t.cursor <-
          replace_range t pos (pos + overwrite) t.kill_ring
      end
      else begin
        let pos = t.cursor in
        t.cursor <- insert_at t pos t.kill_ring;
        note_inserted_text t pos t.kill_ring
      end;
      note_typing_cursor t now_ms;
      sync_popups t;
      No_result
  | Char "u" when ev.ctrl ->
      begin_typing t now_ms;
      let start = line_start t.text t.cursor in
      t.kill_ring <-
        String.sub t.text start (t.cursor - start);
      delete_range t start t.cursor;
      t.cursor <- start;
      finish_typing_groups t;
      sync_popups t;
      No_result
  | Char "h" when ev.ctrl ->
      handle_insert_key t ~now_ms (Codex_composer_edit_completion_state.ev Backspace)
  | Char ch when not ev.ctrl && not ev.alt ->
      handle_plain_char t ~now_ms ch
  | Enter ->
      if in_vim_insert && t.mode = Replace then begin
        finish_typing_groups t;
        submit t ~queue:false
      end
      else if in_vim_insert then begin
        begin_typing t now_ms;
        insert_char_now t "\n";
        note_typing_cursor t now_ms;
        No_result
      end
      else if handle_paste_enter t now_ms then No_result
      else begin
        let _ = flush_held_char t in
        finish_typing_groups t;
        submit t ~queue:false
      end
  | Tab -> handle_tab t ~now_ms
  | Backspace ->
      let _ = flush_held_char t in
      if t.vim_enabled && t.mode = Replace then begin
        match List.rev t.replace_stack with
        | (pos, overwritten, cur_len) :: rest_rev ->
            t.replace_stack <- List.rev rest_rev;
            let _ =
              replace_range t pos (pos + cur_len) overwritten
            in
            t.cursor <- pos;
            sync_popups t;
            No_result
        | [] ->
            begin_typing t now_ms;
            delete_backward_now t;
            finish_typing_groups t;
            sync_popups t;
            No_result
      end
      else begin
        (* grouped backspace *)
        if t.vim_enabled then begin
          if t.pending = None then begin_transaction t;
          delete_backward_now t
        end
        else if not t.undo_enabled then begin
          t.redo_stack <- [];
          delete_backward_now t
        end
        else begin
          (match t.backspace_group with
           | Some (last, cursor)
             when now_ms - last < 500 && cursor = t.cursor ->
               ()
           | _ ->
               finish_transaction t;
               t.typing_group <- None;
               begin_transaction t);
          delete_backward_now t;
          t.backspace_group <- Some (now_ms, t.cursor)
        end;
        sync_popups t;
        No_result
      end
  | Delete ->
      finish_typing_groups t;
      direct_edit t (fun () -> delete_forward_now t);
      sync_popups t;
      No_result
  | Left ->
      finish_typing_groups t;
      if t.cursor > 0 then
        t.cursor <- prev_boundary t.text t.cursor;
      No_result
  | Right ->
      finish_typing_groups t;
      if t.cursor < String.length t.text then
        t.cursor <- next_boundary t.text t.cursor;
      No_result
  | Home ->
      finish_typing_groups t;
      t.cursor <- line_start t.text t.cursor;
      No_result
  | End ->
      finish_typing_groups t;
      t.cursor <- line_end t.text t.cursor;
      No_result
  | Up -> (
      match t.popup with
      | Argument_popup ap ->
          t.popup <-
            Argument_popup
              {
                ap with
                ap_selected = max 0 (ap.ap_selected - 1);
              };
          No_result
      | Command_popup (candidates, selected) ->
          t.popup <-
            Command_popup (candidates, max 0 (selected - 1));
          No_result
      | No_popup ->
          if t.remote_images <> [] then
            t.selected_remote <- Some 0;
          No_result)
  | Down -> (
      match t.popup with
      | Argument_popup ap ->
          t.popup <-
            Argument_popup
              {
                ap with
                ap_selected =
                  min
                    (max 0 (List.length ap.ap_candidates - 1))
                    (ap.ap_selected + 1);
              };
          No_result
      | Command_popup (candidates, selected) ->
          t.popup <-
            Command_popup
              ( candidates,
                min (List.length candidates - 1) (selected + 1) );
          No_result
      | No_popup -> No_result)
  | Esc ->
      dismiss_popup t;
      No_result
  | F7 ->
      let _ = flush_held_char t in
      let _ = flush_burst_buffer t in
      if bound ev t.bind_composer_redo then begin
        let _ = step_undo t `Redo in
        sync_popups t;
        No_result
      end
      else if bound ev t.bind_composer_undo then begin
        let _ = step_undo t `Undo in
        sync_popups t;
        No_result
      end
      else No_result
  | _ -> No_result

and handle_plain_char t ~now_ms ch =
  let ascii = String.length ch = 1 && Char.code ch.[0] < 0x80 in
  if
    ascii && t.burst_buffer = None
    && (t.disable_paste_burst || t.popup <> No_popup
    || starts_with t.text "/"
    || (t.cursor = 0 && ch = "/")
    || t.last_plain_non_ascii)
  then begin
    begin_typing t now_ms;
    insert_char_now t ch;
    note_typing_cursor t now_ms;
    t.last_plain_non_ascii <- false;
    No_result
  end
  else if not ascii then begin
    t.last_plain_non_ascii <- true;
    (* non-ASCII never holds, but a third fast char
       retro-grabs the previous two into a paste burst
       (Replace mode: overwritten text is restored
       until the burst flushes) *)
    let consecutive =
      match t.recent_plain_ms with
      | Some prev when now_ms - prev <= 8 ->
          t.consecutive_plain + 1
      | _ -> 1
    in
    t.consecutive_plain <- consecutive;
    if
      consecutive >= 3 && not t.disable_paste_burst && t.vim_enabled && t.mode = Replace
      && t.burst_buffer = None
    then begin
      let rec pop_segments n acc =
        if n <= 0 then acc
        else
          match List.rev t.replace_stack with
          | (pos, overwritten, cur_len) :: rest_rev ->
              t.replace_stack <- List.rev rest_rev;
              let current =
                String.sub t.text pos cur_len
              in
              let _ =
                replace_range t pos (pos + cur_len) overwritten
              in
              t.cursor <- pos;
              pop_segments (n - 1) (current :: acc)
          | [] -> acc
      in
      let grabbed = pop_segments 2 [] in
      t.burst_buffer <-
        Some (String.concat "" grabbed ^ ch);
      t.burst_last_ms <- now_ms;
      t.burst_window_until <- now_ms + 120;
      on_plain_char_no_hold t now_ms;
      No_result
    end
    else begin
      begin_typing t now_ms;
      insert_char_now t ch;
      note_typing_cursor t now_ms;
      on_plain_char_no_hold t now_ms;
      No_result
    end
  end
  else
    match t.burst_buffer with
    | Some buffer ->
        t.burst_buffer <- Some (buffer ^ ch);
        t.burst_last_ms <- now_ms;
        t.burst_window_until <- now_ms + 120;
        No_result
    | None -> (
        match t.held_char with
        | Some held when now_ms - t.held_ms <= 8 ->
            (* detected paste: separate from preceding
               typing before buffering *)
            t.held_char <- None;
            finish_typing_groups t;
            t.burst_buffer <- Some (held ^ ch);
            t.burst_last_ms <- now_ms;
            t.burst_window_until <- now_ms + 120;
            No_result
        | Some _ ->
            let _ = flush_held_char t in
            begin_typing t now_ms;
            t.held_char <- Some ch;
            t.held_ms <- now_ms;
            No_result
        | None ->
            begin_typing t now_ms;
            t.held_char <- Some ch;
            t.held_ms <- now_ms;
            No_result)

and handle_tab t ~now_ms =
  if t.burst_buffer <> None then begin
    let _ = handle_paste_tab t now_ms in
    No_result
  end
  else
    match t.popup with
    | Argument_popup _ ->
        let _ = accept_argument t in
        No_result
    | Command_popup _ ->
        let _ = accept_command_completion t in
        No_result
    | No_popup ->
        if handle_paste_tab t now_ms then No_result
        else begin
          let _ = flush_held_char t in
          finish_typing_groups t;
          (* bare command with no popup submits *)
          submit t ~queue:t.task_running
        end

and handle_vim_normal t ~now_ms ev =
  let count = Option.value t.count ~default:1 in
  let take_count () =
    let c = count in
    t.count <- None;
    c
  in
  (* pending find / replace-char consume the next char *)
  match (t.pending_find, ev.code) with
  | Some dir, Char target when not ev.ctrl ->
      t.pending_find <- None;
      let c = take_count () in
      (match find_char_target t.text t.cursor dir target c with
       | None ->
           if t.operator <> None then begin
             t.operator <- None;
             discard_recording t;
             finish_transaction t
           end
           else discard_recording t
       | Some target_pos -> (
           match t.operator with
           | Some op ->
               let b =
                 if dir = "f" then
                   next_boundary t.text target_pos
                 else target_pos
               in
               apply_operator t op t.cursor b
           | None ->
               t.cursor <- target_pos;
               discard_recording t));
      No_result
  | _ when t.pending_replace -> (
      match ev.code with
      | Char ch when not ev.ctrl ->
          t.pending_replace <- false;
          let c = take_count () in
          if t.cursor < String.length t.text then begin
            let pos = t.cursor in
            let end_pos =
              let rec go p k =
                if k <= 0 || p >= String.length t.text then p
                else go (next_boundary t.text p) (k - 1)
              in
              go pos c
            in
            let replacement =
              String.concat "" (List.init c (fun _ -> ch))
            in
            let _ = replace_range t pos end_pos replacement in
            note_inserted_text t pos replacement;
            t.cursor <- pos
          end;
          finish_transaction t;
          sync_popups t;
          No_result
      | _ ->
          t.pending_replace <- false;
          discard_recording t;
          finish_transaction t;
          No_result)
  | _ -> (
      match ev.code with
      | Char ch
        when (not ev.ctrl) && (not ev.alt)
             && String.length ch = 1
             && ch.[0] >= '0' && ch.[0] <= '9'
             && (t.count <> None || ch <> "0"
                || bound ev t.bind_line_start
                   && not (bound ev t.bind_repeat)) ->
          (* digits extend a bare count; a leading zero is
             line-start unless rebound *)
          if ch = "0" && t.count = None then begin
            discard_recording t;
            t.cursor <- line_start t.text t.cursor;
            No_result
          end
          else begin
            start_recording t;
            let digit = Char.code ch.[0] - Char.code '0' in
            t.count <-
              Some
                (match t.count with
                 | None -> digit
                 | Some c -> (c * 10) + digit);
            t.count_ms <- now_ms;
            No_result
          end
      | Char "r" when ev.ctrl && t.operator <> None ->
          (* history search opens over a pending operator;
             the stored draft keeps the operator state *)
          begin_history_search t;
          No_result
      | _ when t.operator <> None -> (
          (* operator motion; configured motions win over
             undo/redo bindings *)
          let op = Option.get t.operator in
          match ev.code with
          | Char _ when bound ev t.bind_word_forward ->
              let c = take_count () in
              let target =
                if op = "c" then
                  word_end_target t.text t.cursor c
                else word_forward_target t.text t.cursor c
              in
              apply_operator t op t.cursor target;
              No_result
          | Char ("d" | "c" | "y") when ev.code = Char op ->
              let c = take_count () in
              let a, b, _trailing = linewise_range t c in
              if op = "y" then begin
                let start = line_start t.text t.cursor in
                let e =
                  let rec go pos k =
                    let le = line_end t.text pos in
                    if k <= 1 then le
                    else if le < String.length t.text then
                      go (le + 1) (k - 1)
                    else le
                  in
                  go start c
                in
                yank_range t start e true;
                t.operator <- None;
                discard_recording t;
                finish_transaction t
              end
              else begin
                let start = line_start t.text t.cursor in
                let e =
                  let rec go pos k =
                    let le = line_end t.text pos in
                    if k <= 1 then le
                    else if le < String.length t.text then
                      go (le + 1) (k - 1)
                    else le
                  in
                  go start c
                in
                yank_range t start e true;
                delete_range t a b;
                t.cursor <- line_start t.text a;
                clamp_normal_cursor t;
                t.operator <- None;
                if op = "c" then t.mode <- Insert
                else finish_transaction t
              end;
              No_result
          | Char ("f" | "F") ->
              t.pending_find <-
                Some (match ev.code with Char c -> c | _ -> "f");
              No_result
          | Char ("/" | "?") ->
              t.search_query <-
                Some ((match ev.code with Char c -> c | _ -> "/"), "");
              No_result
          | Char "$" ->
              let _ = take_count () in
              apply_operator t op t.cursor
                (line_end t.text t.cursor);
              No_result
          | Esc ->
              t.operator <- None;
              t.count <- None;
              discard_recording t;
              finish_transaction t;
              No_result
          | _ ->
              t.operator <- None;
              t.count <- None;
              discard_recording t;
              finish_transaction t;
              No_result)
      | _ when bound ev t.bind_repeat && t.count = None -> (
          match t.last_change with
          | None -> No_result
          | Some events ->
              replaying := true;
              (* a recorded paste burst replays as the
                 paste itself, not a new burst detection *)
              let burst_was_disabled = t.disable_paste_burst in
              t.disable_paste_burst <- true;
              List.iter
                (fun e -> ignore (handle_key t ~now_ms e))
                events;
              t.disable_paste_burst <- burst_was_disabled;
              replaying := false;
              No_result)
      | _ when
          bound ev t.bind_vim_undo
          && (t.vim_undo_explicit
             || not t.history_search_explicit
             || not (bound ev t.bind_history_search)) ->
          let _ = take_count () in
          discard_recording t;
          let _ = step_undo t `Undo in
          t.mode <- Normal;
          sync_popups t;
          No_result
      | _ when
          bound ev t.bind_vim_redo
          && (t.vim_redo_explicit
             || not t.history_search_explicit
             || not (bound ev t.bind_history_search)) ->
          let _ = take_count () in
          discard_recording t;
          let _ = step_undo t `Redo in
          t.mode <- Normal;
          sync_popups t;
          No_result
      | Char "r" when ev.ctrl && bound ev t.bind_history_search ->
          (* redo unbound: ctrl-r searches history *)
          discard_recording t;
          begin_history_search t;
          No_result
      | Char ch when bound ev t.bind_history_search && ch = "u" ->
          discard_recording t;
          begin_history_search t;
          No_result
      | Char ("d" | "c" | "y") when not ev.ctrl ->
          start_recording t;
          begin_transaction t;
          t.operator <-
            Some (match ev.code with Char c -> c | _ -> "d");
          No_result
      | Char "D" ->
          start_recording t;
          begin_transaction t;
          let c = take_count () in
          let _ = c in
          delete_operator_range t t.cursor
            (line_end t.text t.cursor);
          finish_transaction t;
          No_result
      | Char "x" when not ev.ctrl ->
          start_recording t;
          begin_transaction t;
          let c = take_count () in
          for _ = 1 to c do
            if t.cursor < String.length t.text then
              delete_forward_now t
          done;
          clamp_normal_cursor t;
          finish_transaction t;
          sync_popups t;
          No_result
      | Char "~" ->
          start_recording t;
          begin_transaction t;
          t.keep_step <- true;
          let c = take_count () in
          for _ = 1 to c do
            match char_at t.text t.cursor with
            | Some ch ->
                let toggled =
                  if ch >= "a" && ch <= "z" then
                    String.uppercase_ascii ch
                  else if ch >= "A" && ch <= "Z" then
                    String.lowercase_ascii ch
                  else ch
                in
                let nxt = next_boundary t.text t.cursor in
                let _ =
                  replace_range t t.cursor nxt toggled
                in
                t.cursor <- nxt
            | None -> ()
          done;
          clamp_normal_cursor t;
          finish_transaction t;
          No_result
      | Char "r" when not ev.ctrl ->
          start_recording t;
          begin_transaction t;
          t.pending_replace <- true;
          No_result
      | Char "i" when not ev.ctrl ->
          start_recording t;
          begin_transaction t;
          let _ = take_count () in
          t.mode <- Insert;
          No_result
      | Char "a" when not ev.ctrl ->
          start_recording t;
          begin_transaction t;
          let _ = take_count () in
          if t.cursor < String.length t.text then
            t.cursor <- next_boundary t.text t.cursor;
          t.mode <- Insert;
          No_result
      | Char "R" ->
          start_recording t;
          begin_transaction t;
          let _ = take_count () in
          t.mode <- Replace;
          t.replace_stack <- [];
          No_result
      | Char ("p" | "P") ->
          start_recording t;
          begin_transaction t;
          let _ = take_count () in
          put_register t ~before:(ev.code = Char "P");
          finish_transaction t;
          sync_popups t;
          No_result
      | Char "!" when t.text = "" ->
          start_recording t;
          begin_transaction t;
          t.cursor <- insert_at t 0 "!";
          prepare_shell_prefix t;
          t.mode <- Insert;
          No_result
      | Char ("f" | "F") ->
          t.pending_find <-
            Some (match ev.code with Char c -> c | _ -> "f");
          No_result
      | Char ("/" | "?") ->
          t.search_query <-
            Some ((match ev.code with Char c -> c | _ -> "/"), "");
          No_result
      | Char ("n" | "N") -> (
          let _ = take_count () in
          discard_recording t;
          match t.search_pattern with
          | None -> No_result
          | Some (dir, pattern) ->
              let dir =
                if ev.code = Char "N" then
                  if dir = "/" then "?" else "/"
                else dir
              in
              (match search_target t.text t.cursor dir pattern with
               | Some target -> t.cursor <- target
               | None -> ());
              No_result)
      | Char "g" ->
          if t.pending_g then begin
            t.pending_g <- false;
            let _ = take_count () in
            discard_recording t;
            t.cursor <- 0;
            No_result
          end
          else begin
            t.pending_g <- true;
            No_result
          end
      | Char "G" ->
          let _ = take_count () in
          discard_recording t;
          t.cursor <-
            line_start t.text (String.length t.text);
          clamp_normal_cursor t;
          No_result
      | Char _ when bound ev t.bind_word_forward ->
          let c = take_count () in
          discard_recording t;
          t.cursor <- word_forward_target t.text t.cursor c;
          clamp_normal_cursor t;
          No_result
      | Char "b" ->
          let c = take_count () in
          discard_recording t;
          t.cursor <- word_back_target t.text t.cursor c;
          No_result
      | Char "e" ->
          let c = take_count () in
          discard_recording t;
          t.cursor <-
            prev_boundary t.text
              (word_end_target t.text t.cursor c);
          No_result
      | Char "h" ->
          let c = take_count () in
          discard_recording t;
          for _ = 1 to c do
            if t.cursor > line_start t.text t.cursor then
              t.cursor <- prev_boundary t.text t.cursor
          done;
          No_result
      | Char "l" ->
          let c = take_count () in
          discard_recording t;
          for _ = 1 to c do
            if t.cursor < line_end t.text t.cursor then
              t.cursor <- next_boundary t.text t.cursor
          done;
          clamp_normal_cursor t;
          No_result
      | Char "$" ->
          let _ = take_count () in
          discard_recording t;
          let e = line_end t.text t.cursor in
          t.cursor <- if e > 0 then prev_boundary t.text e else 0;
          No_result
      | Char ch when bound ev t.bind_line_start && ch = "0" ->
          discard_recording t;
          t.cursor <- line_start t.text t.cursor;
          No_result
      | Backspace ->
          t.count <- None;
          if t.bash_mode then begin
            start_recording t;
            begin_transaction t;
            if starts_with t.text "!" then
              delete_range t 0 1;
            t.bash_mode <- false;
            t.cursor <- 0;
            finish_transaction t;
            No_result
          end
          else if t.selected_remote <> None then begin
            delete_backward_now t;
            No_result
          end
          else No_result
      | Delete ->
          if t.selected_remote <> None then begin
            delete_forward_now t;
            No_result
          end
          else begin
            start_recording t;
            begin_transaction t;
            delete_forward_now t;
            clamp_normal_cursor t;
            finish_transaction t;
            No_result
          end
      | Up ->
          if t.remote_images <> [] then
            t.selected_remote <- Some 0;
          No_result
      | Tab -> handle_tab t ~now_ms
      | Enter ->
          finish_typing_groups t;
          submit t ~queue:false
      | Esc ->
          t.count <- None;
          t.operator <- None;
          t.pending_g <- false;
          dismiss_popup t;
          No_result
      | _ ->
          t.pending_g <- false;
          No_result)

let handle_restricted_key t ~now_ms ev =
  restricted_recovery := true;
  match ev.code with
  | Null -> No_result
  | Tab | Enter -> (
      match parse_slash_draft t with
      | Some (command, _cs, _ce, args_start, _has_sep)
        when command_available_unavailable command
             && not
                  (contains
                     (String.sub t.text args_start
                        (String.length t.text - args_start))
                     "\n") ->
          handle_key t ~now_ms ev
      | _ ->
          (match t.popup with
           | Argument_popup ap ->
               restricted_suppressed := Some ap.ap_identity
           | _ -> ());
          t.popup <- No_popup;
          No_result)
  | _ -> No_result

let handle_submission_with_time t ~should_queue now_ms =
  if (not should_queue) && handle_paste_enter t now_ms then
    No_result
  else begin
    let _ = flush_held_char t in
    finish_typing_groups t;
    submit t ~queue:should_queue
  end

let handle_input_basic_with_time t ~now_ms ev =
  handle_key t ~now_ms ev

let set_selection t selection = t.selection <- selection

let element_payloads t =
  List.filter_map (fun e -> e.payload) t.elements
