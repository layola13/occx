(* App-level state (above ChatWidget).
   Upstream: codex-rs/tui/src/app.rs (App: thread_views,
   overlay, keymap, enhanced_keys_supported, config,
   pending_update_action, reconnect, ...) + app_event.rs
   (AppEvent) + tui.rs (terminal lifecycle).
   Single-thread loop state; clear/redraw + resize
   reflow effects.
   ococ reuse: lib/mini.ml run loop + lib/tui_notty.ml
   terminal probe/render at wiring time.
   Surfaces: Codex_onboarding_resume_pager (onboarding/resume/pager),
   events: Codex_app_event (second pass).
   Remaining: thread switching wiring — app.rs, app/. *)

type overlay = No_overlay | Transcript | Diff | Analytics

type t = {
  chat : Codex_chatwidget.t;
  overlay : overlay;
  enhanced_keys_supported : bool;
  should_quit : bool;
  terminal_width : int;
  terminal_height : int;
}

let create ~width ~height =
  {
    chat = Codex_chatwidget.create ();
    overlay = No_overlay;
    enhanced_keys_supported = false;
    should_quit = false;
    terminal_width = width;
    terminal_height = height;
  }

type effect =
  | Chat_effect of Codex_chatwidget.effect
  | Exit
  | Clear_and_redraw (* clear screen, re-insert scrollback *)
  | Reflow of int (* resize: rewrap scrollback at width *)

let handle_key t ev =
  let open Codex_key in
  if
    t.overlay <> No_overlay && ev.code = Esc
    && not (Codex_approval.is_active t.chat.approval)
  then
    (* Esc closes the overlay first (pager key routing);
       it must not fall through to the chat Esc arm /
       backtrack while the transcript is showing. *)
    ({ t with overlay = No_overlay }, [])
  else if action_pressed "app" "open_transcript" ev then
    let overlay =
      match t.overlay with Transcript -> No_overlay | _ -> Transcript
    in
    ({ t with overlay }, [])
  else if action_pressed "app" "clear_terminal" ev then
    (t, [ Clear_and_redraw ])
  else if action_pressed "app" "toggle_raw_output" ev then
    ( {
        t with
        chat =
          {
            t.chat with
            raw_output_mode = not t.chat.raw_output_mode;
          };
      },
      [] )
  else
    let chat, effects = Codex_chatwidget.handle_key t.chat ev in
    let should_quit =
      t.should_quit
      || List.exists
           (function Codex_chatwidget.Quit -> true | _ -> false)
           effects
    in
    ( { t with chat; should_quit },
      List.map (fun e -> Chat_effect e) effects
      @ if should_quit then [ Exit ] else [] )

(* Resize: record the new size and ask the loop to reflow
   scrollback at the new width (transcript_reflow.rs;
   Codex_render.reflow_scrollback does the rewrap, the
   loop clears and re-inserts). Same-size resize is a
   no-op. *)
let handle_resize t ~width ~height =
  if width = t.terminal_width && height = t.terminal_height then (t, [])
  else
    ( { t with terminal_width = width; terminal_height = height },
      [ Reflow width ] )
