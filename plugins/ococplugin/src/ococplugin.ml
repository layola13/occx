(* ococplugin: occx host-bridge plugin for ococ (opencode) plugins,
   written in OCaml. Install this one plugin and occx can read the
   ococ plugins already installed globally/project-locally: they are
   compiled OCaml executables speaking NDJSON ({id,method,params} /
   {id,result|error}, reverse {reverse_id,method,params}), so the
   bridge spawns them unchanged — no recompile, no source translation.

   Surfaces (P0+P1 + hook surface):
   - discovery: global config dir (OPENCODE_CONFIG_DIR, else
     $XDG_CONFIG_HOME/opencode, else ~/.config/opencode) and project
     .opencode, each scanned for plugin/ + plugins/ children, plus
     opencode.json(c) "plugin" entries (string | {package,options},
     "-target" removes, "./" "../" relative to the config dir,
     file:// unwrapped; npm specifiers are reported, never installed
     here — install via ococ first, then global discovery finds them).
   - trust: loading executes an arbitrary binary, so nothing runs
     until `ococplugin trust <name>` pins its content hash. A changed
     byte makes it untrusted again. Untrusted plugins are listed in
     doctor and skipped with a visible notice, never silently run.
   - tools: trusted plugins' tools are exposed over MCP
     (<plugin>__<tool>), server commands via the ococplugin_command
     MCP tool / CLI. Plugin processes have no OS sandbox (same
     caliber as MCP); approval stays on the occx side.
   - hooks: every ococ hook point is classified below. Mapped points
     dispatch live (tool execute.before/after, shell create.before,
     permission evaluate, session prompt/context/fork/compaction/
     experimental.idle); unmapped points are explicitly unsupported
     in doctor and dispatch, never silently dropped. Constraint
     hooks fail closed; observation hook failures are visible.
   - tui/sidebar/dialog/panel/frontend, artifact/vcs/worktree
     providers, transforms: explicitly unsupported (doctor lists
     them per plugin), not faked. *)

let fail msg = prerr_endline ("ococplugin: " ^ msg); exit 1
let notice msg = prerr_endline ("ococplugin: " ^ msg)

let read_file p =
  let ic = open_in_bin p in
  let n = in_channel_length ic in
  let s = really_input_string ic n in
  close_in ic; s

let write_file p s =
  let oc = open_out_bin p in output_string oc s; close_out oc

let file_exists p = try ignore (Unix.stat p); true with _ -> false
let is_dir p = try (Unix.stat p).Unix.st_kind = Unix.S_DIR with _ -> false
let is_exe p =
  try (Unix.stat p).Unix.st_kind = Unix.S_REG
      && (Unix.access p [ Unix.X_OK ]; true)
  with _ -> false

let rec mkdir_p d =
  if d <> "" && d <> "." && not (file_exists d) then begin
    mkdir_p (Filename.dirname d);
    try Unix.mkdir d 0o755 with Unix.Unix_error (Unix.EEXIST, _, _) -> ()
  end

let home () = try Sys.getenv "HOME" with Not_found -> ""
let env_or name default =
  match Sys.getenv_opt name with Some v when v <> "" -> v | _ -> default

let codex_home () =
  env_or "CODEX_HOME" (Filename.concat (home ()) ".codex")

let state_dir () = Filename.concat (codex_home ()) "ococplugin"

let starts_with s p =
  String.length s >= String.length p && String.sub s 0 (String.length p) = p

let ends_with s p =
  String.length s >= String.length p
  && String.sub s (String.length s - String.length p) (String.length p) = p

let contains_sub s sub =
  let n = String.length s and m = String.length sub in
  let rec go i = i + m <= n && (String.sub s i m = sub || go (i + 1)) in
  m = 0 || go 0

let normalize_path path =
  let absolute = starts_with path "/" in
  let parts =
    List.fold_left
      (fun acc part ->
        match part with
        | "" | "." -> acc
        | ".." -> (match acc with
            | ".." :: _ -> ".." :: acc
            | _ :: rest -> rest
            | [] -> if absolute then [] else [ ".." ])
        | part -> part :: acc)
      [] (String.split_on_char '/' path)
  in
  let joined = String.concat "/" (List.rev parts) in
  if absolute then "/" ^ joined else if joined = "" then "." else joined

let absolutize p =
  if Filename.is_relative p
  then normalize_path (Filename.concat (Sys.getcwd ()) p)
  else normalize_path p

(* ---- JSON (numbers keep their literal) ---- *)
type json = Null | Bool of bool | Num of string | Str of string
          | Arr of json list | Obj of (string * json) list

exception Bad_json of string

let parse_json s =
  let n = String.length s and i = ref 0 in
  let peek () = if !i < n then s.[!i] else '\000' in
  let skip () =
    while !i < n
          && (match s.[!i] with ' ' | '\t' | '\n' | '\r' -> true | _ -> false)
    do incr i done in
  let expect c =
    skip ();
    if peek () <> c then raise (Bad_json ("expected " ^ String.make 1 c));
    incr i in
  let rec value () =
    skip ();
    match peek () with
    | '{' ->
        incr i;
        let rec fields acc =
          skip ();
          if peek () = '}' then (incr i; Obj (List.rev acc))
          else
            let k = string_ () in
            expect ':';
            let v = value () in
            skip ();
            if peek () = ',' then (incr i; fields ((k, v) :: acc))
            else (expect '}'; Obj (List.rev ((k, v) :: acc)))
        in fields []
    | '[' ->
        incr i;
        let rec items acc =
          skip ();
          if peek () = ']' then (incr i; Arr (List.rev acc))
          else
            let v = value () in
            skip ();
            if peek () = ',' then (incr i; items (v :: acc))
            else (expect ']'; Arr (List.rev (v :: acc)))
        in items []
    | '"' -> Str (string_ ())
    | 't' -> lit "true" (Bool true)
    | 'f' -> lit "false" (Bool false)
    | 'n' -> lit "null" Null
    | _ ->
        let st = !i in
        while !i < n
              && (match s.[!i] with
                  | '0' .. '9' | '-' | '+' | '.' | 'e' | 'E' -> true
                  | _ -> false)
        do incr i done;
        if st = !i then raise (Bad_json "bad value");
        Num (String.sub s st (!i - st))
  and lit w v =
    if !i + String.length w > n || String.sub s !i (String.length w) <> w
    then raise (Bad_json "bad literal");
    i := !i + String.length w; v
  and string_ () =
    skip (); expect '"';
    let b = Buffer.create 32 in
    let add_cp cp =
      if cp < 0x80 then Buffer.add_char b (Char.chr cp)
      else if cp < 0x800 then begin
        Buffer.add_char b (Char.chr (0xC0 lor (cp lsr 6)));
        Buffer.add_char b (Char.chr (0x80 lor (cp land 0x3F)))
      end else if cp < 0x10000 then begin
        Buffer.add_char b (Char.chr (0xE0 lor (cp lsr 12)));
        Buffer.add_char b (Char.chr (0x80 lor ((cp lsr 6) land 0x3F)));
        Buffer.add_char b (Char.chr (0x80 lor (cp land 0x3F)))
      end else begin
        Buffer.add_char b (Char.chr (0xF0 lor (cp lsr 18)));
        Buffer.add_char b (Char.chr (0x80 lor ((cp lsr 12) land 0x3F)));
        Buffer.add_char b (Char.chr (0x80 lor ((cp lsr 6) land 0x3F)));
        Buffer.add_char b (Char.chr (0x80 lor (cp land 0x3F)))
      end in
    let hex4 () =
      if !i + 4 > n then raise (Bad_json "bad \\u escape");
      let h = String.sub s !i 4 in
      i := !i + 4;
      try int_of_string ("0x" ^ h) with _ -> raise (Bad_json "bad \\u escape")
    in
    let rec go () =
      if !i >= n then raise (Bad_json "unterminated string");
      match s.[!i] with
      | '"' -> incr i
      | '\\' ->
          incr i;
          (match peek () with
           | 'n' -> Buffer.add_char b '\n'; incr i
           | 't' -> Buffer.add_char b '\t'; incr i
           | 'r' -> Buffer.add_char b '\r'; incr i
           | 'b' -> Buffer.add_char b '\b'; incr i
           | 'f' -> Buffer.add_char b '\012'; incr i
           | '/' -> Buffer.add_char b '/'; incr i
           | '\\' -> Buffer.add_char b '\\'; incr i
           | '"' -> Buffer.add_char b '"'; incr i
           | 'u' ->
               incr i;
               let cp = hex4 () in
               if cp >= 0xD800 && cp <= 0xDBFF
                  && !i + 6 <= n && s.[!i] = '\\' && s.[!i + 1] = 'u'
               then begin
                 i := !i + 2;
                 let lo = hex4 () in
                 add_cp (0x10000 + ((cp - 0xD800) lsl 10) + (lo - 0xDC00))
               end else add_cp cp
           | c -> raise (Bad_json ("bad escape \\" ^ String.make 1 c)));
          go ()
      | c -> Buffer.add_char b c; incr i; go ()
    in go (); Buffer.contents b
  in
  let v = value () in skip (); v

let parse_json_opt s = try Some (parse_json s) with Bad_json _ -> None

let json_escape b s =
  Buffer.add_char b '"';
  String.iter
    (fun c ->
      match c with
      | '"' -> Buffer.add_string b "\\\""
      | '\\' -> Buffer.add_string b "\\\\"
      | '\n' -> Buffer.add_string b "\\n"
      | '\r' -> Buffer.add_string b "\\r"
      | '\t' -> Buffer.add_string b "\\t"
      | c when Char.code c < 0x20 ->
          Buffer.add_string b (Printf.sprintf "\\u%04x" (Char.code c))
      | c -> Buffer.add_char b c)
    s;
  Buffer.add_char b '"'

let json_to_string j =
  let b = Buffer.create 256 in
  let rec go = function
    | Null -> Buffer.add_string b "null"
    | Bool v -> Buffer.add_string b (if v then "true" else "false")
    | Num s -> Buffer.add_string b s
    | Str s -> json_escape b s
    | Arr items ->
        Buffer.add_char b '[';
        List.iteri (fun k v -> if k > 0 then Buffer.add_char b ','; go v) items;
        Buffer.add_char b ']'
    | Obj fields ->
        Buffer.add_char b '{';
        List.iteri
          (fun k (name, v) ->
            if k > 0 then Buffer.add_char b ',';
            json_escape b name; Buffer.add_char b ':'; go v)
          fields;
        Buffer.add_char b '}'
  in go j; Buffer.contents b

let field j k = match j with Obj fs -> List.assoc_opt k fs | _ -> None
let as_str = function Some (Str s) -> Some s | _ -> None
let as_arr = function Some (Arr l) -> l | _ -> []
let str_field j k = as_str (field j k)

(* JSONC: strip // and block comments + trailing commas, string-aware
   (a https:// URL inside a string must survive). *)
let strip_jsonc s =
  let n = String.length s in
  let b = Buffer.create n in
  let rec go i in_str =
    if i < n then
      if in_str then begin
        Buffer.add_char b s.[i];
        if s.[i] = '\\' && i + 1 < n then begin
          Buffer.add_char b s.[i + 1]; go (i + 2) true
        end else go (i + 1) (s.[i] <> '"')
      end else if s.[i] = '"' then (Buffer.add_char b s.[i]; go (i + 1) true)
      else if s.[i] = '/' && i + 1 < n && s.[i + 1] = '/' then
        let rec eol j = if j < n && s.[j] <> '\n' then eol (j + 1) else j in
        go (eol i) false
      else if s.[i] = '/' && i + 1 < n && s.[i + 1] = '*' then
        let rec close j =
          if j + 1 < n && not (s.[j] = '*' && s.[j + 1] = '/')
          then close (j + 1) else min n (j + 2) in
        go (close (i + 2)) false
      else if s.[i] = ',' then begin
        let rec nxt j =
          if j < n && (match s.[j] with ' ' | '\t' | '\n' | '\r' -> true | _ -> false)
          then nxt (j + 1) else j in
        let j = nxt (i + 1) in
        if j < n && (s.[j] = '}' || s.[j] = ']') then go (i + 1) false
        else (Buffer.add_char b s.[i]; go (i + 1) false)
      end else (Buffer.add_char b s.[i]; go (i + 1) false)
  in go 0 false; Buffer.contents b

(* ---- hook classification: every ococ hook point, no silent drops ----
   Mapped: dispatch live through `ococplugin hook` (install-hooks
   registers the codex events; Pre/PostToolUse also trigger from the
   occx core tool dispatch). Constraint = may reject, fail closed.
   Observation = failure is a visible notice, operation continues.
   Unsupported: no codex equivalent surface; doctor lists it and
   dispatch answers explicitly. *)
type hook_class =
  | Mapped of { codex_event : string; constraint_ : bool }
  | Unsupported of string

let hook_points : (string * string * hook_class) list =
  [ ("tool", "execute.before",
     Mapped { codex_event = "PreToolUse"; constraint_ = true });
    ("tool", "execute.after",
     Mapped { codex_event = "PostToolUse"; constraint_ = false });
    ("shell", "create.before",
     Mapped { codex_event = "PreToolUse"; constraint_ = true });
    ("permission", "evaluate",
     Mapped { codex_event = "PermissionRequest"; constraint_ = true });
    ("session", "prompt",
     Mapped { codex_event = "UserPromptSubmit"; constraint_ = true });
    ("session", "context",
     Mapped { codex_event = "PreModelRequest"; constraint_ = false });
    ("session", "fork",
     Mapped { codex_event = "SessionStart"; constraint_ = false });
    ("session", "compaction",
     Mapped { codex_event = "PreCompact"; constraint_ = false });
    ("session", "experimental.idle",
     Mapped { codex_event = "Stop"; constraint_ = false });
    ("aisdk", "sdk", Unsupported "no AI-SDK surface in codex");
    ("aisdk", "language", Unsupported "no AI-SDK surface in codex");
    ("session", "generate",
     Unsupported "no equivalent generation hook in codex");
    ("session", "title", Unsupported "no title-generation hook in codex");
    ("session", "experimental.model.resolve",
     Unsupported "model resolution is occx config, not a hook surface");
    ("session", "model.request",
     Unsupported "provider request assembly is not a hook surface");
    ("session", "http.request",
     Unsupported "transport requests are not a hook surface");
    ("session", "http.response",
     Unsupported "transport responses are not a hook surface");
    ("session", "experimental.ws.handshake",
     Unsupported "no websocket handshake hook in codex");
    ("session", "experimental.ws.send",
     Unsupported "no websocket send hook in codex");
    ("session", "experimental.ws.receive",
     Unsupported "no websocket receive hook in codex");
    ("session", "retry", Unsupported "no retry hook in codex");
    ("session", "experimental.step",
     Unsupported "no per-step hook in codex");
    ("push", "send", Unsupported "no push-notification surface in codex") ]

let hook_class_of domain name =
  List.find_opt (fun (d, n, _) -> d = domain && n = name) hook_points
  |> Option.map (fun (_, _, c) -> c)

let codex_events_mapped =
  [ "PreToolUse"; "PostToolUse"; "PermissionRequest"; "UserPromptSubmit";
    "PreModelRequest"; "SessionStart"; "PreCompact"; "Stop" ]

(* ---- discovery ---- *)
type discovered = {
  target : string;              (* normalized absolute path or specifier *)
  options : (string * json) list;
  origin : string;              (* global | project | config *)
  server_entry : string option;
  tui_entry : string option;
  frontend_entry : string option;
  problem : string option;      (* explicit load problem, never silent *)
}

let global_config_dir () =
  match Sys.getenv_opt "OCOCPLUGIN_GLOBAL_DIR" with
  | Some d when d <> "" -> d
  | _ ->
      (match Sys.getenv_opt "OPENCODE_CONFIG_DIR" with
       | Some d when d <> "" -> d
       | _ ->
           let root =
             env_or "XDG_CONFIG_HOME" (Filename.concat (home ()) ".config") in
           Filename.concat root "opencode")

let project_dir () =
  match Sys.getenv_opt "OCOCPLUGIN_PROJECT_DIR" with
  | Some d when d <> "" -> d
  | _ -> Filename.concat (Sys.getcwd ()) ".opencode"

let js_extensions =
  [ ".js"; ".mjs"; ".cjs"; ".jsx"; ".ts"; ".tsx"; ".mts"; ".cts" ]

let has_js_ext p =
  List.exists (ends_with (String.lowercase_ascii p)) js_extensions

let classify_target ~origin ~options target =
  let base =
    { target; options; origin; server_entry = None; tui_entry = None;
      frontend_entry = None; problem = None } in
  if is_dir target then begin
    let entry names =
      List.find_map
        (fun name ->
          let p = Filename.concat target name in
          if is_exe p then Some p else None)
        names in
    let server = entry [ "server"; "index"; "plugin" ] in
    let tui = entry [ "tui" ] in
    let frontend = entry [ "frontend" ] in
    let problem =
      match server with
      | Some _ -> None
      | None ->
          Some
            (if tui <> None || frontend <> None
             then "tui/frontend-only plugin: no server part; sidebar/panel \
                   surfaces are unsupported in occx (explicit, not faked)"
             else "no executable server/index/plugin entry in plugin \
                   directory (JS/TS entries need ococ migration to an \
                   OCaml executable named server)") in
    { base with server_entry = server; tui_entry = tui;
                frontend_entry = frontend; problem }
  end else if file_exists target then
    if has_js_ext target then
      { base with problem =
          Some "JS/TS plugin not supported: ococ removed the Bun/Node \
                runtime; migrate to a compiled OCaml executable named \
                server (docs/PLUGIN-OCAML.md in ococ)" }
    else if ends_with target ".ml" then
      { base with problem =
          Some "OCaml plugin source must be compiled first; ship the \
                executable as server" }
    else if is_exe target then { base with server_entry = Some target }
    else { base with problem = Some "not an executable plugin entry" }
  else
    { base with problem =
        Some "not installed locally: npm/package specifiers are not \
              installed by ococplugin; install via ococ first, then \
              global discovery picks it up" }

let discover_in ~origin directory =
  let children =
    List.concat_map
      (fun sub ->
        let dir = Filename.concat directory sub in
        match Sys.readdir dir with
        | exception Sys_error _ -> []
        | names ->
            Array.to_list names
            |> List.map (fun name -> Filename.concat dir name))
      [ "plugin"; "plugins" ]
    |> List.sort String.compare in
  List.filter_map
    (fun target ->
      let keep =
        match Unix.lstat target with
        | exception Unix.Unix_error _ -> false
        | { Unix.st_kind = Unix.S_DIR; _ } -> true
        | { Unix.st_kind = Unix.S_REG; _ } ->
            has_js_ext target || ends_with target ".ml" || is_exe target
        | { Unix.st_kind = Unix.S_LNK; _ } ->
            is_dir target || has_js_ext target
            || ends_with target ".ml" || is_exe target
        | _ -> false in
      if keep then
        Some (classify_target ~origin ~options:[] (absolutize target))
      else None)
    children

(* opencode.json(c) plugin entries from a config directory and, for
   the project, the project root next to .opencode. *)
let config_entries_of_file path =
  if not (file_exists path) then ([], [])
  else
    match parse_json_opt (strip_jsonc (read_file path)) with
    | None -> ([], [ path ^ ": unparseable config, plugin entries skipped" ])
    | Some cfg ->
        let dir = Filename.dirname path in
        let entries = as_arr (field cfg "plugin") in
        let ops, diags =
          List.fold_left
            (fun (ops, diags) entry ->
              let parsed =
                match entry with
                | Str s -> Some (s, [])
                | Obj _ ->
                    (match str_field entry "package" with
                     | Some pkg ->
                         let options =
                           match field entry "options" with
                           | Some (Obj o) -> o
                           | _ -> [] in
                         Some (pkg, options)
                     | None -> None)
                | _ -> None in
              match parsed with
              | None ->
                  (ops, (path ^ ": plugin entry must be a string or \
                          {package,options}, skipped") :: diags)
              | Some (target, options) ->
                  if target = "-" then
                    (ops, (path ^ ": plugin remove operation requires a \
                            target, skipped") :: diags)
                  else if starts_with target "-" then
                    (`Remove (String.sub target 1 (String.length target - 1))
                     :: ops, diags)
                  else
                    let resolved =
                      if starts_with target "file://" then
                        String.sub target 7 (String.length target - 7)
                      else if starts_with target "./"
                              || starts_with target "../" then
                        Filename.concat dir target
                      else target in
                    let resolved =
                      if starts_with resolved "/" then normalize_path resolved
                      else resolved in
                    (`Add (resolved, options) :: ops, diags))
            ([], []) entries in
        (List.rev ops, List.rev diags)

let discover () =
  let global_dir = global_config_dir () in
  let proj_dir = project_dir () in
  let discovered =
    discover_in ~origin:"global" global_dir
    @ discover_in ~origin:"project" proj_dir in
  let config_files =
    [ Filename.concat global_dir "opencode.json";
      Filename.concat global_dir "opencode.jsonc";
      Filename.concat proj_dir "opencode.json";
      Filename.concat proj_dir "opencode.jsonc";
      Filename.concat (Filename.dirname proj_dir) "opencode.json";
      Filename.concat (Filename.dirname proj_dir) "opencode.jsonc" ] in
  let ops, diags =
    List.fold_left
      (fun (ops, diags) path ->
        let o, d = config_entries_of_file path in
        (ops @ o, diags @ d))
      ([], []) config_files in
  (* discovered first, configured last: "-target" removes an earlier
     add with the same target; a later add re-adds it (ococ source.ts
     layering). Configured options win over discovered. *)
  let items =
    List.fold_left
      (fun items op ->
        match op with
        | `Remove target ->
            let target =
              if starts_with target "/" then normalize_path target
              else target in
            List.filter (fun (d : discovered) -> d.target <> target) items
        | `Add (target, options) ->
            if target = "*" || ends_with target ".*"
               || starts_with target "opencode." then items
            else
              let item =
                classify_target ~origin:"config" ~options target in
              let item =
                if is_dir target || file_exists target then item
                else if starts_with target "/" || starts_with target "." then
                  { item with problem =
                      Some "configured plugin path does not exist" }
                else item in
              (match List.find_opt
                       (fun (d : discovered) -> d.target = target) items with
               | Some _ ->
                   List.map
                     (fun (d : discovered) ->
                       if d.target = target
                       then { item with origin = d.origin } else d)
                     items
               | None -> items @ [ item ]))
      discovered ops in
  (items, diags)

let plugin_name (d : discovered) =
  let base = Filename.basename d.target in
  if base = "" then d.target else base

let find_discovered items name =
  List.find_opt
    (fun d -> plugin_name d = name || d.target = name
              || d.target = absolutize name)
    items

(* ---- trust: hash pin, never execute untrusted ---- *)
let trust_path () = Filename.concat (state_dir ()) "trust.json"

let load_trust () =
  let p = trust_path () in
  if not (file_exists p) then []
  else
    match parse_json_opt (read_file p) with
    | Some (Obj fields) ->
        List.filter_map
          (fun (k, v) -> match v with Str h -> Some (k, h) | _ -> None)
          fields
    | _ -> []

let save_trust entries =
  mkdir_p (state_dir ());
  write_file (trust_path ())
    (json_to_string (Obj (List.map (fun (k, h) -> (k, Str h)) entries))
     ^ "\n")

let entry_hash (d : discovered) =
  match d.server_entry with
  | None -> None
  | Some exe ->
      (try Some (Digest.to_hex (Digest.file exe)) with _ -> None)

type trust_state = Trusted | Untrusted | Hash_mismatch | No_server

let trust_state trust d =
  match d.server_entry, entry_hash d with
  | None, _ -> No_server
  | Some _, None -> Untrusted
  | Some _, Some hash ->
      (match List.assoc_opt d.target trust with
       | Some pinned when pinned = hash -> Trusted
       | Some _ -> Hash_mismatch
       | None -> Untrusted)

let trust_state_name = function
  | Trusted -> "trusted"
  | Untrusted -> "untrusted (not executed; run: ococplugin trust <name>)"
  | Hash_mismatch ->
      "hash-mismatch (binary changed since trust; not executed; \
       re-run: ococplugin trust <name>)"
  | No_server -> "no-server-entry"

(* ---- plugin process: NDJSON, reverse RPC subset ---- *)
type plugin_proc = {
  disc : discovered;
  pid : int;
  to_plugin : Unix.file_descr;
  from_plugin : Unix.file_descr;
  mutable next_id : int;
  mutable buffer : string;
  mutable caps : json option;
  mutable plugin_id : string;
}

let storage_path plugin_id =
  let safe =
    String.map
      (fun c ->
        match c with
        | 'a' .. 'z' | 'A' .. 'Z' | '0' .. '9' | '.' | '-' | '_' -> c
        | _ -> '_')
      plugin_id in
  Filename.concat (Filename.concat (state_dir ()) "storage") (safe ^ ".json")

let storage_load plugin_id =
  let p = storage_path plugin_id in
  if file_exists p then
    (match parse_json_opt (read_file p) with
     | Some (Obj _ as j) -> j
     | _ -> Obj [])
  else Obj []

let storage_save plugin_id j =
  let p = storage_path plugin_id in
  mkdir_p (Filename.dirname p);
  write_file p (json_to_string j ^ "\n")

(* session.list synthesized from the occx rollout index. *)
let session_list () =
  let sessions_dir = Filename.concat (codex_home ()) "sessions" in
  let rec walk depth dir acc =
    if depth <= 0 then acc
    else
      match Sys.readdir dir with
      | exception Sys_error _ -> acc
      | names ->
          Array.fold_left
            (fun acc name ->
              let p = Filename.concat dir name in
              if is_dir p then walk (depth - 1) p acc
              else if ends_with name ".jsonl" then
                Obj [ ("id", Str (Filename.remove_extension name));
                      ("path", Str p) ] :: acc
              else acc)
            acc names in
  Arr (walk 4 sessions_dir [])

let reverse_reply proc reverse_id result =
  let line =
    json_to_string
      (Obj [ ("reverse_id", reverse_id); ("result", result) ]) ^ "\n" in
  ignore (Unix.write proc.to_plugin (Bytes.of_string line) 0
            (String.length line))

let reverse_error proc reverse_id message =
  let line =
    json_to_string
      (Obj [ ("reverse_id", reverse_id); ("error", Str message) ]) ^ "\n" in
  ignore (Unix.write proc.to_plugin (Bytes.of_string line) 0
            (String.length line))

let handle_reverse proc msg =
  let reverse_id =
    match field msg "reverse_id" with Some v -> v | None -> Null in
  let method_name = Option.value (str_field msg "method") ~default:"" in
  let params =
    match field msg "params" with Some p -> p | None -> Obj [] in
  match method_name with
  | "storage.get" ->
      let key = Option.value (str_field params "key") ~default:"" in
      let store = storage_load proc.plugin_id in
      reverse_reply proc reverse_id
        (match field store key with Some v -> v | None -> Null)
  | "storage.set" ->
      let key = Option.value (str_field params "key") ~default:"" in
      let value =
        match field params "value" with Some v -> v | None -> Null in
      let store = storage_load proc.plugin_id in
      let fields =
        match store with
        | Obj fs -> (key, value) :: List.filter (fun (k, _) -> k <> key) fs
        | _ -> [ (key, value) ] in
      storage_save proc.plugin_id (Obj fields);
      reverse_reply proc reverse_id Null
  | "session.list" -> reverse_reply proc reverse_id (session_list ())
  | _ ->
      reverse_error proc reverse_id
        ("rpc.unavailable: " ^ method_name
         ^ " has no occx equivalent (ococplugin bridge subset: \
            storage.get/set, session.list)")

let spawn_plugin (d : discovered) =
  match d.server_entry with
  | None -> Error (Option.value d.problem ~default:"no server entry")
  | Some exe ->
      let log_dir = Filename.concat (state_dir ()) "logs" in
      mkdir_p log_dir;
      let log_fd =
        Unix.openfile
          (Filename.concat log_dir (plugin_name d ^ ".log"))
          [ Unix.O_WRONLY; Unix.O_CREAT; Unix.O_APPEND ] 0o644 in
      let in_r, in_w = Unix.pipe () in
      let out_r, out_w = Unix.pipe () in
      Unix.set_close_on_exec in_w;
      Unix.set_close_on_exec out_r;
      let pid =
        Unix.create_process exe [| exe |] in_r out_w log_fd in
      Unix.close in_r; Unix.close out_w; Unix.close log_fd;
      Ok { disc = d; pid; to_plugin = in_w; from_plugin = out_r;
           next_id = 1; buffer = ""; caps = None;
           plugin_id = plugin_name d }

let close_plugin proc =
  (try Unix.close proc.to_plugin with _ -> ());
  (try Unix.close proc.from_plugin with _ -> ());
  (try ignore (Unix.waitpid [ Unix.WNOHANG ] proc.pid) with _ -> ())

let read_line_timeout proc timeout_sec =
  let deadline = Unix.gettimeofday () +. timeout_sec in
  let rec go () =
    match String.index_opt proc.buffer '\n' with
    | Some nl ->
        let line = String.sub proc.buffer 0 nl in
        proc.buffer <-
          String.sub proc.buffer (nl + 1)
            (String.length proc.buffer - nl - 1);
        Some line
    | None ->
        let remaining = deadline -. Unix.gettimeofday () in
        if remaining <= 0. then None
        else
          (match Unix.select [ proc.from_plugin ] [] [] remaining with
           | [], _, _ -> None
           | _ ->
               let chunk = Bytes.create 8192 in
               let k = Unix.read proc.from_plugin chunk 0 8192 in
               if k = 0 then None
               else begin
                 proc.buffer <-
                   proc.buffer ^ Bytes.sub_string chunk 0 k;
                 go ()
               end)
  in go ()

(* One request; reverse requests are served while awaiting the reply,
   unsolicited rpc events are noted on stderr, never mixed into
   stdout (MCP protocol stream stays clean). *)
let plugin_request ?(timeout = 30.) proc method_name params =
  let id = proc.next_id in
  proc.next_id <- id + 1;
  let line =
    json_to_string
      (Obj [ ("id", Num (string_of_int id));
             ("method", Str method_name); ("params", params) ]) ^ "\n" in
  (try
     ignore (Unix.write proc.to_plugin (Bytes.of_string line) 0
               (String.length line))
   with Unix.Unix_error (e, _, _) ->
     raise (Failure ("plugin write failed: " ^ Unix.error_message e)));
  let deadline = Unix.gettimeofday () +. timeout in
  let rec await () =
    let remaining = deadline -. Unix.gettimeofday () in
    if remaining <= 0. then
      Error (Printf.sprintf "plugin %s timed out on %s"
               (plugin_name proc.disc) method_name)
    else
      match read_line_timeout proc remaining with
      | None ->
          Error (Printf.sprintf
                   "plugin %s closed or timed out on %s (see %s)"
                   (plugin_name proc.disc) method_name
                   (Filename.concat
                      (Filename.concat (state_dir ()) "logs")
                      (plugin_name proc.disc ^ ".log")))
      | Some raw ->
          (match parse_json_opt raw with
           | None -> await ()
           | Some msg ->
               if field msg "reverse_id" <> None
                  && field msg "method" <> None then begin
                 handle_reverse proc msg; await ()
               end else if field msg "event" <> None then begin
                 notice (Printf.sprintf "plugin %s event: %s"
                           (plugin_name proc.disc) raw);
                 await ()
               end else
                 (match field msg "id" with
                  | Some (Num n) when int_of_string_opt n = Some id ->
                      (match field msg "error" with
                       | Some (Str e) -> Error e
                       | Some other -> Error (json_to_string other)
                       | None ->
                           Ok (match field msg "result" with
                               | Some r -> r | None -> Null))
                  | _ -> await ()))
  in await ()

let load_plugin proc =
  let params =
    Obj [ ("path", Str proc.disc.target);
          ("options", Obj proc.disc.options);
          ("location", Str (Sys.getcwd ()));
          ("state", Obj []) ] in
  match plugin_request ~timeout:15. proc "load" params with
  | Error e -> Error e
  | Ok caps ->
      proc.caps <- Some caps;
      (match str_field caps "id" with
       | Some id -> proc.plugin_id <- id
       | None -> ());
      Ok caps

(* Load every trusted plugin; untrusted/mismatched are skipped with a
   visible notice (constraint hooks of a skipped plugin therefore do
   not run — that is exactly why the notice and doctor exist; trust
   the plugin to enable its hooks). *)
let load_trusted items =
  let trust = load_trust () in
  List.filter_map
    (fun d ->
      match trust_state trust d with
      | Trusted ->
          (match spawn_plugin d with
           | Error e ->
               notice (Printf.sprintf "plugin %s failed to start: %s"
                         (plugin_name d) e);
               None
           | Ok proc ->
               (match load_plugin proc with
                | Ok _ -> Some proc
                | Error e ->
                    notice (Printf.sprintf "plugin %s load failed: %s"
                              (plugin_name d) e);
                    close_plugin proc; None))
      | Untrusted | Hash_mismatch ->
          notice (Printf.sprintf
                    "plugin %s skipped: %s — its tools/hooks/commands \
                     are NOT active"
                    (plugin_name d)
                    (trust_state_name (trust_state trust d)));
          None
      | No_server -> None)
    items

type hook_reg = { domain : string; name : string;
                  provider_id : string option }

let caps_hooks caps =
  List.filter_map
    (fun h ->
      match str_field h "domain", str_field h "name" with
      | Some domain, Some name ->
          Some { domain; name; provider_id = str_field h "providerID" }
      | _ -> None)
    (as_arr (field caps "hooks"))

let caps_tools caps = as_arr (field caps "tools")
let caps_commands caps = as_arr (field caps "commands")

let sanitize_name s =
  String.map
    (fun c ->
      match c with
      | 'a' .. 'z' | 'A' .. 'Z' | '0' .. '9' | '_' | '-' -> c
      | _ -> '_')
    s

let mcp_tool_name proc tool_name =
  sanitize_name (plugin_name proc.disc) ^ "__" ^ sanitize_name tool_name

(* ---- hook dispatch ---- *)
(* Dispatch one ococ hook point over loaded plugins in discovery
   order, threading the mutated event. Returns (event, notices).
   Constraint hook error -> Error (fail closed). Observation hook
   error -> visible notice, event unchanged. Unsupported point ->
   Error naming the reason (explicit, never silent). *)
let dispatch_hook procs ~domain ~name ~event =
  match hook_class_of domain name with
  | None ->
      Error (Printf.sprintf "unknown ococ hook point %s.%s" domain name)
  | Some (Unsupported reason) ->
      Error (Printf.sprintf "hook %s.%s unsupported in occx: %s"
               domain name reason)
  | Some (Mapped { constraint_; _ }) ->
      let rec go event notices = function
        | [] -> Ok (event, List.rev notices)
        | proc :: rest ->
            let caps = Option.value proc.caps ~default:(Obj []) in
            let event_provider = str_field event "providerID" in
            let registered =
              List.exists
                (fun h -> h.domain = domain && h.name = name
                          && (h.provider_id = None
                              || h.provider_id = event_provider))
                (caps_hooks caps) in
            if not registered then go event notices rest
            else
              let params =
                Obj [ ("domain", Str domain); ("name", Str name);
                      ("event", event) ] in
              (match plugin_request ~timeout:10. proc "hook" params with
               | Ok mutated -> go mutated notices rest
               | Error e ->
                   if constraint_ then
                     Error (Printf.sprintf
                              "constraint hook %s.%s of plugin %s \
                               rejected: %s"
                              domain name (plugin_name proc.disc) e)
                   else
                     go event
                       (Printf.sprintf
                          "observation hook %s.%s of plugin %s failed \
                           (visible, operation continues): %s"
                          domain name (plugin_name proc.disc) e
                        :: notices)
                       rest)
      in go event [] procs

(* Codex event -> ococ hook points to run, in order. shell
   create.before only fires for shell-shaped tool calls. *)
let hook_points_for_codex_event event payload =
  let tool_name =
    Option.value (str_field payload "tool_name") ~default:"" in
  let is_shell =
    tool_name = "Bash" || tool_name = "exec_command"
    || tool_name = "shell" in
  match event with
  | "PreToolUse" ->
      ("tool", "execute.before")
      :: (if is_shell then [ ("shell", "create.before") ] else [])
  | "PostToolUse" -> [ ("tool", "execute.after") ]
  | "PermissionRequest" -> [ ("permission", "evaluate") ]
  | "UserPromptSubmit" -> [ ("session", "prompt") ]
  | "PreModelRequest" -> [ ("session", "context") ]
  | "SessionStart" -> [ ("session", "fork") ]
  | "PreCompact" -> [ ("session", "compaction") ]
  | "Stop" -> [ ("session", "experimental.idle") ]
  | _ -> []

let is_constraint_event = function
  | "PreToolUse" | "PermissionRequest" | "UserPromptSubmit" -> true
  | _ -> false

(* `ococplugin hook <CodexEvent|domain.name>`: reads the codex hook
   payload JSON on stdin (or argv), dispatches, prints the codex
   hook decision JSON on stdout. Exit 2 = blocked (constraint),
   exit 0 = continue. Notices go to stderr (visible, not silent). *)
let cmd_hook arg payload_arg =
  let payload =
    match payload_arg with
    | Some text ->
        (match parse_json_opt text with
         | Some j -> j
         | None -> fail "hook payload is not valid JSON")
    | None ->
        let text =
          let b = Buffer.create 4096 in
          (try while true do Buffer.add_string b (input_line stdin ^ "\n")
               done with End_of_file -> ());
          Buffer.contents b in
        if String.trim text = "" then Obj []
        else (match parse_json_opt text with
              | Some j -> j
              | None -> fail "hook payload on stdin is not valid JSON") in
  let items, _diags = discover () in
  let procs = load_trusted items in
  let finish code = List.iter close_plugin procs; exit code in
  if contains_sub arg "." && not (List.mem arg codex_events_mapped) then begin
    (* direct ococ hook point, e.g. tool.execute.before *)
    let dot = String.index arg '.' in
    let domain = String.sub arg 0 dot in
    let name = String.sub arg (dot + 1) (String.length arg - dot - 1) in
    match dispatch_hook procs ~domain ~name ~event:payload with
    | Ok (event, notices) ->
        List.iter notice notices;
        print_endline (json_to_string event);
        finish 0
    | Error e -> notice e; finish 2
  end else begin
    let event_name = arg in
    let points = hook_points_for_codex_event event_name payload in
    if points = [] then begin
      notice (Printf.sprintf
                "codex hook event %s has no ococplugin mapping \
                 (mapped: %s); nothing dispatched"
                event_name (String.concat " " codex_events_mapped));
      finish 0
    end;
    (* ococ event shape: original codex fields plus normalized
       tool/input/sessionID so plugins written for ococ see the
       fields they expect. *)
    let tool_name =
      Option.value (str_field payload "tool_name") ~default:"" in
    let tool_input =
      match field payload "tool_input" with
      | Some v -> v
      | None -> (match field payload "input" with
                 | Some v -> v | None -> Obj []) in
    let base_fields =
      match payload with Obj fs -> fs | _ -> [] in
    let event =
      Obj (base_fields
           @ [ ("tool", Obj [ ("name", Str tool_name) ]);
               ("input", tool_input); ("args", tool_input);
               ("sessionID",
                Str (Option.value (str_field payload "session_id")
                       ~default:""));
               ("cwd", Str (Option.value (str_field payload "cwd")
                              ~default:(Sys.getcwd ()))) ]) in
    let rec go event = function
      | [] -> Ok event
      | (domain, name) :: rest ->
          (match dispatch_hook procs ~domain ~name ~event with
           | Ok (mutated, notices) ->
               List.iter notice notices; go mutated rest
           | Error e -> Error e)
    in
    match go event points with
    | Ok mutated ->
        (* Surface a mutated tool input back to codex as updatedInput
           when a constraint hook rewrote it. *)
        let updated =
          match field mutated "input", field mutated "args" with
          | Some v, _ when v <> tool_input -> Some v
          | _, Some v when v <> tool_input -> Some v
          | _ -> None in
        (match updated with
         | Some v ->
             print_endline
               (json_to_string
                  (Obj [ ("hookSpecificOutput",
                          Obj [ ("hookEventName", Str event_name);
                                ("permissionDecision", Str "allow");
                                ("updatedInput", v) ]) ]))
         | None -> ());
        finish 0
    | Error e ->
        notice e;
        if is_constraint_event event_name then begin
          print_endline
            (json_to_string
               (Obj [ ("decision", Str "block"); ("reason", Str e) ]));
          finish 2
        end else finish 0
  end

(* ---- doctor / list / trust ---- *)
let capability_report proc =
  let caps = Option.value proc.caps ~default:(Obj []) in
  let hooks = caps_hooks caps in
  let mapped, unsupported =
    List.partition
      (fun h ->
        match hook_class_of h.domain h.name with
        | Some (Mapped _) -> true
        | _ -> false)
      hooks in
  let transforms =
    match field caps "transforms" with
    | Some (Obj fs) -> List.map fst fs
    | _ -> [] in
  let providers key = List.length (as_arr (field caps key)) in
  (mapped, unsupported, transforms,
   providers "artifactProviders", providers "vcsProviders",
   providers "worktreeProviders")

let cmd_doctor json_out =
  let items, diags = discover () in
  let trust = load_trust () in
  List.iter notice diags;
  let procs = load_trusted items in
  let proc_of d =
    List.find_opt (fun p -> p.disc.target = d.target) procs in
  if json_out then begin
    let report =
      Obj
        [ ("plugins",
           Arr
             (List.map
                (fun d ->
                  let state = trust_state trust d in
                  let caps_fields =
                    match proc_of d with
                    | None -> []
                    | Some proc ->
                        let caps =
                          Option.value proc.caps ~default:(Obj []) in
                        let mapped, unsupported, transforms, art, vcs, wt =
                          capability_report proc in
                        [ ("id", Str proc.plugin_id);
                          ("tools",
                           Arr (List.map
                                  (fun t ->
                                    Str (mcp_tool_name proc
                                           (Option.value
                                              (str_field t "name")
                                              ~default:"")))
                                  (caps_tools caps)));
                          ("commands",
                           Arr (List.map
                                  (fun c ->
                                    Str (Option.value
                                           (str_field c "name")
                                           ~default:""))
                                  (caps_commands caps)));
                          ("hooks_mapped",
                           Arr (List.map
                                  (fun h -> Str (h.domain ^ "." ^ h.name))
                                  mapped));
                          ("hooks_unsupported",
                           Arr (List.map
                                  (fun h -> Str (h.domain ^ "." ^ h.name))
                                  unsupported));
                          ("transforms_unsupported",
                           Arr (List.map (fun s -> Str s) transforms));
                          ("artifact_providers_unsupported",
                           Num (string_of_int art));
                          ("vcs_providers_unsupported",
                           Num (string_of_int vcs));
                          ("worktree_providers_unsupported",
                           Num (string_of_int wt)) ] in
                  Obj
                    ([ ("name", Str (plugin_name d));
                       ("target", Str d.target);
                       ("origin", Str d.origin);
                       ("trust", Str (trust_state_name state));
                       ("server",
                        match d.server_entry with
                        | Some e -> Str e | None -> Null);
                       ("tui_unsupported",
                        Bool (d.tui_entry <> None
                              || d.frontend_entry <> None));
                       ("problem",
                        match d.problem with
                        | Some p -> Str p | None -> Null) ]
                     @ caps_fields))
                items));
          ("diagnostics", Arr (List.map (fun s -> Str s) diags));
          ("hook_points",
           Arr
             (List.map
                (fun (domain, name, cls) ->
                  Obj
                    [ ("hook", Str (domain ^ "." ^ name));
                      ("support",
                       Str (match cls with
                            | Mapped { codex_event; constraint_ } ->
                                Printf.sprintf "mapped -> %s%s"
                                  codex_event
                                  (if constraint_ then " (constraint, fail-closed)"
                                   else " (observation)")
                            | Unsupported reason ->
                                "unsupported: " ^ reason)) ])
                hook_points)) ] in
    print_endline (json_to_string report)
  end else begin
    Printf.printf "ococplugin doctor: %d ococ plugin(s) discovered\n"
      (List.length items);
    Printf.printf "global config dir: %s\nproject .opencode: %s\n"
      (global_config_dir ()) (project_dir ());
    List.iter
      (fun d ->
        let state = trust_state trust d in
        Printf.printf "\n%s [%s] %s\n  target: %s\n  trust: %s\n"
          (plugin_name d) d.origin
          (match d.server_entry with
           | Some _ -> "server" | None -> "no-server")
          d.target (trust_state_name state);
        (match d.problem with
         | Some p -> Printf.printf "  problem: %s\n" p
         | None -> ());
        if d.tui_entry <> None || d.frontend_entry <> None then
          print_endline
            "  tui/frontend: UNSUPPORTED in occx (sidebar/dialog/panel \
             surfaces do not exist; not faked)";
        match proc_of d with
        | None ->
            if state <> No_server then
              print_endline
                "  capabilities: unknown until trusted + loaded"
        | Some proc ->
            let caps = Option.value proc.caps ~default:(Obj []) in
            let mapped, unsupported, transforms, art, vcs, wt =
              capability_report proc in
            Printf.printf "  id: %s\n" proc.plugin_id;
            Printf.printf "  tools (MCP): %s\n"
              (match caps_tools caps with
               | [] -> "(none)"
               | tools ->
                   String.concat ", "
                     (List.map
                        (fun t -> mcp_tool_name proc
                            (Option.value (str_field t "name")
                               ~default:""))
                        tools));
            Printf.printf "  commands (via ococplugin_command): %s\n"
              (match caps_commands caps with
               | [] -> "(none)"
               | cmds ->
                   String.concat ", "
                     (List.map
                        (fun c -> Option.value (str_field c "name")
                            ~default:"")
                        cmds));
            Printf.printf "  hooks mapped: %s\n"
              (match mapped with
               | [] -> "(none)"
               | hs -> String.concat ", "
                         (List.map (fun h -> h.domain ^ "." ^ h.name) hs));
            Printf.printf "  hooks UNSUPPORTED: %s\n"
              (match unsupported with
               | [] -> "(none)"
               | hs -> String.concat ", "
                         (List.map (fun h -> h.domain ^ "." ^ h.name) hs));
            if transforms <> [] then
              Printf.printf
                "  transforms UNSUPPORTED (domains: %s)\n"
                (String.concat ", " transforms);
            if art + vcs + wt > 0 then
              Printf.printf
                "  artifact/vcs/worktree providers UNSUPPORTED: \
                 %d/%d/%d\n" art vcs wt)
      items;
    print_endline "\nhook surface (all ococ points classified):";
    List.iter
      (fun (domain, name, cls) ->
        Printf.printf "  %s.%s: %s\n" domain name
          (match cls with
           | Mapped { codex_event; constraint_ } ->
               Printf.sprintf "mapped -> %s%s" codex_event
                 (if constraint_ then " (constraint, fail-closed)"
                  else " (observation, failures visible)")
           | Unsupported reason -> "UNSUPPORTED: " ^ reason))
      hook_points;
    print_endline
      "\ncore trigger: PreToolUse/PostToolUse fire from occx tool \
       dispatch when hooks.json entries are installed \
       (ococplugin install-hooks); other mapped events dispatch \
       through the same hook command when the core event fires. \
       Plugin processes have no OS sandbox (MCP caliber); approval \
       stays on the occx side."
  end;
  List.iter close_plugin procs

let cmd_trust name pin =
  let items, _ = discover () in
  match find_discovered items name with
  | None -> fail ("plugin not discovered: " ^ name
                  ^ " (run: ococplugin doctor)")
  | Some d ->
      if pin then
        (match entry_hash d with
         | None ->
             fail ("cannot trust " ^ name ^ ": "
                   ^ Option.value d.problem
                       ~default:"no server entry to hash")
         | Some hash ->
             let trust =
               (d.target, hash)
               :: List.filter (fun (k, _) -> k <> d.target) (load_trust ()) in
             save_trust trust;
             Printf.printf
               "trusted %s (%s) hash=%s\nloading executes this binary; \
                a changed byte revokes trust until re-pinned\n"
               (plugin_name d) d.target hash)
      else begin
        save_trust
          (List.filter (fun (k, _) -> k <> d.target) (load_trust ()));
        Printf.printf "untrusted %s (%s); it will not be executed\n"
          (plugin_name d) d.target
      end

(* ---- tool/command invocation with approval + hook wrap ---- *)
let find_proc procs name =
  List.find_opt
    (fun p -> plugin_name p.disc = name || p.plugin_id = name
              || p.disc.target = name)
    procs

(* Plugin tool call wrapped by tool execute.before/after hooks of
   every trusted plugin (constraint before may reject; observation
   after failures are notices). Approval itself is the caller's:
   occx MCP approval in MCP mode, --approve in CLI mode. *)
let call_plugin_tool procs proc tool_name input =
  let event =
    Obj [ ("tool", Obj [ ("name", Str tool_name) ]);
          ("input", input); ("args", input);
          ("plugin", Str proc.plugin_id) ] in
  match dispatch_hook procs ~domain:"tool" ~name:"execute.before" ~event with
  | Error e -> Error e
  | Ok (mutated, notices) ->
      List.iter notice notices;
      let input =
        match field mutated "input" with
        | Some v -> v
        | None -> (match field mutated "args" with
                   | Some v -> v | None -> input) in
      let params =
        Obj [ ("name", Str tool_name); ("input", input);
              ("context", Obj [ ("cwd", Str (Sys.getcwd ())) ]) ] in
      (match plugin_request proc "tool" params with
       | Error e -> Error e
       | Ok result ->
           let after_event =
             Obj [ ("tool", Obj [ ("name", Str tool_name) ]);
                   ("input", input); ("output", result);
                   ("plugin", Str proc.plugin_id) ] in
           (match dispatch_hook procs ~domain:"tool"
                    ~name:"execute.after" ~event:after_event with
            | Ok (_, notices) -> List.iter notice notices
            | Error e -> notice e);
           Ok result)

let cmd_call approve plugin tool input_text =
  if not approve then
    fail "approval required: plugin tools run unsandboxed (MCP \
          caliber); re-run with --approve to execute. Nothing ran.";
  let input =
    match parse_json_opt input_text with
    | Some j -> j
    | None -> fail "tool input is not valid JSON" in
  let items, _ = discover () in
  let procs = load_trusted items in
  let finish code = List.iter close_plugin procs; exit code in
  match find_proc procs plugin with
  | None ->
      notice ("plugin not loaded (untrusted or undiscovered): " ^ plugin);
      finish 1
  | Some proc ->
      (match call_plugin_tool procs proc tool input with
       | Ok result -> print_endline (json_to_string result); finish 0
       | Error e -> notice e; finish 1)

let cmd_command approve plugin command input_text =
  if not approve then
    fail "approval required: plugin commands run unsandboxed (MCP \
          caliber); re-run with --approve to execute. Nothing ran.";
  let input =
    match parse_json_opt input_text with
    | Some j -> j
    | None -> fail "command input is not valid JSON" in
  let items, _ = discover () in
  let procs = load_trusted items in
  let finish code = List.iter close_plugin procs; exit code in
  match find_proc procs plugin with
  | None ->
      notice ("plugin not loaded (untrusted or undiscovered): " ^ plugin);
      finish 1
  | Some proc ->
      let params =
        Obj [ ("name", Str command); ("invocation", input) ] in
      (match plugin_request proc "command_execute" params with
       | Ok result -> print_endline (json_to_string result); finish 0
       | Error e -> notice e; finish 1)

(* ---- install-hooks: codex hooks.json entries ---- *)
let hooks_json_path () = Filename.concat (codex_home ()) "hooks.json"

let self_command () =
  match Sys.getenv_opt "OCOCPLUGIN_BIN" with
  | Some p when p <> "" -> p
  | _ -> Sys.executable_name

let is_our_hook_command cmd =
  contains_sub cmd "ococplugin" && contains_sub cmd " hook "

let load_hooks_file () =
  let p = hooks_json_path () in
  if not (file_exists p) then Obj [ ("hooks", Obj []) ]
  else
    match parse_json_opt (read_file p) with
    | Some (Obj _ as j) -> j
    | _ -> fail (p ^ " exists but is not a JSON object; not overwriting")

let hooks_obj j =
  match field j "hooks" with Some (Obj fs) -> fs | _ -> []

let cmd_install_hooks install =
  mkdir_p (codex_home ());
  let path = hooks_json_path () in
  let current = load_hooks_file () in
  let existing = hooks_obj current in
  let strip_ours groups =
    List.filter_map
      (fun group ->
        let handlers =
          List.filter
            (fun h ->
              match str_field h "command" with
              | Some cmd -> not (is_our_hook_command cmd)
              | None -> true)
            (as_arr (field group "hooks")) in
        if handlers = [] then None
        else
          Some (Obj [ ("matcher",
                       match field group "matcher" with
                       | Some m -> m | None -> Str "*");
                      ("hooks", Arr handlers) ]))
      groups in
  let updated =
    List.map
      (fun (event, groups) -> (event, strip_ours (as_arr (Some groups))))
      existing in
  let updated =
    if not install then updated
    else
      List.fold_left
        (fun acc event ->
          let ours =
            Obj [ ("matcher", Str "*");
                  ("hooks",
                   Arr [ Obj [ ("type", Str "command");
                               ("command",
                                Str (self_command () ^ " hook " ^ event));
                               ("timeout", Num "30") ] ]) ] in
          match List.assoc_opt event acc with
          | Some groups ->
              (event, groups @ [ ours ])
              :: List.filter (fun (e, _) -> e <> event) acc
          | None -> acc @ [ (event, [ ours ]) ])
        updated codex_events_mapped in
  let out =
    Obj [ ("hooks",
           Obj (List.map (fun (e, gs) -> (e, Arr gs)) updated)) ] in
  write_file path (json_to_string out ^ "\n");
  Printf.printf "%s hooks.json entries for %s in %s\n"
    (if install then "installed" else "removed")
    (String.concat " " codex_events_mapped) path;
  if install then
    print_endline
      "PreToolUse/PostToolUse trigger from occx core tool dispatch; \
       constraint hooks fail closed, observation failures are visible"

(* ---- MCP server (stdio) ---- *)
let mcp_tools_list procs =
  let plugin_tools =
    List.concat_map
      (fun proc ->
        let caps = Option.value proc.caps ~default:(Obj []) in
        List.map
          (fun t ->
            let name =
              Option.value (str_field t "name") ~default:"" in
            Obj
              [ ("name", Str (mcp_tool_name proc name));
                ("description",
                 Str (Printf.sprintf "[ococ plugin %s] %s"
                        proc.plugin_id
                        (Option.value (str_field t "description")
                           ~default:"")));
                ("inputSchema",
                 match field t "input" with
                 | Some schema -> schema
                 | None -> Obj [ ("type", Str "object") ]);
                ("annotations",
                 Obj [ ("destructiveHint", Bool true);
                       ("openWorldHint", Bool true) ]) ])
          (caps_tools caps))
      procs in
  let builtin =
    [ Obj [ ("name", Str "ococplugin_doctor");
            ("description",
             Str "List discovered ococ plugins, trust state and \
                  supported/unsupported surfaces (tools, commands, \
                  hooks, tui, transforms). Untrusted plugins are \
                  never executed.");
            ("inputSchema", Obj [ ("type", Str "object") ]) ];
      Obj [ ("name", Str "ococplugin_command");
            ("description",
             Str "Run a trusted ococ plugin server command by \
                  {plugin, command, input}. Runs unsandboxed \
                  (MCP caliber); approval is the caller's.");
            ("inputSchema",
             Obj [ ("type", Str "object");
                   ("properties",
                    Obj [ ("plugin", Obj [ ("type", Str "string") ]);
                          ("command", Obj [ ("type", Str "string") ]);
                          ("input", Obj [ ("type", Str "object") ]) ]);
                   ("required", Arr [ Str "plugin"; Str "command" ]) ]);
            ("annotations",
             Obj [ ("destructiveHint", Bool true);
                   ("openWorldHint", Bool true) ]) ];
      Obj [ ("name", Str "ococplugin_hooks");
            ("description",
             Str "List every ococ hook point with its occx mapping \
                  or explicit unsupported reason, plus hooks \
                  registered by loaded trusted plugins.");
            ("inputSchema", Obj [ ("type", Str "object") ]) ] ] in
  builtin @ plugin_tools

let mcp_text_result text is_error =
  Obj [ ("content",
         Arr [ Obj [ ("type", Str "text"); ("text", Str text) ] ]);
        ("isError", Bool is_error) ]

let cmd_mcp () =
  let items, diags = discover () in
  List.iter notice diags;
  let procs = load_trusted items in
  let send j = print_endline (json_to_string j); flush stdout in
  let reply id result =
    send (Obj [ ("jsonrpc", Str "2.0"); ("id", id); ("result", result) ]) in
  let reply_error id code message =
    send (Obj [ ("jsonrpc", Str "2.0"); ("id", id);
                ("error", Obj [ ("code", Num (string_of_int code));
                                ("message", Str message) ]) ]) in
  let rec loop () =
    match input_line stdin with
    | exception End_of_file -> ()
    | line ->
        (match parse_json_opt line with
         | None -> ()
         | Some msg ->
             let id =
               match field msg "id" with Some v -> v | None -> Null in
             let params =
               match field msg "params" with
               | Some p -> p | None -> Obj [] in
             (match str_field msg "method" with
              | Some "initialize" ->
                  reply id
                    (Obj [ ("protocolVersion",
                            Str (Option.value
                                   (str_field params "protocolVersion")
                                   ~default:"2024-11-05"));
                           ("capabilities",
                            Obj [ ("tools", Obj []) ]);
                           ("serverInfo",
                            Obj [ ("name", Str "ococplugin");
                                  ("version", Str "0.1.0") ]) ])
              | Some "ping" -> reply id (Obj [])
              | Some "tools/list" ->
                  reply id (Obj [ ("tools", Arr (mcp_tools_list procs)) ])
              | Some "tools/call" ->
                  let name =
                    Option.value (str_field params "name") ~default:"" in
                  let args =
                    match field params "arguments" with
                    | Some a -> a | None -> Obj [] in
                  if name = "ococplugin_doctor" then begin
                    (* doctor over MCP must not spawn anything new:
                       report discovery + trust + loaded caps *)
                    let trust = load_trust () in
                    let lines =
                      List.map
                        (fun d ->
                          Printf.sprintf "%s [%s] trust=%s%s"
                            (plugin_name d) d.origin
                            (trust_state_name (trust_state trust d))
                            (match d.problem with
                             | Some p -> " problem: " ^ p
                             | None -> ""))
                        items in
                    reply id
                      (mcp_text_result
                         (String.concat "\n" lines) false)
                  end else if name = "ococplugin_hooks" then begin
                    let lines =
                      List.map
                        (fun (domain, hname, cls) ->
                          Printf.sprintf "%s.%s: %s" domain hname
                            (match cls with
                             | Mapped { codex_event; constraint_ } ->
                                 "mapped -> " ^ codex_event
                                 ^ (if constraint_
                                    then " (constraint, fail-closed)"
                                    else " (observation)")
                             | Unsupported reason ->
                                 "UNSUPPORTED: " ^ reason))
                        hook_points in
                    reply id
                      (mcp_text_result (String.concat "\n" lines) false)
                  end else if name = "ococplugin_command" then begin
                    let plugin =
                      Option.value (str_field args "plugin") ~default:"" in
                    let command =
                      Option.value (str_field args "command") ~default:"" in
                    let input =
                      match field args "input" with
                      | Some v -> v | None -> Obj [] in
                    match find_proc procs plugin with
                    | None ->
                        reply id
                          (mcp_text_result
                             ("plugin not loaded (untrusted or \
                               undiscovered): " ^ plugin) true)
                    | Some proc ->
                        (match plugin_request proc "command_execute"
                                 (Obj [ ("name", Str command);
                                        ("invocation", input) ]) with
                         | Ok result ->
                             reply id
                               (mcp_text_result
                                  (json_to_string result) false)
                         | Error e ->
                             reply id (mcp_text_result e true))
                  end else begin
                    let found =
                      List.find_map
                        (fun proc ->
                          let caps =
                            Option.value proc.caps ~default:(Obj []) in
                          List.find_map
                            (fun t ->
                              let tname =
                                Option.value (str_field t "name")
                                  ~default:"" in
                              if mcp_tool_name proc tname = name
                              then Some (proc, tname) else None)
                            (caps_tools caps))
                        procs in
                    match found with
                    | None ->
                        reply id
                          (mcp_text_result
                             ("unknown tool (untrusted plugins are \
                               never exposed): " ^ name) true)
                    | Some (proc, tname) ->
                        (match call_plugin_tool procs proc tname args with
                         | Ok result ->
                             reply id
                               (mcp_text_result
                                  (json_to_string result) false)
                         | Error e ->
                             reply id (mcp_text_result e true))
                  end
              | Some m when starts_with m "notifications/" -> ()
              | Some m -> reply_error id (-32601) ("method not found: " ^ m)
              | None -> ()));
        loop ()
  in
  loop ();
  List.iter close_plugin procs

let usage () =
  print_endline {|ococplugin — occx host bridge for ococ plugins (OCaml)
Install once; reads ococ plugins already installed globally/project-locally.

  ococplugin doctor [--json]     discovery, trust, capability report
                                 (supported/unsupported per surface)
  ococplugin list                same as doctor
  ococplugin trust <name>        pin plugin binary hash, allow execution
  ococplugin untrust <name>      revoke; plugin will not be executed
  ococplugin call --approve <plugin> <tool> '<json>'
  ococplugin command --approve <plugin> <command> '<json>'
  ococplugin hook <CodexEvent|domain.name> ['<json>']
                                 dispatch hooks (payload on stdin if
                                 no argv); exit 2 = constraint block
  ococplugin install-hooks       write codex hooks.json entries
  ococplugin uninstall-hooks     remove our hooks.json entries
  ococplugin mcp                 MCP stdio server (tools + commands)

Discovery: $OPENCODE_CONFIG_DIR or ~/.config/opencode, project
.opencode (plugin/ + plugins/), opencode.json(c) plugin entries.
Trust state: $CODEX_HOME/ococplugin/trust.json. Nothing untrusted runs.|}

let () =
  match Array.to_list Sys.argv with
  | _ :: ("doctor" | "list") :: args ->
      cmd_doctor (List.mem "--json" args)
  | _ :: "trust" :: [ name ] -> cmd_trust name true
  | _ :: "untrust" :: [ name ] -> cmd_trust name false
  | _ :: "call" :: args ->
      let approve = List.mem "--approve" args in
      (match List.filter (fun a -> a <> "--approve") args with
       | [ plugin; tool; input ] -> cmd_call approve plugin tool input
       | [ plugin; tool ] -> cmd_call approve plugin tool "{}"
       | _ -> usage (); exit 2)
  | _ :: "command" :: args ->
      let approve = List.mem "--approve" args in
      (match List.filter (fun a -> a <> "--approve") args with
       | [ plugin; command; input ] ->
           cmd_command approve plugin command input
       | [ plugin; command ] -> cmd_command approve plugin command "{}"
       | _ -> usage (); exit 2)
  | _ :: "hook" :: [ event ] -> cmd_hook event None
  | _ :: "hook" :: [ event; payload ] -> cmd_hook event (Some payload)
  | _ :: "install-hooks" :: _ -> cmd_install_hooks true
  | _ :: "uninstall-hooks" :: _ -> cmd_install_hooks false
  | _ :: "mcp" :: _ -> cmd_mcp ()
  | _ :: ("help" | "--help" | "-h") :: _ -> usage ()
  | _ -> usage (); exit 2
