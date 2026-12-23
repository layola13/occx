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
   (network, auth, sandbox helpers, thread inventory) are integration
   work; their ids/categories/summaries surface is recorded here.

   STUB: live check producers in doctor.rs + doctor/*.rs (probing
   config/auth/network/runtime); report model + rendering below is
   the transcribed surface they feed. *)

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
