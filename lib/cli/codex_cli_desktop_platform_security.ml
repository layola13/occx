(* Desktop app launch + doctor desktop platform security.

   Upstream: cli/src/desktop_app/{mod,mac,windows}.rs and
   cli/src/doctor/desktop/{macos_security,windows_security}.rs
   (52baeae).  The decision / classification / parsing semantics are
   transcribed 1:1; the platform process boundaries (plutil,
   codesign, open, spctl, log, wevtutil) sit behind runner seams so
   the same semantics run on a Linux host with classified process
   outcomes, exactly like the other cli probe seams.  The default
   runners spawn the real platform tools; on a host without them the
   spawn failure classifies the same way upstream classifies it
   (signature verification errors out, security evidence is
   Unavailable / not visible -- never silently clean, never launched
   unverified).

   Fail-open guards pinned by the unit probes:
   - an existing app is launched only after codesign verification
     against the OpenAI team + bundle requirement succeeds;
   - a classic ChatGPT bundle (com.openai.chat) is not a Codex app;
   - gatekeeper / XProtect / Defender / AppLocker / CodeIntegrity
     blocks classify Fail, audit-only evidence Warning, and an
     unavailable reader Warning (not Ok);
   - only trusted Codex executables are reported from Windows
     security events, and rendered evidence is bounded and carries
     no raw event fields (redaction by construction). *)

module Doctor = Codex_doctor

(* ---- small string helpers (Rust str semantics) ---- *)

let starts_with s prefix =
  let n = String.length prefix in
  String.length s >= n && String.sub s 0 n = prefix

let contains s needle =
  let n = String.length needle and h = String.length s in
  let rec go i = i + n <= h && (String.sub s i n = needle || go (i + 1)) in
  n = 0 || go 0

let find_sub s needle =
  let n = String.length needle and h = String.length s in
  let rec go i =
    if i + n > h then None
    else if String.sub s i n = needle then Some i
    else go (i + 1)
  in
  if n = 0 then Some 0 else go 0

let split_once s sep =
  match find_sub s sep with
  | None -> None
  | Some i ->
      Some
        ( String.sub s 0 i,
          String.sub s (i + String.length sep)
            (String.length s - i - String.length sep) )

let rsplit_once s sep =
  let n = String.length sep and h = String.length s in
  let rec go i =
    if i < 0 then None
    else if i + n <= h && String.sub s i n = sep then
      Some (String.sub s 0 i, String.sub s (i + n) (h - i - n))
    else go (i - 1)
  in
  if n = 0 then Some (s, "") else go (h - n)

let strip_prefix s prefix =
  if starts_with s prefix then
    Some
      (String.sub s (String.length prefix)
         (String.length s - String.length prefix))
  else None

let split_on_string s sep =
  (* Rust str::split(pat): pieces between non-overlapping matches,
     including empty leading/trailing pieces. *)
  if sep = "" then [ s ]
  else
    let rec go acc rest =
      match split_once rest sep with
      | None -> List.rev (rest :: acc)
      | Some (before, after) -> go (before :: acc) after
    in
    go [] s

let lines_of s =
  (* Rust str::lines: \n or \r\n terminated, no trailing empty. *)
  let parts = String.split_on_char '\n' s in
  let parts =
    match List.rev parts with
    | "" :: rest -> List.rev rest
    | _ -> parts
  in
  List.map
    (fun line ->
      let n = String.length line in
      if n > 0 && line.[n - 1] = '\r' then String.sub line 0 (n - 1)
      else line)
    parts

(* ---- bounded process capture (platform tool runner) ---- *)

type process_output = {
  status_success : bool;
  status_display : string;
  stdout : string;
  stderr : string;
}

let exit_status_display = function
  | Unix.WEXITED code -> Printf.sprintf "exit status: %d" code
  | Unix.WSIGNALED signal -> Printf.sprintf "signal: %d" signal
  | Unix.WSTOPPED signal -> Printf.sprintf "stopped: %d" signal

(* Spawn [argv] with null stdin, capture stdout/stderr up to
   [max_bytes]+1 each (truncation stays detectable, as upstream),
   kill after [timeout_s].  None on spawn failure or timeout --
   upstream run_command / query_channel classify both as
   unavailable, never as success. *)
let run_capture ~timeout_s ~max_bytes argv =
  match argv with
  | [] -> None
  | prog :: _ -> (
      let out_r, out_w = Unix.pipe () in
      let err_r, err_w = Unix.pipe () in
      let dev_null = Unix.openfile "/dev/null" [ Unix.O_RDONLY ] 0 in
      let pid =
        try
          Some
            (Unix.create_process prog (Array.of_list argv) dev_null out_w
               err_w)
        with Unix.Unix_error _ -> None
      in
      Unix.close dev_null;
      Unix.close out_w;
      Unix.close err_w;
      match pid with
      | None ->
          Unix.close out_r;
          Unix.close err_r;
          None
      | Some pid ->
          Unix.set_nonblock out_r;
          Unix.set_nonblock err_r;
          let out_buf = Buffer.create 4096 in
          let err_buf = Buffer.create 4096 in
          let chunk = Bytes.create 8192 in
          let deadline = Unix.gettimeofday () +. timeout_s in
          let drain fd buf =
            let rec go () =
              if Buffer.length buf > max_bytes then false
              else
                match Unix.read fd chunk 0 (Bytes.length chunk) with
                | 0 -> false
                | n ->
                    Buffer.add_subbytes buf chunk 0 n;
                    go ()
                | exception Unix.Unix_error (Unix.EAGAIN, _, _) -> true
                | exception Unix.Unix_error _ -> false
            in
            go ()
          in
          let rec loop out_open err_open =
            let out_open = out_open && drain out_r out_buf in
            let err_open = err_open && drain err_r err_buf in
            match Unix.waitpid [ Unix.WNOHANG ] pid with
            | 0, _ ->
                if Unix.gettimeofday () >= deadline then (
                  (try Unix.kill pid Sys.sigkill
                   with Unix.Unix_error _ -> ());
                  (try ignore (Unix.waitpid [] pid)
                   with Unix.Unix_error _ -> ());
                  None)
                else (
                  Unix.sleepf 0.005;
                  loop out_open err_open)
            | _, status ->
                ignore (drain out_r out_buf);
                ignore (drain err_r err_buf);
                Some
                  {
                    status_success = status = Unix.WEXITED 0;
                    status_display = exit_status_display status;
                    stdout = Buffer.contents out_buf;
                    stderr = Buffer.contents err_buf;
                  }
            | exception Unix.Unix_error _ -> None
          in
          let result = loop true true in
          Unix.close out_r;
          Unix.close err_r;
          result)

(* ---- desktop_app shared: codex://threads/new deep link ---- *)

(* url::form_urlencoded byte serializer: alphanumerics and
   '*', '-', '.', '_' pass through, space becomes '+', every other
   byte is %XX uppercase. *)
let form_urlencode value =
  let buf = Buffer.create (String.length value) in
  String.iter
    (fun c ->
      if
        (c >= 'a' && c <= 'z')
        || (c >= 'A' && c <= 'Z')
        || (c >= '0' && c <= '9')
        || c = '*' || c = '-' || c = '.' || c = '_'
      then Buffer.add_char buf c
      else if c = ' ' then Buffer.add_char buf '+'
      else Buffer.add_string buf (Printf.sprintf "%%%02X" (Char.code c)))
    value;
  Buffer.contents buf

let codex_new_thread_url workspace =
  "codex://threads/new?path=" ^ form_urlencode workspace

(* ---- desktop_app/windows.rs ---- *)

let codex_windows_installer_url =
  "https://get.microsoft.com/installer/download/9PLM9XGG6VKS?cid=website_cta_psi"

let codex_microsoft_store_web_url =
  "https://apps.microsoft.com/detail/9plm9xgg6vks"

(* display_workspace_path: strip the verbatim prefix for display,
   preserving the UNC form; the deep link keeps the verbatim path. *)
let display_workspace_path path =
  match strip_prefix path "\\\\?\\UNC\\" with
  | Some rest -> "\\\\" ^ rest
  | None -> (
      match strip_prefix path "\\\\?\\" with
      | Some rest -> rest
      | None -> path)

(* codex_app_is_installed classification: spawn failure is an error
   (context "failed to invoke `powershell.exe`"), a failed query is
   simply not-installed, success needs a non-empty trimmed AppID. *)
let windows_app_installed_of_output = function
  | None -> Error "failed to invoke `powershell.exe`"
  | Some output ->
      if not output.status_success then Ok false
      else Ok (String.trim output.stdout <> "")

let windows_open_url_of_output url = function
  | None -> Error (Printf.sprintf "failed to open %s" url)
  | Some output ->
      if output.status_success then Ok ()
      else
        Error
          (Printf.sprintf "failed to open %s with %s" url
             output.status_display)

(* ---- desktop_app/mac.rs ---- *)

let codex_bundle_identifier = "com.openai.codex"
let openai_apple_team_identifier = "2DC432GLL2"
let codex_dmg_url_arm64 =
  "https://persistent.oaistatic.com/codex-app-prod/Codex.dmg"

let codex_dmg_url_x64 =
  "https://persistent.oaistatic.com/codex-app-prod/Codex-latest-x64.dmg"

let codex_app_search_dirs ~home =
  "/Applications"
  :: (match home with
     | Some home -> [ Filename.concat home "Applications" ]
     | None -> [])

let read_file_opt path =
  try
    let ic = open_in_bin path in
    let len = in_channel_length ic in
    let content = really_input_string ic len in
    close_in ic;
    Some content
  with Sys_error _ | End_of_file -> None

(* plutil -extract CFBundleIdentifier raw: the string value of that
   key in Contents/Info.plist.  Missing/unreadable/malformed plist
   classifies as not-a-Codex-bundle, same as a failed plutil run. *)
let bundle_identifier_of_plist plist =
  match split_once plist "<key>CFBundleIdentifier</key>" with
  | None -> None
  | Some (_, rest) -> (
      match split_once rest "<string>" with
      | None -> None
      | Some (_, rest) -> (
          match split_once rest "</string>" with
          | None -> None
          | Some (value, _) -> Some value))

let is_codex_app_bundle app_path =
  Sys.file_exists app_path && Sys.is_directory app_path
  &&
  match
    read_file_opt (Filename.concat app_path "Contents/Info.plist")
  with
  | None -> false
  | Some plist ->
      bundle_identifier_of_plist plist
      |> Option.map String.trim
      = Some codex_bundle_identifier

(* find_existing_codex_app_path: per directory, ChatGPT.app before
   Codex.app; first bundle whose identifier matches wins. *)
let find_existing_codex_app_path applications_dirs =
  let candidates =
    List.concat_map
      (fun dir ->
        [
          Filename.concat dir "ChatGPT.app";
          Filename.concat dir "Codex.app";
        ])
      applications_dirs
  in
  List.find_opt is_codex_app_bundle candidates

let codesign_requirement =
  Printf.sprintf
    "identifier \"%s\" and anchor apple generic and certificate \
     leaf[subject.OU] = \"%s\""
    codex_bundle_identifier openai_apple_team_identifier

let codesign_argv app_path =
  [
    "/usr/bin/codesign";
    "--verify";
    "--deep";
    "--strict";
    "-R=" ^ codesign_requirement;
    app_path;
  ]

(* verify_codex_app_bundle over a classified codesign outcome:
   spawn failure is the anyhow context, a non-zero verify (unsigned,
   ad-hoc, or another team's signature) is the bail message with
   the trimmed stderr appended. *)
let verify_codex_app_bundle_of_output app_path = function
  | None -> Error "failed to verify Desktop app signature"
  | Some output ->
      if output.status_success then Ok ()
      else
        Error
          (Printf.sprintf
             "Desktop app at %s failed OpenAI signature verification \
              (team %s, bundle %s): %s"
             app_path openai_apple_team_identifier
             codex_bundle_identifier (String.trim output.stderr))

let verify_codex_app_bundle app_path =
  verify_codex_app_bundle_of_output app_path
    (run_capture ~timeout_s:120.0 ~max_bytes:(1024 * 1024)
       (codesign_argv app_path))

(* open_codex_app: verification gates the launch -- on verification
   failure the open runner is never invoked. *)
let open_codex_app_with ~verify ~open_runner ~emit app_path workspace =
  match verify app_path with
  | Error _ as err -> err
  | Ok () ->
      emit (Printf.sprintf "Opening workspace %s..." workspace);
      let url = codex_new_thread_url workspace in
      (match open_runner app_path url with
       | None -> Error "failed to invoke `open`"
       | Some output ->
           if output.status_success then Ok ()
           else
             Error
               (Printf.sprintf "`open -a %s %s` exited with %s" app_path
                  url output.status_display))

let open_codex_app ~emit app_path workspace =
  open_codex_app_with ~verify:verify_codex_app_bundle
    ~open_runner:(fun app_path url ->
      run_capture ~timeout_s:120.0 ~max_bytes:(1024 * 1024)
        [ "open"; "-a"; app_path; url ])
    ~emit app_path workspace

(* parse_hdiutil_attach_mount_point: first line mentioning
   /Volumes/; tab-separated form takes the last field (mount points
   may contain spaces), otherwise the first /Volumes/ field. *)
let parse_hdiutil_attach_mount_point output =
  let rec go = function
    | [] -> None
    | line :: rest ->
        if not (contains line "/Volumes/") then go rest
        else
          (match rsplit_once line "\t" with
           | Some (_, mount) -> Some (String.trim mount)
           | None ->
               String.split_on_char ' ' line
               |> List.concat_map (String.split_on_char '\t')
               |> List.find_opt (fun field ->
                      starts_with field "/Volumes/"))
  in
  go (lines_of output)

(* find_codex_app_in_mount: direct Codex.app first, else the first
   .app directory entry; error wording exact. *)
let find_codex_app_in_mount_with ~is_dir ~read_dir mount_point =
  let direct = Filename.concat mount_point "Codex.app" in
  if is_dir direct then Ok direct
  else
    match read_dir mount_point with
    | Error () ->
        Error (Printf.sprintf "failed to read %s" mount_point)
    | Ok entries -> (
        let app =
          List.find_opt
            (fun entry ->
              let path = Filename.concat mount_point entry in
              Filename.check_suffix entry ".app" && is_dir path)
            entries
        in
        match app with
        | Some entry -> Ok (Filename.concat mount_point entry)
        | None ->
            Error
              (Printf.sprintf "no .app bundle found at %s" mount_point))

(* ---- doctor/desktop/macos_security.rs ---- *)

let macos_probe_timeout_s = 10.0
let macos_max_output_bytes = 256 * 1024

let macos_security_log_predicate =
  "(process == 'syspolicyd' OR process == 'AppleSystemPolicy' OR \
   process BEGINSWITH 'XProtect' OR subsystem BEGINSWITH \
   'com.apple.syspolicy' OR subsystem CONTAINS[c] 'XProtect' OR \
   subsystem == 'com.apple.security.assessment') AND (eventMessage \
   CONTAINS[c] 'codex' OR eventMessage CONTAINS[c] 'chatgpt' OR \
   eventMessage CONTAINS[c] '.plugin-appserver' OR eventMessage \
   CONTAINS[c] '100024' OR eventMessage CONTAINS[c] 'EMFILE' OR \
   eventMessage CONTAINS[c] 'ENFILE' OR eventMessage CONTAINS[c] \
   'too many open files' OR eventMessage CONTAINS[c] 'Unexpected \
   Xprotect assessment')"

(* Evidence ordering upstream: Clear < Audit < Exhausted < Blocked
   < Malware < Unavailable (derived Ord). *)
type macos_evidence =
  | Mac_clear
  | Mac_audit
  | Mac_exhausted
  | Mac_blocked
  | Mac_malware
  | Mac_unavailable

let macos_evidence_rank = function
  | Mac_clear -> 0
  | Mac_audit -> 1
  | Mac_exhausted -> 2
  | Mac_blocked -> 3
  | Mac_malware -> 4
  | Mac_unavailable -> 5

let macos_evidence_max a b =
  if macos_evidence_rank a >= macos_evidence_rank b then a else b

let macos_is_truncated output =
  String.length output.stdout > macos_max_output_bytes
  || String.length output.stderr > macos_max_output_bytes

(* classify_gatekeeper: missing/truncated output is Unavailable
   (never Clear); success is Clear; failure is Blocked only with
   actionable rejection evidence in stderr. *)
let classify_gatekeeper = function
  | None -> Mac_unavailable
  | Some output ->
      if macos_is_truncated output then Mac_unavailable
      else if output.status_success then Mac_clear
      else
        let error = String.lowercase_ascii output.stderr in
        if contains error "rejected" || contains error "no usable signature"
        then Mac_blocked
        else Mac_unavailable

(* classify_security_events: only lines naming a Codex surface
   count, explicit not-blocked/not-denied lines are skipped, and
   the strongest event wins.  Exhaustion is checked before audit /
   malware / blocked wording on the same line, as upstream. *)
let classify_security_events output =
  let any line values = List.exists (contains line) values in
  List.fold_left
    (fun evidence raw_line ->
      let line = String.lowercase_ascii raw_line in
      if
        (not
           (any line
              [
                "com.openai.codex";
                "codex.app";
                "chatgpt.app";
                ".plugin-appserver";
                "codex-command-runner";
              ]))
        || any line [ "not blocked"; "not denied" ]
      then evidence
      else
        let event =
          if
            any line
              [ "100024"; "emfile"; "enfile"; "too many open files" ]
          then Mac_exhausted
          else if any line [ "would block"; "would deny" ] then Mac_audit
          else if
            any line
              [
                "xp_malware_detected";
                "xp_malware_remediated";
                "malware detected";
                "malware blocked";
                "malware removed";
                "remediat";
              ]
          then Mac_malware
          else if
            any line
              [
                "blocked";
                "denied";
                "rejected";
                "notarization failed";
                "signature invalid";
                "execution prevented";
                "unexpected xprotect assessment";
                "damaged and";
              ]
          then Mac_blocked
          else if contains line "audit" then Mac_audit
          else Mac_clear
        in
        macos_evidence_max evidence event)
    Mac_clear (lines_of output)

(* inspect_security_events classification: failed/missing log run is
   Unavailable; truncated output downgrades weak evidence to
   Unavailable but keeps Exhausted-or-stronger findings. *)
let macos_events_evidence_of_output = function
  | None -> Mac_unavailable
  | Some output ->
      if not output.status_success then Mac_unavailable
      else
        let evidence = classify_security_events output.stdout in
        if
          macos_is_truncated output
          && macos_evidence_rank evidence
             < macos_evidence_rank Mac_exhausted
        then Mac_unavailable
        else evidence

let desktop_security_check ~status ~summary =
  Doctor.check ~id:"desktop.security.enforcement" ~category:"desktop"
    ~status ~summary

(* enforcement_check: malware > gatekeeper-blocked > event-blocked
   > exhausted > audit > gatekeeper-unavailable >
   history-unavailable > ok with the gatekeeper detail. *)
let macos_enforcement_check gatekeeper events =
  let open Doctor in
  let warned status summary remedy =
    with_remediation
      (desktop_security_check ~status ~summary)
      remedy
  in
  if events = Mac_malware then
    warned Fail
      "macos XProtect blocked or remediated the desktop application"
      "collect the XProtect detection and ask your security \
       administrator to review the official Codex installation"
  else if gatekeeper = Mac_blocked then
    warned Fail "macos gatekeeper rejected the desktop application"
      "ask your security administrator to review the application policy"
  else if events = Mac_blocked then
    warned Fail
      "a recent macos security event blocked the desktop application"
      "ask your security administrator to review the matching \
       prevention event"
  else if events = Mac_exhausted then
    warned Warning
      "macos system-policy diagnostics indicate file descriptor \
       exhaustion"
      "restart your Mac, retry Codex once, and contact support if the \
       problem returns"
  else if events = Mac_audit then
    warned Warning "recent desktop security events are audit-only"
      "ask your security administrator to verify the application policy"
  else if gatekeeper = Mac_unavailable then
    warned Warning "the desktop security assessment was unavailable"
      "check access to macos gatekeeper diagnostics"
  else if events = Mac_unavailable then
    warned Warning
      "recent macos security enforcement history was unavailable"
      "check access to macos unified security logs and rerun codex \
       doctor"
  else
    with_details
      (desktop_security_check ~status:Ok_status
         ~summary:
           "the desktop application passed available macos security \
            assessments")
      [ "gatekeeper: accepted" ]

(* ---- doctor/desktop/windows_security.rs ---- *)

let windows_max_events_per_channel = 256
let windows_max_rendered_events = 16
let windows_max_event_output_bytes = 2 * 1024 * 1024

type windows_channel = {
  channel_source : string;
  channel_name : string;
  channel_event_ids : int list;
}

let windows_channels =
  [
    {
      channel_source = "microsoft_defender";
      channel_name = "Microsoft-Windows-Windows Defender/Operational";
      channel_event_ids =
        [ 1006; 1007; 1116; 1117; 1121; 1122; 1123; 1124; 1125; 1126;
          1127; 1128 ];
    };
    {
      channel_source = "applocker";
      channel_name = "Microsoft-Windows-AppLocker/EXE and DLL";
      channel_event_ids = [ 8003; 8004 ];
    };
    {
      channel_source = "applocker";
      channel_name = "Microsoft-Windows-AppLocker/Packaged app-Execution";
      channel_event_ids = [ 8021; 8022 ];
    };
    {
      channel_source = "applocker";
      channel_name = "Microsoft-Windows-AppLocker/MSI and Script";
      channel_event_ids = [ 8006; 8007 ];
    };
    {
      channel_source = "windows_app_control";
      channel_name = "Microsoft-Windows-CodeIntegrity/Operational";
      channel_event_ids = [ 3076; 3077 ];
    };
  ]

(* wevtutil query argv for one channel (7-day window, newest first,
   bounded count, XML). *)
let windows_channel_query_argv ~wevtutil channel =
  let events =
    channel.channel_event_ids
    |> List.map (Printf.sprintf "EventID=%d")
    |> String.concat " or "
  in
  [
    wevtutil;
    "qe";
    channel.channel_name;
    Printf.sprintf
      "/q:*[System[(%s) and TimeCreated[timediff(@SystemTime) <= \
       604800000]]]"
      events;
    Printf.sprintf "/c:%d" windows_max_events_per_channel;
    "/rd:true";
    "/f:xml";
  ]

type windows_evidence = Doctor.check_status * string

(* event_target: only trusted Codex executables are reported.
   codex.exe / codex-desktop.exe / the sandbox helpers match by
   name; ChatGPT.exe / electron.exe / rg.exe need a trusted
   location (OpenAI.Codex_* package or openai\codex path pair);
   any other file inside the package is the package target. *)
let windows_event_target value =
  let value = String.lowercase_ascii value in
  let parts =
    value
    |> String.map (fun c -> if c = '\\' then '/' else c)
    |> String.split_on_char '/'
    |> List.map String.trim
  in
  match List.rev parts with
  | [] -> None
  | name :: _ ->
      let package =
        List.exists (fun part -> starts_with part "openai.codex_") parts
      in
      let rec trusted_pair = function
        | "openai" :: "codex" :: _ -> true
        | _ :: rest -> trusted_pair rest
        | [] -> false
      in
      let trusted = package || trusted_pair parts in
      (match name with
       | "codex-windows-sandbox-setup.exe" -> Some "sandbox_setup"
       | "codex-command-runner.exe" -> Some "command_runner"
       | "codex.exe" -> Some "codex"
       | "codex-desktop.exe" -> Some "codex_desktop"
       | ("chatgpt.exe" | "electron.exe") when trusted ->
           Some "codex_desktop"
       | "rg.exe" when trusted -> Some "ripgrep"
       | _ when package -> Some "codex_desktop_package"
       | _ -> None)

let xml_element xml name =
  match split_once xml ("<" ^ name) with
  | None -> None
  | Some (_, rest) -> (
      match split_once rest ">" with
      | None -> None
      | Some (_, rest) -> (
          match split_once rest ("</" ^ name ^ ">") with
          | None -> None
          | Some (value, _) -> Some (String.trim value)))

let xml_data_value xml name =
  match split_once xml (Printf.sprintf "Name=\"%s\"" name) with
  | None -> None
  | Some (_, rest) -> (
      match split_once rest ">" with
      | None -> None
      | Some (_, rest) -> (
          match split_once rest "</Data>" with
          | None -> None
          | Some (value, _) -> Some (String.trim value)))

(* defender_action for remediation events (1007/1117): quarantine
   and clean/remove/block fail, allow/ignore/none are Ok, anything
   else (including a missing action) stays a detection warning. *)
let windows_defender_action event =
  let open Doctor in
  let action =
    [ "Action Name"; "ActionName"; "Action"; "Action ID"; "ActionID" ]
    |> List.find_map (xml_data_value event)
    |> Option.fold ~none:(xml_element event "ActionName") ~some:Option.some
    |> Option.value ~default:""
    |> String.lowercase_ascii
  in
  match action with
  | "quarantine" | "2" -> (Fail, "quarantined")
  | "clean" | "remove" | "block" | "1" | "3" | "10" -> (Fail, "blocked")
  | "allow" | "ignore" | "none" | "no action" | "user defined" | "6"
  | "8" | "9" | "11" ->
      (Ok_status, "allowed")
  | _ -> (Warning, "detected")

(* parse_events: at most MAX_EVENTS_PER_CHANNEL events, ids outside
   the channel set dropped, target from the first trusted Data /
   named element, detail rendered from classified fields only --
   raw event data (user, paths) never reaches the check. *)
let windows_parse_events xml channel =
  let open Doctor in
  let events = split_on_string xml "</Event>" in
  let events =
    List.filteri (fun i _ -> i < windows_max_events_per_channel) events
  in
  List.filter_map
    (fun event ->
      match xml_element event "EventID" with
      | None -> None
      | Some id_text -> (
          match int_of_string_opt id_text with
          | None -> None
          | Some id ->
              if not (List.mem id channel.channel_event_ids) then None
              else
                let data_values =
                  match split_on_string event "<Data" with
                  | _ :: rest ->
                      List.filter_map
                        (fun data ->
                          match split_once data ">" with
                          | None -> None
                          | Some (_, rest) -> (
                              match split_once rest "</Data>" with
                              | None -> None
                              | Some (value, _) -> Some value))
                        rest
                  | [] -> []
                in
                let named_values =
                  [
                    "FilePath";
                    "FileName";
                    "Image";
                    "PackageName";
                    "PackageFamilyName";
                  ]
                  |> List.filter_map (xml_element event)
                in
                let target =
                  List.find_map windows_event_target
                    (data_values @ named_values)
                in
                (match target with
                 | None -> None
                 | Some target -> (
                     match split_once event "SystemTime=\"" with
                     | None -> None
                     | Some (_, rest) -> (
                         match split_once rest "\"" with
                         | None -> None
                         | Some (timestamp, _) -> (
                             let classified =
                               match id with
                               | 1121 | 1123 | 1126 | 1127 | 8004 | 8007
                               | 8022 | 3077 ->
                                   Some (Fail, "blocked")
                               | 1122 | 1124 | 1125 | 1128 | 8003 | 8006
                               | 8021 | 3076 ->
                                   Some (Warning, "audited")
                               | 1006 | 1116 -> Some (Warning, "detected")
                               | 1007 | 1117 ->
                                   Some (windows_defender_action event)
                               | _ -> None
                             in
                             match classified with
                             | None -> None
                             | Some (status, action) ->
                                 Some
                                   ( status,
                                     Printf.sprintf
                                       "source: %s; event: %d; target: \
                                        %s; action: %s; time: %s"
                                       channel.channel_source id target
                                       action timestamp )))))))
    events

(* classify: no visible channel is Warning (an unavailable reader
   is not clean); Ok with a missing channel reports incomplete
   coverage; rendered details are capped, status is the worst
   event, remediation attaches to any non-Ok check. *)
let windows_classify channels =
  let open Doctor in
  let visible = List.exists Option.is_some channels in
  let status = ref (if visible then Ok_status else Warning) in
  let details = ref [] in
  List.iter
    (function
      | None -> ()
      | Some events ->
          List.iter
            (fun (event_status, detail) ->
              status := worst_status !status event_status;
              if List.length !details < windows_max_rendered_events then
                details := !details @ [ detail ])
            events)
    channels;
  let summary =
    match (!status, visible) with
    | Ok_status, _ when List.exists Option.is_none channels ->
        "security event coverage is incomplete"
    | Ok_status, _ ->
        "no locally visible recent Codex security enforcement was found"
    | Warning, false -> "security event channels could not be inspected"
    | Warning, true ->
        "recent Codex security audit or detection requires review"
    | Fail, _ -> "endpoint security blocked or quarantined a Codex executable"
  in
  let check =
    with_details
      (desktop_security_check ~status:!status ~summary)
      !details
  in
  if !status <> Ok_status then
    with_remediation check
      "ask your organization's security administrator to review \
       endpoint security events and the approved Codex application \
       policy"
  else check

(* collect over a channel-query seam: no SystemRoot means no reader
   at all (classify [] -> Warning); each channel query that fails,
   times out, or overflows the output bound is None (not visible). *)
let windows_collect_with ~system_root ~query_channel =
  match system_root with
  | None -> windows_classify []
  | Some system_root ->
      let wevtutil =
        system_root ^ "\\System32\\wevtutil.exe"
      in
      windows_classify
        (List.map (query_channel ~wevtutil) windows_channels)

let windows_query_channel_real ~wevtutil channel =
  match
    run_capture ~timeout_s:10.0
      ~max_bytes:windows_max_event_output_bytes
      (windows_channel_query_argv ~wevtutil channel)
  with
  | Some output
    when output.status_success
         && String.length output.stdout
            <= windows_max_event_output_bytes ->
      Some (windows_parse_events output.stdout channel)
  | _ -> None

let windows_collect ~system_root =
  windows_collect_with ~system_root
    ~query_channel:windows_query_channel_real
