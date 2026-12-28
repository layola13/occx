(* Bottom-pane Vim key dispatch / session state
   (tui support round five B, 2026-12-27): insert
   and replace sessions with semantic dot-repeat
   recording, counted motions, remappable bindings
   with unbinding, search/find pending states and
   the composer/textarea public API.  Register and
   operator semantics live in
   Codex_bottom_pane_vim_register_state; wrapping in
   Codex_bottom_pane_wrap_state.  Registered
   unwired gap: the live composer/textarea loops do
   not yet delegate here; pins cover the decision
   surfaces, not PTY frames.  ococ overlap
   registered only; no replacement. *)

include Codex_bottom_pane_vim_register_state

(* ---- insert / replace actions ---- *)

let delete_backward_unit t =
  if t.cursor <= 0 then false
  else
    match unit_before t t.cursor with
    | Some (s, _, _) ->
        delete_range_raw t s t.cursor;
        t.cursor <- s;
        true
    | None -> false

let delete_forward_unit t =
  if t.cursor >= String.length t.text then false
  else
    let _, stop, _ = unit_at t t.cursor in
    delete_range_raw t t.cursor stop;
    true

let delete_word_backward t =
  let ls = line_start t.text t.cursor in
  let rec skip_space p =
    match unit_before t p with
    | Some (s, _, 0) when s >= ls -> skip_space s
    | _ -> p
  in
  let stop = skip_space t.cursor in
  match unit_before t stop with
  | Some (_, _, cls) when stop > ls ->
      let rec skip p =
        match unit_before t p with
        | Some (s, _, c) when c = cls && s >= ls -> skip s
        | _ -> p
      in
      let start = skip stop in
      delete_range_raw t start t.cursor;
      t.cursor <- start;
      true
  | _ -> false

let execute_insert_action t = function
  | IText s ->
      insert_text_at t t.cursor s;
      t.cursor <- t.cursor + String.length s;
      s <> ""
  | ICtrlY reg ->
      if reg.rtext = "" && not reg.rlinewise then false
      else begin
        let content =
          if reg.rlinewise then register_content reg
          else reg.rtext
        in
        let len =
          insert_register_at t t.cursor
            { reg with rtext = content }
        in
        t.cursor <- t.cursor + len;
        len > 0
      end
  | IBackspace -> delete_backward_unit t
  | IDeleteForward -> delete_forward_unit t
  | IDeleteWordBackward -> delete_word_backward t
  | IDeleteWordForward ->
      let target = word_forward_target t t.cursor 1 in
      let le = line_end t.text t.cursor in
      let stop = min target le in
      if stop > t.cursor then begin
        delete_range_raw t t.cursor stop;
        true
      end
      else false
  | IKillLineStart ->
      let ls = line_start t.text t.cursor in
      if t.cursor > ls then begin
        delete_range_raw t ls t.cursor;
        t.cursor <- ls;
        true
      end
      else false
  | IKillLineEnd ->
      let le = line_end t.text t.cursor in
      if le > t.cursor then begin
        delete_range_raw t t.cursor le;
        true
      end
      else false
  | IKillLine ->
      let ls = line_start t.text t.cursor in
      let le = line_end t.text t.cursor in
      if le > ls then begin
        delete_range_raw t ls le;
        t.cursor <- ls;
        true
      end
      else false
  | ILeft ->
      (match unit_before t t.cursor with
       | Some (s, _, _) -> t.cursor <- s
       | None -> ());
      false
  | IRight ->
      if t.cursor < String.length t.text then begin
        let _, stop, _ = unit_at t t.cursor in
        t.cursor <- stop
      end;
      false
  | IHome ->
      t.cursor <- line_start t.text t.cursor;
      false

let record_insert_action t action effective =
  match t.insert_recording with
  | Some (entry, actions, prefix) ->
      let keep =
        match action with
        | IText s -> s <> ""
        | ICtrlY _ -> true
        | ILeft | IRight | IHome -> true
        | _ -> effective
      in
      if keep then
        t.insert_recording <-
          Some (entry, actions @ [ action ], prefix)
  | None -> ()

let do_insert_action t action =
  let effective = execute_insert_action t action in
  record_insert_action t action effective;
  effective

(* Replace-mode typing: overwrite the next plain
   grapheme, skipping atomic elements; append at
   line end. *)
let replace_type t s =
  if s = "\n" then begin
    insert_text_at t t.cursor s;
    t.replace_stack <-
      (t.cursor, "", 1) :: t.replace_stack;
    t.cursor <- t.cursor + 1
  end
  else
  let rec find_plain pos =
    if pos >= String.length t.text then pos
    else
      match element_at t pos with
      | Some e -> find_plain e.eend
      | None -> pos
  in
  let pos = find_plain t.cursor in
  let le = line_end t.text pos in
  if pos < le then begin
    let j = grapheme_next t.text pos in
    let overwritten = String.sub t.text pos (j - pos) in
    delete_range_raw t pos j;
    insert_text_at t pos s;
    t.replace_stack <-
      (pos, overwritten, String.length s) :: t.replace_stack;
    t.cursor <- pos + String.length s
  end
  else begin
    insert_text_at t pos s;
    t.replace_stack <-
      (pos, "", String.length s) :: t.replace_stack;
    t.cursor <- pos + String.length s
  end

let replace_yank t reg =
  if reg.rtext = "" && not reg.rlinewise then false
  else begin
    (* plain segments overwrite grapheme for grapheme;
       rich elements insert without overwriting and
       recover atomically *)
    let sorted =
      List.sort (fun (a, _, _) (b, _, _) -> compare a b)
        reg.relements
    in
    let rec go offset = function
      | [] ->
          let plain =
            String.sub reg.rtext offset
              (String.length reg.rtext - offset)
          in
          if plain <> "" then begin
            let pos = t.cursor in
            let rec overwrite p gs =
              match gs with
              | [] -> p
              | g :: rest ->
                  let rec find_plain q =
                    match element_at t q with
                    | Some e -> find_plain e.eend
                    | None -> q
                  in
                  let q = find_plain p in
                  let le = line_end t.text q in
                  if q < le then begin
                    let j = grapheme_next t.text q in
                    delete_range_raw t q j;
                    insert_text_at t q g;
                    overwrite (q + String.length g) rest
                  end
                  else begin
                    insert_text_at t q g;
                    overwrite (q + String.length g) rest
                  end
            in
            let overwritten =
              let le = line_end t.text pos in
              let stop =
                min le
                  (forward_graphemes t pos
                     (List.length (graphemes plain)))
              in
              String.sub t.text pos (stop - pos)
            in
            let end_pos = overwrite pos (graphemes plain) in
            t.replace_stack <-
              (pos, overwritten, end_pos - pos)
              :: t.replace_stack;
            t.cursor <- end_pos
          end
      | (off, len, kind) :: rest ->
          if off > offset then
            go_plain offset off;
          let label =
            fresh_label t [] kind (String.sub reg.rtext off len)
          in
          let pos = t.cursor in
          insert_text_at t pos label;
          t.elements <-
            { id = fresh_id t; estart = pos;
              eend = pos + String.length label; ekind = kind }
            :: t.elements;
          sort_elements t;
          t.replace_stack <-
            (pos, "", String.length label) :: t.replace_stack;
          t.cursor <- pos + String.length label;
          go (off + len) rest
    and go_plain offset upto =
      let plain = String.sub reg.rtext offset (upto - offset) in
      if plain <> "" then begin
        let single =
          { reg with rtext = plain; relements = [] }
        in
        ignore (replace_yank_plain t single)
      end
    and replace_yank_plain t reg =
      let plain = reg.rtext in
      let pos = t.cursor in
      let le = line_end t.text pos in
      let stop =
        min le
          (forward_graphemes t pos
             (List.length (graphemes plain)))
      in
      let overwritten = String.sub t.text pos (stop - pos) in
      delete_range_raw t pos stop;
      insert_text_at t pos plain;
      t.replace_stack <-
        (pos, overwritten, String.length plain)
        :: t.replace_stack;
      t.cursor <- pos + String.length plain;
      true
    in
    go 0 sorted;
    true
  end

let replace_backspace t =
  match t.replace_stack with
  | (pos, overwritten, inserted_len) :: rest
    when t.cursor >= pos + inserted_len ->
      delete_range_raw t pos (pos + inserted_len);
      insert_text_at t pos overwritten;
      (* cursor returns left over any atomic elements
         the replace typing skipped *)
      let rec left_over_elements p =
        match
          List.find_opt (fun e -> e.eend = p) t.elements
        with
        | Some e -> left_over_elements e.estart
        | None -> p
      in
      t.cursor <- left_over_elements pos;
      t.replace_stack <- rest;
      true
  | _ -> delete_backward_unit t

let execute_replace_action t = function
  | RText s ->
      List.iter (fun g -> replace_type t g) (graphemes s);
      s <> ""
  | RCtrlY reg -> replace_yank t reg
  | RBackspace -> replace_backspace t

let record_replace_action t action =
  match t.replace_recording with
  | Some actions ->
      t.replace_recording <- Some (actions @ [ action ])
  | None -> ()

(* ---- sessions, dot repeat, undo ---- *)

let enter_insert t entry =
  begin_transaction t;
  (match entry with
   | EInsert -> ()
   | EAppend ->
       let le = line_end t.text t.cursor in
       if t.cursor < le then begin
         let _, stop, _ = unit_at t t.cursor in
         t.cursor <- min stop le
       end
   | ELineEnd -> t.cursor <- line_end t.text t.cursor
   | EFirstNonBlank ->
       let ls = line_start t.text t.cursor in
       let le = line_end t.text t.cursor in
       t.cursor <- first_nonblank t.text ls le
   | EOpenBelow ->
       let le = line_end t.text t.cursor in
       insert_text_at t le "\n";
       t.cursor <- le + 1
   | EOpenAbove ->
       let ls = line_start t.text t.cursor in
       insert_text_at t ls "\n";
       t.cursor <- ls);
  t.mode <- Insert;
  t.insert_recording <- Some (entry, [], None)

let finish_insert_session t =
  (match t.insert_recording with
   | Some (entry, actions, prefix) ->
       let effective =
         List.exists
           (function
             | IText s -> s <> ""
             | ICtrlY reg -> reg.rtext <> "" || reg.rlinewise
             | IBackspace | IDeleteForward
             | IDeleteWordBackward | IDeleteWordForward
             | IKillLineStart | IKillLineEnd | IKillLine ->
                 true
             | ILeft | IRight | IHome -> false)
           actions
       in
       (match prefix with
        | Some (op, motion, count) ->
            t.last_change <-
              Some [ AChangeSession (op, motion, count, actions) ]
        | None ->
            if effective then
              t.last_change <-
                Some [ AInsertSession (entry, actions) ])
   | None -> ());
  t.insert_recording <- None;
  end_transaction t;
  t.mode <- Normal;
  (* escape moves left one grapheme, staying on the
     line and off element interiors *)
  let ls = line_start t.text t.cursor in
  if t.cursor > ls then
    match unit_before t t.cursor with
    | Some (s, _, _) -> t.cursor <- max s ls
    | None -> ()

let enter_replace t =
  begin_transaction t;
  t.mode <- Replace;
  t.replace_recording <- Some [];
  t.replace_stack <- []

let finish_replace_session t =
  (match t.replace_recording with
   | Some actions ->
       let effective =
         List.exists
           (function
             | RText s -> s <> ""
             | RCtrlY reg -> reg.rtext <> ""
             | RBackspace -> false)
           actions
       in
       if effective then
         t.last_change <- Some [ AReplaceSession actions ]
   | None -> ());
  t.replace_recording <- None;
  t.replace_stack <- [];
  end_transaction t;
  t.mode <- Normal;
  let ls = line_start t.text t.cursor in
  if t.cursor > ls then
    match unit_before t t.cursor with
    | Some (s, _, _) -> t.cursor <- max s ls
    | None -> ()

let toggle_cp cp =
  let pairs =
    [ (0xdf, 0x1e9e); (0x1e9e, 0xdf);
      (0x1f80, 0x1f88); (0x1f88, 0x1f80);
      (0x1fb3, 0x1fbc); (0x1fbc, 0x1fb3);
      (0x1f90, 0x1f98); (0x1f98, 0x1f90);
      (0x1fa0, 0x1fa8); (0x1fa8, 0x1fa0);
      (0x1fc3, 0x1fcc); (0x1fcc, 0x1fc3);
      (0x1ff3, 0x1ffc); (0x1ffc, 0x1ff3) ]
  in
  match List.assoc_opt cp pairs with
  | Some v -> v
  | None ->
      if cp >= 0x61 && cp <= 0x7a then cp - 0x20
      else if cp >= 0x41 && cp <= 0x5a then cp + 0x20
      else if cp >= 0xe0 && cp <= 0xfe && cp <> 0xf7 then
        cp - 0x20
      else if cp >= 0xc0 && cp <= 0xde && cp <> 0xd7 then
        cp + 0x20
      else if cp >= 0x3b1 && cp <= 0x3c9 then cp - 0x20
      else if cp >= 0x391 && cp <= 0x3a9 then cp + 0x20
      else cp

let encode_cp cp =
  let buf = Buffer.create 4 in
  if cp < 0x80 then Buffer.add_char buf (Char.chr cp)
  else if cp < 0x800 then begin
    Buffer.add_char buf (Char.chr (0xc0 lor (cp lsr 6)));
    Buffer.add_char buf (Char.chr (0x80 lor (cp land 0x3f)))
  end
  else if cp < 0x10000 then begin
    Buffer.add_char buf (Char.chr (0xe0 lor (cp lsr 12)));
    Buffer.add_char buf
      (Char.chr (0x80 lor ((cp lsr 6) land 0x3f)));
    Buffer.add_char buf (Char.chr (0x80 lor (cp land 0x3f)))
  end
  else begin
    Buffer.add_char buf (Char.chr (0xf0 lor (cp lsr 18)));
    Buffer.add_char buf
      (Char.chr (0x80 lor ((cp lsr 12) land 0x3f)));
    Buffer.add_char buf
      (Char.chr (0x80 lor ((cp lsr 6) land 0x3f)));
    Buffer.add_char buf (Char.chr (0x80 lor (cp land 0x3f)))
  end;
  Buffer.contents buf

let toggle_case_grapheme g =
  match codepoints g with
  | (cp, _) :: rest ->
      encode_cp (toggle_cp cp)
      ^ String.concat "" (List.map snd rest)
  | [] -> g

let do_toggle_case t count =
  let le =
    let e = line_end t.text t.cursor in
    if e > 0 && t.text.[e - 1] = '\r' then e - 1 else e
  in
  let rec go pos k last =
    if k <= 0 || pos >= le then last
    else
      match element_at t pos with
      | Some e -> go e.eend k last
      | None ->
          let j = grapheme_next t.text pos in
          let g = String.sub t.text pos (j - pos) in
          let g' = toggle_case_grapheme g in
          delete_range_raw t pos j;
          insert_text_at t pos g';
          go (pos + String.length g') (k - 1) (Some pos)
  in
  match go t.cursor count None with
  | Some pos ->
      let j = grapheme_next t.text pos in
      ignore le;
      t.cursor <-
        (if
           j < String.length t.text
           && t.text.[j] <> '\n' && t.text.[j] <> '\r'
         then j
         else pos);
      true
  | None -> false

let do_delete_char t count =
  let le = line_end t.text t.cursor in
  let stop = forward_graphemes t t.cursor count in
  if stop <= t.cursor || t.cursor >= le then false
  else begin
    set_register t (capture_range t t.cursor stop false);
    delete_range_raw t t.cursor stop;
    clamp_normal_cursor t;
    true
  end

let do_delete_char_backward t count =
  let ls = line_start t.text t.cursor in
  let start = backward_graphemes t t.cursor count in
  if start >= t.cursor || t.cursor <= ls then false
  else begin
    set_register t (capture_range t start t.cursor false);
    delete_range_raw t start t.cursor;
    t.cursor <- start;
    clamp_normal_cursor t;
    true
  end

let execute_action t = function
  | AOperator (op, motion, count) ->
      let valid, changed = apply_operator t op motion count in
      valid && changed
  | ADeleteChar count -> do_delete_char t count
  | ADeleteCharBackward count ->
      do_delete_char_backward t count
  | AToggleCase count -> do_toggle_case t count
  | AReplaceChar ch ->
      if t.cursor < line_end t.text t.cursor
         && element_at t t.cursor = None
      then begin
        let j = grapheme_next t.text t.cursor in
        delete_range_raw t t.cursor j;
        insert_text_at t t.cursor ch;
        if ch = "\n" then t.cursor <- t.cursor + 1;
        true
      end
      else false
  | APaste before -> paste_register t before
  | AInsertSession (entry, actions) ->
      (match entry with
       | EAppend ->
           let le = line_end t.text t.cursor in
           if t.cursor < le then begin
             let _, stop, _ = unit_at t t.cursor in
             t.cursor <- min stop le
           end
       | ELineEnd -> t.cursor <- line_end t.text t.cursor
       | EFirstNonBlank ->
           let ls = line_start t.text t.cursor in
           let le = line_end t.text t.cursor in
           t.cursor <- first_nonblank t.text ls le
       | EOpenBelow ->
           let le = line_end t.text t.cursor in
           insert_text_at t le "\n";
           t.cursor <- le + 1
       | EOpenAbove ->
           let ls = line_start t.text t.cursor in
           insert_text_at t ls "\n";
           t.cursor <- ls
       | EInsert -> ());
      List.iter
        (fun a -> ignore (execute_insert_action t a))
        actions;
      true
  | AReplaceSession actions ->
      t.replace_stack <- [];
      List.iter
        (fun a -> ignore (execute_replace_action t a))
        actions;
      t.replace_stack <- [];
      let ls = line_start t.text t.cursor in
      if t.cursor > ls then begin
        match unit_before t t.cursor with
        | Some (s, _, _) -> t.cursor <- max s ls
        | None -> ()
      end;
      true
  | AChangeSession (op, motion, count, actions) ->
      let valid, _ = apply_operator t op motion count in
      if not valid then false
      else begin
        List.iter
          (fun a -> ignore (execute_insert_action t a))
          actions;
        let ls = line_start t.text t.cursor in
        if t.cursor > ls then begin
          match unit_before t t.cursor with
          | Some (s, _, _) -> t.cursor <- max s ls
          | None -> ()
        end;
        true
      end

let action_has_rich_capture = function
  | AInsertSession (_, actions) ->
      List.exists
        (function
          | ICtrlY reg -> reg.relements <> []
          | _ -> false)
        actions
  | AReplaceSession actions ->
      List.exists
        (function
          | RCtrlY reg -> reg.relements <> []
          | _ -> false)
        actions
  | AChangeSession (_, _, _, actions) ->
      List.exists
        (function
          | ICtrlY reg -> reg.relements <> []
          | _ -> false)
        actions
  | _ -> false

let do_dot t count =
  t.selection <- None;
  match t.last_change with
  | None -> false
  | Some actions ->
      if
        count > 1
        && List.exists action_has_rich_capture actions
      then
        (* a count prefix never bypasses rich-register
           reconciliation *)
        false
      else begin
        begin_transaction t;
        (* Rich repeat reconciliation: replaying an
           insert/replace session whose captured rich
           register objects already live in the draft
           reuses those objects and replays only the
           plain edits, never duplicating payloads. *)
        let actions =
          List.map
            (function
              | AInsertSession (entry, acts)
                when List.exists
                       (function
                         | ICtrlY reg -> reg.relements <> []
                         | _ -> false)
                       acts
                     && t.elements <> [] ->
                  AInsertSession
                    ( entry,
                      List.filter
                        (function IText _ -> true | _ -> false)
                        acts )
              | AReplaceSession acts
                when List.exists
                       (function
                         | RCtrlY reg -> reg.relements <> []
                         | _ -> false)
                       acts
                     && t.elements <> [] ->
                  AReplaceSession
                    (List.filter
                       (function RText _ -> true | _ -> false)
                       acts)
              | a -> a)
            actions
        in
        (* an explicit count on dot replaces the
           recorded action count, vim-style *)
        let actions =
          if count > 1 then
            List.map
              (function
                | ADeleteChar _ -> ADeleteChar count
                | ADeleteCharBackward _ ->
                    ADeleteCharBackward count
                | AToggleCase _ -> AToggleCase count
                | AOperator (op, motion, _) ->
                    AOperator (op, motion, count)
                | AChangeSession (op, motion, _, acts) ->
                    AChangeSession (op, motion, count, acts)
                | a -> a)
              actions
          else actions
        in
        let changed =
          List.fold_left
            (fun acc a -> execute_action t a || acc)
            false actions
        in
        if count > 1 && changed then
          t.last_change <- Some actions;
        end_transaction t;
        true
      end

let do_undo t =
  match t.undo_stack with
  | [] -> false
  | s :: rest ->
      t.redo_stack <- take_snapshot t :: t.redo_stack;
      t.undo_stack <- rest;
      restore_snapshot t s;
      t.mode <- Normal;
      clamp_normal_cursor t;
      true

let do_redo t =
  match t.redo_stack with
  | [] -> false
  | s :: rest ->
      t.undo_stack <- take_snapshot t :: t.undo_stack;
      t.redo_stack <- rest;
      restore_snapshot t s;
      t.mode <- Normal;
      clamp_normal_cursor t;
      true

(* Run a single recorded change command. *)
let run_change t action =
  begin_transaction t;
  let changed = execute_action t action in
  end_transaction t;
  if changed then t.last_change <- Some [ action ];
  changed

(* ---- key dispatch ---- *)

let count_expired t =
  match t.count with
  | Some (_, last_ms) -> t.now_ms - last_ms >= 10_000
  | None -> true

let current_count t =
  if count_expired t then 1
  else match t.count with Some (v, _) -> v | None -> 1

let has_count t =
  match t.count with
  | Some _ -> not (count_expired t)
  | None -> false

let clear_pending t =
  t.count <- None;
  t.operator <- None;
  t.pending_find <- None;
  t.pending_g <- false;
  t.pending_replace <- false;
  t.search_prompt <- None

let is_operator_pending t =
  has_count t || t.operator <> None
  || t.pending_find <> None || t.pending_g
  || t.pending_replace || t.search_prompt <> None

let start_change_session t op motion count =
  let valid, _ = apply_operator t op motion count in
  if not valid then begin
    clear_pending t;
    false
  end
  else begin
    t.mode <- Insert;
    t.insert_recording <-
      Some (EInsert, [], Some (op, motion, count));
    clear_pending t;
    true
  end

let apply_operator_key t op motion motion_count =
  let op_count =
    match t.operator with Some (_, c) -> c | None -> 1
  in
  let count = min 999 (op_count * motion_count) in
  clear_pending t;
  if op = "c" then start_change_session t op motion count
  else if op = "y" then begin
    let valid, _ = apply_operator t op motion count in
    valid
  end
  else begin
    begin_transaction t;
    let valid, changed = apply_operator t op motion count in
    end_transaction t;
    if valid && changed then
      t.last_change <- Some [ AOperator (op, motion, count) ];
    valid
  end

let rec plain_motion t motion count =
  match motion with
  | MWordForward ->
      t.cursor <- word_forward_target t t.cursor count;
      clamp_normal_cursor t
  | MWordEnd ->
      t.cursor <- word_end_target t t.cursor count
  | MWordBack ->
      t.cursor <- word_back_target t t.cursor count
  | MLineEnd ->
      let lines = lines_of t.text in
      let idx = line_index_of t.text t.cursor in
      let target_idx =
        min (idx + count - 1) (List.length lines - 1)
      in
      let ls, le = List.nth lines target_idx in
      t.cursor <- le;
      if le > ls then begin
        match unit_before t le with
        | Some (s, _, _) -> t.cursor <- s
        | None -> ()
      end
  | MLineStart -> t.cursor <- line_start t.text t.cursor
  | MFirstNonBlank ->
      let ls = line_start t.text t.cursor in
      let le = line_end t.text t.cursor in
      t.cursor <- first_nonblank t.text ls le;
      clamp_normal_cursor t
  | MLeft ->
      t.cursor <- backward_graphemes t t.cursor count
  | MRight ->
      let le = line_end t.text t.cursor in
      let stop = forward_graphemes t t.cursor count in
      t.cursor <- min stop le;
      if t.cursor >= le && le > line_start t.text t.cursor then begin
        match unit_before t le with
        | Some (s, _, _) -> t.cursor <- s
        | None -> ()
      end
  | MDown ->
      let lines = lines_of t.text in
      let idx = line_index_of t.text t.cursor in
      let target_idx = min (idx + count) (List.length lines - 1) in
      let ls, le = List.nth lines target_idx in
      let col =
        List.length
          (graphemes
             (String.sub t.text
                (line_start t.text t.cursor)
                (t.cursor - line_start t.text t.cursor)))
      in
      let rec go pos k =
        if k <= 0 || pos >= le then pos
        else go (grapheme_next t.text pos) (k - 1)
      in
      t.cursor <- go ls col;
      clamp_normal_cursor t
  | MUp ->
      let lines = lines_of t.text in
      let idx = line_index_of t.text t.cursor in
      let target_idx = max 0 (idx - count) in
      let ls, le = List.nth lines target_idx in
      let col =
        List.length
          (graphemes
             (String.sub t.text
                (line_start t.text t.cursor)
                (t.cursor - line_start t.text t.cursor)))
      in
      let rec go pos k =
        if k <= 0 || pos >= le then pos
        else go (grapheme_next t.text pos) (k - 1)
      in
      t.cursor <- go ls col;
      clamp_normal_cursor t
  | MBufferEnd ->
      let lines = lines_of t.text in
      let ls, le = List.nth lines (List.length lines - 1) in
      t.cursor <- first_nonblank t.text ls le;
      clamp_normal_cursor t
  | MBufferStart ->
      let ls, le = List.hd (lines_of t.text) in
      t.cursor <- first_nonblank t.text ls le;
      clamp_normal_cursor t
  | MLinewiseSelf -> ()
  | MFind (kind, target) ->
      (match find_target t kind target count with
       | Some p -> t.cursor <- p
       | None -> ())
  | MSearch (dir, pattern) ->
      (match search_target t dir pattern with
       | Some (p, _) ->
           let cp_len s =
             String.length (snd (List.hd (codepoints s)))
           in
           let first =
             cp_len
               (String.sub t.text p
                  (grapheme_next t.text p - p))
           in
           t.cursor <-
             (if
                p + first < grapheme_next t.text p
                && String.length pattern > cp_len pattern
              then p + first
              else p)
       | None -> ());
      clamp_normal_cursor t
  | MSearchNext reverse ->
      (match t.last_search with
       | Some (dir, pattern) ->
           let dir =
             if reverse then (if dir = "/" then "?" else "/")
             else dir
           in
           plain_motion t (MSearch (dir, pattern)) count
       | None -> ())

let motion_of_char t ch =
  (* operator-context motion keys, honoring remaps *)
  if bound_to t "motion_word_forward" (Char ch) then
    Some MWordForward
  else if bound_to t "motion_find_forward" (Char ch) then
    Some (MFind ("f", ""))
  else if bound_to t "motion_till_forward" (Char ch) then
    Some (MFind ("t", ""))
  else
    match ch with
    | "w" when binding t "motion_word_forward" = Some "w" ->
        Some MWordForward
    | "e" -> Some MWordEnd
    | "b" -> Some MWordBack
    | "$" -> Some MLineEnd
    | "0" -> Some MLineStart
    | "^" -> Some MFirstNonBlank
    | "h" -> Some MLeft
    | "l" -> Some MRight
    | "j" -> Some MDown
    | "k" -> Some MUp
    | "G" -> Some MBufferEnd
    | "f" when binding t "motion_find_forward" = Some "f" ->
        Some (MFind ("f", ""))
    | "F" -> Some (MFind ("F", ""))
    | "t" when binding t "motion_till_forward" = Some "t" ->
        Some (MFind ("t", ""))
    | "T" -> Some (MFind ("T", ""))
    | "/" -> Some (MSearch ("/", ""))
    | "?" -> Some (MSearch ("?", ""))
    | "n" -> Some (MSearchNext false)
    | "N" -> Some (MSearchNext true)
    | _ -> None

let rec handle_normal_key t key =
  (* pending replace char *)
  if t.pending_replace then begin
    t.pending_replace <- false;
    match key with
    | Esc -> ()
    | Enter -> ignore (run_change t (AReplaceChar "\n"))
    | Char ch | ShiftChar ch ->
        let ch =
          match key with
          | ShiftChar c -> String.uppercase_ascii c
          | _ -> ch
        in
        ignore (run_change t (AReplaceChar ch))
    | _ -> ()
  end
  else if t.search_prompt <> None then begin
    let dir, query, op, op_count =
      match t.search_prompt with
      | Some v -> v
      | None -> ("/", "", None, 1)
    in
    match key with
    | Esc -> clear_pending t
    | Enter ->
        t.search_prompt <- None;
        if query <> "" then t.last_search <- Some (dir, query);
        (match op with
         | Some op ->
             t.operator <- Some (op, op_count);
             ignore
               (apply_operator_key t op
                  (MSearch (dir, query)) 1)
         | None ->
             plain_motion t (MSearch (dir, query)) 1);
        clear_pending t
    | Backspace ->
        let q =
          if query = "" then ""
          else
            String.sub query 0
              (grapheme_prev query (String.length query))
        in
        t.search_prompt <- Some (dir, q, op, op_count)
    | Char ch | ShiftChar ch ->
        let ch =
          match key with
          | ShiftChar c -> String.uppercase_ascii c
          | _ -> ch
        in
        t.search_prompt <- Some (dir, query ^ ch, op, op_count)
    | _ -> ()
  end
  else if t.pending_find <> None then begin
    let kind, op, op_count =
      match t.pending_find with
      | Some v -> v
      | None -> ("f", None, 1)
    in
    t.pending_find <- None;
    match key with
    | Esc -> clear_pending t
    | Char ch | ShiftChar ch ->
        let ch =
          match key with
          | ShiftChar c -> String.uppercase_ascii c
          | _ -> ch
        in
        (match op with
         | Some op ->
             t.operator <- Some (op, op_count);
             ignore
               (apply_operator_key t op (MFind (kind, ch)) 1)
         | None -> plain_motion t (MFind (kind, ch)) 1);
        clear_pending t
    | _ -> clear_pending t
  end
  else if t.pending_g then begin
    t.pending_g <- false;
    match key with
    | Char "g" ->
        (match t.operator with
         | Some (op, _) ->
             ignore (apply_operator_key t op MBufferStart 1)
         | None ->
             plain_motion t MBufferStart 1;
             clear_pending t)
    | _ -> clear_pending t
  end
  else
    match key with
    | Esc -> clear_pending t
    | Ctrl "r" ->
        clear_pending t;
        ignore (do_redo t)
    | Char ch | ShiftChar ch ->
        let ch =
          match key with
          | ShiftChar c when String.length c = 1
                              && c.[0] >= 'a' && c.[0] <= 'z' ->
              String.uppercase_ascii c
          | _ -> ch
        in
        handle_normal_char t ch key
    | FKey _ ->
        if bound_to t "enter_replace_mode" key then begin
          clear_pending t;
          enter_replace t
        end
        else clear_pending t
    | Left -> plain_motion t MLeft (current_count t); clear_pending t
    | Right -> plain_motion t MRight (current_count t); clear_pending t
    | Home -> plain_motion t MLineStart 1; clear_pending t
    | _ -> clear_pending t

and handle_normal_char t ch key =
  let is_digit =
    String.length ch = 1 && ch.[0] >= '0' && ch.[0] <= '9'
  in
  if is_digit && (ch <> "0" || has_count t) then begin
    let d = Char.code ch.[0] - Char.code '0' in
    let value =
      if has_count t then
        min 999 ((current_count t * 10) + d)
      else d
    in
    t.count <- Some (value, t.now_ms)
  end
  else if t.operator <> None then begin
    let op, _ = match t.operator with Some v -> v | None -> ("d", 1) in
    if
      ch = op
      && not
           (bound_to t "motion_word_forward" (Char ch)
            && binding t "motion_word_forward" <> Some "w")
    then
      ignore
        (apply_operator_key t op MLinewiseSelf
           (current_count t))
    else if ch = "g" then t.pending_g <- true
    else
      match motion_of_char t ch with
      | Some (MFind (kind, "")) ->
          let op_count =
            match t.operator with Some (_, c) -> c | None -> 1
          in
          t.pending_find <- Some (kind, Some op, op_count);
          t.operator <- None;
          t.count <- None
      | Some (MSearch (dir, "")) ->
          let op_count =
            match t.operator with Some (_, c) -> c | None -> 1
          in
          t.search_prompt <- Some (dir, "", Some op, op_count);
          t.operator <- None;
          t.count <- None
      | Some motion ->
          ignore
            (apply_operator_key t op motion (current_count t))
      | None -> clear_pending t
  end
  else if bound_to t "enter_replace_mode" key
          || (ch = "R"
              && binding t "enter_replace_mode" = Some "R")
  then begin
    clear_pending t;
    enter_replace t
  end
  else if bound_to t "repeat_last_change" key
          || (ch = "."
              && binding t "repeat_last_change" = Some ".")
  then begin
    let count = if has_count t then current_count t else 0 in
    clear_pending t;
    ignore (do_dot t count)
  end
  else if bound_to t "replace_char" key
          || (ch = "r" && binding t "replace_char" = Some "r")
  then begin
    clear_pending t;
    t.pending_replace <- true
  end
  else if bound_to t "paste_before" key
          || (ch = "P" && binding t "paste_before" = Some "P")
  then begin
    clear_pending t;
    ignore (run_change t (APaste true))
  end
  else if bound_to t "delete_char_backward" key
          || (ch = "X"
              && binding t "delete_char_backward" = Some "X")
  then begin
    let count = current_count t in
    clear_pending t;
    ignore (run_change t (ADeleteCharBackward count))
  end
  else if bound_to t "substitute_line" key
          || (ch = "S" && binding t "substitute_line" = Some "S")
  then begin
    let count = current_count t in
    clear_pending t;
    ignore (start_change_session t "c" MLinewiseSelf count)
  end
  else if bound_to t "find_forward" key
          || (ch = "f" && binding t "find_forward" = Some "f")
  then begin
    clear_pending t;
    t.pending_find <- Some ("f", None, 1)
  end
  else if bound_to t "find_backward" key
          || (ch = "F" && binding t "find_backward" = Some "F")
  then begin
    clear_pending t;
    t.pending_find <- Some ("F", None, 1)
  end
  else if bound_to t "till_forward" key
          || (ch = "t" && binding t "till_forward" = Some "t")
  then begin
    clear_pending t;
    t.pending_find <- Some ("t", None, 1)
  end
  else if bound_to t "till_backward" key
          || (ch = "T" && binding t "till_backward" = Some "T")
  then begin
    clear_pending t;
    t.pending_find <- Some ("T", None, 1)
  end
  else
    match ch with
    | "d" | "c" | "y" ->
        t.operator <- Some (ch, current_count t);
        t.count <- None
    | "x" ->
        let count = current_count t in
        clear_pending t;
        ignore (run_change t (ADeleteChar count))
    | "s" ->
        let count = current_count t in
        clear_pending t;
        ignore (start_change_session t "c" MRight count)
    | "D" ->
        let count = current_count t in
        clear_pending t;
        begin_transaction t;
        let valid, changed =
          apply_operator t "d" MLineEnd count
        in
        end_transaction t;
        if valid && changed then
          t.last_change <-
            Some [ AOperator ("d", MLineEnd, count) ]
    | "C" ->
        let count = current_count t in
        clear_pending t;
        ignore (start_change_session t "c" MLineEnd count)
    | "~" ->
        let count = current_count t in
        clear_pending t;
        ignore (run_change t (AToggleCase count))
    | "p" ->
        clear_pending t;
        ignore (run_change t (APaste false))
    | "u" ->
        clear_pending t;
        ignore (do_undo t)
    | "i" -> clear_pending t; enter_insert t EInsert
    | "a" -> clear_pending t; enter_insert t EAppend
    | "A" -> clear_pending t; enter_insert t ELineEnd
    | "I" -> clear_pending t; enter_insert t EFirstNonBlank
    | "o" -> clear_pending t; enter_insert t EOpenBelow
    | "O" -> clear_pending t; enter_insert t EOpenAbove
    | "g" -> t.pending_g <- true
    | "/" ->
        clear_pending t;
        t.search_prompt <- Some ("/", "", None, 1)
    | "?" ->
        clear_pending t;
        t.search_prompt <- Some ("?", "", None, 1)
    | "w" | "e" | "b" | "$" | "0" | "^" | "h" | "l"
    | "j" | "k" | "G" | "n" | "N" ->
        let count = current_count t in
        (match motion_of_char t ch with
         | Some motion -> plain_motion t motion count
         | None -> ());
        clear_pending t
    | _ -> clear_pending t

let ctrl_y_selection t =
  match t.selection with
  | Some (a, b) ->
      delete_range_raw t a b;
      t.cursor <- a;
      t.selection <- None;
      ignore (execute_insert_action t (ICtrlY t.register));
      true
  | None -> false

let handle_insert_key t key =
  match key with
  | Esc -> finish_insert_session t
  | Enter ->
      if bound_to t "editor_insert_newline" key then
        ignore (do_insert_action t (IText "\n"))
  | Tab -> ignore (do_insert_action t (IText "\t"))
  | Backspace -> ignore (do_insert_action t IBackspace)
  | Delete -> ignore (do_insert_action t IDeleteForward)
  | Left ->
      if bound_to t "editor_move_left" key then
        ignore (do_insert_action t ILeft)
  | Right -> ignore (do_insert_action t IRight)
  | Home -> ignore (do_insert_action t IHome)
  | Ctrl "y" ->
      if not (ctrl_y_selection t) then
        ignore (do_insert_action t (ICtrlY t.register))
  | Ctrl "w" ->
      (* after a rich yank the completion popup owns
         word-delete in insert mode; the draft word
         survives (replace mode has no popup) *)
      let rich_yank_session =
        match t.insert_recording with
        | Some (_, actions, _) ->
            List.exists
              (function
                | ICtrlY reg -> reg.relements <> []
                | _ -> false)
              actions
        | None -> false
      in
      if rich_yank_session then
        record_insert_action t IDeleteWordBackward true
      else ignore (do_insert_action t IDeleteWordBackward)
  | Ctrl "u" -> ignore (do_insert_action t IKillLineStart)
  | Char ch | ShiftChar ch ->
      let ch =
        match key with
        | ShiftChar c when String.length c = 1
                          && c.[0] >= 'a' && c.[0] <= 'z' ->
            String.uppercase_ascii c
        | _ -> ch
      in
      if bound_to t "editor_move_left" key then
        ignore (do_insert_action t ILeft)
      else if bound_to t "editor_insert_newline" key then
        ignore (do_insert_action t (IText "\n"))
      else ignore (do_insert_action t (IText ch))
  | _ -> ()

let handle_replace_key t key =
  match key with
  | Esc -> finish_replace_session t
  | Enter ->
      record_replace_action t (RText "\n");
      replace_type t "\n"
  | Backspace ->
      record_replace_action t RBackspace;
      ignore (replace_backspace t)
  | Delete ->
      t.replace_stack <- [];
      ignore (delete_forward_unit t)
  | Left ->
      t.replace_stack <- [];
      (match unit_before t t.cursor with
       | Some (s, _, _) -> t.cursor <- s
       | None -> ())
  | Right ->
      t.replace_stack <- [];
      if t.cursor < String.length t.text then begin
        let _, stop, _ = unit_at t t.cursor in
        t.cursor <- stop
      end
  | Ctrl "y" ->
      if not (ctrl_y_selection t) then begin
        record_replace_action t (RCtrlY t.register);
        ignore (replace_yank t t.register)
      end
  | Ctrl "w" ->
      t.replace_stack <- [];
      ignore (delete_word_backward t)
  | Char ch | ShiftChar ch ->
      let ch =
        match key with
        | ShiftChar c when String.length c = 1
                          && c.[0] >= 'a' && c.[0] <= 'z' ->
            String.uppercase_ascii c
        | _ -> ch
      in
      record_replace_action t (RText ch);
      replace_type t ch
  | _ -> ()

let handle_key t key =
  if not t.vim_enabled then begin
    match key with
    | Esc -> ()
    | Ctrl "y" ->
        begin_transaction t;
        (match t.selection with
         | Some (a, b) ->
             delete_range_raw t a b;
             t.cursor <- a;
             t.selection <- None
         | None -> ());
        ignore (execute_insert_action t (ICtrlY t.register));
        end_transaction t
    | Backspace ->
        begin_transaction t;
        ignore (delete_backward_unit t);
        end_transaction t
    | Char ch | ShiftChar ch ->
        let ch =
          match key with
          | ShiftChar c when String.length c = 1
                            && c.[0] >= 'a' && c.[0] <= 'z' ->
              String.uppercase_ascii c
          | _ -> ch
        in
        begin_transaction t;
        ignore (execute_insert_action t (IText ch));
        end_transaction t
    | Enter ->
        begin_transaction t;
        ignore (execute_insert_action t (IText "\n"));
        end_transaction t
    | _ -> ()
  end
  else
    match t.mode with
    | Normal -> handle_normal_key t key
    | Insert -> handle_insert_key t key
    | Replace -> handle_replace_key t key

let keys t s =
  List.iter
    (fun g ->
      if g = "\n" then handle_key t Enter
      else if g = "\x1b" then handle_key t Esc
      else handle_key t (Char g))
    (List.map snd (codepoints s))

(* ---- public API ---- *)

let advance_time t ms = t.now_ms <- t.now_ms + ms

let text t = t.text
let cursor t = t.cursor
let kill_buffer t = t.register.rtext
let register_elements_empty t = t.register.relements = []
let mode_label t =
  if not t.vim_enabled then None
  else
    Some
      (match t.mode with
       | Normal -> "Normal"
       | Insert -> "Insert"
       | Replace -> "Replace")

let keymap_context t =
  if t.pending_replace || t.mode <> Normal then "Editor"
  else "VimNormal"

let should_handle_escape t = t.pending_replace
let retract_paste_burst _t _start = false
let debug_register t =
  "Yank(<redacted:" ^ string_of_int (String.length t.register.rtext)
  ^ ">)"

let set_cursor t pos =
  t.cursor <- max 0 (min (String.length t.text) pos)

let set_vim_enabled t enabled =
  t.vim_enabled <- enabled;
  if enabled && t.mode = Normal then clamp_normal_cursor t

let enter_vim_normal_mode t =
  t.mode <- Normal;
  t.insert_recording <- None;
  t.replace_recording <- None;
  end_transaction t;
  clear_pending t;
  clamp_normal_cursor t

let reset_buffer_state t =
  t.elements <- [];
  t.selection <- None;
  t.undo_stack <- [];
  t.redo_stack <- [];
  t.last_change <- None;
  t.insert_recording <- None;
  t.replace_recording <- None;
  t.replace_stack <- [];
  end_transaction t;
  clear_pending t

let set_text_content t s =
  reset_buffer_state t;
  t.text <- s;
  t.cursor <- String.length s;
  if t.vim_enabled && t.mode = Normal then
    clamp_normal_cursor t

let set_text_clearing_elements t s =
  reset_buffer_state t;
  t.text <- s;
  t.cursor <- String.length s;
  if t.vim_enabled && t.mode = Normal then
    clamp_normal_cursor t

let vim_textarea text cursor =
  let t = create () in
  t.text <- text;
  t.vim_enabled <- true;
  t.mode <- Normal;
  t.cursor <- max 0 (min (String.length text) cursor);
  t

let composer () =
  let t = create () in
  t.vim_enabled <- true;
  t.mode <- Insert;
  t

let insert_element t label =
  let pos = t.cursor in
  insert_text_at t pos label;
  let kind =
    if String.length label > 0
       && (label.[0] = '@' || label.[0] = '$')
    then Mention (label, None)
    else Atomic
  in
  let e =
    { id = fresh_id t; estart = pos;
      eend = pos + String.length label; ekind = kind }
  in
  t.elements <- e :: t.elements;
  sort_elements t;
  t.cursor <- pos + String.length label;
  e.id

let set_element_mention_path t id path =
  List.iter
    (fun e ->
      if e.id = id then
        match e.ekind with
        | Mention (mention, _) ->
            e.ekind <- Mention (mention, Some path)
        | _ -> ())
    t.elements

let insert_selected_mention t mention path =
  let pos = t.cursor in
  insert_text_at t pos mention;
  t.elements <-
    { id = fresh_id t; estart = pos;
      eend = pos + String.length mention;
      ekind = Mention (mention, Some path) }
    :: t.elements;
  sort_elements t;
  t.cursor <- pos + String.length mention

let attach_image t path =
  let label = fresh_label t [] (Image path) "[Image #1]" in
  let pos = t.cursor in
  insert_text_at t pos label;
  t.elements <-
    { id = fresh_id t; estart = pos;
      eend = pos + String.length label; ekind = Image path }
    :: t.elements;
  sort_elements t;
  t.cursor <- pos + String.length label

let large_paste_threshold = 1000

let handle_paste t s =
  if String.length s > large_paste_threshold then begin
    let base =
      "[Pasted Content " ^ string_of_int (String.length s)
      ^ " chars]"
    in
    let label = fresh_label t [] (Paste s) base in
    let pos = t.cursor in
    insert_text_at t pos label;
    t.elements <-
      { id = fresh_id t; estart = pos;
        eend = pos + String.length label; ekind = Paste s }
      :: t.elements;
    sort_elements t;
    t.cursor <- pos + String.length label
  end
  else if t.mode = Insert && t.insert_recording <> None then
    ignore (do_insert_action t (IText s))
  else begin
    insert_text_at t t.cursor s;
    t.cursor <- t.cursor + String.length s
  end

let insert_str t s =
  if t.mode = Replace && t.replace_recording <> None then begin
    record_replace_action t (RText s);
    List.iter (fun g -> replace_type t g) (graphemes s)
  end
  else if t.mode = Insert && t.insert_recording <> None then
    ignore (do_insert_action t (IText s))
  else begin
    insert_text_at t t.cursor s;
    t.cursor <- t.cursor + String.length s
  end

let rich_composer () =
  let t = composer () in
  insert_selected_mention t "$skill" "/original/skill/SKILL.md";
  attach_image t "/original/photo.png";
  handle_paste t (String.make (large_paste_threshold + 1) 'z');
  handle_key t Esc;
  keys t "0";
  t

let element_label t e =
  String.sub t.text e.estart (e.eend - e.estart)

let element_payloads t =
  List.map (element_label t) t.elements

let text_elements_len t = List.length t.elements
let element_ids t = List.map (fun e -> e.id) t.elements

let local_image_paths t =
  List.filter_map
    (fun e ->
      match e.ekind with Image p -> Some p | _ -> None)
    t.elements

let mention_bindings t =
  List.filter_map
    (fun e ->
      match e.ekind with
      | Mention (mention, Some path) -> Some (mention, path)
      | _ -> None)
    t.elements

let pending_pastes t =
  List.filter_map
    (fun e ->
      match e.ekind with
      | Paste content -> Some (element_label t e, content)
      | _ -> None)
    t.elements

let current_text t = t.text

let current_text_with_pending t =
  let pastes =
    List.filter
      (fun e -> match e.ekind with Paste _ -> true | _ -> false)
      t.elements
  in
  let sorted =
    List.sort (fun a b -> compare b.estart a.estart) pastes
  in
  List.fold_left
    (fun acc e ->
      match e.ekind with
      | Paste content ->
          String.sub acc 0 e.estart ^ content
          ^ String.sub acc e.eend (String.length acc - e.eend)
      | _ -> acc)
    t.text sorted

let payloads_len t =
  let gens = ref [] in
  let add gen =
    if gen > 0 && not (List.mem gen !gens) then
      gens := gen :: !gens
  in
  add t.register.rgen;
  let scan_insert actions =
    List.iter
      (function ICtrlY reg -> add reg.rgen | _ -> ())
      actions
  in
  let scan_action = function
    | AInsertSession (_, actions) -> scan_insert actions
    | AChangeSession (_, _, _, actions) -> scan_insert actions
    | AReplaceSession actions ->
        List.iter
          (function RCtrlY reg -> add reg.rgen | _ -> ())
          actions
    | _ -> ()
  in
  (match t.last_change with
   | Some actions -> List.iter scan_action actions
   | None -> ());
  (match t.insert_recording with
   | Some (_, actions, _) -> scan_insert actions
   | None -> ());
  List.length !gens

let take_kill_snapshot t = t.register

let restore_kill_snapshot t reg =
  t.register <- reg;
  t.undo_stack <- [];
  t.redo_stack <- [];
  t.last_change <- None;
  t.insert_recording <- None;
  t.replace_recording <- None;
  t.selection <- None;
  clear_pending t

type draft_snapshot = {
  dtext : string;
  delements : (int * string * string) list;
  dbindings : (string * string * string) list;
  dimages : string list;
  dpending : (string * string) list;
}

let snapshot_draft t =
  { dtext = t.text;
    delements =
      List.map
        (fun e ->
          ( e.id, element_label t e,
            match e.ekind with
            | Mention (m, p) ->
                "mention:" ^ m ^ ":"
                ^ (match p with Some p -> p | None -> "")
            | Image p -> "image:" ^ p
            | Paste c -> "paste:" ^ string_of_int (String.length c)
            | Atomic -> "atomic" ))
        t.elements;
    dbindings =
      List.filter_map
        (fun e ->
          match e.ekind with
          | Mention (mention, Some path) ->
              let sigil =
                if String.length mention > 0 then
                  String.sub mention 0 1
                else ""
              in
              let name =
                if String.length mention > 1 then
                  String.sub mention 1
                    (String.length mention - 1)
                else mention
              in
              Some (sigil, name, path)
          | _ -> None)
        t.elements;
    dimages = local_image_paths t;
    dpending = pending_pastes t }

let set_selection t a b =
  t.selection <- Some (a, b);
  t.cursor <- b

let selection_range t = t.selection

let apply_insert_action_named t name =
  let action =
    match name with
    | "DeleteBackward" -> IBackspace
    | "DeleteBackwardWord" -> IDeleteWordBackward
    | "KillLineStart" -> IKillLineStart
    | "DeleteForward" -> IDeleteForward
    | "DeleteForwardWord" -> IDeleteWordForward
    | "KillLineEnd" -> IKillLineEnd
    | "KillLine" -> IKillLine
    | _ -> IText ""
  in
  ignore (do_insert_action t action)

let vim_repeat_actions_none t = t.last_change = None
