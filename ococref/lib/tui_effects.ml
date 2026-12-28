(* TUI dialog side effects, 1:1 opencode:
   - Settings (component/dialog-config.tsx): change() writes the
     nested path into the TUI config draft and persists it
     (config.update); a no-op value saves nothing.
   - MCP (component/dialog-mcp.tsx): space toggles connect /
     disconnect, needs_auth enters the integration sign-in flow,
     failed/needs_auth with an error opens error details.
   - Debug (component/dialog-debug.tsx): copy writes the entries
     text to the clipboard, then copied state + toast
     "Debug info copied to clipboard".
   - Rename (component/dialog-session-rename.tsx): trimmed empty
     title does nothing; otherwise session.update, dialog closes
     on success, error toast "Failed to rename session: ...".
   - Usage (component/usage.tsx): signed-out / loading / limits
     states and their verbatim lines.
   Pure decisions plus the file/clipboard executors; Tui_app emits
   actions, Tui_wiring runs them through here. *)

(* --- Settings persistence --- *)

(* dialogs/settings.rs number_value + jsonc.rs number_text: a
   whole number under 9e15 writes as an integer, any other finite
   number as JS Number.toString (shortest round-trip, so a volume
   stepped 0.2 + 0.1 writes 0.30000000000000004, not %g's 0.3),
   and NaN/Infinity become null (serde Number::from_f64). *)
let json_of_setting_value = function
  | Tui_dialogs.SBool value -> Json.Bool value
  | Tui_dialogs.SString value -> Json.String value
  | Tui_dialogs.SNumber value ->
      if not (Float.is_finite value) then Json.Null
      else if Float.is_integer value && Float.abs value < 9.0e15 then
        Json.Number (string_of_int (int_of_float value))
      else Json.Number (Json.js_number_text value)

let setting_value_of_json = function
  | Json.Bool value -> Some (Tui_dialogs.SBool value)
  | Json.String value -> Some (Tui_dialogs.SString value)
  | Json.Number raw ->
      Option.map (fun value -> Tui_dialogs.SNumber value)
        (float_of_string_opt raw)
  | _ -> None

let rec get_path json = function
  | [] -> Some json
  | key :: rest -> (
      match Json.find key json with
      | Some child -> get_path child rest
      | None -> None)

(* config.update draft mutation: intermediate non-objects are
   replaced with objects, exactly as dialog-config change(). *)
let rec set_path json path value =
  match path with
  | [] -> value
  | [ key ] -> (
      match json with
      | Json.Object fields ->
          if List.mem_assoc key fields then
            Json.Object
              (List.map
                 (fun (k, v) -> if k = key then (k, value) else (k, v))
                 fields)
          else Json.Object (fields @ [ (key, value) ])
      | _ -> Json.Object [ (key, value) ])
  | key :: rest -> (
      match json with
      | Json.Object fields ->
          let child =
            match List.assoc_opt key fields with
            | Some (Json.Object _ as child) -> child
            | _ -> Json.Object []
          in
          let child = set_path child rest value in
          if List.mem_assoc key fields then
            Json.Object
              (List.map
                 (fun (k, v) -> if k = key then (k, child) else (k, v))
                 fields)
          else Json.Object (fields @ [ (key, child) ])
      | _ -> Json.Object [ (key, set_path (Json.Object []) rest value) ])

let read_file path =
  match open_in_bin path with
  | exception Sys_error _ -> None
  | channel ->
      let text =
        Fun.protect
          ~finally:(fun () -> close_in_noerr channel)
          (fun () -> really_input_string channel (in_channel_length channel))
      in
      Some text

(* cli/src/config/config.ts mergeRecords: deep-merge records,
   overlay wins; OPENCODE_CLI_CONFIG_CONTENT (parsed as a record,
   invalid ignored) merges over the cli.json file content. *)
let rec merge_records base overlay =
  match (base, overlay) with
  | Json.Object base_fields, Json.Object overlay_fields ->
      Json.Object
        (List.fold_left
           (fun fields (key, value) ->
             match List.assoc_opt key fields with
             | Some (Json.Object _ as existing) -> (
                 match value with
                 | Json.Object _ ->
                     List.map
                       (fun (k, v) ->
                         if k = key then (k, merge_records existing value)
                         else (k, v))
                       fields
                 | _ ->
                     List.map
                       (fun (k, v) -> if k = key then (k, value) else (k, v))
                       fields)
             | Some _ ->
                 List.map
                   (fun (k, v) -> if k = key then (k, value) else (k, v))
                   fields
             | None -> fields @ [ (key, value) ])
           base_fields overlay_fields)
  | _, overlay -> overlay

(* cli/src/config/schema.ts Info = $schema + tui config Info,
   decoded with Effect Schema.decodeUnknownOption and no
   onExcessProperty option: excess fields are stripped
   (recursively), never an error; a known field with the wrong
   type/literal/constraint (JSON null included, since every
   field is Schema.optional) fails the whole decode. The
   published JSON Schema's additionalProperties:false comes from
   script/schema.ts passing onExcessProperty:"error" for the
   document only. Exceptions that keep excess: keybind
   BindingObject rest, plugins[].options, experimental values
   (bool-checked). Returns the stripped document. *)
let decode_cli_config json =
  let v_string = function Json.String _ as v -> Some v | _ -> None in
  let v_bool = function Json.Bool _ as v -> Some v | _ -> None in
  let v_literals values = function
    | Json.String value as v when List.mem value values -> Some v
    | _ -> None
  in
  let v_number check = function
    | Json.Number raw as v -> (
        match float_of_string_opt raw with
        | Some number
          when Float.is_finite number && check number ->
            Some v
        | _ -> None)
    | _ -> None
  in
  let v_int_gt0 =
    v_number (fun n -> Float.is_integer n && n > 0.)
  in
  (* Struct: object only, known fields validated, excess stripped.
     Duplicate keys keep the first, as List.assoc_opt reads. *)
  let v_struct fields = function
    | Json.Object entries ->
        let rec go seen acc = function
          | [] -> Some (Json.Object (List.rev acc))
          | (key, value) :: rest ->
              if List.mem key seen then go seen acc rest
              else (
                match List.assoc_opt key fields with
                | None -> go (key :: seen) acc rest
                | Some validate -> (
                    match validate value with
                    | Some decoded ->
                        go (key :: seen) ((key, decoded) :: acc) rest
                    | None -> None))
        in
        go [] [] entries
    | _ -> None
  in
  let v_record validate = function
    | Json.Object entries ->
        let rec go acc = function
          | [] -> Some (Json.Object (List.rev acc))
          | (key, value) :: rest -> (
              match validate value with
              | Some decoded -> go ((key, decoded) :: acc) rest
              | None -> None)
        in
        go [] entries
    | _ -> None
  in
  let show_hide = v_literals [ "show"; "hide" ] in
  (* tui config/keybind.ts BindingValue *)
  let key_stroke =
    v_struct
      [
        ("name", v_string);
        ("ctrl", v_bool);
        ("shift", v_bool);
        ("meta", v_bool);
        ("super", v_bool);
        ("hyper", v_bool);
      ]
  in
  let key_stroke value =
    match value with
    | Json.Object fields when List.mem_assoc "name" fields ->
        key_stroke value
    | _ -> None
  in
  let binding_object = function
    | Json.Object fields -> (
        match List.assoc_opt "key" fields with
        | Some key -> (
            let key_ok =
              match key with
              | Json.String _ -> true
              | _ -> key_stroke key <> None
            in
            let field_ok name validate =
              match List.assoc_opt name fields with
              | None -> true
              | Some value -> validate value <> None
            in
            if
              key_ok
              && field_ok "event" (v_literals [ "press"; "release" ])
              && field_ok "preventDefault" v_bool
              && field_ok "fallthrough" v_bool
            then Some (Json.Object fields)
            else None)
        | None -> None)
    | _ -> None
  in
  let binding_item value =
    match value with
    | Json.String _ -> Some value
    | Json.Object fields ->
        if List.mem_assoc "key" fields then binding_object value
        else key_stroke value
    | _ -> None
  in
  let binding_value = function
    | Json.Bool false as v -> Some v
    | Json.String _ as v -> Some v
    | Json.Object _ as v -> binding_item v
    | Json.Array items ->
        let rec go acc = function
          | [] -> Some (Json.Array (List.rev acc))
          | item :: rest -> (
              match binding_item item with
              | Some decoded -> go (decoded :: acc) rest
              | None -> None)
        in
        go [] items
    | _ -> None
  in
  let keybinds =
    v_struct
      (List.map
         (fun (definition : Tui_keybind.definition) ->
           (definition.name, binding_value))
         Tui_keybind.definitions)
  in
  let plugin_entry = function
    | Json.String _ as v -> Some v
    | Json.Object fields -> (
        match List.assoc_opt "package" fields with
        | Some (Json.String _) -> (
            match List.assoc_opt "options" fields with
            | None -> Some (Json.Object [ ("package", List.assoc "package" fields) ])
            | Some (Json.Object _ as options) ->
                Some
                  (Json.Object
                     [
                       ("package", List.assoc "package" fields);
                       ("options", options);
                     ])
            | Some _ -> None)
        | _ -> None)
    | _ -> None
  in
  let plugins = function
    | Json.Array entries ->
        let rec go acc = function
          | [] -> Some (Json.Array (List.rev acc))
          | entry :: rest -> (
              match plugin_entry entry with
              | Some decoded -> go (decoded :: acc) rest
              | None -> None)
        in
        go [] entries
    | _ -> None
  in
  v_struct
    [
      ("$schema", v_string);
      ( "theme",
        v_struct
          [
            ("name", v_string);
            ("mode", v_literals [ "system"; "dark"; "light" ]);
          ] );
      ("keybinds", keybinds);
      ("plugins", plugins);
      ("leader", v_struct [ ("timeout", v_int_gt0) ]);
      ( "scroll",
        v_struct
          [
            ("speed", v_number (fun n -> n >= 0.001));
            ("acceleration", v_bool);
          ] );
      ( "attention",
        v_struct
          [
            ("notifications", v_bool);
            ("sound", v_bool);
            ("volume", v_number (fun n -> n >= 0. && n <= 1.));
            ("sound_pack", v_string);
            ( "sounds",
              (* Record(AttentionSoundName, String): an unknown
                 sound key is a decode failure, not excess. *)
              fun value ->
                match value with
                | Json.Object entries
                  when List.for_all
                         (fun (key, entry) ->
                           List.mem key
                             [
                               "default";
                               "question";
                               "permission";
                               "error";
                               "done";
                               "subagent_done";
                             ]
                           && v_string entry <> None)
                         entries ->
                    Some value
                | _ -> None );
          ] );
      ( "diffs",
        v_struct
          [
            ( "source",
              v_literals [ "working"; "branch"; "committed"; "turn" ] );
            ("wrap", v_literals [ "word"; "none" ]);
            ("tree", v_bool);
            ("single", v_bool);
            ("fullscreen", v_bool);
            ("view", v_literals [ "auto"; "split"; "unified" ]);
          ] );
      ( "terminal",
        v_struct
          [
            ("title", v_bool);
            ("copy", v_literals [ "manual"; "select" ]);
          ] );
      ( "prompt",
        v_struct
          [
            ("editor", v_bool);
            ("paste", v_literals [ "compact"; "full" ]);
            ("image_preview", v_bool);
            ("hints", v_bool);
          ] );
      ( "session",
        v_struct
          [
            ("sidebar", v_literals [ "auto"; "hide" ]);
            ("scrollbar", v_bool);
            ("submit_scroll", v_literals [ "bottom"; "keep" ]);
            ("thinking", show_hide);
            ("grouping", v_literals [ "auto"; "none" ]);
            ("verbosity", v_literals [ "low"; "medium"; "high" ]);
            ("image_preview", v_bool);
            ("tps", v_bool);
            ("footer_cost", v_bool);
            ("markdown", v_literals [ "source"; "rendered" ]);
            ("new_location", v_literals [ "launch"; "inherit" ]);
            ("permissions", v_literals [ "prompt"; "autoaccept" ]);
          ] );
      ( "tabs",
        v_struct
          [
            ("mode", v_literals [ "auto"; "on"; "off" ]);
            ("enabled", v_bool);
            ("scope", v_literals [ "global"; "cwd" ]);
            ("layout", v_literals [ "horizontal"; "vertical" ]);
            ("indicators", v_literals [ "status"; "numbers" ]);
          ] );
      ( "mini",
        v_struct
          [
            ("thinking", show_hide);
            ("tools", show_hide);
            ("shell_output", show_hide);
            ("turn_summary", show_hide);
            ("footer", show_hide);
            ("splash", show_hide);
            ( "work_spinner",
              v_literals
                [
                  "block-soft-slide";
                  "block-soft-sweep";
                  "block-low-comet";
                  "block-low-duet";
                  "block-shuttle";
                  "block-bridge";
                  "block-squeeze";
                  "small-toggle";
                  "square-toggle";
                  "grow-shrink";
                  "quadrant-orbit";
                  "crosshatch";
                  "density-wave";
                  "seed";
                ] );
            ("mono", v_bool);
            ("replay", v_bool);
            ("replay_limit", v_int_gt0);
          ] );
      ( "debug",
        v_struct
          [
            ("devtools", v_bool);
            ("timing", v_bool);
            (* user addition: /fps persists here *)
            ("show_fps", v_bool);
            ( "turn_tokens",
              fun value ->
                match value with
                | Json.Bool _ -> Some value
                | Json.String "verbose" -> Some value
                | _ -> None );
          ] );
      ("experimental", v_record v_bool);
      ("animations", v_bool);
      ("highlights", v_bool);
      ("mouse", v_bool);
      ( "cursor",
        v_struct
          [
            ( "style",
              v_literals [ "block"; "underline"; "line"; "default" ] );
            ("blinking", v_bool);
          ] );
    ]
    json

(* cli config/schema.ts normalizeLegacyTabs: tabs.enabled feeds
   mode when mode is absent, then enabled is dropped. Applied to
   each merge input, not to the merged result. *)
let normalize_legacy_tabs = function
  | Json.Object fields as json -> (
      match List.assoc_opt "tabs" fields with
      | Some (Json.Object tabs) -> (
          match List.assoc_opt "enabled" tabs with
          | Some (Json.Bool enabled) ->
              let tabs =
                List.filter (fun (key, _) -> key <> "enabled") tabs
              in
              let tabs =
                if List.mem_assoc "mode" tabs then tabs
                else
                  tabs
                  @ [
                      ( "mode",
                        Json.String (if enabled then "on" else "off") );
                    ]
              in
              Json.Object
                (List.map
                   (fun (key, value) ->
                     if key = "tabs" then (key, Json.Object tabs)
                     else (key, value))
                   fields)
          | _ -> json)
      | _ -> json)
  | json -> json

(* config.ts merge(...values): deep-merge the normalized inputs,
   decode the result; a merged document that fails decode is
   {} (it replaces last, it does not fall back). *)
let merge_cli_config file content =
  let merged =
    merge_records (normalize_legacy_tabs file)
      (normalize_legacy_tabs
         (Option.value content ~default:(Json.Object [])))
  in
  Option.value (decode_cli_config merged) ~default:(Json.Object [])

let cli_config_content () =
  match Sys.getenv_opt "OPENCODE_CLI_CONFIG_CONTENT" with
  | Some text when text <> "" -> (
      match Json.parse text with
      | Ok json -> decode_cli_config json
      | Error _ -> None)
  | _ -> None

(* cli/src/config/config.ts `last`: the service keeps the last
   successfully loaded (or updated) config, starting from
   merge(content) -- the env content alone. get() returns [last]
   when the file cannot be loaded (invalid JSONC, a non-record
   document, or a read error other than NotFound) instead of
   resetting every setting; a missing file loads as
   merge(content) and becomes the new [last]. *)
let last_good : (string, Json.t) Hashtbl.t = Hashtbl.create 4
let last_good_mutex = Mutex.create ()

let with_last_good f =
  Mutex.lock last_good_mutex;
  Fun.protect ~finally:(fun () -> Mutex.unlock last_good_mutex) f

let initial_last () = merge_cli_config (Json.Object []) (cli_config_content ())

let remember_last path config =
  with_last_good (fun () -> Hashtbl.replace last_good path config);
  config

let recall_last path =
  with_last_good (fun () -> Hashtbl.find_opt last_good path)
  |> Option.value ~default:(initial_last ())

(* `Missing only for NotFound; any other read failure is a load
   failure in the original (catchReason NotFound), not an empty
   config. *)
let read_config_file path =
  match Unix.openfile path [ Unix.O_RDONLY; Unix.O_CLOEXEC ] 0 with
  | exception Unix.Unix_error (Unix.ENOENT, _, _) -> `Missing
  | exception Unix.Unix_error _ -> `Unreadable
  | fd ->
      let channel = Unix.in_channel_of_descr fd in
      Fun.protect
        ~finally:(fun () -> close_in_noerr channel)
        (fun () ->
          try
            `Text
              (really_input_string channel (in_channel_length channel))
          with Sys_error _ -> `Unreadable)

let load_config path =
  let content = cli_config_content () in
  (* The legacy tui.json migration source keeps its v1 shape
     (theme as a string and friends); the cli schema decode
     applies to cli.json itself, not to the migration input. *)
  let legacy = ref false in
  let source =
    match read_config_file path with
    | `Missing when Filename.basename path = "cli.json" ->
        legacy := true;
        read_config_file
          (Filename.concat (Filename.dirname path) "tui.json")
    | source -> source
  in
  match source with
  | `Missing -> remember_last path (merge_cli_config (Json.Object []) content)
  | `Unreadable -> recall_last path
  | `Text text -> (
      match Json.parse text with
      | Ok (Json.Object _ as json) ->
          if !legacy then
            remember_last path
              (match content with
               | Some content -> merge_records json content
               | None -> json)
          else (
            match decode_cli_config json with
            | Some decoded ->
                remember_last path (merge_cli_config decoded content)
            | None -> recall_last path)
      | Ok _ | Error _ -> recall_last path)

let stored_of_config config (setting : Tui_dialogs.setting) =
  match get_path config setting.path with
  | Some json -> setting_value_of_json json
  | None -> None

let stored_lookup config setting = stored_of_config config setting

let rec mkdir_p dir =
  if dir <> "" && dir <> "." && not (Sys.file_exists dir) then begin
    mkdir_p (Filename.dirname dir);
    try Unix.mkdir dir 0o755 with Unix.Unix_error _ -> ()
  end

(* config.ts update(): load first -- a schema-invalid (or
   unreadable/non-record) file on disk fails the whole update
   ("Failed to update CLI config") and is left untouched, so an
   invalid file is never overwritten from the last-good copy.
   The edit applies to the merged decoded config; only the
   changed leaf paths are written back into the raw file
   document, so excess fields stay in the file (stripped only
   from the returned config) and env content is not persisted.
   An edit whose result fails decode is not written either.
   Writing goes through a temp file + rename so a crash cannot
   truncate the user's TUI config. *)
let update_config_error = "Failed to update CLI config"

(* (config, error): error is the cli config.ts update() failure
   message; callers toast it (dialog-config.tsx .catch(toast.error),
   app.toggle.* likewise) and the stored value stays put. *)
let update_config_result ~path config apply =
  let disk =
    match read_config_file path with
    | `Missing ->
        (* update() edits into {"$schema": SchemaURL} when the
           file does not exist yet. *)
        Some
          (Json.Object
             [ ("$schema", Json.String "https://opencode.ai/v2/cli.json") ])
    | `Unreadable -> None
    | `Text text -> (
        match Json.parse text with
        | Ok (Json.Object _ as json) -> (
            match decode_cli_config json with
            | Some _ -> Some json
            | None -> None)
        | _ -> None)
  in
  match disk with
  | None -> (config, Some update_config_error)
  | Some raw ->
      let content = cli_config_content () in
      let current =
        merge_cli_config
          (Option.value (decode_cli_config raw) ~default:(Json.Object []))
          content
      in
      let next = apply current in
      (match decode_cli_config next with
       | None ->
           (* last was already replaced by the pre-edit load. *)
           ignore (remember_last path current);
           (config, Some update_config_error)
       | Some next ->
           let rec edits path before after =
             if before = after then []
             else
               match (before, after) with
               | Json.Object before_fields, Json.Object after_fields ->
                   let keys =
                     List.sort_uniq String.compare
                       (List.map fst before_fields
                       @ List.map fst after_fields)
                   in
                   List.concat_map
                     (fun key ->
                       match
                         ( List.assoc_opt key before_fields,
                           List.assoc_opt key after_fields )
                       with
                       | Some old, Some value ->
                           edits (path @ [ key ]) old value
                       | None, Some value -> [ (path @ [ key ], Some value) ]
                       | Some _, None -> [ (path @ [ key ], None) ]
                       | None, None -> [])
                     keys
               | _ -> [ (path, Some after) ]
           in
           let rec remove_path json = function
             | [] -> json
             | [ key ] -> (
                 match json with
                 | Json.Object fields ->
                     Json.Object
                       (List.filter (fun (k, _) -> k <> key) fields)
                 | _ -> json)
             | key :: rest -> (
                 match json with
                 | Json.Object fields ->
                     Json.Object
                       (List.map
                          (fun (k, v) ->
                            if k = key then (k, remove_path v rest)
                            else (k, v))
                          fields)
                 | _ -> json)
           in
           let written =
             List.fold_left
               (fun document (edit_path, value) ->
                 match value with
                 | Some value -> set_path document edit_path value
                 | None -> remove_path document edit_path)
               raw (edits [] current next)
           in
           match
             mkdir_p (Filename.dirname path);
             let tmp = path ^ ".tmp" in
             let channel = open_out_bin tmp in
             Fun.protect
               ~finally:(fun () -> close_out_noerr channel)
               (fun () ->
                 output_string channel (Json.to_string_pretty written);
                 output_char channel '\n');
             Unix.rename tmp path
           with
           | () ->
               ( remember_last path
                   (merge_cli_config
                      (Option.value (decode_cli_config written)
                         ~default:(Json.Object []))
                      content),
                 None )
           | exception _ -> (config, Some update_config_error))

let update_config ~path config apply =
  fst (update_config_result ~path config apply)

let save_setting_result ~path config (setting : Tui_dialogs.setting) value =
  update_config_result ~path config (fun current ->
      set_path current setting.path (json_of_setting_value value))

let save_setting ~path config (setting : Tui_dialogs.setting) value =
  fst (save_setting_result ~path config setting value)

let find_setting id =
  List.find_opt
    (fun setting -> Tui_dialogs.setting_id setting = id)
    Tui_dialogs.settings

(* --- MCP toggle decision (dialog-mcp toggle()) --- *)

type mcp_toggle =
  | Mcp_connect of string
  | Mcp_disconnect of string
  | Mcp_sign_in of string (* integrationID *)
  | Mcp_busy (* already loading or pending: toggle is a no-op *)
  | Mcp_unknown

let mcp_toggle ~loading (servers : Tui_dialogs.mcp_server list) name =
  if List.mem name loading then Mcp_busy
  else
    match List.find_opt (fun s -> s.Tui_dialogs.name = name) servers with
    | None -> Mcp_unknown
    | Some server -> (
        match (server.status, server.integration_id) with
        | "pending", _ -> Mcp_busy
        | "needs_auth", Some integration -> Mcp_sign_in integration
        | "connected", _ -> Mcp_disconnect name
        | _ -> Mcp_connect name)

(* After a toggle call settles the loading mark clears; the
   mcp.status.changed event refreshes the list itself. *)
let mcp_settle loading name = List.filter (fun n -> n <> name) loading

let mcp_error_detail (server : Tui_dialogs.mcp_server) =
  ( "MCP server: " ^ server.name,
    Option.value server.error ~default:"Unknown MCP connection error",
    "Status: " ^ server.status ^ "\nConfiguration: mcp.servers." ^ server.name
    ^
    match server.integration_id with
    | Some integration -> "\nIntegration: " ^ integration
    | None -> "" )

(* --- Debug clipboard --- *)

(* OSC 52 clipboard write, the terminal-native path opentui uses;
   external tools are the fallback when the terminal is unknown. *)
let base64 alphabet_input =
  let alphabet =
    "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
  in
  let len = String.length alphabet_input in
  let buffer = Buffer.create ((len + 2) / 3 * 4) in
  let rec go i =
    if i < len then begin
      let a = Char.code alphabet_input.[i] in
      let b = if i + 1 < len then Char.code alphabet_input.[i + 1] else 0 in
      let c = if i + 2 < len then Char.code alphabet_input.[i + 2] else 0 in
      Buffer.add_char buffer alphabet.[a lsr 2];
      Buffer.add_char buffer alphabet.[((a land 3) lsl 4) lor (b lsr 4)];
      Buffer.add_char buffer
        (if i + 1 < len then alphabet.[((b land 15) lsl 2) lor (c lsr 6)]
         else '=');
      Buffer.add_char buffer
        (if i + 2 < len then alphabet.[c land 63] else '=');
      go (i + 3)
    end
  in
  go 0;
  Buffer.contents buffer

let osc52 text = "\027]52;c;" ^ base64 text ^ "\007"

(* Inside tmux/screen the sequence can ride the DCS passthrough
   to the outer terminal (the one owning the clipboard). *)
let osc52_wrapped ~env text =
  let seq = osc52 text in
  if env "TMUX" <> None then
    "\027Ptmux;\027" ^ seq ^ "\027\\"
  else if env "STY" <> None then "\027P" ^ seq ^ "\027\\"
  else seq

(* Every terminal route at once (same payload, idempotent):
   Google Cloud Shell runs the shell inside tmux, where the DCS
   passthrough alone is silently dropped -- tmux >= 3.3 defaults
   allow-passthrough off, and raw OSC 52 is only forwarded when
   set-clipboard plus the outer Ms capability line up, which the
   stock xterm-256color terminfo lacks. That left the copy glyph
   and drag-select copy dead in Cloud Shell (xclip has no
   DISPLAY there either). So inside a multiplexer emit raw AND
   DCS-wrapped, and copy_to_clipboard additionally routes
   through tmux itself (load-buffer -w), which makes the tmux
   server emit OSC 52 to the attached client under stock
   defaults. Whichever route the setup honors lands the copy. *)
let osc52_sequences ~env text =
  let seq = osc52 text in
  if env "TMUX" <> None || env "STY" <> None then
    seq ^ osc52_wrapped ~env text
  else seq

(* clip.exe decodes stdin in the console ANSI/OEM codepage unless
   a UTF-16LE BOM says otherwise; raw UTF-8 Chinese pastes as
   mojibake on WSL. Encode UTF-8 input as UTF-16LE with BOM. *)
let utf16le_bom text =
  let buffer = Buffer.create (2 + (2 * String.length text)) in
  Buffer.add_string buffer "\xff\xfe";
  let add_unit unit =
    Buffer.add_char buffer (Char.chr (unit land 0xff));
    Buffer.add_char buffer (Char.chr (unit lsr 8))
  in
  let rec go i =
    if i < String.length text then begin
      let byte = Char.code text.[i] in
      let cp, width =
        if byte < 0x80 then (byte, 1)
        else if byte < 0xe0 && i + 1 < String.length text then
          (((byte land 0x1f) lsl 6) lor (Char.code text.[i + 1] land 0x3f), 2)
        else if byte < 0xf0 && i + 2 < String.length text then
          ( ((byte land 0x0f) lsl 12)
            lor ((Char.code text.[i + 1] land 0x3f) lsl 6)
            lor (Char.code text.[i + 2] land 0x3f),
            3 )
        else if i + 3 < String.length text then
          ( ((byte land 0x07) lsl 18)
            lor ((Char.code text.[i + 1] land 0x3f) lsl 12)
            lor ((Char.code text.[i + 2] land 0x3f) lsl 6)
            lor (Char.code text.[i + 3] land 0x3f),
            4 )
        else (0xfffd, 1)
      in
      if cp < 0x10000 then add_unit cp
      else begin
        let v = cp - 0x10000 in
        add_unit (0xd800 lor (v lsr 10));
        add_unit (0xdc00 lor (v land 0x3ff))
      end;
      go (i + width)
    end
  in
  go 0;
  Buffer.contents buffer

(* Host tools per OS live in Platform.Clipboard; on Linux the
   historical candidate order is preserved there. *)
let clipboard_commands = Platform.Clipboard.write_commands ()

let command_exists command =
  let name = List.hd (String.split_on_char ' ' command) in
  Sys.command
    ("command -v " ^ Filename.quote name ^ " >" ^ Platform.Process.devnull_path ^ " 2>&1")
  = 0

(* Original clipboard.ts writes destination "all-available": host
   clipboard AND terminal OSC 52, skipping the process host in a
   remote (SSH/mosh) session where the host clipboard is the far
   machine's. Either route accepting the write is success. The
   old either/or here lost both ways: a present-but-broken host
   tool (xclip without DISPLAY on Cloud Shell) suppressed OSC 52
   entirely, and clip.exe alone garbled UTF-8 on WSL.
   [emit]/[run]/[env]/[exists] are injectable for tests. *)
let copy_to_clipboard
    ?(emit =
      fun text ->
        (* Raw fd write loop, like Tui_notty.write_frame: the
           OCaml stdout channel buffers and chunks large payloads,
           so a concurrent frame write could interleave inside
           the OSC 52 sequence and corrupt it. *)
        if Unix.isatty Unix.stdout then
          try
            let bytes = Bytes.of_string text in
            let rec go offset =
              if offset < Bytes.length bytes then
                let written =
                  Unix.write Unix.stdout bytes offset
                    (Bytes.length bytes - offset)
                in
                if written > 0 then go (offset + written)
            in
            go 0
          with Unix.Unix_error _ -> ())
    ?(env = Sys.getenv_opt) ?(exists = command_exists)
    ?(run = fun command text ->
      (* Not open_process_out: its parent write end is not
         close-on-exec, so a concurrent long-lived spawn would
         inherit it and the clipboard tool (xclip reads to EOF)
         would never see stdin close. *)
      let stdin_read, stdin_write = Unix.pipe ~cloexec:true () in
      (* Tool chatter (xclip "Can't open display") must not paint
         over the TUI frame. *)
      let devnull =
        Unix.openfile Platform.Process.devnull_path [ Unix.O_WRONLY ] 0o600
      in
      let argv = Platform.Clipboard.argv_of_command command in
      let pid =
        Platform.Process.create_process argv.(0) argv stdin_read devnull devnull
      in
      Unix.close stdin_read;
      Unix.close devnull;
      let channel = Unix.out_channel_of_descr stdin_write in
      output_string channel text;
      close_out channel;
      snd (Unix.waitpid [] pid) = Unix.WEXITED 0)
    text =
  (* Original strips NUL before any destination. *)
  let text = String.concat "" (String.split_on_char '\000' text) in
  emit (osc52_sequences ~env text);
  (* tmux route: load-buffer -w makes the tmux server send the
     buffer to the attached client's clipboard (OSC 52) even
     under stock defaults where both raw OSC 52 forwarding and
     DCS passthrough are off -- the Google Cloud Shell setup.
     This is a terminal route, not a host route, so it runs in
     remote sessions too. *)
  if env "TMUX" <> None && exists "tmux load-buffer -w -" then
    ignore (try run "tmux load-buffer -w -" text with _ -> false);
  let remote =
    env "SSH_CONNECTION" <> None || env "SSH_CLIENT" <> None
    || env "SSH_TTY" <> None || env "MOSH_CONNECTION" <> None
  in
  if remote then true
  else
    (* On WSL the Windows clipboard is clip.exe; WSLg's X11/Wayland
       bridges (xclip/wl-copy) sync unreliably and garble. *)
    let wsl = env "WSL_DISTRO_NAME" <> None || env "WSL_INTEROP" <> None in
    let commands =
      if wsl then Platform.Clipboard.write_commands_for Platform.Linux ~wsl:true
      else
        (* A display tool without its display can only fail (and
           used to shadow working later candidates); skip it and
           try each remaining candidate until one accepts. *)
        List.filter
          (fun command ->
            if command = "wl-copy" then env "WAYLAND_DISPLAY" <> None
            else if
              command = "xclip -selection clipboard"
              || command = "xsel --clipboard --input"
            then env "DISPLAY" <> None
            else true)
          clipboard_commands
    in
    let rec try_commands = function
      | [] -> ()
      | command :: rest ->
          if not (exists command) then try_commands rest
          else
            let payload =
              if command = "clip.exe" then utf16le_bom text else text
            in
            (* Terminal routes already attempted; host failure
               must not fail the copy. *)
            if try run command payload with _ -> false then ()
            else try_commands rest
    in
    try_commands commands;
    true

(* util/open openUrl: platform opener, best effort *)
let open_url url =
  match Platform.Open.argv url with
  | None -> false
  | Some argv -> (
      try
        let devnull =
          Unix.openfile Platform.Process.devnull_path
            [ Unix.O_WRONLY; Unix.O_CLOEXEC ] 0o600
        in
        Fun.protect
          ~finally:(fun () -> try Unix.close devnull with _ -> ())
          (fun () ->
            ignore
              (Platform.Process.spawn ~prog:argv.(0) ~argv
                 ~stdin:Unix.stdin ~stdout:devnull ~stderr:devnull ());
            true)
      with _ -> false)

(* --- Rename submit --- *)

type rename_result =
  | Rename_noop (* trimmed empty: dialog stays, nothing sent *)
  | Rename_submit of string

let rename_submit value =
  match Tui_dialogs.rename_confirm value with
  | None -> Rename_noop
  | Some title -> Rename_submit title

(* --- Usage data (component/usage.tsx) --- *)

type usage_state =
  | Usage_loading
  | Usage_signed_out
  | Usage_limits of {
      workspace : string option;
      resets : string option;
      go : (string * string * string) list;
        (* title, description, footer *)
      rows : (string * string option) list; (* model name, footer *)
    }

let usage_signed_out_line =
  "Sign in to OpenCode Console with /connect to see your workspace's \
   usage limits."

let usage_empty_line =
  "No limits apply to your models. Paid models stop only if the \
   workspace runs out of credits."

let usage_lines = function
  | Usage_loading -> [ Tui_dialogs.usage_loading ]
  | Usage_signed_out -> [ usage_signed_out_line ]
  | Usage_limits { workspace; resets; go; rows } ->
      let header =
        [ Option.map (fun name -> "Workspace: " ^ name) workspace; resets ]
        |> List.filter_map Fun.id
      in
      let go_lines =
        (if go = [] then [] else [ "OpenCode Go" ])
        @ List.map
            (fun (title, description, footer) ->
              title ^ "  " ^ description ^ "  " ^ footer)
            go
      in
      let row_lines =
        (if go <> [] && rows <> [] then [ (I18n.tr "Console limits") ] else [])
        @ List.map
            (fun (name, footer) ->
              match footer with
              | Some footer -> name ^ "  " ^ footer
              | None -> name)
            rows
      in
      let body =
        if go = [] && rows = [] then [ usage_empty_line ]
        else go_lines @ row_lines
      in
      header @ body

(* Session-local usage when no Console limits are loaded: the
   sidebar figures (tokens/cost) the caller already computes. *)
let usage_lines_of_session ~tokens ~cost ~model_name =
  let lines =
    [
      (match tokens with
       | Some tokens -> "Tokens: " ^ string_of_int tokens
       | None -> "Tokens: n/a");
      Printf.sprintf "Cost: $%.2f" cost;
    ]
  in
  match model_name with
  | Some name -> lines @ [ Tui_dialogs.usage_no_limits name ]
  | None -> lines
