(* Live painting/frame execution backend, round 13.

   Upstream: codex-rs/tui at 52baeae,
   src/custom_terminal.rs Terminal<B> body (construction,
   get_frame, flush/flush_updates, resize, set_viewport_area,
   draw, clear_frame_images, draw_with_size image retention,
   cursor hide/show/style/position, clear family,
   mark_pet_placeholders, invalidate_viewport,
   note_history_rows_inserted, swap_buffers, size and the
   macOS fd fallback, Drop) and src/custom_terminal/cursor.rs
   (invalidate_cursor_state, set_cursor_style_with_repair --
   the JediTerm DECSCUSR repair).  Round 9 (Codex_paint_exec)
   transcribed the diff-to-bytes state machine and the frame
   op order as a plan; this module is the live state machine
   that plan runs against: terminal state as a value, image
   identity retention across frames, failure short-circuit
   order, and the cursor-repair anchor search.  Semantics
   only: backend writes are recorded ops, nothing is written
   to a terminal, no pty capture, per the hard rule.

   ococ reuse (header-named, no dune dep per CONTRACT
   section 6): lib/mini.ml + mini_live.ml are the live
   scrollback+footer loop and lib/tui_notty.ml the vendored
   notty paint engine at wiring; neither has ratatui's
   double-buffer/image-retention model, so that model is
   re-expressed here over Codex_buffer cells and
   Codex_paint_exec frame ops.  Estimate: 0 lines moved. *)

module B = Codex_buffer
module P = Codex_paint_exec

type position = { x : int; y : int }
type size = { width : int; height : int }
type rect = { rx : int; ry : int; rwidth : int; rheight : int }

let rect_right r = r.rx + r.rwidth
let rect_bottom r = r.ry + r.rheight
let rect_is_empty r = r.rwidth = 0 || r.rheight = 0
let rect_contains r p =
  p.x >= r.rx && p.x < rect_right r && p.y >= r.ry && p.y < rect_bottom r

let rect_intersection a b =
  let x = max a.rx b.rx and y = max a.ry b.ry in
  let right = min (rect_right a) (rect_right b) in
  let bottom = min (rect_bottom a) (rect_bottom b) in
  { rx = x; ry = y; rwidth = max 0 (right - x);
    rheight = max 0 (bottom - y) }

(* ---- image placements (transcript_image / pets surface) ---- *)

type image_protocol = Kitty | Kitty_local_file | Sixel

type image_placement = {
  image_key : string; (* Arc identity of the image payload *)
  protocol : image_protocol;
  area : rect;
  first_row : int;
  terminal_id : int option;
}

(* pets::FIRST_PET_SLOT / transcript_image::FIRST_IMAGE_ID are
   the first assignable ids; virtual (pet) placements truncate
   the frame's image list to FIRST_PET_SLOT entries.  The
   numeric values live in the pets/transcript modules; here
   they are parameters with the ordering invariants pinned. *)
type image_id_space = {
  virtual_base : int option; (* Terminal.virtual_image_base *)
  first_image_id : int;
  first_pet_slot : int;
}

let first_id space =
  match space.virtual_base with
  | Some base -> base
  | None -> space.first_image_id

let truncate_for_virtual space images =
  match space.virtual_base with
  | None -> images
  | Some _ ->
      let rec take n = function
        | [] -> []
        | _ :: _ when n <= 0 -> []
        | h :: t -> h :: take (n - 1) t
      in
      take space.first_pet_slot images

(* ---- terminal state ---- *)

type terminal = {
  buffers : B.buffer array; (* exactly two, [current] is live *)
  mutable current : int; (* 0 or 1; previous is 1 - current *)
  mutable hidden_cursor : bool;
  mutable last_cursor_style : P.cursor_style option;
  mutable cursor_style_changed : bool;
  uses_stdout : bool;
  mutable viewport_area : rect;
  mutable last_known_screen_size : size;
  mutable last_known_cursor_pos : position;
  mutable visible_history_rows : int; (* u16 upstream, saturating *)
  bidi_layout : bool;
  ambiguous_wide : bool; (* width::AmbiguousWidth, Narrow default *)
  image_space : image_id_space;
  mutable stdout_cursor_styled : bool; (* STDOUT_CURSOR_STYLED *)
}

let current_buffer t = t.buffers.(t.current)
let previous_buffer t = t.buffers.(1 - t.current)

(* with_screen_size_and_cursor_position: both buffers start
   empty (Rect::ZERO), viewport is a zero-size rect anchored
   at (0, cursor_pos.y) -- the inline viewport grows downward
   from the prompt line -- cursor shown, no style override,
   no visible history, ambiguous width Narrow, bidi off. *)
let make ~screen_size ~cursor_pos ~uses_stdout ~image_space =
  { buffers =
      [| B.make ~x:0 ~y:0 ~width:0 ~height:0;
         B.make ~x:0 ~y:0 ~width:0 ~height:0 |];
    current = 0;
    hidden_cursor = false;
    last_cursor_style = None;
    cursor_style_changed = false;
    uses_stdout;
    viewport_area = { rx = 0; ry = cursor_pos.y; rwidth = 0; rheight = 0 };
    last_known_screen_size = screen_size;
    last_known_cursor_pos = cursor_pos;
    visible_history_rows = 0;
    bidi_layout = false;
    ambiguous_wide = false;
    image_space;
    stdout_cursor_styled = false }

(* with_options: backend.size() failure is fatal (?), but a
   failed initial cursor probe (some PTYs never answer CPR
   ESC[6n) only warns and defaults to the origin -- startup
   must not fail on an unanswered probe.
   with_options_and_cursor_position skips the probe entirely:
   the caller already chose the fallback the first render
   honors, and a stale/synthetic position shifts the inline
   viewport anchor, so it is never re-probed. *)
type construction =
  | Probe_cursor of (position, string) result
  | Supplied_cursor of position

let construct ~screen_size ~uses_stdout ~image_space = function
  | Probe_cursor (Ok pos) ->
      (make ~screen_size ~cursor_pos:pos ~uses_stdout ~image_space, None)
  | Probe_cursor (Error err) ->
      ( make ~screen_size ~cursor_pos:{ x = 0; y = 0 } ~uses_stdout
          ~image_space,
        Some
          ("failed to read initial cursor position; defaulting to origin: "
           ^ err) )
  | Supplied_cursor pos ->
      (make ~screen_size ~cursor_pos:pos ~uses_stdout ~image_space, None)

(* ---- frame defaults (get_frame) ---- *)

type frame = {
  mutable image_placements : image_placement list;
  mutable cursor_position : position option;
  mutable hidden_cursor_position : position option;
  mutable cursor_style : P.cursor_style;
  frame_viewport_area : rect;
}

(* Every frame starts with no images, no cursor position, no
   hidden (IME) anchor, and DefaultUserShape style; the
   render callback must fully repaint -- unchanged areas are
   only cheap because the diff finds them equal, not because
   they may be skipped. *)
let get_frame t =
  { image_placements = [];
    cursor_position = None;
    hidden_cursor_position = None;
    cursor_style = P.Default_user_shape;
    frame_viewport_area = t.viewport_area }

(* ---- recorded backend ops ---- *)

type backend_op =
  | Hide_cursor_op
  | Show_cursor_op
  | Move_to_op of position
  | Set_cursor_style_op of P.cursor_style
  | Kitty_delete_image of int
  | Kitty_move_image of int * rect
  | Save_position_op
  | Restore_position_op
  | Draw_image_op of int * rect * bool (* id, area, virtual *)
  | Paint_updates of int (* diff command count flushed *)
  | Clear_region_op of string (* AfterCursor | All *)
  | Raw_write_op of string
  | Backend_flush_op
  | Stderr_op of string

(* Failure injection: the first op whose tag matches fails,
   modelling `?` short-circuit order in draw_with_size. *)
type failure = { fail_at : string; message : string }

let op_tag = function
  | Hide_cursor_op -> "hide_cursor"
  | Show_cursor_op -> "show_cursor"
  | Move_to_op _ -> "move_to"
  | Set_cursor_style_op _ -> "set_cursor_style"
  | Kitty_delete_image _ -> "kitty_delete"
  | Kitty_move_image _ -> "kitty_move"
  | Save_position_op -> "save_position"
  | Restore_position_op -> "restore_position"
  | Draw_image_op _ -> "draw_image"
  | Paint_updates _ -> "flush_updates"
  | Clear_region_op _ -> "clear_region"
  | Raw_write_op _ -> "raw_write"
  | Backend_flush_op -> "backend_flush"
  | Stderr_op _ -> "stderr"

(* ---- cursor primitives ---- *)

(* State flips only after the backend call succeeds: a failed
   hide leaves hidden_cursor false, so Drop still tries to
   show and the next frame retries the hide. *)
let hide_cursor t ~fail =
  match fail with
  | Some f when f.fail_at = "hide_cursor" -> Error f.message
  | _ ->
      t.hidden_cursor <- true;
      Ok [ Hide_cursor_op ]

let show_cursor t ~fail =
  match fail with
  | Some f when f.fail_at = "show_cursor" -> Error f.message
  | _ ->
      t.hidden_cursor <- false;
      Ok [ Show_cursor_op ]

let set_cursor_position t ~fail pos =
  match fail with
  | Some f when f.fail_at = "move_to" -> Error f.message
  | _ ->
      t.last_known_cursor_pos <- pos;
      Ok [ Move_to_op pos ]

(* set_cursor_style: the first non-default override is
   published under the stdout lock (when uses_stdout) so panic
   cleanup can reset it; cursor_style_changed and
   STDOUT_CURSOR_STYLED latch on that first override only --
   later overrides, and resets to default, never unlatch.
   last_cursor_style updates on every successful call. *)
let set_cursor_style t ~fail style =
  match fail with
  | Some f when f.fail_at = "set_cursor_style" -> Error f.message
  | _ ->
      let first_override =
        (not t.cursor_style_changed) && style <> P.Default_user_shape
      in
      if first_override then begin
        t.cursor_style_changed <- true;
        if t.uses_stdout then t.stdout_cursor_styled <- true
      end;
      t.last_cursor_style <- Some style;
      Ok [ Set_cursor_style_op style ]

let reset_cursor_style t ~fail =
  set_cursor_style t ~fail P.Default_user_shape

(* Drop: reset style first (only if an override was ever
   published), then show cursor (only if believed hidden);
   failures go to stderr and never mask each other -- both
   are attempted, in that order. *)
let drop_restore t ~fail =
  let ops = ref [] in
  if t.cursor_style_changed then
    (match reset_cursor_style t ~fail with
     | Ok o -> ops := !ops @ o
     | Error e ->
         ops := !ops @ [ Stderr_op ("Failed to reset the cursor style: " ^ e) ]);
  if t.hidden_cursor then
    (match show_cursor t ~fail with
     | Ok o -> ops := !ops @ o
     | Error e ->
         ops := !ops @ [ Stderr_op ("Failed to show the cursor: " ^ e) ]);
  !ops

(* invalidate_cursor_state: an external program or screen
   switch may have shown a cursor we believed hidden and
   reset its style, so both beliefs are dropped. *)
let invalidate_cursor_state t =
  t.last_cursor_style <- None;
  t.hidden_cursor <- false

(* ---- JediTerm cursor-style repair (cursor.rs) ---- *)

(* Anchor search: first cell, scanning rows top-to-bottom and
   columns left-to-right stepping by cell width (at least 1),
   that is not Skip, has positive width, and fits inside its
   row.  Wide leaders qualify; their continuation cells are
   stepped over, never chosen.  Empty or externally owned
   viewports yield no anchor and the style command is omitted
   entirely (the caller still restores cursor position). *)
let repair_anchor buffer =
  let rec scan_row row =
    if row >= buffer.B.height then None
    else
      let rec scan_col col =
        if col >= buffer.B.width then scan_row (row + 1)
        else
          let cell = B.get buffer (buffer.B.x + col) (buffer.B.y + row) in
          let width = B.cell_width cell in
          let is_skip = cell.B.diff_option = B.Diff_skip in
          if (not is_skip) && width > 0 && col + width <= buffer.B.width
          then Some ({ x = buffer.B.x + col; y = buffer.B.y + row }, cell)
          else scan_col (col + max 1 width)
      in
      scan_col 0
  in
  scan_row 0

(* set_cursor_style_with_repair: unchanged style is a no-op
   (no repaint of the anchor).  On change with an anchor:
   hide if shown, move to anchor, emit DECSCUSR, redraw the
   anchor glyph with its own style/hyperlink (one Put through
   the draw state machine).  JediTerm before 3.56 prints
   DECSCUSR's space intermediate at the cursor; the repair
   overwrites that stray space.  Note last_cursor_style is
   updated inside set_cursor_style even though the glyph
   repair may still fail afterwards. *)
let set_cursor_style_with_repair t ~fail style =
  if t.last_cursor_style = Some style then Ok []
  else
    match repair_anchor (current_buffer t) with
    | None -> Ok []
    | Some (anchor, _cell) ->
        let ops = ref [] in
        let step = function
          | Ok o -> ops := !ops @ o; Ok ()
          | Error e -> Error e
        in
        let ( >>= ) r f = match r with Ok () -> f () | Error e -> Error e in
        let result =
          (if t.hidden_cursor then Ok () else step (hide_cursor t ~fail))
          >>= fun () -> step (set_cursor_position t ~fail anchor)
          >>= fun () -> step (set_cursor_style t ~fail style)
          >>= fun () ->
          match fail with
          | Some f when f.fail_at = "flush_updates" -> Error f.message
          | _ ->
              ops := !ops @ [ Paint_updates 1 ];
              Ok ()
        in
        (match result with Ok () -> Ok !ops | Error e -> Error e)

(* ---- viewport / resize / history rows ---- *)

(* resize() only records the screen size; buffers are resized
   by set_viewport_area when the layout next runs.  It never
   clears by itself. *)
let resize t screen_size = t.last_known_screen_size <- screen_size

(* set_viewport_area: a changed area invalidates cursor state
   (screen switch may have moved it), both buffers resize
   keeping overlap, visible history rows clamp to the new
   viewport top.  Same-area calls still resize both buffers
   (idempotent) but keep cursor beliefs. *)
let set_viewport_area t area =
  if t.viewport_area <> area then invalidate_cursor_state t;
  let resize_buf b =
    P.resize_buffer b ~x:area.rx ~y:area.ry ~width:area.rwidth
      ~height:area.rheight
  in
  t.buffers.(0) <- resize_buf t.buffers.(0);
  t.buffers.(1) <- resize_buf t.buffers.(1);
  t.viewport_area <- area;
  t.visible_history_rows <- min t.visible_history_rows area.ry

(* note_history_rows_inserted: saturating add, clamped to the
   viewport top -- history can never claim rows the viewport
   occupies. *)
let note_history_rows_inserted t inserted =
  t.visible_history_rows <-
    min (t.visible_history_rows + inserted) t.viewport_area.ry

let mark_pet_placeholders t sprite_area =
  match t.image_space.virtual_base with
  | None -> ()
  | Some _ ->
      let area = rect_intersection sprite_area t.viewport_area in
      let positions =
        let acc = ref [] in
        for y = area.ry to rect_bottom area - 1 do
          for x = area.rx to rect_right area - 1 do
            acc := (x, y) :: !acc
          done
        done;
        !acc
      in
      P.mark_always_update (previous_buffer t) positions

let invalidate_viewport t = P.invalidate_viewport (previous_buffer t)

(* swap_buffers: reset the OLD previous (it becomes the next
   current, blank for the render callback), flip index; the
   just-painted buffer becomes previous intact. *)
let swap_buffers t =
  B.reset (previous_buffer t);
  t.current <- 1 - t.current

(* ---- clear family state effects ---- *)

let clear_after_position t ~fail pos =
  match fail with
  | Some f when f.fail_at = "move_to" || f.fail_at = "clear_region" ->
      Error f.message
  | _ ->
      invalidate_viewport t;
      Ok [ Move_to_op pos; Clear_region_op "AfterCursor" ]

(* clear(): no-op on an empty viewport (nothing owned). *)
let clear t ~fail =
  if rect_is_empty t.viewport_area then Ok []
  else
    clear_after_position t ~fail
      { x = t.viewport_area.rx; y = t.viewport_area.ry }

(* clear_visible_screen: home, ED2, home, flush, history
   rows reset, invalidate.  Not gated on viewport emptiness. *)
let clear_visible_screen t ~fail =
  match fail with
  | Some f -> Error f.message
  | None ->
      t.visible_history_rows <- 0;
      invalidate_viewport t;
      Ok
        [ Move_to_op { x = 0; y = 0 }; Clear_region_op "All";
          Move_to_op { x = 0; y = 0 }; Backend_flush_op ]

(* clear_scrollback_and_visible_screen_ansi: empty viewport
   is a no-op; otherwise one raw write (reset scroll region,
   reset style, home, ED2, ED3 purge, home), flush, cursor
   known at origin, history reset, invalidate. *)
let clear_scrollback t ~fail =
  if rect_is_empty t.viewport_area then Ok []
  else
    match fail with
    | Some f -> Error f.message
    | None ->
        t.last_known_cursor_pos <- { x = 0; y = 0 };
        t.visible_history_rows <- 0;
        invalidate_viewport t;
        Ok [ Raw_write_op P.clear_scrollback_bytes; Backend_flush_op ]

(* ---- size query ---- *)

(* size(): test override wins; on macOS with uses_stdout the
   already-open fd is ioctl'd first (crossterm reopens
   /dev/tty per query and can stall fullscreen editing) and
   only a zero/failed winsize falls back to the backend;
   elsewhere the backend answers.  Ordinary redraws with a
   known size do not query at all (draw_with_size takes the
   size from the caller/event). *)
type size_source = Test_override | Fd_winsize | Backend_size

let size_source ~test_override ~macos ~uses_stdout ~fd_winsize =
  if test_override <> None then Test_override
  else if macos && uses_stdout then
    match fd_winsize with
    | Some s when s.width <> 0 && s.height <> 0 -> Fd_winsize
    | _ -> Backend_size
  else Backend_size

(* ---- flush ---- *)

(* flush_updates: last_known_cursor_pos tracks the last Put
   of the diff (where the physical cursor ends after
   painting), updated before the bytes are written -- even a
   failed draw leaves the belief at that Put. *)
let flush_updates t ~fail updates =
  (match P.last_put_position updates with
   | Some (x, y) -> t.last_known_cursor_pos <- { x; y }
   | None -> ());
  match fail with
  | Some f when f.fail_at = "flush_updates" -> Error f.message
  | _ -> Ok [ Paint_updates (List.length updates) ]

let flush t ~fail =
  flush_updates t ~fail (B.diff_buffers (previous_buffer t) (current_buffer t))

(* ---- image retention across frames (draw_with_size core) ---- *)

type retention = {
  retained : image_placement list; (* next frame's retained set *)
  moved : int list; (* indices into retained, kitty-move only *)
  redraw : int list; (* indices into retained, full draw *)
  deletions : backend_op list; (* kitty deletes, in drain order *)
  sixel_invalidated : bool;
}

let placement_equal a b =
  a.image_key = b.image_key && a.protocol = b.protocol && a.area = b.area
  && a.first_row = b.first_row && a.terminal_id = b.terminal_id

let remove_first pred lst =
  let rec go acc = function
    | [] -> None
    | h :: t ->
        if pred h then Some (h, List.rev_append acc t) else go (h :: acc) t
  in
  go [] lst

(* Retention algorithm, exact upstream order:
   1. virtual placements truncate to FIRST_PET_SLOT;
   2. exact-match retention: each new image that equals a
      retained one adopts the retained record (swap_remove);
      skipped for virtual placements when the set changed --
      instead a non-empty retained set invalidates the
      viewport (placeholder cells moved);
   3. native-kitty move detection (only when the terminal
      retains image data): an id-less non-sixel image whose
      payload Arc, first_row and size match a retained one
      adopts the old record with the new area, marked moved;
   4. whatever retained images remain are drained: kitty
      deletes by id (id-less kitty deletes nothing), sixel
      invalidates the viewport;
   5. id assignment: id-less images take the next free id
      from first_id upward, skipping ids already present in
      this frame, and always redraw;
   6. retained, unmoved images redraw iff the text diff
      touches their area (Put inside, or ClearToEnd on a row
      of the area starting left of its right edge). *)
let retain_images t ~retained_images ~new_images ~updates
    ~retains_image_data =
  let virtual_placements = t.image_space.virtual_base <> None in
  let images = truncate_for_virtual t.image_space new_images in
  let retained_pool = ref retained_images in
  let sixel_invalidated = ref false in
  let images =
    if (not virtual_placements) || retained_images = images then
      List.map
        (fun image ->
          match remove_first (placement_equal image) !retained_pool with
          | Some (old, rest) ->
              retained_pool := rest;
              old
          | None -> image)
        images
    else begin
      if retained_images <> [] then invalidate_viewport t;
      images
    end
  in
  let moved = ref [] in
  let images =
    if (not virtual_placements) && retains_image_data then
      List.mapi
        (fun index image ->
          if image.terminal_id = None && image.protocol <> Sixel then
            match
              remove_first
                (fun old ->
                  old.image_key = image.image_key
                  && old.first_row = image.first_row
                  && old.area.rwidth = image.area.rwidth
                  && old.area.rheight = image.area.rheight)
                !retained_pool
            with
            | Some (old, rest) ->
                retained_pool := rest;
                moved := index :: !moved;
                { old with area = image.area }
            | None -> image
          else image)
        images
    else images
  in
  let deletions =
    List.filter_map
      (fun old ->
        match old.protocol with
        | Kitty | Kitty_local_file ->
            Option.map (fun id -> Kitty_delete_image id) old.terminal_id
        | Sixel ->
            sixel_invalidated := true;
            invalidate_viewport t;
            None)
      !retained_pool
  in
  let redraw = ref [] in
  let next_id = ref (first_id t.image_space) in
  let images_arr = Array.of_list images in
  Array.iteri
    (fun index image ->
      if image.terminal_id = None then begin
        while
          Array.exists
            (fun other -> other.terminal_id = Some !next_id)
            images_arr
        do
          next_id := !next_id + 1
        done;
        images_arr.(index) <- { image with terminal_id = Some !next_id };
        redraw := index :: !redraw;
        next_id := !next_id + 1
      end
      else if
        (not (List.mem index !moved))
        && P.image_needs_redraw
             ~area:(image.area.rx, image.area.ry, image.area.rwidth,
                    image.area.rheight)
             updates
      then redraw := index :: !redraw)
    images_arr;
  { retained = Array.to_list images_arr;
    moved = List.rev !moved;
    redraw = List.rev !redraw;
    deletions;
    sixel_invalidated = !sixel_invalidated }

(* ---- draw_with_size, executable ---- *)

type frame_result = {
  ops : backend_op list;
  retained : image_placement list;
  updates : B.draw_command list;
}

(* Order: resize check, render callback (modelled as the
   already-filled frame), image retention/deletions, diff,
   hide cursor iff updates non-empty and cursor shown, flush
   updates, kitty moves (Save/MoveTo/move/Restore each),
   image redraws, cursor resolution, swap buffers, one
   backend flush.  Every `?` aborts the rest: in particular a
   failed flush_updates leaves buffers unswapped (next frame
   re-diffs the same pair), a failed image draw leaves the
   cursor unresolved, and swap happens before the final
   flush so a flush failure still advances the buffer pair.
   A moved/redrawn image without a terminal id is an
   io::Error::other, not a panic. *)
let draw_with_size t ~fail ~screen_size ~retained_images ~frame
    ~retains_image_data =
  if screen_size <> t.last_known_screen_size then resize t screen_size;
  let updates = B.diff_buffers (previous_buffer t) (current_buffer t) in
  let retention =
    retain_images t ~retained_images ~new_images:frame.image_placements
      ~updates ~retains_image_data
  in
  let ops = ref retention.deletions in
  let step = function
    | Ok o -> ops := !ops @ o; Ok ()
    | Error e -> Error e
  in
  let ( >>= ) r f = match r with Ok () -> f () | Error e -> Error e in
  let fail_if tag =
    match fail with
    | Some f when f.fail_at = tag -> Error f.message
    | _ -> Ok ()
  in
  let result =
    (if updates <> [] && not t.hidden_cursor then
       step (hide_cursor t ~fail)
     else Ok ())
    >>= fun () -> step (flush_updates t ~fail updates)
    >>= fun () ->
    List.fold_left
      (fun acc index ->
        acc >>= fun () ->
        let image = List.nth retention.retained index in
        match image.terminal_id with
        | None -> Error "missing terminal ID for image"
        | Some id ->
            fail_if "kitty_move" >>= fun () ->
            ops :=
              !ops
              @ [ Save_position_op;
                  Move_to_op { x = image.area.rx; y = image.area.ry };
                  Kitty_move_image (id, image.area); Restore_position_op ];
            Ok ())
      (Ok ()) retention.moved
    >>= fun () ->
    List.fold_left
      (fun acc index ->
        acc >>= fun () ->
        let image = List.nth retention.retained index in
        match image.terminal_id with
        | None -> Error "missing terminal ID for placement"
        | Some id ->
            fail_if "draw_image" >>= fun () ->
            ops :=
              !ops
              @ [ Draw_image_op
                    (id, image.area, t.image_space.virtual_base <> None) ];
            Ok ())
      (Ok ()) retention.redraw
    >>= fun () ->
    (match frame.cursor_position with
     | None ->
         (if t.hidden_cursor then Ok () else step (hide_cursor t ~fail))
         >>= fun () ->
         (match frame.hidden_cursor_position with
          | Some pos -> step (set_cursor_position t ~fail pos)
          | None -> Ok ())
     | Some pos ->
         (if
            t.cursor_style_changed
            || frame.cursor_style <> P.Default_user_shape
          then step (set_cursor_style_with_repair t ~fail frame.cursor_style)
          else Ok ())
         >>= fun () -> step (set_cursor_position t ~fail pos)
         >>= fun () -> step (show_cursor t ~fail))
    >>= fun () ->
    swap_buffers t;
    fail_if "backend_flush" >>= fun () ->
    ops := !ops @ [ Backend_flush_op ];
    Ok ()
  in
  match result with
  | Ok () -> Ok { ops = !ops; retained = retention.retained; updates }
  | Error e -> Error e

(* draw(): query size, then draw_with_size with a fresh empty
   retained set -- the plain path retains no images across
   frames; callers that paint transcript images thread the
   retained vector themselves. *)
let draw t ~fail ~screen_size ~frame =
  draw_with_size t ~fail ~screen_size ~retained_images:[] ~frame
    ~retains_image_data:false

(* clear_frame_images: repaint the previous buffer's text
   with no images, restoring cursor visibility/style beliefs
   (shown cursor returns to last known pos with last style or
   default; hidden stays hidden).  Empty image list is a
   no-op that does not even draw.  Used before switching
   screens or yielding the terminal so graphics do not leak
   onto the other screen. *)
let clear_frame_images t ~fail ~images =
  if images = [] then Ok None
  else
    let frame = get_frame t in
    if not t.hidden_cursor then begin
      frame.cursor_position <- Some t.last_known_cursor_pos;
      frame.cursor_style <-
        Option.value t.last_cursor_style ~default:P.Default_user_shape
    end;
    match
      draw_with_size t ~fail ~screen_size:t.last_known_screen_size
        ~retained_images:images ~frame ~retains_image_data:false
    with
    | Ok r -> Ok (Some r)
    | Error e -> Error e

(* Frame-plan agreement: the executable op tags, projected to
   Codex_paint_exec.frame_op, follow frame_plan's order for
   the same inputs (deletions/moves/redraws collapse). *)
let plan_projection ops =
  List.filter_map
    (function
      | Hide_cursor_op -> Some P.Hide_cursor
      | Paint_updates _ -> Some P.Flush_updates
      | Kitty_move_image _ -> Some P.Move_images
      | Draw_image_op _ -> Some P.Redraw_images
      | Show_cursor_op -> Some P.Show_cursor
      | Backend_flush_op -> Some P.Backend_flush
      | _ -> None)
    ops

let invariants t =
  (t.current = 0 || t.current = 1)
  && t.visible_history_rows <= t.viewport_area.ry
  && (not t.stdout_cursor_styled || t.cursor_style_changed)
