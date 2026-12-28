(* codex-skin tui part: /codex-skin enters the Codex CLI TUI
   layout (dispatch_result mode "codex" + layout.frontend
   descriptor + Codex theme), /codex-off restores the theme and
   returns to the original opencode frontend. Skin only: no
   prompt rewriting. Inside the Codex layout frontend,
   /opencode, /codex-skin and
   /codex-off leave back (descriptor exitSlashes). *)

open Plugin_sdk

let enter_skin _input =
  Codex_skin_common.write_state { Codex_skin_common.skin = true };
  Ok [ "Codex skin on" ]

let leave_skin _input =
  Codex_skin_common.write_state { Codex_skin_common.skin = false };
  Ok [ "Codex skin off" ]

let skin_theme _input =
  let state = Codex_skin_common.read_state () in
  if state.skin then
    Some
      (Json.Object
         [
           ("name", Json.String "codex");
           ("document", Codex_skin_common.theme_document);
         ])
  else Some (Json.Object [ ("restore", Json.Bool true) ])

let skin_layout _input =
  let state = Codex_skin_common.read_state () in
  if state.skin then Some (frontend_layout_json ()) else None

let skin_mode _input =
  let state = Codex_skin_common.read_state () in
  Some (if state.skin then "codex" else "opencode")

let () =
  serve_tui
    {
      id = "codex-skin.tui";
      commands =
        [
          {
            (default_tui_command ~key:"codex-skin.toggle") with
            id = Some "codex-skin.toggle";
            title = Some "Codex skin";
            description =
              Some "Switch the TUI to the Codex CLI layout";
            slash_name = Some "codex-skin";
            run = enter_skin;
            run_theme = skin_theme;
            run_layout = skin_layout;
            run_mode = skin_mode;
          };
          {
            (default_tui_command ~key:"codex-skin.off") with
            id = Some "codex-skin.off";
            title = Some "Codex skin off";
            description =
              Some "Restore the original opencode frontend";
            slash_name = Some "codex-off";
            run = leave_skin;
            run_theme = skin_theme;
            run_mode = skin_mode;
          };
        ];
      toasts = [];
      slots = [ "append:sidebar.content" ];
      slot_texts =
        [
          ( "append",
            "sidebar.content",
            "codex-skin: /codex-skin /codex-off" );
        ];
      on_cleanup = (fun () -> ());
    }
