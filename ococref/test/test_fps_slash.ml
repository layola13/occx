(* /fps on|off|status (user addition): parse, registry,
   mini routing, cli.json debug.show_fps schema/persist. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("fps_slash: " ^ name)

let () =
  check "bare is status"
    (Tui_app.parse_fps_command "" = Tui_app.Fps_status);
  check "status" (Tui_app.parse_fps_command " status " = Tui_app.Fps_status);
  check "on" (Tui_app.parse_fps_command "ON" = Tui_app.Fps_on);
  check "off" (Tui_app.parse_fps_command "off" = Tui_app.Fps_off);
  check "usage" (Tui_app.parse_fps_command "maybe" = Tui_app.Fps_usage);
  check "usage text" (Tui_app.fps_usage = "Usage: /fps on|off|status");
  Tui_app.set_debug_fps true;
  check "set on" (Tui_app.debug_fps_is_enabled ());
  check "status on"
    (Tui_app.fps_status_message true
     = "Show FPS is on. /fps on|off to change.");
  Tui_app.set_debug_fps false;
  check "set off" (not (Tui_app.debug_fps_is_enabled ()));
  (* config value applies only without the env override *)
  Tui_app.apply_config_show_fps (Some true);
  check "config applies"
    (Sys.getenv_opt "OPENCODE_DEBUG_FPS" <> None
    || Tui_app.debug_fps_is_enabled ());
  Tui_app.set_debug_fps false;
  (* slash registry: arguments command, App context *)
  (match Tui_slash.resolve "fps" with
   | Some command ->
       check "registry id" (command.Tui_slash.id = "fps.toggle");
       check "registry arguments" command.Tui_slash.arguments
   | None -> check "registry resolves" false);
  check "mini builtin"
    (List.mem_assoc "fps" Tui_slash.mini_builtins);
  check "mini bare" (Mini.fps_command_args "/fps" = Some "");
  check "mini on" (Mini.fps_command_args " /fps on " = Some "on");
  check "mini not fps" (Mini.fps_command_args "/fpsx" = None);
  check "mini memory untouched"
    (Mini.memory_command_args "/memory on" = Some "on");
  (* cli.json schema keeps debug.show_fps and update persists it *)
  let dir = Filename.temp_file "fps-slash" "" in
  Sys.remove dir;
  Unix.mkdir dir 0o755;
  let path = Filename.concat dir "cli.json" in
  let config = Tui_effects.load_config path in
  let _config, error =
    Tui_effects.update_config_result ~path config (fun current ->
        Tui_effects.set_path current [ "debug"; "show_fps" ]
          (Json.Bool true))
  in
  check "persist no error" (error = None);
  let reloaded = Tui_effects.load_config path in
  check "persist roundtrip"
    (Tui_effects.get_path reloaded [ "debug"; "show_fps" ]
     = Some (Json.Bool true));
  print_endline "test_fps_slash ok"
