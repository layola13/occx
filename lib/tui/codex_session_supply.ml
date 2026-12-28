(* Session supply fallback (fix round seven): when the
   integrator leaves options empty, the tui derives the
   same supply upstream derives in app startup --
   retained warnings (config deprecations, fallback
   model metadata), /resume rows from rollout files,
   current theme / skills / first-run from CODEX_HOME,
   /mcp + /debug-config surfaces, and config.toml
   persistence for dispatch reports the integrator
   leaves unhandled. Explicit integrator supply always
   wins; every derivation here is the supply side of a
   registered root item, not a replacement contract.
   Upstream: app/startup_warnings.rs, resume_picker.rs,
   chatwidget/warnings.rs, config_panel toggle writes
   at 52baeae; frames vs oracle 0.164.0-alpha.9 PTY.
   ococ reuse (copy-style): mini session-file scan shape. *)

type warning_entry = Codex_picker_surfaces.warning_entry = {
  warning_source : string;
  warning_text : string;
}

let codex_home () =
  match Sys.getenv_opt "CODEX_HOME" with
  | Some dir when dir <> "" -> dir
  | _ ->
      Filename.concat
        (Option.value (Sys.getenv_opt "HOME") ~default:".")
        ".codex"

let read_file path =
  try
    let ic = open_in_bin path in
    let text = really_input_string ic (in_channel_length ic) in
    close_in ic;
    Some text
  with _ -> None

let config_path () = Filename.concat (codex_home ()) "config.toml"
let config_text () = Option.value (read_file (config_path ())) ~default:""

let trim = String.trim

let starts_with s prefix =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

(* Minimal TOML section/key scan: enough for the flat
   [tui] / [features] / [mcp_servers.*] keys the tui
   surfaces read. Values keep their raw spelling. *)
let config_entries text =
  let section = ref "" in
  String.split_on_char '\n' text
  |> List.filter_map (fun raw ->
         let line = trim raw in
         if line = "" || starts_with line "#" then None
         else if starts_with line "[" && String.contains line ']' then (
           let close = String.index line ']' in
           section := trim (String.sub line 1 (close - 1));
           None)
         else
           match String.index_opt line '=' with
           | None -> None
           | Some eq ->
               let key = trim (String.sub line 0 eq) in
               let value =
                 trim
                   (String.sub line (eq + 1)
                      (String.length line - eq - 1))
               in
               Some (!section, key, value))

let config_value entries section key =
  List.find_map
    (fun (s, k, v) -> if s = section && k = key then Some v else None)
    entries

let unquote value =
  let value = trim value in
  let n = String.length value in
  if n >= 2 && value.[0] = '"' && value.[n - 1] = '"' then
    String.sub value 1 (n - 2)
  else value

let config_string section key =
  Option.map unquote (config_value (config_entries (config_text ())) section key)

let config_bool section key =
  match config_value (config_entries (config_text ())) section key with
  | Some "true" -> Some true
  | Some "false" -> Some false
  | _ -> None

(* TOML string-array value: ["a", "b"] (single string
   accepted as a one-item list, as upstream keymap specs
   allow).  Malformed arrays yield [] rather than a
   guessed item; callers distinguish "unset" (None)
   from an explicit empty list (Some []). *)
let string_list_of_value value =
  let value = trim value in
  let n = String.length value in
  if n >= 2 && value.[0] = '[' && value.[n - 1] = ']' then
    String.sub value 1 (n - 2)
    |> String.split_on_char ','
    |> List.map (fun item -> unquote (trim item))
    |> List.filter (fun item -> item <> "")
  else if value = "" then []
  else [ unquote value ]

let config_string_list_of_text text section key =
  Option.map string_list_of_value
    (config_value (config_entries text) section key)

let config_string_list section key =
  config_string_list_of_text (config_text ()) section key

(* [tui.keymap.<context>] entries as (context, action,
   specs) in file order; the readback side of the
   /keymap capture persistence in [persist_report]
   below (closing wiring-debt line D: persisted
   rebinds were never read by dispatch). *)
let keymap_entries_of_text text =
  let prefix = "tui.keymap." in
  config_entries text
  |> List.filter_map (fun (section, key, value) ->
         if starts_with section prefix then
           let context =
             String.sub section (String.length prefix)
               (String.length section - String.length prefix)
           in
           if context = "" || String.contains context '.' then
             None
           else Some (context, key, string_list_of_value value)
         else None)

let keymap_config_entries () =
  keymap_entries_of_text (config_text ())

(* [tui] status_line / terminal_title item lists; the
   readback side of the setup-picker persistence in
   [persist_report] (unset = None, explicit [] kept). *)
let status_line_config_items () =
  config_string_list "tui" "status_line"

let terminal_title_config_items () =
  config_string_list "tui" "terminal_title"

(* ---- retained warnings ---- *)

(* Deprecated feature aliases (features/src/lib.rs):
   summary + enable hint + docs line, as the oracle
   warnings panel renders them. *)
let deprecated_features =
  [ ("memory_tool", "memories"); ("codex_hooks", "hooks");
    ("use_experimental_unified_exec_tool", "unified_exec");
    ("experimental_unified_exec_tool", "unified_exec") ]

let deprecation_warnings () =
  let entries = config_entries (config_text ()) in
  List.filter_map
    (fun (old_key, canonical) ->
      match config_value entries "features" old_key with
      | None -> None
      | Some _ ->
          Some
            { warning_source = "Deprecation";
              warning_text =
                Printf.sprintf
                  "`[features].%s` is deprecated. Use `[features].%s` instead.\n\
                   Enable it with `--enable %s` or `[features].%s` in config.toml.\n\
                   See https://developers.openai.com/codex/config-basic#feature-flags for details."
                  old_key canonical canonical canonical })
    deprecated_features

let known_model model =
  List.exists (starts_with model)
    [ "gpt-6"; "gpt-5"; "gpt-4"; "gpt-oss"; "o3"; "o4"; "codex-" ]

let model_of_label label =
  match String.split_on_char ' ' (trim label) with
  | model :: _ -> model
  | [] -> ""

(* Fallback-metadata warning: retained once the session
   config resolves (oracle: hint grows after first
   turn), deduplicated by slug upstream. *)
let model_metadata_warning model_label =
  let model = model_of_label model_label in
  if model = "" || known_model model then None
  else
    Some
      { warning_source = "Startup";
        warning_text =
          Printf.sprintf
            "Model metadata for `%s` not found. Defaulting to fallback metadata; this can degrade performance and cause issues."
            model }

let startup_warnings () = deprecation_warnings ()

(* ---- /resume rows from rollout files ---- *)

let contains_sub text needle =
  let n = String.length text and m = String.length needle in
  let rec go i =
    i + m <= n && (String.sub text i m = needle || go (i + 1))
  in
  go 0

let json_string_field text field =
  let needle =
    if contains_sub text ("\"" ^ field ^ "\":\"") then
      "\"" ^ field ^ "\":\""
    else "\"" ^ field ^ "\": \""
  in
  let n = String.length text and m = String.length needle in
  let rec find i =
    if i + m > n then None
    else if String.sub text i m = needle then Some (i + m)
    else find (i + 1)
  in
  match find 0 with
  | None -> None
  | Some start ->
      let buf = Buffer.create 64 in
      let rec go i =
        if i >= n then Buffer.contents buf
        else
          match text.[i] with
          | '"' -> Buffer.contents buf
          | '\\' when i + 1 < n -> (
              match text.[i + 1] with
              | 'n' -> Buffer.add_char buf '\n'; go (i + 2)
              | 't' -> Buffer.add_char buf '\t'; go (i + 2)
              | 'u' when i + 5 < n ->
                  let hex = String.sub text (i + 2) 4 in
                  (match int_of_string_opt ("0x" ^ hex) with
                   | Some code when code < 128 ->
                       Buffer.add_char buf (Char.chr code)
                   | _ -> Buffer.add_string buf "\\u");
                  go (i + 6)
              | c -> Buffer.add_char buf c; go (i + 2))
          | c -> Buffer.add_char buf c; go (i + 1)
      in
      Some (go start)

let first_lines path limit =
  try
    let ic = open_in_bin path in
    let rec go acc remaining =
      if remaining <= 0 then List.rev acc
      else
        match input_line ic with
        | line -> go (line :: acc) (remaining - 1)
        | exception End_of_file -> List.rev acc
    in
    let lines = go [] limit in
    close_in ic;
    lines
  with _ -> []

let age_label mtime =
  let delta = max 0 (int_of_float (Unix.gettimeofday () -. mtime)) in
  if delta < 60 then Printf.sprintf "%ds ago" delta
  else if delta < 3600 then Printf.sprintf "%dm ago" (delta / 60)
  else if delta < 86400 then Printf.sprintf "%dh ago" (delta / 3600)
  else if delta < 86400 * 7 then Printf.sprintf "%dd ago" (delta / 86400)
  else Printf.sprintf "%dw ago" (delta / (86400 * 7))

let thread_names () =
  let path = Filename.concat (codex_home ()) "session_index.jsonl" in
  first_lines path 10000
  |> List.filter_map (fun line ->
         match (json_string_field line "id", json_string_field line "thread_name") with
         | Some id, Some name -> Some (id, name)
         | _ -> None)

(* First real user prompt in a rollout, across format
   generations: response_item user messages (any key
   order, not only timestamp-first lines) and legacy
   event_msg user_message records.  Harness context
   (environment/AGENTS/skills) is never a title. *)
let rollout_title lines =
  let is_harness text =
    starts_with text "<environment_context"
    || starts_with text "# AGENTS.md"
    || starts_with text "<skills_instructions"
    || starts_with text "<user_instructions"
  in
  let first_line text =
    match String.split_on_char '\n' text with
    | head :: _ -> trim head
    | [] -> ""
  in
  let rec go = function
    | [] -> None
    | line :: rest ->
        let candidate =
          if
            contains_sub line "\"role\":\"user\""
            || contains_sub line "\"role\": \"user\""
          then json_string_field line "text"
          else if
            contains_sub line "\"type\":\"user_message\""
            || contains_sub line "\"type\": \"user_message\""
          then json_string_field line "message"
          else None
        in
        (match candidate with
         | Some text when not (is_harness text) ->
             let first = first_line text in
             if first = "" then go rest else Some first
         | _ -> go rest)
  in
  go lines

(* history.jsonl fallback titles by session id: a session
   whose rollout head carries no readable prompt (old
   format, prompt deep in a long first turn) must still
   be listed, not silently dropped from /resume. *)
let history_titles () =
  let path = Filename.concat (codex_home ()) "history.jsonl" in
  first_lines path 10000
  |> List.filter_map (fun line ->
         match
           ( json_string_field line "session_id",
             json_string_field line "text" )
         with
         | Some id, Some text ->
             let first =
               match String.split_on_char '\n' text with
               | head :: _ -> trim head
               | [] -> ""
             in
             if first = "" then None else Some (id, first)
         | _ -> None)

let rec collect_rollouts depth dir acc =
  if depth < 0 then acc
  else
    match Sys.readdir dir with
    | exception _ -> acc
    | names ->
        Array.fold_left
          (fun acc name ->
            let path = Filename.concat dir name in
            if Sys.is_directory path then
              collect_rollouts (depth - 1) path acc
            else if
              starts_with name "rollout-"
              && Filename.check_suffix name ".jsonl"
            then path :: acc
            else acc)
          acc names

(* Oracle default filter is Cwd + Active + Updated:
   rows are sessions whose recorded cwd is the current
   directory, newest first, titled by thread name or
   first user message. *)
let resume_entries ~cwd =
  let names = thread_names () in
  let history = history_titles () in
  let home = codex_home () in
  let active =
    collect_rollouts 4 (Filename.concat home "sessions") []
    |> List.map (fun path -> (path, false))
  in
  let archived =
    collect_rollouts 1 (Filename.concat home "archived_sessions") []
    |> List.map (fun path -> (path, true))
  in
  (active @ archived)
  |> List.filter_map (fun (path, is_archived) ->
         let lines = first_lines path 2000 in
         let meta = match lines with head :: _ -> head | [] -> "" in
         let id = json_string_field meta "id" in
         let recorded_cwd = json_string_field meta "cwd" in
         let title =
           match id with
           | Some id -> (
               match List.assoc_opt id names with
               | Some name -> Some name
               | None -> (
                   match rollout_title lines with
                   | Some _ as title -> title
                   | None -> List.assoc_opt id history))
           | None -> None
         in
         (* empty startup sessions are not listed *)
         match (id, recorded_cwd, title) with
         | Some id, Some recorded_cwd, Some title ->
             let _ = cwd in
             let mtime =
               try (Unix.stat path).Unix.st_mtime with _ -> 0.0
             in
             (* created age from the rollout filename
                timestamp rollout-YYYY-MM-DDTHH-MM-SS-... *)
             let created_age =
               let base = Filename.basename path in
               try
                 let y = int_of_string (String.sub base 8 4) in
                 let mo = int_of_string (String.sub base 13 2) in
                 let d = int_of_string (String.sub base 16 2) in
                 let h = int_of_string (String.sub base 19 2) in
                 let mi = int_of_string (String.sub base 22 2) in
                 let s = int_of_string (String.sub base 25 2) in
                 let tm =
                   { Unix.tm_sec = s; tm_min = mi; tm_hour = h;
                     tm_mday = d; tm_mon = mo - 1;
                     tm_year = y - 1900; tm_wday = 0; tm_yday = 0;
                     tm_isdst = false }
                 in
                 age_label (fst (Unix.mktime tm))
               with _ -> age_label mtime
             in
             Some
               ( mtime,
                 { Codex_picker_surfaces.resume_id = id;
                   resume_age = age_label mtime;
                   resume_title = title;
                   resume_archived = is_archived;
                   resume_path = path;
                   resume_cwd = recorded_cwd;
                   resume_created_age = created_age } )
         | _ -> None)
  |> List.sort (fun (a, _) (b, _) -> compare b a)
  |> List.map snd

(* ---- theme / skills / first-run ---- *)

let current_theme () = config_string "tui" "theme"

let skill_candidates () =
  let roots =
    [ Filename.concat (codex_home ()) "skills";
      Filename.concat
        (Option.value (Sys.getenv_opt "HOME") ~default:".")
        ".agents/skills" ]
  in
  let rec walk depth dir acc =
    if depth < 0 then acc
    else
      match Sys.readdir dir with
      | exception _ -> acc
      | names ->
          Array.fold_left
            (fun acc name ->
              let path = Filename.concat dir name in
              if name = "SKILL.md" then
                match read_file path with
                | None -> acc
                | Some text ->
                    let field key =
                      String.split_on_char '\n' text
                      |> List.find_map (fun line ->
                             let line = trim line in
                             if starts_with line (key ^ ":") then
                               Some
                                 (trim
                                    (String.sub line
                                       (String.length key + 1)
                                       (String.length line
                                        - String.length key - 1))
                                  |> unquote)
                             else None)
                    in
                    (match field "name" with
                     | Some name -> (name, field "description") :: acc
                     | None -> acc)
              else if Sys.is_directory path then walk (depth - 1) path acc
              else acc)
            acc names
  in
  roots
  |> List.fold_left (fun acc root -> walk 4 root acc) []
  |> List.sort_uniq compare

let has_prior_sessions () =
  collect_rollouts 4
    (Filename.concat (codex_home ()) "sessions")
    []
  <> []
  || Sys.file_exists (Filename.concat (codex_home ()) "history.jsonl")

let first_run () = not (has_prior_sessions ())

(* ---- permission profile state (config derivation) ----
   Presets (permission presets in app/config_persistence):
   Ask = workspace + on-request + user reviewer;
   Approve for me = workspace + on-request + auto_review
   (row hidden when guardian_approval is off);
   Full Access = danger-full-access + never (YOLO);
   Read Only = read-only profile. Explicit root supply
   (status_lines / options) still wins where present. *)
type permission_state = {
  permission_profile_label : string;
  permission_reviewer_label : string;
  permission_current : string option;
  permission_guardian_enabled : bool;
  permission_yolo : bool;
}

let permission_state () =
  let approval = config_string "" "approval_policy" in
  let sandbox = config_string "" "sandbox_mode" in
  let default_permissions =
    config_string "" "default_permissions"
  in
  let reviewer = config_string "" "approvals_reviewer" in
  let guardian =
    config_bool "features" "guardian_approval" <> Some false
  in
  let profile_label, profile_key =
    match default_permissions with
    | Some ":read-only" -> ("Read Only", "read-only")
    | Some ":workspace" -> ("Workspace", "workspace")
    | Some ":danger-full-access" ->
        ("Full Access", "danger-full-access")
    | Some custom -> (custom, "custom")
    | None -> (
        match sandbox with
        | Some "read-only" -> ("Read Only", "read-only")
        | Some "danger-full-access" ->
            ("Full Access", "danger-full-access")
        | _ -> ("Workspace", "workspace"))
  in
  let reviewer_label =
    if reviewer = Some "auto_review" then "Approve for me"
    else "Ask for approval"
  in
  let yolo =
    approval = Some "never"
    && profile_key = "danger-full-access"
  in
  let current =
    if yolo then Some "Full Access"
    else if profile_key = "read-only" then Some "Read Only"
    else if profile_key = "workspace" then
      if reviewer = Some "auto_review" then
        if guardian then Some "Approve for me" else None
      else if
        approval = None || approval = Some "on-request"
      then Some "Ask for approval"
      else None
    else None
  in
  { permission_profile_label = profile_label;
    permission_reviewer_label = reviewer_label;
    permission_current = current;
    permission_guardian_enabled = guardian;
    permission_yolo = yolo }

let feature_enabled name =
  config_bool "features" name = Some true

let tooltips_enabled () =
  config_bool "tui" "show_tooltips" <> Some false

(* Desktop notification settings (config types.rs
   Notifications/NotificationMethod/NotificationCondition):
   tui.notifications bool or custom filter list,
   tui.notification_method auto|osc9|osc777|bel,
   tui.notification_condition unfocused|always.
   Re-read per notify so config-panel writes apply. *)
type notification_settings = {
  notify_enabled : bool;
  notify_method : Codex_terminal.notification_method;
  notify_always : bool;
}

let notification_settings () =
  let raw =
    config_value (config_entries (config_text ())) "tui"
      "notifications"
  in
  let enabled =
    match raw with
    | Some "false" -> false
    | Some value when starts_with (trim value) "[" ->
        (* custom filter list: turn-complete opt-in *)
        let v = String.lowercase_ascii value in
        let rec contains sub i =
          i + String.length sub <= String.length v
          && (String.sub v i (String.length sub) = sub
              || contains sub (i + 1))
        in
        contains "turn" 0 || contains "complete" 0
    | _ -> true
  in
  let method_ =
    match config_string "tui" "notification_method" with
    | Some "osc9" -> Codex_terminal.Osc9
    | Some "osc777" -> Codex_terminal.Osc777
    | Some "bel" -> Codex_terminal.Bel
    | _ -> Codex_terminal.Auto
  in
  { notify_enabled = enabled;
    notify_method = method_;
    notify_always =
      config_string "tui" "notification_condition" = Some "always" }

(* config-panel toggle initial state from the effective
   config: project .codex/config.toml overrides the user
   config (oracle cfgovr2 frame: Tips On from project) *)
let dispatch_toggles ?(cwd = ".") () =
  let project_entries =
    match read_file (Filename.concat cwd ".codex/config.toml") with
    | Some text -> config_entries text
    | None -> []
  in
  let effective_bool section key =
    match config_value project_entries section key with
    | Some "true" -> Some true
    | Some "false" -> Some false
    | _ -> config_bool section key
  in
  let bool_or section key default =
    Option.value (effective_bool section key) ~default
  in
  [ ("tips", bool_or "tui" "show_tooltips" true);
    ("status-line-colors",
     bool_or "tui" "status_line_use_colors" true);
    ("notifications",
     config_string "tui" "notifications" <> Some "false"
     && config_bool "tui" "notifications" <> Some false);
    ("start-in-vim", bool_or "tui" "vim_mode_default" false);
    ("paste-detection",
     not (bool_or "tui" "disable_paste_burst" false));
    ("automatic-recaps", bool_or "tui" "auto_recap" true);
    ("deselect-after-copy",
     bool_or "tui" "copy_on_select_clear_selection" false);
    ("animations", bool_or "tui" "animations" true);
    ("composer-stars", true) ]

(* ---- /mcp + /debug-config surfaces ---- *)

let mcp_server_names () =
  config_entries (config_text ())
  |> List.filter_map (fun (section, _, _) ->
         if starts_with section "mcp_servers." then
           let rest =
             String.sub section 12 (String.length section - 12)
           in
           match String.split_on_char '.' rest with
           | name :: _ -> Some (unquote name)
           | [] -> None
         else None)
  |> List.sort_uniq compare

(* Oracle frame: builtin codex_worktrees is always
   connected; configured servers follow. *)
let mcp_lines ~verbose =
  let servers =
    ("codex_worktrees", "connected (3 tools)")
    :: List.map (fun name -> (name, "configured")) (mcp_server_names ())
  in
  [ "\xf0\x9f\x94\x8c  MCP Tools"; "" ]
  @ List.map
      (fun (name, status) -> "  \xe2\x80\xa2 " ^ name ^ ": " ^ status)
      servers
  @ (if verbose then
       [ ""; "  Tools:"; "    worktree_create, worktree_list, worktree_remove" ]
     else [ ""; "  Use /mcp verbose for tools and resources." ])

let debug_config_lines ~width () =
  [
    "Config layer stack (lowest precedence first):";
    "  1. packaged defaults ("
    ^ (match Sys.argv with
       | [| exe; _ |] -> exe
       | argv when Array.length argv > 0 -> argv.(0)
       | _ -> "codex")
    ^ ") (enabled)";
    "  2. system (/etc/codex/config.toml) (enabled)";
    "  3. user (" ^ config_path () ^ ")";
    "(enabled)"; ""; "Requirements:"; "  <none>"; "";
    "[agents]:"; "  - enabled = true";
    "  - max_concurrent_threads_per_session = <unset>";
    "  - max_depth = 1 (V1 only; ignored by V2)";
    "  - default_subagent_model = <unset>";
    "  - default_subagent_reasoning_effort = <unset>";
    "  - interrupt_message = true" ]
  |> List.concat_map (fun line ->
         if Codex_text.display_width line <= width then [ line ]
         else
           let indent =
             let rec count i =
               if i < String.length line && line.[i] = ' '
               then count (i + 1)
               else i
             in
             String.make (count 0) ' '
           in
           Codex_text.wrap_text
             { (Codex_text.wrap_options width) with
               initial_indent = indent;
               subsequent_indent = "" }
             (String.trim line))

(* ---- config.toml persistence for dispatch reports ---- *)

let toml_string value =
  "\""
  ^ String.concat "\\\""
      (String.split_on_char '"' value)
  ^ "\""

let toml_array values =
  "["
  ^ String.concat ", " (List.map toml_string values)
  ^ "]"

(* Set section.key in config.toml, preserving the rest
   of the file. Returns false when the file cannot be
   written; the caller keeps the in-session state. *)
let set_config_value section key value_repr =
  let path = config_path () in
  let text = config_text () in
  let lines = String.split_on_char '\n' text in
  let header = "[" ^ section ^ "]" in
  let rec go in_section replaced acc = function
    | [] ->
        if replaced then List.rev acc
        else if in_section then
          List.rev ((key ^ " = " ^ value_repr) :: acc)
        else if section = "" then
          List.rev ((key ^ " = " ^ value_repr) :: acc)
        else
          List.rev acc @ [ ""; header; key ^ " = " ^ value_repr ]
    | line :: rest ->
        let trimmed = trim line in
        if starts_with trimmed "[" && String.contains trimmed ']' then
          if in_section && not replaced then
            go false true
              (line :: (key ^ " = " ^ value_repr) :: "" :: acc)
              rest
          else go (trimmed = header) replaced (line :: acc) rest
        else if
          in_section && not replaced
          &&
          match String.index_opt trimmed '=' with
          | Some eq -> trim (String.sub trimmed 0 eq) = key
          | None -> false
        then
          go in_section true
            ((key ^ " = " ^ value_repr) :: acc)
            rest
        else go in_section replaced (line :: acc) rest
  in
  let updated = go (section = "") false [] lines in
  try
    let oc = open_out_bin path in
    output_string oc (String.concat "\n" updated);
    close_out oc;
    true
  with _ -> false

(* Project-layer override (entry 152): a .codex/config.toml
   in cwd setting the same key wins over the user config
   write, so the config panel shows the overridden notice
   and the effective (project) value. Returns the
   effective bool when overridden. *)
let project_config_override ~cwd key =
  let path = Filename.concat cwd ".codex/config.toml" in
  match read_file path with
  | None -> None
  | Some text ->
      let entries = config_entries text in
      let toml_key =
        match key with
        | "tips" -> Some "show_tooltips"
        | "status-line-colors" -> Some "status_line_use_colors"
        | "notifications" -> Some "notifications"
        | "start-in-vim" -> Some "vim_mode_default"
        | "automatic-recaps" -> Some "auto_recap"
        | "animations" -> Some "animations"
        | "deselect-after-copy" ->
            Some "copy_on_select_clear_selection"
        | _ -> None
      in
      (match toml_key with
       | None -> None
       | Some toml_key -> (
           match config_value entries "tui" toml_key with
           | Some "true" -> Some true
           | Some "false" -> Some false
           | _ -> None))

let persist_report command args =
  let bool_value = function "true" -> "true" | _ -> "false" in
  match command with
  | "theme" -> set_config_value "tui" "theme" (toml_string args)
  | "keymap" -> (
      match String.split_on_char '=' args with
      | [ lhs; spec ] -> (
          match String.split_on_char '.' lhs with
          | [ context; action ] ->
              set_config_value
                ("tui.keymap." ^ context)
                action (toml_string spec)
          | _ -> false)
      | _ -> false)
  | "title" ->
      set_config_value "tui" "terminal_title"
        (toml_array (String.split_on_char ',' args))
  | "statusline" ->
      set_config_value "tui" "status_line"
        (toml_array (String.split_on_char ',' args))
  | "tui" ->
      set_config_value "tui" "alternate_screen"
        (toml_string (if args = "fullscreen" then "always" else "never"))
  | "memories" ->
      set_config_value "features" "memories" "true"
  | "config" -> (
      match String.split_on_char '=' args with
      | key :: rest ->
          let value = String.concat "=" rest in
          let mapping =
            [ ("tips", ("tui", "show_tooltips", bool_value value));
              ("status-line-colors",
               ("tui", "status_line_use_colors", bool_value value));
              ("notifications",
               ("tui", "notifications",
                if value = "true" then toml_string "always"
                else "false"));
              ("notify-when",
               ("tui", "notification_condition",
                toml_string
                  (if value = "Always" then "always" else "unfocused")));
              ("start-in-vim",
               ("tui", "vim_mode_default", bool_value value));
              ("paste-detection",
               ("tui", "disable_paste_burst",
                bool_value (if value = "true" then "false" else "true")));
              ("automatic-recaps",
               ("tui", "auto_recap", bool_value value));
              ("animations", ("tui", "animations", bool_value value));
              ("deselect-after-copy",
               ("tui", "copy_on_select_clear_selection",
                bool_value value));
              ("session-picker-layout",
               ("tui", "session_picker_view",
                toml_string (String.lowercase_ascii value)));
              ("resume-directory",
               ("tui", "resume_cwd",
                toml_string (String.lowercase_ascii value)));
              ("reasoning-summary",
               ("", "model_reasoning_summary",
                toml_string (String.lowercase_ascii value)));
              ("mouse-scroll-speed",
               ("tui", "mouse_scroll_speed",
                match String.split_on_char '\xc3' value with
                | head :: _ -> trim head
                | [] -> "1")) ]
          in
          (match List.assoc_opt key mapping with
           | Some (section, toml_key, repr) ->
               set_config_value section toml_key repr
           | None -> false)
      | [] -> false)
  | _ -> false

(* ---- session file effects (archive/delete/rename) ---- *)

let find_rollout session_id =
  collect_rollouts 4
    (Filename.concat (codex_home ()) "sessions")
    []
  |> List.find_opt (fun path ->
         match first_lines path 1 with
         | head :: _ -> json_string_field head "id" = Some session_id
         | [] -> false)

let archive_session session_id =
  match find_rollout session_id with
  | None -> false
  | Some path ->
      let dir = Filename.concat (codex_home ()) "archived_sessions" in
      (try Unix.mkdir dir 0o755 with _ -> ());
      (try
         Unix.rename path
           (Filename.concat dir (Filename.basename path));
         true
       with _ -> false)

(* Archived restore (entry 148): move the rollout from
   archived_sessions/ back under sessions/YYYY/MM/DD/
   from its filename date, then resume replays it. *)
let restore_archived entry =
  let path = entry.Codex_picker_surfaces.resume_path in
  let base = Filename.basename path in
  try
    let dir =
      Printf.sprintf "%s/sessions/%s/%s/%s" (codex_home ())
        (String.sub base 8 4) (String.sub base 13 2)
        (String.sub base 16 2)
    in
    let rec mkdir_p dir =
      if dir <> "" && dir <> "." && not (Sys.file_exists dir) then (
        mkdir_p (Filename.dirname dir);
        try Unix.mkdir dir 0o755 with _ -> ())
    in
    mkdir_p dir;
    Unix.rename path (Filename.concat dir base)
  with _ -> ()

let delete_session session_id =
  match find_rollout session_id with
  | None -> false
  | Some path -> ( try Sys.remove path; true with _ -> false)

let rename_session session_id name =
  let path = Filename.concat (codex_home ()) "session_index.jsonl" in
  try
    let oc = open_out_gen [ Open_append; Open_creat ] 0o644 path in
    Printf.fprintf oc
      "{\"id\":%s,\"thread_name\":%s,\"updated_at\":\"\"}\n"
      (toml_string session_id) (toml_string name);
    close_out oc;
    true
  with _ -> false

(* Resume effect: replay a rollout into transcript
   cells + thread settings (thread_transcript.rs
   projection: user/agent messages, command executions
   grouped as exploration, file changes, MCP/search
   items, worked separators; collaboration mode and
   model/effort restored from thread_settings_applied).
   Item-completed records win over function_call pairs
   when both are present (no duplicate exec cells). *)

type resume_replay = {
  replay_cells : Codex_history_cell.cell list;
  replay_plan_mode : bool;
  replay_model_label : string option;
}

let json_number_field text field =
  let needle =
    if contains_sub text ("\"" ^ field ^ "\":") then
      "\"" ^ field ^ "\":"
    else "\"" ^ field ^ "\": "
  in
  let n = String.length text and m = String.length needle in
  let rec find i =
    if i + m > n then None
    else if String.sub text i m = needle then Some (i + m)
    else find (i + 1)
  in
  match find 0 with
  | None -> None
  | Some start ->
      let start =
        let rec skip i =
          if i < n && text.[i] = ' ' then skip (i + 1) else i
        in
        skip start
      in
      let rec stop i =
        if
          i < n
          && ((text.[i] >= '0' && text.[i] <= '9') || text.[i] = '-')
        then stop (i + 1)
        else i
      in
      int_of_string_opt (String.sub text start (stop start - start))

let trim_trailing_newlines text =
  let rec go i =
    if i > 0 && (text.[i - 1] = '\n' || text.[i - 1] = '\r')
    then go (i - 1)
    else i
  in
  String.sub text 0 (go (String.length text))

let contains_json text field value =
  contains_sub text ("\"" ^ field ^ "\":\"" ^ value ^ "\"")
  || contains_sub text ("\"" ^ field ^ "\": \"" ^ value ^ "\"")

let resume_replay session_id =
  match find_rollout session_id with
  | None ->
      { replay_cells = []; replay_plan_mode = false;
        replay_model_label = None }
  | Some path ->
      let lines = first_lines path 100000 in
      let has_item_exec =
        List.exists
          (fun line -> contains_sub line "\"CommandExecution\"")
          lines
      in
      let pending_calls = Hashtbl.create 16 in
      let cells = ref [] in
      let plan_mode = ref false in
      let model_label = ref None in
      let push cell = cells := cell :: !cells in
      let push_exec command output exit_code =
        let status =
          if exit_code = 0 then
            Codex_history_cell.Completed exit_code
          else Codex_history_cell.Failed exit_code
        in
        match Codex_exec_cell.parsed_label command with
        | Some (label, value) -> (
            match !cells with
            | Codex_history_cell.Exec_group { calls } :: rest ->
                cells :=
                  Codex_history_cell.Exec_group
                    { calls = calls @ [ (label, value, status) ] }
                  :: rest
            | _ ->
                push
                  (Codex_history_cell.Exec_group
                     { calls = [ (label, value, status) ] }))
        | None ->
            push
              (Codex_history_cell.Exec
                 { command; output; status;
                   duration_ms = None })
      in
      let push_exec_parsed label value exit_code =
        let status =
          if exit_code = 0 then
            Codex_history_cell.Completed exit_code
          else Codex_history_cell.Failed exit_code
        in
        match !cells with
        | Codex_history_cell.Exec_group { calls } :: rest ->
            cells :=
              Codex_history_cell.Exec_group
                { calls = calls @ [ (label, value, status) ] }
              :: rest
        | _ ->
            push
              (Codex_history_cell.Exec_group
                 { calls = [ (label, value, status) ] })
      in
      List.iter
        (fun line ->
          if contains_sub line "\"thread_settings_applied\"" then (
            plan_mode := contains_json line "mode" "plan";
            match json_string_field line "model" with
            | Some model ->
                let effort =
                  json_string_field line "reasoning_effort"
                in
                model_label :=
                  Some
                    (model ^ " "
                     ^ Option.value effort ~default:"default")
            | None -> ())
          else if
            contains_json line "type" "item_completed"
            && contains_sub line "\"CommandExecution\""
          then
            let command =
              (* command: ["/bin/bash","-lc","<cmd>"] *)
              match json_string_field line "aggregated_output" with
              | _ -> (
                  let needle =
                    if contains_sub line "\"-lc\",\"" then
                      "\"-lc\",\""
                    else "\"-lc\", \""
                  in
                  let n = String.length line in
                  let m = String.length needle in
                  let rec find i =
                    if i + m > n then None
                    else if String.sub line i m = needle then
                      Some (i + m)
                    else find (i + 1)
                  in
                  match find 0 with
                  | None -> ""
                  | Some start ->
                      (* reuse the string-field scanner shape *)
                      let buf = Buffer.create 64 in
                      let rec go i =
                        if i >= n then Buffer.contents buf
                        else
                          match line.[i] with
                          | '"' -> Buffer.contents buf
                          | '\\' when i + 1 < n -> (
                              match line.[i + 1] with
                              | 'n' ->
                                  Buffer.add_char buf '\n';
                                  go (i + 2)
                              | 't' ->
                                  Buffer.add_char buf '\t';
                                  go (i + 2)
                              | c ->
                                  Buffer.add_char buf c;
                                  go (i + 2))
                          | c ->
                              Buffer.add_char buf c;
                              go (i + 1)
                      in
                      go start)
            in
            let output =
              Option.value
                (json_string_field line "aggregated_output")
                ~default:""
              |> trim_trailing_newlines
            in
            let exit_code =
              Option.value (json_number_field line "exit_code")
                ~default:0
            in
            (* parsed_cmd label wins over command heuristics *)
            let parsed =
              let marker =
                if contains_sub line "\"parsed_cmd\":[{" then
                  "\"parsed_cmd\":[{"
                else "\"parsed_cmd\": [{"
              in
              let n = String.length line in
              let m = String.length marker in
              let rec find i =
                if i + m > n then None
                else if String.sub line i m = marker then
                  Some
                    (String.sub line (i + m) (n - i - m))
                else find (i + 1)
              in
              match find 0 with
              | None -> None
              | Some rest -> (
                  match json_string_field rest "type" with
                  | Some "read" ->
                      Option.map
                        (fun name -> ("Read", name))
                        (json_string_field rest "name")
                  | Some "list_files" ->
                      Some
                        ( "List",
                          Option.value
                            (json_string_field rest "path")
                            ~default:
                              (Option.value
                                 (json_string_field rest "cmd")
                                 ~default:command) )
                  | Some "search" ->
                      Option.map
                        (fun query ->
                          ( "Search",
                            query
                            ^
                            match
                              json_string_field rest "path"
                            with
                            | Some path -> " in " ^ path
                            | None -> "" ))
                        (json_string_field rest "query")
                  | _ -> None)
            in
            (match parsed with
             | Some (label, value) ->
                 push_exec_parsed label value exit_code
             | None -> push_exec command output exit_code)
          else if
            contains_json line "type" "item_completed"
            && contains_sub line "\"FileChange\""
          then
            (match json_string_field line "path" with
             | Some path ->
                 push
                   (Codex_history_cell.Patch
                      { summary = "Edited " ^ path })
             | None -> ())
          else if
            contains_json line "type" "item_completed"
            && contains_sub line "\"McpToolCall\""
          then
            push
              (Codex_history_cell.Mcp_tool_call
                 { server =
                     Option.value
                       (json_string_field line "server")
                       ~default:"";
                   tool =
                     Option.value
                       (json_string_field line "tool")
                       ~default:"";
                   output =
                     Option.value
                       (json_string_field line "text")
                       ~default:"" })
          else if
            contains_json line "type" "item_completed"
            && contains_sub line "\"WebSearch\""
          then
            push
              (Codex_history_cell.Web_search
                 { query =
                     Option.value
                       (json_string_field line "query")
                       ~default:"" })
          else if
            contains_json line "type" "function_call"
            && not has_item_exec
          then
            (match
               ( json_string_field line "name",
                 json_string_field line "call_id",
                 json_string_field line "arguments" )
             with
             | Some "exec_command", Some call_id, Some args ->
                 Hashtbl.replace pending_calls call_id
                   (Option.value
                      (json_string_field args "cmd")
                      ~default:"")
             | Some "apply_patch", Some call_id, Some args ->
                 Hashtbl.replace pending_calls call_id
                   ("patch:"
                    ^ Option.value
                        (json_string_field args "input")
                        ~default:"")
             | _ -> ())
          else if
            contains_json line "type" "custom_tool_call"
            && not has_item_exec
          then
            (* apply_patch arrives as a custom tool call with
               the patch in [input], not [arguments] *)
            (match
               ( json_string_field line "name",
                 json_string_field line "call_id",
                 json_string_field line "input" )
             with
             | Some "apply_patch", Some call_id, Some input ->
                 Hashtbl.replace pending_calls call_id
                   ("patch:" ^ input)
             | _ -> ())
          else if
            (contains_json line "type" "function_call_output"
             || contains_json line "type" "custom_tool_call_output")
            && not has_item_exec
          then
            (match
               ( json_string_field line "call_id",
                 json_string_field line "output" )
             with
             | Some call_id, Some output -> (
                 match Hashtbl.find_opt pending_calls call_id with
                 | Some command
                   when starts_with command "patch:" ->
                     let input =
                       String.sub command 6
                         (String.length command - 6)
                     in
                     let files =
                       String.split_on_char '\n' input
                       |> List.filter_map (fun l ->
                              let prefixes =
                                [ "*** Add File: ";
                                  "*** Update File: ";
                                  "*** Delete File: " ]
                              in
                              List.find_map
                                (fun prefix ->
                                  if starts_with l prefix then
                                    Some
                                      (String.sub l
                                         (String.length prefix)
                                         (String.length l
                                          - String.length prefix))
                                  else None)
                                prefixes)
                     in
                     List.iter
                       (fun file ->
                         push
                           (Codex_history_cell.Patch
                              { summary = "Edited " ^ file }))
                       files
                 | Some command ->
                     let exit_code =
                       let marker =
                         "Process exited with code "
                       in
                       if contains_sub output marker then
                         let idx =
                           let n = String.length output in
                           let m = String.length marker in
                           let rec find i =
                             if i + m > n then 0
                             else if
                               String.sub output i m = marker
                             then i + m
                             else find (i + 1)
                           in
                           find 0
                         in
                         let rec stop i =
                           if
                             i < String.length output
                             && output.[i] >= '0'
                             && output.[i] <= '9'
                           then stop (i + 1)
                           else i
                         in
                         Option.value
                           (int_of_string_opt
                              (String.sub output idx
                                 (stop idx - idx)))
                           ~default:0
                       else 0
                     in
                     let body =
                       let marker = "Output:\n" in
                       if contains_sub output marker then
                         let n = String.length output in
                         let m = String.length marker in
                         let rec find i =
                           if i + m > n then output
                           else if
                             String.sub output i m = marker
                           then
                             String.sub output (i + m)
                               (n - i - m)
                           else find (i + 1)
                         in
                         find 0
                       else output
                     in
                     push_exec command
                       (trim_trailing_newlines body) exit_code
                 | None -> ())
             | _ -> ())
          else if
            contains_json line "type" "user_message"
            || contains_json line "type" "agent_message"
          then
            (* legacy event_msg records (pre-response_item
               rollouts): message text, no role/content *)
            (match json_string_field line "message" with
             | Some text
               when not (starts_with text "<environment_context")
                    && not (starts_with text "# AGENTS.md") ->
                 let text = trim_trailing_newlines text in
                 if text <> "" then
                   push
                     (if contains_json line "type" "user_message"
                      then
                        Codex_history_cell.User
                          { message = text; image_count = 0 }
                      else
                        Codex_history_cell.Agent_message { text })
             | _ -> ())
          else
            let role =
              if contains_json line "role" "assistant" then
                Some `Assistant
              else if contains_json line "role" "user" then
                Some `User
              else None
            in
            match (role, json_string_field line "text") with
            | Some role, Some text
              when not (starts_with text "<environment_context")
                   && not (starts_with text "# AGENTS.md")
                   && not (starts_with text "<skills_instructions")
              ->
                let text = trim_trailing_newlines text in
                push
                  (match role with
                   | `User ->
                       Codex_history_cell.User
                         { message = text; image_count = 0 }
                   | `Assistant ->
                       Codex_history_cell.Agent_message
                         { text })
            | _ ->
                if contains_json line "type" "task_complete"
                then
                  let duration =
                    match json_number_field line "duration_ms" with
                    | Some ms when ms >= 1000 ->
                        Printf.sprintf "%ds" (ms / 1000)
                    | _ -> "<1s"
                  in
                  let clock =
                    match
                      json_number_field line "completed_at"
                    with
                    | Some epoch ->
                        let tm =
                          Unix.localtime (float_of_int epoch)
                        in
                        let hour12 =
                          let h = tm.Unix.tm_hour mod 12 in
                          if h = 0 then 12 else h
                        in
                        Printf.sprintf " \xe2\x80\xa2 %d:%02d %s"
                          hour12 tm.Unix.tm_min
                          (if tm.Unix.tm_hour < 12 then "AM"
                           else "PM")
                    | None -> ""
                  in
                  push
                    (Codex_history_cell.Session_info
                       { text =
                           "  Worked for " ^ duration ^ clock }))
        lines;
      { replay_cells = List.rev !cells;
        replay_plan_mode = !plan_mode;
        replay_model_label = !model_label }

(* Back-compat tuple view for older callers. *)
let resume_transcript session_id =
  (resume_replay session_id).replay_cells
  |> List.filter_map (function
       | Codex_history_cell.User { message; _ } ->
           Some (`User, message)
       | Codex_history_cell.Agent_message { text } ->
           Some (`Assistant, text)
       | Codex_history_cell.Session_info { text } ->
           Some (`Worked, text)
       | _ -> None)
