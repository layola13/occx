(* par253: settings/status/LSP diagnostics/animations dialogs
   parity vs upstream v2.6.6.
   Sources (text only): packages/tui/src/component/dialog-config.tsx
   (Settings), dialog-status.tsx (Status), app.tsx
   (opencode.settings/status, app.toggle.animations),
   component/spinner.tsx + prompt/index.tsx + session-tabs.tsx
   (animations off forms), routes/session/index.tsx
   Diagnostics/parseDiagnostics, util/path.ts normalizePath,
   config/index.tsx update() + cli config.ts failure message.

   Gaps fixed:
   - config.animations was stored/toggled but never reached the
     transcript/prompt/tab spinners: Tui.state now carries it
     (?? true), wiring seeds it, Settings change and
     app.toggle.animations apply live to tui+sidebar, and
     Tui_live/Tui_app pass it to message/prompt/tab rendering
     (busy tab holds the spinner's first frame, marquee stills).
   - DialogStatus rendered plain text: now colored bullet
     (success/error/warning/muted), bold name, muted detail,
     word-wrap with hanging indent in both renderers; failed
     with no error shows the empty error, not "failed".
   - LSP diagnostics: a blank row was inserted before them
     (BlockTool children have no gap), float line/character were
     truncated instead of JS-number printed, and the lookup key
     was not normalizePath'd on win32 (relative/forward-slash
     input paths missed the server-keyed map).
   - Settings save failure was silent and the optimistic value
     stuck: save_setting_result surfaces "Failed to update CLI
     config", wiring toasts it and reverts the stored lookup
     (Settings dialog footer rebuilds, filter/selection kept). *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par253: " ^ name)

let contains haystack needle =
  let n = String.length needle and h = String.length haystack in
  let rec go i =
    i + n <= h && (String.sub haystack i n = needle || go (i + 1))
  in
  n = 0 || go 0

let stored_of pairs (setting : Tui_dialogs.setting) =
  List.assoc_opt (Tui_dialogs.setting_id setting) pairs

let make_state () =
  let session = Session.create_new () in
  let tui = Tui.create ~agent:"build" ~model:"m0" ~provider:"p0" session in
  Tui_app.create tui

let server name status error : Tui_dialogs.mcp_server =
  { name; status; error; integration_id = None }

let () =
  (* --- animations: default ?? true, toggle applies live --- *)
  let state = make_state () in
  check "animations default true"
    (state.Tui_app.live.app.tui.Tui.animations = true);
  check "sidebar animations default true"
    (state.Tui_app.sidebar.Tui_sidebar.animations = true);
  let state, action =
    Tui_app.dispatch_command state "app.toggle.animations"
  in
  check "toggle action"
    (action
    = Tui_app.Setting_changed ("animations", Tui_dialogs.SBool false));
  check "toggle applies to tui"
    (state.Tui_app.live.app.tui.Tui.animations = false);
  check "toggle applies to sidebar"
    (state.Tui_app.sidebar.Tui_sidebar.animations = false);
  check "animations_enabled off" (not (Tui_app.animations_enabled state));
  let state, _ = Tui_app.dispatch_command state "app.toggle.animations" in
  check "toggle back on"
    (state.Tui_app.live.app.tui.Tui.animations = true);

  (* stored lookup sync (refresh / save-failure revert path) *)
  let state =
    Tui_app.set_settings_stored state
      (stored_of [ ("animations", Tui_dialogs.SBool false) ])
  in
  check "stored false syncs tui"
    (state.Tui_app.live.app.tui.Tui.animations = false);
  let state = Tui_app.set_settings_stored state (stored_of []) in
  check "stored absent syncs ?? true"
    (state.Tui_app.live.app.tui.Tui.animations = true);

  (* animations-off glyph forms (spinner.tsx / prompt footer /
     session-tabs TabIndicator label fallback) *)
  check "knight rider off is [⋯]"
    (Tui_message.knight_rider_line ~color:false ~animations:false ()
    = "[⋯]");
  check "spinner line off is ⋯ label"
    (Tui_message.spinner_line ~color:false ~animations:false "Working"
    = "⋯ Working");
  let busy =
    { (Tui_sidebar.make_tab "s1") with Tui_sidebar.busy = true }
  in
  check "busy tab animates"
    (Tui_sidebar.tab_marker ~frame:1 ~animations:true busy = "⠙");
  check "busy tab still first frame"
    (Tui_sidebar.tab_marker ~frame:1 ~animations:false busy = "⠋");
  check "attention outranks still spinner"
    (Tui_sidebar.tab_marker ~animations:false
       { busy with Tui_sidebar.attention = Some Tui_sidebar.Attention_question }
    = "?");

  (* Settings dialog: Animations row default display off
     (dialog-config.tsx default false) while consumers ?? true *)
  let animations_setting =
    List.find
      (fun (s : Tui_dialogs.setting) -> s.path = [ "animations" ])
      Tui_dialogs.settings
  in
  check "settings animations default off display"
    (Tui_dialogs.setting_display None animations_setting = "off");
  check "settings animations stored on display"
    (Tui_dialogs.setting_display (Some (Tui_dialogs.SBool true))
       animations_setting
    = "on");

  (* --- status dialog --- *)
  check "status empty" (Tui_dialogs.status_lines [] = [ "No MCP servers" ]);
  let servers =
    [
      server "alpha" "connected" None;
      server "beta" "failed" (Some "boom happened here");
      server "gamma" "needs_auth" (Some "no token");
      server "delta" "disabled" None;
      server "eps" "pending" None;
      server "zeta" "failed" None;
    ]
  in
  check "status lines"
    (Tui_dialogs.status_lines servers
    = [
        "6 MCP servers";
        "• alpha Connected";
        "• beta boom happened here";
        "• gamma Needs authentication: no token";
        "• delta Disabled in configuration";
        "• eps pending";
        "• zeta ";
      ]);
  check "status singular header"
    (Tui_dialogs.status_lines [ server "a" "connected" None ]
    = [ "1 MCP server"; "• a Connected" ]);
  let theme = Tui_theme.default in
  let segments = Tui_dialogs.status_segments theme servers in
  let bullet_fg row =
    match List.nth segments row with
    | first :: _ -> first.Tui_dialogs.seg_fg
    | [] -> None
  in
  check "bullet connected success"
    (bullet_fg 1 = Some theme.Tui_theme.text_feedback_success.base);
  check "bullet failed error"
    (bullet_fg 2 = Some theme.Tui_theme.text_feedback_error.base);
  check "bullet needs_auth warning"
    (bullet_fg 3 = Some theme.Tui_theme.text_feedback_warning.base);
  check "bullet disabled muted"
    (bullet_fg 4 = Some theme.Tui_theme.text_muted);
  (match List.nth segments 1 with
   | [ _bullet; name; detail ] ->
       check "name bold" (name.seg_bold && name.seg_text = "alpha");
       check "detail muted"
         (detail.seg_fg = Some theme.Tui_theme.text_muted
         && detail.seg_text = " Connected")
   | _ -> check "status segment shape" false);
  (* word wrap with hanging indent under the name *)
  let wrapped =
    Tui_dialogs.wrap_panel_segments ~width:12
      (List.nth segments 2)
  in
  let wrapped_text =
    List.map
      (fun line ->
        String.concat ""
          (List.map (fun (s : Tui_dialogs.panel_segment) -> s.seg_text) line))
      wrapped
  in
  check "status wrap hanging indent"
    (wrapped_text = [ "• beta boom"; "  happened"; "  here" ]);
  (* plain renderer carries the colors/bold and wraps *)
  let panel =
    Tui_dialogs.status_panel ~theme ~color_enabled:true
      [ server "beta" "failed" (Some (String.make 80 'x')) ]
  in
  let lines =
    Tui_dialogs.render_panel_lines ~width:60 ~height:30 panel
    |> String.concat "\n"
  in
  check "status panel bold name ansi" (contains lines "\027[1;");
  check "status panel wraps long error"
    (contains lines (String.make 40 'x'));

  (* --- LSP diagnostics --- *)
  let diag severity line character message =
    Message.Object
      [
        ("severity", severity);
        ( "range",
          Message.Object
            [
              ( "start",
                Message.Object
                  [ ("line", line); ("character", character) ] );
            ] );
        ("message", Message.String message);
      ]
  in
  let metadata path items =
    [ ("diagnostics", Message.Object [ (path, Message.Array items) ]) ]
  in
  let lines =
    Tui_message.diagnostics_lines ~color:false ~theme
      (metadata "/proj/a.ml"
         [
           diag (Message.Int 2) (Message.Int 0) (Message.Int 0) "warn";
           diag (Message.Int 1) (Message.Int 4) (Message.Int 2) "bad";
           diag (Message.Float 1.) (Message.Float 1.5) (Message.Float 0.25)
             "float pos";
           diag (Message.Int 1) (Message.Int 0) (Message.Int 0) "";
           diag (Message.Int 1) (Message.Int 9) (Message.Int 9) "third";
           diag (Message.Int 1) (Message.Int 10) (Message.Int 10) "fourth";
         ])
      "/proj/a.ml"
    |> List.map fst
  in
  check "diagnostics severity1, cap3, js numbers"
    (lines
    = [
        "Error [5:3] bad";
        "Error [2.5:1.25] float pos";
        "Error [10:10] third";
      ]);
  check "diagnostics missing path"
    ((Tui_message.diagnostics_lines ~color:false ~theme
       (metadata "/proj/a.ml"
          [ diag (Message.Int 1) (Message.Int 0) (Message.Int 0) "bad" ])
       "/proj/b.ml"
     |> List.map fst)
    = []);
  (* win32 normalizePath lookup *)
  check "win32 relative resolves"
    (Tui_message.normalize_win32_path ~cwd:"C:\\proj" "src/a.ml"
    = "C:\\proj\\src\\a.ml");
  check "win32 dotdot"
    (Tui_message.normalize_win32_path ~cwd:"C:\\proj\\src" "..\\a.ml"
    = "C:\\proj\\a.ml");
  check "win32 root relative"
    (Tui_message.normalize_win32_path ~cwd:"D:\\proj" "\\a.ml"
    = "D:\\a.ml");
  check "win32 drive relative other drive"
    (Tui_message.normalize_win32_path ~cwd:"D:\\proj" "C:a.ml"
    = "C:\\a.ml");
  check "win32 unc"
    (Tui_message.normalize_win32_path ~cwd:"C:\\proj"
       "\\\\server\\share\\a.ml"
    = "\\\\server\\share\\a.ml");
  check "win32 above root clamps"
    (Tui_message.normalize_win32_path ~cwd:"C:\\proj" "..\\..\\a.ml"
    = "C:\\a.ml");
  let lines =
    Tui_message.diagnostics_lines ~windows:true ~cwd:"C:\\proj"
      ~color:false ~theme
      (metadata "C:\\proj\\src\\a.ml"
         [ diag (Message.Int 1) (Message.Int 0) (Message.Int 0) "bad" ])
      "src/a.ml"
    |> List.map fst
  in
  check "diagnostics win32 key lookup" (lines = [ "Error [1:1] bad" ]);
  check "posix path identity"
    (Tui_message.normalize_diagnostics_path ~windows:false "src/a.ml"
    = "src/a.ml");

  (* --- settings save failure --- *)
  let dir =
    Filename.concat (Filename.get_temp_dir_name ())
      ("par253-" ^ string_of_int (Unix.getpid ()))
  in
  (try Unix.mkdir dir 0o755 with Unix.Unix_error _ -> ());
  let bad_path = Filename.concat dir "cli.json" in
  let channel = open_out_bin bad_path in
  output_string channel {|{"animations":"not-a-bool"}|};
  close_out channel;
  let config = Tui_effects.load_config bad_path in
  let _next, error =
    Tui_effects.save_setting_result ~path:bad_path config
      animations_setting (Tui_dialogs.SBool false)
  in
  check "save failure message"
    (error = Some "Failed to update CLI config");
  let good_path = Filename.concat dir "good.json" in
  let _next, error =
    Tui_effects.save_setting_result ~path:good_path
      (Json.Object []) animations_setting (Tui_dialogs.SBool false)
  in
  check "save success no error" (error = None);
  (* revert: optimistic animations=false, failure restores lookup *)
  let state = make_state () in
  let state, _ =
    Tui_app.dispatch_command state "opencode.settings"
  in
  check "settings dialog opens" (state.Tui_app.dialog <> None);
  let state =
    Tui_app.set_settings_stored state
      (stored_of [ ("animations", Tui_dialogs.SBool false) ])
  in
  check "optimistic off" (not state.Tui_app.live.app.tui.Tui.animations);
  let state =
    Tui_app.setting_save_failed state (stored_of [])
      "Failed to update CLI config"
  in
  check "revert restores animations"
    state.Tui_app.live.app.tui.Tui.animations;
  check "revert keeps settings dialog" (state.Tui_app.dialog <> None);
  check "revert toasts"
    (state.Tui_app.toast = Some "Failed to update CLI config");
  print_endline "par253 ok"
