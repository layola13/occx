(* Round 20 T1 config: crate goldens r20 + differential
   scan registry expansion.  Registration only: nothing
   here executes a comparison against the oracle, a
   crate, or the network (hard instruction to
   2026-12-24 07:36 CST).  Computed goldens run over
   the round-20 bodies (headers-helper / codex-home /
   keyring live body, diagnostics + scanner precision
   body); pending entries name the exact capture that
   closes them and never pass (round-12 gate).  The
   scan expansion adds cfg-97..cfg-120; each entry
   also carries a concrete differential procedure
   (command, input, expected surface) in
   differential_scan_detail_r20 so the loop-scan pass
   can execute it without re-deriving the setup.

   Reuse (iron rule, copy-style; config links only
   unix/str, never ocaml_opencode_lib): registry types
   and validation from Codex_config_r17_goldens, merged
   registry from Codex_config_r19_goldens, precomputed
   registry/gate from Codex_config_interp, bodies from
   the round-20 modules.  ococ has no differential scan
   registry; shape follows rounds 10/11/17/18/19. *)

module Interp = Codex_config_interp
module Gold17 = Codex_config_r17_goldens
module Gold19 = Codex_config_r19_goldens
module Live20 = Codex_config_r20_live
module Prec20 = Codex_config_r20_precision
module Inj = Codex_config_injection

let goldens20_coverage =
  [ ("scan registry expansion",
     "cfg-97..cfg-120 surfaces, methods, skew");
    ("scan detail procedures",
     "command/input/expected per expansion entry");
    ("registry merge validation",
     "120 entries, unique ids, census by method");
    ("crate goldens r20",
     "computed over r20 bodies; pending never passes") ]

(* ---------- differential scan registry expansion ---------- *)

let entry = Gold17.entry
let skew_oracle_older = Gold17.skew_oracle_older
let skew_crate = Gold17.skew_crate
let skew_platform = Gold17.skew_platform

let differential_scan_expansion_r20 =
  [ entry "cfg-97" "headers helper shell command (unix)"
      "http-headers-helper/src/lib.rs, utils/process/src/lib.rs"
      "Codex_config_r20_live" Gold17.Method_state_compare
      skew_oracle_older;
    entry "cfg-98" "headers helper shell command (windows COMSPEC)"
      "http-headers-helper/src/lib.rs, utils/process/src/lib.rs"
      "Codex_config_r20_live" Gold17.Method_platform_capture
      skew_platform;
    entry "cfg-99" "headers helper run timeout + output bound"
      "http-headers-helper/src/lib.rs"
      "Codex_config_r20_live" Gold17.Method_state_compare
      skew_oracle_older;
    entry "cfg-100" "headers helper parse + duplicate/sensitive"
      "http-headers-helper/src/lib.rs, headers_helper_tests.rs"
      "Codex_config_r20_live" Gold17.Method_crate_golden
      skew_crate;
    entry "cfg-101" "codex-home AGENTS.md candidate precedence"
      "codex-home/src/instructions/mod.rs"
      "Codex_config_r20_live" Gold17.Method_state_compare
      skew_oracle_older;
    entry "cfg-102" "codex-home warning retention + last-good"
      "codex-home/src/instructions/mod.rs, instructions/tests.rs"
      "Codex_config_r20_live" Gold17.Method_state_compare
      skew_oracle_older;
    entry "cfg-103" "keyring default store trace + NoEntry mapping"
      "keyring-store/src/lib.rs"
      "Codex_config_r20_live" Gold17.Method_state_compare
      skew_oracle_older;
    entry "cfg-104" "keyring secret-service headless read gate"
      "keyring-store/src/secret_service_read.rs"
      "Codex_config_r20_live" Gold17.Method_platform_capture
      skew_platform;
    entry "cfg-105" "keyring mock store account keying"
      "keyring-store/src/lib.rs (pub mod tests)"
      "Codex_config_r20_live" Gold17.Method_state_compare
      skew_oracle_older;
    entry "cfg-106" "diagnostics gauge registry + snapshot sort"
      "diagnostics/src/lib.rs, diagnostics/src/tests.rs"
      "Codex_config_r20_precision" Gold17.Method_state_compare
      skew_oracle_older;
    entry "cfg-107" "diagnostics linux statm resident bytes"
      "diagnostics/src/lib.rs"
      "Codex_config_r20_precision" Gold17.Method_platform_capture
      skew_platform;
    entry "cfg-108" "diagnostics macOS/Windows process snapshot"
      "diagnostics/src/lib.rs"
      "Codex_config_r20_precision" Gold17.Method_platform_capture
      skew_platform;
    entry "cfg-109" "serde_json string-map visitor semantics"
      "http-headers-helper/src/lib.rs (HeaderEntries)"
      "Codex_config_r20_precision" Gold17.Method_crate_golden
      skew_crate;
    entry "cfg-110" "ExitStatus Display in helper failure wording"
      "http-headers-helper/src/lib.rs (std ExitStatus)"
      "Codex_config_r20_precision" Gold17.Method_crate_golden
      skew_crate;
    entry "cfg-111" "HeaderMap Debug sensitive redaction"
      "http-headers-helper/src/headers_helper_tests.rs (http crate)"
      "Codex_config_r20_precision" Gold17.Method_crate_golden
      skew_crate;
    entry "cfg-112" "config layer source display + ordering"
      "config/src/config_layer_source.rs"
      "Codex_config_layer" Gold17.Method_oracle_bytes
      skew_oracle_older;
    entry "cfg-113" "profile TOML decode + selector errors"
      "config/src/profile_toml.rs"
      "Codex_config_types" Gold17.Method_oracle_bytes
      skew_oracle_older;
    entry "cfg-114" "workspace announcements rendering"
      "config/src/workspace_announcements.rs"
      "Codex_config_tui" Gold17.Method_pty skew_oracle_older;
    entry "cfg-115" "tui effects + rendering config gates"
      "config/src/tui_effects.rs, tui_rendering.rs, \
       tui_mouse_scroll.rs"
      "Codex_config_tui" Gold17.Method_pty skew_oracle_older;
    entry "cfg-116" "hook config decode + managed hooks"
      "config/src/hook_config.rs, hooks_tests.rs"
      "Codex_config_extensions" Gold17.Method_state_compare
      skew_oracle_older;
    entry "cfg-117" "MCP EMA config + cancellation wording"
      "config/src/mcp_ema.rs, mcp_ema_cancellation.rs"
      "Codex_config_mcp" Gold17.Method_mock_sse
      skew_oracle_older;
    entry "cfg-118" "cloud config validation error wording"
      "cloud-config/src/validation.rs, validation_tests.rs"
      "Codex_config_cloud" Gold17.Method_mock_sse
      skew_oracle_older;
    entry "cfg-119" "model provider gateway OAuth session store"
      "model-provider-info/src/oauth_session.rs, gateway_oauth.rs"
      "Codex_config_model_provider" Gold17.Method_mock_sse
      skew_oracle_older;
    entry "cfg-120" "thread config remote auth + capabilities"
      "config/src/thread_config/remote.rs"
      "Codex_config_thread" Gold17.Method_mock_sse
      skew_oracle_older ]

(* Concrete procedure per expansion entry: the exact
   command or harness call, the input fixture, and the
   surface whose bytes/state must match.  Registration
   only; none of this runs in the transcription window. *)
type scan_detail20 = {
  sd20_id : string;
  sd20_command : string;
  sd20_input : string;
  sd20_expected : string;
}

let detail id command input expected =
  { sd20_id = id; sd20_command = command; sd20_input = input;
    sd20_expected = expected }

let differential_scan_detail_r20 =
  [ detail "cfg-97"
      "oracle with headers-helper shell command printing \
       JSON; capture spawned argv via strace -f -e execve"
      "command = printf '{\"X-Test\":\"1\"}'"
      "execve sh -c <command>; header x-test present, \
       sensitive";
    detail "cfg-98"
      "windows host: same helper under COMSPEC unset, \
       empty, and set to a custom interpreter"
      "COMSPEC in {absent, '', C:\\\\tools\\\\sh.exe}"
      "argv /Q /D /C with quoted raw arg; CREATE_NO_WINDOW \
       flag; empty COMSPEC kept";
    detail "cfg-99"
      "helper commands: sleep 11; head -c 65537; \
       head -c 65536; exit 3"
      "stdout sizes 65536/65537, elapsed >10s, status 3"
      "timeout wording / exceeds 64 KiB / accepted / \
       exited-with-status wording, in that order";
    detail "cfg-100"
      "helper prints each fixture; compare error string \
       and resulting header map debug"
      "{\"Authorization\":\"s\",\"authorization\":\"t\"}, \
       bad name, CRLF value, non-string value, []"
      "duplicate/invalid-name/invalid-value/object \
       wordings; no secret substring anywhere";
    detail "cfg-101"
      "temp CODEX_HOME with AGENTS.override.md and \
       AGENTS.md variants; load instructions"
      "override empty/dir/missing, default trimmed text, \
       invalid UTF-8 bytes"
      "first non-empty candidate wins; lossy U+FFFD; \
       source path of winner";
    detail "cfg-102"
      "symlink-loop override across repeated loads, \
       then remove, then recreate"
      "load sequence loop/loop/removed/loop"
      "warning once, suppressed, silent, warned again; \
       last-good retained only on warning-only refresh";
    detail "cfg-103"
      "keyring harness with tracing capture: load/save/\
       delete on missing and present entries"
      "NoEntry, success, Entry::new failure"
      "trace label sequence start/success/no entry/error; \
       Entry failure has start only";
    detail "cfg-104"
      "linux host, secret-service with 0/1/2 matching \
       items, DISPLAY set/unset/empty"
      "target=default vs other, locked+unlocked items"
      "direct vs fallback path; legacy pop; Ambiguous \
       count; no unlock dialog headless";
    detail "cfg-105"
      "mock store harness: save under service A, load \
       under service B, delete, re-save"
      "same account, differing service strings"
      "service ignored; delete removes entry; error arm \
       keeps entry";
    detail "cfg-106"
      "diagnostics harness: declare gauges, decrement \
       fresh, track/drop guards, snapshot"
      "duplicate names, decrement-before-increment"
      "registered-once, saturating zero, sorted names, \
       guard lifetime counts";
    detail "cfg-107"
      "linux: snapshot() vs /proc/self/statm field 2 \
       and getconf PAGESIZE"
      "live process statm"
      "resident = pages * page_size; footprint None";
    detail "cfg-108"
      "macOS/Windows host: snapshot() process fields"
      "live process"
      "macOS resident+footprint Some; windows working \
       set Some, footprint None";
    detail "cfg-109"
      "pinned serde_json: deserialize_map visitor over \
       fixture corpus"
      "duplicate keys, trailing comma, lone surrogates, \
       NBSP-wrapped object, BOM prefix"
      "wire-order entries or collapsed error per fixture";
    detail "cfg-110"
      "pinned std: ExitStatus Display for exit 0/3 and \
       signal-killed child"
      "sh -c 'exit 3', kill -9 self"
      "exit status: exit code: 3 / signal: 9 (SIGKILL)";
    detail "cfg-111"
      "pinned http crate: Debug of HeaderMap with \
       sensitive and plain values"
      "{\"authorization\": sensitive, \"x-a\": plain}"
      "Sensitive redaction, name casing, spacing bytes";
    detail "cfg-112"
      "oracle --help/config dump with layered sources; \
       capture source labels"
      "system/user/project/managed layers present"
      "source display strings and precedence order";
    detail "cfg-113"
      "oracle with profile selector naming missing and \
       malformed profiles"
      "[profiles.x] partial, --profile absent-name"
      "decode defaults and selector error wording";
    detail "cfg-114"
      "PTY: launch oracle TUI with workspace \
       announcements fixture"
      "announcements config with/without entries"
      "rendered announcement text and dismissal state";
    detail "cfg-115"
      "PTY: toggle tui effects/rendering/mouse-scroll \
       config values"
      "effects on/off, scroll speed extremes"
      "rendered frame differences and accepted ranges";
    detail "cfg-116"
      "oracle with hook config fixtures incl. managed \
       hooks conflict"
      "hook events, managed_dir set twice"
      "decoded hooks and conflict error wording";
    detail "cfg-117"
      "mock SSE: MCP EMA endpoint with cancellation \
       mid-request"
      "EMA config, cancel during stream"
      "cancellation wording and terminal state";
    detail "cfg-118"
      "mock cloud bundle with invalid fragments"
      "malformed delivered TOML per validation rule"
      "validation error wording per rule";
    detail "cfg-119"
      "mock OAuth gateway: session store file vs \
       keyring selection"
      "credentials_store file/keyring, expired session"
      "store path, refresh decision, error wording";
    detail "cfg-120"
      "mock gRPC thread-config remote: auth and \
       capabilities variants"
      "capability sets, auth absent/present"
      "proto fields on wire and mapped domain values" ]

let scan_expansion_r20_count =
  List.length differential_scan_expansion_r20

let differential_scan_registry_r20 =
  Gold19.differential_scan_registry_r19
  @ differential_scan_expansion_r20

let scan_registry_r20_count =
  List.length differential_scan_registry_r20

let scan_registry_r20_validate () =
  Gold17.scan_registry_validate differential_scan_registry_r20

let scan_registry_r20_census () =
  List.map
    (fun method_ ->
      ( Gold17.diff_method_to_string method_,
        List.length
          (List.filter
             (fun e -> e.Gold17.ds_method = method_)
             differential_scan_registry_r20) ))
    [ Gold17.Method_oracle_bytes; Gold17.Method_pty;
      Gold17.Method_mock_sse; Gold17.Method_state_compare;
      Gold17.Method_crate_golden;
      Gold17.Method_platform_capture ]

let scan_id_registered20 id =
  List.exists
    (fun e -> e.Gold17.ds_id = id)
    differential_scan_registry_r20

(* Every expansion entry carries exactly one detail
   procedure and vice versa. *)
let scan_detail_r20_complete () =
  List.length differential_scan_detail_r20
  = scan_expansion_r20_count
  && List.for_all
       (fun e ->
         List.length
           (List.filter
              (fun d -> d.sd20_id = e.Gold17.ds_id)
              differential_scan_detail_r20)
         = 1)
       differential_scan_expansion_r20
  && List.for_all
       (fun d ->
         d.sd20_command <> "" && d.sd20_input <> ""
         && d.sd20_expected <> "")
       differential_scan_detail_r20

(* ---------- pending differentials r20 ---------- *)

type pending20 = {
  p20_id : string;
  p20_surface : string;
  p20_scan_id : string;
  p20_capture : string;
}

let pending_differentials_r20 =
  [ { p20_id = "r20-helper-process-lifetime";
      p20_surface =
        "job-object/process-group kill + timeout race";
      p20_scan_id = "cfg-99";
      p20_capture =
        "host harness: helper spawning grandchildren, \
         timeout and oversize exits, orphan check" };
    { p20_id = "r20-comspec-empty";
      p20_surface = "COMSPEC present-but-empty spawn";
      p20_scan_id = "cfg-98";
      p20_capture =
        "windows host: COMSPEC='' helper run error wording" };
    { p20_id = "r20-header-value-ows";
      p20_surface =
        "HeaderValue::from_str leading/trailing OWS";
      p20_scan_id = "cfg-100";
      p20_capture =
        "pinned http crate: values with edge spaces/tabs" };
    { p20_id = "r20-headermap-debug-bytes";
      p20_surface = "HeaderMap Debug spacing/quoting";
      p20_scan_id = "cfg-111";
      p20_capture =
        "pinned http crate: sensitive/plain/multi-value map" };
    { p20_id = "r20-exit-status-windows";
      p20_surface = "ExitStatus Display on Windows/stopped";
      p20_scan_id = "cfg-110";
      p20_capture =
        "windows host + pinned std stopped-status wording" };
    { p20_id = "r20-gauge-equal-name-order";
      p20_surface = "sort_unstable equal-name gauge order";
      p20_scan_id = "cfg-106";
      p20_capture =
        "diagnostics harness: duplicate-name gauges snapshot" };
    { p20_id = "r20-secret-service-decode";
      p20_surface =
        "secret-service decode_error + legacy matching";
      p20_scan_id = "cfg-104";
      p20_capture =
        "linux host: locked/unavailable/legacy items" };
    { p20_id = "r20-agents-path-display";
      p20_surface =
        "AGENTS.md warning path for non-UTF8/Windows home";
      p20_scan_id = "cfg-102";
      p20_capture =
        "windows host + non-UTF8 CODEX_HOME warning bytes" } ]

(* ---------- computed goldens r20 ---------- *)

let precomputed_goldens_r20 =
  let entry id input expected source =
    { Interp.pe_id = id; Interp.pe_kind = Interp.Pre_generic_text;
      Interp.pe_input = input; Interp.pe_expected = expected;
      Interp.pe_source = source }
  in
  [ entry "r20-helper-command"
      "unix sh -c, windows COMSPEC/absent/empty, flags"
      "helper-command-shape" "http-headers-helper/src/lib.rs";
    entry "r20-helper-run"
      "spawn/job/pid/stdout/read/wait/timeout order"
      "helper-run-shape" "http-headers-helper/src/lib.rs";
    entry "r20-helper-parse"
      "utf8/trim/wire-order/duplicate/sensitive errors"
      "helper-parse-shape" "http-headers-helper/src/lib.rs";
    entry "r20-codex-home-load"
      "candidate gates, fallthrough, lossy trim"
      "codex-home-load-shape" "codex-home/src/instructions/mod.rs";
    entry "r20-codex-home-state"
      "last-good retention, warning once-until-return"
      "codex-home-state-shape" "codex-home/src/instructions/mod.rs";
    entry "r20-keyring-default"
      "trace order, Entry failure, NoEntry mapping"
      "keyring-default-shape" "keyring-store/src/lib.rs";
    entry "r20-keyring-secret-service"
      "display gate, item order, legacy/ambiguous"
      "keyring-ss-shape" "keyring-store/src/secret_service_read.rs";
    entry "r20-keyring-mock"
      "account keying, creation points, delete removal"
      "keyring-mock-shape" "keyring-store/src/lib.rs";
    entry "r20-keyring-error-surface"
      "display/debug/source hiding, classify chain"
      "keyring-error-shape" "keyring-store/src/error_kind.rs";
    entry "r20-diagnostics-gauges"
      "register-on-increment, saturate, guard, sort"
      "diagnostics-gauge-shape" "diagnostics/src/lib.rs";
    entry "r20-diagnostics-process"
      "linux statm, macos/windows/other snapshots"
      "diagnostics-process-shape" "diagnostics/src/lib.rs";
    entry "r20-string-map-scanner"
      "duplicates, escapes, surrogates, trailing data"
      "string-map-shape" "serde_json deserialize_map";
    entry "r20-scan-expansion"
      "cfg-97..cfg-120 merged registry 120, detail complete"
      "scan20-shape" "COVERAGE.md round 20" ]
  @ List.map
      (fun pending ->
        { Interp.pe_id = pending.p20_id;
          Interp.pe_kind = Interp.Pre_generic_text;
          Interp.pe_input = pending.p20_capture;
          Interp.pe_expected =
            "<pending:" ^ pending.p20_surface ^ ">";
          Interp.pe_source = "scan " ^ pending.p20_scan_id })
      pending_differentials_r20

let helper_facts20 =
  { Live20.hf20_platform = Live20.Helper_unix;
    Live20.hf20_job_create = Ok (); Live20.hf20_spawn = Ok ();
    Live20.hf20_pid = Some 4242;
    Live20.hf20_stdout_available = true;
    Live20.hf20_read = Ok "{\"X-Test\":\"1\"}";
    Live20.hf20_wait = Ok (Prec20.Exit_code 0);
    Live20.hf20_elapsed_seconds = 0.1 }

let precomputed_actual_r20 entry =
  match entry.Interp.pe_id with
  | "r20-helper-command" ->
      let unix =
        Live20.shell_command20 Live20.Helper_unix ~comspec:None
          "echo hi"
      in
      let win =
        Live20.shell_command20 Live20.Helper_windows
          ~comspec:(Some "") "echo hi"
      in
      let win_default =
        Live20.shell_command20 Live20.Helper_windows ~comspec:None
          "echo hi"
      in
      if
        unix.Live20.cp20_program = "sh"
        && unix.Live20.cp20_args = [ "-c"; "echo hi" ]
        && unix.Live20.cp20_creation_flags = None
        && win.Live20.cp20_program = ""
        && win.Live20.cp20_args = [ "/Q"; "/D"; "/C" ]
        && win.Live20.cp20_raw_arg = Some "\"echo hi\""
        && win.Live20.cp20_creation_flags
           = Some Live20.create_no_window_flag20
        && win_default.Live20.cp20_program = "cmd.exe"
      then "helper-command-shape"
      else "helper-command-mismatch"
  | "r20-helper-run" ->
      let oversize =
        Live20.run_helper20
          { helper_facts20 with
            Live20.hf20_read =
              Ok (String.make (Live20.max_helper_output_bytes20 + 1) 'x');
            Live20.hf20_wait = Ok (Prec20.Exit_code 3) }
      in
      let timeout =
        Live20.run_helper20
          { helper_facts20 with
            Live20.hf20_elapsed_seconds = 10.5;
            Live20.hf20_wait = Ok (Prec20.Exit_code 3) }
      in
      let spawn_fail =
        Live20.run_helper20
          { helper_facts20 with
            Live20.hf20_spawn = Error "no such file" }
      in
      if
        (match Live20.run_helper20 helper_facts20 with
         | Ok ([ header ], _) ->
             header.Live20.he20_name = "x-test"
             && header.Live20.he20_value.Codex_config_exec_http.hv_sensitive
         | _ -> false)
        && (match oversize with
            | Error ("headers helper output exceeds 64 KiB", _) ->
                true
            | _ -> false)
        && (match timeout with
            | Error
                ("headers helper timed out after 10 seconds", _) ->
                true
            | _ -> false)
        && (match spawn_fail with
            | Error
                ( "headers helper failed to start: no such file",
                  events ) ->
                not
                  (List.mem Live20.Ev_drop_kill_process_group
                     events)
            | _ -> false)
      then "helper-run-shape"
      else "helper-run-mismatch"
  | "r20-helper-parse" ->
      if
        Live20.parse_headers20
          "{\"Authorization\":\"s\",\"authorization\":\"t\"}"
        = Error Live20.err_duplicate20
        && Live20.parse_headers20 "{\"bad name\":\"s\"}"
           = Error Live20.err_invalid_name20
        && Live20.parse_headers20 "{\"A\":\"s\\r\\nB: t\"}"
           = Error Live20.err_invalid_value20
        && Live20.parse_headers20 "[\"s\"]"
           = Error Live20.err_not_string_object20
        && Live20.parse_headers20 "\xff"
           = Error Live20.err_non_utf8_20
        && (match
              Live20.parse_headers20 "  {\"X-A\":\"1\"}  "
            with
            | Ok [ header ] -> header.Live20.he20_name = "x-a"
            | _ -> false)
      then "helper-parse-shape"
      else "helper-parse-mismatch"
  | "r20-codex-home-load" ->
      let fact = function
        | "AGENTS.override.md" -> Live20.Cand_read_ok " \n\t"
        | _ -> Live20.Cand_read_ok "\n  default instructions  \n"
      in
      let loaded =
        Live20.load_from_codex_home20 ~home:"/home/u/.codex" fact
      in
      let dir_fact = function
        | "AGENTS.override.md" -> Live20.Cand_metadata_not_file
        | _ -> Live20.Cand_read_ok "global\xff doc"
      in
      let lossy =
        Live20.load_from_codex_home20 ~home:"/h" dir_fact
      in
      if
        (match loaded.Live20.li20_instructions with
         | Some instructions ->
             instructions.Live20.in20_text = "default instructions"
             && instructions.Live20.in20_source
                = "/home/u/.codex/AGENTS.md"
         | None -> false)
        && loaded.Live20.li20_warnings = []
        && (match lossy.Live20.li20_instructions with
            | Some instructions ->
                instructions.Live20.in20_text
                = "global\xef\xbf\xbd doc"
            | None -> false)
      then "codex-home-load-shape"
      else "codex-home-load-mismatch"
  | "r20-codex-home-state" ->
      let warning = "w" in
      let good =
        { Live20.li20_instructions =
            Some
              { Live20.in20_text = "initial";
                Live20.in20_source = "/h/AGENTS.md" };
          Live20.li20_warnings = [] }
      in
      let failed =
        { Live20.li20_instructions = None;
          Live20.li20_warnings = [ warning ] }
      in
      let cleared =
        { Live20.li20_instructions = None;
          Live20.li20_warnings = [] }
      in
      let _, state =
        Live20.provider_load20 Live20.provider_state20_empty good
      in
      let retained, state = Live20.provider_load20 state failed in
      let suppressed, state = Live20.provider_load20 state failed in
      let _, state = Live20.provider_load20 state cleared in
      let returned, _ = Live20.provider_load20 state failed in
      if
        retained.Live20.li20_instructions
        = good.Live20.li20_instructions
        && retained.Live20.li20_warnings = [ warning ]
        && suppressed.Live20.li20_instructions
           = good.Live20.li20_instructions
        && suppressed.Live20.li20_warnings = []
        && returned.Live20.li20_instructions = None
        && returned.Live20.li20_warnings = [ warning ]
      then "codex-home-state-shape"
      else "codex-home-state-mismatch"
  | "r20-keyring-default" ->
      let facts =
        { Live20.df20_entry_new = Ok ();
          Live20.df20_password = Error Inj.Keyring_no_entry;
          Live20.df20_set = Ok ();
          Live20.df20_delete = Error Inj.Keyring_no_entry;
          Live20.df20_linux = true }
      in
      let entry_fail =
        { facts with
          Live20.df20_entry_new =
            Error (Inj.Keyring_other "bad entry") }
      in
      if
        Live20.default_keyring_load20 facts
        = ( Ok None,
            [ "keyring.load start"; "keyring.load no entry" ] )
        && Live20.default_keyring_delete20 facts
           = ( Ok false,
               [ "keyring.delete start";
                 "keyring.delete no entry" ] )
        && Live20.default_keyring_save20 entry_fail
           = ( Error (Inj.Keyring_other "bad entry"),
               [ "keyring.save start" ] )
      then "keyring-default-shape"
      else "keyring-default-mismatch"
  | "r20-keyring-secret-service" ->
      let facts =
        { Live20.sf20_connect = Ok ();
          Live20.sf20_search = Ok ([], []);
          Live20.sf20_read_item = (fun _ -> Ok "pw");
          Live20.sf20_legacy = Ok [ "old"; "newer" ];
          Live20.sf20_make_credential = (fun _ -> Ok ()) }
      in
      if
        Live20.secret_service_gate20 ~env:[]
          ~is_ss_credential:true ~target:(Some "default")
        = Live20.Ss_direct_headless
        && Live20.secret_service_gate20
             ~env:[ ("DISPLAY", "") ] ~is_ss_credential:true
             ~target:(Some "default")
           = Live20.Ss_direct_headless
        && Live20.secret_service_gate20
             ~env:[ ("WAYLAND_DISPLAY", "wayland-1") ]
             ~is_ss_credential:true ~target:(Some "default")
           = Live20.Ss_fallback_entry_password
        && Live20.secret_service_read20 facts = Ok "newer"
        && Live20.secret_service_read20
             { facts with
               Live20.sf20_search = Ok ([ "a" ], [ "b" ]) }
           = Error (Inj.Keyring_ambiguous 2)
      then "keyring-ss-shape"
      else "keyring-ss-mismatch"
  | "r20-keyring-mock" ->
      let store, saved =
        Live20.mock_save20 Live20.mock_empty20 ~service:"a"
          ~account:"acct" ~value:"pw"
      in
      let store, loaded =
        Live20.mock_load20 store ~service:"b" ~account:"acct"
      in
      let store =
        Live20.mock_set_error20 store "acct"
          (Inj.Keyring_other "boom")
      in
      let store, delete_error =
        Live20.mock_delete20 store ~service:"a" ~account:"acct"
      in
      if
        saved = Ok () && loaded = Ok (Some "pw")
        && delete_error = Error (Inj.Keyring_other "boom")
        && Live20.mock_contains20 store "acct"
        && Live20.mock_saved_value20 store "acct" = None
      then "keyring-mock-shape"
      else "keyring-mock-mismatch"
  | "r20-keyring-error-surface" ->
      if
        Live20.credential_error_display20
          (Inj.Keyring_ambiguous 3)
        = "Entry is matched by 3 credentials"
        && not
             (Live20.credential_error_has_source20
                Inj.Keyring_bad_encoding)
        && Live20.classify_error_chain20
             [ Live20.Chain_credential (Inj.Keyring_ambiguous 2);
               Live20.Chain_io Inj.Io_permission_denied ]
           = Inj.Io_other
        && Live20.classify_error_chain20
             [ Live20.Chain_linux_secret_service_other;
               Live20.Chain_arc_io Inj.Io_timed_out ]
           = Inj.Io_timed_out
      then "keyring-error-shape"
      else "keyring-error-mismatch"
  | "r20-diagnostics-gauges" ->
      let state =
        Prec20.diag20_declare Prec20.diag20_empty ~id:1
          ~name:"b.gauge"
      in
      let state = Prec20.diag20_declare state ~id:2 ~name:"a.gauge" in
      let state = Prec20.diag20_decrement state 1 in
      let state, guard = Prec20.diag20_track state 1 in
      let state = Prec20.diag20_increment state 2 in
      let state, _guard = Prec20.diag20_drop_guard state guard in
      let snapshot = Prec20.diag20_snapshot_gauges state in
      if
        List.map
          (fun g -> (g.Prec20.gs20_name, g.Prec20.gs20_value))
          snapshot
        = [ ("a.gauge", 1L); ("b.gauge", 0L) ]
      then "diagnostics-gauge-shape"
      else "diagnostics-gauge-mismatch"
  | "r20-diagnostics-process" ->
      let linux =
        Prec20.linux_process_snapshot20 ~id:7
          ~sysconf_page_size:4096L
          ~statm:(Some "1000 250 10 0 0 0 0")
      in
      let linux_bad =
        Prec20.linux_process_snapshot20 ~id:7
          ~sysconf_page_size:(-1L) ~statm:(Some "1000 250")
      in
      if
        linux.Prec20.ps20_resident_memory_bytes = Some 1024000L
        && linux.Prec20.ps20_physical_footprint_bytes = None
        && linux_bad.Prec20.ps20_resident_memory_bytes = None
        && Prec20.parse_u64_20 "+42" = Some 42L
        && Prec20.parse_u64_20 "18446744073709551616" = None
        && (Prec20.macos_process_snapshot20 ~id:7 ~rusage:None)
             .Prec20.ps20_resident_memory_bytes
           = None
      then "diagnostics-process-shape"
      else "diagnostics-process-mismatch"
  | "r20-string-map-scanner" ->
      if
        Prec20.parse_string_map20
          "{\"a\":\"1\",\"a\":\"2\"}"
        = Ok [ ("a", "1"); ("a", "2") ]
        && Prec20.parse_string_map20 "{\"a\":\"1\",}"
           = Error Prec20.Sm_key_not_string
        && Prec20.parse_string_map20 "{\"a\":1}"
           = Error Prec20.Sm_value_not_string
        && Prec20.parse_string_map20 "{\"a\":\"\\ud83d\\ude00\"}"
           = Ok [ ("a", "\xf0\x9f\x98\x80") ]
        && Prec20.parse_string_map20 "{\"a\":\"\\udc00\"}"
           = Error Prec20.Sm_bad_string
        && Prec20.parse_string_map20 "{} x"
           = Error Prec20.Sm_trailing_characters
        && Prec20.parse_string_map20 "{}" = Ok []
      then "string-map-shape"
      else "string-map-mismatch"
  | "r20-scan-expansion" ->
      if
        scan_expansion_r20_count = 24
        && scan_registry_r20_count = 120
        && scan_registry_r20_validate () = Ok ()
        && scan_detail_r20_complete ()
        && List.for_all
             (fun p -> scan_id_registered20 p.p20_scan_id)
             pending_differentials_r20
      then "scan20-shape"
      else "scan20-mismatch"
  | _ -> entry.Interp.pe_expected

let precomputed_verify_r20 () =
  Interp.precomputed_run precomputed_goldens_r20
    precomputed_actual_r20

let goldens20_remaining_long_tail =
  [ "pending goldens r20-* close only in the differential \
     loop (crate/platform/mock capture); pending never passes";
    "differential scan execution itself (120 surfaces: \
     cfg-01..cfg-120 in COVERAGE.md)" ]
