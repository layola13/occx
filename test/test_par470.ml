(* par470: composer/home rescan vs opencode v2.6.6
   (component/prompt/index.tsx textarea + maxHeight).

   Gap fixed: the prompt textarea keeps its own scrollY and moves
   it only enough to reveal the cursor -- history previous/next
   read input.scrollY + visualCursor.visualRow to decide whether
   the cursor is on the first/last visual row. ococ had no scroll
   state: the window was recomputed from the cursor row alone,
   pinning the cursor to the bottom row, so every Up through a
   draft taller than maxHeight shifted the whole view by one row
   instead of moving the cursor inside a stable window.

   The window now lives in state.prompt_scroll: render reveals
   the cursor from it, step_input normalizes it to the shown
   window before a key (direct draft replacements such as
   append/restore/editor leave it stale) and re-reveals after a
   cursor/text change, a mouse press records the shown window,
   and a tab/route switch remounts at scrollY 0.

   Rescanned without new gaps: home placeholders/footer/logo,
   prompt metadata/placeholder, autocomplete triggers/options/
   insert, /cd directory completion, history/stash/draft,
   append/remove restored prompt, paste folding and attachment
   labels, external editor, submit/queue/shell/exit words,
   frecency, prompt footer/goal/busy tabs, keybind defaults.
   Leftovers: editor-context subsystem, composer draft media
   strip, session mention ses_ link (known gaps, too large for
   this line); wheel scrolling over the textarea itself is not
   modelled (the wheel still scrolls the transcript). *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par470: " ^ name)

let entry : Tui_dialog.model_entry =
  {
    provider_id = "p0";
    provider_name = "P0";
    model_id = "m1";
    name = "M1";
    favorite = false;
    free = false;
    detail_text = None;
    recent_rank = None;
    favorite_rank = None;
    family = None;
    variants = [];
    facts_text = "";
    deprecated = false;
  }

(* height 36 -> maxHeight max(6, 36/3) = 12 visual rows *)
let make_state () =
  let session = Session.create_new ~title:"Par470" () in
  Session.add_user session "first question";
  let tui =
    Tui.create ~agent:"build" ~model:"m1" ~provider:"p0"
      ~directory:"/tmp/proj" ~color_enabled:false session
  in
  Tui_app.create ~width:120 ~height:36 ~models:[ entry ] tui

let draft =
  String.concat "\n"
    (List.init 20 (fun i -> Printf.sprintf "row%02d" i))

let with_draft state =
  {
    state with
    Tui_app.input =
      {
        state.Tui_app.input with
        Tui_input.text = draft;
        cursor = String.length draft;
        mode = Tui_input.Normal;
        history = [];
        autocomplete = None;
      };
  }

let visible state needle =
  Tui_app.render_lines ~width:120 ~height:36 state
  |> List.exists (fun line ->
         let rec find i =
           i + String.length needle <= String.length line
           && (String.sub line i (String.length needle) = needle
              || find (i + 1))
         in
         find 0)

let step state key = fst (Tui_app.step_input state key)

let rec steps state key n =
  if n = 0 then state else steps (step state key) key (n - 1)

let () =
  (* direct draft replacement (append/restore/editor shape):
     stored scroll is stale at 0, render reveals the cursor at
     the end: window rows 8..19 *)
  let state = with_draft (make_state ()) in
  check "stale scroll renders cursor window"
    (visible state "row08" && visible state "row19"
    && not (visible state "row07"));
  (* one Up inside the window: the window must not move (the old
     formula shifted it to rows 7..18) *)
  let state = step state Tui_input.Up in
  check "up inside window keeps scroll" (state.prompt_scroll = 8);
  check "up inside window keeps rows"
    (visible state "row08" && visible state "row19"
    && not (visible state "row07"));
  (* up to the top row of the window: still no scroll *)
  let state = steps state Tui_input.Move_up 10 in
  check "up to window top keeps scroll" (state.prompt_scroll = 8);
  (* one more Up leaves the window: scroll by exactly one *)
  let state = step state Tui_input.Move_up in
  check "up past window top scrolls one" (state.prompt_scroll = 7);
  check "scrolled window rows"
    (visible state "row07" && not (visible state "row19"));
  (* down inside the window: no scroll until the bottom row *)
  let state = steps state Tui_input.Move_down 11 in
  check "down to window bottom keeps scroll"
    (state.prompt_scroll = 7);
  let state = step state Tui_input.Move_down in
  check "down past window bottom scrolls one"
    (state.prompt_scroll = 8);
  (* typing at the end does not scroll *)
  let state = step state (Tui_input.Char "x") in
  check "typing at end keeps scroll" (state.prompt_scroll = 8);
  (* a key that moves neither cursor nor text never scrolls *)
  let state = step state Tui_input.Escape in
  check "escape keeps scroll" (state.prompt_scroll = 8);
  (* buffer home/end reveal from the current window *)
  let state = step state Tui_input.Buffer_home in
  check "buffer home scrolls to top" (state.prompt_scroll = 0);
  let state = step state Tui_input.Buffer_end in
  check "buffer end scrolls to bottom" (state.prompt_scroll = 8);
  (* clearing the draft resets the window *)
  let state =
    {
      state with
      Tui_app.input =
        {
          state.Tui_app.input with
          Tui_input.text = "";
          cursor = 0;
        };
    }
  in
  let state = step state (Tui_input.Char "h") in
  check "short draft scroll is zero" (state.prompt_scroll = 0);
  (* tab switch remounts the textarea at scrollY 0, then the
     restored cursor is revealed from there *)
  let state = with_draft (make_state ()) in
  let state = step state Tui_input.Up in
  check "pre-switch scroll" (state.prompt_scroll = 8);
  let other = Session.create_new ~title:"Other" () in
  Session.add_user other "elsewhere";
  let state = Tui_app.switch_session state other in
  check "switch resets scroll" (state.prompt_scroll = 0);
  print_endline "par470 ok"
