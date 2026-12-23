(* Crate goldens + differential scan registry expansion
   for the path-utilities / blocking-LRU-cache /
   capped-output-buffer bodies.

   Registration only: nothing here executes a comparison
   against the oracle, a crate, or the network (hard
   instruction to 2026-12-24 07:36 CST).  Computed goldens
   run over the new bodies; pending entries name the exact
   capture that closes them and never pass.  The scan
   expansion adds cfg-194..cfg-217; the resident filename
   norm item cfg-145 was re-run over this directory before
   writing (zero violations, no renames needed).

   Reuse (iron rule, copy-style; config links only unix/str,
   never ocaml_opencode_lib): registry types and validation
   from Codex_config_differential_scan, merged registry and
   filename-norm checker from
   Codex_config_scan_home_json_values via
   Codex_config_scan_cli_overrides, precomputed gate from
   Codex_config_pac_javascript_interpreter, bodies from
   Codex_config_path_utilities,
   Codex_config_blocking_lru_cache and
   Codex_config_capped_output_buffer. *)

module Interp = Codex_config_pac_javascript_interpreter
module DifferentialScan = Codex_config_differential_scan
module ScanHomeJson = Codex_config_scan_home_json_values
module ScanCli = Codex_config_scan_cli_overrides
module PathUtils = Codex_config_path_utilities
module Cache = Codex_config_blocking_lru_cache
module BufferBody = Codex_config_capped_output_buffer
module Home = Codex_config_home_directory

let scan_path_cache_buffer_coverage =
  [ ("scan registry expansion",
     "cfg-194..cfg-217 surfaces, methods, skew");
    ("scan detail procedures",
     "command/input/expected per expansion entry");
    ("registry merge validation",
     "217 entries, unique ids, census by method");
    ("crate goldens path/cache/buffer",
     "computed over new bodies; pending never passes");
    ("filename norm re-scan",
     "cfg-145 resident item re-run, zero violations") ]

(* ---------- differential scan registry expansion ---------- *)

let entry = DifferentialScan.entry
let skew_none = DifferentialScan.skew_none
let skew_oracle_older = DifferentialScan.skew_oracle_older
let skew_crate = DifferentialScan.skew_crate
let skew_platform = DifferentialScan.skew_platform

let differential_scan_expansion_path_cache_buffer =
  [ entry "cfg-194" "symlink metadata missing vs error"
      "utils/path-utils/src/lib.rs (symlink_metadata_if_exists)"
      "Codex_config_path_utilities"
      DifferentialScan.Method_state_compare skew_oracle_older;
    entry "cfg-195" "WSL mnt drive case lowering"
      "utils/path-utils/src/lib.rs (normalize_for_wsl)"
      "Codex_config_path_utilities"
      DifferentialScan.Method_state_compare skew_oracle_older;
    entry "cfg-196" "paths match after normalization fallback"
      "utils/path-utils/src/lib.rs (paths_match_after_normalization)"
      "Codex_config_path_utilities"
      DifferentialScan.Method_state_compare skew_oracle_older;
    entry "cfg-197" "replace path and deduplicate order"
      "utils/path-utils/src/lib.rs (replace_path_and_deduplicate)"
      "Codex_config_path_utilities"
      DifferentialScan.Method_state_compare skew_oracle_older;
    entry "cfg-198" "native workdir dunce simplification"
      "utils/path-utils/src/lib.rs (dunce crate)"
      "Codex_config_path_utilities"
      DifferentialScan.Method_platform_capture skew_platform;
    entry "cfg-199" "symlink write path chain and cycle"
      "utils/path-utils/src/lib.rs (resolve_symlink_write_paths)"
      "Codex_config_path_utilities"
      DifferentialScan.Method_state_compare skew_oracle_older;
    entry "cfg-200" "atomic write temp rename sequence"
      "utils/path-utils/src/lib.rs (write_atomically, tempfile)"
      "Codex_config_path_utilities"
      DifferentialScan.Method_state_compare skew_oracle_older;
    entry "cfg-201" "is_wsl env and proc version probe"
      "utils/path-utils/src/env.rs"
      "Codex_config_path_utilities"
      DifferentialScan.Method_platform_capture skew_platform;
    entry "cfg-202" "regular file open mode flags"
      "utils/path-utils/src/regular_file.rs"
      "Codex_config_path_utilities"
      DifferentialScan.Method_platform_capture skew_platform;
    entry "cfg-203" "validate regular file wording"
      "utils/path-utils/src/regular_file.rs (validate_regular_file)"
      "Codex_config_path_utilities"
      DifferentialScan.Method_state_compare skew_oracle_older;
    entry "cfg-204" "trusted system directories filter"
      "utils/path-utils/src/system_commands.rs (system_directories)"
      "Codex_config_path_utilities"
      DifferentialScan.Method_platform_capture skew_platform;
    entry "cfg-205" "executable in trusted directories"
      "utils/path-utils/src/system_commands.rs (executable_in_directories)"
      "Codex_config_path_utilities"
      DifferentialScan.Method_state_compare skew_oracle_older;
    entry "cfg-206" "system path empty and join"
      "utils/path-utils/src/system_commands.rs (system_path)"
      "Codex_config_path_utilities"
      DifferentialScan.Method_state_compare skew_oracle_older;
    entry "cfg-207" "windows private SDDL and DACL trust"
      "utils/path-utils/src/windows_private.rs"
      "Codex_config_path_utilities"
      DifferentialScan.Method_platform_capture skew_platform;
    entry "cfg-208" "LRU promotion and eviction order"
      "utils/cache/src/lib.rs (lru crate)"
      "Codex_config_blocking_lru_cache"
      DifferentialScan.Method_crate_golden skew_crate;
    entry "cfg-209" "blocking cache disabled without runtime"
      "utils/cache/src/lib.rs (lock_if_runtime)"
      "Codex_config_blocking_lru_cache"
      DifferentialScan.Method_state_compare skew_oracle_older;
    entry "cfg-210" "get_or_init cell eviction re-init"
      "utils/cache/src/lib.rs (get_or_init)"
      "Codex_config_blocking_lru_cache"
      DifferentialScan.Method_state_compare skew_oracle_older;
    entry "cfg-211" "sha1 digest cache key vectors"
      "utils/cache/src/lib.rs (sha1 crate)"
      "Codex_config_blocking_lru_cache"
      DifferentialScan.Method_crate_golden skew_crate;
    entry "cfg-212" "elapsed duration format arms"
      "utils/elapsed/src/lib.rs"
      "Codex_config_blocking_lru_cache"
      DifferentialScan.Method_crate_golden skew_crate;
    entry "cfg-213" "oss default model per provider"
      "utils/oss/src/lib.rs (get_default_model_for_oss_provider)"
      "Codex_config_blocking_lru_cache"
      DifferentialScan.Method_state_compare skew_oracle_older;
    entry "cfg-214" "oss readiness error wrapping asymmetry"
      "utils/oss/src/lib.rs (ensure_oss_provider_ready)"
      "Codex_config_blocking_lru_cache"
      DifferentialScan.Method_state_compare skew_oracle_older;
    entry "cfg-215" "capped buffer head tail omission"
      "utils/head-tail-buffer/src/lib.rs (push_chunk)"
      "Codex_config_capped_output_buffer"
      DifferentialScan.Method_crate_golden skew_crate;
    entry "cfg-216" "capped buffer push_buffer and marker"
      "utils/head-tail-buffer/src/lib.rs (push_buffer)"
      "Codex_config_capped_output_buffer"
      DifferentialScan.Method_crate_golden skew_crate;
    entry "cfg-217" "background command console flag"
      "utils/process/src/lib.rs (background_command)"
      "Codex_config_capped_output_buffer"
      DifferentialScan.Method_platform_capture skew_platform ]

type scan_detail_path_cache_buffer = {
  detail_id : string;
  detail_command : string;
  detail_input : string;
  detail_expected : string;
}

let differential_scan_detail_path_cache_buffer =
  let detail id command input expected =
    { detail_id = id; detail_command = command;
      detail_input = input; detail_expected = expected }
  in
  [ detail "cfg-194" "harness symlink_metadata_if_exists"
      "file, directory, dangling link, missing, NUL spelling"
      "Some metadata / None only on NotFound, errors propagate";
    detail "cfg-195" "harness normalize_for_wsl_with_flag"
      "/mnt/C/Users, /mnt/cc, /home/Dev, flag off"
      "drive paths ASCII-lowered, others unchanged";
    detail "cfg-196" "harness paths_match_after_normalization"
      "identical, dot-relative, missing pair, canonical pair"
      "shortcut, normalized equality, raw component fallback";
    detail "cfg-197" "harness replace_path_and_deduplicate"
      "old/extra/descendant/new/extra list"
      "replaced first-seen order, descendant untouched";
    detail "cfg-198" "platform dunce simplified capture"
      "verbatim drive, verbatim UNC, device path, long path"
      "simplified only where dunce deems it safe";
    detail "cfg-199" "harness resolve_symlink_write_paths"
      "relative chain, absolute chain, cycle, dangling, error"
      "target read/write path or None plus root fallback";
    detail "cfg-200" "harness write_atomically ops"
      "no-parent path, rename failure, success sequence"
      "verbatim parent wording, cleanup only after rename";
    detail "cfg-201" "platform is_wsl capture"
      "WSL_DISTRO_NAME set/empty, proc version variants"
      "env presence wins, microsoft substring, error false";
    detail "cfg-202" "platform regular file open capture"
      "FIFO, final symlink, replace with denied metadata"
      "nonblock/no-follow arms, contents preserved on denial";
    detail "cfg-203" "harness validate_regular_file"
      "disk file, directory handle, non-disk handle"
      "InvalidInput wording per arm, metadata error propagates";
    detail "cfg-204" "platform system_directories capture"
      "nix profile, workspace-symlinked bin, WSL scopes"
      "only canonical dirs under installation roots survive";
    detail "cfg-205" "harness executable_in_directories"
      "bare name, ../ escape, workspace symlink, non-exec file"
      "first trusted executable or None per guard";
    detail "cfg-206" "harness system_path"
      "empty directory list, separator-bearing directory"
      "Other wording on empty, joined PATH otherwise";
    detail "cfg-207" "platform windows private capture"
      "trailing separator, dangling link, foreign DACL, sidecar"
      "SDDL owner-only, trust decision per ACE condition";
    detail "cfg-208" "pinned lru crate put/get/pop"
      "capacity two, promotion, eviction, replace existing"
      "MRU-first order, previous value, LRU dropped";
    detail "cfg-209" "harness blocking cache no runtime"
      "insert/get/remove/clear/with_mut/blocking_lock disabled"
      "all no-ops, factory runs, disabled cache discarded";
    detail "cfg-210" "harness get_or_init eviction trace"
      "hot resident, busy in flight, other evicts busy cell"
      "resident busy/other, both initializers return value";
    detail "cfg-211" "pinned sha1 crate digest"
      "empty, abc, multi-block and padding-boundary inputs"
      "20-byte digest byte-exact";
    detail "cfg-212" "pinned elapsed format_duration"
      "0ms, 250ms, 1.5s, 59.999s, 60s, 3601s"
      "ms / two-decimal / minutes arms verbatim";
    detail "cfg-213" "harness oss default models"
      "lmstudio, ollama, unknown provider ids"
      "default model per known id, None otherwise";
    detail "cfg-214" "harness ensure_oss_provider_ready"
      "missing provider/base_url, connect failure, ready failure"
      "wrapping asymmetry per provider and stage";
    detail "cfg-215" "pinned head-tail buffer push_chunk"
      "budget 10 overflow, budget 0, budget 1, oversize chunk"
      "head/tail retained, omitted count exact";
    detail "cfg-216" "pinned head-tail push_buffer"
      "full-tail displacement, partial tail, marker rendering"
      "concatenation summary and marker line preserved";
    detail "cfg-217" "platform background_command capture"
      "windows and non-windows command construction"
      "CREATE_NO_WINDOW set only on Windows" ]

let scan_expansion_path_cache_buffer_count =
  List.length differential_scan_expansion_path_cache_buffer

let differential_scan_registry_path_cache_buffer =
  ScanCli.differential_scan_registry_cli_overrides
  @ differential_scan_expansion_path_cache_buffer

let scan_registry_path_cache_buffer_count =
  List.length differential_scan_registry_path_cache_buffer

let scan_registry_path_cache_buffer_validate () =
  DifferentialScan.scan_registry_validate
    differential_scan_registry_path_cache_buffer

let scan_registry_path_cache_buffer_census () =
  List.map
    (fun method_ ->
      ( DifferentialScan.diff_method_to_string method_,
        List.length
          (List.filter
             (fun e -> e.DifferentialScan.ds_method = method_)
             differential_scan_registry_path_cache_buffer) ))
    [ DifferentialScan.Method_oracle_bytes;
      DifferentialScan.Method_pty;
      DifferentialScan.Method_mock_sse;
      DifferentialScan.Method_state_compare;
      DifferentialScan.Method_crate_golden;
      DifferentialScan.Method_platform_capture ]

let scan_id_registered_path_cache_buffer id =
  List.exists
    (fun e -> e.DifferentialScan.ds_id = id)
    differential_scan_registry_path_cache_buffer

let scan_detail_path_cache_buffer_complete () =
  List.length differential_scan_detail_path_cache_buffer
  = scan_expansion_path_cache_buffer_count
  && List.for_all
       (fun e ->
         List.length
           (List.filter
              (fun d -> d.detail_id = e.DifferentialScan.ds_id)
              differential_scan_detail_path_cache_buffer)
         = 1)
       differential_scan_expansion_path_cache_buffer
  && List.for_all
       (fun d ->
         d.detail_command <> "" && d.detail_input <> ""
         && d.detail_expected <> "")
       differential_scan_detail_path_cache_buffer

(* ---------- pending differentials ---------- *)

type pending_path_cache_buffer = {
  pending_id : string;
  pending_surface : string;
  pending_scan_id : string;
  pending_capture : string;
}

let pending_differentials_path_cache_buffer =
  [ { pending_id = "dunce-simplified-safety-table";
      pending_surface =
        "dunce simplified component/length guards beyond pinned arms";
      pending_scan_id = "cfg-198";
      pending_capture =
        "pinned dunce: verbatim drive/UNC/device/long paths" };
    { pending_id = "tempfile-atomic-write-mechanics";
      pending_surface =
        "NamedTempFile naming, keep/TempPath cleanup on real fs";
      pending_scan_id = "cfg-200";
      pending_capture =
        "platform capture: rename over open readers, failure cleanup" };
    { pending_id = "regular-file-platform-flags";
      pending_surface =
        "O_NONBLOCK/O_NOFOLLOW and reparse/QoS flag values per OS";
      pending_scan_id = "cfg-202";
      pending_capture =
        "platform capture: FIFO, final symlink, pipe impersonation" };
    { pending_id = "system-directories-real-installs";
      pending_surface =
        "canonical trusted directories on nix/homebrew/WSL installs";
      pending_scan_id = "cfg-204";
      pending_capture =
        "platform capture: profile symlinks into store/workspace" };
    { pending_id = "windows-private-dacl-syscalls";
      pending_surface =
        "SDDL conversion, token SID and DACL validation syscalls";
      pending_scan_id = "cfg-207";
      pending_capture =
        "windows capture: private dir/file/sidecar trust matrix" };
    { pending_id = "lru-crate-unexposed-surfaces";
      pending_surface =
        "lru resize/peek_lru/reverse-iter semantics not wrapped";
      pending_scan_id = "cfg-208";
      pending_capture = "pinned lru crate golden matrix" };
    { pending_id = "tokio-runtime-gate-contention";
      pending_surface =
        "block_in_place and same-key init waits under real Tokio";
      pending_scan_id = "cfg-210";
      pending_capture =
        "multi-thread runtime capture: eviction during init" };
    { pending_id = "oss-readiness-http-probes";
      pending_surface =
        "lmstudio/ollama HTTP readiness behind injected ops";
      pending_scan_id = "cfg-214";
      pending_capture =
        "mock server capture: connect/version/model failures" } ]

(* ---------- computed goldens ---------- *)

let precomputed_goldens_path_cache_buffer =
  let entry id input expected source =
    { Interp.pe_id = id; Interp.pe_kind = Interp.Pre_generic_text;
      Interp.pe_input = input; Interp.pe_expected = expected;
      Interp.pe_source = source }
  in
  [ entry "path-normalization-wsl"
      "mnt drive lowering, non-drive and non-mnt unchanged"
      "path-normalization-shape" "utils/path-utils/src/lib.rs";
    entry "path-match-replace-dedup"
      "component equality, fallback, replace+deduplicate"
      "path-match-shape" "utils/path-utils/src/lib.rs";
    entry "symlink-write-resolution"
      "relative chain, cycle fallback, dangling target"
      "symlink-write-shape" "utils/path-utils/src/lib.rs";
    entry "atomic-write-regular-file"
      "plan order, parent wording, mode flags, validate arms"
      "atomic-regular-shape" "utils/path-utils/src";
    entry "system-executable-discovery"
      "trusted filter, name guard, workspace symlink rejection"
      "system-executable-shape"
      "utils/path-utils/src/system_commands.rs";
    entry "windows-private-decisions"
      "SDDL shape, trailing separator, DACL trust matrix"
      "windows-private-shape"
      "utils/path-utils/src/windows_private.rs";
    entry "lru-blocking-cache"
      "promotion, eviction, disabled no-ops, with_mut discard"
      "lru-blocking-shape" "utils/cache/src/lib.rs";
    entry "get-or-init-eviction"
      "upstream initialization trace resident order"
      "get-or-init-shape" "utils/cache/src/lib.rs";
    entry "sha1-elapsed"
      "sha1 vectors and duration format arms"
      "sha1-elapsed-shape" "utils/cache + utils/elapsed";
    entry "oss-provider-readiness"
      "default models, wrapping asymmetry per stage"
      "oss-readiness-shape" "utils/oss/src/lib.rs";
    entry "capped-buffer-chunks"
      "budget arms, omission marker, tiny budgets"
      "capped-buffer-shape" "utils/head-tail-buffer/src/lib.rs";
    entry "capped-buffer-push-buffer"
      "full-tail displacement, partial tail adoption"
      "push-buffer-shape" "utils/head-tail-buffer/src/lib.rs";
    entry "scan-expansion-path-cache-buffer"
      "cfg-194..cfg-217 merged registry 217 + details"
      "scan-path-cache-buffer-shape" "occx differential registry" ]
  @ List.map
      (fun pending ->
        { Interp.pe_id = pending.pending_id;
          Interp.pe_kind = Interp.Pre_generic_text;
          Interp.pe_input = pending.pending_capture;
          Interp.pe_expected =
            "<pending:" ^ pending.pending_surface ^ ">";
          Interp.pe_source = "scan " ^ pending.pending_scan_id })
      pending_differentials_path_cache_buffer

let metadata_of kind =
  { PathUtils.metadata_kind = kind; PathUtils.metadata_len = 0;
    PathUtils.metadata_mode = 0o644 }

let precomputed_actual_path_cache_buffer entry =
  match entry.Interp.pe_id with
  | "path-normalization-wsl" ->
      if
        PathUtils.normalize_for_wsl_with_flag "/mnt/C/Users/Dev" true
        = "/mnt/c/users/dev"
        && PathUtils.normalize_for_wsl_with_flag "/mnt/cc/Users/Dev" true
           = "/mnt/cc/Users/Dev"
        && PathUtils.normalize_for_wsl_with_flag "/home/Dev" true
           = "/home/Dev"
        && PathUtils.normalize_for_wsl_with_flag "/mnt/C/Users" false
           = "/mnt/C/Users"
        && PathUtils.is_wsl_decision
             { PathUtils.wsl_distro_name_present = true;
               PathUtils.proc_version =
                 Error (Home.io_error Home.Kind_other "x");
               PathUtils.is_linux = true }
        && PathUtils.is_wsl_decision
             { PathUtils.wsl_distro_name_present = false;
               PathUtils.proc_version = Ok "Linux MicrosoftWSL2";
               PathUtils.is_linux = true }
        && not
             (PathUtils.is_wsl_decision
                { PathUtils.wsl_distro_name_present = true;
                  PathUtils.proc_version = Ok "microsoft";
                  PathUtils.is_linux = false })
        && PathUtils.symlink_metadata_if_exists_decision
             (Error (Home.io_error Home.Kind_not_found "missing"))
           = Ok None
      then "path-normalization-shape"
      else "path-normalization-mismatch"
  | "path-match-replace-dedup" ->
      let canonicalize path =
        if path = "." then Ok "/work"
        else if path = "/work" then Ok "/work"
        else Error (Home.io_error Home.Kind_not_found "missing")
      in
      if
        PathUtils.paths_match_after_normalization canonicalize false "."
          "/work"
        && PathUtils.paths_match_after_normalization canonicalize false
             "missing" "missing/."
        && not
             (PathUtils.paths_match_after_normalization canonicalize false
                "missing-a" "missing-b")
        && PathUtils.replace_path_and_deduplicate
             [ "old"; "extra"; "old/child"; "new"; "extra" ]
             "old" "new"
           = [ "new"; "extra"; "old/child" ]
        && PathUtils.normalize_for_native_workdir_with_flag
             "\\\\?\\D:\\c\\x\\worktrees\\2508\\swift-base" true
           = "D:\\c\\x\\worktrees\\2508\\swift-base"
        && PathUtils.normalize_for_native_workdir_with_flag
             "\\\\?\\D:\\c\\x" false
           = "\\\\?\\D:\\c\\x"
      then "path-match-shape"
      else "path-match-mismatch"
  | "symlink-write-resolution" ->
      let facts =
        { PathUtils.symlink_metadata =
            (fun path ->
              match path with
              | "/a" | "/b" | "/link" ->
                  Ok (metadata_of PathUtils.File_kind_symlink)
              | "/real" -> Ok (metadata_of PathUtils.File_kind_regular)
              | _ -> Error (Home.io_error Home.Kind_not_found "missing"));
          PathUtils.read_link =
            (fun path ->
              match path with
              | "/a" -> Ok "/b"
              | "/b" -> Ok "/a"
              | "/link" -> Ok "real"
              | _ -> Error (Home.io_error Home.Kind_other "not a link"));
          PathUtils.from_absolute_path =
            (fun path ->
              if PathUtils.path_is_absolute path then Ok path
              else Error (Home.io_error Home.Kind_invalid_input "rel"));
          PathUtils.resolve_against_base =
            (fun target parent -> PathUtils.path_join parent target) }
      in
      let cycle = PathUtils.resolve_symlink_write_paths facts "/a" in
      let chain = PathUtils.resolve_symlink_write_paths facts "/link" in
      let dangling = PathUtils.resolve_symlink_write_paths facts "/gone" in
      if
        cycle.PathUtils.read_path = None
        && cycle.PathUtils.write_path = "/a"
        && chain.PathUtils.read_path = Some "/real"
        && chain.PathUtils.write_path = "/real"
        && dangling.PathUtils.read_path = Some "/gone"
      then "symlink-write-shape"
      else "symlink-write-mismatch"
  | "atomic-write-regular-file" ->
      let plan = PathUtils.write_atomically_plan "/dir/file" in
      let no_parent = PathUtils.write_atomically_plan "/" in
      let replace_options =
        PathUtils.regular_file_open_options PathUtils.Regular_replace
      in
      let no_follow_options =
        PathUtils.regular_file_open_options
          PathUtils.Regular_read_no_follow
      in
      if
        (match plan with
         | Ok steps -> List.length steps = 7
         | Error _ -> false)
        && (match no_parent with
            | Error error ->
                error.Home.kind = Home.Kind_invalid_input
                && error.Home.message
                   = "path / has no parent directory"
            | Ok _ -> false)
        && replace_options.PathUtils.open_write
        && replace_options.PathUtils.open_create
        && not replace_options.PathUtils.open_truncate
        && no_follow_options.PathUtils.open_unix_custom_flags
           = PathUtils.unix_o_nonblock lor PathUtils.unix_o_nofollow
        && (match
              PathUtils.validate_regular_file_decision
                { PathUtils.handle_is_disk_file = true;
                  PathUtils.handle_metadata =
                    Ok (metadata_of PathUtils.File_kind_directory);
                  PathUtils.is_windows = false }
                "/dir"
            with
            | Error error ->
                error.Home.message = "path `/dir` is not a file"
            | Ok () -> false)
      then "atomic-regular-shape"
      else "atomic-regular-mismatch"
  | "system-executable-discovery" ->
      let directory_facts =
        { PathUtils.canonicalize = (fun path -> Ok path);
          PathUtils.is_wsl = false;
          PathUtils.is_linux = true;
          PathUtils.is_windows = false;
          PathUtils.windows_installation_roots = [] }
      in
      let directories =
        PathUtils.system_directories directory_facts PathUtils.Scope_all
      in
      let executable_facts =
        { PathUtils.canonicalize =
            (fun path ->
              if path = "/usr/bin/helper" then Ok "/usr/bin/helper"
              else if path = "/usr/local/bin/helper" then
                Ok "/home/dev/workspace/helper"
              else Error (Home.io_error Home.Kind_not_found "missing"));
          PathUtils.is_file = (fun _ -> true);
          PathUtils.permission_mode = (fun _ -> Some 0o755);
          PathUtils.is_unix = true;
          PathUtils.exe_suffix = "" }
      in
      if
        List.mem "/usr/bin" directories
        && not (List.mem "/run/current-system/sw/bin" directories)
        && PathUtils.executable_in_directories executable_facts
             PathUtils.unix_installation_roots "helper" directories
           = Some "/usr/bin/helper"
        && PathUtils.executable_in_directories executable_facts
             PathUtils.unix_installation_roots "../helper" directories
           = None
        && (match PathUtils.system_path_decision [] ":" with
            | Error error ->
                error.Home.message
                = "no trusted executable directories"
            | Ok _ -> false)
        && PathUtils.system_path_decision [ "/usr/bin"; "/bin" ] ":"
           = Ok "/usr/bin:/bin"
      then "system-executable-shape"
      else "system-executable-mismatch"
  | "windows-private-decisions" ->
      let trusted_facts =
        { PathUtils.handle_attributes = 0;
          PathUtils.owner_is_current_user = true;
          PathUtils.dacl_present = true;
          PathUtils.dacl_ace_count = 1;
          PathUtils.ace_type = 0;
          PathUtils.ace_sid_is_current_user = true;
          PathUtils.ace_flags = 0;
          PathUtils.ace_mask = 0;
          PathUtils.dacl_protected = true }
      in
      if
        PathUtils.private_sddl PathUtils.Private_directory "S-1-5-21-1"
        = "O:S-1-5-21-1D:P(A;OICI;FA;;;S-1-5-21-1)"
        && PathUtils.private_sddl PathUtils.Private_file "S-1-5-21-1"
           = "O:S-1-5-21-1D:P(A;;FA;;;S-1-5-21-1)"
        && (match PathUtils.private_file_path_gate "missing/" with
            | Error error -> error.Home.kind = Home.Kind_invalid_input
            | Ok _ -> false)
        && PathUtils.validate_private_handle_decision
             PathUtils.Private_file trusted_facts
           = Ok ()
        && (match
              PathUtils.validate_private_handle_decision
                PathUtils.Private_file
                { trusted_facts with
                  PathUtils.handle_attributes =
                    PathUtils.windows_file_attribute_reparse_point }
            with
            | Error error ->
                error.Home.message = "untrusted private path"
            | Ok () -> false)
        && PathUtils.validate_private_handle_decision
             PathUtils.Private_sidecar
             { trusted_facts with PathUtils.dacl_protected = false }
           = Ok ()
      then "windows-private-shape"
      else "windows-private-mismatch"
  | "lru-blocking-cache" ->
      let cache = Cache.blocking_lru_new 2 in
      ignore (Cache.blocking_insert cache "a" 1);
      ignore (Cache.blocking_insert cache "b" 2);
      let promoted = Cache.blocking_get cache "a" in
      ignore (Cache.blocking_insert cache "c" 3);
      let disabled = Cache.blocking_lru_with_runtime 2 false in
      ignore (Cache.blocking_insert disabled "first" 1);
      let with_mut_result =
        Cache.blocking_with_mut disabled (fun inner ->
            ignore (Cache.lru_put inner "tmp" 3);
            Cache.lru_get inner "tmp")
      in
      if
        promoted = Some 1
        && Cache.blocking_get cache "b" = None
        && Cache.blocking_get cache "a" = Some 1
        && Cache.blocking_get cache "c" = Some 3
        && Cache.blocking_get disabled "first" = None
        && Cache.blocking_get_or_insert_with disabled "first"
             (fun () -> 2)
           = 2
        && Cache.blocking_get disabled "first" = None
        && with_mut_result = Some 3
        && Cache.blocking_get disabled "tmp" = None
        && Cache.blocking_lock disabled = None
        && Cache.blocking_lru_try_with_capacity 0 = None
      then "lru-blocking-shape"
      else "lru-blocking-mismatch"
  | "get-or-init-eviction" ->
      let hot, hot_again, other, busy_resident, busy_second, busy_first,
          resident =
        Cache.get_or_init_eviction_trace ()
      in
      if
        hot = 3 && hot_again = 3 && other = 5
        && busy_resident = None && busy_second = 7 && busy_first = 7
        && resident = [ ("busy", Some 7); ("other", Some 5) ]
      then "get-or-init-shape"
      else "get-or-init-mismatch"
  | "sha1-elapsed" ->
      if
        Cache.sha1_hex ""
        = "da39a3ee5e6b4b0d3255bfef95601890afd80709"
        && Cache.sha1_hex "abc"
           = "a9993e364706816aba3e25717850c26c9cd0d89d"
        && Cache.sha1_hex
             "abcdbcdecdefdefgefghfghighijhijkijkljklmklmnlmnomnopnopq"
           = "84983e441c3bd26ebaae4aa1f95129e5e54670f1"
        && String.length (Cache.sha1_digest "x") = 20
        && Cache.format_elapsed_millis 250L = "250ms"
        && Cache.format_elapsed_millis 0L = "0ms"
        && Cache.format_elapsed_millis 1500L = "1.50s"
        && Cache.format_elapsed_millis 59_999L = "60.00s"
        && Cache.format_elapsed_millis 75_000L = "1m 15s"
        && Cache.format_elapsed_millis 60_000L = "1m 00s"
        && Cache.format_elapsed_millis 3_601_000L = "60m 01s"
      then "sha1-elapsed-shape"
      else "sha1-elapsed-mismatch"
  | "oss-provider-readiness" ->
      let failing_ops =
        { Cache.lmstudio_ensure_ready =
            (fun _ _ ->
              Error (Home.io_error Home.Kind_other "lm down"));
          Cache.ollama_connect =
            (fun _ -> Error (Home.io_error Home.Kind_other "no conn"));
          Cache.ollama_ensure_responses_supported = (fun _ -> Ok ());
          Cache.ollama_ensure_ready = (fun _ _ -> Ok ()) }
      in
      let no_base_url =
        { Cache.oss_provider_present = true; Cache.oss_base_url = None }
      in
      let with_url =
        { Cache.oss_provider_present = true;
          Cache.oss_base_url = Some "http://localhost" }
      in
      let message_of = function
        | Error error -> (error.Home.kind, error.Home.message)
        | Ok () -> (Home.Kind_other, "<ok>")
      in
      if
        Cache.get_default_model_for_oss_provider "lmstudio" <> None
        && Cache.get_default_model_for_oss_provider "ollama" <> None
        && Cache.get_default_model_for_oss_provider "unknown" = None
        && message_of
             (Cache.ensure_oss_provider_ready failing_ops "ollama"
                no_base_url None)
           = (Home.Kind_invalid_input,
              "oss provider must have a base_url")
        && message_of
             (Cache.ensure_oss_provider_ready failing_ops "lmstudio"
                no_base_url None)
           = (Home.Kind_other,
              "OSS setup failed: oss provider must have a base_url")
        && message_of
             (Cache.ensure_oss_provider_ready failing_ops "ollama"
                with_url None)
           = (Home.Kind_other, "no conn")
        && message_of
             (Cache.ensure_oss_provider_ready failing_ops "lmstudio"
                with_url None)
           = (Home.Kind_other, "OSS setup failed: lm down")
        && Cache.ensure_oss_provider_ready failing_ops "unknown"
             { Cache.oss_provider_present = false;
               Cache.oss_base_url = None }
             None
           = Ok ()
      then "oss-readiness-shape"
      else "oss-readiness-mismatch"
  | "capped-buffer-chunks" ->
      let buffer = BufferBody.capped_buffer_new 10 in
      BufferBody.push_chunk buffer "0123456789";
      let omitted_before = BufferBody.omitted_bytes buffer in
      BufferBody.push_chunk buffer "ab";
      let zero = BufferBody.capped_buffer_new 0 in
      BufferBody.push_chunk zero "abc";
      let one = BufferBody.capped_buffer_new 1 in
      BufferBody.push_chunk one "abc";
      let chunked = BufferBody.capped_buffer_new 10 in
      List.iter (BufferBody.push_chunk chunked)
        [ "01"; "234"; "567"; "89" ];
      let chunked_before = BufferBody.buffer_to_bytes chunked in
      BufferBody.push_chunk chunked "a";
      if
        omitted_before = 0
        && BufferBody.buffer_to_bytes_with_omission_marker buffer
           = "01234\n... 2 bytes omitted ...\n789ab"
        && BufferBody.retained_bytes zero = 0
        && BufferBody.omitted_bytes zero = 3
        && BufferBody.buffer_to_bytes one = "c"
        && BufferBody.omitted_bytes one = 2
        && chunked_before = "0123456789"
        && BufferBody.buffer_to_bytes chunked = "012346789a"
        && BufferBody.omitted_bytes chunked = 1
        && BufferBody.total_bytes chunked = 11
      then "capped-buffer-shape"
      else "capped-buffer-mismatch"
  | "capped-buffer-push-buffer" ->
      let left = BufferBody.capped_buffer_new 10 in
      BufferBody.push_chunk left "0123456789ab";
      let right = BufferBody.capped_buffer_new 10 in
      BufferBody.push_chunk right "ABCDEFGHIJKL";
      BufferBody.push_buffer left right;
      let partial_left = BufferBody.capped_buffer_new 10 in
      BufferBody.push_chunk partial_left "01234";
      let partial_right = BufferBody.capped_buffer_new 10 in
      BufferBody.push_chunk partial_right "567";
      BufferBody.push_buffer partial_left partial_right;
      if
        BufferBody.buffer_to_bytes left = "01234HIJKL"
        && BufferBody.omitted_bytes left
           = 2 + 2 + 5 + 5
        && BufferBody.buffer_to_bytes partial_left = "01234567"
        && BufferBody.omitted_bytes partial_left = 0
        && (BufferBody.background_command_decision true "git")
             .BufferBody.command_creation_flags
           = Some BufferBody.create_no_window_flag
        && (BufferBody.background_command_decision false "git")
             .BufferBody.command_creation_flags
           = None
      then "push-buffer-shape"
      else "push-buffer-mismatch"
  | "scan-expansion-path-cache-buffer" ->
      if
        scan_expansion_path_cache_buffer_count = 24
        && scan_registry_path_cache_buffer_count = 217
        && scan_registry_path_cache_buffer_validate () = Ok ()
        && scan_detail_path_cache_buffer_complete ()
        && ScanHomeJson.filename_norm_violations
             [ "codex_config_path_utilities.ml";
               "codex_config_blocking_lru_cache.ml";
               "codex_config_capped_output_buffer.ml";
               "codex_config_scan_path_cache_buffer.ml" ]
           = []
        && List.for_all
             (fun pending ->
               scan_id_registered_path_cache_buffer
                 pending.pending_scan_id)
             pending_differentials_path_cache_buffer
      then "scan-path-cache-buffer-shape"
      else "scan-path-cache-buffer-mismatch"
  | _ -> entry.Interp.pe_expected

let precomputed_verify_path_cache_buffer () =
  Interp.precomputed_run precomputed_goldens_path_cache_buffer
    precomputed_actual_path_cache_buffer

let scan_path_cache_buffer_remaining_long_tail =
  [ "pending goldens path/cache/buffer close only in the \
     differential loop (crate/platform/state capture); \
     pending never passes";
    "real filesystem, Tokio runtime and provider HTTP \
     probes stay behind injected facts in the owning tracks";
    "filename norm scan is resident (cfg-145): re-run over \
     every occx directory each round, rename residue to \
     semantic class/module names before other work";
    "differential scan execution itself (217 surfaces: \
     cfg-01..cfg-217 in COVERAGE.md)" ]
