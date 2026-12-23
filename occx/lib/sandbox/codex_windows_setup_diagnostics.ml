(* Windows setup diagnostics, sandbox log, no-network env,
   bwrap warning and execpolicy migration residual semantics.
   Round-26 census exact-name misses, transcribed as pure
   decisions. Upstream (codex 52baeae): windows-sandbox-rs/src/
   setup_error.rs (295), logging.rs (284), env.rs (177),
   path_normalization.rs (31), wfp/loopback.rs (66);
   sandboxing/src/bwrap.rs warning arm (576);
   execpolicy/src/sandbox_migration.rs (123); utils/string
   sanitize_metric_tag_value. No file, registry, WFP, or
   process effect runs here: filesystem results enter as
   injected outcomes and effects leave as plans, matching the
   platform-golden class in Codex_sandbox_surface_census.
   Reuse (copy-style): env-list shape from Codex_spawn_exec,
   setup-error code taxonomy from Codex_platform_exec. ococ
   has no windows-sandbox equivalent. Verbatim copy: paths,
   wordings, bounds, env keys/values, stub bytes. *)
(* ---- setup_error.rs ---- *)
let sandbox_dir_name = ".sandbox"
let setup_error_filename = "setup_error.json"
let join_path base name =
  if base = "" then name
  else if base.[String.length base - 1] = '/' then base ^ name
  else base ^ "/" ^ name
let sandbox_dir codex_home = join_path codex_home sandbox_dir_name
let setup_error_path codex_home =
  join_path (sandbox_dir codex_home) setup_error_filename
type fs_outcome = Fs_ok | Fs_not_found | Fs_error of string
(* clear_setup_error_report: NotFound is success, other errors
   carry "remove {path}" context. *)
let clear_setup_error_report codex_home remove_outcome =
  match remove_outcome with
  | Fs_ok | Fs_not_found -> Ok ()
  | Fs_error e ->
      Error
        (Printf.sprintf "remove %s: %s" (setup_error_path codex_home) e)
(* write_setup_error_report order: create sandbox dir, pretty
   JSON, write; contexts verbatim. *)
let write_setup_error_report_plan codex_home =
  [ "create_dir_all " ^ sandbox_dir codex_home;
    "create sandbox dir " ^ sandbox_dir codex_home;
    "serde_json::to_vec_pretty";
    "write " ^ setup_error_path codex_home ]
let write_setup_error_report codex_home create_outcome write_outcome =
  match create_outcome with
  | Fs_error e ->
      Error
        (Printf.sprintf "create sandbox dir %s: %s"
           (sandbox_dir codex_home) e)
  | Fs_ok | Fs_not_found -> (
      match write_outcome with
      | Fs_error e ->
          Error
            (Printf.sprintf "write %s: %s"
               (setup_error_path codex_home) e)
      | Fs_ok | Fs_not_found -> Ok ())
(* read_setup_error_report: NotFound is None, parse errors carry
   "parse {path}", read errors "read {path}". *)
let read_setup_error_report codex_home read_outcome parse_outcome =
  match read_outcome with
  | Fs_not_found -> Ok None
  | Fs_error e ->
      Error
        (Printf.sprintf "read %s: %s" (setup_error_path codex_home) e)
  | Fs_ok -> (
      match parse_outcome with
      | Ok report -> Ok (Some report)
      | Error e ->
          Error
            (Printf.sprintf "parse %s: %s"
               (setup_error_path codex_home) e))
let extract_failure failure_chain =
  List.find_opt (fun (is_setup_failure, _) -> is_setup_failure)
    failure_chain
  |> Option.map snd
(* redact_username_segments: split on both separators, replace
   whole segments equal to a username (case-insensitive on
   Windows, exact elsewhere) with <user>, keep separators. *)
let redact_username_segments ~windows value usernames =
  if usernames = [] then value
  else
    let segments = ref [] in
    let separators = ref [] in
    let current = Buffer.create 16 in
    String.iter
      (fun ch ->
        if ch = '\\' || ch = '/' then begin
          segments := Buffer.contents current :: !segments;
          Buffer.clear current;
          separators := ch :: !separators
        end
        else Buffer.add_char current ch)
      value;
    segments := Buffer.contents current :: !segments;
    let segments = List.rev !segments in
    let separators = List.rev !separators in
    let matches segment =
      List.exists
        (fun name ->
          if windows then
            String.lowercase_ascii segment
            = String.lowercase_ascii name
          else segment = name)
        usernames
    in
    let segments =
      List.map
        (fun segment -> if matches segment then "<user>" else segment)
        segments
    in
    let buf = Buffer.create (String.length value) in
    List.iteri
      (fun i segment ->
        Buffer.add_string buf segment;
        match List.nth_opt separators i with
        | Some sep -> Buffer.add_char buf sep
        | None -> ())
      segments;
    Buffer.contents buf
let collect_usernames username_env user_env =
  let nonempty = function
    | Some v when String.trim v <> "" -> Some v
    | _ -> None
  in
  let names =
    match nonempty username_env with Some v -> [ v ] | None -> []
  in
  match nonempty user_env with
  | Some v
    when not
           (List.exists
              (fun existing ->
                String.lowercase_ascii existing
                = String.lowercase_ascii v)
              names) ->
      names @ [ v ]
  | _ -> names
let redact_home_paths ~windows ~username_env ~user_env value =
  redact_username_segments ~windows value
    (collect_usernames username_env user_env)
(* utils/string sanitize_metric_tag_value: keep [A-Za-z0-9._-/],
   everything else '_', trim '_', unspecified when no
   alphanumeric survives, cap 256 bytes. *)
let sanitize_metric_tag_value value =
  let sanitized =
    String.map
      (fun ch ->
        if
          (ch >= 'a' && ch <= 'z')
          || (ch >= 'A' && ch <= 'Z')
          || (ch >= '0' && ch <= '9')
          || ch = '.' || ch = '_' || ch = '-' || ch = '/'
        then ch
        else '_')
      value
  in
  let n = String.length sanitized in
  let rec lo i = if i < n && sanitized.[i] = '_' then lo (i + 1) else i in
  let rec hi i =
    if i > 0 && sanitized.[i - 1] = '_' then hi (i - 1) else i
  in
  let a = lo 0 and b = hi n in
  let trimmed = if b <= a then "" else String.sub sanitized a (b - a) in
  let has_alnum =
    String.exists
      (fun ch ->
        (ch >= 'a' && ch <= 'z')
        || (ch >= 'A' && ch <= 'Z')
        || (ch >= '0' && ch <= '9'))
      trimmed
  in
  if trimmed = "" || not has_alnum then "unspecified"
  else if String.length trimmed <= 256 then trimmed
  else String.sub trimmed 0 256
let sanitize_setup_metric_tag_value ~windows ~username_env ~user_env
    value =
  sanitize_metric_tag_value
    (redact_home_paths ~windows ~username_env ~user_env value)
(* ---- logging.rs ---- *)
let log_command_preview_limit = 200
let log_file_prefix = "sandbox"
let log_file_suffix = "log"
let max_log_files = 90
let exe_label current_exe =
  match current_exe with
  | Some path ->
      let name =
        match String.rindex_opt path '/' with
        | Some i ->
            String.sub path (i + 1) (String.length path - i - 1)
        | None -> (
            match String.rindex_opt path '\\' with
            | Some i ->
                String.sub path (i + 1)
                  (String.length path - i - 1)
            | None -> path)
      in
      if name = "" then "proc" else name
  | None -> "proc"
let take_bytes_at_char_boundary s limit =
  if String.length s <= limit then s
  else
    let rec back i =
      if i <= 0 then 0
      else if Char.code s.[i] land 0xC0 = 0x80 then back (i - 1)
      else i
    in
    String.sub s 0 (back limit)
let preview command =
  let joined = String.concat " " command in
  if String.length joined <= log_command_preview_limit then joined
  else take_bytes_at_char_boundary joined log_command_preview_limit
let log_file_path_for_utc_date base_dir date =
  join_path base_dir
    (Printf.sprintf "%s.%s.%s" log_file_prefix date log_file_suffix)
let current_log_file_path base_dir utc_date =
  log_file_path_for_utc_date base_dir utc_date
let current_log_file_path_for_codex_home codex_home utc_date =
  current_log_file_path (sandbox_dir codex_home) utc_date
let log_writer_plan base_dir_is_dir =
  if not base_dir_is_dir then None
  else
    Some
      [ "rotation DAILY";
        "filename_prefix " ^ log_file_prefix;
        "filename_suffix " ^ log_file_suffix;
        Printf.sprintf "max_log_files %d" max_log_files ]
(* Setup-log slot: uninitialized, retained handle, or released
   (initialized-but-empty, never falls back to a pathname). *)
type setup_log_slot = Setup_log_uninitialized | Setup_log_retained
                      | Setup_log_released
let setup_log_writer_decision = function
  | Setup_log_retained -> "clone setup log"
  | Setup_log_uninitialized -> "create_temporary_file .log; clone setup log"
  | Setup_log_released -> "create_temporary_file .log; clone setup log"
let release_setup_log = function
  | Setup_log_uninitialized -> Setup_log_uninitialized
  | Setup_log_retained | Setup_log_released -> Setup_log_released
let setup_log_lock_poisoned = "setup log lock poisoned"
type append_line_target =
  | Append_setup_handle
  | Append_runtime_cache
  | Append_daily_writer
  | Append_nowhere
let append_line_target ~setup_slot ~runtime_dir ~base_dir =
  match setup_slot with
  | Setup_log_retained | Setup_log_released -> Append_setup_handle
  | Setup_log_uninitialized -> (
      match (runtime_dir, base_dir) with
      | Some dir, Some base when dir = base -> Append_runtime_cache
      | _, Some _ -> Append_daily_writer
      | _, None -> Append_nowhere)
let log_start_line command = "START: " ^ preview command
let log_success_line command = "SUCCESS: " ^ preview command
let log_failure_line command detail =
  Printf.sprintf "FAILURE: %s (%s)" (preview command) detail
let debug_log_enabled sbx_debug = sbx_debug = Some "1"
let debug_log_line msg = "DEBUG: " ^ msg
let log_note_line ~timestamp ~exe msg =
  Printf.sprintf "[%s %s] %s" timestamp exe msg
let log_runtime_note_target runtime_dir = runtime_dir
let init_runtime_log_decision codex_home_is_absolute =
  if codex_home_is_absolute then
    Some "create_dir_all sandbox_dir; retain runtime log dir once"
  else None
(* ---- env.rs pure arms ---- *)
let env_get env key = List.assoc_opt key env
let env_set env key value =
  List.filter (fun (k, _) -> k <> key) env @ [ (key, value) ]
let env_entry_or env key value =
  if List.mem_assoc key env then env else env @ [ (key, value) ]
let prepend_path env ~parent_path prefix =
  let existing =
    match env_get env "PATH" with
    | Some v -> v
    | None -> (match parent_path with Some v -> v | None -> "")
  in
  let parts = String.split_on_char ';' existing in
  match parts with
  | first :: _
    when String.lowercase_ascii first = String.lowercase_ascii prefix ->
      env
  | _ ->
      let new_path =
        if existing = "" then prefix else prefix ^ ";" ^ existing
      in
      env_set env "PATH" new_path
let reorder_pathext_for_stubs env ~parent_pathext =
  let default =
    match env_get env "PATHEXT" with
    | Some v -> v
    | None -> (
        match parent_pathext with
        | Some v -> v
        | None -> ".COM;.EXE;.BAT;.CMD")
  in
  let exts =
    List.filter (fun e -> e <> "") (String.split_on_char ';' default)
  in
  let upper = List.map String.uppercase_ascii exts in
  let front =
    List.filter_map
      (fun want ->
        let rec find i = function
          | [] -> None
          | u :: rest ->
              if u = want then List.nth_opt exts i
              else find (i + 1) rest
        in
        find 0 upper)
      [ ".BAT"; ".CMD" ]
  in
  let rest =
    List.filter
      (fun e ->
        let u = String.uppercase_ascii e in
        u <> ".BAT" && u <> ".CMD")
      exts
  in
  env_set env "PATHEXT" (String.concat ";" (front @ rest))
let denybin_dir_name = ".sbx-denybin"
let denybin_stub_bytes = "@echo off\r\nexit /b 1\r\n"
let ensure_denybin_plan ~denybin_dir ~home_dir tools =
  match (denybin_dir, home_dir) with
  | None, None -> Error "no home dir"
  | Some base, _ | None, Some base ->
      let base =
        match denybin_dir with
        | Some dir -> dir
        | None -> join_path base denybin_dir_name
      in
      Ok
        ( base,
          List.concat_map
            (fun tool ->
              List.map
                (fun ext ->
                  ( join_path base (tool ^ ext),
                    "create if absent: " ^ denybin_stub_bytes ))
                [ ".bat"; ".cmd" ])
            tools )
(* apply_no_network_to_env env table, verbatim keys/values;
   SBX_NONET_ACTIVE is forced, the rest are entry-or-insert.
   Denybin creation/removal and PATH/PATHEXT rewriting are the
   plans above, applied by the platform host. *)
let no_network_env_entries =
  [ ("HTTP_PROXY", "http://127.0.0.1:9");
    ("HTTPS_PROXY", "http://127.0.0.1:9");
    ("ALL_PROXY", "http://127.0.0.1:9");
    ("NO_PROXY", "localhost,127.0.0.1,::1");
    ("PIP_NO_INDEX", "1");
    ("PIP_DISABLE_PIP_VERSION_CHECK", "1");
    ("NPM_CONFIG_OFFLINE", "true");
    ("CARGO_NET_OFFLINE", "true");
    ("GIT_HTTP_PROXY", "http://127.0.0.1:9");
    ("GIT_HTTPS_PROXY", "http://127.0.0.1:9");
    ("GIT_SSH_COMMAND", "cmd /c exit 1");
    ("GIT_ALLOW_PROTOCOLS", "") ]
let apply_no_network_env env =
  let env = env_set env "SBX_NONET_ACTIVE" "1" in
  List.fold_left
    (fun acc (key, value) -> env_entry_or acc key value)
    env no_network_env_entries
let denybin_remove_tools = [ "curl"; "wget" ]
let denybin_stub_tools = [ "ssh"; "scp" ]
(* ---- path_normalization.rs ---- *)
let canonical_path_key canonical =
  String.lowercase_ascii
    (String.map (fun c -> if c = '\\' then '/' else c) canonical)
(* ---- wfp/loopback.rs install plan ---- *)
type wfp_loopback_plan = {
  wfp_udp_filters : int;
  wfp_tcp_filters : int;
  wfp_provider : string option;
  wfp_conditions : string list;
}
(* LOOPBACK_UDP/LOOPBACK_TCP spec counts enter from the filter
   table transcribed in Codex_platform_effect_plans; ranges
   keep backing storage alive until both TCP filters copy. *)
let wfp_loopback_install_plan ~udp_spec_count ~tcp_spec_count
    blocked_tcp =
  match blocked_tcp with
  | None ->
      { wfp_udp_filters = 0; wfp_tcp_filters = 0; wfp_provider = None;
        wfp_conditions = [] }
  | Some ranges ->
      let conditions =
        "FWPM_CONDITION_FLAGS FWP_MATCH_FLAGS_ALL_SET \
         FWP_CONDITION_FLAG_IS_LOOPBACK"
        :: List.map
             (fun (low, high) ->
               Printf.sprintf
                 "FWPM_CONDITION_IP_REMOTE_PORT FWP_MATCH_RANGE \
                  %d-%d"
                 low high)
             ranges
      in
      if ranges = [] then
        { wfp_udp_filters = udp_spec_count; wfp_tcp_filters = 0;
          wfp_provider = None; wfp_conditions = conditions }
      else
        { wfp_udp_filters = udp_spec_count;
          wfp_tcp_filters = tcp_spec_count; wfp_provider = None;
          wfp_conditions = conditions }
(* ---- sandboxing/src/bwrap.rs warning arm ---- *)
let system_bwrap_program = "bwrap"
let missing_bwrap_warning =
  "Codex could not find bubblewrap on PATH. Install bubblewrap \
   with your OS package manager. See the sandbox prerequisites: \
   https://developers.openai.com/codex/concepts/sandboxing\
   #prerequisites. Codex will use the bundled bubblewrap in the \
   meantime."
let user_namespace_warning =
  "Codex's Linux sandbox uses bubblewrap and needs access to \
   create user namespaces."
let wsl1_bwrap_warning =
  "Codex's Linux sandbox uses bubblewrap, which is not supported \
   on WSL1 because WSL1 cannot create the required user \
   namespaces. Use WSL2 for sandboxed shell commands."
let user_namespace_failures =
  [ "loopback: Failed RTM_NEWADDR";
    "loopback: Failed RTM_NEWLINK";
    "setting up uid map: Permission denied";
    "No permissions to create a new namespace" ]
let system_bwrap_probe_timeout_ms = 500
let system_bwrap_probe_poll_interval_ms = 50
let system_bwrap_probe_stderr_limit_bytes = 64 * 1024
let system_bwrap_probe_argv =
  [ "--unshare-user"; "--unshare-net"; "--ro-bind"; "/"; "/";
    "/bin/true" ]
let should_warn_about_system_bwrap ~should_require_platform_sandbox =
  should_require_platform_sandbox
let contains_sub s sub =
  let n = String.length s and m = String.length sub in
  let rec go i = i + m <= n && (String.sub s i m = sub || go (i + 1)) in
  m = 0 || go 0
let proc_version_indicates_wsl1 proc_version =
  let lower = String.lowercase_ascii proc_version in
  let rec scan from =
    let n = String.length lower in
    let rec find i =
      if i + 3 > n then None
      else if String.sub lower i 3 = "wsl" then Some i
      else find (i + 1)
    in
    match find from with
    | None -> None
    | Some marker ->
        let start = marker + 3 in
        let rec digits i =
          if i < n && lower.[i] >= '0' && lower.[i] <= '9' then
            digits (i + 1)
          else i
        in
        let stop = digits start in
        if stop > start then
          match int_of_string_opt (String.sub lower start (stop - start))
          with
          | Some version -> Some (version = 1)
          | None -> scan start
        else scan start
  in
  match scan 0 with
  | Some verdict -> verdict
  | None ->
      contains_sub lower "microsoft"
      && not (contains_sub lower "microsoft-standard")
let is_wsl1 proc_version =
  match proc_version with
  | Some contents -> proc_version_indicates_wsl1 contents
  | None -> false
let is_user_namespace_failure stderr =
  List.exists (contains_sub stderr) user_namespace_failures
(* Probe verdict: spawn error and timeout both count as access;
   a finished probe counts as access on success or when stderr
   carries no user-namespace failure marker. *)
type probe_outcome =
  | Probe_spawn_error
  | Probe_timeout
  | Probe_finished of bool * string
let system_bwrap_has_user_namespace_access = function
  | Probe_spawn_error | Probe_timeout -> true
  | Probe_finished (success, stderr) ->
      success || not (is_user_namespace_failure stderr)
let system_bwrap_warning_for_path ~wsl1 ~system_bwrap_path
    ~has_user_namespace_access =
  if wsl1 then Some wsl1_bwrap_warning
  else
    match system_bwrap_path with
    | None -> Some missing_bwrap_warning
    | Some _ ->
        if has_user_namespace_access then None
        else Some user_namespace_warning
(* ---- execpolicy/src/sandbox_migration.rs ---- *)
let migration_marker_filename = ".sandbox_migration"
let migration_marker_contents = "v1\n"
let migration_marker_path codex_home =
  join_path codex_home migration_marker_filename
type migration_decision =
  | Migration_already_done
  | Migration_clean_then_mark
let prefix_rule_migration_decision marker_exists =
  if marker_exists then Migration_already_done
  else Migration_clean_then_mark
(* write_migration_marker: create codex home, temp file in it,
   write v1, persist_noclobber; AlreadyExists is success. *)
let write_migration_marker_plan codex_home =
  [ "create_dir_all " ^ codex_home;
    "NamedTempFile::new_in " ^ codex_home;
    "write_all v1\\n";
    "persist_noclobber " ^ migration_marker_path codex_home;
    "AlreadyExists -> Ok" ]
let parse_string_list_json text =
  (* serde_json Vec<String> shape reduced to the exact rule
     lines migration consults: ["a", "b"] with JSON escapes
     for quote/backslash/control only. *)
  let n = String.length text in
  if n < 2 || text.[0] <> '[' || text.[n - 1] <> ']' then None
  else
    let inner = String.sub text 1 (n - 2) in
    if String.trim inner = "" then Some []
    else
      let rec parse i acc =
        let rec skip_ws i =
          if i < String.length inner
             && (inner.[i] = ' ' || inner.[i] = '\t')
          then skip_ws (i + 1)
          else i
        in
        let i = skip_ws i in
        if i >= String.length inner || inner.[i] <> '"' then None
        else
          let buf = Buffer.create 16 in
          let rec chars j =
            if j >= String.length inner then None
            else if inner.[j] = '"' then Some (j + 1)
            else if inner.[j] = '\\' && j + 1 < String.length inner
            then begin
              Buffer.add_char buf inner.[j + 1];
              chars (j + 2)
            end
            else begin
              Buffer.add_char buf inner.[j];
              chars (j + 1)
            end
          in
          match chars (i + 1) with
          | None -> None
          | Some next ->
              let acc = acc @ [ Buffer.contents buf ] in
              let next = skip_ws next in
              if next >= String.length inner then Some acc
              else if inner.[next] = ',' then parse (next + 1) acc
              else None
      in
      parse 0 []
let should_remove_rule line banned_prefixes =
  let strip_suffix suffix s =
    let n = String.length s and m = String.length suffix in
    if n >= m && String.sub s (n - m) m = suffix then
      Some (String.sub s 0 (n - m))
    else None
  in
  let line =
    match strip_suffix "\n" line with Some s -> s | None -> line
  in
  let line =
    match strip_suffix "\r" line with Some s -> s | None -> line
  in
  let prefix = "prefix_rule(pattern=" in
  let plen = String.length prefix in
  if String.length line < plen || String.sub line 0 plen <> prefix
  then false
  else
    let rest = String.sub line plen (String.length line - plen) in
    match strip_suffix ", decision=\"allow\")" rest with
    | None -> false
    | Some pattern -> (
        match parse_string_list_json pattern with
        | None -> false
        | Some tokens ->
            let lowered = List.map String.lowercase_ascii tokens in
            List.exists
              (fun banned ->
                List.map String.lowercase_ascii banned = lowered)
              banned_prefixes)
let strip_banned_allow_rules contents banned_prefixes =
  let rec split_inclusive i acc =
    if i >= String.length contents then List.rev acc
    else
      match String.index_from_opt contents i '\n' with
      | Some j ->
          split_inclusive (j + 1)
            (String.sub contents i (j - i + 1) :: acc)
      | None ->
          List.rev
            (String.sub contents i (String.length contents - i) :: acc)
  in
  split_inclusive 0 []
  |> List.filter (fun line -> not (should_remove_rule line banned_prefixes))
  |> String.concat ""
(* clean_rules_file decision order: read (NotFound ok), no-op
   when unchanged, reopen read/write (NotFound ok), re-read,
   no-op when unchanged, seek 0, write, set_len. *)
let clean_rules_file_plan policy_path =
  [ "read_to_string " ^ policy_path ^ " (NotFound -> Ok)";
    "strip_banned_allow_rules; unchanged -> Ok";
    "open read+write " ^ policy_path ^ " (NotFound -> Ok)";
    "read_to_string; strip again; unchanged -> Ok";
    "seek Start(0); write_all retained; set_len retained" ]
(* ---- differential scan registry extension 430-439 ---- *)
type differential_surface = {
  surface_id : int;
  surface_name : string;
  surface_upstream : string;
  surface_module : string;
  surface_verdict : string;
}
let differential_surfaces_windows_diagnostics =
  let entry surface_id surface_name surface_upstream =
    { surface_id; surface_name; surface_upstream;
      surface_module = "codex_windows_setup_diagnostics";
      surface_verdict = "not-run" }
  in
  [ entry 430 "setup error report path clear write read contexts"
      "windows-sandbox-rs/src/setup_error.rs";
    entry 431 "redact username segments separators case rule"
      "windows-sandbox-rs/src/setup_error.rs";
    entry 432 "sanitize metric tag unspecified 256 cap"
      "windows-sandbox-rs/src/setup_error.rs";
    entry 433 "sandbox log preview daily path note formats"
      "windows-sandbox-rs/src/logging.rs";
    entry 434 "setup log slot release no pathname fallback"
      "windows-sandbox-rs/src/logging.rs";
    entry 435 "no network env table denybin pathext reorder"
      "windows-sandbox-rs/src/env.rs";
    entry 436 "wfp loopback install plan ranges provider none"
      "windows-sandbox-rs/src/wfp/loopback.rs";
    entry 437 "bwrap warning wsl1 probe failure markers"
      "sandboxing/src/bwrap.rs";
    entry 438 "execpolicy migration marker strip banned allow"
      "execpolicy/src/sandbox_migration.rs";
    { surface_id = 439;
      surface_name = "filename naming scan resident semantic names";
      surface_upstream = "occx/lib/sandbox/COVERAGE.md";
      surface_module = "codex_windows_setup_diagnostics";
      surface_verdict = "not-run" } ]
let differential_windows_diagnostics_count =
  List.length differential_surfaces_windows_diagnostics
let windows_setup_diagnostics_hold =
  differential_windows_diagnostics_count = 10
  && redact_username_segments ~windows:true
       "C:\\Users\\Alice\\file.txt" [ "Alice" ]
     = "C:\\Users\\<user>\\file.txt"
  && sanitize_metric_tag_value "///" = "unspecified"
  && proc_version_indicates_wsl1 "Linux microsoft WSL2"
     = false
  && strip_banned_allow_rules
       "prefix_rule(pattern=[\"rm\"], decision=\"allow\")\nkeep\n"
       [ [ "rm" ] ]
     = "keep\n"
