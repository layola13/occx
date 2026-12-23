(* doctor: report types, grouping, human/JSON rendering decisions.

   Upstream: codex-rs/cli/src/doctor.rs (DoctorCommand flags are in
   codex_cli_spec; CheckStatus/DoctorReport/DoctorCheck/DoctorIssue,
   overall_status, env-var tables, JsonDoctor* redacted shapes),
   cli/src/doctor/output.rs (GROUPS, render_human_report,
   status_marker, summary_line, overall_status_label, header_suffix,
   write_footer), cli/src/doctor/output/detail.rs,
   cli/src/doctor/{background,desktop,disk,filesystem_paths,git,
   network,progress,runtime,sandbox,security,system,thread_inventory,
   title,updates,windows_dev_drive}.rs (check producers).

   Reuse note (ococ): ococ has no doctor equivalent; fresh
   transcription.  Check *producers* that probe the live system
   (network, auth, sandbox helpers, thread inventory) are supplied
   as classified results to the producer constructors below.

   Producer layer at the bottom: local producers probe the
   filesystem directly (disk/git/title/filesystem paths); live
   probes (provider HTTP/WebSocket, auth, sandbox helpers, thread
   inventory, updates, background/desktop) take the integrator's
   classified probe result and own status/summary/details/issues/
   remediation wording transcribed from doctor.rs + doctor/*.rs. *)

type check_status = Ok_status | Warning | Fail

let check_status_name = function
  | Ok_status -> "ok"
  | Warning -> "warning"
  | Fail -> "fail"

type doctor_issue = {
  severity : check_status;
  cause : string;
  measured : string option;
  expected : string option;
  remedy : string option;
  fields : string list;
}

let issue severity cause =
  { severity; cause; measured = None; expected = None; remedy = None; fields = [] }

type doctor_check = {
  id : string;
  category : string;
  status : check_status;
  summary : string;
  details : string list;
  issues : doctor_issue list;
  remediation : string option;
  duration_ms : int;
}

let check ~id ~category ~status ~summary =
  {
    id;
    category;
    status;
    summary;
    details = [];
    issues = [];
    remediation = None;
    duration_ms = 0;
  }

type doctor_report = {
  schema_version : int; (* upstream: 1 *)
  generated_at : string; (* "<secs>s since unix epoch" | "unknown" *)
  overall_status : check_status;
  codex_version : string;
  checks : doctor_check list;
}

let schema_version = 1

let generated_at_of_epoch = function
  | Some secs -> Printf.sprintf "%ds since unix epoch" secs
  | None -> "unknown"

(* overall_status: fail > warning > ok. *)
let overall_status checks =
  if List.exists (fun c -> c.status = Fail) checks then Fail
  else if List.exists (fun c -> c.status = Warning) checks then Warning
  else Ok_status

let report_from_checks ~generated_at ~codex_version checks =
  {
    schema_version;
    generated_at;
    overall_status = overall_status checks;
    codex_version;
    checks;
  }

(* ---- constants (doctor.rs) ---- *)

let openai_beta_header = "OpenAI-Beta"
let responses_websockets_v2_beta_header_value = "responses_websockets=2026-02-06"
let websocket_immediate_close_grace_ms = 250
let slow_check_progress_threshold_s = 2
let slow_check_progress_interval_s = 1
let narrow_terminal_columns = 80
let narrow_terminal_rows = 24

let proxy_env_vars =
  [
    "HTTP_PROXY"; "HTTPS_PROXY"; "ALL_PROXY"; "NO_PROXY"; "http_proxy";
    "https_proxy"; "all_proxy"; "no_proxy";
  ]

let color_env_vars =
  [ "COLORTERM"; "NO_COLOR"; "CLICOLOR"; "CLICOLOR_FORCE"; "FORCE_COLOR";
    "COLORFGBG" ]

let terminal_dimension_env_vars = [ "COLUMNS"; "LINES" ]
let terminfo_env_vars = [ "TERMINFO"; "TERMINFO_DIRS" ]
let locale_env_vars = [ "LC_ALL"; "LC_CTYPE"; "LANG" ]

let remote_terminal_env_vars =
  [
    "SSH_TTY"; "SSH_CONNECTION"; "SSH_CLIENT"; "MOSH_IP"; "WSL_DISTRO_NAME";
    "WSL_INTEROP"; "VSCODE_INJECTION"; "VSCODE_IPC_HOOK_CLI"; "WAYLAND_DISPLAY";
    "DISPLAY"; "WT_SESSION";
  ]

(* Known check ids/categories (doctor.rs + doctor/*.rs producers). *)
let known_checks =
  [
    ("installation", "install");
    ("config.load", "config");
    ("auth.credentials", "auth");
    ("mcp.config", "mcp");
    ("terminal.env", "terminal");
    ("state.paths", "state");
    ("network.env", "network");
    ("runtime.search", "search");
    ("sandbox.helpers", "sandbox");
    ("security.endpoint", "security");
  ]

(* ---- human output (doctor/output.rs) ---- *)

let name_width = 12
let detail_label_width = 24
let separator_width = 61

let groups =
  [
    ( "Environment",
      [
        "system"; "disk"; "security"; "runtime"; "install"; "search"; "git";
        "terminal"; "title"; "state"; "threads";
      ] );
    ("Configuration", [ "config"; "auth"; "mcp"; "sandbox" ]);
    ("Desktop App", [ "desktop" ]);
    ("Updates", [ "updates" ]);
    ("Connectivity", [ "network"; "websocket"; "reachability" ]);
    ("Background Server", [ "app-server" ]);
  ]

type display_status = D_ok | D_update | D_note | D_warning | D_fail | D_idle

let status_marker ~ascii = function
  | D_ok -> if ascii then "[ok]" else "✓"
  | D_update -> if ascii then "[up]" else "↑"
  | D_note | D_warning -> if ascii then "[!!]" else "⚠"
  | D_fail -> if ascii then "[XX]" else "✗"
  | D_idle -> if ascii then "[--]" else "○"

let detail_marker ~ascii ~is_issue =
  if not is_issue then " " else if ascii then ">" else "▸"

let separator ~ascii =
  String.concat ""
    (List.init separator_width (fun _ -> if ascii then "-" else "─"))

let overall_status_label = function
  | Ok_status -> "ok"
  | Warning -> "degraded"
  | Fail -> "failed"

let header_suffix report ~platform =
  let version = "v" ^ report.codex_version in
  match platform with
  | Some p -> version ^ " · " ^ p
  | None -> version

let pad_right width s =
  if String.length s >= width then s
  else s ^ String.make (width - String.length s) ' '

(* write_check_row, plain form: "  <marker> <category padded> <desc>". *)
let check_row ~ascii check description =
  let display =
    match check.status with
    | Ok_status -> D_ok
    | Warning -> D_warning
    | Fail -> D_fail
  in
  Printf.sprintf "  %s %s %s" (status_marker ~ascii display)
    (pad_right name_width check.category) description

let count_status checks status =
  List.length (List.filter (fun c -> c.status = status) checks)

(* summary_line counts part: "<n> ok · <n> warn · <n> fail <label>"
   (idle/notes parts appear only when nonzero upstream). *)
let summary_line ~ascii report =
  let sep = if ascii then " | " else " · " in
  String.concat sep
    [
      Printf.sprintf "%d ok" (count_status report.checks Ok_status);
      Printf.sprintf "%d warn" (count_status report.checks Warning);
      Printf.sprintf "%d fail" (count_status report.checks Fail);
    ]
  ^ " " ^ overall_status_label report.overall_status

let footer ~show_details =
  if show_details then
    Printf.sprintf "--summary %s --all %s"
      (pad_right detail_label_width "compact output")
      "expand truncated lists"
  else "Run codex doctor without --summary for detailed diagnostics."

let render_human_report ~ascii ~show_details report =
  let buf = Buffer.create 1024 in
  let add s = Buffer.add_string buf s in
  add ("Codex Doctor " ^ header_suffix report ~platform:None ^ "\n\n");
  let wrote = ref false in
  List.iter
    (fun (title, keys) ->
      let group_checks =
        List.concat_map
          (fun key -> List.filter (fun c -> c.category = key) report.checks)
          keys
      in
      if group_checks <> [] then (
        if !wrote then add "\n";
        wrote := true;
        add (title ^ "\n");
        List.iter
          (fun c ->
            add (check_row ~ascii c c.summary ^ "\n");
            if show_details then
              List.iter (fun d -> add ("      " ^ d ^ "\n")) c.details)
          group_checks))
    groups;
  add ("\n" ^ separator ~ascii ^ "\n");
  add (summary_line ~ascii report ^ "\n\n");
  add (footer ~show_details ^ "\n");
  Buffer.contents buf

(* ---- JSON report shape (JsonDoctorReport, camelCase) ---- *)

(* structured_json_details: "key: value" detail lines become a map;
   repeated keys collect into arrays (JsonDetailValue::Many), lines
   without a key stay as notes. *)
let structured_details details =
  let map = ref [] and notes = ref [] in
  List.iter
    (fun line ->
      match String.index_opt line ':' with
      | Some i when i > 0 ->
          let key = String.trim (String.sub line 0 i) in
          let value =
            String.trim
              (String.sub line (i + 1) (String.length line - i - 1))
          in
          if key = "" || String.contains key ' ' then notes := line :: !notes
          else
            map :=
              (match List.assoc_opt key !map with
              | None -> (key, [ value ]) :: !map
              | Some vs ->
                  (key, vs @ [ value ]) :: List.remove_assoc key !map)
      | _ -> notes := line :: !notes)
    details;
  (List.rev !map, List.rev !notes)

let json_escape s =
  let buf = Buffer.create (String.length s) in
  String.iter
    (fun c ->
      match c with
      | '"' -> Buffer.add_string buf "\\\""
      | '\\' -> Buffer.add_string buf "\\\\"
      | '\n' -> Buffer.add_string buf "\\n"
      | '\r' -> Buffer.add_string buf "\\r"
      | '\t' -> Buffer.add_string buf "\\t"
      | c when Char.code c < 0x20 ->
          Buffer.add_string buf (Printf.sprintf "\\u%04x" (Char.code c))
      | c -> Buffer.add_char buf c)
    s;
  Buffer.contents buf

let json_string s = "\"" ^ json_escape s ^ "\""

let check_to_json c =
  let details, notes = structured_details c.details in
  let detail_json =
    String.concat ","
      (List.map
         (fun (k, vs) ->
           json_string k ^ ":"
           ^
           match vs with
           | [ v ] -> json_string v
           | _ -> "[" ^ String.concat "," (List.map json_string vs) ^ "]")
         details)
  in
  Printf.sprintf
    "{\"id\":%s,\"category\":%s,\"status\":%s,\"summary\":%s,\"details\":{%s},\
     \"notes\":[%s],\"remediation\":%s,\"durationMs\":%d}"
    (json_string c.id) (json_string c.category)
    (json_string (check_status_name c.status))
    (json_string c.summary) detail_json
    (String.concat "," (List.map json_string notes))
    (match c.remediation with
    | Some r -> json_string r
    | None -> "null")
    c.duration_ms

(* checks keyed by id (BTreeMap: sorted by id). *)
let report_to_json report =
  let checks =
    List.sort (fun a b -> compare a.id b.id) report.checks
  in
  Printf.sprintf
    "{\"schemaVersion\":%d,\"generatedAt\":%s,\"overallStatus\":%s,\
     \"codexVersion\":%s,\"checks\":{%s}}"
    report.schema_version
    (json_string report.generated_at)
    (json_string (check_status_name report.overall_status))
    (json_string report.codex_version)
    (String.concat ","
       (List.map
          (fun c -> json_string c.id ^ ":" ^ check_to_json c)
          checks))

(* ---- local check producers (no network): doctor.rs terminal_env
   check subset, state.paths, network.environment, runtime search.
   Live probes (provider HTTP/WebSocket, auth, sandbox helpers,
   thread inventory, updates) remain integrator wiring. ---- *)

let env_opt name = Sys.getenv_opt name

let is_non_utf8_locale locale =
  let lower = String.lowercase_ascii locale in
  not
    (let rec contains i =
       i + 5 <= String.length lower
       && (String.sub lower i 5 = "utf-8"
           || String.sub lower i 5 = "utf8 "
           || contains (i + 1))
     in
     contains 0 || String.length lower >= 4 && String.sub lower (String.length lower - 4) 4 = "utf8")

let terminal_env_check () =
  let details = ref [] in
  let push s = details := !details @ [ s ] in
  (match env_opt "TERM_PROGRAM" with
  | Some v -> push ("TERM_PROGRAM: " ^ v)
  | None -> ());
  (match env_opt "TERM" with Some v -> push ("TERM: " ^ v) | None -> ());
  push
    (Printf.sprintf "stdin is terminal: %b" (Unix.isatty Unix.stdin));
  push
    (Printf.sprintf "stdout is terminal: %b" (Unix.isatty Unix.stdout));
  push
    (Printf.sprintf "stderr is terminal: %b" (Unix.isatty Unix.stderr));
  List.iter
    (fun name ->
      match env_opt name with
      | Some v -> push (Printf.sprintf "%s: %s" name v)
      | None -> ())
    (terminal_dimension_env_vars @ color_env_vars);
  let locale =
    List.find_map env_opt locale_env_vars
  in
  (match locale with
  | Some l -> push ("effective locale: " ^ l)
  | None -> ());
  List.iter
    (fun name ->
      if env_opt name <> None then push (name ^ ": present"))
    remote_terminal_env_vars;
  let issues = ref [] in
  if env_opt "TERM" = Some "dumb" then
    issues :=
      {
        (issue
           (if Unix.isatty Unix.stdin || Unix.isatty Unix.stdout then Fail
            else Warning)
           (if Unix.isatty Unix.stdin || Unix.isatty Unix.stdout then
              "TERM=dumb - colors and cursor control are disabled"
            else
              "TERM=dumb - colors and cursor control are disabled in this \
               non-interactive run"))
        with
        measured = Some "TERM=dumb";
        expected = Some "TERM=xterm-256color or another real terminal type";
        remedy = Some "set TERM to a real value, for example xterm-256color";
        fields = [ "TERM" ];
      }
      :: !issues;
  (match locale with
  | Some l when is_non_utf8_locale l ->
      issues :=
        {
          (issue Warning
             "locale is not UTF-8 - unicode glyphs may render incorrectly")
          with
          measured = Some l;
          expected = Some "UTF-8 locale, for example en_US.UTF-8";
          remedy = Some "export LANG=en_US.UTF-8 or another UTF-8 locale";
          fields = [ "effective locale" ];
        }
        :: !issues
  | _ -> ());
  let status =
    if List.exists (fun i -> i.severity = Fail) !issues then Fail
    else if !issues <> [] then Warning
    else Ok_status
  in
  let summary =
    match !issues with
    | first :: _ -> first.cause
    | [] -> "terminal metadata was detected"
  in
  {
    (check ~id:"terminal.env" ~category:"terminal" ~status ~summary) with
    details = !details;
    issues = !issues;
  }

let state_paths_check ~codex_home =
  let exists = Sys.file_exists codex_home in
  let is_dir = exists && Sys.is_directory codex_home in
  let writable =
    is_dir
    &&
    try
      Unix.access codex_home [ Unix.W_OK ];
      true
    with Unix.Unix_error _ -> false
  in
  let details =
    [
      "CODEX_HOME: " ^ codex_home;
      Printf.sprintf "exists: %b" exists;
      Printf.sprintf "writable: %b" writable;
    ]
  in
  if is_dir && writable then
    {
      (check ~id:"state.paths" ~category:"state" ~status:Ok_status
         ~summary:"state paths and databases are inspectable")
      with
      details;
    }
  else
    {
      (check ~id:"state.paths" ~category:"state" ~status:Fail
         ~summary:"state paths are not inspectable")
      with
      details;
      issues =
        [
          {
            (issue Fail "CODEX_HOME is missing or not writable") with
            measured = Some codex_home;
            remedy = Some "create the directory or fix its permissions";
            fields = [ "CODEX_HOME" ];
          };
        ];
    }

let network_env_check () =
  let present =
    List.filter (fun name -> env_opt name <> None) proxy_env_vars
  in
  {
    (check ~id:"network.environment" ~category:"network" ~status:Ok_status
       ~summary:"network environment is readable")
    with
    details =
      List.map (fun name -> name ^ ": present") present
      @ if present = [] then [ "proxy env: none set" ] else [];
  }

let find_on_path program =
  match env_opt "PATH" with
  | None -> None
  | Some path ->
      String.split_on_char ':' path
      |> List.find_map (fun dir ->
             let candidate = Filename.concat dir program in
             if Sys.file_exists candidate then Some candidate else None)

let runtime_search_check () =
  let rg = find_on_path "rg" in
  let git = find_on_path "git" in
  let details =
    [
      "ripgrep: " ^ Option.value rg ~default:"not found on PATH";
      "git: " ^ Option.value git ~default:"not found on PATH";
    ]
  in
  match (rg, git) with
  | Some _, Some _ ->
      {
        (check ~id:"runtime.search" ~category:"search" ~status:Ok_status
           ~summary:"search tools are available")
        with
        details;
      }
  | _ ->
      {
        (check ~id:"runtime.search" ~category:"search" ~status:Warning
           ~summary:"some search tools are missing from PATH")
        with
        details;
      }

(* Local-only doctor run: the checks above, in known_checks order.
   Integrator appends live-probe checks before rendering. *)
let local_checks ~codex_home =
  [
    terminal_env_check ();
    state_paths_check ~codex_home;
    network_env_check ();
    runtime_search_check ();
  ]

(* ---- live-probe producers (doctor.rs + doctor/*.rs): the probe
   itself (HTTP/WebSocket/auth store/sandbox helper/thread DB) is
   supplied by the integrator/provider/sandbox/protocol tracks as a
   classified result; status, summary, details, issues and
   remediation wording below are transcribed from upstream.  Local
   producers (disk/git/system/title/filesystem paths) probe the
   filesystem directly, no network. ---- *)

let full_known_checks =
  [
    ("system.environment", "system");
    ("system.disk", "disk");
    ("security.endpoint", "security");
    ("runtime.provenance", "runtime");
    ("installation", "install");
    ("runtime.search", "search");
    ("git.environment", "git");
    ("terminal.env", "terminal");
    ("terminal.title", "title");
    ("state.paths", "state");
    ("threads.inventory", "threads");
    ("config.load", "config");
    ("auth.credentials", "auth");
    ("auth.load", "auth");
    ("mcp.config", "mcp");
    ("sandbox.helpers", "sandbox");
    ("sandbox.filesystem_paths", "sandbox");
    ("desktop.app", "desktop");
    ("updates.status", "updates");
    ("network.env", "network");
    ("network.environment", "network");
    ("network.websocket_reachability", "websocket");
    ("network.provider_reachability", "reachability");
    ("app_server.status", "app-server");
  ]

let with_details c details = { c with details }
let with_issues c issues = { c with issues }
let with_remediation c remediation = { c with remediation = Some remediation }

let worst_status a b =
  match (a, b) with
  | Fail, _ | _, Fail -> Fail
  | Warning, _ | _, Warning -> Warning
  | _ -> Ok_status

(* ---- disk.rs ---- *)

let gib_bytes = Int64.mul 1024L (Int64.mul 1024L 1024L)
let disk_fail_threshold = gib_bytes
let disk_warning_threshold = Int64.mul 5L gib_bytes

let format_capacity bytes =
  let b = Int64.to_float bytes in
  let gib = Int64.to_float gib_bytes in
  if b >= gib then Printf.sprintf "%.1f GiB" (b /. gib)
  else if b >= 1024.0 *. 1024.0 then
    Printf.sprintf "%.1f MiB" (b /. (1024.0 *. 1024.0))
  else if b >= 1024.0 then Printf.sprintf "%.1f KiB" (b /. 1024.0)
  else Printf.sprintf "%Ld B" bytes

(* measures: (label, available bytes option) for CODEX_HOME/worktree *)
let disk_check measures =
  let details =
    [
      "warning threshold: " ^ format_capacity disk_warning_threshold;
      "failure threshold: " ^ format_capacity disk_fail_threshold;
    ]
  in
  let status = ref Ok_status in
  let issues = ref [] in
  let lowest = ref None in
  let details =
    List.fold_left
      (fun details (label, available) ->
        match available with
        | Some bytes ->
            lowest :=
              Some
                (match !lowest with
                | None -> bytes
                | Some l -> min l bytes);
            let st =
              if bytes < disk_fail_threshold then Fail
              else if bytes < disk_warning_threshold then Warning
              else Ok_status
            in
            if st <> Ok_status then (
              status := worst_status !status st;
              issues :=
                {
                  (issue st (label ^ " has insufficient disk space")) with
                  measured = Some (format_capacity bytes);
                  expected =
                    Some ("at least " ^ format_capacity disk_warning_threshold);
                  fields = [ label ^ " available" ];
                }
                :: !issues);
            details @ [ label ^ " available: " ^ format_capacity bytes ]
        | None ->
            status := worst_status !status Warning;
            issues :=
              {
                (issue Warning
                   (Printf.sprintf "disk space for %s could not be checked"
                      label))
                with
                expected = Some "readable filesystem capacity";
                fields = [ label ^ " available" ];
              }
              :: !issues;
            details)
      details measures
  in
  let summary =
    match (!status, !lowest) with
    | Fail, Some bytes ->
        Printf.sprintf "critically low disk space (%s)" (format_capacity bytes)
    | Warning, Some bytes when bytes < disk_warning_threshold ->
        Printf.sprintf "low disk space (%s)" (format_capacity bytes)
    | Warning, Some _ -> "disk capacity could not be fully verified"
    | Warning, None -> "disk capacity could not be verified"
    | _, Some bytes ->
        Printf.sprintf "sufficient free disk space (%s)" (format_capacity bytes)
    | _, None -> "sufficient free disk space"
  in
  with_issues
    (with_details
       (check ~id:"system.disk" ~category:"disk" ~status:!status ~summary)
       details)
    (List.rev !issues)

(* ---- git.rs: PATH lookup only, helpers are not executed ---- *)

let find_repo_root cwd =
  let rec go dir =
    if Sys.file_exists (dir ^ "/.git") then Some dir
    else
      let parent = Filename.dirname dir in
      if parent = dir then None else go parent
  in
  go cwd

let git_check ~cwd =
  let git = find_on_path "git" in
  let root = find_repo_root cwd in
  let details =
    [
      (match git with
      | Some path -> "selected git: " ^ path
      | None -> "selected git: not found");
    ]
    @ (match root with
      | Some root -> [ "repo detected: true"; "repo root: " ^ root ]
      | None -> [ "repo detected: false" ])
    @ [ "git execution: not inspected (PATH helpers are not executed)" ]
  in
  match git with
  | Some _ ->
      with_details
        (check ~id:"git.environment" ~category:"git" ~status:Ok_status
           ~summary:"git executable found; execution not verified")
        details
  | None ->
      with_issues
        (with_details
           (check ~id:"git.environment" ~category:"git" ~status:Warning
              ~summary:"git executable not found")
           details)
        [
          {
            (issue Warning "git executable not found") with
            expected = Some "git available on PATH";
            fields = [ "selected git" ];
          };
        ]

(* ---- system.rs / runtime.rs ---- *)

let system_check ~os ~os_type ~os_version ~os_language =
  let details =
    [
      "os: " ^ os;
      "os type: " ^ os_type;
      "os version: " ^ os_version;
      (match os_language with
      | Some language -> "os language: " ^ language
      | None -> "os language: unavailable");
    ]
  in
  with_details
    (check ~id:"system.environment" ~category:"system" ~status:Ok_status
       ~summary:("running on " ^ os))
    details

let install_method_label = function
  | `Standalone -> "standalone"
  | `Npm -> "npm"
  | `Homebrew -> "homebrew"
  | `Other -> "local build"

let runtime_provenance_check ~version ~platform ~install_method ~commit
    ~current_exe =
  let label = install_method_label install_method in
  let details =
    [
      "version: " ^ version;
      "platform: " ^ platform;
      "install method: " ^ label;
      "commit: " ^ commit;
    ]
    @ (match current_exe with
      | Some path -> [ "current executable: " ^ path ]
      | None -> [])
  in
  with_details
    (check ~id:"runtime.provenance" ~category:"runtime" ~status:Ok_status
       ~summary:(Printf.sprintf "running %s on %s" label platform))
    details

(* ---- title.rs ---- *)

let default_terminal_title_items = [ "activity"; "project-name" ]

let normalize_title_item = function
  | "activity" -> Some "activity"
  | "project-name" | "project" -> Some "project-name"
  | "current-dir" -> Some "current-dir"
  | "run-state" | "status" -> Some "run-state"
  | "thread-title" | "thread" -> Some "thread-title"
  | "git-branch" -> Some "git-branch"
  | "context-remaining" -> Some "context-remaining"
  | "context-used" | "context-usage" -> Some "context-used"
  | "five-hour-limit" -> Some "five-hour-limit"
  | "weekly-limit" -> Some "weekly-limit"
  | "thread-credits" -> Some "thread-credits"
  | "estimated-thread-cost" -> Some "estimated-thread-cost"
  | _ -> None

let title_check ~source items =
  let normalized, invalid =
    List.fold_right
      (fun item (ok, bad) ->
        match normalize_title_item item with
        | Some n -> (n :: ok, bad)
        | None -> (ok, item :: bad))
      items ([], [])
  in
  let details =
    [
      "terminal title source: " ^ source;
      "terminal title items: " ^ String.concat ", " normalized;
      "terminal title activity: "
      ^ string_of_bool (List.mem "activity" normalized);
    ]
    @
    if invalid = [] then []
    else [ "terminal title invalid items: " ^ String.concat ", " invalid ]
  in
  if invalid = [] then
    with_details
      (check ~id:"terminal.title" ~category:"title" ~status:Ok_status
         ~summary:("terminal title " ^ source))
      details
  else
    with_issues
      (with_details
         (check ~id:"terminal.title" ~category:"title" ~status:Warning
            ~summary:("terminal title " ^ source ^ " with invalid items"))
         details)
      [
        {
          (issue Warning
             "terminal title configuration contains unknown item identifiers")
          with
          expected = Some "known terminal title item identifiers";
          remedy =
            Some "Remove or replace the unknown entries in [tui].terminal_title.";
          fields = [ "terminal title invalid items" ];
        };
      ]

(* ---- config.load / installation / mcp.config (doctor.rs) ---- *)

let config_load_check = function
  | Ok details ->
      with_details
        (check ~id:"config.load" ~category:"config" ~status:Ok_status
           ~summary:"config loaded")
        details
  | Error (summary, details) ->
      with_details
        (check ~id:"config.load" ~category:"config" ~status:Fail ~summary)
        details

let installation_check ~status ~summary ~details ~remediation =
  let c =
    with_details
      (check ~id:"installation" ~category:"install" ~status ~summary)
      details
  in
  match remediation with Some r -> with_remediation c r | None -> c

let mcp_config_check ~status ~summary ~details ~hints =
  let c =
    with_details (check ~id:"mcp.config" ~category:"mcp" ~status ~summary) details
  in
  if status = Ok_status then c
  else
    with_remediation c
      (String.concat " " (hints @ [ "Alternatively, disable the affected server." ]))

(* ---- auth.credentials / auth.load (doctor.rs) ---- *)

type auth_probe =
  | Auth_workload_identity
  | Auth_stored of {
      status : check_status;
      summary : string;
      details : string list;
    }
  | Auth_from_env
  | Auth_none
  | Auth_unreadable
  | Auth_provider_env_present
  | Auth_provider_env_missing of string (* env key *)
  | Auth_not_required

let auth_credentials_check probe =
  let mk status summary details remediation =
    let c =
      with_details
        (check ~id:"auth.credentials" ~category:"auth" ~status ~summary)
        details
    in
    match remediation with Some r -> with_remediation c r | None -> c
  in
  match probe with
  | Auth_workload_identity ->
      mk Ok_status "authenticated using workload identity"
        [ "Run codex login status to check the current login." ] None
  | Auth_stored { status; summary; details } ->
      mk status summary details
        (if status = Fail then
           Some "Run codex login again or provide a supported auth env var."
         else None)
  | Auth_from_env -> mk Ok_status "auth is provided by environment" [] None
  | Auth_none ->
      mk Fail "no Codex credentials were found" []
        (Some "Run codex login or provide an API key through a supported auth env var.")
  | Auth_unreadable ->
      mk Fail "stored credentials could not be read" []
        (Some "Fix auth storage access or run codex login again.")
  | Auth_provider_env_present ->
      mk Ok_status "auth is provided by the active model provider" [] None
  | Auth_provider_env_missing env_key ->
      mk Fail "active model provider auth env var is missing"
        [ Printf.sprintf "provider auth env var: %s (missing)" env_key ]
        (Some (Printf.sprintf "Set %s for the active model provider." env_key))
  | Auth_not_required ->
      mk Ok_status "OpenAI auth is not required for the active model provider"
        [] None

let auth_load_failed_check summary =
  check ~id:"auth.load" ~category:"auth" ~status:Fail ~summary

let stored_auth_mode_label = function
  | `Api_key -> "api_key"
  | `Chatgpt -> "chatgpt"
  | `Chatgpt_auth_tokens -> "chatgpt_auth_tokens"
  | `Headers -> "headers"
  | `Agent_identity -> "agent_identity"
  | `Personal_access_token -> "personal_access_token"
  | `Bedrock_api_key -> "bedrock_api_key"
  | `Bedrock_access_keys -> "bedrock_access_keys"

(* ---- sandbox.helpers / filesystem_paths (doctor/sandbox.rs,
   doctor/filesystem_paths.rs) ---- *)

let windows_setup_remediation =
  "run codex sandbox setup --elevated --user <end-user> --codex-home \
   <authoritative-home> from an elevated shell"

let sandbox_helpers_check ~status ~summary ~details =
  with_details
    (check ~id:"sandbox.helpers" ~category:"sandbox" ~status ~summary)
    details

type fs_path_outcome =
  | Fs_resolved
  | Fs_missing
  | Fs_denied
  | Fs_timed_out
  | Fs_failed
  | Fs_unsupported
  | Fs_skipped_windows
  | Fs_skipped_read_restrictions

let fs_path_outcome_label = function
  | Fs_resolved -> "path resolved (read/write access not tested)"
  | Fs_missing -> "missing (may be intentional)"
  | Fs_denied -> "access denied to doctor"
  | Fs_timed_out -> "path probe timed out"
  | Fs_failed -> "path probe failed"
  | Fs_unsupported -> "path is not native to this host; not probed"
  | Fs_skipped_windows -> "not probed on Windows (network authentication risk)"
  | Fs_skipped_read_restrictions ->
      "not probed (filesystem read restrictions apply)"

let filesystem_paths_check outcomes =
  let details =
    [
      "operation: resolve paths only; read/write access is not tested";
      "probe budgets: 2 seconds per path, 8 seconds total, at most 32 paths";
      Printf.sprintf "paths checked: %d of %d" (List.length outcomes)
        (List.length outcomes);
    ]
    @ List.map
        (fun (path, outcome) -> path ^ ": " ^ fs_path_outcome_label outcome)
        outcomes
  in
  let bad =
    List.exists
      (fun (_, o) -> o = Fs_denied || o = Fs_timed_out || o = Fs_failed)
      outcomes
  in
  let summary =
    if outcomes = [] then "no explicit filesystem paths to probe"
    else if bad then
      "some configured filesystem paths are slow or could not be checked"
    else "configured filesystem paths respond promptly"
  in
  with_details
    (check ~id:"sandbox.filesystem_paths" ~category:"sandbox"
       ~status:(if bad then Warning else Ok_status)
       ~summary)
    details

(* ---- security.endpoint (doctor/security.rs) ---- *)

let security_endpoint_check = function
  | `Unavailable ->
      with_details
        (check ~id:"security.endpoint" ~category:"security" ~status:Warning
           ~summary:"endpoint protection inspection unavailable")
        [ "endpoint products: unavailable" ]
  | `None_detected ->
      with_details
        (check ~id:"security.endpoint" ~category:"security" ~status:Ok_status
           ~summary:"no supported endpoint protection detected")
        [ "endpoint products: none detected" ]
  | `Not_inspected ->
      with_details
        (check ~id:"security.endpoint" ~category:"security" ~status:Ok_status
           ~summary:"endpoint protection is not inspected on this platform")
        [ "endpoint products: not inspected on this platform" ]
  | `Detected products ->
      with_remediation
        (with_details
           (check ~id:"security.endpoint" ~category:"security"
              ~status:Warning
              ~summary:
                "endpoint protection detected; Codex exclusions are unverified")
           [ "endpoint products: " ^ String.concat ", " products ])
        "ask your security administrator to verify Codex exclusions and \
         required helper allowances"

(* ---- background.rs / desktop.rs ---- *)

let daemon_state_dir_name = "app-server-daemon"
let daemon_settings_file_name = "settings.json"
let daemon_pid_file_name = "app-server.pid"
let daemon_update_pid_file_name = "app-server-updater.pid"

let background_check ~state_dir ~socket_path = function
  | `Socket_unresolved ->
      with_details
        (check ~id:"app_server.status" ~category:"app-server" ~status:Warning
           ~summary:"background server socket path could not be resolved")
        [ "daemon state dir: " ^ state_dir ]
  | `Not_running ->
      with_details
        (check ~id:"app_server.status" ~category:"app-server"
           ~status:Ok_status ~summary:"background server is not running")
        [
          "daemon state dir: " ^ state_dir;
          "control socket: " ^ Option.value socket_path ~default:"unknown";
          "status: not running";
        ]
  | `Running detail ->
      with_details
        (check ~id:"app_server.status" ~category:"app-server"
           ~status:Ok_status ~summary:"background server is running")
        [
          "daemon state dir: " ^ state_dir;
          "control socket: " ^ Option.value socket_path ~default:"unknown";
          "status: " ^ detail;
        ]

let desktop_stopped_check =
  check ~id:"desktop.app" ~category:"desktop" ~status:Ok_status
    ~summary:"desktop app is not running"

let desktop_check ~status ~summary ~details =
  with_details
    (check ~id:"desktop.app" ~category:"desktop" ~status ~summary)
    details

(* ---- network reachability (doctor.rs websocket/provider probes;
   probe transport is the provider track's, classification here) ---- *)

let websocket_remediation =
  "Check proxy, VPN, firewall, DNS, custom CA, and WebSocket policy support."

type websocket_probe =
  | Ws_not_enabled
  | Ws_setup_failed of string
  | Ws_endpoint_failed of string
  | Ws_handshake_ok of string list (* details *)
  | Ws_closed_immediately of string list
  | Ws_failed of string (* detail *)
  | Ws_timed_out

let websocket_reachability_check probe =
  let mk status summary details remediation =
    let c =
      with_details
        (check ~id:"network.websocket_reachability" ~category:"websocket"
           ~status ~summary)
        details
    in
    if remediation then with_remediation c websocket_remediation else c
  in
  match probe with
  | Ws_not_enabled ->
      mk Ok_status "Responses WebSocket is not enabled for the active provider"
        [] false
  | Ws_setup_failed err ->
      mk Warning "Responses WebSocket provider setup failed"
        [ "provider setup failed: " ^ err ] true
  | Ws_endpoint_failed err ->
      mk Warning "Responses WebSocket endpoint could not be built"
        [ "endpoint build failed: " ^ err ] true
  | Ws_handshake_ok details ->
      mk Ok_status "Responses WebSocket handshake succeeded" details false
  | Ws_closed_immediately details ->
      mk Warning "Responses WebSocket closed immediately after handshake"
        details true
  | Ws_failed detail ->
      mk Warning "Responses WebSocket failed; HTTPS fallback may still work"
        [ detail ] true
  | Ws_timed_out ->
      mk Warning "Responses WebSocket timed out; HTTPS fallback may still work"
        [ "handshake timed out" ] true

type route_probe_outcome =
  | Route_ok of int
  | Route_not_found
  | Route_warning_status of int
  | Route_connect_failed of string

let route_probe_classification = function
  | Route_ok status -> (Ok_status, Printf.sprintf "HTTP %d" status)
  | Route_not_found -> (Fail, "HTTP 404")
  | Route_warning_status status -> (Warning, Printf.sprintf "HTTP %d" status)
  | Route_connect_failed err -> (Fail, err)

let provider_reachability_check ~mode_description ~route_url outcome =
  let base_details = [ "reachability mode: " ^ mode_description ] in
  match outcome with
  | None ->
      with_details
        (check ~id:"network.provider_reachability" ~category:"reachability"
           ~status:Ok_status
           ~summary:"active provider has no HTTP endpoint to probe")
        (base_details @ [ "active provider endpoint: none configured" ])
  | Some outcome ->
      let status, label = route_probe_classification outcome in
      let details =
        base_details
        @ [
            Printf.sprintf "route probe: %s %s" route_url label;
          ]
      in
      let c =
        with_details
          (check ~id:"network.provider_reachability" ~category:"reachability"
             ~status
             ~summary:
               (match outcome with
               | Route_ok _ -> "provider endpoint is reachable"
               | Route_not_found ->
                   "provider base URL route returned 404 - verify the \
                    configured API prefix"
               | Route_warning_status _ ->
                   "provider route probe returned an unexpected status"
               | Route_connect_failed _ ->
                   "provider route probe could not connect - verify network \
                    access to the provider API"))
          details
      in
      if status = Ok_status then c
      else
        with_remediation c
          "Check proxy, VPN, firewall, DNS, and custom CA configuration."

(* ---- updates.rs ---- *)

let github_latest_release_url =
  "https://api.github.com/repos/openai/codex/releases/latest"

let homebrew_cask_api_url = "https://formulae.brew.sh/api/cask/codex.json"
let version_file_name = "version.json"

let compare_versions a b =
  let parts s =
    String.split_on_char '.' (String.trim s)
    |> List.map (fun p ->
           let digits =
             let buf = Buffer.create 4 in
             String.iter
               (fun c ->
                 if c >= '0' && c <= '9' then Buffer.add_char buf c)
               p;
             Buffer.contents buf
           in
           int_of_string_opt digits |> Option.value ~default:0)
  in
  let rec go xs ys =
    match (xs, ys) with
    | [], [] -> 0
    | x :: xs, [] -> if x = 0 then go xs [] else 1
    | [], y :: ys -> if y = 0 then go [] ys else -1
    | x :: xs, y :: ys -> if x <> y then compare x y else go xs ys
  in
  go (parts a) (parts b)

let updates_check ~check_on_startup ~update_action ~current_version
    ~latest_version =
  let details =
    [
      Printf.sprintf "check for update on startup: %b" check_on_startup;
      "update action: " ^ update_action;
    ]
    @
    match latest_version with
    | Ok (Some latest) ->
        [
          "latest version: " ^ latest;
          (if compare_versions latest current_version > 0 then
             "latest version status: newer version is available"
           else "latest version status: current version is not older");
        ]
    | Ok None -> []
    | Error err -> [ "latest version probe: " ^ err ]
  in
  let status =
    match latest_version with Error _ -> Warning | Ok _ -> Ok_status
  in
  with_details
    (check ~id:"updates.status" ~category:"updates" ~status
       ~summary:"update configuration is locally consistent")
    details

(* ---- thread_inventory.rs ---- *)

let thread_inventory_check ~rollout_count ~db_count ~missing_active
    ~missing_archived =
  if rollout_count = 0 && db_count = 0 then
    check ~id:"threads.inventory" ~category:"threads" ~status:Ok_status
      ~summary:"no rollout/state DB inventory to compare"
  else
    let details =
      [
        Printf.sprintf "rollout files: %d" rollout_count;
        Printf.sprintf "state DB threads: %d" db_count;
        Printf.sprintf "missing active: %d" missing_active;
        Printf.sprintf "missing archived: %d" missing_archived;
      ]
    in
    if missing_active = 0 && missing_archived = 0 then
      with_details
        (check ~id:"threads.inventory" ~category:"threads" ~status:Ok_status
           ~summary:"rollout and state DB thread inventory agree")
        details
    else
      with_details
        (check ~id:"threads.inventory" ~category:"threads" ~status:Warning
           ~summary:"rollout and state DB thread inventory differ")
        details

let thread_inventory_unreadable_check =
  check ~id:"threads.inventory" ~category:"threads" ~status:Warning
    ~summary:"state database thread inventory could not be read"

(* ---- progress.rs: slow-check progress line ---- *)

let slow_check_progress_line ~label ~elapsed_s =
  Printf.sprintf "still checking %s (%ds)..." label elapsed_s

let check_timed ~now_ms f =
  let start = now_ms () in
  let c = f () in
  { c with duration_ms = max 0 (now_ms () - start) }
