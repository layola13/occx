(* cxu-permission plugin core: switch the permission mode
   mid-conversation.

   ococ (like opencode) has exactly two permission modes
   (lib/permission.ml [mode], cli.json session.permissions):

   - "prompt"     ask per action (the default)
   - "autoaccept" full access / safe bypass: non-required
                  asks are auto-approved once, while
                  explicit denies and required requests
                  still prompt -- command safeguards remain
                  active, matching cxu's "Full Access / Safe
                  Bypass" wording (codex-react-ui
                  newChat.dangerDescription).

   Switching writes cli.json session.permissions (only that
   entry; the rest of the file is preserved) so the choice
   survives restarts, and the TUI part returns a generic
   permission-mode request so the host applies it to the
   live session immediately -- no restart, same
   conversation. No hooks: the system prompt and tool
   surface are never touched. *)

type mode = Prompt | Autoaccept

let string_of_mode = function
  | Prompt -> "prompt"
  | Autoaccept -> "autoaccept"

let label_of_mode = function
  | Prompt -> "Ask (prompt)"
  | Autoaccept -> "Full Access / Safe Bypass (autoaccept)"

let description_of_mode = function
  | Prompt -> "Permission requests ask you per action"
  | Autoaccept ->
      "No per-action prompts; explicit denies and required \
       requests still prompt, command safeguards remain active"

let mode_of_string text =
  match String.lowercase_ascii (String.trim text) with
  | "prompt" | "ask" | "safe" | "safer" | "manual" -> Some Prompt
  | "autoaccept" | "auto" | "full" | "full-access" | "yolo"
  | "bypass" | "danger" ->
      Some Autoaccept
  | _ -> None

let config_dir () =
  match Sys.getenv_opt "XDG_CONFIG_HOME" with
  | Some dir when dir <> "" -> Filename.concat dir "opencode"
  | _ ->
      Filename.concat
        (Filename.concat (Sys.getenv "HOME") ".config")
        "opencode"

let cli_config_path () =
  match Sys.getenv_opt "CXU_PERMISSION_CLI_CONFIG" with
  | Some path when path <> "" -> path
  | _ -> Filename.concat (config_dir ()) "cli.json"

let mkdir_p dir =
  let rec go path =
    if path <> "" && path <> "/" && not (Sys.file_exists path)
    then begin
      go (Filename.dirname path);
      try Unix.mkdir path 0o755 with Unix.Unix_error _ -> ()
    end
  in
  go dir

let read_file path =
  let ic = open_in_bin path in
  let buf = Buffer.create 4096 in
  (try
     while true do
       Buffer.add_channel buf ic 4096
     done
   with End_of_file -> ());
  close_in ic;
  Buffer.contents buf

let write_file path text =
  mkdir_p (Filename.dirname path);
  let tmp = path ^ ".tmp" in
  let oc = open_out_bin tmp in
  output_string oc text;
  close_out oc;
  Unix.rename tmp path

let fields_of = function Json.Object fields -> fields | _ -> []

let set_field name value json =
  Json.Object
    ((name, value)
    :: List.filter (fun (key, _) -> key <> name) (fields_of json))

let load_cli_config () =
  let path = cli_config_path () in
  if Sys.file_exists path then
    match Json.parse (read_file path) with
    | Ok (Json.Object _ as json) -> Ok json
    | Ok _ -> Error (path ^ " is not a JSON object; not touching it")
    | Error _ -> Error (path ^ " is not valid JSON; not touching it")
  else Ok (Json.Object [])

let current_mode () =
  match load_cli_config () with
  | Error _ -> Prompt
  | Ok json -> (
      match List.assoc_opt "session" (fields_of json) with
      | Some session -> (
          match
            List.assoc_opt "permissions" (fields_of session)
          with
          | Some (Json.String "autoaccept") -> Autoaccept
          | _ -> Prompt)
      | None -> Prompt)

let set_mode mode =
  match load_cli_config () with
  | Error message -> Error message
  | Ok json ->
      let session =
        match List.assoc_opt "session" (fields_of json) with
        | Some (Json.Object _ as session) -> session
        | _ -> Json.Object []
      in
      let session =
        set_field "permissions"
          (Json.String (string_of_mode mode))
          session
      in
      let json = set_field "session" session json in
      write_file (cli_config_path ()) (Json.to_string json ^ "\n");
      Ok ()

let status_lines () =
  let mode = current_mode () in
  [
    "Permission mode: " ^ label_of_mode mode;
    description_of_mode mode;
    "Stored in cli.json session.permissions; switching \
     applies to this conversation immediately.";
    "Switch: /cxu-permission full | /cxu-permission ask | \
     /cxu-permission toggle";
  ]

let help_lines =
  [
    "/cxu-permission [full|ask|toggle|status|help]";
    "  full    Full Access / Safe Bypass (autoaccept): no \
     per-action prompts; explicit denies and required \
     requests still prompt";
    "  ask     Ask per action (prompt)";
    "  toggle  switch between the two modes";
    "  status  show the current mode";
    "Aliases: /cxu-permission-full, /cxu-permission-ask, \
     /cxu-permission-toggle, /cxu-permission-status";
    "The mode is stored in cli.json session.permissions and \
     applies immediately, mid-conversation.";
  ]

let command_names =
  [
    ( "cxu-permission",
      "Switch permission mode: full (autoaccept) / ask \
       (prompt) / toggle / status" );
    ( "cxu-permission-full",
      "Full Access / Safe Bypass: auto-accept permissions" );
    ("cxu-permission-ask", "Ask per permission request");
    ("cxu-permission-toggle", "Toggle permission mode");
    ("cxu-permission-status", "Show permission mode");
  ]

(* The mode a command asks the host to apply live, if any.
   [exec] has already persisted it; the TUI part returns
   this through the generic permission-mode request. *)
let requested_mode name input =
  let arg = String.trim input in
  match name with
  | "cxu-permission-full" -> Some Autoaccept
  | "cxu-permission-ask" -> Some Prompt
  | "cxu-permission-toggle" ->
      Some
        (match current_mode () with
         | Prompt -> Autoaccept
         | Autoaccept -> Prompt)
  | "cxu-permission" -> (
      match String.lowercase_ascii arg with
      | "" | "status" | "help" -> None
      | "toggle" ->
          Some
            (match current_mode () with
             | Prompt -> Autoaccept
             | Autoaccept -> Prompt)
      | _ -> mode_of_string arg)
  | _ -> None

let exec name input =
  match requested_mode name input with
  | Some mode -> (
      match set_mode mode with
      | Error message -> Error message
      | Ok () ->
          Ok
            [
              "Permission mode: " ^ label_of_mode mode;
              description_of_mode mode;
            ])
  | None -> (
      match name with
      | "cxu-permission-status" -> Ok (status_lines ())
      | "cxu-permission" -> (
          match String.lowercase_ascii (String.trim input) with
          | "" | "status" -> Ok (status_lines ())
          | "help" -> Ok help_lines
          | other ->
              Error
                ("unknown permission mode \"" ^ other
               ^ "\"; use full, ask, toggle or status"))
      | _ -> Error ("unknown command " ^ name))
