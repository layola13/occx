(* Ratatui painting execution: Buffer diff to terminal
   output, round 9.
   Upstream: codex-rs/tui at 52baeae,
   src/custom_terminal.rs draw() (the free function
   consuming DrawCommand), ModifierDiff::queue,
   osc8_hyperlink_parts, Terminal::flush / flush_updates /
   draw_with_size frame order, hide/show cursor,
   set_cursor_position/style, clear / clear_after_position
   / clear_visible_screen /
   clear_scrollback_and_visible_screen_ansi,
   invalidate_viewport, mark_pet_placeholders,
   swap_buffers; ratatui 0.30.2 Buffer/Cell substrate and
   crossterm (openai-oss-forks rev dba8a0c) command
   encoding as the output alphabet.  Round 3-4
   transcribed the cell model and diff_buffers ordering
   (Codex_buffer); this module transcribes the execution
   half that was left: the exact order/style-merging
   state machine that turns the diff into terminal
   writes, and the frame-level order around it.
   Semantics only: commands are values, bytes are
   rendered as data; nothing is written to a terminal,
   no pty capture, per the hard rule.
   ococ reuse: lib/mini.ml + mini_live.ml (split-footer
   scrollback+footer live loop) and lib/tui_notty.ml
   (vendored notty cell painting) are the paint engine
   at wiring, lib/tui_util.ml the grapheme/width engine
   under Codex_buffer_grapheme_diff; this module is the
   codex-surface execution semantics over
   Codex_buffer cells/draw_commands and
   Codex_terminal escape constants, per CONTRACT
   section 6 (no dune dependency).  New-written: the
   draw state machine, ModifierDiff, OSC 8 handling,
   frame plan. *)

module B = Codex_buffer

(* ---- output alphabet (crossterm commands as values) ---- *)

type attribute =
  | No_reverse
  | Normal_intensity
  | No_italic
  | No_underline
  | Not_crossed_out
  | No_blink
  | Reverse
  | Bold
  | Italic
  | Underlined
  | Dim
  | Crossed_out
  | Slow_blink
  | Rapid_blink
  | Reset_attribute

(* SGR parameter per crossterm Attribute. *)
let attribute_sgr = function
  | Reset_attribute -> 0
  | Bold -> 1
  | Dim -> 2
  | Italic -> 3
  | Underlined -> 4
  | Slow_blink -> 5
  | Rapid_blink -> 6
  | Reverse -> 7
  | Not_crossed_out -> 29
  | Crossed_out -> 9
  | Normal_intensity -> 22
  | No_italic -> 23
  | No_underline -> 24
  | No_blink -> 25
  | No_reverse -> 27

type paint_command =
  | Move_to of int * int (* crossterm MoveTo(x, y), 0-based *)
  | Print of string (* crossterm Print(symbol) *)
  | Set_attribute of attribute
  | Set_colors of B.color * B.color (* crossterm SetColors fg+bg *)
  | Set_foreground of B.color
  | Set_background of B.color
  | Clear_until_new_line (* Clear(ClearType::UntilNewLine) *)
  | Osc8_open of string (* Print("\x1b]8;;{dest}\x07") *)
  | Osc8_close (* Print("\x1b]8;;\x07") *)

(* ratatui Color -> crossterm SGR parameter.  Named
   carries the ratatui variant name (Codex_buffer.color);
   Gray is ratatui's light gray (37), White is 97.
   Unknown names fall back to Reset, matching
   into_crossterm's total mapping shape. *)
let named_fg = function
  | "Black" -> Some 30
  | "Red" -> Some 31
  | "Green" -> Some 32
  | "Yellow" -> Some 33
  | "Blue" -> Some 34
  | "Magenta" -> Some 35
  | "Cyan" -> Some 36
  | "Gray" -> Some 37
  | "DarkGray" -> Some 90
  | "LightRed" -> Some 91
  | "LightGreen" -> Some 92
  | "LightYellow" -> Some 93
  | "LightBlue" -> Some 94
  | "LightMagenta" -> Some 95
  | "LightCyan" -> Some 96
  | "White" -> Some 97
  | _ -> None

let color_sgr_params ~foreground = function
  | B.Reset -> [ if foreground then 39 else 49 ]
  | B.Named name ->
      (match named_fg name with
       | Some code -> [ if foreground then code else code + 10 ]
       | None -> [ if foreground then 39 else 49 ])
  | B.Indexed n -> [ (if foreground then 38 else 48); 5; n land 0xFF ]
  | B.Rgb (r, g, b) ->
      [ (if foreground then 38 else 48); 2; r land 0xFF; g land 0xFF;
        b land 0xFF ]

let csi params final =
  "\x1b["
  ^ String.concat ";" (List.map string_of_int params)
  ^ final

(* Byte rendering of one paint command (crossterm
   encoding).  SetColors is one CSI carrying fg then bg
   parameters: style state changes for a cell are a
   single sequence, never fg and bg separately. *)
let render_command = function
  | Move_to (x, y) -> csi [ y + 1; x + 1 ] "H"
  | Print s -> s
  | Set_attribute attr -> csi [ attribute_sgr attr ] "m"
  | Set_colors (fg, bg) ->
      csi
        (color_sgr_params ~foreground:true fg
        @ color_sgr_params ~foreground:false bg)
        "m"
  | Set_foreground fg -> csi (color_sgr_params ~foreground:true fg) "m"
  | Set_background bg -> csi (color_sgr_params ~foreground:false bg) "m"
  | Clear_until_new_line -> "\x1b[K"
  | Osc8_open destination -> "\x1b]8;;" ^ destination ^ "\x07"
  | Osc8_close -> "\x1b]8;;\x07"

let render_commands commands =
  String.concat "" (List.map render_command commands)

(* ---- OSC 8 symbol packing (custom_terminal.rs) ---- *)

(* mark_hyperlink_cells packs the destination into the
   cell symbol itself; draw() unpacks it.  Exact shape:
   prefix "\x1b]8;;", destination up to the first BEL
   (non-empty), visible text, suffix "\x1b]8;;\x07".
   Anything else is a plain symbol. *)
let osc8_hyperlink_parts symbol =
  let prefix = "\x1b]8;;" and suffix = "\x1b]8;;\x07" in
  let n = String.length symbol in
  let starts p =
    let m = String.length p in
    n >= m && String.sub symbol 0 m = p
  in
  let ends p =
    let m = String.length p in
    n >= m && String.sub symbol (n - m) m = p
  in
  if not (starts prefix && ends suffix) then None
  else
    let content_start = String.length prefix in
    let content_end = n - String.length suffix in
    if content_end < content_start then None
    else
      let content =
        String.sub symbol content_start (content_end - content_start)
      in
      match String.index_opt content '\x07' with
      | None -> None
      | Some bel ->
          let destination = String.sub content 0 bel in
          if destination = "" then None
          else
            Some
              ( destination,
                String.sub content (bel + 1)
                  (String.length content - bel - 1) )

let pack_osc8_symbol destination visible =
  "\x1b]8;;" ^ destination ^ "\x07" ^ visible ^ "\x1b]8;;\x07"

(* ---- ModifierDiff::queue ---- *)

(* Removed attributes first, in fixed order (NoReverse,
   NormalIntensity, NoItalic, NoUnderline, NotCrossedOut,
   NoBlink), then added (Reverse, Bold, Italic,
   Underlined, Dim, CrossedOut, SlowBlink, RapidBlink).
   SGR 22 (NormalIntensity) clears bold and dim together,
   so removing either re-adds whichever intensity the
   target retains.  Modifier::HIDDEN has no arm in
   upstream ModifierDiff: hidden toggles emit nothing
   (registered delta, COVERAGE.md). *)
let modifier_diff ~from ~to_ =
  let removed = from land lnot to_ in
  let added = ref (to_ land lnot from) in
  let out = ref [] in
  let push attr = out := Set_attribute attr :: !out in
  if removed land B.mod_reversed <> 0 then push No_reverse;
  let intensity = B.mod_bold lor B.mod_dim in
  if removed land intensity <> 0 then begin
    push Normal_intensity;
    added := !added lor (to_ land intensity)
  end;
  if removed land B.mod_italic <> 0 then push No_italic;
  if removed land B.mod_underlined <> 0 then push No_underline;
  if removed land B.mod_crossed_out <> 0 then push Not_crossed_out;
  if removed land (B.mod_slow_blink lor B.mod_rapid_blink) <> 0 then
    push No_blink;
  if !added land B.mod_reversed <> 0 then push Reverse;
  if !added land B.mod_bold <> 0 then push Bold;
  if !added land B.mod_italic <> 0 then push Italic;
  if !added land B.mod_underlined <> 0 then push Underlined;
  if !added land B.mod_dim <> 0 then push Dim;
  if !added land B.mod_crossed_out <> 0 then push Crossed_out;
  if !added land B.mod_slow_blink <> 0 then push Slow_blink;
  if !added land B.mod_rapid_blink <> 0 then push Rapid_blink;
  List.rev !out

(* ---- draw(): DrawCommand list -> paint commands ---- *)

type draw_stats = {
  moves : int; (* Move_to emitted *)
  prints : int; (* Print(symbol) emitted, one per Put *)
  style_changes : int; (* Set_colors emitted *)
  modifier_changes : int; (* cells whose modifier differed *)
  osc8_opens : int;
  osc8_closes : int;
  clears : int;
}

(* The state machine, 1:1: fg/bg/modifier start Reset/
   empty, last_pos None, no active hyperlink.  Per
   command, in order:
   1. hyperlink destination of this command (ClearToEnd:
      none); if it changed and one was active, close it
      BEFORE any cursor move;
   2. MoveTo unless last_pos is exactly (x-1, y) -- the
      machine assumes the previous print advanced one
      column; a wide cell (cell_width > 1) resets
      last_pos to None after printing, forcing a move
      for the next command wherever it is;
   3. Put: ModifierDiff if modifier changed, then one
      SetColors if either colour changed (both colours
      always sent together; suppressed entirely when
      colour is disabled, because crossterm's disabled
      colour emits an empty SGR that would also reset
      non-colour attributes -- fg/bg state then stays
      Reset and is never updated), then OSC 8 open if
      the destination changed to a new one, then
      Print(visible symbol);
      ClearToEnd: Reset attribute, modifier/fg/bg state
      back to empty/Reset, Clear(UntilNewLine);
   4. active hyperlink updated last.
   After all commands: close any active hyperlink, then
   unconditionally SetForeground(Reset),
   SetBackground(Reset), SetAttribute(Reset) -- even for
   an empty command list.  Symbols are never coalesced:
   one Print per Put, merging happens only in style
   state (unchanged style emits nothing) and in the
   buffered writer flushed once per frame. *)
let draw ?(color_enabled = true) commands =
  let fg = ref B.Reset and bg = ref B.Reset in
  let modifier = ref 0 in
  let last_pos = ref None in
  let active_hyperlink = ref None in
  let out = ref [] in
  let stats =
    ref
      { moves = 0; prints = 0; style_changes = 0; modifier_changes = 0;
        osc8_opens = 0; osc8_closes = 0; clears = 0 }
  in
  let emit cmd = out := cmd :: !out in
  List.iter
    (fun command ->
      let x, y =
        match command with
        | B.Put (x, y, _) -> (x, y)
        | B.Clear_to_end (x, y) -> (x, y)
      in
      let hyperlink =
        match command with
        | B.Put (_, _, cell) -> osc8_hyperlink_parts cell.B.symbol
        | B.Clear_to_end _ -> None
      in
      let destination = Option.map fst hyperlink in
      let hyperlink_changed = !active_hyperlink <> destination in
      if hyperlink_changed && !active_hyperlink <> None then begin
        emit Osc8_close;
        stats := { !stats with osc8_closes = !stats.osc8_closes + 1 }
      end;
      let contiguous =
        match !last_pos with
        | Some (px, py) -> x = px + 1 && y = py
        | None -> false
      in
      if not contiguous then begin
        emit (Move_to (x, y));
        stats := { !stats with moves = !stats.moves + 1 }
      end;
      last_pos := Some (x, y);
      (match command with
       | B.Put (_, _, cell) ->
           if cell.B.modifier <> !modifier then begin
             List.iter emit
               (modifier_diff ~from:!modifier ~to_:cell.B.modifier);
             modifier := cell.B.modifier;
             stats :=
               { !stats with
                 modifier_changes = !stats.modifier_changes + 1 }
           end;
           if color_enabled && (cell.B.fg <> !fg || cell.B.bg <> !bg) then begin
             emit (Set_colors (cell.B.fg, cell.B.bg));
             fg := cell.B.fg;
             bg := cell.B.bg;
             stats :=
               { !stats with style_changes = !stats.style_changes + 1 }
           end;
           (match (hyperlink_changed, destination) with
            | true, Some dest ->
                emit (Osc8_open dest);
                stats := { !stats with osc8_opens = !stats.osc8_opens + 1 }
            | _ -> ());
           let symbol =
             match hyperlink with
             | Some (_, visible) -> visible
             | None -> cell.B.symbol
           in
           emit (Print symbol);
           stats := { !stats with prints = !stats.prints + 1 };
           if B.cell_width cell > 1 then last_pos := None
       | B.Clear_to_end _ ->
           emit (Set_attribute Reset_attribute);
           modifier := 0;
           fg := B.Reset;
           bg := B.Reset;
           emit Clear_until_new_line;
           stats := { !stats with clears = !stats.clears + 1 });
      if hyperlink_changed then active_hyperlink := destination)
    commands;
  if !active_hyperlink <> None then begin
    emit Osc8_close;
    stats := { !stats with osc8_closes = !stats.osc8_closes + 1 }
  end;
  emit (Set_foreground B.Reset);
  emit (Set_background B.Reset);
  emit (Set_attribute Reset_attribute);
  (List.rev !out, !stats)

(* flush: diff previous->current, execute.  Command
   order into draw() is diff_buffers order: ClearToEnd
   commands first (row order), then Puts sorted by
   (y, x) with covered-space swaps -- so a row's tail
   erase is painted before any cell of the frame, and
   style state resets at each clear. *)
let flush ?color_enabled previous current =
  draw ?color_enabled (B.diff_buffers previous current)

(* flush_updates bookkeeping: last_known_cursor_pos
   becomes the position of the LAST Put in the list
   (its x, y -- not advanced by the glyph width), or is
   unchanged when the frame has no Put. *)
let last_put_position commands =
  List.fold_left
    (fun acc command ->
      match command with B.Put (x, y, _) -> Some (x, y) | _ -> acc)
    None commands

(* ---- frame order (Terminal::draw_with_size) ---- *)

type cursor_style =
  | Default_user_shape
  | Other_cursor_style of string (* SetCursorStyle payload *)

type frame_op =
  | Resize_if_needed
  | Render_callback (* fills current buffer + Frame fields *)
  | Delete_retained_images (* kitty delete / sixel invalidate *)
  | Compute_diff (* diff_buffers(previous, current) *)
  | Hide_cursor
  | Flush_updates (* draw() into the buffered backend *)
  | Move_images (* SavePosition/MoveTo/kitty move/Restore *)
  | Redraw_images (* image.draw after text *)
  | Set_cursor_style_op
  | Set_cursor_position_op of (int * int)
  | Show_cursor
  | Swap_buffers (* reset previous, flip current index *)
  | Backend_flush (* single flush of the buffered writer *)

type frame_input = {
  size_changed : bool;
  updates_empty : bool;
  hidden_cursor : bool; (* Terminal.hidden_cursor state *)
  cursor_position : (int * int) option; (* Frame.cursor_position *)
  hidden_cursor_position : (int * int) option;
  cursor_style : cursor_style;
  cursor_style_changed : bool; (* an override was published before *)
  moved_images : int;
  redraw_images : int;
}

(* Exact order: resize check, render callback, retained
   image deletion, diff, hide cursor only when there is
   something to paint and it is not already hidden,
   flush updates, image moves/redraws after text (frame
   graphics before the synchronized frame commits),
   cursor resolution, swap buffers, one backend flush.
   Cursor: None hides (if shown) and still positions at
   the hidden IME anchor when given; Some sets style
   first when it changed or is non-default, then
   position, then show.  Note swap happens BEFORE the
   flush: the bytes are already queued in the backend
   buffer, swapping only exchanges which buffer the next
   frame renders into (the just-painted one becomes
   previous after its reset -- see swap_buffers). *)
let frame_plan input =
  let ops = ref [] in
  let push op = ops := op :: !ops in
  if input.size_changed then push Resize_if_needed;
  push Render_callback;
  push Delete_retained_images;
  push Compute_diff;
  if (not input.updates_empty) && not input.hidden_cursor then
    push Hide_cursor;
  push Flush_updates;
  if input.moved_images > 0 then push Move_images;
  if input.redraw_images > 0 then push Redraw_images;
  (match input.cursor_position with
   | None ->
       if not input.hidden_cursor then push Hide_cursor;
       (match input.hidden_cursor_position with
        | Some pos -> push (Set_cursor_position_op pos)
        | None -> ())
   | Some pos ->
       if
         input.cursor_style_changed
         || input.cursor_style <> Default_user_shape
       then push Set_cursor_style_op;
       push (Set_cursor_position_op pos);
       push Show_cursor);
  push Swap_buffers;
  push Backend_flush;
  List.rev !ops

(* Image redraw trigger: a retained image redraws when
   any Put lands inside its area, or a ClearToEnd starts
   on one of its rows left of its right edge; new images
   (no terminal id) always draw; moved images do not
   redraw. *)
let image_needs_redraw ~area:(ax, ay, aw, ah) commands =
  List.exists
    (fun command ->
      match command with
      | B.Put (x, y, _) -> x >= ax && x < ax + aw && y >= ay && y < ay + ah
      | B.Clear_to_end (x, y) -> y >= ay && y < ay + ah && x < ax + aw)
    commands

(* ---- buffer lifecycle ---- *)

(* swap_buffers: previous buffer is reset (all cells
   default) and the current index flips; the buffer just
   painted becomes the new previous WITHOUT reset --
   wait, upstream resets previous_buffer_mut() then
   flips, so the old previous (now current) is blank for
   the next render callback and the painted buffer
   becomes previous intact for the next diff. *)
let swap_buffers ~previous ~current =
  B.reset previous;
  (current, previous)

(* invalidate_viewport: reset previous and mark every
   cell AlwaysUpdate, so even default-style spaces
   repaint over stale terminal content. *)
let invalidate_viewport previous =
  B.reset previous;
  Array.iter
    (fun cell -> cell.B.diff_option <- B.Diff_always_update)
    previous.B.cells

(* mark_pet_placeholders: AlwaysUpdate on the previous
   buffer under the pet sprite, so the next diff
   restores text when the sprite moves. *)
let mark_always_update buffer positions =
  List.iter
    (fun (x, y) ->
      if
        x >= buffer.B.x && x < buffer.B.x + buffer.B.width
        && y >= buffer.B.y && y < buffer.B.y + buffer.B.height
      then (B.get buffer x y).B.diff_option <- B.Diff_always_update)
    positions

(* set_viewport_area: resize both buffers to the area
   (ratatui Buffer::resize keeps overlapping content,
   blanks the rest), clamp visible history rows to the
   viewport top, invalidate cursor state on change. *)
let resize_buffer buffer ~x ~y ~width ~height =
  let next = B.make ~x ~y ~width ~height in
  for cy = 0 to height - 1 do
    for cx = 0 to width - 1 do
      let gx = x + cx and gy = y + cy in
      if
        gx >= buffer.B.x && gx < buffer.B.x + buffer.B.width
        && gy >= buffer.B.y && gy < buffer.B.y + buffer.B.height
      then next.B.cells.((cy * width) + cx) <- B.copy_cell (B.get buffer gx gy)
    done
  done;
  next

(* ---- clear family (byte shapes) ---- *)

(* clear_after_position: move, Clear(AfterCursor) =
   CSI J, invalidate viewport.  clear() is the same at
   the viewport origin, no-op on an empty viewport. *)
let clear_after_position_bytes (x, y) =
  render_command (Move_to (x, y)) ^ "\x1b[J"

(* clear_visible_screen: home, Clear(All) = CSI 2J,
   home again, flush, history rows reset, invalidate. *)
let clear_visible_screen_bytes =
  render_command (Move_to (0, 0)) ^ "\x1b[2J"
  ^ render_command (Move_to (0, 0))

(* clear_scrollback_and_visible_screen_ansi: one write:
   reset scroll region, reset style, home, clear screen,
   purge scrollback (CSI 3J), home; flush; cursor known
   at (0,0); history rows reset; invalidate. *)
let clear_scrollback_bytes = "\x1b[r\x1b[0m\x1b[H\x1b[2J\x1b[3J\x1b[H"

(* Cursor visibility/style primitives (crossterm Hide /
   Show; Codex_terminal carries the same constants). *)
let hide_cursor_bytes = Codex_terminal.hide_cursor
let show_cursor_bytes = Codex_terminal.show_cursor

(* Synchronized output (DECSET 2026) brackets a frame
   where the caller enables it; constants from
   Codex_terminal.  draw_with_size itself does not emit
   them -- the wrapping lives in the tui.rs frame loop
   (registered in COVERAGE.md). *)
let sync_begin_bytes = Codex_terminal.sync_output_begin
let sync_end_bytes = Codex_terminal.sync_output_end

(* ---- style-merge accounting ---- *)

(* How much merging a command list gets: runs of Puts
   sharing (fg, bg, modifier) and contiguous positions
   paint with no intervening style/move commands.  This
   is the observable the goldens pin: same-style runs
   cost one SetColors + one Print per cell. *)
type merge_run = {
  run_start : int * int;
  run_cells : int;
  run_fg : B.color;
  run_bg : B.color;
  run_modifier : int;
}

let merge_runs commands =
  let runs = ref [] in
  let current = ref None in
  let flush () =
    match !current with
    | Some run -> runs := run :: !runs; current := None
    | None -> ()
  in
  List.iter
    (fun command ->
      match command with
      | B.Clear_to_end _ -> flush ()
      | B.Put (x, y, cell) ->
          (match !current with
           | Some run
             when run.run_fg = cell.B.fg && run.run_bg = cell.B.bg
                  && run.run_modifier = cell.B.modifier
                  && y = snd run.run_start
                  && x = fst run.run_start + run.run_cells ->
               current := Some { run with run_cells = run.run_cells + 1 }
           | _ ->
               flush ();
               current :=
                 Some
                   { run_start = (x, y); run_cells = 1;
                     run_fg = cell.B.fg; run_bg = cell.B.bg;
                     run_modifier = cell.B.modifier }))
    commands;
  flush ();
  List.rev !runs
