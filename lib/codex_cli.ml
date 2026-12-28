(* Top-level command surface, transcribed from upstream
   codex-rs/cli/src/main.rs (MultitoolCli / Subcommand enum) at
   baseline 52baeae.  Order, names (clap kebab-case), visible
   alias, hidden flags and about lines follow the enum; the
   macOS/Windows-only [app] command is omitted on Linux, as
   upstream cfg-gates it.  Frozen copy: fixtures/golden/cli-commands.txt;
   conformance/run.sh diffs the two. *)

type command = {
  name : string;
  alias : string option;
  hidden : bool;
  about : string;
}

let commands =
  [
    { name = "agents"; alias = None; hidden = false;
      about = "Open the agent command center to browse and switch sessions." };
    { name = "tcp-tunnel"; alias = None; hidden = true;
      about =
        "Internal: forward SSH stdio or a local TCP socket through an HTTP/3 \
         CONNECT proxy." };
    { name = "exec"; alias = Some "e"; hidden = false;
      about = "Run Codex non-interactively." };
    { name = "review"; alias = None; hidden = false;
      about = "Run a code review non-interactively." };
    { name = "login"; alias = None; hidden = false; about = "Manage login." };
    { name = "git-credential"; alias = None; hidden = true;
      about =
        "Supply the existing Codex login to Git's credential-helper protocol." };
    { name = "logout"; alias = None; hidden = false;
      about = "Remove stored authentication credentials." };
    { name = "mcp"; alias = None; hidden = false;
      about = "Manage external MCP servers for Codex." };
    { name = "plugin"; alias = None; hidden = false;
      about = "Manage Codex plugins." };
    { name = "app-server"; alias = None; hidden = false;
      about = "[experimental] Run the app server or related tooling." };
    { name = "remote-control"; alias = None; hidden = false;
      about =
        "[experimental] Manage the app-server daemon with remote control \
         enabled." };
    { name = "completion"; alias = None; hidden = false;
      about = "Generate shell completion scripts." };
    { name = "update"; alias = None; hidden = false;
      about = "Update Codex to the latest version." };
    { name = "doctor"; alias = None; hidden = false;
      about =
        "Diagnose local Codex installation, config, auth, and runtime health." };
    { name = "sandbox"; alias = None; hidden = false;
      about = "Run commands within a Codex-provided sandbox." };
    { name = "debug"; alias = None; hidden = false;
      about = "Debugging tools." };
    { name = "execpolicy"; alias = None; hidden = true;
      about = "Execpolicy tooling." };
    { name = "resume"; alias = None; hidden = false;
      about =
        "Resume a previous interactive session (picker by default; use --last \
         to continue the most recent)." };
    { name = "queue"; alias = None; hidden = false;
      about = "Queue a message for an existing session." };
    { name = "archive"; alias = None; hidden = false;
      about = "Archive a saved session by id or session name." };
    { name = "delete"; alias = None; hidden = false;
      about = "Permanently delete a saved session by id or session name." };
    { name = "migrate-rollouts"; alias = None; hidden = false;
      about =
        "Inspect or migrate legacy local sessions to paginated thread history." };
    { name = "migrate-nfs-db"; alias = None; hidden = false;
      about =
        "[experimental] Migrate configured SQLite databases to DELETE mode in \
         place." };
    { name = "unarchive"; alias = None; hidden = false;
      about = "Unarchive a saved session by id or session name." };
    { name = "fork"; alias = None; hidden = false;
      about =
        "Fork a previous interactive session (picker by default; use --last to \
         fork the most recent)." };
    { name = "responses-api-proxy"; alias = None; hidden = true;
      about = "Internal: run the responses API proxy." };
    { name = "exec-server"; alias = None; hidden = false;
      about = "[EXPERIMENTAL] Run the standalone exec-server service." };
    { name = "features"; alias = None; hidden = false;
      about = "Inspect feature flags." };
  ]

let find_command name =
  List.find_opt
    (fun c -> c.name = name || c.alias = Some name)
    commands

let usage =
  "Usage: codex [OPTIONS] [PROMPT]\n       codex [OPTIONS] <COMMAND> [ARGS]"

let help_text =
  let visible = List.filter (fun c -> not c.hidden) commands in
  let width =
    List.fold_left (fun w c -> max w (String.length c.name)) 0 visible
  in
  let line c =
    let pad = String.make (width - String.length c.name) ' ' in
    match c.alias with
    | Some alias ->
        Printf.sprintf "  %s%s  %s [aliases: %s]" c.name pad c.about alias
    | None -> Printf.sprintf "  %s%s  %s" c.name pad c.about
  in
  String.concat "\n"
    ([
       "Codex CLI";
       "";
       "If no subcommand is specified, options will be forwarded to the \
        interactive CLI.";
       "";
       usage;
       "";
       "Commands:";
     ]
    @ List.map line visible
    @ [
        "  help"
        ^ String.make (width - 4) ' '
        ^ "  Print this message or the help of the given subcommand(s)";
        "";
        "Options:";
        "  -h, --help     Print help";
        "  -V, --version  Print version";
      ])
  ^ "\n"

type action =
  | Help
  | Version
  | Command_help of command
  | Run of command * string list
  | Unknown_command of string
  | Interactive_stub

let parse argv =
  match argv with
  | [] -> Interactive_stub
  | ("-h" | "--help") :: _ -> Help
  | ("-V" | "--version") :: _ -> Version
  | "help" :: [] -> Help
  | "help" :: name :: _ -> (
      match find_command name with
      | Some c -> Command_help c
      | None -> Unknown_command name)
  | name :: rest -> (
      match find_command name with
      | Some c -> Run (c, rest)
      | None -> Unknown_command name)

let command_help_text c =
  Printf.sprintf "%s\n\nUsage: codex %s [OPTIONS]\n" c.about c.name

let unknown_command_text name =
  Printf.sprintf "error: unrecognized subcommand '%s'\n\n%s\n" name usage
