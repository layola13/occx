(* Clipboard / editor, round 19: markdown_copy block +
   table grid geometry (closes round 18 remainder
   "markdown_copy table grid geometry exactness") and
   clipboard_copy worker/wsl/primary bodies.  Upstream:
   markdown_copy/{block,table}.rs,
   clipboard_copy/{worker,wsl,primary}.rs at 52baeae.
   Transcription only (hard rule until 2026-12-24
   07:36 CST).

   ococ reuse (header-named, no dune dep per CONTRACT
   section 6): tui_input selection/grapheme engine,
   mini/mini_live frame owner (OSC52/escape emission
   stays UI-side upstream too), tui_notty mouse/paint,
   tui_dialog (unused), permission.ml (unused here;
   hybrid gate elsewhere), tui_util width.  ococ has
   no semantic copy annotations, table-cell copy,
   clipboard worker leases, WSL writers or PRIMARY
   routing; new-written codex surface.  0 moved.

   Registered approximations: Arc pointer identity is
   an int id; LogicalLineSource is the reduced record
   below (full shape in codex_precision_hyperlink_daybreak); pulldown
   Tag/TagEnd are the enumerated subsets; arboard /
   tokio process bodies are plans + error vocabulary. *)

(* ---- markdown_copy/block.rs ---- *)

let max_copy_depth = 64

type heading_level = H1 | H2 | H3 | H4 | H5 | H6

type block_kind =
  | Paragraph
  | Heading of heading_level
  | Code
  | Quote
  | List_block
  | Item
  | Table_block

let block_kind_label = function
  | Paragraph -> "paragraph"
  | Heading _ -> "heading"
  | Code -> "code block"
  | Quote -> "blockquote"
  | List_block -> "list"
  | Item -> "list item"
  | Table_block -> "table"

(* Block: parent chain, kind, outer_prefix = bytes of
   container syntax to drop when copying this block on
   its own.  Pointer identity distinguishes adjacent
   blocks with identical contents -> [id]. *)
type block = {
  id : int;
  parent : block option;
  kind : block_kind;
  outer_prefix : int;
}

type block_stack = {
  mutable current : block option;
  mutable depth : int;
  mutable next_id : int;
}

let block_stack_new () =
  { current = None; depth = 0; next_id = 0 }

(* Stack::kind(tag): only these pulldown tags open a
   copy block; everything else is None. *)
type md_tag =
  | Tag_paragraph
  | Tag_heading of heading_level
  | Tag_block_quote
  | Tag_code_block
  | Tag_list
  | Tag_item
  | Tag_table
  | Tag_other

let block_kind_of_tag = function
  | Tag_paragraph -> Some Paragraph
  | Tag_heading level -> Some (Heading level)
  | Tag_block_quote -> Some Quote
  | Tag_code_block -> Some Code
  | Tag_list -> Some List_block
  | Tag_item -> Some Item
  | Tag_table -> Some Table_block
  | Tag_other -> None

type md_tag_end =
  | End_paragraph
  | End_heading
  | End_block_quote
  | End_code_block
  | End_list
  | End_item
  | End_table
  | End_other

let tag_end_closes_block = function
  | End_paragraph | End_heading | End_block_quote
  | End_code_block | End_list | End_item | End_table ->
      true
  | End_other -> false

(* push: depth += 1; only at depth <= MAX_COPY_DEPTH is
   a Block actually linked (deeper nesting is counted
   but not materialised). *)
let block_stack_push st kind outer_prefix =
  st.depth <- st.depth + 1;
  if st.depth <= max_copy_depth then begin
    st.next_id <- st.next_id + 1;
    st.current <-
      Some
        { id = st.next_id;
          parent = st.current;
          kind;
          outer_prefix }
  end

(* end: for closing tags, pop to parent iff depth <=
   MAX_COPY_DEPTH, then depth saturating_sub 1. *)
let block_stack_end st tag_end =
  if tag_end_closes_block tag_end then begin
    if st.depth <= max_copy_depth then
      st.current <-
        (match st.current with
         | Some b -> b.parent
         | None -> None);
    st.depth <- max 0 (st.depth - 1)
  end

let block_ancestry b =
  let rec go acc = function
    | None -> acc
    | Some blk -> go (blk.kind :: acc) blk.parent
  in
  go [] (Some b)

(* ---- markdown_copy/table.rs ---- *)

(* Reduced LogicalLineSource for table fragments; the
   full record is transcribed in codex_precision_hyperlink_daybreak. *)
type cell_source = {
  text : string;
  range : int * int; (* byte range into text *)
  copy_literal : bool;
  table_cell : bool;
}

type fragment = {
  output : int * int; (* byte range in composed row *)
  row : int;
  column : int;
  source : cell_source;
}

type table_line = {
  table : string array; (* alignment strings *)
  grid_columns : int array option;
  rtl_width : int option;
  record_row : int option;
  fragments : fragment list;
}

let table_line_empty table =
  { table;
    grid_columns = None;
    rtl_width = None;
    record_row = None;
    fragments = [] }

let in_range (a, b) x = a <= x && x < b
let range_len (a, b) = b - a
let range_is_empty r = range_len r = 0

(* cell_at(offset, column): fragment containing the
   byte offset wins; else grid column boundaries
   (partition_point ends <= column, row from first
   fragment); else the space beside each fragment
   (output.start-1 ..= output.end). *)
let cell_at (t : table_line) offset column =
  match
    List.find_opt (fun f -> in_range f.output offset)
      t.fragments
  with
  | Some f -> Some (f.row, f.column)
  | None -> (
      match t.grid_columns with
      | Some ends ->
          let index =
            Array.fold_left
              (fun acc e -> if e <= column then acc + 1 else acc)
              0 ends
          in
          if index < Array.length ends then
            match t.fragments with
            | first :: _ -> Some (first.row, index)
            | [] -> None
          else None
      | None ->
          List.find_opt
            (fun f ->
              max 0 (fst f.output - 1) <= offset
              && offset <= snd f.output)
            t.fragments
          |> Option.map (fun f -> (f.row, f.column)))

(* cell_range(rows, columns): first..last matching
   fragment output span. *)
let cell_range (t : table_line) (r0, r1) (c0, c1) =
  let matching =
    List.filter
      (fun f ->
        r0 <= f.row && f.row <= r1 && c0 <= f.column
        && f.column <= c1)
      t.fragments
  in
  match matching with
  | [] -> None
  | first :: _ ->
      let last =
        List.fold_left (fun _ f -> f) first matching
      in
      Some (fst first.output, snd last.output)

(* has_separate_label: record row whose fragments are
   all body rows (row != 0 header). *)
let has_separate_label (t : table_line) =
  t.record_row <> None
  && List.for_all (fun f -> f.row <> 0) t.fragments

(* grid_cell_column: leading display column of a cell,
   even if a trailing empty cell has no fragment. *)
let grid_cell_column (t : table_line) row column =
  match (t.grid_columns, t.fragments) with
  | Some ends, first :: _
    when first.row = row && column < Array.length ends ->
      Some (if column = 0 then 0 else ends.(column - 1))
  | _ -> None

(* append(output, source_range, prefix_bytes, offset):
   project a displayed cell fragment into the byte
   coordinates of its composed row.  Fragments whose
   intersection is empty (and source text non-empty)
   are skipped; an empty fragment of an empty cell is
   kept. *)
let table_append (output : table_line option)
    (fragments : fragment list) (source_range : int * int)
    prefix_bytes offset =
  match fragments with
  | [] -> output
  | _ ->
      let base =
        match output with
        | Some t -> t
        | None ->
            table_line_empty [||]
      in
      let added =
        List.filter_map
          (fun f ->
            let start = max (fst source_range) (fst f.output) in
            let stop = min (snd source_range) (snd f.output) in
            if
              start > stop
              || (start = stop && f.source.text <> "")
            then None
            else
              let cell_range =
                ( fst f.source.range + start - fst f.output,
                  fst f.source.range + stop - fst f.output )
              in
              let out_start =
                offset + prefix_bytes + start
                - fst source_range
              in
              Some
                { output =
                    (out_start, out_start + range_len cell_range);
                  row = f.row;
                  column = f.column;
                  source = { f.source with range = cell_range } })
          fragments
      in
      Some { base with fragments = base.fragments @ added }

type copy_format = Plain_text | Markdown_format

type selection_output =
  | Output_plain
  | Output_markdown
  | Output_blocks

let trim s =
  let n = String.length s in
  let a = ref 0 and b = ref n in
  while !a < !b && (s.[!a] = ' ' || s.[!a] = '\t'
                    || s.[!a] = '\n' || s.[!a] = '\r') do
    incr a
  done;
  while !b > !a && (s.[!b - 1] = ' ' || s.[!b - 1] = '\t'
                    || s.[!b - 1] = '\n' || s.[!b - 1] = '\r')
  do
    decr b
  done;
  String.sub s !a (!b - !a)

let replace_all s from repl =
  let buf = Buffer.create (String.length s) in
  String.iter
    (fun c ->
      if c = from then Buffer.add_string buf repl
      else Buffer.add_char buf c)
    s;
  Buffer.contents buf

(* render(): cells keyed (row, column) in BTreeMap
   order; fragments of one cell merge when same source
   text identity and ranges overlap/touch or the gap
   is whitespace-only (identity modelled by text
   equality here -- registered approximation);
   standalone single cell returns bare Markdown (or
   literal PlainText when entire selection and the
   copy is literal); rectangle+plain escapes backslash
   and pipe; otherwise pipe table with header row 0
   always present and alignment separator after it;
   rectangle rows are materialised even when empty;
   empty cells without rectangle fall back to escaped
   selected lines joined by newline.  [render_cell]
   is SelectionOutput::render / CopyLine::render from
   codex_markdown_copy_selection, injected. *)
type selected_table_line = {
  sel_range : int * int;
  sel_text : string;
  sel_table : table_line option;
}

let table_render ~render_cell ~escape
    (lines : selected_table_line list)
    (table : table_line) entire_selection
    (rectangle : (int * int) option) output =
  let cells : ((int * int) * cell_source list) list ref =
    ref []
  in
  let cell_parts key =
    match List.assoc_opt key !cells with
    | Some parts -> parts
    | None -> []
  in
  let set_cell key parts =
    cells :=
      (key, parts)
      :: List.remove_assoc key !cells
  in
  List.iter
    (fun line ->
      match line.sel_table with
      | None -> ()
      | Some copy ->
          List.iter
            (fun f ->
              let blank =
                range_is_empty line.sel_range
                && trim line.sel_text = ""
                && trim f.source.text = ""
              in
              let start =
                max (fst line.sel_range) (fst f.output)
              in
              let stop =
                min (snd line.sel_range) (snd f.output)
              in
              if
                (not blank)
                && (start > stop
                   || (start = stop && f.source.text <> ""))
              then ()
              else begin
                let source =
                  if blank then f.source
                  else
                    { f.source with
                      range =
                        ( fst f.source.range + start
                          - fst f.output,
                          fst f.source.range + stop
                          - fst f.output ) }
                in
                let key = (f.row, f.column) in
                let parts = cell_parts key in
                (* merge overlapping / whitespace-gap parts *)
                let merged_range = ref source.range in
                let kept =
                  List.filter
                    (fun prev ->
                      let gap_ws =
                        let lo =
                          min (snd prev.range)
                            (snd !merged_range)
                        in
                        let hi =
                          max (fst prev.range)
                            (fst !merged_range)
                        in
                        lo >= hi
                        || trim
                             (String.sub prev.text lo
                                (max 0
                                   (min hi
                                      (String.length prev.text)
                                   - lo)))
                           = ""
                      in
                      if
                        prev.text = source.text
                        && ((fst prev.range <= snd !merged_range
                            && fst !merged_range <= snd prev.range)
                           || gap_ws)
                      then begin
                        merged_range :=
                          ( min (fst prev.range)
                              (fst !merged_range),
                            max (snd prev.range)
                              (snd !merged_range) );
                        false
                      end
                      else true)
                    parts
                in
                set_cell key
                  (kept
                  @ [ { source with range = !merged_range } ])
              end)
            copy.fragments)
    lines;
  let includes_separator =
    List.exists
      (fun line ->
        (not (range_is_empty line.sel_range))
        &&
        match line.sel_table with
        | Some t -> t.fragments = []
        | None -> false)
      lines
  in
  let sorted_cells =
    List.sort (fun (a, _) (b, _) -> compare a b) !cells
  in
  let standalone =
    output <> Output_blocks && rectangle = None
    && List.length sorted_cells = 1
    && not includes_separator
  in
  let cell_text parts =
    parts
    |> List.map (fun source ->
           let text =
             String.sub source.text (fst source.range)
               (range_len source.range)
           in
           if rectangle <> None && output = Output_plain
           then
             replace_all (replace_all text '\\' "\\\\") '|'
               "\\|"
           else
             render_cell ~standalone source text)
    |> String.concat " "
  in
  if entire_selection && standalone then
    match sorted_cells with
    | [ (_, [ source ]) ] when source.copy_literal ->
        ( String.sub source.text (fst source.range)
            (range_len source.range),
          Plain_text )
    | _ ->
        ( (match sorted_cells with
           | [ (_, parts) ] -> cell_text parts
           | _ -> ""),
          Markdown_format )
  else if standalone then
    ( (match sorted_cells with
       | [ (_, parts) ] -> cell_text parts
       | _ -> ""),
      Markdown_format )
  else if sorted_cells = [] && rectangle = None then
    ( lines
      |> List.map (fun line ->
             let text =
               String.sub line.sel_text (fst line.sel_range)
                 (range_len line.sel_range)
             in
             render_cell ~standalone:false
               { text = line.sel_text;
                 range = line.sel_range;
                 copy_literal = false;
                 table_cell = false }
               text)
      |> String.concat "\n",
      Markdown_format )
  else begin
    let _ = escape in
    let width = Array.length table.table in
    let rows : (int * string array) list ref =
      ref [ (0, Array.make width "") ]
    in
    let ensure_row r =
      if not (List.mem_assoc r !rows) then
        rows := (r, Array.make width "") :: !rows
    in
    List.iter
      (fun ((row, column), parts) ->
        ensure_row row;
        (List.assoc row !rows).(column) <- cell_text parts)
      sorted_cells;
    (match rectangle with
     | Some (r0, r1) ->
         for r = r0 to r1 do
           ensure_row r
         done
     | None -> ());
    let sorted_rows =
      List.sort (fun (a, _) (b, _) -> compare a b) !rows
    in
    let out = Buffer.create 128 in
    List.iter
      (fun (row, values) ->
        if Buffer.length out > 0 then Buffer.add_char out '\n';
        Buffer.add_string out
          ("| " ^ String.concat " | " (Array.to_list values)
         ^ " |");
        if row = 0 then begin
          Buffer.add_string out "\n|";
          Array.iter
            (fun alignment ->
              Buffer.add_string out alignment;
              Buffer.add_char out '|')
            table.table
        end)
      sorted_rows;
    (Buffer.contents out, Markdown_format)
  end

(* ---- clipboard_copy/worker.rs ---- *)

(* One session-lived worker owns blocking clipboard
   operations and native leases.  Setup has a
   five-second budget, but abandoning it cannot
   interrupt an OS call.  No general backlog: only the
   latest selection publication and one PRIMARY read
   can wait, publication ordered first.  UI owners
   cancel by dropping scopes.  Once delivery starts it
   must finish.  Text reads share the budget; late
   results discarded.  Terminal escapes emitted by UI. *)
let setup_timeout_s = 5.0
let setup_timeout_message =
  "clipboard setup timed out; copy abandoned"

type setup_phase =
  | Setup_pending of float (* deadline *)
  | Setup_delivering
  | Setup_abandoned

(* CopySetup: UI deadline and worker delivery decision
   share one short, non-I/O critical section.
   begin_delivery fails once abandoned/expired with
   "selection ended before clipboard delivery". *)
type copy_setup = {
  mutable phase : setup_phase;
  owner_alive : bool ref;
}

let copy_setup_new now owner_alive =
  { phase = Setup_pending (now +. setup_timeout_s);
    owner_alive }

let copy_setup_begin_delivery now st =
  match st.phase with
  | Setup_pending deadline
    when now <= deadline && !(st.owner_alive) ->
      st.phase <- Setup_delivering;
      Ok ()
  | Setup_delivering -> Ok ()
  | _ -> Error "selection ended before clipboard delivery"

let copy_setup_abandon st =
  match st.phase with
  | Setup_pending _ -> st.phase <- Setup_abandoned
  | Setup_delivering | Setup_abandoned -> ()

type copy_status =
  | Copy_busy
  | Copy_pending of int
  | Copy_copied
  | Copy_osc52

type copy_destination =
  | Dest_clipboard
  | Dest_primary
  | Dest_clipboard_and_primary of string

(* primary_text: Clipboard -> None, Primary -> the copy
   text, ClipboardAndPrimary -> the plain text. *)
let primary_text dest text =
  match dest with
  | Dest_clipboard -> None
  | Dest_primary -> Some text
  | Dest_clipboard_and_primary plain -> Some plain

type paste_source = Paste_clipboard | Paste_primary

type worker_request =
  | Warm_text_reader
  | Copy_request of {
      text : string;
      rich : bool;
      destination : copy_destination;
    }
  | Read_request of {
      source : paste_source;
      deadline : float;
    }

type backend = Not_started | Thread_backend | In_memory

let backend_send backend _request =
  match backend with
  | Not_started -> Error "clipboard worker stopped"
  | Thread_backend | In_memory -> Ok ()

type pending_read = {
  read_deadline : float;
  read_source : paste_source;
  read_owner_alive : bool ref;
  mutable read_started : bool;
  mutable read_expired : bool;
}

type clipboard_worker = {
  mutable images_reading : bool;
  mutable backend : backend;
  mutable pending : (int * copy_setup) option;
  mutable next_id : int;
  mutable completed : (int * (copy_status, string) result) option;
  mutable primary : (string * bool ref) option;
  mutable pending_read : pending_read option;
  mutable read_result :
    (float * bool ref * (string, string) result) option;
  sent : worker_request list ref;
}

let worker_new () =
  { images_reading = false;
    backend = Not_started;
    pending = None;
    next_id = 0;
    completed = None;
    primary = None;
    pending_read = None;
    read_result = None;
    sent = ref [] }

let worker_is_busy w =
  w.images_reading || w.pending <> None
  ||
  match w.pending_read with
  | Some r -> r.read_started
  | None -> false

let worker_ensure_started w =
  match w.backend with
  | Not_started ->
      (* start(): thread named "clipboard-copy"; spawn
         failure: "could not start clipboard worker: {e}" *)
      w.backend <- Thread_backend;
      Ok ()
  | Thread_backend | In_memory -> Ok ()

let worker_send w request =
  match backend_send w.backend request with
  | Ok () ->
      w.sent := request :: !(w.sent);
      Ok ()
  | Error e -> Error e

(* copy_to: busy -> Ok Busy (never queues a CLIPBOARD
   copy); empty text -> error; else next_id += 1,
   setup deadline now+5s, send, pending := (id, setup),
   retain last completion, schedule frame at timeout,
   Ok Pending(id). *)
let worker_copy_to w now text rich destination owner_alive =
  if worker_is_busy w then Ok Copy_busy
  else if text = "" then
    Error "nothing to copy: the selected content is empty"
  else
    match worker_ensure_started w with
    | Error e -> Error e
    | Ok () ->
        w.next_id <- w.next_id + 1;
        let id = w.next_id in
        let setup = copy_setup_new now owner_alive in
        (match
           worker_send w
             (Copy_request { text; rich; destination })
         with
         | Error e -> Error e
         | Ok () ->
             w.pending <- Some (id, setup);
             Ok (Copy_pending id))

let worker_copy w now text rich =
  worker_copy_to w now text rich Dest_clipboard (ref true)

(* select: on a busy automatic copy, retain only
   PRIMARY, never defer a CLIPBOARD copy.  The owner
   scope is returned; dropping it cancels. *)
let worker_select w now text rich destination =
  let owner = ref true in
  let primary = primary_text destination text in
  w.primary <- None;
  let result =
    worker_copy_to w now text rich destination owner
  in
  if result = Ok Copy_busy then
    w.primary <-
      Option.map (fun t -> (t, owner)) primary;
  (result, owner)

let worker_warm_text_reader w =
  match worker_ensure_started w with
  | Error e -> Error e
  | Ok () -> worker_send w Warm_text_reader

(* read_text: one pending read max; CLIPBOARD never
   queues behind busy; PRIMARY may wait behind its
   publication.  Deadline now+5s follows the read
   until consumed.  Returns owner scope or None. *)
let worker_read_text w now source =
  if
    w.pending_read <> None
    || (source = Paste_clipboard && worker_is_busy w)
  then Ok None
  else
    match worker_ensure_started w with
    | Error e -> Error e
    | Ok () ->
        let owner = ref true in
        let wait =
          worker_is_busy w
          || (source = Paste_primary && w.primary <> None)
        in
        let read =
          { read_deadline = now +. setup_timeout_s;
            read_source = source;
            read_owner_alive = owner;
            read_started = false;
            read_expired = false }
        in
        w.pending_read <- Some read;
        w.read_result <- None;
        if not wait then begin
          read.read_started <- true;
          ignore
            (worker_send w
               (Read_request
                  { source; deadline = read.read_deadline }))
        end;
        Ok (Some owner)

let worker_start_read w =
  match w.pending_read with
  | None -> Error "no clipboard read pending"
  | Some read ->
      (match
         worker_send w
           (Read_request
              { source = read.read_source;
                deadline = read.read_deadline })
       with
       | Error e -> Error e
       | Ok () ->
           read.read_started <- true;
           Ok ())

(* Poll outcomes (worker.rs poll/timeout paths):
   expired pending setup -> completed Err
   setup_timeout_message; read past deadline ->
   "clipboard read timed out"; dead owner cancels
   pending PRIMARY publication and waiting read;
   worker channel closed -> "clipboard worker
   stopped" for pending id and read. *)
let worker_poll_timeout w now =
  (match w.pending with
   | Some (id, setup) -> (
       match setup.phase with
       | Setup_pending deadline when now > deadline ->
           copy_setup_abandon setup;
           w.pending <- None;
           w.completed <-
             Some (id, Error setup_timeout_message)
       | _ -> ())
   | None -> ());
  match w.pending_read with
  | Some read when now > read.read_deadline ->
      read.read_expired <- true;
      w.read_result <-
        Some
          ( read.read_deadline,
            read.read_owner_alive,
            Error "clipboard read timed out" );
      w.pending_read <- None
  | _ -> ()

let worker_complete w id result =
  (match w.pending with
   | Some (pending_id, _) when pending_id = id ->
       w.pending <- None
   | _ -> ());
  w.completed <- Some (id, result)

let worker_stopped w =
  (match w.pending with
   | Some (id, _) ->
       w.completed <-
         Some (id, Error "clipboard worker stopped");
       w.pending <- None
   | None -> ());
  match w.pending_read with
  | Some read ->
      w.read_result <-
        Some
          ( read.read_deadline,
            read.read_owner_alive,
            Error "clipboard worker stopped" );
      w.pending_read <- None
  | None -> ()

(* ---- clipboard_copy/wsl.rs ---- *)

(* WSL text copies with Windows interop use the Windows
   clipboard without contacting the display.  Light
   clip writer for single-line ASCII; PowerShell
   preserves other text.  Bounded discovery/input/exit;
   fallback native setup gets its own short deadline.
   Never release the worker while a writer can run. *)
let wsl_clip_discovery_ms = 200
let wsl_clip_writer_s = 1.0
let wsl_native_setup_s = 1.0
let wsl_setup_thread_name = "wsl-clipboard-setup"

(* clip_input: clip.exe normalizes newlines and guesses
   UTF-16 for some even-length ASCII; odd byte count
   forces OEM text; trailing NUL does not enter the
   clipboard.  Only ascii-graphic/space/tab qualifies. *)
let wsl_clip_input text =
  let ok = ref true in
  String.iter
    (fun c ->
      let code = Char.code c in
      if
        not
          ((code >= 0x21 && code <= 0x7e) || c = ' '
          || c = '\t')
      then ok := false)
    text;
  if not !ok then None
  else if String.length text mod 2 = 0 then
    Some (text ^ "\000")
  else Some text

(* PowerShell signature preserved verbatim: trusted
   adapters may match it exactly (copied 1:1). *)
let wsl_powershell_args =
  [ "-NoProfile";
    "-Command";
    "[Console]::InputEncoding = \
     [System.Text.Encoding]::UTF8; \
     $ErrorActionPreference = 'Stop'; $text = \
     [Console]::In.ReadToEnd(); Set-Clipboard -Value \
     $text" ]

type wsl_writer_plan =
  | Wsl_adapter of string (* linux powershell.exe *)
  | Wsl_clip_then_powershell of string
  | Wsl_powershell_only

(* copy_with_writers order: installed Linux adapter
   first; else clip.exe when input qualifies (1s cap),
   error retained; then system powershell.exe fallback;
   combined error "{clip}; {powershell}". *)
let wsl_writer_plan ~adapter ~clip text =
  match adapter with
  | Some path -> Wsl_adapter path
  | None -> (
      match (clip, wsl_clip_input text) with
      | Some path, Some _input ->
          Wsl_clip_then_powershell path
      | _ -> Wsl_powershell_only)

let wsl_combine_errors clip_error fallback_error =
  match clip_error with
  | Some e -> e ^ "; " ^ fallback_error
  | None -> fallback_error

let wsl_error_vocabulary =
  [ "failed to resolve system PATH: {error}";
    "could not start Windows clipboard writer: {error}";
    "PowerShell is unavailable in the system PATH";
    "{name}: {error}";
    "{name} exited with status {status}";
    "Windows clipboard unavailable on this platform";
    "clipboard unavailable: {error}";
    "WSL native clipboard unavailable on this platform";
    "clipboard setup timed out";
    "could not start clipboard setup: {error}";
    "clipboard setup unavailable";
    "clipboard setup: {error}";
    "Windows clipboard writer timed out";
    "failed to spawn Windows clipboard writer: {error}";
    "failed to open Windows clipboard writer stdin";
    "failed to write to Windows clipboard writer: {error}";
    "failed to wait for Windows clipboard writer: {error}";
    "failed to reap Windows clipboard writer: {error}" ]

(* write_command shape: process_group(0), piped stdin,
   null stdout/stderr (never expose clipboard contents
   from PowerShell errors), kill_on_drop; no write
   after a late spawn; timeout reaps via
   stop_wsl_helper. *)
type wsl_command_shape = {
  process_group_zero : bool;
  stdin_piped : bool;
  stdout_null : bool;
  stderr_null : bool;
  kill_on_drop : bool;
  path_env_from_system : bool;
}

let wsl_command_shape =
  { process_group_zero = true;
    stdin_piped = true;
    stdout_null = true;
    stderr_null = true;
    kill_on_drop = true;
    path_env_from_system = true }

(* read_only_setup: at most one outstanding task of
   each kind, result reused after timeout, neither
   task may capture text or write a clipboard. *)
type setup_slot_state =
  | Slot_empty
  | Slot_pending
  | Slot_timed_out_retained

let read_only_setup_transition state outcome =
  match (state, outcome) with
  | Slot_empty, `Spawn -> Slot_pending
  | Slot_pending, `Timeout -> Slot_timed_out_retained
  | Slot_pending, `Done -> Slot_empty
  | Slot_timed_out_retained, `Done -> Slot_empty
  | s, _ -> s

(* ---- clipboard_copy/primary.rs ---- *)

(* Local Linux PRIMARY selection.  Never forward
   PRIMARY over SSH, tmux, or WSL. *)
let primary_unavailable_message =
  "X11 primary selection unavailable"

let primary_copy_plan ~linux ~begin_delivery =
  if not linux then Error primary_unavailable_message
  else
    match begin_delivery () with
    | Error e -> Error e
    | Ok () ->
        (* arboard set().clipboard(Primary).text;
           error "primary selection: {err}"; success
           retains native lease *)
        Ok "primary selection: {err} on failure"

let primary_read_plan ~linux =
  if linux then Ok "native_result(get Primary text, deadline)"
  else Error primary_unavailable_message

let clipboard19_pins =
  [ ("setup timeout 5s", setup_timeout_s = 5.0);
    ("max copy depth 64", max_copy_depth = 64);
    ( "clip odd ascii borrowed",
      wsl_clip_input "abc" = Some "abc" );
    ( "clip even ascii nul",
      wsl_clip_input "ab" = Some "ab\000" );
    ("clip newline rejected", wsl_clip_input "a\nb" = None);
    ( "clip unicode rejected",
      wsl_clip_input "\195\169" = None );
    ( "block labels",
      block_kind_label Quote = "blockquote"
      && block_kind_label Code = "code block" ) ]

let clipboard19_pins_hold =
  List.for_all snd clipboard19_pins
