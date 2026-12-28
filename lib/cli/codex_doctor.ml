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

let with_details c details = { c with details }
let with_issues c issues = { c with issues }
let with_remediation c remediation = { c with remediation = Some remediation }

let worst_status a b =
  match (a, b) with
  | Fail, _ | _, Fail -> Fail
  | Warning, _ | _, Warning -> Warning
  | _ -> Ok_status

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

(* ---- human output (doctor/output.rs + doctor/output/detail.rs) ----
   Full transcription: Notes section, per-category display summaries,
   detail-row conversion (category layouts, truncation, --all list
   expansion, issue expected/remedy attachment), redaction of detail
   lines before display, owo-colors styling when color is enabled. *)

let name_width = 12
let detail_label_width = 24
let separator_width = 61
let detail_list_limit = 7
let detail_path_limit = 48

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

type human_output_options = {
  show_details : bool;
  show_all : bool;
  ascii : bool;
  color_enabled : bool;
}

(* small string helpers (Rust str semantics) *)
let str_starts_with s prefix =
  let n = String.length prefix in
  String.length s >= n && String.sub s 0 n = prefix

let str_ends_with s suffix =
  let n = String.length suffix in
  String.length s >= n && String.sub s (String.length s - n) n = suffix

let str_contains s needle =
  let n = String.length needle and h = String.length s in
  let rec go i = i + n <= h && (String.sub s i n = needle || go (i + 1)) in
  n = 0 || go 0

let str_find s needle =
  let n = String.length needle and h = String.length s in
  let rec go i =
    if i + n > h then None
    else if String.sub s i n = needle then Some i
    else go (i + 1)
  in
  if n = 0 then Some 0 else go 0

let str_split_once s sep =
  match str_find s sep with
  | None -> None
  | Some i ->
      Some
        ( String.sub s 0 i,
          String.sub s (i + String.length sep)
            (String.length s - i - String.length sep) )

let str_strip_prefix s prefix =
  if str_starts_with s prefix then
    Some
      (String.sub s (String.length prefix)
         (String.length s - String.length prefix))
  else None

let str_strip_suffix s suffix =
  if str_ends_with s suffix then
    Some (String.sub s 0 (String.length s - String.length suffix))
  else None

let str_replace_all s needle replacement =
  if needle = "" then s
  else
    let buf = Buffer.create (String.length s) in
    let n = String.length needle in
    let rec go i =
      if i >= String.length s then ()
      else if i + n <= String.length s && String.sub s i n = needle then (
        Buffer.add_string buf replacement;
        go (i + n))
      else (
        Buffer.add_char buf s.[i];
        go (i + 1))
    in
    go 0;
    Buffer.contents buf

(* UTF-8 code points, for Rust chars() counts/truncation. *)
let utf8_chars s =
  let n = String.length s in
  let rec go i acc =
    if i >= n then List.rev acc
    else
      let c = Char.code s.[i] in
      let len =
        if c < 0x80 then 1
        else if c < 0xe0 then 2
        else if c < 0xf0 then 3
        else 4
      in
      let len = min len (n - i) in
      go (i + len) (String.sub s i len :: acc)
  in
  go 0 []

let char_count s = List.length (utf8_chars s)

let take_chars n s =
  utf8_chars s
  |> List.filteri (fun i _ -> i < n)
  |> String.concat ""

let pad_right width s =
  let len = char_count s in
  if len >= width then s else s ^ String.make (width - len) ' '

(* owo-colors styling (output.rs color helpers). *)
let owo_wrap code options text =
  if options.color_enabled then "\x1b[" ^ code ^ "m" ^ text ^ "\x1b[0m"
  else text

let owo_bold options = owo_wrap "1" options
let owo_dim options = owo_wrap "2" options
let owo_italic options = owo_wrap "3" options
let color256 code options = owo_wrap (Printf.sprintf "38;5;%d" code) options
let very_dim options = color256 238 options
let detail_label_style options = color256 240 options
let style_green options = color256 10 options
let style_amber options = color256 220 options
let style_orange options = color256 214 options
let style_red options = color256 196 options
let style_cyan options = color256 117 options

let display_status_of_check check =
  if
    check.category = "app-server" && check.status = Ok_status
    && List.mem "status: not running" check.details
  then D_idle
  else
    match check.status with
    | Ok_status -> D_ok
    | Warning -> D_warning
    | Fail -> D_fail

let status_marker ~ascii = function
  | D_ok -> if ascii then "[ok]" else "✓"
  | D_update -> if ascii then "[up]" else "↑"
  | D_note | D_warning -> if ascii then "[!!]" else "⚠"
  | D_fail -> if ascii then "[XX]" else "✗"
  | D_idle -> if ascii then "[--]" else "○"

let status_marker_styled options status =
  let marker = status_marker ~ascii:options.ascii status in
  match status with
  | D_ok -> style_green options marker
  | D_update -> style_amber options marker
  | D_note | D_warning -> style_orange options marker
  | D_fail -> style_red options marker
  | D_idle -> owo_dim options marker

let status_marker_slot options status = status_marker_styled options status ^ " "

let detail_marker ~ascii ~is_issue =
  if not is_issue then " " else if ascii then ">" else "▸"

let separator ~ascii =
  String.concat ""
    (List.init separator_width (fun _ -> if ascii then "-" else "─"))

let overall_status_label = function
  | Ok_status -> "ok"
  | Warning -> "degraded"
  | Fail -> "failed"

let styled_overall_status options label status =
  if not options.color_enabled then label
  else
    match status with
    | Ok_status -> owo_bold options (owo_wrap "32" options label)
    | Warning -> owo_bold options (owo_wrap "33" options label)
    | Fail -> owo_bold options (owo_wrap "31" options label)

(* ---- redaction (output.rs redact_detail and helpers) ---- *)

let is_safe_presence_value value =
  match String.lowercase_ascii (String.trim value) with
  | "true" | "false" | "yes" | "no" | "present" | "absent" | "missing"
  | "not set" ->
      true
  | _ -> false

let redact_identifier identifier =
  let credential_prefix =
    List.exists (str_starts_with identifier)
      [
        "sk-"; "sk_"; "ghp_"; "gho_"; "ghu_"; "ghs_"; "ghr_"; "github_pat_";
        "xoxb-"; "xoxp-";
      ]
  in
  let aws_access_key =
    String.length identifier = 20
    && (str_starts_with identifier "AKIA"
       || str_starts_with identifier "ASIA")
    && String.for_all
         (fun c -> (c >= 'A' && c <= 'Z') || (c >= '0' && c <= '9'))
         identifier
  in
  if
    identifier <> "" && not credential_prefix && not aws_access_key
    && String.for_all
         (fun c ->
           (c >= 'a' && c <= 'z')
           || (c >= 'A' && c <= 'Z')
           || (c >= '0' && c <= '9')
           || c = '_' || c = '-' || c = '.' || c = ':' || c = '@' || c = '/')
         identifier
  then identifier
  else "<redacted>"

let redact_url_path path =
  let segments =
    String.split_on_char '/' path |> List.filter (fun s -> s <> "")
  in
  match segments with
  | [] -> path
  | [ _ ] -> path
  | first :: _ -> "/" ^ first ^ "/<redacted>"

let split_inclusive_ws s =
  (* Rust split_inclusive(char::is_whitespace) *)
  let n = String.length s in
  let rec go i start acc =
    if i >= n then
      List.rev (if start < n then String.sub s start (n - start) :: acc else acc)
    else if
      s.[i] = ' ' || s.[i] = '\t' || s.[i] = '\n' || s.[i] = '\r'
    then go (i + 1) (i + 1) (String.sub s start (i + 1 - start) :: acc)
    else go (i + 1) start acc
  in
  go 0 0 []

let redact_url_token token =
  match str_find token "://" with
  | None -> token
  | Some scheme_end ->
      let suffix_start = ref (String.length token) in
      while
        !suffix_start > scheme_end + 3
        &&
        match token.[!suffix_start - 1] with
        | ' ' | '\t' | '\n' | '\r' | '.' | ',' | ';' | ':' | ')' | ']' ->
            true
        | _ -> false
      do
        decr suffix_start
      done;
      let body = String.sub token 0 !suffix_start in
      let suffix =
        String.sub token !suffix_start (String.length token - !suffix_start)
      in
      let scheme_prefix_end = scheme_end + 3 in
      let rest =
        String.sub body scheme_prefix_end
          (String.length body - scheme_prefix_end)
      in
      let authority_end =
        let rec find i =
          if i >= String.length rest then String.length body
          else if rest.[i] = '/' || rest.[i] = '?' || rest.[i] = '#' then
            scheme_prefix_end + i
          else find (i + 1)
        in
        find 0
      in
      let authority =
        String.sub body scheme_prefix_end (authority_end - scheme_prefix_end)
      in
      let authority =
        (* rsplit_once('@') *)
        let rec rfind i =
          if i < 0 then None
          else if authority.[i] = '@' then Some i
          else rfind (i - 1)
        in
        match rfind (String.length authority - 1) with
        | Some i ->
            String.sub authority (i + 1) (String.length authority - i - 1)
        | None -> authority
      in
      let path =
        String.sub body authority_end (String.length body - authority_end)
      in
      let path =
        let rec find i =
          if i >= String.length path then path
          else if path.[i] = '?' || path.[i] = '#' then String.sub path 0 i
          else find (i + 1)
        in
        find 0
      in
      String.sub body 0 scheme_prefix_end
      ^ authority ^ redact_url_path path ^ suffix

let redact_urls detail =
  split_inclusive_ws detail |> List.map redact_url_token |> String.concat ""

let redact_detail detail =
  let env_var_case =
    match str_split_once detail ": " with
    | None -> None
    | Some (server, value) ->
        List.find_map
          (fun prefix ->
            match str_strip_prefix value prefix with
            | None -> None
            | Some rest -> (
                match str_strip_suffix rest " is not set" with
                | None -> None
                | Some variable ->
                    let server = redact_urls (redact_identifier server) in
                    let variable =
                      if
                        variable <> ""
                        && ((variable.[0] >= 'a' && variable.[0] <= 'z')
                           || (variable.[0] >= 'A' && variable.[0] <= 'Z')
                           || variable.[0] = '_')
                        && String.for_all
                             (fun c ->
                               (c >= 'a' && c <= 'z')
                               || (c >= 'A' && c <= 'Z')
                               || (c >= '0' && c <= '9')
                               || c = '_')
                             variable
                      then redact_identifier variable
                      else "<redacted>"
                    in
                    Some
                      (Printf.sprintf "%s: %s%s is not set" server prefix
                         variable)))
          [ "env var "; "bearer " ^ "token" ^ " env var "; "header env var " ]
  in
  match env_var_case with
  | Some redacted -> redacted
  | None ->
      let lower = String.lowercase_ascii detail in
      let label =
        match str_split_once lower ":" with
        | Some (label, _) -> label
        | None -> lower
      in
      if str_contains label "env var" then redact_urls detail
      else if
        match str_split_once detail ": " with
        | Some (_, value) -> is_safe_presence_value value
        | None -> false
      then redact_urls detail
      else
        let secret_keys =
          [
            "openai_api_key"; "codex_api_key"; "codex_access_token";
            "authorization"; "bearer" ^ "_token"; "token"; "secret";
          ]
        in
        if List.exists (str_contains lower) secret_keys then
          match str_split_once detail ": " with
          | Some (name, _) -> name ^ ": <redacted>"
          | None -> "<redacted>"
        else redact_urls detail

(* ---- detail rows (doctor/output/detail.rs) ---- *)

type human_detail =
  | Detail_row of {
      label : string;
      value : string;
      expected : string option;
    }
  | Detail_continuation of string
  | Detail_bullet of string
  | Detail_remedy of string

type parsed_detail = { plabel : string; pvalue : string }

let parsed_details check =
  List.map
    (fun detail ->
      let detail = redact_detail detail in
      match str_split_once detail ": " with
      | Some (label, value) -> { plabel = label; pvalue = value }
      | None -> { plabel = ""; pvalue = detail })
    check.details

let detail_value check label =
  parsed_details check
  |> List.find_map (fun d -> if d.plabel = label then Some d.pvalue else None)

let parsed_value parsed label =
  List.find_map
    (fun d -> if d.plabel = label then Some d.pvalue else None)
    parsed

let is_falsy value =
  match String.lowercase_ascii (String.trim value) with
  | "" | "false" | "none" | "not set" | "unknown" | "missing" | "absent"
  | "no" | "—" | "-" ->
      true
  | _ -> false

let format_detail_bytes bytes =
  let kib = 1024.0 in
  let mib = kib *. 1024.0 in
  let gib = mib *. 1024.0 in
  let b = Int64.to_float bytes in
  if b >= gib then Printf.sprintf "%.2f GB" (b /. gib)
  else if b >= mib then Printf.sprintf "%.2f MB" (b /. mib)
  else if b >= kib then Printf.sprintf "%.2f KB" (b /. kib)
  else Printf.sprintf "%Ld B" bytes

let format_count count =
  let digits = Int64.to_string count in
  let n = String.length digits in
  let buf = Buffer.create (n + (n / 3)) in
  String.iteri
    (fun i c ->
      if i > 0 && (n - i) mod 3 = 0 then Buffer.add_char buf ',';
      Buffer.add_char buf c)
    digits;
  Buffer.contents buf

let rollout_files_and_bytes value =
  match str_split_once value " files, " with
  | None -> None
  | Some (files, rest) -> (
      match str_split_once rest " total bytes, " with
      | None -> None
      | Some (total, _) -> (
          match
            ( Int64.of_string_opt (String.trim files),
              Int64.of_string_opt (String.trim total) )
          with
          | Some f, Some t -> Some (f, t)
          | _ -> None))

let rollout_summary value =
  match str_split_once value " files, " with
  | None -> None
  | Some (files, rest) -> (
      match str_split_once rest " total bytes, " with
      | None -> None
      | Some (total, rest) -> (
          match str_split_once rest " average bytes" with
          | None -> None
          | Some (average, _) -> (
              match
                ( Int64.of_string_opt (String.trim files),
                  Int64.of_string_opt (String.trim total),
                  Int64.of_string_opt (String.trim average) )
              with
              | Some f, Some t, Some a ->
                  Some
                    (Printf.sprintf "%s files · %s (avg %s)" (format_count f)
                       (format_detail_bytes t) (format_detail_bytes a))
              | _ -> None)))

let display_label = function
  | "auth file" -> "auth.json path (file backend/fallback)"
  | "codex-linux-sandbox helper" -> "linux helper"
  | "optional reachability failed" -> "optional reachability"
  | "check for update on startup" -> "startup update check"
  | other -> other

let detail_row label value =
  Detail_row { label; value; expected = None }

let push_row_if_present out parsed source_label label =
  match parsed_value parsed source_label with
  | Some value -> out := !out @ [ detail_row label value ]
  | None -> ()

let ignored_inherited_detail =
  "ignored inherited package-manager launch env for cargo-built binary"

let push_remaining out parsed consumed_labels consumed_prefixes =
  List.iter
    (fun d ->
      if d.pvalue = ignored_inherited_detail then ()
      else if
        List.mem d.plabel consumed_labels
        || List.exists (str_starts_with d.plabel) consumed_prefixes
      then ()
      else if d.plabel = "" then out := !out @ [ Detail_bullet d.pvalue ]
      else out := !out @ [ detail_row (display_label d.plabel) d.pvalue ])
    parsed

let numbered_values parsed prefix =
  List.filter_map
    (fun d -> if str_starts_with d.plabel prefix then Some d.pvalue else None)
    parsed

let push_path_entries out options parsed prefix =
  let entries = numbered_values parsed prefix in
  if entries <> [] then (
    let total = List.length entries in
    let shown = if options.show_all then total else min total 3 in
    out :=
      !out
      @ [ detail_row (Printf.sprintf "PATH entries (%d)" total) (List.hd entries) ];
    out :=
      !out
      @ (entries
         |> List.filteri (fun i _ -> i >= 1 && i < shown)
         |> List.map (fun v -> Detail_continuation v));
    if shown < total then
      out := !out @ [ Detail_continuation "… (full list with --all)" ])

let list_items value =
  if is_falsy value then []
  else
    String.split_on_char ',' value
    |> List.map String.trim
    |> List.filter (fun item -> item <> "")

let push_list_row out options label items =
  let limit =
    if options.show_all then List.length items
    else min (List.length items) detail_list_limit
  in
  let value =
    items |> List.filteri (fun i _ -> i < limit) |> String.concat ", "
  in
  let value =
    if limit < List.length items then value ^ ", … (full list with --all)"
    else value
  in
  out := !out @ [ detail_row label value ]

let system_details parsed =
  let out = ref [] in
  List.iter
    (fun (source, label) -> push_row_if_present out parsed source label)
    [
      ("os", "os"); ("os language", "OS language"); ("LC_ALL", "LC_ALL");
      ("LC_CTYPE", "LC_CTYPE"); ("LANG", "LANG"); ("VISUAL", "VISUAL");
      ("EDITOR", "EDITOR"); ("PAGER", "PAGER"); ("GIT_PAGER", "GIT_PAGER");
      ("GH_PAGER", "GH_PAGER"); ("LESS", "LESS");
    ];
  push_remaining out parsed
    [
      "os"; "os type"; "os version"; "os language"; "LC_ALL"; "LC_CTYPE";
      "LANG"; "VISUAL"; "EDITOR"; "PAGER"; "GIT_PAGER"; "GH_PAGER"; "LESS";
    ]
    [];
  !out

let runtime_details parsed =
  let out = ref [] in
  List.iter
    (fun (source, label) -> push_row_if_present out parsed source label)
    [
      ("version", "version"); ("install method", "install method");
      ("commit", "commit"); ("current executable", "executable");
    ];
  push_remaining out parsed
    [ "version"; "platform"; "install method"; "commit"; "current executable" ]
    [];
  !out

let yes_no value = if value = "true" then "yes" else "no"

let install_details options parsed =
  let out = ref [] in
  push_row_if_present out parsed "install context" "context";
  if List.exists (fun d -> d.pvalue = ignored_inherited_detail) parsed then
    out := !out @ [ Detail_bullet ignored_inherited_detail ];
  let value_or label default =
    Option.value (parsed_value parsed label) ~default
  in
  let package_root = value_or "managed package root" "not set" in
  out :=
    !out
    @ [
        detail_row "managed by"
          (Printf.sprintf "npm: %s · bun: %s · pnpm: %s · Vite+: %s · \
                           package root %s"
             (yes_no (value_or "managed by npm" "false"))
             (yes_no (value_or "managed by bun" "false"))
             (yes_no (value_or "managed by pnpm" "false"))
             (yes_no (value_or "managed by Vite+" "false"))
             (if is_falsy package_root then "—" else package_root));
      ];
  push_path_entries out options parsed "PATH codex #";
  push_remaining out parsed
    [
      "current executable"; "install context"; "managed by npm";
      "managed by bun"; "managed by pnpm"; "managed by Vite+";
      "managed package root"; "PATH codex entries";
    ]
    [ "PATH codex #" ];
  !out

let git_details options parsed =
  let out = ref [] in
  List.iter
    (fun (source, label) -> push_row_if_present out parsed source label)
    [
      ("selected git", "selected git"); ("git version", "version");
      ("git exec path", "exec path"); ("repo detected", "repo detected");
      ("repo root", "repo root"); (".git entry", ".git entry");
      ("git branch", "branch"); ("core.fsmonitor", "core.fsmonitor");
    ];
  push_path_entries out options parsed "PATH git #";
  push_remaining out parsed
    [
      "selected git"; "PATH git entries"; "git version"; "git exec path";
      "git build options"; "repo detected"; "repo root"; ".git entry";
      "git branch"; "core.fsmonitor";
    ]
    [ "PATH git #" ];
  !out

let title_details parsed =
  let out = ref [] in
  List.iter
    (fun (source, label) -> push_row_if_present out parsed source label)
    [
      ("terminal title source", "title source");
      ("terminal title items", "title items");
      ("terminal title activity", "activity item");
      ("terminal title project source", "project source");
      ("terminal title project value", "project value");
    ];
  push_remaining out parsed
    [
      "terminal title source"; "terminal title items";
      "terminal title activity"; "terminal title project source";
      "terminal title project value";
    ]
    [];
  !out

let push_feature_flags out options parsed =
  let enabled_count =
    parsed_value parsed "feature flags enabled"
    |> Option.map int_of_string_opt
    |> Option.join
    |> Option.value ~default:0
  in
  let overrides =
    list_items
      (Option.value (parsed_value parsed "feature flag overrides")
         ~default:"none")
  in
  let hint =
    if (not options.show_all) && enabled_count > 0 then
      " (full list with --all)"
    else ""
  in
  out :=
    !out
    @ [
        detail_row "feature flags"
          (Printf.sprintf "%d enabled · %d overridden%s" enabled_count
             (List.length overrides) hint);
      ];
  if overrides <> [] then
    push_list_row out options "overrides"
      (List.map
         (fun item ->
           match str_split_once item "=" with
           | Some (name, _) -> name
           | None -> item)
         overrides);
  if options.show_all then
    let enabled =
      list_items
        (Option.value (parsed_value parsed "enabled feature flags")
           ~default:"none")
    in
    if enabled <> [] then push_list_row out options "enabled flags" enabled

let config_details options parsed =
  let out = ref [] in
  (match parsed_value parsed "model" with
  | Some model ->
      let value =
        match parsed_value parsed "model provider" with
        | Some provider -> model ^ " · " ^ provider
        | None -> model
      in
      out := !out @ [ detail_row "model" value ]
  | None -> ());
  List.iter
    (fun (source, label) -> push_row_if_present out parsed source label)
    [
      ("cwd", "cwd"); ("config.toml", "config.toml");
      ("config.toml parse", "config.toml parse");
      ("config.toml read", "config.toml read"); ("mcp servers", "MCP servers");
    ];
  push_feature_flags out options parsed;
  List.iter
    (fun d ->
      if d.plabel = "legacy feature flag" then
        out := !out @ [ detail_row "legacy alias" d.pvalue ])
    parsed;
  push_remaining out parsed
    [
      "CODEX_HOME"; "cwd"; "model"; "model provider"; "log dir";
      "sqlite home"; "mcp servers"; "feature flags enabled";
      "enabled feature flags"; "feature flag overrides";
      "legacy feature flag"; "config.toml"; "config.toml parse";
      "config.toml read";
    ]
    [];
  !out

let push_database_row out parsed label =
  match parsed_value parsed label with
  | None -> ()
  | Some path ->
      let value =
        match parsed_value parsed (label ^ " integrity") with
        | Some integrity -> path ^ " · integrity " ^ integrity
        | None -> path
      in
      out := !out @ [ detail_row label value ]

let state_details parsed =
  let out = ref [] in
  List.iter
    (fun (source, label) -> push_row_if_present out parsed source label)
    [
      ("CODEX_HOME", "CODEX_HOME"); ("log dir", "log dir");
      ("sqlite home", "sqlite home");
    ];
  List.iter (push_database_row out parsed)
    [ "state DB"; "log DB"; "goals DB"; "memories DB" ];
  List.iter
    (fun (source, label) ->
      match parsed_value parsed source with
      | Some value ->
          out :=
            !out
            @ [
                detail_row label
                  (Option.value (rollout_summary value) ~default:value);
              ]
      | None -> ())
    [
      ("active rollout files", "active rollouts");
      ("archived rollout files", "archived rollouts");
    ];
  push_remaining out parsed
    [
      "CODEX_HOME"; "log dir"; "sqlite home"; "state DB"; "log DB";
      "goals DB"; "state DB integrity"; "log DB integrity";
      "goals DB integrity"; "memories DB"; "memories DB integrity";
      "active rollout files"; "archived rollout files";
    ]
    [];
  !out

let generic_details parsed =
  List.map
    (fun d ->
      if d.plabel = "" then Detail_bullet d.pvalue
      else detail_row (display_label d.plabel) d.pvalue)
    parsed

let middle_truncate value max_chars =
  let chars = utf8_chars value in
  if List.length chars <= max_chars then value
  else
    let head_len = max_chars / 2 in
    let tail_len = max 0 (max_chars - head_len - 1) in
    let head =
      chars |> List.filteri (fun i _ -> i < head_len) |> String.concat ""
    in
    let tail =
      chars
      |> List.filteri (fun i _ -> i >= List.length chars - tail_len)
      |> String.concat ""
    in
    head ^ "…" ^ tail

let home_shortened_path path =
  match Sys.getenv_opt "HOME" with
  | None -> path
  | Some home ->
      if path = home then "~"
      else
        match str_strip_prefix path (home ^ "/") with
        | Some tail -> "~/" ^ tail
        | None -> path

let shorten_path_prefix value =
  let path, suffix =
    match str_split_once value " (" with
    | Some (path, suffix) -> (path, " (" ^ suffix)
    | None -> (value, "")
  in
  middle_truncate (home_shortened_path path) detail_path_limit ^ suffix

let looks_like_path value =
  str_starts_with value "/" || str_starts_with value "~/"
  || str_starts_with value "./" || str_starts_with value "../"

let humanize_timestamp value =
  if String.length value < 17 || not (str_ends_with value "Z") then None
  else
    match str_split_once value "T" with
    | Some (date, time) when String.length time >= 5 ->
        Some (date ^ " " ^ String.sub time 0 5 ^ " UTC")
    | _ -> None

let humanize_value value =
  if looks_like_path value then shorten_path_prefix value
  else
    match humanize_timestamp value with Some ts -> ts | None -> value

let issue_expected_for_label check label =
  List.find_map
    (fun issue ->
      if
        List.exists
          (fun field -> display_label field = label || field = label)
          issue.fields
      then issue.expected
      else None)
    check.issues

let detail_lines options check =
  let parsed = parsed_details check in
  let details =
    match check.category with
    | "system" -> system_details parsed
    | "runtime" -> runtime_details parsed
    | "install" -> install_details options parsed
    | "git" -> git_details options parsed
    | "title" -> title_details parsed
    | "config" -> config_details options parsed
    | "state" -> state_details parsed
    | _ -> generic_details parsed
  in
  let details =
    List.map
      (fun detail ->
        let detail =
          match detail with
          | Detail_row { label; value; expected } ->
              let expected =
                match expected with
                | Some _ -> expected
                | None -> issue_expected_for_label check label
              in
              Detail_row { label; value; expected }
          | other -> other
        in
        match detail with
        | Detail_row { label; value; expected } ->
            Detail_row { label; value = humanize_value value; expected }
        | Detail_continuation value ->
            Detail_continuation (humanize_value value)
        | Detail_bullet value -> Detail_bullet (humanize_value value)
        | Detail_remedy value -> Detail_remedy value)
      details
  in
  let remedies =
    let seen = ref [] in
    List.filter_map
      (fun issue ->
        match issue.remedy with
        | Some remedy when not (List.mem remedy !seen) ->
            seen := remedy :: !seen;
            Some (Detail_remedy remedy)
        | _ -> None)
      check.issues
  in
  details @ remedies

(* ---- highlighting (output.rs, color only) ---- *)

let looks_copyable text =
  List.exists (str_starts_with text)
    [ "http://"; "https://"; "wss://"; "~/"; "/"; "./"; "../" ]

let split_token_punctuation token =
  let trimmed_len = ref (String.length token) in
  while
    !trimmed_len > 0
    &&
    match token.[!trimmed_len - 1] with
    | ' ' | '\t' | '\n' | '\r' -> true
    | _ -> false
  do
    decr trimmed_len
  done;
  let trimmed = String.sub token 0 !trimmed_len in
  let suffix =
    String.sub token !trimmed_len (String.length token - !trimmed_len)
  in
  let bare_len = ref (String.length trimmed) in
  while
    !bare_len > 0
    &&
    match trimmed.[!bare_len - 1] with
    | ',' | '.' | ':' | ';' | ')' -> true
    | _ -> false
  do
    decr bare_len
  done;
  ( String.sub trimmed 0 !bare_len,
    String.sub trimmed !bare_len (String.length trimmed - !bare_len),
    suffix )

let highlight_plain_text options status text =
  split_inclusive_ws text
  |> List.map (fun token ->
         let bare, punctuation, suffix = split_token_punctuation token in
         let highlighted =
           if status = D_fail && looks_copyable bare then
             style_red options bare
           else if str_starts_with bare "--" || looks_copyable bare then
             style_cyan options bare
           else bare
         in
         highlighted ^ punctuation ^ suffix)
  |> String.concat ""

let highlight_actions options status text =
  if not options.color_enabled then text
  else
    let parts = String.split_on_char '`' text in
    match parts with
    | [] -> text
    | first :: rest ->
        let buf = Buffer.create (String.length text + 32) in
        Buffer.add_string buf (highlight_plain_text options status first);
        List.iteri
          (fun i part ->
            if i mod 2 = 0 then
              Buffer.add_string buf
                (if status = D_fail && looks_copyable part then
                   style_red options part
                 else style_cyan options part)
            else
              Buffer.add_string buf (highlight_plain_text options status part))
          rest;
        Buffer.contents buf

let style_description options status description =
  let highlighted = highlight_actions options status description in
  match status with
  | D_ok | D_idle -> owo_dim options highlighted
  | D_update -> style_amber options highlighted
  | D_note | D_warning | D_fail -> highlighted

let style_detail_bare_token options status bare =
  if bare = "" then ""
  else if bare = "<redacted>" then
    color256 244 options (owo_italic options bare)
  else if str_contains bare "(missing)" || is_falsy bare then
    color256 240 options bare
  else
    match str_split_once bare ":" with
    | Some (label, value) when is_falsy value ->
        label ^ ":" ^ color256 240 options value
    | _ ->
        if bare = "ok" then style_green options bare
        else if status = D_fail && looks_copyable bare then
          style_red options bare
        else if str_starts_with bare "--" || looks_copyable bare then
          style_cyan options bare
        else if
          List.mem bare [ "B"; "KB"; "MB"; "GB"; "TB"; "files"; "file" ]
        then owo_dim options bare
        else bare

let style_detail_text options status text =
  if not options.color_enabled then text
  else
    let plain part =
      split_inclusive_ws part
      |> List.map (fun token ->
             let bare, punctuation, suffix = split_token_punctuation token in
             style_detail_bare_token options status bare ^ punctuation ^ suffix)
      |> String.concat ""
    in
    match String.split_on_char '`' text with
    | [] -> text
    | first :: rest ->
        let buf = Buffer.create (String.length text + 32) in
        Buffer.add_string buf (plain first);
        List.iteri
          (fun i part ->
            if i mod 2 = 0 then
              Buffer.add_string buf
                (if status = D_fail && looks_copyable part then
                   style_red options part
                 else style_cyan options part)
            else Buffer.add_string buf (plain part))
          rest;
        Buffer.contents buf

(* ---- notes + display summaries (output.rs) ---- *)

type doctor_note = {
  note_status : display_status;
  note_name : string;
  note_summary : string;
}

let find_check report category =
  List.find_opt (fun c -> c.category = category) report.checks

let issue_summary check =
  match check.issues with
  | [] -> check.summary
  | [ issue ] -> issue.cause
  | issues ->
      Printf.sprintf "%d issues - %s" (List.length issues)
        (issues
         |> List.filteri (fun i _ -> i < 2)
         |> List.map (fun i -> i.cause)
         |> String.concat "; ")

let update_note report check =
  match detail_value check "latest version status" with
  | Some status when str_contains status "newer version is available" ->
      let latest =
        match detail_value check "latest version" with
        | Some v -> v
        | None ->
            Option.value (detail_value check "cached latest version")
              ~default:"newer version"
      in
      let parenthetical = "current " ^ report.codex_version in
      let parenthetical =
        match detail_value check "dismissed version" with
        | Some dismissed when not (is_falsy dismissed) ->
            parenthetical ^ ", dismissed " ^ dismissed
        | _ -> parenthetical
      in
      Some
        {
          note_status = D_update;
          note_name = "updates";
          note_summary =
            Printf.sprintf "%s available (%s)" latest parenthetical;
        }
  | _ -> None

let desktop_update_note check =
  match
    ( detail_value check "desktop update status",
      detail_value check "desktop latest build" )
  with
  | Some "ready to install", Some build ->
      Some
        {
          note_status = D_update;
          note_name = "desktop";
          note_summary =
            Printf.sprintf "build %s available (ready to install)" build;
        }
  | Some "available", Some build ->
      Some
        {
          note_status = D_update;
          note_name = "desktop";
          note_summary = Printf.sprintf "build %s available" build;
        }
  | _ -> None

let rollout_note check =
  match detail_value check "active rollout files" with
  | None -> None
  | Some active -> (
      match rollout_files_and_bytes active with
      | None -> None
      | Some (files, bytes) ->
          if files < 1000L && bytes < 1073741824L then None
          else
            Some
              {
                note_status = D_warning;
                note_name = "rollouts";
                note_summary =
                  Printf.sprintf "%s active files · %s on disk"
                    (format_count files) (format_detail_bytes bytes);
              })

let sandbox_note check =
  match
    ( detail_value check "filesystem sandbox",
      detail_value check "network sandbox" )
  with
  | Some filesystem, Some network ->
      if filesystem = "restricted" && network = "restricted" then None
      else
        Some
          {
            note_status = D_warning;
            note_name = "sandbox";
            note_summary =
              Printf.sprintf "filesystem %s · network %s" filesystem network;
          }
  | _ -> None

let actionable_note_summary check =
  if check.issues <> [] then issue_summary check
  else
    match check.remediation with
    | Some remediation -> check.summary ^ " - " ^ remediation
    | None -> check.summary

let non_ok_notes report =
  report.checks
  |> List.filter (fun c -> c.status = Warning || c.status = Fail)
  |> List.map (fun c ->
         {
           note_status = display_status_of_check c;
           note_name = c.category;
           note_summary = actionable_note_summary c;
         })

let auth_reachability_note report =
  match (find_check report "websocket", find_check report "reachability") with
  | Some websocket, Some reachability -> (
      match
        ( detail_value websocket "auth mode",
          detail_value reachability "reachability mode" )
      with
      | Some auth_mode, Some reachability_mode ->
          let auth_lower = String.lowercase_ascii auth_mode in
          let reach_lower = String.lowercase_ascii reachability_mode in
          if
            str_contains auth_lower "chatgpt"
            && str_contains reach_lower "api key"
          then
            Some
              {
                note_status = D_warning;
                note_name = "auth";
                note_summary =
                  "mixed auth signals: ChatGPT login plus API key env var; \
                   HTTP reachability uses API-key mode";
              }
          else None
      | _ -> None)
  | _ -> None

let notes_for_report report =
  let notes = ref [] in
  let push_opt = function Some note -> notes := !notes @ [ note ] | None -> () in
  (match find_check report "updates" with
  | Some check ->
      push_opt (update_note report check);
      push_opt (desktop_update_note check)
  | None -> ());
  (match find_check report "state" with
  | Some check -> push_opt (rollout_note check)
  | None -> ());
  (match find_check report "sandbox" with
  | Some check -> push_opt (sandbox_note check)
  | None -> ());
  notes := !notes @ non_ok_notes report;
  push_opt (auth_reachability_note report);
  !notes

let display_summary options check =
  let value label = detail_value check label in
  match check.category with
  | "system" -> Option.value (value "os language") ~default:check.summary
  | "runtime" ->
      if
        match value "current executable" with
        | Some path -> str_contains path "/target/debug/"
        | None -> false
      then "local debug build"
      else Option.value (value "install method") ~default:check.summary
  | "install" when check.status = Ok_status -> "consistent"
  | "search" -> (
      match
        ( value "search command readiness",
          value "search provider",
          value "search command" )
      with
      | Some readiness, Some provider, Some command
        when check.status = Ok_status ->
          Printf.sprintf "%s (%s, `%s`)" readiness provider command
      | _ -> check.summary)
  | "terminal" ->
      let parts = ref [] in
      (match value "terminal" with
      | Some terminal ->
          parts :=
            !parts
            @ [
                (match value "terminal version" with
                | Some version -> terminal ^ " " ^ version
                | None -> terminal);
              ]
      | None -> ());
      (match value "multiplexer" with
      | Some m -> parts := !parts @ [ m ]
      | None -> ());
      (match value "TERM" with
      | Some term -> parts := !parts @ [ "TERM=" ^ term ]
      | None -> ());
      if !parts = [] then check.summary else String.concat " · " !parts
  | "title" -> (
      match (value "terminal title source", value "terminal title project value") with
      | Some source, Some project ->
          let separator = if options.ascii then " | " else " · " in
          source ^ separator ^ "project " ^ project
      | Some source, None -> source
      | _ -> check.summary)
  | "state" ->
      let databases_ok =
        List.for_all
          (fun label -> value label = Some "ok")
          [
            "state DB integrity"; "log DB integrity"; "goals DB integrity";
            "memories DB integrity";
          ]
      in
      if check.status = Ok_status && databases_ok then "databases healthy"
      else check.summary
  | "config" when check.status = Ok_status -> "loaded"
  | "mcp" -> (
      match value "configured servers" with
      | None -> check.summary
      | Some count ->
          let disabled =
            Option.value (value "disabled servers") ~default:"0"
          in
          let transports =
            check.details
            |> List.filter_map (fun detail ->
                   match str_split_once detail " servers: " with
                   | Some (transport, count)
                     when transport <> "configured"
                          && transport <> "disabled" ->
                       Some (count ^ " " ^ transport)
                   | _ -> None)
          in
          if transports = [] then
            Printf.sprintf "%s servers · %s disabled" count disabled
          else
            Printf.sprintf "%s server (%s) · %s disabled" count
              (String.concat ", " transports) disabled)
  | "sandbox" -> (
      match
        ( value "approval policy",
          value "filesystem sandbox",
          value "network sandbox" )
      with
      | Some approval, Some filesystem, Some network ->
          Printf.sprintf "%s fs + %s network · approval %s" filesystem
            network approval
      | _ -> check.summary)
  | "network" -> (
      match value "proxy env vars" with
      | Some "none" -> "no proxy env vars"
      | Some _ -> "proxy env vars present"
      | None -> check.summary)
  | "websocket" -> (
      let status =
        match value "handshake result" with
        | Some s -> Some s
        | None -> value "handshake status"
      in
      let timeout =
        Option.map
          (fun v ->
            str_replace_all (str_replace_all v "000 ms" "s") " ms" "ms")
          (value "connect timeout")
      in
      match (status, timeout) with
      | Some status, Some timeout ->
          Printf.sprintf "connected (%s) · %s timeout" status timeout
      | _ -> check.summary)
  | "app-server" -> (
      match (value "status", value "mode") with
      | Some status, Some mode -> Printf.sprintf "%s (%s mode)" status mode
      | _ -> check.summary)
  | _ -> check.summary

let row_description options check =
  if (check.status = Warning || check.status = Fail) && check.issues <> []
  then issue_summary check
  else if check.status = Warning || check.status = Fail then
    match check.remediation with
    | Some remediation ->
        let dash = if options.ascii then " - " else " — " in
        check.summary ^ dash ^ remediation
    | None -> display_summary options check
  else display_summary options check

let check_row ~ascii check description =
  let options =
    { show_details = false; show_all = false; ascii; color_enabled = false }
  in
  let status = display_status_of_check check in
  Printf.sprintf "  %s%s %s" (status_marker_slot options status)
    (pad_right name_width check.category)
    (style_description options status description)

let count_status checks status =
  List.length (List.filter (fun c -> c.status = status) checks)

type status_counts = {
  count_ok : int;
  count_idle : int;
  count_notes : int;
  count_warning : int;
  count_fail : int;
}

let status_counts report notes =
  List.fold_left
    (fun counts check ->
      match display_status_of_check check with
      | D_ok -> { counts with count_ok = counts.count_ok + 1 }
      | D_idle -> { counts with count_idle = counts.count_idle + 1 }
      | D_warning -> { counts with count_warning = counts.count_warning + 1 }
      | D_fail -> { counts with count_fail = counts.count_fail + 1 }
      | D_update | D_note -> counts)
    {
      count_ok = 0;
      count_idle = 0;
      count_notes = notes;
      count_warning = 0;
      count_fail = 0;
    }
    report.checks

let count_label options count label status =
  let count = owo_dim options (string_of_int count) in
  let label =
    match status with
    | D_ok -> style_green options label
    | D_update -> style_amber options label
    | D_note | D_warning -> style_orange options label
    | D_fail -> style_red options label
    | D_idle -> owo_dim options label
  in
  count ^ " " ^ label

let summary_line_opts options report =
  let notes = notes_for_report report in
  let counts = status_counts report (List.length notes) in
  let sep = owo_dim options (if options.ascii then " | " else " · ") in
  let parts = ref [ count_label options counts.count_ok "ok" D_ok ] in
  if counts.count_idle > 0 then
    parts := !parts @ [ count_label options counts.count_idle "idle" D_idle ];
  if counts.count_notes > 0 then
    parts :=
      !parts @ [ count_label options counts.count_notes "notes" D_note ];
  parts :=
    !parts
    @ [
        count_label options counts.count_warning "warn" D_warning;
        count_label options counts.count_fail "fail" D_fail;
      ];
  String.concat sep !parts
  ^ " "
  ^ styled_overall_status options
      (overall_status_label report.overall_status)
      report.overall_status

let summary_line ~ascii report =
  summary_line_opts
    { show_details = false; show_all = false; ascii; color_enabled = false }
    report

let header_suffix report ~platform =
  let version = "v" ^ report.codex_version in
  let platform =
    match platform with
    | Some _ -> platform
    | None -> (
        match find_check report "runtime" with
        | Some check -> detail_value check "platform"
        | None -> None)
  in
  match platform with Some p -> version ^ " · " ^ p | None -> version

let footer_lines options =
  if options.show_details then
    [
      Printf.sprintf "%s %s %s %s" (style_cyan options "--summary")
        (pad_right 24 (owo_dim options "compact output"))
        (style_cyan options "--all")
        (owo_dim options "expand truncated lists");
      Printf.sprintf "%s %s" (style_cyan options "--json")
        (owo_dim options "redacted report");
    ]
  else
    [
      owo_dim options
        "Run codex doctor without --summary for detailed diagnostics.";
      Printf.sprintf "%s %s %s %s" (style_cyan options "--all")
        (pad_right 28 (owo_dim options "expand truncated lists"))
        (style_cyan options "--json")
        (owo_dim options "redacted report");
    ]

let footer ~show_details =
  footer_lines
    { show_details; show_all = false; ascii = false; color_enabled = false }
  |> String.concat "\n"

let style_note_summary options note =
  if note.note_status <> D_update then
    style_description options note.note_status note.note_summary
  else if not options.color_enabled then note.note_summary
  else
    match str_split_once note.note_summary " available" with
    | None -> style_amber options note.note_summary
    | Some (version, rest) -> (
        match str_split_once rest " (" with
        | None ->
            style_amber options (version ^ " available")
            ^ style_amber options rest
        | Some (action, parenthetical) ->
            style_amber options (version ^ " available")
            ^ style_amber options action
            ^ " "
            ^ owo_dim options ("(" ^ parenthetical))

let write_detail_line options status detail =
  match detail with
  | Detail_row { label; value; expected } ->
      let is_issue = expected <> None in
      let label = pad_right detail_label_width label in
      let value =
        match expected with
        | Some expected ->
            style_detail_text options status value
            ^ " "
            ^ owo_dim options ("(expected " ^ expected ^ ")")
        | None -> style_detail_text options status value
      in
      Printf.sprintf "    %s %s %s"
        (if is_issue then
           style_orange options (if options.ascii then ">" else "▸")
         else " ")
        (detail_label_style options label)
        value
  | Detail_continuation value ->
      Printf.sprintf "      %s %s"
        (detail_label_style options (String.make detail_label_width ' '))
        (style_detail_text options status value)
  | Detail_bullet value ->
      Printf.sprintf "    %s %s"
        (very_dim options (if options.ascii then "-" else "·"))
        (owo_dim options (highlight_actions options status value))
  | Detail_remedy value ->
      Printf.sprintf "    %s %s"
        (style_orange options (if options.ascii then "->" else "→"))
        (highlight_actions options status value)

let checks_for_group report keys =
  List.concat_map
    (fun key -> List.filter (fun c -> c.category = key) report.checks)
    keys

let render_human_report_opts options report =
  let buf = Buffer.create 4096 in
  let add s = Buffer.add_string buf s in
  add
    (Printf.sprintf "%s %s\n\n" (owo_bold options "Codex Doctor")
       (owo_dim options (header_suffix report ~platform:None)));
  let notes = notes_for_report report in
  if notes <> [] then (
    add (owo_bold options "Notes" ^ "\n");
    List.iter
      (fun note ->
        add
          (Printf.sprintf "   %s%s %s\n"
             (status_marker_slot options note.note_status)
             (pad_right name_width note.note_name)
             (style_note_summary options note)))
      notes;
    add (owo_dim options (separator ~ascii:options.ascii) ^ "\n\n"));
  let wrote_group = ref false in
  List.iter
    (fun (title, keys) ->
      let group_checks = checks_for_group report keys in
      if group_checks <> [] then (
        if !wrote_group then add "\n";
        wrote_group := true;
        add (owo_bold options title ^ "\n");
        List.iter
          (fun check ->
            let status = display_status_of_check check in
            add
              (Printf.sprintf "  %s%s %s\n"
                 (status_marker_slot options status)
                 (pad_right name_width check.category)
                 (style_description options status
                    (row_description options check)));
            if options.show_details then
              List.iter
                (fun detail ->
                  add (write_detail_line options status detail ^ "\n"))
                (detail_lines options check))
          group_checks))
    groups;
  add ("\n" ^ owo_dim options (separator ~ascii:options.ascii) ^ "\n");
  add (summary_line_opts options report ^ "\n\n");
  List.iter (fun line -> add (line ^ "\n")) (footer_lines options);
  Buffer.contents buf

let render_human_report ~ascii ~show_details report =
  render_human_report_opts
    { show_details; show_all = false; ascii; color_enabled = false }
    report

(* ---- redacted JSON report (doctor.rs JsonDoctorReport, pretty) ---- *)

(* structured_json_details: redacted "label: value" lines become a
   BTreeMap (keys sorted); repeated keys collect into arrays; lines
   without ": " (or with an empty key) stay as notes.  Editor/pager
   values collapse to "set". *)
let json_detail_value key value =
  if
    List.mem key [ "VISUAL"; "EDITOR"; "PAGER"; "GIT_PAGER"; "GH_PAGER"; "LESS" ]
    && String.lowercase_ascii value <> "not set"
  then "set"
  else value

let structured_details details =
  let map = ref [] and notes = ref [] in
  List.iter
    (fun detail ->
      let redacted = redact_detail detail in
      match str_split_once redacted ": " with
      | Some (key, value) ->
          let key = String.trim key in
          if key = "" then notes := !notes @ [ redacted ]
          else
            let value = json_detail_value key value in
            map :=
              (match List.assoc_opt key !map with
              | None -> (key, [ value ]) :: !map
              | Some vs ->
                  (key, vs @ [ value ]) :: List.remove_assoc key !map)
      | None -> notes := !notes @ [ redacted ])
    details;
  (List.sort (fun (a, _) (b, _) -> compare a b) !map, !notes)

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
      | '\b' -> Buffer.add_string buf "\\b"
      | '\012' -> Buffer.add_string buf "\\f"
      | c when Char.code c < 0x20 ->
          Buffer.add_string buf (Printf.sprintf "\\u%04x" (Char.code c))
      | c -> Buffer.add_char buf c)
    s;
  Buffer.contents buf

let json_string s = "\"" ^ json_escape s ^ "\""

(* serde_json::to_string_pretty: 2-space indent. *)
type json_value =
  | J_string of string
  | J_int of int
  | J_null
  | J_array of json_value list
  | J_object of (string * json_value) list

let rec json_pretty indent = function
  | J_string s -> json_string s
  | J_int i -> string_of_int i
  | J_null -> "null"
  | J_array [] -> "[]"
  | J_array items ->
      let inner = indent ^ "  " in
      "[\n"
      ^ String.concat ",\n"
          (List.map (fun item -> inner ^ json_pretty inner item) items)
      ^ "\n" ^ indent ^ "]"
  | J_object [] -> "{}"
  | J_object fields ->
      let inner = indent ^ "  " in
      "{\n"
      ^ String.concat ",\n"
          (List.map
             (fun (key, value) ->
               inner ^ json_string key ^ ": " ^ json_pretty inner value)
             fields)
      ^ "\n" ^ indent ^ "}"

let redacted_json_issue issue =
  let opt = function
    | Some value -> J_string (redact_detail value)
    | None -> J_null
  in
  J_object
    [
      ("severity", J_string (check_status_name issue.severity));
      ("cause", J_string (redact_detail issue.cause));
      ("measured", opt issue.measured);
      ("expected", opt issue.expected);
      ("remedy", opt issue.remedy);
      ( "fields",
        J_array (List.map (fun f -> J_string (redact_detail f)) issue.fields)
      );
    ]

let redacted_json_check check =
  let details, notes = structured_details check.details in
  let fields =
    [
      ("id", J_string check.id);
      ("category", J_string check.category);
      ("status", J_string (check_status_name check.status));
      ("summary", J_string check.summary);
      ( "details",
        J_object
          (List.map
             (fun (key, values) ->
               ( key,
                 match values with
                 | [ value ] -> J_string value
                 | _ -> J_array (List.map (fun v -> J_string v) values) ))
             details) );
    ]
  in
  let fields =
    if check.issues = [] then fields
    else fields @ [ ("issues", J_array (List.map redacted_json_issue check.issues)) ]
  in
  let fields =
    if notes = [] then fields
    else fields @ [ ("notes", J_array (List.map (fun n -> J_string n) notes)) ]
  in
  J_object
    (fields
    @ [
        ( "remediation",
          match check.remediation with
          | Some r -> J_string (redact_detail r)
          | None -> J_null );
        ("durationMs", J_int check.duration_ms);
      ])

let check_to_json c = json_pretty "" (redacted_json_check c)

(* checks keyed by id (BTreeMap: sorted by id; later duplicates win). *)
let report_to_json report =
  let checks =
    List.fold_left
      (fun acc check ->
        (check.id, redacted_json_check check) :: List.remove_assoc check.id acc)
      [] report.checks
    |> List.sort (fun (a, _) (b, _) -> compare a b)
  in
  json_pretty ""
    (J_object
       [
         ("schemaVersion", J_int report.schema_version);
         ("generatedAt", J_string report.generated_at);
         ("overallStatus", J_string (check_status_name report.overall_status));
         ("codexVersion", J_string report.codex_version);
         ("checks", J_object checks);
       ])

(* ---- local check producers (no network): doctor.rs terminal_env
   check subset, state.paths, network.environment, runtime search.
   Live probes (provider HTTP/WebSocket, auth, sandbox helpers,
   thread inventory, updates) remain integrator wiring. ---- *)

let env_opt name = Sys.getenv_opt name

let is_non_utf8_locale locale =
  let lower = String.lowercase_ascii locale in
  not
    (let contains needle =
       let n = String.length needle and h = String.length lower in
       let rec go i = i + n <= h && (String.sub lower i n = needle || go (i + 1)) in
       go 0
     in
     contains "utf-8" || contains "utf8")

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
  (* state_check reduced to CODEX_HOME when no DB table is supplied;
     full form is state_check_from_inputs in the precision layer. *)
  let readiness =
    match Unix.stat codex_home with
    | st ->
        let kind =
          match st.Unix.st_kind with
          | Unix.S_DIR -> "dir"
          | Unix.S_REG -> "file"
          | _ -> "other"
        in
        Printf.sprintf "CODEX_HOME: %s (%s)" codex_home kind
    | exception Unix.Unix_error (Unix.ENOENT, _, _) ->
        Printf.sprintf "CODEX_HOME: %s (missing)" codex_home
    | exception Unix.Unix_error (err, _, _) ->
        Printf.sprintf "CODEX_HOME: %s (%s)" codex_home
          (Unix.error_message err)
  in
  with_details
    (check ~id:"state.paths" ~category:"state" ~status:Ok_status
       ~summary:"state paths and databases are inspectable")
    [ readiness ]

let network_env_check () =
  let present =
    List.filter
      (fun name ->
        match Sys.getenv_opt name with Some v -> v <> "" | None -> false)
      proxy_env_vars
  in
  let details =
    if present = [] then [ "proxy env vars: none" ]
    else [ "proxy env vars present: " ^ String.concat ", " present ]
  in
  let status = ref Ok_status in
  let summary = ref "network-related environment looks readable" in
  let details = ref details in
  List.iter
    (fun name ->
      match Sys.getenv_opt name with
      | None -> ()
      | Some raw -> (
          match Unix.stat raw with
          | st when st.Unix.st_kind = Unix.S_REG ->
              details := !details @ [ Printf.sprintf "%s: readable file %s" name raw ]
          | _ ->
              status := Warning;
              summary := "custom CA env var does not point at a file";
              details := !details @ [ Printf.sprintf "%s: not a file %s" name raw ]
          | exception Unix.Unix_error (err, _, _) ->
              status := Warning;
              summary := "custom CA env var points at an unreadable path";
              details :=
                !details
                @ [
                    Printf.sprintf "%s: %s (%s)" name raw
                      (Unix.error_message err);
                  ]))
    [ "CODEX_CA_CERTIFICATE"; "SSL_CERT_FILE" ];
  with_details
    (check ~id:"network.env" ~category:"network" ~status:!status
       ~summary:!summary)
    !details

let find_on_path program =
  match env_opt "PATH" with
  | None -> None
  | Some path ->
      String.split_on_char ':' path
      |> List.find_map (fun dir ->
             let candidate = Filename.concat dir program in
             match Unix.stat candidate with
             | st
               when st.Unix.st_kind = Unix.S_REG
                    && st.Unix.st_perm land 0o111 <> 0 ->
                 Some candidate
             | _ -> None
             | exception Unix.Unix_error _ -> None)

let runtime_search_check () =
  (* search_check with the system provider (rg from PATH); the
     bundled-provider variant is search_check_from_inputs below. *)
  match find_on_path "rg" with
  | Some path ->
      with_details
        (check ~id:"runtime.search" ~category:"search" ~status:Ok_status
           ~summary:
             "search command found (system); execution not verified")
        [
          "search command: rg";
          "search provider: system";
          "search command path: " ^ path;
          "search command readiness: found; execution not verified";
        ]
  | None ->
      with_remediation
        (with_details
           (check ~id:"runtime.search" ~category:"search" ~status:Warning
              ~summary:"search command could not be verified")
           [
             "search command: rg";
             "search provider: system";
             "search command readiness: cannot find binary path";
           ])
        "Install ripgrep or repair the bundled Codex package."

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

(* build_report order (doctor.rs): pre-config, disk, config-ok join
   set, desktop last.  Ids/categories as constructed upstream. *)
let full_known_checks =
  [
    ("system.environment", "system");
    ("security.endpoint", "security");
    ("installation", "install");
    ("runtime.provenance", "runtime");
    ("runtime.search", "search");
    ("system.disk", "disk");
    ("config.load", "config");
    ("auth.credentials", "auth");
    ("updates.status", "updates");
    ("network.env", "network");
    ("network.websocket_reachability", "websocket");
    ("mcp.config", "mcp");
    ("sandbox.helpers", "sandbox");
    ("sandbox.filesystem_paths", "sandbox");
    ("terminal.env", "terminal");
    ("git.environment", "git");
    ("terminal.title", "title");
    ("state.paths", "state");
    ("state.rollout_db_parity", "threads");
    ("app_server.status", "app-server");
    ("network.provider_reachability", "reachability");
    ("desktop.app.version", "desktop");
    ("desktop.app_server.handshake", "desktop");
  ]



(* ---- disk.rs ---- *)

let gib_bytes = Int64.mul 1024L (Int64.mul 1024L 1024L)
let disk_fail_threshold = gib_bytes
let disk_warning_threshold = Int64.mul 5L gib_bytes

let format_capacity bytes =
  let b = Int64.to_float bytes in
  let gib = Int64.to_float gib_bytes in
  if b >= gib then Printf.sprintf "%.1f GiB" (b /. gib)
  else Printf.sprintf "%.1f MiB" (b /. (1024.0 *. 1024.0))

(* measures: (label, available bytes or io error-kind name) for
   CODEX_HOME/worktree (disk.rs check_with_paths: the measured error
   kind is reported verbatim, e.g. PermissionDenied). *)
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
        | Ok bytes ->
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
                  remedy =
                    Some
                      "Free disk space or move the worktree to a larger \
                       volume.";
                  fields = [ label ^ " available" ];
                }
                :: !issues);
            details @ [ label ^ " available: " ^ format_capacity bytes ]
        | Error kind ->
            status := worst_status !status Warning;
            issues :=
              {
                (issue Warning
                   (Printf.sprintf "disk space for %s could not be checked"
                      label))
                with
                measured = Some kind;
                expected = Some "readable filesystem capacity";
                remedy =
                  Some "Check filesystem access and available disk space.";
                fields = [ label ^ " available" ];
              }
              :: !issues;
            details
            @ [ label ^ " available: unavailable (" ^ kind ^ ")" ])
      details measures
  in
  let summary =
    match (!status, !lowest) with
    | Fail, Some bytes ->
        Printf.sprintf "critically low disk space (%s)" (format_capacity bytes)
    | Warning, Some bytes when bytes < disk_warning_threshold ->
        Printf.sprintf "low disk space (%s)" (format_capacity bytes)
    | Warning, _ -> "disk capacity could not be fully verified"
    | Ok_status, Some bytes ->
        Printf.sprintf "sufficient free disk space (%s)" (format_capacity bytes)
    | Ok_status, None | Fail, None -> "disk capacity could not be verified"
  in
  with_issues
    (with_details
       (check ~id:"system.disk" ~category:"disk" ~status:!status ~summary)
       details)
    (List.rev !issues)

(* disk.rs check_with_paths: home is absolutized first (a relative
   nonexistent home therefore measures the current directory), each
   path is measured at its first existing directory ancestor, and a
   path with no such ancestor is NotFound.  [measure] is the
   available_space seam: bytes or io error-kind name. *)
let disk_check_with_paths ~home ~cwd measure =
  let absolute_home =
    Option.map
      (fun path ->
        if Filename.is_relative path then Filename.concat (Sys.getcwd ()) path
        else path)
      home
  in
  let first_dir_ancestor path =
    let rec go p =
      match Unix.stat p with
      | st when st.Unix.st_kind = Unix.S_DIR -> Some p
      | _ ->
          let parent = Filename.dirname p in
          if parent = p then None else go parent
      | exception Unix.Unix_error _ ->
          let parent = Filename.dirname p in
          if parent = p then None else go parent
    in
    go path
  in
  let measure_path = function
    | None -> Error "NotFound"
    | Some path -> (
        match first_dir_ancestor path with
        | Some ancestor -> measure ancestor
        | None -> Error "NotFound")
  in
  (* Sequential bindings: upstream measures CODEX_HOME before the
     worktree (list-literal evaluation order is unspecified). *)
  let home_measure = measure_path absolute_home in
  let worktree_measure = measure_path (Some cwd) in
  disk_check
    [ ("CODEX_HOME", home_measure); ("worktree", worktree_measure) ]

(* ---- git.rs: PATH lookup only, helpers are not executed ---- *)

let find_repo_root cwd =
  let rec go dir =
    if Sys.file_exists (dir ^ "/.git") then Some dir
    else
      let parent = Filename.dirname dir in
      if parent = dir then None else go parent
  in
  go cwd

(* git_candidates: which_all("git") deduplicated (git.rs).  Defined
   here with a local PATH scan because which_all lives in the
   precision layer below. *)
let git_candidates () =
  match Sys.getenv_opt "PATH" with
  | None -> []
  | Some path_env ->
      let seen = ref [] in
      String.split_on_char ':' path_env
      |> List.filter_map (fun dir ->
             let dir = if dir = "" then "." else dir in
             let candidate = Filename.concat dir "git" in
             match Unix.stat candidate with
             | st
               when st.Unix.st_kind = Unix.S_REG
                    && st.Unix.st_perm land 0o111 <> 0
                    && not (List.mem candidate !seen) ->
                 seen := candidate :: !seen;
                 Some candidate
             | _ -> None
             | exception Unix.Unix_error _ -> None)

let git_entry_summary repo_root =
  let entry = Filename.concat repo_root ".git" in
  match Unix.stat entry with
  | st when st.Unix.st_kind = Unix.S_DIR -> "directory"
  | st when st.Unix.st_kind = Unix.S_REG -> (
      match open_in_bin entry with
      | ic ->
          let contents =
            Fun.protect
              ~finally:(fun () -> close_in_noerr ic)
              (fun () -> really_input_string ic (in_channel_length ic))
          in
          if
            String.length contents >= 7
            && String.sub contents 0 7 = "gitdir:"
          then
            "file -> "
            ^ String.trim
                (String.sub contents 7 (String.length contents - 7))
          else "file"
      | exception Sys_error _ -> "file")
  | _ -> "other"
  | exception Unix.Unix_error (Unix.ENOENT, _, _) -> "missing"
  | exception Unix.Unix_error (err, _, _) ->
      Printf.sprintf "unreadable (%s)" (Unix.error_message err)

let git_check_from_inputs ~selected_git ~git_candidates ~repo_root ~git_entry =
  let details =
    [
      (match selected_git with
      | Some path -> "selected git: " ^ path
      | None -> "selected git: not found");
      Printf.sprintf "PATH git entries: %d" (List.length git_candidates);
    ]
    @ List.mapi
        (fun i path -> Printf.sprintf "PATH git #%d: %s" (i + 1) path)
        git_candidates
    @ (match repo_root with
      | Some root -> [ "repo detected: true"; "repo root: " ^ root ]
      | None -> [ "repo detected: false" ])
    @ (match git_entry with
      | Some entry -> [ ".git entry: " ^ entry ]
      | None -> [])
    @ [ "git execution: not inspected (PATH helpers are not executed)" ]
  in
  let summary =
    if selected_git <> None then
      "git executable found; execution not verified"
    else "git executable not found"
  in
  let c =
    with_details
      (check ~id:"git.environment" ~category:"git" ~status:Ok_status
         ~summary)
      details
  in
  if selected_git = None && repo_root <> None then
    with_issues
      {
        c with
        status = Warning;
        summary =
          "Git repository detected but git executable was not found";
      }
      [
        {
          (issue Warning
             "Git repository detected but git executable was not found")
          with
          expected = Some "git available on PATH";
          remedy =
            Some
              "Install Git or fix PATH so Codex can inspect repository \
               metadata.";
          fields = [ "selected git" ];
        };
      ]
  else c

let git_check ~cwd =
  let candidates = git_candidates () in
  let repo_root = find_repo_root cwd in
  git_check_from_inputs
    ~selected_git:(match candidates with [] -> None | p :: _ -> Some p)
    ~git_candidates:candidates ~repo_root
    ~git_entry:(Option.map git_entry_summary repo_root)

(* ---- system.rs / runtime.rs ---- *)

let editor_env_vars = [ "VISUAL"; "EDITOR" ]
let pager_env_vars = [ "PAGER"; "GIT_PAGER"; "GH_PAGER"; "LESS" ]

let system_check_from_inputs ~os ~os_type ~os_version ~os_language
    ~locale_env ~editor_env ~pager_env =
  let details =
    [
      "os: " ^ os;
      "os type: " ^ os_type;
      "os version: " ^ os_version;
      (match os_language with
      | Some language -> "os language: " ^ language
      | None -> "os language: unavailable");
    ]
    @ List.filter_map
        (fun name ->
          Option.map (fun v -> name ^ ": " ^ v) (List.assoc_opt name locale_env))
        locale_env_vars
    @ List.filter_map
        (fun name ->
          Option.map (fun v -> name ^ ": " ^ v) (List.assoc_opt name editor_env))
        editor_env_vars
    @ List.filter_map
        (fun name ->
          Option.map (fun v -> name ^ ": " ^ v) (List.assoc_opt name pager_env))
        pager_env_vars
  in
  let summary =
    match os_language with
    | Some language -> "OS language " ^ language
    | None -> "OS language unavailable"
  in
  with_details
    (check ~id:"system.environment" ~category:"system" ~status:Ok_status
       ~summary)
    details

let system_check ~os ~os_type ~os_version ~os_language =
  let locale_env =
    List.filter_map
      (fun name -> Option.map (fun v -> (name, v)) (Sys.getenv_opt name))
      locale_env_vars
  in
  let editor_env =
    List.map
      (fun name ->
        ( name,
          Option.value (Sys.getenv_opt name) ~default:"not set" ))
      editor_env_vars
  in
  let pager_env =
    List.filter_map
      (fun name -> Option.map (fun v -> (name, v)) (Sys.getenv_opt name))
      pager_env_vars
  in
  system_check_from_inputs ~os ~os_type ~os_version ~os_language ~locale_env
    ~editor_env ~pager_env

let install_method_label = function
  | `Standalone -> "standalone"
  | `Npm -> "npm"
  | `Bun -> "bun"
  | `Vite_plus -> "vite+"
  | `Pnpm -> "pnpm"
  | `Brew -> "brew"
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
  | "app-name" -> Some "app-name"
  | "project-name" | "project" -> Some "project-name"
  | "current-dir" -> Some "current-dir"
  | "activity" | "spinner" -> Some "activity"
  | "run-state" | "status" -> Some "run-state"
  | "thread-title" | "thread" -> Some "thread-title"
  | "git-branch" -> Some "git-branch"
  | "context-remaining" -> Some "context-remaining"
  | "context-used" | "context-usage" -> Some "context-used"
  | "five-hour-limit" -> Some "five-hour-limit"
  | "weekly-limit" -> Some "weekly-limit"
  | "thread-credits" -> Some "thread-credits"
  | "estimated-thread-cost" -> Some "estimated-thread-cost"
  | "codex-version" -> Some "codex-version"
  | "used-tokens" -> Some "used-tokens"
  | "total-input-tokens" -> Some "total-input-tokens"
  | "total-output-tokens" -> Some "total-output-tokens"
  | "thread-id" | "session-id" -> Some "thread-id"
  | "fast-mode" -> Some "fast-mode"
  | "daybreak" -> Some "daybreak"
  | "model" | "model-name" -> Some "model"
  | "model-with-reasoning" -> Some "model-with-reasoning"
  | "reasoning" -> Some "reasoning"
  | "task-progress" -> Some "task-progress"
  | _ -> None

(* parse_terminal_title_items: invalid items quoted, deduplicated. *)
let parse_terminal_title_items items =
  let parsed = ref [] and invalid = ref [] and seen = ref [] in
  List.iter
    (fun item ->
      match normalize_title_item item with
      | Some id -> parsed := !parsed @ [ id ]
      | None ->
          if not (List.mem item !seen) then (
            seen := item :: !seen;
            invalid := !invalid @ [ "\"" ^ item ^ "\"" ]))
    items;
  (!parsed, !invalid)

let project_title_max_chars = 24

let truncate_title_part value =
  (* grapheme clusters approximated by code points *)
  let chars =
    let n = String.length value in
    let rec go i acc =
      if i >= n then List.rev acc
      else
        let c = Char.code value.[i] in
        let len =
          if c < 0x80 then 1 else if c < 0xe0 then 2
          else if c < 0xf0 then 3 else 4
        in
        let len = min len (n - i) in
        go (i + len) (String.sub value i len :: acc)
    in
    go 0 []
  in
  if List.length chars <= project_title_max_chars then value
  else
    (chars
     |> List.filteri (fun i _ -> i < project_title_max_chars - 3)
     |> String.concat "")
    ^ "..."

let path_display_name path =
  let name = Filename.basename path in
  if name = "" || name = "/" then path else name

(* configured_items: None = default, Some [] = disabled.
   project_root: (source, path) from git root / project config. *)
let terminal_title_check_from_inputs ~configured_items ~cwd ~project_root =
  let source, items, invalid =
    match configured_items with
    | Some [] -> ("disabled", [], [])
    | Some items ->
        let parsed, invalid = parse_terminal_title_items items in
        ("configured", parsed, invalid)
    | None -> ("default", default_terminal_title_items, [])
  in
  let details =
    [
      "terminal title source: " ^ source;
      "terminal title items: "
      ^ (if items = [] then "none" else String.concat ", " items);
      Printf.sprintf "terminal title activity: %b"
        (List.exists (fun i -> i = "activity" || i = "spinner") items);
    ]
    @ (if invalid = [] then []
       else [ "terminal title invalid items: " ^ String.concat ", " invalid ])
    @
    if List.exists (fun i -> i = "project-name" || i = "project") items then
      let project_source, project_path =
        match project_root with
        | Some (source, path) -> (source, path)
        | None -> ("cwd", cwd)
      in
      [
        "terminal title project source: " ^ project_source;
        "terminal title project value: "
        ^ truncate_title_part (path_display_name project_path);
      ]
    else []
  in
  let status = if invalid = [] then Ok_status else Warning in
  let summary =
    if invalid = [] then "terminal title " ^ source
    else "terminal title " ^ source ^ " with invalid items"
  in
  let c =
    with_details
      (check ~id:"terminal.title" ~category:"title" ~status ~summary)
      details
  in
  if invalid = [] then c
  else
    with_issues c
      [
        {
          (issue Warning
             "terminal title configuration contains unknown item identifiers")
          with
          measured = Some (String.concat ", " invalid);
          expected = Some "known terminal title item identifiers";
          remedy =
            Some "Remove or replace the unknown entries in [tui].terminal_title.";
          fields = [ "terminal title invalid items" ];
        };
      ]

let title_check ~source items =
  (* legacy entry: source is the configured/default/disabled label *)
  let configured_items =
    match source with
    | "default" -> None
    | "disabled" -> Some []
    | _ -> Some items
  in
  terminal_title_check_from_inputs ~configured_items
    ~cwd:(try Sys.getcwd () with Sys_error _ -> ".")
    ~project_root:None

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
  (* summary carries the error detail upstream *)
  with_remediation
    (with_details
       (check ~id:"auth.load" ~category:"auth" ~status:Fail
          ~summary:"authentication could not be initialized")
       [ summary ])
    "Fix the reported authentication error, then rerun codex doctor."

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
          "mode: "
          ^ (if
               Sys.file_exists
                 (Filename.concat state_dir daemon_settings_file_name)
             then "persistent"
             else "ephemeral");
        ]
  | `Running detail ->
      with_details
        (check ~id:"app_server.status" ~category:"app-server"
           ~status:Ok_status ~summary:"background server is running")
        [
          "daemon state dir: " ^ state_dir;
          "control socket: " ^ Option.value socket_path ~default:"unknown";
          "status: running";
          "app-server version: " ^ detail;
          "mode: "
          ^ (if
               Sys.file_exists
                 (Filename.concat state_dir daemon_settings_file_name)
             then "persistent"
             else "ephemeral");
        ]

let desktop_stopped_check =
  check ~id:"desktop.app_server.handshake" ~category:"desktop"
    ~status:Ok_status
    ~summary:"the desktop application is not running"

let desktop_check ~status ~summary ~details =
  with_details
    (check ~id:"desktop.app.version" ~category:"desktop" ~status ~summary)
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

(* websocket_probe_warning: caller details first, the classified
   error detail appended last, remediation always attached. *)
let websocket_probe_warning summary details error_detail =
  with_remediation
    (with_details
       (check ~id:"network.websocket_reachability" ~category:"websocket"
          ~status:Warning ~summary)
       (details @ [ error_detail ]))
    websocket_remediation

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
    check ~id:"state.rollout_db_parity" ~category:"threads" ~status:Ok_status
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
        (check ~id:"state.rollout_db_parity" ~category:"threads" ~status:Ok_status
           ~summary:"rollout files and state DB thread inventory agree")
        details
    else
      with_details
        (check ~id:"state.rollout_db_parity" ~category:"threads" ~status:Warning
           ~summary:"rollout files and state DB thread inventory differ")
        details

let thread_inventory_unreadable_check =
  check ~id:"state.rollout_db_parity" ~category:"threads" ~status:Warning
    ~summary:"state database thread inventory could not be read"

(* ---- progress.rs: slow-check progress line ---- *)

let slow_check_progress_line ~label ~elapsed_s =
  Printf.sprintf "Still checking %s... %ds" label elapsed_s

let progress_begin_line label = "Checking " ^ label ^ "..."

let check_timed ~now_ms f =
  let start = now_ms () in
  let c = f () in
  { c with duration_ms = max 0 (now_ms () - start) }

(* ================================================================= *)
(* Precision pass (2026-12-23): producer logic after the injection    *)
(* points, transcribed from doctor.rs + doctor/*.rs.  Inputs that    *)
(* other tracks own (loaded Config, auth store, MCP server table,    *)
(* thread DB rows, live probe transport) enter as records; every    *)
(* status/summary/detail/issue/remediation decision below is the     *)
(* upstream one.  Local filesystem producers probe directly.         *)
(* ================================================================= *)

let env_var_present name =
  match Sys.getenv_opt name with Some value -> value <> "" | None -> false

let bool_detail label value = Printf.sprintf "%s: %b" label value

let io_error_kind_name (err : Unix.error) =
  (* Rust io::ErrorKind Debug spelling for the kinds doctor prints. *)
  match err with
  | Unix.ENOENT -> "NotFound"
  | Unix.EACCES | Unix.EPERM -> "PermissionDenied"
  | Unix.EEXIST -> "AlreadyExists"
  | Unix.EINVAL -> "InvalidInput"
  | Unix.ENOTDIR -> "NotADirectory"
  | Unix.EISDIR -> "IsADirectory"
  | Unix.ENOSPC -> "StorageFull"
  | Unix.EPIPE -> "BrokenPipe"
  | Unix.ETIMEDOUT -> "TimedOut"
  | Unix.ECONNREFUSED -> "ConnectionRefused"
  | _ -> "Other"

let io_error_display err =
  (* Rust io::Error Display: "<strerror> (os error <errno>)". *)
  Printf.sprintf "%s (os error %d)" (Unix.error_message err)
    (match err with
    | Unix.ENOENT -> 2
    | Unix.EACCES -> 13
    | Unix.EPERM -> 1
    | Unix.EEXIST -> 17
    | Unix.EINVAL -> 22
    | Unix.ENOTDIR -> 20
    | Unix.EISDIR -> 21
    | Unix.ENOSPC -> 28
    | Unix.EPIPE -> 32
    | Unix.ETIMEDOUT -> 110
    | Unix.ECONNREFUSED -> 111
    | _ -> 0)

let path_readiness_detail label path =
  match Unix.stat path with
  | st ->
      let kind =
        match st.Unix.st_kind with
        | Unix.S_DIR -> "dir"
        | Unix.S_REG -> "file"
        | _ -> "other"
      in
      Printf.sprintf "%s: %s (%s)" label path kind
  | exception Unix.Unix_error (Unix.ENOENT, _, _) ->
      Printf.sprintf "%s: %s (missing)" label path
  | exception Unix.Unix_error (err, _, _) ->
      Printf.sprintf "%s: %s (%s)" label path (io_error_display err)

let push_path_detail label = function
  | Some path -> label ^ ": " ^ path
  | None -> label ^ ": none"

let read_probe_file path =
  match Unix.openfile path [ Unix.O_RDONLY ] 0 with
  | fd ->
      let buf = Bytes.create 1 in
      let result =
        try
          ignore (Unix.read fd buf 0 1);
          Ok ()
        with Unix.Unix_error (err, _, _) -> Error err
      in
      Unix.close fd;
      result
  | exception Unix.Unix_error (err, _, _) -> Error err

let display_list items =
  if items = [] then "none" else String.concat ", " items

let display_optional_path = function Some path -> path | None -> "none"

(* which::which / which_all: PATH entries in order, executable files;
   duplicates removed keeping first occurrence (BTreeSet seen). *)
let which_all program =
  match Sys.getenv_opt "PATH" with
  | None -> []
  | Some path_env ->
      let seen = ref [] in
      String.split_on_char ':' path_env
      |> List.filter_map (fun dir ->
             let dir = if dir = "" then "." else dir in
             let candidate = Filename.concat dir program in
             match Unix.stat candidate with
             | st
               when st.Unix.st_kind = Unix.S_REG
                    && st.Unix.st_perm land 0o111 <> 0
                    && not (List.mem candidate !seen) ->
                 seen := candidate :: !seen;
                 Some candidate
             | _ -> None
             | exception Unix.Unix_error _ -> None)

let which program = match which_all program with [] -> None | p :: _ -> Some p

(* ---- build_report orchestration (doctor.rs) ---- *)

(* Check construction order in build_report: pre-config checks, disk,
   then the config-ok join set (filesystem paths computed first but
   extended after sandbox), desktop checks last.  The config-error
   arm substitutes the reduced set.  network_only is its own list. *)
let build_report_check_labels =
  [
    "system"; "endpoint protection"; "installation"; "runtime"; "search";
    "disk";
  ]

let build_report_config_ok_labels =
  [
    "config"; "auth"; "updates"; "network"; "websocket"; "MCP"; "sandbox";
    "filesystem paths"; "terminal"; "git"; "terminal title"; "state";
    "thread inventory"; "app-server"; "provider reachability";
  ]

let build_report_config_error_labels =
  [ "config"; "network"; "terminal"; "git"; "state"; "provider reachability" ]

let network_only_check_labels =
  [ "config"; "network"; "websocket"; "provider reachability" ]

(* run_doctor: probe-filesystem-path exits before the report; JSON is
   the redacted pretty report; overall Fail exits 1. *)
type doctor_run_decision =
  | Doctor_probe_exit of int
  | Doctor_print_json_exit of int
  | Doctor_print_human_exit of int

let doctor_exit_code report = if report.overall_status = Fail then 1 else 0

let doctor_run_decision ~probe_filesystem_path ~json report =
  match probe_filesystem_path with
  | Some code -> Doctor_probe_exit code
  | None ->
      if json then Doctor_print_json_exit (doctor_exit_code report)
      else Doctor_print_human_exit (doctor_exit_code report)

let should_enable_color ~no_color_flag ~no_color_env ~term ~stdout_is_tty
    ~stream_supports_color =
  (not no_color_flag) && (not no_color_env) && term <> Some "dumb"
  && stdout_is_tty && stream_supports_color

let human_output_options_of_command ~summary ~all ~ascii ~no_color
    ~no_color_env ~term ~stdout_is_tty ~stream_supports_color =
  {
    show_details = not summary;
    show_all = all;
    ascii;
    color_enabled =
      should_enable_color ~no_color_flag:no_color ~no_color_env ~term
        ~stdout_is_tty ~stream_supports_color;
  }

(* config_load_failure: only typed metadata is reported, never the
   error message (it can echo config values). *)
type config_load_error =
  | Config_typed_error of { path : string; line : int; column : int }
  | Config_io_error of Unix.error
  | Config_unknown_error

let config_load_failure error =
  let base =
    with_remediation
      (check ~id:"config.load" ~category:"config" ~status:Fail
         ~summary:"config could not be loaded")
      "Fix the reported config error, then rerun codex doctor."
  in
  match error with
  | Config_typed_error { path; line; column } ->
      with_details base
        [
          "error: invalid configuration";
          "file: " ^ path;
          Printf.sprintf "line: %d" line;
          Printf.sprintf "column: %d" column;
        ]
  | Config_io_error err ->
      with_details base [ "error: " ^ io_error_kind_name err ]
  | Config_unknown_error ->
      with_details base [ "error: configuration load failed" ]

(* load_config / config_overrides_from_interactive decisions. *)
let doctor_config_raw_overrides ~web_search raw_overrides =
  if web_search then raw_overrides @ [ "web_search=\"live\"" ]
  else raw_overrides

type doctor_config_overrides = {
  override_model : string option;
  override_approval_policy : string option;
  override_sandbox_mode : string option;
  override_cwd : string option;
  override_model_provider : string option;
  override_show_raw_agent_reasoning : bool option;
  override_additional_writable_roots : string list;
  override_codex_self_exe : string option;
  override_codex_linux_sandbox_exe : string option;
  (* load_config sets ephemeral on top of these overrides;
     config_overrides_from_interactive itself leaves it unset. *)
  override_ephemeral : bool option;
}

let config_overrides_from_interactive ~dangerously_bypass ~approval_policy
    ~sandbox_mode ~model ~cwd ~oss ~oss_provider ~add_dir ~codex_self_exe
    ~codex_linux_sandbox_exe =
  {
    override_model = model;
    override_approval_policy =
      (if dangerously_bypass then Some "never" else approval_policy);
    override_sandbox_mode =
      (if dangerously_bypass then Some "danger-full-access" else sandbox_mode);
    override_cwd = cwd;
    override_model_provider = (if oss then oss_provider else None);
    override_show_raw_agent_reasoning = (if oss then Some true else None);
    override_additional_writable_roots = add_dir;
    override_codex_self_exe = codex_self_exe;
    override_codex_linux_sandbox_exe = codex_linux_sandbox_exe;
    override_ephemeral = None;
  }

(* ---- installation (doctor.rs installation_check) ---- *)

type install_method =
  | Install_standalone of {
      platform : string; (* "unix" | "windows" *)
      release_dir : string;
      resources_dir : string option;
    }
  | Install_npm
  | Install_bun
  | Install_vite_plus
  | Install_pnpm
  | Install_brew
  | Install_other

type package_layout = {
  package_dir : string;
  bin_dir : string;
  layout_resources_dir : string option;
  layout_path_dir : string option;
}

let install_method_name = function
  | Install_standalone _ -> "standalone"
  | Install_npm -> "npm"
  | Install_bun -> "bun"
  | Install_vite_plus -> "vite+"
  | Install_pnpm -> "pnpm"
  | Install_brew -> "brew"
  | Install_other -> "local build"

let describe_method_with_package_layout method_name = function
  | Some layout ->
      Printf.sprintf "%s (package %s, bin %s, resources %s, path %s)"
        method_name layout.package_dir layout.bin_dir
        (display_optional_path layout.layout_resources_dir)
        (display_optional_path layout.layout_path_dir)
  | None -> method_name

let describe_install_context method_ layout =
  match method_ with
  | Install_standalone { platform; release_dir; resources_dir } -> (
      match layout with
      | Some layout ->
          Printf.sprintf
            "standalone (%s, package %s, bin %s, resources %s, path %s)"
            platform layout.package_dir layout.bin_dir
            (display_optional_path layout.layout_resources_dir)
            (display_optional_path layout.layout_path_dir)
      | None ->
          Printf.sprintf "standalone (%s, release %s, resources %s)" platform
            release_dir
            (display_optional_path resources_dir))
  | Install_npm -> describe_method_with_package_layout "npm" layout
  | Install_bun -> describe_method_with_package_layout "bun" layout
  | Install_vite_plus -> describe_method_with_package_layout "vite+" layout
  | Install_pnpm -> describe_method_with_package_layout "pnpm" layout
  | Install_brew -> describe_method_with_package_layout "brew" layout
  | Install_other -> describe_method_with_package_layout "other" layout

let managed_env_names =
  [
    "CODEX_MANAGED_BY_NPM"; "CODEX_MANAGED_BY_BUN";
    "CODEX_MANAGED_BY_VITE_PLUS"; "CODEX_MANAGED_BY_PNPM";
  ]

let inherited_managed_env_for_cargo_binary current_exe =
  if
    List.for_all (fun name -> Sys.getenv_opt name = None) managed_env_names
  then false
  else
    match current_exe with
    | None -> false
    | Some exe ->
        let components = String.split_on_char '/' exe in
        let rec windows = function
          | "target" :: ("debug" | "release") :: _ -> true
          | _ :: rest -> windows rest
          | [] -> false
        in
        windows components

let doctor_managed_by_npm current_exe =
  Sys.getenv_opt "CODEX_MANAGED_BY_NPM" <> None
  && not (inherited_managed_env_for_cargo_binary current_exe)

(* The effective install context: inherited managed env on a cargo
   binary is ignored (Other, no layout). *)
let doctor_install_context ~current_exe ~method_ ~layout =
  if inherited_managed_env_for_cargo_binary current_exe then
    (Install_other, None)
  else (method_, layout)

let installation_check_from_inputs ~show_details ~current_exe ~method_ ~layout
    =
  let inherited = inherited_managed_env_for_cargo_binary current_exe in
  let method_, layout =
    doctor_install_context ~current_exe ~method_ ~layout
  in
  let details = ref [ push_path_detail "current executable" current_exe ] in
  let push s = details := !details @ [ s ] in
  push ("install context: " ^ describe_install_context method_ layout);
  if inherited then push ignored_inherited_detail;
  push
    (bool_detail "managed by npm" (doctor_managed_by_npm current_exe));
  push
    (bool_detail "managed by bun"
       (Sys.getenv_opt "CODEX_MANAGED_BY_BUN" <> None));
  push
    (bool_detail "managed by Vite+"
       (Sys.getenv_opt "CODEX_MANAGED_BY_VITE_PLUS" <> None));
  push
    (bool_detail "managed by pnpm"
       (Sys.getenv_opt "CODEX_MANAGED_BY_PNPM" <> None));
  push
    (match Sys.getenv_opt "CODEX_MANAGED_PACKAGE_ROOT" with
    | Some path -> "managed package root: " ^ path
    | None -> "managed package root: not set");
  let path_entries = which_all "codex" in
  let status = ref Ok_status in
  let summary = ref "installation looks consistent" in
  let remediation = ref None in
  if List.length path_entries > 1 then
    push (Printf.sprintf "PATH codex entries: %d" (List.length path_entries));
  if show_details || List.length path_entries > 1 then
    List.iteri
      (fun i path -> push (Printf.sprintf "PATH codex #%d: %s" (i + 1) path))
      path_entries;
  if doctor_managed_by_npm current_exe then (
    push "npm update target: not inspected (PATH helpers are not executed)";
    if Sys.getenv_opt "CODEX_MANAGED_PACKAGE_ROOT" = None then (
      status := worst_status !status Warning;
      summary := "npm-managed launch is missing package-root provenance";
      remediation :=
        Some
          "Reinstall or update Codex so the JS shim provides \
           CODEX_MANAGED_PACKAGE_ROOT."));
  let c =
    with_details
      (check ~id:"installation" ~category:"install" ~status:!status
         ~summary:!summary)
      !details
  in
  match !remediation with Some r -> with_remediation c r | None -> c

(* ---- config.load (doctor.rs config_check) ---- *)

let startup_warning_count_details warnings =
  Printf.sprintf "startup warnings: %d" (List.length warnings)
  :: List.map
       (fun (label, needle) ->
         let count =
           List.length
             (List.filter
                (fun w ->
                  str_contains (String.lowercase_ascii w) needle)
                warnings)
         in
         Printf.sprintf "%s: %d" label count)
       [
         ("startup warning skills", "skill");
         ("startup warning hooks", "hook");
         ("startup warning plugins", "plugin");
         ("startup warning MCP", "mcp");
         ("startup warning deprecated", "deprecated");
       ]

(* features: (key, enabled, default_enabled) in FEATURES order;
   legacy_usages: (alias, feature key). *)
let feature_flag_details ~features ~legacy_usages =
  let enabled =
    List.filter_map
      (fun (key, enabled, _) -> if enabled then Some key else None)
      features
  in
  let overrides =
    List.filter_map
      (fun (key, enabled, default_enabled) ->
        if enabled <> default_enabled then
          Some (Printf.sprintf "%s=%b" key enabled)
        else None)
      features
  in
  [
    Printf.sprintf "feature flags enabled: %d" (List.length enabled);
    "enabled feature flags: " ^ display_list enabled;
    "feature flag overrides: " ^ display_list overrides;
  ]
  @ List.map
      (fun (alias, key) ->
        Printf.sprintf "legacy feature flag: %s -> %s" alias key)
      legacy_usages

(* config.toml detail: [parse] is the integrator's TOML verdict
   (config track owns the parser); file reading is local. *)
let config_toml_details ~codex_home ~parse =
  let config_path = Filename.concat codex_home "config.toml" in
  let details = [ "config.toml: " ^ config_path ] in
  match open_in_bin config_path with
  | ic ->
      let contents =
        Fun.protect
          ~finally:(fun () -> close_in_noerr ic)
          (fun () -> really_input_string ic (in_channel_length ic))
      in
      details
      @ [
          (match parse contents with
          | Ok () -> "config.toml parse: ok"
          | Error err -> "config.toml parse: " ^ err);
        ]
  | exception Sys_error _ ->
      if Sys.file_exists config_path then
        details @ [ "config.toml read: Permission denied (os error 13)" ]
      else details @ [ "config.toml: missing" ]

let config_check_from_inputs ~codex_home ~cwd ~model ~model_provider_id
    ~tui_fullscreen_transcript ~log_dir ~sqlite_home ~mcp_server_count
    ~features ~legacy_usages ~startup_warnings ~config_toml_parse =
  let details =
    [
      "configuration scope: invocation config, including cloud-managed \
       policy";
      "active thread overrides: not inspected";
      "CODEX_HOME: " ^ codex_home;
      "cwd: " ^ cwd;
      "model: " ^ Option.value model ~default:"<default>";
      "model provider: " ^ model_provider_id;
      "configured TUI mode: "
      ^ (if tui_fullscreen_transcript then "fullscreen" else "scrollback");
      "log dir: " ^ log_dir;
      "sqlite home: " ^ sqlite_home;
      Printf.sprintf "mcp servers: %d" mcp_server_count;
    ]
    @ feature_flag_details ~features ~legacy_usages
    @ config_toml_details ~codex_home ~parse:config_toml_parse
  in
  let status, details =
    if startup_warnings = [] then (Ok_status, details)
    else
      ( Warning,
        details
        @ startup_warning_count_details startup_warnings
        @ List.map (fun w -> "startup warning: " ^ w) startup_warnings )
  in
  with_details
    (check ~id:"config.load" ~category:"config" ~status
       ~summary:"config loaded")
    details

(* ---- auth.credentials (doctor.rs auth_check) ---- *)

let openai_api_key_env_var = "OPENAI_API_KEY"
let codex_api_key_env_var = "CODEX_API_KEY"
let codex_access_token_env_var = "CODEX_ACCESS_TOKEN"

type stored_auth = {
  auth_mode : string option;
  (* api_key | chatgpt | chatgpt_auth_tokens | headers |
     agent_identity | personal_access_token | bedrock_api_key |
     bedrock_access_keys *)
  has_openai_api_key : bool;
  openai_api_key_nonempty : bool;
  has_tokens : bool;
  access_token_nonempty : bool;
  refresh_token_nonempty : bool;
  has_account_id : bool;
  has_agent_identity : bool;
  agent_identity_has_material : bool;
  has_personal_access_token : bool;
  personal_access_token_nonempty : bool;
  has_bedrock_api_key : bool;
  bedrock_access_keys : (bool * bool) option;
  (* (access_key_id nonempty, secret nonempty) *)
  has_last_refresh : bool;
}

let stored_auth_mode_value auth =
  match auth.auth_mode with
  | Some mode -> mode
  | None ->
      if auth.has_personal_access_token then "personal_access_token"
      else if auth.has_bedrock_api_key then "bedrock_api_key"
      else if auth.bedrock_access_keys <> None then "bedrock_access_keys"
      else if auth.has_openai_api_key then "api_key"
      else "chatgpt"

let stored_auth_issues auth =
  match stored_auth_mode_value auth with
  | "api_key" ->
      let env_key_present =
        env_var_present openai_api_key_env_var
        || env_var_present codex_api_key_env_var
      in
      if (not auth.openai_api_key_nonempty) && not env_key_present then
        [ "API key auth is missing an API key" ]
      else []
  | "chatgpt" ->
      (if not auth.has_tokens then [ "ChatGPT auth is missing token data" ]
       else
         (if auth.access_token_nonempty then []
          else [ "ChatGPT auth is missing an access token" ])
         @
         if auth.refresh_token_nonempty then []
         else [ "ChatGPT auth is missing a refresh token" ])
      @
      if auth.has_last_refresh then []
      else [ "ChatGPT auth is missing refresh metadata" ]
  | "chatgpt_auth_tokens" ->
      (if not auth.has_tokens then
         [ "external ChatGPT auth is missing token data" ]
       else
         (if auth.access_token_nonempty then []
          else [ "external ChatGPT auth is missing an access token" ])
         @
         if auth.has_account_id then []
         else [ "external ChatGPT auth is missing a ChatGPT account id" ])
      @
      if auth.has_last_refresh then []
      else [ "external ChatGPT auth is missing refresh metadata" ]
  | "headers" -> [ "header auth cannot be loaded from auth storage" ]
  | "agent_identity" ->
      if auth.has_agent_identity && auth.agent_identity_has_material then []
      else [ "agent identity auth is missing an agent identity token" ]
  | "personal_access_token" ->
      if auth.personal_access_token_nonempty then []
      else
        [ "personal access token auth is missing a personal access token" ]
  | "bedrock_api_key" ->
      if auth.has_bedrock_api_key then []
      else [ "Bedrock API key auth is missing a Bedrock API key" ]
  | "bedrock_access_keys" -> (
      match auth.bedrock_access_keys with
      | None -> [ "Bedrock access key auth is missing AWS access keys" ]
      | Some (id_nonempty, secret_nonempty) ->
          (if id_nonempty then []
           else [ "Bedrock access key auth is missing an access key ID" ])
          @
          if secret_nonempty then []
          else [ "Bedrock access key auth is missing a secret access key" ])
  | _ -> []

let provider_specific_auth_check ~requires_openai_auth ~provider_env_key
    ~provider_env_key_instructions details =
  let details =
    details
    @ [
        bool_detail "model provider requires OpenAI auth" requires_openai_auth;
      ]
  in
  if requires_openai_auth then None
  else
    match provider_env_key with
    | Some env_key when env_var_present env_key ->
        Some
          (with_details
             (check ~id:"auth.credentials" ~category:"auth" ~status:Ok_status
                ~summary:"auth is provided by the active model provider")
             (details
             @ [ Printf.sprintf "provider auth env var: %s (present)" env_key ]))
    | Some env_key ->
        let remediation =
          Option.value provider_env_key_instructions
            ~default:
              (Printf.sprintf "Set %s for the active model provider." env_key)
        in
        Some
          (with_remediation
             (with_details
                (check ~id:"auth.credentials" ~category:"auth" ~status:Fail
                   ~summary:"active model provider auth env var is missing")
                (details
                @ [
                    Printf.sprintf "provider auth env var: %s (missing)"
                      env_key;
                  ]))
             remediation)
    | None ->
        Some
          (with_details
             (check ~id:"auth.credentials" ~category:"auth" ~status:Ok_status
                ~summary:
                  "OpenAI auth is not required for the active model provider")
             details)

type auth_load_result =
  | Auth_loaded of stored_auth
  | Auth_absent
  | Auth_load_error of string

let auth_check_from_inputs ~codex_home ~storage_mode ~requires_openai_auth
    ~provider_env_key ~provider_env_key_instructions
    ~workload_identity_authenticated ~load_result =
  let details =
    [
      "auth storage mode: " ^ storage_mode;
      "auth file: " ^ Filename.concat codex_home "auth.json";
    ]
  in
  let env_auth_vars =
    List.filter env_var_present
      [
        openai_api_key_env_var; codex_api_key_env_var;
        codex_access_token_env_var;
      ]
  in
  let details =
    if env_auth_vars = [] then details
    else
      details
      @ [ "auth env vars present: " ^ String.concat ", " env_auth_vars ]
  in
  match
    provider_specific_auth_check ~requires_openai_auth ~provider_env_key
      ~provider_env_key_instructions details
  with
  | Some check -> check
  | None ->
      if workload_identity_authenticated then
        with_details
          (check ~id:"auth.credentials" ~category:"auth" ~status:Ok_status
             ~summary:"authenticated using workload identity")
          (details @ [ "Run codex login status to check the current login." ])
      else
        match load_result with
        | Auth_loaded auth ->
            let issues = stored_auth_issues auth in
            let details =
              details
              @ [
                  "stored auth mode: " ^ stored_auth_mode_value auth;
                  bool_detail "stored API key" auth.has_openai_api_key;
                  bool_detail "stored ChatGPT tokens" auth.has_tokens;
                  bool_detail "stored agent identity" auth.has_agent_identity;
                ]
              @ List.map (fun i -> "stored auth issue: " ^ i) issues
            in
            let status =
              if issues <> [] && env_auth_vars = [] then Fail
              else if issues <> [] || List.length env_auth_vars > 1 then
                Warning
              else Ok_status
            in
            let summary =
              match status with
              | Ok_status -> "auth is configured"
              | Warning when issues <> [] ->
                  "auth is provided by environment, but stored credentials \
                   are incomplete"
              | Warning ->
                  "auth is configured, but multiple auth env vars are present"
              | Fail -> "stored credentials are incomplete"
            in
            let c =
              with_details
                (check ~id:"auth.credentials" ~category:"auth" ~status
                   ~summary)
                details
            in
            if status = Fail then
              with_remediation c
                "Run codex login again or provide a supported auth env var."
            else c
        | Auth_absent when env_auth_vars <> [] ->
            with_details
              (check ~id:"auth.credentials" ~category:"auth" ~status:Ok_status
                 ~summary:"auth is provided by environment")
              details
        | Auth_absent ->
            with_remediation
              (with_details
                 (check ~id:"auth.credentials" ~category:"auth" ~status:Fail
                    ~summary:"no Codex credentials were found")
                 details)
              "Run codex login or provide an API key through a supported \
               auth env var."
        | Auth_load_error err ->
            with_remediation
              (with_details
                 (check ~id:"auth.credentials" ~category:"auth" ~status:Fail
                    ~summary:"stored credentials could not be read")
                 [ err ])
              "Fix auth storage access or run codex login again."

let auth_load_failed_check_full err =
  with_remediation
    (with_details
       (check ~id:"auth.load" ~category:"auth" ~status:Fail
          ~summary:"authentication could not be initialized")
       [ err ])
    "Fix the reported authentication error, then rerun codex doctor."

(* ---- mcp.config (doctor.rs mcp_check_from_servers) ---- *)

type mcp_server_input = {
  mcp_name : string;
  mcp_enabled : bool;
  mcp_disabled_reason : string option;
  mcp_required : bool;
  mcp_local_environment : bool;
  mcp_transport : mcp_transport_input;
}

and mcp_transport_input =
  | Mcp_stdio of {
      command : string;
      env_keys : string list;
      env_path : string option;
      env_vars : (string * bool) list; (* (name, remote source) *)
      cwd : string option;
      cwd_is_absolute_uri : bool;
    }
  | Mcp_streamable_http of {
      url : string;
      bearer_env_var : string option;
      header_env_vars : string list;
      probe_result : (unit, string) result;
      (* HTTP probe transport is the provider track's *)
    }

let executable_path_exists path =
  match Unix.stat path with
  | st when st.Unix.st_kind = Unix.S_REG ->
      if st.Unix.st_perm land 0o111 = 0 then
        Error (path ^ " is not executable")
      else Ok ()
  | _ -> Error "path is not a file"
  | exception Unix.Unix_error (err, _, _) -> Error (io_error_display err)

let stdio_command_resolves ~command ~cwd ~env_path =
  if Filename.is_relative command = false then executable_path_exists command
  else if String.contains command '/' then
    let base =
      match cwd with
      | Some cwd -> cwd
      | None -> ( try Sys.getcwd () with Sys_error _ -> ".")
    in
    executable_path_exists (Filename.concat base command)
  else
    let path_env =
      match env_path with Some p -> Some p | None -> Sys.getenv_opt "PATH"
    in
    match path_env with
    | None -> Error "PATH is not set"
    | Some path_env ->
        let rec go = function
          | [] -> Error "not found on PATH"
          | dir :: rest -> (
              match
                executable_path_exists (Filename.concat dir command)
              with
              | Ok () -> Ok ()
              | Error _ -> go rest)
        in
        go (String.split_on_char ':' path_env)

let rust_debug_string s = "\"" ^ json_escape s ^ "\""

let mcp_check_from_servers servers =
  if servers = [] then
    check ~id:"mcp.config" ~category:"mcp" ~status:Ok_status
      ~summary:"no MCP servers configured"
  else
    let transport_counts = ref [] in
    let bump name =
      transport_counts :=
        match List.assoc_opt name !transport_counts with
        | None -> (name, 1) :: !transport_counts
        | Some n -> (name, n + 1) :: List.remove_assoc name !transport_counts
    in
    let disabled = ref 0 in
    let invalid_config = ref [] in
    let missing_env = ref [] in
    let unreachable_required = ref [] in
    let unreachable_optional = ref [] in
    List.iter
      (fun server ->
        let disabled_server =
          (not server.mcp_enabled) || server.mcp_disabled_reason <> None
        in
        if disabled_server then incr disabled;
        match server.mcp_transport with
        | Mcp_stdio { command; env_keys; env_path; env_vars; cwd;
                      cwd_is_absolute_uri } ->
            bump "stdio";
            if not disabled_server then (
              let command_is_empty = String.trim command = "" in
              if command_is_empty then
                invalid_config :=
                  !invalid_config
                  @ [ server.mcp_name ^ ": stdio command is empty" ];
              if server.mcp_local_environment then (
                (match cwd with
                | Some cwd when not (Sys.file_exists cwd) ->
                    invalid_config :=
                      !invalid_config
                      @ [
                          Printf.sprintf "%s: cwd does not exist (%s)"
                            server.mcp_name cwd;
                        ]
                | _ -> ());
                if not command_is_empty then
                  match
                    stdio_command_resolves ~command ~cwd ~env_path
                  with
                  | Ok () -> ()
                  | Error err ->
                      invalid_config :=
                        !invalid_config
                        @ [
                            Printf.sprintf
                              "%s: stdio command %s is not resolvable (%s)"
                              server.mcp_name (rust_debug_string command) err;
                          ])
              else (
                match cwd with
                | Some cwd when not cwd_is_absolute_uri ->
                    invalid_config :=
                      !invalid_config
                      @ [
                          Printf.sprintf
                            "%s: remote stdio cwd is not absolute (%s)"
                            server.mcp_name cwd;
                        ]
                | None ->
                    invalid_config :=
                      !invalid_config
                      @ [
                          server.mcp_name
                          ^ ": remote stdio requires an explicit cwd";
                        ]
                | Some _ -> ());
              List.iter
                (fun key ->
                  if String.trim key = "" then
                    invalid_config :=
                      !invalid_config
                      @ [
                          Printf.sprintf "%s: empty env key %s"
                            server.mcp_name key;
                        ])
                env_keys;
              List.iter
                (fun (name, remote_source) ->
                  if remote_source then (
                    if server.mcp_local_environment then
                      invalid_config :=
                        !invalid_config
                        @ [
                            Printf.sprintf
                              "%s: env_vars entry `%s` uses source \
                               `remote`, which requires remote MCP stdio"
                              server.mcp_name name;
                          ])
                  else if not (env_var_present name) then
                    missing_env :=
                      !missing_env
                      @ [
                          Printf.sprintf "%s: env var %s is not set"
                            server.mcp_name name;
                        ])
                env_vars)
        | Mcp_streamable_http { url; bearer_env_var; header_env_vars;
                                probe_result } ->
            bump "streamable_http";
            if not disabled_server then (
              (match bearer_env_var with
              | Some env_var when not (env_var_present env_var) ->
                  missing_env :=
                    !missing_env
                    @ [
                        Printf.sprintf "%s: bearer %s env var %s is not set"
                          server.mcp_name "token" env_var;
                      ]
              | _ -> ());
              List.iter
                (fun env_var ->
                  if not (env_var_present env_var) then
                    missing_env :=
                      !missing_env
                      @ [
                          Printf.sprintf "%s: header env var %s is not set"
                            server.mcp_name env_var;
                        ])
                header_env_vars;
              match probe_result with
              | Ok () -> ()
              | Error err ->
                  let detail =
                    Printf.sprintf "%s: %s (%s)" server.mcp_name url err
                  in
                  if server.mcp_required then
                    unreachable_required := !unreachable_required @ [ detail ]
                  else
                    unreachable_optional := !unreachable_optional @ [ detail ]))
      servers;
    let details =
      [
        Printf.sprintf "configured servers: %d" (List.length servers);
        Printf.sprintf "disabled servers: %d" !disabled;
      ]
      @ (List.sort (fun (a, _) (b, _) -> compare a b) !transport_counts
         |> List.map (fun (transport, count) ->
                Printf.sprintf "%s servers: %d" transport count))
    in
    let hints = ref [] in
    if !invalid_config <> [] then
      hints := !hints @ [ "Correct the listed MCP server configuration errors." ];
    if !missing_env <> [] then
      hints := !hints @ [ "Set the missing MCP env vars." ];
    if !unreachable_required <> [] || !unreachable_optional <> [] then
      hints :=
        !hints
        @ [ "Check that the MCP server is running and its URL is reachable." ];
    let required_missing =
      List.exists
        (fun server ->
          server.mcp_required
          && List.exists
               (fun detail ->
                 str_starts_with detail (server.mcp_name ^ ":"))
               (!invalid_config @ !missing_env))
        servers
    in
    let details =
      details @ !invalid_config @ !missing_env
      @ List.map
          (fun d -> "required reachability failed: " ^ d)
          !unreachable_required
      @ List.map
          (fun d -> "optional reachability failed: " ^ d)
          !unreachable_optional
    in
    let status =
      if required_missing || !unreachable_required <> [] then Fail
      else if !hints <> [] then Warning
      else Ok_status
    in
    let summary =
      match status with
      | Ok_status -> "MCP configuration is locally consistent"
      | Warning -> "MCP configuration has optional issues"
      | Fail -> "MCP configuration has failing required inputs or reachability"
    in
    let c =
      with_details
        (check ~id:"mcp.config" ~category:"mcp" ~status ~summary)
        details
    in
    if status <> Ok_status then
      with_remediation c
        (String.concat " "
           (!hints @ [ "Alternatively, disable the affected server." ]))
    else c

(* ---- terminal.env (doctor.rs terminal_check_from_inputs) ---- *)

let terminal_env_names =
  let names =
    [ "TERM"; "TERM_PROGRAM"; "TERM_PROGRAM_VERSION" ] @ color_env_vars
    @ terminal_dimension_env_vars @ terminfo_env_vars @ locale_env_vars
    @ remote_terminal_env_vars
  in
  List.sort_uniq compare names

(* collect_env_snapshot: present = var_os set; values trimmed, empty
   dropped. *)
let collect_env_snapshot names =
  List.fold_left
    (fun (values, present) name ->
      match Sys.getenv_opt name with
      | None -> (values, present)
      | Some raw ->
          let value = String.trim raw in
          ( (if value = "" then values else (name, value) :: values),
            name :: present ))
    ([], []) names

type terminal_inputs = {
  terminal_name : string;
  (* display name already mapped by terminal_name_of_kind *)
  terminal_is_dumb : bool;
  term_program : string option;
  terminal_version : string option;
  term : string option;
  multiplexer : string option;
  env_values : (string * string) list;
  env_present : string list;
  no_color_flag : bool;
  stdin_is_terminal : bool;
  stdout_is_terminal : bool;
  stderr_is_terminal : bool;
  stream_supports_color : bool;
  terminal_size : ((int * int), string) result;
  tmux_details : string list;
  windows_console_details : string list;
}

let terminal_name_of_kind = function
  | `Apple_terminal -> "Apple Terminal"
  | `Ghostty -> "Ghostty"
  | `Rex -> "Rex"
  | `Orca -> "Orca"
  | `Iterm2 -> "iTerm2"
  | `Warp -> "Warp"
  | `Vscode -> "VS Code"
  | `Wezterm -> "WezTerm"
  | `Kitty -> "kitty"
  | `Alacritty -> "Alacritty"
  | `Konsole -> "Konsole"
  | `Gnome_terminal -> "GNOME Terminal"
  | `Vte -> "VTE"
  | `Windows_terminal -> "Windows Terminal"
  | `Dumb -> "dumb"
  | `Unknown -> "unknown"

let multiplexer_name kind version =
  match version with
  | Some version -> kind ^ " " ^ version
  | None -> kind

let is_non_utf8_locale_full locale =
  let lower = String.lowercase_ascii locale in
  not (str_contains lower "utf-8" || str_contains lower "utf8")

let terminal_path_readiness path =
  match Unix.stat path with
  | st when st.Unix.st_kind = Unix.S_DIR -> (
      match Unix.opendir path with
      | handle ->
          Unix.closedir handle;
          ("dir", false)
      | exception Unix.Unix_error (err, _, _) ->
          ("dir unreadable: " ^ io_error_display err, true))
  | st when st.Unix.st_kind = Unix.S_REG -> (
      match read_probe_file path with
      | Ok () -> ("file", false)
      | Error err -> ("file unreadable: " ^ io_error_display err, true))
  | _ -> ("not a file or directory", true)
  | exception Unix.Unix_error (Unix.ENOENT, _, _) -> ("missing", true)
  | exception Unix.Unix_error (err, _, _) -> (io_error_display err, true)

let terminal_check_from_inputs inputs =
  let env_value name = List.assoc_opt name inputs.env_values in
  let env_present name = List.mem name inputs.env_present in
  let details = ref [ "terminal: " ^ inputs.terminal_name ] in
  let push s = details := !details @ [ s ] in
  (match inputs.term_program with
  | Some v -> push ("TERM_PROGRAM: " ^ v)
  | None -> ());
  (match inputs.terminal_version with
  | Some v -> push ("terminal version: " ^ v)
  | None -> ());
  (match inputs.term with Some v -> push ("TERM: " ^ v) | None -> ());
  (match inputs.multiplexer with
  | Some v -> push ("multiplexer: " ^ v)
  | None -> ());
  push (bool_detail "stdin is terminal" inputs.stdin_is_terminal);
  push (bool_detail "stdout is terminal" inputs.stdout_is_terminal);
  push (bool_detail "stderr is terminal" inputs.stderr_is_terminal);
  (match inputs.terminal_size with
  | Ok (columns, rows) ->
      push (Printf.sprintf "terminal size: %dx%d" columns rows)
  | Error err -> push ("terminal size: unavailable (" ^ err ^ ")"));
  let push_env_values names =
    List.iter
      (fun name ->
        match env_value name with
        | Some value -> push (name ^ ": " ^ value)
        | None -> if env_present name then push (name ^ ": present"))
      names
  in
  push_env_values terminal_dimension_env_vars;
  let color_summary =
    if
      should_enable_color ~no_color_flag:inputs.no_color_flag
        ~no_color_env:(env_present "NO_COLOR") ~term:(env_value "TERM")
        ~stdout_is_tty:inputs.stdout_is_terminal
        ~stream_supports_color:inputs.stream_supports_color
    then "enabled"
    else
      let reason =
        if inputs.no_color_flag then "--no-color"
        else if env_present "NO_COLOR" then "NO_COLOR"
        else if env_value "TERM" = Some "dumb" then "TERM=dumb"
        else if not inputs.stdout_is_terminal then "stdout is not a terminal"
        else if not inputs.stream_supports_color then
          "terminal color support not detected"
        else "disabled"
      in
      "disabled (" ^ reason ^ ")"
  in
  push ("color output: " ^ color_summary);
  push_env_values color_env_vars;
  let terminfo_warning = ref false in
  (match env_value "TERMINFO" with
  | Some raw ->
      let status, warning = terminal_path_readiness raw in
      push (Printf.sprintf "TERMINFO: %s (%s)" raw status);
      if warning then terminfo_warning := true
  | None -> ());
  (match env_value "TERMINFO_DIRS" with
  | Some raw ->
      String.split_on_char ':' raw
      |> List.filter (fun p -> p <> "")
      |> List.iter (fun path ->
             let status, warning = terminal_path_readiness path in
             push (Printf.sprintf "TERMINFO_DIRS entry: %s (%s)" path status);
             if warning then terminfo_warning := true)
  | None ->
      if env_present "TERMINFO_DIRS" then push "TERMINFO_DIRS: present");
  let locale =
    List.find_map (fun name -> env_value name) locale_env_vars
  in
  (match locale with
  | Some locale -> push ("effective locale: " ^ locale)
  | None -> ());
  List.iter
    (fun name -> if env_present name then push (name ^ ": present"))
    remote_terminal_env_vars;
  details := !details @ inputs.tmux_details @ inputs.windows_console_details;
  let issues = ref [] in
  let add_issue i = issues := !issues @ [ i ] in
  if inputs.terminal_is_dumb then
    add_issue
      (if inputs.stdin_is_terminal || inputs.stdout_is_terminal then
         {
           (issue Fail "TERM=dumb - colors and cursor control are disabled")
           with
           measured = Some "TERM=dumb";
           expected =
             Some "TERM=xterm-256color or another real terminal type";
           remedy = Some "set TERM to a real value, for example xterm-256color";
           fields = [ "TERM" ];
         }
       else
         {
           (issue Warning
              "TERM=dumb - colors and cursor control are disabled in this \
               non-interactive run")
           with
           measured = Some "TERM=dumb";
           fields = [ "TERM" ];
         });
  (match locale with
  | Some locale when is_non_utf8_locale_full locale ->
      add_issue
        {
          (issue Warning
             "locale is not UTF-8 - unicode glyphs may render incorrectly")
          with
          measured = Some locale;
          expected = Some "UTF-8 locale, for example en_US.UTF-8";
          remedy = Some "export LANG=en_US.UTF-8 or another UTF-8 locale";
          fields = [ "effective locale" ];
        }
  | _ -> ());
  if !terminfo_warning then
    add_issue
      {
        (issue Fail "TERMINFO unreadable - terminal capabilities are unknown")
        with
        expected = Some "readable terminfo file or directory";
        remedy = Some "check that $TERMINFO points to a readable directory";
        fields = [ "TERMINFO"; "TERMINFO_DIRS entry" ];
      };
  (* terminal_size_issues *)
  let size_issue cause measured expected remedy field =
    {
      (issue Warning cause) with
      measured = Some measured;
      expected = Some expected;
      remedy = Some remedy;
      fields = [ field ];
    }
  in
  (match inputs.terminal_size with
  | Ok (columns, rows) ->
      if columns > 0 && columns < narrow_terminal_columns then
        add_issue
          (size_issue
             (Printf.sprintf
                "width %d cols - output may wrap (recommended >=80)" columns)
             (Printf.sprintf "%d x %d" columns rows)
             (Printf.sprintf ">= %d columns" narrow_terminal_columns)
             "resize the window to at least 80 columns" "terminal size");
      if rows > 0 && rows < narrow_terminal_rows then
        add_issue
          (size_issue
             (Printf.sprintf
                "height %d rows - content may scroll off (recommended >=24)"
                rows)
             (Printf.sprintf "%d x %d" columns rows)
             (Printf.sprintf ">= %d rows" narrow_terminal_rows)
             "resize the window to at least 24 rows" "terminal size")
  | Error _ -> ());
  (match
     Option.bind (env_value "COLUMNS") (fun v -> int_of_string_opt v)
   with
  | Some columns when columns > 0 && columns < narrow_terminal_columns ->
      add_issue
        (size_issue
           (Printf.sprintf "COLUMNS=%d - output may wrap (recommended >=80)"
              columns)
           (Printf.sprintf "%d columns" columns)
           (Printf.sprintf ">= %d columns" narrow_terminal_columns)
           "resize the window to at least 80 columns" "COLUMNS")
  | _ -> ());
  (match Option.bind (env_value "LINES") (fun v -> int_of_string_opt v) with
  | Some rows when rows > 0 && rows < narrow_terminal_rows ->
      add_issue
        (size_issue
           (Printf.sprintf
              "LINES=%d - content may scroll off (recommended >=24)" rows)
           (Printf.sprintf "%d rows" rows)
           (Printf.sprintf ">= %d rows" narrow_terminal_rows)
           "resize the window to at least 24 rows" "LINES")
  | _ -> ());
  (* stable sort by severity descending *)
  let severity_rank = function Fail -> 2 | Warning -> 1 | Ok_status -> 0 in
  let issues =
    List.stable_sort
      (fun a b -> compare (severity_rank b.severity) (severity_rank a.severity))
      !issues
  in
  let status =
    List.fold_left
      (fun acc i -> worst_status acc i.severity)
      Ok_status issues
  in
  let summary =
    match issues with
    | first :: _ -> first.cause
    | [] -> "terminal metadata was detected"
  in
  with_issues
    (with_details
       (check ~id:"terminal.env" ~category:"terminal" ~status ~summary)
       !details)
    issues

(* ---- state.paths (doctor.rs state_check + rollout stats) ---- *)

let plain_rollout_path path =
  match str_strip_suffix path ".zst" with Some plain -> plain | None -> path

let is_rollout_file path =
  let plain = plain_rollout_path path in
  let name = Filename.basename plain in
  str_ends_with name ".jsonl" && str_starts_with name "rollout-"

type rollout_stats = {
  stats_files : int64;
  stats_total_bytes : int64;
  stats_error : string option;
}

let collect_rollout_stats root =
  let files = ref 0L and total = ref 0L and error = ref None in
  let rec go path =
    if !error <> None then ()
    else
      match Unix.opendir path with
      | exception Unix.Unix_error (Unix.ENOENT, _, _) -> ()
      | exception Unix.Unix_error (err, _, _) ->
          error := Some (io_error_display err)
      | handle ->
          Fun.protect
            ~finally:(fun () -> Unix.closedir handle)
            (fun () ->
              let rec entries () =
                match Unix.readdir handle with
                | exception End_of_file -> ()
                | name ->
                    if name <> "." && name <> ".." then (
                      let entry_path = Filename.concat path name in
                      match Unix.stat entry_path with
                      | st when st.Unix.st_kind = Unix.S_DIR -> go entry_path
                      | st
                        when st.Unix.st_kind = Unix.S_REG
                             && is_rollout_file entry_path ->
                          files := Int64.succ !files;
                          total :=
                            Int64.add !total (Int64.of_int st.Unix.st_size)
                      | _ -> ()
                      | exception Unix.Unix_error (err, _, _) ->
                          error := Some (io_error_display err));
                    if !error = None then entries ()
              in
              entries ())
  in
  go root;
  { stats_files = !files; stats_total_bytes = !total; stats_error = !error }

let rollout_stats_detail label stats =
  match stats.stats_error with
  | Some error -> Printf.sprintf "%s: scan failed (%s)" label error
  | None ->
      let average =
        if stats.stats_files = 0L then 0L
        else Int64.div stats.stats_total_bytes stats.stats_files
      in
      Printf.sprintf "%s: %Ld files, %Ld total bytes, %Ld average bytes"
        label stats.stats_files stats.stats_total_bytes average

type sqlite_integrity_result =
  | Integrity_missing
  | Integrity_complete of string list
  | Integrity_timed_out of string list
  | Integrity_error of string

(* databases: (label, path, integrity result) in runtime_db_paths
   order; the SQLite probe itself is the protocol track's. *)
let state_check_from_inputs ~codex_home ~log_dir ~sqlite_home ~databases
    ~standalone_release_cache =
  let details =
    ref
      [
        path_readiness_detail "CODEX_HOME" codex_home;
        path_readiness_detail "log dir" log_dir;
        path_readiness_detail "sqlite home" sqlite_home;
      ]
  in
  let push s = details := !details @ [ s ] in
  let status = ref Ok_status in
  let failed = ref [] in
  List.iter
    (fun (label, path, integrity) ->
      push (path_readiness_detail label path);
      let db_status =
        if not (Sys.file_exists path && not (Sys.is_directory path)) then (
          push (label ^ " integrity: skipped (missing)");
          Ok_status)
        else
          match integrity with
          | Integrity_missing ->
              push (label ^ " integrity: skipped (missing)");
              Ok_status
          | Integrity_error err ->
              push (label ^ " integrity: " ^ err);
              Fail
          | Integrity_complete rows | Integrity_timed_out rows ->
              let timed_out =
                match integrity with Integrity_timed_out _ -> true | _ -> false
              in
              if timed_out then
                push
                  (label
                 ^ " integrity: incomplete (1 second time limit)");
              if List.exists (fun row -> row <> "ok") rows then (
                push (label ^ " integrity: " ^ String.concat "; " rows);
                Fail)
              else if timed_out then Warning
              else (
                push (label ^ " integrity: ok");
                Ok_status)
      in
      if db_status = Fail then failed := !failed @ [ path ];
      status := worst_status !status db_status)
    databases;
  push
    (rollout_stats_detail "active rollout files"
       (collect_rollout_stats (Filename.concat codex_home "sessions")));
  push
    (rollout_stats_detail "archived rollout files"
       (collect_rollout_stats
          (Filename.concat codex_home "archived_sessions")));
  (match standalone_release_cache with
  | Some (count, releases_dir) ->
      push
        (Printf.sprintf "standalone release cache: %d entries in %s" count
           releases_dir)
  | None -> ());
  let summary =
    match !status with
    | Ok_status -> "state paths and databases are inspectable"
    | Warning -> "some database integrity checks exceeded their time limit"
    | Fail -> "state database integrity check failed"
  in
  let c =
    with_details
      (check ~id:"state.paths" ~category:"state" ~status:!status ~summary)
      !details
  in
  if !status = Fail then
    let noun = if List.length !failed = 1 then "database" else "databases" in
    with_issues c
      [
        {
          (issue Fail
             (Printf.sprintf "%s %s failed integrity check"
                (String.concat ", " !failed) noun))
          with
          remedy =
            Some
              "Move the damaged SQLite database aside, then restart the \
               interactive CLI or app server so it can rebuild that \
               runtime database from saved data. Other entry points may \
               not rebuild automatically.";
        };
      ]
  else c

let fallback_state_check codex_home_result =
  (* doctor.rs fallback_state_check (config-load-error arm) *)
  match codex_home_result with
  | Ok path ->
      with_details
        (check ~id:"state.paths" ~category:"state" ~status:Ok_status
           ~summary:"CODEX_HOME was resolved without config")
        [ "CODEX_HOME: " ^ path ]
  | Error err ->
      with_details
        (check ~id:"state.paths" ~category:"state" ~status:Warning
           ~summary:"CODEX_HOME could not be resolved")
        [ err ]

(* ---- network.env (doctor/network.rs check) ---- *)

let proxy_env_details () =
  let present = List.filter env_var_present proxy_env_vars in
  if present = [] then [ "proxy env vars: none" ]
  else [ "proxy env vars present: " ^ String.concat ", " present ]

let network_check_from_inputs ~system_proxy ~respect_system_proxy
    ~managed_proxy_configured =
  let details = ref (proxy_env_details ()) in
  let push s = details := !details @ [ s ] in
  (match system_proxy with
  | Some configuration -> push ("system proxy: " ^ configuration)
  | None -> ());
  (match respect_system_proxy with
  | Some enabled ->
      push
        ("respect system proxy: " ^ if enabled then "enabled" else "disabled")
  | None -> ());
  (match managed_proxy_configured with
  | Some configured ->
      push
        ("managed proxy: " ^ if configured then "configured" else "not configured")
  | None -> ());
  let status = ref Ok_status in
  let summary = ref "network-related environment looks readable" in
  List.iter
    (fun name ->
      match Sys.getenv_opt name with
      | None -> ()
      | Some raw -> (
          match Unix.stat raw with
          | st when st.Unix.st_kind = Unix.S_REG -> (
              match read_probe_file raw with
              | Error err ->
                  status := Warning;
                  summary :=
                    "custom CA env var points at an unreadable file";
                  push
                    (Printf.sprintf "%s: %s (%s)" name raw
                       (io_error_display err))
              | Ok () -> push (Printf.sprintf "%s: readable file %s" name raw))
          | _ ->
              status := Warning;
              summary := "custom CA env var does not point at a file";
              push (Printf.sprintf "%s: not a file %s" name raw)
          | exception Unix.Unix_error (err, _, _) ->
              status := Warning;
              summary := "custom CA env var points at an unreadable path";
              push
                (Printf.sprintf "%s: %s (%s)" name raw
                   (io_error_display err))))
    [ "CODEX_CA_CERTIFICATE"; "SSL_CERT_FILE" ];
  with_details
    (check ~id:"network.env" ~category:"network" ~status:!status
       ~summary:!summary)
    !details

let system_proxy_remediation =
  "A macOS system proxy is configured but unused. If your organization \
   requires it, ask your administrator whether to enable the experimental \
   System proxy setting in `/experimental` or with `codex features enable \
   respect_system_proxy`. Restart Codex after changing this setting."

let with_system_proxy_remediation check ~respect_system_proxy
    ~managed_proxy_configured ~feature_requirement ~system_proxy_configured =
  if
    check.status = Fail && not respect_system_proxy
    && not managed_proxy_configured
    && (match feature_requirement with None -> true | Some enabled -> enabled)
    && (not
          (List.exists
             (fun name ->
               String.lowercase_ascii name <> "no_proxy"
               && env_var_present name)
             proxy_env_vars))
    && system_proxy_configured
  then { check with remediation = Some system_proxy_remediation }
  else check

(* network.rs request_error classification + 407 rule. *)
let probe_status_classification status =
  if status = 407 then Error "proxy authentication required (HTTP 407)"
  else Ok status

let request_error_classification = function
  | `Tls_error -> "TLS handshake or certificate validation failed"
  | `Proxy_authentication_required -> "proxy authentication required"
  | `Invalid_proxy_config -> "invalid proxy configuration"
  | `Proxy_resolution_unavailable -> "system proxy configuration unavailable"
  | `Connect_timeout -> "request timed out"
  | `Unsupported_proxy_scheme -> "unsupported proxy configuration"
  | `Resolver_error -> "proxy resolution failed"
  | `Timeout -> "request timed out"
  | `Connect -> "connect failed"
  | `Other -> "request failed"

(* ---- runtime.search (doctor/runtime.rs search_check) ---- *)

let search_provider_label ~rg_command ~package_path_dir ~standalone_resources_dir
    =
  let under dir =
    match dir with
    | Some dir -> str_starts_with rg_command dir
    | None -> false
  in
  if under package_path_dir || under standalone_resources_dir then "bundled"
  else "system"

let search_check_from_inputs ~rg_command ~provider =
  let details =
    ref
      [
        "search command: " ^ rg_command;
        "search provider: " ^ provider;
      ]
  in
  let push s = details := !details @ [ s ] in
  let components =
    String.split_on_char '/' rg_command
    |> List.filter (fun c -> c <> "" && c <> ".")
  in
  let status =
    if List.length components > 1 || str_starts_with rg_command "/" then
      match Unix.stat rg_command with
      | st when st.Unix.st_kind = Unix.S_REG ->
          push "search command readiness: file exists";
          Ok_status
      | _ ->
          push "search command readiness: path is not a file";
          Warning
      | exception Unix.Unix_error (err, _, _) ->
          push ("search command readiness: " ^ io_error_display err);
          Warning
    else
      match which rg_command with
      | Some path ->
          push ("search command path: " ^ path);
          push "search command readiness: found; execution not verified";
          Ok_status
      | None ->
          push "search command readiness: cannot find binary path";
          Warning
  in
  let summary =
    match status with
    | Ok_status ->
        Printf.sprintf "search command found (%s); execution not verified"
          provider
    | _ -> "search command could not be verified"
  in
  let c =
    with_details
      (check ~id:"runtime.search" ~category:"search" ~status ~summary)
      !details
  in
  if status <> Ok_status then
    with_remediation c "Install ripgrep or repair the bundled Codex package."
  else c

(* ---- sandbox.helpers (doctor/sandbox.rs, non-Windows arm) ---- *)

let managed_filesystem_source_label = function
  | `None -> "none"
  | `Unknown -> "unknown"
  | `Enterprise_managed -> "cloud"
  | `Composite -> "multiple layers"
  | `Mdm_managed -> "MDM"
  | `System_requirements -> "system"
  | `Legacy_file -> "legacy file"
  | `Legacy_mdm -> "legacy MDM"

let sandbox_check_from_inputs ~approval_policy ~filesystem_kind
    ~denied_read_rules ~denied_read_glob_rules ~glob_scan_max_depth
    ~managed_filesystem_source ~network_policy ~linux_sandbox_helper =
  let details =
    [
      "approval policy: " ^ approval_policy;
      "filesystem sandbox: " ^ filesystem_kind;
      Printf.sprintf "denied-read rules: %d" denied_read_rules;
      Printf.sprintf "denied-read glob rules: %d" denied_read_glob_rules;
      "glob scan max depth: "
      ^ (match glob_scan_max_depth with
        | Some depth -> string_of_int depth
        | None -> "unbounded");
      "managed filesystem source: "
      ^ managed_filesystem_source_label managed_filesystem_source;
      "network sandbox: " ^ network_policy;
      push_path_detail "codex-linux-sandbox helper" linux_sandbox_helper;
    ]
  in
  let status, summary =
    match linux_sandbox_helper with
    | Some helper when not (Sys.file_exists helper) ->
        (Warning, "Linux sandbox helper path does not exist")
    | _ -> (Ok_status, "sandbox configuration is readable")
  in
  with_details
    (check ~id:"sandbox.helpers" ~category:"sandbox" ~status ~summary)
    details

(* Windows arm issue construction (sandbox.rs cfg windows): backend
   details, denied-read/elevated gate, provisioning report outcomes. *)
let windows_sandbox_backend_label ~mxc ~elevated ~configured_level =
  if mxc then "mxc"
  else if elevated then "elevated"
  else configured_level

let windows_sandbox_denied_read_issue ~backend =
  {
    (issue Fail
       "managed denied-read requirements need the elevated Windows sandbox \
        backend")
    with
    measured = Some (backend ^ " backend");
    expected = Some "elevated backend";
    remedy =
      Some "enable the elevated Windows sandbox backend permitted by managed policy";
    fields = [ "sandbox backend"; "denied-read restrictions" ];
  }

let windows_setup_error_remediation = function
  | "orchestrator_elevation_check_failed"
  | "orchestrator_elevation_required"
  | "orchestrator_helper_launch_canceled" ->
      "use an elevated shell or your organization's approved elevation \
       workflow"
  | "orchestrator_helper_launch_failed" | "orchestrator_helper_exit_nonzero"
  | "orchestrator_helper_report_read_failed"
  | "orchestrator_helper_incomplete" | "helper_read_acl_helper_spawn_failed" ->
      "repair the installed Codex helpers or ask IT to allow their execution"
  | "helper_user_provision_failed" | "helper_users_group_create_failed"
  | "helper_user_create_or_update_failed" | "helper_sid_resolve_failed"
  | "helper_capability_sid_failed" ->
      "ask IT to allow the managed local sandbox accounts and group"
  | "orchestrator_sandbox_dir_create_failed"
  | "helper_sandbox_dir_create_failed" | "helper_log_failed"
  | "helper_dpapi_protect_failed" | "helper_users_file_write_failed"
  | "helper_setup_marker_write_failed" | "helper_sandbox_lock_failed" ->
      "rerun elevated setup for the authoritative Codex home or ask IT"
  | "helper_firewall_com_init_failed"
  | "helper_firewall_policy_access_failed"
  | "helper_firewall_policy_ineffective"
  | "helper_firewall_rule_create_or_add_failed"
  | "helper_firewall_rule_verify_failed" ->
      "ask IT to allow Codex sandbox rules in managed Windows Firewall policy"
  | "registered_service_timed_out" | "registered_service_pipe_closed" ->
      "check that the Codex sandbox service is running and let pending \
       setup finish before retrying"
  | _ -> "repair or reinstall the Codex CLI from an approved distribution"

(* ---- security.endpoint (doctor/security.rs endpoint_check) ---- *)

let endpoint_product_remedy = function
  | "CrowdStrike Falcon" ->
      "CrowdStrike Falcon: Add a certificate or IOA exclusion for Codex. \
       If sensor overhead continues, exclude the Codex agent from sensor \
       visibility. Keep monitoring descendant processes."
  | "BeyondTrust Privilege Management" ->
      "BeyondTrust: Remove Codex from application blocking rules. Add \
       allow rules for Codex helper executables. Do not grant \
       administrator privileges."
  | "Microsoft Defender" ->
      "Microsoft Defender: Add a certificate or executable-path exclusion \
       for Codex and its helpers. If Attack Surface Reduction blocks \
       Codex, add a rule exclusion. If Controlled Folder Access blocks \
       Codex, allow the app."
  | "SentinelOne" ->
      "SentinelOne: Add a signer, file-hash, or executable-path exclusion \
       for Codex and its helpers."
  | "Jamf Protect" ->
      "Jamf Protect: Add an Override Threat Prevention exception for Codex \
       app and helper signing identities. If analytics cause delays, add \
       an Ignore System Events for Analytics exception."
  | _ ->
      "Add an exclusion for Codex and its helpers. Use the endpoint \
       product instructions."

let endpoint_exclusion_targets os =
  match os with
  | "windows" ->
      "signed Codex app; codex.exe; codex-windows-sandbox-setup.exe; \
       codex-command-runner.exe; codex-code-mode-host.exe"
  | "macos" ->
      "signing team 2DC432GLL2 plus the installed Codex app identity, \
       signed codex agent, and required helpers"
  | _ -> "verified Codex app, codex agent, and required helpers"

type endpoint_inspection =
  | Endpoint_complete of string list
  | Endpoint_partial of string list
  | Endpoint_unavailable

let endpoint_check_from_inspection ~os inspection =
  match inspection with
  | Endpoint_unavailable ->
      with_details
        (check ~id:"security.endpoint" ~category:"security" ~status:Warning
           ~summary:"endpoint protection inspection unavailable")
        [ "endpoint products: unavailable" ]
  | Endpoint_complete [] ->
      let summary, detail =
        if os = "macos" || os = "windows" then
          ("no supported endpoint protection detected", "none detected")
        else
          ( "endpoint protection is not inspected on this platform",
            "not inspected on this platform" )
      in
      with_details
        (check ~id:"security.endpoint" ~category:"security" ~status:Ok_status
           ~summary)
        [ "endpoint products: " ^ detail ]
  | Endpoint_complete products | Endpoint_partial products ->
      let visibility_incomplete =
        match inspection with Endpoint_partial _ -> true | _ -> false
      in
      let details =
        [
          "endpoint products: " ^ String.concat ", " products;
          "exclusion targets: " ^ endpoint_exclusion_targets os;
          "Codex exclusions: not verified";
        ]
        @
        if visibility_incomplete then
          [ "additional endpoint products: unavailable" ]
        else []
      in
      let issues =
        List.map
          (fun product ->
            {
              (issue Warning
                 (Printf.sprintf
                    "%s can interfere with Codex. Verify Codex exclusions."
                    product))
              with
              measured = Some "not verified";
              expected = Some "Codex application and helper exclusions";
              remedy = Some (endpoint_product_remedy product);
              fields = [ "Codex exclusions" ];
            })
          products
      in
      with_issues
        (with_remediation
           (with_details
              (check ~id:"security.endpoint" ~category:"security"
                 ~status:Warning
                 ~summary:
                   "endpoint protection detected; Codex exclusions are \
                    unverified")
              details)
           "ask your security administrator to verify Codex exclusions and \
            required helper allowances")
        issues

(* macOS systemextensionsctl line classification (security.rs). *)
let macos_endpoint_products_of_output output =
  let products_table =
    [
      ("CrowdStrike Falcon", "X9E956P446", "com.crowdstrike.falcon.Agent");
      ( "BeyondTrust Privilege Management",
        "2ZS8T6NYB8",
        "com.beyondtrust.endpointsecurity" );
      ("Microsoft Defender", "UBF8T346G9", "com.microsoft.wdav.epsext");
      ("SentinelOne", "4AYE5J54KN", "com.sentinelone.network-monitoring");
      ("Jamf Protect", "483DWKW443", "com.jamf.protect.security-extension");
    ]
  in
  String.split_on_char '\n' output
  |> List.filter_map (fun line ->
         let columns =
           String.split_on_char ' ' line
           |> List.concat_map (String.split_on_char '\t')
           |> List.filter (fun c -> c <> "")
         in
         match columns with
         | "*" :: "*" :: team :: bundle :: _ ->
             List.find_map
               (fun (name, signer, identifier) ->
                 if team = signer && bundle = identifier then Some name
                 else None)
               products_table
         | _ -> None)

(* Windows sc.exe query classification (security.rs): success (Defender
   also needs a STATE line with value 4), 1060 = absent, else partial. *)
let windows_endpoint_classification ~product ~exit_code ~stdout =
  match exit_code with
  | Some 0 ->
      if product <> "Microsoft Defender" then `Detected
      else if
        String.split_on_char '\n' stdout
        |> List.exists (fun line ->
               match str_split_once line ":" with
               | Some (_, value) ->
                   (String.split_on_char ' ' (String.trim value)
                    |> List.filter (fun c -> c <> "")
                    |> function
                    | first :: _ -> first = "4"
                    | [] -> false)
               | None -> false)
      then `Detected
      else `Absent
  | Some 1060 -> `Absent
  | _ -> `Unknown

(* ---- sandbox.filesystem_paths (doctor/filesystem_paths.rs) ---- *)

let fs_probe_timeout_s = 2
let fs_total_timeout_s = 8
let fs_slow_probe_s = 1
let fs_max_paths = 32

(* literal_paths: readable literal Path entries only (deny/glob/special
   excluded), access modes merged per path, sorted by path string.
   Entries: (path, access label, can_read, is_literal_path, readable). *)
let literal_paths entries =
  let merged = ref [] in
  List.iter
    (fun (path, access, can_read, is_literal, readable) ->
      if can_read && is_literal && readable then
        merged :=
          match List.assoc_opt path !merged with
          | None -> (path, [ access ]) :: !merged
          | Some modes ->
              ( path,
                if List.mem access modes then modes
                else List.sort compare (access :: modes) )
              :: List.remove_assoc path !merged)
    entries;
  List.sort (fun (a, _) (b, _) -> compare a b) !merged

let fs_probe_exit_code path =
  (* canonicalize: 0 resolved, 2 missing, 3 denied, 4 other.
     (Windows arm returns 5 without touching the filesystem.) *)
  match Unix.realpath path with
  | _ -> 0
  | exception Unix.Unix_error (Unix.ENOENT, _, _) -> 2
  | exception Unix.Unix_error ((Unix.EACCES | Unix.EPERM), _, _) -> 3
  | exception Unix.Unix_error _ -> 4

let fs_outcome_of_exit_code = function
  | Some 0 -> Fs_resolved
  | Some 2 -> Fs_missing
  | Some 3 -> Fs_denied
  | Some 5 -> Fs_skipped_windows
  | _ -> Fs_failed

(* filesystem_paths.rs probe: spawn with null stdio, wait at most
   [budget_ms], kill on timeout and report TimedOut without awaiting
   termination (an uninterruptible filesystem syscall can delay even
   SIGKILL); spawn failure is Failed. *)
let fs_probe_command argv ~budget_ms =
  match argv with
  | [] -> Fs_failed
  | prog :: _ -> (
      let dev_null =
        Unix.openfile "/dev/null" [ Unix.O_RDWR ] 0o666
      in
      let pid =
        try
          Some
            (Unix.create_process prog (Array.of_list argv) dev_null dev_null
               dev_null)
        with Unix.Unix_error _ -> None
      in
      Unix.close dev_null;
      match pid with
      | None -> Fs_failed
      | Some pid ->
          let deadline =
            Unix.gettimeofday () +. (float_of_int budget_ms /. 1000.0)
          in
          let rec wait () =
            match Unix.waitpid [ Unix.WNOHANG ] pid with
            | 0, _ ->
                if Unix.gettimeofday () >= deadline then (
                  (try Unix.kill pid Sys.sigkill
                   with Unix.Unix_error _ -> ());
                  (* Best-effort reap; never block on termination. *)
                  let reap_deadline = Unix.gettimeofday () +. 0.1 in
                  let rec reap () =
                    match Unix.waitpid [ Unix.WNOHANG ] pid with
                    | 0, _ ->
                        if Unix.gettimeofday () < reap_deadline then (
                          Unix.sleepf 0.005;
                          reap ())
                    | _ -> ()
                    | exception Unix.Unix_error _ -> ()
                  in
                  reap ();
                  Fs_timed_out)
                else (
                  Unix.sleepf 0.005;
                  wait ())
            | _, Unix.WEXITED code -> fs_outcome_of_exit_code (Some code)
            | _, (Unix.WSIGNALED _ | Unix.WSTOPPED _) -> Fs_failed
            | exception Unix.Unix_error _ -> Fs_failed
          in
          wait ())

(* entries: (path, access modes, source, outcome option, slow) where
   outcome None means the probe budget ran out before this path. *)
let filesystem_paths_check_from_entries ~permission_profile ~read_restricted
    ~windows entries =
  let base =
    check ~id:"sandbox.filesystem_paths" ~category:"sandbox" ~status:Ok_status
      ~summary:"configured filesystem paths respond promptly"
  in
  if entries = [] then
    { base with summary = "no explicit filesystem paths to probe" }
  else
    let summary =
      if read_restricted then
        "configured filesystem paths listed; read restrictions prevent probes"
      else if windows then
        "configured filesystem paths listed; probes disabled on Windows"
      else base.summary
    in
    let details = ref [] in
    let push s = details := !details @ [ s ] in
    (match permission_profile with
    | Some profile -> push ("permission profile: " ^ profile)
    | None -> ());
    push "operation: resolve paths only; read/write access is not tested";
    push "probe budgets: 2 seconds per path, 8 seconds total, at most 32 paths";
    let status = ref Ok_status in
    let summary = ref summary in
    let issues = ref [] in
    let checked = ref 0 in
    List.iteri
      (fun index (path, modes, source, outcome, slow) ->
        if index < fs_max_paths then
          match outcome with
          | None -> ()
          | Some outcome ->
              incr checked;
              let label = Printf.sprintf "path %d" !checked in
              push
                (Printf.sprintf "%s: %s (%s); %s" label path
                   (String.concat ", " modes)
                   (fs_path_outcome_label outcome));
              if slow then
                push
                  (label
                 ^ " latency: over 1 second (includes helper startup)");
              push (Printf.sprintf "%s source: %s" label source);
              let ok_outcome =
                match outcome with
                | Fs_resolved | Fs_missing | Fs_skipped_windows
                | Fs_skipped_read_restrictions ->
                    true
                | _ -> false
              in
              if (not ok_outcome) || slow then (
                status := Warning;
                summary :=
                  "some configured filesystem paths are slow or could not \
                   be checked";
                issues :=
                  !issues
                  @ [
                      {
                        (issue Warning
                           (Printf.sprintf "%s: %s%s" label
                              (fs_path_outcome_label outcome)
                              (if slow then "; slow path probe" else "")))
                        with
                        remedy =
                          Some
                            "Check this path's mount and host permissions. \
                             Ask your administrator whether the entry is \
                             needed on this machine; do not remove required \
                             restrictions.";
                        fields = [ label ];
                      };
                    ]))
      entries;
    if !checked < List.length entries then (
      status := Warning;
      summary := "filesystem path check is incomplete";
      push
        (Printf.sprintf "unchecked paths: %d (probe budget exhausted)"
           (List.length entries - !checked)));
    push
      (Printf.sprintf "paths checked: %d of %d" !checked
         (List.length entries));
    with_issues
      (with_details
         { base with status = !status; summary = !summary }
         !details)
      !issues

(* ---- background server (doctor/background.rs) ---- *)

let daemon_dedicated_pid_file_name = "daemon.pid"
let daemon_dedicated_update_pid_file_name = "daemon-updater.pid"
let daemon_max_settings_bytes = 16 * 1024
let max_probe_error_chars = 120

let push_file_detail label path =
  match Unix.stat path with
  | st when st.Unix.st_kind = Unix.S_REG ->
      Printf.sprintf "%s: %s (file)" label path
  | _ -> Printf.sprintf "%s: %s (not a file)" label path
  | exception Unix.Unix_error (Unix.ENOENT, _, _) ->
      Printf.sprintf "%s: %s (missing)" label path
  | exception Unix.Unix_error (err, _, _) ->
      Printf.sprintf "%s: %s (%s)" label path (io_error_display err)

(* settings.json updater details: bounded read, typed decode; invalid
   settings are reported, never treated as effective.  The JSON field
   extraction is a targeted scan of the two known camelCase fields
   with type checks (bool / nonzero u32), matching serde rejection of
   wrong-typed values. *)
let configured_updater_details path =
  if not (Sys.file_exists path && not (Sys.is_directory path)) then []
  else
    let contents =
      match open_in_bin path with
      | ic ->
          Fun.protect
            ~finally:(fun () -> close_in_noerr ic)
            (fun () ->
              let len = in_channel_length ic in
              if len > daemon_max_settings_bytes then None
              else Some (really_input_string ic len))
      | exception Sys_error _ -> None
    in
    match contents with
    | None -> [ "configured updater settings: unreadable or invalid" ]
    | Some contents ->
        let trimmed = String.trim contents in
        if
          not
            (str_starts_with trimmed "{" && str_ends_with trimmed "}")
        then [ "configured updater settings: unreadable or invalid" ]
        else
          let field_value name =
            match str_find contents ("\"" ^ name ^ "\"") with
            | None -> None
            | Some i -> (
                let rest =
                  String.sub contents i (String.length contents - i)
                in
                match str_split_once rest ":" with
                | None -> Some ""
                | Some (_, after) ->
                    let after = String.trim after in
                    let stop =
                      let rec go j =
                        if j >= String.length after then j
                        else
                          match after.[j] with
                          | ',' | '}' | ' ' | '\t' | '\n' | '\r' -> j
                          | _ -> go (j + 1)
                      in
                      go 0
                    in
                    Some (String.sub after 0 stop))
          in
          let enabled =
            match field_value "autoUpdateEnabled" with
            | None -> `Absent
            | Some "true" -> `Value true
            | Some "false" -> `Value false
            | Some "null" -> `Absent
            | Some _ -> `Invalid
          in
          let interval =
            match field_value "updateIntervalMinutes" with
            | None -> `Absent
            | Some "null" -> `Absent
            | Some raw -> (
                match int_of_string_opt raw with
                | Some minutes when minutes > 0 -> `Value minutes
                | _ -> `Invalid)
          in
          (match (enabled, interval) with
          | `Invalid, _ | _, `Invalid ->
              [ "configured updater settings: unreadable or invalid" ]
          | _ ->
              (match enabled with
              | `Value enabled ->
                  [
                    Printf.sprintf "automatic updates: %s (configured)"
                      (if enabled then "enabled" else "disabled");
                  ]
              | _ -> [])
              @
              match interval with
              | `Value minutes ->
                  [
                    Printf.sprintf "update interval: %d minutes (configured)"
                      minutes;
                  ]
              | _ -> [])

let server_mode state_dir =
  if
    Sys.file_exists (Filename.concat state_dir daemon_settings_file_name)
    && not
         (Sys.is_directory
            (Filename.concat state_dir daemon_settings_file_name))
  then "persistent"
  else "ephemeral"

type socket_status =
  | Socket_not_running
  | Socket_running of string (* app-server version *)
  | Socket_stale of string (* concise probe error *)

let socket_status_check_status = function
  | Socket_not_running | Socket_running _ -> Ok_status
  | Socket_stale _ -> Warning

let socket_status_summary = function
  | Socket_not_running -> "background server is not running"
  | Socket_running _ -> "background server is running"
  | Socket_stale _ -> "background server socket is stale or unreachable"

let socket_status_detail_label = function
  | Socket_not_running -> "not running"
  | Socket_running _ -> "running"
  | Socket_stale _ -> "stale or unreachable"

let concise_probe_error ~message ~socket_path =
  let message = str_replace_all message socket_path "control socket" in
  let message =
    String.split_on_char ' ' message
    |> List.concat_map (String.split_on_char '\t')
    |> List.concat_map (String.split_on_char '\n')
    |> List.filter (fun w -> w <> "")
    |> String.concat " "
  in
  if message = "" then "unknown error"
  else if char_count message > max_probe_error_chars then
    take_chars max_probe_error_chars message ^ "..."
  else message

let background_server_check ~codex_home ~socket_path =
  let state_dir = Filename.concat codex_home daemon_state_dir_name in
  let details =
    [
      "daemon state dir: " ^ state_dir;
      push_file_detail "settings"
        (Filename.concat state_dir daemon_settings_file_name);
      push_file_detail "pid file"
        (Filename.concat state_dir daemon_pid_file_name);
      push_file_detail "update-loop pid file"
        (Filename.concat state_dir daemon_update_pid_file_name);
      push_file_detail "dedicated pid file"
        (Filename.concat state_dir daemon_dedicated_pid_file_name);
      push_file_detail "dedicated update-loop pid file"
        (Filename.concat state_dir daemon_dedicated_update_pid_file_name);
    ]
    @ configured_updater_details
        (Filename.concat state_dir daemon_settings_file_name)
  in
  match socket_path with
  | Error err ->
      with_details
        (check ~id:"app_server.status" ~category:"app-server" ~status:Warning
           ~summary:"background server socket path could not be resolved")
        (details @ [ err ])
  | Ok (path, status) ->
      let details =
        details
        @ [ "control socket: " ^ path;
            "status: " ^ socket_status_detail_label status ]
        @ (match status with
          | Socket_not_running -> []
          | Socket_running version -> [ "app-server version: " ^ version ]
          | Socket_stale error ->
              [ "app-server version: unavailable (" ^ error ^ ")" ])
        @ [ "mode: " ^ server_mode state_dir ]
      in
      let c =
        with_details
          (check ~id:"app_server.status" ~category:"app-server"
             ~status:(socket_status_check_status status)
             ~summary:(socket_status_summary status))
          details
      in
      if socket_status_check_status status = Warning then
        with_remediation c
          "Run codex app-server daemon version for more details."
      else c

(* ---- desktop (doctor/desktop.rs) ---- *)

let desktop_max_directory_entries = 256
let desktop_max_log_files = 64
let desktop_max_session_log_files = 8
let desktop_max_log_segment_bytes = 10 * 1024 * 1024
let desktop_handshake_check_id = "desktop.app_server.handshake"

let desktop_check_full ~id ~status ~summary =
  check ~id ~category:"desktop" ~status ~summary

let desktop_stopped_check_full =
  desktop_check_full ~id:desktop_handshake_check_id ~status:Ok_status
    ~summary:"the desktop application is not running"

let desktop_unavailable_check ~id ~summary =
  with_remediation
    (desktop_check_full ~id ~status:Warning ~summary)
    "restore desktop diagnostic access and rerun codex doctor"

let desktop_log_root ~os ~identity =
  match os with
  | "macos" -> (
      match Sys.getenv_opt "HOME" with
      | Some home -> Some (Filename.concat (Filename.concat home "Library/Logs") identity)
      | None -> None)
  | "windows" -> (
      let local =
        match Sys.getenv_opt "LOCALAPPDATA" with
        | Some local -> Some local
        | None ->
            Option.map
              (fun home -> Filename.concat home "AppData/Local")
              (Sys.getenv_opt "USERPROFILE")
      in
      Option.map (fun local -> Filename.concat local "Codex/Logs") local)
  | _ -> None

type desktop_log = {
  desktop_log_path : string;
  desktop_session_id : string;
  desktop_process_id : int;
  desktop_modified : float;
}

let desktop_log_of_entry directory name =
  let path = Filename.concat directory name in
  match Unix.stat path with
  | st when st.Unix.st_kind = Unix.S_REG -> (
      match
        Option.bind (str_strip_prefix name "codex-desktop-") (fun rest ->
            str_strip_suffix rest ".log")
      with
      | None -> None
      | Some core -> (
          match str_split_once core "-t" with
          | None -> None
          | Some (session_and_pid, _) -> (
              let rec rfind i =
                if i < 0 then None
                else if session_and_pid.[i] = '-' then Some i
                else rfind (i - 1)
              in
              match rfind (String.length session_and_pid - 1) with
              | None -> None
              | Some i ->
                  let session_id = String.sub session_and_pid 0 i in
                  let pid_raw =
                    String.sub session_and_pid (i + 1)
                      (String.length session_and_pid - i - 1)
                  in
                  match int_of_string_opt pid_raw with
                  | Some pid when pid > 0 ->
                      Some
                        {
                          desktop_log_path = path;
                          desktop_session_id = session_id;
                          desktop_process_id = pid;
                          desktop_modified = st.Unix.st_mtime;
                        }
                  | _ -> None)))
  | _ -> None
  | exception Unix.Unix_error _ -> None

let discover_desktop_logs directory =
  match Unix.opendir directory with
  | exception Unix.Unix_error _ -> []
  | handle ->
      let names = ref [] in
      Fun.protect
        ~finally:(fun () -> Unix.closedir handle)
        (fun () ->
          let rec go count =
            if count >= desktop_max_directory_entries then ()
            else
              match Unix.readdir handle with
              | exception End_of_file -> ()
              | name ->
                  names := name :: !names;
                  go (count + 1)
          in
          go 0);
      !names
      |> List.filter_map (desktop_log_of_entry directory)
      |> List.sort (fun a b ->
             compare b.desktop_modified a.desktop_modified)
      |> List.filteri (fun i _ -> i < desktop_max_log_files)

let log_field fields name =
  String.split_on_char ' ' fields
  |> List.filter (fun f -> f <> "")
  |> List.rev
  |> List.find_map (fun field ->
         match str_split_once field "=" with
         | Some (key, value) when key = name -> Some value
         | _ -> None)

type desktop_log_event =
  | Desktop_connection_context of bool (* local websocket *)
  | Desktop_handshake of {
      timestamp : string;
      success : bool;
      websocket : bool;
    }

let parse_desktop_log_event line =
  match str_split_once line " " with
  | None -> None
  | Some (timestamp, rest) -> (
      (* RFC3339 timestamp gate: shape check (chrono parse upstream) *)
      let ts_ok =
        String.length timestamp >= 20
        && timestamp.[4] = '-' && timestamp.[7] = '-'
        && (timestamp.[10] = 'T' || timestamp.[10] = 't')
      in
      if not ts_ok then None
      else
        match str_split_once rest " [AppServerConnection] " with
        | None -> None
        | Some (_, message) -> (
            let context_fields =
              match str_strip_prefix message "Starting app-server connection " with
              | Some fields -> Some fields
              | None ->
                  str_strip_prefix message "app_server_connection.state_changed "
            in
            match context_fields with
            | Some fields ->
                Some
                  (Desktop_connection_context
                     (log_field fields "hostId" = Some "local"
                     && log_field fields "transport" = Some "websocket"))
            | None -> (
                match str_strip_prefix message "initialize_handshake_result " with
                | None -> None
                | Some fields -> (
                    match
                      ( log_field fields "outcome",
                        log_field fields "transportKind" )
                    with
                    | Some "success", Some "stdio" ->
                        Some
                          (Desktop_handshake
                             { timestamp; success = true; websocket = false })
                    | Some "success", Some "websocket" ->
                        Some
                          (Desktop_handshake
                             { timestamp; success = true; websocket = true })
                    | Some "failure", Some "stdio" ->
                        Some
                          (Desktop_handshake
                             { timestamp; success = false; websocket = false })
                    | Some "failure", Some "websocket" ->
                        Some
                          (Desktop_handshake
                             { timestamp; success = false; websocket = true })
                    | _ -> None))))

let read_log_segment path =
  match open_in_bin path with
  | ic ->
      Fun.protect
        ~finally:(fun () -> close_in_noerr ic)
        (fun () ->
          let len = min (in_channel_length ic) desktop_max_log_segment_bytes in
          really_input_string ic len)
  | exception Sys_error _ -> raise Not_found

let latest_session_handshake logs session_id =
  let latest = ref None in
  logs
  |> List.filter (fun log -> log.desktop_session_id = session_id)
  |> List.filteri (fun i _ -> i < desktop_max_session_log_files)
  |> List.iter (fun log ->
         match read_log_segment log.desktop_log_path with
         | exception Not_found -> ()
         | contents ->
             let local_websocket = ref false in
             String.split_on_char '\n' contents
             |> List.iter (fun line ->
                    match parse_desktop_log_event line with
                    | Some (Desktop_connection_context local) ->
                        local_websocket := local
                    | Some
                        (Desktop_handshake
                           { timestamp; success; websocket })
                      when (not websocket) || !local_websocket ->
                        let replace =
                          match !latest with
                          | None -> true
                          | Some (current_ts, _) -> timestamp >= current_ts
                        in
                        if replace then latest := Some (timestamp, success)
                    | _ -> ()));
  !latest

let inspect_desktop_session ~directory ~application_running =
  let logs = discover_desktop_logs directory in
  match
    List.find_opt
      (fun log -> application_running log.desktop_process_id)
      logs
  with
  | None -> (false, desktop_stopped_check_full)
  | Some session ->
      let check =
        match latest_session_handshake logs session.desktop_session_id with
        | None ->
            desktop_check_full ~id:desktop_handshake_check_id
              ~status:Ok_status
              ~summary:"no desktop app-server handshake was recorded"
        | Some (_, true) ->
            desktop_check_full ~id:desktop_handshake_check_id
              ~status:Ok_status
              ~summary:"the desktop app-server initialized successfully"
        | Some (_, false) ->
            desktop_check_full ~id:desktop_handshake_check_id ~status:Fail
              ~summary:"the desktop app-server failed to initialize"
      in
      (true, check)

let redacted_desktop_path path =
  let rec go = function
    | [] -> Filename.basename path
    | variable :: rest -> (
        match Sys.getenv_opt variable with
        | Some home when path = home -> "$HOME"
        | Some home -> (
            match str_strip_prefix path (home ^ "/") with
            | Some relative -> Filename.concat "$HOME" relative
            | None -> go rest)
        | None -> go rest)
  in
  go [ "HOME"; "USERPROFILE" ]

(* ---- updates (doctor/updates.rs) ---- *)

let parse_version value =
  match String.split_on_char '.' (String.trim value) with
  | major :: minor :: patch :: _ -> (
      match
        ( int_of_string_opt major,
          int_of_string_opt minor,
          int_of_string_opt patch )
      with
      | Some a, Some b, Some c
        when a >= 0 && b >= 0 && c >= 0
             && String.for_all
                  (fun ch -> ch >= '0' && ch <= '9')
                  (major ^ minor ^ patch) ->
          Some (a, b, c)
      | _ -> None)
  | _ -> None

let is_newer latest current =
  match (parse_version latest, parse_version current) with
  | Some latest, Some current -> Some (latest > current)
  | _ -> None

let update_action_label = function
  | Install_npm -> "npm install -g @openai/codex"
  | Install_bun -> "bun install -g @openai/codex"
  | Install_vite_plus -> "vp install -g @openai/codex"
  | Install_pnpm -> "pnpm add -g @openai/codex"
  | Install_brew -> "brew upgrade --cask codex"
  | Install_standalone _ -> "standalone installer"
  | Install_other -> "manual or unknown"

let latest_version_source = function
  | Install_brew -> `Homebrew_cask
  | _ -> `Github_release

let github_release_version_of_tag tag =
  match str_strip_prefix tag "rust-v" with
  | Some version -> Ok version
  | None -> Error ("failed to parse latest tag " ^ tag)

let cached_version_details ~codex_home =
  let version_file = Filename.concat codex_home version_file_name in
  let details = [ "version cache: " ^ version_file ] in
  match open_in_bin version_file with
  | ic ->
      let contents =
        Fun.protect
          ~finally:(fun () -> close_in_noerr ic)
          (fun () -> really_input_string ic (in_channel_length ic))
      in
      let string_field name =
        match str_find contents ("\"" ^ name ^ "\"") with
        | None -> None
        | Some i -> (
            let rest = String.sub contents i (String.length contents - i) in
            match str_split_once rest ":" with
            | None -> None
            | Some (_, after) -> (
                let after = String.trim after in
                if str_starts_with after "\"" then
                  match str_find (String.sub after 1 (String.length after - 1)) "\"" with
                  | Some j -> Some (String.sub after 1 j)
                  | None -> None
                else None))
      in
      (match string_field "latest_version" with
      | None ->
          details
          @ [ "version cache parse: missing field `latest_version`" ]
      | Some latest ->
          details
          @ [ "cached latest version: " ^ latest ]
          @ (match string_field "last_checked_at" with
            | Some ts -> [ "last checked at: " ^ ts ]
            | None -> [])
          @
          match string_field "dismissed_version" with
          | Some v -> [ "dismissed version: " ^ v ]
          | None -> [])
  | exception Sys_error _ ->
      if Sys.file_exists version_file then
        details @ [ "version cache read: Permission denied (os error 13)" ]
      else details @ [ "version cache: missing" ]

let updates_check_from_inputs ~check_on_startup ~method_ ~codex_home
    ~managed_by_npm ~current_version ~latest_version =
  let details =
    [
      bool_detail "check for update on startup" check_on_startup;
      "update action: " ^ update_action_label method_;
    ]
    @ cached_version_details ~codex_home
    @
    if managed_by_npm then
      [ "npm update target: not inspected (PATH helpers are not executed)" ]
    else []
  in
  let status, details =
    match latest_version with
    | Ok latest ->
        ( Ok_status,
          details
          @ [
              "latest version: " ^ latest;
              (if is_newer latest current_version = Some true then
                 "latest version status: newer version is available"
               else "latest version status: current version is not older");
            ] )
    | Error err -> (Warning, details @ [ "latest version probe: " ^ err ])
  in
  with_details
    (check ~id:"updates.status" ~category:"updates" ~status
       ~summary:"update configuration is locally consistent")
    details

(* Windows Store manifest verdict (updates.rs windows_store_update):
   fields enter classified; version comparison is four-component. *)
let windows_store_update ~schema_version ~build_version ~store_product_id
    ~package_identity ~installed_version =
  if
    schema_version = 0 || store_product_id <> "9PLM9XGG6VKS"
    || package_identity <> "OpenAI.Codex"
  then
    Error
      "Windows Store update manifest does not target the production \
       application"
  else
    let version value =
      match
        List.map int_of_string_opt (String.split_on_char '.' value)
      with
      | [ Some a; Some b; Some c; Some d ] -> Some (a, b, c, d)
      | _ -> None
    in
    match version build_version with
    | None ->
        Error "Windows Store update manifest contains an invalid build version"
    | Some latest -> (
        match version installed_version with
        | None -> Error "installed Windows application has an invalid version"
        | Some installed ->
            Ok (if latest > installed then Some build_version else None))

(* ---- thread inventory (doctor/thread_inventory.rs) ---- *)

let max_parity_scan_files = 10_000
let max_rollout_header_lines = 64
let parity_sample_limit = 5
let parity_summary_limit = 8
let thread_inventory_check_id = "state.rollout_db_parity"

type rollout_audit_file = {
  audit_path : string;
  audit_key : string;
  audit_archived : bool;
  audit_thread_id : string;
}

type rollout_scan = {
  scan_files : rollout_audit_file list;
  scan_existing_keys : string list;
  scan_errors : string list;
  scan_malformed_names : string list;
  scan_reached_cap : bool;
}

let empty_rollout_scan =
  {
    scan_files = [];
    scan_existing_keys = [];
    scan_errors = [];
    scan_malformed_names = [];
    scan_reached_cap = false;
  }

let scan_candidate_count scan =
  List.length scan.scan_files + List.length scan.scan_malformed_names
  + List.length scan.scan_errors

(* normalize_for_path_comparison approximation: lexical normalization
   (., .., duplicate separators); case folding is Windows-only. *)
let normalize_path_key path =
  let absolute = str_starts_with path "/" in
  let parts =
    String.split_on_char '/' path
    |> List.fold_left
         (fun acc part ->
           match part with
           | "" | "." -> acc
           | ".." -> (
               match acc with
               | last :: rest when last <> ".." -> rest
               | _ -> if absolute then acc else ".." :: acc)
           | part -> part :: acc)
         []
    |> List.rev
  in
  (if absolute then "/" else "") ^ String.concat "/" parts

let rollout_path_key path = normalize_path_key (plain_rollout_path path)

let archived_from_rollout_path ~codex_home path =
  let key = normalize_path_key path in
  let under dir =
    let dir_key = normalize_path_key (Filename.concat codex_home dir) in
    key = dir_key || str_starts_with key (dir_key ^ "/")
  in
  if under "archived_sessions" then Some true
  else if under "sessions" then Some false
  else None

let is_uuid_like s =
  String.length s = 36
  && List.for_all
       (fun i -> s.[i] = '-')
       [ 8; 13; 18; 23 ]
  && String.for_all
       (fun c ->
         (c >= '0' && c <= '9')
         || (c >= 'a' && c <= 'f')
         || (c >= 'A' && c <= 'F')
         || c = '-')
       s

(* RolloutFileName::parse thread id (rollout_file_name.rs). *)
let thread_id_from_rollout_path path =
  let name = Filename.basename (plain_rollout_path path) in
  match
    Option.bind (str_strip_prefix name "rollout-") (fun rest ->
        str_strip_suffix rest ".jsonl")
  with
  | None -> None
  | Some core ->
      if String.length core < 20 || core.[19] <> '-' then None
      else
        let timestamp = String.sub core 0 19 in
        let ts_ok =
          timestamp.[4] = '-' && timestamp.[7] = '-' && timestamp.[10] = 'T'
          && timestamp.[13] = '-' && timestamp.[16] = '-'
          && String.for_all
               (fun c -> (c >= '0' && c <= '9') || c = '-' || c = 'T')
               timestamp
        in
        if not ts_ok then None
        else
          let ids = String.sub core 20 (String.length core - 20) in
          let thread_id, rollout_id =
            match str_split_once ids "_" with
            | Some (t, r) -> (t, r)
            | None -> (ids, ids)
          in
          if is_uuid_like thread_id && is_uuid_like rollout_id then
            Some thread_id
          else None

(* Minimal JSON field extraction for rollout header lines: the
   session_meta payload id and the envelope type.  Full RolloutItem
   decode is the protocol track's; [parse_rollout_line_ok] is the
   injected validity verdict for legacy lines. *)
let json_string_field line field =
  let needle = "\"" ^ field ^ "\"" in
  match str_find line needle with
  | None -> None
  | Some i -> (
      let rest = String.sub line i (String.length line - i) in
      match str_split_once rest ":" with
      | None -> None
      | Some (_, after) -> (
          let after = String.trim after in
          if str_starts_with after "\"" then
            let body = String.sub after 1 (String.length after - 1) in
            let rec scan j escaped =
              if j >= String.length body then None
              else if escaped then scan (j + 1) false
              else if body.[j] = '\\' then scan (j + 1) true
              else if body.[j] = '"' then Some (String.sub body 0 j)
              else scan (j + 1) false
            in
            scan 0 false
          else None))

type rollout_thread_id_result =
  | Rollout_id of string
  | Rollout_malformed_name
  | Rollout_unusable of string

(* [read_lines] returns header lines or an error string; plain files
   are read locally by default, .jsonl.zst decoding is injected by
   the protocol track (zstd reader). *)
let thread_id_from_rollout ~read_lines ~parse_rollout_line_ok path =
  match read_lines path with
  | Error err -> Rollout_unusable err
  | Ok lines ->
      let rec go remaining has_legacy_item = function
        | [] -> finish has_legacy_item
        | _ when remaining <= 0 -> finish has_legacy_item
        | line :: rest ->
            let trimmed = String.trim line in
            if trimmed = "" then go (remaining - 1) has_legacy_item rest
            else
              match json_string_field trimmed "type" with
              | Some "session_meta" ->
                  if parse_rollout_line_ok trimmed then
                    (* payload.id, falling back to the first id field *)
                    match
                      match str_split_once trimmed "\"payload\"" with
                      | Some (_, payload) -> json_string_field payload "id"
                      | None -> json_string_field trimmed "id"
                    with
                    | Some id -> Rollout_id id
                    | None ->
                        Rollout_unusable
                          (Printf.sprintf
                             "rollout at %s has invalid session metadata"
                             path)
                  else
                    Rollout_unusable
                      (Printf.sprintf
                         "rollout at %s has invalid session metadata" path)
              | _ ->
                  let has_legacy_item =
                    has_legacy_item || parse_rollout_line_ok trimmed
                  in
                  go (remaining - 1) has_legacy_item rest
      and finish has_legacy_item =
        if not has_legacy_item then
          Rollout_unusable
            (Printf.sprintf "rollout at %s has no usable header record" path)
        else
          match thread_id_from_rollout_path path with
          | Some id -> Rollout_id id
          | None -> Rollout_malformed_name
      in
      go max_rollout_header_lines false lines

let read_plain_rollout_lines path =
  match open_in_bin path with
  | ic ->
      Fun.protect
        ~finally:(fun () -> close_in_noerr ic)
        (fun () ->
          let rec go acc remaining =
            if remaining <= 0 then Ok (List.rev acc)
            else
              match input_line ic with
              | line -> go (line :: acc) (remaining - 1)
              | exception End_of_file -> Ok (List.rev acc)
          in
          go [] max_rollout_header_lines)
  | exception Sys_error msg -> Error msg

let scan_rollout_files ~read_lines ~parse_rollout_line_ok codex_home =
  let scan = ref empty_rollout_scan in
  let record_malformed path =
    if scan_candidate_count !scan >= max_parity_scan_files then
      scan := { !scan with scan_reached_cap = true }
    else (
      scan :=
        { !scan with scan_malformed_names = !scan.scan_malformed_names @ [ path ] };
      if scan_candidate_count !scan >= max_parity_scan_files then
        scan := { !scan with scan_reached_cap = true })
  in
  let record_error message =
    if scan_candidate_count !scan >= max_parity_scan_files then
      scan := { !scan with scan_reached_cap = true }
    else (
      scan := { !scan with scan_errors = !scan.scan_errors @ [ message ] };
      if scan_candidate_count !scan >= max_parity_scan_files then
        scan := { !scan with scan_reached_cap = true })
  in
  let scan_root root archived =
    let dirs = ref [ root ] in
    while !dirs <> [] && not !scan.scan_reached_cap do
      let dir = List.hd !dirs in
      dirs := List.tl !dirs;
      match Unix.opendir dir with
      | exception Unix.Unix_error (Unix.ENOENT, _, _) -> ()
      | exception Unix.Unix_error (err, _, _) ->
          record_error
            (Printf.sprintf "%s (%s)" dir (io_error_display err))
      | handle ->
          Fun.protect
            ~finally:(fun () -> Unix.closedir handle)
            (fun () ->
              let rec entries () =
                if !scan.scan_reached_cap then ()
                else
                  match Unix.readdir handle with
                  | exception End_of_file -> ()
                  | name ->
                      if name <> "." && name <> ".." then (
                        let path = Filename.concat dir name in
                        match Unix.lstat path with
                        | st when st.Unix.st_kind = Unix.S_DIR ->
                            dirs := path :: !dirs
                        | st when st.Unix.st_kind = Unix.S_REG ->
                            let logical = plain_rollout_path path in
                            if
                              is_rollout_file logical
                              && not
                                   (path <> logical
                                   && Sys.file_exists logical
                                   && not (Sys.is_directory logical))
                            then
                              if
                                scan_candidate_count !scan
                                >= max_parity_scan_files
                              then
                                scan :=
                                  { !scan with scan_reached_cap = true }
                              else (
                                let key = normalize_path_key logical in
                                scan :=
                                  {
                                    !scan with
                                    scan_existing_keys =
                                      key :: !scan.scan_existing_keys;
                                  };
                                match
                                  thread_id_from_rollout ~read_lines
                                    ~parse_rollout_line_ok path
                                with
                                | Rollout_id thread_id ->
                                    scan :=
                                      {
                                        !scan with
                                        scan_files =
                                          !scan.scan_files
                                          @ [
                                              {
                                                audit_path = path;
                                                audit_key = key;
                                                audit_archived = archived;
                                                audit_thread_id = thread_id;
                                              };
                                            ];
                                      }
                                | Rollout_malformed_name ->
                                    record_malformed path
                                | Rollout_unusable reason ->
                                    record_error
                                      (Printf.sprintf "%s (%s)" path reason))
                        | _ -> ()
                        | exception Unix.Unix_error (err, _, _) ->
                            record_error
                              (Printf.sprintf "%s (%s)" path
                                 (io_error_display err)));
                      entries ()
              in
              entries ())
    done
  in
  scan_root (Filename.concat codex_home "sessions") false;
  scan_root (Filename.concat codex_home "archived_sessions") true;
  !scan

let push_samples details label values =
  values
  |> List.filteri (fun i _ -> i < parity_sample_limit)
  |> List.fold_left
       (fun details value -> details @ [ label ^ ": " ^ value ])
       details

let count_summary values =
  let counts = ref [] in
  List.iter
    (fun value ->
      counts :=
        match List.assoc_opt value !counts with
        | None -> (value, 1) :: !counts
        | Some n -> (value, n + 1) :: List.remove_assoc value !counts)
    values;
  if !counts = [] then "none"
  else
    let entries =
      List.sort
        (fun (a_value, a_count) (b_value, b_count) ->
          if a_count <> b_count then compare b_count a_count
          else compare a_value b_value)
        !counts
    in
    let omitted =
      entries |> List.filteri (fun i _ -> i >= parity_summary_limit)
    in
    let parts =
      entries
      |> List.filteri (fun i _ -> i < parity_summary_limit)
      |> List.map (fun (value, count) -> Printf.sprintf "%s=%d" value count)
    in
    let parts =
      if omitted = [] then parts
      else
        parts
        @ [
            Printf.sprintf "other=%d across %d categories"
              (List.fold_left (fun acc (_, n) -> acc + n) 0 omitted)
              (List.length omitted);
          ]
    in
    String.concat ", " parts

let source_category source =
  (* SessionSource serde: plain string or tagged object. *)
  let trimmed = String.trim source in
  let plain =
    if str_starts_with trimmed "\"" then json_string_field ("{\"v\":" ^ trimmed ^ "}") "v"
    else None
  in
  let category_of_plain = function
    | "cli" -> Some "cli"
    | "vscode" -> Some "vscode"
    | "exec" -> Some "exec"
    | "mcp" -> Some "mcp"
    | "unknown" -> Some "unknown"
    | _ -> None
  in
  match plain with
  | Some value -> (
      match category_of_plain value with
      | Some category -> category
      | None -> "custom")
  | None ->
      if str_contains trimmed "\"custom\"" then "custom"
      else if str_contains trimmed "memory_consolidation" then
        if str_contains trimmed "subagent" || str_contains trimmed "sub_agent"
        then "subagent:memory_consolidation"
        else "internal:memory_consolidation"
      else if str_contains trimmed "guardian" then "internal:guardian"
      else if str_contains trimmed "\"review\"" then "subagent:review"
      else if str_contains trimmed "\"compact\"" then "subagent:compact"
      else if str_contains trimmed "thread_spawn" then "subagent:thread_spawn"
      else if str_contains trimmed "subagent" || str_contains trimmed "sub_agent"
      then "subagent:other"
      else if str_starts_with trimmed "{" then "unparsable"
      else
        match category_of_plain trimmed with
        | Some category -> category
        | None -> if trimmed = "" then "unparsable" else "custom"

type thread_audit_row = {
  row_id : string;
  row_rollout_path : string;
  row_archived : bool;
  row_model_provider : string;
  row_source : string;
}

let scan_incomplete_issue scan =
  {
    (issue Warning "rollout scan was incomplete or found bad files") with
    measured =
      Some
        (Printf.sprintf "%d scan errors, %d malformed names, scan cap \
                         reached: %b"
           (List.length scan.scan_errors)
           (List.length scan.scan_malformed_names)
           scan.scan_reached_cap);
    expected = Some "rollout directories are fully scannable";
    remedy =
      Some
        "Check file permissions and unexpected files under CODEX_HOME \
         sessions.";
  }

let thread_inventory_details_head ~default_provider scan =
  let active =
    List.length (List.filter (fun f -> not f.audit_archived) scan.scan_files)
  in
  let archived =
    List.length (List.filter (fun f -> f.audit_archived) scan.scan_files)
  in
  let details =
    [
      "default model provider: " ^ default_provider;
      Printf.sprintf "rollout DB active files: %d" active;
      Printf.sprintf "rollout DB archived files: %d" archived;
      Printf.sprintf "rollout DB scan errors: %d"
        (List.length scan.scan_errors);
      Printf.sprintf "rollout DB malformed file names: %d"
        (List.length scan.scan_malformed_names);
      Printf.sprintf "rollout DB scan cap reached: %b" scan.scan_reached_cap;
    ]
  in
  let details =
    push_samples details "rollout DB scan error sample" scan.scan_errors
  in
  push_samples details "rollout DB malformed file sample"
    scan.scan_malformed_names

let missing_state_db_check scan details =
  if
    scan.scan_files = [] && scan.scan_errors = []
    && scan.scan_malformed_names = [] && not scan.scan_reached_cap
  then
    with_details
      (check ~id:thread_inventory_check_id ~category:"threads"
         ~status:Ok_status
         ~summary:"no rollout/state DB inventory to compare")
      details
  else
    let summary =
      if scan.scan_files = [] then
        "rollout scan was incomplete or found bad files"
      else "state DB is missing while rollout files exist"
    in
    let c =
      with_details
        (check ~id:thread_inventory_check_id ~category:"threads"
           ~status:Warning ~summary)
        details
    in
    let issues = ref [] in
    let remediation = ref None in
    if scan.scan_files <> [] then (
      issues :=
        !issues
        @ [
            {
              (issue Warning
                 "rollout files exist but the state DB is missing")
              with
              measured =
                Some
                  (Printf.sprintf "%d rollout files"
                     (List.length scan.scan_files));
              expected = Some "state DB contains matching thread rows";
              remedy =
                Some
                  "Start Codex with no state DB present so startup \
                   backfill can create it from rollout files.";
            };
          ];
      remediation :=
        Some
          "Start Codex with no state DB present so startup backfill can \
           create it from rollout files.");
    if
      scan.scan_errors <> [] || scan.scan_malformed_names <> []
      || scan.scan_reached_cap
    then issues := !issues @ [ scan_incomplete_issue scan ];
    let c = with_issues c !issues in
    match !remediation with Some r -> with_remediation c r | None -> c

let parity_check_from_scan_and_rows ~codex_home scan rows details =
  let rows_by_key = ref [] in
  List.iter
    (fun row ->
      let key = rollout_path_key row.row_rollout_path in
      rows_by_key :=
        match List.assoc_opt key !rows_by_key with
        | None -> (key, [ row ]) :: !rows_by_key
        | Some existing ->
            (key, existing @ [ row ]) :: List.remove_assoc key !rows_by_key)
    rows;
  let missing archived =
    scan.scan_files
    |> List.filter (fun file ->
           file.audit_archived = archived
           &&
           match List.assoc_opt file.audit_key !rows_by_key with
           | None -> true
           | Some rows ->
               not
                 (List.exists
                    (fun row -> row.row_id = file.audit_thread_id)
                    rows))
    |> List.map (fun file -> file.audit_path)
  in
  let missing_active = missing false in
  let missing_archived = missing true in
  let scan_complete = not scan.scan_reached_cap in
  let stale_rows =
    if scan_complete then
      List.filter
        (fun row ->
          (not (List.mem (rollout_path_key row.row_rollout_path)
                  scan.scan_existing_keys))
          && not
               (Sys.file_exists row.row_rollout_path
               && not (Sys.is_directory row.row_rollout_path)))
        rows
    else []
  in
  let archive_mismatches =
    if scan_complete then
      List.filter
        (fun row ->
          let key = rollout_path_key row.row_rollout_path in
          let expected =
            match
              List.find_opt (fun f -> f.audit_key = key) scan.scan_files
            with
            | Some file -> Some file.audit_archived
            | None ->
                if
                  List.mem key scan.scan_existing_keys
                  || (Sys.file_exists row.row_rollout_path
                     && not (Sys.is_directory row.row_rollout_path))
                then archived_from_rollout_path ~codex_home row.row_rollout_path
                else None
          in
          match expected with
          | Some expected -> expected <> row.row_archived
          | None -> false)
        rows
    else []
  in
  let duplicate_thread_ids =
    let seen = ref [] and duplicates = ref [] in
    List.iter
      (fun file ->
        if List.mem file.audit_thread_id !seen then (
          if not (List.mem file.audit_thread_id !duplicates) then
            duplicates := file.audit_thread_id :: !duplicates)
        else seen := file.audit_thread_id :: !seen)
      scan.scan_files;
    List.sort compare !duplicates
  in
  let duplicate_db_paths =
    !rows_by_key
    |> List.filter_map (fun (key, rows) ->
           if List.length rows > 1 then Some key else None)
    |> List.sort compare
  in
  let archived_rows =
    List.length (List.filter (fun r -> r.row_archived) rows)
  in
  let count_or_skipped count =
    if scan_complete then string_of_int count
    else "skipped (scan cap reached)"
  in
  let details =
    details
    @ [
        Printf.sprintf "rollout DB rows: %d" (List.length rows);
        Printf.sprintf "rollout DB active rows: %d"
          (List.length rows - archived_rows);
        Printf.sprintf "rollout DB archived rows: %d" archived_rows;
        Printf.sprintf "rollout DB missing active rows: %d"
          (List.length missing_active);
        Printf.sprintf "rollout DB missing archived rows: %d"
          (List.length missing_archived);
        "rollout DB stale rows: " ^ count_or_skipped (List.length stale_rows);
        "rollout DB archive mismatches: "
        ^ count_or_skipped (List.length archive_mismatches);
        Printf.sprintf "rollout DB duplicate rollout thread ids: %d"
          (List.length duplicate_thread_ids);
        Printf.sprintf "rollout DB duplicate DB paths: %d"
          (List.length duplicate_db_paths);
        "rollout DB model providers: "
        ^ count_summary (List.map (fun r -> r.row_model_provider) rows);
        "rollout DB sources: "
        ^ count_summary
            (List.map (fun r -> source_category r.row_source) rows);
      ]
  in
  let details =
    push_samples details "rollout DB missing active sample" missing_active
  in
  let details =
    push_samples details "rollout DB missing archived sample" missing_archived
  in
  let details =
    push_samples details "rollout DB stale row sample"
      (List.map (fun r -> r.row_rollout_path) stale_rows)
  in
  let details =
    push_samples details "rollout DB archive mismatch sample"
      (List.map (fun r -> r.row_rollout_path) archive_mismatches)
  in
  let details =
    push_samples details "rollout DB duplicate rollout thread id sample"
      duplicate_thread_ids
  in
  let details =
    push_samples details "rollout DB duplicate DB path sample"
      duplicate_db_paths
  in
  let status =
    if
      scan.scan_errors = [] && scan.scan_malformed_names = []
      && not scan.scan_reached_cap && missing_active = []
      && missing_archived = [] && stale_rows = [] && archive_mismatches = []
      && duplicate_thread_ids = [] && duplicate_db_paths = []
    then Ok_status
    else Warning
  in
  let summary =
    if status = Ok_status then
      "rollout files and state DB thread inventory agree"
    else "rollout files and state DB thread inventory differ"
  in
  let issues = ref [] in
  if missing_active <> [] || missing_archived <> [] then
    issues :=
      !issues
      @ [
          {
            (issue Warning "rollout files are missing from the state DB") with
            measured =
              Some
                (Printf.sprintf "%d active, %d archived"
                   (List.length missing_active)
                   (List.length missing_archived));
            expected = Some "every rollout file has a matching threads row";
          };
        ];
  if stale_rows <> [] then
    issues :=
      !issues
      @ [
          {
            (issue Warning
               "state DB rows point at missing or unusable rollout files")
            with
            measured =
              Some (Printf.sprintf "%d stale rows" (List.length stale_rows));
            expected =
              Some "every state DB rollout path is a file on disk";
          };
        ];
  if archive_mismatches <> [] then
    issues :=
      !issues
      @ [
          {
            (issue Warning
               "state DB archive flags disagree with rollout file locations")
            with
            measured =
              Some
                (Printf.sprintf "%d mismatched rows"
                   (List.length archive_mismatches));
            expected =
              Some
                "rows under archived_sessions are archived and rows under \
                 sessions are active";
          };
        ];
  if duplicate_thread_ids <> [] || duplicate_db_paths <> [] then
    issues :=
      !issues
      @ [
          {
            (issue Warning "duplicate thread inventory entries found") with
            measured =
              Some
                (Printf.sprintf
                   "%d duplicate rollout thread ids, %d duplicate DB paths"
                   (List.length duplicate_thread_ids)
                   (List.length duplicate_db_paths));
            expected = Some "one rollout path and thread id per thread";
            remedy =
              Some
                "Attach the doctor report to a bug report so support can \
                 inspect samples.";
          };
        ];
  if
    scan.scan_errors <> [] || scan.scan_malformed_names <> []
    || scan.scan_reached_cap
  then issues := !issues @ [ scan_incomplete_issue scan ];
  with_issues
    (with_details
       (check ~id:thread_inventory_check_id ~category:"threads" ~status
          ~summary)
       details)
    !issues

(* Full thread-inventory check: scan locally, rows injected. *)
let thread_inventory_check_full ~codex_home ~default_provider
    ~state_db_path ~read_lines ~parse_rollout_line_ok ~rows_result =
  let scan =
    scan_rollout_files ~read_lines ~parse_rollout_line_ok codex_home
  in
  let details = thread_inventory_details_head ~default_provider scan in
  if
    not
      (Sys.file_exists state_db_path
      && not (Sys.is_directory state_db_path))
  then
    missing_state_db_check scan
      (details @ [ "rollout DB rows: skipped (state DB missing)" ])
  else
    match rows_result with
    | Error err ->
        with_issues
          (with_details
             (check ~id:thread_inventory_check_id ~category:"threads"
                ~status:Warning
                ~summary:"state database thread inventory could not be read")
             (details @ [ "rollout DB read error: " ^ err ]))
          [
            {
              (issue Warning "state DB thread rows could not be queried")
              with
              measured = Some err;
              expected = Some "readable threads table";
            };
          ]
    | Ok rows -> parity_check_from_scan_and_rows ~codex_home scan rows details

(* ---- progress (doctor/progress.rs) ---- *)

let should_show_progress ~json ~term ~stderr_is_tty =
  (not json) && stderr_is_tty && term <> Some "dumb"

type doctor_progress = {
  progress_begin : string -> unit;
  progress_heartbeat : string -> int -> unit;
  progress_finish : string -> check_status -> unit;
  progress_settle : unit -> unit;
}

let quiet_progress =
  {
    progress_begin = (fun _ -> ());
    progress_heartbeat = (fun _ _ -> ());
    progress_finish = (fun _ _ -> ());
    progress_settle = (fun () -> ());
  }

let stderr_progress () =
  let wrote_line = ref false in
  let render message =
    output_string stderr ("\r\x1b[2K" ^ message);
    flush stderr;
    wrote_line := true
  in
  {
    progress_begin = (fun label -> render ("Checking " ^ label ^ "..."));
    progress_heartbeat =
      (fun label elapsed_s ->
        render
          (Printf.sprintf "Still checking %s... %ds" label elapsed_s));
    progress_finish = (fun _ _ -> ());
    progress_settle =
      (fun () ->
        if !wrote_line then (
          output_string stderr "\r\x1b[2K";
          flush stderr;
          wrote_line := false));
  }

let doctor_progress_of ~json =
  if
    should_show_progress ~json ~term:(Sys.getenv_opt "TERM")
      ~stderr_is_tty:(Unix.isatty Unix.stderr)
  then stderr_progress ()
  else quiet_progress

(* run_sync_check / run_async_check timing + progress lifecycle. *)
let run_sync_check progress label f =
  progress.progress_begin label;
  let start = Unix.gettimeofday () in
  let check = f () in
  let duration_ms =
    int_of_float ((Unix.gettimeofday () -. start) *. 1000.0)
  in
  progress.progress_finish label check.status;
  { check with duration_ms = max 0 duration_ms }

(* run_async_check: begin/finish lifecycle and duration stamping
   match run_sync_check; the heartbeat arm fires while a future is
   still pending past the slow-check threshold, which the
   synchronous classified outcome cannot be pending for. *)
let run_async_check progress label f = run_sync_check progress label f

(* ---- disk.rs available_space (statvfs) ---- *)

external available_space_bytes : string -> int64
  = "codex_doctor_available_space"

external available_space_errno : unit -> int
  = "codex_doctor_available_space_errno"

let io_error_kind_name_of_errno = function
  | 2 -> "NotFound"
  | 13 -> "PermissionDenied"
  | 20 -> "NotADirectory"
  | 21 -> "IsADirectory"
  | 28 -> "StorageFull"
  | 30 -> "ReadOnlyFilesystem"
  | 36 -> "InvalidFilename"
  | 40 -> "FilesystemLoop"
  | _ -> "Other"

(* disk_check over real paths (disk.rs check_with_paths): CODEX_HOME
   and cwd, each measured at its first existing directory ancestor;
   a statvfs failure reports its real io error kind (errno), not a
   blanket NotFound. *)
let disk_check_paths ~codex_home ~cwd =
  disk_check_with_paths ~home:codex_home ~cwd (fun ancestor ->
      let bytes = available_space_bytes ancestor in
      if bytes < 0L then
        Error (io_error_kind_name_of_errno (available_space_errno ()))
      else Ok bytes)
