(* App-level state (above ChatWidget).
   Upstream: codex-rs/tui/src/app.rs (App: thread_views,
   overlay, keymap, enhanced_keys_supported, config,
   pending_update_action, reconnect, ...) + app_event.rs
   (AppEvent) + tui.rs (terminal lifecycle).
   First pass: single-thread minimal loop state; multi-
   thread/sidebar/overlay surfaces are named STUBs.
   ococ reuse: lib/mini.ml run loop + lib/tui_notty.ml
   terminal probe/render at wiring time.
   STUB: thread switching, transcript/diff overlays,
   onboarding, resume picker — app.rs, app/, onboarding/,
   resume_picker.rs, pager_overlay.rs. *)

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

type effect = Chat_effect of Codex_chatwidget.effect | Exit

let handle_key t ev =
  let open Codex_key in
  if action_pressed "app" "open_transcript" ev then
    let overlay =
      match t.overlay with Transcript -> No_overlay | _ -> Transcript
    in
    ({ t with overlay }, [])
  else if action_pressed "app" "clear_terminal" ev then (t, [])
    (* STUB: clear + redraw scrollback, app.rs *)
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

let handle_resize t ~width ~height =
  (* STUB: scrollback reflow on resize — highest-risk item,
     upstream transcript_reflow.rs / insert_history.rs *)
  { t with terminal_width = width; terminal_height = height }
