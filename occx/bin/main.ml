(* occx P0 skeleton entry point.  Dispatch only: every real
   subcommand is an explicit not-yet-implemented stub so the
   skeleton can never be mistaken for a working Codex. *)

open Occx_lib

let () =
  let argv = List.tl (Array.to_list Sys.argv) in
  match Codex_cli.parse argv with
  | Codex_cli.Help -> print_string Codex_cli.help_text
  | Codex_cli.Version -> print_endline Codex_version.version_line
  | Codex_cli.Command_help c -> print_string (Codex_cli.command_help_text c)
  | Codex_cli.Unknown_command name ->
      prerr_string (Codex_cli.unknown_command_text name);
      exit 2
  | Codex_cli.Interactive_stub ->
      prerr_endline
        "occx P0 skeleton: interactive TUI not yet implemented (upstream \
         baseline 52baeae). Run with --help.";
      exit 1
  | Codex_cli.Run (c, _args) -> (
      match Codex_home.find_codex_home () with
      | Error err ->
          prerr_endline err;
          exit 1
      | Ok _home ->
          Printf.eprintf
            "occx P0 skeleton: '%s' not yet implemented (upstream baseline \
             %s).\n"
            c.Codex_cli.name Codex_version.upstream_baseline;
          exit 1)
